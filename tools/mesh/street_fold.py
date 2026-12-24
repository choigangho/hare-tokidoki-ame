"""서부 능선 아랫길(N048·N045·N043)의 물건: 배전함, 화강암 길표지, 쇠 격자, 물구멍 난 가로등 받침, 석축의 담쟁이, 조릿대, 칡, 낙엽, 투광등.

치수는 사진에서 눈으로 잡은 값이다. 배전함의 낙서와 스티커는 실제 것을 옮기지 않고 지운 자국으로 바꿨고, 길표지의 무늬는 지어냈다.
"""
import math
import numpy as np
from street_lib import noise, paint, prop, supersample
from street_lane import metals, rgb, zinc
from street_plants import Plant
from street_ridge import picture
from street_crest import concrete, greens, quads


# ---------------------------------------------------------------- 배전함
def cabinet_paint(seed, w=384, h=768, door=False, moss=1.):
    """흰 칠 철판. 아래는 이끼와 흙이 튀고, 문에는 문질러 지운 낙서 자국이 흐리게 남는다."""
    a = np.asarray(paint('#8f9695', seed, 512, streak=.20, dirt=.12, edge=.04, fade=.10).resize((w, h)), float); rng = np.random.default_rng(seed); y = np.linspace(0, 1, h)[:, None]
    if door:
        def rub(d, k):
            for x0, z0, r, c in ((250, 60, 46, 150), (288, 92, 40, 120), (120, 250, 60, 110), (170, 262, 66, 130), (215, 250, 44, 90)): d.ellipse([(x0 - r) * k, (z0 - r * .55) * k, (x0 + r) * k, (z0 + r * .55) * k], fill=(c, c, c))
        m = np.asarray(supersample((w, h), rub, 2).convert('L'), float) / 255; m = (m * (.35 + .65 * noise(w, h, 5, rng)) * (.4 + .6 * noise(w, h, 34, rng)))[..., None]; a = a * (1 - m * .5) + rgb('#a9afad') * m * .5
        red = np.clip((noise(w, h, 4, rng) - .60) * 6, 0, 1)[..., None] * m * .35; a = a * (1 - red) + rgb('#a2685c') * red
    g = np.clip((noise(w, h, 40, rng) * .55 + noise(w, h, 7, rng) * .45 + 1.25 * np.clip((y - .80) / .20, 0, 1) - 1.02) * 4, 0, 1)[..., None] * .62; g = g * moss; a = a * (1 - g) + rgb('#5f6b4c') * g
    return picture(a)


@prop('lane_cabinet_post', '길가에 선 흰 배전함. 폭 0.56 m, 깊이 0.34 m, 높이 1.52 m(콘크리트 받침 포함). 위 칸에 계량기 창, 아래 칸에 문. 낙서는 지운 자국만. 앞이 -y, 바닥 가운데가 원점')
def _(p, far):
    s = 1 if far else 3; metals(p); W, D = .28, .17
    p.mat('base', '#ffffff', .96, tex=concrete(1101, 256, 128, '#7d7b70', .8, .8)); p.rbox('base', -W - .05, W + .05, -D - .05, D + .05, -.12, .10, r=.012, seg=s)
    p.mat('shell', '#ffffff', .5, .05, tex=cabinet_paint(1102)); p.mat('door', '#ffffff', .46, .05, tex=cabinet_paint(1103, door=True)); p.mat('hatch', '#ffffff', .46, .05, tex=cabinet_paint(1104, 384, 256, moss=0.))
    p.rbox('shell', -W, W, -D, D, .10, 1.48, r=.006, seg=s)
    # 지붕은 앞이 조금 높고 사방으로 나온다.
    p.rbox('shell', -W - .015, W + .015, -D - .030, D + .012, 1.478, 1.515, r=.005, seg=s)
    p.rbox('door', -W + .006, W - .006, -D - .017, -D + .002, .125, 1.125, r=.004, seg=s); p.rbox('hatch', -W + .006, W - .006, -D - .017, -D + .002, 1.135, 1.470, r=.004, seg=s)
    y = -D - .017; p.mat('gap', '#23262a', .9); p.box('gap', -W + .008, W - .008, -D - .004, -D - .002, 1.122, 1.138)
    # 계량기 창: 검은 고무 테, 유리, 안쪽 눈금판
    x0, x1, z0, z1 = -.145, -.035, 1.190, 1.415; p.mat('rubber', '#1b1d1f', .6)
    for a, b, c, d in ((x0 - .012, x1 + .012, z1, z1 + .012), (x0 - .012, x1 + .012, z0 - .012, z0), (x0 - .012, x0, z0, z1), (x1, x1 + .012, z0, z1)): p.rbox('rubber', a, b, y - .006, y + .004, c, d, r=.003, seg=s)
    def dial(d, k):
        d.rectangle([0, 0, 110 * k, 224 * k], fill='#26292b'); d.rectangle([16 * k, 26 * k, 94 * k, 120 * k], fill='#8d908a'); d.rectangle([24 * k, 40 * k, 86 * k, 62 * k], fill='#1d1f20')
        for i in range(5): d.rectangle([(27 + i * 12) * k, 43 * k, (36 + i * 12) * k, 59 * k], fill='#b9bbb4')
        for i in range(3): d.line([26 * k, (78 + i * 11) * k, (84 - i * 9) * k, (78 + i * 11) * k], fill='#4b4e4c', width=int(2 * k))
    p.mat('dial', '#ffffff', .7, tex=supersample((110, 224), dial, 3)); p.face('dial', (x0, y - .001, z0), (1, 0, 0), (0, 0, 1), x1 - x0, z1 - z0, fit=True)
    p.mat('pane', '#5a666b', .06, alpha=.28); p.face('pane', (x0, y - .004, z0), (1, 0, 0), (0, 0, 1), x1 - x0, z1 - z0, fit=True)
    if far: return
    for x, z in ((-.205, 1.29), (-.215, .72)):
        with p.at(x, y, z, pitch=90): p.lathe('zinc', [(.017, 0), (.017, .004), (.013, .008), (.009, .009), (.009, .005), (.002, .005)], n=28, cap0=False)
        p.box('gap', x - .0016, x + .0016, y - .0062, y - .0052, z - .006, z + .006)
    for z in (.22, .62, 1.03, 1.19, 1.42): p.seg('shell', (W - .002, y + .004, z - .032), (W - .002, y + .004, z + .032), .0065, n=14)
    for x in (-W - .02, W + .02):
        for yy in (-.11, .11): p.rbox('zinc', x - .014, x + .014, yy - .018, yy + .018, .098, .103, r=.001, seg=1); p.lathe_at('zinc', x, yy, .103, [(.009, 0), (.009, .006), (.005, .006), (.005, .014), (.001, .015)], 6)
    # 옆면 환기 살
    for q in (-1, 1):
        for i in range(6): p.rbox('shell', q * W - .005, q * W + .005, -.075, .075, 1.30 + i * .020, 1.309 + i * .020, r=.003, seg=2)


# ---------------------------------------------------------------- 길표지
def granite(seed, w, h, tone='#8a6a60', wet=.35):
    """분홍 화강암. 흑운모와 장석 알갱이가 보이고 아래가 젖어 어둡다."""
    rng = np.random.default_rng(seed); n = noise(w, h, 3, rng); a = np.ones((h, w, 3)) * rgb(tone) * (.86 + .16 * noise(w, h, 50, rng) + .10 * noise(w, h, 8, rng))[..., None]
    f = np.clip((n - .66) * 7, 0, 1)[..., None]; a = a * (1 - f * .5) + rgb('#b4a396') * f * .5; b = np.clip((noise(w, h, 2, rng) - .74) * 9, 0, 1)[..., None]; a = a * (1 - b * .7) + rgb('#3b3634') * b * .7
    y = np.linspace(0, 1, h)[:, None]; g = np.clip((noise(w, h, 30, rng) * .6 + noise(w, h, 6, rng) * .4 + .9 * np.clip((y - .75) / .25, 0, 1) - .80) * 3, 0, 1)[..., None] * wet; return picture(a * (1 - g) + rgb('#45473a') * g)


@prop('lane_waymark_rose', '갈림길 턱에 선 분홍 화강암 길표지. 폭 0.30 m, 깊이 0.24 m, 높이 0.60 m. 비스듬한 흰 윗면, 앞면 아래에 네모와 마름모 무늬 놋쇠 판(지어냄). 앞이 -y')
def _(p, far):
    s = 1 if far else 4; metals(p); W, D = .15, .12
    p.mat('foot', '#ffffff', .96, tex=concrete(1111, 256, 128, '#847f70', .7, .8)); p.rbox('foot', -W - .02, W + .02, -D - .02, D + .02, -.15, .035, r=.010, seg=s)
    p.mat('rose', '#ffffff', .62, tex=granite(1112, 384, 640)); p.rbox('rose', -W, W, -D, D, .03, .53, r=.010, seg=s)
    # 윗면은 앞으로 기운 흰 판
    p.mat('cap', '#ffffff', .5, tex=granite(1113, 256, 256, '#a5a39b', .1))
    with p.at(0, 0, .552, pitch=9): p.rbox('cap', -W - .006, W + .006, -D - .008, D + .008, -.022, .022, r=.008, seg=s)
    p.mat('rose2', '#ffffff', .62, tex=granite(1114, 256, 64)); p.rbox('rose2', -W + .002, W - .002, 0, D - .002, .52, .552, r=.004, seg=1)
    x0, x1, z0, z1, y = -.125, .125, .075, .225, -D; p.mat('plate', '#ffffff', .55, .35, tex=paint('#49544c', 1115, 256, streak=.3, rust=.04, dirt=.3, edge=.2, fade=.1)); p.rbox('plate', x0, x1, y - .008, y + .002, z0, z1, r=.003, seg=s)
    if far: return
    p.mat('line', '#8f8c7c', .42, .6); t, yy = .0040, y - .008; m = (0, (z0 + z1) / 2)
    def bar(a, b): p.seg('line', (a[0], yy, a[1]), (b[0], yy, b[1]), t, n=8)
    I = .010; B = [(x0 + I, z0 + I), (x1 - I, z0 + I), (x1 - I, z1 - I), (x0 + I, z1 - I)]; R = [(m[0] - .056, m[1]), (m[0], m[1] - .052), (m[0] + .056, m[1]), (m[0], m[1] + .052)]; Q = [(m[0] + a * .023, m[1] + b * .021) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for S in (B, R, Q):
        for a, b in zip(S, S[1:] + S[:1]): bar(a, b)
    bar((x0 + I, m[1]), R[0]); bar(R[2], (x1 - I, m[1]))
    for x in (x0 + .006, x1 - .006):
        for z in (z0 + .006, z1 - .006): p.seg('zinc', (x, yy - .003, z), (x, yy + .001, z), .0035, n=10)


# ---------------------------------------------------------------- 쇠 격자와 가로등 받침
@prop('lane_grate_long', '길을 가로지르는 배수로 쇠 격자 한 장. 로컬 x 로 1.00 m, 깊이 0.46 m. 촘촘한 납작살과 비튼 가로살, ㄱ자 틀, 아래 어두운 홈과 젖은 낙엽. 윗면이 z=0.004. 이어 놓는다')
def _(p, far):
    p.mat('bar', '#ffffff', .48, .55, tex=zinc(256, 256, '#7b807e', 1121)); L, D = .5, .23
    p.mat('pit', '#ffffff', .97, tex=concrete(1122, 256, 128, '#3a382f', .5, .8)); p.box('pit', -L, L, -D + .01, D - .01, -.16, -.145)
    p.box('pit', -L, L, -D - .001, -D + .012, -.16, -.004); p.box('pit', -L, L, D - .012, D + .001, -.16, -.004)
    for y in (-D, D): p.box('bar', -L, L, min(y, y * .974), max(y, y * .974), -.030, .004)
    n = 14 if far else 40
    for i in range(n): x = -L + (i + .5) * 2 * L / n; w = .0055 if far else .0022; p.box('bar', x - w, x + w, -D + .006, D - .006, -.028, .003)
    for y in np.linspace(-D + .055, D - .055, 5):
        if far: p.box('bar', -L, L, y - .003, y + .003, -.006, .002)
        else: p.seg('bar', (-L, y, -.0015), (L, y, -.0015), .0038, n=6, caps=False)
    for x in (-L + .003, L - .003): p.box('bar', x - .003, x + .003, -D + .006, D - .006, -.028, .003)
    q = Plant(p, far, 1123); rng = np.random.default_rng(1124)
    for i in range(14 if far else 60): q.leaf((rng.uniform(-.47, .47), rng.uniform(-.2, .2), -.142 + rng.uniform(0, .02)), (rng.normal(), rng.normal(), .1), (rng.normal() * .3, 0, 1), .07, .026, .5, .4, 7, 3, 'broad', 2)
    greens(p, 'fallen', (.72, .66, .60))


@prop('lane_lamp_plinth_drain', '물구멍이 뚫린 가로등 콘크리트 받침. 폭 0.62 m, 깊이 0.62 m, 윗면 z=0.62. 앞(-y)에 0.26 x 0.24 m 구멍과 젖은 물길. 땅속으로 0.30 m')
def _(p, far):
    s = 1 if far else 3; p.mat('side', '#ffffff', .96, tex=concrete(1131, 512, 512, '#8f8674', .35, 1.)); p.mat('top', '#ffffff', .96, tex=concrete(1132, 256, 256, '#989182', .25, 1.)); W = .31; a, b, z0, z1 = -.16, .10, .10, .36
    # 구멍 둘레를 네 덩이로 쌓아 안이 정말로 비게 한다.
    p.rbox('side', -W, a, -W, W, -.30, .60, r=.010, seg=s); p.rbox('side', b, W, -W, W, -.30, .60, r=.010, seg=s); p.rbox('side', a - .012, b + .012, -W, W, z1, .60, r=.004, seg=s); p.rbox('side', a - .012, b + .012, -W, W, -.30, z0 - .02, r=.004, seg=1)
    p.rbox('top', -W + .003, W - .003, -W + .003, W - .003, .585, .62, r=.012, seg=s)
    p.mat('wet', '#ffffff', .7, tex=concrete(1133, 256, 256, '#6d5433', .5, .8)); X = np.linspace(a - .005, b + .005, 3 if far else 13); Y = np.linspace(-W + .004, W, 3 if far else 15)
    p.add('wet', [(x, y, z0 - .015 + .022 * (abs(x - (a + b) / 2) / .13) ** 2 + .03 * (y + W)) for y in Y for x in X], quads(len(Y), len(X)), [((x - a) / .26, (y + W) / .62) for y in Y for x in X], smooth=True)
    p.mat('dark', '#14130f', 1.); p.box('dark', a - .002, b + .002, W - .05, W - .04, z0 - .02, z1)


# ---------------------------------------------------------------- 풀과 잎
def trefoil(q, c, way, up, s, col, far, row=0):
    """담쟁이 잎. 세 갈래로 갈라진 넓은 잎."""
    way = np.asarray(way, float); way /= np.linalg.norm(way); up = np.asarray(up, float); up -= way * (up @ way); up /= max(np.linalg.norm(up), 1e-6); side = np.cross(way, up)
    for a, l in ((0, 1.), (-.95, .80), (.95, .80)): q.leaf(np.asarray(c) + up * .001 * abs(a), way * math.cos(a) + side * math.sin(a), up, s * l, s * .62 * l, .3, .16, col, row, 'broad', 2)


@prop('lane_ivy_wall', '콘크리트 벽을 타고 오르는 담쟁이. 폭 3.0 m, 높이 4.6 m. 줄기는 위로 갈수록 한쪽(로컬 +x)으로 모이고 끝은 성기게 늘어진다. 푸른 잎 사이에 붉은 잎이 섞인다. 벽면이 y=0, 아래 가운데가 원점')
def _(p, far):
    q = Plant(p, far, 1141); rng = np.random.default_rng(1142); red = []
    for k in range(9 if far else 26):
        x0 = rng.uniform(-1.4, 1.3); top = 1.6 + 3.0 * np.clip((x0 + 1.5) / 2.7, 0, 1) ** 1.1 * rng.uniform(.75, 1.05); lean = rng.uniform(.25, .75) * (1 - x0 / 3)
        n = 8 if far else 22; T = np.linspace(0, 1, n); S = [np.array((x0 + lean * t ** 1.5 + .05 * math.sin(t * 13 + k) + .025 * math.sin(t * 31 + 2 * k), -.012, t * top)) for t in T]; q.stem(S, .0045, 1)
        for i in range(n - 1):
            t = T[i]; dense = (1.15 - t) * (1 if far else 1.9) + .5
            for _j in range(int(rng.poisson(dense * (1.2 if far else 1.65)))):
                c = S[i] + (S[i + 1] - S[i]) * rng.random() + (rng.normal() * (.10 - .05 * t), -rng.uniform(.012, .055), 0); l = rng.uniform(.060, .125) * (1.65 if far else 1.08) * (1 - .35 * t); warm = rng.random() < .03 + .34 * (1 - t) * (x0 > .5)
                trefoil(q, c, (rng.normal() * .5, -.30, -.8 - rng.random() * .3), (rng.normal() * .3, -1., .35), l, int(rng.choice((2, 3, 3, 5, 5))) if not warm else 0, far, 2 if warm else 0)
    greens(p, 'ivy', (.68, .74, .42))


@prop('lane_ivy_mat', '낮은 담 위로 넘쳐 늘어진 짙은 담쟁이. 폭 2.0 m(로컬 x), 담 윗면이 z=0, 앞(-y)으로 0.55 m 늘어지고 두께 0.35 m. 담 앞면이 y=0')
def _(p, far):
    q = Plant(p, far, 1151); rng = np.random.default_rng(1152); n = 260 if far else 760
    for i in range(n):
        x = rng.uniform(-1, 1); wave = .5 + .5 * math.sin(x * 5.2 + .7) * math.sin(x * 11 + 2); s = rng.random()
        if s < .45: y = rng.uniform(-.05, .42); z = .10 + .24 * wave * math.sin(min(1, (y + .10) / .4) * 1.5) * rng.uniform(.5, 1.05); up = np.array((0, -.4, 1.))
        else: d = rng.random() ** 1.3; z = .16 - d * (.38 + .34 * wave); y = -.05 - .11 * math.sin(min(1, d * 1.3 + .15) * math.pi) * rng.uniform(.4, 1.1); up = np.array((0, -1., .35))
        trefoil(q, (x, y, z), (rng.normal() * .7, -.5, -.7), up + rng.normal(size=3) * .25, rng.uniform(.065, .115) * (1.5 if far else 1.), int(rng.choice((0, 1, 1, 4, 2))), far)
    for i in range(5 if far else 18):
        x = rng.uniform(-.95, .95); d = rng.uniform(.3, .75); q.stem([(x, .1, .12), (x + .02, -.05, .06), (x + rng.uniform(-.1, .1), -.06, -d * .5), (x + rng.uniform(-.15, .15), -.05, -d)], .004, 1)
    greens(p, 'ivy_deep', (.58, .70, .40))


@prop('lane_sasa_clump', '비탈에 늘어진 조릿대 한 무더기. 폭 1.3 m, 높이 0.75 m. 앞(-y)으로 처지는 긴 잎과 가는 줄기, 끝이 마른 잎이 섞임')
def _(p, far):
    q = Plant(p, far, 1161); rng = np.random.default_rng(1162)
    for k in range(16 if far else 46):
        a = rng.uniform(0, 2 * math.pi); r = .34 * math.sqrt(rng.random()); b = np.array((r * math.cos(a) * 1.3, r * math.sin(a), 0)); out = np.array((rng.normal() * .5, -.55 + rng.normal() * .4, 0)); h = rng.uniform(.35, .72); T = np.linspace(0, 1, 5)
        S = [b + out * .42 * t ** 2 + (0, 0, h * math.sin(t * 1.75) / math.sin(1.57)) for t in T]; q.stem(S, .0035, 3)
        for t in ((.7, 1.) if far else (.45, .6, .75, .88, 1.)):
            i = min(3, int(t * 4)); c = S[i] + (S[i + 1] - S[i]) * (t * 4 - i)
            for _j in range(2 if far else int(rng.integers(1, 4))):
                w = np.array((rng.normal() * .8, -.35 + rng.normal() * .7, rng.uniform(-.1, .5))); q.leaf(c, w, (0, 0, 1.), rng.uniform(.16, .28) * (1.2 if far else 1.), rng.uniform(.020, .032) * (1.7 if far else 1.), rng.uniform(.6, 1.3), .22, int(rng.choice((1, 2, 2, 3, 5, 7))), 1, 'blade', 4)
    greens(p, 'sasa', (.70, .74, .48))


@prop('lane_kudzu_bank', '비탈을 덮은 칡. 폭 2.4 m, 깊이 1.6 m, 높이 1.05 m의 둥근 무더기. 세 장씩 모인 넓은 잎, 밖으로 뻗은 덩굴손. 바닥 가운데가 원점, 앞이 -y')
def _(p, far):
    q = Plant(p, far, 1171); rng = np.random.default_rng(1172)
    for i in range(170 if far else 580):
        a = rng.uniform(0, 2 * math.pi); e = math.asin(rng.random() ** .8 * .98); k = 1 + .16 * math.sin(a * 3 + 1) + .11 * math.sin(a * 7 + e * 5); d = np.array((math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e))); c = d * (1.18, .78, 1.0) * k * rng.uniform(.86, 1.03) * (1, 1, .97)
        if c[2] < .03: c[2] = .03
        nrm = d * (.8, 1.2, 1.) + rng.normal(size=3) * .22 + (0, 0, .35); down = np.array((d[0] * .5, d[1] * .5, -.75)) + rng.normal(size=3) * .25; s = rng.uniform(.11, .19) * (1.35 if far else 1.); col = int(rng.choice((0, 1, 1, 2, 2, 3))); down /= np.linalg.norm(down); nrm -= down * (nrm @ down); nrm /= np.linalg.norm(nrm); side = np.cross(down, nrm)
        q.leaf(c, down, nrm, s, s * .78, .35, .14, col, 0, 'broad', 3)
        for m in (-1, 1): q.leaf(c - down * s * .22, side * m * .92 + down * .40, nrm, s * .88, s * .74, .35, .14, col, 0, 'broad', 3)
        if not far and i % 3 == 0: q.stem([c * .72, c * .9 + (0, 0, .02), c], .0032, 0)
    for i in range(5 if far else 16):
        a = rng.uniform(0, 2 * math.pi); b = np.array((1.1 * math.cos(a), .74 * math.sin(a), rng.uniform(.2, .8))); e = b + np.array((math.cos(a), math.sin(a), 0)) * rng.uniform(.2, .5) + (0, 0, rng.uniform(-.1, .22)); q.stem([b * .85, b, (b + e) / 2 + (0, 0, .07), e], .0032, 0)
        for t in (.5, 1.): q.leaf(b + (e - b) * t, (math.cos(a), math.sin(a), -.3), (0, 0, 1.), .07, .05, .3, .15, 3, 0, 'broad', 2)
    greens(p, 'kudzu', (.60, .72, .42))


@prop('lane_litter_patch', '바닥에 흩어진 마른 낙엽. 폭 1.7 m, 깊이 1.2 m. 가운데가 두껍고 가장자리는 드문드문. 바닥이 z=0')
def _(p, far):
    q = Plant(p, far, 1181); rng = np.random.default_rng(1182)
    for i in range(110 if far else 420):
        a = rng.uniform(0, 2 * math.pi); r = rng.random() ** .72; c = (.85 * r * math.cos(a), .60 * r * math.sin(a), .004 + .020 * (1 - r) ** 2 * rng.random()); b = rng.uniform(0, 2 * math.pi); col, row = ((7, 3), (5, 3), (1, 3), (7, 0), (3, 2))[int(rng.choice(5, p=(.36, .22, .2, .16, .06)))]
        q.leaf(c, (math.cos(b), math.sin(b), rng.uniform(.0, .22)), (rng.normal() * .22, rng.normal() * .22, 1.), rng.uniform(.045, .085) * (1.5 if far else 1.), rng.uniform(.018, .032) * (1.5 if far else 1.), rng.uniform(-.2, .7), rng.uniform(.1, .5), col, row, 'broad', 2 if far else 3)
    greens(p, 'fallen_dry', (.86, .78, .66))


# ---------------------------------------------------------------- 작은 것
@prop('lane_light_stake', '덤불 속 말뚝에 단 네모 투광등. 높이 0.72 m. 흰 등 틀에 어두운 유리, 뒤에 식힘 날개, ㄷ자 받침, 아연 말뚝 둘. 앞이 -y, 위로 25도')
def _(p, far):
    s = 1 if far else 3; metals(p); p.mat('body', '#ffffff', .5, .1, tex=paint('#8b8f8d', 1191, 256, streak=.25, rust=.06, dirt=.25, edge=.1, fade=.1)); p.mat('glass', '#20272c', .08, .1); p.mat('cable', '#17181a', .7)
    for x in (-.10, .10): p.seg('zinc', (x, .02, -.25), (x, .02, .46), .013, n=6 if far else 16)
    for z in (.20, .44): p.rbox('zinc', -.125, .125, .004, .036, z - .012, z + .012, r=.002, seg=s)
    with p.at(0, 0, .60, pitch=-25):
        p.rbox('body', -.135, .135, -.045, .045, -.105, .105, r=.012, seg=s); p.rbox('glass', -.113, .113, -.0475, -.040, -.083, .083, r=.004, seg=1)
        if not far:
            for i in range(9): p.rbox('body', -.108 + i * .027 - .003, -.108 + i * .027 + .003, .044, .072, -.085, .085, r=.002, seg=1)
            for x in (-.122, .122):
                for z in (-.092, .092): p.seg('zinc', (x, -.049, z), (x, -.044, z), .0045, n=8)
    for x in (-.146, .146): p.rbox('zinc', x - .004, x + .004, -.014, .014, .452, .615, r=.002, seg=s); p.seg('zinc', (x - .009, 0, .60), (x + .009, 0, .60), .011, n=6)
    p.rbox('zinc', -.150, .150, -.014, .014, .448, .456, r=.002, seg=s)
    if not far: p.path('cable', [(.03, .05, .56), (.05, .11, .50), (.07, .07, .34), (.085, .036, .18), (.09, .05, .02), (.10, .10, -.05)], .0048, n=9, bend=.02)


@prop('lane_post_worn', '덤불가의 낡은 콘크리트 말뚝. 0.12 m 각, 높이 0.78 m. 머리는 네모뿔로 깎였고 한 모서리가 깨짐')
def _(p, far):
    n = 3 if far else 26; p.mat('worn', '#ffffff', .97, tex=concrete(1201, 256, 768, '#8d877a', .7, 1.)); rng = np.random.default_rng(1202); W = .06; Z = np.concatenate([np.linspace(-.25, .72, n), [.735, .755, .775]]); K = [(-1, -1), (0, -1.0), (1, -1), (1.0, 0), (1, 1), (0, 1.0), (-1, 1), (-1.0, 0)]; V, UV = [], []
    ring = [(a * (1 if abs(a) + abs(b) < 2 else .97), b * (1 if abs(a) + abs(b) < 2 else .97)) for a, b in K]; m = len(ring)
    for i, z in enumerate(Z):
        k = 1. if z <= .72 else 1 - ((z - .72) / .055) ** 1.3 * .82
        for j in range(m + 1):
            a, b = ring[j % m]; chip = .20 * math.exp(-((z - .66) / .07) ** 2) if j % m in (2,) else 0; r = W * k * (1 - chip) + (rng.normal() * .0009 if j < m else 0); V.append((a * r, b * r, z)); UV.append((j / m * 2, 1 - (z + .25) / 1.03))
    for i in range(len(Z)): V[i * (m + 1) + m] = V[i * (m + 1)]
    p.add('worn', V, quads(len(Z), m + 1), UV, smooth=False); a = (len(Z) - 1) * (m + 1); p.add('worn', V[a:a + m] + [(0, 0, .777)], sum(([j, (j + 1) % m, m] for j in range(m)), []), [(.5, .1)] * (m + 1))


@prop('lane_elbow_vent', '담 위로 솟아 앞으로 꺾인 흰 관. 지름 0.09 m, 높이 0.42 m. 아래로 굽은 입, 이음 고리와 물때. 바닥 가운데가 원점, 입은 -y')
def _(p, far):
    n = 12 if far else 36; p.mat('pvc', '#ffffff', .42, tex=paint('#8b8d88', 1211, 256, streak=.35, dirt=.30, edge=0, fade=.1)); p.mat('mouth', '#17181a', .95)
    A = np.linspace(0, math.pi * .93, 6 if far else 15); C = [(0, 0, -.06), (0, 0, .26)] + [(0, -.085 + .085 * math.cos(a), .28 + .085 * math.sin(a)) for a in A] + [(0, -.170, .20)]
    p.path('pvc', C, .045, n=n, bend=.02, caps=False); p.lathe_at('pvc', 0, 0, .215, [(.045, 0), (.052, .003), (.052, .052), (.045, .055)], n); p.lathe_at('pvc', 0, -.170, .195, [(.045, .045), (.052, .042), (.052, 0), (.041, 0), (.041, .03)], n)
    with p.at(0, -.170, .222): p.disc('mouth', 0, 0, 0, .042, n, up=False)
