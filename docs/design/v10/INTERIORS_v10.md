# 특별 건물 실내 v10 (엔진 상관없음)

회색 상자였던 특별 건물 16채를 **속이 빈 건물**(벽 두께·문 구멍·창·층 바닥·계단)로 바꾸고,
실내만 따로 `SM_Interiors.glb` 로 뽑는다. Godot(주 엔진)·다른 엔진 어디든 glb 그대로 넣으면 된다.

## 1. 다시 만들기(저장소 루트)

```sh
python3 tools/ue/interiors_spec.py                 # 방·칸막이·붙박이 표 → tools/ue/interiors_v10.json (JSON 은 손으로 고치지 말 것)
python3 tools/ue/make_meshes.py docs/design/v10/world_v10.json <출력 폴더>
#   → SM_Buildings.glb(겉 = 구멍 난 벽) + SM_Interiors.glb(실내) + interiors_out.json, 땅·길도 실내 자리를 비움
python3 tools/plan10/walk.py                       # 걷기 검사(실내 길 포함)
python3 tools/ue/draw_interiors.py                 # 층별 평면 단면 시트
```

결정적(같은 입력 → 같은 출력). 코드: `tools/ue/interior_geo.py`(만드는 쪽), `interiors_spec.py`(건물별 표).

## 2. 좌표·축

- 설계 m: x 동, y 북, z 위. glb 축은 glTF 표준(Y 위) — gx = x, gy = z, gz = −y.
- Godot 은 glTF 와 같은 오른손·Y 위 좌표라 그대로 맞는다(설계 북쪽 = Godot −Z). 마을 다른 glb(SM_Terrain 등)와 **같은 설정**으로 넣으면 서로 맞는다.
- 재질 칸 이름(I_*)이 그대로 Godot 재질 이름이 되므로, 가져오기 스크립트에서 이름표로 바꿔 끼우면 된다.

## 3. 무엇이 들어 있나

| 건물 | 방 | 비고 |
|---|---|---|
| T7 霧屋 | 2 | 반지하 중고 카메라·커피, 뒷문 = 暗渠 |
| T8 喫茶 夕凪 | 2 | 광장 1F → 안 계단 → 横丁 2F 뒷문 |
| T9 시오리 집(임시) | 4 | 土間 뚜껑문 = 지하 계단 |
| T1 朝霧湯 | 4 | 番台·욕실·뒤 복도·釜場 |
| T10 甘味処 | 3 | 2F 座敷, 2F 계단은 서쪽으로 비켜 굴과 안 겹침 |
| T11 下宿 | 6 | 物置 뚜껑문 → 학교 보일러실 |
| T2 아파트 | 2 | 공용 계단(관통) |
| T3 旅館 | 4 | 3층, 3F 잠김 |
| T4 古書·珈琲 | 2 | |
| H_PHOTO 사진관 | 3 | 가게·촬영실·2F 住居 |
| STATION 역 | 3 | 계단홀·자유통로·역무실(잠김) |
| 학교 特別棟·本館·管理棟·体育館·部室棟 | 70 | 계단 코어, 연결 다리 ①②③, 지하 보일러실 |
| 방공호(땅속) | 1 | 3×5 m, 철문 = 남쪽 벽 |

합계 방 106·칸막이 144, 실내 약 4.3만 삼각형(4.7 MB). 잠긴 방은 닫힌 문 판만 있다.

## 4. interiors_out.json (엔진에서 읽을 것)

- `rooms[]`: `bld, name, lv, z(바닥), rect[x0,y0,x1,y1], floor(재질 칸), quixel(검색어), light[r,g,b,루멘 정도], note`
  - `props` + `frame{center, theta, size}` = **소품 기준틀**. `assets/props_v10/props_v10.json` 의 `rooms`(jigaku 9×7.5, junbi 3.6×4.5, bunker 3×5)와 같은 뜻:
    원점 = 바닥 가운데, +y = 창 쪽, theta = 도. 소품을 이 틀에 놓으면 방에 딱 맞음.
    - 地学室: 가운데 (208.5, 59.05, 15.8), theta 0
    - 準備室(暗室): (201.6, 56.45, 15.8), theta 90, 지학실 서쪽 벽 문으로만 들어감, 벽 검정
    - 防空壕: (111.5, 148.7, 17.4), theta 0, 굴(SB_kura) 옆벽 철문
- `paths[]`: 실내 걷기 길(검사·길찾기용).
- `hatches[]`: 지하 계단 위 **뚜껑문**(T9·T10·T11·학교). glb 에서는 닫힌 판(`I_hatch`) → 엔진에서 여닫는 물체로 바꿈.
- `stats{}`: 건물별 층 높이·지붕·계단 수·벽 두께.

## 5. 재질 칸(glb 재질 이름) → 퀵셀(Megascans) 후보

| 칸 | 후보 |
|---|---|
| I_floor_wood / I_stair_wood | wooden floor, old wood planks |
| I_floor_school | linoleum / vinyl tile(Pタイル, 회녹색) |
| I_floor_tatami | tatami(없으면 straw mat + 초록 띠) |
| I_floor_tile / I_wall_tile / I_bath | small square ceramic tiles, blue mosaic(욕조) |
| I_floor_conc / I_wall_conc / I_stair_conc | concrete floor / wall / stairs |
| I_floor_terrazzo / I_stair_school | terrazzo |
| I_wall_plaster / I_wall_school | plaster, painted plaster(크림색) |
| I_wall_wood | wooden wall panels(板壁) |
| I_wall_dark / I_floor_dark | 단색 검정 무광(암실) |
| I_ceil | ceiling tiles, gypsum board |
| I_door / I_door_frame / I_hatch | 소품(문 모델)으로 교체 |
| I_shelf / I_counter / I_locker / I_boiler / I_stage / I_fixture | 블록아웃 상자 → 퀵셀 모델·소품으로 교체 |
| I_rail / I_reveal / I_sill / I_slab_edge / I_glass | 칠한 쇠, 벽 두께 면, 창턱, 바닥 판 끝, 유리 |

재질 이름만 맞추면 엔진 쪽 표 하나로 바꿔 끼울 수 있다. 바깥 면은 원래 건물 재질(B_*)을 그대로 쓴다.

## 6. 가볍게(8 GB 맥)

- 실내 전체가 4.3만 삼각형. 방마다 따로 켜고 끌 필요는 아직 없지만, 엔진에서 **건물 단위로 나눠 거리 따라 끄기**(오클루전·LOD)를 권함.
- 실내 빛은 `light` 값(방 하나에 하나)만. 그림자 끄는 걸 기본으로.

## 7. 남은 것

- 걷기 검사 문제 68 → 28. 실내·학교 길은 0. 남은 건 땅속 길(SB_cellar·SC_ust·SC_tunnel·U3b·SB_kura 끝)과
  비공식 지름길(INF·HID·ROJI·ROOF·M2_roof·R_roof·SC_climb·X4·L26)로, 실내 작업 전 main 에도 있던 것.
- `SD_window`(펜스 틈 → 학교로 넘어 들어가기): 1F 창은 뒤뜰에서 3 m 넘게 높아 못 넘음 → 特別棟 반지하 **보일러실 띠창 한 칸**을 열어 둠
  (창턱 6.35 = 뒤뜰 땅 6.0 + 한 걸음, 안쪽 창 밑 작업대 → 바닥 5.6 → 中央階段). 설계 `tools/plan10/zone.py` 에서 바깥 `SD_window` + 실내 `SD_window_in` 으로 나눔.
  표에 높이를 적은 문(`doors` 의 5번째 값)이 "넘어 들어가는 창"이 됨.
- 학교 띠창이 문(다리 입구) 위를 가로지르던 것: 문 자리에서 띠창·창턱·굽도리·층 띠를 끊음(구름다리① 본관 입구).
- (2026-12-10) 학교 `SCH:*` 길은 이제 world 자체가 복도·계단실·구름다리 따라 꺾인 길(`tools/plan10/school_routes.py`). 겉벽 문은 이 길이 지나는 자리에만 나고, 걷기 검사도 그대로 걸음(예전 `SCH_walk_toku`·`bridge1·2`(replaces) 는 뺌). 계단 자리·층 높이를 표에서 바꾸면 school_routes 도 같이.
- 미리보기: `/mnt/project-files/interiors/interiors_preview.jpg`(실내 빛 없이 찍어 천장이 어두움).
- (2026-12-10, 규모 고증) 학교를 학생 수에서 거꾸로 짬: 2026년 전교 약 290명(학년 3반), 건물은 1988년 정점(학년 4반 약 540명) 크기.
  문서 「朝霧高校 규모 고증」 https://claude.ai/artifact/1U3AWtKkpGNQwbQnffJym5 (일본 법·관행 숫자 표 포함).
  - 本館: 건물 깊이 14 → 11.6 m(zone.py y 24.4~36) + 남쪽 발코니 1.5 m(2F~4F). 층마다 西階段 | 교실 7.5 m | WC 男 2.0·女 2.6 m | 中央階段 | 교실 8 m × 2 | 教材室 | 東階段.
    교실 깊이 8.35, 복도 2.7. 칠판 = 서쪽(남쪽 창이 학생 왼쪽), 개인 사물함 3단 = 동쪽 벽, 책상 34석(5줄 × 7열).
  - 特別棟: 복도 4.75 → 2.7 m(YW 53.175), 양 끝 계단 진짜로, 층마다 WC(x 230~236), 이과 4실(化学·物理·生物·地学), 図書室 ↔ 司書室 크기 바로잡음.
  - 昇降口: 양면 下足箱 4줄 × 4 m(칸 25 cm × 6단, 768칸) + 簀の子 + 긴 우산꽂이 3 + 손님 슬리퍼 선반·분실물 상자.
  - 体育館: 작은 체육관 그대로(사용자 결정), 동쪽 끝에 男·女 更衣室(단층 2.8 m), 농구 백보드.
  - 붙박이 만드는 코드 `tools/ue/school_fit.py`. 학교 길 복도 줄 YT 51.8·YH 34.4(school_routes).
  - 걷기 검사(walk.py)는 이제 실내 계단(표 stairs) 둘레 삼각형도 읽음(전엔 world 길 둘레만 → 새 끝 계단이 가짜 낙차). 학교 문제 0.
  - 管理棟(교직원 30명): 층마다 동쪽 끝 WC(x 278~281.8), 1F 玄関(교직원 下足箱 48칸·簀の子·우산꽂이·슬리퍼 선반)·事務室 접수 창구·校長室(소파·歴代校長 액자),
    2F 職員室 島型 책상 4섬 32석 + 教頭 책상 + 予定黒板, 印刷室, 3F 放送室·会議室·進路指導室.
  - 部室棟: 1F 운동부 다섯 칸(野球·サッカー·陸上·バスケ·テニス, 철 사물함·긴 의자·공 바구니), 2F 写真部·天文部 + 빈 部室(옛 山岳部) + 文化祭 도구 창고.
  - 실내 삼각형 4.3만 → 약 10만(책상·칸막이). 맥 fps 확인 필요.
- 朝霧湯 T1 고증(2026-12-10): 동네 銭湯(하루 손님 약 60~80명, 쇼와 30년대 지은 작은 집 12 × 9.3 m).
  - 앞 玄関·下足場(나무 열쇠 신발장 5단 양쪽, 긴 의자) → 男·女 暖簾 두 문 → 가운데 番台(두 脱衣所를 다 보는 높이 1.15 m).
  - 脱衣所(女 서쪽·男 동쪽): 바깥벽 사물함 3단 + 앞벽 사물함, 긴 의자, 칸막이 쪽 洗面台·거울. 한쪽 약 30칸.
  - 유리 칸막이(y 104.68) 뒤 浴室: 뒷벽 따라 湯船(칸막이로 둘), 양벽 カラン 줄(받침·거울·꼭지·의자·대야) + 마지막 줄 가운데 섬, 뒷벽 위 큰 벽화(두 칸에 걸침, 칸막이는 2.4 m 까지만).
  - 뒤 釜場(장작·보일러)은 잠긴 직원 문(145.2)만. 붙박이 `school_fit.sento_side`.
