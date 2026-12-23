"""타일 길 옆 골목의 소품. 관음죽 화분, 덮개를 씌운 스쿠터, 가스 계량기와 배관, 벽의 배기관과 굴뚝, 굵은 홈통,
바깥 콘센트, 방수포를 덮은 자전거, 골함석 가림판, 널빤지, 타고 노는 차, 수도관, 녹슨 깡통, 네모 뚜껑이다.

형태는 거리 사진 N138·N139·N132·N128을 보고 잡았고 치수는 눈높이로 어림했다. 벽에 붙는 것은 y=0 이 벽면이고 앞은 -y 다.
"""
import math
import numpy as np
from PIL import Image
from street_lib import paint, prop, oval, noise, PROPS
from street_school import bolt, wood, X, Y, Z
from street_plants import Plant, soil
from street_tile import droop, smooth


def cover(p, mat, x0, x1, wide, high, low, nx, nz, seed, fold=.02, folds=13, bump=None, square=4.):
    """물건 위에 씌운 천. wide·high·low 는 앞뒤 자리 x 의 반폭, 높이, 자락 높이다. 둘레를 따라 돌며 위에서 자락으로 내려가고, 자락으로 갈수록 세로 주름이 깊어진다."""
    rng = np.random.default_rng(seed); ph = rng.uniform(0, 6.28, 8); V, UV, F = [], [], []; mid, half = (x0 + x1) / 2, (x1 - x0) / 2
    for i in range(nx + 1):
        a = 2 * math.pi * i / nx; c, sn = math.cos(a), math.sin(a); ux = math.copysign(abs(c) ** .72, c); uy = math.copysign(abs(sn) ** .72, sn)
        w = folds * a + 1.3 * math.sin(2 * a + ph[0]); ridge = (1 - abs(math.sin(w / 2 + ph[1]))) ** 1.6 - .35 + .30 * math.sin(2 * w + ph[2])
        for j in range(nz + 1):
            v = j / nz; b = (1 - (1 - v) ** 1.7) * math.pi / 2; r = math.sin(b) ** (2 / square); up = math.cos(b) ** (2 / square) if j < nz else 0.
            x = mid + half * ux * r; y = wide(x) * uy * r; top = high(x) + (bump(x, y) if bump else 0); lo = low(a); z = lo + (top - lo) * up; d = 1 - up
            pull = fold * r ** 3 * (.35 + 1.1 * d) * ridge + .006 * r * math.sin(23 * up + 5 * a + ph[3]) * math.sin(3 * a + ph[4]); z += fold * .35 * r * (1 - d) * ridge
            V.append((x + c * pull, y + sn * pull, z)); UV.append((i / nx * 2, .35 * r + .65 * d))
    for i in range(nx):
        for j in range(nz): q = [i * (nz + 1) + j, i * (nz + 1) + j + 1, (i + 1) * (nz + 1) + j + 1, (i + 1) * (nz + 1) + j]; F += [q[0], q[1], q[2], q[0], q[2], q[3]]
    p.add(mat, V, F, UV, smooth=True)


def cloth(color, seed, crumple=.22, size=512):
    """구김이 간 천. 세로로 긴 구김의 밝은 등과 어두운 골, 아래쪽 흙먼지."""
    rng = np.random.default_rng(seed); foot = ((np.linspace(0, 1, size) - .72) / .28).clip(0, 1)[:, None] ** 2; h = np.zeros((size, size))
    for nx, ny, k in ((12, 2, 1.), (26, 4, .5), (56, 10, .16)):
        t = rng.random((ny, nx)); t = np.hstack([t, t[:, :2]]); n = np.asarray(Image.fromarray((t * 255).astype(np.uint8)).resize((size, size), Image.BICUBIC, box=(.5, 0, nx + .5, ny)), float) / 255; h += k * (1 - abs(2 * n - 1)) ** 2
    g = np.gradient(h, axis=1); g = np.tanh(g / (2.2 * g.std())); base = np.array([int(color[i:i + 2], 16) for i in (1, 3, 5)], float)
    a = base * (1 + crumple * g + .03 * (rng.random((size, size)) - .5))[..., None]; a = a * (1 - .30 * foot)[..., None] + np.array((70, 62, 50.)) * (.16 * foot)[..., None]
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def rib(p, mat, w, h, waves, deep, nz=2, sag=0.):
    """골이 진 판. 가운데 x, 아래 z=0, 앞 -y."""
    n = waves * 6; V, UV, F = [], [], []
    for j in range(nz + 1):
        for i in range(n + 1): u = i / n; v = j / nz; V.append((-w / 2 + w * u, deep * math.sin(u * waves * 2 * math.pi) - sag * 4 * v * (1 - v), h * v)); UV.append((u, 1 - v))
    for j in range(nz):
        for i in range(n): q = [j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i]; F += [q[0], q[1], q[2], q[0], q[2], q[3]]
    p.add(mat, V, F, UV, smooth=True)


# ---------------------------------------------------------------- 크림색 집
@prop('school_palm_pot', '흰 플라스틱 화분에 심은 관음죽. 털이 감긴 줄기 열여섯과 손바닥 잎. 높이 1.75 m, 폭 1.0 m')
def _(p, far):
    n = 14 if far else 32; q = Plant(p, far, 801); rng = np.random.default_rng(802); p.mat('pot', '#ffffff', .45, tex=paint('#c9c7be', 803, 128, streak=.3, dirt=.45))
    p.lathe('pot', [(.125, 0), (.135, .01), (.168, .27), (.184, .275), (.188, .315), (.176, .32), (.168, .30), (.150, .28)], n=n, cap1=False); soil(p, .155, .285)
    for i in range(13 if far else 16):
        a = i * 2.39996; r = .11 * math.sqrt((i + .5) / 16); d = np.array((math.cos(a), math.sin(a), 0.)); H = .62 + 1.0 * ((i * 7 % 16) / 15); root = d * r + Z * .28; top = d * (r + .05 + .13 * rng.random()) + Z * H
        q.stem([root, (root + top) / 2 + d * .015, top], .0115, col=[2, 1, 5][i % 3])
        hubs = 5 if far else 6
        for j in range(hubs):
            t = 1 - .50 * j / hubs * (.75 + .5 * rng.random()); b = root + (top - root) * t; g = a + j * 2.2 + rng.uniform(-.4, .4); e = np.array((math.cos(g), math.sin(g), 0.)); way = e * .75 + Z * (.65 - .55 * j / hubs); way /= np.linalg.norm(way); hub = b + way * rng.uniform(.12, .22)
            q.stem([b, hub], .0035, col=0); side = np.cross(way, Z); side /= np.linalg.norm(side); up = np.cross(side, way); m = 4 if far else 8
            for k in range(m):
                v = (k / (m - 1) - .5) * 2; w = way * math.cos(v * 1.5) + side * math.sin(v * 1.5) + up * .12
                q.leaf(hub, w, up, .29 * (1 - .22 * abs(v)) * rng.uniform(.85, 1.1), .060 if far else .031, .75 + .5 * rng.random(), .35, int((1, 2, 3, 0, 5, 3, 2, 6)[(i + j) % 8]), 1, 'blade', 2 if far else 3)


@prop('school_moto_cover', '은빛 덮개를 씌운 스쿠터. 뒤 짐칸과 앞 손잡이가 솟고 거울 자리가 따로 볼록하다. 길이 1.75 m, 높이 1.27 m. 앞바퀴가 +x')
def _(p, far):
    p.mat('silver', '#ffffff', .40, .10, tex=cloth('#7c8082', 811, .15), double=True); p.mat('tyre', '#191a1b', .9); p.mat('strap', '#2c2e30', .8); n = 12 if far else 28
    hump = lambda x, c, w: math.exp(-((x - c) / w) ** 4)
    high = lambda x: .74 + .24 * hump(x, -.62, .25) + .08 * hump(x, -.10, .24) + .38 * hump(x, .40, .20) + .02 * math.sin(11 * x); wide = lambda x: .22 + .05 * hump(x, -.62, .30) + .13 * hump(x, .40, .17); low = lambda a: .10 + .025 * math.sin(3 * a + .6) + .012 * math.sin(11 * a)
    ears = lambda x, y: .13 * math.exp(-((x - .42) / .10) ** 2 - ((y - .24) / .085) ** 2) + .05 * math.exp(-((x - .42) / .10) ** 2 - ((y + .24) / .09) ** 2)
    cover(p, 'silver', -.90, .86, wide, high, low, 48 if far else 168, 9 if far else 34, 812, .030, 17, ears)
    for x in (-.55, .60):
        with p.at(x, 0, .215): p.ring('tyre', (0, 0, 0), .165, .048, n=n, m=5 if far else 10)


@prop('school_gas_set', '크림색 벽의 가스 계량기와 배관. 파란 주름 이음 둘, 두 줄 가로관과 마개. 폭 1.7 m. z 의 0 은 계량기 위')
def _(p, far):
    s = 1 if far else 3; n = 8 if far else 20; m = 5 if far else 10
    p.mat('pipe', '#ffffff', .5, tex=paint('#b9ad8e', 821, 256, streak=.25, dirt=.4, rust=.06)); p.mat('body', '#ffffff', .5, tex=paint('#a3b1b6', 822, 256, streak=0, dirt=.3)); p.mat('joint', '#ffffff', .6, 0, tex=paint('#555d64', 823, 128, streak=.2, dirt=.4)); p.mat('dial', '#e4e2d6', .3); p.mat('ink', '#24282b', .5); p.mat('cock', '#5a3426', .8); y = -.085
    # 계량기 몸통: 앞이 둥근 두 쪽과 가운데 이음
    n2 = 24 if far else 56; body = lambda dy, w, h, z: oval((0, y - .015 + dy, z), X, Z, w, h, n2, 7.)
    p.loft('body', [body(dy, .132 * k, .172 * k, -.172) for dy, k in ((.085, .94), (.078, 1.), (.006, 1.), (.004, 1.04), (-.006, 1.04), (-.008, 1.), (-.050, .985), (-.066, .94), (-.074, .84), (-.075, .05))][::-1])
    # 앞으로 나온 숫자판 상자와 아래쪽 볼록한 격막 덮개
    p.rbox('body', -.108, .030, y - .122, y - .080, -.150, -.050, r=.014, seg=s); p.rbox('body', -.100, .100, y - .108, y - .080, -.318, -.170, r=.022, seg=s)
    p.rbox('dial', -.090, .012, y - .1255, y - .118, -.122, -.080, r=.003, seg=1); p.rbox('ink', -.082, .004, y - .1270, y - .124, -.114, -.090, r=.001, seg=1)
    if not far:
        for k in range(5): p.box('dial', -.079 + .0165 * k, -.068 + .0165 * k, y - .1280, y - .1265, -.110, -.094)
        for x in (-1, 1):
            for z in (-.03, -.12, -.22, -.31): bolt(p, 'joint', (x * .128, y - .022, z), .0055)
        for z in (-.215, -.245, -.275): p.rbox('body', -.075, .075, y - .1115, y - .106, z - .004, z + .004, r=.002, seg=1)
    p.lathe_at('ink', -.128, y - .045, -.03, [(.004, 0), (.016, .003), (.016, .020), (.004, .024)], n)
    p.rbox('joint', -.07, .07, y - .010, y + .010, .060, .078, r=.004, seg=1)
    def hose(x, z1):
        q = [(.021, -.005), (.030, .0), (.030, .022), (.021, .026)]; z = .03
        while z < z1 - .03: q += [(.020, z), (.0255, z + .006), (.0255, z + .010), (.020, z + .016)]; z += .018 if not far else .05
        p.lathe_at('joint', x, y, 0, q + [(.021, z1 - .026), (.031, z1 - .022), (.031, z1), (.022, z1 + .004)], n)
    hose(-.07, .19); hose(.07, .15)
    p.path('pipe', [(-.07, y, .18), (-.07, y, .345), (.20, y, .345), (.20, y, -.13)], .024, n=n, bend=.055); p.path('pipe', [(.07, y, .14), (.07, y, .245), (-1.35, y + .015, .37), (-1.35, y + .015, .60)], .021, n=n, bend=.05)
    for c, r in (((-.07, y, .21), .029), ((.20, y, .24), .029), ((.20, y, -.03), .029), ((.07, y, .165), .026)): p.lathe_at('pipe', c[0], c[1], c[2], [(.02, 0), (r, .003), (r, .036), (.02, .039)], n)
    p.lathe_at('cock', .20, y, -.185, [(.018, 0), (.032, .006), (.032, .050), (.024, .056)], n); p.rbox('cock', .168, .184, y - .050, y - .030, -.262, -.140, r=.005, seg=1); p.path('cock', [(.20, y, -.158), (.176, y - .040, -.150)], .012, n=n); p.lathe_at('joint', .20, y, -.36, [(.021, 0), (.021, .176)], n)
    # 아래쪽 끊긴 관과 둥근 마개
    p.path('pipe', [(-1.42, -.035, .235), (-.40, -.035, .135)], .017, n=n)
    with p.at(-.38, -.002, .130, pitch=90): p.lathe('pipe', [(.050, .0), (.050, .016), (.044, .022), (.012, .025), (.002, .025)], n=n + 6)
    p.path('pipe', [(-.42, y + .01, .29), (-.42, y + .01, .215), (-.42, -.03, .19)], .016, n=n, bend=.02)
    for x, z in ((-1.1, .348), (-.62, .306), (-.20, .269)): p.path('pipe', [(x, -.002, z + .045), (x, y - .012, z + .026), (x, y - .012, z - .018), (x, -.002, z - .035)], .004, n=m, bend=.02)
    for z in (.10, .30): p.path('pipe', [(.165, -.002, z), (.20, y - .028, z), (.235, -.002, z)], .004, n=m, bend=.02)
    # 가로관에서 갈라진 짧은 관 둘
    for x, z, h in ((-.86, .329, .10), (-.32, .283, -.085)):
        yy = y + .012; p.path('pipe', [(x, yy, z), (x, yy, z + h)], .017, n=n); p.lathe_at('pipe', x, yy, min(z, z + h) if h < 0 else z + h - .03, [(.017, 0), (.022, .003), (.022, .028), (.012, .032)], n); p.lathe_at('pipe', x, yy, z - .026, [(.020, 0), (.025, .004), (.025, .048), (.020, .052)], n)


@prop('school_vent_elbow', '벽을 뚫고 나온 스테인리스 배기관. 둥근 받침과 주름진 굽이. 지름 0.10 m. z 의 0 은 받침 가운데')
def _(p, far):
    n = 14 if far else 32; p.mat('steel', '#ffffff', .30, .65, tex=paint('#9b9c98', 831, 128, streak=.3, dirt=.35, rust=.10)); p.mat('dark', '#101112', .9); p.mat('putty', '#ffffff', .95, tex=paint('#aaa79b', 832, 128, dirt=.5))
    with p.at(0, 0, 0, pitch=90):
        p.lathe('putty', [(.135, 0), (.128, .008), (.10, .012)], n=n, cap1=False); p.lathe('steel', [(.108, .006), (.110, .012), (.104, .018), (.062, .024), (.056, .036), (.050, .04)], n=n, cap0=False, cap1=False)
    A = np.linspace(0, math.radians(82), 5 if far else 11); R = .085; pts = [(0, -.02, 0), (0, -.055, 0)] + [(0, -.055 - R * math.sin(a), -R + R * math.cos(a)) for a in A[1:]]; e = np.array(pts[-1]); d = np.array((0, -math.cos(A[-1]), -math.sin(A[-1]))); pts += [tuple(e + d * .13)]
    p.path('steel', pts, .046, n=n, bend=0, steps=2, caps=False)
    if not far:
        for a in A[1:]: c = np.array((0, -.055 - R * math.sin(a), -R + R * math.cos(a))); t = np.array((0, -math.cos(a), -math.sin(a))); p.path('steel', [c - t * .004, c + t * .004], .0495, n=n)
    for k in (.03, .07, .118): p.path('steel', [e + d * (k - .004), e + d * (k + .004)], .0495, n=n)
    p.path('dark', [e + d * .125, e + d * .1305], .043, n=n)


@prop('school_chimney', '처마 옆으로 솟은 배기 굴뚝. 높이 2.55 m, 지름 0.13 m. 짙은 풀빛 갓과 아래쪽 굽이')
def _(p, far):
    n = 14 if far else 34; m = 5 if far else 9; r = .062; p.mat('pipe', '#ffffff', .6, tex=paint('#8b8378', 841, 512, streak=.5, dirt=.7, rust=.12)); p.mat('cap', '#ffffff', .5, tex=paint('#3d564b', 842, 256, streak=.35, dirt=.4)); p.mat('band', '#ffffff', .5, .3, tex=paint('#565650', 843, 128, rust=.5)); p.mat('dark', '#101112', .9)
    p.path('pipe', [(0, .14, .0), (0, .0, .16), (0, 0, .4)], r, n=n, bend=.10); p.lathe('pipe', [(r, .36), (r + .006, .365), (r + .006, .46), (r, .47), (r, 1.28), (r + .006, 1.29), (r + .006, 1.38), (r, 1.39), (r, 2.16)], n=n, cap0=False, cap1=False)
    p.lathe('cap', [(r + .002, 2.10), (.094, 2.115), (.100, 2.13), (.100, 2.36), (.092, 2.375), (.092, 2.395), (.112, 2.40), (.116, 2.41), (.116, 2.475), (.108, 2.49), (.060, 2.515), (.004, 2.52)], n=n, cap0=False, cap1=False)
    p.lathe('dark', [(.093, 2.378), (.093, 2.394)], n=n, cap0=False, cap1=False)
    for z in (.70, 1.75):
        p.lathe('band', [(r + .001, z - .014), (r + .005, z - .014), (r + .005, z + .014), (r + .001, z + .014)], n=n, cap0=False, cap1=False); p.path('band', [(0, r, z), (0, .24, z - .05)], .007, n=m)
        if not far: bolt(p, 'band', (.0, -r - .006, z), .006)
    if not far: p.path('band', [(.05, .04, 1.74), (.35, .5, .9)], .0022, n=4); p.path('band', [(-.05, .04, 1.74), (-.35, .5, .9)], .0022, n=4)


@prop('school_drain_cream', '처마에서 내려오는 굵은 크림색 홈통. 높이 2.9 m, 지름 0.11 m. 굽이 둘과 이음 고리, 아래쪽은 새로 간 흰 관')
def _(p, far):
    n = 14 if far else 34; m = 5 if far else 9; r = .052; y = -.075; p.mat('old', '#ffffff', .55, tex=paint('#9f998b', 851, 512, streak=.12, dirt=.45, rust=.12)); p.mat('new', '#ffffff', .5, tex=paint('#b4b2a9', 852, 256, streak=.12, dirt=.35)); p.mat('band', '#ffffff', .6, tex=paint('#6d6555', 853, 128, dirt=.6, rust=.3))
    top = [(0, -.62, 2.92), (0, -.62, 2.78), (0, y, 2.22), (0, y, 2.0)]; p.path('old', top, r, n=n, bend=.09); p.lathe_at('old', 0, y, 1.05, [(r, 0), (r, 1.0)], n); p.lathe_at('new', 0, y, 0, [(r + .004, 0), (r + .004, 1.10), (r + .009, 1.105), (r + .009, 1.19), (r + .002, 1.20)], n)
    a, b = np.array(top[1]), np.array(top[2]); d = (b - a) / np.linalg.norm(b - a)
    for c, t in ((a + d * .10, d), (a + d * .17, d), (b - d * .11, d), (np.array((0, y, 2.05)), Z), (np.array((0, -.62, 2.86)), Z)): p.path('old', [c - t * .022, c + t * .022], r + .006, n=n); p.path('band', [c + t * .022, c + t * .026], r + .004, n=n)
    for z in (.55, 1.62):
        p.lathe_at('band', 0, y, z - .012, [(r + .005, 0), (r + .009, 0), (r + .009, .024), (r + .005, .024)], n)
        for x in (-1, 1): p.path('band', [(x * (r + .006), y, z), (x * (r + .012), y + .03, z), (x * (r + .012), -.002, z)], .005, n=m, bend=.01)


@prop('school_outlet', '벽 위의 바깥 콘센트와 창 옆으로 늘어진 회색 전선. 폭 0.75 m. z 의 0 은 콘센트 가운데')
def _(p, far):
    s = 1 if far else 3; m = 5 if far else 10; k = 6 if far else 16; p.mat('box', '#ffffff', .45, tex=paint('#77756c', 861, 128, streak=.3, dirt=.4)); p.mat('dark', '#202224', .6); p.mat('cable', '#7d8183', .55)
    p.rbox('box', -.045, .045, -.030, 0, -.085, .085, r=.007, seg=s); p.rbox('box', -.038, .038, -.060, -.026, -.02, .078, r=.012, seg=s); p.rbox('dark', -.028, .028, -.050, -.028, -.052, -.018, r=.004, seg=1); p.path('dark', [(.0, -.045, -.03), (.0, -.05, -.085)], .011, n=m)
    p.path('cable', [(0, -.05, -.08), (.02, -.05, -.20), (-.03, -.035, -.33), (-.16, -.02, -.43), (-.34, -.02, -.42), (-.52, -.03, -.36), (-.60, -.02, -.34)], .0065, n=m, bend=.10)
    p.path('cable', [(-.16, -.022, -.43), (-.26, -.04, -.47), (-.40, -.04, -.43), (-.44, -.03, -.36), (-.36, -.03, -.33), (-.24, -.03, -.37), (-.20, -.025, -.42)], .006, n=m, bend=.07)


# ---------------------------------------------------------------- 자전거 자리
@prop('school_bike_tarp', '앞바구니에 남색 방수포를 덮은 자전거. 길이 1.80 m. 색을 주면 차체에 곱한다')
def _(p, far):
    PROPS['bike_city'][0](p, far); p.mat('navy', '#ffffff', .50, tex=cloth('#1d2d4b', 871, .22), double=True)
    high = lambda x: 1.09 - .06 * smooth(x, .60, .90) - .07 * smooth(x, .30, .14) + .015 * math.sin(17 * x); wide = lambda x: .275; low = lambda a: .52 + .09 * math.sin(2 * a + .7) + .06 * math.sin(5 * a)
    cover(p, 'navy', .14, .93, wide, high, low, 40 if far else 132, 8 if far else 26, 872, .040, 11, lambda x, y: .04 * math.exp(-((x - .3) / .07) ** 2 - ((abs(y) - .2) / .06) ** 2), 3.2)
    # 뒤 짐받이에 묶은 녹슨 철망 바구니와 헌 신문 뭉치, 손잡이에 걸린 지팡이
    p.mat('wire', '#6a4a37', .8, .2); p.mat('paper', '#ffffff', .95, tex=paint('#a9a08c', 873, 128, streak=.1, dirt=.7)); p.mat('rag', '#ffffff', .95, tex=cloth('#7f6f62', 874, .3, 128), double=True); p.mat('cane', '#5a3020', .45); w = .0032; m = 4 if far else 6
    x0, x1, z0, z1 = -.86, -.40, .757, .985; flare = lambda z: 1 + .16 * (z - z0) / (z1 - z0); cx = (x0 + x1) / 2; hx = (x1 - x0) / 2; hy = .165
    loop = lambda z: [(cx + a * hx * flare(z), b * hy * flare(z), z + .006 * math.sin(7 * a + 3 * b)) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1), (-1, -1))]
    for z, q in ((z0, w), (z0 + .075, w * .8), (z0 + .15, w * .8), (z1, .0055)): p.path('wire', loop(z), q, n=m, bend=.02)
    kx, ky = (5, 4) if far else (11, 8)
    for k in range(kx):
        x = cx + hx * (2 * k / (kx - 1) - 1); t = cx + (x - cx) * flare(z1)
        p.path('wire', [(t, -hy * flare(z1), z1), (x, -hy, z0), (x, hy, z0), (t, hy * flare(z1), z1)], w * .75, n=m, bend=.01)
    for k in range(ky):
        y = hy * (2 * k / (ky - 1) - 1); t = y * flare(z1); p.path('wire', [(cx - hx * flare(z1), t, z1), (x0, y, z0), (x1, y, z0), (cx + hx * flare(z1), t, z1)], w * .75, n=m, bend=.01)
    for k in range(5):
        with p.at(cx - .05 + .012 * (k % 2), .01 * (k % 3 - 1), z0 + .008 + .026 * k, yaw=4 * math.sin(k * 2.7)): p.rbox('paper', -.15, .15, -.115, .115, 0, .022, r=.006, seg=1)
    cover(p, 'rag', cx - .02, cx + .26, lambda x: .10, lambda x: z0 + .20 + .02 * math.sin(30 * x), lambda a: z0 + .07 + .04 * math.sin(3 * a), 18 if far else 40, 4 if far else 9, 875, .022, 7)
    p.path('cane', [(.17, .262, .60), (.155, .275, 1.00), (.150, .277, 1.035), (.115, .279, 1.055), (.080, .281, 1.035), (.075, .283, .985)], .0095, n=7 if far else 12, bend=.03)


@prop('school_tin_screen', '녹슨 갈색 골함석 가림판과 기둥, 콘크리트 토막. 폭 0.46 m, 높이 1.95 m')
def _(p, far):
    s = 1 if far else 2; p.mat('tin', '#ffffff', .75, .1, tex=paint('#5d3f2b', 881, 512, streak=.6, rust=.30, dirt=.5, fade=.14), double=True); p.mat('post', '#ffffff', .9, tex=wood('#54402f', 882, 128, 512, grey=.3)); p.mat('conc', '#ffffff', .95, tex=paint('#8a8880', 883, 128, streak=.3, dirt=.6)); p.mat('nail', '#5b534b', .5, .4)
    p.rbox('conc', -.26, .26, -.07, .07, 0, .34, r=.010, seg=s)
    with p.at(-.055, -.035, .28, roll=-.7): rib(p, 'tin', .34, 1.62, 5 if far else 11, .008, 2)
    with p.at(.13, -.050, .24, roll=.8): rib(p, 'tin', .20, 1.68, 3 if far else 6, .008, 2)
    for x in (-.20, .21): p.rbox('post', x - .028, x + .028, -.022, .034, .30, 1.98, r=.004, seg=1)
    for z in (.62, 1.62): p.rbox('post', -.22, .23, -.018, .012, z - .025, z + .025, r=.003, seg=1)
    if not far:
        for x in (-.18, -.05, .07, .17):
            for z in (.62, 1.62): bolt(p, 'nail', (x, -.066, z), .005)


@prop('school_tin_lean', '벽에 기대 세운 짙은 갈색 골판. 폭 0.56 m, 길이 2.15 m. 뒤로 14도 눕고 벽은 y=0.52')
def _(p, far):
    p.mat('panel', '#ffffff', .5, .05, tex=paint('#3b322c', 891, 512, streak=.45, dirt=.45, fade=.10), double=True); p.mat('edge', '#2a2420', .7)
    with p.at(0, 0, .0, pitch=-14): rib(p, 'panel', .56, 2.15, 7 if far else 15, .009, 2 if far else 8, .02)
    with p.at(.05, .035, 0, pitch=-14, roll=2): rib(p, 'panel', .52, 2.02, 6 if far else 13, .009, 2)


@prop('school_boards', '벽에 기대 둔 낡은 널빤지 넷. 폭 0.65 m, 길이 1.9 m. 벽은 y=0.42')
def _(p, far):
    s = 1 if far else 2; rng = np.random.default_rng(901)
    for i, (x, L, w, a, c) in enumerate(((-.20, 1.92, .150, 1.5, '#5b4a3b'), (-.02, 1.70, .125, -2.2, '#6d5a45'), (.13, 1.84, .170, 2.8, '#473a30'), (.27, 1.55, .100, -1.0, '#77664f'))):
        p.mat(f'board{i}', '#ffffff', .95, tex=wood(c, 902 + i, 128, 512, grey=.35))
        with p.at(x, .03 * (i % 2) - .02, .0, pitch=-12.2 + .5 * i, roll=a): p.rbox(f'board{i}', -w / 2, w / 2, -.013, .013, 0, L, r=.004, seg=s)


@prop('school_ride_toy', '아이가 타고 노는 노란 차. 흰 운전대, 검은 바퀴 넷. 길이 0.62 m, 높이 0.42 m. 앞은 +x')
def _(p, far):
    n = 14 if far else 34; m = 6 if far else 12; s = 1 if far else 3; p.mat('body', '#ffffff', .45, tex=paint('#b98a22', 911, 256, streak=.2, dirt=.55, edge=0, fade=.15)); p.mat('white', '#ffffff', .5, tex=paint('#c9c5b6', 912, 128, streak=.1, dirt=.4)); p.mat('black', '#1d1d1e', .8); p.mat('red', '#ffffff', .5, tex=paint('#9c3527', 913, 128, dirt=.4, fade=.2))
    p.loft('body', [oval((x, 0, z), Y, Z, w, h, n, 3.2) for x, w, h, z in ((-.30, .06, .03, .15), (-.285, .105, .055, .15), (-.20, .125, .070, .155), (-.05, .110, .060, .150), (.05, .115, .070, .155), (.14, .130, .095, .175), (.24, .130, .085, .165), (.29, .105, .060, .150), (.305, .05, .03, .148))])
    p.loft('red', [oval((-.14 + dx, 0, z), X, Y, d, w, n, 3) for z, d, w, dx in ((.20, .10, .085, 0), (.225, .115, .095, 0), (.240, .105, .088, 0), (.246, .06, .05, 0))]); p.loft('body', [oval((-.265 + dx, 0, z), X, Y, d, w, n, 3) for z, d, w, dx in ((.18, .030, .10, 0), (.30, .026, .11, -.015), (.345, .020, .09, -.022), (.36, .008, .05, -.024))])
    with p.at(.115, 0, .25, pitch=0, yaw=0):
        p.path('white', [(0, 0, 0), (-.045, 0, .115)], .013, n=m)
        with p.at(-.048, 0, .122, yaw=90, pitch=22): p.ring('white', (0, 0, 0), .085, .013, axis='z', n=n, m=m); p.lathe('white', [(.030, -.012), (.032, .006), (.020, .014)], n=n); [p.path('white', [(0, 0, 0), (.08 * math.cos(a), .08 * math.sin(a), 0)], .009, n=m) for a in (.5, 2.64, 4.71)]
    for x in (-.19, .20):
        p.seg('black', (x, -.12, .085), (x, .12, .085), .008, n=m)
        for y in (-1, 1):
            with p.at(x, y * .140, .085, pitch=90): p.lathe('black', [(.055, -.024), (.080, -.022), (.085, -.012), (.085, .012), (.080, .022), (.055, .024)], n=n); p.lathe('white', [(.040, -.0275), (.040, .0275)], n=n)
    for y in (-.075, .075):
        with p.at(.292, y, .175, yaw=90, pitch=90): p.lathe('white', [(.026, -.01), (.026, .010), (.018, .016), (.002, .018)], n=n)


@prop('school_water_pipe', '벽을 지나는 회색 수도관. 밸브 묶음과 노란 손잡이, 고정쇠. 폭 1.35 m. z 의 0 은 가로관')
def _(p, far):
    n = 8 if far else 18; m = 5 if far else 8; y = -.055; p.mat('pipe', '#ffffff', .5, .1, tex=paint('#6d747a', 921, 256, streak=.25, dirt=.45)); p.mat('brass', '#ffffff', .4, .5, tex=paint('#7e7657', 922, 128, dirt=.4)); p.mat('yellow', '#b8962b', .5); p.mat('zinc', '#ffffff', .5, .3, tex=paint('#6d6b64', 923, 128, rust=.5)); p.mat('cord', '#a34a35', .7)
    p.path('pipe', [(-.42, y, 0), (.66, y, .10), (.66, y, -.80)], .0165, n=n, bend=.04); p.path('pipe', [(-.42, y, .06), (-.42, y, -.24)], .0165, n=n); p.path('pipe', [(-.42, y, -.07), (-.24, y, -.055), (-.24, y, -.20)], .0145, n=n, bend=.03)
    for x, z in ((-.42, 0), (-.42, -.07), (-.24, -.055), (.66, .10)): p.lathe_at('pipe', x, y, z - .026, [(.014, 0), (.024, .004), (.024, .048), (.014, .052)], n)
    for x, z in ((-.42, -.24), (-.24, -.20)): p.lathe_at('brass', x, y, z - .02, [(.008, -.012), (.021, -.008), (.021, .016), (.026, .02), (.026, .034), (.016, .038)], n)
    p.rbox('yellow', -.045, .045, y - .045, y - .018, .026, .052, r=.006, seg=1 if far else 3); p.path('cord', droop((0, y - .03, .03), (.13, y - .02, .04), .19, 5 if far else 14), .0028, n=4, bend=0, steps=2)
    for x, z in ((-.62 + .3, .009), (.30, .067)): p.path('zinc', [(x, -.002, z - .035), (x, y - .019, z - .012), (x, y - .019, z + .014), (x, -.002, z + .035)], .0035, n=m, bend=.012)
    p.path('zinc', [(.64, -.002, -.45), (.66, y - .019, -.45), (.68, -.002, -.45)], .0035, n=m, bend=.012)


@prop('school_rust_cans', '낮은 널빤지 받침에 늘어선 녹슨 깡통 넷. 하나는 넘어졌다. 폭 1.4 m, 높이 0.57 m')
def _(p, far):
    n = 14 if far else 34
    p.mat('plank', '#ffffff', .9, tex=wood('#7d7467', 936)); p.mat('block', '#ffffff', .95, tex=paint('#8d8a82', 937, 256, streak=.2, dirt=.6)); L = .30
    for x in (-.52, .50): p.rbox('block', x - .10, x + .10, -.17, .17, 0, L - .035, r=.008, seg=1)
    for y, d in ((-.105, .0), (.10, .02)): p.rbox('plank', -.72 + d, .70 + d, y - .098, y + .098, L - .035, L, r=.004, seg=1)
    for i, (x, y, r, h, c) in enumerate(((-.45, .02, .125, .27, '#6b4a36'), (-.13, -.03, .115, .22, '#7a5238'), (.16, .04, .110, .25, '#8a6a4a'))):
        p.mat(f'can{i}', '#ffffff', .8, .2, tex=paint(c, 931 + i, 256, streak=.7, rust=.9, dirt=.5), double=True)
        with p.at(x, y, L, yaw=i * 50): p.lathe(f'can{i}', [(r, 0), (r + .003, .004), (r, .010), (r, h * .33), (r + .004, h * .34), (r, h * .36), (r, h * .66), (r + .004, h * .67), (r, h * .69), (r, h - .008), (r + .004, h), (r - .003, h), (r - .005, h - .03)], n=n, cap1=False); soil(p, r - .006, h - .035)
    p.mat('can3', '#ffffff', .8, .2, tex=paint('#a2662f', 935, 256, streak=.5, rust=.9, dirt=.4), double=True)
    with p.at(.46, -.02, L + .095, yaw=25, pitch=90): p.lathe('can3', [(.092, -.12), (.095, -.115), (.092, -.105), (.092, .10), (.096, .108), (.090, .110)], n=n, cap1=False)


@prop('school_lid_square', '바닥의 녹슨 네모 쇠뚜껑. 0.34 m. 마름모 무늬와 손잡이 홈. z 의 0 은 길바닥')
def _(p, far):
    p.mat('iron', '#ffffff', .6, .3, tex=paint('#5a4538', 941, 256, streak=0, rust=.8, dirt=.6)); p.mat('conc', '#ffffff', .95, tex=paint('#85827a', 942, 128, streak=0, dirt=.6)); p.mat('dark', '#121110', 1.); p.rbox('conc', -.215, .215, -.215, .215, -.05, .003, r=.004, seg=1); p.rbox('iron', -.17, .17, -.17, .17, -.03, .007, r=.004, seg=1)
    if far: return
    for i in range(9):
        for j in range(9):
            t = 45 if (i + j) % 2 else -45
            with p.at(-.138 + .0345 * i, -.138 + .0345 * j, .0068, yaw=t): p.rbox('iron', -.012, .012, -.0028, .0028, 0, .0022, r=.001, seg=1)
    for x in (-.12, .12): p.rbox('dark', x - .016, x + .016, -.006, .006, .005, .0095, r=.002, seg=1)


# ---------------------------------------------------------------- 자전거 자리의 묵은 잡동사니
@prop('school_slats', '비바람에 닳은 깔판. 폭 1.7 m, 깊이 0.95 m, 윗면 높이 0.055 m. 널이 들쭉날쭉하고 하나는 부러졌다')
def _(p, far):
    rng = np.random.default_rng(941); tones = ('#554b40', '#463c33', '#63594d', '#3d342d'); x = -.83
    for k, c in enumerate(tones): p.mat(f'slat{k}', '#ffffff', .95, tex=wood(c, 942 + k, 128, 512, grey=.5, dirt=.5))
    for y in (-.34, .02, .36): p.rbox('slat3', -.84, .84, y - .03, y + .03, 0, .033, r=.003, seg=1)
    k = 0
    while x < .80:
        w = rng.uniform(.070, .125); a, b = -.46 + rng.uniform(-.03, .05), .46 + rng.uniform(-.06, .03); b = .06 if k == 5 else b; t = rng.uniform(.015, .021)
        with p.at(x + w / 2, 0, .033, yaw=rng.uniform(-1.6, 1.6), roll=rng.uniform(-1.5, 1.5)): p.rbox(f'slat{k * 7 % 4}', -w / 2, w / 2, a, b, 0, t, r=.004, seg=1 if far else 2)
        x += w + rng.uniform(.008, .030); k += 1
    with p.at(-.05, .30, .040, yaw=17, pitch=3): p.rbox('slat1', -.045, .045, -.17, .16, 0, .017, r=.004, seg=1)


@prop('school_tin_back', '벽에 덧댄 잿빛 골함석 두 장과 각목 틀. 폭 0.62 m, 높이 1.85 m')
def _(p, far):
    s = 1 if far else 2; p.mat('zinc', '#ffffff', .6, .2, tex=paint('#767b7b', 951, 512, streak=.5, rust=.40, dirt=.55, fade=.05), double=True); p.mat('frame', '#ffffff', .95, tex=wood('#4a3a2e', 952, 128, 512, grey=.35))
    with p.at(.01, -.030, .02, roll=.8): rib(p, 'zinc', .56, 1.02, 7 if far else 15, .008, 2)
    with p.at(-.02, -.044, .92, roll=-1.2): rib(p, 'zinc', .54, .90, 7 if far else 14, .008, 2)
    for x in (-.29, .29): p.rbox('frame', x - .022, x + .022, -.022, -.001, 0, 1.85, r=.004, seg=s)
    for z in (.95, 1.80): p.rbox('frame', -.31, .31, -.075, -.052, z - .022, z + .022, r=.004, seg=s)


@prop('school_rag_rope', '벽 못에 걸어 둔 헌 천과 새끼줄 타래. 폭 0.2 m, 길이 0.85 m. z 의 0 은 못')
def _(p, far):
    rng = np.random.default_rng(961); p.mat('rag', '#ffffff', .95, tex=cloth('#8b7c62', 962, .3, 256), double=True); p.mat('rope', '#ffffff', .95, tex=paint('#77684c', 963, 128, streak=.3, dirt=.6)); p.mat('nail', '#4d443d', .6, .5); n = 10 if far else 22
    p.seg('nail', (0, .002, 0), (0, -.07, .012), .004, n=6)
    p.loft('rag', [np.array([(cx + (w + .010 * math.sin(3 * a + z * 9)) * math.cos(a), -.040 + (d + .007 * math.sin(4 * a + z * 13)) * math.sin(a), z) for a in np.linspace(0, 2 * math.pi, n + 1)[:-1]]) for z, cx, w, d in ((.012, 0, .006, .006), (-.02, 0, .026, .020), (-.10, .004, .045, .026), (-.26, .008, .050, .030), (-.45, .0, .062, .034), (-.62, -.010, .056, .030), (-.70, -.014, .066, .032), (-.72, -.014, .040, .015))][::-1])
    for k in range(3 if far else 7):
        L = .62 + .20 * rng.random(); d = .020 + .012 * k; x = .05 + .008 * k; a = rng.uniform(-.02, .02); p.path('rope', [(0, -.055 - .002 * k, .004), (x, -.05, -.10), (x + a, -.045, -L + .08), (x - d, -.045, -L), (x - 2 * d, -.050, -L + .08), (-.01, -.058, -.10), (0, -.055 - .002 * k, .004)], .0065, n=5 if far else 7, bend=.05)


@prop('school_umbrella', '반쯤 접힌 헌 파란 우산. 길이 0.86 m. 세워서 기대 쓴다')
def _(p, far):
    p.mat('blue', '#ffffff', .6, tex=cloth('#2f6384', 971, .3, 256), double=True); p.mat('steel', '#6d6a66', .5, .5); p.mat('grip', '#2a2624', .6); n = 24 if far else 64
    p.seg('steel', (0, 0, .06), (0, 0, .86), .0045, n=7); p.path('grip', [(0, 0, .74), (0, 0, .84), (.012, 0, .875), (.045, 0, .875), (.058, 0, .84)], .010, n=8 if far else 12, bend=.02)
    ring = lambda z, q, k, lift: np.array([((q * (1 - k * abs(math.sin(4 * a)) ** .7)) * math.cos(a), (q * (1 - k * abs(math.sin(4 * a)) ** .7)) * math.sin(a), z + lift * abs(math.sin(4 * a))) for a in np.linspace(0, 2 * math.pi, n + 1)[:-1]])
    p.loft('blue', [ring(z, q, k, l) for z, q, k, l in ((.08, .004, 0, 0), (.10, .022, .1, 0), (.22, .055, .35, .01), (.40, .090, .5, .02), (.55, .118, .55, .04), (.60, .125, .55, .06))])
    for k in range(8): a = k * math.pi / 4; p.path('steel', [(0, 0, .10), (.118 * math.cos(a), .118 * math.sin(a), .55), (.129 * math.cos(a), .129 * math.sin(a), .625)], .0022, n=4)


@prop('school_old_tools', '벽에 기댄 녹슨 삽과 괭이, 갈색 널빤지. 폭 0.5 m, 높이 1.05 m. 벽은 y=0.24')
def _(p, far):
    n = 7 if far else 12; s = 1 if far else 2; p.mat('shaft', '#ffffff', .85, tex=wood('#6b5238', 981, 64, 256, grey=.3)); p.mat('iron', '#ffffff', .85, .2, tex=paint('#5b3a2a', 982, 256, streak=.4, rust=.8, dirt=.4), double=True); p.mat('board', '#ffffff', .95, tex=wood('#543726', 983, 128, 512, grey=.2, dirt=.5))
    with p.at(.12, .02, 0, pitch=-12, roll=-2): p.rbox('board', -.12, .12, -.012, .012, 0, .78, r=.004, seg=s)
    # 자루를 아래로 세운 삽: 날이 위로 간다.
    with p.at(-.12, -.03, 0, pitch=-11, roll=3):
        p.seg('shaft', (0, 0, 0), (0, 0, .78), .0145, n=n); p.lathe_at('iron', 0, 0, .72, [(.017, 0), (.022, .01), (.018, .12), (.006, .15)], n)
        p.loft('iron', [oval((0, .012 - .03 * math.sin(3.1 * t), .80 + .25 * t), X, Y, w, .0035, 12 if far else 26, 2.4) for t, w in ((0, .035), (.08, .088), (.35, .098), (.65, .092), (.85, .066), (1., .012))])
    with p.at(.02, -.05, 0, pitch=-13, roll=-4):
        p.seg('shaft', (0, 0, 0), (0, 0, .98), .013, n=n); p.lathe_at('iron', 0, 0, .925, [(.016, 0), (.024, .004), (.024, .040), (.016, .044)], n); p.path('iron', [(0, -.015, .945), (0, -.09, .950), (0, -.15, .90)], .009, n=n, bend=.04); p.rbox('iron', -.055, .055, -.158, -.150, .79, .91, r=.003, seg=1)


@prop('school_pail', '볕에 누렇게 바랜 플라스틱 들통. 지름 0.28 m, 높이 0.33 m')
def _(p, far):
    n = 18 if far else 44; p.mat('pail', '#ffffff', .55, tex=paint('#98936f', 991, 256, streak=.6, dirt=.9), double=True); p.mat('steel', '#7a6a5c', .5, .4)
    p.lathe('pail', [(.098, 0), (.102, .004), (.106, .03), (.131, .285), (.139, .288), (.141, .322), (.137, .328), (.129, .322), (.103, .02), (.002, .016)], n=n)
    for x in (-1, 1): p.rbox('pail', x * .142 - .010, x * .142 + .010, -.016, .016, .270, .312, r=.004, seg=1)
    p.path('steel', [(-.146, 0, .295), (-.13, -.075, .272), (-.06, -.142, .255), (.06, -.142, .255), (.13, -.075, .272), (.146, 0, .295)], .0028, n=6, bend=.05)


@prop('school_blue_sack', '물건을 담아 묶은 파란 비닐 자루. 폭 0.42 m, 높이 0.34 m')
def _(p, far):
    p.mat('sack', '#ffffff', .35, tex=cloth('#255a86', 995, .28, 256), double=True); p.mat('cord', '#b7b09c', .9)
    cover(p, 'sack', -.21, .21, lambda x: .125, lambda x: .29 + .02 * math.sin(14 * x) + .05 * math.exp(-((x - .04) / .06) ** 2), lambda a: .004, 28 if far else 72, 6 if far else 18, 996, .026, 9, None, 3.)
    p.path('cord', [(.04 + .035 * math.cos(a), .03 * math.sin(a), .325 + .004 * math.sin(3 * a)) for a in np.linspace(0, 6.6, 9 if far else 20)], .004, n=5)
