# 바닷가 리조트

새 이야기의 리조트다. 마을과 떨어진 폴더이고 새 [1인칭 몸](../../../docs/work/BODY.md)으로 걷는다. 놀이방, 로비, 놀이방 앞 복도, 계단실은 안까지 만들었고 나머지는 배치만 보는 상자 모양이다.

```sh
"$bin" --path game res://story/resort/Resort.tscn     # 도로에서 시작해 리조트 전체
"$bin" --path game res://story/resort/Playroom.tscn   # 놀이방만
"$bin" --path game res://story/resort/Resort.tscn -- --plan 폴더     # 층별 그림, 단면, 바다 쪽 모습
"$bin" --path game res://story/resort/Playroom.tscn -- --look 폴더   # 놀이방 정해진 자리 사진
"$bin" --path game res://story/resort/Resort.tscn -- --look 폴더     # 로비·복도·계단 사진(뒤에 이름을 적으면 그것만)
"$bin" --headless --path game --fixed-fps 60 res://story/resort/Playroom.tscn -- --check --seed 1 --minutes 5
"$bin" --path game res://story/resort/tale/Tale.tscn -- --part lost --from 놀이방     # 이야기를 그 대목부터
"$bin" --headless --path game --fixed-fps 60 res://story/resort/tale/Tale.tscn -- --part day --tour 폴더   # 키만으로 끝까지 해 보기
```

- `tale/`: 리조트에서 벌어지는 이야기. `Tale.gd`가 틀(말, 카메라, 갈 데, 건너뛰기)이고 대목은 `Day.gd`(도착·체크인·호캉스·숨바꼭질·외출)와 `Lost.gd`(돌아옴·실랑이·사장·CCTV·놀이방·통로·아내·경찰·방·경찰 놀이·지하)에 차례대로 적는다. 끝나면 `finished`에 `leave`, `tube`, `basement`를 붙여 알린다. 화면 글자와 순서는 [공통 틀](../../../docs/work/STORY.md)이 맡는다.
- `tale/Mate.gd`: 인물 하나를 세우고 걷고 보게 하는 짧은 함수. `tale/Pilot.gd`: `--tour`가 쓰는 길 표. 길이나 할 일 글을 바꾸면 여기도 고친다. `--pick 2`는 둘째 선택지, `--fast`는 장면 건너뛰기, `--leap`은 할 일 건너뛰기다.
- `Resort.hour(1)`은 낮, `.4`는 해 질 녘, `0`은 밤이고 `Playroom.shine(false)`는 놀이방 불을 끈다.
- `Kit.gd`: 상자, 벽, 글씨, 전등과 충돌을 한꺼번에 쌓는 틀.
- `stuff.gdshader`: 석판, 카펫, 무늬목, 테라조, 벽지, 가구 천, 천장판. 색은 `Kit.gd`의 `STUFF`에 있다.
- `Furniture.gd`: 소파, 탁자, 화분, 등, 표지판 같은 가구 틀. `Lobby.gd`(로비·현관)와 `Hall.gd`(복도·계단실)가 이것으로 채운다. 새 방을 꾸밀 때도 물려받고, `Resort.gd`의 `DRESSED`에 방 이름을 적어 기본 등을 끈다.
- `Resort.gd`: 방과 문의 표(`ROOMS`, `DOORS`). +Z 가 바다, -Z 가 산이다. 로비 높이가 0, 놀이방과 식당 -5.6m, 직원 층 -9.8m, 객실 7.8m.
- `Playroom.gd`: 미로는 맨 위의 표(`LEVELS`, `LINKS`, `HOLES`)만 고치면 바닥·그물·막이·구멍이 따라온다. `LINKS`의 숫자는 둥근 구멍의 지름(cm)이다. 숨은 통로는 `DEEP_WAY`, 볼풀 속 45도 통로는 `EGG_`로 시작하는 값이다. 두 통로의 끝은 이야기가 정해질 때까지 비워 둔다.
- `BallPit.gd`: 공 9,391개 가운데 몸 둘레의 공만 움직인다. 쌓인 자리 `balls.bin`은 `tools/story/ball_pile.cpp`로 만든다. 볼풀 크기를 바꾸면 다시 만든다.
- `PhoneLight.gd`: 휴대폰 불빛(L).
