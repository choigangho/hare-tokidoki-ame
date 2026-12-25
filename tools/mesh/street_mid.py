"""상점가 가운데(N277)의 물건: 철판구이집 앞 그림 입간판과 줄 기둥, 자료관 앞 안내판·궤짝·전단판·발판, 벽에 단 간판.

모양과 비례는 N277 거리 사진에서 읽었다. 글과 그림은 새로 그렸고 실제 상호와 이름은 넣지 않는다.
"""
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from street_lib import noise, paint, prop, supersample
from street_mouth import column, word
from street_signs import panel, rounded, wear


def wood(base, seed, w=256, h=512, dirt=.35, worn=.25):
    """세로로 흐르는 나뭇결. 모서리는 손이 닿아 밝고 아래는 때가 탄다."""
    rng = np.random.default_rng(seed); y, x = np.mgrid[0:h, 0:w]; c = np.array([int(base[i:i + 2], 16) for i in (1, 3, 5)], float)
    bend = (noise(w, h, 120, rng) - .5) * 7; u = np.clip(x + bend, 0, w - 1).astype(int)
    line = np.asarray(Image.fromarray((rng.random((3, w // 2)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), float) / 255
    grain = np.take_along_axis(line, u, 1); fine = np.asarray(Image.fromarray((rng.random((h // 24, w)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), float) / 255
    a = c * (.74 + .36 * grain + .16 * fine)[..., None]
    e = np.minimum(np.minimum(x, w - 1 - x) / w, np.minimum(y, h - 1 - y) / h); k = (np.exp(-e * 40) * worn * noise(w, h, 24, rng))[..., None]; a = a * (1 - k) + np.array([176, 150, 118]) * k
    d = (np.clip((y / h - .72) / .28, 0, 1) ** 1.5 * dirt * (.4 + noise(w, h, 20, rng)))[..., None]; a = a * (1 - d) + np.array([84, 74, 60]) * d
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def alloy(p, seed, name='alloy'):
    return p.mat(name, '#ffffff', .38, .55, tex=paint('#a9acab', seed, 128, streak=.12, dirt=.35, edge=.05, fade=.08))


def screw(p, mat, x, y, z, r=.005):
    with p.at(x, y, z, pitch=90): p.lathe(mat, [(r, 0), (r * .9, .002), (r * .4, .003)], n=8, cap0=False)


# ---------------------------------------------------------------- 철판구이집 앞

def okonomi(size, seed):
    """접시에 담은 철판구이. 반죽, 소스, 마요네즈 줄, 파래, 가다랑어포를 겹친다."""
    s = size * 2; rng = np.random.default_rng(seed); im = Image.new('RGBA', (s, s), (0, 0, 0, 0)); d = ImageDraw.Draw(im, 'RGBA')
    def el(x, y, a, b, c): d.ellipse([(.5 + x - a) * s, (.5 + y - b) * s, (.5 + x + a) * s, (.5 + y + b) * s], fill=c)
    el(.01, .07, .47, .33, (96, 60, 14, 90)); el(0, .02, .47, .33, '#37302c'); el(0, .005, .455, .315, '#4a423c'); el(0, .015, .40, .27, '#2b2522')
    el(0, .035, .345, .235, '#8a5a26'); el(0, .0, .345, .232, '#c98f45'); el(0, -.008, .325, .215, '#6e2f14')
    for _ in range(160):
        a, r = rng.uniform(0, 6.28), math.sqrt(rng.random()); el(.31 * r * math.cos(a), -.01 + .20 * r * math.sin(a), rng.uniform(.006, .022), rng.uniform(.004, .013), ((132, 58, 24, 170), (88, 34, 14, 180), (170, 92, 40, 140))[rng.integers(3)])
    for i in range(9):
        x = -.27 + i * .0675; b = .195 * math.sqrt(max(0, 1 - (x / .325) ** 2)); d.line([((.5 + x + .010 * math.sin(t * 9 + i)) * s, (.49 + t * b) * s) for t in np.linspace(-1, 1, 24)], fill='#efe3bd', width=int(.011 * s))
    for _ in range(260):
        a, r = rng.uniform(0, 6.28), math.sqrt(rng.random()) * .85; x, y, q = .30 * r * math.cos(a), -.01 + .19 * r * math.sin(a), rng.uniform(.003, .008); el(x, y, q, q * .7, ('#3f6a2a', '#577f36', '#2f5222')[rng.integers(3)])
    for _ in range(26):
        a, r = rng.uniform(0, 6.28), rng.random() * .13; x, y, t = r * math.cos(a), -.03 + r * .6 * math.sin(a), rng.uniform(0, 3.1); L = rng.uniform(.03, .065); u = [(.5 + x + L * math.cos(t + q) * m) * s if i % 2 == 0 else (.5 + y + L * .6 * math.sin(t + q) * m) * s for q, m in ((0, 1), (1.4, .35), (3.14, 1), (4.5, .35)) for i in (0, 1)]; d.polygon(u, fill=((214, 160, 120, 235), (196, 134, 98, 235), (230, 184, 146, 235))[rng.integers(3)])
    d.arc([.06 * s, .19 * s, .94 * s, .82 * s], 195, 265, fill=(210, 200, 188, 160), width=int(.008 * s))
    return im.resize((size, size), Image.LANCZOS)


@prop('mouth_poster_stand', '알루미늄 틀 그림 입간판(노란 철판구이 그림). 폭 0.62 m, 높이 1.20 m. 뒷다리로 기대 선다')
def _(p, far):
    W = Image.new('RGB', (512, 768), '#dfa72e'); d = ImageDraw.Draw(W); rng = np.random.default_rng(301)
    for i in range(768): d.line([(0, i), (512, i)], fill=tuple(int(a + (b - a) * i / 768) for a, b in zip((230, 178, 60), (214, 154, 36))))
    word(d, 1, '海の町の いつもの一枚', 256, 74, 37, '#4a2f14', 1, wide=420); d.ellipse([34, 122, 178, 178], outline='#8c3a1c', width=4); word(d, 1, '焼きたて', 106, 150, 27, '#8c3a1c', 1)
    for x, y, L in ((370, 170, 104), (384, 192, 86), (42, 440, 74), (396, 452, 80)): d.line([(x, y), (x + L, y)], fill='#7d5a24', width=3)
    dish = okonomi(420, 302); W.paste(dish, (46, 150), dish); word(d, 1, '牡蠣入り', 256, 592, 108, '#f3ead4', 2, wide=430); word(d, 1, 'ともしび焼', 256, 694, 70, '#f3ead4', 1, wide=430)
    p.mat('art', '#ffffff', .30, tex=wear(W, 303, .08, .14)); alloy(p, 304); p.mat('back', '#6d706f', .7); p.mat('rubber', '#1c1d1e', .9); p.mat('corner', '#c3c5c3', .35, .3); t = 9
    with p.at(0, -.05, 1.19, pitch=-t):
        p.box('art', -.285, .285, -.010, .004, -.885, -.020, fit=('-y',), mats={'+y': 'back'})
        for x0, x1, z0, z1 in ((-.305, .305, -.026, 0), (-.305, .305, -.905, -.879), (-.305, -.279, -.905, 0), (.279, .305, -.905, 0)): p.rbox('alloy', x0, x1, -.020, .008, z0, z1, r=.006, seg=1 if far else 3)
        for x in (-.292, .292): p.rbox('alloy', x - .012, x + .012, -.010, .008, -1.185, -.90, r=.003, seg=1)
        p.rbox('alloy', -.304, .304, -.010, .008, -1.190, -1.166, r=.003, seg=1)
        if not far:
            for x in (-.292, .292):
                for z in (-.013, -.892): p.rbox('corner', x - .015, x + .015, -.023, -.018, z - .015, z + .015, r=.002, seg=1); screw(p, 'alloy', x, -.023, z, .004)
            for z in (-.24, -.66): p.box('alloy', -.309, -.304, -.012, .002, z - .03, z + .03); p.box('alloy', .304, .309, -.012, .002, z - .03, z + .03)
    with p.at(0, -.04, 1.16, pitch=13):
        for x in (-.27, .27): p.rbox('alloy', x - .010, x + .010, 0, .016, -1.185, 0, r=.003, seg=1); p.box('rubber', x - .012, x + .012, -.002, .018, -1.192, -1.176)
        p.rbox('alloy', -.27, .27, 0, .014, -1.05, -1.03, r=.003, seg=1)
    if not far:
        for x in (-.268, .268): p.bar('alloy', (x, .02, .50), (x, .125, .50), .003, .012)


@prop('mouth_rope_post', '줄을 거는 은색 기둥. 높이 0.92 m, 둥근 받침. 띠는 감겨 있다')
def _(p, far):
    n = 14 if far else 36; p.mat('chrome', '#ffffff', .42, .15, tex=paint('#9a9b98', 311, 128, streak=.18, dirt=.35, edge=.03, fade=.10)); p.mat('red', '#a3262b', .55); p.mat('black', '#1d1e20', .6)
    p.lathe('black', [(.158, 0), (.158, .006)], n=n, cap1=False); p.lathe('chrome', [(.162, .005), (.163, .010), (.158, .017), (.120, .026), (.060, .036), (.036, .044), (.031, .054), (.0255, .060)], n=n, cap0=False, cap1=False)
    p.lathe('chrome', [(.0255, .055), (.0255, .800), (.031, .806), (.031, .815)], n=n // 2, cap0=False); p.lathe('black', [(.031, .815), (.031, .893), (.028, .897)], n=n // 2, cap0=False); p.lathe('chrome', [(.031, .893), (.032, .900), (.030, .914), (.018, .921), (0.001, .923)], n=n // 2, cap0=False, cap1=False)
    p.rbox('red', -.016, .016, -.0345, -.026, .826, .884, r=.003, seg=1)
    if not far: p.rbox('black', -.020, .020, -.040, -.033, .822, .888, r=.003, seg=2); p.box('red', -.013, .013, -.0412, -.0395, .830, .880)


@prop('mouth_menu_frame', '검은 액자에 끼운 차림표. 0.26×0.36 m. 기둥이나 창에 기대 건다')
def _(p, far):
    def art(d, k):
        d.rectangle([0, 0, 360 * k, 500 * k], fill='#e4e0d4'); word(d, k, 'お品書き', 180, 52, 44, '#7a2a20', 2); rows = (('牡蠣入り', '千二百円'), ('豚玉', '八百円'), ('いか天', '八百五十円'), ('焼そば', '七百円'), ('ねぎ焼', '八百円'))
        for i, (a, b) in enumerate(rows): y = 128 + i * 56; word(d, k, a, 40, y, 31, '#2d2b28', 1, anchor='lm'); word(d, k, b, 322, y, 26, '#2d2b28', anchor='rm', wide=140); d.line([(38 * k, (y + 26) * k), (322 * k, (y + 26) * k)], fill='#b9b2a0', width=2 * k)
        word(d, k, '昼 十一時から', 180, 448, 28, '#7a2a20', wide=290)
    p.mat('art', '#ffffff', .35, tex=wear(supersample((360, 500), art), 321, .05, .10)); p.mat('frame', '#1f1f20', .45); p.box('art', -.115, .115, -.010, -.002, -.165, .165, fit=('-y',))
    for a in ((-.130, .130, .160, .180), (-.130, .130, -.180, -.160), (-.130, -.110, -.180, .180), (.110, .130, -.180, .180)): p.rbox('frame', a[0], a[1], -.018, 0, a[2], a[3], r=.003, seg=1)


@prop('mouth_doormat', '가게 문 앞 검은 고무 깔개. 1.10×0.62 m')
def _(p, far):
    s = 512; rng = np.random.default_rng(331); y, x = np.mgrid[0:s, 0:s]; a = np.ones((s, s, 3)) * np.array([44, 43, 42.]); a *= (.82 + .30 * ((x // 4 + y // 4) % 2) * (.6 + .4 * noise(s, s, 30, rng)))[..., None]
    w = np.exp(-(((x / s - .5) / .30) ** 2 + ((y / s - .55) / .34) ** 2)) * noise(s, s, 40, rng); a = a * (1 - .38 * w[..., None]) + np.array([118, 108, 92]) * .38 * w[..., None]
    p.mat('mat', '#ffffff', .95, tex=Image.fromarray(a.clip(0, 255).astype(np.uint8))); p.mat('edge', '#1c1c1c', .85)
    p.box('mat', -.53, .53, -.29, .29, 0, .009 if far else .0055, fit=('+z',), skip=('-z',))
    if not far:      # 물이 빠지게 세로로 돋운 골. 밟히는 가운데는 닳아 낮다.
        for i in range(41):
            u = -.515 + i * .02575; h = .0105 - .0025 * math.exp(-(u / .26) ** 2); p.box('mat', u - .0068, u + .0068, -.282, .282, .004, h, skip=('-z',))
    for a in ((-.55, .55, -.31, -.285), (-.55, .55, .285, .31), (-.55, -.525, -.31, .31), (.525, .55, -.31, .31)): p.rbox('edge', *a, 0, .011, r=.005, seg=1, skip=('-z',))


@prop('mouth_trough', '회갈색 칠을 한 나무 물건함. 0.95×0.36×0.46 m. 위가 열려 있다')
def _(p, far):
    p.mat('board', '#ffffff', .8, tex=wood('#6d6558', 341, dirt=.55, worn=.35)); p.mat('dark', '#151414', .95); p.mat('nail', '#5d5a55', .5, .5); W, D, H = .475, .18, .46
    for a in ((-W, W, -D, -D + .02), (-W, W, D - .02, D), (-W, -W + .02, -D, D), (W - .02, W, -D, D)): p.rbox('board', *a, .02, H, r=.003, seg=1)
    p.box('dark', -W + .02, W - .02, -D + .02, D - .02, .30, .305, skip=('-z',))
    for x in (-W + .04, W - .04): p.box('board', x - .03, x + .03, -D + .01, D - .01, 0, .022)
    for a in ((-W - .012, W + .012, -D - .012, -D + .024), (-W - .012, W + .012, D - .024, D + .012), (-W - .012, -W + .024, -D, D), (W - .024, W + .012, -D, D)): p.rbox('board', *a, H - .004, H + .016, r=.003, seg=1)
    if not far:
        for x in (-W + .03, 0, W - .03):
            for z in (.07, .24, .41): screw(p, 'nail', x, -D, z, .004)


# ---------------------------------------------------------------- 자료관 앞

@prop('mouth_lamp_sign', '붉은 회전등을 얹은 흰 등상자 간판. 폭 0.44 m, 높이 1.22 m, 쇠 다리. 앞뒤에 그림이 있다')
def _(p, far):
    n = 10 if far else 24
    def art(d, k):
        d.rectangle([0, 0, 400 * k, 660 * k], fill='#e9e6df'); r = '#b63a3c'; cx, cy = 200, 236
        for q, w in ((138, 7), (96, 5)): d.ellipse([(cx - q) * k, (cy - q) * k, (cx + q) * k, (cy + q) * k], outline=r, width=w * k)
        for i, ch in enumerate('しおみことばのやかた・'): a = i / 11 * math.tau - math.pi / 2; word(d, k, ch, cx + 117 * math.cos(a), cy + 117 * math.sin(a), 26, r, 1)
        # 편지와 물결
        d.rectangle([(cx - 50) * k, (cy - 42) * k, (cx + 50) * k, (cy + 24) * k], outline=r, width=6 * k); d.line([((cx - 50) * k, (cy - 42) * k), (cx * k, (cy + 0) * k), ((cx + 50) * k, (cy - 42) * k)], fill=r, width=6 * k)
        for j in range(2): d.line([((cx - 60 + t * 6) * k, (cy + 44 + j * 14 + 5 * math.sin(t * .95)) * k) for t in range(21)], fill=r, width=5 * k)
        word(d, k, '資料館', 200, 454, 96, r, 2); word(d, k, '入口はこちら', 200, 548, 42, r, 1, wide=300)
    p.mat('art', '#ffffff', .35, tex=wear(supersample((400, 660), art), 351, .06, .14)); alloy(p, 352); p.mat('red', '#b0141c', .15, emit='#2a0305'); p.mat('black', '#1b1c1d', .5); z0, z1 = .46, 1.12; w, d_ = .20, .062
    # 옆을 감싼 둥근 모서리 알루미늄 띠
    body = rounded([(-w - .012, z0 - .012), (w + .012, z0 - .012), (w + .012, z1 + .012), (-w - .012, z1 + .012)], .045, 3 if far else 8); m = len(body); V, UV, F = [], [], []
    for i in range(m + 1):
        x, z = body[i % m]; V += [(x, -d_, z), (x, d_, z)]; UV += [(0, i / m * 4), (1, i / m * 4)]
    for i in range(m): a = i * 2; F += [a, a + 2, a + 3, a, a + 3, a + 1]
    P = np.array(V); mid = np.array([0, 0, (z0 + z1) / 2]); q = P[F[:3]]
    if np.cross(q[1] - q[0], q[2] - q[0]) @ (q.mean(0) - mid) < 0: F = [F[i + j] for i in range(0, len(F), 3) for j in (0, 2, 1)]
    p.add('alloy', V, F, UV, smooth=True); face = rounded([(-w, z0), (w, z0), (w, z1), (-w, z1)], .038, 3 if far else 8)
    for yaw in (0, 180):
        with p.at(yaw=yaw): panel(p, far, face, -d_ - .003, .004, 'art', 'alloy'); panel(p, far, body, -d_, .002, 'alloy', 'alloy')
    for x in (-1, 1):
        p.rbox('alloy', x * (w + .024) - .011, x * (w + .024) + .011, -.016, .016, .035, .96, r=.003, seg=1); p.rbox('alloy', x * (w + .024) - .014, x * (w + .024) + .014, -.25, .25, .008, .040, r=.004, seg=1)
        for y in (-.24, .24): p.box('black', x * (w + .024) - .015, x * (w + .024) + .015, y - .012, y + .012, 0, .041)
        if not far:
            for z in (.62, .90):
                with p.at(x * (w + .036), 0, z, roll=90 * x): p.lathe('black', [(.012, -.004), (.012, .006), (.008, .010)], n=12, cap0=False)
    p.rbox('alloy', -w - .02, w + .02, -.012, .012, .16, .184, r=.003, seg=1)
    with p.at(0, 0, z1 + .010): p.lathe('black', [(.052, 0), (.052, .026), (.047, .030)], n=n); p.lathe('red', [(.046, .028), (.048, .034), (.047, .088), (.040, .101), (.020, .108), (.001, .109)], n=n, cap0=False, cap1=False)
    if not far:
        for i in range(3): p.ring('red', (0, 0, z1 + .055 + i * .014), .0475, .0018, axis='z', n=24, m=5)
        p.path('black', [(-w - .024, .012, .30), (-w - .06, .05, .12), (-w - .02, .16, .012), (.05, .34, .008), (.02, .52, .008)], .004, n=6, bend=.06)


@prop('mouth_tall_board', '나무 틀 세로 안내판. 폭 0.60 m, 높이 1.86 m. 흰 판에 붓글씨')
def _(p, far):
    def art(d, k):
        d.rectangle([0, 0, 420 * k, 1280 * k], fill='#e9e7df'); column(d, k, 'ことば資料館', 214, 168, 142, '#1f1d1c', 1, 1.06, True); column(d, k, '汐見の町の', 346, 96, 50, '#2a2826', 0, 1.10, True); column(d, k, '手紙と船の町', 80, 640, 50, '#2a2826', 0, 1.10, True)
        word(d, k, '本日公開中', 232, 1150, 66, '#2a2826', 1, True, wide=330)
    p.mat('art', '#ffffff', .6, tex=wear(supersample((420, 1280), art, 2), 361, .05, .10)); p.mat('timber', '#ffffff', .75, tex=wood('#4a2f20', 362, dirt=.5)); p.mat('slat', '#ffffff', .8, tex=wood('#3a241a', 363, 256, 256, .6)); p.mat('steel', '#6b6a66', .5, .5); W = .30
    for x in (-1, 1): p.rbox('timber', x * (W - .0225) - .0225, x * (W - .0225) + .0225, -.024, .024, 0, 1.84, r=.004, seg=1 if far else 2)
    for z, h, o in ((1.80, .050, .018), (.395, .045, 0), (.085, .040, 0)): p.rbox('timber', -W - o + (.045 if not o else 0), W + o - (.045 if not o else 0), -.026 - o * .5, .026 + o * .5, z, z + h, r=.004, seg=1 if far else 2)
    p.box('art', -W + .045, W - .045, -.010, .010, .438, 1.802, fit=('-y',), mats={'+y': 'slat'})
    for i in range(6):
        x = -W + .045 + (i + .5) * .51 / 6; p.rbox('slat', x - .040, x + .040, -.012, .012, .12, .40, r=.003, seg=1, skip=('+z', '-z'))
    for x in (-1, 1):
        p.rbox('timber', x * (W - .0225) - .026, x * (W - .0225) + .026, -.19, .19, 0, .050, r=.006, seg=1 if far else 2)
        if not far:
            for s in (-1, 1): p.bar('timber', (x * (W - .0225), s * .15, .045), (x * (W - .0225), s * .02, .21), .026, .026)
            for z in (.105, .415, 1.825): screw(p, 'steel', x * (W - .0225), -.027, z, .005)


def leaflet(seed, w=300, h=420):
    """전단 한 장. 색면과 짧은 글줄로만 된 그림."""
    rng = np.random.default_rng(seed); c = [('#c9d3cf', '#37535c'), ('#e0c9a0', '#7a3b22'), ('#b7c7a6', '#33502f'), ('#e3ddcf', '#57424a'), ('#c7b9cf', '#443a63'), ('#d9a88c', '#5a2a1e')][seed % 6]
    def go(d, k):
        d.rectangle([0, 0, w * k, h * k], fill='#e6e2d8'); d.rectangle([0, 0, w * k, h * .52 * k], fill=c[0]); y = h * .40
        for i in range(4): x = rng.uniform(.05, .8) * w; r = rng.uniform(.10, .26) * w; d.ellipse([(x - r) * k, (y - r) * k, (x + r) * k, (y + r) * k], fill=c[1] if i % 2 else '#d8cfba')
        d.rectangle([0, h * .50 * k, w * k, h * .52 * k], fill=c[1]); word(d, k, ('町の船展', '手紙の春', '坂道の歌', '古い写真', '潮の音', '夜の港')[seed % 6], w / 2, h * .61, w * .20, c[1], 1.5)
        for i in range(5): q = h * (.71 + .05 * i); d.rectangle([w * .12 * k, q * k, w * rng.uniform(.55, .88) * k, (q + h * .014) * k], fill='#8f8a80')
    return supersample((w, h), go, 2)


@prop('mouth_book_cart', '자료관 앞 격자 궤짝. 폭 0.92 m, 높이 0.56 m. 책과 전단이 들어 있다')
def _(p, far):
    p.mat('oak', '#ffffff', .7, tex=wood('#9a5f33', 371, 256, 256, .35, .3)); p.mat('in', '#ffffff', .85, tex=wood('#6b3f24', 372, 256, 256, .4)); p.mat('page', '#d9d1bd', .9); p.mat('steel', '#6b6a66', .5, .5); rng = np.random.default_rng(373); W, D, z0, z1 = .44, .23, .17, .52
    for a in ((-W, W, -D + .012, -D + .022), (-W, W, D - .022, D - .012), (-W + .012, -W + .022, -D + .02, D - .02), (W - .022, W - .012, -D + .02, D - .02)): p.box('in', *a, z0, z1, fit=('-y', '+y', '-x', '+x'))
    p.box('in', -W + .02, W - .02, -D + .02, D - .02, z0, z0 + .015)
    # 바깥 격자
    for s in (-1, 1):
        for i in range(6): x = -W + .016 + i * (2 * W - .032) / 5; p.rbox('oak', x - .015, x + .015, s * D - .014, s * D + .014, z0 - .01, z1, r=.003, seg=1)
        for z in (z0 + .002, (z0 + z1) / 2, z1 - .012): p.rbox('oak', -W, W, s * D - .011, s * D + .011, z - .014, z + .014, r=.003, seg=1)
        for i in range(1, 3): y = -D + i * 2 * D / 3; p.rbox('oak', s * W - .014, s * W + .014, y - .014, y + .014, z0 - .01, z1, r=.003, seg=1)
        for z in (z0 + .002, (z0 + z1) / 2, z1 - .012): p.rbox('oak', s * W - .011, s * W + .011, -D, D, z - .014, z + .014, r=.003, seg=1)
        for y in (-D + .055, D - .055): p.rbox('oak', s * (W - .10) - .045, s * (W - .10) + .045, y - .035, y + .035, 0, z0 - .008, r=.005, seg=1 if far else 2)
    p.rbox('oak', -W + .04, W - .04, -.03, .03, z0 - .035, z0 - .006, r=.003, seg=1)
    # 비스듬한 손잡이 나무
    for s in (-1, 1): p.bar('oak', (-W - .20, s * (D + .008), z1 + .13), (-W + .16, s * (D + .008), z0 + .01), .018, .034)
    p.seg('oak', (-W - .19, -D - .012, z1 + .12), (-W - .19, D + .012, z1 + .12), .014, n=8 if far else 14)
    # 책 두 줄과 앞에 기댄 전단
    C = ('#7c3a2c', '#37505a', '#c2b48e', '#4d5a3a', '#8a7a62', '#2f3136', '#a98a4a', '#6d4b5c')
    for i, c in enumerate(C): p.mat(f'cover{i}', c, .65)
    for row, y in enumerate((-.10, .06)):
        x = -W + .20
        while x < W - .06:
            t, h, dp = rng.uniform(.014, .036), rng.uniform(.17, .25), rng.uniform(.11, .14); m = f'cover{rng.integers(len(C))}'; lean = rng.uniform(-4, 4); top = .22 + rng.uniform(.03, .08)
            with p.at(x + t / 2, y, z0 + .015 + top - .09, roll=lean):
                p.box(m, -t / 2, t / 2, -dp / 2, dp / 2, -h * .5, h * .5) if far else (p.box('page', -t / 2 + .002, t / 2 - .002, -dp / 2 + .004, dp / 2 - .002, -h * .5, h * .5 - .003), p.box(m, -t / 2, -t / 2 + .002, -dp / 2, dp / 2, -h * .5, h * .5), p.box(m, t / 2 - .002, t / 2, -dp / 2, dp / 2, -h * .5, h * .5), p.box(m, -t / 2, t / 2, -dp / 2, -dp / 2 + .003, -h * .5, h * .5))
            x += t + .003
    for i, (x, y, z, r, t) in enumerate(((-.33, -.13, .60, -7, 14), (-.27, .02, .67, 5, 10), (-.36, .13, .72, -3, 6))):
        p.mat(f'leaf{i}', '#ffffff', .6, tex=wear(leaflet(380 + i), 380 + i, .08, .06), double=True)
        with p.at(x, y, z, pitch=t * -1, roll=r): p.plate(f'leaf{i}', 0, 0, -.15, .21, .29, t=.002, back_mat='page')
    if not far:
        for s in (-1, 1):
            for x in (-W + .016, 0, W - .016):
                if s < 0: screw(p, 'steel', x, -D - .014, z1 - .012, .004)


@prop('mouth_flyer_board', '검은 접이식 전단판. 폭 0.60 m, 높이 1.18 m. 위에 투명 전단꽂이 셋, 앞에 포스터')
def _(p, far):
    p.mat('black', '#ffffff', .5, tex=paint('#26282a', 391, 256, streak=.10, dirt=.45, edge=.02, fade=.12)); p.mat('board', '#ffffff', .7, tex=paint('#85888a', 392, 256, streak=.15, dirt=.4)); p.mat('clear', '#d3dcdd', .10, alpha=.22); p.mat('page', '#dcd6c6', .85); p.mat('rubber', '#141414', .9); t = 12
    def art(d, k):
        d.rectangle([0, 0, 420 * k, 594 * k], fill='#e3e0d6'); d.polygon([(0, 0), (196 * k, 0), (0, 300 * k)], fill='#dcb52c'); d.polygon([(420 * k, 270 * k), (420 * k, 594 * k), (214 * k, 594 * k)], fill='#23262a')
        word(d, k, 'しおみ', 236, 176, 104, '#1f2124', 5, wide=330); word(d, k, '古本の日', 214, 296, 84, '#1f2124', 4, wide=340); word(d, k, '毎月 第二日曜', 170, 400, 38, '#1f2124', 1, wide=260); word(d, k, '本通り一帯', 120, 470, 32, '#1f2124', wide=190)
        for i in range(14): x, y = 300 + (i * 37) % 110, 440 + (i * 53) % 140; d.ellipse([(x - 5) * k, (y - 5) * k, (x + 5) * k, (y + 5) * k], fill='#e3e0d6')
    p.mat('poster', '#ffffff', .4, tex=wear(supersample((420, 594), art), 393, .07, .10))
    for yaw in (0, 180):
        with p.at(yaw=yaw):
            with p.at(0, 0, 1.16, pitch=-t):
                p.box('board', -.27, .27, -.014, -.004, -1.02, -.03)
                for x in (-.285, .285): p.rbox('black', x - .015, x + .015, -.024, .002, -1.180, .005, r=.004, seg=1); p.box('rubber', x - .016, x + .016, -.025, .003, -1.190, -1.176)
                for z in (-1.04, -.012): p.rbox('black', -.285, .285, -.024, .002, z - .015, z + .015, r=.004, seg=1)
                p.box('black', -.27, .27, -.018, -.013, -.27, -.03)
                if yaw == 0:
                    with p.at(-.005, -.022, -.62, roll=3): p.plate('poster', 0, 0, -.30, .42, .594, t=.003, back_mat='page')
    for i, x in enumerate((-.18, 0, .18)):
        p.mat(f'leaf{i}', '#ffffff', .6, tex=wear(leaflet(396 + i, 200, 280), 396 + i, .06, .04))
        with p.at(x, -.055, 1.055, pitch=-t):
            p.box(f'leaf{i}', -.052, .052, -.010, .006, -.055, .095, fit=('-y',), mats={k: 'page' for k in ('+y', '-x', '+x', '+z', '-z')})
            if not far:
                p.box('clear', -.060, .060, -.018, -.016, -.062, .045); p.box('clear', -.060, .060, .008, .010, -.062, .105); p.box('clear', -.060, .060, -.018, .010, -.064, -.062)
                for s in (-1, 1): p.box('clear', s * .060 - .001, s * .060 + .001, -.018, .010, -.062, .045)
    if not far:
        for x in (-.285, .285): p.bar('black', (x, -.155, .45), (x, .155, .45), .003, .014)


@prop('mouth_step', '초록 깔개를 얹은 낮은 나무 발판. 폭 0.72 m, 깊이 0.40 m, 높이 0.19 m')
def _(p, far):
    p.mat('oak', '#ffffff', .75, tex=wood('#8a5432', 401, 256, 256, .5, .45)); rng = np.random.default_rng(402); s = 384; a = np.ones((s, s, 3)) * np.array([70, 86, 52.]); a *= (.70 + .35 * rng.random((s, s)) + .20 * noise(s, s, 12, rng))[..., None]
    y, x = np.mgrid[0:s, 0:s] / s; w = np.exp(-(((x - .5) / .28) ** 2 + ((y - .5) / .30) ** 2)) * noise(s, s, 30, rng); a = a * (1 - .45 * w[..., None]) + np.array([104, 96, 76]) * .45 * w[..., None]
    p.mat('turf', '#ffffff', 1., tex=Image.fromarray(a.clip(0, 255).astype(np.uint8))); p.mat('steel', '#6b6a66', .5, .5)
    for i in range(4): y0 = -.20 + i * .1015; p.rbox('oak', -.36, .36, y0, y0 + .095, .155, .180, r=.004, seg=1 if far else 2)
    p.box('turf', -.335, .335, -.175, .180, .180, .188, fit=('+z',), skip=('-z',))
    for x in (-.31, .31):
        for q in (-.165, .165): p.rbox('oak', x - .028, x + .028, q - .028, q + .028, 0, .156, r=.004, seg=1)
        p.rbox('oak', x - .014, x + .014, -.17, .17, .105, .150, r=.003, seg=1)
    p.rbox('oak', -.31, .31, -.180, -.158, .100, .152, r=.003, seg=1)
    if not far:
        for x in (-.31, .31):
            for q in (-.15, .15):
                with p.at(x, q, .180): p.lathe('steel', [(.005, 0), (.004, .0015)], n=8, cap0=False)


PHOTOS = ('船', '坂', '家', '港', '橋', '駅')


def old_photo(kind, seed, w=300, h=220):
    """누렇게 바랜 옛 사진 한 장. 배, 비탈, 집, 항구, 다리, 역의 윤곽만 뭉개어 그린다."""
    rng = np.random.default_rng(seed); k = 2; im = Image.new('L', (w * k, h * k), 196); d = ImageDraw.Draw(im); W, H = w * k, h * k; P = lambda *q: [(x * W, y * H) for x, y in q]
    for i in range(40): d.rectangle([0, H * .6 * i / 40, W, H], fill=int(214 - i * .9))
    d.polygon(P((0, .52), (.2, .36), (.42, .47), (.66, .30), (1, .46), (1, .7), (0, .7)), fill=148)
    if kind in (0, 3): d.rectangle([0, H * .60, W, H], fill=128); [d.line(P((rng.random(), y), (rng.random(), y)), fill=158, width=2) for y in np.linspace(.64, .98, 16)]; d.polygon(P((.16, .60), (.80, .57), (.72, .74), (.26, .75)), fill=54); d.rectangle([*P((.40, .44))[0], *P((.58, .60))[0]], fill=88); d.line(P((.34, .58), (.34, .18)), fill=48, width=5); d.line(P((.34, .20), (.70, .56)), fill=66, width=2)
    elif kind == 2:
        d.rectangle([0, 0, W, H], fill=150); d.rectangle([0, H * .84, W, H], fill=112); d.rectangle([*P((.10, 0))[0], *P((.90, .52))[0]], fill=172)
        for x, t, c in ((.36, .22, 44), (.63, .32, 70)): d.polygon(P((x - .13, 1), (x - .105, t + .24), (x - .05, t + .17), (x + .05, t + .17), (x + .105, t + .24), (x + .13, 1)), fill=c); d.ellipse([*P((x - .052, t))[0], *P((x + .052, t + .165))[0]], fill=206); d.pieslice([*P((x - .060, t - .02))[0], *P((x + .060, t + .15))[0]], 180, 360, fill=36); d.polygon(P((x - .028, t + .17), (x, t + .32), (x + .028, t + .17)), fill=214)
    elif kind == 4:
        d.rectangle([0, H * .70, W, H], fill=118); d.chord([*P((.10, .40))[0], *P((.90, 1.10))[0]], 180, 360, fill=66); d.chord([*P((.19, .52))[0], *P((.81, 1.10))[0]], 180, 360, fill=150); d.rectangle([0, H * .40, W, H * .46], fill=58); [d.line(P((x, .30), (x, .42)), fill=58, width=5) for x in np.linspace(.03, .97, 13)]; d.line(P((0, .31), (1, .31)), fill=58, width=5); d.rectangle([0, H * .81, W, H], fill=128)
    elif kind == 1: d.polygon(P((.36, 1), (.64, 1), (.54, .46), (.48, .46)), fill=176); [d.rectangle([*P((x, y))[0], *P((x + .17, 1))[0]], fill=c) for x, y, c in ((0, .34, 62), (.17, .44, 88), (.66, .42, 82), (.83, .30, 56))]; [d.line(P((.40 - t * .04 + .06, 1 - t * .5), (.60 + t * .02 - .05, 1 - t * .5)), fill=120, width=3) for t in np.linspace(0, 1, 12)]; [d.polygon(P((x - .02, y), (x + .085, y - .07), (x + .19, y)), fill=44) for x, y in ((0, .35), (.66, .43), (.82, .31))]
    else: d.rectangle([0, H * .72, W, H], fill=136); d.rectangle([*P((.12, .42))[0], *P((.88, .74))[0]], fill=92); d.polygon(P((.07, .43), (.5, .22), (.93, .43)), fill=50); [d.rectangle([*P((x, .52))[0], *P((x + .08, .72))[0]], fill=38) for x in (.18, .32, .46, .60, .74)]
    a = np.asarray(im.resize((w, h), Image.LANCZOS).filter(ImageFilter.GaussianBlur(.9)), float) / 255; a = np.clip(a * (.86 + .22 * noise(w, h, 60, rng)) + (rng.random((h, w)) - .5) * .06, 0, 1); y, x = np.mgrid[0:h, 0:w]; e = np.minimum(np.minimum(x / w, 1 - x / w), np.minimum(y / h, 1 - y / h)); a = a + (1 - a) * np.exp(-e * 45)[...] * .35
    return Image.fromarray((a[..., None] * np.array([226, 214, 188]) + 14).clip(0, 255).astype(np.uint8))


@prop('mouth_photo_wall', '자료관 벽에 붙인 옛 사진과 글. 폭 1.30 m, 높이 1.50 m. 아래가 바닥에서 0.75 m쯤 오도록 건다')
def _(p, far):
    p.mat('frame', '#1e1d1c', .5); p.mat('gold', '#8b6a34', .45, .3); p.mat('paper', '#d8d1bf', .9); p.mat('pin', '#9a9c98', .35, .5)
    def text(d, k):
        d.rectangle([0, 0, 520 * k, 1100 * k], fill='#e2ddd0'); column(d, k, '海辺の町のことば', 456, 76, 60, '#24211f', 1, 1.08, True)
        rng = np.random.default_rng(411)
        for i in range(9):
            x = 366 - i * 38; n = int(rng.integers(13, 20))
            for j in range(n): d.rectangle([(x - 9) * k, (70 + j * 25) * k, (x + 9) * k, (70 + j * 25 + rng.uniform(11, 19)) * k], fill='#5d5850')
    W = supersample((520, 1100), text, 2); W.paste(old_photo(0, 412, 440, 300), (40, 600)); W.paste(old_photo(3, 413, 210, 150), (40, 920)); W.paste(old_photo(5, 414, 210, 150), (270, 920)); p.mat('sheet', '#ffffff', .75, tex=wear(W, 415, .10, .10)); p.plate('sheet', -.36, -.006, 0, .56, 1.48, t=.004, back_mat='paper')
    for i, (x, z, w, h, kind, m) in enumerate(((.10, 1.10, .30, .38, 1, 'frame'), (.10, .64, .30, .40, 2, 'frame'), (.10, .24, .30, .34, 4, 'frame'), (.46, .98, .22, .28, 5, 'gold'), (.46, .72, .17, .20, 0, 'gold'))):
        name = f'photo{i}'; im = old_photo(kind, 420 + i, 300, int(300 * h / w)); p.mat(name, '#ffffff', .22, tex=im); p.plate(name, x, -.012, z + .012, w - .024, h - .024, t=.008, back_mat='frame'); b = .014
        for a in ((x - w / 2, x + w / 2, z, z + b), (x - w / 2, x + w / 2, z + h - b, z + h), (x - w / 2, x - w / 2 + b, z, z + h), (x + w / 2 - b, x + w / 2, z, z + h)): p.rbox(m, a[0], a[1], -.020, -.002, a[2], a[3], r=.002, seg=1)
    if not far:
        for x in (-.62, -.10):
            for z in (.02, 1.46): screw(p, 'pin', x, -.006, z, .006)


@prop('mouth_andon', '처마 밑에 내건 세로 등간판. 폭 0.24 m, 깊이 0.52 m, 높이 2.10 m. 옆면 둘에 글씨. y=0 이 벽면이다')
def _(p, far):
    def art(d, k):
        d.rectangle([0, 0, 256 * k, 1200 * k], fill='#e6e1d2'); column(d, k, '汐見ことば資料館', 128, 122, 118, '#25211f', 0, 1.15, True)
    p.mat('art', '#ffffff', .6, tex=wear(supersample((256, 1200), art, 2), 431, .08, .16)); p.mat('white', '#ffffff', .6, tex=paint('#dcd7c9', 432, 128, streak=.25, dirt=.3)); p.mat('timber', '#ffffff', .75, tex=wood('#3b271c', 433, dirt=.3)); p.mat('iron', '#2a2826', .6, .4)
    x, y0, y1, H = .11, -.62, -.14, 2.05
    p.box('white', -x + .006, x - .006, y0 + .006, y1 - .006, .03, H - .03, skip=('-x', '+x'))
    p.face('art', (x - .006, y0 + .02, .03), (0, 1, 0), (0, 0, 1), y1 - y0 - .04, H - .06, fit=True); p.face('art', (-x + .006, y1 - .02, .03), (0, -1, 0), (0, 0, 1), y1 - y0 - .04, H - .06, fit=True)
    for sx in (-1, 1):
        for y in (y0, y1): p.rbox('timber', sx * x - .017, sx * x + .017, y - .017, y + .017, 0, H, r=.003, seg=1)
        for z in (.0, H - .034): p.rbox('timber', sx * x - .014, sx * x + .014, y0, y1, z, z + .034, r=.003, seg=1)
    for y in (y0, y1):
        for z in (.0, H - .034): p.rbox('timber', -x, x, y - .014, y + .014, z, z + .034, r=.003, seg=1)
    # 비를 막는 얇은 지붕
    p.rbox('timber', -x - .05, x + .05, y0 - .05, y1 + .05, H, H + .022, r=.004, seg=1); p.box('iron', -x - .055, x + .055, y0 - .055, y1 + .055, H + .022, H + .026)
    for z in (.32, H - .32): p.bar('iron', (0, y1, z), (0, 0, z), .028, .012); p.box('iron', -.05, .05, -.008, 0, z - .06, z + .06)
    if not far: p.path('iron', [(.04, y1, H - .12), (.05, y1 + .06, H - .20), (.05, -.02, H - .05), (.05, -.008, H + .15)], .005, n=6)


# ---------------------------------------------------------------- 위에 단 간판과 표지

@prop('mouth_keep_right', '기둥에 묶은 우측통행 안내판. 폭 0.42 m, 높이 0.76 m. 원점은 판 가운데 뒤')
def _(p, far):
    def art(d, k):
        d.rectangle([0, 0, 420 * k, 760 * k], fill='#e5e3dc'); d.rectangle([0, 0, 420 * k, 34 * k], fill='#3f7fae'); d.rectangle([0, 726 * k, 420 * k, 760 * k], fill='#3f7fae'); a, b = '#33363a', '#b4393a'
        for x, t, c in ((372, '本通りは歩く人の道です。', a), (300, '歩行者は右側を', b), (228, 'お歩きください。', b), (156, '自転車は降りて', a), (84, '押してください。', a)): column(d, k, t, x, 78, 41, c, 1, 1.14)
        word(d, k, 'KEEP RIGHT', 210, 676, 54, b, 2, wide=370)
    p.mat('art', '#ffffff', .5, tex=wear(supersample((420, 760), art), 441, .12, .25, .06)); p.mat('back', '#a9aaa4', .6); p.mat('zinc', '#8b8f8e', .5, .4); panel(p, far, rounded([(-.21, -.38), (.21, -.38), (.21, .38), (-.21, .38)], .014, 2 if far else 5), -.014, .003, 'art', 'back')
    for z in (-.26, .26): p.box('zinc', -.17, .17, -.011, 0, z - .014, z + .014)
    if not far:
        for z in (-.26, .26):
            for x in (-.12, .12): screw(p, 'zinc', x, -.014, z, .006)


def light_box(p, far, w, d, h, art, side, seed, r=.03):
    """벽에서 튀어나온 아크릴 등간판. 넓은 두 면(±x)에 그림, 앞(-y)은 민 면이다. 벽과는 0.12 m 떨어진다."""
    p.mat('art', '#ffffff', .6, tex=wear(art, seed, .08, .16)); p.mat('side', '#ffffff', .32, tex=paint(side, seed + 1, 256, streak=.30, dirt=.30, edge=.05, fade=.06)); p.mat('iron', '#ffffff', .6, .3, tex=paint('#55585a', seed + 2, 128, rust=.6, dirt=.3)); y1, y0 = -.12, -.12 - d
    p.rbox('side', -w / 2, w / 2, y0, y1, 0, h, r=r, seg=1 if far else 4)
    for s in (-1, 1): p.face('art', (s * (w / 2 + .001), y0 + r if s > 0 else y1 - r, r), (0, s, 0), (0, 0, 1), d - 2 * r, h - 2 * r, fit=True)
    for z in (h * .16, h * .84):
        p.rbox('iron', -.022, .022, y1 - .01, 0, z - .022, z + .022, r=.003, seg=1); p.box('iron', -.06, .06, -.010, 0, z - .07, z + .07)
        if not far:
            for x in (-.042, .042):
                for q in (-.05, .05): screw(p, 'iron', x, -.010, z + q, .007)


@prop('mouth_lamp_red', '붉은 등간판 「お好み焼」. 벽에서 0.60 m 나오고 높이 1.35 m')
def _(p, far):
    def art(d, k): d.rectangle([0, 0, 440 * k, 1300 * k], fill='#b8322f'); column(d, k, 'お好み焼', 220, 210, 250, '#efe6d8', 6, 1.06); word(d, k, 'ともしび', 220, 1190, 92, '#efe6d8', 3, wide=390)
    light_box(p, far, .20, .48, 1.35, supersample((440, 1300), art, 2), '#d9d2c4', 451)


@prop('mouth_lamp_bag', '연보라 등간판 「カバン」. 벽에서 0.85 m 나오고 높이 2.70 m')
def _(p, far):
    def art(d, k): d.rectangle([0, 0, 420 * k, 1560 * k], fill='#a9adc6'); column(d, k, 'カバン', 210, 190, 290, '#c23a35', 12, .98); d.ellipse([196 * k, 878 * k, 224 * k, 906 * k], fill='#3a3c48'); column(d, k, 'ミナカミ', 210, 1000, 150, '#c23a35', 6, .98)
    light_box(p, far, .24, .73, 2.70, supersample((420, 1560), art, 2), '#a4a8c0', 461, .02)


@prop('mouth_lamp_fruit', '연둣빛 세로 간판 「くだもの日和」. 벽에서 0.67 m 나오고 높이 3.10 m')
def _(p, far):
    def art(d, k):
        d.rectangle([0, 0, 360 * k, 2000 * k], fill='#8fc3a4'); column(d, k, 'くだもの', 180, 190, 270, '#1f6a45', 9, 1.02); column(d, k, '日和', 180, 1300, 270, '#1f6a45', 9, 1.04)
        for x, y, c in ((120, 1850, '#d58a35'), (232, 1862, '#b6413a'), (178, 1790, '#d8bf4a')): d.ellipse([(x - 62) * k, (y - 58) * k, (x + 62) * k, (y + 58) * k], fill=c); d.line([(x * k, (y - 52) * k), ((x + 10) * k, (y - 84) * k)], fill='#3f4f2e', width=9 * k)
    light_box(p, far, .16, .55, 3.10, supersample((360, 2000), art, 2), '#86b99b', 471, .02)


@prop('mouth_lane_mark', '바닥에 흰 칠로 두른 큰 매설함 자리. 1.10×0.80 m. 바닥에 눕혀 쓴다', far=False)
def _(p, far):
    w, h = 880, 640; rng = np.random.default_rng(481); im = Image.new('L', (w * 2, h * 2), 0); d = ImageDraw.Draw(im); a, b = 24, 74
    d.polygon([(a, a + 10), (2 * w - a, a), (2 * w - a - 14, 2 * h - a), (a + 10, 2 * h - a - 8)], fill=255); d.rounded_rectangle([b, b + 4, 2 * w - b, 2 * h - b - 4], 46, fill=0); d.rectangle([w - 150, b - 10, w + 110, b + 34], fill=255)
    m = np.asarray(im.resize((w, h), Image.LANCZOS).filter(ImageFilter.GaussianBlur(1.)), float) / 255; n = .45 * noise(w, h, 110, rng) + .30 * noise(w, h, 16, rng) + .25 * noise(w, h, 4, rng); m *= np.clip((n - .29) * 9, 0, 1)
    tone = (226 - 46 * noise(w, h, 40, rng) - 22 * noise(w, h, 5, rng))[..., None] * np.array([1., .985, .95]); p.mat('mark', '#ffffff', .85, tex=Image.fromarray(np.dstack([tone, m * 255]).clip(0, 255).astype(np.uint8), 'RGBA').resize((660, 480), Image.LANCZOS), mask=True); p.face('mark', (-.55, -.40, .003), (1, 0, 0), (0, 1, 0), 1.10, .80, fit=True)
