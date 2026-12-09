"""Fab 3D 식물·바위를 맵에 쓸 수 있게 손질(켜 둔 에디터에서, 한 번만 / 새 식물 받았을 때).

    python3 tools/ue/uemcp.py py tools/ue/live/foliage_prep.py

- glTF 가 식물 잎을 불투명(BLEND→Opaque)으로 가져와 네모 판이 보임 → 마스크·양면 재질 M_FabFoliage 를 만들고
  식물마다 MI_<kit>_Fol(색+투명도 B-O 그림, 노멀 N)을 입힘. B-O 그림은 glTF 가 안 가져와서 여기서 따로 가져옴.
- 변형(VarA…)마다 따로 들어온 _LOD1·_LOD2 메시를 그 변형의 LOD 1·2 로 붙임(판자 LOD 는 버림). 나니트 끔. 충돌 끔(식물).
- 나니트를 끄고 보니 max_tri(fab_kits.json, 기본 5000)보다 무거운 변형은 엔진 줄이기로 LOD0 부터 다시 만듦(reduce).
- 바위·소품은 나니트만 끄고 원래 재질 그대로.
종류(kit)는 tools/ue/fab_kits.json 하나에서 읽음(make_scatter.py·scatter.py 와 같이 씀). SCATTER_ONLY="a,b" 면 그 종류만.
"""
import os, glob, json, unreal
EAL = unreal.EditorAssetLibrary
MEL = unreal.MaterialEditingLibrary
AT = unreal.AssetToolsHelpers.get_asset_tools()
FAB = os.path.expanduser("~/Library/Application Support/com.epicgames.eglv2/FabLibrary")
H = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SPEC = json.load(open(os.path.join(H, "fab_kits.json")))["kits"]
ONLY = [k for k in os.environ.get("SCATTER_ONLY", "").split(",") if k]
KITS = {k: v["folder"] for k, v in SPEC.items() if not ONLY or k in ONLY}
ROCKS = {k for k, v in SPEC.items() if v["type"] != "plant"}      # 바위·소품: 나니트만 끄고 원래 재질
SH = "/Game/Fab/_Shared"


def master():
    p = SH + "/M_FabFoliage"
    if EAL.does_asset_exist(p):
        m = EAL.load_asset(p)
        if m.get_editor_property("used_with_instanced_static_meshes"): return m
        EAL.delete_asset(p)            # 예전 판(기본 그림·인스턴스 사용 표시 없음 → 컴파일 실패)은 새로 만듦
    m = AT.create_asset("M_FabFoliage", SH, unreal.Material, unreal.MaterialFactoryNew())
    m.set_editor_property("blend_mode", unreal.BlendMode.BLEND_MASKED)
    m.set_editor_property("two_sided", True)
    m.set_editor_property("opacity_mask_clip_value", 0.4)
    m.set_editor_property("used_with_instanced_static_meshes", True)   # 폴리지(인스턴스) 없으면 기본 재질로 바뀜
    bo = MEL.create_material_expression(m, unreal.MaterialExpressionTextureSampleParameter2D, -500, 0)
    bo.set_editor_property("parameter_name", "BO"); bo.set_editor_property("texture", unreal.load_asset("/Engine/EngineResources/DefaultTexture"))
    n = MEL.create_material_expression(m, unreal.MaterialExpressionTextureSampleParameter2D, -500, 300)
    n.set_editor_property("parameter_name", "N"); n.set_editor_property("sampler_type", unreal.MaterialSamplerType.SAMPLERTYPE_NORMAL)
    n.set_editor_property("texture", unreal.load_asset("/Engine/EngineMaterials/DefaultNormal"))
    tint = MEL.create_material_expression(m, unreal.MaterialExpressionVectorParameter, -500, -200)
    tint.set_editor_property("parameter_name", "Tint"); tint.set_editor_property("default_value", unreal.LinearColor(1, 1, 1, 1))
    mul = MEL.create_material_expression(m, unreal.MaterialExpressionMultiply, -200, -50)
    MEL.connect_material_expressions(bo, "RGB", mul, "A"); MEL.connect_material_expressions(tint, "RGB", mul, "B")
    rough = MEL.create_material_expression(m, unreal.MaterialExpressionScalarParameter, -200, 150)
    rough.set_editor_property("parameter_name", "Roughness"); rough.set_editor_property("default_value", 0.8)
    spec = MEL.create_material_expression(m, unreal.MaterialExpressionConstant, -200, 220); spec.set_editor_property("r", 0.25)
    MEL.connect_material_property(mul, "", unreal.MaterialProperty.MP_BASE_COLOR)
    MEL.connect_material_property(bo, "A", unreal.MaterialProperty.MP_OPACITY_MASK)
    MEL.connect_material_property(n, "RGB", unreal.MaterialProperty.MP_NORMAL)
    MEL.connect_material_property(rough, "", unreal.MaterialProperty.MP_ROUGHNESS)
    MEL.connect_material_property(spec, "", unreal.MaterialProperty.MP_SPECULAR)
    MEL.recompile_material(m); EAL.save_loaded_asset(m)
    return m


def tex(folder, code, suffix):
    """/Game/Fab/<folder>/<code>_tier_3/Textures/T_<code>_1K_<suffix>; 없으면 FabLibrary 에서 png 를 가져옴."""
    d = "/Game/Fab/%s/%s_tier_3/Textures" % (folder, code)
    p = "%s/T_%s_1K_%s" % (d, code, suffix.replace("-", "_"))
    for cand in (p, "%s/T_%s_1K_%s" % (d, code, suffix)):
        if EAL.does_asset_exist(cand): return EAL.load_asset(cand)
    src = glob.glob(os.path.join(FAB, "*", "*", "Textures", "T_%s_1K_%s.*" % (code, suffix)))
    if not src: print("no source tex", code, suffix); return None
    t = unreal.AssetImportTask(); t.filename = src[0]; t.destination_path = d; t.automated = True; t.replace_existing = True; t.save = True
    AT.import_asset_tasks([t])
    for a in EAL.list_assets(d, recursive=False, include_folder=False):
        if ("1K_" + suffix.replace("-", "_")) in a or ("1K_" + suffix) in a: return EAL.load_asset(a)
    print("import failed", src[0]); return None


SMS = unreal.get_editor_subsystem(unreal.StaticMeshEditorSubsystem)


def reduce(m, cap):
    """나니트를 끄면 원본(수만~수십만 삼각형)이 그대로 나옴 → LOD0 을 cap 아래로 줄이고 LOD1·2 는 그 절반·4분의 1.
    (따로 들어온 _LOD1·_LOD2 메시도 원본이 무거워서 안 씀) 줄이는 비율은 앞 LOD 기준으로 이어짐."""
    n0 = m.get_num_triangles(0)
    SMS.remove_lods(m)
    o = unreal.StaticMeshReductionOptions(); o.auto_compute_lod_screen_size = True
    rs = []
    for pct in (cap * 0.9 / n0, 0.5, 0.25):
        r = unreal.StaticMeshReductionSettings(); r.percent_triangles = pct; r.screen_size = 1.0; rs.append(r)
    o.reduction_settings = rs
    SMS.set_lods(m, o)


M = master()
SEEN = set()
for kit, folder in KITS.items():
    if folder in SEEN: continue                          # 같은 폴더를 두 종류가 씀(hedge = Boxwood 등) → 한 번만 손질
    SEEN.add(folder)
    if not EAL.does_directory_exist("/Game/Fab/" + folder): print("not yet", kit, folder); continue   # 아직 안 받은 새 종류
    meshes = {}
    for p in EAL.list_assets("/Game/Fab/" + folder, recursive=True, include_folder=False):
        a = EAL.load_asset(p)
        if isinstance(a, unreal.StaticMesh): meshes[a.get_name()] = a
    base = sorted(n for n in meshes if "_LOD" not in n)
    if not base: print("no meshes", kit); continue
    code = base[0].split("_")[1]
    mi = None
    if kit not in ROCKS:
        mip = "/Game/Fab/%s/MI_%s_Fol" % (folder, kit)
        mi = EAL.load_asset(mip) if EAL.does_asset_exist(mip) else \
            AT.create_asset("MI_%s_Fol" % kit, "/Game/Fab/" + folder, unreal.MaterialInstanceConstant, unreal.MaterialInstanceConstantFactoryNew())
        mi.set_editor_property("parent", M)
        bo, nn = tex(folder, code, "B-O"), tex(folder, code, "N")
        if bo:
            bo.set_editor_property("srgb", True)
            MEL.set_material_instance_texture_parameter_value(mi, "BO", bo)
        if nn: MEL.set_material_instance_texture_parameter_value(mi, "N", nn)
        EAL.save_loaded_asset(mi)
    done = []
    for b in base:
        m = meshes[b]
        if kit not in ROCKS and m.get_num_lods() == 1:
            for i in (1, 2):
                src = meshes.get("%s_LOD%d" % (b, i))
                if src and src.get_num_triangles(0) > 12:   # 판자(billboard) LOD 는 버림
                    SMS.set_lod_from_static_mesh(m, i, src, 0, True)
        ns = m.get_editor_property("nanite_settings"); ns.enabled = False; m.set_editor_property("nanite_settings", ns)
        cap = SPEC[kit].get("max_tri", 5000)
        if kit not in ROCKS and m.get_num_triangles(0) > cap:
            reduce(m, cap)
        if mi:
            for s in range(len(m.static_materials)): m.set_material(s, mi)
            bs = m.get_editor_property("body_setup")
            if bs: bs.set_editor_property("collision_trace_flag", unreal.CollisionTraceFlag.CTF_USE_SIMPLE_AS_COMPLEX)
        EAL.save_loaded_asset(m)
        done.append("%s(%d lod, %d tri)" % (b, m.get_num_lods(), m.get_num_triangles(0)))
    print("[fol]", kit, done)
