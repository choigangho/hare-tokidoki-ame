# 맑음, 때때로 비 — UI·그림 설계 v10 (2026-12-09)

시안 그림: `docs/ui/mock/*.jpg`(1920×1080), 스팀 그림 한 장 모음: `docs/ui/steam_sheet.jpg`, 아이콘: `docs/ui/icon/`.
스팀·홍보 원본 PNG(17 MB, 저장소 밖): 프로젝트 파일 `ui/steam/`. 코드 초안: `tools/ui/ue_draft/AsaUI.{h,cpp}`(맥 빌드를 깨지 않게 Source 밖에 둠 — 넣을 때 `ue/Asagiri/Source/Asagiri/` 로 옮김).
만드는 스크립트: `tools/ui/`(결정적 — 같은 입력이면 같은 그림). 전부 클라우드에서 에디터 없이 만듦.

## 0. 지킬 것

- **2036년 시오리의 부재·이유는 UI·홍보 그림 어디에도 없음.** 장 이름·필름 수·메뉴 글귀도 그 사실을 암시하지 않게(예: 「남은 필름」은 쓰되 「마지막」「없는」 같은 말 안 씀). 경고문 없음.
- 실존 상표·필름 회사 표시 없음: 필름 가장자리 글자는 `▸ 12` 같은 칸 번호만(주황), 상표 자리는 비움.
- 화면에 글자를 최소로. 걷는 동안 기본 화면엔 자막 말고 아무것도 없음(목표는 장 시작·막혔을 때만).

## 1. 한 줄 방향

> **창 너머 여우비.** 지학실 창에 맺힌 빗방울 너머로 흐린 비탈 마을이 보이는 장면(여는 30초 「어, 비 온다.」)을 게임의 얼굴로 씀.
> 2026 화면 = 필름(따뜻한 회색·그레인·명조·주황 칸 번호), 2036 화면 = 깨끗한 디지털(밝은 회색·고딕·그레인 없음).

- 빗방울은 그림이 아니라 계산으로 만듦(`tools/ui/keyart.py`: 방울마다 작은 렌즈처럼 뒤집힌 풍경 + 가장자리 어둡게 + 하이라이트). 그래서 「AI 그림」 냄새 대신 사진 느낌.
- 바탕 마을은 아직 단순한 면을 흐린 것. **맥에서 진짜 장면을 찍으면 `--bg 사진.png` 로 바꿔 끼우면 같은 유리·로고가 그대로 얹힘**(5절).

## 2. 색·글꼴

| 이름 | 값 | 쓰임 |
|---|---|---|
| 인화지 Paper | `#EEEAE1` | 시작 화면 김 서린 유리, 2026 밝은 바탕 |
| 먹 Ink | `#22282D` | 밝은 바탕 위 글자, 로고 |
| 빗빛 Rain | `#7D8C95` | 화자 이름, 보조 글자 |
| 필름 주황 Amber | `#C98B45` | 고른 메뉴 줄 앞 선, 필름 칸 번호, 구도 맞음 표시(뷰파인더) — **딱 이 셋에만** |
| 2036 Clean | `#F4F6F7` / 글자 `#1D2226` | 2036 장 카드·휴대폰 |
| 어두운 바탕 글자 Light | `#F3F1EC` | 일시정지·설정·자막 |

글꼴(전부 SIL OFL 1.1 — 상업 게임에 넣어 팔아도 됨, 글꼴만 따로 팔지 않으면 됨. 라이선스 원문을 `Content/Fonts/OFL_*.txt` 로 같이 둠):

| 글꼴 | 파일(`ue/Asagiri/Content/Fonts/`) | 쓰임 |
|---|---|---|
| 고운바탕 Gowun Batang | `GowunBatang-Regular.ttf` (8 MB, 한글 11,172자) | 로고·메뉴·자막·장 카드(2026) |
| 시포리 명조 Shippori Mincho | `ShipporiMincho-Regular-JIS.ttf` (7 MB, JIS 1·2수준 한자로 줄임) | 위 글꼴의 일본어 가나·한자 대신(합성 글꼴 sub) |
| 프리텐다드 JP Pretendard JP | `PretendardJP-Regular.otf`, `-Medium.otf` (각 3.7 MB, 한·일·영) | 설정 표·키 안내·2036 화면 |
| 나눔손글씨 펜 Nanum Pen Script | `NanumPenScript-Regular.ttf` (3 MB) | 시오리 촬영 노트 |

- 지금 HUD 는 엔진 `DroidSansFallback` 을 씀 → `AsaUI::Serif()` 로 바꾸면 됨(6-1절).
- 중국어 자막을 하면 간체 글꼴(예: Noto Serif SC, OFL)을 sub 로 하나 더 넣어야 함. 일본어판 노트 손글씨는 Klee One(OFL) 예정.
- 크레딧에 글꼴 이름·OFL 표기를 넣을 것(OFL 조건은 아니지만 관례 + Pretendard 는 이름 표기를 권함).

## 3. 메뉴 화면

### 3-1. 시작 화면 — `mock/title.jpg`

- **바탕은 그림이 아니라 실제 맵**: 지학실(特別棟 3F) 창 안쪽 카메라, 창 유리에 빗방울 재질(화면 공간 방울 + 흘러내림, 느리게 움직임), 밖은 여우비. 카메라는 아주 천천히 숨 쉬듯 흔들림(±0.3°). 소리: 창 빗소리 + 먼 5시 차임 없음(차임은 3장 끝 거라 아낌).
- 왼쪽 40 % 는 김 서린 유리처럼 밝게(`Content/UI/title_mist.png`), 그 위 먹색 로고(`logo_ko_ink.png`, 787×230)와 메뉴.
- 메뉴: 이어 걷기 · 처음부터 · 장 고르기 · 설정 · 만든 사람들 · 끝내기. 저장이 없으면 「이어 걷기」「장 고르기」는 흐리게(32 %).
- 고른 줄 = 앞에 주황 선 22×2 px + 글자 100 %, 나머지 72 %. 마우스·키보드·게임패드 다 됨.
- 처음 켤 때 순서: 엔진 스플래시 → 검은 화면 1초 → 빗소리 먼저 → 화면 밝아짐(1.5초) → 로고 → 메뉴. 「아무 키나 누르세요」 화면은 없음.

### 3-2. 일시정지(Esc) — `mock/pause.jpg`

- 게임 멈춤 + 화면 흐림·채도 낮춤(포스트 프로세스 `DepthOfField`/`ColorSaturation` 으로 — Slate 엔 흐림 없음) + 왼쪽 어두운 판.
- 왼쪽 위: `2026 · 7월 · 3장` / 장 이름 / `▸ 12 / 36`(지금 필름 칸 — 2036 장에선 숨김).
- 메뉴: 계속 걷기 · 노트 보기 · 필름 보기 · 설정 · 이 장 처음부터 · 시작 화면으로.

### 3-3. 설정 — `mock/settings.jpg`

탭 5개(Q/E 또는 LB/RB), 줄 고르기 ↑↓, 값 바꾸기 ←→, R 기본값, Esc 저장하고 닫기. 오른쪽에 고른 줄 설명.

| 탭 | 항목(값) | 저장 | 누가 적용 |
|---|---|---|---|
| 화면 | 화질(가벼움/보통/높음 = 지금 F5/F6/F7), 해상도, 화면 모드(전체/전체(창)/창), 프레임 제한(30/60/120/없음), 수직 동기화, 밝기, 시야각(60~100°), 걸을 때 화면 흔들림(끔/약하게/보통) | 해상도·창·프레임·수직 동기 = 엔진 `GameUserSettings`, 나머지 = `GameUserSettings.ini [Asagiri.Settings]` | 엔진 것은 `FAsaSettings::ApplyEngine()`, 화질은 `AsaDirector::ApplyQuality`, FOV·흔들림은 `AsaCharacter` |
| 소리 | 전체, 음악, 빗소리·동네 소리 | 〃 | 사운드 클래스(소리 작업 때) |
| 조작 | 마우스 감도, 위아래 뒤집기 (나중: 키 바꾸기) | 〃 | `AsaCharacter` |
| 자막·언어 | 언어(한국어/日本語/English), 자막 크기(작게 28 / 보통 34 / 크게 42 px@1080p), 자막 뒤 띠 | 〃 | HUD |
| 걷기 영상 | 걷기 영상 모드(목표·키 안내·저장 표시 숨김), 그 모드에서 자막 켬/끔 | 〃 | HUD |

### 3-4. 장 고르기 · 만든 사람들 · 저장(시안 없음, 규칙만)

- 장 고르기: 다 걸은 장만. 2026 장은 필름 칸(장마다 첫 컷 사진), 2036 장은 휴대폰 사진 칸. 장 이름 + 날짜만, 줄거리 요약 없음.
- 만든 사람들: 검은 바탕에 천천히 올라감, 빗소리만. 맨 끝에 엔진 문구(언리얼 EULA 가 요구하는 「Unreal® Engine」 상표 문구)와 글꼴·소리 출처.
- 저장: 장 시작·사진 한 장 찍을 때마다 자동 저장(장 번호, 단계, 찍은 컷 번호들, 설정 아님). 저장 중엔 오른쪽 아래 작은 우산(`save_umbrella.png`) + 「저장 중」 1.5초.

## 4. 게임 안 화면

| 화면 | 시안 | 규칙 |
|---|---|---|
| 걷는 중 | `hud_2026.jpg` | 기본은 글자 없음. 목표(왼쪽 위, 장 이름 작게 + 한 줄)는 장 시작 6초·막혔을 때만. 상호작용은 화면 가운데 약간 아래 `[E] 문 열기` |
| 자막 | `hud_2026.jpg` | 아래 가운데, 바닥에서 118 px. 화자 이름(고딕 18, 회청) 위 + 대사(고운바탕 34, 그림자). 한 번에 두 줄·한 줄 24자 안팎까지. 세키네 독백은 이름 없이 기울임 대신 흐리게(80 %) |
| 장 카드 2026 | `chapter_2026.jpg` | 검은 필름 리더 + 그레인. 장 번호(작게) / 장 이름(64) / `2026년 7월 · 비`. 왼쪽 위 칸 번호 주황 |
| 장 카드 2036 | `chapter_2036.jpg` | 밝은 회색 바탕, 고딕, 그레인 없음, `2036.03.09 SUN · 흐림` |
| 뷰파인더 2026(F) | `viewfinder_2026.jpg` | 레인지파인더 밝은 테 + 가운데 초점 창, 주변 어둡게. 노트 구도와 맞으면 테가 주황. 아래에 칸 번호와 노트 한 줄. **노출계 같은 전문 표시 없음** |
| 휴대폰 2036(F) | `phone_2036.jpg` | 휴대폰 화면 테두리, 3분할 격자, 점선 = 노트 사진 구도, 흰 셔터. 문자 알림은 폰 위쪽 둥근 상자(보낸 사람·시간·한 줄) |
| 노트(Tab) | `notebook.jpg` | 줄 노트 펼침, 손글씨(나눔손글씨 펜 37). 찍은 칸은 흐리게 + 주황 ✓, 지금 칸 앞 주황 선, 오른쪽에 찍은 사진을 테이프로. A/D 넘기기 |
| 필름 보기 | `contact_sheet.jpg` | 검은 필름 띠(구멍 줄) 위 컷, 안 찍은 칸은 빈 검정. 고른 컷 아래 번호·이름·세키네 한 줄 |

`Content/UI/` 그림: `logo_ko_ink.png`·`logo_ko_white.png`(2배 해상도, Slate 787×230), `title_mist.png`, `pause_panel.png`, `key_frame.png`(9칸 늘이기 키 테두리), `save_umbrella.png`. 다시 만들기: `node tools/ui/render_ui_png.js`.

## 5. 아이콘·스팀·홍보 그림

| 그림 | 크기 | 파일(프로젝트 파일 `ui/steam/`) |
|---|---|---|
| 헤더 캡슐 | 920×430 | `header_capsule_ko.png` / `_ja` |
| 작은 캡슐 | 462×174 | `small_capsule_*` |
| 메인 캡슐 | 1232×706 | `main_capsule_*` |
| 세로 캡슐 | 748×896 | `vertical_capsule_*` |
| 라이브러리 캡슐 | 600×900 | `library_capsule_*` (한국어는 두 줄) |
| 라이브러리 헤더 | 920×430 | `library_header_*` |
| 라이브러리 히어로(글자 없음) | 3840×1240 | `library_hero.png` |
| 라이브러리 로고(투명, 흰 글자) | 1280×720 | `library_logo_*` |
| 페이지 바탕 | 1438×810 | `page_background.png` |
| 바로가기 아이콘 / 앱 아이콘 | 256 / 184 jpg | `icon_256.png` / `steam_app_icon_184.jpg` |
| 유튜브·X 프로필(원형으로 잘려도 됨) | 800×800 | `social_profile_800.png` |
| 유튜브 배너(로고는 가운데 1546×423 안) | 2560×1440 | `yt_banner_ko.png` / `_ja` |
| X 배너(왼쪽 아래는 프로필이 가림) | 1500×500 | `x_banner_ko.png` / `_ja` |
| 유튜브 썸네일 틀 | 1280×720 | `docs/ui/mock/yt_thumb.jpg`(틀만 — 점선 = 시오리 자리) |

- 규격은 Steamworks 「Store Graphical Assets」 문서(2026-12 확인) 기준: 캡슐에는 로고·그림만(할인·수상 문구 금지), 히어로는 글자 없음.
- 실행 파일 아이콘: `ue/Asagiri/Build/Windows/Application.ico`(16~256). 맥 `.icns` 는 `docs/ui/icon/icon.icns`.
- 영어 제목이 정해지면 `tools/ui/build_capsules.py` 의 `TITLE` 에 `'en'` 을 넣고 `--lang en` 으로 다시 뽑음.
- 유튜브 썸네일: 걷기 영상 한 장면, 시오리는 오른쪽 1/3·3~6 m 앞·투명 우산(`STORY_v10.md` 4절), 글자는 일본어 한 줄 + 한국어 부제, 왼쪽 위 작은 제목. 진짜 장면이 생겨야 완성.

다시 만들기(저장소 루트, 약 1분):

```
python3 tools/ui/build_icon.py docs/ui/icon
python3 tools/ui/build_capsules.py OUT --lang ko        # --lang ja, --only main_capsule,..., --bg 장면.png
python3 tools/ui/build_mockups.py [게임장면.png]          # docs/ui/mock/*.jpg
node tools/ui/render_ui_png.js                          # Content/UI/*.png
```

## 6. 맥 스레드가 넣는 법(에디터 작업 — 한 번에)

`tools/ui/ue_draft/AsaUI.{h,cpp}` 는 **컴파일 안 해 본 초안** — `ue/Asagiri/Source/Asagiri/` 로 옮겨 빌드하며 고침. 모듈 의존성은 지금 Build.cs(Slate·SlateCore·Engine·InputCore)로 충분할 것.

1. **글꼴 바꾸기**: `AsaDirector.cpp` 맨 위 `AsaFont(Size)` 본문을 `return AsaUI::Serif(Size);` 로(그리고 `#include "AsaUI.h"`). 노트 글은 `AsaUI::Hand`, 키 안내·2036 은 `AsaUI::Sans`.
2. **패키징에 글꼴·UI 그림 넣기**: `Config/DefaultGame.ini` 에
   ```
   [/Script/UnrealEd.ProjectPackagingSettings]
   +DirectoriesToAlwaysStageAsUFS=(Path="Fonts")
   +DirectoriesToAlwaysStageAsUFS=(Path="UI")
   [/Script/EngineSettings.GeneralProjectSettings]
   ProjectDisplayedTitle=NSLOCTEXT("[/Script/EngineSettings]", "Title", "맑음, 때때로 비")
   ```
3. **시작 화면**: `AsaGameMode::StartPlay` 에서 바로 Director 를 띄우지 말고, 지학실 창 카메라로 뷰를 옮긴 뒤 `SAsaTitle` 을 뷰포트에 올림(`AddViewportWidgetContent`, Z 20) + `SetInputMode(FInputModeUIOnly)` + 포커스. `OnPick`: NewGame → 위젯 내리고 Director 띄움, Settings → `SAsaSettings`(닫히면 다시 타이틀 포커스), Quit → `UKismetSystemLibrary::QuitGame`.
4. **일시정지**: Director `Tick` 에서 Esc(게임패드 Start) → `SetGamePaused(true)` + `SAsaPause`(Era·Chapter·Frame 채움). Resume → 내리고 풀기. 「노트 보기」는 지금 `bNotebookOpen` 재사용.
5. **설정 적용**: 시작할 때 `FAsaSettings::Get()`(불러옴) → `ApplyEngine()`. `FAsaSettings::OnChanged()` 에 묶기: Quality→`ApplyQuality`, FOV→`Cam->SetFieldOfView`, HeadBob→`Bob` 세기, MouseSens/InvertY→`AddYaw/PitchInput` 곱, SubSize/SubBack→HUD 자막, bWalkVideo→`Objective/Prompt/Hint` 숨김. F5~F7 키는 남겨도 됨(값을 FAsaSettings 에 같이 저장).
6. **시작 화면 빗방울 유리**: 실내 세트 지학실(`interiors.json`, 창 너머 마을)의 창 유리에 재질 — 이미 있는 `assets/rain_v10/T_GlassDrops_M/N.png` 를 써서 방울 + 흘러내림 UV, 굴절은 화면 UV 를 방울 노멀만큼 밀기. 2026 필름 화면(`film`) 그대로 켜 둠. 포워드 렌더링이라 반투명 굴절 비용 확인. 안 되면 화면 위 Slate 그림으로 방울 PNG(투명)를 얹어도 됨 — 필요하면 클라우드에서 `keyart.rain_glass` 로 투명 방울 판을 뽑아 줌.

## 7. 아직 없는 것(사용자가 말 안 한 것 포함)

| 무엇 | 왜 필요 | 누가 |
|---|---|---|
| 저장·이어하기 | 메뉴 「이어 걷기」 바탕. 장·단계·찍은 컷 | 맥(코드) |
| 게임패드 전부 + 스팀 덱 확인 | 걷기 게임은 패드·덱 손님이 많음. 덱 「확인됨」 조건: 1280×800 에서 글자 최소 9 px(지금 자막 34@1080 → 25@800 이라 됨), 패드만으로 전부 | 맥 |
| 키 바꾸기 | PC 기본 기대 | 맥(나중) |
| 셰이더 준비 화면 | 언리얼 5 는 첫 실행에 끊김(PSO). 「준비 중」 화면 + 빗소리 | 맥 |
| 스플래시 그림 | 지금 엔진 기본 | 클라우드(이 도구로 바로 가능) |
| 창 제목·실행 파일 이름 | 지금 「Asagiri」 | 맥(6-2) |
| 크레딧 문구 | 엔진 상표 문구·글꼴·소리 출처 | 클라우드(문구) + 맥 |
| 사진 모드 | 걷기 영상·스크린샷 홍보에 좋음(HUD 끄고 자유 카메라 조금) | 맥(나중) |
| 번쩍임 줄이기 설정 | 불꽃·전철 불빛 `FlashA` 를 약하게 — 경고문이 아니라 설정 한 줄 | 맥 |
| 중국어 글꼴 | 스팀 계획의 중 자막 | 클라우드 |
| 스팀 스크린샷 5장↑·트레일러 | 진짜 장면 필요 | 맥(촬영) → 클라우드(정리) |
| 진짜 장면 키 아트 | 지금 바탕 마을은 단순한 면을 흐린 것 | 맥에서 지학실 창 밖 한 장 → `--bg` |

## 8. 반대 의견

- **캡슐에 사람이 없음.** 창·비·마을만이라 「분위기 게임」으로는 읽히지만 「이야기 게임」 신호가 약함. 시오리 모델이 생기면 유튜브 썸네일처럼 오른쪽 1/3 뒷모습 + 투명 우산을 넣은 판을 같이 시험해 보길 권함.
- **스팀 썸네일 크기에서 차분한 회색은 묻힐 수 있음.** 작은 캡슐(462×174)은 글자가 읽히지만 색이 약함. 바탕을 진짜 장면으로 바꿀 때 해 쪽을 조금 더 따뜻하게 할 것.
- **고운바탕은 얇음.** 자막 34 px 이하·밝은 바탕에선 약함 → 그림자 필수, 「자막 뒤 띠」 설정을 둠. 덱에서 실제로 읽어 볼 것.
- **글꼴 26 MB** 가 저장소·패키지에 들어감. 줄이려면 고운바탕을 상용 한글 2,350자로 잘라 4 MB 쯤으로 할 수 있으나 드문 글자가 빠질 위험.
- **Slate 코드는 컴파일 전.** 작은 문법 오류는 맥 스레드가 고칠 것으로 봄.
