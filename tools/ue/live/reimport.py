"""켜져 있는 에디터에서 Import/*.glb 몇 개만 다시 가져와 맵에 반영(맵은 그대로). 기본: SM_Houses, SM_Buildings.
    REIMPORT="SM_Houses,SM_Buildings" python3 tools/ue/uemcp.py py tools/ue/live/reimport.py
    DRESS_MESHES="SM_Terrain,SM_Paths,SM_Buildings,SM_Walls,SM_Houses" … 로 다른 메시 재질도 다시 입힘(uemcp 가 환경변수를 넘김)
"""
import os, unreal
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
NAMES = os.environ.get("REIMPORT", "SM_Houses,SM_Buildings").split(",")
EAL = unreal.EditorAssetLibrary
eas = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
tasks = []
for n in NAMES:
    t = unreal.AssetImportTask(); t.filename = os.path.join(ROOT, "ue/Asagiri/Import", n + ".glb")
    t.destination_path = "/Game/Blockout/" + n; t.automated = True; t.replace_existing = True; t.save = True
    tasks.append(t)
unreal.AssetToolsHelpers.get_asset_tools().import_asset_tasks(tasks)
acts = {a.get_actor_label(): a for a in eas.get_all_level_actors()}
for n in NAMES:
    mesh = next((EAL.load_asset(p) for p in EAL.list_assets("/Game/Blockout/" + n, recursive=True) if isinstance(EAL.load_asset(p), unreal.StaticMesh)), None)
    if not mesh: print("no mesh", n); continue
    bs = mesh.get_editor_property("body_setup")
    if bs: bs.set_editor_property("collision_trace_flag", unreal.CollisionTraceFlag.CTF_USE_COMPLEX_AS_SIMPLE)
    if n != "SM_Terrain":   # 포워드 렌더링에선 나니트가 안 그려지고 단순화된 대체 메시가 보임 → 집 창 등이 사라짐
        ns = mesh.get_editor_property("nanite_settings"); ns.enabled = False; mesh.set_editor_property("nanite_settings", ns)
    try:   # UV 32비트로(기본 16비트는 큰 UV 를 25 cm 칸으로 뭉갬 — glb.py 가 UV 를 0 근처로 옮겼지만 관·땅처럼 큰 덩어리 대비)
        SMS = unreal.get_editor_subsystem(unreal.StaticMeshEditorSubsystem)
        bs_ = SMS.get_lod_build_settings(mesh, 0); bs_.set_editor_property("use_full_precision_u_vs", True); SMS.set_lod_build_settings(mesh, 0, bs_)
    except Exception as e: print("full precision UV 설정 실패", n, e)
    EAL.save_loaded_asset(mesh)
    if n not in acts:
        a = eas.spawn_actor_from_object(mesh, unreal.Vector(0, 0, 0)); a.set_actor_label(n); a.set_folder_path("Blockout")
    else:
        acts[n].get_component_by_class(unreal.StaticMeshComponent).set_static_mesh(mesh)
    if n in ("SM_FarLand", "SM_BgShells", "SM_BgTrees", "SM_Landmarks"):   # 멀고 못 걸음 → 충돌·그림자 끔(SCENERY_v10.md 2절)
        a = next(x for x in eas.get_all_level_actors() if x.get_actor_label() == n)
        c = a.get_component_by_class(unreal.StaticMeshComponent)
        c.set_collision_enabled(unreal.CollisionEnabled.NO_COLLISION); c.set_editor_property("cast_shadow", False)
    print("reimported", n, mesh.get_num_triangles(0) if hasattr(mesh, "get_num_triangles") else "")
# 다시 가져오면 블록아웃 단색 재질이 예전 색으로 남음(replace_existing 이 재질은 안 덮음) → glb 의 색(BaseColorFactor)으로 다시 칠함
import json, struct
MEL = unreal.MaterialEditingLibrary
for n in NAMES:
    b = open(os.path.join(ROOT, "ue/Asagiri/Import", n + ".glb"), "rb").read(); L = struct.unpack("<I", b[12:16])[0]
    col = {m["name"]: m.get("pbrMetallicRoughness", {}).get("baseColorFactor") for m in json.loads(b[20:20 + L]).get("materials", [])}
    for p in EAL.list_assets("/Game/Blockout/" + n, recursive=True, include_folder=False):
        a = EAL.load_asset(p)
        if isinstance(a, unreal.MaterialInstanceConstant) and col.get(a.get_name()):
            MEL.set_material_instance_vector_parameter_value(a, "BaseColorFactor", unreal.LinearColor(*col[a.get_name()])); EAL.save_loaded_asset(a)
os.environ["DRESS_SKIP_IMPORT"] = "1"; os.environ.setdefault("DRESS_MESHES", ",".join(NAMES))
H = os.path.join(ROOT, "tools/ue")
exec(compile(open(os.path.join(H, "ue_dress.py")).read(), "ue_dress.py", "exec"), {"__file__": os.path.join(H, "ue_dress.py"), "__name__": "__main__"})
unreal.get_editor_subsystem(unreal.LevelEditorSubsystem).save_current_level()
print("saved level")
