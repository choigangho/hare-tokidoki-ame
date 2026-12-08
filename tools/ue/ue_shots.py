"""언리얼 에디터(화면 있는 모드)에서 실행: L_Blockout 을 열고 샷을 찍은 뒤 에디터를 닫는다.

    UnrealEditor ue/Asagiri/Asagiri.uproject -ExecutePythonScript="$PWD/tools/ue/ue_shots.py"
샷 목록: tools/ue/shots.json ([{"name", "eye":[x,y,z], "at":[x,y,z]}], 설계 좌표 m)
결과: ue/Asagiri/Saved/Shots/<name>.png
"""
import os, json, math, unreal

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SHOTS = json.load(open(os.path.join(ROOT, "tools/ue/shots.json")))
OUT = os.path.join(unreal.Paths.convert_relative_path_to_full(unreal.Paths.project_saved_dir()), "Shots")
os.makedirs(OUT, exist_ok=True)
for f in os.listdir(OUT):
    if f.endswith(".png"): os.remove(os.path.join(OUT, f))
UE = lambda p: unreal.Vector(p[0] * 100, -p[1] * 100, p[2] * 100)

_w = unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem).get_editor_world()
if not _w or _w.get_path_name().split(".")[0] != "/Game/Maps/L_Blockout":
    unreal.get_editor_subsystem(unreal.LevelEditorSubsystem).load_level("/Game/Maps/L_Blockout")
eas = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
cams = []
for s in SHOTS:
    e, a = UE(s["eye"]), UE(s["at"])
    d = a - e
    yaw = math.degrees(math.atan2(d.y, d.x)); pitch = math.degrees(math.atan2(d.z, math.hypot(d.x, d.y)))
    c = eas.spawn_actor_from_class(unreal.CameraActor, e, unreal.Rotator(pitch=pitch, yaw=yaw, roll=0))
    c.get_component_by_class(unreal.CameraComponent).set_editor_property("field_of_view", s.get("fov", 75))
    cams.append((s["name"], c))

state = {"frame": 0.0, "i": 0, "next": 60.0}   # 시간(초) 기준: 처음 90초는 셰이더·거리장 기다림
def tick(dt):
    state["frame"] += min(dt, 0.5)
    if state["frame"] < state["next"]: return
    w = state.get("wait")              # 앞 샷 파일이 생길 때까지(겹치면 앞 것이 버려짐)
    if w and not os.path.exists(w) and state["frame"] < state["next"] + 120: return
    state["wait"] = None
    if state["i"] < len(cams):
        name, c = cams[state["i"]]
        unreal.AutomationLibrary.take_high_res_screenshot(1600, 900, os.path.join(OUT, name + ".png"), c)
        unreal.log(f"[shots] {name}")
        state["i"] += 1; state["next"] = state["frame"] + 4.0; state["wait"] = os.path.join(OUT, name + ".png")
    elif state["frame"] > state["next"] + 6.0:
        unreal.unregister_slate_post_tick_callback(h)
        for _, c in cams: eas.destroy_actor(c)
        unreal.log("[shots] done")
        unreal.SystemLibrary.quit_editor()
h = unreal.register_slate_post_tick_callback(tick)
