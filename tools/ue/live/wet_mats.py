"""젖는 바닥 재질(MF_Wet 계획, docs/design/v10/WET_v10.md 1절의 첫 시험판) — 아스팔트·콘크리트부터.

    python3 tools/ue/uemcp.py py tools/ue/live/wet_import.py      # 먼저 한 번: 비 텍스처 + MPC_Weather
    python3 tools/ue/uemcp.py py tools/ue/live/wet_mats.py        # (ue_dress.py 끝에서도 부름)
- M_Wet: Fab 스캔 세 장(B·N·ORM)을 그대로 쓰는 PBR + 젖음. 퀵셀 공통 부모(엔진 플러그인 MI_Default_Opaque)는 안 건드림.
  젖음 w = Wet × 윗면 정도 × (1 − 처마 밑 마름: T_RainOcc 비 가림 지도) → 색 진하게(Porosity), 거칠기 ↓.  웅덩이 p = 웅덩이 분포(8 m 한 장) × 틈(AO) 가 Puddle 보다 크면 →
  물 표면(아주 매끈, 바닥 어둡게) + 빗방울 파문(8×8 플립북, 손바닥 크기) × Rain.
- 매개변수는 MPC_Weather(Rain·Wet·Puddle·RippleFps) — 게임에서 AsaDirector 가 매 프레임 씀. 에디터에선 0 → 마른 바닥.
- WET 표: Fab 폴더 → (Porosity). 이 폴더를 쓰는 칸(ue_dress.DRESS)에 MI_Wet_<폴더> 를 입힘.
"""
import os, glob, unreal
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
EAL = unreal.EditorAssetLibrary; MEL = unreal.MaterialEditingLibrary; AT = unreal.AssetToolsHelpers.get_asset_tools()
WET = {"Asphalt_Road": 0.7, "Dried_Asphalt": 0.75, "Cracked_Asphalt": 0.75, "Concrete_Floor": 0.9}
MESHES = ("SM_Paths", "SM_Terrain", "SM_Walls")
R = "/Game/Asa/Rain/"
P = "/Game/Asa/M_Wet"
if not EAL.does_asset_exist(P) or os.environ.get("WET_REBUILD"):
    if EAL.does_asset_exist(P): EAL.delete_asset(P)
    m = AT.create_asset("M_Wet", "/Game/Asa", unreal.Material, unreal.MaterialFactoryNew())
    X = lambda cls, x, y: MEL.create_material_expression(m, cls, x, y)
    def tp(name, y, normal=False, tex=None):
        e = X(unreal.MaterialExpressionTextureSampleParameter2D, -1800, y); e.set_editor_property("parameter_name", name)
        if normal: e.set_editor_property("sampler_type", unreal.MaterialSamplerType.SAMPLERTYPE_NORMAL)
        if tex: e.set_editor_property("texture", tex)
        return e
    def ts(tex, y, normal=False, masks=False):
        e = X(unreal.MaterialExpressionTextureSample, -1000, y); e.set_editor_property("texture", tex)
        if normal: e.set_editor_property("sampler_type", unreal.MaterialSamplerType.SAMPLERTYPE_NORMAL)
        elif masks: e.set_editor_property("sampler_type", unreal.MaterialSamplerType.SAMPLERTYPE_MASKS)
        return e
    def con(v, x=-1400, y=0):
        e = X(unreal.MaterialExpressionConstant, x, y); e.set_editor_property("r", v); return e
    def sp(name, v, y):
        e = X(unreal.MaterialExpressionScalarParameter, -1800, y); e.set_editor_property("parameter_name", name); e.set_editor_property("default_value", v); return e
    def mpc(name, y):
        e = X(unreal.MaterialExpressionCollectionParameter, -1800, y)
        e.set_editor_property("collection", EAL.load_asset(R + "MPC_Weather")); e.set_editor_property("parameter_name", name); return e
    def custom(code, ins, out_type, x, y, desc):
        e = X(unreal.MaterialExpressionCustom, x, y); e.set_editor_property("code", code); e.set_editor_property("output_type", out_type)
        e.set_editor_property("description", desc)
        cis = []
        for n, _ in ins:
            ci = unreal.CustomInput(); ci.set_editor_property("input_name", n); cis.append(ci)
        e.set_editor_property("inputs", cis)
        for i, (n, src) in enumerate(ins):
            node, pin = src if isinstance(src, tuple) else (src, "")
            MEL.connect_material_expressions(node, pin, e, n)
        return e
    defB = EAL.load_asset("/Game/Fab/Asphalt_Road/tiggcjdo_tier_3/Textures/T_tiggcjdo_1K_B")
    defN = EAL.load_asset("/Game/Fab/Asphalt_Road/tiggcjdo_tier_3/Textures/T_tiggcjdo_1K_N")
    defO = EAL.load_asset("/Game/Fab/Asphalt_Road/tiggcjdo_tier_3/Textures/T_tiggcjdo_1K_ORM")
    B, N, O = tp("BaseColor", 0, tex=defB), tp("Normal", 300, True, defN), tp("ORM", 600, tex=defO)
    O.set_editor_property("sampler_type", unreal.MaterialSamplerType.SAMPLERTYPE_LINEAR_COLOR)
    por = sp("Porosity", 0.8, 900)
    rain, wet, pud, fps = mpc("Rain", 1000), mpc("Wet", 1100), mpc("Puddle", 1200), mpc("RippleFps", 1300)
    wp = X(unreal.MaterialExpressionWorldPosition, -1800, 1400)
    vn = X(unreal.MaterialExpressionVertexNormalWS, -1800, 1500)
    tm = X(unreal.MaterialExpressionTime, -1800, 1600)
    # 웅덩이 분포 UV(월드 8 m 한 장), 파문 플립북 UV(손바닥 1.2 m 한 칸, 8×8)
    puv = custom("return WP.xy / 800.0;", [("WP", wp)], unreal.CustomMaterialOutputType.CMOT_FLOAT2, -1400, 1400, "PuddleUV")
    ruv = custom("float2 u = frac(WP.xy / 120.0); float k = fmod(floor(T * F), 64.0); float2 c = float2(fmod(k, 8.0), floor(k / 8.0)); return (u + c) / 8.0;",
                 [("WP", wp), ("T", tm), ("F", fps)], unreal.CustomMaterialOutputType.CMOT_FLOAT2, -1400, 1550, "RippleUV")
    # 비 가림(처마·고가 밑 마름, WET_v10.md 1-1): 위에서 본 가장 높은 면 높이 지도
    ox, oy, osz, oz0, ozr = mpc("OccX0", 1700), mpc("OccY0", 1750), mpc("OccSize", 1800), mpc("OccZ0", 1850), mpc("OccZRange", 1900)
    ouv = custom("return saturate((WP.xy - float2(X0, Y0)) / S);", [("WP", wp), ("X0", ox), ("Y0", oy), ("S", osz)],
                 unreal.CustomMaterialOutputType.CMOT_FLOAT2, -1400, 1750, "OccUV")
    oc = ts(EAL.load_asset(R + "T_RainOcc"), 1800, masks=True); MEL.connect_material_expressions(ouv, "", oc, "UVs")
    dry = custom("return saturate((Z0 + T * ZR - WP.z - 40.0) / 30.0);", [("WP", wp), ("T", (oc, "R")), ("Z0", oz0), ("ZR", ozr)],
                 unreal.CustomMaterialOutputType.CMOT_FLOAT1, -1000, 1850, "Dry")
    pm = ts(EAL.load_asset(R + "T_PuddleMask"), 1400, masks=True); MEL.connect_material_expressions(puv, "", pm, "UVs")
    rp = ts(EAL.load_asset(R + "T_RainRipple_N"), 1650, normal=True); MEL.connect_material_expressions(ruv, "", rp, "UVs")
    # 한 곳에서 다 계산: 출력 4개를 Custom 하나로(float4 x2 로 나눠)
    common = [("B", (B, "RGB")), ("N", (N, "RGB")), ("O", (O, "RGB")), ("Por", por), ("Rain", rain), ("Wet", wet), ("Pud", pud), ("Nz", (vn, "B")), ("PM", (pm, "R")), ("RP", (rp, "RGB")), ("Dry", dry)]
    pre = ("float up = saturate(Nz * 2.0 - 0.6); float w = Wet * up * (1.0 - Dry); Rain *= (1.0 - Dry);"
           "float p = saturate((PM * O.r - (1.0 - Pud)) * 6.0) * saturate(Nz * 4.0 - 3.0) * step(0.01, Pud) * (1.0 - Dry);")
    col = custom(pre + "float3 c = B * lerp(1.0, 0.68, w * Por); c *= lerp(1.0, 0.55, p); return c;", common, unreal.CustomMaterialOutputType.CMOT_FLOAT3, -500, 0, "WetColor")
    rgh = custom(pre + "float r = lerp(O.g, 0.22, w); return lerp(r, 0.04, p);", common, unreal.CustomMaterialOutputType.CMOT_FLOAT1, -500, 300, "WetRough")
    nrm = custom(pre + "float3 rip = float3(RP.xy * Rain, 1.0); float3 n = lerp(N, normalize(rip), p); n.xy += RP.xy * 0.25 * w * Rain * (1.0 - p); return normalize(n);",
                 common, unreal.CustomMaterialOutputType.CMOT_FLOAT3, -500, 600, "WetNormal")
    MEL.connect_material_property(col, "", unreal.MaterialProperty.MP_BASE_COLOR)
    MEL.connect_material_property(rgh, "", unreal.MaterialProperty.MP_ROUGHNESS)
    MEL.connect_material_property(nrm, "", unreal.MaterialProperty.MP_NORMAL)
    MEL.connect_material_property(O, "R", unreal.MaterialProperty.MP_AMBIENT_OCCLUSION)
    MEL.connect_material_property(con(0.0), "", unreal.MaterialProperty.MP_METALLIC)
    MEL.recompile_material(m); EAL.save_loaded_asset(m)
m = EAL.load_asset(P)

def fabtex(folder):
    f = glob.glob(os.path.join(ROOT, "ue/Asagiri/Content/Fab", folder, "*", "Textures", "T_*_1K_B.uasset"))
    if not f: return None
    base = "/Game/" + f[0].split("/Content/")[1][:-len("B.uasset")]
    return [EAL.load_asset(base + k) for k in ("B", "N", "ORM")]
MIS = {}
for folder, por in WET.items():
    tx = fabtex(folder)
    if not tx or not all(tx): unreal.log_warning("[wet] no textures " + folder); continue
    p = "/Game/Asa/MI_Wet_" + folder
    mi = EAL.load_asset(p) if EAL.does_asset_exist(p) else AT.create_asset("MI_Wet_" + folder, "/Game/Asa", unreal.MaterialInstanceConstant, unreal.MaterialInstanceConstantFactoryNew())
    mi.set_editor_property("parent", m)
    for k, t in zip(("BaseColor", "Normal", "ORM"), tx): MEL.set_material_instance_texture_parameter_value(mi, k, t)
    MEL.set_material_instance_scalar_parameter_value(mi, "Porosity", por)
    EAL.save_loaded_asset(mi); MIS[folder] = mi
# DRESS 표(칸 → Fab 폴더)를 읽어 그 폴더 칸에 젖는 재질
src = open(os.path.join(ROOT, "tools/ue/ue_dress.py")).read()
DRESS = eval(src[src.index("DRESS = {") + 8: src.index("\n}\n", src.index("DRESS = {")) + 2])
done = []
for mn in MESHES:
    for p in EAL.list_assets("/Game/Blockout/" + mn, recursive=True, include_folder=False):
        mesh = EAL.load_asset(p)
        if not isinstance(mesh, unreal.StaticMesh): continue
        for i, sl in enumerate(mesh.get_editor_property("static_materials")):
            key = str(sl.get_editor_property("material_slot_name"))
            fab = DRESS.get(key) or DRESS.get(key[2:] if key.startswith("R_") else "")
            if fab in MIS: mesh.set_material(i, MIS[fab]); done.append(mn + ":" + key)
        EAL.save_loaded_asset(mesh)
open(unreal.Paths.project_saved_dir() + "wet_mats.txt", "w").write(", ".join(done))
