"""마을 두 구역이 함께 쓰는 거리 소품을 만든다. python3 tools/mesh/make_street.py [이름 ...]

결과는 game/assets/props/street/<이름>.glb 와 멀리서 쓰는 <이름>_far.glb, 크기표 street.json 이다.
회사 이름과 로고는 넣지 않는다. 치수는 일본에서 흔한 규격으로 잡은 값이며 특정 사진을 잰 것이 아니다.
"""
import json, math, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
from props_lib import font
from street_lib import Street, paint, sticker, supersample, noise

OUT = Path(__file__).resolve().parents[2] / 'game/assets/props/street'
PROPS = {}


def prop(name, note, far=True):
    def keep(fn):
        PROPS[name] = (fn, note, far); return fn
    return keep


# ---------------------------------------------------------------- 실외기

def fan_disc(size=384, grille=False, seed=0):
    k = 2; n = size * k
    y, x = np.mgrid[0:n, 0:n]; x = (x + .5) / n * 2 - 1; y = (y + .5) / n * 2 - 1
    r = np.hypot(x, y); a = np.arctan2(y, x)
    sweep = (a + 1.5 * r + seed) % (2 * math.pi / 3) / (2 * math.pi / 3)
    blade = np.clip((sweep - .05) * 40, 0, 1) * np.clip((.74 - sweep) * 40, 0, 1) * (r < .93)
    c = 17 + blade * (44 + 38 * (1 - sweep) + 14 * r) + 10 * (r > .95)
    c = np.where(r < .27, 52 + 34 * np.clip(1 - r / .27, 0, 1) - 24 * (r > .245), c)
    c = c * (1 - .42 * np.clip(-y * .9 + .1, 0, 1))
    img = np.stack([c, c * 1.03, c * 1.03], -1)
    if grille:
        wire = np.zeros_like(r)
        for q in np.linspace(.16, .97, 13): wire = np.maximum(wire, np.clip(1.5 - np.abs(r - q) * n / 6, 0, 1))
        for q in range(6):
            t = q * math.pi / 3 + .52; d = np.abs(x * math.sin(t) - y * math.cos(t))
            wire = np.maximum(wire, np.clip(1.5 - d * n / 8, 0, 1) * (x * math.cos(t) + y * math.sin(t) > .1) * (r < .97))
        img = img * (1 - .85 * wire[..., None]) + np.array([158, 156, 146]) * .85 * wire[..., None]
    return Image.fromarray(img.clip(0, 255).astype(np.uint8)).resize((size, size), Image.LANCZOS)


def fins(size=128):
    a = np.zeros((size, size, 3)) + 62
    a[:, ::3] = 118; a[::16] = 40
    return Image.fromarray((a * (.8 + .3 * noise(size, size, 30, np.random.default_rng(4)))[..., None]).clip(0, 255).astype(np.uint8))


def holed(p, mat, x0, x1, z0, z1, y, cx, cz, R, n=48):
    """원을 뚫은 앞판."""
    V, UV = [], []
    for i in range(n + 1):
        a = 2 * math.pi * i / n; c, s = math.cos(a), math.sin(a)
        lim = [((x1 - cx) if c > 0 else (x0 - cx)) / c if abs(c) > 1e-9 else 9, ((z1 - cz) if s > 0 else (z0 - cz)) / s if abs(s) > 1e-9 else 9]
        for t in (R, min(lim)): V.append((cx + c * t, y, cz + s * t))
    # 네모 모서리가 비지 않게 가장 가까운 바깥 점을 모서리로 옮긴다.
    for q in [(x0, z0), (x1, z0), (x0, z1), (x1, z1)]:
        i = min(range(1, 2 * n + 2, 2), key=lambda j: math.hypot(V[j][0] - q[0], V[j][2] - q[1]))
        V[i] = (q[0], y, q[1])
        if i in (1, 2 * n + 1): V[1] = V[2 * n + 1] = V[i]
    for v in V: UV.append(((v[0] - x0) / (x1 - x0), 1 - (v[2] - z0) / (z1 - z0)))
    F = []
    for i in range(n):
        a = 2 * i; F += [a, a + 1, a + 3, a, a + 3, a + 2]
    p.add(mat, V, F, UV, smooth=True)


def ac_feet(p, w, d):
    for s in (-1, 1):
        x = s * w * .34
        p.box('dark', x - .022, x + .022, -d - .03, .02, 0, .012)
        p.box('dark', x - .022, x - .018, -d - .03, .02, .012, .03)
    return .012


def ac_common(p, tone, seed, rust):
    p.mat('body_paint', '#ffffff', .55, tex=paint(tone, seed, rust=rust, streak=.34, dirt=.5))
    p.mat('lid_paint', '#ffffff', .6, tex=paint(tone, seed + 1, rust=rust * .8, streak=.1, dirt=.1, fade=.1))
    p.mat('dark', '#4c4d4a', .7); p.mat('black', '#141617', .8)
    p.mat('fins', '#ffffff', .75, tex=fins())


def ac_sides(p, w, d, h, b, far):
    """뚜껑, 이음선, 옆 손잡이와 배관 덮개."""
    p.rbox('body_paint', -w / 2, w / 2, -d, 0, b, b + h - .012, r=.012, seg=1 if far else 2, skip=('-y', '+z'), mats={'+y': 'fins', '-x': 'body_paint'})
    p.rbox('lid_paint', -w / 2 - .006, w / 2 + .006, -d - .008, .006, b + h - .03, b + h, r=.010, seg=1 if far else 2)
    if far: return
    p.box('black', w / 2 - .19, w / 2 - .187, -d - .0012, -d, b + .01, b + h - .03)
    for x, z in ((-w / 2 + .022, b + .03), (w / 2 - .022, b + .03), (-w / 2 + .022, b + h - .05), (w / 2 - .022, b + h - .05)):
        with p.at(x, -d, z, pitch=90): p.lathe('dark', [(.005, 0), (.005, .003), (.0025, .0042)], n=8, cap0=False)
    # 왼쪽 옆 흡입 살
    for i in range(9):
        z = b + .10 + i * .045
        p.box('black', -w / 2 - .0015, -w / 2, -d * .80, -d * .22, z, z + .017)
        p.bar('lid_paint', (-w / 2 - .003, -d * .80, z + .019), (-w / 2 - .003, -d * .22, z + .019), .009, .005)


def ac_pipes(p, w, d, b, far):
    """오른쪽 아래의 배관 덮개와 보온재를 감은 관 두 줄."""
    x = w / 2
    p.rbox('lid_paint', x - .002, x + .045, -d * .78, -d * .26, b + .07, b + .25, r=.012, seg=1 if far else 2)
    for y, r in ((-d * .62, .019), (-d * .40, .015)):
        p.path('wrap', [(x + .024, y, b + .10), (x + .024, y, .030), (x + .06, -.02, .028), (x + .06, .06, .028)], r, n=6 if far else 10)


@prop('ac_round', '둥근 철망 실외기. 폭 0.80 m. 바닥에 놓을 때는 ac_blocks 위에 7.5 cm 올린다')
def _(p, far):
    w, d, h = .80, .29, .56; ac_common(p, '#c6c3b7', 3, .16); b = ac_feet(p, w, d)
    p.mat('wrap', '#ffffff', .9, tex=paint('#c9c4b2', 9, 128, streak=.4, dirt=.5))
    p.mat('fan', '#ffffff', .7, tex=fan_disc(grille=far))
    ac_sides(p, w, d, h, b, far); ac_pipes(p, w, d, b, far)
    cx, cz, R = -w / 2 + .295, b + .262, .235; n = 24 if far else 48
    holed(p, 'body_paint', -w / 2 + .010, w / 2 - .010, b + .008, b + h - .02, -d, cx, cz, R, n)
    deep = .012 if far else .062
    with p.at(cx, -d, cz, pitch=90):
        p.lathe('lid_paint', [(R + .014, 0), (R + .011, .009), (R, .012), (R - .008, 0)], n=n, cap0=False, cap1=False)
        p.lathe('black', [(R - .008, 0), (R - .006, -deep)][::-1], n=n, cap0=False, cap1=False)
    # 안쪽 벽은 안을 보게 뒤집는다.
    P, F, UV, k = p.parts['black']; F[-1] = F[-1][:, ::-1]
    V = [(cx, -d + deep, cz)] + [(cx + R * math.cos(a), -d + deep, cz + R * math.sin(a)) for a in np.linspace(0, 2 * math.pi, n + 1)]
    p.add('fan', V, sum(([0, i + 1, i + 2] for i in range(n)), []), [(.5, .5)] + [(.5 + .5 * (v[0] - cx) / R, .5 - .5 * (v[2] - cz) / R) for v in V[1:]])
    if not far:
        p.mat('wire', '#b9b6aa', .5, .2)
        for i, r in enumerate(np.linspace(.040, R + .004, 12)):
            bow = .016 * (1 - (r / R) ** 2)
            p.ring('wire', (cx, -d - .008 - bow, cz), r, .0014, n=40, m=3)
        for i in range(6):
            a = i * math.pi / 3 + .52; c, s = math.cos(a), math.sin(a)
            p.path('wire', [(cx + c * r, -d - .006 - .016 * (1 - (r / R) ** 2), cz + s * r) for r in (.03, .10, .17, R + .008)], .0022, n=4)
        with p.at(cx, -d - .020, cz, pitch=90): p.lathe('lid_paint', [(.040, 0), (.038, .007), (.028, .010)], n=20)
        p.mat('label', '#ffffff', .5, tex=sticker(96, 128, 5)); p.plate('label', w / 2 - .095, -d - .001, b + .36, .075, .10)
        for i in range(7): p.box('black', w / 2 - .155, w / 2 - .035, -d - .001, -d, b + .10 + i * .021, b + .109 + i * .021)


@prop('ac_slat', '가로살 실외기. 누렇게 바랜 옛것. 폭 0.78 m')
def _(p, far):
    w, d, h = .78, .28, .54; ac_common(p, '#beb493', 21, .55); b = ac_feet(p, w, d)
    p.mat('wrap', '#ffffff', .9, tex=paint('#b9ad93', 29, 128, streak=.5, dirt=.6))
    ac_sides(p, w, d, h, b, far); ac_pipes(p, w, d, b, far)
    x0, x1, z0, z1 = -w / 2 + .035, w / 2 - .215, b + .045, b + h - .055
    # 살이 놓일 창 둘레
    for a0, a1, c0, c1 in ((-w / 2 + .008, x0, b + .008, b + h - .02), (x1, w / 2 - .008, b + .008, b + h - .02), (x0, x1, b + .008, z0), (x0, x1, z1, b + h - .02)):
        u0, u1 = (a0 + w / 2) / w, (a1 + w / 2) / w; v0, v1 = 1 - (c0 - b) / h, 1 - (c1 - b) / h
        p.face('body_paint', (a0, -d, c0), (1, 0, 0), (0, 0, 1), a1 - a0, c1 - c0, uv=[(u0, v0), (u1, v0), (u1, v1), (u0, v1)])
    p.mat('fan', '#ffffff', .75, tex=fan_disc(256, seed=1.)); s = z1 - z0; m = (x0 + x1) / 2
    p.box('black', x0, x1, -d + .03, -d + .034, z0, z1)
    p.face('fan', (m - s / 2, -d + .028, z0), (1, 0, 0), (0, 0, 1), s, s, fit=True)
    n = 13 if far else 19
    for i in range(n):
        z = z0 + (i + .5) * (z1 - z0) / n; t = (z1 - z0) / n
        with p.at(0, -d + .006, z, pitch=28): p.box('lid_paint', x0, x1, -.011, .011, -t * .17, t * .17, skip=('-x', '+x'))
    for x in (x0 + .002, m, x1 - .002): p.box('lid_paint', x - .004, x + .004, -d - .004, -d + .020, z0, z1)
    if not far:
        p.mat('label', '#ffffff', .5, tex=sticker(96, 128, 8, '#7a4038')); p.plate('label', w / 2 - .10, -d - .001, b + .34, .07, .095)


@prop('ac_blocks', '실외기 밑에 까는 콘크리트 받침 두 개. 높이 7.5 cm', far=False)
def _(p, far):
    p.mat('block_paint', '#ffffff', .95, tex=paint('#8d8b84', 5, 128, streak=.1, dirt=.6, fade=.16))
    for x in (-.27, .27): p.rbox('block_paint', x - .055, x + .055, -.34, .035, 0, .075, r=.008, seg=1)


@prop('ac_bracket', '실외기를 벽에 거는 앵글 받침. 윗면 높이 0.42 m. 실외기를 그 위에 놓는다')
def _(p, far):
    p.mat('steel_paint', '#ffffff', .6, .2, tex=paint('#8f918c', 31, 128, rust=.9, streak=.4))
    for x in (-.272, .272):
        p.box('steel_paint', x - .020, x + .020, -.005, 0, .02, .42); p.box('steel_paint', x + .015, x + .020, -.045, -.005, .02, .42)
        p.box('steel_paint', x - .020, x + .020, -.44, 0, .415, .42); p.box('steel_paint', x + .015, x + .020, -.44, 0, .375, .415)
        p.bar('steel_paint', (x + .012, -.01, .07), (x + .012, -.39, .395), .005, .034)
        if not far:
            for z in (.10, .36):
                with p.at(x - .003, -.005, z, pitch=90): p.lathe('steel_paint', [(.011, 0), (.011, .007), (.006, .007), (.006, .014)], n=6)
    p.bar('steel_paint', (-.272, -.025, .10), (.272, -.025, .10), .004, .03)


# ---------------------------------------------------------------- 온수기

def heater(p, far, w, d, h, tone, seed, rust, old):
    p.mat('body_paint', '#ffffff', .5, tex=paint(tone, seed, rust=rust, streak=.36, dirt=.3))
    p.mat('trim_paint', '#ffffff', .5, tex=paint(tone, seed + 1, 128, rust=rust, streak=.2, dirt=.2))
    p.mat('black', '#17191a', .8); p.mat('copper', '#7b5a41', .5, .6); p.mat('steel', '#8f9290', .45, .6)
    p.mat('wrap', '#ffffff', .9, tex=paint('#cbc6b8', seed + 2, 128, streak=.4, dirt=.5))
    b = .34; seg = 1 if far else 2
    p.rbox('body_paint', -w / 2, w / 2, -d + .012, -.012, b, b + h, r=.012, seg=seg)
    p.rbox('trim_paint', -w / 2 + .006, w / 2 - .006, -d, -d + .016, b + .012, b + h - .012, r=.006, seg=seg, mats={'-y': 'body_paint'})
    for z in (b - .035, b + h - .004): p.box('steel', -.07, .07, -.014, 0, z, z + .04)
    # 배기구
    ez = b + h * (.80 if old else .70)
    if old:
        p.box('black', -w * .33, w * .33, -d - .002, -d, ez - .055, ez + .055)
        for i in range(6): p.bar('trim_paint', (-w * .33, -d - .006, ez - .047 + i * .019), (w * .33, -d - .006, ez - .047 + i * .019), .012, .006)
    else:
        p.rbox('trim_paint', -.105, .105, -d - .045, -d, ez - .055, ez + .055, r=.012, seg=seg)
        p.box('black', -.088, .088, -d - .047, -d - .044, ez - .040, ez + .040)
        for i in range(5): p.bar('trim_paint', (-.088, -d - .048, ez - .030 + i * .015), (.088, -d - .048, ez - .030 + i * .015), .008, .004)
    # 아래에서 나온 관
    for i, (x, r, m) in enumerate(((-.15, .017, 'wrap'), (-.075, .020, 'wrap'), (.01, .011, 'copper'), (.085, .014, 'steel'), (.15, .009, 'black'))):
        x *= w / .47
        p.path(m, [(x, -d * .5, b + .02), (x, -d * .5, .13 + .025 * (i % 2)), (x, -.02 - r, .09 + .025 * (i % 2)), (x, -.012 - r, 0)], r, n=6 if far else 10, bend=.05)
        if not far and i < 4:
            with p.at(x, -d * .5, b - .04): p.lathe('steel', [(r + .006, -.012), (r + .006, .012)], n=6)
    if not far:
        p.bar('black', (.01, -d * .5 - .016, b - .09), (.045, -d * .5 - .016, b - .09), .008, .014)
        p.bar('steel', (-w * .42, -.012, .055), (w * .42, -.012, .055), .024, .003)
        p.mat('label', '#ffffff', .5, tex=sticker(128, 96, seed)); p.plate('label', w * .20, -d - .0012, b + .06, .11, .08)
        p.mat('warn', '#ffffff', .5, tex=sticker(96, 64, seed + 1, warn=True)); p.plate('warn', -w * .22, -d - .0012, b + .07, .07, .045)
        for x in (-w / 2 + .03, w / 2 - .03):
            with p.at(x, -d, b + .03, pitch=90): p.lathe('steel', [(.006, 0), (.006, .003), (.003, .004)], n=8, cap0=False)


@prop('heater', '벽걸이 가스 온수기. 본체 0.47×0.60 m, 아래 배관 0.34 m 포함')
def _(p, far): heater(p, far, .47, .24, .60, '#c2bfb3', 41, .08, False)


@prop('heater_old', '작고 녹슨 옛 온수기. 본체 0.36×0.52 m, 아래 배관 포함')
def _(p, far): heater(p, far, .36, .17, .52, '#bdb39a', 47, 1., True)


# ---------------------------------------------------------------- 가스통

def gas_skin(seed, tone):
    im = paint(tone, seed, 512, streak=.32, rust=.38, dirt=.7, edge=.0)
    d = ImageDraw.Draw(im); f = font(62)
    # 통 앞(-y)이 그림의 3/4 자리다. 둘레가 높이보다 짧아 글자를 가로로 넓힌다.
    word = Image.new('L', (200, 60)); ImageDraw.Draw(word).text((4, 4), 'LPガス', font=f, fill=255)
    word = word.crop(word.getbbox()); word = word.resize((108, 46)); im.paste('#94382f', (384 - 54, 172), word)
    a = np.asarray(im, float); rng = np.random.default_rng(seed + 5); m = np.clip((noise(512, 512, 7, rng) - .66) * 6, 0, 1)[..., None] * .22
    return Image.fromarray((a * (1 - m) + np.array([135, 128, 116]) * m).astype(np.uint8))


def bottle(p, x, y, far, turn, r=.183, h=1.02):
    n = 16 if far else 32
    with p.at(x, y, .045, yaw=turn):
        p.lathe('gas', [(r * .90, .02), (r * .985, .035), (r, .07), (r, h), (r * .985, h + .05), (r * .90, h + .105), (r * .70, h + .145), (r * .36, h + .165)], n=n, cap0=False)
        p.lathe('steel_paint', [(r * .86, -.02), (r * .86, .05)], n=n, cap0=False, cap1=False)
        # 손잡이가 뚫린 보호 테
        for a0 in ((20, 160), (200, 340)):
            for R, flip in ((.112, False), (.107, True)):
                p.lathe('steel_paint', [(R, h + .13), (R, h + .245)][::-1 if flip else 1], n=6 if far else 14, a0=a0[0], a1=a0[1], cap0=False, cap1=False)
            p.ring('steel_paint', (0, 0, h + .245), .1095, .006, axis='z', n=6 if far else 14, m=5, a0=a0[0], a1=a0[1])
        p.cyl('brass', 0, 0, h + .16, h + .225, .016, n=8)
        p.cyl('steel_paint', 0, 0, h + .225, h + .245, .032, n=10)


def gas_mats(p):
    p.mat('gas', '#ffffff', .55, tex=gas_skin(51, '#9c9f9b')); p.mat('steel_paint', '#ffffff', .6, .2, tex=paint('#8d908c', 52, 128, rust=.8))
    p.mat('brass', '#8d7440', .4, .7); p.mat('hose', '#8b4a38', .7); p.mat('chain', '#8f918e', .5, .6)
    p.mat('slab', '#ffffff', .95, tex=paint('#97948b', 53, 128, streak=.05, dirt=.4, fade=.18))
    p.mat('reg_paint', '#ffffff', .5, tex=paint('#b7b6ae', 54, 128, streak=.3))


def chain(p, pts, far):
    if far:
        for a, b in zip(pts, pts[1:]): p.seg('chain', a, b, .004, n=4, caps=False)
        return
    pts = [np.array(q, float) for q in pts]; run = np.concatenate([[0], np.cumsum([np.linalg.norm(b - a) for a, b in zip(pts, pts[1:])])])
    n = int(run[-1] / .026)
    for i in range(n):
        s0, s1 = (np.array([np.interp(t, run, [q[k] for q in pts]) for k in range(3)]) for t in ((i - .12) * run[-1] / n, (i + 1.12) * run[-1] / n))
        t = (s1 - s0) / np.linalg.norm(s1 - s0); u = np.array([0, 0, 1.]) if i % 2 else np.cross(t, [0, 0, 1.])
        u = u - t * (u @ t); u /= np.linalg.norm(u); m = (s0 + s1) / 2; L = np.linalg.norm(s1 - s0) / 2 - .004
        loop = [m + t * L * c + u * .0065 * s for c, s in ((1, .5), (.6, 1), (-.6, 1), (-1, .5), (-1, -.5), (-.6, -1), (.6, -1), (1, -.5), (1, .5))]
        for a, b in zip(loop, loop[1:]): p.seg('chain', a, b, .0022, n=3, caps=False)


def gas_set(p, far, xs):
    gas_mats(p); w = max(xs) + .25
    p.rbox('slab', -w, w, -.50, -.02, 0, .045, r=.008, seg=1)
    for i, x in enumerate(xs): bottle(p, x, -.255, far, 14 - 31 * i)
    # 벽에 붙은 조정기와 고압 호스
    top = 1.36
    p.box('steel_paint', -.06, .06, -.012, 0, top - .02, top + .16)
    p.rbox('reg_paint', -.075, .075, -.085, -.012, top + .02, top + .13, r=.02, seg=1 if far else 3)
    with p.at(0, -.085, top + .075, pitch=90): p.lathe('reg_paint', [(.045, 0), (.043, .018), (.03, .024)], n=12 if far else 24, cap0=False)
    for x in xs:
        s = 1 if x > 0 else -1
        p.path('hose', [(x, -.255, 1.245), (x, -.20, 1.255), (x * .75, -.12, 1.52), (s * .11, -.05, top + .085), (s * .07, -.05, top + .085)], .0075, n=5 if far else 8, bend=.08)
    p.path('steel_paint', [(0, -.045, top + .12), (0, -.045, top + .30), (0, -.03, top + .34), (0, 0, top + .34)], .012, n=6 if far else 10, bend=.03)
    for z in (.42, .96):
        pts = [(-w + .04, -.005, z + .03)]
        for x in sorted(xs): pts += [(x - .187 * math.cos(a), -.255 - .187 * math.sin(a), z) for a in np.linspace(.15 if x == min(xs) else .9, math.pi - (.15 if x == max(xs) else .9), 9)]
        chain(p, pts + [(w - .04, -.005, z + .03)], far)


@prop('gas_pair', '50 kg 가스통 두 개, 조정기, 사슬, 바닥판')
def _(p, far): gas_set(p, far, (-.21, .21))


@prop('gas_single', '50 kg 가스통 하나, 조정기, 사슬, 바닥판')
def _(p, far): gas_set(p, far, (0.,))


# ---------------------------------------------------------------- 계량기

@prop('meter_dial', '둥근 유리 전기 계량기와 나무 판. 가운데 높이에 맞춰 놓는다')
def _(p, far):
    p.mat('board', '#ffffff', .85, tex=paint('#6d5a47', 61, 128, streak=.5, dirt=.3, fade=.2)); p.mat('case_paint', '#ffffff', .5, tex=paint('#8b8f8d', 62, 128, rust=.2))
    def dial(d, k):
        d.rectangle([0, 0, 256 * k, 256 * k], fill='#2f3232'); d.ellipse([10 * k, 10 * k, 246 * k, 246 * k], fill='#d6d3c6')
        d.rectangle([62 * k, 66 * k, 194 * k, 104 * k], fill='#1c1e1f')
        for i, t in enumerate('04718'): d.text(((68 + 25 * i) * k, 70 * k), t, font=font(29 * k), fill='#e9e6da' if i < 4 else '#d96a55')
        d.rectangle([48 * k, 136 * k, 208 * k, 146 * k], fill='#7e8283'); d.rectangle([110 * k, 136 * k, 124 * k, 146 * k], fill='#23282a')
        d.text((86 * k, 160 * k), '単相3線式', font=font(17 * k), fill='#4c4e4d')
        for i in range(3): d.line([(70 * k, (188 + i * 9) * k), ((150 + 12 * i) * k, (188 + i * 9) * k)], fill='#777a78', width=2 * k)
    p.mat('dial', '#ffffff', .35, tex=supersample((256, 256), dial, 2)); p.mat('glass', '#c7d6d8', .06, alpha=.16)
    p.mat('wire', '#2a2b2b', .7)
    n = 16 if far else 32
    p.rbox('board', -.13, .13, -.022, 0, -.20, .20, r=.004, seg=1)
    p.rbox('case_paint', -.085, .085, -.075, -.022, -.165, -.035, r=.012, seg=1 if far else 2)
    with p.at(0, -.022, .045, pitch=90):
        p.lathe('case_paint', [(.088, 0), (.088, .045), (.082, .052), (.074, .052)], n=n, cap0=False, cap1=False)
        if not far: p.lathe('glass', [(.074, .052), (.074, .085), (.066, .098), (.04, .104), (.002, .105)], n=n, cap0=False)
    p.add('dial', [(0, -.075, .045)] + [(.076 * math.cos(a), -.075, .045 + .076 * math.sin(a)) for a in np.linspace(0, 6.2832, n + 1)],
          sum(([0, i + 1, i + 2] for i in range(n)), []), [(.5, .5)] + [(.5 + .5 * math.cos(a), .5 - .5 * math.sin(a)) for a in np.linspace(0, 6.2832, n + 1)])
    for x in (-.045, .045): p.path('wire', [(x, -.045, -.16), (x, -.045, -.22), (x * .4, -.012, -.27), (x * .4, -.012, -.34)], .008, n=6)


@prop('meter_box', '창이 달린 전기 계량기 상자. 폭 0.23 m')
def _(p, far):
    p.mat('case_paint', '#ffffff', .5, tex=paint('#c4c1b4', 65, 256, streak=.35, dirt=.2)); p.mat('black', '#202324', .8); p.mat('pipe_paint', '#ffffff', .55, tex=paint('#b3b0a4', 66, 128))
    def lcd(d, k):
        d.rectangle([0, 0, 160 * k, 160 * k], fill='#c9c8bd'); d.rectangle([22 * k, 30 * k, 138 * k, 74 * k], fill='#8b9a86')
        d.text((40 * k, 34 * k), '3052.6', font=font(28 * k), fill='#20261f')
        for i in range(4): d.line([(26 * k, (96 + 11 * i) * k), ((70 + 13 * (i % 3) * 2) * k, (96 + 11 * i) * k)], fill='#6d6f6b', width=3 * k)
    p.mat('lcd', '#ffffff', .3, tex=supersample((160, 160), lcd, 2)); s = 1 if far else 3
    p.rbox('case_paint', -.115, .115, -.125, 0, -.19, .19, r=.018, seg=s)
    p.rbox('case_paint', -.122, .122, -.137, .0, .172, .200, r=.010, seg=s)
    p.plate('lcd', 0, -.1262, -.01, .13, .13)
    for x0, x1, z0, z1 in ((-.075, -.063, -.022, .132), (.063, .075, -.022, .132), (-.063, .063, .120, .132), (-.063, .063, -.022, -.010)): p.box('black', x0, x1, -.131, -.124, z0, z1)
    p.path('pipe_paint', [(.05, -.045, -.18), (.05, -.045, -.42)], .017, n=8); p.path('pipe_paint', [(-.05, -.045, .19), (-.05, -.045, .36), (-.05, 0, .42)], .014, n=8, bend=.05)


@prop('meter_gas', '가스 계량기와 이어진 관. 바닥에서 0.9 m 높이까지')
def _(p, far):
    p.mat('case_paint', '#ffffff', .5, tex=paint('#bdbcae', 71, 256, rust=.35, streak=.4)); p.mat('pipe_paint', '#ffffff', .55, tex=paint('#a9a08a', 72, 128, rust=.5, streak=.4)); p.mat('brass', '#8b7447', .4, .7)
    def face(d, k):
        d.rectangle([0, 0, 192 * k, 72 * k], fill='#d9d8cd'); d.rectangle([14 * k, 14 * k, 150 * k, 46 * k], fill='#191b1c')
        for i, t in enumerate('0263518'): d.text(((17 + 19 * i) * k, 17 * k), t, font=font(25 * k), fill='#e8e6dc' if i < 5 else '#dd6b58')
        d.text((156 * k, 24 * k), 'm³', font=font(18 * k), fill='#333'); d.line([(16 * k, 58 * k), (120 * k, 58 * k)], fill='#7b7d78', width=3 * k)
    p.mat('count', '#ffffff', .3, tex=supersample((192, 72), face, 2)); s = 1 if far else 3; b = .46; y = -.09
    p.rbox('case_paint', -.105, .105, -.155, -.025, b, b + .15, r=.028, seg=s); p.rbox('case_paint', -.095, .095, -.145, -.035, b + .135, b + .225, r=.018, seg=s)
    p.box('case_paint', -.109, .109, -.159, -.021, b + .138, b + .144); p.plate('count', 0, -.1462, b + .165, .13, .048)
    m = 6 if far else 10
    p.path('pipe_paint', [(-.062, y, b + .21), (-.062, y, b + .33), (-.19, y, b + .33), (-.19, y, .06), (-.19, 0, .06)], .014, n=m, bend=.03)
    p.path('pipe_paint', [(.062, y, b + .21), (.062, y, b + .40), (.062, -.02, b + .44), (.062, 0, b + .44)], .014, n=m, bend=.03)
    for x in (-.062, .062): p.cyl('brass', x, y, b + .222, b + .262, .023, n=6)
    if not far:
        p.rbox('brass', -.215, -.165, y - .022, y + .022, .30, .345, r=.006, seg=1); p.bar('brass', (-.19, y - .034, .285), (-.19, y - .034, .37), .010, .016)


# ---------------------------------------------------------------- 환기구

@prop('vent_round', '스테인리스 둥근 환기구. 지름 0.17 m')
def _(p, far):
    p.mat('steel', '#a9acab', .32, .75); p.mat('black', '#17191a', .85); n = 14 if far else 32
    with p.at(0, 0, 0, pitch=90): p.lathe('steel', [(.092, 0), (.092, .006), (.078, .010), (.078, .055), (.070, .078), (.045, .094), (.002, .099)], n=n, cap0=False)
    p.box('black', -.055, .055, -.076, -.012, -.0795, -.060)
    if not far:
        for i in range(6): p.box('steel', -.055, .055, -.070 + .010 * i, -.067 + .010 * i, -.0815, -.062)


@prop('vent_hood', '부엌 환풍기 네모 덮개. 폭 0.32 m')
def _(p, far):
    p.mat('steel_paint', '#ffffff', .5, .3, tex=paint('#a3a49e', 75, 256, rust=.5, streak=.5, dirt=.6)); p.mat('black', '#17191a', .85)
    p.box('steel_paint', -.175, .175, -.008, 0, -.17, .17)
    V = [(-.16, -.008, .16), (.16, -.008, .16), (.16, -.10, .13), (-.16, -.10, .13), (.16, -.20, -.10), (-.16, -.20, -.10), (.16, -.008, -.10), (-.16, -.008, -.10)]
    for q, uv in (((3, 2, 1, 0), None), ((5, 4, 2, 3), None), ((1, 2, 4, 6), None), ((0, 7, 5, 3), None)):
        P = [V[i] for i in q]; p.add('steel_paint', P, [0, 1, 2, 0, 2, 3], [(0, 1), (1, 1), (1, 0), (0, 0)] if q[0] in (3, 5) else [(0, 0), (.4, 0), (.8, 1), (0, 1)])
    p.face('black', (-.158, -.010, -.085), (1, 0, 0), (0, -1, 0), .316, .188)
    if not far:
        for i in range(6): p.bar('steel_paint', (-.158, -.03 - .03 * i, -.095), (.158, -.03 - .03 * i, -.095), .018, .002)
        p.bar('steel_paint', (-.162, -.20, -.10), (.162, -.20, -.10), .006, .014)


def main():
    OUT.mkdir(parents=True, exist_ok=True); table = OUT / 'street.json'
    info = json.loads(table.read_text()) if table.exists() else {}
    for name in sys.argv[1:] or PROPS:
        fn, note, two = PROPS[name]; row = {'note': note}
        for far in ((False, True) if two else (False,)):
            p = Street(name); fn(p, far); size = p.write_glb(OUT / f"{name}{'_far' if far else ''}.glb")
            row['far_tris' if far else 'tris'] = int(p.tris())
            if not far:
                lo, hi = p.bounds(); lo, hi = lo.tolist(), hi.tolist()
                row['low'] = [round(v, 3) for v in (lo[0], lo[2], -hi[1])]; row['high'] = [round(v, 3) for v in (hi[0], hi[2], -lo[1])]
            print(f"{name:14s} {'멀리' if far else '가까이'} 삼각형 {p.tris():6d}  {size/1024:6.0f} KB")
        info[name] = row
    table.write_text(json.dumps(info, ensure_ascii=False, indent=1) + '\n')


if __name__ == '__main__':
    main()
