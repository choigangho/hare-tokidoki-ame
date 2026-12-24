"""상점가 남쪽 뒷골목 어귀(N301·N306)의 물건: 가스통, 실외기, 온수기, 환풍기 덮개, 계량기, 관과 전선, 차양, 자전거.

모양과 비례는 N301·N306 거리 사진에서 읽었다. 글과 그림은 모두 지어냈고 실제 상호는 넣지 않는다.
벽에 붙는 것은 y=0 이 벽면이고 앞은 -y 다.
"""
import math
import numpy as np
from PIL import Image
from street_lib import PROPS, noise, oval, paint, prop, sticker, supersample
from street_back import cloth as crumple
from street_foot import sheet
from street_mid import screw, wood
from street_mouth import column, word
from street_signs import panel, rounded, wear

X, Y, Z = np.eye(3)


def clamp_pipe(p, mat, x, z, r, y, upright=True, w=.011):
    """관을 벽에 잡아 두는 쇠띠와 나사 하나."""
    a = r * 1.12; t = np.linspace(0, math.pi, 9); arc = [(a * math.cos(q), y - a * math.sin(q)) for q in t]; arc = [(a + .022, -.001), (a, -.001)] + arc + [(-a, -.001)]
    for (u, v), (g, h) in zip(arc, arc[1:]):
        V = [(x + u, v, z - w), (x + g, h, z - w), (x + g, h, z + w), (x + u, v, z + w)] if upright else [(x - w, v, z + u), (x - w, h, z + g), (x + w, h, z + g), (x + w, v, z + u)]
        p.add(mat, V, [0, 2, 1, 0, 3, 2, 0, 1, 2, 0, 2, 3], [(0, 0), (1, 0), (1, 1), (0, 1)])
    screw(p, mat, x + (a + .012 if upright else 0), -.002, z + (0 if upright else a + .012), .004)


def chain(p, mat, pts, size=.011, wire=.0024):
    """실제 고리를 이은 사슬. 고리마다 90도씩 돌려 건다."""
    L = np.array(pts, float); d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(L, axis=0), axis=1))]); step = size * 1.72; k = max(2, int(d[-1] / step)); s = np.linspace(0, d[-1], k)
    C = np.stack([np.interp(s, d, L[:, i]) for i in range(3)], 1); T = np.gradient(C, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); m, n = 4, 10
    for i, (c, t) in enumerate(zip(C, T)):
        a = np.cross(t, (0, 0, 1.) if abs(t[2]) < .9 else (1., 0, 0)); a /= np.linalg.norm(a); b = np.cross(t, a); o, q = (a, b) if i % 2 else (b, -a); V = []
        for j in range(n):
            w = math.tau * j / n; e = t * size * math.cos(w) + o * size * .62 * math.sin(w); u = e / np.linalg.norm(e)
            V += [c + e + wire * (math.cos(g) * u + math.sin(g) * q) for g in (math.tau * v / m for v in range(m))]
        F = [f for j in range(n) for v in range(m) for f in (j * m + v, ((j + 1) % n) * m + v, ((j + 1) % n) * m + (v + 1) % m, j * m + v, ((j + 1) % n) * m + (v + 1) % m, j * m + (v + 1) % m)]
        V = np.array(V); P = V[F[:3]]; w = P.mean(0) - V[:m].mean(0)
        if np.cross(P[1] - P[0], P[2] - P[0]) @ w < 0: F = [F[r + z] for r in range(0, len(F), 3) for z in (0, 2, 1)]
        p.add(mat, V, F, [(0, 0)] * len(V), smooth=True)


# ---------------------------------------------------------------- 가스통

def bottle_art():
    """은회색 칠과 세로 흰 글씨. 둘레 1.16 m, 높이 1.30 m 를 편 그림이다."""
    W, H = 1024, 1152; rng = np.random.default_rng(811)
    def go(d, k):
        d.rectangle([0, 0, W * k, H * k], fill='#8e9197'); ink = '#d3d5d4'; c = 768
        word(d, k, 'nagiya', c, 320, 140, ink, 4, wide=290)
        for i, ch in enumerate('凪屋燃料'): word(d, k, ch, c - 40, 462 + i * 142, 130, ink, 3)
        for i, ch in enumerate('坂の町プロパン配送所'): word(d, k, ch, c + 68, 440 + i * 53, 46, ink, 1)
        word(d, k, '燃', c + 220, 620, 74, '#a5403a', 3); word(d, k, 'LPガス', c + 220, 720, 52, ink, 1)
        for i in range(12): word(d, k, '0592751483620'[i], 560 + i * 34, 118, 40, ink, 1)
        for y in (196, 1010): d.rectangle([0, (y - 3) * k, W * k, (y + 3) * k], fill='#7b7d80')
    a = np.asarray(wear(supersample((W, H), go, 2), 812, .10, .22), float); y, x = np.mgrid[0:H, 0:W]
    # 용접 자리마다 점점이 밴 녹과 아래로 흐른 자국
    for q in (196, 1010):
        m = np.exp(-((y - q) / 5.) ** 2) * (noise(W, H, 7, rng) > .60) * .75; run = np.exp(-np.clip(y - q, 0, None) / 46.) * (y > q) * np.clip(noise(W, H, 16, rng) - .62, 0, 1) * .9; m = np.clip(m + run, 0, 1)[..., None]; a = a * (1 - m) + np.array([112, 78, 58]) * m
    low = (np.clip((y / H - .86) / .14, 0, 1) ** 1.4 * (.3 + .7 * noise(W, H, 26, rng)))[..., None] * .7; a = a * (1 - low) + np.array([92, 74, 58]) * low
    mist = (noise(W, H, 70, rng) - .5)[..., None] * 16; return Image.fromarray((a + mist).clip(0, 255).astype(np.uint8))


def bottle(p, far, x, y, turn, hose=None, wheel='green'):
    """50 kg 가스통 하나. 지름 0.37 m, 밸브까지 1.42 m."""
    n = 20 if far else 56; R = .185
    with p.at(x, y, 0, yaw=turn):
        dome = [(R * math.cos(t) ** .72, 1.085 + .185 * math.sin(t)) for t in np.linspace(0, 1.38, 5 if far else 14)]; bead = [] if far else [(R, 1.045), (R + .0032, 1.050), (R + .0032, 1.058), (R, 1.063)]
        low = [] if far else [(R, .155), (R + .0032, .160), (R + .0032, .168), (R, .173)]
        p.lathe('steel_art', [(R - .012, 0), (R - .010, .062), (R - .004, .080), (R, .110)] + low + bead + dome, n=n, cap0=False)
        p.lathe('rust', [(.062, 1.262), (.064, 1.276), (.046, 1.284), (.044, 1.302), (.030, 1.306)], n=n // 2, cap0=False)
        p.lathe('brass', [(.019, 1.300), (.019, 1.330), (.023, 1.333), (.023, 1.356), (.014, 1.362), (.012, 1.384)], n=6 if far else 14)
        p.path('brass', [(0, 0, 1.345), (0, -.058, 1.345)], .0125, n=6 if far else 12); p.path('brass', [(0, 0, 1.345), (0, .034, 1.345)], .009, n=6 if far else 10)
        # 손잡이 바퀴: 둘레가 물결치는 초록 플라스틱
        k = 12 if far else 48; w = [np.array([(r * (1 + .07 * math.cos(6 * t)) * math.cos(t), r * (1 + .07 * math.cos(6 * t)) * math.sin(t), z) for t in np.linspace(0, math.tau, k, endpoint=False)]) for r, z in ((.024, 1.384), (.031, 1.387), (.032, 1.400), (.027, 1.406), (.010, 1.408))]; p.loft(wheel, w)
        if not far: p.lathe('brass', [(.006, 1.408), (.005, 1.412)], n=8, cap0=False)


@prop('mouth_gas_four', '은회색 50 kg 가스통 넷과 사슬, 검은 호스. 폭 0.90 m, 깊이 1.04 m, 높이 1.42 m. 벽면이 y=0, 바닥이 원점')
def _(p, far):
    p.mat('steel_art', '#ffffff', .38, .10, tex=bottle_art()); p.mat('rust', '#ffffff', .85, tex=paint('#5f4a3c', 813, 128, rust=.4)); p.mat('brass', '#6d6552', .5, .15); p.mat('green', '#1f5c3b', .45); p.mat('dark', '#33393a', .55); p.mat('hose', '#17191a', .6); p.mat('link', '#6f665a', .6, .12)
    spots = ((-.19, -.40, 20), (.25, -.34, -35), (-.27, -.85, -26), (.23, -.79, -30)); m = 5 if far else 9
    for i, (x, y, t) in enumerate(spots): bottle(p, far, x, y, t, wheel='dark' if i == 0 else 'green')
    # 밸브에서 벽의 조정기로 모이는 호스
    for (x, y, t), e in zip(spots, ((.46, 1.46), (.56, 1.46), (.49, 1.43), (.53, 1.43))):
        a = math.radians(t); f = np.array((math.sin(a), -math.cos(a), 0)); s = np.array((x, y, 1.345)); q = s + f * .058
        p.path('hose', [q, q + f * .05 + (0, 0, -.015), q + f * .06 + (math.copysign(.10, x), .03, -.05), ((x + e[0]) / 2, y * .55, 1.33), (e[0], -.065, e[1] - .14), (e[0], -.050, e[1])], .0075, n=m, bend=.09); p.lathe_at('brass', *(q - (0, 0, .010)), [(.013, 0), (.013, .020)], 6)
    R = .189; path = [(-.62, -.004, 1.02), (-.54, -.40, .97)]
    for (x, y), a0, a1 in (((-.27, -.85), 185, 264), ((.23, -.79), 276, 352)): path += [(x + R * math.cos(math.radians(a)), y + R * math.sin(math.radians(a)), .93 - .045 * math.sin(math.pi * (i / 5))) for i, a in enumerate(np.linspace(a0, a1, 6))]
    path += [(.50, -.38, .95), (.60, -.004, 1.03)]
    if far: p.path('link', path, .005, n=4)
    else:
        chain(p, 'link', path)
        for x, z in ((-.62, 1.02), (.60, 1.03)): p.ring('link', (x, -.012, z), .012, .003, axis='x', n=14, m=5)


@prop('mouth_gas_bag', '회색 비닐을 씌운 가스통. 위를 끈으로 묶었다. 폭 0.44 m, 높이 1.46 m')
def _(p, far):
    im = crumple('#6b6c6b', 821, .16); a = np.asarray(im, float); rng = np.random.default_rng(822); h, w = a.shape[:2]; g = (np.clip((np.linspace(0, 1, h)[:, None] - .45) / .5, 0, 1) * noise(w, h, 40, rng))[..., None] * .55; a = a * (1 - g) + np.array([92, 90, 66]) * g
    p.mat('bag', '#ffffff', .30, tex=Image.fromarray(a.clip(0, 255).astype(np.uint8)), double=True); p.mat('string', '#a8a290', .8)
    nx, nz = (28, 18) if far else (132, 96); H = np.zeros((nz + 1, nx))
    # 비닐 구김: 능선이 날카로운 잡음을 크기를 바꿔 겹친다. 둘레로는 이어진다.
    for cx, cz, k in ((4, 5, 1.), (7, 13, .70), (13, 26, .42), (28, 48, .20)):
        t = rng.random((cz + 1, cx)); t = np.hstack([t, t[:, :2]]); m = np.asarray(Image.fromarray((t * 255).astype(np.uint8)).resize((nx * 2, nz + 1), Image.BICUBIC, box=(.5, 0, cx + .5, cz + 1)), float)[:, ::2] / 255; H += k * (1 - 2 * abs(2 * m - 1))
    H /= 1.6; V, UV, F = [], [], []
    for j in range(nz + 1):
        v = j / nz; z = 1.455 * (1 - v) ** 1.0 + .012
        # 통 어깨까지는 둥글고 밸브 위에서 오므라들었다가 끝이 벌어진다.
        r = np.interp(z, (0, .10, 1.06, 1.16, 1.24, 1.29, 1.325, 1.36, 1.42, 1.47), (.212, .206, .202, .186, .145, .092, .040, .052, .078, .092)); amp = np.interp(z, (0, .3, 1.0, 1.25, 1.33, 1.47), (.036, .027, .024, .028, .010, .034))
        for i in range(nx + 1):
            t = math.tau * i / nx; q = r + amp * H[j, i % nx] + (.016 * abs(math.sin(6.5 * t + 1)) * (z > 1.33)); lean = .035 * max(0, z - 1.25) / .2
            V.append((q * math.cos(t) - lean, q * math.sin(t), z + (.030 * math.sin(3 * t + 1) + .02 * math.sin(7 * t)) * (max(0, z - 1.36) / .1 + (z < .1) * .5))); UV.append((2 * i / nx, v))
    for j in range(nz):
        for i in range(nx): q = [j * (nx + 1) + i, (j + 1) * (nx + 1) + i, (j + 1) * (nx + 1) + i + 1, j * (nx + 1) + i + 1]; F += [q[0], q[1], q[2], q[0], q[2], q[3]]
    p.add('bag', V, F, UV, smooth=True)
    if not far:
        for z in (1.322, 1.330): p.ring('string', (-.014, 0, z), .052, .0028, axis='z', n=30, m=5)
        p.path('string', [(-.01, -.052, 1.326), (.005, -.095, 1.29), (.010, -.165, 1.21)], .0026, n=5); p.path('string', [(-.01, -.052, 1.326), (-.03, -.100, 1.28), (-.04, -.155, 1.23)], .0026, n=5)


# ---------------------------------------------------------------- 실외기와 온수기

def weathered(base, seed, size=512, top=False, rust=.0):
    """볕에 바랜 플라스틱과 도장. top 은 비를 맞아 물때와 녹이 고인 윗면이다."""
    a = np.asarray(paint(base, seed, size, streak=.10 if top else .26, rust=rust, dirt=.12 if top else .42, edge=.10, fade=.10), float)
    if top:
        rng = np.random.default_rng(seed + 1); n = .5 * noise(size, size, 70, rng) + .3 * noise(size, size, 20, rng) + .2 * noise(size, size, 6, rng); y, x = np.mgrid[0:size, 0:size] / size
        m = (np.clip((n - .47) * 4.2, 0, 1) * .62)[..., None]; a = a * (1 - m) + np.array([112, 108, 90]) * m
        e = np.minimum(np.minimum(x, 1 - x), np.minimum(y, 1 - y)); m = (np.exp(-e * 26) * noise(size, size, 18, rng) * .75)[..., None]; a = a * (1 - m) + np.array([84, 80, 62]) * m
        s = np.exp(-(((x - .72) / .10) ** 2 + ((y - .74) / .035) ** 2)) * (.5 + .7 * noise(size, size, 9, rng)); s = np.clip(s, 0, .85)[..., None]; a = a * (1 - s) + np.array([150, 98, 52]) * s
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def blades(p, x, y, z, R, far):
    """살 뒤에 비치는 날개 셋과 가운데 통."""
    with p.at(x, y, z, pitch=90): p.lathe('fan', [(R * .24, -.03), (R * .24, .02), (R * .16, .035), (.001, .038)], n=10 if far else 20)
    for i in range(3):
        V = []
        for a, d in ((0, .0), (16, .010), (34, .024), (54, .042)):
            for r in (R * .20, R * .60, R * .92): t = math.radians(i * 120 + a + r / R * 24); V.append((x + r * math.cos(t), y + d, z + r * math.sin(t)))
        F = [f for u in range(3) for v in range(2) for f in (u * 3 + v, u * 3 + v + 1, u * 3 + v + 4, u * 3 + v, u * 3 + v + 4, u * 3 + v + 3)]; p.add('fan', V, F, [(0, 0)] * 12, smooth=True)


def outdoor(p, far, w, h, d, kind, base, seed, gx, feet=True, rust=0., web=False):
    """벽을 등진 실외기. 앞면이 y=-d. kind 는 'slat'(네모 살) 이나 'round'(둥근 살)."""
    s = 1 if far else 4; p.mat('shell', '#ffffff', .48, tex=weathered(base, seed, 512, rust=rust)); p.mat('lid', '#ffffff', .55, tex=weathered(base, seed + 3, 512, True, rust)); p.mat('hole', '#101213', .9); p.mat('fan', '#33383a', .7, double=True); p.mat('foot', '#ffffff', .7, tex=paint('#76746c', seed + 5, 128, rust=.5, dirt=.5)); p.mat('grill', '#ffffff', .55, tex=paint(base, seed + 6, 128, streak=.35, dirt=.4)); p.mat('note', '#ffffff', .6, tex=wear(sticker(160, 110, seed), seed, .2, .3)); p.mat('ink', '#3a4042', .6)
    z0 = .035 if feet else .0; f = -d
    # 앞판에 구멍을 내려고 몸통을 네 조각과 뒤판으로 나눈다.
    if kind == 'slat': x0, x1, za, zb = gx[0], gx[1], z0 + .055, h - .055
    else: cx, R = gx; cz = z0 + (h - z0) * .5; x0, x1, za, zb = cx - R - .012, cx + R + .012, cz - R - .012, cz + R + .012
    p.rbox('shell', -w / 2, w / 2, f + .016, 0, z0, h - .012, r=.012, seg=s, skip=('-y',)); U = lambda x, z: ((x + w / 2) / w, 1 - (z - z0) / (h - z0))
    if kind == 'slat':
        for a, b, c, e in ((-w / 2, x0, z0, h - .012), (x1, w / 2, z0, h - .012), (x0, x1, z0, za), (x0, x1, zb, h - .012)): p.add('shell', [(a, f, c), (b, f, c), (b, f, e), (a, f, e)], [0, 1, 2, 0, 2, 3], [U(a, c), U(b, c), U(b, e), U(a, e)])
        for a, b, c, e in ((x0, za, x1, za), (x1, za, x1, zb), (x1, zb, x0, zb), (x0, zb, x0, za)): p.add('shell', [(a, f, b), (a, f + .03, b), (c, f + .03, e), (c, f, e)], [0, 1, 2, 0, 2, 3], [(0, 0), (0, .05), (.4, .05), (.4, 0)])
    else:
        k = 24 if far else 72; T = np.linspace(0, math.tau, k, endpoint=False); inner = [(cx + (R + .006) * math.cos(t), cz + (R + .006) * math.sin(t)) for t in T]; lo, hi = np.array((-w / 2, z0)), np.array((w / 2, h - .012)); outer = []
        for t in T:
            v = np.array((math.cos(t), math.sin(t))); q = min((hi[i] - (cx, cz)[i]) / v[i] if v[i] > 1e-9 else (lo[i] - (cx, cz)[i]) / v[i] if v[i] < -1e-9 else 9 for i in (0, 1)); outer.append((cx + q * v[0], cz + q * v[1]))
        V = [(x, f, z) for x, z in inner + outer]; p.add('shell', V, [g for i in range(k) for g in (i, k + i, k + (i + 1) % k, i, k + (i + 1) % k, (i + 1) % k)], [U(x, z) for x, z in inner + outer])
        for (x, z), q in (((lo[0], lo[1]), 0), ((hi[0], lo[1]), 0), ((hi[0], hi[1]), 0), ((lo[0], hi[1]), 0)):   # 모서리 세모 틈
            a = math.atan2(z - cz, x - cx) % math.tau; i = int(a / math.tau * k); p.add('shell', [(outer[i % k][0], f, outer[i % k][1]), (x, f, z), (outer[(i + 1) % k][0], f, outer[(i + 1) % k][1])], [0, 1, 2], [U(*outer[i % k]), U(x, z), U(*outer[(i + 1) % k])])
        with p.at(cx, f, cz, pitch=90): p.lathe('shell', [(R + .026, 0), (R + .024, .007), (R + .012, .011), (R + .002, .008), (R, -.004), (R, -.03)], n=k, cap0=False, cap1=False)
    p.box('hole', x0 - .02, x1 + .02, f + .118, f + .122, za - .02, zb + .02, skip=('+y',)); mid = ((x0 + x1) / 2, (za + zb) / 2); r = min(x1 - x0, zb - za) / 2 * .94
    for a in ((x0 - .02, x0 - .018, za, zb), (x1 + .018, x1 + .02, za, zb), (x0, x1, za - .02, za - .018), (x0, x1, zb + .018, zb + .02)): p.box('hole', a[0], a[1], f + .02, f + .12, a[2], a[3])
    blades(p, mid[0], f + .050, mid[1], r, far)
    # 살: 가로는 촘촘하고 세로 몇 줄이 받친다.
    if web:                                                     # 철사를 둥글게 겹겹이 두른 큰 망
        c = ((x0 + x1) / 2, f + .001, mid[1]); q = 0
        for i in range(1, 6 if far else 19): p.ring('grill', c, R * i / (6 if far else 19), .0022 if not far else .005, n=20 if far else 64, m=4)
        for i in range(8 if far else 24):
            t = math.tau * i / (8 if far else 24); L = [(c[0] + R * u * math.cos(t + .5 * u), f + .004, c[2] + R * u * math.sin(t + .5 * u)) for u in (np.linspace(.16, 1, 3 if far else 7))]; p.path('grill', L, .0020, n=4, bend=.02, steps=2)
        p.rbox('grill', c[0] - .050, c[0] + .050, f - .006, f + .004, c[2] - .060, c[2] + .060, r=.004, seg=1)
    else: q = 14 if far else (46 if kind == 'slat' else 38)
    for i in range(1, q):
        z = za + (zb - za) * i / q; t = .0021 if not far else .006
        if kind == 'slat': a, b = x0, x1
        else:
            if abs(z - mid[1]) >= R - .004: continue
            e = math.sqrt(R * R - (z - mid[1]) ** 2); a, b = mid[0] - e, mid[0] + e
        p.box('grill', a, b, f - .001, f + .006, z - t, z + t, skip=('-x', '+x', '+y'))
    if not far and not web:
        c = 7 if kind == 'slat' else 5
        for i in range(1, c):
            x = x0 + (x1 - x0) * i / c
            if kind == 'slat': a, b = za, zb
            else: e = math.sqrt(max(0, R * R - (x - mid[0]) ** 2)); a, b = mid[1] - e, mid[1] + e
            p.box('grill', x - .002, x + .002, f + .001, f + .009, a, b, skip=('-z', '+z', '+y'))
    p.rbox('lid', -w / 2 - .006, w / 2 + .006, f - .006, .004, h - .020, h, r=.009, seg=s)
    if feet:
        for x in (-w * .34, w * .34): p.rbox('foot', x - .030, x + .030, f - .030, .010, 0, .036, r=.004, seg=1); [screw(p, 'foot', x, f - .030, .018, .006)] if not far else None
    # 이음매, 손잡이 홈, 배관 덮개, 표찰
    if not far:
        x = (x1 + w / 2) / 2 if kind == 'slat' else x0 - .01; p.box('ink', x1 + .012, x1 + .0135, f - .0006, f, z0 + .01, h - .022) if kind == 'slat' else None
        for z in (z0 + .03, h - .045):
            for x in (-w / 2 + .018, w / 2 - .018): screw(p, 'foot', x, f, z, .005)
        for i in range(7): z = z0 + .10 + i * .022; p.box('ink', w / 2 - .0002, w / 2 + .0006, f + .10, -.05, z, z + .006)
        p.rbox('shell', w / 2 - .002, w / 2 + .030, f + .09, f + .21, z0 + .09, z0 + .27, r=.012, seg=2)
        with p.at(w / 2 + .001, -.10, h - .16, yaw=90): p.face('note', (-.05, 0, -.035), X, Z, .10, .07, True)


@prop('mouth_ac_wide', '바랜 실외기. 네모 살, 윗면에 물때와 녹. 0.74×0.58×0.29 m. 뒷면이 y=0')
def _(p, far):
    outdoor(p, far, .74, .58, .29, 'slat', '#a5a294', 831, (-.345, .150)); p.mat('mark', '#ffffff', .5, tex=paint('#59706d', 832, 64, dirt=.3))
    if not far: p.box('mark', .195, .242, -.2912, -.2902, .455, .478); p.path('ink', [(-.02, -.12, .581), (.01, -.10, .590), (.035, -.13, .581)], .004, n=5)


@prop('mouth_ac_narrow', '좁은 실외기. 둥근 살, 윗면 때. 0.72×0.60×0.28 m. 뒷면이 y=0')
def _(p, far): outdoor(p, far, .72, .60, .28, 'round', '#a9a89e', 841, (-.085, .226))


@prop('mouth_ac_eave', '처마 위에 얹은 큰 실외기. 네모 살, 받침 토막 둘. 0.84×0.62×0.32 m. 뒷면이 y=0')
def _(p, far):
    with p.at(0, 0, .05): outdoor(p, far, .84, .62, .32, 'slat', '#a9a48f', 851, (-.395, .110)); p.mat('mark', '#4d5654', .5); None if far else p.add('mark', [(.225, -.3212, .515), (.250, -.3212, .515), (.2375, -.3212, .490)], [0, 2, 1], [(0, 0), (1, 0), (.5, 1)])
    p.mat('block', '#ffffff', .8, tex=wood('#6f5a48', 852))
    for x in (-.28, .28): p.rbox('block', x - .05, x + .05, -.37, .02, 0, .05, r=.004, seg=1)


@prop('mouth_ac_big', '덧칸 지붕의 큰 실외기. 둥근 철사망과 접힌 옆판. 1.02×0.98×0.36 m. 뒷면이 y=0')
def _(p, far):
    outdoor(p, far, 1.02, .98, .36, 'round', '#98978c', 855, (-.115, .355), web=True); p.mat('seam', '#4a4c48', .7)
    if not far: p.box('seam', .285, .2875, -.3608, -.3598, .05, .95); p.box('seam', .30, .50, -.3608, -.3598, .300, .3025); p.rbox('ink', .37, .44, -.364, -.358, .36, .44, r=.004, seg=1); p.rbox('foot', .02, .16, -.40, -.36, .0, .07, r=.004, seg=1)


@prop('mouth_ac_rust', '윗면에 녹물이 흐른 실외기. 네모 살. 0.78×0.56×0.28 m. 뒷면이 y=0')
def _(p, far): outdoor(p, far, .78, .56, .28, 'slat', '#aaa698', 861, (-.365, .150), rust=.42)


@prop('mouth_water_heater', '벽걸이 온수기. 0.47×0.80×0.24 m. 검은 배기 틈과 표찰, 아래 급수관과 감싼 관. 벽면이 y=0, 몸통 아래 가운데가 원점')
def _(p, far):
    s = 1 if far else 5; n = 6 if far else 14; w, h, d = .47, .80, .235; p.mat('body', '#ffffff', .42, tex=weathered('#8b877f', 871, 512)); p.mat('black', '#121314', .5); p.mat('steel', '#8d908e', .45, .2); p.mat('note', '#ffffff', .55, tex=wear(sticker(90, 260, 872, '#8d9aa0'), 872, .12, .2)); p.mat('small', '#ffffff', .55, tex=wear(sticker(110, 90, 873, '#8d9aa0'), 873, .12, .2)); p.mat('wrap', '#ffffff', .75, tex=paint('#989078', 874, 128, streak=.35, dirt=.5)); p.mat('name', '#8a3b34', .5); p.mat('valve', '#7e7a6e', .5, .2)
    p.rbox('body', -w / 2 + .010, w / 2 - .010, -.150, -.028, .010, h - .006, r=.012, seg=2); p.rbox('body', -w / 2, w / 2, -d, -.118, 0, h, r=.026, seg=s)
    # 배기 틈: 검은 입구와 두 줄 쇠 입술
    p.rbox('black', -.165, .085, -d - .010, -d + .004, .640, .686, r=.010, seg=2); p.rbox('steel', -.150, .070, -d - .014, -d - .006, .667, .676, r=.003, seg=1); p.rbox('steel', -.150, .070, -d - .013, -d - .006, .648, .654, r=.003, seg=1)
    for x0, x1, z in ((-.19, -.06, .055), (.01, .16, .055)): p.rbox('black', x0, x1, -d - .0015, -d + .002, z, z + .010, r=.0012, seg=1)
    if not far:
        p.box('note', -.118, -.045, -d - .0014, -d - .0002, .110, .330, fit=('-y',)); p.box('name', .030, .082, -d - .0012, -d - .0002, .578, .587)
        with p.at(w / 2 + .0006, -.17, .16, yaw=90): p.face('small', (-.035, 0, -.03), X, Z, .07, .06, True)
        for x in (-.21, .21):
            for z in (.03, .77): screw(p, 'steel', x, -d, z, .006)
        p.box('black', w / 2 - .0014, w / 2 + .0008, -.128, -.1265, .03, .77)
    for z0, z1 in ((h - .012, h + .050), (-.050, .012)):
        p.box('steel', -.115, .115, -.030, -.026, z0, z1); p.box('steel', -.115, .115, -.030, 0, z0 if z0 < 0 else z1 - .003, z0 + .003 if z0 < 0 else z1)
        if not far: [screw(p, 'steel', x, -.031, (z0 + z1) / 2 + (.016 if z0 > 0 else -.016), .007) for x in (-.08, 0, .08)]
    # 아래: 밸브 셋과 감싼 관 둘이 앞으로 돌아 벽으로 들어간다.
    for x, r in ((-.085, .012), (-.02, .012), (.075, .013)): p.lathe_at('valve', x, -.135, -.055, [(r, 0), (r * 1.5, .004), (r * 1.5, .026), (r, .030), (r, .056)], n)
    p.path('wrap', [(-.085, -.135, -.045), (-.085, -.135, -.33), (-.235, -.150, -.35), (-.235, -.012, -.335)], .021, n=n, bend=.05); p.path('wrap', [(.075, -.135, -.045), (.075, -.135, -.41), (-.200, -.165, -.43), (-.260, -.165, -.36), (-.260, -.012, -.35)], .028, n=n, bend=.055)
    p.path('valve', [(-.02, -.135, -.05), (-.02, -.120, -.16), (-.03, -.012, -.18)], .009, n=n, bend=.03)
    if not far: p.lathe_at('valve', .012, -.135, -.075, [(.006, 0), (.016, .003), (.016, .012), (.006, .015)], 10)


# ---------------------------------------------------------------- 환풍기 덮개

def hood(p, far, w, h, d, mat, seams=(), latch=False, lip=.5):
    """벽에서 둥글게 굽어 내려오는 덮개. 아래가 열려 있고 옆은 납작한 판이다."""
    k = 8 if far else 26; T = np.linspace(0, math.pi / 2, k); prof = [(-.0, h)] + [(-(d * .34) - d * .66 * math.sin(t), h * lip + h * (1 - lip) * math.cos(t)) for t in T] + [(-d - .004, .0)]
    L = np.concatenate([[0], np.cumsum([math.dist(a, b) for a, b in zip(prof, prof[1:])])]); L /= L[-1]
    def skin(x0, x1, off, m, inside=False):
        V, UV, F = [], [], []; P = np.array(prof); G = np.gradient(P, axis=0); N = np.stack([G[:, 1], -G[:, 0]], 1); N /= np.linalg.norm(N, axis=1, keepdims=True); N *= -1 if N[len(N) // 2] @ (-1, 1) < 0 else 1; Q = P + N * off
        for (y, z), v in zip(Q, L): V += [(x0, y, z), (x1, y, z)]; UV += [((x0 + w / 2) / w, v), ((x1 + w / 2) / w, v)]
        for i in range(len(Q) - 1): F += [2 * i, 2 * i + 3, 2 * i + 1, 2 * i, 2 * i + 2, 2 * i + 3] if not inside else [2 * i, 2 * i + 1, 2 * i + 3, 2 * i, 2 * i + 3, 2 * i + 2]
        p.add(m, V, F, UV, smooth=True)
        return Q
    skin(-w / 2, w / 2, 0, mat); skin(-w / 2 + .002, w / 2 - .002, -.004, 'inside', True)
    for x0, x1 in seams:
        Q = skin(x0, x1, .010, 'seam')
        for x, s in ((x0, -1), (x1, 1)):
            for a, b, c, e in zip(prof, prof[1:], Q, Q[1:]): V = [(x, *a), (x, *b), (x, *e), (x, *c)]; p.add('side', V, [0, 1, 2, 0, 2, 3] if s > 0 else [0, 2, 1, 0, 3, 2], [(0, 0)] * 4)
    for x, s in ((-w / 2, -1), (w / 2, 1)):
        V = [(x, 0, 0)] + [(x, y, z) for y, z in prof]; F = [f for i in range(1, len(V) - 1) for f in ((0, i, i + 1) if s < 0 else (0, i + 1, i))]
        t = np.cross(np.subtract(V[F[1]], V[F[0]]), np.subtract(V[F[2]], V[F[0]]))[0] * s
        if t < 0: F = [F[i + j] for i in range(0, len(F), 3) for j in (0, 2, 1)]
        p.add('side', V, F, [(-y / d, 1 - z / h) for _, y, z in V]); p.add('inside', [(x - s * .003, y, z) for _, y, z in V], [F[i + j] for i in range(0, len(F), 3) for j in (0, 2, 1)], [(0, 0)] * len(V))
        if not far: p.path(mat, [(x, *q) for q in prof], .0042, n=6, bend=.002)
    p.seg(mat, (-w / 2, -d - .003, .002), (w / 2, -d - .003, .002), .0055, n=5 if far else 8)
    # 벽에 대는 테와 안쪽 어둠, 날개
    for a in ((-w / 2 - .020, -w / 2, 0, h + .018), (w / 2, w / 2 + .020, 0, h + .018), (-w / 2, w / 2, h, h + .018)): p.box('side', a[0], a[1], -.005, 0, a[2], a[3])
    p.box('hole', -w / 2 + .004, w / 2 - .004, -.006, -.002, .004, h - .01)
    if not far:
        for i in range(6): z = .02 + i * h * .13; p.add('inside', [(-w / 2 + .01, -.012, z + .030), (w / 2 - .01, -.012, z + .030), (w / 2 - .01, -.040, z), (-w / 2 + .01, -.040, z)], [0, 1, 2, 0, 2, 3, 0, 2, 1, 0, 3, 2], [(0, 0)] * 4)
        for x in (-w / 2 - .010, w / 2 + .010):
            for z in (.03, h - .03): screw(p, 'nail', x, -.005, z, .0055)
        for x, _ in seams:
            for t in (.12, .55, .92): j = int(t * (len(prof) - 1)); y, z = prof[j]; p.lathe_at('nail', x + .010, y - .002, z + .003, [(.0045, 0), (.0035, .003)], 6)
    if latch and not far: y, z = prof[int(len(prof) * .62)]; p.rbox('nail', -.018, .018, y - .022, y + .020, z - .024, z + .030, r=.005, seg=1); p.ring('nail', (0, y - .030, z - .030), .012, .003, n=12, m=5)


def hood_mats(p, base, seed, rust, stain):
    a = np.asarray(paint(base, seed, 512, streak=.34, rust=rust, dirt=.45, edge=.22, fade=.12), float); rng = np.random.default_rng(seed); m = (np.clip(noise(512, 512, 60, rng) * .7 + noise(512, 512, 14, rng) * .3 - .42, 0, 1) * stain)[..., None]; a = a * (1 - m) + np.array([116, 84, 44]) * m; im = Image.fromarray(a.clip(0, 255).astype(np.uint8))
    p.mat('skin', '#ffffff', .55, tex=im); p.mat('seam', '#ffffff', .5, tex=paint(base, seed + 2, 128, streak=.2, rust=rust * .5, dirt=.3)); p.mat('side', '#ffffff', .6, tex=paint(base, seed + 1, 256, streak=.45, rust=rust, dirt=.6, edge=.25)); p.mat('inside', '#24221d', .9); p.mat('hole', '#0b0b0b', 1.); p.mat('nail', '#6b5c48', .6, .1)


@prop('mouth_hood_amber', '베이지로 바랜 둥근 환풍기 덮개. 이음 띠 셋. 0.46×0.36 m, 벽에서 0.34 m. 벽면이 y=0, 아래 가운데가 원점')
def _(p, far): hood_mats(p, '#a29576', 881, .10, .7); hood(p, far, .46, .36, .34, 'skin', ((-.228, -.198), (-.070, -.040), (.198, .228)))


@prop('mouth_hood_moss', '회녹색으로 때가 앉은 둥근 환풍기 덮개. 0.46×0.36 m, 벽에서 0.34 m. 벽면이 y=0, 아래 가운데가 원점')
def _(p, far): hood_mats(p, '#908a77', 885, .06, .6); hood(p, far, .46, .36, .34, 'skin', ((-.228, -.200), (-.068, -.040), (.200, .228)))


@prop('mouth_hood_latch', '걸쇠 달린 크림색 환풍기 덮개. 0.37×0.31 m, 벽에서 0.27 m. 벽면이 y=0, 아래 가운데가 원점')
def _(p, far): hood_mats(p, '#aaa68c', 889, .08, .5); hood(p, far, .37, .31, .27, 'skin', ((-.183, -.158), (-.018, .018), (.158, .183)), True)


@prop('mouth_hood_white', '회벽의 갈회색 둥근 환풍기 덮개. 0.36×0.34 m, 벽에서 0.26 m. 벽면이 y=0, 아래 가운데가 원점')
def _(p, far): hood_mats(p, '#83786a', 893, .05, .35); hood(p, far, .36, .34, .26, 'skin', (), False, .35)
