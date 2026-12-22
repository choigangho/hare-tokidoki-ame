"""빨래와 베란다: 건조대, 벽 받침, 장대, 수건, 이불보, 셔츠, 바지, 집게 걸이, 이불.

걸리는 것은 장대의 가운데가 원점이고 아래(-z)로 늘어진다. 장대 반지름은 1.6 cm 다.
"""
import math
import numpy as np
from PIL import Image
from street_lib import paint, prop, oval, noise

X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)
ROD = .016


def fabric(tone, seed, size=256, stripe=None, check=None, border=None, weave=.05):
    """천 그림. 실결과 물 빠진 얼룩을 넣는다."""
    rng = np.random.default_rng(seed); c = lambda t: np.array([int(t[i:i + 2], 16) for i in (1, 3, 5)], float); a = np.ones((size, size, 3)) * c(tone); x = np.arange(size)[None] / size; y = np.arange(size)[:, None] / size
    if stripe: tone2, n, w = stripe; m = (((x * n) % 1) < w)[..., None] * 1.; a = a * (1 - m) + c(tone2) * m
    if check: tone2, n, w = check; m = ((((x * n) % 1) < w) * .5 + (((y * n) % 1) < w) * .5)[..., None]; a = a * (1 - m) + c(tone2) * m
    if border: tone2, w = border; m = ((np.abs(y - .90) < w) | (np.abs(y - .10) < w))[..., None] * 1.; a = a * (1 - m) + c(tone2) * m
    k = 1 + (rng.random((size, size)) - .5) * weave * 2 + (noise(size, size, 60, rng) - .5) * .10; k = k * (1.04 - .20 * np.asarray(Image.fromarray((rng.random((4, 11)) ** 2 * 255).astype(np.uint8)).resize((size, size), Image.BICUBIC), float) / 255 * np.clip(.25 + y, 0, 1)); return Image.fromarray((a * k[..., None]).clip(0, 255).astype(np.uint8))


def sheet(p, far, mat, half, front, back, folds, depth, seed, thick=.004, cx=0., taper=0., rod=ROD):
    """장대에 걸친 천. 앞뒤로 늘어지고 아래로 갈수록 주름이 깊어진다. 두께가 있는 두 면을 만든다."""
    rng = np.random.default_rng(seed); nx = max(6, round(half * (18 if far else 64))); ny = 4 if far else 11; ph = rng.uniform(0, 6.28, 6)
    # 단면을 따라가는 길이: 앞자락 끝 → 장대 위 → 뒷자락 끝
    S = [('f', front * (1 - i / ny)) for i in range(ny)] + [('r', a) for a in np.linspace(0, math.pi, 4 if far else 9)] + ([('b', back * (i + 1) / ny) for i in range(ny)] if back else [])
    def point(kind, t, u, off):
        r = rod + off
        if kind == 'r': return np.array((cx + u * half, -r * math.cos(t), r * math.sin(t)))
        side = -1 if kind == 'f' else 1; k = min(1, t / .30); w = math.sin(u * folds * 3.1416 + ph[0]) * .65 + math.sin(u * folds * 1.7 * 3.1416 + ph[1]) * .35; gx = u * half * (1 - taper * k * min(1, t)) + depth * .35 * k * math.cos(u * folds * 3.1416 + ph[0])
        hem = .012 * math.sin(u * 5 + ph[2]) * (t / max(front, .01)); return np.array((cx + gx, side * (r + depth * .25 * k) + depth * k * w * (.35 + .65 * min(1, t / .8)), -t + hem))
    U = np.linspace(-1, 1, nx + 1); L = np.linspace(0, 1, len(S))
    for off in ((0,) if thick == 0 else (.0008, .0008 + thick)):
        V = [point(k, t, u, off) for (k, t) in S for u in U]
        if off > .001 or thick == 0: outer = V
        else: inner = V
    F = []; n1 = nx + 1
    for i in range(len(S) - 1):
        for j in range(nx): a, b, c, d = i * n1 + j, i * n1 + j + 1, (i + 1) * n1 + j + 1, (i + 1) * n1 + j; F += [a, b, c, a, c, d]
    UV = [((u + 1) / 2, 1 - v) for v in L for u in U]; p.add(mat, outer, F, UV, smooth=True)
    if thick:
        p.add(mat, inner, [q for i in range(0, len(F), 3) for q in (F[i], F[i + 2], F[i + 1])], UV, smooth=True); m = len(S)
        edge = [list(range(nx + 1)), [(m - 1) * n1 + j for j in range(nx, -1, -1)], [i * n1 for i in range(m - 1, -1, -1)], [i * n1 + nx for i in range(m)]]
        for e in edge:
            k = len(e); V = [inner[i] for i in e] + [outer[i] for i in e]; G = []
            for j in range(k - 1): G += [j, j + 1, k + j + 1, j, k + j + 1, k + j]
            p.add(mat, V, G, [UV[i] for i in e] * 2, smooth=True)


def pegs(p, far, xs, mat='peg'):
    """장대에 끼우는 큰 집게."""
    for x in xs:
        p.loft(mat, [oval((x + t, 0, .002), Y, Z, .024, .025, 8 if far else 16, 2) for t in (-.009, .009)])
        for y in (-1, 1): p.rbox(mat, x - .009, x + .009, y * .020 - .005, y * .020 + .005, -.052, -.008, r=.003, seg=1)


def cloth(p, name, tex): p.mat(name, '#ffffff', .95, tex=tex, double=True)


# ---------------------------------------------------------------- 받침과 장대
@prop('dry_stand', '바닥에 세우는 건조대 기둥 하나. 장대 자리는 높이 1.55 m, 앞뒤 0.32 m 두 곳. 둘을 2.4 m 띄워 놓고 dry_pole 을 건다')
def _(p, far):
    s = 1 if far else 3; n = 8 if far else 16; p.mat('stone', '#ffffff', .95, tex=paint('#918d84', 161, 256, streak=.25, dirt=.6, edge=.12)); p.mat('steel_paint', '#ffffff', .4, .35, tex=paint('#a2a6a4', 162, 128, rust=.35, streak=.2, dirt=.1))
    N = 20 if far else 36; p.loft('stone', [oval((0, 0, z), X, Y, r, r, N, 2.6) for z, r in ((-.02, .185), (.05, .19), (.105, .165), (.12, .145))]); p.path('steel_paint', [(0, 0, .10), (0, 0, 1.60)], .0165, n=n); p.lathe_at('steel_paint', 0, 0, .12, [(.030, 0), (.030, .030), (.018, .045)], n)
    for z, w in ((1.55, .16),):
        p.path('steel_paint', [(0, -w - .035, z + .040), (0, -w - .020, z - .018), (0, -w + .018, z - .022), (0, -.02, z - .022), (0, .02, z - .022), (0, w - .018, z - .022), (0, w + .020, z - .018), (0, w + .035, z + .040)], .007, n=n, bend=.02); p.lathe_at('steel_paint', 0, 0, z - .045, [(.022, 0), (.022, .04)], n)


@prop('dry_bracket', '처마나 벽에 다는 빨랫대 받침 하나. 벽에서 0.24 m와 0.44 m 떨어진 두 자리. 장대 높이가 원점이다')
def _(p, far):
    n = 8 if far else 14; p.mat('steel_paint', '#ffffff', .5, .2, tex=paint('#b1b2ab', 163, 128, rust=.5, streak=.3)); p.rbox('steel_paint', -.022, .022, -.008, 0, -.30, .02, r=.002, seg=1); p.path('steel_paint', [(0, -.006, -.028), (0, -.47, -.028), (0, -.49, .03)], .0085, n=n, bend=.02); p.path('steel_paint', [(0, -.006, -.27), (0, -.33, -.034)], .007, n=n)
    for y in (-.24, -.44): p.ring('steel_paint', (0, y, 0), .026, .006, axis='x', n=9 if far else 16, m=5 if far else 8, a0=130, a1=410)
    if not far:
        for z in (-.01, -.18, -.285):
            with p.at(0, -.008, z, pitch=90): p.lathe('steel_paint', [(.008, 0), (.007, .004), (.001, .005)], n=6)


@prop('dry_pole', '빨래 장대. 길이 3.0 m, 가운데가 원점, 로컬 x 방향')
def _(p, far):
    n = 8 if far else 18; p.mat('steel_paint', '#ffffff', .3, .45, tex=paint('#aab0b1', 164, 128, streak=0, dirt=.1, edge=0)); p.mat('cap', '#476a7c', .5)
    with p.at(-1.5, 0, 0, yaw=0): p.path('steel_paint', [(0, 0, 0), (3., 0, 0)], .0155, n=n)
    for x in (-1, 1): p.path('cap', [(x * 1.47, 0, 0), (x * 1.515, 0, 0)], .0185, n=n)


@prop('dry_bamboo', '대나무 빨래 장대. 길이 3.2 m, 가운데가 원점, 로컬 x 방향')
def _(p, far):
    n = 8 if far else 16; p.mat('cane', '#ffffff', .55, tex=paint('#968256', 165, 256, streak=.2, dirt=.15, edge=0, fade=.2)); K = 10; R = []
    for i in range(K):
        a, b = -1.6 + 3.2 * i / K, -1.6 + 3.2 * (i + 1) / K; r = .0175 - .0004 * i
        for t, k in ((a + .004, 1.), ((a + b) / 2, .96), (b - .006, 1.), (b - .001, 1.13)): R.append(oval((t, 0, .006 * math.sin(i * 1.3)), Y, Z, r * k, r * k, n, 2))
    p.loft('cane', R)


# ---------------------------------------------------------------- 걸린 빨래
@prop('hang_towels', '장대에 건 수건 세 장. 폭 1.15 m')
def _(p, far):
    cloth(p, 'a', fabric('#c8c1b0', 166, border=('#8c5b4a', .025))); cloth(p, 'b', fabric('#7f9aa0', 167, border=('#d2cfc2', .03))); cloth(p, 'c', fabric('#c9a9a0', 168)); p.mat('peg', '#5c7f8a', .5)
    sheet(p, far, 'a', .165, .42, .34, 1.6, .016, 1, cx=-.40); sheet(p, far, 'b', .165, .46, .30, 1.9, .018, 2, cx=-.01); sheet(p, far, 'c', .165, .38, .37, 1.4, .015, 3, cx=.39); pegs(p, far, (-.52, -.28, -.13, .11, .27, .51))


@prop('hang_sheet', '장대에 건 이불보. 폭 1.45 m, 길이 0.95 m')
def _(p, far): cloth(p, 'a', fabric('#c9cbc6', 169, stripe=('#a9b9bf', 9, .28))); p.mat('peg', '#b8b4a6', .5); sheet(p, far, 'a', .72, .95, .82, 4.2, .040, 4, thick=.002); pegs(p, far, (-.66, -.22, .22, .66))


@prop('hang_futon', '난간이나 장대에 건 두툼한 이불. 폭 1.00 m, 앞 0.80 m. 난간 윗면 가운데가 원점이다')
def _(p, far):
    im = np.asarray(fabric('#b4a48c', 170, check=('#8f7564', 5, .3)), float); y, x = np.mgrid[0:256, 0:256] / 256; q = np.minimum(np.abs((x * 4) % 1 - .5), np.abs((y * 6) % 1 - .5)); im = im * (.80 + .20 * np.clip(q * 9, 0, 1))[..., None]; cloth(p, 'a', Image.fromarray(im.clip(0, 255).astype(np.uint8))); p.mat('peg', '#7a93a0', .5)
    sheet(p, far, 'a', .50, .80, .60, 1.3, .018, 5, thick=.050, rod=.024)
    for x in (-.30, .30):
        p.loft('peg', [oval((x + t, 0, .012), Y, Z, .086, .078, 10 if far else 18, 2.4) for t in (-.02, .02)])
        for y in (-1, 1): p.rbox('peg', x - .02, x + .02, y * .084 - .008, y * .084 + .008, -.17, -.0, r=.004, seg=1)


def garment(p, far, mat, rows, depth, folds, seed, collar=None):
    """앞뒤로 나뉜 옷 몸통. rows 는 (z, 왼쪽 x, 오른쪽 x, 두께) 목록이다."""
    rng = np.random.default_rng(seed); ph = rng.uniform(0, 6.28, 3); n = 14 if far else 36; R = []; top = rows[0][0]
    for z, a, b, t in rows:
        c, h = (a + b) / 2, (b - a) / 2; w = np.linspace(0, 2 * math.pi, n, endpoint=False); q = np.sign(np.cos(w)) * np.abs(np.cos(w)) ** .75; k = min(1, (top - z) / .35); wave = depth * k * (np.sin(q * folds + ph[0]) + .5 * np.sin(q * folds * 1.9 + ph[1])); R.append(np.stack([c + h * q, t * np.sin(w) + wave, np.full(n, z) + .006 * np.sin(q * 4 + ph[2]) * k], 1))
    p.loft(mat, R)


def hanger(p, far, half, z=-.085):
    p.path('wire', [(0, .012, .018), (0, -.014, .024), (0, -.020, -.004), (0, 0, -.030), (0, 0, z + .025)], .0022, n=5, bend=.012); p.path('wire', [(0, 0, z + .025), (half, 0, z - .055), (-half, 0, z - .055), (0, 0, z + .025)], .0035, n=5, bend=.02)


def shirt(p, far, mat, seed, half=.215, length=.62, sleeve=.20, drop=.17):
    z = -.085; hanger(p, far, half * .86, z); garment(p, far, mat, [(z, -.065, .065, .030), (z - .018, -.115, .115, .034), (z - .050, -half * .92, half * .92, .036), (z - .12, -half, half, .040), (z - .30, -half * .97, half * .97, .042), (z - .48, -half * .98, half * .98, .040), (z - length, -half * 1.02, half * 1.02, .040)], .017, 5.5, seed); n = 12 if far else 22
    for s in (-1, 1):
        a = np.array((s * half * .80, 0, z - .100)); d = np.array((s * sleeve, 0, -drop)); d2 = d / np.linalg.norm(d); v = np.cross(d2, Y); p.loft(mat, [oval(a + d * t, v, Y, r, h, n, 2.2) for t, r, h in ((-.16, .050, .030), (.04, .064, .034), (.5, .068, .031), (.96, .075, .030), (1., .073, .028))])
    p.loft(mat, [oval((0, -.004, z + q), X, Y, a, b, n, 2) for q, a, b in ((-.010, .078, .038), (.014, .066, .036), (.012, .058, .029), (-.012, .056, .026))], caps=False)


@prop('hang_shirts', '장대에 옷걸이로 건 셔츠 두 벌과 긴 바지. 폭 1.55 m')
def _(p, far):
    p.mat('wire', '#6d8a94', .45, .2); cloth(p, 'a', fabric('#c6c8c4', 171)); cloth(p, 'b', fabric('#8a9a86', 172, check=('#c0b99f', 9, .25))); cloth(p, 'c', fabric('#46566a', 173, weave=.16)); p.mat('peg', '#b56a4c', .5)
    with p.at(-.52, 0, 0, yaw=7): shirt(p, far, 'a', 6)
    with p.at(.04, 0, 0, yaw=-9): shirt(p, far, 'b', 7, half=.225, length=.68, sleeve=.12, drop=.42)
    with p.at(.55, 0, 0, yaw=4):
        garment(p, far, 'c', [(-.030, -.185, .185, .018), (-.075, -.19, .19, .022), (-.285, -.200, .200, .036)], .004, 4, 8)
        for s in (-1, 1): garment(p, far, 'c', [(-.20, s * .1015 - .104, s * .1015 + .104, .036), (-.32, s * .108 - .092, s * .108 + .092, .034), (-.62, s * .115 - .080, s * .115 + .080, .032), (-.94, s * .118 - .077, s * .118 + .077, .030)], .006, 3, 9 + s)
        pegs(p, far, (-.13, .13))


@prop('hang_pinch', '양말과 속수건을 집은 네모 집게 걸이. 폭 0.62 m')
def _(p, far):
    n = 5 if far else 8; p.mat('frame', '#7fa0ab', .5); p.mat('string', '#c7c9c2', .7); cloth(p, 'a', fabric('#c7c5bd', 174, border=('#9a5a50', .03))); cloth(p, 'b', fabric('#4f5a68', 175)); cloth(p, 'c', fabric('#b8a27c', 176, stripe=('#8a6a50', 6, .3))); cloth(p, 'd', fabric('#c3a7a4', 177)); w, d, z = .30, .17, -.27
    p.path('frame', [(0, .012, .020), (0, -.014, .026), (0, -.020, -.004), (0, 0, -.030), (0, 0, -.05)], .004, n=n, bend=.012); p.path('frame', [(0, -d, z), (w, -d, z), (w, d, z), (-w, d, z), (-w, -d, z), (0, -d, z)], .006, n=n, bend=.03)
    for x in (-.10, .10): p.path('frame', [(x, -d, z), (x, d, z)], .0045, n=n)
    for x in (-1, 1):
        for y in (-1, 1): p.path('string', [(0, 0, -.05), (x * w * .95, y * d * .95, z)], .0014, n=3)
    rng = np.random.default_rng(178)
    def clip(x, y): p.path('string', [(x, y, z), (x, y, z - .02)], .0012, n=3); p.rbox('frame', x - .005, x + .005, y - .009, y + .009, z - .060, z - .018, r=.002, seg=1)
    def sock(x, y, m, yaw):
        with p.at(x, y, z - .05, yaw=yaw): p.loft(m, [oval(c, u, v, a, .010, 10 if far else 18, 2) for c, u, v, a in (((0, 0, 0), X, Y, .038), ((0, 0, -.02), X, Y, .040), ((0, 0, -.13), X, Y, .037), ((-.006, 0, -.185), (.85, 0, .52), Y, .043), ((-.045, 0, -.215), (.45, 0, .89), Y, .038), ((-.095, 0, -.228), (.12, 0, .99), Y, .032), ((-.118, 0, -.229), (.05, 0, 1.), Y, .016))])
    for i, (x, y) in enumerate(((-.26, -.17), (-.17, -.17), (.05, -.17), (.14, -.17), (-.30, .02), (.30, -.05))): clip(x, y); sock(x, y, 'bbccad'[i], float(rng.uniform(-35, 35)) + (90 if abs(x) > .28 else 0))
    for x, y, h, t, m in ((-.17, .17, .11, .27, 'a'), (.14, .17, .13, .33, 'd'), (.10, .0, .10, .24, 'c')):
        for s in (-1, 1): clip(x + s * h * .8, y)
        garment(p, far, m, [(z - .045, x - h, x + h, .003), (z - .10, x - h, x + h, .004), (z - .05 - t, x - h * .97, x + h * .97, .004)], .006, 4, int(t * 100))
        # garment 의 두께 축은 y=0 이 기준이라 자리를 옮긴다.
        part = p.parts[m][0]; part[-1][:, 1] += y; part[-2][:, 1] += y; part[-3][:, 1] += y


@prop('laundry_basket', '빨래 바구니와 접힌 수건. 폭 0.46 m, 높이 0.27 m. 색을 주면 바구니에 곱한다')
def _(p, far):
    n = 24 if far else 48; w, d, h = .22, .155, .25; im = np.asarray(paint('#8fa3a0', 179, 256, streak=.0, dirt=.15, edge=0), float); y, x = np.mgrid[0:256, 0:256] / 256; hole = ((np.abs((x * 24) % 1 - .5) < .30) & (np.abs((y * 6) % 1 - .5) < .34) & (y > .12) & (y < .92)); rgba = np.dstack([im, np.where(hole, 0, 255)]).astype(np.uint8); p.mat('mesh_paint', '#ffffff', .5, tex=Image.fromarray(rgba, 'RGBA'), mask=True, double=True); p.mat('rim_paint', '#ffffff', .5, tex=paint('#8fa3a0', 180, 64, streak=0, dirt=.1, edge=0))
    ring = lambda k, z: oval((0, 0, z), X, Y, w * k, d * k, n, 3.2); p.loft('mesh_paint', [ring(.84, .008), ring(.92, .12), ring(1., h)], caps=False); p.loft('rim_paint', [ring(1.0, h - .012), ring(1.05, h - .008), ring(1.06, h + .006), ring(1.02, h + .012), ring(.99, h + .004)], caps=False); p.loft('rim_paint', [ring(.86, 0), ring(.86, .012)])
    for i, t in enumerate((('#c3bdae', 181), ('#8d9fa3', 182), ('#b99a90', 183))): cloth(p, f't{i}', fabric(*t)); z = .05 + .065 * i; p.rbox(f't{i}', -.165 + .012 * i, .15 + .01 * i, -.105, .10 - .008 * i, z, z + .062, r=.026, seg=1 if far else 4)
    p.rbox('t0', -.09, .16, -.08, .09, .245, .285, r=.018, seg=1 if far else 4)
