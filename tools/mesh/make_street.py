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

# ---------------------------------------------------------------- 실외기 받침. 실외기는 street_ac.py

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
        if big: p.lathe('china', [(.020, .010), (.052, .014), (.056, .026), (.034, .040), (.034, .052), (.066, .060), (.070, .072), (.042, .094), (.040, .108), (.054, .118), (.053, .130), (.032, .142), (.040, .158), (.036, .172), (.018, .180)], n=n, cap0=False)
        else: p.lathe('china', [(.016, .004), (.036, .010), (.038, .028), (.023, .042), (.023, .052), (.036, .062), (.033, .080), (.012, .088)], n=n, cap0=False)
        if not p.far: p.lathe('zinc_paint', [(.030, 0), (.030, .008), (.012, .012)], n=10, cap0=False); p.seg('zinc_paint', (0, 0, -.115 if big else -.085), (0, 0, .01), .009, n=6); p.lathe('zinc_paint', [(.017, -.092 if big else -.074), (.017, -.078 if big else -.062)], n=6)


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


def post_skin(w, h, z0, z1):
    """기둥 아랫부분의 살. 사람 눈높이라 밑동의 때, 벗겨진 벽보, 이음 자국까지 그린다. 앞(-y)은 u .75."""
    rng = np.random.default_rng(83); a = np.asarray(concrete(w, h, '#a5a299', 83), float)
    z = np.linspace(z1, z0, h)[:, None]; u = (np.arange(w)[None, :] + .5) / w
    def wrap(cw, ch): # 가로 cw, 세로 ch 크기의 얼룩. 둘레로 이어진다
        n = rng.random((max(2, h // ch) + 1, max(2, w // cw))); n = np.concatenate([n[:, -2:], n, n[:, :2]], 1); k = w / (n.shape[1] - 4)
        im = Image.fromarray((n * 255).astype(np.uint8)).resize((round(n.shape[1] * k), h), Image.BICUBIC); return np.asarray(im, float)[:, round(2 * k):round(2 * k) + w] / 255
    def over(m, tone, k): nonlocal a; m = (np.clip(m, 0, 1) * k)[..., None]; a = a * (1 - m) + np.array(tone) * m
    def off(c): return (u - c + .5) % 1 - .5
    grit = .5 * wrap(5, 5) + .5 * wrap(14, 14); col = wrap(7, 700); broad = wrap(60, 90)
    # 비가 덜 드는 쪽의 누런 때와 세로로 흐른 자국
    seam = np.clip((2.8 - z) * 1.6, 0, 1); over(np.exp(-(off(.30) / .17) ** 2) * (.45 + .8 * broad) * seam, (112, 106, 88), .42); over((wrap(9, 420) - .60) * 3.2 * (.3 + broad) * seam, (88, 84, 74), .34)
    # 벽보를 붙였다 뗀 희끗한 자리. 풀이 세로로 긁혀 남았다
    film = np.exp(-(off(.62) / .10) ** 6) * np.clip((z - 1.32) * 9, 0, 1) * np.clip((2.45 - z) * 5, 0, 1); over(film * np.clip((wrap(4, 60) * .6 + grit * .6 - .38) * 4, 0, 1), (196, 194, 186), .55)
    # 찢겨 남은 풀 자국 둘. 가장자리만 짙다
    for c, zc, ru, rz, q in ((.775, 1.66, .062, .20, 0), (.790, 1.40, .060, .075, 1), (.33, 1.72, .07, .13, 2)):
        d = np.sqrt((off(c) / ru) ** 2 + ((z - zc) / rz) ** 2) + (wrap(30, 40) - .5) * .9 + (wrap(9, 14) - .5) * .7 + (grit - .5) * .8
        over(np.clip((1.05 - d) * 4, 0, 1), (150, 138, 120), .45); over(np.exp(-((d - .92) / .22) ** 2) * np.clip((wrap(20, 46) - .40) * 4, 0, 1) * np.clip((grit - .30) * 4, 0, 1), (70, 54, 44), .85); over(np.clip((.95 - d) * 4, 0, 1) * np.clip((wrap(5, 26) * .5 + grit * .5 - .55) * 8, 0, 1), (84, 66, 54), .75)
    # 땅에 묻혔다 드러난 높이에 남은 줄
    line = 1.20 + (wrap(90, h) - .5) * .02; over(np.exp(-((z - line) / .006) ** 2) * (.4 + .7 * wrap(30, h)), (118, 96, 64), .7); over(np.clip((line - z) * 60, 0, 1), (150, 148, 138), .16)
    # 실금과 떨어져 나간 살
    for c, t, b in ((.53, 2.7, 1.9), (.07, 1.7, .6), (.91, .75, .1)):
        x = c + np.cumsum(rng.normal(0, .0011, h))[:, None]; over(np.exp(-(off(x) * w / .9) ** 2) * ((z < t) & (z > b)), (62, 59, 52), .6)
    chip = np.clip((wrap(18, 18) - .80) * 12, 0, 1) * np.clip((.9 - z) * 2, .12, 1); over(chip * np.clip(grit * 1.6, 0, 1), (120, 112, 98), .34); over(np.clip(np.roll(chip, 2, 0) - chip, 0, 1), (60, 57, 50), .4)
    # 튄 흙과 물때. 결마다 높이가 다르고 땅에서 가장 짙다
    top = .12 + .16 * wrap(120, 700) + .13 * col * wrap(40, 700) + .05 * wrap(3, 90); foot = np.clip((top - z) / .20, 0, 1) ** 1.3; over(foot * (.55 + .5 * grit), (56, 52, 43), .80); over(np.clip((.06 - z) / .05, 0, 1) * (.4 + .7 * grit), (74, 78, 52), .25)
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def stripes(w, h):
    """노랑과 검정이 번갈아 선 반사 띠. 볕 드는 쪽은 노랑이 하얗게 바랬다."""
    rng = np.random.default_rng(86); y = (np.arange(h)[:, None] + .5) / h; u = (np.arange(w)[None, :] + .5) / w; t = (u * 7) % 1
    m = (np.clip((.27 - np.abs(t - .5)) * w / 7 + .5, 0, 1) * np.clip((.445 - np.abs(y - .5)) * h + .5, 0, 1))[..., None]
    fade = (np.clip(.25 + .75 * np.cos((u - .92) * 2 * np.pi), 0, 1) * np.ones((h, 1)))[..., None]
    lit = np.array([214, 164, 38]) * (1 - fade) + np.array([205, 199, 176]) * fade; a = lit * m + np.array([39, 38, 36]) * (1 - m)
    n = .5 * noise(w, h, 7, rng) + .5 * noise(w, h, 26, rng); a = a * (.80 + .28 * n)[..., None]; g = np.clip((n - .60) * 7, 0, 1)[..., None] * .55
    a = a * (1 - g) + np.array([120, 114, 98]) * g; return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def curved(p, mat, z, h, half, turn, k, far):
    """둥근 기둥에 감긴 얇은 판. turn 0 이 앞이고 half 는 반쪽 각."""
    n = 3 if far else 8; R = pole_r(z) + k; V, UV = [], []
    for i in range(n + 1):
        t = -half + 2 * half * i / n + turn
        for j in (0, 1): V.append((R * math.sin(t), -R * math.cos(t), z + j * h)); UV.append((i / n, 1 - j))
    p.add(mat, V, sum(([2 * i, 2 * i + 2, 2 * i + 3, 2 * i, 2 * i + 3, 2 * i + 1] for i in range(n)), []), UV, smooth=True)


def tie(p, z, k=.004, twist=0.):
    """감아 꼰 철사 두 가닥."""
    if p.far: return
    for q in (-.006, .006): p.ring('zinc_paint', (0, 0, z + q), pole_r(z) + k, .0022, axis='z', n=26, m=4)
    r = pole_r(z) + k; x, y = r * math.sin(twist), -r * math.cos(twist)
    p.path('zinc_paint', [(x, y, z), (x * 1.10, y * 1.10, z - .006), (x * 1.13, y * 1.13, z - .035), (x * 1.05, y * 1.05, z - .055)], .0032, n=5, bend=.01)


def plates(p):
    def worn(im, seed):
        w, h = im.size; rng = np.random.default_rng(seed); a = np.asarray(im, float); s = np.asarray(Image.fromarray((rng.random((3, w // 7)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), float) / 255
        k = (np.clip(s - .35, 0, 1) * .55 + .16 * noise(w, h, 14, rng))[..., None]; return Image.fromarray((a * (1 - k) + np.array([112, 104, 88]) * k).clip(0, 255).astype(np.uint8))
    def number(d, k):
        d.rectangle([0, 0, 96 * k, 512 * k], fill='#d9d9cf')
        for i, t in enumerate('朝霧幹線'): d.text((22 * k, (26 + 66 * i) * k), t, font=font(52 * k), fill='#46505a')
        d.text((18 * k, 320 * k), '12', font=font(56 * k), fill='#46505a'); d.text((34 * k, 392 * k), '左', font=font(30 * k), fill='#46505a'); d.text((34 * k, 436 * k), '三', font=font(30 * k), fill='#46505a')
    def small(d, k):
        d.rectangle([0, 0, 64 * k, 136 * k], fill='#8d897d')
        d.rounded_rectangle([3 * k, 2 * k, 61 * k, 62 * k], 5 * k, fill='#dddcd2'); d.ellipse([17 * k, 14 * k, 47 * k, 46 * k], outline='#54585a', width=5 * k); d.line([(32 * k, 30 * k), (32 * k, 54 * k)], fill='#54585a', width=5 * k)
        d.rounded_rectangle([3 * k, 72 * k, 61 * k, 133 * k], 5 * k, fill='#d3cdba'); d.line([(16 * k, 118 * k), (48 * k, 86 * k)], fill='#77705f', width=6 * k)
    p.mat('plate', '#ffffff', .45, tex=worn(supersample((96, 512), number, 2), 87)); p.mat('tag', '#ffffff', .5, tex=worn(supersample((64, 136), small, 2), 88))
    # 길쭉한 번호판은 납작한 판을 철사로 묶은 것이다
    for s, z in ((1, 2.62), (-1, 2.70)):
        r = pole_r(z); y = -r - .006
        with p.at(yaw=0 if s > 0 else 180): p.box('plate', -.052, .052, y - .004, y, z, z + .56, fit=('-y',))
        for q in (.05, .51): tie(p, z + q, .004, .9 * s)
    curved(p, 'tag', 1.93, .155, .235, .10, .003, p.far)


def steps(p, z0, z1):
    for i, z in enumerate(np.arange(z0, z1, .45)):
        s = 1 if i % 2 else -1; r = pole_r(z)
        p.seg('zinc_paint', (s * (r - .02), .03, z), (s * (r + .15), .03, z), .009, n=4 if p.far else 8)
        if not p.far:
            with p.at(s * (r + .15), .03, z, roll=90 * s): p.lathe('zinc_paint', [(.017, 0), (.017, .010)], n=8)


@prop('pole', '콘크리트 전봇대. 높이 10.3 m. 완금 두 줄, 통신선 걸이, 배관, 번호판, 밑동의 반사 띠. pole_guard·pole_trans·pole_lamp 를 같은 자리에 겹쳐 놓는다')
def _(p, far):
    pole_mats(p, far); N = p.N
    p.mat('low', '#ffffff', .92, tex=post_skin(*((192, 576) if far else (512, 1536)), -.6, 2.8)); p.mat('shaft', '#ffffff', .92, tex=concrete(256, 1024, '#a5a299', 84))
    p.lathe('low', [(pole_r(z), z) for z in (-.6, 0, 1.4, 2.8)], n=N, cap0=False, cap1=False)
    # 밑동의 반사 띠. pole_guard 를 겹치면 그 안에 숨는다
    p.mat('stripe', '#ffffff', .5, tex=stripes(512, 256)); f = lambda z, k: (pole_r(z) + k, z); p.lathe('stripe', [f(.62, .007), f(1.30, .007)], n=N, cap0=False, cap1=False)
    for z in (.625, 1.295): p.lathe('black', [f(z - .013, .001), f(z - .013, .0105), f(z + .013, .0105), f(z + .013, .001)], n=N, cap0=False, cap1=False)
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
    # 집으로 가는 전선을 잡는 사기 실패와 남은 선을 감아 둔 타래, 선에 매단 이음통
    for z, a in ((7.35, -.5), (7.35, .5), (7.12, 2.5), (6.72, .9)):
        c, q = math.sin(a), -math.cos(a); r = pole_r(z)
        if z != 7.12 or not far: band(p, z, .035)
        p.bar('zinc_paint', (c * r, q * r, z), (c * (r + .07), q * (r + .07), z), .022, .030)
        if not far:
            with p.at(c * (r + .09), q * (r + .09), z - .045): p.lathe('china', [(.012, 0), (.034, .006), (.036, .022), (.020, .036), (.020, .054), (.036, .068), (.034, .084), (.012, .090)], n=12)
            for h in (-.052, .050): p.seg('zinc_paint', (c * (r + .03), q * (r + .03), z + h), (c * (r + .105), q * (r + .105), z + h), .006, n=5)
    r = pole_r(5.55)
    for i in range(1 if far else 5): p.ring('black', (.012 * (i % 3) - .01, -r - .035 - .011 * (i % 2), 5.50 - .006 * i), .150 + .007 * (i * 2 % 5), .012 if far else .0065, axis='y', n=12 if far else 26, m=4 if far else 5)
    if not far:
        for t in (.6, 2.6, 4.7): p.bar('plate', (.140 * math.cos(t), -r - .052, 5.49 + .140 * math.sin(t)), (.176 * math.cos(t), -r - .052, 5.49 + .176 * math.sin(t)), .010, .030)
    p.path('black', [(.05, -r - .03, 5.36), (.15, -r + .01, 5.22), (r + .025, .02, 5.12), (.10, r - .02, 5.06), (.03, r + .05, 5.05)], .008, n=4 if far else 7, bend=.06)
    # 꼭대기 쇠모자와 기둥을 따라 내려오는 접지선
    p.lathe('zinc_paint', [(pole_r(10.2) + .004, 10.20), (pole_r(10.3) + .004, POLE_H + .004), (.05, POLE_H + .045), (.004, POLE_H + .05)], n=N, cap0=False)
    p.path('black', [(-.60 * pole_r(9.4) - .06, -pole_r(9.4) * .80 - .04, 9.5), (-.66 * pole_r(9.0) - .004, -pole_r(9.0) * .75 - .004, 9.1), (-.66 * pole_r(3.4) - .004, -pole_r(3.4) * .75 - .004, 3.4)], .006, n=4 if far else 6, bend=.05)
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


import street_ac  # noqa: E402,F401  실외기
import street_bike  # noqa: E402,F401  자전거. 이것을 몸통으로 쓰는 파일보다 먼저
import street_heater  # noqa: E402,F401  온수기와 세탁기
import street_meter  # noqa: E402,F401  계량기와 환기구
import street_utility  # noqa: E402,F401  흰 가스 계량기, 소화기 통, 가스 조정기
import street_wallbox  # noqa: E402,F401  골목 벽의 계량기, 우편함, 단자함
import street_goods  # noqa: E402,F401  가게 앞 진열장·의자, 호스함, 철제함
import street_stall  # noqa: E402,F401  전화 부스, 긴 의자, 수납 상자, 특가 수레, 헌책 수레
import street_yard  # noqa: E402,F401  호텔 앞마당 의자·탁자·파라솔, 계단 발치등
import street_scooter  # noqa: E402,F401  스쿠터
import street_plants  # noqa: E402,F401  화분
from street_plants import LEAN  # noqa: E402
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
import street_train  # noqa: E402,F401  바닷가 본선의 전철


def main():
    OUT.mkdir(parents=True, exist_ok=True); table = OUT / 'street.json'
    info = json.loads(table.read_text()) if table.exists() else {}
    for name in sys.argv[1:] or PROPS:
        fn, note, two = PROPS[name]; row = {'note': note}
        for far in ((False, True) if two else (False,)):
            p = Street(name); p.coarse = far; p.lean = far and name in LEAN; fn(p, far and not p.lean)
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
