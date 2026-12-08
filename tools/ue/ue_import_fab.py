"""Fab 런처로 받은 에셋(GLTF·Low)을 프로젝트로 가져와 줄이고, 시험 맵에 늘어놓고 사진 한 장 찍는다.

    UnrealEditor ue/Asagiri/Asagiri.uproject -ExecCmds="py <저장소>/tools/ue/ue_import_fab.py"
환경변수: FAB_DIR(기본 ~/Library/Application Support/com.epicgames.eglv2/FabLibrary)
결과: /Game/Fab/<이름>/..., /Game/Maps/L_FabTest, Saved/Shots/fab_test.png, Saved/slim_report.txt
"""
import os, re, glob, unreal

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
FAB = os.environ.get("FAB_DIR", os.path.expanduser("~/Library/Application Support/com.epicgames.eglv2/FabLibrary"))
EAL = unreal.EditorAssetLibrary
log = lambda *a: unreal.log("[fab] " + " ".join(str(x) for x in a))

# ---------------------------------------------------------------- 1. 가져오기
# 같은 이름(예: Slate Roof 두 개)은 받은 폴더 이름순으로 _2, _3 을 붙임(결정적).
# 이미 가져온 폴더는 건너뜀(FAB_FORCE=1 이면 지우고 다시).
tasks, seen = [], {}
for g in sorted(glob.glob(os.path.join(FAB, "*", "*", "*.gltf"))):
    name = re.sub(r"[^A-Za-z0-9]+", "_", os.path.basename(os.path.dirname(os.path.dirname(g))).rsplit("-", 1)[0]).strip("_")
    seen[name] = seen.get(name, 0) + 1
    if seen[name] > 1: name += "_%d" % seen[name]
    dest = "/Game/Fab/" + name
    if EAL.does_directory_exist(dest):
        if not os.environ.get("FAB_FORCE"): continue
        EAL.delete_directory(dest)
    t = unreal.AssetImportTask(); t.filename = g; t.destination_path = dest
    t.automated = True; t.replace_existing = True; t.save = True
    tasks.append(t); log("import", name, g)
unreal.AssetToolsHelpers.get_asset_tools().import_asset_tasks(tasks)

# ---------------------------------------------------------------- 2. 줄이기(ue_slim_assets.py)
os.environ["SLIM_PATHS"] = "/Game/Fab"
exec(open(os.path.join(ROOT, "tools/ue/ue_slim_assets.py")).read(), {"__file__": "slim"})

# ---------------------------------------------------------------- 3. 시험 맵
meshes, mats = [], []
for p in EAL.list_assets("/Game/Fab", recursive=True, include_folder=False):
    a = EAL.load_asset(p)
    if isinstance(a, unreal.StaticMesh): meshes.append(a)
    elif isinstance(a, unreal.MaterialInterface): mats.append(a)
log("meshes", [m.get_name() for m in meshes], "mats", [m.get_name() for m in mats])

les = unreal.get_editor_subsystem(unreal.LevelEditorSubsystem)
les.new_level("/Game/Maps/L_FabTest", False)
eas = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
def spawn(cls, loc=(0, 0, 0), rot=(0, 0, 0)):
    return eas.spawn_actor_from_class(cls, unreal.Vector(*loc), unreal.Rotator(pitch=rot[0], yaw=rot[1], roll=rot[2]))
sun = spawn(unreal.DirectionalLight, (0, 0, 1000), (-35, -60, 0))
sun.get_component_by_class(unreal.DirectionalLightComponent).set_editor_property("intensity", 6.0)
sun.get_component_by_class(unreal.DirectionalLightComponent).set_editor_property("atmosphere_sun_light", True)
spawn(unreal.SkyAtmosphere)
sky = spawn(unreal.SkyLight, (0, 0, 500)); sky.get_component_by_class(unreal.SkyLightComponent).set_editor_property("real_time_capture", True)
pp = spawn(unreal.PostProcessVolume); pp.set_editor_property("unbound", True)
s = pp.get_editor_property("settings")
for k, v in (("auto_exposure_min_brightness", 1.0), ("auto_exposure_max_brightness", 1.0)):
    s.set_editor_property("override_" + k, True); s.set_editor_property(k, v)
pp.set_editor_property("settings", s)

# 메시는 x 방향으로 줄 세우고, 재질은 2 m 판(엔진 기본 Plane)에 입혀 옆에 깐다
x = 0.0
for m in meshes:
    bb = m.get_bounding_box(); w = bb.max.x - bb.min.x
    act = eas.spawn_actor_from_object(m, unreal.Vector(x - bb.min.x, 0, -bb.min.z)); x += w + 100
plane = unreal.load_asset("/Engine/BasicShapes/Plane")
for i, mat in enumerate(mats):
    a = eas.spawn_actor_from_object(plane, unreal.Vector(i * 220, 350, 1))
    a.set_actor_scale3d(unreal.Vector(2, 2, 1))
    a.get_component_by_class(unreal.StaticMeshComponent).set_material(0, mat)
span = max(x, len(mats) * 220)
cam = spawn(unreal.CameraActor, (span * 0.5, -span * 0.75 - 200, span * 0.35 + 150), (-25, 90, 0))
les.save_current_level()

OUT = os.path.join(unreal.Paths.convert_relative_path_to_full(unreal.Paths.project_saved_dir()), "Shots")
os.makedirs(OUT, exist_ok=True); shot = os.path.join(OUT, "fab_test.png")
if os.path.exists(shot): os.remove(shot)
st = {"t": 0.0, "took": False}
def tick(dt):
    st["t"] += min(dt, 0.5)
    if not st["took"] and st["t"] > 40:
        unreal.AutomationLibrary.take_high_res_screenshot(1600, 900, shot, cam); st["took"] = True; st["t2"] = st["t"]
    elif st["took"] and (os.path.exists(shot) or st["t"] > st["t2"] + 120) and st["t"] > st["t2"] + 3:
        unreal.unregister_slate_post_tick_callback(h); log("done", shot); unreal.SystemLibrary.quit_editor()
h = unreal.register_slate_post_tick_callback(tick)
