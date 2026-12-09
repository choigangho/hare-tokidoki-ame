"""칠한 쇠(가드레일·파이프 난간·철망) 재질 — 퀵셀 녹슨 쇠판 스캔을 밑에 깔고 그 위에 칠.

    python3 tools/ue/uemcp.py py tools/ue/live/paint_metal.py      (ue_dress.py 끝에서도 부름)
- M_PaintMetal: 칠 색(Paint) 위로, 스캔(Rusty_Metal_Sheet)의 붉은 기가 센 곳만 녹(RustAmt)으로 드러남.
  스캔 밝기로 때(Grime) — 칠이 고르게 하얗지 않고 비 맞은 얼룩이 남음. 녹 난 곳은 거칠고 울퉁불퉁(노멀).
- 칸별 칠 색·녹 정도는 PAINT 표. SM_Walls 의 X_* 칸에 입힘.
"""
import unreal
EAL = unreal.EditorAssetLibrary; MEL = unreal.MaterialEditingLibrary; AT = unreal.AssetToolsHelpers.get_asset_tools()
D = "/Game/Fab/Rusty_Metal_Sheet/tj4neinbw_tier_3/Textures/"
TB, TN, TO = (EAL.load_asset(D + f"T_tj4neinbw_1K_{k}") for k in ("B", "N", "ORM"))
# 칸: (칠 색 sRGB, 녹, 때)
PAINT = {
    "X_guardrail": ((0.92, 0.92, 0.89), 0.55, 0.45),      # 흰 W 물결판·기둥: 이음매·기둥 밑 녹, 빗물 때
    "X_pipe_galv": ((0.64, 0.66, 0.67), 0.25, 0.55),      # 아연 도금 회색
    "X_pipe_rail": ((0.55, 0.58, 0.60), 0.35, 0.55),
    "X_handrail": ((0.56, 0.59, 0.62), 0.2, 0.5),
    "X_wall_handrail": ((0.64, 0.65, 0.67), 0.2, 0.5),
    "X_pipe_green": ((0.30, 0.47, 0.32), 0.45, 0.5),
    "X_kawa_rail": ((0.17, 0.45, 0.20), 0.5, 0.5),
    "X_pipe_cream": ((0.90, 0.85, 0.74), 0.45, 0.45),
    "X_bridge_rail": ((0.42, 0.46, 0.50), 0.4, 0.55),
    "X_culvert_rail": ((0.42, 0.44, 0.46), 0.6, 0.6),
    "X_rail_fence": ((0.22, 0.23, 0.25), 0.5, 0.4),
    "X_fall_fence": ((0.47, 0.53, 0.47), 0.4, 0.5),
    "X_mesh_fence": ((0.47, 0.53, 0.55), 0.35, 0.5),
    "X_alu_lattice": ((0.83, 0.83, 0.81), 0.0, 0.4),       # 알루미늄: 녹 없음
    "X_ladder": ((0.38, 0.36, 0.33), 0.8, 0.6),
    "W_grating": ((0.20, 0.20, 0.20), 0.7, 0.5),
    "X_reflector": ((0.96, 0.45, 0.06), 0.0, 0.25),         # 주황 반사판(視線誘導標)
}
import os
P = "/Game/Asa/M_PaintMetal"
if EAL.does_asset_exist(P) and not os.environ.get("PAINT_REBUILD"):
    m = EAL.load_asset(P)       # 그래프를 고쳤을 때만 PAINT_REBUILD=1 (지우고 다시 만들면 셰이더를 새로 구움)
else:
    if EAL.does_asset_exist(P): EAL.delete_asset(P)
    m = AT.create_asset("M_PaintMetal", "/Game/Asa", unreal.Material, unreal.MaterialFactoryNew())
    X = lambda cls, x, y: MEL.create_material_expression(m, cls, x, y)
    def tex(t, y, normal=False):
        e = X(unreal.MaterialExpressionTextureSample, -1400, y); e.set_editor_property("texture", t)
        if normal: e.set_editor_property("sampler_type", unreal.MaterialSamplerType.SAMPLERTYPE_NORMAL)
        return e
    def sp(name, v, y):
        e = X(unreal.MaterialExpressionScalarParameter, -1400, y); e.set_editor_property("parameter_name", name); e.set_editor_property("default_value", v); return e
    def op(cls, a, b, x, y, ai="", bi=""):
        e = X(cls, x, y); MEL.connect_material_expressions(a, ai, e, "A"); MEL.connect_material_expressions(b, bi, e, "B"); return e
    def const(v, x, y):
        e = X(unreal.MaterialExpressionConstant, x, y); e.set_editor_property("r", v); return e
    B, N, O = tex(TB, 0), tex(TN, 300, True), tex(TO, 600)
    paint = X(unreal.MaterialExpressionVectorParameter, -1400, -300); paint.set_editor_property("parameter_name", "Paint"); paint.set_editor_property("default_value", unreal.LinearColor(0.8, 0.8, 0.78, 1))
    rust_amt, grime_amt = sp("RustAmt", 0.5, 900), sp("Grime", 0.5, 1000)
    # 녹 마스크 = saturate((R - B - 0.12) * 6) * RustAmt
    rb = op(unreal.MaterialExpressionSubtract, B, B, -1150, 0, "R", "B")
    rb2 = op(unreal.MaterialExpressionSubtract, rb, const(0.12, -1150, 120), -1000, 0)
    rb3 = op(unreal.MaterialExpressionMultiply, rb2, const(6.0, -1000, 120), -880, 0)
    sat = X(unreal.MaterialExpressionSaturate, -760, 0); MEL.connect_material_expressions(rb3, "", sat, "")
    mask = op(unreal.MaterialExpressionMultiply, sat, rust_amt, -640, 0)
    # 때: 스캔 밝기(G)로 칠을 어둡게 = lerp(1, G*1.5, Grime)
    g15 = op(unreal.MaterialExpressionMultiply, B, const(1.5, -1150, 260), -1000, 220, "G")
    dirt = X(unreal.MaterialExpressionLinearInterpolate, -880, 220)
    MEL.connect_material_expressions(const(1.0, -1000, 300), "", dirt, "A"); MEL.connect_material_expressions(g15, "", dirt, "B"); MEL.connect_material_expressions(grime_amt, "", dirt, "Alpha")
    dsat = X(unreal.MaterialExpressionSaturate, -760, 220); MEL.connect_material_expressions(dirt, "", dsat, "")
    painted = op(unreal.MaterialExpressionMultiply, paint, dsat, -640, -200)
    base = X(unreal.MaterialExpressionLinearInterpolate, -400, -100)
    MEL.connect_material_expressions(painted, "", base, "A"); MEL.connect_material_expressions(B, "RGB", base, "B"); MEL.connect_material_expressions(mask, "", base, "Alpha")
    MEL.connect_material_property(base, "", unreal.MaterialProperty.MP_BASE_COLOR)
    rough = X(unreal.MaterialExpressionLinearInterpolate, -400, 400)
    MEL.connect_material_expressions(const(0.42, -640, 400), "", rough, "A"); MEL.connect_material_expressions(O, "G", rough, "B"); MEL.connect_material_expressions(mask, "", rough, "Alpha")
    MEL.connect_material_property(rough, "", unreal.MaterialProperty.MP_ROUGHNESS)
    nrm = X(unreal.MaterialExpressionLinearInterpolate, -400, 250)
    flat = X(unreal.MaterialExpressionConstant3Vector, -640, 250); flat.set_editor_property("constant", unreal.LinearColor(0, 0, 1, 1))
    na = op(unreal.MaterialExpressionAdd, mask, const(0.25, -760, 330), -640, 330)
    MEL.connect_material_expressions(flat, "", nrm, "A"); MEL.connect_material_expressions(N, "RGB", nrm, "B"); MEL.connect_material_expressions(na, "", nrm, "Alpha")
    MEL.connect_material_property(nrm, "", unreal.MaterialProperty.MP_NORMAL)
    MEL.connect_material_property(const(0.0, -400, 550), "", unreal.MaterialProperty.MP_METALLIC)
    MEL.connect_material_property(O, "R", unreal.MaterialProperty.MP_AMBIENT_OCCLUSION)
    MEL.recompile_material(m); EAL.save_loaded_asset(m)

def srgb(c): return unreal.LinearColor(*[(v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4) for v in c], 1)
MIS = {}
for k, (col, rust, grime) in PAINT.items():
    p = "/Game/Asa/MI_Paint_" + k
    mi = EAL.load_asset(p) if EAL.does_asset_exist(p) else AT.create_asset("MI_Paint_" + k, "/Game/Asa", unreal.MaterialInstanceConstant, unreal.MaterialInstanceConstantFactoryNew())
    mi.set_editor_property("parent", m)
    MEL.set_material_instance_vector_parameter_value(mi, "Paint", srgb(col))
    MEL.set_material_instance_scalar_parameter_value(mi, "RustAmt", rust)
    MEL.set_material_instance_scalar_parameter_value(mi, "Grime", grime)
    EAL.save_loaded_asset(mi); MIS[k] = mi
done = []
for p in EAL.list_assets("/Game/Blockout/SM_Walls", recursive=True, include_folder=False):
    mesh = EAL.load_asset(p)
    if not isinstance(mesh, unreal.StaticMesh): continue
    for i, sl in enumerate(mesh.get_editor_property("static_materials")):
        key = str(sl.get_editor_property("material_slot_name"))
        if key in MIS: mesh.set_material(i, MIS[key]); done.append(key)
    EAL.save_loaded_asset(mesh)
unreal.log("[paint_metal] " + ", ".join(done))
open(unreal.Paths.project_saved_dir() + "paint_metal.txt", "w").write(", ".join(done))
