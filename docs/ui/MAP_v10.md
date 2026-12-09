# 연필 지도 (지도 겹치기) — Godot 판

설계: 게임 흐름 v11 안 D절(날씨로 그녀 찾기 + 지도 겹치기). 그림체는 UI_v10.md(연필 선·빨간 색연필).

- 노드 `PencilMap`(game10/ui/scripts/PencilMap.gd, 그룹 `pencil_map`). `PencilMap.shared()` 로 하나만 만듦. 장면표·감독은 안 건드림.
- 2026: `begin_recording()` → 플레이어가 걷는 길이 세키네 지도에 1.6 m 마다 점으로 쌓임(14 m 넘게 뛰면 새 선). `end_recording()`.
- 2036: `unlock_shiori()`(상자에서 지도가 나올 때) → `open_overlay()`. 시오리 지도가 오른쪽에서 밀려와 겹치고, 내 선과 3.2 m 안 겹치지 않는 선 7개가 빨간 색연필로 한 줄씩 그려진 뒤 동그라미. 선마다 `extra_found(id, weather)` 신호.
- `open_mine()` 은 내 지도만. 닫기 = Esc, 겹침 화면에서 ←/→ 로 밀고 당김. 움직임 줄이기 설정이면 즉시.
- 저장: `save_state()/load_state()`, 기본으로 `user://pencil_map.json` 에 알아서.
- 데이터 `game10/ui/map/map_lines.json` ← `python3 tools/ui/make_map_data.py`. 일곱 선은 그 파일 `EXTRAS` 표(날씨 → 길 id). 바꾸고 싶으면 표만 고치고 다시 돌림.
- 사진: `xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-method gl_compatibility --resolution 1920x1080 --script tools/ui/map_shot.gd -- /tmp/map`
