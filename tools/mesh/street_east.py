"""본통 동쪽 절반(N252·N234·N242·N233)의 소품. 배달 오토바이와 짐 상자, 라멘집 앞 물건, 술 가게 자판기, 등롱 가게 깃발, 울타리 앞 화분 줄.
상호와 글, 그림은 모두 지어냈다. 길이 방향이 x 인 탈것은 +x 가 앞이다."""
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from props_lib import font
from street_lib import noise, oval, paint, prop, supersample
from street_garden import blur
from street_mouth import bowl, cloth, column, flag_pole, folds, pour_base, weave, word
from street_plants import Plant, flower, shrub, terra, trough
from street_signs import vending, wear

X, Y, Z = np.eye(3)


def sheet(p, mat, V, u=1., v=1.):
    """격자 점 V[i][j] 를 잇는 얇은 판. 재질이 양면이면 뒤도 보인다."""
    V = np.asarray(V, float); a, b = V.shape[:2]; F = []
    for i in range(a - 1):
        for j in range(b - 1): k = [i * b + j, i * b + j + 1, (i + 1) * b + j + 1, (i + 1) * b + j]; F += [k[0], k[1], k[2], k[0], k[2], k[3]]
    p.add(mat, V.reshape(-1, 3), F, [(j / (b - 1) * u, i / (a - 1) * v) for i in range(a) for j in range(b)], smooth=True)


def spring(p, mat, a, b, R, r, turns, n):
    a, b = np.asarray(a, float), np.asarray(b, float); t = (b - a) / np.linalg.norm(b - a); u = np.cross(t, Y); u /= np.linalg.norm(u); w = np.cross(t, u); m = turns * n
    p.path(mat, [a + (b - a) * i / m + R * (math.cos(i / n * 6.2832) * u + math.sin(i / n * 6.2832) * w) for i in range(m + 1)], r, n=5, bend=.0001, steps=2)


@prop('mouth_delivery_bike', '발판 앞에 흰 다리막이를 단 배달 오토바이. 길이 1.84 m, 높이 1.08 m(거울 제외). 특정 차종이 아니다. 앞바퀴가 +x, 색을 주면 차체에 곱한다')
def _(p, far):
    p.mat('body_paint', '#ffffff', .30, tex=paint('#c4c4be', 1301, 256, streak=.05, rust=.0, dirt=.14, edge=0)); p.mat('shield', '#ffffff', .42, tex=paint('#b9b6a9', 1302, 512, streak=.10, dirt=.24, edge=0), double=True)
    p.mat('chrome', '#a5a8a8', .28, .45); p.mat('alloy', '#ffffff', .5, .35, tex=paint('#85878a', 1303, 256, streak=.15, dirt=.40, rust=.015)); p.mat('steel', '#4b4e4f', .5, .4); p.mat('tire', '#1d1e1e', .93); p.mat('rubber', '#1c1c1c', .85)
    p.mat('seat', '#ffffff', .55, tex=paint('#211f1f', 1304, 128, streak=.1, dirt=.15)); p.mat('red', '#8e1a14', .2); p.mat('amber', '#b8601a', .22); p.mat('lens', '#d3d7d4', .10); p.mat('mirror', '#7d8a90', .06, .45); n = 12 if far else 28; R = .285; f, b = .615, -.585
    # 바퀴: 굵은 타이어와 홈, 살, 북 모양 제동통
    for cx, w in ((f, .030), (b, .034)):
        p.ring('tire', (cx, 0, R), R - w, w, n=18 if far else 56, m=6 if far else 12); p.ring('chrome', (cx, 0, R), R - 2 * w - .004, .013, n=16 if far else 48, m=4 if far else 8)
        with p.at(cx, 0, R, pitch=90): p.lathe('alloy', [(.020, -.075), (.055, -.070), (.076, -.052), (.080, -.030), (.080, .030), (.076, .048), (.052, .060), (.020, .066)], n=n)
        k = 10 if far else 36
        for i in range(k):
            a = 2 * math.pi * i / k; c = a + (.42 if i % 4 < 2 else -.42); s = 1 if i % 2 else -1; p.seg('chrome', (cx + .076 * math.cos(c), s * .032, R + .076 * math.sin(c)), (cx + (R - 2 * w - .010) * math.cos(a), 0, R + (R - 2 * w - .010) * math.sin(a)), .0016, n=3, caps=False)
        p.seg('steel', (cx, -.115, R), (cx, .115, R), .008, n=6)
        if not far:
            for i in range(72):
                a = 2 * math.pi * i / 72
                for s in (-1, 1): p.bar('tire', (cx + (R + .0005) * math.cos(a), s * .003, R + (R + .0005) * math.sin(a)), (cx + (R - .006) * math.cos(a + .05), s * w * .72, R + (R - .006) * math.sin(a + .05)), .004, .005)
    # 앞 갈래와 흙받이
    p.fender('body_paint', (f, 0, R), .315, .060, 18, 172, n=10 if far else 34, drop=.040)
    for s in (-1, 1):
        p.loft('body_paint', [oval(c, X, Y, a, w, n // 2, 2.6) for c, a, w in (((.392, s * .012, .845), .020, .012), ((.412, s * .030, .80), .030, .022), ((.452, s * .060, .70), .030, .024), ((.505, s * .078, .52), .030, .024), ((.560, s * .086, .33), .027, .021), ((.566, s * .086, .27), .018, .015))])
        p.path('steel', [(.560, s * .098, .285), (.60, s * .104, .262), (f + .02, s * .100, R)], .011, n=n // 3)
    # 목 관, 앞에서 뒤로 내려가는 몸통, 뒤 흙받이까지 한 몸
    p.loft('body_paint', [oval((x, 0, z), Y, (.45, 0, .89), w, h, n, 2.3) for x, z, w, h in ((.42, .80, .040, .060), (.37, .73, .048, .062), (.25, .57, .050, .062), (.12, .475, .055, .062), (.00, .47, .070, .070), (-.10, .52, .090, .090), (-.25, .565, .098, .095), (-.42, .59, .090, .080), (-.55, .60, .075, .050))])
    p.fender('body_paint', (b, 0, R), .325, .072, 38, 184, n=12 if far else 34, drop=.055)
    for s in (-1, 1):
        # 옆 뚜껑
        p.loft('shield', [oval((x, s * .098, z), Y, Z, .022 * min(1, h / .05), h, n, 2.4) for x, z, h in ((-.312, .516, .008), (-.309, .516, .030), (-.298, .515, .052), (-.275, .513, .068), (-.24, .510, .077), (-.195, .505, .080), (-.15, .500, .077), (-.115, .494, .066), (-.094, .488, .050), (-.084, .486, .030), (-.081, .485, .008))])
        if not far:
            with p.at(-.195, s * .121, .505, pitch=90): p.lathe('chrome', [(.013, -.002), (.013, .002)], n=16)
        # 뒤 받침대: 아래 용수철, 위 통
        lo, hi = np.array((-.565, s * .118, .315)), np.array((-.455, s * .108, .615)); d = hi - lo
        p.seg('steel', lo, hi, .009, n=8); p.seg('chrome', lo + d * .62, hi, .026, n=n); p.seg('steel', lo, lo + d * .10, .024, n=n // 2)
        if not far: spring(p, 'steel', lo + d * .08, lo + d * .66, .024, .0048, 9, 12)
    # 다리막이. 가운데는 바퀴에 비켜 들어가고 양옆은 뒤로 감아 돈다.
    rows = [(.905, .060, .425, .030), (.86, .105, .430, .085), (.78, .155, .425, .150), (.68, .200, .405, .205), (.57, .232, .372, .235), (.46, .245, .338, .235), (.37, .240, .312, .215), (.30, .215, .295, .170), (.255, .165, .285, .10)]
    q = np.linspace(-1, 1, 9 if far else 33); G = [[(xf - back * abs(t) ** 2.1 + .012 * math.cos(3 * t) * (z > .6), w * t * (1 + .04 * (1 - t * t)), z - .05 * abs(t) ** 3 * (z < .4)) for t in q] for z, w, xf, back in rows]
    if not far:
        zs = [r[0] for r in rows][::-1]; fine = np.linspace(.255, .905, 27)[::-1]; g = np.array(G); G = [[[np.interp(z, zs, g[::-1, j, c]) for c in range(3)] for j in range(len(q))] for z in fine]
    sheet(p, 'shield', G); g = np.array(G)
    for e in (0, -1): p.path('shield', list(g[:, e]), .0065, n=6, bend=.001, steps=2)
    p.path('shield', list(g[-1]), .0065, n=6, bend=.001, steps=2)
    for s in (-1, 1):
        with p.at(.300, s * .176, .60, pitch=90, yaw=90 - s * 38): p.lathe('rubber', [(.026, -.006), (.030, .002), (.024, .007), (.001, .004)], n=n // 2)
    # 기관: 앞으로 누운 통과 날개, 둥근 옆 뚜껑
    p.seg('alloy', (.02, 0, .345), (.265, 0, .365), .045, n=n)
    for i in range(4 if far else 9): p.rbox('alloy', .090 + i * .019 * (2 if far else 1), .096 + i * .019 * (2 if far else 1), -.068, .068, .29, .42, r=.012, seg=1)
    p.rbox('alloy', -.205, .055, -.080, .080, .235, .415, r=.045, seg=2 if far else 4)
    for s, r in ((-1, .078), (1, .070)):
        with p.at(-.015, s * .080, .325, pitch=90 * -s): p.lathe('alloy', [(r, -.01), (r, .018), (r * .9, .032), (r * .55, .036), (r * .5, .030), (.001, .030)], n=n)
        with p.at(-.145, s * .080, .315, pitch=90 * -s): p.lathe('alloy', [(.062, -.01), (.062, .014), (.052, .026), (.001, .028)], n=n)
    p.rbox('alloy', .02, .10, -.035, .035, .415, .475, r=.012, seg=1); p.path('rubber', [(.02, 0, .455), (-.05, 0, .47), (-.10, 0, .52)], .017, n=8)
    # 쇠사슬 덮개
    p.loft('alloy', [oval((x, .098, z), Y, Z, .017, h, n, 2.6) for x, z, h in ((-.10, .312, .03), (-.12, .312, .052), (-.22, .305, .050), (-.46, .290, .052), (-.56, .285, .068), (-.63, .285, .058), (-.655, .285, .025))])
    p.path('steel', [(-.16, -.085, .30), (-.36, -.095, .29), (b, -.098, R)], .015, n=8)
    # 배기관과 소음기
    p.path('chrome', [(.255, -.035, .32), (.265, -.075, .255), (.17, -.115, .185), (-.10, -.130, .175), (-.30, -.140, .205)], .0135, n=n // 2, bend=.06)
    p.loft('chrome', [oval((x, -.142, z), Y, Z, r, r, n, 2) for x, z, r in ((-.28, .202, .015), (-.33, .210, .036), (-.37, .215, .041), (-.78, .268, .041), (-.82, .274, .034), (-.835, .276, .018))]); p.seg('rubber', (-.82, -.142, .274), (-.86, -.142, .279), .011, n=8)
    if not far: p.loft('chrome', [oval((x, -.176, z), Y, Z, .010, .030, 14, 3) for x, z in ((-.42, .222), (-.43, .223), (-.70, .258), (-.71, .259))])
    # 안장
    p.loft('seat', [oval((x, 0, z), Y, Z, w, h, n, 2.7) for x, z, w, h in ((-.445, .715, .055, .012), (-.435, .722, .100, .034), (-.36, .728, .132, .046), (-.24, .722, .134, .046), (-.12, .708, .108, .042), (-.03, .690, .074, .036), (.010, .676, .044, .020), (.016, .672, .020, .010))])
    p.path('chrome', [(-.10, -.098, .688), (-.24, -.136, .698), (-.38, -.130, .700)], .0045, n=6); p.path('chrome', [(-.10, .098, .688), (-.24, .136, .698), (-.38, .130, .700)], .0045, n=6)
    # 휘어 오른 짐받이
    for y in (-.150, -.052, .052, .150): p.path('chrome', [(-.40, y * .8, .690), (-.47, y, .728), (-.60, y, .722), (-.76, y, .730), (-.885, y * .9, .765)], .0065, n=7, bend=.05)
    for x, z in ((-.47, .728), (-.60, .722), (-.74, .729), (-.885, .765)): p.seg('chrome', (x, -.150, z), (x, .150, z), .0065, n=7)
    for s in (-1, 1): p.path('chrome', [(-.70, s * .135, .725), (-.62, s * .115, .62)], .007, n=6)
    # 뒷등, 깜빡이, 번호판, 흙막이
    p.rbox('body_paint', -.900, -.845, -.045, .045, .520, .640, r=.015, seg=1); p.rbox('red', -.955, -.892, -.046, .046, .560, .640, r=.018, seg=1 if far else 3); p.rbox('lens', -.935, -.905, -.030, .030, .553, .562, r=.003, seg=1)
    for s in (-1, 1):
        p.seg('chrome', (-.865, s * .03, .565), (-.865, s * .110, .565), .007, n=6)
        with p.at(-.865, s * .130, .565, pitch=90, yaw=-90): p.lathe('chrome', [(.010, -.028), (.026, -.018), (.031, .002)], n=n // 2); p.lathe('amber', [(.030, .002), (.026, .014), (.012, .021), (.001, .022)], n=n // 2, cap0=False)
        p.seg('chrome', (.445, s * .06, .735), (.450, s * .135, .735), .008, n=6)
        with p.at(.452, s * .152, .735, pitch=90, yaw=90): p.lathe('chrome', [(.010, -.028), (.026, -.018), (.031, .002)], n=n // 2); p.lathe('amber', [(.030, .002), (.026, .014), (.012, .021), (.001, .022)], n=n // 2, cap0=False)
    def number(d, k):
        d.rounded_rectangle([0, 0, 200 * k, 100 * k], 8 * k, fill='#d8d8cf'); d.text((62 * k, 8 * k), '汐見', font=font(24 * k), fill='#2c4666'); d.text((14 * k, 50 * k), 'さ', font=font(26 * k), fill='#2c4666'); d.text((50 * k, 38 * k), '27-41', font=font(48 * k), fill='#2c4666')
    p.mat('plate', '#ffffff', .4, tex=supersample((200, 100), number, 2)); V = [(-.985, .100, .430), (-.985, -.100, .430), (-.955, -.100, .530), (-.955, .100, .530)]
    p.add('plate', V, [0, 1, 2, 0, 2, 3], [(0, 1), (1, 1), (1, 0), (0, 0)]); p.add('steel', [(x + .003, y, z) for x, y, z in V], [0, 2, 1, 0, 3, 2], [(0, 0)] * 4); p.bar('rubber', (-.895, 0, .50), (-.925, 0, .33), .120, .005)
    # 손잡이 덮개, 전조등, 계기, 거울
    p.loft('body_paint', [oval((x, 0, z), Y, (.30, 0, .95), w, h, n, 2.4) for x, z, w, h in ((.300, .945, .055, .025), (.325, .950, .100, .048), (.385, .955, .118, .070), (.445, .950, .095, .078), (.470, .946, .080, .074))])
    with p.at(.468, 0, .946, pitch=90, yaw=90): p.lathe('chrome', [(.080, -.016), (.085, .004), (.077, .013), (.074, .008)], n=n, cap0=False); p.lathe('lens', [(.074, .008), (.058, .022), (.030, .030), (.001, .032)], n=n, cap0=False)
    with p.at(.372, 0, 1.012, pitch=-14): p.lathe('rubber', [(.052, -.012), (.052, .012), (.046, .016), (.044, .012), (.001, .012)], n=n); p.lathe('lens', [(.044, .0125), (.0441, .013)], n=n, cap0=False) if far else None
    for s in (-1, 1):
        p.path('chrome', [(.390, s * .08, .955), (.365, s * .20, .985), (.270, s * .325, .985)], .011, n=n // 3, bend=.06); p.path('rubber', [(.318, s * .262, .985), (.250, s * .352, .985)], .0172, n=n // 2); p.rbox('rubber', .315, .350, s * .230 - .020, s * .230 + .020, .965, 1.008, r=.010, seg=1)
        p.path('chrome', [(.352, s * .225, .985), (.390, s * .255, .975), (.325, s * .350, .962)], .0058, n=6, bend=.03)
        p.path('chrome', [(.340, s * .215, 1.000), (.345, s * .225, 1.08), (.300, s * .300, 1.19)], .0050, n=6, bend=.05)
        with p.at(.296, s * .325, 1.225, pitch=90, yaw=90): p.lathe('steel', [(.020, .026), (.045, .015), (.056, -.002), (.053, -.007)], n=n, cap0=True); p.lathe('mirror', [(.052, -.0075), (.0001, -.0070)], n=n)
        if not far: p.path('rubber', [(.350, s * .205, .975), (.43, s * .11, .90), (.44, s * .045, .78), (.42, s * .05, .66)], .0035, n=5, bend=.08)
        # 발걸이와 받침대
        p.seg('steel', (-.02, 0, .215), (-.02, s * .205, .215), .009, n=6); p.seg('rubber', (-.02, s * .125, .217), (-.02, s * .225, .217), .019, n=n // 2)
        p.path('steel', [(-.225, s * .055, .235), (-.27, s * .100, .10), (-.262, s * .150, .008), (-.315, s * .165, .008)], .0105, n=6, bend=.03)
    p.seg('steel', (-.27, -.10, .10), (-.27, .10, .10), .009, n=6)
    if not far: p.path('steel', [(-.15, -.105, .315), (-.17, -.150, .33), (-.27, -.155, .40), (-.285, -.215, .405)], .0085, n=6, bend=.02); p.path('steel', [(.06, .115, .215), (-.12, .125, .23)], .007, n=6)


@prop('mouth_load_crate', '오토바이 짐받이에 고무줄로 묶는 그물 살 상자. 0.50×0.36 m, 높이 0.31 m. 긴 쪽이 x, 바닥이 z=0. 색을 주면 상자에 곱한다')
def _(p, far):
    p.mat('crate_paint', '#ffffff', .55, tex=paint('#d8d6d0', 1311, 256, streak=.12, dirt=.32, fade=.10, edge=0)); p.mat('band', '#191919', .8); p.mat('tag', '#c9cf3a', .6); w, d, h = .25, .18, .31
    p.rbox('crate_paint', -w + .012, w - .012, -d + .012, d - .012, 0, .012, r=.003, seg=1)
    f = lambda z: 1 - .055 * (1 - z / h)
    for z0, z1, t in ((h - .030, h, .012), (0, .022, .004), (.105, .116, .003), (.205, .216, .003)):
        for s in (-1, 1): k = f(z1); p.rbox('crate_paint', -w * k - t, w * k + t, s * d * k - .005 - t * .5, s * d * k + .005 + t * .5, z0, z1, r=.003, seg=1); p.rbox('crate_paint', s * w * k - .005 - t * .5, s * w * k + .005 + t * .5, -d * k - t, d * k + t, z0, z1, r=.003, seg=1)
    def rib(a, b, r): p.seg('crate_paint', a, b, r, n=4, caps=False)
    for s in (-1, 1):
        for t in (-1, 1): p.path('crate_paint', [(s * w * f(0), t * d * f(0), .005), (s * w, t * d, h - .01)], .013, n=6)
        # 손잡이 구멍 자리는 살을 비운다.
        for i in range(1, 7 if far else 17):
            u = -1 + 2 * i / (7 if far else 17); x = u * w; top = .245 if abs(x) < .055 else h - .02; rib((x * f(0), s * d * f(0), .01), (x * f(top), s * d * f(top), top), .0055)
        for i in range(1, 5 if far else 12):
            u = -1 + 2 * i / (5 if far else 12); y = u * d; top = .245 if abs(y) < .055 else h - .02; rib((s * w * f(0), y * f(0), .01), (s * w * f(top), y * f(top), top), .0055)
        p.rbox('crate_paint', -.062, .062, s * d * f(.25) - .006, s * d * f(.25) + .006, .240, .250, r=.003, seg=1); p.rbox('crate_paint', s * w * f(.25) - .006, s * w * f(.25) + .006, -.062, .062, .240, .250, r=.003, seg=1)
        if not far:
            for k in range(9):
                z = .034 + .020 * k + (.008 if k > 3 else 0)
                if z < .235: rib((-w * f(z), s * d * f(z), z), (w * f(z), s * d * f(z), z), .0036); rib((s * w * f(z), -d * f(z), z), (s * w * f(z), d * f(z), z), .0036)
    g = [(-w - .013, -d - .013), (w + .013, -d - .013), (w + .013, d + .013), (-w - .013, d + .013), (-w - .013, -d - .013)]
    for z, sag in ((.165, .012), (.185, -.010)):
        pts = []
        for i, (a, c) in enumerate(zip(g, g[1:])):
            for t in np.linspace(0, 1, 6)[:-1]: pts.append((a[0] + (c[0] - a[0]) * t, a[1] + (c[1] - a[1]) * t, z + sag * math.sin(6.28 * (i + t) / 4)))
        p.path('band', pts + [pts[0]], .0065, n=6, bend=.004, steps=3)
    for s in (-1, 1): p.path('band', [(-w - .012, s * .10, .17), (-w - .008, s * .09, .05), (-w + .05, s * .07, -.03)], .0055, n=5)
    p.rbox('tag', -w - .017, -w - .012, -.032, .032, .188, .222, r=.002, seg=1)


# ---------------------------------------------------------------- 라멘집

def tank_base(p, far, seed, tone='#c3c1b7'):
    """물을 채우는 흰 깃발 받침. 네모난 통에 손잡이 홈과 마개가 있다."""
    p.mat('tank_paint', '#ffffff', .55, tex=paint(tone, seed, 256, streak=.14, dirt=.55, edge=.05)); p.mat('cap', '#8e938f', .6); n = 20 if far else 44
    p.loft('tank_paint', [oval((0, 0, z), X, Y, r, r * .80, n, e) for z, r, e in ((0, .200, 6), (.010, .216, 6), (.070, .216, 6), (.084, .206, 6), (.092, .196, 6), (.100, .186, 5), (.112, .120, 4), (.128, .064, 2.6), (.190, .042, 2), (.194, .036, 2))])
    if not far:
        for i in range(-3, 4): p.rbox('tank_paint', i * .052 - .009, i * .052 + .009, -.178, -.170, .016, .066, r=.004, seg=1); p.rbox('tank_paint', i * .052 - .009, i * .052 + .009, .170, .178, .016, .066, r=.004, seg=1)
        with p.at(.150, .105, .096): p.lathe('cap', [(.022, -.004), (.022, .014), (.017, .018)], n=20)
        with p.at(0, 0, .120): p.lathe('cap', [(.044, .062), (.046, .066), (.046, .080), (.020, .084)], n=20, cap0=False)


def outlined(d, k, text, x, y, px, ink='#17130f', rim='#e6dfd0', fat=.075, step=1.0):
    """흰 테를 두른 굵은 붓글씨. 세로로 쓴다."""
    column(d, k, text, x, y, px, rim, px * fat, step, True); column(d, k, text, x, y, px, ink, px * .030, step, True)


@prop('mouth_noodle_flag', '라멘집 큰 깃발 「汐見ラーメン」. 천 0.70×2.05 m, 장대 높이 2.95 m, 흰 물통 받침. 천은 +x 로 걸린다')
def _(p, far):
    W, H = 460, 1348; rng = np.random.default_rng(1321)
    def art(d, k):
        d.rectangle([0, 0, W * k, H * k], fill='#b8281f')
        for i in range(210):                                                     # 비스듬히 튄 붓자국. 위와 아래 왼쪽이 주황, 노랑으로 밝다.
            t = rng.random(); low = i % 3 == 0; x = rng.uniform(-60, W * (.42 if low else 1.05)); y = rng.uniform(H * .74, H * 1.02) if low else rng.uniform(-40, H * .16) + x * -.10
            L = rng.uniform(60, 230); w = rng.uniform(3, 20); c = ['#c8531c', '#d0751d', '#d99a2c', '#c23d1e'][rng.integers(4)]; d.line([(x * k, y * k), ((x + L) * k, (y - L * .42) * k)], fill=c, width=int(w * k))
        d.rounded_rectangle([60 * k, 95 * k, 148 * k, 265 * k], 8 * k, fill='#d3a52e'); column(d, k, '朝炊', 104, 142, 74, '#17130f', 3)
        outlined(d, k, '汐見', 326, 300, 236, step=1.06); outlined(d, k, 'ラーメン', 136, 480, 236, step=.98)
        d.rounded_rectangle([282 * k, 800 * k, 372 * k, 890 * k], 30 * k, outline='#e6dfd0', width=6 * k); word(d, k, '湯', 327, 844, 58, '#e6dfd0', 2)
    p.mat('cloth', '#ffffff', .72, tex=weave(supersample((W, H), art, 2), 1322, .05, .12), double=True); flag_pole(p, far, 2.95, .70, 2.80, (2.66, 2.34, 2.02, 1.70, 1.38, 1.06, .82), arm=.05); p.mat('black', '#cfcdc5', .4)
    with p.at(.03, 0, 2.81): cloth(p, 'cloth', .70, 2.05, folds(31, .11, .06), 6 if far else 34, 14 if far else 80)
    tank_base(p, far, 1323)


@prop('mouth_curry_flag', '골목 쪽 주황 깃발 「冷やしつけめん」. 천 0.45×1.75 m, 장대 높이 2.40 m, 흰 물통 받침')
def _(p, far):
    def art(d, k):
        for i in range(150): t = i / 150; d.rectangle([0, 1400 * t * k, 360 * k, 1400 * (t + .01) * k], fill=tuple(int(a + (b - a) * t ** 1.4) for a, b in zip((190, 74, 28), (202, 122, 44))))
        d.ellipse([-120 * k, 1130 * k, 480 * k, 1560 * k], fill='#3d5a32'); d.ellipse([-60 * k, 1190 * k, 420 * k, 1560 * k], fill='#c7b98c')
        for i in range(26): d.arc([(20 + i * 5) * k, (1210 + i * 7) * k, (330 - i * 3) * k, (1420 + i * 5) * k], 190, 350, fill='#a8935c', width=4 * k)
        outlined(d, k, '冷やしつけめん', 180, 108, 158, step=.98)
    p.mat('cloth', '#ffffff', .72, tex=weave(supersample((360, 1400), art, 2), 1325, .08, .14), double=True); flag_pole(p, far, 2.40, .45, 2.28, (2.14, 1.86, 1.58, 1.30, 1.02, .70)); p.mat('black', '#cfcdc5', .4)
    with p.at(.03, 0, 2.29): cloth(p, 'cloth', .45, 1.75, folds(37, .13, .08), 5 if far else 24, 12 if far else 64)
    tank_base(p, far, 1326)


def menu_board(p, far, seed, head, lines, price, dishes):
    """음식 사진을 오려 붙인 접이식 칠판. 앞판이 -y 쪽으로 기댄다."""
    W, H = .50, 1.02; rng = np.random.default_rng(seed); p.mat('wood', '#ffffff', .6, tex=paint('#4a2418', seed, 256, streak=.4, dirt=.25, edge=.1)); p.mat('steel', '#7e8180', .45, .45)
    def art(d, k):
        d.rectangle([0, 0, 420 * k, 860 * k], fill='#1d211f')
        for _ in range(60): x, y = rng.uniform(0, 420), rng.uniform(0, 860); a = rng.uniform(30, 150); d.ellipse([(x - a) * k, (y - a * .3) * k, (x + a) * k, (y + a * .3) * k], fill=['#1f2422', '#1c201e', '#222725'][rng.integers(3)])
        word(d, k, head, 210, 150, 46, '#dedbd0', 1.2, wide=370); d.line([(40 * k, 186 * k), (380 * k, 190 * k)], fill='#b9b6aa', width=2 * k)
        y = 224
        for i, t in enumerate(lines): word(d, k, t, 34 + rng.uniform(-4, 6), y, 31, '#d8d5ca' if i % 4 != 2 else '#d9b85e', .5, anchor='lm', wide=350); y += 45
        for t in price: word(d, k, t, 210, y + 12, 38, '#e0c15e' if t is price[0] else '#d68a86', 1, wide=360); y += 54
    im = np.asarray(supersample((420, 860), art, 2), float); h, w = im.shape[:2]; dust = noise(w, h, 90, rng) * .10 + noise(w, h, 9, rng) * .05; im = im * (1 - dust[..., None]) + 150 * dust[..., None]
    p.mat('slate', '#ffffff', .85, tex=Image.fromarray(im.clip(0, 255).astype(np.uint8)))
    def leaf(front):
        for s in (-1, 1): p.rbox('wood', s * (W / 2 - .018) - .018, s * (W / 2 - .018) + .018, -.012, .012, 0, H, r=.004, seg=1 if far else 2)
        for a, b in ((.118, .152), (H - .040, H)): p.rbox('wood', -W / 2 + .034, W / 2 - .034, -.011, .011, a, b, r=.004, seg=1 if far else 2)
        p.box('wood', -W / 2 + .03, W / 2 - .03, -.002, .006, .148, H - .036)
        if front: p.face('slate', (-W / 2 + .034, -.0035, .150), (1, 0, 0), (0, 0, 1), W - .068, H - .188, fit=True)
    with p.at(0, -.215, 0, pitch=-12): leaf(True)
    with p.at(0, .215, 0, pitch=12): leaf(False)
    for s in (-1, 1): p.path('steel', [(s * (W / 2 - .03), -.155, .30), (s * (W / 2 - .03), 0, .265), (s * (W / 2 - .03), .155, .30)], .0025, n=5, bend=.01)
    if not far:
        for s in (-1, 1): p.seg('steel', (s * .14 - .03, 0, H * .982), (s * .14 + .03, 0, H * .982), .006, n=8)
    with p.at(0, -.215, 0, pitch=-12):
        for i, (x, z, w, h, tilt, kind) in enumerate(dishes):                    # 두꺼운 종이에 뽑은 음식 사진. 틀 밖으로 조금 나온다.
            S = 256; im = Image.new('RGB', (S, int(S * h / w)), ['#8c2a1e', '#b88a4a', '#33291f'][kind % 3]); b = bowl(300, seed + 31 * i, kind); im.paste(b.crop((14, 48, 286, 48 + int(272 * h / w)) if h < w else (62, 18, 238, 18 + int(176 * h / w))).resize((S - 12, int((S - 12) * h / w)), Image.LANCZOS), (6, 6))
            p.mat('dish%d' % i, '#ffffff', .35, tex=wear(im, seed + i, .06, .06)); p.mat('card', '#d9d6cb', .7)
            with p.at(x, -.020 - .003 * i, z): p.box('card', -w / 2, w / 2, 0, .004, -h / 2, h / 2); p.face('dish%d' % i, (-w / 2, -.0008, -h / 2), (1, 0, 0), (0, 0, 1), w, h, fit=True)


@prop('mouth_menu_chalk_a', '음식 사진 셋을 붙인 접이식 칠판. 폭 0.50 m, 높이 1.00 m. 짙은 갈색 틀')
def _(p, far): menu_board(p, far, 1331, '本日のおすすめ', ['しょうゆ 魚だし', '背脂 少なめできます', 'めん かため ふつう', '味玉 焼豚 めんま', '手づくり餃子 五こ', 'ごはん 小 無料', '海苔 三枚'], ['らーめんセット 九百円', 'お子さまも どうぞ'], [(-.02, .985, .17, .13, 0, 0), (.215, .74, .16, .125, 0, 1), (.215, .30, .17, .13, 0, 2), (-.255, .60, .13, .17, 0, 0)])


@prop('mouth_menu_chalk_b', '윗머리에 음식 사진 둘을 붙인 접이식 칠판. 폭 0.50 m, 높이 1.00 m')
def _(p, far): menu_board(p, far, 1341, '汐見らーめん', ['いりこ と 鶏がら', '平打ち 細めん', 'こくのある 正油味', 'ねぎ たっぷり', 'あっさり 塩味も', 'めん 大盛り 百円', '持ち帰り できます'], ['昼 十一時〜三時', '夜 五時半〜九時'], [(-.10, .975, .16, .12, 0, 1), (.09, .985, .17, .135, 0, 0), (.225, .36, .15, .115, 0, 2)])


@prop('mouth_ride_board', '자전거 보관소의 접이식 칠판. 폭 0.50 m, 높이 1.00 m')
def _(p, far): menu_board(p, far, 1346, '自転車あずかります', ['一日 二百円', '半日 百円', '空気入れ 無料', '鍵は 二つ かけて', 'かさは こちらへ', '貸し自転車 あります'], ['朝 六時半〜夜 九時'], [])


@prop('mouth_cloth_machine', '노란 천을 덮어 둔 식권 기계. 0.56×0.46 m, 높이 1.26 m. 검은 바퀴 받침과 늘어진 전선. 앞이 -y')
def _(p, far):
    p.mat('dark', '#1b1c1d', .7); p.mat('steel', '#707473', .45, .4); p.mat('cord', '#161616', .7); rng = np.random.default_rng(1351)
    p.rbox('dark', -.275, .275, -.215, .215, .055, .16, r=.012, seg=1 if far else 3); p.rbox('steel', -.24, .24, -.18, .18, .16, 1.16, r=.02, seg=1)
    for x in (-.21, .21):
        for y in (-.16, .16):
            with p.at(x, y, .028, pitch=90): p.lathe('dark', [(.012, -.014), (.028, -.014), (.028, .014), (.012, .014)], n=8 if far else 20)
            p.seg('steel', (x, y, .03), (x, y, .07), .010, n=6)
    # 천: 윗면은 살짝 꺼지고 모서리에서 아래로 접힌 골이 퍼진다. 앞자락이 뒤보다 길다.
    n, m = (48, 14) if far else (260, 90); a, b, top = .272, .212, 1.215; G = np.zeros((m + 1, n + 1, 3)); D = np.zeros((m + 1, n + 1)); ph = rng.uniform(0, 6.28, 6)
    for j in range(n + 1):
        t = 2 * math.pi * j / n; c, s = math.cos(t), math.sin(t); e = 7.; q = (abs(c) ** e + abs(s) ** e) ** (-1 / e); ux, uy = c * q, s * q; corner = min(1, max(0, (math.hypot(ux, uy) - 1.05) / .33)); near = math.exp(-(1 - corner) ** 2 * 9)
        hem = .215 + .035 * math.sin(2 * t + .7) + .05 * near - .035 * (s < 0) * abs(s) + .008 * math.sin(9 * t + ph[0])
        for i in range(m + 1):
            v = i / m
            if v < .22:
                k = v / .22; x, y = ux * a * k, uy * b * k; z = top - .010 * (1 - k * k) * (1 + .5 * math.sin(5 * x / a + ph[1])) - .012 * k ** 8; fold = .0025 * math.sin(16 * x + 9 * y + ph[2]) * k
                G[i, j] = (x, y, z + fold); D[i, j] = fold; continue
            k = (v - .22) / .78; z = top - .012 - (top - .012 - hem) * k
            wave = math.sin(7 * t + ph[3] + 1.1 * k) * .5 + math.sin(13 * t + ph[4] - 1.6 * k) * .32 + math.sin(23 * t + ph[5]) * .14
            pull = near * (math.sin((t * 34) + 3 * k) * .006 * math.exp(-3 * k) - .010 * k + .030 * k ** 1.5)
            fold = .016 * wave * k ** .8 + pull + .0035 * math.sin(26 * k + 5 * t) * math.exp(-3 * k); out = .006 + .014 * k + fold
            G[i, j] = (ux * a + c * out, uy * b + s * out, z); D[i, j] = fold
    grow = lambda q: np.asarray(Image.fromarray(q.astype(np.float32)).resize((1024, 512), Image.BICUBIC)); soft = blur(D, 9) if not far else D * 0
    tone = 1 + np.clip(grow(D - soft) * 40, -.30, .20); z = grow(G[..., 2]); yy, xx = np.mgrid[0:512, 0:1024]; tone *= 1 + (rng.random((512, 1024)) - .5) * .05
    for u in (.12, .37, .62, .87): tone *= 1 - .09 * np.exp(-((xx / 1024 - u) * 260) ** 2) + .05 * np.exp(-((xx / 1024 - u - .006) * 260) ** 2)
    for z0 in (.52, .86): tone *= 1 - .10 * np.exp(-((z - z0) / .006) ** 2) + .06 * np.exp(-((z - z0 - .012) / .008) ** 2)
    tone *= .82 + .18 * np.clip((z - .2) / .5, 0, 1); dirt = np.clip((.40 - z) / .22, 0, 1) * noise(1024, 512, 40, rng) * .5; im = np.array((202, 172, 84.)) * tone[..., None]; im = im * (1 - dirt[..., None]) + np.array((104, 88, 60)) * dirt[..., None]
    p.mat('cloth', '#ffffff', .92, tex=Image.fromarray(im.clip(0, 255).astype(np.uint8)), double=True); sheet(p, 'cloth', G); p.path('cloth', [tuple(q) for q in G[-1]], .0035, n=4, bend=.0005, steps=1) if not far else None
    p.path('cord', [(-.27, .10, .11), (-.36, .02, .02), (-.46, -.05, .008), (-.52, .06, .008), (-.42, .14, .008), (-.40, .24, .012), (-.40, .30, .16)], .0055, n=6, bend=.05)


# ---------------------------------------------------------------- 술 가게와 등롱 가게

@prop('mouth_vending_red', '술 가게의 새빨간 자판기 「しおかぜ」. 폭 1.00 m, 깊이 0.73 m, 높이 1.83 m. 옆면에 흰 흘림 글씨와 알림 종이')
def _(p, far):
    vending(p, far, 1361, '#b01a1c', 'しおかぜ', '#a01517', False); W, D = 1.00, .70
    def side(d, k):
        d.rectangle([0, 0, 300 * k, 800 * k], fill='#ad191b'); d.polygon([(0, 800 * k), (0, 560 * k), (120 * k, 640 * k), (300 * k, 470 * k), (300 * k, 800 * k)], fill='#8f1316'); d.line([(0, 552 * k), (118 * k, 630 * k), (300 * k, 458 * k)], fill='#dcd7cb', width=9 * k)
    im = supersample((300, 800), side, 2); long = Image.new('RGBA', (760, 260), (0, 0, 0, 0)); word(ImageDraw.Draw(long), 1, 'しおかぜ', 380, 128, 190, '#dcd7cb', 5, serif=True, wide=720)
    long = long.transform(long.size, Image.AFFINE, (1, .28, -36, 0, 1, 0), Image.BICUBIC).rotate(82, expand=True, resample=Image.BICUBIC); long.thumbnail((290, 640)); im.paste(long, (4, 20), long)
    p.mat('side', '#ffffff', .38, tex=wear(im, 1362, .05, .12))
    for s in (-1, 1): p.face('side', (s * (W / 2 + .0015), -s * (D / 2 - .06) if s > 0 else D / 2 - .03, .20), (0, s, 0), (0, 0, 1), D - .09, 1.58, fit=True)
    def paper(d, k):
        d.rectangle([0, 0, 200 * k, 260 * k], fill='#d6d3c6'); word(d, k, 'おしらせ', 100, 34, 34, '#2c2a28', 1)
        for i in range(7): d.line([(20 * k, (70 + i * 20) * k), ((178 - (i * 37) % 60) * k, (70 + i * 20) * k)], fill='#6b6862', width=3 * k)
        d.rectangle([24 * k, 214 * k, 176 * k, 244 * k], fill='#c9b13a')
    p.mat('paper', '#ffffff', .8, tex=wear(supersample((200, 260), paper, 2), 1363, .1, .1)); p.face('paper', (W / 2 + .0035, -.12, 1.30), (0, 1, 0), (0, 0, 1), .27, .35, fit=True); p.face('paper', (-W / 2 - .0035, .15, 1.30), (0, -1, 0), (0, 0, 1), .27, .35, fit=True)


@prop('mouth_lantern_flag', '등롱 가게의 검은 깃발 「ちょうちん 宵宮堂」. 천 0.42×1.70 m. 벽에서 비스듬히 내민 장대에 걸린다. 벽면이 y=0, 장대 밑동이 원점')
def _(p, far):
    def art(d, k):
        d.rectangle([0, 0, 360 * k, 1457 * k], fill='#1a191b'); d.rectangle([14 * k, 14 * k, 346 * k, 1443 * k], outline='#8c8679', width=3 * k)
        column(d, k, '提灯宵宮堂', 214, 190, 208, '#d4cfc2', 4, 1.16, True); column(d, k, '祭りと灯りの店', 62, 380, 54, '#b9b3a5', 1, 1.12)
        d.ellipse([28 * k, 70 * k, 96 * k, 160 * k], outline='#b54a33', width=7 * k)
        for i in range(4): d.line([(36 * k, (90 + i * 17) * k), (88 * k, (90 + i * 17) * k)], fill='#b54a33', width=3 * k)
    p.mat('cloth', '#ffffff', .78, tex=weave(supersample((360, 1457), art, 2), 1371, .05, .16), double=True); p.mat('pole', '#1c1d1e', .5); p.mat('steel', '#5c605f', .5, .4); p.mat('tab', '#201f21', .8); n = 8 if far else 16
    p.rbox('steel', -.03, .03, -.012, 0, -.06, .06, r=.003, seg=1); p.seg('steel', (0, -.004, 0), (0, -.075, .012), .014, n=n)
    a, b = np.array((0, -.03, -.62)), np.array((0, -.20, 1.30)); p.seg('pole', a, b, .0125, n=n); t = (b - a) / np.linalg.norm(b - a); q = b - t * .03; p.seg('pole', q + (0, .02, 0), q - (0, .50, -.05), .008, n=n)
    # 천은 장대에서 길 쪽(-y)으로 벌어진다.
    f = folds(43, .10, .06); nu, nv = (5, 12) if far else (24, 64)
    G = [[q - t * (.015 + 1.70 * v) + np.array((0, -.43 * u - .02, .043 * u)) + np.array((f(u, v)[1], -f(u, v)[0], f(u, v)[2])) for u in np.linspace(0, 1, nu + 1)] for v in np.linspace(0, 1, nv + 1)]; sheet(p, 'cloth', G)
    # 뒷면 글자가 뒤집히지 않도록 다른 쪽 천을 한 겹 더 둔다.
    sheet(p, 'cloth', [[c + (.0025, 0, 0) for c in row[::-1]] for row in G])
    for v in (.02, .2, .4, .6, .8, .97): c = q - t * (.015 + 1.70 * v); p.seg('tab', c - t * .016, c + t * .016, .0155, n=n); p.seg('tab', c, c + (0, -.045, .003), .006, n=5)


@prop('mouth_blue_board', '하늘색 나무 접이식 입간판 「あおぞら珈琲」. 폭 0.44 m, 높이 0.98 m')
def _(p, far):
    W, H = .44, .98
    def art(d, k):
        d.rectangle([0, 0, 300 * k, 660 * k], fill='#4a8fb4'); c = '#dcdacf'
        for x, y, r in ((112, 190, 44), (160, 164, 58), (208, 196, 40)): d.ellipse([(x - r) * k, (y - r) * k, (x + r) * k, (y + r) * k], fill=c)
        d.rounded_rectangle([76 * k, 188 * k, 246 * k, 238 * k], 24 * k, fill=c); d.ellipse([140 * k, 184 * k, 166 * k, 208 * k], fill='#5a4130'); d.line([(145 * k, 204 * k), (161 * k, 188 * k)], fill=c, width=3 * k)
        word(d, k, 'あおぞら珈琲', 150, 320, 40, c, 1.4, wide=250); word(d, k, '二階へ どうぞ', 150, 376, 26, c, .5); d.line([(150 * k, 430 * k), (150 * k, 540 * k)], fill=c, width=7 * k); d.polygon([(122 * k, 470 * k), (150 * k, 420 * k), (178 * k, 470 * k)], fill=c)
    p.mat('art', '#ffffff', .6, tex=wear(supersample((300, 660), art, 2), 1381, .06, .22)); p.mat('board_paint', '#ffffff', .6, tex=paint('#4584a7', 1382, 256, streak=.2, dirt=.35, edge=.20)); p.mat('steel', '#8a8d8c', .4, .4)
    for s in (-1, 1):
        with p.at(0, s * .20, 0, pitch=12 * s, yaw=0):
            p.rbox('board_paint', -W / 2, W / 2, -.009, .009, .10, H, r=.006, seg=1 if far else 3)
            for x in (-W / 2 + .035, W / 2 - .035): p.rbox('board_paint', x - .035, x + .035, -.009, .009, 0, .115, r=.005, seg=1 if far else 2)
            y = s * .0098; u = (1, 0, 0) if s < 0 else (-1, 0, 0); p.face('art', (-W / 2 * u[0], y, .10) if s < 0 else (W / 2, y, .10), u, (0, 0, 1), W, H - .10, fit=True)
    for x in (-.13, .13): p.seg('steel', (x - .03, 0, H * .975), (x + .03, 0, H * .975), .007, n=8); 
    for x in (-W / 2 + .01, W / 2 - .01): p.path('steel', [(x, -.135, .30), (x, 0, .275), (x, .135, .30)], .0022, n=4, bend=.01)


@prop('mouth_photo_tower', '찻집 앞 세로 사진 차림판. 폭 0.42 m, 높이 1.62 m, 노란 뒷판에 음식 사진 넷')
def _(p, far):
    p.mat('panel_paint', '#ffffff', .5, tex=paint('#c79a3e', 1391, 256, streak=.12, dirt=.3, edge=.05)); p.mat('steel', '#a3a5a2', .4, .4); W, H = .42, 1.62; im = Image.new('RGB', (400, 1500), '#c79a3e'); d = ImageDraw.Draw(im); d.rectangle([0, 0, 400, 150], fill='#d8d3c4'); word(d, 1, '昼のごはん', 200, 76, 66, '#5a3524', 2, wide=350)
    for i, (t, y) in enumerate((('汐見カレー', '八百円'), ('たまごサンド', '六百円'), ('焼き飯', '七百円'), ('日替わり', '九百円'))): b = bowl(360, 1392 + i * 9, i + 1); im.paste(b.crop((0, 60, 360, 320)), (20, 170 + i * 330)); d.rectangle([20, 430 + i * 330, 380, 486 + i * 330], fill='#5a3524'); word(d, 1, t, 34, 458 + i * 330, 38, '#e6dfca', 1, anchor='lm', wide=210); word(d, 1, y, 366, 458 + i * 330, 34, '#e6c86a', 1, anchor='rm')
    p.mat('art', '#ffffff', .35, tex=wear(im, 1393, .08, .12))
    with p.at(0, 0, .02, pitch=-5):
        p.rbox('panel_paint', -W / 2, W / 2, 0, .022, .06, H, r=.006, seg=1 if far else 2); p.face('art', (-W / 2 + .012, -.0015, .07), (1, 0, 0), (0, 0, 1), W - .024, H - .085, fit=True)
        for x in (-W / 2, W / 2): p.rbox('steel', x - .008, x + .008, -.006, .026, 0, H + .005, r=.003, seg=1)
        p.rbox('steel', -W / 2, W / 2, -.006, .026, H - .004, H + .010, r=.003, seg=1)
    for x in (-.17, .17): p.seg('steel', (x, .10, 1.05), (x, .36, .008), .008, n=6)
    p.seg('steel', (-.17, .30, .25), (.17, .30, .25), .006, n=6)


@prop('mouth_lantern_line', '처마 끝에 줄로 매단 분홍 종이 등 여덟과 흰 종이 오림. 폭 4.60 m. 줄 왼쪽 끝이 원점, +x 로 간다')
def _(p, far):
    im = np.zeros((256, 256, 3)); yy = np.linspace(0, 1, 256)[:, None]; rib = .5 + .5 * np.cos(yy * 2 * math.pi * 15); base = np.array((196, 104, 96.)); im[:] = base * (1.06 - .20 * rib ** 3)[..., None]
    pic = Image.fromarray(im.clip(0, 255).astype(np.uint8)); d = ImageDraw.Draw(pic)
    for x in (64, 192): column(d, 1, '夏祭', x, 96, 60, '#f0dcd0', 2, 1.1)
    p.mat('paper', '#ffffff', .8, tex=pic, emit='#3a1d18', emit_tex=True); p.mat('rim', '#2a1c18', .6); p.mat('cord', '#3a342c', .9); p.mat('white', '#d9d6cc', .9, double=True); L = 4.60; hang = lambda x: -.10 * 4 * (x / L) * (1 - x / L); n = 14 if far else 32
    p.path('cord', [(x, 0, hang(x)) for x in np.linspace(0, L, 15)], .004, n=5, bend=.01)
    for i in range(8):
        x = .32 + i * .565; z = hang(x) - .05; p.seg('cord', (x, 0, z + .05), (x, 0, z), .0022, n=4)
        with p.at(x, 0, z, yaw=(-1) ** i * 9 + i * 3): 
            p.lathe('rim', [(.030, 0), (.047, -.002), (.047, -.020), (.044, -.022)][::-1], n=n); p.lathe('rim', [(.044, -.258), (.047, -.260), (.047, -.278), (.030, -.280)][::-1], n=n)
            m = 8 if far else 60; prof = [(.046 + .052 * math.sin(math.pi * t) ** .62 + (0 if far else .0016 * math.cos(2 * math.pi * 15 * t)), -.260 + .240 * t) for t in np.linspace(0, 1, m + 1)]; p.lathe('paper', prof, n=n, cap0=False, cap1=False)
            p.path('rim', [(0, 0, -.280), (0, 0, -.35)], .003, n=4)
    for x in (.60, 2.30, 4.0):
        z = hang(x); w = .028
        for s, k in ((-1, 0), (1, .02)):
            c = [(0, 0), (.6, -.055), (-.5, -.115), (.7, -.175), (-.2, -.24)]
            for (a, b), (e, f) in zip(c, c[1:]): sheet(p, 'white', [[(x + s * .016 + a * w - .014, .004 * s, z + b), (x + s * .016 + a * w + .014, .004 * s, z + b)], [(x + s * .016 + e * w - .014, -.006 * s, z + f), (x + s * .016 + e * w + .014, -.006 * s, z + f)]])


# ---------------------------------------------------------------- 가게 앞에 덮어 둔 것

@prop('mouth_red_cart', '빨간 천을 덮은 바퀴 달린 진열대. 1.45×0.62 m, 높이 0.84 m. 흰 관 다리와 흰 줄, 속에 접은 상자. 긴 쪽이 x, 앞이 -y')
def _(p, far):
    p.mat('pipe', '#b3b0a6', .45, .1); p.mat('tyre', '#1d1e1f', .85); p.mat('carton', '#ffffff', .9, tex=paint('#94805a', 1401, 256, streak=.05, dirt=.25)); p.mat('trim', '#c9c5ba', .8); p.mat('dark', '#23262a', .8); n = 8 if far else 16; a, b = .70, .28; rng = np.random.default_rng(1402)
    for x in (-a, a):
        for y in (-b, b): p.seg('pipe', (x, y, .085), (x, y, .74), .013, n=n); p.ring('tyre', (x, y, .034), .021, .013, axis='y', n=n, m=6); p.rbox('pipe', x - .014, x + .014, y - .016, y + .016, .055, .095, r=.004, seg=1)
    for z in (.135, .72):
        for y in (-b, b): p.seg('pipe', (-a, y, z), (a, y, z), .012, n=n)
        for x in (-a, a): p.seg('pipe', (x, -b, z), (x, b, z), .012, n=n)
    p.box('dark', -a, a, -b, b, .137, .142); p.rbox('carton', -.62, -.18, -.20, .22, .145, .47, r=.004, seg=1); p.rbox('carton', .10, .58, -.18, .20, .145, .40, r=.004, seg=1); p.rbox('dark', -.12, .06, -.18, .15, .145, .52, r=.01, seg=1)
    nx, nv = (24, 14) if far else (170, 96); W = np.zeros((nx + 1, nv + 1, 3)); D = np.zeros((nx + 1, nv + 1)); ph = rng.uniform(0, 6.28, 8)
    for i in range(nx + 1):
        u = 2 * i / nx - 1; x = .755 * u; end = abs(u) ** 14
        for j in range(nv + 1):
            v = 2 * j / nv - 1; s = -1 if v < 0 else 1; k = max(0, (abs(v) - .52) / .48); drop = (.24 if s < 0 else .20) + .030 * math.sin(3.1 * u + ph[0] + s) + .012 * math.sin(11 * u + ph[1])
            if k == 0:
                q = abs(v) / .52; y = s * b * 1.08 * q; f = .004 * math.sin(9 * u + 4 * v + ph[2]) + .003 * math.sin(21 * u - 6 * v + ph[3]); z = .80 + .035 * math.sin(math.pi * (u + 1) / 2) * (1 - .4 * q * q) - .012 * math.exp(-((u - .2) / .3) ** 2) * (1 - q * q) - .014 * q ** 8 + f - .05 * end
            else:
                f = .015 * k ** .8 * (math.sin(17 * u + ph[4] + s + .8 * k) + .5 * math.sin(31 * u + ph[5] - k)); y = s * (b * 1.08 + .012 + .018 * k + f); z = .79 + .010 * math.sin(math.pi * (u + 1) / 2) - drop * k - .05 * end
            W[i, j] = (x, y, z); D[i, j] = f
    # 양 끝은 접혀 내려온다.
    skirt = []
    for s in (0, -1):
        e = W[s]; sg = 1 if s == -1 else -1; hem = .565 + .012 * np.sin(e[:, 1] * 14); fall = np.maximum(e[:, 2] - hem, 0); wave = .012 * np.sin(e[:, 1] * 38 + 1) + .007 * np.sin(e[:, 1] * 71)
        skirt.append(np.array([e + np.stack([sg * (.022 * math.sin(math.pi / 2 * min(1, t * 6)) + .012 * t + wave * t), e[:, 1] * .02 * t, -fall * t], 1) for t in np.linspace(0, 1, 6 if far else 26)]))
    k = (W.shape[0] / 171) or 1; grow = lambda q: np.asarray(Image.fromarray(q.astype(np.float32)).resize((768, 768), Image.BICUBIC)); tone = 1 + np.clip(grow(D - (blur(D, 9) if not far else D)) * 24, -.30, .22); rng = np.random.default_rng(1403)
    im = np.array((112, 17, 24.)) * (tone * (.94 + .12 * noise(768, 768, 60, rng)))[..., None]; p.mat('cloth', '#ffffff', .9, tex=Image.fromarray(im.clip(0, 255).astype(np.uint8)), double=True); sheet(p, 'cloth', W)
    side = Image.fromarray((np.array((104, 16, 23.)) * (1 + .22 * np.sin(np.linspace(0, 40, 256)) * np.linspace(.2, 1, 128)[:, None])[..., None]).clip(0, 255).astype(np.uint8)); p.mat('ends', '#ffffff', .9, tex=side, double=True)
    for q in skirt: sheet(p, 'ends', q)
    p.path('trim', [tuple(q + (0, -.004, .002)) for q in W[2:-2, int(nv * .235)]], .0055, n=5, bend=.002, steps=2); p.path('trim', [tuple(q + (0, .004, .002)) for q in W[2:-2, int(nv * .765)]], .0055, n=5, bend=.002, steps=2)


@prop('mouth_blue_sheet', '파란 방수포로 싸서 끈으로 묶은 짐 더미. 0.92×0.66 m, 높이 0.96 m')
def _(p, far):
    rng = np.random.default_rng(1411); n, m = (44, 16) if far else (240, 110); G = np.zeros((m + 1, n + 1, 3)); D = np.zeros((m + 1, n + 1)); ph = rng.uniform(0, 6.28, 9)
    ridge = [(rng.normal(size=3), rng.uniform(0, 6.28), rng.uniform(5, 13)) for _ in range(11)]
    def crease(x, y, z):
        """뻣뻣한 천이 꺾여 생긴 날. 방향이 다른 날을 겹친다."""
        return sum((1 - abs(math.sin((g[0] * x + g[1] * y + .7 * g[2] * z) / math.hypot(*g) * w + a + .8 * math.sin(5 * z + a)))) ** 5 for g, a, w in ridge) / 11
    for j in range(n + 1):
        t = 2 * math.pi * j / n; c, s = math.cos(t), math.sin(t); q = (abs(c) ** 5 + abs(s) ** 5) ** -.2; ux, uy = c * q, s * q
        for i in range(m + 1):
            v = i / m; peak = .93 + .05 * math.sin(2.2 * ux + .6) - .05 * uy
            if v < .24: k = v / .24; r = k; z = peak - .05 * k ** 5 + .012 * math.sin(6 * ux * k + ph[0]) * k; f = .010 * k * math.sin(5 * t + ph[1] + 3 * k) + .006 * math.sin(11 * ux * k + 7 * uy * k + ph[2]) + .042 * crease(ux * k, uy * k, z) * k; z += f
            else:
                k = (v - .24) / .76; z = (peak - .05) * (1 - k) + .012; tie = math.exp(-((z - .70) / .035) ** 2); low = max(0, 1 - z / .16)
                f = .016 * math.sin(5 * t + ph[3] + 4 * k) + .012 * math.sin(9 * t + ph[4] - 7 * k) + .010 * math.sin(3 * t + 13 * k + ph[5]) + .008 * abs(math.sin(17 * t + ph[6] + 5 * k)) * (.3 + tie * 1.6) + .042 * crease(ux, uy, z)
                r = 1.0 + .06 * math.sin(math.pi * k) + f * 2.0 - .055 * tie + .10 * low ** 2
            G[i, j] = (ux * .44 * r, uy * .31 * r, max(z, .006 + .008 * abs(math.sin(9 * t)))); D[i, j] = f
    grow = lambda q: np.asarray(Image.fromarray(q.astype(np.float32)).resize((1024, 512), Image.BICUBIC)); tone = 1 + np.clip(grow(D - (blur(D, 6) if not far else D)) * 30, -.24, .20); yy, xx = np.mgrid[0:512, 0:1024]; tone *= 1 + .035 * np.sign(np.sin(xx * .8)) * np.sign(np.sin(yy * .8)); z = grow(G[..., 2])
    im = np.array((24, 58, 116.)) * tone[..., None]; scuff = np.clip(grow(D - (blur(D, 2) if not far else D)) * 130, 0, 1) * noise(1024, 512, 20, rng) * .25; dirt = np.clip((.30 - z) / .30, 0, 1) * noise(1024, 512, 34, rng) * .6
    im = im * (1 - scuff[..., None]) + np.array((150, 172, 196)) * scuff[..., None]; im = im * (1 - dirt[..., None]) + np.array((98, 88, 70)) * dirt[..., None]; p.mat('tarp', '#ffffff', .48, tex=Image.fromarray(im.clip(0, 255).astype(np.uint8)), double=True); sheet(p, 'tarp', G)
    p.mat('rope', '#b9ad8a', .9); row = int(np.argmin(np.abs(G[:, 0, 2] - .70)))
    ring = [(q[0] * 1.012, q[1] * 1.012, .70 + .010 * math.sin(3 * i / n * 6.28)) for i, q in enumerate(G[row, ::max(1, n // 40)])]; p.path('rope', ring, .0055, n=6, bend=.002, steps=2); a = np.array(G[row, int(n * .72)]) * 1.02
    for s in (-1, 1): p.path('rope', [a, a + (s * .05, -.02, .02), a + (s * .07, -.02, -.05), a + (s * .02, -.02, -.02), a + (s * .05, -.015, -.20 - .03 * s)], .005, n=5, bend=.02)


# ---------------------------------------------------------------- 나무 울타리 앞 화분 줄

def spill(q, base, w, d, h, n, size, cols, seed):
    """긴 화분에 우거진 풀. 앞뒤로 넘치고 높이가 들쭉날쭉하다."""
    for i in range(n // 2 if q.far else n):
        x = q.rng.uniform(-w / 2, w / 2) * .94; y = q.rng.normal(0, d * .22); lean = np.array((q.rng.normal(0, .28), q.rng.normal(-.08, .34) + y / d, 1)); tall = h * q.rng.uniform(.45, 1.) * (1 + .25 * math.sin(7 * x + seed)); tip = np.array((x, y, base)) + lean * tall
        q.stem([(x, y, base - .01), np.array((x, y, base)) + lean * tall * .5 + (0, 0, tall * .08), tip], .0022, 0)
        for j in range(4 if q.far else 11): t = .12 + .88 * (j + 1) / (4 if q.far else 11); at = np.array((x, y, base)) * (1 - t) + tip * t; a = j * 2.4 + i; s = size * q.rng.uniform(.75, 1.25) * (1.4 if q.far else 1); q.leaf(at, (math.cos(a), math.sin(a), .35), (0, 0, 1), s, s * .52, .9, .25, int(q.rng.choice(cols)), 0, 'broad', 3)


@prop('mouth_fence_trough_a', '울타리 앞 초록 긴 화분. 폭 0.72 m, 풀 끝까지 0.62 m. 잎이 앞으로 넘친다')
def _(p, far): top = trough(p, far, .72, .26, .23, '#3c4a35', 1421); q = Plant(p, far, 1421); spill(q, top, .66, .22, .32, 46, .098, [0, 1, 2, 4], .4)


@prop('mouth_fence_trough_b', '울타리 앞 짙은 갈색 긴 화분. 폭 0.72 m, 노란 꽃이 핀 풀. 높이 0.52 m')
def _(p, far):
    top = trough(p, far, .72, .26, .23, '#4d3a2c', 1423); q = Plant(p, far, 1423); spill(q, top, .66, .22, .24, 52, .072, [1, 2, 2, 5], 1.7)
    for i in range(9 if far else 22): at = np.array((q.rng.uniform(-.33, .33), q.rng.normal(-.03, .08), top + q.rng.uniform(.20, .32))); q.stem([(at[0], at[1] * .5, top), at], .0016, 0); flower(q, at, (q.rng.normal(0, .4), -.5, 1), .020, 3, 5)


@prop('mouth_fence_pots', '울타리 모퉁이의 흰 화분 둘과 작은 토분. 폭 0.86 m, 높이 0.62 m. 유리 물병이 하나 놓였다')
def _(p, far):
    n = 20 if far else 40; p.mat('white_paint', '#ffffff', .55, tex=paint('#b9b6aa', 1431, 256, streak=.2, dirt=.55, edge=.1)); p.mat('soil', '#3a2e24', 1.)
    for x, y, r, h, sd in ((-.24, .02, .135, .24, 1432), (.08, -.04, .115, .20, 1433)):
        with p.at(x, y, 0): 
            p.lathe('white_paint', [(r * .70, 0), (r * .72, .006), (r * .96, h - .035), (r * 1.04, h - .033), (r * 1.05, h - .004), (r * 1.0, h), (r * .92, h - .004), (r * .90, h - .03)], n=n, cap1=False); p.lathe('soil', [(r * .92, h - .03), (.001, h - .024)], n=n, cap0=False)
            q = Plant(p, far, sd); spill(q, h - .03, r * 1.5, r * 1.5, .34 if sd % 2 else .28, 20, .080, [1, 0, 4] if sd % 2 else [2, 5, 1], sd)
    with p.at(.33, .03, 0): top = terra(p, far, .085, .15); shrub(Plant(p, far, 1434), top, .24, .10, 90, .040, [1, 2, 0], .006)
    p.mat('bottle', '#8fa9a6', .08, .0, alpha=.35)
    with p.at(.44, -.10, 0, scale=.8): p.lathe('bottle', [(.040, 0), (.044, .006), (.044, .19), (.030, .225), (.014, .245), (.014, .27)], n=n // 2); p.lathe('white_paint', [(.016, .262), (.016, .284), (.012, .286)], n=n // 2)


# ---------------------------------------------------------------- 자전거 가게와 기둥 밑

@prop('mouth_shop_bike', '자전거 가게가 내놓은 굵은 바퀴 자전거. 길이 1.62 m, 높이 1.02 m. 손잡이에 흰 값표. 앞바퀴가 +x, 색을 주면 차체에 곱한다')
def _(p, far):
    p.mat('frame_paint', '#ffffff', .32, tex=paint('#d5d5d0', 1441, 128, streak=.03, dirt=.08, edge=0)); p.mat('tire', '#1a1a1b', .92); p.mat('black', '#1b1c1e', .55); p.mat('chrome', '#9a9d9e', .3, .45); p.mat('steel', '#4d5051', .45, .4); R, w = .300, .027; f, b = .52, -.50; n = 8 if far else 18
    for cx in (f, b):
        p.ring('tire', (cx, 0, R), R - w, w, n=20 if far else 60, m=6 if far else 12); p.ring('black', (cx, 0, R), R - 2 * w - .006, .012, n=20 if far else 60, m=4 if far else 8)
        p.seg('black', (cx, -.045, R), (cx, .045, R), .020, n=n); p.seg('steel', (cx, -.075, R), (cx, .075, R), .006, n=6)
        for i in range(10 if far else 32): a = 6.28319 * i / (10 if far else 32); c = a + (.55 if i % 4 < 2 else -.55); s = 1 if i % 2 else -1; p.seg('chrome', (cx + .021 * math.cos(c), s * .034, R + .021 * math.sin(c)), (cx + (R - 2 * w - .012) * math.cos(a), 0, R + (R - 2 * w - .012) * math.sin(a)), .0013, n=3, caps=False)
        if not far:
            for i in range(66):
                a = 6.28319 * i / 66
                for s in (-1, 1): p.bar('tire', (cx + (R + .001) * math.cos(a), s * .004, R + (R + .001) * math.sin(a)), (cx + (R - .007) * math.cos(a + .04), s * .020, R + (R - .007) * math.sin(a + .04)), .008, .004)
    bb = np.array((-.09, 0, .285)); seat = np.array((-.225, 0, .665)); head = np.array((.335, 0, .735)); chin = np.array((.362, 0, .625))
    p.path('frame_paint', [bb, chin], .021, n=n); p.path('frame_paint', [seat + (0, 0, -.02), head], .017, n=n); p.path('frame_paint', [bb, seat + (-.012, 0, .03)], .0165, n=n); p.seg('frame_paint', chin - (-.006, 0, .03), head + (-.006, 0, .03), .0215, n=n); p.seg('steel', (-.09, -.04, .285), (-.09, .04, .285), .022, n=n)
    for s in (-1, 1):
        p.path('frame_paint', [bb + (0, s * .03, 0), (-.30, s * .055, .29), (b, s * .068, R)], .0095, n=n // 2, bend=.04); p.path('frame_paint', [seat + (.006, s * .010, -.03), (-.36, s * .050, .48), (b, s * .068, R)], .0080, n=n // 2, bend=.04)
        p.path('frame_paint', [(.374, s * .020, .595), (.392, s * .052, .575), (.44, s * .058, .47), (f, s * .060, R)], .0125, n=n // 2, bend=.03)
    p.rbox('frame_paint', .355, .392, -.055, .055, .572, .602, r=.012, seg=1 if far else 3)
    # 안장, 목, 굽은 손잡이
    p.seg('chrome', seat, (-.262, 0, .81), .0125, n=n); p.loft('black', [oval((x, 0, z), Y, Z, wd, h, n, 2.5) for x, z, wd, h in ((-.405, .845, .030, .008), (-.395, .848, .066, .020), (-.34, .848, .076, .026), (-.27, .842, .056, .024), (-.20, .838, .028, .020), (-.14, .834, .018, .013), (-.128, .832, .009, .006))])
    p.seg('black', (.325, 0, .765), (.318, 0, .82), .019, n=n); p.seg('black', (.318, 0, .81), (.375, 0, .845), .016, n=n); p.path('black', [(.375, 0, .845), (.380, .10, .850), (.350, .24, .905), (.315, .33, .910)], .0118, n=n // 2, bend=.05); p.path('black', [(.375, 0, .845), (.380, -.10, .850), (.350, -.24, .905), (.315, -.33, .910)], .0118, n=n // 2, bend=.05)
    for s in (-1, 1): p.seg('tire', (.340, s * .262, .907), (.308, s * .345, .911), .0165, n=n // 2); p.path('steel', [(.362, s * .200, .885), (.395, s * .235, .875), (.365, s * .315, .880)], .005, n=5); p.path('black', [(.362, s * .195, .885), (.45, s * .08, .86), (.42, s * .02, .70), (.40, s * .04, .60)], .003, n=4, bend=.06) if not far else None
    # 크랭크, 쇠사슬, 발판
    with p.at(-.09, -.052, .285, pitch=90): p.lathe('steel', [(.050, -.002), (.078, -.002), (.080, .002), (.050, .002)], n=n * 2, cap0=False, cap1=False); p.lathe('steel', [(.001, .004), (.026, .004), (.026, -.006)][::-1], n=n)
    for i in range(5): a = i * 1.2566; p.seg('steel', (-.09, -.052, .285), (-.09 + .070 * math.cos(a), -.052, .285 + .070 * math.sin(a)), .005, n=4)
    for s, a in ((-1, -.5), (1, math.pi - .5)): e = np.array((-.09 + .165 * math.cos(a), s * .072, .285 + .165 * math.sin(a))); p.path('steel', [(-.09, s * .058, .285), e], .0085, n=n // 2); p.rbox('tire', e[0] - .042, e[0] + .042, min(e[1] + s * .015, e[1] + s * .105), max(e[1] + s * .015, e[1] + s * .105), e[2] - .010, e[2] + .010, r=.005, seg=1)
    p.path('steel', [(-.09, -.052, .363), (b, -.052, R + .038)], .0035, n=4); p.path('steel', [(-.09, -.052, .207), (b + .02, -.052, R - .040)], .0035, n=4)
    with p.at(b, -.052, R, pitch=90): p.lathe('steel', [(.012, -.008), (.038, -.006), (.026, .008), (.014, .014)], n=n)
    p.path('black', [(-.32, .065, .30), (-.37, .13, .13), (-.385, .165, .010)], .008, n=6); p.seg('black', (-.2445, 0, .741), (-.2485, 0, .755), .0165, n=n); p.rbox('black', -.268, -.252, -.010, .010, .742, .754, r=.003, seg=1); p.rbox('black', -.284, -.268, -.021, .021, .722, .774, r=.004, seg=1); p.mat('red', '#a32a20', .25); p.rbox('red', -.288, -.2835, -.017, .017, .726, .770, r=.002, seg=1)
    def tag(d, k):
        d.rounded_rectangle([0, 0, 200 * k, 240 * k], 10 * k, fill='#d8d6cc'); word(d, k, '試乗できます', 100, 40, 26, '#3a3835', .6, wide=170); word(d, k, '¥48,000', 100, 104, 44, '#a02a22', 1.5, wide=180)
        for i in range(4): d.line([(24 * k, (150 + 20 * i) * k), ((170 - i * 22) * k, (150 + 20 * i) * k)], fill='#77746d', width=3 * k)
    p.mat('tag', '#ffffff', .6, tex=supersample((200, 240), tag, 2), double=True); G = [[(.442 + .012 * v + .010 * math.sin(3 * u), -.07 + .14 * u, .885 - .168 * v) for u in np.linspace(0, 1, 5)] for v in np.linspace(0, 1, 5)]; sheet(p, 'tag', G); p.path('steel', [(.375, 0, .850), (.442, 0, .885)], .0015, n=3)


@prop('mouth_cool_box', '기둥 밑에 둔 흰 상자와 남색 뚜껑. 0.36×0.26 m, 높이 0.25 m. 위에 접은 걸레')
def _(p, far):
    s = 1 if far else 3; p.mat('body_paint', '#ffffff', .5, tex=paint('#b9b9b3', 1451, 256, streak=.14, dirt=.45, edge=.05)); p.mat('lid_paint', '#ffffff', .42, tex=paint('#1f3f96', 1452, 256, streak=.08, dirt=.16, edge=.05)); p.mat('cloth', '#ffffff', .95, tex=paint('#8f8c84', 1453, 128, streak=.1, dirt=.5))
    p.loft('body_paint', [oval((0, 0, z), X, Y, a, b, 20 if far else 48, 9) for z, a, b in ((0, .155, .108), (.008, .160, .113), (.178, .172, .124))]); p.loft('lid_paint', [oval((0, 0, z), X, Y, a, b, 20 if far else 48, 9) for z, a, b in ((.174, .182, .134), (.200, .184, .136), (.212, .180, .132), (.216, .160, .112), (.212, .150, .102))])
    for x in (-1, 1): p.path('lid_paint', [(x * .186, -.06, .17), (x * .192, -.055, .135), (x * .192, .055, .135), (x * .186, .06, .17)], .006, n=6, bend=.01)
    n = 6 if far else 26; sheet(p, 'cloth', [[(-.10 + .17 * u, -.07 + .12 * v, .222 + .018 * math.sin(math.pi * v) ** .5 * math.sin(math.pi * u) ** .5 + .004 * math.sin(14 * u + 5 * v)) for u in np.linspace(0, 1, n + 1)] for v in np.linspace(0, 1, n + 1)][::-1])


@prop('mouth_blue_lid', '길바닥의 물빛 작은 뚜껑. 0.42×0.24 m, 두께 8 mm. 쇠 테가 있다')
def _(p, far):
    p.mat('lid_paint', '#ffffff', .6, tex=paint('#4f7f9e', 1461, 256, streak=.05, dirt=.45, edge=.25)); p.mat('steel', '#6d706d', .5, .3); p.rbox('steel', -.21, .21, -.12, .12, 0, .006, r=.002, seg=1); p.rbox('lid_paint', -.195, .195, -.105, .105, .004, .0085, r=.002, seg=1)
    if not far:
        for x in (-.15, .15): p.rbox('steel', x - .018, x + .018, -.005, .005, .0085, .0095, r=.001, seg=1)


@prop('mouth_post_box', '초록 기둥에 단 세로 개폐기 상자와 관, 빨간 주의 종이. 폭 0.20 m, 0.62~1.68 m 높이. 기둥 바닥이 원점, 앞이 -y')
def _(p, far):
    s = 1 if far else 2; p.mat('box_paint', '#ffffff', .5, tex=paint('#1d5a40', 1471, 256, streak=.2, dirt=.3, rust=.03, edge=.10)); p.mat('steel', '#8b8e8b', .4, .4); p.mat('band', '#a5a7a3', .4, .4); n = 10 if far else 20
    p.rbox('box_paint', -.095, .095, -.215, -.085, .62, 1.05, r=.008, seg=s); p.rbox('box_paint', -.088, .088, -.222, -.214, .635, 1.035, r=.004, seg=s); p.rbox('box_paint', -.105, .105, -.228, -.080, 1.045, 1.062, r=.005, seg=1)
    p.rbox('steel', .050, .070, -.232, -.220, .80, .90, r=.004, seg=1); p.path('box_paint', [(.075, -.13, 1.06), (.075, -.13, 1.40), (.075, -.10, 1.60), (.075, -.10, 2.60)], .014, n=n); p.path('box_paint', [(-.05, -.13, .63), (-.05, -.13, .02)], .014, n=n)
    for z in (.72, .98, 1.9, 2.4): p.rbox('band', -.100, .100, -.092, -.060, z - .008, z + .008, r=.003, seg=1) if z < 1.5 else p.rbox('band', .05, .10, -.118, -.05, z - .008, z + .008, r=.003, seg=1)
    def art(d, k): d.rectangle([0, 0, 120 * k, 380 * k], fill='#d6d3c8'); d.rectangle([0, 0, 120 * k, 100 * k], fill='#ab2620'); word(d, k, '注意', 60, 50, 46, '#e6e2d6', 2); column(d, k, '頭上に', 84, 142, 42, '#ab2620', 1.5); column(d, k, 'ご注意', 38, 172, 42, '#2c2a28', 1.5)
    p.mat('paper', '#ffffff', .6, tex=wear(supersample((120, 380), art, 2), 1472, .1, .15)); p.face('paper', (-.055, -.1205, 1.20), (1, 0, 0), (0, 0, 1), .11, .35, fit=True); p.rbox('band', -.058, .058, -.119, -.116, 1.195, 1.555, r=.001, seg=1)


@prop('mouth_street_plate', '기둥에 철사로 묶은 갈색 동네 이름판 「汐見本通 一丁目 11」. 0.13×0.62 m. 판 뒤 가운데가 원점, 앞이 -y')
def _(p, far):
    def art(d, k): d.rounded_rectangle([0, 0, 130 * k, 620 * k], 8 * k, fill='#7a3a24'); word(d, k, '汐見', 65, 36, 24, '#d9cdb6', .5); column(d, k, '本通一丁目', 65, 108, 66, '#e0d6c2', 1.5, 1.08); word(d, k, '11', 65, 486, 66, '#e0d6c2', 2); word(d, k, 'Hondōri', 65, 548, 24, '#d9cdb6'); word(d, k, '1-chōme', 65, 580, 24, '#d9cdb6')
    p.mat('art', '#ffffff', .45, tex=wear(supersample((130, 620), art, 2), 1481, .08, .16)); p.mat('steel', '#9b9d9a', .4, .4); p.rbox('steel', -.066, .066, -.004, 0, -.311, .311, r=.002, seg=1); p.face('art', (-.065, -.0046, -.31), (1, 0, 0), (0, 0, 1), .13, .62, fit=True)
