#!/usr/bin/env python3
"""시작 화면(김 서린 창) 소리 — game/modules/story/ui/audio/. UI_v10.md 3-1b.

  title_rain.ogg   닫힌 지학실 창 안에서 듣는 비(60초 고리): 열린 창 큰비 녹음을 창유리 너머처럼 고음 깎고(3 kHz)
                   + 유리에 직접 떨어지는 빗방울(천창 녹음)을 조금. 원본 source/audio/raw/rain(CC0, CREDITS.md).
효과음(문지르기·뽀득·톡·물방울)은 사용자가 빼기로 함(2026-12-09). 녹음 섞기는 ffmpeg 로 풀고 다시 묶음.

    python3 tools/ui/make_title_audio.py
"""
import os, subprocess, wave
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
RAW = os.path.join(ROOT, "source/audio/raw/rain")
OUT = os.path.join(ROOT, "game/modules/story/ui/audio")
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


def main():
    os.makedirs(OUT, exist_ok=True)
    title_rain()
    for f in sorted(os.listdir(OUT)):
        print(f, os.path.getsize(os.path.join(OUT, f)))


if __name__ == "__main__":
    main()
