"""서부 능선 산책길(N042·N039·N038·F125·N041)의 물건: 주물 가로등, 흰 쇠관 난간, 계량기 달린 기둥, 새집 우편함, 철문, 석등 상자.

치수는 사진에서 눈으로 잡은 값이다. 담에 걸린 사람 얼굴 판은 실제 캐릭터일 수 있어 지어낸 동백 무늬로 바꿨다.
"""
import math
import numpy as np
from PIL import Image, ImageDraw
from street_lib import noise, paint, prop, supersample
from street_signs import wear
from street_mid import wood
from street_lane import hoop, metals, rgb, zinc
from street_plants import ATLAS, Plant
from street_ridge import peeled, picture, rusty


def quads(rows, cols, flip=False):
    """rows x cols 점 격자를 잇는 삼각형."""
    F = []
    for i in range(rows - 1):
        for j in range(cols - 1):
            a, b, c, d = i * cols + j, i * cols + j + 1, (i + 1) * cols + j + 1, (i + 1) * cols + j
            F += [a, c, b, a, d, c] if flip else [a, b, c, a, c, d]
    return F


def concrete(seed, w=256, h=256, tone='#8b877c', moss=.3, pits=.5, run=.62):
    """비바람을 맞은 콘크리트. 위는 하얗게 바래고 옆은 검은 물때가 흐르며 잔돌과 기포가 드러난다."""
    rng = np.random.default_rng(seed); y = np.linspace(0, 1, h)[:, None]
    a = np.ones((h, w, 3)) * rgb(tone) * (.84 + .16 * noise(w, h, 60, rng) + .12 * noise(w, h, 12, rng) + .10 * noise(w, h, 3, rng))[..., None]
    streak = np.asarray(Image.fromarray((rng.random((4, w // 9)) ** 2 * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), float) / 255
    s = np.clip(streak * (1.1 - .7 * y) - .22, 0, 1)[..., None] * run; a = a * (1 - s) + rgb('#3f3d36') * s
    g = np.clip((noise(w, h, 26, rng) * .6 + noise(w, h, 6, rng) * .4 + .25 * y - .72) * 5, 0, 1)[..., None] * moss; a = a * (1 - g) + rgb('#5c6240') * g
    hole = np.clip((rng.random((h // 2, w // 2)) - (1 - .02 * pits)) * 400, 0, 1); hole = np.asarray(Image.fromarray((hole * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), float)[..., None] / 255 * .55
    return picture(a * (1 - hole) + rgb('#35322b') * hole)


# ---------------------------------------------------------------- 주물 가로등
def cast_paint(seed, w=512, h=512, tone='#75493f'):
    """바랜 붉은 갈색 칠. 볕을 받은 쪽은 분홍빛으로 뜨고 홈과 이음에는 짙은 때가 남는다."""
    a = np.asarray(paint(tone, seed, 512, streak=.16, rust=.10, dirt=.16, edge=0, fade=.12).resize((w, h)), float); rng = np.random.default_rng(seed + 1)
    k = np.clip((noise(w, h, 90, rng) * .6 + noise(w, h, 18, rng) * .4 - .42) * 1.6, 0, 1)[..., None] * .30; a = a * (1 - k) + rgb('#a5776a') * k
    nick = np.clip((noise(w, h, 5, rng) * .6 + noise(w, h, 22, rng) * .4 - .80) * 14, 0, 1)[..., None] * .7
    return picture(a * (1 - nick) + rgb('#4e2f25') * nick)


def fluted(p, mat, z0, z1, r0, r1, flutes, deep, n, rows):
    """세로 홈이 파인 기둥 몸. 홈은 양 끝에서 얕아져 둥근 띠와 이어진다."""
    Zs = np.concatenate([[0, .03, .07], np.linspace(.12, .88, rows), [.93, .97, 1.]]); V, UV = [], []
    for t in Zs:
        r = r0 + (r1 - r0) * t; k = math.sin(min(1., min(t, 1 - t) / .08) * math.pi / 2)
        for i in range(n + 1):
            a = 2 * math.pi * i / n; q = abs(math.sin(a * flutes / 2)); R = r - deep * k * (1 - min(1., q * 1.9) ** 2)
            V.append((R * math.cos(a), R * math.sin(a), z0 + (z1 - z0) * t)); UV.append((i / n * 2, 1 - t))
    p.add(mat, V, quads(len(Zs), n + 1), UV, smooth=True)


@prop('lane_lamp_cast', '산책길의 붉은 갈색 주물 가로등. 높이 4.25 m. 나팔 모양 발, 세로 홈 두 마디, 가는 기둥, 굽은 목에 종 모양 갓과 유리(로컬 +x 로 0.42 m). lane_lamp_plinth 위에 올린다')
def _(p, far):
    n = 16 if far else 48; p.mat('cast', '#ffffff', .52, .10, tex=cast_paint(801)); p.mat('tube', '#ffffff', .5, .10, tex=cast_paint(802, 256, 1024)); p.mat('dark', '#ffffff', .6, .1, tex=cast_paint(803, 256, 256, '#4d342d'))
    # 나팔 발과 둥근 띠. 안쪽으로 휘는 곡선을 잘게 나눈다.
    foot = [(.205, -.03), (.207, .018), (.200, .032)] + [(.128 + .070 * (1 - t) ** 2.2, .034 + .150 * t) for t in np.linspace(0, 1, 4 if far else 10)] + [(.142, .186), (.150, .198), (.150, .212), (.140, .224), (.126, .232), (.120, .242)]
    p.lathe('cast', foot, n=n, cap0=False, cap1=False)
    if far: p.lathe('cast', [(.114, .24), (.100, .92)], n=n, cap0=False, cap1=False); p.lathe('cast', [(.098, 1.0), (.086, 1.62)], n=n, cap0=False, cap1=False)
    else: fluted(p, 'cast', .24, .92, .117, .101, 12, .0095, 144, 5); fluted(p, 'cast', 1.0, 1.62, .099, .087, 12, .0085, 144, 5)
    p.lathe('cast', [(.100, .915), (.118, .926), (.124, .942), (.118, .958), (.108, .964), (.114, .976), (.112, .990), (.098, 1.004)], n=n, cap0=False, cap1=False)
    p.lathe('cast', [(.086, 1.612), (.106, 1.624), (.110, 1.640), (.103, 1.654), (.092, 1.660), (.092, 1.716), (.102, 1.726), (.104, 1.742), (.094, 1.758), (.070, 1.772), (.058, 1.784)], n=n, cap0=False, cap1=False)
    p.lathe('tube', [(.056, 1.78), (.054, 2.7), (.050, 3.66)], n=n // 2, cap0=False, cap1=False); p.lathe('dark', [(.050, 3.655), (.058, 3.660), (.058, 3.700), (.046, 3.714), (.026, 3.726), (.020, 3.760)], n=n // 2, cap0=False, cap1=False)
    # 목은 기둥 위에서 반원보다 조금 더 돌아 갓 위로 내려온다.
    A = np.linspace(math.pi, -.10, 6 if far else 15); neck = [(0, 0, 3.72), (0, 0, 3.93)] + [(.21 + .21 * math.cos(a), 0, 3.99 + .235 * math.sin(a)) for a in A] + [(.42, 0, 3.90)]
    p.path('dark', neck, .0135, n=6 if far else 14, bend=.04, steps=3)
    with p.at(.42, 0, 3.56):
        m = 14 if far else 40; top = [(.014, .345), (.030, .338), (.034, .322), (.026, .310), (.058, .298), (.078, .278), (.084, .252), (.090, .232), (.128, .218), (.168, .196), (.176, .184), (.172, .178)]
        p.lathe('dark', top[::-1], n=m, cap0=False); p.mat('under', '#b9b4a6', .6); p.lathe('under', [(.082, .214), (.168, .180)][::1], n=m, cap0=False, cap1=False)
        # 유리는 아래가 둥근 종 모양. 안에 소켓과 전구가 비친다.
        p.mat('glass', '#c9d3d1', .12, alpha=.42); p.lathe('glass', [(.004, -.012), (.034, -.006), (.062, .012), (.082, .042), (.092, .082), (.095, .130), (.092, .185), (.088, .215)], n=m, cap0=False, cap1=False)
        p.mat('china', '#d9d6cc', .3); p.lathe('china', [(.020, .11), (.026, .12), (.026, .20), (.022, .215)], n=10 if far else 18); p.mat('bulb', '#e8e3d2', .25); p.lathe('bulb', [(.003, .020), (.022, .028), (.031, .050), (.028, .075), (.018, .112)], n=10 if far else 18, cap0=False)
        if not far:
            for a in np.radians((45, 135, 225, 315)): p.path('dark', [(.170 * math.cos(a), .170 * math.sin(a), .183), (.108 * math.cos(a), .108 * math.sin(a), .10), (.060 * math.cos(a), .060 * math.sin(a), .004), (.010 * math.cos(a), .010 * math.sin(a), -.018)], .0026, n=6, bend=.05)
            p.ring('dark', (0, 0, .10), .108, .0026, axis='z', n=36, m=6); p.lathe('dark', [(.003, -.040), (.009, -.032), (.009, -.022), (.014, -.014)], n=14, cap0=False)
    if far: return
    # 앞쪽 점검 뚜껑과 발을 잡는 볼트
    with p.at(0, 0, 0, yaw=20):
        p.rbox('dark', -.036, .036, -.111, -.096, .48, .66, r=.004, seg=1)
        for z in (.50, .64): p.seg('dark', (0, -.116, z), (0, -.108, z), .006, n=6)
    p.mat('zinc', '#7d7a72', .5, .4)
    for a in np.radians((30, 120, 210, 300)): p.seg('zinc', (.172 * math.cos(a), .172 * math.sin(a), .02), (.172 * math.cos(a), .172 * math.sin(a), .066), .009, n=6)


@prop('lane_lamp_plinth', '가로등을 올리는 콘크리트 받침. 0.60 x 0.54 m, 높이 0.62 m(땅속 0.5 m 더). 모서리가 깨지고 물때가 흐른다. 윗면이 y=0.62')
def _(p, far):
    p.mat('side', '#ffffff', .96, tex=concrete(811)); p.mat('top', '#ffffff', .95, tex=concrete(812, tone='#a19d92', moss=.15, pits=1., run=.1)); rng = np.random.default_rng(813)
    # 둘레를 잘게 나눈 고리 여럿으로 모서리의 이 빠짐과 거푸집 흔들림을 낸다.
    m = 6 if far else 22; W, D = .30, .27; per = [(-W + 2 * W * i / m, -D) for i in range(m)] + [(W, -D + 2 * D * i / m) for i in range(m)] + [(W - 2 * W * i / m, D) for i in range(m)] + [(-W, D - 2 * D * i / m) for i in range(m)]
    chip = np.interp(np.arange(4 * m), np.arange(0, 4 * m + 1, 2), rng.random(2 * m + 1) ** 5); chip[-1] = chip[0]; wob = rng.normal(0, .0016, (9, 4 * m)); rows = []
    for j, (z, s, c) in enumerate(((-.5, 1.03, 0), (.0, 1.015, 0), (.20, 1.01, 0), (.42, 1.004, 0), (.56, 1., .15), (.596, .996, .7), (.612, .975, 1.), (.62, .945, .5))):
        rows.append([(x * s * (1 - .10 * c * chip[i]) + wob[j, i], y * s * (1 - .10 * c * chip[i]) + wob[j, i - 1], z - .030 * c * chip[i]) for i, (x, y) in enumerate(per)])
    k = 4 * m + 1; V = [r[i % (4 * m)] for r in rows for i in range(k)]; p.add('side', V, quads(len(rows), k), [(i / m % 4, 1 - (r[i % (4 * m)][2] + .5) / 1.12) for r in rows for i in range(k)], smooth=True)
    e = rows[-1]; p.add('top', [(0, 0, .623)] + e, sum(([0, 1 + i, 1 + (i + 1) % (4 * m)] for i in range(4 * m)), []), [(.5, .5)] + [(.5 + x / .62, .5 - y / .62) for x, y, _ in e], smooth=True)
    p.lathe('top', [(.235, .615), (.228, .630), (.205, .634)], n=12 if far else 32, cap0=False)


# ---------------------------------------------------------------- 흰 쇠관 난간
def rail_skin(seed, chips, w=1024, h=128):
    """누운 관에 감는 그림. 위쪽 칠이 들뜨고 아래로 녹물이 맺힌다. 가로가 관의 길이다."""
    rng = np.random.default_rng(seed); a = np.ones((h, w, 3)) * rgb('#a9aaa3') * (.90 + .12 * noise(w, h, 50, rng) + .06 * noise(w, h, 5, rng))[..., None]
    n = .42 * noise(w, h, 70, rng) + .33 * noise(w, h, 20, rng) + .25 * noise(w, h, 5, rng); end = np.exp(-np.minimum(np.arange(w), w - 1 - np.arange(w)) / 34.)[None]
    m = np.clip((n - (.83 - .36 * chips - .16 * end)) * 13, 0, 1)[..., None]; halo = np.clip((n - (.74 - .36 * chips - .20 * end)) * 7, 0, 1)[..., None] * .38
    a = a * (1 - halo) + rgb('#9a7350') * halo; return picture(a * (1 - m) + np.asarray(rusty(seed + 3, w, h, '#48291d', '#7d4629', '#8f6c50'), float) * m)


def tube_x(p, mat, x0, x1, z, r, n, rows, seed, sag=.0):
    """x 로 누운 관. 그림의 가로가 길이를 따르고 살짝 휜다."""
    rng = np.random.default_rng(seed); X = np.linspace(x0, x1, rows); T = (X - x0) / (x1 - x0); dz = -sag * np.sin(T * math.pi) + .25 * sag * np.sin(T * 7 + rng.random() * 6) * np.sin(T * math.pi); V, UV = [], []
    for x, t, d in zip(X, T, dz):
        for i in range(n + 1): a = 2 * math.pi * i / n; V.append((x, -r * math.sin(a), z + d + r * math.cos(a))); UV.append((t, i / n))
    p.add(mat, V, quads(rows, n + 1, True), UV, smooth=True)


@prop('lane_walk_post', '산책길 흰 난간의 쇠관 기둥. 높이 0.86 m, 지름 0.076 m. 위를 막은 뚜껑, 관 두 줄(0.44·0.76 m)이 앞(+Z)에 물린다. 발치 녹과 둥근 모르타르')
def _(p, far):
    n = 10 if far else 28; r = .038; p.mat('white', '#ffffff', .5, tex=peeled('#aaaaa3', '#5a3524', 821, chips=.20, foot=.20)); p.mat('mortar', '#ffffff', .96, tex=concrete(822, 128, 128))
    p.lathe('white', [(r, -.25), (r, .848), (r + .003, .850), (r + .003, .866), (r - .004, .874), (.004, .878)], n=n, cap0=False); p.lathe('mortar', [(.088, -.06), (.080, .008), (.055, .022), (r, .028)], n=10 if far else 22, cap0=False, cap1=False)
    if far: return
    p.mat('rust', '#ffffff', .85, tex=rusty(823, 128, 128))
    for z in (.44, .76):
        # 관을 감싸 기둥에 묶는 안장쇠와 볼트
        with p.at(0, -r - .020, z):
            for x in (-.022, .022): p.ring('white', (x, 0, 0), .0265, .0032, axis='x', n=22, m=6)
            p.rbox('white', -.024, .024, .010, .024, -.030, .030, r=.003, seg=1)
        p.seg('rust', (0, r - .002, z), (0, r + .012, z), .009, n=6)


for key, rust, seed, note in (('lane_walk_rail', .12, 831, '칠이 군데군데 벗겨진'), ('lane_walk_rail_rust', .66, 841, '윗관이 거의 녹으로 덮인')):
    def make(p, far, rust=rust, seed=seed):
        n, rows = (8, 2) if far else (20, 14); p.mat('upper', '#ffffff', .55, tex=rail_skin(seed, rust)); p.mat('lower', '#ffffff', .55, tex=rail_skin(seed + 5, rust * .45 + .06))
        for mat, z, k in (('upper', .76, 1), ('lower', .44, 2)):
            tube_x(p, mat, -.02, 2.02, z, .0245, n, rows, seed + k, .010)
            for x in (() if far else (.93,)): tube_x(p, mat, x, x + .11, z - .009, .0275, n, 2, seed)
    prop(key, f'{note} 산책길 흰 난간의 관 두 줄. 기둥 사이 2.0 m(로컬 x 0~2), 높이 0.44·0.76 m. 길이는 x 배율로, 경사는 기울여 맞춘다')(make)


# ---------------------------------------------------------------- 계량기 달린 기둥
@prop('lane_pole_service', '울타리 끝의 녹슨 쇠기둥. 높이 6.6 m. 앞(+Z)에 플라스틱 계량기(1.55 m)와 흰 두꺼비집(1.0 m), 인입관, 비스듬한 완철(3.0 m), 발디딤 볼트. 전선은 2.75 m 인입 머리와 6.2 m에 건다')
def _(p, far):
    metals(p); n = 12 if far else 32; f = lambda z: .072 - .0032 * z
    p.mat('low', '#ffffff', .72, .1, tex=peeled('#4a3a33', '#4b2b1e', 851, 256, 1024, .46, .10)); p.mat('high', '#ffffff', .72, .1, tex=peeled('#4a3a33', '#4b2b1e', 852, 256, 1024, .36, .01)); p.mat('stump', '#ffffff', .95, tex=concrete(853, tone='#928d80'))
    p.lathe('stump', [(.125, -.5), (.122, .20), (.114, .235), (.075, .25)], n=n, cap0=False, cap1=False); p.lathe('low', [(f(z), z) for z in (.2, 1.6, 3.2)], n=n, cap0=False, cap1=False); p.lathe('high', [(f(z), z) for z in (3.2, 5., 6.56)] + [(f(6.6) * .7, 6.60), (.008, 6.61)], n=n, cap0=False)
    hoop(p, f(3.2), 3.2, .05, 'low', n, not far)
    # 완철은 길 쪽으로 조금 처졌다.
    with p.at(0, -f(3) - .03, 3.02, roll=-9): p.rbox('low', -.66, .72, -.028, .028, -.030, .030, r=.004, seg=1)
    with p.at(0, 0, 6.2): p.rbox('low', -.42, .42, -.03, .03, -.028, .028, r=.004, seg=1)
    # 두꺼비집
    s = 1 if far else 3; p.mat('case', '#ffffff', .45, tex=peeled('#a3a8a6', '#6a4a34', 854, 384, 512, .03, .03)); y = -f(1) - .02
    p.rbox('case', -.02, .36, y - .20, y, .62, 1.16, r=.012, seg=s); p.rbox('case', -.035, .375, y - .222, y + .008, 1.158, 1.186, r=.008, seg=s)
    p.rbox('case', -.004, .344, y - .210, y - .196, .640, 1.140, r=.006, seg=s)
    # 계량기: 둥근 회색 껍데기, 검은 창
    p.mat('meter', '#ffffff', .42, tex=paint('#9c9d96', 855, 256, streak=.22, dirt=.3, edge=.08)); p.rbox('meter', -.02, .20, y - .125, y, 1.29, 1.63, r=.035, seg=s + 1); p.rbox('meter', -.008, .188, y - .142, y - .11, 1.305, 1.615, r=.03, seg=s)
    def dial(d, k):
        d.rectangle([0, 0, 128 * k, 160 * k], fill='#20262a'); d.rectangle([14 * k, 16 * k, 114 * k, 58 * k], fill='#8b958c')
        for i, ch in enumerate('80427'): d.rectangle([(20 + 18 * i) * k, 22 * k, (34 + 18 * i) * k, 52 * k], fill='#17191a'); d.line([(24 + 18 * i) * k, (28 + int(ch)) * k, (31 + 18 * i) * k, (45 - int(ch)) * k], fill='#d6d6cc', width=2 * k)
        d.ellipse([36 * k, 76 * k, 92 * k, 90 * k], fill='#9aa09c'); d.rectangle([56 * k, 78 * k, 66 * k, 88 * k], fill='#7d2a22')
        for i in range(4): d.rectangle([20 * k, (104 + 11 * i) * k, (104 - 13 * (i % 3)) * k, (108 + 11 * i) * k], fill='#6f787a')
    p.mat('dial', '#ffffff', .15, tex=supersample((128, 160), dial)); p.plate('dial', .09, y - .1435, 1.42, .118, .150)
    # 인입관: 위 끝은 아래로 굽은 빗물막이 머리
    p.mat('pvc', '#ffffff', .5, tex=paint('#8d8b81', 856, 256, streak=.4, dirt=.3, edge=0)); q = 8 if far else 18
    p.path('pvc', [(.13, y - .05, 1.62), (.13, y - .05, 2.66)], .0215, n=q); p.lathe_at('pvc', .13, y - .05, 2.64, [(.030, 0), (.036, .012), (.036, .055), (.026, .085), (.006, .094)], q)
    p.path('pvc', [(.09, y - .05, 1.30), (.09, y - .05, 1.17)], .019, n=q); p.path('pvc', [(.25, y - .09, .64), (.25, y - .09, .40), (.10, y - .02, .28), (.10, y - .02, -.3)], .022, n=q, bend=.07)
    if far: return
    for i in range(3): p.path('black', [(.15 + .012 * i, y - .07, 2.655), (.20 + .02 * i, y - .10, 2.60), (.26 + .03 * i, y - .09, 2.72 + .03 * i)], .0045, n=7, bend=.05)
    for z in (1.35, 1.58, 2.05, 2.55): hoop(p, f(z), z, .018, 'zinc', 24, False)
    # 남은 전선을 옆에 둥글게 말아 걸었다.
    for i in range(3): p.ring('black', (-.115 - .010 * i, y + .02 + .016 * i, .98 - .012 * i), .098 + .008 * i, .0065, axis='y', n=40, m=8, a0=20 * i - 40, a1=300 + 14 * i)
    p.rbox('zinc', .312, .330, y - .222, y - .208, .86, .93, r=.003, seg=2); p.seg('zinc', (.321, y - .230, .895), (.321, y - .215, .895), .010, n=16)
    for z in (.74, 1.04): p.seg('zinc', (-.006, y - .206, z - .03), (-.006, y - .206, z + .03), .007, n=10)
    for i, z in enumerate((2.0, 2.45, 2.9, 3.6, 4.05, 4.5, 4.95, 5.4)): s = 1 if i % 2 else -1; p.path('zinc', [(s * (f(z) - .01), .01, z), (s * (f(z) + .13), .01, z), (s * (f(z) + .13), .01, z + .03)], .0075, n=8, bend=.012)
    p.mat('china', '#b9b8ae', .22)
    for x in (-.36, -.12, .12, .36): p.lathe_at('china', x, 0, 6.228, [(.012, 0), (.030, .012), (.034, .030), (.021, .046), (.030, .062), (.025, .084), (.008, .092)], 18)
    # 기둥을 타고 오르는 꼬인 인입선
    for k in (0, 1):
        t = np.linspace(0, 1, 60); p.path('black', [(-f(4) - .035 + .016 * math.cos(u * 60 + k * math.pi) - .05 * math.sin(u * math.pi), .016 * math.sin(u * 60 + k * math.pi), 2.8 + 3.3 * u) for u in t], .0055, n=6, bend=.0, steps=2)


# ---------------------------------------------------------------- 블록담에 걸린 것
@prop('lane_bird_box', '블록담에 건 새집 모양 나무 우편함. 폭 0.24 m, 높이 0.36 m. 희게 바랜 기운 지붕, 둥근 구멍. 벽면이 y=0, 아래 가운데가 원점')
def _(p, far):
    s = 1 if far else 2; p.mat('wood', '#ffffff', .85, tex=wood('#9a968a', 861, 256, 256, .4, .2)); p.mat('side', '#ffffff', .85, tex=wood('#85817a', 862, 256, 256, .5, .1)); p.mat('roof', '#ffffff', .7, tex=wear(wood('#a9aaa4', 863, 256, 256, .1, .3), 864, .3, .3, .2)); p.mat('black', '#12100e', 1.); W, D = .10, .165
    # 판자를 짜 맞춘 몸통. 앞이 낮고 뒤가 높다.
    p.rbox('wood', -W, W, -D, -D + .014, 0, .262, r=.002, seg=1); p.rbox('side', -W, W, -.014, -.002, 0, .335, r=.002, seg=1); p.rbox('side', -W, W, -D + .01, -.01, .004, .018, r=.002, seg=1)
    for x in (-W, W - .013):
        V = [(x + dx, y, z) for dx in (0, .013) for y, z in ((-D + .003, .002), (-.004, .002), (-.004, .330), (-D + .003, .262))]; p.add('side', V, [0, 3, 2, 0, 2, 1, 4, 5, 6, 4, 6, 7, 0, 4, 7, 0, 7, 3, 3, 7, 6, 3, 6, 2], [(0, 1), (1, 1), (1, 0), (0, .2)] * 2)
    with p.at(0, -D - .045, .262, pitch=math.degrees(math.atan2(.075, .165))):
        for i in range(2): p.rbox('roof', -.132 + .1335 * i, -.0015 + .1335 * i, 0, .232, .0, .017 + .001 * i, r=.003, seg=s)
        if not far: p.rbox('side', -.128, .128, .218, .230, .017, .026, r=.002, seg=1)
    with p.at(0, -D - .0006, .165, pitch=90): p.disc('black', 0, 0, 0, .0215, 12 if far else 32)
    if far: return
    p.ring('side', (0, -D - .001, .165), .0225, .0022, axis='y', n=32, m=6); p.seg('side', (.0, -D - .032, .112), (.0, -D + .005, .114), .0055, n=10)
    p.mat('nail', '#4b3a30', .6, .4)
    for x in (-.085, .085):
        for z in (.02, .235): p.seg('nail', (x, -D - .0015, z), (x, -D + .002, z), .003, n=8)
    p.rbox('nail', -.02, .02, -.004, 0, .335, .375, r=.001, seg=1); p.seg('nail', (0, -.012, .36), (0, 0, .36), .004, n=8)


@prop('lane_wood_oval', '블록담에 끈으로 매단 옆으로 둥근 말풍선 모양 나무판. 폭 0.46 m, 높이 0.40 m. 글 없음, 가장자리에 초록 칠이 남음. 끈은 판 위 0.22 m까지, 판 가운데가 원점')
def _(p, far):
    im = wood('#7f7256', 871, 384, 384, .1, .1).rotate(90); a = np.asarray(im, float); h, w = a.shape[:2]; y, x = np.mgrid[0:h, 0:w] / h - .5; rng = np.random.default_rng(872); r = np.hypot(x, y) * 2
    m = np.clip((r - .74 + (noise(w, h, 24, rng) - .5) * .45 + (noise(w, h, 5, rng) - .5) * .2) * 4, 0, 1)[..., None] * .75; a = a * (1 - m) + rgb('#5c7463') * m
    s = np.clip(noise(w, h, 40, rng) * 1.6 - .9, 0, 1)[..., None] * .35; p.mat('face', '#ffffff', .8, tex=picture(a * (1 - s) + rgb('#5b4a35') * s)); p.mat('edge', '#6f5b3c', .9); n = 20 if far else 60
    # 오른쪽 아래에 짧은 꼬리가 나온 말풍선
    P = []
    for i in range(n):
        t = 2 * math.pi * i / n; R = 1 + .30 * math.exp(-((t - 5.42) / .10) ** 2); P.append((.225 * math.cos(t) * R, .175 * math.sin(t) * (1 + (R - 1) * .5)))
    for y0, up in ((-.020, 1), (-.002, 0)):
        k = [0, 1, 2] if up else [0, 2, 1]; F = sum(([(0, 1 + i, 1 + (i + 1) % n)[j] for j in k] for i in range(n)), []); p.add('face' if up else 'edge', [(0, y0, 0)] + [(q[0] * .985, y0, q[1] * .985) for q in P], F, [(.5, .5)] + [(.5 + q[0] / .50, .5 - q[1] / .44) for q in P])
    V = [(q[0] * k, y0, q[1] * k) for y0, k in ((-.002, .985), (-.005, 1), (-.017, 1), (-.020, .985)) for q in P + P[:1]]; p.add('edge', V, quads(4, n + 1), [(i / n * 6, j / 3) for j in range(4) for i in range(n + 1)], smooth=True)
    p.mat('string', '#2c2a28', .9)
    p.path('string', [(0, -.004, .39), (.002, -.022, .20), (.002, -.026, .02)], .0028, n=5, bend=.02)
    if not far: p.seg('string', (0, -.02, .39), (0, 0, .39), .004, n=8); p.lathe_at('string', .002, -.024, .012, [(.002, 0), (.006, .004), (.006, .010), (.002, .014)], 10)


@prop('lane_plate_camellia', '담에 붙인 오려 낸 양철판. 지어낸 붉은 동백 무늬. 폭 0.30 m. 벽면이 y=0, 가운데가 원점')
def _(p, far):
    n = 40 if far else 120; edge = lambda t, k=1.: .142 * k * (1 + .075 * math.cos(5 * t - math.pi / 2)) - .006 * k * math.exp(-((math.cos(5 * t - math.pi / 2) + 1) / .12) ** 2)
    def art(d, k):
        s = 320 * k; at = lambda t, r: (s / 2 + r * math.cos(t) / .32 * s, s / 2 - r * math.sin(t) / .32 * s); d.rectangle([0, 0, s, s], fill='#bfb8aa')
        d.polygon([at(t, edge(t, .93)) for t in np.linspace(0, 2 * math.pi, 200)], fill='#861b1f')
        for i in range(5):
            a = 2 * math.pi * i / 5 + math.pi / 2 + math.pi / 5; d.line([at(a, .030), at(a + .05, .085), at(a, .118)], fill='#6f1518', width=3 * k)
            b = a + math.pi / 5; d.line([at(b - .25, .075), at(b - .12, .108)], fill='#c0504a', width=3 * k); d.line([at(b + .05, .070), at(b + .08, .100)], fill='#b23c39', width=2 * k)
        d.ellipse([s * .39, s * .39, s * .61, s * .61], fill='#d9d2c4')
        for i in range(16): a = 2 * math.pi * i / 16; c = at(a, .024); d.line([at(a, .006), c], fill='#c99a33', width=2 * k); d.ellipse([c[0] - 5 * k, c[1] - 5 * k, c[0] + 5 * k, c[1] + 5 * k], fill='#c08c22')
    p.mat('face', '#ffffff', .5, tex=wear(supersample((320, 320), art), 882, .16, .25, .25)); p.mat('edge', '#8d877b', .6); T = [2 * math.pi * i / n for i in range(n)]; P = [(edge(t) * math.cos(t), edge(t) * math.sin(t)) for t in T]
    bulge = lambda q: -.012 - .006 * (1 - (math.hypot(*q) / .15) ** 2); rows = [[(q[0] * k, bulge((q[0] * k, q[1] * k)), q[1] * k) for q in P + P[:1]] for k in (.02, .35, .7, 1.)]
    p.add('face', sum(rows, []), quads(4, n + 1, True), [(.5 + v[0] / .32, .5 - v[2] / .32) for r in rows for v in r], smooth=True); p.add('edge', [(q[0], y, q[1]) for y in (-.001, -.012) for q in P + P[:1]], quads(2, n + 1), [(0, 0)] * (2 * n + 2))


@prop('lane_cord_red', '문 옆에 늘어뜨린 붉은 꼰 줄. 길이 1.15 m. 위 끝이 원점이고 아래로 늘어진다. 벽면이 y=0')
def _(p, far):
    p.mat('red', '#7d1f22', .9); p.mat('tail', '#4b3b35', .9); p.mat('zinc', '#84867f', .5, .4); swing = lambda z: .012 * math.sin(z * 4.1) + .010 * z; t = np.linspace(0, 1.0, 12 if far else 110)
    if far: p.path('red', [(swing(z), -.022, -z) for z in t], .0085, n=5, bend=0, steps=2)
    else:
        for k in range(3): p.path('red', [(swing(z) + .0055 * math.cos(z * 105 + k * 2.094), -.022 + .0055 * math.sin(z * 105 + k * 2.094), -z) for z in t], .0056, n=7, bend=0, steps=2)
        for i in range(6): p.path('tail', [(swing(1) + .002 * i - .005, -.022, -.99), (swing(1) + .004 * i - .012, -.022 + .004 * (i % 3 - 1), -1.07 - .012 * (i % 4))], .0014, n=4)
        p.lathe_at('red', swing(1), -.022, -1.012, [(.004, 0), (.014, .006), (.014, .022), (.006, .030)], 16)
    p.path('zinc', [(0, .01, .012), (0, -.022, .012), (0, -.026, -.006)], .0035, n=6, bend=.01)


@prop('lane_door_brown', '블록담의 갈색 철문. 폭 0.98 m, 높이 2.02 m(틀 포함). 위아래 두 장 철판에 가운데 띠, 손잡이와 녹. 문 앞면이 y=0, 아래 가운데가 원점')
def _(p, far):
    s = 1 if far else 2; metals(p); p.mat('frame', '#ffffff', .6, tex=peeled('#4c4138', '#4a2c1f', 891, chips=.16)); W, H = .49, 2.02
    for x in (-W, W - .045): p.rbox('frame', x, x + .045, -.012, .07, -.02, H, r=.004, seg=s)
    p.rbox('frame', -W, W, -.014, .07, H - .045, H, r=.004, seg=s); p.rbox('frame', -W, W, -.020, .08, -.05, .022, r=.004, seg=s)
    # 철판은 안쪽이 조금 우그러졌다.
    rng = np.random.default_rng(892); m = 3 if far else 22
    for i, (z0, z1, tone) in enumerate(((.075, 1.02, '#584d40'), (1.095, H - .06, '#5e5245'))):
        p.mat(f'panel{i}', '#ffffff', .55, tex=peeled(tone, '#5b3a28', 893 + i, 384, 384, .02, .05)); X = np.linspace(-W + .055, W - .055, m); Zz = np.linspace(z0, z1, m); bump = np.zeros((m, m))
        for _k in range(5): cx, cz, q, r = rng.uniform(-.35, .35), rng.uniform(z0 + .1, z1 - .1), rng.uniform(-.005, .004), rng.uniform(.09, .22); bump += q * np.exp(-((X[None] - cx) ** 2 + (Zz[:, None] - cz) ** 2) / r ** 2)
        g = np.minimum(1, np.minimum(np.linspace(0, 1, m), 1 - np.linspace(0, 1, m)) * 8); bump *= g[None] * g[:, None]
        p.add(f'panel{i}', [(X[b], .012 + bump[a, b], Zz[a]) for a in range(m) for b in range(m)], quads(m, m), [(b / (m - 1), 1 - a / (m - 1)) for a in range(m) for b in range(m)], smooth=True)
    for z0, z1 in ((.022, .078), (1.017, 1.098), (H - .10, H - .045)): p.rbox('frame', -W + .045, W - .045, -.002, .030, z0, z1, r=.004, seg=s)
    for x in (-W + .045, W - .073): p.rbox('frame', x, x + .028, -.002, .030, .022, H - .045, r=.004, seg=s)
    if far: return
    p.rbox('zinc', W - .125, W - .085, -.008, .004, .93, 1.12, r=.004, seg=2)
    with p.at(W - .105, -.008, 1.06, pitch=90): p.lathe('zinc', [(.010, 0), (.010, .020), (.021, .026), (.025, .040), (.020, .052), (.004, .056)], n=24, cap0=False)
    with p.at(W - .105, -.008, .97, pitch=90): p.lathe('zinc', [(.011, 0), (.010, .004), (.003, .0045)], n=16, cap0=False)
    for z in (.30, 1.70): p.seg('frame', (-W + .046, -.014, z - .05), (-W + .046, -.014, z + .05), .010, n=12)
    for x in (-.42, 0, .42):
        for z in (.05, 1.058, H - .072): p.seg('frame', (x, -.006, z), (x, 0, z), .007, n=10)


# ---------------------------------------------------------------- 길가에 놓인 것
@prop('lane_scooter_box', '소형 오토바이 짐받이에 얹는 회색 짐 상자. 0.42 x 0.38 x 0.34 m. 밝은 뚜껑. 아래 가운데가 원점, 앞(-y)이 열쇠 쪽')
def _(p, far):
    s = 1 if far else 4; p.mat('body', '#ffffff', .55, tex=paint('#3f4245', 901, 256, streak=.2, dirt=.35, edge=.05)); p.mat('lid', '#ffffff', .42, tex=paint('#8d9194', 902, 256, streak=.22, dirt=.12, edge=.05, fade=.09)); n = 8 if far else 32
    def slab(z, w, d, e=5.): t = np.linspace(0, 2 * math.pi, n, endpoint=False); g = lambda q: np.sign(q) * np.abs(q) ** (2 / e); return np.stack([g(np.cos(t)) * w, g(np.sin(t)) * d, np.full(n, z)], 1)
    p.loft('body', [slab(z, w, d) for z, w, d in ((0, .165, .150), (.012, .178, .162), (.10, .188, .172), (.215, .198, .182))]); p.loft('lid', [slab(z, w, d) for z, w, d in ((.206, .200, .184), (.208, .211, .195), (.236, .213, .197), (.244, .206, .190), (.300, .194, .178), (.325, .172, .156), (.336, .130, .115), (.340, .05, .04))])
    if far: return
    metals(p); p.rbox('black', -.045, .045, -.205, -.180, .165, .228, r=.006, seg=2)
    with p.at(0, -.205, .196, pitch=90): p.lathe('zinc', [(.012, 0), (.011, .004), (.002, .005)], n=18, cap0=False)
    for x in (-.12, .12): p.rbox('black', x - .022, x + .022, .180, .204, .19, .25, r=.004, seg=1)
    for x in (-.10, .10): p.rbox('black', x - .02, x + .02, -.13, .13, -.022, .004, r=.004, seg=1)


@prop('lane_lid_twohole', '길바닥의 네모 콘크리트 뚜껑. 0.52 x 0.52 m. 손 넣는 구멍 둘과 깨진 모서리. 길면이 y=0, 위로 6 mm')
def _(p, far):
    p.mat('lid', '#ffffff', .96, tex=concrete(921, 512, 512, '#85817a', .12, 1., .0)); p.mat('rim', '#ffffff', .96, tex=concrete(922, 256, 256, '#76736a', .3, .8, .0)); p.mat('gap', '#1b1a17', 1.); W = .26
    p.box('gap', -W - .002, W + .002, -W - .002, W + .002, -.06, .0005, skip=('-z',))
    for x0, x1, y0, y1 in ((-W - .045, W + .045, -W - .045, -W - .006), (-W - .045, W + .045, W + .006, W + .045), (-W - .045, -W - .006, -W - .006, W + .006), (W + .006, W + .045, -W - .006, W + .006)): p.rbox('rim', x0, x1, y0, y1, -.05, .004, r=.004, seg=1)
    # 구멍 둘을 비운 윗판을 세로 띠 다섯으로 나눠 짠다.
    X = (-W, -.085, -.045, .045, .085, W); top = .006; uv = lambda x, y: (.5 + x / (2 * W), .5 - y / (2 * W))
    def pane(x0, x1, y0, y1): p.add('lid', [(x0, y0, top), (x1, y0, top), (x1, y1, top), (x0, y1, top)], [0, 1, 2, 0, 2, 3], [uv(x0, y0), uv(x1, y0), uv(x1, y1), uv(x0, y1)])
    for i in range(5):
        if i in (1, 3):
            pane(X[i], X[i + 1], -W, -.07); pane(X[i], X[i + 1], .07, W); x0, x1 = X[i], X[i + 1]; V = [(x0, -.07), (x1, -.07), (x1, .07), (x0, .07)]
            for (ax, ay), (bx, by) in zip(V, V[1:] + V[:1]): p.add('rim', [(ax, ay, top), (bx, by, top), (bx, by, -.05), (ax, ay, -.05)], [0, 2, 1, 0, 3, 2], [(0, 0), (1, 0), (1, .5), (0, .5)])
            p.box('gap', x0, x1, -.07, .07, -.052, -.045)
        else: pane(X[i], X[i + 1], -W, W)
    for (ax, ay), (bx, by) in zip([(-W, -W), (W, -W), (W, W), (-W, W)], [(W, -W), (W, W), (-W, W), (-W, -W)]): p.add('rim', [(ax, ay, top), (bx, by, top), (bx, by, -.05), (ax, ay, -.05)], [0, 2, 1, 0, 3, 2], [(0, 0), (2, 0), (2, .2), (0, .2)])


@prop('lane_stone_lantern_box', '수로 위 콘크리트 턱에 놓인 네모 등 상자. 0.26 m 각, 높이 0.37 m. 분홍 화강암 몸, 네 면에 지어낸 마름모와 물결 무늬 쇠창살, 네모뿔 양철 지붕')
def _(p, far):
    rng = np.random.default_rng(931); a = np.ones((256, 256, 3)) * rgb('#8f7b76') * (.86 + .14 * noise(256, 256, 40, rng) + .22 * (rng.random((256, 256)) - .3))[..., None]; p.mat('stone', '#ffffff', .8, tex=picture(a)); p.mat('tin', '#ffffff', .45, .25, tex=zinc(256, 256, '#8e9296', 932, ((.3, .5, .05, .5, .4),))); p.mat('pane', '#6d7476', .3); W = .13; s = 1 if far else 2
    p.rbox('stone', -W, W, -W, W, -.03, .12, r=.006, seg=s); p.box('pane', -W + .018, W - .018, -W + .018, W - .018, .12, .29)
    for x in (-W, W - .022):
        for y in (-W, W - .022): p.rbox('stone', x, x + .022, y, y + .022, .115, .29, r=.003, seg=1)
    p.rbox('stone', -W, W, -W, W, .280, .298, r=.004, seg=s)
    w = W + .018; V = [(-w, -w, .298), (w, -w, .298), (w, w, .298), (-w, w, .298)]
    for i in range(4):
        q, r = V[i], V[(i + 1) % 4]; p.add('tin', [q, r, (0, 0, .372)], [0, 1, 2], [(0, 1), (1, 1), (.5, 0)]); p.add('tin', [q, r, (r[0], r[1], .286), (q[0], q[1], .286)], [0, 2, 1, 0, 3, 2], [(0, 0), (1, 0), (1, .1), (0, .1)])
    p.box('tin', -w, w, -w, w, .286, .287, skip=('-y', '+y', '-x', '+x', '+z')); p.lathe_at('tin', 0, 0, .366, [(.012, 0), (.012, .008), (.004, .014)], 10)
    n = 4 if far else 6
    for k in range(4):
        with p.at(0, 0, 0, yaw=90 * k):
            y = -W + .008; c = .2; r = .070
            for x0, x1, z0, z1 in ((-.106, .106, .122, .130), (-.106, .106, .272, .280), (-.106, -.098, .13, .272), (.098, .106, .13, .272)): p.box('tin', x0, x1, y - .003, y + .003, z0, z1)
            p.ring('tin', (0, y, c), .036, .0032, axis='y', n=12 if far else 32, m=n)
            P = [(.098, 0), (0, r), (-.098, 0), (0, -r)]
            for (ax, az), (bx, bz) in zip(P, P[1:] + P[:1]): p.seg('tin', (ax, y, c + az), (bx, y, c + bz), .0030, n=n, caps=False)
            for q in (-1, 1):
                for v in (-1, 1): a = math.degrees(math.atan2(-v, -q)); p.ring('tin', (q * .098, y, c + v * r), .040, .0028, axis='y', n=6 if far else 14, m=n, a0=a - 45, a1=a + 45)


@prop('lane_round_dormer', '헛간 벽에 붙은 집 모양 상자. 폭 0.78 m(지붕 1.0 m), 높이 0.86 m. 맞배 지붕과 지름 0.44 m 둥근 창, 안에 푸른 격자 천. 벽면이 y=0, 아래 가운데가 원점')
def _(p, far):
    s = 1 if far else 2; p.mat('board', '#ffffff', .75, tex=paint('#a09a88', 941, 256, streak=.35, rust=.05, dirt=.25, edge=.1)); p.mat('roof', '#ffffff', .7, tex=paint('#aaa596', 942, 256, streak=.4, dirt=.2, edge=.12)); W, D, H, T = .36, .20, .50, .74; n = 24 if far else 72; c, R = .34, .22
    # 둥근 구멍을 낸 다섯모꼴 앞판
    out = [(-W, 0), (W, 0), (W, H), (0, T), (-W, H)]
    def hit(a):
        d = (math.cos(a), math.sin(a)); best = 9.
        for (ax, az), (bx, bz) in zip(out, out[1:] + out[:1]):
            ex, ez = bx - ax, bz - az; q = d[0] * ez - d[1] * ex
            if abs(q) < 1e-9: continue
            t = (ax * ez - (az - c) * ex) / q; u = (ax * d[1] - (az - c) * d[0]) / q
            if t > 0 and -1e-6 <= u <= 1 + 1e-6: best = min(best, t)
        return best
    A = sorted(set([round(2 * math.pi * i / n, 6) for i in range(n)] + [round(math.atan2(z - c, x) % (2 * math.pi), 6) for x, z in out])); A.append(A[0] + 2 * math.pi)
    V = [(k * math.cos(a), -D, c + k * math.sin(a)) for a in A for k in (R, hit(a))]; m = len(A); p.add('board', V, sum(([2 * i, 2 * i + 1, 2 * i + 3, 2 * i, 2 * i + 3, 2 * i + 2] for i in range(m - 1)), []), [(.5 + v[0] / (2 * W), 1 - v[2] / T) for v in V])
    for (ax, az), (bx, bz) in zip(out, out[1:] + out[:1]): p.add('board', [(ax, -D, az), (bx, -D, bz), (bx, 0, bz), (ax, 0, az)], [0, 2, 1, 0, 3, 2], [(0, 0), (1, 0), (1, .4), (0, .4)])
    # 안쪽 천: 지어낸 푸른 격자
    def plaid(d, k):
        q = 256 * k; d.rectangle([0, 0, q, q], fill='#8f9ea4')
        for i, (x, w, col) in enumerate(((10, 34, '#33507a'), (62, 14, '#7d2f3a'), (92, 40, '#2c4468'), (150, 10, '#c4b98f'), (176, 36, '#3a6079'), (228, 16, '#7d2f3a'))): d.rectangle([x * k, 0, (x + w) * k, q], fill=col)
    v = np.asarray(supersample((256, 256), plaid, 2), float); cloth = picture((v + v.transpose(1, 0, 2)) / 2 * .62); p.mat('cloth', '#ffffff', .95, tex=cloth)
    with p.at(0, -D + .035, c, pitch=90): p.disc('cloth', 0, 0, 0, R + .004, n)
    p.mat('rim', '#25282b', .4); p.ring('rim', (0, -D - .004, c), R - .002, .016, axis='y', n=n, m=6 if far else 12); p.lathe_at('rim', 0, 0, 0, [(.001, 0), (.001, .001)], 3)
    p.mat('glass', '#3a4448', .08, alpha=.14)
    with p.at(0, -D + .006, c, pitch=90): p.disc('glass', 0, 0, 0, R, n)
    a = math.atan2(T - H, W); L = .56
    for q in (-1, 1):
        with p.at(0, 0, T + .012, roll=0):
            ux, uz = q * math.cos(a), -math.sin(a); nx, nz = q * math.sin(a), math.cos(a); y0, y1, t = -D - .10, .0, .022
            P = [(0, 0), (ux * L, uz * L), (ux * L + nx * t, uz * L + nz * t), (0, t / math.cos(a))]; V = [(x, y, z) for y in (y0, y1) for x, z in P]; F = [0, 1, 2, 0, 2, 3, 4, 6, 5, 4, 7, 6, 0, 4, 5, 0, 5, 1, 1, 5, 6, 1, 6, 2, 2, 6, 7, 2, 7, 3]
            if q < 0: F = [F[i + j] for i in range(0, len(F), 3) for j in (0, 2, 1)]
            p.add('roof', V, F, [(0, .1), (1, .1), (1, 0), (0, 0), (0, 1), (1, 1), (1, .9), (0, .9)])


@prop('lane_lantern_ledge', '수로를 건너지른 콘크리트 턱. 0.89 x 0.44 m, 두께 0.13 m. 길 쪽 끝에 받침이 내려간다. 윗면이 y=0, 로컬 +x 가 길 쪽')
def _(p, far):
    s = 1 if far else 3; p.mat('slab', '#ffffff', .96, tex=concrete(971, 384, 192, '#8d897e', .35, 1.)); p.mat('foot', '#ffffff', .96, tex=concrete(972, 192, 256, '#7d796e', .5, .8))
    p.rbox('slab', -.62, .27, -.22, .22, -.13, 0, r=.012, seg=s); p.rbox('foot', .02, .24, -.20, .20, -.60, -.12, r=.012, seg=s)


# ---------------------------------------------------------------- 석축의 풀
def greens(p, name, k):
    """잎을 다 만든 뒤 부른다. 게임은 leaf 재질을 모든 화분이 나눠 쓰므로 따로 이름을 주고, 잎 그림은 볕에 뜨지 않게 색별로 낮춘다."""
    p.mat(name, '#ffffff', .78, tex=picture(np.asarray(ATLAS, float) * np.array(k)), double=True); p.parts[name] = p.parts.pop('leaf'); del p.mats['leaf']


def round_leaf(q, c, way, up, s, col, far):
    """호박잎처럼 넓고 둥근 잎. 다섯 갈래를 겹쳐 가장자리에 얕은 골을 낸다."""
    way = np.asarray(way, float); way /= np.linalg.norm(way); up = np.asarray(up, float); up -= way * (up @ way); up /= np.linalg.norm(up); side = np.cross(way, up)
    for a, l in ((0, 1.), (-.85, .92), (.85, .92), (-1.75, .78), (1.75, .78)):
        q.leaf(np.asarray(c) + up * .0015 * abs(a), way * math.cos(a) + side * math.sin(a), up, s * .62 * l, s * .62 * l, .35, .10, col, 0, 'round', 2 if far else 3)


@prop('lane_squash_mound', '석축 발치에 번진 호박 덩굴. 폭 2.6 m(로컬 x), 앞(+Z)으로 1.7 m, 높이 0.75 m. 벽면이 y=0')
def _(p, far):
    q = Plant(p, far, 981); rng = np.random.default_rng(982); n = 90 if far else 270
    for i in range(n):
        x = rng.uniform(-1.3, 1.3); v = rng.random() ** 1.25; reach = 1.7 * (1 - .28 * (x / 1.3) ** 2) * (.86 + .16 * math.sin(x * 4 + 1)); y = -.06 - v * reach; h = (.66 - .52 * v) * (1 - .45 * (x / 1.3) ** 2) * (.82 + .22 * math.sin(x * 5 + v * 6)); z = h * rng.uniform(.55, 1.08) + .05
        s = rng.uniform(.17, .30) * (1.25 if far else 1.); q.stem([(x + rng.uniform(-.1, .1), y + .08, max(0, z - .30)), (x, y + .02, z - .06), (x, y, z)], .0045, 0)
        round_leaf(q, (x, y, z), (rng.normal() * .5, -1., rng.uniform(-.55, .05)), np.array((0, -.35, 1.)) + rng.normal(size=3) * .28, s, int(rng.choice((1, 2, 2, 3, 3, 6))), far)
    for i in range(3 if far else 9):
        x = rng.uniform(-1.1, 1.1); y = -rng.uniform(.9, 1.5); P = [(x, y + .5, .10), (x + rng.uniform(-.2, .2), y, .05), (x + rng.uniform(-.4, .4), y - .35, .03)]; q.stem(P, .006, 0)
    greens(p, 'squash', (.66, .76, .38))


@prop('lane_squash_climb', '석축을 타고 오르는 호박 덩굴. 폭 1.5 m, 높이 2.7 m, 위로 갈수록 좁다. 벽면이 y=0')
def _(p, far):
    q = Plant(p, far, 991); rng = np.random.default_rng(992); mid = lambda h: .16 * math.sin(h * 1.7 + .4)
    for k in range(4 if far else 8):
        top = rng.uniform(1.3, 2.7); off = rng.uniform(-.25, .25); T = np.linspace(0, 1, 12); q.stem([(mid(t * top) + off * (1 - .7 * t) + .03 * math.sin(t * 15 + k), -.025 - .02 * math.sin(t * 9 + k), t * top) for t in T], .006, 0)
    for i in range(64 if far else 190):
        h = 2.7 * rng.random() ** 1.35; w = .72 * (1 - h / 3.0) ** .8; x = mid(h) + rng.uniform(-1, 1) * w; out = rng.uniform(.05, .10 + .16 * (1 - h / 2.7)); s = rng.uniform(.14, .26) * (1 - .30 * h / 2.7) * (1.25 if far else 1.)
        q.stem([(x + rng.uniform(-.05, .05), -.02, h - .08), (x, -out, h)], .0035, 0); round_leaf(q, (x, -out, h), (rng.normal() * .5, -.35, -1.), np.array((0, -1., .45)) + rng.normal(size=3) * .25, s, int(rng.choice((1, 2, 2, 3, 3, 6))), far)
    greens(p, 'squash', (.66, .76, .38))


@prop('lane_creeper_dry', '석축에 붙어 붉게 마른 담쟁이. 폭 1.5 m, 높이 1.7 m. 위로 갈라진 가는 줄기에 잔잎이 드문드문. 벽면이 y=0, 아래 가운데가 원점')
def _(p, far):
    q = Plant(p, far, 1001); rng = np.random.default_rng(1002)
    for k in range(5 if far else 11):
        x = rng.uniform(-.62, .62); top = rng.uniform(.7, 1.7) * (1 - .3 * abs(x)); T = np.linspace(0, 1, 6 if far else 12); drift = rng.uniform(-.18, .18); L = [np.array((x + drift * t + .035 * math.sin(t * 17 + k * 2) + .02 * math.sin(t * 41 + k), -.012, t * top)) for t in T]; q.stem(L, .0035, 7)
        for c in L[1:]:
            for _j in range(2):
                d = np.array((rng.choice((-1, 1)) * rng.uniform(.06, .24), 0, rng.uniform(-.02, .12))); e = c + d; q.stem([c, c + d * .5 + (0, -.006, .012), e], .0018, 7)
                for m in range(1 if far else int(rng.integers(1, 5))):
                    a = c + d * rng.uniform(.1, 1.05) + (0, -.012, rng.uniform(-.03, .03)); q.leaf(a, (rng.normal(), -.25, -.8), (0, -1., .2), (.095 if far else .055) * rng.uniform(.7, 1.3), .048 if not far else .08, .4, .3, 7, 3, 'broad', 2)
    greens(p, 'creeper', (.62, .42, .46))
