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
