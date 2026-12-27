"""밤 주차장 장면의 소리를 만든다. 녹음 없이 계산으로만 만들어 출처 표시가 필요 없다.
    python3 tools/story/scenes/parking_sound.py"""
from pathlib import Path
import subprocess
import numpy as np
from scipy.signal import butter, sosfilt
OUT = Path(__file__).resolve().parents[3] / 'game/story/scenes/parking/sound'
R = 44100
rng = np.random.default_rng(12)

def noise(sec, low, high, order=2):
    x = rng.normal(0, 1, int(sec * R))
    x = sosfilt(butter(order, [low, high], 'band', fs=R, output='sos'), x)
    return x / np.abs(x).max()

def t(sec): return np.arange(int(sec * R)) / R
def fall(sec, rate, rise=.002): return np.exp(-t(sec) * rate) * np.clip(t(sec) / rise, 0, 1)
def slow(sec, hz, seed):
    k = np.random.default_rng(seed).uniform(0, 1, int(sec * hz) + 3)
    return np.interp(t(sec) * hz, np.arange(len(k)), k)

def save(name, x, peak=.8):
    x = np.asarray(x) / np.abs(x).max() * peak
    n = min(400, len(x) // 8)
    x[:n] *= np.linspace(0, 1, n); x[-n:] *= np.linspace(1, 0, n)
    OUT.mkdir(parents=True, exist_ok=True)
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 's16le', '-ar', str(R), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '4', str(OUT / f'{name}.ogg')], input=(x * 32767).astype('<i2').tobytes(), check=True)

def mix(sec, *parts):
    out = np.zeros(int(sec * R))
    for at, x in parts:
        i = int(at * R); n = min(len(x), len(out) - i)
        out[i:i + n] += x[:n]
    return out

L = 59.
# 먼 도시의 낮은 울림, 가끔 떨어지는 물방울
night = noise(L, 35, 160) * (.6 + .4 * slow(L, .3, 1)) + .16 * noise(L, 300, 1400) * (.4 + .6 * slow(L, .2, 2))
drops = []
for at in np.sort(rng.uniform(.5, L - 1, 46)):
    f = rng.uniform(900, 2300)
    drops.append((at, np.sin(2 * np.pi * f * t(.09) * (1 + .6 * t(.09) / .09)) * fall(.09, 60) * rng.uniform(.02, .10)))
save('night', night * .5 + mix(L, *drops), .7)
# 자판기: 60Hz 의 배음과 압축기
x = sum(a * np.sin(2 * np.pi * f * t(L) + p) for f, a, p in ((60, .5, 0), (120, 1, 1), (180, .28, 2), (240, .4, .5), (360, .16, 1), (480, .10, 2), (1080, .02, 0)))
save('hum', x * (.9 + .1 * slow(L, 3, 4)) + .25 * noise(L, 200, 900), .6)
beep = lambda f: (np.sin(2 * np.pi * f * t(.055)) + .3 * np.sin(6 * np.pi * f * t(.055))) * fall(.055, 14, .003)
clunk = noise(.09, 180, 2200) * fall(.09, 60) + .7 * np.sin(2 * np.pi * 140 * t(.09)) * fall(.09, 45)
save('unlock', mix(.8, (.0, clunk * .8), (.03, beep(2350) * .35), (.40, beep(2350) * .35)), .7)
def rub(sec, many, low, high, seed):
    r = np.random.default_rng(seed)
    env = sum(np.exp(-((t(sec) - r.uniform(.05, sec - .1)) / r.uniform(.02, .07)) ** 2) * r.uniform(.3, 1) for _ in range(many))
    return noise(sec, low, high) * env
save('cloth', rub(.75, 7, 500, 5200, 3), .6)
save('paper', rub(.6, 9, 2200, 9500, 5) + .5 * mix(.6, *[(a, noise(.012, 2500, 9000) * fall(.012, 300)) for a in (.08, .17, .21, .36)]), .4)
save('shove', mix(.6, (.0, rub(.5, 5, 400, 4200, 7) * .5), (.05, np.sin(2 * np.pi * 95 * t(.2) * (1 - .4 * t(.2))) * fall(.2, 22) + .5 * noise(.2, 120, 900) * fall(.2, 40))), .9)
save('fall', mix(1., (.0, np.sin(2 * np.pi * 62 * t(.4)) * fall(.4, 13) + .6 * noise(.4, 60, 700) * fall(.4, 18)), (.16, .5 * noise(.35, 90, 1100) * fall(.35, 20)), (.05, .35 * rub(.6, 5, 400, 4000, 9))), .95)
# 머리가 콘크리트에 닿는 짧고 마른 소리
save('skull', mix(.5, (.0, np.sin(2 * np.pi * 420 * t(.12) * (1 - 1.2 * t(.12))) * fall(.12, 55, .0006)), (.0, .8 * noise(.05, 900, 5200) * fall(.05, 170, .0004)), (.004, .9 * np.sin(2 * np.pi * 110 * t(.25)) * fall(.25, 26))), .95)
save('latch', mix(.7, (.0, noise(.03, 1200, 7000) * fall(.03, 180)), (.05, clunk), (.16, .25 * noise(.5, 250, 1400) * np.sin(np.pi * t(.5) / .5) ** 2)), .8)
drag = noise(4.1, 220, 3000) * (.35 + .65 * np.clip(np.sin(2 * np.pi * .75 * t(4.1) - 1.) + .2, 0, 1)) * (.7 + .5 * slow(4.1, 24, 6)) + .3 * noise(4.1, 60, 300)
save('drag', drag, .7)
save('lid', mix(1.1, (.0, np.sin(2 * np.pi * 72 * t(.5)) * fall(.5, 11)), (.0, .8 * noise(.3, 90, 1600) * fall(.3, 24)), (.012, .5 * noise(.05, 1500, 7000) * fall(.05, 120)), (.03, .22 * np.sin(2 * np.pi * 310 * t(.5)) * fall(.5, 14))), .98)
print('소리', len(list(OUT.glob('*.ogg'))), '개')
