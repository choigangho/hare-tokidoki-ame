# 원본 사진 자리에서 한꺼번에 찍기

[← 마을 안내](README.md)

## 고친 자리를 자동으로 찍고 견주기

1. **적기(클라우드)**: 고친 것이 보이고 원본 사진이 있는 방향만 골라 PR에 함께 커밋한다. 비 오는 날은 바닥을 새로 고쳤을 때 한 장만 넣는다. 자리와 눈높이는 전에 찍은 목록에서 가져온다.

   ```sh
   python3 tools/photo/order.py add 텃밭골목_울타리 N032:225 N033:0,135 --see "높인 울타리 너머로 지붕이 보이는지"
   ```

   `docs/world/shots/이름.txt`가 생긴다. 파일마다 12장까지이고, 줄은 아래 목록과 같되 묶음 이름만 없다. 처음 찍는 지점은 `spots.py`로 자리를 구해 직접 적는다. 원본 사진의 파일 경로는 적지 않는다.

2. **찍기(촬영 컴퓨터)**: main에 합쳐진 주문만 읽는다. 사흘 안의 주문에서 이미 찍은 것을 빼고, 마을을 최신 main으로 맞춘 뒤 `orders.txt`에 줄을 더한다. 한 번에 24장까지다.

   ```sh
   python export\bench\line\tools\photo\order.py line --go --bench export\bench
   python export\bench\line\tools\photo\order.py sent line_ab12cd34_1.zip --bench export\bench
   ```

   처음에는 `git show origin/main:tools/photo/order.py`로 꺼낸 파일을 쓰고, `--from`에 지금 쓰는 마을 폴더를 적어 재질과 구운 자료를 가져온다. 그 뒤로는 `line` 폴더를 새 판으로 덮어 쓴다. 가져오기(`--import`)는 `quiet2.ps1`로 켜서 램과 디스크 선을 지킨다. `--dry`를 붙이면 무엇을 찍을지만 보여 준다. 굽지는 않으며, 구운 묶음이 없으면 받을 이름을 알려 주고 멈춘다. 줄을 도는 일과 남은 램을 지키는 일은 그 컴퓨터의 스크립트가 맡는다. `--go`는 줄이 쉬고 있을 때만 켜서 끝까지 찍고, 새 그림을 20MB 아래로 묶어 올릴 파일을 알려 준다. 공유 폴더에 올린 것을 확인한 뒤 `sent`로 적는다. 적지 않은 묶음은 다음에 다시 나온다(`pack`으로도 볼 수 있다).

3. **견주기(클라우드)**: 공유 폴더 맨 위에 올라온 묶음을 원본, 전, 후로 붙이고 원본과 밝기나 색이 다른 곳을 상자와 숫자로 짚는다.

   ```sh
   python3 tools/photo/order.py sheet line_ab12cd34_1.zip
   ```

   결과는 공유 폴더 `shots/묶음이름_견줌/`에 있고 `견줌.csv`가 많이 다른 순서다. 빨강은 원본보다 밝은 곳, 파랑은 어두운 곳, 노랑은 색이 다른 곳이다. 사진마다 노출이 달라 전체 밝기를 먼저 맞추고 한 장 안에서 견준다. 그래서 온통 어둡거나 밝은 것은 짚지 못한다. 햇빛 자리와 모양이 달라 짚힌 곳도 섞이니 눈으로 보고 고칠 것을 고른다. 사진 속 차처럼 늘 걸리는 자리는 공유 폴더 `shots/hide.txt`에 적어 뺀다. 원본이 들어간 결과는 커밋하지 않는다.

## 목록으로 직접 찍기

원본 거리 사진과 같은 자리와 방위에서 여러 장을 이어 찍는다. 그림은 창 크기와 상관없이 정사각 1280이다.

```sh
# 목록과 주문 만들기(자리와 방위만 적고 사진은 읽지 않는다)
python3 tools/photo/spots.py --index 색인.csv --cameras cameras.json --west W*/camera.csv --orders orders.txt > shots.txt
# 한 묶음 찍기
godot --path game --audio-driver Dummy --script res://tests/Shots.gd -- --list shots.txt --out 그림폴더 --group E01_1
```

고화질 재질이 갖춰진 구역은 그 지점만 골라 날씨와 빛까지 모두 켜고 찍는다. 마을 전체를 다시 찍지 않는다(2026-12-25 사용자 결정).

```sh
python3 tools/photo/spots.py --index 색인.csv --cameras cameras.json --points N297,N290,N277 \
  --weather clear:13,baiu:13,dusk:17.5 --extra=--fine-detail --orders orders.txt > shots.txt
```

안개, 비, 창 불빛은 기본으로 켜져 있다. 날씨 이름은 `game/world/weather/Weather.gd`의 `KINDS`에 있다. 스캔 재질(`game/assets/fab/scans/`)이 그 컴퓨터에 없으면 그린 재질로 나오니 먼저 확인한다.

- 램이 16GB인 컴퓨터에서는 마을을 통째로 켜면 꺼진다. 그래서 자리 둘레 45m만 남기고(`--near`), 작업 스레드를 넷으로 줄인다. 커밋하지 않는 `game/override.cfg`에 아래 두 줄을 적는다.

  ```ini
  [threading]
  worker_pool/max_threads=4
  ```

- 먼 산과 바다 건너, 45m 밖의 작은 집은 그림에 없다. 먼 풍경이 다른 것은 어긋난 것으로 세지 않는다. `--near 0`이면 다 남긴다.
- 이미 찍은 자리는 건너뛴다. 찍다 꺼진 묶음은 다음에 둘레를 줄여 이어 찍는다.
- 목록의 줄과 덧붙임(기울기, 이어지는 프레임)은 [Shots.gd](../../game/tests/Shots.gd) 머리에 적었다.
- 원본 사진은 저장소와 촬영하는 컴퓨터에 두지 않는다. 견주기는 비공개 폴더에서 따로 한다.
