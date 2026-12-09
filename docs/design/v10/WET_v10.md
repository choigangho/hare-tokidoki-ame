# v10 비·젖음 계획 — MF_Wet 재질 함수와 비 텍스처 (2026-12-09)

사용자 바람: 플레이판에서 **진짜 같은 비·물웅덩이·젖은 바닥·유리창 반사**. 지금 게임의 비는 `AsaDirector.cpp` 의 큐브 빗줄기(ISM)뿐이고 땅·벽은 안 젖음.
퀵셀로 받을 젖은 재질·데칼 목록은 `FAB_ASSETS_v10.md` 8절. 이 문서는 **에셋이 아니라 직접 만드는 것**(텍스처·재질 함수·반사)을 맥이 바로 따라 하게 정리.

## 0. 순서(맥, 에디터 한 스레드)

1. `python3 tools/ue/uemcp.py py tools/ue/live/wet_import.py` → `/Game/Asa/Rain` 에 텍스처 6장 + `MPC_Weather`(Rain·Wet·Puddle·RippleFps).
2. 아래 1절대로 **`MF_Wet`** 재질 함수를 노드로 만듦(`/Game/Asa/Rain/MF_Wet`).
3. Fab 재질이 쓰는 **부모 재질**(퀵셀 GLTF 가져오기가 만든 공통 부모 — `/Game/Fab` 재질 인스턴스의 `parent` 를 보면 나옴, 보통 하나나 둘)에 MF_Wet 을 끼움 → 36종이 한꺼번에 젖음.
   부모를 복제(`M_FabWet`)해서 끼우고 인스턴스의 부모만 바꾸면 되돌리기 쉬움. 블록아웃 단색 재질(`/Game/Blockout`)도 같은 식.
4. `AsaDirector` 에서 `MPC_Weather` 를 매 프레임 씀(3절).
5. 반사: 렌더링 방식에 따라 4절 A(포워드 유지) 또는 B(디퍼드로 바꿈).
6. 비 Niagara(5절)로 큐브 빗줄기 교체.

## 1. MF_Wet — 입력·출력과 노드

입력: `BaseColor(V3)`, `Roughness(S)`, `Normal(V3, 접선 공간)`, `Height(S, 없으면 0.5)`, `AO(S, 없으면 1)`, `Porosity(S, 기본 0.6: 흙·콘크리트 1, 쇠·유리 0.1)`.
출력: 같은 4개(BaseColor, Roughness, Normal, + `Specular` 0.5 고정).

| 단계 | 식 | 뜻 |
|---|---|---|
| 젖음 w | `w = MPC.Wet × saturate(N_world.z × 2 − 0.6)` | 윗면이 먼저·많이 젖음. 벽은 덜(아래 2-3절 빗물 줄은 따로) |
| 처마 밑 마름 | `w ×= 1 − dry`, `p ×= 1 − dry`, 파문도 `× (1 − dry)`. dry 는 1-1절(비 가림 지도) | 처마·고가·다리 밑·굴 속은 마른 채 → 「젖은 바닥 / 마른 바닥」 경계가 진짜 같음 |
| 색 어둡게 | `BaseColor × lerp(1, 0.55, w × Porosity)` | 젖은 흙·콘크리트는 진해짐, 쇠·유리는 거의 그대로 |
| 거칠기 | `lerp(Roughness, 0.18, w)` | 번들거림 |
| 웅덩이 p | `p = saturate((PuddleMask(월드 XY / 800 cm) × (1 − Height) × AO − (1 − MPC.Puddle)) × 6) × saturate(N_world.z×4−3)` | 평평하고 낮은 곳(틈·바퀴 자국)부터 참. 비탈·벽엔 안 생김 |
| 웅덩이 표면 | `BaseColor × lerp(1, 0.35, p)`, `Roughness → lerp(…, 0.03, p)`, `Normal → lerp(Normal, 파문, p)` | 물 아래 바닥은 어둡게, 물 표면은 거울처럼 매끈 |
| 파문 | `T_RainRipple_N` 8×8 플립북: 칸 = `floor(Time × RippleFps) mod 64`, UV = 월드 XY / 120 cm(파문 하나 ≈ 손바닥). 세기 `× MPC.Rain` | 비가 그치면 파문 멈춤(웅덩이는 남음) |
| 잔 빗방울(웅덩이 밖) | 같은 플립북을 UV 2배·세기 0.25 로 젖은 면 전체에 `× w × MPC.Rain` | 젖은 아스팔트에 튀는 자잘한 점 |

- 노멀 섞기는 `BlendAngleCorrectedNormals` 대신 **lerp 후 정규화**로 충분(포워드·저사양).
- 텍스처 표본 수: PuddleMask 1 + 파문 2 → 재질당 +3. 저사양 설정(512 노멀) 그대로 둠.
- 벽 **빗물 줄 자국**(옹벽 水抜き穴 밑·처마 밑 벽): 퀵셀 `Leakage` 마스크(`FAB_ASSETS_v10.md` W8)를 월드 XZ 투영으로 `N_world.z ≈ 0` 인 면에만, `× MPC.Wet` 로 어둡게. 두 번째 단계에서.

## 1-1. 비 가림 지도(처마 밑·고가 밑 마름) — `T_RainOcc`

- **무엇**: 플레이 범위를 위에서 내려다본 **「그 칸 위에 있는 가장 높은 면」 높이**(16비트 흑백 1024², 한 칸 0.25 m, 256 m 사방). 지붕·처마·물받이·차양(canopy)·다리 판·역·굴(W_tunnel·포털)·지형이 들어가고,
  빨래 장대·난간·계량기·실외기·간판·전등 같은 **가는 것은 뺌**(밑 땅에 마른 줄이 생기므로).
- **만들기**: `python3 tools/ue/make_rain_mask.py`(4~10초, 결정적). `make_meshes.py`·`make_houses.py` 로 glb 를 다시 쓴 뒤 다시 돌림 → `assets/rain_v10/T_RainOcc.png` + `rain_occ.json`.
  지금 커밋된 것은 이 PR 의 glb(새 가드레일 포함) 기준.
- **가져오기**: `wet_import.py` 가 압축 Grayscale·밉 없음·스트리밍 안 함으로 넣고, 자리 숫자를 `MPC_Weather` 의 `OccX0·OccY0·OccSize·OccZ0·OccZRange` 에 씀(다시 구우면 덮어씀).
- **MF_Wet 안에서**(노드 6개):
  ```
  UV   = (AbsoluteWorldPosition.XY − (OccX0, OccY0)) / OccSize        // 행 = +Y(남). 범위 밖은 Clamp → 가장자리 값
  Occ  = OccZ0 + Tex(T_RainOcc, UV).r × OccZRange                     // 표본 1개, 쌍선형
  dry  = saturate((Occ − AbsoluteWorldPosition.Z − 40) / 30)          // 머리 위 40 cm 넘게 뭔가 있으면 마름, 30 cm 에 걸쳐 부드럽게
  ```
  바람에 날린 비(처마 끝 안쪽 30~50 cm 는 젖음)는 표본을 바람 쪽으로 밀어 한 번 더: `UV2 = UV − Wind.xy × (Occ − Z) × 0.3 / OccSize` 후 `dry = min(dry, dry2)`. 두 번째 단계.
- **알려진 한계**: 한 칸(25 cm)보다 작은 처마 끝은 거침(쌍선형으로 조금 부드러워짐). 옹벽 위 길 바로 밑(벽 발치) 한 칸 폭이 마를 수 있음(70 cm 넘는 단차) — 벽 밑은 실제로도 덜 젖어서 둠.
  세로 벽면은 MF_Wet 이 원래 윗면 위주로 적셔서 영향 적음. 실내 바닥(집 안)은 당연히 마름.
- 확인 그림: `python3 tools/ue/make_rain_mask.py --sheet` → `/tmp/rain_occ_sheet.png`(주황 = 지형보다 40 cm 넘게 높은 가림, 플레이 범위의 약 40 %, 대부분 집 지붕 밑 = 실내).

## 2. 유리창(집·가게·학교 창)

| 항목 | 값 |
|---|---|
| 창 재질 | 불투명 + 아주 낮은 거칠기(0.05) + 금속도 0 + 바탕색 거의 검정(안이 어두움) → **반사가 곧 유리 느낌**. 반투명은 포워드에서 그림자·반사가 약하니 피함 |
| 붙은 물방울 | `T_GlassDrops_N`(UV = 창 1 m 당 1장) 노멀 × `MPC.Rain`. 마스크 R(방울) 자리 거칠기 0.02 |
| 흘러내리는 줄 | `T_GlassDrops_M.G` 를 V 방향으로 `Time × 0.05` 흘림, 노멀 세로 기울기만 살짝. `× MPC.Rain` |
| 김서림·얼룩 | `T_GlassDrops_M.B` 와 퀵셀 `Fingerprints`(W9)로 거칠기 0.05 → 0.3 군데군데. 맑은 날에도 남김(새 유리처럼 안 보이게) |
| 반사원 | 4절 — 창은 반사 캡처가 없으면 그냥 까맣게 보임. 길마다 캡처 필수 |

## 3. AsaDirector 연결(코드, 맥)

- `UMaterialParameterCollection* MPC = LoadObject(…"/Game/Asa/Rain/MPC_Weather")`, `UKismetMaterialLibrary::SetScalarParameterValue(World, MPC, "Rain", Rain)`.
- `Wet` 은 Rain 을 따라가되 **빨리 젖고 천천히 마름**: `Wet += (Rain>0.05 ? +Dt/20 : −Dt/180)`, 0~1. `Puddle` 은 더 느림(+Dt/60, −Dt/400).
  → 비 그친 장면에서도 바닥이 한참 젖어 있음(이 게임 제목 「맑음, 때때로 비」 장면 전환에 맞음).
- 지금 하늘 섞는 `Wet`(= Rain × 0.6) 변수와 이름이 겹치니 MPC 쪽은 `GroundWet` 같은 C++ 변수로.

## 4. 반사 — 렌더링 방식 두 경우

### A. 포워드 유지(지금 설정)

- **SSR 안 됨**(포워드 미지원: SSR·SSAO·접촉 그림자). 반사원은 둘뿐:
  1. **반사 캡처**: 골목 교차점·광장마다 `SphereReflectionCapture`(반지름 8~15 m), 좁은 골목은 `BoxReflectionCapture`(골목 폭 맞춤). 플레이 범위에 약 40~60개.
     정적이라 싸지만 **사람·움직이는 것은 안 비침**, 비 장면·맑은 장면 하늘이 다르면 장 바뀔 때 `UpdateReflectionCaptures` 를 한 번 부르거나 하늘빛 큐브맵만 바꿈.
  2. **평면 반사(Planar Reflection)**: 한 줄 길의 정해진 웅덩이 1~2곳만(예: M1 霧屋辻 광장). 장면을 한 번 더 그려 **fps 가 크게 떨어짐** → 그 장면에서만 켜고 화면 비율 50 %.
     프로젝트 설정 `Support global clip plane for Planar Reflections` 켜야 함(셰이더 재컴파일 한 번).
- 웅덩이 표면 거칠기를 0.03 까지 낮추면 캡처 반사가 또렷해 「물」처럼 보임.

### B. 디퍼드로 바꿀 때(맥이 검토 중)

- **SSR 켜짐**(Post Process Volume → Screen Space Reflections 품질 50 정도). 웅덩이·젖은 바닥·창에 화면 안 물체(사람·불빛)가 비침 → 비 장면 품질이 가장 크게 오름.
  화면 밖 물체는 안 비치니 **반사 캡처는 A 와 똑같이 깔아 둠**(SSR 빈 곳 채움).
- 루멘은 계속 끔(저사양). 루멘 반사 없이 SSR + 캡처 조합.
- 디퍼드에선 MSAA 가 안 됨 → TAA/TSR. 비 줄기 같은 얇은 반투명이 번질 수 있으니 빗줄기는 `Output Velocity` 끔·`Responsive AA` 켬.
- 메모리: G-버퍼만큼 늘어남(LOWSPEC.md 에 다시 잴 것).
- 평면 반사는 B 에서도 비쌈 → 쓰지 않아도 SSR 로 충분한 경우가 많음.

## 5. 비 Niagara(큐브 빗줄기 대신)

| 이미터 | 설정 |
|---|---|
| 빗줄기 | `T_RainStreak`(64×512, 흰색 + 알파) 스프라이트, 속도 정렬(Velocity Aligned), 카메라 둘레 30 m 상자에서 태어남, 낙하 9 m/s + 바람 기울기. 개수는 지금 `RainDensity`(F5/F6/F7) 그대로 곱함 |
| 바닥 튀기 | `T_Splash` 4×4 플립북(0.25 초), 깊이 버퍼 충돌(Collision: Scene Depth)로 빗줄기가 닿은 자리에 생성 → 디퍼드·포워드 둘 다 됨 |
| 처마 물방울(雨だれ) | 집 처마 선(`make_houses.py` 가 아는 처마 끝)에서 굵은 물방울 줄. 처마 선 목록 뽑기는 다음 단계(make_houses.py 는 이번에 안 건드림) |

- 빗줄기 재질: 무조명 반투명(`M_AsaRain` 재사용) + 텍스처 알파. 밤 장면은 가로등 쪽만 밝게 보이게 빛 받는 반투명(Translucency Lighting Mode = Surface Forward)도 고려.

## 6. 텍스처(이미 구움 — `assets/rain_v10/`, 만드는 코드 `tools/ue/make_rain_tex.py`, 7초, 결정적)

| 파일 | 크기 | 내용 |
|---|---|---|
| `T_RainRipple_N.png` | 1024² (8×8, 장당 128) | 빗방울 파문 노멀 플립북, 64장 한 바퀴 이음 |
| `T_GlassDrops_N.png` | 1024² | 유리 물방울 노멀(큰 방울 60·중간 500·잔 3500, 큰 방울은 아래로 처짐) |
| `T_GlassDrops_M.png` | 1024² | R 방울 / G 흘러내린 줄 / B 김서림 얼룩 |
| `T_PuddleMask.png` | 1024² | 웅덩이 분포(약 23 % 흰색, 한 장 ≈ 8 m) |
| `T_RainStreak.png` | 64×512 | 빗줄기 낱장(알파) |
| `T_Splash.png` | 256² (4×4) | 튀는 물방울 왕관 플립북(알파) |
| `T_RainOcc.png` + `rain_occ.json` | 1024² 16비트 | 비 가림 높이 지도(1-1절, `make_rain_mask.py`) |

노멀은 DirectX(언리얼) 방향. 모두 가로세로 반복 이음매 없음.

## 7. 반대 의견

- MF_Wet 을 **공통 부모 재질에 끼우는 건 한 번에 다 바뀌는 큰 수술**: 셰이더 재컴파일(8 GB 맥에서 10~15분)·재질 표본 +3. 먼저 아스팔트·콘크리트 두 재질 인스턴스로 시험하고 넓히는 게 안전.
- 포워드 유지 시 반사는 **정적 캡처**라 사람이 웅덩이에 안 비침 → 「진짜 같은 비」 기대에 못 미칠 수 있음. 디퍼드 + SSR 이 품질은 확실히 나음(대신 메모리·MSAA 손해).
- 비 가림 지도는 25 cm 칸이라 처마 끝선이 살짝 거칠고, 집을 다시 생성할 때마다 다시 구워야 함(잊으면 처마 밑이 엉뚱하게 젖음).
- 텍스처는 제가 코드로 그린 것이라 사진 스캔만큼 자연스럽진 않음. 파문·물방울은 작게 보여서 대개 티가 안 나지만, 창 물방울을 가까이서 보는 장면이 있으면 다듬어야 함.
