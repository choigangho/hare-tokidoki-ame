"""고갯마루 비탈길(N027·N013)의 물건: 빨간 쓰레기장, 가로등 기둥, 창살문, 난간 기둥, 물 빠지는 관, 안테나, 차양, 나무와 풀.

치수는 사진에서 눈으로 잡은 값이다. 글자는 지어낸 이름만 쓴다.
"""
import math
import numpy as np
from PIL import Image
from street_lib import paint, prop, oval, noise, supersample
from street_signs import wear, letters
from street_shop import planks
from street_lane import zinc, hoop, lamp, metals, wrap_plate, rgb
from street_plants import Plant


Z = np.array((0., 0., 1.))


def picture(a): return Image.fromarray(np.asarray(a).clip(0, 255).astype(np.uint8))


def rusty(seed, w=256, h=256, dark='#4a2f22', light='#8d5836', pale='#a88a6c'):
    """온통 녹슨 쇠. 짙은 녹과 밝은 녹이 얼룩지고 군데군데 회백색 물때가 낀다."""
    rng = np.random.default_rng(seed); n = .5 * noise(w, h, 46, rng) + .3 * noise(w, h, 13, rng) + .2 * noise(w, h, 4, rng); m = np.clip((n - .32) * 2.6, 0, 1)[..., None]
    a = rgb(dark) * (1 - m) + rgb(light) * m; k = np.clip((noise(w, h, 30, rng) * .6 + noise(w, h, 5, rng) * .4 - .62) * 5, 0, 1)[..., None] * .5; a = a * (1 - k) + rgb(pale) * k
    return picture(a * (.90 + .20 * rng.random((h, w)))[..., None])


def peeled(base, under, seed, w=256, h=512, chips=.30, foot=.22):
    """칠이 바래고 아래쪽부터 녹으로 벗겨진 철판."""
    rng = np.random.default_rng(seed); y = np.linspace(0, 1, h)[:, None]; x = np.linspace(0, 1, w)[None]; a = np.asarray(paint(base, seed, 512, streak=.30, dirt=.22, edge=.10, fade=.13).resize((w, h)), float)
    fine = .45 * noise(w, h, 24, rng) + .30 * noise(w, h, 8, rng) + .25 * noise(w, h, 3, rng); e = np.minimum(np.minimum(x, 1 - x) * w, np.minimum(y, 1 - y) * h)
    m = np.clip((fine - (.88 - .30 * chips - .36 * np.exp(-e / 9.) - .42 * np.clip((y - 1 + foot) / foot, 0, 1) ** 1.4)) * 14, 0, 1)
    run = np.zeros_like(m); acc = np.zeros(w)
    for i in range(h): acc = np.maximum(acc * (1 - 6. / h), m[i]); run[i] = acc
    s = np.clip(run - m, 0, 1)[..., None] * .42; a = a * (1 - s) + rgb('#8a5230') * s; rust = np.asarray(rusty(seed + 7, w, h, under), float); m = m[..., None]
    return picture(a * (1 - m) + rust * m)


# ---------------------------------------------------------------- 빨간 쓰레기장
@prop('lane_bin_red', '담 밑에 세운 빨간 철판 쓰레기장. 폭 0.86 m, 깊이 0.52 m, 높이 1.22 m. 기운 뚜껑과 문 두 짝, 앵글 다리')
def _(p, far):
    s = 1 if far else 2; metals(p); W, D = .41, .24
    p.mat('side', '#ffffff', .55, tex=peeled('#6b0f18', '#4a2f22', 501)); p.mat('door', '#ffffff', .52, tex=peeled('#74131b', '#4a2f22', 502, chips=.16)); p.mat('lid', '#ffffff', .6, tex=peeled('#84362f', '#4a2f22', 503, 512, 256, .55, .1)); p.mat('iron', '#ffffff', .8, .2, tex=rusty(504)); p.mat('gloom', '#14100e', 1.)
    top = lambda y: 1.10 + .10 * (y + D) / (2 * D)
    # 앞보다 뒤가 높은 몸통. 옆판은 윗선이 기운다.
    for x in (-W, W):
        q = 1 if x > 0 else -1; V = [(x, -D, .16), (x, D, .16), (x, D, top(D)), (x, -D, top(-D))]; p.add('side', V, [0, 1, 2, 0, 2, 3] if q > 0 else [0, 2, 1, 0, 3, 2], [(0, 1), (1, 1), (1, 0), (0, .08)])
    p.box('side', -W, W, D - .004, D, .16, 1.20, fit=('+y',)); p.box('iron', -W, W, -D, D, .155, .165); p.box('gloom', -W + .01, W - .01, -D + .012, -D + .02, .17, 1.08)
    for x in (-W, W):
        for y in (-D, D): p.rbox('iron', x - .018, x + .018, y - .018, y + .018, -.06, 1.10 if y < 0 else 1.19, r=.003, seg=1)
    for z in (.185, 1.085): p.rbox('iron', -W, W, -D - .016, -D + .012, z - .016, z + .016, r=.003, seg=1)
    # 문짝 가장자리를 접고 가운데를 살짝 눌러 철판답게 휜다.
    for q, turn in ((-1, 0), (1, -3.0)):
        with p.at(q * W, -D - .012, 0, yaw=turn * q):
            a, b = (.022, W - .006) if q < 0 else (-W + .006, -.022); p.rbox('door', a, b, -.022, -.002, .205, 1.064, r=.005, seg=s)
            if not far:
                p.rbox('door', a + .055, b - .055, -.027, -.018, .27, .60, r=.004, seg=1); p.rbox('door', a + .055, b - .055, -.027, -.018, .67, 1.0, r=.004, seg=1)
                for z in (.32, .92): p.seg('iron', (0, -.018, z - .035), (0, -.018, z + .035), .010, n=8); p.rbox('iron', min(0, -q * .07), max(0, -q * .07), -.026, -.020, z - .018, z + .018, r=.002, seg=1)
    if not far:
        p.path('iron', [(.035, -D - .034, .70), (.035, -D - .066, .70), (.035, -D - .066, .60), (.035, -D - .034, .60)], .0055, n=8, bend=.012); p.rbox('iron', -.075, .055, -D - .046, -D - .036, .775, .800, r=.003, seg=1); p.path('zinc', [(-.03, -D - .046, .79), (-.032, -D - .055, .74), (-.018, -D - .052, .715), (-.004, -D - .055, .74), (-.008, -D - .046, .79)], .0035, n=6, bend=.008)
    # 녹슨 뚜껑. 앞으로 처마처럼 나오고 가장자리를 접어 내렸다.
    a = math.degrees(math.atan2(.10, 2 * D))
    with p.at(0, 0, 1.165, pitch=a):
        n = 2 if far else 14; T = np.linspace(-1, 1, n + 1); w, d = W + .055, D + .075; bow = lambda u, v: -.006 * math.cos(u * 7) * (1 - abs(v)) - .004 * (1 - u * u)
        V = [(u * w, v * d, .016 + bow(u, v)) for v in (-1, 0, 1) for u in T]; m = n + 1; p.add('lid', V, sum(([j * m + i, j * m + i + 1, (j + 1) * m + i + 1, j * m + i, (j + 1) * m + i + 1, (j + 1) * m + i] for j in range(2) for i in range(n)), []), [((u + 1) / 2, (1 - v) / 2) for v in (-1, 0, 1) for u in T], smooth=True)
        p.box('lid', -w, w, -d, d, .004, .008, fit=('-z',))
        for y in (-d, d): p.rbox('lid', -w, w, y - .003, y + .003, -.028, .016, r=.001, seg=1)
        for x in (-w, w): p.rbox('lid', x - .003, x + .003, -d, d, -.028, .016, r=.001, seg=1)
        if not far:
            for x in (-.3, .3): p.seg('iron', (x - .04, d - .03, .018), (x + .04, d - .03, .018), .008, n=8)


# ---------------------------------------------------------------- 가로등 기둥
@prop('lane_pole_lamp', '이음이 보이는 강관 가로등 기둥. 높이 6.4 m. 밑동 0.45 m는 짙은 덧관, 1.3 m에 검은 띠표. 등은 로컬 +x, 전선은 5.9~6.2 m에 건다')
def _(p, far):
    metals(p); n = 12 if far else 32; f = lambda z: .082 - .0030 * z
    p.mat('low', '#ffffff', .5, .15, tex=zinc(256, 1024, '#959c9e', 511, ((.2, .1, .012, .5, .5), (.62, .35, .016, .4, .5)), run=.2, low=.05)); p.mat('high', '#ffffff', .5, .15, tex=zinc(256, 1024, '#92999b', 512, ((.7, .12, .014, .6, .6), (.3, .5, .01, .3, .5)), run=.2)); p.mat('boot', '#ffffff', .8, tex=zinc(256, 256, '#474845', 513, ((.3, .1, .05, .8, .7), (.8, .3, .04, .6, .7)), run=.3, low=.35))
    p.lathe('boot', [(f(0) + .010, -.4), (f(0) + .010, .43), (f(0) + .006, .452), (f(0), .455)], n=n, cap0=False, cap1=False); p.lathe('low', [(f(z), z) for z in (.44, 1.7, 3.4)], n=n, cap0=False, cap1=False); p.lathe('high', [(f(z), z) for z in (3.4, 5.0, 6.36)] + [(f(6.4) * .75, 6.40), (.01, 6.405)], n=n, cap0=False)
    def tag(d, k):
        d.rectangle([0, 0, 128 * k, 384 * k], fill='#17191a'); d.rectangle([14 * k, 34 * k, 114 * k, 350 * k], fill='#c99d86')
        for i in range(3): d.rectangle([(14 + 38 * i) * k, 34 * k, (30 + 38 * i) * k, 350 * k], fill='#b98672' if i % 2 else '#d3ab95')
        letters(d, k, '足元注意', 64, 192, 58, '#5a3b32', True, 1.15)
    p.mat('tag', '#ffffff', .6, tex=wear(supersample((128, 384), tag, 2), 514, .3, .25, .3)); wrap_plate(p, 'tag', f(1.3) + .003, 1.10, 1.46, 1.05, 4 if far else 14)
    with p.at(0, 0, 4.15, roll=10): lamp(p, far, .92)
    p.mat('shell', '#ffffff', .6, .1, tex=paint('#7d776b', 515, 256, streak=.45, rust=.30, dirt=.3, edge=.12))
    for z in (4.05, 4.28, 5.42, 5.90, 6.20): hoop(p, f(z), z, .04, n=8 if far else 20, bolt=not far)
    if far: return
    p.mat('china', '#cfcec6', .22)
    for z, s in ((6.20, 1), (5.90, -1)):
        p.path('zinc', [(0, s * f(z), z), (0, s * (f(z) + .12), z), (0, s * (f(z) + .12), z + .04)], .009, n=8, bend=.02)
        with p.at(0, s * (f(z) + .12), z + .03): p.lathe('china', [(.013, 0), (.027, .010), (.031, .026), (.020, .040), (.028, .054), (.024, .072), (.008, .080)], n=16, cap0=False)
    for z in (4.62, 5.02): p.path('zinc', [(-f(z), 0, z), (-f(z) - .13, 0, z), (-f(z) - .13, 0, z + .03)], .0075, n=7, bend=.012)
    p.path('black', [(.02, f(4.2) + .008, 4.30), (.03, f(5) + .012, 5.0), (.0, f(5.4) + .02, 5.5), (.0, .16, 5.72), (0, .20, 6.22)], .006, n=6, bend=.06)


# ---------------------------------------------------------------- 노란 버팀줄 덮개
@prop('lane_guy_yellow', '버팀줄 아랫부분의 노란 덮개. 길이 2.3 m(로컬 y 위로), 지름 0.07 m. 검은 마개와 아연 도금 조임쇠. 아래 끝이 원점이다')
def _(p, far):
    metals(p); n = 10 if far else 24; a = np.asarray(paint('#b27a10', 521, 512, streak=.16, dirt=.30, edge=0, fade=.10), float); rng = np.random.default_rng(522); y = np.linspace(0, 1, 512)[:, None]
    m = np.clip((noise(512, 512, 6, rng) * .6 + noise(512, 512, 24, rng) * .4 - (.80 - .22 * y ** 4)) * 9, 0, 1)[..., None] * .6; p.mat('sleeve', '#ffffff', .5, tex=picture(a * (1 - m) + rgb('#6f624a') * m))
    # 플라스틱 관을 줄에 끼워 세로로 튼 틈이 있다.
    with p.at(0, 0, 0, pitch=0):
        A = np.linspace(.09, 2 * math.pi - .09, n + 1); H = (.10, .8, 1.5, 2.28) if not far else (.10, 2.28); V, UV = [], []
        for j, z in enumerate(H):
            for i, t in enumerate(A): V.append((.034 * math.sin(t) + .004 * math.sin(z * 2.1), -.034 * math.cos(t), z)); UV.append((i / n, 1 - (z - .1) / 2.18))
        k = n + 1; p.add('sleeve', V, sum(([j * k + i, j * k + i + 1, (j + 1) * k + i + 1, j * k + i, (j + 1) * k + i + 1, (j + 1) * k + i] for j in range(len(H) - 1) for i in range(n)), []), UV, smooth=True)
        p.box('black', -.004, .004, -.0325, -.030, .1, 2.28); p.lathe('black', [(.036, 2.26), (.037, 2.31), (.024, 2.335), (.009, 2.34)], n=n, cap0=False); p.lathe('sleeve', [(.036, .09), (.036, .13)], n=n)
        p.seg('zinc', (0, 0, -.12), (0, 0, .12), .010, n=8)
        if not far:
            for z in (2.40, 2.46): p.rbox('zinc', -.016, .016, -.012, .012, z - .012, z + .012, r=.003, seg=1)
            p.ring('zinc', (0, 0, -.02), .030, .008, axis='x', n=16, m=7)


# ---------------------------------------------------------------- 난간 기둥
@prop('lane_post_white', '바위 계단 난간의 흰 강관 기둥. 높이 0.95 m, 지름 0.06 m. 세 줄(0.38·0.63·0.88 m)을 앞(+Z)에 물리는 받침과 볼트')
def _(p, far):
    metals(p); n = 10 if far else 24; p.mat('white', '#ffffff', .45, tex=peeled('#b9bcb9', '#6a4a34', 531, chips=.02, foot=.10)); p.lathe('white', [(.030, -.25), (.030, .93), (.026, .948), (.004, .955)], n=n, cap0=False); p.mat('mortar', '#ffffff', .95, tex=paint('#8f897c', 532, 128, streak=.1, dirt=.4, edge=.1, fade=.2))
    p.lathe('mortar', [(.075, -.05), (.066, .012), (.040, .024), (.030, .026)], n=8 if far else 18, cap0=False)
    if far: return
    for z in (.38, .63, .88): p.ring('zinc', (0, -.032, z), .0265, .0045, axis='x', n=20, m=6); p.rbox('zinc', -.012, .012, -.034, .036, z - .036, z - .026, r=.003, seg=1); p.seg('zinc', (0, .024, z), (0, .040, z), .008, n=6)


@prop('lane_post_ball', '비탈길 가장자리의 갈색 쇠 난간 기둥. 높이 1.02 m. 둥근 꼭지, 관 세 줄(0.28·0.56·0.84 m)이 로컬 x 로 지나는 마디')
def _(p, far):
    n = 10 if far else 26; p.mat('brown', '#ffffff', .6, .1, tex=peeled('#3f342f', '#6b3f28', 541, chips=.22, foot=.25)); p.mat('mortar', '#ffffff', .95, tex=paint('#8a8478', 542, 128, streak=.1, dirt=.4, edge=.1, fade=.2)); r = .029
    p.lathe('brown', [(r, -.25), (r, .895), (r + .010, .90), (r + .010, .918), (r - .006, .926), (.020, .934)] + [(.043 * math.cos(a), .975 + .043 * math.sin(a)) for a in np.linspace(-1.05, 1.5, 4 if far else 11)], n=n, cap0=False)
    p.lathe('brown', [(.052, .0), (.052, .010), (.036, .018), (r, .036)], n=n, cap0=False, cap1=False); p.lathe('mortar', [(.095, -.06), (.085, .004), (.052, .010)], n=n, cap0=False, cap1=False)
    for z in (.28, .56, .84):
        with p.at(0, 0, z): p.seg('brown', (-.050, 0, 0), (.050, 0, 0), .0275, n=8 if far else 18)
        if not far: p.seg('brown', (0, -.036, z), (0, -.028, z), .006, n=6)


# ---------------------------------------------------------------- 창살문
@prop('lane_gate_lattice', '기와 문에 다는 크림색 쇠 창살문 두 짝. 폭 1.72 m, 높이 1.92 m. 가운데가 원점, 앞은 +Z. 살 뒤로 흰 가림천이 비친다')
def _(p, far):
    metals(p); s = 1; p.mat('cream', '#ffffff', .55, tex=peeled('#877a53', '#5b3b27', 551, chips=.10, foot=.12)); H = 1.90
    for x in (-.84, .84): p.rbox('cream', x - .030, x + .030, -.030, .030, -.10, H + .02, r=.005, seg=s)
    p.rbox('cream', -.87, .87, -.028, .028, H, H + .055, r=.005, seg=s)
    for q in (-1, 1):
        with p.at(q * .805, 0, 0, yaw=(-1.6 if q > 0 else 0)):
            a, b = (0, .795) if q < 0 else (-.795, 0)
            for x in (a + .018, b - .018): p.rbox('cream', x - .018, x + .018, -.017, .017, .045, H - .015, r=.004, seg=s)
            for z in (.065, .70, 1.12, H - .035): p.rbox('cream', a, b, -.015, .015, z - .018, z + .018, r=.004, seg=s)
            k = 11
            for i in range(1, k):
                x = a + (b - a) * i / k
                if far: p.box('cream', x - .007, x + .007, -.006, .006, .07, H - .04)
                else: p.rbox('cream', x - .0075, x + .0075, -.0075, .0075, .07, H - .04, r=.002, seg=1)
            if not far:
                for z in (.30, 1.62): p.seg('zinc', (0, -.020, z - .045), (0, -.020, z + .045), .009, n=8)
    if not far:
        p.rbox('zinc', -.075, .060, -.030, -.018, .93, .985, r=.004, seg=1); p.path('zinc', [(-.045, -.03, .955), (-.045, -.062, .955), (-.115, -.062, .955)], .008, n=8, bend=.012); p.seg('zinc', (.02, -.024, .04), (.02, -.024, .32), .006, n=7); p.rbox('zinc', .008, .032, -.032, -.016, .20, .24, r=.003, seg=1)
        # 손잡이 밑으로 흐른 녹물은 칠에 이미 들어 있다. 문패 대신 빈 나무패를 단다.
        p.mat('plaque', '#ffffff', .8, tex=planks('#6d5338', 552)); p.rbox('plaque', .795, .885, -.048, -.032, 1.35, 1.60, r=.003, seg=1)


# ---------------------------------------------------------------- 바닥과 석축의 쇠
@prop('lane_lid_ribbed', '길바닥의 골이 진 갈색 철판 뚜껑. 폭 0.84 m, 깊이 0.62 m. 들어 올리는 구멍 넷과 시멘트 테. y 의 0 은 길바닥이고 1 cm 솟는다')
def _(p, far):
    a = np.asarray(rusty(561, 512, 384, '#35241f', '#4d342c', '#6e5f54'), float); u = np.linspace(0, 1, 384)[:, None, None]; p.mat('iron', '#ffffff', .72, .2, tex=picture(a * (.94 + .1 * u))); p.mat('frame', '#ffffff', .95, tex=paint('#6b665b', 562, 128, streak=.1, dirt=.35, edge=.1, fade=.2)); p.mat('gloom', '#0d0c0b', 1.)
    W, D = .42, .31; k = 9 if far else 15; step = 2 * W / k; prof = []
    # 골은 앞뒤로 달린다. 이랑 윗면은 넓고 고랑은 좁다.
    for i in range(k):
        x = -W + step * i; prof += [(x, .002), (x + step * .10, .002), (x + step * .20, .011), (x + step * .90, .011)]
    prof.append((W, .002)); m = len(prof); V = [(x, y, z) for y in (-D, D) for x, z in prof]
    p.add('iron', V, sum(([i, i + 1, m + i + 1, i, m + i + 1, m + i] for i in range(m - 1)), []), [((x + W) / (2 * W), (D - y) / (2 * D)) for x, y, z in V], smooth=False)
    for y in (-D, D): p.rbox('iron', -W, W, y - .004, y + .004, -.03, .009, r=.001, seg=1)
    for x in (-W, W): p.rbox('iron', x - .004, x + .004, -D, D, -.03, .009, r=.001, seg=1)
    for a0, a1, b0, b1 in ((-W - .055, W + .055, -D - .055, -D - .008), (-W - .055, W + .055, D + .008, D + .055), (-W - .055, -W - .008, -D - .01, D + .01), (W + .008, W + .055, -D - .01, D + .01)): p.rbox('frame', a0, a1, b0, b1, -.05, .006, r=.004, seg=1)
    if not far:
        for x, y in ((-.24, -.20), (.24, -.20), (-.24, .20), (.24, .20)): x = -W + step * (round((x + W) / step - .55) + .55); p.lathe_at('iron', x, y, .010, [(.017, 0), (.017, .0025), (.011, .0025), (.010, .0005)], 14); p.disc('gloom', x, y, .0118, .010, n=12)


@prop('lane_drain_iron', '석축에서 꺾여 나와 땅으로 드는 녹슨 주철 배수관. 높이 0.95 m, 지름 0.17 m. 벽은 y=0(뒤), 시멘트로 때운 이음. 관은 벽에서 0.24 m')
def _(p, far):
    n = 12 if far else 34; y = -.24; p.mat('iron', '#ffffff', .8, .15, tex=rusty(571, 256, 512, '#472a20', '#7d4630', '#93705a')); p.mat('mortar', '#ffffff', .95, tex=paint('#a49a88', 572, 128, streak=.15, dirt=.3, edge=.05, fade=.25)); r = .083
    p.lathe_at('iron', 0, y, 0, [(r, -.35), (r, .50), (r + .016, .505), (r + .019, .52), (r + .019, .60), (r + .012, .615), (r - .012, .615), (r - .014, .58)], n)
    rng = np.random.default_rng(573); m = 8 if far else 22; rings = []
    for z, q in ((.59, .070), (.625, .080), (.70, .076), (.735, .066)): rings.append([(q * (1 + .035 * math.sin(i * 1.1 + z * 30)) * math.cos(6.2832 * i / m), y + q * (1 + .035 * math.sin(i * .8 + z * 40)) * math.sin(6.2832 * i / m), z + .005 * math.sin(i * .9)) for i in range(m)])
    p.loft('mortar', [np.array(v) for v in rings]); p.path('iron', [(0, y, .70), (0, y, .86), (0, .06, .90)], .062, n=n if far else 22, bend=.10, steps=3 if far else 9)
    with p.at(0, -.055, .892, pitch=93): p.lathe('iron', [(.062, -.02), (.078, -.016), (.081, 0), (.081, .035), (.074, .045), (.062, .046)], n=n, cap0=False, cap1=False)
    with p.at(0, -.004, .895, pitch=90): p.lathe('mortar', [(.115, -.01), (.100, .012), (.066, .026)], n=9, cap0=False, cap1=False)


# ---------------------------------------------------------------- 손가락 안내판
@prop('lane_sign_hand', '석축에 박은 낡은 나무 안내판. 폭 0.44 m, 높이 0.30 m. 손가락이 로컬 -x 를 가리키고 「見晴し」라 적혔다. 벽은 z=0, 가운데가 원점')
def _(p, far):
    metals(p)
    def go(d, k):
        q = lambda *v: [(x * k, y * k) for x, y in v]; d.rectangle([0, 0, 440 * k, 300 * k], fill='#d8c39a')
        ink = '#8d7a5c'; hand = q((44, 78), (62, 66), (150, 70), (176, 50), (236, 44), (296, 52), (340, 50), (340, 128), (290, 132), (232, 136), (178, 130), (158, 116), (150, 104), (62, 92)); d.polygon(hand, fill='#e6d9b8'); d.line(hand + hand[:1], fill=ink, width=4 * k)
        for a in (((150, 104), (206, 102)), ((160, 116), (210, 114)), ((176, 128), (214, 124)), ((176, 50), (214, 74)), ((214, 74), (246, 76))): d.line(q(*a), fill=ink, width=3 * k)
        d.rectangle([340 * k, 44 * k, 372 * k, 134 * k], outline=ink, width=4 * k)
        for i, c in enumerate('見晴し'): letters(d, k, c, 104 + 112 * i, 212, 78, '#2b2620')
    a = np.asarray(wear(supersample((440, 300), go, 2), 581, .25, .20, .15), float); rng = np.random.default_rng(582); g = np.asarray(Image.fromarray((rng.random((60, 7)) * 255).astype(np.uint8)).resize((440, 300), Image.BICUBIC), float)[..., None] / 255; a *= .86 + .22 * g
    yy, xx = np.mgrid[0:300, 0:440]
    for x0, y0 in ((222, 16), (226, 284)):  # 못에서 흐른 녹물
        d = np.abs(xx - x0 + 3 * np.sin(yy * .09)) / 7.; t = np.clip((yy - y0) / 110., 0, 1); m = (np.clip(1.2 - d, 0, 1) * (yy > y0) * (1 - t) * .8)[..., None]; a = a * (1 - m) + rgb('#8d4a26') * m
    e = np.minimum(np.minimum(xx, 439 - xx), np.minimum(yy, 299 - yy)); m = (np.clip(1.1 - e / 12. + (noise(440, 300, 9, rng) - .5), 0, 1) * .55)[..., None]; a = a * (1 - m) + rgb('#7a5c3a') * m
    p.mat('face', '#ffffff', .85, tex=picture(a)); p.mat('wood', '#ffffff', .9, tex=planks('#8f7450', 583))
    with p.at(0, 0, 0, roll=5):
        p.rbox('wood', -.22, .22, -.032, -.012, -.15, .15, r=.004, seg=1 if far else 2); p.plate('face', 0, -.0326, -.146, .432, .292)
        if not far:
            for z in (-.134, .134):
                with p.at(.004, -.033, z, pitch=90): p.lathe('zinc', [(.007, 0), (.006, .003), (.001, .005)], n=10, cap0=False)
            for x in (-.15, .15): p.rbox('wood', x - .02, x + .02, -.013, .02, -.13, .13, r=.003, seg=1)


# ---------------------------------------------------------------- 지붕 위
@prop('lane_vent_cap', '함석 처마를 뚫고 나온 흰 환기통. 높이 0.62 m, 지름 0.11 m. 갓 밑에 바람 구멍. 처마가 y=0')
def _(p, far):
    metals(p); n = 12 if far else 30; p.mat('pvc', '#ffffff', .5, tex=paint('#a5a293', 591, 256, streak=.5, dirt=.4, edge=0)); r = .053
    p.lathe('pvc', [(r, -.25), (r, .40), (r + .012, .405), (r + .012, .45), (r + .002, .455), (r + .002, .468)], n=n, cap0=False, cap1=False); p.lathe('black', [(r - .008, .45), (r - .008, .56)], n=n, cap0=False, cap1=False)
    k = 8 if far else 16
    for i in range(k):
        a = 2 * math.pi * i / k
        with p.at(0, 0, 0, yaw=math.degrees(a)): p.box('pvc', r - .004, r + .003, -.004, .004, .46, .55)
    p.lathe('pvc', [(r - .004, .540), (r + .030, .545), (r + .034, .552), (r + .034, .575), (r + .020, .600), (.02, .618), (.002, .620)], n=n, cap0=False)
    p.lathe('zinc', [(.115, -.005), (.112, .006), (.070, .030), (r + .002, .075)], n=n, cap0=False, cap1=False)


@prop('lane_antenna', '지붕 끝에 세운 옛 텔레비전 안테나. 높이 2.6 m. 가는 살 빗(로컬 x) 하나와 성긴 큰 살 하나, 당김줄')
def _(p, far):
    metals(p); p.mat('mast', '#ffffff', .55, .3, tex=zinc(128, 512, '#8f918c', 601, ((.3, .1, .08, .7, .7), (.7, .4, .07, .5, .7)), run=.3)); p.mat('rod', '#8b8d89', .45, .5); n = 6 if far else 12; e = 4 if far else 7
    p.lathe('mast', [(.016, -.3), (.016, 2.60), (.004, 2.61)], n=n, cap0=False)
    with p.at(0, 0, 2.42, pitch=3):  # 촘촘한 빗
        p.rbox('rod', -.62, .60, -.008, .008, -.008, .008, r=.002, seg=1)
        for i in range(13): x = -.40 + .080 * i; l = .105 - .003 * i; p.seg('rod', (x, -l, .012), (x, l, .012), .0032, n=e)
        for q in (-1, 1): p.path('rod', [(-.56, 0, 0), (-.50, 0, q * .16)], .005, n=e); [p.seg('rod', (-.55 + .03 * j, -.16, q * (.05 + .05 * j)), (-.55 + .03 * j, .16, q * (.05 + .05 * j)), .003, n=e) for j in range(3)]
    with p.at(0, 0, 1.92, yaw=38, roll=2):  # 큰 살. 몇 개는 휘었다.
        p.rbox('rod', -.75, .72, -.010, .010, -.010, .010, r=.002, seg=1)
        for i, (x, l, d) in enumerate(((-.72, .78, .0), (-.45, .72, .05), (-.20, .66, -.03), (.10, .46, .0), (.40, .42, .09), (.70, .40, -.02))):
            for q in (-1, 1): p.path('rod', [(x, 0, .012), (x + d * .3, q * l * .5, .012 + d * .2), (x + d, q * l, .012 - abs(d) * 1.2)], .0048, n=e)
    if far: return
    for z in (1.92, 2.42): p.rbox('black', -.026, .026, -.030, .030, z - .035, z + .030, r=.005, seg=1)
    for a in (.4, 2.5, 4.6): p.seg('rod', (0, 0, 1.55), (.95 * math.cos(a), .95 * math.sin(a), .0), .0022, n=4)
    p.path('black', [(.02, .02, 2.36), (.022, .02, 1.8), (.022, .02, .9), (.08, .04, .1), (.3, .1, .02)], .004, n=5, bend=.05)


# ---------------------------------------------------------------- 주황 골판 차양
def awning(p, far, W, D, tone, pale, glow, sheets, legs, seed):
    """각목 틀에 골판을 얹은 차양. sheets 는 골판마다 (왼쪽, 오른쪽, 들린 높이, 더 나온 길이)다."""
    F = .18 * D; p.mat('wood', '#ffffff', .85, tex=planks('#4a3527', seed)); metals(p); rng = np.random.default_rng(seed + 1)
    a = np.asarray(paint(tone, seed + 2, 512, streak=.30, dirt=.42, edge=.12, fade=.14), float); m = np.clip((noise(512, 512, 60, rng) - .5) * 2, 0, 1)[..., None] * .4; a = a * (1 - m) + rgb(pale) * m
    moss = np.clip((noise(512, 512, 14, rng) * .6 + noise(512, 512, 4, rng) * .4 - .66) * 6, 0, 1)[..., None] * .55; p.mat('amber', '#ffffff', .35, tex=picture(a * (1 - moss) + rgb('#4d4530') * moss), emit=glow, emit_tex=True, double=True)
    z = lambda y: F * y / D  # y 는 앞이 음수
    with p.at(0, 0, 0, pitch=0):
        k = round(W * (40 if far else 192)); pitch = .063; T = np.linspace(-W, W, k + 1); R = (0, -D / 3, -D * .65, -D - .07) if not far else (0, -D - .07)
        # 골판 석 장. 겹치는 자리에서 조금 들리고 끝선이 어긋난다.
        for s, (x0, x1, up, more) in enumerate(sheets):
            U = [t for t in T if x0 <= t <= x1]; V = [(x, y + (more if y < -D * .7 else 0), z(y) + .046 + up + .0085 * math.cos(2 * math.pi * x / pitch) - .010 * math.sin(math.pi * (x + W) / .8) ** 2 * (y < -.3)) for y in R for x in U]; c = len(U)
            p.add('amber', V, sum(([j * c + i, (j + 1) * c + i, (j + 1) * c + i + 1, j * c + i, (j + 1) * c + i + 1, j * c + i + 1] for j in range(len(R) - 1) for i in range(c - 1)), []), [((x + W) / (2 * W), -y / (D + .1)) for y in R for x in U], smooth=True)
    for x in np.linspace(-W + .08, W - .08, round(W / .27) + 1): p.bar('wood', (x, .02, z(.02)), (x, -D - .02, z(-D)), .036, .058)
    for y in (-.06, -D / 3, -D * .65, -D + .05): p.bar('wood', (-W, y, z(y) + .022), (W, y, z(y) + .022), .034, .030)
    p.bar('wood', (-W - .03, -D + .13, z(-D + .13) - .055), (W + .03, -D + .13, z(-D + .13) - .055), .060, .075)
    for x in (-W + .10, W - .10):
        if legs: p.bar('wood', (x, -D + .13, z(-D + .13) - .05), (x, -D + .13, -legs), .055, .055)
        else: p.bar('wood', (x, -D + .25, z(-D + .25) - .05), (x, -.02, -.85), .045, .045)
    if not far:
        for y in (-D / 3, -D * .65, -D + .05):
            for x in [x for x in np.arange(-W + .07, W, .252) if any(a < x < c for a, c, _, _ in sheets)]: p.rbox('zinc', x - .009, x + .009, y - .009, y + .009, z(y) + .050, z(y) + .060, r=.003, seg=1)


@prop('lane_awning_amber', '마당 위로 낸 주황빛 골판 차양. 폭 2.40 m(로컬 x), 앞으로 1.55 m, 바깥이 0.28 m 낮다. 짙은 각목 틀. 집 쪽 처마 밑 가운데가 원점')
def _(p, far): awning(p, far, 1.20, 1.55, '#c08a44', '#cfa468', '#5a4322', ((-1.20, -.36, .0, .0), (-.42, .44, .006, .03), (.38, 1.20, .0, -.02)), 0, 611)


@prop('lane_awning_cream', '담 위 마당에 세운 누런 골판 차양. 폭 3.40 m(로컬 x), 앞으로 1.70 m, 기둥 길이 2.6 m. 로컬 +x 끝 한 칸은 골판이 떨어져 틀만 남았다')
def _(p, far): awning(p, far, 1.70, 1.70, '#c3b48c', '#d6cba8', '#57503c', ((-1.70, -.84, .0, .0), (-.90, .0, .006, .02), (-.06, .80, .0, -.03), (.74, .98, .02, -.9)), 2.6, 616)


# ---------------------------------------------------------------- 나무와 풀
def shell(q, n, c, size, cols, seed, L, W, holes=.2, shape='broad'):
    """잎 덩어리. 울퉁불퉁한 타원 겉과 속에 잎을 흩고 빈 자리를 남긴다."""
    rng = np.random.default_rng(seed); k = 0; c = np.asarray(c, float); size = np.asarray(size, float)
    while k < n:
        u = rng.normal(size=3); u /= np.linalg.norm(u); w = 1 + .26 * math.sin(4 * u[0] + seed) * math.cos(5 * u[1] + 2) + .14 * math.sin(9 * u[2] + 7 * u[0])
        if rng.random() < holes * (1 + math.sin(u[0] * 9 + u[2] * 6)): continue
        k += 1; d = rng.uniform(.45, 1.03); col = int(rng.choice(cols[0] if d < .78 else cols[1])); s = (1.45 if q.far else 1.) * rng.uniform(.7, 1.25)
        q.leaf(c + u * size * w * d, u + Z * .25 + rng.normal(size=3) * .5, Z + rng.normal(size=3) * .4, L * s, W * s, .5, .28, col, 0, shape, 2)


@prop('lane_citrus', '집 앞 귤나무. 높이 2.3 m, 폭 1.9 m. 가지가 밑에서 갈라지고 새순이 노랗게 올라온다')
def _(p, far):
    q = Plant(p, far, 621); rng = np.random.default_rng(622); p.mat('bark', '#ffffff', .95, tex=paint('#6a5d4b', 623, 128, streak=.4, dirt=.2, edge=0, fade=.3)); n = 6 if far else 11
    p.path('bark', [(0, 0, -.15), (.02, .01, .30), (-.02, .02, .68)], .048, n=n, bend=.2); p.lathe('bark', [(.085, -.1), (.062, .04), (.048, .16)], n=n, cap0=False, cap1=False)
    tips = []
    for i, (a, l, h) in enumerate(((.2, .62, 1.65), (1.35, .50, 1.85), (2.5, .66, 1.55), (3.6, .58, 1.80), (4.7, .60, 1.60), (5.6, .40, 2.0), (.9, .22, 2.05))):
        e = np.array((math.cos(a) * l, math.sin(a) * l * .85, h)); m = np.array((e[0] * .42, e[1] * .42, .62 + (h - .62) * .42)) + rng.uniform(-.05, .05, 3); p.path('bark', [(-.02, .02, .55 + .02 * i), m, e], .021 - .001 * i, n=5 if far else 8, bend=.2)
        for j in range(2 if far else 4): b = m + (e - m) * rng.uniform(.1, .8); t = b + np.array((rng.uniform(-.3, .3), rng.uniform(-.3, .3), rng.uniform(.10, .34))); q.stem([b, (b + t) / 2 + (0, 0, -.02), t], .007, 2); tips.append(t)
        tips.append(e)
    per = 13 if far else 74
    for i, t in enumerate(tips): shell(q, per, t, (.27, .26, .21), ((4, 4, 0), (4, 0, 1, 1, 6)), 630 + i, .086, .045, .20)
    for i, t in enumerate(tips):  # 새순은 볕을 받는 위쪽에만 난다.
        if t[2] < 1.5 or i % 2: continue
        for d in q.dirs(9 if far else 26, .0, 1.): q.leaf(t + d * (.22, .22, .20), d + Z * .7, Z, .072, .036, .4, .3, 5 if rng.random() < .6 else 3, 0, 'broad', 2)
    for i in range(3 if far else 9):  # 아직 푸른 열매
        t = tips[(i * 5) % len(tips)] + np.array((rng.uniform(-.16, .16), rng.uniform(-.16, .16), -.15)); p.mat('fruit', '#8d8f35', .5); r = .027
        with p.at(*t): p.lathe('fruit', [(r * math.cos(a), r * .92 * math.sin(a)) for a in np.linspace(-1.5, 1.5, 4 if far else 8)], n=6 if far else 14)


@prop('lane_fig_vine', '담 모서리에서 넘쳐 나온 큰 잎 덩굴. 폭 1.3 m(로컬 x), 높이 0.85 m. 뿌리는 뒤, 앞(+Z)으로 0.45 m 늘어진다')
def _(p, far):
    q = Plant(p, far, 641); rng = np.random.default_rng(642)
    def big(c, w, up, s, col):  # 다섯 갈래 잎
        w = np.asarray(w, float); w /= np.linalg.norm(w); up = np.asarray(up, float); up -= w * (up @ w); up /= np.linalg.norm(up); side = np.cross(w, up)
        for a, l in ((0, 1.), (-.75, .86), (.75, .86), (-1.6, .60), (1.6, .60)): q.leaf(np.asarray(c) - w * s * .12 + up * .001 * abs(a), w * math.cos(a) + side * math.sin(a), up, s * l, s * .62 * l ** .5, .55, .16, col, 0, 'round' if a else 'broad', 4)
    for i in range(26 if far else 74):
        t = rng.uniform(-1, 1); h = rng.uniform(0, 1); c = np.array((t * .60 * (1 - .25 * h), -.10 - .34 * math.sin(math.pi * (.25 + .6 * (1 - h))) * (1 - .3 * t * t), -.22 + .86 * h * (1 - .35 * t * t))); o = np.array((t * .5, -1., .15 + .5 * h)) + rng.normal(size=3) * .28
        q.stem([(t * .25, .05, 0), c * .6 + (0, .02, .06), c], .005, 0); big(c, o + (0, 0, -.45), (0, -.45, 1.) + rng.normal(size=3) * .25, rng.uniform(.13, .20) * (1.15 if far else 1), int(rng.choice((1, 2, 2, 3, 3, 6))))


@prop('lane_weed_spill', '화단에서 넘쳐 늘어진 잡풀. 폭 2.0 m(로컬 x), 깊이 1.0 m, 높이 0.55 m, 앞(+Z)으로 0.45 m 흘러내린다. 화단 앞턱이 z=0.5')
def _(p, far):
    q = Plant(p, far, 651); rng = np.random.default_rng(652); n = 620 if far else 4200
    # 잎 사이로 바닥이 비치지 않게 어두운 덤불 속을 한 겹 깐다.
    U = np.linspace(-.97, .97, 7 if far else 21); K = ((.42, .02), (.20, .13), (-.05, .18), (-.28, .13), (-.42, .03), (-.47, -.05)); m = len(U)
    p.mat('under', '#26331c', 1.); p.add('under', [(x, y, z * (1 - .3 * x * x) + .025 * math.sin(x * 9 + y * 5)) for y, z in K for x in U], sum(([j * m + i, (j + 1) * m + i, (j + 1) * m + i + 1, j * m + i, (j + 1) * m + i + 1, j * m + i + 1] for j in range(5) for i in range(m - 1)), []), [(0, 0)] * (6 * m), smooth=True)
    for i in range(n):
        x = rng.uniform(-1, 1); v = rng.uniform(0, 1.35); edge = .92 + .12 * math.sin(x * 7) + .1 * math.sin(x * 17 + 1); y = .45 - v * edge * .98; mound = .34 * (1 - .35 * x * x) * (.75 + .30 * math.sin(x * 5 + 1) * math.cos(v * 4)); over = max(0, -y - .50)
        z = mound * math.sin(math.pi * min(1, .22 + .60 * min(v, 1))) - over * (1.1 + .5 * math.sin(x * 11)); y = max(y, -.62 - .10 * math.sin(x * 9)) + rng.uniform(-.05, .03); z += rng.uniform(-.10, .05); s = (1.9 if far else 1.) * rng.uniform(.7, 1.3); o = np.array((rng.normal() * .6, -.7 - over, .55 - over * 1.3)) + rng.normal(size=3) * .35
        q.leaf((x, y, z), o, Z + rng.normal(size=3) * .35, .086 * s, .044 * s, .7, .25, int(rng.choice((1, 2, 2, 6, 3, 0))), 0, 'broad', 2)
    for i in range(20 if far else 60): x = rng.uniform(-.98, .98); y = rng.uniform(-.55, .35); h = rng.uniform(.02, .16); q.stem([(x, y, .12), (x + rng.uniform(-.05, .05), y - .06, .24 + h * .5), (x + rng.uniform(-.12, .12), y - .16, .26 + h)], .0028, 0); q.leaf((x, y - .16, .26 + h * .9), (rng.normal() * .5, -.6, .5), Z, .06, .028, .6, .25, 3, 0, 'broad', 2)


@prop('lane_dry_canes', '화단에 말라 선 붉은 줄기 다발. 폭 0.7 m, 높이 0.95 m')
def _(p, far):
    q = Plant(p, far, 661); rng = np.random.default_rng(662)
    for i in range(26 if far else 80):
        a = rng.uniform(0, 6.28); r = .30 * math.sqrt(rng.random()); b = np.array((r * math.cos(a), r * .7 * math.sin(a), -.03)); h = rng.uniform(.45, .95); t = b * 1.35 + (rng.uniform(-.08, .08), rng.uniform(-.08, .08), h); q.stem([b, (b + t) / 2 + rng.uniform(-.03, .03, 3), t], .0034 if not far else .005, 7 if i % 4 else 5)
        for j in range(1 if far else 4): c = b + (t - b) * rng.uniform(.35, 1.); d = rng.normal(size=3) + (0, 0, .4); e = c + d / np.linalg.norm(d) * rng.uniform(.04, .11); q.stem([c, e], .0018, 7); q.leaf(e, d - (0, 0, 1.4), Z, .035, .012, .9, .5, int(rng.choice((2, 5, 7))), 3, 'broad', 2)


@prop('lane_bed_feather', '담 위 화단의 깃털 같은 덤불. 폭 0.95 m, 높이 1.35 m. 가는 줄기에 실잎이 빽빽하다')
def _(p, far):
    q = Plant(p, far, 671); rng = np.random.default_rng(672)
    for i in range(26 if far else 58):
        a = i * 2.4; k = math.sqrt((i + .5) / 58) if not far else math.sqrt((i + .5) / 26); h = (1.32 - .55 * k * k) * rng.uniform(.82, 1.02); b = np.array((.16 * k * math.cos(a), .14 * k * math.sin(a), -.05)); t = np.array((.44 * k * math.cos(a), .38 * k * math.sin(a), h)); m = (b + t) / 2 + np.array((0, 0, .08)); q.stem([b, m, t], .0045 if far else .0026, 0)
        for j in range(9 if far else 44):
            f = rng.uniform(.28, 1.); c = b * (1 - f) ** 2 + m * 2 * f * (1 - f) + t * f * f; d = np.array((math.cos(j * 2.4), math.sin(j * 2.4), rng.uniform(.3, 1.1))); l = (.17 if far else .15) * (1.25 - .5 * f)
            q.leaf(c, d, Z, l, .030 if far else .0095, .7, .1, int(rng.choice((1, 2, 2, 3, 6))), 1, 'blade', 2)


@prop('lane_bed_iris', '담 위 화단의 붓꽃 잎과 분홍 꽃 덤불. 폭 1.4 m(로컬 x), 깊이 0.5 m, 높이 0.62 m')
def _(p, far):
    q = Plant(p, far, 681); rng = np.random.default_rng(682)
    for i in range(40 if far else 105):
        x = rng.uniform(-.68, .18); y = rng.uniform(-.16, .16); a = rng.normal() * .9 + 1.57; q.leaf((x, y, -.03), (math.cos(a) * .38, rng.normal() * .25, 1.), (0, -1, .2), rng.uniform(.38, .66), .040 if far else .026, rng.uniform(.3, 1.2), .35, int(rng.choice((1, 2, 3, 6, 5))), 1, 'blade', 6)
    shell(q, 90 if far else 420, (.42, 0, .26), (.28, .22, .25), ((0, 4), (0, 1, 6)), 683, .060, .036)
    for i in range(4 if far else 13):
        a = rng.uniform(0, 6.28); h = rng.uniform(.1, .95); e = np.array((math.cos(a) * .27, math.sin(a) * .22 - .02, .27 + .27 * h)); d = np.array((math.cos(a), math.sin(a), .6))
        for j in range(5): b = j * 1.2566; q.leaf(e, d * .5 + np.array((math.cos(b), math.sin(b) * .5, math.sin(b))), d, .042, .044, .5, .2, 1 if i % 3 else 6, 2, 'round', 2)


@prop('lane_tuft', '시멘트 틈에서 자란 풀 한 포기. 폭 0.42 m, 높이 0.20 m. 잔잎이 바닥에 퍼지고 가운데가 솟는다')
def _(p, far):
    q = Plant(p, far, 691); rng = np.random.default_rng(692)
    for i in range(9 if far else 30):
        a = i * 2.4; l = .20 * math.sqrt((i + 1) / (9 if far else 30)); h = .17 * (1 - l / .24) + .025; e = np.array((l * math.cos(a), l * .8 * math.sin(a), h)); q.stem([(0, 0, -.02), e * (.45, .45, 1.1) + (0, 0, .015), e], .0022, 0)
        for j in range(2 if far else 7): f = rng.uniform(.4, 1.); d = rng.normal(size=3) * (1, 1, .4) + (math.cos(a) * .6, math.sin(a) * .6, .4); q.leaf(e * f + (0, 0, .012), d, Z, (.062 if far else .044) * rng.uniform(.7, 1.3), .030 if far else .021, .6, .25, int(rng.choice((1, 2, 2, 3, 6))), 0, 'broad', 2)
    for i in range(0 if far else 12): a = rng.uniform(0, 6.28); q.leaf((0, 0, -.01), (math.cos(a) * .5, math.sin(a) * .5, 1.), Z, rng.uniform(.12, .22), .006, 1.1, .3, int(rng.choice((2, 3, 5))), 1, 'blade', 5)
