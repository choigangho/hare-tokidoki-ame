"""원본 거리 사진과 렌더를 8방향씩 짝지어 클로드에게 검사받는다. 파일을 고치지 않는다.

  python tools/photo/review.py N284 --renders 렌더폴더 --note "석축을 앞으로 당김"
  python tools/photo/review.py N284 --renders 렌더폴더 --keep "지하도 입구 앞 폭 2m는 비워 둠"
  python tools/photo/review.py N284 --renders 렌더폴더 --dry-run    보내지 않고 짝 그림과 예상 비용만
  python tools/photo/review.py --spend                              이번 크레딧 기간에 쓴 금액

렌더 이름은 N284_090_0.png 또는 N284_h090_p+00.png. 끝낸 값: 0 통과, 1 고칠 것 있음, 2 검사 못 함.
사진과 결과는 맥의 ~/.cache/onomichi 에만 둔다. 사용법은 docs/world/CLAUDE_REVIEW.md."""
import argparse
import base64
import csv
import fcntl
import hashlib
import io
import json
import math
import re
import sys
import time
from datetime import datetime
from pathlib import Path

from PIL import Image, ImageDraw

CACHE = Path.home()/'.cache/onomichi'
HOME = CACHE/'claude-review'
MODEL = 'claude-opus-5-6'
MAX_OUTPUT = 24000
CAP = 95.0                        # 아래 기간에 모두 합쳐 쓸 달러(사용자가 정함). 크레딧 100달러에서 어림 오차 몫을 뺐다.
BEGIN = '2026-12-22'              # 크레딧 기간. 새 크레딧을 받으면 사용자에게 물어 세 값을 함께 고친다.
END = '2027-01-09T13:00:00'       # 만료(맥 시각). 이때부터는 보내지 않는다.
PRICE = {MODEL: (4., 20.), 'claude-fable-5-2': (8., 40.)}   # 100만 토큰당 입력, 출력(2026-12)
OTHER = (5., 25.)                 # 거절됐을 때 대신 답하는 모델의 값으로 넉넉히 잡는다.
LEVEL = range(0, 360, 45)
SIZE = 640

SYSTEM = """당신은 일본 비탈 마을을 재현하는 게임의 감수자입니다. 같은 자리, 같은 방향의 원본 사진(왼쪽)과 게임 렌더(오른쪽)를 비교해, 만드는 사람이 바로 고칠 수 있게 차이를 짚습니다.

그림 읽기
- 한 장에 한 방향이며 왼쪽이 원본, 오른쪽이 렌더입니다. 화각은 양쪽 모두 90도이고, 가장자리 눈금은 10%마다 있습니다.
- 위치는 "가로 30%, 세로 60%"처럼 각 그림 안의 백분율로 적습니다. 크기는 원본과 렌더의 폭·높이를 백분율로 읽어 함께 적습니다. 눈으로 읽은 값이므로 어림입니다.

판단 순서
1. 카메라: 여러 방향의 물건이 한쪽으로 함께 밀리거나, 가까이 있어야 할 것이 여러 방향에서 멀면 모델보다 촬영 자리·방위·눈높이를 먼저 의심합니다. 한 방향만 맞고 반대쪽이 틀린 경우도 자리 문제일 수 있습니다. 의심이면 어느 쪽으로 옮겨 볼지 이유에 적고, 자리를 옮기면 풀릴 수 있는 차이는 확신을 낮음으로 적습니다.
2. 배치: 길, 담, 석축, 계단, 집, 전봇대가 같은 방향과 거리에 있는지 봅니다. 원본에 있는데 없는 것, 원본에 없는데 있는 것을 찾습니다.
3. 윤곽과 크기: 지붕선, 담 높이, 길 폭, 창과 문의 크기와 칸 수.
4. 재질과 색: 담과 벽의 색, 돌 쌓은 모양, 녹과 얼룩.

등급
- 큼: 걸어가는 사람이 바로 알아볼 차이. 구조나 배치가 다름, 주요 물건이 없거나 엉뚱한 자리에 있음, 주요 물건의 크기가 약 25% 넘게 다름, 넓은 면의 색이나 재질이 다른 종류로 보임.
- 중간: 나란히 놓으면 보이는 차이. 걸어서 갈 수 없는 먼 배경(선로 너머, 먼 건물과 숲)은 하늘선이 크게 다르지 않으면 여기까지입니다.
- 작음: 확대해야 보이는 차이.

차이로 세지 않는 것
- 하늘, 구름, 날씨, 햇빛과 그림자, 노출, 사람과 차, 화면 귀퉁이의 저작권 표시.
- 실제 상호와 로고를 지어낸 이름으로 바꾸거나 비운 것. 원본의 상호는 답에 옮겨 적지 않습니다.
- 게임 그림체에서 오는 나뭇잎과 거친 정도의 작은 차이.
- "게임에서 지킬 것"으로 받은 통로, 입구, 계단 때문에 생긴 차이. 그 자리를 막거나 좁히는 고치기도 제안하지 않습니다.
- 그늘 때문에 어두운 것과 재질의 색이 다른 것을 구분합니다. 구분이 안 되면 확신을 낮음으로 적습니다.

답하는 법
- 보이는 것만 적고, 가려져 안 보이는 것은 추측하지 않습니다. 잘 맞으면 문제를 억지로 만들지 않습니다.
- 문제는 중요한 순서로 여덟 개까지 적습니다. 같은 물건이 여러 방향에서 보이면 한 항목으로 묶고 가장 잘 보이는 방향을 적습니다.
- 고칠 것은 무엇을 어느 쪽으로 얼마나 바꿀지 적습니다. 다음에 할 일은 효과가 큰 순서로 세 개까지입니다.
- 지난 검사가 주어지면 그 항목마다 고쳐졌는지 이번 렌더로 다시 판단합니다. 만든 사람의 설명은 참고만 하고 그림에서 확인합니다.
- 짧고 쉬운 한국어로 씁니다."""


def thing(**fields):
    return {'type': 'object', 'properties': fields, 'required': list(fields), 'additionalProperties': False}


def many(item):
    return {'type': 'array', 'items': item}


TEXT = {'type': 'string'}
SCHEMA = thing(
    camera=thing(state={'type': 'string', 'enum': ['맞음', '의심', '판단 못 함']}, reason=TEXT),
    issues=many(thing(
        severity={'type': 'string', 'enum': ['큼', '중간', '작음']},
        confidence={'type': 'string', 'enum': ['높음', '중간', '낮음']},
        heading={'type': 'integer', 'enum': list(LEVEL)},
        item=TEXT, photo=TEXT, render=TEXT, fix=TEXT)),
    previous=many(thing(item=TEXT, state={'type': 'string', 'enum': ['고침', '일부 고침', '그대로', '판단 못 함']})),
    matches=many(TEXT), next=many(TEXT))


def stop(message):
    print(message, file=sys.stderr)
    sys.exit(2)


def find_pairs(point, folder):
    """(방위, 피치) → (사진, 렌더). 사진이 없는 렌더와 여러 이름이 겹친 렌더는 알린다."""
    pairs, skipped = {}, []
    for path in sorted(folder.glob(f'{point}_*.png')):
        m = re.fullmatch(r'N\d+_h?(\d+)_p?([+-]?\d+)', path.stem)
        if not m:
            continue
        key = int(m[1]), int(m[2])
        photo = CACHE/f'photos/{point}_h{key[0]:03d}_p{key[1]:+03d}.jpg'
        if not photo.is_file():
            skipped.append(path.name)
        elif key in pairs:
            stop(f'같은 방향의 렌더가 둘입니다: {pairs[key][1].name}, {path.name}')
        else:
            pairs[key] = photo, path
    return pairs, skipped


def pair_image(photo, render):
    sheet = Image.new('RGB', (SIZE*2+8, SIZE), 'white')
    pen = ImageDraw.Draw(sheet)
    for x, path in ((0, photo), (SIZE+8, render)):
        with Image.open(path) as im:
            w, h = im.size
            if w != h:
                stop(f'{path.name}: 정사각형이 아닙니다({w}×{h}). 사진과 화각이 달라 비교할 수 없습니다.')
            sheet.paste(im.convert('RGB').resize((SIZE, SIZE), Image.Resampling.LANCZOS), (x, 0))
        for i in range(1, 10):
            at, n = SIZE*i//10, 16 if i == 5 else 9
            for box in ((x+at-1, 0, x+at+1, n), (x, at-1, x+n, at+1)):
                pen.rectangle(box, fill='yellow', outline='black')
    return sheet


def tokens_of(sheet):
    return math.ceil(sheet.width/28)*math.ceil(sheet.height/28)


def ledger():
    path = HOME/'spend.jsonl'
    return [json.loads(line) for line in path.read_text().splitlines()] if path.exists() else []


def period():
    return [row for row in ledger() if BEGIN <= row['time'] < END]


def spent():
    return sum(row['usd'] for row in period())


def show_spend():
    print(f'{BEGIN} ~ {END[:16]}: {len(period())}번, ${spent():.2f} / ${CAP:.0f}')


def record(point, usd, why, usage=None):
    with open(HOME/'spend.jsonl', 'a') as f:
        f.write(json.dumps({'time': datetime.now().isoformat(timespec='seconds'), 'point': point,
                            'usd': round(usd, 5), 'result': why, **(usage or {})}, ensure_ascii=False)+'\n')


def cost(model, tokens_in, tokens_out):
    a, b = PRICE.get(model, OTHER)
    return (tokens_in*a+tokens_out*b)/1e6


def keep(points, text=''):
    """게임에서 지킬 통로 등을 지점별로 기억하고, 요청에 붙일 글을 돌려준다. '-'를 주면 지운다."""
    lines = []
    for point in points:
        path = HOME/point/'keep.txt'
        if text:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text('' if text == '-' else text+'\n')
        if path.exists() and path.read_text().strip():
            lines.append(f'- {point}: {path.read_text().strip()}')
    return '\n\n게임에서 지킬 것(원본과 달라도 그대로 둠):\n'+'\n'.join(lines) if lines else ''


def ask(content, model=MODEL, system=SYSTEM, schema=SCHEMA, max_tokens=MAX_OUTPUT, effort='high'):
    """요청을 보내고 메시지를 돌려준다. schema가 없으면 글로 답한다."""
    output = {'effort': effort}
    if schema:
        output['format'] = {'type': 'json_schema', 'schema': schema}
    with anthropic.Anthropic().beta.messages.stream(
        model=model, max_tokens=max_tokens, system=system,
        messages=[{'role': 'user', 'content': content}], output_config=output,
        betas=['server-side-fallback-2026-07-01'], fallbacks='default',
    ) as stream:
        return stream.get_final_message()


def worst_cost(model, tokens, max_tokens):
    return cost(model, tokens, max_tokens)+cost('대신 답하는 모델', tokens, max_tokens)


def send(label, worst, content, **options):
    """기간과 상한을 확인하고 보낸 뒤 비용을 적는다. (메시지, 달러)를 돌려준다."""
    global anthropic
    try:
        import anthropic
    except ImportError:
        stop('클로드 공식 라이브러리(anthropic)가 없습니다. docs/world/CLAUDE_REVIEW.md의 준비를 보세요.')
    with open(HOME/'lock', 'w') as lock:          # 두 AI가 동시에 불러도 상한을 넘지 않게 한 번에 하나만
        fcntl.flock(lock, fcntl.LOCK_EX)
        if not BEGIN <= datetime.now().isoformat() < END:
            stop(f'크레딧 기간({BEGIN} ~ {END[:16]})이 아니라서 보내지 않았습니다. 새 기간과 상한을 사용자에게 물어보세요.')
        used = spent()
        if used+worst > CAP:
            stop(f'상한에 걸려 보내지 않았습니다: 쓴 돈 ${used:.2f} + 최대 ${worst:.2f} > ${CAP:.0f}')
        try:
            message = ask(content, **options)
        except anthropic.AuthenticationError:
            stop('로그인이 안 되었거나 만료됐습니다. docs/world/CLAUDE_REVIEW.md의 준비를 보세요.')
        except anthropic.RateLimitError:
            stop('요청이 많거나 조직의 월 한도에 걸렸습니다. 잠시 뒤 다시 하세요.')
        except anthropic.APIStatusError as e:
            stop(f'클로드 API 오류 {e.status_code}: {e.message}')
        except Exception as e:
            why = f'{e} {e.__cause__ or ""}'
            if 'authentication' in why.lower() or 'credentials' in why.lower():
                stop('로그인 정보를 찾지 못했습니다. docs/world/CLAUDE_REVIEW.md의 준비를 보세요.')
            if type(e.__cause__).__name__ != 'ConnectError':      # 보내기도 전에 끊긴 것이 아니면 돈이 나갔을 수 있다.
                record(label, worst, '연결 끊김(실제 비용을 몰라 최대로 적음)')
            stop(f'클로드에 연결하지 못했습니다. 인터넷과 실행 권한을 확인하세요: {type(e).__name__} {why}')
        u = message.usage
        tokens_in = u.input_tokens+(u.cache_creation_input_tokens or 0)+(u.cache_read_input_tokens or 0)
        usd = cost(message.model, tokens_in, u.output_tokens)
        record(label, usd, message.stop_reason, {'model': message.model, 'in': tokens_in, 'out': u.output_tokens})
    if message.stop_reason != 'end_turn':
        stop(f'쓸 수 있는 답이 오지 않았습니다({message.stop_reason}). 비용 ${usd:.3f}은 기록했습니다.')
    return message, usd


def text_of(message):
    return next(b.text for b in reversed(message.content) if b.type == 'text')


def verdict(answer, headings):
    """통과 여부는 답의 말투가 아니라 항목으로 정한다."""
    reasons = []
    missing = [h for h in LEVEL if h not in headings]
    if missing:
        reasons.append('안 찍은 방향 '+', '.join(map(str, missing)))
    if answer['camera']['state'] != '맞음':
        reasons.append('촬영 자리 '+answer['camera']['state'])
    big = sum(i['severity'] == '큼' for i in answer['issues'])
    if big:
        reasons.append(f'큰 차이 {big}개')
    return not reasons, reasons


def report(point, answer, ok, reasons, usd, total):
    out = [f'## {point} 클로드 검사: '+('통과' if ok else '고칠 것 있음'), '']
    if reasons:
        out += ['이유: '+' / '.join(reasons), '']
    out += [f"**촬영 자리**: {answer['camera']['state']}. {answer['camera']['reason']}", '']
    if answer['next']:
        out += ['**다음에 할 일**', *[f'{i}. {t}' for i, t in enumerate(answer['next'][:3], 1)], '']
    order = ['큼', '중간', '작음']
    for i in sorted(answer['issues'], key=lambda i: order.index(i['severity'])):
        out += [f"- **[{i['severity']}] {i['item']}** ({i['heading']}도, 확신 {i['confidence']})",
                f"  - 원본: {i['photo']}", f"  - 렌더: {i['render']}", f"  - 고치기: {i['fix']}"]
    if answer['previous']:
        out += ['', '**지난 검사 항목**', *[f"- {p['state']}: {p['item']}" for p in answer['previous']]]
    if answer['matches']:
        out += ['', '**맞는 점(건드리지 말 것)**', *[f'- {t}' for t in answer['matches']]]
    return '\n'.join(out+['', f'비용 약 ${usd:.3f}, 이번 기간 ${total:.2f} / ${CAP:.0f}. 크기는 눈으로 읽은 어림값.'])


def main():
    cli = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    cli.add_argument('point', nargs='?')
    cli.add_argument('--renders', type=Path)
    cli.add_argument('--note', default='', help='이번에 바꾼 것')
    cli.add_argument('--keep', default='', help='원본과 달라도 지킬 통로·입구. 지점별로 기억하고, - 를 주면 지움')
    cli.add_argument('--dry-run', action='store_true')
    cli.add_argument('--again', action='store_true', help='지난번과 같은 렌더라도 다시 검사')
    cli.add_argument('--spend', action='store_true')
    a = cli.parse_args()
    HOME.mkdir(parents=True, exist_ok=True)
    if a.spend:
        show_spend()
        return 0
    if not a.point or not re.fullmatch(r'N\d+', a.point) or not a.renders:
        cli.error('지점 이름(N284)과 --renders 폴더가 필요합니다.')
    pairs, skipped = find_pairs(a.point, a.renders.expanduser())
    if not pairs:
        stop(f'{a.renders}에서 {a.point} 렌더와 짝이 되는 사진을 찾지 못했습니다.')
    if skipped:
        print('원본이 없어 뺀 렌더: '+' '.join(skipped), file=sys.stderr)

    folder = HOME/a.point
    folder.mkdir(exist_ok=True)
    digest = hashlib.sha256(b''.join(p[1].read_bytes() for _, p in sorted(pairs.items()))).hexdigest()
    past = sorted(folder.glob('*.json'))
    last = json.loads(past[-1].read_text()) if past else None
    with open(CACHE/'index.csv', encoding='utf-8-sig', newline='') as f:
        taken = next((r['capture'] for r in csv.DictReader(f) if r['point'] == a.point), '모름')

    content, tokens = [{'type': 'text', 'text': f'지점 {a.point}, 원본 촬영 {taken}.'}], 0
    for (heading, pitch), (photo, render) in sorted(pairs.items(), key=lambda kv: (-kv[0][1], kv[0][0])):
        sheet = pair_image(photo, render)
        tokens += tokens_of(sheet)
        raw = io.BytesIO()
        sheet.save(raw, 'JPEG', quality=92)
        if a.dry_run:
            sheet.save(folder/f'pair_{heading:03d}_{pitch}.jpg', quality=92)
        content += [{'type': 'text', 'text': f'방향 {heading}도, 위아래 {pitch}도'},
                    {'type': 'image', 'source': {'type': 'base64', 'media_type': 'image/jpeg',
                                                 'data': base64.standard_b64encode(raw.getvalue()).decode()}}]
    ask_for = '위 그림을 검사해 주세요.'
    if last:
        old = [{k: i[k] for k in ('severity', 'heading', 'item', 'fix')} for i in last['answer']['issues']]
        ask_for += '\n\n지난 검사 항목:\n'+json.dumps(old, ensure_ascii=False)
    else:
        ask_for += ' 지난 검사는 없으니 previous는 비워 두세요.'
    if a.note:
        ask_for += '\n\n만든 사람이 적은 변경: '+a.note
    ask_for += keep([a.point], a.keep)
    content.append({'type': 'text', 'text': ask_for})

    tokens += len(SYSTEM)+len(json.dumps(SCHEMA, ensure_ascii=False))+len(ask_for)*2+2000   # 넉넉한 어림
    worst = worst_cost(MODEL, tokens, MAX_OUTPUT)
    if a.dry_run:
        print(f'{a.point}: {len(pairs)}쌍, 입력 약 {tokens} 토큰(${cost(MODEL, tokens, 0):.3f}). '
              f'출력까지 최대 ${worst:.2f}. 짝 그림 {folder}')
        return 0
    if last and last['digest'] == digest and not a.again:
        stop('지난 검사와 똑같은 렌더입니다. 고친 뒤 다시 찍거나, 일부러 다시 하려면 --again 을 붙이세요.')

    began = time.time()
    message, usd = send(a.point, worst, content)
    answer = json.loads(text_of(message))
    ok, reasons = verdict(answer, {h for h, p in pairs if p == 0})
    text = report(a.point, answer, ok, reasons, usd, spent())
    name = folder/datetime.now().strftime('%Y%m%d_%H%M%S')
    name.with_suffix('.json').write_text(json.dumps(
        {'digest': digest, 'ok': ok, 'note': a.note, 'renders': str(a.renders), 'seconds': round(time.time()-began),
         'answer': answer}, ensure_ascii=False, indent=1)+'\n')
    name.with_suffix('.md').write_text(text+'\n')
    print(text)
    return 0 if ok else 1


if __name__ == '__main__':
    sys.exit(main())
