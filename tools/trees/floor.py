"""숲 바닥과 나무껍질, 이끼 그림. 이어 붙여도 이음매가 없다.

    python3 tools/trees/floor.py [출력 폴더(기본 game/generated/forest)]

floor 는 가로세로 2.6 m 의 부엽토에 낙엽 이천 장을 실제로 겹쳐 놓은 그림이고, 투명 칸에 높이를 담는다.
"""
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tex import fnoise, hx
import twigs

ROOT = twigs.ROOT


def ridged(n, stretch, seed, octaves=4):
    """세로로 길게 갈라진 섬유질. 여러 굵기를 겹친다."""
    h = np.zeros((n, n)); w = 1.; tot = 0.
    for k in range(octaves):
        f = fnoise(n, 1.15 + .1 * k, aniso=(1., stretch * (1 + .5 * k)), seed=seed + 17 * k)
        f = (f - f.mean()) / f.std()
        h += w * (1 - np.clip(np.abs(f) * .9, 0, 1) ** .7); tot += w; w *= .55
    return h / tot


def normal(h, s):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * s; dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * s
    n = np.stack([-dx, dy, np.ones_like(h)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return n


def save(path, col, h, nm):
    h = (h - h.min()) / (h.max() - h.min())
    Image.fromarray(np.dstack([np.clip(col, 0, 255), h * 255]).astype(np.uint8), "RGBA").save(path + "_Color.png")
    Image.fromarray(((nm * .5 + .5) * 255).astype(np.uint8)).save(path + "_Normal.png")


def ramp(h, stops):
    xs = [s[0] for s in stops]; cs = np.array([hx(s[1]) for s in stops])
    return np.stack([np.interp(h, xs, cs[:, i]) for i in range(3)], -1)


def bark_sugi(out, n=1024):
    """세로로 길게 벗겨지는 섬유질 껍질. 끝이 뾰족한 띠를 수천 장 겹치고 그 위에 가는 올을 긋는다."""
    rng = np.random.default_rng(5); im = Image.new("L", (n, n), 40); dr = ImageDraw.Draw(im)
    def strip(x, y, w, ln, v, wob, ph):
        t = np.linspace(0, 1, 14); cx = x + wob * np.sin(t * 5 + ph) + wob * .5 * np.sin(t * 13 + ph * 2); hw = w * np.sin(np.pi * np.clip(t, .02, .98)) ** .45 / 2
        poly = np.concatenate([np.stack([cx - hw, y + t * ln], -1), np.stack([cx + hw, y + t * ln], -1)[::-1]])
        for ox in (-n, 0, n):
            if not -40 < x + ox < n + 40: continue
            for oy in (-n, 0):
                q = [(px + ox, py + oy) for px, py in poly]
                dr.polygon([(px + max(1, w * .16), py + 1) for px, py in q], fill=int(v * .30)); dr.polygon(q, fill=int(v))
    for k in range(420): strip(rng.uniform(0, n), rng.uniform(0, n), rng.uniform(26, 70), rng.uniform(160, 460), rng.uniform(70, 170), 16, rng.uniform(0, 6))
    for k in range(620): strip(rng.uniform(0, n), rng.uniform(0, n), rng.uniform(12, 34), rng.uniform(70, 300), rng.uniform(90, 235), 9, rng.uniform(0, 6))
    for k in range(1300): strip(rng.uniform(0, n), rng.uniform(0, n), rng.uniform(3, 9), rng.uniform(30, 150), rng.uniform(70, 230), 4, rng.uniform(0, 6))
    for k in range(1500): strip(rng.uniform(0, n), rng.uniform(0, n), rng.uniform(1, 2.4), rng.uniform(16, 90), rng.uniform(20, 190), 2., rng.uniform(0, 6))
    h = np.asarray(im, float) / 255
    wide = fnoise(n, 1.5, aniso=(1., 5.), seed=71); wide = np.clip((wide - .3) / .4, 0, 1); h = np.clip(h * (.62 + .5 * wide), 0, 1)
    c = ramp(h, [(0, "#17100c"), (.25, "#3d2a1e"), (.5, "#5f4536"), (.8, "#7a6153"), (1, "#8d7a6c")])
    gray = fnoise(n, 2.1, seed=8)[..., None]; g = c.mean(-1, keepdims=True) * np.array([1.0, .98, .93])
    c = c + (g - c) * np.clip((gray - .35) * 1.4, 0, .6)
    c *= .80 + .40 * fnoise(n, 1.2, aniso=(1., 2.), seed=4)[..., None]
    save(out + "/bark_sugi", c, h, normal(h, 3.2))


def bark_shii(out, n=1024):
    a = 1 - ridged(n, 3.6, 33)
    lump = fnoise(n, 2., seed=34)
    h = np.clip(.75 * np.clip(a * 1.35, 0, 1) + .25 * lump, 0, 1)
    c = ramp(h, [(0, "#1d1a16"), (.35, "#3d372e"), (.65, "#655d50"), (1, "#8b8474")])
    c *= .80 + .40 * fnoise(n, 1.2, seed=35)[..., None]
    lich = np.clip((fnoise(n, 1.9, seed=36) - .60) / .05, 0, 1) * np.clip((fnoise(n, .9, seed=37) - .3) / .25, 0, 1)
    c = c + (hx("#a9ae9c") - c) * (.55 * lich)[..., None]
    save(out + "/bark_shii", c, h, normal(h, 4.))


def bark_matsu(out, n=1024):
    """소나무: 거북 등처럼 갈라진 붉은 껍질 조각."""
    rng = np.random.default_rng(91); k = 46; P = rng.uniform(0, n, (k, 2)); y, x = np.mgrid[:n, :n].astype(np.float32); wob = (fnoise(n, 1.4, seed=92) - .5) * 130
    a = np.full((n, n), 1e9, np.float32); b = a.copy(); who = np.zeros((n, n), int)
    for i, (px, py) in enumerate(P):
        dx = np.abs(x + wob - px) % n; dx = np.minimum(dx, n - dx) * 2.3; dy = np.abs(y + wob.T - py) % n; dy = np.minimum(dy, n - dy); d = np.hypot(dx, dy)
        near = d < a; b = np.where(near, a, np.minimum(b, d)); who = np.where(near, i, who); a = np.where(near, d, a)
    edge = np.clip((b - a) / 46, 0, 1) ** .8; h = edge * (.72 + .28 * rng.uniform(size=k)[who]) + .55 * (fnoise(n, 1.0, aniso=(1., 2.), seed=93) - .5); h = np.clip(h, 0, 1)
    c = ramp(h, [(0, "#2a1f19"), (.35, "#4d382d"), (.7, "#745848"), (1, "#94796a")]) * (.8 + .4 * fnoise(n, 1.3, seed=94)[..., None])
    save(out + "/bark_matsu", c, h, normal(h, 4.))


def moss(out, n=1024):
    """작은 털뭉치가 빽빽한 이끼."""
    rng = np.random.default_rng(3); h = np.zeros((n, n), np.float32); tone = np.zeros((n, n), np.float32)
    for size, count in ((22, 1300), (9, 11000), (4, 60000)):
        r = size; yy, xx = np.mgrid[-r:r + 1, -r:r + 1]; dome = np.clip(1 - (xx ** 2 + yy ** 2) / r ** 2, 0, 1) ** .6 * (size / 22) ** .7
        px, py = rng.integers(0, n, (2, count)); v = rng.uniform(0, 1, count)
        base = h.copy()
        for x, y, q in zip(px, py, v):
            ix = (x + np.arange(-r, r + 1)) % n; iy = (y + np.arange(-r, r + 1)) % n; g = np.ix_(iy, ix)
            d = dome * (.7 + .5 * q) + base[y, x] * .7
            hit = d > h[g]; hit &= dome > 0
            tmp = h[g]; tmp[hit] = d[hit]; h[g] = tmp
            tmp = tone[g]; tmp[hit] = q; tone[g] = tmp
    h = h / h.max(); h = np.clip(h + .10 * (fnoise(n, .5, seed=9) - .5) * 2, 0, 1)
    c = ramp(np.clip(h * .85 + .25 * (tone - .5), 0, 1), [(0, "#10160a"), (.4, "#2b3d15"), (.7, "#4d6a22"), (.9, "#728a34"), (1, "#97a04c")])
    dry = np.clip((fnoise(n, 1.9, seed=10) - .62) / .12, 0, 1)[..., None]
    c = c + (hx("#6f6230") * (.4 + .9 * h[..., None]) - c) * .6 * dry
    save(out + "/moss", c, h, normal(h, 5.))


def floor(out, n=2048):
    rng = np.random.default_rng(77)
    f = fnoise(n, 1.1, seed=1); g = fnoise(n, 1.9, seed=2)
    h = .45 * f + .55 * g
    c = ramp(f, [(0, "#0f0b08"), (.45, "#2c2118"), (.75, "#483727"), (1, "#665140")])
    pad = 160; S = n + 2 * pad
    sh = twigs.Sheet(S); top = np.zeros((S, S), np.float32)
    dry = ["#7a5a34", "#8a6a3c", "#6b4a2c", "#94743f", "#5c4128", "#a08048", "#7d5230", "#4f3b28", "#866c4a", "#6e5c42", "#93602f", "#8a8048"]
    tps = [twigs.template(["shii", "shii", "round", "shii", "lance", "shii", "palm", "shii"][i % 8], rng, dry[i % 12], "#b89a68", spot=1., brown=rng.uniform(.2, .8)) for i in range(24)]
    many = 9000
    for k in range(many):
        p = rng.uniform(0, n, 2); ang = rng.uniform(0, 6.283); sz = n / 2.6 * rng.uniform(.05, .105)
        a = k / many; shade = .34 + .66 * a ** .8
        args = (tps[rng.integers(24)], ang, sz, rng.normal(0, .28), rng.normal(0, .32), shade * rng.uniform(.85, 1.1))
        for ox in (-n, 0, n):
            for oy in (-n, 0, n):
                q = p + (ox + pad, oy + pad)
                if -80 < q[0] < S + 80 and -80 < q[1] < S + 80: sh.leaf(args[0], q, args[1], args[2], args[3], args[4], shade=args[5])
        if k in (2500, 6000, 8800):                 # 사이사이 삼나무 바늘잎과 잔가지
            for j in range(260 if k < 8000 else 90):
                q0 = rng.uniform(0, n, 2); a0 = rng.uniform(0, 6.28); ln = rng.uniform(15, 70)
                e = q0 + ln * np.array([math.cos(a0), math.sin(a0)]); w = rng.integers(2, 5)
                sh_im = None
                for ox in (0,):
                    x0, y0 = int(min(q0[0], e[0])) + pad - 6, int(min(q0[1], e[1])) + pad - 6
                    x1, y1 = int(max(q0[0], e[0])) + pad + 6, int(max(q0[1], e[1])) + pad + 6
                    im = Image.new("L", (x1 - x0, y1 - y0)); ImageDraw.Draw(im).line([(q0[0] + pad - x0, q0[1] + pad - y0), (e[0] + pad - x0, e[1] + pad - y0)], fill=255, width=int(w))
                    if x0 < pad or y0 < pad or x1 > n + pad or y1 > n + pad: continue
                    al = np.asarray(im, np.float32)[..., None] / 255
                    sl = (slice(y0, y1), slice(x0, x1)); sh.c[sl] = sh.c[sl] * (1 - al) + hx(["#5b4630", "#3a2c20", "#7a6248"][j % 3]) * al; sh.a[sl] = np.maximum(sh.a[sl], al[..., 0])
    sl = (slice(pad, pad + n),) * 2
    a = sh.a[sl][..., None]; cc = c * (1 - a) + sh.c[sl] * a
    nm0 = normal(h, 6.); nm = nm0 * (1 - a) + sh.nm[sl] * a; nm /= np.linalg.norm(nm, axis=-1, keepdims=True)
    lum = cc.mean(-1); hh = .5 * g + .5 * np.asarray(Image.fromarray(np.clip(lum * 1.6, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(3)), float) / 255
    save(out + "/floor", cc, hh, nm)


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "game/generated/forest")
    os.makedirs(out, exist_ok=True)
    for job in (bark_sugi, bark_shii, bark_matsu, moss, floor):
        if len(sys.argv) < 3 or job.__name__ in sys.argv[2:]: job(out)


if __name__ == "__main__":
    main()
