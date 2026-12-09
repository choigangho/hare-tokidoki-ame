"""장면에서 여닫는 문(AAsaDoor) 놓기 — 게임 코드(AsaDoor.cpp)를 빌드한 뒤 한 번.

    python3 tools/ue/uemcp.py py tools/godot10/doors_table.py

- 문은 길(world_v10.json paths) 첫 두 점의 방향에 직각으로, 길 가운데에 걸리게 놓음(경첩 = 왼쪽 끝).
- 이미 있는 같은 이름(라벨 Door_<태그>) 문은 지우고 다시 놓음.
- 진짜 문 메시가 생기면: 그 메시 액터에 태그 <태그> 를 달면 AAsaDoor 가 시작할 때 붙여서 같이 돌림(자리표시 판은 숨김).
- 지학실 준비실 문(junbishitsu)은 학교 안 배치가 맥에만 있어서 자리를 못 잡음 → JUNBI 에 직접 넣을 것.
"""
import json, math, os
import unreal

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = json.load(open(os.path.join(ROOT, "docs/design/v10/world_v10.json")))
P = {p["id"]: p["pts"] for p in W["paths"]}

# 태그: (길 id, 앞 점 번호(-2 = 끝에서 둘째), 폭, 높이, 여는 각, 녹슨 문, 색)
DOORS = {
    "kiri_back":  ("M1_kiri", 0, 80, 182, 100, False, (0.36, 0.27, 0.2)),    # 霧屋 녹슨 뒷문(3·5장 열림, 6장 새 자물쇠로 잠김)
    "kiri_front": ("M1_kiri", -2, 85, 195, -95, False, (0.55, 0.6, 0.62)),   # 霧屋 앞문(6장 유리문+종) — 유리 재질은 맥에서
    "sb_iron":    ("U3a", 0, 78, 172, 95, True, (0.18, 0.19, 0.2)),          # 방공호 철문(두 번째에 돎 → 덜컥)
}
JUNBI = None   # 예: (x, y, z, yaw) — 地学室 준비실 문, 맥에서 자리 보고 넣기

cls = unreal.load_class(None, "/Script/Asagiri.AsaDoor")
eas = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
world = unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem).get_editor_world()
for a in eas.get_all_level_actors():
    if a.get_actor_label().startswith("Door_"): eas.destroy_actor(a)


def ground(X, Y, Z0):
    hit = unreal.SystemLibrary.line_trace_single(world, unreal.Vector(X, Y, Z0 + 250), unreal.Vector(X, Y, Z0 - 400),
                                                 unreal.TraceTypeQuery.TRACE_TYPE_QUERY1, False, [], unreal.DrawDebugTrace.NONE, True)
    t = hit.to_tuple() if hit else None
    return t[4].z if t and t[0] else Z0


def place(tag, X, Y, Z, yaw, width, height, open_yaw, sticky, color):
    r = math.radians(yaw)
    rx, ry = -math.sin(r), math.cos(r)                       # 액터 오른쪽(+Y) 방향
    HX, HY = X - rx * width / 2, Y - ry * width / 2           # 경첩 = 길 가운데에서 왼쪽으로 폭의 반
    a = eas.spawn_actor_from_class(cls, unreal.Vector(HX, HY, ground(HX, HY, Z)), unreal.Rotator(roll=0.0, pitch=0.0, yaw=yaw))
    a.set_actor_label("Door_" + tag)
    a.set_editor_property("door_tag", tag)
    a.set_editor_property("width", float(width))
    a.set_editor_property("height", float(height))
    a.set_editor_property("open_yaw", float(open_yaw))
    for nm in ("sticky", "b_sticky"):                          # bool 이름 바뀜(b 떼기) 둘 다 시도
        try: a.set_editor_property(nm, bool(sticky)); break
        except Exception: pass
    a.set_editor_property("color", unreal.LinearColor(*color, 1.0))
    print("[door]", tag, round(HX), round(HY), round(yaw))


for tag, (pid, i, wdt, hgt, oy, sticky, col) in DOORS.items():
    pts = P[pid]
    a, b = pts[i], pts[i + 1]
    X, Y, Z = a[0] * 100, -a[1] * 100, a[2] * 100
    yaw = math.degrees(math.atan2(-(b[1] - a[1]), b[0] - a[0]))   # 설계 y 는 남(+) → 언리얼 Y 는 반대
    place(tag, X, Y, Z, yaw, wdt, hgt, oy, sticky, col)
if JUNBI:
    x, y, z, yaw = JUNBI
    place("junbishitsu", x * 100, -y * 100, z * 100, yaw, 85, 190, 95, False, (0.5, 0.46, 0.4))
unreal.EditorLevelLibrary.save_current_level()
