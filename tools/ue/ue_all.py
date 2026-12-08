"""에디터(화면 모드)에서 한 번에: 맵 만들기(ue_build) → Fab 재질 입히기(ue_dress) → 샷 찍기(ue_shots) → 에디터 닫기.

    UnrealEditor ue/Asagiri/Asagiri.uproject -ExecutePythonScript="$PWD/tools/ue/ue_all.py"
(명령줄 모드 -run=pythonscript 는 레벨에 액터를 놓지 못해 화면 모드로 돌림.)
"""
import os
H = os.path.dirname(os.path.abspath(__file__))
for f in ("ue_build.py", "ue_dress.py", "ue_shots.py"):
    exec(compile(open(os.path.join(H, f)).read(), f, "exec"), {"__file__": os.path.join(H, f), "__name__": "__main__"})
