"""도트를 찍는 붓. 색은 정해 둔 56색의 번호로만 다루고, 그늘은 섞지 않고 한 단계 옆 색으로 바꾼다."""
import random
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / "game/pixel/art"
FONTS = ROOT / "game/assets/fonts"
RAMPS = {
    "k": "0c090b 151012 201a1c 322a2c",
    "b": "161c26 22303c 344a56 56727c 8ba3a2 c4cfc4",
    "t": "14211f 20352f 335046 547666 8fa88c c6d0ac",
    "g": "171c14 262f1e 3a4629 5b6638 8a8c4a bdb46c",
    "v": "21171f 3a2631 573947 7c5562 a88086 d0b0a8",
    "r": "24100e 45181a 74261f a23f2b c4683f e0a06c",
    "p": "6b2430 a1403f d8785c",
    "o": "43200f 75401b ab6727 d4933a ecbd62 f6e0a4",
    "w": "1a110e 2e1d16 4a3022 6b4830 93694a bd9870 dcc49a",
    "s": "26262a 3b3a3c 5a5651 7f786c a89f8c d0c6ae eee4cc",
}


class Steps(dict):
    def __missing__(self, n):   # 색 묶음 끝을 넘는 단계는 끝 색으로
        return self[f"{n[0]}{min(int(n[1:]), len(RAMPS[n[0]].split()) - 1)}"]


NAMES, COLORS, STEP = [], [], Steps()
for key, line in RAMPS.items():
    for i, h in enumerate(line.split()):
        STEP[f"{key}{i}"] = len(NAMES)
        NAMES.append(f"{key}{i}")
        COLORS.append(tuple(int(h[j:j + 2], 16) for j in (0, 2, 4)))
COLORS = np.array(COLORS, np.uint8)
CLEAR = 255
DOWN, UP = np.arange(256, dtype=np.uint8), np.arange(256, dtype=np.uint8)
for n, i in STEP.items():
    k, s = n[0], int(n[1:])
    # 가장 어두운 색 밑은 먹색으로 잇는다.
    DOWN[i] = STEP[f"{k}{s-1}"] if s else (STEP["k1"] if k != "k" else i)
    UP[i] = STEP.get(f"{k}{s+1}", i)
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]])


SCALE = 3     # 그림은 1/32 m 를 한 눈금으로 그리고, 눈금마다 가로세로 세 점씩 잘게 찍는다(1 m 에 96점)
_N = np.random.default_rng(11).random((256, 256)).astype(np.float32)


def mottle(h, w, fx, fy, seed=0):
    """부드럽게 이어지는 얼룩(0~1)"""
    y, x = np.arange(h) * fy + seed * 17.3, np.arange(w) * fx + seed * 31.7
    yi, xi = np.floor(y).astype(int), np.floor(x).astype(int); b, a = (y - yi)[:, None].astype(np.float32), (x - xi)[None].astype(np.float32)
    a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b)
    g = lambda j, i: _N[((yi + j) % 256)[:, None], ((xi + i) % 256)[None]]
    return (g(0, 0) * (1 - a) + g(0, 1) * a) * (1 - b) + (g(1, 0) * (1 - a) + g(1, 1) * a) * b


def triple(m):
    """작은 도트 그림을 세 배로 늘리며 계단진 모서리를 깎는다. m 은 번호 배열"""
    p = np.pad(m, 1, mode="edge"); E = m
    A, B, C, D, F, G, H, I = p[:-2, :-2], p[:-2, 1:-1], p[:-2, 2:], p[1:-1, :-2], p[1:-1, 2:], p[2:, :-2], p[2:, 1:-1], p[2:, 2:]
    ok = (B != H) & (D != F); o = np.empty((m.shape[0] * 3, m.shape[1] * 3), m.dtype); o[1::3, 1::3] = E
    o[0::3, 0::3] = np.where(ok & (D == B), D, E); o[0::3, 2::3] = np.where(ok & (B == F), F, E); o[2::3, 0::3] = np.where(ok & (D == H), D, E); o[2::3, 2::3] = np.where(ok & (H == F), F, E)
    o[0::3, 1::3] = np.where(ok & (((D == B) & (E != C)) | ((B == F) & (E != A))), B, E); o[2::3, 1::3] = np.where(ok & (((D == H) & (E != I)) | ((H == F) & (E != G))), H, E)
    o[1::3, 0::3] = np.where(ok & (((D == B) & (E != G)) | ((D == H) & (E != A))), D, E); o[1::3, 2::3] = np.where(ok & (((B == F) & (E != I)) | ((H == F) & (E != C))), F, E)
    return o


class Canvas:
    def __init__(self, w, h, fill=None, seed=1, scale=SCALE):
        self.w, self.h, self.s, self.seed = w, h, scale, seed
        self.a = np.full((round(h * scale), round(w * scale)), CLEAR if fill is None else STEP[fill], np.uint8)
        self.g = np.zeros(self.a.shape, np.uint8)
        self.d = random.Random(seed)

    def box(self, x, y, w, h):
        a, b, c, d = (round(v * self.s) for v in (x, y, x + w, y + h))
        return slice(max(0, b), max(0, d)), slice(max(0, a), max(0, c))

    def light(self, x, y, w, h, v):
        self.g[self.box(x, y, w, h)] = v

    def rect(self, x, y, w, h, c, glow=None):
        s = self.box(x, y, w, h)
        self.a[s] = CLEAR if c is None else STEP[c]
        self.g[s] = 0 if glow is None else glow
        return self

    def px(self, x, y, c, glow=None):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.rect(x, y, 1, 1, c, glow)

    def edge(self, x, y, w, h, light, dark, t=None):
        """위·왼쪽은 밝게, 아래·오른쪽은 어둡게 한 줄"""
        t = t or (2 / self.s if self.s > 1 else 1)
        if light:
            self.rect(x, y, w, t, light); self.rect(x, y, t, h, light)
        if dark:
            self.rect(x, y + h - t, w, t, dark); self.rect(x + w - t, y, t, h, dark)

    def slab(self, x, y, w, h, c, light, dark):
        self.rect(x, y, w, h, c); self.edge(x, y, w, h, light, dark)

    def move(self, s, by, mask=None):
        for _ in range(abs(by)):
            t = (DOWN if by < 0 else UP)[self.a[s]]
            t[self.a[s] == CLEAR] = CLEAR
            self.a[s] = t if mask is None else np.where(mask[:t.shape[0], :t.shape[1]], t, self.a[s])

    def shift(self, x, y, w, h, by=-1, mask=None): self.move(self.box(x, y, w, h), by, mask)

    def fade(self, x, y, w, h, by=-1, start=1., end=0., across=False):
        """점을 성기게 찍어 넘기는 그늘. start→end 는 덮이는 비율"""
        s = self.box(x, y, w, h)
        hh, ww = self.a[s].shape
        if not hh or not ww: return
        t = np.linspace(start, end, ww)[None, :] if across else np.linspace(start, end, hh)[:, None]
        # 얼룩을 따라 번지고 가장자리만 점으로 흩어진다.
        m = t > mottle(hh, ww, .11, .07, self.d.randrange(99)) * .30 + _N[:hh, :ww] * .62 + .04 if hh <= 256 and ww <= 256 else t > mottle(hh, ww, .11, .07, 5) * .30 + np.tile(_N, (hh // 256 + 1, ww // 256 + 1))[:hh, :ww] * .62 + .04
        self.move(s, by, m)

    def specks(self, x, y, w, h, n, by=-1, big=3):
        """크고 작은 점이 뭉친 얼룩"""
        k = self.s
        for _ in range(n * (2 if k > 1 else 1)):
            a, b = self.d.random() * w, self.d.random() * h
            ww, hh = self.d.randint(1, big * (k + 1) // 2) / k, self.d.randint(1, 2 + k // 2) / k
            self.shift(x + a, y + b, min(ww, w - a), min(hh, h - b), by)
            if k > 1 and self.d.random() < .5: self.shift(x + a + 1 / k, y + b + hh, max(0, min(ww - 1 / k, w - a)), min(1 / k, max(0, h - b - hh)), by)

    def drips(self, x, y, w, n, long=20, by=-1):
        for _ in range(n * (2 if self.s > 1 else 1)):
            a = self.d.random() * w; l = self.d.uniform(long / 4, long)
            self.shift(x + a, y, 1 / self.s * self.d.randint(1, 2), l, by)
            if self.d.random() < .5: self.shift(x + a + 1 / self.s, y, 1 / self.s, l / 2, by)

    def line(self, x0, y0, x1, y1, c, glow=None, t=None):
        t = t or (2 / self.s if self.s > 1 else 1)
        n = int(max(abs(x1 - x0), abs(y1 - y0), 1) * self.s)
        for i in range(n + 1):
            x, y = x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n
            if -1 < x < self.w and -1 < y < self.h: self.rect(x, y, t, t, c, glow)

    def ring(self, cx, cy, r, c, fill=None, glow=None, thick=1.):
        k = self.s; o = (k - 1) / 2
        yy, xx = np.mgrid[0:self.a.shape[0], 0:self.a.shape[1]]
        d = np.hypot(xx - cx * k - o, yy - cy * k - o) / k
        if fill:
            m = d <= r; self.a[m] = STEP[fill]; self.g[m] = glow or 0
        m = (d <= r + .3) & (d > r - thick + .3)
        self.a[m] = STEP[c]
        if glow: self.g[m] = glow

    def rows(self, x, y, art, key, glow=None):
        """글자 그림을 그대로 찍는다. key 는 글자→색"""
        glow = glow or {}; W = max(map(len, art))
        a = np.array([[STEP[key[ch]] if ch in key else CLEAR for ch in r.ljust(W, ".")] for r in art], np.uint8)
        g = np.array([[glow.get(ch) or 0 for ch in r.ljust(W, ".")] for r in art], np.uint8)
        if self.s == 3: a, g = triple(a), np.kron(g, np.ones((3, 3), np.uint8))
        self.lay(a, g, round(x * self.s), round(y * self.s))

    def lay(self, a, g, X, Y):
        H, W = self.a.shape; y0, x0 = max(0, -Y), max(0, -X); a, g = a[y0:H - Y, x0:W - X], g[y0:H - Y, x0:W - X]
        if not a.size: return
        s = slice(Y + y0, Y + y0 + a.shape[0]), slice(X + x0, X + x0 + a.shape[1]); m = a != CLEAR
        self.a[s][m] = a[m]; self.g[s][m] = g[m]

    def text(self, words, x, y, size, c, glow=None, font="go", mid=True, down=False, under=None, gap=0, bold=0):
        """가운데(mid) 자리에 글자를 도트로 찍는다. down 은 세로쓰기, under 는 그림자 색"""
        k = self.s; size = round(size * k)
        ft = ImageFont.truetype(str(FONTS / ("PretendardJP-Medium.otf" if font == "go" else "ShipporiMincho-Regular-JIS.ttf")), size)
        parts = list(words) if down else [words]
        masks = []
        for p in parts:
            im = Image.new("L", (size * (len(p) + 2), size * 2), 0)
            d = ImageDraw.Draw(im); d.fontmode = "1"
            if down and p == "ー": p = "｜"
            d.text((size // 2, size // 4), p, font=ft, fill=255)
            m = np.array(im) > 0
            for _ in range(bold * k if k == 1 else round(bold * k * .7)): m[:, 1:] |= m[:, :-1].copy()
            ys, xs = np.nonzero(m)
            masks.append(m[ys.min():ys.max() + 1, xs.min():xs.max() + 1] if len(ys) else m[:2, :2])
        x, y, gap = round(x * k), round(y * k), round((gap + 2) * k)
        if down:
            total = sum(m.shape[0] for m in masks) + (len(masks) - 1) * gap
            yy = y - total // 2 if mid else y
            spots = []
            for m in masks:
                spots.append((x - m.shape[1] // 2, yy, m)); yy += m.shape[0] + gap
        else:
            m = masks[0]
            spots = [(x - m.shape[1] // 2, y - m.shape[0] // 2, m) if mid else (x, y, m)]
        for ox, oy, m in spots:
            for off, col, gl in ([(max(1, k - 1), under, None)] if under else []) + [(0, c, glow)]:
                self.lay(np.where(m, STEP[col], CLEAR).astype(np.uint8), np.full(m.shape, gl or 0, np.uint8), ox + off, oy + off)

    def stamp(self, other, x, y): self.lay(other.a, other.g, round(x * self.s), round(y * self.s))

    def outline(self, c="k0"):
        m = self.a != CLEAR; o = np.zeros_like(m)
        o[1:] |= m[:-1]; o[:-1] |= m[1:]; o[:, 1:] |= m[:, :-1]; o[:, :-1] |= m[:, 1:]
        self.a[o & ~m] = STEP[c]

    def turned(self, cx, y, prof, k, base=2.6, glow=None, shine=1.2, wrap=2.4, seed=1):
        """물레로 깎은 듯 둥근 물건. prof 는 [(위에서부터 높이, 반지름)], 왼쪽 위에서 빛이 온다."""
        s = self.s; ys = [p[0] for p in prof]; rs = [p[1] for p in prof]; top = max(len(RAMPS[k].split()) - 1, 1)
        for j in range(round(ys[0] * s), round(ys[-1] * s)):
            r = float(np.interp((j + .5) / s, ys, rs)); Y = round(y * s) + j
            if r <= 0 or not 0 <= Y < self.a.shape[0]: continue
            a, b = max(0, round((cx - r) * s)), min(self.a.shape[1], round((cx + r) * s))
            u = ((np.arange(a, b) + .5) / s - cx) / r
            v = base + 1.1 - wrap * np.abs(u + .35) ** 1.6 - .35 * (j / s / max(ys[-1], .1)) + shine * np.exp(-((u + .48) * 7) ** 2) + .7 * (u > .86)
            v += (mottle(1, b - a, .3, .3, seed + j // 3)[0] - .5) * .5
            self.a[Y, a:b] = [STEP[f"{k}{int(n)}"] for n in np.clip(np.round(v), 0, top)]; self.g[Y, a:b] = glow or 0

    def save(self, name, grain=1.):
        H, W = self.a.shape
        rgba = np.zeros((H, W, 4), np.uint8)
        m = self.a != CLEAR; rgb = COLORS[np.where(m, self.a, 0)].astype(np.float32)
        if self.s > 1 and grain:
            # 재료의 결: 넓은 얼룩, 잔결, 낱점을 세 겹으로 얹고 몇 단으로 끊는다.
            n = (mottle(H, W, .035, .028, self.seed) - .5) * 2.4 + (mottle(H, W, .30, .11, self.seed + 3) - .5) * 1.5
            n = n + (np.tile(_N, (H // 256 + 1, W // 256 + 1))[:H, :W] - .5) * 1.1
            lv = np.clip(np.round(n * 1.5), -2, 2) * .055 * grain
            # 튀어나온 가장자리는 닳아 밝고 바로 밑은 때가 낀다.
            lum = rgb.sum(-1); up = np.zeros_like(lum); up[1:] = lum[1:] - lum[:-1]
            lv += np.where((up > 70) & (np.roll(_N, 9, 1)[np.arange(H)[:, None] % 256, np.arange(W)[None] % 256] > .35), .07, 0) - np.where(up < -70, .10, 0)
            lv = np.where(self.g > 0, lv * .35, lv)
            rgb = rgb * (1 + lv[..., None]) + lv[..., None] * np.array([10, 4, -8], np.float32)
        if name in HUSH:
            # 뒤로 물러날 면: 무늬를 둘레의 평균 쪽으로 눌러 결만 남기고, 밝기와 색기도 함께 낮춘다.
            press, gain, tint = HUSH[name]; bare = rgb.copy(); w = m.astype(np.float32)[..., None]; low = np.concatenate([rgb * w, w], -1)
            for ax in (0, 1):
                n = low.shape[ax]; r = min(15, n // 2); q = np.concatenate([np.zeros_like(np.take(low, [0], ax)), np.cumsum(low, ax, dtype=np.float64)], ax)
                low = np.take(q, np.minimum(np.arange(n) + r + 1, n), ax) - np.take(q, np.maximum(np.arange(n) - r, 0), ax)
            low = low[..., :3] / np.maximum(low[..., 3:], 1e-3); rgb = rgb + (low - rgb) * press
            grey = (rgb @ np.array([.3, .55, .15], np.float32))[..., None]; rgb = (grey + (rgb - grey) * tint) * gain
            lit = np.clip(self.g.astype(np.float32) / 110, 0, 1)[..., None]; rgb = rgb + (bare - rgb) * lit      # 불빛이 든 점은 누르지 않는다
        rgba[..., :3] = np.clip(rgb, 0, 255) * m[..., None]; rgba[m, 3] = 255
        ART.mkdir(parents=True, exist_ok=True)
        Image.fromarray(rgba).save(ART / f"{name}.png", compress_level=3)
        SIZES[name] = 32 * self.s
        glow = ART / f"{name}.glow.png"
        if self.g.any(): Image.fromarray(self.g).save(glow, compress_level=3)
        elif glow.exists(): glow.unlink()


HUSH = {}       # 그림마다 (무늬를 누르는 정도, 밝기, 색기)
SIZES = {}      # 그림마다 1 m 에 찍은 점 수(sizes.json)
