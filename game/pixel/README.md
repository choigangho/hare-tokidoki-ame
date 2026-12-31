# 손도트 3D 상점가 (실험)

상점가 입구(N297)를 비 갠 저녁, 노을 속의 도트 3D로 만들어 본 것이다. 본편과 이어지지 않고, 메인에 합치지 않는다.

- 가게를 새로 짓거나 나눠 맡을 때는 [HANDOFF.md](HANDOFF.md) 부터 읽는다.
- 먼저 그림 찍기: `python3 tools/pixel/draw.py` (numpy, Pillow 필요, 40초쯤). 그림은 커서 저장소에 넣지 않는다. 1m가 96점(바닥은 64점)이고 사진 재질은 쓰지 않는다.
- 켜기: `godot --path game res://pixel/Street.tscn` (WASD 걷기, Shift 빨리, 마우스 시선, P 고운 화면과 굵은 도트 화면 바꾸기, Esc 마우스 놓기). 가게는 문 앞으로 다가가면 열리고 그대로 걸어 들어간다.
- 가게 문과 방(`Shop.gd`): 방은 앞면 바로 뒤에 진짜로 서 있고, 평소에는 그림 한 장 두께로 눌려 있다. 문이 열리면 걸어 들어간 만큼만 그림이 물러나며 물건을 제자리에 하나씩 남긴다. 멈추면 멈추고, 물러나면 다시 납작해진다. 접는 셈은 `fold.gdshaderinc` 하나에 있고, 빛은 언제나 펼쳐진 자리에서 받는다.
- 접지 않는 가게(`still`, 지금은 라멘집): 물건은 처음부터 제자리에 있고 움직이지 않는다. 밖에서는 김과 역광에 가려 그림자로만 보이다가, 다가선 만큼 공기가 맑아지며 빛과 옆면이 살아난다. 셈은 `fold.gdshaderinc` 의 `murk`. 접는 방식은 작위적으로 보여서 다시 짓는 가게부터 이쪽으로 바꾼다.
- 화려함과 디테일은 다르다. 한 가게에서 눈에 띄는 것은 한둘만 두고, 나머지 면은 `ramen.py` 의 `HUSH` 처럼 무늬·밝기·색기를 눌러 물러나게 한다. 남는 힘은 쓰던 흔적과 작은 움직임(`worn`, `small_life`)에 쓴다.
- 라멘집 2층(`Ramen.gd` 의 `upstairs()`, 그림은 `tools/pixel/own/nikai.py`): 의자에 앉는 자리. 내민 창의 바닥이 거리를 내려다보는 상이다. 빛 층은 16 이라 아래층 등과 섞이지 않는다. 걷는 자리는 `WAYS` 표. 그릇은 음식 승강기로 오르고 점원이 받는다(`carried()`).
- 음악다방 `shops/Uta.gd`(그림은 `tools/pixel/uta.py`): 뒷골목의 검은 목조집(본편 N315) 2층. 겉과 계단의 그림은 `tools/pixel/own/saka.py`. 틀어진 골목이라 `SPOT` 을 `Lanes.gd` 의 축으로 돌려 앉힌다. 꾸밈은 오래된 음악다방의 정석(스피커 한 쌍, 음반장을 등진 카운터, 우단 의자와 낮은 탁자)이고, 다른 점은 공기와 빛에서만 낸다. 캄캄한 방이라 문을 열면 빛줄기만 보이고, 걸어 들어간 만큼 눈이 어둠에 익는다(`adapt`). 대사가 없다.
- 양복점 `shops/Tailor.gd`(그림은 `tools/pixel/own/tailor.py`): 골목 모퉁이의 단층 간판집. 물 빠진 푸른 나무와 회칠 벽이고, 진열창으로 든 낮은 볕이 재단대에 떨어진다. 밖에서는 유리에 맞은편 거리가 비쳐 안이 덜 보이다가 다가서면 비침이 걷힌다(`sheen`). 전신 거울에는 방과 손님, 그리고 나도 비친다(`mirror`, 거울 속 사람은 `twins`).
- 붕어빵집 `shops/Taiyaki.gd`(그림은 `tools/pixel/own/taiyaki.py`): 길가에는 지붕 낮은 굽는 칸만 나와 있고, 옆 마당 끝의 김 서린 미닫이 너머에 옥색 널벽의 먹고 가는 방이 있다. 굽는 이가 틀을 뒤집는 때(`FLIPS`)는 두 파일이 같아야 한다.
- 오뎅집 `shops/Oden.gd`(그림은 `tools/pixel/own/oden.py`): 흰 회벽 곳간을 고친 집. 살마다 두께가 있는 살창 미닫이라 비스듬히는 막히고 마주 서면 안이 보인다. 서까래까지 트인 방에 냄비 위 등 하나가 빛을 이끈다. 술을 따르는 이와 받는 이(`clerk_pour`·`boss_receive`)는 길이와 시작이 같아야 손이 맞는다.
- 음반 가게 `shops/Record.gd`(그림은 `tools/pixel/own/record.py`): 타일 붙인 납작한 건물의 반지하. 길바닥에 구멍을 내고(`wet.gdshader` 의 `pit`) 세 단 내려간다. 낮은 창으로 상자와 사람 머리가 내려다보인다. 손님이 음반을 넘기는 때(`DIPS`)는 두 파일이 같아야 한다.
- 찻집 `shops/Tea.gd`(그림은 `tools/pixel/own/tea.py`): 앞은 찻잎 가게, 가운데는 다다미방, 끝은 뒤뜰인 길쭉한 옛 상가주택. 흙바닥 복도가 뜰까지 곧게 뚫려 있고, 뜰 담 너머의 낮은 볕 하나가 단풍잎 사이로 다다미까지 든다. 방과 뜰의 바탕빛은 `AMBIENT` 와 `OPEN_AIR` 로 따로 준다.
- 가방 가게 `shops/Bag.gd`(그림은 `tools/pixel/own/bag.py`): 초록 타일 앞면에 진열창 둘이 문까지 비스듬히 물러난 집. 가죽 윤은 `hide.gdshader` 가 보는 자리에 따라 옮긴다. 안쪽에 꿰매는 자리가 있다.
- 술 가게 `shops/Sake.gd`(그림은 `tools/pixel/own/sake.py`): 검게 그을린 널집. 큰 창이 술병으로 차 있고, 저녁볕이 병을 지나 바닥에 빛깔을 던진다(`bottle.gdshader`). 닫힌 널문의 낮은 쪽문으로 허리를 숙여 든다.
- 시계방 `shops/Clock.gd`(그림은 `tools/pixel/own/clock.py`): 씻은돌로 꾸민 좁고 높은 집. 남빛 회벽에 스무 갈래 시계가 걸려 있다. 바늘과 추는 `tick.gdshader` 가 움직이고, 문 위 큰 시계는 판을 비워 저녁볕이 바늘 그림자를 바닥에 떨어뜨린다.
- 꽃집 `shops/Flower.gd`(그림은 `tools/pixel/own/flower.py`): 천막 밑에 물통을 늘어놓은 마당과 그 안의 유리 온실. 볕이 꽃잎을 비쳐 나오고(`leaf.gdshader`), 물확의 물빛이 벽에 일렁인다(`ripple.gdshader`).
- 책방 `shops/Book.gd`(그림은 `tools/pixel/own/book.py`): 책이 늘 때마다 방을 이어 붙인 집. 1층, 지붕을 덮은 옆 골목, 천장까지 트인 서고와 회랑, 2층 열람실, 삐걱대는 계단 밑의 지하가 고리처럼 이어진다. 책은 한 권씩 세운다.
- 수제화집 `shops/Shoe.gd`(그림은 `tools/pixel/own/shoe.py`): 구리판을 두드려 붙인 옛 간판 건물. 아래층은 구두를 맡기는 봉당, 서랍 달린 계단 위는 벽 하나가 구두골로 찬 작업실이고, 두 층을 바구니가 오간다. 구두와 구두골은 단면을 이어 빚은 모양 하나를 `MultiMesh` 로 여러 벌 세운다(`mold`·`put`·`pour`).
- 꼬치구이집 `shops/Skewer.gd`(그림은 `tools/pixel/own/skewer.py`): 그을린 삼나무 이층집. 연기는 석쇠에서 후드로만 빨려 들고(`draft.gdshader`), 덕트는 벽 밖의 송풍기를 지나 기와 처마와 상점가 지붕을 뚫는다. 지붕 밖 굴뚝의 연기는 유리 지붕 너머로 보인다(`vent.gdshader`). 새끼줄 발은 가닥마다 셈한다. 안쪽 계단을 거리 쪽으로 되올라가면 다다미방이다. 석쇠는 창에 붙어 있어 굽는 사람이 창 밖 손님에게 바로 건네고, 2층은 의자와 탁자를 촘촘히 놓은 방에 손님이 가득하다.
- 과자 가게 `shops/Dagashi.gd`(그림은 `tools/pixel/own/dagashi.py`): 이층집 사이에 낀 납작한 기와집. 뒷마당으로 지는 해가 창가의 사탕 병을 지나 흙바닥에 색빛을 떨군다(스포트라이트의 빛판 `dg_rays`). 과자는 봉지 하나하나를 상자에 세우고, 마루 끝의 할머니는 뜨개질을 하다 존다.
- 이발소와 기원 `shops/Barber.gd`(그림은 `tools/pixel/own/barber.py`): 흰 잔타일의 콘크리트 이층집. 벽을 따라 4m 거울이 이어지고(`look_back`), 거울에 되튄 볕이 맞은편 벽에 걸린다. 기원은 옆 계단으로만 오르고, 두 사람이 손을 놓을 때마다 돌이 하나씩 는다(`lay`).
- 장난감 가게 `shops/Toy.gd`(그림은 `tools/pixel/own/toy.py`): 물 빠진 겨자색 비늘판 이층집. 둥근 창으로 모형 기차가 지나간다. 위층에는 이 마을을 줄인 모형 둘레로 기차가 돌고 굴로 들어간다.
- 오락실과 당구장 `shops/Arcade.gd`(그림은 `tools/pixel/own/arcade.py`): 푸른 잔타일 이층집. 오락기 화면 넷에서 놀이가 정말로 돌아가고, 위층에서는 네 알 당구를 치는 사람이 공을 따라 당구대를 돈다.
- 약재상 `shops/Pharmacy.gd`(그림은 `tools/pixel/own/pharmacy.py`): 회칠한 곳간. 한쪽 벽이 서랍 374칸이고 높은 창에서 볕 한 줄기가 떨어진다. 사다리 위의 손을 따라 서랍 하나가 열리고 저울이 기운다.
- 금붕어 가게 `shops/Goldfish.gd`(그림은 `tools/pixel/own/goldfish.py`): 덩굴을 올린 나지막한 단층집. 유리 천장의 볕이 물에 닿아 일렁이고 금붕어가 한 마리씩 헤엄친다. 문은 옆으로 민다.
- 종이우산 공방 `shops/Umbrella.gd`(그림은 `tools/pixel/own/umbrella.py`): 어귀의 모퉁이집. 단층 지붕 위 마루에 우산을 펴 말리고 볕이 종이를 비친다. 아래층에서는 살에 종이를 한 칸씩 바르고 손님이 우산을 폈다 접으며, 위층에서는 살 사이를 색실로 엮는다.
- 중고 카메라와 커피 霧屋 `shops/Camera.gd`(그림은 `tools/pixel/own/camera.py`): 계단을 내려가는 반지하 커피 자리와 반 층 위의 카메라 방. 사진기 뒤의 젖빛 유리에 거리가 거꾸로 맺히고(`lens.gdshader`), 암실에서는 사진이 서서히 떠오른다.
- 골동품집 忘潮堂 `shops/Curio.gd`(그림은 `tools/pixel/own/curio.py`): 푸르게 녹슨 동판의 간판건축. 아래층은 선반 벽이 가르는 미로이고, 위층 다락에는 등이 가득 매달리고 환등기가 여덟 초마다 다른 그림을 비춘다.
- 활판 인쇄소 鉛雨舎 `shops/Press.gd`(그림은 `tools/pixel/own/press.py`): 거꾸로 새긴 큰 활자가 간판이다. 인쇄기의 잉크 판·롤러·누름판이 일하는 사람의 동작과 한 바퀴(4초)로 맞물린다. 위층은 창가에서 편지를 쓰고 봉투를 고르는 방이다.
- 사진관 柳瀬写真館 `shops/Studio.gd`(그림은 `tools/pixel/own/studio.py`): 위층 앞이 통째로 비스듬한 유리다. 본편에서는 닫힌 가게라, 여기는 아직 문을 열던 때로 잡았다. 찍는 사람과 가족이 한 바퀴(12초)로 맞물리고 `FLASH`(0.70)에 불이 번쩍인다. 유리 바로 밑에 키 큰 물건을 두면 지붕을 뚫고 나온다.
- 정육점 夕霜精肉店 `shops/Butcher.gd`(그림은 `tools/pixel/own/butcher.py`): 상점가의 동쪽 끝집. 길가 창에서 고로케를 싸 건네는 사람과 손님이 한 바퀴(8초)로 맞물린다. 이층 스키야키집은 상 여덟(`board()`)에 서른두 명이 앉고, 고기 접시는 뒷벽의 승강기(`TRIP` 16초)로 올라온다. 이 집 앞까지 걸을 수 있게 거리의 동쪽 끝을 43.8 로 늘렸다(`Street.gd` 의 `open`).
- **라멘집에서 맞출 것은 완성도이지 생김새가 아니다.** 그 업종의 누구나 아는 정석적인 꾸밈을 먼저 지키고(별난 구조나 장치를 지어내지 않는다), 색·빛·재료·구조·사람의 움직임과 안이 드러나는 까닭을 거기서 새로 뽑는다. 실제 건물에서 말이 되는지(입구, 계단, 위아래층 너비)도 먼저 본다.
- **가게는 한 번에 하나씩, 저마다 다르게 짓는다.** 다시 지은 가게는 `shops/이름.gd`(건물과 방, 그 가게만의 움직임)와 `tools/pixel/own/이름.py`(그림과 그 가게 사람)를 따로 둔다. `LOT` 을 적으면 저절로 선다. 본보기는 라멘집 `shops/Ramen.gd`. 나머지는 아직 `rooms.py` 의 `TRADES` 한 줄로 지은 공통 방이다.
- 빛과 색: 해와 안개는 `Street.gd` 의 `air()`, 하늘은 `sky.gdshader`, 그늘과 먼 공기는 `dusk.gdshaderinc`. 원색을 쓰지 않고 `brush.py` 의 가라앉힌 색 묶음 안에서만 칠한다.
- 사람(`tools/pixel/people.py`): 뼈대에 옷과 머리를 입혀 동작과 방향마다 점으로 찍는다. 사람은 `CAST`, 동작은 `CLIPS` 에 한 줄씩. `.norm.png` 는 등불이 몸의 굴곡을 따라 닿게 하는 면의 방향이다.
- 문 자리는 `Street.gd` 의 `DOORS`, 자기 파일이 있는 가게는 그 파일의 `DOOR`.
- 손으로 고치기: `art/` 의 PNG 를 같은 크기로 고쳐 `hand/` 에 같은 이름으로 두면 그것을 먼저 쓴다. 빛나는 자리는 `이름.glow.png` (흰색일수록 밝음).
- 찍기: `python3 tools/pixel/shoot.py`(가게마다 `FILM`·`WALK` 를 둔다). 직접 켤 때는 `-- --shots 폴더 front mouth deep back`, 영상은 `-- --film 폴더 enter|leave 처음장 끝장`(길은 `Film.gd`). 어귀 동상 곁을 지나는 길은 `statue`, 매끄럽게 찍으려면 `shoot.py film 폴더 statue --fps 30`. `--rough` 는 굵은 도트, `--no-fog` 는 안개 없이, `--rain` 은 비를 내린다.
- 대사: `say.gdshader` 와 `Shop.gd` 의 `voice()`·`utter()`. 글자는 한국어이고, 그림은 `ramen.py` 의 `lines()`.
- 움직이는 점: `steam`(김), `pane`(유리의 김과 물방울), `boil`(끓는 솥), `thread`(비), `Noren.gd`(문에 건 천).
- 문에 건 천 `Noren.gd`: 폭마다 매듭을 매단 진짜 천. 늘어나거나 흐려지지 않고 머리·어깨·손에 걸려 접힌다. 다가서면 손이 폭을 걷고 고개를 숙이는데, 둘 다 걸어간 만큼만 움직인다. 천과 손의 그림은 `tools/pixel/cloth.py`.

## 소리

`Ears.gd`가 거리에 하나 있고, 소리를 가진 가게는 `noises(ears)`와 `ground_of(p)`를 둔다(본보기: `shops/Book.gd`). 사람의 소리는 동작 그림의 때에 맞춰 난다. 소리 파일은 `tools/pixel/sound.py`가 CC0 녹음에서 만들고, 크기는 `Ears.gd`의 `LOUD`만 고친다. 영상의 소리는 그림을 다시 그리지 않고 `bash tools/pixel/hear.sh book 1905 소리없는.mp4 받을.mp4`로 2분 만에 입힌다.

## 사람들의 반응과 말

`Folk.gd`가 가게마다 하나씩 붙는다. 사람마다 돌아보는 그림(`tools/pixel/own/manten.py`의 `meet`)과 하던 일을 멈춰도 되는 때를 적어 맡기면, 들어선 나를 힐끗 보고, 서로 이야기하고, 다가가 E 를 누르면 대답한다. 대사는 `shops/ramen_talk.json`에 쓰고 `python3 tools/pixel/draw.py manten`으로 글자 그림을 굽는다. 본보기는 `shops/Ramen.gd`의 `gather()`.

## 상점가를 둘러싼 마을 뼈대

- `Village.gd` 가 상점가 밖의 땅·길·계단·바다·숲과 집 261채를 놓는다. 길과 높낮이, 집 자리는 본편 마을에서 가져왔고, 집은 아직 단순한 덩어리다.
- 땅 자료는 커서 저장소에 없다. 공유 폴더 `pixel_street/뼈대_자료/` 의 네 파일(`village.bin`, `village_walk.bin`, `village_map.png`, `village_trees.json`)을 `art/` 에 넣으면 된다. 다시 만들 때는 `tools/pixel/town_bake.py` 첫머리의 차례를 따른다. `draw.py` 는 이 네 파일을 지우지 않는다. 자료가 없거나 `--no-village` 로 켜면 상점가만 나온다.
- **집을 하나씩 진짜로 바꾸기**: `homes/집이름.gd` 를 두고 `build(village, spec)` 를 쓰면 그 덩어리 대신 선다. 집 이름은 본편과 같고, 켜 둔 게임에서 T 를 누르면 집 위에 뜬다.
- 상점가가 스스로 까는 바닥은 `town_bake.py` 의 `FLOOR`, 상점가 집이 서는 자리는 `SHOPS` 다. 거리의 골목을 옮기면 두 줄도 맞추고 다시 굽는다.
- 걸어 보기: `shoot.py walk village up`(비탈 위), `west`, `east`, `sea`. 한 길을 갔다가 돌아온다. `--only=Tea` 를 붙이면 가게를 하나만 켜서 가볍다.
- 땅의 마무리는 `tools/pixel/town_trim.py` 가 한다. 재료(풀·아스팔트·시멘트)는 세모가 아니라 지도 `village_map.png` 로 고르고, 길턱은 `land.gdshader` 가 그 경계를 따라 긋는다. 계단의 디딤면은 지도의 투명도로 밝히고 챌면은 `treads()` 가 따로 골라 그늘지게 한다. 담 앞으로 삐져나온 비탈과 꺼진 길바닥도 여기서 고친다.
- 난간·전봇대·전선·흰 선 자리는 `village_gear.json` 에 있고 `Village.gd` 의 `gear()` 가 세운다. 다시 구우면 덮어쓴다.
- 학교 운동장의 선과 놀이기구는 `Yard.gd` 가 놓는다. 물건을 옮기면 `town_trim.py` 의 `YARD_BLOCKS`(걷지 못하는 자리)도 고쳐 다시 굽는다.
- **선으로 새로 그은 구간**은 `tools/pixel/town_ways.py` 에 있다. 본편의 땅을 걷어 내고 길(점, 폭, 높이) → 계단 → 땅 → 돌담 → 난간 차례로 규칙대로 세운다. 길을 옮기려면 `WAYS` 의 점만 고쳐 다시 굽는다. 아직 큰 계단에서 학교까지만 이렇게 했다. 다음 구간은 `ZONES` 에 테두리를, `WAYS` 에 길을 더한다.

### 진짜로 지은 집

- `homes/B2396.gd`(그림은 `tools/pixel/own/white.py`): 육교를 건너 처음 만나는 흰 벽 기와집. 둥근 막돌 석축 위에 하늘빛 바랜 담을 두르고, 지붕 얹은 대문 안의 돌계단으로 마당에 오른다. 방은 `homes/B2396_room.gd` 이고 `Shop.gd` 를 이어받아 가게와 똑같이 걷고 켜고 꺼진다. 현관, 마루, 다다미방, 툇마루가 이어지고 유리문 너머로 상점가 지붕과 바다가 보인다.
- 집의 바탕은 `homes/Home.gd`(벽·창·기와를 세우는 손), 방의 바탕은 `homes/Room.gd` 다. `homes/later/` 에는 짓다 멈춘 서예 교실(B2482, 그림은 `own/sumi.py`)이 있다. 이으려면 두 파일을 `homes/` 로 옮기고 `town_bake.py` 의 `LOTS` 주석을 풀어 다시 굽는다. 집 안으로 드는 길이 아직 막혀 있다.
- 다음 집도 첫 집을 본으로 삼는다. 땅을 스스로 까는 집은 `town_bake.py` 의 `LOTS` 에 터를 적고 다시 굽는다. 방의 `WAY` 에 드나드는 길을 적으면 `shoot.py walk homes --only=Tea` 가 걸어 본다.

## 상점가의 바닥(Floor.gd)

- 돌(75cm×1m), 양 가의 9cm 배수구, 집수구·맨홀·쇠판, 어귀 안쪽의 횡단보도와 멈춤 줄을 원본 거리 사진을 바닥으로 펴서 잰 자리에 깐다. 자리표는 `Floor.gd` 의 `LIDS`·`ZEBRA`, 그림은 `tools/pixel/own/floor.py` 와 `own/sato.py` 의 `pave()`.
- 배수구는 `wet.gdshader` 의 `slit` 이 길바닥을 두 줄로 파내고 덮개를 16mm 낮게 얹은 것이다. `--longer` 로 늘린 거리에서는 바닥 그림에 그린 줄이 이어받는다.
- 바닥에 새 그림을 얹을 때는 `NAMES` 에도 적는다(비치는 세기를 함께 맞춘다). 가는 테두리는 바탕을 비워 두면 멀리서 사라지니 돌 무늬로 채운다.
- 지붕 밖의 노란 점자 줄은 `Plaza.gd` 의 `guide()`: 은행 앞에서 와서 어귀 기둥 안쪽에서 꺾이고 큰길 쪽 보도까지 이어진다.

## 상점가 어귀의 바깥(Plaza.gd)

- `Plaza.gd` 가 어귀 문 서쪽(x -30.7 밖)의 잔돌 판, 동상, 표지, 노란 간판, 카페, 은행을 세운다. 그림은 `tools/pixel/own/plaza.py`. 지붕 밖이라 `village.airy` 로 바깥 공기를 입힌다.
- 카메라가 코앞까지 가는 것은 `Outer.gd`(그림은 `own/outer.py`)가 세운다: 잎을 한 장씩 단 화분, 둥근 전봇대, 흰 담의 살림. 여기와 `own/plaza.py` 는 1 m 에 192점이다. 그림을 고치면 `python3 tools/pixel/draw.py plaza outer`(몇 초).
- 어귀 컷을 빨리 볼 때는 `--resolution 960x540 … --reel 폴더 mouth:0 --gloom --lean --only=Ramen,Umbrella`(1분). `--lean` 이 없으면 바닥에 불빛이 비치지 않는다.
- 서쪽 문은 `Gate.gd` 의 세모 간판(원본 N296)이다. `RoofHyogo.gd` 의 `mouth()` 가 부르고, 동쪽 끝은 반달 문 그대로다.
- 사용자가 준 사진과 같은 자리의 카메라: `--shots 폴더 --only=Umbrella,Ramen "user:-38.325,2.005,-2.985:-30.64,.615,-5.22:37.9:0:0:3"` 를 904x960 으로 찍는다.
- 동상처럼 둥근 것은 그림판을 접지 않고 `tools/pixel/clay.py` 로 빚는다. `own/statue.py` 가 덩어리를 `art/*.clay` 로 남기면 `Clay.gd` 가 세우고 `clay.gdshader` 가 1/96 m 칸마다 색을 하나씩 고른다. 만드는 데 몇 초 걸린다(`draw.py statue`).
- 동상은 여러 각도의 사진으로 잰 자세다. `tools/pixel/statue_eyes.py` 에 사진마다의 카메라와 바깥선이 있고, `own/statue.py` 의 `trim` 이 그 바깥선에 맞춰 깎고 `scribe` 가 사진 위에 그은 옷 주름을 겉면에 새긴다. 얼굴은 `statue_face.py` 의 0.5mm 높낮이 그림에서 나오니 눈·코·입을 고칠 때는 거기만 만진다. 손은 블렌더 재단의 공식 인체 모형(Human Base Meshes v1.4.1, CC0)에서 여자 손을 떼어 뼈를 심은 `statue_hand.npz` 를 `statue_hand.py` 가 굽혀 앉힌다. 떼어 오는 법은 `hand_from_blender.py` 에 있다. `hands` 에 손목 자리, 손등 쪽, 손가락마다의 굽힘, 닿을 자리를 적는다. 목은 `neck`, 턱뼈는 `statue_face.shape` 의 `jaw` 다. 얼굴과 머리는 이제 사진에 맞추지 않고 우리 식으로 빚는다. 머릿결은 `head` 의 `way`(가르마에서 쪽으로 가는 흐름)와 `lock`(다발) 두 식에서만 나온다. 끝이 뾰족한 올은 점토 칸으로 못 빚어 `statue_hair.py` 가 얇은 띠로 따로 세운다. 귀는 손과 같은 공식 모형에서 `ear_from_blender.py` 로 떼어 왔다. 얼굴 뒤쪽과 목의 살은 `even_tone` 으로 밝기 단계 한가운데에 두어 얼룩지지 않게 한다(셰이더의 deep·carve 를 바꾸면 이 식의 수도 바꾼다). 살과 머리카락은 `skin` 배만큼 점을 잘게 찍는다. 사진은 비공개라 저장소에 없다. 바로 뒤와 밑바닥은 사진이 없어 짐작이다.
- 클라우드에서 찍을 때는 `VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json` 처럼 있는 드라이버를 가리킨다. 없는 길을 적으면 말없이 OpenGL 로 바뀌어 땅이 하얗고 색이 틀어진다(로그의 `OpenGL 3` 으로 확인).
- `village.json` 의 `west` 첫머리와 `sea` 끝은 대좌와 화분을 비켜 가게 손으로 고쳤다. `town_bake.py` 로 다시 구우면 이 두 곳을 또 고쳐야 한다.

## 홍보 영상 찍기

- `--longer` 는 거리 끝을 189m 까지 이어 보이게 하고(`Longer.gd`), `--gloom` 은 비 오는 초저녁으로 바꾼다(`Street.gd` 의 `air()`·`soak()`, `dusk.gdshaderinc` 의 `px_gloom`). 비 맞는 행인은 우산을 편다.
- X 비교 영상은 `--fixed-fps 30 … -- --film 폴더 x_enter|x_walk 처음 끝 1 --longer --gloom`. 처음+1 장부터 끝-1 장까지 남고(8.4초=252장, 13초=390장), 나눠 찍어도 이어진다. 클라우드에서는 1280x720 으로 한 장에 4초쯤, 한 벌이 램 4.5GB 라 둘까지 나란히.

## X 에 올릴 30초 영상(Reel.gd)

- 컷마다 초점·등·사람·불티를 따로 꾸며 찍는다. 놀 때는 쓰이지 않는다. 컷은 `Reel.gd` 의 `CUTS`, 우산을 쥔 걸음은 `tools/pixel/own/reel.py`.
- 찍기: `--fixed-fps 30 … -- --reel 폴더 rain:40 skewer:0-90 --gloom`. 어귀에서 안쪽이 보이는 컷은 `--longer`, 가게 안만 보이는 컷은 `--only=Skewer,Taiyaki,Shoe,Tea` 처럼 이웃만 켜면 한 장에 1분 반이면 나온다. `--longer` 는 한 벌만 돌린다(두 벌이면 램이 모자라 꺼진다).
- 마무리: `python3 tools/pixel/reel.py 받을폴더 그림들`(빛 번짐과 색). 고도 4.8 로 찍는다(`tools/setup_godot.sh`).

### 나기와 곱게 빚은 사람(figure.py)
- 가까이 보이는 사람은 `tools/pixel/figure.py`(덩이 목록)와 `figure.cpp`(찍기, g++ 로 저절로 컴파일)가 1 m 에 144점으로 찍는다. 뼈대와 동작은 people.py 것을 그대로 쓴다. 이렇게 찍을 동작은 `figure.FINE` 에 이름을 적는다. 그림 메모리가 두 배라 다 넣지 않는다.
- 몇 동작만 다시: `python3 tools/pixel/draw.py people nagi_gaze …`(한 동작에 20초). 이름을 안 주면 FINE 모두.
- 일상복 입은 나기는 `own/reel.py` 의 CAST. 천을 걷는 1인칭 손도 나기의 맨팔이다(`figure.reach`).
- 같은 굵기의 막대를 k 를 크게 주어 이으면 이음매가 불룩해진다. 팔다리처럼 곧게 잇는 데는 k 를 .002 로.
- 영상 소리: `python3 tools/pixel/score.py 나올.wav`. 음악은 셈해서 만든 우리 곡, 효과음은 저장소의 CC0 녹음.

홍보 컷을 나눠 찍을 때: `--reel` 의 중간 장부터 시작하면 가게 사람들의 때가 몇 장 어긋나 이음새에서 튄다. 가게 안이 보이는 컷은 처음부터 끝까지 한 번에 찍는다. `--longer` 와 다른 실행 둘을 함께 켜면 메모리(15GB)가 모자라 꺼진다. 말풍선과 손님이 돌아보는 일은 `--reel` 에서 꺼진다.

### 바람 부는 비(Squall.gd, rain.gdshader)
- 게임에도 쓰게 따로 떼었다. `survey(땅의 네모, 유리 지붕 네모들)` 로 위에서 한 번 내려다본 높이 지도를 만들고, `pour(설정)` 으로 뿌리고, 장마다 `tick(초, 우산 자리들)` 을 부른다. 영상에서는 `Reel.gd` 의 `pour()`·`fall()` 이 부른다.
- 바람은 `wind`(불어 가는 쪽 x, z, 평균 m/s, 돌풍의 폭) 하나다. 빗줄기, 튀는 물, 처마 물, 우산 기울기(`lean()`)가 모두 이것을 따른다. `gust()` 의 식은 셰이더와 `Squall.gd` 에 똑같이 있으니 함께 고친다.
- 방울은 높이 지도를 비스듬히 거슬러 올라가 지붕에 막히는지 보므로, 지붕 밑은 마르고 바람받이 처마 밑으로만 들이친다. 지붕·담·간판·동상 위에서도 튀고, 처마 물의 자리는 지도의 턱에서 저절로 찾는다. 유리 지붕은 지도에 안 찍히니 `survey` 의 둘째 값에 적는다.
- 비가 내리는 땅은 지금 어귀 둘레(x -62~2, z -18~18)뿐이다. 다른 데서 쓰려면 `survey` 의 네모를 바꾼다.

### 마을 어디서나 쓰는 부품(Kit.gd, Rail.gd)
- `Kit.gd`: 벽 하나를 기준으로 `at(plaza, 벽의 왼쪽 밑, 오른쪽 방향)` 을 부르면 그 뒤의 자리는 모두 u(오른쪽)·y(위)·d(벽 안쪽) 미터다. `punched`(구멍 낸 벽), `casing`(창틀과 살), `glass`(비치는 유리), `prism`(두께 있는 면), `beam`·`box`(각재), `turn`(둥근 것). 본은 `Cafe.gd`(접힌 면)와 `Bank.gd`(창 여러 칸과 안쪽 방).
- 벽 없이 세우는 것은 `on(town)` 뒤에 `post`(전봇대), `fence`(울타리), `curb`(길턱). 마을 전봇대는 모두 `post` 다.
- 화분과 꽃은 `Outer.gd` 의 `pot(그림, 자리, 반지름, 높이)` 과 `bush`·`fountain`.
- `Rail.gd`: 길가 선의 점들을 주면 레일·침목·전철 기둥·전차선이 따라간다. 지금은 시장 맞은편(x -78~-8)만 놓았다.
- 불 켜진 방은 광장 묶음 밖에 따로 세운다(`room()`). 안에 넣으면 바깥 하늘빛을 받아 허옇게 뜬다.
- 어귀는 원본 사진을 먼저 펴 놓고 고친다. 카페는 사진을 정면으로 편 그림에서 자리를 쟀다.

### 큰길에서 보이는 비탈 집들(Slope.gd, own/slope.py)
- 겉만 있다. 자리는 `village.json` 의 집 이름 그대로이고, `homes/집이름.gd` 를 두면 그 집만 그것으로 바뀐다. 앞줄의 모양은 `FRONT` 표(벽돌 받침 이층집 B2397, 옥상 흰 집 B2391, 학교 같은 건물 B2482·B2483·X-011-073 …), 나머지는 이름으로 정해지는 난수라 늘 같은 모양이다.
- 어느 집까지 새 모양인지는 `takes()` 가 거리와 방향으로 정한다. 넓히려면 여기를 고친다.
- 풀과 덤불, 집 사이 나무는 `green()`. 그림은 `python3 tools/pixel/draw.py slope`(`sl_*`).
- 축대는 땅 모양은 그대로 두고 `land.gdshader` 의 `earthy` 가 흰 난간 선 앞쪽만 흙과 풀(`sl_earth`)로 입힌다. 언덕 꼭대기의 누각과 흰 건물은 `crest()`.
- 길가에 서는 것은 `Kit.gd` 를 `on(town)` 으로 연 뒤 `halt`(정지 표지), `busstop`(정류장 표지), `bench(자리, 방향, 길이)`, `board`(글자 없는 흰 판)로 어디든 세운다. 방향은 앞면이 보는 쪽(라디안, 0 이면 +z). 그림은 `draw.py wayside`(`wy_*`).

### 본편의 뼈대를 밑그림으로 쓰기(Bones.gd, tools/pixel/bones.py)
- 집을 새로 지을 때는 사진을 다시 재지 말고 본편에 이미 있는 모양부터 꺼낸다. 본편 집은 구운 모형에 구역 코드가 켤 때 덧붙이는 부분(창, 현관, 계단)이 더해져야 온전하므로, 본편을 창 없이 한 번 세워 통째로 받아 적는다.
- 받아 적기: `python3 tools/world/bake.py`(공유 폴더에 있으면 1분) 뒤에 `bash tools/pixel/bones.sh /tmp/dump`(2분 반, 6GB). 이미 받아 적은 뼈대는 공유 폴더 `pixel_street/뼈대_자료/bones.tar`(260채, 36MB)에 있어 `game/pixel/art/` 에 풀기만 하면 된다.
- 꺼내기: `python3 tools/pixel/bones.py /tmp/dump B2397`. 재질은 버리고, 긴 변이 34cm 보다 짧은 조각(벽돌 한 장, 나사, 화분)도 버린다. 창마다 가운데 자리·방향·너비·높이가 `panes` 로 함께 적힌다.
- 보기: 실행할 때 `--bones=B2397,B2391` 을 붙이면 그 집만 단색 뼈대로 선다. `--no-homes` 는 지은 집 대신 Slope.gd 의 집을 세운다(견줄 때).
- 뼈대에서 가져오는 것은 치수와 자리뿐이다. 벽·기와·창틀·커튼·불빛·얼룩은 도트로 새로 짓는다. 본은 `homes/B2397.gd`(벽돌 이층집), `homes/B2391.gd`(크림색 집), 그림은 `draw.py office`(`of_*`).
- 벽은 되풀이하는 무늬 대신 한 면을 통째로 그리고, 물자국이 창 밑과 처마 끝에서 흐르게 한다. 창 안의 방은 집 묶음 밖에 따로 세우고, 멀리서 보는 유리는 `glass(…, .16)` 처럼 비침을 옅게 한다.
- 뼈대를 그대로 믿지 않는다. 집마다 원본 사진, 본편 뼈대, 지금 도트 가운데 나은 것을 고른다. 면이 엉키거나 방향이 원본과 다른 뼈대는 버리고, 지금 도트가 더 나은 집은 둔다(사용자, 12-31).
- 겉과 창 안만 짓는 집은 `homes/Front.gd` 를 이어받는다(창, 방, 커튼, 갓등, 화분, 실외기, 안테나, 빨래, 집 앞 바닥). 켜 둘 방은 `begin()` 과 `finish()` 사이에서 짓는다. 본은 `homes/B2392.gd`(흰 찻집), `homes/B2388.gd`(문구점), 그림은 `draw.py front`(`fr_*`).
- 본편의 골목 코드(Alley.gd)가 따로 짓는 집은 구운 목록(village.json)에 없어 도트 마을에서 빈터로 남는다. B2385·B2386·B2390 이 아직 비어 있다. 채울 때는 Village.gd 의 `build` 에 한 줄 더한다.

### 집 색과 축대
- 비탈 집의 벽과 지붕 색은 본편을 따른다. `python3 tools/pixel/coats.py` 가 `game/generated/Homes.glb` 에서 집마다 가장 넓은 색을 뽑아 `coats.json` 에 적고, `Slope.gd` 의 `paint()` 가 가장 가까운 그림을 고른다. 손으로 고르지 않는다.
- 찻집 옆 축대는 `homes/B2391.gd` 의 `bank()`. `rock([[x,z,땅,꼭대기],…])` 로 어디든 같은 돌담을 쌓는다. 그 자리의 옛 흙 비탈은 `Village.gd` 의 `CUTS` 에 범위를 적어 뺀다. 돌 그림은 `own/white.py` 의 `masonry()`.
