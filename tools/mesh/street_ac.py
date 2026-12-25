"""실외기. 참배길 집 앞(N137)과 상점가 2층(N205) 거리 사진에서 읽은 짜임을 따른다. 회사 이름은 넣지 않는다.

ac_round 는 왼쪽이 둥글고 오른쪽이 곧은 바람구멍에 겹겹의 플라스틱 살, 옆면은 냉각핀이 비치는 일곱 칸이다.
폭과 높이, 벽에서 나온 깊이는 놓는 쪽에서 쓰니 바꾸지 않는다.
"""
import math
import numpy as np
from PIL import Image
from street_lib import noise, paint, prop, sticker

V3 = lambda *a: np.array(a, float)


def fins(size=128, tone=(1., 1.03, 1.08)):
    """촘촘한 냉각핀과 그 사이를 지나는 구리관."""
    a = np.zeros((size, size)) + 40; a[:, ::3] = 86; a[:, 1::3] = 60; a[size // 16::size // 8] *= .55
    a = a * (.7 + .45 * noise(size, size, 26, np.random.default_rng(4))); return Image.fromarray((a[..., None] * np.array(tone)).clip(0, 255).astype(np.uint8))


def mats(p, tone, seed, rust):
    p.mat('body_paint', '#ffffff', .55, tex=paint(tone, seed, rust=rust, streak=.34, dirt=.5))
    p.mat('lid_paint', '#ffffff', .6, tex=paint(tone, seed + 1, rust=rust * .8, streak=.1, dirt=.12, fade=.1))
    p.mat('dark', '#4c4d4a', .7); p.mat('black', '#141617', .85); p.mat('blade', '#33383a', .6, double=True); p.mat('fins', '#ffffff', .6, .35, tex=fins()); p.mat('deep', '#1d1f20', .8)
    p.mat('wrap', '#ffffff', .9, tex=paint('#c4bfae', seed + 6, 128, streak=.45, dirt=.5)); p.mat('drain', '#8f938e', .8); p.mat('putty', '#a9a08a', .95)


def feet(p, w, d, far):
    for s in (-1, 1):
        x = s * w * .34; p.box('dark', x - .022, x + .022, -d - .03, .02, 0, .012); p.box('dark', x - .022, x - .018, -d - .03, .02, .012, .03)
        if not far:
            for y in (-d - .016, .008): p.lathe_at('dark', x + .004, y, .012, [(.009, 0), (.009, .006), (.004, .006), (.004, .012)], 6)
    return .012


def shell(p, w, d, h, b, far):
    """몸통, 뚜껑, 옆 냉각핀 칸. 앞은 비워 두고 front 가 막는다."""
    seg = 1 if far else 3; top = b + h
    p.rbox('body_paint', -w / 2, w / 2, -d, 0, b, top - .012, r=.012, seg=seg, skip=('-y', '+z', '-x'), mats={'+y': 'fins'})
    p.rbox('lid_paint', -w / 2 - .006, w / 2 + .006, -d - .008, .006, top - .030, top, r=.012, seg=seg)
    if not far:   # 뚜껑의 얕은 눌림과 이음선
        for y in (-d * .30, -d * .68): p.rbox('lid_paint', -w / 2 + .05, w / 2 - .05, y - .016, y + .016, top - .004, top + .0022, r=.003, seg=1)
        p.box('black', -w / 2 - .001, w / 2 + .001, -d - .001, 0, top - .0325, top - .0305)
    # 왼쪽 옆: 테두리 안쪽에 냉각핀을 두고 살로 칸을 나눈다.
    y0, y1, z0, z1 = -d + .034, -.030, b + .035, top - .055; x = -w / 2; q = lambda y, z: ((y + d) / d, 1 - (z - b) / h)
    for a0, a1, c0, c1 in ((-d, y0, b, top - .012), (y1, 0, b, top - .012), (y0, y1, b, z0), (y0, y1, z1, top - .012)):
        p.add('body_paint', [(x, a0, c0), (x, a1, c0), (x, a1, c1), (x, a0, c1)], [0, 2, 1, 0, 3, 2], [q(a0, c0), q(a1, c0), q(a1, c1), q(a0, c1)])
    e = .014; p.add('fins', [(x + e, y0, z0), (x + e, y1, z0), (x + e, y1, z1), (x + e, y0, z1)], [0, 2, 1, 0, 3, 2], [(0, 2), (1.4, 2), (1.4, 0), (0, 0)])
    for a, c, u, v in (((x, y0, z0), (x, y0, z1), (e, 0, 0), 1), ((x, y1, z1), (x, y1, z0), (e, 0, 0), 1), ((x, y0, z1), (x, y1, z1), (e, 0, 0), 1), ((x, y1, z0), (x, y0, z0), (e, 0, 0), 1)):
        a, c, u = V3(*a), V3(*c), V3(*u); F = [0, 1, 2, 0, 2, 3]; P = [a, c, c + u, a + u]; m = V3(x, (y0 + y1) / 2, (z0 + z1) / 2) - a
        if np.cross(c - a, u) @ m < 0: F = [0, 2, 1, 0, 3, 2]
        p.add('body_paint', P, F, [(.3, .3), (.35, .3), (.35, .32), (.3, .32)])
    n = 4 if far else 7
    for i in range(1, n): z = z0 + (z1 - z0) * i / n; p.box('body_paint', x - .001, x + .006, y0, y1, z - .0045, z + .0045, skip=('-y', '+y'))
    if not far: p.box('body_paint', x + .001, x + .006, (y0 + y1) / 2 - .003, (y0 + y1) / 2 + .003, z0, z1, skip=('-z', '+z'))


def pipes(p, w, d, h, b, far):
    """오른쪽: 이음선, 손잡이 홈, 밸브 덮개, 테이프를 감은 배관과 물 빠지는 주름관."""
    x = w / 2; n = 6 if far else 12
    p.rbox('lid_paint', x - .002, x + .042, -d * .80, -d * .24, b + .07, b + .27, r=.014, seg=1 if far else 3)
    run = [(x + .024, -d * .52, b + .10), (x + .024, -d * .52, .052), (x + .050, -.030, .046), (x + .055, .06, .046)]
    p.path('wrap', run, .029, n=n, bend=.05)
    p.path('drain', [(x - .11, -d * .40, b + .006), (x - .08, -d * .39, .011), (x + .02, -d * .34, .012), (x + .055, -d * .24, .010), (x + .070, -d * .62, .009)], .0085, n=5 if far else 8, bend=.03)
    if far: return
    for z in (.050, .062, .074, .086): p.ring('wrap', (x + .024, -d * .52, z), .0290, .0016, axis='z', n=16, m=4)
    for y in (-.080, -.060, -.040): p.ring('wrap', (x + .046, y, .047), .0290, .0016, axis='y', n=16, m=4)
    p.rbox('putty', x + .012, x + .098, -.012, .004, .004, .088, r=.012, seg=2)
    p.rbox('body_paint', x - .0005, x + .003, -d * .86, -d * .16, b + .30, b + h - .045, r=.002, seg=1)
    p.rbox('black', x - .006, x + .0036, -d * .66, -d * .32, b + h - .115, b + h - .085, r=.004, seg=1); p.rbox('body_paint', x, x + .010, -d * .68, -d * .30, b + h - .085, b + h - .077, r=.003, seg=1)
    for y, z in ((-d * .76, b + .255), (-d * .28, b + .255), (-d * .52, b + .085)): p.seg('dark', (x + .040, y, z), (x + .0445, y, z), .005, n=8)


def fan(p, cx, cz, R, y, far):
    """앞에서 보이는 안쪽. 검은 통 속에 비틀린 날개 셋과 모터 축."""
    n = 20 if far else 44; A = np.linspace(0, 2 * math.pi, n + 1); deep = .085
    V = [(cx + R * math.cos(a), y + k, cz + R * math.sin(a)) for a in A for k in (0, deep)]; F = []
    for i in range(n): q = [2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2]; F += [q[0], q[1], q[2], q[0], q[2], q[3]]
    F = np.array(F).reshape(-1, 3); P = np.array(V)[F[0]]
    if np.cross(P[1] - P[0], P[2] - P[0]) @ (V3(cx, y, cz) - P[0]) < 0: F = F[:, ::-1]
    p.add('black', V, F, [(0, 0)] * len(V), smooth=True)
    p.add('deep', [(cx, y + deep, cz)] + [(cx + R * math.cos(a), y + deep, cz + R * math.sin(a)) for a in A], sum(([0, i + 1, i + 2] for i in range(n)), []), [(.5, .5)] + [(.5 + math.cos(a), .5 + math.sin(a)) for a in A])
    nr, na = (3, 4) if far else (7, 12)
    for k in range(3):
        V = []; F = []
        for i in range(nr + 1):
            r = R * (.20 + .74 * i / nr); span = 1.05 + .55 * i / nr; a0 = k * 2 * math.pi / 3 + .4 + .50 * (i / nr) ** 1.4
            for j in range(na + 1): t = j / na; a = a0 + span * t; V.append((cx + r * math.cos(a), y + .018 + .046 * t + .006 * math.sin(t * math.pi), cz + r * math.sin(a)))
        m = na + 1
        for i in range(nr):
            for j in range(na): q = [i * m + j, i * m + j + 1, (i + 1) * m + j + 1, (i + 1) * m + j]; F += [q[0], q[1], q[2], q[0], q[2], q[3]]
        p.add('blade', V, F, [(0, 0)] * len(V), smooth=True)
    with p.at(cx, y + .060, cz, pitch=90): p.lathe('blade', [(R * .22, 0), (R * .22, .034), (R * .19, .042), (.012, .045), (.010, .052), (.001, .053)], n=14 if far else 28, cap0=False)


def bent(p, mat, line, w, t):
    """살 한 줄. 앞뒤로 깊이 t 인 얇은 띠를 앞에서 보이는 세 면만 만든다."""
    L = np.array(line, float); T = np.gradient(L, axis=0); S = np.stack([-T[:, 2], 0 * T[:, 0], T[:, 0]], 1); S /= np.linalg.norm(S, axis=1, keepdims=True); m = len(L); B = V3(0, t, 0)
    V = np.concatenate([L - S * w + B, L - S * w * .7, L + S * w * .7, L + S * w + B]); F = []
    for k in range(3):
        for i in range(m - 1): q = [k * m + i, k * m + i + 1, (k + 1) * m + i + 1, (k + 1) * m + i]; F += [q[0], q[1], q[2], q[0], q[2], q[3]]
    F = np.array(F).reshape(-1, 3); P = V[F[2 * (m - 1)]]
    if np.cross(P[1] - P[0], P[2] - P[0])[1] > 0: F = F[:, ::-1]
    p.add(mat, V, F, [(.5, .6)] * len(V))


def mouth(p, w, d, h, b, far, cx, cz, R, hole, corners):
    """앞판에 hole(각) 모양으로 뚫은 바람구멍과 그 안의 날개."""
    x0, x1, z0, z1 = -w / 2 + .001, w / 2 - .001, b + .002, b + h - .020
    out = lambda a: min(((x1 - cx) if math.cos(a) > 0 else (x0 - cx)) / (math.cos(a) or -1e-9), ((z1 - cz) if math.sin(a) > 0 else (z0 - cz)) / (math.sin(a) or -1e-9))
    marks = corners + [math.atan2(z - cz, x - cx) for x in (x0, x1) for z in (z0, z1)]
    A = sorted({round(a % (2 * math.pi), 6) for a in list(np.linspace(0, 2 * math.pi, 24 if far else 56, endpoint=False)) + marks}); A.append(A[0] + 2 * math.pi)
    at = lambda a, r, y: (cx + r * math.cos(a), y, cz + r * math.sin(a)); uv = lambda v: ((v[0] - x0) / (x1 - x0), 1 - (v[2] - z0) / (z1 - z0))
    # 앞판에서 바람구멍 테까지 도톰하게 올라왔다가 안으로 꺾여 들어간다.
    rows = [(out, -d)] + [((lambda a, g=g: hole(a) + g), -d + y) for g, y in (((.012, 0), (0, -.010), (-.004, .012)) if far else ((.018, 0), (.014, -.006), (.008, -.0105), (.002, -.011), (-.002, -.008), (-.004, .014)))]
    V = [at(a, f(a), y) for f, y in rows for a in A]; m = len(A); F = []
    for i in range(len(rows) - 1):
        for j in range(m - 1): q = [i * m + j, i * m + j + 1, (i + 1) * m + j + 1, (i + 1) * m + j]; F += [q[0], q[1], q[2], q[0], q[2], q[3]]
    F = np.array(F).reshape(-1, 3); P = np.array(V)[F[0]]
    if np.cross(P[1] - P[0], P[2] - P[0])[1] > 0: F = F[:, ::-1]
    p.add('body_paint', V, F, [uv(v) for v in V], smooth=True)
    # 구멍 속: 둥근 통 바깥을 막는 검은 판, 날개
    k = -d + .013; V = [at(a, r, k) for a in A for r in (min(R * .97, hole(a)), hole(a))]; F = []
    for j in range(m - 1): F += [2 * j, 2 * j + 1, 2 * j + 3, 2 * j, 2 * j + 3, 2 * j + 2]
    p.add('black', V, F, [(0, 0)] * len(V)); fan(p, cx, cz, R * .97, k, far)


@prop('ac_round', '실외기. 왼쪽이 둥근 바람구멍에 플라스틱 살, 옆은 냉각핀 칸. 폭 0.80 m. 바닥에 놓을 때는 ac_blocks 위에 7.5 cm 올린다')
def _(p, far):
    w, d, h = .80, .29, .56; mats(p, '#bdbab0', 3, .14); b = feet(p, w, d, far); shell(p, w, d, h, b, far); pipes(p, w, d, h, b, far)
    cx, cz, R, X = -w / 2 + .285, b + .262, .232, .215
    hole = lambda a: R if math.cos(a) <= 1e-9 else min(R / max(abs(math.sin(a)), 1e-9), X / math.cos(a))
    c = math.atan2(R, X); mouth(p, w, d, h, b, far, cx, cz, R, hole, [c, -c, math.pi / 2, -math.pi / 2]); at = lambda a, r, y: (cx + r * math.cos(a), y, cz + r * math.sin(a))
    # 겹겹의 둥근 살과 소용돌이처럼 휜 살
    grid = lambda r: -d - .004 - .006 * (1 - min(1, r / R) ** 2); rings = 11 if far else 24
    for i in range(rings):
        r = .040 + (math.hypot(R, X) - .055) * i / (rings - 1); run = []; last = 28 if far else 60
        for a in np.linspace(0, 2 * math.pi, last + 1):
            if r < hole(a) + .002: run.append(at(a, r, grid(r)))
            else:
                if len(run) > 1: bent(p, 'lid_paint', run, .0016 if far else .00125, .007)
                run = []
        if len(run) > 1: bent(p, 'lid_paint', run, .0016 if far else .00125, .007)
    spokes = 13 if far else 26
    for i in range(spokes):
        a = 2 * math.pi * i / spokes; run = []
        for r in np.linspace(.036, math.hypot(R, X), 4 if far else 12):
            t = a + 1.1 * (r / R - .15)
            if r > hole(t): run.append(at(t, hole(t), grid(r))); break
            run.append(at(t, r, grid(r) + .0015))
        if len(run) > 1: bent(p, 'lid_paint', run, .0013, .006)
    with p.at(cx, -d - .006, cz, pitch=90): p.lathe('lid_paint', [(.042, -.006), (.042, .002), (.038, .005), (.001, .007)], n=14 if far else 32, cap0=False)
    front(p, w, d, h, b, far, w / 2 - .118, 5, '#5b6a6c')


def front(p, w, d, h, b, far, x, seed, head):
    """앞 오른쪽 덮개: 이음선, 나사, 사양표, 아래 바람 틈."""
    p.box('black', x - .0012, x + .0012, -d - .0010, -d + .001, b + .008, b + h - .032)
    if far: return
    p.mat('label', '#ffffff', .5, tex=sticker(96, 128, seed, head)); p.plate('label', (x + w / 2) / 2, -d - .0012, b + .20, .062, .083)
    for px, z in ((-w / 2 + .020, b + .020), (w / 2 - .020, b + .020), (-w / 2 + .020, b + h - .045), (w / 2 - .020, b + h - .045), (x + .016, b + .11)):
        with p.at(px, -d, z, pitch=90): p.lathe('dark', [(.0065, 0), (.0060, .003), (.0030, .0044), (.0005, .0032)], n=10, cap0=False)
    p.rbox('body_paint', x + .022, w / 2 - .024, -d - .004, -d + .002, b + .060, b + .088, r=.003, seg=1)
    for i in range(4): p.box('black', x + .028 + i * .017, x + .039 + i * .017, -d - .0046, -d - .0038, b + .066, b + .082)


def window(p, w, d, h, b, x0, x1, z0, z1, far):
    """앞판에 네모 창을 뚫고 그 안에 둥근 구멍과 날개를 둔다."""
    m = (x0 + x1) / 2; s = z1 - z0; u = lambda x, z: ((x + w / 2) / w, 1 - (z - b) / h)
    for a0, a1, c0, c1 in ((-w / 2 + .001, x0, b + .002, b + h - .02), (x1, w / 2 - .001, b + .002, b + h - .02), (x0, x1, b + .002, z0), (x0, x1, z1, b + h - .02)):
        p.face('body_paint', (a0, -d, c0), (1, 0, 0), (0, 0, 1), a1 - a0, c1 - c0, uv=[u(a0, c0), u(a1, c0), u(a1, c1), u(a0, c1)])
    # 창 안: 검은 판에 뚫린 둥근 구멍과 날개
    R = s * .485; cz = (z0 + z1) / 2; n = 24 if far else 48; k = -d + .026; V = []; F = []
    A = sorted(list(np.linspace(0, 2 * math.pi, n, endpoint=False)) + [math.atan2(z - cz, x - m) % (2 * math.pi) for x in (x0, x1) for z in (z0, z1)]); A.append(A[0] + 2 * math.pi)
    for a in A:
        c, q = math.cos(a), math.sin(a); r = min((x1 - m) / max(abs(c), 1e-9), (z1 - cz) / max(abs(q), 1e-9)); V += [(m + R * c, k, cz + R * q), (m + r * c, k, cz + r * q)]
    for j in range(len(A) - 1): F += [2 * j, 2 * j + 1, 2 * j + 3, 2 * j, 2 * j + 3, 2 * j + 2]
    p.add('black', V, F, [(0, 0)] * len(V)); fan(p, m, cz, R, k, far)
    for a, c in (((x0, z0), (x0, z1)), ((x1, z1), (x1, z0)), ((x0, z1), (x1, z1)), ((x1, z0), (x0, z0))):
        P = [V3(a[0], -d, a[1]), V3(c[0], -d, c[1]), V3(c[0], k, c[1]), V3(a[0], k, a[1])]; f = [0, 1, 2, 0, 2, 3]
        if np.cross(P[1] - P[0], P[2] - P[0]) @ (V3(m, -d, cz) - P[0]) < 0: f = [0, 2, 1, 0, 3, 2]
        p.add('body_paint', P, f, [(.02, .4), (.02, .6), (.05, .6), (.05, .4)])
    return m, cz


@prop('ac_slat', '가로살 실외기. 누렇게 바랜 옛것. 폭 0.78 m')
def _(p, far):
    w, d, h = .78, .28, .54; mats(p, '#b5ab8b', 21, .55); b = feet(p, w, d, far); shell(p, w, d, h, b, far); pipes(p, w, d, h, b, far)
    p.mat('slat_paint', '#ffffff', .6, tex=paint('#b5ab8b', 23, streak=.25, dirt=.3, edge=.05).crop((40, 0, 216, 256)))
    x0, x1, z0, z1 = -w / 2 + .035, w / 2 - .215, b + .045, b + h - .055
    m, _ = window(p, w, d, h, b, x0, x1, z0, z1, far)
    n = 13 if far else 19
    for i in range(n):   # 앞 끝을 접은 살
        z = z0 + (i + .5) * (z1 - z0) / n; t = (z1 - z0) / n
        with p.at(0, -d + .006, z, pitch=28):
            p.box('slat_paint', x0, x1, -.011, .011, -t * .10, t * .10, skip=('-x', '+x'))
            if not far: p.seg('slat_paint', (x0, -.011, -t * .06), (x1, -.011, -t * .06), t * .19, n=6, caps=False)
    for x in (x0 + .002, m, x1 - .002): p.box('slat_paint', x - .004, x + .004, -d - .004, -d + .020, z0, z1)
    front(p, w, d, h, b, far, x1 + .070, 8, '#7a4038')


@prop('ac_ring', '깨끗한 흰 실외기. 네 귀를 누른 둥근 구멍에 가는 세로 철망. 폭 0.78 m. 큰길 서쪽 끝 이층(N366)')
def _(p, far):
    w, d, h = .78, .28, .54; mats(p, '#d3d2cb', 41, .0); b = feet(p, w, d, far); shell(p, w, d, h, b, far); pipes(p, w, d, h, b, far); p.mat('wire', '#8b8986', .5, .3)
    cx, cz, R = -w / 2 + .275, b + .256, .236; flat = R * .915; hole = lambda a: min(R, flat / max(abs(math.cos(a)), abs(math.sin(a)), 1e-9))
    c = math.acos(flat / R); mouth(p, w, d, h, b, far, cx, cz, R, hole, [q * math.pi / 2 + s * c for q in range(4) for s in (-1, 1)])
    at = lambda a, r, y: (cx + r * math.cos(a), y, cz + r * math.sin(a)); y = -d - .006; T = np.linspace(0, 2 * math.pi, 33 if far else 73)
    # 테 안쪽에 한 겹 더 도는 눌림과 가는 고리, 촘촘한 세로 철사
    bent(p, 'lid_paint', [at(a, hole(a) - .012, y + .002) for a in T], .0028, .010)
    for r in (.07, .125, .18): bent(p, 'wire', [at(a, r, y + .002) for a in T], .0013, .003)
    n = 25 if far else 41
    for i in range(n):
        x = -flat + 2 * flat * (i + .5) / n; z = min(flat, math.sqrt(R * R - x * x)) - .006
        p.box('wire', cx + x - (.0014 if far else .0010), cx + x + (.0014 if far else .0010), y, y + .003, cz - z, cz + z, skip=('+z', '-z', '+y'))
    p.rbox('lid_paint', cx - .042, cx + .042, y - .004, y + .004, cz - .015, cz + .015, r=.005, seg=1 if far else 2)
    front(p, w, d, h, b, far, w / 2 - .122, 9, '#5b6a6c')


@prop('ac_grid', '깨끗한 흰 실외기. 앞 왼쪽 거의 전체가 촘촘한 네모 격자. 폭 0.80 m. 큰길 서쪽 끝 분홍 집 앞(N370)')
def _(p, far):
    w, d, h = .80, .29, .60; mats(p, '#d3d2cb', 51, .0); b = feet(p, w, d, far); shell(p, w, d, h, b, far); pipes(p, w, d, h, b, far); p.mat('wire', '#aeaca8', .5, .1)
    x0, x1, z0, z1 = -w / 2 + .030, w / 2 - .262, b + .024, b + h - .062; m, cz = window(p, w, d, h, b, x0, x1, z0, z1, far); y = -d - .003
    # 굵은 가로살 열두 줄과 그 앞의 가는 세로살
    n = 12
    for i in range(n + 1): z = z0 + (z1 - z0) * i / n; p.box('wire', x0, x1, y, y + .008, z - .0026, z + .0026, skip=('-x', '+x', '+y'))
    n = 22 if far else 34
    for i in range(n + 1): x = x0 + (x1 - x0) * i / n; p.box('wire', x - .0011, x + .0011, y - .002, y + .002, z0, z1, skip=('-z', '+z', '+y'))
    for a0, a1, c0, c1 in ((x0 - .008, x0 + .004, z0 - .008, z1 + .008), (x1 - .004, x1 + .008, z0 - .008, z1 + .008), (x0, x1, z0 - .008, z0 + .004), (x0, x1, z1 - .004, z1 + .008)): p.box('lid_paint', a0, a1, y - .004, -d + .002, c0, c1)
    p.rbox('lid_paint', m - .028, m + .028, y - .006, y + .002, cz - .058, cz - .010, r=.004, seg=1 if far else 2)
    front(p, w, d, h, b, far, x1 + .022, 10, '#5b6a6c')


@prop('ac_stand', '지붕 위 실외기를 받치는 가는 쇠 다리. 구멍 뚫린 앵글 넷과 바닥 가로대. 윗면 높이 0.32 m. 실외기를 그 위에 놓는다')
def _(p, far):
    p.mat('galva', '#ffffff', .5, .35, tex=paint('#c6c8c6', 61, 128, rust=.0, streak=.2, dirt=.3)); H = .32
    for x in (-.265, .265):
        s = 1 if x < 0 else -1
        for y in (-.27, -.01):   # 앞면이 갈라진 두 줄로 보이는 긴 구멍
            for a in (0, .025): p.box('galva', x + s * a, x + s * (a + .011), y - .0015, y + .0015, 0, H) if s > 0 else p.box('galva', x - a - .011, x - a, y - .0015, y + .0015, 0, H)
            for z in ((0, .02), (H - .02, H)) if far else ((0, .02), (.095, .108), (.195, .208), (H - .02, H)): p.box('galva', min(x, x + s * .036), max(x, x + s * .036), y - .0015, y + .0015, *z)
            q = min(x, x + s * .002); p.box('galva', q, q + .002, y, y + .030, 0, H)
        p.box('galva', x - .018, x + .018, -.31, .03, H - .003, H); p.box('galva', min(x, x + s * .003), max(x, x + s * .003), -.31, .03, H - .032, H)
        p.box('galva', x - .018, x + .018, -.31, .03, 0, .004)
        if not far:
            for y in (-.285, .012): p.cyl('galva', x, y, H, H + .009, .007, n=6)
    for y in (-.255, -.025): p.box('galva', -.33, .33, y - .017, y + .017, -.004, 0); p.box('galva', -.33, .33, y - .017, y - .014, -.004, .024)
