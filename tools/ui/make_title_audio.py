#!/usr/bin/env python3
"""시작 화면(김 서린 창) 소리 — game10/ui/audio/. UI_v10.md 3-1b.

  title_rain.ogg   닫힌 지학실 창 안에서 듣는 비(60초 고리): 열린 창 큰비 녹음을 창유리 너머처럼 고음 깎고(3 kHz)
                   + 유리에 직접 떨어지는 빗방울(천창 녹음)을 조금. 원본 assets/audio/raw_v10/rain(CC0, CREDITS.md).
  wipe_loop.ogg    손바닥으로 젖은 유리 문지르기(고리 2초, 코드가 손 빠르기로 소리 크기)
  squeak_0..3.wav  손가락이 유리에 끌리는 뽀득 소리(글씨 쓸 때·고른 줄 덧쓸 때)
  tap.wav          손끝으로 유리를 톡(정하기)
  drip_0..2.wav    물줄기가 흐르기 시작할 때 작은 물소리
합성은 numpy 만(결정적). 녹음 섞기는 ffmpeg 로 풀고 다시 묶음.

    python3 tools/ui/make_title_audio.py
"""
import os, subprocess, wave
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
RAW = os.path.join(ROOT, "assets/audio/raw_v10/rain")
OUT = os.path.join(ROOT, "game10/ui/audio")
SR = 48000
RNG = np.random.default_rng(2026)


def load(path, sr=SR):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-ac", "2", "-ar", str(sr), "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, 2).astype(np.float64)


def _fir(x, h_of_f, sr=SR):
    """주파수 영역 필터(위상 0): h_of_f(주파수 Hz) → 크기."""
    n = len(x)
    N = 1 << int(np.ceil(np.log2(n)))
    X = np.fft.rfft(x, N, axis=0)
    f = np.fft.rfftfreq(N, 1 / sr)
    H = h_of_f(f)
    X *= H[:, None] if x.ndim > 1 else H
    return np.fft.irfft(X, N, axis=0)[:n]


def lowpass(x, fc, sr=SR, order=2):
    return _fir(x, lambda f: 1 / np.sqrt(1 + (f / fc) ** (2 * order)), sr)


def highpass(x, fc, sr=SR, order=1):
    return _fir(x, lambda f: 1 / np.sqrt(1 + (fc / np.maximum(f, 1e-3)) ** (2 * order)), sr)


def loop_xfade(x, n_out, xf):
    """x 를 n_out 길이 고리로: 끝 xf 샘플을 처음과 겹쳐 이음매 없이."""
    y = x[:n_out + xf].copy()
    t = np.linspace(0, 1, xf)[:, None]
    head = y[:xf] * np.sqrt(t) + y[n_out:n_out + xf] * np.sqrt(1 - t)
    y = y[:n_out]
    y[:xf] = head
    return y


def tile(x, n):
    r = int(np.ceil(n / len(x)))
    return np.concatenate([x] * r)[:n]


def write_wav(path, x, sr=SR):
    x = np.clip(x, -1, 1)
    if x.ndim == 1:
        x = x[:, None]
    d = (x * 32767).astype(np.int16)
    with wave.open(path, "wb") as w:
        w.setnchannels(d.shape[1]); w.setsampwidth(2); w.setframerate(sr); w.writeframes(d.tobytes())


def write_ogg(path, x, q=6):
    tmp = path + ".tmp.wav"
    write_wav(tmp, x)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", tmp, "-c:a", "libvorbis", "-q:a", str(q), path], check=True)
    os.remove(tmp)


def norm(x, peak=0.9):
    return x * (peak / max(np.abs(x).max(), 1e-9))


def env(n, a, d, sr=SR):
    t = np.arange(n) / sr
    return np.minimum(t / max(a, 1e-4), 1.0) * np.exp(-np.maximum(t - a, 0) / d)


# ───────────────────────── 비 ─────────────────────────
def title_rain():
    L = 60 * SR
    xf = 3 * SR
    heavy = load(os.path.join(RAW, "630424_heavy-hq.mp3"))        # 열린 창 큰비(78초)
    sky = load(os.path.join(RAW, "663947_skylight-hq.mp3"))       # 천창에 떨어지는 비(고리)
    light = load(os.path.join(RAW, "56306_light-hq.mp3"))         # 가는 비(26초)
    a = lowpass(heavy[5 * SR:5 * SR + L + xf], 2600, order=2)    # 닫힌 창 너머: 고음 깎음
    a = highpass(a, 90)
    b = tile(sky, L + xf)
    b = highpass(lowpass(b, 7000, order=1), 300)                   # 유리에 직접 닿는 톡톡
    c = lowpass(tile(light, L + xf), 4200, order=1)
    mix = 0.75 * norm(a) + 0.30 * norm(b) + 0.25 * norm(c)
    mix = loop_xfade(mix, L, xf)
    write_ogg(os.path.join(OUT, "title_rain.ogg"), norm(mix, 0.7), q=5)


# ───────────────────────── 유리 문지르기·뽀득·톡·물 ─────────────────────────
def wipe_loop():
    n = 2 * SR
    w = RNG.standard_normal((n + SR // 2, 2))
    w = highpass(lowpass(w, 1800, order=2), 220)                   # 손바닥 살갗이 젖은 유리를 쓰는 숨소리 같은 잡음
    t = np.arange(len(w)) / SR
    m = 0.75 + 0.25 * np.sin(2 * np.pi * 3.1 * t) * np.sin(2 * np.pi * 0.7 * t + 1)
    w *= m[:, None]
    # 아주 옅은 끽끽(끈적-미끄럼): 짧은 높은 음 몇 개
    for k in range(5):
        s = int(RNG.uniform(0, len(w) - SR // 5))
        ln = int(RNG.uniform(0.05, 0.14) * SR)
        f0 = RNG.uniform(1300, 2300)
        tt = np.arange(ln) / SR
        tone = np.sin(2 * np.pi * (f0 * tt + 60 * tt ** 2)) * np.sin(np.pi * tt / tt[-1]) ** 2 * 0.08
        w[s:s + ln] += tone[:, None]
    write_ogg(os.path.join(OUT, "wipe_loop.ogg"), norm(loop_xfade(w, n, SR // 2), 0.6), q=5)


def squeak(i):
    ln = int(RNG.uniform(0.16, 0.32) * SR)
    t = np.arange(ln) / SR
    f0 = RNG.uniform(780, 1250) * (1 + 0.08 * i)
    glide = RNG.uniform(-0.25, 0.35)
    f = f0 * (1 + glide * t / t[-1]) * (1 + 0.012 * np.sin(2 * np.pi * RNG.uniform(18, 30) * t))
    ph = 2 * np.pi * np.cumsum(f) / SR
    # 끈적-미끄럼 = 빠르게 떨리는 크기(50~90 Hz) + 배음
    stick = 0.6 + 0.4 * np.abs(np.sin(np.pi * RNG.uniform(45, 85) * t))
    y = (np.sin(ph) + 0.45 * np.sin(2 * ph + 0.3) + 0.22 * np.sin(3 * ph + 1.1) + 0.1 * np.sin(5 * ph)) * stick
    e = np.sin(np.pi * np.minimum(t / t[-1], 1.0)) ** 1.5
    y *= e
    y += 0.05 * highpass(RNG.standard_normal(ln), 1500) * e
    write_wav(os.path.join(OUT, "squeak_%d.wav" % i), norm(y, 0.5))


def tap():
    ln = int(0.45 * SR)
    t = np.arange(ln) / SR
    y = np.zeros(ln)
    for f, a, d in ((185, 1.0, 0.05), (410, 0.6, 0.04), (1130, 0.35, 0.022), (2650, 0.25, 0.012), (4200, 0.12, 0.006)):
        y += a * np.sin(2 * np.pi * f * t) * np.exp(-t / d)
    click = RNG.standard_normal(ln) * np.exp(-t / 0.0015) * 0.5
    y += lowpass(click, 5000, order=1)
    write_wav(os.path.join(OUT, "tap.wav"), norm(y * np.minimum(t / 0.0008, 1), 0.6))


def drip(i):
    ln = int(0.12 * SR)
    t = np.arange(ln) / SR
    f = np.linspace(RNG.uniform(1200, 1700), RNG.uniform(2600, 3600), ln)
    ph = 2 * np.pi * np.cumsum(f) / SR
    y = np.sin(ph) * env(ln, 0.002, 0.025)
    y += 0.3 * highpass(RNG.standard_normal(ln), 3000) * env(ln, 0.0005, 0.004)
    write_wav(os.path.join(OUT, "drip_%d.wav" % i), norm(y, 0.35))


def main():
    os.makedirs(OUT, exist_ok=True)
    title_rain()
    wipe_loop()
    for i in range(4): squeak(i)
    tap()
    for i in range(3): drip(i)
    for f in sorted(os.listdir(OUT)):
        print(f, os.path.getsize(os.path.join(OUT, f)))


if __name__ == "__main__":
    main()
