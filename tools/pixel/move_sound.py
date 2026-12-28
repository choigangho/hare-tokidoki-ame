"""움직임 시험장의 임시 효과음. 저장소에 있는 CC0 녹음(story/)을 겹치고 짧은 울림을 셈해서 보탠다. 다시: python3 tools/pixel/move_sound.py"""
import subprocess, wave
from pathlib import Path
import numpy as np
ROOT = Path(__file__).resolve().parents[2] / "game"; SRC = ROOT / "assets/audio/story"; OUT = ROOT / "pixel/move/sound"; R = 44100
rng = np.random.default_rng(4)


def rec(name, rate=1.):
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", str(SRC / f"{name}.ogg"), "-ac", "1", "-ar", str(int(R / rate)), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    a = np.frombuffer(raw, np.float32).copy(); hot = np.flatnonzero(np.abs(a) > .12 * np.abs(a).max()); a = a[max(0, hot[0] - 60):]
    return a / np.abs(a).max()


def t(s): return np.arange(int(R * s)) / R
def band(s, lo, hi):
    n = int(R * s); f = np.fft.rfftfreq(n, 1 / R); g = np.fft.rfft(rng.normal(size=n)) * np.exp(-(np.log(np.maximum(f, 1) / np.sqrt(lo * hi)) / np.log(hi / lo) * 2) ** 2); a = np.fft.irfft(g, n); return a / np.abs(a).max()
def thump(s, a, b, k): x = t(s); return np.sin(2 * np.pi * np.cumsum(b + (a - b) * np.exp(-x * 38)) / R) * np.exp(-x * k)
def mix(*parts):
    n = max(int(at * R) + len(a) for a, g, at in parts); o = np.zeros(n)
    for a, g, at in parts: i = int(at * R); o[i:i + len(a)] += a * g
    return o
def save(name, a, top=.85, soft=1.6):
    a = np.tanh(a / np.abs(a).max() * soft) / np.tanh(soft) * top; n = min(len(a), 700); a[-n:] *= np.linspace(1, 0, n)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((a * 32767).astype("<i2").tobytes())


OUT.mkdir(exist_ok=True)
x = t(.26); save("whoosh", band(.26, 500, 2600) * np.sin(np.pi * np.minimum(1, x / .26)) ** 2.4, .5, 1.)
x = t(.12); save("hit", mix((thump(.2, 190, 62, 22), 1., 0), (band(.12, 900, 5200) * np.exp(-x * 60), .75, 0), (rec("wood_knock_2", 1.2)[:R // 7], .5, 0), (rec("cloth_3")[:R // 6], .35, .004)))
x = t(.3); save("hit_big", mix((thump(.5, 210, 42, 9), 1.25, 0), (band(.3, 500, 4200) * np.exp(-x * 24), .8, 0), (rec("fall_1", .9)[:R // 2], .7, .0), (rec("wood_crack_1")[:R // 4], .35, .008)), .95, 2.2)
save("thud", mix((rec("fall_2"), .9, 0), (thump(.3, 120, 48, 14), .8, 0)), .7)
x = t(.9); save("slam", mix((thump(.9, 160, 34, 5), 1.3, 0), (band(.9, 120, 1400) * np.exp(-x * 7), .55, 0), (rec("tile_break", .85), .55, .01), (rec("fall_0", .8), .6, 0), (rec("crumbs_1"), .3, .16)), .95, 2.4)
x = t(1.1); ting = sum(np.sin(2 * np.pi * f * x) * np.exp(-x * k) * g for f, k, g in ((1865, 5, 1), (2793, 7, .6), (4410, 11, .4), (6120, 18, .25))); save("parry", mix((ting, .7, 0), (band(.05, 2500, 9000) * np.exp(-t(.05) * 90), .7, 0), (thump(.25, 260, 90, 18), .6, 0)), .7, 1.1)
x = t(.5); save("glint", sum(np.sin(2 * np.pi * f * x) * np.exp(-x * 13) for f in (3136, 4699)) * np.minimum(1, x * 90), .4, 1.)
save("clack", mix((rec("wood_knock_4", 1.35)[:R // 5], 1., 0), (rec("wood_knock_1", 1.6)[:R // 6], .8, .012)), .9)
save("jump", mix((rec("cloth_5"), .7, 0), (rec("step_concrete_2"), .8, 0)), .7)

# 스쿠터: 한 바퀴에 한 번 터지는 작은 엔진(되풀이), 바람, 바퀴 미끄러짐
def loop(a, n=6000): a = a.copy(); w = np.linspace(0, 1, n); a[:n] = a[:n] * w + a[-n:] * (1 - w); return a[:-n]
def beat(a, n, at): i = int(at * R); m = min(len(a), n - i); o = np.zeros(n); o[i:i + m] = a[:m]; o[:len(a) - m] += a[m:]; return o
n = int(R * 1.); x = t(.09); puff = [np.sin(2 * np.pi * np.cumsum(78 + 90 * np.exp(-x * 70)) / R) * np.exp(-x * 42) * g + band(.09, 180, 1500) * np.exp(-x * 60) * .5 * g for g in (1, .8, .93, .86)]
eng = sum(beat(puff[i % 4], n, i / 24 + (.0012 if i % 2 else 0)) for i in range(24)); eng += .1 * np.sin(2 * np.pi * 168 * np.arange(n) / R); np.random.seed(0)
def raw(name, a, top): a = a / np.abs(a).max() * top; w = wave.open(str(OUT / f"{name}.wav"), "wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((a * 32767).astype("<i2").tobytes()); w.close()
raw("engine", np.tanh(eng * 1.6), .8); raw("wind", loop(band(1.4, 160, 900)), .7); raw("skid", loop(band(1.2, 700, 2600) * (1 + .5 * np.sin(2 * np.pi * 31 * t(1.2)))), .6)
save("start", mix(*[(puff[i % 4], .5 + i * .06, .05 + sum(.11 * .9 ** k for k in range(i))) for i in range(12)], (rec("trunk_0", 1.6)[:R // 5], .5, 0)), .7)
x = t(.6); save("burst", mix((band(.6, 200, 2400) * np.exp(-x * 6) * np.minimum(1, x * 50), .8, 0), (thump(.4, 150, 60, 9), 1., 0)), .8)
save("scrape", band(.22, 1500, 6000) * np.exp(-t(.22) * 14), .5)

# 일상: 문방울, 편의점 소리(지어낸 가락), 계산대, 후루룩
def note(f, s, k): x = t(s); return (np.sin(2 * np.pi * f * x) + .35 * np.sin(2 * np.pi * f * 2.76 * x) * np.exp(-x * 6)) * np.exp(-x * k) * np.minimum(1, x * 200)
save("bell", mix((note(2350, .9, 6), .7, 0), (note(2790, .9, 7), .6, .09), (note(2350, .7, 8), .3, .2)), .5, 1.); save("chime", mix((note(784, .8, 5), 1, 0), (note(988, .8, 5), 1, .22), (note(659, 1.1, 4), 1, .44)), .5, 1.); save("beep", np.sin(2 * np.pi * 1980 * t(.09)), .4, 1.)
x = t(.75); save("slurp", band(.75, 900, 3800) * np.sin(np.pi * x / .75) ** .7 * (.55 + .45 * np.sin(2 * np.pi * (22 + 14 * x) * x)) * (1 + x), .5, 1.)
# 육수가 다리로 쏟아져 내려가는 소리
x = t(.8); save("pour", band(.8, 260, 1500) * np.sin(np.pi * x / .8) ** .5 * (.6 + .4 * np.sin(2 * np.pi * (9 + 12 * x) * x)) + .6 * np.sin(2 * np.pi * (70 + 60 * x) * x) * np.exp(-x * 3), .7, 1.)
