"""새 게임의 소리를 CC0 녹음에서 잘라 만든다 → game/assets/audio/story/
    python3 tools/story/sound/make.py [이름 …]      이름을 적으면 그것만 다시 만든다
원본은 공유 폴더 /mnt/project-files/audio/story_src/ 에 있고 출처는 game/assets/audio/story/CREDITS.md 에 적는다.
한 벌은 모두 같은 크기(가장 큰 50ms 의 RMS 가 -20dBFS)로 맞춘다. 게임 안의 크기는 Bank.gd 의 표만 고친다."""
from pathlib import Path
import os, subprocess, sys
import numpy as np

ROOT = Path(__file__).resolve().parents[3]
AUDIO = ROOT / 'game/assets/audio'
OUT = AUDIO / 'story'
SRC = Path(os.environ.get('STORY_SRC', '/mnt/project-files/audio/story_src'))
FOLEY = Path('/mnt/project-files/audio/foley_src')
R = 44100
LOUD = -20.


def load(name, a=0., b=None):
    path = name if isinstance(name, Path) else SRC / f'{name}.ogg'
    cut = ['-ss', str(a)] + (['-t', str(b - a)] if b else [])
    raw = subprocess.run(['ffmpeg', '-v', 'error', *cut, '-i', str(path), '-ac', '1', '-ar', str(R), '-f', 'f32le', '-'], capture_output=True, check=True).stdout
    return np.frombuffer(raw, '<f4').astype(np.float64)


def tone(x, low=0, high=0, order=2):
    """low 아래와 high 위를 깎는다."""
    n = len(x)
    f = np.fft.rfftfreq(2 * n, 1 / R)
    g = np.ones_like(f)
    if low: g /= np.sqrt(1 + (low / np.maximum(f, 1e-3)) ** (2 * order))
    if high: g /= np.sqrt(1 + (f / high) ** (2 * order))
    return np.fft.irfft(np.fft.rfft(x, 2 * n) * g)[:n]


def clean(x, much=2., floor=.06, quiet=20):
    """조용한 때의 잡음을 재어 뺀다."""
    N, H = 1024, 256
    w = np.hanning(N + 1)[:N]
    x = np.pad(x, (N, N))
    k = (len(x) - N) // H
    S = np.stack([np.fft.rfft(x[i * H:i * H + N] * w) for i in range(k)])
    P = np.abs(S)
    base = np.percentile(P, quiet, axis=0)
    g = np.clip(1 - much * base / np.maximum(P, 1e-9), floor, 1)
    g = (g + np.roll(g, 1, 0) + np.roll(g, -1, 0)) / 3
    g = (g + np.roll(g, 1, 1) + np.roll(g, -1, 1)) / 3
    y = np.zeros(len(x)); q = np.zeros(len(x))
    for i in range(k):
        y[i * H:i * H + N] += np.fft.irfft(S[i] * g[i]) * w
        q[i * H:i * H + N] += w * w
    return (y / np.maximum(q, .05))[N:-N]


def level(x, sec=.05):
    n = int(sec * R)
    c = np.cumsum(np.pad(x * x, (n, n)))
    return np.sqrt(np.maximum(c[n:] - c[:-n], 0) / n)


def even(x, loud=LOUD, crest=13.):
    """크기를 맞추고, 튀는 끝은 부드럽게 눌러 loud+crest 를 넘지 않게 한다."""
    x = x - x.mean()
    for _ in range(3):
        x = x * 10 ** (loud / 20) / max(level(x).max(), 1e-9)
        top = 10 ** ((loud + crest) / 20)
        x = np.tanh(x / top) * top
    return x


def fade(x, a=.004, b=.05):
    x = x.copy()
    n, m = max(1, int(a * R)), max(1, int(b * R))
    x[:n] *= np.linspace(0, 1, n)
    x[-m:] *= np.linspace(1, 0, m) ** 1.5
    return x


def events(x, gap=.3, under=16, lead=.02):
    """소리가 솟는 자리들(표본 번호). under dB 만큼 작은 것까지."""
    e = level(x, .012)[:len(x)]
    line = np.percentile(e, 98) * 10 ** (-under / 20)
    out, last = [], -R
    for i in np.flatnonzero((e[1:] > line) & (e[:-1] <= line)):
        if i - last > gap * R:
            out.append(max(0, i - int(lead * R)))
        last = i
    return out


def strokes(x, long, count, gap=.3, under=16, skip=()):
    """솟은 자리에서 long 초씩 잘라, 크기가 가운데에 가까운 것부터 고른다."""
    rows = []
    for i in events(x, gap, under):
        if any(a < i / R < b for a, b in skip) or i + long * R > len(x):
            continue
        y = x[i:i + int(long * R)]
        rows.append((level(y).max(), i, y))
    middle = np.median([r[0] for r in rows])
    rows.sort(key=lambda r: abs(np.log(r[0] / middle * .8)))
    return [r[2] for r in sorted(rows[:count], key=lambda r: r[1])]


def at(x, *spans):
    return [x[int(a * R):int(b * R)] for a, b in spans]


def loop(x, lap=1.):
    """끝 lap 초를 처음에 겹쳐 이음매를 없앤다."""
    n = int(lap * R)
    t = np.linspace(0, np.pi / 2, n)
    y = x[:-n].copy()
    y[:n] = y[:n] * np.sin(t) + x[-n:] * np.cos(t)
    return y


def flat(x, sec=1.5):
    """크기가 저절로 오르내리는 것을 편다."""
    e = level(x, sec)
    e = e[int(sec * R / 2):][:len(x)]
    return x / np.maximum(e, np.median(e) * .3) * np.median(e)


def bed(x, loud=-26.):
    return x * 10 ** (loud / 20) / np.sqrt((x ** 2).mean())


def save(name, x, q=4):
    OUT.mkdir(parents=True, exist_ok=True)
    x = np.clip(x, -.97, .97)
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(R), '-ac', '1', '-i', '-', '-map_metadata', '-1', '-fflags', '+bitexact', '-c:a', 'libvorbis', '-q:a', str(q), str(OUT / f'{name}.ogg')],
                   input=x.astype('<f4').tobytes(), check=True)


def many(name, rows, a=.004, b=.06, crest=13.):
    for old in OUT.glob(f'{name}_[0-9]*.ogg'):
        old.unlink()
    for i, x in enumerate(rows):
        save(f'{name}_{i}', fade(even(x, crest=crest), a, b))
    print(f'{name}: {len(rows)}')


def steps(kind, count, low, high, first=0):
    """앞서 만들어 둔 발소리(town10)를 새 크기로 맞춘다."""
    rows = []
    for i in range(first, first + 40):
        path = AUDIO / f'town10/steps/{kind}_{i}.ogg'
        if path.exists() and len(rows) < count:
            rows.append(tone(load(path), low, high))
    return rows


def rng(seed): return np.random.default_rng(seed)


def hit(sec, *parts):
    t = np.arange(int(sec * R)) / R
    return sum(a * np.sin(2 * np.pi * f * t + f) * np.exp(-d * t) for f, a, d in parts)


# --- 발 ---

def step_concrete(): many('step_concrete', steps('concrete', 10, 70, 5200), crest=12)
def step_wood(): many('step_wood', steps('wood', 10, 75, 5200), crest=11)
def step_dirt(): many('step_dirt', steps('gravel', 10, 70, 3000), crest=11)
def step_metal(): many('step_metal', steps('metal', 10, 90, 5500, 11), crest=12)
def step_water(): many('step_water', steps('water', 12, 110, 5200), crest=13)
def step_leaves(): many('step_leaves', strokes(tone(clean(load(678496)), 130, 4200), .46, 12, .3, 14), b=.12)
def step_soft():
    # 매트와 카펫. 무른 바닥을 신발로 디디는 낮은 소리
    many('step_soft', strokes(tone(clean(load(853599, 0, 60)), 70, 3500), .34, 10, .3, 14), b=.1, crest=11)
def step_mat():
    # 일본 농가의 마루와 다다미를 걷는 녹음
    many('step_mat', strokes(tone(clean(load(361862, 0, 60), 2.4), 60, 3000), .36, 10, .3, 12), b=.1, crest=11)


# --- 옷과 몸 ---

def cloth(): many('cloth', strokes(tone(clean(load(435296, 0, 36)), 160, 6500), .62, 12, .25, 14), .03, .2)
def cloth_soft(): many('cloth_soft', strokes(tone(clean(load(435290)), 200, 5000), .7, 8, .25, 12), .06, .25)
def rub_leaves():
    x = flat(tone(clean(load(618113, 12, 26)), 180, 4500), .4)
    save('rub_leaves', bed(np.tanh(bed(loop(x), -14)), LOUD))
def rub_hard():
    x = load(578493)
    x = np.concatenate([loop(y, .3) for y in at(x, (17.9, 19.7), (23.3, 25.), (27.3, 29.))])
    save('rub_hard', bed(loop(flat(tone(clean(x, 1.2), 150, 3600), .4), .4), LOUD))
def fall():
    # 몸이나 무거운 것이 무른 땅에 놓이는 소리. 쿵 하지 않게 낮은 데를 깎는다.
    x = strokes(tone(load(574881), 75, 1500), .4, 5, .4, 12)
    many('fall', [y + .5 * z[:len(y)] for y, z in zip(x, strokes(tone(clean(load(435296)), 160, 4000), .5, 5, .3, 14))], b=.15, crest=10)


# --- 흙 ---

def dig_in(): many('dig_in', strokes(tone(clean(load(574859)), 90, 7500), .42, 8, .5, 10), b=.14, crest=12)
def dig_lift(): many('dig_lift', at(tone(clean(load(558413)), 120, 7000), (2.0, 2.6), (3.72, 4.3), (5.32, 6.1), (7.1, 7.7), (8.62, 9.3)), .02, .16)
def dig_hand(): many('dig_hand', strokes(tone(clean(load(696531), 2.4), 170, 5500), .6, 9, .3, 12), .02, .18)
def soil_fall():
    x = tone(clean(load(426174), 2.6, .03), 200, 3600)
    y = tone(clean(load(567251)), 200, 2600)
    rows = at(x, (1.1, 1.75), (4.55, 5.3), (7.95, 8.7)) + at(y, (.2, .9), (1.3, 2.0))
    many('soil_fall', rows, .03, .3, 14)
def crumbs(): many('crumbs', at(tone(clean(load(569745)), 180, 8000), (.2, 1.0), (1.1, 1.9), (1.95, 2.6), (2.65, 3.3)), .01, .25, 15)
def pat():
    # 흙을 손바닥으로 토닥이는 소리. 구근을 심을 때와 신사에서 똑같이 난다. 두 벌을 두지 않는다.
    x = strokes(tone(load(574881), 85, 900), .3, 1, .4, 12)[0]
    y = tone(rng(3).normal(0, 1, len(x)), 300, 1800) * np.exp(-np.arange(len(x)) / R * 55)
    one = fade(even(even(x) + even(y) * .35, crest=10), .003, .12)
    two = np.zeros(int(.95 * R))
    two[:len(one)] += one
    two[int(.44 * R):int(.44 * R) + len(one)] += one * .82
    save('pat', two)


# --- 기와와 나무 ---

def tile(): many('tile', strokes(tone(load(734610), 180, 9000), .5, 9, .22, 12), .002, .16, 14)
def tile_lift():
    scrape = strokes(tone(load(802692), 350, 7000), .5, 5, .3, 14)
    click = strokes(tone(load(734610), 250, 9000), .5, 5, .22, 10)
    many('tile_lift', [np.concatenate([even(a), even(b) * .7]) for a, b in zip(scrape, click)], .03, .2, 14)
def tile_break(): save('tile_break', fade(even(tone(load(148036, .1, 2.), 150, 9000), crest=14), .002, .5))
def wood_knock(): many('wood_knock', strokes(tone(load(616858, 14, 45), 80, 6000), .4, 7, .3, 14), .002, .15, 12)
def wood_crack():
    x = tone(load(616858), 90, 9000)
    many('wood_crack', at(tone(load(624150), 110, 9000), (.12, .62), (.72, 1.2)) + at(x, (5.15, 5.7), (6.0, 6.6), (9.45, 10.0), (11.9, 12.5)), .002, .15, 14)
def creak(): many('creak', strokes(tone(load(822745), 110, 5000), .62, 9, .3, 14), .02, .15)
def strain():
    # 흙 무게를 받는 들보가 천천히 버티는 소리. 울리는 낮은 소리는 넣지 않는다.
    rows = [y for y in strokes(tone(load(822745), 110, 5000), .62, 8, .3, 14)]
    dust = at(tone(clean(load(569745)), 180, 8000), (.2, 1.9), (1.1, 3.2))
    out = []
    for k in range(3):
        x = np.zeros(int(3. * R))
        for j, when in enumerate((.1, .95 + .2 * k, 1.75)):
            y = rows[(k * 3 + j) % 8]
            y = np.interp(np.arange(0, len(y), .62), np.arange(len(y)), fade(even(y), .05, .2)) * (.6, 1., .7)[j]
            i = int(when * R); x[i:i + len(y)] += y[:len(x) - i]
        d = even(dust[k % 2]) * .3
        i = int(.7 * R); x[i:i + len(d)] += d[:len(x) - i]
        out.append(x)
    many('strain', out, .01, .4)
def door_slide(): many('door_slide', at(tone(load(843263), 90, 6000), (.25, 1.6), (1.9, 3.3)), .03, .2)
def door_stuck():
    many('door_stuck', at(tone(load(FOLEY / '444704.ogg'), 90, 8000), (.45, 1.1)) + at(tone(load(FOLEY / '637489.ogg'), 90, 8000), (1.05, 1.55)), .005, .12)


# --- 물 ---

def wade():
    # 물속에서 다리를 미는 소리. 물방울보다 덩어리로 밀리는 물이 앞에 들린다.
    n = int(.85 * R)
    swell = tone(rng(4).normal(0, 1, n), 140, 420) * np.sin(np.pi * np.linspace(0, 1, n) ** .7) ** 2
    many('wade', [even(x, crest=15) + even(swell) * .5 for x in strokes(tone(clean(load(342932)), 180, 3200), .85, 9, .35, 10)], .05, .35, 15)
def plunge(): many('plunge', at(tone(clean(load(342932)), 130, 4200), (3.9, 5.2), (9.7, 11.1), (12.3, 13.7)), .01, .5)
def drip(): many('drip', at(load(870748), *[(a, a + 2.6) for a in (.15, 3.95, 7.65, 11.4, 15.1, 18.8, 22.6, 26.3)]), .002, .8, 16)


# --- 숨 ---

def breath():
    x = tone(clean(load(321669), 1.6), 250, 6000)
    many('breath_out', [y for y in strokes(x, .29, 6, .25, 9, [(0, 4.6)])], .06, .14, 13)
    many('breath_in', [y[::-1] for y in strokes(tone(x, 900, 5200), .3, 5, .25, 9, [(0, 4.6)])], .1, .08, 13)


# --- 공 ---

def ball():
    # 속 빈 공 두엇이 부딪는 소리. 이어진 소리로 만들면 물소리처럼 들려서 낱개로 둔다.
    dice, rows = rng(5), []
    for k in range(10):
        x = np.zeros(int(.34 * R))
        when = 0.
        for _ in range(dice.integers(1, 5)):
            f = dice.uniform(560, 1150)
            one = hit(.12, (f, .7, 70), (f * 2.31, .25, 110), (f * 3.9, .1, 170)) + dice.normal(0, .5, int(.12 * R)) * np.exp(-np.arange(int(.12 * R)) / R * 900)
            i = int(when * R)
            x[i:i + len(one)] += one[:len(x) - i] * dice.uniform(.35, 1.)
            when += dice.uniform(.025, .075)
        rows.append(tone(x, 200, 4500))
    many('ball', rows, .001, .08, 14)


# --- 바탕 ---

def bed_woods(): save('bed_woods', bed(loop(flat(tone(load(712704, 50, 71), 140, 7000), 3.), 2.)), 3)
def bed_room(): save('bed_room', bed(loop(tone(load(837886, 5, 27), 55, 3000), 2.)), 3)
def bed_office(): save('bed_office', bed(loop(tone(load(752611, 80, 91), 70, 5000), 1.5)), 3)
def bed_lobby():
    # 말뜻이 들리지 않게 높은 데를 깎아 웅성거림만 남긴다.
    save('bed_lobby', bed(loop(tone(load(117618, 34, 62), 90, 1100), 3.)), 3)
def bed_vend(): save('bed_vend', bed(loop(tone(load(636034, 3, 14), 60, 3500), 1.5)), 3)
def bed_deep():
    # 전등이 달린 땅속 길. 전기 소리와 굴의 공기
    save('bed_deep', bed(loop(tone(load(883937, 11.5, 24.5), 110, 1500), 2.)), 3)
def bed_feast():
    # 위층 연회장에서 새어 오는 반주. 지어낸 가락이고, 벽 너머라 낮은 데와 가운데만 남는다.
    beat = 60 / 84
    song = [(0, 1), (3, 1), (5, 1.5), (7, .5), (8, 2), (7, 1), (5, 1), (3, 2), (-2, 1), (0, 1), (3, 1.5), (5, .5), (3, 2), (0, 2),
            (8, 1), (8, 1), (7, 1.5), (5, .5), (7, 2), (3, 1), (5, 1), (7, 2), (5, 1), (3, 1), (0, 1.5), (-2, .5), (0, 4)]
    total = sum(d for _, d in song) * beat
    x = np.zeros(int((total + 3) * R))
    t = np.arange(len(x)) / R
    def add(when, sec, f, a, bright, wave):
        i = int(when * R); n = int(sec * R); u = np.arange(n) / R
        v = sum(a / k ** bright * np.sin(2 * np.pi * f * k * u + (wave * np.sin(2 * np.pi * 5.4 * u) * np.clip(u * 3, 0, 1))) for k in range(1, 6))
        v *= np.minimum(1, u / .04) * np.minimum(1, (sec - u) / .09)
        x[i:i + n] += v[:len(x) - i]
    when = 0.
    for note, d in song:
        add(when, d * beat * .96, 220 * 2 ** (note / 12), .5, 1.1, .05)
        when += d * beat
    chords = [(-12, 0, 3), (-7, -4, 0), (-12, 0, 3), (-14, -5, -2)]
    for b in range(int(total / beat)):
        low, *high = chords[(b // 4) % 4]
        if b % 2 == 0: add(b * beat, beat * .8, 220 * 2 ** ((low - 12) / 12), .55, 1.6, 0)
        else:
            for n in high: add(b * beat, beat * .4, 220 * 2 ** (n / 12), .2, 1.3, 0)
        if b % 4 in (1, 3):
            i = int(b * beat * R); c = tone(rng(b).normal(0, 1, int(.12 * R)), 500, 1400) * np.exp(-np.arange(int(.12 * R)) / R * 35)
            x[i:i + len(c)] += c * .5
    room = rng(8).normal(0, 1, int(1.5 * R)) * np.exp(-np.arange(int(1.5 * R)) / R * 4.2)
    n = len(x) + len(room)
    wet = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(room, n), n)[:len(x)]
    x = x + wet / np.abs(wet).max() * np.abs(x).max() * .8
    x[:int(3 * R)] += x[int(total * R):int(total * R) + int(3 * R)]
    save('bed_feast', bed(tone(x[:int(total * R)], 120, 520, 2)), 3)


# --- 장면에서 쓰는 것 ---

def mix(sec, *parts):
    """(시작 초, 크기, 소리) 들을 한 줄에 겹친다."""
    x = np.zeros(int(sec * R))
    for when, much, y in parts:
        i = int(when * R)
        y = y[:len(x) - i]
        x[i:i + len(y)] += y * much
    return x


def speed(x, k): return np.interp(np.arange(0, len(x), k), np.arange(len(x)), x)


def piece(name): return load(OUT / f'{name}.ogg')


def trunk():
    # 트렁크 안에서 무엇이 한 번 기우는 소리. 철판 너머라 먹먹하고 작다. 울리지 않는다.
    many('trunk', [mix(.6, (0, 1., tone(piece(f'fall_{i}'), 110, 620)), (.05, .25, tone(piece(f'cloth_{i}'), 160, 900))) for i in (1, 3)], b=.2, crest=10)
def slump():
    # 등 뒤에서 시체가 구멍으로 미끄러져 들어와 앉는 소리. 흙이 먼저 흐르고, 몸이 닿고, 옷이 접힌다.
    save('slump', fade(even(mix(2.6, (0, .5, piece('crumbs_0')), (.25, .7, piece('soil_fall_1')), (.75, 1., piece('fall_2')), (.8, .6, piece('cloth_3')), (1.05, .4, piece('fall_4')), (1.5, .3, piece('crumbs_2'))), crest=12), .01, .4))
def ice():
    # 얼음이 무너지며 물에 잠기는 소리. 기와 부딪는 소리를 빨리 돌려 잘게 겹친다.
    dice = rng(12)
    bits = [(dice.uniform(0, .9) ** 1.4, dice.uniform(.15, .8), tone(speed(piece(f'tile_{i % 9}'), dice.uniform(1.7, 2.5)), 700, 8000)) for i in range(22)]
    save('ice', fade(even(mix(2., *bits, (.45, .8, piece('plunge_1'))), crest=14), .002, .5))
def knife(): many('knife', strokes(tone(clean(load(569389)), 120, 6500), .34, 8, .3, 12), .003, .1, 14)
def knock():
    # 밑에서 둔하게 두 번. 네 자리에서 나도 같은 사람이 두드린 것으로 들리게, 두드린 주먹과 사이는 똑같고 거치는 것만 다르다.
    fist = strokes(tone(load(616858, 14, 45), 80, 6000), .4, 7, .3, 14)[2]
    fist = tone(speed(even(fist, crest=12), .72), 85, 2200)
    two = mix(1.9, (.02, 1., fist), (.72, .82, speed(fist, 1.03)))
    size = np.arange(int(.35 * R)) / R
    hollow = rng(13).normal(0, 1, len(size)) * np.exp(-size * 22); hollow[0] = 14
    def through(name, low, high, a=0.):
        y = tone(two, low, high, 2)
        if a: y = y + a * np.fft.irfft(np.fft.rfft(y, 2 * len(y)) * np.fft.rfft(tone(hollow, 150, 900), 2 * len(y)))[:len(y)] / 6
        save(name, fade(even(y, crest=12), .002, .5))
    through('knock_trunk', 120, 900, .8)
    through('knock_soil', 90, 330)
    through('knock_bed', 100, 620, .3)
    through('knock_lid', 90, 2200, .5)
def breath_dead():
    # 눌린 가슴에서 남은 숨이 길게 새는 소리. 끝에 목이 조금 떨린다.
    air = tone(speed(piece('breath_out_2'), .13), 150, 1500)
    n = len(air); t = np.arange(n) / R; f = np.interp(t / t[-1], (0, 1), (96, 62))
    p = np.cumsum(f * (1 + .05 * np.sin(2 * np.pi * 6.1 * t)) / R)
    rasp = tone(((p % 1) < .12).astype(float) - .12, 180, 1300) * np.interp(t / t[-1], (0, .25, .6, .9, 1), (0, .3, 1., .5, 0))
    grain = np.interp(t, np.arange(0, t[-1] + .03, .03), rng(14).uniform(.4, 1.2, len(np.arange(0, t[-1] + .03, .03))))
    x = air / np.abs(air).max() + rasp / np.abs(rasp).max() * .45 * grain
    save('breath_dead', fade(even(x, crest=12), .12, .5))
def roll_body():
    # 시체가 낙엽 비탈을 굴러 내려온다. 사이가 점점 짧아지다가 마지막에 멈춘다.
    when, gap, parts = 0., .62, []
    for i in range(8):
        parts += [(when, .5 + .06 * i, piece(f'fall_{i % 5}')), (when + .05, .6, piece(f'step_leaves_{i}')), (when + gap * .45, .4, piece(f'step_leaves_{(i + 5) % 12}')), (when + .08, .35, piece(f'cloth_{i}'))]
        when += gap; gap *= .88
    parts += [(when + .1, 1.1, piece('fall_0')), (when + .3, .5, piece('crumbs_1'))]
    save('roll_body', fade(even(mix(when + 1.4, *parts), crest=12), .01, .4))
def soil_pour():
    # 창이 밀리며 흙이 방 안으로 쏟아진다. 처음에 확 터지고 부스러기로 끝난다.
    dice = rng(15); parts = [(0, 1.3, piece('fall_1')), (0, .6, piece('wood_crack_0'))]
    for i in range(34):
        u = dice.uniform(0, 1) ** 1.5
        parts.append((.03 + u * 2.6, (1.1 - u * .8) * dice.uniform(.5, 1), speed(piece(f'soil_fall_{i % 5}'), dice.uniform(.72, 1.1))))
    parts += [(1.6 + i * .5, .5 - i * .1, piece(f'crumbs_{i}')) for i in range(4)]
    save('soil_pour', fade(even(tone(mix(4.4, *parts), 90, 5500), crest=13), .002, .7))
def ball_burst():
    # 볼풀 밑에서 무엇이 솟으며 공이 확 갈라진다.
    dice = rng(16)
    parts = [(dice.uniform(0, 1.) ** 2.2 * 1.6, dice.uniform(.3, 1.), speed(piece(f'ball_{i % 10}'), dice.uniform(.8, 1.25))) for i in range(80)]
    save('ball_burst', fade(even(mix(2.2, *parts, (0, .9, piece('fall_3')), (.05, .6, piece('cloth_1'))), crest=13), .001, .4))
def run_behind():
    # 뒤에서 뛰어온다. 멀 때는 먹먹하고 바로 뒤에서 뚝 멎는다.
    parts = []
    for i in range(11):
        u = i / 10
        parts.append((i * .29, .12 + .88 * u ** 1.6, tone(piece(f'step_concrete_{i % 10}'), 70, 700 + 4300 * u ** 2)))
        if u > .5: parts.append((i * .29 + .06, .35 * u, tone(piece(f'cloth_{i % 12}'), 200, 4000)))
    save('run_behind', fade(even(mix(3.5, *parts), crest=13), .002, .15))
def basin(): save('basin', bed(loop(tone(load(488748, 2.8, 7.4), 220, 5200), .6), LOUD), 3)
def basin_drain(): save('basin_drain', fade(even(flat(tone(clean(load(783805, 18, 32.5), 1.2), 90, 3500), 2.5), crest=14), .5, .8), 3)
def bed_pool(): save('bed_pool', bed(np.tanh(bed(loop(flat(tone(load(624436, 0, 30), 160, 3600), .5), 2.), -12))), 3)
def bed_sea(): save('bed_sea', bed(loop(tone(load(510236, 20, 56), 70, 4000), 4.)), 3)
def sparkler(): save('sparkler', bed(np.tanh(bed(loop(tone(load(102264, 14.5, 26), 900, 9000), 1.), -10))), 3)
def tambourine(): many('tambourine', strokes(tone(load(406992, 1.9), 2200, 11000), .3, 8, .2, 10), .002, .1, 14)
def alarm():
    # 미나세의 휴대폰 알람. 지어낸 네 마디. 오래된 전화기의 작은 스피커로 난다.
    notes = [(0, 7), (.22, 12), (.44, 16), (.88, 14), (1.32, 12), (1.54, 7), (1.98, 9), (2.42, 7)]
    x = np.zeros(int(3.3 * R))
    for when, n in notes:
        f = 523.25 * 2 ** (n / 12)
        y = fade(hit(.5, (f, .8, 7), (f * 2, .25, 12), (f * 3.98, .12, 30)), .003, .05)
        i = int(when * R); x[i:i + len(y)] += y
    save('alarm', bed(tone(np.tanh(x * 1.4), 700, 5000), -22))


def voice(line, sec, shape, seed=3, size=1.28, air=.03):
    """말 아닌 목소리. line 은 높이(Hz), shape 는 (때, 크기, 첫째 울림, 둘째 울림)."""
    n = int(sec * R); t = np.arange(n) / R; dice = rng(seed)
    f0 = np.interp(t, *zip(*line)) * (1 + .008 * np.interp(t, np.arange(0, sec + .05, .05), dice.normal(size=len(np.arange(0, sec + .05, .05)))))
    p = np.cumsum(f0 / R)
    src = sum(np.sin(2 * np.pi * k * p) / k ** 1.25 for k in range(1, 22))
    src += dice.normal(0, 1, n) * air * 4
    when, amp, f1, f2 = zip(*shape)
    out = np.zeros(n)
    N, H = 1024, 256; w = np.hanning(N + 1)[:N]
    src = np.pad(src, (N, N)); y = np.zeros(len(src)); f = np.fft.rfftfreq(N, 1 / R)
    for i in range(0, len(src) - N, H):
        now = (i - N / 2) / R
        g = .02 + 0 * f
        for c, b, a in ((np.interp(now, when, f1) * size, 110, 1.), (np.interp(now, when, f2) * size, 150, .55), (2750 * size, 260, .22)):
            g = g + a / np.sqrt(1 + ((f - c) / b) ** 2)
        y[i:i + N] += np.fft.irfft(np.fft.rfft(src[i:i + N] * w) * g) * w
    out = y[N:N + n] * np.interp(t, when, amp)
    return out


def tape(x):
    """녹음기에서 다시 나오는 소리. 높낮이가 조금 흔들리고 바닥에 쉬 하는 소리가 있다."""
    t = np.arange(len(x)) / R
    k = np.arange(len(x)) + .0006 * R * np.sin(2 * np.pi * 1.7 * t) + .00012 * R * np.sin(2 * np.pi * 9 * t)
    x = np.interp(k, np.arange(len(x)), x)
    x = np.tanh(tone(x, 380, 3000, 3) / np.abs(x).max() * 2.)
    return x + tone(rng(6).normal(0, 1, len(x)), 900, 4500) * .018


def laugh():
    x = clean(load(660407), 1.5)
    many('laugh', [tone(y, 220, 7000) for y in at(x, (.05, 1.35), (4.15, 5.1), (10.95, 12.6), (13.2, 14.4))], .02, .15)
def papa():
    # "아빠" 라고 부르는 듯한 두 마디. 앞뒤 숨과 덜컥 하는 단추 소리까지 늘 똑같아야 녹음인 줄 안다. 한 벌뿐이다.
    call = voice([(0, 290), (.22, 300), (.34, 330), (.5, 372), (.95, 300)], 1.05,
                 [(0, 0, 800, 1300), (.04, .7, 850, 1350), (.2, .75, 850, 1350), (.25, 0, 500, 1000), (.33, 0, 500, 1000), (.345, 1., 820, 1300), (.6, .9, 880, 1380), (.95, 0, 780, 1300), (1.05, 0, 780, 1300)])
    call = call / np.abs(call).max()
    breath = piece('breath_in_1'); breath = breath / np.abs(breath).max()
    x = mix(2.3, (.12, .22, speed(breath, 1.25)), (.5, 1., call), (1.7, .16, speed(breath, 1.35)))
    x = tape(x)
    click = tone(piece('tile_2'), 900, 5000); click = click / np.abs(click).max() * .3
    x = x + mix(2.3, (.0, 1., click), (2.12, 1., click))
    save('papa_tape', fade(even(x, crest=12), .002, .04))
def laugh_tape(): save('laugh_tape', fade(even(tape(np.concatenate([piece('laugh_2'), np.zeros(int(.25 * R)), piece('laugh_0')])), crest=12), .01, .1))
def pipe():
    # 지름 1m 콘크리트 관을 타고 올라온 소리. 관의 울림만 남고 말은 뭉개진다.
    n = int(3.2 * R); t = np.arange(n) / R
    room = rng(9).normal(0, 1, n) * np.exp(-t * 2.4) * np.clip(t * 9, 0, 1)
    for d, a in ((.0058, .75), (.0117, .5), (.031, .4)):
        k = int(d * R)
        for _ in range(2): room[k:] += room[:-k] * a
    for name, src in (('pipe_laugh', 'laugh_2'), ('pipe_papa', 'papa_tape')):
        x = np.pad(piece(src), (0, n))
        y = np.fft.irfft(np.fft.rfft(x, 2 * len(x)) * np.fft.rfft(room, 2 * len(x)))[:len(x)]
        save(name, fade(even(tone(y, 190, 1100, 2), crest=11), .02, 1.2))
    air = tone(rng(10).normal(0, 1, int(14 * R)), 90, 420)
    m = 2 * len(air)
    air = np.fft.irfft(np.fft.rfft(air, m) * np.fft.rfft(room, m))[n:len(air)]
    slow = 1 + .35 * np.sin(2 * np.pi * np.arange(len(air)) / len(air) * 2)
    save('bed_pipe', bed(loop(air * slow, 1.5)), 3)
def breath_near():
    # 바로 옆에서 자는 듯 쉬는 숨. 들숨, 쉼, 날숨이 한 벌이다.
    rows = []
    for k in range(3):
        a = tone(speed(piece(f'breath_in_{k}'), .42), 260, 2600); b = tone(speed(piece(f'breath_out_{k + 1}'), .36), 200, 1900)
        rows.append(mix(2.6, (.05, .55, fade(a, .25, .2)), (1.15, 1., fade(b, .15, .45))))
    many('breath_near', rows, .02, .3)
def bed_karaoke():
    # 노래방 반주. 지어낸 가락을 작은 방의 싸구려 스피커로 튼 소리. 사람 목소리는 없다.
    beat = 60 / 116
    chords = [(0, 4, 7), (-3, 0, 4), (5, 9, 12), (7, 11, 14)] * 3 + [(5, 9, 12), (7, 11, 14), (0, 4, 7), (0, 4, 7)]
    tune = [7, 9, 12, None, 12, 14, 12, 9, 4, 7, 9, None, 9, 7, 4, 2, 5, 9, 12, None, 14, 12, 9, 5, 7, 11, 14, None, 14, 16, 14, 11]
    total = len(chords) * 4 * beat
    x = np.zeros(int((total + 1) * R))
    def note(when, sec, f, a, k, slow=3.):
        u = np.arange(int(sec * R)) / R
        y = a * sum(np.sin(2 * np.pi * f * j * u) / j ** k for j in range(1, 7)) * np.minimum(1, u / .008) * np.exp(-u * slow) * np.minimum(1, (sec - u) / .03)
        i = int(when * R); x[i:i + len(y)] += y[:len(x) - i]
    for bar, tones in enumerate(chords):
        for b in range(4):
            when = (bar * 4 + b) * beat
            note(when, beat * .9, 130.81 * 2 ** ((tones[0] - 12 if b % 2 == 0 else tones[0] - 5) / 12), .5, 1.5, 4)
            for n in tones: note(when + beat / 2, beat * .4, 261.63 * 2 ** (n / 12), .13, 1.2, 5)
            c = tone(rng(b).normal(0, 1, int(.1 * R)), 1500, 6000) * np.exp(-np.arange(int(.1 * R)) / R * (28 if b % 2 else 90)) * (.7 if b % 2 else .35)
            i = int(when * R); x[i:i + len(c)] += c
        for h in range(8):
            n = tune[(bar * 8 + h) % len(tune)]
            if n is not None: note((bar * 8 + h) * beat / 2, beat * .48, 523.25 * 2 ** (n / 12), .28, 1.4, 2.5)
    x[:R] += x[int(total * R):int(total * R) + R]
    save('bed_karaoke', bed(np.tanh(tone(x[:int(total * R)], 140, 4200) * .9)), 3)


ALL = [step_concrete, step_wood, step_dirt, step_metal, step_water, step_leaves, step_soft, step_mat, cloth, cloth_soft, rub_leaves, rub_hard, fall, dig_in, dig_lift, dig_hand, soil_fall, crumbs, pat,
       tile, tile_lift, tile_break, wood_knock, wood_crack, creak, strain, door_slide, door_stuck, wade, plunge, drip, breath, ball, bed_woods, bed_room, bed_office, bed_lobby, bed_vend, bed_deep, bed_feast,
       trunk, slump, ice, knife, knock, breath_dead, roll_body, soil_pour, ball_burst, run_behind, basin, basin_drain, bed_pool, bed_sea, sparkler, tambourine, alarm, laugh, papa, laugh_tape, pipe, breath_near, bed_karaoke]
if __name__ == '__main__':
    asked = sys.argv[1:]
    for one in ALL:
        if not asked or one.__name__ in asked:
            one()
