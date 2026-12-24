# 원본 사진 자리에서 한꺼번에 찍기

[← 마을 안내](README.md)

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
