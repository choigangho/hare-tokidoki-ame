# 길만 걷는 시험 장면

[전체 지도](map.png) · [칸별 대조와 미확정 구간](SURVEY.md) · [원자료별 잔여 길이](coverage.csv)

Godot 4.8에서 저장소의 `game/project.godot`을 열고 `res://road_lab/roads.tscn`만 F6으로 실행한다. 방향키로 걷고 클릭 후 마우스로 시선을 돌린다. Esc는 마우스를 풀고 Tab은 다음 구간으로 옮긴다. 시작점은 첫 조사 칸 R44w다. 게임의 시작 장면, 길 굽기와 배포 묶음은 바꾸지 않았다. 시험 장면은 저장소에서 직접 실행해야 한다.

## 판정 범위

- 두 범위에 담은 917개 구간 약 19.47km가 746개 점으로 이어진다. 시작 위치에서 모든 구간의 중심을 양방향으로 한번씩 걸어 원점으로 돌아왔다. 상점가 road92와 철길 큰길 road90의 접속점을 동쪽과 공유한다.
- `check.gd`는 양방향 간선을 한 번씩 쓰는 순회를 만들고 플레이어와 같은 방향키 입력과 이동 함수를 5cm 이하 간격으로 실행한다. 발밑 30cm 안에서 바닥을 찾고 몸과 눈높이에서 경로를 확인한다. 위치 재설정은 실패다. 본편 캐릭터의 충돌 폭이나 길 가장자리 전체를 보장하는 검사는 아니다.
- 건물 바닥 윤곽과 길 띠의 겹침은 0.000001㎡ 초과를 검사한다. 3111 지붕은 제외했다. B2000 학교, B2087 문, B2326·B2327 역 통로는 위층 덩어리만 있다. 통로의 머리 위 높이와 실내 통행 가능 여부는 추정이다.
- 2m 간격의 회색 지형은 단면을 알아보기 위한 지지면이다. 길이 묻히지 않게 길 아래를 절삭하고 측면을 지형까지 내렸다. 원 DEM과의 차이는 별도로 단면에 그린다. 큰 차이는 현장 높이 확정이 필요하다. 지하도는 위쪽 길과 교차하는 부분 외에 내부가 보이게 열어 두었다.
- 철길 위 두 육교의 중심 교차 높이 차는 5.93m·6.26m다. 동쪽 지하도는 자료의 중앙 높이 추정치 6.1m를 쓰면 위쪽 보행로와 약 65cm밖에 안 남았다. 바닥을 4.18m로 가정해 교차부 2.57m를 확보했다. 입구 쪽 차도 한쪽을 좁혔고 보행 계단을 넣었다. 현장 치수로 확정하지 않았다.
- 동쪽 원래 추정 폭 124개 가운데 57개에서 일부 단면의 양쪽 가장자리를 채택했다. 62개는 일치하는 쌍을 확보하지 못했다. 5개는 범위 밖 또는 닫힌 상가 외곽이다. 단면에 추정이 하나라도 있거나 높이, 단 수, 접근로 등이 불확실한 881개 구간에 추정 표시가 있다.

## 기존에 다듬은 길

1. TilePath와 school_pass의 ROUTE, ALLEY, ALLEY_Z, WEST, EAST, 여덟 단 수치를 읽는다. 단면 경계에서 타일 쪽 서단 x 약 240.45와 통로 쪽 WEST x 240.23이 다르다. 양쪽 행을 각각 유지했다. 기준 커밋 cf7d39a4의 재료를 분리해 보행 격자를 다시 구웠다. 어귀 y 131.6~138.6의 중심선 12개 단면에서 보간값 대신 원래 격자의 높이를 사용했다. 학교 통로 끝 y 176.4는 격자에 유효한 값이 없어 고정 문서의 18.80m를 유지했다.
2. NorthSteps의 22단에서 갈라지고 왼쪽은 두 단 더 오른다. 1구간 끝 y 176.4와 2구간 시작 y 175.4 부근이 포개져, 아래 17단의 시작을 북쪽으로 1.29m 옮기고 위로 갈수록 보정을 없앴다. 부채꼴 단의 옆 갈래는 단면으로 단순화했다.
3. gym_lane의 길과 여섯 단, school_front의 28단을 시작값으로 삼았다. 독립 장면에서 끝단에 걷는 면이 남도록 계단 양 끝에 15cm를 더했다.
4. shrine_yard의 GATE와 TREADS를 따른다. 마당과 길의 접속선은 추정이다.

### 숲 그늘 갈림길

N302·278·275·237 구간은 ShadeFork.json의 1.6m 비탈과 24단, 오른쪽 18단 및 위쪽 참을 따른다. 갈림길은 같은 바닥을 두 번 만들지 않도록 shared_start로 공유하고 양쪽 접속 높이는 side_heights로 기록한다. 기존 도로망과 만나는 양 끝은 추정이다.

## 데이터와 재현

실행 입력은 [roads.json](roads.json) 하나다. EPSG:6671에서 동쪽으로 94351.173m를 빼고 북쪽으로 176436.495m를 더한다. Godot 위치는 (x, 높이, −y)다. 범위는 x −26…380, y −56…340과 x 370…930, y 100…640의 합집합이다.

- nodes에는 x, y, 높이가 있다. edges의 nodes 두 번호가 양 끝점이다. kind는 길 종류, layer는 입체 구분, steps는 단 수다. rows 순서는 파일의 columns를 따른다. 각 행에 중심 좌표와 높이, 양쪽 가장자리 좌표, 그 위치에서 단이 바뀌는지와 폭 추정 여부를 담는다.
- source, width_source, height_source, step_source가 근거다. estimated는 구간 단위로 넓게 표시한다. 지도 점선은 추정한 단면이며 폭의 일부만 추정이면 해당 부분을 나눠 그린다. excluded는 제외·통합 기록이다. houses는 건물 윤곽, ground는 지지면이다.
- 도로에 수직으로 양쪽 지리원 경계선을 각각 찾는다. 교차로에서 방향이 맞지 않는 선은 버리고, 쌍이 없는 단면은 이웃 폭을 보간하거나 기존 폭을 사용한다. 집을 관통하는 경우 윤곽 주변에서 우회 후보를 구한다. 이는 실제 골목의 증거가 아니다.
- 높이는 중앙값 필터와 갈림점 기준 보정 후 긴 오르내림을 여러 구간으로 나눈다. 계단 표시와 이미 다듬은 길을 우선한다. 나머지는 경사 12%부터 계단 후보, 25%까지 긴 디딤으로 구별한다. 일반 단 높이는 16cm 전후로 나누고 긴 디딤의 수평면과 참을 따로 둔다. LN094는 선로 쪽 하단에서 rail_lane을 참고하고 상단에서 N244~246의 긴 비탈과 턱을 반영했다. 가장 높은 단은 24cm다.

Python 3, numpy, scipy, shapely 2, networkx, Pillow가 필요하다. 지도 글꼴은 Apple SD Gothic Neo 또는 Noto Sans CJK다. 아래 명령은 저장소 최상위에서 실행한다. 사진은 외부 개인 폴더만 사용한다. 첫 두 명령은 지리원 자료를 받는다. 기존 캐시가 있으면 재사용한다.

```sh
cache="$HOME/.cache/onomichi/road-skeleton"
python3 tools/roads/tiles.py "$cache" west
python3 tools/roads/tiles.py "$cache" east
python3 tools/roads/network.py "$cache" east
python3 tools/roads/inspect_roads.py "$cache"
python3 tools/roads/audit.py
python3 tools/roads/atlas.py "$cache"
godot --headless --path game --script res://road_lab/check.gd
python3 tools/agent/render.py --resolution 760x480 --script res://road_lab/shot.gd -- "$cache"
```

사진을 받지 않고도 저장소의 JSON으로 audit.py와 보행 검사를 실행할 수 있다. inspect_roads.py의 단면은 갈색이 원 지형, 파란색이 길이다. 첫 칸 비교의 기존 길은 world_v11의 지도 자료라 구역별 덧댐이 전부 들어간 최종 렌더와 다를 수 있다.

## 출처

[일본 국토지리원 지리원 타일](https://maps.gsi.go.jp/development/ichiran.html)의 experimental_bvmap, DEM, 기존 지도 가공 자료를 이용해 작성했다. seamlessphoto는 개인 대조에만 사용했다. 도로망과 건물 자료는 [© OpenStreetMap contributors](https://www.openstreetmap.org/copyright), ODbL 1.0. 거리 사진과 항공사진, 비교 그림은 배포하지 않는다.
