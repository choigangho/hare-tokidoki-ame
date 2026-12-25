"""길가에 세워 둔 차. 상표가 없고 특정 차종이 아니다. 앞이 +x, 바퀴 밑이 z=0, 네 바퀴 가운데가 원점이다.

옆모습 곡선(보닛·창턱·지붕)과 위에서 본 곡선(앞뒤가 둥글게 좁아짐)으로 겉면을 만들고, 창·등·문 틈은 같은 겉면에서 조금 띄워 얹는다.
"""
import math
import numpy as np
from street_lib import paint, prop, supersample
from street_mouth import word
from street_signs import wear


class Car:
    def __init__(s, p, far, L, W, f, b, R, top, belt, sill=.20, round_=(.42, .30), nose=.10, tail=.05, tuck=.115):
        """top·belt: (x, z) 목록. f·b: 앞뒤 바퀴의 x. round_: 앞뒤 모서리를 둥글리는 길이."""
        s.p, s.far, s.L, s.W, s.f, s.b, s.R, s.sill, s.nose, s.tail, s.tuck = p, far, L, W / 2, f, b, R, sill, nose, tail, tuck
        s.x0, s.x1 = b - (L - (f - b)) * .44, 0.; s.x1 = s.x0 + L; s.rf, s.rb = round_
        s.top_, s.belt_ = np.array(top, float), np.array(belt, float); s.arch = R + .055; s.holes = []; s.top_holes = []; s.back = None

    @staticmethod
    def curve(P, x):
        """점을 지나되 넘치지 않는 부드러운 곡선."""
        X, Y = P[:, 0], P[:, 1]; d = np.diff(Y) / np.diff(X); m = np.zeros(len(X)); m[0], m[-1] = d[0], d[-1]
        for i in range(1, len(X) - 1): m[i] = 0 if d[i - 1] * d[i] <= 0 else 2 * d[i - 1] * d[i] / (d[i - 1] + d[i])
        x = min(max(x, X[0]), X[-1]); i = min(np.searchsorted(X, x, 'right') - 1, len(X) - 2); h = X[i + 1] - X[i]; t = (x - X[i]) / h
        return (2 * t ** 3 - 3 * t ** 2 + 1) * Y[i] + (t ** 3 - 2 * t ** 2 + t) * h * m[i] + (-2 * t ** 3 + 3 * t ** 2) * Y[i + 1] + (t ** 3 - t ** 2) * h * m[i + 1]

    def top(s, x): return s.curve(s.top_, x)
    def belt(s, x): return min(s.curve(s.belt_, x), s.top(x) - .035)

    def low(s, x):
        z = s.sill + .035 * max(0, (abs(x - (s.x0 + s.x1) / 2) - s.L * .40) / (s.L * .1))
        for c in (s.f, s.b):
            if abs(x - c) < s.arch: z = max(z, s.R + math.sqrt(s.arch ** 2 - (x - c) ** 2))
        return z

    def plan(s, x):
        t = max(0, (x - s.x1 + s.rf) / s.rf, (s.x0 + s.rb - x) / s.rb); return 1 - .36 * min(t, 1) ** 2.6 - .02 * ((x - (s.x0 + s.x1) / 2) / (s.L / 2)) ** 2

    def half(s, x, z):
        """높이 z 에서 차체의 반폭. 창턱 아래는 불룩하고 위는 안으로 기운다."""
        b = s.belt(x); w = s.W * s.plan(x)
        if z <= b: return w * (1 - .055 * abs((z - .62) / .45) ** 2.2)
        k = (z - b) / max(.55, 1e-3); return w * (1 - .055 * abs((b - .62) / .45) ** 2.2) - s.tuck * k ** 1.25 * (1 if s.top(x) - b > .1 else .5)

    def warp(s, x, y, z):
        """범퍼가 나오고 위는 눕도록 앞뒤를 민다. 가운데가 모서리보다 조금 나온다."""
        a = max(0, (x - s.x1 + s.rf) / s.rf); c = max(0, (s.x0 + s.rb - x) / s.rb); h = np.clip((z - .48) / .5, 0, 1.2); u = np.clip((.36 - z) / .2, 0, 1); q = 1 - min(1, (abs(y) / (s.W * .66)) ** 2)
        return (x + (a ** 1.5 * (.035 * q - s.nose * h ** 1.4 - .05 * u)) - (c ** 1.5 * (.030 * q - s.tail * h ** 1.4 - .04 * u)), y, z)

    def side(s, x, z, sgn, off=0.):
        y = s.half(x, z) + off; ex = off * (1 if x > s.x1 - .22 else -1 if x < s.x0 + .16 else 0); q = s.warp(x, y, z); return (q[0] + ex, sgn * q[1], q[2])

    def over(s, x, u, off=0.):
        """지붕과 보닛 겉면. u 는 -1..1."""
        t = s.top(x); y = s.half(x, t - .012); r = .055 + .02 * (t > 1.2); z = t - .012 + (1 - abs(u) ** 2.6) * r * min(1, (t - s.belt(x)) * 4 + .4); q = s.warp(x, y * u, z)
        g = (s.top(x + .02) - s.top(x - .02)) / .04; n = math.hypot(1, g); return (q[0] - off * g / n, q[1], q[2] + off / n)

    def stations(s, m):
        X = list(np.linspace(s.x0, s.x1, m)) + [s.x0 + s.rb * t for t in (.04, .1, .2, .32)] + [s.x1 - s.rf * t for t in (.03, .08, .16, .28)] + [v for v in s.top_[:, 0]]
        X += [v for h in s.holes + s.top_holes for v in h[:2]]
        for c in (s.f, s.b): X += [c + s.arch * math.cos(a) for a in np.linspace(0, math.pi, 9 if s.far else 21)] + [c + s.arch * 1.0005, c - s.arch * 1.0005]
        X = sorted(v for v in X if s.x0 <= v <= s.x1); out = [X[0]]
        for v in X[1:]:
            if v - out[-1] > .0004: out.append(v)
        return out

    def grid(s, mat, G, flip=False, uv=None, skip=None):
        G = np.asarray(G, float); a, b = G.shape[:2]; F = []
        for i in range(a - 1):
            for j in range(b - 1):
                if skip and skip(i, j): continue
                k = [i * b + j, (i + 1) * b + j, (i + 1) * b + j + 1, i * b + j + 1]; k = k[::-1] if flip else k; F += [k[0], k[1], k[2], k[0], k[2], k[3]]
        s.p.add(mat, G.reshape(-1, 3), F, uv or [(j / (b - 1), 1 - i / (a - 1)) for i in range(a) for j in range(b)], smooth=True)

    def body(s, mat='body_paint'):
        X = s.stations(14 if s.far else 54); lo, hi = (4, 2) if s.far else (12, 7); L = s.L
        lift = lambda x, j: s.belt(x) + (s.top(x) - .012 - s.belt(x)) * j / hi
        if s.holes: # 창이 뚫린 줄은 창의 아래와 위에 맞춘다. 창 줄은 다섯 칸이다.
            hi = 7; lift = lambda x, j: s.top(x) - .012 if j == hi else (lambda b, t: b + (t - b) * (j - 1) / 5)(s.belt(x) + .024, max(s.top(x) - s.brow, s.belt(x) + .026))
        gone = lambda i, j: any(h[0] - 1e-3 < X[j] and X[j + 1] < h[1] + 1e-3 for h in s.holes) and lo < i < lo + 6
        for sg in (-1, 1):
            G = [[s.side(x, s.low(x) + (s.belt(x) - s.low(x)) * j / lo, sg) for x in X] for j in range(lo + 1)]
            G += [[s.side(x, lift(x, j), sg) for x in X] for j in range(1, hi + 1)]
            uv = [((x - s.x0) / L, 1 - np.clip(g[2] / 1.7, 0, 1)) for r in G for x, g in zip(X, r)]; s.grid(mat, G, sg < 0, uv, gone)
        U = np.linspace(-1, 1, 7 if s.far else 21); U = np.array(sorted(set(U) | {k * h[2] for h in s.top_holes for k in (-1, 1)})); T = [[s.over(x, u) for u in U] for x in X]
        open_ = lambda i, j: any(h[0] - 1e-3 < X[i] and X[i + 1] < h[1] + 1e-3 and abs(U[j]) < h[2] + 1e-3 and abs(U[j + 1]) < h[2] + 1e-3 for h in s.top_holes)
        s.grid(mat, T, False, [((x - s.x0) / L, .05 + .1 * abs(u)) for x in X for u in U], open_)
        for x, fl in ((s.x0, False), (s.x1, True)): # 앞뒤 막음
            zs = np.concatenate([np.linspace(s.low(x), s.belt(x), lo + 1), np.linspace(s.belt(x), s.top(x) - .012, hi + 1)[1:]]); u = np.linspace(-1, 1, 7 if s.far else 21); shut = None
            if s.back and not fl: # 뒷유리가 막음 면까지 내려온다.
                zs = np.array(sorted(set(zs) | {s.back})); k = s.top_holes[1][2]; u = np.array(sorted(set(u) | {-k, k})); shut = lambda i, j: zs[min(i, len(zs) - 1)] > s.back - 1e-3 and max(abs(u[j]), abs(u[j + 1])) < k + 1e-3
            G = [[s.warp(x, s.half(x, z) * v, z) for v in u] for z in zs]; G.append([s.over(x, v) for v in u]); s.grid(mat, G, fl, None, shut)

    def patch(s, mat, x0, x1, lo, hi, off=.004, nx=20, nz=6, sides=(-1, 1)):
        """옆면에 얹는 조각. lo·hi 는 x 를 받아 높이를 준다."""
        nx, nz = (max(4, nx // 3), max(2, nz // 2)) if s.far else (nx, nz); X = np.linspace(x0, x1, nx + 1)
        for sg in sides: s.grid(mat, [[s.side(x, lo(x) + (max(hi(x), lo(x) + .0005) - lo(x)) * j / nz, sg, off) for x in X] for j in range(nz + 1)], sg < 0)

    def shield(s, mat, x0, x1, u, off=.009, nx=12):
        if s.back and x0 < s.x0: # 차체 끝에서 꺾여 막음 면으로 내려오는 뒷유리
            k = u(x0) if callable(u) else u; x0 = s.x0; U = np.linspace(-k, k, 17); Z = np.linspace(s.back, s.top(x0) - .012, 6)
            s.grid(mat, [[(lambda q: (q[0] - off, q[1], q[2]))(s.warp(x0, s.half(x0, z) * v, z)) for v in U] for z in Z] + [[s.over(x0, v, off) for v in U]], False)
        X = np.linspace(x0, x1, 4 if s.far else nx); U = np.linspace(-1, 1, 5 if s.far else 17); s.grid(mat, [[s.over(x, v * (u(x) if callable(u) else u), off) for v in U] for x in X])

    def end(s, mat, front, y0, y1, z0, z1, off=.004, n=8, uv=False):
        """앞뒤 막음 면에 얹는 네모 조각."""
        x, sg = (s.x1, 1) if front else (s.x0, -1); G = []
        for z in np.linspace(z0, z1, 3 if s.far else 6): G.append([(lambda q: (q[0] + sg * off, q[1], q[2]))(s.warp(x, y, z)) for y in np.linspace(y0, y1, n + 1)])
        s.grid(mat, G, front)

    def seam(s, pts, r=.0034, mat='gap'):
        if s.far: return
        fine = [pts[0]]
        for a, b in zip(pts, pts[1:]): m = max(1, int(math.dist(a, b) / .035)); fine += [(a[0] + (b[0] - a[0]) * i / m, a[1] + (b[1] - a[1]) * i / m) for i in range(1, m + 1)]
        pts = fine
        for sg in (-1, 1): s.p.path(mat, [s.side(x, z, sg, .0006) for x, z in pts], r, n=4, bend=.0005, steps=2)

    def handle(s, x, z, mat='body_paint'):
        """문 손잡이와 그 뒤의 오목한 그늘."""
        s.patch('gap', x - .085, x + .075, lambda v: z - .022 + .5 * (v - x) ** 2, lambda v: z + .022 - .5 * (v - x) ** 2, .002, 8, 2)
        if not s.far:
            for sg in (-1, 1): s.p.path(mat, [s.side(x - .10, z, sg, .004), s.side(x - .085, z, sg, .028), s.side(x + .075, z, sg, .028), s.side(x + .09, z, sg, .004)], .0105, n=8, bend=.02)

    def cabin(s, sides, front, rear, brow, seats, dash, floor=.42, slope=None, back=None):
        """창 뒤를 비우고 좌석과 운전대를 놓는다. sides: 옆창의 (x0, x1), front·rear: 앞뒤 유리의 (x0, x1, 폭), back: 막음 면까지 내려온 뒷유리의 아래 높이, seats: 등받이의 x.

        멀리서 쓰는 모형과 그림자는 속을 채운 채 둔다. slope: 뒤쪽이 비스듬한 옆창의 (x0, x1, 윗선)."""
        if s.far: return
        s.holes, s.top_holes, s.brow, s.back, p = list(sides), [front, (max(rear[0], s.x0),) + rear[1:]], brow, back, s.p
        p.mat('pane', '#0b1011', .06, alpha=.36); p.mat('seat', '#4b4a48', .95); p.mat('dash', '#222425', .75); p.mat('lining', '#77746d', .95, double=True); p.mats['body_paint']['double'] = True
        s.patch('lining', slope[0], slope[1], slope[2], lambda x: s.top(x) - brow, .0, 12) if slope else None
        w = s.W - .09; a, b = rear[0] + .10, front[1] - .02; top = max(s.top_[:, 1]) - .055
        p.box('dash', a + .22, b - .10, -w + .04, w - .04, floor - .02, floor); s.patch('lining', a, b, lambda x: max(floor, s.low(x)) - .02, lambda x: s.belt(x) + .015, -.035, 24, 3)
        p.box('lining', rear[1] + .12, front[0] - .10, -w * .78, w * .78, top - .006, top)
        def slab(mat, line, y0, y1): # 옆모습을 폭 방향으로 밀어 만든다.
            c = np.mean(line, axis=0); ring = lambda y, k: np.array([(c[0] + (q[0] - c[0]) * k, y, c[1] + (q[1] - c[1]) * k) for q in line]); p.loft(mat, [ring(y0, .90), ring(y0 + .025, 1), ring(y1 - .025, 1), ring(y1, .90)])
        for i, x in enumerate(seats):
            h = floor + .30
            for y in (-1, 1):
                y0, y1 = sorted((y * .045, y * (w - .10))) if i == 0 else sorted((y * .004, y * (w - .06)))
                slab('seat', [(x + .10, h - .10), (x + .02, h - .06), (x - .16, h + .47), (x - .13, h + .53), (x - .07, h + .53), (x - .02, h + .46), (x + .12, h + .02)], y0, y1)
                slab('seat', [(x + .02, h - .12), (x + .02, h + .03), (x + .42, h + .07), (x + .50, h + .03), (x + .48, h - .12)], y0, y1)
                m = (y0 + y1) / 2; slab('seat', [(x - .17, h + .56), (x - .19, h + .67), (x - .16, h + .72), (x - .10, h + .71), (x - .08, h + .57)], m - .12, m + .12); [p.seg('steel', (x - .12, m + k, h + .50), (x - .13, m + k, h + .60), .005) for k in (-.05, .05)]
        # 계기판과 운전대, 뒷거울
        z = s.belt(dash) + .02; p.rbox('dash', dash - .16, b + .10, -w + .02, w - .02, z - .26, z - .01, r=.05, seg=3); p.rbox('dash', dash - .12, dash + .10, -.52, -.18, z - .05, z + .055, r=.03, seg=3)
        c = np.array((dash - .30, -.35, z - .01)); t = np.array((.42, 0, .91)); R = .175; e = np.array((t[2], 0, -t[0]))
        p.path('dash', [c + R * (math.cos(k) * e + math.sin(k) * np.array((0, 1, 0))) for k in np.linspace(0, 2 * math.pi, 33)], .013, n=8, bend=.001, steps=2)
        p.seg('dash', c - t * .02, c + np.array((.24, 0, -.10)), .030, n=10); [p.bar('dash', c, c + R * (math.cos(k) * e + math.sin(k) * np.array((0, 1, 0))), .03, .012) for k in (math.pi / 2, -math.pi / 2, 0)]
        q = np.array(s.over(front[0] + .06, 0)) - (.05, 0, .07); p.rbox('dash', q[0] - .012, q[0] + .012, -.11, .11, q[2] - .032, q[2] + .032, r=.01, seg=2)

    @property
    def glazing(s): return 'glass' if s.far else 'pane'

    def wheels(s, style, seed):
        p = s.p; n = 14 if s.far else 44; R = s.R
        for cx in (s.f, s.b):
            for sg in (-1, 1):
                y = sg * (s.W - .115)
                # 바퀴 집
                A = np.linspace(-.15, math.pi + .15, 8 if s.far else 22); s.grid('well', [[(cx + s.arch * math.cos(a), sg * (s.W - d), R + s.arch * math.sin(a)) for a in A] for d in (.045, .36)]); p.box('well', cx - s.arch, cx + s.arch, min(sg * (s.W - .36), sg * (s.W - .37)), max(sg * (s.W - .36), sg * (s.W - .37)), .16, R + s.arch)
                # 차체 가장자리의 말린 테
                if not s.far: p.path('body_paint', [s.side(cx + s.arch * math.cos(a), R + s.arch * math.sin(a), sg, -.002) for a in np.linspace(.0, math.pi, 26) if R + s.arch * math.sin(a) >= s.sill], .007, n=6, bend=.001, steps=2)
                with p.at(cx, y, R, pitch=90 if sg < 0 else -90):
                    r = R * .66
                    p.lathe('tire', [(r, -.080), (R * .93, -.085), (R * .985, -.068), (R, -.045), (R, .045), (R * .985, .068), (R * .94, .083), (R * .80, .088), (r + .006, .078), (r, .070)], n=n, cap1=False)
                    if not s.far:
                        for k in (-.030, 0, .030): p.ring('well', (0, 0, k), R - .001, .0035, axis='z', n=n, m=4)
                        p.ring('tire', (0, 0, .087), R * .87, .0025, axis='z', n=n, m=4)
                    if style == 'cap': # 구멍 난 바퀴 덮개
                        p.lathe('rim', [(r, .060), (r + .004, .080), (r - .008, .088), (r * .86, .080), (r * .80, .086), (r * .30, .096), (r * .26, .090), (r * .24, .098), (.001, .100)], n=n)
                        for k in range(9 if not s.far else 0): a = 2 * math.pi * k / 9; q = np.array((math.cos(a), math.sin(a), 0)); t = np.array((-q[1], q[0], 0)); V = [q * r * .80 - t * .020 + (0, 0, .0895), q * r * .80 + t * .020 + (0, 0, .0895), q * r * .52 + t * .010 + (0, 0, .0945), q * r * .52 - t * .010 + (0, 0, .0945)]; p.add('well', V, [0, 1, 2, 0, 2, 3], [(0, 0)] * 4)
                    else:
                        p.lathe('rim', [(r, .060), (r + .004, .082), (r - .006, .086), (r - .014, .070), (r - .020, .010), (.05, .006), (.001, .006)], n=n); p.lathe('well', [(r - .021, .012), (.001, .012)], n=n, cap0=False); m = 5 if style == 'five' else 10
                        for k in range(m):
                            a = 2 * math.pi * k / m
                            for e in ((-.10, .10) if style == 'five' else (0,)): p.bar('rim', (.030 * math.cos(a + e * 3), .030 * math.sin(a + e * 3), .066), ((r - .008) * math.cos(a + e), (r - .008) * math.sin(a + e), .068), .020 if style == 'five' else .017, .022)
                        p.lathe('rim', [(.050, .050), (.050, .074), (.036, .080), (.001, .081)], n=n // 2)
                        for k in range(0 if s.far else 5): a = 2 * math.pi * k / 5 + .3; p.cyl('well', .036 * math.cos(a), .036 * math.sin(a), .072, .0805, .006, n=6)
        p.box('well', s.x0 + .22, s.x1 - .28, -s.W + .16, s.W - .16, .17, .30); p.path('steel', [(s.x0 + .06, -s.W * .52, .235), (s.x0 + .55, -s.W * .50, .225)], .024, n=8)

    def plate(s, front, z, yellow, text, y=0.):
        def art(d, k):
            ink = '#25262a' if yellow else '#28523c'; d.rounded_rectangle([0, 0, 200 * k, 100 * k], 8 * k, fill='#c19c1f' if yellow else '#cfcfc6'); word(d, k, '朝霧 580', 100, 22, 25, ink, .3); word(d, k, text[0], 22, 66, 26, ink, .3); word(d, k, text[1], 116, 66, 54, ink, .8, wide=150)
        s.p.mat('plate', '#ffffff', .4, tex=wear(supersample((200, 100), art, 2), 77, .05, .12)); x, sg = (s.x1, 1) if front else (s.x0, -1); q = s.warp(x, 0, z)[0] + sg * .022; s.p.face('plate', (q, y - .165 * sg, z - .0825), (0, sg, 0), (0, 0, 1), .33, .165, fit=True); s.p.box('gap', *sorted((q - sg * .002, q - sg * .03)), y - .17, y + .17, z - .087, z + .087)


def head_art():
    """앞등 속. 어두운 바탕에 반사판 둘과 주황 깜빡이."""
    def go(d, k):
        d.rectangle([0, 0, 300 * k, 128 * k], fill='#6f7678')
        for x, r in ((112, 50), (208, 46)):
            for i, c in enumerate(('#3a3f41', '#b4babb', '#8b9293', '#c9cecd', '#5f676a', '#d9dcd8')): q = r - i * r * .155; d.ellipse([(x - q) * k, (64 - q) * k, (x + q) * k, (64 + q) * k], fill=c)
        d.polygon([(0, 0), (52 * k, 0), (30 * k, 128 * k), (0, 128 * k)], fill='#9a6a34'); d.line([(0, 6 * k), (300 * k, 6 * k)], fill='#a9afaf', width=5 * k); d.line([(0, 122 * k), (300 * k, 122 * k)], fill='#3c4244', width=6 * k)
    return supersample((300, 128), go, 2)


def tail_art():
    def go(d, k):
        d.rectangle([0, 0, 128 * k, 128 * k], fill='#6f110d')
        for i in range(16): d.line([(0, i * 8 * k), (128 * k, i * 8 * k)], fill='#861711', width=3 * k); d.line([(i * 8 * k, 0), (i * 8 * k, 128 * k)], fill='#5c0d0a', width=k)
        d.rectangle([0, 0, 128 * k, 128 * k], outline='#3b0a08', width=6 * k); d.ellipse([34 * k, 26 * k, 94 * k, 86 * k], outline='#9a221a', width=5 * k)
    return supersample((128, 128), go, 2)


def car_mats(p, tone, seed, metal=.0, inside='#0c0f11'):
    p.mat('body_paint', '#ffffff', .24, metal, tex=paint(tone, seed, 512, streak=.10, dirt=.30, edge=0, fade=.035)); p.mat('glass', inside, .06); p.mat('gap', '#0d0e0e', .8); p.mat('well', '#111212', .95, double=True); p.mat('tire', '#1b1c1c', .92); p.mat('rim', '#ffffff', .4, .4, tex=paint('#8c8f91', seed + 1, 128, streak=.1, dirt=.35, edge=0)); p.mat('steel', '#6d7070', .45, .4); p.mat('trim', '#1b1d1e', .55); p.mat('red', '#ffffff', .12, tex=tail_art()); p.mat('amber', '#a85a1c', .15); p.mat('clear', '#ffffff', .08, .1, tex=head_art()); p.mat('bright', '#9da1a2', .22, .45)


def mirror(c, x, z, out=.15):
    for sg in (-1, 1):
        q = np.array(c.side(x, z, sg)); a = q + (0, sg * out * .72, .055); c.p.path('trim', [q - (0, sg * .02, 0), q + (0, sg * .05, .01), a], .016, n=6)
        from street_lib import oval
        c.p.loft('body_paint', [oval(a + (dx, 0, 0), (0, 1, 0), (0, 0, 1), w, h, 10 if c.far else 22, 3) for dx, w, h in ((.075, .03, .025), (.055, .070, .055), (0, .085, .070), (-.045, .086, .072), (-.052, .080, .066))]); c.p.face('glass', a + (-.0535, sg * .070, -.055), (0, -sg, 0), (0, 0, 1), .14, .11)


def wiper(c, front, y, L=.42, x=None):
    if c.far: return
    if front: a = np.array(c.over(x, y / c.W, .012)); b = np.array(c.over(x - .18, (y + L) / c.W * .9, .014))
    else: a = np.array(c.over(x, y / c.W, .012)); b = np.array(c.over(x + .05, (y + L) / c.W, .014))
    c.p.path('trim', [a, (a + b) / 2 + (0, 0, .006), b], .006, n=5, bend=.05); c.p.seg('trim', a - (0, 0, .015), a + (0, 0, .012), .014, n=10)


@prop('avenue_car_white', '흰 소형차. 뒤가 둥글고 길이 3.62 m, 높이 1.52 m. 뒷등이 유리 옆에 높이 달렸다. 앞이 +x')
def _(p, far):
    car_mats(p, '#c6c7c2', 1701)
    c = Car(p, far, 3.62, 1.67, 1.24, -1.20, .285, [(-1.95, .93), (-1.86, 1.02), (-1.70, 1.30), (-1.55, 1.42), (-1.25, 1.475), (-.5, 1.52), (.15, 1.495), (.42, 1.42), (.80, 1.20), (1.12, 1.01), (1.36, .95), (1.62, .84), (1.80, .70)], [(-2, .90), (-1.4, .97), (-.6, .945), (.6, .90), (1.05, .89), (1.8, .64)], round_=(.55, .42), nose=.09, tail=.07, tuck=.135)
    c.cabin([(-1.42, -1.02), (-.96, -.12), (-.06, .86)], (.36, 1.02, .90), (-1.86, -1.50, .80), .075, (-.05, -.98), .84, .36, (-1.42, -1.16, lambda x: c.belt(x) + .122 + (x + 1.42) * 2.2), 1.03)
    c.body(); c.wheels('cap', 1703); t = lambda x: c.top(x) - .075; b = lambda x: c.belt(x) + .022
    for x0, x1 in ((-1.42, -1.02), (-.96, -.12), (-.06, .86)): c.patch(c.glazing, x0, x1, b, (lambda x, x0=x0: min(t(x), b(x) + (x - x0) * 2.2 + .10)) if x0 < -1.2 else t)
    c.patch('trim', -.12, -.06, b, t, .0045, 2); c.patch('trim', -1.02, -.96, b, t, .0045, 2)
    c.shield(c.glazing, .36, 1.02, lambda x: .90); c.shield(c.glazing, -1.86, -1.50, lambda x: .80); c.shield('trim', 1.02, 1.14, .92, .003)
    # 뒷등은 창 옆 모서리를 감고 앞등은 크고 둥글다.
    c.patch('red', -1.90, -1.62, lambda x: .84 + .05 * ((x + 1.76) / .14) ** 2, lambda x: 1.035 - .09 * ((x + 1.78) / .14) ** 2, .008, 12); c.patch('bright', -1.885, -1.80, lambda x: .875, lambda x: .925, .0105, 5, 2)
    c.patch('clear', 1.34, 1.655, lambda x: .615 + .06 * ((x - 1.5) / .16) ** 2, lambda x: min(.80 - .09 * ((x - 1.48) / .17) ** 2, c.top(x) - .04), .006, 14); c.patch('amber', 1.30, 1.37, lambda x: .64, lambda x: .68, .007, 4, 2)
    c.end('trim', True, -.42, .42, .30, .43, .006); c.end('trim', True, -.30, .30, .60, .64, .006); c.end('gap', False, -.55, .55, .545, .553, .003); c.end('trim', False, -.50, .50, .255, .30, .005); c.end('bright', False, -.24, .24, .80, .825, .010)
    for sg in (-1, 1): c.end('red', False, sg * .50 - .035, sg * .50 + .035, .40, .43, .006)
    c.seam([(.92, .93), (.93, .70), (.80, .50), (.72, .27), (-.10, .27), (-.11, .55), (-.09, .92)]); c.seam([(-.09, .92), (-.11, .55), (-.10, .27), (-.70, .27), (-.93, .60), (-1.0, .93)]); c.seam([(1.14, .87), (1.35, .82), (1.60, .74)])
    for x in (.02, -.86): c.handle(x, 0.860, 'body_paint')
    c.patch('trim', -.80, .80, lambda x: .235, lambda x: .275, .006, 14, 2)
    mirror(c, .80, .95); c.plate(False, .47, False, ('あ', '27-14')); c.plate(True, .44, False, ('あ', '27-14')); wiper(c, True, -.52, .5, 1.05); wiper(c, True, .02, .48, 1.05); wiper(c, False, -.05, .30, -1.83)


@prop('avenue_van_black', '검은 미니밴. 길이 4.62 m, 높이 1.84 m. 앞이 +x')
def _(p, far):
    car_mats(p, '#17191c', 1711, .15)
    c = Car(p, far, 4.62, 1.72, 1.46, -1.36, .325, [(-2.21, 1.02), (-2.16, 1.20), (-2.06, 1.62), (-1.95, 1.77), (-1.6, 1.82), (0, 1.84), (.70, 1.80), (.98, 1.70), (1.42, 1.30), (1.66, 1.10), (1.90, 1.03), (2.20, .93), (2.41, .78)], [(-2.3, .98), (-1.5, 1.05), (0, 1.03), (1.2, .98), (1.6, .96), (2.41, .72)], round_=(.52, .30), nose=.08, tail=.05, tuck=.12)
    c.cabin([(-2.02, -1.12), (-1.05, -.10), (-.03, .84), (.90, 1.40)], (.92, 1.56, .91), (-2.17, -2.02, .84), .085, (.28, -.62, -1.50), 1.34, .50, back=1.14)
    c.body(); c.wheels('five', 1713); t = lambda x: c.top(x) - .085; b = lambda x: c.belt(x) + .022
    for x0, x1 in ((-2.02, -1.12), (-1.05, -.10), (-.03, .84), (.90, 1.40)): c.patch(c.glazing, x0, x1, b, t)
    for x in (-1.085, -.065, .87): c.patch('trim', x - .035, x + .035, b, t, .0045, 2)
    c.shield(c.glazing, .92, 1.56, .91); c.shield(c.glazing, -2.17, -2.02, .84); c.shield('trim', 1.56, 1.70, .93, .003); c.shield('body_paint', -2.02, -1.86, .74, .030, 4)
    c.patch('red', -2.19, -2.03, lambda x: .82, lambda x: 1.16, .008, 8); c.patch('bright', -2.185, -2.06, lambda x: .93, lambda x: .98, .0105, 5, 2)
    c.patch('clear', 1.98, 2.36, lambda x: .70 + .04 * (2.36 - x), lambda x: min(.865 - .06 * (x - 2.0), c.top(x) - .04), .006, 14); c.patch('amber', 1.93, 1.99, lambda x: .76, lambda x: .81, .007, 4, 2)
    c.end('trim', True, -.50, .50, .30, .46, .006); c.end('bright', True, -.50, .50, .66, .675, .010); c.end('trim', True, -.50, .50, .675, .74, .007); c.end('bright', True, -.50, .50, .74, .752, .010); c.end('bright', False, -.40, .40, .985, 1.015, .010); c.end('trim', False, -.55, .55, .26, .32, .005)
    c.seam([(1.36, 1.0), (1.36, .75), (1.08, .52), (1.02, .27), (-.06, .27), (-.07, .6), (-.065, 1.02)]); c.seam([(-.07, .6), (-.06, .27), (-.92, .27), (-1.10, .75), (-1.09, 1.03)]); c.seam([(-1.10, .955), (-2.0, .935)], .005); c.seam([(1.68, .95), (2.0, .92), (2.30, .82)])
    for x in (.06, -.18): c.handle(x, 0.930, 'bright')
    c.patch('bright', -1.0, 1.0, lambda x: .30, lambda x: .312, .012, 14, 2); mirror(c, 1.26, 1.03, .17); c.plate(False, .62, False, ('む', '40-83')); c.plate(True, .45, False, ('む', '40-83')); wiper(c, True, -.62, .6, 1.60); wiper(c, True, .0, .55, 1.60)


@prop('avenue_van_beige', '차고 안의 은빛 도는 베이지 경승합차. 길이 3.39 m, 높이 1.76 m, 뒷문에 노란 번호판. 앞이 +x')
def _(p, far):
    car_mats(p, '#a89d93', 1721, .15)
    c = Car(p, far, 3.39, 1.475, 1.22, -1.20, .275, [(-1.67, 1.0), (-1.655, 1.2), (-1.59, 1.60), (-1.50, 1.71), (-1.1, 1.75), (.3, 1.76), (.72, 1.70), (.95, 1.58), (1.24, 1.22), (1.40, 1.02), (1.56, .95), (1.72, .80)], [(-1.7, 1.0), (0, .99), (1.1, .94), (1.72, .74)], round_=(.36, .20), nose=.07, tail=.03, tuck=.085)
    c.cabin([(-1.50, -.84), (-.77, .02), (.09, .74), (.80, 1.22)], (.78, 1.32, .91), (-1.655, -1.56, .84), .085, (.16, -.82), 1.12, .46, back=1.0)
    c.body(); c.wheels('ten', 1723); t = lambda x: c.top(x) - .085; b = lambda x: c.belt(x) + .022
    for x0, x1 in ((-1.50, -.84), (-.77, .02), (.09, .74), (.80, 1.22)): c.patch(c.glazing, x0, x1, b, t)
    for x in (-.805, .055, .77): c.patch('trim', x - .035, x + .035, b, t, .0045, 2)
    c.shield(c.glazing, .78, 1.32, .91); c.shield('trim', 1.32, 1.42, .92, .003); c.shield(c.glazing, -1.655, -1.56, .84); c.end('glass', False, -.42, .42, .985, 1.02, .005)
    c.patch('red', -1.665, -1.54, lambda x: .72, lambda x: .93, .008, 8); c.end('red', False, -.475, -.36, .75, .92, .008, 3); c.end('red', False, .36, .475, .75, .92, .008, 3); c.patch('bright', -1.66, -1.58, lambda x: .80, lambda x: .84, .0105, 5, 2)
    c.patch('clear', 1.40, 1.67, lambda x: .64, lambda x: min(.82, c.top(x) - .04), .006, 12); c.end('trim', True, -.40, .40, .30, .45, .006); c.end('bright', True, -.34, .34, .66, .70, .008); c.end('gap', False, -.47, .47, .505, .513, .003); c.end('bright', False, -.20, .20, .90, .925, .012); c.end('trim', False, -.44, .44, .25, .30, .005)
    c.seam([(1.12, .96), (1.12, .75), (.92, .52), (.86, .27), (.06, .27), (.05, .97)]); c.seam([(.05, .97), (.06, .27), (-.74, .27), (-.82, .7), (-.81, .98)]); c.seam([(-.82, .91), (-1.52, .90)], .005)
    for x in (.16, -.08): c.handle(x, 0.885, 'body_paint')
    mirror(c, 1.05, .99, .15); c.plate(False, .72, True, ('ぬ', '61-05')); c.plate(True, .44, True, ('ぬ', '61-05')); wiper(c, False, -.08, .30, -1.64); wiper(c, True, -.45, .45, 1.34)


@prop('avenue_car_dark', '짙은 잿빛 세단. 길이 4.36 m, 높이 1.45 m. 앞이 +x')
def _(p, far):
    car_mats(p, '#27292b', 1731, .05)
    c = Car(p, far, 4.36, 1.69, 1.36, -1.24, .305, [(-2.01, .80), (-1.93, .96), (-1.75, 1.01), (-1.42, 1.04), (-1.05, 1.24), (-.70, 1.40), (-.2, 1.45), (.28, 1.42), (.55, 1.33), (1.02, 1.03), (1.30, .97), (1.90, .87), (2.14, .77), (2.35, .66)], [(-2.1, .76), (-1.6, .93), (-.5, .93), (.9, .90), (1.3, .88), (2.35, .60)], round_=(.55, .40), nose=.10, tail=.06, tuck=.14)
    c.cabin([(-1.12, -.24), (-.17, .82)], (.42, 1.04, .90), (-1.38, -.80, .86), .07, (-.02, -.74), .86, .27)
    c.body(); c.wheels('ten', 1733); t = lambda x: c.top(x) - .07; b = lambda x: c.belt(x) + .02
    for x0, x1 in ((-1.12, -.24), (-.17, .82)): c.patch(c.glazing, x0, x1, b, t)
    c.patch('trim', -.24, -.17, b, t, .0045, 2); c.shield(c.glazing, .42, 1.04, .90); c.shield('trim', 1.04, 1.16, .92, .003); c.shield(c.glazing, -1.38, -.80, .86)
    c.patch('red', -1.96, -1.62, lambda x: .70, lambda x: .87, .008, 10); c.end('red', False, -.50, -.30, .71, .85, .008, 3); c.end('red', False, .30, .50, .71, .85, .008, 3); c.patch('clear', 1.86, 2.27, lambda x: .60 + .05 * (2.27 - x), lambda x: min(.745, c.top(x) - .04), .006, 14)
    c.end('trim', True, -.46, .46, .28, .40, .006); c.end('trim', True, -.38, .38, .52, .61, .006); c.end('bright', True, -.38, .38, .56, .568, .012); c.end('bright', False, -.28, .28, .85, .87, .010)
    c.seam([(.86, .92), (.88, .70), (.90, .48), (.84, .27), (-.20, .27), (-.21, .92)]); c.seam([(-.21, .92), (-.20, .27), (-.76, .27), (-.95, .62), (-1.15, .92)]); c.seam([(1.20, .87), (1.60, .84), (2.05, .75)])
    for x in (-.06, -1.0): c.handle(x, 0.843, 'bright')
    mirror(c, .78, .94); c.plate(False, .55, False, ('そ', '19-72')); c.plate(True, .44, False, ('そ', '19-72')); wiper(c, True, -.55, .55, 1.06)
