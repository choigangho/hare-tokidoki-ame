# 재질 계획 — 어떻게 넣어야 깔끔한가 (2026-12-09)

사용자: "재질이 어떻게 들어가면 깔끔할지 미리 해 두면?" → 맥에서 Fab 재질을 입히기 **전에** 칸마다 크기·색·거칠기를 정해 두고, 한 번에 입히는 스크립트까지 준비.
**PR 13**(UV 16비트 뭉개짐·면 맞춤 투영 고침, 퀵셀 3D 로 바꿀 13곳)과 겹치지 않게 그 **위에** 쌓음: PR 13 1-3절의 "남은 원인 ①(재질마다 실제 크기)·③(반복 무늬)"을 이 문서가 맡음.

- 계획표: `tools/ue/mat_plan.json`(162칸) — 아래 3절은 이 파일에서 뽑은 것.
- 언리얼: `tools/ue/live/surface_mats.py`(부모 재질 `M_Surface` + 칸마다 `MI_Surf_<칸>`).
- 미리보기: `tools/view10/mat_tex.py`(대역 무늬) + `MATS_DIR=… node tools/view10/render.js …`(`shots_mats.json`).

![전(블록아웃 단색) / 후(계획 색 + 실제 크기 대역 무늬). 맨 아래 = 지학실 창·도리이에서 내려다봄](material_plan_v10.jpg)

※ 오른쪽 무늬는 **퀵셀 스캔이 아니라 클라우드에서 만든 흉내**(줄눈·판자 폭·기와 줄 크기만 실제). 보는 것은 "크기·밝기·색 리듬"이지 질감이 아님.

## 1. 깔끔하게 보이는 규칙 6개

1. **실제 크기**: 스캔 한 장 = 그 스캔의 실제 크기(퀵셀 메타데이터). 블록 0.4×0.2 m, 二丁掛 타일 0.23×0.06 m, 下見板 0.2 m, 기와 골 0.29 m, 間知石 0.35 m, 골판 76 mm 가 실제처럼 보여야 함. 지금은 모든 스캔이 2 m 한 장 → 벽돌·기와가 2~4배 커지거나 작아짐.
2. **밝기 층**: 젖은 아스팔트(가장 어두움) < 지붕 < 석축·옹벽 < 콘크리트 길 < 벽(가장 밝음). 일본 동네가 "밝은 벽, 어두운 지붕, 더 어두운 길"로 읽히는 이유. 블록아웃은 전부 sRGB 0.85~0.95 라 하얗게 떠 있었음.
3. **밝기 범위**: 어떤 칸도 sRGB 0.86 넘지 않음(흰 サイディング `#d4d1c8` 이 가장 밝은 벽). 종이·등·간판만 예외. 0.15 아래 없음(유리·검은 칠 빼고). 순백·순흑이 없어야 빛·안개가 곱게 먹음.
4. **채도 상한**: HSV 채도 0.35 이하. 예외(강조색) 9칸만 — 신사 朱 `#b0432e` 가 마을에서 가장 센 색, 그 다음 녹슨 トタン·파란 함석 지붕(5 % 이하)·상점길 カラー舗装(바랜 적갈색).
5. **같은 스캔, 다른 칸**: Concrete_Wall 하나를 12칸이 나눠 씀 → 칸마다 목표색이 달라 똑같아 보이지 않음(M_Surface 의 색 맞추기).
6. **큰 얼룩**: 9 m 크기 월드 잡음으로 밝기 ±8 % — 넓은 옹벽·땅에서 같은 2 m 무늬가 줄 서 보이는 걸 끊음.

## 2. M_Surface 가 하는 일(맥)

| 매개변수 | 뜻 | 값 |
|---|---|---|
| `TileM` | 스캔 한 장이 덮는 실제 m | FabLibrary 메타데이터 → 없으면 `mat_plan.scan_m` → 없으면 2 |
| `Target` · `Balance` | 스캔 평균색(가장 작은 밉)을 목표색으로 옮김. 0 = 스캔 그대로, 1 = 평균이 목표색 | 0.85(무늬·얼룩은 그대로 남음) |
| `RoughTarget` | 스캔 평균 거칠기를 이 값으로(같은 Balance) | 칸의 rough |
| `MacroM` · `MacroAmt` | 큰 얼룩 크기·세기 | 9 m · 0.08 |
| `NormalStr` | 노멀 세기(먼 벽 번쩍임 줄일 때) | 1 |
| `WorldProj` | 1 이면 메시 UV 대신 픽셀마다 월드 투영(땅 4칸) | 땅의 매끈한 격자는 비탈에서 메시 UV 가 줄무늬로 늘어남(미리보기에서 확인하고 고침) |
| `Rot90` | 판자·기와 방향이 스캔과 반대일 때 | 0 |
| 금속도 | 0 고정(쇠 스캔 새까매짐 — ue_dress.TUNE 과 같은 이유) | |

- 건너뛰는 칸: `X_*`·`W_grating`(칠한 쇠 = paint_metal.py), 젖는 바닥 4폴더(Asphalt_Road·Dried_Asphalt·Cracked_Asphalt·Concrete_Floor) — 이 칸들은 `wet_mats.py` 가 같은 계획 값으로 입힘(4절 ③).
- fab 이 없는 칸(문틀·유리·실외기·신사 주홍 등 60여 칸)은 블록아웃 단색 재질의 `BaseColorFactor`·`RoughnessFactor` 만 계획 색으로.
- 결과표: `Saved/surface_mats.txt`(칸·폴더·TileM 출처·색).

## 3. 칸별 계획(mat_plan.json)

목표색 = **마른 상태·흐린 날** 평균 바탕색(sRGB). 비 오면 MF_Wet 가 더 어둡게 함.

### 땅

| 칸 | Fab 폴더 | 목표색 | 거칠기 | 메모 |
|---|---|---|---|---|
| `T_ground` | Grass | `#69704f` | 0.95 | 비 갠 흐린 날 풀밭은 생각보다 어둡고 누렇다 |
| `T_outside` | Forest_Moss | `#525c40` | 0.95 |  |
| `T_terrace` | Ground_Gravel | `#8b867c` | 0.9 | 필지 단 위 = 마사토·자갈(지금 DRESS 는 Concrete_Floor) |
| `T_norimen` | Concrete_Wall | `#8a897f` | 0.9 | 法面 모르타르 뿜칠(吹付) |

### 길

| 칸 | Fab 폴더 | 목표색 | 거칠기 | 메모 |
|---|---|---|---|---|
| `asphalt` | Asphalt_Road | `#58585a` | 0.85 | 마른 아스팔트 = 짙은 회색. 젖으면 MF_Wet 가 더 어둡게 |
| `asphalt_patch` | Dried_Asphalt | `#4a4a4b` | 0.8 | 새로 덧씌운 곳은 더 검다 |
| `asphalt_old` | Cracked_Asphalt | `#6a6862` | 0.9 | 오래돼 바랜 골목 |
| `color_asphalt` | Asphalt_Road | `#66574f` | 0.85 | 상점길 전체 カラー舗装(finish.py). 새 빨강이 아니라 바랜 적갈색으로 — 마을에서 가장 넓은 색면이라 채도를 낮게 |
| `conc_plain` | Concrete_Floor | `#9b988f` | 0.9 |  |
| `conc_ring` | Concrete_Floor | `#928f86` | 0.9 | 비탈 콘크리트 동그라미 미끄럼막이 |
| `conc_stair` | Stone_Surface | `#9c998f` | 0.9 |  |
| `conc_wet` | Concrete_Floor | `#8a877e` | 0.85 |  |
| `conc_stair_wet` | Stone_Surface | `#8c897f` | 0.85 |  |
| `ishidan` | Stone_Surface | `#8b877e` | 0.85 |  |
| `ishidan_moss` | Mossy_Stone_Walkway | `#747762` | 0.9 |  |
| `ishidatami` | Mossy_Stone_Walkway | `#8a867c` | 0.85 |  |
| `interlocking` | Concrete_Floor | `#8e7f72` | 0.9 | 인터로킹 블록(역 앞) |
| `dirt_steps` | Ground_Gravel | `#7a6e5e` | 0.95 |  |
| `dirt_trail` | Moist_Fallen_Leaves | `#6c604f` | 0.95 |  |
| `roji` | Gravel | `#8b867b` | 0.9 |  |
| `informal` | Ground_Gravel | `#837968` | 0.95 |  |
| `school_bridge` | Concrete_Floor | `#a4a5a2` | 0.85 |  |
| `station_tile` | Concrete_Floor | `#aeb0ac` | 0.7 |  |
| `roof_sheet` | Corrugated_Metal_Sheet | `#6a5a50` | 0.6 |  |
| `steel_deck` | Rusty_Metal | `#5a5d60` | 0.6 |  |
| `steel_ladder` | Rusty_Metal | `#55595d` | 0.6 |  |
| `manhole` | Rusty_Metal | `#4b4a48` | 0.6 | 데칼로 바꿀 자리(PR 13 2-2) |
| `tar` | (단색) | `#38383a` | 0.6 | 아스팔트 실링 줄 |
| `line_white` | (단색) | `#d6d4cc` | 0.7 | 흰 선은 순백 금지(바랜 흰색) |
| `nosing` | (단색) | `#c2a14c` | 0.7 | 계단 노란 논슬립 |

### 담·옹벽

| 칸 | Fab 폴더 | 목표색 | 거칠기 | 메모 |
|---|---|---|---|---|
| `W_block_wall` | Concrete_Block_Wall | `#a29f96` | 0.9 | 블록담: 0.4×0.2 m 줄눈이 보여야 함 |
| `W_low_wall` | Concrete_Block_Wall | `#a29f96` | 0.9 |  |
| `W_ishigaki` | Mossy_Stone_Wall | `#7d786e` | 0.9 |  |
| `W_ishizumi` | Mossy_Stone_Wall_2 | `#7b766c` | 0.9 | 막돌 0.3~0.6 m. 퀵셀 3D 로 바뀌면 이 칸은 꺾인 곳만(PR 13 2-1) |
| `W_kenchi` | Stone_Wall | `#8e8c85` | 0.9 | 間知石 谷積 — 마름모 돌 0.35 m |
| `W_rc` | Concrete_Wall | `#a4a29b` | 0.9 | 打放し: 0.9×1.8 m 판·세퍼 구멍 |
| `W_kiso` | Concrete_Wall | `#9a9890` | 0.9 |  |
| `W_itabei` | Wooden_Planks | `#3f342c` | 0.8 | 板塀 = 焼杉 짙은 갈색 |
| `W_plant_box` | Concrete_Wall | `#99968e` | 0.9 |  |
| `W_tunnel` | Concrete_Wall | `#8a8882` | 0.9 |  |
| `W_tunnel_floor` | Concrete_Floor | `#696760` | 0.85 |  |
| `W_portal` | Concrete_Wall | `#9a978f` | 0.9 |  |
| `W_ditch_lid` | Concrete_Floor | `#8e8b83` | 0.9 |  |
| `W_ditch_open` | Concrete_Floor | `#74726b` | 0.85 |  |
| `W_doma` | Concrete_Floor | `#a09d96` | 0.85 |  |
| `W_garage` | Concrete_Wall | `#a3a19a` | 0.9 |  |
| `W_porch` | Concrete_Floor | `#a6a29a` | 0.85 |  |
| `W_steps` | Stone_Surface | `#a29e96` | 0.85 |  |
| `W_gatepost` | Concrete_Wall | `#8e8982` | 0.9 |  |
| `W_shutter` | Corrugated_Metal_Sheet | `#999b9b` | 0.55 |  |
| `W_bridge_plank` | Wood_Planks | `#6e6152` | 0.85 |  |
| `W_frame` | (단색) | `#6b6d6f` | 0.5 |  |
| `W_plate` | (단색) | `#cfccc4` | 0.6 |  |
| `W_mailbox` | (단색) | `#7d7a75` | 0.5 |  |
| `W_lamp` | (단색) | `#e6e0cf` | 0.5 |  |
| `W_weep` | (단색) | `#494845` | 0.8 | 물빼기 구멍 |
| `W_stain` | (단색) | `#6d6b65` | 0.9 |  |
| `X_ishi_saku` | Stone_Surface | `#8e8a83` | 0.85 |  |
| `X_wood_rail` | Wood_Planks | `#6a5948` | 0.8 |  |
| `F_stone` | Stone_Surface | `#8b877f` | 0.85 |  |
| `F_hokora` | Wooden_Planks | `#6a5746` | 0.8 |  |
| `F_roof` | Roof_Tiles | `#4f545b` | 0.6 |  |
| `F_rock` | Stone_Surface | `#7f7b73` | 0.9 | 이유물 바위 |

### 집 벽

| 칸 | Fab 폴더 | 목표색 | 거칠기 | 메모 |
|---|---|---|---|---|
| `H_wall_mortar_a` | Cracked_Wall_Plaster | `#cdc6b6` | 0.9 | 밝은 미색 모르타르(가장 흔함) |
| `H_wall_mortar_b` | Stucco_Wall | `#bcab92` | 0.9 | 베이지 |
| `H_wall_mortar_c` | Stucco | `#a9a8a2` | 0.9 | 회색 모르타르 |
| `H_wall_siding_a` | Painted_Wooden_Planks | `#b6babb` | 0.85 | 옅은 회색 サイディング |
| `H_wall_siding_b` | Painted_Planks | `#c9b99c` | 0.85 | 베이지 サイディング |
| `H_wall_siding_c` | Plastered_Concrete_Wall | `#d4d1c8` | 0.85 | 흰 サイディング — 가장 밝은 벽(이보다 밝게 X) |
| `H_wall_siding_d` | Concrete_Wall | `#7c7a75` | 0.85 | 짙은 회색(새 집) |
| `H_wall_tile` | Tokyo_Wall_Tiles | `#a8957a` | 0.7 | 二丁掛 갈색 타일 |
| `H_wall_wood_a` | Wood_Planks | `#5d4c3e` | 0.8 | 下見板 |
| `H_wall_wood_b` | Wooden_Planks | `#4c4138` | 0.8 | 오래된 검은 판자 |
| `H_wall_wood_c` | Flaked_Wood_Planks | `#665343` | 0.85 |  |
| `H_wall_tin` | Corrugated_Metal_Sheet | `#7a7d7b` | 0.6 | トタン 벽(칠 바랜 회색) |

### 집 지붕

| 칸 | Fab 폴더 | 목표색 | 거칠기 | 메모 |
|---|---|---|---|---|
| `H_roof_kawara_a` | Roof_Tiles | `#4b5058` | 0.55 | いぶし銀 기와 |
| `H_roof_kawara_b` | Roof_Tiles | `#63666a` | 0.6 | 지금 DRESS 의 Red_Roof_Tiles(유럽 붉은 기와)는 일본과 안 맞음 → Roof_Tiles 를 다른 색으로 |
| `H_roof_slate_a` | Slate_Roof | `#3a3c40` | 0.7 | コロニアル 검정 |
| `H_roof_slate_b` | Slate_Roof_2 | `#4b443e` | 0.7 | コロニアル 갈색 |
| `H_roof_metal_brown` | Corrugated_Metal_Sheet | `#574339` | 0.5 | 칠한 함석(갈색). 녹 스캔(Rusty_)은 tin 만 |
| `H_roof_metal_blue` | Corrugated_Metal_Sheet | `#3d5670` | 0.5 | 파란 함석 — 지붕 5% 이하 |
| `H_roof_tin` | Rusty_Corrugated_Metal | `#664e44` | 0.6 | 녹슨 トタン |

### 집 부재

| 칸 | Fab 폴더 | 목표색 | 거칠기 | 메모 |
|---|---|---|---|---|
| `H_found` | Concrete_Wall | `#a3a19a` | 0.9 | 基礎 = 모르타르 刷毛引き(打放し 무늬 X). 비탈 집은 이 면이 벽보다 넓음(면적 1위) → 무늬 약하게, 밝게 |
| `H_parapet` | Concrete_Wall | `#a7a49d` | 0.9 |  |
| `H_door` | Wood_Planks | `#5b4c3f` | 0.7 |  |
| `H_trim` | (단색) | `#85827d` | 0.7 |  |
| `H_frame` | (단색) | `#b5b6b4` | 0.45 | 알루미늄 새시(은색) |
| `H_canopy` | (단색) | `#a8aaa9` | 0.5 |  |
| `H_soffit` | (단색) | `#c6c2b8` | 0.9 |  |
| `H_fascia` | (단색) | `#4f4c49` | 0.7 |  |
| `H_gutter` | (단색) | `#b8b5ac` | 0.5 | 베이지 PVC 물받이 |
| `H_shutter` | Corrugated_Metal_Sheet | `#9c9d99` | 0.55 |  |
| `H_rail` | (단색) | `#a3a5a5` | 0.5 |  |
| `H_grille` | (단색) | `#a8aaaa` | 0.5 |  |
| `H_plate` | (단색) | `#c8c3b7` | 0.7 |  |
| `H_meter` | (단색) | `#cdcbc4` | 0.5 |  |
| `H_ac` | (단색) | `#d9d8d2` | 0.5 | 실외기: 순백 금지 |
| `H_pole` | (단색) | `#c2c4c2` | 0.5 |  |
| `H_lamp` | (단색) | `#e9e3d0` | 0.4 |  |
| `H_glass` | (단색) | `#3f474d` | 0.08 | 유리는 어둡게 + 매끈(반사는 캡처) |

### 특수 건물

| 칸 | Fab 폴더 | 목표색 | 거칠기 | 메모 |
|---|---|---|---|---|
| `B_rc` | Concrete_Wall | `#a7a59e` | 0.9 |  |
| `B_mortar` | Stucco_Wall | `#c2bdb1` | 0.9 |  |
| `B_wood` | Wood_Planks | `#5d4c3e` | 0.8 |  |
| `B_wood_old` | Flaked_Wood_Planks | `#6a5747` | 0.85 |  |
| `B_bath` | Tokyo_Wall_Tiles | `#b8ac97` | 0.7 |  |
| `B_station` | Plastered_Concrete_Wall | `#b8b9b4` | 0.85 |  |
| `B_school` | Plastered_Concrete_Wall | `#cdc8bb` | 0.85 | 학교 = 옅은 미색 콘크리트 |
| `B_roof` | Roof_Tiles | `#4f545b` | 0.55 |  |
| `B_parapet` | Concrete_Wall | `#aaa79f` | 0.9 |  |
| `B_chimney` | Concrete_Wall | `#86695a` | 0.9 | 목욕탕 굴뚝(벽돌빛) |
| `B_kiso` | Concrete_Wall | `#9a9890` | 0.9 |  |
| `B_shutter` | Corrugated_Metal_Sheet | `#999b9b` | 0.55 |  |
| `B_house` | Plastered_Concrete_Wall | `#bfbab0` | 0.9 |  |
| `B_small` | Wood_Planks | `#6b5847` | 0.85 |  |
| `B_special` | Concrete_Wall | `#a5a39c` | 0.9 |  |
| `B_door` | (단색) | `#5b4c3f` | 0.7 |  |
| `B_frame` | (단색) | `#8f9192` | 0.45 |  |
| `B_canopy` | (단색) | `#a3a5a5` | 0.5 |  |
| `B_glass` | (단색) | `#3f474d` | 0.08 |  |
| `B_sign` | (단색) | `#dcd8ce` | 0.7 |  |
| `B_pipe` | (단색) | `#9c9e9e` | 0.5 |  |
| `B_band` | (단색) | `#b3afa6` | 0.85 |  |
| `B_tank` | (단색) | `#cdccc6` | 0.5 |  |
| `B_ac` | (단색) | `#d9d8d2` | 0.5 |  |
| `B_clock` | (단색) | `#e4e1d8` | 0.5 |  |

### 신사

| 칸 | Fab 폴더 | 목표색 | 거칠기 | 메모 |
|---|---|---|---|---|
| `S_gravel` | Gravel | `#a5a096` | 0.9 | 경내 흰 자갈도 순백 X |
| `S_pave` | Stone_Surface | `#8e8a82` | 0.85 |  |
| `S_ishigaki` | Mossy_Stone_Wall | `#79746a` | 0.9 |  |
| `S_stone` | Stone_Surface | `#8b877f` | 0.85 |  |
| `S_stone_dark` | Stone_Wall | `#6b6862` | 0.85 |  |
| `S_wood_old` | Flaked_Wood_Planks | `#5e5042` | 0.85 |  |
| `S_wood` | Wood_Planks | `#6f5e4b` | 0.8 |  |
| `S_kawara` | Roof_Tiles | `#4c5158` | 0.55 |  |
| `S_shu` | (단색) | `#b0432e` | 0.7 | 朱(주홍) — 마을에서 가장 센 색은 이것 하나 |
| `S_copper` | (단색) | `#5e897b` | 0.6 | 녹청 동판 |
| `S_white` | (단색) | `#dad6cb` | 0.8 |  |
| `S_gold` | (단색) | `#a68848` | 0.4 |  |
| `S_rope` | (단색) | `#c7bb93` | 0.9 |  |
| `S_black` | (단색) | `#2f2d2c` | 0.6 |  |
| `S_paper` | (단색) | `#eae7dd` | 0.9 |  |

### 배경(안개 속·단색)

| 칸 | Fab 폴더 | 목표색 | 거칠기 | 메모 |
|---|---|---|---|---|
| `BG_wall_a` | (단색) | `#c3beb2` | 0.9 |  |
| `BG_wall_b` | (단색) | `#bab0a0` | 0.9 |  |
| `BG_wall_c` | (단색) | `#adaaa1` | 0.9 |  |
| `BG_wall_d` | (단색) | `#8c7e6f` | 0.9 |  |
| `BG_wall_e` | (단색) | `#9a9a94` | 0.9 |  |
| `BG_band` | (단색) | `#a09c94` | 0.9 |  |
| `BG_win` | (단색) | `#41494f` | 0.3 |  |
| `BG_road` | (단색) | `#5c5b58` | 0.9 |  |
| `BG_ishigaki` | (단색) | `#7e796f` | 0.9 |  |
| `BG_roof_kawara` | (단색) | `#545960` | 0.6 |  |
| `BG_roof_gin` | (단색) | `#686c71` | 0.6 |  |
| `BG_roof_blue` | (단색) | `#4a6178` | 0.5 |  |
| `BG_roof_red` | (단색) | `#6e4a40` | 0.6 |  |
| `BG_roof_brown` | (단색) | `#5a473b` | 0.6 |  |
| `BG_roof_green` | (단색) | `#4f6157` | 0.6 |  |
| `LM_steel_red` | (단색) | `#9e412f` | 0.6 |  |
| `LM_steel_white` | (단색) | `#c7c5bf` | 0.6 |  |
| `LM_steel` | (단색) | `#7c7e7f` | 0.6 |  |
| `LM_concrete` | (단색) | `#a5a39c` | 0.9 |  |
| `LM_roof` | (단색) | `#4f545b` | 0.6 |  |
| `LM_bell` | (단색) | `#6c5a3a` | 0.5 |  |
| `LM_wire` | (단색) | `#2a2a2a` | 0.6 |  |

DRESS 와 다르게 제안한 것: `T_terrace` Concrete_Floor → Ground_Gravel(필지 단은 마사토·자갈), `H_roof_kawara_b` Red_Roof_Tiles(유럽 붉은 기와) → Roof_Tiles 회색, `H_roof_metal_brown`·`metal_blue` 녹 스캔 → Corrugated_Metal_Sheet(칠한 함석, 녹은 tin 만), `H_found` 打放し 무늬 → 모르타르(비탈 집은 기초 면적이 벽보다 넓음 — 집 메시 면적 1위).

## 4. 맥에서 넣는 순서

1. (PR 13 은 main 에 합쳐짐) 메시 다시 굽고 `reimport.py`(Full Precision UVs) → `ue_dress.py`(지금 그대로).
2. `python3 tools/ue/uemcp.py py tools/ue/live/surface_mats.py` — 처음엔 셰이더 컴파일로 몇 분. `Saved/surface_mats.txt` 의 `TileM(default)` 칸은 스캔 크기를 못 찾은 것 → 런처 스캔 페이지의 크기를 `mat_plan.json` 의 `scan_m` 에 `{"Concrete_Wall": 2.0}` 처럼 적고 다시.
3. **젖는 바닥**: 같은 PR 에서 `wet_mats.py` 의 `M_Wet` 에도 `TileM`·`Target`·`Balance`·`WorldProj`·큰 얼룩을 넣음. 계획표에 있는 칸은 칸마다 `MI_Wet_<칸>`(예: `asphalt` 와 `asphalt_old` 가 다른 색), 없는 칸은 예전 `MI_Wet_<폴더>`(Balance 0 = 스캔 그대로). **그래프가 바뀌어 처음 한 번 `WET_REBUILD=1 python3 tools/ue/uemcp.py py tools/ue/live/wet_mats.py`.** 순서: `surface_mats.py` → `wet_mats.py`(어느 쪽을 먼저 해도 칸이 겹치지 않음).
4. 확인 사진은 3곳만: 상점길 올려다보기(m02), +6 옹벽 뒷골목(m03), 지학실 창(m01). 셋 다 `tools/view10/shots_mats.json` 과 같은 자리 → 미리보기와 나란히 비교.
5. 몇 칸만 고칠 땐 `SURF_ONLY=H_wall_mortar_a,W_rc` + 색은 json 만 고치고 다시 실행(그래프 안 다시 만듦).

미리보기 다시 뽑기(클라우드):
```
python3 tools/view10/mat_tex.py /tmp/mats/tex
MATS_DIR=/tmp/mats/tex node tools/view10/render.js <glb 폴더> tools/view10/shots_mats.json <출력> "" 1600x900
```

## 5. 반대 의견

- **스캔 평균을 목표색으로 끌어오는 방식**은 스캔의 원래 색 느낌(이끼의 초록, 녹의 주황)을 약하게 함. Balance 0.85 라 15 % 는 남지만, 이끼 석축처럼 색 얼룩이 매력인 칸은 0.5~0.6 으로 낮추는 게 나을 수 있음(json 에 `"balance": 0.6`).
- 가장 작은 밉 = 평균색은 텍스처가 1K 전부 스트리밍됐다는 가정. slim(512) 해도 밉 끝은 같아 문제없지만, sRGB 평균이라 실제 평균보다 약간 어둡게 잡힘 → 결과가 계획보다 살짝 밝을 수 있음.
- 목표색은 **실제 일본 동네 사진 감각 + 규칙**으로 정한 것이지 측정값이 아님. 맥에서 처음 보면 전체가 칙칙하다고 느낄 수 있음 → 색 하나하나보다 노출·하늘빛(light.py)을 먼저 맞추는 게 순서.
- 창에서 내려다본 그림(m01)은 벽 비율 패치(6절) 뒤에도 차이가 크지 않음. 창에서 보이는 큰 면 상당수가 기초(H_found)·특수 건물 벽이라서 — 효과는 길 눈높이에서 더 큼.
- `wet_mats.py` 는 비 작업(PR 3·13) 파일인데 이번에 같이 고침. 맥에서 비 스레드가 같은 파일을 동시에 고치지 않게 PR 14 를 먼저 반영할 것.
- 벽 비율 패치(6절)는 뽑기 순서가 바뀌어 지붕·현관 차양 등 다른 무작위 선택도 함께 바뀜(결정적이라 매번 같음).

## 6. 집 벽 종류 비율(제안 — make_houses.py 는 맥 스레드 파일이라 패치로만)

지금 `make_houses.py` 는 묶음마다 벽 칸을 **고르게** 뽑음 → 121채 중 모르타르 59채(그중 베이지 `mortar_b` 30채), 흰 サイディング 5채. 밝은 미색~베이지가 반을 넘어 마을이 한 톤으로 보임.

패치 `docs/design/v10/patches/make_houses_wall_ratio.patch`(`git apply` 로 바로 적용, 16줄):
- 새 집(建売): 흰 サイディング 3.5 · 옅은 회색 2 · 베이지 1.8 · 미색 모르타르 1.5 · 갈색 타일 1 · 짙은 회색 0.8 · 베이지 모르타르 0.7.
- 옛 집: 미색 모르타르 2 · 회색 모르타르 1.5 · 베이지 1 · **위아래 다 검은 판자 1.2 · 바랜 판자 0.6 · トタン 0.7**(4채 중 1채쯤 짙은 집 — 밝은 집 사이 어두운 점이 리듬을 만듦).
- 결과(같은 지도, 묶음 90개): 새 집 묶음 = 흰 12·옅은 회색 10·베이지 13·짙은 회색 9·타일 4·모르타르 5, 옛 집 묶음 = 모르타르 25·검은 판자 6·바랜 판자 2·トタン 4.

적용(맥): `git apply docs/design/v10/patches/make_houses_wall_ratio.patch && python3 tools/ue/make_houses.py && REIMPORT=SM_Houses python3 tools/ue/uemcp.py py tools/ue/live/reimport.py`.
