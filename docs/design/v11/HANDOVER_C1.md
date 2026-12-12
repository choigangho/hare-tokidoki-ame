# v11 첫 구역(C1) 인계 — 2026-12-13 00시 KST

## 어디
- 가지 `claude/project-thread-gbvrla`(PR 53). 구운 결과물 `game10/data/v11/`(메시·finish·trees)도 커밋돼 있음(.gitignore 에서 v11 만 풂).
- 이 가지는 `project.godot` main_scene = `game10/review/Review.tscn` → Godot F5 = v11 지적 게임.
- 맥 원래 폴더 `~/Documents/GitHub/hare-tokidoki-ame` 는 이 가지(ce26131 까지 받음). 옛 가지 k0uekn 의 변경은 `git stash` "before-gbvrla". 사용자는 pull → F5 만.

## C1
- `tools/plan11/chunks.py`: C1 = x150~200, y40~90(역 앞 선로 옆길·큰 건널목·북쪽 계단). 조각 밖은 `chunk_clip.py` 가 버림(`V11_ALL=1` 이면 끔), 지적 게임이 둘레에 안 보이는 벽.
- 굽기: `tools/plan11/run_v11.sh`(전체) 또는 `make_world11.py`·`house_roofs.py`·`finish11.py <data> game10/data/v11/mesh`(약 2.5분) → `godot --headless --import` → 커밋.

## 도구
- `finish11.py`: v10 make_finish(PR 19 참배 골목) 재사용 — 옹벽 돌(Zone._wall), 골목 石畳(Zone._ishidatami)·화강석 단·경사 袖壁(lanes10), 찻길 흰 선·측구, 건널목·침목·레일, 전봇대·전선, 소품, 손 디자인 층(design: 헌 레일 울타리·나무·화분·집 밑 基礎 치마), 풀.
- 나무: `game10/data/v11/trees`(tools/trees 4종) + trees.json `extra`(finish11 이 씀), `Trees10.dir/extra_only`.
- 화풍 시험(미완): `game10/shaders/pen.gdshader` + `game10/Pen10.gd`(T 로 켜고 끔, `--pen`). Director10 이 붙임. 클라우드 Mobile 렌더(lavapipe)에선 잎이 검게 나와 판단 어려움 — 맥에서 볼 것.

## 키(맥북)
- 핀 1~6, 보내기 B(F9), 화질 8·9·0(F5~F7), 큰 지도 M, 도장 P, 화풍 T.

## 남은 문제(사용자 평: 예전 참배 골목 80점 대비 50점)
- 고증·디자인 밀도 부족: 규칙 생성 위주, 눈높이로 한 곳씩 손으로 채운 양이 적음. 다음엔 PR 19 처럼 좁은 곳 하나(북쪽 계단 골목)를 근접 사진 수십 장 돌리며 손으로.
- 북쪽 계단 위(180,83) 옆 하늘 비치는 틈, 녹나무 자리 없음, 커브 거울 0, 조각 밖 빈 들판.
- 집 겉(지붕·부품)은 house_roofs·house_dress 1차 그대로.
