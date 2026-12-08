"""화면 UI 와 상관없이 샷 찍기: shots.json 의 카메라로 장면 캡처(SceneCapture2D) → png. 화면이 잠겨 있거나
다른 창이 뷰포트를 가려도 됨(uemcp shot 은 화면 그대로라 가려지면 못 씀).

    SHOT_NAMES="u3_v01_M1,u4_bath" SHOT_DIR=/tmp/x python3 tools/ue/uemcp.py py tools/ue/live/vshot.py
"""
import os, json, math, unreal
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
S = {s["name"]: s for s in json.load(open(os.path.join(ROOT, "tools/ue/shots.json")))}
OUT = os.environ.get("SHOT_DIR", os.path.join(ROOT, "ue/Asagiri/Saved/Shots"))
W, H = int(os.environ.get("SHOT_W", "1280")), int(os.environ.get("SHOT_H", "720"))
eas = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
world = unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem).get_editor_world()
os.makedirs(OUT, exist_ok=True)
cam = eas.spawn_actor_from_class(unreal.SceneCapture2D, unreal.Vector(0, 0, 0))
sc = cam.capture_component2d
rt = unreal.RenderingLibrary.create_render_target2d(world, W, H, unreal.TextureRenderTargetFormat.RTF_RGBA8, unreal.LinearColor(0, 0, 0, 1))
sc.set_editor_property("texture_target", rt)
sc.set_editor_property("capture_source", unreal.SceneCaptureSource.SCS_FINAL_COLOR_LDR)
sc.set_editor_property("capture_every_frame", False)
pp = sc.get_editor_property("post_process_settings")            # 캡처는 뷰포트보다 어둡게 나와서 노출을 올림
pp.set_editor_property("override_auto_exposure_bias", True); pp.set_editor_property("auto_exposure_bias", float(os.environ.get("SHOT_EV", "1.3")))
sc.set_editor_property("post_process_settings", pp)
for name in [n for n in os.environ.get("SHOT_NAMES", "").split(",") if n]:
    s = S[name]; e, a = s["eye"], s["at"]
    E = unreal.Vector(e[0] * 100, -e[1] * 100, e[2] * 100); A = unreal.Vector(a[0] * 100, -a[1] * 100, a[2] * 100)
    d = A - E
    rot = unreal.Rotator(0, math.degrees(math.atan2(d.z, math.hypot(d.x, d.y))), math.degrees(math.atan2(d.y, d.x)))
    cam.set_actor_location_and_rotation(E, rot, False, False)
    sc.set_editor_property("fov_angle", float(s.get("fov", 75)))
    sc.capture_scene()
    unreal.RenderingLibrary.export_render_target(world, rt, OUT, name + ".png")
    print("[vshot]", os.path.join(OUT, name + ".png"))
eas.destroy_actor(cam)
