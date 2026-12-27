# 새 게임 소리

소리는 `game/assets/audio/story/`에 있고 `game/story/sound/Bank.gd`의 표가 크기를 정한다. 파일은 모두 같은 크기로 다듬어 두었으니, 크다 작다는 표의 dB만 고친다. 파일은 `tools/story/sound/make.py`가 CC0 녹음에서 잘라 만든다. 출처는 [CREDITS](../../game/assets/audio/story/CREDITS.md).

```gdscript
HareStoryBank.play(self,"pat")                       # 한 번. 벌이 여럿이면 알아서 고른다
HareStoryBank.play(self,"drip",-6.,Vector3(1,2,3))   # 그 자리에서, 6dB 작게
HareStoryBank.loop(self,"bed_vend",자리)              # 줄곧 나는 것
HareStoryAir.of(self).place("room")                  # 바탕을 바꾼다: none woods room office lobby playroom deep
HareStoryAir.of(self).hush(.05)                      # 바탕을 끊는다. back(4.) 으로 돌아온다
body.sound.play_made("pat",.8,1.)                    # 몸이 내는 소리로
```

- `HareBody`가 있는 장면에는 바탕(`Air.gd`)이 저절로 붙는다. 장면 경로로 자리를 고르고, 둘레를 광선으로 재서 바깥과 안을 나누고 방 크기와 벽 재료로 울림을 정한다. 흙벽은 울리지 않는다.
- 발소리는 충돌체의 `surface`로 고른다: concrete stone damp tile dirt leaves moss wood mat metal plaster vinyl net plastic. 다다미와 이불은 `mat`.
- 엎드려 기는 소리는 `crawl()`(옷 소리)이다. 줄곧 나는 쓸림(`scrape_goal`)은 미끄러질 때와 짐을 끌 때만 난다. 잡음을 셈해서 만든 고리는 물소리처럼 들려서 뺐다.
- **큰 상승음, 쿵 하는 저음, 낮게 깔리는 웅 소리는 쓰지 않는다.** 무서운 자리는 소리를 끊어서 만든다. 첫 기와에 닿으면 숲이 5초 조용해진다.
- 흙을 두 번 토닥이는 소리는 `pat` 하나뿐이다. 첫날 밤, 과장의 화분, 정원의 할아버지, 신사에서 똑같아야 한다.
