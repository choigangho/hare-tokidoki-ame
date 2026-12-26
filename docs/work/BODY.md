# 1인칭 몸

벽에 뚫리지 않고, 부딪히거나 떨어지면 눈과 손에 반응이 오는 주인공 몸이다. 지금은 작은 시험 장소에서만 쓴다. 본편은 아직 [보행](../../game/player/Walk.gd)이 높이표로 걷는다.

```sh
"$bin" --path game res://world/trial/BodyYard.tscn
```

| 키 | 하는 일 |
| --- | --- |
| WASD · 마우스(방향키) | 걷기 · 둘러보기 |
| Shift | 달리기. 오르막에서 느려지고 오래 뛰면 숨이 찬다 |
| Space | 뛰기. 앞에 턱이 있으면 짚고 올라선다 |
| C | 웅크리기. 달리다 누르면 미끄러진다 |
| Z | 엎드려 기기 |
| E | 사다리·밧줄 잡기, 놓기 |
| V · H | 바깥에서 보기 · 안내 접기 |

패드는 왼쪽 막대(눌러 달리기), 오른쪽 막대, A 뛰기, B 웅크리기, Y 엎드리기, X 잡기다.

키 없이 저절로 되는 것: 가파른 이끼·낙엽에서 미끄러짐, 무릎 높이 턱에 뛰어들어 넘어짐, 벽에 부딪혀 비틀거림, 높은 데서 주저앉음, 좁은 틈에서 몸을 옆으로 돌림, 벽에 손 짚기.

## 파일

- `game/player/body/Body.gd`: 움직임과 충돌, 눈높이. 바닥마다 버티는 기울기와 마찰은 맨 위 `GRIP`에 있다.
- `BodySense.gd` 카메라 반응과 패드 진동(`strength`로 줄이거나 끈다), `BodyFigure.gd` 보이는 몸, `BodySound.gd` 소리, `BodyHold.gd` 사다리와 밧줄, `BodyGuide.gd` 안내와 바깥 시점.
- 몸 모형과 걷는 동작은 `game/assets/characters/body/UAL1_Standard.glb`(Quaternius Universal Animation Library, CC0).

새 장소에 쓰려면 바닥과 벽에 충돌 모양(`StaticBody3D`)이 있어야 하고, `surface` 메타로 바닥 종류를 적는다. 물은 `body_water` 그룹의 `pool` 메타(AABB)로 알린다. 물은 허리까지만 다룬다. 헤엄은 없다.

## 검사

```sh
# 아무 키나 마구 눌러 끼임·뚫림·갇힘을 찾는다. 씨앗을 바꿔 여러 개를 함께 돌린다.
"$bin" --headless --path game --fixed-fps 60 res://world/trial/BodyYard.tscn -- --check --seed 1 --minutes 10
```

`game/tests/BodyPlay.gd`는 키와 마우스 입력만 넣어 몸을 직접 몰아 보는 도구다. 폴더의 `cmd.txt`에 `+Shift W:2 -Shift mouse:400,0:0.4 Space snap`처럼 적으면 그만큼 움직이고 사진과 상태를 남긴다. `--film 파일`로 같은 입력을 다시 틀어 영상으로 찍는다.
