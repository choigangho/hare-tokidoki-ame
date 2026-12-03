# 맑음, 때때로 비 — 작업 규칙(에이전트 인계용)

Godot 4.7 포팅 작업을 이어받는 에이전트(agy·Claude 등)가 먼저 읽는 문서. 큰 계획은 `PLAN.md`, 걷기 설계는 `world/DESIGN_WALK.md`·`world/LAYOUT.md`.
지금까지 한 일은 `git log`(커밋 메시지가 자세함)로 확인.

## 0. 꼭 지킬 것

- **원작 IP·실존 브랜드 금지**(간판·회사 이름·로고는 지어내거나 비움), **보안 설정 약화 금지**, **다운로드·새 외부 계정 등은 사용자에게 먼저 물어볼 것.**
- 사용자에게는 **짧고 쉬운 한국어**로 보고. 일본어 용어는 괄호 안에(예: 대합소(待合所)). 보고 끝에 **반대 의견**(위험·아쉬운 점·대안)을 꼭 넣고, **질문 + 고를 것**으로 마무리(사용자는 원격으로 폰에서 따라옴).
- 구역 하나를 끝낼 때마다: 검사 통과 → 커밋 → 푸시(아래 6절). 사용자는 매번 푸시해도 된다고 허락해 둠. 날짜 되돌리기(backdate) 금지.
- 사용자 이메일 등 개인 정보는 외부로 보내지 않음.

## 1. 작업 순서(구역)

역 앞 로터리 → 상점가 → 사진관·옛 국도(旧街道)·주택가·고가 아래 → **학교(지학실 포함)** → 신사 → 스토리/인물/오디오 이식.

한 번에 구역 하나: 만들거나 고치고 → 그 구역의 샷·걷기 경로를 `tools/specs/town9_views.json` 에 추가 → `tools/check.sh` 로 검사 → **시트 그림을 직접 보고** 문제 고침 → 통과하면 커밋·푸시.

## 2. 지금 상태(2026-12-03, 마을 전 구역 + 학교 보강 완료)

끝난 것: 역 앞 아케이드(1965), 아케이드 가게 앞 채우기, 틈새 골목, 사진관(柳瀬写真館)·宿場 길가, 버스길·정류장·택시·주차·자전거, **학교 구역(県立朝霧高校·지학실·암실·본관 옥상 개방·오클루전 컬링)**, 신사·사찰 구역(朝霧神社·湧水/水神·朝霧寺), 주택가·고가 아래(朝霧湯·高架下·火の見櫓·あさぎり公園·地蔵堂).
- 버스 노선: 旧街道 → `駅前東通り`(5.5 m, 로터리 ↔ 가도 동쪽 x≈118) → 로터리(좌측통행, 시계 방향).
- 로터리 중심 (108.4, -45.7), 타원 반지름 (9.5, 5.5), 길 폭 4.5.
- 학교: v9e-3 배치(부지 x 22~158, z 125~235). 건물 8채(大階段ホール·본관·A동·B동·관리동·연결복도·체육관·식당) + 2단 구름다리(2F 실내·3F 옥상) + 본관 3F 동쪽 꺾인 계단·옥상 탑옥(屋上塔屋)·열리는 철제 옥상 문(`school_roof_door`)·본관 옥상 개방(2.25m 철망 울타리·벤치·마을 조망) + 정문·동문·울타리·운동장②·숲/원형계단·테라스 계단 4곳·2F 안뜰(은행나무) + A동 3F 지학실(사진부)·암실(지학준비실, 붉은 안전등·수도꼭지·스위치·미닫이문) + `Town9._school_occluders()`(`BoxOccluder3D` 11개)로 실내 3F 오클루전 컬링(v88 암실 draws ~1237, 56fps). 예전 `tools/specs/school.json`·`school_wing.json` 은 구 `world/town/` 장면용.
- 신사·사찰: `朝霧神社`(`鎮守の石段` + 돌 一の鳥居·주홍 二/三の鳥居 + 社号標·유래판·석등 + 계단 중간 나무 전망대 + 상단 돌계단 + 경내 拝殿·本殿·千木/鰹木·賽銭箱·注連縄·手水舎(수도꼭지)·絵馬掛け·社務所·おみくじ·狛犬·御神木·삼나무 숲), `湧水・水神`(-59.5, 73), `朝霧寺`(山門 걸어 통과 + 本堂 + 崖際 墓地).
- 주택가·고가 아래: `朝霧湯`(銭湯 -82,-40, 궁조리 입구·'ゆ' 포렴·16m 벽돌 굴뚝), `高架下`(교각 #3 함석 창고·포장마차 선술집 `あさぎり軒`·자판기·자전거, 교각 #9 문형교각 아래 나트륨등·주차장·경차·쓰레기장), `火の見櫓`(-2,44, 12.5m 철골 망루·반쇼·소화전함·마을 게시판), `防火水槽`(22,42), `あさぎり公園`(22,48.5, 2인 그네·모래터·식수대 WaterTap·벤치·공원등), `地蔵堂`(-6,-8, 빨간 턱받이) + `祠(枡形)`(30,6), 주택가 골목 소품(커브미러·자판기·우체통·게시판·쓰레기장).

남은 일(다음 단계):
1. **스토리/인물/오디오 이식** (전 구역 공간·걷기 동선·상호작용 물건 준비 완료).

지난 작업에서 남은 아쉬운 점(반대 의견으로 보고했던 것):
- 기계식 주차 건물(아케이드 뒷길, 앞면 가운데 (99.2,-26.05)) 1층 입구 앞에 녹슨 전봇대 하나. `_block()` 으로 막아도 안 빠짐 → 다른 단계(Godot 쪽 또는 다른 생성기)에서 세우는 것 같음. 원인 미확인.
- 코인 주차(역 북쪽 (107.6,-119.8))는 땅이 좁아 통로를 땅 밖으로 3 m 넓힘.
- 샷 v66 은 옆 가게 검은 유리가 화면을 많이 가림.
- 東通り 꺾인 곳 필지 하나가 길에 0.22 m 걸침.

## 3. 파이프라인과 명령(저장소 루트에서, 셸은 zsh)

| 단계 | 명령 | 결과 |
|---|---|---|
| 설계도(길·필지) | `python3 tools/plan/town_v9.py docs/design/plan v9z` | `docs/design/plan/plan_v9z.json` 등 |
| Godot 데이터로 | `python3 tools/plan/export_godot.py docs/design/plan v9z` | `world/town9/data/{town,detail,height}_v9z.*` |
| 손으로 짓는 소품·집(Blender) | `blender -b -P tools/style/build_town9_detail.py -- "$PWD/world/town9/data" v9z "$PWD/assets/town9/town9_detail.glb" < /dev/null > /tmp/build.log 2>&1` (약 1분) | `assets/town9/town9_detail.glb`(커밋 안 함, 337 MB), `world/town9/data/hero_v9z.json` |
| 간판 그림판 | `python3 tools/style/bake_hero.py hero_signs` | `assets/textures/gen/p_atlas_hero_Color.png` |
| 검사 | `tools/check.sh world/town9/Town9View.tscn tools/specs/town9_views.json <출력폴더>` | `<출력폴더>/sheet.png`, `report.txt`, 줄마다 `PASS/FAIL` |
| 검사(넓은 샷) | `tools/check.sh world/town9/Town9View.tscn tools/specs/town9.json <출력폴더>` | 같음 |

- 빌드 뒤 `grep -c WROTE /tmp/build.log` 가 1 이어야 하고, `Traceback` 이 없어야 함. 소품 함수는 `[transit]` 같은 꼬리표로 print 함(자리 건너뜀도 여기 나옴).
- 설계도는 **결정적**(같은 입력 → 같은 출력). 길을 바꾸면 그 근처 필지만 바뀜.
- 잠깐 쓰는 검사 스펙은 `tools/specs/_n.json` 에 쓰고 **커밋 전에 지움**.
- 출력 폴더는 저장소 밖(예: `/tmp/chk_xxx`)에.

### 샷·걷기 경로 형식(`town9_views.json`)

- 샷: `{"name": "v77_이름", "pos": [x, y, z], "yaw": 도, "pitch": 도}`. y = 땅높이 + 1.6 정도. `yaw = degrees(atan2(-(tx-x), -(tz-z)))` (목표점 (tx,tz)를 봄).
- 걷기: `{"name", "start": [x,y,z], "points": [[x,y,z],...], "tol": 0.6, "timeout": 25, "run": false}`. y = 땅높이 + 1.0.
- 땅높이: `world/town9/data/height_v9z.npy`(1 m 격자, 원점은 `detail_v9z.json` 의 `x0`,`z0`) 쌍선형 보간.
- 이름 번호는 마지막(v110) 다음부터. 좌표계: x 동(+), z 남(+), 위에서 내려다본 샷은 `pitch -89, yaw 0`(화면 위 = 북).
- **카메라가 벽 안에 들어가기 쉬움**(길 폭 6 m 안팎). 시트를 보고 벽만 보이면 옮길 것.

### fps 판정

`min_fps` 30 은 이 맥에서 부하에 따라 크게 흔들림(같은 장면이 8↔24, 18↔31). FAIL 이 나면 그 샷만 `_n.json` 으로 두 번 다시 돌려 보고, 바꾼 곳과 먼 샷도 같이 떨어지면 소음으로 판단. 진짜 느려졌는지는 tris·draws 숫자를 비교.

## 4. 코드 구조

- `tools/style/build_town9_detail.py`: 집·석축·전봇대 등 전체 생성. 맨 앞에서 `hero_shops.py` 를 exec 하고, 그것이 차례로 `hero_mansion.py`, `hero_city.py`, `hero_studio.py`, `hero_transit.py`, `hero_school.py`, `hero_shrine.py`, `hero_town.py` 를 exec(**전역 공유**, import 아님).
- 공통 도구는 `tools/style/vlib.py`(`from vlib import *`): `prim`, `box`, `cyl`, `blob`, `decal`, `roof_gable`, `window`, `rot`, `ATLAS`, `BOXF`, `G`(게임 → 블렌더 좌표).
- 면(Face): `mkface((cx, cz), (nx, nz), L)` → `F.P(u, y, o)` = 면 가운데에서 가로 u, **절대 높이 y**, 바깥(법선 쪽) o. `fb(F, 재질, u, y, o, 가로, 높이, 두께, 색)` = 면 기준 상자. `hcol(F, u0, u1, o0, o1, y0, y1)` = 걷기 충돌 상자.
- **HERO(손으로 지은 집)**: `hero_shops.py` 의 `HERO = {(필지 중심 x, z): 함수}`. 필지 중심이 **1.5 m 안**이어야 붙음 → 설계도를 다시 뽑아 필지가 움직이면 키를 고칠 것. `HERO_POLY` = Godot 설계도 덩어리(bld_*)를 지울 땅, `HERO_COL` = 충돌, `HERO_LIGHTS` = 불빛, `HERO_USE` = 여닫는 문. Godot 쪽 자르기는 `world/town9/Town9.gd` 의 `_hero_cut`.
- 틈새 골목은 `hero_city.py` 의 `gap_trim` 이 **자동으로** 이웃 필지 쌍을 찾음 → 필지가 움직이면 틈 위치도 움직임(걷기 경로 `틈새_*` 를 새 자리로 옮겨야 할 수 있음).
- 잡소품(전봇대 등)이 자리를 피하게 하려면 `hero_transit.py` 의 `_block(네 점)` (in_bldg 에 넣음).
- 간판 그림판 `decal("hero", 중심, 폭, 높이, rot(yaw), 칸번호)`, 아틀라스는 **2열 × 18줄(512×128 칸)**:
  0 松尾茶舗, 1 御茶, 2 차림표, 3 品書き, 4 달력, 5 柳瀬写真館, 6 記念撮影, 7 세피아 사진, 8 버스 둥근 판 넷(駅前·駅入口·本陣前·東町), 9 정사각 넷(時刻表·P·TAXI·空車), 10 タクシーのりば, 11 月極駐車場, 12 코인 주차 요금, 13 駐輪場, 14 自転車置場, 15 버스 행선판, 16 정사각 넷(1年·2年·3年·職員), 17 一般車 乗降場, 18 バスのりば, 19 公衆電話, 20 県立 朝霧高等学校, 21 정사각 넷(朝霧高校 동판·昇降口·体育館·写真部), 22 교실명 넷(地学室·準備室·標本室·職員室), 23 지학실 칠판, 24 복도 게시판(写真部 部員募集 등), 25 사진부 흑백 핀보드, 26 정사각 넷(暗室中·1F·2F·3F), 27 정사각 넷(시계 3:40·校章 朝·屋上·消火栓), 28 朝霧神社 현판, 29 정사각 넷(朝霧神社 세로비·奉納·おみくじ·手水舎), 30 朝霧神社 유래·참배안내, 31 정사각 넷(授与所·絵馬·水神·朝霧寺), 32 朝霧湯 간판, 33 정사각 넷(ゆ·防火水槽·あさぎり軒·高架下倉庫), 34 朝霧町内会 동네 게시판, 35 정사각 넷(あさぎり公園·가상 자판기 진열창·消火栓·頭上注意).
  정사각 칸 일부는 `dsub(..., 칸, k)`, 둥근 판은 `ddisc`(hero_transit.py). 칸을 늘리면 `bake_hero.py` 의 rows 와 `vlib.py` 의 `ATLAS["hero"]` 를 같이 바꿈.
- 재질 이름은 Godot `world/common/StyleC.gd` 에 있어야 함(`BASE` 색 + `_make` 의 `match`, 또는 `PBR` 표). 새 재질은 거기 추가.

## 5. 함정(겪은 것)

- zsh 는 `$FILES` 를 낱말로 안 나눔 → 파일 목록은 배열 `FILES=(a b c)` 로.
- `hero_city.py` 안에서 `D` 는 지역 변수(깊이)와 겹침 → 전역 데이터는 `globals()["D"]`.
- `interior` 재질은 아주 어두움(0.07) → 열린 가게 안은 plaster·선반·불빛으로.
- `paint_metal` 은 녹 얼룩 무늬 → 매끈한 칠(차 등)은 `car_paint`.
- `concrete_pole` 은 녹슨 쇠처럼 보임.
- 그림판 색 지정은 0~1 실수(bake_signs.fit_text).
- matplotlib 로 지도 그릴 때 한글·일본어 글꼴: `plt.rcParams['font.family'] = ['AppleGothic', 'Hiragino Sans']`.
- 위에서 내려다본 샷은 읽기 어려움 → 설계도 JSON(`plan_v9z.json` 의 roads/buildings/fills/reserved)으로 평면도를 그려 자리를 정하는 게 빠름.
- Jolt 물리 엔진은 `StaticBody3D` 하나에 충돌 모양이 너무 많으면(512 초과) 복합 모양 생성에 실패함 → `Town9._hero_bodies` 는 64개씩 `HeroBody_0..N` 으로 나눠 붙임.

## 6. 커밋·푸시

1. `tools/specs/_n.json` 지우기. `git status` 로 확인.
2. 바꾼 파일만 **하나하나 지정해서** `git add -- 파일들`(`git add -A` 금지. `docs/shots/` 는 사용자 것이라 건드리지 않음).
3. 비밀값(키·토큰)과 큰 파일(수십 MB↑, 특히 `*.glb`)이 없는지 확인.
4. `git fetch origin` 후 `git rev-list --left-right --count HEAD...origin/main` 이 `0 0` 또는 `N 0` 이 아니면(main 이 갈라졌으면) **멈추고 사용자에게 물어봄**.
5. 커밋 메시지는 한국어로 자세히(무엇을 어디에, 샷 번호, 걷기 경로 이름). 예: `git log -3` 참고.
6. `git push origin HEAD:main && git push origin HEAD` (작업 가지 `town-v9-godot`).
