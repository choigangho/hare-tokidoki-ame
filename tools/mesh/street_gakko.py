"""학교 동쪽 골목(N130·N126·N120·N117)의 소품. 녹슨 철망 틀, 처마 홈통과 물받이 통, 계량기와 온수기, 벽을 도는 배관, 개수대 둘레의 살림.
글과 문양은 모두 지어냈다. 벽에 다는 것은 벽면이 y=0, 앞이 -y 다."""
import math
import numpy as np
from PIL import Image, ImageDraw
from street_garden import blur
from street_lib import noise, oval, paint, prop, supersample
from street_mouth import column, word
from street_plants import Plant
from street_signs import wear

X, Y, Z = np.eye(3)
IVORY, BROWN, GREY = '#b9b196', '#3f332c', '#8f918c'


def art(p, name, size, draw, seed, sun=.10, dirt=.25, chips=.0, rough=.6):
    p.mat(name, '#ffffff', rough, tex=wear(supersample(size, draw, 2), seed, sun, dirt, chips))


def bolt(p, mat, at, r, way=90):
    with p.at(*at, pitch=way): p.lathe(mat, [(r * 1.5, 0), (r * 1.5, .002), (r, .003), (r, r * 1.1), (r * .6, r * 1.4)], n=6)


def skin(p, mat, rows, smooth=True, u=1., v=1.):
    """줄마다 점 수가 같은 면. rows[i][j] 는 (x, y, z)."""
    a, b = len(rows), len(rows[0]); V = [q for r in rows for q in r]; UV = [(u * i / (a - 1), v * j / (b - 1)) for i in range(a) for j in range(b)]; F = []
    for i in range(a - 1):
        for j in range(b - 1): k = i * b + j; F += [k, k + 1, k + b + 1, k, k + b + 1, k + b]
    p.add(mat, V, F, UV, smooth=smooth)


def elbowed(p, mat, pts, r, n, sleeve=None, bend=None):
    """관. sleeve 를 주면 꺾이는 자리마다 이음 소매를 끼운다."""
    p.path(mat, pts, r, n=n, bend=r * 1.6 if bend is None else bend, steps=3 if p.far else 7)
    if p.far or not sleeve: return
    for i in range(1, len(pts) - 1):
        c = np.array(pts[i], float)
        for q in (pts[i - 1], pts[i + 1]):
            d = np.array(q, float) - c; L = np.linalg.norm(d); d /= L; s = r * 1.9
            if L > s + .05: p.seg(sleeve, c + d * s, c + d * (s + min(.035, r * 1.2)), r * 1.16, n=n)


def saddle(p, mat, at, r, along, n=8):
    """벽에 관을 잡는 말굽 쇠. along 은 관이 뻗는 쪽('x'·'z')."""
    x, y, z = at; pts = []
    for a in np.linspace(-90, 90, 7):
        s, c = math.sin(math.radians(a)) * r * 1.12, -math.cos(math.radians(a)) * r * 1.12 + y; pts.append((x, c, z + s) if along == 'x' else (x + s, c, z))
    wall = [(x, -.002, z - r * 1.12) if along == 'x' else (x - r * 1.12, -.002, z)] + pts + [(x, -.002, z + r * 1.12) if along == 'x' else (x + r * 1.12, -.002, z)]
    p.path(mat, wall, .0045, n=n // 2 + 2, bend=.004)
    if not p.far: bolt(p, mat, ((x, -.003, z + r * 1.12 + .016) if along == 'x' else (x + r * 1.12 + .016, -.003, z)), .004)


# ---------------------------------------------------------------- 옹벽 위 철망 틀

W, H = 1.80, 1.28


def frame_mats(p, tone, rust, seed):
    p.mat('paint', '#ffffff', .55, .10, tex=paint(tone, seed, 256, streak=.30, rust=rust, dirt=.35, edge=.10)); p.mat('rail', '#ffffff', .55, .10, tex=paint(tone, seed + 1, 512, streak=.25, rust=rust * .8, dirt=.3, edge=.12)); p.mat('rust', '#ffffff', .9, tex=paint('#4a3226', seed + 2, 128, streak=.3, rust=.6))
    p.mat('mortar', '#ffffff', .95, tex=paint('#77756d', seed + 3, 128, dirt=.5, streak=0))


def fence(p, far, tone, rust, seed, rails=True):
    """ㄱ자 철로 짠 틀 한 칸. 왼쪽 끝에 기둥이 있다. 골목 쪽(-y)에 띠쇠가 온다."""
    p.far = far; frame_mats(p, tone, rust, seed); x = -W / 2; t = .005
    p.box('paint', x - .024, x + .024, -.024, -.024 + t, -.06, H, fit=('-y', '+y')); p.box('paint', x - .024, x - .024 + t, -.019, .024, -.06, H, fit=('-x', '+x'))
    p.box('rust', x - .0245, x + .0245, -.0245, -.0240 + t + .0005, -.02, .035); p.box('mortar', x - .045, x + .045, -.045, .045, -.05, .004)
    if not rails: return
    for z in (.185, H - .045):
        p.box('rail', x + .024, W / 2 - .024, -.024, -.019, z - .021, z + .021, fit=('-y', '+y')); p.box('rail', x + .024, W / 2 - .024, -.019, .012, z + .016, z + .021)
        if not far:  # 철망을 누른 볼트와 그 둘레의 녹
            for i in range(6): q = x + .15 + i * .30; bolt(p, 'rust', (q, -.024, z), .0065); p.rbox('rust', q - .009, q + .009, -.0250, -.0238, z - .009, z + .009, r=.004, seg=1)
    if not far:  # 철망 위아래를 꿰는 굵은 철사
        for z in (.215, H * .56, H - .080): p.seg('wire', (x, -.004, z), (W / 2, -.004, z), .0022, n=5, caps=False)


def fence_wire(p, tone): p.mat('wire', tone, .6, .1)


@prop('gakko_fence', '옹벽 위의 옅은 하늘색 철망 틀 한 칸. 철사는 놓는 쪽에서 LineMesh 셰이더로 친다. 폭 1.80 m(로컬 x), 높이 1.28 m. 왼쪽 끝에 기둥이 있어 이어 붙인다')
def _(p, far): fence_wire(p, '#4f7f7a'); fence(p, far, '#8a9ea4', .42, 1801)


@prop('gakko_fence_post', '하늘색 철망 줄의 마지막 기둥. 자리는 gakko_fence 의 왼쪽 끝과 같다')
def _(p, far): fence(p, far, '#8a9ea4', .42, 1801, False)


@prop('gakko_fence_rust', '운동장 모퉁이의 벌겋게 녹슨 철망 틀 한 칸. 크기는 gakko_fence 와 같다')
def _(p, far): fence_wire(p, '#46635a'); fence(p, far, '#5b4a3d', 1.15, 1811)


@prop('gakko_fence_rust_post', '녹슨 철망 줄의 마지막 기둥')
def _(p, far): fence(p, far, '#5b4a3d', 1.15, 1811, False)


@prop('gakko_net_pole', '철망 안쪽에 선 굵은 흰 쇠기둥. 볕이 드는 쪽 절반이 벌겋게 녹슬었다. 높이 5.2 m, 지름 0.11 m')
def _(p, far):
    p.far = far; n = 14 if far else 36; w, h = 256, 1024; rng = np.random.default_rng(1821); u = np.linspace(0, 1, w, endpoint=False)[None]; v = np.linspace(0, 1, h)[:, None]
    f = noise(w, h, 40, rng) * .5 + noise(w, h, 11, rng) * .3 + noise(w, h, 4, rng) * .2; side = .5 + .5 * np.cos((u - .72) * 6.283); m = np.clip((side + (f - .5) * .55 + .35 * np.clip((v - .72) / .28, 0, 1) - .70) * 6, 0, 1)
    a = np.array((158, 160, 152.)) * (.86 + .22 * f)[..., None]; r = np.array((82, 50, 33.)) * (.62 + .75 * f)[..., None]; a = a * (1 - m[..., None]) + r * m[..., None]; p.mat('pole', '#ffffff', .6, .08, tex=Image.fromarray(a.clip(0, 255).astype(np.uint8)))
    p.mat('zinc', '#6f706b', .5, .4); p.mat('mortar', '#ffffff', .95, tex=paint('#7f7c73', 1822, 128, dirt=.6)); p.lathe('pole', [(.055, -.1), (.055, 5.18)], n=n, cap0=False); p.lathe('pole', [(.055, 5.18), (.050, 5.20), (.001, 5.215)], n=n, cap0=False); p.lathe('mortar', [(.12, -.05), (.115, .010), (.058, .022)], n=n, cap0=False)
    for z in (1.42, 3.10, 4.90):
        p.lathe('zinc', [(.055, z - .016), (.059, z - .016), (.059, z + .016), (.055, z + .016)], n=n, cap0=False, cap1=False)
        if not far: p.box('zinc', .056, .082, -.010, .010, z - .015, z + .015); p.seg('zinc', (.070, -.020, z), (.070, .020, z), .005, n=6)
    if not far: bolt(p, 'zinc', (0, -.0545, .16), .008)


@prop('gakko_yellow_brace', '철망을 안쪽에서 받치는 노란 버팀 기둥. 위로 갈수록 철망(-y)에 다가선다. 높이 2.05 m, 밑동이 0.62 m 안쪽')
def _(p, far):
    p.far = far; n = 10 if far else 26; p.mat('gold', '#ffffff', .55, tex=paint('#b98d33', 1831, 512, streak=.35, rust=.55, dirt=.35)); p.mat('rust', '#ffffff', .9, tex=paint('#5a3424', 1832, 128, rust=.5)); p.mat('mortar', '#ffffff', .95, tex=paint('#7f7c73', 1833, 128, dirt=.6))
    a, b = np.array((0, .62, -.08)), np.array((.10, .03, 2.05)); d = b - a; pitch = math.degrees(math.atan2(math.hypot(d[0], d[1]), d[2])); p.seg('gold', a, b, .036, n=n); p.lathe_at('mortar', 0, .60, 0, [(.10, -.05), (.095, .012), (.04, .02)], n)
    for t in (.30, .62, .93): c = a + d * t; e = d / np.linalg.norm(d); p.seg('rust', c - e * .022, c + e * .022, .0395, n=n)
    p.path('rust', [b - Z * .10 + X * .04, (.12, -.02, 1.95), (.02, -.03, 1.95), (.04, .06, 1.93)], .004, n=6, bend=.02)


# ---------------------------------------------------------------- 처마 홈통과 물받이

def channel(p, mat, prof, x0, x1, lip=None):
    """단면(y, z)을 x 로 뽑은 홈통. 안팎이 다 보인다."""
    k = 2 if p.far else 3; skin(p, mat, [[(x, y, z) for y, z in prof] for x in np.linspace(x0, x1, k)], smooth=False, u=2.)


OGEE = [(.0, .115), (.0, .006), (-.012, .0), (-.070, .0), (-.078, .008), (-.078, .030), (-.093, .037), (-.093, .060), (-.104, .067), (-.104, .090), (-.117, .097), (-.117, .119), (-.109, .123), (-.109, .115)]


@prop('gakko_gutter_brown', '갈색 각진 처마 홈통 한 토막. 단이 진 앞면과 받침쇠. 길이 1.00 m(로컬 x)라 늘리거나 이어 쓴다. 높이 0.12 m')
def _(p, far):
    p.far = far; p.mat('brown', '#ffffff', .42, tex=paint('#39322e', 1841, 512, streak=.05, dirt=.16, edge=.02), double=True); p.mat('iron', '#ffffff', .6, .3, tex=paint('#4a3f37', 1842, 128, rust=.5)); p.mat('silt', '#ffffff', 1., tex=paint('#4d4738', 1843, 128, streak=0, dirt=.4)); channel(p, 'brown', OGEE, -.5, .5)
    p.box('silt', -.5, .5, -.074, -.002, .004, .022, skip=('-x', '+x'))
    for x in (-.26, .26): p.path('iron', [(x, .03, .124), (x, -.050, .124), (x, -.106, .126)], .004, n=4, bend=.005); p.path('iron', [(x, .01, -.004), (x, -.074, -.004), (x, -.082, .010)], .004, n=4, bend=.005)


@prop('gakko_rainhead_brown', '문양을 찍은 갈색 물받이 통과 꺾여 내려가는 선홈통. 통 윗면이 z=0 이고 관은 2.55 m 내려간다. 통은 벽에서 0.55 m 앞, 관은 벽에 붙는다')
def _(p, far):
    p.far = far; n = 10 if far else 26; s = 1 if far else 2; p.mat('brown', '#ffffff', .42, tex=paint('#3d3530', 1851, 512, streak=.08, dirt=.18, edge=.04)); p.mat('pipe', '#ffffff', .42, tex=paint('#3a322d', 1852, 512, streak=.12, dirt=.30, edge=0.)); p.mat('dark', '#15120f', .9); p.mat('zinc', '#77736a', .5, .4)
    with p.at(0, -.55, 0):
        # 위가 벌어진 통
        ring = lambda w, d, z: [(-w, -d, z), (w, -d, z), (w, d, z), (-w, d, z)]
        rows = [ring(.052, .046, -.300), ring(.070, .062, -.255), ring(.092, .080, -.060), ring(.092, .080, -.030)]
        for lo, hi in zip(rows, rows[1:]):
            for i in range(4): j = (i + 1) % 4; p.add('brown', [lo[i], lo[j], hi[j], hi[i]], [0, 1, 2, 0, 2, 3], [(0, 1), (1, 1), (1, 0), (0, 0)])
        p.rbox('brown', -.106, .106, -.094, .094, -.034, 0, r=.006, seg=s, skip=('+z',)); p.rbox('brown', -.098, .098, -.086, .086, -.046, -.030, r=.004, seg=s); p.box('dark', -.100, .100, -.088, .088, -.010, -.006)
        if not far:  # 아치 테와 겹비늘 문양. 앞면 기울기에 맞춘다.
            lean = lambda z: -(.062 + (.080 - .062) * (z + .255) / .195) - .003
            pts = [(-.058, -.150), (-.058, -.118), (-.044, -.106), (-.036, -.088), (-.018, -.080), (0, -.070), (.018, -.080), (.036, -.088), (.044, -.106), (.058, -.118), (.058, -.150)]
            p.path('brown', [(x, lean(z), z) for x, z in pts], .0055, n=8, bend=.006)
            for r in range(3):
                for i in range(4 - r % 2):
                    x = (i - (3 - r % 2) / 2) * .027; z = -.158 - r * .023; y = lean(z); p.add('brown', [(x - .012, y, z), (x + .012, y, z), (x, y, z + .020), (x, y - .004, z + .007)], [0, 1, 3, 1, 2, 3, 2, 0, 3], [(0, 0), (1, 0), (.5, 1), (.5, .5)])
            for side in (-1, 1): p.path('brown', [(side * .092, .0, -.075), (side * .080, .0, -.18), (side * .070, 0, -.25)], .005, n=6, bend=.01)
    elbowed(p, 'pipe', [(0, -.55, -.27), (0, -.55, -.40), (0, -.06, -.62), (0, -.06, -2.55)], .034, n, 'pipe', .07)
    for z in (-1.02, -1.85): saddle(p, 'zinc', (0, -.06, z), .034, 'z')


ROUND = [(-.055 + .055 * math.cos(a), .055 + .055 * math.sin(a) - .0) for a in np.linspace(0, -math.pi, 11)] + [(-.115, .058), (-.116, .064)]


@prop('gakko_gutter_grey', '회갈색 반달 처마 홈통 한 토막과 받침쇠. 길이 1.00 m(로컬 x)라 늘리거나 이어 쓴다. 지름 0.11 m')
def _(p, far):
    p.far = far; p.mat('grey', '#ffffff', .5, tex=paint('#4a433a', 1861, 512, streak=.30, dirt=.40, edge=.03), double=True); p.mat('iron', '#ffffff', .6, .3, tex=paint('#5b5148', 1862, 128, rust=.6)); prof = ROUND if not far else ROUND[::2] + ROUND[-1:]; channel(p, 'grey', prof, -.5, .5)
    for x in (-.25, .25): p.path('iron', [(x, .03, .070), (x, .004, .060)] + [(x, -.055 + .059 * math.cos(a), .055 + .059 * math.sin(a)) for a in np.linspace(0, -math.pi, 5 if far else 9)], .004, n=4, bend=.0015)


@prop('gakko_rainhead_grey', '집 모서리의 회색 물받이 통과 굵은 선홈통. 통 윗면이 z=0, 관은 2.75 m 내려가 이음매 셋을 지난다. 통은 벽에서 0.68 m 앞')
def _(p, far):
    p.far = far; n = 12 if far else 30; s = 1 if far else 2; p.mat('grey', '#ffffff', .5, tex=paint('#6b685e', 1871, 512, streak=.35, dirt=.45)); p.mat('pipe', '#ffffff', .5, tex=paint('#77746a', 1872, 512, streak=.30, dirt=.55, edge=0.)); p.mat('dark', '#191815', .9); p.mat('zinc', '#ffffff', .5, .35, tex=paint('#827e74', 1873, 128, rust=.5))
    with p.at(0, -.68, 0):
        shape = [(-.085, 0), (.085, 0), (.105, -.045), (.105, -.150), (.062, -.235), (-.062, -.235), (-.105, -.150), (-.105, -.045)]
        for y0, y1 in ((-.085, .085),):
            m = len(shape); p.add('grey', [(x, y0, z) for x, z in shape], [q for i in range(1, m - 1) for q in (0, i + 1, i)], [((x + .1) * 5, -z * 4) for x, z in shape]); p.add('grey', [(x, y1, z) for x, z in shape], [q for i in range(1, m - 1) for q in (0, i, i + 1)], [((x + .1) * 5, -z * 4) for x, z in shape])
            for i in range(1, m):
                a, b = shape[i], shape[(i + 1) % m]; p.add('grey', [(a[0], y0, a[1]), (a[0], y1, a[1]), (b[0], y1, b[1]), (b[0], y0, b[1])], [0, 2, 1, 0, 3, 2], [(0, 0), (1, 0), (1, 1), (0, 1)])
        p.box('dark', -.080, .080, -.080, .080, -.012, -.008)
        if not far: p.rbox('grey', -.112, .112, -.092, .092, -.055, -.042, r=.005, seg=1); p.rbox('grey', -.090, .090, -.090, .090, -.006, .004, r=.004, seg=1, skip=('+z', '-z'))
    elbowed(p, 'pipe', [(0, -.68, -.20), (0, -.68, -.36), (0, -.085, -.78), (0, -.085, -2.75)], .046, n, 'pipe', .09)
    for z in (-1.42, -2.20): p.lathe_at('pipe', 0, -.085, z, [(.046, 0), (.051, .003), (.051, .062), (.046, .066)], n)
    for z in (-1.10, -1.90): saddle(p, 'zinc', (0, -.085, z), .046, 'z')


# ---------------------------------------------------------------- 계량기와 배관

def dial_face(d, k):
    d.rectangle([0, 0, 200 * k, 180 * k], fill='#cfcdc2'); d.rectangle([18 * k, 16 * k, 182 * k, 62 * k], fill='#1d1f20')
    for i, c in enumerate('30618'): d.rectangle([(24 + i * 31) * k, 21 * k, (50 + i * 31) * k, 57 * k], fill='#e4e2d8' if i < 4 else '#a43a30'); word(d, k, c, 37 + i * 31, 39, 30, '#1c1d1e' if i < 4 else '#efeae0', 1)
    word(d, k, '電力量計', 100, 84, 24, '#2c2d2d'); d.rectangle([40 * k, 104 * k, 160 * k, 118 * k], fill='#8b8f8f'); d.rectangle([92 * k, 104 * k, 100 * k, 118 * k], fill='#23292b'); word(d, k, '100V 30A', 100, 144, 20, '#45474a')


def big_meter(p, tone, seed, x=0., z=0.):
    """창이 달린 큰 전기 계량기. 폭 0.17 m, 높이 0.27 m."""
    s = 1 if p.far else 3; p.mat('case', '#ffffff', .5, tex=paint(tone, seed, 256, streak=.35, dirt=.30, edge=.08)); p.mat('rim', '#55534b', .5); art(p, 'dial', (200, 180), dial_face, seed + 1, .05, .10, rough=.12); p.mat('zinc', '#7b7a74', .5, .4)
    with p.at(x, 0, z):
        p.rbox('case', -.085, .085, -.030, 0, 0, .27, r=.010, seg=s); p.rbox('case', -.079, .079, -.115, -.028, .085, .262, r=.016, seg=s); p.rbox('case', -.072, .072, -.095, -.028, .006, .092, r=.012, seg=s)
        p.rbox('rim', -.052, .060, -.1175, -.110, .128, .234, r=.006, seg=s); p.box('dial', -.045, .053, -.1185, -.1170, .135, .227, fit=('-y',))
        if not p.far:
            for q in (-.055, .055): bolt(p, 'zinc', (q, -.095, .030), .005)
            p.rbox('case', -.020, .020, -.101, -.094, .044, .066, r=.004, seg=1); p.seg('zinc', (0, -.100, .055), (0, -.108, .055), .006, n=8)


@prop('gakko_meter_loop', '흰 널벽의 회색 전기 계량기. 위로 전선관이 오르고 밑에서 전선이 고리를 그려 벽으로 들어간다. 폭 0.17 m. z 의 0 은 상자 아래, 관은 0.62 m 위까지')
def _(p, far):
    p.far = far; n = 8 if far else 14; big_meter(p, '#605f56', 1881); p.mat('conduit', '#ffffff', .5, tex=paint('#8d8c80', 1882, 256)); p.mat('cable', '#6f6e65', .6); elbowed(p, 'conduit', [(-.050, -.020, .26), (-.050, -.020, .62)], .013, n); saddle(p, 'zinc', (-.050, -.020, .44), .013, 'z')
    a = [(-.035 + .075 * math.cos(t), -.030, -.035 + .080 * math.sin(t)) for t in np.linspace(math.pi, 1.5 * math.pi, 5)]; p.path('cable', [(-.055, -.045, .02), (-.108, -.034, -.010), *a, (.020, -.028, -.108), (.046, -.020, -.060), (.030, 0, -.020)], .008, n=n, bend=.02)


@prop('gakko_meter_stack', '누런 차단기함과 전기 계량기를 위아래로 단 나무판. 전선관과 굽은 전선 다발. 폭 0.40 m, 높이 1.15 m. z 의 0 은 판 아래')
def _(p, far):
    p.far = far; s = 1 if far else 3; n = 8 if far else 14; p.mat('board', '#ffffff', .85, tex=paint('#6b5b45', 1891, 256, streak=.5, dirt=.4)); p.mat('cream', '#ffffff', .5, tex=paint(IVORY, 1892, 256, streak=.35, rust=.10, dirt=.3)); p.mat('conduit', '#ffffff', .5, tex=paint('#a19c88', 1893, 256, streak=.3)); p.mat('cable', '#4b4a45', .6); p.mat('black', '#1c1d1e', .6)
    p.box('board', -.13, .13, -.020, 0, .10, .94); big_meter(p, '#7f775c', 1894, 0, .16)
    with p.at(0, -.02, .60): p.rbox('cream', -.095, .095, -.115, 0, 0, .24, r=.012, seg=s); p.rbox('cream', -.101, .101, -.124, -.108, .012, .246, r=.008, seg=s); (None if far else p.rbox('black', .068, .082, -.128, -.122, .10, .15, r=.003, seg=1))
    if not far:
        for q in (-.075, .075): bolt(p, 'zinc', (q, -.144, .625), .0045); bolt(p, 'zinc', (q, -.144, .825), .0045)
    for x, r in ((.150, .015), (.182, .012), (.208, .010)): elbowed(p, 'conduit', [(x, -.018, 1.15), (x, -.018, .20), (x - .035, -.018, .12), (x - .035 - r, -.018, -.02)], r, n)
    for z in (1.02, .52): p.bar('zinc', (.130, -.032, z), (.225, -.032, z), .012, .003)
    for i in range(3): p.path('cable', [(-.03 + .025 * i, -.05, .62), (-.02 + .03 * i, -.06, .53 - .012 * i), (.05 + .03 * i, -.045, .52 - .012 * i), (.13 + .02 * i, -.03, .60)], .006, n=6, bend=.02)
    for i in range(3): p.path('cable', [(-.03 + .03 * i, -.045, .17), (-.02 + .03 * i, -.055, .09 - .012 * i), (.06 + .022 * i, -.04, .075 - .012 * i), (.12 + .02 * i, -.025, .15)], .006, n=6, bend=.02)
    p.lathe_at('black', .20, -.03, 1.13, [(.030, 0), (.034, .010), (.034, .030), (.012, .045)], n)


def gas_face(d, k):
    d.rectangle([0, 0, 240 * k, 110 * k], fill='#d9d8d0'); d.rectangle([20 * k, 14 * k, 150 * k, 50 * k], fill='#1d1f20'); word(d, k, '04172', 85, 32, 30, '#e8e6dc', 1); d.rectangle([164 * k, 16 * k, 222 * k, 48 * k], fill='#93a08a'); word(d, k, '都市ガス用', 80, 72, 22, '#33413f'); word(d, k, '検満 十年', 170, 90, 17, '#7a3a34')


@prop('gakko_gas_meter', '흰 가스 계량기와 양쪽으로 도는 회색 관. 오른쪽 관은 위로 되돌아 벽을 타고 내려간다. 폭 0.42 m, 바닥에서 1.45 m')
def _(p, far):
    p.far = far; n = 9 if far else 20; s = 1 if far else 3; p.mat('white', '#ffffff', .45, tex=paint('#b9b8ae', 1901, 256, streak=.30, rust=.12, dirt=.30)); p.mat('pipe', '#ffffff', .5, .15, tex=paint('#8a8c86', 1902, 256, streak=.4, rust=.25, dirt=.5)); p.mat('zinc', '#ffffff', .5, .35, tex=paint('#77746c', 1903, 128, rust=.5)); p.mat('black', '#1b1c1d', .6); art(p, 'gas', (240, 110), gas_face, 1904, .1, .15, rough=.3)
    y = -.10
    with p.at(0, y, .86):  # 위가 네모지고 아래가 오므라진 몸통
        p.loft('white', [oval((0, 0, z), X, Y, a, b, 16 if far else 36, 4.) for z, a, b in ((-.150, .055, .040), (-.135, .080, .058), (-.075, .112, .074), (.0, .120, .078), (.075, .120, .078), (.110, .114, .073), (.118, .100, .062))])
        p.rbox('white', -.118, .118, -.084, -.070, -.012, .012, r=.004, seg=s); p.rbox('white', -.085, .085, -.094, -.068, .020, .098, r=.008, seg=s); p.box('gas', -.076, .076, -.0955, -.0935, .026, .092, fit=('-y',)); p.lathe_at('black', -.095, -.040, .105, [(.020, 0), (.020, .028), (.012, .034)], n)
        for q in (-.075, .075): p.lathe_at('zinc', q, 0, .112, [(.024, 0), (.024, .018), (.019, .022), (.019, .038)], 6 if far else 8)
    elbowed(p, 'pipe', [(-.075, y, .99), (-.075, y, 1.08), (-.175, y, 1.08), (-.175, -.035, 1.08), (-.175, -.035, 1.45)], .017, n, 'pipe'); elbowed(p, 'pipe', [(.075, y, .99), (.075, y, 1.13), (.165, y, 1.13), (.165, -.035, 1.08), (.165, -.035, .0)], .019, n, 'pipe')
    elbowed(p, 'pipe', [(-.205, -.035, 1.40), (-.205, -.035, .0)], .013, n)
    for x, r, zs in ((.165, .019, (.25, .74)), (-.205, .013, (.30, .80, 1.25))):
        for z in zs: saddle(p, 'zinc', (x, -.035, z), r, 'z')
    if not far: p.box('zinc', -.10, .10, -.100, -.004, .690, .696); p.path('zinc', [(-.10, -.10, .69), (-.10, -.10, .66)], .003, n=4)


@prop('gakko_heater', '흰 가스 온수기. 위쪽 배기구, 붙은 안내문, 아래 구멍 줄. 크림색 보온재를 감은 관 둘이 꺾여 내려가고 옆에 밸브 달린 구리관이 있다. 폭 0.38 m, 바닥에서 1.42 m')
def _(p, far):
    p.far = far; n = 9 if far else 22; s = 1 if far else 3; p.mat('white', '#ffffff', .4, tex=paint('#c3c2b8', 1911, 512, streak=.26, rust=.10, dirt=.20)); p.mat('lag', '#ffffff', .8, tex=paint('#aaa58d', 1912, 256, streak=.35, dirt=.55)); p.mat('tape', '#ffffff', .7, tex=paint('#8f8b77', 1913, 128)); p.mat('copper', '#ffffff', .5, .3, tex=paint('#7d6a57', 1914, 128, streak=.5, rust=.4)); p.mat('dark', '#17181a', .8); p.mat('zinc', '#80807a', .5, .4)
    def label(d, k):
        d.rectangle([0, 0, 260 * k, 230 * k], fill='#c8c7bd'); word(d, k, '屋外式ガス給湯器', 130, 22, 24, '#34373a')
        for r in range(9): d.line([(14 * k, (52 + r * 18) * k), ((120 + 9 * (r * 7 % 5)) * k, (52 + r * 18) * k)], fill='#6c6e6c', width=3 * k)
        d.rectangle([176 * k, 48 * k, 248 * k, 200 * k], outline='#54585a', width=2 * k)
        for r in range(6): d.line([(184 * k, (66 + r * 22) * k), (240 * k, (66 + r * 22) * k)], fill='#7b7d7b', width=3 * k)
    art(p, 'label', (260, 230), label, 1915, .12, .10); z0, z1 = .80, 1.42; w = .175
    p.rbox('white', -w, w, -.185, 0, z0, z1, r=.012, seg=s); p.rbox('white', -w - .004, w + .004, -.194, -.178, z0 + .006, z1 - .006, r=.008, seg=s); p.rbox('dark', -.115, .115, -.198, -.188, z1 - .115, z1 - .070, r=.018, seg=s)
    p.box('label', -.140, .060, -.1955, -.1935, 1.00, 1.18, fit=('-y',))
    if not far:
        for i in range(4): p.box('white', -.105, .105, -.204, -.196, z1 - .110 + i * .012, z1 - .106 + i * .012)
        for r in range(4):
            for c in range(11): p.rbox('dark', -.105 + c * .021 - .006, -.105 + c * .021 + .006, -.1950, -.1935, .845 + r * .021, .857 + r * .021, r=.003, seg=1)
        for x in (-.155, .155):
            for z in (z0 + .03, z1 - .03): bolt(p, 'zinc', (x, -.194, z), .005)
    p.rbox('white', -.03, .06, -.02, 0, z1, z1 + .06, r=.004, seg=1)
    for k, (x, tail) in enumerate(((-.075, .02), (.0, .13))):
        pts = [(x, -.09, z0 + .02), (x, -.09, .60 - .03 * k), (x + tail, -.10, .49 - .05 * k), (x + tail, -.10, .24 + .03 * k), (x + tail + .05, -.04, .16 + .02 * k), (x + tail + .05, -.04, 0)]; elbowed(p, 'lag', pts, .031, n, 'tape', .055)
        if not far:
            for z in np.linspace(.64, z0, 5): p.lathe_at('tape', x, -.09, z, [(.0312, 0), (.0325, .004), (.0325, .012), (.0312, .016)], n)
    elbowed(p, 'copper', [(.105, -.09, z0 + .01), (.105, -.09, .70), (.170, -.09, .70), (.220, -.05, .66), (.220, -.05, .0)], .013, n, 'copper'); p.lathe_at('zinc', .220, -.05, .42, [(.020, 0), (.024, .010), (.024, .036), (.018, .046)], 6 if far else 8); p.seg('zinc', (.220, -.05, .44), (.220, -.11, .44), .008, n=8); p.bar('zinc', (.190, -.112, .44), (.250, -.112, .44), .014, .005)
    if not far:
        for i in range(5): bolt(p, 'zinc', (-.13 + i * .06, -.12, z0 - .001), .008, 180)


@prop('gakko_outlet_box', '벽의 낡은 콘센트함과 온수기로 늘어진 전선, 끼워 둔 점검표. 폭 0.12 m, 높이 0.34 m. z 의 0 은 점검표 아래')
def _(p, far):
    p.far = far; s = 1 if far else 2; p.mat('cream', '#ffffff', .5, tex=paint('#a9a591', 1921, 128, streak=.4, dirt=.4)); p.mat('dark', '#25241f', .7); p.mat('cable', '#38352f', .6)
    art(p, 'card', (90, 150), lambda d, k: (d.rectangle([0, 0, 90 * k, 150 * k], fill='#d6d3c5'), word(d, k, '点検済', 45, 26, 24, '#8c3b30', 1), [d.line([(12 * k, (56 + i * 18) * k), (78 * k, (56 + i * 18) * k)], fill='#77776f', width=2 * k) for i in range(5)]), 1922)
    p.rbox('cream', -.040, .040, -.045, 0, .20, .32, r=.008, seg=s); p.rbox('dark', -.022, .022, -.060, -.040, .212, .246, r=.005, seg=s); p.box('card', -.036, .036, -.004, -.001, 0, .12, fit=('-y',)); p.path('cable', [(0, -.055, .215), (.004, -.060, .13), (-.05, -.050, .06), (-.13, -.045, -.02), (-.20, -.045, -.05)], .005, n=6, bend=.04)


@prop('gakko_conduit', '처마 밑을 가로지르는 크림색 전선관 한 토막과 벌겋게 녹슨 고정쇠 둘. 길이 1.50 m(로컬 x)라 이어 붙인다. 지름 0.045 m')
def _(p, far):
    p.far = far; n = 8 if far else 18; p.mat('pipe', '#ffffff', .5, tex=paint('#b7ae97', 1931, 512, streak=.20, dirt=.20, edge=0.)); p.mat('rust', '#ffffff', .85, .1, tex=paint('#6b3a22', 1932, 128, streak=.3, rust=.7)); p.seg('pipe', (-.75, -.045, 0), (.75, -.045, 0), .0225, n=n, caps=False)
    p.seg('pipe', (.30, -.045, 0), (.38, -.045, 0), .0255, n=n)
    for x in (-.45, .55):
        p.path('rust', [(x, -.002, -.044), (x, -.020, -.030), (x, -.060, -.026), (x, -.073, 0), (x, -.060, .026), (x, -.020, .030), (x, -.002, .044)], .0065, n=5 if far else 8, bend=.01)
        if not far: p.box('rust', x - .010, x + .010, -.003, 0, -.070, -.036); bolt(p, 'rust', (x, -.003, -.058), .005); p.box('rust', x - .010, x + .010, -.003, 0, .036, .070)


@prop('gakko_drop_pipe', '골목 쪽에 따로 선 회색 전선 인입관. 위는 처마로 들어가고 가운데 은빛 이음쇠가 있다. 길이 2.55 m(위로), 지름 0.045 m')
def _(p, far):
    p.far = far; n = 8 if far else 20; p.mat('pipe', '#ffffff', .5, tex=paint('#5d6163', 1941, 512, streak=.25, dirt=.5, edge=0.)); p.mat('zinc', '#ffffff', .4, .45, tex=paint('#9c9d98', 1942, 128, rust=.15)); p.seg('pipe', (0, 0, 0), (0, 0, 2.55), .0225, n=n)
    for z, h in ((1.62, .10), (1.83, .035)): p.lathe('zinc', [(.0225, z), (.028, z + .004), (.028, z + h - .004), (.0225, z + h)], n=n, cap0=False, cap1=False)
    if not far: p.box('zinc', -.045, -.024, -.012, .012, 1.66, 1.685); p.seg('zinc', (-.036, -.018, 1.672), (-.036, .018, 1.672), .005, n=6)


@prop('gakko_vent_post', '움푹한 칸 앞에 선 굵은 하늘빛 회색 관. 가운데 이음 소매가 있고 처마 밑으로 들어간다. 길이 2.45 m(위로), 지름 0.15 m')
def _(p, far):
    p.far = far; n = 14 if far else 40; p.mat('pipe', '#ffffff', .5, tex=paint('#7b888d', 1945, 512, streak=.30, dirt=.55, edge=0.)); p.mat('mortar', '#ffffff', .95, tex=paint('#6f6c64', 1946, 128, dirt=.6, streak=0)); p.lathe('pipe', [(.075, -.05), (.075, 2.45)], n=n, cap0=False, cap1=False); p.lathe('pipe', [(.075, 1.02), (.081, 1.026), (.081, 1.19), (.075, 1.196)], n=n, cap0=False, cap1=False); p.lathe('mortar', [(.125, -.04), (.118, .012), (.080, .022)], n=n, cap0=False)


@prop('gakko_wall_valves', '타일 허리벽 모퉁이의 수도·가스 관. 노란 띠를 감은 가로관, 밸브 둘, 아래 흰 계량기함. 폭 0.62 m, 바닥에서 0.86 m. 앞이 -y')
def _(p, far):
    p.far = far; n = 9 if far else 20; s = 1 if far else 3; p.mat('pipe', '#ffffff', .5, .15, tex=paint('#85867f', 1951, 256, streak=.4, rust=.30, dirt=.45)); p.mat('gold', '#ffffff', .5, tex=paint('#b5923c', 1952, 128, streak=.3)); p.mat('white', '#ffffff', .5, tex=paint('#b4b3a9', 1953, 256, streak=.3, dirt=.45)); p.mat('zinc', '#ffffff', .5, .35, tex=paint('#6d6a62', 1954, 128, rust=.6)); art(p, 'gas', (240, 110), gas_face, 1955, .1, .25)
    elbowed(p, 'pipe', [(-.24, -.07, .10), (-.24, -.07, .80), (.33, -.07, .80), (.33, .02, .80)], .027, n, 'pipe'); p.seg('gold', (.06, -.07, .80), (.22, -.07, .80), .0285, n=n); elbowed(p, 'pipe', [(-.14, -.07, .265), (-.14, -.07, .62), (.02, -.07, .62), (.02, -.07, .265)], .022, n, 'pipe'); elbowed(p, 'pipe', [(.13, -.06, .0), (.13, -.06, .52), (.13, 0, .52)], .030, n, 'pipe')
    for x, z in ((-.24, .55), (.13, .36)): p.lathe_at('zinc', x, -.07, z, [(.032, 0), (.038, .010), (.038, .050), (.030, .060)], 6 if far else 8); p.seg('zinc', (x, -.07, z + .03), (x, -.135, z + .03), .010, n=8); p.bar('zinc', (x - .035, -.138, z + .03), (x + .035, -.138, z + .03), .016, .006)
    with p.at(-.06, -.075, .17):
        p.loft('white', [oval((0, 0, z), X, Y, a, b, 14 if far else 32, 4.) for z, a, b in ((-.11, .050, .036), (-.09, .080, .054), (.0, .098, .062), (.09, .098, .062), (.105, .086, .052))]); p.rbox('white', -.070, .070, -.074, -.052, .010, .078, r=.007, seg=s); p.box('gas', -.062, .062, -.0755, -.0735, .016, .072, fit=('-y',))


@prop('gakko_towel_pipe', '벽을 도는 회색 관 두 줄과 거기 걸쳐 둔 때 탄 수건. 폭 0.55 m, 바닥에서 1.15 m. 앞이 -y')
def _(p, far):
    p.far = far; n = 9 if far else 20; p.mat('pipe', '#ffffff', .5, .15, tex=paint('#7f807a', 1961, 256, streak=.4, rust=.35, dirt=.5)); p.mat('zinc', '#ffffff', .5, .35, tex=paint('#6d6a62', 1962, 128, rust=.7)); elbowed(p, 'pipe', [(.20, -.06, 0), (.20, -.06, 1.05), (-.02, -.06, 1.05), (-.02, 0, 1.05)], .032, n, 'pipe'); elbowed(p, 'pipe', [(-.16, -.09, 0), (-.16, -.09, .99), (.06, -.12, .99), (.13, -.12, .99)], .024, n, 'pipe')
    for z in (.35, .82): saddle(p, 'zinc', (.20, -.06, z), .032, 'z')
    rng = np.random.default_rng(1963); w = h = 256; f = noise(w, h, 24, rng) * .6 + noise(w, h, 5, rng) * .4; fold = .5 + .5 * np.sin(np.linspace(0, 1, w)[None] * 17 + 2.2 * f); a = np.array((176, 173, 160.)) * (.62 + .22 * f + .22 * fold)[..., None]; p.mat('towel', '#ffffff', .95, tex=Image.fromarray(a.clip(0, 255).astype(np.uint8)), double=True)
    a, b = (6, 10) if far else (26, 44); rows = []
    for i in range(a + 1):
        u = i / a; row = []
        for j in range(b + 1):
            t = j / b; L = .86 * t; front = L > .30; drop = L - .33 if L > .33 else max(0, .27 - L); arc = min(1, max(0, (L - .27) / .06)); y = -.12 + .028 * math.cos(math.pi * arc) if .27 < L < .33 else (-.148 if front else -.092); z = 1.017 + .010 * math.sin(math.pi * arc) - drop
            pinch = .55 + .45 * min(1, drop / .20); x = -.065 + (u - .5) * .19 * pinch; ripple = .016 * math.sin(u * 14 + 1.5 * t) * min(1, drop / .08); row.append((x + .012 * math.sin(L * 9), y + (ripple - .004 * (drop / .1) if front else ripple * .5), z))
        rows.append(row)
    skin(p, 'towel', rows)


@prop('gakko_eave_lamp', '문 위의 누런 긴 형광등. 폭 0.42 m. 가운데 검은 받침. z 의 0 은 등 가운데')
def _(p, far):
    p.far = far; s = 1 if far else 4; p.mat('shade', '#ffffff', .35, tex=paint('#b6a166', 1971, 256, streak=.10, dirt=.15, edge=.22)); p.mat('dark', '#2c2620', .6); p.rbox('dark', -.045, .045, -.020, 0, -.045, .045, r=.006, seg=1); p.rbox('shade', -.21, .21, -.095, -.018, -.036, .036, r=.026, seg=s); p.rbox('dark', -.032, .032, -.098, -.016, -.039, .039, r=.022, seg=s)
    if not far:
        for i in range(-9, 10):
            if abs(i) > 1: p.box('shade', i * .0195 - .002, i * .0195 + .002, -.0962, -.020, -.0375, .0375)
        p.path('dark', [(.03, -.004, .04), (.05, -.004, .11), (.05, -.004, .17)], .0035, n=5)


@prop('gakko_switch_cover', '벽에 붙은 바랜 흰 덮개 달린 바깥 콘센트. 폭 0.09 m, 높이 0.15 m. z 의 0 은 아래')
def _(p, far):
    p.far = far; s = 1 if far else 3; p.mat('white', '#ffffff', .5, tex=paint('#93938b', 1975, 128, streak=.35, dirt=.35)); p.mat('zinc', '#77766f', .5, .4); p.rbox('white', -.045, .045, -.018, 0, 0, .15, r=.006, seg=s); p.rbox('white', -.038, .038, -.030, -.012, .035, .142, r=.010, seg=s); p.rbox('white', -.020, .020, -.036, -.024, .030, .046, r=.005, seg=s)
    if not far: bolt(p, 'zinc', (0, -.018, .016), .004); p.seg('zinc', (-.030, -.022, .143), (.030, -.022, .143), .004, n=6)


@prop('gakko_ceiling_vent', '처마 천장의 둥근 등. 갈색 테에 젖빛 유리. 지름 0.24 m. 천장이 z=0 이고 아래로 0.05 m 나온다')
def _(p, far):
    n = 18 if far else 44; p.mat('brown', '#ffffff', .5, tex=paint('#5d5147', 1981, 128, streak=0)); p.mat('glass', '#b9b5a5', .2); p.lathe('brown', [(.088, -.026), (.090, -.034), (.108, -.032), (.120, -.018), (.120, 0)], n=n, cap0=False, cap1=False); p.lathe('glass', [(.001, -.050), (.040, -.048), (.070, -.040), (.090, -.028)], n=n, cap0=False, cap1=False)


@prop('gakko_wire_knot', '집 모서리에서 전선을 갈라 잡은 검은 집게와 늘어진 고리. 폭 0.40 m. z 의 0 은 벽 고리')
def _(p, far):
    p.far = far; n = 6 if far else 10; p.mat('black', '#1a1a1b', .6); p.mat('cable', '#26272a', .55); p.mat('grey', '#6d6b64', .6); p.mat('zinc', '#7b7a74', .5, .4); p.lathe_at('zinc', 0, -.03, -.02, [(.012, 0), (.018, .010), (.018, .030), (.010, .040)], n); p.seg('zinc', (0, 0, 0), (0, -.05, 0), .006, n=6)
    for i in range(3): x, z = .15 + .055 * i, -.01 - .03 * i; p.rbox('black', x - .022, x + .022, -.075, -.045, z - .018, z + .018, r=.008, seg=1 if far else 2); p.path('cable', [(0, -.045, 0), (x * .5, -.055, z + .03), (x, -.060, z), (x + .05, -.060, z - .01), (x + .02, -.055, z - .10 - .03 * i), (.03, -.035, -.17 - .05 * i), (.0, -.004, -.12 - .07 * i)], .0045, n=n, bend=.03)
    p.path('grey', [(-.02, -.01, .02), (.05, -.035, .06), (.09, -.04, -.03), (.08, -.035, -.20), (.0, -.01, -.30)], .012, n=n, bend=.05)


# ---------------------------------------------------------------- 문패와 우편함

@prop('gakko_name_oval', '벽에 매단 나무 타원 문패와 그 밑의 작은 그림 딱지. 폭 0.17 m, 높이 0.26 m. 이름은 지어냈다')
def _(p, far):
    p.far = far; n = 16 if far else 40; p.mat('wood', '#ffffff', .6, tex=paint('#9a643a', 1991, 128, streak=.15)); p.mat('string', '#8d7a5b', .9); p.mat('nail', '#5a5a58', .5, .5)
    def name(d, k): d.rectangle([0, 0, 256 * k, 128 * k], fill='#a26c40'); [d.arc([(-60 + 9 * i) * k, (-90 + 6 * i) * k, (330 - 5 * i) * k, (230 - 4 * i) * k], 20, 160, fill='#8c5833', width=2 * k) for i in range(16)]; d.ellipse([16 * k, 12 * k, 240 * k, 116 * k], outline='#5a3520', width=4 * k); word(d, k, '三 枝', 128, 66, 58, '#33200f', 2)
    art(p, 'name', (256, 128), name, 1992, .05, .12); V, UV = [(0, -.016, .19)], [(.5, .5)]
    for i in range(n): a = 6.2832 * i / n; V.append((.085 * math.cos(a), -.016, .19 + .043 * math.sin(a))); UV.append((.5 + .5 * math.cos(a), .5 - .5 * math.sin(a)))
    p.add('name', V, [q for i in range(n) for q in (0, 1 + i, 1 + (i + 1) % n)], UV); p.loft('wood', [oval((0, -.004, .19), X, Z, .085, .043, n, 2.), oval((0, -.0158, .19), X, Z, .085, .043, n, 2.)]); p.path('string', [(-.045, -.010, .225), (0, -.006, .262), (.045, -.010, .225)], .0016, n=4, bend=.0015); p.seg('nail', (0, 0, .262), (0, -.014, .262), .003, n=6)
    def card(d, k):
        d.rectangle([0, 0, 120 * k, 160 * k], fill='#cfc58f'); d.rectangle([0, 96 * k, 120 * k, 160 * k], fill='#5d8a78'); d.ellipse([36 * k, 34 * k, 84 * k, 82 * k], fill='#e2dccb'); d.polygon([(40 * k, 46 * k), (44 * k, 22 * k), (58 * k, 38 * k)], fill='#e2dccb'); d.polygon([(80 * k, 46 * k), (76 * k, 22 * k), (62 * k, 38 * k)], fill='#e2dccb'); d.ellipse([48 * k, 52 * k, 54 * k, 60 * k], fill='#2c2622'); d.ellipse([66 * k, 52 * k, 72 * k, 60 * k], fill='#2c2622'); d.ellipse([34 * k, 74 * k, 86 * k, 132 * k], fill='#c9744a')
    art(p, 'card', (120, 160), card, 1993, .15, .15)
    with p.at(-.030, 0, 0, roll=4): p.box('card', -.030, .030, -.003, 0, .02, .10, fit=('-y',))


@prop('gakko_slate_cats', '창틀 옆에 매단 검은 석판과 나무 고양이 둘. 폭 0.15 m, 높이 0.34 m. 글은 지어냈다')
def _(p, far):
    p.far = far; s = 1 if far else 2; p.mat('slate', '#ffffff', .7, tex=paint('#2a2c2e', 2001, 128, streak=.2)); p.mat('wood', '#ffffff', .6, tex=paint('#a8662f', 2002, 128, streak=.1, dirt=.1)); p.mat('dark', '#33200f', .7); p.mat('string', '#857a62', .9)
    art(p, 'slab', (96, 250), lambda d, k: (d.rectangle([0, 0, 96 * k, 250 * k], fill='#2b2d2f'), column(d, k, '浜岡', 48, 78, 58, '#b9b6a8', 1, 1.5)), 2003, .05, .2); p.rbox('slate', -.040, .040, -.016, 0, .03, .28, r=.004, seg=s); p.box('slab', -.036, .036, -.0170, -.0155, .036, .274, fit=('-y',)); p.path('string', [(-.025, -.008, .28), (0, -.006, .335), (.025, -.008, .28)], .0018, n=4, bend=.0015)
    for x, z, r in ((-.052, .185, 0), (-.048, .085, 8)):
        with p.at(x, -.018, z, roll=r):
            m = 12 if far else 24; p.loft('wood', [oval((0, y, 0), X, Z, .026 * k, .036 * k, m, 2.2) for y, k in ((.004, 1.), (-.008, 1.), (-.014, .7))]); p.loft('wood', [oval((0, y, .042), X, Z, .021 * k, .018 * k, m, 2.) for y, k in ((.004, 1.), (-.010, 1.), (-.017, .65))])
            for q in (-1, 1): p.add('wood', [(q * .019, -.004, .048), (q * .006, -.004, .056), (q * .017, -.004, .074), (q * .013, -.014, .054)], [0, 1, 3, 1, 2, 3, 2, 0, 3, 0, 3, 1] if q < 0 else [0, 3, 1, 1, 3, 2, 2, 3, 0], [(0, 0), (1, 0), (.5, 1), (.5, .5)]); p.seg('dark', (q * .008, -.0165, .044), (q * .008, -.0180, .044), .0022, n=6)
            p.path('wood', [(.020, -.004, -.026), (.040, -.006, -.020), (.043, -.006, .004), (.034, -.006, .012)], .005, n=6, bend=.01)


@prop('gakko_red_post', '유리문 옆에 단 길쭉한 검붉은 우편함. 폭 0.13 m, 높이 0.44 m. 바닥이 z=0')
def _(p, far):
    p.far = far; s = 1 if far else 3; p.mat('red', '#ffffff', .5, tex=paint('#5f1a1a', 2011, 256, streak=.30, rust=.12, dirt=.25)); p.mat('dark', '#170c0b', .8); p.mat('zinc', '#8b8983', .4, .45); p.rbox('red', -.060, .060, -.095, 0, 0, .41, r=.006, seg=s); p.rbox('red', -.068, .068, -.112, .0, .405, .440, r=.012, seg=s); p.rbox('dark', -.046, .046, -.0965, -.090, .345, .372, r=.004, seg=1); p.rbox('red', -.050, .050, -.103, -.094, .368, .384, r=.004, seg=s); p.rbox('red', -.050, .050, -.0985, -.092, .03, .20, r=.004, seg=s)
    if not far: p.seg('zinc', (.035, -.098, .165), (.035, -.106, .165), .007, n=10); [p.seg('zinc', (q - .008, -.099, .030), (q + .008, -.099, .030), .004, n=6) for q in (-.035, .035)]


# ---------------------------------------------------------------- 개수대 둘레와 길바닥

@prop('gakko_sink', '골목에 내놓은 시멘트 개수대. 파란 양동이, 연두 쓰레받기, 솔, 포개 둔 돌과 화분. 폭 1.35 m, 깊이 0.55 m, 높이 0.42 m(물건까지 0.85 m). 벽이 y=0, 앞이 -y')
def _(p, far):
    p.far = far; n = 12 if far else 34; s = 1 if far else 2; p.mat('conc', '#ffffff', .95, tex=paint('#77746b', 2021, 512, streak=.45, dirt=.65, edge=.12, fade=.18)); p.mat('wet', '#ffffff', .5, tex=paint('#3d3d38', 2022, 256, streak=.3, dirt=.5)); p.mat('blue', '#ffffff', .45, tex=paint('#2f7fa3', 2023, 128, streak=.15, dirt=.3)); p.mat('navy', '#2a4368', .5); p.mat('lime', '#ffffff', .5, tex=paint('#a3b53c', 2024, 128, streak=.15, dirt=.3)); p.mat('wood', '#ffffff', .8, tex=paint('#8b7350', 2025, 128)); p.mat('bristle', '#5f4a2f', .95); p.mat('zinc', '#85847e', .45, .45); p.mat('stone', '#ffffff', .95, tex=paint('#6d6a60', 2026, 256, dirt=.7, fade=.2)); p.mat('dark', '#1f1e1b', .95)
    # 발판과 테를 두른 통. 안쪽 바닥은 젖었다.
    p.rbox('conc', -.72, .72, -.62, 0, -.10, .10, r=.014, seg=s)
    for q in ((-.66, .30, -.55, -.48), (-.66, .30, -.07, 0), (-.66, -.59, -.48, -.07), (.23, .30, -.48, -.07)): p.rbox('conc', *q, .10, .40, r=.010, seg=s)
    p.box('wet', -.59, .23, -.48, -.07, .10, .16)
    # 수도
    p.path('zinc', [(-.18, 0, .70), (-.18, -.10, .70), (-.18, -.16, .69), (-.18, -.17, .63)], .011, n=n // 3, bend=.02); p.lathe_at('zinc', -.18, -.08, .70, [(.013, 0), (.013, .030), (.020, .032), (.020, .040)], n // 3); p.bar('zinc', (-.21, -.08, .745), (-.15, -.08, .745), .012, .008)
    def bucket(mat, x, y, z, r, h):
        with p.at(x, y, z):
            p.lathe(mat, [(.001, 0), (r * .78, 0), (r, h - .015), (r * 1.05, h - .014), (r * 1.05, h), (r, h), (r * .76, .012)], n=n, cap0=False, cap1=False); p.lathe('dark', [(r * .77, .013), (.001, .014)], n=n, cap0=False, cap1=False)
            p.path('zinc', [(-r, 0, h - .02)] + [(r * 1.04 * math.cos(a), -.30 * r - .12 * math.sin(a), h - .03 + .02 * math.sin(a)) for a in np.linspace(math.pi, 0, 9)] + [(r, 0, h - .02)], .003, n=5, bend=.0015)
    bucket('blue', .455, -.40, .10, .135, .25); [p.rbox('wood', a, b, -.56, .0, .40, .418, r=.004, seg=1) for a, b in ((-.57, -.31), (-.185, .065))]; bucket('navy', -.44, -.27, .418, .105, .20)
    with p.at(.58, -.10, .115, pitch=-10, yaw=-12):  # 세워 둔 쓰레받기
        p.box('lime', -.115, .115, -.010, -.004, 0, .23); p.box('lime', -.115, -.109, -.075, -.004, 0, .20); p.box('lime', .109, .115, -.075, -.004, 0, .20); p.box('lime', -.115, .115, -.075, -.004, .20, .206); p.rbox('lime', -.017, .017, -.024, -.004, .22, .42, r=.007, seg=s)
    with p.at(.265, -.115, .40, pitch=-9, roll=6): p.seg('wood', (0, 0, .10), (0, 0, .47), .010, n=8); p.lathe('bristle', [(.032, 0), (.040, .05), (.026, .115), (.012, .13)], n=n // 2)
    # 포갠 돌과 그 위 빈 화분
    for z, a, b, c in ((.418, .125, .095, .070), (.485, .100, .080, .052)): p.loft('stone', [oval((-.06, -.32, z + c * t), X, Y, a * k, b * k, n // 2, 2.6) for t, k in ((0, .86), (.25, 1.), (.75, .98), (1., .84))])
    p.lathe_at('stone', -.06, -.32, .535, [(.055, 0), (.078, .10), (.086, .10), (.086, .125), (.074, .125), (.070, .095), (.001, .092)], n); p.lathe_at('dark', -.06, -.32, .535, [(.070, .096), (.001, .100)], n)


@prop('gakko_cloth_bag', '벽의 관에 매단 빨래 자루. 물기에 처져 아래가 볼록하다. 폭 0.26 m, 높이 0.56 m. z 의 0 은 매단 끈 위')
def _(p, far):
    p.far = far; rng = np.random.default_rng(2031); n, m = (14, 14) if far else (84, 80); w = h = 512; f = noise(w, h, 40, rng) * .5 + noise(w, h, 9, rng) * .5; p.mat('string', '#8b8778', .9); V, D = [], np.zeros((m + 1, n + 1))
    prof_t = (0, .06, .16, .30, .50, .72, .82, .89, .94, .975, 1.); prof_r = (.020, .028, .055, .085, .110, .126, .122, .108, .086, .055, .004); rows = []
    for j in range(m + 1):
        t = j / m; r = float(np.interp(t, prof_t, prof_r)); row = []
        for i in range(n + 1):
            a = 6.2832 * i / n; g = (1 - abs(math.sin(a * 6.5 + 1.3 * math.sin(a) + 1.6 * t))) ** 1.8 + .6 * (1 - abs(math.sin(a * 3.5 + .8 - 2.4 * t))) ** 2.2; D[j, i] = g; k = r * (1 + .20 * (g - .6) * (1 - .55 * t)) if 0 < i < n else r * (1 + .20 * ((1 - abs(math.sin(1.6 * t))) ** 1.8 + .6 * (1 - abs(math.sin(.8 - 2.4 * t))) ** 2.2 - .6) * (1 - .55 * t))
            y = min(-.006, -.095 + .72 * k * math.sin(a)); row.append((k * math.cos(a) + .012 * math.sin(3 * t), y, -.04 - .52 * t))
        rows.append(row)
    up = np.asarray(Image.fromarray(D.astype(np.float32)).resize((w, h), Image.BICUBIC)); a = np.array((172, 169, 156.)) * (.50 + .34 * up / 1.2 + .22 * f)[..., None]; low = np.clip((np.linspace(0, 1, h)[:, None] - .7) / .3, 0, 1) * .16 * f; a = a * (1 - low[..., None]) + np.array((92, 86, 70)) * low[..., None]
    p.mat('bag', '#ffffff', .92, tex=Image.fromarray(a.clip(0, 255).astype(np.uint8)), double=True); a2, b2 = m + 1, n + 1; F = []
    for j in range(m):
        for i in range(n): k = j * b2 + i; F += [k, k + b2, k + b2 + 1, k, k + b2 + 1, k + 1]
    p.add('bag', [q for r in rows for q in r], F, [(i / n, j / m) for j in range(a2) for i in range(b2)], smooth=True); p.path('string', [(-.012, -.08, -.045), (-.02, -.045, 0), (.02, -.045, 0), (.012, -.08, -.045)], .003, n=5, bend=.01); p.ring('string', (0, -.095, -.062), .026, .004, axis='z', n=16, m=5)


@prop('gakko_sink_drain', '개수대에서 벽을 따라 내려오는 크림색 배수관. 꺾여서 배수구로 들어간다. 길이 1.05 m(로컬 +x 로 내려간다), 위 z 0.78 m')
def _(p, far):
    p.far = far; n = 10 if far else 24; p.mat('pipe', '#ffffff', .5, tex=paint('#b4a884', 2041, 512, streak=.30, dirt=.50, edge=0.)); p.mat('zinc', '#ffffff', .5, .35, tex=paint('#77746c', 2042, 128, rust=.5)); elbowed(p, 'pipe', [(-.52, 0, .78), (-.52, -.07, .78), (-.52, -.07, .44), (.36, -.07, .30), (.50, -.12, .20), (.50, -.12, -.03)], .036, n, 'pipe', .07); saddle(p, 'zinc', (-.52, -.07, .62), .036, 'z')


@prop('gakko_grate', '바닥의 녹슨 격자 뚜껑과 그 위의 물 담은 페트병 셋. 고양이를 쫓는다고 세워 두었고 하나는 쓰러졌다. 폭 0.62 m, 깊이 0.36 m')
def _(p, far):
    p.far = far; n = 12 if far else 30; p.mat('iron', '#ffffff', .7, .25, tex=paint('#5b5046', 2051, 256, streak=0, rust=.9, dirt=.4)); p.mat('pit', '#0f0f0e', 1.); p.mat('water', '#9fb0ae', .06, alpha=.42); p.mat('cap', '#c9c8c0', .5); p.mat('label', '#b8c4c4', .5)
    p.box('pit', -.30, .30, -.17, .17, .001, .003)
    for x in (-.31, .295): p.box('iron', x, x + .015, -.18, .18, 0, .016)
    for y in (-.18, .165): p.box('iron', -.31, .31, y, y + .015, 0, .016)
    if far: [p.box('iron', -.30, .30, -.15 + .06 * i, -.14 + .06 * i, .004, .014) for i in range(6)]
    else: [p.box('iron', -.295 + .0268 * i, -.291 + .0268 * i, -.165, .165, .003, .015) for i in range(1, 22)]; [p.box('iron', -.295, .295, -.165 + .055 * i, -.160 + .055 * i, .004, .013) for i in range(1, 6)]
    prof = [(.001, .006), (.030, .002), (.043, .010), (.045, .03), (.0425, .06), (.045, .09), (.0425, .12), (.045, .16), (.045, .21), (.036, .245), (.018, .272), (.0135, .282), (.0135, .292)]
    def bottle(): p.lathe('water', prof, n=n, cap0=False); p.lathe('cap', [(.0155, .288), (.0155, .306), (.012, .309)], n=n // 2)
    with p.at(-.20, .10, .015): bottle()
    with p.at(.02, .13, .015, yaw=40): bottle()
    with p.at(.06, -.06, .062, pitch=90, yaw=62): bottle()


@prop('gakko_guide_stone', '계단 어귀의 네모난 돌 안내 기둥. 위가 둥글게 닳았고 옛 글씨가 새겨져 있다. 폭 0.15 m, 높이 0.78 m. 글은 지어냈다')
def _(p, far):
    p.far = far; s = 1 if far else 3
    base = paint('#8a8474', 2062, 256, streak=.35, dirt=.6, fade=.22)
    def cut(d, k): column(d, k, '見晴坂', 78, 159, 96, '#c9c4b4', 1, 1.35); column(d, k, '見晴坂', 74, 155, 96, '#37332a', 1, 1.35)
    ink = np.asarray(supersample((150, 780), lambda d, k: (d.rectangle([0, 0, 150 * k, 780 * k], fill='#808080'), cut(d, k)), 2).convert('L')).astype(float); im = np.asarray(base.resize(ink.shape[::-1], Image.BICUBIC)).astype(float) * (ink / 128)[..., None]; p.mat('text', '#ffffff', .95, tex=Image.fromarray(im.clip(0, 255).astype(np.uint8)))
    p.mat('stone', '#ffffff', .95, tex=base); p.rbox('stone', -.075, .075, -.075, .075, -.12, .78, r=.020, seg=s); p.box('text', -.0555, .0555, -.0756, -.0748, -.09, .755, fit=('-y',))


@prop('gakko_clay_dog', '문 앞에 앉힌 흰 사기 강아지. 높이 0.24 m. 앞이 -y')
def _(p, far):
    p.far = far; n = 12 if far else 30; p.mat('white', '#ffffff', .35, tex=paint('#a39f91', 2071, 256, streak=.25, dirt=.5, edge=0.)); p.mat('brown', '#6e4a30', .4); p.mat('dark', '#1c1815', .3)
    def body(mat, x, y, z, rows):  # 마디 사이를 부드럽게 잇는다
        R = np.array(rows, float); R = np.vstack([2 * R[0] - R[1], R, 2 * R[-1] - R[-2]]); k = 1 if far else 6; out = []
        for i in range(1, len(R) - 2):
            for q in range(k): t = q / k; out.append(.5 * (2 * R[i] + (R[i + 1] - R[i - 1]) * t + (2 * R[i - 1] - 5 * R[i] + 4 * R[i + 1] - R[i + 2]) * t * t + (3 * R[i] - R[i - 1] - 3 * R[i + 1] + R[i + 2]) * t ** 3))
        out.append(R[-2]); p.loft(mat, [oval((x, y + r[1], z + r[0]), X, Y, max(r[2], .002), max(r[3], .002), n, 2.) for r in out])
    body('white', 0, 0, 0, ((0, .015, .055, .070), (.03, .016, .064, .078), (.08, .008, .056, .066), (.125, -.006, .043, .048), (.155, -.014, .034, .036))); body('white', 0, -.022, .185, ((-.047, 0, .004, .004), (-.042, 0, .022, .024), (-.026, 0, .041, .042), (.0, 0, .048, .046), (.026, .002, .040, .038), (.044, .004, .016, .016), (.047, .004, .003, .003)))
    with p.at(0, -.060, .174, pitch=90): p.lathe('white', [(.026, -.02), (.024, .012), (.014, .024), (.001, .028)], n=n)
    with p.at(0, -.088, .181, pitch=90): p.lathe('dark', [(.008, -.004), (.007, .003), (.001, .006)], n=n // 2)
    for q in (-1, 1):
        body('white', q * .030, -.042, 0, ((0, 0, .018, .020), (.03, 0, .016, .018), (.09, .006, .016, .018), (.125, .016, .008, .008))); body('white', q * .031, -.058, 0, ((0, 0, .016, .022), (.010, 0, .019, .026), (.022, .004, .013, .018), (.027, .008, .003, .005))); body('brown', q * .049, -.018, 0, ((.142, 0, .002, .004), (.150, 0, .008, .016), (.180, 0, .010, .020), (.205, 0, .008, .015), (.214, 0, .002, .004)))
        with p.at(q * .017, -.064, .197, pitch=90): p.lathe('dark', [(.0055, -.004), (.005, .002), (.001, .004)], n=n // 3)


@prop('gakko_wall_grass', '옹벽 윗면 틈에 난 강아지풀과 마른 잡초 한 무더기. 폭 0.75 m, 높이 0.24 m')
def _(p, far):
    q = Plant(p, far, 2081); rng = np.random.default_rng(2082); k = 26 if far else 110
    for i in range(k):
        x = rng.normal(0, .17); y = rng.normal(0, .035); a = rng.uniform(0, 6.283); up = rng.uniform(.9, 2.2); d = np.array((math.cos(a), math.sin(a) * .7, up)); d /= np.linalg.norm(d); q.leaf(np.array((x, y, -.01)), d, Z, rng.uniform(.07, .22), .018 if far else .007, rng.uniform(.5, 1.2), .3, int(rng.choice((1, 2, 4, 5))), 1, 'blade', 2 if far else 5)
    if not far:
        for i in range(12): x = rng.normal(0, .15); t = rng.uniform(.15, .25); q.stem([np.array((x, 0, 0)), np.array((x + .02, .01, t * .6)), np.array((x + rng.uniform(-.06, .06), rng.uniform(-.04, .04), t))], .0012, col=4)
