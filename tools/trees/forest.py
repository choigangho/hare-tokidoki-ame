"""신사 뒤 숲의 나무와 바닥 식물 모형.

    python3 tools/trees/forest.py [출력 폴더(기본 game/generated/forest)]

그림은 twigs.py 와 floor.py 가 만든 것을 게임에서 입힌다. 정점 색은 (그늘, 흔들림, 가지마다 다른 박자, 잎이면 1).
"""
import math, os, sys
import numpy as np
from PIL import Image, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_trees import write_glb, nz, UP

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
FAR = False      # 먼 자리에 세울 가벼운 모형을 만드는 중인지
RELIEF = None     # 바로 앞에 설 줄기를 만드는 중이면 껍질 높이 그림


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


class Mesh:
    def __init__(s):
        s.v, s.i, s.n = [], [], 0

    def add(s, P, N, UV, C, I):
        s.v.append((P, N, UV, C)); s.i.append(np.asarray(I).ravel() + s.n); s.n += len(P)

    def done(s):
        P, N, UV, C = [np.concatenate([v[k] for v in s.v]).astype("<f4") for k in range(4)]
        return P, N, UV, C, np.concatenate(s.i).astype("<u4")


def path(p0, d, length, n, rng, rise=0.0, wander=.12):
    """d 쪽으로 자라며 조금씩 휘는 선. rise 는 끝이 위(+)나 아래(-)로 굽는 정도."""
    p = np.array(p0, float); d = nz(np.array(d, float)); out = [p.copy()]
    for k in range(n):
        d = nz(d + rng.normal(0, wander, 3) + UP * rise / n); p = p + d * length / n; out.append(p.copy())
    return np.array(out)


def smooth(pts, m):
    """제어점을 매끈한 선으로."""
    pts = np.asarray(pts, float); q = np.vstack([2 * pts[0] - pts[1], pts, 2 * pts[-1] - pts[-2]]); out = []
    for i in range(1, len(q) - 2):
        a, b, c, d = q[i - 1:i + 3]
        for t in np.arange(m) / m:
            out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out + [q[-2]])


def tube(m, pts, rad, sides, wrap, tall, shape=None, sway=0., phase=0., ao=1.):
    """관. shape(각도, 높이, 반지름) 으로 단면을 바꾼다."""
    pts = np.asarray(pts, float); rad = np.asarray(rad, float)
    if FAR:
        if rad[0] < .022: return
        sides = max(4, sides // 6); keep = np.unique(np.r_[np.arange(0, len(pts), 3), len(pts) - 1]); pts, rad = pts[keep], rad[keep]
    n = len(pts)
    t = unit(np.gradient(pts, axis=0)); a = np.zeros_like(t)
    a[0] = nz(np.cross(t[0], [.3, .1, 1.] if abs(t[0][2]) < .9 else [1., 0, 0]))
    for i in range(1, n): a[i] = nz(a[i - 1] - t[i] * np.dot(a[i - 1], t[i]))
    b = np.cross(t, a)
    th = np.linspace(0, 2 * math.pi, sides + 1)[None, :]
    R = np.repeat(rad[:, None], sides + 1, 1)
    if shape is not None: R = shape(th, pts[:, 1:2], R)
    P = pts[:, None] + (np.cos(th)[..., None] * a[:, None] + np.sin(th)[..., None] * b[:, None]) * R[..., None]
    du = np.gradient(P, axis=1); du[:, 0] = du[:, -1] = (P[:, 1] - P[:, -2]) / 2
    N = unit(np.cross(du, np.gradient(P, axis=0))); N *= np.sign(np.sum(N * (P - pts[:, None]), -1, keepdims=True) + 1e-9)
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
    rep = max(1, round(2 * math.pi * np.median(rad[:max(2, n // 3)]) / wrap))
    UV = np.stack(np.broadcast_arrays(th / (2 * math.pi) * rep, s[:, None] / tall), -1)
    w = np.linspace(0, 1, n)[:, None] ** 1.5 * sway
    C = np.stack(np.broadcast_arrays(np.full((n, sides + 1), ao), w, phase, 0.), -1)
    i, k = np.mgrid[:n - 1, :sides]; q = i * (sides + 1) + k; r = q + sides + 1
    m.add(P.reshape(-1, 3), N.reshape(-1, 3), UV.reshape(-1, 2), C.reshape(-1, 4), np.stack([q, q + 1, r, q + 1, r + 1, r], -1))


def cards(m, at, up, right, size, wide, cell, droop, centre, squash, rng, sway, ao=None, nx=2, ny=3):
    """잔가지 그림을 붙인 휜 판. 그림의 아래 가운데가 at 에 붙는다."""
    at, up, right = np.asarray(at, float), unit(np.asarray(up, float)), np.asarray(right, float); k = len(at)
    if FAR:
        # 석 장에 한 장만 남기고 키워 멀리서 같은 두께로 보이게 한다.
        size, droop, sway = [np.broadcast_to(x, (k,))[::3] for x in (size, droop, sway)]; size = size * 1.55
        at, up, right, cell = at[::3], up[::3], right[::3], np.asarray(cell)[::3]; k = len(at); nx, ny = 1, 2
    right = unit(right - up * np.sum(up * right, -1, keepdims=True)); face = np.cross(right, up)
    u = np.linspace(-1, 1, nx + 1); v = np.linspace(0, 1, ny + 1); U, V = np.meshgrid(u, v); U, V = U.ravel(), V.ravel(); g = len(U)
    size = np.broadcast_to(size, (k,))[:, None, None]; droop = np.broadcast_to(droop, (k,))[:, None, None]
    fold = rng.uniform(.05, .28, (k, 1, 1))
    P = at[:, None] + right[:, None] * (U * wide / 2)[None, :, None] * size + up[:, None] * V[None, :, None] * size
    P += face[:, None] * (np.abs(U) ** 1.6)[None, :, None] * fold * size * .5
    P[..., 1] -= (droop * size * (V ** 2)[None, :, None])[..., 0]
    out = unit((P - np.asarray(centre)) / np.asarray(squash))
    f = face[:, None] * np.where(np.sum(face[:, None] * out, -1, keepdims=True) < 0, -1., 1.)
    N = unit(.55 * f + .45 * out + np.array([0, .25, 0]))
    cell = np.asarray(cell); flip = np.where(rng.uniform(size=k) < .5, -1., 1.)[:, None]
    UV = np.stack([(cell % 2)[:, None] * .5 + .25 + flip * U[None] * .247, (cell // 2)[:, None] * .5 + .498 - V[None] * .496], -1)
    depth = np.linalg.norm((P - np.asarray(centre)) / np.asarray(squash), axis=-1)
    shade = np.clip(.45 + .55 * depth ** 1.5, .4, 1) if ao is None else ao[0] + (ao[1] - ao[0]) * V[None] * np.ones((k, 1))
    ph = np.repeat(rng.uniform(size=(k, 1)), g, 1)
    C = np.stack([shade, (.35 + .65 * V[None]) * np.broadcast_to(sway, (k,))[:, None], ph, np.ones((k, g))], -1)
    i, j = np.mgrid[:ny, :nx]; q = (i * (nx + 1) + j).ravel(); r = q + nx + 1
    I = np.stack([q, q + 1, r, q + 1, r + 1, r], -1).ravel()
    m.add(P.reshape(-1, 3), N.reshape(-1, 3), UV.reshape(-1, 2), C.reshape(-1, 4), (np.arange(k)[:, None] * g + I[None]).ravel())


def roots(m, rng, R, count, reach, wrap, tall):
    for k in range(count):
        a = 2 * math.pi * (k + rng.uniform(-.3, .3)) / count; L = reach * rng.uniform(.55, 1.1)
        p = [np.array([math.cos(a), 0, math.sin(a)]) * R * .75 + UP * R * .55]
        for j in range(1, 7):
            a += rng.normal(0, .22); step = np.array([math.cos(a), 0, math.sin(a)]) * L / 6
            q = p[-1] + step; q[1] = R * .42 * (1 - j / 6) ** 1.6 - .03 - .10 * (j / 6) ** 2 + rng.normal(0, .012); p.append(q)
        s = smooth(p, 4); t = np.linspace(0, 1, len(s))
        tube(m, s, R * rng.uniform(.26, .4) * (1 - .8 * t) * (1 + .12 * np.sin(t * 19 + k)), 9, wrap, tall, ao=.85)


def trunk(m, rng, H, R, top, sides, wrap, tall, flare, lean, step=.22, lump=.03, groove=0., bark="bark_sugi"):
    ys = np.concatenate([[-.5], np.arange(-.15, 1.6, .11), np.arange(1.6, 5, step), np.arange(5, H, .8), [H]])
    if RELIEF is not None: ys = np.concatenate([[-.5], np.arange(-.15, 3.4, .022), np.arange(3.4, 6, .07), np.arange(6, H, .8), [H]]); sides = 260
    s = ys / H; ph = rng.uniform(0, 6, 8); az = rng.uniform(0, 6)
    pts = np.stack([lean * H * .5 * s ** 2 * math.cos(az) + .10 * np.sin(s * 5 + ph[0]) * s, ys, lean * H * .5 * s ** 2 * math.sin(az) + .10 * np.sin(s * 4 + ph[1]) * s], -1)
    rad = R * (1 - (1 - top) * np.clip(s, 0, 1) ** .85)
    def shape(th, y, r):
        f = np.exp(-np.maximum(y, 0) / (R * 1.35))
        lobe = .5 + .5 * np.cos(5 * th + ph[2] + .5 * np.sin(2 * th + ph[3]))
        fl = 1 + flare * f * (.25 + 1.2 * lobe ** 1.7)
        return r * fl * (1 + lump * (np.sin(3 * th + y * .7 + ph[4]) + .6 * np.sin(7 * th - y * .4 + ph[5]) + .5 * np.sin(11 * th + y * 1.9 + ph[6])) - groove * np.abs(np.sin(17 * th + 1.1 * np.sin(y * .8 + ph[7]) + .7 * np.sin(y * 2.3 + 3 * th))) ** .5)
    def rough(th, y, r):
        """껍질 그림의 높낮이만큼 실제로 파고, 밑동에는 이끼가 뭉쳐 솟는다."""
        r = shape(th, y, r); skin = RELIEF[bark]; n = len(skin); rep = max(1, round(2 * math.pi * np.median(rad[:max(2, len(rad) // 3)]) / wrap))
        s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])[:, None] / tall
        h = skin[((s % 1) * n).astype(int) % n, ((th / (2 * math.pi) * rep) % 1 * n).astype(int) % n]
        low = np.clip(1.15 - np.maximum(y, 0) / 1.5 + .35 * np.sin(3 * th + ph[5]) + .2 * np.sin(8 * th + 4 * y), 0, 1); near = np.clip((5.2 - y) / 1.8, 0, 1)
        lump = np.sin(23 * th + 9 * y) * np.sin(31 * y + 5 * th) + .7 * np.sin(47 * th - 21 * y) * np.sin(53 * y + 3)
        return r + near * ((h - .55) * .040 * (1 - .75 * low) + low * (.012 + .008 * lump))
    tube(m, pts, rad, sides, wrap, tall, shape if RELIEF is None else rough)
    return lambda y: (np.array([np.interp(y, ys, pts[:, 0]), y, np.interp(y, ys, pts[:, 2])]), float(np.interp(y, ys, rad)))


def sugi(seed, H, R, bare):
    """삼나무: 곧은 줄기, 위쪽에만 처진 잎가지. 아래에는 말라 죽은 가지 그루터기가 남는다."""
    rng = np.random.default_rng(seed); wood, leaf = Mesh(), Mesh()
    at = trunk(wood, rng, H, R, .10, 120, .50, .95, .55, .02, groove=.045)
    roots(wood, rng, R, 7, 1.7, .4, 1.1)
    for k in range(16):
        y = rng.uniform(2.6, H * bare); p, r = at(y); a = rng.uniform(0, 6.28)
        tube(wood, path(p + np.array([math.cos(a), 0, math.sin(a)]) * r * .8, [math.cos(a), rng.uniform(-.3, .2), math.sin(a)], rng.uniform(.15, .9), 4, rng, -.2), np.linspace(.022, .008, 5), 5, .2, .6, ao=.7)
    A, Uv, Rt, S, D = [], [], [], [], []
    y = H * bare; a = 0.
    while y < H * .985:
        s = (y / H - bare) / (1 - bare); reach = (2.5 * min(1, .45 + 2.6 * s) * (1 - s) ** .75 + .25) * rng.uniform(.75, 1.2)
        a += 2.4 + rng.normal(0, .3); d = np.array([math.cos(a), .10 + .5 * s, math.sin(a)]); p, r = at(y)
        b = path(p, d, reach, 7, rng, -.75 + .5 * s, .07)
        tube(wood, b, np.linspace(.012 + .012 * reach, .006, 8), 5, .2, .6, sway=.35, phase=rng.uniform(), ao=.6)
        for j in range(2, 8):
            side = np.cross(UP, nz(b[j] - b[j - 1]))
            for q in ((-1, 1, 0) if j < 7 else (0,)):
                dr = nz(b[j] - b[j - 1]) * .75 + side * q * .9 + np.array([0, rng.uniform(-.35, .1), 0])
                A.append(b[j]); Uv.append(dr); Rt.append(np.cross(dr, UP) + rng.normal(0, .35, 3)); S.append(rng.uniform(.6, .95) * (1.15 - .35 * s)); D.append(rng.uniform(.2, .5))
        y += rng.uniform(.10, .20) * (1.15 - .5 * s)
    n = len(A); cards(leaf, A, Uv, Rt, S, .8, rng.integers(0, 4, n), D, [0, H * (bare + .45 * (1 - bare)), 0], [2.6, H * (1 - bare) * .55, 2.6], rng, .55)
    return wood, leaf


def broad(seed, H, R, limbs, reach, size, layers=False, low=.35, dense=1., lean=.12, wrap=.6, bark="bark_shii", reaches=1.):
    """넓은 잎 나무. layers 면 단풍처럼 가지가 층층이 눕는다."""
    rng = np.random.default_rng(seed); wood, leaf = Mesh(), Mesh()
    at = trunk(wood, rng, H * .8, R, .22, 32, wrap, 1.2, .6, lean, lump=.045, bark=bark)
    roots(wood, rng, R, 6, 1.5 * R / .25, .4, 1.)
    A, Uv, Rt, S = [], [], [], []
    for k in range(limbs):
        s = (k + rng.uniform(.1, .9)) / limbs; y = H * (low + (.78 - low) * s); a = k * 2.4 + rng.normal(0, .35); p, r = at(y)
        L = reach * (1 - .45 * s) * rng.uniform(.8, 1.15); up = (.15 if layers else .55) + .5 * s
        b = path(p, [math.cos(a), up, math.sin(a)], L, 9, rng, -.35 if layers else -.15, .10); ph = rng.uniform()
        tube(wood, b, r * .55 * np.linspace(1, .16, 10) ** 1.1, 9, .35, .9, sway=.25, phase=ph, ao=.75)
        for j in range(2, 10):
            for q in range(2):
                sd = 1 if (j + q) % 2 else -1; t = nz(b[j] - b[j - 1]); side = np.cross(UP, t)
                d = t * .7 + side * sd * rng.uniform(.6, 1.1) + UP * (rng.uniform(-.08, .14) if layers else rng.uniform(-.2, .7))
                l2 = L * .40 * (1.15 - .07 * j) * rng.uniform(.7, 1.2)
                c = path(b[j], d, l2, 5, rng, -.25, .13); tube(wood, c, np.linspace(.006 + .011 * l2, .004, 6), 5, .2, .6, sway=.5, phase=ph, ao=.7)
                for i in range(1, 6):
                    tt = nz(c[i] - c[i - 1]); s2 = np.cross(UP, tt); m = 2 if rng.uniform() < dense else 1
                    for e in range(m + (i == 5)):
                        sg = (1 if (i + e) % 2 else -1) * (0 if e == 2 else 1)
                        dr = tt * .8 + s2 * sg * rng.uniform(.5, 1.) + UP * (rng.normal(-.05, .10) if layers else rng.normal(.1, .35))
                        # 판의 앞면이 위를 보게 눕힌다
                        A.append(c[i]); Uv.append(dr); Rt.append(np.cross(dr, UP + rng.normal(0, .25 if layers else .55, 3))); S.append(size * rng.uniform(.75, 1.2))
    n = len(A); A = np.array(A); mid = [0, (A[:, 1].min() + A[:, 1].max()) / 2, 0]; ext = [reach * 1.05, np.ptp(A[:, 1]) * .55, reach * 1.05]
    cards(leaf, A, Uv, Rt, S, 1., rng.integers(0, 4, n), rng.uniform(.05, .3, n), mid, ext, rng, .8)
    return wood, leaf


def shrub(seed, H, size):
    rng = np.random.default_rng(seed); wood, leaf = Mesh(), Mesh(); A, Uv, Rt = [], [], []
    for k in range(9):
        a = rng.uniform(0, 6.28); b = path([.05 * math.cos(a), -.05, .05 * math.sin(a)], [math.cos(a) * .55, 1, math.sin(a) * .55], H * rng.uniform(.6, 1.1), 6, rng, .1, .16)
        tube(wood, b, np.linspace(.011, .004, 7), 5, .2, .6, sway=.4, ao=.6)
        for i in range(2, 7):
            for e in range(2):
                d = rng.normal(0, .6, 3) + nz(b[i] - b[i - 1]) * .8 + UP * .2; A.append(b[i]); Uv.append(d); Rt.append(np.cross(d, UP + rng.normal(0, .4, 3)))
    n = len(A); cards(leaf, A, Uv, Rt, rng.uniform(.7, 1.2, n) * size, 1., rng.integers(0, 4, n), rng.uniform(.05, .3, n), [0, H * .4, 0], [H * .8, H * .7, H * .8], rng, .5)
    return wood, leaf


def fern(seed, L, n):
    rng = np.random.default_rng(seed); leaf = Mesh(); k = np.arange(n); a = k * 2.4 + rng.normal(0, .2, n); el = np.radians(rng.uniform(34, 66, n))
    d = np.stack([np.cos(a) * np.cos(el), np.sin(el), np.sin(a) * np.cos(el)], -1); r = np.stack([-np.sin(a), rng.normal(0, .12, n), np.cos(a)], -1)
    cards(leaf, d * .02 - UP * .03, d, r, L * rng.uniform(.65, 1.1, n), .9, rng.integers(0, 4, n), rng.uniform(.38, .62, n), [0, -.3, 0], [1, 1, 1], rng, .45, ao=(.12, 1.), nx=2, ny=7)
    return leaf


def leaflitter(seed, n, spread):
    """바닥에 얇게 흩어진 낙엽. 그림은 litter 4×4 칸이다."""
    rng = np.random.default_rng(seed); m = Mesh(); a = rng.uniform(0, 6.28, n); r = spread * np.sqrt(rng.uniform(0, 1, n))
    for i in range(n):
        c = np.array([r[i] * math.cos(a[i]), rng.uniform(.004, .022), r[i] * math.sin(a[i])]); L = rng.uniform(.05, .095); q = rng.uniform(0, 6.28)
        f = nz(np.array([rng.normal(0, .32), 1, rng.normal(0, .32)])); u = np.array([math.cos(q), 0, math.sin(q)]); u = nz(u - f * np.dot(u, f)); w = np.cross(u, f)
        cup = rng.uniform(-.02, .28) * L; P, N, UV = [], [], []; cell = int(rng.integers(16))
        for v in (0, .5, 1.):
            for h in (-1, 0, 1):
                P.append(c + u * (v - .5) * L + w * h * L * .5 + f * (abs(h) * cup + (v - .5) ** 2 * cup * 1.6)); N.append(nz(f - w * h * cup / L * 1.4))
                UV.append(((cell % 4 + .5 + h * .48) / 4, (cell // 4 + .985 - v * .97) / 4))
        C = np.tile([rng.uniform(.6, 1.), 0, rng.uniform(), 1.], (9, 1)); I = []
        for y in range(2):
            for x in range(2): o = y * 3 + x; I += [o, o + 1, o + 3, o + 1, o + 4, o + 3]
        m.add(np.array(P), np.array(N), np.array(UV), C, I)
    return m


def twigs(seed, n, spread):
    rng = np.random.default_rng(seed); m = Mesh()
    for k in range(n):
        p = np.array([rng.uniform(-spread, spread), .012, rng.uniform(-spread, spread)]); a = rng.uniform(0, 6.28); L = rng.uniform(.15, .8); w = rng.uniform(.003, .010)
        b = path(p, [math.cos(a), 0, math.sin(a)], L, 6, rng, 0, .12); b[:, 1] = .012 + np.abs(b[:, 1] - .012) * .3
        tube(m, b, np.linspace(w, w * .5, 7), 5, .1, .4, ao=.7)
        if L > .4:
            tube(m, path(b[3], [math.cos(a + .7), .12, math.sin(a + .7)], L * .4, 4, rng, -.1, .1), np.linspace(w * .7, w * .35, 5), 5, .1, .4, ao=.7)
    return m


def stone(seed, size, flat):
    """이끼 낄 바위. 여러 평면으로 깎아 모를 남기고 굵은 결을 얹는다."""
    rng = np.random.default_rng(seed); n = 48; th, ph = np.meshgrid(np.linspace(0, 2 * math.pi, 2 * n + 1), np.linspace(0, math.pi, n + 1))
    D = np.stack([np.sin(ph) * np.cos(th), np.cos(ph), np.sin(ph) * np.sin(th)], -1); r = np.full(th.shape, 9.)
    for k in range(22):
        q = nz(rng.normal(0, 1, 3)); h = rng.uniform(.74, 1.02); c = D @ q; r = np.where(c > .05, -np.log(np.exp(-r * 22) + np.exp(-h / np.maximum(c, .05) * 22)) / 22, r)
    for f, w in ((3, .05), (7, .025), (15, .010), (31, .005)):
        a = rng.normal(0, 1, (4, 3)); o = rng.uniform(0, 6, 4); r = r + w * sum(np.sin(f * (D @ nz(v)) + x) for v, x in zip(a, o)) / 2
    P = D * r[..., None] * np.array([1, flat, rng.uniform(.65, .95)]) * size
    dt = np.gradient(P, axis=1); dt[:, 0] = dt[:, -1] = (P[:, 1] - P[:, -2]) / 2
    N = unit(np.cross(dt, np.gradient(P, axis=0))); N *= np.sign(np.sum(N * D, -1, keepdims=True) + 1e-9); N[0] = UP; N[-1] = -UP
    UV = P[..., [0, 2]] / .6; C = np.ones(th.shape + (4,)); C[..., 1] = 0; C[..., 3] = 0; C[..., 0] = np.clip(.6 + P[..., 1] / (size * flat) * .5, .4, 1)
    i, k = np.mgrid[:n, :2 * n]; q = i * (2 * n + 1) + k; s = q + 2 * n + 1; m = Mesh()
    m.add(P.reshape(-1, 3), N.reshape(-1, 3), UV.reshape(-1, 2), C.reshape(-1, 4), np.stack([q, q + 1, s, q + 1, s + 1, s], -1)); return m


def grow(out, far, close=False):
    global FAR, RELIEF
    FAR = far; RELIEF = None
    if close:
        # 껍질 그림(floor.py)의 투명 칸이 높이다. 한 칸보다 작은 결은 법선 그림이 맡으므로 뭉갠다.
        RELIEF = {k: np.asarray(Image.open(os.path.join(out, k + "_Color.png")).getchannel("A").filter(ImageFilter.BoxBlur(3)), float) / 255 for k in ("bark_sugi", "bark_shii", "bark_matsu")}
    things = {}
    for k, (H, R, bare) in enumerate([(21, .42, .40), (24, .52, .46), (18, .31, .36)]): things["sugi%d" % k] = sugi(100 + k, H, R, bare)
    # 신사 숲의 주인인 큰 잣밤나무. 줄기가 굵고 가지가 높이서 갈라진다.
    for k, (H, R, reach, lean) in enumerate([(15., .44, 5.4, .10), (13.5, .34, 4.6, .22), (16.5, .55, 6.0, .06)]): things["oak%d" % k] = broad(210 + k, H, R, 12, reach, .72, low=.40, lean=lean, wrap=.8, dense=.7)
    for k, (H, R, lean) in enumerate([(15., .27, .34), (13., .22, .5)]): things["matsu%d" % k] = broad(220 + k, H, R, 9, 3.0, .62, layers=True, low=.60, lean=lean, wrap=.7, dense=.6, bark="bark_matsu")
    if not close: things["shii0"] = broad(201, 10.5, .30, 9, 4.2, .62)
    if not close: things["shii1"] = broad(202, 8., .21, 8, 3.2, .58, lean=.22)
    if not close: things["momiji0"] = broad(301, 5.6, .11, 8, 2.9, .50, layers=True, low=.30, lean=.25, wrap=.4)
    if not close: things["momiji1"] = broad(302, 4.0, .075, 7, 2.2, .46, layers=True, low=.28, lean=.35, wrap=.3)
    if not far and not close:
        for k in range(2): things["shrub%d" % k] = shrub(400 + k, .7 + .35 * k, .34)
        for k in range(3): things["fern%d" % k] = (None, fern(500 + k, .85 + .14 * k, 9 + k))
        for k in range(3): things["litter%d" % k] = (None, leaflitter(600 + k, 60, .85))
        things["twigs0"] = (twigs(700, 14, 1.1), None); things["twigs1"] = (twigs(701, 9, .9), None)
        for k in range(3): things["stone%d" % k] = (stone(800 + k, .42, [.62, .8, .5][k]), None)
    for name, (wood, leaf) in things.items():
        name += "_far" if far else ("_close" if close else ""); prims = [(j, x.done()) for j, x in enumerate((wood, leaf)) if x]
        write_glb(os.path.join(out, name + ".glb"), [(name, prims)], [], [dict(name="wood"), dict(name="leaf", doubleSided=True)])
        print(name, sum(len(p[1][4]) // 3 for p in prims))


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "game/generated/forest")
    os.makedirs(out, exist_ok=True)
    grow(out, False); grow(out, True); grow(out, False, True)


if __name__ == "__main__":
    main()
