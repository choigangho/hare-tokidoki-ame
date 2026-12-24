"""마을 두 구역이 함께 쓰는 거리 소품을 만든다. python3 tools/mesh/make_street.py [이름 ...]

결과는 game/assets/props/street/<이름>.glb 와 멀리서 쓰는 <이름>_far.glb, 크기표 street.json 이다.
회사 이름과 로고는 넣지 않는다. 치수는 일본에서 흔한 규격으로 잡은 값이며 특정 사진을 잰 것이 아니다.
"""
import json, math, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
from props_lib import font
from street_lib import PROPS, Street, oval, prop, paint, sticker, supersample, noise

OUT = Path(__file__).resolve().parents[2] / 'game/assets/props/street'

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


# ---------------------------------------------------------------- 전봇대
# 지름과 높이는 흔한 10~12 m 콘크리트 전주를 땅에 묻은 모습으로 잡았다. 완금은 로컬 x, 전선은 앞뒤(Godot z)로 지난다.
# 전선이 닿는 자리는 StreetProps.gd 의 ANCHORS 와 같아야 한다.
POLE_H = 10.3
HV = (-.80, .30, .80)
LV = (-.56, -.32, .32, .56)


def pole_r(z): return .172 - .0068 * z


def concrete(w, h, tone, seed, low=False):
    rng = np.random.default_rng(seed); c = np.array([int(tone[i:i + 2], 16) for i in (1, 3, 5)], float)
    y = np.linspace(0, 1, h)[:, None]; x = np.arange(w)[None, :] / w
    def wrap(cell): # 둘레 이음새가 보이지 않게 양 끝을 섞는다
        n = noise(w + w // 4, h, cell, rng); m = np.linspace(0, 1, w // 4); a = n[:, :w].copy(); a[:, :w // 4] = a[:, :w // 4] * m + n[:, w:] * (1 - m); return a
    v = .90 + .13 * wrap(90) + .07 * wrap(12) + .05 * (rng.random((h, w)) - .5)
    pits = (wrap(3) > .86) * (wrap(24) > .5); v -= .16 * pits
    a = c * v[..., None]
    # 거푸집 이음선 두 줄과 흘러내린 물때
    for u in (.12, .62): a *= (1 - .20 * np.exp(-((x - u) * w / 1.6) ** 2) + .06 * np.exp(-((x - u - .008) * w / 2.) ** 2))[..., None]
    streak = np.asarray(Image.fromarray((rng.random((7, w // 9)) ** 3 * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), float) / 255
    a = a * (1 - .30 * streak[..., None]) + np.array([70, 68, 60]) * .30 * streak[..., None]
    if low:
        d = np.clip((y - .80) / .20, 0, 1) ** 1.4 * (.35 + .7 * wrap(20)); a = a * (1 - .7 * d[..., None]) + np.array([92, 86, 66]) * .7 * d[..., None]
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def band(p, z, h=.05, r=None, mat='zinc_paint'):
    r = pole_r(z) + .005 if r is None else r
    p.lathe(mat, [(r - .006, z - h / 2), (r, z - h / 2), (r, z + h / 2), (r - .006, z + h / 2)], n=p.N, cap0=False, cap1=False)
    if not p.far:
        for s in (-1, 1):
            p.box(mat, s * r - .012, s * r + .012, -.022, .022, z - h / 2, z + h / 2); p.seg('zinc_paint', (s * (r + .004), -.036, z), (s * (r + .004), .036, z), .007, n=6)


def insulator(p, x, y, z, big):
    n = 8 if p.far else 18
    with p.at(x, y, z):
        if big: p.lathe('china', [(.018, 0), (.030, .02), (.058, .034), (.060, .046), (.032, .062), (.050, .082), (.051, .092), (.028, .106), (.036, .130), (.034, .158), (.018, .168)], n=n, cap0=False)
        else: p.lathe('china', [(.014, 0), (.030, .012), (.034, .030), (.022, .044), (.030, .060), (.026, .080), (.010, .086)], n=n, cap0=False)


def pole_mats(p, far):
    p.far = far; p.N = 14 if far else 28
    p.mat('zinc_paint', '#ffffff', .55, .25, tex=paint('#8c908d', 82, 128, rust=.55, streak=.35, edge=.1)); p.mat('china', '#d9d8d0', .22)
    p.mat('black', '#1f2122', .7)


def arm(p, z, half, y=-.21, w=.075):
    p.rbox('zinc_paint', -half, half, y - w / 2, y + w / 2, z - w / 2, z + w / 2, r=.006, seg=1)
    r = pole_r(z)
    for s in (-1, 1):
        p.bar('zinc_paint', (s * half * .72, y - .03, z - .03), (s * r * .5, y + .06, z - half * .58), .006, .034)
        if not p.far: p.path('zinc_paint', [(s * (r + .012), y - .05, z), (s * (r + .012), .02, z), (s * .05, r + .02, z), (0, r + .02, z)], .007, n=6, bend=.10)
    band(p, z - half * .58, .045)


def plates(p):
    def number(d, k):
        d.rectangle([0, 0, 128 * k, 288 * k], fill='#dcdccf'); d.rectangle([5 * k, 5 * k, 123 * k, 283 * k], outline='#2a3b52', width=3 * k)
        for i, t in enumerate('朝霧幹'): d.text((40 * k, (18 + 52 * i) * k), t, font=font(48 * k), fill='#25364c')
        d.text((26 * k, 190 * k), '12', font=font(72 * k), fill='#25364c')
    p.mat('plate', '#ffffff', .45, tex=supersample((128, 288), number, 2))
    # 둥근 기둥에 감긴 얇은 판
    z = 2.55; h = .27; R = pole_r(z) + .006; a = .36
    for turn in (0, math.pi):
        V, UV = [], []
        for i in range(7):
            t = -a + 2 * a * i / 6 + turn
            for j in (0, 1): V.append((R * math.sin(t), -R * math.cos(t), z + j * h)); UV.append((i / 6, 1 - j))
        p.add('plate', V, sum(([2 * i, 2 * i + 2, 2 * i + 3, 2 * i, 2 * i + 3, 2 * i + 1] for i in range(6)), []), UV, smooth=True)


def steps(p, z0, z1):
    for i, z in enumerate(np.arange(z0, z1, .45)):
        s = 1 if i % 2 else -1; r = pole_r(z)
        p.seg('zinc_paint', (s * (r - .02), .03, z), (s * (r + .15), .03, z), .009, n=4 if p.far else 8)
        if not p.far:
            with p.at(s * (r + .15), .03, z, roll=90 * s): p.lathe('zinc_paint', [(.017, 0), (.017, .010)], n=8)


@prop('pole', '콘크리트 전봇대. 높이 10.3 m. 완금 두 줄, 통신선 걸이, 배관, 번호판. pole_guard·pole_trans·pole_lamp 를 같은 자리에 겹쳐 놓는다')
def _(p, far):
    pole_mats(p, far); N = p.N
    p.mat('low', '#ffffff', .92, tex=concrete(384, 768, '#a5a299', 83, True)); p.mat('shaft', '#ffffff', .92, tex=concrete(256, 1024, '#a5a299', 84))
    p.lathe('low', [(pole_r(z), z) for z in (-.6, 0, 1.4, 2.8)], n=N, cap0=False, cap1=False)
    p.lathe('shaft', [(pole_r(z), z) for z in (2.8, 5.2, 7.7, POLE_H - .02)] + [(pole_r(POLE_H) - .012, POLE_H)], n=N, cap0=False)
    plates(p); steps(p, 3.05, 9.0)
    arm(p, 9.52, .95)
    for x in HV: insulator(p, x, -.21, 9.555, True)
    arm(p, 8.62, .68, w=.06)
    for x in LV: insulator(p, x, -.21, 8.65, False)
    # 통신선 걸이 셋과 이음함
    for z in (6.15, 5.78, 5.30):
        band(p, z, .04); r = pole_r(z); p.bar('zinc_paint', (r, 0, z), (r + .09, 0, z), .03, .03)
        if not far: p.ring('zinc_paint', (r + .09, 0, z), .022, .006, n=12, m=5)
    r = pole_r(5.); p.rbox('black', -.07, .07, r + .01, r + .14, 4.72, 5.10, r=.02, seg=1 if far else 2)
    # 기둥을 타고 내려오는 관 두 줄. 땅까지 닿는다.
    p.mat('pvc_paint', '#ffffff', .6, tex=paint('#8f8c80', 85, 128, streak=.5, edge=0)); m = 6 if far else 12
    for a, top, q in ((1.15, 8.3, .024), (1.75, 5.25, .034)):
        c, s = math.cos(a), math.sin(a)
        p.path('pvc_paint', [(c * (pole_r(z) + q), s * (pole_r(z) + q), z) for z in (-.05, 2.7, top)], q, n=m, bend=.02)
    for z in (.45, 1.5, 2.75, 3.9, 4.6): band(p, z, .022, pole_r(z) + .004)
    if not far:
        for z in (.45, 1.5, 2.75, 3.9, 4.6):
            for a, q in ((1.15, .024), (1.75, .034)): p.ring('zinc_paint', (math.cos(a) * (pole_r(z) + q), math.sin(a) * (pole_r(z) + q), z), q + .002, .004, axis='z', n=12, m=4)


@prop('pole_guard', '전봇대 밑동의 노랑 검정 보호판. pole 과 같은 자리에 놓는다')
def _(p, far):
    p.far = far; w, h = 384, 512; y, x = np.mgrid[0:h, 0:w]; t = (x / w * 3 + (y / h) * 4.3) % 1
    e = np.clip((np.abs(t - .5) - .25) * 60 + .5, 0, 1)[..., None]
    a = np.array([206, 160, 38]) * e + np.array([35, 35, 34]) * (1 - e); rng = np.random.default_rng(86)
    n = noise(w, h, 40, rng); g = np.clip((noise(w, h, 5, rng) * .5 + noise(w, h, 22, rng) * .5 - .66) * 10, 0, 1)[..., None] * .75
    a = a * (.80 + .22 * n)[..., None]; a = a * (1 - g) + np.array([146, 142, 130]) * g
    d = (np.clip((y / h - .74) / .26, 0, 1) ** 1.5 * (.4 + .6 * n))[..., None] * .75; a = a * (1 - d) + np.array([98, 90, 70]) * d
    p.mat('guard', '#ffffff', .55, tex=Image.fromarray(a.clip(0, 255).astype(np.uint8))); p.mat('band', '#5d605e', .5, .4)
    n = 14 if far else 28; f = lambda z, k: (pole_r(z) + k, z)
    p.lathe('guard', [f(.32, .003), f(.32, .012), f(1.1, .012), f(1.95, .012), f(1.95, .003)], n=n, cap0=False, cap1=False)
    for z in (.40, 1.12, 1.87): p.lathe('band', [f(z - .010, .012), f(z - .010, .016), f(z + .010, .016), f(z + .010, .012)], n=n, cap0=False, cap1=False)


@prop('pole_trans', '전봇대에 다는 변압기 두 대와 개폐기, 인하선. pole 과 같은 자리에 놓는다')
def _(p, far):
    pole_mats(p, far); p.mat('can_paint', '#ffffff', .5, .1, tex=paint('#9aa09f', 87, 256, rust=.30, streak=.5, dirt=.2, edge=.05)); p.mat('lead', '#232526', .6)
    z = 7.18; r = pole_r(z)
    for s in (-1, 1): p.rbox('zinc_paint', -.74, .74, s * (r + .035) - .03, s * (r + .035) + .03, z - .10, z - .02, r=.005, seg=1)
    for zz in (z - .06, z + .62): band(p, zz, .06)
    n = 16 if far else 32
    for s in (-1, 1):
        cx = s * .47
        with p.at(cx, 0, z):
            p.lathe('can_paint', [(.215, -.02), (.232, 0), (.232, .74), (.244, .745), (.244, .785), (.225, .80), (.12, .85), (0.004, .862)], n=n)
            for k in range(0 if far else 11):
                with p.at(0, 0, 0, yaw=(k - 5) * 15 + (90 if s > 0 else -90)): p.box('can_paint', -.004, .004, -.285, -.225, .10, .64)
            if far: p.box('can_paint', s * .23 - .04, s * .23 + .04, -.17, .17, .10, .64)
            for x in (-.09, .09):
                p.lathe_at('china', x, -.05, .80, [(.026, 0), (.040, .02), (.026, .035), (.038, .055), (.024, .07), (.018, .11)], 8 if far else 16)
                p.path('lead', [(x, -.05, .90), (x, -.05, 1.12), (x * .5 - cx + s * .32, -.21, 1.36), (x * .5 - cx + s * .32, -.21, 1.47)], .009, n=5, bend=.12)
        p.box('zinc_paint', min(s * r, s * .25), max(s * r, s * .25), -.05, .05, z + .59, z + .65)
        # 고압 개폐기: 위 완금에 매달린 흰 통
        x = s * .52; p.rbox('china', x - .045, x + .045, -.36, -.26, 9.06, 9.36, r=.02, seg=1 if far else 3); p.bar('zinc_paint', (x, -.24, 9.36), (x, -.21, 9.50), .03, .03)
        p.path('lead', [(x, -.31, 9.06), (x, -.31, 8.90), (cx + .09 * s, -.05, 8.42), (cx + .09 * s, -.05, 8.05)], .009, n=5, bend=.15)
        p.path('lead', [(x, -.31, 9.36), (x, -.31, 9.55), (s * .80, -.23, 9.70)], .009, n=5, bend=.06)


@prop('pole_lamp', '전봇대에 다는 보안등. 높이 4.7 m. 등은 로컬 +x 쪽. pole 과 같은 자리에 놓는다')
def _(p, far):
    pole_mats(p, far); p.mat('lamp_paint', '#ffffff', .45, tex=paint('#b9bcb8', 88, 128, streak=.3, dirt=0)); p.mat('lens', '#e9e6d8', .2)
    z = 4.42; r = pole_r(z); band(p, z, .05); band(p, z + .28, .05)
    p.box('zinc_paint', r - .01, r + .03, -.035, .035, z - .05, z + .33)
    p.path('zinc_paint', [(r, 0, z), (r + .30, 0, z + .20), (r + .62, 0, z + .27)], .019, n=6 if far else 12, bend=.2)
    with p.at(r + .56, 0, z + .24, roll=-6):
        p.rbox('lamp_paint', 0, .46, -.085, .085, .02, .085, r=.025, seg=1 if far else 3); p.rbox('lens', .09, .43, -.065, .065, .005, .03, r=.01, seg=1)
    p.rbox('lamp_paint', -.05, .05, -r - .10, -r - .005, z - .12, z + .07, r=.012, seg=1)
    if not far: p.path('black', [(0, -r - .05, z + .07), (.05, -r - .05, z + .22), (r + .04, -.05, z + .10), (r + .30, -.012, z + .22)], .006, n=5, bend=.05)


@prop('pole_wood', '나무 전봇대. 높이 7.6 m. 통신선과 낮은 전선용')
def _(p, far):
    pole_mats(p, far); rng = np.random.default_rng(89); w, h = 256, 1024
    g = np.asarray(Image.fromarray((rng.random((14, w // 2)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), float) / 255
    a = np.array([88, 73, 58]) * (.72 + .42 * g + .16 * noise(w, h, 70, rng))[..., None]
    crack = np.asarray(Image.fromarray(((rng.random((26, w // 3)) > .93) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), float)[..., None] / 255
    a *= 1 - .6 * crack; y = np.linspace(0, 1, h)[:, None, None]; a = a * (1 - .4 * (y > .8) * (y - .8) * 5) + 12 * (1 - y)
    p.mat('wood', '#ffffff', .95, tex=Image.fromarray(a.clip(0, 255).astype(np.uint8)))
    f = lambda z: .128 - .0055 * z
    p.lathe('wood', [(f(z), z) for z in (-.5, 0, 2.5, 5, 7.52)] + [(.03, 7.62)], n=12 if far else 24, cap0=False)
    for z in (6.95, 6.35):
        p.rbox('wood', -.52, .52, -.18, -.10, z - .045, z + .045, r=.006, seg=1)
        for x in (-.44, -.22, .22, .44): insulator(p, x, -.14, z + .045, False)
        band(p, z, .035, f(z) + .004)
    for i, z in enumerate(np.arange(2.4, 6.2, .5)):
        s = 1 if i % 2 else -1; p.seg('zinc_paint', (s * .06, 0, z), (s * (f(z) + .13), 0, z), .009, n=4 if far else 8)
    p.rbox('black', .02, .16, -.24, -.115, 5.2, 5.5, r=.015, seg=1)


# ---------------------------------------------------------------- 자전거와 스쿠터
# 길이 방향이 로컬 x 이고 +x 가 앞이다. 바닥 y=0 에 세운 모습이다.

def wheel(p, far, cx, R, r, spokes, hub=.10):
    n = 18 if far else 44
    p.ring('tire', (cx, 0, R - r), R - r, r, n=n, m=4 if far else 10)
    p.ring('chrome', (cx, 0, R - r), R - r * 2 - .008, .011, n=n, m=3 if far else 8)
    k = 10 if far else spokes
    for i in range(k):
        a = 2 * math.pi * i / k; b = a + (.5 if i % 4 < 2 else -.5); s = 1 if i % 2 else -1
        p.seg('chrome', (cx + .018 * math.cos(b), s * hub * .32, R - r + .018 * math.sin(b)), (cx + (R - r * 2 - .012) * math.cos(a), 0, R - r + (R - r * 2 - .012) * math.sin(a)), .0014 if far else .0011, n=3, caps=False)
    p.seg('chrome', (cx, -hub / 2, R - r), (cx, hub / 2, R - r), .019, n=8 if far else 14); p.seg('steel', (cx, -hub * .75, R - r), (cx, hub * .75, R - r), .006, n=6)
    if not far:
        for s in (-1, 1):
            with p.at(cx, s * hub * .32, R - r, pitch=90): p.lathe('chrome', [(.028, -.002), (.028, .002)], n=14)


def bike_mats(p, seed):
    p.mat('frame_paint', '#ffffff', .32, .1, tex=paint('#d2d3cf', seed, 128, streak=.05, rust=.22, dirt=.2, edge=.0)); p.mat('chrome', '#a5a8a8', .30, .65); p.mat('steel', '#4b4e4f', .45, .5)
    p.mat('tire', '#212221', .92); p.mat('rubber', '#242424', .85); p.mat('seat', '#2b2623', .6); p.mat('red', '#a32a20', .25); p.mat('lens', '#d9dad2', .15)


def saddle(p, far, x, z, wide):
    n = 14 if far else 26; rings = []
    for t, w, h, dz in ((-.125, .35, .020, .000), (-.115, .80, .034, .004), (-.07, 1., .042, .004), (-.01, .82, .040, -.001), (.06, .42, .034, -.004), (.11, .26, .026, -.006), (.135, .13, .014, -.009)):
        rings.append(oval((x + t, 0, z + dz), (0, 1, 0), (0, 0, 1), w * wide, h, n, 2.6))
    p.loft('seat', rings)
    if not far:
        for y in (-.055, .055):
            p.path('chrome', [(x - .10, y, z - .045), (x - .08, y, z - .075), (x - .04, y * .5, z - .08), (x + .09, y * .3, z - .045)], .005, n=6, bend=.02)
            p.ring('chrome', (x - .10, y, z - .055), .020, .003, axis='z', n=12, m=5)


def crank(p, far, c, long, y):
    a = -.55
    p.seg('steel', (c[0], -y, c[2]), (c[0], y, c[2]), .014, n=10)
    for s in (-1, 1):
        q = (c[0] + s * long * math.cos(a), s * (y + .012), c[2] + s * long * math.sin(a))
        p.bar('chrome', (c[0], s * (y + .008), c[2]), q, .012, .022); p.rbox('rubber', q[0] - .045, q[0] + .045, min(q[1], q[1] + s * .095), max(q[1], q[1] + s * .095), q[2] - .012, q[2] + .012, r=.006, seg=1)


def basket(p, far, x0, x1, z0, z1, w):
    """위가 넓은 철망 바구니."""
    at = lambda u, v, t: ((x0 + (x1 - x0) * u) + (u - .5) * .07 * t, (v - .5) * 2 * w * (.84 + .16 * t), z0 + (z1 - z0) * t)
    k = 5 if far else 10; r = .0028 if far else .0019; m = 3 if far else 5
    for i in range(k + 1):
        q = i / k
        p.path('chrome', [at(q, 0, 1), at(q, 0, 0), at(q, 1, 0), at(q, 1, 1)], r, n=m, bend=.01, caps=False)
        if i % (1 if far else 1) == 0: p.path('chrome', [at(0, q, 1), at(0, q, 0), at(1, q, 0), at(1, q, 1)], r, n=m, bend=.01, caps=False)
    for t in ((0, .5, 1) if far else (0, .2, .4, .6, .8, 1)):
        c = [at(0, 0, t), at(1, 0, t), at(1, 1, t), at(0, 1, t)]
        for a, b in zip(c, c[1:] + c[:1]): p.seg('chrome', a, b, .005 if t == 1 else r, n=m + 1, caps=False)


@prop('bike_city', '앞바구니가 달린 동네 자전거. 길이 1.80 m. 색을 주면 차체에 곱한다')
def _(p, far):
    bike_mats(p, 91); R = .335; n = 7 if far else 14
    for cx in (-.55, .55): wheel(p, far, cx, R, .020, 32)
    B = np.array((-.075, 0, .285)); S = np.array((-.225, 0, .74)); rear = np.array((-.55, 0, .315)); H0 = np.array((.375, 0, .60)); H1 = np.array((.325, 0, .80))
    p.path('frame_paint', [H0 + (0, 0, .02), (.20, 0, .335), B], .0185, n=n, bend=.14); p.path('frame_paint', [H0 * .45 + H1 * .55, (.13, 0, .43), B * .62 + S * .38], .013, n=n, bend=.14)
    p.seg('frame_paint', B, S, .0165, n=n); p.seg('frame_paint', H0, H1, .021, n=n)
    p.seg('frame_paint', B + (0, -.036, 0), B + (0, .036, 0), .023, n=n)
    for s in (-1, 1):
        o = np.array((0, s, 0)); p.path('frame_paint', [B + o * .025, B * .75 + rear * .25 + o * .045, rear + o * .068], .010, n=n); p.path('frame_paint', [S * .86 + B * .14 + o * .018, S * .6 + rear * .4 + o * .045, rear + o * .068], .0085, n=n)
        # 앞 포크는 앞으로 휜다.
        p.path('frame_paint', [H0 + o * .015, (.395, s * .042, .54), (.455, s * .048, .40), (.55, s * .056, .315)], .0115, n=n, bend=.06)
        p.path('chrome', [(-.55, s * .072, .315), (-.70, s * .085, .70)], .0045, n=5); p.path('chrome', [(.55, s * .062, .315), (.70, s * .115, .73)], .005, n=5)
        # 두 다리 받침대
        p.path('steel', [rear + (0, s * .062, -.01), (-.60, s * .085, .14), (-.625, s * .125, .008)], .0075, n=6, bend=.05)
    p.seg('steel', (-.625, -.125, .010), (-.625, .125, .010), .0075, n=6)
    p.fender('frame_paint', (-.55, 0, .315), .362, .030, 14, 178, n=10 if far else 22); p.fender('frame_paint', (.55, 0, .315), .362, .030, 28, 172, n=10 if far else 20)
    # 덮개 씌운 체인과 크랭크
    rings = [oval((x, -.052, z), (0, 1, 0), (0, 0, 1), .017, h, 10 if far else 18, 3) for x, z, h in ((-.60, .315, .028), (-.585, .315, .046), (-.50, .314, .050), (-.20, .296, .066), (-.10, .288, .092), (-.03, .285, .092), (.018, .285, .062), (.030, .285, .025))]
    p.loft('frame_paint', rings); crank(p, far, B, .165, .075)
    p.seg('chrome', S, (-.262, 0, .855), .0125, n=n); saddle(p, far, -.262, .915, .118)
    # 짐받이
    for y in (-.065, -.022, .022, .065): p.path('steel', [(-.33, y * .7, .735), (-.36, y, .745), (-.79, y, .745)], .0055, n=5)
    for x in (-.40, -.58, -.785): p.seg('steel', (x, -.068, .745), (x, .068, .745), .0055, n=5)
    p.box('red', -.812, -.799, -.030, .030, .60, .645); p.box('steel', -.800, -.752, -.012, .012, .615, .630)
    # 손잡이는 뒤로 길게 굽는다.
    p.seg('chrome', H1, (.300, 0, .905), .0125, n=n); p.path('chrome', [(.300, 0, .905), (.345, 0, .915), (.350, 0, .915)], .013, n=n)
    for s in (-1, 1):
        p.path('chrome', [(.345, 0, .915), (.345, s * .07, .925), (.30, s * .22, .985), (.12, s * .275, .985)], .011, n=n, bend=.08); p.path('rubber', [(.195, s * .254, .985), (.085, s * .285, .985)], .0165, n=n)
        if not far:
            p.path('chrome', [(.275, s * .225, .972), (.245, s * .235, .945), (.135, s * .270, .938)], .0055, n=6, bend=.02)
            p.path('rubber', [(.27, s * .222, .968), (.37, s * .16, .93), (.41, s * .05, .82), (.38, s * .02, .66)], .0028, n=5, bend=.07)
    if not far:
        with p.at(.318, .12, .965): p.lathe('chrome', [(.026, 0), (.026, .010), (.018, .022), (.002, .026)], n=18)
    basket(p, far, .435, .725, .705, .945, .165)
    with p.at(.700, 0, .650, pitch=90, yaw=90): p.lathe('steel', [(.018, -.05), (.030, -.015), (.032, .012)], n=12 if far else 20); p.lathe('lens', [(.030, .012), (.020, .020), (.001, .022)], n=12 if far else 20, cap0=False)
    p.path('steel', [(.40, 0, .60), (.55, 0, .69), (.66, 0, .655)], .006, n=5)
    # 뒷바퀴 고리 자물쇠
    p.ring('steel', (-.42, 0, .555), .052, .008, axis='x', n=10 if far else 20, m=5); p.rbox('steel', -.435, -.405, .035, .075, .53, .60, r=.006, seg=1)


@prop('bike_sport', '일자 손잡이 자전거. 바구니 없음. 외다리 받침으로 선 모습')
def _(p, far):
    bike_mats(p, 95); R = .340; n = 7 if far else 14
    for cx in (-.51, .53): wheel(p, far, cx, R, .017, 28)
    B = np.array((-.085, 0, .280)); S = np.array((-.235, 0, .735)); rear = np.array((-.51, 0, .323)); H0 = np.array((.385, 0, .640)); H1 = np.array((.350, 0, .775))
    p.seg('frame_paint', H0 + (-.004, 0, .02), B, .021, n=n); p.seg('frame_paint', H1 + (.004, 0, -.02), S * .93 + B * .07, .0165, n=n); p.seg('frame_paint', B, S, .0165, n=n); p.seg('frame_paint', H0, H1, .022, n=n); p.seg('frame_paint', B + (0, -.036, 0), B + (0, .036, 0), .023, n=n)
    for s in (-1, 1):
        o = np.array((0, s, 0)); p.path('frame_paint', [B + o * .026, B * .7 + rear * .3 + o * .046, rear + o * .066], .0095, n=n); p.path('frame_paint', [S * .9 + B * .1 + o * .016, S * .65 + rear * .35 + o * .040, rear + o * .066], .0080, n=n)
        p.path('steel', [H0 + o * .015, (.405, s * .045, .590), (.53, s * .052, .323)], .013, n=n, bend=.04)
        p.path('rubber', [(.300, s * .185, .955), (.300, s * .295, .955)], .0165, n=n)
        if not far:
            p.path('steel', [(.315, s * .165, .952), (.340, s * .175, .925), (.345, s * .265, .915)], .005, n=6, bend=.02); p.path('rubber', [(.33, s * .165, .945), (.42, s * .08, .90), (.40, s * .02, .72)], .0028, n=5, bend=.07)
    p.path('steel', [(.300, -.29, .955), (.325, 0, .945), (.300, .29, .955)], .0125, n=n, bend=.08); p.path('steel', [H1, (.335, 0, .84), (.327, 0, .942)], .014, n=n)
    p.seg('steel', S, (-.268, 0, .860), .0135, n=n); saddle(p, far, -.262, .905, .078); crank(p, far, B, .170, .072)
    for r, x, y, z in ((.090, B[0], -.052, B[2]), (.040, rear[0], -.040, rear[2])): p.ring('steel', (x, y, z), r - .006, .006, n=14 if far else 32, m=4)
    for z0, z1 in ((.090, .040), (-.090, -.040)): p.bar('steel', (B[0], -.052, B[2] + z0), (rear[0], -.042, rear[2] + z1), .006, .008)
    if not far:
        for i in range(5): a = i * 1.2566; p.bar('steel', (B[0], -.052, B[2]), (B[0] + .082 * math.cos(a), -.052, B[2] + .082 * math.sin(a)), .004, .014)
    p.path('steel', [rear + (.06, .060, -.01), (-.43, .20, .010)], .008, n=6)
    p.box('red', -.275, -.262, -.022, .022, .775, .815)


@prop('scooter', '작은 스쿠터. 길이 1.68 m. 특정 차종이 아니다. 색을 주면 차체에 곱한다')
def _(p, far):
    p.mat('body_paint', '#ffffff', .28, tex=paint('#cfcec6', 101, 256, streak=.06, dirt=.12, edge=.0, fade=.03)); p.mat('trim', '#2d2f30', .75); p.mat('seat', '#262423', .6); p.mat('tire', '#212221', .92)
    p.mat('chrome', '#a5a8a8', .28, .7); p.mat('steel', '#55585a', .5, .5); p.mat('red', '#9c2219', .2); p.mat('amber', '#c06f1c', .2); p.mat('lens', '#d5d8d3', .12); p.mat('mirror', '#7d8a90', .06, .9)
    n = 16 if far else 32; Y, Z, X = (0, 1, 0), (0, 0, 1), (1, 0, 0); R = .215
    def side(mat, rows, e=2.6, caps=True): p.loft(mat, [oval((x, 0, (a + b) / 2), Y, Z, w, (b - a) / 2, n, e) for x, a, b, w in rows], caps)
    for cx in (-.565, .600):
        p.ring('tire', (cx, 0, R), R - .045, .045, n=20 if far else 40, m=8 if far else 12)
        with p.at(cx, 0, R, pitch=90): p.lathe('steel', [(.135, -.034), (.130, -.018), (.070, -.012), (.045, -.040), (.045, .040), (.070, .012), (.130, .018), (.135, .034)], n=14 if far else 28)
    # 뒤 차체와 안장
    side('body_paint', [(-.900, .600, .655, .030), (-.885, .560, .690, .070), (-.80, .480, .725, .115), (-.62, .400, .735, .150), (-.42, .320, .725, .162), (-.24, .270, .700, .155), (-.13, .255, .640, .140), (-.09, .260, .560, .120)])
    side('seat', [(-.800, .735, .765, .050), (-.785, .715, .790, .095), (-.70, .705, .806, .128), (-.55, .700, .800, .140), (-.42, .700, .780, .136), (-.27, .690, .768, .115), (-.13, .680, .752, .085), (-.095, .690, .735, .045)], 2.8)
    # 발판과 앞 방패
    p.rbox('trim', -.16, .33, -.150, .150, .245, .285, r=.018, seg=1 if far else 2); p.rbox('body_paint', -.16, .33, -.158, .158, .215, .252, r=.015, seg=1 if far else 2)
    if not far:
        for i in range(9): p.box('trim', -.10 + i * .042, -.082 + i * .042, -.125, .125, .284, .289)
    sheet = [(.215, .325, .050, .125), (.26, .335, .055, .155), (.40, .385, .050, .185), (.60, .400, .050, .195), (.76, .375, .050, .165), (.86, .345, .048, .110), (.90, .330, .040, .075)]
    p.loft('body_paint', [oval((x, 0, z), X, Y, d, w, n, 2.8) for z, x, d, w in sheet])
    p.loft('trim', [oval((x - .022, 0, z), X, Y, d * .9, w * .90, n, 2.8) for z, x, d, w in sheet[1:-1]])
    # 앞코: 방패 앞의 볼록한 덮개
    p.loft('body_paint', [oval((x, 0, z), X, Y, d, w, n, 2.3) for z, x, d, w in ((.42, .420, .030, .050), (.46, .428, .058, .085), (.60, .425, .072, .098), (.74, .398, .066, .085), (.83, .370, .045, .055))])
    p.fender('body_paint', (.600, 0, R), .238, .062, 12, 168, n=10 if far else 24, drop=.045)
    for s in (-1, 1):
        p.path('steel', [(.455, s * .035, .50), (.505, s * .075, .40), (.590, s * .075, R)], .019, n=n // 2, bend=.05)
        with p.at(.452, s * .130, .665, pitch=90, yaw=90): p.lathe('amber', [(.030, -.01), (.030, .012), (.018, .022), (.001, .024)], n=n // 2)
    # 손잡이 덮개, 전조등, 계기
    p.loft('body_paint', [oval((x, 0, z), Y, (.25, 0, .97), w, h, n, 2.6) for x, z, w, h in ((.225, .945, .075, .030), (.250, .950, .125, .050), (.300, .955, .140, .066), (.350, .950, .118, .066), (.385, .942, .080, .054))])
    p.loft('lens', [oval((x, 0, .940), Y, (.25, 0, .97), w, h, n, 2.2) for x, w, h in ((.375, .072, .050), (.392, .066, .045), (.402, .040, .027), (.405, .010, .007))])
    p.rbox('trim', .215, .262, -.070, .070, .962, 1.002, r=.012, seg=1)
    for s in (-1, 1):
        p.path('steel', [(.29, s * .10, .955), (.265, s * .20, .965), (.225, s * .335, .955)], .011, n=n // 3, bend=.05); p.path('trim', [(.243, s * .245, .961), (.218, s * .355, .954)], .0175, n=n // 2)
        p.path('chrome', [(.275, s * .19, .955), (.315, s * .22, .945), (.290, s * .335, .930)], .006, n=6, bend=.02)
        # 뒤거울
        p.path('steel', [(.265, s * .185, .965), (.275, s * .215, 1.06), (.262, s * .262, 1.145)], .005, n=6, bend=.04)
        with p.at(.262, s * .270, 1.180, pitch=90, yaw=90): p.lathe('trim', [(.030, .020), (.052, .010), (.056, -.004), (.052, -.008)], n=n, cap0=True); p.lathe('mirror', [(.050, -.0085), (.0502, -.0080)], n=n)
        p.rbox('amber', -.862, -.815, s * .118 - .022, s * .118 + .022, .610, .650, r=.010, seg=1)
    # 엔진과 구동부, 소음기
    p.loft('steel', [oval((x, .100, z), Y, Z, w, h, n // 2, 3) for x, z, w, h in ((-.69, .225, .030, .060), (-.66, .225, .045, .090), (-.54, .222, .048, .098), (-.34, .245, .048, .080), (-.22, .255, .046, .080), (-.19, .255, .030, .055))])
    p.rbox('trim', -.37, -.17, -.09, .07, .19, .33, r=.03, seg=1 if far else 2)
    p.path('steel', [(-.22, -.05, .21), (-.27, -.12, .15), (-.42, -.135, .16)], .014, n=8, bend=.05)
    p.loft('steel', [oval((x, -.135, z), Y, Z, w, h, n // 2, 2.2) for x, z, w, h in ((-.40, .165, .018, .020), (-.44, .175, .045, .052), (-.74, .235, .048, .056), (-.79, .245, .036, .042))]); p.seg('trim', (-.79, -.135, .250), (-.835, -.135, .262), .012, n=8)
    if not far: p.rbox('chrome', -.70, -.47, -.196, -.182, .185, .255, r=.006, seg=1)
    # 짐받이, 뒷등, 번호판, 받침대
    for s in (-1, 1): p.path('steel', [(-.74, s * .085, .735), (-.80, s * .085, .800), (-1.00, s * .080, .805)], .008, n=6, bend=.05)
    for x in (-.83, -.91, -.99): p.seg('steel', (x, -.085, .805), (x, .085, .805), .007, n=6)
    p.rbox('red', -.925, -.875, -.060, .060, .615, .665, r=.014, seg=1 if far else 2)
    p.fender('trim', (-.565, 0, R), .262, .055, 95, 170, n=6 if far else 14, drop=.02)
    p.bar('trim', (-.80, 0, .52), (-.885, 0, .36), .09, .010)
    def number(d, k):
        d.rectangle([0, 0, 200 * k, 100 * k], fill='#dcdcd2'); d.text((62 * k, 8 * k), '朝霧市', font=font(24 * k), fill='#2c4666'); d.text((14 * k, 48 * k), 'あ', font=font(26 * k), fill='#2c4666'); d.text((52 * k, 38 * k), '27-14', font=font(50 * k), fill='#2c4666')
    p.mat('plate', '#ffffff', .4, tex=supersample((200, 100), number, 2))
    V = [(-.852, .100, .382), (-.852, -.100, .382), (-.812, -.100, .474), (-.812, .100, .474)]; V = [(x - .024, y, z) for x, y, z in V]
    p.add('plate', V, [0, 2, 1, 0, 3, 2], [(0, 1), (1, 1), (1, 0), (0, 0)]); p.add('trim', [(x + .002, y, z) for x, y, z in V], [0, 1, 2, 0, 2, 3], [(0, 0)] * 4)
    for s in (-1, 1): p.path('steel', [(-.36, s * .055, .19), (-.42, s * .095, .010), (-.47, s * .100, .010)], .010, n=6, bend=.03)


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


import street_plants  # noqa: E402,F401  화분
import street_harbor  # noqa: E402,F401  항구
import street_home  # noqa: E402,F401  집 앞 물건
import street_laundry  # noqa: E402,F401  빨래
import street_mouth  # noqa: E402,F401  상점가 입구
import street_mid  # noqa: E402,F401  상점가 가운데
import street_foot  # noqa: E402,F401  육교 계단 발치
import street_row  # noqa: E402,F401  상점가 동쪽
import street_ground  # noqa: E402,F401  길바닥
import street_lane  # noqa: E402,F401  비탈 골목의 전봇대·쪽문·발
import street_ridge  # noqa: E402,F401  고갯마루 비탈길
import street_shop  # noqa: E402,F401  가게 앞과 골목 구석
import street_shrine  # noqa: E402,F401  신사
import street_signs  # noqa: E402,F401  거울·표지·자판기·우체통
import street_school  # noqa: E402,F401  학교 큰 계단 발치
import street_tile  # noqa: E402,F401  학교 밑 타일 길
import street_back  # noqa: E402,F401  타일 길 옆 골목
import street_pass  # noqa: E402,F401  학교 뒤 타일 계단
import street_garden  # noqa: E402,F401  학교 쪽 네 구간을 다시 다듬으며 더한 것
import street_east  # noqa: E402,F401  본통 동쪽 절반
import street_crest  # noqa: E402,F401  서부 능선 산책길
import street_fold  # noqa: E402,F401  서부 능선 아랫길
import street_avenue  # noqa: E402,F401  참배길 건널목 앞 큰길
import street_gakko  # noqa: E402,F401  학교 동쪽 골목
import street_hill  # noqa: E402,F401  화강암 계단 둘레
import street_cars  # noqa: E402,F401  세워 둔 차
import street_rear  # noqa: E402,F401  상점가 남쪽 뒷골목 어귀
import street_rear_wall  # noqa: E402,F401  같은 골목 벽의 관과 계량기
import street_rear_shop  # noqa: E402,F401  같은 골목의 차양과 칠판, 자전거
import street_bridge  # noqa: E402,F401  육교 가운데와 북쪽 끝의 길가
import street_bridge_back  # noqa: E402,F401  같은 구간의 집 뒷면과 계단 밑
import street_tea  # noqa: E402,F401  찻집 뒷벽 밑의 화분과 통
import street_crossing  # noqa: E402,F401  서부 큰 건널목


def main():
    OUT.mkdir(parents=True, exist_ok=True); table = OUT / 'street.json'
    info = json.loads(table.read_text()) if table.exists() else {}
    for name in sys.argv[1:] or PROPS:
        fn, note, two = PROPS[name]; row = {'note': note}
        for far in ((False, True) if two else (False,)):
            p = Street(name); fn(p, far)
            if far:  # 멀리 모델은 그림도 절반으로 줄인다.
                for m in p.mats.values():
                    if m['tex'] is not None and min(m['tex'].size) >= 64: m['tex'] = m['tex'].resize([v // 2 for v in m['tex'].size], Image.LANCZOS)
            size = p.write_glb(OUT / f"{name}{'_far' if far else ''}.glb")
            row['far_tris' if far else 'tris'] = int(p.tris())
            if not far:
                lo, hi = p.bounds(); lo, hi = lo.tolist(), hi.tolist()
                row['low'] = [round(v, 3) for v in (lo[0], lo[2], -hi[1])]; row['high'] = [round(v, 3) for v in (hi[0], hi[2], -lo[1])]
            print(f"{name:14s} {'멀리' if far else '가까이'} 삼각형 {p.tris():6d}  {size/1024:6.0f} KB")
        info[name] = row
    table.write_text(json.dumps(info, ensure_ascii=False, indent=1) + '\n')


if __name__ == '__main__':
    main()
