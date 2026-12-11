# 마을 관제실(검수 3D 페이지)

사용자가 브라우저(PC·폰)에서 최신 마을을 직접 둘러보고·날고·사람 눈높이로 걸으며 핀을 꽂는 작업대.
페이지: https://claude.ai/artifact/3smuvyNsWh586peg9uiKzk (아티팩트 slug `174924e9-ab6c-4e11-b3bd-610534510385`)

## 데이터 갱신(마을이 바뀌면)
```
python3 tools/review3d/preview.py               # 기본: main + 열린 PR 전부 임시로 합친 판 + PR 마다 바뀐 칸(처음 약 15분, 다음엔 바뀐 PR 만)
python3 tools/review3d/preview.py --skip 35,30  # 이 PR 은 빼고
python3 tools/review3d/build.py --gen           # main(지금 작업 폴더)만, 약 7분
```
preview.py: 열린 PR 과 바뀐 파일을 GitHub 에서 읽고, 마을 모양을 바꾸는 PR(생성기·world·sync 를 건드림)은 main 에 하나씩 합쳐
따로 만들어 2 m 칸 지문을 main 과 비교(= 그 PR 이 쥔 칸, 둘 이상이면 겹침). 합칠 때 충돌이 양쪽 덧붙임뿐이면 둘 다 넣고 "자동 합침",
아니면 그 PR 은 빼고 "못 합침". 캐시 `/tmp/review3d_pv/cache/<main>/pr<n>_<head>.json`. 결과 `manifest.preview`.
→ `/mnt/project-files/review3d/live/`(manifest.json + glb/). 페이지는 열 때 공유 폴더를 먼저 읽어서(files 기능)
여기 빌드가 페이지 사본보다 새로우면 그걸 띄움 → **다시 게시할 필요 없음**. 폰 앱 등에서 공유 폴더를 못 읽는 보기는
페이지에 든 사본을 씀(사본까지 새로 하려면 `--site DIR` 로 만든 폴더를 publish_files 로 다시 올림. 아티팩트는 .glb 를
안 받아서 base64 `.txt`).
필요: numpy·scipy·matplotlib·shapely·trimesh, node(첫 실행 때 `npm ci` 자동).

## 페이지 저장소(db) — 스레드가 쓰는 법
- `pins/<id>`: 사용자가 꽂은 핀. `text`·`cat`·`status`(new/sent/doing/fixed/closed)·`at`(설계 xyz)·`zones`·`path`·`bld`·`layer`·`mat`·`look`(Look10 `--look` 한 칸)·`commit`·`log`[].
  읽기 `db_query slug=… collection=pins where status==sent`. 고치면 `db_write update` 로 `status: "fixed"` + `log` 에 `{t, by(스레드 이름), text, commit}` 한 줄.
- `checks/<구역>__<규칙>`: 구역 원칙 상태(ok/todo/wip/na/unk). 규칙 목록 `rules.json`(새 원칙이 정해지면 한 줄 더함). 자동 판정은 build.py `rules_state`.
- `owners/<키>`: 스레드가 지금 쥔 구역·파일·PR `{title, thread, status(working/done), zones[], files[], prs[], note, at}`. **일 시작·끝날 때 갱신** → 같은 구역을 둘이 쥐면 페이지에 빨갛게. 핀 자동 배달은 `prs`(그 PR 이 바꾼 칸) → `zones` 순으로 담당을 찾음.
- `threads/<키>`: 상황판의 스레드 카드 `{title, thread, state(working/blocked/mac/review_ready/done), prs[], zones[], waiting[](사용자에게 묻는 질문 한 줄씩), note, updated}`. 관제실 스레드가 list_threads 로 갱신, 각 스레드가 직접 고쳐도 됨.
- `answers/<id>`: 사용자가 상황판에서 쓴 답 `{thread, title, qi, q, text, status(new/sent)}` → "Claude에게 보내기" 로 관제실 스레드가 깨어 그 스레드에 전함.
- 핀의 `route` = `{prs[], threads[{id,title}], why, kind(add/many/new)}`: 꽂을 때 정한 배달처. 관제실 스레드가 이대로 나눠 보냄(new 면 코디네이터에 새 스레드 요청).

## 보기
- **상황** 탭: 지금 보는 판(main + 합친 PR), 답할 것, PR 카드(색 = 바꾸는 칸, 누르면 숨김), 스레드 상태, 집 속에 든 것.
- **작업**(O): PR 이 바꾸는 2 m 칸을 PR 색 판으로, 두 PR 이 같은 칸이면 빨강. **재질**(V): 잎·풀·천(물렁함)을 연두 반투명 +
  집 몸통 속에 든 것 점(빨강 = 다른 생성기 조각이 집 속 → 거의 확실한 오류, 노랑 = 그 집 생성기 조각 → 자기 집 일부일 수도). build.py `clashes()`.
- 걷기·날기: 화면 한 번 클릭 = 마우스로 바로 둘러봄(Esc 풂). **F** = 십자선 자리에 핀, **G** = 발밑에 메모. 충돌은 Town10 과 같게(나무·얼룩·선 통과).

## 지적하기(2단계)
- **클릭** = 물건 고르기(노랑): 이름표가 있으면 그 물건 통째, 없으면 꼭짓점이 붙은 조각(다른 재질까지). 카드에서 조각 → 둘레 4 m → 건물(파랑, 바닥 다각형 안 전부) 로 넓힘.
- **Ctrl/⌘+클릭** = 그 물건에 바로 핀, **Ctrl/⌘+드래그** = 네모 영역 지적(안에 든 건물·물건·재질 목록이 핀에 붙음), **오른쪽 클릭** = 메뉴, **?** = 단축키.
  폰: 탭 = 고르기, 길게 누르기 = 메뉴, 「영역」 버튼 → 끌기.
- 핀 글쓰기: 빠른 말(떠 있음·관통함…) 누르면 덧붙음, **저장하고 바로 보내기**(Ctrl+Shift+Enter). 상황 탭 맨 위 「Claude에게 말하기」 = 자리 없는 지시(핀 `kind: "order"`).
- 핀 `target` = `{kind(obj/piece/patch/wide/bld/area/point), name, box[설계 x0,y0,z0,x1,y1,z1], n, mats, …}`. 스레드는 box 로 그 자리를 찾음.
- **이름표**: 생성기가 `tools/ue/glb.py` 의 `m.obj("H083")` 을 부르면(그 뒤 삼각형이 그 물건) 옆에 `<이름>.objs.json` 이 생기고, build.py `tag_glb` 가
  정점 속성 `_OBJ` 로 심어 manifest `layers[].objs` 에 이름을 둠(게임 glb·Godot 는 그대로). 소품·나무·기차는 build.py 가 구울 때 이름을 붙임.

## 파일
`preview.py`(합친 판·PR 칸) · `build.py`(데이터·집 속 검사) · `pack.mjs`(glb 압축: 텍스처 좌표 뺌·양자화·meshopt) · `rules.json`(원칙표) · `page/`(index.html·app.js, three.js 0.170 + three-mesh-bvh 0.8.3).
걷기는 Player10 값(반지름 0.24/옆걸음 0.19, 키 1.76, 눈 1.56, 턱 0.48, 턱오르기 1.28, 비탈 50°, 걷기 2.1·달리기 5.2 m/s).
