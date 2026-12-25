"""가게 앞과 골목 구석: 음료 상자, 벤치, 의자, 쓰레기 그물, 고깔, 방수포, 상자, 드럼통."""
import math
import numpy as np
from PIL import Image, ImageDraw
from street_lib import paint, prop, oval, noise, supersample
from street_signs import wear, letters
from street_home import shell

X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)


def planks(tone, seed, size=256):
    """결이 세로로 흐르는 낡은 나무."""
    rng = np.random.default_rng(seed); a = np.asarray(paint(tone, seed, size, streak=.35, dirt=.15, edge=.10, fade=.14), float); g = np.asarray(Image.fromarray((rng.random((3, size // 3)) * 255).astype(np.uint8)).resize((size, size), Image.BICUBIC), float) / 255
    return Image.fromarray((a * (.84 + .28 * g)[..., None]).clip(0, 255).astype(np.uint8))


# ---------------------------------------------------------------- 상자
def crate(p, far, tone, seed, bottles):
    """병 스무 개들이 상자. 옆면에 손잡이 구멍과 살이 있다."""
    w, d, h = .22, .17, .30; m = 'crate_paint'; t = .008; e = 1 if far else 2; p.mat('hollow', '#ffffff', .9, tex=paint('#3a2f22', seed + 1, 64)); r = np.random.default_rng(seed + 5)
    im = np.asarray(paint(tone, seed, 256, streak=.16, dirt=.32, edge=0, fade=.05), float).copy()
    for k in range(90):   # 서로 부딪고 끌려 허옇게 긁힌 자국
        x, y = r.integers(0, 250, 2); L = int(r.integers(6, 46)); lean = r.uniform(-.35, .35); q = np.arange(L); X1 = np.clip(x + q, 0, 255); Y1 = np.clip((y + q * lean).astype(int), 0, 255); im[Y1, X1] = im[Y1, X1] * .80 + np.array([206, 190, 168]) * .20
    p.mat(m, '#ffffff', .5, tex=Image.fromarray(im.clip(0, 255).astype(np.uint8)))
    def wall(put, L):
        """긴 쪽 L 의 옆면 한 장. put(a0, a1, 깊이0, 깊이1, z0, z1) 의 깊이는 바깥 면에서 안쪽으로 잰다."""
        g = .055 if L > .2 else .05
        for a, b, c, z in ((-L, L, .004, .185), (-L, -g, .180, h - .004), (g, L, .180, h - .004), (-g, g, .245, h - .004)): put(a, b, .0, t, c, z)
        for z, k in ((.004, .011), (.176, .010), (h - .013, .013)): put(-L - .004, L + .004, -.005, .002, z, z + k)
        if far: return
        # 손잡이 구멍의 둥근 테, 위 칸의 세로 살, 아래 칸의 이중 살
        put(-g - .006, g + .006, -.0045, t + .003, .181, .190); put(-g - .006, g + .006, -.0045, t + .010, .239, .249)
        for a in (-1, 1): put(a * g - .004, a * g + .004, -.0045, t + .003, .186, .244)
        for a in np.linspace(g + .030, L - .022, 3): [put(q * a - .0035, q * a + .0035, -.0042, .001, .186, h - .012) for q in (-1, 1)]
        n = 7 if L > .2 else 5
        for i in range(n):
            x = -L + .020 + i * (2 * L - .040) / (n - 1); put(x - .0045, x + .0045, -.0046, .001, .014, .177)
        for z in (.030, .150): put(-L + .02, L - .02, -.0024, .001, z, z + .004)
    for y in (-1, 1):
        wall(lambda a0, a1, q0, q1, z0, z1: p.rbox(m, a0, a1, *sorted((y * (d - q0), y * (d - q1))), z0, z1, r=.002, seg=e if q1 > .005 else 1), w)
        wall(lambda a0, a1, q0, q1, z0, z1: p.rbox(m, *sorted((y * (w - q0), y * (w - q1))), a0, a1, z0, z1, r=.002, seg=e if q1 > .005 else 1), d)
        if not far:
            for x in (-1, 1):   # 둥근 모서리 기둥과 쌓을 때 물리는 굽
                p.loft(m, [oval((x * (w - .006), y * (d - .006), z), X, Y, k, k, 16, 2.6) for z, k in ((.0, .008), (.002, .0105), (h - .006, .0105), (h - .003, .009))]); p.rbox(m, *sorted((x * (w - .012), x * (w - .055))), *sorted((y * (d - .012), y * (d - .040))), 0, .012, r=.003, seg=1)
    if far: p.box(m, -w + .004, w - .004, -d + .004, d - .004, .010, .020)
    else:   # 바닥은 물이 빠지는 격자
        for x in np.linspace(-w + .010, w - .010, 16): p.box(m, x - .003, x + .003, -d + .004, d - .004, .010, .020)
        for y in np.linspace(-d + .010, d - .010, 12): p.box(m, -w + .004, w - .004, y - .003, y + .003, .011, .019)
    for k in range(1, 5): x = -w + 2 * w * k / 5; p.box(m, x - .002, x + .002, -d + .004, d - .004, .02, .20)
    for k in range(1, 4): y = -d + 2 * d * k / 4; p.box(m, -w + .004, w - .004, y - .002, y + .002, .02, .20)
    if bottles:
        p.mat('bottle', '#3a2413', .12); p.mat('green', '#2c4a34', .12); p.mat('cap', '#b7ae95', .4, .3); rng = np.random.default_rng(seed); n = 7 if far else 14
        for i in range(5):
            for j in range(4):
                if rng.random() < .22: continue
                x, y = -w + 2 * w * (i + .5) / 5, -d + 2 * d * (j + .5) / 4; b = 'green' if rng.random() < .15 else 'bottle'; p.lathe_at(b, x, y, .021, [(.034, 0), (.036, .004), (.036, .165), (.030, .195), (.016, .235), (.0135, .285), (.0150, .288), (.0150, .298)], n)
                if rng.random() < .3: p.lathe_at('cap', x, y, .315, [(.0165, 0), (.0155, .006), (.012, .008)], n)
    face = supersample((256, 80), lambda q, k: (q.rectangle([0, 0, 256 * k, 80 * k], fill=tone), letters(q, k, 'しおさい', 128, 40, 48, '#d8d2bf')), 2); p.mat('mark', '#ffffff', .55, tex=wear(face, seed + 2, .14, .2, .15))
    if not far: [p.rbox(m, -.126, .126, *sorted((y * d, y * (d + .0056))), .049, .136, r=.002, seg=1) for y in (-1, 1)]
    for y in (-1, 1): p.face('mark', (-y * -.12 if y < 0 else .12, y * (d + .0062), .055), (1 if y < 0 else -1, 0, 0), Z, .24, .075, fit=True)


@prop('crate', '병이 든 노란 음료 상자. 폭 0.45 m, 높이 0.30 m. 위에 다른 상자를 0.30 m 간격으로 쌓는다. 색을 주면 상자에 곱한다')
def _(p, far): crate(p, far, '#b98a2c', 201, True)


@prop('crate_empty', '빈 붉은 음료 상자. 크기는 crate 와 같다')
def _(p, far): crate(p, far, '#93382c', 205, False)


@prop('boxes', '접거나 쌓아 둔 골판지 상자 세 개. 폭 0.75 m, 높이 0.68 m')
def _(p, far):
    s = 1 if far else 2
    def skin(seed, text):
        im = paint('#a88a62', seed, 256, streak=.10, dirt=.35, edge=.12, fade=.09); d = ImageDraw.Draw(im); d.rectangle([0, 0, 255, 255], outline='#8d7250', width=2); d.rectangle([112, 0, 144, 70], fill='#b79f78'); letters(d, 1, text, 128, 150, 38, '#6d4d35'); return im
    for i, t in enumerate(('みかん', '海の幸', 'お茶')): p.mat(f'card{i}', '#ffffff', .95, tex=skin(210 + i, t))
    p.mat('plain', '#ffffff', .95, tex=paint('#9d8059', 214, 256, streak=.05, dirt=.25, edge=.15)); p.rbox('card0', -.36, .10, -.36, -.02, 0, .30, r=.006, seg=s, mats={'+z': 'plain'})
    with p.at(-.14, -.18, .30, yaw=9): p.rbox('card1', -.19, .19, -.14, .14, 0, .24, r=.006, seg=s, mats={'+z': 'plain'}); p.box('plain', -.19, .19, -.004, .004, .2405, .2415)
    with p.at(.25, -.17, 0, yaw=-14):
        p.rbox('card2', -.13, .13, -.14, .14, 0, .26, r=.004, seg=1, skip=('+z',)); p.box('plain', -.125, .125, -.135, .135, .08, .085)
        for o, u, L in (((-.128, .138, .08), X, .256), ((.128, -.138, .08), (-1, 0, 0), .256), ((-.128, -.138, .08), Y, .276), ((.128, .138, .08), (0, -1, 0), .276)): p.face('plain', o, u, Z, L, .18, fit=True)
        for a, b, u, v in (((-.13, -.14, .26), X, (0, -.8, -.6), .26), ((.13, .14, .26), (-1, 0, 0), (0, .25, .97), .26), ((-.13, .14, .26), (0, -1, 0), (-.18, 0, .98), .28), ((.13, -.14, .26), Y, (.78, 0, -.62), .28)):
            p.face('plain', a, b, u, v, .13, fit=True); q = np.array(a) + np.array(b) * v; p.face('plain', q, tuple(-np.array(b, float)), u, v, .13, fit=True)


# ---------------------------------------------------------------- 앉는 것
@prop('bench', '가게 앞 나무 벤치. 폭 1.50 m, 앉는 높이 0.42 m')
def _(p, far):
    s = 1 if far else 2; p.mat('wood', '#ffffff', .85, tex=planks('#8a7458', 215)); p.mat('leg_paint', '#ffffff', .6, .1, tex=paint('#4c5450', 216, 128, rust=.7, streak=.3))
    for y in (-.30, -.19, -.08):
        with p.at(0, y, .405, yaw=90): p.rbox('wood', -.048, .048, -.75, .75, -.018, .016, r=.005, seg=s)
    for x in (-.56, .56):
        p.path('leg_paint', [(x, -.345, 0), (x, -.32, .375), (x, -.06, .375), (x, -.035, 0)], .014, n=7 if far else 12, bend=.05); p.path('leg_paint', [(x, -.33, .15), (x, -.05, .15)], .009, n=6 if far else 10)
    p.path('leg_paint', [(-.56, -.19, .15), (.56, -.19, .15)], .009, n=6 if far else 10)


@prop('stool', '둥근 접이 의자. 앉는 높이 0.45 m. 색을 주면 방석에 곱한다')
def _(p, far):
    n = 16 if far else 34; m = 6 if far else 10; p.mat('seat_paint', '#ffffff', .5, tex=paint('#7a3a34', 217, 128, streak=0, dirt=.1, edge=.0, fade=.12)); p.mat('steel', '#ffffff', .35, .45, tex=paint('#a3a7a5', 218, 64, rust=.3, streak=.1)); p.lathe_at('seat_paint', 0, 0, .405, [(.140, 0), (.158, .006), (.160, .022), (.154, .036), (.130, .046), (.06, .050), (.001, .050)], n); p.lathe_at('steel', 0, 0, .400, [(.150, 0), (.1615, .001), (.1615, .010), (.158, .011)], n)
    for s in (-1, 1): p.path('steel', [(s * .15, -.13 * s, .008), (s * -.12, -.13 * s, .395), (s * -.12, .13 * s, .395), (s * .15, .13 * s, .008), (s * .15, -.13 * s, .008)], .0095, n=m, bend=.03)


# ---------------------------------------------------------------- 골목 구석
@prop('cone', '빨간 고깔. 높이 0.70 m')
def _(p, far):
    n = 16 if far else 36; a = np.asarray(paint('#b8482c', 219, 256, streak=.15, dirt=.35, edge=0, fade=.12), float).copy(); y = np.arange(256) / 256; b = ((y > .20) & (y < .36)) | ((y > .50) & (y < .66)); a[b] = a[b] * .18 + np.array([196, 193, 182]) * .82; p.mat('skin', '#ffffff', .6, tex=Image.fromarray(a.clip(0, 255).astype(np.uint8))); p.mat('base', '#ffffff', .8, tex=paint('#a8432b', 220, 128, streak=0, dirt=.5, edge=.12))
    p.rbox('base', -.19, .19, -.19, .19, 0, .028, r=.008, seg=1 if far else 3); p.lathe_at('base', 0, 0, .026, [(.150, 0), (.146, .012), (.136, .018)], n); p.lathe_at('skin', 0, 0, .040, [(.134, 0), (.030, .640), (.026, .656), (.018, .660), (.016, .640)], n)


@prop('cone_bar', '고깔 두 개 사이에 거는 노랑 검정 막대. 길이 2.0 m. 고깔과 같은 바닥 높이에 놓는다. 로컬 x 방향')
def _(p, far):
    x = np.arange(256)[None] / 256; y = np.arange(64)[:, None] / 64; e = ((x * 1. + y * .0) * 0 + ((y * 9 + x) % 1 < .5))[..., None]; a = np.where(e, np.array([190, 146, 36]), np.array([38, 38, 36])).astype(np.uint8); p.mat('bar', '#ffffff', .5, tex=wear(Image.fromarray(a), 221, .08, .2)); n = 10 if far else 20
    with p.at(-.93, 0, .60): R = [oval((1.86 * t, 0, 0), Y, Z, .017, .017, n, 2) for t in np.linspace(0, 1, 5)]; p.loft('bar', R)
    p.mat('loop', '#26282a', .6)
    for s in (-1, 1): p.lathe_at('loop', s * 1.0, 0, .588, [(.052, 0), (.062, 0), (.062, .024), (.052, .024), (.052, 0)], n + 4); p.path('loop', [(s * .92, 0, .60), (s * .945, 0, .60)], .020, n=n)


@prop('trash_net', '쓰레기봉투 네 개를 덮은 까마귀 그물. 폭 1.45 m, 깊이 0.75 m, 높이 0.50 m')
def _(p, far):
    rng = np.random.default_rng(222); bags = [(-.40, -.40, .23, .36), (.02, -.44, .25, .42), (.42, -.38, .22, .34), (.18, -.22, .20, .38)]; p.mat('bag', '#ffffff', .38, tex=paint('#a9adb0', 223, 256, streak=.25, dirt=.1, edge=0, fade=.22)); p.mat('bag2', '#ffffff', .38, tex=paint('#8e999d', 224, 256, streak=.25, dirt=.1, edge=0, fade=.25)); n = 14 if far else 34
    for i, (cx, cy, r, h) in enumerate(bags):
        R = []; ph = rng.uniform(0, 6.28, 5)
        for t, k in ((0, .72), (.06, .92), (.25, 1.05), (.50, 1.0), (.70, .80), (.84, .42), (.90, .13), (.94, .11), (1., .24), (1.05, .30)):
            w = np.linspace(0, 6.28319, n, endpoint=False); lump = 1 + .07 * np.sin(w * 3 + ph[0] + t * 3) + .05 * np.sin(w * 5 + ph[1] - t * 6) + (.0 if far else .035) * np.sin(w * 11 + ph[2] + t * 2) * (1 + 2 * (t > .6)); R.append(np.stack([cx + r * k * lump * np.cos(w), cy + r * .85 * k * lump * np.sin(w), np.full(n, h * t + .001)], 1))
        p.loft('bag' if i % 2 else 'bag2', R, caps=True)
    # 그물은 봉투 위를 덮는 높이판이다.
    im = Image.new('RGBA', (128, 128), (44, 88, 62, 0)); d = ImageDraw.Draw(im)
    for k in range(0, 129, 16): d.line([(k, 0), (k, 128)], fill=(44, 92, 64, 255), width=2); d.line([(0, k), (128, k)], fill=(52, 102, 72, 255), width=2)
    p.mat('net', '#ffffff', .8, tex=im, mask=True, double=True); nx, ny = (16, 9) if far else (44, 24); gx, gy = np.meshgrid(np.linspace(-.72, .72, nx + 1), np.linspace(-.76, -.02, ny + 1), indexing='ij'); H = np.full(gx.shape, .015)
    for cx, cy, r, h in bags: q = np.sqrt(((gx - cx) / (r * 1.28)) ** 2 + ((gy - cy) / (r * 1.18)) ** 2); H = np.maximum(H, (h * 1.04 + .015) * np.clip(1.22 - q ** 2.2 * .95, 0, 1) ** .8)
    H += .012 * np.sin(gx * 21 + gy * 9) * (H > .03); V = np.stack([gx, gy, H], -1).reshape(-1, 3); F = []; m = ny + 1
    for i in range(nx):
        for j in range(ny): a, b, c, e = i * m + j, (i + 1) * m + j, (i + 1) * m + j + 1, i * m + j + 1; F += [a, b, c, a, c, e]
    run = lambda A, ax: np.concatenate([np.zeros_like(np.take(A, [0], ax)), np.cumsum(np.abs(np.diff(A, axis=ax)), ax)], ax); U = (gx + run(H, 0) * .6) / .34; W = (gy + run(H, 1) * .6) / .34; p.add('net', V, F, np.stack([U.ravel(), W.ravel()], 1), smooth=True); p.mat('rope', '#3f6b4c', .85)
    e = lambda i, j: tuple(V[i * m + j] + (0, 0, .004)); st = 4 if far else 3; loop = [e(i, 0) for i in range(0, nx, st)] + [e(nx, j) for j in range(0, ny, st)] + [e(i, ny) for i in range(nx, 0, -st)] + [e(0, j) for j in range(ny, 0, -st)]; p.path('rope', loop + [loop[0]], .007, n=4 if far else 6, bend=.01)


@prop('trash_board', '벽에 다는 쓰레기 버리는 날 안내판. 폭 0.45 m, 높이 0.60 m. 가운데가 원점')
def _(p, far):
    def go(d, k):
        d.rectangle([0, 0, 360 * k, 480 * k], fill='#dcd9cd'); d.rectangle([0, 0, 360 * k, 84 * k], fill='#3c6a4f'); letters(d, k, 'ごみ収集日', 180, 42, 46, '#e6e3d6')
        for i, (a, b, c) in enumerate((('燃えるごみ', '月・木', '#9b4a38'), ('資源ごみ', '水', '#3f6c86'), ('燃えないごみ', '第2金', '#6d6a58'))): y = 112 + i * 84; d.rounded_rectangle([18 * k, y * k, 342 * k, (y + 68) * k], 8 * k, outline=c, width=3 * k); d.rectangle([18 * k, y * k, 30 * k, (y + 68) * k], fill=c); letters(d, k, a, 126, y + 34, 27, '#3f3d38'); letters(d, k, b, 280, y + 34, 32, c)
        letters(d, k, '朝8時までに出してください', 180, 388, 23, '#8d3a30'); letters(d, k, '朝霧坂下 町内会', 180, 438, 24, '#4a4842')
    p.mat('board', '#ffffff', .5, tex=wear(supersample((360, 480), go), 225, .12, .30, .10)); p.mat('back', '#85898a', .5, .3); p.plate('board', 0, -.012, -.30, .45, .60, t=.006, back_mat='back'); p.mat('bolt', '#6d6f6d', .4, .5)
    for x in (-.20, .20):
        for z in (-.275, .275):
            with p.at(x, -.012, z, pitch=90): p.lathe('bolt', [(.007, 0), (.006, .003), (.001, .004)], n=8)


@prop('tarp', '파란 방수포로 덮고 벽돌로 누른 짐. 폭 1.30 m, 깊이 0.75 m, 높이 0.72 m. 색을 주면 방수포에 곱한다')
def _(p, far):
    im = np.asarray(paint('#3f6687', 226, 256, streak=.12, dirt=.18, edge=0, fade=.14), float); g = np.arange(256); im = im * (1 - .06 * ((g % 8) < 2))[None, :, None] * (1 - .06 * ((g % 8) < 2))[:, None, None]; p.mat('sheet_paint', '#ffffff', .45, tex=Image.fromarray(im.clip(0, 255).astype(np.uint8)), double=True); nx, ny = (20, 12) if far else (60, 36); rng = np.random.default_rng(227)
    gx, gy = np.meshgrid(np.linspace(-.65, .65, nx + 1), np.linspace(-.77, -.02, ny + 1), indexing='ij'); H = np.full(gx.shape, .012); step = lambda v, a, b, s: np.clip((v - a) / s, 0, 1) * np.clip((b - v) / s, 0, 1)
    for a, b, c, d, h in ((-.52, .05, -.63, -.04, .70), (-.05, .54, -.60, -.04, .46)): k = step(gx, a - .05, b + .05, .13) * step(gy, c - .05, .2, .13); H = np.maximum(H, h * k ** .7)
    fold = np.sin(gx * 26 + 3 * np.sin(gy * 5)) * .5 + np.sin(gx * 11 + gy * 17) * .5; slope = np.hypot(*np.gradient(H)); H = H + fold * (.006 + .22 * slope * (not far) * .4); H = np.maximum(H, .004); dx = -np.gradient(H, axis=0) * .10; V = np.stack([gx + dx, gy - np.clip(np.gradient(H, axis=1), 0, .2) * .15, H], -1).reshape(-1, 3); F = []; m = ny + 1
    for i in range(nx):
        for j in range(ny): a, b, c, e = i * m + j, (i + 1) * m + j, (i + 1) * m + j + 1, i * m + j + 1; F += [a, b, c, a, c, e]
    p.add('sheet_paint', V, F, np.stack([(gx.ravel() + .65) / .65, (gy.ravel() + .77) / .65], 1), smooth=True); p.mat('brick', '#ffffff', .95, tex=paint('#7f4c3a', 228, 128, streak=.1, dirt=.4, edge=.2, fade=.15)); p.mat('stone', '#ffffff', .95, tex=paint('#8b887f', 229, 128, streak=.1, dirt=.4, edge=.2))
    for x, y, a, q, z in ((-.52, -.72, 8, 'brick', .012), (.02, -.73, -12, 'brick', .012), (.50, -.70, 20, 'stone', .012), (-.25, -.30, 30, 'brick', .715), (.60, -.20, 85, 'brick', .02)):
        with p.at(x, y, z, yaw=a): p.rbox(q, -.105, .105, -.05, .05, 0, .06, r=.006, seg=1 if far else 2)


@prop('drum', '빗물을 받는 파란 플라스틱 통. 지름 0.56 m, 높이 0.88 m. 색을 주면 통에 곱한다')
def _(p, far):
    n = 24 if far else 52; p.mat('drum_paint', '#ffffff', .5, tex=paint('#40607c', 230, 512, streak=.25, dirt=.45, edge=0, fade=.10)); p.mat('water', '#1f2a28', .05); p.mat('in_paint', '#ffffff', .7, tex=paint('#2c4354', 231, 64)); prof = [(.235, 0), (.250, .012), (.262, .05)]
    for z in (.25, .55): prof += [(.270, z - .03), (.280, z - .015), (.280, z + .015), (.270, z + .03)]
    shell(p, 'drum_paint', 'in_paint', prof + [(.262, .80), (.268, .835), (.280, .845), (.280, .870), (.272, .880)], n); p.add('water', [(0, 0, .80)] + [tuple(v) for v in oval((0, 0, .80), X, Y, .258, .258, n, 2)], sum(([0, 1 + j, 1 + (j + 1) % n] for j in range(n)), []), [(.5, .5)] * (n + 1))
    p.mat('tap', '#8d7a4e', .4, .5); p.path('tap', [(0, -.255, .13), (0, -.32, .13), (0, -.335, .095)], .011, n=6 if far else 12, bend=.02)
