# 새 게임 이어 하기와 공통 도구

`game/story/flow/`가 새 게임을 처음부터 끝까지 잇는다. 장면 순서는 `Story.gd`의 `LIST` 하나다.

```sh
"$bin" --path game res://story/flow/Story.tscn                       # 첫 화면부터
"$bin" --path game res://story/flow/Story.tscn -- --from daily       # 그 장면부터(저장은 건드리지 않음)
"$bin" --headless --path game res://story/flow/Story.tscn -- --tour  # 장면마다 켜지는지, 약속을 지키는지만
```

## 장면이 지킬 약속

- 끝나면 `signal finished`(말을 하나 붙여도 됨)를 한 번 낸다. 스스로 다음 장면을 부르거나 끄지 않는다. 혼자 띄워도(F6) 돌아가야 한다.
- 있으면 읽는 것: `goal`(할 일 한 줄), `beacon`(갈 데 `Vector3`, 없으면 `Vector3.INF`), `skip()`(막힌 대목을 건너 다음 자리로), `part`(시작 전에 넣어 줌), `checkpoint`(글자. 바뀌면 저장하고 다음에 넣어 줌).
- `goal`이 90초 그대로이고 `skip()`이 있으면 "막혔으면 Enter"가 뜬다. 처음부터 누를 수도 있고 Esc 메뉴에도 있다.
- 파일이 아직 없는 장면은 `LIST`의 마지막 칸 글자 한 장으로 지나간다.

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
