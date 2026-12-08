"""켜 둔 에디터에서 재질만 다시 입히기(ue_dress.py, Fab 가져오기 생략) + 맵 저장.
    python3 tools/ue/uemcp.py py tools/ue/live/dress.py
    DRESS_MESHES="SM_Houses" … 로 일부 메시만.
"""
import os, unreal
H = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.environ["DRESS_SKIP_IMPORT"] = "1"
exec(compile(open(os.path.join(H, "ue_dress.py")).read(), "ue_dress.py", "exec"), {"__file__": os.path.join(H, "ue_dress.py"), "__name__": "__main__"})
unreal.get_editor_subsystem(unreal.LevelEditorSubsystem).save_current_level()
print("dressed + saved")
