# 마을 검수대(검수 3D 페이지)

사용자가 브라우저(PC·폰)에서 최신 마을을 직접 둘러보고·날고·사람 눈높이로 걸으며 핀을 꽂는 작업대.
페이지: https://claude.ai/artifact/3smuvyNsWh586peg9uiKzk (아티팩트 slug `174924e9-ab6c-4e11-b3bd-610534510385`)

## 데이터 갱신(마을이 바뀌면)
```
python3 tools/review3d/build.py --gen          # 생성기부터(약 7분). game10/data 가 이미 최신이면 --gen 빼고 30초
```
→ `/mnt/project-files/review3d/live/`(manifest.json + glb/). 페이지는 열 때 공유 폴더를 먼저 읽어서(files 기능)
여기 빌드가 페이지 사본보다 새로우면 그걸 띄움 → **다시 게시할 필요 없음**. 폰 앱 등에서 공유 폴더를 못 읽는 보기는
페이지에 든 사본을 씀(사본까지 새로 하려면 `--site DIR` 로 만든 폴더를 publish_files 로 다시 올림. 아티팩트는 .glb 를
안 받아서 base64 `.txt`).
필요: numpy·scipy·matplotlib·shapely·trimesh, node(첫 실행 때 `npm ci` 자동).

## 페이지 저장소(db) — 스레드가 쓰는 법
- `pins/<id>`: 사용자가 꽂은 핀. `text`·`cat`·`status`(new/sent/doing/fixed/closed)·`at`(설계 xyz)·`zones`·`path`·`bld`·`layer`·`mat`·`look`(Look10 `--look` 한 칸)·`commit`·`log`[].
  읽기 `db_query slug=… collection=pins where status==sent`. 고치면 `db_write update` 로 `status: "fixed"` + `log` 에 `{t, by(스레드 이름), text, commit}` 한 줄.
- `checks/<구역>__<규칙>`: 구역 원칙 상태(ok/todo/wip/na/unk). 규칙 목록 `rules.json`(새 원칙이 정해지면 한 줄 더함). 자동 판정은 build.py `rules_state`.
- `owners/<키>`: 스레드가 지금 쥔 구역·파일 `{title, thread, status(working/done), zones[], files[], note, at}`. **일 시작·끝날 때 갱신** → 같은 구역을 둘이 쥐면 페이지에 빨갛게.

## 파일
`build.py`(데이터) · `pack.mjs`(glb 압축: 텍스처 좌표 뺌·양자화·meshopt) · `rules.json`(원칙표) · `page/`(index.html·app.js, three.js 0.170 + three-mesh-bvh 0.8.3).
걷기는 Player10 값(반지름 0.24/옆걸음 0.19, 키 1.76, 눈 1.56, 턱 0.48, 턱오르기 1.28, 비탈 50°, 걷기 2.1·달리기 5.2 m/s).
