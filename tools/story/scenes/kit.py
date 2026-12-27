"""장면 소리를 계산으로 만들 때 함께 쓰는 손. 녹음 없이 만들어 출처 표시가 필요 없다."""
from pathlib import Path
import subprocess
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve
SCENES = Path(__file__).resolve().parents[3] / 'game/story/scenes'
R = 44100
rng = np.random.default_rng(21)

def t(sec): return np.arange(int(sec * R)) / R
def band(x, low, high, order=2): return sosfilt(butter(order, [low, high], 'band', fs=R, output='sos'), x)
def noise(sec, low, high, order=2):
    x = band(rng.normal(0, 1, int(sec * R)), low, high, order)
    return x / x.std() * .25
def slow(sec, hz, seed):
    k = np.random.default_rng(seed).uniform(0, 1, int(sec * hz) + 3)
    return np.interp(t(sec) * hz, np.arange(len(k)), k)
def fall(sec, rate): return np.exp(-t(sec) * rate) * np.clip(t(sec) / .002, 0, 1)
def ramp(sec, *keys): return np.interp(t(sec), [k[0] for k in keys], [k[1] for k in keys])
def put(x, at, y):
    i = int(at * R); n = min(len(y), len(x) - i)
    x[i:i + n] += y[:n]
def cave(x, sec, wet):
    # 콘크리트 굴의 긴 울림
    room = band(rng.normal(0, 1, int(sec * R)), 90, 2600) * np.exp(-t(sec) * 6.9 / sec)
    room /= np.sqrt((room ** 2).sum())
    return x + wet * fftconvolve(x, room)[:len(x)]
def engine(sec, rpm):
    # 네 기통: 회전의 두 배가 기본음
    f = np.asarray(rpm) / 60 * 2 * np.ones(int(sec * R))
    p = 2 * np.pi * np.cumsum(f * (1 + .006 * (slow(sec, 9, 3) - .5))) / R
    return sum(a * np.sin(k * p + k) for k, a in ((.5, .20), (1, .5), (1.5, .16), (2, .30), (3, .13), (4, .07), (6, .03)))
def save(scene, name, x, peak):
    out = SCENES / scene / 'sound'
    x = np.asarray(x) / np.abs(x).max() * peak
    n = min(700, len(x) // 8)
    x[:n] *= np.linspace(0, 1, n); x[-n:] *= np.linspace(1, 0, n)
    out.mkdir(parents=True, exist_ok=True)
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 's16le', '-ar', str(R), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '4', str(out / f'{name}.ogg')], input=(x * 32767).astype('<i2').tobytes(), check=True)
# 녹음에서 자른 소리(tools/story/sound)와 같은 크기로 다듬는다. low 아래는 깎고 가장 큰 자리를 loud dB 로 맞춘다.
def keep(scene, name, x, low, loud, crest=11.):
    import sys
    sys.path.insert(0, str(SCENES.parents[2] / 'tools/story/sound'))
    import make
    n = len(x)
    make.OUT = SCENES / scene / 'sound'
    make.save(name, make.fade(make.even(make.tone(np.asarray(x), low, 0, 3), loud, crest), .004, .02), 3)
    make.OUT = make.AUDIO / 'story'
def recorded(name):
    import sys
    sys.path.insert(0, str(SCENES.parents[2] / 'tools/story/sound'))
    import make
    return make.piece(name)
# 달리는 차 안. enter 초에 굴로 들어가고, 이어 친 자리마다 바퀴가 두 번 튄다.
def inside(sec, enter):
    k = ramp(sec, (0, 0), (max(enter - .08, 0), 0), (enter + .12, 1), (sec, 1)) if enter < sec else np.zeros(int(sec * R))
    x = noise(sec, 40, 220) * (.9 + .3 * slow(sec, 2, 5)) + .22 * noise(sec, 220, 1100) + .42 * engine(sec, 2050)
    x += k * (cave(noise(sec, 120, 900), 1.4, .8) * .5 + .10 * noise(sec, 900, 3500))
    knock = lambda a: np.sin(2 * np.pi * 58 * t(.16)) * fall(.16, 32) * a + band(rng.normal(0, 1, int(.16 * R)), 90, 700) * fall(.16, 60) * a * .5
    at = enter
    first = True
    while at < sec - .4:
        for d in (0, .20):
            put(x, at + d, knock(1.5 if first else .40))
        first = False
        at += 10.5 / 13
    return x
# 라디오에서 나오는 노래. 여기서 지은 느린 단조 가락이고 첫날 밤, 가는 길, 노래방에서 되풀이된다. from_ 초부터 sec 초
NOTE = lambda n: 440 * 2 ** ((n - 69) / 12)
TUNE = ((69, 3), (72, 1), (71, 2), (69, 3), (64, 3), (67, 1), (69, 2), (71, 1), (72, 1), (71, 1), (69, 3), (0, 3),
        (69, 3), (72, 1), (76, 2), (74, 3), (72, 2), (71, 1), (69, 2), (67, 1), (64, 3), (67, 1), (69, 5),
        (76, 3), (77, 1), (76, 2), (74, 3), (69, 3), (74, 3), (76, 1), (74, 2), (72, 3), (0, 3),
        (71, 2), (72, 1), (74, 2), (71, 1), (72, 2), (69, 1), (64, 3), (71, 2), (68, 1), (69, 6))
CHORDS = ((45, 60, 64), (45, 60, 64), (43, 59, 62), (45, 60, 64), (45, 60, 64), (50, 62, 65), (40, 56, 59), (45, 60, 64),
          (41, 60, 65), (50, 62, 65), (43, 59, 62), (48, 60, 64), (43, 59, 62), (45, 60, 64), (40, 56, 59), (45, 60, 64))
def song(from_, sec):
    beat = .40
    whole = sum(b for _, b in TUNE) * beat
    x = np.zeros(int((whole + 3) * R))
    at = 0.
    for n, b in TUNE:
        if n:
            long = b * beat + .12
            f = NOTE(n) * (1 + .007 * np.sin(2 * np.pi * 5.4 * t(long)) * np.clip((t(long) - .18) / .3, 0, 1)) * (1 - .035 * np.exp(-t(long) * 26))
            p = 2 * np.pi * np.cumsum(f) / R
            env = np.clip(t(long) / .05, 0, 1) * np.clip((long - t(long)) / .14, 0, 1) * (1 - .25 * t(long) / long)
            put(x, at, env * sum(a * np.sin(k * p) for k, a in ((1, .5), (2, .28), (3, .20), (4, .08), (5, .06))) * .55)
        at += b * beat
    pluck = lambda n, a, rate: a * sum(np.sin(2 * np.pi * NOTE(n) * k * t(.9)) / k ** 1.3 for k in (1, 2, 3, 4)) * fall(.9, rate)
    bars = int(whole / (beat * 6)) + 1
    for i in range(bars):
        root, a, b = CHORDS[i % len(CHORDS)]
        s = i * beat * 6
        for k, n, v in ((0, root, .34), (1, a, .12), (2, b, .12), (3, root + 7, .24), (4, a, .12), (5, b, .12)):
            put(x, s + k * beat, pluck(n, v, 5 if n < 55 else 7))
    whole = int(bars * beat * 6 * R)
    x = np.concatenate([x, np.zeros(max(0, whole - len(x)))])[:whole]
    i = int(from_ * R) % whole
    return np.resize(np.roll(x, -i), int(sec * R)) / np.abs(x).max()
# 자동차 라디오의 좁은 소리. noisy 는 잡음에 묻힌 정도(0~1, 배열이어도 된다)
def radio(from_, sec, noisy=0.):
    x = np.tanh(band(song(from_, sec), 320, 3000) * 2.2)
    n = np.asarray(noisy) * np.ones(int(sec * R))
    crackle = noise(sec, 900, 6000) * (.6 + 1.2 * slow(sec, 23, 6) * slow(sec, 3, 9))
    return x * (1 - n) ** 1.5 * .55 + crackle * np.minimum(n * 1.6, 1) * .8 + .02 * noise(sec, 900, 6000)
