# 붓질 화풍 시험 골목

긴 돌계단이 갈라지는 자리를 애니메이션 배경화처럼 칠해 본 한 장면 시험이다(2026-12-31). 본편과 이어져 있지 않고 합치지 않는다.
모양, 붓자국 그림, 하늘은 모두 코드로 만든다. 받아 쓴 에셋은 없다. 원본 거리 사진은 저장소에 두지 않는다.

- `python3 paint.py && python3 build.py` 로 `made/` 를 만든다(numpy, scipy, shapely, opencv 필요). 1분쯤.
- 처음 한 번 `godot --headless --path . --import`.
- `./shot.sh 이름.png 0,2.5,0,0,0,90 1080x1080` : 원본 사진과 같은 시점. 카메라는 x,y,z,방위,위아래,화각.
- `./film.sh 폴더 192` : 걷는 영상 장면.

| 파일 | 하는 일 |
|---|---|
| `paint.py` | 면 안의 긴 붓결(`streak`), 뾰족한 잎, 모난 구름과 하늘 |
| `kit.py`, `build.py` | 모난 돌(`slabs`, `lay`), 집, 기와, 풀을 삼각형으로. `Bag.hint` 는 붓 방향, `Bag.quiet` 는 붓결 줄이기 |
| `paint.gdshader` | 윤곽은 그대로 두고 면 안에서만 형태를 따라 길게 붓질 |
| `ink.gdshader`, `kit.ink()` | 양끝이 뾰족하고 굵기가 변하는 선. `--noink 1` 로 끔 |
| `light.gdshaderinc` | 면마다 끊기는 세 단계 빛, 푸른 그늘, 그림자 경계의 가는 붉은 띠 |
| `leaf.gdshader`, `glass.gdshader` | 모난 덩어리로 빛을 받는 잎, 비침을 그린 유리 |
| `post.gdshader` | 앞 판의 붓 거르개. 윤곽이 뭉개져 지금은 끔(`--brush 2` 로 켬) |

판 기록: 첫 판은 재질에 붓 무늬, 둘째 판은 표면마다 붓자국 카드(윤곽이 뜯겨 사용자가 아니라고 함), 셋째 판이 지금 것.
