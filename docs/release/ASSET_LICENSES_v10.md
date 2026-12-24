# 에셋 출처·라이선스 표 (Godot v10)

상태: 2026-12-09 작성, **2026-12-11 갱신**. 기준 = main(PR 38 합침, d0aa8be) + 아직 안 합쳐진 가지(소리 `project-thread-wtznh0`·`mnterh`, 시오리 `shiori-vroid`)에서 읽은 것. 합쳐지기 전 항목은 「가지」로 표시.
**위험 표시**: 🔴 출시 전 해결 필수(상업 불가·표기 의무 미이행) · 🟡 확인 필요(근거 못 찾음·조건 있음) · 🟢 문제 없음.
짝 문서: `CREDITS_v10.md`(크레딧 화면 문구·AI 공개 문구). 이 표가 **목록의 원본**이고, 크레딧 문서는 이 표와 맞춤.
**모르는 것은 추측하지 않고 「확인 필요」로 적음.** 새 에셋을 넣으면 이 표에 한 줄 더함.

## 0. 먼저 볼 것(출시 전에 사람이 해야 하는 것)

**2026-12-11 새로 생긴 위험(맨 위)**
- 🔴 **목소리(일레븐랩스)가 무료 플랜으로 뽑힘 = 상업 이용 불가.** 시오리·세키네 음성·감탄사·흐느낌(`/mnt/project-files/audio/voice/`)이 전부 해당. 출시 판에 넣으려면 유료 플랜에서 **다시 뽑거나** 결제 후 상업 이용 권리가 이미 뽑은 것에도 적용되는지 일레븐랩스 약관으로 확인해야 함(미해결, 사용자 결정 대기). 그 전엔 출시용 빌드에 음성 파일을 넣지 않음. 5-1절.
- 🟡 **네코코야 이동 동작(BOOTH)**: 상업 게임 OK이나 「제3자가 동작 파일을 보통 방법으로 꺼낼 수 없게」 해야 함(Godot `.pck` 는 도구로 풀림 → 출시 때 pck 암호화 등 검토) + 크레딧에 상품명·서클명·BOOTH 링크. 무료판/유료판 중 어느 것인지 기록 없음. 5-3절.
- 🟡 **Mixamo 동작**: 상업 게임 OK, 단 동작 파일 자체의 재배포 금지 → 원본 FBX와 변환본을 2026-12-24 저장소에서 뺌. 옛 커밋에는 남아 있음. 5-2절.
- 🟡 **Sonniss 원본 파일**이 프로젝트 공유 폴더에 있음(`audio/foley_src/sonniss/`). 게임에 넣는 건 OK, **원본 그대로의 재배포는 금지** → 저장소·공개 링크에 올리지 말 것. 3-5절.
- 🟡 **시오리(VRoid) 모델·VRM 라이선스 칸**: 상업 게임 사용 조건을 VRoid 약관·VRM 메타 칸에서 한 번 확인 못 함. 5-5절.

1. 🔴 **발소리에 표기 의무가 있는 소리(CC BY 3.0)가 들어감.** `tools/ue/make_audio.py` 가 OpenGameArt 「Footsteps on different surfaces」(congusbongus)에서
   콘크리트·나무·풀·금속·물·타일 발소리를 게임용으로 뽑음. 크레딧 화면에 3-4절의 이름을 **꼭** 적어야 함(예전 문서의 「소리는 전부 CC0」는 틀렸음, 고침).
   대안: 해당 바닥 소리를 Kenney(CC0)나 직접 녹음으로 바꾸면 표기 의무가 사라짐.
2. 같은 폴더에 CC BY 4.0 소리(`magnus589 Furnace Room 1`)가 **받아만 두고 안 쓰는 상태**. 안 쓰면 폴더에서 지우는 게 안전(쓰게 되면 크레딧에 추가).
3. 크레딧 화면 코드(`game10/ui/scripts/CreditsRoll.gd`, 문구 `game10/ui/textures/credits_{ko,en,ja}.txt`)가 main 에 있음. **이 문구들이 이 표의 CC BY·MIT·OFL·BOOTH 표기를 다 담았는지는 아직 대조 안 함(🟡)** — 출시 전 대조.
4. VRM 플러그인·Quaternius UAL·Mixamo·시오리 VRM 은 `shiori-vroid` 가지에 들어와 있고 아직 main 에 없음(5절). GodotSteam 은 아직 없음.

## 1. 한눈에

| 갈래 | 라이선스 | 표기 의무 | 게임에 실제로 들어감? |
|---|---|---|---|
| 퀵셀 메가스캔 (Fab) | Fab 표준(에셋 파일만 따로 재배포 금지) | 없음 | 예 — 2절 |
| Poly Haven | CC0 | 없음 | 예 — 2-3절(낱돌 시범 2종) |
| ambientCG | CC0 | 없음 | **아니오**(2026-12-11 재확인: `game10`·`tools/godot10` 어디서도 안 읽음)(v9z Godot 판 잔재, game10 코드가 안 읽음). 견본 10벌만 저장소에 있음 |
| 소리 — Freesound/Kenney/Ali_6868 | CC0 | 없음 | 예 — 3절(손동작·방공호 묶음은 가지 `wtznh0`, 69종 전부 CC0) |
| 소리 — Sonniss GDC 묶음 | Sonniss 약관(상업 OK, 원본 재배포 금지) | 없음 | 가지 — 3-5절 |
| 목소리 — 일레븐랩스(무료 플랜) | 🔴 **상업 불가** | — | 5-1절, 출시 전 결제·재생성 |
| 동작 — Mixamo | Adobe 약관(파일 재배포 금지) | 없음 | 아니오. 로컬에만 둠 — 5-2절 |
| 동작 — 네코코야 이동 세트 | 서클 약관(상업 OK, 추출 불가 조건) | 상품명·서클명·링크 | 시도 중 — 5-3절 |
| 동작 — Quaternius UAL | CC0 | 없음 | 가지 — 5-4절 |
| 시오리 모델 — VRoid | VRoid 약관 | 🟡 | 가지 — 5-5절 |
| 애드온 — godot-vrm·MToon | MIT | 문구 동봉 | 가지 — 6절 |
| 소리 — OGA 발소리 묶음 + 상류 녹음 | **CC BY 3.0** | **있음** | 예 — 3-4절 |
| 소리 — 동물(xeno-canto 참새·할미새) | **CC BY 4.0** | **있음**: Latal(XC896245), Noé Ferrari(XC989901), 편집함 | 예 — `game/assets/audio/animals/CREDITS.md`(나머지 동물 소리는 CC0) |
| 글꼴 4종 | SIL OFL 1.1 | 저작권 문구 + 라이선스 전문을 같이 배포 | 예(UI, main 에 `OFL_*.txt` 동봉) — 4절 |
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

### 2-5. 본편이 쓰는 메가스캔 (2026-12-24)

약관 전문을 팹 페이지(https://www.fab.com/eula, 2024-10-01 판)에서 읽고 확인한 것이다. 법률 자문은 아니다.

- 다른 엔진에서 써도 되고, 게임에 넣어 팔아도 된다. 크레딧 의무는 없다.
- 원본만 따로 나누는 것은 안 된다. 함께 만드는 사람끼리는 비공개로 나눌 수 있고, 필요가 끝나면 그 사람은 지워야 한다(5조).
- 🟡 게임을 받은 사람이 재질과 모형을 꺼내 쓰지 못하게 막아야 한다(4조 c). 고도의 `.pck`는 도구로 풀리므로 **출시 전에 암호화 등 방법을 정한다.** 네코코야 동작과 같은 숙제다.
- GPL·LGPL·CC BY-SA처럼 같은 조건을 요구하는 자료와 한데 섞지 않는다(6조 a).
- `NoAI` 표시가 붙은 것은 생성 AI 학습에 쓰지 않는다(6조 b vii).
- 게임 화면을 찍은 그림과 영상은 자유롭게 올려도 된다(4조 b).

| 게임 이름 | 받은 묶음 | 라이선스 |
|---|---|---|
| granite | Stone Surface | Fab 표준 |
| leaf_litter | Moist Fallen Leaves | Fab 표준 |
| forest_moss, forest_floor | Forest Moss, Mossy Forest Floor | Fab 표준 |
| concrete_wall, concrete_floor | Plastered Concrete Wall, Concrete Floor | Fab 표준 |
| cracked_plaster, cracked_asphalt | Cracked Wall Plaster, Cracked Asphalt | Fab 표준 |
| fern_lady, fern_beech, fern_old | Lady Fern, Beech Fern, Fern | Fab 표준 |
| ivy, bilberry, elder, dead_shrub | English Ivy, Bilberry, Elderberry, Dead Shrubs | Fab 표준 |
| curb_weeds, weeds, wild_grass | Curbside Weeds, Weeds, Wild Grass | Fab 표준 |
| boulder, rocks | Japanese Mossy Boulder, Mossy Rocks | Fab 표준 |
| mud_rocks | Brown Mud Rocks(Poly Haven) | CC0 |

🟡 라이선스 칸은 2절의 기록과 팹 기본 조건을 따른 것이다. 묶음마다 팹 페이지의 라이선스 칸을 하나씩 연 것은 아니므로 출시 전에 라이브러리에서 한 번 대조한다.
변환한 파일은 `game/assets/fab/scans/`(깃 제외)와 비공개 공유 폴더에만 둔다. 쓰는 법은 [메가스캔 재질과 식물](../world/SCANS.md)에 있다.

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

### 3-3. 손동작·카메라·방공호 소리 묶음 (가지 `wtznh0`·`mnterh`, 2026-12-11)

`assets/audio/foley/`(56벌) 자른 곳 표는 그 폴더 `CREDITS.md`(가지에 있음). 출처는 세 갈래:
- **Freesound CC0 1.0** — 69건, `/mnt/project-files/audio/foley_src/fs_meta.json` 의 `license` 칸을 전부 대조: **69건 전부 CC0**(🟢, 표기 불필요). 만든 이·id·주소도 거기 있음.
- **Kenney RPG Audio** (OpenGameArt 「50 RPG sound effects」, CC0).
- **Sonniss GDC Game Audio Bundle** — 3-5절.
- 합성(`cam_lever_stuck.wav`, 압박 소리 `tools/sound/make_pressure.py` 등)은 위 출처를 가공한 것이거나 우리 것.
- 일레븐랩스 방공호 흐느낌은 소리가 아니라 목소리 쪽(5-1절 🔴).

### 3-4. 안 쓰는데 저장소에 있는 것

- `assets/audio/raw_v10/` 의 `magnus589 Furnace Room 1`(CC BY 4.0) — 파일은 현재 저장소에 없고 CREDITS.md 줄만 있음. 쓰기로 하면 크레딧 추가, 안 쓰면 CREDITS.md 줄도 지우기.
- `assets/audio/sfx/`(v9z Godot 판): Kenney RPG·Impact(CC0) + Luka Aleksic(CC0) + 직접 합성. v10 코드(`Sound10.gd`)는 `game10/data/audio/` 만 읽음 → 출시 판에선 미사용.
- 직접 합성한 소리(`make_audio.py` 의 고리 처리·`bake_sfx.py`)는 우리 것(AI 공개 문구 4절의 「효과음 일부」).

### 3-5. Sonniss GDC Game Audio Bundle 🟡(원본 재배포 금지)

공식 미러 ftpmirror.your.org/pub/misc/sonniss20xx 에서 받음. 약관: 상업 게임 사용 가능·표기 불필요·**다듬은 것도 소리 파일로는 공개·배포 금지**(약관 2.0, 2026-08-27 시행, https://sonniss.com/gdc-bundle-license . 완성한 게임에 넣어 배포하는 건 됨). 2026-12-24 공개 저장소의 `town10`에서 뺌. 원본은 `/mnt/project-files/audio/foley_src/sonniss/`(공유 폴더, 저장소 아님 — 공개하지 말 것). 받은 팩(원본 파일 이름에서 읽음, 2026-12-11):

2496SoundEffects Hollywood Cameras · 3maze (Books & Magazines, Box Abuse II, Buttons and Switches, Doors Locks and Drawers) · Alexander Ahura Locks & Keys · Antisample Shakes and Rattles · Articulated Sounds Essential Kitchen · Bart Kamski Clicks & Switches · CB Sounddesign Infographic SFX · Double Trouble Audio (Junk and Debris, Punchy Cardboard) · Effectsworks COINAGE · Eiravaein Sound (Grit, Latchlocker, Parched) · George Karagioules The Source Collection · Hear and Now Sound Tape Tape Tape · Olivier Girardot Underground Atmospheres · PMSFX Point and Shoot FUJI Cam · Sergey Eybog Automatic Umbrellas · SmartSoundFX Mavic Travel Filmmaker · SoundBits (Open & Close 2, Rummage, Unsettling Creaks and Squeaks) · SoundHolder Bunkers · SoundHolder Cameras · Sound Ex Machina SCRATCHES · Soundholder Old Cameras 192kHz · Soundrangers Hydrology · Soundreorganized Everyday Actions · Sounds Hunter Paper Sound Effects · The Soundcatcher Paperlife · West Wolf WATER · aXLsound Lamps.

- 실제로 게임에 자른 것: `CREDITS.md` 표(Locks & Keys, Paperlife, 3maze Books/Switches, Eiravaein Latchlocker, Sound Ex Machina, Hear and Now, Sergey Eybog Umbrellas, Soundholder Old Cameras/Cameras, PMSFX FUJI). 나머지(Bunkers·Underground·Lamps·Hydrology·WATER 등 큰 환경음)는 **받아만 두었거나 방공호 바탕으로 시도 후 사용자가 뺌** — 쓰는지 가지의 `Sound10.gd`·`beds/` 로 최종 확인 🟡.
- 크레딧에 고마움 차원으로 「Sonniss GDC Game Audio Bundle」 한 줄(의무 아님).

## 4. 글꼴 (`game10/ui/fonts/`, UI 가지 `claude/project-thread-o20oag`)

전부 SIL OFL 1.1 — 게임에 넣어 팔아도 됨. **글꼴 파일을 같이 배포하면 각 OFL 저작권 문구와 라이선스 전문(`OFL_*.txt`)을 같이 두어야 함**(게임 폴더에 그대로 두면 충족).
2026-12-11: 글꼴 파일과 `OFL_GowunBatang/NanumPenScript/Pretendard/ShipporiMincho.txt` 전부 main 에 있음 🟢(`game10/ui/fonts/`). 출시 판에 OFL 파일을 같이 넣는지는 내보내기 때 확인.

| 글꼴 | 쓰임 | 저작권(OFL 파일 첫 줄) |
|---|---|---|
| Pretendard JP (Regular·Medium) | 기본 UI 글씨 | © 2021 Kil Hyung-jin(orioncactus) + 안에 섞인 Adobe Source·Inter·M PLUS 1 의 OFL 문구 |
| Gowun Batang | 세리프(대사·노트) | © 2021 The Gowun Batang Project Authors |
| Nanum Pen Script | 손글씨 | © 2010 NHN Corporation |
| Shippori Mincho (JIS) | 일본어 세리프 | © 2021 The Shippori Mincho Project Authors |

Pretendard 는 Reserved Font Name 이 있어 **글꼴을 수정해서 같은 이름으로 배포하면 안 됨**(그대로 쓰는 건 문제 없음). 번역 글자 추가 때 서브셋을 만들면 이름을 바꿀 것.

## 5. 목소리·동작·시오리 모델(2026-12-11 새로 들어온 것)

### 5-1. 목소리 — 일레븐랩스 🔴

- 시오리(호노카 음성)·세키네(렌 음성) 일본어 대사·감탄사·방공호 흐느낌(일레븐 Sound Effects)·「セキネ……」「なんで無視したの」. 위치 `/mnt/project-files/audio/voice/`(각 폴더 `SOURCE.md`), 지시표 `tools/voice/`.
- **무료 플랜(월 1만 크레딧)으로 뽑음 → 상업 이용 불가.** 출시 판엔 쓸 수 없음. 선택지: ① 유료 플랜 후 재생성 ② 구독 후 소급 적용되는지 약관 확인(**확인 필요, 추측 안 함**). **사용자 결정(2026-12-11): 지금은 남은 무료 크레딧으로 계속 뽑고, 출시 준비 때 유료로 다시 뽑기(그때까지 미룸).** 그래서 무료로 뽑은 음성은 시험용으로만 보고, 출시 빌드 전에 전부 재생성 목록(`tools/voice/lines_v10.tsv`·`emotes_v10.tsv`)으로 다시 뽑을 것.
- 「내 음성」의 호노카·렌이 일레븐 기본 라이브러리 음성인지 직접 만든 것인지 기록 없음 → 유료 전환 때 음성별 상업 허용 여부도 확인 🟡.
- 수노(Suno): 유료 계정 있음. 방공호 시도(Extend)는 탈락해 게임에 안 들어감. 쓰게 되면 곡마다 유료 기간 중 생성인지 기록.
- 스팀 AI 공개(CREDITS_v10.md 4절)에 「AI 합성 음성」 줄이 있는지 대조 필요 🟡(문구는 이미지 생성 AI 없음·코드 절차 생성 중심이라 음성 줄이 빠졌을 수 있음).

### 5-2. Mixamo 동작 🟡 (저장소에 없음, 로컬 전용)

- 자리 `game/modules/story/anim/mixamo/`(`.gitignore`): BreathIdle·F_Idle·F_StandIdle·F_Walk·F_WalkStart·F_WalkStop·LookAround(`.fbx`)와 변환본 `moves.res`. 있으면 `MoveLibrary` 가 `ual.res` 위에 얹고, 없으면 CC0 인 UAL 걸음·서기를 씀. 본 대응 `mixamo_bonemap.tres` 는 직접 만든 표라 저장소에 둠.
- Adobe Mixamo: 게임·상업 프로젝트에 로열티 없이 사용 가능(Adobe 계정 필요), 단 **동작·캐릭터 파일 자체의 재판매·재배포는 불가**로 알고 있음 → 게임에 넣어 파는 건 OK, 공개 저장소에는 FBX 도, 동작을 꺼낼 수 있는 변환본도 올리지 말 것. 약관 원문 대조는 안 함(확인 필요: https://helpx.adobe.com/creative-cloud/faq/mixamo-faq.html).
- 사용자 평(12-10): 서양식 과장 걸음 → 네코코야로 바꾸는 중. 최종에 안 쓰면 이 줄과 FBX 삭제.

### 5-3. 네코코야 「ロコモーション詰め合わせ」(BOOTH) 🟡 (시도 중, 저장소엔 아직 없음)

- 파일 `/mnt/project-files/NCCY_Locomotion-Manual_v111.zip`(설명서 html 만 읽음, 애니 파일은 안 봄). 서클 「アンテナショップねここや」 https://necocoya.booth.pm/ .
- 설명서 약관(`00_はじめに_readme`, 일본어 원문): 개인·**상업·기업 이용 가능**, 사용 보고 불필요, 개조·개변 가능. VRChat 밖 이용(게임 제작 등)은 「**제3자가 동작 파일 자체를 통상의 수단으로 꺼낼 수 없는 상태**」면 가능. 유료판 파일의 재배포·동봉 금지. 배포물 어딘가에 **상품명·서클명·BOOTH 링크** 기재(무료판 재배포 조건으로 적혀 있으나 크레딧에 넣어 두면 안전).
- 할 일: ① 무료판/유료판 중 어느 것인지 기록 ② 내보낼 때 `.pck` 암호화 등으로 원본 애니 파일이 쉽게 꺼내지지 않게 ③ 크레딧에 위 링크 문구. 해석이 애매하면 서클에 문의(사용자 결정).

### 5-4. Quaternius Universal Animation Library 🟢/🟡

- 가지 `shiori-vroid` 의 `game10/anim/ual/UAL1_Standard.glb`·`ual.res`. Quaternius 무료판은 CC0 로 알려짐. 팩 안 라이선스 파일을 저장소에 같이 두지 않음 → 🟡 받은 팩의 `License.txt` 로 확인하고 동봉.

### 5-5. 시오리 모델 — VRoid Studio 🟡

- `game10/chars/shiori/shiori.vrm`(+ 직접 그린 `tops_vest.png`, 스크립트 `tools/chars/make_vest.py` = 우리 것). VRoid Studio 기본 부품 조합. 만든 모델의 상업 이용을 허용하는 걸로 알고 있으나 **약관 원문·VRM 안 「사용 허락」 칸은 확인 안 함(확인 필요)**. 샘플 캐릭터는 그대로 쓰지 않음(SHIORI_MODEL_v10.md).
- 소마·다카노·세키네 등 다른 인물 모델은 아직 없음(만들 때 이 표에 추가).

## 6. 엔진·플러그인·도구

| 무엇 | 라이선스 | 상태 | 할 일 |
|---|---|---|---|
| Godot 4.7.2 | MIT(+서드파티 문구) | 사용 | 크레딧 화면에 `Engine.get_license_text()`·`get_copyright_info()` 로 보여 주기 |
| GodotSteam(GDExtension) | MIT | **아직 안 넣음**(`Steam10.gd` 가 없으면 꺼짐) | 넣을 때 저작권 줄 + MIT 전문 |
| V-Sekai godot-vrm(`addons/vrm`) + Godot-MToon-Shader(`addons/Godot-MToon-Shader`) | MIT(LICENSE 파일을 읽어 확인: V-Sekai Contributors 2020-2022, Masataka SUMI 2018) 🟢 | 가지 `shiori-vroid` | 크레딧에 저작권·MIT 문구, 애드온 안 LICENSE 그대로 둠 |
| Blender·Python·numpy·Pillow·matplotlib | 도구(결과물에 코드 안 들어감) | 제작에만 사용 | 표기 불필요 |
| GitHub Actions용 Godot 실행 파일 | MIT | CI 에서만 받음 | 불필요 |

## 7. 직접 만든 것(AI 사용 공개 대상은 CREDITS_v10.md 4절)

- 집·지형·길·옹벽·난간·특수 건물·실내: 생성 스크립트(`tools/ue/make_*.py`).
- 장면 소품 glb(`assets/props_v10/`)·카메라(`assets/camera_v10/`): 코드·Blender 로 직접. 간판·종이 글은 전부 지어냄(실존 상표 없음).
- 비 텍스처(`assets/rain_v10/`): 코드 생성.
- UI 그림·스팀 캡슐·아이콘(`docs/ui/`, `tools/ui/`): 코드·게임 화면으로 생성(`ui/steam/*`).
- 스토리·대사: Claude·Gemini 초안 + 사용자 선택(저작권은 사용자). 스팀 AI 공개는 CREDITS_v10.md 4절 문구를 그대로 둠.

## 8. 새 에셋을 넣을 때 체크

1. 출처 주소와 라이선스를 **받는 그 자리에서** 이 표에 한 줄.
2. CC BY·OFL·MIT 는 표기 문구를 크레딧 화면 목록에 추가.
3. CC BY-NC(비영리)·ND(변형 금지)·판매자 불명은 넣지 않음(프로젝트 규칙).
4. Fab 에셋 원본 파일은 저장소·공개물에 올리지 않음.
