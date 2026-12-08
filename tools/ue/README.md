# 언리얼 작업 도구(tools/ue)

## 빠른 작업 방식(에디터 켜 둔 채로) — 기본

1. 에디터를 한 번 켬(맵 L_Blockout 이 열림). 켜질 때 `ue/Asagiri/Content/Python/init_unreal.py` 가
   `tools/ue/py/init_unreal.py`(runner)를 불러 `Saved/ue_queue/` 를 지켜봄. MCP 서버는 127.0.0.1:8000.
2. 고칠 것은 파이썬 파일로 써서 바로 실행(0.5초 안팎):
   ```
   python3 tools/ue/uemcp.py py tools/ue/live/light.py
   ```
3. 카메라 옮기고 화면 캡처(1초 안팎):
   ```
   python3 tools/ue/uemcp.py cam u05_plaza_M1        # tools/ue/shots.json 의 샷 이름
   python3 tools/ue/uemcp.py shot /tmp/a.png
   ```
4. 자주 쓰는 라이브 스크립트(`tools/ue/live/`):
   - `reimport.py` — `make_houses.py`·`make_meshes.py` 로 glb 를 다시 쓴 뒤 그 메시만 바꿔 끼우기(10초). `REIMPORT="SM_Houses"`.
   - `dress.py` — 재질만 다시 입히기(`ue_dress.py` 의 DRESS 표). `DRESS_MESHES="SM_Houses"`.
   - `fab_import.py` — Fab 런처로 새로 받은 에셋만 `/Game/Fab` 으로 가져와 줄이기(이미 있는 폴더는 건너뜀).
   - `light.py` — 해·하늘빛 설정.
   환경변수(`REIMPORT`, `DRESS_*`, `FAB_*`, `SLIM_*`, `SHOT*`)는 uemcp 가 에디터 쪽으로 넘겨줌.
   새 텍스처가 체크무늬로만 보이고 안 바뀌면(메모리 부족으로 텍스처 빌드가 멈춤) 저장 후 에디터를 다시 켬.
5. 그 밖의 MCP 도구: `uemcp.py toolsets`, `uemcp.py describe <묶음>`, `uemcp.py call <묶음> <도구> '<json>'`.

주의: 에디터를 다시 켤 때는 앞 에디터가 완전히 꺼져 포트 8000 이 비었는지 확인(아니면 MCP 가 못 뜸).
MCP 콘솔 도구는 `py` 명령을 막아 둬서 파이썬은 runner 로만 돌림.

## 맵 통째로 다시 만들기(느림, 7분 안팎 — 설계가 바뀔 때만)

`python3 tools/ue/make_meshes.py` → 에디터에서 `ue_all.py`(ue_build → ue_dress → ue_shots).
에셋 가져오기·줄이기: `ue_import_fab.py`, `ue_slim_assets.py`. 저사양 설정: `LOWSPEC.md`. 백업: `backup_content.sh`.
