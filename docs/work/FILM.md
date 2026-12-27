# 조작하지 않는 장면

새 게임의 이야기 사이에 들어가는 3D 장면은 미리 찍은 영상이 아니라 **게임 안에서 바로 그린다**. 인물, 차, 길을 놀이 장면과 함께 쓰므로 모습이 저절로 이어지고, 대사와 옷을 나중에 갈아 끼울 수 있고, 화면 크기에 맞춰 선명하다.

```sh
"$bin" --path game res://story/scenes/parking/Parking.tscn                          # 보기. Enter 를 길게 누르면 건너뛴다
"$bin" --path game res://story/scenes/parking/Parking.tscn -- --at 18,28.6 --keep /tmp/a.jpg     # 그 순간만 한 장씩
"$bin" --path game res://story/scenes/parking/Parking.tscn -- --frames /tmp/f --from 0 --to 15 --fps 24   # 영상으로 만들 그림
```

클라우드에서는 Vulkan(lavapipe)으로 네 토막을 함께 찍으면 854x480 1분이 15분쯤 걸린다. 소리는 `cues` 목록을 따로 섞는다.

## 새 장면 만들기

- `game/story/scenes/Film.gd`를 물려받아 `set_stage()`에서 `shots`(카메라), `cues`(소리), `lines`(대사 JSON)를 채우고 `act(때)`에서 그 순간의 모습을 맞춘다. 모든 것이 때만으로 정해져 어디로 건너뛰어도 같다. 끝나거나 건너뛰면 `finished`를 알린다.
- `game/story/shared/Acting.gd`가 연기 줄이다. UAL 동작을 바탕에 깔고 발 디딜 자리, 손 뻗을 자리, 보는 곳, 몸 기울기, 손가락을 얹는다.
- `Person.gd` 인물(`stranger` 죽은 남자, `husband` 주인공), `Car.gd` 주인공 차(열리는 트렁크, 등, `solid()` 충돌 모양). 놀이 장면도 이것을 쓴다.
- 인물은 `python3 tools/story/people/make.py 이름`이 거리 함수로 빚는다(NumPy, SciPy, scikit-image). 뼈 이름은 `UAL1_Standard.glb`와 같다. 얼굴과 옷은 임시 모습이다. 사진 속 `mother`, `child`는 사진을 다시 찍을 때만 만든다.

## 밤 주차장

`lines.json`의 대사는 임시다. `text`와 때를 고치면 자막과 입 모양이 따라간다. `voice`는 목소리를 넣을 자리이고 아직 읽지 않는다. 소리는 `tools/story/scenes/parking_sound.py`가 계산으로 만든다.
