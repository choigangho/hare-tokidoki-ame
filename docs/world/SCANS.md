# 메가스캔 재질과 식물

사진으로 스캔한 재질과 식물을 구역에 입히는 공통 도구다(`game/world/Scans.gd`, `HareScans`).
팹 약관이 원본을 따로 나누는 것을 막으므로 그림과 모형은 저장소에 없다. 커밋, PR, 공개 링크에 올리지 않는다. 게임 화면을 찍은 그림은 올려도 된다.

## 파일 놓기

- 이미 바꾼 파일은 프로젝트 공유 폴더 `megascans/scans/`에 있다. 통째로 `game/assets/fab/scans/`에 복사한다. 이 폴더는 `.gitignore`에 들어 있다.
- 새로 더할 때는 `tools/fab/convert.py`의 표에 한 줄 적고 `python3 tools/fab/convert.py ~/hare-cache/FabLibrary`를 돌린다. 법선은 받은 방향 그대로 옮기고(`fern_old`와 `blue_corrugated`만 반대라 뒤집는다), 잎 둘레를 채우고, 모형을 미터 단위로 맞춘다. NumPy, Pillow, SciPy가 필요하다.
- 받은 묶음의 이름과 크기, 삼각형 수는 같은 폴더의 `scans.json`에 적힌다.

- 초록 방향이 헷갈리면 컬을 잰다. 바른 방향이면 법선에서 되짚은 가로 기울기와 세로 기울기가 서로 맞는다(2026-12-25에 받은 묶음 전체로 확인). 그 전에 바꾼 파일은 위아래가 뒤집혀 있으니 새로 받는다.

### 더한 재질 (2026-12-25)

| 이름 | 크기 | 모습 | 요철 |
| --- | --- | --- | --- |
| `rust_corrugated` | 2 | 붉은 녹과 은빛이 섞인 세로 골함석. 골 간격 약 10cm | 강함 |
| `plain_corrugated` | 2 | 회색 각골 철판, 세로 골 | 강함 |
| `rust_spots` | 1 | 때 탄 크림빛 철판에 녹 얼룩 | 약함 |
| `rust_metal` | 1.5 | 녹이 들뜬 철판, 남은 푸른 칠 | 강함 |
| `grey_planks`, `grey_knots` | 2 | 바랜 회갈색 세로 널 | 약함, 보통 |
| `cream_siding` | 2 | 칠한 가로 널 | 약함 |
| `block_wall` | 2 | 거친 시멘트 블록 | 강함 |
| `cut_stone_wall` | 2 | 네모난 청회색 돌담 | 강함 |
| `rubble_wall`, `moss_wall` | 2 | 이끼 낀 막돌담 | 매우 강함, 강함 |
| `stucco_ochre` | .42 | 황토색 흙벽, 짚 자국 | 강함 |
| `small_tile` | 2 | 회색 작은 타일 | 약함 |
| `dirt_gravel`, `dry_rubble` | 2, .83 | 마른 흙길, 깨진 돌 섞인 흙 | 강함 |

`concrete_wall`, `concrete_floor`, `cracked_plaster`, `granite`는 원본부터 거의 평평하다. 오돌토돌한 면이 필요하면 다른 재질과 섞는다.

### 2K로 받은 재질 (2026-12-25)

마을 전체 목록에 맞춰 받은 108가지다. 색과 법선은 2K, ORM은 1K다. 괄호 안 숫자는 한 장이 덮는 길이(m). 닮은 정도는 미리보기를 눈으로 견준 것이고 게임에 입혀 본 것은 아니다. 몇 가지만 다시 만들 때는 `--only 이름`을 붙인다.

| 순위 | 마을에서 쓰는 곳 | 재질 | 닮은 정도 | 쓸 때 볼 것 |
| --- | --- | --- | --- | --- |
| 1 | 낡은 아스팔트, 굵은 골재 | `asphalt`(2), `coarse_asphalt`(2) | 높음 | coarse_asphalt 는 잔금이 그물처럼 감 |
| 1 | 좁은 비탈 아스팔트 | `dark_asphalt`(2), `broken_asphalt`(2) | 보통 | broken_asphalt 는 구멍 난 자리에만 |
| 1 | 작은 네모 타일 골목(13cm쯤) | `small_paver`(2), `moss_paver`(1) | 높음 | moss_paver 는 이음매의 풀을 색으로 누름. 한 개를 13cm로 맞추려면 덮는 길이를 small_paver 1.4, moss_paver .55쯤으로 줄임 |
| 1 | 닳은 돌계단 | `step_granite`(2), `granite`(0.4) | 보통 | 한 덩어리 돌 겉면만. 모서리는 모형으로 |
| 1 | 줄눈 없는 막돌 석축 | `big_stone_wall`(2), `grey_stone_wall`(2) | 보통 | 돌이 비스듬하지 않음 |
| 1 | 허연 줄눈 석축 | `mortar_block_wall`(2), `mortar_stone_wall`(2), `pale_mortar_wall`(2) | 보통 | 줄눈은 있으나 원본보다 덜 흼 |
| 1 | 짙은 갈색 석축 | `dark_stone_wall`(2), `dark_moss_wall`(2), `worn_stone_wall`(2) | 높음 |  |
| 1 | 벗겨지고 덧바른 회벽 | `patched_plaster`(2), `peeling_plaster`(2), `dirty_plaster`(2), `dirty_plaster_dark`(2) | 높음 |  |
| 1 | 검게 그을린 판자 | `dark_planks`(2.5), `charred_planks`(2) | 보통 | 탄 나무는 무료가 없어 검게 바랜 널로 대신함 |
| 1 | 칠 벗겨진 가로판자 | `pale_paint_planks`(2), `peeling_planks`(2) | 높음 | peeling_planks 는 아래 절반이 세로 널 |
| 1 | 회청색 골함석에 녹점 | `slate_corrugated`(2), `blue_corrugated`(2) | 보통 | 녹점은 rust_spots 를 섞음 |
| 1 | 각골 함석 벽, 칠 바랜 것 | `red_cladding`(1), `seam_cladding`(1) | 높음 |  |
| 1 | 회색 물결 기와 | `grey_kawara`(1), `dark_kawara`(2), `moss_roof`(2), `leaf_roof`(2) | 보통 | 골 모양이 일본 기와와 다름. 모형 위에는 결만 약하게 |
| 2 | 갈색 오래된 널과 기둥 | `brown_planks`(2), `worn_planks`(2), `slate_planks`(2), `red_brown_planks`(2) | 높음 |  |
| 2 | 철길 자갈 | `ballast`(0.39) | 높음 | 한 장이 .39m 라 되풀이가 보일 수 있음 |
| 2 | 다듬은 큰 돌담 | `cut_moss_wall`(2), `cut_stone_wall`(2) | 보통 |  |
| 2 | 무늬 찍은 블록 | `split_block`(2) | 높음 |  |
| 2 | 유약 바른 색 기와 | `red_kawara`(1) | 보통 | 색은 게임에서 바꿈 |
| 2 | 철길 옆 풀비탈 | `bank_grass`(1), `dry_soil`(2) | 보통 | 위에 풀 모형이 더 필요 |
| 2 | 나무껍질 | `cherry_bark`(2), `pine_bark`(2), `spotted_bark`(2), `smooth_bark`(2), `furrow_bark`(2) | 보통 | 벚나무는 없어 자작나무로 대신함. 매끈한 회색은 spotted_bark, smooth_bark 는 이름과 달리 잔주름이 있음 |
| 2 | 흰 골함석에 녹물 | `white_corrugated`(2), `rust_panel`(2) | 높음 |  |
| 2 | 보도 네모 블록 | `pale_paver`(2), `pavement_slab`(2) | 높음 |  |
| 2 | 마사토 | `yard_grit`(2), `yard_sand`(2) | 보통 | 색을 누렇게 |
| 2 | 거친 뿜칠 콘크리트 비탈 | `rough_concrete`(0.42), `rough_concrete_dark`(0.42), `pitted_concrete`(2), `moss_grit`(0.39) | 높음 | 앞의 둘은 한 장이 .42m |
| 2 | 화강암 큰 보도판 | `granite_slab`(2), `dark_slab`(2), `pale_slab`(8) | 보통 | granite_slab 은 원본보다 푸름 |
| 2 | 거친 알갱이 회색 벽 | `pebbledash`(2), `pebbledash_dark`(2) | 높음 |  |
| 2 | 갈라진 흙벽 | `mud_wall`(1), `mud_plaster`(2) | 높음 |  |
| 2 | 홈 새긴 콘크리트 비탈길 | `groove_concrete`(2), `groove_block`(2) | 낮음 | 홈 사이가 50cm 안팎으로 넓음. 잔홈은 모형이나 셰이더로 |
| 3 | 나무 문살과 새 나무 | `clean_planks`(2), `cedar_planks`(2) | 보통 |  |
| 3 | 천막과 차양 천 | `canvas`(1), `burlap`(1) | 보통 | 색은 게임에서 |
| 3 | 돌조각 붙인 벽 | `stacked_stone`(1), `stacked_stone_fine`(2) | 높음 |  |
| 3 | 네모돌 포장 | `setts`(2), `small_setts`(4) | 높음 |  |
| 3 | 잔디밭 | `lawn`(1), `dry_lawn`(2) | 보통 |  |
| 3 | 방수포 | `tarp_blue`(2), `tarp_grey`(2), `tarp_green`(2) | 높음 |  |
| 3 | 판석 바닥 | `flagstone`(4), `dark_flag_wall`(2), `flag_wall`(2) | 높음 |  |
| 3 | 대발과 갈대발 | (없음) | - | 팹 무료 재질에 없음. 모형이나 그림으로 만들어야 함 |
| 1차 | 물때 흐른 옹벽 | `stain_wall`(2), `moss_stain_wall`(2), `moss_concrete`(2) | 높음 | stain_wall 은 요철이 약함 |
| 1차 | 검은 시멘트 계단, 금 간 길 | `worn_cement`(2) | 높음 |  |
| 1차 | 골재 드러난 시멘트 길 | `aggregate`(2) | 높음 |  |
| 1차 | 흩뿌린 모르타르 벽 | `spray_mortar`(0.37) | 높음 | 노란색이라 색을 눌러 씀. 한 장이 .37m |
| 1차 | 누런 석축 | `ochre_stone_wall`(2) | 높음 |  |
| 1차 | 크기가 제각각인 석축 | `round_stone_wall`(2) | 보통 |  |
| 1차 | 맨 화강암 바위 | `bare_rock`(2), `stained_rock`(2) | 높음 |  |
| 1차 | 온통 녹슨 골함석 | `red_corrugated`(2) | 높음 |  |
| 1차 | 갈색 골함석 | `dark_corrugated`(2) | 보통 | 색을 갈색으로 |
| 1차 | 셔터와 도장 철판 | `painted_metal`(1), `enamel_metal`(2), `garage_door`(2) | 보통 | Scratched Painted Metal 은 색과 요철 그림이 없는 묶음이라 이 셋으로 바꿈 |
| 1차 | 벗겨진 칠, 덧칠한 쇠 | `rust_paint`(1), `thick_paint`(2), `rust_streaks`(2), `rust_patches`(2) | 높음 |  |
| 1차 | 칠한 콘크리트 | `old_paint_wall`(2) | 높음 |  |
| 1차 | 붉은 칠 가로판자 | `old_siding`(2) | 높음 |  |
| 1차 | 긴 벽타일, 붉은 벽돌 | `long_tile`(2), `brick_tile`(2) | 높음 |  |
| 1차 | 무늬 강판 | `checker_plate`(1) | 높음 |  |
| 1차 | 텃밭 흙, 흙길 | `dirt_path`(2), `dry_soil`(2) | 보통 | 텃밭은 더 어둡게 |
| 더 | 벗겨진 판벽, 썩은 나무 | `peeling_panel`(1), `rotten_wood`(1) | 보통 |  |

## 식물은 원본부터 보기

사용자가 식물 종류가 원본과 맞는지 물었다(2026-12-24). 메가스캔 식물은 대부분 유럽에서 스캔한 것이라 그대로 심으면 일본 비탈이 아니게 된다.

1. 놓기 전에 그 지점의 원본 사진에서 나무와 풀을 하나씩 가려 적는다. 잎의 크기, 모이는 모양, 색, 키를 본다. 종을 확신할 수 없으면 "모름"이나 "추정"이라고 적는다.
2. 원본에 없는 식물은 심지 않는다. 모습이 뚜렷이 다른 유럽 종(딱총나무 elder, 빌베리 bilberry, 유럽 고사리 fern_lady·fern_beech·fern_old, 잉글리시 아이비 ivy)은 원본에 닮은 것이 있을 때만 잎 크기와 색을 맞춰 쓴다.
3. 맞는 것이 없으면 직접 만든 모형을 쓴다. 잔잎 상록 떨기, 둥근 떨기, 조릿대, 마른 대는 `HareBrush.scatter(self,"evergreen",자리들)`(`game/world/Brush.gd`)이고 파일이 없어도 선다. 나무는 `tools/trees`에 있다.
4. 메가스캔은 흙, 낙엽, 이끼, 돌, 시멘트 재질에 먼저 쓴다.

신사 뒷길(N022, 2022년 8월 사진)에서 견준 결과:

| 원본에 보이는 것 | 종 | 처음 놓은 것 | 지금 |
|---|---|---|---|
| 북쪽과 남쪽 끝의 짙은 잔잎 상록 떨기 | 모름(우바메가시 비슷) | 빌베리 | 직접 만든 잔잎 떨기 |
| 옹벽 위로 나온 둥근 떨기, 잎이 가지 끝에 모임 | 다정큼나무나 철쭉으로 추정 | 빌베리를 밝게 | 직접 만든 둥근 떨기 하나 |
| 가운데에 빽빽한 마른 대 | 가는 대나무류 | 마른 관목(dead_shrub) | 직접 만든 마른 대 |
| 남쪽과 벽 위로 숙인 길고 좁은 잎 | 조릿대나 해장죽 무리로 추정 | 없음 | 직접 만든 조릿대 |
| 뒤쪽 대숲 | 대나무 | 그려 둔 대나무 | 그대로 |
| 비탈의 마른 잎과 풀 | 댓잎, 볏과 풀 | 낙엽 재질, 들풀 | 그대로 |
| 벽 틈과 발치의 연두색 풀 | 모름 | 길가 풀(curb_weeds) | 그대로 |
| 없음 | | 고사리, 딱총나무 | 뺌 |

수국과 풀고사리는 이 원본 사진에 없다. 식재 생성기(`tools/world/shrine_back.py`)가 고루 뿌린 것이어서 2026-12-24에 뺐다.

### 꽃

**원본 사진에 꽃이 보이는 자리에만, 그 꽃을 본떠 심는다(2026-12-24 사용자 결정).** 사진에 없는 꽃은 심지 않는다. 사진마다 찍은 철이 달라도 보이는 대로 따른다.
동부 507지점 가운데 505지점(N119·N131 빠짐)의 사진을 색으로 추려 눈으로 확인한 꽃은 아래와 같다. 종류 이름은 사진을 보고 짐작한 것이다. 작거나 흐린 꽃은 빠졌을 수 있으니 구역을 손질할 때 사진을 한 번 더 본다.

| 지점 | 보이는 꽃 | 상태 |
| --- | --- | --- |
| N051 | 붉은 겹꽃이 덮인 수양복사, 건물 모서리의 분홍 꽃나무 | `peach` |
| N081, N091, N096 | 석축과 블록담을 덮은 보라 떨기, 크림빛·흰 소국 | `lantana`, `mum` |
| N050, N052, N053, N054 | 꽃밭의 낮은 분홍 꽃과 짙은 자주 꽃, 보라 무더기, 큰 나무 밑 붉은 꽃 | `carpet`, `aster` |
| N099 | 학교 철망 뒤의 진분홍 꽃 조금 | `camellia` 0 |
| N058 | 바위 뒤의 보랏빛 이삭 꽃 | `sage` |
| N024, N025 | 짙은 잎 속 진분홍 동백 몇 송이 | 아직(`camellia` 0) |
| N015 | 돌담 위 붉은·분홍 애기동백 울타리 | 아직(`camellia` 1) |
| N034, N035 | 텃밭의 막대에 묶은 노랑·흰·자주 국화, 낮은 연분홍·주황 국화 | `garden` |
| F085, F089, F097, F098 | 팔손이의 흰 꽃 | 아직 |
| F088, F123 | 덩굴 위 보라 꽃 한두 송이, 담 밑 분홍 꽃 한 포기 | 아직 |
| N004, F139, F140, F250 | 돌 위 화분의 노란 꽃, 돌부처 앞 꽃병, 가게 앞 선물 화분 | 아직 |
| F263 | 바닷가 동상 화단의 흰·노란 꽃 | 아직 |

모형은 `HareFlowers`(`game/world/Flowers.gd`)가 만든다. 잎과 꽃잎의 둘레, 잎맥은 `Flower.gdshader`가 그린다.

| 이름 | 꽃 | 놓는 자리 |
| --- | --- | --- |
| `hydrangea`, `clump`, `potted` | 수국 큰 포기, 화단용 작은 포기, 화분 | 화단, 담 밑, 문 앞 |
| `leafy` | 꽃 없는 넓은 톱니잎 떨기 | 사진에 잎만 보이는 화단 |
| `peach` | 수양복사. 0 붉은 꽃, 1 분홍 꽃 | 신사 마당 |
| `mum` | 늘어진 소국. 0 흰 꽃, 1 보라, 2 연분홍, 3 크림빛. 원점이 뿌리이고 +z 쪽으로 늘어진다 | 축대 돌 틈 |
| `lantana` | 보라 떨기. 너비 1.9m, 위아래로 .75m씩. 원점이 뿌리이고 +z 쪽이 앞이다 | 석축 머리 |
| `creeper` | 돌을 덮은 잔잎 덩굴. 너비와 높이 1m라 자리에 맞춰 늘인다. 원점은 가운데, 벽은 -z 쪽이다 | 석축, 담 |
| `carpet` | 지름 1m로 낮게 깔리는 꽃. 0 분홍, 1 짙은 자주, 2 넓은 잎 사이 붉은 꽃 | 꽃밭, 나무 밑 |
| `aster` | 보라 무더기. 높이 .6m | 꽃밭 뒤쪽 |
| `sage` | 보랏빛 이삭 꽃 떨기. 너비 1.1m, 높이 .95m | 화단 |
| `garden` | 막대에 묶어 키운 텃밭 국화. 0 노랑(1m), 1 꼭대기에 뭉친 흰 꽃(.9m), 2 자주(1m), 3 낮은 연분홍, 4 낮은 주황, 5 봉오리만 달린 초록 포기(1.2m) | 텃밭, 집 앞 |
| `camellia` | 동백 울타리. 너비 1.5m, 높이 1.35m. 0 꽃이 드문드문, 1 꽃이 많음 | 철망 뒤, 담 위 |
| `trumpet` | 능소화. 원점이 담 위 끝이고 +z 쪽으로 늘어진다. 너비 1.8m, 늘어짐 1.2m | 담 위 |
| `asagao` | 고리 받침을 세운 화분 나팔꽃. 높이 90cm | 문 앞, 창 밑 |

- 흩어진 자리는 `HareFlowers.scatter(부모, 이름, 자리들)`, 한 무더기는 `stand`로 심는다. 거리에 따라 세 단계로 바뀐다. 무더기는 6m 안쪽으로 나눠야 코앞에서 자세한 모형이 나온다.
- 식재 목록의 `ajisai`는 동부(`x`가 230 이상)에서 `leafy`로 심는다. 서부의 `ajisai`와 `bloom`, `HareBorder.build(true)`는 저절로 새 수국을 쓴다.

## 구역에서 쓰기

파일이 없는 사람과 깃허브 검사에서도 마을이 켜져야 한다. **원래 재질을 지우지 말고 `ready`가 거짓일 때 쓰게 남긴다.** 쓰는 이름을 한꺼번에 물어 반쪽만 바뀌지 않게 한다.

```gdscript
if HareScans.ready(["concrete_wall","mud_rocks","leaf_litter","forest_moss","wild_grass"]):
	# 재질 하나. UV는 미터, 숫자는 그림 한 장이 덮는 길이다.
	node.material_override = HareScans.skin("concrete_wall",2.,"b9b4a6")
	# 재질 넷을 섞은 면. 점의 색 r, g, b가 둘째, 셋째, 넷째 재질이 올라오는 정도다.
	var mat := HareScans.blend([["concrete_wall",2.,"b9b4a6"],["mud_rocks",1.3,"fdf8ee",.72,1.9],["leaf_litter",.62,"fffbdc",.42,3.],["forest_moss",1.4,"d8d4b0",.8,1.2]])
	HareScans.patch(self,"Bank",175,84,at,mat)
	# 식물. 12m보다 멀면 가벼운 모양으로 바뀌고 60m 밖에서는 그리지 않는다.
	HareScans.scatter(self,"wild_grass",spots,60.,12.,"d2cd9a")
else:
	old_wall()
```

- 젖음과 빛 계산은 공통 마감(`Finish.gd`)이 이어 붙인다. 잎은 스스로 계산하므로 마감이 건너뛴다.
- 낡은 시멘트는 `blend`가 돌려준 재질에 `set_shader_parameter`로 `chip`(떨어진 가장자리의 두께와 부스러기), `stain`(물때), `crack`(가는 금)을 0~1로 준다. 첫 재질에만 듣는다.
- 잔뜩 심는 떨기는 `scatter`의 `first`를 2로 주어 가벼운 모양부터 쓴다. 한 포기에 삼각형이 2만 개인 것도 있다.
- `scatter`는 걷는 판정을 만들지 않는다. 길을 막을 만한 바위는 구역에서 `Walk.gd`에 맞춘다.
- 메가스캔 색은 우리 사진보다 어둡고 푸르다. 색으로 누르고, `blend`에서는 넷째(진하기)와 다섯째(밝기) 숫자를 함께 써서 원본 거리 사진에 맞춘다. 예: `["leaf_litter",.62,"fffbdc",.42,3.]`.
- 비교할 때는 실행 인자 `--no-scans`로 끈다. 파일이 없는 컴퓨터와 같은 모습이 된다.
- 처음 쓴 곳은 신사 뒷길이다(`ShrineBack.gd`).

## 모형으로 만들 것과 재질을 입힐 것

2026-12-25 사용자 결정. 이미 원본과 닮게 만든 면은 그대로 두고, 입혀 본 스캔이 전보다 낫지 않으면 되돌린다.

- **모형으로 만든다**: 돌담·석축, 기와지붕, 계단과 디딤돌, 판자벽, 발, 철망, 난간. 틈과 그림자가 깊이로 생겨야 하는 것들이다. 돌담 무늬 스캔을 벽에 통째로 붙이지 않는다.
- **재질을 입힌다**: 콘크리트, 아스팔트, 녹슨 함석, 흙바닥처럼 표면만 거친 것.

신사 옆 텃밭 골목(N032~N035)에서 쓴 방법과 값이다. 그대로 가져다 써도 된다.

| 면 | 방법 | 값 |
| --- | --- | --- |
| 큰 화강암 석축 | `cut_stones()`(ShrineCorner.gd). `CarvedWall.ashlar`로 돌을 하나씩 깎고 겉면 결로만 `step_granite`를 쓴다 | 돌 .66×.44m, 틈 .005, 부풂 .04, `roundness` .42, `sway` (.16, 2.2). 결은 1.7m에 한 장, 색 (1.8, 1.86, 1.94) |
| 손으로 바른 시멘트 갓 | `cement_cap()`. 아랫선이 돌을 따라 들쭉날쭉하고 금과 녹물은 점 색으로 넣는다 | `aggregate`를 .75m로 줄이고 요철 .7. 표에 적힌 2m로 두면 구멍이 숭숭한 돌처럼 보인다 |
| 골판 울타리 | `wave_fence()`. 골 간격 6.4cm를 실제로 접는다. 반짝임이 골마다 갈라져 스캔 없이도 사진과 닮는다. 골이 화면에서 몇 픽셀보다 좁아지면 물결무늬가 어른거려 `FENCE_WAVE` 셰이더가 그만큼 골을 눕힌다. 그림자는 뒤의 납작한 판이 대신 드리운다 | 거칠기 .24, 2.5~7픽셀에서 눕힘 |
| 세로 골 함석벽 | `tin_cladding()`. 11cm마다 골을 1.6cm 세우고 칠한 쇠판 결만 입힌다 | `enamel_metal` 1.6m, 색 (.98, .72, .68). 골이 그려진 `red_cladding`은 몇 걸음만 떨어져도 밋밋해져 뺐다 |

- 결만 쓰는 스캔은 어두워서 1보다 큰 `albedo_color`로 끌어올리고, 돌마다의 색은 점 색에 둔다.
- 스캔의 이름을 잘못 적으면 `ready`가 조용히 거짓이 되어 그린 재질로 선다. 입힌 뒤 `--no-scans`와 견줘 정말 달라졌는지 본다.
- 사진 아래쪽의 긴 줄무늬와 흐린 자리는 카메라 발밑이 뭉개진 자국이다. 바닥 재질은 이웃 지점에서 비스듬히 본 사진으로 정한다.
