"""학교 밑 타일 길의 소품. 낡은 인입 상자, 벽의 검은 통, 홈통, 알림판, 형광등, 석축 관과 물구멍, 자전거 셋, 공기 펌프,
손잡이, 격자 뚜껑, 전선관, 종이 안내, 종려나무, 초록 철망이다.

형태는 거리 사진 N154·N136·N129·N116을 보고 잡았고 치수는 눈높이로 어림했다. 알림판과 종이의 글은 지어냈다.
벽에 붙는 것은 y=0 이 벽면이고 앞은 -y 다.
"""
import math
import numpy as np
from PIL import Image, ImageDraw
from street_lib import paint, prop, oval, noise, supersample, PROPS
from street_signs import wear, letters
from street_school import bolt, wood, X, Y, Z
from street_plants import Plant


def droop(a, b, sag, k):
    """두 점 사이에 늘어진 선."""
    a, b = np.asarray(a, float), np.asarray(b, float); t = np.linspace(0, 1, k)[:, None]
    return list(a + (b - a) * t - np.array([0, 0, 4 * sag]) * t * (1 - t))


# ---------------------------------------------------------------- 집 벽
@prop('school_bell_boxes', '처마 밑의 낡은 전기 인입 상자. 나무 판 위의 통 셋과 얽힌 전선, 아래로 내려가는 관. 폭 0.5 m. z 의 0 은 판 가운데')
def _(p, far):
    s = 1 if far else 3; m = 5 if far else 10; k = 5 if far else 14; rng = np.random.default_rng(601)
    p.mat('plank', '#ffffff', .85, tex=wood('#8a6238', 602, 128, 256, grey=.25)); p.mat('tan', '#ffffff', .55, tex=paint('#a98a5e', 603, 128, streak=.35, dirt=.4)); p.mat('cream', '#ffffff', .5, tex=paint('#b5ac8c', 604, 128, streak=.35, dirt=.45, rust=.12)); p.mat('black', '#1c1d1e', .55); p.mat('zinc', '#ffffff', .5, .35, tex=paint('#858b8a', 605, 128, rust=.3)); p.mat('china', '#cfcabb', .25)
    p.rbox('plank', -.235, .02, -.030, 0, -.21, .20, r=.004, seg=1); p.rbox('plank', -.250, -.205, -.115, -.028, -.20, .19, r=.004, seg=1)
    def can(mat, x, y, z, w, d, h, lean):
        """위가 둥글고 아래에 턱이 있는 덮개 통."""
        with p.at(x, y, z, roll=lean):
            n = 14 if far else 32; q = [(-h / 2, .92, .92), (-h / 2 + .005, 1.05, 1.05), (-h / 2 + .020, 1.05, 1.05), (-h / 2 + .024, 1, 1), (h * .30, .97, .97), (h * .40, .95, .95), (h * .455, .88, .88), (h * .485, .74, .74), (h * .50, .50, .5), (h * .502, .06, .06)]
            p.loft(mat, [oval((0, 0, a), X, Y, w * b, d * c, n, 4.6) for a, b, c in q])
            p.lathe_at('black', 0, 0, h * .49, [(.018, 0), (.016, .018), (.008, .026)], m)
            if not far: bolt(p, 'zinc', (0, -d * 1.0, -h * .22), .006)
    can('tan', -.125, -.095, .0, .062, .058, .32, 0); can('cream', .005, -.120, -.045, .070, .062, .30, -5); can('cream', .085, -.075, .045, .055, .055, .27, 7)
    # 위에서 내려온 전선 다발과 애자
    for i, (x, z) in enumerate(((-.17, .62), (-.03, .66), (.11, .60))):
        p.rbox('plank', x - .018, x + .018, -.030, 0, z - .045, z + .045, r=.004, seg=1); p.lathe_at('china', x, -.045, z - .028, [(.012, 0), (.022, .008), (.022, .022), (.014, .030), (.022, .038), (.020, .052), (.006, .056)], m)
        for j in range(1 if far else 2):
            a = [(-.125, -.095, .175), (.0, -.12, .125), (.09, -.075, .19)][i]; b = (x + .02 * j, -.05, z); c = ((a[0] + b[0]) / 2 + rng.uniform(-.09, .09), -.10 - .05 * j, (a[2] + b[2]) / 2 + rng.uniform(-.05, .05)); p.path('black', [a, c, b], .0048, n=m - 1, bend=.09)
    if not far:  # 처마 쪽에서 둥글게 감긴 남는 전선
        for x, z, w, h in ((.17, .42, .085, .10), (-.15, .47, .05, .07), (.05, .33, .06, .05)): A = np.linspace(-.6, 5.2, 22); p.path('black', [(x + w * math.cos(a), -.004 - .055 * math.sin(math.pi * (a + .6) / 5.8), z + h * math.sin(a)) for a in A], .0040, n=m, bend=0, steps=2)
    for _ in range(3 if far else 8):  # 아래로 처진 고리들
        a = np.array((rng.uniform(-.17, .02), -.07, -.17)); b = np.array((rng.uniform(.0, .12), -.07, rng.uniform(-.19, -.10))); p.path('black', droop(a, b, rng.uniform(.03, .085), k), .0036, n=m - 1, bend=0, steps=2)
    p.path('black', [(.11, -.06, -.08), (.17, -.05, .02), (.19, -.03, .35), (.16, -.02, .62)], .0052, n=m, bend=.08)
    p.path('zinc', [(-.08, -.040, -.19), (-.08, -.022, -.26), (-.08, -.022, -1.72)], .0125, n=m, bend=.03)
    for z in (-.45, -1.05, -1.60):
        p.box('zinc', -.105, -.055, -.004, 0, z - .012, z + .012); p.ring('zinc', (-.08, -.022, z), .0135, .003, axis='z', n=8 if far else 16, m=4)


@prop('school_wall_drum', '문 옆 처마 밑의 검은 통. 벽 받침과 전선이 달렸다. 폭 0.36 m, 높이 0.5 m. z 의 0 은 통 가운데')
def _(p, far):
    n = 16 if far else 36; m = 5 if far else 10
    p.mat('shell', '#ffffff', .34, tex=paint('#24282a', 611, 256, streak=.30, dirt=.35, fade=.06)); p.mat('zinc', '#ffffff', .5, .35, tex=paint('#7f8584', 612, 128, rust=.45)); p.mat('black', '#1a1b1c', .6); p.mat('plank', '#ffffff', .85, tex=wood('#54392c', 613, 128, 256))
    p.rbox('plank', .06, .13, -.030, 0, -.30, .30, r=.004, seg=1)
    A = np.linspace(0, math.pi / 2, 4 if far else 9); q = [(-.150 - .085 * math.cos(a), max(.05, .62 + .38 * math.sin(a))) for a in A] + [(.125, 1.), (.128, 1.03), (.148, 1.03), (.152, 1.)] + [(.152 + .075 * math.sin(a), .55 + .45 * math.cos(a)) for a in A[1:]] + [(.228, .05)]; q = [(-.235, .05)] + q
    p.loft('shell', [oval((-.04, -.185, z), X, Y, .155 * w, .140 * w, n, 3.4) for z, w in q])
    for z in (-.13, .10): p.path('zinc', [(.095, -.030, z), (.095, -.10, z), (.02, -.16, z)], .010, n=m, bend=.03)
    p.path('black', [(-.03, -.17, -.225), (-.03, -.15, -.31), (.06, -.05, -.33), (.100, -.045, -.10), (.100, -.045, .42)], .0085, n=m, bend=.07); p.path('black', [(-.08, -.17, -.22), (-.06, -.13, -.28), (.05, -.05, -.26), (.115, -.04, .05), (.115, -.04, .42)], .0055, n=m, bend=.07)


@prop('school_downspout', '은회색 홈통. 길이 3.0 m(위로), 지름 0.075 m. 이음매, 벽 고정쇠 셋, 위쪽 빗대')
def _(p, far):
    n = 12 if far else 28; m = 5 if far else 10; r = .0375; y = -.085
    p.mat('pipe', '#ffffff', .42, .12, tex=paint('#929ba4', 621, 512, streak=.34, dirt=.5, fade=.06)); p.mat('zinc', '#ffffff', .5, .35, tex=paint('#70706a', 622, 128, rust=.55))
    with p.at(0, y, 0):
        p.lathe('pipe', [(r, 0), (r, 1.35)], n=n, cap0=False, cap1=False); p.lathe('pipe', [(r, 1.33), (r + .005, 1.335), (r + .005, 1.42), (r, 1.43), (r, 2.55)], n=n, cap0=False, cap1=False); p.lathe('pipe', [(r, 2.53), (r + .005, 2.535), (r + .005, 2.61), (r, 2.62), (r, 3.0)], n=n, cap0=False)
        p.lathe('pipe', [(r - .004, .002), (r - .004, .25)], n=n, cap0=True, cap1=False)
        for z in (.55, 1.75, 2.45):
            p.lathe('zinc', [(r + .001, z - .014), (r + .005, z - .014), (r + .005, z + .014), (r + .001, z + .014)], n=n, cap0=False, cap1=False)
            for x in (-1, 1): p.box('zinc', x * (r + .012) - .010, x * (r + .012) + .010, -.004, .004, z - .013, z + .013)
            p.path('zinc', [(0, r, z), (0, -y - .002, z)], .006, n=m)
    p.bar('zinc', (0, y + .03, 2.47), (.16, -.004, 2.86), .024, .005)


@prop('school_cork_board', '나무 테를 두른 코르크 알림판과 종이 여섯 장. 폭 0.78 m, 높이 0.46 m. 글은 지어냈다. z 의 0 은 아래')
def _(p, far):
    s = 1 if far else 3; W, H = .78, .46; rng = np.random.default_rng(631)
    g = rng.integers(0, 60, (256, 448)); a = np.stack([np.full((256, 448), v, float) for v in (150, 116, 72)], 2) * (.78 + .34 * noise(448, 256, 4, rng) + .10 * noise(448, 256, 40, rng))[..., None]; a[g < 2] *= .55
    p.mat('cork', '#ffffff', .95, tex=wear(Image.fromarray(a.clip(0, 255).astype(np.uint8)), 632, .25, .25)); p.mat('frame', '#ffffff', .6, tex=wood('#b58b48', 633, 256, 128, grey=.1)); p.mat('pin', '#a3312a', .3); p.mat('pin2', '#3a6a9a', .3)
    p.box('cork', -W / 2 + .01, W / 2 - .01, -.016, 0, .01, H - .01, fit=('-y',))
    for x0, x1, z0, z1 in ((-W / 2, W / 2, 0, .026), (-W / 2, W / 2, H - .026, H), (-W / 2, -W / 2 + .026, .024, H - .024), (W / 2 - .026, W / 2, .024, H - .024)): p.rbox('frame', x0, x1, -.030, .0, z0, z1, r=.005, seg=s)
    def sheet(i, title, head):
        def go(d, k):
            w, h = 180, 250; d.rectangle([0, 0, w * k, h * k], fill='#e6e4da'); d.rectangle([8 * k, 10 * k, (w - 8) * k, 46 * k], fill=head); letters(d, k, title, w / 2, 28, 23, '#f5f3ea'); q = np.random.default_rng(640 + i)
            if i % 2: d.rectangle([14 * k, 58 * k, 98 * k, 128 * k], fill=('#a9b8a0', '#b7a58a', '#93a9b8')[i % 3], outline='#6a6a64', width=k); d.polygon([(14 * k, 128 * k), (48 * k, 84 * k), (74 * k, 108 * k), (98 * k, 92 * k), (98 * k, 128 * k)], fill='#6f8a62')
            y = 60
            while y < h - 14:
                x = 108 if i % 2 and y < 130 else 14
                while x < w - 22:
                    L = q.uniform(5, 20)
                    if q.random() < .85: d.rectangle([x * k, y * k, min(x + L, w - 12) * k, (y + 4.5) * k], fill='#4a4c4b')
                    x += L + 3
                y += 10
        return wear(supersample((180, 250), go, 2), 650 + i, .14, .06)
    titles = (('学校だより', '#3f6f8d'), ('地区清掃', '#5c7a45'), ('防火のお願い', '#a8453a'), ('公民館教室', '#7a5a86'), ('夜まわり当番', '#3d4f63'), ('資源回収日', '#a37a2e'))
    for i, (t, c) in enumerate(titles):
        p.mat(f'sheet{i}', '#ffffff', .85, tex=sheet(i, t, c), double=True); w, h = .142, .197; cx = -.297 + .119 * i; cz = .262 + (.050 if i % 2 else -.026); turn = rng.uniform(-3, 3); n = 1 if far else 6
        with p.at(cx, -.0175 - .004 * (i % 2), cz, roll=turn):
            V = [(-w / 2 + w * a, -.012 * b * b * (.4 + (1 - abs(2 * a - 1)) * .2) * (1 + i % 3 * .5), h / 2 - h * b) for b in np.linspace(0, 1, n + 1) for a in (0, .5, 1)]; F = sum(([3 * r + c, 3 * (r + 1) + c, 3 * (r + 1) + c + 1, 3 * r + c, 3 * (r + 1) + c + 1, 3 * r + c + 1] for r in range(n) for c in (0, 1)), [])
            p.add(f'sheet{i}', V, F, [(a, b) for b in np.linspace(0, 1, n + 1) for a in (0, .5, 1)], smooth=True)
            if not far:
                for x in (-.058, .058):
                    with p.at(x, -.001, h / 2 - .012, pitch=90): p.lathe('pin' if i % 2 else 'pin2', [(.0045, 0), (.0035, .005), (.005, .010), (.003, .012)], n=10, cap0=False)


@prop('school_tube_lamp', '벽에서 비스듬히 뻗은 형광등 골목등. 길이 0.7 m. z 의 0 은 벽 받침')
def _(p, far):
    m = 6 if far else 14; p.mat('zinc', '#ffffff', .5, .35, tex=paint('#7d807c', 661, 128, rust=.5)); p.mat('cover', '#ffffff', .4, tex=paint('#c9c4a8', 662, 256, streak=.3, dirt=.25, rust=.08)); p.mat('tube', '#eceadb', .25, emit='#2f2e28'); p.mat('black', '#1b1c1d', .6)
    p.rbox('zinc', -.035, .035, -.008, 0, -.09, .09, r=.003, seg=1); p.path('zinc', [(0, -.008, 0), (0, -.10, .015), (0, -.22, .06)], .012, n=m, bend=.05)
    if not far: [bolt(p, 'zinc', (0, -.008, z), .006) for z in (-.065, .065)]
    with p.at(0, -.20, .055, pitch=-20):
        rows = [(-.02, .30), (0, .95), (.02, 1.), (.66, 1.), (.68, .95), (.70, .3)]; p.loft('cover', [oval((0, -y, .025), X, Z, .055 * w, .026 * w, 12 if far else 28, 3.4) for y, w in rows]); p.seg('tube', (0, -.03, -.018), (0, -.65, -.018), .0145, n=m)
        for y in (-.035, -.645): p.rbox('cover', -.020, .020, y - .012, y + .012, -.036, .006, r=.004, seg=1)
        p.lathe_at('cover', .030, -.12, -.012, [(.010, -.018), (.012, -.012), (.012, .010)], m)
    p.path('black', droop((.02, -.23, .09), (.05, -.004, .30), .05, 5 if far else 14), .0042, n=m // 2 + 2, bend=0, steps=2)


# ---------------------------------------------------------------- 석축
def wall_pipe(p, far, top, joints, clamps, bend=True):
    """석축에 붙은 굵은 관. top 까지 곧게 오르고 bend 면 벽 속으로 꺾인다."""
    n = 12 if far else 32; m = 5 if far else 10; r = .055; y = -.11
    p.mat('pipe', '#ffffff', .48, tex=paint('#b3b6b0', 671, 512, streak=.55, dirt=.7, fade=.08)); p.mat('band', '#ffffff', .6, .25, tex=paint('#4d4b46', 672, 128, rust=.6)); p.mat('dark', '#17181a', .8)
    with p.at(0, y, 0):
        ends = [0] + joints + [top]
        for z0, z1 in zip(ends, ends[1:]):
            p.lathe('pipe', [(r, z0), (r, z1)], n=n, cap0=False, cap1=not bend and z1 == top)
            if z0: p.lathe('pipe', [(r, z0 - .07), (r + .007, z0 - .066), (r + .008, z0 + .055), (r + .004, z0 + .062), (r, z0 + .064)], n=n, cap0=False, cap1=False)
        p.lathe('dark', [(r - .006, .012), (r - .006, .02)], n=n); p.lathe('pipe', [(r - .006, .012), (r - .006, 0), (r, 0)], n=n, cap0=False, cap1=False)
        for z in clamps:
            p.lathe('band', [(r + .001, z - .013), (r + .0045, z - .013), (r + .0045, z + .013), (r + .001, z + .013)], n=n, cap0=False, cap1=False)
            for x in (-1, 1): p.path('band', [(x * (r + .002), 0, z), (x * (r + .012), .03, z), (x * (r + .012), .16, z)], .006, n=m, bend=.015)
    if not bend: return
    A = np.linspace(0, math.pi / 2, 4 if far else 12); R = .10
    p.path('pipe', [(0, y + R - R * math.cos(a), top + R * math.sin(a)) for a in A] + [(0, .16, top + .10)], r, n=n, bend=0, steps=2, caps=False); p.lathe_at('pipe', 0, y, top - .06, [(r, 0), (r + .008, .004), (r + .008, .066), (r, .070)], n)


@prop('school_wall_pipe', '석축에 붙은 굵은 관. 길이 3.1 m(위로), 지름 0.11 m. 이음매, 고정쇠, 위에서 벽으로 꺾이는 굽이')
def _(p, far): wall_pipe(p, far, 3.0, [1.25], [.62, 1.9, 2.75])


@prop('school_wall_pipe_low', '석축 아래쪽의 짧은 관. 길이 1.75 m(위로), 지름 0.11 m')
def _(p, far): wall_pipe(p, far, 1.65, [.95], [1.40])


@prop('school_wall_pipe_tall', '석축 꼭대기까지 오르는 긴 관. 길이 7.0 m(위로), 지름 0.11 m. 굽이 없음')
def _(p, far): wall_pipe(p, far, 7.0, [1.9, 3.1, 5.6], [1.0, 3.0, 4.6, 6.3], False)


@prop('school_weep', '석축의 물 빠지는 관 토막. 지름 0.05 m, 4~5 cm 나온다. z 의 0 은 관 가운데')
def _(p, far):
    n = 10 if far else 24; p.mat('pipe', '#ffffff', .6, tex=paint('#8d8c84', 681, 128, streak=.3, dirt=.8)); p.mat('dark', '#0e0f10', .9); p.mat('mud', '#ffffff', 1., tex=paint('#4c4436', 682, 128, streak=0, dirt=0, fade=.4))
    with p.at(0, .04, 0, pitch=84): p.lathe('pipe', [(.0265, 0), (.0265, .083), (.0250, .085), (.0215, .085), (.0205, .080), (.0205, .02)], n=n, cap0=False, cap1=False); p.lathe('dark', [(.0205, .035), (.0204, .036)], n=n)
    with p.at(0, 0, 0): p.loft('mud', [oval((0, -.036, -.0105), X, Z, .0165, .0065, n, 2.2), oval((0, -.012, -.0085), X, Z, .0165, .0085, n, 2.2)])


# ---------------------------------------------------------------- 자전거
def body(name, p, far): PROPS[name][0](p, far)


@prop('school_bike_child', '어린이 의자와 파란 안전모를 얹은 자전거. 길이 1.80 m. 색을 주면 차체에 곱한다')
def _(p, far):
    body('bike_city', p, far); s = 1 if far else 3; n = 14 if far else 30; m = 5 if far else 10
    p.mat('shellseat', '#ffffff', .55, tex=paint('#c8c1ac', 691, 256, streak=.2, dirt=.4, fade=.06)); p.mat('pad', '#5d3a34', .9); p.mat('helmet', '#ffffff', .22, tex=paint('#235f9e', 692, 128, streak=.05, dirt=.12, edge=0)); p.mat('strap', '#22262a', .8)
    x = -.57; z = .765
    p.rbox('shellseat', x - .15, x + .15, -.135, .135, z, z + .05, r=.022, seg=s)
    # 등받이: 위로 갈수록 뒤로 눕고 머리 받침이 좁다.
    nz = 6 if far else 18; nu = 7 if far else 17; rows = []; back = []
    for i in range(nz + 1):
        t = i / nz; zz = z + .03 + .56 * t; w = (.148 + .016 * math.sin(math.pi * min(1, t * 1.7))) * (1 - .30 * smooth(t, .60, .80)) * math.sqrt(max(.02, 1 - max(0, (t - .84) / .165) ** 2)); g = .115 * (1 - .55 * smooth(t, .25, .60)) + .035 * smooth(t, .62, .80) * (1 - smooth(t, .88, 1.)); xb = x - .135 - .125 * t
        U = np.linspace(-1, 1, nu) * math.pi / 2; f = lambda u, k: (xb + k + (g - k) * (1 - math.cos(u)) ** 1.3, (w - k * .9) * math.sin(u), zz)
        rows.append(np.array([f(u, 0) for u in U] + [f(u, .016) for u in U[::-1]])); back.append(np.array([f(u, .0165) for u in U[2:-2]] + [f(u, .026) for u in U[2:-2][::-1]]))
    p.loft('shellseat', rows); p.loft('pad', back[(1 if far else 3):(5 if far else 15)])
    if not far:  # 등 뒤의 보강 줄과 바람구멍
        for y in (-.055, .055): p.path('shellseat', [(x - .137, y, z + .05), (x - .200, y, z + .30), (x - .246, y * .7, z + .50)], .007, n=8)
        for h in (.36, .40, .44): p.rbox('strap', x - .142 - .223 * h, x - .132 - .223 * h, -.038, .038, z + .025 + h, z + .037 + h, r=.003, seg=1)
    p.rbox('pad', x - .08, x + .125, -.095, .095, z + .045, z + .066, r=.010, seg=s)
    for t in (-1, 1):
        p.loft('shellseat', [oval((x + dx, t * .150, z + dz), Y, Z, .016, h, n // 2, 3) for dx, dz, h in ((-.14, .14, .05), (-.02, .125, .055), (.10, .10, .045), (.13, .095, .02))])
        p.rbox('shellseat', x + .06, x + .17, t * .185 - .045, t * .185 + .045, z - .27, z - .245, r=.008, seg=s); p.bar('shellseat', (x + .08, t * .160, z - .255), (x + .06, t * .140, z + .02), .055, .022)
        p.path('strap', [(x - .17, t * .06, z + .36), (x - .05, t * .065, z + .20), (x + .03, t * .02, z + .075)], .008, n=m, bend=.04)
    p.path('strap', [(x + .115, -.15, z + .13), (x + .20, -.08, z + .155), (x + .20, .08, z + .155), (x + .115, .15, z + .13)], .012, n=m, bend=.05)
    # 의자 위에 놓인 안전모
    with p.at(x + .02, .01, z + .20, roll=-14, pitch=8):
        p.loft('helmet', [oval((dx, 0, h), X, Y, .118 * w, .095 * w, n, 2.1) for h, w, dx in ((-.055, .96, 0), (-.045, 1.0, 0), (0, 1.0, 0), (.035, .90, -.004), (.062, .70, -.008), (.080, .42, -.010), (.087, .08, -.010))])
        for y in (-.050, -.018, .018, .050):
            for x0, x1 in ((.070, .025), (.005, -.050)):
                top = lambda u: .088 * math.sqrt(max(0, 1 - ((u + .008) / .122) ** 2 - (y / .098) ** 2)) - .0015
                p.path('strap', [(x0 + (x1 - x0) * t, y, top(x0 + (x1 - x0) * t)) for t in np.linspace(0, 1, 5)], .0058, n=m, bend=0, steps=2)
        p.path('strap', [(.05, -.09, -.05), (.03, -.07, -.13), (.03, .06, -.13), (.05, .09, -.05)], .0045, n=m, bend=.04)


@prop('school_bike_white', '분홍 테를 두른 안장 덮개와 철망 짐받이, 앞의 파란 주머니를 단 흰 자전거. 길이 1.80 m')
def _(p, far):
    body('bike_city', p, far); n = 14 if far else 30; m = 5 if far else 8; rng = np.random.default_rng(701)
    p.mat('frame_paint', '#ffffff', .32, .1, tex=paint('#cfd0ca', 702, 128, streak=.12, rust=.30, dirt=.3, edge=0)); p.mat('fur', '#ffffff', .95, tex=paint('#d6cfc6', 703, 128, streak=0, dirt=.25, fade=.2)); p.mat('pink', '#ffffff', .95, tex=paint('#b0496a', 704, 128, streak=0, dirt=.2, fade=.3)); p.mat('wire', '#ffffff', .45, .2, tex=paint('#c2bf8d', 705, 128, rust=.4)); p.mat('bag', '#ffffff', .85, tex=paint('#28549a', 706, 128, streak=.1, dirt=.3, fade=.12))
    rows = ((-.135, .45, .026, .004), (-.115, .92, .040, .008), (-.07, 1.08, .050, .010), (-.01, .92, .048, .005), (.06, .54, .042, .002), (.115, .36, .034, -.002), (.142, .20, .018, -.006))
    def puff(w, k): return w * (1 + (0 if far else .012 * math.sin(k * 5.1)))
    p.loft('fur', [oval((-.262 + t, 0, .915 + dz), Y, Z, puff(w * .122, i), h, n, 2.4) for i, (t, w, h, dz) in enumerate(rows)])
    p.loft('pink', [oval((-.262 + t * 1.03, 0, .892 + dz), Y, Z, puff(w * .128, i + 2), h * .55, n, 2.4) for i, (t, w, h, dz) in enumerate(rows)])
    # 뒤 짐받이 위의 철망 받침
    at = lambda u, v, up=0: (-.36 - .46 * u, (v - .5) * .36, .762 + up)
    for e in (0, .055): q = [at(0, 0, e), at(1, 0, e), at(1, 1, e), at(0, 1, e)]; [p.seg('wire', a, b, .0055, n=m, caps=False) for a, b in zip(q, q[1:] + q[:1])]
    for i in range(0, 9, 2 if far else 1): p.seg('wire', at(i / 8, 0), at(i / 8, 1), .0028, n=4, caps=False); p.seg('wire', at(i / 8, 0), at(i / 8, 0, .055), .0028, n=4, caps=False); p.seg('wire', at(i / 8, 1), at(i / 8, 1, .055), .0028, n=4, caps=False)
    for i in range(1, 6, 2 if far else 1): p.seg('wire', at(0, i / 6), at(1, i / 6), .0028, n=4, caps=False)
    # 바구니 속의 접힌 주머니
    p.loft('bag', [oval((.575 + dx, 0, z), X, Y, d, w, n, 2.7) for z, d, w, dx in ((.732, .09, .105, 0), (.76, .118, .135, 0), (.85, .122, .142, .01), (.90, .10, .12, .02), (.925, .05, .08, .01))])


@prop('school_bike_blue', '파란 산악자전거. 플라스틱 흙받이와 손잡이 앞의 파란 가방. 길이 1.75 m. 외다리 받침')
def _(p, far):
    body('bike_sport', p, far); n = 14 if far else 28; m = 5 if far else 10
    p.mat('frame_paint', '#ffffff', .28, .1, tex=paint('#2b2a86', 711, 128, streak=.06, rust=.1, dirt=.2, edge=0)); p.mat('guard', '#ffffff', .3, tex=paint('#3f50b8', 712, 128, streak=.1, dirt=.3, edge=0)); p.mat('bag', '#ffffff', .75, tex=paint('#1f3f9c', 713, 128, streak=.1, dirt=.25, fade=.1)); p.mat('trim', '#17191d', .7); p.mat('grip', '#b0312c', .7)
    p.fender('guard', (-.51, 0, .323), .372, .036, 40, 150, n=8 if far else 20); p.fender('guard', (.53, 0, .323), .372, .036, 55, 140, n=8 if far else 18); p.mat('tip', '#a8262e', .4)
    for cx, a, b in ((-.51, 142, 150.5), (.53, 54.5, 62), (.53, 133, 140.5)): p.fender('tip', (cx, 0, .323), .3745, .037, a, b, n=3)
    p.path('trim', [(-.27, 0, .78), (-.42, 0, .74), (-.52, 0, .70)], .009, n=m, bend=.04)
    p.loft('bag', [oval((.405 + dx, 0, z), X, Y, d, w, n, 3.2) for z, d, w, dx in ((.795, .045, .085, 0), (.805, .062, .105, 0), (.90, .068, .112, .004), (.945, .062, .106, 0), (.965, .040, .080, -.006))])
    p.ring('trim', (.405, 0, .935), .001, .001, n=4, m=3)
    for y in (-.055, .055):
        p.path('trim', [(.475, y, .82), (.480, y, .90), (.44, y, .955), (.34, y, .955)], .006, n=m, bend=.03)
        with p.at(.395, y, .968, roll=8): p.lathe('trim', [(.030, 0), (.030, .010), (.024, .014)], n=n); p.lathe('chrome', [(.023, .0142), (.002, .0150)], n=n)
    for s in (-1, 1): p.path('grip', [(.300, s * .280, .955), (.300, s * .302, .955)], .0175, n=m)


# ---------------------------------------------------------------- 학교 담 쪽
@prop('school_pump', '벽에 걸어 둔 은색 자전거 공기 펌프. 높이 0.72 m. z 의 0 은 아래, 위쪽 고리로 맨다')
def _(p, far):
    n = 10 if far else 26; m = 5 if far else 9; p.mat('silver', '#ffffff', .35, .5, tex=paint('#a3a8a8', 721, 256, streak=.25, rust=.15, dirt=.3)); p.mat('black', '#1b1c1e', .6); p.mat('wire', '#6a675f', .5, .4)
    with p.at(0, -.05, 0):
        p.lathe('silver', [(.0215, .02), (.0215, .47), (.0225, .475), (.0225, .492), (.014, .498)], n=n); p.lathe('black', [(.024, .0), (.026, .004), (.026, .030), (.0215, .034)], n=n); p.lathe('silver', [(.0055, .49), (.0055, .660)], n=m); p.path('black', [(-.075, 0, .665), (0, 0, .668), (.075, 0, .665)], .0135, n=m + 3, bend=.05)
        p.rbox('black', -.022, .055, -.016, .016, .0, .018, r=.005, seg=1); p.lathe_at('silver', .045, 0, .015, [(.0165, 0), (.0165, .115), (.012, .125), (.004, .128)], n)
        p.path('black', [(.045, -.012, .02), (.075, -.03, .10), (.070, -.02, .40), (.035, -.02, .58), (.022, -.02, .45)], .0055, n=m, bend=.05)
    p.path('wire', [(0, -.05, .60), (.01, -.02, .72), (0, .0, .80)], .0022, n=4, bend=.04)


@prop('school_grab_rail', '비탈 어귀의 구릿빛 손잡이. 길이 1.0 m(로컬 x), 높이 0.86 m. 바닥 고리 받침')
def _(p, far):
    n = 10 if far else 24; p.mat('bronze', '#ffffff', .38, .35, tex=paint('#5d4a3e', 731, 256, streak=.25, rust=.18, dirt=.35)); p.mat('zinc', '#8b8d8a', .5, .4)
    A = np.linspace(0, math.pi / 2, 4 if far else 10); R = .10; L = [(-.50, 0, -.10)] + [(-.50 + R - R * math.cos(a), 0, .74 + R * math.sin(a)) for a in A] + [(.50 - R + R * math.sin(a), 0, .74 + R * math.cos(a)) for a in A] + [(.50, 0, -.10)]
    p.path('bronze', L, .0215, n=n, bend=0, steps=2); p.path('bronze', [(-.50, 0, .40), (.50, 0, .40)], .014, n=n)
    for x in (-.5, .5):
        p.lathe_at('bronze', x, 0, 0, [(.052, -.02), (.052, .004), (.046, .010), (.026, .014), (.0225, .020)], n)
        if not far: [p.lathe_at('zinc', x + .037 * math.cos(a), .037 * math.sin(a), .010, [(.005, 0), (.005, .004), (.002, .006)], 6) for a in (.8, 2.4, 3.9, 5.5)]


@prop('school_grate', '길 가운데의 쇠 격자 뚜껑. 폭 0.80 m, 깊이 0.46 m. 콘크리트 테와 ㄱ자 틀. z 의 0 은 길바닥')
def _(p, far):
    s = 1 if far else 2; W, D = .80, .46; p.mat('iron', '#ffffff', .5, .45, tex=paint('#565a5a', 741, 256, streak=.2, rust=.35, dirt=.5)); p.mat('conc', '#ffffff', .95, tex=paint('#8b8982', 742, 128, streak=0, dirt=.6)); p.mat('deep', '#0c0d0e', 1.)
    for x0, x1, y0, y1 in ((-W / 2, W / 2, -D / 2, -D / 2 + .035), (-W / 2, W / 2, D / 2 - .035, D / 2), (-W / 2, -W / 2 + .035, -D / 2 + .035, D / 2 - .035), (W / 2 - .035, W / 2, -D / 2 + .035, D / 2 - .035)): p.rbox('conc', x0, x1, y0, y1, -.06, .006, r=.004, seg=s)
    w, d = W / 2 - .040, D / 2 - .040; p.face('deep', (-w, d, -.045), X, -Y, 2 * w, 2 * d)
    for y in (-d, d - .008): p.box('iron', -w, w, y, y + .008, -.045, .008)
    for x in (-w, w - .008): p.box('iron', x, x + .008, -d, d, -.045, .008)
    k = 17 if far else 34
    for i in range(k): x = -w + .02 + (2 * w - .04) * i / (k - 1); p.box('iron', x - .003, x + .003, -d + .008, d - .008, -.030 if not far else -.005, .008)
    for y in np.linspace(-d + .06, d - .06, 4): p.path('iron', [(-w + .008, y, .0045), (w - .008, y, .0045)], .0035, n=4 if far else 6)


@prop('school_conduit', '학교 벽을 가로지르는 전선관 두 줄과 고정쇠. 길이 2.2 m(로컬 x). 이어 붙인다. z 의 0 은 아래 관')
def _(p, far):
    n = 8 if far else 18; m = 4 if far else 8; p.mat('pipe', '#ffffff', .5, .1, tex=paint('#a4937c', 751, 256, streak=.2, rust=.18, dirt=.2)); p.mat('zinc', '#ffffff', .5, .35, tex=paint('#6e6b64', 752, 128, rust=.55)); p.mat('black', '#1c1d1e', .6)
    for z, r in ((0, .024), (.17, .021)):
        p.seg('pipe', (-1.1, -.045, z), (1.1, -.045, z), r, n=n, caps=False); p.path('pipe', [(-1.1, -.045, z), (-1.02, -.045, z)], r + .005, n=n)
        for x in (-.72, .05, .78):
            p.path('zinc', [(x, -.002, z - r - .02), (x, -.045 - r - .002, z - r * .7), (x, -.045 - r - .002, z + r * .7), (x, -.002, z + r + .02)], .0045, n=m, bend=.01)
            if not far: bolt(p, 'zinc', (x, -.004, z + r + .030), .005)
    p.path('black', droop((-.72, -.075, .15), (.05, -.075, .15), .035, 5 if far else 12), .004, n=m, bend=0, steps=2); p.path('black', droop((.05, -.075, .15), (.78, -.075, .15), .05, 5 if far else 12), .004, n=m, bend=0, steps=2)


@prop('school_switch_boxes', '전선관에 물린 상자 둘. 붉은 갈색 단자함과 누런 개폐기함. 폭 0.55 m. z 의 0 은 아래 관')
def _(p, far):
    s = 1 if far else 3; n = 8 if far else 16; p.mat('rust_box', '#ffffff', .6, tex=paint('#6e4031', 761, 256, streak=.35, rust=.35, dirt=.3)); p.mat('cream_box', '#ffffff', .5, tex=paint('#bdb18c', 762, 256, streak=.35, rust=.12, dirt=.35)); p.mat('zinc', '#7b7a74', .5, .4); p.mat('black', '#1c1d1e', .6); p.mat('conduit', '#ffffff', .5, tex=paint('#9b9a90', 763, 128))
    p.rbox('rust_box', -.20, .06, -.16, 0, -.13, .23, r=.010, seg=s); p.rbox('rust_box', -.215, .075, -.175, 0, .225, .245, r=.005, seg=s); p.rbox('rust_box', -.185, .045, -.168, -.155, -.115, .205, r=.006, seg=s)
    p.rbox('cream_box', .15, .33, -.13, 0, -.24, .20, r=.012, seg=s); p.rbox('cream_box', .16, .32, -.138, -.125, -.225, .185, r=.006, seg=s)
    if not far:
        for x, y, z in ((-.165, -.168, .18), (.025, -.168, .18), (-.165, -.168, -.09), (.025, -.168, -.09), (.18, -.138, .16), (.30, -.138, -.20)): bolt(p, 'zinc', (x, y, z), .006)
        p.rbox('zinc', .285, .30, -.150, -.136, -.04, .02, r=.004, seg=1); p.rbox('black', -.10, -.03, -.1705, -.1675, .08, .12, r=.002, seg=1)
    for i in range(5): p.path('conduit', [(-.17 + .045 * i, -.06, .24), (-.17 + .045 * i, -.06, .80)], .015, n=n)
    for x in (.20, .27): p.lathe_at('black', x, -.06, -.275, [(.012, 0), (.016, .012), (.016, .040)], n)


@prop('school_banner', '철망에 묶은 세로 종이 안내. 폭 0.34 m, 높이 1.10 m. 글은 지어냈다. y=0 이 철망')
def _(p, far):
    def go(d, k):
        d.rectangle([0, 0, 256 * k, 832 * k], fill='#dedacb'); letters(d, k, '朝霧学校', 196, 200, 44, '#3c3d3e', True); letters(d, k, 'ひらがな教室', 104, 440, 74, '#26282a', True); letters(d, k, '毎週木曜 夕六時', 34, 560, 30, '#4a4b4c', True)
    p.mat('sheet', '#ffffff', .85, tex=wear(supersample((256, 832), go, 2), 771, .22, .30), double=True); p.mat('string', '#c9c4b4', .8); W, H = .34, 1.10; a, b = (3, 5) if far else (9, 24); V, UV, F = [], [], []
    for j in range(b + 1):
        for i in range(a + 1):
            u, v = i / a, j / b; e = .012 * math.sin(v * 9 + u * 2.2) + .010 * math.sin(u * 7 + v * 3) + .035 * max(0, v - .86) * (1 + u); V.append((-W / 2 + W * u, -.022 - e, H * (1 - v))); UV.append((u, v))
    for j in range(b):
        for i in range(a): q = [j * (a + 1) + i, (j + 1) * (a + 1) + i, (j + 1) * (a + 1) + i + 1, j * (a + 1) + i + 1]; F += [q[0], q[1], q[2], q[0], q[2], q[3]]
    p.add('sheet', V, F, UV, smooth=True)
    for x in (-W / 2 + .015, W / 2 - .015):
        for z in (.02, H * .5, H - .015): p.path('string', [(x, -.026, z), (x + .01, -.004, z + .03), (x - .008, .012, z + .012), (x, -.024, z - .004)], .0022, n=4, bend=.01)


@prop('school_fence', '아연 도금한 철망 틀 한 칸. 철사는 놓는 쪽에서 LineMesh 셰이더로 친다. 폭 1.60 m(로컬 x), 높이 1.30 m. 왼쪽 끝에 기둥이 있어 이어 붙인다')
def _(p, far, rails=True):
    n = 8 if far else 18; W, H = 1.6, 1.30; p.mat('post', '#ffffff', .5, .2, tex=paint('#8b938d', 781, 256, streak=.3, rust=.30, dirt=.4)); p.mat('conc', '#ffffff', .95, tex=paint('#86847c', 782, 128, dirt=.5, streak=0))
    p.lathe_at('post', -W / 2, 0, -.05, [(.024, 0), (.024, H + .06), (.027, H + .062), (.027, H + .078), (.015, H + .088)], n); p.lathe_at('conc', -W / 2, 0, 0, [(.050, -.03), (.046, .008), (.025, .014)], n)
    if not rails: return
    for z in (.075, H - .02): p.seg('post', (-W / 2, 0, z), (W / 2, 0, z), .0165, n=n, caps=False); p.lathe_at('post', -W / 2, 0, z - .02, [(.024, 0), (.031, .002), (.031, .038), (.024, .040)], n)


@prop('school_fence_post', '철망 줄의 마지막 기둥. 자리는 school_fence 의 왼쪽 끝과 같다')
def _(p, far): PROPS['school_fence'][0](p, far, False)


@prop('school_palm', '학교 담 안의 종려나무. 높이 4.6 m. 털이 덮인 줄기와 부채꼴 잎 서른 장')
def _(p, far):
    n = 10 if far else 22; q = Plant(p, far, 791); rng = np.random.default_rng(792); H = 3.55
    rngt = np.random.default_rng(793); w, h = 256, 512; y = np.arange(h)[:, None] / h; f = noise(w, h, 3, rngt) * .6 + noise(w, h, 12, rngt) * .5; ring = np.abs(((y * 26 + .25 * noise(w, h, 60, rngt)) % 1) - .5) * 2; a = np.array([104, 82, 58]) * (.45 + .55 * f + .30 * ring)[..., None]; p.mat('hair', '#ffffff', 1., tex=Image.fromarray(a.clip(0, 255).astype(np.uint8)))
    k = 14 if far else 46; bend = lambda t: (.10 * math.sin(t * 2.2), .06 * t * t); rows = []
    for i in range(k + 1): t = i / k; r = (.105 + .035 * smooth(t, .35, .9) - .05 * smooth(t, .93, 1.)) * (1 + (.09 if i % 2 else -.03)); x, yy = bend(t); rows.append(oval((x, yy, -.2 + (H + .2) * t), X, Y, r, r, n, 2.0))
    p.loft('hair', rows); cx, cy = bend(1.)
    if not far:  # 줄기에 남은 털 뭉치
        for _ in range(130): t = rng.uniform(.25, .98); a = rng.uniform(0, 6.283); x, yy = bend(t); d = np.array((math.cos(a), math.sin(a), 0)); b = np.array((x, yy, -.2 + (H + .2) * t)) + d * .125; p.bar('hair', b, b + d * rng.uniform(.03, .07) - np.array((0, 0, rng.uniform(.05, .13))), .022, .006)
    fans = 28 if far else 30
    for i in range(fans):
        u = (i + .5) / fans; a = i * 2.39996; up = 1.05 - 1.75 * u; d = np.array((math.cos(a), math.sin(a), 0.)); L = rng.uniform(.48, .68); root = np.array((cx, cy, H - .10 + .12 * (1 - u))); way = d * math.cos(up) + Z * math.sin(up); tip = root + way * L - Z * .06
        q.stem([root, root + way * L * .55 + Z * .02, tip], .010, col=0); side = np.cross(way, Z); side /= np.linalg.norm(side); top = np.cross(side, way); leaves = 11 if far else 24
        for j in range(leaves):
            v = (j / (leaves - 1) - .5) * 2; ang = v * 2.35; dirn = way * math.cos(ang) + side * math.sin(ang) + top * .10 * (1 - abs(v)); size = .56 * (1 - .28 * abs(v)) * rng.uniform(.9, 1.05)
            q.leaf(tip, dirn, top, size, .085 if far else .034, .55 + .6 * u + .3 * rng.random(), .55, int((1, 2, 4, 5, 1, 7)[(i + j // 9) % 6] if u < .86 else 5), 1, 'blade', 2 if far else 4)


def smooth(t, a, b): t = min(1, max(0, (t - a) / (b - a))); return t * t * (3 - 2 * t)
