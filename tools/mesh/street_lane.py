"""비탈 골목의 길가 물건: 가는 쇠 전봇대와 등, 전선 이음함, 인입 기둥, 쪽문, 발, 함지 화분, 나무 팻말.

치수는 사진에서 눈으로 잡은 값이다. 글자는 지어낸 마을 이름만 쓴다.
"""
import math
import numpy as np
from PIL import Image, ImageDraw
from street_lib import paint, prop, oval, noise, supersample, soft_columns
from street_signs import wear, letters
from street_shop import planks

X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)
rgb = lambda t: np.array([int(t[i:i + 2], 16) for i in (1, 3, 5)], float)


def zinc(w, h, tone, seed, rust=(), run=.35, low=.0):
    """아연 도금한 기둥. rust 는 (둘레 자리, 시작 높이, 폭, 길이, 세기)로 준 녹물 줄기다. 위가 y=0."""
    rng = np.random.default_rng(seed); y = np.linspace(0, 1, h)[:, None]; x = np.arange(w)[None] / w; a = np.ones((h, w, 3)) * rgb(tone)
    # 둘레 이음새가 보이지 않게 양 끝을 섞는다.
    def ring(cell): n = noise(w + w // 4, h, cell, rng); m = np.linspace(0, 1, w // 4); b = n[:, :w].copy(); b[:, :w // 4] = b[:, :w // 4] * m + n[:, w:] * (1 - m); return b
    a *= (.90 + .10 * ring(60) + .06 * ring(14) + .045 * ring(4))[..., None]
    s = soft_columns(w, h, w // 7, rng) * run; a = a * (1 - s[..., None]) + rgb('#77746a') * s[..., None]
    frayed = ring(5) * .6 + ring(18) * .4
    for u, top, wide, long, k in rust:
        d = np.abs((x - u + .5) % 1 - .5) + (frayed - .5) * wide * .9; t = np.clip((y - top) / long, 0, 1)
        m = np.clip(1.25 - d / (wide * (1 - .55 * t)), 0, 1) * np.clip((y - top + (frayed - .5) * .05) / .045, 0, 1) * (1 - t) ** .6 * k * (.55 + .6 * ring(9)); m = np.clip(m, 0, .92)[..., None]
        c = rgb('#b0672a') * (1 - t[..., None]) + rgb('#b98c50') * t[..., None]; a = a * (1 - m) + c * m
    if low: d = (np.clip((y - 1 + low) / low, 0, 1) ** 1.5 * (.4 + .6 * ring(20)))[..., None] * .75; a = a * (1 - d) + rgb('#6d624c') * d
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def hoop(p, r, z, h=.03, mat='zinc', n=20, bolt=True):
    p.lathe(mat, [(r, z - h / 2), (r + .004, z - h / 2), (r + .004, z + h / 2), (r, z + h / 2)], n=n, cap0=False, cap1=False)
    if bolt:
        p.rbox(mat, r - .002, r + .030, -.014, .014, z - h * .6, z + h * .6, r=.003, seg=1); p.seg(mat, (r + .017, -.028, z), (r + .017, .028, z), .0055, n=6)


def wrap_plate(p, mat, r, z0, z1, a, n, at=0.):
    """기둥에 감긴 얇은 판. at 은 앞(-y)에서 돌린 각이다."""
    V, UV = [], []
    for i in range(n + 1):
        t = -a + 2 * a * i / n + at
        for j, z in enumerate((z0, z1)): V.append((r * math.sin(t), -r * math.cos(t), z)); UV.append((i / n, 1 - j))
    p.add(mat, V, sum(([2 * i, 2 * i + 2, 2 * i + 3, 2 * i, 2 * i + 3, 2 * i + 1] for i in range(n)), []), UV, smooth=True)


def coil(p, mat, c, R, H, r, turns, seed, n, m):
    """묶어서 걸어 둔 남은 전선. 고리마다 조금씩 어긋난다."""
    rng = np.random.default_rng(seed); pts = []
    for i in range(turns * n + 1):
        a = 2 * math.pi * i / n; k = 1 + .06 * math.sin(a * .37 + seed); off = .012 * math.sin(a * .5 + seed)
        pts.append((c[0] + R * k * math.sin(a), c[1] + off + .006 * (i // n), c[2] - H + H * k * math.cos(a)))
    p.path(mat, pts, r, n=m, bend=.01, steps=2)


def metals(p):
    p.mat('zinc', '#8f9493', .48, .45); p.mat('black', '#1b1d1e', .72)


# ---------------------------------------------------------------- 가는 쇠 전봇대
@prop('pole_steel', '골목의 가는 쇠 전봇대. 높이 8.0 m. 녹물이 흐르고 마을 이름 띠(앞 +Z)를 감았다. 전선은 5.6~7.6 m에 건다')
def _(p, far):
    metals(p); n = 12 if far else 28; f = lambda z: .088 - .0036 * z
    p.mat('low', '#ffffff', .55, .15, tex=zinc(256, 1024, '#a9adab', 401, ((.70, .02, .034, .80, 1.), (.73, .34, .060, .60, 1.), (.40, .1, .026, .6, .8), (.12, .5, .040, .4, .8)), low=.10))
    p.mat('high', '#ffffff', .55, .15, tex=zinc(256, 1024, '#a9adab', 402, ((.70, .10, .028, .9, .9), (.32, .35, .02, .4, .7))))
    p.lathe('low', [(f(z), z) for z in (-.5, 0, 2.0, 4.0)], n=n, cap0=False, cap1=False); p.lathe('high', [(f(z), z) for z in (4.0, 6.0, 7.96)] + [(f(8) * .8, 8.0)], n=n, cap0=False)
    def name(d, k):
        d.rectangle([0, 0, 128 * k, 512 * k], fill='#a4543c'); letters(d, k, '朝霧町', 64, 175, 66, '#e9ddcd', True, 1.2); letters(d, k, '山手', 64, 352, 46, '#e9ddcd', True, 1.15); d.line([(20 * k, 428 * k), (108 * k, 428 * k)], fill='#e9ddcd', width=4 * k); letters(d, k, '火の用心', 64, 458, 24, '#e9ddcd')
        for z in (14, 498): d.line([(8 * k, z * k), (120 * k, z * k)], fill='#d8c5b0', width=3 * k)
    p.mat('name', '#ffffff', .6, tex=wear(supersample((128, 512), name, 2), 403, .22, .35, .25)); wrap_plate(p, 'name', f(2) + .003, 1.42, 2.30, 1.45, 4 if far else 14)
    if far: p.box('zinc', -.055, .055, -.115, -.08, 2.72, 3.04); return
    p.lathe('low', [(f(1.4) + .003, 1.405), (f(1.4) + .005, 1.42)], n=n, cap0=False, cap1=False)
    # 흰 표지와 봉인지, 띠쇠
    def tag(d, k): d.rectangle([0, 0, 96 * k, 256 * k], fill='#d9d8ca'); letters(d, k, '朝霧支', 48, 82, 40, '#34424c', True); letters(d, k, '26', 48, 200, 46, '#34424c')
    p.mat('tag', '#ffffff', .5, tex=wear(supersample((96, 256), tag, 2), 404, .1, .3, .1)); p.rbox('zinc', -.052, .052, -.108, -.078, 2.70, 3.02, r=.004, seg=1); p.plate('tag', 0, -.1086, 2.712, .092, .296)
    for z in (2.74, 2.98, 4.62, 5.60, 5.86, 6.62, 7.36, 7.60): hoop(p, f(z), z, .030 if z < 4 else .045)
    # 디딤쇠. 어린아이가 못 오르게 높은 곳부터 박는다.
    for i, z in enumerate(np.arange(3.3, 7.3, .42)):
        s = 1 if i % 2 else -1; r = f(z); p.path('zinc', [(s * (r - .01), .02, z), (s * (r + .13), .02, z), (s * (r + .13), .02, z + .028)], .0075, n=7, bend=.012)
    # 완금 대신 짧은 걸이와 흰 애자
    p.mat('china', '#d8d7cf', .22)
    for z, s in ((7.60, 1), (7.36, -1), (6.62, 1)):
        r = f(z); p.path('zinc', [(s * r, 0, z), (s * (r + .11), 0, z), (s * (r + .11), 0, z + .035)], .009, n=8, bend=.02)
        with p.at(s * (r + .11), 0, z + .03): p.lathe('china', [(.013, 0), (.027, .010), (.031, .026), (.020, .040), (.028, .054), (.024, .072), (.008, .080)], n=16, cap0=False)
    # 기둥을 타고 내리는 전선과 전선관, 여분의 고리
    a = 2.4; c, s = math.cos(a), math.sin(a); q = .015
    p.mat('duct', '#ffffff', .6, tex=paint('#7f807b', 405, 128, streak=.5, edge=0)); p.path('duct', [(c * (f(z) + q), s * (f(z) + q), z) for z in (-.05, 2.0, 4.5)], q, n=10, bend=.02)
    for z in (.5, 1.2, 3.4, 4.4): hoop(p, f(z) + .001, z, .018, bolt=False); p.ring('zinc', (c * (f(z) + q), s * (f(z) + q), z), q + .002, .003, axis='z', n=10, m=4)
    p.path('black', [(c * .10, s * .10, 4.48), (c * .13, s * .13, 5.0), (.02, .10, 5.50), (.09, .05, 5.84)], .008, n=6, bend=.12)
    p.path('black', [(.07, .02, 5.60), (.16, -.02, 5.42), (.20, .03, 5.66), (.09, .03, 5.90)], .006, n=6, bend=.10)
    p.path('black', [(-.07, .0, 6.60), (-.16, .03, 6.28), (-.12, .02, 5.95), (-.07, .0, 5.88)], .006, n=6, bend=.12)
    coil(p, 'black', (-.12, .02, 5.84), .13, .16, .0055, 3, 3, 14, 5)


@prop('pole_tube', '이음 없이 매끈한 잿빛 쇠 기둥. 높이 8.2 m, 지름 0.22 m. 볼트와 감은 철사')
def _(p, far):
    metals(p); n = 14 if far else 36; f = lambda z: .112 - .0034 * z
    p.mat('low', '#ffffff', .42, .1, tex=zinc(384, 1024, '#8b9296', 406, ((.18, .55, .010, .35, .45), (.71, .2, .008, .5, .35)), run=.16, low=.10)); p.mat('high', '#ffffff', .42, .1, tex=zinc(256, 1024, '#878e93', 407, ((.4, .2, .008, .6, .4),), run=.16))
    # 짧은 관을 겹쳐 끼운 기둥이라 이음마다 얇은 턱이 진다.
    p.lathe('low', [(f(-.5) + .004, -.5), (f(0) + .004, 0), (f(1.62) + .004, 1.62), (f(1.62) + .0005, 1.625), (f(3.2) + .003, 3.2)], n=n, cap0=False, cap1=False)
    p.lathe('high', [(f(3.2) + .003, 3.2), (f(3.2), 3.205), (f(4.9) + .002, 4.9), (f(4.9) - .001, 4.905), (f(8.1), 8.1), (f(8.1) * .82, 8.18), (.012, 8.20)], n=n, cap0=False)
    if far: return
    for a, z in ((-1.1, .92), (-1.1, 1.98), (2.0, 1.45), (2.0, 2.55), (-1.1, 3.6), (2.0, 4.2)):
        r = f(z) + .003
        with p.at(r * math.cos(a), r * math.sin(a), z, yaw=math.degrees(a) + 90, pitch=90): p.lathe('zinc', [(.017, 0), (.0165, .004), (.011, .009), (.002, .011)], n=14, cap0=False)
    # 늘어진 철사 한 바퀴와 꼬인 끝
    t = np.linspace(0, 2 * math.pi, 29); r = f(1.35) + .006; p.path('black', [(r * math.cos(a), r * math.sin(a), 1.36 + .035 * math.sin(a * 1. + .6) + .008 * math.sin(3 * a)) for a in t], .0022, n=5, bend=.004, steps=2); p.path('black', [(r, 0, 1.38), (r + .012, -.012, 1.36), (r + .006, -.03, 1.345)], .0022, n=5)
    for z in (6.7, 7.0, 7.3): hoop(p, f(z), z, .045)


# ---------------------------------------------------------------- 형광 가로등
def lamp(p, far, long=.98):
    """비스듬히 올려 단 형광 가로등. 기둥 가운데가 원점이고 +x 로 뻗는다."""
    metals(p); s = 1 if far else 3; p.mat('shell', '#ffffff', .45, .1, tex=paint('#b9beba', 408, 256, streak=.30, rust=.14, dirt=.15, edge=.08)); p.mat('lens', '#ffffff', .22, tex=paint('#ddd9c4', 409, 128, streak=.22, dirt=.5, edge=.25)); p.mat('tube', '#f4f2e6', .3)
    with p.at(.06, 0, .02, roll=-52):
        # 갓은 위가 좁고 등은 아래를 본다.
        p.loft('shell', [oval((x, 0, .030), Y, Z, w, h, 10 if far else 24, 3.2) for x, w, h in ((.10, .040, .022), (.13, .078, .040), (.20, .092, .048), (long - .06, .092, .048), (long - .02, .080, .040), (long, .040, .022))])
        p.rbox('lens', .20, long - .07, -.074, .074, -.048, -.012, r=.016, seg=s)
        for x in (.19, long - .065): p.rbox('shell', x - .012, x + .012, -.083, .083, -.052, .0, r=.004, seg=1)
        if not far:
            for y in (-.032, .032): p.seg('tube', (.23, y, -.0505), (long - .10, y, -.0505), .004, n=6)
            for x in (.33, .75): p.box('zinc', x - .02, x + .02, -.098, -.088, -.01, .045); p.box('zinc', x - .02, x + .02, .088, .098, -.01, .045)
        p.path('zinc', [(-.02, 0, .02), (.14, 0, .03)], .021, n=8 if far else 14)
    if not far: p.path('black', [(.05, .03, -.06), (.12, .06, .10), (.17, .04, .24)], .0055, n=6, bend=.06)


@prop('lamp_tilt', '골목의 비스듬한 형광 가로등. 길이 1.0 m. 기둥 가운데가 원점이고 등은 로컬 +x 쪽 위로 뻗는다. 기둥 지름 0.13 m쯤')
def _(p, far):
    lamp(p, far)
    if not far:
        for z in (-.06, .10): hoop(p, .066, z, .034, n=24)
        p.rbox('zinc', .055, .085, -.03, .03, -.08, .12, r=.004, seg=1)


@prop('pole_lamp_slim', '담 모서리에 선 가는 가로등 기둥. 높이 5.9 m. 등은 로컬 +x, 담에 묶는 띠쇠는 로컬 -y(+Z) 쪽')
def _(p, far):
    n = 10 if far else 22; metals(p); p.mat('low', '#ffffff', .5, .2, tex=zinc(256, 1024, '#a3aaa9', 410, ((.80, .0, .12, .9, .9), (.35, .15, .05, .6, .7)), low=.08)); p.mat('high', '#ffffff', .5, .2, tex=zinc(128, 512, '#a7b3b4', 411, ((.5, .7, .06, .3, .7),)))
    p.lathe('low', [(.052, -.4), (.052, 2.35), (.046, 2.40), (.044, 2.42)], n=n, cap0=False, cap1=False); p.lathe('high', [(.043, 2.40), (.043, 5.86), (.030, 5.90)], n=n, cap0=False)
    with p.at(0, 0, 4.62): lamp(p, far, .92)
    if far: return
    for z in (4.54, 4.70, 5.45, 5.68): hoop(p, .043, z, .030)
    # 담에 기둥을 묶은 띠쇠와 앵커, 밑동의 굵은 이음쇠
    for z in (.10, .95):
        hoop(p, .052, z, .042, bolt=False)
        for s in (-1, 1): p.rbox('zinc', s * .066 - .016, s * .066 + .016, -.085, .0, z - .021, z + .021, r=.004, seg=1); p.seg('zinc', (s * .066, -.095, z), (s * .066, .012, z), .007, n=8)
    p.rbox('zinc', -.034, .034, -.082, -.045, 1.22, 1.38, r=.008, seg=2); p.path('black', [(0, -.06, 1.38), (.01, -.056, 2.2), (.0, -.050, 4.5)], .005, n=6, bend=.02)
    p.path('black', [(.03, -.03, 5.68), (.13, -.02, 5.45), (.06, 0, 5.20), (.08, .02, 4.8)], .007, n=6, bend=.10); p.path('black', [(-.03, .03, 5.45), (-.10, .04, 5.20), (-.05, .04, 4.95), (0, .045, 4.6)], .006, n=6, bend=.08)


# ---------------------------------------------------------------- 전선에 매단 것
@prop('closure', '전선에 매단 통신선 이음함. 길이 0.62 m(로컬 x). 전선이 지나는 높이가 원점이다')
def _(p, far):
    metals(p); p.mat('box_paint', '#ffffff', .5, tex=paint('#8e9391', 412, 256, streak=.4, dirt=.1, edge=.12)); s = 1 if far else 3
    p.rbox('box_paint', -.29, .29, -.085, .085, -.235, -.055, r=.030, seg=s)
    for q in (-1, 1): p.rbox('black', q * .30 - .018, q * .30 + .018, -.074, .074, -.222, -.068, r=.014, seg=1); p.seg('black', (q * .31, 0, -.12), (q * .42, 0, -.02), .012, n=5 if far else 8)
    if far: return
    p.box('black', -.292, .292, -.0865, .0865, -.150, -.145)
    for x in (-.20, .20): p.rbox('zinc', x - .014, x + .014, -.030, .030, -.060, .012, r=.004, seg=1); p.ring('zinc', (x, 0, .0), .014, .004, axis='x', n=12, m=5); p.rbox('zinc', x - .018, x + .018, -.094, .094, -.165, -.130, r=.004, seg=1)
    for q in (-1, 1): p.path('black', [(q * .30, .04, -.17), (q * .42, .05, -.24), (q * .50, .02, -.12), (q * .56, 0, -.01)], .007, n=6, bend=.08)


@prop('cable_coil', '전봇대에 걸어 둔 여분 전선 뭉치. 지름 0.40 m. 거는 자리가 원점이다')
def _(p, far):
    metals(p); coil(p, 'black', (0, -.02, 0), .15, .19, .0065, 2 if far else 5, 7, 9 if far else 22, 3 if far else 6)
    if not far:
        for a in (0, 2.1, 4.2): x, z = .15 * math.sin(a), -.19 + .19 * math.cos(a); p.rbox('zinc', x - .015, x + .015, -.045, .025, z - .012, z + .012, r=.005, seg=1)


@prop('guy_sleeve', '버팀줄 아랫부분의 주황 덮개. 길이 2.1 m(로컬 y 위로). 아래 끝이 원점이다')
def _(p, far):
    rng = np.random.default_rng(413); h, w = 512, 64; y = np.linspace(0, 1, h)[:, None]; a = np.ones((h, w, 3)) * rgb('#d98a1c'); a *= (.92 + .13 * noise(w, h, 40, rng) + .06 * noise(w, h, 6, rng))[..., None]
    fade = (np.clip(1 - y * 2.2, 0, 1) * .25)[..., None]; a = a * (1 - fade) + rgb('#e6b96a') * fade; d = (np.clip((y - .84) / .16, 0, 1) * (.4 + .6 * noise(w, h, 9, rng)))[..., None] * .8; a = a * (1 - d) + rgb('#6b5c45') * d
    metals(p); p.mat('sleeve', '#ffffff', .5, tex=Image.fromarray(a.clip(0, 255).astype(np.uint8))); n = 8 if far else 20
    p.lathe('sleeve', [(.038, .03), (.041, .06), (.041, 2.06), (.038, 2.09), (.020, 2.10)], n=n, cap0=False); p.seg('zinc', (0, 0, -.12), (0, 0, .10), .010, n=6)
    if not far:
        for z in (.12, 1.05, 1.98): p.lathe('sleeve', [(.041, z - .012), (.0435, z - .010), (.0435, z + .010), (.041, z + .012)], n=n, cap0=False, cap1=False)
        p.ring('zinc', (0, 0, -.02), .030, .008, n=16, m=6)


@prop('pole_net', '전봇대 밑동에 감아 둔 쓰레기 그물. 높이 1.25 m, 아래 폭 0.75 m. pole 과 같은 자리에 놓는다')
def _(p, far):
    im = Image.new('RGBA', (128, 128), (160, 162, 110, 0)); d = ImageDraw.Draw(im)
    for k in range(0, 129, 8): d.line([(k, 0), (k, 128)], fill=(172, 173, 122, 255), width=3); d.line([(0, k), (128, k)], fill=(150, 153, 100, 255), width=3)
    p.mat('net', '#ffffff', .8, tex=im, mask=True, double=True); p.mat('inner', '#8b8d64', .95, double=True); p.mat('cord', '#5d7a56', .85)
    n = 20 if far else 72; rng = np.random.default_rng(414); ph = rng.uniform(0, 6.28, 6); w = np.linspace(0, 2 * math.pi, n + 1)
    def skin(mat, rows, k, uv):
        V, UV = [], []
        for t in np.linspace(0, 1, rows + 1):
            z = 1.25 - 1.20 * t; r = .178 + .19 * t ** .8 - .05 * max(0, t - .75); fold = (.006 + .050 * t) * (np.sin(9 * w + ph[0] + 1.6 * t) * .6 + np.sin(5 * w + ph[1] - t) * .4 + .25 * np.sin(17 * w + ph[2])); hem = .05 * t ** 3 * np.sin(3 * w + ph[3])
            V += list(np.stack([(r + fold) * k * np.cos(w), (r + fold) * k * np.sin(w), np.full(n + 1, z) + hem], 1)); UV += [(a / 6.2832 * uv, t * uv * .7) for a in w]
        F = []; m = n + 1
        for i in range(rows):
            for j in range(n): a, b, c, e = i * m + j, i * m + j + 1, (i + 1) * m + j + 1, (i + 1) * m + j; F += [a, c, b, a, e, c]
        p.add(mat, V, F, UV, smooth=True)
    skin('net', 5 if far else 16, 1., 7); skin('inner', 3 if far else 8, .93, 1)
    p.ring('cord', (0, 0, 1.19), .186, .006, axis='z', n=n // 2, m=4 if far else 6)
    if not far:
        p.path('cord', [(.0, -.19, 1.19), (.03, -.22, 1.10), (.02, -.235, .98)], .005, n=5, bend=.03)
        # 끈 위로 삐져나온 그물 자락
        V, UV = [], []
        for t in (0, .5, 1):
            r = .180 + .055 * t; f = .012 * t * np.sin(11 * w + ph[4]); V += list(np.stack([(r + f) * np.cos(w), (r + f) * np.sin(w), np.full(n + 1, 1.19 + .10 * t) + .03 * t * np.sin(4 * w + ph[5])], 1)); UV += [(a / 6.2832 * 7, t * .5) for a in w]
        m = n + 1; p.add('net', V, sum(([i * m + j, i * m + j + 1, (i + 1) * m + j + 1, i * m + j, (i + 1) * m + j + 1, (i + 1) * m + j] for i in range(2) for j in range(n)), []), UV, smooth=True)


@prop('pole_intake', '집 마당에 선 전기 인입 기둥. 높이 6.4 m. 전선관 두 줄과 물방울 모자, 이음 상자')
def _(p, far):
    metals(p); n = 8 if far else 18; p.mat('pipe', '#ffffff', .5, .2, tex=zinc(128, 1024, '#9ba09f', 415, ((.3, .1, .07, .8, .6),), low=.06)); p.mat('box_paint', '#ffffff', .5, tex=paint('#a8aca6', 416, 128, streak=.4, rust=.15, dirt=.2))
    p.lathe('pipe', [(.052, -.4), (.052, 5.75), (.040, 5.78)], n=n, cap0=False); hood = lambda x, y, z, s: (p.path('black', [(x, y, z), (x, y, z + .06), (x + s * .07, y, z + .085), (x + s * .11, y, z + .03)], .030, n=n, bend=.05))
    for x, y, top, r, s in ((.075, -.02, 5.62, .024, 1), (-.10, .01, 6.30, .022, -1)):
        p.lathe_at('pipe', x, y, 0, [(r, -.05 if x > 0 else 3.4), (r, top)], n); hood(x, y, top, s)
    p.rbox('box_paint', -.085, .085, -.17, -.055, 4.62, 4.88, r=.012, seg=1 if far else 2); p.rbox('box_paint', -.10, .10, -.182, -.052, 4.875, 4.895, r=.004, seg=1)
    if far: return
    for z in (.4, 1.7, 3.0, 3.6, 4.4, 5.1, 5.6): hoop(p, .052, z, .026, bolt=False); p.bar('zinc', (-.125 if z > 3.4 else -.04, -.035, z), (.105, -.045, z), .008, .026)
    for q in (-.03, 0, .03): p.path('black', [(.075 + .10, -.02 + q, 5.66), (.24, q, 5.50), (.20, q * 2, 5.72), (.10, q * 2, 5.80)], .0055, n=6, bend=.08); p.path('black', [(-.21, .01 + q, 6.34), (-.30, q, 6.12), (-.27, q, 6.40)], .0055, n=6, bend=.08)
    coil(p, 'black', (-.24, .02, 6.10), .11, .30, .0055, 2, 5, 18, 5)


# ---------------------------------------------------------------- 문과 난간
def bronze(p): p.mat('bronze_paint', '#ffffff', .42, .25, tex=paint('#3b3632', 417, 256, streak=.18, dirt=.45, edge=-.25, fade=.10)); p.mat('cap', '#ffffff', .6, tex=paint('#b9b3a4', 418, 128, streak=.2, dirt=.3)); metals(p)


@prop('gate_slat', '낮은 쪽문. 검은 살과 희끗한 끝마개. 기둥 바깥 폭 1.22 m, 높이 1.02 m')
def _(p, far):
    bronze(p); s = 1 if far else 2
    for x in (-.56, .56): p.rbox('bronze_paint', x - .045, x + .045, -.045, .045, -.25, 1.0, r=.006, seg=s); p.rbox('cap', x - .049, x + .049, -.049, .049, .995, 1.022, r=.008, seg=s)
    for x in (-.475, .475): p.rbox('bronze_paint', x - .022, x + .022, -.020, .020, .07, .93, r=.004, seg=s)
    for z in (.14, .80): p.rbox('bronze_paint', -.46, .46, -.013, .013, z - .028, z + .028, r=.004, seg=s)
    for i in range(9):
        x = -.40 + i * .10; p.rbox('bronze_paint', x - .013, x + .013, -.031, -.012, .05, .915, r=.003, seg=1)
        if not far: p.rbox('cap', x - .0145, x + .0145, -.033, -.010, .912, .926, r=.003, seg=1)
    if far: return
    for z in (.22, .74):
        p.seg('zinc', (-.508, -.012, z - .05), (-.508, -.012, z + .05), .009, n=10); p.rbox('zinc', -.555, -.455, -.026, -.019, z - .018, z + .018, r=.002, seg=1)
        for x in (-.545, -.465):
            with p.at(x, -.026, z, pitch=90): p.lathe('zinc', [(.006, 0), (.004, .003), (.001, .004)], n=8, cap0=False)
    # 걸쇠와 손잡이
    p.rbox('bronze_paint', .37, .53, -.040, -.030, .60, .632, r=.003, seg=1); p.path('zinc', [(.41, -.038, .616), (.41, -.075, .616), (.41, -.075, .566)], .006, n=8, bend=.012); p.rbox('zinc', .515, .560, -.056, -.044, .585, .647, r=.003, seg=1)


@prop('rail_bars', '검은 살 난간 한 칸. 길이 1.80 m(로컬 x), 높이 0.90 m. 손잡이 윗면이 둥글다. 비탈에서는 기울여 놓는다')
def _(p, far):
    bronze(p); n = 8 if far else 20; s = 1 if far else 2
    p.loft('bronze_paint', [oval((x, 0, .880), Y, Z, .034 * k, .020 * k, n, 2.8) for x, k in ((-.93, .55), (-.925, .9), (-.91, 1), (.91, 1), (.925, .9), (.93, .55))]); p.rbox('bronze_paint', -.90, .90, -.016, .016, .10, .135, r=.004, seg=s); p.rbox('bronze_paint', -.90, .90, -.012, .012, .805, .835, r=.004, seg=s)
    for x in (-.86, .86): p.rbox('bronze_paint', x - .024, x + .024, -.024, .024, -.25, .868, r=.005, seg=s)
    for i in range(14): x = -.78 + i * .12; p.rbox('bronze_paint', x - .010, x + .010, -.010, .010, .13, .81, r=.002, seg=1, skip=('+z', '-z'))
    if not far:
        for x in (-.86, .86): p.lathe_at('zinc', x, 0, 0, [(.055, -.004), (.055, .006), (.030, .010)], 16)


# ---------------------------------------------------------------- 발, 접시, 화분, 팻말
@prop('blind_reed', '처마에 매단 주황빛 갈대발. 폭 1.30 m, 길이 1.12 m. 매단 끝이 원점이고 아래가 바깥(+Z)으로 0.34 m 나온다')
def _(p, far):
    rng = np.random.default_rng(419); w = 256; t = np.repeat(rng.random((128, 1)), w, 1) * .5 + .5 * np.asarray(Image.fromarray((rng.random((128, 9)) * 255).astype(np.uint8)).resize((w, 128), Image.BICUBIC), float) / 255
    a = rgb('#c67a3a') * (.72 + .50 * t)[..., None]; a = np.repeat(a, 2, 0)
    # 천장 쪽은 덜 바래고 볕을 받은 아래가 희끗하다.
    y = np.linspace(0, 1, 256)[:, None, None]; sun = .22 * y * noise(w, 256, 70, rng)[..., None] * 1.6; a = a * (1 - sun) + rgb('#dfb27a') * sun
    p.mat('reed_paint', '#ffffff', .75, tex=Image.fromarray(a.clip(0, 255).astype(np.uint8)), double=True); p.mat('string', '#8a5a34', .9); p.mat('batten', '#ffffff', .7, tex=planks('#8f5a32', 420)); q = lambda u: (-.34 * u + .035 * math.sin(math.pi * u), -1.12 * u * .955 - .02 * u * u); H = .65
    if far:
        U = np.linspace(0, 1, 6); V = [(x, *q(u)) for u in U for x in (-H, H)]; p.add('reed_paint', V, sum(([2 * i, 2 * i + 3, 2 * i + 1, 2 * i, 2 * i + 2, 2 * i + 3] for i in range(5)), []), [(x, u) for u in U for x in (0, 1)], smooth=True)
    else:
        k = 78
        for i in range(k):
            u = (i + .5) / k; y0, z0 = q(u); e = rng.uniform(-.006, .006, 2); b = rng.uniform(-.0012, .0012); r = rng.uniform(.0046, .0060); V, UV = [], []
            for x, v in ((-H + e[0], 0), (0, .5), (H + e[1], 1)):
                for j in range(5): g = math.pi / 2 * j; V.append((x, y0 + r * math.cos(g) * .8 + (b if v == .5 else 0), z0 + r * math.sin(g) * 1.25)); UV.append((v, u + .003 * (j % 2)))
            p.add('reed_paint', V, sum(([m * 5 + j, m * 5 + j + 1, m * 5 + j + 6, m * 5 + j, m * 5 + j + 6, m * 5 + j + 5] for m in range(2) for j in range(4)), []), UV, smooth=True)
        for x in (-.56, -.28, 0, .28, .56):
            for off in (-.0075, .0075): p.path('string', [(x, q(u)[0] + off, q(u)[1]) for u in np.linspace(0, 1, 7)], .0016, n=4, bend=.01, steps=2)
        for x in (-.45, .45): p.path('string', [(x, 0, -.01), (x, .015, .07)], .0025, n=5); p.ring('string', (x, .018, .085), .014, .003, axis='x', n=10, m=4)
    for u in (0, 1): y0, z0 = q(u); p.rbox('batten', -H - .015, H + .015, y0 - .010, y0 + .010, z0 - .016, z0 + .016, r=.004, seg=1 if far else 2)


@prop('dish', '지붕 끝에 단 위성 접시. 폭 0.46 m. 벽 받침 밑이 원점이고 앞(+Z) 위를 본다')
def _(p, far):
    metals(p); p.mat('dish_paint', '#ffffff', .5, tex=paint('#c4c5bf', 421, 256, streak=.45, rust=.12, dirt=.3)); n = 14 if far else 36; m = 3 if far else 7; p.path('zinc', [(0, 0, 0), (0, -.10, .02), (0, -.12, .10), (0, -.12, .34)], .017, n=6 if far else 12, bend=.05)
    with p.at(0, -.17, .38, pitch=48):
        R = [(.235 * t, .055 * t * t) for t in np.linspace(.02, 1, m + 1)]; p.lathe('dish_paint', [(r, z - .008) for r, z in R] + [(.241, .049), (.241, .057)] + R[::-1], n=n, cap0=False, cap1=False)
        p.path('zinc', [(0, -.235, .03), (0, -.24, .10), (0, -.10, .30)], .008, n=5 if far else 9, bend=.05); p.rbox('dish_paint', -.026, .026, -.128, -.050, .262, .325, r=.012, seg=1 if far else 2)
        if not far: p.rbox('zinc', -.045, .045, -.05, .05, -.055, -.004, r=.006, seg=1); p.path('black', [(0, -.08, .30), (.01, -.20, .16), (0, -.23, .02), (.01, -.06, -.06)], .004, n=5, bend=.05)


@prop('tub_oval', '마당에 버려 둔 타원 함지 화분. 폭 0.78 m, 높이 0.27 m. 흙과 잡초 몇 포기')
def _(p, far):
    n = 18 if far else 48; s = lambda a, b, z: oval((0, 0, z), X, Y, a, b, n, 2.5); p.mat('tub_paint', '#ffffff', .7, tex=paint('#aaa597', 422, 256, streak=.45, dirt=.55, edge=0, fade=.12)); p.mat('soil', '#ffffff', 1., tex=paint('#443a2b', 423, 128, streak=0, dirt=.4, edge=.1, fade=.4))
    p.loft('tub_paint', [s(.300, .120, 0), s(.312, .130, .012), s(.335, .148, .12), s(.352, .160, .225), s(.356, .163, .232), s(.382, .182, .236), s(.389, .188, .248), s(.387, .187, .262), s(.378, .180, .270), s(.352, .158, .268), s(.344, .152, .255), s(.336, .146, .19)], caps=False)
    w = s(.337, .147, .200); rng = np.random.default_rng(424); V = [(0, 0, .215)] + [(x * .55, y * .55, .212 + .016 * rng.random()) for x, y, _ in w] + [tuple(v) for v in w]
    p.add('soil', V, sum(([0, 1 + j, 1 + (j + 1) % n, 1 + j, 1 + n + j, 1 + n + (j + 1) % n, 1 + j, 1 + n + (j + 1) % n, 1 + (j + 1) % n] for j in range(n)), []), [(.5 + v[0], .5 + v[1]) for v in V], smooth=True)
    p.mat('weed', '#64813c', .85, double=True); p.mat('straw', '#a5925c', .9, double=True)
    for i in range(16 if far else 70):
        x, y = rng.uniform(-.25, .25), rng.uniform(-.09, .09); a = rng.uniform(0, 6.28); h = rng.uniform(.05, .20); l = rng.uniform(.02, .11); u = np.array((math.cos(a), math.sin(a), 0)); v = np.array((-u[1], u[0], 0)) * rng.uniform(.0025, .0045); o = np.array((x, y, .205))
        p.add('straw' if i % 4 == 0 else 'weed', [o - v, o + v, o + u * l * .4 + v * .8 + (0, 0, h * .65), o + u * l * .4 - v * .8 + (0, 0, h * .65), o + u * l + (0, 0, h)], [0, 1, 2, 0, 2, 3, 3, 2, 4], [(0, 0)] * 5, smooth=True)


@prop('sign_plank', '비탈에 박아 둔 낡은 나무 팻말. 폭 0.64 m, 높이 1.05 m. 글은 비바람에 지워졌다')
def _(p, far):
    rng = np.random.default_rng(425); w, h = 512, 256; g = np.asarray(Image.fromarray((rng.random((h // 5, 6)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), float) / 255; f = np.asarray(Image.fromarray((rng.random((h // 2, 12)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), float) / 255
    a = rgb('#857a69') * (.66 + .36 * g + .26 * f)[..., None]; crack = (np.asarray(Image.fromarray(((rng.random((h // 3, 5)) > .90) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), float) / 255)[..., None]; a *= 1 - .65 * crack; moss = np.clip((noise(w, h, 40, rng) - .55) * 3, 0, 1)[..., None] * .35; a = a * (1 - moss) + rgb('#6b7250') * moss
    p.mat('board', '#ffffff', .95, tex=Image.fromarray(a.clip(0, 255).astype(np.uint8))); p.mat('post', '#ffffff', .95, tex=planks('#7d7263', 426)); metals(p); p.rbox('post', -.036, .036, .0, .055, -.30, 1.05, r=.006, seg=1 if far else 2)
    # 위는 활처럼 둥글고 아래로 좁아지는 판. 가장자리가 삭아 고르지 않다.
    k = 4 if far else 22; T = np.linspace(-1, 1, k + 1); top = [(t * .32, .95 + .035 * (1 - t * t) + rng.uniform(-.004, .004)) for t in T]; bot = [(t * .245, .62 + rng.uniform(-.004, .004)) for t in T]; ring = bot + top[::-1]; m = len(ring); e = .010
    c = np.mean(ring, 0); ins = lambda q: c + (np.array(q) - c) * (1 - e / .2); L = [[(*q, 0.) for q in ring], [(*q, -.004) for q in ring], [(*ins(q), -.030 + .0) for q in ring]]
    for i, (A, B) in enumerate(((L[0], L[1]), (L[1], L[2]))):
        V = [(x, y, z) for x, z, y in A + B]; p.add('board', V, sum(([j, (j + 1) % m, m + (j + 1) % m, j, m + (j + 1) % m, m + j] for j in range(m)), []), [((x + .33) / .66, 1 - (z - .6) / .4) for x, y, z in V], smooth=False)
    for y, q, flip in ((-.030, 2, False), (0., 0, True)):
        P = [(x, y, z) for x, z, _ in L[q]]; F = []
        for j in range(k): u = [j, j + 1, m - 2 - j, m - 1 - j]; F += [u[0], u[1], u[2], u[0], u[2], u[3]] if not flip else [u[0], u[2], u[1], u[0], u[3], u[2]]
        p.add('board', P, F, [((x + .33) / .66, 1 - (z - .6) / .4) for x, _, z in P])
    if not far:
        for z in (.70, .88):
            with p.at(.0, -.030, z, pitch=90): p.lathe('zinc', [(.008, 0), (.007, .003), (.001, .005)], n=10, cap0=False)


@prop('slab_lids', '전봇대 밑에 덮어 둔 콘크리트 판 두 장과 깨진 블록. 폭 1.25 m, 깊이 0.95 m, 높이 0.16 m')
def _(p, far):
    s = 1 if far else 2; p.mat('slab', '#ffffff', .95, tex=paint('#8f8c82', 427, 256, streak=.1, dirt=.4, edge=.2, fade=.2)); p.mat('chunk', '#ffffff', .95, tex=paint('#9b968a', 428, 256, streak=.15, dirt=.3, edge=.15, fade=.25))
    with p.at(-.22, .16, .035, yaw=4, pitch=2, roll=-1.5): p.rbox('slab', -.38, .38, -.27, .27, 0, .06, r=.010, seg=s)
    with p.at(-.06, -.10, .085, yaw=-7, pitch=-3, roll=3): p.rbox('slab', -.36, .36, -.24, .24, 0, .055, r=.010, seg=s)
    for x, y, a, l in ((.40, .10, 28, .34), (.46, -.26, -52, .22), (-.48, -.32, 12, .26)):
        with p.at(x, y, 0, yaw=a, roll=3): p.rbox('chunk', -l / 2, l / 2, -.05, .05, -.01, .095, r=.012, seg=s)
    rng = np.random.default_rng(429)
    for i in range(3 if far else 16):
        r = rng.uniform(.012, .035)
        with p.at(rng.uniform(-.6, .6), rng.uniform(-.45, .4), r * .5, yaw=rng.uniform(0, 360), pitch=rng.uniform(-25, 25)): p.rbox('chunk', -r * 1.3, r * 1.3, -r, r, -r * .7, r * .7, r=r * .35, seg=1)


@prop('pole_trans_one', '전봇대에 다는 변압기 한 대와 받침, 개폐기, 끌어당긴 애자 줄. pole 과 같은 자리에 놓는다. 변압기는 로컬 +x')
def _(p, far):
    pr = lambda z: .172 - .0068 * z; metals(p); p.mat('arm', '#ffffff', .55, .25, tex=paint('#878b88', 430, 128, rust=.55, streak=.35, edge=.1)); p.mat('can_paint', '#ffffff', .5, .1, tex=paint('#a3a6a2', 431, 256, rust=.32, streak=.55, dirt=.2, edge=.05)); p.mat('china', '#c9c8c1', .22); n = 16 if far else 34; z = 7.05; r = pr(z)
    for y in (-1, 1): p.rbox('arm', -.42, 1.02, y * (r + .03) - .028, y * (r + .03) + .028, z - .09, z - .02, r=.005, seg=1)
    for y in (-1, 1): p.bar('arm', (.78, y * (r + .03), z - .07), (r * .6, y * (r + .01), z - .72), .035, .035)
    for q in (z - .055, z - .72, z + .52): hoop(p, pr(q) + .003, q, .06, 'arm', n)
    with p.at(.50, 0, z):
        p.lathe('can_paint', [(.205, -.02), (.222, 0), (.222, .66), (.234, .665), (.234, .71), (.215, .725), (.12, .775), (.004, .788)], n=n)
        # 방열 핀은 바깥 절반에만 있다.
        for k in range(5 if far else 17):
            with p.at(0, 0, 0, yaw=(k - (2 if far else 8)) * (40 if far else 11)): p.rbox('can_paint', .215, .272, -.004, .004, .09, .58, r=.0015, seg=1)
        for a in (.6, 2.5):
            with p.at(.10 * math.cos(a), .12 * math.sin(a) - .04, .755): p.lathe('china', [(.026, 0), (.040, .02), (.026, .035), (.038, .055), (.024, .07), (.018, .11)], n=8 if far else 18)
        if not far:
            p.ring('zinc', (0, 0, .80), .030, .006, axis='y', n=14, m=6)
            def plate(d, k): d.rectangle([0, 0, 96 * k, 64 * k], fill='#d6d4c6'); letters(d, k, '20', 48, 34, 44, '#2f3e55')
            p.mat('plate', '#ffffff', .5, tex=wear(supersample((96, 64), plate, 2), 432)); p.plate('plate', 0, -.2245, .42, .11, .075); p.rbox('can_paint', -.05, .05, -.262, -.215, .05, .13, r=.008, seg=1)
    # 받침 끝의 컷아웃 둘
    for y in (-.11, .11):
        with p.at(.93, y, z - .02): p.lathe('china', [(.030, 0), (.046, .03), (.032, .05), (.046, .08), (.032, .10), (.046, .13), (.030, .16), (.030, .30), (.014, .32)], n=8 if far else 18)
        p.path('black', [(.93, y, z + .30), (.90, y, z + .62), (.62, y * .8, z + 1.02), (.55, y * .7, z + .88)], .008, n=5, bend=.14); p.path('black', [(.93, y, z + .30), (1.0, y, z + 1.3), (.80, -.21, 9.70)], .007, n=5, bend=.3)
    if far: return
    # 완금 끝에서 옆으로 당긴 긴 애자
    for x in (-.80, .80):
        for q in (-1, 1):
            for k in range(3):
                with p.at(x, -.21 + q * (.10 + .115 * k), 9.50, pitch=-90 * q): p.lathe('china', [(.014, 0), (.040, .020), (.043, .034), (.018, .050), (.014, .100)], n=14)
            p.seg('zinc', (x, -.21, 9.50), (x, -.21 + q * .48, 9.50), .008, n=6)
