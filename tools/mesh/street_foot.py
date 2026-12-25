"""육교 계단 발치(N290)의 물건: 기둥에 단 보행 표지, 길 안내판, 벽보, 접이식 칠판, 골목 표지석, 쇠 덮개, 등나무 바구니 자전거.

모양과 비례는 N290 거리 사진에서 읽었다. 글은 모두 지어냈고 실제 상호와 길 이름은 넣지 않는다.
"""
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from street_lib import PROPS, noise, paint, prop, supersample
from street_mid import screw, wood
from street_mouth import column, word
from street_signs import panel, rounded, wear

BASKET, W0 = (.435, .725, .705, .945), .165        # bike_city 앞바구니 자리
BLUE, PALE = '#1f55a6', '#e6e6df'


def person(d, s, x, y, h, step, fill):
    """걷는 사람. (x, y)는 골반 자리이고 h 는 키, step 은 나아가는 쪽(-1 왼쪽). 값은 판 너비에 대한 비율이다."""
    at = lambda a, b: ((x + a * h * -step) * s, (y + b * h) * s); w = lambda r: max(1, int(r * h * s))
    def limb(pts, r):
        q = [at(*c) for c in pts]; d.line(q, fill=fill, width=w(r), joint='curve')
        for c in q: d.ellipse([c[0] - w(r) / 2, c[1] - w(r) / 2, c[0] + w(r) / 2, c[1] + w(r) / 2], fill=fill)
    c = at(-.03, -.415); r = .078 * h * s; d.ellipse([c[0] - r, c[1] - r, c[0] + r, c[1] + r], fill=fill)
    d.polygon([at(-.105, -.30), at(.085, -.31), at(.075, .03), at(-.075, .03)], fill=fill); limb([(-.055, -.285), (.045, -.285)], .10)
    limb([(-.035, .02), (-.095, .23), (-.17, .47)], .092); limb([(.035, .02), (.075, .24), (.175, .44)], .092)
    limb([(-.08, -.27), (-.17, -.11), (-.235, -.03)], .058); limb([(.065, -.27), (.145, -.12), (.17, .02)], .058)


def tin(p, seed):
    p.mat('back', '#ffffff', .55, .35, tex=paint('#8f9391', seed, 128, streak=.2, dirt=.4)); p.mat('band', '#8b8f8d', .45, .5)


def strap(p, far, z, y, half=.12):
    """기둥을 감은 띠와 판 뒤를 잡는 가로쇠. 기둥은 원점에 있고 판은 -y 에 있다."""
    p.box('band', -half, half, y + .003, y + .015, z - .017, z + .017)
    if not far:
        for s in (-1, 1):
            p.bar('band', (s * .135, y + .012, z), (s * .135, .05, z), .004, .030); screw(p, 'band', s * (half - .02), y - .001, z, .006)
        p.box('band', -.137, .137, .050, .054, z - .015, z + .015)


@prop('mouth_post_signs', '쌍기둥에 단 보행자 표지 셋: 둥근 어른과 아이, 시간 보조판, 세모 횡단보도. 기둥 바닥이 원점이고 높이 2.22~4.05 m')
def _(p, far):
    def walk(d, k):
        s = 480 * k; d.ellipse([0, 0, s, s], fill=PALE); d.ellipse([s * .025, s * .025, s * .975, s * .975], fill=BLUE); person(d, s, .40, .50, .62, 1, PALE); person(d, s, .69, .60, .40, 1, PALE)
        d.line([(.535 * s, .485 * s), (.60 * s, .575 * s)], fill=PALE, width=int(.034 * s))
    def hours(d, k):
        d.rectangle([0, 0, 480 * k, 280 * k], fill='#e4e3da'); d.rounded_rectangle([12 * k, 12 * k, 468 * k, 268 * k], 18 * k, outline='#3c4148', width=5 * k); word(d, k, '自転車を除く', 240, 92, 68, '#2c3038', 1, wide=410); word(d, k, '11－20', 240, 194, 96, '#2c3038', 1)
    def cross(d, k):
        s = 480 * k; d.rectangle([0, 0, s, s], fill=PALE); C = lambda r: [(float(x) * s, (1 - float(z)) * s) for x, z in rounded([(r, r * .7), (1 - r, r * .7), (.5, 1 - r * 1.15)], .075, 8)]
        d.polygon(C(.030), fill=BLUE); person(d, s, .50, .50, .47, -1, PALE)
        for i in range(5): x = .21 + i * .145; d.polygon([(x * s, .875 * s), ((x + .075) * s, .875 * s), ((x + .085 + (i - 2) * .012) * s, .805 * s), ((x + .020 + (i - 2) * .012) * s, .805 * s)], fill=PALE)
    p.mat('walk', '#ffffff', .40, tex=wear(supersample((480, 480), walk, 2), 501, .10, .12)); p.mat('hours', '#ffffff', .45, tex=wear(supersample((480, 280), hours, 2), 502, .08, .14)); p.mat('cross', '#ffffff', .40, tex=wear(supersample((480, 480), cross, 2), 503, .10, .12)); tin(p, 504); y = -.105
    A = np.linspace(0, math.tau, 24 if far else 56, endpoint=False); panel(p, far, [(.27 * math.cos(a), 3.77 + .27 * math.sin(a)) for a in A], y, .003, 'walk', 'back')
    panel(p, far, rounded([(-.20, 3.175), (.20, 3.175), (.20, 3.405), (-.20, 3.405)], .015, 3), y, .003, 'hours', 'back')
    panel(p, far, rounded([(-.31, 2.25), (.31, 2.25), (0, 2.86)], .045, 3 if far else 8), y, .003, 'cross', 'back')
    for z in (3.88, 3.66, 3.29, 2.62, 2.36): strap(p, far, z, y)


@prop('mouth_way_plate', '기둥에서 옆으로 내민 갈색 테 안내판 「山手小径 この階段を上る」. 1.04×0.50 m. 판의 왼쪽 끝 가운데가 원점이다')
def _(p, far):
    def art(d, k):
        d.rectangle([0, 0, 832 * k, 400 * k], fill='#5d4a3e'); d.rectangle([16 * k, 16 * k, 816 * k, 384 * k], fill='#d9d2c2'); d.rectangle([24 * k, 24 * k, 808 * k, 376 * k], fill='#6e5a4c')
        word(d, k, '山手小径', 416, 132, 156, '#e8e2d2', 2, wide=720); word(d, k, 'この階段を上る', 372, 288, 82, '#e8e2d2', 1, wide=600); d.polygon([(706 * k, 240 * k), (782 * k, 288 * k), (706 * k, 336 * k)], fill='#c8412f'); d.rectangle([680 * k, 270 * k, 710 * k, 306 * k], fill='#c8412f')
    p.mat('art', '#ffffff', .5, tex=wear(supersample((832, 400), art, 2), 511, .16, .20)); p.mat('rim', '#4a3a30', .6); p.mat('band', '#2f4a3e', .5, .2)
    p.box('art', .055, 1.075, -.018, .018, -.24, .24, fit=('-y', '+y'), mats={'+z': 'rim', '-z': 'rim', '+x': 'rim', '-x': 'rim'})
    for z in (-.245, .245): p.rbox('rim', .045, 1.085, -.024, .024, z - .012, z + .012, r=.004, seg=1)
    for x in (.050, 1.080): p.rbox('rim', x - .012, x + .012, -.024, .024, -.25, .25, r=.004, seg=1)
    for z in (-.17, .17):
        p.bar('band', (-.10, 0, z), (.05, 0, z), .03, .012)
        if not far: p.box('band', .038, .056, -.030, .030, z - .028, z + .028); screw(p, 'band', .068, -.024, z, .006)


@prop('mouth_post_tape', '기둥에 두른 빨간 주의 띠와 흰 이름표. 높이 1.30~1.92 m. 기둥 바닥이 원점')
def _(p, far):
    def art(d, k):
        d.rectangle([0, 0, 150 * k, 520 * k], fill='#c4302b'); d.rounded_rectangle([14 * k, 118 * k, 136 * k, 506 * k], 10 * k, fill='#e9e2d6'); d.ellipse([33 * k, 18 * k, 117 * k, 102 * k], fill='#e9e2d6'); word(d, k, '!', 75, 60, 76, '#c4302b', 4)
        column(d, k, '足もと注意', 75, 164, 70, '#b52a26', 1, 1.03)
    p.mat('art', '#ffffff', .5, tex=wear(supersample((150, 520), art, 2), 521, .12, .20)); p.mat('white', '#ffffff', .6, tex=wear(Image.new('RGB', (64, 160), '#d9d8d0'), 522, .1, .4)); p.mat('edge', '#8b8a82', .7)
    p.box('art', -.055, .055, -.085, -.079, 1.30, 1.68, fit=('-y',), mats={'+y': 'edge'}); p.box('white', -.030, .030, -.084, -.079, 1.78, 1.92, fit=('-y',), mats={'+y': 'edge'})


def sheet(p, far, mat, x, z, w, h, seed, lift=.012):
    """벽에 붙은 종이. 아래 모서리와 옆이 조금 들떴다."""
    n = 2 if far else 7; r = np.random.default_rng(seed).uniform(.2, 1, 4); V, UV, F = [], [], []
    for j in range(n + 1):
        for i in range(n + 1):
            u, v = i / n, j / n; out = .0025 + lift * (r[0] * max(0, u - .6) ** 2 * max(0, v - .5) * 9 + r[1] * max(0, .4 - u) ** 2 * max(0, v - .6) * 11 + .10 * r[2] * math.sin(3 * v + 5 * u) ** 2)
            V.append((x + (u - .5) * w, -out, z + (.5 - v) * h)); UV.append((u, v))
    for j in range(n):
        for i in range(n): a = j * (n + 1) + i; b = a + n + 1; F += [a, b, b + 1, a, b + 1, a + 1]
    p.add(mat, V, F, UV, smooth=True)


@prop('mouth_wall_notices', '낡은 벽보 여섯 장과 떼어 낸 자국. 폭 1.15 m, 높이 1.30 m. 벽면이 y=0, 아래 왼쪽이 원점')
def _(p, far):
    rng = np.random.default_rng(531)
    def lines(d, k, w, h, top, ink, n):
        for i in range(n):
            y = top + i * (h - top - 30) / n; x = 24
            while x < w - 40:
                L = rng.uniform(14, 60); L = min(L, w - 24 - x); d.rectangle([x * k, y * k, (x + L) * k, (y + 9) * k], fill=ink); x += L + rng.uniform(8, 18)
    def star(d, k):
        d.rectangle([0, 0, 160 * k, 420 * k], fill='#24222a'); c = [(80 + (52 if i % 2 == 0 else 21) * math.sin(i * math.pi / 5), 84 - (52 if i % 2 == 0 else 21) * math.cos(i * math.pi / 5)) for i in range(10)]; d.polygon([(a * k, b * k) for a, b in c], fill='#d8d3c6')
        d.rectangle([14 * k, 168 * k, 146 * k, 300 * k], fill='#a4627c'); d.ellipse([52 * k, 184 * k, 108 * k, 240 * k], fill='#d9c2b8'); d.pieslice([34 * k, 236 * k, 126 * k, 364 * k], 180, 360, fill='#4b3c56'); word(d, k, '春の歌会', 80, 334, 34, '#d8d3c6', 1); word(d, k, '波止場にて', 80, 380, 24, '#d8d3c6')
    def map_(d, k):
        d.rectangle([0, 0, 360 * k, 300 * k], fill='#ddd8c8'); word(d, k, '本通り 案内', 180, 34, 34, '#4a4c50', 1)
        for a, b, c, e, w in ((20, 120, 340, 96, 9), (20, 210, 340, 190, 6), (90, 70, 110, 280, 5), (220, 64, 250, 280, 5), (300, 70, 290, 280, 4)): d.line([(a * k, b * k), (c * k, e * k)], fill='#8d8f8c', width=w * k)
        for i in range(16): x, y = rng.uniform(24, 320), rng.uniform(76, 266); d.rectangle([x * k, y * k, (x + rng.uniform(12, 30)) * k, (y + 10) * k], outline='#6b6d6e', width=k)
        d.ellipse([170 * k, 98 * k, 190 * k, 118 * k], fill='#b9483a')
    def plain(title, ink, back, h=300):
        def go(d, k): d.rectangle([0, 0, 360 * k, h * k], fill=back); word(d, k, title, 180, 46, 44, ink, 1, wide=310); lines(d, k, 360, h, 96 if title else 40, '#80817d', round(h / 50))
        return go
    arts = (('star', star, (160, 420), 541, .14, .36, .235, 1.06), ('old', plain('', '#8c8672', '#c9c1a4', 460), (360, 460), 542, .27, .35, .50, 1.055), ('map', map_, (360, 300), 543, .33, .24, .88, 1.13), ('note', plain('おしらせ', '#3d4a5c', '#dedcd2'), (360, 300), 544, .34, .27, .82, .72), ('rule', plain('自転車は整列', '#a53a2e', '#e2dfd4'), (360, 300), 545, .35, .25, .80, .40))
    for name, fn, size, seed, w, h, x, z in arts:
        p.mat(name, '#ffffff', .85, tex=wear(supersample(size, fn, 2), seed, .22, .30), double=True); sheet(p, far, name, x, z, w, h, seed)
    p.mat('tape', '#c7bd95', .5); p.mat('ghost', '#b7b2a4', .9)
    for x, z, w, h in ((.30, .66, .26, .34), (.52, .44, .20, .15)): p.box('ghost', x - w / 2, x + w / 2, -.0012, 0, z - h / 2, z + h / 2, skip=('+y',)) if not far else None
    if not far:
        for name, fn, size, seed, w, h, x, z in arts:
            r = np.random.default_rng(seed + 9)
            for sx in (-1, 1):
                for sz in (-1, 1):
                    if r.random() < .8:
                        with p.at(x + sx * w * .48, 0, z + sz * h * .48, roll=float(r.uniform(-50, 50))): p.box('tape', -.028, .028, -.0062, -.0052, -.009, .009)


@prop('mouth_coffee_board', '찻집의 접이식 칠판. 폭 0.52 m, 높이 0.98 m. 갈색 나무 틀에 분필 글씨')
def _(p, far):
    def art(d, k):
        d.rectangle([0, 0, 420 * k, 700 * k], fill='#23292a'); chalk, warm = '#e4dfcf', '#d8b678'
        word(d, k, '珈琲', 210, 112, 150, chalk, 1); d.line([(50 * k, 208 * k), (370 * k, 202 * k)], fill=warm, width=4 * k)
        for i, (a, b) in enumerate((('ブレンド', '450'), ('深煎り', '500'), ('牛乳入り', '520'), ('チーズ菓子', '480'))): word(d, k, a, 40, 262 + i * 60, 42, chalk, anchor='lm', wide=210); word(d, k, b, 384, 262 + i * 60, 38, chalk, anchor='rm')
        word(d, k, 'この奥 霧屋へ', 210, 530, 46, warm, 1, wide=330); d.line([(120 * k, 586 * k), (286 * k, 586 * k)], fill=warm, width=6 * k); d.line([(262 * k, 566 * k), (290 * k, 586 * k), (262 * k, 606 * k)], fill=warm, width=6 * k)
        for x in (0, 1): d.arc([(330 + x * 12) * k, 610 * k, (352 + x * 12) * k, 670 * k], 90, 270, fill=chalk, width=3 * k)
        d.rounded_rectangle([318 * k, 640 * k, 380 * k, 684 * k], 12 * k, outline=chalk, width=4 * k)
    im = np.asarray(supersample((420, 700), art, 2), float); rng = np.random.default_rng(551); n = noise(420, 700, 90, rng)[..., None]; g = rng.random((700, 420, 1)); lit = np.clip(im.mean(2, keepdims=True) / 200, 0, 1)
    im = im * (1 - lit * .45 * (g > .72)) + 26 * np.clip(n - .45, 0, 1) * (1 - lit)            # 분필 결과 지우개로 문지른 자국
    p.mat('slate', '#ffffff', .85, tex=wear(Image.fromarray(im.clip(0, 255).astype(np.uint8)), 552, .03, .10)); p.mat('timber', '#ffffff', .7, tex=wood('#6a4530', 553, dirt=.5)); p.mat('iron', '#4b4d4e', .5, .5); t = 9
    for yaw in (0, 180):
        with p.at(yaw=yaw):
            with p.at(0, -.012, .965, pitch=-t):
                p.box('slate', -.215, .215, -.012, -.002, -.80, -.045, fit=('-y',), mats={'+y': 'timber'})
                for x in (-.238, .238): p.rbox('timber', x - .022, x + .022, -.024, .002, -.965, .012, r=.004, seg=1 if far else 2)
                for z in (-.822, -.022): p.rbox('timber', -.216, .216, -.022, .000, z - .024, z + .024, r=.004, seg=1 if far else 2)
                if not far:
                    p.rbox('timber', -.10, .10, -.040, -.022, -.808, -.796, r=.002, seg=1)
    if not far:
        for x in (-.17, .17): p.rbox('iron', x - .025, x + .025, -.030, .030, .972, .978, r=.002, seg=1)
        for x in (-.232, .232): p.bar('iron', (x, -.075, .42), (x, .075, .42), .003, .010)


@prop('mouth_stair_plaque', '계단 난간 끝에 붙인 빨간 안내판. 0.17×0.36 m. 벽면이 y=0, 판 가운데가 원점')
def _(p, far):
    def art(d, k):
        d.rectangle([0, 0, 170 * k, 360 * k], fill='#a63a2d'); d.rectangle([9 * k, 9 * k, 161 * k, 351 * k], outline='#e6ded0', width=3 * k); column(d, k, '山手へ', 85, 62, 64, '#ece4d6', 1, 1.08); word(d, k, '上り口', 85, 280, 42, '#ece4d6', 1); word(d, k, '↑', 85, 324, 34, '#ece4d6', 1)
    p.mat('art', '#ffffff', .4, tex=wear(supersample((170, 360), art, 2), 561, .14, .20)); p.mat('edge', '#6f726f', .5, .4); p.box('art', -.085, .085, -.008, 0, -.18, .18, fit=('-y',), mats={k: 'edge' for k in ('+x', '-x', '+z', '-z')}, skip=('+y',))
    if not far:
        for x in (-.070, .070):
            for z in (-.165, .165): screw(p, 'edge', x, -.008, z, .005)


@prop('mouth_stone_post', '골목 어귀의 화강암 표지석. 0.17 m 네모, 높이 0.80 m. 머리는 홈으로 나뉜 네모 토막이고 꼭대기는 낮은 사각뿔. 두 면에 「うしお小路」「この先 坂道」를 새겼다')
def _(p, far):
    def stone(seed, text=None):
        w, h = 192, 896; rng = np.random.default_rng(seed); a = np.ones((h, w, 3)) * np.array([158, 152, 143.])
        a *= (.80 + .34 * rng.random((h, w)) ** 1.4 * 1. + .10 * noise(w, h, 40, rng))[..., None]; pink = (rng.random((h, w)) > .93)[..., None]; a = np.where(pink, a * np.array([.62, .60, .60]), a)
        a = np.asarray(Image.fromarray(a.clip(0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(.7)), float)
        if text:
            m = supersample((w, h), lambda d, k: (d.rectangle([0, 0, w * k, h * k], fill='#000000'), column(d, k, text, w / 2, 215, 106, '#ffffff', 1, 1.05, True)), 2).convert('L'); q = np.asarray(m, float)[..., None] / 255
            hi = np.asarray(m.transform((w, h), Image.AFFINE, (1, 0, -3, 0, 1, -3)), float)[..., None] / 255; a = a + 46 * np.clip(hi - q, 0, 1); a = a * (1 - q * .90) + np.array([36, 35, 36]) * q * .90 * (.85 + .3 * noise(w, h, 9, rng))[..., None]
        y = np.linspace(0, 1, h)[:, None]; d = (np.clip((y - .80) / .20, 0, 1) ** 1.4 * .65 * (.4 + noise(w, h, 22, rng)) + np.clip(.05 - y, 0, 1) * 6 * noise(w, h, 18, rng))[..., None].clip(0, .8); a = a * (1 - d) + np.array([74, 70, 58]) * d
        return Image.fromarray(a.clip(0, 255).astype(np.uint8))
    p.mat('front', '#ffffff', .85, tex=stone(571, 'うしお小路')); p.mat('side', '#ffffff', .85, tex=stone(572, 'この先坂道')); p.mat('rough', '#ffffff', .9, tex=stone(573)); r = .085; c = .012
    # 네 모서리를 높이마다 조금씩 다르게 깎아 부딪혀 떨어진 자국을 낸다. 글을 새긴 앞면은 거의 평평하게 둔다.
    rng = np.random.default_rng(574); N = 3 if far else 30; Z = np.linspace(-.03, .735, N + 1); chips = np.full((N + 1, 4), c * .7); girth = np.full(N + 1, r)
    if not far:      # 머리와 몸통을 나누는 홈
        Z[-7:] = (.640, .646, .650, .662, .666, .672, .735); girth[-5:-3] = r - .011
    if not far:
        chips += .004 * rng.random((N + 1, 4))
        for q in range(4):
            for k in rng.choice(N - 1, 4, replace=False) + 1: chips[k, q] += rng.uniform(.004, .012); chips[k - 1, q] += .004; chips[k + 1, q] += rng.uniform(.001, .005)
        chips[:, 0] += .010; chips[-7:] = c * .6
    def ring(q, z, e): return [(-q + e[0], -q, z), (q - e[1], -q, z), (q, -q + e[1], z), (q, q - e[2], z), (q - e[2], q, z), (-q + e[3], q, z), (-q, q - e[3], z), (-q, -q + e[0], z)]
    rows = [ring(girth[k] + (0 if far else .0010 * math.sin(k * 1.7)), z, chips[k]) for k, z in enumerate(Z)]; v = 1 - (Z - Z[0]) / (Z[-1] - Z[0]); top = ring(.012, .800, [.004] * 4)
    for i, m in enumerate(('front', 'rough', 'side', 'rough', 'rough', 'rough', 'rough', 'rough')):
        j = (i + 1) % 8; flat = i % 2 == 0
        for k in range(N):
            lo, hi = rows[k], rows[k + 1]
            across = (lambda q: ((q[0] if i in (0, 4) else q[1]) * (1 if i in (0, 2) else -1) + r) / (2 * r)) if flat else (lambda q: 0.)
            uv = [(across(lo[i]), v[k]), (across(lo[j]) if flat else .06, v[k]), (across(hi[j]) if flat else .06, v[k + 1]), (across(hi[i]), v[k + 1])]
            p.add(m, [lo[i], lo[j], hi[j], hi[i]], [0, 1, 2, 0, 2, 3], uv)
        p.add('rough', [rows[-1][i], rows[-1][j], top[j], top[i]], [0, 1, 2, 0, 2, 3], [(0, .04), (1, .04), (.9, 0), (.1, 0)])
    p.add('rough', top, [v for i in range(1, 7) for v in (0, i, i + 1)], [(x / .17 + .5, .1 + y * .5) for x, y, _ in top])


@prop('mouth_closed_notice', '셔터에 붙인 검은 테 알림 종이. 0.30×0.38 m. 셔터 면이 y=0, 가운데가 원점')
def _(p, far):
    def art(d, k):
        d.rectangle([0, 0, 300 * k, 380 * k], fill='#e2ded3'); word(d, k, '貸店舗', 150, 78, 76, '#b03a2c', 2, wide=250); word(d, k, 'お問い合わせは', 150, 160, 30, '#35373a', 1); word(d, k, '本通り 世話役まで', 150, 206, 30, '#35373a', 1, wide=250)
        for i in range(3): d.line([(40 * k, (258 + i * 32) * k), ((260 - i * 46) * k, (258 + i * 32) * k)], fill='#8b8c88', width=3 * k)
    p.mat('art', '#ffffff', .5, tex=wear(supersample((300, 380), art, 2), 581, .12, .16)); p.mat('tape', '#1c1c1d', .6); p.box('art', -.135, .135, -.004, 0, -.175, .175, fit=('-y',), skip=('+y',))
    for i, (x0, x1, z0, z1) in enumerate(((-.155, .150, .160, .188), (-.150, .156, -.189, -.161), (-.152, -.124, -.186, .184), (.125, .153, -.184, .187))): p.box('tape', x0, x1, -.0062 - i * .0004, 0, z0, z1, skip=('+y',))


@prop('mouth_sandbag', '물에 젖은 흰 모래주머니. 0.52×0.34 m, 높이 0.13 m')
def _(p, far):
    rng = np.random.default_rng(591); w = h = 256; y, x = np.mgrid[0:h, 0:w]; a = np.ones((h, w, 3)) * np.array([196, 194, 186.]); a *= (.90 + .10 * ((x // 3 + y // 3) % 2) + .10 * noise(w, h, 40, rng))[..., None]
    d = (.55 * np.clip(noise(w, h, 50, rng) - .35, 0, 1) + .25 * noise(w, h, 14, rng) ** 2)[..., None]; p.mat('bag', '#ffffff', .8, tex=Image.fromarray((a * (1 - d) + np.array([104, 95, 80]) * d).clip(0, 255).astype(np.uint8))); p.mat('cord', '#6f7f8c', .8)
    m, n = (10, 6) if far else (36, 18); g = np.random.default_rng(592).uniform(0, 6.28, 6); rings = []
    for j in range(n + 1):
        u = j / n; X = -.26 + .52 * u; neck = 1 - .72 * max(0, (u - .80) / .20) ** .8; e = max(.02, 1 - abs(2 * min(u, .84) / .84 - 1) ** 3.2) if u < .84 else 1; R = .17 * (e ** .5) * neck; H = .125 * (e ** .6) * neck
        rings.append(np.array([(X, R * math.copysign(abs(math.cos(t)) ** .8, math.cos(t)) * (1 + .05 * math.sin(5 * t + 9 * u + g[0])), max(0, .42 * H + .58 * H * math.sin(t) * (1 + .10 * math.sin(3 * t + 14 * u + g[1])) + .006 * math.sin(26 * u + 4 * t + g[2]))) for t in np.linspace(math.tau, 0, m, endpoint=False)]))
    p.loft('bag', rings)
    if not far: p.ring('cord', (.185, 0, .030), .050, .005, axis='x', n=18, m=6)


@prop('mouth_note_stand', '악보대에 끼운 알림판. 폭 0.42 m, 높이 1.12 m')
def _(p, far):
    def art(d, k):
        d.rectangle([0, 0, 420 * k, 300 * k], fill='#dedcd3'); word(d, k, '本日の展示', 210, 52, 48, '#2e3134', 1); word(d, k, '船便で届いた手紙', 210, 118, 38, '#7a3a2c', 1, wide=360)
        for i in range(4): d.line([(46 * k, (170 + i * 28) * k), ((374 - i * 34) * k, (170 + i * 28) * k)], fill='#8a8b87', width=4 * k)
    p.mat('art', '#ffffff', .5, tex=wear(supersample((420, 300), art, 2), 601, .06, .10)); p.mat('black', '#1f2021', .45, .3); n = 6 if far else 12
    with p.at(0, 0, .98, pitch=-20): p.box('art', -.21, .21, -.012, -.007, -.14, .16, fit=('-y',), mats={'+y': 'black'}); p.box('black', -.20, .20, -.007, -.003, -.13, .12); p.box('black', -.20, .20, -.034, -.003, -.147, -.141)
    p.seg('black', (0, .010, .36), (0, .010, .96), .008, n=n); p.seg('black', (0, .010, .10), (0, .010, .62), .012, n=n); p.lathe_at('black', 0, .010, .60, [(.017, -.02), (.017, .02), (.012, .024)], n)
    for i in range(3):
        a = math.radians(90 + i * 120); q = np.array((math.cos(a), math.sin(a), 0)); c = np.array((0, .010, 0)); p.seg('black', c + (0, 0, .42), c + q * .26 + (0, 0, .010), .006, n=n); p.seg('black', c + (0, 0, .12), c + q * .15 + (0, 0, .185), .004, n=n)


def grating(p, far, w, d, seed):
    """네모 구멍이 뚫린 쇠 덮개. 살은 모양으로, 이물질은 그림으로 넣는다."""
    p.mat('pit', '#0d0e0f', .95); p.mat('iron', '#ffffff', .55, .35, tex=paint('#54585a', seed, 256, streak=.05, rust=.30, dirt=.5, edge=.05, fade=.12)); x, y = w / 2, d / 2; t = .012
    p.box('pit', -x, x, -y, y, 0, .002, skip=('-z',))
    for a, b, c, e in ((-x, x, -y, -y + .030), (-x, x, y - .030, y), (-x, -x + .030, -y + .030, y - .030), (x - .030, x, -y + .030, y - .030)): p.box('iron', a, b, c, e, 0, t, skip=('-z',))
    k = round((w - .06) / (.10 if far else .045)); m = round((d - .06) / (.10 if far else .045)); r = .007 if far else .0042
    for i in range(1, k): q = -x + .03 + (w - .06) * i / k; p.box('iron', q - r, q + r, -y + .03, y - .03, .002, t - .001, skip=('-z', '+y', '-y'))
    for i in range(1, m): q = -y + .03 + (d - .06) * i / m; p.box('iron', -x + .03, x - .03, q - r, q + r, .002, t - .002, skip=('-z', '+x', '-x'))


@prop('mouth_grate_wide', '계단 발치의 넓은 쇠 덮개. 1.06×0.72 m, 두께 1.2 cm')
def _(p, far): grating(p, far, 1.06, .72, 611)


@prop('mouth_grate_slim', '계단 발치의 긴 쇠 덮개. 1.30×0.24 m, 두께 1.2 cm')
def _(p, far): grating(p, far, 1.30, .24, 612)


@prop('mouth_bike_basket', '등나무 바구니와 갈색 안장, 흰 짐받이를 단 동네 자전거. 길이 1.80 m. 색을 주면 차체에 곱한다')
def _(p, far):
    PROPS['bike_city'][0](p, far); rng = np.random.default_rng(621); w, h = 256, 128; y, x = np.mgrid[0:h, 0:w]
    weave = np.where(((x // 16 + y // 8) % 2) == 0, .78 + .22 * np.sin((y % 8) / 8 * math.pi), .52 + .30 * np.sin((x % 16) / 16 * math.pi)) * (.85 + .3 * noise(w, h, 24, rng)); im = Image.fromarray((weave[..., None] * np.array([112, 76, 50])).clip(0, 255).astype(np.uint8))
    p.mat('rattan', '#ffffff', .8, tex=im, double=True); p.mat('white', '#a9aaa4', .4, .1); p.mat('seat', '#6e4128', .6)
    x0, x1, z0, z1 = BASKET; ring = lambda t, g: [(x0 + (x1 - x0) * (.5 + (u - .5)) + (u - .5) * .07 * t + g * (1 if u else -1), v * (W0 * (.84 + .16 * t) + g), z0 + (z1 - z0) * t) for u, v in ((0, -1), (1, -1), (1, 1), (0, 1))]
    lo, hi = ring(-.02, .006), ring(1.0, .008)
    for i in range(4): j = (i + 1) % 4; L = 1.6 if i % 2 == 0 else 1.2; p.add('rattan', [lo[i], lo[j], hi[j], hi[i]], [0, 1, 2, 0, 2, 3], [(0, 1), (L, 1), (L, 0), (0, 0)])
    p.add('rattan', lo, [0, 2, 1, 0, 3, 2], [(0, 0), (1, 0), (1, 1), (0, 1)])
    for i in range(4): p.seg('rattan', hi[i], hi[(i + 1) % 4], .011, n=6 if far else 10)
    # 흰 짐받이와 흙받기 끝
    for y in (-.070, .070): p.path('white', [(-.33, y * .7, .742), (-.36, y, .753), (-.80, y, .753)], .0085, n=5 if far else 8)
    for x in (-.42, -.55, -.68, -.795): p.seg('white', (x, -.073, .753), (x, .073, .753), .0075, n=5 if far else 8)
    p.fender('white', (-.55, 0, .315), .366, .033, 96, 178, n=6 if far else 14)


@prop('mouth_manhole_pale', '둘레만 쇠이고 속은 길과 같은 돌을 채운 맨홀. 지름 0.62 m, 두께 6 mm')
def _(p, far):
    rng = np.random.default_rng(631); w = h = 256; a = np.ones((h, w, 3)) * np.array([132, 124, 112.]); a *= (.80 + .34 * rng.random((h, w)) + .10 * noise(w, h, 50, rng))[..., None]; im = Image.fromarray(a.clip(0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(.6))
    p.mat('stone', '#ffffff', .85, tex=im); p.mat('iron', '#6d6a63', .6, .3); n = 24 if far else 64; A = np.linspace(0, math.tau, n, endpoint=False); C = [(.285 * math.cos(t), .285 * math.sin(t), .005) for t in A]
    p.add('stone', [(0, 0, .005), *C], [v for i in range(n) for v in (0, 1 + i, 1 + (i + 1) % n)], [(.5, .5), *[(.5 + .5 * math.cos(t), .5 - .5 * math.sin(t)) for t in A]])
    p.lathe('iron', [(.310, 0), (.308, .006), (.297, .006), (.296, .004), (.292, .004), (.291, .006), (.284, .006), (.283, .004)], n=n, cap0=False, cap1=False)
    for t in (.6, .6 + math.pi): x, y = .20 * math.cos(t), .20 * math.sin(t); p.box('iron', x - .022, x + .022, y - .010, y + .010, .004, .0065, skip=('-z',))
