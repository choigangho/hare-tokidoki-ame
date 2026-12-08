"""언리얼 에디터 안에서 실행: ue/Asagiri/Import/*.glb → /Game/Blockout 으로 가져와 L_Blockout 맵을 만든다.

    UnrealEditor-Cmd ue/Asagiri/Asagiri.uproject -run=pythonscript -script="$PWD/tools/ue/ue_build.py"
(make_meshes.py 를 먼저 돌릴 것.) 같은 입력이면 같은 맵(기존 에셋·맵은 지우고 다시 만듦).
"""
import os, json, unreal

PROJ = unreal.Paths.convert_relative_path_to_full(unreal.Paths.project_dir())
IMP = os.path.join(PROJ, "Import")
DEST = "/Game/Blockout"
MAP = "/Game/Maps/L_Blockout"
MESHES = ["SM_Terrain", "SM_Paths", "SM_Buildings", "SM_Walls"]
log = lambda *a: unreal.log("[blockout] " + " ".join(str(x) for x in a))

EAL = unreal.EditorAssetLibrary
for d in (DEST, "/Game/Maps"):
    if EAL.does_directory_exist(d): EAL.delete_directory(d)
    EAL.make_directory(d)

# ---------------------------------------------------------------- 1. glb 가져오기
tasks = []
for m in MESHES:
    t = unreal.AssetImportTask()
    t.filename = os.path.join(IMP, m + ".glb")
    t.destination_path = DEST + "/" + m
    t.automated = True; t.replace_existing = True; t.save = True
    tasks.append(t)
unreal.AssetToolsHelpers.get_asset_tools().import_asset_tasks(tasks)

def find_mesh(m):
    for p in EAL.list_assets(DEST + "/" + m, recursive=True):
        a = EAL.load_asset(p)
        if isinstance(a, unreal.StaticMesh): return a
    return None

SM = {}
for m in MESHES:
    a = find_mesh(m)
    if not a: log("IMPORT FAIL", m); continue
    bs = a.get_editor_property("body_setup")
    if bs: bs.set_editor_property("collision_trace_flag", unreal.CollisionTraceFlag.CTF_USE_COMPLEX_AS_SIMPLE)
    if m == "SM_Terrain":   # 50만 삼각형: Nanite 로
        ns = a.get_editor_property("nanite_settings"); ns.enabled = True; a.set_editor_property("nanite_settings", ns)
    EAL.save_loaded_asset(a)
    bb = a.get_bounding_box()
    log("mesh", m, "bounds min", bb.min, "max", bb.max)
    SM[m] = a

# ---------------------------------------------------------------- 2. 맵
les = unreal.get_editor_subsystem(unreal.LevelEditorSubsystem)
les.new_level(MAP, False)
eas = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
def spawn(cls, loc=(0, 0, 0), rot=(0, 0, 0), label=None):   # rot = (pitch, yaw, roll)
    a = eas.spawn_actor_from_class(cls, unreal.Vector(*loc), unreal.Rotator(pitch=rot[0], yaw=rot[1], roll=rot[2]))
    if label: a.set_actor_label(label)
    return a
for m, a in SM.items():
    act = eas.spawn_actor_from_object(a, unreal.Vector(0, 0, 0))
    act.set_actor_label(m); act.set_folder_path("Blockout")

sun = spawn(unreal.DirectionalLight, (0, 0, 10000), (-38, -45, 0), "Sun")   # 남서쪽 오후 해(마을이 북쪽 비탈 → 남쪽을 봄)
sc = sun.get_component_by_class(unreal.DirectionalLightComponent)
sc.set_editor_property("intensity", 6.0); sc.set_editor_property("atmosphere_sun_light", True)
spawn(unreal.SkyAtmosphere, label="SkyAtmosphere")
sky = spawn(unreal.SkyLight, (0, 0, 8000), label="SkyLight")
skc = sky.get_component_by_class(unreal.SkyLightComponent); skc.set_editor_property("real_time_capture", True)
fog = spawn(unreal.ExponentialHeightFog, (0, 0, 0), label="HeightFog")
fog.get_component_by_class(unreal.ExponentialHeightFogComponent).set_editor_property("fog_density", 0.008)
pp = spawn(unreal.PostProcessVolume, label="PostProcess"); pp.set_editor_property("unbound", True)
s = pp.get_editor_property("settings")   # 자동 노출은 두되 낮·밤 흔들림만 좁게
s.set_editor_property("override_auto_exposure_min_brightness", True); s.set_editor_property("auto_exposure_min_brightness", 1.0)
s.set_editor_property("override_auto_exposure_max_brightness", True); s.set_editor_property("auto_exposure_max_brightness", 1.0)
s.set_editor_property("override_auto_exposure_bias", True); s.set_editor_property("auto_exposure_bias", 0.0)
pp.set_editor_property("settings", s)

marks = json.load(open(os.path.join(IMP, "marks.json")))
UE = lambda x, y, z: (x * 100, -y * 100, z * 100)
n = marks["nodes"]
start = n.get("正門") or list(n.values())[0]
ps = spawn(unreal.PlayerStart, UE(start[0], start[1], start[2] + 1.0), (0, -90, 0), "PlayerStart_正門")   # 북쪽(언리얼 -Y)을 봄
# 노드 표식(에디터에서만 보이는 빈 액터) — 이름으로 찾아가기 쉽게
for k, p in n.items():
    t = spawn(unreal.TargetPoint, UE(*p), label="N_" + k.replace(" ", "_").replace(":", "_"))
    t.set_folder_path("Nodes")

les.save_current_level()
log("saved", MAP, "actors", len(eas.get_all_level_actors()))
