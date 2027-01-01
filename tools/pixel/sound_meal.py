"""먹고 돈 놓는 소리(Meal.gd). 녹음이 아니라 셈으로 만든다: 물소리는 크고 작은 공기방울이 우는 소리를 모은 것이고, 동전은 어긋난 배음 몇 개, 나무는 아주 짧은 울림이다.
    python3 tools/pixel/sound_meal.py      game/pixel/sound/ 에 넣는다. 가장 큰 자리는 다른 소리와 같이 -20dBFS"""
import subprocess
from pathlib import Path
import numpy as np

SR = 44100; OUT = Path(__file__).parents[2] / "game/pixel/sound"; R = np.random.default_rng(88)


def band(x, a, b):
    """a~b Hz 만 남긴다"""
    f = np.fft.rfftfreq(len(x), 1 / SR) + 1e-6; return np.fft.irfft(np.fft.rfft(x) / np.sqrt(1 + (a / f) ** 4) / np.sqrt(1 + (f / b) ** 4), len(x))


noise = lambda s: R.standard_normal(int(s * SR))


def add(x, t, y, g=1.): i = int(t * SR); n = min(len(y), len(x) - i); x[i:i + n] += y[:n] * g


def bubble(f, d, rise=.3):
    """공기방울 하나. 겉으로 떠오르며 음이 오른다"""
    t = np.arange(int(d * 6 * SR)) / SR; return np.sin(2 * np.pi * f * (t + rise * t * t / (2 * d))) * np.exp(-t / d) * np.minimum(1, t / .0012)


def drops(x, t0, t1, n, lo, hi, g=1.):
    for _ in range(n): f = np.exp(R.uniform(np.log(lo), np.log(hi))); add(x, R.uniform(t0, t1), bubble(f, R.uniform(4, 9) / f * (1 + f / 2500), R.uniform(.05, .5)), g * R.uniform(.2, 1) * (lo / f) ** .55)


def tail(x, a=.002, b=.03): n = len(x); t = np.arange(n) / SR; return x * np.minimum(1, t / a) * np.minimum(1, (n / SR - t) / b)


def coin(k):
    x = np.zeros(int(.75 * SR)); base = (4150, 4620, 3880)[k]
    for j, (t, g) in enumerate(((0, 1), (.055 + .012 * k, .34), (.098 + .02 * k, .2), (.130 + .022 * k, .13), (.154 + .024 * k, .08))):      # 떨어져 몇 번 튀고 잦아든다
        for m, q, d in ((1, 1, .085), (1.58, .7, .055), (2.24, .55, .038), (2.92, .35, .024)): u = np.arange(int(.5 * SR)) / SR; add(x, t, np.sin(2 * np.pi * base * m * (1 + .003 * j) * u + R.uniform(0, 6)) * np.exp(-u / d), g * q)
        add(x, t, band(noise(.02), 300, 1400) * np.exp(-np.arange(int(.02 * SR)) / SR / .005), g * 1.1)      # 고무 접시에 닿는 둔한 소리
    return x


def snap(k):
    x = np.zeros(int(.22 * SR)); add(x, 0, band(noise(.05), 1500, 9000) * np.exp(-np.arange(int(.05 * SR)) / SR / .004), .5)
    for f, d in ((1180 + 90 * k, .016), (2350 + 130 * k, .010), (3900, .006)): u = np.arange(int(.15 * SR)) / SR; add(x, .0008, np.sin(2 * np.pi * f * u) * np.exp(-u / d), 1.)
    add(x, .045, band(noise(.03), 900, 3500) * np.exp(-np.arange(int(.03 * SR)) / SR / .006), .12); return x


def plop(k): x = np.zeros(int(.42 * SR)); add(x, .0, band(noise(.05), 400, 3000) * np.exp(-np.arange(int(.05 * SR)) / SR / .012), .10); add(x, .012, bubble(330 + 55 * k, .030, .9), 1.); drops(x, .03, .22, 14, 600, 2600, .35); return x


def dip(k): x = np.zeros(int(.34 * SR)); drops(x, 0, .18, 18, 700, 3200, .7); add(x, .01, bubble(620 + 80 * k, .016, .6), .5); return x


def pour(k):
    x = np.zeros(int(1.05 * SR)); drops(x, .0, .80, 420, 420, 3600, .55); n = band(noise(1.05), 700, 5200) * .05; u = np.arange(len(n)) / SR; return x + n * np.clip(u / .05, 0, 1) * np.clip((.9 - u) / .2, 0, 1)


def gulp(k):
    """목으로 넘어가는 소리. 낮은 방울 둘과 막힌 숨"""
    x = np.zeros(int(.42 * SR)); add(x, .02, bubble(190 + 22 * k, .034, 1.3), 1.); add(x, .135 + .012 * k, bubble(300 + 30 * k, .022, .8), .55); add(x, 0, band(noise(.3), 120, 900) * np.hanning(int(.3 * SR)), .12); drops(x, .05, .2, 5, 500, 1100, .16); return x


def bite(k): x = np.zeros(int(.36 * SR)); [add(x, t + R.uniform(0, .008), band(noise(.045), 250, 1900) * np.hanning(int(.045 * SR)), g) for t, g in ((0, 1), (.03, .6), (.17, .7), (.2, .4))]; return x


if __name__ == "__main__":
    for make, n in ((coin, 3), (snap, 2), (plop, 3), (dip, 3), (pour, 2), (gulp, 3), (bite, 3)):
        for k in range(n):
            x = tail(make(k)); x *= 10 ** (-20 / 20) / np.abs(x).max()
            subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", str(OUT / f"{make.__name__}_{k}.ogg")], input=x.astype("f4").tobytes(), check=True)
    print("소리 19벌")
