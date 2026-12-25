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
THIN = False     # 그림자를 드리우고 몇 걸음 밖에 설 모형인지. 잎의 수와 자리는 그대로 두고 면만 줄인다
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
    elif THIN:
        # 나무의 잔가지는 잎에 가린다. 대나무와 잔나무 줄기는 가늘어도 남긴다.
        if rad[0] < .008 and wrap > .2: return
        sides = max(3, sides // 3); keep = np.unique(np.r_[np.arange(0, len(pts), 2 if len(pts) < 12 else 3), len(pts) - 1]); pts, rad = pts[keep], rad[keep]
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
    if THIN: nx, ny = 1, 1 if ny < 7 else 3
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


def limb(wood, rng, p, r, a, L, up, size, layers, dense, A, Uv, Rt, S):
    """굵은 가지 하나와 거기서 갈라진 잔가지. 잎 붙일 자리를 A, Uv, Rt, S 에 모은다."""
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


def stem(m, rng, ctrl, R, top, wrap, tall, base, bark="bark_shii"):
    """휘어 오르는 줄기 하나. ctrl 은 지나는 점, base 면 밑동이 벌어진다. 높이 비율로 자리와 굵기를 돌려준다."""
    pts = smooth(ctrl, 40); s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]); near = RELIEF is not None
    at = np.concatenate([np.arange(0, min(4.6, s[-1]), .026 if near else .16), np.arange(min(4.6, s[-1]), s[-1], .30), [s[-1]]])
    pts = np.stack([np.interp(at, s, pts[:, k]) for k in range(3)], -1); t = at / s[-1]; rad = R * (1 - (1 - top) * t ** .9); ph = rng.uniform(0, 6, 8)
    rep = max(1, round(2 * math.pi * np.median(rad[:max(2, len(rad) // 3)]) / wrap)); tone = RELIEF[bark] if near else None
    def shape(th, y, r):
        d = at[:, None] if len(r) == len(at) else np.linspace(0, s[-1], len(r))[:, None]
        # 자라며 생긴 골과 혹
        r = r * (1 + .055 * np.sin(2 * th + d * .5 + ph[0]) + .045 * np.sin(3 * th - d * .8 + ph[1]) + .025 * np.sin(7 * th + d * 1.7 + ph[2]) + .05 * np.sin(d * 2.1 + ph[3]) * np.sin(th + d * .9 + ph[4]))
        f = np.exp(-np.maximum(y, 0) / (R * 1.3)) if base else .22 * np.exp(-d / (R * 1.1))
        r = r * (1 + (1.1 if base else 1.) * f * (.3 + 1.1 * (.5 + .5 * np.cos(5 * th + ph[5] + .6 * np.sin(2 * th))) ** 1.6 if base else f))
        if not near or len(r) != len(at): return r
        n = len(tone); h = tone[((d / tall % 1) * n).astype(int) % n, ((th / (2 * math.pi) * rep) % 1 * n).astype(int) % n]
        low = np.clip(1. - np.maximum(y, 0) / 1.2 + .35 * np.sin(3 * th + ph[5]) + .2 * np.sin(8 * th + 4 * y), 0, 1); lump = np.sin(23 * th + 9 * y) * np.sin(31 * y + 5 * th)
        return r + np.clip((4.4 - d) / 1.5, 0, 1) * min(1., R / .22) * ((h - .55) * .034 * (1 - .75 * low) + low * (.010 + .007 * lump))
    tube(m, pts, rad, int(np.clip(2 * math.pi * R / .0095, 40, 230)) if near else int(np.clip(R * 90, 10, 32)), wrap, tall, shape)
    return lambda q: (np.array([np.interp(q, t, pts[:, k]) for k in range(3)]), float(np.interp(q, t, rad)))


def shiinoki(seed, H, R, fork, leaders, reach, size, lean=.1, sprout=False, limbs=8, low=.42, dense=.7):
    """구실잣밤나무. 낮은 곳에서 두세 갈래로 갈라져 휘며 오른다. sprout 면 베인 그루터기에서 여러 줄기가 돋은 꼴."""
    rng = np.random.default_rng(seed); wood, leaf = Mesh(), Mesh(); A, Uv, Rt, S = [], [], [], []; az = rng.uniform(0, 6.28); tilt = np.array([math.cos(az), 0, math.sin(az)]) * lean
    if R > .15: roots(wood, rng, R * (1.5 if sprout else 1.), 7, 1.7 * R / .25, .4, 1.)
    stems = []; ground = lambda k: np.array([math.cos(az + k * 2.2), 0, math.sin(az + k * 2.2)])
    if not sprout:
        bole = [-.5 * UP, np.zeros(3), tilt * fork * .5 + UP * fork * .55 + rng.normal(0, .05, 3) * [1, 0, 1], tilt * fork * 1.1 + UP * fork]
    for k in range(leaders):
        out = ground(k) * rng.uniform(.22, .42) if leaders > 1 else ground(k) * .10; h = H * rng.uniform(.80, 1.) if k else H; r = R * (1. if k == 0 else rng.uniform(.62, .82))
        if sprout:
            p0 = ground(k) * R * 1.5; c = [p0 * .5 - .4 * UP, p0]; y0 = 0.; r = R * rng.uniform(.7, 1.1)
        else:
            c = list(bole) if k == 0 else [bole[-2] * .35 + bole[-1] * .65, bole[-1] + out * .25 + UP * fork * .10]; y0 = fork
        p = c[-1].copy(); n = 5; d = out + tilt
        for q in range(1, n + 1):
            d = d * .80 + rng.normal(0, .11, 3) * [1, 0, 1] + tilt * .12; p = p + (d + UP) * (h - y0) * .84 / n; c.append(p.copy())
        stems.append((stem(wood, rng, c, r, .20, .8, 1.2, k == 0 or sprout), k * 1.3, h, y0 / h))
    for at, turn, h, y0 in stems:
        m = max(4, round(limbs * (1.25 if leaders == 1 else .8)))
        for k in range(m):
            q = (k + rng.uniform(.1, .9)) / m; f = max(low, y0 * .9 + .10); p, r = at(f + (.99 - f) * q)
            L = reach * (1 - .42 * q) * rng.uniform(.7, 1.15) * (.8 if leaders > 1 else 1.)
            limb(wood, rng, p, r, turn + k * 2.4 + rng.normal(0, .4), L, .45 + .6 * q, size, False, dense, A, Uv, Rt, S)
    n = len(A); A = np.array(A); mid = np.array([A[:, 0].mean(), (A[:, 1].min() + A[:, 1].max()) / 2, A[:, 2].mean()]); ext = [np.ptp(A[:, 0]) * .55, np.ptp(A[:, 1]) * .55, np.ptp(A[:, 2]) * .55]
    cards(leaf, A, Uv, Rt, S, 1., rng.integers(0, 4, n), rng.uniform(.05, .3, n), mid, ext, rng, .8)
    return wood, leaf


def bamboo(seed, count, spread, H, R, size):
    """메다케(여자대) 덤불. 가는 줄기가 빽빽이 서서 끝이 휘고, 마디마다 긴 잎이 부채처럼 늘어진다."""
    rng = np.random.default_rng(seed); wood, leaf = Mesh(), Mesh(); A, Uv, Rt, S = [], [], [], []
    for k in range(count):
        a = rng.uniform(0, 6.28); d = spread * math.sqrt(rng.uniform()); h = H * rng.uniform(.55, 1.1); b = rng.uniform(0, 6.28); arch = h * rng.uniform(.10, .38)
        t = np.linspace(0, 1, 9)[:, None]; p = np.array([math.cos(a) * d, -.06, math.sin(a) * d]) + UP * h * (t - .16 * t ** 4) + np.array([math.cos(b), 0, math.sin(b)]) * arch * t ** 2.4
        tube(wood, p, R * np.linspace(1, .3, 9) * rng.uniform(.7, 1.15), 5, .1, .5, sway=.7, phase=rng.uniform(), ao=.75)
        m = max(4, int(h * 5.5))
        for j in range(m):
            q = .30 + .69 * (j + rng.uniform()) / m; c = np.array([np.interp(q, t[:, 0], p[:, i]) for i in range(3)]); g = j * 2.4 + rng.normal(0, .5)
            o = np.array([math.cos(g), rng.uniform(-.1, .75), math.sin(g)]); A.append(c); Uv.append(o); Rt.append(np.cross(o, UP) + rng.normal(0, .5, 3)); S.append(size * rng.uniform(.7, 1.2))
    n = len(A); cards(leaf, A, Uv, Rt, S, 1., rng.integers(0, 4, n), rng.uniform(.25, .7, n), [0, H * .5, 0], [spread + .5, H * .6, spread + .5], rng, 1.)
    return wood, leaf


def tussock(seed, n, L, w):
    """맥문아재비·소엽맥문동 포기. 가는 잎이 뿌리에서 솟아 바깥으로 휘어 눕는다."""
    rng = np.random.default_rng(seed); m = Mesh()
    for k in range(n):
        a = rng.uniform(0, 6.28); o = np.array([math.cos(a), 0, math.sin(a)]); side = np.array([-o[2], 0, o[0]]); l = L * rng.uniform(.55, 1.15); e = rng.uniform(.5, 1.35); root = o * rng.uniform(0, .035) + side * rng.normal(0, .02); ph = rng.uniform()
        P, N, UV, C = [], [], [], []
        for j in range(6):
            t = j / 5; g = e - t * rng.uniform(1.5, 1.9) * (1.15 - e * .3); p = root if j == 0 else p + (o * math.cos(g) + UP * math.sin(g)) * l / 5; p = np.array([p[0], max(p[1], .006), p[2]]); f = nz(UP * math.cos(g) - o * math.sin(g) + UP * .4)
            for sd in (-1, 1): P.append(p + side * sd * w * (1 - t ** 2.5 * .92)); N.append(nz(f + side * sd * .35)); UV.append((.5 + .42 * sd, .98 - .96 * t)); C.append((.35 + .65 * t, t * .5, ph, 1.))
        if THIN: P, N, UV, C = [[x[i] for i in (0, 1, 4, 5, 10, 11)] for x in (P, N, UV, C)]
        I = [i for j in range(2 if THIN else 5) for i in (2 * j, 2 * j + 1, 2 * j + 2, 2 * j + 1, 2 * j + 3, 2 * j + 2)]; m.add(np.array(P), np.array(N), np.array(UV), np.array(C), I)
    return m


def broad(seed, H, R, limbs, reach, size, layers=False, low=.35, dense=1., lean=.12, wrap=.6, bark="bark_shii", reaches=1.):
    """넓은 잎 나무. layers 면 단풍처럼 가지가 층층이 눕는다."""
    rng = np.random.default_rng(seed); wood, leaf = Mesh(), Mesh()
    at = trunk(wood, rng, H * .8, R, .22, 32, wrap, 1.2, .6, lean, lump=.045, bark=bark)
    roots(wood, rng, R, 6, 1.5 * R / .25, .4, 1.)
    A, Uv, Rt, S = [], [], [], []
    for k in range(limbs):
        s = (k + rng.uniform(.1, .9)) / limbs; y = H * (low + (.78 - low) * s); a = k * 2.4 + rng.normal(0, .35); p, r = at(y)
        L = reach * (1 - .45 * s) * rng.uniform(.8, 1.15); up = (.15 if layers else .55) + .5 * s
        limb(wood, rng, p, r, a, L, up, size, layers, dense, A, Uv, Rt, S)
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
        c = np.array([r[i] * math.cos(a[i]), rng.uniform(.004, .045), r[i] * math.sin(a[i])]); L = rng.uniform(.05, .095); q = rng.uniform(0, 6.28)
        f = nz(np.array([rng.normal(0, .5), 1, rng.normal(0, .5)])); u = np.array([math.cos(q), 0, math.sin(q)]); u = nz(u - f * np.dot(u, f)); w = np.cross(u, f)
        cup = rng.uniform(-.05, .45) * L; P, N, UV = [], [], []; cell = int(rng.integers(16))
        for v in (0, .5, 1.):
            for h in (-1, 0, 1):
                P.append(c + u * (v - .5) * L + w * h * L * .5 + f * (abs(h) * cup + (v - .5) ** 2 * cup * 1.6)); N.append(nz(f - w * h * cup / L * 1.4))
                UV.append(((cell % 4 + .5 + h * .48) / 4, (cell // 4 + .985 - v * .97) / 4))
        C = np.tile([rng.uniform(.6, 1.), 0, rng.uniform(), 1.], (9, 1)); I = []
        if THIN: P, N, UV, C, I = [P[i] for i in (0, 2, 6, 8)], [N[4]] * 4, [UV[i] for i in (0, 2, 6, 8)], C[:4], [0, 1, 2, 1, 3, 2]
        for y in range(0 if THIN else 2):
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
    rng = np.random.default_rng(seed); n = 14 if THIN else 48; th, ph = np.meshgrid(np.linspace(0, 2 * math.pi, 2 * n + 1), np.linspace(0, math.pi, n + 1))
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


def grow(out, far, close=False, thin=False):
    global FAR, RELIEF, THIN
    FAR = far; RELIEF = None; THIN = thin
    if close:
        # 껍질 그림(floor.py)의 투명 칸이 높이다. 한 칸보다 작은 결은 법선 그림이 맡으므로 뭉갠다.
        RELIEF = {k: np.asarray(Image.open(os.path.join(out, k + "_Color.png")).getchannel("A").filter(ImageFilter.BoxBlur(3)), float) / 255 for k in ("bark_sugi", "bark_shii", "bark_matsu")}
    things = {}
    for k, (H, R, bare) in enumerate([(21, .42, .40), (24, .52, .46), (18, .31, .36)]): things["sugi%d" % k] = sugi(100 + k, H, R, bare)
    # 신사 숲의 주인인 구실잣밤나무. 늙은 나무, 그루터기에서 돋은 나무, 기운 나무, 한창때 나무.
    for k, a in enumerate([(15., .50, 2.3, 3, 4.6, .70, .10), (12.5, .21, 0., 4, 3.6, .66, .05, True), (13.5, .33, 3.4, 2, 4.2, .68, .30), (11., .22, 1.3, 2, 3.6, .64, .20)]): things["oak%d" % k] = shiinoki(210 + k, *a)
    for k, (H, R, lean) in enumerate([(15., .27, .34), (13., .22, .5)]): things["matsu%d" % k] = broad(220 + k, H, R, 9, 3.0, .62, layers=True, low=.60, lean=lean, wrap=.7, dense=.6, bark="bark_matsu")
    if not close:
        for k, a in enumerate([(8.5, .105, 0., 3, 2.6, .60, .08, True, 6, .50), (7., .085, 1.1, 2, 2.4, .56, .24, False, 7, .52)]): things["shii%d" % k] = shiinoki(201 + k, *a)
        for k, a in enumerate([(4.2, .034, 1., 1, 1.5, .46, .16, False, 7, .30), (2.8, .022, .7, 1, 1.0, .40, .28, False, 6, .28)]): things["young%d" % k] = shiinoki(230 + k, *a)
        if not far:
            for k, a in enumerate([(20, .55, 3.9, .012, .34), (15, .5, 3.0, .010, .32), (16, .42, .85, .005, .24)]): things["take%d" % k] = bamboo(240 + k, *a)
    if not close: things["momiji0"] = broad(301, 5.6, .11, 8, 2.9, .50, layers=True, low=.30, lean=.25, wrap=.4)
    if not close: things["momiji1"] = broad(302, 4.0, .075, 7, 2.2, .46, layers=True, low=.28, lean=.35, wrap=.3)
    if not far and not close:
        for k in range(2): things["shrub%d" % k] = shrub(400 + k, .7 + .35 * k, .34)
        for k in range(3): things["fern%d" % k] = (None, fern(500 + k, .85 + .14 * k, 9 + k))
        for k, (n, L, w) in enumerate([(70, .24, .0024), (46, .30, .0044), (34, .15, .0020)]): things["tuft%d" % k] = (None, tussock(520 + k, n, L, w))
        for k in range(3): things["litter%d" % k] = (None, leaflitter(600 + k, 60, .85))
        things["twigs0"] = (twigs(700, 14, 1.1), None); things["twigs1"] = (twigs(701, 9, .9), None)
        for k in range(3): things["stone%d" % k] = (stone(800 + k, .42, [.62, .8, .5][k]), None)
    if thin: things = {name: pair for name, pair in things.items() if not name.startswith(("fern", "twigs"))}
    for name, (wood, leaf) in things.items():
        name += "_far" if far else "_close" if close else "_thin" if thin else ""; prims = [(j, x.done()) for j, x in enumerate((wood, leaf)) if x]
        write_glb(os.path.join(out, name + ".glb"), [(name, prims)], [], [dict(name="wood"), dict(name="leaf", doubleSided=True)])
        print(name, sum(len(p[1][4]) // 3 for p in prims))


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "game/generated/forest")
    os.makedirs(out, exist_ok=True)
    grow(out, False); grow(out, True); grow(out, False, True); grow(out, False, thin=True)


if __name__ == "__main__":
    main()
