"""길가에 서는 것: 볼록거울, 표지판, 자판기, 우체통. 상표와 실제 기관 표시는 넣지 않는다."""
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from props_lib import font
from street_lib import paint, prop, oval, noise, supersample, sticker


def wear(im, seed, sun=.10, dirt=.25, chips=.0):
    """그린 판을 햇볕에 바래고 비에 씻긴 모습으로 바꾼다."""
    rgba = im.convert('RGBA'); a = np.asarray(rgba.convert('RGB'), float); h, w = a.shape[:2]; rng = np.random.default_rng(seed); y = np.linspace(0, 1, h)[:, None]
    n = noise(w, h, max(8, w // 5), rng); fine = noise(w, h, max(3, w // 60), rng); k = (sun * (.5 + n))[..., None]
    a = a * (1 - k) + np.array([222, 214, 200]) * k
    run = np.asarray(Image.fromarray((rng.random((4, max(3, w // 10))) ** 3 * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), float) / 255
    d = (dirt * (run * (.3 + .7 * y) + .35 * np.clip(y - .7, 0, 1) * n))[..., None]; a = a * (1 - d) + np.array([92, 84, 68]) * d
    if chips:
        x = np.linspace(0, 1, w)[None]; e = np.minimum(np.minimum(x, 1 - x), np.minimum(y, 1 - y))
        c = np.clip((.55 * n + .45 * fine - (1.02 - chips * .4 - .35 * np.exp(-e * 25))) * 14, 0, 1)[..., None]; a = a * (1 - c) + np.array([112, 70, 46]) * c
    out = Image.fromarray(a.clip(0, 255).astype(np.uint8)).convert('RGBA'); out.putalpha(rgba.getchannel('A')); return out if im.mode == 'RGBA' else out.convert('RGB')


def letters(d, k, text, x, y, px, fill, vertical=False, step=1.12):
    f = font(px * k)
    if vertical:
        for i, ch in enumerate(text): d.text((x * k, (y + (i - (len(text) - 1) / 2) * px * step) * k), ch, font=f, fill=fill, anchor='mm')
    else: d.text((x * k, y * k), text, font=f, fill=fill, anchor='mm')


def post(p, far, r, h, mat, cap=True, foot=True):
    n = 10 if far else 20; p.lathe(mat, [(r, 0), (r, h - .008), (r * .8, h)], n=n, cap0=False)
    if foot: p.mat('footing', '#ffffff', .95, tex=paint('#8f8c84', 90, 128, dirt=.5, streak=0)); p.lathe('footing', [(r + .075, -.02), (r + .07, .012), (r + .005, .022)], n=n, cap0=False, cap1=False)


def clamp(p, z, r, mat='zinc', y=0.):
    """기둥을 감아 판 뒤를 잡는 띠와 나사."""
    with p.at(0, y, z): p.lathe(mat, [(r, -.016), (r + .004, -.016), (r + .004, .016), (r, .016)], n=16, cap0=False, cap1=False)
    for x in (-1, 1): p.box(mat, x * (r + .012) - .012, x * (r + .012) + .012, y - .006, y + .006, z - .016, z + .016)


# ---------------------------------------------------------------- 볼록거울
def reflection(seed=5, size=384):
    """볼록거울에 비친 흐린 골목. 하늘, 지붕 띠, 휘어진 길을 뭉개어 그린다."""
    def go(d, k):
        s = size * k; d.rectangle([0, 0, s, s], fill='#b9c6cc')
        for i in range(40): t = i / 40; d.rectangle([0, s * .5 * t, s, s], fill=tuple(int(a + (b - a) * t) for a, b in zip((142, 165, 180), (203, 209, 207))))
        rng = np.random.default_rng(seed); x = -.05
        while x < 1.05:
            w = rng.uniform(.08, .18); top = .50 - .16 * (abs(x + w / 2 - .5) * 2) ** 1.5 - rng.uniform(.0, .07); c = [(122, 115, 104), (150, 143, 130), (99, 101, 98), (134, 120, 103)][rng.integers(4)]
            d.polygon([(x * s, s * .7), (x * s, top * s), ((x + w * .5) * s, (top - .035) * s), ((x + w) * s, top * s), ((x + w) * s, s * .7)], fill=c)
            for j in range(2): d.rectangle([(x + w * (.2 + .4 * j)) * s, (top + .05) * s, (x + w * (.4 + .4 * j)) * s, (top + .09) * s], fill=(76, 82, 84))
            x += w
        d.ellipse([-s * .15, s * .54, s * 1.15, s * 1.5], fill='#85837c'); d.polygon([(s * .44, s * .56), (s * .56, s * .56), (s * .86, s), (s * .14, s)], fill='#75746f')
        for c in ((.03, .30, .20), (.93, .28, .22)): d.ellipse([(c[0] - c[2]) * s, (c[1] - .02) * s, (c[0] + c[2] * .8) * s, (c[1] + .40) * s], fill='#5d6a50')
    im = supersample((size, size), go).filter(ImageFilter.GaussianBlur(2.2)); return wear(im, seed, .10, .22)


def mirror_head(p, far, R=.40):
    """앞(-y)을 보는 거울 하나. 가운데가 원점이고 5도 숙인다."""
    n = 20 if far else 48
    with p.at(0, 0, 0, pitch=90 + 5):
        # 로컬 +z 가 앞이다. 거울면은 가운데가 3.5 cm 볼록하다.
        prof = [(R * math.sin(a) / math.sin(.36), .035 * (math.cos(a) - math.cos(.36)) / (1 - math.cos(.36))) for a in np.linspace(.36, .0, 3 if far else 7)]
        ang = np.linspace(0, 2 * math.pi, n + 1); V, UV, F = [], [], []
        for r, z in prof:
            for a in ang: V.append((r * math.cos(a), r * math.sin(a), z)); UV.append((.5 + .5 * r / R * math.cos(a), .5 - .5 * r / R * math.sin(a)))
        for i in range(len(prof) - 1):
            for j in range(n): q = [i * (n + 1) + j, i * (n + 1) + j + 1, (i + 1) * (n + 1) + j + 1, (i + 1) * (n + 1) + j]; F += [q[0], q[1], q[2], q[0], q[2], q[3]]
        p.add('mirror', V, F, UV, smooth=True)
        p.lathe('frame', [(R * .55, -.075), (R * .93, -.045), (R + .022, -.022), (R + .030, -.004), (R + .026, .012), (R + .008, .016), (R - .004, .008), (R - .006, -.002)], n=n, cap1=False)
        # 챙: 위쪽 반 바퀴만 앞으로 나온다.
        A = np.radians(np.linspace(12, 168, 8 if far else 22)); m = len(A)
        for q, flip in ((.034, False), (.0315, True)):
            V = [((R + q) * math.cos(a), (R + q) * math.sin(a), z) for z in (-.02, .0) for a in A] + [((R + q + .006) * math.cos(a), (R + q + .006) * math.sin(a), .02 + .125 * math.sin((a - A[0]) / (A[-1] - A[0]) * math.pi) ** .55) for a in A]; F = []
            for i in range(2):
                for j in range(m - 1): u = [i * m + j, i * m + j + 1, (i + 1) * m + j + 1, (i + 1) * m + j]; F += ([u[0], u[1], u[2], u[0], u[2], u[3]] if not flip else [u[0], u[2], u[1], u[0], u[3], u[2]])
            p.add('frame', V, F, [(j / m, i / 2) for i in range(3) for j in range(m)], smooth=True)


def mirror_mats(p, seed):
    orange = '#c4622a'; p.mat('frame', '#ffffff', .55, tex=paint(orange, seed, 256, streak=.25, rust=.25, dirt=.2, edge=.04, fade=.12)); p.mat('mirror', '#ffffff', .10, .35, tex=reflection()); p.mat('zinc', '#8b8f8e', .5, .4)


def mirror_plate(p, z):
    t = supersample((96, 160), lambda d, k: (d.rectangle([0, 0, 96 * k, 160 * k], fill='#d8d6cb'), d.rectangle([4 * k, 4 * k, 92 * k, 156 * k], outline='#b0552a', width=3 * k), letters(d, k, '注意', 48, 80, 50, '#a8481f', True)))
    p.mat('plate', '#ffffff', .5, tex=wear(t, 6, .12, .35)); p.mat('plate_back', '#8f9392', .5, .3); p.plate('plate', 0, -.052, z, .14, .235, t=.004, back_mat='plate_back'); clamp(p, z + .06, .039); clamp(p, z + .18, .039)


@prop('mirror', '둥근 볼록거울 하나. 높이 3.0 m, 거울 지름 0.8 m. 앞(+Z)을 본다')
def _(p, far):
    mirror_mats(p, 91); post(p, far, .038, 2.72, 'frame'); mirror_plate(p, 1.75)
    with p.at(0, -.13, 2.58): mirror_head(p, far)
    for z in (2.46, 2.66): p.bar('zinc', (0, -.02, z), (0, -.10, z), .05, .03); clamp(p, z, .039)


@prop('mirror_twin', '좌우를 비추는 볼록거울 둘. 높이 3.1 m, 폭 약 1.7 m')
def _(p, far):
    mirror_mats(p, 92); post(p, far, .045, 2.85, 'frame'); mirror_plate(p, 1.75); p.path('frame', [(-.44, -.02, 2.62), (.44, -.02, 2.62)], .024, n=8 if far else 14)
    for s in (-1, 1):
        with p.at(s * .44, -.13, 2.64, yaw=s * 24): mirror_head(p, far, .37); p.bar('zinc', (0, .03, 0), (0, .10, 0), .05, .05)
    clamp(p, 2.62, .046)


# ---------------------------------------------------------------- 표지판
def panel(p, far, pts, y, t, front, back):
    """가장자리 두께가 있는 판. pts 는 앞에서 본 (x, z) 윤곽이며 시계 반대 방향이다."""
    P = np.array(pts); lo, hi = P.min(0), P.max(0); c = P.mean(0); n = len(P); uv = [((x - lo[0]) / (hi[0] - lo[0]), 1 - (z - lo[1]) / (hi[1] - lo[1])) for x, z in [c, *P]]
    for yy, m, flip in ((y, front, False), (y + t, back, True)):
        F = [];
        for i in range(n): a, b = 1 + i, 1 + (i + 1) % n; F += [0, b, a] if flip else [0, a, b]
        p.add(m, [(x, yy, z) for x, z in [c, *P]], F, uv)
    for i in range(n):
        a, b = P[i], P[(i + 1) % n]; p.add(back, [(a[0], y, a[1]), (a[0], y + t, a[1]), (b[0], y + t, b[1]), (b[0], y, b[1])], [0, 1, 2, 0, 2, 3], [(0, 0), (0, 1), (1, 1), (1, 0)])


def rounded(corners, r, n):
    """모서리를 둥글린 윤곽."""
    C = [np.array(c, float) for c in corners]; out = []
    for i, b in enumerate(C):
        a, c = C[i - 1], C[(i + 1) % len(C)]; u, v = (a - b) / np.linalg.norm(a - b), (c - b) / np.linalg.norm(c - b); k = r / math.tan(math.acos(np.clip(u @ v, -1, 1)) / 2)
        for t in np.linspace(0, 1, n): out.append((1 - t) ** 2 * (b + u * k) + 2 * t * (1 - t) * b + t * t * (b + v * k))
    return out


def sign_mats(p, seed): p.mat('pipe', '#ffffff', .5, .25, tex=paint('#a3a7a5', seed, 256, streak=.35, rust=.25, dirt=.3, edge=0)); p.mat('zinc', '#8b8f8e', .5, .4); p.mat('back', '#ffffff', .5, .3, tex=paint('#8d9190', seed + 1, 128, streak=.4, dirt=.1))


@prop('sign_stop', '「止まれ」 표지. 높이 2.6 m, 판 한 변 0.80 m')
def _(p, far):
    sign_mats(p, 93); post(p, far, .030, 2.62, 'pipe'); H = .693
    def go(d, k):
        w, h = 512 * k, 444 * k; d.rectangle([0, 0, w, h], fill='#e4e0d8'); m = .044; d.polygon([(w * (m * 1.35), h * m * .9), (w * (1 - m * 1.35), h * m * .9), (w / 2, h * (1 - m * 1.9))], fill='#a92a25'); letters(d, k, '止まれ', 256, 128, 92, '#ebe7de')
    p.mat('face', '#ffffff', .42, tex=wear(supersample((512, 444), go), 94, .10, .25, .12)); panel(p, far, rounded([(-.40, 2.55), (0, 2.55 - H), (.40, 2.55)], .035, 3 if far else 7), -.050, .003, 'face', 'back')
    for z in (2.18, 2.44): p.box('zinc', -.13 if z > 2.3 else -.07, .13 if z > 2.3 else .07, -.046, -.030, z - .015, z + .015); clamp(p, z, .031)


@prop('sign_hydrant', '「消火栓」 둥근 표지. 높이 2.9 m, 판 지름 0.575 m')
def _(p, far):
    sign_mats(p, 95); post(p, far, .030, 2.86, 'pipe'); p.mat('zinc', '#8b8f8e', .5, .4)
    def go(d, k): s = 384 * k; d.rectangle([0, 0, s, s], fill='#e4e0d8'); d.ellipse([s * .035, s * .035, s * .965, s * .965], fill='#a92a25'); letters(d, k, '消火栓', 192, 192, 98, '#ebe7de', True, 1.02)
    p.mat('face', '#ffffff', .42, tex=wear(supersample((384, 384), go), 96, .10, .25, .10)); A = np.linspace(0, 2 * math.pi, 20 if far else 48, endpoint=False); panel(p, far, [(.2875 * math.cos(a), 2.53 + .2875 * math.sin(a)) for a in A], -.050, .003, 'face', 'back')
    for z in (2.40, 2.66): p.box('zinc', -.10, .10, -.046, -.030, z - .015, z + .015); clamp(p, z, .031)


# ---------------------------------------------------------------- 자판기
DRINKS = ['#7a2a22', '#2c5a86', '#3f6b45', '#c28a2c', '#5a4030', '#c9c7bf', '#6a3a64', '#b85a34']
NAMES = ['ほし茶', 'みずいろ', '若葉', 'みかん', '珈琲', '白桃', 'ぶどう', '紅茶']


def labels():
    """음료 여덟 가지의 둘레 그림. 이름은 모두 지어냈다."""
    def go(d, k):
        for i, c in enumerate(DRINKS):
            x = i * 128 * k; w = 128 * k; h = 256 * k; d.rectangle([x, 0, x + w, h], fill=c); light = '#ece8dc' if i != 5 else '#a8574a'
            if i % 3 == 0: d.rectangle([x, h * .28, x + w, h * .74], fill=light); d.rectangle([x, h * .31, x + w, h * .325], fill=c); ink = c
            elif i % 3 == 1: d.polygon([(x, h * .62), (x + w * .5, h * .46), (x + w, h * .62), (x + w, h * .80), (x + w * .5, h * .66), (x, h * .80)], fill=light); ink = light
            else: d.ellipse([x + w * .06, h * .28, x + w * .94, h * .70], fill=light); ink = c
            letters(d, k, NAMES[i], i * 128 + 64, 256 * (.52 if i % 3 != 1 else .30), 24 if len(NAMES[i]) > 2 else 38, ink)
    return supersample((1024, 256), go, 2)


def drink(p, x, y, z, i, far, bottle):
    n = 8 if far else 14; part = p.parts['drink'][2] if 'drink' in p.parts else []; old = len(part)
    with p.at(x, y, z):
        if bottle: p.lathe('drink', [(.026, 0), (.029, .008), (.029, .125), (.024, .145), (.012, .170), (.012, .178)], n=n, cap0=False); p.lathe('cap', [(.0135, .176), (.0135, .194), (.012, .196)], n=n, cap0=False)
        else: p.lathe('drink', [(.023, 0), (.026, .006), (.026, .112)], n=n, cap0=False, cap1=False); p.lathe('tin', [(.026, .112), (.0225, .121), (.0215, .117), (0.001, .117)], n=n, cap0=False, cap1=False)
    part = p.parts['drink'][2]
    # 글자가 앞(-y)을 보도록 둘레를 돌린 뒤 이 음료의 칸으로 옮긴다. 옆면 그림이 두 번 감기지 않게 절반만 쓴다.
    for j in range(old, len(part)): u = np.clip((part[j][:, 0] - .25) , -.25, 1.); u = np.clip(.5 + (part[j][:, 0] - .75) * 1.9, .02, .98); part[j] = np.stack([(i + u) / 8, np.clip(part[j][:, 1], .02, .98)], 1)


def vending(p, far, seed, tone, title, band, faded):
    W, D, H = 1.00, .70, 1.83; f = -D / 2 - .03; back = f + .13; s = 1 if far else 2; w0, w1, z0, z1 = -.445, .275, .93, 1.655
    p.mat('shell_paint', '#ffffff', .42, tex=paint(tone, seed, 512, streak=.35, rust=.22 if faded else .0, dirt=.45, edge=.05, fade=.08)); p.mat('rail_paint', '#ffffff', .42, tex=paint(tone, seed + 5, 128, streak=.0, dirt=.08, edge=.03, fade=.05)); p.mat('dark', '#1d1f20', .6); p.mat('steel', '#8f9493', .35, .5); p.mat('trim', '#5c6061', .45, .3)
    p.rbox('shell_paint', -W / 2, W / 2, back - .01, D / 2, .06, H, r=.012, seg=s); p.box('dark', -W / 2 + .03, W / 2 - .03, f + .05, D / 2 - .03, 0, .06)
    # 문: 진열창 자리를 비우고 네 조각으로 두른다.
    for a, b, c, d in ((-W / 2, W / 2, .075, z0), (-W / 2, W / 2, z1, H), (-W / 2, w0, z0, z1), (w1, W / 2, z0, z1)): p.rbox('shell_paint' if d == z0 else 'rail_paint', a, b, f, back, c, d, r=.006, seg=1, skip=('+y',))
    p.mat('lamp', '#ffffff', .6, tex=Image.new('RGB', (8, 8), '#dfe3df'), emit='#8f9894'); p.face('lamp', (w0, back - .012, z0), (1, 0, 0), (0, 0, 1), w1 - w0, z1 - z0, fit=True)
    p.face('lamp', (w0, f + .02, z1 - .001), (0, 1, 0), (1, 0, 0), .10, w1 - w0, fit=True); p.box('trim', w0, w0 + .012, f + .012, back - .012, z0, z1); p.box('trim', w1 - .012, w1, f + .012, back - .012, z0, z1)
    p.mat('drink', '#ffffff', .30, tex=labels(), emit='#2c2c2c', emit_tex=True); p.mat('cap', '#d9d7ce', .5); p.mat('tin', '#9a9d9c', .35, .5); rng = np.random.default_rng(seed); step = .24
    def strip(d, k):
        for r in range(3):
            hot = r == 0 and faded; c = '#9c3a30' if hot else '#2f5d84'; y = r * 64; d.rectangle([0, y * k, 1024 * k, (y + 64) * k], fill='#d9dad3')
            for i in range(9): x = 1024 / 9 * i; d.rounded_rectangle([(x + 8) * k, (y + 5) * k, (x + 106) * k, (y + 27) * k], 5 * k, fill=c); letters(d, k, 'あったか〜い' if hot else 'つめた〜い', x + 57, y + 16, 15, '#e9e8e0'); letters(d, k, str([130, 120, 150, 160][(i * 7 + r) % 4]) + '円', x + 57, y + 46, 25, '#33373a')
    im = supersample((1024, 192), strip, 2); p.mat('price', '#ffffff', .35, tex=im, emit='#333333', emit_tex=True); p.mat('button', '#c9ccc6', .3, emit='#2a332a'); p.mat('sold', '#b23a26', .3, emit='#7a1608')
    for r in range(3):
        z = z0 + .012 + r * step; p.box('steel', w0 + .012, w1 - .012, f + .030, back - .014, z + .046, z + .052)
        p.face('price', (w0 + .012, f + .020, z), (1, 0, 0), (0, 0, 1), w1 - w0 - .024, .052, uv=[(0, (3 - r) / 3 - .01), (1, (3 - r) / 3 - .01), (1, (2 - r) / 3 + .01), (0, (2 - r) / 3 + .01)])
        for i in range(9):
            x = w0 + .012 + (w1 - w0 - .024) * (i + .5) / 9; drink(p, x, f + .066, z + .052, int(rng.integers(8)) if i % 3 else int((i // 3 + r * 3) % 8), far, r == 2 or (r == 1 and i > 5))
            if not far: p.rbox('sold' if rng.random() < .08 else 'button', x - .020, x + .020, f + .012, f + .024, z + .004, z + .013, r=.003, seg=1)
    p.mat('glass', '#c7d6d8', .06, .0, alpha=.13); p.face('glass', (w0, f + .008, z0), (1, 0, 0), (0, 0, 1), w1 - w0, z1 - z0, fit=True)
    # 머리판
    def head(d, k):
        d.rectangle([0, 0, 768 * k, 110 * k], fill=band); d.polygon([(0, 110 * k), (0, 74 * k), (300 * k, 96 * k), (768 * k, 60 * k), (768 * k, 110 * k)], fill='#e3dfd2'); letters(d, k, title, 250, 42, 50, '#ece8dc'); letters(d, k, 'のみもの', 640, 34, 30, '#ece8dc')
    p.mat('head', '#ffffff', .35, tex=wear(supersample((768, 110), head), seed + 1, .16 if faded else .05, .2), emit='#1c1c1c', emit_tex=True); p.box('trim', -.455, .455, f - .006, f, z1 + .030, H - .018); p.face('head', (-.445, f - .0065, z1 + .038), (1, 0, 0), (0, 0, 1), .89, .112, fit=True)
    # 돈 넣는 쪽
    p.rbox('steel', .315, .455, f - .008, f + .004, 1.02, 1.52, r=.005, seg=s); p.mat('led', '#0c1210', .3); p.box('led', .335, .435, f - .011, f - .006, 1.44, 1.485)
    p.mat('digit', '#8fd0a0', .4, emit='#4f9a62'); [p.box('digit', .415 - .016 * i - .008, .415 - .016 * i, f - .0118, f - .0108, 1.453, 1.472) for i in range(1 if not faded else 2)]
    p.box('dark', .335, .435, f - .012, f - .006, 1.335, 1.395); p.box('steel', .343, .427, f - .020, f - .010, 1.345, 1.358); p.rbox('trim', .345, .425, f - .018, f - .006, 1.215, 1.285, r=.006, seg=s); p.box('dark', .381, .389, f - .0195, f - .017, 1.232, 1.270)
    with p.at(.415, f - .008, 1.165, pitch=90): p.lathe('trim', [(.013, 0), (.013, .014), (.009, .017)], n=10 if far else 18)
    p.rbox('dark', .335, .435, f - .010, f - .002, 1.045, 1.125, r=.004, seg=1); p.box('steel', .345, .425, f - .012, f - .009, 1.085, 1.118)
    p.mat('tag', '#ffffff', .5, tex=wear(sticker(128, 160, seed + 3), seed, .1, .2)); p.plate('tag', .385, f - .001, .72, .11, .14); p.box('steel', .455, .462, f - .012, f, .95, 1.35)
    # 꺼내는 곳: 안으로 들어간 자리에 투명한 덮개가 걸린다.
    p.rbox('trim', -.40, .23, f - .012, f + .004, .255, .52, r=.010, seg=s); p.box('dark', -.375, .205, f - .0135, f - .010, .28, .495); p.mat('flap', '#4a5254', .15, .1)
    with p.at(0, f - .016, .492, pitch=-7): p.rbox('flap', -.37, .20, -.004, .004, -.205, 0, r=.003, seg=1); p.rbox('steel', -.13, -.04, -.012, -.003, -.180, -.150, r=.004, seg=1)
    # 아래 이음선, 다리, 옆 통풍구
    p.box('trim', -.49, .49, f - .0015, f, .60, .604); p.box('trim', -.49, .49, f - .0015, f, .185, .189)
    if not far:
        for k in range(9): p.box('dark', W / 2, W / 2 + .0015, .02, .26, .20 + k * .028, .212 + k * .028); p.box('dark', -W / 2 - .0015, -W / 2, .02, .26, .20 + k * .028, .212 + k * .028)
    p.path('dark', [(.30, D / 2, .16), (.30, D / 2 + .03, .10), (.42, D / 2 + .03, .02), (.62, D / 2 + .02, .008)], .007, n=6)


@prop('vending', '음료 자판기. 폭 1.00 m, 깊이 0.73 m, 높이 1.83 m. 진열창이 은은하게 빛난다. 뒤를 벽에서 5 cm 띄운다')
def _(p, far): vending(p, far, 101, '#c9c8bf', 'しおさい', '#3c6b7c', False)


@prop('vending_old', '바랜 붉은 자판기. 크기는 vending 과 같다')
def _(p, far): vending(p, far, 107, '#a04a3c', 'ゆうなぎ', '#7d3329', True)


@prop('vending_bin', '자판기 옆 빈 깡통 통. 높이 0.92 m')
def _(p, far):
    p.mat('bin_paint', '#ffffff', .6, tex=paint('#54706f', 111, 256, streak=.35, dirt=.55, edge=.06)); p.mat('dark', '#161817', .8); s = 1 if far else 3; X, Y = (1, 0, 0), (0, 1, 0); n = 20 if far else 40; ring = lambda k, z, e=6: oval((0, 0, z), X, Y, .19 * k, .19 * k, n, e)
    p.loft('bin_paint', [ring(.86, 0), ring(.88, .01), ring(1., .62), ring(1.03, .625), ring(1.03, .66), ring(.99, .665), ring(.98, .80), ring(.90, .885), ring(.72, .92)])
    for x in (-.085, .085):
        with p.at(x, -.186, .755, pitch=90): p.lathe('bin_paint', [(.060, -.01), (.060, .010), (.052, .012), (.050, .004)], n=12 if far else 26, cap0=False, cap1=False); p.disc('dark', 0, 0, .003, .052, 24)
    im = supersample((160, 110), lambda d, k: (d.rectangle([0, 0, 160 * k, 110 * k], fill='#d6d4c8'), letters(d, k, 'あきかん', 80, 38, 32, '#38575a'), letters(d, k, 'びん・ペット', 80, 80, 22, '#38575a'))); p.mat('tag', '#ffffff', .5, tex=wear(im, 112, .12, .4)); p.face('tag', (-.10, -.1835, .40), (1, 0, 0), (0, -.0374, .9993), .20, .138, fit=True)


# ---------------------------------------------------------------- 우체통
@prop('postbox', '빨간 둥근 우체통. 높이 1.38 m, 몸통 지름 0.40 m')
def _(p, far):
    n = 24 if far else 56; p.mat('red_paint', '#ffffff', .42, tex=paint('#9c2f27', 121, 512, streak=.28, rust=.25, dirt=.35, edge=0, fade=.13)); p.mat('stone', '#ffffff', .95, tex=paint('#8d8a82', 122, 256, dirt=.6, streak=.2, edge=.12)); p.mat('dark', '#120e0d', .8); p.mat('brass', '#8c7446', .4, .5)
    p.rbox('stone', -.25, .25, -.25, .25, -.04, .075, r=.014, seg=1 if far else 3); L = lambda *q: p.lathe('red_paint', list(q), n=n, cap0=False, cap1=False)
    L((.222, .075), (.222, .100), (.214, .112), (.206, .128), (.200, .145), (.200, .42)); L((.200, .42), (.207, .425), (.210, .435), (.207, .445), (.200, .45), (.200, 1.14)); L((.200, 1.14), (.208, 1.146), (.212, 1.158), (.226, 1.170), (.238, 1.180), (.241, 1.192), (.238, 1.206), (.224, 1.216), (.213, 1.232), (.196, 1.270), (.160, 1.312), (.108, 1.344), (.055, 1.358), (.030, 1.362), (.030, 1.372), (.018, 1.382), (.001, 1.385))
    # 몸통에 맞춰 휘어진 판. 각도는 앞을 0으로 둔다.
    def curved(mat, a0, a1, z0, z1, r, thick=.006, m=None):
        m = m or (4 if far else 12); A = np.radians(np.linspace(a0, a1, m + 1)); V = [((r + thick) * math.sin(a), -(r + thick) * math.cos(a), z) for z in (z0, z1) for a in A]; F = []
        for j in range(m): F += [j, j + 1, m + 2 + j, j, m + 2 + j, m + 1 + j]
        p.add(mat, V, F, [(j / m, 1 - i) for i in (0, 1) for j in range(m + 1)], smooth=True)
        for z, up in ((z0, False), (z1, True)):
            V = [(q * math.sin(a), -q * math.cos(a), z) for q in (r - .003, r + thick) for a in A]; F = []
            for j in range(m): q = [j, j + 1, m + 2 + j, m + 1 + j]; F += [q[0], q[2], q[1], q[0], q[3], q[2]] if up else [q[0], q[1], q[2], q[0], q[2], q[3]]
            p.add(mat, V, F, [(.5, .5)] * len(V))
        for a, k in ((A[0], 1), (A[-1], -1)):
            V = [((r - .003) * math.sin(a), -(r - .003) * math.cos(a), z0), ((r + thick) * math.sin(a), -(r + thick) * math.cos(a), z0), ((r + thick) * math.sin(a), -(r + thick) * math.cos(a), z1), ((r - .003) * math.sin(a), -(r - .003) * math.cos(a), z1)]; p.add(mat, V, [0, 1, 2, 0, 2, 3] if k > 0 else [0, 2, 1, 0, 3, 2], [(.5, .5)] * 4)
    # 투입구: 틀, 어두운 틈, 비를 막는 눈썹
    curved('red_paint', -31, 31, .985, 1.095, .200, .007); curved('dark', -25, 25, 1.026, 1.050, .2075, .0008); curved('red_paint', -29, 29, 1.056, 1.068, .206, .024)
    # 문과 경첩, 자물쇠, 안내판
    curved('red_paint', -36, 36, .165, .395, .200, .005)
    for z in (.21, .35):
        with p.at(-.205 * math.sin(math.radians(38)), -.205 * math.cos(math.radians(38)), z): p.lathe('red_paint', [(.009, -.022), (.009, .022)], n=10)
    with p.at(.205 * math.sin(.47), -.205 * math.cos(.47), .285, yaw=27, pitch=90): p.lathe('brass', [(.017, 0), (.017, .006), (.013, .009)], n=18); p.box('dark', -.002, .002, -.007, .007, .009, .0098)
    def info(d, k):
        d.rectangle([0, 0, 200 * k, 260 * k], fill='#dcd9cc'); d.rectangle([7 * k, 7 * k, 193 * k, 253 * k], outline='#8d3a32', width=3 * k); letters(d, k, '取集時刻', 100, 36, 30, '#7d3029')
        for i, t in enumerate(('平日', '土曜', '休日')): letters(d, k, t, 38, 86 + 44 * i, 22, '#474441'); letters(d, k, ('10:20 15:40', '11:10', '11:10')[i], 126, 86 + 44 * i, 19, '#474441'); d.line([(16 * k, (107 + 44 * i) * k), (184 * k, (107 + 44 * i) * k)], fill='#a9a497', width=2 * k)
        letters(d, k, '朝霧坂下', 100, 226, 22, '#474441')
    p.mat('info', '#ffffff', .45, tex=wear(supersample((200, 260), info), 123, .10, .3)); p.mat('rim', '#6f6a60', .45, .4); curved('rim', -26, 26, .635, .895, .200, .004); curved('info', -24, 24, .645, .885, .2005, .0045)
