"""산 위 호텔 앞마당의 물건과 학교 계단 발치등. 천 걸상, 한 몸 플라스틱 의자와 탁자, 재떨이 탁자, 파라솔 셋, 보를 씌운 탁자, 분필 안내판.

거리 사진 F101·F104·F108·F110(앞마당)과 N067(계단 발치등)에서 읽은 짜임을 따른다. 상표는 비우고 글은 지어냈다.
바닥이 z=0, 앞이 -y 이다.
"""
import math
import numpy as np
from PIL import ImageDraw
from street_lib import paint, prop, oval, supersample
from street_meter import font
from street_stone import stone_skin

X, Y, Z = np.eye(3)


def sheet(p, mat, f, nu, nv, both=True, tile=(1, 1)):
    """f(u, v) 로 준 자리에 천이나 얇은 판 한 장을 깐다."""
    V = [tuple(f(i / nu, j / nv)) for j in range(nv + 1) for i in range(nu + 1)]; T = [(i / nu * tile[0], (1 - j / nv) * tile[1]) for j in range(nv + 1) for i in range(nu + 1)]; k = nu + 1
    F = sum(([j * k + i, j * k + i + 1, (j + 1) * k + i + 1, j * k + i, (j + 1) * k + i + 1, (j + 1) * k + i] for j in range(nv) for i in range(nu)), [])
    p.add(mat, V, F, T, smooth=True)
    if both: p.add(mat, V, sum(([F[i], F[i + 2], F[i + 1]] for i in range(0, len(F), 3)), []), T, smooth=True)


def bar(p, mat, line, sizes, n, e=3.2):
    """자리마다 폭과 두께가 다른 납작한 살. sizes 는 (옆 반폭, 앞뒤 반두께)."""
    L = [np.asarray(q, float) for q in line]; R = []
    for i, c in enumerate(L):
        t = L[min(i + 1, len(L) - 1)] - L[max(i - 1, 0)]; t /= np.linalg.norm(t); v = np.cross(t, X); v = v / np.linalg.norm(v) if np.linalg.norm(v) > .2 else Y
        u = np.cross(v, t); R.append(oval(c, u, v, sizes[i][0], sizes[i][1], n, e))
    p.loft(mat, R)


@prop('sling_chair', '굵은 알루미늄 관을 한 줄로 휜 마당 의자. 폭 0.62 m, 깊이 0.72 m, 높이 0.94 m. 격자무늬 천 자리와 엮은 등판. 색을 주면 천에만 곱한다. 바닥 가운데가 원점, 앞이 -y')
def _(p, far):
    n = 5 if far else 12
    p.mat('tube', '#ffffff', .38, .55, tex=paint('#8f979d', 4801, 128, streak=.05, dirt=.10, edge=.0, fade=.08)); p.mat('joint', '#d8d9d4', .5)
    def check(d, k):
        for i in range(8):
            for j in range(8): d.rectangle([32 * i * k, 32 * j * k, (32 * i + 32) * k, (32 * j + 32) * k], fill=('#eef0ec', '#8f9896', '#cfd4d1')[(i + j) % 2 + (0 if (i + j) % 2 else (i * j) % 2 * 2)])
        for i in range(17): d.line([(16 * i * k, 0), (16 * i * k, 256 * k)], fill='#5a6263', width=2 * k); d.line([(0, 16 * i * k), (256 * k, 16 * i * k)], fill='#5a6263', width=2 * k)
    p.mat('sling_paint', '#ffffff', .85, tex=supersample((256, 256), check, 2))
    def weave(d, k):
        d.rectangle([0, 0, 192 * k, 192 * k], fill='#2f2a25')
        for i in range(16):
            for j in range(24):
                x, y = 12 * i + (6 if j % 2 else 0), 8 * j; c = ('#6f665a', '#5d554b', '#7b7265')[(i * 7 + j * 3) % 3]; d.rounded_rectangle([x * k, (y + 1) * k, (x + 11) * k, (y + 7) * k], 2 * k, fill=c)
    p.mat('wicker', '#ffffff', .9, tex=supersample((192, 192), weave, 2))
    half = [(.285, -.30, .012), (.285, -.285, .56), (.283, -.24, .635), (.275, -.02, .655), (.262, .17, .70), (.225, .300, .83)]
    arch = [(.225 * math.cos(a), .300 + .045 * math.sin(a), .83 + .11 * math.sin(a)) for a in np.linspace(0, math.pi, 6 if far else 12)[1:-1]]
    p.path('tube', half + arch + [(-x, y, z) for x, y, z in reversed(half)], .0165, n=n, bend=.05, steps=3 if far else 5)
    for s in (-1, 1):
        p.path('tube', [(s * .262, .15, .675), (s * .270, .20, .42), (s * .285, .36, .012)], .0145, n=n, bend=.08, steps=3 if far else 5)
        p.path('tube', [(s * .268, -.285, .395), (s * .262, .215, .355)], .012, n=n)
        for y in (-.30, .36): p.lathe_at('joint', s * .285, y, 0, [(.001, 0), (.019, .001), (.019, .022), (.001, .023)], 6 if far else 12)
        if not far:
            for a, b in (((s * .283, -.24, .634), (s * .281, -.19, .640)), ((s * .264, .14, .690), (s * .258, .19, .708))): p.path('joint', [a, b], .0185, n=n)
    p.path('tube', [(-.268, -.285, .395), (.268, -.285, .395)], .012, n=n); p.path('tube', [(-.262, .215, .355), (.262, .215, .355)], .012, n=n)
    # 처진 천 자리와 엮은 등
    sheet(p, 'sling_paint', lambda u, v: ((u - .5) * .50, -.290 + .50 * v, .408 - .04 * v - .050 * math.sin(math.pi * v) * (.5 + .5 * math.sin(math.pi * u))), 3 if far else 8, 4 if far else 10)
    sheet(p, 'wicker', lambda u, v: ((u - .5) * (.50 - .10 * v ** 2), .215 + .115 * v + .025 * math.sin(math.pi * u), .37 + .53 * v + .035 * v * math.sin(math.pi * u)), 3 if far else 8, 3 if far else 8, tile=(1, 1.1))
    if far: return
    for i in range(7): x = -.216 + .072 * i; p.path('joint', [(x, -.275, .400), (x, -.300, .394), (x + .004, -.296, .368)], .004, n=5)


@prop('mono_chair', '한 몸으로 찍은 플라스틱 팔걸이의자. 폭 0.60 m, 깊이 0.56 m, 높이 0.80 m. 벌어진 다리와 살이 갈라진 등. 색을 주면 전체에 곱한다. 바닥 가운데가 원점, 앞이 -y')
def _(p, far):
    n = 8 if far else 16; p.mat('shell_paint', '#ffffff', .42, tex=paint('#e9e7e4', 4811, 256, streak=.05, dirt=.14, edge=.03, fade=.10))
    # 가운데가 살짝 꺼진 자리판과 앞으로 말린 끝
    seat = lambda u, v: ((u - .5) * (.47 - .05 * v), -.235 + .44 * v, .425 - .012 * v - .022 * math.sin(math.pi * u) * math.sin(math.pi * min(1, v * 1.1)) - .030 * max(0, .12 - v) / .12)
    sheet(p, 'shell_paint', seat, 6 if far else 12, 6 if far else 12)
    for s in (-1, 1):
        p.path('shell_paint', [(s * .235, -.225, .400), (s * .212, .20, .400)], .017, n=6 if far else 10)
        # 앞다리는 팔걸이까지 한 줄로 이어진다
        bar(p, 'shell_paint', [(s * .290, -.265, 0), (s * .268, -.245, .20), (s * .248, -.225, .40), (s * .262, -.215, .54), (s * .275, -.165, .625), (s * .280, -.02, .645), (s * .268, .14, .655), (s * .235, .235, .690)], [(.022, .020), (.028, .024), (.034, .032), (.026, .028), (.028, .016), (.030, .012), (.026, .012), (.018, .012)], n)
        bar(p, 'shell_paint', [(s * .262, .300, 0), (s * .235, .245, .22), (s * .208, .200, .42), (s * .205, .245, .62), (s * .195, .300, .76)], [(.020, .020), (.026, .024), (.030, .024), (.024, .012), (.022, .010)], n)
        bar(p, 'shell_paint', [(s * .238, -.232, .385), (s * .15, -.240, .392), (0, -.242, .394)], [(.02, .016)] * 3, n)
    # 등: 위 테와 세 갈래 살
    top = [(.205 * math.cos(a), .298 + .022 * math.sin(a), .745 + .050 * math.sin(a)) for a in np.linspace(0, math.pi, 7 if far else 13)]; p.path('shell_paint', top, .020, n=6 if far else 10, bend=.02, steps=3)
    for i in range(5):
        x = -.128 + .064 * i; bar(p, 'shell_paint', [(x * .92, .200, .415), (x, .235, .56), (x * 1.02, .285, .70), (x, .310, .785 - .10 * x * x / .016 * .12)], [(.021, .006), (.022, .007), (.022, .007), (.020, .008)], n)
    p.path('shell_paint', [(-.200, .212, .47), (0, .222, .465), (.200, .212, .47)], .012, n=6 if far else 10, bend=.05)


@prop('mono_table', '한 몸으로 찍은 네모 플라스틱 탁자. 폭 0.72 m, 높이 0.70 m. 가운데 파라솔 구멍. 색을 주면 전체에 곱한다. 바닥 가운데가 원점')
def _(p, far):
    n = 8 if far else 14; p.mat('shell_paint', '#ffffff', .42, tex=paint('#e9e7e4', 4821, 256, streak=.06, dirt=.16, edge=.03, fade=.12)); p.mat('gap', '#2a2526', .9)
    p.rbox('shell_paint', -.36, .36, -.36, .36, .672, .700, r=.012, seg=1 if far else 3); p.rbox('shell_paint', -.325, .325, -.325, .325, .625, .676, r=.008, seg=1)
    for x in (-1, 1):
        for y in (-1, 1): bar(p, 'shell_paint', [(x * .325, y * .325, 0), (x * .310, y * .310, .35), (x * .292, y * .292, .66)], [(.022, .022), (.028, .028), (.036, .036)], n)
    p.lathe_at('gap', 0, 0, .7005, [(.026, 0), (.001, .0005)], 8 if far else 20)
    if far: return
    for i in range(1, 6): q = -.36 + .12 * i; p.box('gap', q - .0015, q + .0015, -.30, .30, .6995, .7006)


@prop('cloth_table', '보를 씌운 탁자. 폭 0.95 m, 깊이 0.70 m, 높이 0.72 m. 네 귀가 길게 늘어진다. 색을 주면 보에만 곱한다. 바닥 가운데가 원점')
def _(p, far):
    p.mat('leg', '#6d5038', .75); p.mat('cloth_paint', '#ffffff', .92, tex=paint('#f0eee6', 4831, 256, streak=.05, dirt=.10, edge=.0, fade=.05))
    for x in (-1, 1):
        for y in (-1, 1): p.rbox('leg', x * .41 - .02, x * .41 + .02, y * .29 - .02, y * .29 + .02, 0, .70, r=.003, seg=1)
    A, B, H = .475, .350, .715; N = 32 if far else 112; per = []
    for i in range(N):
        t = i / N * 4; k = int(t); f = t - k; a, b = [((-A, -B), (A, -B)), ((A, -B), (A, B)), ((A, B), (-A, B)), ((-A, B), (-A, -B))][k]
        per.append((a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f, [(0, -1), (1, 0), (0, 1), (-1, 0)][k], f))
    rows = (0, .012, .05, .30, .65, 1.); V = []; T = []
    for j, r in enumerate(rows):
        for x, y, (nx, ny), f in per:
            c = abs(f - .5) * 2; corner = c ** 6; drop = .22 + .15 * c ** 3; fold = .016 * r * math.sin(f * math.pi * 7) * (1 - corner); out = (.012 + .035 * r) * (1 - corner) + fold; ex, ey = math.copysign(.055 * r * corner, x), math.copysign(.055 * r * corner, y)
            o = 0 if j == 0 else out if j > 1 else .006; V.append((x + nx * o + (ex if j > 1 else 0), y + ny * o + (ey if j > 1 else 0), H - (0 if j == 0 else drop * r))); T.append((x + .5 + nx * drop * r, y + .5 + ny * drop * r))
    F = []
    for j in range(len(rows) - 1):
        for i in range(N): a, b = j * N + i, j * N + (i + 1) % N; F += [a, b + N, b, a, a + N, b + N]
    p.add('cloth_paint', V, F, T, smooth=True); p.add('cloth_paint', V, sum(([F[i], F[i + 2], F[i + 1]] for i in range(0, len(F), 3)), []), T, smooth=True)
    p.add('cloth_paint', [(-A, -B, H), (A, -B, H), (A, B, H), (-A, B, H)], [0, 1, 2, 0, 2, 3], [(0, 0), (1, 0), (1, .74), (0, .74)])


@prop('tray_table', '노란 뚜껑 상자를 올린 접이 다리 탁자. 폭 0.46 m, 깊이 0.34 m, 높이 0.56 m. 뚜껑에 둥근 구멍 다섯. 바닥 가운데가 원점, 앞이 -y')
def _(p, far):
    n = 5 if far else 10; p.mat('yellow', '#ffffff', .5, tex=paint('#d9a93a', 4841, 256, streak=.08, dirt=.22, edge=.08, fade=.14)); p.mat('lid', '#ffffff', .6, tex=paint('#d2c078', 4842, 256, streak=.05, dirt=.30, edge=.06, fade=.10)); p.mat('gap', '#2a2320', .95); p.mat('note', '#e9ebe8', .6); p.mat('blue', '#3f86b8', .6)
    ring = lambda k, z, d=0.: oval((0, 0, z), X, Y, .215 * k + d, .155 * k + d, 12 if far else 32, 6.)
    p.loft('yellow', [ring(.93, .365), ring(1., .515), ring(1., .520, .012), ring(1., .540, .012)]); p.loft('lid', [ring(.985, .538), ring(.98, .552), ring(.955, .556)])
    for x, y in ((0, 0), (-.105, -.062), (.105, -.062), (-.105, .062), (.105, .062)): p.lathe_at('gap', x, y, .5562, [(.024, 0), (.001, .0006)], 8 if far else 16)
    for x in (-1, 1): p.path('yellow', [(x * .20, -.205, .010), (x * .185, .150, .45)], .011, n=n); p.path('yellow', [(x * .175, .205, .010), (x * .16, -.150, .45)], .011, n=n)
    for y in (-.205, .205): p.path('yellow', [(-.2 if y < 0 else -.175, y, .010), (.2 if y < 0 else .175, y, .010)], .011, n=n)
    if far: return
    with p.at(0, -.165, .12, pitch=22): p.rbox('note', -.095, .095, -.012, -.008, 0, .235, r=.002, seg=1); p.box('blue', -.045, .045, -.0132, -.012, .130, .210); [p.box('blue', -.065, .065, -.0130, -.012, z, z + .007) for z in (.050, .072, .094)]


def canopy(p, far, R, top, two):
    """여덟 폭 파라솔 천. two 면 한 폭 걸러 흰 천이다."""
    p.mat('panel_paint', '#ffffff', .85, tex=paint('#f0eeea', 4851, 128, streak=.08, dirt=.10, edge=.0, fade=.06)); p.mat('white', '#ffffff', .85, tex=paint('#e4e3dc', 4852, 128, streak=.08, dirt=.14, edge=.0, fade=.0)); m, q = (2, 4) if far else (5, 9)
    for k in range(8):
        def f(u, v, k=k):
            a = 2 * math.pi * (k + u) / 8; s = math.sin(math.pi * u); r = R * v * (1 - .055 * s * v); return (r * math.cos(a), r * math.sin(a), top - .40 * R * v ** 1.75 + .012 * s * v)
        def hem(u, v, k=k): x, y, z = f(u, 1.); w = 1 + .004 * math.sin(u * 12.); return (x * w, y * w, z - .085 * v - .018 * abs(math.sin(math.pi * u * 2)) * v)
        mat = 'white' if two and k % 2 else 'panel_paint'; sheet(p, mat, lambda u, v: f(u, 1 - v), m, q); sheet(p, mat, lambda u, v: hem(u, 1 - v), m, 1)
        a = 2 * math.pi * k / 8
        if not far: p.path('pole', [(.02 * math.cos(a), .02 * math.sin(a), top - .012)] + [(R * v * math.cos(a), R * v * math.sin(a), top - .012 - .40 * R * v ** 1.75) for v in (.3, .55, .8, .99)], .0035, n=4); p.path('pole', [(.024 * math.cos(a), .024 * math.sin(a), top - .42), (R * .52 * math.cos(a), R * .52 * math.sin(a), top - .014 - .40 * R * .52 ** 1.75)], .003, n=4)


def stand(p, far, top):
    n = 6 if far else 14; p.mat('pole', '#d3d2ca', .4, .3); p.mat('base', '#ffffff', .7, tex=paint('#b9b7ae', 4853, 128, streak=.08, dirt=.30, edge=.06)); p.path('pole', [(0, 0, .05), (0, 0, top + .05)], .017, n=n); p.lathe_at('pole', 0, 0, top + .03, [(.001, 0), (.022, .004), (.016, .030), (.001, .050)], n)
    p.loft('base', [oval((0, 0, z), X, Y, r, r, 12 if far else 28, 4.) for z, r in ((0, .20), (.05, .205), (.10, .185), (.125, .12))]); p.lathe_at('base', 0, 0, .12, [(.040, 0), (.034, .16), (.026, .165)], n)


for _key, _two, _note in (('parasol_two', True, '한 폭 걸러 흰 천을 댄'), ('parasol_one', False, '한 가지 천의')):
    @prop(_key, f'펼친 파라솔. {_note} 여덟 폭. 지름 2.2 m, 높이 2.2 m. 색을 주면 물들인 폭에 곱한다. 바닥 가운데가 원점')
    def _(p, far, two=_two): stand(p, far, 2.12); canopy(p, far, 1.10, 2.13, two)


@prop('parasol_shut', '접어 둔 파라솔. 높이 2.0 m. 한 폭 걸러 흰 천이 주름져 내려오고 끈으로 묶었다. 색을 주면 물들인 폭에 곱한다. 바닥 가운데가 원점')
def _(p, far):
    stand(p, far, 1.95); p.mat('panel_paint', '#ffffff', .85, tex=paint('#f0eeea', 4861, 128, streak=.12, dirt=.12, edge=.0, fade=.06)); p.mat('white', '#ffffff', .85, tex=paint('#dfded6', 4862, 128, streak=.12, dirt=.16, edge=.0)); m, q = (2, 5) if far else (8, 14)
    for k in range(8):
        def f(u, v, k=k):
            a = 2 * math.pi * (k + u + .10 * v * math.sin(k * 2.1)) / 8; g = abs(math.sin(math.pi * u)); r = .020 + .21 * v ** .8 * (.55 + .45 * g ** .7) * (1 - .30 * math.exp(-((v - .62) / .10) ** 2)); return (r * math.cos(a), r * math.sin(a), 1.95 - 1.12 * v - .05 * v * g)
        sheet(p, 'white' if k % 2 else 'panel_paint', lambda u, v: f(u, 1 - v), m, q)
    p.lathe_at('white', 0, 0, 1.95 - 1.12 * .62 - .045, [(.130, 0), (.138, .008), (.138, .040), (.130, .048)], 12 if far else 24)


@prop('chalk_easel', '분홍 테를 두른 분필 안내판. 폭 0.68 m, 높이 1.20 m. 아래에 옅은 판을 덧댔고 뒤 받침다리로 기대선다. 글은 ようこそ 駐車場 鍵は受付へ. 바닥 가운데가 원점, 앞이 -y')
def _(p, far):
    p.mat('frame', '#ffffff', .6, tex=paint('#b2486a', 4871, 128, streak=.10, dirt=.16, edge=.12)); p.mat('pale', '#ffffff', .7, tex=paint('#a9c4b4', 4872, 256, streak=.10, dirt=.30, edge=.08, fade=.20)); p.mat('wood', '#5b4636', .85)
    im = paint('#26292a', 4873, 512, streak=.10, dirt=.10, edge=.02, fade=.18).convert('RGB').resize((1160, 1680)); d = ImageDraw.Draw(im); rng = np.random.default_rng(4874)
    for t, y, s, c in (('ようこそ', 330, 210, '#e9c6d2'), ('駐車場', 760, 290, '#eeeee6'), ('鍵は受付へ', 1180, 165, '#cfe0b8'), ('お願いします', 1400, 135, '#e9e7dd')): d.text((580, y), t, font=font(s), fill=c, anchor='mm')
    d.line([(180, 965), (980, 950)], fill='#e9c6d2', width=9)
    a = np.asarray(im, float); g = rng.random((420, 290)); from PIL import Image; g = np.asarray(Image.fromarray((g * 255).astype(np.uint8)).resize((1160, 1680)), float)[..., None] / 255; base = np.array([38, 41, 42]); im = Image.fromarray((base + (a - base) * (.62 + .45 * g)).clip(0, 255).astype(np.uint8)).resize((580, 840), Image.LANCZOS)
    p.mat('chalk', '#ffffff', .9, tex=im)
    with p.at(0, -.09, 0, pitch=-7):
        p.rbox('frame', -.34, .34, -.012, .014, .29, 1.20, r=.004, seg=1); p.rbox('frame', -.34, -.295, -.022, .014, .29, 1.20, r=.005, seg=1); p.rbox('frame', .295, .34, -.022, .014, .29, 1.20, r=.005, seg=1); p.rbox('frame', -.30, .30, -.022, .0, 1.155, 1.20, r=.005, seg=1)
        p.plate('chalk', 0, -.0126, .30, .592, .857); p.rbox('pale', -.33, .33, -.026, -.012, .0, .295, r=.003, seg=1)
        for x in (-.31, .31): p.rbox('wood', x - .016, x + .016, -.012, .016, 0, .30, r=.002, seg=1)
    for x in (-.27, .27): p.path('wood', [(x, .035, 1.10), (x, .230, .0)], .012, n=4 if far else 6)
    p.path('wood', [(-.27, .170, .32), (.27, .170, .32)], .008, n=4)


@prop('foot_lamp', '계단 옆 발치등. 폭 0.30 m, 높이 0.66 m. 붉은 벽돌빛 받침에 네모뿔 지붕을 얹은 잿빛 등롱이고 네 면에 마름모 살창이 있다. 받침은 바닥 밑 0.2 m 까지 이어진다. 바닥 가운데가 원점')
def _(p, far):
    p.mat('clay', '#ffffff', .92, tex=stone_skin('#8d5549', 4881, 256, .22, .16)); p.mat('metal', '#ffffff', .55, .25, tex=paint('#9aa0a1', 4882, 256, streak=.16, dirt=.22, edge=.12, fade=.10)); p.mat('dark', '#1f2626', .5); W = .150
    p.rbox('clay', -W + .006, W - .006, -W + .006, W - .006, -.20, .215, r=.006, seg=1); p.rbox('clay', -W - .004, W + .004, -W - .004, W + .004, .205, .300, r=.006, seg=1)
    p.rbox('dark', -W + .022, W - .022, -W + .022, W - .022, .298, .560, r=.002, seg=1)
    for x in (-1, 1):
        for y in (-1, 1): a, b = sorted((x * W, x * (W - .034))); c, e = sorted((y * W, y * (W - .034))); p.rbox('metal', a, b, c, e, .298, .562, r=.004, seg=1)
    for k in range(4):
        with p.at(0, 0, 0, yaw=90 * k):
            w = W - .032; y = -W + .010; p.rbox('metal', -w, w, y - .008, y + .014, .298, .326, r=.003, seg=1); p.rbox('metal', -w, w, y - .008, y + .014, .534, .562, r=.003, seg=1); z = .430; h = .104; r = .0045; n = 4 if far else 6
            for a in (h, h * .56): p.path('metal', [(0, y, z + a), (a * w / h, y, z), (0, y, z - a), (-a * w / h, y, z), (0, y, z + a)], r, n=n, bend=1e-4)
            if far: continue
            q = h * .30; p.path('metal', [(-q, y, z - q), (q, y, z - q), (q, y, z + q), (-q, y, z + q), (-q, y, z - q)], r * .9, n=n, bend=1e-4)
            for s in (-1, 1): p.path('metal', [(s * w, y, z + h), (s * w * .28, y, z + h * .28)], r * .9, n=n); p.path('metal', [(s * w, y, z - h), (s * w * .28, y, z - h * .28)], r * .9, n=n)
    # 네모뿔 지붕
    e = W + .016; p.rbox('metal', -e, e, -e, e, .560, .578, r=.004, seg=1); V = []; F = []; T = []
    for k in range(4): c, s = math.cos(k * math.pi / 2), math.sin(k * math.pi / 2); R = lambda x, y: (c * x - s * y, s * x + c * y); i = len(V); V += [(*R(-e, -e), .577), (*R(e, -e), .577), (0, 0, .660)]; F += [i, i + 1, i + 2]; T += [(0, 1), (1, 1), (.5, .3)]
    p.add('metal', V, F, T); p.lathe_at('metal', 0, 0, .650, [(.012, 0), (.012, .010), (.001, .018)], 6 if far else 12)
