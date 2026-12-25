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

REAR, JOIN = -9.72, 8.326         # 스테인리스 몸통의 뒤끝, 앞머리와 만나는 곳
LOW, SHOULDER, ROOF = .93, 3.15, 3.665
FLOOR, CEILING = 1.13, 3.40
DOORS = (-7., 0., 7.)
DOOR_Z = (1.10, 3.02)
WIN_Z = (1.95, 2.97)
PANE_Z = (1.87, 2.80)              # 문 유리
CREW = (8.49, 8.955, 1.05, 2.876)   # 승무원 문
BAYS = (-3.5, 3.5)
PIVOT = (-7.05, 3.845)            # 집전 장치 아래 관절
ARM = 1.30
SILVER, PINK, SLATE, METAL = '#b9b9b7', '#dc7a80', '#3f4248', '#9f9c97'

SIDE = np.array([(.80, 1.37), (.97, 1.395), (1.20, 1.437), (1.50, 1.468), (1.80, 1.475), (2.30, 1.475), (2.70, 1.466), (3.15, 1.440)])


def half(z): return float(np.interp(z, SIDE[:, 0], SIDE[:, 1]))


def arch(y):
    """지붕. 앞에서 찍은 두 사진의 윤곽에서 쟀다. 가운데는 완만하고 어깨에서 짧게 꺾인다."""
    t = min(abs(y) / 1.44, 1.); return SHOULDER + (ROOF - SHOULDER) * (1 - .388 * t * t) * (1 - t ** 11.28) ** .73


def low_arch(y):
    """객실 쪽 지붕. 운전실보다 어깨가 7 cm 쯤 낮다."""
    t = min(abs(y) / 1.44, 1.); return SHOULDER + (ROOF - SHOULDER) * (1 - .41 * t * t) * (1 - t ** 5) ** .75


def side(x, z, sg, off=0.): return (x, sg * (half(z) + off), z)


# ---------------------------------------------------------------- 앞얼굴
#
# 같은 앞머리를 찍은 사진 여섯 장에서 같은 점(유리 모서리, 문틀, 전조등, 덮개)을 찍어 사진마다 카메라 자리를 풀고,
# 그 점들의 3차원 자리를 구해 옮긴 값이다. 앞유리는 곧게 서 있고 지붕 끝만 비스듬히 꺾인다.

def _plan():
    """위에서 본 앞면. 거의 평평하다가 옆 모서리에서 돌아 옆벽과 나란해진다."""
    y = np.sin(np.linspace(0, math.pi / 2, 1200)) ** .8 * 1.475; t = np.clip((y - 1.245) / .23, 0, 1)
    return np.stack([9.757 - .092 * y * y - .48 * (1 - (1 - t ** 1.7) ** (1 / 1.7)), y], 1)


_P = _plan(); _S = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(_P, axis=0), axis=1))])
_N = np.stack([np.gradient(_P[:, 1], _S), -np.gradient(_P[:, 0], _S)], 1); _N /= np.linalg.norm(_N, axis=1)[:, None]
SPAN, END = float(_S[-1]), float(_P[-1, 0])
by_y = lambda y: math.copysign(float(np.interp(abs(y), _P[:, 1], _S)), y)
by_x = lambda x: float(np.interp(-x, -_P[:, 0], _S))
_LIP = [(by_y(y), z) for y, z in ((0, 3.512), (.18, 3.502), (.47, 3.483), (.72, 3.462), (.94, 3.431), (1.10, 3.398), (1.20, 3.368), (1.29, 3.338), (1.35, 3.300))] + [(by_x(9.26), 3.215), (by_x(9.17), 3.170), (SPAN, SHOULDER)]
_REC = ((.98, .135), (1.05, .110), (1.116, .090), (1.20, .072), (1.30, .055), (1.475, .034), (1.60, .018), (1.80, 0.))   # 전조등 아래가 턱 뒤로 들어간 깊이
_ARC = [(arch(y), y) for y in np.linspace(1.44, 0, 200)]
PILLAR, DOOR, DENT = .482, .3385, .03   # 가운데 기둥과 문의 반폭, 문이 틀보다 들어간 깊이
SILL, LINTEL = 1.093, 2.972
PANE = (.265, 1.775, 2.80)        # 가운데 문의 창: 반폭, 아래, 위
MOUTH = .35                       # 연결기가 드나드는 턱의 반폭
GLASS_LOW, GLASS_TOP = 2.062, 3.10
_RIM = [(z, by_x(x)) for z, x in ((2.062, 9.575), (2.107, 9.461), (2.207, 9.364), (2.332, 9.287), (2.506, 9.226), (2.679, 9.210), (2.924, 9.206), (3.10, 9.212))]
_TOP = [(t, by_x(x)) for t, x in ((0, 9.212), (.25, 9.222), (.5, 9.240), (.75, 9.270), (1., 9.330))]   # 유리 위 바깥 모서리
table = lambda T, v: float(np.interp(v, [q[0] for q in T], [q[1] for q in T]))
lip = lambda s: table(_LIP, abs(s))


def plan(s):
    s, c = abs(s), 1 if s >= 0 else -1; g = lambda A, k: float(np.interp(s, _S, A[:, k])); return np.array((g(_P, 0), c * g(_P, 1))), np.array((g(_N, 0), c * g(_N, 1)))


def face(s, z, off=0., back=0.):
    """얼굴 면을 따라 잰 옆거리 s 와 높이 z 의 자리. off 만큼 바깥으로 띄운다. back 은 지붕 끝에서 안으로 들어간 거리다."""
    q, n = plan(s)
    if back > 0:
        t = min(max((abs(s) - .75) / (SPAN - .75), 0), 1); q = q + n * (.020 * n[0]) - np.array((1 - t * t, math.copysign((abs(q[1]) / 1.475) ** 4, s))) * back; q[1] = np.clip(q[1], -1.44, 1.44); a, b = arch(q[1]), lip(s) + (.95 + .9 * t * t) * back; return np.array((*q, (a + b - math.sqrt((a - b) ** 2 + .0003)) / 2 if b > a - .1 else b))
    t = min(max((abs(q[1]) - .7) / .65, 0), 1); q[1] *= 1 - (1 - half(min(z, SHOULDER)) / 1.475) * t * t * (3 - 2 * t)
    if z > SHOULDER: h = float(np.interp(z, [v[0] for v in _ARC], [v[1] for v in _ARC])); q[1] = np.clip(q[1], -h, h)
    r = -table(_REC, z) * n[0] * min(max((abs(s) - PILLAR) / .018, 0), 1)
    if abs(s) < DOOR and SILL < z < LINTEL: r -= DENT
    r += .022 * n[0] * min(max((z - 2.4) / 1.1, 0), 1) ** 1.5
    return np.array((*(q + n * (off + r)), z))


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


def grain(w=512, h=512):
    """스테인리스의 가로 결과 판의 옅은 울렁임. 요철 그림이다."""
    rng = np.random.default_rng(41); y = rng.random((h, 1)) + .5 * np.asarray(Image.fromarray((rng.random((h, 24)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), float) / 255
    n = np.asarray(Image.fromarray((rng.random((5, 40)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), float) / 255
    dx, dy = np.gradient(n, axis=1) * 1.3, (y - y.mean()) * .055 + np.gradient(n, axis=0) * 1.3; q = np.stack([-dx, dy, np.ones((h, w))], 2); q /= np.linalg.norm(q, axis=2, keepdims=True)
    return Image.fromarray(((q * .5 + .5) * 255).astype(np.uint8))


def film(w=1024, h=683):
    """앞유리에 앉은 먼지. 와이퍼가 닦은 자리는 맑고, 가장자리와 아래로 빗물 자국이 남는다."""
    rng = np.random.default_rng(17); S, Zz = np.meshgrid((np.linspace(0, 1, w) * 2 - 1) * SPAN, 3.75 - np.linspace(0, 1, h) * 3.); dust = np.full((h, w), .30)
    wiped = np.zeros((h, w))
    for s, r in ((.60, .80), (.84, .80), (-.84, .80)): wiped = np.maximum(wiped, np.clip((r - np.hypot(S - s, Zz - 1.92)) / .02, 0, 1))
    dust = dust * (1 - .85 * wiped) * (.5 + noise(w, h, 60, rng)) + .16 * soft_columns(w, h, 160, rng) * (1 - .7 * wiped) + .25 * np.exp(-np.clip(Zz - GLASS_LOW, 0, 9) * 14); dust = np.clip(dust, 0, .5)[..., None]
    c = np.array([10., 17, 19]) * (1 - dust) + np.array([126., 120, 108]) * dust; return Image.fromarray(np.concatenate([c, 205 + 40 * dust], 2).clip(0, 255).astype(np.uint8), 'RGBA')


def side_skin():
    W, H = 2048, 1024; X = lambda x: (x - REAR) / (JOIN - REAR) * W; Z = lambda z: (SHOULDER - z) / (SHOULDER - LOW) * H
    im = Image.new('RGB', (W, H), SILVER); d = ImageDraw.Draw(im)
    a = np.asarray(im, float); rng = np.random.default_rng(3); a = a * (1 + .035 * (rng.random((H, 1)) - .5) + .02 * (rng.random((H, W)) - .5))[..., None]
    im = Image.fromarray(a.clip(0, 255).astype(np.uint8)); d = ImageDraw.Draw(im)
    # 창과 문 사이의 짙은 판. 창 밑의 가는 띠는 노랑에서 분홍으로 내려간다.
    for c in BAYS:
        for a, b in ((-2.78, -1.98), (1.98, 2.78)): d.rectangle([X(c + a), Z(2.95), X(c + b), Z(1.96)], fill='#54555a')
    for i, tint in enumerate(('#dcae2c', '#dcae2c', '#d99a3e', '#d98a55', '#d97f6c', '#d97a78', '#d97a80', '#d98a90')): z = 1.84 - i * .049; d.rectangle([X(-7.72), Z(z + .010), W, Z(z - .008)], fill=tint)
    for x in [REAR + .01] + [q + s for q in DOORS for s in (-.72, .72)]: d.line([(X(x), 0), (X(x), H)], fill='#8b8d8d', width=2)
    for z in (1.13, 3.06): d.line([(0, Z(z)), (W, Z(z))], fill='#979999', width=2)
    for c in BAYS:
        for x in (c - 1.2, c + 1.4): d.rectangle([X(x), Z(1.40), X(x + .42), Z(1.22)], outline='#8f9191', width=2)
    return shade(im, 11)


def band_skin():
    """앞쪽 분홍 띠. 위에 네 색 줄과 검은 판이 있다. 둥근 무늬는 뜻이 없다."""
    W, H = 512, 1690; Z = lambda z: (SHOULDER - z) / (SHOULDER - LOW) * H

    def go(d, k):
        d.rectangle([0, 0, W * k, H * k], fill=PINK)
        for z0, z1, c in ((2.61, 2.67, '#f3ead0'), (2.54, 2.61, '#e9bd35'), (2.475, 2.54, '#e2923d'), (2.40, 2.475, '#c96a35'), (2.10, 2.40, '#1d1f25')): d.rectangle([0, Z(z1) * k, W * k, Z(z0) * k], fill=c)
        c = (W * .5 * k, Z(2.25) * k); d.ellipse([c[0] - 62 * k, c[1] - 62 * k, c[0] + 62 * k, c[1] + 62 * k], outline='#d9d6cc', width=9 * k)
        d.line([(0, Z(1.72) * k), (W * k, Z(1.72) * k)], fill='#9c5258', width=3 * k)
        for x in (0, W - 5): d.rectangle([x * k, 0, (x + 5) * k, H * k], fill='#6e6f70')
    return supersample((W, H), go, 2)


def digits():
    return supersample((256, 96), lambda d, k: (d.rectangle([0, 0, 999, 999], fill='#74787b'), d.text((52 * k, 8 * k), '207', font=font(80 * k), fill='#f2f2ee')))


def face_skin():
    W, H = 1536, 1024; X = lambda s: (s / SPAN + 1) / 2 * W; Z = lambda z: (3.75 - z) / 3. * H

    def go(d, k):
        q = lambda s, z: (X(s) * k, Z(z) * k); r = lambda s0, s1, z0, z1, c: d.rectangle([*q(s0, z1), *q(s1, z0)], fill=c)
        r(-SPAN, SPAN, .75, 3.75, METAL)
        edge = [(by_y(y), z) for y, z in ((0, 1.522), (.30, 1.548), (.48, 1.597), (.65, 1.672), (.92, 1.805), (1.18, 1.940), (1.33, 2.040))]; S = np.linspace(-edge[-1][0], edge[-1][0], 80)
        d.polygon([q(s, table(edge, abs(s))) for s in S], fill=PINK)
        r(-_RIM[0][1], _RIM[0][1], 2.040, 2.09, SLATE); r(-PILLAR, PILLAR, 2.040, 3.55, SLATE)
        for s in (-1, 1):
            r(*sorted((s * .336, s * .348)), 1.09, 2.975, '#2c2e34'); r(*sorted((s * .478, s * .490)), .80, 3.55, '#3a3c40')
            for z in (1.16, 1.99, 2.76): r(*sorted((s * .405, s * .435)), z, z + .075, '#1f2126')
        r(-.345, .345, 2.966, 2.980, '#2c2e34'); r(-.345, .345, 1.085, 1.098, '#2c2e34'); r(-.478, .478, 3.030, 3.038, '#2c2e34'); r(-.337, .337, 3.083, 3.490, '#17191e')
    return shade(supersample((W, H), go, 2), 21, .04, .3)


def led(text, small, size=.54, tint='#f3f4ef', back='#101318', w=512, h=256):
    def go(d, k):
        d.rectangle([0, 0, w * k, h * k], fill=back)
        for t, big, y, c in ((text, size, .40, tint), (small, .17, .84, '#dcdcd4')):
            f = font(h * big * k); b = d.textbbox((0, 0), t, font=f); d.text((w * k / 2 - (b[0] + b[2]) / 2, h * k * y - (b[1] + b[3]) / 2), t, font=f, fill=c)
    im = np.asarray(supersample((w, h), go), float); g = np.ones((h, w)); g[::5] = .55; g[:, ::5] = .55; base = np.array([int(back[i:i + 2], 16) for i in (1, 3, 5)], float)
    return Image.fromarray((base + (im - base) * g[..., None]).clip(0, 255).astype(np.uint8))


def lamp_skin():
    """전조등 유리. 안쪽은 어둡고 바깥쪽 후미등 자리만 붉다. 가로 0 이 가장 바깥이다."""
    w, h = 256, 128; x = np.linspace(0, 1, w)[None, :, None]; t = np.clip((.46 - x) / .10, 0, 1); a = np.array([34., 32, 34]) * (1 - t) + np.array([104., 20, 20]) * t
    a = np.repeat(a, h, 0) * (.8 + .35 * (np.arange(w) % 9 < 1)[None, :, None]) * (1.25 - .5 * np.linspace(0, 1, h)[:, None, None]); return Image.fromarray(a.clip(0, 255).astype(np.uint8))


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
    im = Image.new('RGB', (512, 256), '#77797a'); d = ImageDraw.Draw(im)
    for i in range(4):
        x = i * 128; d.rectangle([x + 4, 6, x + 123, 249], outline='#626463', width=3); d.rectangle([x + 14, 18, x + 113, 150], outline='#747675', width=2)
        for k in ((x + 20, 26), (x + 106, 26), (x + 20, 142), (x + 106, 142)): d.ellipse([k[0] - 4, k[1] - 4, k[0] + 4, k[1] + 4], fill='#55575a')
        if i % 2:
            for j in range(8): d.rectangle([x + 22, 164 + j * 9, x + 105, 168 + j * 9], fill='#4b4d4d')
        else: d.rectangle([x + 40, 176, x + 86, 206], fill='#c9c7bd', outline='#5b5d5d')
    return shade(im, 14, .35, .9)


CHIN = [(9.722, .35), (9.713, .48), (9.690, .75), (9.625, 1.10), (9.515, 1.315), (9.39, 1.368), (9.25, 1.390), (9.10, 1.394), (8.99, 1.390)]   # 턱의 위에서 본 선
CREASE = 3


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
        frame(p, 'steel', lambda u, z: side(u, z, sg, .012), (0, sg, 0), (x - .65, x + .65, *DOOR_Z), .09, .060)
        for u in (-1, 1): corner(p, 'steel', lambda a_, z: side(a_, z, sg, .010), (0, sg, 0), (x + u * .65, DOOR_Z[1]), -u, -1, .09)
    for s in (-1, 1):
        a, b = sorted((x + s * .006, x + s * .65)); m = (a + b) / 2; w = (m - .245, m + .245, *PANE_Z)
        if far: pane(p, 'steel', a, b, *DOOR_Z, sg, -.03); pane(p, 'dark', *w, sg, -.024); continue
        for off, mat, inner in ((-.040, 'side_skin', False), (-.075, 'lining', True)):
            X = [a, w[0], w[1], b]; Z = [DOOR_Z[0], 1.2, 1.5, w[2], 2.3, 2.7, w[3], DOOR_Z[1]]
            sheet(p, mat, [[side(u, z, sg, off) for u in X] for z in Z], (0, -sg if inner else sg, 0), None if inner else [((u - REAR) / (JOIN - REAR), (SHOULDER - z) / (SHOULDER - LOW)) for z in Z for u in X], lambda j, i: i == 1 and 2 < j < 6)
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
                for s in (-1, 1): pane(p, 'dark', x + s * .325 - .25, x + s * .325 + .25, *PANE_Z, sg, .006)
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
    sheet(p, 'roof', [[(x, y, low_arch(y)) for y in Y] for x in (REAR, JOIN - .10)], (0, 0, 1)); sheet(p, 'mask', [[(JOIN - .10, y, low_arch(y)) for y in Y], [(JOIN, y, arch(y)) for y in Y]], (0, 0, 1))
    Z = [LOW, 1.2, 1.5, 1.77, 1.8, 2.3, 2.7, 2.99, SHOULDER]
    for sg in (-1, 1):
        sheet(p, 'band_skin', [[side(x, z, sg, .003) for x in (7.725, JOIN)] for z in Z], (0, sg, 0), [(u, (SHOULDER - z) / (SHOULDER - LOW)) for z in Z for u in (0, 1)])
        for zs in (Z[:4], Z[-2:]): sheet(p, 'band', [[side(x, z, sg, .003) for x in (REAR, -8.52)] for z in zs], (0, sg, 0))
    for a, b in ((7.725, JOIN), (REAR, -8.52)):
        for sg in (-1, 1): sheet(p, 'band', [[(x, sg * y, h(y) + .004) for y in (1.439, 1.425, 1.39, 1.31, 1.18)] for x, h in (((a, low_arch), (b - .10, low_arch), (b, arch)) if a > 0 else ((a, low_arch), (b, low_arch)))], (0, sg, 1))
    # 뒤끝 벽과 통로 덮개
    R = [(sg * half(z), z) for sg, zs in ((-1, SIDE[1:, 0]), ) for z in zs] + [(y, low_arch(y)) for y in Y[1:-1]] + [(half(z), z) for z in SIDE[1:, 0][::-1]]
    p.add('tail_wall', [(REAR, 0, 2.)] + [(REAR, y, z) for y, z in R], [v for i in range(len(R)) for v in (0, i + 1, (i + 1) % len(R) + 1)][::-1], [(.5, .5)] * (len(R) + 1))
    p.box('steel', REAR + .001, JOIN, -1.36, 1.36, LOW - .02, LOW + .03)
    for i in range(1 if far else 6):
        g = .02 * (i % 2); p.rbox('bellows', *((-10.0, REAR) if far else (REAR - .05 * (i + 1), REAR - .05 * i)), -.50 - g, .50 + g, 1.02 - g, 3.18 + g, r=.03, seg=1)
    if not far:
        for sg in (-1, 1): # 칸 사이로 떨어지지 않게 막는 고무판
            p.rbox('rubber', REAR - .20, REAR, *sorted((sg * 1.36, sg * 1.42)), 1.05, 2.70, r=.015, seg=2)
            p.path('steel', [(REAR - .005, sg * 1.18, 1.2), (REAR - .06, sg * 1.18, 1.25), (REAR - .06, sg * 1.18, 2.7), (REAR - .005, sg * 1.18, 2.75)], .013, n=6)


def head(p, far):
    """앞머리. 얼굴을 세로 줄과 가로 줄로 나누고, 유리 둘레에 줄을 맞춘다."""
    inner = [0, PANE[0], .335, .342, PILLAR, .50] if far else [0, .13, PANE[0], .335, .342, .41, PILLAR, .50]; k = len(inner) - 1
    A = np.linspace(0, 1, 5 if far else 17)[1:] ** .8; O = np.linspace(0, 1, 3 if far else 6)[1:]
    Z = [.98, 1.09, 1.35, 1.6, PANE[1], 2.04, GLASS_LOW, 2.107, 2.332, 2.679, PANE[2], GLASS_TOP] if far else [.98, 1.02, 1.05, 1.09, 1.096, 1.16, 1.24, 1.35, 1.475, 1.6, 1.7, PANE[1], 1.9, 2.04, GLASS_LOW, 2.083, 2.107, 2.15, 2.207, 2.27, 2.332, 2.42, 2.506, 2.679, PANE[2], 2.924, 2.969, 2.975, GLASS_TOP]
    T = [.5, 1.] if far else [.25, .5, .75, .9, 1.]; rows = [(z, None) for z in Z] + [(None, t) for t in T]; G, UV, SS, FLAT = [], [], [], []
    for z, t in rows:
        g = table(_TOP, t) if t else table(_RIM, max(z, GLASS_LOW)); h = inner + list(.50 + (g - .50) * A) + list(g + (SPAN - g) * O); S = [-v for v in h[:0:-1]] + h
        level = lambda s: z if t is None else GLASS_TOP + t * (lip(s) - GLASS_TOP); G.append([face(s, level(s)) for s in S]); UV += [((s / SPAN + 1) / 2, (3.75 - level(s)) / 3.) for s in S]; SS.append(S); FLAT.append([(s, level(s)) for s in S])
    n = len(SS[0]); mid = n // 2; g1 = k + len(A); low = Z.index(GLASS_LOW); w0, w1, wk = Z.index(PANE[1]), Z.index(PANE[2]), inner.index(PANE[0])
    def shut(j, i): c = i - mid if i >= mid else mid - 1 - i; return (j >= low and k <= c < g1) or (w0 <= j < w1 and c < wk)
    gap = lambda j, i: rows[j + 1][0] is not None and rows[j + 1][0] <= 1.02 and abs(SS[j][i] + SS[j][i + 1]) / 2 < PILLAR
    sheet(p, 'face_skin', G, (1, 0, 0), UV, lambda j, i: shut(j, i) or gap(j, i))
    sheet(p, 'dark' if far else 'cab_pane', [[face(s, z, -.010) for s, z in r] for r in FLAT], (1, 0, 0), UV, lambda j, i: not shut(j, i))
    # 지붕 끝: 유리 위에서 비스듬히 꺾여 올라가 지붕에 닿는다. 옆은 옆벽까지 잇는다.
    B = [0, .10, .17, .30] if far else [0, .012, .05, .09, .125, .15, .175, .20, .24, .30]; C = [G[-1]] + [[face(s, 0, back=d) for s in SS[-1]] for d in B[1:]]
    sheet(p, 'mask', C, (.5, 0, 1)); sheet(p, 'mask', [[(JOIN, q[1], arch(q[1])) for q in C[-1]], C[-1]], (0, 0, 1))
    for sg, i in ((-1, 0), (1, n - 1)):
        low_ = side(END, LOW, sg); W = [low_] + [r[i] for r in G] + [r[i] for r in C[1:]]; sheet(p, 'mask', [[(JOIN, q[1], q[2]) for q in W], [(8.75, q[1], q[2]) for q in W], W][::-1], (0, sg, .2), [(u, (3.7 - q[2]) / 2.8) for u in (1, .5, 0) for q in W])
    if far:
        for sg in (-1, 1): sheet(p, 'mask', [[(x, sg * y, z) for x, y in CHIN] for z in (.84, .985)], (1, sg, 0))
        return
    for sg in (-1, 1):
        # 유리를 두른 짙은 테
        rim = [(.505, GLASS_LOW)] + [(.505 + (_RIM[0][1] - .505) * v, GLASS_LOW) for v in np.linspace(0, 1, 9)[1:]] + [(table(_RIM, z), z) for z in Z[low + 1:]] + [(table(_TOP, t), GLASS_TOP + t * (lip(table(_TOP, t)) - GLASS_TOP)) for t in T]
        rim += [(v, lip(v)) for v in np.linspace(_TOP[-1][1], .505, 14)[1:]]; Q = np.array(rim); D = np.roll(Q, -1, 0) - np.roll(Q, 1, 0); M = np.stack([-D[:, 1], D[:, 0]], 1); M /= np.linalg.norm(M, axis=1)[:, None]
        put = lambda q, o: face(sg * q[0], q[1], o); ring = lambda d: Q + M * d
        for mat, a, b, o in (('frame', 0., .028, .003), ('black', .028, .062, -.006)): sheet(p, mat, [[put(q, o) for q in list(ring(a)) + [ring(a)[0]]], [put(q, o) for q in list(ring(b)) + [ring(b)[0]]]], (1, 0, 0))
        p.path('rubber', [put(q, .003) for q in Q[1:]], .006, n=5)
        # 턱. 윗면이 선반처럼 튀어나오고, 앞면은 바깥 모서리에서 한 번 각지게 꺾인다.
        inn = lambda z: [np.array((float(np.interp(y, _P[:, 1], _P[:, 0])) - .15, sg * y, z)) if x > 9.3 else np.array((x, sg * (y - .06), z)) for x, y in CHIN]
        row = lambda z, d: [np.array((x - d, sg * (y - d * .5), z)) for x, y in CHIN]
        for q0, q1 in ((0, CREASE + 1), (CREASE, len(CHIN))): # 꺾이는 모서리에서 나눠 음영도 각지게 둔다
            for a, b, o in ((inn(.99), row(.985, .012), (0, 0, 1)), (row(.985, .012), row(.972, 0), (1, sg * .3, .5)), (row(.972, 0), row(.852, 0), (1, sg * .3, 0)), (row(.852, 0), row(.84, .012), (1, sg * .3, -.5)), (row(.84, .012), inn(.84), (0, 0, -1))): sheet(p, 'mask', [a[q0:q1], b[q0:q1]], o)
        x, y = CHIN[0]; p.box('mask', x - .16, x, *sorted((sg * y, sg * (y + .010))), .842, .984)
        # 전조등: 검은 바탕 위의 둥근 등 둘. 켜지는 알은 따로 만든다.
        leaf = [(1.190, 1.590), (1.172, 1.625), (1.055, 1.621), (.885, 1.603), (.770, 1.558), (.690, 1.488), (.630, 1.405), (.645, 1.364), (.730, 1.367), (.893, 1.407), (1.057, 1.450), (1.120, 1.484), (1.172, 1.540)]
        n_ = 45; m = len(leaf); ring_ = [] # 바깥이 높고 안쪽이 처진 잎 모양
        for i_ in range(n_):
            u = i_ * m / n_; i = int(u); t = u - i; a_, b_, c_, d_ = (np.array(leaf[(i + o) % m]) for o in (-1, 0, 1, 2))
            v = .5 * (2 * b_ + (c_ - a_) * t + (2 * a_ - 5 * b_ + 4 * c_ - d_) * t * t + (3 * b_ - a_ - 3 * c_ + d_) * t ** 3); ring_.append((by_y(sg * v[0]), v[1]))
        mid_ = (by_y(sg * .92), 1.50); sheet(p, 'lamp_bed', [[face(*mid_, .012)] * (n_ + 1)] + [[face(mid_[0] + (q[0] - mid_[0]) * f_, mid_[1] + (q[1] - mid_[1]) * f_, .008) for q in ring_ + ring_[:1]] for f_ in (.5, 1.)], (1, 0, 0), [((1.20 - abs(mid_[0] + (q[0] - mid_[0]) * f_)) / .58, (1.63 - mid_[1] - (q[1] - mid_[1]) * f_) / .27) for f_ in (0., .5, 1.) for q in ring_ + ring_[:1]])
        for y_, z_, r_ in ((.855, 1.505, .064), (.735, 1.443, .058)): p.path('chrome', [face(by_y(sg * (y_ + r_ * math.cos(a))), z_ + r_ * math.sin(a), .014) for a in np.linspace(0, 2 * math.pi, 21)], .007, n=5)
        p.path('rubber', [face(*q, .006) for q in ring_ + ring_[:1]], .010, n=5, bend=.004, steps=2)
        # 와이퍼
        for s, tip in (((.60, .50), (.84, .64)) if sg > 0 else ((.84, .63),)):
            low_ = 1.79 if sg > 0 else 1.89; foot = face(sg * s, low_, .035); p.seg('rubber', face(sg * s, low_, 0), foot, .030, n=10); p.seg('rubber', foot, face(sg * (s - .07), low_ + .01, .035), .018, n=8)
            for o in (0, .035): p.path('rubber', [foot, face(sg * (tip + .03 + o), 2.35, .06), face(sg * (tip + o), 2.52, .035)], .007, n=5, bend=.05)
            p.bar('rubber', face(sg * (tip + .05), 2.20, .022), face(sg * (tip - .01), 2.74, .022), .016, .02)
        p.path('steel', [face(sg * s, 1.775, o) for s, o in ((.60, 0), (.60, .03), (.75, .03), (.75, 0))], .008, n=6)
        # 모서리에 세운 검은 고무 막이. 두 편성을 이을 때 틈을 가린다.
        by = 1.375 # 앞선은 위아래로 갈수록 뒤로 휘고, 밑은 차체를 따라 안으로 든다
        put = lambda u, z, w: (9.420 + .022 * max(0., z - 1.7) + u * (1 - .22 * max(0., (1.72 - z) / .47) ** 2 - .16 * max(0., (z - 1.95) / .38) ** 2), sg * (by + w * 1.12 - .055 * max(0., (1.70 - z) / .45) ** 2 - .035 * max(0., (z - 2.0) / .33) ** 2), z)
        def ring_(u0, u1, z0, z1, q): return rounded(u0, u1, z0, z1, q)
        O = ring_(0, .41, 1.25, 2.33, .075); I = ring_(.025, .385, 1.275, 2.305, .06); mid_ = (.205, 1.79)
        sheet(p, 'rubber', [[put(*q, .10) for q in I + I[:1]], [put(*q, .075) for q in O + O[:1]]], (0, sg, 0))
        for q, v in zip(O, O[1:] + O[:1]): # 둘레는 조각마다 바깥을 정한다
            m = ((q[0] + v[0]) / 2 - mid_[0], (q[1] + v[1]) / 2 - mid_[1]); m = (np.sign(m[0]) * (abs(m[0]) > .16), 0, np.sign(m[1]) * (abs(m[1]) > .49)); sheet(p, 'rubber', [[put(*q, w), put(*v, w)] for w in (.075, 0.)], m)
        for w, o in ((.10, sg), (0., -sg)): sheet(p, 'rubber', [[put(*mid_, w)] * (len(I) + 1), [put(*q, w) for q in (I if w else O) + (I if w else O)[:1]]], (0, o, 0))
        L_ = [(.002 if 1.32 < z < 2.26 else .002 + .055 * (1 - math.sqrt(max(0., 1 - (max(1.32 - z, z - 2.26) / .06) ** 2))), z) for z in (1.262, 1.275, 1.295, 1.32, 1.45, 1.6, 1.75, 2.0, 2.15, 2.26, 2.285, 2.305, 2.318)]
        sheet(p, 'fin_pink', [[put(a_ - .008, z, .010), put(a_ - .008, z, .080), put(a_ + .025, z, .106), put(.245, z, .1035)] for a_, z in L_], (0, sg, 0))
        p.rbox('rubber', 9.46, 9.66, *sorted((sg * 1.235, sg * (by + .01))), 1.57, 1.91, r=.03, seg=2)
        # 승무원 문
        a, b, z0, z1 = CREW; on = lambda u, z: side(u, z, sg, .004)
        frame(p, 'rubber', on, (0, sg, 0), CREW, .05, .022); frame(p, 'mask', lambda u, z: side(u, z, sg, .012), (0, sg, 0), (a - .022, b + .022, z0, z1 + .022), .06, .018)
        w = (a + .066, b - .055, 1.957, 2.762); pane(p, 'dark', *w, sg, .004); frame(p, 'steel', lambda u, z: side(u, z, sg, .007), (0, sg, 0), w, .03, .022)
        for x in (a - .055, b + .065): # 홈 속에 세운 손잡이
            pane(p, 'rubber', x - .026, x + .026, 1.14, 2.42, sg, .004); p.path('steel', [side(x, 1.17, sg, 0), side(x, 1.20, sg, .022), side(x, 2.36, sg, .022), side(x, 2.40, sg, 0)], .013, n=8, bend=.02)
        for z in (1.46, 1.785):
            p.rbox('steel', a + .010, a + .055, *sorted((sg * half(z), sg * (half(z) + .010))), z - .07, z + .07, r=.006, seg=1); p.path('steel', [side(a + .032, z + .02, sg, .008), side(a + .032, z + .02, sg, .045), side(a + .15, z + .02, sg, .045)], .010, n=8, bend=.015)
        frame(p, 'rubber', on, (0, sg, 0), (b - .10, b + .05, 2.96, 3.06), .035, .004)
        # 배장기 판
        P = [(9.700, .455), (9.692, .585), (9.682, .70), (9.668, .85), (9.648, .98), (9.622, 1.075), (9.555, 1.19), (9.480, 1.262), (9.36, 1.305), (9.20, 1.325), (9.02, 1.33), (8.70, 1.33), (8.30, 1.33)]
        foot = P[:5] + [(9.605, 1.062), (9.530, 1.085), (9.450, 1.095), (9.33, 1.10), (9.18, 1.10), (9.00, 1.10), (8.82, 1.10), (8.62, 1.10)]
        knee = P[:11] + [(8.75, 1.33), (8.46, 1.33)]
        def plate(rows_): # 두께가 있는 판 한 장. rows_ 는 (점들, 높이) 를 아래에서 위로 적은 것이다.
            put_ = lambda Q, z, d: [(x - d, sg * (y - d * .6), z) for x, y in Q]; n = len(rows_[0][0])
            uv = [((y + 9.6 - x) / 2.2, (.83 - z) / .71) for Q, z in rows_ for x, y in Q]
            for d, mat, o in ((0, 'skirt', 1), (.03, 'under', -1)):
                for k in range(len(rows_) - 1): sheet(p, mat, [put_(*rows_[k], d), put_(*rows_[k + 1], d)], (o, o * sg, 0), uv[k * n:(k + 2) * n])
            for k, o in ((0, -1), (-1, 1)): sheet(p, 'skirt', [put_(*rows_[k], 0), put_(*rows_[k], .03)], (0, 0, o))
            for k, o in ((0, (0, -sg, 0)), (-1, (-1, 0, 0))): sheet(p, 'skirt', [[put_(Q, z, d)[k] for Q, z in rows_] for d in (0, .03)], o)
        plate([(foot[:2], .087), (P[:2], .413)]); plate([(foot[1:], .087), (knee[1:], .39), (P[1:], .82)])
        for q in ([(8.54, .775), (8.885, .790), (8.890, .672), (8.63, .645)], [(8.60, .600), (8.890, .590), (8.890, .355), (8.675, .365)]): # 발판이 보이는 구멍
            sheet(p, 'under', [[(x, sg * 1.333, z) for x, z in q[:2]], [(x, sg * 1.333, z) for x, z in (q[3], q[2])]], (0, sg, 0)); frame(p, 'steel', lambda u, z: (u, sg * 1.334, z), (0, sg, 0), (8.70, 8.875, .372, .574), .01, .008) if q[0][1] < .7 else p.bar('steel', (8.62, sg * 1.332, .70), (8.88, sg * 1.332, .715), .012, .016)
        frame(p, 'under', lambda u, z: (u, sg * 1.333, z), (0, sg, 0), (8.93, 9.06, .43, .53), .01, .004)
        on = lambda y, z: (float(np.interp(y, [q[1] for q in P[:10]], [q[0] for q in P[:10]])) + .003, sg * y, z)
        frame(p, 'under', on, (1, 0, 0), (.700, .982, .385, .780), .02, .006)
        for z in (.44, .72): p.seg('steel', on(.735, z), np.array(on(.735, z)) + (.006, 0, 0), .010, n=8)
        for y in (.75, 1.1): p.box('under', on(y, 0)[0] - .08, on(y, 0)[0] - .04, *sorted((sg * (y - .03), sg * (y + .03))), .82, .92)
        # 연결기 옆의 공기 구멍 판과 받침 팔
        p.rbox('gear', 9.52, 9.58, *sorted((sg * .39, sg * .53)), .62, .86, r=.015, seg=1); p.rbox('under', 9.578, 9.584, *sorted((sg * .43, sg * .49)), .69, .80, r=.02, seg=2)
        p.bar('gear', (9.64, sg * .24, .60), (9.64, sg * .38, .52), .05, .07); p.bar('gear', (9.64, sg * .37, .52), (9.64, sg * .62, .52), .05, .07)
    # 가운데 문: 창테, 발판, 손잡이, 위의 행선 표시
    at = lambda s, z: face(s, z, .004); frame(p, 'rubber', at, (1, 0, 0), (-PANE[0] + .012, PANE[0] - .012, PANE[1] + .012, PANE[2] - .012), .07, .024)
    x = face(0, 2.86)[0]; p.rbox('hood', x - .03, x + .10, -.325, .325, 2.80, 2.925, r=.03, seg=2)
    x = face(0, 1.2)[0]; step = [(-.315, 1.125), (.315, 1.125), (.315, 1.20), (.29, 1.27), (.24, 1.325), (.18, 1.34), (-.18, 1.34), (-.24, 1.325), (-.29, 1.27), (-.315, 1.20)]
    sheet(p, 'step', [[(x + .030, 0, 1.22)] * 11, [(x + .030, *q) for q in step + step[:1]]], (1, 0, 0)); sheet(p, 'step', [[(x - .01, *q) for q in step + step[:1]], [(x + .030, *q) for q in step + step[:1]]], (0, 0, 1)); p.rbox('under', x + .028, x + .036, -.17, .17, 1.295, 1.325, r=.003, seg=1)
    for y in (-.20, 0, .20): p.rbox('gear', x + .03, x + .055, y - .035, y + .035, 1.125, 1.165, r=.008, seg=1)
    x = face(.3, 1.70)[0]; p.rbox('steel', x, x + .012, -.325, -.27, 1.70, 1.79, r=.004, seg=1); p.rbox('steel', x + .02, x + .045, -.31, -.20, 1.735, 1.765, r=.01, seg=1)
    Z = np.linspace(3.115, 3.42, 7); sheet(p, 'sign_front', [[face(s, z, .004) for s in (-.300, 0, .300)] for z in Z], (1, 0, 0), [(u, 1 - (z - Z[0]) / (Z[-1] - Z[0])) for z in Z for u in (0, .5, 1)])
    sheet(p, 'sign_dest', [[face(s, z, .003) for s in (.62, .75, .88, 1.01, 1.14)] for z in (3.045, 3.305)], (1, 0, 0), [(k / 4, v) for v in (1, 0) for k in range(5)])
    # 연결기와 배선함
    with p.at(-.14):
        p.box('under', 9.48, 9.50, -.62, .62, .60, 1.10); p.box('under', 9.48, 9.88, -MOUTH, MOUTH, 1.045, 1.06)
        p.rbox('gear', 9.55, 9.96, -.165, .165, .68, .94, r=.02, seg=2); p.rbox('iron', 9.90, 9.985, -.165, .165, .94, 1.02, r=.02, seg=2); p.rbox('iron', 9.90, 9.97, -.165, .165, .62, .69, r=.02, seg=2)
        p.rbox('under', 9.958, 9.966, -.02, .13, .72, .91, r=.02, seg=1); p.rbox('steel', 9.90, 10.02, -.115, -.01, .74, .89, r=.03, seg=2)
        for z in (.655, .98): p.seg('steel', (9.96, 0, z), (9.992, 0, z), .032, n=12)
        p.rbox('gear', 9.60, 9.84, -.25, .25, .22, .62, r=.03, seg=2)
        for z in (.49, .32): p.seg('ac_grey', (9.83, -.17, z), (9.83, .17, z), .078, n=16)
        p.face('digits', (9.913, -.12, .445), (0, 1, 0), (0, 0, 1), .24, .09, fit=True)
        p.box('under', 8.2, 9.3, -1.1, 1.1, .74, .82)
        for sg in (-1, 1): p.path('rubber', [(9.52, sg * .30, .92), (9.74, sg * .31, .80), (9.74, sg * .29, .60), (9.64, sg * .24, .52)], .018, n=6, bend=.1)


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
        a, b = x1 - L, x1 - L + box - .05; p.rbox('ac_grey', a, b, -1.0, 1.0, 3.40, 3.885, r=.09, seg=1 if far else 3)
        if far: continue
        for sg in (-1, 1):
            p.face('holes', (a + .10, sg * 1.003, 3.57) if sg < 0 else (b - .10, sg * 1.003, 3.57), (-sg, 0, 0), (0, 0, 1), box - .25, .23, fit=True)
        with p.at((a + b) / 2, 0, 3.884): p.lathe('under', [(.36, 0), (.36, .012)], n=28); [p.ring('steel', (0, 0, .016), r, .005, axis='z', n=28, m=4) for r in (.12, .20, .28, .36)]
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
    p.face('floor', (REAR + .06, -1.40, FLOOR), (1, 0, 0), (0, 1, 0), 8.94 - REAR, 2.80); p.face('floor', (8.9, -1.05, FLOOR), (1, 0, 0), (0, 1, 0), .6, 2.10)
    for x in (-5., -1.2, 2.6, 5.6): p.rbox('arm', x - .5, x + .5, -.24, .24, CEILING - .03, CEILING + .02, r=.01, seg=1)
    # 천장에 걸린 빈 광고지
    for i, x in enumerate((-5.6, -1.6, 1.7, 5.3)): p.box(('poster_a', 'poster_b')[i % 2], x - .002, x + .002, -.36, .36, 2.92, 3.30)
    # 뒤끝 벽의 문과 운전실 칸막이
    e = REAR + .06; p.box('lining', e - .02, e, -1.38, 1.38, FLOOR, 3.12); p.box('lining', e - .02, e, -1.15, 1.15, 3.12, 3.38); p.box('arm', e, e + .02, -.42, .42, FLOOR, 3.05); p.box('dark', e + .02, e + .024, -.25, .25, 1.85, 2.85)
    x = front
    for y0, y1, z0, z1 in ((-1.38, 1.38, FLOOR, 2.0), (-1.38, 1.38, 2.92, 3.12), (-1.15, 1.15, 3.12, 3.38), (-1.38, -1.18, 2., 2.92), (-.46, -.32, 2., 2.92), (.32, .46, 2., 2.92), (1.18, 1.38, 2., 2.92)): p.box('lining', x - .02, x + .02, y0, y1, z0, z1)
    p.face('pane', (x, -1.18, 2.), (0, 1, 0), (0, 0, 1), 2.36, .92)
    # 운전대, 화면, 운전석
    p.rbox('console', 9.02, 9.42, -1.22, -.42, FLOOR, 1.98, r=.06, seg=2); p.rbox('console', 8.98, 9.36, .42, 1.22, FLOOR, 1.90, r=.06, seg=2)
    for y in (-1.02, -.70): p.bar('dark', (9.05, y, 1.99), (9.20, y, 2.17), .28, .03)
    p.rbox('console', 8.88, 9.02, -1.20, -.44, 1.70, 1.80, r=.03, seg=2)
    for y, h in ((-1.12, .15), (-.58, .12)): p.seg('steel', (8.95, y, 1.80), (8.95, y, 1.80 + h), .012, n=8); p.seg('rubber', (8.95, y - .05, 1.80 + h), (8.95, y + .05, 1.80 + h), .022, n=10)
    p.rbox('console', 8.24, 8.62, -1.04, -.62, 1.55, 1.65, r=.03, seg=2); p.rbox('console', 8.18, 8.28, -1.04, -.62, 1.66, 2.22, r=.03, seg=2); p.cyl('steel', 8.43, -.83, FLOOR, 1.55, .05, n=10)


def mats(p, far):
    p.mat('side_skin', '#ffffff', .30, .68, tex=side_skin(), dents=None if far else grain()); p.mat('face_skin', '#ffffff', .27, .45, tex=face_skin())
    p.mat('mask', '#ffffff', .27, .5, tex=paint(METAL, 27, 256, streak=.06, dirt=.12, edge=0, fade=.015)); p.mat('band', PINK, .35); p.mat('band_skin', '#ffffff', .35, tex=band_skin()); p.mat('roof', '#ffffff', .55, .25, tex=paint('#9a9b99', 9, 256, streak=.18, dirt=.1, edge=.0)); p.mat('ac', '#ffffff', .62, tex=paint('#d3d4cf', 12, 256, streak=.22, dirt=.1, edge=.03))
    p.mat('steel', '#b4b6b6', .32, .7); p.mat('ac_grey', '#9b9fa2', .5, .3); p.mat('dark', '#0f1517', .08); p.mat('tail_wall', '#9d9f9f', .5, .3); p.mat('bellows', '#3a3b3d', .9); p.mat('under', '#35363a', .85)
    p.mat('gear_skin', '#ffffff', .75, .1, tex=gear_skin())
    if far: return
    glow = lambda name, tone, em, rough=.7, **k: p.mat(name, tone, rough, emit=em, **k)
    p.mat('pane', '#0c1816', .05, alpha=.42); p.mat('cab_pane', '#ffffff', .05, alpha=.999, tex=film(), double=None); p.mat('rubber', '#ffffff', .72, tex=paint('#1e1f22', 19, 256, streak=.16, dirt=.30, edge=.0)); p.mat('frame', '#3c4047', .38, .25); p.mat('black', '#0b0e10', .06)
    p.mat('sash', '#8f9293', .4, .5); p.mat('yellow', '#d8a81e', .6); p.mat('amber', '#c98a2c', .3); p.mat('red', '#8f2c24', .3); p.mat('skirt', '#ffffff', .36, .4, tex=paint(METAL, 29, 512, streak=.07, dirt=.34, edge=0, fade=.02))
    p.mat('fin_pink', '#ffffff', .45, tex=paint(PINK, 23, 256, streak=.14, dirt=.25, edge=0)); p.mat('hood', '#50535a', .45, .2); p.mat('lamp_bed', '#ffffff', .08, tex=lamp_skin()); p.mat('chrome', '#d6d8d8', .12, .9); p.mat('step', '#b9b7b2', .4, .4); p.mat('digits', '#ffffff', .7, 0., tex=digits()); p.mat('iron', '#6b5548', .7, .3); p.mat('gear', '#8b8d8f', .55, .3); p.mat('holes', '#ffffff', .6, tex=mesh_plate())
    p.mat('sign_front', '#ffffff', .85, tex=led('普 通', 'Local'), emit='#c8c8c8', emit_tex=True); p.mat('sign_dest', '#ffffff', .85, tex=led('朝 霧', 'Asagiri', size=.62), emit='#c8c8c8', emit_tex=True)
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
    p.mat('iron', '#ffffff', .8, .2, tex=paint('#686663', 33, 256, rust=.35, streak=.3, dirt=.8, edge=.05)); p.mat('tread', '#a5a7a6', .28, .8); p.mat('rubber', '#1b1c1f', .75); p.mat('oil', '#403a35', .6, .3)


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
    p.mat('white', '#ffffff', .3, emit='#fff3dc'); p.mat('warm', '#ff9a30', .3, emit='#f07a10'); lamps(p, (('white', by_y(.855), 1.505, .056), ('warm', by_y(.735), 1.443, .050)))


@prop('train_tail', '전철 후미등의 켜진 알', far=False)
def _(p, far):
    p.mat('tail', '#ff4a35', .3, emit='#ff2a18'); lamps(p, (('tail', by_y(1.06), 1.550, .046),))
