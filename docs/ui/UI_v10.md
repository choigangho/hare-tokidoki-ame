# 맑음, 때때로 비 — UI·그림 설계 v10 (2026-12-09)

시안 그림: `docs/ui/mock/*.jpg`(1920×1080), 스팀 그림 한 장 모음: `docs/ui/steam_sheet.jpg`, 아이콘: `docs/ui/icon/`.
스팀·홍보 원본 PNG(17 MB, 저장소 밖): 프로젝트 파일 `ui/steam/`. 코드 초안: `tools/ui/ue_draft/AsaUI.{h,cpp}`(맥 빌드를 깨지 않게 Source 밖에 둠 — 넣을 때 `ue/Asagiri/Source/Asagiri/` 로 옮김).
만드는 스크립트: `tools/ui/`(결정적 — 같은 입력이면 같은 그림). 전부 클라우드에서 에디터 없이 만듦.

## 0. 지킬 것

- **2036년 시오리의 부재·이유는 UI·홍보 그림 어디에도 없음.** 장 이름·필름 수·메뉴 글귀도 그 사실을 암시하지 않게(「남은 컷」은 쓰되 「마지막」「없는」 같은 말 안 씀). 경고문 없음.
- 실존 상표·필름 회사 표시 없음. 필름 칸 번호(`▸ 12`)만 씀.
- **플레이어가 찍는 사진은 전부 필름 카메라**(2036 포함 — 1장 방공호 상자의 사진부 카메라, 6장에 새 필름). **휴대폰은 문자 알림만**, 휴대폰 카메라 화면은 없음.
- 화면에 글자를 최소로. 걷는 동안 기본 화면엔 자막 말고 아무것도 없음.

## 1. 한 줄 방향(2차, 사용자 의견 「너무 안정적·AI 같음」 반영)

> **사진부 일지와 등사(謄写) 인쇄물.** 2026 화면은 학교 사진부가 쓰는 종이 — 파랑·빨강 두 색 잉크가 살짝 어긋나 찍힌 인쇄(리소 느낌), 빨간 색연필 동그라미로 고르기, 날짜 도장.
> 게임의 표시는 일기예보 기호 **「晴|雨」(빨간 해 | 파란 우산)** = 제목 「맑음, 때때로 비」 그 자체. 아이콘·로고·저장 표시·장 카드에 같은 기호.
> 2036 화면 = 깨끗한 디지털(밝은 회색·프리텐다드·그레인 없음) — 종이가 사라진 10년 뒤.

- 「게슈탈트」처럼 꾸밈 과잉은 피함: 종이·잉크·동그라미 세 가지만, 움직임도 작게.
- 잉크 번짐·어긋남은 손으로 그린 게 아니라 SVG 필터(`tools/ui/web/riso.js`: 얼룩 + 가장자리 흔들림 + 두 색 곱하기)로. 종이 결은 `tools/ui/textures.py`(이어 붙는 타일).
- 시작 화면 바탕은 그대로 **지학실 창 빗방울 너머 마을**(`keyart.py`), 그 창에 등사 종이 한 장을 테이프로 붙인 모양. 마을은 임시 — 「마을 경치 더 예쁘게 다듬기」 스레드가 장면을 만들면 `--bg` 로 바꿔 끼움.

## 2. 색·글꼴

| 이름 | 값 | 쓰임 |
|---|---|---|
| 종이 Paper | `#F2EDE1` + 결(`Content/UI/paper.png`) | 2026 메뉴·일지·장 카드 바탕 |
| 등사 파랑 Blue | `#2F4E9C` | 2026 종이 위 모든 글자·줄 |
| 등사 빨강 Red | `#E0503C` | 해 기호, 고른 줄 동그라미, 날짜 도장, 슬라이더 눈금 — **딱 이 넷에만** |
| 먹 Ink | `#22282D` | 키 안내(밝은 바탕) |
| 2036 Clean | `#F4F6F7` / 글자 `#1D2226` | 2036 장 카드·문자 알림 |
| 어두운 바탕 글자 Light | `#F3F1EC` | 자막·키 안내(어두운 바탕) |
| 필름 주황 Amber | `#C98B45` | 뷰파인더 구도 맞음 테두리만 |

글꼴(전부 SIL OFL 1.1 — 상업 게임에 넣어 팔아도 됨. 라이선스 원문 `Content/Fonts/OFL_*.txt`):

| 글꼴 | 파일(`ue/Asagiri/Content/Fonts/`) | 쓰임 |
|---|---|---|
| 고운바탕 Gowun Batang | `GowunBatang-Regular.ttf` (8 MB) | 로고·메뉴·자막·장 카드(2026) |
| 시포리 명조 Shippori Mincho | `ShipporiMincho-Regular-JIS.ttf` (7 MB, JIS 1·2수준) | 일본어 가나·한자(합성 글꼴 sub) |
| 프리텐다드 JP | `PretendardJP-Regular.otf`, `-Medium.otf` | 설정 값·키 안내·2036 화면 |
| 나눔손글씨 펜 | `NanumPenScript-Regular.ttf` | 시오리 노트, 설정 옆 연필 메모 |

- 중국어 자막을 하면 간체 글꼴(Noto Serif SC 등, OFL)을 sub 로 하나 더. 크레딧에 글꼴 이름·OFL 표기.

## 3. 메뉴 화면

### 3-1. 시작 화면 — `mock/title.jpg`

- 바탕은 실제 맵: 지학실 창 안쪽 카메라, 유리에 빗방울 재질, 밖은 여우비. 카메라는 아주 천천히(±0.3°).
- 창에 테이프로 붙인 등사 종이(`Content/UI/title_sheet.png`, 820×1020, -1.1° 기울어짐): 晴|雨 기호, 「맑음, / 때때로 비」, 빨간 「晴れ、ときどき雨」, 날짜 도장 「2026. 6. 16 · 雨」, 아래 「県立朝霧高校 写真部」. 메뉴 글자만 Slate.
- 메뉴: 이어 걷기 · 처음부터 · 장 고르기 · 설정 · 만든 사람들 · 끝내기. 저장이 없으면 둘은 흐리게.
- 고른 줄 = 빨간 색연필 동그라미(`red_circle.png`)가 글자를 감쌈. 줄을 옮기면 동그라미가 0.12초에 새로 그려지듯 나타남(크기 0.9→1, 투명 0→1).
- 처음 켤 때: 엔진 스플래시 → 검은 화면 1초 → 빗소리 먼저 → 화면 밝아짐 → 메뉴. 「아무 키나 누르세요」 없음.

### 3-1b. 시작 화면 3차 — 「김 서린 창」(사용자 2026-12-09 방향 A 고름, 3-1 의 등사 종이를 대신함)

움직이는 시안 `tools/ui/web/title_fog.html`(브라우저로 열기, `?less` = 움직임 줄이기, `?rec` = 녹화용 가짜 시계). 영상은 프로젝트 파일 `ui/title_fog_demo.mp4`.

- **층(앞→뒤)**: ① 김(유리 안쪽, 흐리고 밝은 막) ② 빗방울(유리 바깥면) ③ 비 오는 마을. 마을은 마우스 쪽으로 아주 조금 시차(±14 px, 김은 그 0.6 배).
- **빗방울**: 작은 방울 260개는 붙어 있음(속에 바깥이 거꾸로 비치는 렌즈 + 위 밝은 점 + 아래 어두운 테). 큰 방울은 가끔(최대 6) 멈칫멈칫 지그재그로 흘러내리며 길의 작은 방울을 쓸어 먹고 커짐. 김 너머로는 방울만 흐릿한 점으로 비침(흐른 길 줄은 김 너머론 안 보이게 — 긁힌 자국처럼 보여서 뺌).
- **김 다시 서림**: 닦인 곳은 약 4초에 걸쳐 다시 흐려짐(마스크에 매 프레임 흰색 1.2 %).
- **마우스 = 손바닥**: 움직일 때만, 반지름 95 px 부드러운 원으로 아주 옅게(한 번 지나가면 3 % 남짓) — 여러 번 문지르면 마을이 또렷해짐. 멈추면 다시 서림. 커서 대신 작고 흐린 동그라미.
- **글씨 = 손가락으로 쓴 글씨**(김을 지운 자리로 바깥이 보임 = 글자색이 따로 없음). 왼쪽 위 바깥만 조금 어둡게 해서 하늘 앞 글자도 읽힘.
  - 처음 켜면 한 획씩 써짐: 제목 0.3초부터 1.6초 → 일본어 0.9초 → 메뉴 줄마다 0.55초(0.18초 간격). 글씨는 매 프레임 다시 지워서 안 서림.
  - 획 가장자리에 밀려난 물기가 가는 밝은 테(30 %)로 맺힘.
- **터치·선택**:
  - 고르기(마우스 올림·↑↓): 그 줄을 손가락으로 한 번 더 덧씀(1.35 배 굵기, 0.5초). 다른 줄은 반쯤 흐림(50 %).
  - 덧쓴 글자 밑에 물이 모여 한두 줄 26~58 px 주르륵(끝에 반짝 점) → 몇 초 뒤 그 물길도 다시 서림.
  - 누르기(클릭·Enter): 손끝 자국 하나(0.35초에 반지름 4→20 px, 가운데 85 %).
  - 정한 뒤(제안, 시안엔 없음): 손바닥으로 창 전체를 한 번 쓱 닦고(0.6초) 그대로 바깥 장면으로 넘어감.
- **움직임 줄이기**: 시차·흐르는 방울·물줄기 끔, 글씨는 처음부터 다 써진 채.

#### 글꼴 — 「유리 손글씨」(직접 그림)

- 「고급스럽지만 손으로 쓴 느낌」 → 남의 손글씨 글꼴을 받는 대신 **직접 만듦**: `tools/ui/finger_font.py` 가 고운바탕(한국어)·시포리 명조(일본어)의 글자를 뼈대(한 줄)로 깎고 → 갈래 정리·이어진 획 합치기 → 매끈하게 → 손떨림 조금 → 획 순서(위→아래, 왼→오른) → `tools/ui/web/finger_strokes.json`(글자별 획 점 목록, em 단위).
- 그리는 쪽에서 손가락 굵기(글자 크기의 7.8 %)와 압력(획 앞 굵고 끝 가늘게, 세 토막)을 줌. 명조 뼈대라 비율·삐침이 반듯해서 「고급」, 굵기가 고른 둥근 끝이라 「손가락」.
- 원본이 OFL 이라 이름을 바꿔 「유리 손글씨」로 부르고 크레딧에 「고운바탕·시포리 명조(OFL) 바탕」 표기.
- 새 글자(자막 등)는 `TEXTS` 에 넣고 다시 돌림. 메뉴·제목만 이 글씨, 설정 화면 같은 긴 글은 지금 글꼴(2절).

#### 언리얼로 옮기는 법(맥 스레드 몫, 에디터 한 번에)

1. **김 마스크** = 렌더 타깃 `RT_FogMask`(1920×1080, R8). 매 프레임 `UCanvas` 로: 흰색 1.2 % 사각형(다시 서림) → 마우스 자취 원(부드러운 텍스처, 감산 블렌드) → 글씨 획(선분 목록, 감산) → 물줄기. 글씨는 다 써진 뒤엔 `RT_Text` 한 장에 구워 두고 그것만 뺌(브라우저에서도 이렇게 해서 0.3 → 19 fps).
2. **유리 재질** `M_TitleGlass`(UI 재질 또는 카메라 앞 평면): 바깥 장면 = 씬 캡처(지학실 창 카메라) 또는 미리 구운 그림. 김 = 같은 그림 흐림(밉맵 4단) + 밝게 1.14 + 흰 40 %. `lerp(바깥, 김, RT_FogMask)`. 빗방울은 이미 있는 `T_GlassDrops`(PR 3) 노멀로 굴절 + 흐르는 방울은 파티클 아닌 같은 캔버스에 점으로.
3. **글씨 데이터** = `finger_strokes.json` 을 `Content/UI/finger_strokes.json` 으로 복사, `FJsonSerializer` 로 읽어 선분으로 그림(획마다 세 토막 굵기).
4. 소리: 처음 써질 때 유리 문지르는 「끽」 아주 작게(획마다 아님, 줄마다 한 번), 고를 때 덧쓰는 소리, 누를 때 톡. 후보는 SOUND_v10.md 에 따로.
5. 패드: ↑↓ 고르기 그대로, 오른쪽 스틱 = 손바닥(마우스 대신). 스팀 덱 터치 화면이면 손가락이 곧 손바닥 — 진짜 김 닦는 느낌.

### 3-2. 일시정지(Esc) — `mock/pause.jpg`

- 게임 멈춤 + 뒤 흐림(포스트 프로세스) + 왼쪽에 **写真部 日誌 한 장**(`pause_page.png`, 780×1080): 줄 노트, 오른쪽 위 날씨 칸 「晴 曇 雨」 중 그날 날씨에 빨간 동그라미(그림은 雨 고정 — 장마다 바꾸려면 동그라미만 Slate 로).
- 글자: 장 이름(고운바탕 44) / `2026 · 7월 · 3장` / 빨간 도장 `▸ 12 / 36`. **도장은 플레이어 카메라에 필름이 들어간 뒤(6장)만** 보임 — 2026 장에선 숨김(시안의 도장은 보여 주기용).
- 2036 장도 같은 일지 종이를 씀(세키네가 꺼내 보는 옛 일지라는 느낌). 날짜 줄만 `2036.03.09`.
- 메뉴: 계속 걷기 · 노트 보기 · 사진 보기 · 설정 · 이 장 처음부터 · 시작 화면으로.

### 3-3. 설정 — `mock/settings.jpg`

- 학교 인쇄물 양식 한 장: 위에 색인 탭 5개, 줄마다 점선 이음, 고른 값에 빨간 동그라미, 슬라이더는 파란 줄 위 빨간 눈금 하나. 오른쪽에 고른 줄 설명을 **연필 손글씨 메모**로(나눔손글씨 펜).
- 조작: 탭 Q/E(LB/RB), 줄 ↑↓, 값 ←→, R 기본값, Esc 저장하고 닫기.

| 탭 | 항목(값) | 저장 | 누가 적용 |
|---|---|---|---|
| 화면 | 화질(가벼움/보통/높음 = F5/F6/F7), 해상도, 화면 모드, 프레임 제한, 수직 동기화, 밝기, 시야각, 걸을 때 화면 흔들림, **움직임 줄이기**(걸음 흔들림·셔터 반동·메뉴 움직임 끔), **번쩍임 줄이기**(불꽃·전철 불빛 약하게 — 경고문 대신) | 엔진 `GameUserSettings` + `[Asagiri.Settings]` | `FAsaSettings::ApplyEngine()`, `AsaDirector::ApplyQuality`, `AsaCharacter` |
| 소리 | 전체, 음악, 빗소리·동네 소리 | 〃 | 사운드 클래스 |
| 조작 | 마우스 감도, **패드 감도**, 위아래 뒤집기, **파인더 들기**(누를 때마다/누르고 있는 동안), **패드 진동**(셔터·감기에 짧게), **패드 버튼 모양**(A·B·X·Y / ✕·○·□·△) (나중: 키 바꾸기) | 〃 | `AsaCharacter`·`UAsaCameraRig` |
| 자막·언어 | 언어(한/日/En), 자막 크기(28/34/42), 자막 뒤 띠 | 〃 | HUD |
| 걷기 영상 | 걷기 영상 모드(목표·키 안내·저장 표시 숨김), 자막 켬/끔 | 〃 | HUD |

### 3-3b. 비치는 종이·실물 다듬기(2026-12-09 사용자 「배경이 좀 더 보이게, 더 고퀄」)

- 종이(갱지)는 알파 0.86(± 섬유 결 0.03) — 뒤 장면(창 밖 마을·걷던 길)이 살짝 비침. `textures.py` 의 `PAPER_A` 로 조절, `paper_a.png` → Content/UI 의 종이 그림 전부.
- 뒤 어둡게: 일시정지 0.35→0.18, 설정 0.4→0.2, 확인 쪽지 0.45→0.28. 흐림(시안 backdrop)도 14→6 px.
- 시작 화면 종이: 가운데 접힌 자국 + 오른쪽 아래 모서리 들림 + 테이프 끝 찢김(riso.css `.folded`·`.curl`·`.tape`).
- 아이콘 3차(`web/icon4.html`): 파랑 판 바탕 + 빨간 해 + 종이색 비닐우산(해 위는 분홍으로 비침). 선 그림 → 면, 32 px 에서도 읽힘.

### 3-4. 출시용 화면 — `AsaScreens.{h,cpp}`, 시안 `mock/confirm.jpg`·`chapters.jpg`·`loading.jpg`·`credits.jpg`

- **키 안내는 장치 따라 바뀜**(`FAsaInput`): 마지막으로 만진 게 패드면 패드 그림(`Content/UI/glyphs/*.png`, 흰색 64 px 28개, 상표 로고 없이 글자·도형만), 키보드·마우스면 글자 키캡. 모든 화면의 `AsaKeyHint(EAsaAction, 설명, 색)` 하나로. 패드 모양은 설정에서 A·B·X·Y(덱 포함) / ✕·○·□·△.
- **확인 쪽지**(`SAsaConfirm`): 되돌릴 수 없는 것만 물음(이 장 처음부터, 처음부터 = 이어 걷기 지움). 공책에서 찢은 쪽지 한 장 + 테이프가 1.4° 기울어 0.22초에 살짝 내려앉음. **기본 선택 = 아니오**, Esc = 아니오.
- **장 고르기 = 사진부 앨범**(`SAsaChapters`): 검은 대지(黒台紙) 앨범 펼친 두 쪽. 왼쪽 「写真部 · 2026」(2~5장), 오른쪽 2036 라벨 스티커(1장·6장·끝). 2026 필름은 현상 안 됐으니 **사진은 없고 모서리(コーナー)만 붙은 빈 자리** — 다 걸은 장은 그 자리에 흰 연필로 장 번호, 아래 제목·날짜. 안 걸은 장은 빈 모서리만(제목도 안 보임). 왼쪽 아래 흰 연필 「현상하면 붙일 것」. 2036 장은 흰 라벨에 먹 글씨(깨끗한 디지털).
- **준비 중**(`SAsaLoading`): 처음 켤 때만 가운데 「처음 한 번만, 그림을 준비하고 있어요.」 + 필름 구멍(퍼포레이션) 진행 줄. 평소엔 오른쪽 아래 우산만 천천히 흔들림. 빗소리만.
- **만든 사람들**(`SAsaCredits`): `Content/UI/credits_<언어>.txt` 를 그대로 읽음(`# ` = 빨강 갈래 제목, `@logo` = 로고, 빈 줄 = 간격). 갱지 위 파랑 잉크로 1초 52 px 올라감, 아무 키 누르고 있으면 5배. 엔진 상표 문구·글꼴 OFL·소리 출처·AI 사용 공개(CREDITS_v10.md 4절 줄임) 포함. 「(이름)」 칸은 채워야 함.
- **메뉴 움직임**: 고른 줄이 바뀔 때 빨간 연필 동그라미가 0.14초에 커지며 진해지고, 그릴 때마다 기울기가 -4°~3° 로 조금씩 다름(같은 동그라미 반복 안 됨). 움직임 줄이기면 바로.
- **스팀 덱(1280×800, 16:10)**: Slate 는 높이 1080 기준으로 줄이므로 가로가 1728 로 좁아짐. 왼쪽·오른쪽에 붙인 것은 그대로, 앨범은 1920 폭 가운데(양쪽 96 px 잘림, 카드는 안 잘림). 확인 `node tools/ui/deck_check.js <폴더> title.html …` → `mock/deck_1280x800.jpg`. 가장 작은 글씨(키 안내 17 px)가 덱에서 12.6 px — 덱 기준 9 px 이상.
- **저장**: 장 시작·사진 한 장 찍을 때마다 자동. 오른쪽 아래 작은 晴|雨 기호 + 「저장 중」 1.5초(`save_umbrella.png`).

## 4. 게임 안 화면

| 화면 | 시안 | 규칙 |
|---|---|---|
| 걷는 중 | `hud_2026.jpg` | 기본은 글자 없음. 목표는 장 시작 6초·막혔을 때만. 상호작용 `[E] 문 열기` |
| 자막 | `hud_2026.jpg` | 아래 가운데, 화자 이름(고딕 18) + 대사(고운바탕 34, 그림자). 두 줄·한 줄 24자 안팎 |
| 장 카드 2026 | `chapter_2026.jpg` | 종이 한 면: 晴|雨 기호 / 「第 三 章」 / 장 이름(파랑 64) / 빨간 날짜 도장 `2026. 7. 3 (金) 晴 | 雨` |
| 장 카드 2036 | `chapter_2036.jpg` | 밝은 회색, 고딕, 그레인 없음, `2036.03.09 SUN · 흐림` |
| 뷰파인더(F) | `viewfinder.jpg`, `viewfinder_focus.jpg` | **수동 SLR 파인더**(2026·2036 같은 카메라). 글자·숫자 없음. 3:2 창(화면 높이 86 %) + 가운데 분할 원·마이크로프리즘 고리 + 매트 결·프레넬 동심원(후처리 `finder_pp.hlsl`). 겹침 = 노트 연필 구도(맞을수록 옅어짐). 자세한 건 4-1절 |
| 문자 알림 2036 | `phone_2036.jpg` | 오른쪽 위 둥근 상자 하나(보낸 사람·시간·한 줄), 5초 뒤 사라짐. 휴대폰 화면·카메라 없음 |
| 노트(Tab) | `notebook.jpg` | 줄 노트 펼침, 손글씨. 찍은 칸 번호에 빨간 동그라미, 지금 칸 앞 빨간 줄. 사진은 현상 안 하므로 **2026 시오리 사진만** 테이프로 |
| 사진 보기 | `contact_sheet.jpg` | 필름 띠 위 컷, 안 찍은 칸은 빈 검정. 게임 안에선 현상 안 함 → 2036 컷은 「찍음」 칸 번호만 |

### 4-1. 필름 카메라 — 진짜 카메라처럼(2차, `docs/ui/camera/storyboard.jpg`·`model.jpg`)

- **모델**: 1970년대풍 수동 35 mm 일안 반사식(SLR), 노출계 없음. 검은 칠이 모서리·레버 지나는 자리만 닳아 놋쇠가 비침, 인조 가죽, 뒷뚜껑 메모 꽂이에 찢은 필름 상자 귀퉁이. 상표 없음(숫자만 새김). `tools/ui/camera/make_camera.py` → `assets/camera_v10/SM_Cam_*.glb`(부품 8개, 3.6천 삼각형, 1.1 MB) + `camera_parts.json`(부품 자리·축).
- **동작**(`tools/ui/ue_draft/AsaCameraRig.{h,cpp}`, 애니 에셋 없이 곡선):
  1. 가슴 앞에 듦(윗판·카운터 창이 보이게 30° 숙임, 숨 쉬듯 0.25 cm).
  2. F → 0.42초 호를 그리며 눈으로. 접안부가 닿는 마지막 18 %에 화면이 잠깐 어두워졌다 파인더로.
  3. 왼손이 초점 링을 돌려 분할 원이 맞음(0.35초). 보는 거리가 35 % 넘게 바뀌면 다시 어긋났다 맞춤.
  4. 클릭 → 검지가 단추 1.2 mm → 미러가 올라가 파인더 70 ms 검정 → 몸이 0.35° 튐(미러 반동).
  5. 0.35초 뒤 엄지가 감기 레버를 135° 밀었다 놓음(0.46초), 카운터 한 칸(9°). 36번째 뒤엔 레버가 50°에서 걸림.
  6. 필름 없음·구도 틀림 → 단추가 0.4 mm 만 들어가고 잠김(글자 없음).
  7. 6장 필름 넣기(6.5초): 되감기 손잡이 뽑기 → 뒷뚜껑 탁 → 필름 통 → 혀 → 닫기 → 빈 셔터 둘(카운터 S → · → 1). 처음 한 번 「컷 숫자 크게」는 이 장면의 카운터 클로즈업으로 대신함.
- **남은 컷**은 파인더 안에 없음(기계식 카메라라 없음). 카메라 윗판 카운터 창(모델)과 일시정지 일지 도장으로만.
- **소리 이름**(SOUND_v10.md 에서 고를 것): raise, lower, focus, shutter_film, mirror_return, shutter_dry, film_advance, lever_return, lever_stuck, rewind_pull, door_open, cartridge_in, film_leader, door_close.
- **손**: 카메라 쥔 두 손은 이 리그가 따로 가짐(동작 스레드 AsaHands 와 안 겹침). 리그를 보이는 동안 감독은 AsaHands 자세를 none 으로, 매 프레임 `AsaActs::OnCameraRaise(GetWorld(), Rig->RaiseA)`(걸음 110·흔들림 반·우산 어깨). 사진 캡처엔 안 찍히게 `Capture->HideComponent`.
- **근평면**: 눈앞 1~9 cm 에 메시가 오므로 `r.SetNearClipPlane 2`(DefaultEngine.ini `[/Script/Engine.Engine] NearClipPlane=2.0`) 권함. 리그는 파인더가 다 덮이면(FinderA > 0.98) 메시를 숨김.

`Content/UI/` 그림(다시 만들기: `node tools/ui/render_ui_png.js`): `logo_ko_ink.png`·`logo_ko_white.png`(Slate 787×230), `title_sheet.png`(820×1020), `pause_page.png`(780×1080), `paper.png`(타일), `red_circle.png`(256×96, 9칸 아님 — 글자 폭에 맞춰 늘임), `key_frame.png`, `save_umbrella.png`, `viewfinder_mask.png`(textures.py), `shots/overlay_<칸>.png`(구도 스케치, 맥에서 정답 장면 찍은 뒤). (1차의 `title_mist.png`·`pause_panel.png` 는 지움.)

- **카메라 3차(고퀄)**: 노멀·거칠기 맵(가죽 알갱이·칠 벗겨진 턱·긁힘·은색 헤어라인), 렌즈 앞 이름 고리 글자(「1:1.8 f=50mm Ø52 No.418067」, 지어낸 렌즈 이름)와 렌즈 속(안쪽 알 테·육각 조리개)이 반투명 코팅 너머로 보임, 나사 9개, 이름판 자리에 검은 천 테이프(상표를 가린 학교 비품), 뒷뚜껑에 라벨 「写真部 備品 No.2」. `docs/ui/camera/model.jpg`.

### 4-2. 퀵셀(Fab)로 실물감 올리기 — 받을 목록(사용자 2026-12-09 「퀵셀을 적극적으로」)

맥 에디터 스레드가 Fab 받는 법(AGENTS 3절, GLTF·Low)으로 한 번에 받고 `fab_import.py` → 아래 스크립트.

| 어디 | 검색어(`quixel …`) | 몇 개 | 넣는 법 |
|---|---|---|---|
| 카메라 가죽 | leather, leatherette, black leather | 1~2 | `tools/ue/live/camera_dress.py`(칸 CAM_leatherette, 결 ×18) |
| 카메라 쇠 | brushed metal, stainless steel, polished metal/chrome | 2~3 | 〃 CAM_chrome·CAM_chrome_satin(금속도 0.55~0.6) |
| 카메라 고무·칠 | black rubber, black plastic, black painted metal | 2 | 〃 CAM_rubber·CAM_paint |
| 시작 화면 지학실 실험대 위 | old wooden table/desk, books, paper stack, notebook, pencil | 4~6 | `title_stage.py` 둘레에 놓기(방 자리 = props_v10 rooms.jigaku) |
| 1장 방공호 상자 | cardboard box, old wooden crate, tin can | 2~3 | 소품 PR 6 의 상자 대신(소품 스레드와 맞춤) |

- **통째 카메라 스캔은 안 씀**: 한 덩어리라 레버·카운터·뒷문이 안 움직이고, 실물 스캔은 상표가 찍혀 있을 수 있음(0절). 모양은 우리 모델, 표면만 스캔.
- 닳은 검은 칠(CAM_paint_worn·paint_top)은 모서리 닳음이 모델에 맞춰 구워져 있어 스캔으로 안 바꿈.
- **손**: 퀵셀엔 손이 없음. 동작 스레드가 쓰는 마네킹(Quinn) 팔을 1인칭으로 잘라 쓰는 게 몸과 맞음(받을 것 없음) → `UAsaCameraRig` 임시 상자 손 대신 Quinn 팔 + 손가락 포즈 몽타주(들기·셔터 검지·레버 엄지).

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
python3 tools/ui/build_icon.py docs/ui/icon            # 晴|雨 기호 아이콘(web/icon2.html)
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

7. **필름 카메라·장 전환·저장·시작 화면 무대**(`tools/ui/ue_draft/AsaFilm.{h,cpp}`, 장면표 0-1절 D0·D2·D5·D6). Source 로 옮기고 Director 에 붙이는 곳:
   - Director 에 `FAsaFilmCamera Film; FAsaChapterFlow Flow; FAsaShotSpec Shot; TSharedPtr<SAsaViewfinder> Vf;`. `Film.PlaySound`·`Flow.PlaySound` 를 소리 표(shutter_film·film_advance·shutter_dry·raise·lower — SOUND_v10.md, 고르기 전엔 비워 둬도 됨)에 묶음.
   - HUD 맨 위 층에 `SNew(SAsaViewfinder).Camera(&Film)`. 지금 HUD 의 `bViewfinder`·`FlashA` 셔터 그림은 지움.
   - `photo` 단계(AsaDirector.cpp 「T == photo」 블록)를 바꿈: 단계 시작 때 `Shot = FAsaShotSpec::FromJson(Step); Film.Spec = &Shot;` → 매 프레임 `Film.Match = Film.Evaluate(Pl->EyeLoc(), P->GetControlRotation(), &Shot)` → F 로 `Film.Raise(!Film.bRaised)`(Match.bIn 이 아니어도 들 수는 있음), 클릭/RT 로 `if (Film.Shutter()) { 노트 칸 처리; return true; }`. `TakePhoto`·`Photos.Add`·「노트의 구도와 다르다」 글자는 뺌(미리보기 없음). 단계 끝나면 `Film.Spec = nullptr`. 매 프레임 `Film.Tick(Dt)`.
   - 높이(D2 그녀 눈높이): story.json photo 단계에 `eye_z`(cm) 를 넣으면 봄. 값 = 맥에서 얕게 숙인 자세로 정답 구도를 잡고 `GetStatus` 로 읽은 눈 높이. 얕은 웅크림은 동작 PR #9 몫.
   - 카메라 얻기·필름 넣기: c1_09 끝에 `Film.GetCamera()`, 6장 시작(c6_01 뒤)에 `Film.LoadFilm(36)`. 2026 장에선 파인더를 못 듦(bHasCamera 를 장 era 로 막음 — 2026 은 시오리가 찍음, 셔터 소리만 fx).
   - 장 전환: `StartChapter(Chap + 1)` 를 부르는 곳(「다음 장」·단계 끝)을 `Flow.Begin(FAsaChapterFlow::CutAfter(Chapters[Chap]->AsObject()), [this]{ StartChapter(Chap + 1); })` 로. 매 프레임 `FadeA = FMath::Max(FadeA, Flow.Tick(Dt))`, `Flow.IsBusy()` 동안 `bFrozen`. 끝 장 암실(c7_04)에서 감기 소리는 fx 단계 `"kind": "film_advance"` 로 한 번.
   - 저장: 장 시작·셔터 성공 때 `UAsaSave` 채워 `SavePlay`(Chap·StepI·NoteDone·`Film.Write`). 이어 걷기 = `LoadPlay` → `JumpChapter` + `Film.Read`. 처음부터 = `ClearPlay`. 크레딧 시작 때 `UAsaSave::MarkEnding()`(메타 칸은 처음부터 해도 안 지워짐).
8. **시작 화면 무대**: 에디터에서 `python3 tools/ue/uemcp.py py tools/ue/live/title_stage.py`(지학실 방 기준 카메라·투명 우산·무대 액터, 태그 title_cam·title_umbrella). 게임 시작 때 GameMode 가 `AAsaTitleStage::Enter(PC)` → `SAsaTitle` 띄움 → 고르면 `Leave(PC)` 후 Director. 우산은 엔딩 봤을 때만 보임(말·글 없음).
9. **카메라 모델·파인더 재질**: `python3 tools/ue/uemcp.py py tools/ue/live/camera_import.py`(/Game/Camera) → (퀵셀 받았으면) `camera_dress.py`(4-2절) → `tools/ue/live/finder_material.py`(/Game/UI/M_PP_Finder). 캐릭터 Cam 에 `UAsaCameraRig` 붙임 → 감독: `Film.bRigDriven = true`, 매 프레임 `Film.RaiseA = Rig->FinderA; Film.BlackA = Rig->BlackA; Film.bRaised = Rig->IsAtEye();`, F → `Rig->Raise(!Rig->IsAtEye())`, 클릭 → `const bool b = Film.Shutter(); Rig->Shutter(b, Film.Left == 0); if (b) Rig->SetCounter(Film.Taken.Num() + 1);`, 6장 → `Rig->PlayLoadFilm()` + `OnLoaded = [&]{ Film.LoadFilm(36); }`. 후처리 MID 에 Split(=Rig->SplitPx)·FinderA. 화면 가운데로 선을 쏴 `Rig->SetFocusDistance(cm)`. 캐릭터 카메라 회전에 `Rig->ViewKick` 더함. 파인더 들었을 때 장면 DOF(초점 거리 = 그 선, F 1.8)를 켜면 SLR 처럼 앞뒤가 흐려짐(선택).
10. **구도 스케치 뽑기**: 장소마다 정답 자세로 `DebugShot("shot_<칸>")` → `python3 tools/ui/sketch_overlay.py Saved/Shots/shot_24.png ue/Asagiri/Content/UI/shots/overlay_24.png --seed 24` → story.json photo 단계에 `"overlay": "shots/overlay_24.png"`, `"n": 24`. (make_story.py 의 `photo()` 에 키 추가는 맥 스레드)

11. **출시용 화면**(`AsaScreens.{h,cpp}` 도 Source 로): GameMode `StartPlay` 에서 `FAsaInput::Init()`. 시작 화면 「장 고르기」 → `SAsaChapters`(Cards = 장 7개, `bOpen` = 메타 저장 ChaptersSeen, `b2036` = era), 「처음부터」(이어 걷기 있을 때)·일시정지 「이 장 처음부터」 → `SAsaConfirm`(예 → 진행). 셰이더 준비(`FShaderPipelineCache` 남은 수 / 처음 수 → Progress)·맵 불러오기 때 `SAsaLoading`(첫 실행 = 메타 저장에 표시 없음). 「만든 사람들」·엔딩 끝 → `SAsaCredits`(엔딩 땐 OnDone 에 MarkEnding 뒤 시작 화면). 진동: `bRumble` 이면 셔터 `PlayDynamicForceFeedback(0.25, 0.06)`, 감기 레버 끝에 0.15/0.05. 패드 감도 `PadSens` 는 `AddYawInput` 패드 축에만 곱함. `bFinderHold` 면 F/LT 를 뗄 때 `Rig->Raise(false)`. `bLessMotion` 이면 `Rig->ViewKick` 0·HeadBob 0. `bLessFlash` 면 불꽃·전철 불빛 세기 ×0.35.

## 7. 아직 없는 것(사용자가 말 안 한 것 포함)

| 무엇 | 왜 필요 | 누가 |
|---|---|---|
| 저장·이어하기 | 메뉴 「이어 걷기」 바탕. 장·단계·찍은 컷 | 맥(코드) |
| 게임패드 전부 + 스팀 덱 확인 | 키 안내 그림·패드 설정·덱 화면 시안은 됨(3-4). 남은 것: 실제 패드로 메뉴 전부 돌기, 덱 실기 확인 | 맥 |
| 키 바꾸기 | PC 기본 기대 | 맥(나중) |
| 셰이더 준비 화면 | 화면은 됨(`SAsaLoading`). 남은 것: PSO 캐시 모으기·묶기 | 맥 |
| 스플래시 그림 | 지금 엔진 기본 | 클라우드(이 도구로 바로 가능) |
| 창 제목·실행 파일 이름 | 지금 「Asagiri」 | 맥(6-2) |
| 크레딧 | 문구·화면 됨(`credits_ko.txt`). 남은 것: 만든 사람 이름, 일·영 판 | 사용자 + 클라우드 |
| 사진 모드 | 걷기 영상·스크린샷 홍보에 좋음(HUD 끄고 자유 카메라 조금) | 맥(나중) |
| 번쩍임 줄이기 | 설정 줄은 됨. 남은 것: 불빛 세기 연결 | 맥 |
| 중국어 글꼴 | 스팀 계획의 중 자막 | 클라우드 |
| 스팀 스크린샷 5장↑·트레일러 | 진짜 장면 필요 | 맥(촬영) → 클라우드(정리) |
| 진짜 장면 키 아트 | 지금 바탕 마을은 단순한 면을 흐린 것 | 맥에서 지학실 창 밖 한 장 → `--bg` |

## 8. 반대 의견

- **앨범에 사진이 없음.** 앞뒤를 맞추려고 빈 모서리만 둠 — 쓸쓸하고 좋지만, 장 고르기 화면으로서는 무엇을 고르는지 덜 보임(장 번호·제목만). 노트의 연필 스케치를 작게 끼워 넣는 안도 있음.
- **패드 그림은 상표 로고 없이 글자·도형**이라 공식 그림보다 덜 익숙할 수 있음. 스팀 입력(Steam Input) 그림을 쓰면 더 정확하지만 스팀 SDK 연결이 필요해 나중으로.

- **파인더 겹침은 「옛 사진」이 아니라 「노트의 연필 구도 스케치」.** 2026 필름은 끝 장 암실에서 처음 현상되므로 6장에 겹칠 옛 사진이 없음(겹치면 끝 장 현상의 놀람이 깨짐). 그래서 그녀가 노트 칸마다 그린 연필 구도를 겹치게 함. 노트(Tab) 화면에도 같은 스케치가 칸마다 그려져 있어야 앞뒤가 맞음.
- **틀린 구도에선 셔터가 안 눌림**(잠긴 소리). 필름을 헛되이 못 쓰게 한 것인데, 아무 데서나 찍고 싶어 하는 사람에겐 답답할 수 있음. 자유롭게 찍게 하면 끝 장 「반도 안 찼다」가 흔들림.
- **등사 잉크는 작은 글씨에서 흐려짐.** 그래서 글자에는 약한 필터만 걸고 큰 제목·기호에만 번짐을 줌. 덱(1280×800)에서 설정 표 글씨는 실제로 읽어 볼 것.
- **캡슐 바탕 마을은 여전히 임시**(단순 면 흐림). 예쁜 마을 장면이 나오면 `--bg` 로 다시 뽑아야 진짜 얼굴이 됨. 캡슐에 사람이 없는 점도 그대로.
- **2026과 2036이 메뉴에선 같은 종이**를 씀. 2036 장에서도 일시정지가 종이인 게 어색하면 2036 전용 깨끗한 판을 하나 더 만들 수 있음.
- **글꼴 26 MB**, **Slate 코드는 컴파일 전**(맥 스레드가 옮겨 빌드하며 고침).
