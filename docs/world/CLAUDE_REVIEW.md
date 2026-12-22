# 클로드에게 렌더 검사받기

원본 사진과 렌더를 8방향씩 짝지어 클로드에게 보내고, 틀린 곳과 고칠 순서를 받는다. 만든 AI가 스스로 "완료"로 판단하는 것을 줄이려고 만들었다. 검사 도구는 게임 파일을 고치지 않는다.

## 쓰는 법

같은 자리에서 8방향을 찍은 뒤 저장소 루트에서 실행한다. 렌더 이름은 `N284_090_0.png`(서부) 또는 `N284_h090_p+00.png`(동부)이고 정사각형이어야 한다.

```sh
~/hare-cache/py11/bin/python tools/photo/review.py N284 --renders 렌더폴더 --dry-run
~/hare-cache/py11/bin/python tools/photo/review.py N284 --renders 렌더폴더 --note "이번에 바꾼 것"
~/hare-cache/py11/bin/python tools/photo/review.py --spend
```

`--dry-run`은 보내지 않고 짝 그림과 예상 비용만 만든다. 원본과 렌더가 제대로 짝지어졌는지 먼저 본다.

## 결과를 쓰는 법

1. **촬영 자리가 "의심"이면** 모델을 고치지 말고 자리와 방위부터 다시 푼다([방법](PHOTO_METHOD.md) 1절).
2. "다음에 할 일"에서 위의 한두 개만 고치고, 같은 자리에서 8방향을 다시 찍어 검사한다. 지난 항목은 자동으로 함께 보내 고쳐졌는지 확인한다.
3. **통과**는 8방향을 모두 찍었고, 촬영 자리가 맞고, "큼"이 없다는 뜻이다. 걷는 판정, 이웃 구역, 전체 검사는 따로 확인한다.
4. 검사가 틀렸다고 생각하면 그대로 따르지 말고 원본을 확대해 확인한다. 받아들이지 않은 항목은 이유를 진행표 메모에 적는다. 클로드가 읽은 크기는 어림값이라 치수로 쓰지 않는다.
5. 두 번 고쳐도 같은 "큼"이 남으면 결과를 상대 PR에 `(답 필요)`로 남기고 다음 지점으로 넘어간다.

A·B 지점을 완료로 적기 전에 쓴다. 값을 조금 바꿀 때마다 부르지 않는다.

## 비용

- Claude Max 요금제에 들어 있는 월 API 크레딧을 쓴다. 클로드 앱과 Claude Code의 사용 한도는 줄지 않는다. 조건은 [공식 안내](https://platform.claude.com/docs/en/about-claude/api-credits-for-subscribers)를 본다.
- 도구가 쓴 돈을 어림해 `~/.cache/onomichi/claude-review/spend.jsonl`에 적고, 달력으로 한 달에 50달러(`CAP`)를 넘을 수 있으면 보내지 않는다. 정확한 금액은 Console에서 본다. `CAP`은 사용자가 정한다.
- 콘솔의 자동 충전(auto-reload)은 켜지 않는다.

## 준비(한 번만)

사용자가 직접 한다. 키와 로그인 코드는 채팅, 저장소, PR에 적지 않는다.

1. claude.ai의 Settings → Billing에서 API 크레딧을 받는다.
2. 라이브러리: `uv pip install --python ~/hare-cache/py11/bin/python anthropic`
3. 로그인: `ant auth login   # or set ANTHROPIC_API_KEY, ant CLI: https://platform.claude.com/docs/en/cli-sdks-libraries/cli/quickstart`

Claude Code의 로그인이 끊기면 이 로그인으로 바뀌어 대화 비용이 Console에 청구될 수 있다. Claude Code가 로그인 만료를 알리면 먼저 `/login`을 한다.

## 개인 정보

- 보내는 것은 지점 이름, 촬영 시기, 거리 사진과 렌더, `--note`에 적은 글이다. 이메일이나 비밀값을 `--note`에 적지 않는다.
- 쓰는 모델(Claude Opus 5.6)은 보낸 내용을 30일 보관하는 조건으로 쓸 수 있다.
- 결과 글은 PR에 붙여도 된다. 짝 그림에는 거리 사진이 있으므로 올리지 않는다.
