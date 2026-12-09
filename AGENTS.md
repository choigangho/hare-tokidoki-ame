# 맑음, 때때로 비 — 작업 규칙(에이전트 인계용)

일본 비탈 골목 마을을 1인칭으로 걷는 조용한 이야기 게임. 이 문서를 **먼저** 읽음(Claude·Gemini·agy 공통).
**엔진은 Godot 4.7.2**(2026-12-09 언리얼 → Godot 로 돌아옴). 언리얼 시절 규칙은 `docs/history/AGENTS_unreal_2026-12-09.md`.
한 일은 `git log`(커밋 메시지가 자세함), 맥에서 하는 순서는 `docs/design/v10/GODOT_v10.md`.

## 0. 꼭 지킬 것

- **원작 IP·실존 브랜드 금지**: 간판·회사 이름·로고는 지어내거나 비움. 특정 작품을 그대로 본뜨지 않음.
- **보안 설정 약화 금지.** 비밀값(키·토큰)은 커밋하지 않음.
- **다운로드·새 외부 계정·유료 결제는 사용자에게 먼저 물어봄.** (Fab/퀵셀 무료 에셋은 허락됨)
- 사용자 개인 정보(이메일 등)는 외부로 보내지 않음.
- 보고는 **짧고 쉬운 한국어**, 일본어 용어는 괄호 안에. 끝에 **반대 의견**(위험·대안)과 **질문 + 고를 것**.
- 날짜 되돌리기 금지. `git add -A`·`git add .` 금지(파일을 하나하나). `docs/shots/` 는 사용자 것.

## 1. 결정된 것(다시 묻지 말 것)

- **엔진 Godot 4.7.2**, 렌더러 **Mobile**(2026-12-09 맥 측정: Forward+ 보다 약 55% 빠르고 그림 거의 같음, GODOT_v10.md 4절), 물리 Jolt.
- **지도 v10**: 설계 `docs/design/v10/PLAN_v10.md`·`ZONE_v10.md`, 데이터 `world_v10.json`, 생성기 `tools/plan10/`(결정적).
  플레이 범위 = `world_v10.json` 의 `boundary`. 범위 밖은 가벼운 배경(겉껍데기 집·그림)만.
- **메시·표는 파이썬 생성기**(`tools/ue/make_*.py`, 이름만 ue, 엔진과 무관한 glb·json)가 만들고 `tools/godot10/sync.py` 가 `game10/data/` 로 모음.
- **에셋**: Fab(퀵셀 메가스캔, 무료)을 넉넉히. 몇 종만 반복은 싫어함. 일본 특유·상표 문제 물건(전봇대·자판기 등)은 직접 모델링. 목록 `QUIXEL_MODELS_v10.md`·`FAB_ASSETS_v10.md`.
- **지형과 어울림**: 건물·길이 비탈에 붙어 자란 느낌. 골목은 좁을수록 좋음. 아케이드 없음(열린 번화가). 큰 나무 꼭 필요.
- **플레이판은 8 GB 맥에서 부드럽게**가 먼저, 고화질은 홍보 영상에만.
- 시오리 모델 = VRoid(덜 애니풍, `SHIORI_MODEL_v10.md`).

## 2. 폴더(누가 고치나)

| 폴더 | 내용 | 맡는 곳 |
|---|---|---|
| `game10/` | 시작 장면 `Main.tscn`, 감독 `Director10`, 마을 `Town10`, 플레이어 `Player10`, 소리 `Sound10`, 화면 글씨 `Hud10`, 입력 `Input10`, 저장 `Save10`, 스팀 `Steam10`, 좌표·번역 `U`, 번역 표 `i18n/strings.csv` | 뼈대 스레드 |
| `game10/acting/` | 인물 `Figure10`·동작 `Acting10`·1인칭 손 `Hands10`·장면표 동작 `Acts10`·걸음 `Pace10`·문 `Door10`·VRM `Skin10` | 동작 스레드 |
| `game10/ui/` | 시작·멈춤·설정·카메라(FilmCamera)·글꼴·그림 | UI 스레드 |
| `game10/shaders/` | `surface`(표면+젖음), `rain`, `post`(필름 색) | 뼈대 |
| `game10/data/` | **git 제외**. sync.py 결과(glb·json·소리·Fab) | 만들어 씀 |
| `game10/Overrides.tscn` | 손으로 옮긴 자리(에디터에서). 생성물을 덮어도 안 지워짐 | 맥 |
| `tools/plan10/` `tools/ue/make_*.py` | 설계·메시 생성기 | 클라우드 |
| `tools/finish/` `game10/finish/` | 마감 구역(9절): 블록아웃을 지우고 모서리 깎은 돌·데칼·풀로 바꿔 끼움, 근접 사진기 `Look10` | 마감 스레드 |
| `ue/` `world/` `player/` `autoload/` | 언리얼판·옛 v9z(참고용, 지우지 않음) | — |

**같은 파일을 두 스레드가 동시에 고치지 않음.** 특히 `make_houses.py`·`make_meshes.py`·`Director10.gd`.

## 3. 좌표(틀리기 쉬움)

- 설계 m `(x, y 남+, z 위)` → Godot `(x, z, −y)`. 언리얼 cm `(X, Y, Z)` → Godot `(X, Z, Y)/100` = `U.p()`.
- 언리얼 yaw ψ(도) → 몸 `rotation.y = U.yaw_ue(ψ)` = −(ψ+90)°. 메시 yaw → `rotation.y = −yaw`.
- 장면표(`story.json`)·`pace_paths.json`·`props_v10.json` 좌표는 **언리얼 cm 그대로** 두고 읽을 때 `U.p()`.

## 4. GDScript 규칙

- **형을 적음**: `var a := 1.0`, `func f(x: float) -> Vector3`. 배열·사전에서 꺼낸 값은 `var n: String = d["k"]` 처럼 형을 밝힘(4.7 은 추론 못 하면 오류).
- 멤버 이름과 겹치는 매개변수 금지(Control 의 `size`, Node3D 의 `position` 등).
- 클래스는 `class_name X10`, 한 파일 한 클래스. 공유 상태는 `static var shared`.
- 다른 스레드 노드는 **그룹·메서드 있으면 부르기**로 느슨하게(`get_first_node_in_group("film_camera")`, `has_method`).
- 주석·로그는 한국어. 로그 머리 `[asa]`·`[town10]`.
- `.import`·`.uid` 파일은 **커밋**(`.godot/` 만 제외). `docs/` 는 `.gdignore` 로 가져오기 안 함.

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

## 7. 작업 방식(사용자 합의)

- **작업 단위는 크게**, 사진은 **핵심 시점에만**. 보여 주기 전에 **스스로 먼저 보고** 눈에 띄는 문제는 고침.
- 구조(땅·길·집 자리·옹벽·계단·배수)는 클라우드에서 스크립트 + 3D(glb) 로 자세히, 엔진에선 가져오기·재질·빛·fps·걷기 확인.
- **스레드 재사용**: 같은 구역 후속 + 1시간 안이면 그 스레드, 아니면 새 스레드(메모리에 구역 메모). PR 머지되면 스레드 닫기.
- 서로 걸린 스레드끼리는 직접 메시지. 넘길 파일은 `/mnt/project-files/` 에 두고 경로만.
- **검증 안 된 PR 이 3개를 넘으면** 새 코드 PR 을 멈추고 맥에서 묶어 검증부터. PR 에 `맥 검증 필요` 표시.
- 자주 바뀌는 "지금 상태"는 이 문서 말고 프로젝트 메모리·git log 에.

## 8. 커밋·푸시

1. 임시 파일 지우고 `git status` 확인. 바꾼 파일만 `git add -- 파일들`.
2. 큰 파일(수십 MB↑, `*.glb`, `game10/data/`)·비밀값이 없는지 확인.
3. `git fetch origin` 후 `git rev-list --left-right --count HEAD...origin/main` 이 `0 0`·`N 0` 이 아니면 멈추고 물어봄.
4. 커밋 메시지는 한국어로 자세히(무엇을 어디에).
5. 클라우드·병렬 스레드: 자기 `claude/...` 가지 + **PR**. 맥 작업: 한 단계마다 검사 → 커밋 → `git push origin HEAD:main`(사용자 허락).

## 9. 마감 규칙(가까이서 봐도 되는 조각, `tools/finish/make_finish.py`)

구역: `L26_sando`(+26 골목 x104~123 + 참배 돌계단 21단 전부), `L22_S6`(+22 골목 x100~126 + 이끼 돌계단 S6), `L17`(+17 골목 x104~140 + U자 측구 + S1), `L17_east`(+17 골목 x140~198 동선 + S4), `KEI`(신사 경내 下の段: 二の鳥居 뒤 돌계단 8단 + 敷石 참도·玉砂利 + 마당 가장자리 돌띠, 단 안에서 녹은 옹벽은 안 쌓음), `K_TAKE`(竹林の石段 + 旧街道 x146~200), `PLAZA_L5`(광장·상점길 아래 끝·横丁·+12 x198~213) — 2장 하굣길, `SA`(朝霧湯 바깥 뒷계단 `SA_ura`: 동쪽 옆문 → 벽 따라 콘크리트 계단 → +6 골목, c2_08·c6_03 장면 자리). 계단 아래 끝에 옆에서 붙는 길(옆문 등)이 있으면 벽 손잡이는 그 폭만큼 늦게 시작. 꺾인 계단은 곧은 토막(`TAKE#k`)으로 나눠 쌓고 꺾이는 곳에 층계참, 계단 모양은 `style` 로 덮어씀. 구역을 늘릴 땐 `ZONES` 에 다각형(또는 `"auto"` = 길 범위를 `auto_r` m 넓힌 띠 − 앞 구역)·길 범위만 더함(sync.py 가 마지막에 돌림).
- **모서리 깎기**: 바닥 돌 1.2 cm, 계단 앞돌·袖石 2 cm, 블록 0.8 cm, 덮개 0.6 cm, 막돌은 7~9각 윤곽(상자 금지).
- **땅에 박기**: 돌·연석·계단 앞돌 25 cm, 옹벽 돌은 바닥 밑 30 cm 부터. 계단은 단마다 몸통을 땅 밑까지(옆에서 판이 뜨지 않게).
- **땅 누르기**: 길·계단 폭 + 15 cm 안 땅 격자 정점은 마감 윗면 − 6 cm 아래로(지형이 길을 덮지 않게, 구멍 없이).
- **이음매**: 재질이 바뀌면 見切り 돌띠(폭 24 cm), 길↔풀은 연석(2 cm 높게), 돌 사이는 어두운 줄눈 바닥(1.2 cm 틈).
- **접지**: 정점 색 a = 땅에서 18 cm 안 아래쪽 어둡게(윗면 제외) + 벽 밑 이끼 데칼·물빼기 물때 데칼 + 풀 포기·잔자갈. 데칼은 Forward+·Mobile 만.
- **길 막음 금지(마을 전체, `tools/finish/clear_paths.py`)**: 걷는 길 폭/2 − 25 cm 안, 바닥 + 12 cm(계단 30 cm) ~ + 1.95 m 에는 풀 말고 아무것도 없음.
  담·난간·집·건물 조각이 들어오면 삼각형을 지움(반쯤 잘린 모델은 나중에 다시 만듦), 장면 소품(전봇대·반사경 등)은 6 m 안 가장 가까운 빈자리(담·집 속 제외)로 밀어냄, 기둥·가로대 같은 작은 조각은 걸리면 통째로 지움,
  큰 덩어리(담·집)는 통째로 못 지우니 통로 안 정점을 길 옆(폭/2 + 1 cm)으로 밀어냄. 굴 입구(`W_tunnel`·`W_portal`, 동선)·신사(도리이 기둥)는 표에만.
  나무는 make_scenery 가 심을 때 비켜 심음(안 되면 관목·뺌). 결과 `game10/data/finish/clear_report.json`. make_finish 가 끝에 돌림(원본은 `_orig/` 에서 매번 다시).
- **계단 골목**(`kind: stair`): 단마다 콘크리트 한 덩이(모서리 1.2 cm) + 코 미끄럼 홈 3줄 + 양옆 경계석, 위·아래 끝은 붙는 골목 가장자리에 맞춤. 옆은 단마다 경계석 대신 **경사 袖壁**(코 선 + 12 cm, 톱니 금지). 参道(`sando`)는 화강석 앞돌 + 敷石.
- **길 안 가파른 토막**(기울기 12 % 넘음): 화강석 돌계단(단 0.2 m) + 양옆 경사 袖石. 길 재질은 구역 `surf` 로 덮어쓸 수 있음(`shiki` = 가운데 화강석 판 1.6 m + 見切り + 양옆 玉砂利).
- **작은 길**(`Zone.minor`): 구역 안 블록아웃 흙계단(`R_dirt_steps`) → 다진 흙 단 + 통나무 앞막이(丸太土留め)·말뚝, 기울어진 쇠 발판(`R_steel_ladder`, 지붕 지름길 입구) → 녹슨 철골 계단(옆판 2 + 디딤판 + 손잡이), 위 끝은 올라서는 지붕 윗면까지.
- **나머지 동선 구역**(2026-12-09 밤): `MID_E`·`URA`·`L17_S23`·`L12_W`·`LC_E`·`LC_W`·`SOUTH`·`K_W`·`SQ` — 걷는 길 전부가 마감 구역(이어진 덩어리마다 하나).
- **돌담 天端**: 間知石·막돌·大谷石 모두 비탈 따라 기운 콘크리트 갓 한 줄(층층이 끊지 않음). 계단식 윗단은 블록담(1.5 m 이상)만. 물빼기 관은 높이 1 m 넘는 벽에 2 m 에 하나까지(남발 금지).
- **돌담 종류**: 間知石(`kenchi`, 谷積 마름모) · 野面積み 막돌(`ishizumi`) · **大谷石**(`W_oya~v`, 90×30 cm 布積み, 거의 수직, 2.4 m 이하 막돌 벽의 약 1/3, 벽 번호 해시로 결정) · 블록담(갓 위).
- **계단 모양**(`style`): 콘크리트(`stair`) · 화강석 앞돌 + 敷石(`sando`) · **野面石**(`noishi`, 단마다 윗면 평평한 막돌 2~4개 + 흙 줄눈, 裏参道·S6) · 흙 단 + 통나무(작은 길). 폭 1.8 m 넘는 계단·参道는 난간 양쪽, 벽에 붙은 쪽은 벽 손잡이(받침쇠). 꺾인 계단 층계참은 두 토막 방향의 가운데로 놓음, 평평한 토막은 판 한 장.
- **이끼 정도**(`MOSS` 표, 구역 `moss` 로 덮어씀): 0(깨끗) ~ 1(이끼·담쟁이). 신사 쪽 위 골목·돌계단·대숲·裏参道 = 많음, 아랫마을 골목·개울 = 중간, 광장·상점길·학교길·큰길 = 깨끗(풀도 솎음). 정도가 돌 색(누런 초록으로 섞기, 어둡게만 하지 않음)·벽면 이끼 얼룩(`moss_wall` 데칼)·담쟁이(`ivy` 카드, 갓에서 늘어짐, 벽 기울기 따라)·디딤 가장자리 이끼를 정함. 중간 골목 벽 몇 개(약 20%)는 이끼 벽으로.
- **바깥 철골 계단**(`tools/finish/steel_stairs.py` → `SM_Finish_STEEL.glb`): 坂の上アパート 外廊下 + 계단, 2층 셋집 4채, 3층 비상계단(꺾어 오름). **지어지는 집(LOT 이면 `play`)의 벽에만**, 걷는 길 통로(폭/2 + 45 cm)·다른 집에 걸리는 변은 버림. 층 높이는 make_houses 와 같게(기초 0.45 + 2.8 m).
- **굴**(`make_meshes` tunnels): 덮인 토막(점 4번째 값 1)에만 굴 상자. 옆벽은 꺾이는 곳 **바깥쪽만** 0.3 m 늘림(안쪽을 늘리면 통로를 막음), 갈림 자리(다른 굴·지하 길)는 비움, 비탈 토막 천장은 두껍게.
- **집 입구 계단**(`tools/plan10/grade.py` `_kirikomi`): 벽 따라 오르는 계단은 **문 쪽으로** 올라 문 앞 층계참에서 끝남(문을 지나쳤다 되돌아오지 않게).
- **걷기 검사**: `tools/plan10/walk.py game10/data/mesh` 는 `game10/data/finish/SM_Finish_*.glb` 도 읽음(마감 구역은 블록아웃이 잘려 있으므로).
- **검사**: `Look10`(아래)으로 바닥 0.3 m 높이 4방향 사진을 곳마다 찍어 뜸·관통·칼같은 경계를 먼저 고친 뒤 보여 줌. 검사 하늘은 `--sky=overcast`(비·필름색 끔).
  `VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a godot --path . --rendering-method forward_plus res://game10/finish/Look10.tscn -- --notitle --sky=overcast --look="x,y,h,방향,숙임,이름;..." --look-out=/tmp/look`(2~4분)

## 10. 함정(겪은 것)

- Godot 4.7 은 형 추론 실패를 **오류**로 냄(`for x in 배열` 의 x 를 쓰면 `for x: String in`).
- `CanvasLayer` 밑 Control 은 `set_anchors_and_offsets_preset(FULL_RECT)` 로(그냥 anchors 만 하면 크기 0).
- `class_name` 은 `--import` 를 한 번 돌려야 잡힘(헤드리스 검사 전에).
- 공유 폴더 `/mnt/project-files` 는 파일 하나 500 MB 까지.
- 옛 autoload(`Game` 등)는 v9z 용. `Game` 의 자동 해상도는 v10 에서 감독이 끔(화질은 F5·F6·F7).
- 생성물(glb)을 바꾼 뒤 화면을 찍기 전엔 `godot --headless --path . --import` 를 다시(안 하면 **옛 모델로 찍힘**, 전후가 똑같이 나옴).
- Jolt: StaticBody 하나에 모양 512개 넘으면 실패 → 나눠 붙임(Town10 은 재질 칸마다 하나).
