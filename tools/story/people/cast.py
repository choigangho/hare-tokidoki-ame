"""새 게임의 사람들. 덩어리는 성기게 빚고, 얼굴과 옷은 작은 그림으로 그려 앞뒤에서 비춘다(옛 게임기 방식).
    python3 tools/story/people/cast.py [이름 ...]      기본은 모두. GLB 와 PNG 를 낸다
뼈대와 동작은 UAL1 그대로이고 LIMBS 로 팔다리 길이만 바꾼다. 자리는 모두 바꾸기 전(m, 앞이 +Z, 왼쪽이 +X)으로 적는다.
그림 한 장: 왼쪽부터 앞모습, 뒷모습(6mm 한 점), 얼굴 여섯(2mm 한 점: 기본, 말할 때, 죽은 얼굴 / 눈 감고 다시)."""
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
sys.path.insert(0, str(Path(__file__).parent))
import make as M
from make import V, ball, egg, rod, join, cut, both, mirror, turned, step, J, ID, names, HEAD, WRIST, ELBOW, FOOT, HIP, KNEE, Y, Z, only, torso, shoulders, sleeve, legs, stack, cloth_weights, hang
from sdf import mesh as carve

# ---------------------------------------------------------------- 그림
PX, WIDE, TALL, FACE = .006, 320, 312, 128
def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
def shade(h, k):
    return tuple(int(min(255, c * k)) for c in (rgb(h) if isinstance(h, str) else h))

class Sheet:
    """자리(m)로 그리는 붓. side 0 앞, 1 뒤. mirror 면 좌우 같이"""
    def __init__(s, base):
        s.im = Image.new('RGB', (WIDE * 2 + FACE * 3, TALL), rgb(base)); s.d = ImageDraw.Draw(s.im)
    def at(s, x, y, side):
        return ((x + .96) / PX + side * WIDE, (1.86 - y) / PX)
    def poly(s, pts, color, side=0, twin=True):
        for k in ((1, -1) if twin else (1,)):
            s.d.polygon([s.at(x * k, y, side) for x, y in pts], fill=rgb(color) if isinstance(color, str) else color)
    def box(s, x0, y0, x1, y1, color, side=0, twin=True):
        s.poly([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], color, side, twin)
    def line(s, pts, color, side=0, twin=True, w=1):
        for k in ((1, -1) if twin else (1,)):
            s.d.line([s.at(x * k, y, side) for x, y in pts], fill=rgb(color) if isinstance(color, str) else color, width=w)
    def dot(s, x, y, r, color, side=0, twin=False):
        for k in ((1, -1) if twin else (1,)):
            a, b = s.at(x * k, y, side); r_ = r / PX
            s.d.ellipse([a - r_, b - r_, a + r_, b + r_], fill=rgb(color))
    def both(s, f, *a, **k):
        for side in (0, 1): getattr(s, f)(*a, side=side, **k)
    def folds(s, color, k=.78):
        c = shade(color, k)
        for side in (0, 1):
            for x in (.30, .43, .47, .52, .66): s.line([(x, 1.475), (x + .025, 1.41)], c, side)
            s.line([(.20, 1.40), (.13, 1.33)], c, side); s.line([(.205, 1.36), (.15, 1.27)], c, side)
    def grain(s, much=.05, seed=1):
        """천의 얼룩과 아래로 갈수록 어두워지는 빛"""
        a = np.asarray(s.im, np.float32); r = np.random.default_rng(seed)
        n = r.normal(0, much, a.shape[:2]); n[::2] = n[1::2]
        big = np.kron(r.normal(0, much * .8, (TALL // 8, a.shape[1] // 8)), np.ones((8, 8)))
        k = 1 + n * .6 + big; k[:, WIDE * 2:] = 1
        y = 1.86 - np.arange(TALL) * PX
        k *= np.interp(y, [0, .5, 1.1, 1.5], [.80, .92, 1., 1.05])[:, None] ** (np.arange(a.shape[1]) < WIDE * 2)
        s.im = Image.fromarray(np.clip(a * k[..., None], 0, 255).astype(np.uint8)); s.d = ImageDraw.Draw(s.im)

def face(sheet, who):
    """얼굴 넷. 재는 자리는 두 귀 사이에서 잰 (옆, 위) mm"""
    k = who['face']; skin = k['skin']
    dark = lambda q: shade(skin, q)
    for shut in (0, 1):
        for talk in (0, 1, 2):
            dead = talk == 2
            im = Image.new('RGB', (FACE, FACE), rgb(skin)); d = ImageDraw.Draw(im)
            P = lambda x, y: (64 + x / 2, 64 - 5 - y / 2 + 5)
            def poly(pts, c, twin=True):
                for s in ((1, -1) if twin else (1,)): d.polygon([P(x * s, y) for x, y in pts], fill=rgb(c) if isinstance(c, str) else c)
            def line(pts, c, twin=True, w=1):
                for s in ((1, -1) if twin else (1,)): d.line([P(x * s, y) for x, y in pts], fill=rgb(c) if isinstance(c, str) else c, width=w)
            # 볕이 덜 드는 데: 관자놀이, 볼 밑, 턱 밑
            poly([(80, 60), (62, 20), (66, -20), (44, -80), (30, -100), (80, -100)], dark(.90))
            poly([(60, -28), (40, -66), (34, -96), (80, -96)], dark(.84 if k.get('gaunt') else .90))
            if k.get('blush'): poly([(30, -22), (52, -18), (50, -36), (34, -38)], k['blush'])
            if k.get('beard'):
                poly([(62, -20), (56, -36), (30, -48), (18, -50), (0, -46), (0, -112), (30, -110), (58, -60)], k['beard'])
            e = k.get('eye', 1.); ex, ey = 31, 1
            wide, high = 15 * e, k.get('open', 7.) * e * (.62 if dead else 1)
            poly([(12, 18), (48, 18), (50, 2), (44, -10), (18, -10), (12, 0)], dark(k.get('socket', .84)))
            if k.get('bags'): poly([(18, -10), (42, -10), (38, -19), (24, -19)], dark(k['bags']))
            tilt = k.get('tilt', 0)
            if shut:
                line([(ex - wide, ey - 3), (ex, ey - 6), (ex + wide, ey - 3 + tilt)], k.get('lash', '1a1210'), w=2)
            else:
                poly([(ex - wide, ey - 1), (ex - wide * .4, ey + high), (ex + wide * .5, ey + high), (ex + wide, ey + tilt), (ex + wide * .4, ey - high * .8), (ex - wide * .5, ey - high * .8)], k.get('white', 'd9d2c4'))
                r = k.get('iris', 6.5) * e; gx = 4. if dead else k.get('gaze', -1.)
                poly([(ex + gx - r, ey - high * .75), (ex + gx - r, ey + high), (ex + gx + r, ey + high), (ex + gx + r, ey - high * .75)], k.get('pupil', '17100d'))
                if k.get('glint', 1) and not dead: poly([(ex + gx + 1, ey + 1), (ex + gx + 4, ey + 1), (ex + gx + 4, ey + 4), (ex + gx + 1, ey + 4)], 'c9c4bb')
                if dead: poly([(ex - wide * .7, ey - high * .8), (ex + wide * .7, ey - high * .8), (ex + wide * .5, ey - high * .2), (ex - wide * .5, ey - high * .2)], 'b9a79a')
                line([(ex - wide - 1, ey), (ex - wide * .4, ey + high), (ex + wide * .5, ey + high), (ex + wide + 2, ey + tilt)], k.get('lash', '1a1210'), w=k.get('lid', 2))
            b = k['brow']; t = b.get('w', 6)
            poly([(b['in'][0], b['in'][1] + t / 2), (b['mid'][0], b['mid'][1] + t / 2), b['out'], (b['mid'][0], b['mid'][1] - t / 2), (b['in'][0], b['in'][1] - t / 2)], b['c'])
            # 코 그늘과 콧구멍
            poly([(9, -8), (15, -36), (10, -44), (5, -40), (5, -10)], dark(.88)); poly([(4, -44), (11, -42), (10, -47), (4, -47)], dark(.45))
            if k.get('nose'): poly([(0, -26), (13, -30), (15, -40), (0, -44)], k['nose'])
            mw, my = k.get('mouth', 22), -68; lip = k.get('lip', dark(.72)); c = k.get('corner', 0)
            if dead:
                poly([(-mw * .55, my + 2), (mw * .2, my + 4), (mw * .7, my - 1), (mw * .5, my - 12), (-mw * .2, my - 14), (-mw * .5, my - 9)], '1f0e0d', False); line([(-mw * .55, my + 2), (mw * .2, my + 4), (mw * .7, my - 1)], '7d5a55', False)
                poly([(18, -10), (44, -9), (38, -24), (24, -23)], dark(.66))
            elif talk: poly([(0, my + 4), (mw * .8, my + 1), (mw * .7, my - 10), (0, my - 14)], '2a1210'); poly([(0, my + 3), (mw * .6, my + 1), (mw * .6, my - 1), (0, my - 1)], 'c8bfae')
            else:
                poly([(0, my + 4), (mw * .4, my + 6), (mw, my + c), (0, my - 1)], lip); poly([(0, my - 1), (mw, my + c), (mw * .5, my - 8), (0, my - 9)], shade(lip, 1.12))
                line([(0, my), (mw * .6, my), (mw, my + c)], shade(lip, .45))
            if k.get('old'):
                o = dark(1 - .30 * k['old'])
                line([(17, -36), (28, -52), (31, -66)], o, w=2); line([(4, 44), (30, 46), (46, 40)], o); line([(4, 54), (26, 57)], o); line([(50, 4), (60, 10)], o); line([(50, -2), (61, -2)], o); line([(50, -8), (58, -13)], o)
            for f in k.get('more', []): f(poly, line, dark)
            a = np.asarray(im, np.float32); a = a * (1 + np.random.default_rng(3).normal(0, .018, a.shape[:2]))[..., None]
            sheet.im.paste(Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)), (WIDE * 2 + talk * FACE, shut * FACE))

# ---------------------------------------------------------------- 덩어리
def make(tag, f, low, high, cell, keep=.3, weigh=None):
    v, n, t = carve(f, low, high, cell, keep)
    w = weigh(v) if weigh else cloth_weights(v)
    return [(tag, v, n, t, w / w.sum(1, keepdims=True), None, None)]
def on(bone):
    return lambda v: only(v, {bone: 1.})
def slab(p, c, r, k=.004):
    q = np.abs(p - V(*c)) - V(*r)
    return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - k
def ring(p, c, big, small, flat=1., tip=0.):
    """누운 고리(깃, 수건, 모자 테)"""
    q = turned(p, c, 'x', tip) - V(*c); r = np.sqrt(q[:, 0] ** 2 + (q[:, 2] * flat) ** 2) - big
    return np.sqrt(r * r + q[:, 1] ** 2) - small

def top(who, tag='jacket'):
    """웃옷 하나. grow 품, hem 밑단, flare 벌어짐, arm 소매 굵기 셋, cuff 소매 끝"""
    c = who['top']; g = c.get('grow', .018); a = c.get('arm', (.070, .058, .050)); hem = c.get('hem', .84); end = c.get('cuff', WRIST - .015)
    def f(p):
        q = mirror(p)
        d = join(torso(p, g, c.get('belly', 0.)), shoulders(p, g * .7 + c.get('pad', 0.)), .05)
        d = join(d, sleeve(p, *a, WRIST), .05)
        d = d - c.get('flare', .01) * step(1.05, hem, p[:, 1]) * (q[:, 0] < .35)
        if c.get('puff'): d = d - c['puff'] * np.exp(-((q[:, 0] - end + .06) / .05) ** 2) - c['puff'] * step(1.15, 1., p[:, 1]) * step(hem, hem + .06, p[:, 1]) * (q[:, 0] < .3)
        d = np.maximum(np.maximum(d, hem - p[:, 1]), q[:, 0] - end)
        d = np.maximum(d, p[:, 1] - np.where(q[:, 0] < .2, c.get('neck', 1.535) - .28 * np.maximum(p[:, 2] + .06, 0), 9))
        for extra in c.get('add', []): d = join(d, extra(p), .008)
        return d
    return make(tag, f, (-.77, hem - .03, -.30), (.77, 1.66, .34), .021, c.get('keep', .30), lambda v: hang(v, cloth_weights(v), .98, c.get('stiff', .75)))

def bottom(who):
    c = who['legs']; lo = c.get('low', .055)
    def f(p):
        d = legs(p, *c.get('r', (.086, .066, .060)), .0)
        d = join(d, np.maximum(both(torso(p, c.get('hip', .008), c.get('belly', 0.)), p[:, 1] - 1.05), .82 - p[:, 1]), .035)
        return np.maximum(np.maximum(d, p[:, 1] - 1.05), lo - p[:, 1])
    return make('trousers', f, (-.26, lo - .03, -.23), (.26, 1.08, .24), .020, .30)

def skirt(who):
    c = who['skirt']; lo, wide = c['low'], c['wide']
    def f(p):
        a = np.arctan2(p[:, 0], p[:, 2]); r = np.sqrt(p[:, 0] ** 2 + ((p[:, 2] + .01) * 1.12) ** 2)
        d = r - np.interp(p[:, 1], [lo, .92, 1.06], [wide, .182, .150]) - c.get('pleat', .010) * np.cos(a * 9) * step(.95, .5, p[:, 1])
        return np.maximum(np.maximum(d * .9, lo - p[:, 1]), p[:, 1] - 1.06)
    return make('trousers', f, (-.34, lo - .03, -.34), (.34, 1.09, .34), .021, .30)

def bare(who, low=.05, r=(.066, .047, .034), high=.80):
    return make('skin', lambda p: np.maximum(np.maximum(legs(p, *r, .0), p[:, 1] - high), low - p[:, 1]), (-.2, .02, -.17), (.2, high + .02, .15), .013, .3)

def shoes(who):
    M.COARSE, M.KEEP = 2.6, .45
    parts = M.shoes(who)
    b = who.get('boots')
    if b:
        def f(p):
            q = mirror(p); d = rod(q, (FOOT[0], b['top'], FOOT[2] + .012), (FOOT[0], .07, FOOT[2] + .004), b.get('r', .066), .052)
            return np.maximum(d, p[:, 1] - b['top'])
        parts += make('shoe', f, (-.2, .03, -.15), (.2, b['top'] + .03, .12), .013, .35)
    return parts

def head(who):
    h = who['head']; w, l = h.get('wide', 1.), h.get('long', 1.); kid = h.get('kid', 0.)
    def f(p):
        o = (p - HEAD) / V(w, l, 1.); q = mirror(o)
        d = egg(q, (0, .034, -.014), (.0765, .084, .096))
        d = join(d, egg(q, (0, -.022, .022), (.0635 + h.get('cheek', 0.), .088, .067)), .03)
        jw = h.get('jaw', .046)
        d = join(d, rod(q, (jw, -.052, .002), (.012 + h.get('chin', 0.), -.098 + .010 * kid, .056), .021, .018), .03)
        d = join(d, egg(q, (.044, -.020, .056), (.021, .015, .020)), .022)
        d = join(d, rod(q, (.006, .024, .084), (.046, .024, .064), .0100, .0085), .014)
        d = cut(d, egg(q, (.031, .000, .100), (.019, .011, .021)), .010)
        nl, nw = h.get('nose', .108) - .012 * kid, h.get('nosew', .0125)
        nose = join(rod(q, (0, .016, .086), (0, -.030, nl), .0075, .0095), egg(q, (0, -.035, nl - .004), (nw, .0105, .0125)), .008)
        d = join(d, nose, .008)
        d = join(d, egg(q, (0, -.067, .072), (.026, .016, .018)), .014)
        s = h.get('ear', 1.)
        d = join(d, turned_egg(q, (.080, -.004, -.012), (.008 + .004 * (s - 1), .031 * s, .019 * s), .5 + .5 * (s - 1)), .006)
        n = h.get('neck', .055)
        neck = rod(o, (0, -.05, -.020), (0, -.205, -.052), n, n + .010)
        if h.get('jowl'): d = join(d, egg(q, (0, -.105, .022), (.058, .034 + h['jowl'], .050)), .03)
        return np.maximum(join(d, neck, .018), -(p[:, 1] - 1.44))
    def weigh(v):
        y, z = (v[:, 1] - HEAD[1]) / l, v[:, 2] - HEAD[2]
        a = step(-.085, -.160, y - .5 * np.clip(z, -.03, .06)); b = step(-.165, -.215, y)
        return only(v, {'Head': 1 - a, 'neck_01': a * (1 - b), 'spine_03': b})
    return make('face', f, (-.13, 1.42, -.13), (.13, 1.82, .17), .0092, .36, weigh)
def turned_egg(q, c, r, a):
    return egg(turned(q, c, 'y', a), c, r)

LINE = [0, .35, .62, .80, 1.02, 1.32, 1.50, 1.75, 2.1, np.pi]
def hair(who):
    """덩어리 머리. thick 두께, line 머리가 나는 선(앞에서 뒤로 열 군데), locks 는 뿔(시작, 끝, 굵기, 끝 굵기)"""
    h = who['hair']; H = who['head']; w, l = H.get('wide', 1.), H.get('long', 1.)
    line = h.get('line', [.066, .066, .056, .040, .018, -.030, .012, .020, -.055, -.075])
    def f(p):
        o = (p - HEAD) / V(w, l, 1.); q = mirror(o)
        d = egg(q, (0, .034, -.016), (.0765, .084, .096)) - h.get('thick', .010)
        if h.get('crown'): d = join(d, egg(o, *h['crown']), .02)
        a = np.arctan2(np.abs(o[:, 0]), o[:, 2])
        d = np.maximum(d, (np.interp(a, LINE, line) - o[:, 1]) * .8)
        for k in h.get('locks', []): d = join(d, rod(q if len(k) > 4 else o, *k[:4]), .006)
        for k in h.get('blobs', []): d = join(d, egg(q if len(k) > 2 else o, k[0], k[1]), .010)
        for k in h.get('cuts', []): d = cut(d, egg(q, *k), .004)
        return d
    return make('hair', f, (-.17, 1.34 if h.get('low') else 1.54, -.20), (.17, 1.88, .19), .0105, .36, h.get('weigh', on('Head')))

def hands(who):
    M.COARSE, M.KEEP = who.get('fine', 1.7), .30
    return [x for x in M.hands(who)]

# 몸에 붙는 것들
def tie(who, low=1.03):
    b = who['top'].get('belly', 0.); g = who['top'].get('grow', .018)
    def f(p):
        s = join(torso(p, g, b), shoulders(p, g * .7), .05)
        half = np.interp(p[:, 1], [low, low + .035, 1.43, 1.44, 1.475], [.003, .040, .020, .012, .022])
        return np.where(p[:, 2] > 0, both(np.abs(s - .002) - .006, np.maximum(np.abs(p[:, 0]) - half, np.maximum(low - p[:, 1], p[:, 1] - 1.475)), .002), 1.)
    return make('c_' + who['tie'], f, (-.07, low - .02, 0), (.07, 1.50, .34), .0085, .4)

def cap(color, peak='0d0e12'):
    t = V(0, 1.745, .0)
    def crown(p):
        q = turned(p, t, 'x', .10); r = np.sqrt((q[:, 0] / .96) ** 2 + ((q[:, 2] + .008) / 1.12) ** 2)
        return np.maximum(r - np.interp(q[:, 1], [1.735, 1.775, 1.805, 1.822], [.090, .097, .112, .098]), np.maximum(1.735 - q[:, 1], q[:, 1] - 1.822))
    def brim(p):
        q = turned(p, t, 'x', .10) - t; r = np.sqrt((q[:, 0] / .98) ** 2 + (q[:, 2] - .036) ** 2)
        return np.maximum(r - .100, np.maximum(np.abs(q[:, 1] + .006 + .35 * np.maximum(q[:, 2] - .08, 0)) - .005, .06 - q[:, 2]))
    return make('c_' + color, crown, (-.14, 1.70, -.16), (.14, 1.86, .16), .0095, .4, on('Head')) + make('c_' + peak, brim, (-.13, 1.68, .02), (.13, 1.79, .18), .006, .4, on('Head'))

def glasses(color, wide=1., square=1.):
    def f(p):
        o = (p - HEAD) / V(wide, 1., 1.); q = mirror(o)
        x, y = np.abs(q[:, 0] - .032) - .0215, np.abs(q[:, 1] - .001) - .0145 * square
        rim = np.abs(np.maximum(x, y)) - .0022
        d = np.maximum(rim, np.abs(q[:, 2] - .099 + .25 * np.maximum(q[:, 0] - .03, 0)) - .0030)
        return np.minimum(np.minimum(d, slab(q, (0, .004, .101), (.011, .0015, .001), .001)), rod(q, (.055, .004, .092), (.080, .004, -.01), .0024))
    return make('c_' + color, f, (-.11, 1.64, -.03), (.11, 1.72, .125), .0034, .4, on('Head'))

def box(color, c, r, bone, k=.004, cell=None):
    lo, hi = V(*c) - V(*r) - .02, V(*c) + V(*r) + .02
    return make('c_' + color, lambda p: slab(p, c, r, k), lo, hi, cell or max(min(r) * .8, .004), .5, on(bone) if isinstance(bone, str) else bone)

# ---------------------------------------------------------------- 옷 그림
def suit_paint(s, c, shirt, tiec=None, buttons='1c1a18', open_=1.10):
    s.both('poly', [(0, 1.62), (.92, 1.62), (.92, .0), (0, 0)], c)
    s.folds(c)
    s.poly([(0, open_), (.066, 1.50), (0, 1.56)], shirt)
    d = shade(c, .70); l = shade(c, 1.22)
    s.poly([(0, open_), (.066, 1.50), (.098, 1.44), (.088, 1.36), (.100, 1.33), (.03, 1.14)], l); s.line([(0, open_), (.066, 1.50)], d); s.line([(.03, 1.14), (.100, 1.33), (.088, 1.36)], d)
    s.line([(0, open_), (.006, .80)], d, twin=False); s.dot(.012, 1.07, .006, buttons); s.dot(.012, .98, .006, buttons)
    s.line([(.085, .98), (.150, .985)], d, w=2); s.line([(0, .80), (0, 1.02)], d, side=1, twin=False)
    s.both('box', WRIST - .03, 1.36, WRIST + .02, 1.52, shirt)
def slacks(s, c, crease=True, y=.86):
    s.both('poly', [(0, y), (.30, y), (.30, .0), (0, 0)], c)
    d, l = shade(c, .74), shade(c, 1.15)
    if crease: s.line([(.09, y - .06), (.09, .08)], l)
    s.both('line', [(.03, y - .05), (.0, y - .12)], d); s.both('line', [(.13, .56), (.05, .52)], d); s.both('line', [(.12, .49), (.06, .50)], d); s.both('line', [(.13, .14), (.05, .10)], d)
def shoe_paint(s, c, sole, y=.085):
    s.both('box', 0, 0, .3, y, c); s.both('box', 0, 0, .3, .020, sole)

def p_husband(s, w):
    suit_paint(s, '20242e', 'c3c4c2'); slacks(s, '20242e'); shoe_paint(s, '14110f', '0a0908')
    s.poly([(.0, 1.50), (.03, 1.53), (.05, 1.50)], 'd6d6d2')
def p_father(s, w):
    c = '2f5d54'; s.both('poly', [(0, 1.62), (.92, 1.62), (.92, 0), (0, 0)], c); s.folds(c)
    s.poly([(0, 1.18), (.055, 1.50), (0, 1.56)], 'cfc8b4'); d = shade(c, .62)
    s.line([(0, 1.18), (.055, 1.50)], 'b9b29c', w=2); s.line([(0, 1.18), (0, .84)], 'b9b29c', twin=False)
    s.both('box', 0, .84, .3, .885, shade(c, .72)); s.both('box', WRIST - .055, 1.3, WRIST, 1.6, shade(c, .72))
    s.both('poly', [(0, 1.62), (.27, 1.62), (.27, 1.47), (.10, 1.43), (0, 1.43)], shade(c, 1.28)); s.poly([(0, 1.18), (.055, 1.50), (0, 1.60)], 'cfc8b4')
    s.line([(.09, 1.02), (.15, .93)], d, w=2)
    slacks(s, '8b7855', False); s.both('box', .125, .62, .20, .74, shade('8b7855', .85)); s.both('line', [(.125, .72), (.20, .72)], shade('8b7855', .6)); shoe_paint(s, '4a3322', 'c0b7a2')
def p_mother(s, w):
    c = 'd8cbb0'; s.both('poly', [(0, 1.62), (.92, 1.62), (.92, 0), (0, 0)], c); s.folds(c, .86)
    for side in (0, 1):
        for y in np.arange(.86, 1.42, .036): s.line([(0, y), (.24, y)], shade(c, .93), side)
        for x in np.arange(.24, .70, .036): s.line([(x, 1.55), (x, 1.33)], shade(c, .93), side)
    s.both('box', 0, .82, .3, .865, shade(c, .82)); s.both('box', WRIST - .07, 1.3, WRIST, 1.6, shade(c, .82)); s.poly([(0, 1.44), (.055, 1.50), (.06, 1.56), (0, 1.56)], 'c08d73'); s.line([(0, 1.44), (.055, 1.50)], shade(c, .78), w=2)
    for side, k in ((0, -1), (1, -1)): s.poly([(k * .075, 1.50), (k * .045, 1.52), (k * .235, .86), (k * .260, .90)] if side == 2 else [(.075, 1.50), (.045, 1.51), (-.245, .88), (-.225, .86)], 'a5332a', side, twin=False)
    g = '3d4a3a'; s.both('box', 0, .10, .40, .86, g)
    for x in (.03, .10, .17, .24): s.both('line', [(x * .7, .86), (x * 1.2, .1)], shade(g, .74))
    s.both('box', 0, .20, .40, .215, '7a6a3c'); s.both('box', 0, .0, .3, .175, 'e4ddd0'); shoe_paint(s, '6b3a2a', '2c1d15', .075)
def p_child(s, w):
    c = 'd9a02c'; s.both('poly', [(0, 1.70), (.92, 1.70), (.92, 0), (0, 0)], c); s.folds(c, .82)
    s.line([(0, .84), (0, 1.52)], 'f0e6c8', twin=False, w=2); s.both('box', 0, .84, .3, .88, shade(c, .76)); s.both('box', WRIST - .06, 1.3, WRIST, 1.6, shade(c, .76))
    s.poly([(.05, .92), (.16, .92), (.14, 1.03), (.07, 1.03)], shade(c, .85)); s.line([(.05, .92), (.07, 1.03), (.14, 1.03)], shade(c, .6))
    s.line([(.03, 1.50), (.035, 1.38)], 'f0e6c8')
    s.both('box', 0, .56, .3, .84, '36506e'); s.both('line', [(.0, .60), (.3, .60)], '22344a'); s.both('box', 0, .0, .3, .34, 'e6e1d4'); s.both('box', 0, .29, .3, .315, 'b23b2e'); shoe_paint(s, 'b23b2e', 'ece6d8', .09)
def p_boss(s, w):
    c = '8b8a6c'; s.both('poly', [(0, 1.62), (.92, 1.62), (.92, 0), (0, 0)], c); s.folds(c, .80)
    s.poly([(0, 1.26), (.05, 1.50), (0, 1.56)], 'd9d5c8'); s.poly([(0, 1.26), (.05, 1.50), (.085, 1.45), (.03, 1.28)], shade(c, 1.15)); d = shade(c, .62)
    s.line([(0, 1.26), (0, .80)], d, twin=False, w=2)
    for y in (1.20, 1.10, 1.00, .90): s.dot(.012, y, .006, '3a3828')
    s.box(.055, 1.20, .135, 1.31, shade(c, .92)); s.line([(.055, 1.285), (.135, 1.285)], d); s.line([(.055, 1.20), (.135, 1.20), (.135, 1.31), (.055, 1.31), (.055, 1.20)], d); s.box(.105, 1.27, .112, 1.335, '20447a', twin=False)
    s.box(.06, .86, .16, 1.00, shade(c, .92)); s.line([(.06, .86), (.16, .86), (.16, 1.00), (.06, 1.00), (.06, .86)], d)
    s.both('box', WRIST - .05, 1.3, WRIST, 1.6, shade(c, .78)); slacks(s, '5b5848', False, .80)
    s.both('box', 0, .0, .3, .40, '23282a'); s.both('box', 0, .375, .3, .40, '3b4244'); s.both('box', 0, .0, .3, .06, '4c3520'); s.both('box', 0, 0, .3, .02, '15120f')
    for x, y in ((.07, .10), (.11, .13), (.09, .20), (.06, .07)): s.dot(x, y, .012, '4c3520', twin=True)
def p_staff(s, w):
    c = '1f5a63'; suit_paint(s, c, 'e6e4dc', open_=1.20, buttons='c9a24a'); s.both('box', WRIST - .06, 1.3, WRIST - .035, 1.6, 'c9a24a'); s.box(.095, 1.33, .150, 1.348, 'e0dccb', twin=False)
    s.line([(0, 1.20), (.066, 1.50)], 'c9a24a'); slacks(s, '17191d', y=.92); shoe_paint(s, '0d0c0c', '060606')
def p_keeper(s, w):
    c = '2a2230'; suit_paint(s, c, 'e6e4dc', open_=1.12); s.poly([(0, 1.12), (.052, 1.42), (.0, 1.36)], '8a7a4c'); s.dot(.098, 1.40, .012, 'd2ac4e'); slacks(s, '3c3942', y=.60)
    for x in (.05, .07, .11, .13): s.both('line', [(x, .82), (x, .08)], '2c2a32')
    shoe_paint(s, '0d0c0c', '060606')
def p_officer(s, w):
    c = '7f9bb8'; s.both('poly', [(0, 1.62), (.92, 1.62), (.92, 0), (0, 0)], c); s.folds(c, .82); v = '1b2233'
    s.both('poly', [(0, .92), (.24, .92), (.225, 1.20), (.17, 1.34), (.155, 1.48), (.06, 1.50), (0, 1.40)], v); s.line([(0, .92), (0, 1.42)], '0c0f18', twin=False, w=2)
    s.box(.05, 1.22, .13, 1.32, '262f45'); s.box(.05, 1.02, .15, 1.13, '262f45'); s.line([(.05, 1.30), (.13, 1.30)], '0c0f18'); s.box(.055, 1.335, .13, 1.36, 'cfd2cc', twin=False); s.box(.03, 1.29, .20, 1.345, 'd4d6cf', side=1)
    s.both('box', .24, 1.52, .29, 1.36, shade(c, .8)); s.dot(.33, 1.47, .02, 'c8a94a', twin=True); slacks(s, '202940'); shoe_paint(s, '0c0c0d', '050505')
def p_kacho(s, w):
    suit_paint(s, '666a70', 'eceeee', open_=1.16); slacks(s, '5e6268'); shoe_paint(s, '0c0b0b', '050505'); s.box(.10, 1.335, .145, 1.35, 'eceeee', twin=False)
    s.box(.106, 1.335, .111, 1.375, '1d1d20', twin=False); s.box(.120, 1.335, .125, 1.372, '8c1f1f', twin=False)
def p_bucho(s, w):
    c = 'e2d7bd'; s.both('poly', [(0, 1.62), (.92, 1.62), (.92, 0), (0, 0)], c); s.folds(c, .86); s.poly([(0, 1.44), (.05, 1.53), (.09, 1.46), (.05, 1.40)], 'f1e8d2'); s.line([(0, 1.44), (.05, 1.40), (.09, 1.46)], shade(c, .7))
    for x in (.02, .05, .08, .11, .14, .17, .20): s.both('line', [(x, 1.44), (x, .9)], 'cfa98e')
    s.both('poly', [(.075, 1.50), (.10, 1.50), (.105, .95), (.085, .95)], '6b2f22'); s.both('box', .42, 1.3, .475, 1.6, shade(c, .84)); s.line([(0, 1.40), (0, .94)], shade(c, .8), twin=False)
    s.poly([(.18, 1.36), (.215, 1.36), (.21, 1.27), (.18, 1.28)], shade(c, .82)); slacks(s, '5a4130', True, .965); s.both('box', 0, .945, .3, .975, '1f140e'); s.box(0, .942, .018, .978, 'c9a24a'); shoe_paint(s, '3a2114', '120b07')
def p_clerk(s, w):
    c = 'ece6ea'; s.both('poly', [(0, 1.62), (.92, 1.62), (.92, 0), (0, 0)], c); s.folds(c, .88); s.line([(0, 1.45), (0, .95)], shade(c, .78), twin=False); s.poly([(0, 1.46), (.045, 1.53), (0, 1.56)], 'c99a80')
    s.poly([(0, 1.46), (.045, 1.53), (.08, 1.49), (.05, 1.43)], 'f7f2f4'); s.line([(0, 1.46), (.05, 1.43), (.08, 1.49)], shade(c, .72)); s.line([(.05, 1.49), (.012, 1.22)], '2c4f9c'); s.both('box', WRIST - .05, 1.3, WRIST, 1.6, shade(c, .85))
    k = '7a2f45'; s.both('box', 0, .48, .4, .98, k); s.both('line', [(.0, .955), (.4, .955)], shade(k, .6)); s.line([(0, .60), (0, .48)], shade(k, .5), side=1, twin=False); shoe_paint(s, '1c1719', '0b0909', .06)
def p_stranger(s, w):
    c = '6a6446'; s.both('poly', [(0, 1.72), (.92, 1.72), (.92, 0), (0, 0)], c); s.folds(c, .72); d = shade(c, .55)
    s.poly([(0, 1.30), (.045, 1.52), (0, 1.56)], '54303a'); s.line([(0, 1.30), (.045, 1.52)], d, w=2); s.line([(0, 1.30), (0, .55)], d, twin=False, w=2)
    s.box(.05, .80, .17, .95, shade(c, .86)); s.line([(.05, .80), (.17, .80), (.17, .95), (.05, .95), (.05, .80)], d); s.both('box', WRIST - .06, 1.3, WRIST, 1.6, shade(c, .7))
    r = np.random.default_rng(5)
    for _ in range(26): s.dot(r.uniform(-.2, .2), .56 + r.exponential(.16), r.uniform(.006, .022), '4a3522', int(r.integers(2)))
    s.box(.60, 1.40, .66, 1.48, '7b7455', twin=False); slacks(s, '3a3a38', False, .60); s.both('box', 0, 0, .3, .36, '2f3b2c'); s.both('box', 0, .33, .3, .36, '43523e'); s.both('box', 0, 0, .3, .09, '4a3522'); s.both('box', 0, 0, .3, .02, '1b140d')

# ---------------------------------------------------------------- 사람들
TUFT = [((-.010, .105, -.070), (-.030, .160, -.105), .016, .002), ((.006, .100, -.078), (.000, .150, -.125), .014, .002)]
SKIN = 'b98a6e'
HERO = dict(head=dict(jaw=.045, nose=.110, neck=.050, long=1.02), fine=1.25,
    hair=dict(thick=.011, line=[.060, .058, .050, .040, .020, -.022, .012, .018, -.055, -.080], locks=TUFT + [((.02, .085, .060), (-.045, .040, .092), .020, .005), ((.03, .085, .055), (.055, .038, .078), .018, .005), ((-.01, .09, .05), (-.070, .045, .060), .020, .005), ((0, .09, .06), (.012, .046, .098), .015, .004)]),
    face=dict(skin=SKIN, eye=.95, open=5.5, lid=2, bags=.76, brow=dict(c='1a1412', **{'in': (12, 20), 'mid': (30, 24), 'out': (50, 14)}, w=6), corner=-2, mouth=20, beard=(158, 122, 100)))

PEOPLE = {
    # 주인공. 큰 양복 속의 마른 몸, 뒤통수에 솟은 머리. 아들도 같은 데가 솟았다.
    'husband': dict(HERO, top=dict(grow=.026, pad=.012, hem=.80, flare=.022, arm=(.074, .062, .056)), legs=dict(r=(.090, .074, .072)), tie='5b2530', paint=p_husband, parts=[tie]),
    'father': dict(HERO, top=dict(grow=.026, hem=.84, arm=(.078, .066, .058), puff=.012, flare=0., add=[lambda p: ring(p, (0, 1.515, -.030), .075, .020, 1.05, .35)]), legs=dict(r=(.090, .070, .066)), paint=p_father, parts=[]),
    # 아내. 단발과 긴 치마, 엇멘 빨간 가방
    'mother': dict(LIMBS=dict(leg=.93, arm=.93, wide=.88, head=1.0), head=dict(wide=.97, jaw=.040, nose=.100, nosew=.010, neck=.040, cheek=.003), fine=1.8, slim=1.,
        top=dict(grow=.020, hem=.82, arm=(.066, .062, .058), puff=.014, flare=-.004), skirt=dict(low=.20, wide=.265), boots=None, paint=p_mother,
        hair=dict(low=1, thick=.017, line=[.040, .040, .036, .012, -.080, -.096, -.098, -.098, -.098, -.098], blobs=[((.066, -.050, -.012), (.030, .055, .062), 1), ((0, -.045, -.070), (.070, .055, .036))], cuts=[((0, -.045, .085), (.052, .078, .070))]),
        face=dict(skin='c99a80', eye=1.12, open=7, iris=7, tilt=1, lid=2, blush=(205, 142, 120), lip='a8564c', mouth=17, corner=1, socket=.90, brow=dict(c='3a2620', **{'in': (14, 22), 'mid': (32, 26), 'out': (48, 19)}, w=4)),
        parts=[lambda w: bare(w, .05, (.05, .046, .034), .5), lambda w: box('b0382c', (-.215, .86, .05), (.030, .055, .075), on('pelvis'), .010, .014)]),
    # 아들. 큰 머리와 아빠를 닮은 솟은 머리, 노란 점퍼의 접힌 모자, 빨간 신
    'child': dict(LIMBS=dict(leg=.80, arm=.80, wide=.84, torso=.92), head=dict(kid=1., wide=1.04, long=.95, jaw=.040, cheek=.006, nose=.100, nosew=.010, neck=.036, ear=1.12), fine=1.9, slim=1.,
        top=dict(grow=.036, hem=.84, arm=(.080, .074, .066), puff=.016, flare=0., add=[lambda p: egg(p, (0, 1.485, -.120), (.105, .075, .060)), lambda p: ring(p, (0, 1.505, -.035), .078, .024, 1.05, .45)]),
        legs=dict(r=(.100, .094, .094), low=.545), paint=p_child,
        hair=dict(thick=.015, line=[.030, .032, .034, .026, .004, -.030, -.012, -.010, -.060, -.075], locks=TUFT),
        face=dict(skin='cf9f83', eye=1.25, open=8, iris=8, lid=2, socket=.94, blush=(219, 142, 112), mouth=15, corner=2, brow=dict(c='2a1c17', **{'in': (16, 26), 'mid': (32, 30), 'out': (46, 25)}, w=4), more=[lambda poly, line, dark: poly([(24, -24), (42, -26), (42, -33), (24, -31)], 'e8dcc0', False)]),
        parts=[lambda w: bare(w, .05, (.07, .058, .046), .60)]),
    # 사장. 작업복에 넥타이, 목에 수건, 흙 묻은 장화. 모르는 사람은 정원사인 줄 안다.
    'boss': dict(LIMBS=dict(leg=.82, arm=1.0, wide=.96, torso=.97), head=dict(wide=1.05, long=1.0, jaw=.050, ear=1.45, nose=.114, nosew=.017, neck=.048), fine=1.7,
        top=dict(grow=.024, belly=.035, hem=.79, flare=.016, arm=(.074, .064, .058), puff=.006), legs=dict(r=(.090, .072, .070), low=.30), boots=dict(top=.40, r=.074), tie='54382c', paint=p_boss,
        hair=dict(thick=.006, line=[.30, .30, .30, .30, .012, -.020, .020, .026, -.02, -.055], cuts=[((0, .105, .0), (.075, .062, .120))]),
        face=dict(skin='bd8c6c', old=1., eye=.82, open=4.5, lid=2, bags=.80, tilt=-3, corner=4, mouth=24, nose=(196, 128, 98), brow=dict(c='c9c4b8', **{'in': (14, 21), 'mid': (34, 27), 'out': (54, 13)}, w=7), more=[lambda poly, line, dark: poly([(46, 34), (54, 36), (55, 29), (48, 28)], dark(.80), False)]),
        parts=[lambda w: tie(w, 1.10), lambda w: make('c_e4e2d8', lambda p: np.minimum(ring(p, (0, 1.500, -.026), .082, .021, 1.05, .30), rod(mirror(p), (.062, 1.47, .06), (.070, 1.22, .165), .020, .026)), (-.14, 1.17, -.16), (.14, 1.57, .23), .0115, .35)]),
    # 직원. 길고 가는 목, 빗어 붙인 머리, 짧은 청록 윗도리
    'staff': dict(LIMBS=dict(leg=1.07, arm=1.03, wide=.90, neck=.030), head=dict(wide=.92, long=1.06, jaw=.040, nose=.112, nosew=.011, neck=.040, ear=1.15), fine=1.8,
        top=dict(grow=.012, hem=.90, flare=.004, arm=(.060, .050, .044)), legs=dict(r=(.074, .056, .050)), tie='c9a24a', paint=p_staff,
        hair=dict(thick=.007, line=[.074, .070, .056, .040, .018, -.030, .012, .020, -.050, -.070], blobs=[((-.026, .100, .040), (.050, .022, .052))]),
        face=dict(skin='c89c82', eye=1.0, open=7.5, iris=5, lid=1, corner=3, mouth=22, socket=.90, brow=dict(c='1b1412', **{'in': (12, 28), 'mid': (30, 33), 'out': (46, 27)}, w=4)),
        parts=[lambda w: make('c_c9a24a', lambda p: join(egg(mirror(p), (.030, 1.478, .070), (.026, .019, .012)), ball(p, (0, 1.478, .072), .012), .004), (-.08, 1.43, .03), (.08, 1.52, .11), .006, .5, on('spine_03'))]),
    # 지배인. 콧수염과 가운데 가르마, 연미복 비슷한 긴 윗도리
    'keeper': dict(LIMBS=dict(leg=.96, arm=.96, wide=1.0), head=dict(wide=1.0, long=1.02, jaw=.048, jowl=.004, nose=.112, nosew=.014, neck=.054), fine=1.8,
        top=dict(grow=.020, belly=.045, hem=.66, flare=.024, arm=(.070, .058, .050)), legs=dict(r=(.080, .064, .058)), tie='8b2436', paint=p_keeper,
        hair=dict(thick=.007, line=[.078, .066, .052, .040, .018, -.030, .012, .020, -.050, -.070], blobs=[((.034, .096, .034), (.036, .020, .050), 1)], cuts=[((0, .130, .040), (.006, .030, .060))]),
        face=dict(skin='c0917a', old=.7, eye=.9, open=5, lid=2, tilt=-1, mouth=18, corner=-1, bags=.84, brow=dict(c='2a2422', **{'in': (12, 25), 'mid': (30, 29), 'out': (48, 24)}, w=5), more=[lambda poly, line, dark: poly([(0, -52), (24, -60), (31, -56), (27, -65), (0, -62)], '241d1b')]),
        parts=[lambda w: tie(w, 1.16)]),
    # 경찰 둘. 하나는 드럼통, 하나는 장대
    'officer': dict(LIMBS=dict(leg=.90, arm=.95, wide=1.10), head=dict(wide=1.10, long=.96, jaw=.056, cheek=.006, jowl=.010, nose=.110, nosew=.017, neck=.064), fine=1.7,
        top=dict(grow=.034, belly=.055, hem=.86, flare=0., arm=(.076, .062, .046), cuff=.60), legs=dict(r=(.098, .076, .066), belly=.03), paint=p_officer,
        hair=dict(thick=.005, line=[.09, .09, .07, .040, .018, -.020, .012, .020, -.045, -.060]),
        face=dict(skin='b57f62', old=.4, eye=.85, open=5, beard=(142, 104, 84), corner=-3, mouth=26, blush=(196, 122, 96), brow=dict(c='17120f', **{'in': (8, 17), 'mid': (28, 21), 'out': (52, 16)}, w=8)),
        parts=[lambda w: cap('1d2740'), lambda w: make('c_0b0c10', lambda p: np.minimum(np.maximum(np.abs(torso(p, .042, .055)) - .010, np.abs(p[:, 1] - .955) - .026), np.minimum(slab(p, (-.225, .91, .03), (.022, .055, .035)), slab(p, (.225, .92, .02), (.020, .045, .030)))), (-.28, .82, -.22), (.28, 1.0, .25), .013, .4, on('pelvis')), lambda w: box('0b0c10', (.150, 1.37, .118), (.018, .038, .014), 'spine_03')]),
    'partner': dict(LIMBS=dict(leg=1.08, arm=1.08, wide=.88, neck=.020), head=dict(wide=.90, long=1.08, jaw=.038, chin=-.003, nose=.120, nosew=.011, neck=.038, ear=1.30), fine=1.8,
        top=dict(grow=.022, hem=.88, flare=0., arm=(.064, .050, .040), cuff=.60), legs=dict(r=(.074, .056, .052)), paint=p_officer,
        hair=dict(thick=.007, line=[.07, .07, .06, .040, .018, -.020, .012, .020, -.050, -.070]),
        face=dict(skin='c99c80', eye=1.05, open=7, iris=5.5, lid=1, mouth=16, corner=-1, socket=.90, brow=dict(c='2b201b', **{'in': (14, 27), 'mid': (30, 30), 'out': (46, 22)}, w=4)),
        parts=[lambda w: cap('1d2740'), lambda w: make('c_0b0c10', lambda p: np.minimum(np.maximum(np.abs(torso(p, .026)) - .010, np.abs(p[:, 1] - .965) - .022), slab(p, (-.205, .92, .02), (.020, .050, .030))), (-.26, .84, -.2), (.26, 1.0, .2), .013, .4, on('pelvis'))]),
    # 과장. 자로 그은 가르마와 네모 안경, 볼과 손등의 고양이 발톱 자국
    'kacho': dict(LIMBS=dict(leg=1.04, arm=1.0, wide=.92), head=dict(wide=.93, long=1.05, jaw=.043, nose=.108, nosew=.011, neck=.043), fine=1.7,
        top=dict(grow=.012, hem=.80, flare=.004, pad=.006, arm=(.060, .050, .044)), legs=dict(r=(.074, .056, .050)), tie='1f4a38', paint=p_kacho,
        hair=dict(thick=.010, line=[.062, .060, .050, .042, .020, -.030, .012, .018, -.052, -.072], blobs=[((-.030, .090, .046), (.052, .028, .050)), ((.052, .078, .036), (.028, .030, .050))], cuts=[]),
        face=dict(skin='c7a48e', eye=.85, open=4, iris=4.5, lid=1, glint=0, corner=2, mouth=20, gaunt=1, socket=.88, brow=dict(c='1c1716', **{'in': (14, 24), 'mid': (32, 25), 'out': (50, 23)}, w=3), more=[lambda poly, line, dark: [line([(40 + i * 5, -26), (34 + i * 5, -48)], '9a4a3c', False) for i in range(3)]]),
        parts=[tie, lambda w: glasses('20242a', .93)]),
    # 부장. 배와 멜빵, 걷은 소매, 옆머리로 덮은 정수리
    'bucho': dict(LIMBS=dict(leg=.88, arm=.92, wide=1.06), head=dict(wide=1.12, long=.97, jaw=.056, cheek=.010, jowl=.022, nose=.112, nosew=.018, neck=.066, ear=1.1), fine=1.7,
        top=dict(grow=.020, belly=.105, hem=.93, flare=0., arm=(.078, .066, .050), cuff=.475), legs=dict(r=(.096, .074, .064), belly=.085, hip=.020), tie='9a3b1e', paint=p_bucho,
        hair=dict(thick=.006, line=[.30, .30, .30, .30, .012, -.028, .014, .022, -.045, -.062], locks=[((.078, .060, .0), (-.045, .125, .020), .010, .006), ((.078, .065, -.03), (-.050, .122, -.02), .010, .006), ((.076, .06, .03), (-.03, .118, .05), .008, .005)]),
        face=dict(skin='c98468', old=.6, eye=.8, open=5, mouth=24, corner=3, bags=.80, blush=(210, 112, 86), nose=(214, 120, 92), brow=dict(c='2a211d', **{'in': (12, 22), 'mid': (32, 29), 'out': (52, 20)}, w=8), more=[lambda poly, line, dark: poly([(0, -50), (20, -54), (24, -62), (0, -60)], '3a2c26')]),
        parts=[lambda w: tie(w, 1.16), lambda w: make('skin', lambda p: np.maximum(np.maximum(sleeve(p, .05, .042, .030, WRIST), .46 - mirror(p)[:, 0]), mirror(p)[:, 0] - WRIST + .04), (-.74, 1.36, -.14), (.74, 1.52, .01), .013, .3)]),
    # 동료. 높이 묶은 머리, 목에 건 사원증, 좁은 치마
    'clerk': dict(LIMBS=dict(leg=.96, arm=.92, wide=.86), head=dict(wide=.96, jaw=.039, nose=.100, nosew=.010, neck=.038), fine=1.8, slim=1.,
        top=dict(grow=.014, hem=.92, flare=0., arm=(.060, .056, .046), puff=.010), skirt=dict(low=.50, wide=.170, pleat=0.), paint=p_clerk,
        hair=dict(thick=.010, line=[.058, .050, .034, .010, -.010, -.034, .008, .012, -.050, -.066], blobs=[((0, .105, -.105), (.034, .034, .034))], locks=[((0, .10, -.12), (.03, -.05, -.165), .030, .006), ((.045, .070, .062), (.072, -.050, .040), .012, .003, 1)]),
        face=dict(skin='cc9e86', eye=1.10, open=7, iris=6.5, lid=2, tilt=3, lip='b0525a', mouth=16, corner=-1, socket=.92, blush=(212, 146, 126), brow=dict(c='3b241c', **{'in': (14, 21), 'mid': (32, 27), 'out': (48, 24)}, w=4)),
        parts=[lambda w: bare(w, .05, (.064, .046, .033), .72), lambda w: box('e8ecf0', (0, 1.185, .128), (.028, .038, .003), 'spine_02', .002, .006)]),
    # 블로그 주인. 엉킨 머리와 수염, 무릎까지 오는 흙투성이 비옷, 장화
    'stranger': dict(LIMBS=dict(leg=.95, arm=1.04, wide=.98), head=dict(wide=.98, long=1.05, jaw=.044, nose=.120, nosew=.014, neck=.046), fine=1.4,
        top=dict(grow=.040, hem=.54, flare=.050, arm=(.084, .076, .070), stiff=.45, keep=.32, add=[lambda p: egg(p, (0, 1.475, -.135), (.125, .095, .070)), lambda p: ring(p, (0, 1.505, -.035), .084, .028, 1.05, .45)]), legs=dict(r=(.090, .070, .066), low=.28), boots=dict(top=.36, r=.074), paint=p_stranger,
        hair=dict(low=1, thick=.022, line=[.052, .044, .040, .030, .000, -.050, -.050, -.050, -.080, -.095], locks=[((.05, .09, .03), (.115, .095, .055), .022, .002), ((-.04, .10, .0), (-.105, .140, -.01), .024, .002), ((.0, .11, -.03), (.03, .170, -.05), .024, .002), ((.03, .08, .06), (.020, .025, .108), .018, .003), ((-.03, .08, .06), (-.045, .020, .094), .018, .003), ((.07, .02, -.03), (.120, -.055, -.03), .024, .003, 1), ((.03, -.02, -.09), (.05, -.110, -.125), .026, .004, 1)]),
        face=dict(skin='a97a5e', old=.9, gaunt=1, eye=1.0, open=6.5, iris=4.5, lid=2, bags=.62, socket=.70, mouth=20, corner=-3, white='cfc0a8', brow=dict(c='2a231e', **{'in': (10, 22), 'mid': (30, 25), 'out': (52, 12)}, w=8)),
        parts=[lambda w: make('hair', lambda p: np.maximum(np.minimum(join(egg(p, tuple(HEAD + V(0, -.098, .056)), (.050, .036, .040)), rod(p, HEAD + V(0, -.10, .062), HEAD + V(.004, -.165, .070), .030, .006), .01), np.minimum(rod(mirror(p) , V(.058, HEAD[1] - .030, HEAD[2] + .020), V(.034, HEAD[1] - .092, HEAD[2] + .056), .017, .020), rod(mirror(p), V(.003, HEAD[1] - .053, HEAD[2] + .094), V(.030, HEAD[1] - .070, HEAD[2] + .076), .008, .007))), -egg(p, tuple(HEAD + V(0, -.069, .100)), (.018, .007, .030))), (-.10, 1.48, -.02), (.10, 1.69, .14), .0075, .45, on('Head'))]),
}

# ---------------------------------------------------------------- 팔다리 길이
def limbs(who):
    """뼈마다 (새 자리, 늘임). 회전은 그대로 두므로 동작을 그대로 쓴다."""
    k = who.get('LIMBS', {}); leg, arm, wide, trunk, neck = (k.get(n, d) for n, d in (('leg', 1.), ('arm', 1.), ('wide', 1.), ('torso', 1.), ('neck', 0.)))
    up = {j: i for i in range(len(M.doc['nodes'])) for j in M.doc['nodes'][i].get('children', [])}
    node = {n: j for n, j in zip(names, M.skin['joints'])}
    new, size = {}, {}
    drop = lambda y: FOOT[1] + (y - FOOT[1]) * leg
    for n in names:
        b = n[:-2] if n[-2:] in ('_l', '_r') else n; o = J[n]; s = V(1, 1, 1)
        parent = M.doc['nodes'][up[node[n]]].get('name') if node[n] in up else None
        if b == 'root': new[n] = o.copy()
        elif b == 'pelvis': new[n] = V(o[0], drop(HIP[1]) + o[1] - HIP[1], o[2]); s = V(wide ** .5, 1, 1)
        elif b in ('foot', 'ball', 'ball_leaf'): new[n] = V(new['thigh' + n[-2:]][0], o[1], o[2])
        else:
            step_ = o - J[parent]
            if b in ('thigh',): step_ = step_ * V(wide ** .5, 1, 1)
            elif b == 'calf': step_ = step_ * V(1, leg, 1)
            elif b.startswith('spine') or b == 'neck_01': step_ = step_ * V(1, trunk, 1)
            elif b == 'Head': step_ = step_ + V(0, neck, 0)
            elif b == 'upperarm': step_ = step_ * V(wide, 1, 1)
            elif b in ('lowerarm', 'hand'): step_ = step_ * V(arm, 1, 1)
            new[n] = new[parent] + step_
        if b in ('thigh', 'calf'): s = V(1, leg, 1)
        if b.startswith('spine') or b == 'clavicle': s = V(wide, trunk, 1)
        if b == 'neck_01': s = V(1, 1 + neck / .08, 1)
        if b in ('upperarm', 'lowerarm'): s = V(arm, 1, 1)
        size[n] = s
    return new, size

def warp(parts, new, size):
    out = []
    for tag, v, n, t, w, a, b in parts:
        at = np.zeros_like(v)
        for name in names:
            k = w[:, ID[name]]; i = k > 0
            if i.any(): at[i] += k[i, None] * (new[name] + (v[i] - J[name]) * size[name])
        out.append((tag, at.astype(np.float32), n, t, w, v, n[:, 2]))
    return out

def build(name):
    who = PEOPLE[name]; s = Sheet('808080'); who['paint'](s, who); s.grain(seed=len(name)); face(s, who)
    s.im.save(M.OUT / f'{name}.png')
    who.setdefault('head', {})
    parts = head(who) + hair(who) + hands(who) + top(who) + (bottom(who) if 'legs' in who else []) + (skirt(who) if 'skirt' in who else []) + shoes(who)
    for f in who['parts']: parts += f(who)
    new, size = limbs(who)
    M.export(name, warp(parts, new, size), new, who['face']['skin'], who.get('hairc'))

if __name__ == '__main__':
    for name in sys.argv[1:] or PEOPLE: build(name)
