"""참배길 건널목 앞 큰길(N182·N186·N187·N190)의 소품. 차단기와 경보등, 철도 신호기와 기기함, 전선이 엉킨 전봇대, 표지와 난간, 냉동식품 자판기.
상호와 글, 그림은 모두 지어냈다. 차는 street_cars.py 에 있다."""
import math
import numpy as np
from PIL import Image, ImageDraw
from make_street import concrete, insulator, pole_mats
from street_garden import blur
from street_lib import noise, oval, paint, prop, supersample
from street_mouth import word
from street_plants import Plant, shrub, soil
from street_signs import wear

X, Y, Z = np.eye(3)
GOLD, INK = '#c4921f', '#232322'


def stripe_mats(p, seed):
    p.mat('gold', '#ffffff', .55, tex=paint(GOLD, seed, 128, streak=.18, rust=.20, dirt=.25, edge=.05)); p.mat('ink', '#ffffff', .6, tex=paint(INK, seed + 1, 128, streak=.25, dirt=.30, edge=.0))
    p.mat('steel', '#ffffff', .55, .30, tex=paint('#868a86', seed + 2, 128, streak=.35, rust=.35, dirt=.3)); p.mat('dark', '#1a1c1c', .7); p.mat('zinc', '#7d8180', .5, .4)


def cement(seed, size=640):
    """거푸집 널 자국, 드러난 잔자갈, 기포 구멍, 위에서 흐른 물때가 있는 콘크리트."""
    rng = np.random.default_rng(seed); w = h = size; y, x = np.mgrid[0:h, 0:w] / size
    a = np.ones((h, w, 3)) * np.array((146, 143, 134.)); a *= (.84 + .22 * noise(w, h, 90, rng) + .12 * noise(w, h, 14, rng))[..., None]; a *= (1 + .10 * (rng.random((h, w)) - .5))[..., None]
    board = np.floor(y * 6 + .012 * noise(w, h, 60, rng)); a *= (1 + .05 * np.sin(board * 2.7))[..., None]; seam = np.abs((y * 6) % 1 - .02) < .010; a[seam] *= .74
    g = noise(w, h, 5, rng); show = np.clip((noise(w, h, 70, rng) - .52) * 5, 0, 1); stone = (g > .60) & (rng.random((h, w)) < .92) & (show > .25); a[stone] = a[stone] * .55 + np.array((118, 108, 94)) * .55
    hole = noise(w, h, 4, rng) > .885; a[hole] *= .48
    run = np.interp(np.arange(w), np.linspace(0, w, 46), rng.random(46) ** 2.2); s = (run[None, :] * np.exp(-y * 2.2) * .55)[..., None]; a = a * (1 - s) + np.array((58, 57, 50)) * s
    foot = (np.clip((y - .10) / .22, 0, 1) * (.35 + .75 * noise(w, h, 34, rng)) * .42)[..., None]; a = a * (1 - foot) + np.array((82, 84, 60)) * foot
    e = np.minimum(np.minimum(x, 1 - x), y); a *= (1 + .16 * np.exp(-e * 70) * noise(w, h, 10, rng))[..., None]
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def footing(p, w, d, h, seed, z0=-.55):
    """콘크리트 받침. 옆면은 위 30cm 만 그림의 윗부분을 써서 결이 늘어나지 않는다."""
    p.mat('footing', '#ffffff', .95, tex=cement(seed)); rng = np.random.default_rng(seed); c = .012; n = 1 if p.far else 9; V, F, UV = [], [], []
    corner = [(-w / 2, -d / 2), (w / 2, -d / 2), (w / 2, d / 2), (-w / 2, d / 2)]; run = 0.
    for i in range(4):
        (ax, ay), (bx, by) = corner[i], corner[(i + 1) % 4]; long = math.hypot(bx - ax, by - ay); ox, oy = (by - ay) / long, -(bx - ax) / long
        for k in range(n):
            u0, u1 = k / n, (k + 1) / n; k0 = len(V)
            for u in (u0, u1):
                # 모서리는 조금씩 깨져 물러났다.
                chip = 0 if p.far else (.010 * abs(math.sin(u * 23 + seed + i)) ** 4 if 0 < u < 1 else 0); x, y = ax + (bx - ax) * u, ay + (by - ay) * u; ex = c * ((1 if u == 0 else -1 if u == 1 else 0)); tx, ty = (bx - ax) / long * ex, (by - ay) / long * ex
                for z, q in ((z0, 0), (h - c - chip, 0), (h, c + chip)): V.append((x - ox * q + (tx if q else 0), y - oy * q + (ty if q else 0), z)); UV.append((run + long * u, (h - z) / 1.1))
            F += [k0, k0 + 3, k0 + 4, k0, k0 + 4, k0 + 1, k0 + 1, k0 + 4, k0 + 5, k0 + 1, k0 + 5, k0 + 2]
        run += long * .37
    p.add('footing', V, F, UV); m = c + .010; q = [(-w / 2 + c, -d / 2 + c), (w / 2 - c, -d / 2 + c), (w / 2 - c, d / 2 - c), (-w / 2 + c, d / 2 - c)]; p.add('footing', [(x, y, h - .0005) for x, y in q], [0, 1, 2, 0, 2, 3], [(x + .3, y + .62) for x, y in q])


def banded(p, r, z0, z1, step, n, first=0):
    """노랑과 검정이 번갈아 감긴 관."""
    z, i = z0, first
    while z < z1 - 1e-4: t = min(z + step, z1); p.lathe('ink' if i % 2 else 'gold', [(r, z), (r, t)], n=n, cap0=False, cap1=False); z = t; i += 1


def clamp(p, z, r, mat='zinc', h=.03):
    p.lathe(mat, [(r, z - h / 2), (r + .005, z - h / 2), (r + .005, z + h / 2), (r, z + h / 2)], n=12 if p.far else 24, cap0=False, cap1=False)
    if not p.far:
        for s in (-1, 1): p.box(mat, s * (r + .012) - .010, s * (r + .012) + .010, -.016, .016, z - h / 2, z + h / 2); p.seg(mat, (s * (r + .013), -.026, z), (s * (r + .013), .026, z), .005, n=6)


def writing(p, name, size, draw, seed, sun=.10, dirt=.22, chips=.0):
    p.mat(name, '#ffffff', .5, tex=wear(supersample(size, draw, 2), seed, sun, dirt, chips))


# ---------------------------------------------------------------- 건널목

# 등 자리: (x, z, 좌우로 돌린 각, 켜지는 차례). Railway.gd 의 LAMPS 와 같아야 한다.
LAMPS = [(-.27, 3.12, 0, 0), (.27, 3.12, 0, 1), (-.27, 2.46, -58, 0), (.27, 2.46, -58, 1), (-.27, 3.12, 180, 1), (.27, 3.12, 180, 0)]


@prop('avenue_crossing_light', '건널목 경보등. 높이 4.75 m. 노랑 검정 기둥, 교차판, 등 여섯, 방향 표시등, 비상 단추와 안내판. 앞이 -y. 켜진 등은 Railway.gd가 따로 그린다')
def _(p, far):
    p.far = far; stripe_mats(p, 1501); n = 12 if far else 28; footing(p, .42, .42, .10, 1504); p.mat('glass', '#5d0f0c', .16)
    p.lathe('steel', [(.105, .10), (.105, .118), (.062, .122), (.062, .36), (.052, .40)], n=n, cap0=False)
    if not far:
        for a in range(4): p.cyl('zinc', .082 * math.cos(a * 1.571 + .785), .082 * math.sin(a * 1.571 + .785), .118, .145, .010, n=6)
    banded(p, .0455, .38, 4.70, .27, n); p.lathe('steel', [(.050, 4.68), (.050, 4.72), (.030, 4.745), (.001, 4.75)], n=n)
    # 교차판. 앞뒤 두 장을 어긋나게 겹쳐 볼트로 묶는다.
    def board(d, k):
        d.rectangle([0, 0, 600 * k, 90 * k], fill=GOLD)
        for i in range(5): x = 60 + i * 120; d.rectangle([(x - 0) * k, 0, (x + 60) * k, 90 * k], fill=INK)
        d.rectangle([0, 0, 600 * k, 90 * k], outline='#8d6a1c', width=2 * k)
    writing(p, 'board', (600, 90), board, 1505, .12, .30, .10); p.mat('edge', '#6f6552', .7, .2)
    for y, a in ((-.066, 45), (-.052, -45)):
        with p.at(0, y, 4.22, roll=a): p.box('edge', -.52, .52, -.005, .005, -.078, .078, mats={'-y': 'board', '+y': 'board'}, fit=('-y', '+y'))
    if not far:
        with p.at(0, -.074, 4.22, pitch=90): p.lathe('zinc', [(.022, 0), (.022, .010), (.012, .014)], n=6)
        for a in (45, 135, 225, 315):
            with p.at(.30 * math.cos(math.radians(a)), -.074, 4.22 + .30 * math.sin(math.radians(a)), pitch=90): p.lathe('zinc', [(.010, 0), (.010, .006)], n=6)
        for z in (4.02, 4.42): p.bar('steel', (-.22, -.040, z), (.22, -.040, z), .006, .035); clamp(p, z, .0455)
    # 확성기
    p.path('steel', [(0, .04, 4.52), (0, .14, 4.55)], .014, n=8)
    with p.at(0, .12, 4.56, pitch=-72, yaw=-35): p.lathe('steel', [(.045, -.12), (.050, -.05), (.052, 0), (.075, .10), (.135, .22), (.150, .235), (.145, .235), (.070, .12), (.001, .06)], n=n)
    # 등 받침 가로대와 등
    for z in (3.12, 2.46): p.path('steel', [(-.27, .03, z + .17), (-.18, .05, z + .20), (.18, .05, z + .20), (.27, .03, z + .17)], .019, n=n // 2, bend=.05); p.seg('steel', (-.27, .03, z), (.27, .03, z), .015, n=8); clamp(p, z, .0455, 'steel', .07); clamp(p, z + .20, .0455, 'steel', .05)
    for x, z, yaw, _t in LAMPS:
        with p.at(x, 0, z, yaw=yaw):
            with p.at(0, -.05, 0, pitch=90):
                p.lathe('dark', [(.092, -.07), (.112, -.045), (.112, .020), (.176, .020), (.180, .024), (.180, .030), (.176, .034), (.112, .036), (.106, .030)], n=n, cap1=False); p.lathe('glass', [(.106, .028), (.098, .046), (.070, .062), (.036, .070), (.001, .072)], n=n, cap0=False)
            if far: p.loft('dark', [oval((0, y, .004), X, Z, .122, .122, 12, 2) for y in (-.07, -.24)], caps=False)
            else:
                # 등 위를 감싸는 챙. 앞으로 갈수록 아래가 짧아진다.
                for r, side in ((.122, 1), (.118, -1)):
                    V, F, k = [], [], 24
                    for i in range(k + 1):
                        a = math.radians(-40 + 260 * i / k); L = .205 - .10 * max(0, -math.sin(a)) - .03 * abs(math.cos(a)); V += [(r * math.cos(a), -.080, r * math.sin(a)), (r * math.cos(a), -.080 - L, r * math.sin(a))]
                    for i in range(k): q = [2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2]; q = q if side > 0 else q[::-1]; F += [q[0], q[1], q[2], q[0], q[2], q[3]]
                    p.add('dark', V, F, [(0, 0)] * len(V), smooth=True)
    # 열차가 오는 쪽을 알리는 화살표 등
    def arrow(d, k):
        d.rectangle([0, 0, 260 * k, 110 * k], fill='#151716')
        for x, s in ((68, -1), (192, 1)): d.polygon([((x + s * 38) * k, 55 * k), ((x + s * 4) * k, 24 * k), ((x + s * 4) * k, 43 * k), ((x - s * 36) * k, 43 * k), ((x - s * 36) * k, 67 * k), ((x + s * 4) * k, 67 * k), ((x + s * 4) * k, 86 * k)], fill='#4d1512')
    writing(p, 'arrow', (260, 110), arrow, 1506, .04, .15); p.rbox('dark', -.20, .20, -.13, -.045, 2.72, 2.89, r=.012, seg=1); p.face('arrow', (-.185, -.1315, 2.735), X, Z, .37, .14, fit=True); p.box('dark', -.21, .21, -.21, -.045, 2.89, 2.897)
    # 안내판과 비상 단추, 흰 덧판
    def notice(d, k):
        d.rectangle([0, 0, 420 * k, 220 * k], fill='#d9d8cc'); word(d, k, '参道踏切', 210, 34, 34, '#2d3033', .6); d.line([(24 * k, 62 * k), (396 * k, 62 * k)], fill='#2d3033', width=2 * k)
        word(d, k, '異常のあるときは', 210, 92, 28, '#2d3033'); word(d, k, '下の押ボタンを押してください', 210, 132, 28, '#9d2a20', .4, wide=380); word(d, k, '汐見電鉄  朝霧駅', 210, 184, 25, '#2d3033')
    def button(d, k):
        d.rectangle([0, 0, 200 * k, 300 * k], fill='#d3d0c5'); d.rectangle([0, 0, 200 * k, 70 * k], fill='#a5291f'); word(d, k, '非常ボタン', 100, 36, 33, '#e9e4d6', .5, wide=184); d.ellipse([52 * k, 100 * k, 148 * k, 196 * k], fill='#2a2b2b'); d.ellipse([64 * k, 112 * k, 136 * k, 184 * k], fill='#a5231b'); word(d, k, '強く押す', 100, 232, 30, '#2d3033', .4); word(d, k, '列車が止まります', 100, 270, 21, '#2d3033', wide=180)
    def sheet(d, k):
        d.rectangle([0, 0, 200 * k, 300 * k], fill='#d6d4c9'); word(d, k, 'お願い', 100, 32, 30, '#2f5a43', .5)
        for i in range(9): d.line([(20 * k, (72 + i * 23) * k), ((180 - i * 37 % 50) * k, (72 + i * 23) * k)], fill='#7c7b74', width=3 * k)
    writing(p, 'notice', (420, 220), notice, 1507); writing(p, 'button', (200, 300), button, 1508); writing(p, 'sheet', (200, 300), sheet, 1509)
    p.box('edge', -.27, .27, -.066, -.060, 1.80, 2.08, mats={'-y': 'notice'}, fit=('-y',)); p.rbox('steel', -.12, .12, -.17, -.055, 1.38, 1.74, r=.012, seg=1, skip=('-y',)); p.face('button', (-.12, -.170, 1.38), X, Z, .24, .36, fit=True)
    p.box('edge', -.12, .12, -.064, -.058, .92, 1.28, mats={'-y': 'sheet'}, fit=('-y',))
    with p.at(0, -.170, 1.38 + .36 * (1 - 148 / 300), pitch=90): p.mat('push', '#8d1c15', .3); p.lathe('push', [(.040, 0), (.040, .010), (.030, .016), (.001, .018)], n=n)
    for z in (1.86, 2.02, 1.46, 1.66, 1.0, 1.2): clamp(p, z, .0455)
    # 이음 상자와 내려오는 전선관
    p.rbox('steel', -.11, .11, .055, .20, .55, .88, r=.01, seg=1); p.path('ink', [(.045, .055, .02), (.045, .062, .60)], .014, n=8); p.path('ink', [(-.03, .062, .86), (-.03, .062, 2.60), (-.10, .062, 2.95)], .012, n=6)


GATE = 4.95


@prop('avenue_gate_arm', '건널목 차단봉. 길이 4.95 m. 축이 원점, +x 로 뻗는다. 빨간 천 표지와 끝의 등, 뒤쪽 무게추')
def _(p, far):
    p.far = far; stripe_mats(p, 1511); n = 8 if far else 18; p.mat('red', '#ffffff', .5, tex=paint('#8a2a1e', 1514, 128, streak=.2, dirt=.2)); p.mat('white', '#ffffff', .5, tex=paint('#c9c7bd', 1515, 128, streak=.3, dirt=.3, edge=0)); p.mat('cloth', '#ffffff', .85, tex=weathered_red(), double=True)
    r = lambda x: .036 - .0035 * x; x, i = .10, 0; tones = ['white', 'ink', 'gold', 'ink', 'gold', 'ink', 'gold', 'ink', 'gold', 'ink', 'gold', 'red', 'gold', 'red', 'gold', 'red']
    while x < GATE - .01:
        t = min(x + .32, GATE)
        with p.at(pitch=0, yaw=0):
            p.seg(tones[i % len(tones)], (x, 0, 0), (t, 0, 0), (r(x) + r(t)) / 2, n=n, caps=t >= GATE)
        x = t; i += 1
    for xx in (.30, 1.75, 3.10): p.seg('zinc', (xx - .035, 0, 0), (xx + .035, 0, 0), r(xx) + .006, n=n)
    # 봉 가운데에 감아 늘어뜨린 빨간 천
    a, b, h = 2.55, 2.98, .36; k = 6 if far else 22; V = [[(a + (b - a) * j / k, .010 * math.sin(j * 1.1 + i * .5) * i / 5, -.02 - h * i / 5 + .012 * math.sin(j * .9)) for j in range(k + 1)] for i in range(6)]
    F = []; m = k + 1
    for i in range(5):
        for j in range(k): q = [i * m + j, i * m + j + 1, (i + 1) * m + j + 1, (i + 1) * m + j]; F += [q[0], q[2], q[1], q[0], q[3], q[2]]
    p.add('cloth', np.array(V).reshape(-1, 3), F, [(j / k, i / 5) for i in range(6) for j in range(m)], smooth=True); p.seg('red', (a, 0, 0), (b, 0, 0), .040, n=n)
    for xx in (a + .03, (a + b) / 2, b - .03): p.seg('zinc', (xx - .006, 0, 0), (xx + .006, 0, 0), .043, n=n)
    # 축 쪽 물림쇠와 무게추
    p.rbox('ink', -.16, .20, -.050, .050, -.055, .055, r=.012, seg=1); p.rbox('ink', -.62, -.30, -.075, .075, -.13, .13, r=.02, seg=1 if far else 2); p.bar('steel', (-.34, -.055, 0), (.10, -.055, 0), .010, .07); p.bar('steel', (-.34, .055, 0), (.10, .055, 0), .010, .07)
    if not far:
        for xx in (-.10, .0, .12):
            for s in (-1, 1): p.seg('zinc', (xx, s * .050, 0), (xx, s * .070, 0), .012, n=6)


def weathered_red():
    a = np.asarray(paint('#8a2a1e', 1516, 128, streak=.15, dirt=.15, edge=.15), float); y = np.arange(128); f = .86 + .14 * np.sin(np.arange(128) / 128 * 38 + 1)[None, :, None]; return Image.fromarray((a * f).clip(0, 255).astype(np.uint8))


@prop('avenue_gate_box', '차단기 기계 상자. 0.62×0.50 m, 축 높이 1.02 m. 노란 몸통과 검은 띠, 콘크리트 받침. 봉은 +x 쪽으로 내려온다. 앞이 -y')
def _(p, far):
    p.far = far; stripe_mats(p, 1521); s = 1 if far else 3; n = 12 if far else 28; footing(p, .62, .52, .16, 1524)
    def skin(d, k):
        d.rectangle([0, 0, 300 * k, 400 * k], fill=GOLD)
        for i in range(-3, 6): x = i * 110; d.polygon([(x * k, 400 * k), ((x + 55) * k, 400 * k), ((x + 175) * k, 280 * k), ((x + 120) * k, 280 * k)], fill=INK)
    writing(p, 'skin', (300, 400), skin, 1525, .12, .32, .16); p.rbox('gold', -.24, .24, -.17, .19, .16, 1.10, r=.03, seg=s, mats={'-y': 'skin', '+y': 'skin'})
    p.loft('gold', [oval((0, .01, z), X, Y, a, b, n, 5) for z, a, b in ((1.10, .245, .185), (1.125, .255, .195), (1.15, .25, .19), (1.20, .19, .14), (1.215, .10, .08))])
    # 축과 둥근 마개, 문, 경첩, 자물쇠
    with p.at(0, -.17, 1.02, pitch=90): p.lathe('ink', [(.115, 0), (.115, .03), (.095, .045), (.055, .050), (.055, .10), (.001, .102)], n=n)
    if not far:
        for a in range(6): t = a * math.pi / 3; p.seg('zinc', (.088 * math.cos(t), -.20, 1.02 + .088 * math.sin(t)), (.088 * math.cos(t), -.222, 1.02 + .088 * math.sin(t)), .009, n=6)
        for x0, x1, z0, z1 in ((-.20, .20, .26, .27), (-.20, .20, .82, .83), (-.20, -.19, .26, .83), (.19, .20, .26, .83)): p.box('ink', x0, x1, -.1735, -.165, z0, z1)
        for z in (.36, .72): p.seg('steel', (-.205, -.178, z - .035), (-.205, -.178, z + .035), .009, n=8)
        p.rbox('steel', .13, .165, -.190, -.17, .50, .60, r=.006, seg=1); p.box('ink', .141, .154, -.193, -.188, .52, .55)
    def tag(d, k): d.rectangle([0, 0, 200 * k, 110 * k], fill='#d5d2c5'); word(d, k, '参道 1号', 100, 34, 34, '#26282a', .5); word(d, k, '手をふれないでください', 100, 80, 20, '#9d2a20', wide=184)
    writing(p, 'tag', (200, 110), tag, 1526); p.face('tag', (-.10, -.1745, .64), X, Z, .20, .11, fit=True)
    p.path('ink', [(-.20, .12, .02), (-.29, .12, .10), (-.29, .10, .42), (-.24, .08, .46)], .022, n=8, bend=.08); p.rbox('gold', .24, .33, -.07, .09, .44, .74, r=.015, seg=1)


# ---------------------------------------------------------------- 선로 옆

@prop('avenue_rail_signal', '네 등짜리 철도 신호기. 높이 6.6 m. 녹슨 잿빛 기둥, 긴 챙, 위에서 둘째 붉은 등이 켜졌다. 앞이 -y')
def _(p, far):
    p.far = far; stripe_mats(p, 1531); n = 12 if far else 26; footing(p, .50, .50, .12, 1534); p.mat('mast', '#ffffff', .75, .1, tex=rusty_mast()); p.mat('back', '#ffffff', .6, tex=paint('#a9aaa2', 1536, 128, streak=.35, rust=.10, dirt=.2)); p.mat('red', '#d8231b', .3, emit='#d02018'); p.mat('off', '#23281f', .14)
    p.lathe('mast', [(.076, .10), (.074, 3.0), (.070, 5.62), (.074, 5.62), (.074, 5.68), (.03, 5.70)], n=n, cap0=False); p.lathe('steel', [(.14, .12), (.14, .135), (.080, .14), (.080, .30), (.076, .30)], n=n, cap0=False)
    y0 = -.24; top, bot = 6.47, 5.16; c = (top + bot) / 2; zs = [top - .20 - i * .305 for i in range(4)]
    p.loft('dark', [oval((0, y, c), X, Z, w, h, 16 if far else 44, 3.4) for y, w, h in ((y0 + .10, .185, .66), (y0 + .015, .20, .675), (y0, .19, .665))])
    p.loft('back', [oval((0, y, c), X, Z, w, h, 16 if far else 44, 3.0) for y, w, h in ((y0 + .10, .26, .74), (y0 + .108, .262, .742), (y0 + .114, .255, .735))]); p.rbox('back', -.13, .13, y0 + .11, y0 + .21, bot + .12, top - .12, r=.02, seg=1)
    if not far:
        for z in (bot + .30, c, top - .30): p.bar('steel', (-.24, y0 + .13, z), (.24, y0 + .13, z), .022, .035)
    for i, z in enumerate(zs):
        with p.at(0, y0, z, pitch=90): p.lathe('dark', [(.135, 0), (.135, .030), (.118, .034), (.112, .012)], n=n, cap0=False, cap1=False); p.lathe('red' if i == 1 else 'off', [(.113, .010), (.085, .022), (.045, .030), (.001, .033)], n=n, cap0=False)
        for r, sd in ((.134, 1), (.129, -1)):
            V, F, k = [], [], 8 if far else 26
            for q in range(k + 1): a = math.radians(-32 + 244 * q / k); L = .33 - .16 * max(0, -math.sin(a)) - .10 * (1 - abs(math.sin(a))); V += [(r * math.cos(a), y0 - .028, z + r * math.sin(a)), (r * math.cos(a), y0 - .028 - L, z + r * math.sin(a) - .035 * L / .33)]
            for q in range(k): t = [2 * q, 2 * q + 1, 2 * q + 3, 2 * q + 2]; t = t if sd > 0 else t[::-1]; F += [t[0], t[1], t[2], t[0], t[2], t[3]]
            p.add('dark', V, F, [(0, 0)] * len(V), smooth=True)
    # 기둥에서 앞으로 내민 팔과 갓 모양 이음쇠
    for z in (5.30, 6.10): p.bar('steel', (0, 0, min(z, 5.60)), (0, y0 + .12, z), .05, .05)
    p.loft('steel', [oval((0, y, z), X, (0, .4, .9), w, h, n, 2.4) for y, z, w, h in ((.05, 5.60, .07, .05), (.0, 5.74, .10, .07), (-.10, 5.92, .10, .08), (-.14, 6.0, .07, .05))])
    # 디딤쇠와 점검 받침
    for i in range(11): z = 1.0 + i * .38; s = 1 if i % 2 else -1; p.seg('steel', (s * .05, 0, z), (s * .235, 0, z), .010, n=6); (None if far else p.seg('steel', (s * .235, 0, z), (s * .235, 0, z + .035), .010, n=6))
    p.rbox('back', -.11, .11, .075, .21, 1.55, 1.95, r=.012, seg=1); p.path('ink', [(.03, .085, .10), (.03, .09, 1.60)], .015, n=6); p.path('ink', [(-.03, .09, 1.90), (-.03, .09, 5.0), (-.02, .02, 5.35), (0, y0 + .20, 5.5)], .012, n=6)
    def tag(d, k): d.rectangle([0, 0, 120 * k, 200 * k], fill='#d6d4c8'); word(d, k, '上', 60, 42, 52, '#25282a', .6); word(d, k, '出発', 60, 102, 40, '#25282a', .5); word(d, k, '2', 60, 160, 58, '#25282a', .6)
    writing(p, 'tag', (120, 200), tag, 1537); p.box('zinc', -.075, .075, -.086, -.080, 2.35, 2.60, mats={'-y': 'tag'}, fit=('-y',)); clamp(p, 2.42, .073); clamp(p, 2.53, .073)


def rusty_mast():
    a = np.asarray(paint('#77746b', 1535, 512, streak=.45, rust=.75, dirt=.4, edge=0), float); return Image.fromarray(a.clip(0, 255).astype(np.uint8))


@prop('avenue_rail_pole', '선로 옆 콘크리트 기둥. 높이 8.6 m. 회색 상자와 관, 감은 철사, 접속함. 앞이 -y')
def _(p, far):
    pole_mats(p, far); N = 14 if far else 28; r = lambda z: .155 - .0075 * z; p.mat('low', '#ffffff', .92, tex=concrete(384, 768, '#9a9587', 1541, True)); p.mat('shaft', '#ffffff', .92, tex=concrete(256, 1024, '#9a9587', 1542)); p.mat('box', '#ffffff', .55, tex=paint('#a7a89f', 1543, 256, streak=.4, rust=.18, dirt=.35)); p.mat('pvc', '#ffffff', .6, tex=paint('#b9b7ab', 1544, 128, streak=.5, dirt=.2, edge=0))
    p.lathe('low', [(r(z), z) for z in (-.4, 0, 1.5, 2.9)], n=N, cap0=False, cap1=False); p.lathe('shaft', [(r(z), z) for z in (2.9, 5.5, 8.55)] + [(r(8.6) - .015, 8.6)], n=N, cap0=False)
    for z in (1.15, 2.05, 2.2, 3.5, 4.6, 5.9, 6.3, 7.4, 8.1): clamp(p, z, r(z) + .002, 'zinc_paint', .035)
    if not far:
        for z in (2.86, 2.9, 2.95, 5.02, 5.06, 7.0, 7.05, 7.11): p.ring('zinc_paint', (0, 0, z), r(z) + .004, .0035, axis='z', n=24, m=4)
    p.rbox('box', -.15, .15, -r(1.5) - .17, -r(1.5) - .012, 1.30, 1.78, r=.012, seg=1 if far else 2); p.rbox('box', .12, .30, -.11, .07, 2.35, 2.72, r=.012, seg=1); p.rbox('box', .10, .30, -.10, .08, 6.05, 6.45, r=.02, seg=1); p.rbox('black', -.24, -.10, -.09, .06, 5.55, 5.85, r=.02, seg=1)
    if not far: p.box('zinc_paint', .09, .105, -r(1.5) - .184, -r(1.5) - .16, 1.50, 1.58); p.box('black', -.14, .14, -r(1.5) - .1715, -r(1.5) - .165, 1.735, 1.738)
    for a, q, lo, hi in ((-.5, .020, -.05, 6.1), (-.05, .026, -.05, 2.4), (3.6, .018, -.05, 5.6), (1.9, .030, -.05, 7.9)): c, s = math.cos(a), math.sin(a); p.path('pvc', [(c * (r(z) + q), s * (r(z) + q), z) for z in (lo, (lo + hi) / 2, hi)], q, n=6 if far else 12, bend=.02)
    p.path('pvc', [(0, -r(1) - .05, -.05), (0, -r(1) - .05, 1.32)], .022, n=8)
    p.rbox('zinc_paint', -.03, .03, -.17, .10, 7.0, 7.05, r=.005, seg=1)


def cabinet(p, far, W, D, H, doors, seed, tone):
    p.far = far; stripe_mats(p, seed); footing(p, W + .16, D + .16, .18, seed + 3, -.95); s = 1 if far else 2; p.mat('shell', '#ffffff', .5, .05, tex=paint(tone, seed + 4, 512, streak=.45, rust=.05, dirt=.55, edge=.06, fade=.10)); p.mat('door', '#ffffff', .5, .05, tex=paint(tone, seed + 5, 512, streak=.38, rust=.03, dirt=.45, edge=.14, fade=.10)); f = -D / 2
    p.rbox('shell', -W / 2, W / 2, f, D / 2, .18, .18 + H, r=.012, seg=s)
    top = .18 + H; V = [(-W / 2 - .05, f - .06, top), (W / 2 + .05, f - .06, top), (W / 2 + .05, D / 2 + .04, top), (-W / 2 - .05, D / 2 + .04, top)]; up = [(x, y, z + (.045 if y < 0 else .020)) for x, y, z in V]; q = V + up; F = [0, 2, 1, 0, 3, 2, 4, 5, 6, 4, 6, 7]
    for i in range(4): j = (i + 1) % 4; F += [i, j, 4 + j, i, 4 + j, 4 + i]
    p.add('shell', q, F, [(0, 0), (1, 0), (1, 1), (0, 1)] * 2)
    w = (W - .06) / doors
    for i in range(doors):
        a = -W / 2 + .03 + i * w; p.rbox('door', a + .004, a + w - .004, f - .018, f, .215, top - .03, r=.006, seg=1, skip=('+y',)); m = 1 if i % 2 == 0 and doors > 1 else -1; hx = a + (w - .07 if m > 0 else .07)
        if far: continue
        for z in (.30, .18 + H * .5, top - .14): x = a + (.012 if m > 0 else w - .012); p.seg('zinc', (x, f - .022, z - .04), (x, f - .022, z + .04), .008, n=8)
        z = .18 + H * .52; p.rbox('zinc', hx - .018, hx + .018, f - .030, f - .015, z - .075, z + .075, r=.006, seg=1); p.rbox('dark', hx - .009, hx + .009, f - .052, f - .028, z - .05, z + .02, r=.005, seg=1)
        for t in (.30, top - .22):
            for k in range(6): zz = t + .02 * k; p.box('dark', a + w * .5 - .10, a + w * .5 + .10, f - .0195, f - .017, zz, zz + .006); p.bar('door', (a + w * .5 - .105, f - .024, zz + .010), (a + w * .5 + .105, f - .024, zz + .010), .012, .004)
    if not far:
        for s_ in (-1, 1):
            for x in (-.6, .6): p.ring('zinc', (x * W / 2, s_ * D * .3, top + .052), .018, .005, axis='x', n=12, m=5)
    return top


def warn_label(d, k):
    d.rectangle([0, 0, 200 * k, 130 * k], fill='#c79a22'); d.polygon([(38 * k, 100 * k), (72 * k, 36 * k), (106 * k, 100 * k)], outline='#20201f', width=5 * k); d.line([(75 * k, 52 * k), (67 * k, 74 * k), (77 * k, 74 * k), (69 * k, 93 * k)], fill='#20201f', width=5 * k); word(d, k, '高圧', 150, 50, 36, '#20201f', .5); word(d, k, '危険', 150, 92, 36, '#a5231b', .6)


@prop('avenue_relay_box', '선로 옆 잿빛 제어함. 0.84×0.52 m, 높이 1.42 m. 문 둘, 콘크리트 받침. 앞이 -y')
def _(p, far):
    cabinet(p, far, .84, .50, 1.18, 2, 1551, '#9ea29f'); writing(p, 'warn', (200, 130), warn_label, 1557); p.face('warn', (.12, -.2695, .98), X, Z, .19, .124, fit=True); p.rbox('shell', -.56, -.42, -.12, .12, .55, 1.0, r=.012, seg=1); p.path('ink', [(-.49, 0, -.02), (-.49, 0, .56)], .024, n=8)
    def tag(d, k): d.rectangle([0, 0, 220 * k, 80 * k], fill='#d6d4c9'); word(d, k, '参道踏切 制御', 110, 40, 28, '#26282a', .4, wide=200)
    writing(p, 'tag', (220, 80), tag, 1558); p.face('tag', (-.32, -.2695, .96), X, Z, .22, .08, fit=True)


@prop('avenue_relay_tall', '선로 옆 흰 기기함. 1.30×0.72 m, 높이 2.05 m. 문 둘. 앞이 -y')
def _(p, far):
    cabinet(p, far, 1.30, .70, 1.80, 2, 1561, '#c3c3ba'); writing(p, 'warn', (200, 130), warn_label, 1567); p.face('warn', (.20, -.3695, 1.45), X, Z, .24, .156, fit=True)
    for x in (.0,): p.path('ink', [(.45, .38, -.02), (.45, .38, .55)], .03, n=8); p.path('ink', [(.33, .38, -.02), (.33, .38, .55)], .03, n=8)


@prop('avenue_mark_post', '선로 옆의 노랑 검정 짧은 표지봉. 높이 0.95 m')
def _(p, far):
    p.far = far; stripe_mats(p, 1571); n = 10 if far else 22; p.lathe('gold', [(.058, -.20), (.058, .18)], n=n, cap0=False, cap1=False); banded(p, .058, .18, .92, .185, n, 1); p.lathe('gold', [(.058, .92), (.052, .945), (.030, .955), (.001, .957)], n=n, cap0=False)


@prop('avenue_danger_board', '울타리에 묶은 주황 경고판 「危険」. 0.62×0.80 m. 판 뒤 가운데가 원점, 앞이 -y')
def _(p, far):
    def art(d, k):
        d.rectangle([0, 0, 310 * k, 400 * k], fill='#b5651a'); word(d, k, '危 険', 155, 78, 92, '#5c1d10', 1.4, wide=270); word(d, k, '線路に入らないで', 155, 160, 32, '#2a211b', .4, wide=280); word(d, k, 'ください', 155, 200, 32, '#2a211b', .4)
        for i in range(-3, 6): x = i * 70; d.polygon([(x * k, 384 * k), ((x + 35) * k, 384 * k), ((x + 145) * k, 256 * k), ((x + 110) * k, 256 * k)], fill='#8b2417')
        d.rectangle([0, 0, 310 * k, 15 * k], fill='#b5651a'); d.rectangle([0, 384 * k, 310 * k, 400 * k], fill='#b5651a'); d.rectangle([4 * k, 4 * k, 306 * k, 396 * k], outline='#7a4a1c', width=2 * k)
    writing(p, 'art', (310, 400), art, 1581, .14, .28, .14); p.mat('back', '#ffffff', .6, .2, tex=paint('#8d8f8b', 1582, 128, streak=.4, rust=.3)); p.mat('wire', '#4d4a45', .6, .4)
    p.box('back', -.31, .31, -.012, -.007, -.40, .40, mats={'-y': 'art'}, fit=('-y',))
    if not far:
        for x in (-.25, .25):
            for z in (-.33, .33): p.ring('wire', (x, .012, z), .026, .0022, axis='x', n=14, m=4); p.seg('wire', (x - .008, -.016, z + .01), (x + .012, -.016, z - .012), .0022, n=4)


@prop('avenue_blank_board', '울타리에 묶은 흰 판. 0.52×0.58 m. 글은 비바람에 지워졌다. 판 뒤 가운데가 원점, 앞이 -y')
def _(p, far):
    a = np.asarray(paint('#bdbdb4', 1585, 256, streak=.45, rust=.30, dirt=.45, edge=.12), float); im = Image.fromarray(a.astype(np.uint8)); d = ImageDraw.Draw(im, 'RGBA')
    for i in range(6): d.line([(30, 50 + i * 28), (226 - i * 23 % 60, 50 + i * 28)], fill=(90, 100, 110, 38), width=5)
    p.mat('art', '#ffffff', .6, tex=im); p.mat('wire', '#4d4a45', .6, .4); p.box('art', -.26, .26, -.012, -.007, -.29, .29, fit=('-y', '+y'))
    if not far:
        for x in (-.21, .21):
            for z in (-.23, .23): p.ring('wire', (x, .012, z), .026, .0022, axis='x', n=14, m=4)


@prop('avenue_notice_post', '선로 옆의 흰 안내 기둥. 높이 2.75 m. 비상 단추가 있는 쪽을 빨간 화살표로 가리킨다. 앞이 -y')
def _(p, far):
    p.far = far; stripe_mats(p, 1591); n = 10 if far else 22; p.mat('white', '#ffffff', .5, tex=paint('#b4b3aa', 1594, 256, streak=.4, rust=.12, dirt=.5, edge=0)); footing(p, .30, .30, .05, 1595); p.lathe('white', [(.034, .05), (.034, 2.73), (.026, 2.75)], n=n, cap0=False)
    def art(d, k):
        d.rectangle([0, 0, 260 * k, 300 * k], fill='#d2d2c8'); word(d, k, '踏切非常', 130, 48, 50, '#28456a', .6); word(d, k, 'ボタン', 130, 108, 50, '#28456a', .6); word(d, k, 'この先 10m', 130, 168, 34, '#2b2e30', .3)
        d.polygon([(214 * k, 232 * k), (160 * k, 200 * k), (160 * k, 220 * k), (48 * k, 220 * k), (48 * k, 244 * k), (160 * k, 244 * k), (160 * k, 264 * k)], fill='#a82a1f')
    writing(p, 'art', (260, 300), art, 1596); p.box('white', -.24, .24, -.046, -.040, 2.12, 2.68, mats={'-y': 'art'}, fit=('-y',))
    for z in (2.24, 2.56): clamp(p, z, .034); p.bar('zinc', (-.16, -.038, z), (.16, -.038, z), .006, .03)


@prop('avenue_km_post', '선로 옆의 작은 거리표. 흰 기둥과 숫자. 높이 1.15 m. 앞이 -y')
def _(p, far):
    p.mat('white', '#ffffff', .7, tex=paint('#bebcb1', 1601, 256, streak=.35, dirt=.7, edge=.12)); p.rbox('white', -.075, .075, -.075, .075, -.15, 1.15, r=.012, seg=1)
    def art(d, k): word(d, k, '12', 60, 62, 62, '#26282a', .5); d.line([(24 * k, 104 * k), (96 * k, 104 * k)], fill='#26282a', width=5 * k); word(d, k, '4', 60, 150, 62, '#26282a', .5)
    im = supersample((120, 200), lambda d, k: (d.rectangle([0, 0, 120 * k, 200 * k], fill='#bebcb1'), art(d, k)), 2); p.mat('art', '#ffffff', .7, tex=wear(im, 1602, .1, .25)); p.face('art', (-.066, -.0757, .86), X, Z, .132, .22, fit=True); p.face('art', (.0757, -.066, .86), Y, Z, .132, .22, fit=True)


@prop('avenue_ohl_dress', '전차선 기둥에 두르는 것: 갈색 띠, 조임쇠, 번호판, 흰 애자와 늘어진 전선. 지름 0.36 m 기둥에 겹친다. 앞이 -y')
def _(p, far):
    pole_mats(p, far); p.N = 16 if far else 32; R = .198; p.mat('rust', '#ffffff', .7, tex=paint('#8a4a26', 1611, 128, streak=.3, rust=.4, dirt=.2, edge=0)); p.mat('lead', '#232526', .6)
    for z, h in ((3.95, .30), (6.9, .10)): p.lathe('rust', [(R + .002, z), (R + .007, z), (R + .007, z + h), (R + .002, z + h)], n=p.N, cap0=False, cap1=False)
    for z in (2.2, 4.7, 5.55, 6.35, 7.1): p.lathe('zinc_paint', [(R, z), (R + .008, z), (R + .008, z + .05), (R, z + .05)], n=p.N, cap0=False, cap1=False)
    for z, s in ((6.35, 1), (5.55, 1), (5.55, -1), (4.7, 1)):
        p.bar('zinc_paint', (s * R, -.03, z + .03), (s * (R + .32), -.03, z + .03), .045, .045); insulator(p, s * (R + .27), -.03, z + .055, True)
        if not far: p.path('lead', [(s * (R + .27), -.03, z + .22), (s * (R + .40), -.05, z + .05), (s * (R + .22), -.07, z - .22), (s * (R + .01), -.05, z - .30)], .008, n=5, bend=.14)
    p.path('lead', [(.05, -R - .012, 1.5), (.05, -R - .012, 6.3)], .012, n=6)
    def tag(d, k): d.rectangle([0, 0, 120 * k, 260 * k], fill='#d3d1c5'); word(d, k, '参', 60, 44, 54, '#26323f', .5); word(d, k, '道', 60, 106, 54, '#26323f', .5); word(d, k, '7', 60, 190, 90, '#26323f', .6)
    writing(p, 'tag', (120, 260), tag, 1612); p.box('zinc_paint', -.075, .075, -R - .012, -R - .006, 2.35, 2.68, mats={'-y': 'tag'}, fit=('-y',))


# ---------------------------------------------------------------- 큰 전봇대

BIG = 12.2
def big_r(z): return .205 - .0062 * z


@prop('avenue_wire_pole', '샛길 모퉁이의 큰 전봇대. 높이 12.2 m. 은빛과 갈색 띠, 회색 상자 둘, 변압기 둘, 완금 다섯 줄, 엉킨 통신선과 감아 건 고리, 주차 금지 표지. 완금이 x, 차도 쪽이 -y')
def _(p, far):
    pole_mats(p, far); N = p.N = 16 if far else 36; r = big_r; p.mat('low', '#ffffff', .92, tex=concrete(512, 768, '#8f8a7e', 1621, True)); p.mat('shaft', '#ffffff', .92, tex=concrete(384, 1024, '#8f8a7e', 1622)); p.mat('lead', '#1c1e1f', .6); p.mat('can', '#ffffff', .5, .1, tex=paint('#8f9695', 1623, 256, rust=.25, streak=.5, dirt=.2, edge=.05))
    p.mat('silver', '#ffffff', .45, .35, tex=paint('#a2a6a5', 1624, 256, streak=.35, dirt=.3, edge=0)); p.mat('brown', '#ffffff', .85, tex=paint('#6f4e39', 1625, 256, streak=.4, dirt=.4, edge=0)); p.mat('box', '#ffffff', .55, tex=paint('#8e8d85', 1626, 256, streak=.35, rust=.10, dirt=.3)); p.mat('pvc', '#ffffff', .6, tex=paint('#a19e92', 1627, 128, streak=.5, dirt=.3, edge=0)); p.mat('tie', '#8a6d3d', .8)
    p.lathe('low', [(r(z), z) for z in (-.6, 0, 1.6, 3.2)], n=N, cap0=False, cap1=False); p.lathe('shaft', [(r(z), z) for z in (3.2, 6, 9, BIG - .02)] + [(r(BIG) - .015, BIG)], n=N, cap0=False)
    sleeve = lambda m, a, b, o=.006: p.lathe(m, [(r(a), a), (r(a) + o, a), (r(b) + o, b), (r(b), b)], n=N, cap0=False, cap1=False)
    sleeve('silver', .35, 1.72); sleeve('brown', 1.72, 2.02, .005); sleeve('silver', 2.02, 3.55); sleeve('brown', 3.78, 4.02, .005)
    ties = [.42, 1.05, 1.68, 2.08, 2.7, 3.2, 3.5] + list(np.arange(3.7, 6.6, .19))
    for z in (ties[::3] if far else ties): p.ring('zinc_paint', (0, 0, z), r(z) + .008, .0045, axis='z', n=N, m=4)
    # 디딤못
    for i, z in enumerate(np.arange(2.3, 11.4, .45)):
        a = .5 if i % 2 else math.pi + .5; c, s = math.cos(a), math.sin(a); p.seg('zinc_paint', (c * (r(z) - .02), s * (r(z) - .02), z), (c * (r(z) + .16), s * (r(z) + .16), z), .010, n=4 if far else 8)
    # 고압 완금 셋과 저압 완금 둘. 완금은 로컬 x
    def cross(z, a, b, y, big, xs, w=.075):
        p.rbox('zinc_paint', a, b, y - w / 2, y + w / 2, z - w / 2, z + w / 2, r=.006, seg=1); half = min(abs(a), b, .8)
        for s in (-1, 1): p.bar('zinc_paint', (s * half * .8, y, z - .03), (s * r(z) * .6, y * .4, z - half * .62), .006, .034)
        clamp(p, z, r(z) + .002, 'zinc_paint', .05); clamp(p, z - half * .62, r(z), 'zinc_paint', .04)
        for x in xs: insulator(p, x, y, z + w / 2, big)
    cross(11.75, -1.0, 1.0, -.22, True, (-.90, -.45, .90)); cross(11.05, -.95, .95, -.22, True, (-.85, .40, .85)); cross(10.3, -1.25, .55, .22, True, (-1.15, -.70, .42)); cross(9.35, -.85, .85, -.23, False, (-.76, -.40, .40, .76), .06); cross(7.35, -1.05, 1.05, -.24, False, (-.95, -.6, .6, .95), .06)
    # 끌어당긴 애자 줄과 고리 모양 인하선
    for x, z in ((-.90, 11.66), (-.45, 11.66), (.90, 11.66), (-.85, 10.96), (.40, 10.96), (.85, 10.96)):
        for s in (-1, 1):
            if far: p.seg('china', (x, -.22 + s * .06, z), (x, -.22 + s * .36, z - .02), .035, n=6); continue
            with p.at(x, -.22 + s * .05, z, pitch=-90 * s): p.lathe('china', [(.012, 0), (.014, .03)] + sum(([(.018, .04 + i * .062), (.052, .052 + i * .062), (.050, .062 + i * .062), (.020, .078 + i * .062)] for i in range(4)), []) + [(.012, .30), (.012, .36)], n=16)
        p.path('lead', [(x, -.60, z - .02), (x + .03, -.46, z - .30), (x + .03, .02, z - .34), (x, .16, z - .02)], .009, n=5, bend=.16)
    # 변압기 둘: 큰 것은 샛길 쪽(-x), 작은 것은 +x
    for s, z, R, H in ((-1, 8.05, .255, .80), (1, 8.15, .20, .62)):
        cx = s * (r(8) + R + .10)
        for zz in (z + .10, z + H - .16): p.bar('zinc_paint', (0, 0, zz), (cx, 0, zz), .07, .06); clamp(p, zz, r(zz) + .002, 'zinc_paint', .07)
        with p.at(cx, 0, z):
            p.lathe('can', [(R * .92, -.02), (R, 0), (R, H - .06), (R * 1.05, H - .055), (R * 1.05, H - .015), (R * .96, H), (R * .5, H + .05), (.004, H + .06)], n=14 if far else 32)
            for k in range(0 if far else 11):
                with p.at(yaw=(k - 5) * 15 + (90 if s > 0 else -90)): p.box('can', -.004, .004, -R - .05, -R + .01, .10, H - .16)
            for x in (-.09, .09): p.lathe_at('china', x, -.05, H, [(.026, 0), (.040, .02), (.026, .035), (.038, .055), (.024, .07), (.018, .11)], 8 if far else 14); p.path('lead', [(x, -.05, H + .10), (x, -.08, H + .34), (x * .5 - cx + s * .55, -.24, 9.05 - z), (x * .5 - cx + s * .55, -.24, 9.36 - z)], .010, n=5, bend=.12)
    # 차단 개폐기(위 완금에 매달린 통 셋)
    for x in (-.25, .20, .62):
        p.rbox('china', x - .05, x + .05, -.40, -.28, 10.42, 10.76, r=.02, seg=1 if far else 3); p.path('lead', [(x, -.34, 10.76), (x, -.34, 10.95), (x + .1, -.24, 11.06)], .009, n=5, bend=.06); p.path('lead', [(x, -.34, 10.42), (x, -.36, 10.1), (x * .4 - .3, -.15, 9.3), (-.42, -.05, 9.0)], .009, n=5, bend=.2)
    # 통신선과 상자는 큰길을 따라 늘어선다. 완금과 직각이다.
    with p.at(yaw=90):
        # 회색 상자 둘. 기둥 양옆에 달리고 아래로 짧은 단자가 나온다.
        for s, w in ((-1, .46), (1, .40)):
            x0, x1 = sorted((s * (r(5) + .02), s * (r(5) + .02 + w))); p.rbox('box', x0, x1, -.13, .13, 4.62, 5.08, r=.012, seg=1 if far else 2); p.rbox('box', x0 - .015, x1 + .015, -.145, .145, 5.06, 5.11, r=.01, seg=1)
            for k in range(4): x = x0 + (x1 - x0) * (k + .7) / 4.4; p.seg('lead', (x, 0, 4.50), (x, 0, 4.63), .014, n=6)
            p.path('lead', [(s * (r(5) + w), 0, 5.02), (s * (r(5) + w + .16), 0, 4.95), (s * (r(5) + w + .12), 0, 4.35), (s * (r(5) + .05), 0, 4.05)], .010, n=6, bend=.16)
        for z in (4.72, 4.98): p.bar('zinc_paint', (-r(5) - .06, .0, z), (r(5) + .06, .0, z), .04, .05); clamp(p, z, r(z) + .002, 'zinc_paint', .05)
        # 통신선 다발: 걸이 셋, 묶음, 엉킨 선, 접속함, 감아 건 고리
        rng = np.random.default_rng(1628)
        for z in (5.75, 6.15, 6.6): clamp(p, z, r(z) + .002, 'zinc_paint', .05); p.bar('zinc_paint', (-.30, -r(z) - .02, z), (.30, -r(z) - .02, z), .03, .03)
        for i in range(6 if far else 26):
            # 양 끝은 걸이 줄 위에 있고 가운데가 처진다.
            a, b = (np.array((x, -r(6) - .05 + rng.uniform(-.05, .05), rng.choice([5.75, 6.15, 6.6]) + rng.uniform(-.03, .03))) for x in (rng.uniform(-.75, -.05), rng.uniform(.0, .75))); m = (a + b) / 2 + (rng.normal(0, .12), rng.normal(-.06, .05), -rng.uniform(.08, .30)); p.path('lead', [a, (a * 2 + m) / 3 - (0, 0, .05), m, (b * 2 + m) / 3 - (0, 0, .05), b], rng.choice([.005, .007, .010]), n=4 if far else 5, bend=.16)
        for z in (5.75, 6.15, 6.6): p.path('lead', [(-.95, -r(6) - .06, z + .03), (0, -r(6) - .05, z - .015), (.95, -r(6) - .06, z + .03)], .012, n=5, bend=.3)
        for z, y, x0, x1, q in ((6.42, -.30, -1.35, -.45, .062), (6.05, -.27, .50, 1.35, .055), (6.72, .24, -.95, -.20, .050)):
            p.loft('lead', [oval((x, y, z), Y, Z, k, k, 10 if far else 20, 2.2) for x, k in ((x0, q * .35), (x0 + .05, q * .55), (x0 + .09, q), (x1 - .09, q), (x1 - .05, q * .55), (x1, q * .35))]); p.path('lead', [(x0, y, z), (x0 - .35, y, z + .10)], .013, n=6); p.path('lead', [(x1, y, z), (x1 + .30, y, z + .09)], .013, n=6)
            for x in (x0 + .18, x1 - .18): p.path('zinc_paint', [(x, y, z + q), (x, y, z + q + .07)], .005, n=5)
        for k in range(3 if far else 7):
            R = .33 + rng.uniform(-.035, .035); c = np.array((.46 + rng.uniform(-.02, .02), -.16 + rng.uniform(-.03, .03), 5.86 + rng.uniform(-.03, .03))); t = [c + R * np.array((math.cos(a), .10 * math.sin(a * 2 + k), math.sin(a) * 1.05)) for a in np.linspace(0, 6.28319, 14 if far else 40)]; p.path('lead', t, .009, n=5, bend=.01, steps=2)
        for a in (2.4, .7, 4.7): p.ring('tie', (.46 + .33 * math.cos(a), -.16, 5.86 + .345 * math.sin(a)), .030, .006, axis='y', n=10, m=4)
    for z in (6.32, 6.36, 6.41): p.ring('tie', (0, 0, z), r(z) + .014, .010, axis='z', n=N, m=5)
    # 타고 내려오는 관: 흰 관 하나와 잿빛 관 셋
    for a, q, hi, m in ((1.2, .038, 7.9, 'pvc'), (1.62, .026, 5.6, 'pvc'), (1.95, .022, 6.2, 'lead'), (2.75, .030, 4.5, 'pvc')): c, s = math.cos(a), math.sin(a); p.path(m, [(c * (r(z) + q + .006), s * (r(z) + q + .006), z) for z in (-.05, hi / 2, hi)], q, n=6 if far else 12, bend=.02)
    # 주차 금지 둥근 표지. 차도로 들어오는 쪽(+x)을 본다.
    def park(d, k): d.ellipse([2 * k, 2 * k, 254 * k, 254 * k], fill='#a9281f'); d.ellipse([28 * k, 28 * k, 228 * k, 228 * k], fill='#2a4f8c'); d.line([(56 * k, 56 * k), (200 * k, 200 * k)], fill='#a9281f', width=26 * k)
    writing(p, 'park', (256, 256), park, 1629, .12, .18); z = 3.05
    with p.at(.0, -r(z) - .30, z, yaw=62):
        with p.at(pitch=90): p.lathe('zinc_paint', [(.30, -.005), (.302, 0), (.300, .004)], n=N, cap_mat='zinc_paint', cap1=False); p.disc('park', 0, 0, .0045, .298, n=N)
    for zz in (z - .14, z + .14): p.bar('zinc_paint', (0, -r(zz), zz), (0, -r(z) - .30, zz), .03, .03); clamp(p, zz, r(zz) + .008, 'zinc_paint', .04)
    def tag(d, k): d.rectangle([0, 0, 128 * k, 288 * k], fill='#d3d2c5'); word(d, k, '汐', 64, 44, 52, '#25364c', .4); word(d, k, '見', 64, 100, 52, '#25364c', .4); word(d, k, '幹', 64, 156, 52, '#25364c', .4); word(d, k, '27', 64, 232, 72, '#25364c', .5)
    writing(p, 'tag', (128, 288), tag, 1630); V, UV = [], []
    for i in range(7): t = -.36 + .72 * i / 6 + .5; V += [((r(2.3) + .012) * math.sin(t), -(r(2.3) + .012) * math.cos(t), 2.12 + j * .30) for j in (0, 1)]; UV += [(i / 6, 1), (i / 6, 0)]
    p.add('tag', V, sum(([2 * i, 2 * i + 2, 2 * i + 3, 2 * i, 2 * i + 3, 2 * i + 1] for i in range(6)), []), UV, smooth=True)


# ---------------------------------------------------------------- 보도

@prop('avenue_no_entry', '빨간 기둥의 진입 금지 표지. 높이 4.3 m, 판 지름 0.60 m. 앞이 -y')
def _(p, far):
    p.far = far; n = 12 if far else 30; p.mat('red', '#ffffff', .5, tex=paint('#702622', 1641, 512, streak=.35, rust=.10, dirt=.55, edge=0, fade=.12)); p.mat('back', '#ffffff', .5, .2, tex=paint('#8f9492', 1642, 128, streak=.3)); p.mat('zinc', '#7d8180', .5, .4); p.mat('dark', '#202222', .6); p.mat('steel', '#7d8180', .5, .4)
    p.lathe('red', [(.115, .0), (.115, .012), (.060, .016), (.052, .03), (.052, 1.55), (.058, 1.555), (.058, 1.60), (.045, 1.62), (.045, 2.85), (.050, 2.855), (.050, 2.90), (.036, 2.92), (.036, 4.16), (.030, 4.22), (.010, 4.30), (.001, 4.30)], n=n, cap0=False)
    if not far:
        for a in range(4): p.cyl('zinc', .090 * math.cos(a * 1.571 + .785), .090 * math.sin(a * 1.571 + .785), .012, .032, .010, n=6)
    def art(d, k): d.ellipse([2 * k, 2 * k, 254 * k, 254 * k], fill='#d6d5cd'); d.ellipse([8 * k, 8 * k, 248 * k, 248 * k], fill='#a3261e'); d.rectangle([40 * k, 106 * k, 216 * k, 150 * k], fill='#d9d8d0')
    writing(p, 'art', (256, 256), art, 1643, .10, .16)
    with p.at(0, -.052, 3.78, pitch=90): p.lathe('back', [(.292, -.012), (.302, -.010), (.302, .002), (.299, .003)], n=n if far else 48, cap1=False); p.disc('art', 0, 0, .003, .299, n=n if far else 48)
    for z in (3.62, 3.94): clamp(p, z, .036); p.bar('zinc', (-.20, -.040, z), (.20, -.040, z), .010, .03)
    p.rbox('dark', .05, .13, -.05, .05, 4.02, 4.16, r=.012, seg=1); p.seg('dark', (.03, 0, 4.09), (.06, 0, 4.09), .012, n=6)


@prop('avenue_guard', '보도 가의 흰 관 난간 한 틀. 길이 2.40 m(로컬 x, 가운데가 원점), 높이 0.84 m. 네모 머리 기둥 둘과 관 세 줄')
def _(p, far):
    p.far = far; n = 8 if far else 18; p.mat('white', '#ffffff', .45, tex=paint('#a9aaa5', 1651, 512, streak=.30, rust=.05, dirt=.55, edge=0, fade=.10)); p.mat('rust', '#5a3a28', .8); p.mat('zinc', '#77797a', .5, .4); p.mat('red', '#7e2019', .35)
    for s in (-1, 1):
        x = s * 1.08; p.loft('white', [oval((x, .0, z), X, Y, a, a, 12 if far else 28, 7) for z, a in ((-.12, .058), (.76, .058), (.765, .066), (.815, .066), (.835, .055), (.842, .02))]); p.lathe_at('rust', x, 0, 0, [(.085, 0), (.080, .008), (.060, .012)], n)
        for z in (.30, .50, .70):
            p.seg('white', (x - .022, -.085, z), (x + .022, -.085, z), .034, n=n)
            if not far: p.ring('zinc', (x, -.072, z), .037, .004, axis='x', n=18, m=5); p.seg('rust', (x, .055, z), (x, .072, z), .011, n=6)
        p.box('red', x - .022, x + .022, -.0675, -.058, .775, .805)
    for z in (.30, .50, .70):
        p.seg('white', (-1.20, -.085, z), (1.20, -.085, z), .0243, n=n, caps=False)
        for s in (-1, 1): p.seg('white', (s * 1.20, -.085, z), (s * 1.215, -.085, z), .027, n=n)


FOODS = [('いりこラーメン', '#b9532a'), ('鯛めし', '#c78b3e'), ('ぎょうざ', '#c9a75c'), ('牛すじ煮込み', '#7d3a22'), ('じゃこ天', '#a8662e'), ('レモンケーキ', '#cbab3a'), ('海鮮チヂミ', '#b4713a'), ('カレー', '#8f5520'), ('えび焼売', '#c98f6a'), ('たこめし', '#a36a48')]


@prop('avenue_frozen_vending', '흰 냉동식품 자판기 「潮のごちそう」. 폭 1.04 m, 깊이 0.86 m, 높이 1.86 m. 검은 틀 창 안에 음식 사진 열. 앞이 -y')
def _(p, far):
    p.far = far; W, D, H = 1.04, .84, 1.86; f = -D / 2; s = 1 if far else 3; p.mat('shell', '#ffffff', .4, tex=paint('#bcbdb8', 1661, 512, streak=.25, dirt=.45, edge=.05, fade=.05)); p.mat('dark', '#17191a', .5); p.mat('steel', '#8b8f8e', .35, .45); p.mat('rubber', '#202121', .8)
    p.rbox('shell', -W / 2, W / 2, f + .07, D / 2, .07, H, r=.014, seg=s); p.rbox('shell', -W / 2, W / 2, f + .046, f + .064, .09, H, r=.006, seg=1); p.box('rubber', -W / 2 + .02, W / 2 - .02, f + .05, D / 2 - .03, 0, .09); p.box('rubber', -W / 2 + .008, W / 2 - .008, f + .062, f + .072, .10, H - .01)
    x0, x1, z0, z1 = -.44, .25, .74, 1.72
    def art(d, k):
        rng = np.random.default_rng(1662); d.rectangle([0, 0, 700 * k, 1000 * k], fill='#101213')
        for i in range(12):
            c, r = i % 3, i // 3; x, y = 14 + c * 228, 12 + r * 247
            if i == 11: d.rectangle([x * k, y * k, (x + 216) * k, (y + 235) * k], fill='#1b1e1f'); word(d, k, '潮の', x + 108, y + 70, 46, '#d8d5c8', 1, True); word(d, k, 'ごちそう', x + 108, y + 134, 46, '#d8d5c8', 1, True); word(d, k, '冷凍', x + 108, y + 196, 28, '#7fa7bd'); continue
            name, tone = FOODS[i % 10] if i < 10 else ('近日入荷', '#77776f'); d.rectangle([x * k, y * k, (x + 216) * k, (y + 235) * k], fill='#cfc9b8'); d.rectangle([x * k, y * k, (x + 216) * k, (y + 166) * k], fill=['#6d5a48', '#8b8069', '#57534c'][i % 3]); d.ellipse([(x + 26) * k, (y + 18) * k, (x + 190) * k, (y + 156) * k], fill='#e0dccf'); d.ellipse([(x + 40) * k, (y + 30) * k, (x + 176) * k, (y + 144) * k], fill=tone)
            base = np.array([int(tone[j:j + 2], 16) for j in (1, 3, 5)], float)
            for _ in range(26):
                a, q = rng.uniform(0, 6.28), 58 * math.sqrt(rng.random()); cx, cy = x + 108 + q * math.cos(a), y + 87 + q * .82 * math.sin(a); e, g = rng.uniform(6, 18), rng.uniform(4, 12); col = base * rng.uniform(.6, 1.45) if rng.random() < .8 else np.array(((90, 120, 60), (220, 205, 160), (170, 60, 40))[rng.integers(3)]); d.ellipse([(cx - e) * k, (cy - g) * k, (cx + e) * k, (cy + g) * k], fill=tuple(int(v) for v in col.clip(0, 240)))
            word(d, k, name, x + 108, y + 184, 27, '#2a2320', .5, wide=204); word(d, k, '¥' + str(600 + i * 137 % 7 * 100), x + 108, y + 216, 27, '#9c281d', .6)
    # 유리 안쪽으로 파인 진열장. 음식 상자를 층마다 하나씩 세웠다.
    p.mat('art', '#ffffff', .45, tex=supersample((700, 1000), art, 2), emit='#3a3a3a', emit_tex=True); p.mat('pack', '#c9c3b4', .6); p.mat('lamp', '#e9ece8', .3, emit='#6a6d6a'); g = f + .046
    # 문 앞판은 진열장 자리를 비운 네 조각이다. 그림은 한 장을 이어 쓴다.
    e = .010; xs, zs = (-W / 2 + e, x0 - .024, x1 + .024, W / 2 - e), (.09 + e, z0 - .024, z1 + .024, H - e)
    for a, c, lo, hi in ((xs[0], xs[3], zs[0], zs[1]), (xs[0], xs[3], zs[2], zs[3]), (xs[0], xs[1], zs[1], zs[2]), (xs[2], xs[3], zs[1], zs[2])): p.add('shell', [(a, f, lo), (c, f, lo), (c, f, hi), (a, f, hi)], [0, 1, 2, 0, 2, 3], [(u / W + .5, 1 - v / H) for u, v in ((a, lo), (c, lo), (c, hi), (a, hi))])
    out, inn = [(-W / 2, .09), (W / 2, .09), (W / 2, H), (-W / 2, H)], [(xs[0], zs[0]), (xs[3], zs[0]), (xs[3], zs[3]), (xs[0], zs[3])]
    for i in range(4):
        j = (i + 1) % 4; ring = [(out, i, f + .060), (out, j, f + .060), (out, j, f + e), (out, i, f + e)]; p.add('shell', [(q[k][0], y, q[k][1]) for q, k, y in ring], [0, 1, 2, 0, 2, 3], [(0, 0), (1, 0), (1, .05), (0, .05)])
        ring = [(out, i, f + e), (out, j, f + e), (inn, j, f), (inn, i, f)]; p.add('shell', [(q[k][0], y, q[k][1]) for q, k, y in ring], [0, 1, 2, 0, 2, 3], [(0, .05), (1, .05), (1, .08), (0, .08)])
    p.face('dark', (x0, g - .001, z0), X, Z, x1 - x0, z1 - z0, fit=True)
    for a, c, lo, hi in ((x0 - .028, x0, z0 - .028, z1 + .028), (x1, x1 + .028, z0 - .028, z1 + .028)): p.rbox('dark', a, c, g - .046, g + .002, lo, hi, r=.007, seg=s)
    for lo, hi in ((z0 - .028, z0), (z1, z1 + .028)): p.rbox('dark', x0 - .028, x1 + .028, g - .046, g + .002, lo, hi, r=.007, seg=s)
    cw, ch = (x1 - x0) / 3, (z1 - z0) / 4
    for i in range(12):
        c, r = i % 3, i // 3; a, top = x0 + c * cw + .012, z1 - r * ch - .014; e, low = a + cw - .024, top - ch + .034; u0, u1 = (14 + c * 228) / 700, (230 + c * 228) / 700; v0, v1 = (247 + r * 247) / 1000, (12 + r * 247) / 1000
        lean = .010; y0, y1 = g - .026, g - .026 + lean
        p.add('art', [(a, y0, low), (e, y0, low), (e, y1, top), (a, y1, top)], [0, 1, 2, 0, 2, 3], [(u0, v0), (u1, v0), (u1, v1), (u0, v1)])
        if far: continue
        for V in ([(a, y0, low), (a, y1, top), (a, g, top), (a, g, low)], [(e, y0, low), (e, g, low), (e, g, top), (e, y1, top)], [(a, y1, top), (e, y1, top), (e, g, top), (a, g, top)]): p.add('pack', V, [0, 1, 2, 0, 2, 3], [(0, 0), (1, 0), (1, 1), (0, 1)])
    for r in range(1, 5):
        z = z1 - r * ch; p.box('steel', x0, x1, g - .038, f, z + .004, z + .010); p.box('lamp', x0 + .01, x1 - .01, g - .040, g - .037, z + .003, z + .011)
    for c in (1, 2): p.box('dark', x0 + c * cw - .004, x0 + c * cw + .004, g - .036, g, z0, z1)
    p.box('lamp', x0 + .02, x1 - .02, g - .034, g - .006, z1 - .010, z1 - .002)
    # 단추 판, 화면, 지폐와 동전, 꺼냄 구멍
    def pad(d, k):
        d.rectangle([0, 0, 200 * k, 420 * k], fill='#b9bab5'); d.rounded_rectangle([20 * k, 16 * k, 180 * k, 140 * k], 6 * k, fill='#141b22'); word(d, k, '番号を', 100, 54, 32, '#8fc3d8'); word(d, k, 'えらぶ', 100, 98, 32, '#8fc3d8')
        for i in range(12): x, y = 40 + i % 3 * 60, 176 + i // 3 * 52; d.rounded_rectangle([(x - 22) * k, (y - 18) * k, (x + 22) * k, (y + 18) * k], 5 * k, fill='#4a4f50'); word(d, k, '123456789C0決'[i], x, y, 26, '#dcdbd2', .3)
    writing(p, 'pad', (200, 420), pad, 1663, .04, .10); p.face('pad', (.325, f - .002, 1.12), X, Z, .15, .315, fit=True); p.rbox('dark', .33, .47, f - .012, f + .01, .98, 1.06, r=.008, seg=1); p.box('steel', .345, .455, f - .015, f - .010, 1.014, 1.024); p.rbox('steel', .35, .45, f - .010, f + .01, .86, .95, r=.01, seg=1); p.box('dark', .395, .402, f - .013, f - .008, .88, .925); p.rbox('dark', .355, .445, f - .008, f + .01, .30, .40, r=.012, seg=1)
    p.rbox('steel', -.36, .16, f - .014, f + .01, .30, .53, r=.014, seg=s); p.rbox('dark', -.33, .13, f - .018, f, .325, .505, r=.010, seg=1); p.bar('steel', (-.28, f - .026, .50), (.08, f - .026, .50), .012, .022); p.box('steel', -.46, .46, f - .003, f + .001, .17, .175)
    def flap(d, k): d.rectangle([0, 0, 400 * k, 90 * k], fill='#bcbdb8'); word(d, k, '取出口  ゆっくり押してください', 200, 45, 30, '#2c4a63', .4, wide=380)
    writing(p, 'flap', (400, 90), flap, 1664, .03, .1); p.face('flap', (-.33, f - .002, .56), X, Z, .46, .10, fit=True)
    if not far:
        for x in (-.42, .42):
            for y in (f + .12, D / 2 - .10): p.cyl('steel', x, y, 0, .08, .025, n=10)
        # 옆판: 눌러 접은 테두리와 가운데 골 두 줄, 방열 살, 나사, 바랜 안전 딱지
        for side in (-1, 1):
            q = side * W / 2; lay = lambda out: sorted((q - side * .002, q + side * out)); y0, y1 = f + .13, D / 2 - .06
            for a, c, lo, hi in ((y0, y1, 1.76, 1.772), (y0, y1, .188, .20), (y0, y0 + .012, .188, 1.772), (y1 - .012, y1, .188, 1.772)): p.rbox('shell', *lay(.005), a, c, lo, hi, r=.002, seg=2)
            for z in (.86, 1.30): p.rbox('shell', *lay(.0045), y0 + .05, y1 - .05, z, z + .022, r=.002, seg=2)
            for i in range(14): z = .27 + i * .030; p.box('dark', *lay(.0008), y0 + .08, y1 - .08, z, z + .013); p.bar('shell', (q + side * .004, y0 + .075, z + .017), (q + side * .004, y1 - .075, z + .017), .010, .007)
            for a in (y0 + .006, y1 - .006):
                for z in (.24, .62, 1.0, 1.38, 1.72): p.seg('steel', (q, a, z), (q + side * .007, a, z), .006, n=8)
        # 문 경첩, 열쇠통, 위판 턱
        for z in (.22, 1.70): p.seg('steel', (-W / 2 - .006, f + .066, z - .05), (-W / 2 - .006, f + .066, z + .05), .010, n=10)
        p.seg('steel', (W / 2 - .045, f - .012, .70), (W / 2 - .045, f + .004, .70), .017, n=16); p.box('dark', W / 2 - .0465, W / 2 - .0435, f - .0128, f - .011, .691, .709)
        p.rbox('shell', -W / 2 - .006, W / 2 + .006, f - .008, D / 2 + .004, H - .004, H + .020, r=.006, seg=2)
        p.path('rubber', [(-W / 2 + .05, D / 2 + .01, .30), (-W / 2 + .05, D / 2 + .03, .10), (-W / 2 - .12, D / 2 + .02, .012)], .011, n=6)


@prop('avenue_door_tree', '차고 기둥 앞의 큰 흰 화분 나무. 높이 1.95 m, 폭 1.0 m. 앞에 작은 이름표')
def _(p, far):
    n = 20 if far else 44; p.mat('pot', '#ffffff', .4, tex=paint('#b7b8b4', 1671, 256, streak=.25, dirt=.6, edge=0)); p.lathe('pot', [(.17, 0), (.175, .008), (.20, .20), (.225, .40), (.235, .415), (.235, .45), (.215, .455), (.205, .41)], n=n, cap1=False); soil(p, .208, .41)
    q = Plant(p, far, 1672); shrub(q, .41, 1.42, .50, 620, .125, [1, 2, 0, 5, 3], .024, -.75); p.mat('tie', '#a59f8b', .8)
    p.seg('tie', (.10, .02, .40), (.03, .02, 1.25), .010, n=6)
