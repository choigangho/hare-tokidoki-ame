"""상점가 남쪽 뒷골목(N301·N306)의 단팥집 앞과 어귀: 해진 줄무늬 차양, 칠판, 안내 벽보, 보행자 표지, 거리 깃발, 묵은 자전거.

모양은 거리 사진에서 읽었다. 글과 그림은 모두 지어냈고 실제 상호는 넣지 않는다.
"""
import math
import numpy as np
from PIL import Image
from street_lib import PROPS, noise, oval, paint, prop, supersample
from street_foot import BLUE, PALE, person, sheet
from street_mid import screw, wood
from street_mouth import cloth, column, folds, weave, word
from street_signs import panel, rounded, wear


def stripes(seed, w=2048, h=512):
    """노랑·파랑 줄무늬 천. 위(벽 쪽)는 볕에 하얗게 바랬고 자락은 때가 탔다."""
    def go(d, k):
        d.rectangle([0, 0, w * k, h * k], fill='#b79a45'); n = 13; s = w / n
        for i in range(n):
            x = i * s; d.rectangle([x * k, 0, (x + s * .46) * k, h * k], fill='#2f5f94')
            for a, b in ((.10, .145), (.315, .36)): d.rectangle([(x + s * a) * k, 0, (x + s * b) * k, h * k], fill='#c9c6b6')
            d.rectangle([(x + s * .46) * k, 0, (x + s * .50) * k, h * k], fill='#c9c6b6'); d.rectangle([(x + s * .965) * k, 0, (x + s) * k, h * k], fill='#c9c6b6'); d.rectangle([(x + s * .72) * k, 0, (x + s * .735) * k, h * k], fill='#7d7348')
    a = np.asarray(supersample((w, h), go, 1), float); rng = np.random.default_rng(seed); y = np.linspace(0, 1, h)[:, None]
    f = (np.clip(1 - y / .62, 0, 1) ** .7 * (.62 + .25 * noise(w, h, 90, rng)))[..., None]; a = a * (1 - f) + np.array([170, 164, 136]) * f       # 바랜 윗면
    m = (np.clip(noise(w, h, 60, rng) * .6 + noise(w, h, 15, rng) * .4 - .36, 0, 1) * 1.9 * (.35 + .8 * np.exp(-((y - .68) / .10) ** 2)))[..., None]; a = a * (1 - m) + np.array([78, 76, 58]) * m
    run = np.asarray(Image.fromarray((rng.random((3, 160)) ** 3 * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), float) / 255; a *= (1 - .32 * run * (.3 + .7 * y))[..., None]; a = a * .84 + np.array([92, 88, 70]) * .16; a *= (1 + (rng.random((h, w)) - .5) * .06)[..., None]
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


@prop('mouth_awning_worn', '해진 줄무늬 차양. 폭 1.90 m, 벽에서 0.95 m, 앞자락 아래로 헌 천이 늘어졌다. 벽면이 y=0, 앞자락 아래 끝 가운데가 z=0')
def _(p, far):
    p.mat('canvas', '#ffffff', .85, tex=stripes(1101, 1024 if far else 2048), double=True); p.mat('frame', '#ffffff', .5, .15, tex=paint('#7b7a70', 1102, 128, rust=.55, dirt=.4)); p.mat('rope', '#a79f8a', .9)
    W, D, top, front = .95, .95, .66, .20; nx, nz = (26, 12) if far else (150, 56); rng = np.random.default_rng(1103); ph = rng.uniform(0, 6.28, 6); V, UV, F = [], [], []; ribs = (-W, -.32, .32, W); cut = .776        # 천 무늬를 폭에 맞춰 잘라 쓴다
    def sag(x): a = max(r for r in ribs[:-1] if r <= x + 1e-6) if x < W else ribs[-2]; b = next(r for r in ribs if r > a); t = (x - a) / (b - a); return 4 * t * (1 - t)
    for j in range(nz + 1):
        v = j / nz
        for i in range(nx + 1):
            x = -W + 2 * W * i / nx; s = sag(x)
            if v < .66:
                t = v / .66; y = -D * t; z = top + (front - top) * t - .095 * s * math.sin(math.pi * t) - .014 * s * t + .006 * math.sin(21 * x + 5 * t + ph[0]) * t
            else:
                t = (v - .66) / .34; hem = .205 + .018 * math.sin(5.1 * x + ph[1]) + .010 * math.sin(17 * x + ph[2]); y = -D - .010 - .030 * t * math.sin(9.5 * x + ph[3]) - .016 * t * math.sin(23 * x + 2 * t + ph[4]) + .02 * t; z = front - .014 * s - hem * t
            V.append((x, y, z)); UV.append((i / nx * cut, v))
    for j in range(nz):
        for i in range(nx): a = j * (nx + 1) + i; b = a + nx + 1; F += [a, b, b + 1, a, b + 1, a + 1]
    p.add('canvas', V, F, UV, smooth=True)
    # 옆 세모 자락
    for s in (-1, 1):
        q = 3 if far else 14; V, UV, F = [], [], []
        for i in range(q + 1):
            t = i / q; z1 = top + (front - top) * t
            for j in range(q + 1): e = j / q; V.append((s * (W + .012 * math.sin(6 * t + 9 * e) * e), -D * t, z1 - e * (.09 + .115 * t + .02 * math.sin(11 * t + s)))); UV.append(((.02 if s < 0 else .68) + .08 * t, .66 + .34 * e))
        for i in range(q):
            for j in range(q): a = i * (q + 1) + j; b = a + q + 1; F += [a, b, b + 1, a, b + 1, a + 1]
        p.add('canvas', V, F, UV, smooth=True)
    # 앞자락 밑으로 풀려 늘어진 헌 천: 고리마다 집혀 물결치고 오른쪽 끝은 찢겨 길게 내려온다.
    q, r = (30, 6) if far else (180, 26); V, UV, F = [], [], []; hold = np.array([-.92, -.62, -.28, .06, .36, .67, .94])
    for j in range(r + 1):
        e = j / r
        for i in range(q + 1):
            x = -.92 + 1.86 * i / q; k = int(np.clip(np.searchsorted(hold, x) - 1, 0, 5)); t = (x - hold[k]) / (hold[k + 1] - hold[k]); s = 4 * t * (1 - t); tail = max(0, (x - .60) / .34)
            drop = .085 + .075 * s * (1 + .4 * math.sin(k * 2.1)) + tail ** 1.3 * (.15 + .035 * math.sin(41 * x) + .02 * math.sin(67 * x + 1)); y = -D + .050 + .035 * math.sin(13 * x + 2.2 * e) * e + .020 * math.sin(31 * x + ph[5]) * e; z = front - .165 - .045 * s - drop * e
            V.append((x, y, z)); UV.append(((x + W) / (2 * W) * .75 + .02 * e, .70 + .30 * e))
    for j in range(r):
        for i in range(q): a = j * (q + 1) + i; b = a + q + 1; F += [a, b, b + 1, a, b + 1, a + 1]
    p.add('canvas', V, F, UV, smooth=True); n = 6 if far else 12
    p.seg('frame', (-W, -D + .004, front - .016), (W, -D + .004, front - .016), .013, n=n); p.seg('frame', (-W, -.02, top - .012), (W, -.02, top - .012), .013, n=n)
    for x in ribs: p.seg('frame', (x * .995, -.02, top - .018), (x * .995, -D, front - .016), .010, n=n)
    for x in (-W * .98, W * .98): p.seg('frame', (x, 0, top - .52), (x, -D + .02, front - .02), .010, n=n); p.rbox('frame', x - .030, x + .030, -.012, 0, top - .57, top - .47, r=.003, seg=1)
    if not far:
        for x in hold[1:-1]: p.ring('rope', (x, -D + .02, front - .09), .075, .0035, axis='x', n=18, m=5)


def chalk(seed, size, draw, base='#23282a'):
    """덜 지워진 분필 자국이 남은 칠판."""
    im = np.asarray(supersample(size, draw, 2), float); w, h = size; rng = np.random.default_rng(seed); board = np.ones((h, w, 3)) * [int(base[i:i + 2], 16) for i in (1, 3, 5)]; ink = np.clip((im.mean(2) / 255), 0, 1); ink *= .55 + .55 * (rng.random((h, w)) > .28); smear = noise(w, h, 60, rng) * .10 + np.asarray(Image.fromarray((ink * 255).clip(0, 255).astype(np.uint8)).resize((w // 24, h // 24)).resize((w, h), Image.BICUBIC), float) / 255 * .20
    tint = im / np.maximum(im.mean(2, keepdims=True), 1) * 205; t = np.clip(ink + smear, 0, 1)[..., None]; return Image.fromarray((board * (1 - t) + np.clip(tint, 0, 235) * t).clip(0, 255).astype(np.uint8))


@prop('mouth_chalk_stand', '단팥집 앞 검은 접이식 칠판. 폭 0.44 m, 높이 0.92 m. 앞뒤에 분필 글씨. 다리가 앞뒤로 벌어진다')
def _(p, far):
    def one(d, k):
        d.rectangle([0, 0, 400 * k, 700 * k], fill='#000000'); w = '#ffffff'; word(d, k, '本日の甘味', 200, 62, 58, w, 1, wide=340); d.line([(40 * k, 108 * k), (360 * k, 104 * k)], fill='#e7c66a', width=5 * k)
        for i, (a, b) in enumerate((('おしるこ', '450'), ('豆かん', '500'), ('葛もち', '480'))): y = 164 + i * 70; word(d, k, a, 38, y, 46, w, 1, anchor='lm'); word(d, k, b, 362, y, 42, '#e7c66a', 0, anchor='rm')
        d.arc([86 * k, 400 * k, 314 * k, 610 * k], 0, 180, fill=w, width=9 * k); d.ellipse([86 * k, 470 * k, 314 * k, 536 * k], outline=w, width=8 * k); d.rectangle([164 * k, 606 * k, 236 * k, 622 * k], outline=w, width=6 * k)
        for x, y, r in ((160, 482, 24), (206, 470, 26), (250, 486, 22)): d.ellipse([(x - r) * k, (y - r) * k, (x + r) * k, (y + r) * k], outline='#f0b7b0', width=6 * k)
        for i in range(3): d.line([((150 + i * 50 + 10 * math.sin(t / 3)) * k, (440 - t * 5) * k) for t in range(14)], fill=w, width=5 * k)
        word(d, k, 'あります', 200, 660, 42, w, 1)
    def two(d, k):
        d.rectangle([0, 0, 400 * k, 700 * k], fill='#000000'); column(d, k, '甘味処', 200, 130, 150, '#ffffff', 3); word(d, k, '営業中', 200, 600, 92, '#e7c66a', 2)
    p.mat('one', '#ffffff', .8, tex=chalk(1111, (400, 700), one)); p.mat('two', '#ffffff', .8, tex=chalk(1112, (400, 700), two)); p.mat('frame', '#ffffff', .6, tex=wood('#2c2a28', 1113, 128, 512, .5, .35)); p.mat('steel', '#7a776d', .45, .3); a = 13
    for s, art in ((1, 'one'), (-1, 'two')):
        with p.at(0, 0, .905, yaw=0 if s > 0 else 180):
            with p.at(0, -.012, 0, pitch=-a):
                p.box(art, -.185, .185, -.012, -.002, -.74, -.045, fit=('-y',), mats={k: 'frame' for k in ('+y', '-x', '+x', '+z', '-z')})
                for x0, x1, z0, z1 in ((-.220, -.180, -.925, 0), (.180, .220, -.925, 0), (-.18, .18, -.050, -.008), (-.18, .18, -.775, -.735)): p.rbox('frame', x0, x1, -.020, .004, z0, z1, r=.004, seg=1 if far else 2)
    for x in (-.15, .15): p.rbox('steel', x - .022, x + .022, -.028, .028, .893, .908, r=.004, seg=1)
    if not far: [p.path('steel', [(x, -.105, .44), (x, 0, .405), (x, .105, .44)], .0028, n=5) for x in (-.205, .205)]


@prop('mouth_map_notice', '벽에 붙인 「坂道だより」 안내 벽보. 0.36×0.28 m. 벽면이 y=0, 가운데가 원점')
def _(p, far):
    def art(d, k):
        d.rectangle([0, 0, 720 * k, 560 * k], fill='#d6d4c8'); d.rectangle([18 * k, 18 * k, 702 * k, 542 * k], outline='#4c5358', width=4 * k); word(d, k, '坂道だより', 250, 66, 66, '#2f3a40', 2); word(d, k, '春の号', 590, 70, 40, '#a34a3c', 1); rng = np.random.default_rng(7)
        for i in range(9): x = 60 + i * 38; d.line([(x * k, 126 * k), ((x + rng.uniform(-22, 22)) * k, 430 * k)], fill='#b4b3a6', width=4 * k)
        for i in range(6): y = 140 + i * 50; d.line([(44 * k, y * k), (386 * k, (y + rng.uniform(-18, 18)) * k)], fill='#b4b3a6', width=4 * k)
        d.line([(60 * k, 400 * k), (150 * k, 330 * k), (190 * k, 240 * k), (300 * k, 210 * k), (370 * k, 140 * k)], fill='#cfa63a', width=16 * k, joint='curve'); d.line([(44 * k, 420 * k), (386 * k, 440 * k)], fill='#6b8fa6', width=22 * k)
        for x, y in ((150, 330), (300, 210), (230, 350)): d.ellipse([(x - 13) * k, (y - 13) * k, (x + 13) * k, (y + 13) * k], fill='#b5473a')
        for i in range(11): y = 134 + i * 28; d.rectangle([420 * k, y * k, rng.uniform(560, 680) * k, (y + 9) * k], fill='#6f7373' if i % 4 else '#a34a3c')
        d.rectangle([44 * k, 462 * k, 676 * k, 520 * k], fill='#c8b46a'); word(d, k, '足もとに気をつけてお歩きください', 360, 491, 34, '#3a3a34', 1, wide=600)
    p.mat('paper', '#ffffff', .8, tex=wear(supersample((720, 560), art, 2), 1131, .10, .30), double=True); p.mat('tape', '#a9a184', .4, double=True); sheet(p, far, 'paper', 0, 0, .36, .28, 1132, .014)
    if not far:
        for x, z, t in ((-.165, .125, 40), (.165, .125, -42), (-.165, -.125, -38), (.160, -.128, 45)):
            with p.at(x, -.0055, z, roll=t): p.face('tape', (-.030, 0, -.009), (1, 0, 0), (0, 0, 1), .060, .018, True)


@prop('mouth_walk_round', '기둥에 두른 보행자 전용 표지와 시간판. 지름 0.60 m. 기둥 가운데가 원점, 판은 앞으로 0.16 m, z 의 0 은 둥근 판 가운데')
def _(p, far):
    def walk(d, k): s = 480 * k; d.ellipse([0, 0, s, s], fill=PALE); d.ellipse([s * .025, s * .025, s * .975, s * .975], fill=BLUE); person(d, s, .38, .50, .62, 1, PALE); person(d, s, .69, .60, .40, 1, PALE); d.line([(.52 * s, .485 * s), (.60 * s, .575 * s)], fill=PALE, width=int(.034 * s))
    def hours(d, k): d.rectangle([0, 0, 480 * k, 240 * k], fill='#dcdbd2'); d.rounded_rectangle([10 * k, 10 * k, 470 * k, 230 * k], 18 * k, outline='#3c4148', width=5 * k); word(d, k, '自転車を除く', 240, 76, 62, '#2c3038', 1, wide=410); word(d, k, '11－20', 240, 164, 84, '#2c3038', 1)
    p.mat('walk', '#ffffff', .4, tex=wear(supersample((480, 480), walk, 3), 1141, .10, .22)); p.mat('hours', '#ffffff', .45, tex=wear(supersample((480, 240), hours, 3), 1142, .10, .22)); p.mat('back', '#ffffff', .5, .25, tex=paint('#8a8d8b', 1143, 128, rust=.15, dirt=.3)); y = -.160; A = np.linspace(0, math.tau, 24 if far else 72, endpoint=False)
    panel(p, far, [(.30 * math.cos(a), .30 * math.sin(a)) for a in A], y, .003, 'walk', 'back'); panel(p, far, rounded([(-.20, -.54), (.20, -.54), (.20, -.34), (-.20, -.34)], .015, 4), y, .003, 'hours', 'back')
    for z in (.13, -.13, -.44):
        p.box('back', -.16, .16, y + .003, y + .015, z - .013, z + .013); p.path('back', [(-.115, y + .012, z), (-.122, .03, z), (-.07, .118, z), (.07, .118, z), (.122, .03, z), (.115, y + .012, z)], .006, n=5 if far else 8, bend=.05)
        if not far: [screw(p, 'back', x, y - .0005, z, .006) for x in (-.09, .09) if abs(x) > 0 and z != .13 or z == .13]


@prop('mouth_street_banner', '지붕 밑에 매단 잿빛과 노랑 거리 깃발 「坂の町 夕涼み」. 1.0×1.55 m, 양면. 가로대 가운데가 원점')
def _(p, far):
    def art(d, k):
        d.rectangle([0, 0, 640 * k, 992 * k], fill='#6e7480'); y = '#c4a92c'; d.pieslice([330 * k, -160 * k, 860 * k, 370 * k], 0, 360, fill=y); d.polygon([(400 * k, 992 * k), (400 * k, 640 * k), (470 * k, 560 * k), (540 * k, 640 * k), (640 * k, 600 * k), (640 * k, 992 * k)], fill=y)
        for i in range(5): x = 40 + i * 74; h = (150, 210, 120, 180, 90)[i]; d.rectangle([x * k, (992 - h) * k, (x + 60) * k, 992 * k], fill=y); d.polygon([((x - 8) * k, (992 - h) * k), ((x + 68) * k, (992 - h) * k), ((x + 30) * k, (992 - h - 34) * k)], fill=y); d.rectangle([(x + 20) * k, (992 - h + 26) * k, (x + 38) * k, (992 - h + 48) * k], fill='#6e7480')
        column(d, k, '坂の町', 190, 170, 150, y, 3); column(d, k, '夕涼み', 520, 110, 96, '#6e7480', 2); column(d, k, '宵の市', 330, 420, 58, y, 1)
    im = weave(supersample((640, 992), art, 2), 1151, .10, .22); p.mat('cloth', '#ffffff', .75, tex=im); p.mat('cloth_back', '#ffffff', .75, tex=im); p.mat('bar', '#ffffff', .5, .2, tex=paint('#8b8d88', 1152, 128, rust=.3, dirt=.3)); p.mat('rope', '#b7b09d', .9)
    b = folds(17, .10, .05); f = lambda u, v: (lambda q: (q[0], q[1] * (1 + .3 * math.sin(3 * u)), q[2]))(b(.25 + .6 * abs(u - .5), v)); nx, nz = (6, 10) if far else (36, 60)
    with p.at(-.5, -.003, -.03): cloth(p, 'cloth', 1.0, 1.55, f, nx, nz)
    with p.at(.5, .003, -.03, yaw=180): cloth(p, 'cloth_back', 1.0, 1.55, lambda u, v: (lambda q: (-q[0], -q[1], q[2]))(f(1 - u, v)), nx, nz)
    p.seg('bar', (-.56, 0, 0), (.56, 0, 0), .014, n=8 if far else 14); n = 9
    for i in range(n): x = -.47 + .94 * i / (n - 1); p.ring('rope', (x, 0, -.016), .030, .004, axis='x', n=8 if far else 16, m=4)
    for x in (-.45, .45): p.seg('rope', (x, 0, .01), (x, 0, .36), .004, n=5)


def wire_basket(p, far, mat, x0, x1, z0, z1, w0, w1, rows, cols, r=.0022, seed=1):
    """철사로 짠 바구니. 위가 조금 벌어진다. 가로줄 rows, 한 바퀴 세로줄 cols."""
    rng = np.random.default_rng(seed)
    def at(t, v): 
        g = (x1 - x0) * .10 * v; w = w0 + (w1 - w0) * v; P = [(x0 - g, -w), (x1 + g, -w), (x1 + g, w), (x0 - g, w)]; L = [math.dist(P[i], P[(i + 1) % 4]) for i in range(4)]; s = (t % 1) * sum(L); i = 0
        while s > L[i]: s -= L[i]; i += 1
        a, b = np.array(P[i]), np.array(P[(i + 1) % 4]); q = a + (b - a) * s / L[i]; return (*q, z0 + (z1 - z0) * v)
    # 옆면은 곧으니 모서리 둘레에만 점을 둔다.
    c = np.cumsum([x1 - x0, 2 * w0, x1 - x0, 2 * w0]) / (2 * (x1 - x0) + 4 * w0); T = [0] + [c[k] + d for k in range(4) for d in ((0,) if far else (-.012, 0, .012)) if c[k] + d <= 1]
    for i in range(rows + 1): v = i / rows; p.path(mat, [at(t, v) for t in T], r * (2.0 if i in (0, rows) else 1), n=3 if far else 5, bend=.001, steps=1 if far else 2)
    if far:  # 철사 수는 그대로 두고 가운데 꺾임만 뺀다. 줄이면 13 m 에서 바뀌는 순간이 보인다.
        for j in range(cols): p.seg(mat, at(j / cols, 0), at(j / cols, 1), r, n=3, caps=False)
    for j in range(0 if far else cols): t = j / cols; p.path(mat, [at(t, 0), at(t + rng.uniform(-.002, .002), .5), at(t, 1)], r, n=4, bend=.001, steps=2)
    for i in range(1, 7): x = x0 + (x1 - x0) * i / 7; p.seg(mat, (x, -w0, z0), (x, w0, z0), r, n=3 if far else 4)
    for i in range(1, 6): y = -w0 + 2 * w0 * i / 6; p.seg(mat, (x0, y, z0), (x1, y, z0), r, n=3 if far else 4)


def bare_bike(p, far):
    """원래 바구니를 뺀 동네 자전거. 손잡이와 살을 묵은 쇠빛으로 낮춘다."""
    ride = PROPS['bike_city'][0]; kept = ride.__globals__['basket']; ride.__globals__['basket'] = lambda *a, **k: None
    try: ride(p, far)
    finally: ride.__globals__['basket'] = kept
    p.mat('chrome', '#6f7070', .42, .55)


@prop('mouth_bike_old', '갈색 안장과 녹슨 철사 앞바구니의 묵은 자전거. 짐받이가 크다. 길이 1.80 m. 색을 주면 차체에 곱한다')
def _(p, far):
    bare_bike(p, far); p.mat('seat', '#6b4530', .55); n = 5 if far else 8
    for y in (-.095, .095): p.path('steel', [(-.38, y * .6, .762), (-.42, y, .770), (-.86, y, .770), (-.88, y * .8, .790)], .006, n=n)
    for x in (-.45, -.58, -.71, -.84): p.seg('steel', (x, -.095, .770), (x, .095, .770), .005, n=n)
    p.mat('rusty', '#ffffff', .7, .1, tex=paint('#6a4f3c', 1161, 128, rust=.8)); wire_basket(p, far, 'rusty', .43, .75, .700, .985, .165, .215, 10, 52, .0027, 1162)


@prop('mouth_bike_dark', '검은 철망 앞바구니를 단 자전거. 길이 1.80 m. 색을 주면 차체에 곱한다')
def _(p, far):
    bare_bike(p, far); p.mat('seat', '#2a2725', .55); p.mat('mesh', '#1f2021', .55, .2); wire_basket(p, far, 'mesh', .43, .73, .700, .960, .155, .200, 12, 46, .0022, 1163)


@prop('mouth_bike_draped', '앞바구니에 검은 겉옷을 걸치고 짐받이에 방석 깐 바구니를 단 자전거. 길이 1.80 m. 색을 주면 차체에 곱한다')
def _(p, far):
    bare_bike(p, far); p.mat('seat', '#2b2926', .55); p.mat('mesh', '#1f2021', .55, .2); p.mat('pad', '#8b8272', .9)
    wire_basket(p, far, 'mesh', .43, .73, .700, .945, .155, .200, 8, 40, .0022, 1164); wire_basket(p, far, 'mesh', -.84, -.46, .765, 1.045, .170, .205, 12, 52, .0024, 1165); p.rbox('pad', -.815, -.485, -.150, .150, .772, .822, r=.020, seg=1 if far else 4)
    rng = np.random.default_rng(1171); w, h = (14, 14) if far else (60, 60); a = np.asarray(paint('#26282b', 1172, 256, streak=.05, dirt=.15), float); p.mat('coat', '#ffffff', .95, tex=Image.fromarray(a.astype(np.uint8)), double=True); H = noise(w + 1, h + 1, max(2, w // 8), rng) + .5 * noise(w + 1, h + 1, max(2, w // 18), rng); V, UV, F = [], [], []
    for j in range(h + 1):
        for i in range(w + 1):
            u, v = i / w * 2 - 1, j / h * 2 - 1; x = .57 + u * .215; y = v * .235; r = max(abs(u) ** 3, abs(v) ** 3); out = max(0, abs(u) - .68) / .32, max(0, abs(v) - .70) / .30
            z = .995 - .015 * (u * u + v * v) + .035 * H[j, i] - .20 * out[0] ** 1.2 * (1 + .4 * math.sin(5 * v)) - .26 * out[1] ** 1.1 * (1 + .35 * math.sin(6 * u + 1)); x = .57 + math.copysign(min(abs(u), .74 + .10 * abs(u)) * .245, u); y = math.copysign(min(abs(v), .76 + .10 * abs(v)) * .245, v)
            low = .755 + .035 * math.sin(4 * u + 3 * v); z = z if z > low + .06 else low + .06 * math.exp((z - low - .06) / .06)        # 모서리가 가시처럼 처지지 않게 단을 고른다
            V.append((x + .02 * (H[j, i] - .7) * out[0], y + .03 * math.sin(14 * u) * out[1], z)); UV.append((i / w, j / h))
    for j in range(h):
        for i in range(w): q = j * (w + 1) + i; b = q + w + 1; F += [q, q + 1, b + 1, q, b + 1, b]
    p.add('coat', V, F, UV, smooth=True)
