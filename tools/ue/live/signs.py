"""간판 글씨 붙이기(켜 둔 에디터): make_signs.py 의 PNG 를 텍스처로 가져와 간판 판 앞에 얇은 판으로 세움.

    python3 tools/ue/make_meshes.py && python3 tools/ue/make_signs.py
    python3 tools/ue/uemcp.py py tools/ue/live/signs.py
- 액터 이름 SIGN_<건물>_<n>, 폴더 Signs. 다시 돌리면 지우고 새로 놓음.
"""
import os, json, math, unreal
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
IMP = os.path.join(ROOT, "ue/Asagiri/Import")
PLAN = json.load(open(os.path.join(IMP, "signs_plan.json")))
EAL = unreal.EditorAssetLibrary; MEL = unreal.MaterialEditingLibrary; AT = unreal.AssetToolsHelpers.get_asset_tools()
eas = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)

base = "/Game/Asa/M_AsaSign"
if not EAL.does_asset_exist(base):
    m = AT.create_asset("M_AsaSign", "/Game/Asa", unreal.Material, unreal.MaterialFactoryNew())
    t = MEL.create_material_expression(m, unreal.MaterialExpressionTextureSampleParameter2D, -500, 0)
    t.set_editor_property("parameter_name", "Tex")
    MEL.connect_material_property(t, "RGB", unreal.MaterialProperty.MP_BASE_COLOR)
    r = MEL.create_material_expression(m, unreal.MaterialExpressionConstant, -300, 200); r.set_editor_property("r", 0.62)
    MEL.connect_material_property(r, "", unreal.MaterialProperty.MP_ROUGHNESS)
    MEL.recompile_material(m); EAL.save_asset(base)
bm = EAL.load_asset(base)

tasks = []
for s in PLAN:
    t = unreal.AssetImportTask(); t.filename = os.path.join(IMP, "signs", s["tex"] + ".png")
    t.destination_path = "/Game/Asa/Signs"; t.automated = True; t.replace_existing = True; t.save = True; tasks.append(t)
AT.import_asset_tasks(tasks)

for a in eas.get_all_level_actors():
    if a.get_actor_label().startswith("SIGN_"): eas.destroy_actor(a)
plane = EAL.load_asset("/Engine/BasicShapes/Plane.Plane")
for s in PLAN:
    tex = EAL.load_asset("/Game/Asa/Signs/" + s["tex"])
    mi_path = "/Game/Asa/Signs/MI_" + s["tex"]
    mi = EAL.load_asset(mi_path) if EAL.does_asset_exist(mi_path) else AT.create_asset("MI_" + s["tex"], "/Game/Asa/Signs", unreal.MaterialInstanceConstant, unreal.MaterialInstanceConstantFactoryNew())
    MEL.set_material_instance_parent(mi, bm)
    MEL.set_material_instance_texture_parameter_value(mi, "Tex", tex)
    EAL.save_asset(mi_path)
    nx, ny = s["n"][0], -s["n"][1]                               # 설계 → 언리얼(Y 뒤집음)
    c = s["c"]; loc = unreal.Vector(c[0] * 100 + nx * 1.5, -c[1] * 100 + ny * 1.5, c[2] * 100)
    # 판(XY 평면, 위 +Z) → 앞(+Z)이 간판 바깥, 가로(X)가 벽 따라, 세로(Y)가 위
    yaw = math.degrees(math.atan2(ny, nx))
    rot = unreal.Rotator(roll=90.0, pitch=0.0, yaw=yaw + 90.0)
    a = eas.spawn_actor_from_object(plane, loc, rot)
    a.set_actor_label("SIGN_%s" % s["tex"][7:]); a.set_folder_path("Signs")
    a.set_actor_scale3d(unreal.Vector(s["w"] * 0.98, s["h"] * 0.9, 1))
    smc = a.static_mesh_component; smc.set_material(0, mi); smc.set_collision_enabled(unreal.CollisionEnabled.NO_COLLISION)
    smc.set_editor_property("cast_shadow", False)
    print("[sign]", s["tex"], [round(v) for v in (loc.x, loc.y, loc.z)], round(yaw))
unreal.EditorLevelLibrary.save_current_level()
