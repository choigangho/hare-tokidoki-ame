"""재질 계획(tools/ue/mat_plan.json, docs/design/v10/MATERIAL_PLAN_v10.md)을 언리얼에 입힘 — ue_dress.py 다음에 한 번.

    python3 tools/ue/uemcp.py py tools/ue/live/surface_mats.py
    (SURF_REBUILD=1: 그래프를 고쳤을 때만 M_Surface 다시 만듦 / SURF_ONLY=H_wall_mortar_a,W_rc: 몇 칸만 / SURF_FLAT=0: 단색 칸 안 건드림)

- M_Surface(부모 재질 하나): Fab 스캔 세 장(B·N·ORM)을 그대로 쓰되
  ① 크기: UV(2 m 한 장, glb.UV_TILE) × 2 / TileM → 스캔 한 장 = 실제 TileM m. TileM = 스캔 실제 크기(FabLibrary 메타데이터, 없으면 mat_plan.scan_m, 없으면 2) × 칸의 scale.
  ② 색 맞추기: 스캔 평균색(가장 작은 밉 = 1×1 픽셀)을 칸의 목표색(col)으로 옮김. Balance 0 = 스캔 그대로, 1 = 평균이 목표색과 같음(무늬·얼룩은 그대로).
     → 같은 Concrete_Wall 스캔을 쓰는 12칸이 칸마다 다른 밝기·색이 되고, 스캔마다 제각각인 밝기가 한 팔레트로 모임.
  ③ 거칠기: 스캔 평균 거칠기를 rough 로(같은 Balance).  ④ 큰 얼룩: 월드 MacroM m 크기 값 잡음으로 밝기 ±MacroAmt(넓은 옹벽·땅의 반복 줄임).
  ⑤ 금속도 0(스캔 쇠붙이 새까매짐 방지 — ue_dress.TUNE 과 같은 이유). AO 는 스캔 R.
- 칸마다 MI_Surf_<칸> 을 /Game/Asa/Surface 에 만들어 /Game/Blockout 아래 모든 정적 메시의 같은 이름 칸(R_ 앞붙임 포함)에 입힘.
- 건너뜀: X_*·W_grating(칠한 쇠 = live/paint_metal.py), 젖는 바닥 폴더(live/wet_mats.py 의 WET) — 그 칸은 wet_mats.py 가 같은 계획 값으로 MI_Wet_<칸> 을 입힘(문서 4절 ③).
- fab 이 없는 칸(문틀·유리·신사 주홍 등)은 가져올 때 만든 단색 재질의 BaseColorFactor·RoughnessFactor 만 계획 색으로(SURF_FLAT=0 이면 안 함).
"""
import os, re, json, glob, unreal

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
EAL = unreal.EditorAssetLibrary; MEL = unreal.MaterialEditingLibrary; AT = unreal.AssetToolsHelpers.get_asset_tools()
log = lambda *a: unreal.log("[surf] " + " ".join(str(x) for x in a))
PLAN = json.load(open(os.path.join(ROOT, "tools/ue/mat_plan.json")))
RULE = PLAN["rules"]
FAB_DIR = os.environ.get("FAB_DIR", os.path.expanduser("~/Library/Application Support/com.epicgames.eglv2/FabLibrary"))
ONLY = set(filter(None, os.environ.get("SURF_ONLY", "").split(",")))


def lin(hexc):
    c = [int(hexc[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    return [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c]


# ---------------------------------------------------------------- 1. 부모 재질 M_Surface
P = "/Game/Asa/M_Surface"
if not EAL.does_asset_exist(P) or os.environ.get("SURF_REBUILD"):
    if EAL.does_asset_exist(P): EAL.delete_asset(P)
    m = AT.create_asset("M_Surface", "/Game/Asa", unreal.Material, unreal.MaterialFactoryNew())
    X = lambda cls, x, y: MEL.create_material_expression(m, cls, x, y)

    def sp(name, v, y):
        e = X(unreal.MaterialExpressionScalarParameter, -1800, y); e.set_editor_property("parameter_name", name); e.set_editor_property("default_value", v); return e

    def custom(code, ins, out_type, x, y, desc):
        e = X(unreal.MaterialExpressionCustom, x, y); e.set_editor_property("code", code); e.set_editor_property("output_type", out_type)
        e.set_editor_property("description", desc)
        cis = []
        for n, _ in ins:
            ci = unreal.CustomInput(); ci.set_editor_property("input_name", n); cis.append(ci)
        e.set_editor_property("inputs", cis)
        for n, src in ins:
            node, pin = src if isinstance(src, tuple) else (src, "")
            MEL.connect_material_expressions(node, pin, e, n)
        return e

    # 기본 텍스처는 아무 Fab 스캔(MI 가 덮어씀)
    d0 = sorted(glob.glob(os.path.join(ROOT, "ue/Asagiri/Content/Fab/*/*/Textures/T_*_1K_B.uasset")))[0]
    base0 = "/Game/" + d0.split("/Content/")[1][:-len("B.uasset")]
    B = X(unreal.MaterialExpressionTextureObjectParameter, -1800, 0); B.set_editor_property("parameter_name", "BaseColor")
    B.set_editor_property("texture", EAL.load_asset(base0 + "B"))
    O = X(unreal.MaterialExpressionTextureObjectParameter, -1800, 250); O.set_editor_property("parameter_name", "ORM")
    O.set_editor_property("texture", EAL.load_asset(base0 + "ORM")); O.set_editor_property("sampler_type", unreal.MaterialSamplerType.SAMPLERTYPE_LINEAR_COLOR)
    tile, rot, bal = sp("TileM", 2.0, 500), sp("Rot90", 0.0, 560), sp("Balance", RULE["balance"], 620)
    rtar, nstr = sp("RoughTarget", 0.85, 680), sp("NormalStr", 1.0, 740)
    mm, ma = sp("MacroM", RULE["macro_m"], 800), sp("MacroAmt", RULE["macro_amt"], 860)
    tgt = X(unreal.MaterialExpressionVectorParameter, -1800, 920); tgt.set_editor_property("parameter_name", "Target")
    tgt.set_editor_property("default_value", unreal.LinearColor(0.35, 0.35, 0.33, 1))
    tc = X(unreal.MaterialExpressionTextureCoordinate, -1800, 1000)
    wp = X(unreal.MaterialExpressionWorldPosition, -1800, 1060)
    F2, F3, F1 = (unreal.CustomMaterialOutputType.CMOT_FLOAT2, unreal.CustomMaterialOutputType.CMOT_FLOAT3, unreal.CustomMaterialOutputType.CMOT_FLOAT1)
    # UV: 2 m 한 장 → TileM m 한 장(+ 90° 돌림: 판자·기와 방향이 스캔과 반대일 때)
    wproj = sp("WorldProj", 0.0, 1120)
    vn = X(unreal.MaterialExpressionVertexNormalWS, -1800, 1180)
    # WorldProj = 1(땅): 메시 UV 대신 픽셀마다 가장 센 법선 축으로 월드 투영(매끈한 격자의 비탈 줄무늬 없앰). 월드 cm ÷ 200 = 2 m 단위
    uv = custom("float2 u = UV; if (W > 0.5) { float3 a = abs(Nw); float3 p = WP / 200.0; u = (a.z >= max(a.x, a.y)) ? p.xy : ((a.x > a.y) ? p.yz : p.xz); }"
                "u *= 2.0 / max(T, 0.05); return R > 0.5 ? float2(u.y, -u.x) : u;",
                [("UV", tc), ("T", tile), ("R", rot), ("W", wproj), ("WP", wp), ("Nw", vn)], F2, -1400, 1000, "SurfUV")
    N = X(unreal.MaterialExpressionTextureSampleParameter2D, -1100, 500); N.set_editor_property("parameter_name", "Normal")
    N.set_editor_property("sampler_type", unreal.MaterialSamplerType.SAMPLERTYPE_NORMAL)
    N.set_editor_property("texture", EAL.load_asset(base0 + "N"))
    MEL.connect_material_expressions(uv, "", N, "UVs")
    # 색: 스캔 × (목표 ÷ 스캔 평균)^Balance 비슷하게(선형 섞기) × 큰 얼룩
    col = custom(
        "float3 c = Texture2DSample(B, BSampler, UV).rgb;"
        "float3 avg = Texture2DSampleLevel(B, BSampler, float2(0.5, 0.5), 12.0).rgb;"
        "c *= lerp(float3(1, 1, 1), Tgt / max(avg, 0.02), Bal);"
        "float2 p = WP.xy / max(MM * 100.0, 1.0); float2 i = floor(p); float2 f = frac(p); f = f * f * (3.0 - 2.0 * f);"
        "float a = frac(sin(dot(i, float2(127.1, 311.7))) * 43758.5453);"
        "float b = frac(sin(dot(i + float2(1, 0), float2(127.1, 311.7))) * 43758.5453);"
        "float d = frac(sin(dot(i + float2(0, 1), float2(127.1, 311.7))) * 43758.5453);"
        "float e = frac(sin(dot(i + float2(1, 1), float2(127.1, 311.7))) * 43758.5453);"
        "float n = lerp(lerp(a, b, f.x), lerp(d, e, f.x), f.y);"
        "return saturate(c * (1.0 + MA * (n * 2.0 - 1.0)));",
        [("B", B), ("UV", uv), ("Tgt", tgt), ("Bal", bal), ("WP", wp), ("MM", mm), ("MA", ma)], F3, -500, 0, "SurfColor")
    rgh = custom(
        "float r = Texture2DSample(O, OSampler, UV).g; float ra = Texture2DSampleLevel(O, OSampler, float2(0.5, 0.5), 12.0).g;"
        "return saturate(r * lerp(1.0, RT / max(ra, 0.05), Bal));",
        [("O", O), ("UV", uv), ("RT", rtar), ("Bal", bal)], F1, -500, 300, "SurfRough")
    ao = custom("return Texture2DSample(O, OSampler, UV).r;", [("O", O), ("UV", uv)], F1, -500, 450, "SurfAO")
    nrm = custom("float3 n = Nm; n.xy *= S; return normalize(n);", [("Nm", (N, "RGB")), ("S", nstr)], F3, -500, 600, "SurfNormal")
    MEL.connect_material_property(col, "", unreal.MaterialProperty.MP_BASE_COLOR)
    MEL.connect_material_property(rgh, "", unreal.MaterialProperty.MP_ROUGHNESS)
    MEL.connect_material_property(nrm, "", unreal.MaterialProperty.MP_NORMAL)
    MEL.connect_material_property(ao, "", unreal.MaterialProperty.MP_AMBIENT_OCCLUSION)
    zero = X(unreal.MaterialExpressionConstant, -500, 750)
    MEL.connect_material_property(zero, "", unreal.MaterialProperty.MP_METALLIC)
    MEL.recompile_material(m); EAL.save_loaded_asset(m)
    log("built", P)
M = EAL.load_asset(P)


# ---------------------------------------------------------------- 2. 스캔 실제 크기(FabLibrary 메타데이터 → mat_plan.scan_m → 2 m)
def scan_size(folder):
    if folder in PLAN.get("scan_m", {}): return PLAN["scan_m"][folder], "plan"
    key = folder.replace("_", " ").lower()
    for d in glob.glob(os.path.join(FAB_DIR, "*")):
        nm = re.sub(r"[^A-Za-z0-9]+", " ", os.path.basename(d).rsplit("-", 1)[0]).strip().lower()
        if nm != re.sub(r" \d+$", "", key): continue
        for j in glob.glob(os.path.join(d, "**", "*.json"), recursive=True):
            try: t = open(j, encoding="utf-8", errors="ignore").read()
            except Exception: continue
            mm = re.search(r'"(?:physicalSize|scanArea|physical_size|size)"\s*:\s*"?\s*(\d+(?:\.\d+)?)\s*(?:m)?\s*[xX×]\s*(\d+(?:\.\d+)?)', t)
            if mm: return max(float(mm.group(1)), float(mm.group(2))), os.path.basename(j)
    return 2.0, "default"


def fabtex(folder):
    f = sorted(glob.glob(os.path.join(ROOT, "ue/Asagiri/Content/Fab", folder, "*", "Textures", "T_*_1K_B.uasset")))
    if not f: return None
    base = "/Game/" + f[0].split("/Content/")[1][:-len("B.uasset")]
    tx = [EAL.load_asset(base + k) for k in ("B", "N", "ORM")]
    return tx if all(tx) else None


# ---------------------------------------------------------------- 3. 칸마다 MI
src = open(os.path.join(ROOT, "tools/ue/ue_dress.py")).read()
DRESS = eval(src[src.index("DRESS = {") + 8: src.index("\n}\n", src.index("DRESS = {")) + 2])
wsrc = open(os.path.join(ROOT, "tools/ue/live/wet_mats.py")).read()
WET = eval(re.search(r"^WET = (\{.*?\})", wsrc, re.M).group(1)) if not os.environ.get("SURF_WET") else {}
MIS, report, skipped = {}, [], []
for slot, e in PLAN["slots"].items():
    if ONLY and slot not in ONLY: continue
    if slot.startswith("X_") or slot == "W_grating": continue
    folder = e.get("fab") if e.get("fab") and fabtex(e["fab"]) else DRESS.get(slot)
    if not folder: continue
    if folder in WET: skipped.append(slot); continue
    tx = fabtex(folder)
    if not tx: log("no textures", slot, folder); continue
    sm, how = scan_size(folder)
    tm = sm * e.get("scale", 1.0)
    name = "MI_Surf_" + slot
    p = "/Game/Asa/Surface/" + name
    mi = EAL.load_asset(p) if EAL.does_asset_exist(p) else AT.create_asset(name, "/Game/Asa/Surface", unreal.MaterialInstanceConstant, unreal.MaterialInstanceConstantFactoryNew())
    mi.set_editor_property("parent", M)
    for k, t in zip(("BaseColor", "Normal", "ORM"), tx): MEL.set_material_instance_texture_parameter_value(mi, k, t)
    c = lin(e["col"])
    MEL.set_material_instance_vector_parameter_value(mi, "Target", unreal.LinearColor(c[0], c[1], c[2], 1))
    for k, v in (("TileM", tm), ("Rot90", e.get("rot90", 0)), ("Balance", e.get("balance", RULE["balance"])), ("RoughTarget", e["rough"]),
                 ("NormalStr", e.get("normal", 1.0)), ("WorldProj", e.get("world", 0)), ("MacroAmt", e.get("macro", RULE["macro_amt"]))):
        MEL.set_material_instance_scalar_parameter_value(mi, k, float(v))
    EAL.save_loaded_asset(mi); MIS[slot] = mi
    report.append(f"{slot}\t{folder}\tTileM={tm:.2f}({how})\t{e['col']}\trough={e['rough']}")

# ---------------------------------------------------------------- 4. 메시 칸에 입히기(+ 단색 칸 색 맞추기)
flat = os.environ.get("SURF_FLAT", "1") != "0"
done, flats = [], []
for p in EAL.list_assets("/Game/Blockout", recursive=True, include_folder=False):
    a = EAL.load_asset(p)
    if isinstance(a, unreal.StaticMesh):
        ch = False
        for i, sl in enumerate(a.get_editor_property("static_materials")):
            key = str(sl.get_editor_property("material_slot_name"))
            k2 = key[2:] if key.startswith("R_") else key
            if k2 in MIS: a.set_material(i, MIS[k2]); ch = True; done.append(k2)
        if ch: EAL.save_loaded_asset(a)
    elif flat and isinstance(a, unreal.MaterialInstanceConstant):
        k2 = a.get_name()[2:] if a.get_name().startswith("R_") else a.get_name()
        e = PLAN["slots"].get(k2)
        if e and not e.get("fab") and (not ONLY or k2 in ONLY):
            c = lin(e["col"])
            MEL.set_material_instance_vector_parameter_value(a, "BaseColorFactor", unreal.LinearColor(c[0], c[1], c[2], 1))
            MEL.set_material_instance_scalar_parameter_value(a, "RoughnessFactor", float(e["rough"]))
            EAL.save_loaded_asset(a); flats.append(k2)
out = os.path.join(unreal.Paths.project_saved_dir(), "surface_mats.txt")
open(out, "w").write("\n".join(report) + "\n\nwet 쪽에 남긴 칸: " + ", ".join(skipped) + "\n단색 칸: " + ", ".join(sorted(set(flats))) + "\n")
log("MI", len(MIS), "slots dressed", len(set(done)), "flat", len(set(flats)), "wet-skipped", len(skipped), "report", out)
