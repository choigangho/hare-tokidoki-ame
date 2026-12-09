# v10 다음에 받을 Fab 3D 에셋 목록 (2026-12-09)

목적: 이미 받은 9종(고사리·풀 덤불 2·길가 잡초·잡초·빌베리 관목·마른 관목·담쟁이·일본 이끼 바위)만 4,520곳에 반복하면 티가 남.
→ **종류를 넓혀 한 번에 받고, 한 번에 깐다.** 깔 곳은 `world_v10.json` 의 `boundary` 안(플레이 범위)뿐. 밖은 배경 그림으로 처리.

## 0. 먼저 알아둘 것

- **무료·라이선스**: 2026-11-12 부터 퀵셀 메가스캔 전체가 Fab 에서 무료(“이번엔 계속”). 라이선스는 Fab 표준 라이선스(게임 안 사용 OK, 에셋 파일 따로 재배포 금지).
  근거: [CG Channel 2026-11](https://cgchannel.com/2026/11/epic-has-made-megascans-free-again-for-good-this-time). 페이지에 값이 안 보이는 것도 판매자가 Quixel Megascans 면 무료로 봄.
- **판매자 확인**: 아래 표는 모두 페이지에서 판매자 = **Quixel Megascans** 를 확인한 것만 넣음. 비슷한 이름의 남의 유료 에셋(예: `Japanese Bicycle`·`Japanese Park foliage pack`·석등 몇 개)은 뺌.
- **삼각형 수**: Fab 페이지에 안 나옴 → **퀵셀 Low(1K) 단계 LOD0 기준 어림값**. 받고 나서 `ue_slim_assets.py` 의 `Saved/slim_report.txt` 로 실제 값 확인.
  어림: 작은 소품 1~5천, 중간 소품·석물 5천~2만, 큰 구조물 2~6만, 풀 한 포기 0.5~3천(변형 여러 개 묶음).
- **Megaplants(나무)는 보류**: 벚나무(Yoshino Cherry)·비파(Japanese Medlar)·대나무(Giant Bamboo)가 딱 맞지만, GLTF 가 없고(언리얼·USD 만) **절차 식생 편집기 플러그인 + 나니트 폴리지(실험 기능)** 가 필요. 우리는 포워드 렌더링에 나니트를 끄고 있어서 맞지 않음. → 맨 끝 「나중에 시험」 칸.
- 받는 법은 `AGENTS.md` 0-U 절 그대로(GLTF·Low). 받은 뒤 `tools/ue/live/fab_import.py`.

## 1. 식물 — 땅바닥·담 밑·길가 (반복감 줄이기의 핵심)

| # | 이름 | 링크 | 삼각형(어림) | 쓸 자리 |
|---|---|---|---|---|
| P1 | Lady Fern (뱀고사리 계열) | [Fab](https://www.fab.com/listings/3eead001-af7f-4b65-afcc-89c368f089bc) | 1~3천/포기 | 그늘진 석축 밑·開渠 벽 틈. 지금 고사리와 잎 모양이 달라 섞어 씀 |
| P2 | Beech Fern | [Fab](https://www.fab.com/listings/00b15724-f11f-448d-8710-3167dab82cda) | 1~2천 | 신사 숲 바닥·路地奥 산길 가장자리(키 작은 고사리) |
| P3 | Common Fern | [Fab](https://www.fab.com/listings/082e031b-c83b-47d6-b099-fcacc7792878) | 1~3천 | 竹林 석계단 옆. 고사리 3종 섞어 같은 모양 반복 줄임 |
| P4 | Boxwood (회양목) | [Fab](https://www.fab.com/listings/ae90090d-cafb-4431-a74f-8cded15f93e1) | 3~8천 | 집 앞 생울타리·학교 화단·신사 社務所 앞. 다듬은 덩어리라 일본 주택가와 잘 맞음 |
| P5 | Elderberry (딱총나무 관목) | [Fab](https://www.fab.com/listings/d72dd7bb-d514-4a14-8b4b-3333c99057fb) | 3~8천 | 빈집(空き家) 마당·선로 옆 둑의 자란 덤불 |
| P6 | Ribwort Plantain (질경이류) | [Fab](https://www.fab.com/listings/86df4da9-aaed-4518-8d7e-4b933fc507c6) | 0.5~1천 | 아스팔트 갈라진 곳·계단 디딤판 가장자리·주차장 틈(밟히는 풀) |
| P7 | Common Hemp Nettle | [Fab](https://www.fab.com/listings/e52ee219-ce21-4e6e-a539-22362ecf73c1) | 1~2천 | 개울 둑·空き地·線路脇 키 큰 잡초 |
| P8 | Wild Grass (다른 변형) | [Fab](https://www.fab.com/listings/50d9a417-73ed-4132-9421-6be3d4f7432e) · [변형2](https://www.fab.com/listings/5848d16a-f6ab-45a7-b69f-fe21dcbe4669) | 0.3~1천 | 河原·선로 둑 넓은 면. 지금 잡초 2종과 키·색이 다른 것으로 |
| P9 | Bigleaf Hydrangea (수국) | [Fab](https://www.fab.com/listings/b8220edc-bf7f-4ab4-8618-3ae8209ac433) | 5천~1.5만 | 장마 분위기 핵심. 개울가·참도 돌계단 옆·집 앞. **판매자 확인 못 함(페이지가 안 열림)** → 런처에서 판매자 Quixel 인지 보고 받기 |

※ 수국 대안: 퀵셀이 아니면 넣지 않음. 없으면 직접 만들기(잎 카드 + 꽃 공)로.

## 2. 돌·바위·흙 위 잔해 — 비탈 골짜기·개울·석축 앞

| # | 이름 | 링크 | 삼각형(어림) | 쓸 자리 |
|---|---|---|---|---|
| R1 | Mossy Granite Rocks | [Fab](https://www.fab.com/listings/b67b7c85-0417-4af4-bf80-aef39727367c) | 1~2만 | 석축 발치에 굴러 떨어진 돌·禁足地 바위. 지금 이끼 바위와 돌결이 다름 |
| R2 | Mossy Rocks (2종) | [Fab A](https://www.fab.com/listings/b19acfad-4ee1-4c1c-b38d-c001f025268d) · [Fab B](https://www.fab.com/listings/b56f2a31-9124-4bc6-9651-c6a26303199d) | 0.5~2만 | 개울 바닥·징검다리 주변·숨은 공터(HID) |
| R3 | Stones and Pebbles Pack | [Fab](https://www.fab.com/listings/c156acca-c95e-4554-a561-83e428656806) | 조각당 0.2~1천 | 개울 가장자리 자갈·흙 계단 枕木 사이·배수구 앞 |
| R4 | Pine Tree Stump (그루터기) | [Fab](https://www.fab.com/listings/51fa7260-70a8-4f2d-9968-2cfe274341fb) | 0.5~1.5만 | 신사 숲·裏山 산길 입구·학교 뒤 |
| R5 | Wood Debris Pack | [Fab](https://www.fab.com/listings/132439cb-f493-43ca-bca9-d6f8c49c8259) | 조각당 0.5~2천 | 산길·竹林 바닥의 잔가지(작게 흩뿌림) |
| R6 | Firewood | [Fab](https://www.fab.com/listings/cf628645-d4fd-491b-879f-2ffb48de861c) | 1~3천 | 옛 집 뒤 처마 밑 장작 더미(여러 개 쌓아 한 덩어리로 묶기) |
| R7 | Concrete Rubble Pile | [Fab](https://www.fab.com/listings/f07637e3-5af8-436d-bb47-4552285e539e) | 1~3만 | 工事中 빈터·空き家 뒤뜰 무너진 담 |
| R8 | Cement Curbs | [Fab](https://www.fab.com/listings/c9255b00-8501-4911-afe5-8d311c4c7e51) | 1~3천 | 비탈 동그라미 콘크리트 길 가장자리·개울 둑 마감(이어 붙여 씀) |

## 3. 신사·절·공원 석물 — 경내·참도·墓地

| # | 이름 | 링크 | 삼각형(어림) | 쓸 자리 |
|---|---|---|---|---|
| S1 | Japanese Shrine Stairs | [Fab](https://www.fab.com/listings/e097b914-b158-4651-8c39-a0c62c066cc1) (3.2×6.5×2.7 m) · 같은 이름 변형 [2](https://www.fab.com/listings/7dbf2050-0bda-41ec-89cf-4b072965fd39) [3](https://www.fab.com/listings/956437fa-d884-4d51-881f-b158264998d6) | 2~6만 | 도리이 앞 참배 돌계단 일부(전부를 이걸로 잇지 말고 맨 위·맨 아래 몇 단만) |
| S2 | Japanese Shrine Stone Floor | [Fab](https://www.fab.com/listings/d35e3166-10ec-4bd4-9c37-683de1a36ddc) · [변형](https://www.fab.com/listings/a79ac890-8596-4a0d-aaf7-e3152b836b59) | 1~4만 | 拝殿 앞 敷石·手水舎 둘레 |
| S3 | Japanese Stone Corner Wall | [Fab](https://www.fab.com/listings/fe00f070-1e85-4107-b58e-037d5e331067) (1.0×1.8 m) · [큰 것](https://www.fab.com/listings/1378788d-c70e-4a13-a8a0-d00db7120ebb) (1.3×1.7 m) | 1~3만 | **꺾이는 돌담 모듈** — 석축 모서리·玉垣 끝·계단참 모퉁이 |
| S4 | Japanese Stone Wall | [Fab](https://www.fab.com/listings/3e51d66f-a3b8-4e17-a06f-7489281511c3) (0.7×1.1 m) | 1~3만 | 낮은 이끼 돌담 직선 토막(S3 과 짝) |
| S5 | Japanese Stone Pillar | [Fab](https://www.fab.com/listings/29a2eab0-2647-4ac3-b752-7f865238638e) (0.9 m) | 2~6천 | 玉垣 기둥·경계석·참도 표석 |
| S6 | Japanese Komainu Statue | [Fab](https://www.fab.com/listings/0614eb1c-c732-4495-8e6d-f3b0b13ec978) (1.1 m) | 1~3만 | 경내 狛犬 한 쌍(하나를 좌우 반전) |
| S7 | Japanese Statue (2종) | [작은 것 0.5 m](https://www.fab.com/listings/12c62d21-ebaa-4cb2-9d37-54f67661dd98) · [0.9 m](https://www.fab.com/listings/bfca3732-c568-4a36-bda4-3fee13b41870) | 1~3만 | 길가 地蔵·苔石仏·절 墓地 옆 |
| S8 | Japanese Gravestone | [Fab](https://www.fab.com/listings/6afff76c-3c36-40fc-801c-323dd6382bdc) (0.8 m) | 0.5~2만 | 절 崖際 墓地(크기·방향 바꿔 여러 개) |
| S9 | Modular Shrine Roof Apex | [Fab](https://www.fab.com/listings/c78bf8ce-b854-496b-8b05-25604abad8c7) (2.1 m) | 0.5~2만 | 신사·절 상자 건물(특수 건물 18채 다듬을 때) 용마루 |
| S10 | Japanese Bell | [Fab](https://www.fab.com/listings/fea26452-e449-4b05-992d-d511caabd212) (0.15 m) | 1~3천 | 拝殿 앞 방울(鈴)·처마 끝 |
| S11 | Japanese Wooden Lamp | [Fab](https://www.fab.com/listings/24a4bf0f-e0ce-4481-ae62-3e2b226b8fff) (0.75 m) | 2~8천 | 참도 나무 등롱·茶屋 앞 |
| S12 | Japanese Arched Wooden Bridge | [Fab](https://www.fab.com/listings/b52a182a-d18b-4287-858e-e7c140483ae9) (2.9×4.3 m) | 1~4만 | 개울 작은 다리 1곳(경내 연못 또는 개울 상류) |

※ 석등(石灯籠)은 퀵셀 것이 검색에 안 잡히고 같은 이름 남의 에셋만 나옴 → **직접 모델링** 또는 런처에서 `quixel lantern` 으로 다시 찾기. 도리이도 퀵셀에 없음 → 직접.

## 4. 집 둘레·길가 생활 소품

| # | 이름 | 링크 | 삼각형(어림) | 쓸 자리 |
|---|---|---|---|---|
| H1 | Japanese Wooden Mailbox | [Fab](https://www.fab.com/listings/db69621d-02cd-4b02-ad5a-46acd8c583ca) (0.6 m) | 1~4천 | 옛 집 대문 옆 나무 우편함(글자 없는지 받고 확인) |
| H2 | Old Wooden Bench | [Fab](https://www.fab.com/listings/87d9cbad-f532-41e7-ae51-87f5c030d687) (1.7 m) | 3~8천 | 버스 정류장·공원·신사 쉼터·茶屋 앞 縁台 대용 |
| H3 | Wooden Stool | [Fab](https://www.fab.com/listings/b599a025-5b2b-4256-8b96-d2a89219a223) | 1~3천 | 가게 앞·뒷마당 |
| H4 | Bamboo Stick | [Fab](https://www.fab.com/listings/392e88ac-7c2a-4666-b83e-1867159f5ff7) (1.5 m) | 0.5~1천 | 텃밭 지지대·빨래 장대 대용·竹垣 조립 재료 |
| H5 | Small Concrete Planter | [Fab](https://www.fab.com/listings/bb529537-326b-491e-b6a6-9b6f1840f878) (0.12 m, 작음) | 0.5~1천 | 창틀·계단 화분 줄(크게 키우면 화분대) |
| H6 | Rusty Metal Tank | [Fab](https://www.fab.com/listings/24c6f641-eb9b-4f58-812c-842b4345fef8) (0.8 m) | 2~5천 | 집 뒤 등유통·가스통 느낌(TUNE 금속도 0.2 대상) |
| H7 | Concrete Rubble (작은 것) | [Fab](https://www.fab.com/listings/8574362d-5fa0-4de7-a02b-b178c8ad5374) | 0.5~2천 | 담 밑 깨진 블록 조각 |

일본 특유·상표 문제 물건(전봇대·블록담·커브미러·자판기·화분 받침대·우체통 등)은 원래대로 **직접 모델링**.

## 5. 나중에 시험(지금은 받지 않음)

| 이름 | 링크 | 이유 |
|---|---|---|
| Megaplants: Yoshino Cherry(소메이요시노) | [Fab](https://www.fab.com/listings/97f6cdb0-810d-470d-9e3a-3c9f059e6763) | GLTF 없음, PVE 플러그인·나니트 폴리지(실험) 필요 |
| Megaplants: Japanese Medlar(비파) | [Fab](https://www.fab.com/listings/cda29265-b74d-4210-82e0-b5e9ed28809d) | 같음. 일본 집 마당 나무로 딱 맞음 |
| Megaplants: Giant Bamboo | [Fab](https://www.fab.com/listings/73f94dc9-9642-4c44-9f8e-c37eebe3205c) | 같음. 竹林 石段에 필요 |
| Megaplants: Japanese Knotweed(이타도리) | [Fab](https://www.fab.com/listings/0e591865-17f2-419d-8cd6-589809eed5df) | 같음. 선로 둑 잡초 |

시험 방법 제안: 하나만 받아 PVE 로 **정적 메시로 구워 내보내기**(나니트 끄고 LOD 만들기)가 되는지 본 뒤 결정.

## 6. 개수·무게

- 받을 것: 식물 9 + 돌·잔해 8 + 석물 12 + 소품 7 = **36건(변형 포함 약 45개 메시)**. 이미 있는 9종과 합치면 50종 이상.
- 텍스처: Low(1K) + slim(색 1024·노멀 512) → 메시당 약 2~3 MB 메모리. 45개면 100~130 MB, 텍스처 풀 400 MB 안.
- 삼각형: 배치는 **인스턴스(HISM/폴리지)** 로. 풀은 LOD1 이상만 써도 충분(멀리선 컬링 거리 30~50 m).

## 7. 반대 의견

- **삼각형 수는 어림**이다. Fab 이 숫자를 안 보여줌 → 받고 나서 slim_report 로 확인 후 무거운 것(S1 계단·S12 다리)은 빼거나 줄일 수 있음.
- **나무가 비어 있음**: 일본 느낌의 핵심(벚나무·대나무·삼나무·단풍)이 퀵셀 일반 에셋에 거의 없고 Megaplants 뿐. 나무 없이 풀·돌만 늘리면 여전히 「유럽 숲 바닥」처럼 보일 위험. 대안: Godot 판의 수종 5종을 다시 쓰거나 Megaplants 구워 쓰기 시험.
- 퀵셀 식물은 **유럽 들풀 스캔**이 대부분이라 많이 깔수록 일본스러움이 옅어짐 → 담 밑·틈새에 **적게, 덩어리로** 까는 게 나음.
- 신사 계단(S1)·돌바닥(S2)을 통째로 쓰면 `world_v10.json` 의 계단 치수와 안 맞음 → 일부 단·가장자리에만.
- 수국(P9)은 판매자 미확인. 남의 유료면 빼야 함.

## 8. 비·젖은 바닥·유리 반사용 (2026-12-09 추가)

사용자 바람: 플레이판 화질을 높이고 **유리창 반사·진짜 같은 비·물웅덩이·젖은 바닥**. 지금 게임의 비는 `AsaDirector.cpp` 의 큐브 빗줄기(ISM)뿐이고, 바닥·벽은 젖지 않음.

### 8-0. 먼저 알아둘 것(중요)

- **퀵셀에는 「젖음」 그 자체가 거의 없다.** 웅덩이 데칼·빗방울 유리·비 파티클·물받이(홈통)는 퀵셀에서 못 찾음. 검색에 잡히는 건 남의 유료 에셋(Rain 팩·MultiMat Rain·Dynamic Rain Overlay 등)뿐 → 방침대로 뺌.
  → 젖음은 **에셋이 아니라 재질 함수 하나(MF_Wet)** 로 만드는 게 맞음: 비 세기(Rain 0~1)에 따라 바탕색 어둡게·거칠기 낮게·노멀 납작하게, 높이·AO 낮은 곳(틈·바퀴 자국)에 웅덩이 마스크, 웅덩이 위 빗방울 파문.
  모든 Fab 재질 인스턴스가 이 함수를 거치게 하면 **36종 재질이 한꺼번에 젖음**. 이건 맥(에디터) 작업.
- **포워드 렌더링이라 화면 공간 반사(SSR)가 안 됨**(공식 문서: 포워드는 SSR·SSAO·접촉 그림자 미지원). 웅덩이·젖은 바닥·유리창 반사는
  ① **반사 캡처(Sphere/Box Reflection Capture)** 를 골목마다 깔기(싸고 정적), ② 꼭 필요한 한두 곳(한 줄 길 웅덩이 장면)만 **평면 반사(Planar Reflection)**(비쌈, 장면 한 번 더 그림).
  근거: [Forward Shading 문서](https://dev.epicgames.com/documentation/en-us/unreal-engine/forward-shading-renderer-in-unreal-engine).
- 데칼은 포워드에서 **DBuffer 데칼**로 됨(MSAA 는 안 먹음). 퀵셀 데칼은 GLTF 로 받으면 판 + 텍스처라, 맥에서 `M_Decal`(DBuffer, 색·노멀·거칠기) 하나 만들어 인스턴스로 씀.
- 「Brush」 로 분류된 퀵셀 항목(Leakage·Mud Splash 일부)은 **이미지 한 장**(마스크)이라 3D·데칼로 바로 못 씀 → 재질 함수의 마스크 텍스처로만.

### 8-1. 퀵셀(무료, 판매자 확인) — 받을 것

| # | 이름 | 링크 | 종류 | 쓸 자리 |
|---|---|---|---|---|
| W1 | Wet Cement | [Fab](https://www.fab.com/listings/95f382d2-4776-4ff0-91e8-5bad9786a676) | 재질(0.25 m 스캔, 1K 로 충분) | 비 온 뒤 콘크리트 길·계단 디딤판(맑은 날 재질과 섞는 「젖은 쪽」 짝) |
| W2 | Damp Soil | [Fab](https://www.fab.com/listings/ea88397c-b197-4618-a04e-269a14313fcc) | 재질 | 路地奥 흙 계단·河原·텃밭 이랑(젖은 흙) |
| W3 | Moist Soil | [Fab](https://www.fab.com/listings/81dd9214-c52b-4f89-9d20-4cd4b3d06e1b) | 재질 | 신사 숲 바닥·空き地(W2 와 섞어 반복감 줄임) |
| W4 | Large Asphalt Pothole | [Fab](https://www.fab.com/listings/ccd1a43a-ed1a-4709-9fc1-d487037140af) | 데칼(2×0.5 m) | 차 다니는 길의 **웅덩이 자리**(파인 곳 + MF_Wet 웅덩이 마스크를 여기에 얹음) |
| W5 | Asphalt Crack | [Fab](https://www.fab.com/listings/347dea75-7c73-47d4-a00a-748e4648e2a4) | 데칼(0.5 m) | 갈라진 틈 → 빗물이 고여 검게 보이는 줄 |
| W6 | Road Debris | [Fab](https://www.fab.com/listings/93e4c3f1-477a-4a96-b30c-7c1f2a66c3ad) | 데칼(1 m) | 비에 쓸려 온 모래·낙엽 찌꺼기(배수구 앞·길 가장자리) |
| W7 | Mud Stain | [Fab](https://www.fab.com/listings/4e897b61-f0f2-4605-86ce-64a46d15592b) | 재질/마스크(0.25 m) | 흙길에서 포장길로 넘어가는 곳의 흙탕 자국 |
| W8 | Leakage (큰 것) | [Fab](https://www.fab.com/listings/eb035e10-b9be-4ce5-8182-a5f629ce94d7) · [작은 것](https://www.fab.com/listings/4e9f6a25-3c30-458c-9818-8e25a8bbb174) | 브러시(마스크 1×2 m) | 옹벽 물빼기 구멍(水抜き穴)·처마 밑 벽의 **빗물 줄 자국** 마스크 |
| W9 | Fingerprints | [Fab](https://www.fab.com/listings/b55c9c38-bc6d-4baf-a50c-32a3daeacf88) | 마스크(0.5 m) | 가게 유리문·자판기 유리의 얼룩 → 유리 반사를 「진짜 유리」 처럼 깨 줌 |
| W10 | Wet Sand | [Fab](https://www.fab.com/listings/f04cc2c7-7f74-4bf6-a1d5-18985120df92) | 재질 | 개울 河原 물가 띠 |

지금 받은 표면 재질 중 이미 젖은 느낌인 것(`Moist_Fallen_Leaves`·`Mossy_Stone_Walkway` 등)은 그대로 쓰고, 위 것은 **「맑음 ↔ 비」 두 벌** 섞기용.

### 8-2. 에셋 대신 직접 만들 것(퀵셀에 없음)

| 무엇 | 어떻게 | 어디서 |
|---|---|---|
| MF_Wet(젖음·웅덩이·파문) | 재질 함수. 매개변수 컬렉션 `MPC_Weather.Rain` 을 `AsaDirector` 가 매 프레임 씀(지금 `Rain` 값 있음). 파문은 작은 노멀 플립북(8×8 칸, 512 px) — 클라우드에서 numpy 로 구울 수 있음 | 텍스처 굽기 = 클라우드, 재질 = 맥 |
| 비 파티클 | 지금 큐브 ISM → **Niagara**: 빗줄기(카메라 둘레 30 m) + 바닥 튀는 물방울(깊이 버퍼 충돌) + 처마 끝 물방울 줄(雨だれ). 빗줄기 텍스처도 직접 | 맥 |
| 빗방울 흐르는 유리 | 창 재질에 빗방울 노멀 플립북(굽기 = 클라우드) + 반사 캡처. 플레이어 카메라 렌즈 물방울은 하지 않음(사진기 장면과 겹침) | 굽기 = 클라우드, 재질 = 맥 |
| 홈통·물받이(竪樋·軒樋) | 이미 `make_houses.py` 에 물받이 있음(이 일에서는 안 건드림). **세로 홈통 끝 물 떨어지는 자리**에 작은 웅덩이 데칼 + 물방울 Niagara 를 붙이는 표만 만들면 됨 | 다음에 |

### 8-3. 반대 의견

- 「진짜 같은 비」의 대부분은 **에셋이 아니라 빛·반사·재질** 문제다. 퀵셀만 더 받으면 기대만큼 안 좋아짐 → MF_Wet + 반사 캡처가 먼저.
- 평면 반사는 장면을 한 번 더 그려서 8 GB 맥·포워드에서 fps 가 크게 떨어질 수 있음 → 한 줄 길의 정해진 한두 곳만.
- 남의 유료 비 팩(MultiMat Rain 등)을 쓰면 빠르겠지만 돈이 들고 방침(퀵셀 위주)과 다름 → 넣지 않음. 원하면 따로 물어볼 것.
