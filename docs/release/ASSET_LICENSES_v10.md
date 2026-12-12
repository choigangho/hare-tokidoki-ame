# 에셋 출처·라이선스 표 (Godot v10)

상태: 2026-12-09 작성. 기준 = 가지 `claude/alley-real-tex`(뼈대 PR 18 + 마감 시범 + Poly Haven)를 코드로 훑은 결과.
짝 문서: `CREDITS_v10.md`(크레딧 화면 문구·AI 공개 문구). 이 표가 **목록의 원본**이고, 크레딧 문서는 이 표와 맞춤.
**모르는 것은 추측하지 않고 「확인 필요」로 적음.** 새 에셋을 넣으면 이 표에 한 줄 더함.

## 0. 먼저 볼 것(출시 전에 사람이 해야 하는 것)

1. **발소리에 표기 의무가 있는 소리(CC BY 3.0)가 들어감.** `tools/ue/make_audio.py` 가 OpenGameArt 「Footsteps on different surfaces」(congusbongus)에서
   콘크리트·나무·풀·금속·물·타일 발소리를 게임용으로 뽑음. 크레딧 화면에 3-4절의 이름을 **꼭** 적어야 함(예전 문서의 「소리는 전부 CC0」는 틀렸음, 고침).
   대안: 해당 바닥 소리를 Kenney(CC0)나 직접 녹음으로 바꾸면 표기 의무가 사라짐.
2. 같은 폴더에 CC BY 4.0 소리(`magnus589 Furnace Room 1`)가 **받아만 두고 안 쓰는 상태**. 안 쓰면 폴더에서 지우는 게 안전(쓰게 되면 크레딧에 추가).
3. 크레딧 화면에 Godot·GodotSteam MIT 문구, 글꼴 OFL 전문(5절)을 넣었는지는 아직 코드에서 못 찾음 → UI 스레드에 확인 부탁.
4. 아직 저장소에 안 들어온 것(VRM 플러그인·Quaternius·VRoid·GodotSteam)은 6절에 「예정」으로만 적음. 넣을 때 라이선스를 그때 다시 확인.

## 1. 한눈에

| 갈래 | 라이선스 | 표기 의무 | 게임에 실제로 들어감? |
|---|---|---|---|
| 퀵셀 메가스캔 (Fab) | Fab 표준(에셋 파일만 따로 재배포 금지) | 없음 | 예 — 2절 |
| Poly Haven | CC0 | 없음 | 예 — 2-3절(낱돌 시범 2종) |
| ambientCG | CC0 | 없음 | **아니오**(v9z Godot 판 잔재, game10 코드가 안 읽음). 견본 10벌만 저장소에 있음 |
| 소리 — Freesound/Kenney/Ali_6868 | CC0 | 없음 | 예 — 3절 |
| 소리 — OGA 발소리 묶음 + 상류 녹음 | **CC BY 3.0** | **있음** | 예 — 3-4절 |
| 글꼴 4종 | SIL OFL 1.1 | 저작권 문구 + 라이선스 전문을 같이 배포 | 예(UI) — 5절 |
| 3D 옷 — Sketchfab "Jk School Uniform"(Style3D CG) | **CC BY 4.0** | **있음**(CREDITS_v10.md 2-3절 문구) | 예 — 시오리 리본(`tools/chars/blender/put_bow.py`, 그림 `game10/chars/shiori/uniform/jk.png`)과 치마 체크 무늬(`tools/chars/make_jk_skirt.py` → `skirt_jk.png`). 원본 파일은 저장소에 안 넣음(`~/hare-cache/jk_src`) |
| Godot 엔진 | MIT | 있음(저작권·라이선스 문구) | 예 — 6절 |
| 직접 만든 것(집·지형·소품 glb·카메라·비 텍스처·간판 글씨·UI·스팀 그림) | 우리 것 | — | 예 — 7절 |

## 2. 3D·재질 (Fab 퀵셀 + Poly Haven)

판매자·라이선스 근거: `docs/design/v10/FAB_ASSETS_v10.md`·`QUIXEL_MODELS_v10.md`(받을 때 페이지에서 판매자 = Quixel Megascans 확인). 2026-11-12부터 퀵셀 전체가 Fab 에서 무료(출처: https://cgchannel.com/2026/11/epic-has-made-megascans-free-again-for-good-this-time).
Fab 표준 라이선스: 게임에 넣어 파는 것 허용·크레딧 의무 없음·에셋 원본 따로 배포 금지(https://www.fab.com/eula). 그래서 **`game10/data/`(Fab 복사본)는 git·공개 저장소에 올리지 않음**(이미 제외).
받는 순서·방법은 `tools/godot10/sync.py`(FabLibrary → `game10/data/fab`, 1K 로 줄임).

### 2-1. 표면 재질 33종 (`tools/ue/mat_plan.json` 의 `fab` 칸에 쓰는 것)

Asphalt_Road, Concrete_Block_Wall, Concrete_Floor, Concrete_Wall, Corrugated_Metal_Sheet, Cracked_Asphalt, Cracked_Wall_Plaster, Dried_Asphalt, Flaked_Wood_Planks, Forest_Moss, Grass, Gravel, Ground_Gravel, Moist_Fallen_Leaves, Mossy_Stone_Walkway, Mossy_Stone_Wall, Mossy_Stone_Wall_2, Painted_Planks, Painted_Wooden_Planks, Plastered_Concrete_Wall, Roof_Tiles, Rusty_Corrugated_Metal, Rusty_Metal, Slate_Roof, Slate_Roof_2, Stone_Surface, Stone_Wall, Stucco, Stucco_Wall, Tokyo_Wall_Tiles, Wood_Planks, Wooden_Planks (+ 아래 Poly Haven 2종)

- 판매자 = Quixel Megascans 는 받을 때 확인한 것으로 적혀 있음. **개별 Fab 목록 페이지 스냅샷은 저장소에 없음** → 출시 전에 `FabLibrary` 폴더 이름과 Fab 라이브러리(내 라이브러리) 표시를 한 번 대조(확인 필요).

### 2-2. 3D 식물·돌·소품 (`tools/ue/fab_kits.json` 의 `folder`)

- 퀵셀로 받은 것(문서에 판매자 확인 기록 있음): Beech_Fern, Boxwood, Common_Fern, Common_Hemp_Nettle, Concrete_Rubble, Elderberry, Fern, Industrial_Junkyard_Crate_Metal, Japanese_Mossy_Boulder, Japanese_Wooden_Mailbox, Lady_Fern, Metal_Pot, Mossy_Granite_Rocks, Mossy_Mounds, Mossy_Rocks, Pine_Tree_Stump, Ribwort_Plantain, Small_Concrete_Planter, Clay_Pot, Stones_and_Pebbles, Weeds, Wild_Grass, Wood_Debris, Wood_Sorrel, Wooden_Bench, Wooden_Stool
- 판매자 기록이 문서에 없음 → **확인 필요**(UE 때 받은 것, 이름상 퀵셀이지만 기록 없음): Bilberry, Broken_Stump, Concrete_Plant_Pot, Curbside_Weeds, Dead_Shrubs, English_Ivy, Firewood_Stack, Grass_Clumps, Nordic_Forest_Cluster_Rock_Small, Rusty_Tank, Tundra_Grass, Wild_Grass_2
- **Bigleaf_Hydrangea(수국)**: `FAB_ASSETS_v10.md` 가 「판매자 확인 못 함」으로 남김 → **확인 필요**. 퀵셀이 아니고 유료 판매자면 라이선스 종류(Fab 표준 / CC BY)를 보고 맞추거나 빼기.
- 큰 나무: Megaplants(Yoshino_Cherry·Japanese_Cypress·Japanese_Knotweed·Bracken_Fern). Fab 표준 라이선스로 보임 → **Megaplants 목록 페이지의 라이선스 칸 한 번 확인(확인 필요, CREDITS_v10 5절에도 있음)**.
  그림 카드로 구워 `_Trees/` 에 둔 가벼운 판(`tools/ue/live/megatree.py`). 구운 결과도 에셋 원본 파생물이라 **저장소·공개물에 원본 텍스처를 올리지 않음**.
- `_Garden/Kaki·Niwaki_Maki·Niwaki_Pine·Tsubaki·Pot_Plant`: 우리가 코드로 만든 가벼운 나무 카드(`FAB_ASSETS_v10.md` 9절 방침) — Fab 에셋 아님(Pot_Plant 만 출처 기록 없음 → 확인 필요).
- 문서에 있지만 받았는지 불분명해 표에서 뺀 것: Japanese Shrine Stairs 등 신사 석물, 퀵셀 난간·계단 3D(QUIXEL_MODELS_v10 2절 후보). **실제로 가져온 것만 이 표에 올릴 것.**

### 2-3. Poly Haven (CC0, `tools/godot10/get_polyhaven.py`)

| 이름(mat_plan) | Poly Haven id | 라이선스 | 쓰임 |
|---|---|---|---|
| Lichen_Rock | `lichen_rock` | CC0 | 마감 낱돌(석축·間知石) |
| Brown_Mud_Rocks | `brown_mud_rocks_01` | CC0 | 돌 틈 흙 |

출처: https://polyhaven.com/license (모든 에셋 CC0). 받는 스크립트가 `meta_ph.json` 에 id 를 적어 둠.

### 2-4. ambientCG (CC0) — 현재 안 씀

`assets/textures/cc0/`: Bricks113A, Concrete034, Concrete048, CorrugatedSteel005, Ground037, Metal064, Plaster001, RoofingTiles013A, Wood098, WoodSiding009(10벌 저장소에 있음, 나머지는 `tools/style/fetch_cc0.py` 로 받던 것).
전부 CC0(https://docs.ambientcg.com/license/). game10 코드가 `textures/cc0` 를 읽지 않으므로 출시 판 크레딧에는 불필요. 쓰게 되면 이 표에 올림.

## 3. 소리

`tools/ue/make_audio.py` 가 `assets/audio/raw_v10/`(원본·크레딧 `CREDITS.md`)에서 `game10/data/audio/` 를 만듦. 소리 원본 표는 `assets/audio/raw_v10/CREDITS.md` 와 같음(여기는 게임에 **쓰는 것**만).

### 3-1. CC0 (표기 의무 없음, 고마움으로 적음)

| 소리 | 만든 이 | 출처 |
|---|---|---|
| 빗소리(약한 비) `rain_light` | Q.K. | https://freesound.org/people/Q.K./sounds/56306/ |
| 빗소리(센 비) `rain_heavy` | KaleidacousticsAudio | https://freesound.org/people/KaleidacousticsAudio/sounds/630424/ |
| 빗소리(우산 위) `rain_umbrella` | YouMightLikeThis | https://freesound.org/people/YouMightLikeThis/sounds/787951/ |
| 빗소리(지붕 밑) `rain_roof` | deadrobotmusic | https://freesound.org/people/deadrobotmusic/sounds/663947/ |
| 셔터 `shutter_film` | mrmccormack | https://freesound.org/people/mrmccormack/sounds/116609/ |
| 필름 감기 `film_advance` | jgrzinich | https://freesound.org/people/jgrzinich/sounds/170139/ |
| 자판기 웅웅 `vending_hum` | unfa | https://freesound.org/people/unfa/sounds/162322/ |
| 보일러실 웅웅 `boiler_room_hum` | gchase | https://freesound.org/people/gchase/sounds/144046/ |
| 콘크리트·나무·풀 발소리 일부 | Kenney (Impact Sounds 1.0) | https://kenney.nl/assets/impact-sounds |
| 자갈 발소리 | Ali_6868 (OGA 묶음 안) | https://freesound.org/people/Ali_6868/packs/21608/ |

- 받아 둔 `16071_Heigh-hoo_nikonf4`(셔터 대안)는 안 씀(CC0 라 문제는 없음).
- 비 4종은 Freesound **미리듣기(mp3, hq)** 를 원본으로 씀. CC0 라 허용되지만 음질 때문에 나중에 원본 wav 로 바꿀 수 있음.

### 3-2. CC BY 3.0 — **크레딧 화면에 이름 적어야 함** (OpenGameArt 「Footsteps on different surfaces」, congusbongus)

묶음 주소: https://opengameart.org/content/footsteps-on-different-surfaces . 게임에 들어가는 폴더는 `make_audio.py` 의 `MAP`(boots→콘크리트, wood, grass, metal, water, tile; gravel 은 CC0).
(`bones`·`dog`·`mech` 폴더는 코드가 안 뽑음 → 쓰지 않음.)

| 바닥 | 원 녹음 | 만든 이 | 라이선스 |
|---|---|---|---|
| 콘크리트(boots) | footstep-concrete.wav (freesound 38873) | swuing | CC BY 3.0 |
| 풀 | footstep-grass.wav (38874) | swuing | CC BY 3.0 |
| 나무 | footstep-wood.wav (38876) | swuing | CC BY 3.0 |
| 타일 | footstep-concrete.wav (38873) + Squeaky footstep (235524) | swuing, ceberation | CC BY 3.0 |
| 물 | Water Footsteps (608663) + footstep-concrete (38873) | EminYILDIRIM, swuing | CC BY 3.0 |
| 금속 | fboots on aluminum ladder 01 (462598) | Eelke | CC BY 3.0 |
| (묶음 편집) | 위 전부를 묶은 팩 | congusbongus | CC BY 3.0 |

크레딧 문구 제안(출시 크레딧 화면에):
> Footstep sounds: "Footsteps on different surfaces" by congusbongus (OpenGameArt, CC BY 3.0), including recordings by swuing, ceberation, EminYILDIRIM and Eelke (Freesound, CC BY 3.0). https://creativecommons.org/licenses/by/3.0/

### 3-3. 안 쓰는데 저장소에 있는 것

- `assets/audio/raw_v10/` 의 `magnus589 Furnace Room 1`(CC BY 4.0) — 파일은 현재 저장소에 없고 CREDITS.md 줄만 있음. 쓰기로 하면 크레딧 추가, 안 쓰면 CREDITS.md 줄도 지우기.
- `assets/audio/sfx/`(v9z Godot 판): Kenney RPG·Impact(CC0) + Luka Aleksic(CC0) + 직접 합성. v10 코드(`Sound10.gd`)는 `game10/data/audio/` 만 읽음 → 출시 판에선 미사용.
- 직접 합성한 소리(`make_audio.py` 의 고리 처리·`bake_sfx.py`)는 우리 것(AI 공개 문구 4절의 「효과음 일부」).

## 4. 글꼴 (`game10/ui/fonts/`, UI 가지 `claude/project-thread-o20oag`)

전부 SIL OFL 1.1 — 게임에 넣어 팔아도 됨. **글꼴 파일을 같이 배포하면 각 OFL 저작권 문구와 라이선스 전문(`OFL_*.txt`)을 같이 두어야 함**(게임 폴더에 그대로 두면 충족).
이 글꼴은 현재 맥 확인용 UI 가지에 있고 뼈대 가지(`alley-real-tex`)에는 UE 폴더(`ue/Asagiri/Content/Fonts/`)에만 있음 → UI PR 이 main 에 들어올 때 같이 들어와야 함.

| 글꼴 | 쓰임 | 저작권(OFL 파일 첫 줄) |
|---|---|---|
| Pretendard JP (Regular·Medium) | 기본 UI 글씨 | © 2021 Kil Hyung-jin(orioncactus) + 안에 섞인 Adobe Source·Inter·M PLUS 1 의 OFL 문구 |
| Gowun Batang | 세리프(대사·노트) | © 2021 The Gowun Batang Project Authors |
| Nanum Pen Script | 손글씨 | © 2010 NHN Corporation |
| Shippori Mincho (JIS) | 일본어 세리프 | © 2021 The Shippori Mincho Project Authors |

Pretendard 는 Reserved Font Name 이 있어 **글꼴을 수정해서 같은 이름으로 배포하면 안 됨**(그대로 쓰는 건 문제 없음). 번역 글자 추가 때 서브셋을 만들면 이름을 바꿀 것.

## 5. 엔진·플러그인·도구

| 무엇 | 라이선스 | 상태 | 할 일 |
|---|---|---|---|
| Godot 4.7.2 | MIT(+서드파티 문구) | 사용 | 크레딧 화면에 `Engine.get_license_text()`·`get_copyright_info()` 로 보여 주기 |
| GodotSteam(GDExtension) | MIT | **아직 안 넣음**(`Steam10.gd` 가 없으면 꺼짐) | 넣을 때 저작권 줄 + MIT 전문 |
| V-Sekai godot-vrm(VRM 불러오기·MToon) | MIT로 알려짐 | **아직 저장소에 없음**(동작 스레드가 계획) | **확인 필요**: 넣을 때 LICENSE 파일 확인·동봉 |
| Quaternius Universal Animation Library | CC0로 알려짐 | **아직 저장소에 없음** | **확인 필요**: 받는 팩의 라이선스 파일(CC0 인지, 어느 팩인지)을 받을 때 확인 |
| VRoid Studio(시오리 모델 제작) | VRoid 이용 약관 | 맥 스레드가 제작 예정 | **확인 필요**: 만든 모델을 상업 게임에 쓰는 조건(약관)과 VRM 안 라이선스 칸 |
| Blender·Python·numpy·Pillow·matplotlib | 도구(결과물에 코드 안 들어감) | 제작에만 사용 | 표기 불필요 |
| GitHub Actions용 Godot 실행 파일 | MIT | CI 에서만 받음 | 불필요 |

## 6. 직접 만든 것(AI 사용 공개 대상은 CREDITS_v10.md 4절)

- 집·지형·길·옹벽·난간·특수 건물·실내: 생성 스크립트(`tools/ue/make_*.py`).
- 장면 소품 glb(`assets/props_v10/`)·카메라(`assets/camera_v10/`): 코드·Blender 로 직접. 간판·종이 글은 전부 지어냄(실존 상표 없음).
- 비 텍스처(`assets/rain_v10/`): 코드 생성.
- UI 그림·스팀 캡슐·아이콘(`docs/ui/`, `tools/ui/`): 코드·게임 화면으로 생성(`ui/steam/*`).
- 스토리·대사: Claude·Gemini 초안 + 사용자 선택(저작권은 사용자). 스팀 AI 공개는 CREDITS_v10.md 4절 문구를 그대로 둠.

## 7. 새 에셋을 넣을 때 체크

1. 출처 주소와 라이선스를 **받는 그 자리에서** 이 표에 한 줄.
2. CC BY·OFL·MIT 는 표기 문구를 크레딧 화면 목록에 추가.
3. CC BY-NC(비영리)·ND(변형 금지)·판매자 불명은 넣지 않음(프로젝트 규칙).
4. Fab 에셋 원본 파일은 저장소·공개물에 올리지 않음.
