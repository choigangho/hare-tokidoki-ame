"""찻집 뒷벽 밑(N230)의 화분과 통, 상점가 셔터 앞(N277)의 낮은 화분: 긴 화분 둘, 작은 떨기, 뚜껑 덮은 쓰레기통 둘, 빨래 바구니, 검은 통, 붉은 잎 화분, 줄기가 긴 나무 화분 넷.

모양과 비례는 N230 거리 사진에서 읽었다. 사진의 나무에는 꽃이 없다.
"""
import math
import numpy as np
from street_lib import oval, paint, prop
from street_plants import Plant, shrub, soil, trough
from street_rear_shop import wire_basket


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


@prop('mouth_scooter_basket', '짐받이에 검은 철망 바구니를 얹은 스쿠터. 길이 1.75 m, 높이 1.05 m(거울 제외). 특정 차종이 아니다. 앞바퀴가 +x, 색을 주면 차체에 곱한다')
def _(p, far):
    X, Y, Z = np.eye(3); n = 12 if far else 30; R = .215; f, b = .600, -.600
    p.mat('body_paint', '#ffffff', .30, tex=paint('#e4e4e2', 2101, 256, streak=.05, rust=0, dirt=.10, edge=0)); p.mat('plastic', '#2a2b2d', .62); p.mat('panel', '#7a7772', .5, .1); p.mat('seat', '#ffffff', .5, tex=paint('#2b2827', 2102, 128, streak=.1, dirt=.2))
    p.mat('alloy', '#565655', .5, .3); p.mat('steel', '#4c4e50', .5, .4); p.mat('tire', '#1d1e1e', .93); p.mat('mesh', '#2c2b2a', .7); p.mat('amber', '#c06a1c', .18); p.mat('red', '#8e1a14', .18); p.mat('lens', '#c9cfcf', .08); p.mat('mirror', '#7d8a90', .06, .45); p.mat('glass', '#24292c', .10)
    for cx, w in ((f, .053), (b, .058)):
        p.ring('tire', (cx, 0, R), R - w, w, n=18 if far else 52, m=6 if far else 12)
        with p.at(cx, 0, R, pitch=90): p.lathe('alloy', [(.022, -.052), (.060, -.050), (.066, -.030), (.120, -.026), (.130, -.044), (.142, -.044), (.142, .044), (.130, .044), (.120, .026), (.066, .030), (.060, .050), (.022, .052)], n=n)
        if not far:
            for i in range(44):
                a = 2 * math.pi * i / 44
                for s in (-1, 1): p.bar('plastic', (cx + (R + .0008) * math.cos(a), s * .004, R + (R + .0008) * math.sin(a)), (cx + (R - .010) * math.cos(a + .07), s * w * .78, R + (R - .010) * math.sin(a + .07)), .005, .004)
            for i in range(5):
                a = 2 * math.pi * i / 5
                for s in (-1, 1): p.bar('alloy', (cx + .055 * math.cos(a), s * .034, R + .055 * math.sin(a)), (cx + .132 * math.cos(a), s * .030, R + .132 * math.sin(a)), .030, .014)
        p.seg('steel', (cx, -.085, R), (cx, .085, R), .008, n=6)
    # 앞 갈래, 흙받이
    for s in (-1, 1): p.seg('steel', (f, s * .072, R), (.505, s * .072, .50), .019, n=n // 2)
    p.fender('body_paint', (f, 0, R), .268, .100, 14, 172, n=10 if far else 34, drop=.060)
    # 앞가리개: 아래가 넓고 위로 좁아지는 둥근 방패. 앞은 배가 나오고 무릎 쪽은 납작하다.
    shield = [(.330, .190, .15, .050), (.370, .23, .215, .085), (.415, .34, .245, .108), (.440, .47, .258, .122), (.428, .58, .254, .126), (.398, .69, .228, .122), (.355, .79, .180, .104), (.325, .87, .125, .078), (.315, .905, .070, .045)]
    p.loft('body_paint', [oval((x, 0, z), Y, (.94, 0, .34), w, d, n, 2.5) for x, z, w, d in shield])
    p.loft('plastic', [oval((x - .060, 0, z), Y, (.94, 0, .34), w * .90, d * .72, n, 2.6) for x, z, w, d in shield[1:-1]])
    # 앞 흙받이 위의 틈과 깜빡이
    for s in (-1, 1): p.loft('amber', [oval((.455 + dx, s * .135, .615 + dz), Y, (0, 0, 1), a, h, n // 2, 2.2) for dx, dz, a, h in ((-.03, 0, .050, .028), (.030, .004, .046, .025), (.046, .005, .026, .013))])
    # 손잡이 덮개와 전조등, 계기
    p.loft('body_paint', [oval((x, 0, z), Y, (.35, 0, .94), w, h, n, 2.5) for x, z, w, h in ((.170, .945, .070, .028), (.200, .955, .140, .060), (.255, .958, .182, .084), (.320, .950, .176, .086), (.372, .936, .138, .066), (.392, .930, .092, .040))])
    p.loft('lens', [oval((x, 0, .938), Y, (.25, 0, .97), w, h, n, 2.5) for x, w, h in ((.362, .122, .056), (.392, .102, .048), (.408, .066, .028))])
    p.loft('glass', [oval((.232, 0, z), Y, X, w, d, n, 2.6) for z, w, d in ((.990, .085, .040), (1.018, .080, .036), (1.024, .066, .026))]); p.loft('plastic', [oval((x, 0, z), Y, X, w, d, n, 2.4) for x, z, w, d in ((.300, .84, .060, .055), (.275, .93, .060, .060))])
    for s in (-1, 1):
        p.path('steel', [(.235, s * .10, .962), (.215, s * .22, .970), (.165, s * .345, .955)], .011, n=n // 2); p.path('plastic', [(.200, s * .245, .967), (.165, s * .355, .955)], .0175, n=n // 2)
        p.path('alloy', [(.235, s * .215, .955), (.265, s * .25, .950), (.235, s * .36, .935)], .0055, n=6)
        p.path('steel', [(.225, s * .205, .975), (.235, s * .235, 1.06), (.225, s * .275, 1.13)], .0055, n=6); m = [oval((.222 + d, s * .300, 1.155), Y, Z, w, h, n, 2.2) for d, w, h in ((.026, .030, .020), (.018, .060, .040), (-.004, .068, .046), (-.010, .064, .042))]; p.loft('plastic', m); p.loft('mirror', [oval((.2115 - d, s * .300, 1.155), Y, Z, .060, .038, n, 2.2) for d in (0, .0008)])
    # 발판과 옆 은빛 판
    p.loft('body_paint', [oval((x, 0, z), Y, Z, w, h, n, 3.4) for x, z, w, h in ((.385, .235, .150, .050), (.34, .215, .185, .072), (.10, .205, .190, .078), (-.10, .215, .188, .090), (-.20, .24, .170, .100))]); p.rbox('plastic', -.06, .375, -.172, .172, .262, .290, r=.012, seg=1 if far else 3)
    if not far:
        for i in range(9): p.rbox('plastic', .02 + i * .034, .036 + i * .034, -.145, .145, .287, .294, r=.003, seg=1)
    for s in (-1, 1):
        p.loft('panel', [oval((x, s * .168, z), Y, Z, w, h, n, 2.8) for x, z, w, h in ((.355, .275, .012, .030), (.24, .245, .026, .036), (.02, .245, .030, .040), (-.14, .290, .030, .070), (-.25, .33, .020, .060))])
    # 자리 밑 몸통: 무릎 쪽이 곧게 서고 뒤로 갈수록 들려 뾰족하다
    p.loft('body_paint', [oval((x, 0, z), Y, Z, w, h, n, 2.7) for x, z, w, h in ((-.030, .440, .100, .190), (-.050, .440, .160, .235), (-.115, .445, .195, .250), (-.24, .460, .215, .240), (-.40, .495, .222, .212), (-.56, .545, .214, .172), (-.70, .590, .190, .135), (-.80, .622, .150, .100), (-.850, .638, .092, .058))])
    for s in (-1, 1):
        p.loft('plastic', [oval((x, s * .196, z), Y, Z, w, h, n, 2.4) for x, z, w, h in ((-.18, .40, .014, .020), (-.26, .415, .024, .034), (-.46, .455, .026, .036), (-.66, .505, .022, .028), (-.76, .53, .012, .014))])
        p.loft('amber', [oval((x, s * .158, .632), Y, Z, w, h, n // 2, 2.2) for x, w, h in ((-.755, .034, .026), (-.800, .030, .024), (-.822, .016, .012))])
    p.loft('red', [oval((x, 0, z), Y, Z, w, h, n, 2.4) for x, z, w, h in ((-.80, .648, .088, .040), (-.855, .655, .076, .032), (-.872, .657, .045, .018))])
    # 자리: 가운데가 꺼지고 뒤가 오른다
    p.loft('seat', [oval((x, 0, z), Y, Z, w, h, n, 2.5) for x, z, w, h in ((-.020, .690, .070, .026), (-.045, .698, .130, .058), (-.12, .706, .172, .078), (-.26, .714, .198, .084), (-.38, .734, .205, .088), (-.50, .757, .196, .086), (-.61, .772, .168, .070), (-.68, .776, .115, .044), (-.70, .778, .060, .020))])
    # 짐받이와 바구니
    for s in (-1, 1): p.path('steel', [(-.60, s * .10, .705), (-.70, s * .115, .775), (-.95, s * .115, .785)], .0095, n=8)
    for x in (-.72, -.82, -.93): p.seg('steel', (x, -.115, .784), (x, .115, .784), .007, n=6)
    wire_basket(p, far, 'mesh', -1.00, -.66, .795, 1.035, .170, .205, 6 if far else 10, 20 if far else 42, .0034, 2110)
    # 기관, 배기관, 받침대, 번호판
    p.loft('alloy', [oval((x, .085, z), Y, Z, .045, h, n, 2.8) for x, z, h in ((-.20, .245, .050), (-.24, .245, .075), (-.42, .240, .075), (-.58, .225, .070), (-.68, .220, .040))]); p.rbox('plastic', -.40, -.10, -.09, .06, .20, .36, r=.03, seg=1 if far else 3)
    p.loft('steel', [oval((x, -.130, z), Y, Z, r, r * 1.15, n, 2.3) for x, z, r in ((-.28, .235, .020), (-.33, .240, .046), (-.40, .245, .052), (-.68, .275, .052), (-.74, .282, .042), (-.752, .283, .018))]); p.path('steel', [(-.16, -.05, .24), (-.22, -.11, .22), (-.30, -.13, .235)], .014, n=8)
    for s in (-1, 1): p.path('steel', [(-.30, s * .085, .20), (-.365, s * .125, .045), (-.40, s * .150, .010)], .011, n=6)
    p.fender('plastic', (b, 0, R), .255, .080, 60, 190, n=10 if far else 30, drop=.045); p.rbox('panel', -.892, -.884, -.095, .095, .455, .555, r=.004, seg=1); p.path('plastic', [(-.80, 0, .60), (-.880, 0, .53)], .022, n=8)
