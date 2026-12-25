"""골목 집 문 옆 벽에 달린 작은 물건. 가스 계량기, 전기 계량기, 우편함 셋, 인터넷 단자함.

상점가 뒷골목(N310·N352)과 참배길 집(N127·N137) 거리 사진에서 읽은 짜임을 따른다. 글은 지어냈다.
모두 벽면이 y=0, 앞이 -y, 몸통 아래 가운데가 원점이다.
"""
import math
import numpy as np
from street_heater import note
from street_lib import paint, prop, supersample
from street_meter import font, screw


def slab(p, mat, prof, y0, y1, r, far):
    """앞에서 본 윤곽 prof [(x, z)] 를 y0(앞)에서 y1(뒤)까지 민 몸통. 앞 모서리를 r 만큼 둥글린다."""
    P = np.array(prof, float); c = P.mean(0); n = 1 if far else 3; rings = []
    ext = np.abs(P - c).max(0)
    for i in range(n + 1):
        a = math.pi / 2 * i / n; k = 1 - r * (1 - math.sin(a)) / ext; rings.append(np.array([(c[0] + (x - c[0]) * k[0], y0 + r * (1 - math.cos(a)), c[1] + (z - c[1]) * k[1]) for x, z in P]))
    rings.append(np.array([(x, y1, z) for x, z in P])); p.loft(mat, rings)


def rounded(x0, x1, z0, z1, r, n):
    """네 귀를 둥글린 네모 윤곽. r 은 (왼아래, 오른아래, 오른위, 왼위)."""
    out = []
    for (cx, cz, a), q in zip(((x0, z0, 180), (x1, z0, 270), (x1, z1, 0), (x0, z1, 90)), r):
        sx = 1 if cx == x0 else -1; sz = 1 if cz == z0 else -1
        for i in range(n + 1): t = math.radians(a + 90 * i / n); out.append((cx + sx * q + q * math.cos(t), cz + sz * q + q * math.sin(t)))
    return out


@prop('gas_lobe', '아래가 둥글게 좁아지는 흰 주물 가스 계량기. 폭 0.22 m, 높이 0.30 m, 깊이 0.14 m. 위 두 이음은 x ±0.065, 벽에서 0.075 m. 벽면이 y=0, 아래 가운데가 원점')
def _(p, far):
    n = 2 if far else 6; s = 1 if far else 3; f = -.138
    p.mat('case_paint', '#ffffff', .5, tex=paint('#c3c4bf', 4301, 256, streak=.14, dirt=.26, edge=.05)); p.mat('zinc', '#8f9395', .45, .6); p.mat('black', '#1a1c1d', .5); p.mat('gap', '#6d6f6b', .9)
    def face(d, k):
        d.rectangle([0, 0, 160 * k, 60 * k], fill='#a9aaa5'); d.rounded_rectangle([10 * k, 10 * k, 150 * k, 50 * k], 4 * k, fill='#1c2122')
        for i, t in enumerate('02619'): d.text(((20 + 25 * i) * k, 14 * k), t, font=font(26 * k), fill='#a4aaa5')
    p.mat('count', '#ffffff', .3, tex=supersample((160, 60), face, 2))
    # 위 반쪽은 네모나고, 이음매 아래 통은 넓게 불룩하다가 귀를 크게 깎는다
    slab(p, 'case_paint', rounded(-.100, .100, .165, .300, (.012, .012, .026, .026), n), f + .010, -.006, .012, far)
    slab(p, 'gap', rounded(-.103, .103, .012, .188, (.055, .055, .012, .012), n), f + .012, -.010, .004, far)
    slab(p, 'case_paint', rounded(-.110, .110, .0, .180, (.062, .062, .012, .012), n), -.072, -.004, .010, far)
    slab(p, 'case_paint', rounded(-.110, .110, .0, .180, (.062, .062, .012, .012), n), f, -.080, .012, far)
    for x in (-.065, .065): p.lathe_at('case_paint', x, -.075, .292, [(.026, 0), (.026, .014), (.022, .020)], 8 if far else 20); p.lathe_at('zinc', x, -.075, .310, [(.024, 0), (.025, .002), (.025, .020), (.018, .024), (.018, .046)], 6 if far else 12)
    with p.at(.036, f + .012, .196, pitch=-10): p.rbox('case_paint', -.050, .050, -.030, .010, 0, .060, r=.007, seg=s); p.plate('count', 0, -.0306, .012, .080, .030)
    p.mat('tag', '#ffffff', .8, tex=note(4303), double=True)
    with p.at(-.062, f - .008, .228, roll=-9): p.plate('tag', 0, 0, -.150, .060, .150)
    if far: return
    with p.at(-.060, f + .012, .250, pitch=90): p.lathe('black', [(.014, 0), (.014, .010), (.010, .013), (.010, .024), (.007, .027), (.001, .027)], n=18, cap0=False)
    p.rbox('case_paint', -.034, .034, -.100, -.040, .296, .312, r=.006, seg=2)
    for x, z in ((-.100, .172), (.100, .172), (-.102, .085), (.102, .085), (-.052, .012), (.052, .012)):
        with p.at(x, f + .004, z, pitch=90): p.lathe('zinc', [(.0075, -.010), (.0075, .004), (.0035, .006), (.0005, .006)], n=6, cap0=False)
    p.rbox('case_paint', -.066, .066, f - .0024, f + .004, .070, .140, r=.0024, seg=1); p.rbox('case_paint', -.076, .076, f - .0040, f + .004, .150, .158, r=.002, seg=1)
    p.path('zinc', [(.092, f - .004, .176), (.100, f - .012, .186), (.106, f - .004, .180)], .0012, n=5, bend=.004)


@prop('meter_square', '네 귀가 둥근 옛 전기 계량기. 폭 0.21 m, 높이 0.25 m, 깊이 0.14 m. 뿌연 유리창. 색을 주면 몸통에 곱한다. 벽면이 y=0, 아래 가운데가 원점. 관은 놓는 쪽에서 단다')
def _(p, far):
    n = 3 if far else 7; f = -.138
    p.mat('case_paint', '#ffffff', .42, tex=paint('#c4c4bd', 4311, 256, streak=.18, dirt=.26, edge=.06, fade=.14)); p.mat('black', '#15181a', .8); p.mat('zinc', '#8f9395', .45, .6)
    def dial(d, k):
        d.rectangle([0, 0, 200 * k, 160 * k], fill='#8f948e'); d.rectangle([0, 0, 200 * k, 26 * k], fill='#5d625f'); d.rounded_rectangle([28 * k, 34 * k, 172 * k, 128 * k], 6 * k, fill='#c9cbc2')
        d.rectangle([48 * k, 48 * k, 152 * k, 74 * k], fill='#24292a')
        for i, t in enumerate('30574'): d.text(((54 + 20 * i) * k, 48 * k), t, font=font(22 * k), fill='#c3c8c0')
        d.rectangle([44 * k, 92 * k, 156 * k, 98 * k], fill='#6f7571'); d.rectangle([88 * k, 90 * k, 98 * k, 100 * k], fill='#8d2a22')
        for i in range(3): d.line([(60 * k, (108 + 6 * i) * k), (140 * k, (108 + 6 * i) * k)], fill='#7d827d', width=k)
    p.mat('dial', '#ffffff', .16, tex=supersample((200, 160), dial, 2))
    p.rbox('case_paint', -.108, .108, -.016, 0, .004, .246, r=.012, seg=1 if far else 2)
    slab(p, 'case_paint', rounded(-.105, .105, .0, .250, (.022, .022, .042, .042), n), f, -.014, .020, far)
    p.plate('dial', 0, f - .0012, .098, .136, .104)
    if far: return
    for a, b, c, d in ((-.074, .074, .200, .207), (-.074, .074, .092, .099), (-.074, -.067, .092, .207), (.067, .074, .092, .207)): p.rbox('case_paint', a, b, f - .006, f + .002, c, d, r=.002, seg=1)
    p.rbox('case_paint', -.070, .070, f - .003, f + .004, .012, .062, r=.003, seg=1)
    for x in (-.052, .052): screw(p, 'zinc', x, f - .0034, .037, .006)
    # 아래에서 나와 벽으로 들어가는 전선 고리와 봉인
    for x, q in ((-.022, 0), (.002, .010), (.026, .004)): p.path('black', [(x, -.075, .012), (x, -.078, -.040 - q), (x + .006, -.046, -.066 - q), (x + .010, -.012, -.040), (x + .010, .004, -.030)], .0055, n=7, bend=.018)
    p.cyl('zinc', .086, f + .012, .010, .024, .005, n=8)


@prop('mailbox_steel', '검은 몸통에 스테인리스 앞판을 단 우편함. 폭 0.34 m, 높이 0.34 m, 깊이 0.17 m. 둥근 뚜껑. 자물쇠에 열쇠가 걸렸다. 벽면이 y=0, 아래 가운데가 원점')
def _(p, far):
    f = -.165; n = 4 if far else 12; p.mat('shell', '#ffffff', .5, .1, tex=paint('#33363a', 4321, 128, streak=.12, dirt=.25, edge=.08)); p.mat('steel', '#ffffff', .32, .55, tex=paint('#a7a7a5', 4322, 256, streak=.05, dirt=.03, edge=.0)); p.mat('black', '#111314', .8); p.mat('zinc', '#a2a5a5', .35, .7)
    W = .170; top = lambda x: .300 + .036 * (1 - (x / W) ** 2)
    prof = [(-W, 0), (W, 0)] + [(x, top(x) - .006) for x in np.linspace(W, -W, n + 1)]; slab(p, 'shell', prof, f + .012, 0, .004, far)
    X = np.linspace(-W - .004, W + .004, n + 1); g = f - .012; V = []; F = []
    for x in X: V += [(x, g, top(x) - .014), (x, g, top(x)), (x, 0, top(x)), (x, f + .014, top(x) - .014)]
    for i in range(n):
        for a in range(3): q = (4 * i + a, 4 * i + a + 1, 4 * i + a + 5, 4 * i + a + 4); F += [q[0], q[2], q[1], q[0], q[3], q[2]]
        F += [4 * i, 4 * i + 3, 4 * i + 7, 4 * i, 4 * i + 7, 4 * i + 4]
    F += [0, 1, 2, 0, 2, 3]; e = 4 * n; F += [e, e + 2, e + 1, e, e + 3, e + 2]
    p.add('shell', V, F, [(.5 + v[0], .5 + v[1] * 2 + v[2]) for v in V])
    p.rbox('steel', -W + .008, W - .008, f, f + .014, .006, .286, r=.003, seg=1)
    if far: p.box('black', -W + .010, W - .010, f - .0008, f, .214, .217); return
    # 편지 넣는 뚜껑의 위아래 접힌 자리
    for z in (.180, .228): p.rbox('steel', -W + .008, W - .008, f - .004, f + .002, z, z + .005, r=.0018, seg=1); p.box('black', -W + .010, W - .010, f - .0006, f + .001, z - .003, z)
    with p.at(0, f, .036, pitch=90): p.lathe('black', [(.024, -.002), (.024, .003), (.020, .004), (.001, .004)], n=20, cap0=False); p.lathe('zinc', [(.010, .003), (.010, .010), (.008, .011), (.001, .011)], n=16, cap0=False)
    p.box('zinc', -.0012, .0012, f - .032, f - .010, .031, .041); p.ring('zinc', (0, f - .030, .020), .011, .0010, axis='y', n=16, m=4); p.box('zinc', -.005, .005, f - .031, f - .029, -.018, .010)
    for x in (-1, 1): screw(p, 'zinc', x * (W - .020), f - .0004, .020, .004)


@prop('mailbox_blue', '파란 플라스틱 몸통에 살구빛 뚜껑이 달린 좁은 우편함. 폭 0.18 m, 높이 0.40 m, 깊이 0.11 m. 벽면이 y=0, 아래 가운데가 원점')
def _(p, far):
    s = 1 if far else 3; n = 2 if far else 5; p.mat('tub', '#ffffff', .5, tex=paint('#3f6274', 4331, 256, streak=.20, dirt=.22, edge=.10, fade=.16)); p.mat('lid', '#ffffff', .6, tex=paint('#b98468', 4332, 256, streak=.28, dirt=.32, edge=.06, fade=.14)); p.mat('black', '#121516', .9)
    # 아래로 갈수록 얕아지는 통
    ring = lambda y, k, z: np.array([(x * k, yy, z) for x, yy in [(-.088, 0), (.088, 0)] + [(q[0], q[1]) for q in ((.088, y + .014), (.082, y + .004), (.072, y), (-.072, y), (-.082, y + .004), (-.088, y + .014))]])
    p.loft('tub', [ring(-.058, .90, 0), ring(-.070, .97, .010), ring(-.082, 1, .060), ring(-.094, 1, .250)]); p.box('black', -.080, .080, -.090, -.006, .250, .262)
    # 비스듬한 뚜껑. 앞 끝에 손 넣는 자리를 도려냈다
    V = [(-.090, 0, .400), (.090, 0, .400), (.090, -.070, .390), (-.090, -.070, .390), (-.090, -.106, .262), (.090, -.106, .262), (.090, 0, .262), (-.090, 0, .262)]
    p.add('lid', V, [0, 3, 2, 0, 2, 1, 3, 4, 5, 3, 5, 2, 1, 2, 5, 1, 5, 6, 0, 7, 4, 0, 4, 3], [(0, 0), (1, 0), (1, .2), (0, .2), (0, 1), (1, 1), (1, 1), (0, 1)])
    for a, b in ((-.090, -.040), (.040, .090)): p.rbox('lid', a, b, -.1075, -.100, .244, .268, r=.002, seg=1)
    im = supersample((150, 100), lambda d, k: (d.rectangle([0, 0, 150 * k, 100 * k], fill='#bfc3bd'), [d.line([(14 * k, (22 + 16 * i) * k), ((132 - 22 * (i % 2)) * k, (22 + 16 * i) * k)], fill='#5d6a78', width=3 * k) for i in range(4)]), 2)
    p.mat('slip', '#ffffff', .7, tex=im); p.plate('slip', 0, -.0905, .140, .096, .062)
    if far: return
    for x in (-.064, .064): p.rbox('tub', x - .004, x + .004, -.092, -.070, .020, .240, r=.002, seg=1)
    p.path('black', [(-.086, -.004, .404), (.086, -.004, .404)], .004, n=8)


@prop('mailbox_twin', '밑에 구멍 둘이 난 붉은 철판 우편함. 폭 0.40 m, 높이 0.25 m, 깊이 0.12 m. 가운데를 네모로 눌렀다. 색을 주면 몸통에 곱한다. 벽면이 y=0, 아래 가운데가 원점')
def _(p, far):
    s = 1 if far else 2; f = -.115; p.mat('box_paint', '#ffffff', .55, .05, tex=paint('#9c4a3c', 4341, 256, streak=.22, dirt=.25, rust=.10, edge=.10, fade=.16)); p.mat('rim', '#b9b2a4', .45, .4); p.mat('black', '#0f0f0f', .9)
    p.rbox('box_paint', -.195, .195, f, 0, 0, .236, r=.006, seg=s)
    with p.at(0, 0, .240, pitch=6): p.rbox('box_paint', -.202, .202, f - .016, .002, -.006, .006, r=.003, seg=1); p.rbox('box_paint', -.202, .202, f - .016, f - .012, -.022, .004, r=.0015, seg=1)
    for x in (-.110, .110):
        p.box('black', x - .044, x + .044, f - .0012, f, .034, .064)
        for a, b, c, d in ((x - .050, x + .050, .064, .069), (x - .050, x + .050, .029, .034), (x - .050, x - .044, .029, .069), (x + .044, x + .050, .029, .069)): p.box('rim', a, b, f - .004, f, c, d)
    im = supersample((300, 90), lambda d, k: (d.rectangle([0, 0, 300 * k, 90 * k], fill='#93473a'), d.text((92 * k, 16 * k), '郵便', font=font(54 * k), fill='#c9a08e')), 2)
    p.mat('word', '#ffffff', .6, tex=im); p.plate('word', 0, f - .0012, .112, .165, .050)
    if far: return
    for a, b, c, d in ((-.092, .092, .166, .170), (-.092, .092, .104, .108), (-.092, -.088, .104, .170), (.088, .092, .104, .170)): p.rbox('box_paint', a, b, f - .003, f + .001, c, d, r=.0012, seg=1)
    with p.at(.158, f, .150, pitch=90): p.lathe('rim', [(.012, 0), (.012, .004), (.009, .006), (.001, .006)], n=18, cap0=False)
    for x in (-.150, .150): p.cyl('rim', x, f - .008, .222, .232, .004, n=8)


@prop('wire_boxes', '크림색 통신 단자함 둘과 늘어진 전선. 폭 0.17 m, 높이 0.55 m. 벽면이 y=0, 아래 상자 아래 가운데가 원점')
def _(p, far):
    s = 1 if far else 3; p.mat('case_paint', '#ffffff', .55, tex=paint('#c4b694', 4351, 256, streak=.14, dirt=.20, edge=.04)); p.mat('pale_paint', '#ffffff', .55, tex=paint('#c3bfae', 4352, 256, streak=.14, dirt=.20, edge=.04)); p.mat('black', '#1f2021', .7); p.mat('blue', '#46708f', .5); p.mat('gap', '#5c574c', .9)
    p.rbox('case_paint', -.070, .090, -.052, 0, .360, .550, r=.010, seg=s); p.box('blue', .010, .072, -.0526, -.0515, .392, .410)
    p.rbox('pale_paint', -.085, .075, -.060, 0, 0, .175, r=.008, seg=s); p.box('gap', -.0852, .0752, -.0604, -.002, .084, .087); p.box('blue', .010, .058, -.0606, -.0595, .112, .122)
    for x0, x1, d in ((-.050, -.040, .050), (.018, .060, .020), (.024, .100, .055)): p.path('black', [(x0, -.026, .362), (x0 - .004, -.020, .290), (x0 + d * .7, -.014, .225), (x1, -.016, .185), (min(x1, .066), -.024, .172)], .0032, n=4 if far else 7, bend=.03)
    p.path('black', [(-.040, -.026, .002), (-.060, -.016, -.060), (-.120, -.008, -.110)], .0032, n=4 if far else 7, bend=.02)
    if far: return
    for x, z in ((-.056, .374), (.076, .374), (-.056, .536), (.076, .536)): screw(p, 'gap', x, -.0524, z, .0035)
    for z in (.02, .145): p.rbox('pale_paint', .073, .080, -.045, -.018, z, z + .016, r=.002, seg=1)
