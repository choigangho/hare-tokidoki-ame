# 하늘과 시간대

하늘, 햇빛, 안개, 창 불빛은 `game/world/weather/Sky.gd`(HareSky) 한 곳에서 섞어 넣는다. 바람과 비는 [날씨](WEATHER.md)를 본다.

## 부르는 방법

- `town.set_weather("shower")` 또는 `town.set_air(번호)`: 22초에 걸쳐 옮겨 간다. 촬영 모드(`preview`)와 켠 직후에는 한 번에 바뀐다.
- `town.sky.set_hour(21.)`: 날씨는 두고 시각만 바꾼다. 비 오는 밤도 된다. 음수를 넣으면 번호에 딸린 시각으로 돌아간다.
- 실행 옵션: `--weather night`, `--hour 5`, `--day 20`(하루가 20분에 흐름). 기본은 시각이 흐르지 않는다.
- 게임 안: F7 하늘 번호, F11 시각.

| 번호 | 날씨 이름 | 모습 |
|---|---|---|
| 0 | clear | 맑은 낮 |
| 1 | cloudy | 흐림 |
| 2 | drizzle, baiu | 비 |
| 3 | after | 비 갠 뒤 |
| 4 | dusk | 해 질 녘. 해가 9도 높이 |
| 5 | shower | 소나기. 검은 비구름 밑으로 지평선만 밝음 |
| 6 | typhoon | 태풍. 낮은 조각구름이 빠르게 지나감 |
| 7 | dawn | 새벽. 해 뜨기 20분쯤 전 |
| 8 | morning | 아침. 해가 17도 높이 |
| 9 | night | 달밤 |
| 10 | fog | 해무 |
| 11 | (시각이 흐를 때만) | 해가 진 뒤의 노을 |

빛의 기본값은 `Alley.AIR`와 `HareLook.AIR`, 구름과 안개와 불빛은 `HareSky.LOOKS`에 있다. 번호를 더하면 세 표와 `HareWeather.PLAIN`, `HareRoom.AIR`에 한 줄씩 넣는다. 맑은 낮(0)과 비(2)의 빛은 상점가 입구를 맞추는 기준이라 따로 바꾸지 않는다.

## 만든 방법

- 해가 낮을 때의 하늘은 `tools/sky/bake.py`가 공기, 먼지, 오존이 빛을 흩고 삼키는 양을 셈해 `assets/sky/air.png`에 담은 것이다. 해 반대편의 푸른 지구 그림자와 그 위의 분홍 띠가 식에서 나온다.
- 뭉게구름은 바닥에 드리우는 구름 그늘과 같은 그림에서 두께를 세워 만든다. 그래서 구름과 그늘의 자리가 맞는다. 반쪽 해상도로 그린다.
- 해의 자리는 오노미치의 8월 8일로 셈한다. 해는 5시 23분쯤 뜨고 19시 2분쯤 진다.

## 구름 그림자

뭉게구름이 보는 사람과 해 사이를 지나면 햇빛(`town.sunlight`)을 직접 줄인다. 하늘빛은 그대로라 볕과 그림자만 옅어지고, 재질마다 그림을 더 읽지 않는다. 눈앞보다 더 가려진 먼 곳은 `Contact.gdshader`가 어둡게 덮는다. 가려진 몫은 `town.sky.passing(자리)`(0~1)로 읽는다. 이 식은 `Contact.gdshader`의 `shade_cloud`와 같으니 고칠 때 함께 고친다. 흐린 날, 비 오는 날, 달밤에는 쓰지 않는다.

## 기준으로 삼은 자료

- 박명: 해가 지평선 아래 6도까지는 바깥일을 할 만큼 밝고 일등성이 보인다. 12도까지 바다의 수평선이 보이고 18도에서 캄캄해진다([국립천문대](https://eco.mtk.nao.ac.jp/koyomi/wiki/C7F6CCC0.html)). 새벽과 해 진 뒤는 4도 아래로 잡았다.
- 해무: 앞이 1km도 안 보이면 안개라고 한다. 세토 내해에서는 따뜻한 공기가 차가운 바다 위로 올 때 생긴다([웨더뉴스](https://weathernews.jp/news/202504/190065/)). 게임에서는 골목 끝이 가려지도록 이보다 훨씬 짙게 두었다.
- 하늘빛의 식: S. Hillaire, A Scalable and Production Ready Sky and Atmosphere Rendering Technique(2020). 오존의 붉은 빛 몫만 화면 색에 맞춰 키웠다.

## 밤의 불빛

`game/world/weather/Lamps.gd`. 하늘이 어두워지면(`roof` 가 .37 아래) 등갓이 밝아지고, 가까운 여섯 개만 그림자까지 있는 조명으로 길을 비춘다. 비 오는 낮에는 켜지지 않는다.

- 거리 소품의 등(`pole_lamp`, `pole_lamp_slim`, `lane_pole_lamp`, `lamp_tilt`, `lamp_hook`)은 저절로 찾는다.
- 코드로 빚은 가로등은 짓는 자리에서 `HareLamps.mark(self,등의 가운데,등의 크기)` 를 부른다.
- 등이 14 m 안에 없는 전봇대에는 보안등을 단다. 낮 모습은 사진에 맞춰 두었으므로 이 등은 어두울 때만 보인다.
- 창과 가게 안의 불은 재질 쪽 몫이다. 지금 세기는 `town.sky.state.lamp`(낮 0, 밤 1.15)로 읽는다.

## 번개

소나기와 태풍에서 비가 세찰 때(`pour` .55 이상)만 구름 속이 번쩍인다. 소나기는 16~48초, 태풍은 35~90초에 한 번이고, 한 번에 두 번만 약하게 깜박인다. `--no-lightning` 으로 끈다.

- `town.sky.struck(at: Vector3, far: float, power: float)`: 번쩍이는 순간에 나온다. `at` 은 번개가 친 자리, `far` 는 거리(m), `power` 는 0~1. 천둥은 `far/340` 초 뒤에 울린다.
- `town.sky.strike(far, way)`: 원하는 때에 번개를 친다. `way` 는 방위(도)
