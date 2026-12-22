"""만들기 전 설계와, 두 번 고쳐도 막힌 부품을 클로드에게 맡긴다. 게임 파일을 고치지 않는다.

  python tools/photo/assist.py plan N347 N350 N357 --note "역 지하도"          가까운 지점을 한 구간으로 묶어 설계(1~5곳)
  python tools/photo/assist.py part N284 --item "135도 문 위 처마" --heading 135 90 \\
      --renders 렌더폴더 --code game/world/districts/west/Some.gd:roof,eave   그 함수만 보내고 코드 받기
  python tools/photo/assist.py part ... --numbers                             코드 없이 좌표·치수와 근거만 받기(먼저 써 볼 것)
  끝에 --dry-run 을 붙이면 보내지 않고 예상 비용만 본다.

사진과 결과는 맥의 ~/.cache/onomichi 에만 둔다. 상한과 장부는 review.py와 함께 쓴다. 사용법은 docs/world/CLAUDE_REVIEW.md."""
import argparse
import base64
import csv
import io
import json
import re
import sys
from datetime import datetime
from pathlib import Path

import review

ROOT = Path(__file__).resolve().parents[2]
PART_MODEL = 'claude-fable-5-2'
PLAN_OUTPUT, PART_OUTPUT = 24000, 64000    # part는 3.4만~4만을 써서 4만에서 한 번 잘렸다
WHOLE = 8000                                # 이보다 긴 파일은 함수를 골라야 보낸다

COMMON = """- 보이는 것과 짐작한 것을 나눠 적습니다. 가려져 안 보이는 것은 "안 보임"이라고 적습니다.
- 사진에서 읽은 크기는 어림입니다. 미터로 단정하지 말고 문 높이, 층 높이, 길 폭에 견준 비율로 적고, 미터를 적을 때는 무엇을 기준으로 삼았는지 함께 적습니다.
- 사진 속 실제 상호, 로고, 사람 이름, 차 번호는 옮겨 적지 않습니다. 간판은 크기, 위치, 모양, 색만 적습니다.
- 짧고 쉬운 한국어로 씁니다."""

PLAN = """당신은 일본 비탈 마을을 Godot로 재현하는 게임의 설계자입니다. 원본 거리 사진을 보고, 만드는 사람이 바로 작업할 수 있는 설계를 적습니다. 사진은 정사각형, 화각 90도이고 방향은 북쪽 0도에서 시계 방향입니다. 지점 좌표는 x가 동쪽, y가 북쪽(m)이며 몇 m 틀릴 수 있습니다.

다음 순서로 적습니다.
1. **한눈에**: 이 구간이 어떤 곳인지와 꼭 살려야 할 인상 두세 가지.
2. **촬영 자리 확인**: 자리와 눈높이를 맞출 때 쓸 물건(모서리, 기둥, 계단)을 지점과 방향, 그림 안의 백분율로.
3. **뼈대**: 길 폭과 경사, 계단, 담과 석축, 건물 윤곽과 지붕. 여러 지점에 함께 보이는 물건은 하나로 묶고 어디서 보이는지 적습니다.
4. **물건 목록**: 표로. 물건, 자리(지점·방향), 크기 비율, 모양과 재질, 중요도(큼·중간·작음).
5. **만드는 순서**: 효과가 큰 것부터 여덟 단계까지. 단계마다 무엇이 맞으면 끝인지 한 줄.
6. **헷갈리기 쉬운 곳**: 잘못 만들기 쉬운 것과 사진만으로 모르는 것.

"""+COMMON

PART = """당신은 일본 비탈 마을을 재현하는 Godot 4 게임의 모델링 프로그래머입니다. 다른 AI가 두 번 고쳐도 맞추지 못한 부품 하나의 GDScript를 짭니다. 그림은 왼쪽이 원본, 오른쪽이 지금 렌더이고 화각은 90도입니다.

- 먼저 왜 안 맞았는지 두세 문장으로 적습니다. 촬영 자리가 틀려서 생긴 차이로 보이면 코드를 짜지 말고 그렇게 말합니다.
- 맡은 부품만 고칩니다. 받은 코드의 함수, 좌표계, 재질 이름, 쓰는 방식을 그대로 따르고, 받은 코드에 없는 함수나 재질이 있다고 가정하지 않습니다. 꼭 필요하면 직접 정의합니다.
- 바꿀 곳마다 파일 이름과 "이 부분을"(원래 코드 그대로) "이렇게"(새 코드)를 적습니다. 원래 코드는 파일에서 한 번만 나올 만큼 넉넉히 옮깁니다.
- 걷는 판정이나 충돌이 함께 바뀌어야 하면 어디를 확인할지 적습니다.
- 마지막에 다시 찍어 볼 방향과 맞았는지 볼 점을 적습니다.

"""+COMMON

NUMBERS = """당신은 일본 비탈 마을을 재현하는 Godot 4 게임의 측량 담당입니다. 맞지 않는 부품 하나의 위치와 치수만 고칩니다. 그림은 왼쪽이 원본, 오른쪽이 지금 렌더이고 화각은 90도입니다.

- 코드를 짜지 않습니다. 표로 적습니다: 바꿀 값(함수와 변수 또는 숫자가 있는 줄), 지금 값, 새 값, 근거(어느 방향, 그림 안의 백분율).
- 받은 코드의 좌표계와 지금 값을 기준으로, 렌더에서 보이는 크기와 원본의 비율로 새 값을 셈합니다. 셈은 한 줄로 보입니다.
- 두 방향의 값이 어긋나면 둘 다 적고 어느 쪽을 믿을지 말합니다. 촬영 자리 문제로 보이면 새 값을 내지 말고 그렇게 말합니다.
- 숫자로 풀리지 않고 모양을 새로 짜야 하면 그렇게 말합니다.

"""+COMMON


def image(raw):
    return {'type': 'image', 'source': {'type': 'base64', 'media_type': 'image/jpeg',
                                        'data': base64.standard_b64encode(raw).decode()}}


def say(text):
    return {'type': 'text', 'text': text}


def pieces(text):
    """GDScript를 머리말(함수 앞의 선언)과 {함수 이름: 코드}로 나눈다. 함수 위에 붙은 주석도 함께 담는다."""
    lines = text.splitlines()
    starts = []
    for i, line in enumerate(lines):
        m = re.match(r'(?:static )?func (\w+)', line)
        if m:
            while i and lines[i-1].startswith(('#', '@')):
                i -= 1
            starts.append((i, m[1]))
    ends = [i for i, _ in starts[1:]]+[len(lines)]
    return ('\n'.join(lines[:starts[0][0]] if starts else lines),
            {name: '\n'.join(lines[i:end]).rstrip() for (i, name), end in zip(starts, ends)})


def code(spec):
    """'파일.gd' 또는 '파일.gd:함수,함수'를 보낼 글로 바꾼다."""
    name, _, wanted = spec.partition(':')
    path = (ROOT/name).resolve()
    if not path.is_relative_to(ROOT/'game') or path.suffix != '.gd' or not path.is_file():
        review.stop(f'{name}: game 폴더에 있는 .gd 파일만 보낼 수 있습니다.')
    text = path.read_text()
    head, functions = pieces(text)
    listing = ', '.join(f'{k}({len(v)}자)' for k, v in functions.items())
    if not wanted:
        if len(text) > WHOLE:
            review.stop(f'{name}: {len(text)}자라서 필요한 함수만 고르세요. 예: {name}:{next(iter(functions), "함수")}\n{listing}')
        return f'파일 {name}\n```gdscript\n{text}\n```'
    wanted = wanted.split(',')
    missing = [w for w in wanted if w not in functions]
    if missing:
        review.stop(f'{name}에 없는 함수: {", ".join(missing)}\n{listing}')
    others = [v.splitlines() for k, v in functions.items() if k not in wanted]
    signatures = '\n'.join(next(x for x in lines if 'func ' in x and not x.startswith('#')) for lines in others)
    return (f'파일 {name} (일부)\n```gdscript\n{head}\n\n'+'\n\n'.join(functions[w] for w in wanted)
            +f'\n```\n같은 파일의 다른 함수(내용은 보내지 않음)\n```gdscript\n{signatures}\n```')


def index():
    """지점 이름 → 색인 한 줄."""
    with open(review.CACHE/'index.csv', encoding='utf-8-sig', newline='') as f:
        return {row['point']: row for row in csv.DictReader(f)}


def plan(a):
    if not 1 <= len(a.points) <= 5:
        review.stop('한 구간은 1~5곳입니다.')
    rows, content, tokens = index(), [], 0
    for point in a.points:
        photos = sorted((review.CACHE/'photos').glob(f'{point}_h*_p+00.jpg'))
        if not photos or point not in rows:
            review.stop(f'{point}: 원본 사진이나 색인이 없습니다.')
        row = rows[point]
        content.append(say(f"지점 {point}: x={row['game_x']}, y={row['game_y']}, 표고 {row['elev_m']}, 촬영 {row['capture']}"))
        for photo in photos:
            heading = int(photo.stem.split('_h')[1][:3])
            content += [say(f'{point} 방향 {heading}도'), image(photo.read_bytes())]
            tokens += 23*23                          # 640x640
    content.append(say('위 구간의 설계를 적어 주세요.'+(f'\n\n참고: {a.note}' if a.note else '')+review.keep(a.points, a.keep)))
    return '-'.join(a.points), 'plan', content, tokens, dict(model=review.MODEL, system=PLAN, max_tokens=PLAN_OUTPUT)


def part(a):
    point = a.points[0]
    if len(a.points) != 1 or not a.item or not a.renders or not a.code or not a.heading:
        review.stop('part에는 지점 하나와 --item, --heading, --renders, --code가 필요합니다.')
    past = [json.loads(p.read_text())['answer'] for p in sorted((review.HOME/point).glob('*.json'))]
    big = [x for x in past if any(i['severity'] == '큼' for i in x['issues'])]
    if len(big) < 2 and not a.early and not a.numbers:
        review.stop(f'"큼"이 나온 검사가 {len(big)}번뿐입니다. 두 번 고쳐도 남을 때 쓰는 비싼 도구입니다. 그래도 필요하면 --early 를 붙이세요.')
    pairs, _ = review.find_pairs(point, a.renders.expanduser())
    content, tokens = [say(f'지점 {point}. 맡은 부품: {a.item}')], 0
    for heading in a.heading:
        if (heading, 0) not in pairs:
            review.stop(f'{point} {heading}도의 원본과 렌더 짝이 없습니다.')
        sheet = review.pair_image(*pairs[heading, 0])
        raw = io.BytesIO()
        sheet.save(raw, 'JPEG', quality=92)
        content += [say(f'방향 {heading}도'), image(raw.getvalue())]
        tokens += review.tokens_of(sheet)
    content += [say(code(spec)) for spec in a.code]
    if past:
        content.append(say('지난 검사:\n'+json.dumps(past[-1]['issues'], ensure_ascii=False)))
    want = '의 위치와 치수만' if a.numbers else '만 고치는 코드를'
    content.append(say(f'"{a.item}"{want} 적어 주세요.'+(f'\n\n지금까지 해 본 것: {a.note}' if a.note else '')+review.keep([point], a.keep)))
    if a.numbers:
        return point, 'numbers', content, tokens, dict(model=review.MODEL, system=NUMBERS, max_tokens=PLAN_OUTPUT)
    # 높음에서는 답의 약 9할이 생각하는 데 쓰여 한 번에 1.3~1.7달러였다.
    return point, 'part', content, tokens, dict(model=PART_MODEL, system=PART, max_tokens=PART_OUTPUT, effort='medium')


def main():
    cli = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    cli.add_argument('job', choices=['plan', 'part'])
    cli.add_argument('points', nargs='+')
    cli.add_argument('--note', default='')
    cli.add_argument('--item', help='맡길 부품 하나')
    cli.add_argument('--heading', type=int, nargs='+', help='그 부품이 보이는 방향')
    cli.add_argument('--renders', type=Path)
    cli.add_argument('--code', nargs='+', help='그 부품을 만드는 파일.gd:함수,함수')
    cli.add_argument('--numbers', action='store_true', help='코드 없이 좌표·치수와 근거만')
    cli.add_argument('--keep', default='', help='원본과 달라도 지킬 통로·입구. 지점별로 기억하고, - 를 주면 지움')
    cli.add_argument('--early', action='store_true', help='검사 두 번 전이라도 맡기기')
    cli.add_argument('--dry-run', action='store_true')
    a = cli.parse_args()
    if not all(re.fullmatch(r'[NF]\d{3}', p) for p in a.points):
        cli.error('지점 이름은 N284처럼 적습니다.')
    review.HOME.mkdir(parents=True, exist_ok=True)
    label, job, content, tokens, options = plan(a) if a.job == 'plan' else part(a)
    # 한글은 한 글자에 약 1토큰, 코드는 그보다 적다. 글자 수를 그대로 써서 넉넉히 잡는다.
    tokens += len(options['system'])+sum(len(c['text']) for c in content if c['type'] == 'text')+1000
    worst = review.worst_cost(options['model'], tokens, options['max_tokens'])
    if a.dry_run:
        print(f"{label} {job}: 입력 약 {tokens} 토큰(${review.cost(options['model'], tokens, 0):.3f}), 최대 ${worst:.2f}")
        review.show_spend()
        return 0
    message, usd = review.send(f'{label} {job}', worst, content, schema=None, **options)
    folder = review.HOME/job
    folder.mkdir(exist_ok=True)
    out = folder/f'{label}_{datetime.now():%Y%m%d_%H%M%S}.md'
    text = review.text_of(message)+f'\n\n비용 약 ${usd:.3f}, 이번 기간 ${review.spent():.2f} / ${review.CAP:.0f}.\n'
    out.write_text(text)
    print(text, f'저장: {out}', sep='\n')
    return 0


if __name__ == '__main__':
    sys.exit(main())
