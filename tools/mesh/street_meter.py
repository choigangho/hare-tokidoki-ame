"""계량기와 환기구. 가스 계량기는 상점가 골목(N235·N221), 둥근 환기구는 N235 거리 사진에서 읽은 짜임을 따른다.

바깥 치수와 관이 나가는 자리는 놓는 쪽에서 쓰니 바꾸지 않는다. 회사 이름은 넣지 않는다.
"""
import math
import numpy as np
from PIL import Image
from props_lib import font
from street_lib import noise, paint, prop, sticker, supersample

V3 = lambda *a: np.array(a, float)


def outline(x0, x1, z0, z1, low, high, k):
    """아래 모서리와 위 모서리의 둥글기가 다른 윤곽."""
    P = []
    for cx, cz, r, a in ((x1 - low, z0 + low, low, -90), (x1 - high, z1 - high, high, 0), (x0 + high, z1 - high, high, 90), (x0 + low, z0 + low, low, 180)):
        for t in np.radians(np.linspace(a, a + 90, k + 1)): P.append((cx + r * math.cos(t), cz + r * math.sin(t)))
    return np.array(P)


def slab(p, mat, P, rows):
    """윤곽 P(x, z)를 벽에서 앞으로 (안쪽으로 줄인 폭, y) 차례로 쌓고 앞면을 막는다."""
    c = P.mean(0); T = np.roll(P, -1, 0) - np.roll(P, 1, 0); N = np.stack([T[:, 1], -T[:, 0]], 1); N /= np.linalg.norm(N, axis=1, keepdims=True)
    lo, hi = P.min(0), P.max(0); m = len(P); V = []; F = []
    for g, y in rows:
        Q = P - N * g; V += [(q[0], y, q[1]) for q in Q]
    for i in range(len(rows) - 1):
        for j in range(m): a, b = i * m + j, i * m + (j + 1) % m; F += [a, b, b + m, a, b + m, a + m]
    V = np.array(V); uv = lambda v: np.stack([(v[:, 0] - lo[0]) / (hi[0] - lo[0]), 1 - (v[:, 2] - lo[1]) / (hi[1] - lo[1])], 1)
    F = np.array(F).reshape(-1, 3); q = V[F[0]]
    if np.cross(q[1] - q[0], q[2] - q[0]) @ (q[0] - V3(c[0], q[0][1], c[1])) < 0: F = F[:, ::-1]
    p.add(mat, V, F, uv(V), smooth=True)
    E = np.vstack([[c[0], rows[-1][1], c[1]], V[-m:]]); f = np.array([(0, 1 + j, 1 + (j + 1) % m) for j in range(m)]); q = E[f[0]]
    if np.cross(q[1] - q[0], q[2] - q[0])[1] > 0: f = f[:, ::-1]
    p.add(mat, E, f, uv(E), smooth=True)


def screw(p, mat, x, y, z, r=.005):
    """앞을 보는 십자 나사."""
    with p.at(x, y, z, pitch=90): p.lathe(mat, [(r, 0), (r, r * .35), (r * .6, r * .7), (.0004, r * .75)], n=10, cap0=False)
    p.box('black', x - r * .55, x + r * .55, y - r * .80, y - r * .5, z - r * .10, z + r * .10); p.box('black', x - r * .10, x + r * .10, y - r * .80, y - r * .5, z - r * .55, z + r * .55)


def sleeve(p, mat, a, b, r, n):
    """관 이음쇠. 양 끝이 도톰하다."""
    a, b = V3(*a), V3(*b); d = (b - a) / np.linalg.norm(b - a); e = min(.007, np.linalg.norm(b - a) * .3)
    p.seg(mat, a, b, r, n=n); p.seg(mat, a, a + d * e, r * 1.12, n=n); p.seg(mat, b - d * e, b, r * 1.12, n=n)


def strap(p, mat, x, y, z, r):
    """벽에 관을 잡는 반달 쇠."""
    p.ring(mat, (x, y, z), r + .001, .0018, axis='z', n=16, m=4); p.box(mat, x - r - .016, x + r + .016, -.003, 0, z - .006, z + .006)
    for s in (-1, 1): p.box(mat, x + s * r - .0015, x + s * r + .0015, y, 0, z - .006, z + .006); screw(p, mat, x + s * (r + .009), -.003, z, .0035)


# ---------------------------------------------------------------- 가스 계량기

@prop('meter_gas', '가스 계량기와 이어진 관. 바닥에서 0.9 m 높이까지')
def _(p, far):
    p.mat('case_paint', '#ffffff', .5, tex=paint('#c2c1b4', 71, 256, rust=.12, streak=.34, dirt=.3)); p.mat('pipe_paint', '#ffffff', .5, .15, tex=paint('#a3a59f', 72, 128, rust=.22, streak=.4))
    p.mat('zinc', '#8b8e8c', .45, .6); p.mat('black', '#1b1d1e', .6); p.mat('tag', '#aaa38d', .8, double=True)
    def face(d, k):
        d.rectangle([0, 0, 192 * k, 72 * k], fill='#d9d8cd'); d.rectangle([14 * k, 14 * k, 150 * k, 46 * k], fill='#191b1c')
        for i, t in enumerate('0263518'):
            d.text(((17 + 19 * i) * k, 17 * k), t, font=font(25 * k), fill='#e8e6dc' if i < 5 else '#dd6b58'); d.line([((14 + 19.4 * i) * k, 14 * k), ((14 + 19.4 * i) * k, 46 * k)], fill='#3a3d3e', width=k)
        d.text((156 * k, 24 * k), 'm³', font=font(18 * k), fill='#333'); d.line([(16 * k, 58 * k), (120 * k, 58 * k)], fill='#7b7d78', width=3 * k)
    p.mat('count', '#ffffff', .3, tex=supersample((192, 72), face, 2)); p.mat('label', '#ffffff', .5, tex=sticker(96, 72, 12, '#5f6b70'))
    k = 2 if far else 7; s = 1 if far else 3; b = .46; y = -.09
    # 아래 몸통: 밑이 크게 둥근 앞뒤 두 짝이 테두리에서 맞물린다.
    P = outline(-.105, .105, b, b + .146, .062, .010, k); front = [(.010, y - .008), (.010, -.138), (.013, -.147), (.020, -.153), (.030, -.155)]; back = [(.010, y + .008), (.010, -.042), (.013, -.033), (.030, -.025)]
    if far: front, back = [front[0], front[2], front[4]], [back[0], back[3]]
    slab(p, 'case_paint', P, front)
    slab(p, 'case_paint', P, [(0, y + .009), (0, y - .009)]); slab(p, 'case_paint', P, back)
    # 위 몸통과 어깨 테
    p.rbox('case_paint', -.095, .095, -.145, -.035, b + .135, b + .225, r=.018, seg=s); p.rbox('case_paint', -.107, .107, -.156, -.024, b + .138, b + .149, r=.004, seg=1)
    # 계수기는 앞으로 나온 상자 안에 있다.
    p.rbox('case_paint', -.028, .088, -.163, -.140, b + .158, b + .206, r=.006, seg=1 if far else 2); p.plate('count', .030, -.1636, b + .164, .102, .036)
    if not far:
        for x0, x1, z0, z1 in ((-.024, .084, b + .201, b + .204), (-.024, .084, b + .160, b + .163), (-.024, -.021, b + .160, b + .204), (.081, .084, b + .160, b + .204)): p.box('case_paint', x0, x1, -.1665, -.162, z0, z1)
    with p.at(-.060, -.145, b + .188, pitch=90): p.lathe('black', [(.017, 0), (.017, .006), (.013, .008), (.013, .020), (.011, .023), (.001, .023)], n=8 if far else 20, cap0=False)
    p.plate('label', .030, -.1557, b + .054, .056, .042)
    m = 6 if far else 14
    p.path('pipe_paint', [(-.062, y, b + .21), (-.062, y, b + .33), (-.19, y, b + .33), (-.19, y, .06), (-.19, 0, .06)], .014, n=m, bend=.03)
    p.path('pipe_paint', [(.062, y, b + .21), (.062, y, b + .40), (.062, -.02, b + .44), (.062, 0, b + .44)], .014, n=m, bend=.03)
    for x in (-.062, .062): p.cyl('zinc', x, y, b + .222, b + .262, .021, n=6)
    p.rbox('zinc', -.212, -.168, y - .022, y + .022, .30, .345, r=.008, seg=1 if far else 2)
    if far: return
    for x in (-.062, .062): p.cyl('zinc', x, y, b + .218, b + .224, .026, n=20); sleeve(p, 'pipe_paint', (x, y, b + .264), (x, y, b + .292), .0175, 16)
    for a, c in (((-.062, y, b + .300), (-.062, y, b + .318)), ((-.080, y, b + .33), (-.100, y, b + .33)), ((-.150, y, b + .33), (-.170, y, b + .33)), ((-.19, y, b + .310), (-.19, y, b + .285)), ((-.19, y, .275), (-.19, y, .300)), ((-.19, y, .345), (-.19, y, .370)), ((-.19, y, .115), (-.19, y, .090))): sleeve(p, 'pipe_paint', a, c, .0172, 16)
    # 두 짝을 죄는 볼트, 잠금 손잡이, 매단 표
    for x, z in ((-.098, b + .112), (.098, b + .112), (-.098, b + .066), (.098, b + .066), (-.074, b + .013), (.074, b + .013), (-.026, b + .005), (.026, b + .005)): p.seg('zinc', (x, y - .013, z), (x, y + .013, z), .0045, n=6)
    p.seg('zinc', (-.19, y - .022, .322), (-.19, y - .036, .322), .008, n=12); p.rbox('zinc', -.196, -.184, y - .042, y - .034, .300, .375, r=.003, seg=2)
    p.path('zinc', [(-.080, y - .012, b + .245), (-.092, y - .050, b + .225), (-.100, -.150, b + .170)], .0009, n=4, bend=.01)
    with p.at(-.100, -.1625, b + .172, roll=14): p.add('tag', [(-.026, .0, 0), (.026, .0, 0), (.026, -.006, -.072), (-.026, -.010, -.072)], [0, 2, 1, 0, 3, 2], [(0, 0), (1, 0), (1, 1), (0, 1)])
    strap(p, 'zinc', -.19, y, .20, .014)


# ---------------------------------------------------------------- 전기 계량기

def wires(p, xs, z0, far):
    for i, x in enumerate(xs): p.path('wire', [(x, -.045, z0), (x, -.045, z0 - .06), (x * .4, -.012, z0 - .11), (x * .4, -.012, z0 - .18)], .008, n=6 if far else 12)


@prop('meter_dial', '둥근 유리 전기 계량기와 나무 판. 가운데 높이에 맞춰 놓는다')
def _(p, far):
    def wood():
        rng = np.random.default_rng(61); n = 256; x = np.arange(n) / n; Y = np.arange(n)[:, None] / n
        w = noise(n, n, 120, rng) * .05; g = .5 + .5 * np.sin((x[None] + w) * 120 + 3 * np.sin(x[None] * 9))
        f = np.asarray(Image.fromarray((rng.random((5, n)) * 255).astype(np.uint8)).resize((n, n), Image.BICUBIC), float) / 255; f = .5 * f + .3 * np.roll(f, 1, 1) + .2 * np.roll(f, 2, 1)
        a = np.array([112, 92, 72.]) * (.76 + .12 * g + .22 * f)[..., None]
        a = a * (1 - (.35 * noise(n, n, 60, rng) * (.4 + Y))[..., None]) + np.array([128, 124, 114]) * (.35 * noise(n, n, 60, rng) * (.4 + Y))[..., None]
        for c in (.18, .55, .83):
            L = int(rng.uniform(60, 150)); o = int(rng.uniform(0, 100)); a[o:o + L, int(c * n):int(c * n) + 1] *= .45
        return Image.fromarray(a.clip(0, 255).astype(np.uint8))
    p.mat('board', '#ffffff', .88, tex=wood()); p.mat('case_paint', '#ffffff', .5, tex=paint('#8b8f8d', 62, 128, rust=.12, streak=.3))
    def dial(d, k):
        d.rectangle([0, 0, 256 * k, 256 * k], fill='#d6d3c6'); d.rectangle([62 * k, 56 * k, 194 * k, 94 * k], fill='#1c1e1f')
        for i, t in enumerate('04718'): d.text(((68 + 25 * i) * k, 60 * k), t, font=font(29 * k), fill='#e9e6da' if i < 4 else '#d96a55')
        for i in range(1, 5): d.line([((61 + 25.6 * i) * k, 56 * k), ((61 + 25.6 * i) * k, 94 * k)], fill='#43474a', width=2 * k)
        d.text((202 * k, 66 * k), 'kWh', font=font(14 * k), fill='#4c4e4d'); d.rectangle([44 * k, 118 * k, 212 * k, 146 * k], fill='#17191a')
        d.text((86 * k, 160 * k), '単相3線式', font=font(17 * k), fill='#4c4e4d'); d.text((96 * k, 34 * k), '電力量計', font=font(14 * k), fill='#4c4e4d')
        for i in range(3): d.line([(70 * k, (190 + i * 9) * k), ((150 + 12 * i) * k, (190 + i * 9) * k)], fill='#777a78', width=2 * k)
    p.mat('dial', '#cfcfcf' if far else '#ffffff', .4, tex=supersample((256, 256), dial, 2)); p.mat('glass', '#c7d6d8', .05, alpha=.13)
    p.mat('wire', '#2a2b2b', .7); p.mat('black', '#17191a', .6); p.mat('zinc', '#9a9d9b', .4, .7); p.mat('disc', '#b9bcbb', .25, .8)
    n = 16 if far else 44
    p.rbox('board', -.13, .13, -.022, 0, -.20, .20, r=.003, seg=1 if far else 2)
    p.rbox('case_paint', -.085, .085, -.075, -.022, -.165, -.035, r=.012, seg=1 if far else 3)
    with p.at(0, -.022, .045, pitch=90):
        p.lathe('case_paint', [(.088, 0), (.088, .036), (.0915, .038), (.0915, .048), (.088, .052), (.081, .053), (.080, .050)] if not far else [(.088, 0), (.088, .045), (.082, .052), (.074, .052)], n=n, cap0=False, cap1=False)
        if not far: p.lathe('glass', [(.080, .050), (.080, .082), (.077, .092), (.070, .099), (.055, .103), (.002, .105)], n=n, cap0=False); p.lathe('black', [(.082, .052), (.0795, .0545), (.077, .052), (.077, .046)], n=n, cap0=False, cap1=False)
    A = np.linspace(0, 6.2832, n + 1); y = -.075 if far else -.070
    p.add('dial', [(0, y, .045)] + [(.0785 * math.cos(a), y, .045 + .0785 * math.sin(a)) for a in A], sum(([0, i + 1, i + 2] for i in range(n)), []), [(.5, .5)] + [(.5 + .5 * math.cos(a), .5 - .5 * math.sin(a)) for a in A])
    wires(p, (-.045, .045), -.16, far)
    if far: return
    p.cyl('disc', 0, -.030, .0435, .0447, .046, n=40); p.box('black', .010, .016, -.0763, -.0755, .0434, .0448)   # 돌아가는 은색 원판과 검은 표시
    p.box('case_paint', -.004, .004, -.082, -.058, .128, .142); p.seg('zinc', (-.007, -.070, .137), (.007, -.070, .137), .0028, n=8)
    p.rbox('case_paint', -.080, .080, -.0775, -.070, -.160, -.040, r=.003, seg=2); p.box('black', -.0853, .0853, -.0632, -.0618, -.150, -.050)
    for x in (-.058, .058): screw(p, 'zinc', x, -.0775, -.100, .0065)
    p.path('zinc', [(.058, -.082, -.106), (.050, -.086, -.122), (.040, -.081, -.126)], .0008, n=4, bend=.006); p.cyl('zinc', .038, -.080, -.132, -.126, .0045, n=10)
    for x in (-.112, .112):
        for z in (-.18, .18): screw(p, 'zinc', x, -.022, z, .0055)
    for x in (-.045, .045): p.seg('black', (x, -.045, -.163), (x, -.045, -.174), .0125, n=16)
    p.box('zinc', -.036, .036, -.0215, -.002, -.2985, -.2945); p.box('zinc', -.036, .036, -.0225, -.0205, -.303, -.290)


@prop('meter_box', '창이 달린 전기 계량기 상자. 둥글린 플라스틱 몸통. 폭 0.23 m')
def _(p, far):
    p.mat('case_paint', '#ffffff', .5, tex=paint('#969b9e', 65, 256, streak=.30, dirt=.30, edge=0)); p.mat('black', '#202324', .8); p.mat('pipe_paint', '#ffffff', .55, tex=paint('#b3b0a4', 66, 128, streak=.4))
    p.mat('meter', '#c9c8bd', .45); p.mat('glass', '#8f9170', .16, alpha=.34); p.mat('zinc', '#8f9290', .4, .7); p.mat('red', '#a8443a', .5); p.mat('strip', '#5f8294', .5); p.mat('warn', '#a98730', .5); p.mat('slip', '#aaa595', .8)
    def lcd(d, k):
        d.rectangle([0, 0, 160 * k, 160 * k], fill='#c9c8bd'); d.rectangle([18 * k, 26 * k, 142 * k, 76 * k], fill='#3b4041'); d.rectangle([22 * k, 30 * k, 138 * k, 72 * k], fill='#8b9a86')
        d.text((40 * k, 34 * k), '3052.6', font=font(28 * k), fill='#20261f'); d.text((22 * k, 8 * k), '電力量計', font=font(12 * k), fill='#55585a'); d.text((108 * k, 8 * k), 'kWh', font=font(12 * k), fill='#55585a')
        for i in range(4): d.line([(26 * k, (92 + 11 * i) * k), ((70 + 13 * (i % 3) * 2) * k, (92 + 11 * i) * k)], fill='#6d6f6b', width=3 * k)
        x = 24
        for w in (3, 1, 2, 1, 4, 1, 2, 3, 1, 1, 3, 2, 1, 4, 1, 2, 1, 3): d.rectangle([x * k, 138 * k, (x + w) * k, 152 * k], fill='#2e3132'); x += w + 3
    p.mat('lcd', '#a9aa98' if far else '#ffffff', .35, tex=supersample((160, 160), lcd, 2)); s = 2 if far else 7; x0, x1, z0, z1 = -.058, .058, -.022, .140
    # 앞면은 위가 둥글고 아래로 갈수록 벽 쪽으로 물러난다
    def deep(z): t = np.clip((-.045 - z) / .145, 0, 1); q = np.clip((z - .12) / .07, 0, 1); return .132 - .040 * t * t * (3 - 2 * t) - .012 * q * q
    def dense(Q): # 곧은 변도 잘게 나눠야 앞면이 꺾이지 않는다
        m = 3 if far else 10; return np.array([q for i in range(4) for q in list(Q[i * (s + 1):(i + 1) * (s + 1)]) + [Q[(i + 1) * (s + 1) - 1] * (1 - t) + Q[(i + 1) * (s + 1) % len(Q)] * t for t in np.arange(1, m) / m]])
    P = dense(outline(-.115, .115, -.19, .19, .045, .045, s)); H = dense(outline(x0, x1, z0, z1, .008, .008, s)); n = len(P); c = V3(0, (z0 + z1) / 2)
    T = np.roll(P, -1, 0) - np.roll(P, 1, 0); N = np.stack([T[:, 1], -T[:, 0]], 1); N /= np.linalg.norm(N, axis=1, keepdims=True); R = .038
    rows = [(P, -.004 + 0 * P[:, 0]), (P, -.034 + 0 * P[:, 0])]
    if not far: rows += [(P - N * .0025, -.0345 + 0 * P[:, 0]), (P - N * .0025, -.0365 + 0 * P[:, 0]), (P, -.037 + 0 * P[:, 0])]
    for t in np.linspace(0, math.pi / 2, 3 if far else 9): q = P - N * R * (1 - math.cos(t)); rows.append((q, -(deep(q[:, 1]) - R + R * math.sin(t))))
    inner = P - N * R; lip = H + np.sign(H - c) * .005
    for t in ((1.,) if far else (.25, .5, .75, 1.)): q = inner * (1 - t) + lip * t; rows.append((q, -deep(q[:, 1])))
    rows += [(H, -deep(H[:, 1]) + (0 if far else .002)), (H, -.056 + 0 * H[:, 0])]
    V = np.concatenate([np.column_stack([q[:, 0], y, q[:, 1]]) for q, y in rows]); F = []
    for i in range(len(rows) - 1):
        for j in range(n): # 네모마다 짧은 대각선으로 나눠야 비스듬한 자리에 주름이 안 진다
            a, b = i * n + j, i * n + (j + 1) % n
            F += [a, b, b + n, a, b + n, a + n] if np.sum((V[a] - V[b + n]) ** 2) <= np.sum((V[b] - V[a + n]) ** 2) else [a, b, a + n, b, b + n, a + n]
    F = np.array(F).reshape(-1, 3); q = V[F[0]]
    if np.cross(q[1] - q[0], q[2] - q[0]) @ (q[0] - V3(0, q[0][1], 0)) < 0: F = F[:, ::-1]
    uv = np.stack([(V[:, 0] + .115) / .23, 1 - (V[:, 2] + .19) / .38], 1); cut = (len(rows) - 2) * 2 * n
    p.add('case_paint', V, F[:cut], uv, smooth=True)
    if far: p.plate('lcd', 0, -.1295, z0 - .002, .118, .166)
    else:
        p.add('black', V, F[cut:], uv); p.box('black', x0 - .004, x1 + .004, -.056, -.052, z0 - .004, z1 + .004)
        p.rbox('meter', -.054, .054, -.096, -.054, -.016, .134, r=.008, seg=2); p.plate('lcd', 0, -.0966, .020, .100, .100); p.rbox('red', .034, .043, -.0995, -.095, -.004, .003, r=.002, seg=1)
        # 볕에 뿌옇게 흐려진 창과 안쪽에 끼운 종이
        p.box('glass', x0, x1, -.1255, -.1240, z0, z1); g = .003
        for a, b, c_, d in ((x0, x0 + g, z0, z1), (x1 - g, x1, z0, z1), (x0, x1, z1 - g, z1), (x0, x1, z0, z0 + g)): p.box('black', a, b, -.1285, -.1225, c_, d)
        with p.at(-.012, -.1235, .108, roll=-4): p.box('slip', -.036, .036, -.0006, .0006, -.026, .026)
        p.box('strip', -.040, .044, -.1335, -.128, -.043, -.034)
        # 뒤판과 나사 귀, 아래의 봉인 나사와 노란 표
        p.rbox('case_paint', -.108, .108, -.012, 0, -.212, .212, r=.010, seg=2)
        for x in (-.080, .080):
            for z in (-.201, .201): screw(p, 'zinc', x, -.0125, z, .005)
        y = lambda z: -float(deep(np.array(z))) - .0012
        V = [(x, y(z), z) for z in np.linspace(-.158, -.128, 4) for x in (-.050, .012)]
        p.add('warn', V, sum(([2 * i, 2 * i + 1, 2 * i + 3, 2 * i, 2 * i + 3, 2 * i + 2] for i in range(3)), []), [(0, 0)] * 8)
        p.cyl('zinc', .060, y(-.142) + .001, -.150, -.134, .006, n=12); p.path('zinc', [(.060, y(-.142) - .004, -.146), (.052, y(-.15) - .008, -.158), (.044, y(-.16) - .003, -.166)], .0008, n=4, bend=.006); p.cyl('red', .043, y(-.165) - .002, -.173, -.166, .0045, n=10)
    m = 8 if far else 16
    p.path('pipe_paint', [(.05, -.045, -.18), (.05, -.045, -.42)], .017, n=m); p.path('pipe_paint', [(-.05, -.045, .19), (-.05, -.045, .36), (-.05, 0, .42)], .014, n=m, bend=.05)
    if far: return
    sleeve(p, 'pipe_paint', (.05, -.045, -.189), (.05, -.045, -.216), .0215, 18); sleeve(p, 'pipe_paint', (-.05, -.045, .200), (-.05, -.045, .226), .0185, 18)
    strap(p, 'zinc', .05, -.045, -.33, .017); strap(p, 'zinc', -.05, -.045, .29, .014)


# ---------------------------------------------------------------- 환기구

@prop('vent_round', '스테인리스 둥근 환기구. 지름 0.17 m')
def _(p, far):
    def steel():   # 비바람에 뿌옇게 흐려진 스테인리스
        r = np.random.default_rng(8); a = 196 * (.88 + .10 * noise(128, 128, 30, r) + .08 * noise(128, 128, 5, r)); a = a[..., None] * np.array([1., .995, .97]); return Image.fromarray(a.clip(0, 255).astype(np.uint8))
    p.mat('steel', '#ffffff', .30, .8, tex=steel()); p.mat('black', '#141617', .85); p.mat('seal', '#8d8b82', .9); n = 16 if far else 48; R = .078; yc = -.021
    with p.at(0, 0, 0, pitch=90):
        p.lathe('seal', [(.0945, 0), (.0935, .004), (.090, .005)], n=n, cap0=False, cap1=False)
        p.lathe('steel', [(.092, .001), (.092, .006), (.0905, .0075), (.082, .008), (.0795, .0095), (R, .013), (R, -yc)], n=n, cap0=False, cap1=False)
    # 아래 앞을 비스듬히 베어 낸 반구. 벤 자리로 바람이 나간다.
    d = V3(0, -.62, -.785); u = V3(1, 0, 0); w = np.cross(d, u); c = V3(0, yc, 0); cut = math.radians(46)
    def put(mat, rows, flip=False):
        A = np.linspace(0, 2 * math.pi, n + 1); V = []; m = n + 1; F = []
        for r, h in rows:
            for a in A:
                v = c + d * h + (u * math.cos(a) + w * math.sin(a)) * r
                if v[1] > yc: q = math.hypot(v[0], v[2]); k = max(q, math.hypot(r, h) if not flip else q) / max(q, 1e-9); v = V3(v[0] * k, yc, v[2] * k)
                V.append(v)
        for i in range(len(rows) - 1):
            for j in range(n): a = i * m + j; q = [a, a + 1, a + m + 1, a + m]; F += [q[0], q[1], q[2], q[0], q[2], q[3]]
        V = np.array(V); F = np.array(F).reshape(-1, 3); T = V[F]; g = np.einsum('ij,ij->', T.mean(1) - c, np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]))
        if (g < 0) != flip: F = F[:, ::-1]
        p.add(mat, V, F, [((v[0] + .1) * 5, (v[2] + .1) * 5) for v in V], smooth=True)
    put('steel', [(R * math.sin(t), R * math.cos(t)) for t in np.linspace(cut, math.pi - .02, 9 if far else 26)])
    ro, ho = R * math.sin(cut), R * math.cos(cut)
    put('steel', [(ro, ho), (ro - .0012, ho + .0008), (ro - .003, ho - .001), (ro - .0035, ho - .006)], True); put('black', [(ro - .003, ho - .005), (ro - .006, ho - .026), (.00002, ho - .028)], True)
    for i in range(3 if far else 6):   # 물이 들지 않게 눕힌 가로살
        t = -.72 + 1.44 * i / (2 if far else 5); h = ro * t; L = math.sqrt(ro ** 2 - h * h) - .003; m = c + d * (ho - .006) + w * h
        if m[1] < yc: p.bar('steel', m - u * L, m + u * L, .010 if not far else .014, .0014)


@prop('vent_hood', '부엌 환풍기 네모 덮개. 폭 0.32 m')
def _(p, far):
    p.mat('steel_paint', '#ffffff', .5, .3, tex=paint('#a3a49e', 75, 256, rust=.22, streak=.55, dirt=.7)); p.mat('black', '#17191a', .85); p.mat('zinc', '#8f9290', .45, .6)
    p.mat('grease', '#ffffff', .4, tex=paint('#5d5343', 76, 128, rust=.3, streak=.7, dirt=.6))
    e = 1 if far else 4; W = .16
    p.rbox('steel_paint', -.175, .175, -.006, 0, -.17, .17, r=.002, seg=1)
    # 한 장을 접은 지붕과 앞판. 접힌 자리가 둥글다.
    K = [V3(0, -.006, .16), V3(0, -.10, .13), V3(0, -.20, -.10)]; a, b = K[0] - K[1], K[2] - K[1]; r = .022; q, s = K[1] + a / np.linalg.norm(a) * r, K[1] + b / np.linalg.norm(b) * r
    L = np.array([K[0]] + [(1 - t) ** 2 * q + 2 * t * (1 - t) * K[1] + t * t * s for t in np.linspace(0, 1, e + 1)] + [K[2]]); run = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(L, axis=0), axis=1))]); run /= run[-1]
    def sheet(L, x0, x1, off, mat='steel_paint', back=False):
        T = np.gradient(L, axis=0); N = np.stack([0 * T[:, 0], T[:, 2], -T[:, 1]], 1); N /= np.linalg.norm(N, axis=1, keepdims=True); M = L + N * off * np.sign((N @ V3(0, -1, .4))[:, None])
        V = [m + V3(x, 0, 0) for m in M for x in (x0, x1)]; F = []
        for i in range(len(L) - 1): F += [2 * i, 2 * i + 1, 2 * i + 3, 2 * i, 2 * i + 3, 2 * i + 2]
        F = np.array(F).reshape(-1, 3); V = np.array(V); t = V[F[0]]
        if (np.cross(t[1] - t[0], t[2] - t[0])[2] < 0) != back: F = F[:, ::-1]
        p.add(mat, V, F, [((x + W) / (2 * W), k) for k in run for x in (x0, x1)], smooth=True)
    sheet(L, -W, W, 0); sheet(L, -W, W, -.0015, 'grease', True)
    for sx in (-1, 1):   # 옆판, 접어 덧댄 가장자리와 못머리
        x = sx * W; P = [V3(x, -.006, -.10)] + [m + V3(x, 0, 0) for m in L]; f = np.array([(0, i, i + 1) for i in range(1, len(P) - 1)]); t = np.array(P)[f[0]]
        if np.cross(t[1] - t[0], t[2] - t[0])[0] * sx < 0: f = f[:, ::-1]
        uv = [(-v[1] / .2, .5 - v[2] * 2.6) for v in P]; p.add('steel_paint', P, f, uv); p.add('grease', [v - V3(sx * .0015, 0, 0) for v in P], f[:, ::-1], uv)
        if far: continue
        sheet(L, *sorted((x + sx * .002, x - sx * .014)), .0018)
        for i in range(len(L) - 1): p.bar('steel_paint', L[i] + V3(x + sx * .001, 0, 0), L[i + 1] + V3(x + sx * .001, 0, 0), .004, .004)
        for k in (.18, .52, .88):
            m = K[1] + b * k + V3(x - sx * .007, 0, 0); g = V3(0, -.915, .40); p.seg('zinc', m + g * .001, m + g * .0036, .0032, n=8)
        for z in (-.14, .145): screw(p, 'zinc', sx * .1675, -.006, z, .0045)
        p.box('steel_paint', *sorted((x, x + sx * .013)), -.0075, -.005, -.10, .158)
    # 아래 구멍: 안쪽 어둠, 물막이 살, 기름이 맺힌 턱
    p.face('black', (-.158, -.008, -.060), (1, 0, 0), (0, -1, 0), .316, .170)
    p.bar('steel_paint', (-.163, -.199, -.103), (.163, -.199, -.103), .008, .014)
    if far: return
    p.bar('grease', (-.158, -.190, -.107), (.158, -.190, -.107), .012, .003)
    for i in range(6): y = -.028 - .029 * i; p.face('grease', (-.157, y, -.074), (1, 0, 0), (0, -.55, -.80), .314, .024); p.face('grease', (.157, y - .001, -.074), (-1, 0, 0), (0, -.55, -.80), .314, .024)
