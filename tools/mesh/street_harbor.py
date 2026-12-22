"""항구와 바닷가: 밧줄, 그물 더미, 부표, 문어 단지, 생선 상자, 말린 생선, 계선주, 타이어, 구명환."""
import math
import numpy as np
from PIL import Image, ImageDraw
from street_lib import paint, prop, oval, noise, supersample
from street_signs import wear, letters
from street_shop import planks
from street_stone import ball, blend, carve, wrap

X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)


def twist(p, name, tone, seed):
    """꼰 밧줄 그림. path 의 그림 좌표는 둘레가 0~1, 길이는 m 다."""
    im = np.asarray(paint(tone, seed, 128, streak=0, dirt=0, edge=0, fade=.16), float); y, x = np.mgrid[0:128, 0:128] / 128; im = im * (.62 + .46 * np.sin(math.pi * ((x * 3 + y * 6) % 1)))[..., None]; p.mat(name, '#ffffff', .95, tex=Image.fromarray(im.clip(0, 255).astype(np.uint8)))


def rope(p, mat, pts, r, n, pitch=9., steps=6):
    """꼬임이 촘촘히 보이도록 길이 쪽 그림을 줄인 밧줄."""
    part = p.parts.get(mat, [[], [], []])[2]; old = len(part); p.path(mat, pts, r, n=n, bend=r * 2, steps=steps); part = p.parts[mat][2]
    for i in range(old, len(part)): part[i] = part[i] * (1, .012 / r * pitch / 2)


@prop('rope_coil', '둥글게 사려 둔 굵은 밧줄. 지름 0.72 m, 높이 0.24 m. 색을 주면 밧줄에 곱한다')
def _(p, far):
    twist(p, 'rope_paint', '#a08f68', 331); rng = np.random.default_rng(332); r = .021; n = 5 if far else 8; k = 12 if far else 24; L = []
    for layer in range(5):
        for turn in range(3 if layer < 4 else 2):
            R = .33 - .043 * (turn if layer % 2 == 0 else 2 - turn) - .008 * layer; w = rng.uniform(-.008, .008, 3)
            for i in range(k): t = 6.28319 * i / k; L.append((R * math.cos(t) + w[0] + .006 * math.sin(3 * t + w[2] * 400), R * math.sin(t) + w[1], r + layer * .038 + .004 * math.sin(2 * t + turn)))
    L += [(.30, -.14, .20), (.40, -.22, .06), (.52, -.24, r), (.66, -.16, r)]; rope(p, 'rope_paint', L, r, n, steps=2)


@prop('net_pile', '접어 쌓은 고기 그물과 줄에 꿴 부표. 폭 1.50 m, 깊이 0.95 m, 높이 0.50 m. 색을 주면 그물에 곱한다')
def _(p, far):
    im = Image.new('RGB', (256, 256), '#2c4a45'); d = ImageDraw.Draw(im); rng = np.random.default_rng(333)
    for q in range(2):
        for i in range(-16, 32): c = tuple(int(v * rng.uniform(.75, 1.2)) for v in ((74, 112, 104), (60, 98, 92))[q]); d.line([(i * 16, 0), (i * 16 + 256 * (1 if q else -1), 256)], fill=c, width=2)
    a = np.asarray(im, float) * (.72 + .5 * noise(256, 256, 30, rng))[..., None]; p.mat('net_paint', '#ffffff', .95, tex=Image.fromarray(a.clip(0, 255).astype(np.uint8))); f0 = [ball(c, r) for c, r in (((-.30, -.45, .14), (.42, .36, .20)), ((.28, -.42, .12), (.42, .33, .18)), ((-.08, -.40, .28), (.40, .30, .17)), ((.20, -.50, .26), (.26, .22, .15)), ((-.42, -.32, .27), (.20, .20, .13)))]; g = blend(f0, .10)
    # 접힌 주름을 겉면에 새긴다.
    f = lambda P: g(P) + .013 * np.sin(P[..., 0] * 34 + 5 * np.sin(P[..., 1] * 7 + P[..., 2] * 9)) + .010 * np.sin(P[..., 1] * 46 + P[..., 0] * 14 + P[..., 2] * 30) * (not far); p.crease = math.cos(math.radians(75)); carve(p, 'net_paint', f, (-.82, -.90, .0), (.82, .02, .54), .055 if far else .024); wrap(p, 'net_paint', .42)
    twist(p, 'rope', '#5c6f62', 334); p.mat('float', '#ffffff', .55, tex=paint('#b5682f', 335, 128, streak=.1, dirt=.3, edge=0, fade=.18)); C = [(-.70, -.55, .05), (-.50, -.62, .29), (-.22, -.63, .37), (.06, -.67, .37), (.32, -.66, .35), (.56, -.60, .23), (.74, -.70, .05), (.60, -.86, .05), (.34, -.92, .05)]; rope(p, 'rope', C, .008, 4 if far else 7)
    P = np.array(C, float)
    for i in range(len(C) - 1):
        for t in (.25, .75):
            o = P[i] * (1 - t) + P[i + 1] * t + (0, 0, .006); v = P[i + 1] - P[i]; v /= np.linalg.norm(v); a = np.cross(v, Z); a /= np.linalg.norm(a); b = np.cross(v, a); n = 8 if far else 18; p.loft('float', [oval(o + v * s, a, b, r, r, n, 2) for s, r in ((-.058, .014), (-.050, .032), (-.020, .042), (.020, .042), (.050, .032), (.058, .014))])


@prop('buoys', '줄로 묶어 둔 부표 다섯 개. 주황 셋, 검정 둘. 폭 1.05 m, 높이 0.62 m')
def _(p, far):
    n = 16 if far else 36; p.mat('orange', '#ffffff', .5, tex=paint('#b8602c', 336, 256, streak=.2, dirt=.4, edge=0, fade=.18)); p.mat('black', '#ffffff', .6, tex=paint('#34383a', 337, 256, streak=.25, dirt=.4, edge=0, fade=.2)); twist(p, 'rope', '#7f8a7a', 338); E = []
    for x, y, z, r, m, yaw, tip in ((-.33, -.30, .19, .19, 'orange', 20, 74), (.08, -.32, .20, .20, 'orange', -35, 80), (.44, -.28, .165, .165, 'black', 60, 68), (-.12, -.27, .475, .16, 'black', 10, 62), (.24, -.27, .445, .145, 'orange', -60, 70)):
        with p.at(x, y, z, yaw=yaw, pitch=tip):
            A = np.linspace(-math.pi / 2 + .06, math.pi / 2 - .34, 7 if far else 15); p.lathe(m, [(r * math.cos(t), r * math.sin(t)) for t in A] + [(r * .30, r * 1.02), (r * .26, r * 1.10), (r * .26, r * 1.24), (r * .20, r * 1.30)], n=n); p.ring('rope', (0, 0, r * 1.26), .030, .008, axis='x', n=8 if far else 16, m=4 if far else 7); E.append((p.T @ np.array((0, 0, r * 1.36, 1.)))[:3])
    for a, b in zip(E, E[1:]): c = (a + b) / 2; c[2] = max(.012, c[2] - .10); c[1] -= .05; rope(p, 'rope', [a, c, b], .008, 4 if far else 7)


@prop('octopus_pots', '줄에 묶어 쌓은 문어 단지 열한 개. 폭 1.10 m, 높이 0.50 m')
def _(p, far):
    n = 14 if far else 30; im = np.asarray(paint('#8a6a50', 339, 256, streak=.1, dirt=.2, edge=0, fade=.2), float); rng = np.random.default_rng(340); m = np.clip((noise(256, 256, 9, rng) * .6 + noise(256, 256, 40, rng) * .4 - .56) * 5, 0, 1)[..., None] * .35; im = im * (1 - m) + np.array([172, 166, 150]) * m; p.mat('pot', '#ffffff', .9, tex=Image.fromarray(im.clip(0, 255).astype(np.uint8))); p.mat('dark', '#1a1410', 1.); twist(p, 'rope', '#4c6a5e', 341); prof = [(.050, 0), (.075, .010), (.098, .070), (.102, .130), (.090, .200), (.066, .240), (.064, .255), (.078, .275), (.080, .290), (.066, .290), (.056, .262)]; M = []
    for row, k in enumerate((5, 4, 2)):
        for i in range(k):
            x = (i - (k - 1) / 2) * .212 + rng.uniform(-.006, .006)
            with p.at(x, -.02 + rng.uniform(-.015, .0), .103 + row * .178, pitch=90, roll=0, yaw=rng.uniform(-3, 3)): p.lathe('pot', prof, n=n, cap1=False); p.disc('dark', 0, 0, .258, .058, n); p.lathe('rope', [(.069, .238), (.078, .241), (.078, .251), (.069, .254)], n=n, cap0=False, cap1=False); M.append((p.T @ np.array((0, -.075 if row else .075, .247, 1.)))[:3])
    for a, b in zip(M, M[1:]): c = (a + b) / 2 + (0, -.035, -.045); c[2] = max(.010, c[2]); rope(p, 'rope', [a, c, b], .0055, 4 if far else 6)


@prop('fish_box', '파란 생선 상자. 폭 0.68 m, 깊이 0.44 m, 높이 0.22 m. 0.20 m 간격으로 쌓는다. 색을 주면 상자에 곱한다')
def _(p, far):
    m = 'box_paint'; p.mat(m, '#ffffff', .55, tex=paint('#47708a', 342, 256, streak=.15, dirt=.35, edge=.06, fade=.14)); w, d, h, t = .33, .21, .22, .010
    for y in (-1, 1): p.rbox(m, -w, w, min(y * d, y * (d - t)), max(y * d, y * (d - t)), 0, h, r=.003, seg=1); p.rbox(m, -w - .012, w + .012, min(y * (d + .012), y * (d - .002)), max(y * (d + .012), y * (d - .002)), h - .026, h, r=.004, seg=1)
    for x in (-1, 1):
        for a in ((-d, d, 0, .135), (-d, -.055, .135, h), (.055, d, .135, h), (-.055, .055, .175, h)): p.rbox(m, min(x * w, x * (w - t)), max(x * w, x * (w - t)), *a, r=.003, seg=1)
        p.rbox(m, min(x * (w + .012), x * (w - .002)), max(x * (w + .012), x * (w - .002)), -d, d, h - .026, h, r=.004, seg=1)
    p.box(m, -w + t, w - t, -d + t, d - t, .010, .018)
    if not far:
        for i in range(9):
            for y in (-1, 1): x = -w + .04 + i * (2 * w - .08) / 8; p.box(m, x - .005, x + .005, min(y * d, y * (d + .006)), max(y * d, y * (d + .006)), .01, h - .026)
    im = supersample((256, 72), lambda q, k: (q.rectangle([0, 0, 256 * k, 72 * k], fill='#47708a'), letters(q, k, '朝霧漁協', 128, 36, 46, '#c9cfcb'))); p.mat('mark', '#ffffff', .55, tex=wear(im, 343, .1, .25, .2)); p.face('mark', (-.16, -d - .0068, .075), X, Z, .32, .09, fit=True)


@prop('fish_rack', '생선을 말리는 나무 발과 받침. 폭 1.50 m, 깊이 0.70 m, 높이 0.95 m')
def _(p, far):
    s = 1 if far else 2; p.mat('wood', '#ffffff', .85, tex=planks('#8b775c', 344)); p.mat('net', '#ffffff', .8, tex=net_skin(), mask=True, double=True)
    for x in (-.68, .68):
        for y in (-.62, -.08): p.rbox('wood', x - .025, x + .025, y - .025, y + .025, -.02, .74 + .30 * (y + .35) - .005, r=.004, seg=1)
        p.bar('wood', (x, -.62, .20), (x, -.08, .20), .035, .030)
    p.bar('wood', (-.68, -.08, .30), (.68, -.08, .30), .035, .030); tip = math.degrees(math.atan(.30))
    with p.at(0, -.35, .765, pitch=tip):
        for y in (-.34, .34): p.rbox('wood', -.75, .75, y - .022, y + .022, -.018, .018, r=.004, seg=s)
        for x in (-.73, -.245, .245, .73): p.rbox('wood', x - .020, x + .020, -.33, .33, -.016, .016, r=.004, seg=s)
        p.face('net', (-.72, -.33, .004), X, Y, 1.44, .66, tile=.09); fish(p, far, [(-.60 + .24 * i, .165 - .33 * j, .016) for j in range(2) for i in range(6)])


def net_skin():
    im = Image.new('RGBA', (64, 64), (70, 104, 112, 0)); d = ImageDraw.Draw(im)
    for k in range(0, 65, 16): d.line([(k, 0), (k, 64)], fill=(74, 108, 116, 255), width=2); d.line([(0, k), (64, k)], fill=(74, 108, 116, 255), width=2)
    return im


def fish(p, far, spots):
    """배를 갈라 펼친 전갱이. 잎 모양 윤곽에 살과 가운데 뼈를 그린다."""
    w, h = 320, 192; y, x = np.mgrid[0:h, 0:w]; u, v = x / w, (y / h - .5) * 2; body = np.interp(u, (0, .04, .16, .40, .66, .80, .86, 1.), (.10, .42, .74, .88, .56, .16, .14, .60)); rng = np.random.default_rng(345); a = np.ones((h, w, 3)) * np.array([176, 144, 108]); a *= (.86 + .24 * noise(w, h, 22, rng))[..., None]; rib = (np.abs(((u * 26 - np.abs(v) * 3) % 1) - .5) < .10) * .12; a *= (1 - rib)[..., None]; bone = np.exp(-((v - .06) / .035) ** 2) * (u > .15) * (u < .84) * .55; a = a * (1 - bone[..., None]) + np.array([112, 74, 56]) * bone[..., None]; rim = np.clip((np.abs(v) / np.maximum(body, .01) - .80) / .20, 0, 1)[..., None]; a = a * (1 - rim) + np.array([92, 98, 102]) * rim; head = np.clip((.17 - u) * 14, 0, 1)[..., None] * .7; a = a * (1 - head) + np.array([104, 84, 68]) * head; tail = np.clip((u - .84) * 14, 0, 1)[..., None]; a = a * (1 - tail) + np.array([110, 100, 84]) * tail
    p.mat('fish', '#ffffff', .45, tex=Image.fromarray(a.clip(0, 255).astype(np.uint8)), double=True); U = np.linspace(0, 1, 7 if far else 17); B = np.interp(U, (0, .04, .16, .40, .66, .80, .86, 1.), (.10, .42, .74, .88, .56, .16, .14, .60)); K = 3 if far else 5; rng = np.random.default_rng(346)
    for x, y, z in spots:
        with p.at(x + rng.uniform(-.012, .012), y + rng.uniform(-.012, .012), z, yaw=90 + rng.uniform(-7, 7), scale=rng.uniform(.92, 1.06)):
            V = [((a - .5) * .25, q * b * .060, .004 + .007 * abs(q) ** 2 * b + .004 * math.sin(a * 6)) for a, b in zip(U, B) for q in np.linspace(-1, 1, K)]; UV = [(a, .5 + q * b * .49) for a, b in zip(U, B) for q in np.linspace(-1, 1, K)]; F = []
            for i in range(len(U) - 1):
                for j in range(K - 1): c = [i * K + j, (i + 1) * K + j, (i + 1) * K + j + 1, i * K + j + 1]; F += [c[0], c[1], c[2], c[0], c[2], c[3]]
            p.add('fish', V, F, UV, smooth=True)


@prop('bollard_sea', '배를 묶는 무쇠 말뚝과 감긴 밧줄. 높이 0.42 m')
def _(p, far):
    n = 18 if far else 44; p.mat('iron', '#ffffff', .6, .2, tex=paint('#4a4744', 347, 256, rust=1.0, streak=.3, dirt=.2, edge=0, fade=.15)); p.lathe('iron', [(.215, 0), (.215, .028), (.200, .036), (.135, .045), (.118, .075), (.108, .15), (.112, .24), (.135, .285), (.180, .315), (.200, .345), (.198, .375), (.170, .402), (.100, .418), (.001, .422)], n=n)
    for i in range(6): a = i * 1.0472; p.lathe_at('iron', .172 * math.cos(a), .172 * math.sin(a), .034, [(.019, 0), (.019, .014), (.010, .020)], 6)
    twist(p, 'rope', '#8d7f60', 348); k = 14 if far else 34; L = [(.137 * math.cos(6.28319 * i / k), .137 * math.sin(6.28319 * i / k), .072 + .037 * i / k) for i in range(int(k * 2.6))]; L = [(.20, .50, .017), (.17, .28, .02)] + L + [(-.24, -.20, .10), (-.36, -.36, .017), (-.52, -.30, .017), (-.60, -.42, .017)]; rope(p, 'rope', L, .017, 5 if far else 9, steps=2)


@prop('tire_fender', '안벽에 매단 헌 타이어. 지름 0.62 m. 안벽 윗모서리가 원점이고 앞(+Z)이 물 쪽')
def _(p, far):
    n = 24 if far else 56; p.mat('rubber', '#ffffff', .9, tex=paint('#2c2d2e', 349, 256, streak=.1, dirt=.3, edge=0, fade=.2)); twist(p, 'rope', '#77705a', 350)
    with p.at(0, -.105, -.62, pitch=90):
        p.lathe('rubber', [(.185, -.075), (.215, -.092), (.270, -.092), (.300, -.075), (.311, -.045), (.313, 0), (.311, .045), (.300, .075), (.270, .092), (.215, .092), (.185, .075), (.190, .062), (.215, .070), (.285, .060), (.292, 0), (.285, -.060), (.215, -.070), (.190, -.062), (.185, -.075)], n=n, cap0=False, cap1=False)
        if not far:
            for i in range(44):
                a = i * 6.28319 / 44
                for z in (-.042, .042): c, s = math.cos(a + z), math.sin(a + z); p.bar('rubber', (.3125 * c, .3125 * s, z - .020), (.3125 * c, .3125 * s, z + .020), .022, .010)
    for x in (-.10, .10): rope(p, 'rope', [(x, .22, .012), (x, .02, .014), (x * .9, -.03, -.03), (x * .7, -.10, -.32), (x * .5, -.105, -.445)], .012, 5 if far else 9)


@prop('lifebuoy', '벽이나 난간에 거는 구명환과 판. 폭 0.72 m, 높이 0.95 m. 판 가운데가 원점')
def _(p, far):
    n = 24 if far else 60; m = 8 if far else 18; im = np.asarray(paint('#c4bfb1', 351, 256, streak=.15, dirt=.15, edge=0, fade=.1), float).copy(); x = np.arange(256) / 256 * 6 % 1.5; im[:, x < .42] = im[:, x < .42] * .12 + np.array([172, 66, 40]) * .88; p.mat('ring', '#ffffff', .6, tex=Image.fromarray(im.clip(0, 255).astype(np.uint8))); p.mat('board', '#ffffff', .6, tex=paint('#3f6076', 352, 256, streak=.3, dirt=.1, rust=.3)); p.rbox('board', -.36, .36, -.022, 0, -.475, .475, r=.012, seg=1 if far else 2); part = p.parts.setdefault('ring', [[], [], [], 0]); p.ring('ring', (0, -.078, -.075), .265, .056, n=n, m=m, a0=20, a1=380)
    # 그림을 둘레 한 바퀴에 맞춘다(ring 은 여섯 번 되풀이한다).
    part[2][-1] = part[2][-1] / (6, 1); twist(p, 'rope', '#b9b29b', 353); L = []
    for q in range(4):
        for t in (0, .25, .5, .75): a = (q + t) * math.pi / 2 + .5; r = .335 + .030 * math.sin(t * math.pi); L.append((r * math.cos(a), -.080, -.075 + r * math.sin(a)))
    rope(p, 'rope', L + [L[0]], .0065, 4 if far else 7); im = supersample((384, 96), lambda d, k: (d.rectangle([0, 0, 384 * k, 96 * k], fill='#c9c6b8'), letters(d, k, '救命浮環', 192, 48, 66, '#9b3f2c'))); p.mat('text', '#ffffff', .6, tex=wear(im, 354, .1, .25)); p.plate('text', 0, -.0235, .335, .48, .12); p.mat('peg', '#55595a', .5, .4)
    for x in (-.12, .12): p.path('peg', [(x, -.01, .170), (x, -.145, .170), (x, -.15, .20)], .008, n=6 if far else 10)
