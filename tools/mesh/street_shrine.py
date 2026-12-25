"""신사: 도리이, 석등, 고마이누, 손 씻는 물그릇, 에마 걸이, 새전함, 금줄, 깃발, 지장, 돌 울타리."""
import math
import numpy as np
from PIL import Image, ImageDraw
from street_lib import paint, prop, oval, noise, supersample
from street_signs import wear, letters
from street_shop import planks
from street_laundry import fabric
from street_stone import stone_skin, wrap, ball, rod, turned, blend, cut, carve

X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)


def granite(p, seed, tone='#969187', moss=.25): p.mat('stone', '#ffffff', .95, tex=stone_skin(tone, seed, moss=moss))


def prism(r, z, k=6, turn=30.): t = np.radians(np.arange(k) * 360. / k + turn); return np.stack([r * np.cos(t), r * np.sin(t), np.full(k, z)], 1)


def beam(p, mat, half, z, h, d, rise, cant=0., n=24, y=0.):
    """양 끝이 들린 가로대. 끝은 비스듬히 잘린다."""
    R = []
    for t in np.linspace(-1, 1, n + 1): u = rise * abs(t) ** 2.4; x = t * half; R.append(np.array([(x - t * cant * .0, y - d / 2, z + u), (x, y + d / 2, z + u), (x + t * cant, y + d / 2, z + h + u), (x + t * cant, y - d / 2, z + h + u)]))
    p.loft(mat, R)


# ---------------------------------------------------------------- 도리이
def gate(p, far, mat, w, h, r, base):
    """w 는 기둥 안쪽 폭, h 는 전체 높이. 기둥은 안으로 조금 기운다."""
    n = 14 if far else 32; c = w / 2 + r; lean = h * .022; top = h * .86
    for s in (-1, 1): p.loft(mat, [oval((s * (c + lean * (1 - z / top)), 0, z), X, Y, r * k, r * k, n, 2) for z, k in ((-.1, 1.04), (top * .5, 1.0), (top, .93))]); p.loft(base, [oval((s * (c + lean), 0, z), X, Y, r * k, r * k, n, 2) for z, k in ((-.1, 1.55), (.09, 1.55), (.13, 1.40), (.14, 1.1))])
    m = 10 if far else 28; beam(p, mat, c + r * 3.4, top, h * .055, r * 1.75, h * .022, .03, m); beam(p, mat, c + r * 4.1, top + h * .055, h * .058, r * 2.5, h * .026, .06, m); z = h * .69; p.rbox(mat, -c - r * 2.7, c + r * 2.7, -r * .55, r * .55, z, z + h * .055, r=.008, seg=1); p.rbox(mat, -r * .85, r * .85, -r * .6, r * .6, z + h * .055, top + .01, r=.006, seg=1)
    if not far:
        for s in (-1, 1):
            for q in (-1, 1): x = s * c + q * r * 1.08; p.rbox(mat, x - .035, x + .035, -r * .42, r * .42, z + h * .054, z + h * .072, r=.004, seg=1)
    return z, top


@prop('torii', '돌 도리이. 기둥 안쪽 폭 3.0 m, 높이 4.2 m, 전체 폭 약 4.5 m. 지나가는 쪽이 로컬 z')
def _(p, far):
    granite(p, 301, '#9a968c', .35); z, _top = gate(p, far, 'stone', 3.0, 4.2, .165, 'stone'); wrap(p, 'stone'); im = supersample((128, 192), lambda d, k: (d.rectangle([0, 0, 128 * k, 192 * k], fill='#4a3d30'), d.rectangle([9 * k, 9 * k, 119 * k, 183 * k], outline='#a58a4e', width=4 * k), letters(d, k, '朝霧社', 64, 96, 48, '#b79a58', True))); p.mat('plaque', '#ffffff', .7, tex=wear(im, 302, .1, .3)); p.mat('wood', '#ffffff', .85, tex=planks('#54463a', 303))
    with p.at(0, -.135, z + .245, pitch=-8): p.rbox('wood', -.17, .17, -.045, 0, -.02, .43, r=.006, seg=1); p.plate('plaque', 0, -.0465, .0, .29, .39)


@prop('torii_red', '작은 붉은 나무 도리이. 기둥 안쪽 폭 1.25 m, 높이 2.3 m. 작은 사당 앞')
def _(p, far): granite(p, 304); p.mat('red', '#ffffff', .6, tex=paint('#a8432c', 305, 256, streak=.30, dirt=.25, edge=.03, fade=.16)); gate(p, far, 'red', 1.25, 2.3, .075, 'stone'); wrap(p, 'stone')


# ---------------------------------------------------------------- 석등
@prop('lantern_stone', '육각 석등. 높이 2.08 m, 지붕 폭 0.88 m. 모서리가 말린 지붕, 글자를 새긴 가는 기둥. 불 켜는 칸은 비어 있다')
def _(p, far):
    granite(p, 306, '#a19d92', .30); m = 'stone'; n = 16 if far else 40; L = lambda *q: p.loft(m, [prism(r, z) for r, z in q]); O = lambda *q: p.loft(m, [oval((0, 0, z), X, Y, r, r, n, 2) for r, z in q])
    # 받침. 모서리를 조금씩 죽이고 위로 오목하게 좁아진다
    L((.44, -.08), (.44, .098), (.432, .108), (.40, .112)); L((.345, .105), (.352, .115), (.352, .165), (.342, .182), (.285, .215), (.225, .262), (.180, .318), (.160, .345), (.150, .350))
    # 기둥: 위아래와 가운데에 두른 띠
    O((.128, .345), (.134, .352), (.134, .378), (.126, .388), (.108, .396), (.105, .42), (.103, .640), (.106, .646), (.121, .652), (.124, .664), (.124, .684), (.121, .696), (.106, .702), (.103, .708), (.105, .930), (.108, .950), (.126, .958), (.134, .968), (.134, .990), (.126, 1.0))
    # 가운데 받침대. 밑은 꽃잎처럼 도톰하다
    L((.135, .995), (.165, 1.012), (.215, 1.045), (.252, 1.080), (.262, 1.096), (.262, 1.150), (.254, 1.160), (.225, 1.164), (.220, 1.182), (.212, 1.186))
    if not far:
        for i in range(12):
            a = math.radians(i * 30 + 15); c, q = math.cos(a), math.sin(a); u = .92 if i % 2 else 1.
            p.loft(m, [np.array([(c * r - q * w * h, q * r + c * w * h, z) + np.array((c, q, -.6)) * .016 * (1 - abs(w) ** 2) for w in np.linspace(-1, 1, 7)] + [(c * (r - .03) - q * w * h, q * (r - .03) + c * w * h, z + .02) for w in np.linspace(1, -1, 7)]) for r, z, h in ((.140 * u, 1.004, .014), (.172 * u, 1.018, .034), (.208 * u, 1.042, .044), (.236 * u, 1.068, .036), (.246 * u, 1.082, .012))])
    # 불 켜는 칸: 세 면은 창으로 뚫고 세 면은 한 단 들어간 판으로 막는다
    q0, q1 = 1.18, 1.475; A, B = prism(.196, q0), prism(.204, q1); C = prism(.150, q0); up = np.array((0, 0, q1 - q0))
    for i in range(6):
        a, b = A[i], A[(i + 1) % 6]; ca, cb = C[i], C[(i + 1) % 6]; P = lambda t, h, k=0.: ((a + (b - a) * t) * (1 + .04 * h * np.array((1, 1, 0)))) * (1 - k) + (ca + (cb - ca) * t) * k + up * h
        for t0, t1, h0, h1, k0 in ((0, .17, 0, 1, 0), (.83, 1, 0, 1, 0), (.17, .83, 0, .15, 0), (.17, .83, .84, 1, 0)) + (((.17, .83, .15, .84, .30), (.46, .54, .15, .84, .12)) if i % 2 else ()):
            V = [P(t0, h0, k0), P(t1, h0, k0), P(t1, h1, k0), P(t0, h1, k0), P(t0, h0, 1), P(t1, h0, 1), P(t1, h1, 1), P(t0, h1, 1)]; p.add(m, V, [0, 1, 2, 0, 2, 3, 4, 6, 5, 4, 7, 6, 0, 5, 1, 0, 4, 5, 3, 2, 6, 3, 6, 7, 1, 5, 6, 1, 6, 2, 0, 3, 7, 0, 7, 4], [(0, 0)] * 8)
    # 지붕: 두툼한 육각 갓. 등줄기가 모서리까지 내려와 둥글게 말린다
    D = np.radians(np.arange(6) * 60 + 30.); N = np.stack([np.cos(D + math.pi / 6), np.sin(D + math.pi / 6)], 1)
    def hood(P):
        x = np.max(P[..., :2] @ N.T, -1); r = np.hypot(P[..., 0], P[..., 1]); lift = .040 * np.clip(r / .40, 0, 1) ** 4; t = np.clip(x / .345, 0, 1)
        return .75 * np.maximum(np.maximum(x - .345, P[..., 2] - (1.735 - .150 * t ** .75 + lift)), 1.468 + .050 * t ** 2 + lift - P[..., 2])
    B = [hood]; e = [(math.cos(a), math.sin(a)) for a in D]
    for c, q in e: B += [rod((c * .10, q * .10, 1.712), (c * .27, q * .27, 1.612), .030, .034), rod((c * .27, q * .27, 1.612), (c * .375, q * .375, 1.588), .034, .042), turned(ball((.392, 0, 1.600), (.060, .055, .062)), math.degrees(math.atan2(q, c)), (0, 0, 0))]
    carve(p, m, blend(B, .022), (-.47, -.47, 1.42), (.47, .47, 1.80), .036 if far else .0155)
    if not far:
        for (c, q) in e:                                                         # 말린 끝의 소용돌이
            for k in (-1, 1): p.path(m, [(c * (.394 + r * math.cos(t)) - q * k * w, q * (.394 + r * math.cos(t)) + c * k * w, 1.602 + r * math.sin(t)) for t, r, w in ((-2.2, .044, .040), (-1.1, .041, .043), (0, .037, .046), (1.1, .031, .049), (2.2, .024, .052), (3.3, .016, .054), (4.4, .007, .055))], .0070, n=5, bend=.008)
    # 꼭대기 구슬: 목, 연꽃 받침, 끝이 뾰족한 구슬
    O((.112, 1.640), (.120, 1.735), (.120, 1.755), (.098, 1.768), (.080, 1.775), (.078, 1.792), (.100, 1.812), (.112, 1.838), (.108, 1.852), (.070, 1.858), (.066, 1.868), (.090, 1.888), (.099, 1.915), (.096, 1.945), (.078, 1.975), (.050, 1.998), (.026, 2.020), (.014, 2.048), (.004, 2.080)); wrap(p, m, .7)
    # 기둥에 새긴 글자. 획만 남기고 비운다
    def cutin(t):
        im = supersample((96, 208), lambda d, k: (d.rectangle([0, 0, 96 * k, 208 * k], fill='#000000'), letters(d, k, t, 48, 104, 74, '#ffffff', True)), 2).convert('L'); o = Image.new('RGBA', im.size, (62, 60, 54, 0)); o.putalpha(im); return o
    for t, z in (('奉', .735), ('燈', .430)):
        key = 'cut' + str(z); p.mat(key, '#ffffff', .95, tex=cutin(t), mask=True); k = 3 if far else 8; W = np.linspace(-.62, .62, k + 1); V = [(.1068 * math.sin(a), -.1068 * math.cos(a), h) for h in (z, z + .19) for a in W]; UV = [(i / k, v) for v in (1, 0) for i in range(k + 1)]
        p.add(key, V, sum(([i, i + 1, k + 2 + i, i, k + 2 + i, k + 1 + i] for i in range(k)), []), UV, smooth=True)


# ---------------------------------------------------------------- 고마이누
def whole_at(f, w, v, t):
    """w 에서 v 쪽으로 나가며 겉면을 만나는 곳."""
    P = w + np.outer(t, v); k = np.nonzero(f(P) > 0)[0]; return P[k[0]] if len(k) else P[-1]


def lion(p, far, side, opened):
    """앉은 고마이누. 원점은 발밑, 앞이 -y. side 쪽으로 고개를 돌린다."""
    B = [rod((0, .17, .17), (0, -.06, .40), .150, .145), ball((0, -.10, .36), (.150, .125, .17)), ball((0, .20, .13), (.17, .14, .13))]
    for s in (-1, 1):
        B += [rod((s * .105, -.13, .36), (s * .115, -.175, .06), .058, .046), ball((s * .115, -.215, .035), (.058, .080, .040)), ball((s * .155, .10, .135), (.078, .135, .120)), ball((s * .175, -.045, .035), (.052, .105, .038)), rod((s * .10, -.10, .34), (s * .16, .02, .40), .030, .010)]
        if not far: B += [ball((s * (.115 + q * .030), -.283, .028), (.017, .022, .026)) for q in (-1, 0, 1)] + [ball((s * (.175 + q * .028), -.142, .026), (.016, .020, .024)) for q in (-1, 0, 1)]
    c = np.array((0, -.13, .60)); H = [ball(c, (.128, .125, .118)), ball(c + (0, -.105, -.020), (.092, .080, .052)), ball(c + (0, -.150, .012), (.040, .030, .026)), ball(c + (0, -.078, -.082 - .022 * opened), (.078, .080, .026))]
    for s in (-1, 1): H += [ball(c + (s * .056, -.108, .045), (.040, .030, .022)), ball(c + (s * .052, -.112, .022), .019), ball(c + (s * .055, -.140, -.034), (.034, .034, .026)), rod(c + (s * .100, -.010, .085), c + (s * .150, .050, .045), .034, .016)]
    mouth = ball(c + (0, -.150, -.062 - .010 * opened), (.070, .070, .017 if opened else .0055)); M = []
    # 갈기: 줄지어 말린 털. 가까이 모델에서는 소용돌이처럼 겹친 작은 공이다.
    for ring, (z, r, k) in enumerate(((.12, .082, 6), (.055, .140, 9), (-.02, .165, 11), (-.095, .175, 12), (-.165, .165, 12))):
        for i in range(k):
            a = math.pi * ((i + .5 * (ring % 2)) / (k - .5)) * 1.36 - .18 * math.pi; o = c + (r * math.cos(a), .045 + r * .85 * math.sin(a), z)
            if math.sin(a) < -.30 and ring > 1: o = o + (0, .02, -.01)
            M.append(ball(o, .040 if far else .037))
            if not far: M.append(ball(o + np.array((math.cos(a) * .024, math.sin(a) * .024, .010)), .017))
    for s in (-1, 1): H += [ball(c + (s * .052, -.118, .020), .025), rod(c + (s * .018, -.128, .050), c + (s * .092, -.092, .068), .017, .012)]
    head = cut(blend(H, .018), mouth); teeth = [ball(c + (s * .046, -.196 + .010, -.052), (.010, .010, .017)) for s in (-1, 1)] if opened else []
    whole = blend([head] + M + teeth, .008); tail = [rod((0, .30, .12), (0, .315, .30), .050, .060), rod((0, .315, .30), (0, .27, .50), .055, .012)]
    for s in (-1, 1): tail += [rod((s * .03, .31, .20), (s * .115, .295, .39), .044, .010), rod((s * .02, .31, .16), (s * .125, .285, .25), .036, .010)]
    body = blend([blend(B, .030), blend(tail, .012)], .012); f = blend([body, turned(whole, side * 24, (0, -.08, .5))], .022); carve(p, 'stone', f, (-.29, -.41, -.02), (.29, .40, .80), .032 if far else .0165); p.mat('line', '#35332d', 1.); o = np.array((0, -.08, .5)); a = math.radians(side * 24); R = np.array([[math.cos(a), -math.sin(a), 0], [math.sin(a), math.cos(a), 0], [0, 0, 1]])
    # 눈동자와 콧구멍은 그물보다 잘아서 어두운 점으로 얹는다.
    for s in (-1, 1):
        for q, d, r in (((s * .054, -.118, .018), (s * .22, -1, .05), .0095), ((s * .017, -.150, .010), (s * .5, -1, -.35), .0065)):
            v = R @ (np.array(d) / np.linalg.norm(d)); w = R @ (c + q - o) + o; t = np.arange(20) * .004; hit = whole_at(f, w, v, t); u = np.cross(v, Z); u /= np.linalg.norm(u); p.loft('line', [oval(hit + v * k, u, np.cross(u, v), r * j, r * j, 8 if far else 14, 2) for k, j in ((-.004, 1.), (.0012, .9), (.0022, .5))])


def pedestal(p, far):
    r = .012; s = 1 if far else 2; p.rbox('stone', -.42, .42, -.52, .52, -.08, .20, r=r, seg=s); p.rbox('stone', -.33, .33, -.43, .43, .19, .80, r=r, seg=s); p.rbox('stone', -.38, .38, -.48, .48, .79, .92, r=r * 1.6, seg=s)
    im = Image.new('RGBA', (160, 320), (52, 49, 43, 0)); d = ImageDraw.Draw(im); letters(d, 1, '奉納', 80, 160, 118, (52, 49, 43, 230), True, 1.15); p.mat('mark', '#ffffff', 1., tex=im, mask=True); p.face('mark', (-.13, -.4315, .25), X, Z, .26, .50, fit=True)


def komainu(p, far, side, opened):
    p.crease = math.cos(math.radians(70)); granite(p, 307, '#8d8a80', .45); pedestal(p, far)
    with p.at(0, .02, .915, scale=1.12): p.rbox('stone', -.27, .27, -.36, .36, -.01, .035, r=.012, seg=1); q = p.T.copy(); p.T = p.T @ np.array([[1, 0, 0, 0], [0, 1, 0, 0], [0, 0, 1, .030], [0, 0, 0, 1.]]); lion(p, far, side, opened); p.T = q
    wrap(p, 'stone', .6)


@prop('komainu_a', '입을 벌린 고마이누와 받침. 높이 1.80 m. 참배객이 볼 때 오른쪽에 놓고 앞(+Z)을 참배객 쪽으로 둔다')
def _(p, far): komainu(p, far, -1, 1)


@prop('komainu_un', '입을 다문 고마이누와 받침. 참배객이 볼 때 왼쪽에 놓는다')
def _(p, far): komainu(p, far, 1, 0)


# ---------------------------------------------------------------- 손 씻는 곳
@prop('chozu', '손 씻는 돌 물그릇과 대나무 물길, 국자 세 개. 폭 1.30 m, 깊이 0.75 m, 높이 0.80 m. 지붕은 없다')
def _(p, far):
    granite(p, 308, '#827f75', .7); n = 24 if far else 56; q = lambda a, b, z, e=4.: oval((0, -.37, z), X, Y, a, b, n, e); p.loft('stone', [q(.60, .32, -.05), q(.64, .355, .20), q(.65, .365, .55), q(.635, .35, .585), q(.545, .265, .585), q(.525, .245, .56), q(.50, .22, .36)], caps=False); wrap(p, 'stone'); p.mat('water', '#27322f', .04, alpha=.86); w = q(.528, .248, .545); p.add('water', [(0, -.37, .545)] + [tuple(v) for v in w], sum(([0, 1 + j, 1 + (j + 1) % n] for j in range(n)), []), [(.5, .5)] * (n + 1)); p.mat('pit', '#3c3d35', .9); w = q(.50, .22, .361); p.add('pit', [(0, -.37, .361)] + [tuple(v) for v in w], sum(([0, 1 + j, 1 + (j + 1) % n] for j in range(n)), []), [(.5, .5)] * (n + 1))
    im = np.asarray(paint('#8f8a55', 309, 128, streak=.2, dirt=.2, edge=0, fade=.15), float); p.mat('cane', '#ffffff', .55, tex=Image.fromarray(im.astype(np.uint8))); p.mat('wood', '#ffffff', .8, tex=planks('#a08a66', 310)); p.mat('cord', '#4b3a28', .9); m = 8 if far else 16
    for y in (-.47, -.27): p.path('cane', [(-.72, y, .604), (.72, y, .604)], .016, n=m)
    for x in (-.60, .60): p.path('cane', [(x, -.56, .632), (x, -.18, .632)], .013, n=m)
    p.path('cane', [(.40, -.02, 0), (.40, -.02, .78)], .030, n=m); p.path('cane', [(.40, .02, .73), (.40, -.30, .665)], .024, n=m); p.loft('pit', [oval((.40, -.3005 - k, .665 - k * .2), X, Z, .017, .017, m, 2) for k in (0, .0015)])
    for x, a in ((-.34, 4), (-.16, -5), (.05, 3)):
        with p.at(x, -.47, .642, yaw=a): p.lathe('wood', [(.036, -.012), (.041, .042), (.037, .042), (.033, -.004)], n=m + 4, cap1=True); p.path('wood', [(0, .02, .022), (0, .37, .006)], .0065, n=m)
    p.mat('fall', '#a9bcbb', .05, alpha=.35); p.path('fall', [(.40, -.305, .660), (.40, -.335, .62), (.40, -.345, .548)], .006, n=6)


# ---------------------------------------------------------------- 에마와 점괘
@prop('ema_rack', '소원 판을 거는 나무 틀. 폭 1.70 m, 깊이 0.55 m, 높이 1.85 m. 글은 지어냄')
def _(p, far):
    s = 1 if far else 2; p.mat('wood', '#ffffff', .85, tex=planks('#7c664c', 311)); p.mat('roof', '#ffffff', .8, tex=paint('#59615b', 312, 256, streak=.4, dirt=.2, edge=.1)); p.mat('cord', '#9a3b2f', .9)
    for x in (-.78, .78): p.rbox('wood', x - .045, x + .045, -.045, .045, -.05, 1.62, r=.006, seg=s); p.rbox('wood', x - .05, x + .05, -.26, .26, 0, .08, r=.006, seg=s); p.rbox('wood', x - .04, x + .04, -.27, .27, 1.52, 1.59, r=.006, seg=s)
    for z in (1.40, 1.02, .55): p.rbox('wood', -.74, .74, -.022, .022, z - .035, z + .035, r=.005, seg=1)
    for sy in (-1, 1):
        V = [(x, y * k, z + q) for q in (0, .030) for x, (y, z, k) in ((-.98, (0, 1.80, 1)), (.98, (0, 1.80, 1)), (.98, (sy * .33, 1.60, 1)), (-.98, (sy * .33, 1.60, 1)))]; F = [4, 5, 6, 4, 6, 7, 0, 2, 1, 0, 3, 2, 3, 7, 6, 3, 6, 2, 0, 4, 7, 0, 7, 3, 1, 2, 6, 1, 6, 5]; p.add('roof', V, F if sy < 0 else [F[i + j] for i in range(0, len(F), 3) for j in (0, 2, 1)], [(0, 0), (1, 0), (1, 1), (0, 1)] * 2)
    p.path('roof', [(-.99, 0, 1.835), (.99, 0, 1.835)], .030, n=6 if far else 12)
    words = ('合格祈願', '家内安全', '無病息災', '旅の無事', '良縁', '商売繁盛', '大漁', '晴れますように')
    def go(d, k):
        for i, t in enumerate(words):
            x, y = (i % 4) * 160, (i // 4) * 120; d.rectangle([x * k, y * k, (x + 160) * k, (y + 120) * k], fill=('#b99f73', '#c1a87d', '#b0956a', '#bba277')[i % 4])
            if i % 3 == 0: letters(d, k, t, x + 80, y + 62, 32 if len(t) < 6 else 21, '#46382a')
            elif i % 3 == 1: d.ellipse([(x + 28) * k, (y + 44) * k, (x + 66) * k, (y + 82) * k], fill='#a8443a'); [d.line([((x + 78) * k, (y + 44 + 13 * j) * k), ((x + 138 - 9 * j) * k, (y + 44 + 13 * j) * k)], fill='#55473a', width=3 * k) for j in range(4)]; letters(d, k, t[:2], x + 47, y + 63, 14, '#d9c7a0')
            else: d.polygon([((x + a) * k, (y + b) * k) for a, b in ((30, 88), (62, 46), (82, 70), (104, 40), (132, 88))], fill='#5f7468'); letters(d, k, t, x + 80, y + 102, 17, '#46382a')
    p.mat('ema', '#ffffff', .85, tex=wear(supersample((640, 240), go), 313, .08, .10)); rng = np.random.default_rng(314)
    for row, z in enumerate((1.40, 1.02)):
        for i in range(26 if not far else 13):
            x = -.68 + 1.36 * (i + .5) / (26 if not far else 13) + rng.uniform(-.02, .02); y = -.030 - .009 * (i % 3) - rng.uniform(0, .004); c = int(rng.integers(8)); u, v = (c % 4) / 4, (c // 4) / 2; drop = rng.uniform(.03, .11)
            with p.at(x, y, z - drop, yaw=rng.uniform(-9, 9), roll=0):
                O = [(-.072, -.052), (.072, -.052), (.072, .030), (0, .058), (-.072, .030)]; V = [(a, q, b) for q in (-.004, .004) for a, b in O]; UV = [(u + (.5 + a / .150) / 4, v + (.5 - (b + .0) / .118) / 2) for a, b in O] * 2; p.add('ema', V, [0, 1, 2, 0, 2, 3, 0, 3, 4, 5, 7, 6, 5, 8, 7, 5, 9, 8] + sum(([j, 5 + j, 5 + (j + 1) % 5, j, 5 + (j + 1) % 5, (j + 1) % 5] for j in range(5)), []), UV)
                if not far: p.path('cord', [(-.006, 0, .048), (-.004, .004 - y - .0, drop + .036), (.004, .004 - y, drop + .036), (.006, 0, .048)], .0017, n=4, bend=.004)


@prop('offering_box', '나무 새전함. 폭 0.90 m, 깊이 0.50 m, 높이 0.55 m')
def _(p, far):
    s = 1 if far else 2; p.mat('wood', '#ffffff', .75, tex=planks('#6d543c', 315)); p.mat('iron', '#34322f', .5, .4); p.mat('dark', '#0c0a08', 1.); w, d = .45, .25
    for x in (-w + .06, w - .06): p.rbox('wood', x - .05, x + .05, -d - .02, d + .02, 0, .07, r=.006, seg=s)
    for a in ((-w, w, -d, -d + .03), (-w, w, d - .03, d), (-w, -w + .03, -d + .03, d - .03), (w - .03, w, -d + .03, d - .03)): p.rbox('wood', *a, .07, .55, r=.006, seg=s)
    p.box('dark', -w + .03, w - .03, -d + .03, d - .03, .44, .445)
    for i in range(9):
        y = -d + .055 + i * (2 * d - .11) / 8; p.add('wood', [(x, y + a, z) for x in (-w + .03, w - .03) for a, z in ((-.015, .515), (0, .500), (.015, .515), (0, .535))], [0, 5, 1, 0, 4, 5, 1, 6, 2, 1, 5, 6, 2, 7, 3, 2, 6, 7, 3, 4, 0, 3, 7, 4], [(0, .2), (0, .3), (0, .4), (0, .5), (1, .2), (1, .3), (1, .4), (1, .5)])
    for x in (-1, 1):
        for z in (.09, .53): p.rbox('iron', min(x * (w + .003), x * (w - .07)), max(x * (w + .003), x * (w - .07)), -d - .004, -d + .002, z - .02, z + .012, r=.002, seg=1)
    im = supersample((320, 128), lambda q, k: (q.rectangle([0, 0, 320 * k, 128 * k], fill='#5e4833'), letters(q, k, '賽　銭', 160, 64, 80, '#2a2019'))); p.mat('mark', '#ffffff', .8, tex=wear(im, 316, .06, .2)); p.face('mark', (-.20, -d - .0015, .22), X, Z, .40, .16, fit=True)


# ---------------------------------------------------------------- 금줄·깃발
@prop('shimenawa', '종이 띠와 술이 달린 금줄. 폭 2.40 m, 가운데 처짐 0.14 m. 양 끝을 묶는 높이가 원점이고 로컬 x 방향. 크기를 바꿔 쓴다')
def _(p, far):
    im = np.asarray(paint('#a08c5c', 317, 128, streak=0, dirt=0, edge=0, fade=.2), float); x = np.arange(128)[None] / 128; y = np.arange(128)[:, None] / 128; im = im * (.72 + .36 * np.abs(((x * 3 + y * 9) % 1) - .5) * 2)[..., None]; p.mat('straw', '#ffffff', .95, tex=Image.fromarray(im.clip(0, 255).astype(np.uint8))); p.mat('paper', '#d5d4cb', .9, double=True); K = 40 if far else 120; n = 9 if far else 18; path = lambda t: np.array((1.2 * t, 0, -.14 * (1 - t * t))); R = []
    for t in np.linspace(-1, 1, K + 1): r = .020 + .030 * (1 - t * t); w = np.linspace(0, 6.28319, n, endpoint=False); k = r * (.80 + .26 * np.abs(np.cos(1.5 * (w + t * 26)))); R.append(path(t) + np.stack([np.zeros(n), k * np.cos(w), k * np.sin(w)], 1))
    p.loft('straw', R)
    for t in (-.55, 0, .55):
        o = path(t) + (0, 0, -.03); q = 8 if far else 18; w = np.linspace(0, 6.28319, q, endpoint=False); p.loft('straw', [np.stack([o[0] + r * (1 + .08 * np.cos(w * 6)) * np.cos(w), r * (1 + .08 * np.cos(w * 6)) * np.sin(w), np.full(q, o[2] - z)], 1) for z, r in ((-.02, .016), (.03, .022), (.05, .015), (.10, .030), (.24, .046), (.245, .040))])
    for t in (-.78, -.28, .28, .78):
        o = path(t) + (0, -.035, -.025); sx = 1 if t < 0 else -1
        for i in range(4): a = o + np.array((sx * (.030 * i - .015), -.004 * i, -.055 * i)); p.add('paper', [a + (-.032, 0, 0), a + (.032, 0, .012), a + (.032, -.010, -.072), a + (-.032, -.004, -.084)], [0, 2, 1, 0, 3, 2], [(0, 0), (1, 0), (1, 1), (0, 1)])


@prop('nobori', '신사 깃발 「奉納」. 높이 2.70 m, 천 폭 0.45 m. 색을 주면 천에 곱한다')
def _(p, far):
    n = 7 if far else 14; p.mat('pole', '#ffffff', .5, tex=paint('#b6b4aa', 318, 64, streak=0, dirt=.2, edge=0)); granite(p, 319); p.path('pole', [(0, 0, 0), (0, 0, 2.72)], .013, n=n); p.path('pole', [(-.02, 0, 2.60), (.48, 0, 2.60)], .008, n=n); p.rbox('stone', -.16, .16, -.16, .16, -.02, .12, r=.012, seg=1 if far else 2); wrap(p, 'stone')
    im = supersample((160, 640), lambda d, k: (d.rectangle([0, 0, 160 * k, 640 * k], fill='#a83a2e'), letters(d, k, '奉納', 80, 175, 112, '#dcd6c4', True, 1.15), letters(d, k, '朝霧社', 80, 480, 74, '#dcd6c4', True, 1.15))); p.mat('cloth_paint', '#ffffff', .9, tex=wear(im, 320, .10, .15)); a, b = (4, 12) if far else (12, 40); g = [(i / a, j / b) for i in range(a + 1) for j in range(b + 1)]; f = lambda u, v: np.array((.022 + .44 * u - .02 * u * v, .050 * u * math.sin(v * 7 + u * 2.2) + .02 * u * math.sin(v * 17), 2.58 - 1.78 * v - .02 * u)); V = [f(u, v) for u, v in g]; F = []
    for i in range(a):
        for j in range(b): q = [i * (b + 1) + j, i * (b + 1) + j + 1, (i + 1) * (b + 1) + j + 1, (i + 1) * (b + 1) + j]; F += [q[0], q[1], q[2], q[0], q[2], q[3]]
    # 뒷면은 글자가 비쳐 뒤집혀 보이는 것이 맞다.
    p.add('cloth_paint', V, F, g, smooth=True); p.add('cloth_paint', [v + (0, .003, 0) for v in V], [F[i + j] for i in range(0, len(F), 3) for j in (0, 2, 1)], g, smooth=True); p.mat('tie', '#d2cec0', .9)
    for j in range(7): z = 2.52 - j * .285; p.ring('tie', (0, 0, z), .018, .005, axis='z', n=8 if far else 14, m=4)


# ---------------------------------------------------------------- 길가
@prop('jizo', '빨간 턱받이와 모자를 쓴 돌 지장. 높이 0.72 m')
def _(p, far):
    p.crease = math.cos(math.radians(70)); granite(p, 321, '#8a867b', .5); s = 1 if far else 2; p.rbox('stone', -.17, .17, -.15, .15, -.04, .13, r=.014, seg=s); f = blend([rod((0, .0, .17), (0, .005, .40), .118, .098), ball((0, -.01, .39), (.122, .085, .075)), rod((-.105, -.02, .37), (-.040, -.095, .27), .042, .034), rod((.105, -.02, .37), (.040, -.095, .27), .042, .034), ball((0, -.108, .285), (.034, .024, .045))], .025); c = np.array((0, -.012, .560)); h = [ball(c, (.088, .090, .102)), ball(c + (0, -.086, -.012), (.013, .014, .022))] + [ball(c + (e * .088, .008, -.012), (.014, .022, .040)) for e in (-1, 1)] + [ball(c + (e * .034, -.070, -.040), (.026, .018, .022)) for e in (-1, 1)]; g = blend(h, .012)
    p.loft('stone', [oval((0, 0, z), X, Y, r, r * .9, 14 if far else 30, 2) for z, r in ((.125, .150), (.15, .158), (.175, .145), (.19, .125))]); carve(p, 'stone', blend([f, g], .010), (-.20, -.17, .14), (.20, .14, .70), .022 if far else .0095); wrap(p, 'stone', .5); p.mat('line', '#3b3932', 1.); skin = blend([f, g], .010)
    # 감은 눈과 입은 잘아서 가는 선으로 얹는다.
    for a, b, h, sag in ((.016, .050, .004, -.007), (-.050, -.016, .004, -.007), (-.017, .017, -.052, -.004)):
        L = [whole_at(skin, np.array((x, -.05, c[2] + h + sag * math.sin(math.pi * k / 6))), np.array((0, -1., 0)), np.arange(60) * .0015) for k, x in enumerate(np.linspace(a, b, 7))]; p.path('line', L, .0024, n=5, bend=.002, steps=2)
    p.mat('red', '#ffffff', .95, tex=fabric('#9c3a30', 322), double=True); n = 14 if far else 34; A = np.radians(np.linspace(-200, 20, n)); V, UV, F = [], [], []; rows = ((.082, .080, .462), (.128, .108, .430), (.150, .146, .360), (.154, .160, .300))
    for i, (a, b, z) in enumerate(rows):
        for j, t in enumerate(A): k = 1 + .035 * i / 3 * math.sin(j * 1.3); front = max(0, -math.sin(t)); V.append((a * k * math.cos(t), -.008 + b * k * math.sin(t), .455 - (.455 - z) * (.25 + .75 * front))); UV.append((j / n * 2, i / 3))
    for i in range(3):
        for j in range(n - 1): q = [i * n + j, i * n + j + 1, (i + 1) * n + j + 1, (i + 1) * n + j]; F += [q[0], q[2], q[1], q[0], q[3], q[2]]
    p.add('red', V, F, UV, smooth=True); w = np.linspace(0, 6.28319, n, endpoint=False); p.loft('red', [np.stack([r * np.cos(w), -.010 + r * 1.02 * np.sin(w), z + .018 * np.sin(w)], 1) for z, r in ((.612, .086), (.608, .097), (.624, .099), (.631, .093), (.652, .078), (.672, .046), (.680, .010))])
    p.mat('cup', '#c5c6be', .2); p.lathe_at('cup', .10, -.112, .13, [(.018, 0), (.024, .045), (.022, .045), (.017, .006)], n)


@prop('fence_stone', '신사 둘레 돌 울타리 한 토막. 폭 1.50 m(로컬 x), 높이 1.05 m. 1.50 m 간격으로 잇는다')
def _(p, far):
    granite(p, 323, '#97938a', .4); s = 1 if far else 2; p.rbox('stone', -.75, .75, -.14, .14, -.06, .16, r=.010, seg=s)
    for i in range(5): x = -.60 + i * .30; h = 1.05; p.rbox('stone', x - .065, x + .065, -.065, .065, .15, h - .05, r=.008, seg=s, skip=('+z',)); p.add('stone', [(x - .065 + .0, -.065, h - .055), (x + .065, -.065, h - .055), (x + .065, .065, h - .055), (x - .065, .065, h - .055), (x, 0, h)], [0, 1, 4, 1, 2, 4, 2, 3, 4, 3, 0, 4], [(0, 0)] * 5)
    for z in (.36, .78): p.rbox('stone', -.75, .75, -.032, .032, z - .045, z + .045, r=.006, seg=1)
    wrap(p, 'stone')
