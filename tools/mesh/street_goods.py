"""가게 앞과 길가에 선 물건. 생선 가게 앞 진열장·냉장고·의자, 소화 호스함, 두 짝 철제함, 뚜껑 달린 물건함.

상점가 어귀 생선 가게(N360), 육교 북쪽 광장(N198), 역 앞길(N311), 서쪽 큰길(N365) 거리 사진에서 읽은 짜임을 따른다.
글은 모두 지어냈다. 바닥이 z=0, 앞이 -y 이고, 뒤를 벽에 붙이는 것은 뒷면이 y=0 이다.
"""
import math
import numpy as np
from street_lib import paint, prop, supersample
from street_meter import font


def hexa(rng, *tints): return tints[int(rng.integers(len(tints)))]


def food(seed, trays=7):
    """팩에 담긴 반찬과 생선 토막이 줄지은 선반을 위에서 비스듬히 본 그림."""
    rng = np.random.default_rng(seed)
    def go(d, k):
        d.rectangle([0, 0, 512 * k, 128 * k], fill='#b9bcb6'); w = 512 / trays
        for i in range(trays):
            x = w * i + 6; d.rounded_rectangle([x * k, 14 * k, (x + w - 12) * k, 116 * k], 8 * k, fill=hexa(rng, '#e6e7e1', '#dfe0d8', '#2f2d2b', '#d9dcd2'))
            tone = (('#a4522d', '#b8683a', '#8d4526'), ('#c98f6a', '#d9a884', '#b67a58'), ('#6f8a45', '#8aa25a', '#58713a'), ('#8fa0a8', '#aab7bb', '#75858d'), ('#c9a14a', '#d9b765', '#b0883a'))[int(rng.integers(5))]
            for _ in range(16):
                a, b = x + 10 + rng.random() * (w - 42), 24 + rng.random() * 66; d.ellipse([a * k, b * k, (a + 12 + rng.random() * 12) * k, (b + 8 + rng.random() * 10) * k], fill=hexa(rng, *tone))
            d.rectangle([(x + w * .52) * k, 88 * k, (x + w - 16) * k, 110 * k], fill='#f1efe6'); d.line([(x + w * .56) * k, 97 * k, (x + w - 22) * k, 97 * k], fill='#b3372c', width=3 * k)
    return supersample((512, 128), go, 2)


@prop('fish_showcase', '생선 가게 앞의 냉장 진열장. 폭 1.06 m, 깊이 0.60 m, 높이 1.15 m. 앞 유리가 둥글게 휘고 세 단에 반찬 팩이 놓였다. 아래는 무딘 스테인리스. 뒷면이 y=0')
def _(p, far):
    W, D = .53, .60; n = 3 if far else 10
    p.mat('steel', '#ffffff', .42, .45, tex=paint('#8b8782', 4501, 256, streak=.10, dirt=.16, edge=.04)); p.mat('frame', '#2c2a28', .4, .3); p.mat('shelf', '#c9ccc6', .4); p.mat('dark', '#1d1c1b', .9); p.mat('lamp', '#f4f3ea', .5); p.mat('glass', '#d5dedb', .06, alpha=.16)
    for i in range(3): p.mat(f'food{i}', '#ffffff', .6, tex=food(4510 + i, 7 - i))
    p.rbox('steel', -W, W, -D, 0, .075, .490, r=.006, seg=1); p.box('dark', -W + .03, W - .03, -D + .05, -.02, .0, .078)
    p.rbox('frame', -W, W, -D, 0, .486, .512, r=.003, seg=1)
    # 옆에서 본 유리. 아래는 곧고 위에서 뒤로 둥글게 넘어간다
    arc = [(-D + .012, .512), (-D + .012, .860)] + [(-D + .012 + .22 * (1 - math.cos(a)), .860 + .225 * math.sin(a)) for a in np.linspace(0, math.pi / 2, n + 1)[1:]] + [(-.10, 1.088)]
    V = [(x, y, z) for x in (-W + .012, W - .012) for y, z in arc]; m = len(arc); F = []
    for i in range(m - 1): F += [i, m + i, m + i + 1, i, m + i + 1, i + 1]
    p.add('glass', V, F, [(.5, .5)] * len(V))
    for x, s in ((-W + .006, -1), (0, 0), (W - .006, 1)):
        if far and not s: continue
        p.path('frame', [(x, y - .002, z) for y, z in arc], .008 if s else .006, n=4 if far else 8)
        if s:
            E = [(x, y, z) for y, z in arc] + [(x, -.02, 1.088), (x, -.02, .512)]; q = len(E); G = []
            for i in range(1, q - 1): G += [0, i, i + 1] if s < 0 else [0, i + 1, i]
            p.add('glass', E, G, [(.5, .5)] * q)
    p.rbox('frame', -W, W, -.36, 0, 1.088, 1.120, r=.005, seg=1); p.rbox('steel', -W - .012, W + .012, -.34, .0, 1.120, 1.150, r=.005, seg=1); p.box('shelf', -W + .012, W - .012, -.030, -.012, .512, 1.09)
    p.box('lamp', -W + .06, W - .06, -.345, -.315, 1.066, 1.086)
    for i, (z, y0) in enumerate(((.525, -.565), (.715, -.530), (.895, -.460))):
        if i: p.box('shelf', -W + .016, W - .016, y0, -.035, z - .012, z)
        # 손님 쪽으로 조금 기운 선반 위의 음식
        y1 = y0 + .27; V = [(-W + .03, y0 + .01, z + .010), (W - .03, y0 + .01, z + .010), (W - .03, y1, z + .055), (-W + .03, y1, z + .055)]
        p.add(f'food{i}', V, [0, 1, 2, 0, 2, 3], [(0, 1), (1, 1), (1, 0), (0, 0)]); p.box('shelf', -W + .02, W - .02, y0 - .004, y0 + .004, z - .014, z + .022)
        if far: continue
        rng = np.random.default_rng(4520 + i); c = 7 - i; w = (2 * W - .06) / c
        for j in range(c):
            x = -W + .03 + w * (j + .5); h = .016 + .014 * rng.random(); u = p.at(x, y0 + .13, z + .028, pitch=-9.5)
            with u: p.rbox('shelf', -w * .44, w * .44, -.105, .105, 0, h, r=.005, seg=1, skip=()); p.add(f'food{i}', [(-w * .40, -.098, h + .001), (w * .40, -.098, h + .001), (w * .40, .098, h + .001), (-w * .40, .098, h + .001)], [0, 1, 2, 0, 2, 3], [(j / c, 1), ((j + 1) / c, 1), ((j + 1) / c, 0), (j / c, 0)])
    if far: return
    p.rbox('dark', -.036, .036, -D - .0015, -D + .004, .440, .448, r=.001, seg=1)
    for x in (-W + .06, W - .06):
        for y in (-D + .08, -.08): p.cyl('dark', x, y, 0, .08, .020, n=10)


@prop('fish_cooler', '흰 테 유리문 냉장고. 폭 0.62 m, 깊이 0.54 m, 높이 1.20 m. 미닫이 유리문 둘과 선반 셋, 아래 흰 판에 통풍구와 온도 손잡이. 뒷면이 y=0')
def _(p, far):
    W, D, H = .31, .54, 1.20; s = 1 if far else 2
    p.mat('white', '#ffffff', .42, tex=paint('#d3d6d6', 4531, 256, streak=.08, dirt=.14, edge=.03)); p.mat('inner', '#a9bcc0', .6); p.mat('rail', '#c5c8c4', .35, .3); p.mat('gap', '#2a2c2d', .9); p.mat('glass', '#cfdcdc', .05, alpha=.18); p.mat('wire', '#d9dcd9', .35, .4)
    def panel(m, *q, r, seg):
        if far: p.box(m, *q)
        else: p.rbox(m, *q, r=r, seg=seg)
    # 속이 보이게 벽을 따로 세운다
    panel('white', -W, W, -D, 0, .03, .335, r=.008, seg=s); panel('white', -W, W, -D, 0, H - .055, H, r=.010, seg=s)
    for a, b in ((-W, -W + .035), (W - .035, W)): panel('white', a, b, -D, 0, .32, H - .04, r=.006, seg=1)
    p.box('inner', -W + .03, W - .03, -.045, -.0, .33, H - .05); panel('rail', -W + .035, W - .035, -D + .004, -D + .055, .335, .362, r=.003, seg=1); panel('rail', -W + .035, W - .035, -D + .004, -D + .055, H - .080, H - .055, r=.003, seg=1)
    # 두 짝 미닫이. 오른짝이 뒤에 선다
    for x0, x1, y in ((-W + .037, .018, -D + .008), (-.018, W - .037, -D + .032)):
        for a, b, c, d in ((x0, x0 + .026, .362, H - .080), (x1 - .026, x1, .362, H - .080), (x0, x1, .362, .384), (x0, x1, H - .102, H - .080)): panel('white', a, b, y, y + .018, c, d, r=.002, seg=1)
        p.box('glass', x0 + .02, x1 - .02, y + .007, y + .010, .38, H - .10)
    rng = np.random.default_rng(4532)
    for i, z in enumerate((.372, .555, .735, .915)):
        p.mat(f'food{i % 2}', '#ffffff', .55, tex=food(4540 + i % 2, 4)); y0 = -D + .075
        if i:
            if far: p.box('wire', -W + .037, W - .037, y0, -.05, z - .008, z - .002)
            else:
                for j in range(15): t = -W + .045 + (2 * W - .09) * j / 14; p.box('wire', t - .0014, t + .0014, y0, -.05, z - .006, z - .003)
                for y in (y0, -.27, -.06): p.box('wire', -W + .037, W - .037, y - .002, y + .002, z - .010, z - .006)
        for j in range(4):
            w = .125; x = -W + .05 + w * (j + .5) + .012 * j; h = .035 + .05 * rng.random(); r = (x - w * .46, x + w * .46, -D + .10, -D + .30)
            panel('inner' if (i + j) % 3 else 'gap', *r, z, z + h * .5, r=.004, seg=1)
            V = [(r[0] + .004, r[2] + .004, z + h * .5 + .001), (r[1] - .004, r[2] + .004, z + h * .5 + .001), (r[1] - .004, r[3] - .004, z + h * .5 + .018), (r[0] + .004, r[3] - .004, z + h * .5 + .018)]; p.add(f'food{i % 2}', V, [0, 1, 2, 0, 2, 3], [(j / 4, 1), ((j + 1) / 4, 1), ((j + 1) / 4, 0), (j / 4, 0)])
    # 아래 판의 통풍구 세 줄과 온도 손잡이
    for i in range(3):
        for j in range(3 if far else 11): z = .115 + (.165 / (3 if far else 11)) * j; p.box('gap', -.185 + .050 * i, -.145 + .050 * i, -D - .0008, -D + .001, z, z + (.03 if far else .008))
    with p.at(.205, -D, .215, pitch=90): p.lathe('gap', [(.030, 0), (.030, .004), (.024, .006), (.001, .006)], n=8 if far else 22, cap0=False)
    if far: return
    p.box('wire', .203, .207, -D - .0085, -D - .006, .195, .235)
    for x in (-W + .05, W - .05):
        for y in (-D + .06, -.06): p.cyl('gap', x, y, 0, .035, .018, n=10)


def chalk(w, h, title, rows, seed):
    rng = np.random.default_rng(seed)
    def go(d, k):
        d.rectangle([0, 0, w * k, h * k], fill='#252927')
        for _ in range(60): x, y = rng.random(2) * (w, h); d.line([x * k, y * k, (x + 30) * k, (y + rng.normal() * 6) * k], fill='#2c312e', width=5 * k)
        d.text((14 * k, 8 * k), title, font=font(int(26 * k)), fill='#e8e3d2'); step = (h - 50) / len(rows)
        for i, t in enumerate(rows): d.text((16 * k, (44 + step * i) * k), t, font=font(int(min(20, step * .8) * k)), fill=('#d9d6ca', '#d8c27a', '#d9d6ca', '#cf9a94')[i % 4])
    return supersample((w, h), go, 2)


def stool(p, far, pad, seed, tall):
    """등받이 없는 나무 걸상에 작은 칠판을 세워 두었다."""
    p.mat('wood', '#ffffff', .6, tex=paint('#76502f', seed, 256, streak=.30, dirt=.30, edge=.16)); p.mat('seat', '#ffffff', .55, tex=paint(pad, seed + 1, 256, streak=.05, dirt=.26, edge=.18, fade=.12)); p.mat('stud', '#5d4a34', .4, .5); p.mat('trim', '#8b6a45', .6)
    n = 5 if far else 10; H = .450; T = lambda x, y: ((x * .150, y * .125, H - .05), (x * .185, y * .160, .0))
    for x in (-1, 1):
        for y in (-1, 1): a, b = T(x, y); p.path('wood', [a, b], .0175, n=n)
    at = lambda x, y, z: tuple(np.array(T(x, y)[1]) + (np.array(T(x, y)[0]) - np.array(T(x, y)[1])) * z / (H - .05))
    for z, pairs in ((.16, (((-1, -1), (1, -1)), ((-1, 1), (1, 1)))), (.23, (((-1, -1), (-1, 1)), ((1, -1), (1, 1))))):
        for a, b in pairs: p.path('wood', [at(*a, z), at(*b, z)], .010, n=n)
    p.rbox('wood', -.170, .170, -.145, .145, H - .055, H - .020, r=.006, seg=1); p.rbox('seat', -.182, .182, -.157, .157, H - .030, H + .018, r=.020, seg=1 if far else 4)
    if not far:
        for i in range(11): x = -.165 + .033 * i; p.box('stud', x - .004, x + .004, -.1585, -.150, H - .022, H - .014)
    w, h = (.24, .34) if tall else (.36, .24)
    p.mat('chalk', '#ffffff', .9, tex=chalk(*((240, 340) if tall else (360, 240)), *(('本日の定食', ('焼き魚', '煮つけ', '穴子丼', '味噌汁つき', '八百五十円')) if tall else ('お惣菜あります', ('きんぴら・ひじき', '小いわしの天ぷら', '夕方四時から')))[0:2], seed))
    with p.at(0, .060, H + .018, pitch=-12):
        p.plate('chalk', 0, -.0065, .016, w - .02, h - .03)
        for a, b, c, d in ((-w / 2, w / 2, 0, .018), (-w / 2, w / 2, h - .018, h), (-w / 2, -w / 2 + .018, 0, h), (w / 2 - .018, w / 2, 0, h)): p.rbox('trim', a, b, -.012, .008, c, d, r=.003, seg=1)
        p.box('trim', -w / 2 + .01, w / 2 - .01, 0, .006, .01, h - .01)
        if not far: p.rbox('trim', -.07, .07, -.030, -.008, -.004, .010, r=.003, seg=1)


@prop('stool_menu', '차림을 적은 세로 칠판을 올린 나무 걸상. 앉는 자리는 바랜 살구빛 가죽. 폭 0.37 m, 앉는 높이 0.47 m, 칠판까지 0.80 m. 바닥 가운데가 원점, 앞이 -y')
def _(p, far): stool(p, far, '#a8613d', 4551, True)


@prop('stool_notice', '가로 칠판을 올린 나무 걸상. 앉는 자리는 붉은 가죽. 폭 0.37 m, 앉는 높이 0.47 m. 바닥 가운데가 원점, 앞이 -y')
def _(p, far): stool(p, far, '#96303a', 4555, False)


@prop('pipe_chair', '검은 쇠파이프 틀에 휜 합판을 댄 의자. 폭 0.42 m, 앉는 높이 0.44 m, 높이 0.80 m. 앉는 자리는 볕에 바랬다. 바닥 가운데가 원점, 앞이 -y')
def _(p, far):
    n = 5 if far else 10; g = 2 if far else 7
    p.mat('pipe', '#1c1c1d', .4, .5); p.mat('seat', '#ffffff', .6, tex=paint('#b39a7c', 4561, 256, streak=.24, dirt=.34, edge=.20, fade=.20)); p.mat('back', '#ffffff', .5, tex=paint('#76563a', 4562, 256, streak=.24, dirt=.26, edge=.12)); p.mat('zinc', '#8f9395', .4, .6); p.mat('foot', '#111111', .9)
    for x in (-.175, .175):
        # 뒷다리가 곧장 등받이로 오르고 앞다리는 자리 밑에서 이어진다
        p.path('pipe', [(x, .215, .0), (x, .150, .400), (x * .97, .185, .800)], .0105, n=n, bend=.05); p.path('pipe', [(x, -.215, .0), (x, -.165, .405), (x, .150, .415)], .0105, n=n, bend=.05)
        for y in (-.215, .215): p.cyl('foot', x, y, 0, .018, .014, n=n)
    p.path('pipe', [(-.175, -.150, .300), (.175, -.150, .300)], .007, n=n); p.path('pipe', [(-.175, .165, .300), (.175, .165, .300)], .007, n=n)
    def ply(mat, fn, t):
        # 앞뒤 두 겹의 휜 판과 둘레
        U = np.linspace(-1, 1, g + 1); V = np.linspace(0, 1, g + 1); A = [np.array(fn(u, v)) for v in V for u in U]; m = g + 1; N = np.cross(A[1] - A[0], A[m] - A[0]); N /= np.linalg.norm(N); P = A + [a - N * t for a in A]; k = m * m; F = []
        for j in range(g):
            for i in range(g): a = j * m + i; F += [a, a + 1, a + m + 1, a, a + m + 1, a + m, k + a, k + a + m + 1, k + a + 1, k + a, k + a + m, k + a + m + 1]
        for i in range(g):
            for a, b in ((i, i + 1), (k - 1 - i, k - 2 - i), ((i + 1) * m + g - m, (i + 1) * m + g), ((g - i) * m, (g - i - 1) * m)): F += [a, k + a, k + b, a, k + b, b]
        p.add(mat, P, F, [((i % m) / g, (i // m) / g) for i in range(k)] * 2)
    ply('seat', lambda u, v: (u * (.205 - .02 * (1 - v)), -.205 + .385 * v, .438 - .012 * (1 - u * u) - .030 * max(0, .25 - v) ** 2 * 16 + .010 * v), .011)
    ply('back', lambda u, v: (u * .200, .176 + .035 * (1 - u * u) * .7 + .020 * v, .600 + .185 * v), .010)
    if far: return
    for x in (-.170, .170):
        for z in (.655, .735):
            with p.at(x, .176, z, pitch=90): p.lathe('zinc', [(.008, -.002), (.008, .003), (.004, .005), (.001, .005)], n=10, cap0=False)


@prop('menu_frame', '벽에 기대 세운 나무 차림판. 폭 0.44 m, 높이 0.98 m. 음식 그림 여섯과 값. 바닥 뒤끝이 원점이고 위가 벽(+y) 쪽으로 기운다')
def _(p, far):
    rng = np.random.default_rng(4571)
    def go(d, k):
        d.rectangle([0, 0, 380 * k, 900 * k], fill='#cdbd8f'); d.text((60 * k, 24 * k), 'お品書き', font=font(56 * k), fill='#4c3320')
        for j in range(3):
            for i in range(2):
                x, y = 34 + 166 * i, 120 + 150 * j; d.rectangle([x * k, y * k, (x + 146) * k, (y + 92) * k], fill='#6b4a30'); d.ellipse([(x + 18) * k, (y + 8) * k, (x + 128) * k, (y + 84) * k], fill='#e2ddcf')
                for _ in range(12): a, b = x + 34 + rng.random() * 62, y + 20 + rng.random() * 40; d.ellipse([a * k, b * k, (a + 18) * k, (b + 13) * k], fill=hexa(rng, '#a4522d', '#c98a4a', '#7f8f48', '#d9b98a', '#8d3b28'))
                d.text(((x + 8) * k, (y + 98) * k), ('焼き穴子', '鯛めし', '煮魚', '天ぷら', '刺身', '小鉢')[j * 2 + i], font=font(26 * k), fill='#4c3320')
        for i, t in enumerate(('定食　八百五十円', '丼　　七百円', '汁物　二百円', 'ご飯大盛り無料')): d.text((44 * k, (600 + 66 * i) * k), t, font=font(34 * k), fill='#4c3320')
    p.mat('sheet', '#ffffff', .7, tex=supersample((380, 900), go, 1)); p.mat('wood', '#ffffff', .6, tex=paint('#6d4a2c', 4572, 256, streak=.30, dirt=.24, edge=.14))
    with p.at(0, -.14, 0, pitch=-8):
        p.plate('sheet', 0, -.0065, .030, .390, .920); p.box('wood', -.21, .21, -.004, .006, .01, .97)
        for a, b, c, d in ((-.22, .22, 0, .034), (-.22, .22, .946, .980), (-.22, -.190, .0, .980), (.190, .22, .0, .980)): p.rbox('wood', a, b, -.022, .008, c, d, r=.004, seg=1)


@prop('open_plank', '바닥에 기대 둔 낡은 널. 흰 글씨로 OPEN. 폭 0.32 m, 높이 0.17 m. 바닥 뒤끝이 원점, 앞이 -y')
def _(p, far):
    def go(d, k): d.text((46 * k, 26 * k), 'OPEN', font=font(84 * k), fill='#e9e4d6', stroke_width=5 * k, stroke_fill='#e9e4d6')
    from PIL import ImageDraw
    im = paint('#2a221c', 4581, 256, streak=.4, dirt=.3, edge=.22).convert('RGB').resize((320, 170)); big = im.resize((640, 340)); go(ImageDraw.Draw(big), 2)
    p.mat('face', '#ffffff', .8, tex=big.resize((320, 170))); p.mat('wood', '#3b2c20', .8)
    with p.at(0, -.05, 0, pitch=-14): p.rbox('wood', -.160, .160, -.012, .012, 0, .170, r=.003, seg=1); p.plate('face', 0, -.0126, .002, .316, .166)


@prop('hose_cabinet', '길가의 붉은 소화 호스함. 폭 0.66 m, 깊이 0.42 m, 높이 1.16 m. 앞으로 기운 지붕, 통풍 살 두 묶음, 비스듬한 손잡이 쇠. 글은 ホース箱. 바닥 가운데가 원점, 앞이 -y')
def _(p, far):
    W, D = .320, .200; f = -D
    p.mat('red', '#ffffff', .55, tex=paint('#a3282b', 4591, 512, streak=.26, dirt=.30, rust=.10, edge=.14, fade=.26)); p.mat('roof', '#ffffff', .65, tex=paint('#a33d2a', 4592, 256, streak=.10, dirt=.34, rust=.22, edge=.16, fade=.24)); p.mat('gap', '#2a1312', .9); p.mat('zinc', '#a7a49a', .4, .6); p.mat('foot', '#5b4a40', .95)
    for x in (-W + .06, W - .06): p.box('foot', x - .05, x + .05, -D + .02, D - .02, 0, .075)
    # 앞이 낮은 몸통
    V = [(x, y, z) for x in (-W, W) for y, z in ((-D, .07), (D, .07), (D, 1.135), (-D, 1.075))]; F = [0, 3, 2, 0, 2, 1, 4, 5, 6, 4, 6, 7, 0, 4, 7, 0, 7, 3, 1, 2, 6, 1, 6, 5, 0, 1, 5, 0, 5, 4]
    p.add('red', V, F, [(.5 + v[0] + v[1] * .9, 1 - v[2] / 1.15) for v in V])
    with p.at(0, 0, 1.112, pitch=8.5): p.rbox('roof', -W - .030, W + .030, -D - .050, D + .015, 0, .010, r=.002, seg=1); p.rbox('roof', -W - .030, W + .030, -D - .052, -D - .046, -.022, .010, r=.001, seg=1)
    # 둘레가 접힌 문 한 짝
    p.box('gap', -W + .022, W - .022, f - .001, f + .002, .095, 1.050); p.rbox('red', -W + .027, W - .027, f - .014, f - .001, .100, 1.045, r=.004, seg=1 if far else 2)
    for x in (-.115, .115):
        for k in range(3):
            z = .190 + .034 * k; p.box('gap', x - .085, x + .085, f - .0150, f - .013, z, z + .012)
            if not far:
                with p.at(x, f - .013, z + .013, pitch=-32): p.rbox('red', -.088, .088, -.016, .002, -.001, .002, r=.0008, seg=1)
    im = supersample((300, 90), lambda d, k: d.text((14 * k, 4 * k), 'ホース箱', font=font(66 * k), fill='#ece4d6'), 2)
    from PIL import Image
    base = Image.new('RGB', im.size, '#9b2b2d'); a = im.convert('L').point(lambda v: 255 if v > 150 else 0); base.paste(Image.new('RGB', im.size, '#e6dccd'), mask=a)
    p.mat('word', '#ffffff', .6, tex=base); p.plate('word', 0, f - .0146, .800, .270, .081)
    with p.at(-.205, f - .014, .610, pitch=90): p.lathe('zinc', [(.022, 0), (.022, .005), (.012, .008), (.012, .022), (.001, .022)], n=6 if far else 16, cap0=False)
    p.path('zinc', [(-.205, f - .032, .612), (-.120, f - .034, .570), (-.030, f - .030, .505)], .006, n=4 if far else 8)
    if far: return
    for z in (.220, .900): p.cyl('red', W - .022, f - .012, z - .035, z + .035, .008, n=10)


@prop('steel_cabinet', '길가의 두 짝 철제함. 폭 1.18 m, 깊이 0.62 m, 높이 1.62 m. 짙은 갈색 문 둘에 밝은 회색 테, 가운데 눕힌 손잡이, 볼트로 죈 받침. 바닥 가운데가 원점, 앞이 -y')
def _(p, far):
    W, D, H = .590, .310, 1.620; f = -D
    p.mat('rim', '#ffffff', .5, tex=paint('#b9b8b0', 4601, 256, streak=.16, dirt=.26, edge=.05)); p.mat('door', '#ffffff', .36, .25, tex=paint('#3b2f27', 4602, 512, streak=.16, dirt=.10, edge=.03, fade=.10)); p.mat('gap', '#141210', .9); p.mat('zinc', '#a9aaa6', .35, .6); p.mat('base', '#ffffff', .95, tex=paint('#86837a', 4603, 128, streak=.1, dirt=.4, edge=.05)); p.mat('tag', '#cfcfc9', .6)
    p.rbox('base', -W - .05, W + .05, -D - .05, D + .05, -.12, .055, r=.008, seg=1); p.rbox('rim', -W, W, -D, D, .050, H - .055, r=.006, seg=1)
    # 물이 뒤로 흐르게 기운 지붕
    with p.at(0, 0, H - .052, pitch=-2): p.rbox('rim', -W - .030, W + .030, -D - .045, D + .030, 0, .048, r=.008, seg=1 if far else 2)
    p.box('gap', -W + .030, W - .030, f - .001, f + .002, .120, H - .075)
    for a, b in ((-W + .033, -.003), (.003, W - .033)): p.rbox('door', a, b, f - .016, f - .001, .123, H - .078, r=.003, seg=1 if far else 2)
    p.rbox('zinc', .014, .062, f - .022, f - .012, .860, 1.050, r=.003, seg=1); p.box('gap', .024, .052, f - .0226, f - .020, .885, 1.025); p.rbox('zinc', .029, .047, f - .030, f - .020, .890, 1.020, r=.004, seg=1); p.plate('tag', -.300, f - .0166, 1.270, .170, .022)
    if far: return
    for x in (-W + .036, W - .036):
        for z in (.260, .840, 1.410): p.cyl('rim', x, f - .012, z - .045, z + .045, .009, n=10)
    for x in (-W + .06, 0, W - .06): p.cyl('zinc', x, -D - .025, .055, .075, .011, n=6)


@prop('step_box', '현관 턱에 둔 잿빛 물건함. 폭 0.74 m, 깊이 0.38 m, 높이 0.55 m. 가운데가 볼록한 뚜껑과 앞 걸쇠, 세로 골. 색을 주면 몸통에 곱한다. 바닥 가운데가 원점, 앞이 -y')
def _(p, far):
    W, D = .350, .180; p.mat('box_paint', '#ffffff', .6, tex=paint('#9ba1a2', 4611, 256, streak=.20, dirt=.28, edge=.10, fade=.14)); p.mat('gap', '#3a3d3e', .9); p.mat('zinc', '#a7a49a', .4, .6)
    ring = lambda k, z: [(-W * k, -D * k, z), (W * k, -D * k, z), (W * k, D * k, z), (-W * k, D * k, z)]
    p.loft('box_paint', [np.array(ring(.94, 0)), np.array(ring(1., .455))]); p.box('gap', -W * .985, W * .985, -D * .985, D * .985, .455, .465)
    p.rbox('box_paint', -W - .020, W + .020, -D - .020, D + .020, .462, .505, r=.008, seg=1 if far else 2); p.rbox('box_paint', -W + .010, W - .010, -D + .010, D - .010, .490, .545, r=.022, seg=1 if far else 3)
    if far: return
    for x in np.linspace(-.28, .28, 5):
        with p.at(x, -D * .965, .030, pitch=-1.3): p.rbox('box_paint', -.012, .012, -.010, .004, 0, .390, r=.004, seg=1)
    for x in (-.20, .20): p.rbox('zinc', x - .024, x + .024, -D - .028, -D - .004, .405, .490, r=.004, seg=1); p.rbox('gap', x - .012, x + .012, -D - .029, -D - .026, .425, .455, r=.001, seg=1)
