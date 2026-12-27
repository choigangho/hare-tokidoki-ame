# 새 게임 이어 하기와 공통 도구

`game/story/flow/`가 새 게임을 처음부터 끝까지 잇는다. 장면 순서는 `Story.gd`의 `LIST` 하나다.

```sh
"$bin" --path game res://story/flow/Story.tscn                       # 첫 화면부터
"$bin" --path game res://story/flow/Story.tscn -- --from daily       # 그 장면부터(저장은 건드리지 않음)
"$bin" --headless --path game res://story/flow/Story.tscn -- --tour  # 장면마다 켜지는지, 약속을 지키는지만
"$bin" --headless --path game --fixed-fps 60 res://story/flow/Story.tscn -- --rush  # 건너뛰기만 눌러 끝까지. --from 이름 으로 나눠 돌린다
"$bin" --headless --path game --fixed-fps 60 res://story/flow/Story.tscn -- --walk  # 정해 둔 키로 진짜 걸어서 끝까지(tests/walk/이름.txt)
```

## 장면이 지킬 약속

- 끝나면 `signal finished`(말을 하나 붙여도 됨)를 한 번 낸다. 스스로 다음 장면을 부르거나 끄지 않는다. 혼자 띄워도(F6) 돌아가야 한다.
- 있으면 읽는 것: `goal`(할 일 한 줄), `beacon`(갈 데 `Vector3`, 없으면 `Vector3.INF`), `skip()`(막힌 대목을 건너 다음 자리로), `part`(시작 전에 넣어 줌), `checkpoint`(글자. 바뀌면 저장하고 다음에 넣어 줌).
- `goal`이 90초(루트의 `var patience`로 바꿈) 그대로이고 `skip()`이 있으면 "막혔으면 Enter"가 뜬다. 처음부터 누를 수도 있고 Esc 메뉴에도 있다.
- `why`: 할 일 아래 작게 뜨는 까닭 한 줄("여섯 시면 첫차가 지나간다"). 할 일을 바꿀 때 함께 바꾼다.
- `coming`: 지금부터 미리 지어 둘 장면 이름. 비우면 다음 차례 장면을 짓는다.
- 파일이 아직 없는 장면은 `LIST`의 마지막 칸 글자 한 장으로 지나간다.

## 기다림 없이 넘기기

장면이 뜨고 1.5초 뒤부터 다음 장면을 뒤에서 불러 온다.

- `func build_ahead() -> void`: 있으면 나무에 붙이기 전에 다른 스레드에서 불린다. 무거운 짓기를 여기로 옮기고, `_ready`에서는 지어 둔 것이 있으면 다시 짓지 않는다(혼자 켜면 불리지 않으니 `_ready`가 대신 부른다. 예: `Daily.gd`). 안에서는 `global_`로 시작하는 자리, `get_tree()`, `look_at`, 물리에 묻는 것을 쓰지 않는다.
- 어두워지지 않고 이어 가기: 끝나기 직전에 `var carry := {"at":몸 자리,"look":시선,"pose":자세,"light":손전등}`을 채우고 `finished`를 내면, 같은 이름의 `carry`를 받은 다음 장면으로 한순간에 바뀐다. 양쪽이 똑같이 보이는 자리(둥근 관 한가운데)에서만 쓴다.
- 되돌아가기: `carry`를 채우고 `finished.emit("back")`. 앞 장면은 지우지 않고 두었다가 `func back(carry: Dictionary)`를 부르며 그대로 다시 쓴다.
- 갈리는 엔딩: `finished.emit("carry")`(산에서 시체를 끌고 감), `"flee"`(혼자 차로 떠남), `"boss"`(사장의 옛집). `Story.gd`의 `ENDS` 표가 `story/ends/` 의 장면으로 잇는다. 갈림을 알리는 글이나 고르는 창은 두지 않는다. `flee` 에서 차를 돌리면 `"back"` 을 내고 잃어버린 밤으로 돌아간다.
- 엔딩만 보기: `-- --end carry|flee|boss` 에 `--rush` 나 `--walk`. 걷는 것은 `tests/EndWalk.gd`(달아나는 끝만 `DailyWalk.gd`). 본 엔딩은 `story.json` 의 `ends` 에 남고 첫 화면에 수가 나온다.
- 엔딩에 쓴 땅속(`Boss.gd`의 `DEEP`)은 높이 -30 이다. `HareBody` 는 -40 아래로 떨어지면 건져 올리니 더 내리지 않는다.

## 화면 글자와 목소리

```gdscript
var tell := HareStoryTell.of(self)          # 이어 할 때는 떠 있는 것을, 혼자 띄우면 새로 만든다
tell.say("다녀왔어?",2.,"아내")               # 자막. 이름을 비우면 소리 없는 혼잣말
await tell.quiet()                          # 자막이 다 끝날 때까지
var pick: int = await tell.ask("들어가 볼까?",["들어가 본다","아니요"])   # 고르는 동안 게임이 멈춘다
await tell.card("이튿날")                    # 검은 화면 글자. dark() / light() 로 나눠 쓸 수도 있다
```

이름을 적은 대사에는 말 대신 "흥 응 흥" 하는 웅얼거림이 난다(2026-12-27 사용자 결정). 사람마다의 높이는 `Murmur.gd`의 `CAST`에 적는다. `HareStoryFilm`은 `lines`의 `who`로 저절로 난다. 소리는 `tools/story/flow/hum.py`가 계산으로 만든다(녹음 없음).

## 레트로 화면

`HareStoryRetro`가 모든 장면에 걸린다(2026-12-27 사용자 결정: 낮은 화질의 레트로). `HareStoryTell.of`와 `HareStoryFilm`이 저절로 부르므로 따로 할 일은 없다. 세로 300줄 안팎으로 그려 네모 점으로 키우고 색을 줄인다. 글자는 또렷하게 둔다. SSAO, SSR, 볼륨 안개, 초점 흐림, 부드러운 그림자는 꺼지니 여기에 기대지 않는다. 작은 무늬와 얇은 것은 어차피 안 보이니 덩어리와 빛으로 만든다. 너무 어두우면 뭉개지므로 가장 어두운 데도 조금 밝게 둔다.

## 일상 부분

`game/story/daily/`. 월요일 회사 → 저녁 주차장 → 그날 밤 검색 → 금요일 과장 집 → 휴가 받는 날. `Daily.gd`의 `PARTS` 다섯 토막이 차례로 돌고 토막마다 저장된다. `-- --part home`처럼 토막을 골라 켤 수 있다.

- `Daily.gd`: 차례와 대사. `step()`은 한 가지 일을 시키고 기다리고, `note()`는 언제든 살펴볼 수 있는 것, `paper()`는 펴 볼 문서, `talk()`는 대화다. `when("금요일")`은 화면 위에 날만 작게 띄운다.
- `Errand.gd`: 과장 집. 둘러보기, 욕조, 숨어서 보기, 도마 소리에 맞춰 빠져나가기, 달아나기, 신고 전화.
- `Sets.gd`: 사무실, 복도, 승강기, 화장실, 자료실, 지하 주차장, 우리 집, 과장 집. 상자로만 짓는다. 쓰지 않는 차는 땅 밑(y -40)에 둔다.
- `Search.gd`: 검색 화면. 카사네 마을을 찾으면 광고, 뉴스, 지도, 묻고 답하기, 블로그가 섞여 나온다. 결과와 글은 맨 위 표에 있다.
- 할 일을 감춘 채 읽게 하는 화면에서도 Enter 로 건너뛰려면 장면이 `reading` 을 켠다.
- `tests/DailyWalk.gd`: 길을 스스로 찾아 끝까지 걷는다(`--walk`). `--snap 폴더 --every 2` 로 2초마다 화면을 남긴다. 길목은 `SPOTS` 표이니 벽을 옮기면 함께 고친다.

## 문서, 주머니, 만질 것 고르기

- `await tell.found("circular","카사네 마을 회람판","…")` 는 종이를 펴 보이고 주머니에 넣는다. 덮을 때까지 게임이 멈춘다. 네 번째 값은 `paper`(인쇄물), `note`(손글씨), `thing`(물건). 가져가지 않는 것은 `tell.read_sheet(이름,글)`. Tab 으로 주머니를 다시 본다.
- `HareStoryBag.has("notebook")` 은 주웠는지, `HareStoryBag.mark("freed_cat")`·`did("freed_cat")` 은 해 본 일. 장면마다 들어설 때의 주머니가 저장되어, 장면을 골라 들어가도 그때 가진 것으로 시작한다.
- 만질 것이 둘 이상이면 `HareStoryReach.pick(body,[{"at":자리,"far":1.6}, …])` 로 하나만 고른다. 벽 너머 것은 빠지고, 겨눈 것이 앞선다. 줄에 다른 값을 함께 넣어 두면 그대로 돌려준다. 하나만 볼 때는 `HareStoryReach.seen(body,자리)`.
- 불러오는 동안에는 글 없이 어두운 화면만 둔다.

## 맥에서 두 번 눌러 켜기

`tools/story/play.command` 가 고도를 찾아 바로 켠다. 놀이용 폴더는 작업 폴더와 따로 두고 그 안에 빈 파일 `.play-here` 를 만들어 두면, 켤 때마다 최신 main 을 받는다. 숲(`game/generated/forest`)은 Git 에 없으니 작업 폴더의 것을 이어 둔다.
- 화면 전체 훑기: xvfb 로 켜고 `-- --walk --reel 폴더 --every 4 [--only day,again]`. 몇 초마다 한 장씩 남고 `words.txt` 에 나온 글이 남는다(`tests/Reel.gd`). `--from` 으로 중간부터 켜면 앞 장면이 남긴 것(묻은 자리, 카메라)이 없으니, 마지막에는 처음부터 돌려 본다.
