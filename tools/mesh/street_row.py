"""상점가 동쪽(N269)의 물건: 찻집의 천 간판, 문구점과 약국 간판, 새 차 깃발, 붉은 의자와 긴 의자, 관음죽, 계량기, 벽보.

모양과 비례는 N269 거리 사진에서 읽었다. 글과 그림은 모두 지어냈고 실제 상호와 사람은 넣지 않는다.
"""
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from street_lib import noise, oval, paint, prop, supersample
from street_foot import sheet
from street_mid import light_box, screw, wood
from street_mouth import cloth, column, flag_pole, folds, weave, word
from street_plants import Plant, glazed, shrub
from street_signs import panel, rounded, wear


# ---------------------------------------------------------------- 북쪽: 찻집과 약국

@prop('mouth_tea_flag', '새 차 깃발 「新茶」. 높이 2.20 m, 파란 물통 받침. 천은 +X로 걸린다')
def _(p, far):
    def art(d, k):
        for i in range(120): t = i / 120; d.rectangle([0, 1400 * t * k, 360 * k, 1400 * (t + .02) * k], fill=tuple(int(a + (b - a) * t) for a, b in zip((172, 200, 62), (120, 164, 52))))
        for i in range(5): y = 1010 + i * 78; d.line([(x * k, (y + 26 * math.sin(x / 52 + i)) * k) for x in range(0, 361, 8)], fill='#d5dfa6', width=9 * k)
        word(d, k, '新', 180, 300, 270, '#b7352b', 9); word(d, k, '茶', 180, 610, 270, '#b7352b', 9); word(d, k, '八十八夜', 180, 880, 74, '#f0efda', 3, wide=300)
    p.mat('cloth', '#ffffff', .72, tex=weave(supersample((360, 1400), art, 2), 701, .10, .12), double=True); flag_pole(p, far, 2.20, .42, 2.12, (2.0, 1.72, 1.42, 1.12, .82, .66)); p.mat('pole', '#3b6d9f', .4); p.mat('black', '#2c5f96', .45)
    with p.at(.03, 0, 2.13): cloth(p, 'cloth', .42, 1.55, folds(9, .10, .07), 5 if far else 22, 10 if far else 56)
    p.mat('tank_paint', '#ffffff', .5, tex=paint('#3a78b4', 702, 256, streak=.12, dirt=.40, edge=.08)); p.mat('cap', '#23486e', .6); X, Y = (1, 0, 0), (0, 1, 0); n = 20 if far else 40
    p.loft('tank_paint', [oval((0, 0, z), X, Y, r, r * .78, n, e) for z, r, e in ((0, .195, 5), (.012, .208, 5), (.080, .208, 5), (.104, .190, 5), (.116, .140, 4), (.124, .070, 2.4), (.165, .046, 2), (.180, .040, 2))]); p.lathe('tank_paint', [(.026, .17), (.026, .235), (.015, .237)], n=n // 2, cap0=False, cap1=False)
    with p.at(.140, .070, .108): p.lathe('cap', [(.024, 0), (.024, .014), (.018, .018)], n=n // 2)


@prop('mouth_carton', '파란 띠를 두른 종이 상자. 0.32×0.24 m, 높이 0.22 m')
def _(p, far):
    def art(d, k): d.rectangle([0, 0, 320 * k, 220 * k], fill='#d9dad6'); d.rectangle([0, 96 * k, 320 * k, 220 * k], fill='#2c5598'); word(d, k, '茶器', 160, 48, 62, '#2c5598', 2); word(d, k, '取扱注意', 160, 158, 54, '#d9dad6', 2, wide=270)
    p.mat('art', '#ffffff', .8, tex=wear(supersample((320, 220), art, 2), 711, .10, .30)); p.mat('lid', '#ffffff', .85, tex=paint('#d2d1c8', 712, 128, streak=0, dirt=.35)); p.mat('tape', '#b99a63', .4)
    if far:
        p.box('art', -.16, .16, -.12, .12, 0, .218, fit=('-y', '+y', '+x', '-x'), mats={'+z': 'lid', '-z': 'lid'}); return
    # 물건 무게로 옆이 배부르고 한쪽 귀가 눌린 상자. 윗날개 둘은 테이프 양옆에서 조금 들떴다.
    n = 7
    def skin(o, u, v, out, belly):
        at = lambda a, b: tuple(np.array(o) + np.array(u) * a + np.array(v) * b + np.array(out) * belly * math.sin(math.pi * a) * math.sin(math.pi * b) - np.array(v) * .010 * max(0, a - .8) * 5 * b * (out[1] < 0))
        for i in range(n):
            for k in range(n):
                q = [(i / n, k / n), ((i + 1) / n, k / n), ((i + 1) / n, (k + 1) / n), (i / n, (k + 1) / n)]; p.add('art', [at(*c) for c in q], [0, 1, 2, 0, 2, 3], [(a, 1 - b) for a, b in q])
    H = .214; skin((-.16, -.12, 0), (.32, 0, 0), (0, 0, H), (0, -1, 0), .006); skin((.16, .12, 0), (-.32, 0, 0), (0, 0, H), (0, 1, 0), .004); skin((.16, -.12, 0), (0, .24, 0), (0, 0, H), (1, 0, 0), .005); skin((-.16, .12, 0), (0, -.24, 0), (0, 0, H), (-1, 0, 0), .005)
    for s, lift in ((-1, .007), (1, .003)):
        with p.at(0, s * .12, H, pitch=-s * math.degrees(lift / .12)): p.box('lid', -.160, .160, min(0, -s * .1185), max(0, -s * .1185), -.001, .0025)
    p.box('tape', -.161, .161, -.024, .024, H + .0098, H + .0110)
    for s in (-1, 1): p.box('tape', s * .1625 - .0006, s * .1625 + .0006, -.024, .024, .160, H + .0105)


def noticeboard(seed, blocks, back, ink):
    """작은 벽보 그림. 글줄은 읽히지 않는 띠로 넣는다."""
    rng = np.random.default_rng(seed)
    def go(d, k):
        d.rectangle([0, 0, 300 * k, 420 * k], fill=back)
        for x0, y0, x1, y1, c in blocks: d.rectangle([x0 * k, y0 * k, x1 * k, y1 * k], fill=c)
        for i in range(5): y = 306 + i * 20; d.rectangle([24 * k, y * k, rng.uniform(150, 276) * k, (y + 8) * k], fill=ink)
    return go


@prop('mouth_flyer_case', '약국 옆 게시틀. 폭 0.80 m, 높이 1.62 m. 벽보 여섯 장. 벽면이 y=0, 아래 가운데가 원점')
def _(p, far):
    p.mat('alloy', '#ffffff', .45, .4, tex=paint('#8e9290', 721, 128, streak=.2, dirt=.4)); p.mat('cork', '#ffffff', .95, tex=paint('#7d7a70', 722, 256, streak=.05, dirt=.35, fade=.2)); p.box('cork', -.38, .38, -.016, 0, .02, 1.60, skip=('+y',))
    for a in ((-.40, .40, 0, .030), (-.40, .40, .790, .820), (-.40, .40, 1.590, 1.620), (-.40, -.370, .030, 1.590), (.370, .40, .030, 1.590)): p.rbox('alloy', a[0], a[1], -.034, 0, a[2], a[3], r=.004, seg=1)
    def moon(d, k): noticeboard(1, [], '#24272e', '#8d8b84')(d, k); d.ellipse([84 * k, 90 * k, 216 * k, 222 * k], fill='#d8c48a'); word(d, k, '月見の会', 150, 262, 48, '#dcd7ca', 1)
    def sea(d, k): noticeboard(2, [(0, 0, 300, 130, '#a8c3cd'), (0, 130, 300, 210, '#47718a')], '#dfdccf', '#6f7274')(d, k); d.polygon([(110 * k, 134 * k), (190 * k, 134 * k), (176 * k, 158 * k), (124 * k, 158 * k)], fill='#e6e2d6'); word(d, k, '島めぐり', 150, 256, 54, '#2f5168', 2)
    def cold(d, k): noticeboard(3, [(0, 0, 300, 74, '#c6493c')], '#e4e0d4', '#7a7873')(d, k); word(d, k, 'かぜに注意', 150, 38, 46, '#ece7da', 2, wide=260); d.ellipse([96 * k, 104 * k, 204 * k, 212 * k], fill='#e3bd9f'); d.rounded_rectangle([106 * k, 160 * k, 194 * k, 206 * k], 12 * k, fill='#eef0ec'); word(d, k, '手洗い うがい', 150, 262, 38, '#4a4c4e', 1)
    def tea(d, k): noticeboard(4, [(0, 0, 300, 210, '#6f8f4a')], '#e0dccd', '#77766f')(d, k); d.pieslice([90 * k, 74 * k, 210 * k, 190 * k], 0, 180, fill='#e6e0cf'); word(d, k, '新茶まつり', 150, 256, 48, '#46602c', 2, wide=270)
    def choir(d, k): noticeboard(5, [(0, 0, 300, 230, '#8c4a58')], '#ddd8cc', '#76736f')(d, k); [d.ellipse([(60 + i * 60 - 18) * k, 70 * k, (60 + i * 60 + 18) * k, 106 * k], fill='#e0cdb8') for i in range(4)]; [d.pieslice([(60 + i * 60 - 30) * k, 108 * k, (60 + i * 60 + 30) * k, 230 * k], 180, 360, fill=('#3d4a63', '#d1b562', '#5d7a6a', '#c9c5ba')[i]) for i in range(4)]; word(d, k, '歌声ひろば', 150, 266, 48, '#6a3341', 2, wide=270)
    def sale(d, k): noticeboard(6, [(16, 16, 284, 206, '#d9b23c')], '#e2ded2', '#77766f')(d, k); word(d, k, '春の市', 150, 110, 84, '#9f3427', 4); word(d, k, '本通り一帯', 150, 256, 46, '#3f4144', 1)
    for i, fn in enumerate((sea, cold, tea, choir, moon, sale)):
        w, h = .30, .38 if i > 1 else .42; x = -.185 + .37 * (i % 2); z = (1.35, .99, .56)[i // 2] - (.12 if i > 3 else 0) - (.02 if i % 2 else 0); p.mat(f'n{i}', '#ffffff', .7, tex=wear(supersample((300, 420), fn, 2), 730 + i, .14, .14), double=True)
        with p.at(0, -.016, 0): sheet(p, far, f'n{i}', x, z if i < 4 else .24, w, (.40, .34, .36)[i // 2], 730 + i, .006)


@prop('mouth_cross_sign', '약국의 초록 십자 돌출 간판. 0.76 m 네모, 벽에서 1.10 m. 벽면이 y=0, 십자 가운데 높이가 원점')
def _(p, far):
    p.mat('green', '#ffffff', .35, tex=paint('#2f8f55', 741, 256, streak=.18, dirt=.25, edge=.0, fade=.14)); p.mat('white_side', '#ffffff', .5, tex=paint('#cfd0c8', 742, 256, streak=.35, dirt=.4, edge=.05)); p.mat('iron', '#ffffff', .6, .3, tex=paint('#4c5453', 743, 128, rust=.5, dirt=.3)); y, w = -.72, .085; a, b = .38, .135
    C = [(-b, -a), (b, -a), (b, -b), (a, -b), (a, b), (b, b), (b, a), (-b, a), (-b, b), (-a, b), (-a, -b), (-b, -b)]
    for m, q, e in (('white_side', w, 0), ('green', w + .003, .022)):
        P = [(u - e * np.sign(u), v - e * np.sign(v)) for u, v in C]
        for s in (-1, 1):
            V = [(s * q, y + u, v) for u, v in P]; t = [0, 1, 6, 0, 6, 7, 11, 2, 5, 11, 5, 8, 10, 11, 8, 10, 8, 9, 2, 3, 4, 2, 4, 5]; F = [0, 1, 6, 0, 6, 7, 2, 3, 4, 2, 4, 5, 10, 11, 8, 10, 8, 9]
            p.add(m, V, F if s > 0 else [F[i + j] for i in range(0, len(F), 3) for j in (0, 2, 1)], [(.5 + u / .76, .5 - v / .76) for u, v in P])
    for i in range(12): (u, v), (g, h) = C[i], C[(i + 1) % 12]; p.add('white_side', [(-w, y + u, v), (w, y + u, v), (w, y + g, h), (-w, y + g, h)], [0, 2, 1, 0, 3, 2], [(0, 0), (1, 0), (1, 1), (0, 1)])
    for z in (-.05, .05): p.seg('iron', (0, 0, z), (0, y + a, z), .014, n=6 if far else 12)
    p.rbox('iron', -.07, .07, -.012, 0, -.13, .13, r=.004, seg=1); p.seg('iron', (0, 0, .46), (0, y + .10, .37), .006, n=6)
    if not far:
        for x in (-.05, .05):
            for z in (-.10, .10): screw(p, 'iron', x, -.012, z, .008)


@prop('mouth_tea_board', '벽에서 내민 초록 널간판 「茶」. 벽에서 0.80 m, 높이 1.00 m. 아래가 원점')
def _(p, far):
    def art(d, k): d.rectangle([0, 0, 620 * k, 1000 * k], fill='#2f6a50'); d.rectangle([26 * k, 26 * k, 594 * k, 974 * k], outline='#d9d6bf', width=8 * k); word(d, k, '茶', 310, 430, 470, '#e0dcc6', 10, True); word(d, k, 'みぎわ園', 310, 850, 104, '#e0dcc6', 3, True, wide=500)
    light_box(p, far, .07, .62, 1.00, supersample((620, 1000), art, 1), '#2b5a45', 751, .008)


def meter(p, far, x, z, seed, s=1.):
    """유리창이 달린 회색 전기 계량기 하나."""
    w, h, d = .085 * s, .135 * s, .105 * s; p.rbox('case_paint', x - w, x + w, -d, -.004, z - h, z + h, r=.022 * s, seg=1 if far else 4); p.box('pane', x - w * .62, x + w * .62, -d - .0025, -d, z + h * .02, z + h * .70, fit=('-y',), skip=('+y',))
    if not far:
        p.rbox('case_paint', x - w * .75, x + w * .75, -d - .010, -d + .002, z - h * .78, z - h * .18, r=.006, seg=1); screw(p, 'pipe', x, -d - .010, z - h * .48, .006)
        for s2 in (-1, 1): p.rbox('case_paint', x + s2 * w * .55 - .010, x + s2 * w * .55 + .010, -.05, -.02, z + h - .004, z + h + .014, r=.003, seg=1)


def meter_mats(p, seed):
    def dial(d, k):
        d.rectangle([0, 0, 200 * k, 180 * k], fill='#777d7b'); d.rounded_rectangle([12 * k, 12 * k, 188 * k, 168 * k], 16 * k, fill='#c4c3b6'); d.rectangle([40 * k, 40 * k, 160 * k, 78 * k], fill='#26282a')
        for i in range(5): d.rectangle([(48 + i * 22) * k, 46 * k, (62 + i * 22) * k, 72 * k], fill='#d9d6ca' if i < 4 else '#c0523f')
        d.rectangle([36 * k, 104 * k, 164 * k, 112 * k], fill='#6d7070'); d.rectangle([52 * k, 130 * k, 140 * k, 138 * k], fill='#8b8c86')
    p.mat('case_paint', '#ffffff', .5, tex=paint('#6e7573', seed, 256, streak=.30, rust=.16, dirt=.45, edge=.08)); p.mat('pane', '#ffffff', .12, tex=wear(supersample((200, 180), dial, 2), seed + 1, .10, .30)); p.mat('pipe', '#ffffff', .55, .2, tex=paint('#7d7b72', seed + 2, 128, streak=.3, rust=.25, dirt=.4)); p.mat('cable', '#1c1d1e', .7)


@prop('mouth_meters_three', '세로로 단 전기 계량기 셋과 관. 높이 1.30 m, 폭 0.34 m. 벽면이 y=0, 아래가 원점')
def _(p, far):
    meter_mats(p, 761); n = 6 if far else 12
    for i in range(3): meter(p, far, 0, .22 + i * .40, 762)
    p.seg('pipe', (-.135, -.030, -.70), (-.135, -.030, 1.55), .020, n=n)
    for i in range(3): p.path('cable', [(.02, -.035, .355 + i * .40), (.02, -.035, .40 + i * .40), (.10, -.030, .42 + i * .40), (.115, -.022, 1.50)], .006, n=5 if far else 7, bend=.02)
    if not far:
        for z in (-.45, .02, .62, 1.22): p.rbox('pipe', -.165, -.105, -.054, 0, z - .011, z + .011, r=.003, seg=1)


@prop('mouth_meters_cluster', '골목 벽에 몰린 계량기 여섯 대와 늘어진 전선. 폭 0.90 m, 높이 0.95 m. 벽면이 y=0, 아래 가운데가 원점')
def _(p, far):
    meter_mats(p, 771); n = 5 if far else 8; rng = np.random.default_rng(772); P = ((-.34, .55, 1), (-.13, .58, 1), (.08, .52, 1), (.30, .60, 1), (-.02, .20, .9), (.28, .22, 1.05))
    for i, (x, z, s) in enumerate(P): meter(p, far, x, z, 773 + i, s)
    for i, (x, z, s) in enumerate(P):
        q = rng.uniform(-.03, .03); p.path('cable', [(x + q, -.04, z + .13 * s), (x + q * 2, -.055, z + .21 * s), (x + rng.uniform(-.12, .12), -.07, .86), (.38, -.045, .93 - i * .012)], .0065, n=n, bend=.05)
        if not far: p.path('cable', [(x - .03, -.045, z - .13 * s), (x - .02, -.060, z - .22 * s), (x + rng.uniform(.02, .10), -.05, max(.02, z - .34))], .005, n=n, bend=.04)
    p.seg('pipe', (.42, -.028, -.85), (.42, -.028, 1.30), .021, n=n + 2); p.seg('pipe', (-.45, -.024, -.60), (-.45, -.024, .70), .014, n=n)
    if not far:
        for z in (-.55, .05, .70, 1.10): p.rbox('pipe', .388, .452, -.053, 0, z - .011, z + .011, r=.003, seg=1)


# ---------------------------------------------------------------- 남쪽: 월광 가게

@prop('mouth_moon_poster', '셔터에 건 낭독회 천 벽보. 0.88×1.62 m. 셔터 면이 y=0, 위 가운데가 원점')
def _(p, far):
    W, H = 640, 1180; rng = np.random.default_rng(781); y = np.linspace(0, 1, H)[:, None, None]; a = np.array([196, 188, 214]) * (1 - y) + np.array([220, 211, 220]) * y; a = np.broadcast_to(a, (H, W, 3)).copy(); im = Image.fromarray(a.astype(np.uint8)); d = ImageDraw.Draw(im)
    for i, (x, yy, t) in enumerate(((150, 210, '読む'), (470, 196, '聴く'), (112, 372, '綴る'), (528, 380, '灯す'))): d.rounded_rectangle([x - 104, yy - 56, x + 104, yy + 56], 46, outline='#a878a8', width=5); word(d, 1, t, x, yy, 54, '#8f5f95', 1, True)
    word(d, 1, '春の夜の集い', 320, 78, 60, '#8f7f9c', 1, True); glow = Image.new('L', (W, H), 0); ImageDraw.Draw(glow).ellipse([176, 390, 464, 678], fill=170); im.paste(Image.new('RGB', (W, H), '#f0e2b8'), mask=glow.filter(ImageFilter.GaussianBlur(26))); d = ImageDraw.Draw(im); d.ellipse([200, 414, 440, 654], fill='#e4c67c')
    for _ in range(26): q, r = rng.uniform(0, 6.28), 104 * math.sqrt(rng.random()); u = rng.uniform(5, 20); d.ellipse([320 + r * math.cos(q) - u, 534 + r * math.sin(q) - u * .8, 320 + r * math.cos(q) + u * .8, 534 + r * math.sin(q) + u * .7], fill='#d9b86b')
    d.polygon([(0, 1010), (0, 842), (90, 800), (170, 836), (260, 742), (352, 806), (430, 770), (520, 822), (640, 760), (640, 1010)], fill='#3a3a50')
    for _ in range(34): x, z = rng.uniform(10, 620), rng.uniform(862, 990); d.rectangle([x, z, x + 9, z + 11], fill='#e2c272')
    word(d, 1, '月夜の朗読会', 320, 894, 96, '#efe9f0', 4, wide=560); word(d, 1, '四つの手紙', 320, 984, 58, '#efe9f0', 2); word(d, 1, '波止場二階 午後七時より', 320, 1084, 40, '#5b4a6c', 1, wide=520)
    p.mat('art', '#ffffff', .7, tex=weave(im, 782, .10, .08), double=True); p.mat('rod', '#8f8d88', .4, .3); p.mat('cord', '#d6d2c4', .8)
    nx, nz = (4, 6) if far else (16, 34); r = np.random.default_rng(783).uniform(0, 6.28, 3); bend = lambda u, v: (0, -.016 - .010 * math.sin(6.5 * u + 2 * v + r[0]) * v - .010 * v ** 2 * math.cos(3 * u + r[1]), .004 * math.sin(9 * u + r[2]) * v)
    with p.at(-.43, 0, -.02): cloth(p, 'art', .86, 1.58, bend, nx, nz)
    for z in (-.018, -1.602): p.seg('rod', (-.445, -.018, z), (.445, -.018, z), .009, n=6 if far else 12)
    if not far:
        for x in (-.40, .40): p.seg('cord', (x, -.018, -.010), (x * .9, -.004, .10), .002, n=5)


@prop('mouth_low_bench', '흰 나무로 짠 낮은 긴 의자. 0.92×0.30 m, 높이 0.40 m')
def _(p, far):
    p.mat('timber', '#ffffff', .7, tex=wood('#b7986c', 791, 256, 512, .15, .15)); s = 1 if far else 2
    with p.at(0, 0, 0):
        for i in range(4): y = -.1125 + i * .075; p.rbox('timber', -.46, .46, y - .033, y + .033, .378, .400, r=.004, seg=s)
        for x in (-.39, .39):
            for y in (-.115, .115): p.rbox('timber', x - .022, x + .022, y - .022, y + .022, 0, .378, r=.004, seg=s)
            p.rbox('timber', x - .014, x + .014, -.094, .094, .325, .377, r=.003, seg=1); p.rbox('timber', x - .012, x + .012, -.094, .094, .095, .130, r=.003, seg=1)
        for y in (-.115, .115): p.rbox('timber', -.368, .368, y - .011, y + .011, .328, .377, r=.003, seg=1)
        p.rbox('timber', -.378, .378, -.012, .012, .100, .126, r=.003, seg=1)
        if not far:
            for x in (-.39, .39):
                for i in range(4):
                    with p.at(x, -.1125 + i * .075, .4001): p.lathe('timber', [(.007, 0), (.006, .0008)], n=8, cap0=False)


@prop('mouth_red_chair', '붉게 칠한 등받이 높은 나무 의자. 폭 0.52 m, 높이 1.14 m. 판지에 붙인 안내 종이를 기대 두었다')
def _(p, far):
    p.mat('red_wood', '#ffffff', .55, tex=paint('#9c4335', 801, 256, streak=.18, rust=0, dirt=.28, edge=.30, fade=.14)); p.mat('board', '#ffffff', .9, tex=paint('#a9804f', 802, 128, streak=0, dirt=.2, fade=.12)); s = 1 if far else 2
    def art(d, k): d.rectangle([0, 0, 260 * k, 220 * k], fill='#e1dfd6'); word(d, k, 'ご自由に', 130, 56, 46, '#3d3f42', 1); word(d, k, 'お掛けください', 130, 116, 36, '#3d3f42', 1, wide=226); word(d, k, 'つきあかり', 130, 178, 28, '#8a5a3a')
    p.mat('art', '#ffffff', .7, tex=wear(supersample((260, 220), art, 2), 803, .06, .10)); lean = 7
    for x in (-.235, .235): p.rbox('red_wood', x - .021, x + .021, -.265, -.223, 0, .640, r=.005, seg=s); p.rbox('red_wood', x - .024, x + .024, -.285, .215, .632, .660, r=.007, seg=s); p.rbox('red_wood', x - .013, x + .013, -.225, .195, .370, .425, r=.004, seg=1); p.rbox('red_wood', x - .011, x + .011, -.225, .195, .150, .185, r=.004, seg=1)
    p.rbox('red_wood', -.215, .215, -.256, -.232, .368, .425, r=.004, seg=1)
    for i in range(6): y = -.225 + i * .074; p.rbox('red_wood', -.232, .232, y - .030, y + .030, .425, .445, r=.004, seg=s)
    with p.at(0, .205, 0, pitch=0):
        for x in (-.235, .235): p.bar('red_wood', (x, .060, 0), (x, 0, .44), .042, .036); p.bar('red_wood', (x, 0, .43), (x, .095, 1.14), .042, .036)
        for z, h in ((1.085, .070), (.945, .050), (.815, .050), (.685, .050), (.555, .050)): y = .095 * (z - .43) / .71; p.rbox('red_wood', -.215, .215, y - .011, y + .011, z - h / 2, z + h / 2, r=.004, seg=s)
    with p.at(0, .165, .447, pitch=-lean): p.box('board', -.175, .175, -.004, .004, 0, .52); p.box('art', -.125, .125, -.0062, -.0042, .255, .465, fit=('-y',), skip=('+y',))


def rhapis(q, base, h, canes, seed, spread):
    """관음죽. 가는 줄기 끝마다 손가락처럼 갈라진 잎이 돌려난다."""
    rng = np.random.default_rng(seed)
    for c in range(canes):
        a = c * 2.4 + rng.uniform(-.3, .3); H = h * rng.uniform(.55, 1.); foot = np.array((math.cos(a) * .045, math.sin(a) * .045, base - .01)); top = np.array((math.cos(a) * spread * .42, math.sin(a) * spread * .42, base + H * .80)); mid = (foot + top) / 2 + np.array((0, 0, .02)); q.stem([foot, mid, top], .0085, 2)
        for i in range(7 if q.far else 9):
            t = .30 + .70 * i / 8; b = a + i * 2.39996 + rng.uniform(-.4, .4); at = foot + (top - foot) * t; out = np.array((math.cos(b), math.sin(b), .75 - .5 * (1 - t))); L = rng.uniform(.13, .22); hub = at + out / np.linalg.norm(out) * L; q.stem([at, at * .4 + hub * .6 + (0, 0, .03), hub], .0028, 0)
            side = np.cross(out, (0, 0, 1.)); side /= np.linalg.norm(side); fwd = np.array((math.cos(b), math.sin(b), -.05)); m = 5 if q.far else 8
            for j in range(m): g = math.radians(-105 + 210 * j / (m - 1)); q.leaf(hub, fwd * math.cos(g) + side * math.sin(g), (0, 0, 1), rng.uniform(.17, .24) * (1 - .22 * abs(math.sin(g))), .036 * (1.5 if q.far else 1), rng.uniform(.7, 1.3), .22, int(rng.choice([1, 2, 3, 2, 6])), 1, 'blade', 4)


def white_pot(p, far, x, y, r, h, seed):
    """누렇게 바랜 흰 플라스틱 화분."""
    p.mat(f'pot{seed}', '#ffffff', .55, tex=paint('#c9c5b6', seed, 256, streak=.35, dirt=.55, edge=.05, fade=.08)); n = 18 if far else 36
    with p.at(x, y, 0):
        p.lathe(f'pot{seed}', [(r * 1.18, .002), (r * 1.22, .020), (r * 1.18, .022), (r * .95, .010), (r * .70, .012), (r * .74, .020), (r * .93, h * .82), (r * 1.03, h * .83), (r * 1.05, h * .985), (r * 1.02, h), (r * .94, h * .985), (r * .90, h * .84)], n=n, cap0=False, cap1=False); p.mat('earth', '#ffffff', 1., tex=paint('#43352a', 5, 128, streak=0, dirt=0, fade=.35)); A = np.linspace(0, math.tau, n + 1)
        p.add('earth', [(0, 0, h * .90)] + [(r * .93 * math.cos(t), r * .93 * math.sin(t), h * .88) for t in A], [v for i in range(n) for v in (0, i + 1, i + 2)], [(.5, .5)] + [(.5 + .5 * math.cos(t), .5 + .5 * math.sin(t)) for t in A], smooth=True)
    return h * .88


@prop('mouth_rhapis_pair', '흰 화분 둘에 심은 관음죽. 폭 1.10 m, 높이 1.50 m. 검은 받침 위에 나란히')
def _(p, far):
    p.mat('tray', '#2a2a29', .8); p.rbox('tray', -.40, .40, -.18, .18, 0, .030, r=.010, seg=1 if far else 2)
    with p.at(0, 0, .028): a = white_pot(p, far, -.20, -.02, .115, .235, 811); b = white_pot(p, far, .17, .01, .155, .330, 812)
    q = Plant(p, far, 813)
    with p.at(-.20, -.02, .028): rhapis(q, a, .95, 7, 814, .40)
    with p.at(.17, .01, .028): rhapis(q, b, 1.32, 11, 815, .62)


@prop('mouth_white_pots', '문구점 앞 흰 화분 둘. 하나는 흰 무늬 잎, 하나는 푸른 잎. 폭 1.15 m, 높이 0.80 m')
def _(p, far):
    a = white_pot(p, far, -.35, .02, .155, .270, 821); b = white_pot(p, far, .35, -.02, .150, .260, 822); q = Plant(p, far, 823)
    with p.at(-.35, .02, 0): shrub(q, a, .56, .23, 210, .110, [0, 1, 2, 4], .007)
    with p.at(.35, -.02, 0): shrub(q, b, .50, .22, 170, .095, [6, 3, 6, 6], .007)


@prop('mouth_moon_tags', '격자에 매단 둥근 나무패 다섯과 물에 씻긴 나뭇가지. 폭 1.45 m. 벽면이 y=0, 가운데가 원점')
def _(p, far):
    p.mat('drift', '#ffffff', .85, tex=wood('#8f8676', 831, 128, 256, .2)); p.mat('cord', '#6a5a45', .9); p.mat('edge', '#a98d62', .8); rng = np.random.default_rng(832); n = 18 if far else 40
    for i, ch in enumerate('つきあかり'):
        x = -.54 + i * .27; z = (.055 if i % 2 else -.055) + rng.uniform(-.015, .015); r = .125
        def art(d, k, ch=ch):
            s = 256 * k; d.rectangle([0, 0, s, s], fill='#dcc3a2')
            for j in range(9): u = (14 + j * 13) * k; d.ellipse([s * .46 - u, s * .54 - u, s * .46 + u, s * .54 + u], outline='#cfb592', width=2 * k)
            word(d, k, ch, 128, 128, 170, '#4d3322', 3, True)
        p.mat(f't{i}', '#ffffff', .75, tex=wear(supersample((256, 256), art, 2), 833 + i, .10, .16)); A = np.linspace(0, math.tau, n, endpoint=False)
        with p.at(x, 0, z, roll=float(rng.uniform(-7, 7))): panel(p, far, [(r * math.cos(t), r * math.sin(t)) for t in A], -.034, .018, f't{i}', 'edge')
        p.seg('cord', (x, -.026, z + r - .01), (x, -.012, .21), .0022, n=5); w = rng.uniform(.13, .19); t = rng.uniform(-.05, .05); p.path('drift', [(x - w, -.022, .205 - t), (x, -.030, .222), (x + w * .9, -.020, .205 + t)], .011, n=5 if far else 8, bend=.05)


@prop('mouth_eave_lantern', '차양 밑 쇠 등롱. 높이 0.34 m, 벽에서 0.26 m. 벽면이 y=0, 팔 높이가 원점')
def _(p, far):
    p.mat('iron', '#ffffff', .6, .35, tex=paint('#37332f', 841, 128, rust=.35, dirt=.35)); p.mat('glass', '#7d7462', .25, alpha=.6); n = 6; y = -.17
    p.path('iron', [(0, 0, 0), (0, -.10, .015), (0, y, .012), (0, y, -.03)], .008, n=5 if far else 8, bend=.03); p.rbox('iron', -.030, .030, -.008, 0, -.05, .05, r=.003, seg=1)
    with p.at(0, y, 0): p.lathe('iron', [(.010, -.02), (.022, -.045), (.060, -.075), (.115, -.105), (.118, -.112), (.070, -.112)], n=n, cap1=False); p.lathe('glass', [(.066, -.112), (.052, -.250)], n=n, cap0=False, cap1=False); p.lathe('iron', [(.060, -.250), (.062, -.262), (.030, -.280), (.012, -.300), (.001, -.308)], n=n, cap1=False)
    if not far:
        for i in range(n): a = math.tau * i / n; p.seg('iron', (.067 * math.cos(a), y + .067 * math.sin(a), -.110), (.054 * math.cos(a), y + .054 * math.sin(a), -.252), .0042, n=5)


@prop('mouth_shutter_notes', '셔터에 붙인 말풍선 종이와 작은 전단 둘. 폭 0.42 m, 높이 0.62 m. 셔터 면이 y=0, 가운데가 원점')
def _(p, far):
    def talk(d, k): d.rectangle([0, 0, 380 * k, 240 * k], fill='#e2dfd5'); word(d, k, 'ただいま準備中', 190, 78, 48, '#55504a', 1, wide=330); word(d, k, '春には開きます', 190, 154, 42, '#8a5a3a', 1, wide=330)
    def flyer(d, k): d.rectangle([0, 0, 200 * k, 260 * k], fill='#d8b63f'); d.rectangle([14 * k, 120 * k, 186 * k, 214 * k], fill='#3d6a9a'); d.polygon([(40 * k, 176 * k), (160 * k, 176 * k), (140 * k, 202 * k), (60 * k, 202 * k)], fill='#e6e2d6'); d.polygon([(96 * k, 128 * k), (96 * k, 172 * k), (138 * k, 172 * k)], fill='#e6e2d6'); word(d, k, '港の', 100, 38, 42, '#2f3a4a', 2); word(d, k, '写生会', 100, 86, 46, '#2f3a4a', 2)
    def memo(d, k): d.rectangle([0, 0, 180 * k, 240 * k], fill='#dddbd2'); [d.rectangle([22 * k, (34 + i * 28) * k, (150 - (i * 37) % 60) * k, (42 + i * 28) * k], fill='#7c7d7a') for i in range(7)]
    p.mat('talk', '#ffffff', .75, tex=wear(supersample((380, 240), talk, 2), 851, .10, .12)); p.mat('edge', '#c9c5b8', .8); panel(p, far, rounded([(-.19, .05), (.19, .05), (.19, .30), (-.19, .30)], .07, 3 if far else 8), -.004, .003, 'talk', 'edge')
    for name, fn, size, x, w, h in (('flyer', flyer, (200, 260), -.085, .20, .26), ('memo', memo, (180, 240), .115, .17, .23)): p.mat(name, '#ffffff', .7, tex=wear(supersample(size, fn, 2), 853, .12, .12), double=True); sheet(p, far, name, x, -.13, w, h, 854, .008)


@prop('mouth_alarm_box', '벽에 단 빨간 소화기 상자. 0.24×0.42 m, 깊이 0.14 m. 벽면이 y=0, 가운데가 원점')
def _(p, far):
    def art(d, k): d.rectangle([0, 0, 240 * k, 420 * k], fill='#a62f27'); d.rounded_rectangle([34 * k, 40 * k, 206 * k, 230 * k], 12 * k, fill='#3b2f2d'); d.rounded_rectangle([84 * k, 78 * k, 156 * k, 230 * k], 26 * k, fill='#c23a30'); d.rectangle([104 * k, 56 * k, 136 * k, 84 * k], fill='#1f1f20'); d.line([(48 * k, 216 * k), (150 * k, 52 * k)], fill='#6d625e', width=5 * k); word(d, k, '消火器', 120, 306, 68, '#e8dfd2', 3); d.rectangle([60 * k, 362 * k, 180 * k, 372 * k], fill='#e8dfd2')
    p.mat('art', '#ffffff', .35, tex=wear(supersample((240, 420), art, 2), 861, .12, .22)); p.mat('red_paint', '#ffffff', .4, tex=paint('#9c2f27', 862, 128, streak=.2, dirt=.3)); p.mat('steel', '#8d908e', .4, .5); p.rbox('red_paint', -.12, .12, -.135, 0, -.21, .21, r=.010, seg=1 if far else 3); p.face('art', (-.112, -.1365, -.202), (1, 0, 0), (0, 0, 1), .224, .404, fit=True)
    if not far: p.rbox('steel', .080, .094, -.150, -.135, -.050, .010, r=.003, seg=1)


# ---------------------------------------------------------------- 남쪽: 찻집과 문구점 간판

@prop('mouth_harbor_sign', '찻집 「波止場」의 큰 천 간판. 폭 1.41 m, 높이 3.95 m, 깊이 0.52 m. 전구 줄. 벽면이 y=0, 아래 가운데가 원점')
def _(p, far):
    def art(d, k):
        d.rectangle([0, 0, 540 * k, 1720 * k], fill='#c4c2b7'); word(d, k, '喫茶＆軽食', 250, 800, 112, '#c9702f', 8, wide=430); word(d, k, '波止場', 255, 1040, 190, '#2f8650', 14, wide=450); word(d, k, '二階', 130, 1290, 92, '#ae4070', 6, wide=160); word(d, k, '歌声ひろば', 255, 1410, 100, '#ae4070', 6, wide=430); word(d, k, 'お食事・ご宴会', 260, 1570, 92, '#3b5f9c', 6, wide=450)
        d.line([(60 * k, 1196 * k), (480 * k, 1182 * k)], fill='#2f8650', width=12 * k)
    def low(d, k): d.rectangle([0, 0, 700 * k, 210 * k], fill='#211e1c'); word(d, k, '喫茶', 100, 105, 72, '#c2b48c', 2, True); word(d, k, 'HATOBA', 412, 108, 112, '#c2b48c', 2, True, wide=440)
    p.mat('art', '#ffffff', .7, tex=weave(wear(supersample((540, 1720), art, 1), 871, .16, .34), 872, .08, .16)); p.mat('low', '#ffffff', .5, tex=wear(supersample((700, 210), low, 1), 873, .08, .20)); p.mat('box_paint', '#ffffff', .6, tex=paint('#85867f', 874, 256, streak=.5, rust=.15, dirt=.5)); p.mat('black_paint', '#ffffff', .55, tex=paint('#26221f', 875, 256, streak=.2, dirt=.3)); p.mat('bulb', '#d9bf5a', .25); p.mat('socket', '#2c2f2d', .6); p.mat('vine', '#343a2c', .9)
    p.box('box_paint', -.54, .55, -.48, 0, .50, 3.95, fit=('-y',)); p.box('art', -.50, .51, -.488, -.481, .545, 3.905, fit=('-y',), skip=('+y',)); p.rbox('black_paint', -.56, .85, -.52, 0, 0, .46, r=.010, seg=1); p.face('low', (-.545, -.5215, .02), (1, 0, 0), (0, 0, 1), 1.38, .42, fit=True)
    for x in (-.52, .53): p.rbox('box_paint', x - .022, x + .022, -.50, -.475, .50, 3.95, r=.004, seg=1)
    for z in (.52, 3.93): p.rbox('box_paint', -.54, .55, -.50, -.475, z - .022, z + .022, r=.004, seg=1)
    for i in range(36):
        z = .60 + i * .094; n = 6 if far else 10
        with p.at(.53, -.500, z, pitch=90): p.lathe('socket', [(.012, 0), (.012, .016)], n=n, cap0=False, cap1=False); p.lathe('socket' if i % 5 == 2 else 'bulb', [(.012, .014), (.026, .032), (.024, .050), (.001, .062)], n=n, cap0=False, cap1=False)
    # 간판 앞면을 덮고 내려온 꼬마 전구 줄. 위에서는 모이고 아래로 갈수록 퍼진다
    rng = np.random.default_rng(876)
    count = 7 if far else 20
    for i in range(count):
        t = i / (count - 1); top, foot = .02 + .37 * t, -.42 + .91 * t ** .8
        w = [(top + (foot - top) * (j / 11) ** 1.6 + rng.normal(0, .016), -.503 - rng.uniform(0, .022), 3.94 - j * .312) for j in range(12)]
        p.path('vine', w, rng.uniform(.004, .006), n=4, bend=.05, caps=False, steps=2)
        for k in range(10 if far else 38):
            q = (k + rng.uniform(.2, .8)) / (10 if far else 38) * 11; j = min(10, int(q)); c = np.array(w[j]) * (1 - q + j) + np.array(w[j + 1]) * (q - j)
            g = rng.choice((-1, 1)) * rng.uniform(.5, 1.5); e = c + np.array((math.sin(g), -.25, -math.cos(g))) * rng.uniform(.030, .055); p.seg('vine', tuple(c), tuple(e), .0052, n=3 if far else 4)
    # 간판 밑단에 뭉친 줄
    for i in range(6 if far else 16):
        a = rng.uniform(-.40, .35); w = [(a + rng.normal(0, .05) + j * .07, -.51 - rng.uniform(0, .05), .50 + rng.normal(0, .045)) for j in range(6)]; p.path('vine', w, .0045, n=4, bend=.04, caps=False, steps=2)


@prop('mouth_lamp_stationer', '문구점 세로 등간판 「こまどり文具店」. 벽에서 0.72 m 나오고 높이 2.70 m')
def _(p, far):
    def art(d, k): d.rectangle([0, 0, 420 * k, 1880 * k], fill='#c9c4bb'); column(d, k, 'こまどり文具店', 210, 160, 268, '#2b3f8c', 9, .97)
    light_box(p, far, .20, .60, 2.70, supersample((420, 1880), art, 2), '#bfbcb1', 881, .035)


@prop('mouth_stationer_plate', '박공 차양 밑 「こまどり文具店」 판. 1.36×0.34 m. 뒤가 y=0, 가운데가 원점')
def _(p, far):
    def art(d, k): d.rectangle([0, 0, 1000 * k, 250 * k], fill='#cfc7c0'); d.rectangle([14 * k, 14 * k, 986 * k, 236 * k], outline='#a89c94', width=4 * k); word(d, k, 'こまどり文具店', 500, 126, 136, '#a83a35', 5, wide=880)
    p.mat('art', '#ffffff', .5, tex=wear(supersample((1000, 250), art, 2), 891, .12, .26)); p.mat('rim', '#ffffff', .5, .3, tex=paint('#9a9891', 892, 128, streak=.3, dirt=.4)); p.rbox('rim', -.68, .68, -.050, 0, -.17, .17, r=.008, seg=1 if far else 2); p.face('art', (-.667, -.0512, -.157), (1, 0, 0), (0, 0, 1), 1.334, .314, fit=True)


@prop('mouth_town_banner', '지붕 밑에 건 큰 천 「坂と海のまち」. 2.50×2.44 m, 두 면. 위 가로대 가운데가 원점')
def _(p, far):
    W, H = 1024, 1000; rng = np.random.default_rng(901); im = Image.new('RGB', (W, H), '#d6d4c9'); d = ImageDraw.Draw(im)
    for y in range(0, 560): t = y / 560; d.line([(0, y), (W, y)], fill=tuple(int(a + (b - a) * t) for a, b in zip((128, 164, 186), (206, 212, 206))))
    for q in range(9): x, y = rng.uniform(0, W), rng.uniform(40, 200); [d.ellipse([x + u * 34 - 52, y - 12 + abs(u) * 5, x + u * 34 + 52, y + 14], fill='#d3dadb') for u in (-1.6, -.6, .5, 1.5)]
    d.polygon([(0, 392)] + [(x, 330 + 34 * math.sin(x / 130) + 16 * math.sin(x / 47)) for x in range(0, W + 1, 16)] + [(W, 450), (0, 450)], fill='#7b97a0'); d.rectangle([0, 410, W, 470], fill='#6f98aa')
    for i in range(30): x, y = rng.uniform(0, W), rng.uniform(416, 462); d.line([(x, y), (x + rng.uniform(20, 80), y)], fill='#9dbcc6', width=3)
    d.polygon([(0, 560), (0, 372), (120, 398), (250, 440), (400, 470), (620, 474), (790, 430), (920, 384), (W, 352), (W, 560)], fill='#59714c')
    for i in range(150):
        x = rng.uniform(0, W); g = 472 - 90 * abs(x / W * 2 - 1) ** 1.6; y = rng.uniform(g, 548); w, h = rng.uniform(18, 40), rng.uniform(12, 24); d.rectangle([x, y, x + w, y + h], fill=('#cfc6b3', '#b9ad97', '#d9d3c4', '#a99f8d')[rng.integers(4)]); d.polygon([(x - 4, y), (x + w / 2, y - h * .55), (x + w + 4, y)], fill=('#4d5257', '#6a5048', '#5b6166')[rng.integers(3)])
    for i in range(60): x = rng.uniform(0, W); y = rng.uniform(440, 556); r = rng.uniform(8, 20); d.ellipse([x - r, y - r * .8, x + r, y + r * .7], fill=('#4c6440', '#3f5637', '#6b8156')[rng.integers(3)])
    d.rectangle([402, 0, 622, 560], fill='#d9d7cd'); d.ellipse([432, 70, 592, 230], fill='#b23a2e'); column(d, 1, '春の市', 512, 330, 78, '#3a4a58', 2, 1.02, True); d.rectangle([0, 560, W, H], fill='#d6d4c9'); word(d, 1, '坂と海のまち', 512, 690, 146, '#2f4a66', 5, True, wide=900); word(d, 1, 'しおみ本通り 春の市', 512, 850, 88, '#a3422f', 3, True, wide=860); word(d, 1, '三月二十日より', 512, 944, 44, '#5d6468', 1, True)
    p.mat('art', '#ffffff', .7, tex=weave(im, 902, .08, .08)); p.mat('rod', '#8d9290', .4, .4); nx, nz = (5, 5) if far else (24, 24); r = np.random.default_rng(903).uniform(0, 6.28, 3); f = lambda u, v: .030 * v * math.sin(5 * u + 2.2 * v + r[0]) + .012 * v * math.sin(12 * u + r[1])
    for s in (-1, 1):
        V, UV, F = [], [], []
        for j in range(nz + 1):
            for i in range(nx + 1): u, v = i / nx, j / nz; V.append(((u - .5) * 2.5, f(u, v) + s * .002, -.02 - v * 2.40)); UV.append((u if s < 0 else 1 - u, v))
        for j in range(nz):
            for i in range(nx): a = j * (nx + 1) + i; b = a + nx + 1; q = [a, b, b + 1, a, b + 1, a + 1]; F += q if s < 0 else [q[0], q[2], q[1], q[3], q[5], q[4]]
        p.add('art', V, F, UV, smooth=True)
    for z in (0, -2.43): p.seg('rod', (-1.30, 0, z), (1.30, 0, z), .018, n=6 if far else 12)
    for x in (-1.1, 1.1): p.seg('rod', (x, 0, 0), (x, 0, .55), .005, n=5)
    if not far:
        for i in range(9): x = -1.2 + i * .3; p.ring('rod', (x, 0, -.012), .026, .003, axis='x', n=14, m=5)


# ---------------------------------------------------------------- 바닥

@prop('mouth_rubber_mats', '기둥 옆에 겹쳐 둔 검은 고무 발판 둘. 0.78×0.46 m, 높이 0.09 m')
def _(p, far):
    s = 256; y, x = np.mgrid[0:s, 0:s]; rng = np.random.default_rng(911); a = np.ones((s, s, 3)) * np.array([47, 46, 44.]); hole = ((x % 21 - 10) ** 2 + (y % 21 - 10) ** 2) < 34; a[hole] *= .35; a *= (.85 + .3 * noise(s, s, 40, rng))[..., None]; k = (noise(s, s, 26, rng) > .66)[..., None] * .28; p.mat('mat', '#ffffff', .9, tex=Image.fromarray((a * (1 - k) + np.array([112, 102, 86]) * k).clip(0, 255).astype(np.uint8)), double=True)
    n = 4 if far else 18
    for i, (yaw, w, d, z0, g) in enumerate(((8, .70, .42, .008, .4), (-14, .62, .40, .034, 2.))):
        V, UV, F = [], [], []; h = lambda u, v: z0 + .026 * max(0, math.sin(5.2 * u + g)) * (.4 + .6 * v) + .034 * max(0, u - .72) * 3 * (1 - v) + .010 * math.sin(7 * v + g) ** 2
        for j in range(n + 1):
            for q in range(n + 1): u, v = q / n, j / n; V.append(((u - .5) * w, (v - .5) * d, h(u, v))); UV.append((u, v))
        for j in range(n):
            for q in range(n): a = j * (n + 1) + q; b = a + n + 1; F += [a, a + 1, b + 1, a, b + 1, b]
        with p.at(.04 * (1 - 2 * i), .03 * i, 0, yaw=yaw): p.add('mat', V, F, UV, smooth=True)


@prop('mouth_floor_plate', '길바닥의 검은 무늬 철판. 0.90×0.60 m, 두께 6 mm')
def _(p, far):
    s = 512; y, x = np.mgrid[0:s, 0:s]; rng = np.random.default_rng(921); u, v = (x + y) / 26, (x - y) / 26; bump = (np.abs((u % 2) - 1) < .16) & (np.abs((v % 2) - 1) < .75) & ((np.floor(u / 2) + np.floor(v / 2)) % 2 == 0) | (np.abs((v % 2) - 1) < .16) & (np.abs((u % 2) - 1) < .75) & ((np.floor(u / 2) + np.floor(v / 2)) % 2 == 1)
    a = np.ones((s, s, 3)) * np.array([58, 57, 55.]); a = np.where(bump[..., None], a * 1.45, a); a *= (.80 + .35 * noise(s, s, 80, rng))[..., None]; k = (np.clip(noise(s, s, 60, rng) - .55, 0, 1) * 1.3)[..., None]; a = a * (1 - k) + np.array([98, 78, 60]) * k
    p.mat('plate', '#ffffff', .85, 0, tex=Image.fromarray(a.clip(0, 255).astype(np.uint8))); p.mat('edge', '#3b3a38', .7, .2); p.box('plate', -.45, .45, -.30, .30, 0, .006, fit=('+z',), mats={k: 'edge' for k in ('+x', '-x', '+y', '-y')}, skip=('-z',))
    for a in (-.38, .38): p.box('edge', a - .030, a + .030, -.010, .010, .006, .0072, skip=('-z',))
