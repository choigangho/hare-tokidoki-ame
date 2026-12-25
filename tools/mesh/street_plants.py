"""골목 화분. 잎은 접힌 띠 모양의 실제 면이고 색은 잎·꽃·줄기를 모은 그림 한 장에서 고른다."""
import math
import numpy as np
from PIL import Image
from street_lib import paint, prop, oval, noise

GREENS = ['#3d5a2b', '#4a6a30', '#5b7a38', '#6d8a40', '#2f4c2c', '#7f9448', '#58713f', '#8b8a45']
FLOWERS = ['#b3261e', '#d1495b', '#d98a1f', '#e3b52c', '#d9d3dc', '#8a6bb0', '#c65a8a', '#e6ddc6']


def atlas(size=512):
    """8칸 4줄. 넓은 잎, 긴 잎, 꽃잎, 줄기."""
    c = size // 8; r = size // 4; a = np.zeros((size, size, 3)); rng = np.random.default_rng(7)
    y, x = np.mgrid[0:r, 0:c]; u = (x + .5) / c * 2 - 1; v = 1 - (y + .5) / r
    rgb = lambda h: np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], float)
    for i in range(8):
        g = rgb(GREENS[i]); n = noise(c, r, 9, rng)
        vein = np.exp(-(((v * 7 - np.abs(u) * 1.7) % 1 - .5) / .13) ** 2) * .13 * (np.abs(u) > .1)
        k = .62 + .42 * v + .10 * n + vein + .30 * np.exp(-(u / .07) ** 2)
        a[:r, i * c:(i + 1) * c] = g * k[..., None] + np.array([26, 20, 0]) * (np.clip(v - .9, 0, 1) * 6 * n)[..., None]
        k = .55 + .50 * v + .10 * np.sin(u * 17) + .08 * n
        a[r:2 * r, i * c:(i + 1) * c] = g * k[..., None]
        f = rgb(FLOWERS[i]); k = .66 + .38 * v + .06 * np.sin(u * 13) * v
        a[2 * r:3 * r, i * c:(i + 1) * c] = f * k[..., None]
        s = rgb(['#5a6a34', '#6c5a3f', '#4e4032', '#7b7a4a', '#3b4a2a', '#8a7a58', '#55602f', '#6a4a36'][i])
        a[3 * r:, i * c:(i + 1) * c] = s * (.75 + .4 * noise(c, r, 5, rng))[..., None]
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


ATLAS = atlas()


# 먼 모델도 잎을 한 장도 빼지 않는 것들. 잎 수를 줄이면 13 m 에서 바뀌는 순간 덤불이 갑자기 성겨진다.
# 가까운 모델과 같은 자리에 같은 색 잎을 놓고, 잎 한 장을 삼각형 둘로, 줄기를 세모 관으로만 줄인다.
LEAN = set('''lane_creeper_dry lane_ivy_wall lane_ivy_mat lane_sasa_clump lane_squash_climb lane_squash_mound lane_kudzu_bank lane_litter_patch
lane_citrus lane_dry_canes lane_tuft lane_bed_feather lane_bed_iris lane_fig_vine lane_weed_spill hill_wisteria hill_wall_vine hill_wall_vine_pink hill_red_bush hill_dry_bush
gakko_wall_grass school_round_tree pot_ivy pot_shrub pot_camellia tea_red_leaf tea_tall_canes tea_thin_canes tea_nandina tea_navy_shrub tea_yellow_shrub'''.split())


class Plant:
    def __init__(s, p, far, seed):
        s.p, s.far, s.rng = p, far, np.random.default_rng(seed)
        p.mat('leaf', '#ffffff', .62, tex=ATLAS, double=True)

    def uv(s, col, row, u, v): return ((col + .5 + u * .44) / 8, (row + 1 - (.04 + .92 * v)) / 4)

    def leaf(s, root, way, up, L, W, droop=.4, fold=.25, col=0, row=0, shape='broad', seg=4):
        """root 에서 way 로 나가며 처지는 잎. 가운데를 접어 두 면의 밝기가 다르다."""
        seg = max(2, seg // 2) if s.far else seg
        way = np.asarray(way, float); way /= np.linalg.norm(way); up = np.asarray(up, float); up = up - way * (up @ way); up /= max(np.linalg.norm(up), 1e-6)
        cross = np.cross(way, up); V, UV, F = [], [], []; pos = np.asarray(root, float); ang = 0.
        if getattr(s.p, 'lean', False):  # 마름모 한 장. 가장 넓은 자리만 남긴다.
            t, k = {'broad': (.45, .62), 'blade': (.30, .55), 'round': (.5, .62), 'petal': (.6, .5)}[shape]; g = 1. if shape == 'blade' else .8; m = pos + (way - up * droop * t * .25) * L * t + up * fold * W * .25; b = droop * (seg - 1) / 2 / seg; e = pos + (way * math.cos(b) - up * math.sin(b)) * L * .98
            s.p.add('leaf', [pos, m + cross * W * k, e, m - cross * W * k], [0, 1, 3, 1, 2, 3], [s.uv(col, row, *q) for q in ((0, .04), (g, t), (0, .96), (-g, t))], smooth=True); return
        for i in range(seg + 1):
            t = i / seg
            w = {'broad': math.sin(math.pi * min(.98, .08 + .9 * t ** .8)), 'blade': (1 - t ** 3) * (.75 + .5 * t * (1 - t)), 'round': math.sqrt(max(0, 1 - (2 * t - 1) ** 2)) * .98 + .02, 'petal': (.30 + .70 * math.sin(min(1, t * 1.35) * math.pi / 2)) * (1 - .42 * max(0, (t - .74) / .26) ** 2)}[shape] * W / 2
            d = way * math.cos(ang) - up * math.sin(ang); q = up * math.cos(ang) + way * math.sin(ang)
            for side in (-1, 0, 1): V.append(pos + cross * side * w + q * abs(side) * w * fold); UV.append(s.uv(col, row, side, t))
            pos = pos + d * L / seg; ang += droop / seg
        for i in range(seg):
            for j in (0, 1):
                q = [3 * i + j, 3 * i + j + 1, 3 * i + j + 4, 3 * i + j + 3]; F += [q[0], q[1], q[2], q[0], q[2], q[3]]
        s.p.add('leaf', V, F, UV, smooth=True)

    def stem(s, pts, r, col=0):
        """줄기. 관을 만든 뒤 그림 자리를 줄기 칸으로 옮긴다."""
        before = len(s.p.parts.get('leaf', [[], [], []])[2])
        if getattr(s.p, 'lean', False): s.p.path('leaf', pts, r, n=3, caps=False, bend=0, steps=1)
        else: s.p.path('leaf', pts, r, n=4 if s.far else 7, caps=False)
        part = s.p.parts['leaf'][2]
        for i in range(before, len(part)):
            part[i] = np.stack([(col + .1 + .8 * (part[i][:, 0] % 1.0001)) / 8, (3.1 + .8 * np.abs((part[i][:, 1] * 3) % 2 - 1)) / 4], 1)

    def dirs(s, n, low=.2, high=1.):
        """위쪽 반구에 고르게 퍼진 방향."""
        for i in range(n):
            z = low + (high - low) * (i + .5) / n; a = i * 2.39996 + s.rng.uniform(-.3, .3); k = math.sqrt(max(0, 1 - z * z)); yield np.array([k * math.cos(a), k * math.sin(a), z])


def loam(size=256):
    """마른 흙. 알갱이와 잔돌, 나무 부스러기가 섞여 보인다."""
    r = np.random.default_rng(3); n = .45 * noise(size, size, 40, r) + .3 * noise(size, size, 9, r) + .25 * r.random((size, size)); a = np.array([74, 58, 44.]) * (.48 + .95 * n)[..., None]
    for k in range(260):
        x, y = r.integers(2, size - 6, 2); q = r.random(); c = (np.array([150, 144, 130]) if q < .12 else np.array([112, 84, 56]) if q < .45 else np.array([34, 27, 21])) * r.uniform(.7, 1.05); w, h = r.integers(1, 5, 2); a[y:y + h, x:x + w] = a[y:y + h, x:x + w] * .3 + c * .7
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


LOAM = loam()


def crumbs(p, spots, seed, size=.006):
    """흙 위에 구르는 덩이. 반쯤 묻힌 뾰족한 팔면체다."""
    r = np.random.default_rng(seed); F = [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)]
    for x, y, z in spots:
        k = size * r.uniform(.5, 1.5); t = r.uniform(0, 1.57); u = r.random(2) * .8 + .1; V = [(x + k * r.uniform(.7, 1.2) * math.cos(t + i * 1.5708), y + k * r.uniform(.7, 1.2) * math.sin(t + i * 1.5708), z - k * .25) for i in range(4)] + [(x + k * r.uniform(-.3, .3), y + k * r.uniform(-.3, .3), z + k * r.uniform(.5, .9))]
        p.add('soil', V, F, [(u[0] + .03 * a, u[1] + .03 * b) for a, b in ((0, 0), (1, 0), (1, 1), (0, 1), (.5, .5))])


def soil(p, r, z, sx=1., sy=1.):
    """둥근 화분의 흙. 가운데가 조금 솟고 울퉁불퉁하다. 가까운 모델만 잘게 나눈다."""
    p.mat('soil', '#ffffff', 1., tex=LOAM); far = getattr(p, 'coarse', False); n, m = (20, 1) if far else (36, 6); g = np.random.default_rng(int(r * 9999)); V = [(0, 0, z + .008)]; F = []
    for i in range(1, m + 1):
        for a in np.linspace(0, 2 * math.pi, n, endpoint=False): t = i / m; V.append((r * sx * t * math.cos(a), r * sy * t * math.sin(a), z + .008 * (1 - t * t) + (0 if i == m else g.uniform(-.0035, .0035) * min(1, r / .1))))
    for j in range(n): F.append((0, 1 + j, 1 + (j + 1) % n))
    for i in range(m - 1):
        for j in range(n): a, b = 1 + i * n + j, 1 + i * n + (j + 1) % n; F += [(a, a + n, b + n), (a, b + n, b)]
    p.add('soil', V, F, [(.5 + .5 * v[0] / (r * sx), .5 + .5 * v[1] / (r * sy)) for v in V], smooth=True)
    if not far: crumbs(p, [(r * sx * k * math.cos(a), r * sy * k * math.sin(a), z + .006 * (1 - k * k)) for k, a in zip(np.sqrt(g.random(26)) * .92, g.uniform(0, 6.283, 26))], int(r * 999), min(.006, r * .05))


def terra(p, far, r, h):
    """테두리가 두꺼운 토분. 아래에 흰 물때가 낀다."""
    im = np.asarray(paint('#a9683f', int(r * 1000), 256, streak=.10, dirt=.0, edge=.0, fade=.12), float); rng = np.random.default_rng(int(h * 999))
    y = np.linspace(0, 1, 256)[:, None]; m = np.clip((noise(256, 256, 18, rng) * .7 + noise(256, 256, 4, rng) * .3 + .30 * y - .62) * 4, 0, 1)[..., None] * .28
    p.mat('pot_paint', '#ffffff', .88, tex=Image.fromarray((im * (1 - m) + np.array([190, 178, 158]) * m).astype(np.uint8))); n = 18 if far else 36
    p.lathe('pot_paint', [(r * .66, 0), (r * .70, .004), (r * .93, h * .74), (r * 1.02, h * .75), (r * 1.04, h * .77), (r * 1.04, h * .97), (r * 1.01, h), (r * .92, h), (r * .90, h * .97), (r * .86, h * .80)], n=n, cap1=False)
    soil(p, r * .885, h * .88); return h * .88


def glazed(p, far, r, h, tone, seed, belly=1.08):
    im = np.asarray(paint(tone, seed, 256, streak=.12, dirt=.12, edge=0, fade=.10), float); y = np.linspace(0, 1, 256)[:, None, None]
    p.mat('pot_paint', '#ffffff', .22, tex=Image.fromarray((im * (1.12 - .30 * y)).clip(0, 255).astype(np.uint8))); n = 18 if far else 36
    p.lathe('pot_paint', [(r * .60, 0), (r * .64, .006), (r * .66, h * .06), (r * .88, h * .32), (r * belly, h * .66), (r * 1.02, h * .90), (r * 1.10, h * .95), (r * 1.11, h * .985), (r * 1.06, h), (r * .95, h * .985), (r * .92, h * .85)], n=n, cap1=False)
    soil(p, r * .935, h * .90); return h * .90


def trough(p, far, w, d, h, tone, seed, rough=.6, ribs=True):
    """긴 플라스틱 화분. 위로 갈수록 넓고, 세로 골은 옆면과 한 몸으로 찍혀 나온다. 흙 윗면 높이를 돌려준다."""
    p.mat('pot_paint', '#ffffff', rough, tex=paint(tone, seed, 256, streak=.25, dirt=.45, edge=.08)); k = 2 if far else 6; ribs = ribs and not far; g = w * .018
    xs = sorted(sum(([c - g, c - g * .55, c + g * .55, c + g] for c in np.linspace(-.80, .80, 9) * w * .44), [])) if ribs else [0.]
    def ring(t, z, out=0.):
        a, b = w / 2 * t, d / 2 * t; r = min(.024, b * .4) * t; P = []
        for sx, sy, t0 in ((1, -1, -90), (1, 1, 0), (-1, 1, 90), (-1, -1, 180)):
            P += [(sx * (a - r) + r * math.cos(q), sy * (b - r) + r * math.sin(q), z) for q in np.radians(np.linspace(t0, t0 + 90, k + 1))]
            if t0 in (0, 180):   # 긴 옆면에는 골이 도톰하게 나온다.
                for i, x in enumerate(xs if sy < 0 else xs[::-1]): P.append((x * t, sy * (b + (out if ribs and i % 4 in (1, 2) else 0)), z))
        return np.array(P)
    e = .0045; body = [ring(.86, .0), ring(.88, .003), ring(.885, .014), ring(.89, .020, e), ring(.975, h - .044, e), ring(.98, h - .036), ring(.982, h - .031), ring(1.035, h - .029), ring(1.048, h - .025), ring(1.052, h - .008), ring(1.044, h - .001), ring(1.030, h), ring(.985, h), ring(.968, h - .004), ring(.955, h - .060)]
    p.loft('pot_paint', [body[i] for i in (1, 6, 7, 9, 11, 12, 14)] if far else body, caps=False); top = h - .045
    if ribs:
        for s in (-1, 1):   # 물 빠짐 마개와 바닥 굽
            with p.at(s * w * .36, -d * .438, .034, pitch=90): p.lathe('pot_paint', [(.011, -.004), (.011, .005), (.008, .007), (.006, .004), (.001, .004)], n=14)
    r = np.random.default_rng(seed); nx, ny = (2, 2) if far else (34, 12); p.mat('soil', '#ffffff', 1., tex=LOAM); a, b = w * .478, d * .478; H = noise(nx + 1, ny + 1, 4, r) * .010 + r.random((ny + 1, nx + 1)) * .004 - .006; V = []; F = []
    for j in range(ny + 1):
        for i in range(nx + 1): u, v = 2 * i / nx - 1, 2 * j / ny - 1; V.append((a * u, b * v, top + (0 if far else H[j, i] * (1 - max(abs(u), abs(v)) ** 6) - .004 * max(abs(u), abs(v)) ** 6)))
    for j in range(ny):
        for i in range(nx): q = j * (nx + 1) + i; F += [(q, q + 1, q + nx + 2), (q, q + nx + 2, q + nx + 1)]
    p.add('soil', V, F, [(.5 + v[0] / w, .5 + v[1] / w) for v in V], smooth=True)
    if not far: crumbs(p, [(a * x * .95, b * y * .92, top + .001) for x, y in r.uniform(-1, 1, (70, 2))], seed)
    return top


def flower(q, at, way, size, col, petals=5, layers=1):
    way = np.asarray(way, float) / np.linalg.norm(way); a = np.cross(way, (0, 0, 1.) if abs(way[2]) < .9 else (1., 0, 0)); a /= np.linalg.norm(a); b = np.cross(way, a)
    for k in range(layers):
        for i in range(petals):
            t = 2 * math.pi * (i + .5 * (k % 2)) / petals; out = a * math.cos(t) + b * math.sin(t)
            q.leaf(np.asarray(at) + way * .002 * k, out + way * (.25 + .55 * k), way, size * (1 - .22 * k), size * 1.25 * (1 - .15 * k) * min(1, 5 / petals), .5, .10, col, 2, 'round', 4)


def marigold(q, at, way, size, col):
    """겹꽃. 바깥 꽃잎은 눕고 안으로 갈수록 서면서 짧아진다."""
    way = np.asarray(way, float) / np.linalg.norm(way); a = np.cross(way, (1., 0, 0)); a /= np.linalg.norm(a); b = np.cross(way, a); at = np.asarray(at, float)
    for k, (n, up, L, W) in enumerate(((7, .1, 1., .62), (5, .9, .6, .55)) if q.far else ((11, -.10, 1., .50), (10, .28, .88, .48), (8, .75, .68, .46), (6, 1.7, .46, .40))):
        for i in range(n): t = 2 * math.pi * (i + .37 * k) / n + q.rng.uniform(-.09, .09); out = a * math.cos(t) + b * math.sin(t); q.leaf(at + way * .0022 * k + out * size * .06, out + way * (up + q.rng.uniform(-.08, .08)), way, size * L, size * W, .45, .22, col, 2, 'petal', 4)
    if not q.far: q.stem([at - way * .012, at - way * .004, at + way * .001], size * .20, 0)


@prop('pot_geranium', '토분에 심은 빨간 제라늄. 높이 0.45 m')
def _(p, far):
    top = terra(p, far, .125, .20); q = Plant(p, far, 11)
    for d in q.dirs(16 if far else 34, -.05, .95):
        base = np.array((d[0] * .03, d[1] * .03, top)); tip = np.array((d[0] * .15, d[1] * .15, top + .06 + .13 * max(d[2], 0)))
        q.stem([base, base * .4 + tip * .6 + (0, 0, .03), tip], .0025, 0)
        # 둥근 잎은 꼭지에서 옆으로 펼쳐진다.
        q.leaf(tip - d * .02, (d[0], d[1], .25), (0, 0, 1), q.rng.uniform(.055, .08), q.rng.uniform(.065, .09), .7, .22, int(q.rng.choice([1, 2, 3, 6])), 0, 'round', 7)
    for i in range(4):
        a = i * 1.7; top2 = np.array((math.cos(a) * .07, math.sin(a) * .07, top + .23 + .035 * (i % 3))); q.stem([(0, 0, top), (top2[0] * .6, top2[1] * .6, top + .12), top2], .003, 0)
        for d in q.dirs(6 if far else 13, -.2, 1.): flower(q, top2 + d * .026, d, .016, int(i == 3), 5)


@prop('pot_aloe', '검은 유약 화분에 심은 알로에. 높이 0.55 m')
def _(p, far):
    top = glazed(p, far, .15, .24, '#3c4144', 12); q = Plant(p, far, 12)
    for i in range(13 if far else 22):
        a = i * 2.39996; k = i / 21; out = np.array((math.cos(a), math.sin(a), .55 + 1.5 * k)); q.leaf((math.cos(a) * .022, math.sin(a) * .022, top - .01 + .05 * k), out, (0, 0, 1) if k < .8 else (-math.cos(a), -math.sin(a), .4), .34 - .08 * k, .044, -.35 + .5 * (1 - k), .8, int([6, 3, 6, 1][i % 4]), 1, 'blade', 5)


@prop('pot_sansevieria', '흰 화분에 심은 산세비에리아. 높이 0.70 m')
def _(p, far):
    top = glazed(p, far, .12, .22, '#c9c7bb', 13, 1.02); q = Plant(p, far, 13)
    for i in range(14):
        a = i * 2.39996; r = .015 + .052 * math.sqrt(i / 14); L = q.rng.uniform(.28, .52); yaw = q.rng.uniform(0, 6.28)
        q.leaf((math.cos(a) * r, math.sin(a) * r, top - .01), (math.cos(a) * .16, math.sin(a) * .16, 1), (math.cos(yaw), math.sin(yaw), 0), L, .052, .12, .35, int([4, 0, 6][i % 3]), 1, 'blade', 6)


def shrub(q, base, height, spread, n, size, cols, trunk=.012, low=-.35):
    """가지 끝에 잎이 모인 떨기. 안쪽은 어두운 잎을 쓴다."""
    c = np.array((0, 0, base + height * .62)); k = 7
    for i, d in enumerate(q.dirs(k, .0, 1.)): q.stem([(0, 0, base - .01), c * .55 + np.array((0, 0, base * .45)) + d * spread * .18, c + d * (spread * .62, spread * .62, height * .30)], trunk * (.45 if i else 1.), 1)
    for d in q.dirs(n // 2 if q.far else n, low, 1.):
        r = q.rng.uniform(.62, 1.) ** .6; at = c + d * (spread * r, spread * r, height * .40 * r); out = d + q.rng.normal(0, .38, 3) + (0, 0, .15)
        s = size * q.rng.uniform(.8, 1.25) * (1.38 if q.far else 1.); q.leaf(at, out, (0, 0, 1), s, s * .46, .7, .28, int(q.rng.choice(cols if r > .84 else [4, 0])), 0, 'broad', 2 if q.far else 4)


@prop('pot_shrub', '큰 유약 화분에 심은 사철나무. 높이 1.05 m')
def _(p, far):
    top = glazed(p, far, .20, .34, '#54402f', 14); shrub(Plant(p, far, 14), top, .72, .27, 420, .062, [1, 2, 3, 0, 5], .016)


@prop('pot_camellia', '토분에 심은 동백. 붉은 꽃 몇 송이. 높이 0.85 m')
def _(p, far):
    top = terra(p, far, .17, .28); q = Plant(p, far, 15); shrub(q, top, .56, .21, 280, .068, [0, 4, 1, 1], .013)
    for d in q.dirs(7, .0, .9): at = np.array((0, 0, top + .56 * .62)) + d * (.215, .215, .235); flower(q, at, d, .030, 0, 6, 2); flower(q, at + d * .008, d, .009, 3, 5)


@prop('pot_jade', '토분에 심은 염좌. 잎이 도톰하다. 높이 0.42 m')
def _(p, far):
    top = terra(p, far, .11, .17); q = Plant(p, far, 16)
    for i, d in enumerate(q.dirs(9, .15, .98)):
        tip = np.array((0, 0, top + .10)) + d * (.12, .12, .14); q.stem([(0, 0, top - .01), (d[0] * .03, d[1] * .03, top + .08), tip], .007, 5)
        for e in q.dirs(6 if far else 13, -.35, 1.): q.leaf(tip + e * .012 - (0, 0, q.rng.uniform(0, .05)), e + d * .3, (0, 0, 1), .034, .025, .2, .45, int(q.rng.choice([3, 5, 2])), 0, 'round', 2)


@prop('pot_ivy', '흰 화분에서 늘어진 담쟁이. 선반이나 담 위에 둔다. 아래로 0.35 m 늘어진다')
def _(p, far):
    top = glazed(p, far, .10, .15, '#b9b7ab', 17, 1.02); q = Plant(p, far, 17)
    for i in range(9):
        a = i * 2.39996 - .4; o = np.array((math.cos(a), math.sin(a), 0)); L = q.rng.uniform(.10, .46); pts = [(0, 0, top), o * .07 + (0, 0, top + .05), o * .135 + (0, 0, top + .005), o * .155 + (0, 0, top - L)]
        if a % 6.283 < math.pi and L > .2: pts[-1] = o * .155 + np.array((0, 0, top - .14))
        q.stem(pts, .0022, 6); pts = [np.asarray(v, float) for v in pts]
        for t in np.arange(.15, 3, .20 if far else .10):
            k = int(t); at = pts[k] * (1 - t % 1) + pts[k + 1] * (t % 1); side = np.array((-o[1], o[0], 0)) * (1 if int(t * 10) % 2 else -1); q.leaf(at, side + o * .8 + (0, 0, -.2), o + (0, 0, .7), .046, .050, .5, .2, int(q.rng.choice([2, 3, 6, 5])), 0, 'broad', 3)


@prop('planter_flowers', '긴 플라스틱 화분에 심은 메리골드와 팬지. 폭 0.64 m')
def _(p, far):
    top = trough(p, far, .62, .21, .18, '#6b4a38', 18); q = Plant(p, far, 18)
    for i in range(7):
        c = np.array(((i - 3) * .083, q.rng.uniform(-.03, .03), top))
        for d in q.dirs(9 if far else 18, .0, .95): q.leaf(c + d * (.02, .02, .05), d + (0, 0, .5), (0, 0, 1), q.rng.uniform(.05, .10), .026, .7, .3, int(q.rng.choice([1, 2, 3])), 0, 'broad', 3)
        for k in range(3):
            a = k * 2.1 + i; at = c + (math.cos(a) * .045, math.sin(a) * .045, .10 + .022 * k); q.stem([c, at], .0022, 0); d = np.array((math.cos(a) * .5, math.sin(a) * .5 - .4, 1.))
            col = [2, 3, 5, 2, 4, 3, 2][i]
            if col in (5, 4): flower(q, at, d, .026, col, 5); flower(q, at + d * .004, d, .008, 3, 4)
            else: marigold(q, at, d, .025, col)


@prop('planter_empty', '흙만 남은 긴 플라스틱 화분. 마른 줄기 몇 개')
def _(p, far):
    top = trough(p, far, .62, .21, .18, '#4c5a48', 19); q = Plant(p, far, 19)
    for i in range(9):   # 마른 줄기. 굽어 오르다 몇은 꺾이고 잔가지가 남는다.
        x = q.rng.uniform(-.26, .26); y = q.rng.uniform(-.06, .06); h = q.rng.uniform(.06, .19); a = q.rng.uniform(0, 6.28); lean = q.rng.uniform(.01, .06); at = lambda t: np.array((x + math.cos(a) * lean * t ** 2 + .003 * math.sin(9 * t + i), y + math.sin(a) * lean * t ** 2, top - .004 + h * t))
        q.stem([at(t) for t in ((0, .5, 1) if far else np.linspace(0, 1, 6))], .0021, 5)
        if i % 3 == 0: b = at(1); q.stem([b, b + (math.cos(a) * .035, math.sin(a) * .035, -.018), b + (math.cos(a) * .050, math.sin(a) * .050, -.045)], .0015, 5)
        if not far:
            for t in q.rng.uniform(.25, .9, 2): b = at(t); c = a + q.rng.uniform(1, 5); q.stem([b, b + (math.cos(c) * .012, math.sin(c) * .012, .008), b + (math.cos(c) * .022, math.sin(c) * .022, .024)], .0011, 5)
            q.leaf(at(.8), (math.cos(a + 2), math.sin(a + 2), -.5), (0, 0, 1), .035, .012, 1.4, .5, 7, 0, 'broad', 4)
    for i in range(14): a = q.rng.uniform(0, 6.28); q.leaf((q.rng.uniform(-.23, .23), q.rng.uniform(-.045, .045), top + .004), (math.cos(a), math.sin(a), .35), (0, 0, 1), .07, .009, .9, .3, int(q.rng.choice([7, 5])), 1, 'blade', 3)


@prop('foam_box', '스티로폼 생선 상자에 심은 파. 폭 0.52 m')
def _(p, far):
    p.mat('foam_paint', '#ffffff', .95, tex=paint('#cfcec7', 20, 256, streak=.25, dirt=.6, edge=.10)); w, d, h, t = .52, .33, .21, .028; s = 1 if far else 2
    p.rbox('foam_paint', -w / 2, w / 2, -d / 2, -d / 2 + t, 0, h, r=.008, seg=s); p.rbox('foam_paint', -w / 2, w / 2, d / 2 - t, d / 2, 0, h, r=.008, seg=s)
    for x in (-w / 2, w / 2 - t): p.rbox('foam_paint', x, x + t, -d / 2 + .004, d / 2 - .004, 0, h - .0005, r=.008, seg=s)
    p.mat('soil', '#ffffff', 1., tex=paint('#4a3a2c', 3, 128, streak=0, dirt=0, edge=.2, fade=.35)); p.box('soil', -w / 2 + .02, w / 2 - .02, -d / 2 + .02, d / 2 - .02, h - .05, h - .040, fit=('+z',)); q = Plant(p, far, 20); z = h - .04
    for i in range(14):
        c = np.array(((i % 7 - 3) * .064, (i // 7 - .5) * .13, z)) + (*q.rng.uniform(-.012, .012, 2), 0)
        for k in range(2 if far else 4): a = q.rng.uniform(0, 6.28); L = q.rng.uniform(.20, .36); o = np.array((math.cos(a), math.sin(a), 0)); q.leaf(c, o * .22 + (0, 0, 1), -o, L, .011, -q.rng.uniform(.1, .7), .9, int(q.rng.choice([1, 2, 3, 6])), 1, 'blade', 4)


@prop('pot_pine', '낮은 네모 화분의 작은 소나무 분재. 높이 0.42 m')
def _(p, far):
    im = paint('#5a4a3f', 21, 128, streak=.1, dirt=.1); p.mat('pot_paint', '#ffffff', .4, tex=im); w, d, h = .34, .24, .085; X, Y = (1, 0, 0), (0, 1, 0); ring = lambda k, z: oval((0, 0, z), X, Y, w / 2 * k, d / 2 * k, 20 if far else 36, 7)
    p.loft('pot_paint', [ring(.88, .014), ring(.96, h - .018), ring(1.03, h - .016), ring(1.04, h), ring(.95, h), ring(.93, h - .02)], caps=False)
    for x in (-.11, .11): p.box('pot_paint', x - .022, x + .022, -.075, .075, 0, .016)
    p.mat('moss', '#ffffff', 1., tex=paint('#4d5a30', 5, 128, streak=0, dirt=0, edge=.25, fade=.35)); V = [(0, 0, h + .012)] + [tuple(v) for v in ring(.94, h - .012)]; V.append(V[1]); n = len(V) - 2
    p.add('moss', V, sum(([0, i + 1, i + 2] for i in range(n)), []), [(.5, .5)] + [(.5 + v[0] / w * .95, .5 + v[1] / d * .95) for v in V[1:]], smooth=True); q = Plant(p, far, 21)
    trunk = [(-.03, 0, h - .01), (-.005, .01, h + .06), (.045, 0, h + .12), (.01, -.01, h + .19), (.03, 0, h + .27)]
    for a, b, r in zip(trunk, trunk[1:], (.021, .017, .013, .009)): q.stem([a, tuple((np.add(a, b)) / 2), b], r, 1)
    for x, y, z, r in ((.115, .01, h + .145, .062), (-.085, -.02, h + .185, .058), (.095, .02, h + .235, .050), (-.03, .03, h + .255, .046), (.03, 0, h + .300, .054)):
        q.stem([min(trunk, key=lambda t: abs(t[2] - z + .03)), (x * .6, y * .6, z - .015), (x, y, z - .012)], .005, 1)
        for e in q.dirs(22 if far else 58, .0, 1.): q.leaf((x + e[0] * r * .7, y + e[1] * r * .7, z + e[2] * r * .22), e * (1, 1, .8) + (0, 0, .35), (0, 0, 1), .034 * (1.3 if far else 1), .0065 * (2 if far else 1), .0, .8, int(q.rng.choice([0, 4, 1, 4])), 1, 'blade', 2)


@prop('pot_shelf', '화분을 올리는 두 단 철제 선반. 폭 0.90 m, 윗단 0.62 m, 아랫단 0.30 m')
def _(p, far):
    p.mat('steel_paint', '#ffffff', .6, .1, tex=paint('#6f7f78', 22, 128, rust=.9, streak=.3)); p.mat('wood', '#ffffff', .9, tex=paint('#8d7a62', 23, 256, streak=.45, dirt=.2, fade=.2))
    for x in (-.43, .43):
        for y, z in ((-.01, .62), (-.26, .62), (-.50, .30)): p.rbox('steel_paint', x - .012, x + .012, y - .012, y + .012, 0, z, r=.003, seg=1)
        for z, y0 in ((.30, -.51), (.60, -.27)): p.rbox('steel_paint', x - .010, x + .010, y0, 0, z - .02, z, r=.003, seg=1)
    for y, z in ((-.495, .29), (-.255, .59), (-.015, .59)): p.rbox('steel_paint', -.43, .43, y - .010, y + .010, z - .02, z, r=.003, seg=1)
    for z, ys in ((.30, (-.46, -.34)), (.62, (-.21, -.08))):
        for y in ys: p.rbox('wood', -.45, .45, y - .052, y + .052, z - .002, z + .018, r=.003, seg=1)
