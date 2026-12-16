## 5. 클라우드에서 Godot 쓰기

- **Godot 필요하면 `tools/setup_godot.sh` 먼저**(공유 폴더 `/mnt/project-files/tools/godot/` 에서 3초 복사). 프로젝트 환경 "hare-tokidoki-ame" 를 고르면 새 스레드는 자동으로 깔림.
- 검사 한 줄: `tools/setup_godot.sh --check`(가져오기 + 모든 .gd 불러 보기). 처음엔 `godot --headless --path . --import` 가 몇 분.
- **성능 기준선**(맥에서, 에셋 넣기 전·후): `godot --path . -- --chapter=1 --bench --bench-label=이름 --bench-out=$HOME/bench` → 이전 것과 `python3 tools/bench/compare.py 이전.json 새.json`. 자세히 `docs/design/v10/BENCH_v10.md`.
- 화면 보기(소프트웨어 렌더, 느림): `xvfb-run -a godot --path . --rendering-method gl_compatibility -- --chapter=1 --tour="X,Y,Z,yaw,pitch;..." --tour-out=/tmp/tour`
  (자리마다 6초, 4초에 `tour_NN.png`·fps·메모리를 `tour.txt` 로). 클라우드 fps 는 의미 없음 — 맥에서 잼.
- 클라우드엔 FabLibrary·한글 글꼴·일부 원본 소리가 없음 → `sync.py --no-fab`, 단색 재질로 확인.

## 6. 맥(8 GB)

- 에디터는 **한 번에 하나**, 에디터가 필요한 일은 **한 스레드만**(Remote Control). 다른 스레드는 에디터 없이.
- 순서·명령은 `docs/design/v10/GODOT_v10.md`(sync → 에디터 열기 → F5 → fps 재기 → 윈도우 내보내기).
- Godot MCP(에디터 조작): `claude mcp add godot -- npx @coding-solo/godot-mcp`(GODOT_v10.md 3절).
## 10. 함정(겪은 것)

- Godot 4.7 은 형 추론 실패를 **오류**로 냄(`for x in 배열` 의 x 를 쓰면 `for x: String in`).
- `CanvasLayer` 밑 Control 은 `set_anchors_and_offsets_preset(FULL_RECT)` 로(그냥 anchors 만 하면 크기 0).
- `class_name` 은 `--import` 를 한 번 돌려야 잡힘(헤드리스 검사 전에).
- 공유 폴더 `/mnt/project-files` 는 파일 하나 500 MB 까지.
- 옛 autoload(`Game` 등)는 v9z 용. `Game` 의 자동 해상도는 v10 에서 감독이 끔(화질은 F5·F6·F7).
- 생성물(glb)을 바꾼 뒤 화면을 찍기 전엔 `godot --headless --path . --import` 를 다시(안 하면 **옛 모델로 찍힘**, 전후가 똑같이 나옴).
- Jolt: StaticBody 하나에 모양 512개 넘으면 실패 → 나눠 붙임(Town10 은 재질 칸마다 하나).
