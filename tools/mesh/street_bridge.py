"""육교 가운데와 북쪽 끝(N264·N254·N247)의 길가 물건: 정류장, 거꾸로 선 「止まれ」, 분홍 벤치, 표지, 노란 신호 작업대, 선로 위 보호판, 높이 표지, 기댄 팻말, 은빛 전봇대, 맨홀.

모양과 비례는 세 지점의 거리 사진에서 읽었다. 정류장 이름과 안내 글, 그림은 모두 지어냈다.
"""
import math
import numpy as np
from PIL import Image, ImageDraw
from street_foot import BLUE, PALE, person
from street_lib import noise, paint, prop, supersample
from street_mid import screw
from street_mouth import column, word
from street_signs import clamp, panel, rounded, wear

X, Y, Z = np.eye(3)
WINE = '#7a2030'


def bolts(p, mat, pts, r=.007):
    if not getattr(p, 'far', False): [screw(p, mat, *c, r) for c in pts]


def white_pole(p, r, h, seed):
    """흰 칠을 한 표지 기둥. 밑동은 때가 타고 콘크리트가 조금 올라온다."""
    n = 12 if p.far else 28; p.mat('pole', '#ffffff', .5, tex=paint('#c4c5bf', seed, 512, streak=.30, rust=.10, dirt=.45, edge=0, fade=.08)); p.mat('zinc', '#8b8f8e', .5, .4); p.mat('back', '#ffffff', .5, .3, tex=paint('#8d9190', seed + 1, 128, streak=.4, dirt=.1)); p.mat('footing', '#ffffff', .95, tex=paint('#87847b', seed + 2, 128, streak=0, dirt=.5))
    p.lathe('pole', [(r, 0), (r, h - .02), (r * .9, h - .006), (r * .4, h), (.001, h)], n=n, cap0=False); p.lathe('footing', [(r + .085, -.03), (r + .070, .010), (r + .020, .022), (r + .002, .030)], n=n, cap0=False, cap1=False)


def board(p, name, size, draw, seed, sun=.10, dirt=.18, chips=.0): p.mat(name, '#ffffff', .42, tex=wear(supersample(size, draw, 2), seed, sun, dirt, chips))


def wrapped(p, mat, r, a0, a1, z0, z1, n):
    """둥근 기둥에 감긴 판. 각은 앞(-y)에서 오른쪽(+x)으로 잰다."""
    A = np.linspace(a0, a1, n + 1); V = [(r * math.sin(a), -r * math.cos(a), z) for z in (z0, z1) for a in A]; UV = [(i / n, v) for v in (1, 0) for i in range(n + 1)]; F = []
    for i in range(n): F += [i, i + 1, n + 2 + i, i, n + 2 + i, n + 1 + i]
    p.add(mat, V, F, UV, smooth=True)


# ---------------------------------------------------------------- 정류장

def leaf_outline(w, h, n):
    """아래가 뾰족한 잎 모양. 가운데 위가 둥글다."""
    A = np.linspace(-.30 * math.pi / 2, math.pi + .30 * math.pi / 2, n); r = w / 2; q = [(r * math.cos(a), h - r + r * math.sin(a)) for a in A]
    k = 5 if n < 20 else 9; end = np.array(q[-1]); start = np.array(q[0]); tip = np.array((0., 0.)); c0 = np.array((-r * .55, h * .30)); c1 = np.array((r * .55, h * .30))
    q += [tuple((1 - t) ** 2 * end + 2 * t * (1 - t) * c0 + t * t * tip) for t in np.linspace(0, 1, k)[1:]]; q += [tuple((1 - t) ** 2 * tip + 2 * t * (1 - t) * c1 + t * t * start) for t in np.linspace(0, 1, k)[1:-1]]; return q


@prop('mouth_bus_stop', '큰길 정류장 「山手小径口」. 가는 관 두 줄 사이에 끼운 자줏빛 머리의 세로판(폭 0.38 m, 밑은 비어 있다)과 비스듬히 돌아선 잎 모양 표지. 높이 2.75 m, 양면. 바닥 가운데가 원점')
def _(p, far):
    p.far = far; s = 1 if far else 3; p.mat('body', '#ffffff', .45, tex=paint('#3a2b2c', 1701, 256, streak=.20, dirt=.30, edge=.06, fade=.10)); p.mat('rod', '#ffffff', .5, .2, tex=paint('#b3b4ae', 1702, 128, streak=.2, dirt=.3)); p.mat('zinc', '#8b8f8e', .5, .4)
    p.mat('footing', '#ffffff', .95, tex=paint('#7c7a73', 1703, 256, streak=.1, dirt=.5)); W, T, H, B = .19, .014, 1.98, .42; X = lambda v: v * .38 / 440 - W
    def art(d, k):
        w, h = 440, 1560; R = lambda a, b, c, e, f, r=0: d.rounded_rectangle([a * k, b * k, c * k, e * k], r * k, fill=f)
        R(0, 0, w, h, '#3a2b2c'); R(0, 0, w, 380, WINE); d.arc([90 * k, 70 * k, 620 * k, 560 * k], 180, 268, fill='#e4dfd6', width=20 * k); d.line([(60 * k, 250 * k), (330 * k, 250 * k)], fill='#e4dfd6', width=20 * k); d.line([(200 * k, 150 * k), (200 * k, 312 * k)], fill='#e4dfd6', width=12 * k)
        word(d, k, 'うみべ循環', 150, 338, 40, '#e4dfd6', .5)
        R(30, 420, 410, 620, '#dedcd2', 6); word(d, k, '山手小径口', 220, 490, 66, '#2a2527', 1.2, wide=350); word(d, k, 'やまてこみちぐち', 220, 566, 32, '#54494a', .3, wide=330); d.rectangle([30 * k, 600 * k, 410 * k, 620 * k], fill=WINE)
        for x0, x1, y0, y1 in ((30, 215, 660, 1010), (232, 410, 660, 960)):     # 시각표 두 장
            R(x0, y0, x1, y1, '#d9d8cd', 4); d.rectangle([(x0 + 10) * k, (y0 + 12) * k, (x1 - 10) * k, (y0 + 48) * k], fill='#4f6d74'); word(d, k, '時刻表', (x0 + x1) / 2, y0 + 30, 26, '#e6e4da', .3)
            for i in range(9):
                y = y0 + 72 + i * (y1 - y0 - 90) / 9; word(d, k, str(7 + i), x0 + 24, y + 8, 20, '#33383a', .2); d.line([(x0 + 10) * k, (y + 24) * k, (x1 - 10) * k, (y + 24) * k], fill='#a3a39a', width=k)
                for j in range(1 + (i * 7 + x0) % 3): word(d, k, str((i * 13 + j * 17 + x0) % 50 + 10), x0 + 62 + j * 36, y + 8, 18, '#4a4f50')
        R(30, 1040, 410, 1530, '#dcdcd5', 4); word(d, k, '坂のまち案内', 220, 1090, 42, '#3b4a63', .8, wide=340)      # 바다와 비탈을 그린 안내지
        d.polygon([(60 * k, 1350 * k), (150 * k, 1220 * k), (230 * k, 1290 * k), (300 * k, 1180 * k), (380 * k, 1350 * k)], fill='#5e7391'); d.rectangle([60 * k, 1350 * k, 380 * k, 1430 * k], fill='#8fa9b8'); [d.arc([(70 + i * 60) * k, 1366 * k, (130 + i * 60) * k, 1406 * k], 200, 340, fill='#dfe5e5', width=5 * k) for i in range(5)]
        for i in range(3): d.rectangle([64 * k, (1452 + i * 24) * k, (370 - (i * 53) % 110) * k, (1460 + i * 24) * k], fill='#8b8d8a')
    board(p, 'art', (440, 1560), art, 1704, .08, .16)
    C = [(-W, B), (W, B), (W, H - .20)] + [(W - .20 + .20 * math.cos(a), H - .20 + .20 * math.sin(a)) for a in np.linspace(0, math.pi / 2, 4 if far else 12)[1:]] + [(-W, H)]
    panel(p, far, C, -T, .003, 'art', 'body'); panel(p, far, C, -T + .003, 2 * T - .006, 'body', 'body')
    with p.at(0, 0, 0, yaw=180): panel(p, far, [(-x, z) for x, z in C][::-1], -T, .003, 'art', 'body')
    if not far:      # 시각표와 안내지는 납작한 알루미늄 테에 끼워 판에서 조금 띄운다. 테 밑에는 빗물이 고이는 턱이 있다.
        p.mat('trim', '#a9aba6', .42, .55)
        for yaw in (0, 180):
            with p.at(0, 0, 0, yaw=yaw):
                for a, b, c, e in ((30, 215, 660, 1010), (232, 410, 660, 960), (30, 410, 420, 620), (30, 410, 1040, 1530)):
                    x0, x1, z0, z1 = X(a), X(b), H - e / 1000, H - c / 1000; g, y0, y1 = .007, -T - .009, -T + .001
                    for q in ((x0 - g, x0, z0 - g, z1 + g), (x1, x1 + g, z0 - g, z1 + g), (x0, x1, z1, z1 + g), (x0, x1, z0 - g, z0)): p.box('trim', q[0], q[1], y0, y1, q[2], q[3])
                    p.box('trim', x0 - g, x1 + g, y0 - .004, y0, z0 - g, z0 - g + .003)
                    bolts(p, 'zinc', [(x, y0 - .0005, z1 + g / 2) for x in (x0 + .015, x1 - .015)], .003)
    p.mat('tube', '#ffffff', .5, .2, tex=paint('#3f2f31', 1706, 128, streak=.3, dirt=.4, rust=.35)); e = W + .012
    bow = [(e, 0, -.05), (e, 0, H - .20)] + [(e - .212 + .212 * math.cos(a), 0, H - .20 + .212 * math.sin(a)) for a in np.linspace(0, math.pi / 2, 4 if far else 10)[1:]] + [(-e, 0, H + .012)]
    p.path('tube', bow, .013, n=6 if far else 12); p.path('tube', [(-e, 0, -.05), (-e, 0, H + .03)], .013, n=6 if far else 12)
    for x in (-e, e): p.rbox('footing', x - .065, x + .065, -.065, .065, -.05, .022, r=.012, seg=s)
    if not far:
        for x in (-e, e):
            for z in (B + .06, 1.15, 1.70): p.box('zinc', x - .017, x + .017, -T - .004, T + .004, z, z + .022)
    n = 8 if far else 18; p.lathe_at('rod', -e, 0, 0, [(.010, H - .02), (.010, 2.36)], n); p.lathe_at('zinc', -e, 0, 0, [(.019, H + .02), (.019, H + .05), (.010, H + .056)], n)
    def leaf(d, k):
        d.rectangle([0, 0, 360 * k, 480 * k], fill=WINE); q = lambda e: [((180 + x * 360 / .36 * e) * k, (480 - ((z - .24) * e + .24) * 480 / .48) * k) for x, z in leaf_outline(.36, .48, 40)]; d.polygon(q(1.0), fill='#dfd9cf'); d.polygon(q(.93), fill='#a5202c'); word(d, k, 'バス', 180, 128, 92, '#ece7dc', 2); word(d, k, 'のりば', 180, 216, 58, '#ece7dc', 1)
    board(p, 'drop', (360, 480), leaf, 1705, .10, .14); q = [(x, z + 2.27) for x, z in leaf_outline(.36, .48, 14 if far else 40)]
    for turn, thick in ((38, True), (218, False)):
        with p.at(-e, 0, 0, yaw=turn):
            panel(p, far, q, -.018, .003, 'drop', 'rod')
            if thick: panel(p, far, q, -.015, .030, 'rod', 'rod')


# ---------------------------------------------------------------- 표지

@prop('mouth_stop_tall', '흰 기둥에 높이 단 거꾸로 선 「止まれ」. 한 변 0.80 m, 높이 3.95 m. 앞이 -y')
def _(p, far):
    p.far = far; white_pole(p, .038, 3.90, 1711)
    def go(d, k): w, h = 512 * k, 444 * k; d.rectangle([0, 0, w, h], fill='#ddd8cf'); m = .044; d.polygon([(w * m * 1.35, h * m * .9), (w * (1 - m * 1.35), h * m * .9), (w / 2, h * (1 - m * 1.9))], fill='#a62a26'); word(d, k, '止まれ', 256, 104, 104, '#e6e1d8', 3)
    board(p, 'face', (512, 444), go, 1713, .14, .16, .06); panel(p, far, rounded([(-.40, 3.93), (0, 3.93 - .693), (.40, 3.93)], .035, 3 if far else 8), -.058, .003, 'face', 'back')
    for z, w in ((3.80, .30), (3.52, .13)): p.box('zinc', -w, w, -.054, -.040, z - .016, z + .016); clamp(p, z, .039); bolts(p, 'zinc', [(s * w * .72, -.0585, z) for s in (-1, 1)])


@prop('mouth_no_crossing', '보행자 횡단 금지 표지와 붉은 양쪽 화살표 보조판. 흰 기둥, 높이 4.28 m, 판 폭 0.60 m. 앞이 -y')
def _(p, far):
    p.far = far; white_pole(p, .042, 4.20, 1721)
    def go(d, k):
        R = lambda a, b, c, e, f, r: d.rounded_rectangle([a * k, b * k, c * k, e * k], r * k, fill=f)
        d.rectangle([0, 0, 480 * k, 480 * k], fill='#dfdcd4'); R(8, 8, 472, 472, '#ab2a26', 34); R(62, 62, 418, 418, '#dfdfd8', 10); person(d, 480 * k, .49, .455, .52, -1, BLUE); word(d, k, '横断禁止', 240, 386, 50, BLUE, 1.6, wide=250)
        d.line([(84 * k, 84 * k), (396 * k, 396 * k)], fill='#dfdfd8', width=34 * k); d.line([(80 * k, 80 * k), (400 * k, 400 * k)], fill='#ab2a26', width=22 * k)
    def way(d, k):
        d.rounded_rectangle([0, 0, 480 * k, 150 * k], 10 * k, fill='#dfdfd8'); d.rounded_rectangle([9 * k, 9 * k, 471 * k, 141 * k], 14 * k, outline='#3a3d42', width=4 * k); d.rectangle([110 * k, 64 * k, 370 * k, 86 * k], fill='#ab2a26')
        for s in (-1, 1): d.polygon([((240 + s * 196) * k, 75 * k), ((240 + s * 120) * k, 34 * k), ((240 + s * 120) * k, 116 * k)], fill='#ab2a26')
    board(p, 'face', (480, 480), go, 1723, .10, .14); board(p, 'way', (480, 150), way, 1724, .08, .18)
    panel(p, far, rounded([(-.30, 3.62), (.30, 3.62), (.30, 4.22), (-.30, 4.22)], .035, 3 if far else 6), -.062, .003, 'face', 'back'); panel(p, far, rounded([(-.30, 3.40), (.30, 3.40), (.30, 3.59), (-.30, 3.59)], .012, 2 if far else 4), -.062, .003, 'way', 'back')
    for z in (4.07, 3.77, 3.495): p.box('zinc', -.24, .24, -.058, -.044, z - .016, z + .016); clamp(p, z, .043); bolts(p, 'zinc', [(s * .20, -.0625, z) for s in (-1, 1)])


@prop('mouth_ahead_only', '직진만 되는 파란 둥근 표지와 작은 보조판. 흰 기둥, 높이 3.55 m, 판 지름 0.60 m. 앞이 -y')
def _(p, far):
    p.far = far; white_pole(p, .034, 3.52, 1731)
    def go(d, k):
        s = 480 * k; d.ellipse([0, 0, s, s], fill=PALE); d.ellipse([.022 * s, .022 * s, .978 * s, .978 * s], fill=BLUE); d.polygon([(.5 * s, .13 * s), (.755 * s, .43 * s), (.595 * s, .43 * s), (.595 * s, .86 * s), (.405 * s, .86 * s), (.405 * s, .43 * s), (.245 * s, .43 * s)], fill=PALE)
    def sub(d, k): d.rounded_rectangle([0, 0, 300 * k, 170 * k], 8 * k, fill='#dcdbd2'); d.rounded_rectangle([7 * k, 7 * k, 293 * k, 163 * k], 10 * k, outline='#3c4148', width=3 * k); word(d, k, '二輪を', 150, 54, 46, '#2c3038', .8); word(d, k, '除く', 150, 112, 46, '#2c3038', .8)
    board(p, 'face', (480, 480), go, 1733, .10, .14); board(p, 'sub', (300, 170), sub, 1734, .10, .22); A = np.linspace(0, math.tau, 24 if far else 60, endpoint=False)
    panel(p, far, [(.30 * math.cos(a), 3.22 + .30 * math.sin(a)) for a in A], -.054, .003, 'face', 'back'); panel(p, far, rounded([(-.15, 2.70), (.15, 2.70), (.15, 2.87), (-.15, 2.87)], .01, 2 if far else 4), -.054, .003, 'sub', 'back')
    for z, w in ((3.36, .20), (3.08, .20), (2.785, .11)): p.box('zinc', -w, w, -.050, -.036, z - .015, z + .015); clamp(p, z, .035); bolts(p, 'zinc', [(s * w * .7, -.0545, z) for s in (-1, 1)])


def height_plate(p, far, metres, r, turns, seed):
    def go(d, k): d.rectangle([0, 0, 420 * k, 400 * k], fill='#dcdcd6'); d.rectangle([7 * k, 7 * k, 413 * k, 393 * k], fill='#1d4798'); word(d, k, 'ここの桁下の高さ', 210, 48, 44, '#e2e3df', .8, wide=370); word(d, k, metres[0], 128, 226, 268, '#e6e7e3', 5); d.ellipse([200 * k, 316 * k, 232 * k, 348 * k], fill='#e6e7e3'); word(d, k, metres[2], 296, 200, 210, '#e6e7e3', 4); word(d, k, 'm', 372, 346, 62, '#e6e7e3', 1.5); word(d, k, '約', 48, 346, 46, '#e6e7e3', 1)
    board(p, 'plate', (420, 400), go, seed, .07, .16); p.mat('zinc', '#777c7c', .5, .4); w = .42 / r
    for a in turns:
        wrapped(p, 'plate', r + .006, a - w / 2, a + w / 2, -.20, .20, 5 if far else 14)
        for s, e in ((-1, a - w / 2), (1, a + w / 2)): c = [(q * math.sin(e), -q * math.cos(e), z) for q in (r - .002, r + .006) for z in (-.20, .20)]; p.add('zinc', [c[0], c[2], c[3], c[1]], [0, 1, 2, 0, 2, 3] if s < 0 else [0, 2, 1, 0, 3, 2], [(0, 0), (1, 0), (1, 1), (0, 1)])
        if not far:
            for e in (a - w * .43, a + w * .43):
                for z in (-.165, .165):
                    with p.at((r + .006) * math.sin(e), -(r + .006) * math.cos(e), z, yaw=math.degrees(e)): screw(p, 'zinc', 0, 0, 0, .006)


@prop('mouth_height_36', '육교 기둥에 감은 파란 높이 표지 「3.6 m」. 지름 0.56 m 기둥에 맞춘다. 기둥 가운데가 원점, 판은 앞(-y)')
def _(p, far): height_plate(p, far, '3.6', .28, (0,), 1741)


@prop('mouth_height_37', '육교 기둥에 나란히 감은 파란 높이 표지 「3.7 m」 두 장. 지름 0.72 m 기둥에 맞춘다. 기둥 가운데가 원점, 두 장은 앞(-y) 양옆')
def _(p, far): height_plate(p, far, '3.7', .36, (-.68, .68), 1742)


# ---------------------------------------------------------------- 벤치와 팻말

@prop('mouth_bench_pink', '바랜 분홍 칠 벤치. 길이 1.80 m, 높이 0.78 m. 앉는 살 다섯, 등살 넷, 벌어진 다리 세 짝. 앞이 -y')
def _(p, far):
    s = 1 if far else 3
    def coat(seed, tone, chip):
        a = np.asarray(paint(tone, seed, 512, streak=.12, rust=0, dirt=.35, edge=.08, fade=.22), float); rng = np.random.default_rng(seed); grain = noise(512, 512, 3, rng) * .5 + np.asarray(Image.fromarray((rng.random((90, 6)) * 255).astype(np.uint8)).resize((512, 512), Image.BICUBIC), float) / 510
        a *= (.88 + .24 * grain)[..., None]; bare = np.clip((noise(512, 512, 34, rng) * .55 + grain * .5 - chip) * 14, 0, 1)[..., None]; return Image.fromarray((a * (1 - bare) + np.array([128, 110, 98]) * bare).clip(0, 255).astype(np.uint8))
    p.mat('slat', '#ffffff', .7, tex=coat(1751, '#a3695f', .74)); p.mat('leg', '#ffffff', .75, tex=coat(1752, '#966259', .70)); p.mat('bolt', '#6f6a66', .5, .4)
    for i in range(5): y = -.235 + i * .098; z = .418 + (.006 if i in (0, 4) else 0) - .012 * i / 4; p.rbox('slat', -.90, .90, y - .040, y + .040, z - .016, z + .016, r=.008, seg=s)
    for i in range(4):
        with p.at(0, .222 + i * .030, .500 + i * .088, pitch=-17): p.rbox('slat', -.90, .90, -.014, .014, -.036, .036, r=.007, seg=s)
    for x in (-.74, 0, .74):
        p.bar('leg', (x, -.265, .385), (x, .215, .375), .055, .055); p.bar('leg', (x, -.150, .385), (x, -.285, -.01), .055, .075); p.bar('leg', (x, .100, .385), (x, .330, -.01), .055, .075); p.bar('leg', (x, .190, .340), (x, .345, .800), .050, .050); p.bar('leg', (x, -.225, .165), (x, .220, .165), .035, .045)
        if not far:
            for i in range(5): p.lathe_at('bolt', x, -.235 + i * .098, .432 - .003 * i + (.006 if i in (0, 4) else 0), [(.009, 0), (.009, .002), (.004, .005), (.001, .005)], 10)
            for i in range(4): screw(p, 'bolt', x, .204 + i * .030, .505 + i * .088, .008)


@prop('mouth_leaning_board', '울타리에 기대 둔 바랜 팻말. 폭 0.46 m, 높이 0.82 m. 글은 비바람에 지워졌다. 바닥 앞쪽 가운데가 원점이고 뒤(+y)로 기운다')
def _(p, far):
    p.far = far
    def go(d, k):
        d.rectangle([0, 0, 460 * k, 720 * k], fill='#7a7870'); word(d, k, '線路に', 230, 130, 96, '#40332f', 1); word(d, k, '入らないで', 230, 250, 78, '#40332f', 1, wide=380); d.ellipse([130 * k, 350 * k, 330 * k, 550 * k], outline='#6e3029', width=22 * k); d.line([(160 * k, 380 * k), (300 * k, 520 * k)], fill='#6e3029', width=20 * k); [d.rectangle([80 * k, (600 + i * 30) * k, (380 - i * 70) * k, (610 + i * 30) * k], fill='#74726b') for i in range(2)]
    board(p, 'face', (460, 720), go, 1761, .28, .50, .28); p.mat('back', '#ffffff', .8, tex=paint('#6d685d', 1762, 256, streak=.4, dirt=.6, rust=.1)); p.mat('wood', '#ffffff', .9, tex=paint('#5b4f41', 1763, 128, streak=.3, dirt=.5))
    with p.at(0, 0, 0, pitch=-16, roll=4):
        panel(p, far, rounded([(-.23, .08), (.23, .08), (.23, .82), (-.23, .82)], .03, 2 if far else 5), -.008, .008, 'face', 'back')
        for x in (-.16, .16): p.rbox('wood', x - .02, x + .02, 0, .030, -.01, .80, r=.004, seg=1)
        bolts(p, 'wood', [(x, -.009, z) for x in (-.16, .16) for z in (.14, .76)], .006)


# ---------------------------------------------------------------- 선로 옆 노란 작업대

@prop('mouth_yellow_ladder', '선로 옆 노란 신호 작업대. 높이 4.25 m. 곧은 앞다리와 벌어진 뒷다리, 발판과 난간, 사다리 살. 앞다리 쪽이 -x, 살은 -y 쪽에 있다')
def _(p, far):
    def coat():
        a = np.asarray(paint('#b98a1c', 1771, 512, streak=.35, rust=.42, dirt=.35, edge=.10, fade=.14), float); return Image.fromarray(a.clip(0, 255).astype(np.uint8))
    p.mat('gold', '#ffffff', .6, tex=coat()); p.mat('bolt', '#6b5a35', .6, .3); p.mat('base', '#ffffff', .95, tex=paint('#7b776c', 1772, 128, dirt=.6)); H = 3.30; d = .34; foot = .95; top = .30
    def angle(a, b, w=.065, t=.008, flip=1):
        """ㄱ자 쇠 하나. 두 날개를 얇은 막대로 만든다."""
        a, b = np.asarray(a, float), np.asarray(b, float)
        if far: p.bar('gold', a, b, w * .8, w * .8); return
        p.bar('gold', a, b, w, t); p.bar('gold', a + (flip * w / 2, 0, 0), b + (flip * w / 2, 0, 0), t, w)
    for s in (-1, 1):
        angle((0, s * d, -.1), (0, s * d, 4.25)); angle((foot, s * d, -.1), (top, s * d, H), flip=-1); angle((top, s * d, H), (top, s * d, 4.25), .05, .007, -1)
        for z in (.85, 2.1): x = foot + (top - foot) * z / H; p.bar('gold', (0, s * d, z), (x, s * d, z), .008, .055)
        p.bar('gold', (0, s * d, .85), (foot + (top - foot) * 2.1 / H, s * d, 2.1), .008, .045); p.bar('gold', (0, s * d, H), (top, s * d, H), .05, .07)
        for z in (3.72, 4.22): p.bar('gold', (0, s * d, z), (top, s * d, z), .008, .045)
        p.rbox('base', -.10, .10, s * d - .10, s * d + .10, -.25, .03, r=.015, seg=1); p.rbox('base', foot - .12, foot + .10, s * d - .10, s * d + .10, -.25, .03, r=.015, seg=1)
        if not far:
            for x, z in ((0, .85), (0, 2.1), (0, H), (top, 3.72), (0, 3.72), (0, 4.22), (top, 4.22), (foot + (top - foot) * .85 / H, .85)): p.lathe_at('bolt', x, s * d, z, [(.001, 0)], 4); screw(p, 'bolt', x, s * d - .036, z, .009)
    for z in (.85, 2.1, 3.72, 4.22):
        p.bar('gold', (0, -d, z), (0, d, z), .008, .05)
        if z > 3 or z < 1: x = top if z > 3 else foot + (top - foot) * z / H; p.bar('gold', (x, -d, z), (x, d, z), .008, .05)
    p.box('gold', -.04, top + .04, -d - .04, d + .04, H + .035, H + .043); p.box('gold', -.045, -.040, -d - .03, d + .03, 3.62, 4.24)
    for i in range(10): z = .32 + i * .30; p.seg('gold', (-.012, -d + .02, z), (-.012, d - .02, z), .013, n=5 if far else 10)


# ---------------------------------------------------------------- 선로 위 보호판

@prop('mouth_wire_guard', '육교 상판 가장자리에 댄 검은 전선 보호판. 폭 0.52 m. 안쪽 판은 상판 밑으로 1.2 m 들어가고 바깥 판은 비스듬히 위로 1.18 m 나온다. 상판 가장자리 아랫면이 원점, 바깥이 -y')
def _(p, far):
    s = 1 if far else 2; p.mat('tar', '#ffffff', .7, tex=paint('#25292b', 1781, 512, streak=.35, rust=.08, dirt=.35, edge=.10, fade=.18)); p.mat('iron', '#ffffff', .6, .3, tex=paint('#3e3d3a', 1782, 128, rust=.55, dirt=.3)); p.mat('clay', '#ffffff', .3, tex=paint('#6b4032', 1783, 64, dirt=.3)); p.mat('wire', '#141516', .6)
    p.rbox('tar', -.26, .26, 0, 1.20, -.135, -.110, r=.005, seg=s)
    for y in (.22, .98):
        for x in (-.20, .20): p.seg('iron', (x, y, .06), (x, y, -.15), .009, n=5 if far else 8); None if far else p.lathe_at('iron', x, y, -.110, [(.022, 0), (.022, .006), (.012, .010)], 6)
        p.bar('iron', (-.27, y, -.145), (.27, y, -.145), .045, .012)
    a, b = np.array((0, 0, -.12)), np.array((0, -1.18, .32)); q = lambda t, x, up=0: tuple(a + (b - a) * t + np.array((x, 0, up)))
    with p.at(0, -.59, .10, pitch=-math.degrees(math.atan2(.44, 1.18))): p.rbox('tar', -.24, .24, -.63, .63, -.013, .013, r=.005, seg=s)
    for x in (-.17, .17): p.bar('iron', q(-.05, x, -.030), q(.92, x, -.030), .035, .035); p.seg('iron', (x, .12, 0), q(.45, x, -.03), .010, n=6)
    for i in range(2 if far else 4): p.lathe_at('clay', -.10, .18, -.215 - i * .032, [(.014, 0), (.044, .004), (.046, .012), (.018, .026)], 8 if far else 16)      # 전선을 매단 갈색 애자
    p.seg('iron', (-.10, .18, -.13), (-.10, .18, -.36), .007, n=6); p.rbox('iron', -.12, -.08, .13, .23, -.375, -.345, r=.004, seg=1); p.path('wire', [(-.10, -1.5, -.40), (-.10, .18, -.36), (-.10, 1.20, -.39)], .012, n=5 if far else 9, bend=.3)


# ---------------------------------------------------------------- 전차선 기둥에 두르는 것

@prop('mouth_mast_dress', '굵은 콘크리트 전차선 기둥에 두르는 것. 아래는 바랜 흰 칠, 위로 조임 띠와 감은 철사, 고리로 감아 건 전선, 관. 지름 0.38 m 기둥에 겹친다. 고리는 +x 쪽')
def _(p, far):
    n = 16 if far else 36; R = .191
    def lime():
        a = np.asarray(paint('#a9aaa5', 1791, 512, streak=.45, rust=.05, dirt=.35, edge=0, fade=.15), float); rng = np.random.default_rng(1792); y = np.linspace(1, 0, 512)[:, None]; m = np.clip((y - .86 + .16 * noise(512, 512, 24, rng) + .10 * noise(512, 512, 6, rng)) * 16, 0, 1)[..., None]; im = Image.fromarray(a.clip(0, 255).astype(np.uint8)).convert('RGBA'); im.putalpha(Image.fromarray(((1 - m[..., 0]) * 255).astype(np.uint8))); return im
    p.mat('lime', '#ffffff', .8, tex=lime(), mask=True); p.mat('rust', '#ffffff', .7, tex=paint('#5e3b2b', 1793, 128, streak=.3, rust=.5, dirt=.2)); p.mat('zinc', '#ffffff', .5, .35, tex=paint('#9a9d99', 1794, 128, streak=.3, dirt=.3)); p.mat('lead', '#1c1e20', .6); p.mat('white', '#ffffff', .4, tex=paint('#bdbab0', 1795, 64, dirt=.3)); p.mat('pipe', '#ffffff', .55, tex=paint('#7e8280', 1796, 256, streak=.3, dirt=.3))
    p.lathe('lime', [(R + .003, .0), (R + .003, 3.55)], n=n, cap0=False, cap1=False)
    for z, h, m in ((4.75, .16, 'rust'), (5.05, .05, 'zinc'), (6.55, .05, 'zinc'), (7.65, .20, 'rust'), (8.3, .05, 'zinc')): p.lathe(m, [(R, z), (R + .012, z), (R + .012, z + h), (R, z + h)], n=n, cap0=False, cap1=False); p.rbox(m, -.035, .035, -R - .055, -R + .005, z, z + h, r=.004, seg=1); None if far else p.seg('zinc', (-.055, -R - .032, z + h / 2), (.055, -R - .032, z + h / 2), .009, n=6)
    if not far:
        for z, k in ((2.95, 3), (3.60, 2), (5.60, 4), (7.10, 3)):        # 감은 철사
            for i in range(k): p.ring('zinc', (0, 0, z + i * .012), R + .004, .0035, axis='z', n=36, m=5)
            p.path('zinc', [(.02, -R - .004, z), (.06, -R - .030, z - .05), (.02, -R - .020, z - .10)], .003, n=5, bend=.03)
    for z, r in ((7.05, .27), (5.35, .22)):          # 감아 건 전선 고리
        for i in range(1 if far else 4): p.ring('lead', (R + .10 + r * .55 + i * .006, -.02 + i * .018, z - i * .012), r + i * .010, .011, axis='y', n=20 if far else 44, m=5 if far else 7)
        p.bar('rust', (R - .01, 0, z + r * .55), (R + .22, 0, z + r * .55), .04, .04); None if far else [p.seg('zinc', (R + .10 + r * .55 + c * r, -.04, z + s * r), (R + .10 + r * .55 + c * r, .06, z + s * r), .016, n=8) for c, s in ((0, 1), (.71, -.71), (-.71, -.71))]
    p.path('pipe', [(-.06, -R - .022, .25), (-.06, -R - .022, 4.6), (-.02, -R - .022, 4.95), (-.02, -R - .022, 7.6)], .020, n=6 if far else 12, bend=.10)
    for z in (.7, 1.9, 3.1, 4.3, 5.9, 7.0): p.rbox('zinc', -.10, -.02 if z < 4.6 else .03, -R - .046, -R + .005, z, z + .025, r=.003, seg=1)
    def tag(d, k): d.rectangle([0, 0, 120 * k, 300 * k], fill='#cfcdc2'); d.rectangle([0, 0, 120 * k, 70 * k], fill='#3b5f66'); word(d, k, '坂', 60, 120, 58, '#26323f', .6); word(d, k, '下', 60, 182, 58, '#26323f', .6); word(d, k, '3', 60, 252, 74, '#26323f', .6)
    board(p, 'tag', (120, 300), tag, 1797); p.box('zinc', .055, .175, -R - .010, -R + .02, 2.05, 2.35, mats={'-y': 'tag'}, fit=('-y',))


# ---------------------------------------------------------------- 보도 가의 은빛 전봇대

@prop('mouth_pole_silver', '보도 가의 은빛 쇠 전봇대. 높이 9.4 m. 노랑 검정 띠, 파란 보행자·자전거 표지, 길 쪽(-x)으로 뻗은 가로등, 발 디딤쇠와 전선관. 표지는 앞(-y)을 본다')
def _(p, far):
    p.far = far; n = 16 if far else 36; r = lambda z: .165 - .0055 * z
    p.mat('steel', '#ffffff', .5, .25, tex=paint('#83898a', 1801, 512, streak=.40, rust=.16, dirt=.40, edge=0, fade=.10)); p.mat('zinc', '#ffffff', .5, .35, tex=paint('#8d918f', 1802, 128, streak=.3, dirt=.3)); p.mat('back', '#ffffff', .5, .3, tex=paint('#8d9190', 1803, 128, streak=.4, dirt=.1)); p.mat('ink', '#ffffff', .6, tex=paint('#232322', 1804, 128, streak=.25, dirt=.30)); p.mat('gold', '#ffffff', .55, tex=paint('#b98a1c', 1805, 128, streak=.2, dirt=.35)); p.mat('lead', '#191b1d', .65); p.mat('lamp', '#ffffff', .45, .2, tex=paint('#6d7374', 1806, 128, streak=.2, dirt=.3)); p.mat('glass', '#cfcfc2', .15); p.mat('clay', '#ffffff', .35, tex=paint('#c0bdb2', 1807, 64, dirt=.3))
    cuts = [0, 3.0, 6.2, 9.4]
    for a, b in zip(cuts, cuts[1:]): p.lathe('steel', [(r(a), a), (r(b), b)], n=n, cap0=False, cap1=False); p.lathe('zinc', [(r(b), b - .05), (r(b) + .010, b - .045), (r(b) + .010, b + .0), (r(b), b + .005)], n=n, cap0=False, cap1=False)
    p.lathe('zinc', [(r(9.4) + .008, 9.38), (r(9.4) + .008, 9.42), (.05, 9.47), (.001, 9.475)], n=n, cap0=False)
    p.lathe('ink', [(r(.72) + .004, .72), (r(1.38) + .004, 1.38)], n=n, cap0=False, cap1=False)       # 노랑 세로 조각을 두른 검은 띠
    for i in range(8): a = i * math.tau / 8; wrapped(p, 'gold', r(1.05) + .009, a - .20, a + .20, .78, 1.32, 2 if far else 5)
    for z in (.70, 1.39): p.lathe('zinc', [(r(z), z - .012), (r(z) + .010, z - .010), (r(z) + .010, z + .010), (r(z), z + .012)], n=n, cap0=False, cap1=False)
    if not far:
        for i in range(17): z = 1.9 + i * .42; s = 1 if i % 2 else -1; p.path('zinc', [(s * r(z) * .7, r(z) * .7, z), (s * (r(z) * .7 + .10), r(z) * .7 + .10, z), (s * (r(z) * .7 + .10), r(z) * .7 + .10, z + .035)], .008, n=7, bend=.012)
    # 가로등: 완만히 올라가 앞으로 숙인 팔과 납작한 등
    z = 5.55; p.path('lamp', [(-r(z), 0, z), (-.55, 0, z + .42), (-1.15, 0, z + .60), (-1.62, 0, z + .62)], .027, n=8 if far else 16, bend=.32); [p.lathe('zinc', [(r(q), q - .04), (r(q) + .010, q - .04), (r(q) + .010, q + .04), (r(q), q + .04)], n=n, cap0=False, cap1=False) for q in (z, z - .32)]; p.seg('lamp', (-r(z), 0, z - .32), (-.52, 0, z + .37), .014, n=8)
    R = []
    for t, w, h in ((0, .035, .035), (.08, .060, .050), (.22, .100, .068), (.42, .118, .072), (.58, .095, .055), (.66, .040, .025)): a = np.linspace(0, math.tau, 12 if far else 26, endpoint=False); R.append(np.array([(-1.58 - t, w * math.cos(q), z + .63 + h * math.sin(q) * (1. if math.sin(q) > 0 else .45)) for q in a]))
    p.loft('lamp', R); p.loft('glass', [np.array([(-1.90 + e * math.cos(q) * 1.5, e * .8 * math.sin(q), z + .605 - dz) for q in np.linspace(0, math.tau, 12 if far else 26, endpoint=False)]) for e, dz in ((.115, .0), (.100, .030), (.060, .052), (.010, .058))])
    # 표지
    def go(d, k):
        s = 480 * k; d.ellipse([0, 0, s, s], fill=PALE); d.ellipse([.022 * s, .022 * s, .978 * s, .978 * s], fill=BLUE); person(d, s, .40, .33, .42, 1, PALE); person(d, s, .62, .40, .28, 1, PALE)
        for x in (.36, .64): d.ellipse([(x - .105) * s, .62 * s, (x + .105) * s, .83 * s], outline=PALE, width=int(.026 * s))
        for a, b in (((.36, .725), (.44, .61)), ((.44, .61), (.60, .61)), ((.60, .61), (.50, .725)), ((.50, .725), (.36, .725)), ((.50, .725), (.43, .59)), ((.64, .725), (.585, .565)), ((.585, .565), (.63, .555)), ((.40, .59), (.46, .59))): d.line([(a[0] * s, a[1] * s), (b[0] * s, b[1] * s)], fill=PALE, width=int(.024 * s))
    board(p, 'round', (480, 480), go, 1808, .10, .14); x = .45; A = np.linspace(0, math.tau, 24 if far else 60, endpoint=False); y = -.155; panel(p, far, [(x + .30 * math.cos(a), 3.05 + .30 * math.sin(a)) for a in A], y, .003, 'round', 'back')
    for q in (3.18, 2.92): p.box('zinc', .0, x + .20, y + .004, y + .020, q - .017, q + .017); p.lathe('zinc', [(r(q), q - .02), (r(q) + .006, q - .02), (r(q) + .006, q + .02), (r(q), q + .02)], n=n, cap0=False, cap1=False); bolts(p, 'zinc', [(x - .16, y - .001, q), (x + .16, y - .001, q)])
    # 전선관, 접속함, 완금과 애자, 번호표
    p.path('steel', [(-.05, -.175, .0), (-.05, -.172, 2.2), (-.05, -.150, 5.2), (-.05, -.130, 7.2)], .024, n=8 if far else 14, bend=.2); p.path('lead', [(-.05, -.130, 7.15), (-.06, -.16, 7.45), (.02, -.17, 7.3), (.05, -.14, 7.75)], .012, n=6, bend=.10)
    for q in (.35, 1.7, 3.6, 5.0, 6.6): p.lathe('zinc', [(r(q), q), (r(q) + .006, q), (r(q) + .006, q + .022), (r(q), q + .022)], n=n, cap0=False, cap1=False); p.rbox('zinc', -.085, -.015, -.205 + .005 * q, -r(q) + .01, q, q + .022, r=.002, seg=1)
    for q, w in ((8.75, .62), (7.95, .42)):
        p.rbox('zinc', -w, w, -r(q) - .055, -r(q), q - .035, q + .035, r=.004, seg=1)
        for u in (-w + .06, 0, w - .06): p.lathe_at('clay', u, -r(q) - .028, q + .035, [(.012, 0), (.012, .03), (.034, .034), (.038, .050), (.024, .060), (.036, .068), (.034, .084), (.020, .094), (.020, .108), (.001, .112)], 8 if far else 18)
    p.rbox('ink', -.13, .13, r(6.6) - .02, r(6.6) + .15, 6.35, 6.75, r=.03, seg=1 if far else 3)
    def tag(d, k): d.rectangle([0, 0, 110 * k, 340 * k], fill='#d2d1c7'); column(d, k, '坂下幹', 55, 54, 62, '#2a3340', .8); word(d, k, '12', 55, 272, 66, '#2a3340', .8)
    board(p, 'tag', (110, 340), tag, 1809, .1, .25)
    for q in (2.0,): wrapped(p, 'tag', r(q) + .006, .35, 1.02, q, q + .33, 2 if far else 6)


@prop('mouth_pole_flags', '은빛 전봇대의 뒤쪽(동쪽)에 다는 노란 현수막 「坂みち 気をつけて」와 주차 금지, 보행자 표지. mouth_pole_silver 와 같은 자리에 놓고 앞(-y)이 동쪽을 본다. 길은 +x')
def _(p, far):
    p.far = far; n = 16 if far else 36; r = lambda z: .165 - .0055 * z; p.mat('zinc', '#ffffff', .5, .35, tex=paint('#8d918f', 1831, 128, streak=.3, dirt=.3)); p.mat('back', '#ffffff', .5, .3, tex=paint('#8d9190', 1832, 128, streak=.4, dirt=.1))
    def cloth(d, k): d.rectangle([0, 0, 360 * k, 1900 * k], fill='#c79c22'); d.rectangle([0, 0, 360 * k, 60 * k], fill='#9c2f26'); d.rectangle([0, 1840 * k, 360 * k, 1900 * k], fill='#9c2f26'); column(d, k, '坂みち', 180, 230, 230, '#8e2a22', 5); column(d, k, '気をつけて', 180, 960, 170, '#2c3038', 3)
    p.mat('cloth', '#ffffff', .85, tex=wear(supersample((360, 1900), cloth, 1), 1833, .22, .30), double=True); m, j = (3, 6) if far else (14, 60); V, UV, F = [], [], []; rng = np.random.default_rng(1834); ph = rng.uniform(0, 6, 3)
    for b in range(j + 1):
        for a in range(m + 1): u, v = a / m, b / j; sag = math.sin(math.pi * v); V.append((-.39 + .36 * u - .012 * sag * (1 - 2 * u) , -.215 - .030 * sag * math.sin(math.pi * u) - .008 * math.sin(v * 21 + ph[0] + u * 3) * sag, 4.30 - 1.88 * v)); UV.append((u, v))
    for b in range(j):
        for a in range(m): q = b * (m + 1) + a; F += [q, q + m + 1, q + m + 2, q, q + m + 2, q + 1]
    p.add('cloth', V, F, UV, smooth=True)
    for z in (4.31, 2.41): p.seg('zinc', (.02, -.205, z), (-.42, -.205, z), .010, n=6 if far else 12); p.lathe('zinc', [(r(z), z - .02), (r(z) + .006, z - .02), (r(z) + .006, z + .02), (r(z), z + .02)], n=n, cap0=False, cap1=False); p.bar('zinc', (0, -r(z), z), (0, -.205, z), .02, .02)
    def stop(d, k):
        s = 480 * k; d.ellipse([0, 0, s, s], fill='#a62a26'); d.ellipse([.10 * s, .10 * s, .90 * s, .90 * s], fill=BLUE); d.line([(.20 * s, .20 * s), (.80 * s, .80 * s)], fill='#a62a26', width=int(.10 * s))
    def walk(d, k): s = 480 * k; d.ellipse([0, 0, s, s], fill=PALE); d.ellipse([.022 * s, .022 * s, .978 * s, .978 * s], fill=BLUE); person(d, s, .40, .50, .62, 1, PALE); person(d, s, .69, .60, .40, 1, PALE); d.line([(.535 * s, .485 * s), (.60 * s, .575 * s)], fill=PALE, width=int(.034 * s))
    board(p, 'stop', (480, 480), stop, 1835, .12, .16); board(p, 'walk', (480, 480), walk, 1836, .10, .14); A = np.linspace(0, math.tau, 24 if far else 60, endpoint=False); x = .45
    for z, m in ((3.62, 'stop'), (2.96, 'walk')):
        panel(p, far, [(x + .30 * math.cos(a), z + .30 * math.sin(a)) for a in A], -.155, .003, m, 'back')
        for q in (z - .13, z + .13): p.box('zinc', .0, x + .20, -.151, -.135, q - .017, q + .017); p.lathe('zinc', [(r(q), q - .02), (r(q) + .006, q - .02), (r(q) + .006, q + .02), (r(q), q + .02)], n=n, cap0=False, cap1=False); bolts(p, 'zinc', [(x - .16, -.156, q), (x + .16, -.156, q)])


# ---------------------------------------------------------------- 바닥과 연석

@prop('mouth_manhole_sea', '바다 그림을 넣은 하늘빛 맨홀 덮개. 지름 0.64 m, 두께 9 mm. 물결과 등대, 갈매기. 그림은 지어냈다')
def _(p, far):
    def go(d, k):
        s = 640 * k; C = lambda r, f: d.ellipse([s / 2 - r * k, s / 2 - r * k, s / 2 + r * k, s / 2 + r * k], fill=f); C(320, '#8a8f8f'); C(300, '#a9bcc4'); C(262, '#6f7b80'); C(252, '#a3b9c4')
        for i in range(24): a = i * math.tau / 24; x, y = 320 + 281 * math.cos(a), 320 + 281 * math.sin(a); d.ellipse([(x - 9) * k, (y - 9) * k, (x + 9) * k, (y + 9) * k], fill='#c9d0cf')
        for j in range(5):
            y = 380 + j * 34; w = math.sqrt(max(0, 246 ** 2 - (y - 320) ** 2)); n = int(2 * w / 52)
            for i in range(n): x = 320 - w + 8 + i * 2 * w / n; d.arc([x * k, (y - 20) * k, (x + 56) * k, (y + 24) * k], 190, 350, fill='#dbe1df' if j % 2 else '#56788a', width=8 * k)
        d.polygon([(296 * k, 356 * k), (308 * k, 190 * k), (348 * k, 190 * k), (360 * k, 356 * k)], fill='#d4d8d4'); d.rectangle([302 * k, 250 * k, 354 * k, 276 * k], fill='#6f7b80'); d.rectangle([304 * k, 158 * k, 352 * k, 192 * k], fill='#6f7b80'); d.polygon([(298 * k, 158 * k), (328 * k, 128 * k), (358 * k, 158 * k)], fill='#d4d8d4')
        for x, y in ((190, 220), (440, 200), (470, 270)): d.arc([(x - 40) * k, (y - 12) * k, x * k, (y + 26) * k], 200, 340, fill='#eceeea', width=8 * k); d.arc([x * k, (y - 12) * k, (x + 40) * k, (y + 26) * k], 200, 340, fill='#eceeea', width=8 * k)
        word(d, k, 'うしお', 320, 512, 44, '#eceeea', 1.5)
    base = supersample((640, 640), go, 2); a = np.asarray(wear(base, 1811, .02, .24), float) * .62; g = np.asarray(base.convert('L'), float); e = np.gradient(g, axis=0) + np.gradient(g, axis=1); a *= (1 + np.clip(e / 90, -.35, .35))[..., None]; rng = np.random.default_rng(1812); a *= (.80 + .32 * noise(640, 640, 60, rng))[..., None]; p.mat('lid', '#ffffff', .55, .15, tex=Image.fromarray(a.clip(0, 255).astype(np.uint8))); p.mat('rim', '#ffffff', .6, .3, tex=paint('#565a59', 1813, 128, dirt=.5, rust=.2, streak=0)); n = 24 if far else 64
    p.disc('lid', 0, 0, .0075, .295, n=n); p.lathe('rim', [(.322, .001), (.320, .008), (.304, .009), (.302, .004), (.297, .004), (.295, .0075)], n=n, cap0=False, cap1=False)
    p.mat('hole', '#111313', .9); [p.box('hole', x - .016, x + .016, y - .008, y + .008, .0074, .0082) for x, y in ((-.235, 0), (.235, 0))]


@prop('mouth_kerb_marker', '연석 끝에 붙인 주황 반사판. 0.13×0.09 m, 두께 2 cm')
def _(p, far):
    p.mat('case', '#ffffff', .5, tex=paint('#b5b3a9', 1821, 64, dirt=.4)); p.rbox('case', -.065, .065, -.045, .045, 0, .020, r=.008, seg=1 if far else 3)
    def go(d, k): d.rectangle([0, 0, 110 * k, 70 * k], fill='#c4641a'); [d.line([(i * 10 * k, 0), (i * 10 * k + 40 * k, 70 * k)], fill='#dc8436', width=k * 2) for i in range(-4, 12)]
    board(p, 'glow', (110, 70), go, 1822, .06, .25); p.rbox('glow', -.055, .055, -.036, .036, .014, .024, r=.004, seg=1 if far else 2)


@prop('mouth_deck_note', '육교 옆면에 찍은 작은 도장 기록. 폭 0.95 m, 높이 0.52 m. 벽면이 y=0, 가운데가 원점. 글은 지어냈다', far=False)
def _(p, far):
    k = 3; im = Image.new('RGBA', (950 * k, 520 * k), (74, 78, 82, 0)); d = ImageDraw.Draw(im); ink = (74, 78, 82, 235)
    for i, (a, b) in enumerate((('橋 名', '山手小径歩道橋'), ('塗 装', '２０１４年３月'), ('下 塗', '防錆ペイント　二回'), ('中 塗', '白　一回'), ('上 塗', '白　一回'), ('面 積', '三百六十平方メートル'))): y = 50 + i * 82; word(d, k, a, 110, y, 50, ink, .6); word(d, k, b, 250, y, 50, ink, .6, wide=660, anchor='lm')
    p.mat('ink', '#ffffff', .6, tex=im.resize((950, 520), Image.LANCZOS), mask=True); p.face('ink', (-.475, -.004, -.26), X, Z, .95, .52, fit=True)
