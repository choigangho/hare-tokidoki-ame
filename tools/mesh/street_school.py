"""학교 앞 큰 계단 발치의 소품. 지붕 달린 마을 지도판, 공중전화, 블록 화단, 돌기둥, 붉은 갈고리등, 보행자 표지, 널 안내판,
강관 전봇대와 버팀 기둥, 색 타일 판, 자전거 가로대, 길 끝 반사 기둥이다.

형태는 거리 사진 N179·N189를 보고 잡았고 치수는 눈높이로 어림했다. 글과 지도 이름은 모두 지어냈으며 지도의 길은 tools/terrain/data 의 마을 자료를 그린다.
"""
import json, math
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from street_lib import paint, prop, oval, noise, supersample, sticker
from street_signs import wear, letters, panel, clamp
from street_stone import stone_skin, wrap
from street_plants import Plant

ROOT = Path(__file__).resolve().parents[2]
X, Y, Z = np.eye(3)
MINCHO = ROOT / 'game/assets/fonts/ShipporiMincho-Regular-JIS.ttf'
RED = '#6d3a31'


def wood(tone, seed, w=256, h=512, grey=.25, dirt=.3):
    """세로결 나무. 볕에 바랜 자리는 잿빛이고 아래는 젖어 어둡다. 나이테 무늬가 옹이를 돌아 나간다."""
    rng = np.random.default_rng(seed); c = np.array([int(tone[i:i + 2], 16) for i in (1, 3, 5)], float); y, x = np.mgrid[0:h, 0:w] / w
    bend = .10 * noise(w, h, 90, rng) + .03 * noise(w, h, 24, rng); u = x + bend
    for _ in range(3): kx, ky = rng.uniform(.1, .9), rng.uniform(.1, h / w - .1); d = np.hypot((x - kx) * 1.6, (y - ky) * .55); u = u + .10 * np.exp(-(d / .07) ** 2) * np.sign(x - kx)
    ring = .5 + .5 * np.sin(u * 58 + 3 * noise(w, h, 60, rng)); fibre = np.asarray(Image.fromarray((rng.random((max(4, h // 60), w)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), float) / 255
    a = c * (.76 + .11 * ring ** 2 + .30 * fibre)[..., None]; g = (grey * noise(w, h, 70, rng) * (.6 + .8 * fibre))[..., None]; a = a * (1 - g) + np.array([138, 131, 118]) * g
    crack = np.clip((np.asarray(Image.fromarray(((rng.random((max(4, h // 90), w // 2)) > .965) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), float) / 255 - .25) * 2, 0, 1)[..., None]; a *= 1 - .55 * crack
    v = np.linspace(0, 1, h)[:, None, None]; a *= 1 - dirt * np.clip((v - .8) * 5, 0, 1); return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def verdigris(seed, w=512, h=256):
    """녹청이 앉은 동판. 빗물이 처마 쪽으로 흐른 줄과 아직 갈색이 남은 자리가 있다."""
    rng = np.random.default_rng(seed); y = np.linspace(0, 1, h)[:, None]; n = .5 * noise(w, h, 80, rng) + .3 * noise(w, h, 20, rng) + .2 * noise(w, h, 5, rng)
    run = np.asarray(Image.fromarray((rng.random((3, w // 5)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), float) / 255; k = np.clip(.62 * run + .55 * n - .12, 0, 1)[..., None]
    a = np.array([74, 82, 66]) * (1 - k) + np.array([134, 153, 128]) * k; m = np.clip((n - .60) * 5, 0, 1)[..., None] * .7; a = a * (1 - m) + np.array([88, 72, 52]) * m
    a *= (.90 + .18 * noise(w, h, 7, rng) - .16 * np.clip(y - .8, 0, 1) * 4)[..., None]; return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def bolt(p, mat, at, r=.010, front=True):
    """앞(-y)을 보는 육각 머리와 자리쇠."""
    with p.at(*at, pitch=90): p.lathe(mat, [(r * 1.6, 0), (r * 1.6, r * .25)], n=12, cap0=False); p.lathe(mat, [(r, r * .25), (r, r * .95), (r * .8, r * 1.1)], n=6, cap0=False)


# ---------------------------------------------------------------- 마을 지도판
SPOTS = [((240, 134), '現在地', '#c0392b'), ((226, 178), '学校', '#7a4a86'), ((285, 217), '朝霧社', '#b8553f'), ((190, 62), '踏切', '#4a4d50'), ((150, 60), '駅', '#2f5f9c'),
         ((262, 88), '陸橋', '#4a4d50'), ((310, 100), '商店街', '#c07a28'), ((95, 172), '展望台', '#4f7a45'), ((120, 104), '朝霧湯', '#3f7f95'), ((275, 0), '船着場', '#2f5f9c')]


def town_map(w=1536, h=968):
    """마을 자료의 해안선, 길, 선로, 집을 그대로 그린 안내 그림."""
    data = ROOT / 'tools/terrain/data'; L = json.loads((data / 'lanes_l2.json').read_text()); G = json.loads((data / 'gsi.json').read_text()); H = json.loads((data / 'houses.json').read_text())['houses']; N = json.loads((data / 'lane_net.json').read_text())['edges']
    x0, y0, mpp = -20, -24, 494 / w; k = 2; W, B = w * k, h * k
    at = lambda q: ((q[0] - x0) / mpp * k, B - 178 * k - (q[1] - y0) / mpp * k)
    rng = np.random.default_rng(41); im = Image.new('RGB', (W, B), '#d2deb2'); d = ImageDraw.Draw(im)
    dem = np.load(data / 'base_dem.npz'); z = dem[dem.files[0]] if dem[dem.files[0]].ndim == 2 else None
    if z is not None:  # 높은 곳일수록 짙은 초록 띠
        base = json.loads((data / 'base.json').read_text())['dem']; z = z.astype(float); z = np.nan_to_num(z, nan=0.); mask = Image.fromarray((np.clip(z / 70, 0, 1) * 255).astype(np.uint8)[::-1])
        p0 = at((base['x0'], base['y0'] + base['S'] * z.shape[0])); p1 = at((base['x0'] + base['S'] * z.shape[1], base['y0'])); mask = mask.resize((int(p1[0] - p0[0]), int(p1[1] - p0[1])), Image.BICUBIC); q = np.asarray(mask, float) / 255
        step = np.floor(q * 6) / 6; col = np.array([212, 222, 180]) * (1 - step[..., None]) + np.array([112, 152, 88]) * step[..., None]; im.paste(Image.fromarray(col.astype(np.uint8)), (int(p0[0]), int(p0[1])))
    coast = max(G['coastline']['5103'], key=len); pts = sorted((q for line in G['coastline']['5103'] for q in line if -200 < q[0] < 480), key=lambda q: q[0]); line = [at(q) for q in coast]
    if line[0][0] > line[-1][0]: line = line[::-1]
    d.polygon([(-50, line[0][1]), *line, (W + 50, line[-1][1]), (W + 50, B), (-50, B)], fill='#8fbdd2'); d.line(line, fill='#6f9bb0', width=3 * k)
    for e in H: P = [at(q) for q in e['poly']]; d.polygon(P, fill='#bda98a', outline='#8d8068')
    for e in N: P = [at(q) for q in e['pts']]; d.line(P, fill='#b79a62', width=6 * k, joint='curve'); d.line(P, fill='#f6efd9', width=4 * k, joint='curve')
    for wide, c in ((13, '#c49a4a'), (10, '#f3dd9a')): [d.line([at(q) for q in e['pts']], fill=c, width=wide * k, joint='curve') for e in L['road_cl']]
    for e in L['rail_cl']:
        P = [at(q) for q in e['pts']]; d.line(P, fill='#3d4144', width=4 * k); run = 0.
        for a, b in zip(P, P[1:]):
            s = math.dist(a, b)
            if s < 1: continue
            t = -run % (16 * k)
            while t < s: u = ((b[0] - a[0]) / s, (b[1] - a[1]) / s); q = (a[0] + u[0] * t, a[1] + u[1] * t); d.line([(q[0] - u[1] * 5 * k, q[1] + u[0] * 5 * k), (q[0] + u[1] * 5 * k, q[1] - u[0] * 5 * k)], fill='#3d4144', width=2 * k); t += 16 * k
            run += s
    # 걷기 길: 역에서 큰 계단, 학교를 지나 신사까지 점선으로
    way = [at(q) for q in ((150, 66), (190, 63), (222, 92), (240, 132), (245, 156), (262, 161), (283, 172), (285, 214))]
    for a, b in zip(way, way[1:]):
        n = max(1, int(math.dist(a, b) / (15 * k)))
        for i in range(n): q = [a[j] + (b[j] - a[j]) * i / n for j in (0, 1)]; d.ellipse([q[0] - 4 * k, q[1] - 5 * k, q[0] + 5 * k, q[1] + 5 * k], fill='#c8392a')
    for i in range(46):  # 번호가 붙은 볼거리
        e = N[int(rng.integers(len(N)))]['pts']; q = at(e[len(e) // 2]); r = 11 * k
        if 20 * k < q[0] < W - 20 * k and 120 * k < q[1] < B - 200 * k: d.ellipse([q[0] - r, q[1] - r, q[0] + r, q[1] + r], fill=('#b8553f', '#5a7f4c', '#4a6f98')[i % 3], outline='#f4efe2', width=k); letters(d, k, str(i + 1), q[0] / k, q[1] / k, 14, '#ffffff')
    for q, name, c in SPOTS:
        a = at(q); r = 9 * k; f = 25 if name != '現在地' else 28; wide = f * len(name) + 16; box = [a[0] + 12 * k, a[1] - 40 * k, a[0] + (12 + wide) * k, a[1] - 4 * k]; d.polygon([a, (box[0] + 4 * k, box[3] - 2 * k), (box[0] + 20 * k, box[3] - 2 * k)], fill=c); d.rounded_rectangle(box, 6 * k, fill=c); letters(d, k, name, (box[0] + box[2]) / 2 / k, (box[1] + box[3]) / 2 / k, f, '#fbf7ec')
    # 왼쪽 위 이름표, 오른쪽 위 범례, 아래 색인 칸
    d.rounded_rectangle([-20 * k, -20 * k, 470 * k, 92 * k], 22 * k, fill='#24559a'); letters(d, k, '朝霧 坂の町あんない図', 222, 36, 38, '#f4f3ec'); letters(d, k, 'Asagiri Hillside Walking Map', 222, 72, 19, '#dfe6ee')
    d.rectangle([1180 * k, 18 * k, 1518 * k, 128 * k], fill='#f4f1e6', outline='#8d9790', width=2 * k)
    for i, (c, t) in enumerate((('#c8493a', '坂めぐりの道'), ('#f3dd9a', '車の通る道'), ('#3d4144', '鉄道'))): d.line([(1196 * k, (42 + 31 * i) * k), (1250 * k, (42 + 31 * i) * k)], fill=c, width=7 * k); letters(d, k, t, 1350, 42 + 31 * i, 21, '#333b3d')
    d.rectangle([0, (h - 178) * k, W, B], fill='#f3f1e8'); d.line([(0, (h - 178) * k), (W, (h - 178) * k)], fill='#7f8f92', width=3 * k); names = ('石段の坂', '猫の小路', '柿の木坂', '霧の辻', '古井戸', '見晴し石', '潮見坂', '地蔵堂', '石垣の道', '貸本屋跡', '桟橋通り', '楠の広場')
    for i in range(48): cx, cy = 14 + (i % 8) * 190, h - 160 + (i // 8) * 26; d.ellipse([cx * k, cy * k, (cx + 18) * k, (cy + 18) * k], fill=('#b8553f', '#5a7f4c', '#4a6f98')[i % 3]); letters(d, k, str(i + 1), cx + 9, cy + 9, 11, '#ffffff'); f = ImageFont.truetype(str(ROOT / 'game/assets/fonts/PretendardJP-Medium.otf'), 17 * k); d.text(((cx + 26) * k, (cy + 9) * k), names[(i * 7) % 12], font=f, fill='#3a4346', anchor='lm')
    # 나침반
    cx, cy = 1455 * k, 215 * k; d.ellipse([cx - 34 * k, cy - 34 * k, cx + 34 * k, cy + 34 * k], outline='#4a5558', width=2 * k); d.polygon([(cx, cy - 42 * k), (cx - 10 * k, cy + 6 * k), (cx + 10 * k, cy + 6 * k)], fill='#b03a30'); letters(d, k, '北', cx / k, cy / k + 20, 19, '#4a5558')
    return wear(im.resize((w, h), Image.LANCZOS), 401, .10, .07)


def strip_board(w=1536, h=250):
    def go(d, k):
        d.rectangle([0, 0, w * k, h * k], fill='#23539c'); letters(d, k, '坂めぐりコース出発点', 555, 92, 96, '#f3f3ee'); letters(d, k, 'Starting point for the hillside walk', 555, 190, 46, '#dfe6ee')
        for x in (1130, 1318): d.line([((x + a) * k, (h / 2 + b) * k) for a, b in ((0, -32), (72, -32), (72, -76), (160, 0), (72, 76), (72, 32), (0, 32), (0, -38))], fill='#f3f3ee', width=11 * k, joint='curve')
    return wear(supersample((w, h), go, 2), 402, .06, .14)


@prop('board_map', '지붕 달린 마을 지도판. 폭 2.35 m, 높이 2.85 m. 길은 게임 마을 자료를 그렸고 이름은 지어냈다')
def _(p, far):
    s = 1 if far else 3; m = 6 if far else 12; rng = np.random.default_rng(403)
    p.mat('post', '#ffffff', .82, tex=wood('#462f26', 404)); p.mat('beam', '#ffffff', .85, tex=wood('#3f2b22', 405, dirt=0)); p.mat('copper', '#ffffff', .62, .15, tex=verdigris(406)); p.mat('ridge', '#ffffff', .6, .15, tex=verdigris(407, 512, 128)); p.mat('zinc', '#8b8f8e', .45, .5); p.mat('steel', '#a9adab', .38, .55); p.mat('shoe', '#ffffff', .5, .4, tex=paint('#6f7672', 408, 128, rust=.35, dirt=.6)); p.mat('footing', '#ffffff', .95, tex=paint('#8f8c84', 409, 128, dirt=.5, streak=0))
    p.mat('map', '#ffffff', .30, tex=town_map()); p.mat('strip', '#ffffff', .32, tex=strip_board()); p.mat('back', '#ffffff', .7, tex=wood('#46322a', 410, 512, 256, dirt=0))
    for x in (-.93, .93):
        p.rbox('post', x - .058, x + .058, -.058, .058, .10, 2.44, r=.008, seg=s); p.rbox('shoe', x - .066, x + .066, -.066, .066, .02, .34, r=.006, seg=1); p.rbox('footing', x - .16, x + .16, -.16, .16, -.25, .035, r=.02, seg=s)
        if not far:
            for z in (.12, .26): bolt(p, 'zinc', (x, -.066, z), .011)
        # 지붕을 받치는 앞뒤 팔과 비스듬한 까치발
        p.rbox('beam', x - .040, x + .040, -.40, .40, 2.375, 2.455, r=.006, seg=s)
        for t in (-1, 1): p.bar('beam', (x, t * .05, 2.10), (x, t * .29, 2.40), .055, .060); p.bar('beam', (x, t * .35, 2.47), (x, t * .02, 2.655), .06, .05)
        p.rbox('beam', x - .034, x + .034, -.034, .034, 2.44, 2.67, r=.004, seg=1)
    for y, z in ((-.35, 2.485), (.35, 2.485), (0, 2.665)): p.rbox('beam', -1.13, 1.13, y - .032, y + .032, z - .035, z + .035, r=.006, seg=s)
    for i in range(9):  # 처마 밑 서까래
        x = -1.06 + 2.12 * i / 8
        for t in (-1, 1): p.bar('beam', (x, t * .43, 2.505), (x, t * .01, 2.715), .036, .034)
    # 처마에서 마루까지 다섯 줄로 겹친 동판. 판마다 이음이 어긋나고 끝이 조금씩 들린다.
    rows, wide = 5, 2.34
    for t in (-1, 1):
        for r in range(rows):
            a, b = r / rows, (r + 1.28) / rows; cuts = [0.] + [float(v) for v in np.clip(np.arange(1, 6) / 6 + (.08 if r % 2 else 0) + rng.uniform(-.015, .015, 5), 0, .97)] + [1.]
            for u0, u1 in zip(cuts, cuts[1:]):
                x0, x1 = -wide / 2 + wide * u0 + .002, -wide / 2 + wide * u1 - .002; lift = .009 + rng.uniform(0, .006); f = lambda q, e: (t * (.490 * (1 - q)), 2.535 + .225 * q + e); n = 1 if far else 5; V, UV, F = [], [], []
                for i in range(n + 1):
                    x = x0 + (x1 - x0) * i / n; wav = 0 if far else .003 * math.sin(x * 23 + r) + rng.uniform(-.0015, .0015)
                    for q, e in ((a, lift + wav - .010), (a, lift + wav), (min(b, 1), .003)): y, z = f(q, e); V.append((x, y, z)); UV.append((x / wide + .5, 1 - q))
                for i in range(n):
                    for j in (0, 1): q = [3 * i + j, 3 * (i + 1) + j, 3 * (i + 1) + j + 1, 3 * i + j + 1]; q = q if t < 0 else q[::-1]; F += [q[0], q[1], q[2], q[0], q[2], q[3]]
                p.add('copper', V, F, UV)
        V = [(-wide / 2, t * .485, 2.528), (wide / 2, t * .485, 2.528), (wide / 2, 0, 2.752), (-wide / 2, 0, 2.752)]; p.add('back', V, [0, 2, 1, 0, 3, 2] if t < 0 else [0, 1, 2, 0, 2, 3], [(0, 1), (1, 1), (1, 0), (0, 0)]); p.add('copper', [(x, y, z + .004) for x, y, z in V], [0, 1, 2, 0, 2, 3] if t < 0 else [0, 2, 1, 0, 3, 2], [(0, 1), (1, 1), (1, 0), (0, 0)])
        for x in (-1, 1): p.bar('beam', (x * (wide / 2 - .012), t * .487, 2.505), (x * (wide / 2 - .012), 0, 2.732), .022, .075)
        p.bar('beam', (-wide / 2, t * .481, 2.512), (wide / 2, t * .481, 2.512), .020, .050)
    # 마루: 두 토막을 이은 동판 덮개. 한쪽이 조금 들려 있다.
    for x0, x1, dz in ((-wide / 2 - .03, .12, .0), (.08, wide / 2 + .03, .012)):
        prof = [(-.085, 2.742), (-.080, 2.772), (-.035, 2.812), (.035, 2.812), (.080, 2.772), (.085, 2.742)]; V = [(x, y, z + dz) for x in (x0, x1) for y, z in prof]; k = len(prof); F = sum(([j, k + j, k + j + 1, j, k + j + 1, j + 1] for j in range(k - 1)), []); p.add('ridge', V, F, [(i, j / (k - 1)) for i in (0, 1) for j in range(k)])
        for x, flip in ((x0, True), (x1, False)): p.add('ridge', [(x, y, z + dz) for y, z in prof], sum(([0, j, j + 1] if not flip else [0, j + 1, j] for j in range(1, k - 1)), []), [(.02 * j, .5) for j in range(k)])
    # 판: 알루미늄 테 안의 지도, 그 아래 파란 띠
    p.rbox('back', -.875, .875, -.002, .022, 1.205, 2.315, r=.004, seg=1); p.face('map', (-.852, -.006, 1.232), X, Z, 1.704, 1.062, fit=True)
    for a, b, c, d in ((-.880, .880, 1.202, 1.234), (-.880, .880, 2.292, 2.324), (-.880, -.850, 1.202, 2.324), (.850, .880, 1.202, 2.324)): p.rbox('steel', a, b, -.018, .026, c, d, r=.004, seg=1)
    p.rbox('steel', -.878, .878, -.012, .012, .912, 1.186, r=.003, seg=1); p.face('strip', (-.874, -.0135, .915), X, Z, 1.748, .268, fit=True)
    if not far:
        for x in (-.865, .865):
            for z in (1.22, 1.76, 2.30): bolt(p, 'zinc', (x, -.018, z), .006)
            for z in (.95, 1.15): bolt(p, 'zinc', (x * .99, -.0136, z), .006)
            for z in (1.35, 2.18, 1.05): p.box('zinc', x - .02, x + .02, .022, .040, z - .025, z + .025)
    for z in (1.19, 2.335): p.rbox('beam', -.875, .875, -.026, .030, z - (.0 if z > 2 else .012), z + (.045 if z > 2 else .010), r=.004, seg=1)


# ---------------------------------------------------------------- 공중전화
def arch(w, top, r, n):
    """네모 위에 반원을 얹은 윤곽. 아래 왼쪽에서 시작해 위를 돌아 아래 오른쪽까지."""
    return [(-w, None)] + [(-w * math.cos(a), top - r + r * math.sin(a)) for a in np.linspace(0, math.pi, n)] + [(w, None)]


@prop('phone_box', '반투명 덮개 안의 초록 공중전화. 폭 0.72 m, 깊이 0.62 m, 높이 2.02 m. 상표 없음')
def _(p, far):
    n = 9 if far else 25; s = 1 if far else 3; m = 6 if far else 14
    p.mat('steel', '#ffffff', .32, .65, tex=paint('#878c8b', 420, 256, streak=.22, dirt=.25, edge=.04, fade=.05)); p.mat('black', '#ffffff', .24, tex=paint('#222627', 421, 128, streak=.10, dirt=.05, edge=.02)); p.mat('rubber', '#15181a', .6); p.mat('conc', '#ffffff', .95, tex=stone_skin('#77756e', 422, 256, .15, .06)); p.mat('lime', '#ffffff', .36, tex=paint('#79b03f', 423, 256, streak=.10, dirt=.12, edge=.05, fade=.04)); p.mat('grey', '#5b625e', .5); p.mat('pale', '#d5d8d1', .4)
    p.mat('glass', '#8ea19f', .10, .0, alpha=.07); p.mat('shade', '#5f7371', .18, alpha=.26); p.mat('lamp', '#eeeadd', .4, emit='#4a463a')
    W, T, R, F, B = .345, 1.99, .325, -.30, .29; low = .52
    # 콘크리트 받침과 강판 기둥
    p.rbox('conc', -.34, .34, -.28, .28, -.30, .06, r=.02, seg=s); p.rbox('steel', -.15, .15, .02, .22, .05, low, r=.012, seg=s); p.rbox('steel', -.19, .19, -.02, .26, .055, .075, r=.004, seg=1)
    p.rbox('steel', -W, W, F, B, low - .055, low, r=.016, seg=s)
    if not far: [bolt(p, 'steel', (x, -.02, .068), .008) for x in (-.16, .16)]
    # 뒤쪽에서 옆을 감싸는 둥근 투명판. 아래는 곧고 위는 반원이다.
    out = [(-W * math.cos(a), T - R + R * math.sin(a)) for a in np.linspace(0, math.pi, n)]
    line = [(-W, low)] + out + [(W, low)]; k = len(line)
    for mat, y0, y1, lo, hi in (('glass', F + .03, B - .03, 0, k),):
        V = [(x, y, z) for y in (y0, y1) for x, z in line]; q = sum(([j, j + 1, k + j + 1, j, k + j + 1, k + j] for j in range(k - 1)), []); p.add(mat, V, q, [(y, j / k) for y in (0, 1) for j in range(k)], smooth=True)
    p.add('shade', [(0, B - .02, 1.2)] + [(x, B - .02, z) for x, z in line], sum(([0, j + 1, j + 2] for j in range(k - 1)), []) + [0, k, 1], [(.5, .5)] * (k + 1))
    p.path('steel', [(-W, B - .02, low), (-W, B - .02, T - R)], .013, n=m); p.path('steel', [(W, B - .02, low), (W, B - .02, T - R)], .013, n=m)
    # 검은 머리 덮개: 앞으로 갈수록 넓어지고 앞 가장자리가 안으로 말린다.
    prof = [(B + .015, .0, -.02), (B + .005, .022, .0), (.10, .034, .0), (-.12, .040, .0), (F - .05, .052, .0), (F - .085, .050, .0), (F - .095, .036, .0), (F - .085, .014, .0), (F - .03, -.004, .0), (B - .01, -.004, -.0)]
    ang = np.linspace(-.13, math.pi + .13, n + 4); V = []; UV = []
    for i, (y, g, _) in enumerate(prof):
        for a in ang:
            c, q = -math.cos(a), math.sin(a); r1, r2 = W + g, R + g; V.append((c * r1, y, T - R + q * r2 - (.0 if q > 0 else 0))); UV.append((a / math.pi, i / len(prof)))
    k = len(ang); p.add('black', V, sum(([i * k + j, i * k + j + 1, (i + 1) * k + j + 1, i * k + j, (i + 1) * k + j + 1, (i + 1) * k + j] for i in range(len(prof) - 1) for j in range(k - 1)), []), UV, smooth=True)
    # 앞 문: 스테인리스 테, 투명판, 오른쪽 검은 경첩 셋과 왼쪽 손잡이
    f = F - .012
    for x in (-1, 1): p.rbox('steel', x * W - .022, x * W + .022, f - .016, f + .022, low - .01, T - R + .06, r=.006, seg=s)
    p.rbox('steel', -W, W, f - .016, f + .022, low - .012, low + .034, r=.006, seg=s); p.face('glass', (-W + .02, f, low + .03), X, Z, 2 * W - .04, T - R - low + .06, fit=True)
    p.add('glass', [(0, f, T - R + .09)] + [(-(W - .02) * math.cos(a), f, T - R + (R - .02) * math.sin(a)) for a in np.linspace(.27, math.pi - .27, n)], sum(([0, j + 2, j + 1] for j in range(n - 1)), []), [(.5, .5)] * (n + 1))
    for z in (.70, 1.16, 1.30): p.rbox('rubber', W - .040, W + .030, f - .030, f - .012, z - .026, z + .026, r=.006, seg=s); p.path('rubber', [(W + .020, f - .026, z - .032), (W + .020, f - .026, z + .032)], .010, n=m)
    p.path('rubber', [(-W + .004, f - .012, 1.20), (-W + .004, f - .044, 1.22), (-W + .004, f - .044, 1.36), (-W + .004, f - .012, 1.38)], .009, n=m, bend=.02)
    # 안쪽: 천장등, 뒤판, 선반
    p.rbox('steel', -.17, .17, -.10, .14, T - .085, T - .045, r=.008, seg=s); p.rbox('lamp', -.15, .15, -.08, .12, T - .100, T - .084, r=.006, seg=1); p.rbox('steel', -.21, .21, B - .075, B - .045, .86, 1.62, r=.008, seg=s); p.rbox('steel', -.27, .27, -.04, B - .045, .835, .860, r=.008, seg=s)
    # 알림 종이: 글씨를 알아볼 수 없는 표
    p.mat('note', '#ffffff', .6, tex=sticker(192, 96, 424, '#3f7d4d')); p.plate('note', 0, B - .080, 1.52, .30, .085)
    # 전화기
    with p.at(.015, .02, .862):
        side = [(-.115, 0), (-.115, .13), (-.02, .43), (.16, .46), (.16, 0)]; V = []; w = .175
        for x in (-w, w): V += [(x, y, z) for y, z in side]
        p.add('lime', V, [0, 1, 2, 0, 2, 3, 0, 3, 4, 5, 7, 6, 5, 8, 7, 5, 9, 8], [(.5 + y, 1 - z * 2) for y, z in side] * 2)
        for a, b in ((0, 1), (1, 2), (2, 3)): q = [side[a], side[b]]; p.add('lime', [(-w, *q[0]), (w, *q[0]), (w, *q[1]), (-w, *q[1])], [0, 1, 2, 0, 2, 3], [(0, 1), (1, 1), (1, 0), (0, 0)])
        for x in (-w, w): p.path('lime', [(x, *side[0]), (x, *side[1]), (x, *side[2]), (x, *side[3])], .010, n=m, bend=.02)
        # 비스듬한 앞면: 로컬 z 가 앞, y 가 위
        tilt = math.degrees(math.atan2(.095, .30))
        with p.at(0, -.067, .28, pitch=90 - tilt):
            g = .002; p.rbox('grey', -.055, .160, -.135, .140, -.004, .006, r=.005, seg=s)
            def lcd(d, k): d.rectangle([0, 0, 160 * k, 48 * k], fill='#8fa08a'); letters(d, k, 'カードまたは硬貨を', 80, 16, 15, '#26302a'); letters(d, k, '入れてください', 80, 34, 15, '#26302a')
            p.mat('lcd', '#ffffff', .2, tex=supersample((160, 48), lcd), emit='#1c241c', emit_tex=True); p.rbox('rubber', -.040, .100, .078, .128, .004, .010, r=.003, seg=1); p.add('lcd', [(-.033, .084, .0106), (.093, .084, .0106), (.093, .122, .0106), (-.033, .122, .0106)], [0, 1, 2, 0, 2, 3], [(0, 1), (1, 1), (1, 0), (0, 0)])
            def keys(d, k):
                d.rectangle([0, 0, 192 * k, 256 * k], fill='#c9ccc5')
                for i, t in enumerate('123456789*0#'): x, y = 32 + 64 * (i % 3), 32 + 64 * (i // 3); d.rounded_rectangle([(x - 25) * k, (y - 24) * k, (x + 25) * k, (y + 24) * k], 7 * k, fill='#eceee8', outline='#8c918b', width=2 * k); letters(d, k, t, x, y, 34, '#2c3234')
            im = supersample((192, 256), keys); p.mat('keys', '#ffffff', .4, tex=im); p.rbox('pale', -.042, .068, -.100, .046, .004, .009, r=.003, seg=1)
            for i in range(12):
                x, y = -.020 + .033 * (i % 3), .028 - .034 * (i // 3); a, b = (i % 3) / 3, (i // 3) / 4; q = .0125; V = [(x - q, y - q, .0145), (x + q, y - q, .0145), (x + q, y + q, .0145), (x - q, y + q, .0145)]
                p.box('pale', x - q, x + q, y - q, y + q, .008, .0144); p.add('keys', V, [0, 1, 2, 0, 2, 3], [(a + .06, b + .22), (a + .273, b + .22), (a + .273, b + .03), (a + .06, b + .03)])
            p.rbox('steel', .088, .150, .030, .128, .004, .016, r=.004, seg=s); p.box('rubber', .114, .124, .055, .110, .0155, .0172); p.rbox('steel', .088, .150, -.060, .010, .004, .014, r=.004, seg=s); p.box('rubber', .094, .144, -.030, -.024, .0135, .0152); p.mat('red', '#a8322a', .4); p.lathe_at('red', .119, -.095, .006, [(.016, 0), (.016, .010), (.012, .013)], m)
        p.rbox('rubber', .045, .130, -.121, -.110, .035, .095, r=.005, seg=s); p.rbox('grey', .055, .120, -.124, -.119, .042, .088, r=.004, seg=1)
        # 왼쪽 거치대의 수화기와 꼬인 줄
        with p.at(-.118, -.082, .275, pitch=-tilt):
            for z in (-.10, .10): p.rbox('grey', -.036, .036, -.010, .010, z - .034, z + .034, r=.008, seg=s)
            hand = [oval((0, -.024 - q, z), X, Y, a, b, 8 if far else 18, 2.8) for z, a, b, q in ((-.128, .020, .012, .0), (-.120, .031, .022, .004), (-.088, .031, .024, .006), (-.066, .021, .016, .022), (0, .019, .014, .030), (.066, .021, .016, .022), (.088, .031, .024, .006), (.120, .031, .022, .004), (.128, .020, .012, .0))]; p.loft('lime', hand)
        t = np.linspace(0, 1, 14 if far else 150); path = np.stack([-.118 + .16 * t, -.115 - .03 * np.sin(math.pi * t), .125 - .30 * np.sin(math.pi * t) * (1 - .35 * t) - .06 * t], 1)
        if not far: path = path + .0065 * np.stack([np.cos(t * 2 * math.pi * 26), np.sin(t * 2 * math.pi * 26), 0 * t], 1)
        p.path('rubber', list(path), .0026, n=4, bend=0, steps=2)
    # 선반 밑의 번호책 두 권
    p.rbox('pale', -.20, .02, .02, .20, .655, .690, r=.004, seg=1); p.rbox('grey', -.195, .015, .025, .195, .692, .722, r=.004, seg=1); p.rbox('steel', -.22, .22, .0, .22, .640, .652, r=.004, seg=1)


# ---------------------------------------------------------------- 블록 화단
@prop('bed_block', '시멘트 블록 세 단 화단과 통나무 테, 군자란 덤불. 폭 1.55 m, 깊이 0.92 m, 잎까지 높이 1.4 m')
def _(p, far):
    s = 1 if far else 2; rng = np.random.default_rng(430); W, D, H = 1.50, .90, .19
    for i, c in enumerate(('#7f7e78', '#75746f', '#878580')): p.mat(f'block{i}', '#ffffff', .95, tex=stone_skin(c, 431 + i, 256, .30, .07))
    p.mat('joint', '#ffffff', .95, tex=stone_skin('#9a978e', 434, 128, .1, .05)); p.mat('gravel', '#ffffff', 1., tex=stone_skin('#857d70', 435, 256, .15, .30)); p.mat('log', '#ffffff', .9, tex=wood('#6d5a47', 436, 128, 128, grey=.5)); p.mat('cut', '#8d7a60', .95)
    def run(x0, x1, y0, y1, z, lng, off):
        """한 줄의 블록. 이음은 줄눈만큼 비운다."""
        a, b = (x0, x1) if lng == 'x' else (y0, y1); t = a - off
        while t < b - .01:
            u, v = max(t, a), min(t + .40, b); t += .40
            if v - u < .03: continue
            j = rng.uniform(-.003, .003, 2); g = .004; box = (u + g, v - g, y0 + j[0], y1 + j[0]) if lng == 'x' else (x0 + j[0], x1 + j[0], u + g, v - g); p.rbox(f'block{rng.integers(3)}', *box, z + g, z + H - g, r=.009, seg=s)
    for r in range(3):
        z = r * H + .02; o = .20 if r % 2 else 0.; run(-W / 2, W / 2, -D, -D + .12, z, 'x', o)
        for x in (-W / 2, W / 2 - .12): run(x, x + .12, -D + .125, 0, z, 'y', .20 - o)
    p.box('joint', -W / 2 + .007, W / 2 - .007, -D + .007, -.0, -.25, 3 * H + .012, skip=('-z',))
    top = 3 * H + .02; n = 6 if far else 14; V, UV, F = [], [], []
    for i in range(n + 1):
        for j in range(n + 1): x, y = -W / 2 + .05 + (W - .10) * i / n, -D + .05 + (D - .05) * j / n; e = min(i, n - i, j, n - j) / n; V.append((x, y, top + .075 * min(1, e * 5) + (0 if far or e == 0 else rng.uniform(-.008, .012)))); UV.append((x / .5, y / .5))
    for i in range(n):
        for j in range(n): q = [i * (n + 1) + j, (i + 1) * (n + 1) + j, (i + 1) * (n + 1) + j + 1, i * (n + 1) + j + 1]; F += [q[0], q[1], q[2], q[0], q[2], q[3]]
    p.add('gravel', V, F, UV, smooth=True)
    if not far:  # 자갈 알갱이
        for _ in range(170): x, y = rng.uniform(-W / 2 + .12, W / 2 - .12), rng.uniform(-D + .13, -.08); r = rng.uniform(.006, .017); p.lathe_at('gravel', x, y, top + .062, [(r, 0), (r * .9, r * .6), (r * .3, r)], 5)
    # 가는 통나무 테: 키가 들쭉날쭉하고 자른 면이 밝다.
    spots = [(x, -D + .085) for x in np.arange(-W / 2 + .07, W / 2 - .05, .052)] + [(x, y) for x in (-W / 2 + .07, W / 2 - .07) for y in np.arange(-D + .14, -.05, .052)]
    for x, y in spots:
        if rng.random() < .06: continue
        r = rng.uniform(.020, .026); h = rng.uniform(.07, .125)
        with p.at(x, y, top - .02, yaw=rng.uniform(0, 360), pitch=rng.uniform(-4, 4)): p.lathe('log', [(r, 0), (r, h - .004), (r * .85, h)], n=5 if far else 9, cap0=False, cap_mat='cut')
    # 바깥으로 휘어 늘어지는 긴 잎
    q = Plant(p, far, 437)
    for cx, cy, size, count in ((.06, -.50, 1.28, 48), (-.30, -.46, 1.02, 30), (.42, -.52, 1.0, 30)):
        for i in range(count // 2 if far else count):
            a = i * 2.39996 + cx * 9; k = (i + .5) / (count // 2 if far else count); up = .55 + 1.9 * (1 - k); d = np.array((math.cos(a), math.sin(a), up)); L = size * q.rng.uniform(.50, .74); root = (cx + .045 * math.cos(a), cy + .045 * math.sin(a), top + .05)
            q.leaf(root, d, (-math.cos(a) * .4, -math.sin(a) * .4, 1), L, q.rng.uniform(.030, .042) * (1.35 if far else 1), q.rng.uniform(1.0, 1.9), .45, int(q.rng.choice([1, 2, 3, 5, 6, 3])), 1, 'blade', 8)
        for i in range(0 if far else 5): a = q.rng.uniform(0, 6.28); q.leaf((cx + .10 * math.cos(a), cy + .10 * math.sin(a), top + .062), (math.cos(a), math.sin(a), .12), Z, .34 * size, .028, .55, .2, 7, 1, 'blade', 5)


# ---------------------------------------------------------------- 돌기둥
@prop('post_route', '길 이름을 새긴 화강암 기둥과 뒤의 막돌. 높이 1.12 m. 이름은 지어냈다')
def _(p, far):
    s = 1 if far else 3; p.mat('stone', '#ffffff', .88, tex=stone_skin('#a5a19a', 440, 512, .12, .26)); p.mat('rough', '#ffffff', .95, tex=stone_skin('#7d766a', 441, 256, .4, .12)); r = .105; H = .955
    p.rbox('stone', -r, r, -r, r, -.25, H - .012, r=.007, seg=s); p.rbox('stone', -r + .009, r - .009, -r + .009, r - .009, H - .02, H + .004, r=.002, seg=1); p.rbox('stone', -r - .003, r + .003, -r - .003, r + .003, H, H + .105, r=.010, seg=s)
    a, z = r + .003, H + .095; V = [(-a, -a, z), (a, -a, z), (a, a, z), (-a, a, z), (0, 0, z + .060)]; p.add('stone', V, [0, 1, 4, 1, 2, 4, 2, 3, 4, 3, 0, 4], [(0, 0), (.3, 0), (.3, .3), (0, .3), (.15, .15)])
    wrap(p, 'stone', .55)
    f = lambda px: ImageFont.truetype(str(MINCHO), px); im = Image.new('L', (256, 1024), 0); d = ImageDraw.Draw(im)
    for i, c in enumerate('坂めぐり'): d.text((128, 70 + 78 * i), c, font=f(76), fill=255, anchor='mm', stroke_width=2)
    for i, c in enumerate('朝霧社'): d.text((128, 480 + 172 * i), c, font=f(156), fill=255, anchor='mm', stroke_width=4)
    # 새긴 획: 먹이 남은 바닥, 위쪽 그늘, 아래쪽에 볕이 드는 턱
    m = np.asarray(im.filter(ImageFilter.GaussianBlur(.8)), float) / 255; rng = np.random.default_rng(442); lit = np.clip(np.roll(m, 4, 0) - m, 0, 1); dark = np.clip(m - np.roll(m, 5, 0), 0, 1); c = np.array([52, 50, 46]) * (.85 + .5 * noise(256, 1024, 6, rng))[..., None]; c = c * (1 - .6 * dark[..., None]); c = np.where((lit > .3)[..., None], np.array([196, 191, 180]), c); al = np.clip(m * (.80 + .3 * noise(256, 1024, 9, rng)) + lit * .75, 0, 1)
    p.mat('carve', '#ffffff', .95, tex=Image.fromarray(np.dstack([c, al * 255]).clip(0, 255).astype(np.uint8), 'RGBA'), mask=True); p.face('carve', (-.093, -r - .0012, .075), X, Z, .186, .80, fit=True)
    # 뒤에 기대선 낮은 막돌
    n = 8 if far else 18; rings = [oval((.10 + .02 * math.sin(z * 9), .23, z), X, Y, a, b, n, 3) + np.random.default_rng(int(z * 100) + 47).uniform(-.012, .012, (n, 3)) for z, a, b in ((-.2, .13, .10), (.10, .135, .105), (.35, .12, .10), (.55, .105, .085), (.62, .06, .05))]; p.loft('rough', rings); wrap(p, 'rough', .5)


# ---------------------------------------------------------------- 붉은 갈고리등
def fluted(p, mat, r0, r1, z0, z1, ribs, n, depth=.009):
    """세로 골이 난 기둥. 골 끝은 위아래에서 둥글게 사라진다."""
    k = ribs * n; A = np.linspace(0, 2 * math.pi, k + 1); zs = [z0, z0 + .012, z0 + .035, z1 - .035, z1 - .012, z1]; g = [0, .35, 1, 1, .35, 0]; V, UV, F = [], [], []
    for z, q in zip(zs, g):
        r = r0 + (r1 - r0) * (z - z0) / (z1 - z0)
        for a in A: u = (a * ribs / 2 / math.pi) % 1; e = r - depth * q * math.sqrt(max(0, 1 - ((u - .5) / .40) ** 2)); V.append((e * math.cos(a), e * math.sin(a), z)); UV.append((a / 6.283, 1 - (z - z0) / (z1 - z0)))
    for i in range(len(zs) - 1):
        for j in range(k): q = [i * (k + 1) + j, i * (k + 1) + j + 1, (i + 1) * (k + 1) + j + 1, (i + 1) * (k + 1) + j]; F += [q[0], q[1], q[2], q[0], q[2], q[3]]
    p.add(mat, V, F, UV, smooth=True)


@prop('lamp_hook', '골이 난 주물 받침의 붉은 갈고리 가로등. 높이 4.45 m. 등은 로컬 +x 쪽')
def _(p, far):
    n = 14 if far else 36; m = 8 if far else 18; p.crease = math.cos(math.radians(50)); p.mat('red_paint', '#ffffff', .48, .10, tex=paint(RED, 450, 512, streak=.16, rust=.22, dirt=.25, edge=0, fade=.10)); p.mat('fine_paint', '#ffffff', .48, .10, tex=paint(RED, 451, 256, streak=.18, rust=.10, dirt=0, edge=0, fade=.10)); p.mat('footing', '#ffffff', .95, tex=paint('#8a877f', 452, 128, dirt=.6, streak=0)); p.mat('dark', '#1f1c1b', .7)
    p.lathe('footing', [(.25, -.12), (.245, .010), (.17, .020)], n=n, cap0=False)
    p.lathe('red_paint', [(.185, .010), (.185, .040), (.178, .050), (.160, .056), (.158, .085), (.148, .100), (.140, .130), (.143, .140)], n=n, cap0=False, cap1=False)
    if not far:
        for i in range(6):
            with p.at(.168 * math.cos(i * math.pi / 3), .168 * math.sin(i * math.pi / 3), .050): p.lathe('dark', [(.013, 0), (.013, .012), (.007, .013), (.007, .024)], n=6, cap0=False)
    fluted(p, 'red_paint', .136, .122, .14, .92, 22, 1 if far else 8)
    p.lathe('red_paint', [(.128, .915), (.146, .928), (.150, .945), (.146, .962), (.130, .972), (.128, .985), (.136, .998), (.128, 1.012), (.108, 1.022)], n=n, cap0=False, cap1=False)
    fluted(p, 'red_paint', .104, .086, 1.02, 1.60, 22, 1 if far else 8, .007)
    p.lathe('red_paint', [(.090, 1.595), (.108, 1.608), (.111, 1.622), (.104, 1.636), (.088, 1.644), (.086, 1.690), (.092, 1.702), (.080, 1.716), (.056, 1.730)], n=n, cap0=False, cap1=False)
    p.lathe('fine_paint', [(.053, 1.72), (.050, 2.6), (.045, 3.94)], n=n, cap0=False, cap1=False)
    p.lathe('fine_paint', [(.046, 3.90), (.056, 3.905), (.056, 3.955), (.050, 3.965), (.034, 3.975), (.027, 3.99)], n=n, cap0=False, cap1=False)
    if not far:  # 점검 뚜껑과 나사
        p.rbox('red_paint', -.050, .050, -.1445, -.118, .36, .60, r=.006, seg=2)
        for z in (.385, .575): bolt(p, 'dark', (0, -.1445, z), .006)
    c = .285; z = 4.03; hook = [(0, 0, 3.96), (0, 0, z)] + [(c - c * math.cos(a), 0, z + c * 1.18 * math.sin(a)) for a in np.linspace(.15, math.pi * .97, 9 if far else 26)]; p.path('fine_paint', hook, .0235, n=m, bend=.0, steps=2)
    ex, ez = hook[-1][0], hook[-1][2]
    with p.at(ex, 0, ez, roll=7):
        p.lathe('fine_paint', [(.026, .012), (.038, .004), (.038, -.055), (.030, -.062)], n=m, cap0=False)
        # 얕은 갓. 겉과 안을 따로 만든다.
        p.lathe('fine_paint', [(.246, -.150), (.250, -.146), (.236, -.128), (.180, -.104), (.110, -.086), (.062, -.074), (.050, -.050), (.030, -.045)], n=n, cap0=False); p.mat('inner', '#c9c3b2', .5); p.lathe('inner', [(.060, -.092), (.110, -.098), (.180, -.115), (.236, -.140), (.246, -.150)], n=n, cap0=False, cap1=False)
        p.lathe('fine_paint', [(.104, -.170), (.112, -.160), (.112, -.105), (.10, -.100)], n=n, cap0=False, cap1=False)
        p.mat('globe', '#ece9dc', .07, alpha=.42); R = .172; q = np.linspace(-math.pi / 2, .92, 7 if far else 18); p.lathe('globe', [(max(.0005, R * math.cos(a)), -.292 + R * .98 * math.sin(a)) for a in q], n=n, cap0=False, cap1=False)
        p.mat('bulb', '#f2ecd8', .35, emit='#3a3426'); p.lathe('bulb', [(.0005, -.345), (.030, -.338), (.047, -.305), (.040, -.265), (.022, -.225), (.020, -.165)], n=m, cap0=False, cap1=False); p.lathe('dark', [(.022, -.225), (.024, -.160)], n=m, cap0=False)


# ---------------------------------------------------------------- 표지와 안내판
@prop('sign_walk', '보행자 전용과 주차 금지 표지, 시간 보조판을 단 기둥. 높이 3.05 m. 앞은 +Z')
def _(p, far):
    n = 24 if far else 56; p.mat('pipe', '#ffffff', .45, .25, tex=paint('#c3c7c4', 460, 256, streak=.3, rust=.18, dirt=.4, edge=0)); p.mat('zinc', '#8b8f8e', .5, .4); p.mat('back', '#ffffff', .5, .3, tex=paint('#9a9e9c', 461, 128, streak=.4, dirt=.1)); p.mat('footing', '#ffffff', .95, tex=paint('#8f8c84', 462, 128, dirt=.5, streak=0))
    p.lathe('pipe', [(.0302, -.1), (.0302, 3.03), (.0302, 3.035), (.026, 3.05)], n=10 if far else 24, cap0=False); p.lathe('footing', [(.115, -.05), (.11, .010), (.036, .024)], n=n // 2, cap0=False, cap1=False)
    def walk(d, k):
        s = 512; d.rectangle([0, 0, s * k, s * k], fill='#e9e8e2'); d.ellipse([14 * k, 14 * k, 498 * k, 498 * k], fill='#1f5fa8'); E = '#f0f0ea'; P = lambda q: d.polygon([(a * k, b * k) for a, b in q], fill=E); O = lambda x, y, r: d.ellipse([(x - r) * k, (y - r) * k, (x + r) * k, (y + r) * k], fill=E)
        # 어른과 손을 잡은 아이
        O(224, 122, 31); P([(196, 164), (252, 164), (268, 262), (262, 420), (232, 420), (226, 300), (210, 300), (184, 420), (152, 420), (184, 270)]); P([(196, 166), (208, 186), (172, 268), (148, 258)]); P([(246, 166), (268, 178), (318, 262), (300, 276), (240, 210)])
        O(344, 226, 25); P([(322, 258), (366, 258), (372, 338), (374, 420), (350, 420), (344, 360), (330, 420), (304, 420), (320, 340)]); P([(326, 260), (330, 282), (308, 282), (302, 262)]); P([(362, 260), (396, 318), (384, 328), (358, 292)])
    def stop(d, k): s = 512; d.rectangle([0, 0, s * k, s * k], fill='#e9e8e2'); d.ellipse([10 * k, 10 * k, 502 * k, 502 * k], fill='#b52a2c'); d.ellipse([66 * k, 66 * k, 446 * k, 446 * k], fill='#1f4f9c'); w = 27; d.polygon([(a * k, b * k) for a, b in ((122 - w * .7, 122 + w * .7), (122 + w * .7, 122 - w * .7), (390 + w * .7, 390 - w * .7), (390 - w * .7, 390 + w * .7))], fill='#b52a2c')
    def when(d, k): d.rectangle([0, 0, 384 * k, 320 * k], fill='#eceae2'); d.rounded_rectangle([7 * k, 7 * k, 377 * k, 313 * k], 16 * k, outline='#2a2f33', width=4 * k); letters(d, k, '歩行者専用', 192, 66, 62, '#25405f'); letters(d, k, '7 - 9', 192, 158, 84, '#24282a'); letters(d, k, '自転車を除く', 192, 252, 48, '#24282a')
    A = np.linspace(0, 2 * math.pi, n, endpoint=False)
    for name, z, r, go, seed in (('walk', 2.72, .30, walk, 463), ('stop', 1.86, .225, stop, 464)):
        p.mat(name, '#ffffff', .36, tex=wear(supersample((512, 512), go, 2), seed, .10, .16, .05)); panel(p, far, [(r * math.cos(a), z + r * math.sin(a)) for a in A], -.052, .003, name, 'back')
        if not far: p.ring('back', (0, -.0505, z), r, .0035, n=n, m=5)
        for q in (-.45, .45): p.box('zinc', -r * .6, r * .6, -.049, -.030, z + r * q - .014, z + r * q + .014); clamp(p, z + r * q, .031)
    p.mat('when', '#ffffff', .4, tex=wear(supersample((384, 320), when, 2), 465, .12, .2, .04)); p.plate('when', 0, -.052, 2.10, .34, .285, t=.003, back_mat='back')
    for z in (2.16, 2.32): p.box('zinc', -.12, .12, -.049, -.030, z - .012, z + .012); clamp(p, z, .031)


@prop('board_slats', '세로 널 두 장을 붙인 나무 길 안내판. 높이 1.75 m, 폭 0.46 m. 글은 지어냈다')
def _(p, far):
    s = 1 if far else 3; p.mat('pine', '#ffffff', .8, tex=wood('#a47b4c', 470, 256, 512, .35)); p.mat('dark', '#ffffff', .85, tex=wood('#6f4f33', 471, 128, 512, .3)); p.mat('pipe', '#ffffff', .5, .35, tex=paint('#8d918f', 472, 128, rust=.4, streak=.3)); p.mat('zinc', '#8b8f8e', .45, .5)
    p.lathe('pipe', [(.024, -.1), (.024, 1.70), (.020, 1.712)], n=8 if far else 18, cap0=False)
    for side in (-1, 1):  # 앞뒤에서 기둥을 감싼 널
        y = side * .050
        for i, x in enumerate((-.155, 0, .155)): p.rbox('pine', x - .074, x + .074, y - .013, y + .013, .72 + .006 * i, 1.67 - .005 * i, r=.005, seg=s)
        for z in (.86, 1.53): p.rbox('dark', -.225, .225, y - side * .034 - .014 if side > 0 else y + .020, y - .006 if side > 0 else y + .048, z - .035, z + .035, r=.004, seg=1)
        if not far:
            for z in (.86, 1.53):
                for x in (-.185, -.125, .125, .185):
                    if side < 0: bolt(p, 'zinc', (x, y - .013, z), .006)
    im = Image.new('RGBA', (512, 1024), (58, 40, 26, 0)); d = ImageDraw.Draw(im); f = lambda px: ImageFont.truetype(str(MINCHO), px)
    for i, c in enumerate('石段の道'): d.text((256, 130 + 150 * i), c, font=f(140), fill=(52, 37, 25, 235), anchor='mm', stroke_width=3)
    for x, t in ((95, '学校へ'), (420, '海へ')): [d.text((x, 300 + 84 * i), c, font=f(76), fill=(52, 37, 25, 225), anchor='mm', stroke_width=1) for i, c in enumerate(t)]
    d.polygon([(256, 800), (206, 870), (238, 870), (238, 950), (274, 950), (274, 870), (306, 870)], fill=(120, 44, 32, 230)); p.mat('ink', '#ffffff', .9, tex=im, mask=True); p.face('ink', (-.225, -.0645, .74), X, Z, .45, .90, fit=True)
    p.rbox('dark', -.265, .265, -.085, .085, 1.680, 1.705, r=.006, seg=s)


# ---------------------------------------------------------------- 강관 전봇대
def slim(z): return .150 - .0052 * z


def stripes(seed, n=12, w=512, h=256):
    """검은 바탕에 노란 세로줄을 붙인 보호띠."""
    rng = np.random.default_rng(seed); x = np.arange(w)[None, :] / w; t = np.clip((np.abs((x * n) % 1 - .5) - .24) * 40 + .5, 0, 1)[..., None] * np.ones((h, 1, 1)); a = np.array([206, 158, 44]) * t + np.array([33, 33, 32]) * (1 - t); q = noise(w, h, 40, rng); scuff = np.clip((.5 * noise(w, h, 5, rng) + .5 * noise(w, h, 24, rng) - .68) * 9, 0, 1)[..., None] * .7
    a = a * (.82 + .22 * q)[..., None] * (1 - scuff) + np.array([150, 146, 134]) * scuff; return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def tube_pole(p, far, r, h, seed, base=1.05, wide=.62):
    """아연 도금 강관 기둥과 밑동의 노란 띠."""
    n = p.N; p.mat('tube', '#ffffff', .42, .35, tex=paint('#b7bdbd', seed, 512, streak=.42, rust=.0, dirt=.0, edge=0, fade=.07)); p.mat('foot', '#ffffff', .5, .3, tex=paint('#aeb3b1', seed + 1, 256, streak=.35, rust=.30, dirt=.8, edge=0)); p.mat('stripe', '#ffffff', .5, tex=stripes(seed + 2)); p.mat('zinc_paint', '#ffffff', .5, .35, tex=paint('#8f9492', seed + 3, 128, rust=.35, streak=.3)); p.mat('black', '#ffffff', .55, tex=paint('#232627', seed + 4, 128, streak=.25, dirt=.2, edge=0))
    p.lathe('foot', [(r(z), z) for z in (-.6, 0, .6, base + .02)], n=n, cap0=False, cap1=False); p.lathe('tube', [(r(z), z) for z in (base, h * .35, h * .6, h * .8, h - .02)] + [(r(h) - .012, h)], n=n, cap0=False)
    f = lambda z, k: (r(z) + k, z); p.lathe('stripe', [f(base, .001), f(base, .007), f(base + wide, .007), f(base + wide, .001)], n=n, cap0=False, cap1=False)
    p.lathe('zinc_paint', [f(h * .52 - .05, .001), f(h * .52 - .045, .006), f(h * .52 + .045, .006), f(h * .52 + .05, .001)], n=n, cap0=False, cap1=False)


def strap(p, z, r, h=.028):
    p.lathe('zinc_paint', [(r, z - h / 2), (r + .004, z - h / 2), (r + .004, z + h / 2), (r, z + h / 2)], n=p.N, cap0=False, cap1=False)
    if not p.far: p.box('zinc_paint', -.018, .018, -r - .030, -r, z - h / 2, z + h / 2); p.seg('zinc_paint', (-.028, -r - .018, z), (.028, -r - .018, z), .006, n=6)


@prop('pole_steel', '가는 강관 전봇대. 높이 9.6 m. 밑동의 노란 세로줄, 검은 케이블 덮개, 디딤 못, 통신선 걸이')
def _(p, far):
    p.far, p.N = far, 14 if far else 32; m = 6 if far else 12; tube_pole(p, far, slim, 9.6, 480)
    # 뒤쪽을 타고 오르는 반원 덮개
    k = 6 if far else 14; A = np.linspace(-.2, math.pi + .2, k); rings = [np.array([(.056 * math.cos(a), slim(z) - .010 + .060 * math.sin(a), z) for a in A]) for z in (-.05, 3.05)]; p.loft('black', rings)
    for z in (.42, 1.90, 2.45, 2.95): strap(p, z, slim(z) + .008)
    p.path('black', [(.0, slim(3.) + .025, 3.0), (.0, slim(5) + .020, 5.0), (.0, slim(7.2) + .018, 7.2)], .017, n=m); p.path('black', [(.035, slim(3.) + .020, 3.0), (.035, slim(5) + .014, 5.6)], .011, n=m)
    for i, z in enumerate(np.arange(2.75, 9.0, .45)):
        t = 1 if i % 2 else -1; r = slim(z); p.seg('zinc_paint', (t * (r - .01), 0, z), (t * (r + .13), 0, z), .008, n=5 if far else 8)
        if not far:
            with p.at(t * (r + .13), 0, z, roll=90 * t): p.lathe('zinc_paint', [(.015, 0), (.015, .008)], n=8)
    # 위쪽 전선 걸이: 짧은 완금 하나와 옆 걸이 셋
    p.mat('china', '#d9d8d0', .22); p.rbox('zinc_paint', -.62, .62, -.19, -.125, 8.95, 9.015, r=.005, seg=1); strap(p, 8.98, slim(8.98) + .01, .06)
    for x in (-.55, -.20, .20, .55): p.lathe_at('china', x, -.157, 9.015, [(.014, 0), (.030, .012), (.034, .030), (.022, .044), (.030, .060), (.026, .080), (.010, .086)], 8 if far else 18)
    for t in (-1, 1): p.bar('zinc_paint', (t * .42, -.165, 8.95), (t * .05, -.10, 8.55), .005, .03)
    for z in (6.95, 6.60, 6.10):
        strap(p, z, slim(z) + .006, .04); p.bar('zinc_paint', (slim(z), 0, z), (slim(z) + .075, 0, z), .026, .026)
        if not far: p.ring('zinc_paint', (slim(z) + .078, 0, z), .020, .0055, n=14, m=6)
    p.rbox('black', -.065, .065, -slim(5.3) - .14, -slim(5.3) - .012, 5.05, 5.50, r=.02, seg=1 if far else 3); strap(p, 5.42, slim(5.42) + .006)
    # 번호판
    def number(d, k): d.rectangle([0, 0, 128 * k, 300 * k], fill='#dcdccf'); d.rectangle([5 * k, 5 * k, 123 * k, 295 * k], outline='#2a3b52', width=3 * k); letters(d, k, '学校坂', 64, 96, 52, '#25364c', True); letters(d, k, '7', 64, 238, 78, '#25364c')
    p.mat('plate', '#ffffff', .45, tex=wear(supersample((128, 300), number, 2), 486, .1, .2)); z = 2.05; R = slim(z) + .005; V = [(R * math.sin(a), -R * math.cos(a), z + j * .27) for a in np.linspace(-.40, .40, 7) for j in (0, 1)]; p.add('plate', V, sum(([2 * i, 2 * i + 2, 2 * i + 3, 2 * i, 2 * i + 3, 2 * i + 1] for i in range(6)), []), [(i / 6, 1 - j) for i in range(7) for j in (0, 1)], smooth=True)


@prop('pole_brace', '강관 전봇대를 미는 버팀 기둥. 길이 6.9 m. 축이 +Y 이니 기울여 놓는다')
def _(p, far):
    p.far, p.N = far, 12 if far else 28; r = lambda z: .118 - .003 * z; tube_pole(p, far, r, 6.55, 490, 1.0, .50)
    p.lathe('zinc_paint', [(r(6.4), 6.36), (r(6.4) + .010, 6.37), (r(6.4) + .010, 6.62), (.05, 6.66)], n=p.N, cap0=False); p.rbox('zinc_paint', -.035, .035, -.05, .05, 6.60, 6.90, r=.006, seg=1); strap(p, 6.5, r(6.4) + .011, .04)


@prop('cable_joint', '전선에 매단 검은 이음함 두 개. 길이 0.85 m, 로컬 x 방향. 원점은 위 전선')
def _(p, far):
    s = 8 if far else 20; p.mat('black', '#ffffff', .5, tex=paint('#26292a', 495, 128, streak=.3, dirt=.15, edge=0)); p.mat('zinc', '#8b8f8e', .5, .4)
    for x0, z, L in ((-.40, -.13, .62), (-.14, -.33, .60)):
        q = [(0, .030), (.035, .050), (.05, .088), (.10, .096), (L - .10, .096), (L - .05, .088), (L - .035, .050), (L, .030)]; p.loft('black', [oval((x0 + x, 0, z), Y, Z, a * .92, a, s, 3.2) for x, a in q])
        for i in range(0 if far else 9): x = x0 + .12 + (L - .24) * i / 8; p.loft('black', [oval((x + e, 0, z), Y, Z, .092, .100, s, 3.2) for e in (-.006, .006)])
        for x in (x0 + .14, x0 + L - .14): p.path('zinc', [(x, 0, z + .09), (x, 0, .012)], .006, n=5)
        p.path('black', [(x0, 0, z), (x0 - .10, 0, z + .02), (x0 - .28, 0, -.02)], .012, n=6, bend=.05); p.path('black', [(x0 + L, 0, z), (x0 + L + .10, 0, z + .02), (x0 + L + .28, 0, -.02)], .012, n=6, bend=.05)


# ---------------------------------------------------------------- 색 타일 판
def tile_art(w=512, h=1536):
    """바다, 섬, 고양이, 석류를 네모 도자기 조각에 나눠 그린 듯한 그림. 되도록 물감이 번진 유약 색이다."""
    k = 2; im = Image.new('RGB', (w * k, h * k), '#c9c0aa'); d = ImageDraw.Draw(im); c = 128 * k; P = lambda q, f: d.polygon([(a * w * k, b * h * k) for a, b in q], fill=f); E = lambda x, y, rx, ry, f: d.ellipse([(x - rx) * w * k, y * h * k - ry * w * k, (x + rx) * w * k, y * h * k + ry * w * k], fill=f)
    d.rectangle([0, 0, w * k, h * .30 * k], fill='#b9c4be'); E(.70, .10, .15, .15, '#c97a3a'); P([(0, .24), (.18, .17), (.36, .22), (.58, .14), (.82, .21), (1, .18), (1, .32), (0, .32)], '#5c7d6c'); d.rectangle([0, h * .30 * k, w * k, h * .52 * k], fill='#3f6f93')
    for i in range(6): y = .325 + i * .033; P([(x / 8, y + (.008 if (x + i) % 2 else -.004)) for x in range(9)] + [(x / 8, y + .009 + (.008 if (x + i) % 2 else -.004)) for x in range(8, -1, -1)], '#8fb4c0' if i % 2 else '#2c557c')
    P([(.18, .42), (.66, .42), (.56, .455), (.27, .455)], '#8a4a35'); P([(.41, .33), (.41, .415), (.64, .415)], '#e0d8c2'); P([(.39, .345), (.39, .415), (.22, .415)], '#d1b98a')
    d.rectangle([0, h * .52 * k, w * k, h * .80 * k], fill='#a9583a')
    for r in range(7):
        for q in range(6): x, y = (q + (.5 if r % 2 else 0)) / 5.5, .53 + r * .04; E(x, y + .02, .085, .06, ('#8f4630', '#b96a43', '#7a3d30')[(r + q) % 3])
    E(.50, .70, .20, .27, '#3a3836'); E(.50, .60, .135, .13, '#3a3836'); P([(.38, .59), (.39, .545), (.46, .57)], '#3a3836'); P([(.62, .59), (.61, .545), (.54, .57)], '#3a3836'); E(.44, .60, .022, .026, '#d8b84a'); E(.56, .60, .022, .026, '#d8b84a')
    d.rectangle([0, h * .80 * k, w * k, h * k], fill='#53714f')
    for x, y, r in ((.22, .87, .13), (.60, .91, .15), (.86, .85, .10), (.36, .965, .09)): E(x, y, r, r, '#a83f34'); E(x - r * .3, y - r * .1, r * .3, r * .3, '#d98f6a'); P([(x - .03, y - r * .30), (x, y - r * .45), (x + .03, y - r * .30)], '#6a5a34')
    # 손으로 칠한 듯 윤곽을 흔들고, 색 경계에 먹선을 남기고, 조각마다 유약 두께를 달리한 뒤 줄눈을 판다.
    rng = np.random.default_rng(500); a = np.asarray(im.resize((w, h), Image.LANCZOS), float); gy, gx = np.mgrid[0:h, 0:w]; sx, sy = (((noise(w, h, 34, rng) - .5) * 30 + (noise(w, h, 9, rng) - .5) * 7).astype(int) for _ in (0, 1)); a = a[np.clip(gy + sy, 0, h - 1), np.clip(gx + sx, 0, w - 1)]
    g = a.mean(2); ink = np.clip((np.abs(np.gradient(g, axis=0)) + np.abs(np.gradient(g, axis=1))) / 22 - .25, 0, 1); ink = np.asarray(Image.fromarray((ink * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(1.2)), float)[..., None] / 255; a = a * (1 - .6 * ink) + np.array([38, 34, 32]) * .6 * ink
    a = a * .80 + a.mean(2, keepdims=True) * .20; a *= (.86 + .30 * noise(w, h, 22, rng))[..., None]; s = 64; y, x = np.mgrid[0:h, 0:w]; tone = .84 + .28 * rng.random((h // s + 1, w // s + 1, 1)) + .05 * (rng.random((h // s + 1, w // s + 1, 3)) - .5); a *= tone[y // s, x // s]; e = np.minimum(np.minimum(x % s, s - 1 - x % s), np.minimum(y % s, s - 1 - y % s)); a *= (.90 + .16 * np.clip(e / 9, 0, 1) + .10 * (noise(w, h, 14, rng) - .5))[..., None]
    j = np.clip(2.6 - e, 0, 1)[..., None]; a = a * (1 - j) + np.array([136, 129, 114]) * (.85 + .3 * noise(w, h, 12, rng))[..., None] * j;
    return wear(Image.fromarray(a.clip(0, 255).astype(np.uint8)), 501, .05, .16)


@prop('tile_mural', '석축에 붙은 색 타일 판. 폭 0.62 m, 높이 1.74 m, 깊이 0.20 m. z=0이 벽면. 그림은 지어냈다')
def _(p, far):
    s = 1 if far else 3; p.mat('cream', '#ffffff', .9, tex=stone_skin('#b0a78f', 502, 256, .35, .06)); p.mat('tile', '#ffffff', .22, tex=tile_art()); p.rbox('cream', -.31, .31, -.17, .10, 0, 1.74, r=.012, seg=s); wrap(p, 'cream', .7)
    # 타일은 조각마다 1~4 mm 다르게 튀어나온다.
    rng = np.random.default_rng(503); c, r = (4, 12) if far else (8, 24); w, h = .56 / c, 1.68 / r
    for i in range(c):
        for j in range(r):
            x, z = -.28 + i * w, .03 + j * h; y = -.176 - rng.uniform(0, .004); g = .0014; u0, u1, v0, v1 = i / c, (i + 1) / c, 1 - j / r, 1 - (j + 1) / r; t = rng.uniform(-.0009, .0009, 4) * (not far); b = .003
            A = [(x + g, z + g), (x + w - g, z + g), (x + w - g, z + h - g), (x + g, z + h - g)]; I = [(x + g + b, z + g + b), (x + w - g - b, z + g + b), (x + w - g - b, z + h - g - b), (x + g + b, z + h - g - b)]; f = lambda q: (u0 + (q[0] - x) / w * (u1 - u0), v0 + (q[1] - z) / h * (v1 - v0))
            V = [(a, y + t[q], e) for q, (a, e) in enumerate(I)] + [(a, y + .003, e) for a, e in A] + [(a, -.168, e) for a, e in A]; F = [0, 1, 2, 0, 2, 3] + sum(([4 + q, 4 + (q + 1) % 4, (q + 1) % 4, 4 + q, (q + 1) % 4, q] for q in range(4)), []) + sum(([8 + q, 8 + (q + 1) % 4, 4 + (q + 1) % 4, 8 + q, 4 + (q + 1) % 4, 4 + q] for q in range(4)), []); p.add('tile', V, F, [f(q) for q in I] + [f(q) for q in A] * 2)


# ---------------------------------------------------------------- 자전거 가로대와 길 끝 기둥
@prop('rail_bike', '자전거를 막아 세우는 검은 갈색 쇠 가로대. 길이 1.50 m(로컬 x), 높이 0.98 m')
def _(p, far):
    s = 1 if far else 2; p.mat('iron', '#ffffff', .5, .25, tex=paint('#3a302b', 510, 256, streak=.2, rust=.55, dirt=.45, edge=.03)); p.mat('footing', '#ffffff', .95, tex=paint('#8a877f', 511, 128, dirt=.6, streak=0)); p.mat('zinc', '#777b79', .5, .4)
    for x in (-.70, .70): p.rbox('iron', x - .034, x + .034, -.034, .034, -.1, .97, r=.006, seg=s); p.rbox('iron', x - .038, x + .038, -.038, .038, .965, .980, r=.005, seg=1); p.lathe_at('footing', x, 0, 0, [(.11, -.05), (.105, .012), (.05, .022)], 10 if far else 24)
    for z in (.88, .62, .34):
        p.rbox('iron', -.67, .67, -.019, .019, z - .026, z + .026, r=.005, seg=s)
        if not far:
            for x in (-.655, .655): p.box('iron', x - .02, x + .02, -.024, .024, z - .034, z + .034); bolt(p, 'zinc', (x, -.024, z), .005)


@prop('post_guide', '길 끝의 흰 반사 기둥. 높이 0.85 m. 주황 띠 두 줄')
def _(p, far):
    n = 12 if far else 28; p.mat('white', '#ffffff', .45, tex=paint('#d4d3cb', 520, 256, streak=.3, dirt=.6, edge=0)); p.mat('amber', '#ffffff', .25, .1, tex=wear(Image.new('RGB', (128, 32), '#d2781f'), 521, .12, .2)); p.mat('rubber', '#ffffff', .8, tex=paint('#4a4b49', 522, 128, dirt=.6, streak=0, edge=0)); p.mat('zinc', '#8b8f8e', .5, .4)
    p.lathe('rubber', [(.105, 0), (.103, .016), (.080, .030), (.050, .040), (.044, .060)], n=n, cap0=False); p.lathe('white', [(.0385, .05), (.0385, .815), (.034, .838), (.020, .850)], n=n, cap0=False)
    for z in (.56, .70): p.lathe('amber', [(.0385, z), (.0402, z + .002), (.0402, z + .078), (.0385, z + .080)], n=n, cap0=False, cap1=False)
    if not far:
        for i in range(4):
            with p.at(.086 * math.cos(i * 1.571 + .5), .086 * math.sin(i * 1.571 + .5), .024): p.lathe('zinc', [(.009, 0), (.009, .006), (.004, .010)], n=6, cap0=False)
