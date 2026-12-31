#!/usr/bin/env python3
"""우리만의 비교선. b(지금)의 끝이 불규칙한 도트로 부서져 a(예전) 쪽으로 흩어진다.

    from wipe import scatter
    그림 = scatter(a, b, p)

- 두 그림과 진행 값 p(0 은 전부 a, 1 은 전부 b)만 넣으면 된다. 영상은 장마다 a, b 를 바꿔 넣는다.
- dot 은 화면 속 그림의 점 굵기. 0 이면 폭에서 정한다(960 에 3). 실사는 1~2 가 어울린다.

확인 영상: python3 tools/film/wipe.py 전.png 후.png 나올.mp4
"""
import subprocess
import sys

import numpy as np
from PIL import Image


def smooth(x):
    x = np.clip(x, 0, 1)
    return x * x * (3 - 2 * x)


def rnd(*k):
    """정수 자리마다 늘 같은 0~1 값."""
    h = np.uint32(2166136261)
    with np.errstate(over="ignore"):
        for i in k:
            h = (h ^ np.asarray(i).astype(np.int64).astype(np.uint32)) * np.uint32(16777619)
            h = (h ^ (h >> np.uint32(15))) * np.uint32(2246822519)
        h ^= h >> np.uint32(13)
    return h / 4294967296.0


class Dots:
    """점 격자에서 그린 뒤 점 굵기만큼 키워 그림에 얹는다."""

    def __init__(self, a, dot):
        self.h, self.w = a.shape[:2]
        self.dot = dot or max(1, round(self.w / 320))
        self.gw = -(-self.w // self.dot)
        self.gh = -(-self.h // self.dot)
        self.y, self.x = np.mgrid[0:self.gh, 0:self.gw].astype(np.float32)
        self.ink = np.zeros((self.gh, self.gw, 3), np.float32)
        self.alpha = np.zeros((self.gh, self.gw), np.float32)

    def put(self, where, color, alpha=1.0):
        k = np.broadcast_to(np.asarray(alpha, np.float32), where.shape)[where]
        old = self.alpha[where]
        new = k + old * (1 - k)
        c = np.broadcast_to(np.asarray(color, np.float32), where.shape + (3,))[where]
        self.ink[where] = (c * k[:, None] + self.ink[where] * (old * (1 - k))[:, None]) / np.maximum(new, 1e-4)[:, None]
        self.alpha[where] = new

    def spot(self, x, y, color, alpha=1.0):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < self.gw and 0 <= y < self.gh:
            m = np.zeros((self.gh, self.gw), bool)
            m[y, x] = True
            self.put(m, color, alpha)

    def big(self, g):
        return g.repeat(self.dot, 0).repeat(self.dot, 1)[:self.h, :self.w]

    def join(self, a, b, side):
        out = np.where(self.big(side)[..., None], b, a).astype(np.float32)
        k = self.big(self.alpha)[..., None]
        return np.clip(out * (1 - k) + self.big(self.ink) * k, 0, 255).astype(np.uint8)


def play(make, keys, seconds, fps, out, a, b, **more):
    """keys: (초, p) 목록. 사이는 부드럽게 잇는다."""
    h, w = a.shape[:2]
    pipe = subprocess.Popen(
        ["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{w}x{h}", "-r", str(fps),
         "-i", "-", "-c:v", "libx264", "-crf", "15", "-preset", "slow", "-pix_fmt", "yuv420p", "-movflags", "+faststart", out],
        stdin=subprocess.PIPE)

    def at(t):
        for (t0, p0), (t1, p1) in zip(keys, keys[1:]):
            if t <= t1:
                return p0 + (p1 - p0) * float(smooth((t - t0) / (t1 - t0)))
        return keys[-1][1]

    for i in range(round(seconds * fps)):
        t = i / fps
        v = (at(t + 0.05) - at(max(0, t - 0.05))) / 0.1
        extra = {k: f(t) for k, f in more.items()}
        pipe.stdin.write(make(a, b, at(t), t, v, **extra).tobytes())
    pipe.stdin.close()
    if pipe.wait():
        raise SystemExit("영상을 만들지 못했습니다")




def mosaic(img, g, n, slip=0):
    """그림을 n 도트짜리 한 색 점으로 뭉갠다. slip 은 줄마다 어긋나는 양."""
    row = (g.y // n).astype(int)
    col = ((g.x + slip) // n).astype(int)
    key = row * (col.max() + 1) + col
    if not hasattr(g, "small"):
        g.small = {}
    if id(img) not in g.small:                                   # 도트 하나의 평균색부터
        pad = np.pad(img, ((0, g.gh * g.dot - g.h), (0, g.gw * g.dot - g.w), (0, 0)), "edge")
        g.small[id(img)] = pad.reshape(g.gh, g.dot, g.gw, g.dot, 3).mean((1, 3))
    low = g.small[id(img)]
    many = np.maximum(np.bincount(key.ravel()), 1)
    return np.stack([(np.bincount(key.ravel(), low[..., c].ravel()) / many)[key] for c in range(3)], -1)


def scatter(a, b, p, t=0.0, v=0.0, dot=0, wide=0.15, sizes=(4, 3, 2, 1), dense=0.45, light=None, lean=0.30,
            flat=True, melt=0.0):
    """b 의 끝이 크고 작은 도트로 부서져 a 쪽으로 불규칙하게 흩어진다. 선은 긋지 않는다.

    b 쪽은 온전하고, 점은 멀어질수록 작아지고 드문드문해지며 몇 개는 멀리 떨어져 나간다.
    wide 흩어지는 거리(폭의 비율), sizes 점의 크기들(도트 단위), dense 빽빽함.
    light 는 경계 둘레의 은은한 빛. 비워 두면 두 그림이 비슷할수록 켜고, 전혀 다르면 끈다.
    flat 은 점 하나를 한 색으로, melt 는 경계 가까이의 두 그림도 도트로 푸는 너비(폭의 비율).
    """
    if p <= 0 or p >= 1:
        return (a if p <= 0 else b).copy()
    g = Dots(a, dot)
    if light is None:
        gap = np.abs(a[::8, ::8].astype(np.float32) - b[::8, ::8]).mean()
        light = 0.5 * float(np.clip((45 - gap) / 25, 0, 1))
    far = wide * 2.6
    tall = lean * g.gh / g.gw
    line = -far + p * (1 + tall + far + 0.03)
    dist = lambda x, y: (x + y * lean) / g.gw - line             # + 는 예전 쪽으로 떨어진 거리
    side = np.zeros((g.gh, g.gw), bool)
    top = max(sizes)
    chip = np.zeros((g.gh, g.gw, 3), np.float32)
    chips = np.zeros((g.gh, g.gw), bool)
    for n in sizes:
        row = np.floor(g.y / n)
        slip = np.floor(rnd(row, n, 21) * n)                     # 줄마다 어긋나 바둑판처럼 보이지 않는다
        col = np.floor((g.x + slip) / n)
        d = dist(col * n - slip + n / 2, row * n + n / 2)        # 점 하나는 통째로 한 그림
        reach = wide * (0.30 + 0.45 * (1 - (n - 1) / top))       # 큰 점은 가까이, 작은 점은 멀리
        new = (rnd(col, row, n, 5) < dense * np.exp(-np.maximum(d, 0) / reach * 1.6) * (d < wide * 2.5)) & (d > 0)
        side |= new | (d <= 0)
        if flat and n > 1:
            fresh = new & ~chips
            chip[fresh] = mosaic(b, g, n, slip)[fresh]
            chips |= fresh
    chips &= side
    u = dist(g.x, g.y)
    lit = lambda r: np.floor(np.clip(1 - np.abs(u) / r, 0, 1) ** 1.3 * 8) / 8 * light
    W = g.big(np.where(u > 0, light * 0.9, lit(wide * 1.3)) * side)[..., None]
    D = g.big(lit(wide * 1.7) * ~side)[..., None]
    if melt:
        for n, k in ((2, 1.0), (3, 0.62), (5, 0.30)):            # 경계로 갈수록 굵은 점으로 풀린다
            m = g.big(np.abs(dist(g.x // n * n + n / 2, g.y // n * n + n / 2)) < melt * k)[..., None]
            a = np.where(m, g.big(mosaic(a, g, n)), a)
            b = np.where(m, g.big(mosaic(b, g, n)), b)
    if flat:
        b = np.where(g.big(chips)[..., None], g.big(chip), b)
    b2 = b * (1 + W * [0.20, 0.13, 0.0]) + W * [30, 20, 5]
    over = b2.max(-1, keepdims=True)
    b2 = np.where((over > 235) & (W > 0), b2 * (235 + (over - 235) * 0.35) / np.maximum(over, 1), b2)
    return g.join(a * (1 - D * [0.38, 0.32, 0.22]), b2, side)


KEYS = [(0, 0), (.4, 0), (1.8, .64), (2.5, .64), (3.5, .36), (4.1, .36), (5.2, 1), (5.6, 1)]

if __name__ == "__main__":
    before, after, out = sys.argv[1:4]
    a, b = (np.asarray(Image.open(f).convert("RGB")) for f in (before, after))
    play(scatter, KEYS, KEYS[-1][0], 30, out, a, b)
