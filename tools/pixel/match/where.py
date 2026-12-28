"""작업 폴더. 움짤과 프레임은 저장소 밖에 둔다: 움짤 c/이름.mp4, 프레임 f/이름/0000.png(0부터), 게임 화면 game/0001.png"""
import os
from pathlib import Path
WORK = Path(os.environ.get("MATCH_WORK", Path.home() / "hare-cache" / "match")); WORK.mkdir(parents=True, exist_ok=True)
HERE = Path(__file__).parent; ROOT = HERE.parents[2]
