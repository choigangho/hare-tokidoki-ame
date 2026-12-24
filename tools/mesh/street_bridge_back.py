"""육교 북쪽 끝(N247)의 집 뒷면과 계단 밑 물건: 노란 세로 간판, 계량기 기둥, 남천과 물통 나무, 문 옆 뾰족한 풀, 번지판, 기운 노란 막대, 창 환풍기, 음료 상자와 검은 울타리, 붉은 철제함.

모양과 비례는 N247 거리 사진에서 읽었다. 글과 그림은 모두 지어냈다.
"""
import math
import numpy as np
from PIL import Image
from street_bridge import board, bolts
from street_lib import noise, paint, prop, supersample
from street_mid import screw
from street_mouth import column, word
from street_plants import Plant, glazed, soil
from street_shop import crate
from street_signs import rounded

X, Y, Z = np.eye(3)


@prop('mouth_market_totem', '흰 받침에 세운 노란 세로 간판 「坂下日曜市」. 폭 0.42 m, 높이 1.42 m, 양면. 바닥 가운데가 원점')
def _(p, far):
    p.far = far; s = 1 if far else 3; p.mat('white', '#ffffff', .55, tex=paint('#bcbbb2', 1851, 256, streak=.25, dirt=.45, rust=.03)); p.mat('bolt', '#77797a', .5, .4)
    def art(d, k):
        w, h = 380, 1240
        for i in range(62): t = i / 61; d.rectangle([0, i * 20 * k, w * k, (i + 1) * 20 * k], fill=tuple(int(a + (b - a) * t) for a, b in zip((214, 190, 58), (208, 150, 44))))
        d.rectangle([0, 0, w * k, 96 * k], fill='#5f7a3c'); word(d, k, 'まいつき第二日曜', 190, 48, 38, '#ebe6cf', .8, wide=340); column(d, k, '坂下日曜市', 190, 190, 118, '#2c4a35', 3.5, 1.06)
        d.rectangle([0, 770 * k, w * k, 960 * k], fill='#3f7890'); d.polygon([(0, 960 * k), (0, 880 * k), (90 * k, 812 * k), (170 * k, 868 * k), (270 * k, 792 * k), (w * k, 880 * k), (w * k, 960 * k)], fill='#5f7a3c')
        for x, y, r, c in ((70, 1010, 34, '#c4501f'), (140, 1024, 26, '#a8322b'), (200, 1006, 36, '#d3a32a'), (270, 1022, 28, '#6d8a40'), (328, 1010, 32, '#c4501f')): d.ellipse([(x - r) * k, (y - r) * k, (x + r) * k, (y + r) * k], fill=c)
        word(d, k, 'やさい・干物・花', 190, 1092, 42, '#4a2a1c', 1, wide=340); word(d, k, '朝八時より　石段下にて', 190, 1160, 32, '#4a2a1c', .5, wide=340)
    board(p, 'art', (380, 1240), art, 1852, .16, .20); p.rbox('white', -.32, .32, -.23, .23, 0, .055, r=.018, seg=s); p.rbox('white', -.25, .25, -.10, .10, .05, .13, r=.02, seg=s)
    p.rbox('white', -.212, .212, -.030, .030, .12, 1.42, r=.012, seg=s); p.face('art', (-.19, -.0312, .15), X, Z, .38, 1.24, fit=True); p.face('art', (.19, .0312, .15), -X, Z, .38, 1.24, fit=True)
    bolts(p, 'bolt', [(x, -.1005, .09) for x in (-.20, .20)], .008)
    if not far: [p.lathe_at('bolt', x, y, .054, [(.016, 0), (.016, .006), (.009, .012), (.001, .012)], 8) for x in (-.27, .27) for y in (-.18, .18)]


@prop('mouth_meter_stand', '흰 벽 앞의 잿빛 계량기함과 아래로 내린 관. 폭 0.34 m, 높이 1.42 m. 유리창과 비 가림, 바닥 흰 덮개와 검은 호스. 벽면이 y=0, 바닥이 원점')
def _(p, far):
    p.far = far; s = 1 if far else 4; n = 7 if far else 14; p.mat('case', '#ffffff', .5, .1, tex=paint('#5f625e', 1861, 256, streak=.35, rust=.18, dirt=.45)); p.mat('white', '#ffffff', .5, tex=paint('#b6b4aa', 1862, 256, streak=.35, dirt=.5)); p.mat('pipe', '#ffffff', .5, .2, tex=paint('#8a8c87', 1863, 128, streak=.3, rust=.2, dirt=.4)); p.mat('hose', '#1b1c1d', .6); p.mat('zinc', '#7f8380', .5, .4)
    def dial(d, k):
        d.rectangle([0, 0, 240 * k, 240 * k], fill='#22282a'); d.ellipse([30 * k, 20 * k, 210 * k, 200 * k], fill='#b9bab0'); d.rectangle([68 * k, 66 * k, 172 * k, 98 * k], fill='#1c1f20'); [d.rectangle([(73 + i * 20) * k, 70 * k, (88 + i * 20) * k, 94 * k], fill='#d6d5ca' if i < 4 else '#b5493c') for i in range(5)]; word(d, k, 'kWh', 120, 128, 24, '#33383a', .4); d.rectangle([58 * k, 146 * k, 182 * k, 152 * k], fill='#7c7f7c'); d.line([(40 * k, 0), (150 * k, 240 * k)], fill='#3c4649', width=16 * k)
    board(p, 'glass', (240, 240), dial, 1864, .05, .25); p.rbox('case', -.17, .17, -.17, 0, .98, 1.36, r=.022, seg=s); p.rbox('case', -.19, .19, -.205, 0, 1.345, 1.385, r=.012, seg=s); p.rbox('case', -.125, .125, -.182, -.165, 1.055, 1.305, r=.010, seg=2); p.face('glass', (-.105, -.1828, 1.075), X, Z, .21, .21, fit=True); bolts(p, 'zinc', [(x, -.1705, z) for x in (-.15, .15) for z in (1.0, 1.32)], .006)
    p.lathe_at('pipe', 0, -.085, .93, [(.026, 0), (.036, .004), (.036, .05)], n); p.path('pipe', [(0, -.085, .97), (0, -.085, .18), (.10, -.085, .10), (.10, -.085, .02)], .021, n=n, bend=.07)
    for z in (.32, .74): p.rbox('zinc', -.045, .045, -.11, -.0, z, z + .024, r=.003, seg=1)
    p.rbox('white', -.02, .24, -.26, -.02, 0, .10, r=.03, seg=s); p.path('white', [(.11, -.14, .09), (.11, -.14, .20), (.24, -.10, .20), (.24, -.05, .02)], .026, n=n, bend=.06)
    p.path('hose', [(-.05, -.12, .99), (-.07, -.17, .70), (-.03, -.16, .30), (-.10, -.30, .02), (-.02, -.42, .012), (.20, -.38, .012), (.36, -.20, .012)], .010, n=5 if far else 8, bend=.12)


def nandina(q, base, height, seed, canes, red):
    """가는 줄기 끝에 층층이 퍼지는 남천. 잎 색은 그림의 꽃 칸에서 붉은 것을 섞어 쓴다."""
    rng = np.random.default_rng(seed)
    for i in range(canes):
        a = i * 2.39996; lean = np.array((math.cos(a), math.sin(a), 0)); h = height * rng.uniform(.62, 1.); q.stem([lean * .025 + (0, 0, base - .02), lean * .06 + (0, 0, base + h * .5), lean * (.10 + .10 * rng.random()) + (0, 0, base + h)], .006, 1)
        for j in range(5 if q.far else 9):
            t = .30 + .70 * (j + .5) / 9 if not q.far else .35 + .65 * (j + .5) / 5; b = a + j * 2.4; root = lean * (.03 + .12 * t) + np.array((0, 0, base + h * t)); d = np.array((math.cos(b), math.sin(b), .35)); L = .20 * (1.15 - .5 * t) * rng.uniform(.8, 1.2); tip = root + d * L; q.stem([root, root + d * L * .6 + (0, 0, .02), tip], .0022, 7 if red else 1)
            for m in range(5 if q.far else 11):
                u = .30 + .70 * m / (4 if q.far else 10); c = root + d * L * u; side = np.cross(d, (0, 0, 1.)) * (1 if m % 2 else -1); hot = red and rng.random() < .22 + .42 * t; q.leaf(c, side * .9 + d * .6 + (0, 0, rng.uniform(-.25, .2)), (0, 0, 1), .072 * rng.uniform(.8, 1.25) * (1.35 if q.far else 1), .027 * (1.35 if q.far else 1), .55, .25, 0 if hot else int(rng.choice([0, 1, 5, 7] if red else [1, 2, 3])), 2 if hot else 0, 'broad', 2 if q.far else 4)


@prop('mouth_nandina_pot', '남색 유약 화분의 붉은 남천. 높이 1.25 m, 폭 0.70 m')
def _(p, far): p.far = far; top = glazed(p, far, .20, .34, '#232a52', 1871); nandina(Plant(p, far, 1872), top, .92, 1873, 6 if far else 8, True)


@prop('mouth_white_tub', '흰 화분의 성긴 나무와 검은 화분의 풀. 폭 0.75 m, 높이 1.35 m')
def _(p, far):
    p.far = far; top = glazed(p, far, .18, .24, '#b9b8b0', 1881, 1.04); q = Plant(p, far, 1882); rng = np.random.default_rng(1883); q.stem([(0, 0, top - .02), (.03, .01, top + .35), (.00, .02, top + .70)], .013, 1)
    for i in range(6 if far else 10):
        a = i * 2.39996; d = np.array((math.cos(a), math.sin(a), .7 + .5 * rng.random())); root = np.array((.015, .015, top + .35 + .035 * i)); tip = root + d * (.30 - .012 * i); q.stem([root, root + d * .15 + (0, 0, .02), tip], .004, 1)
        for e in q.dirs(5 if far else 11, -.1, 1.): q.leaf(tip - d * rng.uniform(0, .16) + e * .02, e + d * .4, (0, 0, 1), .070, .032, .6, .25, int(rng.choice([1, 2, 3, 6])), 0, 'broad', 2 if far else 4)
    with p.at(.34, -.05, 0):
        t2 = .16; p.mat('black', '#ffffff', .5, tex=paint('#23272a', 1884, 128, dirt=.4)); p.lathe('black', [(.085, 0), (.115, t2), (.122, t2 + .005), (.122, t2 + .02), (.108, t2 + .02), (.100, t2 - .02)], n=12 if far else 28, cap1=False); soil(p, .10, t2 - .01); g = Plant(p, far, 1885)
        for i in range(24 if far else 46): a = i * 2.39996; g.leaf((math.cos(a) * .03, math.sin(a) * .03, t2 - .01), (math.cos(a), math.sin(a), 1.1 + rng.random()), (0, 0, 1), rng.uniform(.16, .30), .016, 1.3, .4, int(rng.choice([0, 1, 4, 6])), 1, 'blade', 5)


@prop('mouth_spiky_plant', '벽 밑 틈에서 자란 유카. 폭 0.85 m, 높이 0.62 m. 밑에 마른 잎이 처졌다')
def _(p, far):
    p.far = far; q = Plant(p, far, 1891); rng = np.random.default_rng(1892); n = 22 if far else 44
    for i in range(n):
        k = i / n; a = i * 2.39996 + rng.uniform(-.2, .2); up = .12 + 1.9 * k; L = rng.uniform(.40, .56) * (1 - .15 * k); q.leaf((math.cos(a) * .03, math.sin(a) * .03, .05 + .10 * k), (math.cos(a), math.sin(a), up), (0, 0, 1) if k < .8 else (-math.cos(a), -math.sin(a), .5), L, .046, .35 * (1 - k), .75, int(rng.choice([0, 4, 6, 0])), 1, 'blade', 6)
    for i in range(12): a = i * 2.1; q.leaf((math.cos(a) * .04, math.sin(a) * .04, .07), (math.cos(a), math.sin(a), .1), (0, 0, 1), rng.uniform(.20, .32), .036, 1.1, .5, 7, 1, 'blade', 5)
    q.stem([(0, 0, -.03), (0, 0, .16)], .034, 1); p.mat('soil', '#ffffff', 1., tex=paint('#4a4034', 1893, 128, streak=0, dirt=.2)); p.lathe('soil', [(.20, -.02), (.17, .012), (.09, .034), (.001, .042)], n=10 if far else 22, cap0=False)


@prop('mouth_town_red', '벽 모서리의 붉은 세로 번지판 「坂下一丁目 5」. 0.12×0.62 m. 벽면이 y=0, 가운데가 원점')
def _(p, far):
    p.far = far
    def go(d, k): d.rounded_rectangle([0, 0, 120 * k, 620 * k], 8 * k, fill='#7d2c26'); d.rounded_rectangle([7 * k, 7 * k, 113 * k, 613 * k], 6 * k, outline='#cfc3b4', width=3 * k); column(d, k, '坂下一丁目', 60, 78, 74, '#ded4c6', 1, 1.12); word(d, k, '5', 60, 548, 84, '#ded4c6', 1.4)
    board(p, 'plate', (120, 620), go, 1901, .22, .35, .25); p.mat('edge', '#5a221d', .6); p.mat('nail', '#7a6a58', .5, .4); p.rbox('edge', -.060, .060, -.007, 0, -.31, .31, r=.003, seg=1); p.face('plate', (-.059, -.0075, -.309), X, Z, .118, .618, fit=True); bolts(p, 'nail', [(0, -.0076, z) for z in (-.298, .298)], .005)


@prop('mouth_twin_posts', '보도에 비스듬히 선 노란 쇠 막대 한 쌍. 높이 1.95 m, 발치 사이 0.36 m. 왼쪽이 더 기울었다. 발치의 콘크리트까지')
def _(p, far):
    p.mat('gold', '#ffffff', .55, tex=paint('#c0921f', 1911, 512, streak=.30, rust=.25, dirt=.40, edge=.05, fade=.10)); p.mat('cap', '#ffffff', .6, tex=paint('#8d7a35', 1912, 64, dirt=.4)); p.mat('footing', '#ffffff', .95, tex=paint('#86837a', 1913, 128, dirt=.5, streak=0)); n = 10 if far else 24; r = .045
    for x, roll in ((-.18, -7.), (.18, -3.5)):
        p.lathe_at('footing', x, 0, -.02, [(.13, 0), (.12, .035), (.055, .050), (r, .055)], n)
        with p.at(x, 0, 0, roll=roll): p.lathe('gold', [(r, -.05), (r, 1.93)], n=n, cap0=False, cap1=False); p.lathe('cap', [(r + .002, 1.915), (r + .002, 1.935), (r * .7, 1.955), (.001, 1.96)], n=n, cap0=False)


@prop('mouth_window_fan', '창 위칸에 끼운 흰 환풍기. 폭 0.36 m, 높이 0.30 m, 앞으로 0.16 m. 유리 면이 y=0, 가운데가 원점')
def _(p, far):
    s = 1 if far else 3; p.mat('white', '#ffffff', .5, tex=paint('#b7b5aa', 1921, 256, streak=.35, dirt=.45, rust=.06)); p.mat('gap', '#121314', .9); p.mat('soot', '#ffffff', .6, tex=paint('#4d4a45', 1922, 128, streak=.5, dirt=.5)); p.rbox('soot', -.21, .21, -.015, 0, -.20, .19, r=.004, seg=1); p.box('gap', -.150, .150, -.10, -.012, -.120, .125)
    for x in (-.165, .165): p.rbox('white', x - .015, x + .015, -.150, 0, -.14, .15, r=.006, seg=s)
    p.rbox('white', -.18, .18, -.165, 0, .135, .160, r=.008, seg=s); p.rbox('soot', -.18, .18, -.110, 0, -.155, -.130, r=.006, seg=s)
    for i in range(5):
        with p.at(0, -.115, -.100 + i * .050, pitch=32): p.box('white', -.150, .150, -.036, .036, -.0025, .0025)


# ---------------------------------------------------------------- 계단 밑

@prop('mouth_crate_orange', '빛바랜 주황 음료 상자. 폭 0.45 m, 높이 0.30 m. crate 와 같은 크기라 0.30 m 간격으로 쌓는다')
def _(p, far): crate(p, far, '#a3532c', 1931, False)


@prop('mouth_crate_blue', '파란 음료 상자. crate 와 같은 크기')
def _(p, far): crate(p, far, '#1f5f77', 1935, False)


@prop('mouth_black_cage', '계단 밑을 막은 검은 쇠 울타리와 쪽문. 길이 2.40 m(가운데가 원점), 높이 0.98 m. 가는 살이 촘촘하고 오른쪽 문에 자물쇠가 걸렸다. 앞이 -y')
def _(p, far):
    n = 5 if far else 8; p.mat('iron', '#ffffff', .55, .2, tex=paint('#202325', 1941, 256, streak=.25, rust=.30, dirt=.30, edge=.05)); p.mat('brass', '#8a6d3c', .4, .4); p.mat('zinc', '#6d7171', .5, .4)
    def leaf(a, b, y=0.):
        for z in (.10, .52, .94): p.bar('iron', (a, y, z), (b, y, z), .028, .028)
        m = round((b - a) / (.16 if far else .075)); [p.seg('iron', (a + (b - a) * i / m, y, .10), (a + (b - a) * i / m, y, .94), .0055, n=n) for i in range(1, m)]
    for x in (-1.2, .28, 1.2): p.rbox('iron', x - .024, x + .024, -.024, .024, -.02, .99, r=.004, seg=1); p.rbox('iron', x - .06, x + .06, -.06, .06, -.02, .006, r=.003, seg=1)
    leaf(-1.176, .256); leaf(.33, 1.15, -.012); [p.bar('iron', (x, -.012, .10), (x, -.012, .94), .028, .028) for x in (.34, 1.14)]
    if not far:
        for z in (.24, .80): p.seg('zinc', (1.172, -.030, z - .04), (1.172, -.030, z + .04), .010, n=10)
        p.ring('zinc', (.31, -.045, .565), .020, .004, axis='y', n=16, m=6); p.rbox('brass', .285, .335, -.056, -.034, .515, .562, r=.006, seg=2); p.bar('zinc', (.24, -.034, .60), (.40, -.034, .60), .010, .025)


@prop('mouth_red_locker', '계단 밑의 바랜 붉은 철제함. 폭 0.86 m, 깊이 0.48 m, 높이 1.22 m. 문 두 짝과 손잡이. 앞이 -y')
def _(p, far):
    s = 1 if far else 3; p.mat('red', '#ffffff', .55, .05, tex=paint('#7c2f28', 1951, 512, streak=.35, rust=.22, dirt=.40, edge=.06, fade=.16)); p.mat('gap', '#150c0b', .9); p.mat('zinc', '#7b7d79', .45, .4); p.mat('foot', '#ffffff', .9, tex=paint('#77746b', 1952, 128, dirt=.5)); W, D, H = .43, .48, 1.22
    for x in (-.32, .32): p.rbox('foot', x - .09, x + .09, -D + .03, -.03, 0, .09, r=.01, seg=1)
    p.rbox('red', -W, W, -D, 0, .09, H, r=.010, seg=s); p.rbox('red', -W - .02, W + .02, -D - .03, .0, H - .01, H + .022, r=.008, seg=s)
    for a, b in ((-W + .02, -.006), (.006, W - .02)):
        p.box('gap', a - .005, b + .005, -D - .001, -D + .002, .125, H - .035); p.rbox('red', a, b, -D - .016, -D, .13, H - .04, r=.006, seg=s); p.rbox('red', a + .05, b - .05, -D - .021, -D - .012, .20, H - .11, r=.006, seg=1)
        if not far: x = a if a < 0 else b; [p.seg('zinc', (x, -D - .012, z - .035), (x, -D - .012, z + .035), .008, n=8) for z in (.28, 1.02)]
    p.rbox('zinc', .025, .050, -D - .040, -D - .014, .60, .76, r=.006, seg=2); p.rbox('zinc', .020, .056, -D - .020, -D - .014, .56, .80, r=.003, seg=1)
    def note(d, k): d.rectangle([0, 0, 300 * k, 120 * k], fill='#cdc8b8'); word(d, k, '清掃用具', 150, 60, 62, '#4a3a34', 1)
    board(p, 'note', (300, 120), note, 1953, .15, .35, .1); p.box('note', -.32, -.12, -D - .0222, -D - .020, .92, 1.0, fit=('-y',))
