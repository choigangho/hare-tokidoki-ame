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
    EAL.save_loaded_asset(mesh)
    if n not in acts:
        a = eas.spawn_actor_from_object(mesh, unreal.Vector(0, 0, 0)); a.set_actor_label(n); a.set_folder_path("Blockout")
    else:
        acts[n].get_component_by_class(unreal.StaticMeshComponent).set_static_mesh(mesh)
    print("reimported", n, mesh.get_num_triangles(0) if hasattr(mesh, "get_num_triangles") else "")
os.environ["DRESS_SKIP_IMPORT"] = "1"; os.environ.setdefault("DRESS_MESHES", ",".join(NAMES))
H = os.path.join(ROOT, "tools/ue")
exec(compile(open(os.path.join(H, "ue_dress.py")).read(), "ue_dress.py", "exec"), {"__file__": os.path.join(H, "ue_dress.py"), "__name__": "__main__"})
unreal.get_editor_subsystem(unreal.LevelEditorSubsystem).save_current_level()
print("saved level")
