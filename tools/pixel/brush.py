"""도트를 찍는 붓. 색은 정해 둔 56색의 번호로만 다루고, 그늘은 섞지 않고 한 단계 옆 색으로 바꾼다."""
import random
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / "game/pixel/art"
FONTS = ROOT / "game/assets/fonts"
RAMPS = {
    "k": "0b0a14 14131f 1e1d30 2a2b45",
    "b": "1b2a4a 27406b 35608f 4f8bb5 7fbcd6 bfe8ee",
    "t": "10282e 17434a 22666a 34918a 5fc4a8 a8ecc8",
    "g": "14261f 1e4030 2f6240 4f8a4a 86b556 c8dc7a",
    "v": "2a1b40 45285f 6b3a86 9a55ab cf82cc f2bfe6",
    "r": "3a1024 6b1a34 a3283f d9434a f2765c ffb08a",
    "p": "8a1f5c d12f7a ff5fa2",
    "o": "5a2a1c 8f4a24 c9742e f0a63c ffd566 fff2b0",
    "w": "231620 3b2428 5a3a35 7d5646 a37a5c c9a67e e6d0a6",
    "s": "2e3040 45485a 646879 8a8f9a b4b8bb dcdfd8 f8f6ea",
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


class Canvas:
    def __init__(self, w, h, fill=None, seed=1):
        self.w, self.h = w, h
        self.a = np.full((h, w), CLEAR if fill is None else STEP[fill], np.uint8)
        self.g = np.zeros((h, w), np.uint8)
        self.d = random.Random(seed)

    def box(self, x, y, w, h):
        x, y, w, h = int(x), int(y), int(w), int(h)
        return slice(max(0, y), max(0, y + h)), slice(max(0, x), max(0, x + w))

    def rect(self, x, y, w, h, c, glow=None):
        s = self.box(x, y, w, h)
        self.a[s] = CLEAR if c is None else STEP[c]
        self.g[s] = 0 if glow is None else glow
        return self

    def px(self, x, y, c, glow=None):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.rect(x, y, 1, 1, c, glow)

    def edge(self, x, y, w, h, light, dark):
        """위·왼쪽은 밝게, 아래·오른쪽은 어둡게 한 줄"""
        if light:
            self.rect(x, y, w, 1, light); self.rect(x, y, 1, h, light)
        if dark:
            self.rect(x, y + h - 1, w, 1, dark); self.rect(x + w - 1, y, 1, h, dark)

    def slab(self, x, y, w, h, c, light, dark):
        self.rect(x, y, w, h, c); self.edge(x, y, w, h, light, dark)

    def shift(self, x, y, w, h, by=-1, mask=None):
        s = self.box(x, y, w, h)
        for _ in range(abs(by)):
            t = (DOWN if by < 0 else UP)[self.a[s]]
            t[self.a[s] == CLEAR] = CLEAR
            self.a[s] = t if mask is None else np.where(mask[:t.shape[0], :t.shape[1]], t, self.a[s])

    def fade(self, x, y, w, h, by=-1, start=1., end=0., across=False):
        """점을 성기게 찍어 넘기는 그늘. start→end 는 덮이는 비율"""
        s = self.box(x, y, w, h)
        hh, ww = self.a[s].shape
        if not hh or not ww: return
        yy, xx = np.mgrid[0:hh, 0:ww]
        t = np.linspace(start, end, ww)[None, :] if across else np.linspace(start, end, hh)[:, None]
        m = t > (BAYER[(yy + s[0].start) % 4, (xx + s[1].start) % 4] + .5) / 16
        self.shift(x, y, w, h, by, m)

    def specks(self, x, y, w, h, n, by=-1, big=3):
        """두세 점씩 뭉친 얼룩"""
        for _ in range(n):
            a, b = self.d.randrange(int(w)), self.d.randrange(int(h))
            ww, hh = self.d.randint(1, big), self.d.randint(1, 2)
            self.shift(x + a, y + b, min(ww, w - a), min(hh, h - b), by)

    def drips(self, x, y, w, n, long=20, by=-1):
        for _ in range(n):
            a = self.d.randrange(int(w)); l = self.d.randint(long // 4, long)
            self.shift(x + a, y, 1, l, by)
            if self.d.random() < .5: self.shift(x + a + 1, y, 1, l // 2, by)

    def line(self, x0, y0, x1, y1, c, glow=None):
        n = int(max(abs(x1 - x0), abs(y1 - y0), 1))
        for i in range(n + 1):
            self.px(round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n), c, glow)

    def ring(self, cx, cy, r, c, fill=None, glow=None, thick=1.):
        yy, xx = np.mgrid[0:self.h, 0:self.w]
        d = np.hypot(xx - cx, yy - cy)
        if fill:
            m = d <= r; self.a[m] = STEP[fill]; self.g[m] = glow or 0
        m = (d <= r + .3) & (d > r - thick + .3)
        self.a[m] = STEP[c]
        if glow: self.g[m] = glow

    def rows(self, x, y, art, key, glow=None):
        """글자 그림을 그대로 찍는다. key 는 글자→색"""
        glow = glow or {}
        for j, r in enumerate(art):
            for i, ch in enumerate(r):
                if ch in key: self.px(x + i, y + j, key[ch], glow.get(ch))

    def text(self, words, x, y, size, c, glow=None, font="go", mid=True, down=False, under=None, gap=0, bold=0):
        """가운데(mid) 자리에 글자를 도트로 찍는다. down 은 세로쓰기, under 는 그림자 색"""
        ft = ImageFont.truetype(str(FONTS / ("PretendardJP-Medium.otf" if font == "go" else "ShipporiMincho-Regular-JIS.ttf")), size)
        parts = list(words) if down else [words]
        masks = []
        for p in parts:
            im = Image.new("L", (size * (len(p) + 2), size * 2), 0)
            d = ImageDraw.Draw(im); d.fontmode = "1"
            if down and p == "ー": p = "｜"
            d.text((size // 2, size // 4), p, font=ft, fill=255)
            m = np.array(im) > 0
            for _ in range(bold): m[:, 1:] |= m[:, :-1].copy()
            ys, xs = np.nonzero(m)
            masks.append(m[ys.min():ys.max() + 1, xs.min():xs.max() + 1] if len(ys) else m[:2, :2])
        if down:
            total = sum(m.shape[0] for m in masks) + (len(masks) - 1) * (gap + 2)
            yy = y - total // 2 if mid else y
            spots = []
            for m in masks:
                spots.append((x - m.shape[1] // 2, yy, m)); yy += m.shape[0] + gap + 2
        else:
            m = masks[0]
            spots = [(x - m.shape[1] // 2, y - m.shape[0] // 2, m) if mid else (x, y, m)]
        for ox, oy, m in spots:
            for off, col, gl in ([(1, under, None)] if under else []) + [(0, c, glow)]:
                ys, xs = np.nonzero(m)
                ys, xs = ys + oy + off, xs + ox + off
                k = (ys >= 0) & (ys < self.h) & (xs >= 0) & (xs < self.w)
                self.a[ys[k], xs[k]] = STEP[col]; self.g[ys[k], xs[k]] = gl or 0

    def stamp(self, other, x, y):
        h, w = min(other.h, self.h - y), min(other.w, self.w - x)
        m = other.a[:h, :w] != CLEAR
        self.a[y:y + h, x:x + w][m] = other.a[:h, :w][m]
        self.g[y:y + h, x:x + w][m] = other.g[:h, :w][m]

    def outline(self, c="k0"):
        m = self.a != CLEAR; o = np.zeros_like(m)
        o[1:] |= m[:-1]; o[:-1] |= m[1:]; o[:, 1:] |= m[:, :-1]; o[:, :-1] |= m[:, 1:]
        self.a[o & ~m] = STEP[c]

    def save(self, name):
        rgba = np.zeros((self.h, self.w, 4), np.uint8)
        m = self.a != CLEAR
        rgba[m, :3] = COLORS[self.a[m]]; rgba[m, 3] = 255
        ART.mkdir(parents=True, exist_ok=True)
        Image.fromarray(rgba).save(ART / f"{name}.png")
        glow = ART / f"{name}.glow.png"
        if self.g.any(): Image.fromarray(self.g).save(glow)
        elif glow.exists(): glow.unlink()
