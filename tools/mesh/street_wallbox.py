"""벽에 달린 작은 물건. 가스 계량기, 전기 계량기와 계량기함, 우편함, 인터넷 단자함.

상점가 뒷골목(N310·N352), 참배길 집(N127·N137), 역 앞길과 서쪽 큰길(N318·N338·N362·N365) 거리 사진에서 읽은 짜임을 따른다. 글은 지어냈다.
모두 벽면이 y=0, 앞이 -y, 몸통 아래 가운데가 원점이다.
"""
import math
import numpy as np
from PIL import Image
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


@prop('meter_slim', '세로로 긴 전기 계량기. 폭 0.25 m, 높이 0.46 m, 깊이 0.15 m. 위쪽에 검은 창, 아래에 봉인 나사와 늘어진 전선. 색을 주면 몸통에 곱한다. 벽면이 y=0, 아래 가운데가 원점')
def _(p, far):
    n = 2 if far else 6; f = -.148
    p.mat('case_paint', '#ffffff', .45, tex=paint('#d2cfc6', 4361, 256, streak=.16, dirt=.24, edge=.05, fade=.12)); p.mat('gap', '#3a3b39', .8); p.mat('black', '#17191a', .75); p.mat('zinc', '#8f9395', .45, .6)
    def dial(d, k):
        d.rectangle([0, 0, 110 * k, 220 * k], fill='#262b2c'); d.rectangle([16 * k, 22 * k, 94 * k, 92 * k], fill='#6d736f'); d.rectangle([24 * k, 36 * k, 86 * k, 58 * k], fill='#14181a')
        for i, t in enumerate('4172'): d.text(((29 + 14 * i) * k, 36 * k), t, font=font(18 * k), fill='#b9beb8')
        d.rectangle([24 * k, 74 * k, 86 * k, 78 * k], fill='#9da29c'); d.rectangle([48 * k, 72 * k, 54 * k, 80 * k], fill='#8d2a22')
        d.rectangle([20 * k, 170 * k, 90 * k, 202 * k], fill='#c9ccc6')
        for i in range(3): d.line([(26 * k, (178 + 8 * i) * k), (82 * k, (178 + 8 * i) * k)], fill='#7d827d', width=k)
    p.mat('dial', '#ffffff', .14, tex=supersample((110, 220), dial, 2))
    p.rbox('case_paint', -.112, .112, -.018, 0, .012, .448, r=.010, seg=1)
    # 아래 단자 덮개는 몸통보다 조금 얕고 귀를 크게 둥글린다
    slab(p, 'case_paint', rounded(-.122, .122, .0, .150, (.046, .046, .006, .006), n), f + .010, -.014, .014, far)
    slab(p, 'case_paint', rounded(-.125, .125, .146, .460, (.008, .008, .036, .036), n), f, -.014, .018, far)
    p.plate('dial', .010, f - .0014, .206, .106, .206)
    if far: return
    p.rbox('gap', -.119, .119, f + .013, -.016, .144, .149, r=.001, seg=1)
    for a, b, c, d in ((-.049, -.043, .200, .418), (.063, .069, .200, .418), (-.049, .069, .412, .418), (-.049, .069, .200, .206)): p.rbox('case_paint', a, b, f - .006, f + .002, c, d, r=.0018, seg=1)
    for x in (-.070, .070): screw(p, 'zinc', x, f + .0094, .062, .006)
    p.cyl('zinc', 0, f + .004, .020, .036, .006, n=8)
    for x, q in ((-.030, 0), (-.010, .012), (.012, .004), (.034, .016)): p.path('black', [(x, -.080, .012), (x, -.082, -.034 - q), (x - .010, -.050, -.058 - q), (x - .020, -.014, -.036), (x - .020, .004, -.026)], .0055, n=7, bend=.018)


@prop('cover_box', '벽에 붙은 네모 철판 함. 폭 0.26 m, 높이 0.47 m, 깊이 0.15 m. 앞 덮개가 몸통을 감싸고 왼쪽에 경첩이 있다. 색을 주면 몸통에 곱한다. 벽면이 y=0, 아래 가운데가 원점')
def _(p, far):
    p.mat('case_paint', '#ffffff', .5, tex=paint('#cdc8ba', 4371, 256, streak=.24, dirt=.28, edge=.12, rust=.05, fade=.12)); p.mat('gap', '#4a463c', .9); p.mat('zinc', '#8f9395', .45, .6)
    p.rbox('case_paint', -.122, .122, -.100, 0, .006, .464, r=.004, seg=1); p.box('gap', -.120, .120, -.104, -.098, .010, .460)
    p.rbox('case_paint', -.130, .130, -.150, -.104, 0, .470, r=.007, seg=1 if far else 3)
    if far: return
    p.rbox('case_paint', -.134, .134, -.156, .0, .466, .474, r=.002, seg=1)
    for z in (.080, .390): p.cyl('case_paint', -.133, -.104, z - .028, z + .028, .007, n=10)
    with p.at(.104, -.150, .235, pitch=90): p.lathe('zinc', [(.012, 0), (.012, .003), (.009, .005), (.001, .005)], n=18, cap0=False)
    p.box('gap', .1025, .1055, -.1562, -.1548, .229, .241)


def cabinet(p, far, W, H, D, cols, rows, side, seed):
    """유리창이 달린 철판 계량기함. side 는 오른쪽에 위아래로 나뉜 작은 문의 폭이다."""
    p.mat('case_paint', '#ffffff', .5, tex=paint('#d6d6d1', seed, 512, streak=.20, dirt=.24, edge=.05, rust=.05, fade=.10)); p.mat('gap', '#5c5d59', .9); p.mat('black', '#17191a', .8); p.mat('zinc', '#8f9395', .45, .6)
    def dial(d, k):
        d.rectangle([0, 0, 100 * k, 140 * k], fill='#23282a'); d.rounded_rectangle([18 * k, 20 * k, 82 * k, 122 * k], 10 * k, fill='#4b514f'); d.rectangle([26 * k, 38 * k, 74 * k, 58 * k], fill='#121617'); d.rectangle([26 * k, 78 * k, 74 * k, 82 * k], fill='#8b908b')
        for i, t in enumerate('508'): d.text(((32 + 13 * i) * k, 38 * k), t, font=font(17 * k), fill='#a9aea8')
    p.mat('dial', '#ffffff', .12, tex=supersample((100, 140), dial, 2))
    h = W / 2; f = -D; p.rbox('case_paint', -h, h, f + .012, 0, 0, H, r=.004, seg=1)
    # 앞으로 조금 기운 지붕 판
    with p.at(0, 0, H + .006, pitch=3): p.rbox('case_paint', -h - .018, h + .018, f - .030, .0, -.006, .008, r=.003, seg=1)
    x1 = h - side; doors = [(-h + .010, x1 - .005, .012, H - .012)] + ([(x1 + .003, h - .010, .012, H * .47), (x1 + .003, h - .010, H * .47 + .008, H - .012)] if side else [])
    p.box('gap', -h + .006, h - .006, f + .010, f + .014, .008, H - .008)
    for a, b, c, d in doors: p.rbox('case_paint', a, b, f, f + .010, c, d, r=.003, seg=1)
    a, b, c, d = doors[0]; w = (b - a) / cols; e = (d - c - (0 if rows > 1 else (d - c) * .62)) / rows; z0 = d - e * rows
    for i in range(cols):
        for j in range(rows):
            x, z = a + w * (i + .5), z0 + e * (j + .5); u, v = w * .30, min(e * .33, w * .44)
            p.plate('dial', x, f - .0012, z - v, u * 2, v * 2)
            if not far:
                for q in ((x - u - .010, x - u, z - v - .010, z + v + .010), (x + u, x + u + .010, z - v - .010, z + v + .010), (x - u, x + u, z + v, z + v + .010), (x - u, x + u, z - v - .010, z - v)): p.rbox('black', q[0], q[1], f - .005, f + .001, q[2], q[3], r=.0015, seg=1)
    if far: return
    for a, b, c, d in doors:
        with p.at(b - .022, f, (c + d) / 2, pitch=90): p.lathe('zinc', [(.011, 0), (.011, .003), (.008, .005), (.001, .005)], n=16, cap0=False)
        for z in (c + .06, d - .06): p.cyl('case_paint', a + .001, f + .002, z - .022, z + .022, .005, n=8)


@prop('meter_four', '흰 철판 전기 계량기함. 폭 0.76 m, 높이 0.72 m, 깊이 0.22 m. 왼쪽 문에 유리창 넷, 오른쪽에 작은 문 둘, 위에 얇은 지붕. 벽면이 y=0, 아래 가운데가 원점. 관은 놓는 쪽에서 단다')
def _(p, far): cabinet(p, far, .76, .72, .22, 2, 2, .27, 4381)


@prop('meter_two', '좁고 긴 흰 철판 전기 계량기함. 폭 0.36 m, 높이 0.86 m, 깊이 0.24 m. 위쪽에 나란한 유리창 둘. 벽면이 y=0, 아래 가운데가 원점. 관은 놓는 쪽에서 단다')
def _(p, far): cabinet(p, far, .36, .86, .24, 2, 1, 0, 4382)


@prop('mailbox_redcap', '검은 통에 빨간 뚜껑이 달린 좁은 우편함. 폭 0.23 m, 높이 0.36 m, 깊이 0.14 m. 뚜껑 앞에 흰 이름표. 벽면이 y=0, 아래 가운데가 원점')
def _(p, far):
    s = 1 if far else 3; p.mat('tub', '#ffffff', .5, tex=paint('#3a3130', 4391, 256, streak=.18, dirt=.25, edge=.08, fade=.10)); p.mat('lid', '#ffffff', .45, tex=paint('#b22a20', 4392, 256, streak=.14, dirt=.16, edge=.06, fade=.14)); p.mat('black', '#121314', .9); p.mat('slip', '#d9d6cd', .7); p.mat('zinc', '#8f9395', .45, .6)
    p.rbox('tub', -.108, .108, -.126, 0, 0, .250, r=.008, seg=s); p.box('black', -.100, .100, -.120, -.006, .250, .262)
    # 앞이 낮은 뚜껑을 옆에서 본 윤곽으로 민다
    side = [(0, .362), (-.070, .352), (-.112, .334), (-.140, .300), (-.140, .206), (-.128, .206), (-.128, .262), (0, .262)]
    V = [(x, y, z) for x in (-.115, .115) for y, z in side]; n = len(side); F = []
    for i in range(n): j = (i + 1) % n; F += [i, j, n + j, i, n + j, n + i]
    for a, b, c in ((0, 1, 7), (1, 2, 7), (2, 6, 7), (2, 3, 6), (3, 5, 6), (3, 4, 5)): F += [a, c, b, n + a, n + b, n + c]
    p.add('lid', V, F, [(.5 + v[0] * 3 + v[1], .1 + v[2] * 2) for v in V])
    p.plate('slip', 0, -.1412, .222, .150, .054)
    if far: return
    p.path('black', [(-.112, -.004, .366), (.112, -.004, .366)], .004, n=8)
    with p.at(0, -.126, .100, pitch=90): p.lathe('zinc', [(.012, 0), (.012, .004), (.009, .006), (.001, .006)], n=18, cap0=False)
    for x in (-.080, .080): p.cyl('black', x, -.118, -.004, .002, .005, n=8)


@prop('path_cabinet', '비탈길 계단 어귀의 철제 전기함. 폭 0.36 m, 깊이 0.44 m, 높이 0.80 m. 윗면 왼쪽이 비스듬히 꺾이고 그 자리에 푸른 덮개 판이 있다. 분홍빛이 바랜 흰 칠, 콘크리트 받침. 바닥 가운데가 원점, 앞이 -y')
def _(p, far):
    W, D, H = .170, .210, .800; prof = [(-W, 0), (W, 0), (W, H), (.030, H), (-W, .560)]
    def coat():
        # 위는 물때로 잿빛이 돌고 아래로 갈수록 분홍빛이 남는다
        im = paint('#c6bdbb', 4401, 256, streak=.30, dirt=.55, edge=.10, fade=.18).convert('RGB'); a = np.asarray(im).astype(float); t = np.linspace(0, 1, a.shape[0])[:, None, None]
        a *= np.array([.88, .93, .94]) * (1 - t) + np.array([1.04, .95, .97]) * t; return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    p.mat('coat', '#ffffff', .6, tex=coat()); p.mat('cap', '#ffffff', .5, tex=paint('#a3aca4', 4402, 256, streak=.10, dirt=.30, edge=.10)); p.mat('panel', '#6f8f95', .18); p.mat('rim', '#aeb8b4', .45, .3); p.mat('gap', '#5b5659', .9); p.mat('base', '#ffffff', .95, tex=paint('#7d7a70', 4403, 128, streak=.10, dirt=.45, edge=.05)); p.mat('zinc', '#8f9395', .45, .6)
    p.rbox('base', -W - .040, W + .040, -D - .040, D + .040, -.220, .040, r=.012, seg=1)
    with p.at(0, 0, .040): slab(p, 'coat', prof[:2] + [(W, H - .040), (.030, H - .040), (-W, .520)], -D, D, .012, far)
    # 꺾인 윗면을 덮는 잿빛 뚜껑과 비스듬한 푸른 판
    p.rbox('cap', .022, W + .006, -D - .006, D + .006, H - .002, H + .012, r=.004, seg=1)
    dx, dz = .030 + W, .240; L = math.hypot(dx, dz)
    c, s = dx / L, dz / L; nx, nz = -s, c; P = lambda u, h, y: (-W + c * u + nx * h, y, .560 + s * u + nz * h)
    def bar(mat, u0, u1, y0, y1, h0, h1):
        V = [P(u, h, y) for u in (u0, u1) for y in (y0, y1) for h in (h0, h1)]; p.add(mat, V, [0, 1, 3, 0, 3, 2, 4, 6, 7, 4, 7, 5, 0, 4, 5, 0, 5, 1, 2, 3, 7, 2, 7, 6, 1, 5, 7, 1, 7, 3, 0, 2, 6, 0, 6, 4], [(.5 + v[0], v[1] + v[2]) for v in V])
    bar('panel', .012, L - .012, -D + .014, D - .014, .000, .006)
    for q in ((0, .016, -D - .004, D + .004), (L - .016, L, -D - .004, D + .004), (0, L, -D - .004, -D + .016), (0, L, D - .016, D + .004)): bar('rim', *q, 0, .012)
    # 앞판 아래쪽의 통풍 살과 문 이음매
    for i in range(4): p.box('gap', .030, .125, -D - .0012, -D + .001, .130 + .024 * i, .142 + .024 * i)
    if far: return
    p.box('gap', -W + .012, W - .012, -D - .0008, -D + .001, .540, .5425)
    for i in range(4): p.rbox('coat', .026, .129, -D - .006, -D + .001, .141 + .024 * i, .146 + .024 * i, r=.002, seg=1)
    with p.at(W - .030, -D, .480, pitch=90): p.lathe('zinc', [(.012, 0), (.012, .003), (.009, .005), (.001, .005)], n=16, cap0=False)
    for x in (-W + .018, W - .018): screw(p, 'zinc', x, -D - .0004, .070, .005)
