"""세워 둔 자전거. 서부 큰길 자전거 두는 쪽(N350) 거리 사진에서 읽은 동네 자전거의 짜임을 따른다.

길이 방향이 로컬 x 이고 +x 가 앞, -y 가 오른쪽(체인 쪽)이다. 바닥 z=0 에 세운 모습이다.
bike_city 는 다른 파일의 여러 자전거가 몸통으로 쓴다. 바구니 자리, 안장과 손잡이와 짐받이의 높이를 바꾸면 그 자전거들도 함께 본다.
"""
import math
import numpy as np
from PIL import Image
from street_lib import PROPS, noise, oval, paint, prop

V3 = lambda *a: np.array(a, float)


def tread(seed):
    """타이어 단면을 한 바퀴 두른 그림. 위아래 끝이 땅에 닿는 면, 가운데가 바퀴 안쪽이다."""
    rng = np.random.default_rng(seed); w, h = 256, 128; y, x = np.mgrid[0:h, 0:w]; v = np.minimum(y, h - 1 - y) / h
    a = 30 + 14 * noise(w, h, 9, rng) + 8 * rng.random((h, w))
    groove = (v < .13) & ((np.abs(v - .045) < .010) | (((x + (v * 260).astype(int)) % 16) < 3))
    a = np.where(v < .13, a + 16, a); a = np.where(groove, 13, a); a = np.where(np.abs(v - .30) < .008, a + 26, a)
    dust = np.clip(1 - v / .24, 0, 1) * (.25 + .5 * noise(w, h, 30, rng)) * ~groove
    c = np.stack([a, a, a], -1); return Image.fromarray((c * (1 - dust[..., None] * .6) + np.array([112, 101, 84]) * dust[..., None] * .6).clip(0, 255).astype(np.uint8))


def turned(p, mat, x, y, z, prof, n, side=1, **k):
    """y 축으로 돌린 부품. prof 는 (반지름, 바깥으로 나온 길이), side 는 -1 이 오른쪽이다."""
    with p.at(x, y, z, pitch=90, yaw=0 if side < 0 else 180): p.lathe(mat, prof, n=n, **k)


def bike_mats(p, seed):
    # 관에 감으면 그림의 가장자리가 긴 줄로 보이니, 녹이 몰리는 테두리는 잘라 내고 쓴다.
    p.mat('frame_paint', '#ffffff', .32, .1, tex=paint('#d2d3cf', seed, 256, streak=.05, rust=.55, dirt=.2, edge=.0).crop((64, 64, 192, 192)))
    p.mat('guard', '#ffffff', .34, .45, tex=paint('#94989a', seed + 1, 256, streak=.22, rust=.12, dirt=.45, edge=.0))
    p.mat('chrome', '#a5a8a8', .30, .65); p.mat('steel', '#4b4e4f', .45, .5); p.mat('tire', '#ffffff', .92, tex=tread(seed + 2)); p.mat('rubber', '#242424', .85)
    p.mat('seat', '#2b2623', .6); p.mat('red', '#a32a20', .25); p.mat('lens', '#d9dad2', .15); p.mat('amber', '#c0701f', .25)


def wheel(p, far, cx, R, r, spokes, hub=.10, turn=0.):
    n = 20 if far else 56; z = R - r; rim = R - 2 * r + .004
    p.ring('tire', (cx, 0, z), R - r, r, n=n, m=5 if far else 12)
    if far: p.ring('chrome', (cx, 0, z), rim - .010, .011, n=n, m=4)
    else:   # 안으로 볼록한 테. 단면을 닫아 돌린다.
        a = np.linspace(0, 2 * math.pi, n + 1); prof = [(rim, .0125), (rim - .011, .0125), (rim - .017, .0075), (rim - .019, 0), (rim - .017, -.0075), (rim - .011, -.0125), (rim, -.0125)]
        m = len(prof); V = [(cx + q * math.cos(t), y, z + q * math.sin(t)) for t in a for q, y in prof]; F = []
        for i in range(n):
            for j in range(m - 1): q = [i * m + j, (i + 1) * m + j, (i + 1) * m + j + 1, i * m + j + 1]; F += [q[0], q[1], q[2], q[0], q[2], q[3]]
        F = np.array(F).reshape(-1, 3); P = np.array(V)[F[0]]
        if np.cross(P[1] - P[0], P[2] - P[0])[1] < 0: F = F[:, ::-1]
        p.add('chrome', V, F, [(i / n * 8, j / (m - 1)) for i in range(n + 1) for j in range(m)], smooth=True)
    k = 12 if far else spokes
    for i in range(k):  # 살은 허브 옆으로 비껴 걸려 서로 엇갈린다.
        a = 2 * math.pi * i / k + turn; b = a + (1.15 if i % 4 < 2 else -1.15); s = 1 if i % 2 else -1; f = .024
        h = V3(cx + f * math.cos(b), s * hub * .32, z + f * math.sin(b)); e = V3(cx + (rim - .018) * math.cos(a), s * .003, z + (rim - .018) * math.sin(a)); p.seg('chrome', h, e, .0014 if far else .0011, n=3, caps=False)
        if not far: d = (h - e) / np.linalg.norm(h - e); p.seg('chrome', e, e + d * .013, .0021, n=4, caps=False)
    p.seg('chrome', (cx, -hub * .34, z), (cx, hub * .34, z), .013, n=8 if far else 14); p.seg('steel', (cx, -hub * .80, z), (cx, hub * .80, z), .005, n=6)
    if far: return
    for s in (-1, 1):
        turned(p, 'chrome', cx, s * hub * .30, z, [(.013, -.004), (.029, -.001), (.029, .0015), (.016, .004), (.015, .013), (.008, .015)], 18, s)
        turned(p, 'chrome', cx, s * hub * .68, z, [(.0095, 0), (.0095, .008), (.006, .011)], 6, s)
    a = turn + .35 + math.pi; q = lambda t: (cx + t * math.cos(a), 0, z + t * math.sin(a)); p.seg('steel', q(rim - .016), q(rim - .046), .0026, n=6); p.seg('rubber', q(rim - .040), q(rim - .050), .0036, n=6)
    a = turn + 2 * math.pi * 6.5 / spokes; q = lambda t: V3(cx + t * math.cos(a), 0, z + t * math.sin(a)); p.bar('amber', q(rim * .62), q(rim * .76), .008, .019)   # 살 사이의 반사판


def saddle(p, far, x, z, wide, springs=False):
    n = 14 if far else 28; rings = []
    rows = ((-.128, .40, .018, .002), (-.120, .74, .030, .005), (-.100, .94, .038, .006), (-.065, 1., .041, .005), (-.030, .92, .040, .001), (.010, .66, .037, -.002), (.045, .46, .034, -.004), (.085, .33, .030, -.005), (.115, .26, .025, -.006), (.132, .17, .017, -.008), (.138, .07, .008, -.009))
    for t, w, h, dz in rows[::2] if far else rows: rings.append(oval((x + t, 0, z + dz), (0, 1, 0), (0, 0, 1), w * wide, h, n, 2.6))
    p.loft('seat', rings)
    if far: return
    for s in (-1, 1):   # 가장자리 박음질 줄, 밑살, 뒤 용수철
        p.path('rubber', [(x + t, s * w * wide * .985, z + dz - h * .42) for t, w, h, dz in rows[1:-1]], .0026, n=5, bend=.001, steps=2)
        p.path('chrome', [(x - .085, s * .055, z - .095), (x - .055, s * .040, z - .080), (x - .02, s * .024, z - .078), (x + .055, s * .018, z - .076), (x + .105, s * .012, z - .035)], .0042, n=6, bend=.02)
        if springs:
            T = np.linspace(0, 4.5 * 2 * math.pi, 37); p.path('chrome', [(x - .085 + .015 * math.cos(t), s * .055 + .015 * math.sin(t), z - .097 + .066 * i / 36) for i, t in enumerate(T)], .0030, n=5, bend=.001, steps=2)
    p.rbox('steel', x - .022, x + .022, -.032, .032, z - .090, z - .066, r=.006, seg=1); p.seg('steel', (x, -.040, z - .078), (x, .040, z - .078), .007, n=6)


def pedal(p, far, q, s):
    """축, 고무 두 줄, 앞뒤 반사판. 바닥과 나란히 놓인다."""
    y0, y1 = sorted((q[1], q[1] + s * .098)); x, z = q[0], q[2]
    if far:
        p.rbox('rubber', x - .042, x + .042, y0, y1, z - .012, z + .012, r=.006, seg=1)
        for d in (-1, 1): p.box('amber', x + d * .0425 - .0012, x + d * .0425 + .0012, y0 + .026, y1 - .018, z - .008, z + .008)
        return
    p.seg('steel', (x, y0, z), (x, y1, z), .007, n=8)
    for d in (-1, 1): p.rbox('rubber', x + d * .030 - .013, x + d * .030 + .013, y0 + .012, y1 - .004, z - .013, z + .013, r=.005, seg=1); p.box('amber', x + d * .0432 - .0012, x + d * .0432 + .0012, y0 + .030, y1 - .022, z - .007, z + .007)
    for y in (y0 + .010, y1 - .006): p.rbox('steel', x - .036, x + .036, y - .003, y + .003, z - .010, z + .010, r=.002, seg=1)


def crank(p, far, c, long, y, a=-.55):
    p.seg('steel', (c[0], -y, c[2]), (c[0], y, c[2]), .014, n=8 if far else 12)
    for s in (-1, 1):
        u = V3(s * math.cos(a), 0, s * math.sin(a)); q = V3(c[0], s * (y + .012), c[2]) + u * long; o = V3(c[0], s * (y + .006), c[2])
        if far: p.bar('chrome', o, q, .012, .022)
        else:   # 뿌리가 굵고 끝으로 가늘어지는 팔
            w = V3(-u[2], 0, u[0]); p.loft('chrome', [oval(o + (q - o) * t, w, (0, 1, 0), g, d, 12, 2.8) for t, g, d in ((-.09, .008, .006), (-.06, .015, .009), (0, .018, .010), (.10, .014, .008), (.5, .011, .007), (.92, .010, .007), (1.0, .013, .008), (1.05, .011, .007), (1.08, .004, .004))])
            turned(p, 'steel', o[0], o[1] + s * .009, o[2], [(.011, 0), (.010, .003), (.002, .004)], 12, s)
        pedal(p, far, q + (0, s * .006, 0), s)


def basket(p, far, x0, x1, z0, z1, w):
    """위가 넓은 철망 바구니."""
    at = lambda u, v, t: ((x0 + (x1 - x0) * u) + (u - .5) * .07 * t, (v - .5) * 2 * w * (.84 + .16 * t), z0 + (z1 - z0) * t)
    # 먼 모델도 철사 수는 같다. 줄 수가 다르면 13 m 에서 바뀌는 순간이 보인다.
    k = 11; r = .0020 if far else .0018; m = 3 if far else 5
    for i in range(k + 1):
        q = i / k
        for c4 in ([at(q, 0, 1), at(q, 0, 0), at(q, 1, 0), at(q, 1, 1)], [at(0, q, 1), at(0, q, 0), at(1, q, 0), at(1, q, 1)]):
            if not far: p.path('chrome', c4, r, n=m, bend=.012, caps=False, steps=4); continue
            for a, b in zip(c4, c4[1:]): p.seg('chrome', a, b, r, n=m, caps=False)
    for t in (0, .16, .33, .5, .67, .84, 1):
        c4 = [at(0, 0, t), at(1, 0, t), at(1, 1, t), at(0, 1, t)]; g = 1. if t in (0, 1) else .7
        if far or t not in (0, 1):
            for a, b in zip(c4, c4[1:] + c4[:1]): p.seg('chrome', a, b, .005 if t == 1 else .0034 if far and t == 0 else r * g, n=m + 1 if t in (0, 1) else m, caps=False)
        else:   # 테두리는 굵은 철사 한 줄로 모서리를 둥글게 돈다.
            mid = tuple((np.array(c4[0]) + np.array(c4[3])) / 2); p.path('chrome', [mid, *c4, mid], .0048 if t else .0034, n=8, bend=.022)


def chain_case(p, far, a, ra, b, rb, y0, y1):
    """크랭크와 뒷바퀴 축을 함께 덮는 체인 덮개. 가장자리를 둥글리고 바깥 면을 한 단 눌러 넣는다."""
    k = 8 if far else 20; L = math.hypot(b[0] - a[0], b[2] - a[2]); t = math.atan2(b[2] - a[2], b[0] - a[0]); d = math.acos((ra - rb) / L)
    def ring(cut, y): return np.array([(c[0] + (r - cut) * math.cos(u), y, c[2] + (r - cut) * math.sin(u)) for c, r, u0, u1 in ((a, ra, t + d, t + 2 * math.pi - d), (b, rb, t - d, t + d)) for u in np.linspace(u0, u1, k)])
    s = -1 if y1 < y0 else 1; rows = [(.008, y0), (0, y0 + s * .006), (0, y1 - s * .005), (.006, y1)] if far else [(.008, y0), (.002, y0 + s * .002), (0, y0 + s * .007), (0, y1 - s * .008), (.0025, y1 - s * .0025), (.008, y1), (.016, y1), (.019, y1 - s * .003), (.022, y1 - s * .004)]
    R = [ring(*q) for q in rows]; m = 2 * k; V = np.concatenate(R + [R[0].mean(0)[None], R[-1].mean(0)[None]]); F = []
    for i in range(len(R) - 1):
        for j in range(m): q = [i * m + j, i * m + (j + 1) % m, (i + 1) * m + (j + 1) % m, (i + 1) * m + j]; F += [q[0], q[1], q[2], q[0], q[2], q[3]]
    e = (len(R) - 1) * m; o = len(R) * m
    for j in range(m): F += [o, (j + 1) % m, j, o + 1, e + j, e + (j + 1) % m]
    F = np.array(F).reshape(-1, 3); P = V[F] - V.mean(0)
    if np.einsum('ij,ij->', P[:, 0], np.cross(P[:, 1], P[:, 2])) < 0: F = F[:, ::-1]
    lo, hi = V.min(0), V.max(0); p.add('frame_paint', V, F, [((v[0] - lo[0]) / (hi[0] - lo[0]), .15 + .7 * (hi[2] - v[2]) / (hi[2] - lo[2])) for v in V], smooth=True)


def grip(p, far, a, b, r, n):
    a, b = V3(*a), V3(*b); p.path('rubber', [a, b], r, n=n)
    if not far:
        for t in np.linspace(.12, .88, 6): c = a + (b - a) * t; d = (b - a) / np.linalg.norm(b - a) * .0022; p.seg('rubber', c - d, c + d, r + .0016, n=n)
        p.seg('rubber', b - d, b + d * 2, r + .003, n=n)


def mudguard(p, far, c, R, w, a0, a1, n):
    p.fender('guard', c, R, w, a0, a1, n=n, drop=.016)
    if not far:
        for s in (-1, 1): p.ring('guard', (c[0], s * w, c[2]), R - .0165, .0022, n=n, m=5, a0=a0, a1=a1)


@prop('bike_city', '앞바구니가 달린 동네 자전거. 길이 1.80 m. 색을 주면 차체에 곱한다')
def _(p, far):
    bike_mats(p, 91); R = .335; n = 7 if far else 14; m = 5 if far else 8; axle = .315; fx = .555
    wheel(p, far, -.55, R, .020, 32, turn=.1); wheel(p, far, fx, R, .020, 32, turn=.4)
    B = V3(-.075, 0, .285); S = V3(-.225, 0, .74); rear = V3(-.55, 0, axle); H0 = V3(.362, 0, .628); H1 = V3(.297, 0, .80)
    up = (H1 - H0) / np.linalg.norm(H1 - H0); T0, T1 = H0 + up * .035, H0 + up * .135; J = B * .62 + S * .38
    # 두 줄로 처진 몸통 대와 이음 고리
    p.path('frame_paint', [T0, (.185, 0, .345), B], .0185, n=n, bend=.14); p.path('frame_paint', [T1, (.115, 0, .435), J], .0135, n=n, bend=.14)
    p.seg('frame_paint', B, S, .0165, n=n); p.seg('frame_paint', H0, H1, .021, n=n); p.seg('frame_paint', B + (0, -.036, 0), B + (0, .036, 0), .023, n=n)
    if not far:
        for c, d, r, h in ((J, S - B, .0200, .024), (H0 + up * .006, up, .0245, .007), (H1 - up * .006, up, .0245, .007), (S - (S - B) * .03, S - B, .0200, .013)): d = d / np.linalg.norm(d); p.seg('frame_paint', c - d * h, c + d * h, r, n=18)
        p.seg('chrome', H1, H1 + up * .014, .022, n=6); p.seg('chrome', H1 + up * .014, H1 + up * .020, .018, n=14); p.seg('chrome', H0 - up * .014, H0, .020, n=16)
        p.seg('chrome', S + (-.030, -.016, -.012), S + (-.030, .016, -.012), .006, n=6); p.rbox('chrome', S[0] - .030, S[0] - .012, -.009, .009, S[2] - .020, S[2] - .004, r=.003, seg=1)
    crown = H0 - up * .016
    p.rbox('frame_paint', crown[0] - .020, crown[0] + .020, -.040, .040, crown[2] - .013, crown[2] + .011, r=.009, seg=1 if far else 3)
    for s in (-1, 1):
        o = V3(0, s, 0); p.path('frame_paint', [B + o * .025, B * .75 + rear * .25 + o * .045, rear + o * .068], .010, n=n); p.path('frame_paint', [S * .90 + B * .10 + o * .018, S * .6 + rear * .4 + o * .045, rear + o * .068], .0085, n=n)
        # 앞 포크는 앞으로 휜다.
        p.path('frame_paint', [crown + o * .034, crown - up * .10 + o * .042, (.488, s * .050, .400), (fx, s * .056, axle)], .0115, n=n, bend=.06)
        if not far: p.bar('frame_paint', rear + o * .068 + (-.014, 0, 0), rear + o * .068 + (.030, 0, .006), .006, .030); p.bar('frame_paint', (fx - .004, s * .056, axle + .024), (fx, s * .056, axle - .012), .024, .006)
        # 바구니 받침대, 짐받이 다리, 흙받이 살
        p.path('chrome', [(fx, s * .066, axle), (.572, s * .080, .45), (.600, s * .112, .700)], .0048, n=m, bend=.05)
        p.path('chrome', [(-.55, s * .076, axle), (-.655, s * .076, .690), (-.690, s * .066, .742)], .0055, n=m, bend=.04)
        p.path('chrome', [(-.55, s * .072, axle), (-.75, s * .046, .462), (-.835, s * .031, .497)], .0022, n=5, bend=.03); p.path('chrome', [(fx, s * .061, axle), (.76, s * .046, .457), (.836, s * .031, .497)], .0022, n=5, bend=.03)
        # 두 다리 받침대
        p.path('steel', [rear + (0, s * .062, -.01), (-.60, s * .085, .14), (-.625, s * .125, .008)], .0075, n=6 if far else 10, bend=.05)
    p.seg('steel', (-.625, -.125, .010), (-.625, .125, .010), .0075, n=6 if far else 10)
    c = 10 if far else 26; mudguard(p, far, (-.55, 0, axle), .362, .030, 14, 176, c); mudguard(p, far, (fx, 0, axle), .362, .030, 24, 116, c); 
    p.seg('chrome', (fx + .362 * math.cos(2.02), 0, axle + .362 * math.sin(2.02) - .004), crown + (.012, 0, 0), .006, n=m)
    chain_case(p, far, (-.075, 0, .285), .096, (-.552, 0, axle), .052, -.036, -.066); crank(p, far, B, .165, .075)
    if not far: turned(p, 'chrome', B[0], -.0625, B[2], [(.052, 0), (.050, .003), (.030, .005), (.028, .003), (.016, .003)], 30, -1)
    # 뒷바퀴 왼쪽의 북 브레이크
    turned(p, 'steel', -.55, .036, axle, [(.030, 0), (.047, .002), (.048, .018), (.043, .022), (.020, .024)], 12 if far else 28, 1)
    p.seg('chrome', S, (-.262, 0, .855), .0125, n=n); saddle(p, far, -.262, .915, .118, True)
    # 짐받이: 뒤로 돌아가는 바깥 테와 안쪽 살 둘, 용수철 집게
    t = -.795; p.path('chrome', [(-.262, -.016, .700), (-.335, -.050, .735), (-.375, -.066, .745), (t, -.066, .745), (t, .066, .745), (-.375, .066, .745), (-.335, .050, .735), (-.262, .016, .700)], .0058, n=m, bend=.025)
    for y in (-.022, .022): p.seg('chrome', (-.40, y, .745), (t, y, .745), .0045, n=m)
    for x in (-.40, -.53, -.66): p.seg('chrome', (x, -.066, .745), (x, .066, .745), .0050, n=m)
    # 흙받이 끝의 둥근 반사판과 등록 딱지. 글자는 없다.
    def on(a, up=0.): a = math.radians(a); return V3(-.55 + (.362 + up) * math.cos(a), 0, axle + (.362 + up) * math.sin(a))
    d = on(151, .012) - on(151); d /= np.linalg.norm(d); c = on(151)
    p.seg('steel', c, c + d * .010, .024, n=10 if far else 24); p.seg('red', c + d * .010, c + d * .014, .021, n=10 if far else 24)
    if p.name in ('bike_city_turn', 'mouth_bike_dark', 'school_bike_child'):       # 딱지는 몇 대에만 붙인다
        p.mat('decal', '#2f62a4', .4); p.mat('decal_low', '#3d8a5c', .4)
        for mat, a0, a1, w in (('decal', 133, 141, .011), ('decal_low', 124, 129.5, .009)):
            P = [on(a, .0012) + (0, y, 0) for a in np.linspace(a0, a1, 4) for y in (-w, w)]; F = []
            for i in range(3): F += [2 * i, 2 * i + 1, 2 * i + 3, 2 * i, 2 * i + 3, 2 * i + 2]
            F = np.array(F).reshape(-1, 3); e = np.cross(P[1] - P[0], P[3] - P[0]); F = F if e @ d > 0 else F[:, ::-1]; p.add(mat, P, F, [(0, 0)] * 8)
        T = np.linspace(0, 7 * 2 * math.pi, 57); p.path('chrome', [(-.425 - .055 * i / 56, .0075 * math.cos(q), .757 + .0075 * math.sin(q)) for i, q in enumerate(T)], .0018, n=4, bend=.001, steps=2); p.path('chrome', [(-.48, -.030, .753), (-.72, -.030, .756), (-.72, .030, .756), (-.48, .030, .753), (-.48, -.030, .753)], .0035, n=6, bend=.015)
    # 손잡이는 뒤로 길게 굽는다.
    neck = H1 + up * .115; p.seg('chrome', H1, neck, .0125, n=n); p.path('chrome', [neck - up * .02, neck + up * .012, (.345, 0, .915)], .0145, n=n, bend=.02)
    for s in (-1, 1):
        p.path('chrome', [(.345, 0, .915), (.345, s * .07, .925), (.30, s * .22, .985), (.12, s * .275, .985)], .011, n=n, bend=.08); grip(p, far, (.195, s * .254, .985), (.085, s * .285, .985), .0165, n)
        if not far:   # 납작한 브레이크 손잡이와 물림쇠
            p.seg('chrome', (.262, s * .2325, .985), (.240, s * .239, .985), .0155, n=14); p.path('chrome', [(.254, s * .236, .975), (.268, s * .232, .950), (.245, s * .240, .938)], .0065, n=8, bend=.012)
            A = [V3(.250, s * .238, .940), V3(.20, s * .253, .936), V3(.15, s * .268, .938), V3(.105, s * .281, .944)]; p.loft('chrome', [oval(q, (.29, s * .957, 0), (0, 0, 1), g, .0032, 10, 2.4) for q, g in zip(A, (.006, .0075, .0075, .006))])
    if not far:
        turned(p, 'chrome', .345, 0, .915, [(.021, -.018), (.021, .018)], 18, 1)
        p.path('rubber', [(.268, -.232, .952), (.36, -.17, .925), (.415, -.06, .84), (.402, -.022, .70), (.402, -.010, .630)], .0026, n=6, bend=.07)
        p.path('rubber', [(.268, .232, .952), (.36, .17, .925), (.410, .06, .82), (.330, .026, .640), (.185, .022, .372), (.02, .024, .285), (-.10, .032, .270), (-.40, .060, .290), (-.505, .066, .280)], .0026, n=6, bend=.06); p.bar('steel', (-.55, .062, axle), (-.500, .066, .275), .005, .012)
        # 앞바퀴 집게 브레이크
        w = V3(fx, 0, axle) - crown; w /= np.linalg.norm(w)
        for s in (-1, 1): p.path('chrome', [crown + (.026, 0, .014), crown + (.034, s * .040, .008), crown + w * .045 + (.026, s * .046, 0), crown + w * .083 + (.004, s * .030, 0)], .0052, n=7, bend=.022); q = crown + w * .083 + (0, s * .021, 0); p.bar('rubber', q - (.020, 0, .013), q + (.020, 0, .013), .013, .010)
        p.seg('chrome', crown + (.018, 0, .014), crown + (.040, 0, .014), .006, n=8)
        with p.at(.318, .12, .965):   # 종
            p.lathe('steel', [(.008, -.012), (.008, .002), (.022, .004)], n=14); p.lathe('chrome', [(.027, .003), (.028, .006), (.026, .014), (.019, .022), (.008, .026), (.001, .027)], n=26); p.lathe('chrome', [(.005, .026), (.004, .030), (.001, .031)], n=10)
        p.path('steel', [(.318, .12, .967), (.300, .145, .966), (.290, .156, .972)], .004, n=6, bend=.01)
    basket(p, far, .435, .725, .705, .945, .165)
    p.path('steel', [H1 - up * .03, H1 - up * .03 + (.055, 0, 0), (.425, 0, .790), (.428, 0, .705), (.50, 0, .700)], .0075, n=m, bend=.02); p.seg('chrome', (.600, -.112, .700), (.600, .112, .700), .0048, n=m)
    # 왼쪽 포크에 단 등과 발전기. 작은 굴림이 타이어 옆면에 닿는다.
    q = V3(.452, .092, .520); p.bar('steel', (.440, .046, .500), q - (0, .02, 0), .006, .024)
    with p.at(*q, pitch=90, yaw=90): p.lathe('steel', [(.010, -.060), (.022, -.052), (.026, -.030), (.030, -.010), (.036, .010), (.037, .022)], n=12 if far else 24); p.lathe('lens', [(.035, .021), (.030, .028), (.016, .033), (.001, .034)], n=12 if far else 24, cap0=False); p.lathe('chrome', [(.0375, .016), (.0385, .021), (.036, .0235)], n=12 if far else 24, cap0=False, cap1=False)
    if not far: turned(p, 'chrome', .405, .044, .520, [(.017, -.016), (.017, .010), (.010, .014), (.010, .040)], 18, 1)
    # 뒷바퀴 고리 자물쇠: 살 사이로 바퀴를 감싸는 말굽
    a = math.radians(62); u = V3(math.cos(a), 0, math.sin(a)); c = rear + u * .305
    p.path('steel', [c + u * (.062 * math.cos(q)) + V3(0, .050 * math.sin(q), 0) for q in np.linspace(math.radians(-140), math.radians(140), 7 if far else 17)], .0085, n=m, bend=.004, steps=2); q = c + V3(0, .052, 0) - u * .020; p.bar('steel', q - u * .034, q + u * .030, .018, .026)
    if not far: p.seg('chrome', c - u * .047 + (0, -.040, 0), c - u * .047 + (0, .050, 0), .0042, n=8)


@prop('bike_sport', '일자 손잡이 자전거. 바구니 없음. 외다리 받침으로 선 모습')
def _(p, far):
    bike_mats(p, 95); R = .340; n = 7 if far else 14; m = 5 if far else 8; fx = .53
    wheel(p, far, -.51, R, .017, 28, turn=.2); wheel(p, far, fx, R, .017, 28, turn=.5)
    B = V3(-.085, 0, .280); S = V3(-.235, 0, .735); rear = V3(-.51, 0, .323); H0 = V3(.378, 0, .650); H1 = V3(.340, 0, .775); up = (H1 - H0) / np.linalg.norm(H1 - H0)
    p.seg('frame_paint', H0 + up * .025, B, .021, n=n); p.seg('frame_paint', H1 - up * .022, S * .93 + B * .07, .0165, n=n); p.seg('frame_paint', B, S, .0165, n=n); p.seg('frame_paint', H0, H1, .022, n=n); p.seg('frame_paint', B + (0, -.036, 0), B + (0, .036, 0), .023, n=n)
    crown = H0 - up * .016; p.rbox('steel', crown[0] - .021, crown[0] + .021, -.044, .044, crown[2] - .014, crown[2] + .012, r=.009, seg=1 if far else 3)
    for s in (-1, 1):
        o = V3(0, s, 0); p.path('frame_paint', [B + o * .026, B * .7 + rear * .3 + o * .046, rear + o * .066], .0095, n=n); p.path('frame_paint', [S * .9 + B * .1 + o * .016, S * .65 + rear * .35 + o * .040, rear + o * .066], .0080, n=n)
        p.path('steel', [crown + o * .036, crown - up * .06 + o * .046, (fx, s * .052, .323)], .013, n=n, bend=.04); grip(p, far, (.300, s * .185, .955), (.300, s * .295, .955), .0155, n)
        if not far:
            p.bar('frame_paint', rear + o * .066 + (-.014, 0, 0), rear + o * .066 + (.030, 0, .004), .006, .028); p.seg('steel', (.303, s * .150, .953), (.302, s * .172, .954), .016, n=14)
            A = [V3(.335, s * .160, .938), V3(.346, s * .200, .926), V3(.344, s * .240, .922), V3(.340, s * .272, .924)]; p.loft('steel', [oval(q, (1, 0, 0), (0, 0, 1), g, .0034, 10, 2.4) for q, g in zip(A, (.006, .008, .008, .006))]); p.path('steel', [(.305, s * .160, .950), (.335, s * .160, .938)], .006, n=6)
            # 앞뒤 브레이크 팔과 고무
            for c, f, hub in ((crown, .02, V3(fx, 0, .323)), (S * .62 + rear * .38, -.02, rear)):
                w = hub - c; w /= np.linalg.norm(w); q = hub - w * .286; p.path('steel', [q + (f * .5, s * .058, 0) + w * .04, q + (f, s * .046, 0) - w * .02, c + (f, s * .034, .045)], .0055, n=7, bend=.03); t = V3(-w[2], 0, w[0]); p.bar('rubber', q + (0, s * .021, 0) - t * .030, q + (0, s * .021, 0) + t * .030, .010, .012)
    if not far:
        for c, d, r, h in ((H0 + up * .006, up, .0255, .007), (H1 - up * .006, up, .0255, .007), (S - (S - B) * .03, S - B, .0200, .013)): d = d / np.linalg.norm(d); p.seg('frame_paint' if r > .021 else 'steel', c - d * h, c + d * h, r, n=18)
        p.path('rubber', [(.33, -.162, .945), (.43, -.10, .90), (.44, -.02, .78), (.405, 0, .69)], .0026, n=6, bend=.07); p.path('rubber', [(.33, .162, .945), (.42, .08, .90), (.36, .026, .765), (.10, .020, .757), (-.19, .020, .738), (-.31, .030, .665), (-.36, .034, .623)], .0026, n=6, bend=.05)
        p.path('rubber', [(.335, -.150, .945), (.43, -.06, .86), (.355, -.026, .635), (.10, -.024, .43), (-.08, -.030, .262), (-.42, -.070, .312), (-.56, -.085, .290), (-.535, -.080, .250)], .0024, n=5, bend=.05)
    p.path('steel', [(.300, -.29, .955), (.325, 0, .945), (.300, .29, .955)], .0125, n=n, bend=.08); p.path('steel', [H1, H1 + up * .068, (.327, 0, .942)], .0155, n=n, bend=.02)
    p.seg('steel', S, (-.268, 0, .860), .0135, n=n); saddle(p, far, -.262, .905, .078); crank(p, far, B, .170, .072)
    # 앞뒤 톱니와 체인. 뒤는 여러 장을 포개고 늘어진 체인을 변속기가 당긴다.
    y = -.052; Q = V3(-.500, -.052, .205)
    if far:
        for r, x, z in ((.090, B[0], B[2]), (.040, rear[0], rear[2])): p.ring('steel', (x, y, z), r - .006, .006, n=14, m=4)
    else:
        a = np.linspace(0, 2 * math.pi, 45); c = B + (0, y, 0)
        for s in (-1, 1): V = [c + V3(r * math.cos(t), s * .0014, r * math.sin(t)) for i, t in enumerate(np.linspace(0, 2 * math.pi, 89)) for r in (.074, .092 if i % 2 else .086)]; F = [v for i in range(88) for v in (2 * i, 2 * i + 1, 2 * i + 3, 2 * i, 2 * i + 3, 2 * i + 2)]; F = np.array(F).reshape(-1, 3); p.add('steel', V, F if s > 0 else F[:, ::-1], [(0, 0)] * len(V)) if np.cross(V[1] - V[0], V[3] - V[0])[1] > 0 else p.add('steel', V, F[:, ::-1] if s > 0 else F, [(0, 0)] * len(V))
        for i in range(5): t = i * 1.2566; p.bar('steel', c, c + V3(.078 * math.cos(t), 0, .078 * math.sin(t)), .004, .014)
        for i, r in enumerate((.052, .045, .038, .032, .026)): turned(p, 'chrome', rear[0], -.034 - .005 * i, rear[2], [(r, 0), (r, .002)], 26, -1)
        for x, z in ((Q[0], Q[2] + .052), (Q[0] - .012, Q[2])): turned(p, 'rubber', x, y + .003, z, [(.017, 0), (.017, .006)], 11, -1)
        p.path('steel', [rear + (-.008, -.074, -.010), (-.545, -.082, .285), (-.505, -.068, .257), (-.512, -.064, .205)], .008, n=8, bend=.02)
    c = 'steel' if far else 'chain'
    if not far:
        g = np.zeros((16, 64, 3)) + 46; g[:, 4:26] = 104; g[:, 36:58] = 78; g[6:10] += 14; p.mat('chain', '#ffffff', .5, .4, tex=Image.fromarray(g.clip(0, 255).astype(np.uint8)))
    def run(q0, q1):
        q0, q1 = V3(*q0), V3(*q1); L = np.linalg.norm(q1 - q0); d = (q1 - q0) / L; w = V3(-d[2], 0, d[0]) * .0042; P = []
        for k in (-.0035, .0035): P += [q0 + w + (0, k, 0), q1 + w + (0, k, 0), q1 - w + (0, k, 0), q0 - w + (0, k, 0)]
        u = L / .0254 / 1.; U = [(0, 0), (u, 0), (u, 1), (0, 1)]; F = []
        for q in ((0, 1, 2, 3), (7, 6, 5, 4), (4, 5, 1, 0), (3, 2, 6, 7)): F += [q[0], q[1], q[2], q[0], q[2], q[3]]
        F = np.array(F).reshape(-1, 3); V = np.array(P); A = V[F] - V.mean(0); F = F[:, ::-1] if np.einsum('ij,ij->', A[:, 0], np.cross(A[:, 1], A[:, 2])) < 0 else F; p.add(c, P, F, U + U)
    run((B[0], y, B[2] + .090), (rear[0], y, rear[2] + .036))
    if far: run((B[0], y, B[2] - .090), (rear[0], y, rear[2] - .036))
    else: run((B[0], y, B[2] - .090), (Q[0] - .012, y, Q[2] - .017)); run((Q[0] - .026, y, Q[2] + .008), (Q[0] + .014, y, Q[2] + .044)); run((Q[0] - .016, y, Q[2] + .058), (rear[0] - .034, y, rear[2] - .010))
    p.path('steel', [rear + (.06, .060, -.01), (-.43, .20, .010)], .008, n=6 if far else 10); p.box('red', -.275, -.262, -.022, .022, .775, .815)
    if not far: p.rbox('steel', -.264, -.250, -.015, .015, .780, .810, r=.004, seg=1)


def steer(p, deg):
    """다 만든 자전거의 앞바퀴, 포크, 손잡이, 바구니를 조향축 둘레로 돌린다. 세워 둔 자전거는 앞바퀴가 저마다 다른 쪽을 본다."""
    a, b = V3(.362, 0, .628), V3(.297, 0, .80); u = (b - a) / np.linalg.norm(b - a); t = math.radians(deg); K = np.array([[0, -u[2], u[1]], [u[2], 0, -u[0]], [-u[1], u[0], 0]]); R = np.eye(3) + math.sin(t) * K + (1 - math.cos(t)) * K @ K
    for part in p.parts.values():
        for i, q in enumerate(part[0]):
            m = q.mean(0)
            if q[:, 0].min() > .19 or (m[2] > .90 and m[0] > .05): go = np.ones(len(q), bool)          # 통째로 앞쪽에 있는 부품
            elif q[:, 2].max() > .93 and q[:, 0].max() > .30: go = q[:, 0] > .26                       # 손잡이에서 뒤로 가는 줄은 앞부분만
            else: continue
            part[0][i] = np.where(go[:, None], (q - a) @ R.T + a, q)


@prop('bike_city_turn', '앞바퀴를 왼쪽으로 꺾어 세운 동네 자전거. 몸통은 bike_city 와 같고 흙받이에 딱지가 붙었다. 색을 주면 차체에 곱한다')
def _(p, far): PROPS['bike_city'][0](p, far); steer(p, 27)


@prop('mouth_bike_dark_turn', '앞바퀴를 오른쪽으로 꺾어 세운 자전거. 몸통은 mouth_bike_dark 와 같다. 색을 주면 차체에 곱한다')
def _(p, far): PROPS['mouth_bike_dark'][0](p, far); steer(p, -21)
