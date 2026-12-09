"""시작 화면 무대(지학실 3D) 놓기 — AAsaTitleStage 가 태그로 찾는 것 셋을 지학실 방 기준으로 놓음.

    python3 tools/ue/uemcp.py py tools/ue/live/title_stage.py
    TITLE_ROOM_AT="21000,-5800,1580,0" …   # 방 원점(언리얼 cm)·방 yaw — props_import.py 의 PROPS_ROOM_AT 과 같은 값
    TITLE_CAM="0.6,-1.8,1.28"  TITLE_LOOK="-1.0,3.75,1.25"   # 방 좌표(m): 카메라 자리·바라볼 점(창)

- 방 좌표(props_v10.json rooms.jigaku): 원점 바닥 가운데, +y = 창 벽, -x = 칠판. 실험대(1.8×1.2×0.86 m) 창 쪽 앞 것이 (-1.6, 1.6).
- 놓는 것:
  TitleCam      CameraActor, 태그 title_cam. 창 쪽을 봄(밖은 여우비·흐린 마을). 화각 55°.
  TitleUmbrella 투명 비닐우산(접힘, /Game/Props/SM_P_umbrella_vinyl_closed — PR #6 소품), 태그 title_umbrella.
                창 쪽 앞 실험대의 카메라 쪽 모서리에 기대 세움(12° 기울기). 게임이 엔딩 저장값을 보고 켬/끔 — 에디터에선 보이게 둠.
  TitleStage    AAsaTitleStage(코드 들어간 뒤에만 — 클래스가 없으면 건너뜀).
- 다시 돌리면 같은 이름 액터를 옮김(새로 안 늘림). 카메라 자리는 사진 보고 TITLE_CAM 으로 고칠 것.
"""
import os, math, unreal

X0, Y0, Z0, PSI = [float(v) for v in os.environ.get("TITLE_ROOM_AT", "21000,-5800,1580,0").split(",")]
CAM = [float(v) for v in os.environ.get("TITLE_CAM", "0.6,-1.8,1.28").split(",")]
LOOK = [float(v) for v in os.environ.get("TITLE_LOOK", "-1.0,3.75,1.25").split(",")]
c, s = math.cos(math.radians(PSI)), math.sin(math.radians(PSI))


def room(x, y, z):
    """방 좌표(m) → 언리얼 cm (props_import.py 와 같은 변환: 방 +y → 언리얼 -Y)."""
    lx, ly = x * 100.0, -y * 100.0
    return unreal.Vector(X0 + lx * c - ly * s, Y0 + lx * s + ly * c, Z0 + z * 100.0)


eas = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
acts = {a.get_actor_label(): a for a in eas.get_all_level_actors()}


def put(label, cls_or_obj, loc, rot, tag):
    a = acts.get(label)
    if a is None:
        a = (eas.spawn_actor_from_class(cls_or_obj, loc, rot) if isinstance(cls_or_obj, type)
             else eas.spawn_actor_from_object(cls_or_obj, loc, rot))
        a.set_actor_label(label)
    else:
        a.set_actor_location_and_rotation(loc, rot, False, True)
    a.set_folder_path("Title")
    a.tags = [unreal.Name(tag)]
    print("title", label, [round(v) for v in (loc.x, loc.y, loc.z)], [round(v, 1) for v in (rot.pitch, rot.yaw, rot.roll)])
    return a


# 카메라
p, q = room(*CAM), room(*LOOK)
cam = put("TitleCam", unreal.CameraActor, p, unreal.MathLibrary.find_look_at_rotation(p, q), "title_cam")
cc = cam.get_component_by_class(unreal.CameraComponent)
cc.set_editor_property("field_of_view", 55.0)
cc.set_editor_property("constrain_aspect_ratio", False)

# 우산: 실험대(-1.6, 1.6) 의 카메라 쪽(+x, -y) 모서리 = (-0.7, 1.0). 밑동은 모서리 앞 8 cm, 위끝이 상판 모서리에 닿게 기울임
mesh = unreal.EditorAssetLibrary.load_asset("/Game/Props/SM_P_umbrella_vinyl_closed/SM_P_umbrella_vinyl_closed")
if mesh is None:
    for path in unreal.EditorAssetLibrary.list_assets("/Game/Props/SM_P_umbrella_vinyl_closed", recursive=True, include_folder=False):
        a = unreal.EditorAssetLibrary.load_asset(path)
        if isinstance(a, unreal.StaticMesh):
            mesh = a; break
if mesh is None:
    print("title: 우산 메시 없음 → 먼저 PROPS_ONLY=umbrella_vinyl_closed props_import.py")
else:
    base = room(-0.66, 0.90, 0.0)
    top = room(-0.70, 1.02, 0.88)                                   # 상판(0.86 m) 모서리 바로 위
    up = unreal.Vector(top.x - base.x, top.y - base.y, top.z - base.z)
    rot = unreal.MathLibrary.make_rot_from_z(up)
    u = put("TitleUmbrella", mesh, base, rot, "title_umbrella")
    u.set_actor_enable_collision(False)

# 무대 액터(코드가 빌드된 뒤에만)
stage_cls = getattr(unreal, "AsaTitleStage", None)
if stage_cls is not None:
    put("TitleStage", stage_cls, room(0, 0, 0), unreal.Rotator(0, 0, 0), "title_stage")
else:
    print("title: AsaTitleStage 클래스 없음(AsaFilm.cpp 빌드 전) — 카메라·우산만 놓음")

unreal.EditorLevelLibrary.save_current_level()
