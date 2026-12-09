"""장면 소품(PR 6 배치표) 중 지도와 안 맞는 자리 고치기 — props_import.py 다음에 돌림.

    python3 tools/ue/uemcp.py py tools/ue/live/props_fix.py
- scale_coin(동전 체중계): 장면표는 '역 앞 길 약국 앞'인데 지도에 약국이 없어, 대략 좌표가 옹벽 앞 길가에 떨어졌음
  → 길 시작 쪽 가게(T8) 앞 처마 밑으로 옮김. 약국 건물을 따로 만들면 그 앞으로 다시 옮길 것.
"""
import unreal
FIX = {  # 액터 이름: (설계 x, y, 언리얼 yaw) — 땅 높이는 4 m 위에서 아래로 쏴서(처마에 안 걸리게)
    "P_scale_coin_c1_02_0": (217.75, 91.0, 0.0),
}
eas = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
world = unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem).get_editor_world()
for a in eas.get_all_level_actors():
    k = a.get_actor_label()
    if k not in FIX: continue
    x, y, yaw = FIX[k]; X, Y = x * 100, -y * 100
    hit = unreal.SystemLibrary.line_trace_single(world, unreal.Vector(X, Y, 400), unreal.Vector(X, Y, -500),
                                                 unreal.TraceTypeQuery.TRACE_TYPE_QUERY1, False, [a], unreal.DrawDebugTrace.NONE, True)
    Z = hit.to_tuple()[4].z if hit and hit.to_tuple()[0] else 180.0
    a.set_actor_location_and_rotation(unreal.Vector(X, Y, Z), unreal.Rotator(roll=0.0, pitch=0.0, yaw=yaw), False, True)
    print("[fix]", k, round(X), round(Y), round(Z))
unreal.EditorLevelLibrary.save_current_level()
