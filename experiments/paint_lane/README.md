# 붓질 화풍 시험 골목

긴 돌계단이 갈라지는 자리를 애니메이션 배경화처럼 칠해 본 한 장면 시험이다(2026-12-31). 본편과 이어져 있지 않고 합치지 않는다.
모양, 붓자국 그림, 하늘은 모두 코드로 만든다. 받아 쓴 에셋은 없다. 원본 거리 사진은 저장소에 두지 않는다.

- `python3 paint.py && python3 build.py` 로 `made/` 를 만든다(numpy, scipy, shapely, opencv 필요). 10초쯤.
- 처음 한 번 `godot --headless --path . --import`.
- `./shot.sh 이름.png 0,2.5,0,0,0,90 1080x1080 --brush 2` : 원본 사진과 같은 시점. 카메라는 x,y,z,방위,위아래,화각.
- `./film.sh 폴더 192` : 걷는 영상 장면.

| 파일 | 하는 일 |
|---|---|
| `paint.py` | 붓질 무늬, 잎 붓자국, 구름과 하늘 |
| `kit.py`, `build.py` | 돌담, 집, 기와, 풀을 삼각형으로 |
| `paint.gdshader` | 붓질마다 색이 다른 재질, 빛과 그늘을 물감처럼 나눔, 그림자 가장자리를 붓질 모양으로(LIGHT_VERTEX) |
| `leaf.gdshader`, `glass.gdshader` | 덩어리로 빛을 받는 잎과 풀, 비침을 그린 유리 |
| `post.gdshader` | 마지막 붓 거르개. `--raw 1` 로 끔 |
