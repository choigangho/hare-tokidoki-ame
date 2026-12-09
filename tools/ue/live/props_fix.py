"""장면 소품(PR 6 배치표) 손질 — props_import.py 다음에 돌림.

    python3 tools/ue/uemcp.py py tools/ue/live/props_fix.py
- 지울 것(REMOVE): 이야기에서 빠진 소품 액터를 레벨에서 지움(가져오기 스크립트는 옛 액터를 안 지움).
  체중계(scale_coin)는 2026-12-09 스토리에서 빨간 둥근 우체통(postbox_round)으로 바뀜 → 배경으로도 안 남김.
- 옮길 것(FIX): 액터 이름: (설계 x, y, 언리얼 yaw). 땅 높이는 4 m 위에서 아래로 쏴서(처마에 안 걸리게).
"""
import unreal
REMOVE = ("P_scale_coin_",)
FIX = {}
eas = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
world = unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem).get_editor_world()
for a in eas.get_all_level_actors():
    k = a.get_actor_label()
    if k.startswith(REMOVE):
        eas.destroy_actor(a); print("[remove]", k); continue
    if k not in FIX: continue
    x, y, yaw = FIX[k]; X, Y = x * 100, -y * 100
    hit = unreal.SystemLibrary.line_trace_single(world, unreal.Vector(X, Y, 400), unreal.Vector(X, Y, -500),
                                                 unreal.TraceTypeQuery.TRACE_TYPE_QUERY1, False, [a], unreal.DrawDebugTrace.NONE, True)
    Z = hit.to_tuple()[4].z if hit and hit.to_tuple()[0] else 180.0
    a.set_actor_location_and_rotation(unreal.Vector(X, Y, Z), unreal.Rotator(roll=0.0, pitch=0.0, yaw=yaw), False, True)
    print("[fix]", k, round(X), round(Y), round(Z))
unreal.EditorLevelLibrary.save_current_level()
