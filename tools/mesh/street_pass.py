"""학교 뒤 타일 계단의 소품. 벽돌 문기둥과 쇠문, 앵글 철망 틀, 볼록거울, 검은 빗물관, 난간 기둥, 돌기둥, 동백,
홈통과 전선관, 애자, 녹슨 표지판이다.

형태는 거리 사진 N111·N102를 보고 잡았고 치수는 눈높이로 어림했다. 돌기둥과 표지판, 문패에는 글을 새기지 않았다.
벽에 붙는 것은 y=0 이 벽면이고 앞은 -y 다.
"""
import math
import numpy as np
from PIL import Image
from street_lib import paint, prop, oval, noise, PROPS
from street_school import bolt, wood, X, Y, Z
from street_plants import Plant
from street_tile import droop, smooth


def granite(base, seed, size=256, speck=.30, moss=0., tall=1):
    """알갱이가 보이는 화강암. moss 만큼 아래가 거뭇하고 푸르다."""
    rng = np.random.default_rng(seed); c = np.array([int(base[i:i + 2], 16) for i in (1, 3, 5)], float); w, h = size, size * tall; g = noise(w, h, 3, rng); k = noise(w, h, 5, rng); f = rng.random((h, w)); b = noise(w, h, 60, rng)
    k = 1 + speck * ((g > .62) * .55 - (k > .70) * .85) + .10 * (f - .5) + .16 * (b - .5); y = np.linspace(0, 1, h)[:, None]; m = np.clip((y - .55 + .5 * (b - .5)) * 2.2, 0, 1) * moss
    a = c * k[..., None]; a = a * (1 - m[..., None]) + np.array((62, 64, 48.)) * m[..., None]; return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def reflection(size=256):
    """볼록거울에 비친 하늘과 계단, 석축. 실제로 비추지 않고 흐린 그림으로 대신한다."""
    y, x = np.mgrid[0:size, 0:size] / (size - 1.) * 2 - 1; rng = np.random.default_rng(1035); n = noise(size, size, 22, rng) - .5; a = np.empty((size, size, 3)); d = np.hypot(x, y)
    a[:] = np.array((168, 182, 190.)) * (1 - .10 * (y + 1))[..., None]; hill = y > -.12 + .30 * np.abs(x + .1) ** 1.4 * -1 + .10 * n; a[hill] = (112, 104, 92)
    a[(x < -.12 - .5 * y) & (y > -.35)] = (96, 92, 84); a[(x > .22 + .25 * y) & (y > -.42)] = (150, 128, 104); path = (np.abs(x - .06) < .10 + .42 * np.clip(y, 0, 1)) & (y > .02); a[path] = (146, 144, 138); a[path & (np.sin(np.clip(y, 0, 1) ** .5 * 60) > .5)] = (112, 110, 104)
    a = a * (1 + .22 * n)[..., None] * (1 - .35 * np.clip(d - .55, 0, 1))[..., None]; im = Image.fromarray(a.clip(0, 255).astype(np.uint8)); return im.resize((96, 96), Image.BOX).resize((size, size), Image.BICUBIC)


@prop('school_brick_pillar', '화강암 갓을 얹은 벽돌 문기둥. 0.46 m 네모, 높이 1.42 m. 모두 네 면이 벽돌이고 문패는 school_name_plate 로 따로 붙인다')
def _(p, far):
    rng = np.random.default_rng(1001); W = .23; p.mat('mortar', '#ffffff', .95, tex=paint('#45413a', 1002, 256, streak=.2, dirt=.6)); p.mat('cap', '#ffffff', .75, tex=granite('#a3a5a8', 1003))
    p.box('mortar', -W + .001, W - .001, -W + .001, W - .001, -.05, 1.335); tones = ('#8f8b7c', '#8a8677', '#959182', '#848071')
    for k, c in enumerate(tones): p.mat(f'brick{k}', '#ffffff', .50, tex=paint(c, 1005 + k, 64, streak=.15, dirt=.30, edge=.06, fade=.05))
    if far:
        for a in range(4):
            with p.at(0, 0, 0, yaw=90 * a): p.box(f'brick{a % 2}', -W, W, -W - .002, -W + .01, 0, 1.33)
    else:
        for a in range(4):
            with p.at(0, 0, 0, yaw=90 * a):
                for r in range(22):
                    z = .004 + r * .0603; cuts = (-W, -.0775, .0775, W) if (r + a) % 2 else (-W, -.155, 0, .155, W)
                    for x0, x1 in zip(cuts, cuts[1:]): e = rng.uniform(0, .0007); p.box(f'brick{rng.choice(4, p=[.4, .3, .2, .1])}', x0 + (.004 if x0 > -W else 0), x1 - (.004 if x1 < W else 0), -W - .002 - e, -W + .02, z, z + .0495)
    p.rbox('cap', -.285, .285, -.285, .285, 1.335, 1.415, r=.007, seg=1 if far else 2)


@prop('school_name_plate', '글 없는 검은 돌 문패. 폭 0.11 m, 높이 0.64 m. 벽돌 문기둥에 붙인다')
def _(p, far):
    p.mat('plate', '#ffffff', .55, tex=granite('#4a4a48', 1004, 64, .3, 0., 6)); p.rbox('plate', -.055, .055, -.014, .002, .52, 1.16, r=.003, seg=1 if far else 2)


@prop('school_gate_leaf', '연두색 쇠문 한 짝. 폭 1.05 m, 높이 1.14 m. 경첩이 x=0. 살이 V 자로 비스듬하고 가운데 두 줄에 녹슨 빗장이 걸렸다')
def _(p, far):
    s = 1; p.mat('green', '#ffffff', .55, tex=paint('#8fb39c', 1011, 256, streak=.20, rust=.34, dirt=.30, edge=.25)); p.mat('rust', '#ffffff', .9, .1, tex=paint('#5e3a26', 1012, 128, streak=.3, rust=.9)); W, H = 1.05, 1.14; t = .023
    for x in (t, W - t): p.rbox('green', x - t, x + t, -t, t, 0, H, r=.004, seg=s)
    for z, h in ((.024, .022), (H - .024, .022), (.545, .013), (.625, .013)): p.rbox('green', 2 * t, W - 2 * t, -.016, .016, z - h, z + h, r=.003, seg=s)
    for z0, z1, flip in ((.638, H - .046, 1), (.046, .532, -1)):
        for k in range(5):
            c = .115 + k * .205; a, b = (.055, .012) if flip > 0 else (.012, .055)
            for q in (-1, 1): p.bar('green', (c + q * a, .001 * q, z0), (c + q * b, .001 * q, z1), .020, .012)
    # 빗장과 사슬, 경첩
    p.path('rust', [(.60, -.034, .600), (1.13, -.034, .588)], .0085, n=6 if far else 12); p.path('rust', [(.72, -.034, .597), (.72, -.075, .590), (.72, -.078, .555)], .007, n=6 if far else 10, bend=.012)
    if not far:
        q = droop((.80, -.040, .635), (1.02, -.040, .640), .13, 17)
        for i in range(len(q) - 1):
            a, b = np.array(q[i]), np.array(q[i + 1]); m = (a + b) / 2; d = (b - a) / np.linalg.norm(b - a); n = np.cross(d, Y if i % 2 else Z); n = n / np.linalg.norm(n) * .006; L = d * .0105
            p.path('rust', [m - L + n, m + L + n, m + L - n, m - L - n, m - L + n], .0022, n=5, bend=.004)
        for x in (.66, .94): p.rbox('rust', x - .016, x + .016, -.030, .018, .566, .606, r=.003, seg=1)
    for z in (.16, .98): p.lathe_at('rust', -.012, 0, z, [(.014, 0), (.014, .075)], 8 if far else 14); p.rbox('rust', -.012, .03, -.006, .006, z + .015, z + .060, r=.002, seg=1)


def angle_frame(p, far, color, seed, W, H, rust):
    """앵글로 짠 철망 틀 한 칸. 기둥은 왼쪽 끝. 철사는 놓는 쪽에서 셰이더로 친다."""
    p.mat('steel', '#ffffff', .5, tex=paint(color, seed, 256, streak=.25, rust=rust, dirt=.35, edge=.12)); p.mat('bolt', '#5f5a50', .6, .3); x = -W / 2
    p.rbox('steel', x - .025, x + .025, -.003, .003, -.06, H + .02, r=.002, seg=1); p.rbox('steel', x - .025, x - .019, 0, .048, -.06, H + .02, r=.002, seg=1)
    for z, q in ((.07, 1), (H - .01, -1)): p.rbox('steel', x + .02, W / 2, -.005, .001, z - .020, z + .020, r=.002, seg=1); p.rbox('steel', x + .02, W / 2, 0, .034, z - .020 if q > 0 else z + .014, z - .014 if q > 0 else z + .020, r=.002, seg=1)
    if far: return
    for z in (.07, .36, .66, .95, H - .01): bolt(p, 'bolt', (x + .006, -.004, z), .0065)
    for t in np.arange(.22, W - .05, .38):
        for z in (.07, H - .01): bolt(p, 'bolt', (x + t, -.006, z), .0055)


@prop('school_blue_frame', '하늘색 앵글 철망 틀 한 칸. 폭 1.30 m(로컬 x), 높이 1.15 m. 기둥은 왼쪽 끝')
def _(p, far): angle_frame(p, far, '#83abc4', 1021, 1.3, 1.15, .14)


@prop('school_teal_frame', '청록색 앵글 철망 틀 한 칸. 폭 1.60 m(로컬 x), 높이 1.30 m. 기둥은 왼쪽 끝')
def _(p, far): angle_frame(p, far, '#4d8a88', 1022, 1.6, 1.30, .20)


@prop('school_teal_post', '청록색 철망 줄의 마지막 기둥')
def _(p, far):
    p.mat('steel', '#ffffff', .5, tex=paint('#4d8a88', 1023, 256, streak=.25, rust=.2, dirt=.35)); p.rbox('steel', -.025, .025, -.003, .003, -.06, 1.34, r=.002, seg=1); p.rbox('steel', -.025, -.019, 0, .048, -.06, 1.34, r=.002, seg=1)


@prop('school_curve_mirror', '담 위에 선 볼록거울. 지름 0.84 m, 높이 1.85 m. 주황 테와 챙, 갈색 관 기둥, 뒤쪽 조임쇠. 거울은 +y 로 길 쪽을 내려다본다(놓을 때 뒤집어 쓴다)')
def _(p, far):
    n = 14 if far else 44; m = 8 if far else 18; p.mat('orange', '#ffffff', .5, tex=paint('#b8502c', 1031, 256, streak=.25, rust=.15, dirt=.35)); p.mat('pole', '#ffffff', .6, .1, tex=paint('#5f5b57', 1032, 256, streak=.4, rust=.28, dirt=.3)); p.mat('glass', '#ffffff', .10, .15, tex=reflection()); p.mat('zinc', '#ffffff', .5, .4, tex=paint('#7d807e', 1033, 128, rust=.3)); p.mat('back', '#ffffff', .6, tex=paint('#a65a3c', 1034, 256, streak=.3, rust=.3, dirt=.4))
    # 뿌리에서 굽어 오르는 굵은 관
    p.path('pole', [(0, .34, .05), (0, .0, .05), (0, 0, .22)], .044, n=m, bend=.10); p.lathe_at('pole', 0, 0, .20, [(.044, 0), (.044, 1.24), (.049, 1.242), (.049, 1.29), (.040, 1.305)], m)
    for z in (.21, .55): p.lathe_at('pole', 0, 0, z, [(.044, 0), (.050, .003), (.050, .032), (.044, .035)], m)
    for z in (1.02, 1.20): p.lathe_at('zinc', 0, 0, z, [(.045, 0), (.052, .002), (.052, .034), (.045, .036)], m); p.rbox('zinc', -.020, .020, -.115, -.045, z + .008, z + .028, r=.003, seg=1); bolt(p, 'zinc', (.060, 0, z + .018), .009, X) if not far else None
    p.rbox('zinc', -.055, .055, -.128, -.112, .96, 1.32, r=.003, seg=1)
    with p.at(0, -.150, 1.14, pitch=90 + 12):  # 앞(-y)으로 기운 접시
        R = .42; p.lathe('back', [(.05, 0), (R - .03, .010), (R, .030), (R, .046)], n=n, cap1=False); p.lathe('orange', [(R - .004, .024), (R + .014, .026), (R + .016, .062), (R - .012, .066), (R - .016, .052)], n=n, cap0=False, cap1=False)
        A = np.linspace(math.pi / 2, 0, 5 if far else 13); V, UV, F = [], [], []
        for t in A:
            q = (R - .014) * math.sin(t)
            for u in np.linspace(0, 2 * math.pi, n + 1): V.append((q * math.cos(u), q * math.sin(u), .050 + .055 * math.cos(t))); UV.append((.5 + .49 * math.sin(t) * math.cos(u), .5 - .49 * math.sin(t) * math.sin(u)))
        for i in range(len(A) - 1):
            for k in range(n): q = [i * (n + 1) + k, i * (n + 1) + k + 1, (i + 1) * (n + 1) + k + 1, (i + 1) * (n + 1) + k]; F += [q[0], q[1], q[2], q[0], q[2], q[3]]
        p.add('glass', V, F, UV, smooth=True)
        # 위쪽 챙
        a = np.linspace(math.radians(30), math.radians(150), 8 if far else 26); V, UV, F = [], [], []
        for i, t in enumerate(a):
            for z in (.030, .030 + .115 * math.sin((i / (len(a) - 1)) * math.pi) ** .5): V.append(((R + .018) * math.cos(t), (R + .018) * math.sin(t), z)); UV.append((i / len(a), z * 5))
        for i in range(len(a) - 1): q = [2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2]; F += [q[0], q[1], q[2], q[0], q[2], q[3], q[2], q[1], q[0], q[3], q[2], q[0]]
        p.add('orange', V, F, UV, smooth=False)


@prop('school_black_drain', '석축에 붙은 검은 주철 빗물관. 지름 0.12 m. 2.4 m 높이에서 앞으로 36도 꺾여 2.5 m 더 오른다. 아래 끝은 녹슬어 벌어졌다')
def _(p, far):
    n = 12 if far else 34; m = 5 if far else 10; r = .058; y = -.10; p.mat('pipe', '#ffffff', .42, .05, tex=paint('#2e2c2d', 1041, 512, streak=.45, rust=.22, dirt=.5, fade=.10)); p.mat('rust', '#ffffff', .95, .1, tex=paint('#40342d', 1042, 256, rust=.9, dirt=.5), double=True); p.mat('tag', '#a99a5e', .7)
    T = math.radians(36.4); B = 2.40; L = 2.50; p.path('pipe', [(0, y, .34), (0, y, B), (0, y - L * math.sin(T), B + L * math.cos(T))], r, n=n, bend=.16)
    ring = [(r, 0), (r + .010, .004), (r + .013, .012), (r + .013, .040), (r + .009, .050), (r, .053)]
    for z in (.36, .98, 1.52, 2.14): p.lathe_at('pipe', 0, y, z, ring, n)
    with p.at(0, y, B, pitch=36.4):
        for z in (.20, .82, 1.42, 2.02, 2.44): p.lathe('pipe', [(a, z + b) for a, b in ring], n=n)
        for z in (.55, 1.75):
            for x in (-1, 1): p.path('rust', [(x * (r + .001), -.01, z), (x * (r + .016), .02, z), (x * (r + .016), .15, z)], .006, n=m, bend=.012)
            p.lathe('rust', [(r + .0005, z - .012), (r + .005, z - .012), (r + .005, z + .012), (r + .0005, z + .012)], n=n)
    # 벌어진 밑동
    rows = []
    for z, k, d in ((.0, 1.28, .014), (.06, 1.20, .010), (.16, 1.06, .004), (.34, 1.0, 0)): rows.append(np.array([(r * k * math.cos(a) + d * math.sin(5 * a), y + r * k * math.sin(a) + d * math.cos(4 * a), z + (.022 * math.sin(3 * a) + .012 * math.sin(7 * a) if z == 0 else 0)) for a in np.linspace(0, 2 * math.pi, n + 1)[:-1]]))
    p.loft('rust', rows, caps=False)
    for z in (1.25,):
        for x in (-1, 1): p.path('rust', [(x * (r + .001), y - .01, z), (x * (r + .016), y + .02, z), (x * (r + .016), .05, z)], .006, n=m, bend=.012)
        p.lathe_at('rust', 0, y, z - .012, [(r + .0005, 0), (r + .005, 0), (r + .005, .024), (r + .0005, .024)], n)
    p.rbox('tag', -.014, .014, y - r - .002, y - r + .004, .86, .884, r=.001, seg=1)


@prop('school_rail_post', '스테인리스 난간 기둥. 높이 0.92 m. 두 줄(0.46·0.90 m) 관을 받친다. 바닥에 모르타르 자국')
def _(p, far):
    n = 9 if far else 20; p.mat('post', '#ffffff', .42, .30, tex=paint('#aaa89f', 1051, 256, streak=.35, rust=.16, dirt=.45)); p.mat('mortar', '#ffffff', .95, tex=paint('#7d7a70', 1052, 128, dirt=.6, streak=0))
    p.lathe_at('post', 0, 0, -.04, [(.0215, 0), (.0215, .925)], n); p.lathe('mortar', [(.048, -.02), (.044, .003), (.030, .007), (.022, .010)], n=n)
    p.lathe_at('post', 0, 0, .435, [(.022, 0), (.0265, .002), (.0265, .048), (.022, .050)], n)


@prop('school_rail_joint', '난간 관의 이음 토막. 길이 0.11 m(로컬 x)')
def _(p, far):
    n = 9 if far else 22; p.mat('post', '#ffffff', .42, .30, tex=paint('#b4b2aa', 1053, 128, streak=.1, dirt=.3)); p.seg('post', (-.055, 0, 0), (.055, 0, 0), .0290, n=n)
    if not far:
        for x in (-.052, 0, .052): p.seg('post', (x - .002, 0, 0), (x + .002, 0, 0), .0300, n=n)


@prop('school_stone_marker', '갈림길의 네모 돌기둥. 0.18 m, 높이 1.62 m. 모를 죽인 머리와 목 홈. 글은 새기지 않았다')
def _(p, far):
    s = 1 if far else 3; p.mat('stone', '#ffffff', .85, tex=granite('#a39b8a', 1061, 160, .34, .55, 6)); p.mat('head', '#ffffff', .85, tex=granite('#a8a08f', 1062, 256, .34, .0)); p.mat('base', '#ffffff', .95, tex=granite('#8a867b', 1063, 256, .25, .5)); w = .088
    p.rbox('stone', -w, w, -w, w, -.02, 1.40, r=.012, seg=s); p.rbox('stone', -w + .012, w - .012, -w + .012, w - .012, 1.39, 1.425, r=.004, seg=1)
    sq = lambda k, z: np.array([(k * a, k * b, z) for a, b in ((-1, -.95), (-.95, -1), (.95, -1), (1, -.95), (1, .95), (.95, 1), (-.95, 1), (-1, .95))])
    p.loft('head', [sq(w + .001, 1.42), sq(w + .008, 1.432), sq(w + .008, 1.53), sq(w - .012, 1.585), sq(w * .45, 1.615)])
    p.rbox('base', -.17, .17, -.16, .16, -.10, .035, r=.012, seg=s)


@prop('school_camellia', '흰 꽃이 듬성한 동백 울타리 한 무더기. 폭 1.5 m(로컬 x), 깊이 0.7 m, 높이 1.35 m')
def _(p, far):
    q = Plant(p, far, 1071); rng = np.random.default_rng(1072)
    for i in range(5): x = -.45 + .22 * i + rng.uniform(-.05, .05); q.stem([(x, 0, -.05), (x + rng.uniform(-.1, .1), rng.uniform(-.06, .06), .38), (x + rng.uniform(-.25, .25), rng.uniform(-.15, .15), .95)], .016, col=2)
    n = 230 if far else 1350; k = 0
    while k < n:
        u = rng.normal(size=3); u /= np.linalg.norm(u); c = u * np.array((.74, .34, .56)) * (1 + .34 * math.sin(5 * u[0] + 2) * math.cos(4 * u[2] + u[1])) * rng.uniform(.45, 1.04) + Z * .76
        if c[2] < .12 + .12 * math.sin(c[0] * 9) or rng.random() < .10 + .18 * (math.sin(c[0] * 11 + c[2] * 7) > .75): continue
        k += 1; w = u + Z * .35 + rng.normal(size=3) * .45; q.leaf(c, w, Z + rng.normal(size=3) * .4, (.150 if far else .102) * rng.uniform(.75, 1.2), (.092 if far else .058), .5, .30, int(rng.choice((4, 4, 4, 0, 4, 6))), 0, 'broad', 2)
        if not far and k % 9 == 0: b = c * .75 + Z * .19; q.stem([b, c], .004, col=2)
    for i in range(5 if far else 15):
        a = rng.uniform(0, 6.283); h = rng.uniform(-.3, .75); e = np.array((math.cos(a) * math.sqrt(1 - h * h), math.sin(a) * math.sqrt(1 - h * h), h)); c = e * np.array((.74, .36, .56)) + Z * .76
        for j in range(5 if far else 9): b = j * 2.4; side = np.cross(e, Z); side /= np.linalg.norm(side); up = np.cross(side, e); d = side * math.cos(b) + up * math.sin(b); q.leaf(c, d + e * (.45 + .10 * j), e, .040, .040, .7, .35, 7, 2, 'round', 2)


@prop('school_gym_spout', '체육관 모서리의 긴 홈통. 길이 8.5 m(위로), 지름 0.11 m. 위는 누런 크림색, 아래 2 m 는 푸른 회색 새 관')
def _(p, far):
    n = 12 if far else 32; r = .052; y = -.10; p.mat('cream', '#ffffff', .55, tex=paint('#ab9a7c', 1081, 512, streak=.35, dirt=.5)); p.mat('grey', '#ffffff', .45, tex=paint('#7d8492', 1082, 512, streak=.2, dirt=.45)); p.mat('band', '#ffffff', .6, .2, tex=paint('#4d4a44', 1083, 128, rust=.5))
    p.lathe_at('grey', 0, y, 0, [(r + .008, 0), (r + .008, 2.05), (r + .013, 2.055), (r + .013, 2.15), (r + .004, 2.16)], n); p.lathe_at('cream', 0, y, 2.1, [(r, 0), (r, 6.4)], n)
    for z in (4.35, 6.60): p.lathe_at('cream', 0, y, z, [(r, 0), (r + .007, .004), (r + .007, .11), (r, .115)], n)
    for z in (.45, 1.62, 3.1, 4.9, 6.2, 7.6):
        q = r + (.009 if z < 2 else .001); p.lathe_at('band', 0, y, z, [(q, 0), (q + .005, 0), (q + .005, .028), (q, .028)], n)
        for x in (-1, 1): p.path('band', [(x * q, y, z + .014), (x * (q + .014), y + .03, z + .014), (x * (q + .014), .0, z + .014)], .006, n=5 if far else 8, bend=.012)


@prop('school_kink_spout', '기둥 모서리의 푸른 회색 홈통. 길이 4.2 m(위로), 지름 0.10 m. 아래에서 옆으로 한 번 비켜 내려온다')
def _(p, far):
    n = 12 if far else 30; r = .050; y = -.09; p.mat('grey', '#ffffff', .42, tex=paint('#7f8795', 1091, 512, streak=.25, dirt=.4)); p.mat('band', '#ffffff', .5, .4, tex=paint('#8a8c8a', 1092, 128, rust=.3))
    p.path('grey', [(.17, y, 0), (.17, y, .55), (.0, y, 1.05), (0, y, 4.2)], r, n=n, bend=.10)
    for x, z in ((.17, .44), (0, 1.16), (0, 2.75)): p.lathe_at('grey', x, y, z, [(r, 0), (r + .008, .004), (r + .008, .085), (r, .09)], n)
    for z in (1.75, 3.35): p.lathe_at('band', 0, y, z, [(r + .001, 0), (r + .006, 0), (r + .006, .030), (r + .001, .030)], n); p.rbox('band', -.010, .010, y + r, .0, z + .004, z + .026, r=.002, seg=1); p.rbox('band', r, r + .05, y - .004, y + .004, z + .002, z + .028, r=.002, seg=1)


@prop('school_yard_conduit', '체육관 벽의 전선관 한 줄과 받침 고리. 길이 2.0 m(로컬 x). 이어 붙인다. z 의 0 은 관')
def _(p, far):
    n = 9 if far else 20; p.mat('pipe', '#ffffff', .5, tex=paint('#8b867b', 1101, 256, streak=.2, dirt=.4, rust=.10)); p.mat('clip', '#ffffff', .6, .3, tex=paint('#625d53', 1102, 128, rust=.5)); y = -.075
    p.seg('pipe', (-1, y, 0), (1, y, 0), .027, n=n, caps=False); p.seg('pipe', (-1.0, y, 0), (-.88, y, 0), .033, n=n)
    for x in (-.55, .45):
        p.seg('clip', (x, .10, 0), (x, y, 0), .010, n=6 if far else 10); p.seg('clip', (x - .014, y, 0), (x + .014, y, 0), .034, n=n); p.lathe_at('clip', x, -.001, 0, [(.001, 0), (.001, .001)], 6)
        with p.at(x, 0, 0, pitch=90): p.lathe('clip', [(.030, 0), (.030, .006), (.012, .010)], n=n)


@prop('school_conduit_end', '전선관의 끝. 관이 벽 모서리에서 아래로 둥글게 처지고 상자로 들어간다. 폭 0.5 m. z 의 0 은 관')
def _(p, far):
    n = 9 if far else 20; m = 5 if far else 9; p.mat('pipe', '#ffffff', .5, tex=paint('#8b867b', 1103, 256, streak=.2, dirt=.4, rust=.10)); p.mat('box', '#ffffff', .6, tex=paint('#b3ab98', 1104, 128, streak=.3, dirt=.5, rust=.1)); p.mat('black', '#1b1b1c', .6); y = -.075
    p.path('pipe', [(-.12, y, 0), (.16, y, 0), (.20, y, .28)], .025, n=n, bend=.12); p.rbox('box', .12, .28, -.14, -.02, .27, .48, r=.006, seg=1 if far else 2)
    p.path('black', [(.24, y, .29), (.25, y, .10), (.40, y, -.02), (.42, y, .20)], .006, n=m, bend=.08); p.path('black', [(.16, y, .47), (.14, y, .62), (.02, y, .72)], .005, n=m, bend=.05)


@prop('school_door_wiring', '출입구 기둥 위의 흰 접속 상자와 전선관. 관이 휘어 내려가 작은 감지기로 간다. 폭 0.75 m, 높이 1.2 m. z 의 0 은 상자 가운데')
def _(p, far):
    n = 9 if far else 18; m = 5 if far else 8; p.mat('box', '#ffffff', .55, tex=paint('#bdb7a8', 1111, 128, streak=.3, dirt=.4)); p.mat('pipe', '#ffffff', .5, tex=paint('#b7b2a4', 1112, 256, streak=.2, dirt=.4)); p.mat('clip', '#5b5850', .6, .3); p.mat('black', '#1b1b1c', .6); p.mat('white', '#c6c4ba', .4); y = -.04
    p.rbox('box', -.085, .085, -.09, 0, -.08, .08, r=.008, seg=1 if far else 2); p.rbox('box', -.092, .092, -.098, -.088, -.087, .087, r=.004, seg=1)
    p.path('pipe', [(-.02, y, -.08), (-.02, y, -.55), (.12, y, -.80), (.46, y, -.98)], .017, n=n, bend=.16); p.path('pipe', [(.22, y, .10), (.22, y, -.48), (.17, y, -.66)], .012, n=n, bend=.08)
    for x, z in ((-.02, -.24), (-.02, -.46), (.22, -.12)): p.path('clip', [(x - .032, 0, z), (x - .020, y - .019, z), (x + .020, y - .019, z), (x + .032, 0, z)], .005, n=m, bend=.01)
    p.rbox('white', .45, .53, -.13, -.01, -1.08, -.94, r=.006, seg=1 if far else 2); p.lathe_at('black', .49, -.07, -1.15, [(.026, 0), (.030, .01), (.030, .07)], n)
    for z, a in ((.03, .09), (.06, .13)): p.path('black', droop((-.80, -.02, z - .10), (-.08, y, z), a, 5 if far else 14), .004, n=m, bend=0, steps=2)
    p.path('black', [(.08, y, .02), (.20, y, .06), (.34, y, .02), (.36, y, .14)], .005, n=m, bend=.05)


@prop('school_insulator', '벽 모서리의 인입 애자 셋과 앵글. 폭 0.3 m')
def _(p, far):
    n = 8 if far else 18; p.mat('iron', '#ffffff', .8, .2, tex=paint('#54463a', 1121, 128, rust=.8)); p.mat('white', '#c9c7be', .25); p.rbox('iron', -.16, .16, -.17, -.13, -.006, .006, r=.002, seg=1); p.rbox('iron', -.02, .02, -.17, 0, -.006, .006, r=.002, seg=1); p.rbox('iron', -.025, .025, -.006, 0, -.10, .05, r=.002, seg=1)
    for x in (-.13, 0, .13): p.lathe_at('white', x, -.15, .006, [(.010, 0), (.026, .006), (.028, .022), (.017, .030), (.026, .040), (.024, .058), (.008, .066)], n)


@prop('school_rust_sign', '난간에 묶어 둔 칠이 벗겨진 붉고 누런 철판. 0.42×0.78 m. 글은 남아 있지 않다')
def _(p, far):
    rng = np.random.default_rng(1131); w, h = 256, 512; y = np.linspace(0, 1, h)[:, None]; a = np.where((y < .30)[..., None], np.array((176, 158, 122.)), np.array((128, 66, 48.))) * np.ones((h, w, 1)); n = noise(w, h, 40, rng) * .6 + noise(w, h, 9, rng) * .4
    m = np.clip((n - .55) * 9, 0, 1)[..., None]; a = a * (.90 + .14 * noise(w, h, 7, rng)[..., None]); a = a * (1 - m) + np.array((86, 58, 42.)) * (.7 + .6 * noise(w, h, 4, rng)[..., None]) * m
    for k in range(4): yy = int(h * (.09 + .05 * k)); a[yy:yy + 6, 40 + 9 * k:w - 46 - 17 * (k % 3)] *= .72
    p.mat('sign', '#ffffff', .8, tex=Image.fromarray(a.clip(0, 255).astype(np.uint8))); p.mat('wire', '#4a3c32', .7, .3); p.rbox('sign', -.21, .21, -.006, .0, 0, .78, r=.002, seg=1)
    for x in (-.17, .17):
        for z in (.10, .68): p.path('wire', [(x, -.010, z - .012), (x, -.010, z + .012), (x, .05, z + .012), (x, .05, z - .012), (x, -.010, z - .012)], .0022, n=5, bend=.006)


@prop('school_yard_cabinet', '학교 마당의 잿빛 기계 함. 폭 1.25 m, 높이 0.85 m, 깊이 0.5 m. 옆으로 흰 덕트가 나온다')
def _(p, far):
    s = 1 if far else 2; n = 10 if far else 22; p.mat('case', '#ffffff', .55, tex=paint('#a3a7a6', 1141, 512, streak=.35, rust=.12, dirt=.5)); p.mat('lid', '#ffffff', .6, tex=paint('#8d9190', 1142, 256, streak=.2, rust=.2, dirt=.6)); p.mat('dark', '#26282a', .8); p.mat('duct', '#ffffff', .5, tex=paint('#b9b9b2', 1143, 128, streak=.3, dirt=.4))
    p.rbox('dark', -.58, .58, -.22, .22, 0, .07, r=.004, seg=1); p.rbox('case', -.625, .625, -.25, .25, .06, .80, r=.010, seg=s); p.rbox('lid', -.65, .65, -.28, .28, .795, .85, r=.012, seg=s)
    p.mat('door', '#ffffff', .5, tex=paint('#aab0ae', 1144, 512, streak=.45, rust=.18, dirt=.35)); p.mat('zinc', '#8c908e', .4, .7)
    # 앞면의 문 두 짝. 둘레가 파인 어두운 틈 위로 조금 나오고, 가운데가 얕게 눌렸다.
    for a, c in ((-.605, -.008), (.008, .605)):
        p.rbox('dark', a - .005, c + .005, -.2525, -.249, .085, .775, r=.001, seg=1); p.rbox('door', a, c, -.262, -.250, .090, .770, r=.004, seg=s)
        if far: continue
        for z in (.155, .705): p.rbox('door', a + .05, c - .05, -.2645, -.260, z - .004, z + .004, r=.002, seg=1)
        side = -1 if a < -.1 else 1; edge = a if side < 0 else c
        for z in (.19, .67):
            p.path('zinc', [(edge + side * .006, -.262, z - .035), (edge + side * .006, -.262, z + .035)], .0065, n=10)
            for k in (-.020, .020): p.rbox('zinc', *sorted((edge, edge - side * .030)), -.2655, -.261, z + k - .009, z + k + .009, r=.001, seg=1)
        # 통풍 살. 비늘처럼 아래로 벌어진 틈
        for k in range(7):
            z = .20 + .028 * k; x = (a + c) / 2; p.rbox('dark', x - .15, x + .15, -.2632, -.260, z, z + .010, r=.001, seg=1); p.rbox('door', x - .152, x + .152, -.2690, -.260, z + .010, z + .017, r=.002, seg=1)
    if not far:
        # 눌러 돌리는 손잡이와 열쇠 구멍, 이름 없는 작은 경고 판
        p.rbox('zinc', .030, .075, -.2665, -.261, .42, .56, r=.004, seg=1); p.rbox('dark', .036, .069, -.2675, -.265, .428, .552, r=.003, seg=1); p.rbox('zinc', .044, .061, -.2775, -.266, .445, .535, r=.005, seg=2)
        p.path('zinc', [(.0525, -.262, .395), (.0525, -.268, .395)], .010, n=14); p.rbox('dark', .0512, .0538, -.2688, -.267, .389, .401, r=.0004, seg=1)
        p.rbox('lid', -.36, -.24, -.2636, -.261, .56, .64, r=.002, seg=1)
        for x in (-.55, .55):
            for y in (-.235, .235): p.path('zinc', [(x, y, .0), (x, y, .022)], .011, n=6)
    p.path('duct', [(-.40, .10, .84), (-.40, .10, .98), (-.40, .32, .98)], .055, n=n, bend=.06)
