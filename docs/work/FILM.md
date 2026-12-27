# 조작하지 않는 장면

새 게임의 이야기 사이에 들어가는 3D 장면은 미리 찍은 영상이 아니라 **게임 안에서 바로 그린다**. 인물, 차, 길을 놀이 장면과 함께 쓰므로 모습이 저절로 이어지고, 대사와 옷을 나중에 갈아 끼울 수 있고, 화면 크기에 맞춰 선명하다.

```sh
"$bin" --path game res://story/scenes/parking/Parking.tscn                          # 보기. Enter 를 길게 누르면 건너뛴다
"$bin" --path game res://story/scenes/parking/Parking.tscn -- --at 18,28.6 --keep /tmp/a.jpg     # 그 순간만 한 장씩
"$bin" --path game res://story/scenes/parking/Parking.tscn -- --frames /tmp/f --from 0 --to 15 --fps 24   # 영상으로 만들 그림
```

클라우드에서는 Vulkan(lavapipe)으로 네 토막을 함께 찍으면 854x480 1분이 15분쯤 걸린다. 소리는 `cues` 목록을 따로 섞는다.

## 새 장면 만들기

- 무대는 `game/story/shared/Stage.gd`를 물려받는다. 재질, 상자, 등, 밤하늘이 들어 있다.
- `game/story/scenes/Film.gd`를 물려받아 `set_stage()`에서 `shots`(카메라), `cues`(소리), `lines`(대사 JSON)를 채우고 `act(때)`에서 그 순간의 모습을 맞춘다. 모든 것이 때만으로 정해져 어디로 건너뛰어도 같다. 끝나거나 건너뛰면 `finished`를 알린다.
- `game/story/shared/Acting.gd`가 연기 줄이다. UAL 동작을 바탕에 깔고 발 디딜 자리, 손 뻗을 자리, 보는 곳, 몸 기울기, 손가락을 얹는다.
- `Person.gd` 인물(`stranger` 죽은 남자, `husband` 주인공), `Car.gd` 주인공 차(열리는 트렁크, 등, `solid()` 충돌 모양). 놀이 장면도 이것을 쓴다.
- 인물은 `python3 tools/story/people/make.py 이름`이 거리 함수로 빚는다(NumPy, SciPy, scikit-image). 뼈 이름은 `UAL1_Standard.glb`와 같다. 얼굴과 옷은 임시 모습이다. 사진 속 `mother`, `child`는 사진을 다시 찍을 때만 만든다.

## 밤 주차장

**이 장면은 이야기에서 뺐다**(2026-12-27 사용자 결정). 차, 인물, 연기 줄의 보기로만 남겨 둔다. 새로 만들지는 살인 장면이 정해진 뒤에 본다.

`lines.json`의 대사는 임시다. `text`와 때를 고치면 자막과 입 모양이 따라간다. `voice`는 목소리를 넣을 자리이고 아직 읽지 않는다. 소리는 `tools/story/scenes/parking_sound.py`가 계산으로 만든다.

## 산길에서 사람을 친다

`scenes/strike`. 새 게임의 첫 장면이고 끝나면 `scenes/drive`로 이어진다. 졸다가 삽을 짚고 선 남자를 치고, 신고하려다 술 때문에 못 하고, 한참 망설이다 스스로 트렁크에 싣는다. 다른 차는 나오지 않는다(2026-12-27 사용자 결정: 불빛에 쫓겨 싣는 것은 비현실적). 끌기와 들어 올리기는 한 발씩, 나눠서 한다. 대사는 없다. 좌표는 차가 멈춘 자리가 원점이고(길 거리 s -186) 앞이 -Z다.

- 남자(`stranger`)의 옷과 손에는 흙이 묻어 있다(`mud`). 손톱은 멀쩡하다(2026-12-27 사용자 결정: 삽이 있었다).
- 친 뒤의 차는 `HareStoryCar.wreck()`이다. 왼쪽 앞이 찌그러지고 왼쪽 앞등이 꺼지고 앞유리에 금이 간다. 이 뒤의 장면은 모두 부른다.
- 삽은 1인칭 몸의 것(`HareBodyShovel.build()`), 짐칸 속 자세는 새벽 산의 `HareBundle` 값과 같다. 한쪽을 바꾸면 다른 쪽도 맞춘다.
- 소리는 `tools/story/scenes/strike_sound.py`.

## 밤 운전과 터널

`game/story/road/Road.gd`가 산길과 터널이다. **나중에 가족과 리조트로 갈 때 같은 길을 다시 쓴다.** 자리는 길을 따라 잰 거리 `s`와 길 가운데에서 옆으로 잰 `x`로 부르고 `spot(s, x, y)`가 세계 좌표를 준다. 터널은 s 160~400, 철문은 286, 차 세울 갓길은 478 둘레다. 차가 서는 자리는 `parked()`이고 **새벽 산 놀이가 같은 자리에서 시작한다**. 갓길 뒤는 옹벽이 끊겨 산비탈로 이어진다. 새벽 산은 `wild = false`, `sky = false`로 두고 자기 비탈과 하늘을 끼운다. 철문은 운전 장면에서 한 컷에만 스치게 둔다(2026-12-27 사용자 결정). 인도는 차도보다 72cm(18cm씩 네 칸) 높다. `door`를 돌리면 철문이 열리지만 뒤는 아직 막힌 판이다. 충돌 모양은 아직 없다. `tend(s)`를 매 순간 불러야 가까운 등에만 그림자가 생긴다.

차 안이 보이는 장면은 `HareStoryCar.furnish()`를 부른다. 창이 뚫리고 `room`(운전대 `steer`, 계기판 `dials`, 안전벨트 `belt`)이 들어온다. 소리는 `tools/story/scenes/drive_sound.py`가 컷의 때에 맞춰 만든다. 컷을 옮기면 소리도 다시 만든다.
