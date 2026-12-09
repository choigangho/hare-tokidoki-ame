# 맑음, 때때로 비 — 소리 목록 첫 버전(v10 한 줄 길 기준, 2026-12-09 초안)

짝 문서: `STORY_v10.md`. **아무것도 받지 않았음**(받기 전에 사용자 허락). 링크는 후보일 뿐.

## 0. 원칙

- 라이선스 우선순위: **① CC0**(표기 의무 없음) → ② 직접 합성(`tools/style/bake_sfx.py` 방식) → ③ 상업 사용 OK·표기 불필요(Sonniss 등, CC0 아님) → ④ CC BY(이름 표기). **CC BY-NC(비상업)·출처 불명은 금지.**
- Freesound 는 소리마다 라이선스가 다름(같은 검색에 CC0·CC BY·CC BY-NC 가 섞임). 아래 "검색" 링크는 **CC0 필터를 건 검색**이고, 하나하나 받기 전에 그 소리 페이지의 라이선스를 다시 확인.
- 실존 회사·브랜드 소리 금지: 철도 회사 안내방송(목소리·발차 멜로디), 실제 편의점 입점 차임, 실제 지자체 방송 멜로디는 쓰지 않음 → 직접 만들거나 이름이 안 드러나는 소리만.
- 이미 있는 것(Godot 판, `assets/audio/sfx/`, Kenney·Luka Aleksic CC0): 콘크리트·나무·다다미 발소리 4개씩, 나무·쇠 문, 미닫이, 뚜껑, 봉투, 스위치, 수돗물 고리. **언리얼로 그대로 가져갈 수 있음.**
- 표시: ✅ = 이번에 페이지에서 CC0 확인함, 🔍 = CC0 필터 검색 링크(개별 확인 필요), 🛠 = 합성 권장, ♻ = 이미 있음.

## 1. 날씨(제목이 「비」라 가장 중요)

| 소리 | 어디(STORY 3절 #) | 종류 | 후보 |
|---|---|---|---|
| 비 — 넓은 바탕(약·중·강 3단) | 바깥 전체 | 고리 | 🔍 [rain ambience CC0](https://freesound.org/search/?q=rain+ambience&f=license:%22Creative+Commons+0%22) · ✅ [일본 시골 빗소리·새·벌레(Ina, Nagano)](https://freesound.org/s/361865) |
| 비 — 투명 우산 위 | 우산 펼친 구간(#4~#12) | 고리 | ✅ [우산 위 중간 비(Honolulu)](https://freesound.org/people/YouMightLikeThis/sounds/787954/) · 🔍 [rain umbrella CC0](https://freesound.org/search/?q=rain+umbrella&f=license:%22Creative+Commons+0%22) |
| 비 — 가게 차양(천막·함석) | 번화가 처마·차양 밑, 물건 말리는 곳(#7) | 고리 | 🔍 [rain tin roof CC0](https://freesound.org/search/?q=rain+tin+roof&f=license:%22Creative+Commons+0%22) |
| 비 — 대나무 잎 | 竹林の石段(#4) | 고리 | 🔍 [rain leaves forest CC0](https://freesound.org/search/?q=rain+leaves+forest&f=license:%22Creative+Commons+0%22) |
| 비 — 유리창 안에서 | 地学室(#1) | 고리 | 🔍 [rain window inside CC0](https://freesound.org/search/?q=rain+window+inside&f=license:%22Creative+Commons+0%22) |
| 빗물받이·배수구 콸콸 | 골목 곳곳, 측구 | 점 소리(고리) | 🔍 [gutter drain rain CC0](https://freesound.org/search/?q=gutter+drain+rain&f=license:%22Creative+Commons+0%22) |
| 처마 낙숫물 똑똑 | 비 그친 뒤(#12~#14) | 점 소리 | 🔍 [drip eaves CC0](https://freesound.org/search/?q=water+drip+eaves&f=license:%22Creative+Commons+0%22) |
| 천둥(먼) | 다른 챕터용 | 한 번 | 🔍 [distant thunder CC0](https://freesound.org/search/?q=distant+thunder&f=license:%22Creative+Commons+0%22) |

## 2. 발소리(표면마다 4~6개, 젖은 판 따로)

`finish` 바닥 20종을 묶어 9종으로. 젖은 날은 같은 표면에 "찰박" 층을 더함.

| 표면 | 쓰는 곳 | 후보 |
|---|---|---|
| 콘크리트·아스팔트 | 골목 대부분 | ♻ `step_concrete_0~3` |
| 나무 마루 | 지학실·霧屋·빈집 | ♻ `step_wood_0~3` |
| 다다미 | 빈집·下宿 | ♻ `step_tatami_0~3` |
| 돌계단·돌판 | 竹林の石段, 참배 돌계단 | 🔍 [footsteps stone CC0](https://freesound.org/search/?q=footsteps+stone&f=license:%22Creative+Commons+0%22) · [Kenney Impact Sounds](https://kenney.nl/assets/impact-sounds)(CC0) |
| 철판·철계단 | 구름다리, 아파트 외계단 | 🔍 [footsteps metal stairs CC0](https://freesound.org/search/?q=footsteps+metal+stairs&f=license:%22Creative+Commons+0%22) |
| 흙·자갈 | 텃밭 계단, 경내 | 🔍 [footsteps gravel CC0](https://freesound.org/search/?q=footsteps+gravel&f=license:%22Creative+Commons+0%22) |
| 학교 복도(리놀륨·실내화) | 本館 | 🔍 [footsteps indoor sneakers CC0](https://freesound.org/search/?q=footsteps+sneakers+indoor&f=license:%22Creative+Commons+0%22) |
| 얕은 물·웅덩이 | 暗渠 선반, 젖은 골목 | 🔍 [footsteps puddle CC0](https://freesound.org/search/?q=footsteps+puddle&f=license:%22Creative+Commons+0%22) |
| 대피호 흙바닥 | 防空壕 | 흙·자갈을 낮게 깎아 씀 |

## 3. 기차·건널목

| 소리 | 어디 | 후보 |
|---|---|---|
| 기차 머리 위 통과(굉음 + 덜컹) | ねずみ穴(#8) | 🔍 [train passing overhead CC0](https://freesound.org/search/?q=train+passing+bridge&f=license:%22Creative+Commons+0%22) |
| 지방 전철 차내·덜컹 리듬 | 다른 챕터(역) | ✅ [지방 사철 차내(Saitama)](https://freesound.org/s/88409) — 회사 안내방송이 섞였는지 들어 보고 그 부분 자름 |
| 먼 기차 지나감 | 마을 전체 바탕, 도리이(#13) | 🔍 [train distant CC0](https://freesound.org/search/?q=train+distant&f=license:%22Creative+Commons+0%22) |
| 건널목 종 「캉캉」 + 차단기 | 参道 踏切, 멀리(#8) | 🛠 **합성 권장**: 두 음 번갈아 치는 전자종(약 700/900 Hz 대) — 패턴이 단순해 만들기 쉽고 상표 걱정 없음. 참고용 녹음 ✅ [프랑스 건널목(CC0)](https://freesound.org/people/Sadiquecat/sounds/753070) 은 차단기 모터 소리만 쓸 만함 |
| 역 발차 멜로디·안내방송 | 역 | 🛠 오리지널로만(실제 철도 회사 것 금지) |

## 4. 마을 바탕·지점 소리(DESIGN_WALK 5절 "소리 지도")

| 소리 | 어디 | 후보 |
|---|---|---|
| 개울 물소리(얕은 여울) | 개울가, 暗渠 입구 | ♻ `water_loop.wav`(수돗물 고리) + 🔍 [stream small CC0](https://freesound.org/search/?q=small+stream&f=license:%22Creative+Commons+0%22) |
| 암거 안 물 + 동굴 잔향 | 暗渠(#5) | 개울 소리에 언리얼 리버브 볼륨(Audio Volume)으로 |
| 머리 위 광장 발걸음 | 暗渠(#5) | 발소리 + 저역 필터 |
| 오후 5시 마을 방송 차임 | 마을 전체(#13) | 🛠 **오리지널 멜로디로 합성**(실제 지자체 곡·유명 동요 녹음은 피함) + 확성기 에코 |
| 학교 종(웨스트민스터 차임) | 학교 | 🛠 합성(곡 자체는 1793년, 저작권 없음) |
| 매미·저녁 매미 | 돌계단·경내(#12) | 🔍 [cicada japan CC0](https://freesound.org/search/?q=cicada+japan&f=license:%22Creative+Commons+0%22) — ⚠ 필리핀 녹음 등 CC BY 가 섞여 있음 |
| 가을벌레 | 다른 챕터(밤) | ✅ [일본 벌레 소리(Kashiwa, Chiba)](https://freesound.org/people/RutgerMuller/sounds/365257) |
| 까마귀 | 빈집·텃밭(#11) | 🔍 [crow CC0](https://freesound.org/search/?q=crow+caw&f=license:%22Creative+Commons+0%22) (itch.io "Noisy Crows" 는 CC BY 4.0 → 표기 필요) |
| 먼 관악기 연습 | 本館 복도(#2) | 🛠 직접 연주 녹음 또는 합성(곡은 오리지널) |
| 상점가 스피커 방송 | 번화가 전봇대 스피커(#7) | 🛠 오리지널 짧은 음악 + 저역·고역 자른 스피커 효과 |
| 라디오·커피 그라인더·문 종 | 霧屋(#6) | 🔍 [coffee grinder CC0](https://freesound.org/search/?q=coffee+grinder&f=license:%22Creative+Commons+0%22) · 🔍 [shop door bell CC0](https://freesound.org/search/?q=shop+door+bell&f=license:%22Creative+Commons+0%22) |
| 집 안 TV 새는 소리 | 아파트 외복도(#9) | 🛠 말소리 없는 웅얼거림 합성(실제 방송 녹음 금지) |
| 축제 가마 행렬 함성 | 다른 챕터(신사 축제) | ✅ [浅草 가마 행렬(Tokyo)](https://freesound.org/people/manuke/sounds/315903) |
| 형광등 웅 | 지학실·복도 | 🔍 [fluorescent hum CC0](https://freesound.org/search/?q=fluorescent+hum&f=license:%22Creative+Commons+0%22) |
| 자판기 웅·캔 떨어짐 | 골목 | 🔍 [vending machine CC0](https://freesound.org/search/?q=vending+machine&f=license:%22Creative+Commons+0%22) |

## 5. 시오리·카메라·손에 닿는 것

| 소리 | 어디 | 후보 |
|---|---|---|
| 필름 카메라 셔터 + 필름 감기 레버 | 사진 찍을 때(게임 핵심) | 🔍 [film camera shutter CC0](https://freesound.org/search/?q=film+camera+shutter+advance&f=license:%22Creative+Commons+0%22) — **가장 중요한 소리, 여러 개 들어 보고 고름** |
| 비닐우산 펴기·접기·털기 | #4, #12 | 🔍 [umbrella open CC0](https://freesound.org/search/?q=umbrella+open&f=license:%22Creative+Commons+0%22) |
| 숨(뛴 뒤), 옷 스침 | #11~#12 | 🔍 [breathing female CC0](https://freesound.org/search/?q=breathing+running&f=license:%22Creative+Commons+0%22) — 대사 목소리는 아직 없음(자막만) |
| 철문·뚜껑문·랜턴 | 防空壕(#10), 빈집 | ♻ `metal_open/close`, `lid_open/close` + 🔍 [heavy metal door CC0](https://freesound.org/search/?q=heavy+metal+door+creak&f=license:%22Creative+Commons+0%22) |
| 암실: 현상 탱크 흔들기·안전등 스위치 | 地学室 준비실 | ♻ `switch.wav` + 🔍 [liquid tank shake CC0](https://freesound.org/search/?q=liquid+shake+container&f=license:%22Creative+Commons+0%22) |

## 5-1. 연출 규칙(D0~D6)용 후보 — 페이지에서 라이선스 직접 확인함(2026-12-09), 아직 안 받음

장면표 SCENES_v10.md 0-1절의 연출에 걸린 소리. **받기 전 사용자 허락.** CC BY 는 표기만 하면 되지만 CC0 를 먼저 씀, BY-NC 는 제외.

| 소리 id | 쓰는 연출 | 1순위 | 2순위 / 대안 |
|---|---|---|---|
| `shutter_film` + `film_advance` | D0 셔터·D5 장 전환 | [analog camera wind and shutter click #2](https://freesound.org/s/170139) — jgrzinich, **CC0**, 19.6초, 수동 필름 카메라 4대(감기 레버+셔터) → 잘라서 셔터·감기 따로 | [MrM_OldShutter_Nikon2020](https://freesound.org/people/mrmccormack/sounds/116609) — **CC0**, 옛 니콘 셔터 / [nikonf4](https://freesound.org/people/Heigh-hoo/sounds/16071) — **CC0**(모터 감기라 레버 소리는 아님, 셔터만 씀) |
| `vending_hum` | D4 찻집 앞 자판기(2026 켜짐·2036 꺼짐) | [Insides of a Fridge 1](https://freesound.org/people/unfa/sounds/162322/) — unfa, **CC0**, 69초, 오래된 가게 냉장고 압축기(안에서 녹음 → 저역만 남겨 바깥 소리로) | 합성(저음 웅 + 가끔 압축기 딸깍) |
| `boiler_room_hum` | D4 목욕탕 뒤(2026만) | [Room Tone Medium Control Low Hum](https://freesound.org/people/gchase/sounds/144046) — **CC0**, 2분 14초, 기계 랙 웅웅(보일러 아님 → 저역 강조·창살 너머 필터) | [Furnace Room 1](https://freesound.org/s/379741)·[4](https://freesound.org/people/magnus589/sounds/379738) — magnus589, **CC BY 4.0**, 학교 지하 보일러실(진짜 보일러, 표기 필요). ✗ [furnace_winter](https://freesound.org/people/sanus_excipio/sounds/333667/) 는 BY-NC 라 제외 |
| `radio_low` | D4 霧屋(2026만) | **합성**: AM 잡음 + 우리가 만든 짧은 멜로디·알아듣기 힘든 낮은 말소리(실제 방송·곡은 권리 문제) | — |
| 발소리 묶음(돌·콘크리트·철계단·자갈·복도·물) | D3 발소리 두 벌 | [Kenney Impact Sounds](https://kenney.nl/assets/impact-sounds) — **CC0**(위 6절, 콘크리트·나무 등 일부만, 젖은 판·철계단 부족) | [Footsteps on different surfaces](https://opengameart.org/content/footsteps-on-different-surfaces) — congusbongus, **CC BY 3.0**, 콘크리트·자갈·철·타일·물·나무 / 부족분은 맥에서 직접 녹음(폰 녹음 + 신발 두 켤레 = 세키네·시오리 구분) |

- 시오리 발소리는 같은 묶음을 **음높이 +2~3반음·볼륨 0.7·로퍼 느낌 굽 소리**로 따로 만들어 구분(D3). 2036 엔 그 채널을 아예 안 틂.
- 받으면 `assets/audio/CREDITS.md` 에 번호·작성자·라이선스 한 줄씩(CC0 도 적어 둠).

## 6. 묶음으로 한 번에 받을 곳(받기 전 허락)

| 이름 | 라이선스 | 메모 |
|---|---|---|
| [Kenney 오디오 묶음](https://kenney.nl/assets/impact-sounds) | CC0 | 이미 일부 씀. 발소리·충돌 |
| [Sonniss GDC 묶음](https://gdc.sonniss.com/) | 상업 사용 OK·표기 불필요(**CC0 아님**, 원본 재배포 금지) | 2026년판 약 7.5 GB — 8 GB 맥 디스크 여유 먼저 확인. 비·도시 바탕이 품질 좋음 |
| Freesound(위 링크들) | 소리마다 다름 | 받을 때 `assets/audio/CREDITS.md` 에 소리 번호·작성자·라이선스 한 줄씩 |

## 7. 언리얼 쪽 메모

- 바탕 소리는 구간마다 **Audio Volume + 리버브**(暗渠·防空壕·번화가 처마 밑·교실 4종)로 바뀌게.
- 비 세기 = 한 변수(0~1)로 바탕·우산·지붕·낙숫물 볼륨을 같이 움직임(MetaSound 하나) → 스토리의 "비 그치기 전에" 연출을 한 줄로 조절.
- 발소리 표면은 피지컬 머티리얼로 판정(Godot 판 `surface` 메타와 같은 이름 쓰기).

## 8. 반대 의견

- **CC0 필터 검색은 개별 보증이 아님**: 필터가 걸려도 업로드 뒤 라이선스가 바뀐 경우가 있음. 받을 때마다 페이지 확인 + 기록이 귀찮지만 필수.
- **일본 냄새가 나는 소리(건널목·5시 차임·역)는 공짜 녹음이 거의 다 실제 회사·지자체 것** → 합성이 맞지만, 합성은 싸구려처럼 들릴 위험. 처음 몇 개는 시간을 들여 다듬어야 함.
- **Sonniss 7.5 GB 는 8 GB 맥에 부담**: 디스크·인덱싱 시간. 필요한 폴더만 골라 받는 편이 나음.
- 목소리(시오리 대사)는 일부러 뺐음 — 성우를 쓰면 비용·권리 문제가 커서, 자막만으로 가는 걸 기본으로 제안.
