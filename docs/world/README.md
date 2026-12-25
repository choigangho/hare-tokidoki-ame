# 맑음, 때때로 비 · 마을

저장소 안에서 별도의 Godot 4.8 Forward+ 프로젝트로 실행한다. 현재 맥의 기본 godot 명령은 4.7.2일 수 있으니 실행 파일의 버전을 확인한다. 아래 명령은 저장소 루트 기준이다.

## 공간을 만드는 기준

이 문서의 가게, 치수, 단 수, 배치는 만든 당시의 기록이다. 새로 만들거나 바꿔도 되며, 현재 기준은 [AGENTS.md](../../AGENTS.md)를 따른다.

오노미치 주민에게 익숙한 길을 처음 온 플레이어가 스스로 익혀 간다. 샛길에 잘못 들어섰을 때도 그 길에서만 보이는 풍경을 하나쯤 발견할 수 있게 한다. 실제 골목의 연결과 고저차, 집과 담의 위치를 우선하고 양방향으로 걸으며 시야가 열리는 순간을 확인한다. 빛과 색, 계절에 따른 생활 흔적에는 창작의 여지를 둔다.

현지 기록은 작업 구역의 가까운 지점만 골라 방향과 촬영 시기를 확인한다. 사진에서 읽은 공간 관계와 추정한 치수는 구분한다. 비공개 사진은 게임과 저장소에 넣지 않는다.

해협 계단 위 갈림길은 2019년 6월 두 지점에서 보이는 산 쪽 석축과 통풍 블록, 바다 쪽 집의 낮은 차양을 참고했다. 사진에서 확인한 담과 집 사이의 간격을 바탕으로 길 폭을 추정했다. 윗길에서 계단으로 돌아설 때 두 집 사이로 수로가 드러나는지 확인한다.

지도에서 같은 2.8m 폭으로 기록된 도로도 구간별로 현지 자료와 대조한다. 포장 폭과 담·처마 사이 간격, 캐릭터 중심이 움직일 수 있는 폭을 구분한다. 해협 윗길은 염색집 맞은편 블록담과 나팔꽃 집 석축을 길 쪽으로 내고, 좁은 곳에서 캐릭터 중심이 좌우 약 1~1.2m 범위로 움직이게 했다. 이 수치는 게임 안의 이동 범위이며 다른 골목의 목표 폭으로 쓰지 않는다. 세 줄 왕복 검사는 구간별 통로 중심과 양쪽 여유에 맞춘다.

사진에서 카메라와 치수를 재고 렌더와 비교하는 방법은 [동부 작업 사례](PHOTO_METHOD.md)에 있다. 고친 결과를 클로드에게 검사받는 방법은 [따로](CLAUDE_REVIEW.md) 적었다. 벽과 바닥에 녹물·물때·금을 붙이는 방법은 [자국과 띠](MARKS.md)에 있다. 빛, 폴리곤, 때, 가게 안을 어떤 순서로 손보면 좋은지는 [빛과 재질 끌어올리기](LIGHT_GUIDE.md)에 적었다. 원본 사진 자리에서 한꺼번에 찍는 방법은 [따로](SHOTS.md) 있다.

## 마을 생성과 실행

```sh
~/hare-cache/py11/bin/python tools/world/bake.py
~/Downloads/Godot.app/Contents/MacOS/Godot --path game
```

첫 명령은 전체 지도를 만들 때 쓴다. NumPy, SciPy, Shapely 2.1 이상(GEOS 3.10 이상), scikit-image가 필요하다. game/generated 출력은 Git에서 제외한다. 이 자료가 없으면 첫 구역만 표시된다. 공용 메시·수목·글꼴과 재질은 game/assets에 포함한다.

- F1로 개발자 화면(`world/DevPanel.gd`)을 여닫는다. 장소 바로 가기, 날씨와 시간, 그래픽 단계와 효과별 켜고 끄기, 속도와 그래픽 메모리, 지금 자리를 한곳에 모았다. 그리는 크기나 다듬기를 올릴 때 엔비디아 그래픽카드의 남은 메모리가 모자라면 먼저 알린다. 바깥을 누르면 닫고 다시 걷는다. F2는 화면을 사진 폴더의 `hare-tokidoki-ame`에 저장하고 자리와 날씨를 같은 이름의 글 파일에 적는다. 전체 마을을 구운 뒤에만 나온다.
- 이동은 WASD, 시선은 마우스 또는 방향키, R은 첫 위치로 복귀한다. Esc로 마우스를 풀고 화면을 클릭해 다시 잡는다.
- G로 고화질을 켜고 끈다. 실행 인수 `--fine-detail`로 바로 켤 수도 있다. 화면 크기 그대로 그리면서 원경의 세부 묘사와 접촉 그림자를 보강한다. 사진을 찍을 때는 `--finest-detail`이나 F1의 '전부 최대'로 가로세로 1.5배 이상으로 그려 줄이고 번지는 그림자도 더 곱게 한다. 걸을 때 쓰기에는 느리다. Forward+에서는 가장자리를 네 번 다듬고(MSAA 4배), 햇빛 그림자를 8192로 90m까지 그려 먼 것이 드리운 그림자일수록 가장자리가 번진다(Mobile에서는 4096, 72m). F6으로 2048을 고르면 48m로 돌아간다. G로 끄면 이전 그림자 설정으로 복귀한다. 따로 단 그래픽카드가 있는 PC에서는 고화질로 시작하며 `--plain-detail`로 끈다. 맥에서는 메모리가 모자라 끈 채로 확인한다. 윈도우에서의 속도는 아직 재지 않았다.
- F7로 맑음, 흐림, 비 오는 날, 비 갠 직후, 해질녘의 대기 표현을 순환한다. 실행 인수는 각각 기본값, `--cloudy`, `--rain-air`, `--clearing`, `--dusk`다. 안개가 시작되는 깊이는 15m로 고정하고 빛과 안개의 색, 끝 거리와 농도, 구름을 바꾼다. G 고화질에서는 태양 방향으로 하늘이 보이는 부분을 이용해 빛내림을 근사한다.
- 비 오는 날에는 비가 몇 분에 걸쳐 저절로 약해졌다 거세진다(`world/Air.gd`의 `pour`, 0 보슬비~1 퍼붓는 비). F9로 보슬비, 보통 비, 퍼붓는 비를 차례로 붙박고 한 번 더 누르면 다시 저절로 바뀐다. 실행 인수는 `--pour 0.8`, 코드에서는 `set_pour(0.8)`이다.
- 재질과 조명의 기준(`HareLook`)은 마을 전체에 켜져 있다. 비교할 때만 F8이나 실행 인자 `--old-look`으로 끈다. 전후 비교 촬영은 `res://tests/Look.gd`를 쓴다.
- 그림 없이 색만 칠한 부재에는 `HareFinish`가 쇠·나무·시멘트·회벽의 결을 자동으로 입힌다(`tools/finish/parts.py`, `Surface.gdshader`의 `PARTS`). 부재의 색과 굵기로 고르고, 재질에 `set_meta("part",0~3)`을 적으면 그 결로 정해진다. `--no-grain`으로 한꺼번에 끄고, 켜 둔 게임에서 `bare 파일.tsv`로 아직 색만 있는 면을 적어 본다.
- F6으로 햇빛 그림자 해상도를 2048과 4096 사이에서 바꾼다. 기본 M2에서는 2048, 다른 기기에서는 4096으로 시작한다. 선택은 다음 실행까지 저장하지 않는다.
- 역 뒤 전망길과 지름길이 만나는 나무 쉼터에서 벤치 옆에 서면 E 표시가 나타난다. E로 앉고 마우스나 방향키로 둘러본다. E 또는 WASD로 일어난다.
- main.tscn이 본편 시작 장면이다. 일반 가정집은 실내만 출입을 제한한다. 마당과 현관 앞, 집 사이 틈도 담과 단차를 넘어가지 않고 걸어갈 수 있으면 들어간다. 길과 야외 지면의 높이를 12.5cm 간격으로 계산해 출발점에 연결된 보행면을 사용한다. 굽은 계단은 장면에서 별도로 이어 붙인다. 학교 육교와 아래 차도는 현재 발 높이에 맞춰 두 층을 구분한다. 다른 입체 교차와 장식물 충돌은 아직 일부만 처리한다.
- Alley 장면은 계단만 확인하는 별도 검사 장면이다. 숫자 1~5로 시점을 바꾼다.

## 함께 쓰는 거리 소품

실외기, 온수기, 가스통, 계량기, 환기구처럼 여러 골목에 반복되는 물건은 `game/assets/props/street/`에 있다. 이름과 설명, 크기는 그 폴더의 `street.json`에서 확인한다. 배치와 걷는 판정은 각 구역 파일에서 정한다. 상점가 입구 소품 19가지는 `tools/mesh/street_mouth.py`에서 만들고 `MouthGoods.gd`가 놓는다. 학교 큰 계단 발치 소품 12가지는 `street_school.py`와 `StepsProps.gd`에 있다. 새 소품의 이름은 열려 있는 PR의 `street.json`과도 겹치지 않게 짓는다.

```gdscript
var gear := HareStreetProps.new()
add_child(gear)
gear.put("ac_blocks",wall*Transform3D(Basis.IDENTITY,Vector3(1.2,0,.12)))
gear.put("ac_round",wall*Transform3D(Basis.IDENTITY,Vector3(1.2,.075,.12)),"e8dfc8")
gear.pipe([Vector3(3,3.6,.06),Vector3(3,.4,.06),Vector3(3.4,.1,.06)],.038,"b5ae9c")
gear.finish()
```

- 벽에 붙는 것은 z=0이 벽면이고 +Z가 바깥이다. 바닥에 놓는 것은 y=0이 바닥이다. 단위는 m다.
- 마지막 색은 도장한 면에만 곱한다. 같은 물건을 여럿 놓을 때 조금씩 바꾼다.
- `pipe`는 홈통과 배관을 점 목록으로 잇고 모서리를 둥글린다. `HareStreetProps.bounds("ac_round")`는 크기를 돌려준다.
- 전봇대는 `pole`에 `pole_guard`(줄무늬 보호판), `pole_trans`(변압기), `pole_lamp`(보안등)를 같은 자리에 겹쳐 놓는다. 나무 전봇대는 `pole_wood`다. 완금은 로컬 x, 전선은 z 방향이다.
- `link(전봇대1,전봇대2)`는 두 전봇대를 모든 전선으로 잇는다. 나무 전봇대끼리는 세 번째 인수에 `"pole_wood"`를 준다. 집으로 가는 선은 `wire(시작,끝,처짐)`, 버팀줄은 `guy(위,땅)`으로 만든다.
- `bike_city`, `bike_sport`, `scooter`는 길이 방향이 로컬 x이고 +x가 앞이다. 색 인수로 차체 색을 바꾼다.
- 화분은 `pot_`, `planter_`, `foam_box`로 시작한다. `row(시작,끝,바깥 방향,seed)`는 벽 밑을 따라 크기와 방향을 바꿔 가며 늘어놓고 `[위치, 반지름]` 목록을 돌려준다. `pot_ivy`는 아래로 늘어지므로 선반이나 담 위에 둔다.
- `mirror`, `mirror_twin`(볼록거울), `sign_stop`(止まれ), `sign_hydrant`(消火栓), `vending`, `vending_old`, `vending_bin`, `postbox`는 앞이 +Z다. 거울에 비친 풍경은 그려 넣은 그림이라 실제 골목을 비추지 않는다. 앞서 만든 `SM_P_` 모델 대신 이것을 쓴다.
- 집 앞 물건은 `mailbox`, `mailbox_old`, `mailbox_post`, `intercom`, `umbrella_stand`, `umbrella`, `broom_bamboo`, `broom_set`, `bucket`, `bucket_zinc`, `watering_can`, `tap_post`, `tap_wall`, `hose_coil`이다. 빗자루와 `umbrella`는 z=0인 벽에 기댄 모양이다.
- 빨래는 받침(`dry_stand` 둘 또는 벽의 `dry_bracket` 둘), 장대(`dry_pole`, `dry_bamboo`), 걸리는 것(`hang_towels`, `hang_sheet`, `hang_shirts`, `hang_pinch`, `hang_futon`) 순서로 놓는다. 걸리는 것과 장대는 장대 가운데가 원점이라 같은 높이에 놓으면 맞는다. 바람에 흔들리지는 않는다.
- 가게 앞과 골목 구석: `crate`, `crate_empty`(0.30m 간격으로 쌓음), `boxes`, `bench`, `stool`, `cone` 둘과 `cone_bar`(2.0m), `trash_net`, `trash_board`, `tarp`, `drum`.
- 길바닥: `manhole`, `manhole_plain`, `lid_hydrant`, `drain`, `gutter`와 `gutter_grate`(0.605m 간격으로 이음), `ramp`. 길을 파지 않고 2~8mm 위에 얹는다. 비탈에서는 길 기울기에 맞춰 눕히고, 길 면이 고르지 않아 묻히면 몇 mm 올린다.
- 신사: `torii`(안쪽 폭 3.0m), `torii_red`(1.25m), `lantern_stone`, `komainu_a`(입을 벌림, 참배객이 볼 때 오른쪽), `komainu_un`(다문 입, 왼쪽), `chozu`, `ema_rack`, `offering_box`, `shimenawa`, `nobori`, `jizo`, `fence_stone`(1.50m 간격으로 이음). 현판과 깃발의 신사 이름은 지어낸 朝霧社다.
- 항구: `rope_coil`, `net_pile`, `buoys`, `octopus_pots`, `fish_box`(0.20m 간격으로 쌓음), `fish_rack`, `bollard_sea`, `tire_fender`(안벽 윗모서리가 원점), `lifebuoy`.
- 13m(전봇대는 약 23m)보다 멀면 가벼운 모델로 바뀐다. 한 파일에서 `finish`는 한 번만 부르면 된다.
- 모양을 고칠 때는 `tools/mesh/make_street.py`(화분은 `street_plants.py`, 표지와 자판기는 `street_signs.py`, 집 앞 물건은 `street_home.py`, 빨래는 `street_laundry.py`, 가게 앞은 `street_shop.py`, 길바닥은 `street_ground.py`, 신사는 `street_shrine.py`, 전철은 `street_train.py`, 항구는 `street_harbor.py`)를 고치고 `python3 tools/mesh/make_street.py 이름`으로 다시 만든다. 자전거는 `street_bike.py`에 있고 `mouth_bike_`와 `school_bike_`도 그 몸통을 쓰니 함께 다시 만든다. 실외기는 `street_ac.py`, 스쿠터는 `street_scooter.py`, 계량기와 환기구는 `street_meter.py`에 있다. 치수는 흔한 규격이며 사진을 잰 값이 아니다.

## 맥에서 다른 작업을 하면서 화면 감수하기

저장소 루트에서 다음 명령을 실행하면 Godot 4.8의 내장 화면에 Metal로 그린다. 게임 창을 열지 않고 소리와 사용자 입력을 끈다. 에디터에서 직접 F5로 실행하면 평소처럼 조작할 수 있다.

```sh
python3 tools/agent/render.py -- --overview
python3 tools/agent/render.py --resolution 960x540 -- --routes
python3 tools/agent/render.py --script res://tests/Bench.gd -- --summit
```

촬영 파일은 기존과 같이 `/tmp/hare-town-0.png`부터 덮어쓰므로 한 번에 한 작업만 실행한다. 내장 화면에 필요한 디버거 연결은 실행 중에만 로컬에서 열며 수신 내용을 저장하지 않는다. 시간 제한은 기본 180초이며 `--timeout 초`로 바꾼다. GPU와 메모리는 다른 앱과 공유하므로 성능 측정값은 그때의 부하에 영향을 받는다.

## 검사

```sh
bin=~/Downloads/Godot.app/Contents/MacOS/Godot
"$bin" --headless --path game --script res://tests/CheckStair.gd
"$bin" --headless --path game --script res://tests/CheckRoute.gd -- --districts
"$bin" --path game --script res://tests/Bench.gd
"$bin" --path game --script res://tests/Bench.gd -- --summit --compact-shadows
"$bin" --path game --script res://tests/Bench.gd -- --summit --full-shadows
"$bin" --path game --script res://tests/Hidden.gd -- --old-look --every 24 --part 0/6
"$bin" --path game -- --shot --overview
```

집과 비탈 뒤에 완전히 숨은 물건은 그리지 않는다(`HareOccluders`). 가리는 면은 `tools/world/occluders.py`가 구운 집과 땅에서 뽑으며, 이 자료만 다시 만들 때는 그 파일을 바로 실행한다. `Hidden.gd`는 길을 따라 네 방향을 보며 숨은 것을 뺀 화면과 모두 그린 화면이 같은지 견준다. 집의 벽이나 지붕을 구운 뒤 엔진에서 숨기거나 뚫는다면 이 검사를 돌린다.

물건을 더 놓을 때는 개수보다 삼각형을 아낀다. 맥(M2 8GB)에서 잰 값으로 화면에 보이는 삼각형 100만 개가 그림자까지 1.7~1.9 ms, 작은 물건 1,000개가 0.2~0.3 ms다(`Cost.gd -- --only 여유`). 작은 부재를 한 메시로 묶는 것도 해 보았지만 그리기 횟수만 반으로 줄고 시간은 그대로였다.

렌더러는 Forward+다. 구석 그늘은 `Look.gd`가 켜고 웅덩이의 비침은 `Mirror.gdshader`가 그리며, 비교할 때는 `render.py --renderer mobile`로 예전 방식을 띄운다. 맥에서 효과와 폴리곤을 얼마나 더 얹을 수 있는지는 `python3 tools/agent/limit.py /tmp/hare-limit`로 잰다. 묶음마다 게임을 새로 켜서 한 단계씩 그림과 시간과 메모리를 남기고, 메모리가 모자라면 스스로 멈춘다.

그림은 `HarePictures`, 간판 글꼴은 `HareFonts`에서 받아 나눠 쓴다. 구역마다 따로 읽으면 글꼴 하나에 10 MB 안팎, 1K 그림 한 장에 5 MB가 더 든다. 색 그림은 `--headless --script res://tests/Press.gd`가 압축본을 `generated/pictures`에 만들어 두면 4분의 1만 쓴다. 새 그림을 쓴 뒤 한 번 돌리면 되고, 돌리지 않아도 화면은 그대로다.

`--stream`을 붙이면 멀어서 어차피 그리지 않는 모형을 디스크에 내려놓고 다가가면 보이기 전에 다시 불러온다(`HareStream`, 아직 기본은 꺼짐). 물건마다 정한 그리는 거리(`visibility_range_end`)에 여유 30 m를 더해 부르므로, 새 물건에도 이 거리를 정해 두면 저절로 맡는다. 거리를 정하지 않은 물건, 스스로 움직이는 물건에 딸린 것, 스크립트가 붙은 것은 늘 올라와 있다. 여러 개를 놓은 묶음(MultiMesh)은 놓은 자리까지 함께 내려놓는다. 엔진이 자리 하나에 200바이트쯤 쥐기 때문이며, 켜지는 전구처럼 다른 코드가 쥐고 고쳐 쓰는 묶음은 남긴다. 첫 화면은 가까운 것의 셰이더 준비가 끝날 때까지 가려 둔다. `--steady`를 붙이면 한 장에 33 ms가 넘는 동안 그리는 크기를 두 단계까지 줄였다가 되돌린다(`HareSteady`). 둘의 규칙은 `CheckStream.gd`가 검사하고, 걸으며 멈칫하는 곳은 `Hitch.gd -- --stream --walk HARBOR_VIEW`로 찾는다.

계단 검사는 첫 굽은 계단과 가까운 집·석축의 겹침을 확인한다. 왕복 검사는 첫 구역, 학교 앞길, 상점길, 육교 위·아래, 서쪽 선로 옆길, 두 집 앞(B2371·B2372)에서 카메라 이동과 건물 윤곽을 확인한다. 성능 검사는 기본 13개 시점을 측정한다. --summit은 북서쪽 정상 일대 4개 시점만 측정한다. --compact-shadows는 2048, --full-shadows는 4096을 사용한다. 마지막 명령은 맥에서는 /tmp, Windows에서는 Godot 프로젝트의 사용자 데이터 폴더에 hare-town-0.png부터 9.png까지 기록한다. --overview 대신 --routes를 붙이면 보행 경로 눈높이 열여덟 곳을 담는다. --bridge는 육교 위아래 여섯 시점을 기록한다.

## 자료

일본 국토지리원(国土地理院)의 [지리원 타일과 표고 자료](https://maps.gsi.go.jp/development/ichiran.html) 및 [© OpenStreetMap contributors](https://www.openstreetmap.org/copyright) (ODbL)를 가공했다. 변환과 원자료는 docs/design/v11/PLAN_v11.md, 표면 자료는 game/assets/textures/cc0/SOURCES.md를 참조한다.

## 바다와 원경

원경은 일본 국토지리원의 [지리원 타일](https://maps.gsi.go.jp/development/ichiran.html) 표고 자료(dem_png 14단계)와 건물 벡터 자료(experimental_bvmap 16단계)를 가공했다. 출처는 国土地理院이다. 좌표계는 기존 마을과 같은 EPSG 6671이며 격자 간격은 10 m다. 건너편 건물은 윤곽을 감싼 사각형을 쓰고 층수와 지붕 색은 연출용으로 추정했다. 원경은 걸을 수 있는 지면에 포함하지 않는다.

일반 생성은 tools/world/data의 coast.npz와 coast_lots.npz를 사용한다. 원자료 갱신이 필요할 때만 pyproj, Pillow, mapbox-vector-tile이 있는 환경에서 coast_dem.py와 coast_lots.py에 각각 캐시 폴더를 인수로 준다. 지도 갱신 후 tools/world/coast.py를 실행하면 Coast.glb와 해안까지의 거리를 담은 channel.bin, 물에 비치는 섬과 지붕의 높이를 담은 relief.bin을 함께 생성한다. 반영에는 10m 격자와 나무 높이 근삿값을 쓴다. 기존 생성 자료에 relief.bin이 없으면 섬의 반영은 생략된다.

`--shot --ferry`는 전망 계단 세 곳과 선착장·해상 감수용 시점 여섯 곳에서 운항 단계를 고정해 촬영한다. 마지막 두 장에서 맞은편 수리장과 산책로 난간에서 본 수로를 확인한다. 연락선, 두 부두, 수리장은 작품을 위해 만든 원경이다. 수리장 선체 위치를 바꾸면 tools/world/shipyard.py와 Channel12.gdshader의 반영 위치도 함께 맞춘다. 게임에서는 72초 운항 후 24초 정박하고 반대 방향으로 출발한다. `tests/CheckRoute.gd -- --districts`에서 한 주기 동안 이동과 정박, 항적 방향을 확인한다.

`--shot --ascent`는 전망길을 올라가는 방향으로 찍는다. `--shot --trails`는 선로 위와 신사 옆 흙길, 두 길이 이어지는 계단을 확인한다. `tools/world/trails.py`가 보행 경로에서 두 구간을 찾아 `trail.bin`에 흙길 폭을 기록한다. 차도나 계단 위에는 풀을 심지 않는다.

`--shot --high-windows`는 G6 해협 계단 옆 B2354의 윗길과 아랫길을 여덟 방향에서 찍는다. N284·N289의 미닫이창, 배관, 외부 계단과 경사진 석축을 참고했다. 아랫문 위치를 유지하면서 윗길에 맞춘 처마 높이와 철제 계단 다섯 단은 추정이다. 이전 지도는 tools/world/bake.py로 다시 생성한다.

`--shot --fork-light`는 비탈 화단과 목조집, 계단참과 원경을 가로 화면 여섯 장으로 저장한다. `--shot --air-study`는 다섯 가지 대기 설정마다 같은 원경과 갈림길을 찍는다.

`--shot --brick-bend`는 F6 목조집에서 G6 벽돌담으로 넘어가는 길과 낮은 담 너머를 다섯 방향에서 찍는다. N291·N292를 참고해 석축 윗부분을 기울이고 철책을 둥글게 이었다. 담의 경사와 길 가장자리 폭은 사진에 따른 추정이다.

`--shot --press-bend`는 인쇄소 서쪽 굽이와 LN011 아래 열세 단을 다섯 방향에서 찍는다. N276·N281의 기와 담과 판자 울타리를 참고했다. 사진 속 계단과 지도의 방향이 달라 길과 단 높이는 기존 지도를 따랐다.

`--shot --garden-steps`는 목조집 앞 갈림길과 산쪽 계단, 참에서 보는 바다, 인쇄소 쪽에서 접근하는 모습과 빗물관 아래 돌바닥을 여섯 방향에서 찍는다. N288의 흰 손잡이와 꺾인 석축, 목조집의 붉은 판벽을 참고했다. 산쪽 12단은 지형과 집 사이 간격에 따른 추정이다. N287은 서쪽 오르막에 있다.

`--shot --upper-fork`는 오른쪽으로 꺾이는 참, 중간 참, 위에서 내려다본 계단, 윗길의 집 사이, H270과 H315를 차례로 찍는다. 사진에서 가려진 구간은 기존 윗길까지의 높이 차 5.04m를 기준으로 14단씩 두 번 오르도록 구성했다. 실제 단수와 목적지는 확인되지 않았다.

원본 대조에는 640×640 창과 90도 화각을 쓴다. `--shot --n288`은 정면, 왼쪽 아래, 정면 아래, 오른쪽 아래를 찍는다. `--ring`을 추가하면 H000부터 45도씩 여덟 방향을 수평으로 찍는다. `--sides`는 H270, H135, H000 순서다. `--landing`은 계단참 전망을 추가한다. 플레이 시야각은 그대로다.

N288의 촬영점은 게임 골목과 두 첫 단에 맞춘 (93.55, 31.16, −72.09)다. 사진의 H값에 일괄 −24도를 더한 뒤 0~360도로 환산한다. H135는 게임 111도, H270은 게임 246도다. 사진의 이동 방향과 게임 도로를 맞춘 지역 회전이며 진북 보정이나 GPS 실측값으로 해석하지 않는다. 사진마다 회전을 따로 조정하지 않는다. 계단참은 별도 시점이다.

- `python3 tools/validation/n288.py 원본폴더 --neighbors`로 수평 8면씩 N287·288·291·292의 원본 JPEG를 읽는다. NumPy, SciPy, Pillow, scikit-image가 필요하다. 파일명 예시는 `N288_h135_p+00.jpg`다. `python3 tools/validation/n288.py /tmp --render`는 방금 찍은 여덟 장의 겹침 각도를 검사한다.
- N288 원본은 45도 간격을 가정하면 초점거리 320.62~320.70px다. 각 방향의 겹친 영역만 비교하므로 절대 위치나 모델 정확도를 검증하지 않는다. 공통 방위와 중앙 투영을 가정한 특징점 대조에서 N287 쪽은 약 281도(56/82쌍), N291 쪽은 108도(17/50쌍), N292 쪽은 108도(8/29쌍)였다. N292는 대응점이 적어 참고용이다.
- 게임에서 서쪽으로 (90.37, −70.96), 동쪽으로 (97.41, −71.86)을 보면 각각 약 250도와 87도다. 양쪽에 같은 회전을 적용해도 굽이 차이는 남는다. 1.56m 눈높이와 평평한 발밑을 가정한 첫 단 위치는 초기 배치에만 썼다. 사진과 지형의 높이, 단수와 상단 연결은 추정이다.

`--shot --press-reference`는 N276 두 방향과 N281 한 방향을 찍는다. `--n288`과 함께 쓰면 목조집부터 저장한다. `--survey`는 인쇄소 쪽 촬영에서만 기록 평면 좌표와 게임 보행 높이를 사용한다.

`--shot --f6`는 전체 지도에서 인쇄소 동쪽부터 목조집까지 네 지점을 잇는다. 0~2번은 목조집 쪽, 3~5번은 인쇄소 쪽을 보행 눈높이로 찍는다.

--shot --harbor는 보행면 여섯 곳에서 바다 쪽을 두 방향씩 찍는다. --shot --viewwalk는 출발점에서 전망 지점으로 가는 경로를 점검한다. CheckRoute의 --districts 검사에 HARBOR_VIEW 왕복이 포함되며 Bench의 다섯 번째 고정 시점은 전망 지점이다.

--shot --hill은 전망 계단과 난간, 현관을 13곳에서 확인한다. 0~9번은 보행면 눈높이, 10~12번은 B1966 현관과 층계참을 확인하는 고정 카메라다. 비탈의 수국과 풀은 tools/world/plant.py의 banks가 실제 지면 삼각형 위에 놓는다. 보행 지도는 현관의 기존 계단과 층계참까지 사용하며, 화분을 놓은 확장부는 장식이다.

## 외벽과 창

`--shot --windows`로 선로 옆 주택의 창과 처마를, `--shot --blinds`로 대나무 발과 집 사이 틈을 확인한다. 외벽의 음영 지도 `shade.bin`은 `Homes.glb`의 창과 차양 위치에 맞게 생성되므로 함께 갱신한다. 지도 파일이 없어도 외벽 재질은 그대로 표시된다.

창유리의 `window_view.bin`에는 각 창 중심에서 지붕과 지형이 하늘을 가리는 각도를 128방향으로 저장한다. 창 순서가 바뀌면 `Land.glb`, `Homes.glb`와 함께 다시 생성한다. 반사 자료가 없는 경우에는 하늘빛만 표시한다. 창 안쪽은 실제 실내 대신 불투명한 두 겹의 커튼과 블라인드로 표현한다.

`--shot --units`로 실외기와 온수기, 배관, 창가 화분을 여섯 시점에서 확인한다. 배관은 창틀 아래로 줄이고 실외기 받침은 비탈에서도 벽에 붙인다.

## 현관 감수

마을 생성 시 tools/world/stoops.py가 건물 메시의 문 아래에서 바깥쪽으로 36·50·66·82 cm 떨어진 보행면을 문 폭 방향 세 지점에서 확인한다. 결과는 game/generated/stoops.json에 저장한다. 문 앞 표본 없음은 이 열두 점 중 출발점에 연결된 보행면이 없다는 뜻이다. 지도상 집 수와 메시의 문 수는 다르다.

`--shot --stoops`로 자동 생성된 디딤돌을 촬영하고 `--shot --entries`로 고정 시점의 현관 정면과 옆면을 확인한다. `tests/CheckRoute.gd -- --districts`는 각 발판 앞길에서 출발해 한 단씩 발 높이를 확인하고 같은 길로 돌아온다.

`--shot --thresholds`는 묻힘 후보와 고저차, 통행 폭·경사를 따로 확인할 문을 보행자 눈높이에서 촬영한다. `--doors=339,341,562,609,610,614`을 함께 주면 상태에 관계없이 지정된 문만 촬영한다. 문 번호는 메시를 다시 만들 때 달라질 수 있다. 사진 번호와 실제 문 번호의 대응은 실행 로그에 나온다.

`--shot --cliffs`로 B2231 윗길의 미닫이와 B2243 현관 계단, 세 집 아래 옹벽을 확인한다.

상점 옆문에서 길이 55~96cm 낮으면 앞쪽에 1m 이상 지나갈 폭을 확인한 뒤 3~4단을 놓는다. 옹벽 때문에 보행면이 늦게 시작하는 곳은 맨 윗단을 61cm에서 81cm로 넓힌다. 한쪽 난간은 첫 단과 끝단의 높이를 따라가며 보행 충돌에도 쓰인다.

`--shot --upper`는 위층 문과 길을 잇는 세 곳(B2119, B2272, B2331)을 각각 두 방향에서 촬영한다. `tools/world/thresholds.py`의 UPPER에 실제 문 중심과 난간 방향, 다리 폭을 기록한다. 아래 골목 높이는 walk.bin에 남긴다. 상판은 hill.json에서 만들고 발 높이가 상판에서 30cm 안쪽일 때만 위층으로 이동할 수 있다. 구역 검사는 같은 위치에서 위층 현관과 아래 골목을 따로 왕복하고 B2331 옆 돌계단도 통과한다.

`--shot --shop-steps`는 상점 계단을 옆에서 촬영한다. B2109·B2297.2·B2297.3은 벽과 나란히 오르고 참에서 돌아선다. B1996은 건물 기초에 포함된 기존 계단 윗면을 보행 지도에 쓴다. 구역 검사에서 이 네 곳의 발 높이와 왕복, 옆으로 오르는 계단 바깥의 골목 통행도 확인한다.

학교 서쪽과 목욕탕 아래의 전봇대 아홉 곳은 [오노미치역 북쪽 골목](https://www.piatto-shimada.com/blog/categories/%E5%B0%BE%E9%81%93%E9%A7%85%E5%8C%97%E5%8F%A3%E3%81%AE%E8%A6%8B%E3%81%A9%E3%81%93%E3%82%8D-%E8%A6%B3%E5%85%89)과 [반사 표지판 규격](https://www.daito-d.co.jp/products/detail/detail.php?classified=8&id=39)을 참고했다. 검은 바탕에 노란 반사재 네 줄을 붙인 45×35 cm 표지는 목욕탕 아래 굽이 한 곳만 차도 쪽에 붙인다. 위치와 개수, 구역명과 번호는 작품 안에서 정했다. 건널목 신호기의 경고 무늬는 별개다.

[서쪽 비탈 골목](https://ameblo.jp/shibuyao2/entry-12774211109.html)과 [동쪽 옛 절 순례길](https://sweetshuntertsukiusagi.blog.jp/archives/549166.html)의 붉은 주소판을 참고했다. 선로 옆 전봇대 세 곳과 학교 서쪽·목욕탕 아래 아홉 곳 가운데 건널목, 학교 서쪽, 목욕탕 아래에만 주소판을 달았다. 조명과 그림자를 받는 콘크리트 표면에 거푸집 이음선과 하단 물때를 더했다. 동네 이름과 번호, 부착 위치는 창작이다. `tests/CheckRoute.gd`가 보행 시점에서 주소판 앞면 방향, 선로 옆의 옛 줄무늬 제거와 건널목 도색 보존을 검사한다.

학교 서쪽 비탈은 [오노미치 주택가](https://www.housedo.com/tochi/3755969.html)의 좁은 포장길과 흰 난간을 참고해 중앙선을 비워 두었다. `world/districts/school/SchoolBarrier.gd`는 양쪽에서 같은 단면을 공유하도록 굽이마다 강판과 연석을 잇고 끝을 바깥으로 감는다. 반사판과 지주 위치, 도장 마모는 작품에 맞춰 정했다. `Drain12.gdshader`는 배수로의 누적 길이에 맞춰 덮개의 모서리와 손잡이, 쇠살의 마모를 표현한다.

거리 감수 범위에 새로 연결한 동쪽 철길과 윗골목도 포함한다. 오노미치의 차도 굽이, 주택가 골목, 계단길 사진을 나눠 보고 전봇대 하단 보호대와 작은 반사판의 유무·높이·방향을 대조한다. 배수로, 담장, 노면 표시도 같은 장소의 사진과 비교한 뒤 차이가 확인된 곳부터 손본다.

동쪽 철길 전망 계단에서 LN043을 지나 LN090의 58단을 오르면 LN025 윗골목으로 이어진다. `tools/world/east_climb.py`에서 포장과 난간, 보행 높이를 같은 단면으로 만든다. `tests/CheckRoute.gd -- --districts`에서 단마다 높이를 대조하고 가운데와 양쪽 24cm 간격으로 전 구간을 왕복한다.

철길 전망 갈림길은 LN089의 첫 26m를 따라간다. 원래 길이 지도 경계 너머로 이어지는 쪽은 현재 난간이 있는 전망 참으로 마무리했다. `east_spur.py`의 단면으로 4단을 내려갔다가 3단·5단·4단을 오른다. `world/districts/east/EastBank.gd`는 B2193~2195, B2197~2198, B2590~2592와 원경 지도 세 곳의 윤곽에 맞춰 집과 농기구 창고를 배치한다. 집의 높이, 마루와 지붕 모양, 감귤밭과 전망 참은 작품을 위해 구성했다. 원경 집 세 채는 `coast.py`에서도 중복을 제외한다.

동쪽 58단 위에서 오른쪽으로 꺾으면 LN083의 51.5m 능선길을 따라 17단을 더 올라 수로가 보이는 벤치에 닿는다. 벤치 앞에서 E로 앉거나 일어선다. 길 끝은 원래 지도의 갈림점 직전에 나무판 24장을 깐 전망 참으로 구성했다. 바로 북쪽 LN057은 아래 15단까지 연결했다. 그 위로 보이는 길은 아직 보행 범위 밖이다.

`tools/world/east_ridge.py`가 길, 단면, 난간, 판재와 경계 지형을 만든다. 굽이의 집은 B2184~2186 위치를 참고해 배치했고 집 모양, 식생과 전망 참은 작품 안에서 정했다. 구역 검사에서 두 길의 가운데와 좌우 24cm를 왕복하며 보행 높이, 난간, 벤치 충돌과 앉고 일어선 뒤의 시점을 확인한다.

동쪽 58단 위에서 북쪽으로 가면 LN057의 첫 15단을 지나 LN133, LN139, LN106으로 이어진다. 신사 뒤 사거리에서 남쪽 계단 LN004를 내려가 LN025를 따라 돌아오면 181.9m다. 보행 지도의 북쪽 끝은 327m다.

고개에서 LN098 동쪽 20단과 LN029 북쪽 47단을 각각 올라갈 수 있다. 두 길의 끝에는 돌아서서 내려다보는 참을 두었다. 단 수와 전망을 위한 식재는 창작이다. 순환길과 공유하는 입구의 바닥은 생성 시 겹침과 틈을 검사한다. 두 길 모두 가운데와 좌우 24cm에서 왕복하며 각 디딤면 높이와 난간 충돌을 확인한다.

`tools/world/north_loop.py`는 94.5m 구간의 계단 97단과 돌담을 만든다. `four_steps.py`는 사거리의 네 길이 높이 31.74m인 층계참에서 만나도록 75단을 배치한다. 원래 길의 중심선을 참고했고 경사와 단 수, 돌담 사이의 화단은 작품에 맞게 조정했다. `tests/CheckRoute.gd -- --districts`에서 고갯길 세 줄, 사거리 네 방향의 높이와 왕복, 순환길 양방향을 확인한다.

북쪽 비탈의 B2093, B2101, B2105는 `world/districts/hillside/NorthHomes.gd`에서 외관을 만든다. 지도 윤곽은 배치와 나무를 비울 범위, 지면 그림자에 쓴다. 지붕과 창의 배치, 부엌 증축부, 마당과 계단, 창고 용도는 창작이며 보행 범위는 공공 골목에 한정한다. 아래 집의 쪽문은 난간과 같은 충돌선을 쓴다.

북쪽 지형을 만들 때 `north_loop.check_clearance`가 디딤판과 참 하나당 17×7개 위치에서 원래 지형이 포장 위로 4.5cm 넘게 솟는지 확인한다. 지형 표본이 없는 곳과 길 가장자리의 작은 틈은 화면으로도 확인한다. `world/nature/StepLeaves.gd`의 마른 잎과 잔돌은 보행 높이와 맞는 단에만 놓는다. `Patina12.gdshader`의 물자국은 빗물의 흐름을 계산하지 않고 축대 물빼기 관 위치에 맞춘다.

북쪽 전망대의 돌담 두 줄과 레몬나무 일곱 그루는 지형에 맞춰 만든 작품 속 밭이다. `north_loop.py`에서 밭과 과수의 높이를 함께 맞춘다. `world/nature/BankPlants.gd`의 덩굴은 집의 축대에서 내려오며 `world/nature/Understory.gd`는 고사리와 흰 들꽃을 만든다. `--script res://tests/Bench.gd -- --north-garden`으로 이 구역 다섯 곳을 측정한다. 기본 측정 12번은 카메라 가게 앞 보행면으로 옮겨 이전 기록과 시점이 다르다.

### 신사 뒤뜰

북쪽 사거리에서 LN004 계단을 내려오면 해발 25.9m의 B2086 뒤뜰로 들어간다. 신사 위치와 외곽선을 바탕으로 동쪽 입구와 두 석등, 녹나무와 돌길을 창작했다. 본전 안쪽은 울타리로 구분한다. 두 번째 문을 원점으로 삼아 `tools/world/shrine.py`에서 나무와 보행면을, `world/districts/shrine/ShrineGarden.gd`에서 담장과 석등, 본전 뒤 목재와 돌길을 만든다. 구역 검사에서 길 가운데와 양옆 28cm를 왕복하고 석등과 울타리 안쪽의 진입 제한을 확인한다.

### 동쪽 철길 앞 큰길과 샛길

세 샛길의 첫 7개 구간에서 방향을 얻고 큰길 외측선과 배수로, 연석의 양 끝을 각각 곡선으로 잇는다. 교차로에서는 도로 중심과 가장자리의 높이가 달라 `world/roads/EastAvenue.gd`에서 보행 지도의 세 지점을 단면마다 읽는다. 감귤 가게 옆은 쇠살 덮개를 거쳐 항구 쪽 배수로에 연결한다. 도로 위치와 너비는 지도에서 가져왔고, 곡선 모양과 도색, 점자블록 위치는 창작이다. 구역 검사에서 세 입구를 가운데와 양옆 32cm로 왕복하고 두 배수로의 연결 오차를 확인한다.

### 동쪽 전망 계단의 시계점

B2515의 위치와 윤곽을 바탕으로 시계점(汐見時計店)을 창작했다. 휴일이라 셔터와 문은 닫혀 있고, 돌출시계는 학교처럼 오후 3시 42분으로 고정했다. `east_steps.py`가 층계참에서 쪽문까지 이어지는 바닥과 위아래 난간을 만든다. 구역 검사에서 입구 세 줄을 왕복하며 화분, 쪽문, 난간의 경계도 확인한다.

`utilities.py`는 집을 생성할 때 계량기와 위아래 관이 창에 걸리면 같은 벽에서 가까운 빈 곳을 찾는다. 기존 창틀이나 덧문, 다른 설비를 피할 수 없으면 본체와 부속을 함께 생략한다.

### 선로 옆 사진관

기본은 2026년 진열창이다. `-- --studio-2036`을 붙여 실행하면 사진관만 2036년의 합판과 매물 안내로 바뀐다. 4장 시오리가 창을 짚는 순간에는 `studio.touch_glass(true)`로 흔적을 남길 수 있다. `studio.set_year(2036)`은 손자국을 지우고 진열물을 감춘다. 아직 본편 장면표와 연결하지 않았다.

`prints/ferry.jpg`와 `prints/hillside.jpg`는 각각 게임 안의 연락선과 서쪽 아랫길을 Godot 카메라 시야각 40도로 담았다. `prints/wedding.jpg`는 상상의 부부를 그린 소품이다. 내장 image_gen에서 생성한 뒤 게임용 JPEG로 축소했다.

<details>
<summary>혼례 사진 생성 프롬프트</summary>

A single 4:5 portrait, edge-to-edge faded sepia silver gelatin wedding photo from a small Japanese port town studio around 1970. Fictional Japanese newlyweds in their late twenties, bride on the left in a long-sleeved white lace wedding dress holding a modest lily bouquet, short veil, groom on the right in a dark formal suit with a small boutonniere. Standing close, looking into camera with gentle shy smiles. Formal three-quarter length portrait, well balanced dark and light silhouettes, painterly gray studio backdrop and soft side light, subtle film grain and warm aging. No visible frame, no margins, no writing, no watermark, no logos, no other people.

</details>

## 마을 동물

고양이·작은 새·곤충·솔개·금붕어는 `python3 tools/animals/build.py [cat bird insect kite goldfish]`가 numpy만으로 만들어 `game/assets/animals/`에 넣는다. 치수·무늬·자세·동작은 `tools/animals/`의 `cat.py`, `bird.py`, `insect.py`, `kite.py`, `goldfish.py`에서 고친다.

- 고양이는 다섯 종류다: 고등어(`tabby`), 꼬리 짧은 삼색(`calico`), 장모 치즈(`ginger`), 귀 접힌 회색(`grey`), 날렵한 검정(`black`). 체형·귀·털·꼬리·눈매는 `cat.py`의 `BREEDS`, 빛깔은 `Cat.gd`의 `BREEDS`에 있다. `build.py grey`처럼 하나만 만들 수 있다. 앉는 높이와 꼬리 각도, 털 고를 때 앞발 자리는 `fit()`이 종류마다 스스로 찾는다.
- 얼굴은 실제 크기로 빚어 `head` 배율로 키운다. 눈은 얼굴에 붙은 막 위에 셰이더로 그리며, 눈매와 털 길이, 걷는 빠르기는 glb에 실려 `Cat.gd`가 셰이더에 넘긴다. 입과 코의 자리(`mouth`, 코)를 옮기면 `CatLids.gdshaderinc`의 같은 식도 고친다.
- 성격은 두 곳에 나눠 있다. 가만히 있을 때의 표정과 몸가짐(눈꺼풀 기울기 `slant`, 입꼬리 `smile`, 동공, 목·머리·귀·꼬리)은 `cat.py`의 `BREEDS`, 사람이 다가올 때의 태도(알아채는 거리, 바라보는 시간, 눈인사, 바꾸는 자세)는 `Cat.gd`의 `TEMPERS`다. 고등어는 붙임성, 삼색은 새침, 치즈는 느긋, 회색은 겁 많음, 검정은 호기심이다. 값은 조금씩만 달리해 과장하지 않는다.
- 고양이가 있는 자리와 하루는 `game/world/animals/Cats.gd`에 있다.
- 작은 새는 참새·비둘기·갈매기·동박새·할미새·제비 여섯 종류다. 모양과 무늬는 `bird.py`의 `BREEDS`, 겁내는 거리와 빠르기는 `Birds.gd`의 `HABITS`에 있다. 무리를 놓는 곳은 `Birds.gd`의 `build()`이고, 바라는 곳 둘레에서 실제 바닥을 찾아 앉힌다.
- 놀란 새는 전깃줄(`SchoolLine.gd`의 `runs`), 부두 난간(`Quay.gd`의 `rails`), 감나무 가지(`BOUGHS`)로 날아간다. 이 셋을 옮기면 앉는 자리도 따라간다. 감나무 모형을 새로 만들면 `BOUGHS`를 다시 잰다.
- 잠자리(고추잠자리·밀잠자리)와 나비(흰나비·푸른나비·호랑나비)는 `Swarm.gd`의 `SITES`에 적은 곳에서 떠돈다. 날갯짓은 `Insect.gdshader`가 그린다.
- 동물 소리는 `game/world/animals/Voices.gd`가 낸다. 소리마다 크기와 들리는 거리는 `SOUNDS`, 우는 사이는 `Birds.gd`의 `HABITS`(`talk`)에서 고친다. 매미는 실제 녹나무에서 울고 사람이 나무 밑에 오면 그친다. 파일은 `python3 tools/audio/make_animals.py`가 원본 녹음에서 잘라 만들고, 출처는 `game/assets/audio/animals/CREDITS.md`에 있다. 참새와 할미새 녹음은 CC BY라 게임 크레딧에 이름을 넣어야 한다. 까마귀 소리는 넣지 않는다.
- 녹나무 쉼터는 고양이 두 마리로 이미 무거워 새와 곤충을 두지 않는다.
