"""돌담에 붙어 사는 것들. 잎 한 장 한 장을 도트로 찍은 판(st_green.png)과, 돌의 굴곡을 따라 기는 줄기와 잎의 자리(이름.green)."""
import math
import numpy as np
from PIL import Image, ImageDraw
import stone
from stone import ART, PPM, W, H, LOFT, TOP, WIDE, SPOT, foot, brow, hexes, put

DOT = 192; SHEET = 384
IVY = [hexes("11201f 1c3629 2b5033 447040 6d934d a3b765"), hexes("141f22 21382f 34543a 53763f 84984b bdbb66"), hexes("2a1a1c 542a22 854029 ad5f33 cf8b45 e3b868")]
FERN = hexes("12231f 1f3f2b 34602f 578238 86a548 bcc968")
DRY = hexes("3a2a20 604429 8c683a b48f50 d5b670 ecd898")
GRASS = hexes("14241c 243f26 3f5f2c 658038 93a14a c4c26a")
spots = {}


def sheet():
    im = np.zeros((SHEET, SHEET, 4), np.uint8); pen = dict(x=1, y=1, row=0)
    def room(name, a):
        h, w = a.shape[:2]
        if pen["x"] + w + 2 > SHEET: pen["x"] = 1; pen["y"] += pen["row"] + 2; pen["row"] = 0
        x, y = pen["x"], pen["y"]; im[y:y + h, x:x + w] = a; spots.setdefault(name, []).append((x, y, w, h)); pen["x"] += w + 2; pen["row"] = max(pen["row"], h)
    r = np.random.default_rng(3)
    def cut(pts, size):      # 여러 점으로 두른 모양을 점으로
        m = Image.new("L", (size * 4, size * 4)); ImageDraw.Draw(m).polygon([(x * size * 4, y * size * 4) for x, y in pts], fill=255); return np.array(m.resize((size, size), Image.BOX)) > 118
    def rgba(m, lv, ramp): o = np.zeros(m.shape + (4,), np.uint8); o[..., :3] = ramp[np.clip(lv, 0, len(ramp) - 1).astype(int)]; o[..., 3] = m * 255; return o
    # 담쟁이: 꼭지가 위, 끝이 아래. 세 갈래 또는 다섯 갈래
    for k in range(9):
        n = 21; lobes = [(0, .56), (1.12, .42), (-1.12, .42)] + ([(2.15, .30), (-2.15, .30)] if k % 3 else []); pts = []
        for a in np.linspace(-math.pi, math.pi, 60, endpoint=False):
            q = max(l * r_ for l, r_ in ((max(0, math.cos((a - c) * 1.5)) ** .95 if abs(a - c) < 1.1 else 0, s) for c, s in lobes)); q = max(q, .24 if abs(a) < 2.8 else .08)
            pts.append((.5 + math.sin(a) * q, .42 + math.cos(a) * q))
        m = cut(pts, n); y, x = np.mgrid[0:n, 0:n]; u, v = (x - n / 2 + .5) / n, (y - .42 * n) / n; lv = np.where(u < 0, 3, 2) + (v < -.12) * 1 - (v > .28) * 1
        vein = (np.abs(u) < .03) | ((np.abs(np.abs(u) - (v + .06) * 1.3) < .035) & (v > -.05)); lv = np.where(vein, lv + 1, lv); edge = m & ~np.roll(m, 1, 0); lv = np.where(edge, lv + 1, lv); low = m & ~np.roll(m, -1, 0); lv = np.where(low, lv - 1, lv)
        room("ivy" if k < 7 else "red", rgba(m, lv, IVY[k % 2 if k < 7 else 2]))
    # 새순: 작고 밝은 잎
    for k in range(2):
        n = 9; y, x = np.mgrid[0:n, 0:n]; m = ((x - 4) / 3.4) ** 2 + ((y - 4) / 4.4) ** 2 < 1; room("bud", rgba(m, 4 + (x < 4) - (y > 6), IVY[1]))
    # 고사리 한 줄기: 밑동이 아래. 가운데 줄기 양옆으로 잔잎
    for k in range(3):
        h, w = 76, 34; a = np.zeros((h, w), int) - 1
        for i in range(4, h - 4, 4):
            t = i / h; span = (math.sin(min(1, (1 - t) * 1.25) * 1.9) ** .8) * (w / 2 - 1) * (1 if t < .8 else .55); span *= 1 if i < h * .86 else .4
            span = (w / 2 - 1) * min(1., t * 1.35 + .04) ** .9 * (1. if t < .80 else max(0, 1 - (t - .80) * 5))
            for s in (-1, 1):
                for j in range(int(span)):
                    yy = i - int(j * .5) ; 
                    for q in range(3 if j < span * .45 else 2 if j < span * .85 else 1):
                        if 0 <= yy + q < h: a[yy + q, w // 2 + s * (j + 1) - (s > 0)] = (3 if s < 0 else 2) + (q == 0) + (j > span * .75) - (j < 2)
        a[4:, w // 2 - 1] = 1; room("fern", rgba(a >= 0, a, FERN))
    # 풀 한 포기
    for k in range(5):
        h, w = 66, 70; a = np.zeros((h, w), int) - 1; ramp = DRY if k == 4 else GRASS
        for b in range(26 if k < 4 else 20):
            x = w / 2 + r.normal(0, 6); lean = r.normal(0, .75) + (x - w / 2) * .03; tall = r.uniform(.45, .98) * (h - 2); tone = int(r.integers(1, 5)); 
            for i in range(int(tall)):
                t = i / tall; xx = x + lean * tall * .42 * t * t; yy = h - 1 - i * (1 - .18 * abs(lean) * t); wide = 2 if t < .62 else 1
                for q in range(wide):
                    if 0 <= int(xx) + q < w and yy >= 0: a[int(yy), int(xx) + q] = min(5, tone + (t > .55) + (q == 0) - (t < .18) * 2)
        room("grass", rgba(a >= 0, np.maximum(a, 0), ramp))
    # 돌 틈의 작은 들꽃(흰 잎이 분홍으로 시든다)
    for k in range(3):
        n = 11; y, x = np.mgrid[0:n, 0:n] - 5; d = np.hypot(x, y); ang = np.arctan2(y, x); m = d < 3.3 + 1.9 * (np.cos(ang * 8) > -.15); pet = hexes(["a98f9b d9c8c4 f3ead9 fff8e6", "9a6078 cf93a0 ecc3bd f8e2d3", "a98f9b d9c8c4 f3ead9 fff8e6"][k])
        o = rgba(m, 2 + (y < 0) - (y > 3), pet); c = d < 1.9; o[c, :3] = (222, 160, 62); o[(d < 1.9) & (y > 0), :3] = (176, 108, 44); room("daisy", o)
    # 줄기 결과 떨어진 잎
    s = np.zeros((40, 4, 4), np.uint8); s[..., 3] = 255; s[..., :3] = hexes("3a2a26 5d4434 84634a 2a1f20")[np.array([1, 2, 1, 3])][None]; s[::7, 1, :3] = (110, 86, 62); room("stem", s)
    s = np.zeros((20, 12, 4), np.uint8); s[..., 3] = 255; s[..., :3] = hexes("4c4d4a 6d6d64 8f8d7f b3ad98")[np.array([1, 1, 2, 2, 3, 2, 2, 1, 1, 0, 0, 1])][None]; s[13:15] = s[13:15] * [.7, .72, .6, 1]; room("pipe", s)
    y, x = np.mgrid[0:14, 0:14] - 6.5; d = np.hypot(x, y); s = rgba(d < 7, np.where(d > 5, 3, 0), hexes("0c0c12 0c0c12 6d6d64 9a9683")); room("mouth", s)
    Image.fromarray(im).save(ART / "st_green.png")


class Patch:
    def __init__(self): self.p, self.n, self.t, self.c, self.i = [], [], [], [], []
    def quad(self, pts, nrm, name, r, cust, pick=None):
        """pts: 왼위, 오른위, 오른아래, 왼아래. cust: 네 귀의 (흔들림, 때, 밝기, 그늘)"""
        x, y, w, h = spots[name][int(r.integers(len(spots[name]))) if pick is None else pick]; k = len(self.p); flip = r.random() < .5; e = .02
        t = [(x + e, y + e), (x + w - e, y + e), (x + w - e, y + h - e), (x + e, y + h - e)]
        if flip: t = [t[1], t[0], t[3], t[2]]
        self.p += list(pts); self.n += [nrm] * 4 if np.ndim(nrm) == 1 else list(nrm); self.t += [(a / SHEET, b / SHEET) for a, b in t]; self.c += list(cust); self.i += [k, k + 1, k + 2, k, k + 2, k + 3]


def unit(v): v = np.asarray(v, float); return v / max(np.linalg.norm(v), 1e-9)


def grow(w, name):
    sheet(); r = np.random.default_rng(21); g = Patch(); hmap = stone.blur(w.h, 2)
    at = lambda a, x, y: a[int(np.clip((y + LOFT) * PPM, 0, H - 1)), int(np.clip(x * PPM, 0, W - 1))]
    def spot(x, y, lift=0.):
        p, n = w.place(x, y, max(at(hmap, x, y), -.03) + lift); return np.array(p, float), np.array(n, float)
    crest = np.array([next((j for j in range(H) if w.solid[j, i]), H - 1) for i in range(W)]) / PPM - LOFT      # 담 꼭대기
    top = lambda x: float(crest[int(np.clip(x * PPM, 0, W - 1))])
    up3 = np.array([0, 1., 0])

    def leaf(p, n, down, size, sway, phase, tone, shade, kind="ivy"):
        n = unit(n); down = unit(down - n * np.dot(down, n)); rt = np.cross(down, n); a = p - rt * size / 2; b = p + rt * size / 2
        g.quad([a, b, b + down * size, a + down * size], n, kind, r, [(sway, phase, tone, shade)] * 4)

    # ── 담쟁이가 돌을 타고 기는 길. 물길처럼 아래로 흐르되 옆으로 뻗고, 가지를 친다
    def creep(x, y, a, long, size, dense, depth=0):
        q = None; step = .026; n_ = int(long / step)
        for k in range(n_):
            t = k / n_; a += r.normal(0, .20) + (1.57 - a) * .035; x += math.cos(a) * step * 1.0; y += math.sin(a) * step
            if not (.05 < x < WIDE - .05) or y > foot(x) - .03 or y < top(x) - .02: break
            p, n = spot(x, y, .010); 
            if q is not None:
                d = unit(p - q); s = np.cross(d, n) * .0055 * (1 - .6 * t); g.quad([q - s, q + s, p + s, p - s], n, "stem", r, [(0, 0, 1, .8)] * 4)
            q = p
            for side in (-1, 1):
                if r.random() > dense * (1 - .25 * t): continue
                s = size * (1 - .55 * t) * r.uniform(.72, 1.22); off = r.uniform(.2, .75) * s; b = a + side * 1.57; lx, ly = x + math.cos(b) * off, y + math.sin(b) * off
                if not (.03 < lx < WIDE - .03) or ly > foot(lx) - .02: continue
                lift = r.random(); p2, n2 = spot(lx, ly, .012 + .05 * lift); rt = np.cross(up3, n2); nn = unit(n2 + rt * r.normal(0, .30) + up3 * r.uniform(.05, .60)); dn = -up3 + rt * (side * .5 + r.normal(0, .35))
                leaf(p2 - unit(dn) * s * .3, nn, dn, s, .004, r.uniform(0, 6), (.62 + .50 * lift + .16 * math.sin(lx * 7 + ly * 5)) * r.uniform(.9, 1.1), np.clip(at(w.sky, lx, ly) + .25, .4, 1), "red" if r.random() < .004 else "ivy" if t < .93 else "bud")
            if depth < 2 and r.random() < .055: creep(x, y, a + r.choice([-1, 1]) * r.uniform(.5, 1.1), long * r.uniform(.3, .6) * (1 - t * .5), size * .88, dense, depth + 1)

    # ── 담 위에서 늘어진 줄기: 허공에 매달려 바람을 탄다
    def hang(x, long, size):
        y0 = top(x) - .03; p, n = spot(x, y0, .05); q = p + up3 * .02 - n * .06; phase = r.uniform(0, 6); out = r.uniform(.07, .24); hue = .62 + 2.6 * (out - .07) * r.uniform(.8, 1.25); step = .034; drift = r.normal(0, .20); n_ = int(long / step); amp = .13 * long
        for k in range(n_ + 1):
            t = k / n_; e = min(1, k * step / .16); pos = p + n * (out * math.sin(e * 1.57) * (1 - .25 * t)) - up3 * (k * step * (.55 + .45 * e)) + np.cross(up3, n) * (drift * t + .018 * math.sin(k * .55 + phase)); sway = amp * t ** 1.6; last = amp * max(0, (k - 1) / n_) ** 1.6
            s = np.cross(unit(pos - q), n) * .0045; g.quad([q - s, q + s, pos + s, pos - s], n, "stem", r, [(last, phase, 1, .9)] * 2 + [(sway, phase, 1, .9)] * 2)
            for side in (-1, 1):
                if r.random() < .13: continue
                rt = np.cross(up3, n); z = size * (1.05 - .62 * t) * r.uniform(.8, 1.15); nn = unit(n + rt * side * r.uniform(.1, .7) + up3 * r.uniform(.1, .5)); dn = -up3 + rt * side * r.uniform(.5, 1.1)
                leaf(pos + n * .006, nn, dn, z, sway, phase, hue * r.uniform(.88, 1.14) * (.80 + .3 * t), .95, "ivy" if t < .9 else "bud")
            q = pos

    # ── 고사리: 틈에서 활처럼 휘어 나온다
    def fern(x, y, n_, long):
        p, n = spot(x, y, -.02); rt = np.cross(up3, n)
        for k in range(n_):
            a = (k + .5) / n_ * 2 - 1 + r.normal(0, .1); L = long * r.uniform(.7, 1.1) * (1 - .22 * abs(a)); d = unit(n * .75 + rt * a * 1.1 + up3 * (.75 - .35 * abs(a))); pick = int(r.integers(3)); x0, y0, sw, sh = spots["fern"][pick]; wide = L * sw / sh; phase = r.uniform(0, 6); tone = r.uniform(.85, 1.12); q = p; seg = 5; sideway = unit(np.cross(d, up3)) * wide / 2
            for j in range(seg):
                t1 = (j + 1) / seg; d2 = unit(d - up3 * 1.35 * (j / seg) ** 1.1); e = q + d2 * L / seg; k0 = len(g.p); nn = unit(np.cross(sideway, d2)); nn = nn if nn[1] > 0 else -nn
                ta, tb = 1 - t1, 1 - j / seg; g.p += [e - sideway, e + sideway, q + sideway, q - sideway]; g.n += [unit(nn + n * .4)] * 4; g.t += [((x0 + (sw if c else 0)) / SHEET, (y0 + .02 + (sh - .04) * v) / SHEET) for c, v in ((0, ta), (1, ta), (1, tb), (0, tb))]
                g.c += [(.03 * t1 ** 2, phase, tone, .95)] * 2 + [(.03 * (j / seg) ** 2, phase, tone, .55 + .4 * j / seg)] * 2; g.i += [k0, k0 + 1, k0 + 2, k0, k0 + 2, k0 + 3]; q = e

    def tuft(p, n, size, dry=False, tone=1.):
        name_ = "grass"; pick = 4 if dry else int(r.integers(4)); rt = unit(np.cross(up3, n))
        for a in (0.2, 1.75):
            d = rt * math.cos(a) + n * math.sin(a); s = size * r.uniform(.85, 1.1); wv = s * 70 / 66; phase = r.uniform(0, 6)
            g.quad([p - d * wv / 2 + up3 * s, p + d * wv / 2 + up3 * s, p + d * wv / 2, p - d * wv / 2], unit(n * .6 + up3), name_, r, [(.045, phase, tone, 1)] * 2 + [(0, phase, tone, .55)] * 2, pick)

    def daisies(x, y, n_):
        p, n = spot(x, y, .0); rt = np.cross(up3, n)
        for k in range(n_ * 5): dn = -up3 + rt * r.normal(0, 1.1) + n * .3; leaf(p + rt * r.normal(0, .06) - up3 * abs(r.normal(0, .05)) + n * r.uniform(.01, .06), unit(n + up3 * .5 + rt * r.normal(0, .4)), dn, r.uniform(.035, .055), .008, r.uniform(0, 6), r.uniform(.9, 1.15), .85, "bud")
        for k in range(n_):
            o = p + rt * r.normal(0, .085) + up3 * r.normal(-.02, .06) + n * r.uniform(.055, .11); s = r.uniform(.034, .046); nn = unit(n + up3 * .35 + rt * r.normal(0, .25)); b = np.cross(up3, nn); c = np.cross(nn, unit(b)); b = unit(b); g.quad([o - b * s / 2 + c * s / 2, o + b * s / 2 + c * s / 2, o + b * s / 2 - c * s / 2, o - b * s / 2 - c * s / 2], nn, "daisy", r, [(.018, r.uniform(0, 6), 1.05, 1)] * 4)

    # 큰 덩굴은 한쪽 어깨에서 쏟아져 내려오고, 다른 데는 가는 한 줄기만. 나머지는 돌을 보여 준다
    for m, wide, much in SPOT["vines"]:
        for k in range(round(17 * much)):
            x = m + r.normal(0, wide); creep(x, top(x) + .02, 1.57 + r.normal(0, .5), r.uniform(.7, 2.1) * (1 - .30 * min(abs(x - m), 2)), r.uniform(.095, .14), .62)
    for m in SPOT["thin"]:
        for k in range(3): creep(m + k * .16, float(foot(m)) - .06, -1.4 + r.normal(0, .3), r.uniform(.6, 1.2), .07, .6)
    for m, wide, much in SPOT["vines"]:
        for k in range(round(24 * much)): hang(m + r.normal(0, wide * 1.29), r.uniform(.4, 1.0) + .75 * (k % 5 == 0), r.uniform(.08, .115))
    for x in SPOT["hangs"]: hang(x, r.uniform(.35, .75), .066)
    for x, y in w.pipes:      # 물 빠지는 관
        p, n = np.array(w.place(x, y, 0.)[0], float), np.array(w.place(x, y, 0.)[1], float); p = p - n * .06; d = unit(n - up3 * .12); a = np.cross(up3, d); a = unit(a); b = np.cross(d, a); q = p + d * (.10 + max(at(hmap, x, y), at(hmap, x, y + .03), at(hmap, x, y - .04)) + .03); R = .034; N = 10
        for k in range(N):
            c0, c1 = (a * math.cos(6.2832 * j / N) + b * math.sin(6.2832 * j / N) for j in (k, k + 1)); g.quad([q + c0 * R, q + c1 * R, p + c1 * R, p + c0 * R], unit(c0 + c1), "pipe", r, [(0, 0, 1, .9)] * 4)
        q = q + d * .001; g.quad([q - a * R + b * R, q + a * R + b * R, q + a * R - b * R, q - a * R - b * R], d, "mouth", r, [(0, 0, 1, .8)] * 4)
    # 고사리와 들꽃은 젖은 틈에만
    seam = (w.e == 0) & (w.want > .12) & (w.d > .5) & (w.f > .15) & (w.u > .3) & (w.u < WIDE - .3); ys, xs = np.nonzero(seam); done = []
    for k in r.permutation(len(ys)):
        x, y = xs[k] / PPM, ys[k] / PPM - LOFT
        if all(math.hypot(x - a, y - b) > .75 for a, b in done): done.append((x, y)); fern(x, y, int(r.integers(5, 8)), r.uniform(.20, .34))
        if len(done) > 8 * w.many: break
    dry = (w.e == 0) & (w.want < .1) & (w.d > .35) & (w.f > .5) & (w.u > .5) & (np.min([np.abs(w.u - m) for m, _, _ in SPOT["vines"]], 0) > 1.2); ys, xs = np.nonzero(dry); done2 = []
    for k in r.permutation(len(ys)):
        x, y = xs[k] / PPM, ys[k] / PPM - LOFT
        if all(math.hypot(x - a, y - b) > .8 for a, b in done2 + done): done2.append((x, y)); daisies(x, y, int(r.integers(5, 12)))
        if len(done2) > 3 * w.many: break
    # 발치와 꼭대기의 풀
    for k in range(round(23 * WIDE)):
        x = r.uniform(.1, WIDE - .1); p, n = spot(x, top(x) + .02, 0)
        if w.slant[0, int(x * PPM)]: continue
        tuft(p - n * r.uniform(.05, .45) - up3 * .05, n, r.uniform(.18, .34) * (1.45 if math.sin(x * 1.7) > .35 else 1), r.random() < .3, r.uniform(.85, 1.1))
    for k in range(round(7 * WIDE)):
        x = r.uniform(.1, WIDE - .1)
        if math.sin(x * 2.1 + 1) + r.normal(0, .5) < .1: continue
        p, n = spot(x, float(foot(x)) - .02, .0); p[1] = TOP - foot(x); tuft(p + n * r.uniform(.03, .12), n, r.uniform(.12, .30), r.random() < .15, r.uniform(.85, 1.1))
    put(name + ".green", g.p, g.n, g.t, g.c, g.i); print("잎과 줄기", len(g.i) // 6)
