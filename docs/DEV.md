# 실행과 개발 안내

[← 첫 화면](../README.md)

일본 비탈 마을의 좁은 골목을 1인칭으로 걷는 이야기 게임. **Godot 4.8에서 [game/project.godot](../game/project.godot)을 열고 F5**를 누르면 마을이 시작된다. 렌더러는 Forward+다.

## 처음 실행하기

새로 받은 작업 폴더에는 [첫 구역](../game/world/Alley.gd)과 선로 자료가 있다. 마을 전체를 보려면 지도를 한 번 만든다. 저장소 루트에서 실행하며 아래 경로는 개발용 맥 기준이다.

```sh
bin=~/Downloads/Godot.app/Contents/MacOS/Godot
"$bin" --version
~/hare-cache/py11/bin/python tools/world/bake.py
"$bin" --headless --path game --import
"$bin" --path game
```

지도 생성에는 NumPy, SciPy, Shapely 2.1 이상과 scikit-image가 필요하다. [마을 안내](world/README.md)에 조작법, 촬영 지점, 성능 측정과 원자료 출처가 있다.

`bake.py`는 땅·길·집·나무를 만드는 파일의 지문을 먼저 견준다. 그대로면 건너뛰고, 공유 폴더 `/mnt/project-files/bake`에 같은 지문의 묶음이 있으면 받아 파일마다 확인한 뒤 쓴다. 둘 다 아니면 굽고, 커밋한 재료로 구웠을 때만 묶음을 올린다. 최근 여섯 개만 남는다. `tests/Press.gd`가 압축한 그림도 함께 주고받으므로, 새 그림을 압축했으면 `bake.py`를 한 번 더 부른다. 억지로 새로 구울 때는 `--again`을 붙인다. 굽기가 새 파일을 읽게 되면 `tools/world/shelf.py`의 목록에 더한다. 빠뜨리면 굽기가 멈추고 알려 준다.

마을을 켜면 석축·돌바닥·꽃·가게 앞면처럼 오래 걸리는 모형을 `generated/meshes`에 남겼다가 다음에 그대로 읽는다(`world/Vault.gd`). 파일 이름이 만드는 코드와 넣은 값의 지문이라, 고친 것만 저절로 다시 짓는다. 처음 켤 때는 다 지어서 느리고 다음부터 빠르다. `bake.py`가 공유 폴더와 주고받는다. 새 모형에 쓸 때는 `HareVault.mesh([만드는 코드],[모양을 정하는 값 모두],만드는 함수)`로 감싼다. 땅 높이나 함수처럼 값에 담지 못한 것이 있으면 견줄 자리를 뽑아 값으로 넣는다. 빠뜨리면 고쳐도 옛 모양이 나온다. `-- --no-vault`는 저장한 것을 쓰지 않는다. 켜는 시간은 `godot --headless --path game --script res://tests/Boot.gd -- --slow`로 재고, `--list 파일`로 적은 두 목록을 `diff`로 견주면 모습이 바뀌었는지 안다(제본소 종이와 절 담 기와 다섯 개는 원래 켤 때마다 다르다).

그림(`HarePictures`)과 거리 소품은 지난번에 읽은 차례를 게임의 사용자 데이터 폴더(`user://ahead.txt`)에 적어 두었다가, 마을을 짓는 동안 남는 코어가 미리 읽는다(`world/Ahead.gd`). 램이 차지 않게 40개까지만 앞서 읽는다. `-- --no-ahead`로 끈다.

신사 뒤 숲의 먼 나무와 모든 나무 그림자는 나무마다 미리 찍어 둔 그림(`generated/cards`)이 맡는다. `bake.py`는 이것을 받기만 하고, 없으면 가벼운 모형이 대신 선다. 나무 모형이나 색을 바꾸면 `python3 tools/cards/cards.py`로 다시 찍는다(그래픽카드 없이 15분쯤). `--no-cards`로 켜면 그림 없이 견줄 수 있다.

공유 폴더가 없는 컴퓨터에서는 `python tools/world/shelf.py`가 알려 주는 이름의 묶음을 한 폴더에 받고, 환경 변수 `HARE_SHELF`에 그 폴더를 적은 뒤 `bake.py`를 부른다.

| 작업 | 시작할 곳 |
| --- | --- |
| 마을과 구역 | [시작 장면](../game/main.tscn) · [마을](../game/world/Town.gd) · [항구 등 구역](../game/world/districts/) |
| 이동과 충돌 | [보행](../game/player/Walk.gd) · [왕복 검사](../game/tests/CheckRoute.gd) · [새 몸 시험](work/BODY.md) |
| 지도 제작 | [지형 입력](../tools/terrain/data/) · [생성기](../tools/world/bake.py) · [메시 도구](../tools/mesh/) |
| 인물과 이야기 | [이식 후보](../game/modules/README.md) · [스토리](story/STORY_v10.md) · [원본](../source/) |
| 실행 자료 | [공용 자료](../game/assets/) · [라이선스 기록](release/) · [패키징](../tools/build/portable.py) |
| 개발 운영 | [공통 지침](../AGENTS.md) · [교대와 Git](work/README.md) · [과거 자료](../legacy/README.md) |

## 변경 후 검사

```sh
python3 tools/validation/check.py
"$bin" --headless --path game --script res://tests/CheckStair.gd
# 전체 지도를 만든 뒤
python3 tools/validation/check.py --full
"$bin" --headless --path game --script res://tests/CheckRoute.gd -- --districts
```

GitHub Actions의 **본편 검사**는 코드 변경 시 경로·UID, 계단, 실내, 소리, 셰이더를 확인한다. 남에게 보여 주거나 배포하기 직전에는 손으로 전체 검사를 돌린다. 수동 실행에서 전체 검사를 선택하면 파이썬 의존성을 설치하고 지도를 만든 뒤 마을을 왕복한다. 실행 자료만 묶어 다른 컴퓨터에서 확인하려면 `python3 tools/build/portable.py export/town.zip`을 쓴다. 압축을 푼 곳에 Godot 4.8이 필요하다. 스토어 출시용 빌드는 별도 작업이다.
