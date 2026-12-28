# 손도트 3D 상점가 (실험)

상점가 입구(N297)를 비 갠 저녁, 노을 속의 도트 3D로 만들어 본 것이다. 본편과 이어지지 않고, 메인에 합치지 않는다.

- 먼저 그림 찍기: `python3 tools/pixel/draw.py` (numpy, Pillow 필요, 30초쯤). 그림은 커서 저장소에 넣지 않는다. 1m가 96점(바닥은 64점)이고 사진 재질은 쓰지 않는다.
- 켜기: `godot --path game res://pixel/Street.tscn` (WASD 걷기, Shift 빨리, 마우스 시선, P 고운 화면과 굵은 도트 화면 바꾸기, Esc 마우스 놓기). 가게는 문 앞으로 다가가면 열리고 그대로 걸어 들어간다.
- 가게 문과 방(`Shop.gd`): 방은 앞면 바로 뒤에 진짜로 서 있고, 평소에는 그림 한 장 두께로 눌려 있다. 문이 열리면 걸어 들어간 만큼만 그림이 물러나며 물건을 제자리에 하나씩 남긴다. 멈추면 멈추고, 물러나면 다시 납작해진다. 접는 셈은 `fold.gdshaderinc` 하나에 있고, 빛은 언제나 펼쳐진 자리에서 받는다.
- **가게는 한 번에 하나씩, 저마다 다르게 짓는다.** 다시 지은 가게는 `shops/이름.gd`(건물과 방, 그 가게만의 움직임)와 `tools/pixel/이름.py`(그림)를 따로 둔다. 본보기는 라멘집 `shops/Ramen.gd`. 나머지는 아직 `rooms.py` 의 `TRADES` 한 줄로 지은 공통 방이다.
- 빛과 색: 해와 안개는 `Street.gd` 의 `air()`, 하늘은 `sky.gdshader`, 그늘과 먼 공기는 `dusk.gdshaderinc`. 원색을 쓰지 않고 `brush.py` 의 가라앉힌 색 묶음 안에서만 칠한다.
- 사람(`tools/pixel/people.py`): 뼈대에 옷과 머리를 입혀 동작과 방향마다 점으로 찍는다. 사람은 `CAST`, 동작은 `CLIPS` 에 한 줄씩. `.norm.png` 는 등불이 몸의 굴곡을 따라 닿게 하는 면의 방향이다.
- 문 자리는 `Street.gd` 의 `DOORS`, 자기 파일이 있는 가게는 그 파일의 `DOOR`.
- 손으로 고치기: `art/` 의 PNG 를 같은 크기로 고쳐 `hand/` 에 같은 이름으로 두면 그것을 먼저 쓴다. 빛나는 자리는 `이름.glow.png` (흰색일수록 밝음).
- 찍기: `-- --shots 폴더 front mouth deep back`, 영상은 `-- --film 폴더 enter|leave 처음장 끝장`(길은 `Film.gd`). `--rough` 는 굵은 도트, `--no-fog` 는 안개 없이, `--rain` 은 비를 내린다.
- 대사: `say.gdshader` 와 `Shop.gd` 의 `voice()`·`utter()`. 글자는 한국어이고, 그림은 `ramen.py` 의 `lines()`.
- 움직이는 점: `steam`(김), `pane`(유리의 김과 물방울), `boil`(끓는 솥), `thread`(비), `dot`(천의 물결과 젖혀짐).
