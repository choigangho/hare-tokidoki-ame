# 동쪽·북동쪽 지도 확장 뼈대 (삼층탑 둘레 · 케이블카 아래 역 · 상점가 동쪽)

[← 마을 안내](README.md)

기존 마을(`x <= 380, y <= 340`)의 땅·길·집·나무 자리를 전혀 건드리지 않고, `x 490~930, y 130~640` 범위(및 기존 마을 동쪽 끝 연결부)의 **뼈대**(1m/5m 땅 높이, 계단·비탈을 구분한 길, 실제 건물 윤곽 덩어리, 삼층탑 단순 덩어리)를 추가한 작업 기록이다. 세밀한 모형·재질·소품·조명은 추후 단계에서 다룬다.

## 1. 좌표계와 핵심 지점

기존 [coast_dem.py](../../tools/world/coast_dem.py)의 좌표 변환(`EPSG:4326 → EPSG:6671` 평면직각좌표 III계, `OX=94351.173`, `OY=-176436.495`)을 그대로 사용한다.

- 기준점 검증: 위도 `34.405046`, 경도 `133.193458` → 게임 `x = 48.515, y = -18.908` (기존 기준 `48.5, -18.9`)
- 기존 `tools/terrain/data/base_dem1.npz`와 겹치는 `x = 370~380, y = 100~340` 구간 표고 차이: **중앙값 `0.0000 m`, 최대 `0.0000 m`**

| 지점 (게임 내 실명 미사용) | 게임 좌표 (x, y) | 바닥 높이 (1m DEM) | 근거 |
| --- | --- | --- | --- |
| 기존 상점가 동쪽 이음 | `388.5, 118.2` | `3.96 m` | 기존 `walk.bin` 및 OSM `way 465927337` |
| 기존 철길 큰길 동쪽 이음 | `401.5, 163.5` | `5.23 m` | 기존 `walk.bin` 및 `rail_east.py` 중심선 |
| 철길 보행 육교 | `470.6~498.6, 198.0~214.6` | 남 `5.2 m` / 북 `6.8 m` / 상판 `11.1 m`(투영 보정) | OSM `way 307662540/307662547/307662531/680062757` |
| 철길 지하도 | `639.3~648.0, 312.2~326.4` | 남 `6.5 m` / 중앙 `6.1 m`(추정) / 북 `8.4 m` | OSM `way 679798425` (`layer=-1`) |
| 석단 아래 철길 건널목 | `730.4, 429.7` | `9.76 m` | OSM node `6939231460` + GSI `experimental_rdcl` `石段` |
| 삼층탑 (`EPL_PAGODA`) | `628.29, 544.34` | `42.25 m` (범위 `41.80~42.63 m`) | OSM `way 680068764` + GSI `BldA` + 1m DEM + 투영 계측 보정 |
| 케이블카 아래 역 (`EPL_ROPEWAY_LOWER`) | `785.23, 612.14` | `6.97 m` (높이 `10.0 m`) | OSM `way 307858870` + 1m DEM + 정면 3층 구조 확인 |
| 철도 고가 하부 통과 도로 | `825.0~852.2, 618.0~620.0` | 도로 `5.85~6.35 m` / 고가 `10.65 m` (여유 `~3.6 m`, 현장 표지 `3.5 m`) | GSI `experimental_railcl` (`橋・高架`) + 1m DEM |
| 상점가 동쪽 끝 | `895.4, 563.2` | `4.52 m` | OSM `node 1374380454` (`way 123167178`) + 1m DEM |

## 2. 파일 구성과 기존 구역 보존

### 새로 만든 파일
- [tools/world/east_pagoda_fetch.py](../../tools/world/east_pagoda_fetch.py): 공개 자료(국토지리원 + OSM) 수집 및 비식별화 번들 생성기
- `tools/world/data/east_pagoda/dem.npz`, `features.json`: 오프라인 굽기용 1m/5m DEM과 도로·철도·건물 윤곽 번들(모든 실제 절·가게 이름 제거)
- [tools/world/east_pagoda.py](../../tools/world/east_pagoda.py): 48m 셀 뼈대 메시(`EastPagoda.glb`), 12.5cm 보행 격자(`east_pagoda_walk.bin`), 메타·루프 경로(`east_pagoda_meta.json`) 생성 및 자동 연결성 검증
- [game/world/districts/east/EastPagoda.gd](../../game/world/districts/east/EastPagoda.gd): `EastPagoda.glb` 로더(기존 CC0 텍스처 재사용, 기존 `contact.bin` 경계 번짐 회피)
- [game/world/districts/east/EastPagodaWalk.gd](../../game/world/districts/east/EastPagodaWalk.gd): `east_pagoda_walk.bin` 조회 및 2층 보행 육교 상판 높이 처리
- [game/tests/CheckEastPagoda.gd](../../game/tests/CheckEastPagoda.gd): 기존 마을에서 출발해 한 바퀴(정·역방향) + 육교·지하도·큰길 이음 보행 검사

### 공용 파일 최소 연결
- [tools/world/bake.py](../../tools/world/bake.py): 기존 산출물(`trees.json`, `walk.bin`, `Land/Roads/Homes.glb` 등) 생성이 모두 끝난 뒤 `east_pagoda.bake()` 호출 및 산출물 복사 연결
- [tools/world/coast.py](../../tools/world/coast.py): `EastPagoda` 내부의 10m 원경 지형과 원경 건물 제외(건물 난수 추첨 이후 `near` 마스크에만 추가해 기존 원경 건물·`west_trees.json` 변동 없음)
- [tools/build/portable.py](../../tools/build/portable.py): 새 생성물 3종 추가
- [game/world/Districts.gd](../../game/world/Districts.gd): `EastPagoda.glb` 연결(2줄)
- [game/player/Walk.gd](../../game/player/Walk.gd): 기존 `walk.bin` 바깥에서만 `EastPagodaWalk` 조회 및 육교 `floor_for()` 연결(6줄)
- [game/tests/CheckRoute.gd](../../game/tests/CheckRoute.gd): `--districts` 검사 끝에 `CheckEastPagoda.verify(self)` 연결(2줄)

## 3. 자료 출처와 라이선스

| 자료 | 출처 | 라이선스 | 용도 |
| --- | --- | --- | --- |
| `dem1a_png` (z17, 1m 항공 라이다) | 일본 국토지리원(GSI) 지리원 타일 | 정부표준이용약관 제2.0판 (CC BY 4.0 호환) | 땅 높이 주자료 (수집 영역의 86.15%) |
| `dem5a_png` (z15, 5m) | 일본 국토지리원(GSI) 지리원 타일 | 정부표준이용약관 제2.0판 (CC BY 4.0 호환) | 1m DEM 공백 보완 (0.11%, 나머지 13.75%는 수면) |
| `experimental_bvmap` / `optimal_bvmap-v1` (z16) | 일본 국토지리원(GSI) 벡터 타일 | 정부표준이용약관 제2.0판 (CC BY 4.0 호환) | 건물 윤곽(`ftCode` 3101/3102), 도로 폭 등급(`rnkWidth`/`vt_rnkwidth`) |
| `experimental_rdcl` / `experimental_railcl` (z16) | 일본 국토지리원(GSI) GeoJSON 타일 | 정부표준이용약관 제2.0판 (CC BY 4.0 호환) | 석단 계단(`石段`), 철도 중심선·고가(`橋・高架`)·삭도(`索道`) |
| OpenStreetMap API 0.6 | OpenStreetMap | `© OpenStreetMap contributors`, ODbL 1.0 | 보행로·계단·상점가·육교·지하도·건널목 연결망, 건물 층수(`building:levels`), 탑·역 윤곽 |

- `docs/world/PHOTO_METHOD.md` 방식의 투영 계측(로컬 비공개 참조만 사용)으로 삼층탑 비례·색·기단, 케이블카 아래 역 높이, 철길 육교 높이·폭, 철도 고가 여유 높이(`3.5 m` 표지), 상점가 2~3층 연립 규모 및 석단/비탈 구분을 교차 검증했다.
- 원본 거리 사진, 비교 이미지, Google 3D/이미지 자료는 저장소와 PR에 일체 포함하지 않는다.
- 게임 데이터와 코드에는 실제 사찰명·가게 상호를 기록하지 않았다.

## 4. 추정한 곳 목록

공개 지리 자료(DEM·2D 윤곽·도로망)에 직접 수치가 없어 추정(또는 투영 계측으로 근사 보정)한 항목은 아래와 같다.

1. **삼층탑 수직 덩어리 비례 (`EPL_PAGODA`)**: 평면 위치(`628.29, 544.34`), 바닥 높이(`42.25 m`), 밑면 윤곽(`11.54 × 10.63 m`), 방위(`-13.6°`)는 OSM `way 680068764`·GSI `BldA`·1m DEM 기준. 화강석 기단(`+0.90 m`), 어두운 고목 목부(`1F 2.60 m / 2F 1.90 m / 3F 1.75 m`), 암회색 모임지붕(`2.50 / 2.10 / 2.35 m`), 상륜(`6.0 m`, 총고 약 `20.1 m`)은 `PHOTO_METHOD.md` 투영 계측(`D = 16.05 m`) 기반 단순 뼈대 근사이다(세부 처마 곡선·공포 생략).
2. **삼층탑 앞 평탄 마당 및 진입 계단 연결**: 탑 주변 `4.6 m` 둘레의 평탄 마당(`z = 42.27 m`)과 인근 실측 길(OSM `way 665815456`, `683812575`, `403817509`)을 잇는 짧은 계단/경사로 6구간은 보행 연결을 위한 추정이다.
3. **케이블카 아래 역 높이 및 앞 광장 (`EPL_ROPEWAY_LOWER`)**: 평면 윤곽은 OSM `way 307858870` 기준이며, 정면 3층 승강장 규모를 반영한 총 높이(`10.0 m`)와 역 동·남쪽 진입 광장 윤곽은 근사 추정이다.
4. **일반 건물 높이·지붕 경사**: OSM `building:levels`가 있는 9동은 `층수 × 3.0 m + 0.5 m`(층고 3.0m 추정). 상점가 양옆(`<= 7.5 m`) 연립 필지는 전 구간 2~3층 상가임을 확인해 `6.6 m`(90㎡ 이하) / `9.0 m`(초과 또는 견고 건물)로 추정했고, 그 외 주택·비탈 건물은 GSI 분류로 추정했다(`ftCode=3102`: >120㎡ `9.5 m` / 이하 `6.8 m`, `ftCode=3101`: >45㎡ `5.8 m` / 이하 `3.4 m`, 지붕 솟음 최대 `1.4 m`).
5. **보행로·상점가·계단 폭**: OSM `width` 태그가 없는 보행 구간은 유형별 기본 폭으로 추정했다(상점가 `5.4 m`, 계단 `2.0 m`, 골목·보행로 `1.8~1.9 m`). 차량 도로는 GSI `rnkWidth`/`vt_rnkwidth` 등급의 중앙값을 사용했다. 참고: 상점가(`x 390~895`) 전 구간에는 실제 아케이드 지붕이 덮여 있으나 이번 뼈대 단계에서는 지붕 모형을 생략했다.
6. **급경사 보행로의 자동 계단 승격**: OSM/GSI에서 계단(`steps`/`石段`)으로 따로 표시되지 않았으나 1m DEM 종단 경사가 `22%`를 넘는 보행 골목 135구간은 실제 비탈 계단 및 보행 단차 제한(30cm 이하)을 지키기 위해 단높이 `<= 17.5 cm` 계단으로 추정 생성했다.
7. **철길 보행 육교의 수직 치수 (`x 470.6~498.6, y 198.0~214.6`)**: 평면 경로는 OSM `way 307662540/307662547/307662531/680062757` 기준이며, 투영 계측으로 상판 높이(`11.10 m`), 폭(`2.1 m`), 교각 3개와 연회청색 톤을 근사했다.
8. **철길 지하도의 내부 바닥·슬래브 높이 (`x 639.3~648.0, y 312.2~326.4`)**: 평면은 OSM `way 679798425` 기준이며, 선로 아래 평탄 박스 통로 바닥(`6.1 m`)·북쪽 오름 계단·상부 철도 슬래브(`9.2 m`)는 추정이다.
9. **철도 고가 하부 도로 높이 및 고가 두께 (`x 825~852, y 618~620`)**: 1m DEM에는 고가 상판(`10.65~10.85 m`)이 기록돼 있어, 하부 통과 도로는 양쪽 지면(`5.85 m` ↔ `6.35 m`) 사이를 선형 보간해 굴착했고 고가 상판(`z = 10.65 m`, 두께 `0.95 m`, 여유 `~3.6 m` — 현장 `3.5 m` 표지와 10cm 내 일치)과 양쪽 석축 교대를 근사로 세웠다.
10. **기존 `rail_east.py` 동쪽 끝 연결 경사로 (`x 502.5 → 542`)**: 기존 `Roads.glb`를 수정하지 않고 철길 앞 큰길 동쪽 끝(`z = 9.25 m`)과 실지형 1m DEM 도로(`z = 5.5 m`)를 잇기 위해 `502.5~542 m` 구간에 약 `8.5%` 연결 경사로를 추정으로 두었다(실제 도로는 평탄한 2차선 도로).

## 5. 전후 화면과 검증 결과

### 위에서 본 전후 비교 (순수 게임 렌더)
![위에서 본 전후 비교](east_pagoda/top_before_after.jpg)
![동쪽 조감 전후 비교](east_pagoda/oblique_before_after.jpg)

### 탑 앞 · 상점가 · 케이블카 아래 역 눈높이 (순수 게임 렌더)
![삼층탑 눈높이](east_pagoda/eye_pagoda.jpg)
![상점가·로프웨이·고가 하부 눈높이](east_pagoda/eye_arcade_ropeway.jpg)

### 검증 요약
- **기존 구역 무변경 (SHA-256 전후 대조, `bake.py --again` 기준)**:
  - `game/generated/trees.json`: `bbb808b0c421a7486f765b9a410c30469c473421c7d175e9261625b5648d6f7b` (**0바이트 변동**)
  - `game/generated/walk.bin`: `16c22b759b6f16c33825d98f1f87e48df0e8ca26265ce89d369c850ce13437c6` (**0바이트 변동**)
  - `game/generated/Land.glb`: `e59bd68b97bb6779b7aad95212edab78da616764818e955341b38d6e4c6c2473` (**0바이트 변동**)
  - `game/generated/Roads.glb`: `18b8f6477d7031c462efc42ebc7a8afe1f0756475396830c089a0886a49df090` (**0바이트 변동**)
  - `game/generated/Homes.glb`: `2abf3a63e3ad6929c007d2a11cee7a3584b40d64e4483bdf9edd0b3e33f41424` (**0바이트 변동**)
- **동쪽 한 바퀴 보행 검사 (`CheckEastPagoda.gd`)**:
  - 동쪽 한 바퀴 정방향·역방향(2,292점, 약 2.21 km, 최대 단차 `0.260 m`) 통과
  - 철길 육교 왕복(최대 단차 `0.289 m`), 철길 지하도(`0.190 m`), 철길 큰길 동쪽 이음(`0.020 m`) 통과
- **기존 검사 일체 통과**: `check.py --full`, `godot --import`, `CheckStair.gd`, `CheckRoom.gd`, `CheckSound.gd`, `CheckShader.gd`, `CheckRoute.gd -- --districts` (기존 구역 + `CheckEastPagoda.verify` + 명명 경로 16종 `RIKKYO`~`QUAY`) 오류 0건.

