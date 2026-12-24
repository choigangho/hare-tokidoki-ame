"""상점가 남쪽 뒷골목(N301·N306) 벽에 붙은 것: 계량기, 두꺼비집, 관과 전선 묶음, 넓은 배관 덮개, 번지판.

자리는 두 거리 사진에 함께 보이는 여덟 곳으로 카메라를 풀어 잰 값이다. 이름이 lines 인 것은 벽 한 면에 걸친 관을
통째로 만든 것이라 원점이 벽의 정해진 자리에 있다(각 설명 참고). 벽면이 y=0, 앞은 -y 다.
"""
import math
import numpy as np
from PIL import Image
from street_lib import noise, oval, paint, prop, sticker, supersample
from street_mid import screw
from street_mouth import column, word
from street_rear import X, Y, Z, clamp_pipe
from street_signs import panel, rounded, wear


def joint(p, mat, at, axis, r, L=.05):
    """관 이음 고리. axis 는 'x' 'y' 'z'."""
    turn = dict(z={}, x=dict(roll=90), y=dict(pitch=90))[axis]
    with p.at(*at, **turn): p.lathe(mat, [(r * .98, -L / 2), (r * 1.18, -L / 2 + .003), (r * 1.18, L / 2 - .003), (r * .98, L / 2)], n=18, cap0=False, cap1=False)


def tubes(p):
    p.mat('white', '#ffffff', .5, tex=paint('#86837a', 901, 256, streak=.36, rust=.12, dirt=.50)); p.mat('cream', '#ffffff', .5, tex=paint('#91886f', 902, 256, streak=.36, dirt=.55)); p.mat('grey', '#ffffff', .5, .1, tex=paint('#6d7372', 903, 256, streak=.30, rust=.18, dirt=.4)); p.mat('brown', '#ffffff', .6, tex=paint('#5b4340', 904, 128, streak=.3, dirt=.4))
    p.mat('band', '#ffffff', .6, .1, tex=paint('#77756c', 905, 64, rust=.5)); p.mat('cable', '#17181a', .65); p.mat('strap', '#25272a', .7)


# ---------------------------------------------------------------- 계량기

def smart_art(d, k):
    d.rectangle([0, 0, 260 * k, 420 * k], fill='#a9aaa2')
    for y in (18, 214):
        d.rounded_rectangle([92 * k, y * k, 244 * k, (y + 92) * k], 10 * k, outline='#7c7e78', width=3 * k); d.rectangle([124 * k, (y + 22) * k, 226 * k, (y + 58) * k], fill='#23282a')
        if y < 100: [d.rectangle([(134 + i * 17) * k, (y + 29) * k, (145 + i * 17) * k, (y + 51) * k], fill='#90a096') for i in range(5)]
    for i in range(7): d.rectangle([24 * k, (40 + i * 15) * k, (70 - i % 3 * 9) * k, (45 + i * 15) * k], fill='#6e706b')
    d.rectangle([100 * k, 330 * k, 236 * k, 392 * k], outline='#80827c', width=3 * k); [d.rectangle([112 * k, (342 + i * 14) * k, (220 - i * 18) * k, (348 + i * 14) * k], fill='#73756f') for i in range(3)]
    word(d, k, '検針', 46, 200, 30, '#a5423a', 1)


@prop('mouth_meter_smart', '새 가스 계량기와 아래 조정기 뭉치. 폭 0.36 m, 위 관 끝 0.62 m, 아래 -0.62 m. 벽면이 y=0, 계량기 아래 가운데가 원점')
def _(p, far):
    tubes(p); s = 1 if far else 4; n = 7 if far else 16; p.mat('body', '#ffffff', .42, tex=wear(supersample((260, 420), smart_art, 3), 911, .08, .30)); p.mat('side', '#ffffff', .45, tex=paint('#a4a59c', 912, 256, streak=.30, dirt=.35)); p.mat('valve', '#ffffff', .5, .2, tex=paint('#7c7a70', 913, 128, rust=.35, dirt=.5)); p.mat('dark', '#24282a', .6)
    p.rbox('side', -.125, .125, -.105, -.030, .0, .40, r=.014, seg=s); p.rbox('side', -.030, .128, -.165, -.095, .205, .390, r=.012, seg=s, mats={}); p.rbox('side', -.030, .128, -.172, -.095, .012, .195, r=.012, seg=s)
    p.face('body', (-.118, -.1056, .008), X, Z, .086, .384, uv=[(0, 1), (.35, 1), (.35, 0), (0, 0)]); p.face('body', (-.022, -.1656, .213), X, Z, .142, .169, uv=[(.36, .46), (.94, .46), (.94, .02), (.36, .02)]); p.face('body', (-.022, -.1726, .020), X, Z, .142, .167, uv=[(.36, .96), (.94, .96), (.94, .50), (.36, .50)])
    # 위로 나간 두 관과 가운데로 모이는 이음
    for x in (-.080, .080): p.lathe_at('grey', x, -.068, .395, [(.018, 0), (.030, .004), (.030, .028), (.021, .032), (.021, .055)], n); p.path('grey', [(x, -.068, .43), (x, -.068, .505), (0, -.068, .505), (0, -.068, .53)], .018, n=n, bend=.03)
    p.seg('grey', (0, -.068, .50), (0, -.060, .64), .018, n=n); joint(p, 'grey', (0, -.066, .56), 'z', .018, .045); p.path('grey', [(-.080, -.068, .505), (-.158, -.068, .505), (-.158, -.060, -.42), (.10, -.060, -.42), (.10, -.060, -.30)], .015, n=n, bend=.04)
    for z in (.44, -.02, -.33): joint(p, 'grey', (-.158, -.064, z), 'z', .015, .04)
    # 조정기: 둥근 통 둘과 밸브 뭉치
    for x, z, r in ((.075, -.20, .062), (-.040, -.17, .046)):
        with p.at(x, -.055, z, pitch=90): p.lathe('valve', [(r * .5, -.03), (r, -.012), (r * 1.06, -.004), (r * 1.06, .006), (r, .014), (r * .72, .038), (r * .30, .046), (.012, .060)], n=n + 8)
        if not far:
            for i in range(6): t = i * math.pi / 3; screw(p, 'band', x + r * .92 * math.cos(t), -.062, z + r * .92 * math.sin(t), .006)
    p.rbox('dark', -.085, .015, -.085, -.02, -.285, -.105, r=.008, seg=1); p.seg('valve', (-.09, -.06, -.235), (.15, -.06, -.235), .013, n=n); p.seg('valve', (-.040, -.055, -.13), (-.040, -.055, .005), .012, n=n); p.path('valve', [(.075, -.06, -.26), (.075, -.06, -.34), (.02, -.06, -.36)], .011, n=n)
    for x in (-.075, .135):
        with p.at(x, -.070, -.235, pitch=90): p.lathe('valve', [(.017, 0), (.017, .022), (.008, .026)], n=6)
        p.rbox('band', x - .007, x + .007, -.105, -.096, -.275, -.205, r=.003, seg=1)
    if not far:
        for i, x in enumerate((-.03, .03, .065)): p.path('cable', [(x, -.075, -.28), (x + .012, -.090, -.42), (x - .015, -.080, -.52), (x + .02 * i, -.065, -.62)], .0055, n=7, bend=.05)
        clamp_pipe(p, 'band', -.158, .20, .015, -.064); clamp_pipe(p, 'band', 0, .60, .018, -.061)


def small_meter(p, far, x, y, z, funnel=False):
    """흰 막 계량기 하나. 위 두 관 자리는 x±.045."""
    s = 1 if far else 4; n = 6 if far else 14
    if funnel:
        q = 14 if far else 30; p.loft('case', [oval((x, y, z + h), X, Y, w, d, q, 4.) for w, d, h in ((.028, .028, -.09), (.034, .034, -.05), (.070, .056, .015), (.082, .064, .05), (.084, .066, .165), (.078, .060, .180))])
    else: p.rbox('case', x - .092, x + .092, y - .062, y + .062, z, z + .170, r=.016, seg=s)
    p.rbox('case', x - .060, x + .060, y - .084, y - .055, z + .070, z + .150, r=.008, seg=s); p.box('glass', x - .046, x + .046, y - .0855, y - .0838, z + .092, z + .134, fit=('-y',), skip=('+y',))
    if not far:
        for a in (-1, 1): screw(p, 'band', x + a * .075, y - .062, z + .025, .005)
        p.box('note', x - .030, x + .030, y - .0634, y - .0622, z + .020, z + .056, fit=('-y',))
    for a in (-.045, .045): p.lathe_at('grey', x + a, y, z + .168, [(.014, 0), (.023, .003), (.023, .022), (.016, .026), (.016, .045)], n)


def small_mats(p, seed):
    def dial(d, k): d.rectangle([0, 0, 180 * k, 90 * k], fill='#8b8e88'); d.rectangle([14 * k, 14 * k, 166 * k, 76 * k], fill='#1f2426'); [d.rectangle([(26 + i * 26) * k, 26 * k, (44 + i * 26) * k, 64 * k], fill='#c9c8bc' if i < 4 else '#b5493c') for i in range(5)]
    tubes(p); p.mat('case', '#ffffff', .45, tex=paint('#a6a69c', seed, 256, streak=.28, dirt=.5, rust=.05)); p.mat('glass', '#ffffff', .15, tex=wear(supersample((180, 90), dial, 3), seed + 1, .08, .25)); p.mat('note', '#ffffff', .6, tex=wear(sticker(120, 70, seed), seed + 2, .15, .3))


@prop('mouth_meter_white', '작은 흰 가스 계량기와 밸브, 검은 호스. 폭 0.42 m, 위 0.33 m, 아래 -0.62 m. 벽면이 y=0, 계량기 아래가 원점')
def _(p, far):
    small_mats(p, 921); n = 6 if far else 14; y = -.085; small_meter(p, far, 0, y, 0)
    p.path('white', [(.045, y, .20), (.045, y, .275), (.27, y + .02, .275)], .014, n=n, bend=.03); p.path('grey', [(-.045, y, .20), (-.045, y, .255), (-.045, -.005, .262)], .014, n=n, bend=.02); joint(p, 'white', (.15, y + .01, .275), 'x', .014, .04)
    p.seg('grey', (0, y + .02, .005), (0, y + .02, -.62), .012, n=n); p.rbox('case', -.050, .030, y - .025, y + .035, -.40, -.22, r=.012, seg=1 if far else 3); p.lathe_at('grey', 0, y + .02, -.21, [(.012, 0), (.022, .003), (.022, .024), (.012, .028)], n)
    for z in (-.255, -.36): p.path('grey', [(-.01, y - .02, z), (-.075, y - .02, z)], .010, n=n); joint(p, 'grey', (-.070, y - .02, z), 'x', .012, .02)
    p.path('cable', [(-.07, y - .02, -.36), (-.13, y - .01, -.37), (-.15, y, -.47), (-.10, y - .02, -.60)], .008, n=6, bend=.06)
    if not far: clamp_pipe(p, 'band', 0, -.52, .012, y + .02)


@prop('mouth_switch_boxes', '두꺼비집 둘과 비닐봉지를 씌운 전선 끝. 폭 0.50 m, 높이 0.62 m. 벽면이 y=0, 큰 상자 가운데가 원점')
def _(p, far):
    tubes(p); s = 1 if far else 4; p.mat('khaki', '#ffffff', .5, tex=paint('#696659', 941, 256, streak=.4, rust=.10, dirt=.5)); p.mat('slate', '#ffffff', .5, tex=paint('#59646b', 942, 256, streak=.25, dirt=.4)); p.mat('hole', '#0c0d0e', .3)
    p.rbox('khaki', -.115, .115, -.120, 0, -.110, .080, r=.018, seg=s); p.rbox('khaki', -.125, .125, -.150, 0, .070, .100, r=.012, seg=s); p.box('hole', .010, .100, -.1215, -.119, -.085, .040); p.rbox('khaki', .004, .106, -.126, -.118, -.094, -.082, r=.002, seg=1)
    p.rbox('slate', -.270, -.105, -.100, 0, -.350, -.120, r=.014, seg=s); p.box('khaki', -.13, .11, -.13, -.02, -.128, -.112); None if far else [screw(p, 'band', x, -.100, z, .005) for x, z in ((-.255, -.14), (-.12, -.335))]
    # 봉지: 묶은 목에서 아래로 처진 네모난 비닐, 바랜 푸른 글씨 자국
    def bag(d, k):
        d.rectangle([0, 0, 256 * k, 320 * k], fill='#aeb0ae')
        for i in range(5): y = 70 + i * 44; d.arc([(20 + i * 14) * k, (y - 30) * k, (210 + i * 6) * k, (y + 40) * k], 190 + i * 9, 350 - i * 12, fill='#6d7a95', width=11 * k)
        d.rectangle([0, 262 * k, 256 * k, 300 * k], fill='#a8a08c')
    a = np.asarray(wear(supersample((256, 320), bag, 2), 943, .15, .2), float); rng = np.random.default_rng(944); h = noise(256, 320, 26, rng) + .5 * noise(256, 320, 9, rng); g = np.gradient(h, axis=1) + np.gradient(h, axis=0); a *= (1 + .30 * np.tanh(g / (2 * g.std())))[..., None]; p.mat('bag', '#ffffff', .25, tex=Image.fromarray(a.clip(0, 255).astype(np.uint8)), double=True)
    m, k = (10, 5) if far else (44, 26); R = []; t = np.linspace(0, math.tau, m, endpoint=False); H = np.asarray(Image.fromarray((np.hstack([rng.random((4, 9))] * 2)[:, :10] * 255).astype(np.uint8)).resize((m + 1, k + 1), Image.BICUBIC), float)[:, :m] / 255; H = .8 * H + .2 * np.asarray(Image.fromarray((rng.random((9, 22)) * 255).astype(np.uint8)).resize((m, k + 1), Image.BICUBIC), float) / 255
    for j in range(k + 1): v = j / k; r = np.interp(v, (0, .08, .3, .75, 1), (.022, .030, .070, .098, .086)); R.append(np.array([(.100 + .115 * v + r * (1 + .5 * (H[j, i] - .5)) * math.cos(q), -.110 - .015 * v + r * .55 * (1 + .6 * (H[j, i] - .5)) * math.sin(q), .110 - .34 * v + .10 * v * math.cos(q) * .5) for i, q in enumerate(t)]))
    p.loft('bag', R); p.path('white', [(.165, -.050, .25), (.10, -.050, -.02), (.03, -.055, -.24), (-.06, -.05, -.48)], .021, n=6 if far else 12, bend=.10)
    if not far: [p.path('cable', [(x, -.05, -.12), (x + .02, -.07, -.26), (x - .03, -.05, -.42)], .004, n=5, bend=.05) for x in (-.05, .0, .04)]


@prop('mouth_box_teal', '청록빛 회색 두꺼비집과 고리 진 관. 폭 0.24 m, 높이 0.90 m. 벽면이 y=0, 상자 가운데가 원점')
def _(p, far):
    tubes(p); p.mat('teal', '#ffffff', .5, tex=paint('#3f4c50', 951, 256, streak=.22, dirt=.4, rust=.05)); n = 6 if far else 12; p.rbox('teal', -.090, .090, -.115, 0, -.150, .120, r=.010, seg=1 if far else 3); p.rbox('teal', -.098, .098, -.124, 0, .105, .130, r=.006, seg=2)
    p.path('grey', [(.03, -.05, .125), (.03, -.05, .20), (-.07, -.05, .20), (-.13, -.04, .10), (-.13, -.04, -.10), (-.06, -.045, -.17)], .012, n=n, bend=.06); p.path('cable', [(.03, -.05, -.15), (.03, -.05, -.30), (-.02, -.05, -.42), (.02, -.04, -.50)], .016, n=n, bend=.04); p.path('cable', [(-.03, -.05, -.15), (-.05, -.06, -.36), (.05, -.05, -.42)], .009, n=n, bend=.05)
    if not far: p.rbox('band', .070, .096, -.121, -.110, -.03, .02, r=.003, seg=1); [screw(p, 'band', x, -.115, z, .005) for x in (-.075, .075) for z in (-.135, .09)]


@prop('mouth_meters_dark', '때가 앉은 두꺼비집과 작은 검은 계량기 넷. 폭 0.34 m, 높이 0.66 m. 벽면이 y=0, 아래 가운데가 원점')
def _(p, far):
    tubes(p); s = 1 if far else 4; p.mat('moss', '#ffffff', .6, tex=paint('#4c4b3f', 961, 256, streak=.55, rust=.08, dirt=.6)); p.mat('soot', '#ffffff', .5, tex=paint('#3f3d38', 962, 256, streak=.45, dirt=.5)); p.mat('board', '#ffffff', .8, tex=paint('#2d2525', 963, 128)); p.mat('ring', '#6a685e', .5); p.mat('hole', '#0e0f10', .15)
    p.box('board', -.175, -.140, -.02, 0, .33, .68); p.rbox('moss', -.165, .035, -.140, 0, .345, .640, r=.024, seg=s); p.rbox('moss', -.172, .042, -.150, 0, .600, .628, r=.012, seg=s)
    for x in (-.060, .090):
        for z, d in ((.215, .085), (.045, .115)):
            p.rbox('soot', x - .070, x + .070, -d, 0, z - .045, z + .110, r=.020, seg=s)
            if z < .1: p.box('ring', x - .045, x + .045, -d - .003, -d, z - .025, z + .060); p.box('hole', x - .038, x + .038, -d - .0042, -d - .001, z - .018, z + .053); p.rbox('ring', x - .018, x + .018, -d - .006, -d - .002, z + .000, z + .030, r=.002, seg=1)
    if not far: p.path('white', [(-.12, -.05, .345), (-.125, -.05, .29), (-.16, -.04, .10), (-.15, -.03, -.30)], .010, n=8, bend=.08)


@prop('mouth_meter_doors', '자줏빛 철판 계량기함. 폭 1.02 m, 높이 1.62 m, 두께 0.06 m. 유리창 여섯과 놋쇠 이름표, 위의 얇은 처마. 벽면이 y=0, 아래 가운데가 원점')
def _(p, far):
    a = np.asarray(paint('#2f292d', 971, 512, streak=.16, rust=0, dirt=.35, edge=0, fade=.10), float); rng = np.random.default_rng(972)
    for _ in range(46): x, y, L = rng.integers(20, 480), rng.integers(20, 480), rng.integers(10, 60); a[y:y + 2, x:min(511, x + L)] *= rng.uniform(1.08, 1.25)
    p.mat('iron', '#ffffff', .55, .05, tex=Image.fromarray(a.clip(0, 255).astype(np.uint8))); p.mat('gap', '#120c0e', .9); p.mat('brass', '#ffffff', .4, .2, tex=paint('#8a6d3c', 973, 64, dirt=.3)); p.mat('glass', '#17181c', .08); p.mat('inner', '#ffffff', .5, tex=paint('#4a4b4c', 974, 128, dirt=.3)); p.mat('steel', '#7e7c74', .4, .2); W, H, D = .51, 1.62, .055
    p.box('iron', -W, W, -D, 0, 0, H, fit=('-y', '-x', '+x', '+z'), skip=('+y',)); p.add('iron', [(-W - .03, 0, H + .09), (W + .03, 0, H + .09), (W + .03, -D - .05, H + .02), (-W - .03, -D - .05, H + .02)], [0, 2, 1, 0, 3, 2, 0, 1, 2, 0, 2, 3], [(0, 0), (1, 0), (1, .2), (0, .2)]); p.box('iron', -W - .03, W + .03, -D - .051, -D - .046, H - .002, H + .022)
    f = -D
    for x0, x1, z0, z1 in ((-W + .05, .115, .08, H - .10), (.125, W - .03, .08, H - .10)):      # 문짝 둘
        for a0, a1, b0, b1 in ((x0, x1, z0, z0 + .006), (x0, x1, z1 - .006, z1), (x0, x0 + .006, z0, z1), (x1 - .006, x1, z0, z1)): p.box('gap', a0, a1, f - .0008, f + .001, b0, b1)
        p.rbox('iron', x0 + .010, x1 - .010, f - .007, f, z0 + .010, z1 - .010, r=.004, seg=1)
    f -= .007
    for x in (.215, .395):
        for i, z in enumerate((1.12, .76, .28)):
            p.rbox('iron', x - .072, x + .072, f - .010, f + .001, z - .010, z + .190, r=.005, seg=1); p.box('glass', x - .055, x + .055, f - .0116, f - .009, z + .008, z + .172)
            if i == 2 and not far: p.rbox('inner', x - .040, x + .034, f - .0135, f - .011, z + .060, z + .150, r=.003, seg=1); p.box('steel', x - .020, x + .016, f - .0145, f - .0133, z + .100, z + .130)
            p.box('brass', x - .032, x + .032, f - .0020, f, z + .222, z + .262); None if far else [screw(p, 'steel', x + q, f - .002, z + .242, .0028) for q in (-.026, .026)]
    if not far:
        p.lathe_at('steel', -.36, f, .50, [(.001, 0)], 4); p.rbox('steel', -.395, -.365, f - .016, f, .56, .66, r=.005, seg=2); p.ring('steel', (-.380, f - .020, .545), .012, .003, n=14, m=5)
        for x in (-W + .052, W - .032):
            for z in (.22, .80, 1.36): p.seg('iron', (x, f - .004, z - .035), (x, f - .004, z + .035), .008, n=10)


# ---------------------------------------------------------------- 서쪽 벽의 관과 전선. 사진에서 잰 벽 자리를 그대로 쓴다.

def west(x, h, z=.05): return (x - 9., -z, h)


@prop('mouth_lines_west', '서쪽 자줏빛 벽의 관과 전선 묶음 전부. 길이 9 m. 원점은 벽 좌표 x 9.0, 높이는 길바닥 기준(BASE), 벽면이 y=0')
def _(p, far):
    tubes(p); n = 5 if far else 12; m = 5 if far else 8; w = west
    # 회색 관 다섯 줄 묶음: 군데군데 검은 조임쇠, 관마다 조금씩 처진다.
    rng = np.random.default_rng(981); knots = [3.6, 5.2, 7.25, 8.05, 9.15, 10.0, 11.1, 12.5, 13.6, 14.25]; tied = (8.05, 9.15, 10.0, 11.1, 12.5, 13.6)
    for i in range(6):
        pts = [];
        for a, b in zip(knots, knots[1:]):
            pts.append(w(a, 3.40 + .034 * (i - 2.5) + .006 * (a - 9), .055)); pts.append(w((a + b) / 2, 3.40 + (.034 + .010 * rng.random()) * (i - 2.5) + .006 * (a - 9) - .018 * rng.random(), .055 + .02 * rng.random()))
        pts.append(w(14.25, 3.43 + .034 * (i - 2.5), .055)); p.path('grey' if i % 3 else 'white', pts, (.0145, .012, .0145, .0125, .0145, .010)[i], n=n, bend=.25, steps=4)
    for x in tied: p.rbox('strap', x - 9 - .016, x - 9 + .016, -.080, 0, 3.285 + .006 * (x - 9), 3.505 + .006 * (x - 9), r=.004, seg=1); None if far else p.path('strap', [w(x, 3.50, .06), w(x + .01, 3.55, .07), w(x + .03, 3.57, .05)], .004, n=5)
    # 아래 크림색 관: 왼쪽에서 갈라져 내려오고 오른쪽은 계량기로 꺾인다.
    p.path('cream', [w(7.36, 3.26), w(8.9, 3.255), w(9.94, 3.20), w(9.99, 3.15), w(9.99, 2.50)], .0165, n=n, bend=.09); p.path('cream', [w(7.52, 3.25), w(7.52, 3.05), w(7.36, 2.95), w(7.36, 2.90)], .0165, n=n, bend=.07); joint(p, 'cream', w(7.52, 3.255), 'x', .0165, .09); joint(p, 'grey', w(9.99, 2.49), 'z', .0165, .06)
    # 모서리의 세로관 둘과 갈색 상자, 가로 막대
    p.path('white', [w(7.31, 4.5), w(7.31, 3.45, .09), w(7.42, 3.10), w(7.42, 2.18)], .020, n=n, bend=.12); p.path('grey', [w(7.375, 2.95), w(7.375, 2.18)], .013, n=n); p.rbox('cream', *(7.37 - 9, 7.47 - 9), -.085, 0, 2.80, 2.93, r=.012, seg=2)
    p.path('white', [w(7.44, 2.76, .04), w(7.54, 2.69, .04), w(8.24, 2.655, .04)], .011, n=n, bend=.04); p.path('white', [w(7.40, 1.68), w(7.44, 1.50), w(7.40, 1.0), w(7.40, .62)], .012, n=n, bend=.1)
    # 굵은 흰 세로관, 가는 크림관, 굽은 회색관
    p.seg('white', w(8.31, 5.4), w(8.29, 2.30), .040, n=n + 4); p.path('cream', [w(8.45, 5.4), w(8.45, 3.10), w(8.40, 2.92), w(8.29, 2.74), w(8.29, 2.50)], .012, n=n, bend=.08)
    p.path('grey', [w(7.81, 3.09, .0), w(7.81, 3.09), w(7.81, 2.62), w(7.68, 2.28), w(7.68, 1.58), w(7.76, 1.55), w(7.76, 1.60)], .024, n=n, bend=.06); joint(p, 'grey', w(7.81, 2.72), 'z', .024, .06)
    with p.at(*w(7.62, 3.04, 0), pitch=90): p.lathe('cream', [(.050, 0), (.050, .010), (.040, .022), (.010, .030)], n=n + 10)
    # 배기관: 벽을 뚫고 나와 왼쪽으로 굽어 내려간다. 아래에서 갈라져 두꺼비집 뒤로 오른다.
    p.path('cream', [w(9.40, 2.55, -.01), w(9.36, 2.55, .07), w(8.98, 2.44, .07), w(8.80, 2.20, .07), w(8.76, 1.60, .07), w(8.67, .40, .07), w(8.67, .05, .07)], .029, n=n + 4, bend=.14); joint(p, 'cream', w(8.755, 1.52, .07), 'z', .029, .05); p.path('cream', [w(8.72, .84, .07), w(9.30, .81, .07), w(9.45, .92, .06), w(9.47, 1.20, .05)], .021, n=n, bend=.09)
    with p.at(*w(9.40, 2.55, 0), pitch=90): p.lathe('band', [(.062, 0), (.060, .006), (.038, .010)], n=20, cap0=False)
    # 회색·갈색 세로관
    p.path('white', [w(9.84, 3.34, .04), w(9.80, 2.75, .045), w(9.66, 1.90, .05)], .021, n=n, bend=.2); p.seg('grey', w(10.00, 3.30), w(10.00, 2.42), .015, n=n); p.seg('brown', w(10.36, 5.4, .02), w(10.36, 1.45, .02), .026, n=n); p.seg('grey', w(10.58, 5.4), w(10.58, 1.95), .021, n=n); p.path('white', [w(10.52, 5.4, .07), w(10.52, 3.75, .07), w(10.62, 3.55, .09), w(10.62, 3.44, .09)], .030, n=n, bend=.1)
    # 위층 벽을 도는 꺾인 홈통
    p.path('grey', [w(11.84, 5.4, .06), w(11.84, 4.04, .06), w(13.23, 3.80, .06), w(13.25, 3.24, .06)], .036, n=n + 2, bend=.05); [joint(p, 'grey', w(*q, .06), a, .036, .07) for q, a in (((11.84, 4.25), 'z'), ((13.245, 3.66), 'z'))]; p.path('white', [w(12.45, 3.47, .05), w(13.0, 3.62, .05), w(13.02, 4.30, .05)], .011, n=n, bend=.05); p.rbox('white', 12.95 - 9, 13.09 - 9, -.09, 0, 4.28, 4.52, r=.012, seg=2)
    # 늘어진 검은 전선과 엉킨 뭉치
    p.path('cable', [w(7.3, 3.22, .06), w(7.9, 3.23, .08), w(8.12, 3.28, .10), w(8.9, 2.95, .12), w(9.6, 2.86, .12), w(10.3, 2.98, .10), w(10.9, 3.28, .08)], .0065, n=m, bend=.4); p.path('cable', [w(8.9, 5.2, .05), w(9.6, 4.3, .16), w(10.3, 3.65, .10), w(10.9, 3.50, .07)], .0055, n=m, bend=.6)
    if not far:
        p.path('cable', [w(8.02, 5.3, .05), w(8.00, 3.9, .07), w(8.04, 2.95, .09), w(7.98, 2.62, .09)], .003, n=5, bend=.4); q = []
        for i in range(64): t = i * .62; r = .075 + .055 * math.sin(i * .37); q.append(w(7.99 + r * 1.5 * math.cos(t) + .02 * math.sin(i * .21), 2.50 + r * .62 * math.sin(t) - .0010 * i, .035 + .045 * (.5 + .5 * math.sin(i * .9))))
        p.path('cable', q, .0032, n=5, bend=.05, steps=3); p.path('cable', [q[-1], w(7.86, 2.30, .05), w(7.90, 2.12, .05), w(7.99, 2.20, .04)], .0032, n=5, bend=.08)
        p.path('white', [w(8.36, 2.46, .10), w(8.72, 2.24, .15)], .0045, n=6)
        for x, h, r, z in ((8.31, 4.4, .040, .05), (8.30, 3.05, .040, .05), (7.42, 2.45, .020, .05), (8.45, 3.7, .012, .05), (8.755, 1.95, .029, .07), (8.70, .75, .029, .07), (10.00, 2.95, .015, .05), (10.58, 2.75, .021, .05), (10.58, 4.0, .021, .05), (11.84, 4.8, .036, .06), (9.99, 2.75, .0165, .05)): clamp_pipe(p, 'band', x - 9, h, r, -z)
        for x, h, r in ((7.9, 2.67, .011), (8.65, 3.256, .0165), (9.4, 3.23, .0165)): clamp_pipe(p, 'band', x - 9, h, r, -.045, False)


@prop('mouth_lines_bay', '본통 쪽 덧칸 앞의 굵은 크림색 관과 가는 회색 관. 원점은 덧칸 모서리의 길바닥, 관은 +x 로 2.6 m. 덧칸 앞면이 y=0')
def _(p, far):
    tubes(p); n = 10 if far else 26; r = .043
    p.path('cream', [(.075, -.07, -.05), (.075, -.07, 1.31), (2.24, -.07, 1.285)], r, n=n, bend=.075, steps=9)
    for at, ax in (((.075, -.07, 1.17), 'z'), ((.215, -.07, 1.309), 'x'), ((.98, -.07, 1.30), 'x'), ((1.86, -.07, 1.29), 'x')): joint(p, 'cream', at, ax, r, .085)
    with p.at(2.24, -.07, 1.285, roll=90): p.lathe('cream', [(r * 1.18, -.055), (r * 1.18, 0), (r * 1.05, .010)], n=n, cap0=False)
    p.path('grey', [(2.45, -.045, 1.27), (2.45, -.045, .08), (2.52, -.045, .03), (3.05, -.045, -.01)], .017, n=6 if far else 14, bend=.05); joint(p, 'grey', (2.45, -.045, 1.12), 'z', .017, .05); p.rbox('grey', 2.425, 2.475, -.080, -.015, 1.02, 1.08, r=.008, seg=2); p.lathe_at('grey', 2.45, -.045, 1.26, [(.017, 0), (.024, .003), (.024, .025), (.010, .032)], 14)
    if not far:
        for x in (.45, 1.30, 2.05): clamp_pipe(p, 'band', x, 1.302 - .012 * x, r, -.07, False)
        clamp_pipe(p, 'band', .075, .62, r, -.07); clamp_pipe(p, 'band', 2.45, .55, .017, -.045); p.seg('band', (2.45, -.08, 1.05), (2.45, -.115, 1.05), .006, n=8); p.seg('band', (2.42, -.115, 1.05), (2.48, -.115, 1.05), .005, n=6)
        p.path('cable', [(-.02, .10, 1.62), (.03, -.10, 1.56), (.10, -.18, 1.38), (.06, -.17, 1.18), (-.10, -.10, 1.10)], .010, n=8, bend=.14)


@prop('mouth_lines_south', '온수기가 걸린 덧칸 앞의 막대와 급수관, 굵은 크림색 관. 원점은 덧칸 북쪽 모서리의 길바닥, 관은 -x 로 간다. 덧칸 앞면이 y=0')
def _(p, far):
    tubes(p); n = 6 if far else 14; N = 10 if far else 26
    p.seg('white', (-1.05, -.035, 1.90), (-.29, -.035, 1.895), .013, n=n); p.path('white', [(-.29, -.032, 1.80), (-.03, -.034, 1.785), (.06, .02, 1.785)], .013, n=n, bend=.05); joint(p, 'white', (-.24, -.032, 1.798), 'x', .013, .04)
    p.path('cream', [(-.60, -.14, 1.19), (-.52, -.05, 1.180), (-.10, -.05, 1.135), (.03, -.05, 1.16), (.045, .02, 1.32), (.045, .10, 1.78)], .020, n=n, bend=.10); joint(p, 'grey', (-.56, -.10, 1.185), 'x', .020, .05)
    p.path('cream', [(-.36, -.060, 1.025), (-.01, -.060, 1.075), (.025, -.060, 1.02), (.025, -.060, -.05)], .037, n=N, bend=.07, steps=9)
    with p.at(-.36, -.060, 1.025, roll=-82): p.lathe('cream', [(.044, -.06), (.044, 0), (.038, .010)], n=N, cap0=False)
    joint(p, 'cream', (.025, -.060, .93), 'z', .037, .070); joint(p, 'cream', (-.11, -.060, 1.061), 'x', .037, .06)
    p.path('grey', [(-1.10, -.03, 2.96), (-1.10, -.03, 1.98)], .010, n=n); p.rbox('cream', -1.14, -1.02, -.10, 0, 1.955, 2.09, r=.016, seg=1 if far else 3)
    if not far:
        for x, z in ((-.45, 1.173), (-.16, 1.141)): clamp_pipe(p, 'band', x, z, .020, -.05, False)
        clamp_pipe(p, 'band', -.27, 1.038, .037, -.060, False); clamp_pipe(p, 'band', .025, .50, .037, -.060); clamp_pipe(p, 'band', -.80, 1.898, .013, -.035, False)


@prop('mouth_flue_silver', '가게 위층의 주름진 은빛 배기 굴뚝. 길이 2.5 m, 지름 0.24 m. 벽면이 y=0, 왼쪽 끝이 원점이고 오른쪽 끝은 열려 있다')
def _(p, far):
    p.mat('tin', '#ffffff', .32, .45, tex=paint('#8f918d', 991, 256, streak=.35, rust=.06, dirt=.4)); p.mat('soot', '#1a1a1a', .95); p.mat('iron', '#5c5850', .6, .2); n = 14 if far else 36; q = [(.112, 0)]; z = .01
    while z < 2.45: q += [(.113, z), (.120, z + .012), (.113, z + .024)] if not far else [(.117, z)]; z += .030 if not far else .4
    with p.at(0, -.20, 0, roll=88): p.lathe('tin', q + [(.116, 2.46), (.126, 2.47), (.126, 2.52), (.118, 2.525)], n=n, cap0=False, cap1=False); p.lathe('soot', [(.110, 2.40), (.110, 2.52)][::-1], n=n, cap0=False, cap1=True)
    p.path('tin', [(.02, -.20, 0), (-.08, -.19, -.02), (-.10, .02, -.02)], .112, n=n, bend=.16, steps=10)
    for x in (.45, 1.95): p.ring('iron', (x, -.20, .034 * x), .124, .006, axis='x', n=n, m=5); p.path('iron', [(x, -.20, .034 * x - .13), (x, -.02, -.26 + .034 * x), (x, 0, -.26 + .034 * x)], .008, n=6); p.seg('iron', (x, -.08, .034 * x), (x, 0, .034 * x), .008, n=6)


# ---------------------------------------------------------------- 동쪽 벽

@prop('mouth_duct_slim', '에어컨 배관을 덮은 흰 덮개. 폭 0.14 m, 높이 2.45 m. 아래에서 옆으로 꺾여 0.62 m 가고 주름관으로 끝난다. 벽면이 y=0, 땅이 원점')
def _(p, far):
    s = 1 if far else 4; r = .022; d = .105; v = .070
    a = np.asarray(paint('#a3a29a', 1001, 512, streak=.22, dirt=.10, fade=.08), float); p.mat('duct', '#ffffff', .42, tex=Image.fromarray(a.astype(np.uint8))); rng = np.random.default_rng(1002); y = np.linspace(0, 1, 256)[:, None]; m = (np.clip(.9 * y ** 1.5 + .35 * noise(256, 256, 60, rng) - .15, 0, 1) * .75)[..., None]; b = np.asarray(paint('#9f9a8c', 1003, 256, streak=.3), float); b = b * (1 - m) + np.array([140, 104, 62]) * m; p.mat('stain', '#ffffff', .5, tex=Image.fromarray(b.clip(0, 255).astype(np.uint8))); p.mat('hose', '#ffffff', .5, tex=paint('#9a968a', 1004, 128, streak=.3, dirt=.4)); p.mat('screw', '#77746a', .4, .2)
    p.rbox('duct', -v, v, -d, 0, .92, 2.36, r=r, seg=s); p.rbox('duct', -v - .010, v + .010, -d - .010, 0, 2.30, 2.49, r=.050, seg=s + 1); p.rbox('duct', -v - .010, v + .010, -d - .010, 0, 2.25, 2.33, r=.014, seg=s)
    p.rbox('stain', -v - .012, v + .040, -d - .012, 0, .690, .885, r=.050, seg=s + 1); p.rbox('duct', -v - .009, v + .009, -d - .009, 0, .855, .935, r=.012, seg=s)
    with p.at(0, 0, .775, roll=-5): p.rbox('stain', .08, .36, -d, 0, -.066, .066, r=r, seg=s); p.rbox('stain', .33, .52, -d - .008, 0, -.074, .074, r=r, seg=s); p.rbox('duct', .48, .68, -d - .012, 0, -.105, .080, r=.050, seg=s + 1)
    q = [(.60, -.055, .74), (.605, -.058, .60), (.57, -.09, .42), (.50, -.12, .30)]; p.path('hose', q, .036, n=8 if far else 18, bend=.12, steps=8)
    if not far:
        for t in np.linspace(.04, .96, 26): j = min(2, int(t * 3)); u = t * 3 - j; c = np.array(q[j]) * (1 - u) + np.array(q[j + 1]) * u; p.ring('hose', c, .0355, .0028, axis='z', n=16, m=4)
        for x, z in ((0, 2.40), (0, .895), (.05, .78), (.575, .74)): screw(p, 'screw', x, -d - .0125, z, .007)
        p.box('stain', v + .0002, v + .0012, -.055, -.050, .94, 2.28); p.box('stain', -v - .0012, -v - .0002, -.055, -.050, .94, 2.28)


@prop('mouth_boxes_east', '셔터 옆 기둥벽의 계량기와 단자함, 여러 줄 관. 폭 0.62 m, 높이 3.0 m. 벽면이 y=0, 땅이 원점')
def _(p, far):
    small_mats(p, 1011); s = 1 if far else 4; n = 6 if far else 14; p.mat('khaki', '#ffffff', .45, tex=paint('#6f6f5e', 1012, 256, streak=.45, dirt=.5)); p.mat('grey_box', '#ffffff', .5, tex=paint('#7b7f80', 1013, 256, streak=.25, dirt=.4)); p.mat('blue_box', '#ffffff', .5, tex=paint('#5a6970', 1014, 256, streak=.30, dirt=.45, rust=.05)); p.mat('pane', '#1b2022', .08); p.mat('wood', '#ffffff', .8, tex=paint('#5a564c', 1015, 128))
    # 투명 덮개가 볼록한 옛 전기 계량기
    p.box('wood', -.30, -.02, -.022, 0, 1.94, 2.36); p.rbox('khaki', -.275, -.045, -.165, -.02, 1.96, 2.31, r=.040, seg=s + 1); p.rbox('khaki', -.285, -.035, -.080, -.02, 2.26, 2.34, r=.014, seg=s); p.box('pane', -.2762, -.274, -.135, -.045, 2.05, 2.25); p.rbox('khaki', -.215, -.105, -.172, -.160, 2.02, 2.06, r=.004, seg=1)
    p.rbox('grey_box', -.040, .150, -.125, 0, 1.885, 2.055, r=.008, seg=s); p.rbox('blue_box', -.250, -.035, -.170, 0, .98, 1.44, r=.010, seg=s); p.rbox('blue_box', -.258, -.027, -.182, 0, 1.425, 1.450, r=.006, seg=2)
    # 위에서 내려온 관: 하나는 고리처럼 돌아 상자로, 하나는 곧장
    p.path('white', [(-.42, -.03, 2.66), (.02, -.035, 3.02), (.06, -.035, 3.0), (.06, -.04, 2.50), (.02, -.05, 2.42), (-.07, -.05, 2.42), (-.12, -.06, 2.46)], .021, n=n, bend=.07); p.seg('white', (.005, -.035, 2.98), (.005, -.035, 2.04), .017, n=n); p.path('cream', [(.03, -.04, 2.36), (.13, -.04, 2.35), (.20, -.04, 2.18), (.205, -.04, 1.20), (.235, -.03, 1.10), (.235, -.03, .05)], .014, n=n, bend=.06)
    for x, q in ((.045, .020), (.095, .024)): p.seg('grey', (x, -.045, 1.90), (x, -.045, .06), q, n=n)
    p.path('grey', [(-.10, -.08, .985), (-.10, -.08, .90), (.045, -.05, .87)], .018, n=n, bend=.05); p.ring('white', (-.09, -.055, 2.80), .075, .012, n=16 if far else 40, m=6); p.ring('white', (-.08, -.075, 2.77), .070, .011, n=16 if far else 40, m=6)
    p.path('cable', [(-.27, -.12, 1.98), (-.33, -.10, 1.80), (-.30, -.10, 1.52), (-.22, -.11, 1.50)], .008, n=6, bend=.08); p.path('cable', [(-.24, -.10, 1.97), (-.29, -.13, 1.70), (-.20, -.11, 1.62), (-.14, -.09, 1.96)], .006, n=6, bend=.10)
    if not far:
        for x, z, r, y in ((.095, 1.62, .024, -.045), (.095, .74, .024, -.045), (.045, .55, .020, -.045), (.205, 1.70, .014, -.04), (.005, 2.62, .017, -.035), (.06, 2.86, .021, -.035)): clamp_pipe(p, 'band', x, z, r, y)
        for x, z in ((-.03, 1.90), (.14, 2.04), (-.235, 1.0), (-.05, 1.0)): screw(p, 'band', x, -.125 if z > 1.5 else -.170, z, .005)
        p.rbox('band', -.060, -.045, -.186, -.168, 1.17, 1.23, r=.003, seg=1)


@prop('mouth_lines_east', '골함석 벽의 관들: 흰 세로관, 벽을 가로지르는 막대, 아래로 도는 가는 관. 원점은 벽 좌표 x 6.0 의 길바닥, 벽면이 y=0')
def _(p, far):
    tubes(p); n = 6 if far else 14; w = lambda x, h, z=.035: (x - 6., -z, h)
    p.seg('white', w(4.80, 3.38), w(4.80, .30), .031, n=n + 4); p.lathe_at('white', *w(4.80, 3.30), [(.031, 0), (.038, .004), (.038, .13), (.030, .15)], n + 4); p.path('white', [w(4.80, .32), w(4.80, .20), w(4.92, .12), w(5.6, .10)], .031, n=n + 4, bend=.08)
    p.path('grey', [w(4.45, 2.72, .06), w(4.62, 2.86, .06), w(6.55, 2.99, .06), w(9.0, 2.99, .06), w(9.9, 2.98, .06)], .015, n=n, bend=.3); joint(p, 'grey', w(6.2, 2.965, .06), 'x', .015, .30); joint(p, 'grey', w(5.55, 2.923, .06), 'x', .015, .16)
    p.path('grey', [w(8.90, 5.2), w(8.90, 4.30), w(8.96, 4.20), w(8.96, 3.95), w(8.90, 3.85), w(8.90, .30), w(8.82, .20), w(7.4, .13), w(5.7, .04)], .024, n=n, bend=.07); p.rbox('grey', 2.945, 3.065, -.085, 0, 3.06, 3.22, r=.012, seg=2); p.path('grey', [w(9.02, 3.12), w(9.9, 3.08)], .012, n=n); p.path('grey', [w(8.93, 1.72), w(9.9, 1.70)], .014, n=n)
    p.path('cable', [w(5.8, 5.0, .04), w(7.4, 3.98, .10), w(8.6, 3.62, .10), w(9.9, 3.60, .05)], .006, n=6, bend=.7); p.path('cable', [w(6.1, 5.0, .04), w(7.6, 4.02, .12), w(8.85, 3.70, .05)], .005, n=6, bend=.7)
    if not far:
        for x, h, r, z in ((4.80, 2.32, .031, .035), (4.80, 1.28, .031, .035), (4.80, 2.98, .031, .035), (8.90, 2.45, .024, .035), (8.90, 1.35, .024, .035), (8.90, .62, .024, .035)): clamp_pipe(p, 'band', x - 6, h, r, -z)
        for x in (6.6, 7.35, 8.05, 8.6): clamp_pipe(p, 'band', x - 6, .04 + .09 * (x - 5.7) / 1.7 if x < 7.4 else .13 + .07 * (x - 7.4) / 1.42, .024, -.035, False)


@prop('mouth_town_plate', '전봇대나 벽에 붙이는 초록 번지판 「坂下一丁目 11」. 0.115×0.66 m. 벽면이 y=0, 가운데가 원점. 동네 이름은 지어냈다')
def _(p, far):
    def art(d, k): d.rectangle([0, 0, 115 * k, 660 * k], fill='#1f4a3a'); column(d, k, '坂下一丁目', 57, 74, 72, '#c9d2c8', 1, step=1.12); word(d, k, '11', 57, 560, 84, '#c9d2c8', 2)
    p.mat('art', '#ffffff', .4, tex=wear(supersample((115, 660), art, 3), 1021, .10, .30, .25)); p.mat('back', '#ffffff', .6, .1, tex=paint('#1c3a2e', 1022, 64, rust=.4)); p.mat('nail', '#7d7a70', .4, .2)
    panel(p, far, rounded([(-.0575, -.33), (.0575, -.33), (.0575, .33), (-.0575, .33)], .010, 2 if far else 5), -.012, .003, 'art', 'back')
    if not far: [screw(p, 'nail', 0, -.012, z, .005) for z in (-.312, .312)]


@prop('mouth_wall_bits', '회벽의 녹슨 꺾쇠와 둥근 흰 뚜껑. 폭 0.42 m. 벽면이 y=0, 뚜껑 가운데가 원점, 꺾쇠는 +x 아래')
def _(p, far):
    p.mat('white', '#ffffff', .5, tex=paint('#a5a49a', 1031, 128, streak=.3, dirt=.3)); p.mat('rust', '#ffffff', .85, tex=paint('#4a3c34', 1032, 128, rust=.8))
    with p.at(0, 0, 0, pitch=90): p.lathe('white', [(.062, 0), (.062, .012), (.054, .018), (.010, .022)], n=14 if far else 32)
    p.path('rust', [(-.01, 0, .10), (-.01, -.030, .10), (.0, -.034, .065)], .004, n=6); p.path('rust', [(.02, 0, .115), (.02, -.026, .115), (.018, -.030, .085)], .004, n=6)
    p.rbox('rust', .24, .38, -.055, 0, -.525, -.487, r=.005, seg=1); p.rbox('rust', .24, .262, -.060, 0, -.550, -.470, r=.004, seg=1)


@prop('mouth_alarm_small', '회벽 위의 누런 초인종 상자. 0.10×0.17 m. 벽면이 y=0, 가운데가 원점')
def _(p, far):
    p.mat('case', '#ffffff', .5, tex=paint('#857a62', 1041, 128, streak=.45, dirt=.5)); p.mat('dark', '#2e2a24', .8); p.rbox('case', -.050, .050, -.020, 0, -.085, .085, r=.010, seg=2); p.rbox('case', -.044, .044, -.060, -.015, -.005, .070, r=.012, seg=1 if far else 4); p.rbox('dark', -.030, .030, -.028, -.018, -.066, -.022, r=.006, seg=2)
