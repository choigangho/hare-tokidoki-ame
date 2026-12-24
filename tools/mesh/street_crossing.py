"""큰 건널목(N312·N319·N321·N314·N313)의 건널판과 턱, 차단기와 경보기, 전차선 철골, 선로 옆 기기.
글과 표지 그림은 지어냈다. xing_base 는 건널목 틀(가로 x = 선로 동북쪽, y = 산 쪽, 원점은 아래쪽 선로 가운데)을 그대로 쓴다.
사진 N312에서 잰 자리를 게임의 두 선로 간격(6.5 m)에 맞췄다."""
import math
import numpy as np
from PIL import Image, ImageDraw
import street_avenue as avenue      # make_street 와 서로 부르므로 이름은 쓸 때 찾는다
from street_lib import noise, oval, paint, prop, supersample
from street_mouth import word
from street_signs import wear

X, Y, Z = np.eye(3)
GAUGE = 1.067
WEST, EAST = -4.12, 2.86          # 건널판의 두 끝
TRACKS = (0., 6.5)
ORANGE, BLACK, YELLOW = '#d8731f', '#262524', '#c9a032'


# ---------------------------------------------------------------- 재질 그림

def steel_plate(seed):
    """마름모 돌기가 닳아 밝아진 무늬 강판의 바탕. 돌기는 모형으로 얹는다."""
    rng = np.random.default_rng(seed); n = 256; a = np.ones((n, n, 3)) * np.array([66, 67, 73.])
    a *= (.80 + .40 * noise(n, n, 40, rng) * .7 + .12 * noise(n, n, 7, rng))[..., None]
    r = np.clip((noise(n, n, 60, rng) * .7 + noise(n, n, 11, rng) * .3 - .60) * 5, 0, 1)[..., None] * .42
    a = a * (1 - r) + np.array([80, 62, 50.]) * r
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def old_timber(seed):
    """기름 먹은 침목 널. 길이 방향이 가로다. 갈라진 금과 못 자리."""
    rng = np.random.default_rng(seed); w, h = 1024, 128
    a = np.ones((h, w, 3)) * np.array([72, 68, 62.])
    grain = np.asarray(Image.fromarray((rng.random((h, 9)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), float) / 255
    a *= (.62 + .55 * grain + .16 * noise(w, h, 6, rng))[..., None]
    im = Image.fromarray(a.clip(0, 255).astype(np.uint8)); d = ImageDraw.Draw(im)
    for _ in range(26):
        x, y = rng.uniform(0, w), rng.uniform(6, h - 6); L = rng.uniform(60, 460); pts = [(x + L * t, y + 5 * math.sin(t * 5 + x)) for t in np.linspace(0, 1, 9)]
        d.line(pts, fill=(38, 34, 30), width=int(rng.integers(1, 4)))
    for _ in range(5): x, y = rng.uniform(30, w - 30), rng.uniform(25, h - 25); d.ellipse([x - 9, y - 9, x + 9, y + 9], fill=(52, 44, 38)); d.ellipse([x - 4, y - 4, x + 4, y + 4], fill=(20, 18, 17))
    return im


def kerb_paint(seed, wet=.5):
    """콘크리트 턱의 노란 칠. 위가 닳아 시멘트가 드러나고 아래는 이끼와 흙때가 탄다."""
    rng = np.random.default_rng(seed); w, h = 1024, 256
    y = np.linspace(0, 1, h)[:, None]; c = np.array([176, 131, 38.]); a = np.ones((h, w, 3)) * c
    a *= (.78 + .34 * noise(w, h, 90, rng) + .14 * noise(w, h, 8, rng))[..., None]
    n = .55 * noise(w, h, 46, rng) + .28 * noise(w, h, 12, rng) + .17 * rng.random((h, w))
    bare = np.clip((n - .60 + .10 * np.exp(-((y - .30) / .10) ** 2)) * 9, 0, 1)[..., None] * .85
    a = a * (1 - bare) + np.array([128, 121, 106.]) * (.8 + .4 * noise(w, h, 5, rng))[..., None] * bare
    s = np.asarray(Image.fromarray((rng.random((5, 90)) ** 2.4 * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), float)[..., None] / 255 * (.25 + .75 * y[..., None]) * .62
    a = a * (1 - s) + np.array([70, 60, 42.]) * s
    m = np.clip((y - .60) / .4, 0, 1) ** 1.3 * (.35 + .9 * noise(w, h, 26, rng)) * wet * 1.2; m = np.clip(m, 0, .92)[..., None]
    a = a * (1 - m) + np.array([58, 60, 34.]) * (.8 + .4 * noise(w, h, 5, rng))[..., None] * m
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def road_paint(base, seed):
    """길바닥 도료. 잔금이 가고 타이어 때가 묻었다."""
    rng = np.random.default_rng(seed); n = 256; c = np.array([int(base[i:i + 2], 16) for i in (1, 3, 5)], float); a = np.ones((n, n, 3)) * c
    a *= (.76 + .30 * noise(n, n, 50, rng) + .12 * noise(n, n, 5, rng))[..., None]; a *= (1 + (rng.random((n, n)) - .5) * .16)[..., None]
    im = Image.fromarray(a.clip(0, 255).astype(np.uint8)); d = ImageDraw.Draw(im)
    for _ in range(9):
        x, y = rng.uniform(0, n, 2); t = rng.uniform(0, 6.28); pts = [(x, y)]
        for _ in range(9): t += rng.normal(0, .55); x += 13 * math.cos(t); y += 13 * math.sin(t); pts.append((x, y))
        d.line(pts, fill=tuple(int(v * .42) for v in c), width=1)
    return im


def tiger(p, name, seed, size=(1024, 256), lean=.9, pitch=.155, base=YELLOW, chips=.16):
    def draw(d, k):
        W, H = size[0] * k, size[1] * k; d.rectangle([0, 0, W, H], fill=base); q = pitch * W
        for i in range(-3, int(1 / pitch) + 3): x = i * q; d.polygon([(x, H), (x + q * .5, H), (x + q * .5 + H * lean, 0), (x + H * lean, 0)], fill=BLACK)
    p.mat(name, '#ffffff', .6, tex=wear(supersample(size, draw, 2), seed, .10, .34, chips))


# ---------------------------------------------------------------- 형태

def sweep(p, mat, line, prof, scale=None):
    """바닥 선을 따라 단면을 민다. prof 는 (왼쪽으로, 위로). scale 은 점마다 높이를 줄이는 값."""
    L = np.asarray(line, float); T = np.gradient(L, axis=0); T[:, 2] = 0; T /= np.linalg.norm(T, axis=1, keepdims=True); N = np.c_[-T[:, 1], T[:, 0], T[:, 2] * 0]
    run = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(L, axis=0), axis=1))]); pr = np.asarray(prof, float)
    v = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pr, axis=0), axis=1))]); v /= v[-1]; m = len(pr); V, UV, F = [], [], []
    for i in range(len(L)):
        k = 1. if scale is None else scale[i]
        for j, (a, b) in enumerate(pr): V.append(L[i] + N[i] * a * (.72 + .28 * k) + Z * (b * k if b > 0 else b)); UV.append((run[i] / 2.6, v[j]))
    for i in range(len(L) - 1):
        for j in range(m - 1):
            q = [i * m + j, (i + 1) * m + j, (i + 1) * m + j + 1, i * m + j + 1]; F += [q[0], q[2], q[1], q[0], q[3], q[2]]
    F = np.array(F).reshape(-1, 3); P = np.array(V)[F]; mid = (L[:, None] + 0).mean(0)
    n = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]); 
    if n[:, 2].sum() < 0: F = F[:, ::-1]
    p.add(mat, V, F, UV, smooth=True)
    for i, flip in ((0, False), (len(L) - 1, True)):
        ring = np.array(V[i * m:(i + 1) * m]); f = []
        for j in range(1, m - 1): f += [0, j + 1, j] if flip else [0, j, j + 1]
        out = T[i] * (1 if flip else -1); g = np.array(f).reshape(-1, 3); w = np.cross(ring[g[:, 1]] - ring[g[:, 0]], ring[g[:, 2]] - ring[g[:, 0]]).sum(0)
        p.add(mat, ring, (g[:, ::-1] if w @ out < 0 else g), [(v[j], v[j]) for j in range(m)])


def dense(pts, step=.09, jitter=.0, seed=0):
    P = np.asarray(pts, float); out = [P[0]]; rng = np.random.default_rng(seed)
    for a, b in zip(P, P[1:]):
        n = max(1, int(np.linalg.norm(b - a) / step)); out += [a + (b - a) * i / n for i in range(1, n + 1)]
    out = np.array(out); out[1:-1, 2] += rng.normal(0, jitter, len(out) - 2) if jitter else 0; return out


def bend(pts, r=.35, n=7):
    """꺾인 점을 둥글린다."""
    P = [np.asarray(q, float) for q in pts]; out = [P[0]]
    for a, b, c in zip(P, P[1:], P[2:]):
        k = min(r, np.linalg.norm(a - b) * .45, np.linalg.norm(c - b) * .45); u, v = b + (a - b) / np.linalg.norm(a - b) * k, b + (c - b) / np.linalg.norm(c - b) * k
        out += [(1 - t) ** 2 * u + 2 * t * (1 - t) * b + t * t * v for t in np.linspace(0, 1, n)]
    return np.array(out + [P[-1]])


def strip(p, mat, pts, w, seed, h=.006, piece=(.55, 1.15), gap=.012, rough=.006):
    """길바닥에 붙은 두꺼운 도료. 군데군데 끊어지고 가장자리가 고르지 않다."""
    rng = np.random.default_rng(seed); L = dense(pts, .05); run = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(L, axis=0), axis=1))]); a = 0.
    T = np.gradient(L, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); N = np.c_[-T[:, 1], T[:, 0], T[:, 0] * 0]
    while a < run[-1] - .05:
        b = min(run[-1], a + rng.uniform(*piece)); t = np.arange(a, b - gap, .06); t = np.append(t, b - gap)
        C = np.stack([np.interp(t, run, L[:, k]) for k in range(3)], 1); M = np.stack([np.interp(t, run, N[:, k]) for k in range(3)], 1); n = len(t)
        l = C + M * (w / 2 + rng.normal(0, rough, n))[:, None]; r = C - M * (w / 2 + rng.normal(0, rough, n))[:, None]; V = np.concatenate([l, r, l + Z * h, r + Z * h]); UV = np.concatenate([np.c_[t, np.zeros(n)], np.c_[t, np.full(n, w)]] * 2) * 1.2; F = []
        for i in range(n - 1):
            for q in ((2 * n + i, 3 * n + i, 3 * n + i + 1, 2 * n + i + 1), (i, 2 * n + i, 2 * n + i + 1, i + 1), (3 * n + i, n + i, n + i + 1, 3 * n + i + 1)): F += [q[0], q[1], q[2], q[0], q[2], q[3]]
        for q in ((0, n, 3 * n, 2 * n), (n - 1, 3 * n - 1, 4 * n - 1, 2 * n - 1)): F += [q[0], q[1], q[2], q[0], q[2], q[3]]
        p.add(mat, V, F, UV); a = b


def lozenges(p, mat, x0, x1, y0, y1, z, pitch=.052):
    """무늬 강판의 돌기. 한 칸 건너 방향이 바뀐다."""
    V, F = [], []; nx, ny = int((x1 - x0) / pitch), int((y1 - y0) / pitch)
    for i in range(nx):
        for j in range(ny):
            c = np.array([x0 + (i + .5) * (x1 - x0) / nx, y0 + (j + .5) * (y1 - y0) / ny, z]); a = .785 if (i + j) % 2 else -.785; u = np.array([math.cos(a), math.sin(a), 0]); w = np.array([-u[1], u[0], 0]); b = len(V)
            V += [c + u * .021, c + w * .0062, c - u * .021, c - w * .0062, c + u * .012 + Z * .0034, c - u * .012 + Z * .0034]
            for f in ((0, 1, 4), (1, 5, 4), (1, 2, 5), (2, 3, 5), (3, 4, 5), (3, 0, 4)): F += [b + k for k in f]
    if V: p.add(mat, V, F, [(.5, .5)] * len(V))


# ---------------------------------------------------------------- 건널판과 턱

@prop('xing_base', '큰 건널목 바닥 한 벌. 원점은 아래쪽 선로 가운데, +x 는 선로 동북쪽, 안쪽(+y)이 산 쪽. 무늬 강판과 침목 널, 노란 턱 다섯, 끊어진 노란 도색')
def _(p, far):
    p.far = far; p.mat('gap', '#17130f', .95); p.mat('plate', '#ffffff', .58, .30, tex=steel_plate(3101)); p.mat('stud', '#6b6d74', .42, .55); p.mat('timber', '#ffffff', .9, tex=old_timber(3102)); p.mat('bolt', '#4c3f36', .6, .5)
    p.mat('line', '#ffffff', .82, tex=road_paint('#c4964c', 3103)); p.mat('kerb', '#ffffff', .88, tex=kerb_paint(3104)); p.mat('flare', '#ffffff', .6, tex=paint('#c8b7a6', 3105, 128, streak=.3, rust=.45, dirt=.3))
    rng = np.random.default_rng(3106); plates = [WEST, -3.60, -2.55, -1.50, -.45, .60, 1.65, 2.34, EAST]
    for t, y in enumerate(TRACKS):
        p.box('gap', WEST - .03, EAST + .03, y - 1.32, y + 1.32, -.05, .003, skip=('-z',))
        for s in (-1, 1):
            r = y + s * (GAUGE / 2 + .0325)
            for a, b in ((r + s * .040, r + s * .235), (r - s * .100, r - s * .285)):      # 레일 바깥 널, 플랜지 홈 안쪽 널
                lo, hi = min(a, b), max(a, b); cut = -.7 + .9 * t + .3 * s
                for u, v in ((WEST, cut), (cut + .008, EAST)):
                    q = rng.uniform(-.003, .003); p.rbox('timber', u + .05, v - .01, lo, hi, -.03, .024 + q, r=.012, seg=1 if far else 2, skip=('-z',))
                    if not far:
                        for x in np.arange(u + .25, v - .1, .92): p.cyl('bolt', x, (lo + hi) / 2 + rng.uniform(-.03, .03), .020 + q, .029 + q, .016, n=7)
            a, b = y + s * .815, y + s * 1.30; cols = [(min(a, b), max(a, b))]
            if s > 0: cols.append((y - .275, y + .275))
            for lo, hi in cols:
                for i, (u, v) in enumerate(zip(plates, plates[1:])):
                    z = .020 + rng.uniform(-.004, .005); tilt = rng.uniform(-.25, .25)
                    with p.at((u + v) / 2, 0, 0, roll=0, pitch=0):
                        w = (v - u) / 2 - .005; p.rbox('plate', -w, w, lo + .006, hi - .006, -.02, z, r=.004, seg=1, skip=('-z',))
                        if not far: lozenges(p, 'stud', -w + .02, w - .02, lo + .025, hi - .025, z)
                if not far: 
                    for u in (WEST + .10, EAST - .10): strip(p, 'line', [(u, lo + .02, .025), (u, hi - .02, .025)], .13, int(rng.integers(1e6)), h=.0035, piece=(1, 1.2), rough=.004)
                    strip(p, 'line', [(-2.98, lo + .02, .025), (-2.98, hi - .02, .025)], .13, int(rng.integers(1e6)), h=.0035, piece=(1, 1.2), rough=.006)
        # 홈 양 끝에서 안쪽으로 벌어진 쇠
        for e, d in ((WEST, -1), (EAST, 1)):
            for s in (-1, 1): r = y + s * (GAUGE / 2 - .068); p.bar('flare', (e, r, .012), (e + d * .30, r - s * .115, .004), .042, .022)
    # 도색: 바깥 두 줄, 아래쪽에서 하나 더, 산 쪽의 꺾쇠
    o = .0
    for x in (WEST + .07, EAST - .07): strip(p, 'line', [(x, 1.38, o), (x, 5.12, o)], .115, 3110 + int(x))
    strip(p, 'line', [(-2.98, 1.38, o), (-3.02, 5.12, o)], .15, 3113); # 길 위의 줄은 잰 길 높이에 맞춘다. 소품 전체가 길이 방향으로 .0051 기울어 놓인다.
    on = lambda pts: [(x, y, z - .0051 * x + .005) for x, y, z in pts]
    strip(p, 'line', on([(-3.02, 7.86, -.027), (-2.90, 8.45, -.037), (-3.10, 9.05, -.047)]), .16, 3114); strip(p, 'line', on([(-4.05, 7.86, -.030), (-4.02, 8.35, -.037), (-4.25, 9.10, -.046)]), .11, 3115)
    strip(p, 'line', on([(EAST - .07, 7.86, .006), (3.02, 9.0, -.010), (3.35, 10.2, -.010)]), .11, 3116)
    # 턱. 두 선로 사이 둘은 양 끝이 비스듬히 낮아진다.
    pr = [(.125, -.30), (.125, .0), (.118, .145), (.095, .190), (.0, .205), (-.095, .190), (-.118, .145), (-.125, .0), (-.125, -.30)]; step = .5 if far else .10
    def block(pts, seed, taper=(.30, .30), prof=pr, base=.0):
        L = dense(pts, step, 0 if far else .0035, seed); run = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(L, axis=0), axis=1))]); k = np.ones(len(L))
        if taper[0]: k = np.minimum(k, .24 + .76 * run / taper[0])
        if taper[1]: k = np.minimum(k, .24 + .76 * (run[-1] - run) / taper[1])
        sweep(p, 'kerb', L, prof, np.clip(k, 0, 1))
    block([(WEST - .20, 1.72, 0), (WEST - .20, 4.86, 0)], 3121); block([(EAST + .20, 1.72, 0), (EAST + .20, 4.86, 0)], 3122)
    g = lambda d: np.interp(d, [-4.93, -3.86, -3.2, -2.71, -1.7], [-.234, -.125, -.075, -.047, -.012])      # rail_ramp 의 오르막
    low = [(a, b * .80) for a, b in pr]
    block(bend([(EAST + .28, -1.66, g(-1.66)), (3.95, -1.98, g(-2.0)), (5.10, -2.72, g(-2.7)), (7.42, -3.70, -.17)], .8), 3123, (.12, .25), low)
    block([(WEST - .30, -1.62, g(-1.62)), (WEST - 1.02, -3.86, g(-3.86))], 3124, (.10, .12), low)
    block(bend([(WEST - .34, 7.95, -.05), (WEST - .42, 8.6, -.06), (-5.05, 9.35, -.05)], .5), 3125, (.15, .2), low)
    block([(EAST + .32, 7.95, -.05), (3.32, 11.0, .06)], 3126, (.15, .2), low)
    strip(p, 'line', on([(EAST + .06, -1.80, -.001), (3.84, -2.22, -.014)]), .12, 3127); strip(p, 'line', on([(WEST - .08, -1.66, -.029), (-4.50, -2.70, -.066), (WEST - .74, -3.74, -.128)]), .13, 3128)
    strip(p, 'line', on([(-3.05, -1.44, -.022), (-3.02, -1.75, -.023), (-3.30, -2.60, -.056), (-3.62, -3.40, -.099)]), .15, 3129)


def ballast_rock(seed):
    rng = np.random.default_rng(seed); from scipy.spatial import ConvexHull
    P = rng.normal(size=(15, 3)); P /= np.linalg.norm(P, axis=1, keepdims=True); P *= rng.uniform(.80, 1.05, (15, 1)) * np.array([1.25, .92, .72]); H = ConvexHull(P); F = H.simplices.copy()
    n = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]); F[(n * P[F].mean(1)).sum(1) < 0] = F[(n * P[F].mean(1)).sum(1) < 0][:, ::-1]
    V = P[F].reshape(-1, 3); return V, np.arange(len(V)).reshape(-1, 3)


for _i in range(3):
    @prop(f'xing_rock_{"abc"[_i]}', '쇄석 하나. 반지름 1 m 로 만들어 크기를 줄여 쓴다. 색은 놓을 때 준다', far=False)
    def _(p, far, i=_i): p.mat('rock_paint', '#ffffff', .95); V, F = ballast_rock(3140 + i); p.add('rock_paint', V, F, [(.5, .5)] * len(V))


@prop('xing_tie', '콘크리트 침목 2.0 m. 원점은 레일 머리 윗면 높이의 가운데, 길이가 y. 레일 자리의 고무판과 눌림쇠, 볼트')
def _(p, far):
    p.mat('tie', '#ffffff', .94, tex=paint('#6f6053', 3151, 256, streak=.25, dirt=.4, edge=.1, fade=.2)); p.mat('rust', '#ffffff', .85, .2, tex=paint('#4a3226', 3152, 128, streak=.3, dirt=.3)); p.mat('pad', '#1d1a18', .9)
    top = -.166; R = []
    for y, w, h in ((-1., .095, -.02), (-.93, .108, .0), (-.70, .110, .0), (-.36, .100, -.012), (0, .094, -.022), (.36, .100, -.012), (.70, .110, 0), (.93, .108, 0), (1., .095, -.02)):
        z = top + h; R.append(np.array([(-w - .03, y, top - .17), (-w - .008, y, z - .03), (-w + .014, y, z - .004), (w - .014, y, z - .004), (w + .008, y, z - .03), (w + .03, y, top - .17)]))
    p.loft('tie', R)
    for s in (-1, 1):
        c = s * (GAUGE / 2 + .0325); p.box('pad', -.085, .085, c - .075, c + .075, top - .006, top + .012)
        for q in (-1, 1):
            y = c + q * .092; p.rbox('rust', -.045, .045, y - .036, y + .036, top, top + .030, r=.007, seg=1)
            if not far: p.cyl('rust', 0, y + q * .006, top + .03, top + .052, .017, n=6); p.cyl('rust', 0, y + q * .006, top + .052, top + .078, .010, n=8); p.bar('rust', (-.02, y, top + .034), (.02, y - q * .05, top + .034), .012, .012)


# ---------------------------------------------------------------- 길가 기기

@prop('xing_guard', '호랑이 무늬 막이판. 길이 2.4 m, 높이 0.72 m. 흰 기둥 둘에 얇은 판을 앞뒤로 대고 모서리를 둥글렸다. 가운데가 원점, 앞이 -y')
def _(p, far):
    p.far = far; tiger(p, 'tiger', 3161, pitch=.098, lean=.62); p.mat('white', '#ffffff', .6, tex=paint('#cfcdc3', 3162, 128, streak=.35, rust=.10, dirt=.45)); p.mat('zinc', '#7d8180', .5, .4); n = 10 if far else 24
    for x in (-.92, .92): p.lathe_at('white', x, 0, -.5, [(.052, 0), (.052, 1.185), (.045, 1.20), (.001, 1.203)], n)
    R = [oval((x, .0, .56), Y, Z, .066 * k, .148 * (1 - (1 - k) * .3), 14 if far else 26, 3.2) for x, k in ((-1.2, .72), (-1.19, .94), (-1.15, 1), (1.15, 1), (1.19, .94), (1.2, .72))]
    P0 = len(p.parts['tiger'][0]) if 'tiger' in p.parts else 0
    # 앞뒤 면에 줄무늬가 길이 방향으로 펴지도록 직접 잇는다.
    m = len(R[0]); V = np.concatenate(R); F = []; UV = [(.5 + v[0] / 2.4, .5 - (v[2] - .56) / .30) for v in V]
    for i in range(len(R) - 1):
        for j in range(m): q = [i * m + j, i * m + (j + 1) % m, (i + 1) * m + (j + 1) % m, (i + 1) * m + j]; F += [q[0], q[1], q[2], q[0], q[2], q[3]]
    F = np.array(F).reshape(-1, 3); T = V[F]; c = V.mean(0)
    if np.einsum('ij,ij->', T[:, 0] - c, np.cross(T[:, 1] - c, T[:, 2] - c)) < 0: F = F[:, ::-1]
    p.add('tiger', V, F, UV, smooth=True)
    for r, d in ((R[0], -1), (R[-1], 1)):
        f = np.array([[0, j, j + 1] for j in range(1, m - 1)]); w = np.cross(r[f[:, 1]] - r[f[:, 0]], r[f[:, 2]] - r[f[:, 0]]).sum(0); p.add('tiger', r, f[:, ::-1] if w[0] * d < 0 else f, [(.03 if d < 0 else .97, .5)] * m)
    if not far:
        for x in (-.92, .92):
            for z in (.50, .62): p.cyl('zinc', x, 0, 0, 0.001, .001, n=3); p.seg('zinc', (x, -.066, z), (x, -.078, z), .011, n=6)


@prop('xing_gate', '큰길 차단기. 주황 몸통 0.36×0.34 m, 축 높이 0.98 m. 위가 앞으로 나온 상자와 검은 빗금, 콘크리트 받침. 봉은 +x 로 내려온다. 앞이 -y')
def _(p, far):
    p.far = far; avenue.stripe_mats(p, 3171); s = 1 if far else 3; n = 12 if far else 26
    p.mat('orange', '#ffffff', .5, tex=paint(ORANGE, 3172, 256, streak=.22, rust=.10, dirt=.32, edge=.10)); p.mat('base', '#ffffff', .94, tex=paint('#8a8274', 3173, 128, streak=.3, dirt=.6))
    def slash(d, k):
        d.rectangle([0, 0, 300 * k, 600 * k], fill=ORANGE)
        for a, b in ((130, 235), (345, 470)): d.polygon([(26 * k, (a + 0) * k), (274 * k, (a + 62) * k), (274 * k, (b + 62) * k), (26 * k, b * k)], fill=BLACK)
        d.polygon([(26 * k, 560 * k), (274 * k, 600 * k), (26 * k, 600 * k)], fill=BLACK)
    avenue.writing(p, 'slash', (300, 600), slash, 3174, .10, .34, .14)
    p.rbox('base', -.25, .25, -.24, .26, -.60, .05, r=.02, seg=1)
    # 아래는 좁고 위는 앞으로 나온다. 옆모습 다각형을 폭만큼 민다.
    side = [(-.12, .05), (-.12, .52), (-.20, .62), (-.20, 1.02), (-.10, 1.13), (.14, 1.13), (.16, 1.08), (.16, .05)]; w = .165
    for x, d in ((-w, -1), (w, 1)):
        V = [(x, a, b) for a, b in side]; f = np.array([[0, 1, 7], [1, 2, 6], [2, 3, 6], [3, 4, 6], [4, 5, 6], [1, 6, 7]]); g = np.cross(np.array(V)[f[:, 1]] - np.array(V)[f[:, 0]], np.array(V)[f[:, 2]] - np.array(V)[f[:, 0]]).sum(0); p.add('slash', V, f if g[0] * d > 0 else f[:, ::-1], [((a + .20) / .36, 1 - b / 1.13) for a, b in side])
    for i in range(len(side) - 1):
        (a, b), (c, e) = side[i], side[i + 1]; V = [(-w, a, b), (w, a, b), (w, c, e), (-w, c, e)]; mat = 'slash' if i in (0, 2) else 'orange'; uv = [(0, 1 - b / 1.13), (1, 1 - b / 1.13), (1, 1 - e / 1.13), (0, 1 - e / 1.13)]
        p.add(mat, V, [0, 1, 2, 0, 2, 3], uv)
    # 모서리 보강 테와 문, 자물쇠
    if not far:
        for x in (-w, w):
            for (a, b), (c, e) in zip(side, side[1:]): p.seg('orange', (x, a, b), (x, c, e), .007, n=6)
        for x0, x1, z0, z1 in ((-.13, .13, .12, .128), (-.13, .13, .48, .488), (-.13, -.122, .12, .488), (.122, .13, .12, .488)): p.box('ink', x0, x1, -.1235, -.117, z0, z1)
        p.rbox('steel', .075, .105, -.138, -.118, .27, .35, r=.006, seg=1)
    # 봉의 축과 둥근 덮개는 +x 옆면
    p.seg('ink', (w, -.02, .98), (w + .055, -.02, .98), .135, n=n); p.seg('ink', (w + .055, -.02, .98), (w + .09, -.02, .98), .060, n=n)
    if not far:
        for a in range(6): t = a * math.pi / 3; p.seg('zinc', (w + .05, -.02 + .105 * math.cos(t), .98 + .105 * math.sin(t)), (w + .066, -.02 + .105 * math.cos(t), .98 + .105 * math.sin(t)), .010, n=6)
    p.path('ink', [(-.10, .13, .02), (-.10, .20, .10), (-.10, .20, .40), (-.10, .15, .46)], .022, n=8, bend=.06)


def arm(p, far, x0, x1, flag, weight):
    """가는 차단봉. 노랑 검정 마디와 반사띠, 주황 깃발. 축이 원점이고 +x 로 뻗는다."""
    p.far = far; avenue.stripe_mats(p, 3175); n = 8 if far else 18; k = max(1, round((x1 - x0) / .42)); r = lambda x: .034 - .0022 * x
    p.mat('yel', '#ffffff', .5, tex=paint(YELLOW, 3176, 64, streak=.2, dirt=.3)); p.mat('blk', '#ffffff', .5, tex=paint(BLACK, 3177, 64, dirt=.3)); p.mat('refl', '#c9c6bb', .25)
    for i in range(k):
        a, b = x0 + (x1 - x0) * i / k, x0 + (x1 - x0) * (i + 1) / k; p.seg('blk' if i % 2 else 'yel', (a, 0, 0), (b, 0, 0), r((a + b) / 2), n=n)
        if not far and i % 2 == 0: p.seg('refl', (a + .15, 0, 0), (a + .21, 0, 0), r(a) + .0012, n=n)
    if flag:
        def sheet(d, q): d.rectangle([0, 0, 400 * q, 120 * q], fill='#cf5a1c'); word(d, q, '踏切注意', 200, 60, 76, '#e6dfcf', .6, wide=330)
        avenue.writing(p, 'flag', (400, 120), sheet, 3178, .20, .25)
        for s in (-1, 1): p.add('flag', [(flag - .42, s * .010, -.21), (flag + .42, s * .010, -.21), (flag + .42, s * .010, .03), (flag - .42, s * .010, .03)], [0, 1, 2, 0, 2, 3] if s < 0 else [0, 2, 1, 0, 3, 2], [(0, 1), (1, 1), (1, 0), (0, 0)] if s < 0 else [(1, 1), (0, 1), (0, 0), (1, 0)])
    if weight:      # 축을 무는 쇠와 뒤로 뻗은 무게추
        p.rbox('dark' if 'dark' in p.mats else 'ink', -.10, .34, -.05, .05, -.055, .055, r=.015, seg=1); p.bar('ink', (-.08, .0, 0), (-.52, .0, -.05), .05, .05); p.rbox('ink', -.62, -.40, -.055, .055, -.16, .08, r=.015, seg=1)
    p.seg('ink', (x1 - .03, 0, 0), (x1 + .01, 0, 0), r(x1) + .006, n=n)


@prop('xing_arm', '큰길 차단봉 6.3 m. 축이 원점이고 +x 로 뻗는다. 끝 쪽에 주황 깃발, 뒤에 무게추')
def _(p, far): arm(p, far, .2, 6.3, 3.55, True)


@prop('xing_arm_in', '꺾이는 차단봉의 안쪽 절반 3.35 m. 끝에 꺾임쇠')
def _(p, far):
    arm(p, far, .2, 3.33, 0, True); p.rbox('ink', 3.24, 3.46, -.045, .045, -.05, .05, r=.012, seg=1); p.seg('zinc', (3.35, -.06, 0), (3.35, .06, 0), .022, n=8 if far else 16)


@prop('xing_arm_out', '꺾이는 차단봉의 바깥 절반 2.95 m. 원점이 꺾임쇠')
def _(p, far): arm(p, far, .08, 2.95, 1.25, False)


# 등 자리: (x, y, z, 좌우로 돌린 각, 켜지는 차례). Crossing.gd 의 LAMPS 와 같아야 한다.
LAMPS = [(-.30, -.10, 2.32, 0, 0), (.30, -.10, 2.32, 0, 1), (-.30, .10, 2.32, 180, 1), (.30, .10, 2.32, 180, 0), (.0, -.34, 2.74, -62, 0)]


@prop('xing_light', '큰길 경보기. 높이 5.6 m. 아래만 노랑 검정인 녹슨 기둥, 주황 교차판, 둥근 판을 두른 등 다섯, 방향 표시등과 종, 안내판. 앞이 -y. 켜진 등은 Crossing.gd 가 그린다')
def _(p, far):
    p.far = far; avenue.stripe_mats(p, 3181); n = 12 if far else 28; p.mat('mast', '#ffffff', .8, .15, tex=paint('#5b4a3e', 3182, 256, streak=.5, rust=.6, dirt=.3)); p.mat('glass', '#5d0f0c', .16); p.mat('base', '#ffffff', .94, tex=paint('#857d70', 3183, 128, streak=.3, dirt=.6))
    p.rbox('base', -.24, .24, -.24, .24, -.60, .06, r=.02, seg=1); avenue.banded(p, .057, .06, 2.05, .22, n); p.lathe('mast', [(.0565, 2.04), (.055, 5.58), (.04, 5.62), (.001, 5.63)], n=n, cap0=False)
    def board(d, k):
        d.rectangle([0, 0, 600 * k, 96 * k], fill='#cf6a1f')
        for i in range(5): x = 60 + i * 120; d.rectangle([x * k, 0, (x + 60) * k, 96 * k], fill=BLACK)
        d.rectangle([0, 0, 600 * k, 96 * k], outline='#7c4218', width=2 * k)
    avenue.writing(p, 'board', (600, 96), board, 3184, .12, .25, .10); p.mat('edge', '#a8571c', .6)
    for i, a in enumerate((38, -38)):
        with p.at(0, -.075 - .016 * i, 3.02, roll=a): p.box('edge', -.62, .62, -.006, .006, -.075, .075, mats={'-y': 'board', '+y': 'board'}, fit=('-y', '+y'))
    p.seg('zinc', (0, -.10, 3.02), (0, .06, 3.02), .012, n=6)
    # 등: 검은 둥근 판, 챙, 붉은 유리
    p.bar('dark', (-.33, 0, 2.32), (.33, 0, 2.32), .045, .05)
    p.bar('dark', (0, 0, 2.74), (0, -.27, 2.74), .035, .04)
    for x, y, z, yaw, _ in LAMPS:
        with p.at(x, y, z, yaw=yaw):
            with p.at(0, 0, 0, pitch=90):
                p.lathe('dark', [(.205, -.012), (.210, -.004), (.205, .004), (.125, .010), (.125, .0)], n=n); p.lathe('glass', [(.112, .012), (.085, .030), (.045, .041), (.001, .044)], n=n, cap0=False); p.lathe('dark', [(.11, -.09), (.12, -.06), (.12, -.012)], n=n)
            for r, sd in ((.126, 1), (.121, -1)):
                V, F, k = [], [], 8 if far else 24
                for q in range(k + 1): a = math.radians(-20 + 220 * q / k); L = .24 - .13 * max(0, -math.sin(a)) - .08 * (1 - abs(math.sin(a))); V += [(r * math.cos(a), -.004, r * math.sin(a)), (r * math.cos(a), -.004 - L, r * math.sin(a) - .025 * L / .24)]
                for q in range(k): b = [2 * q, 2 * q + 1, 2 * q + 3, 2 * q + 2]; f = [b[0], b[1], b[2], b[0], b[2], b[3]]; F += f if sd > 0 else f[::-1]
                p.add('dark', V, F, [(.5, .5)] * len(V), smooth=True)
    # 종과 방향 표시등, 단추함, 안내판
    with p.at(0, -.02, 3.62, pitch=78): p.lathe('dark', [(.03, 0), (.05, .06), (.075, .16), (.115, .25), (.118, .26), (.10, .255), (.04, .10)], n=n)
    p.rbox('dark', -.20, .20, -.21, -.07, 1.86, 2.08, r=.02, seg=1)
    def arrows(d, k):
        d.rectangle([0, 0, 200 * k, 100 * k], fill='#141515')
        for c, s in ((55, -1), (145, 1)): d.polygon([((c + 24 * s) * k, 50 * k), ((c - 4 * s) * k, 24 * k), ((c - 4 * s) * k, 76 * k)], fill='#5b1a12'); d.rectangle([(c - 24 if s > 0 else c + 4) * k, 41 * k, (c - 4 if s > 0 else c + 24) * k, 59 * k], fill='#5b1a12')
    avenue.writing(p, 'arrows', (200, 100), arrows, 3185); p.face('arrows', (-.18, -.212, 1.875), X, Z, .36, .19, fit=True)
    def button(d, k):
        d.rectangle([0, 0, 200 * k, 230 * k], fill='#d6d2c6'); d.rectangle([0, 0, 200 * k, 62 * k], fill='#b03424'); word(d, k, '非常ボタン', 100, 32, 33, '#e9e4d6', .5, wide=184); d.ellipse([58 * k, 86 * k, 142 * k, 170 * k], fill='#2a2b2b'); d.ellipse([70 * k, 98 * k, 130 * k, 158 * k], fill='#a5231b'); word(d, k, '強く押す', 100, 202, 30, '#2d3033', .4)
    def notice(d, k):
        d.rectangle([0, 0, 200 * k, 320 * k], fill='#d9d6ca'); word(d, k, '浜町踏切', 100, 40, 38, '#26282a', .6, wide=184)
        for i in range(11): d.line([(18 * k, (84 + i * 21) * k), ((182 - i * 41 % 60) * k, (84 + i * 21) * k)], fill='#74736d', width=3 * k)
    avenue.writing(p, 'button', (200, 230), button, 3186); avenue.writing(p, 'notice', (200, 320), notice, 3187); p.rbox('steel', -.13, .13, -.16, -.055, 1.28, 1.58, r=.01, seg=1); p.face('button', (-.13, -.1605, 1.28), X, Z, .26, .30, fit=True)
    p.box('steel', -.11, .11, -.066, -.060, .78, 1.13, mats={'-y': 'notice'}, fit=('-y',))
    for z in (1.33, 1.53, .84, 1.07, 2.30, 2.74, 3.02): avenue.clamp(p, z, .057)
    p.rbox('steel', -.10, .10, .058, .19, .42, .78, r=.01, seg=1); p.path('ink', [(.05, .062, .0), (.05, .068, .48)], .014, n=8); p.path('ink', [(-.03, .070, .76), (-.03, .070, 2.2)], .012, n=6)
    if not far:      # 오르는 발판
        for i in range(8): p.seg('mast', (-.14 if i % 2 else 0, .0, 3.3 + i * .28), (0 if i % 2 else .14, .0, 3.3 + i * .28), .009, n=6)


@prop('xing_stop_sign', '건널목 앞 둥근 표지. 높이 2.35 m. 주황 타원판에 붉은 글, 흰 기둥. 앞이 -y')
def _(p, far):
    p.far = far; n = 12 if far else 26; p.mat('white', '#ffffff', .55, tex=paint('#d3d2ca', 3191, 128, streak=.35, rust=.12, dirt=.35)); p.mat('back', '#8b8d8a', .5, .4)
    p.lathe('white', [(.030, -.4), (.030, 2.30), (.02, 2.315), (.001, 2.318)], n=n)
    def face(d, k):
        d.rectangle([0, 0, 360 * k, 520 * k], fill='#dd9a3c'); d.ellipse([10 * k, 10 * k, 350 * k, 510 * k], outline='#b13424', width=20 * k); word(d, k, '踏切', 180, 130, 84, '#5a3a24', .6); word(d, k, 'とまれ', 180, 285, 98, '#b13424', .8, wide=300); word(d, k, '左右よく見て', 180, 410, 38, '#5a3a24', .5, wide=230)
    avenue.writing(p, 'face', (360, 520), face, 3192, .20, .14); m = 20 if far else 48; t = np.linspace(0, 2 * math.pi, m, endpoint=False); a, b, c = .225, .325, 1.98
    R = [np.stack([a * k * np.cos(t), np.full(m, y), c + b * k * np.sin(t)], 1) for y, k in ((-.034, .985), (-.040, 1), (-.046, .985))]; p.loft('back', R[::-1])
    p.add('face', np.vstack([[[0, -.0465, c]], R[2] - Y * .0005]), [v for j in range(m) for v in (0, 1 + j, 1 + (j + 1) % m)], [(.5, .5)] + [(.5 + .49 * math.cos(u), .5 - .49 * math.sin(u)) for u in t])
    for z in (1.80, 2.14): avenue.clamp(p, z, .030)
    def low(d, k):
        d.rectangle([0, 0, 300 * k, 250 * k], fill='#b2382c'); word(d, k, '警報中', 150, 80, 72, '#ece6d8', .7, wide=250); word(d, k, '進入禁止', 150, 170, 62, '#ece6d8', .7, wide=260)
        d.rectangle([0, 262 * k, 300 * k, 560 * k], fill='#dfb63c'); word(d, k, '非常の時は', 150, 330, 46, '#3a3126', .5, wide=250); word(d, k, '押しボタン', 150, 410, 50, '#a8372a', .7, wide=260); word(d, k, 'を押す', 150, 490, 46, '#3a3126', .5, wide=180)
    avenue.writing(p, 'low', (300, 560), low, 3193, .20, .14)
    for a, b, u, v in ((1.30, 1.55, 0, 250 / 560), (.98, 1.28, 262 / 560, 1)):
        p.rbox('back', -.15, .15, -.042, -.034, a, b, r=.003, seg=1); p.add('low', [(-.149, -.0425, a + .001), (.149, -.0425, a + .001), (.149, -.0425, b - .001), (-.149, -.0425, b - .001)], [0, 1, 2, 0, 2, 3], [(0, v), (1, v), (1, u), (0, u)])


@prop('xing_track_lamp', '선로 옆 지장물 감지기. 높이 0.92 m. 흰 관 기둥 위의 흰 상자와 검은 유리, 콘크리트 받침. 유리가 -y')
def _(p, far):
    n = 10 if far else 20; p.mat('white', '#ffffff', .55, tex=paint('#d5d4cc', 3201, 128, streak=.3, rust=.15, dirt=.4)); p.mat('dark', '#15171a', .25); p.mat('base', '#ffffff', .94, tex=paint('#7a6f62', 3202, 128, dirt=.6))
    p.rbox('base', -.15, .15, -.13, .13, -.35, .06, r=.015, seg=1); p.lathe('white', [(.07, .06), (.07, .075), (.045, .08), (.045, .64)], n=n); p.rbox('white', -.085, .085, -.09, .19, .63, .81, r=.015, seg=1 if far else 2); p.rbox('dark', -.075, .075, -.125, -.085, .645, .795, r=.012, seg=1)
    with p.at(0, -.125, .72, pitch=90): p.lathe('dark', [(.055, 0), (.055, .03), (.045, .012), (.001, .010)], n=n)


@prop('xing_cabinet', '선로 옆 흰 기기함. 1.05×0.62×1.35 m, 벽돌 받침 0.42 m. 두 짝 문과 통풍구. 앞이 -y')
def _(p, far):
    p.mat('white', '#ffffff', .6, tex=paint('#cfd0ca', 3211, 256, streak=.42, rust=.16, dirt=.35)); p.mat('foot', '#ffffff', .95, tex=paint('#6d5a4c', 3212, 128, dirt=.6)); p.mat('ink', '#2d2f30', .7)
    p.rbox('foot', -.46, .46, -.24, .24, -.40, .42, r=.012, seg=1); p.rbox('white', -.525, .525, -.31, .31, .42, 1.74, r=.012, seg=1); p.rbox('white', -.555, .555, -.345, .345, 1.74, 1.79, r=.012, seg=1)
    if far: return
    p.box('ink', -.003, .003, -.3125, -.309, .46, 1.70); 
    for s in (-1, 1):
        for i in range(5): p.box('ink', s * .27 - .12, s * .27 + .12, -.3125, -.309, .60 + i * .035, .612 + i * .035)
        for z in (.62, 1.52): p.seg('white', (s * .515, -.318, z - .05), (s * .515, -.318, z + .05), .010, n=8)
    p.rbox('ink', .04, .065, -.330, -.31, 1.02, 1.16, r=.006, seg=1)


@prop('xing_mesh_low', '낮은 철망 틀 1.9 m. 높이 0.62 m, 녹슨 갈색 앵글 틀과 마름모 철망, 콘크리트 바닥 턱. 가운데가 원점')
def _(p, far):
    p.mat('frame', '#ffffff', .7, .2, tex=paint('#4a3b33', 3221, 128, streak=.35, rust=.5, dirt=.3)); p.mat('wire', '#39403c', .6, .3); p.mat('base', '#ffffff', .94, tex=paint('#6f695e', 3222, 256, streak=.35, dirt=.7)); a = .95
    p.rbox('base', -a - .05, a + .05, -.08, .08, -.40, .07, r=.02, seg=1)
    for x in (-a, a): p.rbox('frame', x - .022, x + .022, -.022, .022, .05, .72, r=.004, seg=1)
    for z in (.10, .69): p.rbox('frame', -a, a, -.018, .018, z - .018, z + .018, r=.004, seg=1)
    chain(p, -a, a, .115, .675, .055 if not far else .16)


def chain(p, x0, x1, z0, z1, pitch, r=.0022):
    """마름모 철망. 사선 두 방향을 앞뒤로 조금 어긋나게 놓는다."""
    n = int((x1 - x0 + z1 - z0) / pitch)
    for d, y in ((1, -.003), (-1, .003)):
        for i in range(1, n):
            c = i * pitch; a = [(c - (z1 - z0), 1.), (c, 0.)]; lo, hi = max(0, c - (z1 - z0)), min(x1 - x0, c)
            if hi <= lo: continue
            pa, pb = (x0 + lo, y, z0 + (c - lo)), (x0 + hi, y, z0 + (c - hi))
            if d < 0: pa, pb = ((x0 + x1 - pa[0]), y, pa[2]), ((x0 + x1 - pb[0]), y, pb[2])
            p.seg('wire', pa, pb, r, n=3, caps=False)


@prop('xing_fence', '선로 울타리 한 칸 2.0 m. 높이 1.15 m, 녹청색이 벗겨진 갈색 틀과 마름모 철망. 왼쪽 기둥이 원점, +x 로 뻗는다')
def _(p, far):
    p.mat('frame', '#ffffff', .7, .2, tex=paint('#4b413a', 3231, 128, streak=.35, rust=.45, dirt=.3)); p.mat('wire', '#3b433f', .6, .3)
    p.rbox('frame', -.026, .026, -.026, .026, -.45, 1.17, r=.005, seg=1)
    for z in (.10, 1.13): p.rbox('frame', .02, 1.98, -.016, .016, z - .018, z + .018, r=.004, seg=1)
    chain(p, .03, 1.97, .115, 1.115, .07 if not far else .22)


@prop('xing_turn_sign', '모퉁이 판석에 선 둥근 표지. 높이 3.05 m. 앞은 파란 바탕에 왼쪽 화살표, 뒤는 흰 알루미늄 판과 받침 레일. 앞이 -y')
def _(p, far):
    p.far = far; n = 12 if far else 24; p.mat('white', '#ffffff', .5, .1, tex=paint('#d9dad6', 3241, 128, streak=.35, rust=.05, dirt=.25)); p.mat('rail', '#a9acac', .4, .6)
    p.lathe('white', [(.030, -.4), (.030, 3.03), (.02, 3.045), (.001, 3.048)], n=n)
    def face(d, k):
        d.ellipse([2 * k, 2 * k, 358 * k, 358 * k], fill='#e6e7e4'); d.ellipse([14 * k, 14 * k, 346 * k, 346 * k], fill='#2c5fa4')
        d.line([(236 * k, 270 * k), (236 * k, 178 * k), (120 * k, 178 * k)], fill='#e9ebe8', width=36 * k, joint='curve'); d.polygon([(132 * k, 116 * k), (132 * k, 240 * k), (58 * k, 178 * k)], fill='#e9ebe8')
    avenue.writing(p, 'face', (360, 360), face, 3242, .10, .06); m = 24 if far else 56; t = np.linspace(0, 2 * math.pi, m, endpoint=False); a, c = .30, 2.66
    R = [np.stack([a * k * np.cos(t), np.full(m, y), c + a * k * np.sin(t)], 1) for y, k in ((-.036, .985), (-.040, 1), (-.045, .99))]; p.loft('white', R[::-1]); p.add('white', np.vstack([[[0, -.0358, c]], R[0]]), [v for j in range(m) for v in (0, 1 + (j + 1) % m, 1 + j)], [(.5, .5)] * (m + 1))
    p.add('face', np.vstack([[[0, -.0456, c]], R[2] - Y * .0005]), [v for j in range(m) for v in (0, 1 + j, 1 + (j + 1) % m)], [(.5, .5)] + [(.5 + .497 * math.cos(u), .5 - .497 * math.sin(u)) for u in t])
    for z in (c - .13, c + .13): p.rbox('rail', -.20, .20, -.036, -.026, z - .016, z + .016, r=.003, seg=1); p.rbox('rail', -.045, .045, -.040, .036, z - .020, z + .020, r=.006, seg=1)
    p.rbox('white', -.16, .16, -.045, -.041, 2.18, 2.32, r=.002, seg=1); p.rbox('rail', -.045, .045, -.040, .036, 2.235, 2.265, r=.006, seg=1)


@prop('xing_height_plate', '전봇대에 단 주황 경고판. 0.56×0.76 m. 위험, 붉은 사선, 높이 4.5 m. 원점이 판 가운데 뒤, 앞이 -y')
def _(p, far):
    p.mat('back', '#8a8c88', .5, .4)
    def face(d, k):
        d.rectangle([0, 0, 360 * k, 490 * k], fill='#dc9340'); word(d, k, '危険', 180, 70, 104, '#8e2f22', .8, wide=300)
        d.line([(60 * k, 350 * k), (300 * k, 150 * k)], fill='#a8372a', width=30 * k); d.polygon([(312 * k, 140 * k), (240 * k, 156 * k), (290 * k, 214 * k)], fill='#a8372a'); word(d, k, '高さ', 100, 420, 66, '#5c3320', .6); word(d, k, '4.5M', 250, 414, 78, '#5c3320', .8, wide=170)
    avenue.writing(p, 'face', (360, 490), face, 3243, .22, .16); p.rbox('back', -.28, .28, -.012, 0, -.38, .38, r=.004, seg=1)
    p.add('face', [(-.278, -.0125, -.378), (.278, -.0125, -.378), (.278, -.0125, .378), (-.278, -.0125, .378)], [0, 1, 2, 0, 2, 3], [(0, 1), (1, 1), (1, 0), (0, 0)])
    for z in (-.24, .24): p.rbox('back', -.17, .17, 0, .035, z - .015, z + .015, r=.003, seg=1)


@prop('xing_drain', '모퉁이 판석 앞의 빗물받이. 0.98×0.62 m. 밝은 콘크리트 틀과 쇠 격자 뚜껑. 윗면이 0')
def _(p, far):
    p.mat('rim', '#ffffff', .92, tex=paint('#a7a69d', 3244, 256, streak=.2, dirt=.5, edge=.1)); p.mat('pit', '#0f0f0e', .95); p.mat('iron', '#ffffff', .62, .4, tex=paint('#6f7072', 3245, 128, streak=.3, rust=.10, dirt=.4))
    for a, b, c, d in ((-.49, .49, -.31, -.215), (-.49, .49, .215, .31), (-.49, -.395, -.215, .215), (.395, .49, -.215, .215)): p.box('rim', a, b, c, d, -.10, .006, skip=('-z',))
    p.box('pit', -.395, .395, -.215, .215, -.12, -.035, skip=('-z',))
    for y in (-.205, 0, .205): p.box('iron', -.392, .392, y - .008, y + .008, -.035, .001, skip=('-z',))
    for x in np.linspace(-.385, .385, 9 if far else 27): p.box('iron', x - .0045, x + .0045, -.213, .213, -.030, .003, skip=('-z',))


# ---------------------------------------------------------------- 전차선

@prop('xing_ohl_mast', '전차선 콘크리트 기둥. 높이 11 m, 밑동 지름 0.40 m. 어깨의 쇠테, 고압 주의판과 번호, 꼭대기의 사다리꼴 쇠틀과 애자. 보가 +x 로 나간다')
def _(p, far):
    p.far = far; n = 14 if far else 36; p.mat('conc', '#ffffff', .92, tex=paint('#8e867b', 3241, 512, streak=.45, dirt=.35, edge=0, fade=.14)); p.mat('rust', '#ffffff', .8, .2, tex=paint('#6b3f2d', 3242, 128, streak=.4, rust=.4, dirt=.2)); p.mat('zinc', '#7d8180', .5, .4)
    p.lathe('conc', [(.205, -.8), (.200, 0), (.150, 9.2), (.148, 9.22), (.001, 9.23)], n=n)
    for z in (2.0, 2.45, 6.55, 7.55, 8.6): avenue.clamp(p, z, .202 - .0054 * z, 'rust' if z > 5 else 'zinc', .05)
    # 꼭대기 쇠틀. 급전선 두 줄을 받치는 팔이 기울어 있다.
    for y in (-.14, .14): p.bar('zinc', (0, y, 8.5), (0, y, 11.0), .05, .05)
    for i in range(6): p.bar('zinc', (0, -.14, 8.8 + i * .4), (0, .14, 8.8 + i * .4), .03, .03)
    if not far:
        for i in range(5): p.bar('zinc', (0, -.14 if i % 2 else .14, 8.8 + i * .4), (0, .14 if i % 2 else -.14, 9.2 + i * .4), .022, .022)
    p.bar('zinc', (0, -.62, 11.12), (0, .62, 10.88), .07, .07)
    for y, z in ((-.56, 11.11), (.56, 10.89)): p.lathe_at('ins', 0, y, z, [(.045, 0), (.075, .05), (.05, .07), (.075, .12), (.05, .14), (.06, .19), (.001, .2)], n) if 'ins' in p.mats else (p.mat('ins', '#c9c1b2', .25), p.lathe_at('ins', 0, y, z, [(.045, 0), (.075, .05), (.05, .07), (.075, .12), (.05, .14), (.06, .19), (.001, .2)], n))
    def warn(d, k):
        d.rectangle([0, 0, 200 * k, 180 * k], fill='#8b8478'); d.polygon([(100 * k, 6 * k), (196 * k, 172 * k), (4 * k, 172 * k)], fill='#d99326'); d.polygon([(100 * k, 34 * k), (170 * k, 156 * k), (30 * k, 156 * k)], outline=BLACK, width=6 * k); d.polygon([(108 * k, 62 * k), (84 * k, 108 * k), (100 * k, 108 * k), (90 * k, 146 * k), (118 * k, 94 * k), (102 * k, 94 * k)], fill=BLACK)
    avenue.writing(p, 'warn', (200, 180), warn, 3243)
    for s in (-1, 1): p.add('warn', [(-.16, s * .212, 2.10), (.16, s * .212, 2.10), (0, s * .212, 2.38)], [0, 1, 2] if s < 0 else [0, 2, 1], [(.02, .96), (.98, .96), (.5, .03)])
    def num(d, k): d.rectangle([0, 0, 120 * k, 150 * k], fill='#d5d3c8'); word(d, k, '浜', 60, 42, 46, '#26282a', .6); word(d, k, '17', 60, 105, 56, '#26282a', .6)
    avenue.writing(p, 'num', (120, 150), num, 3244)
    for s in (-1, 1): p.add('num', [(-.07, s * .211, 1.70), (.07, s * .211, 1.70), (.07, s * .211, 1.88), (-.07, s * .211, 1.88)], [0, 1, 2, 0, 2, 3] if s < 0 else [0, 2, 1, 0, 3, 2], [(0, 1), (1, 1), (1, 0), (0, 0)] if s < 0 else [(1, 1), (0, 1), (0, 0), (1, 0)])


BEAM = 13.0


@prop('xing_ohl_beam', '전차선 가로보 13 m. 원점은 왼쪽 기둥 가운데의 보 아랫줄 높이. 녹슨 앵글 트러스, 아랫줄은 양 끝 버팀에서 끝난다, 위로 솟은 ㄷ자 걸이 둘, 아래 V 걸이와 애자')
def _(p, far):
    p.far = far; p.mat('rust', '#ffffff', .82, .2, tex=paint('#70402c', 3251, 256, streak=.45, rust=.55, dirt=.25, edge=.0)); p.mat('ins', '#cdc5b5', .25); p.mat('dark', '#2b2826', .7); h, n = .92, 10 if far else 20
    def angle(a, b, w=.075):
        a, b = np.array(a, float), np.array(b, float)
        if far: p.bar('rust', a, b, w, w); return
        p.bar('rust', a, b, w, .010); p.bar('rust', a - Z * w / 2, b - Z * w / 2, .010, w)
    a0, a1 = 1.55, BEAM - 1.55; k = 8; at = lambda i: a0 + (a1 - a0) * i / k
    for y in (-.14, .14):
        p.bar('rust', (a0, y, 0), (a1, y, 0), .058, .058); p.bar('rust', (0, y, h), (BEAM, y, h), .062, .062)
        for i in range(k): angle((at(i), y, h if i % 2 else 0), (at(i + 1), y, 0 if i % 2 else h), .045)
        for i in range(0, k + 1, 2): p.bar('rust', (at(i), y, 0), (at(i), y, h), .042, .042)
        for x0, x1 in ((0, a0), (BEAM, a1)): angle((x0, y, -1.20), (x1, y, 0), .062); angle((x0, y, h), (x1, y, 0), .045)
    for i in range(k + 1): p.bar('rust', (at(i), -.14, 0), (at(i), .14, 0), .032, .032); p.bar('rust', (at(i), -.14, h), (at(i), .14, h), .032, .032)
    if not far:
        for i in range(0, k + 1):       # 이음판
            for y in (-.172, .172): z = h if i % 2 else 0; p.box('rust', at(i) - .13, at(i) + .13, y - .004, y + .004, z - .07, z + .07)
    for x in (4.15, 7.05):             # 급전선을 거는 ㄷ자 틀
        for s in (-.55, .55): p.bar('rust', (x + s, 0, h), (x + s, 0, h + .74), .06, .06)
        p.bar('rust', (x - .58, 0, h + .74), (x + .58, 0, h + .74), .06, .06)
        for i in range(4): p.lathe_at('ins', x, 0, h + .40 + i * .075, [(.02, 0), (.065, .02), (.065, .035), (.02, .05)], n)
    for x in (2.75, 9.25):             # 전차선을 당기는 V 걸이와 옆으로 누운 애자
        p.bar('rust', (x - .26, 0, 0), (x, 0, -.62), .05, .05); p.bar('rust', (x + .26, 0, 0), (x, 0, -.62), .05, .05); p.bar('rust', (x, 0, -.55), (x, 0, -.86), .05, .05)
        p.seg('dark', (x, 0, -.80), (x - .9, 0, -.80), .022, n=8)
        for i in range(6): p.seg('ins', (x - .22 - i * .075, 0, -.80), (x - .25 - i * .075, 0, -.80), .055, n=n)
        p.seg('dark', (x - .9, 0, -.80), (x - 1.35, 0, -1.05), .018, n=8)


@prop('xing_wood_pole', '선로 옆 가는 전봇대. 높이 7.4 m. 검게 그을린 나무, 발판 쇠, 꼭대기 애자. 원점이 바닥')
def _(p, far):
    p.far = far; n = 12 if far else 26; p.mat('wood', '#ffffff', .93, tex=paint('#574a40', 3261, 512, streak=.55, dirt=.2, edge=0, fade=.2)); p.mat('zinc', '#75706a', .6, .3); p.mat('ins', '#cdc5b5', .25)
    p.lathe('wood', [(.135, -.6), (.128, 0), (.100, 7.36), (.085, 7.40), (.001, 7.405)], n=n); p.lathe_at('ins', 0, -.12, 7.0, [(.03, 0), (.05, .04), (.035, .06), (.045, .10), (.001, .11)], n)
    if not far:
        for i in range(12): s = 1 if i % 2 else -1; p.seg('zinc', (s * .10, 0, 1.9 + i * .42), (s * .25, 0, 1.92 + i * .42), .010, n=6)
    for z in (1.2, 3.1, 6.9): avenue.clamp(p, z, .124 - .0035 * z)
