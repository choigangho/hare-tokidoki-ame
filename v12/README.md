# 맑음, 때때로 비 · v12

저장소 안에서 별도의 Godot 4.8 Mobile 프로젝트로 실행한다. 현재 맥의 기본 godot 명령은 4.7.2일 수 있으니 실행 파일의 버전을 확인한다. 아래 명령은 저장소 루트 기준이다.

## 마을 생성과 실행

```sh
~/hare-cache/py11/bin/python tools/plan12/bake.py
~/Downloads/Godot.app/Contents/MacOS/Godot --path v12
```

첫 명령은 지도를 다시 구울 때 쓴다. 이전 지도 생성기 및 지형 자료와 NumPy, SciPy, Shapely 2.1 이상(GEOS 3.10 이상), scikit-image가 설치된 로컬 파이썬 환경을 사용한다. 생성한 v12/baked의 메시와 수목 좌표는 버전 관리에서 제외한다. 구운 파일이 없으면 첫 구역만 표시된다. 실행할 때 상위 폴더의 game10/data/v11과 assets/textures/cc0도 사용하므로 아직 v12 폴더만 내보낼 수 없다.

- 이동은 WASD, 시선은 마우스 또는 방향키, R은 첫 위치로 복귀한다. Esc로 마우스를 풀고 화면을 클릭해 다시 잡는다.
- F6으로 햇빛 그림자 해상도를 2048과 4096 사이에서 바꾼다. 기본 M2에서는 2048, 다른 기기에서는 4096으로 시작한다. 선택은 다음 실행까지 저장하지 않는다.
- 역 뒤 전망길과 지름길이 만나는 나무 쉼터에서 벤치 옆에 서면 E 표시가 나타난다. E로 앉고 마우스나 방향키로 둘러본다. E 또는 WASD로 일어난다.
- Town12가 본편 시작 장면이다. 일반 가정집은 실내만 출입을 제한한다. 마당과 현관 앞, 집 사이 틈도 담과 단차를 넘어가지 않고 걸어갈 수 있으면 들어간다. 길과 야외 지면의 높이를 12.5cm 간격으로 계산해 출발점에 연결된 보행면을 사용한다. 굽은 계단은 장면에서 별도로 이어 붙인다. 학교 육교와 아래 차도는 현재 발 높이에 맞춰 두 층을 구분한다. 다른 입체 교차와 장식물 충돌은 아직 일부만 처리한다.
- Alley 장면은 계단만 확인하는 별도 검사 장면이다. 숫자 1~5로 시점을 바꾼다.

## 검사

```sh
bin=~/Downloads/Godot.app/Contents/MacOS/Godot
"$bin" --headless --path v12 --script res://CheckStair12.gd
"$bin" --headless --path v12 --script res://CheckRoute12.gd -- --districts
"$bin" --path v12 --script res://Bench12.gd
"$bin" --path v12 --script res://Bench12.gd -- --summit --compact-shadows
"$bin" --path v12 --script res://Bench12.gd -- --summit --full-shadows
"$bin" --path v12 -- --shot --overview
```

계단 검사는 첫 굽은 계단과 가까운 집·석축의 겹침을 확인한다. 왕복 검사는 첫 구역, 학교 앞길, 상점길, 육교 위·아래, 서쪽 선로 옆길, 두 집 앞(B2371·B2372)에서 카메라 이동과 건물 윤곽을 확인한다. 성능 검사는 기본 13개 시점을 측정한다. --summit은 북서쪽 정상 일대 4개 시점만 측정한다. --compact-shadows는 2048, --full-shadows는 4096을 사용한다. 마지막 명령은 맥에서는 /tmp, Windows에서는 Godot 프로젝트의 사용자 데이터 폴더에 hare-town-0.png부터 9.png까지 기록한다. --overview 대신 --routes를 붙이면 보행 경로 눈높이 열여덟 곳을 담는다. --bridge는 육교 위아래 여섯 시점을 기록한다.

## 자료

일본 국토지리원(国土地理院)의 [지리원 타일과 표고 자료](https://maps.gsi.go.jp/development/ichiran.html) 및 [© OpenStreetMap contributors](https://www.openstreetmap.org/copyright) (ODbL)를 가공했다. 변환과 원자료는 docs/design/v11/PLAN_v11.md, 표면 자료는 assets/textures/cc0/SOURCES.md를 참조한다.

## 바다와 원경

원경은 일본 국토지리원의 [지리원 타일](https://maps.gsi.go.jp/development/ichiran.html) 표고 자료(dem_png 14단계)와 건물 벡터 자료(experimental_bvmap 16단계)를 가공했다. 출처는 国土地理院이다. 좌표계는 기존 마을과 같은 EPSG 6671이며 격자 간격은 10 m다. 건너편 건물은 윤곽을 감싼 사각형을 쓰고 층수와 지붕 색은 연출용으로 추정했다. 원경은 걸을 수 있는 지면에 포함하지 않는다.

일반 생성은 tools/plan12/data의 coast.npz와 coast_lots.npz를 사용한다. 원자료 갱신이 필요할 때만 pyproj, Pillow, mapbox-vector-tile이 있는 환경에서 coast_dem.py와 coast_lots.py에 각각 캐시 폴더를 인수로 준다. 지도 갱신 후 tools/plan12/coast.py를 실행하면 Coast.glb와 해안까지의 거리를 담은 channel.bin, 물에 비치는 섬과 지붕의 높이를 담은 relief.bin을 함께 생성한다. 반영에는 10m 격자와 나무 높이 근삿값을 쓴다. 기존 생성 자료에 relief.bin이 없으면 섬의 반영은 생략된다.

`--shot --ferry`는 전망 계단 세 곳과 선착장·해상 감수용 시점 여섯 곳에서 운항 단계를 고정해 촬영한다. 마지막 두 장에서 맞은편 수리장과 산책로 난간에서 본 수로를 확인한다. 연락선, 두 부두, 수리장은 작품을 위해 만든 원경이다. 수리장 선체 위치를 바꾸면 tools/plan12/shipyard.py와 Channel12.gdshader의 반영 위치도 함께 맞춘다. 게임에서는 72초 운항 후 24초 정박하고 반대 방향으로 출발한다. `CheckRoute12.gd -- --districts`에서 한 주기 동안 이동과 정박, 항적 방향을 확인한다.

`--shot --ascent`는 전망길을 올라가는 방향으로 찍는다. `--shot --trails`는 선로 위와 신사 옆 흙길, 두 길이 이어지는 계단을 확인한다. `tools/plan12/trails.py`가 보행 경로에서 두 구간을 찾아 `trail.bin`에 흙길 폭을 기록한다. 차도나 계단 위에는 풀을 심지 않는다.

--shot --harbor는 보행면 여섯 곳에서 바다 쪽을 두 방향씩 찍는다. --shot --viewwalk는 출발점에서 전망 지점으로 가는 경로를 점검한다. CheckRoute12의 --districts 검사에 HARBOR_VIEW 왕복이 포함되며 Bench12의 다섯 번째 고정 시점은 전망 지점이다.

--shot --hill은 전망 계단과 난간, 현관을 13곳에서 확인한다. 0~9번은 보행면 눈높이, 10~12번은 B1966 현관과 층계참을 확인하는 고정 카메라다. 비탈의 수국과 풀은 tools/plan12/plant.py의 banks가 실제 지면 삼각형 위에 놓는다. 보행 지도는 현관의 기존 계단과 층계참까지 사용하며, 화분을 놓은 확장부는 장식이다.

## 외벽과 창

`--shot --windows`로 선로 옆 주택의 창과 처마를, `--shot --blinds`로 대나무 발과 집 사이 틈을 확인한다. 외벽의 음영 지도 `shade.bin`은 `Homes.glb`의 창과 차양 위치에 맞게 생성되므로 함께 갱신한다. 지도 파일이 없어도 외벽 재질은 그대로 표시된다.

창유리의 `window_view.bin`에는 각 창 중심에서 지붕과 지형이 하늘을 가리는 각도를 128방향으로 저장한다. 창 순서가 바뀌면 `Land.glb`, `Homes.glb`와 함께 다시 생성한다. 반사 자료가 없는 경우에는 하늘빛만 표시한다. 창 안쪽은 실제 실내 대신 불투명한 두 겹의 커튼과 블라인드로 표현한다.

`--shot --units`로 실외기와 온수기, 배관, 창가 화분을 여섯 시점에서 확인한다. 배관은 창틀 아래로 줄이고 실외기 받침은 비탈에서도 벽에 붙인다.

## 현관 감수

마을 생성 시 tools/plan12/stoops.py가 건물 메시의 문 아래에서 바깥쪽으로 36·50·66·82 cm 떨어진 보행면을 문 폭 방향 세 지점에서 확인한다. 결과는 v12/baked/stoops.json에 저장한다. 문 앞 표본 없음은 이 열두 점 중 출발점에 연결된 보행면이 없다는 뜻이다. 지도상 집 수와 메시의 문 수는 다르다.

`--shot --stoops`로 자동 생성된 디딤돌을 촬영하고 `--shot --entries`로 고정 시점의 현관 정면과 옆면을 확인한다. `CheckRoute12.gd -- --districts`는 각 발판 앞길에서 출발해 한 단씩 발 높이를 확인하고 같은 길로 돌아온다.

`--shot --thresholds`는 묻힘 후보와 고저차, 통행 폭·경사를 따로 확인할 문을 보행자 눈높이에서 촬영한다. `--doors=339,341,562,609,610,614`을 함께 주면 상태에 관계없이 지정된 문만 촬영한다. 문 번호는 메시를 다시 만들 때 달라질 수 있다. 사진 번호와 실제 문 번호의 대응은 실행 로그에 나온다.

`--shot --cliffs`로 B2231 윗길의 미닫이와 B2243 현관 계단, 세 집 아래 옹벽을 확인한다.

상점 옆문에서 길이 55~96cm 낮으면 앞쪽에 1m 이상 지나갈 폭을 확인한 뒤 3~4단을 놓는다. 옹벽 때문에 보행면이 늦게 시작하는 곳은 맨 윗단을 61cm에서 81cm로 넓힌다. 한쪽 난간은 첫 단과 끝단의 높이를 따라가며 보행 충돌에도 쓰인다.

`--shot --upper`는 위층 문과 길을 잇는 세 곳(B2119, B2272, B2331)을 각각 두 방향에서 촬영한다. `tools/plan12/thresholds.py`의 UPPER에 실제 문 중심과 난간 방향, 다리 폭을 기록한다. 아래 골목 높이는 walk.bin에 남긴다. 상판은 hill.json에서 만들고 발 높이가 상판에서 30cm 안쪽일 때만 위층으로 이동할 수 있다. 구역 검사는 같은 위치에서 위층 현관과 아래 골목을 따로 왕복하고 B2331 옆 돌계단도 통과한다.

`--shot --shop-steps`는 상점 계단을 옆에서 촬영한다. B2109·B2297.2·B2297.3·B2487 왼쪽 문은 벽과 나란히 오르고 참에서 돌아선다. B2487 오른쪽 문에는 낮은 단을 놓았다. B1996은 건물 기초에 포함된 기존 계단 윗면을 보행 지도에 쓴다. 구역 검사에서 이 여섯 곳의 발 높이와 왕복, 옆으로 오르는 계단 바깥의 골목 통행도 확인한다.

학교 서쪽과 목욕탕 아래의 전봇대 아홉 곳은 [오노미치역 북쪽 골목](https://www.piatto-shimada.com/blog/categories/%E5%B0%BE%E9%81%93%E9%A7%85%E5%8C%97%E5%8F%A3%E3%81%AE%E8%A6%8B%E3%81%A9%E3%81%93%E3%82%8D-%E8%A6%B3%E5%85%89)과 [반사 표지판 규격](https://www.daito-d.co.jp/products/detail/detail.php?classified=8&id=39)을 참고했다. 검은 바탕에 노란 반사재 네 줄을 붙인 45×35 cm 표지는 목욕탕 아래 굽이 한 곳만 차도 쪽에 붙인다. 위치와 개수, 구역명과 번호는 작품 안에서 정했다. 건널목 신호기의 경고 무늬는 별개다. 다음 거리 감수에서는 배수로, 담장, 노면 표시를 대조한다.
