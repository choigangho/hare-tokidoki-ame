# 소리 이름표(Godot 판, `game10/Sound10.gd`)

소리 파일은 **이름만 맞춰 두면** 코드를 안 고쳐도 남. 없는 이름은 조용히 넘어감.
찾는 순서: `game10/data/audio/fx/` → `assets/audio/foley/` → `assets/audio/sfx/`. 같은 소리 여러 벌은 `<이름>_0`, `_1` …(번갈아, 같은 것 두 번 연속 안 남, 음높이 ±3 %).

## 버스(`default_bus_layout.tres`)

| 버스 | 무엇 | 효과 |
|---|---|---|
| Ambient | 비 4겹, 바탕 고리(`assets/audio/beds/`) | 저역 통과: 실내면 1.4 kHz 로(바깥 비가 벽 너머로 먹먹하게) |
| SFX | 발소리, 효과음, 손·문 | 울림(방마다) |
| Voice | 목소리(`play_voice`) | 울림(방마다) |
| Music | 음악 | — |

설정 화면(UiSettings)의 Master·Music·Ambient 볼륨이 이 버스에 먹음.

## 방 울림

`interiors_out.json` 방 106개를 바닥·쓰임으로 나눔: 마루(wood)·다다미·학교·콘크리트·타일(목욕탕)·방공호. 플레이어가 들어가면 SFX·Voice 울림과 Ambient 저역 통과가 0.4초쯤에 걸쳐 바뀜.
방공호는 울림·바탕을 더하지 않음 — 흐느낌 원본(`shiori_sob_shelter`, 15초, 목소리 스레드 /mnt/project-files/audio/voice/shiori/sob/)을 그대로 씀(사용자 2026-12-11: 가공판 별로). 방마다 바탕이 필요하면 `ROOM_BED` 에 이름만.

## 다른 코드에서 부르기

```gdscript
Sound10.shared.play_fx("door_stuck", 0.9, 자리)                      # 자리 없으면 2D
var sob := Sound10.shared.play_voice("shiori_sob_shelter", 자리, 0.9)         # Voice 버스, 방 울림 받음
Sound10.shared.set_bed("이름", 0.5, 3.0)                      # 바탕 볼륨을 3초에 걸쳐. -1 이면 다시 저절로
```

## 구조(2026-12-11 정리)

`Sound10`(파사드) 밑에 부품: `game10/sound/` 의 `SoundRooms10`(방 울림)·`SoundSteps10`(발소리)·`SoundRain10`(비)·`SoundBeds10`(바탕)·`SoundHands10`(손)·`SoundDoors10`(문)·`SoundWallRub10`(벽 쓸림)·`SoundBunker10`(형광등·손전등·물방울). 파일 찾기 `SoundLib10`, 표 읽기 `SoundTable10`.
**숫자는 전부 `game10/sound/events.json`**(크기는 dB, 0 = 원본): 버스 이름·파일 찾는 곳·발소리·비 섞기·방 울림·손동작 시간표·문·형광등. 소리 크기를 바꾸려면 코드 말고 표만.
새 소리 이름 하나만 더할 땐 `events.events.<이름>` 에 `db`·`pitch_jitter`·`bus`·`max_distance`(없으면 0 dB, ±3 %, SFX), 부르기는 `Sound10.shared.play_event("이름", 자리)`. 옛 `play_fx(이름, 선형볼륨, 자리)` 는 그대로 됨.
**검사**: `python3 tools/sound/check_events.py`(표 모양·dB 범위·이름 오타 검사, CI 에서도 돎) — 표가 부르는 이름 중 파일이 없는 것·이 문서에 안 나온 것을 점검표로 보여 줌(`--report 파일.md`, `--strict` 면 빠진 파일도 실패).

## 필요한 소리 이름(✓ = 파일 있음)

| 이름 | 언제 | 상태 |
|---|---|---|
| grab_small / put_small | 손동작 take / place (손 닿는 순간) | ✓ 3벌씩 |
| touch_surface | reach(문 손잡이·벽) | ✓ |
| key_in, key_turn | key_turn | ✓ 2·3벌 |
| lid_open | open_box | ✓ |
| page_flip | flip | ✓ 3벌 |
| tap_turn | faucet | ✓ |
| pour, tank_slosh, clip_snap | pour, tank_invert, clip_print(암실) | ✓ |
| tape_peel, tape_press | label(떼고 붙이기) | ✓ |
| umbrella_open / umbrella_close | 손 자세가 우산으로 / 우산에서 | ✓(자동 버튼 우산) |
| notebook_open / notebook_close | 노트 자세 | ✓ |
| bag_pick | 가방 자세 | ✓ |
| keys_jingle, lantern_pick | 열쇠·랜턴 자세 | ✓ |
| wood_open/close, metal_open/close, slide_open/close | 문(Door10 tag 로 나눔: metal·iron·bunker·hatch → metal, slide·glass·kiri → slide) | ✓ |
| door_stuck | 녹슨 문 덜컥 | ✓ 2벌 |
| cam_raise, cam_lower, cam_focus, shutter_film, cam_mirror_return, cam_shutter_dry, film_advance, cam_lever_return, cam_lever_stuck, cam_rewind_pull, cam_door_open, cam_cartridge_in, cam_film_leader, cam_door_close | 필름 카메라(FilmCamera `sound` 신호, `cam_` 붙은 것 먼저) | ✓ 14개 모두 `cam_` 이름으로(맥 data 의 옛 shutter_film·film_advance 보다 먼저 찾아짐) |

손·카메라 소리 파일은 `assets/audio/foley/`(출처·자른 곳 `CREDITS.md`). 미리 듣기 판: https://claude.ai/artifact/SGGG6Y9HikkfVvXiW6fqhU

## 방공호(2036 흐름: 삐걱 철문 → 불 안 켜짐 → 물자 뒤지기 → 뒤에서 흐느낌)

| 이름 | 언제·부르는 법 |
|---|---|
| fluo_switch(3), fluo_start(2), fluo_fail(2), fluo_flicker(3), fluo_off, 바탕 beds/fluo_hum | `Sound10.shared.light_switch(자리, 켜짐?)` — 켜짐이면 점등관 깜빡 → 웅 소리 고리, false 면 깜빡이다 죽음. `light_off(자리)`, `light_flicker()`. 켜져 있으면 10~30초마다 40 % 로 깜빡 |
| torch_click(4), torch_dead | `torch(켜기?, 헛딸깍?)` — 손전등 |
| rummage(11) | `play_fx("rummage", 1.0, 자리)` — 상자 끌림(0~2)·종이상자 열기(3~5)·상자 만지작(6~10), 방 울림 들어 있음 |
| turn_scuff(3) | 구두가 콘크리트에서 스윽 도는 유턴(뒤돌아봄) |
| can_drop(2) | 쥐던 캔이 떨어져 몇 번 튀고 멈춤(0 짧게, 1 조금 굴러감) |
| stand_up(2) | 쪼그렸다 일어남·앉음(구두 무게 옮김 + 옷) |
| step_bunker(9) | 방공호 방 안에선 플레이어 발소리를 콘크리트 위 가죽 구두 + 방 울림으로 저절로 |
| drip(4) | 방공호 방 안에서 4~11초마다 멀리(3 m) 한 방울, 저절로 |
| wall_rub(고리) | 어디서나: 어깨 높이 좌우 0.31 m 안에 벽 + 걷는 중이면 옷 쓸림이 그 벽 자리에서(속도 따라 볼륨·음높이) |

흐느낌(`shiori_sob_shelter`)엔 여전히 울림·바탕을 더하지 않음. 불이 안 켜지는 흐름이면 웅 소리도 안 남 → 흐느낌 뒤 정적이 그대로 삶.

## 방공호 단편 영화(주인공·심리 소리, 조립은 「방공호 단편 영화 만들기」 스레드)

| 이름 | 무엇 |
|---|---|
| beds/film_drone_low · film_drone_hollow · film_drone_rumble | 낮은 진동 고리(30·28·28초). `set_bed("film_drone_low", 0~1, 초)` 로 서서히 |
| heart_beat · beds/heart_loop(70 bpm) | 심장 |
| beds/breath_calm · breath_shaky · breath_gasp_0~1 | 주인공 숨(차분 고리·떨림·헉). **임시** — 세키네 목소리와 맞추려면 목소리 스레드에서 녹음 권장 |
| torch_rattle | 손전등 쥔 손 떨림(작은 부품 달그락 고리, 떨림 세기에 볼륨을 묶을 것) |
| bunker_door_creak_0~2 | 철문 길게 삐걱(3.1·3.4·1.8초) |
| cloth_move_0~3 | 주인공 옷 스침 |

### 방공호 압박감(사용자 2026-12-11 확정 방향)

소리라기보다 귀 막은 듯한 압력(30~50 Hz + 옅은 70~130 Hz, 합성 `tools/sound/make_pressure.py`). **절정(크레센도·쿵·스팅어·빨라지는 심장)은 사용자 결정으로 아예 뺌(2026-12-11).**
- `beds/bunker_pressure.ogg` — 1단계 고리(RMS −36 dBFS). 방에 있을 때부터 `set_bed("bunker_pressure", 1.0, 3.0)`.
- `bunker_pressure_scene.wav`(19초) — 흐느낌 시작 = 4초. 0~9초 1단계 → 흐느낌 5초째부터 아주 서서히 +8 dB(처음엔 거의 안 오르고 끝으로 갈수록) → 18.6초(흐느낌 14.6초, 울음 그친 직후 = 고개 드는 순간) 최고치에서 30 ms 만에 0. 이걸 쓸 땐 고리 바탕은 끄고, 끊기는 순간 다른 바탕도 전부 0 으로(완전한 정적).
- 작은 스피커로는 거의 안 들림 — 헤드폰으로 확인.
