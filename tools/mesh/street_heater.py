"""집 벽의 온수기와 집 앞에 내놓은 세탁기."""
import math
import numpy as np
from PIL import Image
from street_lib import paint, prop, sticker, supersample
from street_meter import outline, screw

V3 = lambda *q: np.array(q, float)


def slot(p, x, z, a, b, y, far, rim='rim'):
    """옆으로 긴 배기구. 둥근 테 안쪽이 어둡고 위아래로 살이 하나씩 있다."""
    k = 3 if far else 8; O = outline(x - a, x + a, z - b, z + b, b * .98, b * .98, k); c = V3(x, z); n = len(O)
    rows = [(O + np.sign(O - c) * .006, y + .001), (O + np.sign(O - c) * .004, y - .006), (O, y - .007), (O - np.sign(O - c) * .003, y - .002)]
    V = np.concatenate([np.column_stack([q[:, 0], np.full(n, yy), q[:, 1]]) for q, yy in rows]); F = []
    for i in range(len(rows) - 1):
        for j in range(n): s, t = i * n + j, i * n + (j + 1) % n; F += [s, t, t + n, s, t + n, s + n]
    F = np.array(F).reshape(-1, 3); q = V[F[0]]
    if np.cross(q[1] - q[0], q[2] - q[0]) @ (q[0] - V3(x, q[0][1], z)) < 0: F = F[:, ::-1]
    p.add(rim, V, F, [(0, 0)] * len(V), smooth=True); I = O - np.sign(O - c) * .002; m = len(I)
    p.add('black', [(u, y - .0012, v) for u, v in I], sum(([0, i, i + 1] for i in range(1, m - 1)), []), [(0, 0)] * m)
    if not far:
        for s in (-1, 1): p.bar(rim, (x - a * .86, y - .004, z + s * b * .38), (x + a * .86, y - .004, z + s * b * .38), .004, .0045)


def note(seed):
    """글줄이 잔뜩인 안내문. 읽히지 않는다."""
    rng = np.random.default_rng(seed)
    def go(d, k):
        d.rectangle([0, 0, 200 * k, 150 * k], fill='#d3d2ca')
        for i in range(11):
            x = 8
            while x < 180: L = rng.uniform(6, 26); d.rectangle([x * k, (8 + 12.6 * i) * k, min(x + L, 192) * k, (12 + 12.6 * i) * k], fill='#777a7a' if i else '#8d3f36'); x += L + rng.uniform(3, 9)
    return supersample((200, 150), go, 2)


def dots(seed):
    """네모 점이 박힌 표."""
    a = (np.random.default_rng(seed).random((21, 21)) > .5) * 150. + 60; a[0], a[-1], a[:, 0], a[:, -1] = 205, 205, 205, 205; return Image.fromarray(a.astype(np.uint8)).resize((84, 84), Image.NEAREST).convert('RGB')


def shell(p, far, w, d, h, tone, seed, z0, rust=0., punched=False):
    """요즘 벽걸이 온수기의 몸통. 앞판이 앞으로 한 겹 나오고 위에 긴 배기구가 있다."""
    p.mat('body_paint', '#ffffff', .42, tex=paint(tone, seed, 512, rust=rust, streak=.09, dirt=.16, edge=.05)); p.mat('rim', '#8f9392', .35, .55); p.mat('black', '#17191a', .8); p.mat('steel', '#8f9290', .45, .6); p.mat('gap', '#5c5e5b', .9)
    s = 1 if far else 3; f = -d; p.rbox('body_paint', -w / 2, w / 2, f + .030, 0, z0, z0 + h, r=.008, seg=s); p.rbox('gap', -w / 2 + .004, w / 2 - .004, f + .024, f + .034, z0 + .004, z0 + h - .004, r=.002, seg=1); p.rbox('body_paint', -w / 2, w / 2, f, f + .026, z0 + .002, z0 + h - .002, r=.010, seg=s)
    slot(p, 0 if not punched else w * .14, z0 + h * (.90 if not punched else .82), w * (.40 if not punched else .26), .017 if not punched else .030, f, far)
    if far: return
    if punched:                                                                  # 아래쪽 동그란 구멍 줄
        for x0 in (-w * .38, w * .10):
            for i in range(7):
                for j in range(5): p.cyl('black', x0 + i * .0155 + .006, f - .0004, z0 + h * .36 + j * .0135 - .002, z0 + h * .36 + j * .0135 + .002, .0038, n=8)
    else:                                                                        # 두 칸으로 나뉜 통풍 살
        for x0 in (w * .10, w * .30):
            for j in range(9):
                z = z0 + h * .10 + j * .0165; p.box('black', x0 - .026, x0 + .026, f - .0006, f + .001, z, z + .007); p.bar('body_paint', (x0 - .027, f - .003, z + .0085), (x0 + .027, f - .003, z + .0085), .006, .0035)
    p.mat('note', '#ffffff', .55, tex=note(seed)); p.plate('note', -w * .16, f - .0010, z0 + h * (.52 if not punched else .50), w * .40, w * .30); p.mat('dots', '#ffffff', .55, tex=dots(seed)); p.plate('dots', w * .30, f - .0010, z0 + h * .44, .052, .052)
    p.box('steel', -w * .40, -w * .24, f - .0014, f, z0 + h * .775, z0 + h * .787)
    for x in (-w / 2 + .022, w / 2 - .022):
        for z in (z0 + .022, z0 + h - .020): screw(p, 'steel', x, f - .0004, z, .0045)
    # 벽에 거는 위아래 귀. 구멍이 뚫려 있다
    for z, u in ((z0 + h, 1), (z0, -1)):
        lo, hi = sorted((z - u * .02, z + u * .052)); p.rbox('body_paint', -w * .30, w * .30, -.0045, -.0005, lo, hi, r=.002, seg=1)
        for x in (-w * .22, w * .22): p.cyl('black', x, -.0050, z + u * .030 - .009, z + u * .030 + .009, .005, n=10)
        screw(p, 'steel', 0, -.0045, z + u * .032, .007)
    # 옆판의 누름 자국
    for s_ in (-1, 1):
        for t in (.30, .62): p.rbox('body_paint', s_ * w / 2 - .0022, s_ * w / 2 + .0022, -d * .72, -d * .22, z0 + h * t, z0 + h * (t + .20), r=.002, seg=1)
    # 밑면의 꼭지와 배수 마개
    for i, (x, r) in enumerate(((-.36, .012), (-.125, .014), (.11, .010), (.345, .010))): p.lathe_at('steel', x * w, -d * .52, z0 - .030, [(r * .8, -.012), (r * .8, .004), (r * 1.35, .005), (r * 1.35, .020), (r, .021), (r, .034)], 12)


@prop('heater_slim', '흰 벽걸이 온수기 몸통. 0.36×0.60 m, 깊이 0.23 m. 위에 긴 배기구, 아래에 통풍 살. 몸통 바닥 가운데가 원점이고 배관은 놓는 쪽에서 단다')
def _(p, far): shell(p, far, .36, .23, .60, '#c3c4bf', 4101, 0)


@prop('heater', '벽걸이 가스 온수기. 본체 0.47×0.60 m, 아래 배관 0.34 m 포함')
def _(p, far):
    w, d, b = .47, .24, .34; shell(p, far, w, d, .60, '#bdbcb1', 41, b, 0., True); p.mat('copper', '#7b5a41', .5, .6); p.mat('wrap', '#ffffff', .9, tex=paint('#cbc6b8', 43, 128, streak=.4, dirt=.5))
    for i, (x, r, m) in enumerate(((-.15, .017, 'wrap'), (-.075, .020, 'wrap'), (.01, .011, 'copper'), (.085, .014, 'steel'), (.15, .009, 'black'))):
        p.path(m, [(x, -d * .5, b + .02), (x, -d * .5, .13 + .025 * (i % 2)), (x, -.02 - r, .09 + .025 * (i % 2)), (x, -.012 - r, 0)], r, n=6 if far else 14, bend=.05)
        if not far and i < 4:
            with p.at(x, -d * .5, b - .05): p.lathe('steel', [(r + .003, -.020), (r + .007, -.018), (r + .007, .010), (r + .003, .012)], n=6)
            if m == 'wrap':                                                      # 보온재를 감은 테이프 이음
                for z in (b - .10, b - .15): p.ring('wrap', (x, -d * .5, z), r + .0005, .0016, axis='z', n=16, m=4)
    if not far: p.bar('black', (.01, -d * .5 - .016, b - .09), (.045, -d * .5 - .016, b - .09), .008, .014); p.bar('steel', (-w * .42, -.012, .055), (w * .42, -.012, .055), .024, .003)


@prop('washer', '집 앞에 내놓은 통돌이 세탁기. 0.55×0.48 m, 높이 0.98 m. 가운데서 접히는 뚜껑, 뒤쪽 조작판. 바닥 가운데가 원점, 앞이 -y')
def _(p, far):
    s = 1 if far else 4; W, D = .27, .235; p.mat('body_paint', '#ffffff', .38, tex=paint('#c9c9c5', 4111, 512, streak=.09, dirt=.3, edge=.04)); p.mat('top_paint', '#ffffff', .32, tex=paint('#cdcdca', 4112, 256, streak=.05, dirt=.12, edge=.05)); p.mat('black', '#202223', .8); p.mat('gap', '#74756f', .9); p.mat('steel', '#8f9290', .45, .6); p.mat('hose', '#8d908c', .7)
    for x in (-1, 1):
        for y in (-1, 1): p.lathe_at('black', x * .21, y * .18, 0, [(.026, 0), (.026, .016), (.018, .022), (.018, .06)], 8 if far else 16)
    p.rbox('black', -W + .012, W - .012, -D + .012, D - .012, .040, .075, r=.01, seg=1); p.rbox('body_paint', -W, W, -D, D, .062, .885, r=.030, seg=s); p.rbox('gap', -W + .006, W - .006, -D + .006, D - .006, .87, .90, r=.024, seg=s)
    # 윗틀. 앞이 조금 낮고 가장자리가 둥글다
    p.rbox('top_paint', -W - .004, W + .004, -D - .006, D + .004, .892, .945, r=.024, seg=s); p.rbox('top_paint', -W + .010, W - .010, .125, D - .006, .93, .985, r=.018, seg=s)
    p.rbox('gap', -W + .028, W - .028, -D + .020, .116, .940, .9475, r=.003, seg=1)
    for a, b, z in ((-D + .022, -.052, .9565), (-.048, .114, .9590)): p.rbox('top_paint', -W + .031, W - .031, a, b, .942, z, r=.006, seg=1 if far else 3)
    if far: return
    p.rbox('gap', -.055, .055, -D + .018, -D + .030, .946, .9575, r=.003, seg=1)       # 손을 넣는 홈
    def panel(d, k):
        d.rectangle([0, 0, 420 * k, 70 * k], fill='#a9adb0'); d.rounded_rectangle([250 * k, 14 * k, 330 * k, 56 * k], 5 * k, fill='#22292c')
        for i in range(5): d.rounded_rectangle([(18 + 44 * i) * k, 30 * k, (52 + 44 * i) * k, 52 * k], 5 * k, fill='#d5d6d2'); d.rectangle([(22 + 44 * i) * k, 16 * k, (46 + 44 * i) * k, 21 * k], fill='#5b6266')
        d.ellipse([352 * k, 12 * k, 398 * k, 58 * k], fill='#c98b86')
    p.mat('panel', '#ffffff', .4, tex=supersample((420, 70), panel, 2)); p.box('panel', -.20, .20, .142, .208, .984, .9862, fit=('+z',)); p.mat('pink', '#ffffff', .6, tex=note(4113)); p.box('pink', .06, .17, .040, .095, .9588, .9598, fit=('+z',))
    # 앞판의 누름 자국과 밑 틈, 옆 손잡이 홈, 뒤의 급수구와 회색 배수관
    p.rbox('body_paint', -W + .035, W - .035, -D - .0025, -D + .004, .14, .82, r=.0025, seg=2); p.mat('badge', '#ffffff', .5, tex=note(4114)); p.plate('badge', -.16, -D - .0035, .74, .085, .055)
    for x in (-1, 1): p.rbox('gap', x * W - .0015, x * W + .0015, -.055, .055, .70, .735, r=.001, seg=1)
    p.lathe_at('steel', -.16, .20, .98, [(.016, 0), (.016, .012), (.011, .014), (.011, .030)], 14)
    p.path('hose', [(.20, D + .012, .52), (.20, D + .040, .40), (.19, D + .040, .10), (.10, D + .035, .025), (-.18, D + .030, .022)], .017, n=12, bend=.06)
    for i in range(34): p.ring('hose', (.197, D + .040, .115 + i * .0085), .0172, .0018, axis='z', n=12, m=4)
