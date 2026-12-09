"""게임 시험(에디터 PIE). 장 넘기기·자동 걷기·상태·샷.

    PLAY_START=1 python3 tools/ue/uemcp.py py tools/ue/live/play.py        # PIE 켜기
    PLAY_CH=3 PLAY_AUTO=4 python3 tools/ue/uemcp.py py tools/ue/live/play.py  # 3장으로, 자동 걷기 4배속
    PLAY_SHOT=c3_a python3 tools/ue/uemcp.py py tools/ue/live/play.py      # 플레이어 눈으로 샷(Saved/Shots)
    PLAY_STOP=1 ...                                                          # PIE 끄기
"""
import os, unreal
les = unreal.get_editor_subsystem(unreal.LevelEditorSubsystem)
E = os.environ.get
if E("PLAY_STOP"):
    les.editor_request_end_play(); print("[play] stop")
elif E("PLAY_START"):
    les.editor_request_begin_play(); print("[play] start requested")
else:
    w = unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem).get_game_world()
    if not w: print("[play] PIE 아님")
    else:
        ds = unreal.GameplayStatics.get_all_actors_of_class(w, unreal.AsaDirector)
        if not ds: print("[play] 감독 없음")
        else:
            d = ds[0]
            if E("PLAY_CH"): d.jump_chapter(int(E("PLAY_CH")))
            if E("PLAY_AUTO"): d.set_auto(float(E("PLAY_AUTO")) > 0, max(1.0, float(E("PLAY_AUTO"))))
            if E("PLAY_SHOT"): d.debug_shot(E("PLAY_SHOT"))
            print("[play]", d.get_status())
