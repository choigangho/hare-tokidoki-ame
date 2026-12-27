# 1인칭 몸

벽에 뚫리지 않고, 부딪히거나 떨어지면 눈과 손에 반응이 오는 주인공 몸이다. 지금은 작은 시험 장소에서만 쓴다. 본편은 아직 [보행](../../game/player/Walk.gd)이 높이표로 걷는다.

```sh
"$bin" --path game res://world/trial/BodyYard.tscn   # 계단·담·사다리·배수로
"$bin" --path game res://world/trial/BodyHill.tscn   # 산길·땅 파는 빈터·밧줄·둥근 관
"$bin" --path game res://world/trial/BodyShaft.tscn  # 45도로 기운 콘크리트 통로와 손잡이
"$bin" --path game res://story/resort/Playroom.tscn  # 놀이방 미로·볼풀·숨은 통로
"$bin" --path game res://story/mountain/Dawn.tscn    # 새벽 산: 시체 끌기·삽질·묻힌 집
```

| 키 | 하는 일 |
| --- | --- |
| WASD · 마우스(방향키) | 걷기 · 둘러보기 |
| Shift | 달리기. 오르막에서 느려지고 오래 뛰면 숨이 찬다 |
| Space | 뛰기. 앞에 턱이 있으면 짚고 올라선다 |
| C | 웅크리기. 달리다 누르면 미끄러진다 |
| Z | 엎드려 기기 |
| E | 사다리·밧줄·비탈 손잡이 잡기, 놓기. 비탈 손잡이는 위아래 끝에서만 내리고, 그 비탈에 발을 들이면 미끄러지지 않고 저절로 잡는다(2026-12-27 사용자 결정). 삽 들기, 꽂아 두기 |
| F · 왼쪽 단추 | 삽을 들었을 때 땅 파기. 누르고 있으면 이어서 판다 |
| 미끄러지는 중 W · S · A D | 눕기(빨라짐) · 뒤꿈치로 버티기 · 몸 쏠기 |
| V · H | 바깥에서 보기 · 안내 접기 |

패드는 왼쪽 막대(눌러 달리기), 오른쪽 막대, A 뛰기, B 웅크리기, Y 엎드리기, X 잡기다.

키 없이 저절로 되는 것: 가파른 이끼·낙엽에서 미끄러짐, 달리다 만난 낮은 턱을 그대로 디디고 넘음, 밧줄 끝에서 발로 더듬어 한 발씩 내려섬, 벽에 부딪혀 비틀거림, 높은 데서 주저앉음, 좁은 틈에서 몸을 옆으로 돌림, 벽에 손 짚기. 걸려 넘어지는 것은 조작이 귀찮아져서 뺐다(2026-12-27 사용자 결정).

## 파일

- `game/player/body/Body.gd`: 움직임과 충돌, 눈높이. 바닥마다 버티는 기울기와 마찰은 맨 위 `GRIP`에 있다.
- `BodySense.gd` 카메라 반응과 패드 진동(`strength`로 줄이거나 끈다), `BodyFigure.gd` 보이는 몸, `BodySound.gd` 소리(파일과 크기는 [새 게임 소리](STORY_SOUND.md)), `BodyHold.gd` 사다리와 밧줄, `BodyGuide.gd` 안내와 바깥 시점.
- `BodyFeet.gd` 울퉁불퉁한 땅의 발: 디딘 발은 떼기 전까지 땅에 고정하고, 드는 발만 다음 자리로 옮긴다. 낮은 쪽 발에 맞춰 골반을 내린다.
- 다른 몸을 입히려면 `add_child` 전에 `body.outfit = HareStoryPerson.make("husband")`처럼 넣는다. 뼈가 같은 인물만 된다. 비우면 기본 몸이다.
- `BodyShovel.gd` 삽질(조금 먼 데를 겨누면 한 발 다가선다), 등 쪽 벨트에 끼우기(장면이 `belted`를 켠다), 찌르기(`jabs`). `game/world/trial/DigPatch.gd` 파이는 땅(높이표). 다른 땅을 파게 하려면 충돌 모양에 `dig` 메타로 이 땅을 단다. 판 흙은 옆에 쌓이고 가파르면 흘러내린다. 묻힌 기와에 닿으면 삽이 튕기고 이어 파기가 멈춘다.
- `BodyHaul.gd` 무거운 것 끌기. 짐은 실제 물리로 따라오고, 걸리면 몸도 멈추며 두 손을 들어 올려 턱을 넘긴다. 짐이 갖출 함수는 파일 맨 위에 있다.
- 기운 통로의 손잡이는 `HareBodyHold.staples(바닥, 내려가는 쪽, 길이, 기울기, 위에서 설 자리)`로 단다. 천장까지 1m 남짓한 좁은 통로에 맞춘 자세다. 통로 바닥은 옆벽보다 넓게 깐다(Jolt 에서 모서리로 새는 것을 막음).
- 몸 모형과 걷는 동작은 `game/assets/characters/body/UAL1_Standard.glb`(Quaternius Universal Animation Library, CC0).

새 장소에 쓰려면 바닥과 벽에 충돌 모양(`StaticBody3D`)이 있어야 하고, `surface` 메타로 바닥 종류를 적는다. 물은 `body_water` 그룹의 `pool` 메타(AABB)로 알린다. 물은 허리까지만 다룬다. 헤엄은 없다.

엎드린 채 좌우가 약 70cm보다 좁아지면 어깨를 번갈아 밀어 넣으며 느려진다(`tight`). 볼풀처럼 몸을 붙잡는 것은 `burden`(0~1)을 넣어 느리게 한다. 놀이방 바닥은 `vinyl`(매트), `plastic`(통, 비탈에서 잘 미끄러짐), `net`이다. 몸이 부딪치지 않을 물건은 몸의 `collision_mask`에 없는 층에 둔다.

## 검사

```sh
# 아무 키나 마구 눌러 끼임·뚫림·갇힘을 찾는다. 씨앗을 바꿔 여러 개를 함께 돌린다.
"$bin" --headless --path game --fixed-fps 60 res://world/trial/BodyYard.tscn -- --check --seed 1 --minutes 10   # BodyHill 도 같다
```

`game/tests/BodyPlay.gd`는 키와 마우스 입력만 넣어 몸을 직접 몰아 보는 도구다. 폴더의 `cmd.txt`에 `+Shift W:2 -Shift mouse:400,0:0.4 Space snap`처럼 적으면 그만큼 움직이고 사진과 상태를 남긴다. `--film 파일`로 같은 입력을 다시 틀어 영상으로 찍는다. 그래픽카드가 없으면 맨 앞에 `sharp:.65`를 넣고 `--fixed-fps 30`으로 찍는다(약 네 배 빠름). `side:2.8`은 옆벽을 잘라 몸 자세를 보여 준다. 화면이 필요 없으면 `--headless`로 켠다. 5분 걷기가 30초쯤 걸리고 `snap`은 자리와 할 수 있는 일만 적는다. `quit`은 끝낸다. `at:초,초`는 다른 일을 하는 가운데서도 그 시각마다 찍는다(영상에서 본 흠을 다시 볼 때). `draw:0`과 `draw:1` 사이는 그리지 않고 지나간다. `go:x,z`는 그 자리까지 마우스로 방향을 잡고 W로 걸어가며, 2초 동안 가까워지지 않으면 `막힘`으로 적는다. `to:x,z:S`는 같은 일을 뒷걸음으로 한다(짐을 끌 때). `aim:이름`은 장면의 `mark(이름)`이 알려 주는 것을 겨누고, `till:글자`는 화면 안내에 그 글자가 나올 때까지 기다리며, `work:글자:초`는 그 글자가 나올 때까지 사람이 하듯 안내를 따라 E와 F를 누른다.
