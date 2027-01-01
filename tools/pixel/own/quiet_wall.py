"""한적한 자리(Quiet.gd)의 돌담: 조금 다듬은 네모 돌을 층층이 쌓고(누노즈미), 이음매와 밑동에 이끼를 앉힌다. 담쟁이와 고사리 그림도 여기.
돌의 테두리는 qt_wall_*.json(Midway1.gd 의 wall 이 읽어 하나씩 내민다), 겉은 같은 이름의 그림."""
import json
import numpy as np
from PIL import Image
from brush import ART, ROOT, BAYER, SIZES, mottle

PPM = 96
hexes = lambda s: np.array([[int(h[i:i + 2], 16) for i in (0, 2, 4)] for h in s.split()], float)
STONE = hexes("26262a 34343a 47464a 5a5856 6c6a64 7f786c 989080 b4aa94")
MOSS = hexes("1b2417 2e3b20 47572a 667433 8a9340 b3b255")
IVY = [hexes("131b17 1f2e22 31462c 4c6135 768044"), hexes("17201a 25382a 3b5a30 5b783a 8c944a"), hexes("1b2618 30452a 507036 7c9440 b0a850")]


def dots(v, ramp, soft=.8):
    """0~끝 의 밝기를 색 단으로. 단과 단 사이는 점을 엇갈려 찍는다"""
    h, w = v.shape; b = (np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w] + .5) / 16
    return np.clip(np.floor(v + .5 + (b - .5) * soft), 0, len(ramp) - 1).astype(int)


def lay(part, R):
    """돌 자리. 층 높이는 층마다 다르고, 위아래 이음매가 한 줄로 서지 않는다"""
    line = np.array(part["line"], float); s = np.r_[0, np.cumsum(np.hypot(*np.diff(line[:, :2], axis=0).T))]
    top = lambda u: np.interp(u, s, line[:, 2]) - .11
    y0 = part["low"]; stones = []; last = []
    while y0 < line[:, 2].max() - .15:
        h = float(R.choice([.27, .31, .35, .40], p=[.2, .35, .3, .15])); u = 0.; cuts = []
        while u < s[-1] - .02:
            w = float(np.clip(h * R.uniform(1.1, 2.3), .34, .86))
            for c in last:
                if abs(u + w - c) < .10: w += .15 if w < .6 else -.15
            e = min(u + w, s[-1])
            for c in s[1:-1]:                         # 담이 꺾이거나 층지는 데서는 돌도 끊는다
                if u + .02 < c < e + .12: e = c; break
            if s[-1] - e < .2: e = s[-1]
            ya, yb = min(y0 + h, top(u + 1e-3)), min(y0 + h, top(e - 1e-3))
            if min(ya, yb) - y0 > .09 and e - u > .07: stones.append((u, e, y0, ya, yb))
            cuts.append(e); u = e
        last = cuts; y0 += h
    return s, stones


def ring(q, R):
    """모서리를 조금 떼어 낸 네모. 반듯하지만 자로 그은 듯하지는 않다"""
    u, e, y, ya, yb = q; g = .011; j = lambda k=.007: float(R.uniform(-k, k)); c = lambda: float(R.uniform(.014, .056))
    a, b, d, f = c(), c(), c(), c(); u += g; e -= g; y += g; ya -= g; yb -= g
    return [[u + j(), y + a], [u + a, y + j()], [e - b, y + j()], [e + j(), y + b], [e + j(), yb - d], [e - d, yb + j()], [u + f, ya + j()], [u + j(), ya - f]]


def wall(part, seed):
    R = np.random.default_rng(seed); s, stones = lay(part, R); high = max(p[2] for p in part["line"]) - .08
    W, H = int(np.ceil(s[-1] * PPM)), int(np.ceil((high - part["low"]) * PPM)); v = np.full((H, W), .55); tint = np.zeros((H, W)); face = np.zeros((H, W), bool)
    big, fine = mottle(H, W, .035, .05, seed), mottle(H, W, .22, .3, seed + 1); out = []; tops = np.zeros((H, W))
    for q in stones:
        r = ring(q, R); out.append([round(float(R.choice([.022, .034, .046], p=[.35, .45, .2])), 4), [[round(a, 4), round(b, 4)] for a, b in r]])
        x0, x1 = int(q[0] * PPM) + 1, int(q[1] * PPM) - 1; y0, y1 = max(0, int((high - max(q[3:])) * PPM) + 1), min(H, int((high - q[2]) * PPM) - 1)
        if x1 - x0 < 12 or y1 - y0 < 9: continue
        y, x = np.mgrid[y0:y1, x0:x1].astype(float); a, b = y - y0, y1 - 1 - y; l, k = x - x0, x1 - 1 - x; t = a / (y1 - y0)
        body = R.uniform(3.0, 3.5)
        m = body + .75 * (.5 - t) + (big[y0:y1, x0:x1] - .5) * 1.1                    # 위가 밝고 아래로 가라앉는 큰 그늘
        n = R.integers(3, 8)                                                              # 정 자국: 비스듬한 짧은 금 몇 개. 나머지 면은 쉰다
        for _ in range(n):
            cy, cx, z = R.uniform(y0 + 4, y1 - 3), R.uniform(x0 + 4, x1 - 6), R.uniform(3, 8)
            d = (x - cx) * .7 + (y - cy); on = (np.abs(x - cx) < z * .5) & (d > -.6) & (d < .5); m[on] -= 1.; m[(np.abs(x - cx) < z * .5) & (d >= .5) & (d < 1.5)] += .7
        w = 1.4 + fine[y0:y1, x0:x1] * 2.2
        m[a < w] += 1.35; m[l < w * .8] += .5; m[b < w * 1.1] -= 1.25; m[k < w * .8] -= .7    # 떼어 낸 모서리
        ch = (a + l < 5) | (a + k < 4) | (b + l < 4) | (b + k < 5); m[ch] -= .9
        v[y0:y1, x0:x1] = m; face[y0:y1, x0:x1] = True; tint[y0:y1, x0:x1] = R.uniform(-1, 1); tops[y0:y1, x0:x1] = np.exp(-a / 5.)
    # 물때: 물 빠지는 관 밑과 담 밑
    road = lambda u: np.interp(u, part["road"][0], part["road"][1])
    up = (high - np.arange(H)[:, None] / PPM) - road(np.arange(W) / PPM)[None]
    v -= np.clip(.55 - up, 0, .55) * 2.4
    for u, y in part["holes"]:
        x = np.arange(W) / PPM - u; d = np.clip((y - (high - np.arange(H)[:, None] / PPM)) / .5, 0, 1); v -= np.exp(-(x / (.05 + .05 * d)) ** 2) * (d > 0) * (1.5 - .7 * d)
    im = STONE[dots(v, STONE)]
    # 이끼: 물이 머무는 밑동, 돌의 윗모서리, 이음매, 관 밑. 흩뿌리지 않고 덩어리로 모은다
    damp = mottle(H, W, .011, .016, seed + 5) * .75 + mottle(H, W, .05, .06, seed + 6) * .35
    want = damp + np.clip(.6 - up, 0, .45) * .75 + tops * .24 + (~face) * .15
    for u, y in part["holes"]: want += .5 * np.exp(-((np.arange(W) / PPM - u) / .16) ** 2)[None] * np.exp(-np.abs(y - .25 - (high - np.arange(H)[:, None] / PPM)) / .4)
    lum = np.full((H, W), -1.)
    for _ in range(int(H * W / 16)):                                                    # 폭신한 덩이 하나하나: 위가 밝고 밑이 어둡다
        cy, cx = int(R.integers(0, H)), int(R.integers(0, W)); k = want[cy, cx] - .81
        if k < 0: continue
        r = 1.6 + min(k * 9, 3.2) * R.uniform(.5, 1.); q = int(r) + 1; ys, xs = slice(max(0, cy - q), min(H, cy + q + 1)), slice(max(0, cx - q), min(W, cx + q + 1)); y, x = np.mgrid[ys, xs]
        on = np.hypot(x - cx, (y - cy) * 1.15) < r; base = 1.9 + min(k * 3.2, 1.3) + R.uniform(-.35, .35)
        lum[ys, xs] = np.where(on, base - (y - cy) / r * 1.15 - (x - cx) / r * .3, lum[ys, xs])
    on = lum > -.9; edge = np.zeros_like(on); edge[2:] = on[:-2]; im[edge & ~on] *= .62
    im[on] = MOSS[dots(lum, MOSS)][on]
    name = f"qt_wall_{part['name']}"
    Image.fromarray(im.clip(0, 255).astype(np.uint8)).convert("RGBA").save(ART / f"{name}.png"); SIZES[name] = PPM
    json.dump({"high": high, "s": [round(float(x), 4) for x in s], "stones": out}, open(ART / f"{name}.json", "w"))
    return H / PPM


def cut(name, a, ramp, glow):
    on = a >= 0; im = np.zeros((*a.shape, 4), np.uint8); c = ramp[np.clip(a, 0, len(ramp) - 1)]; im[..., :3] = np.where(on[..., None], c, c[on].mean(0)); im[..., 3] = on * 255
    Image.fromarray(im).save(ART / f"{name}.png"); Image.fromarray((on * glow).astype(np.uint8)).save(ART / f"{name}.glow.png"); SIZES[name] = PPM


def green():
    for n in range(3):                                                                  # 담쟁이 잎 한 장(세 갈래)
        y, x = np.mgrid[-6:7, -6:7].astype(float); r, q = np.hypot(x, y), np.arctan2(x, y)
        a = np.where(r < 4.1 + 2.0 * np.cos(q * 3) * (r > 1), 2, -1); a[(a > 0) & (x < -y * .3)] = 3; a[(a > 0) & (np.abs(x) < .6)] = 4; a[(a > 0) & (y < -2)] += 1; a[(a > 0) & (x > 2)] -= 1
        cut(f"qt_ivy{n}", np.minimum(a, 4), IVY[n], 130)
    a = np.full((40, 56), -1)                                                            # 고사리: 활처럼 휜 잎줄기 다섯
    for k, w in enumerate([-24, -14, -3, 11, 23]):
        for t in np.linspace(0, 1, 60):
            cx, cy = 28 + w * t, 39 - (34 - abs(w) * .55) * np.sin(t * 1.9) ; L = int(6 * np.sin(np.pi * min(t * .9 + .12, 1)))
            for d in range(-L, L + 1):
                i, j = int(cx + d * .35), int(cy + abs(d) * .55 + d * .5 * np.sign(w or 1))
                if int(t * 60) % 3 and 0 <= i < 56 and 0 <= j < 40: a[j, i] = 4 if d == 0 else 3 if d < 0 else 2 if t > .35 else 1
    cut("qt_fern", a, IVY[0], 90)
    R = np.random.default_rng(77)
    for n in range(2):                                                                  # 키 큰 풀 한 무더기
        a = np.full((44, 40), -1)
        for _ in range(34):
            o, w, h, c = R.normal(20, 5), R.normal(0, 9), R.uniform(16, 42), R.integers(1, 4)
            for t in np.linspace(0, 1, 60):
                i, j = int(o + w * t * t), int(43 - h * t)
                if 0 <= i < 40 and 0 <= j < 44: a[j, i] = min(4, c + (t > .6)); 
                if t < .5 and 0 <= i + 1 < 40 and 0 <= j < 44: a[j, i + 1] = c - 1
        cut(f"qt_grass{n}", a, IVY[n], 150)
    a = np.full((5, 16), -1); a[2, 1:15] = 2; a[1, 4:10] = 3; a[3, 7:13] = 1; cut("qt_glint", a, hexes("56727c 8ba3a2 c4cfc4 f6e0a4"), 200)      # 배수로 물비늘
    y, x = np.mgrid[:48, :48]; r = np.hypot(x - 23.5, y - 23.5) / 23 + (mottle(48, 48, .16, .16, 9) - .5) * .9; b = (np.tile(BAYER, (12, 12)) + .5) / 16
    for n, k in enumerate([1.15, .8, .5]):                                              # 김과 연기: 갈수록 성기다
        v = np.clip((1 - r) * 1.7, 0, 1) * k; cut(f"qt_puff{n}", np.where(v > b, np.clip((2.6 - y / 24 + v).astype(int), 0, 3), -1), hexes("6e4e5a 8a6670 a8847e c4a08a"), 160)
    for n in range(2):                                                                  # 이끼 덩이: 마감돌 끝과 담 밑에 도톰하게 앉는다
        l = np.full((18, 40), -1.); y, x = np.mgrid[:18, :40].astype(float)
        for _ in range(60):
            cx = R.normal(20, 7); cy = R.uniform(4 + abs(cx - 20) * .5, 17); r = R.uniform(2., 3.6); on = np.hypot(x - cx, (y - cy) * 1.1) < r; l = np.where(on, 3.4 - cy * .12 - (y - cy) / r * 1.1, l)
        cut(f"qt_moss{n}", np.where(l > -.9, dots(l, MOSS), -1), MOSS, 60)
    for n in range(3):                                                                  # 늘푸른나무 잎 다발
        a = np.full((44, 44), -1)
        for _ in range(46):
            q, r = R.uniform(0, 6.28), 17 * R.random() ** .55; cy, cx = 22 + np.sin(q) * r, 22 + np.cos(q) * r; e = R.uniform(0, 3.14); y, x = np.mgrid[:44, :44]
            u, w = (x - cx) * np.cos(e) + (y - cy) * np.sin(e), -(x - cx) * np.sin(e) + (y - cy) * np.cos(e); on = (u / 4.6) ** 2 + (w / 2.) ** 2 < 1; c = int(np.clip(R.integers(0, 3) + n * .6 - (cy - 22) / 14, 0, 3)); a[on] = c; a[on & (w < -.4)] = c + 1
        cut(f"qt_pine{n}", a, IVY[0], 120)


def draw():
    d = json.load(open(ROOT / "game/pixel/midway1.json")); road = np.array(d["road"], float)
    road = np.r_[road[road[:, 0] < -67.79], np.array(d["east"]["road"], float)]
    for k, p in enumerate(d["walls"] + [d["east"]["wall"], d["east"]["wall2"]]):      # 뒤의 것은 목욕탕과 두부 가게 건너편, 네거리 건너편
        line = np.array(p["line"], float); s = np.r_[0, np.cumsum(np.hypot(*np.diff(line[:, :2], axis=0).T))]; xs = np.linspace(line[0, 0], line[-1, 0], 80); ry = np.interp(xs, road[:, 0], road[:, 1])
        p["low"] = float(ry.min()) - .42; p["road"] = (np.interp(xs, line[:, 0], s), ry); p["holes"] = [(float(np.interp(h[0], line[:, 0], s)), h[1]) for h in p.get("holes") or []]
        wall(p, 300 + k)
    for k, p in enumerate(d["east"]["corner"]):      # 네거리 빈터를 받치는 축대. 밑은 길이 아니라 foot 의 두 높이를 잇는다
        line = np.array(p["line"], float); long = float(np.hypot(*(line[-1, :2] - line[0, :2]))); p["low"] = min(p["foot"]) - .05; p["road"] = (np.array([0., long]), np.array(p["foot"]) + .35); p["holes"] = []
        wall(p, 320 + k)
    for k, p in enumerate(d["east"]["plot"]):      # 의원 동쪽 텃밭의 돌담 넷(QuietPlot.gd)
        line = np.array(p["line"], float); s = np.r_[0, np.cumsum(np.hypot(*np.diff(line[:, :2], axis=0).T))]; p["low"] = min(p["foot"]) - .05; p["road"] = (np.array([0., s[-1]]), np.array(p["foot"]) + .4)
        p["holes"] = [(float(np.interp(h[0], line[:, 0], s)), h[1]) for h in p.get("holes") or []]; wall(p, 330 + k)
    for k, p in enumerate(d["east"]["path"] + d["east"]["camphor"] + d["east"]["bank"] + d["east"]["gate"] + d["east"]["spring"]):      # 샘물 자리의 축대 여덟(QuietSpring.gd), 흰 이층집 밑의 높은 축대 둘(QuietGate.gd), 학교 앞길의 돌담 셋(QuietPath.gd)과 녹나무 쉼터 밑의 둘(QuietCamphor.gd), 학교 밑 축대의 둘(QuietBank.gd)
        line = np.array(p["line"], float); long = float(np.hypot(*np.diff(line[:, :2], axis=0).T).sum()); p["low"] = min(p["foot"]) - .05; p["road"] = (np.array([0., long]), np.array(p["foot"]) + .4); p["holes"] = []; wall(p, 340 + k)
    green()
