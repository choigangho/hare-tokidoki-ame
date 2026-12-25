"""바닷가 본선을 달리는 은색 보통전철. python3 tools/mesh/make_street.py train_car train_bogie ...

2023년부터 오노미치를 지나는 세 문짜리 교외 전철의 공개 제원(길이 20 m, 폭 2.95 m, 지붕 3.68 m, 좌석 간격 0.91 m, 바퀴 지름 0.86 m)과
공개 사진에서 읽은 비례로 만든다. 문 간격, 창 높이, 대차 간격은 사진에서 잰 추정값이다. 회사 이름, 로고, 애칭은 넣지 않는다.

앞이 +x, 레일 윗면이 z=0, 차 가운데가 원점이다. 앞뒤 칸은 같은 모형을 돌려 쓴다. 대차, 바퀴, 집전 장치, 등은
Local.gd 가 따로 놓고 움직인다. 그쪽의 BOGIE·PIVOT·ARM 은 이 파일의 값과 같아야 한다.
"""
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from props_lib import font
from street_lib import noise, paint, prop, soft_columns, supersample

REAR, JOIN = -9.72, 8.10          # 스테인리스 몸통의 뒤끝, 앞머리와 만나는 곳
LOW, CHIN, SHOULDER, ROOF = .97, .80, 3.15, 3.68
FLOOR, CEILING = 1.13, 3.40
DOORS = (-7., 0., 7.)
DOOR_Z = (1.10, 3.02)
WIN_Z = (1.95, 2.97)
BAYS = (-3.5, 3.5)
PIVOT = (-7.05, 3.845)            # 집전 장치 아래 관절
ARM = 1.30
SILVER, PINK, SLATE = '#bfc1c1', '#dd7f8a', '#474a54'

SIDE = np.array([(.80, 1.37), (.97, 1.395), (1.20, 1.437), (1.50, 1.468), (1.80, 1.475), (2.30, 1.475), (2.70, 1.466), (3.15, 1.440)])


def half(z): return float(np.interp(z, SIDE[:, 0], SIDE[:, 1]))


def arch(y):
    """지붕. 어깨는 둥글고 가운데는 거의 평평하다."""
    t = min(abs(y) / 1.44, 1.); return SHOULDER + (ROOF - SHOULDER) * (1 - t ** 2.7) ** (1 / 2.0)


def side(x, z, sg, off=0.): return (x, sg * (half(z) + off), z)


# ---------------------------------------------------------------- 앞얼굴

def bow(a, e=2.7, depth=.95): return depth * (1 - max(0., 1 - min(abs(a), 1.) ** e) ** (1 / e))


def nose(a, z, b=0.):
    """a 는 옆으로 -1..1, z 는 어깨 아래 높이, b 는 어깨 위에서 지붕까지 0..1."""
    y = a * half(min(z, SHOULDER)); h = z if b <= 0 else SHOULDER + b * (arch(y) - SHOULDER)
    x = 9.90 - .40 * max(0., (h - 1.95) / 1.7) ** 1.7 - .06 * max(0., (1.4 - h) / .6) ** 2 - bow(a)
    if b > 0: x -= .62 * (1 - max(0., 1 - b ** 2.4) ** (1 / 2.4)) * (1 - .55 * abs(a) ** 3)
    return np.array((x, y, h))


_A = np.sin(np.linspace(0, math.pi / 2, 400)) ** (2 / 2.7); _A[-1] = 1.
_P = np.array([nose(a, 2.5) for a in _A]); _S = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(_P, axis=0), axis=1))])
SPAN = float(_S[-1])


def turn(s): return math.copysign(float(np.interp(abs(s), _S, _A)), s)


def face(s, z, off=0.):
    """얼굴 면을 따라 잰 옆거리 s 와 높이 z 의 자리. off 만큼 바깥으로 띄운다."""
    a = turn(s); y = a * 1.44; b = 0. if z <= SHOULDER else min((z - SHOULDER) / max(arch(y) - SHOULDER, 1e-3), 1.)
    p = nose(a, min(z, SHOULDER), b)
    if not off: return p
    d = .01; c = 1 if s >= 0 else -1; q = nose(turn(s - c * d), min(z, SHOULDER), b); t = (p - q) * c
    n = np.array((t[1], -t[0], 0.)); n /= max(np.linalg.norm(n), 1e-9); n = -n if n[0] < -1e-6 or (abs(n[0]) < 1e-6 and n[1] * s < 0) else n
    return p + n * off


GLASS_IN, GLASS_OUT = .505, SPAN - .075
GLASS_Z, GLASS_B = 1.98, .42
PANE = (.205, 1.74, 2.76)         # 가운데 문의 창: 반폭, 아래, 위


def sheet(p, mat, G, out, uv=None, skip=None):
    """점 격자 한 장. out 은 바깥 방향이다."""
    G = np.asarray(G, float); n, m = G.shape[:2]; F = []
    for i in range(n - 1):
        for j in range(m - 1):
            if skip and skip(i, j): continue
            k = [i * m + j, i * m + j + 1, (i + 1) * m + j + 1, (i + 1) * m + j]; F += [k[0], k[1], k[2], k[0], k[2], k[3]]
    if not F: return
    F = np.array(F).reshape(-1, 3); V = G.reshape(-1, 3); T = V[F]
    if (np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]) @ np.asarray(out, float)).sum() < 0: F = F[:, ::-1]
    p.add(mat, V, F, np.asarray(uv, float).reshape(-1, 2) if uv is not None else [(j / (m - 1), 1 - i / (n - 1)) for i in range(n) for j in range(m)], smooth=True)


def rounded(x0, x1, z0, z1, r, n=6):
    r = min(r, (x1 - x0) / 2, (z1 - z0) / 2); P = []
    for cx, cz, a in ((x1 - r, z1 - r, 0), (x0 + r, z1 - r, 90), (x0 + r, z0 + r, 180), (x1 - r, z0 + r, 270)):
        Q = [(cx + r * math.cos(math.radians(a + 90 * k / n)), cz + r * math.sin(math.radians(a + 90 * k / n))) for k in range(n + 1)]
        if a == 180: P += [(x0, z1 - r + (z0 - z1 + 2 * r) * k / 8) for k in range(1, 8)] # 세로 변은 굽은 벽을 따라가게 나눈다.
        P += Q
    return P + [(x1, z0 + r + (z1 - z0 - 2 * r) * k / 8) for k in range(1, 8)]


def frame(p, mat, at, out, box, r, wide, n=6):
    """모서리가 둥근 창테. at(u,z) 는 그 면 위의 자리다."""
    x0, x1, z0, z1 = box; a = rounded(x0, x1, z0, z1, r, n); b = rounded(x0 - wide, x1 + wide, z0 - wide, z1 + wide, r + wide, n)
    sheet(p, mat, [[at(*q) for q in a + a[:1]], [at(*q) for q in b + b[:1]]], out)


def corner(p, mat, at, out, c, dx, dz, r, n=8):
    """네모난 구멍의 모서리를 둥글게 메운다."""
    arc = [(c[0] + dx * r * (1 - math.sin(t)), c[1] + dz * r * (1 - math.cos(t))) for t in np.linspace(0, math.pi / 2, n + 1)]
    sheet(p, mat, [[at(*c)] * (n + 1), [at(*q) for q in arc]], out)


# ---------------------------------------------------------------- 그림

def shade(im, seed, streak=.05, dirt=.35):
    rng = np.random.default_rng(seed); a = np.asarray(im, float); h, w = a.shape[:2]; y = np.linspace(0, 1, h)[:, None]
    a = a * (1 - .05 + .10 * noise(w, h, 90, rng) - .03 * rng.random((h, w)))[..., None]
    s = (.6 * soft_columns(w, h, max(4, w // 30), rng) + .4 * soft_columns(w, h, max(4, w // 9), rng)) * streak
    a = a * (1 - s[..., None]) + np.array([112, 104, 92]) * s[..., None]
    d = np.clip((y - .76) / .24, 0, 1) ** 1.7 * (.35 + .75 * noise(w, h, 40, rng)) * dirt
    a = a * (1 - d[..., None]) + np.array([110, 96, 82]) * d[..., None]
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def side_skin():
    W, H = 2048, 1024; X = lambda x: (x - REAR) / (JOIN - REAR) * W; Z = lambda z: (SHOULDER - z) / (SHOULDER - LOW) * H
    im = Image.new('RGB', (W, H), SILVER); d = ImageDraw.Draw(im)
    a = np.asarray(im, float); rng = np.random.default_rng(3); a = a * (1 + .035 * (rng.random((H, 1)) - .5) + .02 * (rng.random((H, W)) - .5))[..., None]
    im = Image.fromarray(a.clip(0, 255).astype(np.uint8)); d = ImageDraw.Draw(im)
    # 창 밑의 가는 띠. 금빛에서 분홍으로 내려간다.
    tone = lambda t: tuple(int(u + (v - u) * t) for u, v in zip((201, 180, 132), (192, 134, 146)))
    for i in range(9):
        z = 1.90 - i * .043; k = (.0105 - .0004 * i); d.rectangle([0, Z(z + k), W, Z(z - k)], fill=tone(i / 8))
    pink = tuple(int(PINK[i:i + 2], 16) for i in (1, 3, 5))
    for x0, x1 in ((REAR, -8.52), (7.715, JOIN)): d.rectangle([X(x0), 0, X(x1), H], fill=pink)
    for z0, z1, c in ((2.88, 2.98, '#efe9da'), (2.72, 2.88, '#e2b04c'), (2.56, 2.72, '#d1803f'), (2.16, 2.56, '#33343a')): d.rectangle([X(7.715), Z(z1), W, Z(z0)], fill=c)
    # 뜻 없는 둥근 무늬
    c = (X(7.91), Z(2.36)); d.ellipse([c[0] - 11, c[1] - 46, c[0] + 11, c[1] + 46], outline='#d9d6cc', width=3)
    for x in [REAR + .01] + [q + s for q in DOORS for s in (-.72, .72)]: d.line([(X(x), 0), (X(x), H)], fill='#8b8d8d', width=2)
    for z in (1.13, 3.06): d.line([(0, Z(z)), (W, Z(z))], fill='#979999', width=2)
    for c in BAYS:
        for x in (c - 1.2, c + 1.4): d.rectangle([X(x), Z(1.40), X(x + .42), Z(1.22)], outline='#8f9191', width=2)
    return shade(im, 11)


def face_skin():
    W, H = 1536, 1024; X = lambda s: (s / SPAN + 1) / 2 * W; Z = lambda z: (3.75 - z) / 3. * H

    def go(d, k):
        q = lambda s, z: (X(s) * k, Z(z) * k); r = lambda s0, s1, z0, z1, c: d.rectangle([*q(s0, z1), *q(s1, z0)], fill=c)
        r(-SPAN, SPAN, .75, 3.75, '#a9acae')
        edge = lambda s: 1.50 + .49 * (abs(s) / (SPAN - .10)) ** 2.3; S = np.linspace(-SPAN + .1, SPAN - .1, 60)
        d.polygon([q(s, edge(s)) for s in S] + [q(SPAN - .1, 1.99), q(-SPAN + .1, 1.99)], fill=PINK)
        r(-GLASS_OUT, GLASS_OUT, 1.955, 1.99, '#23252b'); r(-.505, .505, 1.98, 3.42, SLATE); r(-.40, .40, 3.03, 3.43, '#30333b')
        for s in (-1, 1):
            r(*sorted((s * .355, s * .372)), 1.12, 2.98, '#2c2e34'); r(*sorted((s * .500, s * .508)), .80, 1.98, '#8c8e8f')
            for z in (1.26, 1.92, 2.90): r(*sorted((s * .41, s * .435)), z, z + .09, '#1f2126')
            d.line([q(s * .56, 1.02), q(s * 1.70, 1.02)], fill='#8c8e8f', width=2 * k)
        r(-.372, .372, 2.97, 2.985, '#2c2e34'); r(-.372, .372, 1.11, 1.125, '#2c2e34')
    return shade(supersample((W, H), go, 2), 21, .04, .3)


def led(text, small, tint='#f3f4ef', back='#101318', w=512, h=256):
    def go(d, k):
        d.rectangle([0, 0, w * k, h * k], fill=back)
        for t, size, y, c in ((text, .50, .40, tint), (small, .17, .80, '#dcdcd4')):
            f = font(h * size * k); b = d.textbbox((0, 0), t, font=f); d.text((w * k / 2 - (b[0] + b[2]) / 2, h * k * y - (b[1] + b[3]) / 2), t, font=f, fill=c)
    im = np.asarray(supersample((w, h), go), float); g = np.ones((h, w)); g[::5] = .55; g[:, ::5] = .55; base = np.array([int(back[i:i + 2], 16) for i in (1, 3, 5)], float)
    return Image.fromarray((base + (im - base) * g[..., None]).clip(0, 255).astype(np.uint8))


def cloth():
    """작은 네모가 섞인 밤색 천."""
    rng = np.random.default_rng(5); n = 64; c = np.array([(74, 58, 60), (92, 72, 72), (61, 49, 54), (104, 79, 74)], float)[rng.choice(4, (n * 2, n), p=(.4, .3, .2, .1))]
    a = np.repeat(np.repeat(c, 2, 0), 4, 1); a *= (.92 + .12 * rng.random(a.shape[:2]))[..., None]; return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def mesh_plate(tone='#c9cac8'):
    im = Image.new('RGB', (256, 128), tone); d = ImageDraw.Draw(im)
    for j in range(9):
        for i in range(20): x, y = 10 + i * 12.4 + 6 * (j % 2), 16 + j * 11.5; d.ellipse([x - 3.6, y - 3.6, x + 3.6, y + 3.6], fill='#3b3d3e')
    return shade(im, 8, .1, .2)


def gear_skin():
    im = Image.new('RGB', (512, 256), '#8a8c8b'); d = ImageDraw.Draw(im)
    for i in range(4):
        x = i * 128; d.rectangle([x + 4, 6, x + 123, 249], outline='#626463', width=3); d.rectangle([x + 14, 18, x + 113, 150], outline='#747675', width=2)
        for k in ((x + 20, 26), (x + 106, 26), (x + 20, 142), (x + 106, 142)): d.ellipse([k[0] - 4, k[1] - 4, k[0] + 4, k[1] + 4], fill='#55575a')
        if i % 2:
            for j in range(8): d.rectangle([x + 22, 164 + j * 9, x + 105, 168 + j * 9], fill='#4b4d4d')
        else: d.rectangle([x + 40, 176, x + 86, 206], fill='#c9c7bd', outline='#5b5d5d')
    return shade(im, 14, .35, .9)


# ---------------------------------------------------------------- 차체

def openings():
    """옆벽에 뚫린 자리. (x0, x1, z0, z1)"""
    H = [(x - .65, x + .65, *DOOR_Z) for x in DOORS]
    for c in BAYS: H += [(c + a, c + b, *WIN_Z) for a, b in ((-1.95, -1.13), (-1.04, 1.04), (1.13, 1.95))]
    return H + [(-9.50, -8.66, *WIN_Z)]


def wall(p, mat, off, holes, x0, x1, z0, sg, inner=False, uv=True):
    X = sorted({x0, x1} | {v for h in holes for v in h[:2]}); Z = sorted({z0, 1.2, 1.5, 1.8, 2.3, 2.7, SHOULDER} | {v for h in holes for v in h[2:]})
    gone = lambda j, i: any(h[0] < (X[i] + X[i + 1]) / 2 < h[1] and h[2] < (Z[j] + Z[j + 1]) / 2 < h[3] for h in holes)
    sheet(p, mat, [[side(x, z, sg, off) for x in X] for z in Z], (0, -sg if inner else sg, 0), [((x - REAR) / (JOIN - REAR), (SHOULDER - z) / (SHOULDER - LOW)) for z in Z for x in X], gone)


def jamb(p, mat, h, sg, a, b):
    """구멍의 두께 면."""
    x0, x1, z0, z1 = h; c = ((x0 + x1) / 2, 0, (z0 + z1) / 2)
    Z = [z0] + [z for z in (1.2, 1.5, 1.8, 2.3, 2.7) if z0 < z < z1] + [z1]
    for x, d in ((x0, 1), (x1, -1)): sheet(p, mat, [[side(x, z, sg, a), side(x, z, sg, b)] for z in Z], (d, 0, 0))
    for z, d in ((z0, 1), (z1, -1)): sheet(p, mat, [[side(x, z, sg, a), side(x, z, sg, b)] for x in (x0, x1)], (0, 0, d))


def pane(p, mat, x0, x1, z0, z1, sg, off):
    Z = [z0] + [z for z in (1.8, 2.3, 2.7) if z0 < z < z1] + [z1]; sheet(p, mat, [[side(x, z, sg, off) for x in (x0, x1)] for z in Z], (0, sg, 0))


def door(p, x, sg, far):
    glass = 'dark' if far else 'pane'
    if not far:
        jamb(p, 'steel', (x - .65, x + .65, *DOOR_Z), sg, .012, -.11)
        frame(p, 'steel', lambda u, z: side(u, z, sg, .012), (0, sg, 0), (x - .65, x + .65, *DOOR_Z), .03, .045)
    for s in (-1, 1):
        a, b = sorted((x + s * .006, x + s * .65)); m = (a + b) / 2; w = (m - .20, m + .20, 1.78, 2.80)
        if far: pane(p, 'steel', a, b, *DOOR_Z, sg, -.03); pane(p, 'dark', *w, sg, -.024); continue
        for off, mat, inner in ((-.040, 'door', False), (-.075, 'lining', True)):
            X = [a, w[0], w[1], b]; Z = [DOOR_Z[0], 1.2, 1.5, w[2], 2.3, 2.7, w[3], DOOR_Z[1]]
            sheet(p, mat, [[side(u, z, sg, off) for u in X] for z in Z], (0, -sg if inner else sg, 0), None, lambda j, i: i == 1 and 2 < j < 6)
        frame(p, 'rubber', lambda u, z: side(u, z, sg, -.034), (0, sg, 0), w, .085, .030); frame(p, 'rubber', lambda u, z: side(u, z, sg, -.079), (0, -sg, 0), w, .085, .030)
        pane(p, glass, *w, sg, -.055)
    if not far:
        pane(p, 'rubber', x - .008, x + .008, *DOOR_Z, sg, -.033)
        p.box('yellow', x - .64, x + .64, *sorted((sg * (half(1.1) + .010), sg * (half(1.1) - .10))), 1.085, 1.112)
        p.box('yellow', x - .62, x + .62, *sorted((sg * 1.30, sg * .82)), FLOOR, FLOOR + .003)
        for s in (-1, 1): p.path('grip', [side(x + s * .76, z, sg, o) for z, o in ((1.75, -.10), (1.80, -.155), (2.52, -.155), (2.57, -.10))], .014, n=8, bend=.04, steps=4)


def bay_window(p, c, sg, far):
    if far: pane(p, 'dark', c - 1.98, c + 1.98, WIN_Z[0] - .03, WIN_Z[1] + .03, sg, .004); return
    for h in openings():
        if not (h[2] == WIN_Z[0] and abs((h[0] + h[1]) / 2 - c) < 2.1): continue
        jamb(p, 'rubber', h, sg, .004, -.10); pane(p, 'pane', *h, sg, -.018)
        frame(p, 'rubber', lambda u, z: side(u, z, sg, .005), (0, sg, 0), h, .05, .030); frame(p, 'sash', lambda u, z: side(u, z, sg, -.102), (0, -sg, 0), h, .05, .035)
        if h[1] - h[0] < .9: # 내려서 여는 창의 알루미늄 테
            frame(p, 'steel', lambda u, z: side(u, z, sg, -.012), (0, sg, 0), (h[0] + .045, h[1] - .045, h[2] + .045, h[3] - .045), .04, .028)


def body(p, far):
    holes = [] if far else openings()
    for sg in (-1, 1):
        wall(p, 'side_skin', 0., holes, REAR, JOIN, LOW, sg)
        for x in DOORS: door(p, x, sg, far) if not far else None
        for c in BAYS: bay_window(p, c, sg, far)
        if far:
            pane(p, 'dark', -9.52, -8.64, 1.93, 2.99, sg, .004)
            for x in DOORS:
                pane(p, 'steel', x - .66, x + .66, *DOOR_Z, sg, .003)
                for s in (-1, 1): pane(p, 'dark', x + s * .325 - .21, x + s * .325 + .21, 1.77, 2.81, sg, .006)
            continue
        h = openings()[-1]; jamb(p, 'rubber', h, sg, .004, -.10); pane(p, 'pane', *h, sg, -.018); frame(p, 'rubber', lambda u, z: side(u, z, sg, .005), (0, sg, 0), h, .05, .030); frame(p, 'sash', lambda u, z: side(u, z, sg, -.102), (0, -sg, 0), h, .05, .035)
        # 비 물받이, 문 등, 옆 행선 표시, 열차 번호
        p.path('steel', [side(REAR + .02, 3.13, sg, .010), side(JOIN, 3.13, sg, .010)], .012, n=6)
        sheet(p, 'rubber', [[side(x, z, sg, .007) for x in (-4.0, -3.0)] for z in (3.015, 3.115)], (0, sg, 0))
        U = [(-3.97, 0), (-3.03, 1)] if sg < 0 else [(-3.97, 1), (-3.03, 0)]
        sheet(p, 'sign_side', [[side(x, z, sg, .010) for x, _ in U] for z in (3.022, 3.108)], (0, sg, 0), [(u, v) for v in (1, 0) for _, u in U])
        U = [(-6.02, 0), (-5.72, 1)] if sg < 0 else [(-6.02, 1), (-5.72, 0)]
        sheet(p, 'plate', [[side(x, z, sg, .004) for x, _ in U] for z in (2.30, 2.40)], (0, sg, 0), [(u, v) for v in (1, 0) for _, u in U])
        for x in DOORS: p.rbox('amber', x + .80, x + .86, *sorted((sg * (half(2.95) - .01), sg * (half(2.95) + .022))), 2.88, 2.99, r=.012, seg=1)
        p.rbox('red', -5.75, -5.69, *sorted((sg * (half(3.0) - .01), sg * (half(3.0) + .03))), 2.98, 3.08, r=.014, seg=2)
    # 지붕
    Y = [-1.44, -1.425, -1.39, -1.31, -1.18, -.95, -.6, 0, .6, .95, 1.18, 1.31, 1.39, 1.425, 1.44]; Y = Y[::2] if far else Y
    sheet(p, 'roof', [[(x, y, arch(y)) for y in Y] for x in (REAR, JOIN)], (0, 0, 1))
    # 뒤끝 벽과 통로 덮개
    R = [(sg * half(z), z) for sg, zs in ((-1, SIDE[1:, 0]), ) for z in zs] + [(y, arch(y)) for y in Y[1:-1]] + [(half(z), z) for z in SIDE[1:, 0][::-1]]
    p.add('tail_wall', [(REAR, 0, 2.)] + [(REAR, y, z) for y, z in R], [v for i in range(len(R)) for v in (0, i + 1, (i + 1) % len(R) + 1)][::-1], [(.5, .5)] * (len(R) + 1))
    p.box('steel', REAR + .001, JOIN, -1.36, 1.36, LOW - .02, LOW + .03)
    for i in range(1 if far else 6):
        g = .02 * (i % 2); p.rbox('bellows', *((-10.0, REAR) if far else (REAR - .05 * (i + 1), REAR - .05 * i)), -.50 - g, .50 + g, 1.02 - g, 3.18 + g, r=.03, seg=1)
    if not far:
        for sg in (-1, 1): # 칸 사이로 떨어지지 않게 막는 고무판
            p.rbox('rubber', REAR - .20, REAR, *sorted((sg * 1.36, sg * 1.42)), 1.05, 2.70, r=.015, seg=2)
            p.path('steel', [(REAR - .005, sg * 1.18, 1.2), (REAR - .06, sg * 1.18, 1.25), (REAR - .06, sg * 1.18, 2.7), (REAR - .005, sg * 1.18, 2.75)], .013, n=6)


def head(p, far):
    """둥근 앞머리."""
    fine = np.concatenate([np.linspace(0, .505, 3 if far else 6), np.linspace(.505, GLASS_OUT, 4 if far else 14)[1:], [SPAN - .04, SPAN]])
    S = np.array(sorted(set(-fine) | set(fine) | {-PANE[0], PANE[0]})); A = [turn(s) for s in S]
    Z = [CHIN, 1.02, 1.2, 1.5, PANE[1], 1.86, GLASS_Z, 2.3, 2.7, PANE[2], 2.95, SHOULDER]; B = [GLASS_B / 2, GLASS_B, .58, .72, .84, .93, .98, 1.]
    B = [GLASS_B, .75, 1.] if far else B; rows = [(z, 0.) for z in Z] + [(SHOULDER, b) for b in B]; G = [[nose(a, z, b) for a in A] for z, b in rows]
    uv = [((s / SPAN + 1) / 2, (3.75 - g[2]) / 3.) for r in G for s, g in zip(S, r)]
    mid = lambda i: (S[i] + S[i + 1]) / 2
    def shut(j, i):
        s = abs(mid(i)); z0, b1 = rows[j][0], rows[j + 1][1]
        return (.505 < s < GLASS_OUT and z0 >= GLASS_Z and b1 <= GLASS_B + 1e-6) or (s < PANE[0] and z0 >= PANE[1] and rows[j + 1][0] <= PANE[2] and b1 == 0)
    sheet(p, 'face_skin', G, (1, 0, 0), uv, shut)
    sheet(p, 'dark' if far else 'cab_pane', [[q - (.012, 0, 0) for q in r] for r in G], (1, 0, 0), uv, lambda j, i: not shut(j, i))
    # 옆과 지붕을 얼굴 가장자리까지 잇는다.
    for sg in (-1, 1): sheet(p, 'mask', [[side(JOIN, z, sg), side(8.55, z, sg), nose(sg, z)] for z in Z], (0, sg, 0))
    top = G[-1]; sheet(p, 'roof', [[(JOIN, q[1], q[2]) for q in top], [(8.45, q[1], q[2]) for q in top], top], (0, 0, 1))
    if far: return
    for sg in (-1, 1):
        at = lambda s, z: face(s, z, .003); c = lambda z: (sg * GLASS_OUT, z)
        corner(p, 'mask', at, (1, 0, 0), c(GLASS_Z), -sg, 1, .34)
        # 유리 테를 검게 두른다.
        rim = [(sg * .515, GLASS_Z + .005), (sg * (GLASS_OUT - .34), GLASS_Z + .005)] + [(sg * (GLASS_OUT - .34 + .34 * math.sin(t)), GLASS_Z + .34 - .335 * math.cos(t)) for t in np.linspace(.2, math.pi / 2, 8)] + [(sg * (GLASS_OUT - .004), z) for z in (2.6, 2.9, SHOULDER)]
        p.path('rubber', [face(s, z, .002) for s, z in rim], .011, n=5, bend=.004, steps=2)
        # 얼굴 턱
        T = [s for s in np.linspace(.46, SPAN, 18)]; L = lambda z, o: [face(sg * s, z, o) for s in T] + [side(8.12, z, sg, o)]
        sheet(p, 'mask', [L(CHIN - .02, 0.), L(CHIN - .02, .030), L(CHIN + .02, .040), L(.98, .036), L(1.07, .0)], (1, sg * .3, .1))
        # 전조등: 검은 바탕 위의 둥근 등 둘. 켜지는 알은 따로 만든다.
        n = 22; ring = []
        for t in np.linspace(0, 2 * math.pi, n, endpoint=False):
            u, v = .300 * np.sign(math.cos(t)) * abs(math.cos(t)) ** .85, .112 * math.sin(t); v *= 1.12 - .5 * u
            ring.append((sg * (1.02 + u), 1.475 + v + .26 * u + .20 * u * u))
        mid_ = (sg * 1.02, 1.475); sheet(p, 'lamp_bed', [[face(*mid_, .006)] * (n + 1), [face(*q, .006) for q in ring + ring[:1]]], (1, 0, 0))
        p.path('steel', [face(*q, .006) for q in ring + ring[:1]], .009, n=5, bend=.004, steps=2)
        # 와이퍼
        for s, tip in (((.80, .62), (.60,))[0:1] if sg > 0 else ((.62, .50), (.80, .68))): 
            foot = face(sg * s, 1.90, .035); p.seg('rubber', face(sg * s, 1.90, 0), foot, .028, n=10)
            for o in (0, .035): p.path('rubber', [foot, face(sg * (tip + .03 + o), 2.35, .06), face(sg * (tip + o), 2.52, .035)], .007, n=5, bend=.05)
            p.bar('rubber', face(sg * (tip - .02), 2.26, .022), face(sg * (tip + .02), 2.80, .022), .016, .02)
        # 모서리에 세운 검은 고무 막이. 두 편성을 이을 때 틈을 가린다.
        fin = []
        for z in np.linspace(1.12, 2.34, 9):
            w = 1 - abs((z - 1.73) / .66) ** 5; y = half(z); fin.append(oval_ring(9.30 + .03 * w, sg * (y + .028), z, .05 + .13 * w, .026))
        p.loft('rubber', fin)
        sheet(p, 'fin_pink', [[(x, sg * (half(z) + .060), z) for x in (9.25, 9.41)] for z in np.linspace(1.12, 2.34, 9)[1:-1]], (0, sg, 0))
        p.rbox('rubber', 9.05, 9.32, *sorted((sg * 1.38, sg * (half(1.8) + .012))), 1.62, 1.92, r=.02, seg=1)
        # 승무원 문
        X = (8.22, 8.74); frame(p, 'rubber', lambda u, z: side(u, z, sg, .003), (0, sg, 0), (*X, 1.06, 2.96), .05, .010)
        w = (8.32, 8.64, 1.98, 2.74); pane(p, 'dark', *w, sg, .004); frame(p, 'steel', lambda u, z: side(u, z, sg, .006), (0, sg, 0), w, .05, .026)
        p.rbox('steel', 8.62, 8.72, *sorted((sg * half(1.75), sg * (half(1.75) + .02))), 1.72, 1.77, r=.008, seg=1)
        for x in (8.165, 8.80): p.path('steel', [side(x, 1.25, sg, 0), side(x, 1.27, sg, .045), side(x, 2.45, sg, .045), side(x, 2.47, sg, 0)], .012, n=8, bend=.03)
        # 배장기 판
        P = [[(9.84, .50), (9.83, .72), (9.74, .98), (9.52, 1.22), (9.18, 1.36), (8.25, 1.385)][i] for i in range(6)]
        rows_ = [(.12, -.10), (.20, -.055), (.76, .0)]; sheet(p, 'skirt', [[(x + d, sg * (y + d * .5), z) for x, y in P] for z, d in rows_], (1, sg, 0)); sheet(p, 'under', [[(x + d - .025, sg * (y + d * .5 - .02), z) for x, y in P] for z, d in rows_], (-1, -sg, 0))
        
        p.bar('skirt', (9.55, sg * .62, .66), (9.66, sg * .22, .60), .05, .09)
        p.rbox('under', 9.52, 9.62, *sorted((sg * .42, sg * .54)), .62, .80, r=.01, seg=1)
    # 가운데 문: 창테, 발판, 손잡이, 위의 행선 표시
    at = lambda s, z: face(s, z, .004); frame(p, 'rubber', at, (1, 0, 0), (-PANE[0] + .012, PANE[0] - .012, PANE[1] + .012, PANE[2] - .012), .07, .040)
    x = nose(0, 2.86)[0]; p.rbox('hood', x - .03, x + .07, -.335, .335, 2.80, 2.93, r=.03, seg=2)
    x = nose(0, 1.2)[0]; p.rbox('steel', x - .02, x + .035, -.30, .30, 1.07, 1.24, r=.03, seg=2); p.rbox('under', x + .034, x + .038, -.17, .17, 1.205, 1.225, r=.002, seg=1)
    for y in (-.19, .19): p.rbox('under', x + .03, x + .05, y - .04, y + .04, 1.095, 1.125, r=.006, seg=1)
    x = nose(0, 1.62)[0]; p.rbox('steel', x, x + .04, -.33, -.21, 1.60, 1.635, r=.01, seg=1)
    Z = np.linspace(3.06, 3.36, 7); sheet(p, 'sign_front', [[face(s, z, .022) for s in (-.345, 0, .345)] for z in Z], (1, 0, 0), [(u, 1 - (z - Z[0]) / (Z[-1] - Z[0])) for z in Z for u in (0, .5, 1)])
    sheet(p, 'sign_dest', [[face(s, z, -.03) for s in (.66, 1.18)] for z in (2.98, 3.20)], (1, 0, 0), [(0, 1), (1, 1), (0, 0), (1, 0)])
    # 연결기와 배선함
    p.rbox('gear', 9.62, 9.98, -.13, .13, .76, 1.02, r=.03, seg=2); p.rbox('under', 9.97, 10.0, -.10, .10, .80, .98, r=.02, seg=1); p.rbox('gear', 9.90, 10.02, .03, .12, .83, .95, r=.02, seg=2)
    p.rbox('gear', 9.60, 9.88, -.24, .24, .22, .68, r=.03, seg=2)
    for z in (.36, .54): p.seg('gear', (9.86, -.19, z), (9.86, .19, z), .07, n=14)
    p.box('under', 8.2, 9.6, -1.2, 1.2, .74, .82)
    for sg in (-1, 1): p.path('rubber', [(9.62, sg * .30, .95), (9.90, sg * .30, .80), (9.90, sg * .26, .55), (9.72, sg * .24, .40)], .018, n=6, bend=.1)


def oval_ring(x, y, z, a, b, n=12):
    t = np.linspace(0, 2 * math.pi, n, endpoint=False); return np.stack([x + a * np.cos(t), y + b * np.sin(t), np.full(n, z)], 1)


def roof_gear(p, far):
    """앞이 완만하게 솟은 에어컨 덮개 둘, 뒤쪽의 배관과 안테나."""
    for x1, L in ((8.05, 6.2), (1.55, 6.2)):
        box = 1.55; X = np.linspace(0, L - box, 5 if far else 13); rings = []
        for d in X:
            t = d / (L - box); h = .05 + .235 * math.sin(min(t * 1.25, 1) * math.pi / 2) ** 1.15 - .02 * t; w = .62 + .40 * min(1, t * 2.2) ** .7
            Y = np.linspace(-1, 1, 7 if far else 13); rings.append(np.array([(x1 - d, w * v, ROOF - .06 + (h + .06) * max(0., 1 - abs(v) ** 4.5) ** .6) for v in Y] + [(x1 - d, w * .98, 3.42), (x1 - d, -w * .98, 3.42)]))
        p.loft('ac', rings)
        a, b = x1 - L, x1 - L + box - .05; p.rbox('ac', a, b, -1.0, 1.0, 3.40, 3.885, r=.09, seg=1 if far else 3)
        if far: continue
        for sg in (-1, 1):
            p.face('holes', (a + .10, sg * 1.003, 3.57) if sg < 0 else (b - .10, sg * 1.003, 3.57), (-sg, 0, 0), (0, 0, 1), box - .25, .23, fit=True)
        with p.at((a + b) / 2, 0, 3.884): p.lathe('under', [(.36, 0), (.36, .012)], n=28); [p.ring('steel', (0, 0, .016), r, .005, axis='z', n=28, m=4) for r in (.12, .20, .28, .36)]
        for x in (x1 - 1.5, x1 - 3.0): p.box('steel', x - .012, x + .012, -.98, .98, 3.68, 3.70)
    if far: return
    for y in (-.62, .62): p.path('under', [(-4.7, y, 3.67), (-5.5, y, 3.69), (-9.3, y, 3.69)], .02, n=6)
    p.rbox('gear', -5.75, -5.25, -.45, .45, 3.62, 3.86, r=.03, seg=2); p.rbox('ac', -9.2, -8.75, -.35, .35, 3.62, 3.79, r=.03, seg=2)
    p.rbox('ac', 8.30, 8.52, -.10, .10, 3.60, 3.74, r=.03, seg=2)
    p.cyl('steel', 8.12, .45, 3.58, 3.86, .012, n=6); p.rbox('steel', 8.20, 8.55, -.55, -.42, 3.55, 3.70, r=.03, seg=2)


def underfloor(p, far):
    blocks = [(3.0, 4.9, .34, .95), (1.1, 2.8, .30, .95), (-.6, .8, .42, .95), (-2.7, -.9, .30, .95), (-4.6, -3.1, .38, .95)]
    for i, (a, b, z0, z1) in enumerate(blocks):
        for sg in (-1, 1):
            if i == 2 and sg > 0: continue
            p.rbox('gear_skin', a, b, *sorted((sg * 1.30, sg * .55)), z0 + .04 * (sg > 0), z1, r=.02, seg=1, mats={'+z': 'under', '-z': 'under'})
            if far: continue
            for k in range(3): p.box('under', a + .2 + k * (b - a - .4) / 2 - .02, a + .2 + k * (b - a - .4) / 2 + .02, *sorted((sg * 1.20, sg * 1.24)), z1 - .02, z1 + .05)
    if far: return
    for y, z in ((.95, .62), (.62, .62)):
        with p.at(-.55, y, z, roll=90): p.lathe('gear', [(.05, 0), (.12, .03), (.15, .09), (.15, 1.15), (.12, 1.21), (.05, 1.24)], n=18)
    for y in (-.40, .40): p.path('under', [(-5.2, y, .80), (5.2, y, .80)], .022, n=6)
    p.box('under', -5.2, 5.2, -.5, .5, .84, .96)


def seat(p, x, sg, way, fixed=False):
    """두 사람 자리. way 는 앉은 사람이 보는 쪽이다."""
    y0, y1 = sorted((sg * 1.33, sg * .40)); f = FLOOR; line = lambda P: [(x + way * u, z + f) for u, z in P]
    def slab(mat, P, a, b, skin=1.):
        c = np.mean(P, axis=0); R = [np.array([(c[0] + (q[0] - c[0]) * k, y, c[1] + (q[1] - c[1]) * k) for q in P]) for y, k in ((a, .93), (a + .02, 1), (b - .02, 1), (b, .93))]; p.loft(mat, R)
    back = [(-.16, .42), (-.31, 1.02), (-.30, 1.10), (-.25, 1.13), (-.19, 1.10), (-.05, .52), (-.06, .42)]
    slab('cloth', line(back), y0 + .02, y1 - .02); slab('cloth', line([(-.14, .30), (-.14, .43), (.24, .46), (.31, .43), (.32, .37), (.28, .31)]), y0 + .02, y1 - .02)
    for k in (.27, .73):
        m = y0 + (y1 - y0) * k; slab('cover', line([(-.300, .93), (-.322, 1.04), (-.31, 1.115), (-.25, 1.145), (-.18, 1.115), (-.150, .93)]), m - .15, m + .15)
    p.box('steel', x - .13 + .04 * way, x + .13 + .04 * way, y0 + .10, y1 - .10, f, f + .31)
    aisle = sg * .385; slab('arm', line([(-.10, .30), (-.13, .66), (.26, .63), (.30, .58), (.24, .30)]), *sorted((aisle - .02, aisle + .02)))
    h = f + 1.13; e = x - way * .26
    if fixed: # 문 쪽 칸막이와 그 위의 손잡이 봉
        w = x - way * .38; p.rbox('cloth', w - .025, w + .025, y0, y1, f + .33, f + 1.06, r=.012, seg=1); p.box('steel', w - .03, w + .03, y0, y1, f, f + .33)
        p.path('grip', [(w, y0 + .05, f + 1.04), (w, y0 + .05, f + 1.22), (w, y1 - .05, f + 1.22), (w, y1 - .05, f + 1.04)], .016, n=8, bend=.05, steps=4)
    else: p.path('grip', [(e, sg * .44, h - .10), (e, sg * .40, h + .05), (e, sg * .62, h + .05), (e, sg * .62, h - .02)], .012, n=6, bend=.04, steps=4)


def cabin(p):
    """객실. 사람은 태우지 않는다."""
    H = openings(); front = 7.80
    for sg in (-1, 1):
        wall(p, 'lining', -.10, H, REAR + .06, front, FLOOR - .02, sg, inner=True)
        sheet(p, 'lining', [[(x, sg * y, z) for x in (REAR + .06, front)] for y, z in ((1.34, SHOULDER), (1.12, 3.30), (.70, CEILING), (.42, CEILING))], (0, -sg, -.6))
        sheet(p, 'light', [[(x, sg * y, CEILING - .012) for x in (REAR + .3, front - .2)] for y in (.50, .62)], (0, 0, -1))
        p.path('steel', [(-9.0, sg * .52, 2.98), (7.4, sg * .52, 2.98)], .015, n=8)
        for x in np.arange(-9.0, 7.5, 2.05): p.seg('steel', (x, sg * .52, 2.98), (x, sg * .52, CEILING), .010, n=6)
        x = -8.8
        while x < 7.3: # 손잡이. 문 앞은 촘촘하다.
            near = min(abs(x - d) for d in DOORS) < 1.1; k = .06 * math.sin(x * 9 + sg)
            p.bar('strap', (x, sg * .52, 2.975), (x, sg * .52 + k * .4, 2.80), .020, .005)
            with p.at(x, sg * .52 + k * .5, 2.725, yaw=40 * math.sin(x * 5)): p.ring('grip', (0, 0, 0), .062, .011, axis='y', n=14, m=5)
            x += .30 if near else .52
        for c in BAYS:
            for x, way, fx in ((-1.42, 1, True), (-.42, 1, False), (.49, 1, False), (1.42, -1, True)): seat(p, c + x, sg, way, fx)
            # 짐 선반
            for k in range(4): p.seg('steel', (c - 1.95, sg * (1.02 + k * .085), 3.02 + k * .012), (c + 1.95, sg * (1.02 + k * .085), 3.02 + k * .012), .008, n=5)
            for x in (-1.95, 0, 1.95): p.bar('arm', (c + x, sg * 1.33, 3.06), (c + x, sg * .98, 3.01), .025, .05)
        # 뒤끝의 긴 의자
        a, b = -9.60, -7.85; p.rbox('cloth', a, b, *sorted((sg * 1.36, sg * .92)), FLOOR + .30, FLOOR + .44, r=.04, seg=2); p.rbox('cloth', a, b, *sorted((sg * 1.36, sg * 1.25)), FLOOR + .46, FLOOR + .83, r=.04, seg=2); p.box('steel', a, b, *sorted((sg * 1.36, sg * 1.02)), FLOOR, FLOOR + .30)
        p.path('grip', [(b + .04, sg * .95, FLOOR + .30), (b + .04, sg * .95, 2.2), (b + .04, sg * 1.30, 2.35)], .015, n=8, bend=.10)
    p.face('lining', (REAR + .06, .42, CEILING), (1, 0, 0), (0, -1, 0), front - REAR - .06, .84)
    p.face('floor', (REAR + .06, -1.40, FLOOR), (1, 0, 0), (0, 1, 0), 9.5 - REAR, 2.80)
    for x in (-5., -1.2, 2.6, 5.6): p.rbox('arm', x - .5, x + .5, -.24, .24, CEILING - .03, CEILING + .02, r=.01, seg=1)
    # 천장에 걸린 빈 광고지
    for i, x in enumerate((-5.6, -1.6, 1.7, 5.3)): p.box(('poster_a', 'poster_b')[i % 2], x - .002, x + .002, -.36, .36, 2.92, 3.30)
    # 뒤끝 벽의 문과 운전실 칸막이
    e = REAR + .06; p.box('lining', e - .02, e, -1.38, 1.38, FLOOR, 3.35); p.box('arm', e, e + .02, -.42, .42, FLOOR, 3.05); p.box('dark', e + .02, e + .024, -.25, .25, 1.85, 2.85)
    x = front
    for y0, y1, z0, z1 in ((-1.38, 1.38, FLOOR, 2.0), (-1.38, 1.38, 2.92, 3.36), (-1.38, -1.18, 2., 2.92), (-.46, -.32, 2., 2.92), (.32, .46, 2., 2.92), (1.18, 1.38, 2., 2.92)): p.box('lining', x - .02, x + .02, y0, y1, z0, z1)
    p.face('pane', (x, -1.18, 2.), (0, 1, 0), (0, 0, 1), 2.36, .92)
    # 운전대, 화면, 운전석
    p.rbox('console', 9.02, 9.42, -1.22, -.42, FLOOR, 1.98, r=.06, seg=2); p.rbox('console', 8.98, 9.36, .42, 1.22, FLOOR, 1.90, r=.06, seg=2)
    for y in (-1.02, -.70): p.bar('dark', (9.05, y, 1.99), (9.20, y, 2.17), .28, .03)
    p.rbox('console', 8.88, 9.02, -1.20, -.44, 1.70, 1.80, r=.03, seg=2)
    for y, h in ((-1.12, .15), (-.58, .12)): p.seg('steel', (8.95, y, 1.80), (8.95, y, 1.80 + h), .012, n=8); p.seg('rubber', (8.95, y - .05, 1.80 + h), (8.95, y + .05, 1.80 + h), .022, n=10)
    p.rbox('console', 8.24, 8.62, -1.04, -.62, 1.55, 1.65, r=.03, seg=2); p.rbox('console', 8.18, 8.28, -1.04, -.62, 1.66, 2.22, r=.03, seg=2); p.cyl('steel', 8.43, -.83, FLOOR, 1.55, .05, n=10)


def mats(p, far):
    p.mat('side_skin', '#ffffff', .36, .55, tex=side_skin()); p.mat('face_skin', '#ffffff', .30, .40, tex=face_skin())
    p.mat('mask', '#a9acae', .30, .45); p.mat('roof', '#ffffff', .55, .25, tex=paint('#aeb0ae', 9, 256, streak=.18, dirt=.1, edge=.0)); p.mat('ac', '#ffffff', .62, tex=paint('#d3d4cf', 12, 256, streak=.22, dirt=.1, edge=.03))
    p.mat('steel', '#b4b6b6', .32, .7); p.mat('dark', '#0f1517', .08); p.mat('tail_wall', '#9d9f9f', .5, .3); p.mat('bellows', '#3a3b3d', .9); p.mat('under', '#35363a', .85)
    p.mat('gear_skin', '#ffffff', .75, .1, tex=gear_skin())
    if far: return
    glow = lambda name, tone, em, rough=.7, **k: p.mat(name, tone, rough, emit=em, **k)
    p.mat('pane', '#0c1816', .05, alpha=.42); p.mat('cab_pane', '#0a1113', .05, alpha=.80); p.mat('rubber', '#1b1c1f', .7); p.mat('door', '#ffffff', .40, .5, tex=paint('#b4b6b5', 17, 128, streak=.08, dirt=.2, edge=.05))
    p.mat('sash', '#8f9293', .4, .5); p.mat('yellow', '#d8a81e', .6); p.mat('amber', '#c98a2c', .3); p.mat('red', '#8f2c24', .3); p.mat('skirt', '#ffffff', .45, .25, tex=paint('#a4a6a7', 23, 256, streak=.2, dirt=.8, edge=.05))
    p.mat('fin_pink', PINK, .5); p.mat('hood', '#5a5e6a', .4, .2); p.mat('lamp_bed', '#17171a', .12); p.mat('gear', '#8b8d8f', .55, .3); p.mat('holes', '#ffffff', .6, tex=mesh_plate())
    p.mat('sign_front', '#ffffff', .3, tex=led('普 通', 'Local'), emit='#c8c8c8', emit_tex=True); p.mat('sign_dest', '#ffffff', .3, tex=led('朝 霧', 'Asagiri'), emit='#c8c8c8', emit_tex=True)
    p.mat('sign_side', '#ffffff', .3, tex=led('普通 朝霧', '', w=768, h=128, back='#14161a'), emit='#a0a0a0', emit_tex=True)
    p.mat('plate', '#ffffff', .4, .4, tex=supersample((192, 64), lambda d, k: (d.rectangle([0, 0, 999, 999], fill=SILVER), d.text((12 * k, 8 * k), '朝 2-07', font=font(44 * k), fill='#3c3e42'))))
    # 객실은 등이 늘 켜져 있어 스스로 조금 밝다.
    glow('lining', '#dcdad3', '#3f3d39'); glow('floor', '#77757a', '#17171a'); glow('arm', '#a9aaa6', '#2a2a29'); glow('cover', '#ecebe4', '#454540', .9); glow('grip', '#dd9328', '#3d2407', .4); glow('strap', '#d8cfb6', '#35322a')
    glow('light', '#ffffff', '#fff6e4'); p.mat('cloth', '#ffffff', .95, tex=cloth(), emit='#404040', emit_tex=True); glow('poster_a', '#7fa3b4', '#1c262b'); glow('poster_b', '#d3a16d', '#33261a'); p.mat('console', '#4a5156', .7)


@prop('train_car', '은색 보통전철 한 칸. 길이 20 m, 폭 2.95 m, 레일 윗면이 바닥이다. 앞머리가 +x')
def _(p, far):
    mats(p, far); body(p, far); head(p, far); roof_gear(p, far); underfloor(p, far)
    if not far: cabin(p)


# ---------------------------------------------------------------- 따로 움직이는 것

def iron(p):
    p.mat('iron', '#ffffff', .8, .2, tex=paint('#5d5a57', 33, 256, rust=.5, streak=.3, dirt=.8, edge=.05)); p.mat('tread', '#a5a7a6', .28, .8); p.mat('rubber', '#1b1c1f', .75); p.mat('oil', '#403a35', .6, .3)


@prop('train_bogie', '전철 대차 틀. 바퀴는 train_wheels', far=False)
def _(p, far):
    iron(p)
    for sg in (-1, 1):
        y0, y1 = sorted((sg * .82, sg * 1.02)); m = (y0 + y1) / 2
        ring = lambda x, z, h: np.array([(x, y0, z - h / 2), (x, y1, z - h / 2), (x, y1, z + h / 2), (x, y0, z + h / 2)])
        p.loft('iron', [ring(x, z, h) for x, z, h in ((-1.42, .66, .12), (-1.05, .70, .18), (-.62, .62, .20), (-.35, .50, .22), (.35, .50, .22), (.62, .62, .20), (1.05, .70, .18), (1.42, .66, .12))])
        for x in (-1.05, 1.05):
            p.rbox('iron', x - .17, x + .17, m - .10, m + .10, .29, .57, r=.03, seg=2); p.seg('iron', (x, m + sg * .09, .43), (x, m + sg * .19, .43), .125, n=18); p.seg('oil', (x, m + sg * .19, .43), (x, m + sg * .205, .43), .08, n=14)
            for d in (-.25, .25): # 축 스프링
                for k in range(5): p.ring('oil', (x + d, m, .42 + k * .042), .062, .014, axis='z', n=14, m=5)
                p.rbox('iron', x + d - .08, x + d + .08, m - .08, m + .08, .36, .40, r=.01, seg=1)
            p.rbox('oil', x - np.sign(x) * .47 - .05, x - np.sign(x) * .47 + .05, *sorted((sg * .42, sg * .66)), .34, .62, r=.02, seg=1)
        with p.at(0, sg * .90, .62): p.lathe('rubber', [(.20, 0), (.27, .03), (.285, .09), (.27, .15), (.22, .18), (.275, .22), (.27, .28), (.20, .31)], n=22)
        p.seg('oil', (-.52, sg * 1.10, .52), (.30, sg * 1.10, .72), .035, n=10); p.rbox('iron', .28, .40, *sorted((sg * 1.02, sg * 1.16)), .62, .82, r=.01, seg=1)
    p.rbox('iron', -.24, .24, -.82, .82, .42, .62, r=.04, seg=2)
    for s in (-1, 1): p.seg('iron', (s * .52, -.36, .46), (s * .52, .36, .46), .24, n=18)


@prop('train_wheels', '전철 바퀴 한 축. 굴대 가운데가 원점, 지름 0.86 m', far=False)
def _(p, far):
    iron(p); p.seg('oil', (0, -.62, 0), (0, .62, 0), .075, n=14)
    for sg in (-1, 1):
        with p.at(0, sg * .4975, 0, pitch=-90 * sg):
            p.lathe('tread', [(.455, 0), (.455, .025), (.430, .035), (.427, .130), (.415, .137)], n=36, cap0=False, cap1=False)
            p.lathe('iron', [(.415, .137), (.350, .132), (.335, .085), (.150, .070), (.130, .150), (.075, .155)], n=36, cap0=False); p.lathe('iron', [(.455, 0), (.35, .004), (.33, .035), (.15, .035), (.10, .0)][::-1], n=36, cap0=False, cap1=False)
            for k in range(6): # 도는 것이 보이도록 구멍을 낸다.
                a = k * math.pi / 3
                with p.at(.24 * math.cos(a), .24 * math.sin(a), .0785): p.lathe('rubber', [(.034, 0), (.034, .003)], n=12, cap0=False)


@prop('train_panto', '집전 장치의 받침. 관절이 PIVOT 에 온다', far=False)
def _(p, far):
    iron(p); p.mat('china', '#d6d3c8', .3); p.mat('grey', '#6d7175', .5, .3)
    for x in (-.55, .55):
        for y in (-.42, .42):
            with p.at(x, y, -.19): p.lathe('china', [(.04, 0), (.065, .015), (.04, .03), (.065, .045), (.04, .06), (.065, .075), (.04, .09), (.04, .11)], n=14)
        p.bar('grey', (x, -.48, -.06), (x, .48, -.06), .06, .05)
    for y in (-.42, .42): p.bar('grey', (-.60, y, -.05), (.60, y, -.05), .05, .05)
    p.seg('grey', (0, -.30, 0), (0, .30, 0), .045, n=12); p.seg('grey', (.10, .22, -.02), (.52, .22, -.02), .05, n=12)


@prop('train_arm', '집전 장치의 팔 하나. 원점에서 +x 로 1.30 m', far=False)
def _(p, far):
    p.mat('grey', '#6d7175', .5, .3); p.path('grey', [(0, 0, 0), (ARM, 0, 0)], .030, n=10); p.path('grey', [(.06, .10, -.03), (ARM - .1, .05, -.03)], .010, n=6)
    for x in (0, ARM): p.seg('grey', (x, -.12, 0), (x, .12, 0), .032, n=10)


@prop('train_shoe', '집전 장치의 머리. 윗면이 전차선에 닿는다', far=False)
def _(p, far):
    p.mat('grey', '#6d7175', .5, .3); p.mat('carbon', '#2b2c2e', .6)
    for x in (-.16, .16):
        p.box('carbon', x - .025, x + .025, -.52, .52, -.022, 0); p.path('grey', [(x, -.86, -.20), (x, -.76, -.07), (x, -.54, -.035), (x, .54, -.035), (x, .76, -.07), (x, .86, -.20)], .015, n=8, bend=.12)
    for y in (-.34, .34): p.bar('grey', (-.17, y, -.05), (.17, y, -.05), .025, .025)
    p.seg('grey', (0, -.36, -.055), (0, .36, -.055), .02, n=8)


def lamps(p, spots):
    for name, s, z, r in spots:
        for sg in (-1, 1):
            q = face(sg * s, z, .010); n = face(sg * s, z, 1.) - face(sg * s, z, 0.); n /= np.linalg.norm(n); p.seg(name, q, q + n * .016, r, n=20)


@prop('train_head', '전철 전조등의 켜진 알', far=False)
def _(p, far):
    p.mat('white', '#ffffff', .3, emit='#fff3dc'); p.mat('warm', '#ffd9a0', .3, emit='#ffb14d'); lamps(p, (('white', .98, 1.475, .060), ('warm', .845, 1.435, .050)))


@prop('train_tail', '전철 후미등의 켜진 알', far=False)
def _(p, far):
    p.mat('tail', '#ff4a35', .3, emit='#ff2a18'); lamps(p, (('tail', 1.16, 1.535, .052),))
