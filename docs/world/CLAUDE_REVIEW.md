# 클로드에게 설계·검사·막힌 부품 맡기기

원본 사진과 렌더를 8방향씩 짝지어 클로드에게 보내고, 틀린 곳과 고칠 순서를 받는다. 만든 AI가 스스로 "완료"로 판단하는 것을 줄이려고 만들었다. 도구는 게임 파일을 고치지 않는다.

한 지점의 순서는 이렇다.

1. **설계**(`assist.py plan`): 만들기 전에 가까운 지점 1~5곳을 한 구간으로 묶어 맡긴다.
2. 만들고 같은 자리에서 8방향을 찍는다.
3. **검사**(`review.py`): 큰 차이부터 고치고 다시 검사한다.
4. **막힌 부품**(`assist.py part`): 두 번 고쳐도 같은 "큼"이 남으면 그 부품의 코드만 받는다. 넣는 일과 보행 검사는 만드는 쪽이 한다.

## 검사

같은 자리에서 8방향을 찍은 뒤 저장소 루트에서 실행한다. 렌더 이름은 `N284_090_0.png`(서부) 또는 `N284_h090_p+00.png`(동부)이고 정사각형이어야 한다.

```sh
~/hare-cache/py11/bin/python tools/photo/review.py N284 --renders 렌더폴더 --dry-run
~/hare-cache/py11/bin/python tools/photo/review.py N284 --renders 렌더폴더 --note "이번에 바꾼 것"
~/hare-cache/py11/bin/python tools/photo/review.py --spend
```

Codex(아스트라)는 `~/hare-cache/...` 앞에 `~/.local/bin/astra-claude`를 붙인다. 맥 키체인의 키를 그 명령 하나에만 넘기는 도구다. 키를 출력하거나 파일에 적지 않는다.

`--dry-run`은 보내지 않고 짝 그림과 예상 비용만 만든다. 원본과 렌더가 제대로 짝지어졌는지 먼저 본다.

## 설계와 막힌 부품

```sh
~/hare-cache/py11/bin/python tools/photo/assist.py plan N347 N350 N357 --note "이야기에서 어떤 곳인지"
~/hare-cache/py11/bin/python tools/photo/assist.py part N284 --item "135도 문 위 처마" --heading 135 90 --renders 렌더폴더 --code game/world/파일.gd --note "지금까지 해 본 것"
```

- 설계에 적힌 치수와 좌표는 어림이다. [방법](PHOTO_METHOD.md)대로 직접 재서 정한다. 사진에 없는 것(뒷면, 실내)은 설계도 모른다.
- `part`는 비싼 모델을 쓴다. "큼"이 나온 검사가 두 번 쌓여야 실행되고, 그 전에 꼭 필요하면 `--early`를 붙인다. `--code`에는 그 부품이 든 파일만 넣는다.
- 받은 코드는 그대로 믿지 말고 문법 검사, 렌더, 보행 검사를 한다.
- 결과는 `~/.cache/onomichi/claude-review/plan`과 `part`에 남는다. 같은 구간을 다시 부르기 전에 먼저 찾아본다.

## 검사 결과를 쓰는 법

1. **촬영 자리가 "의심"이면** 모델을 고치지 말고 자리와 방위부터 다시 푼다([방법](PHOTO_METHOD.md) 1절).
2. "다음에 할 일"에서 위의 한두 개만 고치고, 같은 자리에서 8방향을 다시 찍어 검사한다. 지난 항목은 자동으로 함께 보내 고쳐졌는지 확인한다.
3. **통과**는 8방향을 모두 찍었고, 촬영 자리가 맞고, "큼"이 없다는 뜻이다. 걷는 판정, 이웃 구역, 전체 검사는 따로 확인한다.
4. 검사가 틀렸다고 생각하면 그대로 따르지 말고 원본을 확대해 확인한다. 받아들이지 않은 항목은 이유를 진행표 메모에 적는다. 클로드가 읽은 크기는 어림값이라 치수로 쓰지 않는다.
5. 두 번 고쳐도 같은 "큼"이 남으면 `assist.py part`에 맡긴다. 그래도 남으면 결과를 상대 PR에 `(답 필요)`로 남기고 다음 지점으로 넘어간다.

A·B 지점을 완료로 적기 전에 쓴다. 값을 조금 바꿀 때마다 부르지 않는다.

## 비용

- Claude Max 요금제에 들어 있는 월 API 크레딧을 쓴다. 클로드 앱과 Claude Code의 사용 한도는 줄지 않는다. 조건은 [공식 안내](https://platform.claude.com/docs/en/about-claude/api-credits-for-subscribers)를 본다.
- 세 도구가 쓴 돈을 `~/.cache/onomichi/claude-review/spend.jsonl` 한 곳에 적는다. 크레딧 기간(2026-12-22 ~ 2027-01-09 13시)에 모두 합쳐 95달러를 넘을 수 있으면 보내지 않고, 기간이 끝나도 보내지 않는다. 사용자가 2026-12-22에 정했다. 정확한 금액은 Console에서 본다.
- 새 크레딧을 받으면 사용자에게 만료일과 상한을 물어 `review.py`의 `BEGIN`, `END`, `CAP`을 함께 고친다. 크레딧은 다음 기간으로 넘어가지 않는다.
- 실제로 잰 값(2026-12-22): N284 검사 한 번 0.15달러, N347·N350·N357 설계 한 번 0.36달러. 막힌 부품(`part`)은 한 번에 1.3~1.7달러(2026-12-23, 다섯 번).
- 콘솔의 자동 충전(auto-reload)은 켜지 않는다.

## 준비(한 번만)

사용자가 직접 한다. 키와 로그인 코드는 채팅, 저장소, PR에 적지 않는다.

1. claude.ai의 Settings → Billing에서 API 크레딧을 받는다.
2. 라이브러리: `uv pip install --python ~/hare-cache/py11/bin/python anthropic`
3. 로그인: `ant auth login   # or set ANTHROPIC_API_KEY, ant CLI: https://platform.claude.com/docs/en/cli-sdks-libraries/cli/quickstart`

Claude Code의 로그인이 끊기면 이 로그인으로 바뀌어 대화 비용이 Console에 청구될 수 있다. Claude Code가 로그인 만료를 알리면 먼저 `/login`을 한다.

## 개인 정보

- 보내는 것은 지점 이름과 게임 좌표, 촬영 시기, 거리 사진과 렌더, `--code`로 고른 게임 코드, 지난 검사, `--note`에 적은 글이다. 이메일이나 비밀값을 `--note`에 적지 않는다.
- 쓰는 모델(Claude Opus 5.6, 막힌 부품은 Claude Fable 5.2)은 보낸 내용을 30일 보관하는 조건으로 쓸 수 있다.
- 결과 글은 PR에 붙여도 된다. 짝 그림에는 거리 사진이 있으므로 올리지 않는다.
