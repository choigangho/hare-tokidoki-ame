"""밤 운전 장면의 소리를 만든다. 녹음 없이 계산으로만 만들어 출처 표시가 필요 없다. 때는 Drive.gd 의 컷에 맞췄다.
    python3 tools/story/scenes/drive_sound.py"""
from pathlib import Path
import subprocess
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve
OUT = Path(__file__).resolve().parents[3] / 'game/story/scenes/drive/sound'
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
def save(name, x, peak):
    x = np.asarray(x) / np.abs(x).max() * peak
    n = min(700, len(x) // 8)
    x[:n] *= np.linspace(0, 1, n); x[-n:] *= np.linspace(1, 0, n)
    OUT.mkdir(parents=True, exist_ok=True)
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 's16le', '-ar', str(R), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '4', str(OUT / f'{name}.ogg')], input=(x * 32767).astype('<i2').tobytes(), check=True)

# 1. 젖은 산길을 올라와 곁을 스쳐 간다. 4.9초에 가장 가깝다.
L = 6.6
gap = np.hypot(13 * (t(L) - 4.95), 3.6)
near = 3.6 / gap
hiss = noise(L, 700, 7000) * near ** 1.25 + .7 * noise(L, 90, 600) * near
hum = engine(L, 2050 * (1 + .036 * -np.tanh((t(L) - 4.95) * 3))) * near * .8
save('pass', hiss + hum + .015 * noise(L, 60, 400), .75)
# 2. 차 안. 3.08초에 터널로 들어가고, 이어 친 자리마다 바퀴가 두 번 튄다.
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
save('cabin', inside(14.0, 3.08), .62)
# 3. 인도에 남아 듣는다. 차 소리가 굴 속으로 멀어지고 등의 웅 소리와 물방울만 남는다.
L = 5.5
far = 1 / (1 + (13 * t(L) + 5) / 9)
x = cave((noise(L, 90, 1800) + .5 * engine(L, 2050)) * far ** 1.2, 2.6, 1.3)
x += .020 * sum(a * np.sin(2 * np.pi * f * t(L)) for f, a in ((100, 1), (200, .5), (300, .25), (700, .06)))
for at, f in ((2.6, 1500), (3.5, 1180), (4.6, 1720)):
    drop = np.zeros(int(1.2 * R)); put(drop, 0, np.sin(2 * np.pi * f * t(.07) * (1 + 5 * t(.07))) * fall(.07, 60) * .10)
    put(x, at, cave(drop, 1.1, .8))
save('left', x, .70)
# 4. 차 뒤를 따라간다. 2.6초에 굴을 벗어나 소리가 훅 트인다.
L = 5.5
k = ramp(L, (0, 1), (2.45, 1), (2.75, 0), (L, 0))
base = noise(L, 60, 500) + .5 * noise(L, 500, 4000) + .7 * engine(L, 2050)
save('chase', k * cave(base, 1.8, 1.0) + (1 - k) * (.45 * base + .5 * noise(L, 1200, 7000)), .62)
# 5. 다시 차 안. 짐칸에서 무언가 한 번 구른다.
x = inside(5.0, 9.) * .8
save('dark', x, .42)
x = np.zeros(int(1.2 * R))
for at, a in ((0, 1.), (.17, .42), (.52, .18)):
    put(x, at, a * (np.sin(2 * np.pi * 64 * t(.35)) * fall(.35, 15) + .5 * band(rng.normal(0, 1, int(.35 * R)), 70, 420) * fall(.35, 22)))
save('trunk', x, .85)
# 6. 갓길에 선다: 다가오는 바퀴, 자갈, 손잡이, 시동을 끈 뒤 식는 쇠
L = 11.5
speed = np.clip(1 - t(L) / 5.6, 0, 1)
x = noise(L, 500, 5000) * speed ** 1.4 * ramp(L, (0, .16), (4, .6), (5.6, .5), (L, .5))
idle = engine(L, ramp(L, (0, 1900), (4.5, 850), (7.05, 830), (7.35, 200), (L, 200)))
x += .42 * idle * ramp(L, (0, .25), (4.5, .9), (7.05, .9), (7.35, 0), (L, 0))
grit = np.zeros(int(L * R))
for at in np.sort(rng.uniform(2.3, 5.65, 520)):
    a = rng.uniform(.05, .5) * (.35 + .65 * np.clip(1 - at / 5.8, 0, 1) * 1.6)
    put(grit, at, band(rng.normal(0, 1, int(.02 * R)), rng.uniform(500, 1500), rng.uniform(2600, 7000)) * fall(.02, 220) * a)
x += grit * .9
for i in range(6):
    put(x, 6.15 + i * .055, band(rng.normal(0, 1, int(.03 * R)), 900, 5200) * fall(.03, 170) * .5)
put(x, 7.05, np.sin(2 * np.pi * 95 * t(.2)) * fall(.2, 25) * .4)
for at, f in ((8.1, 2900), (8.75, 3400), (9.7, 2700), (10.9, 3150)):
    put(x, at, np.sin(2 * np.pi * f * t(.05)) * fall(.05, 120) * .07)
x += .030 * noise(L, 60, 500) * (.6 + .6 * slow(L, .5, 8))
save('stop', x, .66)
print('소리', len(list(OUT.glob('*.ogg'))), '개')
