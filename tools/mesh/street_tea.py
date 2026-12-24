"""찻집 뒷벽 밑(N230)의 화분과 통, 상점가 셔터 앞(N277)의 낮은 화분: 긴 화분 둘, 작은 떨기, 뚜껑 덮은 쓰레기통 둘, 빨래 바구니, 검은 통, 붉은 잎 화분, 줄기가 긴 나무 화분 넷.

모양과 비례는 N230 거리 사진에서 읽었다. 사진의 나무에는 꽃이 없다.
"""
import math
import numpy as np
from street_lib import paint, prop
from street_plants import Plant, shrub, soil, trough


def plastic(p, far, r, h, tone, seed, lip=.030):
    """테가 넓은 플라스틱 화분. 밑으로 좁아지고 흙은 테보다 조금 낮다."""
    n = 16 if far else 40; p.mat('pot_paint', '#ffffff', .48, tex=paint(tone, seed, 256, streak=.20, dirt=.45, edge=.0, fade=.12))
    p.lathe('pot_paint', [(r * .70, 0), (r * .74, .006), (r * .90, h - lip - .006), (r * .985, h - lip), (r, h - lip + .005), (r, h - .005), (r * .985, h), (r * .92, h), (r * .90, h - .006), (r * .86, h - .07)], n=n, cap1=False)
    soil(p, r * .885, h - .045); return h - .045


def canes(q, base, height, spread, count, seed, tones, size=.062, bare=.40, thick=.006):
    """밑동에서 곧게 오른 줄기 몇 대. bare 아래로는 잎이 거의 없고 위에서 곁가지가 벌어진다. tones 는 (칸, 줄) 목록이다."""
    rng = np.random.default_rng(seed); sides = 5 if q.far else 10
    for i in range(count):
        a = i * 2.39996 + rng.uniform(-.3, .3); out = np.array((math.cos(a), math.sin(a), 0)); h = height * (1. if i == 0 else rng.uniform(.66, .95)); foot = out * .035 + (0, 0, base - .02)
        line = [foot, out * .05 + (0, 0, base + h * .34), out * (.05 + spread * .22) + (0, 0, base + h * .70), out * (.05 + spread * rng.uniform(.25, .50)) + (0, 0, base + h)]; q.stem(line, thick, 1)
        for j in range(sides):
            t = bare + (1 - bare) * (j + .6) / sides; k = np.interp(t, [0, .34, .70, 1], [0, 1, 2, 3]); m = min(int(k), 2); root = np.asarray(line[m]) * (1 - k + m) + np.asarray(line[m + 1]) * (k - m)
            b = a + j * 2.39996; d = np.array((math.cos(b), math.sin(b), rng.uniform(.35, .85))); d /= np.linalg.norm(d); L = spread * rng.uniform(.45, .85) * (1.2 - .55 * t); q.stem([root, root + d * L * .55 + (0, 0, .015), root + d * L], thick * .38, 1); num = 4 if q.far else 9
            for e in range(num):
                u = .25 + .75 * e / (num - 1); c = root + d * L * u; side = np.cross(d, (0, 0, 1.)) * (1 if e % 2 else -1); col, row = tones[int(rng.integers(len(tones)))]
                w = side * .85 + d * (.5 if e < num - 1 else 2.) + (0, 0, rng.uniform(-.35, .25)); s = size * rng.uniform(.75, 1.25) * (1.4 if q.far else 1); q.leaf(c, w, (0, 0, 1), s, s * .44, .65, .28, col, row, 'broad', 2 if q.far else 4)


def twigs(q, base, height, spread, count, seed):
    """잎이 진 가지. 두 번 갈라진다."""
    rng = np.random.default_rng(seed)
    for i in range(count):
        a = i * 2.39996; out = np.array((math.cos(a), math.sin(a) * .5, 0)); top = out * spread * rng.uniform(.5, 1.) + (0, 0, base + height * rng.uniform(.65, 1.)); foot = np.array((out[0] * .03, out[1] * .03, base - .02)); mid = foot * .5 + top * .5 + (0, 0, height * .10); q.stem([foot, mid, top], .0045, 1)
        for j in range(3 if q.far else 7):
            t = rng.uniform(.35, .95); root = mid * (1 - t) + top * t; b = rng.uniform(0, 6.28); d = np.array((math.cos(b), math.sin(b) * .6, rng.uniform(.6, 1.4))); q.stem([root, root + d * rng.uniform(.06, .13)], .0020, 1)


def old_trough(p, far, seed): return trough(p, far, .56, .24, .19, '#a5a294', seed, .92, False)


@prop('tea_trough_green', '잿빛 긴 화분의 어린 나무. 폭 0.60 m, 높이 0.72 m')
def _(p, far): p.far = far; top = old_trough(p, far, 1901); canes(Plant(p, far, 1902), top, .55, .26, 2, 1903, [(1, 0), (2, 0), (3, 0), (3, 0)], .070, .50, .007)


@prop('tea_trough_bare', '잿빛 긴 화분의 잎 진 가지. 폭 0.60 m, 높이 0.85 m')
def _(p, far):
    p.far = far; top = old_trough(p, far, 1911); q = Plant(p, far, 1912); twigs(q, top, .68, .24, 7, 1913); rng = np.random.default_rng(1914)
    for i in range(10): q.leaf((rng.uniform(-.22, .22), rng.uniform(-.08, .08), top + .004), (rng.normal(), rng.normal(), .15), (0, 0, 1), .045, .020, .5, .2, 7, 0, 'broad', 2)     # 흙 위에 떨어진 마른 잎


@prop('tea_yellow_shrub', '검푸른 작은 화분의 누렇게 물든 떨기. 폭 0.50 m, 높이 0.98 m')
def _(p, far): p.far = far; top = plastic(p, far, .125, .27, '#1c2a2c', 1921); canes(Plant(p, far, 1922), top, .70, .30, 4, 1923, [(5, 0), (7, 0), (5, 0), (3, 2), (7, 0)], .058, .30)


@prop('tea_blue_pot', '파란 플라스틱 화분에 남은 마른 줄기 하나. 지름 0.36 m, 높이 1.30 m')
def _(p, far):
    p.far = far; top = plastic(p, far, .18, .34, '#1d3474', 1931, .036); q = Plant(p, far, 1932); q.stem([(.05, .04, top - .02), (.06, .06, top + .45), (.03, .10, top + .99)], .009, 1)
    for z, b in ((.62, .6), (.80, 2.9), (.90, 1.5)): q.stem([(.05, .075, top + z), (.05 + .08 * math.cos(b), .075 + .04 * math.sin(b), top + z + .07)], .003, 1)


@prop('tea_bins', '뚜껑을 덮은 잿빛 쓰레기통 둘. 폭 0.78 m, 높이 0.62 m')
def _(p, far):
    p.far = far; n = 18 if far else 44; p.mat('lid', '#ffffff', .55, tex=paint('#a3a9a6', 1941, 256, streak=.10, dirt=.35, edge=0, fade=.10)); p.mat('grip', '#7b817d', .55)
    for i, (x, tone) in enumerate(((-.19, '#8d938a'), (.19, '#7d877a'))):
        with p.at(x, .01 * i, 0, yaw=17 * i):
            m = p.mat('bin%d' % i, '#ffffff', .58, tex=paint(tone, 1942 + i, 256, streak=.32, dirt=.65, edge=0, fade=.12)); p.lathe(m, [(.135, 0), (.142, .008), (.172, .50), (.180, .505), (.180, .535), (.172, .54)], n=n, cap1=False)
            if not far:
                for z in (.14, .40): p.lathe(m, [(.150 + .036 * z / .5 - .004, z - .008), (.150 + .036 * z / .5 + .001, z), (.150 + .036 * z / .5 - .004, z + .008)], n=n, cap0=False, cap1=False)
            p.lathe('lid', [(.176, .520), (.194, .522), (.196, .548), (.188, .562), (.150, .570), (.144, .584), (.060, .594), (.001, .596)], n=n, cap0=False)
            p.path('grip', [(-.055, 0, .590), (-.050, 0, .618), (.050, 0, .618), (.055, 0, .590)], .008, n=5 if far else 9, bend=.02)
            for s in (-1, 1): p.path('grip', [(s * .172, -.05, .47), (s * .205, -.045, .455), (s * .205, .045, .455), (s * .172, .05, .47)], .008, n=5 if far else 8, bend=.03)


@prop('tea_basket', '흰 그물 빨래 바구니와 안에 담긴 파란 천. 폭 0.34 m, 높이 0.46 m')
def _(p, far):
    p.far = far; n = 14 if far else 30; rows = 5 if far else 9; p.mat('white', '#ffffff', .5, tex=paint('#c9cbcf', 1951, 128, streak=.1, dirt=.4, edge=0)); p.mat('cloth', '#ffffff', .95, tex=paint('#5a6fa6', 1952, 256, streak=.30, dirt=0, edge=0, fade=.35), double=True)
    R = lambda z: .118 + .040 * z / .42
    p.lathe('white', [(.001, .004), (.116, 0), (.120, .012), (.120, .035)], n=n, cap0=False, cap1=False); p.lathe('white', [(R(.40), .395), (R(.42) + .012, .398), (R(.42) + .013, .425), (R(.42), .430), (R(.42) - .006, .425), (R(.40) - .004, .395)], n=n, cap0=False, cap1=False)
    for i in range(rows): z = .07 + .325 * i / (rows - 1); p.ring('white', (0, 0, z), R(z), .0065, 'z', n, 4 if far else 6)
    for i in range(n):
        a = 2 * math.pi * i / n; c, s = math.cos(a), math.sin(a); p.bar('white', (R(.02) * c, R(.02) * s, .02), (R(.41) * c, R(.41) * s, .41), .011, .005)
    rng = np.random.default_rng(1953); m = 24; prof = [(R(.05) - .010, .03), (R(.30) - .012, .30), (R(.36) - .016, .37), (.085, .42), (.030, .45)]      # 안에 구겨 넣은 천
    p.loft('cloth', [np.array([((r + (.012 * math.sin(5 * a + k) if k > 1 else 0)) * math.cos(a), (r + (.012 * math.cos(4 * a + 2 * k) if k > 1 else 0)) * math.sin(a), z + (.022 * math.sin(3 * a + k * 1.7) if k > 1 else 0)) for a in np.linspace(0, 2 * math.pi, m, endpoint=False)]) for k, (r, z) in enumerate(prof)])


@prop('tea_tubs', '뒤집어 쌓은 검은 통 둘과 앞의 흰 작은 상자. 폭 0.42 m, 높이 0.86 m')
def _(p, far):
    p.far = far; n = 16 if far else 36; s = 1 if far else 3; p.mat('dark', '#ffffff', .5, tex=paint('#2b3234', 1961, 256, streak=.30, dirt=.50, edge=0)); p.mat('black', '#ffffff', .5, tex=paint('#1d2022', 1962, 256, streak=.25, dirt=.30, edge=0)); p.mat('white', '#ffffff', .55, tex=paint('#bdbbb0', 1963, 256, streak=.20, dirt=.60))
    p.lathe('dark', [(.150, 0), (.156, .010), (.156, .045), (.146, .052), (.128, .44), (.134, .446), (.134, .475), (.126, .482), (.001, .482)], n=n, cap0=False)
    with p.at(.012, .005, .482): p.lathe('black', [(.075, 0), (.080, .006), (.100, .30), (.110, .304), (.110, .335), (.102, .340), (.096, .335), (.076, .04), (.001, .035)], n=n, cap0=False)
    with p.at(-.03, -.27, 0, yaw=9):
        p.rbox('white', -.16, .16, -.09, .09, 0, .016, r=.005, seg=1)
        for z in (.035, .075, .115): [p.rbox('white', -.16, .16, y - .005, y + .005, z, z + .024, r=.003, seg=1) for y in (-.085, .085)]; [p.rbox('white', x - .005, x + .005, -.09, .09, z, z + .024, r=.003, seg=1) for x in (-.155, .155)]
        for x in (-.155, .155): [p.rbox('white', x - .008, x + .008, y - .008, y + .008, 0, .145, r=.003, seg=1) for y in (-.082, .082)]
        with p.at(-.06, 0, .016): p.lathe('white', [(.050, 0), (.056, .006), (.066, .12), (.070, .124), (.070, .134), (.062, .134), (.052, .02), (.001, .016)], n=n, cap0=False)
        with p.at(.08, .01, .016): p.lathe('dark', [(.040, 0), (.052, .09), (.056, .092), (.056, .100), (.048, .100), (.038, .015), (.001, .012)], n=n, cap0=False)


@prop('tea_red_leaf', '검은 화분에 넘치는 자줏빛 잎과 앞의 흰 병 둘. 폭 0.55 m, 높이 0.62 m')
def _(p, far):
    p.far = far; top = plastic(p, far, .165, .25, '#1b1e20', 1971); q = Plant(p, far, 1972); rng = np.random.default_rng(1973)
    for d in q.dirs(34 if far else 88, -.10, 1.):
        r = rng.uniform(.55, 1.); at = np.array((0, 0, top + .13)) + d * (.22 * r, .20 * r, .20 * r)
        if rng.random() < .35: q.stem([(d[0] * .03, d[1] * .03, top - .01), at * .55 + np.array((0, 0, top + .08)) * .45, at], .003, 7)
        for e in range(2 if far else 3):
            col, row = ((7, 3), (7, 3), (2, 3), (0, 2), (4, 0))[int(rng.choice(5, p=(.45, .20, .15, .08, .12)))]
            q.leaf(at, d + rng.normal(0, .5, 3) + (0, 0, .15), (0, 0, 1), rng.uniform(.065, .10), rng.uniform(.038, .055), .8, .25, col, row, 'broad', 2 if far else 4)
    p.mat('white', '#ffffff', .45, tex=paint('#c3c2ba', 1975, 128, streak=.15, dirt=.5, edge=0))
    for x, y, h in ((.17, -.21, .16), (.27, -.17, .14)):
        with p.at(x, y, 0): p.lathe('white', [(.042, 0), (.047, .006), (.047, h - .045), (.040, h - .025), (.022, h - .015), (.022, h), (.001, h + .002)], n=10 if far else 22, cap0=False)


@prop('tea_nandina', '남색 플라스틱 화분의 키 큰 붉은 남천. 폭 0.65 m, 높이 1.70 m')
def _(p, far): p.far = far; top = plastic(p, far, .195, .42, '#171d33', 1981, .04); canes(Plant(p, far, 1982), top, 1.26, .32, 6, 1983, [(7, 3), (7, 3), (7, 3), (0, 2), (7, 0), (0, 0)], .066, .30, .007)


@prop('tea_tall_canes', '검은 넓은 화분에서 길게 오른 푸른 나무. 폭 0.75 m, 높이 1.68 m')
def _(p, far): p.far = far; top = plastic(p, far, .22, .32, '#1f2626', 1991, .036); canes(Plant(p, far, 1992), top, 1.36, .40, 5, 1993, [(0, 0), (4, 0), (1, 0), (0, 0), (6, 0)], .070, .34, .008)


@prop('tea_thin_canes', '검푸른 좁은 화분의 여린 줄기 셋. 폭 0.45 m, 높이 1.35 m')
def _(p, far): p.far = far; top = plastic(p, far, .145, .34, '#1b2530', 2001); canes(Plant(p, far, 2002), top, 1.04, .27, 3, 2003, [(5, 0), (6, 0), (7, 0), (1, 0), (3, 0)], .060, .32, .005)


@prop('tea_navy_shrub', '남색 플라스틱 화분의 연둣빛 떨기나무. 폭 0.60 m, 높이 1.18 m')
def _(p, far): p.far = far; top = plastic(p, far, .19, .42, '#1a2450', 2011, .04); canes(Plant(p, far, 2012), top, .80, .38, 5, 2013, [(3, 0), (5, 0), (2, 0), (5, 0), (7, 0), (1, 0)], .072, .28, .007)


@prop('mouth_low_bush', '검은 화분 둘에 심은 낮고 넓은 푸른 떨기. 폭 1.05 m, 높이 0.62 m')
def _(p, far):
    p.far = far
    for x, y, r, h, seed, tall, wide in ((-.20, .02, .17, .24, 2021, .36, .30), (.24, -.05, .13, .19, 2026, .27, .24)):
        with p.at(x, y, 0): top = plastic(p, far, r, h, '#1d2122', seed); shrub(Plant(p, far, seed + 1), top - .05, tall, wide, 230 if x < 0 else 150, .075, [0, 1, 4, 2, 6], .008, -.55)
