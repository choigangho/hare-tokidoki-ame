# v10 경치(景色) 다듬기 — 2026-12-09

목표: 지학실 창·특별동 옥상·참배 돌계단·신사에서 보는 마을이 **그림이 되게**. 캡슐(「창 너머 여우비」, docs/ui/UI_v10.md) 바탕 사진도 여기서 나옴.
사진 `scenery_v10.jpg`(핵심 시점 6장, 클라우드 미리보기 — 재질은 블록아웃 단색, 빛·재질은 맥 언리얼에서).

## 0. 고치기 전 문제(첫 사진)

- 마을이 **허공에 뜬 섬**: 경계 + 8 m 밖이 비어 하늘·회색 바닥만 보임. 신사 뒤도 빈 비탈.
- 신사 경내가 **그냥 0.55 m/m 비탈**(拝殿 자리 +37 m), 건물·도리이 없음. 시선 끝(도리이)에 아무것도 없음.
- 마을 안 나무 거의 없음 → 회색·베이지 상자만. 랜드마크는 목욕탕 굴뚝 하나.
- 지붕 색이 연해서 층층이 쌓인 비탈 느낌이 약함.

## 1. 한 것

| 무엇 | 파일 | 내용 |
|---|---|---|
| 경내 깎기 | `tools/plan10/shrine.py`, `grade.py`(height_grid 끝 3줄) | 下の段 +31 m(44×20 m: 拝殿·手水舎·社務所·神楽殿·末社·御神木) + 4 m 석축 위 上の段 +35 m(本殿·玉垣). 그 밖은 1:1 法面으로 자연 땅에 이음. 단 안에 남던 길 옆 옹벽 5개 지움. **world_v10.json 은 안 바뀜**(make_meshes 의 SM_Terrain·SM_Walls 만 바뀜) |
| 먼 땅 `SM_FarLand` | `tools/ue/make_scenery.py` 1절 | 경계 밖 → 약 2 km 까지 땅(가까이 4 m, 멀수록 성긴 격자, 5.8만 삼각형). 북쪽 뒷산 마루 +60~100 m(안부로 갈라짐), 남쪽 구릉, 동·서 골짜기 끝은 논. 덮개 = 삼나무 조림지·잡목·대숲·논(물 댄 논 포함)·밭 조각. 숲은 수관 높이만큼 우툴두툴. 먼 능선 2겹(1.7 km, 3.4 km) — 남동(불꽃 방향)·동서 골짜기 입구는 낮게 |
| 겉껍데기 집 `SM_BgShells` | 2절 | **2차: world 의 play:false 181채(옛 계획의 반듯한 줄)는 안 씀.** 범위 밖 땅의 등고선(북 +2.5~+27 m 8줄, 남 3줄)을 따라 골목 20줄을 내고, 그 양옆에 집 192채를 다시 뿌림 — 작은 마을(集落) 덩어리 ↔ 밭·풀·숲 빈터, 범위에서 멀수록 성기게(250 m 밖 0). 위쪽 집은 석축 단 위, 20 % 는 박공을 길 쪽으로, ±7° 비틀림. 집 둘레는 흙, 나머지는 밭·풀·논. 벽 + 지붕 5종 + 층 띠·창 줄만, 골목 띠 포함 1만 삼각형 |
| 신사 `SM_Shrine` | 3절 | 拝殿(入母屋·向拝·賽銭箱·注連縄), 本殿 + 주홍 玉垣, 手水舎, 社務所, 神楽殿, 末社 둘, **二の鳥居(주홍, 옥상 시선 끝)·一の鳥居(돌)**, 석등 10, 狛犬, 자갈 마당, 참도 포석, 上の段 석축·돌계단, 御神木 금줄·紙垂 |
| 랜드마크 `SM_Landmarks` | 4절 | **火の見櫓**(13 m, 半鐘·고깔 지붕, 消防団 창고 — L12 아래 빈 마당 자동 선택), **給水塔**(동쪽 언덕 하늘선), **송전 철탑 4기 + 전선**(북쪽 능선 너머) |
| 나무 | 5절, `scenery.json` | 약 1,600그루. 鎮守の森(늙은 삼나무 24~34 m·녹나무, 짙은 색), **御神木 녹나무 27 m**, 뒷산 조림 띠, 경내 法面 관목(맨땅 덮기), 배경 마을 뜰 나무, **범위 안 뜰·단·돌계단 녹지(벚나무 줄)·개울 둑(버드나무)·철도 비탈(대숲)** 약 200그루 — 길 가장자리·집에서 띄움 |
| 미리보기 | `tools/view10/` | 헤드리스 크로미움 + three.js 로 glb 를 그림(에디터 없이 1장 1~4초). 안개(선형, 300 m 13 %)·먼 능선은 안개 대신 미리 푸르게. `PROPS_DIR` 로 소품 스레드 전봇대·전선도 같이 |

**2차(같은 날)**: 3층 지학실 창(208.5, 62.4, 17.3)에서도 二の鳥居 윗부분이 보이게 — `world.py` 의 시선 높이 제한(apply_sightline_cap)에 창 눈을 더해 world_v10.json 을 다시 뽑음: **H035·H055·H078 이 2층 → 1층**(P010 지붕 0.4 m 낮춤). 같이 바뀐 것: 숨은 공터 HID00·02·03·04 의 보상 문구 순서(자동 고름, 스토리에서 안 씀). 시선 축(옥상·창)을 가리는 나무는 안 심음. 二の鳥居 6.4 m·폭 4.8 m 로 조금 키움.
가려지는 것: 경내 쪽 소품 스레드 전봇대 1개가 이 축 위에 있음(3절).

다시 만들기(저장소 루트):
```
python3 tools/ue/make_meshes.py                     # SM_Terrain·SM_Walls 등(경내 깎기 반영) + height.npy
python3 tools/ue/make_scenery.py                    # SM_FarLand·SM_BgShells·SM_BgTrees·SM_Shrine·SM_Landmarks + scenery.json (11초)
npm i --prefix /tmp/three three@0.170               # 미리보기 한 번만
PROPS_DIR=assets/props_v10 node tools/view10/render.js ue/Asagiri/Import tools/view10/shots_scenery.json /tmp/shots
```

## 2. 맥에 넣는 순서(에디터 스레드, 한 번에)

1. `python3 tools/ue/make_meshes.py && python3 tools/ue/make_houses.py && python3 tools/ue/make_scenery.py` (맥에서, 같은 Import 폴더. make_houses 는 world 가 바뀌어 집 3채 층수가 줄어서)
2. `REIMPORT="SM_Terrain,SM_Walls,SM_Houses,SM_FarLand,SM_BgShells,SM_BgTrees,SM_Shrine,SM_Landmarks" python3 tools/ue/uemcp.py py tools/ue/live/reimport.py`
   - 나니트 끔(reimport.py 가 지형 빼고 끔). **SM_FarLand·SM_BgShells·SM_BgTrees·SM_Landmarks 는 충돌 끔·그림자 드리우기 끔**(멀고 걸을 수 없음). SM_Shrine 은 충돌 켬.
   - `SM_PlayTrees_preview.glb` 는 **가져오지 말 것**(미리보기용 덩어리).
3. 재질(ue_dress 의 DRESS 표에 칸 추가 — 맥 스레드 파일이라 제안만):
   - `BG_*` 먼 땅: 숲 조각은 퀵셀 숲 바닥/이끼 표면을 **아주 크게 타일**(20~40 m) + 색 곱하기, 논은 젖은 흙 + 물(약간 반사), 겉껍데기 집 벽·지붕은 기존 H_ 재질 재사용(1K).
   - `BG_range_1/2` 먼 능선: **Unlit, 단색 #9EABB3 / #B4BFC5, 안개 안 받음**(미리보기와 같음) — 안개 먹으면 하얗게 묻힘(BACKDROP 5절 위험과 같은 문제).
   - `S_*` 신사: S_shu 주홍 칠 나무, S_copper 녹청 동판 지붕, S_wood/S_wood_old 노송나무, S_ishigaki 퀵셀 돌담, S_gravel 자갈, S_stone 화강암.
   - `T_*` 나무 잎 덩어리(SM_BgTrees): 잎 카드 재질(Masked) 대신 **단색 + 노멀 잡음**으로 시작 → 먼 숲은 그걸로 충분. 가까운 건 아래 4.
   - `LM_*`: 붉은·흰 칠 쇠, 콘크리트.
4. 범위 안 나무(scenery.json `zone: "play"`, 약 200그루): `live/megatree.py` 카드 나무·Fab 식물로. 종류 → 메가플랜트 대응: sakura→Yoshino_Cherry, sugi/hinoki→Japanese_Cypress 계열, kusu/keyaki/zouki→활엽 큰 나무, kaki·ume·momiji→작은 활엽, matsu→소나무, bamboo→대나무, shrub→Boxwood/Hydrangea/Elderberry(이미 흩뿌리기 종류에 있음). **御神木(TR 태그 御神木)** 은 가장 큰 카드 나무 1그루 + 금줄은 SM_Shrine 에 있음.
5. 안개·하늘(light.py, 맥 스레드): ExponentialHeightFog 를 **조금 진하게**(지금 0.008 근처면 1 km 가 거의 흰색 → 먼 능선은 위 3처럼 안개 제외로), 안개색 #C6CED2 쪽, 높이 감쇠로 골짜기 바닥에 엷은 안개 층. 비 갠 흐린 하늘(위 #8AA0B4 → 지평선 #D3D9DA).
6. 확인 샷: `tools/view10/shots_scenery.json` 과 같은 6곳을 `tools/ue/shots.json` 에 추가(좌표 그대로 — eye/at 은 설계 m). fps 는 원경 켜기/끄기로 `stat unit` 비교.

예산: 원경(FarLand 5.8만 + Shells 0.7만 + BgTrees 14만 + Landmarks 0.9만) — **BgTrees 가 무거움**. fps 가 떨어지면 BgTrees 를 scenery.json 자리로 **인스턴스(HISM) 나무 몇 종**으로 바꾸는 게 첫 수(같은 덩어리 수백 번 → 그리기 몇 번).

## 3. 다른 스레드에 넘길 것(내가 안 고친 파일)

- **make_houses.py(맥 스레드)** — 지붕 색 리듬 제안. 미리보기에선 `view.html` 의 `ROOF` 표로 이렇게 바꿔 그림(`roofs=0` 이면 원래 색):
  H_roof_kawara_a #3B4048(이부시 기와 짙은 은회색), kawara_b #585C62, metal_brown #5B3B2E, metal_blue #33506B, slate_a #34373B, slate_b #4A423C, tin #7A4433(녹슨 함석 적갈색).
  섞는 비율은 **아래 동네(개울·旧街道 쪽 옛 집) = 기와 6 : 함석 적갈 3 : 파랑 1**, **위 단(+17~+26 새 집) = 슬레이트·갈색 금속 7 : 기와 3** → 비탈 위아래로 색 띠가 생겨 층이 읽힘. 파란 함석은 전체 5 % 이하(튀는 점으로만).
- **소품 스레드(PR 6)** — 경내(下の段 안)에 전봇대 1개, 二の鳥居 바로 옆에 전봇대가 섬. 일본 신사는 경내에 전봇대를 두지 않고 참도 밖 길로 돌림 → 경내 단(`shrine.TERR`) 밖으로 옮길 것. 깎은 땅 높이가 바뀌었으니 경내 근처 소품은 높이 다시 맞춤.
- **지형 스레드** — `grade.py` 의 height_grid 끝에 `shrine.carve` 3줄만 넣음. 옹벽 다듬는 중이면 합칠 때 그 3줄만 지키면 됨.

## 4. 반대 의견·위험

- 미리보기는 단색 블록아웃이라 **언리얼에서 재질·빛이 들어가면 인상이 꽤 달라짐**. 특히 나무 덩어리는 가까이서 장난감처럼 보임 → 범위 안 나무는 반드시 카드 나무·Fab 로 바꿔야 함.
- 뒷산이 경계 바로 뒤에서 높아(+60~100 m) 창 밖이 "산에 둘러싸인 골짜기"가 됨. 탁 트인 느낌을 원하면 북쪽 마루를 더 낮추면 되지만, 그러면 하늘이 더 비어 보임.
- 배경 집은 make_scenery 가 다시 뿌리므로 world_v10.json 의 play:false 집 181채는 이제 아무도 안 씀(지워도 되지만 world.py 가 만드는 것이라 그대로 둠).
- 창에서도 도리이가 보이게 하면서 "교실 창에선 가려져도 됨 → 옥상에 갈 이유"(ZONE 2-1절)가 약해짐. 창에선 넓은 화면의 작은 주홍 점(망원으로 봐야 또렷), 옥상에선 철망 너머 정면 — 차이는 남겨 둠.
- world_v10.json 을 다시 뽑아서, 같은 파일을 고치는 다른 스레드(지형)와 합칠 때 충돌할 수 있음 → 충돌 나면 `python3 tools/plan10/world.py docs/design/v10/world_v10.json` 을 다시 돌리면 됨(결정적, 2분).
- 송전 철탑·給水塔·火の見櫓 는 실존 시설을 본뜨지 않은 일반형.
