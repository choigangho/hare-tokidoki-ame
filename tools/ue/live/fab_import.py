"""켜 둔 에디터에서 Fab 라이브러리의 새 에셋만 /Game/Fab 로 가져와 줄이기(ue_import_fab.py 1·2단계).
    python3 tools/ue/uemcp.py py tools/ue/live/fab_import.py
"""
import os, unreal
H = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
src = open(os.path.join(H, "ue_import_fab.py")).read().split("# ---------------------------------------------------------------- 3.")[0]
exec(compile(src, "ue_import_fab.py", "exec"), {"__file__": os.path.join(H, "ue_import_fab.py"), "__name__": "__main__"})
print("fab folders:", sorted(set(p.split("/")[3] for p in unreal.EditorAssetLibrary.list_assets("/Game/Fab", recursive=True, include_folder=False))))
