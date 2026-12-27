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


ALL = [step_concrete, step_wood, step_dirt, step_metal, step_water, step_leaves, step_soft, step_mat, cloth, cloth_soft, rub_leaves, rub_hard, fall, dig_in, dig_lift, dig_hand, soil_fall, crumbs, pat,
       tile, tile_lift, tile_break, wood_knock, wood_crack, creak, strain, door_slide, door_stuck, wade, plunge, drip, breath, ball, bed_woods, bed_room, bed_office, bed_lobby, bed_vend, bed_deep, bed_feast]
if __name__ == '__main__':
    asked = sys.argv[1:]
    for one in ALL:
        if not asked or one.__name__ in asked:
            one()
