# 맑음, 때때로 비 — 크레딧·라이선스·AI 공개 (출시 준비)

상태: 초안(2026-12-09). 출시 전에 실제로 게임에 들어간 것만 남기고 다시 확인.
짝 문서: 스팀 출시·바이럴 계획(Claude 문서) 「출시까지 할 일」의 「권리·서류」.
**에셋 목록의 원본은 `ASSET_LICENSES_v10.md`**(출처·라이선스 한 표). 이 문서는 크레딧 화면 문구와 AI 공개 문구를 맡고, 둘이 어긋나면 그 표를 따름.

## 1. 한눈에

| 무엇 | 결론 | 할 일 |
|---|---|---|
| Fab(퀵셀 메가스캔) 재질·3D | 게임에 넣어 팔아도 됨. 표기 의무 없음. 에셋만 따로 나눠 주는 건 금지 | 크레딧에 고마움으로 한 줄(선택) |
| 메가플랜트 큰 나무 | 같은 Fab/Epic 표준 라이선스로 보임. 그림 카드로 구워 써도 됨 | 출시 전 Fab 목록 페이지에서 라이선스 칸 한 번 더 확인 |
| Godot 엔진 | MIT 라이선스. 게임 어딘가(크레딧·설정 화면 등)에 저작권·라이선스 문구를 넣어야 함(2-1) | 크레딧 화면에 넣기. 로열티 없음 |
| GodotSteam | MIT 라이선스(업적·클라우드 저장용) | 같은 크레딧 화면에 문구 한 줄 |
| 글꼴 | UI 가지에서 Pretendard JP·Gowun Batang·Nanum Pen Script·Shippori Mincho 사용(전부 SIL OFL 1.1, 게임에 넣어 팔아도 됨) | OFL 전문(`OFL_*.txt`)을 글꼴 파일과 같이 배포, 크레딧 화면에 이름 적기 |
| 소리 | 빗소리·셔터·웅웅 소리·Kenney 는 CC0. **발소리 일부는 CC BY 3.0(OpenGameArt congusbongus 묶음 + swuing·ceberation·EminYILDIRIM·Eelke)이라 표기 의무가 있음** | 2-2 문구를 크레딧 화면에 넣기. 표는 ASSET_LICENSES 3절. CC BY-NC 금지(프로젝트 규칙) |
| Poly Haven | CC0(낱돌 2종) | 표기 의무 없음, 고마움으로 한 줄(선택) |
| AI 사용 공개 | 스팀 설문에 "게임 안에 들어가는 내용을 AI로 만들었나"를 적어야 함. 이야기 초안과 AI가 짠 코드로 만든 3D·텍스처·소리가 해당 | 4절 문구로 공개 |
| 게임 이름 | 웹 검색으로는 스팀에 「晴れ時々雨」·「Sunny, Sometimes Rain」 같은 이름이 안 보임(비슷한 「Rainy」 2020, 「Rainy Day」는 있음) | 스팀 페이지 만들 때 스팀 검색으로 한 번 더 |

## 2. 크레딧 화면에 넣을 것

### 2-1. Godot 엔진·GodotSteam(필수)

> This game uses Godot Engine, available under the following license:
> Copyright (c) 2014-present Godot Engine contributors. Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.
> (MIT 라이선스 전문)

- Godot 안의 서드파티(FreeType, ENet, mbedTLS 등) 문구도 같이 넣음. Godot 의 `Engine.get_license_text()`·`Engine.get_copyright_info()` 로 게임 안에서 뽑아 보여 주면 빠짐이 없음.
- GodotSteam: 저작권 줄 + MIT 전문 한 번 더.
- 엔진은 2026-12-09 언리얼에서 Godot 으로 바꿈. 언리얼 문구는 더 이상 필요 없음.
- 공식 안내: https://godotengine.org/license/

### 2-2. 고마움 표기(의무 아님)

- 3D 스캔 재질·식물·소품: Quixel Megascans (Fab)
- 효과음: Kenney (CC0), Freesound 녹음자들(CC0: Q.K., KaleidacousticsAudio, YouMightLikeThis, deadrobotmusic, mrmccormack, jgrzinich, unfa, gchase), Ali_6868 (CC0)
- 표면 재질 일부: Poly Haven (CC0)
- 글꼴: Pretendard JP, Gowun Batang, Nanum Pen Script, Shippori Mincho (SIL OFL 1.1, 각 저작권 문구는 OFL_*.txt)

### 2-3. 표기 의무가 있는 것(필수, 표기 안 하면 라이선스 위반)

> Footstep sounds: "Footsteps on different surfaces" by congusbongus (OpenGameArt, CC BY 3.0), including recordings by swuing, ceberation, EminYILDIRIM and Eelke (Freesound, CC BY 3.0). https://creativecommons.org/licenses/by/3.0/

> Shiori's school uniform: This work is based on "Jk School Uniform" (https://sketchfab.com/3d-models/jk-school-uniform-3eb53d4915ed49da94a4edd983e73d48) by Style3D CG (https://sketchfab.com/Style3DMeta) licensed under CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/). Changes: the bow is fitted to the character's blouse, and the plaid pattern is reused on the character's own skirt.

- 글꼴 4종: 각 OFL 저작권 줄 + 라이선스 전문(파일 그대로).

## 3. 게임에 들어간 외부 에셋 목록(옛 언리얼 시절 기준 — 현재 표는 `ASSET_LICENSES_v10.md`)

이름은 Fab 폴더 이름. 표기 의무는 없지만, 나중에 라이선스 문의가 오면 바로 답하려고 적어 둠.

- 표면 재질(`tools/ue/ue_dress.py` 의 `DRESS`): Asphalt_Road, Concrete_Block_Wall, Concrete_Floor, Concrete_Wall, Corrugated_Metal_Sheet, Cracked_Asphalt, Cracked_Wall_Plaster, Dried_Asphalt, Flaked_Wood_Planks, Forest_Moss, Grass, Gravel, Ground_Gravel, Moist_Fallen_Leaves, Mossy_Stone_Walkway, Mossy_Stone_Wall, Mossy_Stone_Wall_2, Painted_Planks, Painted_Wooden_Planks, Plastered_Concrete_Wall, Red_Roof_Tiles, Roof_Tiles, Rusty_Corrugated_Metal, Rusty_Metal, Slate_Roof, Slate_Roof_2, Stone_Surface, Stone_Wall, Stucco, Stucco_Wall, Tokyo_Wall_Tiles, Wood_Planks, Wooden_Planks
- 3D 흩뿌리기(`tools/ue/fab_kits.json`): Beech_Fern, Bigleaf_Hydrangea, Bilberry, Boxwood, Broken_Stump, Concrete_Plant_Pot, Curbside_Weeds, Dead_Shrubs, Elderberry, English_Ivy, Fern, Grass_Clumps, Japanese_Mossy_Boulder, Japanese_Wooden_Mailbox, Lady_Fern, Mossy_Rocks, Nordic_Forest_Cluster_Rock_Small, Ribwort_Plantain, Rusty_Tank, Tundra_Grass, Weeds, Wild_Grass, Wooden_Bench, Wooden_Stool
- 큰 나무: Megaplants(`tools/ue/live/megatree.py`, 그림 카드로 구움)
- 직접 만든 것: 집·지형·길·옹벽·간판 글씨(스크립트 생성), 스토리 소품 glb(Blender 코드), 일본 특유 물건(전봇대·블록담·자판기 등)

새로 받은 Fab 에셋이 늘면 이 목록을 같이 늘림(받을 때 라이선스가 Standard 인지, CC-BY 면 표기 필요).

## 4. 스팀 AI 사용 공개 문구(초안)

스팀은 2026년 1월에 공개 기준을 바꿨음: **게임 안·스토어 페이지·홍보물에 들어가는 내용을 AI로 만들었으면 공개**, 개발을 돕는 도구(코드 도우미 등)는 대상 아님.

이 게임에서 AI가 관여한 것(2026-12-09 기준, 늘면 같이 고침):

| 무엇 | 어떻게 | 공개 대상 |
|---|---|---|
| 이야기·대사 초안 | Claude·Gemini 가 초안, 개발자가 고르고 고침 | 예 |
| 장면 소품 3D(glb 76종 안팎), 집·지형·옹벽·가드레일 메시 | Claude 가 짠 스크립트(Blender·파이썬)로 절차 생성 | 예(플레이어가 보는 결과물) |
| 비 텍스처, 간판 글씨, 일부 효과음 | Claude 가 짠 코드로 생성·합성 | 예 |
| UI·스팀 캡슐 그림(예정) | 코드·게임 화면으로 만들 예정 | 예(만들면) |
| 게임 코드(C++·에디터 스크립트) | Claude 가 작성 | 아니오(개발 도구), 그래도 문구에 한 줄 |
| 표면 재질·식물·돌(메가스캔) | 사람이 찍은 스캔 에셋 | 아니오 |
| 이미지 생성 모델(그림을 그려 주는 AI) | 안 씀 | — |

한국어:
> 이 게임은 개발 전반에 AI 도구를 썼습니다. 이야기와 대사 초안, 일부 3D 소품·건물·지형 구조물, 텍스처·간판 글씨·효과음 일부는 AI가 작성한 초안이나 AI가 작성한 프로그램 코드로 만들었고, 게임 코드도 AI의 도움으로 작성했습니다. 이미지 생성 AI는 쓰지 않았습니다. 모든 결과물은 개발자가 직접 보고 고르고 고쳤습니다. 지형 재질과 식물 등은 실제 사물을 스캔한 에셋(Quixel Megascans)입니다.

English:
> AI tools were used throughout development. Drafts of the story and dialogue, some 3D props, buildings and terrain structures, and some textures, sign lettering and sound effects were created from AI-written drafts or by program code written with AI, and the game code was also written with AI assistance. No image-generation AI was used. All results were reviewed, selected and edited by the developer. Ground materials and plants are photogrammetry scans of real objects (Quixel Megascans).

- 번역에 AI를 쓰면 "번역 초안"을 더함.
- 스토어 그림(캡슐·스크린샷)에 이미지 생성 AI를 쓰게 되면 "이미지 생성 AI는 쓰지 않았습니다"를 지움.

## 5. 남은 확인

- [ ] 메가플랜트 Fab 목록의 라이선스 칸(출시 전)
- [ ] Godot·GodotSteam 라이선스 문구를 크레딧 화면에 넣었는지(출시 전)
- [ ] 글꼴 교체 후 OFL 파일 동봉
- [x] Godot 판에 넣은 소리 목록 + 출처 → ASSET_LICENSES 3절(발소리 CC BY 표기 필요)
- [ ] ASSET_LICENSES 의 「확인 필요」 칸(수국·판매자 기록 없는 Fab 12종·VRM 플러그인·Quaternius·VRoid 약관)
- [ ] 스팀 검색으로 이름 겹침 확인(페이지 만들 때)
- [ ] 개인정보: 아무것도 안 모으면 "수집 없음" 한 줄(스팀 페이지·게임 안)

## 출처(2026-12-09 확인)

- Fab 라이선스 요약: https://www.fab.com/eula — "Commercially distribute your Projects with the Fab assets incorporated", "not required to give credit", "usage is not limited to Unreal Engine"
- 메가스캔 무료화(2026-11): https://cgchannel.com/2026/11/epic-has-made-megascans-free-again-for-good-this-time
- 스팀 AI 공개 기준 개정(2026-01): https://www.videogameschronicle.com/news/valve-has-significantly-rewritten-steams-rules-for-how-developers-much-disclose-ai-use
- Godot 라이선스 안내: https://godotengine.org/license/
- 효과음 출처: `assets/audio/sfx/CREDITS.md`
