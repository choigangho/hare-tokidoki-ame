# 손도트 3D 상점가 (실험)

상점가 입구(N297)를 비 오는 밤의 도트 3D로 만들어 본 것이다. 본편과 이어지지 않고, 메인에 합치지 않는다.

- 켜기: `godot --path game res://pixel/Street.tscn` (WASD 걷기, Shift 빨리, 마우스 시선, E 가게 드나들기, P 고운 화면과 굵은 도트 화면 바꾸기, Esc 마우스 놓기)
- 그림 다시 찍기: `python3 tools/pixel/draw.py [모아보기.png]`. 1m가 32점이고 색은 `brush.py` 의 56색뿐이다. 사진 재질은 쓰지 않는다.
- 손으로 고치기: `art/` 의 PNG 를 같은 크기로 고쳐 `hand/` 에 같은 이름으로 두면 그것을 먼저 쓴다. 빛나는 자리는 `이름.glow.png` (흰색일수록 밝음).
- 찍기: `-- --shots 폴더 [front mouth deep back 또는 가게 이름]`, `-- --film 폴더 a`(앞 토막)·`b`(뒤 토막). `--rough` 는 굵은 도트, `--no-fog` 는 안개 없이.
- 가게: `tools/pixel/rooms.py` 의 `TRADES` 한 줄이 바깥 그림과 입체로 펼쳐지는 안쪽을 함께 만든다. 들어가는 문은 `Street.gd` 의 `DOORS`.
- `dot` 은 점마다 끊기는 빛, `wet` 은 젖은 바닥 비침, `thread` 는 비와 전선, `palette` 는 마지막 화면을 마무리하는 셰이더다(고운 화면은 색감과 가장자리 그늘, 굵은 도트 화면은 56색).
