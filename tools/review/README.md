# 지적 게임 (걸으며 지적하기)

마을을 직접 걸으며 이상한 곳에 핀을 꽂는 검수 놀이. 스샷 찍어 붙이고 글 쓰는 대신 게임 안에서 끝냄.
코드 `game10/review/`(뼈대 파일은 안 고침 — `Review.tscn` 이 본편 `Main.tscn` 을 띄우고 그 위에 얹음), 도구 `tools/review/`.

## 켜기

```
tools/review/play.sh            # = godot --path . res://game10/review/Review.tscn  (새 마을 v11, 옛 마을은 -- --world=v10)
```

마을이 바뀌었으면 먼저 `python3 tools/godot10/sync.py --v11 && godot --headless --path . --import`.

## 단추

| 단추 | 하는 일 |
|---|---|
| `1`~`6` | 보는 곳에 핀: 1 이상함 · 2 뚫림·뜸 · 3 크기·비례 · 4 막힘·못 감 · 5 허전·밋밋 · 6 여기 좋음 |
| 왼쪽 클릭 | 1(이상함) 과 같음 |
| (글 상자) | 한 줄 쓰고 `Enter`(안 써도 됨) · `Esc` 취소 · `Tab` 종류 바꾸기 |
| `Z` | 방금 꽂은 것 취소 |
| `M` | 큰 지도(북쪽이 위). 누른 곳으로 순간이동 |
| `L` | 처리 상태 목록: 고쳤대요 · 하는 중 · 답 기다림(보냄) · 안 보냄 · 끝남. 줄을 누르면 그 지적을 꽂던 자리·보던 쪽으로(바로 `Y`/`N`), 휠로 넘김 |
| `P` | 지금 있는 조각에 합격 도장(다시 누르면 취소) |
| 핀을 보고 `X` | 그 핀 지우기 |
| 초록 핀을 보고 `Y` / `N` | 스레드가 고쳤다는 것: 맞음(닫힘) / 아직 이상(다시 열림) |
| `F9` | 지적 보내기(깃 가지 `review-pins`) + 채팅에 붙일 한 줄을 복사 |
| `H` | 도움말 접기 |

점수: 핀 10 · 글 +5 · 그 조각 첫 지적 +20 · 45초 안에 연달아 +2씩(최대 +10) · 고친 것 확인 15 · 조각 합격 30 · 걸어본 곳 25/50/75/100 % 마다 30.

## 파일(지적 폴더 = `$HARE_REVIEW_DIR`, 기본 `~/hare-cache/review-pins`)

- `pins/<id>.json` — 지적 하나. `at` 설계 m `[x 동, y 북, z 위]`(Godot `(x, z, −y)`), `kind`·`text`, `say`(사람 말), `target{layer, slot(재질 칸), part, house(집 id), name, lane, lane_d}`,
  `above_ground`(땅에서 높이), `chunk`(조각), `eye{at, yaw, pitch, tour}`(본 자리 — `--tour` 에 그대로), `build`(그때 커밋), `status`(new/closed/gone), `rejected`, `log`.
- `shots/<id>.jpg` — 그때 화면(지적 게임 글씨는 빼고). **가운데 고리 = 찍은 자리.**
- `stamps.json` — 조각 합격 도장 `{조각 id: {ok, time, build}}`. "조각 해금" 판정에 쓰면 됨.
- 점수·걸어본 곳은 그 컴퓨터에만(`user://review_state.json`).

`F9` = `tools/review/send.sh`: 지적 폴더를 따로인 작은 깃 폴더로 만들어 가지 `review-pins`(코드 없음, 핀만)에 올림.

## 스레드가 읽고 답하기

```
python3 tools/review/pins.py                    # 열린 지적(가지 review-pins → /tmp/hare-pins), --chunk 마6 · --box x0,y0,x1,y1 · --house B2373 · --json
python3 tools/review/pins.py doing <id> "지붕 스레드가 보는 중"
python3 tools/review/pins.py fix <id> "처마를 20 cm 내림"      # → tools/review/fixed/<id>.json, 고친 커밋에 같이 git add
```

켤 때 지난번 뒤로 새로 온 답이 있으면 "새 답 N개 — 고쳤대요 a · 하는 중 b" 알림(본 답은 `user://review_state.json` 의 `seen_replies`), 점수판에도 한 줄.
답 파일은 **고친 코드와 같은 커밋**으로 들어가므로, 사용자가 새 판을 받으면 그 핀이 초록("고쳤대요")으로 바뀌고 `Y`/`N` 으로 확인함.
`N` 이면 `reopened` — 다시 고친 뒤 `fix` 를 한 번 더 적으면(시각이 바뀜) 다시 초록.
화면은 Read 로 `…/shots/<id>.jpg`. 다시 보기: `godot --path . -- --world=v11 --tour="<eye.tour>" --tour-out=/tmp/t`.

## 조각

`world_v11.json` 에 `chunks: [{id, name, poly: [[x, y], …], state: "open"|"locked"}]` 가 있으면 그걸 쓰고, 없으면 40 m 바둑판(`가1`… 열 = 가나다 서→동, 행 = 북→남).
`open` 조각이 하나라도 있으면 **조각 해금** 판: 열린 조각 묶음의 바깥 둘레에 안 보이는 벽(충돌만, 높이 400 m — 열린 조각끼리 맞닿은 변은 비움)을 세우고,
큰 지도는 열린 조각 둘레만 크게, 나머지 조각은 어둡게, 순간이동·걸어본 곳 %도 열린 조각 안만. 벽은 지적 게임으로 켰을 때만 있음(`Review10._build_fence`).

## 시험(클라우드)

```
git init -q --bare /tmp/rv-remote.git
HARE_REVIEW_DIR=/tmp/rv-pins HARE_REVIEW_REMOTE=/tmp/rv-remote.git xvfb-run -a -s "-screen 0 1600x900x24" godot --path . \
  --rendering-method gl_compatibility res://game10/review/Review.tscn -- --review-test=/tmp/rvtest
```

스스로 핀 3개·도장·큰 지도·순간이동·보내기까지 하고 화면 6장을 남김. **`HARE_REVIEW_REMOTE` 를 안 주면 보내기는 건너뜀**(진짜 저장소에 시험 핀이 올라가지 않게).
