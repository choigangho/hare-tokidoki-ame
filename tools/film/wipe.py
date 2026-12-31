#!/usr/bin/env python3
"""우리만의 비교선. 두 그림(a 예전, b 지금)과 진행 값 p(0~1)만 넣으면 섞은 그림이 나온다.

    from wipe import rain, umbrella, noren
    그림 = rain(a, b, p, t=초, v=초당 p 변화, dot=점 굵기)

- p 0 은 전부 a, 1 은 전부 b. t 는 빗방울과 천이 살아 움직이게 하는 시각이다.
- v 는 없어도 된다. 넣으면 빨리 움직일 때 바람이 세지고, 멈추면 잔잔해져 경계가 또렷하다.
- dot 은 화면 속 그림의 점 굵기. 0 이면 폭에서 정한다(960 에 3). 실사는 1~2 가 어울린다.
- 영상은 장마다 a, b 를 바꿔 넣으면 된다.

확인 영상: python3 tools/film/wipe.py rain 전.png 후.png 나올.mp4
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


def rain(a, b, p, t=0.0, v=0.0, dot=0, lean=0.30):
    """비가 바람을 타고 왼쪽에서 오른쪽으로 지나가며 그림을 바꾼다."""
    if p <= 0 or p >= 1:
        return (a if p <= 0 else b).copy()
    g = Dots(a, dot)
    gust = min(abs(v), 1.2)
    s = g.gw / 320
    wide = (7 + 26 * gust) * s                       # 가장자리가 풀리는 너비
    slope = lean + 0.16 * gust
    reach = 40 * s
    span = g.gw + g.gh * slope + reach * 2
    line = p * span - reach - g.gh * slope           # 화면 맨 위에서의 자리
    u = g.x - g.y * slope - line                     # 경계까지의 거리(오른쪽이 +)
    lane = np.floor(u + np.floor(line)).astype(int)  # 빗줄기 한 가닥의 자리
    long = 30 * s
    fall = g.y - t * 210 * s * (0.8 + 0.5 * rnd(lane, 3)) + rnd(lane, 5) * 997
    cell = np.floor(fall / long).astype(int)
    size = (0.25 + 0.6 * rnd(lane, cell, 7)) * long
    drop = (fall - cell * long) < size
    # 경계에서 멀수록 드물게, 저쪽 그림이 빗줄기 모양으로 먼저 비친다
    near = np.exp(-np.abs(u) / (wide * 0.7)) * (np.abs(u) < wide * 1.6)
    swap = drop & (rnd(lane, cell, 11) < near * 0.85)
    side = (u < 0) ^ swap
    # 경계 바로 위의 한 줄기는 늘 이어져 있어 멈춰도 어디인지 보인다
    pale = np.array([206, 220, 236], np.float32)
    core = (u >= -0.5) & (u < 0.5)
    g.put((u >= 0.5) & (u < 1.5), [10, 14, 24], 0.55)  # 밝은 그림 위에서도 보이게 받치는 그늘
    g.put(core, pale, 0.78)
    run = (g.y - t * 150 * s) % (46 * s)
    g.put(core & (run < 17 * s), [246, 250, 255], 0.9)
    thin = drop & (np.abs(u) < wide * 1.5) & (rnd(lane, cell, 17) < near * 0.30) & ~core
    g.put(thin, pale, 0.42)
    # 땅에 닿는 자리에서 작게 튄다
    foot = line + (g.gh - 4 * s) * slope
    for i in range(3):
        age = (t * 3.1 + i / 3) % 1
        n = int(np.floor(t * 3.1 + i / 3))
        for k in range(4):
            way = (rnd(n, i, k) * 2 - 1) * 13 * s
            up = (7 + 7 * float(rnd(n, i, k, 2))) * s
            g.spot(foot + way * age, g.gh - 3 * s - up * 4 * age * (1 - age), [232, 240, 250], 0.9 * (1 - age * 0.6))
    return g.join(a, b, side)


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




def umbrella(a, b, p, t=0.0, v=0.0, dot=0, at=(0.5, 0.52), ribs=8):
    """펼친 우산의 테 안쪽만 b. at 은 우산 한가운데(폭, 높이의 비율)라 들고 다닐 수 있다."""
    if p <= 0 or p >= 1:
        return (a if p <= 0 else b).copy()
    g = Dots(a, dot)
    s = g.gw / 320
    cx, cy = at[0] * g.gw, at[1] * g.gh
    far = max(np.hypot(x - cx, y - cy) for x in (0, g.gw) for y in (0, g.gh))
    size = p * (far / 0.86 + 4 * s)
    sag = 0.115 + 0.5 * (1 - float(smooth(p / 0.16)))   # 덜 펴졌을 때는 천이 살 사이로 깊이 처진다
    step = 2 * np.pi / ribs
    turn = 0.13 + 0.035 * np.sin(t * 1.7) + 0.10 * np.clip(v, -1.5, 1.5)
    dx, dy = g.x + 0.5 - cx, g.y + 0.5 - cy
    r = np.hypot(dx, dy)
    ang = (np.arctan2(dy, dx) - turn) / step
    off = np.abs(ang - np.round(ang)) * 2                # 살 위 0, 살 사이 한가운데 1
    edge = size * (1 - sag * (1 - (1 - off) ** 2))
    d = r - edge
    navy, deep, wet = [27, 36, 84], [9, 12, 30], [150, 170, 206]
    hem = (d < 0) & (d > -8 * s)
    g.put(hem, navy, 0.5 * (1 + np.floor(d / 2) * 2 / (8 * s)).clip(0, 1))   # 테 안쪽으로 남색 천이 비치다 사라진다
    g.put((d >= 0) & (d < 2.4), navy, 1)
    g.put((d >= 1.4) & (d < 2.4), deep, 1)
    lit = (dx * -0.45 + dy * -0.9) / np.maximum(r, 1)    # 위 왼쪽 테가 젖어 빛난다
    g.put((d >= 0) & (d < 1), wet, np.clip(0.25 + 0.6 * lit, 0.08, 0.85))
    fold = (off * step / 2 * r < 0.6) & (d < 0) & (d > -26 * s)
    g.put(fold, navy, np.clip(1 + d / (26 * s), 0, 1) * 0.75)   # 살은 테 가까이에서만 살짝
    for k in range(ribs):
        w = k * step + turn
        c, n = np.cos(w), np.sin(w)
        for i in range(2, 6):
            g.spot(cx + c * (size + i) - .5, cy + n * (size + i) - .5, wet if i > 3 else navy)
        if n > -0.35:                                    # 아래쪽 살 끝에서 물이 떨어진다
            age = (t * 1.5 + float(rnd(k, 5))) % 1
            for i in range(3):
                g.spot(cx + c * (size + 7) + age * age * 9 * s, cy + n * (size + 7) + age * age * 34 * s + i, [214, 228, 244], 0.85 * (1 - age))
    return g.join(a, b, d < 0)


def noren(a, b, p, t=0.0, v=0.0, dot=0):
    """a 가 그려진 천을 손으로 젖히듯 걷으면 b 가 나온다. 붉은 끝단이 경계다."""
    if p <= 0 or p >= 1:
        return (a if p <= 0 else b).copy()
    g = Dots(a, dot)
    s = g.gw / 320
    down = (np.arange(g.gh, dtype=np.float32) + 0.5) / g.gh
    lag = 0.22
    q = p * (1 + lag) - lag * (1 - down ** 2.2)          # 아래가 먼저 젖혀지고 위는 늦게 따라온다
    span = g.gw + 40 * s
    wave = np.sin(down * 7.5 - t * 3.4) * (1.6 + 3.5 * min(abs(v), 1)) + 0.8 * np.sin(down * 17 - t * 5.1)
    line = np.round(q * span - 20 * s + wave * s * down ** 0.7)
    d = (g.x - line[:, None]).astype(int)                # 끝단에서 천 안쪽으로 몇 점째
    tilt = np.gradient(line)[:, None] * np.ones((1, g.gw))
    light = np.clip(1.0 - 0.16 * tilt + 0.10 * np.sin(down * 7.5 - t * 3.4)[:, None], 0.72, 1.22)[..., None]
    # 끝단 가까이의 예전 그림은 천처럼 가볍게 접히고, 뒤의 지금 그림에는 그늘이 진다
    ply = np.where((d >= 0) & (d < 34 * s), np.sin(d / (3.1 * s) + down[:, None] * 2) * np.exp(-d / (11 * s)), 0)
    shade = np.where(d < 0, 1 - 0.55 * np.exp(d / (4.5 * s)), 1 + 0.24 * ply)
    a2 = np.clip(a * g.big(shade)[..., None], 0, 255)
    b2 = b * g.big(shade)[..., None]
    row = g.y.astype(int)
    pleat = np.where(np.sin(d / (1.9 * s) + down[:, None] * 5 - t * 1.6) > 0.1, 1.0, 0.70)   # 천에 잡힌 주름
    weave = ((0.90 + 0.14 * rnd(d // 2, row, 9)) * pleat)[..., None] * light
    red, dark, gold, thread = (np.array(c, np.float32) for c in ([122, 24, 26], [34, 8, 11], [186, 122, 46], [198, 168, 128]))
    # 붉은 실이 안쪽으로 가며 성겨져 예전 그림이 된다
    grid = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]])[row % 4, d % 4] / 16
    g.put((d >= 0) & ((d < 8) | (grid < 1 - (d - 7) / (11 * s))), red * weave)
    g.put(d == 0, dark * light)
    g.put((d == 1) | (d == 2) | (d == 3), red * 0.55 * weave)
    g.put((d == 2) & (row % 6 < 3), thread * light)
    g.put(d == 5, gold * weave)
    return g.join(a2, b2, d < 0)


def bayer(n):
    """점을 고르게 흩어 놓는 순서표(n x n, 0~1)."""
    m = np.zeros((1, 1))
    while len(m) < n:
        m = np.block([[4 * m, 4 * m + 2], [4 * m + 3, 4 * m + 1]])
    return (m + 0.5) / m.size


def cloud(x, y, seed, t=0.0):
    """구름 결. 0 을 가운데 둔 부드러운 덩어리들(-1~1)."""
    out, k = 0, 1.0
    for n, (f, move) in enumerate(((3.1, .10), (6.7, -.16), (14.0, .22), (29.0, -.3))):
        u, w = x * f + t * move + 50, y * f + 50
        i, j = np.floor(u), np.floor(w)
        a, b = smooth(u - i), smooth(w - j)
        c = [rnd(i + p, j + q, seed, n) for p in (0, 1) for q in (0, 1)]
        out = out + k * ((c[0] * (1 - b) + c[1] * b) * (1 - a) + (c[2] * (1 - b) + c[3] * b) * a - 0.5)
        k *= 0.52
    return out


def clearing(a, b, p, t=0.0, v=0.0, dot=0, wide=0.17, puff=0.20, light=1.0, calm=0.0):
    """구름이 걷히고 해가 드는 자리. 점이 성기게, 점점 빽빽하게 번지며 b 가 된다.

    빛과 그늘은 경계 언저리에만 단계로 깔리고, 멀어지면 양쪽 그림은 제 색 그대로다.
    wide 번지는 너비(폭의 비율), puff 구름 가장자리의 굴곡, light 빛의 세기,
    calm 이 크면 섞이는 자리의 밝기 차이가 줄어 점이 더 곱게 녹는다.
    """
    if p <= 0 or p >= 1:
        return (a if p <= 0 else b).copy()
    g = Dots(a, dot)
    x, y = g.x / g.gw, g.y / g.gw
    lean, far = 0.42, 0.30
    tall = lean * g.gh / g.gw
    line = -far + p * (1 + tall + 2 * far)
    u = line - x - y * lean + puff * cloud(x, y * 1.25, 3, t)       # + 는 갠 쪽
    order = bayer(8)[g.y.astype(int) % 8, g.x.astype(int) % 8]
    side = smooth(u / wide + 0.5) > order
    step = lambda k, n: np.floor(np.clip(k, 0, 1) * n + order) / n  # 점으로 나눈 밝기 단계
    fade = lambda d, r: np.clip(1 - np.abs(d) / r, 0, 1) ** 1.6
    warm = light * step(fade(u - 0.02 - 0.09 * calm, 0.24) * 0.85, 5) * side
    dim = light * step(fade(u + 0.03 + 0.08 * calm, 0.20) * 0.9, 5) * ~side
    W, D = g.big(warm)[..., None], g.big(dim)[..., None]
    b2 = b * (1 + W * [0.24, 0.17, 0.02]) + W * [34, 23, 5]
    a2 = a * (1 - D * [0.36, 0.30, 0.20])
    over = b2.max(-1, keepdims=True)
    b2 = np.where(over > 235, b2 * (235 + (over - 235) * 0.35) / np.maximum(over, 1), b2)   # 흰 간판이 날아가지 않게
    b2 = np.where(W > 0, b2, b)
    return g.join(a2, b2, side)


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


def stroll(t):
    """우산을 들고 왼쪽에서 오른쪽으로 걷는 자리."""
    return 0.27 + 0.47 * float(smooth((t - 1.3) / 1.9)), 0.56 - 0.010 * abs(np.sin(t * 5)) * (1.3 < t < 3.2)


SHOW = {"rain": (rain, [(0, 0), (.5, 0), (1.7, .66), (2.4, .66), (3.2, .34), (3.8, .34), (4.6, 1), (5, 1)], {}),
        "clearing": (clearing, [(0, 0), (.4, 0), (1.8, .64), (2.5, .64), (3.5, .36), (4.1, .36), (5.2, 1), (5.6, 1)], {}),
        "scatter": (scatter, [(0, 0), (.4, 0), (1.8, .64), (2.5, .64), (3.5, .36), (4.1, .36), (5.2, 1), (5.6, 1)], {}),
        "umbrella": (umbrella, [(0, 0), (.4, 0), (.75, .33), (.95, .30), (3.7, .30), (4.5, 1), (5, 1)], {"at": stroll}),
        "noren": (noren, [(0, 0), (.4, 0), (1.5, .62), (2.3, .62), (3.1, .34), (3.7, .34), (4.5, 1), (5, 1)], {})}

if __name__ == "__main__":
    kind, before, after, out = sys.argv[1:5]
    a, b = (np.asarray(Image.open(f).convert("RGB")) for f in (before, after))
    make, keys, more = SHOW[kind]
    play(make, keys, keys[-1][0], 30, out, a, b, **more)
