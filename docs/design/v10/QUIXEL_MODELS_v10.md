# 재질 깨짐 원인 + 퀵셀 3D 모델로 바꿀 자리 (2026-12-09)

사용자 피드백: "재질이 예쁘게 들어간 게 아니라 깨져서 무작정 들어간 느낌", "퀵셀에도 계단·옹벽 등 모델링된 게 충분히 많음".
→ 1절 = 깨짐 원인과 고친 것, 2절 = 직접 만든 메시를 **퀵셀(무료) 3D 모델**로 바꿀 자리, 3절 = 유료 Fab 보충 후보(사용자가 고름).

## 1. 재질이 깨지는 원인과 고친 것

### 1-1. 가장 큰 원인: UV 가 너무 커서 언리얼이 16비트로 뭉갬 (고침)

- 우리 메시 UV 는 `glb.py` 가 **월드 좌표 ÷ 2 m** 로 넣었음 → 마을 끝에서 UV 값이 140~150.
- 언리얼 정적 메시는 기본으로 UV 를 **16비트(반정밀도)** 로 저장(`Use Full Precision UVs` 꺼짐). 128~256 사이 값은 **0.125 칸 = 25 cm** 로만 표현됨
  (에픽도 "버그 아님, 큰 UV 쓰면 Full Precision 켜라"고 답함: [UE-16222](https://issues.unrealengine.com/issue/UE-16222)).
- 그래서 창틀·처마·물받이·문틀처럼 **25 cm 보다 작은 부재는 UV 가 한 점·한 줄로 쪼그라들어** 텍스처가 줄무늬·얼룩으로 깨짐.
  클라우드에서 16비트로 바꿔 재 본 값:

| 메시 | 텍스처가 2배 넘게 일그러진 삼각형 | 선으로 쪼그라든 삼각형 | 고친 뒤 |
|---|---|---|---|
| SM_Houses(집) | 46% | 37% | 0% / 0% |
| SM_Walls(담·옹벽·난간) | 43% | 35% | 2.5% / 1.7%(둥근 관 난간만 남음) |
| SM_Buildings(특수 건물) | 21% | 16% | 0% / 0% |
| SM_Paths(길) | 8% | 5% | 0.1% / 0% |
| SM_Terrain(땅) | 0% | 0% | 그대로(0.5 m 격자라 원래 괜찮음) |

- 고친 것(`tools/ue/glb.py`): 붙어 있는 정점 덩어리마다 UV 를 **정수만큼 빼서 0 근처로** 옮김(타일 재질은 정수만큼 옮겨도 모양이 같음). 집 UV 최댓값 141 → 5.
- 언리얼 쪽 안전장치: `ue_build.py`·`live/reimport.py` 가 가져올 때 **Full Precision UVs 를 켬**(맥에서 다시 가져올 때 적용).

### 1-2. 둘째 원인: 월드 기준 상자 투영이라 판자·기와 줄이 집 방향과 안 맞음 (고침)

- 예전: 위를 보는 면은 (x, y), 벽은 x 또는 y 축으로 투영 → 집이 30~45° 돌아 앉으면 **기와 줄이 처마와 비스듬**, 판자벽은 최대 1.4배 늘어남.
- 고침: **면 맞춤 투영**(기본) — 가로 = 면 안의 수평 방향(벽·처마 따라), 세로 = 면 안의 위쪽(벽은 높이, 지붕은 경사 따라 실제 길이).
  기울기 10° 미만 바닥은 예전처럼 (x, y). 매끈한 격자(땅·둥근 관)는 예전 방식 유지(정점마다 방향이 달라 면 맞춤을 하면 뒤틀림).

![전후 비교(같은 벽돌 텍스처를 모든 면에 입히고, 언리얼처럼 UV 를 16비트로 바꿔 그림)](uv_before_after_v10.jpg)

왼쪽(전): 작은 부재에 흰 줄·점이 튀고 벽 가장자리가 줄무늬로 깨짐. 오른쪽(후): 줄눈이 부재마다 이어지고 처마 따라 정렬.

### 1-3. 남은 원인(맥에서 할 일 — `ue_dress.py` 는 이 스레드가 안 건드림)

1. **재질마다 실제 크기가 다른데 전부 2 m 한 장으로 깔림.** 퀵셀 표면은 스캔 크기가 제각각(예: Concrete Slab 8×4 m, Roman Cobblestone Wall 4×4 m, Damaged Concrete Wall 1×1 m, Smooth Concrete Wall 2×2 m).
   → 벽돌·기와가 실제보다 2~4배 크거나 작게 보임. `ue_dress.py` 의 `TUNE` 처럼 **재질별 Tiling 값**(스캔 크기 ÷ 2 m)을 넣어야 함.
2. **1K + slim(노멀 512)** 이라 걷는 눈높이에서 벽이 흐림. 길가 1~2 m 안 벽·석축 재질만 2K 로.
3. **반복 무늬**: 같은 2 m 타일이 넓은 옹벽·땅에 그대로 반복 → 재질에 큰 얼룩 마스크(매크로 변화)나 두 재질 섞기.
4. 반대로 **3D 모델로 바꾸면 위 문제 대부분이 사라짐**(퀵셀 3D 는 자기 UV·텍스처가 맞춰져 있음) → 2절.

## 2. 퀵셀(무료) 3D 모델로 바꿀 자리

모두 판매자 = Quixel Megascans, 무료(2026-11-12부터 다시 전부 무료). 그림은 Fab 미리보기.
크기는 Fab 페이지 값(가로×세로×높이). 삼각형 수는 Fab 이 안 보여 줌 → 받은 뒤 `slim_report.txt` 로 확인.

### 2-1. 바꿀 자리 표

| 지금(직접 만든 메시·재질 칸) | 퀵셀 3D | 크기 | 깔 방법 | 그림 |
|---|---|---|---|---|
| 가드레일 `X_guardrail` | [Modular Metal Guardrail](https://www.fab.com/listings/34e2e40b-4bbc-4664-a8cd-e98ec60b907c) · [Kit](https://www.fab.com/listings/e9c477ce-b9e7-47c0-946a-d6a9b9b7ac4f) · 끝 토막 [A](https://www.fab.com/listings/b40e36f6-d2d2-417b-994f-ed3a0eee7181) [B](https://www.fab.com/listings/5f90fa50-634e-4204-a81f-0c177a0f994d) | 4.31 m 한 칸 | splines.json `rail_guardrail` 을 Spline Mesh 로, 양끝에 끝 토막 | ![](https://media.fab.com/image_previews/gallery_images/17eaebb3-9b45-4fdb-a8c9-f92bf8f29a46/a3bd37b3-0665-40d2-8d8c-1cbfa725832a.jpg) |
| 석축(이시즈미) `W_ishizumi` | [Japanese Mossy Stone Wall](https://fab.com/listings/ad7274ac-37b0-427d-aa18-d5aa2092bf1f) + [Japanese Stone Wall](https://www.fab.com/listings/3e51d66f-a3b8-4e17-a06f-7489281511c3) + [Corner Wall](https://www.fab.com/listings/fe00f070-1e85-4107-b58e-037d5e331067) | 6.33×0.88×2.21 m | 곧은 구간은 큰 판, 모서리는 Corner, 낮은 곳은 작은 판 | (페이지 그림 없음) |
| 개울 호안·옹벽(돌) `W_kenchi` 일부 | Japanese Park Stone Embankment ([퀵셀](https://quixel.com/megascans/collections?category=archviz&category=surface&assetId=ulldfjw)) | — | 개울가(riverbank) 옹벽을 이걸로 | — |
| 돌계단·참도 계단 `W_steps`·`ishidan` | Japanese Park Stone Steps ([퀵셀](https://quixel.com/megascans/home?type=3D+asset&search=japanese&assetId=veqhdf3)) · Japanese Park Stone Stairs ([퀵셀](https://quixel.com/megascans/free?assetId=ve2fbbb)) · Japanese Park Stairs ([퀵셀](https://quixel.com/megascans/home?search=bank&assetId=veqhch1)) · [Castle Stairs](https://fab.com/listings/e77ecb32-0850-4d47-9a8e-632bcf2ef833)(4.55×3.32×1.66 m) | — | 계단 디딤판 높이에 맞춰 단 단위로 | ![](https://media.fab.com/image_previews/gallery_images/a51aacde-9ca7-4eef-a6e5-d9581227fbb8/bc6086ce-cd27-46b7-9ba7-a8ae4d480a6b.jpg) |
| 개울 다리 난간 `X_kawa_rail`·`bridge_rail` | [Japanese Bridge Railing](https://www.fab.com/listings/eccebd26-ece9-4587-aef0-a57e0e2b8c5d) | 3.8 m | Spline Mesh | ![](https://media.fab.com/image_previews/gallery_images/8bf7d324-7996-48be-92ec-06781919457d/4efb9de3-b049-4969-afe7-7f1d5de4956e.jpg) |
| 작은 개울 돌다리 | [Japanese Stone Bridge](https://www.fab.com/listings/686407e6-a6ea-4f57-962e-1401bcfd7140) | 1.52×2.49 m | 징검·작은 건넘 1~2곳 | ![](https://media.fab.com/image_previews/gallery_images/0fa810c0-6488-4cfe-94da-a53e53567d78/da369685-758a-43a9-a3e0-078e3dbfaaf3.jpg) |
| 계단 손잡이 끝 `X_handrail` | [Modular Handrail End Posts Kit](https://fab.com/listings/75fb548e-913d-40bf-b91b-4490e9d9218c) | 1.4 m | 손잡이 양끝 기둥만 교체(관은 우리 것) | ![](https://media.fab.com/image_previews/gallery_images/f09b2580-93b7-421d-8906-afbeff28edee/1a67006a-59e7-4782-94f6-a6fc912a5952.jpg) |
| 나무 난간 `X_wood_rail` | [Modular Wooden Rail](https://fab.com/listings/19ba0d9e-fafd-4fd3-8a3f-0c9b71c09990) | 1.7 m | Spline Mesh | ![](https://media.fab.com/image_previews/gallery_images/950d887b-2311-4fca-a6d9-cf83dff6fd55/5fbd05a8-03f6-46c8-96b8-33fde496dd84.jpg) |
| 판담 `W_itabei` | [Modular Wooden Wall Kit](https://www.fab.com/listings/16c96366-571b-4588-8753-c33d0f9ee02a) | 3.25×3.0 m | 높이 줄여 판담으로 | ![](https://media.fab.com/image_previews/gallery_images/08f7a6ff-da59-4b73-b696-713685a66bdf/e4c6f6b3-9cd5-4d41-a232-8da85e0f32ba.jpg) |
| 길 가장자리 연석 | Modular Curb Kit ([퀵셀](https://quixel.com/megascans/home?search=curbs&assetId=vckoejddw)) · [Modular Concrete Median Kit](https://fab.com/listings/2fbb723f-2c1a-411e-b077-df529646e20f)(2×4 m) | — | 넓은 길(번화가·역 앞)만. 골목은 연석 없음이 일본식 | ![](https://media.fab.com/image_previews/gallery_images/cc968a7b-ba97-4761-94cf-5bfa6efaadf0/ba0059f7-00c8-4b5b-985c-db3a24a139ee.jpg) |
| 사다리 `X_ladder` | [Modular Wooden Ladder](https://www.fab.com/listings/e218c1c0-8aaf-49da-a183-c8f32e2394a0) | 1.8 m | 그대로 | ![](https://media.fab.com/image_previews/gallery_images/51a38eb8-9a7d-4b15-a455-904b49a9d423/ac3ca9fa-5bc5-4e49-866e-fa65e494fca1.jpg) |
| 등롱(참도·茶屋) | [Japanese Decorative Lantern](https://www.fab.com/listings/07f8fd7d-514f-48f3-943e-c422d9b87ba9) · [Metal Lantern A](https://www.fab.com/listings/10ed825c-6e0a-4cd7-ad42-9ef5d4a7489c) · [B](https://www.fab.com/listings/10fd720c-1282-4a14-a34f-00b363dec258) | 0.3~0.8 m | 처마 끝·참도 | ![](https://media.fab.com/image_previews/gallery_images/6df93e69-98c0-49fa-b724-49b0fa43e24c/d639b103-8b6d-4407-983b-77870a9d9835.jpg) |
| 블록담 낱장(무너진 곳·쌓아 둔 것) | [Concrete Brick](https://www.fab.com/listings/049af874-fd50-4fd2-a896-b79adcea3be1) | 0.43×0.21×0.22 m | 담 전체는 무거워서 우리 메시 + 재질, 깨진 곳·쌓아 둔 더미만 | ![](https://media.fab.com/image_previews/gallery_images/7df37372-8dda-44cd-8490-32cca92ef7b7/3d39236c-1d5b-4329-924b-3015b5c52e0b.jpg) |

### 2-2. 데칼(바닥·벽에 붙이는 그림, 3D 아님) — 측구·맨홀·이음매

| 자리 | 퀵셀 데칼 |
|---|---|
| 맨홀 | [Round Manhole Cover](https://fab.com/listings/8e0848bd-0eaa-4b50-a2f7-1a2545cde8ae) · [다른 것](https://www.fab.com/listings/2e07c844-34c4-4e4b-acee-b7869a66494f) · [Metal Manhole Cover](https://www.fab.com/listings/11eb03b4-09a9-475a-9721-1a4cc09b4839) |
| 빗물받이·측구 뚜껑 `W_grating` | [Round Drain Cover](https://www.fab.com/listings/16f36535-a188-4989-8d1c-5bb790290378) · [Metal Drain Cover](https://www.fab.com/listings/19f0de80-8d01-4af1-81fa-269ec93bb31a) · [Square Rusty Drain](https://www.fab.com/listings/2ae59500-f274-4ca6-9684-692a6957af53) |
| 콘크리트 줄눈·금 | [Concrete Line](https://www.fab.com/listings/beb7ae8e-7797-4d35-8f55-b233d7847d6e) · [Expansion Joint](https://www.fab.com/listings/a371b811-5ca0-4770-82e9-fb6da9796810) · [Concrete Crack](https://www.fab.com/listings/33b85665-d805-403f-bc77-2f517c4c0a89) |
| 신사 석물 밑동 | [Japanese Stone Wood Base](https://www.fab.com/listings/61d6a82a-f1a2-4a6f-b75b-fde404c261dd)(8×1 m) |

맨홀 데칼은 무늬에 실제 지자체 문장이 있는지 받고 확인(있으면 쓰지 않음 — 0절 실존 브랜드 금지).

### 2-3. 퀵셀에서 아직 못 찾은 것(직접 만들거나 유료로)

일본식 **U자 측구(본체)**, 전봇대·커브미러·자판기(상표 문제로 원래 직접 만들기로 함), **일본 주택 외벽 모듈**(블록담은 2-4 Cinder Blocks Wall 로 일부 해결)(퀵셀 Urban Modular Building 은 유럽 도시풍 — 상점가 RC 건물 장식 정도만), 블록담 완성 모듈.
※ 웹 검색은 Fab 이 검색 페이지를 막아 두어 목록이 다 안 잡힘. **맥에서 런처로 한 번 더 훑을 키워드**(퀵셀 판매자로 거르기):
`japanese park`, `sado`(퀵셀 일본 신사 스캔 묶음), `japanese`, `stairs`, `steps`, `embankment`, `retaining`, `curb`, `drain`, `gutter`, `guardrail`, `railing`, `fence`, `wall kit`, `concrete barrier`, `pipe`, `manhole`, `utility`.

### 2-4. 더 찾은 퀵셀(2차 검색, 2026-12-09)

퀵셀 사이트 ID(`assetId=`)만 잡힌 건 런처에서 이름으로 찾으면 됨. 모두 Quixel Megascans 무료.

| 자리 | 퀵셀 3D | 크기·메모 |
|---|---|---|
| 블록담(コンクリートブロック塀) 완성 모듈 | Cinder Blocks Wall ([퀵셀](https://quixel.com/megascans/home?assetId=tbzqcdsr)) | 2-3 의 "블록담 완성 모듈" 후보. 높이 맞으면 `W_block` 곧은 구간을 이걸로, 위에 우리 갓돌 |
| 대문 기둥(門柱) | Modular Brick Pillar ([퀵셀](https://quixel.com/megascans/home?assetId=xeflcdjdw)) | approaches 의 gate 양옆 |
| 건물 입구 계단(RC·상점가) | [Urban Modular Building Stair Entrance](https://www.fab.com/listings/5fd7cc47-b97d-4e4d-b887-65d919091d6c) | 3.1×4.28×2.1 m. 특수 건물(학교·역) 현관 계단 |
| 縦樋(물받이 세로관)·배수관 | Modular Plastic Pipe Kit ([퀵셀](https://quixel.com/megascans/home?assetId=vghoacydw)) + 45 Bend ([퀵셀](https://quixel.com/megascans/home?assetId=vghifgqdw)) | make_houses 의 물받이 세로관 대신(맥 스레드) |
| 콘크리트 흄관(옹벽 물빼기·굴 입구) | [Concrete Pipe](https://www.fab.com/listings/e0991087-ff11-466d-a01c-0fde7998a36c) | 판매자 아직 확인 못 함(퀵셀인지 런처에서 확인) |
| 판담·나무 울타리 | Modular Wooden Fence ([Fab](https://www.fab.com/listings/117eb23f-f678-4419-8752-7bc15ebe9620)) · Modular Fence Post ([퀵셀](https://quixel.com/megascans/home?assetId=xh0rah1iy)) | 2-1 Wooden Wall Kit 보다 낮은 판담·밭 울타리 |
| 쇠 울타리(학교·공원) | Modular Iron Fence ([퀵셀](https://quixel.com/megascans/home?assetId=xdiiajjdw)) · Chain Link 재질([퀵셀](https://quixel.com/megascans/home?assetId=udejbeyiw)) | 학교 운동장 철망, 선로 옆 |
| 車止め·공사 자리 | Concrete Barrier ([퀵셀](https://quixel.com/megascans/home?assetId=tlwtahufa)) · Traffic Cone ([퀵셀](https://quixel.com/megascans/home?assetId=uhcgdgufa)) | 막다른 길·空き地 입구 |
| 측구 뚜껑(3D) | Stone Manhole Cover ([퀵셀](https://quixel.com/megascans/home?assetId=veqhed3)) · Storm Drain Cover ([퀵셀](https://quixel.com/megascans/home?assetId=ukfmdgucw)) | 2-2 데칼보다 입체. 문장 확인 필수 |
| 신사·공원 바닥돌 | Japanese Park Stone Floor ([퀵셀](https://quixel.com/megascans/home?assetId=uljcfd0)) | 참도 깔돌 |
| 옹벽 면(무늬 콘크리트) | Japanese Patterned Concrete Wall ([퀵셀](https://quixel.com/megascans/home?assetId=uh4kccco)) · [Patterned Concrete Wall](https://fab.com/listings/bae5a0d7-3e6a-40eb-8005-c84453a12461) | 재질(맥 dress) — `W_kenchi`·`W_rc` 변주 |
| 석등 | Japanese Stone Lantern ([퀵셀](https://quixel.com/megascans/home?assetId=ufnscjdga)) | 신사 참도 |
| 신사 석물·이끼 바위 | [Japanese Statue](https://www.fab.com/listings/12c62d21-ebaa-4cb2-9d37-54f67661dd98)(0.32×0.21×0.5 m) · [Japanese Mossy Boulder](https://www.fab.com/listings/73f4d998-00e7-4356-85ea-c8c1e9be1c4f)(0.6×0.8×0.7 m) | 경내·뒷산 길가 |
| 집 앞 우편함(郵便受け) | [Japanese Wooden Mailbox](https://www.fab.com/listings/db69621d-02cd-4b02-ad5a-46acd8c583ca)(0.2×0.47×0.61 m) · [다른 판](https://www.fab.com/listings/5eeffa0a-d5c4-4d03-a369-192a0455a135)(0.56 m) | 문기둥·현관 옆, 두 판 섞기 |
| 처마 등·가게 앞 등 | [Japanese Wooden Lamp](https://www.fab.com/listings/24a4bf0f-e0ce-4481-ae62-3e2b226b8fff)(0.7×0.75×0.75 m) | 茶屋·옛 가게 앞 |
| 벽 배전함·분전반 | [Electric Box](https://www.fab.com/listings/ba988202-afd9-4a98-94d0-4c4b7644b51f)(0.24×1.02×0.98 m) | 상점가 RC 건물 벽·학교 뒤. 글씨·로고 있으면 지움 |
| 신사 참도·경내 깔돌(3D 판) | [Japanese Shrine Stone Floor](https://www.fab.com/listings/a79ac890-8596-4a0d-aaf7-e3152b836b59)(1.52×3.0×0.11 m) · [다른 판](https://www.fab.com/listings/a6f15499-d1c7-403a-9a6a-d71264b0ff26) · 퀵셀 [tmgnacudy](https://quixel.com/megascans/home?search=sado&assetId=tmgnacudy) | 퀵셀 사이트 `sado` 검색에 묶여 나옴(일본 신사 스캔 묶음). 참도 `ishidatami` 띠 대신 |
| 돌기둥·문기둥(石柱·門柱) | [Japanese Stone Pillar](https://www.fab.com/listings/6a79d74d-61ea-4fec-aa5f-b67581d28ed2)(0.54×0.54×2.39 m) | 신사 경내 기둥, 옛집 돌 문기둥(낮춰서) |
| 고마이누(狛犬) | Japanese Komainu Statue ([퀵셀](https://quixel.com/megascans/home?search=japan&assetId=ubrpddmfa)) | 신사 二の鳥居 앞 한 쌍 |
| 돌담(다른 판) | Japanese Stone Wall ([퀵셀](https://quixel.com/megascans/home?search=sado&assetId=ubnnaghfa)) | 2-1 석축과 섞어 반복 줄이기 |
| 옛 가게·집 나무 겉벽 | Traditional Japanese Wooden Facade ([퀵셀](https://quixel.com/megascans/home?search=sado&assetId=tmdmcgody)) · [Wooden Cladding](https://www.fab.com/listings/177c5524-5225-4389-884f-3fcb7a478840)(재질 2×2 m) | 3D 인지 재질인지 페이지에 안 나옴 → 런처에서 확인. 下見板 벽 재질 후보(맥 dress) |
| 공사 잔해·잔가지 | Rubble Pack ([퀵셀](https://quixel.com/megascans/home?assetId=tj4mcccla)) · Tree Debris Pack ([퀵셀](https://quixel.com/megascans/home?assetId=vdqjfjhiw)) | 空き地·숲 바닥(fab_kits 에 보탤 것) |

안 쓰기로 한 것: Urban Modular Building Wall/Trim/Gable(네오 르네상스 유럽풍 — 일본 동네와 안 맞음).
퀵셀 밖 참고: BOOTH [「道路側溝セット(20種)」](https://booth.pm/ja/items/7744855)(ATStudio 3D Creation, ¥500, FBX·Unity). 라이선스 확인 결과: 데이터 재배포·판매 금지, 개조·방송 등 상업 활동은 허용이라고만 적혀 있고 **게임에 넣어 파는 것·언리얼 사용은 명시 안 됨**(용도로 Unity·VRChat 만 적음) → 쓰려면 판매자에게 먼저 물어야 함. 게다가 U자 측구 본체 3종은 120~280 폴리곤짜리 단순한 모양이라 **직접 만드는 게 낫다**(뚜껑 그레이팅만 이 세트가 자세함, 일부는 1.6만~3만 폴리곤으로 무거움).

**→ 직접 만듦(2026-12-09, `tools/ue/drain_geo.py`)**: U자 본체 벽 윗면 + 콘크리트 뚜껑(0.5 m, 손잡이 홈, 10장마다 그레이팅) / 전부 그레이팅(막대 4 cm 간격, 밑 어두운 물길) / 계단 옆 열린 홈(디딤판을 0.31 m 줄여 자리 냄) / 집수정 테+그레이팅. 뚜껑 1,980장·홈 232 m·집수정 35곳, SM_Walls 삼각형 +6.7만(24.5만 → 31.2만). 재질 칸은 있던 W_ditch_lid·W_grating·W_ditch_open·W_weep 만 씀(맥 새 dress 필요 없음). 그림 `drains_v10.jpg`.

### 2-5. 소품·식물(흩뿌리기) 더 찾은 퀵셀 (2026-12-09)

`FAB_ASSETS_v10.md` 1~4·9절에 이미 있는 것(고사리 4·풀 6·담쟁이·수국·회양목·이끼 바위·우편함·의자 등 45종)은 빼고 새로 찾은 것만.
★ = `fab_kits.json` 에 이미 넣음(폴더가 없으면 fallback 종류로 대신 깔림 → 받으면 바로 바뀜).

| 자리 | 퀵셀 | 크기 | 메모 |
|---|---|---|---|
| ★ 현관 앞 화분 무리 | [Clay Pot](https://www.fab.com/listings/8546a7d9-c529-4052-9b68-0a8e392aaaf5)(`pot_clay`) | 0.1×0.1×0.08 m | 작은 토분, 1.4~2.2배로 키워 씀 |
| ★ 현관 앞·뒤꼍 | [Metal Pot](https://www.fab.com/listings/703d6b2b-786b-4716-81ab-545b797fc1a7)(`pot_metal`) | 0.37×0.44×0.34 m | 함석 대야·통 느낌 |
| ★ 뒤꼍·空き地 | [Industrial Junkyard Crate Metal](https://www.fab.com/ko/listings/3e83258c-676f-48b0-860c-10f16e917684)(`crate_metal`) | 0.89×1.23×0.76 m | 쇠 상자(창고 뒤) |
| ★ 참도 숲·개울가 | Mossy Mounds([Fab](https://fab.com/listings/c519643b-c8d3-4d77-b05d-2bcc7ef4c064), `moss_mound`) | 1.22×1.36×0.34 m | 이끼 둔덕 |
| 화분 | [Concrete Pot](https://www.fab.com/listings/a697cb94-d712-4712-8891-ad5a997fe663) · [Cactus Pot](https://www.fab.com/listings/6179e2b8-8712-441c-ba65-59ccd01abdbe) | 0.11 m · 0.35 m | 창턱·계단 단 위(작아서 흩뿌리기보다 손 배치) |
| 신사 방울 | [Japanese Bell](https://www.fab.com/listings/fea26452-e449-4b05-992d-d511caabd212) | 0.12×0.15 m | 本殿 앞 鈴(줄은 직접) |
| 땅 바닥 풀 | [Clover](https://www.fab.com/listings/85f9bb9b-e583-4e5c-9cfa-347b74ea73ca)(1.5 m 스캔) · [Mossy Grass](https://www.fab.com/listings/5852414d-455f-4c73-ac58-5c571769fd12) · Assorted Plants([A](https://fab.com/listings/3d20eff5-25e3-4a1a-972e-3c17566fc4a5) [B](https://fab.com/listings/020c18af-a7e2-4af9-a386-b2e15ce217ff)) | — | 3D 인지 재질인지 런처에서 확인. 재질이면 빈터·참도 가 땅 재질 섞기(맥 dress) |
| 바닥 데칼 | [Wooden Trash](https://www.fab.com/listings/a87a8106-61d1-4f47-b68a-7f550f148b95) | 0.5 m 스캔 | 空き地·뒷골목 나뭇조각 |
| 큰 풀·대나무 | Megaplants Giant Bamboo · Common Dandelion · Rowan Tree | — | Megaplants(PVE·나니트) → 9-2절처럼 `megatree.py` 그림 카드 굽기. **대나무 숲(뒷산·신사 뒤)** 이 1순위 |

## 3. 유료 Fab 보충 후보 — 사용자가 고름

가격은 Fab 페이지가 그림처럼 늦게 띄워 클라우드에서 못 읽음 → 런처에서 확인(KitBash3D 만 자기 사이트 값). 유료 라이선스는 Fab 표준(게임 안 사용 OK, 에셋 재배포 금지).
"8 GB 맥" 판단: 집 한 채 10만 삼각형 넘으면 몇 채만(주인공 집), 나니트 필수면 포워드 렌더링에서 안 맞음.

| 이름(판매자) | 내용 | 무게 | 8 GB 맥 | 우리 동네와 맞음 | 그림 |
|---|---|---|---|---|---|
| [Japanese Showa Houses — 8 Retro Detached Houses](https://www.fab.com/listings/04bf9c28-4e6e-4ac6-b5d2-36187d9dc0ce)(nullpo) | 쇼와 단독주택 8채(겉만 8 + 실내 포함 8) | 겉 3.4만~18.6만 삼각형(가운데 9.8만), 실내판 29만~108만 | 겉만, 길가 주인공 집 3~5채 | ◎ 시대·모양 딱 맞음 | ![](https://media.fab.com/image_previews/gallery_images/8f697732-337f-41eb-a0e1-7c320b28426b/3ceaa0c9-4f82-43bf-9e03-c9c6907eedf6.jpg) |
| [Japanese Retro Alley — Modular](https://www.fab.com/listings/e5b39277-4ef1-40c5-b257-73247a9f3110)(Polygon Magic) | 메시 167 + 간판·가로등·담·자판기 | 로우폴리 + LOD, 텍스처 512~2K | ◎ 가벼움 | ○ 골목·상점(간판은 지우고 씀) | — |
| [Retro Japanese Rural Town](https://www.fab.com/listings/d0982c97-5bba-40c2-96ff-237775bb9caa)(VOYAGER 3D) | 시골 마을 건물·실내·길·소품·날씨 텍스처 | 삼각형 안 밝힘, 나니트 선택 | △ 받아 봐야 앎 | ◎ 시골 비탈 마을 느낌 | ![](https://media.fab.com/image_previews/gallery_images/75e5ce00-dbbf-4529-b347-04c1c5e75bed/1d493160-1f0b-4f7c-88ae-1f2eb94f493f.jpg) |
| [Modular Japanese Apartment Buildings](https://www.fab.com/listings/f30890b8-211b-42bb-a941-3ddac304712b)(Nimikko) | 스기나미 실측 외벽 모듈·발코니·계단, 14채 예시 | 안 밝힘 | ○ 모듈이라 가벼울 것 | ○ 역 앞·번화가 연립 | ![](https://media.fab.com/image_previews/gallery_images/e687e125-ef63-4516-8a3e-911947d0436d/26f26635-ce00-41ed-a6be-be0eed23e0ee.jpg) |
| [Japan — Modular Tokyo Neighbors](https://www.fab.com/listings/225ed976-513d-493e-86da-fdca10a01384)(Procedural World Lab) | 메시 890+(실내 포함), 퀵셀 재질 호환 | 안 밝힘 | △ 양이 많음, 골라 씀 | ○ 도쿄 주택가(평지) | ![](https://media.fab.com/image_previews/gallery_images/c62ed0fd-f808-42a1-83c1-e9840681f062/118c3670-27b1-4fa1-990d-2aa895389a14.jpg) |
| [Asian Street Environment](https://www.fab.com/listings/7e2a65eb-8613-40b5-9f4a-fa3c428c8ed2)(Akairo) | 메시 239, 루멘 조명 장면 | 안 밝힘 | △ | △ 아시아 일반 | ![](https://media.fab.com/image_previews/gallery_images/d5ad944b-37fe-44d4-9e2d-ac1062680a7f/f5f2fcce-8eae-4399-9140-6b508a5a774a.jpg) |
| [Japanese Neighborhoods](https://www.fab.com/listings/f9195c50-b566-4a28-92e2-6427e302d87c)(KitBash3D) | 모델 161·재질 84 | **1,130만 삼각형**, 영화용 | ✕ 너무 무거움 | ○ | ![](https://media.fab.com/image_previews/gallery_images/acd1b76b-5e47-4a8d-9f74-d0efa9baecdb/19843e4c-10bf-4294-9fb4-68d34475a5bf.jpg) |
| [MJH Modular Japanese Town House](https://www.fab.com/listings/71027e2a-1b95-41db-ba28-317b34c1e3cb)(Inu Games) | 町家(마치야) 모듈 10 cm 격자, 19채 예시 | 안 밝힘 | ○ | △ 에도~메이지 풍(우리는 쇼와) | ![](https://media.fab.com/image_previews/gallery_images/f206615b-d29e-4116-97d2-1a0d0a1d81c6/bd745521-390f-4f0e-a7cd-6048d4e64ec6.jpg) |
| [Japan Street Modular Pack Lite: Narrow Alley](https://www.fab.com/listings/69d48703-ee8a-4d42-b873-5153708040c4)(AlleyBits) | **무료**, 좁은 골목 건물 22채 + 모듈 372 | 10.6만 삼각형 전체 | ◎ | ○ | ![](https://media.fab.com/image_previews/gallery_images/315904fb-d5a9-4477-bcfd-48ade6eca46e/aa198426-5e88-4847-a66f-a47b7db7f50e.jpg) |
| [Japanese Building](https://www.fab.com/listings/4192074d-62af-423d-8ce7-5582bbaecb84)(Turtle) | 야나카(谷中) 실제 옛 목조 가게집 한 채 스캔풍, 4K 구운 텍스처 | 안 밝힘 | ○(한 채) | ○ 옛 상점길 모퉁이 한 채 | — |

뺀 것: 스타일라이즈(만화풍) 팩 — SYNTHORA Japanese Street Props·House Collection, Low Poly Japanese Village Pack, Stylized Japanese Street. 에도 시대 마을 — Edo Factory Japanese Town, Feudal Japanese Houses.
AlleyBits 무료 팩은 **유니티용**(UE 표시 없음) → 받은 뒤 FBX 를 꺼내 쓸 수 있는지 확인 필요.

## 4. 반대 의견

- 퀵셀 3D 로 바꾸면 **모양은 확 좋아지지만**, 우리 생성기가 맞춰 둔 길이·높이(옹벽 높이 0.6~4 m, 꺾인 곳)에 딱 맞지 않음 → Spline Mesh 늘림·자르기·겹침이 생김. 곧은 구간부터 바꾸고 꺾인 곳은 지금 메시 + 고친 UV 로 두는 게 안전.
- 석축·계단을 전부 모델로 깔면 삼각형·그리기 호출이 크게 늘 수 있음 → 플레이 범위 안 길에서 보이는 면만.
- UV 고침은 **클라우드에서 16비트 흉내로만 확인**함. 실제 깨짐이 다른 원인(재질별 크기·1K 텍스처)일 수도 있으니 맥에서 다시 가져온 뒤 같은 자리 사진 1장으로 확인 필요.
- 유료 팩 대부분은 삼각형 수를 안 밝힘 → 사기 전에 한 개 사서 시험하는 게 맞음. 쇼와 주택(nullpo)은 모양은 제일 맞지만 집 한 채가 우리 집 전체(12만)만큼 무거움.
