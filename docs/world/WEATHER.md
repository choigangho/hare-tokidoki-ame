# 날씨

날씨는 `game/world/weather/Weather.gd`(HareWeather) 한 곳에서 정한다. 비, 바람, 젖음, 구름, 소리는 여기서 내보낸 값을 읽기만 한다.

## 부르는 방법

- `town.set_weather("typhoon")`: 하늘까지 함께 바꾼다. 이름은 `HareWeather.KINDS`에 있다.
- `town.set_air(번호)`: 하늘 번호로 부른다. 번호와 시간대는 [하늘과 시간대](SKY.md)에 있다.
- 실행 옵션: `--weather shower`, `--pour 0.8`(비의 세기를 붙박음), `--wind 9@90`(풍속 9m/s, 동쪽에서 부는 바람).
- 게임 안: F7 하늘, F11 시각, F9 비의 세기, F10 비의 종류.

## 셰이더에서 읽는 값

`project.godot`의 전역 값이라 재질마다 넣지 않아도 된다. 바람은 `Breeze.gdshaderinc`를 포함하고 `breeze(자리)`, `sway(...)`, `wind_speed(자리)`를 쓴다.
`TIME`에 풍속을 곱하면 바람이 바뀔 때 물건이 튄다. 흔들림에는 `wx_run.z`를 시계로 쓴다.

| 이름 | x | y | z | w |
|---|---|---|---|---|
| `wx_wind` | 불어 가는 방향(동) | 불어 가는 방향(남) | 평균 풍속 m/s | 돌풍의 폭 0~1 |
| `wx_run` | 돌풍 무늬가 흐른 거리(동) | (남) | 흔들림의 시계 | 바람개비 각도 |
| `wx_rain` | 빗방울이 밀린 거리(동) | (남) | 눈앞의 바람(동) | (남) |
| `wx_cloud` | 구름 그림이 흐른 몫 | | | |
| `wx_wet` | 젖음 0~1 | 비의 세기 0~1 | 비가 내리면 1 | |

GDScript에서는 `town.weather`의 `wind`, `pour`, `wet`, `speed_at(자리)`와 `changed` 신호를 쓴다. `speed_at`은 셰이더와 같은 돌풍을 돌려준다.

## 화면에 그리는 곳

| 파일 | 맡은 것 |
|---|---|
| `Rainfall.gdshader` | 가까운 빗줄기, 튀는 물, 처마와 잎 끝의 물방울 |
| `Contact.gdshader` | 먼 비, 센 비의 장막, 바닥을 쓸고 가는 물보라 |
| `Mirror.gdshader` | 젖은 바닥과 웅덩이의 비침, 비친 모습을 일그러뜨리는 물결 |
| `Finish.gdshaderinc` | 재질이 젖고 마르는 모습 |
| `Puddle.gdshaderinc` | 물이 고이는 자리. 위의 셋이 함께 읽으므로 웅덩이 모양은 여기서만 고친다 |

보통 비는 웅덩이의 비침과 물결로, 센 비는 장막으로 보인다. 센 비에서 빗줄기를 굵게 하면 실제 폭우와 멀어진다.

## 소리

`Sound.gd`(HareWeatherSound)가 바람 셋(트인 곳, 나뭇잎, 틈바람)과 비 넷(약한 비, 센 비, 지붕, 처마 물방울)을 섞는다. 크기는 모두 `mix()` 한 곳에서 정한다.

- 바람은 `speed_at`을 따르므로 눈앞의 나무와 같은 돌풍에 커진다. 가까운 녹나무 세 그루는 저마다 자기 자리의 돌풍을 낸다.
- 듣는 자리는 지붕 높이 지도(Cover.gd)로 잰다. 지붕 밑, 처마 앞, 바람을 막는 담 뒤가 다르게 들린다.
- 방마다 막히는 정도는 `ROOMS`에 적는다. 방을 새로 만들면 한 줄 더한다(`tests/CheckSound.gd`가 빠진 방을 알려 준다).
- 들어 볼 견본: `Godot --headless --path game --script res://tests/CheckSound.gd -- --record 폴더 번호`
- 실제 마을의 자리마다 들리는 소리: `python3 tools/agent/render.py --script res://tests/HearTown.gd -- --hear 폴더 --pour 0.7`(맥, 지붕 높이 지도를 찍어야 한다)

## 기준으로 삼은 관측

기상청 후쿠야마(福山) 관측소. 오노미치에서 가장 가까운 유인 관측 자료다.

- 평년(1991~2020): 한 해 비 1171.7mm, 7월 198.0mm로 가장 많고 1월 38.5mm. 월평균 풍속은 1.5~1.8m/s로 약하고 북북동풍이 가장 잦다.
- 여름 맑은 날(2025-08-03, 08-24): 밤에는 북쪽에서 0.4~1.6m/s, 아침 8~9시 무렵 바뀌어 낮에는 남~남남서 2~4m/s, 저녁 8시쯤부터 1m/s 안팎으로 잦아든다.
- 장마 폭우(2018-07-06): 한 시간 26.5mm, 하루 187.0mm(관측 1위)인데 풍속은 0.1~3.9m/s다. 센 비라고 늘 바람이 세지는 않다.
- 태풍(2022-09-19): 오전 동풍 5.5~8.0m/s, 낮 1시 무렵부터 1m/s 안팎, 저녁 5시 20분 남서풍으로 돌며 순간 11.4m/s. 순간풍속은 평균의 1.5~2배였다.
- [기상청 비와 바람 계급표](https://www.jma.go.jp/jma/kishou/books/amekaze/amekaze2026.pdf): 10~15m/s에서 나무 전체와 전선이 흔들리기 시작한다. 한 시간 20mm부터 우산을 써도 젖고, 50mm부터 물보라로 둘레가 허옇게 된다.

자료: [평년값](https://www.data.jma.go.jp/stats/etrn/view/nml_sfc_ym.php?prec_no=67&block_no=47767&year=&month=&day=&view=), [2018-07-06](https://www.data.jma.go.jp/stats/etrn/view/hourly_s1.php?prec_no=67&block_no=47767&year=2018&month=7&day=6&view=), [2022-09-19](https://www.data.jma.go.jp/stats/etrn/view/hourly_s1.php?prec_no=67&block_no=47767&year=2022&month=9&day=19&view=)

게임에 맞춰 줄이거나 바꾼 것: 소나기 한 차례는 9분, 태풍은 14분이다. 바닥이 마르는 데는 볕에서 7분쯤 걸린다. 태풍의 풍속은 관측보다 조금 센 9m/s로 두었다.

## 바다

`Channel.gdshader`(수면)와 `Coast.gdshader`(맞은편 뭍과 섬)는 `wx_wind`, `wx_run`, `wx_wet`과 하늘 그림, 해의 빛깔을 읽는다. 하늘이나 시각을 바꾸면 따로 손대지 않아도 바다가 따라간다.

- 물결은 바람이 부는 물길을 1.5km로 잡은 SMB 식을 따른다. 유의파고는 풍속의 .02배쯤(3m/s에 6cm, 9m/s에 18cm)이고 가장 센 물결의 길이는 `.8*풍속^(2/3)`m다. 큰 바다의 너울은 없다.
- 돌풍이 6m/s 안팎을 넘는 자리부터 흰 파도가 부서지고, 10m/s를 넘으면 거품이 바람을 따라 늘어진다. 굵은 비는 25cm보다 짧은 물결을 누른다.
- 해가 약하면(빛의 세기 .5 아래) 수면의 햇빛 반짝임을 끈다. 달빛을 넣을 때는 `light()`의 `open_sun`을 함께 고친다.
- 수면은 `HareCover.SEA` 층에 있어 보는 사람을 따라다니는 반사 상자를 받지 않는다.
- 배와 등대, 맞은편 뭍이 물에 비친 모습은 `harbor/Afloat.gd`가 물 밑에서 올려다본 그림을 따로 찍어 만든다. 부두 둘레 70m 안에서만 켜지고, 멀리서는 셰이더의 어림으로 넘어간다. 바람이 멎을수록 또렷하고 세지면 부서진다.
- 매어 둔 배와 부표는 `HareAfloat.pose()`를 따라 흔들린다. 구르는 폭이 풍속을 따라 커진다.
