#!/usr/bin/env python3
"""흐느낌 한 덩이를 숨 틈에서 조각내고, 순서·틈·세기를 바꿔 길게 이어 붙임.

쓰임: python3 tools/voice/sob_weave.py 원본.wav 출력폴더 [--len 90] [--seed 7]
- 출력폴더/grains/sob_NN.wav : 조각(게임에서 무작위로 이어 틀 때 씀)
- 출력폴더/sob_weave_<len>s.wav : 시험 듣기용으로 이어 붙인 판
모두 48 kHz·16-bit·스테레오(원본 그대로). numpy 만 씀.
"""
import argparse
import random
import wave

import numpy as np

SR = 48000


def load(path):
    w = wave.open(path)
    assert w.getframerate() == SR and w.getsampwidth() == 2, "48 kHz 16-bit 만"
    ch = w.getnchannels()
    x = np.frombuffer(w.readframes(w.getnframes()), np.int16).reshape(-1, ch)
    x = x.astype(np.float32) / 32768
    if ch == 1:
        x = np.repeat(x, 2, axis=1)
    return x


def save(path, x):
    y = np.clip(x, -1, 1)
    y = (y * 32767).astype(np.int16)
    w = wave.open(path, "wb")
    w.setnchannels(2)
    w.setsampwidth(2)
    w.setframerate(SR)
    w.writeframes(y.tobytes())
    w.close()


def envelope_db(x, hop):
    m = x.mean(1)
    n = (len(m) - hop) // hop
    db = np.array([20 * np.log10(np.sqrt((m[i * hop:(i + 1) * hop] ** 2).mean()) + 1e-9) for i in range(n)])
    return np.convolve(db, np.ones(9) / 9, "same")


def cut_points(x, quiet_db=-52.0, min_len=0.9):
    """숨 틈(조용한 골)을 10 ms 단위로 찾아 자를 자리(초)를 돌려줌."""
    hop = SR // 100
    sm = envelope_db(x, hop)
    mins = [i for i in range(10, len(sm) - 10)
            if sm[i] == sm[i - 10:i + 11].min() and sm[i] < quiet_db]
    pts = [mins[0]] if mins else [0]
    for i in mins[1:]:
        if (i - pts[-1]) / 100 >= min_len:
            pts.append(i)
    end = len(sm) - 1
    if (end - pts[-1]) / 100 >= min_len * 0.6:
        pts.append(end)
    return [p / 100 for p in pts]


def fade(seg, ms=60):
    n = min(int(SR * ms / 1000), len(seg) // 4)
    r = np.linspace(0, 1, n, dtype=np.float32)[:, None]
    seg = seg.copy()
    seg[:n] *= r
    seg[-n:] *= r[::-1]
    return seg


def resample(seg, rate):
    """rate>1 이면 빨라지고 살짝 높아짐(±2% 안쪽만 씀)."""
    n = int(len(seg) / rate)
    t = np.linspace(0, len(seg) - 1, n)
    return np.stack([np.interp(t, np.arange(len(seg)), seg[:, c]) for c in range(2)], 1).astype(np.float32)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("src")
    ap.add_argument("out")
    ap.add_argument("--len", type=float, default=90.0)
    ap.add_argument("--seed", type=int, default=7)
    a = ap.parse_args()
    import os
    os.makedirs(os.path.join(a.out, "grains"), exist_ok=True)

    x = load(a.src)
    pts = cut_points(x)
    grains = []
    for s, e in zip(pts, pts[1:]):
        g = fade(x[int(s * SR):int(e * SR)])
        grains.append(g)
        save(os.path.join(a.out, "grains", f"sob_{len(grains):02d}.wav"), g)
    print("[voice] 자른 자리(초):", [round(p, 2) for p in pts], "→ 조각", len(grains))

    rng = random.Random(a.seed)
    out = [np.zeros((int(0.8 * SR), 2), np.float32)]
    total = 0.8
    recent = []
    order = [0]  # 첫 조각(가장 자연스러운 시작)으로 엶
    while total < a.len:
        if not order:
            pool = [i for i in range(len(grains)) if i not in recent[-3:]]
            order = [rng.choice(pool)]
        i = order.pop(0)
        recent.append(i)
        g = grains[i]
        g = resample(g, rng.uniform(0.98, 1.02))
        g = g * (10 ** (rng.uniform(-3.0, 1.0) / 20))
        out.append(g)
        total += len(g) / SR
        # 틈: 대개 짧게, 가끔 숨 참는 긴 정적
        gap = rng.uniform(1.8, 3.5) if rng.random() < 0.2 else rng.uniform(0.15, 0.9)
        out.append(np.zeros((int(gap * SR), 2), np.float32))
        total += gap
    y = np.concatenate(out)
    name = os.path.join(a.out, f"sob_weave_{int(a.len)}s.wav")
    save(name, y)
    print("[voice] 이어 붙임:", name, round(len(y) / SR, 1), "초, 순서", recent)


if __name__ == "__main__":
    main()
