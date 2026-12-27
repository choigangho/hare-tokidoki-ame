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
- **큰 상승음, 영화 예고편 같은 저음 쿵, 줄곧 깔리는 음산한 웅 소리는 쓰지 않는다.** 평소에는 평범하게 두고, 터질 때 그 일이 내는 소리만 확실히 낸다. 첫 기와에 닿으면 숲이 5초 조용해진다.
- 흙을 두 번 토닥이는 소리는 `pat` 하나뿐이다. 첫날 밤, 정원의 할아버지, 신사에서 똑같아야 한다.

동영상 장면(`story/scenes/*/sound`)은 `tools/story/sound/film.py`가 같은 이름과 길이로 간다. strike, drive, home, family, bulb, shrine, buried, boss, tomb 는 `*_sound.py`가 다듬는 것까지 한다. 나머지는 `*_sound.py`를 다시 돌렸으면 이것도 다시 돌린다.

## 어디에 무엇을 쓰나

`이름`을 `HareStoryBank.play(self,"이름")`에 그대로 넣는다. `bed_`와 `basin`, `sparkler`, `alarm`은 되풀이하는 것이라 `loop`로 튼다. 평소에는 바탕만 두고, 터질 때만 크게 낸다. 터지는 소리는 바로 앞에 `hush(.05)`로 1초쯤 끊어 두면 가장 세다.

| 자리 | 이름 | 쓰는 법 |
|---|---|---|
| 실마리, 밑에서 쿵 쿵 두 번 | `knock_trunk` `knock_soil` `knock_bed` `knock_lid` | 두드린 주먹과 사이가 똑같다. 게임 전체에서 네 번만. `knock_lid`는 내가 관 뚜껑을 칠 때 |
| 트렁크에서 무엇이 한 번 기움 | `trunk` | 실마리가 아닌 덜컥 |
| 시체가 비탈을 구름 | `roll_body` | 4.7초. 여덟 번 구르고 멎는다 |
| 죽은 몸이 길게 내쉬는 숨 | `breath_dead` | 2.2초. 다른 소리를 모두 끊고 |
| 등 뒤로 시체가 미끄러져 들어와 앉음 | `slump` | 자리를 등 뒤로 |
| 흙을 두 번 토닥이기 | `pat` | 한 벌뿐. 첫날 밤, 정원, 신사가 같아야 한다 |
| 세면대 물 / 안 내려가는 붉은 물 | `basin` / `basin_drain` | |
| 미나세 휴대폰의 알람 | `alarm` | `loop`, 차 시트 밑 자리에 |
| 과장의 칼질 | `knife` | 0.55~0.7초마다 하나. 내가 움직이면 멈췄다가 2초쯤 뒤에 잇는다 |
| 욕조 얼음이 무너짐 | `ice` | |
| 수영장 | `bed_pool` + `plunge` | 뛰어들 때 `plunge` |
| 노래방 | `bed_karaoke` + `tambourine` | 밤에 다시 지날 때는 문 너머로 6dB 작게 하거나 끊는다 |
| 밤바다와 막대 불꽃 | `bed_sea` + `sparkler` | 불꽃이 하나씩 꺼질 때 하나씩 멈춘다 |
| 잔치 음악 | `bed_feast` + `bed_lobby` | 땅속에서 멀리 들릴 때도 `bed_feast` |
| 아들 웃음(진짜) | `laugh` | |
| 녹음된 웃음과 "아빠" | `laugh_tape` `papa_tape` | 숨과 단추 소리까지 한 벌이다. `pitch`를 바꾸지 말고 `play`로 세 번 |
| 배수관에 귀를 댐 | `bed_pipe` + `pipe_laugh` `pipe_papa` | |
| 이불 속 옆 사람의 숨 | `breath_near` | 2.6초가 한 번의 들숨과 날숨. 첫 번은 -8dB, 다음은 0dB |
| 창으로 흙이 쏟아짐 | `soil_pour` | 4.4초. 2시 14분 컷은 이것 뒤에 `hush(.02)`로 아무 소리도 없게 |
| 볼풀 밑에서 솟음 | `ball_burst` | |
| 뒤에서 뛰어옴 | `run_behind` | 3.3초 동안 다가와 바로 뒤에서 뚝 멎는다. 자리를 주지 말고 튼다 |
