"""집 앞에 놓이는 물건: 우편함, 인터폰, 우산꽂이, 빗자루, 양동이, 물뿌리개, 수도와 호스."""
import math
import numpy as np
from PIL import Image
from street_lib import paint, prop, oval, noise, supersample
from street_signs import wear, letters

X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)


def shell(p, mat, inner, prof, n, sx=1., sy=1.):
    """속이 보이는 통. prof 는 바깥 (반지름, 높이) 아래에서 위로. 안쪽 면은 2.5 mm 들여 만든다."""
    r = lambda k, z: oval((0, 0, z), X, Y, k * sx, k * sy, n, 2)
    p.loft(mat, [r(k, z) for k, z in prof] + [r(prof[-1][0] - .003, prof[-1][1])], caps=False); ins = [(k - .003, max(z, prof[0][1] + .004)) for k, z in prof]; n1 = n + 1
    V = np.concatenate([np.vstack([q, q[:1]]) for q in (r(k, z) for k, z in ins)]); F = []
    for i in range(len(ins) - 1):
        for j in range(n): a, b, c, d = i * n1 + j, i * n1 + j + 1, (i + 1) * n1 + j + 1, (i + 1) * n1 + j; F += [a, c, b, a, d, c]
    p.add(inner, V, F, [(j / n, 1 - i / (len(ins) - 1)) for i in range(len(ins)) for j in range(n1)], smooth=True); k, z = ins[0]
    p.add(inner, [(0, 0, z)] + [tuple(v) for v in r(k, z)], sum(([0, 1 + j, 1 + (j + 1) % n] for j in range(n)), []), [(.5, .5)] * (n + 1))
    k, z = prof[0]; p.add(mat, [(0, 0, z)] + [tuple(v) for v in r(k, z)], sum(([0, 1 + (j + 1) % n, 1 + j] for j in range(n)), []), [(.5, .5)] * (n + 1))


def arc(c, u, v, a, b, t0, t1, n): return [tuple(np.asarray(c, float) + np.multiply(u, a * math.cos(t)) + np.multiply(v, b * math.sin(t))) for t in np.linspace(math.radians(t0), math.radians(t1), n)]


# ---------------------------------------------------------------- 우편함·인터폰
@prop('mailbox', '벽걸이 우편함. 폭 0.36 m, 높이 0.30 m. 바닥이 원점이니 벽 1.1 m 높이에 단다. 색을 주면 몸통에 곱한다')
def _(p, far):
    s = 1 if far else 3; p.mat('box_paint', '#ffffff', .45, .1, tex=paint('#b9bab4', 131, 256, streak=.22, rust=.0, dirt=.15, edge=.05)); p.mat('lid_paint', '#ffffff', .45, .1, tex=paint('#bdbeb8', 159, 128, streak=0, dirt=.05, edge=.03)); p.mat('dark', '#141515', .8); p.mat('steel', '#7e8281', .35, .5)
    p.rbox('box_paint', -.175, .175, -.115, 0, .0, .245, r=.010, seg=s)
    # 비를 흘리는 뚜껑은 앞으로 조금 처진다.
    with p.at(0, 0, .262, pitch=9): p.rbox('lid_paint', -.185, .185, -.142, .002, -.008, .008, r=.004, seg=1); p.rbox('lid_paint', -.185, .185, -.142, -.136, -.040, .004, r=.0025, seg=1)
    p.box('dark', -.150, .150, -.1155, -.1135, .196, .222); p.rbox('box_paint', -.150, .150, -.121, -.112, .030, .182, r=.004, seg=1); p.rbox('steel', -.022, .022, -.132, -.120, .148, .162, r=.004, seg=1)
    im = supersample((160, 48), lambda d, k: (d.rectangle([0, 0, 160 * k, 48 * k], fill='#d9d6ca'), letters(d, k, '郵便受', 80, 24, 28, '#4a4a46'))); p.mat('tag', '#ffffff', .5, tex=wear(im, 132, .1, .25)); p.plate('tag', 0, -.1216, .095, .10, .030)


@prop('mailbox_old', '녹슨 붉은 우편함. 세로로 긴 옛것. 폭 0.23 m, 높이 0.36 m')
def _(p, far):
    s = 1 if far else 3; p.mat('box_paint', '#ffffff', .6, tex=paint('#8e3a2e', 133, 256, streak=.35, rust=.9, dirt=.2, edge=.10, fade=.12)); p.mat('dark', '#100d0c', .9); p.rbox('box_paint', -.105, .105, -.095, 0, 0, .29, r=.007, seg=s)
    # 맞배 지붕 모양 뚜껑
    V = [(-.115, -.116, .278), (.115, -.116, .278), (.115, 0, .345), (-.115, 0, .345), (-.115, -.116, .286), (.115, -.116, .286), (.115, 0, .355), (-.115, 0, .355)]; p.add('box_paint', V, [4, 5, 6, 4, 6, 7, 0, 2, 1, 0, 3, 2, 0, 1, 5, 0, 5, 4, 1, 2, 6, 1, 6, 5, 3, 0, 4, 3, 4, 7], [(0, .3), (1, .3), (1, 0), (0, 0)] * 2)
    for x in (-1, 1): q = [(x * .105, -.095, .285), (x * .105, 0, .285), (x * .105, 0, .345)]; p.add('box_paint', q, [0, 1, 2] if x > 0 else [0, 2, 1], [(0, 1), (1, 1), (1, 0)])
    p.box('dark', -.078, .078, -.0958, -.094, .222, .240); p.rbox('box_paint', -.084, .084, -.106, -.094, .243, .251, r=.003, seg=1); p.rbox('box_paint', -.085, .085, -.0995, -.093, .025, .195, r=.003, seg=1)
    with p.at(.062, -.099, .11, pitch=90): p.lathe('box_paint', [(.010, 0), (.010, .010), (.006, .013)], n=8 if far else 16)


@prop('mailbox_post', '기둥에 선 우편함. 높이 1.18 m. 마당 앞이나 대문이 없는 집에 쓴다')
def _(p, far):
    s = 1 if far else 3; n = 12 if far else 26; p.mat('box_paint', '#ffffff', .5, tex=paint('#4f6660', 134, 256, streak=.3, rust=.25, dirt=.15, edge=.06, fade=.1)); p.mat('wood', '#ffffff', .9, tex=paint('#77654f', 135, 256, streak=.5, dirt=.5, edge=.08, fade=.2)); p.mat('dark', '#121413', .85); p.mat('steel', '#7e8281', .4, .5)
    p.rbox('wood', -.045, .045, -.045, .045, -.05, .93, r=.006, seg=s); p.rbox('wood', -.10, .10, -.13, .13, .915, .940, r=.005, seg=s)
    prof = lambda y, k=1.: np.array([(.115 * k * math.cos(t) if 0 <= t <= math.pi else 0, y, 1.055 + .115 * k * math.sin(t)) for t in np.linspace(0, math.pi, n)] + [(-.115 * k, y, .940), (.115 * k, y, .940)])
    p.loft('box_paint', [prof(.19), prof(-.19)]); p.loft('box_paint', [prof(-.186, 1.045), prof(-.206, 1.045), prof(-.212, .98)]); p.rbox('steel', -.020, .020, -.226, -.210, 1.115, 1.130, r=.004, seg=1); p.box('dark', -.075, .075, -.2126, -.211, 1.045, 1.062)
    p.rbox('steel', .117, .123, -.06, -.04, 1.03, 1.16, r=.002, seg=1); p.rbox('steel', .117, .123, -.06, .02, 1.12, 1.16, r=.002, seg=1)


@prop('intercom', '문 옆 인터폰. 폭 0.10 m, 높이 0.135 m. 가운데가 원점이니 벽 1.3 m 높이에 단다')
def _(p, far):
    s = 1 if far else 3; p.mat('case_paint', '#ffffff', .5, tex=paint('#aeb0ab', 136, 128, streak=.3, dirt=.2, edge=.08)); p.mat('dark', '#15181a', .25); p.mat('rubber', '#3c3e3d', .8); p.mat('white', '#c9c8c0', .4); p.mat('lens', '#0a0d12', .08)
    p.rbox('rubber', -.052, .052, -.006, 0, -.070, .070, r=.002, seg=1); p.rbox('case_paint', -.049, .049, -.026, -.004, -.067, .067, r=.007, seg=s); p.rbox('dark', -.040, .040, -.0285, -.024, .014, .056, r=.003, seg=s)
    with p.at(-.012, -.028, .035, pitch=90): p.lathe('lens', [(.013, 0), (.013, .003), (.007, .005), (.001, .0056)], n=10 if far else 24)
    if not far:
        for i in range(5):
            for j in range(3): p.box('dark', -.036 + i * .008, -.032 + i * .008, -.0264, -.0255, -.030 + j * .009, -.026 + j * .009)
    p.rbox('white', .010, .040, -.031, -.024, -.040, -.006, r=.005, seg=s)
    with p.at(.025, -.031, -.023, pitch=90): p.lathe('rubber', [(.0075, 0), (.0075, .0006), (.006, .0007)], n=16)


# ---------------------------------------------------------------- 우산
def umbrella(p, far, base, top, tone, seed, hook):
    """접어서 세운 우산. base 는 물미, top 은 손잡이가 시작하는 곳."""
    base, top = np.array(base, float), np.array(top, float); d = top - base; L = np.linalg.norm(d); d /= L; a = np.cross(d, Y); a /= np.linalg.norm(a); b = np.cross(d, a); m = f'cloth{seed}'; n = 10 if far else 24
    if m not in p.mats: p.mat(m, '#ffffff', .75, tex=paint(tone, seed, 128, streak=.5, dirt=.0, edge=0, fade=.18))
    R = []
    for t, r in ((.10, .006), (.16, .013), (.40, .024), (.62, .030), (.78, .027), (.80, .012)):
        w = np.linspace(0, 2 * math.pi, n, endpoint=False); k = r * (1 + (.0 if far else .20) * np.cos(w * 8 + t * 5)); R.append(base + d * L * t + np.outer(np.cos(w) * k, a) + np.outer(np.sin(w) * k, b))
    p.loft(m, R); p.path('shaft', [base, base + d * L * .12], .004, n=6); p.path('shaft', [base + d * L * .79, top], .0045, n=6)
    h = np.array((math.cos(hook), math.sin(hook), 0)); h -= d * (h @ d); h /= np.linalg.norm(h); c = top + d * .075 + h * .032; p.path('grip', [top - d * .01, top + d * .07] + [tuple(c - h * .032 * math.cos(t) + d * .032 * math.sin(t)) for t in np.linspace(.3, 3.3, 5 if far else 9)], .0095, n=6 if far else 12, bend=.006)


@prop('umbrella_stand', '우산 세 자루가 꽂힌 철제 우산꽂이. 폭 0.34 m, 높이 0.95 m')
def _(p, far):
    p.mat('iron', '#ffffff', .6, .1, tex=paint('#3f4240', 137, 128, rust=.7, streak=.2)); p.mat('shaft', '#8b8f8f', .35, .5); p.mat('grip', '#4d3220', .45); p.mat('pan', '#ffffff', .6, tex=paint('#4a4d4b', 138, 128, rust=.8)); m = 5 if far else 10; w, d = .17, .10
    for z in (.03, .28, .50): p.path('iron', [(-w, 0, z), (-w, -d, z), (w, -d, z), (w, d, z), (-w, d, z), (-w, 0, z)], .006, n=m, bend=.03)
    for x in (-w + .02, w - .02):
        for y in (-d, d): p.path('iron', [(x, y, 0), (x, y, .50)], .006, n=m)
    for x in (-.055, .055): p.path('iron', [(x, -d, .50), (x, d, .50)], .004, n=m)
    p.rbox('pan', -w + .01, w - .01, -d + .01, d - .01, .008, .030, r=.004, seg=1)
    umbrella(p, far, (-.10, .03, .035), (-.135, .06, .80), '#2f3c4c', 1, 2.6); umbrella(p, far, (.02, -.05, .035), (.03, -.075, .82), '#7c8a86', 2, -1.2); umbrella(p, far, (.12, .05, .035), (.145, .02, .74), '#8a3b34', 3, .3)


@prop('umbrella', '벽에 기대 둔 접은 우산 한 자루. 높이 0.88 m')
def _(p, far): p.mat('shaft', '#8b8f8f', .35, .5); p.mat('grip', '#2a2624', .45); umbrella(p, far, (0, -.20, .0), (0, -.045, .78), '#59614a', 4, math.pi)


# ---------------------------------------------------------------- 청소 도구
def lean(z, foot, top): return foot + (top - foot) * z


@prop('broom_bamboo', '벽에 기댄 대빗자루. 높이 1.55 m')
def _(p, far):
    im = np.asarray(paint('#a08a58', 139, 128, streak=.2, dirt=.2, edge=0, fade=.15), float).copy(); im[::32] *= .55; im[1::32] *= .75; p.mat('cane', '#ffffff', .55, tex=Image.fromarray(im.clip(0, 255).astype(np.uint8))); p.mat('wire', '#6e706d', .4, .5); p.mat('twig', '#ffffff', .95, tex=paint('#6b5940', 140, 128, streak=.7, dirt=0, edge=0, fade=.35))
    a, b = np.array((0, -.36, .33)), np.array((0, -.025, 1.55)); d = (b - a) / np.linalg.norm(b - a); p.path('cane', [a - d * .10, b], .0125, n=7 if far else 14); s = np.array(X, float); q = np.cross(s, d); rng = np.random.default_rng(141)
    for k in range(0 if far else 6): c = a + d * (.12 + .19 * k); x, y = s, q; p.loft('cane', [oval(c + d * t, x, y, r, r, 14, 2) for t, r in ((-.006, .0125), (-.002, .0145), (.002, .0145), (.006, .0125))], caps=False)
    for i in range(34 if far else 120):
        t = i * 2.39996; r = math.sqrt((i + .5) / (34 if far else 120)); u = s * math.cos(t) + q * math.sin(t); st = a + u * .020 * r + d * rng.uniform(-.02, .05); e = a - d * rng.uniform(.33, .44) + u * r * .115 + rng.normal(0, .010, 3); e[2] = max(e[2], .004); p.path('twig', [st, st * .55 + e * .45 + u * .012 * r, e], .0036 if far else .0021, n=3, caps=False, bend=.05)
    for t in (.0, -.055, .035): p.loft('wire', [oval(a + d * (t + k), s, q, r, r, 12 if far else 20, 2) for k, r in ((-.007, .022), (-.004, .0255), (.004, .0255), (.007, .022))], caps=False)


@prop('broom_set', '벽에 기댄 짧은 빗자루와 쓰레받기. 폭 0.42 m, 높이 0.95 m')
def _(p, far):
    p.mat('stick', '#ffffff', .6, tex=paint('#8f7b5b', 142, 128, streak=.3, dirt=.1, fade=.15)); p.mat('pan_paint', '#ffffff', .55, tex=paint('#55756f', 143, 128, streak=.25, dirt=.5, edge=.06)); p.mat('hair', '#ffffff', .95, tex=paint('#94703c', 144, 128, streak=.8, dirt=.2, edge=0, fade=.3)); p.mat('cord', '#7a2f2a', .8); n = 6 if far else 12
    p.path('stick', [(-.10, -.17, .22), (-.10, -.02, .95)], .010, n=n); rng = np.random.default_rng(145)
    p.loft('hair', [oval((-.10, y, z), X, (0, .97, .2), a, b, 14 if far else 28, 2.4) for y, z, a, b in ((-.166, .25, .022, .014), (-.178, .20, .055, .024), (-.196, .11, .095, .028), (-.212, .02, .125, .030), (-.214, .002, .124, .029))])
    if not far:
        for i in range(70): x = rng.uniform(-1, 1); p.path('hair', [(-.10 + x * .06, -.206, .16), (-.10 + x * .128, -.240 + rng.uniform(0, .02), rng.uniform(.001, .018))], .0013, n=3, caps=False)
    for z, a in ((.215, .046), (.185, .064)): p.loft('cord', [oval((-.10, -.164 - (.25 - z) * .22, z + k), X, (0, .97, .2), a + q, .027 + q, 14 if far else 28, 2.4) for k, q in ((-.004, 0), (0, .002), (.004, 0))], caps=False)
    # 쓰레받기: 손잡이를 위로 세워 벽에 기댄다.
    with p.at(.12, -.115, .004, pitch=-9):
        p.rbox('pan_paint', -.12, .12, -.006, 0, 0, .24, r=.002, seg=1); p.rbox('pan_paint', -.12, .12, -.075, 0, .236, .243, r=.002, seg=1)
        for x in (-1, 1): p.add('pan_paint', [(x * .12, 0, 0), (x * .12, 0, .243), (x * .12, -.075, .243), (x * .116, 0, 0), (x * .116, 0, .243), (x * .116, -.075, .243)], [0, 1, 2, 3, 5, 4, 0, 2, 5, 0, 5, 3] if x < 0 else [0, 2, 1, 3, 4, 5, 0, 5, 2, 0, 3, 5], [(0, 1), (0, 0), (1, 0)] * 2)
        p.path('stick', [(0, -.03, .24), (0, -.02, .70)], .009, n=n)


@prop('bucket', '플라스틱 양동이. 지름 0.30 m, 높이 0.28 m. 색을 주면 몸통에 곱한다')
def _(p, far):
    r = np.random.default_rng(146); im = np.asarray(paint('#5d7f93', 146, 256, streak=.10, dirt=.40, edge=0, fade=.04), float).copy()
    for k in range(70):   # 끌리고 부딪힌 긁힌 자국. 아래쪽에 많다.
        x = int(r.integers(0, 256)); y = int(255 * r.random() ** .5); L = int(r.integers(4, 30)); q = np.arange(L); c = r.uniform(-.5, .5); u, v = (x + q) % 256, np.clip((y + q * c).astype(int), 0, 255); im[v, u] = im[v, u] * .84 + np.array([190, 196, 196]) * .16
    p.mat('bucket_paint', '#ffffff', .42, tex=Image.fromarray(im.clip(0, 255).astype(np.uint8))); p.mat('inside_paint', '#ffffff', .6, tex=paint('#466170', 147, 128, streak=.3, dirt=.7, edge=0)); p.mat('steel', '#8b8f8e', .35, .5); p.mat('grip', '#c7c5bb', .5); n = 18 if far else 56
    prof = [(.100, 0), (.103, .004), (.106, .03), (.137, .225), (.144, .227), (.147, .258), (.150, .262), (.150, .270)] if far else [(.096, .003), (.100, .0), (.1035, .001), (.105, .006), (.1055, .016), (.1035, .018), (.105, .030), (.1165, .100), (.1180, .102), (.1185, .106), (.1175, .108), (.1355, .214), (.1370, .217), (.1445, .2185), (.1455, .221), (.1475, .254), (.1500, .257), (.1520, .260), (.1525, .265), (.1510, .269), (.1485, .270)]
    shell(p, 'bucket_paint', 'inside_paint', prof, n)
    if not far:
        for i in range(24):   # 테 밑을 받치는 세로 살
            a = 2 * math.pi * (i + .5) / 24; u = np.array((math.cos(a), math.sin(a), 0)); p.bar('bucket_paint', u * .1355 + (0, 0, .200), u * .1420 + (0, 0, .2195), .003, .006)
        p.rbox('bucket_paint', -.016, .016, -.166, -.146, .258, .269, r=.004, seg=2)   # 물 따르는 부리 밑 덧살
    for x in (-1, 1):
        p.rbox('bucket_paint', x * .152 - .012, x * .152 + .012, -.016, .016, .225, .262, r=.005, seg=1 if far else 3)
        if not far: p.seg('steel', (x * .163, 0, .246), (x * .168, 0, .246), .006, n=12)
    A = arc((0, 0, .246), X, (0, -.985, .17), .160, .165, 0, 180, 9 if far else 25); p.path('steel', A, .0028, n=5 if far else 8, bend=.01); m = len(A) // 2; g = A[m - 1:m + 2] if far else A[m - 3:m + 4]; p.path('grip', g, .0085, n=6 if far else 14, bend=.01)
    if not far: [p.path('grip', [(1 - t) * np.array(g[k]) + t * np.array(g[k + 1]) for t in (.42, .58)], .0098, n=14) for k in range(6)]


@prop('bucket_zinc', '함석 양동이. 지름 0.31 m, 높이 0.27 m')
def _(p, far):
    p.mat('zinc', '#ffffff', .45, .35, tex=paint('#9ba09e', 148, 256, streak=.35, rust=.45, dirt=.4, edge=0, fade=.14)); p.mat('inside', '#ffffff', .6, .2, tex=paint('#767b79', 149, 128, rust=.7, dirt=.6, edge=0)); p.mat('grip', '#7c6548', .7); n = 18 if far else 40; r = lambda z: .098 + .055 * z / .26
    prof = [(.098, .0), (.101, .003), (.101, .012), (r(.014), .014)]
    for z in (.095, .165): prof += [(r(z - .008), z - .008), (r(z) + .0035, z), (r(z + .008), z + .008)]
    shell(p, 'zinc', 'inside', prof + [(r(.255), .255), (.157, .259), (.157, .267), (.154, .270)], n)
    for x in (-1, 1): p.rbox('zinc', x * .155 - .004, x * .155 + .004, -.018, .018, .205, .250, r=.003, seg=1)
    A = arc((0, 0, .234), X, (0, .95, .31), .160, .165, 0, 180, 9 if far else 19); p.path('zinc', A, .0030, n=5 if far else 8, bend=.01); m = len(A) // 2; p.path('grip', A[m - 1:m + 2], .010, n=6 if far else 12, bend=.01)


@prop('watering_can', '물뿌리개. 길이 0.52 m, 높이 0.34 m. 주둥이는 로컬 +x. 색을 주면 몸통에 곱한다')
def _(p, far):
    p.mat('can_paint', '#ffffff', .5, tex=paint('#5f7d55', 150, 256, streak=.3, dirt=.45, edge=0, fade=.10)); p.mat('inside_paint', '#ffffff', .8, tex=paint('#33442f', 151, 64)); p.mat('rose', '#4a4d49', .5); n = 18 if far else 36
    c = (-.06, 0); ring = lambda k, z, e=2.6, sx=1.: oval((c[0], 0, z), X, Y, .125 * k * sx, .085 * k, n, e)
    p.loft('can_paint', [ring(.94, 0), ring(1., .006), ring(1.02, .03), ring(1.0, .16), ring(.94, .190), ring(.80, .205)]); half = [oval((c[0] - .035, 0, z), X, Y, a, b, n, 2.4) for z, a, b in ((.200, .062, .058), (.222, .062, .058), (.224, .056, .052), (.207, .055, .051))]; p.loft('can_paint', half, caps=False)
    p.add('inside_paint', [(c[0] - .035, 0, .2075)] + [tuple(v) for v in half[3]], sum(([0, 1 + j, 1 + (j + 1) % n] for j in range(n)), []), [(.5, .5)] * (n + 1)); m = 7 if far else 14
    S = [(.045, 0, .045), (.13, 0, .10), (.285, 0, .285)]; p.path('can_paint', S, .0135, n=m, bend=.05, caps=False); p.path('can_paint', [(.04, 0, .175), (.175, 0, .162)], .006, n=m)
    d = np.array((.155, 0, .185)); d /= np.linalg.norm(d); v = np.cross(d, Y); o = np.array(S[-1]); p.loft('can_paint', [oval(o + d * t, Y, v, r, r, n, 2) for t, r in ((-.012, .0135), (.004, .018), (.040, .038), (.046, .039))]); p.loft('rose', [oval(o + d * t, Y, v, r, r, n, 2) for t, r in ((.045, .037), (.050, .034), (.054, .020))])
    p.path('can_paint', [(-.180, 0, .055), (-.235, 0, .10), (-.225, 0, .245), (-.13, 0, .330), (-.01, 0, .285), (.025, 0, .195)], .0105, n=m, bend=.07)


# ---------------------------------------------------------------- 수도와 호스
def faucet(p, far, at, mat='brass'):
    """앞(-y)으로 나와 아래로 굽은 수도꼭지. 토출구에 호스를 끼울 수 있다."""
    x, y, z = at; m = 7 if far else 14; p.path(mat, [(x, y, z), (x, y - .075, z), (x, y - .098, z - .045)], .0105, n=m, bend=.03); p.lathe_at(mat, x, y - .045, z, [(.013, -.012), (.014, .0), (.014, .022), (.009, .026), (.007, .046), (.007, .050)], m + 4)
    for a in (0, 90):
        with p.at(x, y - .045, z + .052, yaw=a + 20): p.path(mat, [(-.026, 0, 0), (.026, 0, 0)], .0055, n=m)
    p.lathe_at(mat, x, y - .045, z, [(.012, .048), (.012, .058), (.006, .062)], m); return np.array((x, y - .098, z - .045))


def hose_mat(p): p.mat('hose_paint', '#ffffff', .4, tex=paint('#4f7a5c', 152, 128, streak=0, dirt=.2, edge=0, fade=.12))


def coil(p, far, c, u, v, R, turns, rng, depth):
    """느슨하게 감아 둔 호스의 점 목록. depth 는 감긴 고리가 쌓이는 방향이다."""
    c, u, v, depth = (np.asarray(k, float) for k in (c, u, v, depth)); L = []; n = 14 if far else 26; j = rng.uniform(-1, 1, (turns + 2, 4))
    for i in range(turns * n + 1):
        t = i / n; k = int(t); f = t - k; w = j[k] * (1 - f) + j[k + 1] * f; r = R * (1 + .05 * w[0]); L.append(c + u * (r * math.cos(6.28319 * t) + .010 * w[1]) + v * (r * .97 * math.sin(6.28319 * t) + .010 * w[2]) + depth * (.009 + .0145 * (t % 3) + .004 * w[3]))
    return L


@prop('tap_post', '마당 수도. 콘크리트 받침과 기둥, 꼭지, 감아 둔 호스. 폭 0.62 m, 높이 0.84 m. 앞이 +Z')
def _(p, far):
    s = 1 if far else 3; p.mat('stone', '#ffffff', .95, tex=paint('#908c82', 153, 256, streak=.45, dirt=.75, edge=.10, fade=.12)); p.mat('wet', '#ffffff', .6, tex=paint('#5e5c52', 154, 128, dirt=.5, fade=.25)); p.mat('brass', '#8d7a4e', .38, .55); p.mat('dark', '#1a1b1a', .7, .2); p.mat('steel', '#777b79', .4, .5); hose_mat(p); rng = np.random.default_rng(155)
    p.rbox('stone', -.06, .06, -.14, -.02, -.03, .80, r=.012, seg=s); p.rbox('stone', -.066, .066, -.146, -.014, .785, .81, r=.006, seg=1)
    # 물받이: 네 둘레를 올리고 가운데에 배수구를 둔다.
    for a in ((-.25, .25, -.64, -.59), (-.25, .25, -.19, -.14), (-.25, -.20, -.60, -.18), (.20, .25, -.60, -.18)): p.rbox('stone', *a, -.03, .115, r=.012, seg=s)
    p.box('wet', -.21, .21, -.60, -.18, .02, .045); p.lathe_at('dark', 0, -.39, .045, [(.036, 0), (.036, .003), (.030, .004)], 10 if far else 22)
    if not far:
        for k in range(6): p.lathe_at('steel', .018 * math.cos(k * 1.047), -.39 + .018 * math.sin(k * 1.047), .0492, [(.004, 0), (.004, .0008)], 6)
    e = faucet(p, far, (0, -.14, .66)); p.path('steel', [(0, -.14, .50), (0, -.165, .50), (.0, -.165, .53)], .006, n=6)
    # 호스는 꼭지에서 내려와 기둥 고리에 감긴다.
    L = coil(p, far, (0, -.165, .40), X, Z, .125, 4, rng, (0, -1, 0)); start = [e, e + (0, 0, -.05), e + (.03, .005, -.14)]; p.path('hose_paint', start + L + [L[-1] + (.02, -.01, -.12), (.17, -.25, .135), (.12, -.33, .125), (.04, -.36, .075)], .0088, n=5 if far else 8, bend=.02, steps=2); p.lathe_at('steel', *(e + (0, 0, -.022)), [(.0115, -.008), (.013, -.006), (.013, .006), (.0115, .008)], 12)


@prop('tap_wall', '벽 수도와 양동이 자리 받침. 꼭지 높이 0.55 m')
def _(p, far):
    s = 1 if far else 3; p.mat('stone', '#ffffff', .95, tex=paint('#8b877d', 156, 256, streak=.2, dirt=.8, edge=.12, fade=.15)); p.mat('brass', '#8d7a4e', .38, .55); p.mat('pipe', '#ffffff', .5, .2, tex=paint('#8a8d8a', 157, 128, rust=.5, streak=.3)); p.mat('dark', '#1a1b1a', .7, .2); m = 7 if far else 14
    p.path('pipe', [(0, -.022, -.03), (0, -.022, .55), (0, -.050, .55)], .0135, n=m, bend=.02); faucet(p, far, (0, -.045, .55))
    for z in (.14, .42): p.rbox('pipe', -.030, .030, -.012, 0, z - .010, z + .010, r=.003, seg=1); p.lathe_at('pipe', 0, -.022, z, [(.016, -.009), (.0175, -.008), (.0175, .008), (.016, .009)], m)
    p.rbox('stone', -.19, .19, -.40, 0, -.03, .035, r=.012, seg=s); p.lathe_at('dark', 0, -.24, .034, [(.036, 0), (.036, .003), (.030, .004)], 10 if far else 22)


@prop('hose_coil', '바닥에 감아 둔 초록 호스와 분사기. 지름 약 0.55 m. 색을 주면 호스에 곱한다')
def _(p, far):
    hose_mat(p); p.mat('gun', '#c08a2c', .5); p.mat('dark', '#26292a', .5); rng = np.random.default_rng(158); L = coil(p, far, (0, 0, .0), X, Y, .20, 6, rng, (0, 0, 1)); L += [(.27, .05, .012), (.31, -.06, .011), (.28, -.16, .012)]; p.path('hose_paint', L, .0088, n=5 if far else 8, bend=.03, steps=2)
    with p.at(.28, -.16, .018, yaw=205): p.path('dark', [(0, 0, 0), (.10, 0, .008), (.13, 0, .055)], .011, n=6 if far else 12, bend=.02); p.path('gun', [(.115, 0, .062), (.20, 0, .072)], .014, n=6 if far else 12); p.path('dark', [(.20, 0, .072), (.215, 0, .074)], .018, n=6 if far else 14); p.path('gun', [(.135, 0, .05), (.105, 0, .035), (.085, 0, .022)], .004, n=5)
