"""참배길 옆 화강암 계단 둘레(N110·N107·N103)의 소품. 갈색 단층집 앞 살림, 긴 의자, 운동장 철망과 쇠문, 초록 그물, 등나무 시렁, 지붕 달린 게시판.
크기는 사진 두 장을 견줘 잰 값이다(tools/photo/pose.py). 글과 문양은 모두 지어냈다. 벽에 다는 것은 벽면이 y=0, 앞이 -y 다."""
import math
import numpy as np
from PIL import Image, ImageDraw
from street_gakko import art, bolt, elbowed, frame_mats, saddle, skin
from street_lib import noise, oval, paint, prop, supersample
from street_mouth import column, word
from street_plants import Plant, soil
from street_signs import wear

X, Y, Z = np.eye(3)


def rust_paint(p, name, tone, seed, rust=.8, size=256): p.mat(name, '#ffffff', .72, .12, tex=paint(tone, seed, size, streak=.30, rust=rust, dirt=.30, edge=.08))


def netting(tone, seed, cell=16, line=2, size=128):
    """올이 성긴 그물 한 조각. 빈 곳은 뚫린다."""
    c = tuple(int(tone[i:i + 2], 16) for i in (1, 3, 5)); im = Image.new('RGBA', (size, size), c + (0,)); d = ImageDraw.Draw(im); rng = np.random.default_rng(seed)
    for k in range(0, size + 1, cell):
        for q in ([(k, 0), (k, size)], [(0, k), (size, k)]): s = rng.uniform(.82, 1.12); d.line(q, fill=tuple(int(min(255, v * s)) for v in c) + (255,), width=line)
    return im


# ---------------------------------------------------------------- 갈색 집 앞

@prop('hill_chair', '현관 앞의 낡은 야외 의자. 흰 쇠파이프 틀에 짙은 초록 테를 두른 회색 천 등받이, 앉는 자리에 접어 둔 신문, 밑에 비닐로 싼 화분 통. 폭 0.54 m, 높이 0.80 m. 앞이 -y')
def _(p, far):
    p.far = far; n = 6 if far else 14; rust_paint(p, 'tube', '#a9aaa4', 3001, .30); p.mat('rim', '#23372d', .5); p.mat('sling', '#ffffff', .85, tex=paint('#6f7672', 3002, 256, streak=.25, dirt=.35), double=True); p.mat('foot', '#2b2c2b', .8)
    for q in (-1, 1):
        # 앞다리에서 팔걸이로 이어져 뒷다리로 내려가는 관
        p.path('tube', [(q * .27, -.27, .01), (q * .245, -.20, .42), (q * .25, -.19, .60), (q * .25, .02, .62), (q * .235, .17, .55)], .0125, n=n, bend=.06)
        p.path('tube', [(q * .26, .30, .01), (q * .225, .10, .40), (q * .215, -.18, .405)], .0125, n=n, bend=.05); p.path('rim', [(q * .215, -.20, .425), (q * .215, .10, .405), (q * .205, .22, .62), (q * .19, .27, .80)], .011, n=n, bend=.06)
        for y in (-.271, .301): p.lathe_at('foot', q * (.27 if y < 0 else .26), y, 0, [(.017, 0), (.017, .03), (.013, .034)], n)
    p.path('rim', [(-.19, .27, .80), (-.12, .283, .825), (.12, .283, .825), (.19, .27, .80)], .011, n=n, bend=.05); p.path('rim', [(-.215, -.20, .425), (-.18, -.235, .415), (.18, -.235, .415), (.215, -.20, .425)], .011, n=n, bend=.03); p.seg('tube', (-.245, -.19, .40), (.245, -.19, .40), .010, n=n)
    prof = [(-.225, .418), (-.12, .398), (.0, .388), (.085, .396), (.130, .44), (.205, .60), (.262, .79), (.272, .812)]; k = 5 if far else 11
    skin(p, 'sling', [[(x, y - .004 * math.cos(x * 9), z - .016 * math.cos(x / .21 * 1.5708)) for y, z in prof] for x in np.linspace(-.205, .205, k)])
    def news(d, k):
        rng = np.random.default_rng(3003); d.rectangle([0, 0, 300 * k, 220 * k], fill='#5d7391'); d.rectangle([0, 0, 300 * k, 50 * k], fill='#3c527a')
        for i in range(9): d.rectangle([16 * k, (64 + i * 16) * k, (60 + rng.integers(40, 210)) * k, (70 + i * 16) * k], fill='#aab4bf')
        d.rectangle([196 * k, 70 * k, 284 * k, 150 * k], fill='#8f5f57')
    art(p, 'news', (300, 220), news, 3003, .2, .3); p.mat('paper', '#8d9298', .9)
    with p.at(.02, -.05, .392, yaw=9): p.rbox('paper', -.16, .16, -.11, .11, .0, .016, r=.006, seg=1 if far else 3, mats={'+z': 'news'})
    # 비닐 봉지로 싼 통. 주름이 아래로 모인다.
    def wrap(d, k):
        rng = np.random.default_rng(3005); d.rectangle([0, 0, 256 * k, 256 * k], fill='#9b9892')
        for i in range(26): x, y = rng.integers(0, 256, 2); w = int(rng.integers(6, 30)); d.rectangle([x * k, y * k, (x + w) * k, (y + rng.integers(4, 16)) * k], fill=['#8e4a48', '#5f7f86', '#b3aea2', '#7a7f86'][i % 4])
    art(p, 'wrap', (256, 256), wrap, 3005, .1, .5); m = 14 if far else 48; w = np.linspace(0, 6.28319, m, endpoint=False); R = []
    for z, r in ((0, .118), (.03, .135), (.12, .138), (.22, .142), (.27, .150), (.30, .132), (.31, .150)): f = 1 + (.0 if far else .035) * np.sin(w * 13 + z * 20) + .03 * np.sin(w * 3 + z * 9); R.append(np.stack([.03 + r * f * np.cos(w), .06 + r * f * np.sin(w), np.full(m, z + .001)], 1))
    p.loft('wrap', R); p.lathe_at('foot', .03, .06, .29, [(.128, 0), (.001, .004)], m // 2)


@prop('hill_box_things', '나무 칸막이 위의 살림. 파란 물통, 페인트 깡통 둘, 때 묻은 흰 통, 벽에서 나온 수도꼭지와 낡은 상자. 폭 0.72 m, 깊이 0.50 m. 받침 윗면이 z=0')
def _(p, far):
    p.far = far; n = 14 if far else 40; s = 1 if far else 3; p.mat('blue', '#ffffff', .38, tex=paint('#2d83a3', 3011, 256, streak=.20, dirt=.35, edge=.05)); p.mat('cap', '#c6c8c2', .5); p.mat('zinc', '#ffffff', .5, .35, tex=paint('#868782', 3012, 256, streak=.4, rust=.6)); p.mat('white', '#ffffff', .6, tex=paint('#a3a297', 3013, 256, streak=.45, rust=.15, dirt=.5)); p.mat('grime', '#ffffff', .9, tex=paint('#5b564c', 3014, 128, dirt=.5)); p.mat('board', '#ffffff', .85, tex=paint('#a8a59a', 3015, 128, streak=.3, dirt=.5))
    p.rbox('board', -.34, .33, -.48, -.03, .0, .022, r=.006, seg=s)
    # 옆으로 뉘인 납작한 물통
    with p.at(.16, -.27, .118, yaw=8):
        t = [(-.170, .30), (-.160, .72), (-.135, .95), (-.06, 1.), (.06, 1.), (.135, .95), (.160, .72), (.170, .30)]; p.loft('blue', [oval((x, 0, 0), Y, Z, .115 * k, .094 * k, n, 3.) for x, k in t])
        if not far:
            for x in (-.09, -.03, .03, .09): p.loft('blue', [oval((x + e, 0, 0), Y, Z, .115 + q, .094 + q, n, 3.) for e, q in ((-.012, -.002), (-.006, .004), (.006, .004), (.012, -.002))], caps=False)
        p.path('blue', [(-.075, 0, .085), (-.070, 0, .135), (.045, 0, .135), (.055, 0, .085)], .012, n=8, bend=.02); p.seg('cap', (.115, 0, .080), (.135, 0, .118), .024, n=n // 2)
    for x, y, r, h, m in ((-.08, -.34, .055, .125, 'zinc'), (-.195, -.36, .058, .14, 'white')):
        p.lathe_at(m, x, y, .022, [(r, 0), (r, .004), (r * .97, .008), (r * .97, h - .008), (r * 1.02, h - .004), (r * 1.02, h), (r * .93, h), (r * .92, h - .02)], n); p.lathe_at('grime', x, y, .022, [(r * .92, h - .022), (.001, h - .020)], n // 2)
        if not far: p.path('zinc', [(x - r, y, h - .01), (x - r * .9, y - .05, h - .045), (x, y - r - .012, h - .075), (x + r * .9, y - .05, h - .045), (x + r, y, h - .01)], .0018, n=5, bend=.03)
    p.rbox('white', -.31, -.17, -.20, -.02, .022, .235, r=.012, seg=s); p.rbox('grime', -.295, -.185, -.206, -.198, .06, .20, r=.004, seg=1)
    # 벽을 타고 내려온 수도관과 꼭지, 천으로 감아 둔 자리
    elbowed(p, 'zinc', [(-.05, -.025, .43), (-.05, -.025, .30), (-.05, -.10, .30)], .011, n // 3, 'zinc'); p.lathe_at('zinc', -.05, -.085, .29, [(.012, 0), (.016, .02), (.010, .035), (.006, .05)], n // 3); p.path('zinc', [(-.05, -.10, .30), (-.05, -.145, .30), (-.05, -.155, .255)], .009, n=n // 4, bend=.03); p.box('zinc', -.075, -.025, -.090, -.080, .338, .344); p.path('board', [(-.08, -.02, .39), (-.05, -.05, .37), (-.02, -.02, .35)], .016, n=n // 4, bend=.02)


@prop('hill_red_post', '갈색 널벽에 단 붉은 플라스틱 우편함. 비스듬한 뚜껑, 아래 꽃무늬 띠, 붙여 둔 이름표. 폭 0.32 m, 높이 0.41 m, 깊이 0.15 m. 바닥이 z=0')
def _(p, far):
    p.far = far; s = 1 if far else 3; p.mat('red', '#ffffff', .42, tex=paint('#a62c22', 3021, 256, streak=.16, dirt=.22, edge=.06)); p.mat('deep', '#5e1712', .6); p.mat('zinc', '#7a7a75', .5, .4)
    p.rbox('red', -.155, .155, -.135, 0, 0, .33, r=.012, seg=s)
    prof = [(.0, .325), (-.150, .305), (-.158, .312), (-.158, .330), (-.120, .395), (-.105, .408), (.0, .412)]
    ring = lambda x, k: np.array([(x, y * k, .355 + (z - .355) * k) for y, z in prof]); p.loft('red', [ring(-.163, .97), ring(-.160, 1), ring(.160, 1), ring(.163, .97)])
    p.rbox('deep', -.135, .135, -.1385, -.134, .262, .290, r=.003, seg=1)
    def band(d, k):
        d.rectangle([0, 0, 360 * k, 120 * k], fill='#6b5f33'); d.rectangle([6 * k, 6 * k, 354 * k, 114 * k], outline='#a08a48', width=3 * k); d.ellipse([140 * k, 22 * k, 220 * k, 98 * k], outline='#1f1c14', width=8 * k); d.ellipse([164 * k, 44 * k, 196 * k, 76 * k], fill='#1f1c14')
        for q in (-1, 1):
            for i in range(3): x = 180 + q * (64 + i * 34); d.ellipse([(x - 15) * k, (44 + i * 5) * k, (x + 15) * k, (76 - i * 5) * k], fill='#1f1c14')
    art(p, 'band', (360, 120), band, 3022, .1, .3); p.rbox('band', -.125, .125, -.140, -.134, .025, .105, r=.003, seg=1, mats={k: 'deep' for k in ('+x', '-x', '+y', '+z', '-z')})
    def tag(d, k): d.rectangle([0, 0, 70 * k, 150 * k], fill='#c9c4b4'); column(d, k, '木下', 35, 46, 44, '#2a2a28', .5, serif=True)
    art(p, 'tag', (70, 150), tag, 3023, .15, .2); p.box('tag', .085, .130, -.1400, -.134, .125, .225, fit=('-y',))
    if not far:
        for x in (-.10, .10): bolt(p, 'zinc', (x, -.1405, .115), .004)
        p.seg('deep', (-.150, -.020, .322), (.150, -.020, .322), .006, n=8)


@prop('hill_door_plates', '현관 기둥에 단 물건들. 검은 돌 문패와 회색 문등, 모서리에 끼운 흰 종이 부적. 폭 0.16 m, 높이 0.86 m. z 의 0 은 문패 아래')
def _(p, far):
    p.far = far; s = 1 if far else 3
    def plate(d, k): d.rectangle([0, 0, 150 * k, 270 * k], fill='#3b4248'); d.rectangle([8 * k, 8 * k, 142 * k, 262 * k], outline='#59626a', width=2 * k); column(d, k, '木下', 75, 92, 84, '#c9cac3', .6, serif=True)
    art(p, 'plate', (150, 270), plate, 3031, .1, .25); p.mat('slate', '#33383c', .6); p.rbox('slate', -.075, .075, -.022, 0, 0, .27, r=.004, seg=s, mats={'-y': 'plate'})
    p.mat('grey', '#ffffff', .5, .1, tex=paint('#6d7a80', 3032, 128, streak=.3, rust=.2)); p.mat('glass', '#9aa3a4', .25); p.rbox('grey', -.060, .060, -.035, 0, .40, .56, r=.008, seg=s); p.rbox('glass', -.046, .046, -.075, -.030, .415, .515, r=.018, seg=s); p.rbox('grey', -.068, .068, -.095, .0, .525, .545, r=.006, seg=s)
    def slip(d, k): d.polygon([(0, 0), (60 * k, 14 * k), (60 * k, 220 * k), (0, 220 * k)], fill='#bdb8a6'); column(d, k, '家内安全', 30, 50, 34, '#3a3029', .4, serif=True)
    art(p, 'slip', (60, 220), slip, 3033, .25, .3); p.box('slip', .035, .085, -.012, -.004, .64, .86, fit=('-y', '+y'))


@prop('hill_kitchen_pipes', '부엌 벽을 가로지르는 은빛 수도관과 거기서 갈라져 내려가는 굵은 회색 관. 창 밑에 놓는다. 왼쪽 끝이 x=0, 폭 3.75 m. z 의 0 은 널벽 아래, 가로관 높이 1.16 m')
def _(p, far):
    p.far = far; n = 8 if far else 18; p.mat('steel', '#ffffff', .38, .45, tex=paint('#9a9d9b', 3041, 256, streak=.35, rust=.22, dirt=.2, edge=0)); p.mat('vinyl', '#ffffff', .55, tex=paint('#6d7376', 3042, 512, streak=.45, rust=.05, dirt=.4, edge=0)); p.mat('clip', '#6c625a', .6, .3)
    p.path('steel', [(-.02, .01, .98), (.0, -.030, 1.12), (.05, -.032, 1.165), (1.55, -.032, 1.160), (3.40, -.032, 1.158), (3.75, -.032, 1.155)], .0125, n=n, bend=.04); p.seg('steel', (1.50, -.032, 1.160), (1.60, -.032, 1.160), .0175, n=n); p.seg('steel', (3.40, -.032, 1.158), (3.44, -.032, 1.158), .018, n=n)
    for x in (.35, .95, 1.95, 2.45, 3.10, 3.62): saddle(p, 'clip', (x, -.032, 1.160), .0125, 'x', n)
    p.path('vinyl', [(2.59, .005, 1.045), (2.59, -.034, 1.040), (2.59, -.036, .99), (2.59, -.036, .06), (2.59, -.050, -.005)], .024, n=n, bend=.03); p.lathe_at('vinyl', 2.59, -.036, .94, [(.024, 0), (.029, .003), (.029, .055), (.024, .058)], n); p.lathe_at('vinyl', 2.59, -.036, .10, [(.024, 0), (.029, .003), (.029, .055), (.024, .058)], n)
    for z in (.30, .72): saddle(p, 'clip', (2.59, -.036, z), .024, 'z', n)
    def slips(d, k): d.rectangle([0, 0, 120 * k, 30 * k], fill='#b8b5aa')
    art(p, 'tape', (120, 30), slips, 3043, .2, .3)
    if not far:
        for z in (.58, 1.02):
            for x in (3.30, 3.40): p.rbox('tape', x, x + .055, -.004, 0, z, z + .022, r=.001, seg=1)


@prop('hill_corner_drain', '집 모서리에서 축대로 빠져 길가로 꺾이는 흰 플라스틱 관. 위 끝이 원점이고 바깥(-y)으로 0.45 m, 아래로 0.72 m')
def _(p, far):
    p.far = far; n = 8 if far else 20; p.mat('vinyl', '#ffffff', .5, tex=paint('#aeada3', 3051, 256, streak=.45, dirt=.55, edge=0)); p.mat('dark', '#1b1a18', .9)
    pts = [(.16, .02, .02), (.13, -.06, .015), (.06, -.13, -.05), (-.10, -.16, -.10), (-.15, -.18, -.16), (-.16, -.22, -.42), (-.13, -.30, -.70)]; p.path('vinyl', pts, .026, n=n, bend=.06, steps=3 if far else 8, caps=False)
    for a, b in ((0, 1), (3, 4)): c = np.array(pts[a], float); e = np.array(pts[b], float) - c; e /= np.linalg.norm(e); p.seg('vinyl', c - e * .01, c + e * .045, .031, n=n)
    d = np.array(pts[-1]) - np.array(pts[-2]); d /= np.linalg.norm(d); p.seg('dark', np.array(pts[-1]) - d * .02, np.array(pts[-1]) - d * .012, .0245, n=n)


@prop('hill_vent_stack', '부엌 뒤에서 비스듬히 올라와 처마 위로 나온 굵은 흰 배기관. 꼭대기에 갓이 있고 처마 밑에 납작한 이음이 있다. 밑이 원점, 꼭대기는 옆(-x)으로 1.55 m, 위로 2.62 m')
def _(p, far):
    p.far = far; n = 12 if far else 32; p.mat('white', '#ffffff', .55, tex=paint('#a5a398', 3061, 512, streak=.55, rust=.10, dirt=.55, edge=0)); p.mat('tape', '#ffffff', .7, tex=paint('#8a877c', 3062, 128, streak=.5, dirt=.5)); p.mat('dark', '#1b1a18', .9); a, b, c = np.array((0, -.10, 0.)), np.array((-1.42, -.16, 1.98)), np.array((-1.55, -.16, 2.30))
    p.path('white', [a, b, c, c + Z * .16], .062, n=n, bend=.12); e = (b - a) / np.linalg.norm(b - a)
    for t in (.10, .52, 1.55, 2.12): q = a + e * t; p.seg('white', q - e * .035, q + e * .035, .069, n=n)
    p.seg('tape', b - e * .16, b - e * .02, .070, n=n); q = c + Z * .16
    with p.at(*q): p.lathe('white', [(.062, 0), (.070, .004), (.070, .05), (.085, .07), (.115, .075), (.118, .085), (.118, .125), (.10, .150), (.05, .166), (.001, .170)], n=n, cap0=False); p.lathe('dark', [(.001, .072), (.110, .074)], n=n)
    p.lathe_at('tape', 0, -.10, -.04, [(.11, 0), (.10, .05), (.066, .07)], n)


@prop('hill_planters', '축대 위에 겹쳐 둔 플라스틱 화분 상자 둘. 앞 것은 붉은 테에 흰 바구니 무늬, 뒤 것은 크림색. 마른 흙과 비닐이 담겼다. 폭 0.80 m, 높이 0.19 m')
def _(p, far):
    p.far = far; n = 16 if far else 40; p.mat('cream', '#ffffff', .7, tex=paint('#aaa698', 3071, 256, streak=.35, dirt=.55, edge=.05)); p.mat('red', '#ffffff', .6, tex=paint('#9a4a3d', 3072, 128, streak=.3, dirt=.3)); p.mat('film', '#a7a9a5', .35, double=True); p.mat('soil', '#ffffff', 1., tex=paint('#53483b', 3073, 128, streak=0, dirt=.3))
    for cx, yaw, w, top in ((-.20, 4, .40, 'red'), (.22, -3, .42, 'cream')):
        with p.at(cx, -.10 if top == 'red' else -.08, 0, yaw=yaw):
            R = lambda k, z: oval((0, 0, z), X, Y, w / 2 * k, .085 * k, n, 6); p.loft('cream', [R(.90, 0), R(.92, .010), R(.98, .125), R(.985, .130)], caps=True); p.loft(top, [R(.985, .128), R(1.05, .130), R(1.06, .158), R(1.03, .164), R(.97, .160), R(.95, .11)], caps=False); p.loft('soil', [R(.952, .112), R(.952, .1125)])
            if not far:  # 바구니처럼 엇짠 옆면
                for r in range(4):
                    for i in range(11):
                        x = -w * .42 + i * w * .084 + (r % 2) * w * .02; z = .022 + r * .026; k = .905 + .075 * z / .125
                        for q in (-1, 1): p.box('cream', x - .012, x + .012, q * .085 * k - .004, q * .085 * k + .004, z, z + .018)
            if top == 'red': rng = np.random.default_rng(3074); G = [[(x, y, .165 + .035 * math.exp(-((x + .02) ** 2 + y * y * 2) / .008) + rng.uniform(-.006, .006)) for y in np.linspace(-.06, .06, 6)] for x in np.linspace(-.11, .10, 9)]; skin(p, 'film', G, smooth=False)


@prop('hill_bench', '길가의 긴 의자. 등받이는 하늘색으로 칠한 널 한 장, 앉는 자리는 바랜 널 두 장, 녹슨 앵글 다리. 폭 1.75 m, 앉는 높이 0.40 m, 등받이 0.74 m. 앞이 -y')
def _(p, far):
    p.far = far; s = 1 if far else 3; W = .875
    def grain(tone, seed, worn, h=160):
        a = np.asarray(paint(tone, seed, 1024, streak=0, dirt=.12, edge=.03).resize((1024, h)), float); rng = np.random.default_rng(seed); g = noise(1024, h, 6, rng) * .4 + np.asarray(Image.fromarray((rng.random((h // 3, 9)) * 255).astype(np.uint8)).resize((1024, h), Image.BICUBIC), float) / 255 * .6
        m = np.clip((g + worn - .82) * 7, 0, 1)[..., None]; w = np.array((126, 119, 106.)) * (.70 + .5 * g)[..., None]; return Image.fromarray((a * (1 - m) * (.94 + .1 * g[..., None]) + w * m).clip(0, 255).astype(np.uint8))
    p.mat('blue', '#ffffff', .55, tex=grain('#4d86b5', 3081, .16)); p.mat('seat', '#ffffff', .7, tex=grain('#a7a49c', 3082, .34)); p.mat('edge', '#ffffff', .85, tex=grain('#6a7f8c', 3083, .30)); rust_paint(p, 'iron', '#5c4438', 3084, .9)
    p.rbox('blue', -W, W, .155, .180, .575, .740, r=.005, seg=s, mats={'+z': 'edge', '-z': 'edge', '+x': 'edge', '-x': 'edge'})
    for y0, y1 in ((-.205, -.032), (-.022, .150)): p.rbox('seat', -W, W, y0, y1, .375, .403, r=.004, seg=s, mats={'-y': 'edge', '+y': 'edge', '+x': 'edge', '-x': 'edge'})
    for x in (-.62, .62):
        for y in (-.17, .15): p.box('iron', x - .019, x + .019, y - .002, y + .002, 0, .374, fit=('-y', '+y')); p.box('iron', x - .019, x - .015, y - .002, y + .034, 0, .374, fit=('-x', '+x'))
        p.box('iron', x - .019, x - .015, -.19, .182, .336, .374, fit=('-x', '+x')); p.box('iron', x - .019, x + .019, -.19, .182, .370, .374, fit=('-z',)); p.box('iron', x - .017, x - .013, -.16, .16, .10, .125, fit=('-x', '+x')); p.bar('iron', (x, .176, .36), (x, .186, .70), .036, .005)
        if not far:
            for z in (.61, .70): bolt(p, 'iron', (x, .155, z), .006)
            for y in (-.16, -.075, .02, .11): bolt(p, 'iron', (x, y, .403), .006, 0)
    p.box('iron', -.62, .62, -.012, -.008, .10, .125, fit=('-y', '+y'))


# ---------------------------------------------------------------- 운동장 쪽

W, H = 1.80, 1.28


@prop('hill_fence', '운동장 담 위의 철망 틀 한 칸. 흰 칠이 벗겨진 둥근 기둥, 붉게 녹슨 윗대, 하늘빛 아랫대. 철사는 놓는 쪽에서 LineMesh 셰이더로 친다. 폭 1.80 m(로컬 x), 높이 1.28 m. 왼쪽 끝에 기둥이 있어 이어 붙인다')
def _(p, far): rails(p, far, True)


@prop('hill_fence_post', '운동장 철망 줄의 마지막 기둥. 자리는 hill_fence 의 왼쪽 끝과 같다')
def _(p, far): rails(p, far, False)


def rails(p, far, bars):
    p.far = far; n = 10 if far else 22; x = -W / 2; rust_paint(p, 'post', '#a3a49e', 3101, .45, 512); p.mat('mortar', '#ffffff', .95, tex=paint('#77756d', 3102, 128, dirt=.5, streak=0)); p.mat('wire', '#6d7672', .6, .2); p.lathe_at('post', x, 0, 0, [(.030, -.06), (.030, H), (.027, H + .010), (.001, H + .014)], n); p.lathe_at('mortar', x, 0, 0, [(.060, -.05), (.055, .006), (.032, .012)], n)
    if not bars: return
    rust_paint(p, 'top', '#6b5449', 3103, 1.1, 512); rust_paint(p, 'low', '#93a7b0', 3104, .55, 512)
    for m, z in (('top', H - .035), ('low', .085)):
        p.box(m, x + .028, W / 2 - .028, -.020, -.016, z - .020, z + .020, fit=('-y', '+y')); p.box(m, x + .028, W / 2 - .028, -.016, .018, z + .016, z + .020, fit=('+z', '-z'))
        if not far:
            for i in range(6): bolt(p, 'top', (x + .16 + i * .295, -.020, z), .006)
    if not far:
        for z in (.11, .48, .86, H - .06): p.seg('wire', (x, -.003, z), (W / 2, -.003, z), .002, n=5, caps=False)
        for z in (.12, .5, .9, 1.2): p.lathe_at('wire', x, 0, z, [(.0305, 0), (.034, .001), (.034, .004), (.0305, .005)], n)


@prop('hill_gate', '운동장의 붉은 쇠문. 앵글 틀 안에 비스듬한 살과 가운데 동그라미 네 개. 칠이 벗겨져 녹이 비친다. 폭 0.86 m, 높이 1.32 m. 밑이 z=0, 가운데가 원점')
def _(p, far):
    p.far = far; n = 6 if far else 12; w, h = .43, 1.32; rust_paint(p, 'red', '#5e2c23', 3111, .85, 512); p.mat('dark', '#3b2a24', .7, .2)
    for x in (-w, w): p.box('red', x - .019, x + .019, -.019, .019, .02, h, fit=('-y', '+y', '-x', '+x', '+z'))
    for z in (.055, h - .019): p.box('red', -w + .019, w - .019, -.017, .017, z - .019, z + .019, fit=('-y', '+y', '+z', '-z'))
    for z in (.52, .64): p.box('red', -w + .019, w - .019, -.006, .006, z - .010, z + .010, fit=('-y', '+y'))
    for i in range(4): p.ring('red', (-.27 + i * .18, 0, .58), .042, .0065, n=12 if far else 28, m=n // 2)
    for i in range(7):
        a = -.36 + i * .12; b = a + (.055 if i % 2 else -.055); p.seg('red', (a, 0, .074), (b, 0, h - .038), .0085, n=n)
    for z in (.22, 1.12): p.seg('dark', (w + .030, 0, z - .045), (w + .030, 0, z + .045), .013, n=n); p.box('dark', w + .012, w + .030, -.008, .008, z - .02, z + .02)
    p.rbox('dark', -w - .015, -w + .075, -.032, -.018, .77, .86, r=.004, seg=1 if far else 2); p.seg('dark', (-w - .055, -.030, .815), (-w + .10, -.030, .815), .008, n=n); p.path('dark', [(-w + .07, -.030, .815), (-w + .07, -.065, .81), (-w + .07, -.068, .775)], .006, n=n, bend=.012)


@prop('hill_green_net', '낮은 담에 걸쳐 둔 초록 그물. 두 군데가 솟고 오른쪽 자락이 길바닥까지 흘러내린다. 폭 1.75 m, 담 윗면이 z=0 이고 앞(-y)으로 늘어져 0.62 m 내려간다')
def _(p, far):
    p.far = far; rng = np.random.default_rng(3121); p.mat('net', '#ffffff', .75, tex=netting('#1f8a68', 3121, 16, 3), mask=True, double=True); p.mat('rope', '#1c6f58', .8); nx, ny = (24, 12) if far else (72, 34); L = np.concatenate([np.zeros(1), rng.uniform(0, 6.28, 8)])
    def spot(u, v, lift):
        x = -.875 + 1.75 * u + .06 * math.sin(v * 5 + L[1]) * v; fall = .22 + .14 * math.sin(u * 3.1) + .34 * math.exp(-((u - .80) / .11) ** 2) + .05 * math.sin(u * 17 + L[2]); up = .10 * math.exp(-((u - .30) / .07) ** 2) + .07 * math.exp(-((u - .70) / .09) ** 2)
        s = v * (.22 + fall); wave = .020 * math.sin(u * 38 + v * 4 + L[3]) * v + .012 * math.sin(u * 71 + L[4]) * v + .010 * math.sin(v * 19 + u * 9)
        if s < .22: y, z = .10 - s, .012 + up * math.sin(math.pi * min(1, s / .22 * .9 + .05)) + abs(wave) * .7
        else: d = s - .22; y, z = -.128 - .05 * min(1, d * 6) - .10 * d - wave - .10 * max(0, d - .42), -.95 * d + .012 + up * .16
        return (x, y - lift, z + lift * (s < .22))
    for lift, k in ((0., 1.), (.022, .93)) if not far else ((0., 1.),):
        V = [spot(min(1, max(0, .5 + (i / nx - .5) * k + (.02 if lift else 0))), j / ny * k, lift) for i in range(nx + 1) for j in range(ny + 1)]; m = ny + 1; F = []
        for i in range(nx):
            for j in range(ny): a = i * m + j; F += [a, a + 1, a + m + 1, a, a + m + 1, a + m]
        P = np.array(V).reshape(nx + 1, m, 3); sl = np.concatenate([np.zeros((nx + 1, 1)), np.cumsum(np.linalg.norm(np.diff(P, axis=1), axis=2), 1)], 1); p.add('net', V, F, [(i / nx * 1.75 / .20 + lift * 3, sl[i, j] / .20) for i in range(nx + 1) for j in range(m)], smooth=True)
    p.path('rope', [spot(u, 1, 0) for u in np.linspace(0, 1, 9 if far else 40)], .004, n=4 if far else 6, bend=.01)


@prop('hill_red_sign', '철망에 묶은 붉은 세로 팻말. 흰 글씨가 햇볕에 바랬다. 폭 0.15 m, 높이 0.68 m. 밑이 z=0. 글은 지어냈다')
def _(p, far):
    p.far = far; s = 1 if far else 2
    def go(d, k): d.rectangle([0, 0, 150 * k, 680 * k], fill='#7d2f26'); d.rectangle([7 * k, 7 * k, 143 * k, 673 * k], outline='#a9655a', width=2 * k); word(d, k, '坂の町', 75, 52, 36, '#cdbfb2', 0, wide=120); column(d, k, '見晴坂', 75, 170, 100, '#d6ccbf', 1.4); column(d, k, '六', 75, 520, 84, '#d6ccbf', 1.4); word(d, k, '丁目', 75, 620, 40, '#cdbfb2', 0)
    art(p, 'face', (150, 680), go, 3131, .22, .25, .04); p.mat('back', '#6f706b', .5, .3); p.mat('wire', '#77766f', .5, .4); p.rbox('back', -.075, .075, -.006, 0, 0, .68, r=.002, seg=s, mats={'-y': 'face'})
    if not far:
        for z in (.05, .63): bolt(p, 'wire', (0, -.006, z), .004); p.path('wire', [(-.02, -.006, z), (-.03, .025, z), (.03, .025, z), (.02, -.006, z)], .0014, n=5, bend=.01)


@prop('hill_info_board', '철망에 매단 쓰레기 내는 날 안내판. 비닐로 씌워 물이 찼고 붉은 머리띠와 초록 딱지가 바랬다. 폭 0.42 m, 높이 0.62 m. 밑이 z=0. 글은 지어냈다')
def _(p, far):
    p.far = far; s = 1 if far else 2
    def go(d, k):
        d.rectangle([0, 0, 420 * k, 620 * k], fill='#a9b3b6'); d.rectangle([0, 0, 420 * k, 78 * k], fill='#9d4c42'); word(d, k, '収集日', 210, 40, 52, '#ddd5c8', 1.4)
        for x, t in ((110, '火'), (310, '金')): d.rounded_rectangle([(x - 88) * k, 96 * k, (x + 88) * k, 214 * k], 16 * k, fill='#4d9076'); word(d, k, t, x, 154, 92, '#d9ded2', 2)
        for i, t in enumerate(('もえるごみ', '朝八時までに', 'お出しください')): word(d, k, t, 210, 258 + i * 50, 40, '#384349', .7, wide=380)
        for i in range(4): x = 60 + i * 100; d.rounded_rectangle([(x - 36) * k, 424 * k, (x + 36) * k, 510 * k], 8 * k, fill=['#8f5a52', '#5d7f95', '#a39655', '#66896f'][i]); d.ellipse([(x - 18) * k, 446 * k, (x + 18) * k, 488 * k], fill='#c4c7c0')
        d.rectangle([30 * k, 540 * k, 390 * k, 546 * k], fill='#6b7980'); word(d, k, '見晴坂町内会', 210, 578, 36, '#384349', .5, wide=330)
    art(p, 'face', (420, 620), go, 3141, .24, .18, .0, .3); p.mat('back', '#a0a49f', .5); p.mat('wire', '#77766f', .5, .4); p.rbox('back', -.21, .21, -.008, 0, 0, .62, r=.003, seg=s, mats={'-y': 'face'})
    if not far:
        for x in (-.18, .18):
            for z in (.03, .59): bolt(p, 'wire', (x, -.008, z), .005); p.path('wire', [(x, -.008, z), (x - .012, .02, z + .01), (x + .012, .02, z + .01), (x, -.008, z)], .0013, n=5, bend=.006)


@prop('hill_stub_lid', '길가에 솟은 짧은 쇠통과 물결무늬 뚜껑. 갈색으로 녹슬었다. 지름 0.24 m, 높이 0.13 m')
def _(p, far):
    p.far = far; n = 18 if far else 48; rust_paint(p, 'iron', '#4a3a31', 3151, .8); p.mat('mortar', '#ffffff', .95, tex=paint('#77736a', 3152, 128, dirt=.5)); p.lathe('mortar', [(.175, -.03), (.165, .008), (.118, .014)], n=n); p.lathe('iron', [(.112, -.02), (.112, .095), (.120, .098), (.120, .122), (.114, .128), (.100, .128), (.098, .122), (.001, .122)], n=n)
    if not far:
        for i in range(-4, 5): w = math.sqrt(max(0, .094 ** 2 - (i * .020) ** 2)); p.path('iron', [(x, i * .020 + .004 * math.sin(x * 90), .1235) for x in np.linspace(-w, w, 9)], .0045, n=6, bend=.004)


@prop('hill_blue_bin', '체육관 문 옆의 파란 뚜껑 달린 쓰레기통. 높이 0.62 m, 폭 0.38 m')
def _(p, far):
    p.far = far; n = 16 if far else 36; p.mat('blue', '#ffffff', .5, tex=paint('#4a78a8', 3161, 256, streak=.3, dirt=.45, edge=.04)); R = lambda k, z, e=5: oval((0, 0, z), X, Y, .19 * k, .16 * k, n, e); p.loft('blue', [R(.80, 0), R(.82, .01), R(.97, .50), R(.98, .505), R(1.03, .507), R(1.04, .53), R(1.02, .545), R(.96, .60), R(.88, .618), R(.5, .624)])
    p.path('blue', [(-.06, 0, .618), (-.055, 0, .65), (.055, 0, .65), (.06, 0, .618)], .010, n=8, bend=.02)


@prop('hill_trellis', '등나무를 올린 하늘색 쇠파이프 시렁. 기둥 여섯, 보와 도리, 기둥머리마다 버팀 두 개. 폭 3.8 m(로컬 x), 깊이 2.2 m(안쪽 +y), 높이 2.28 m. 앞줄 왼쪽 기둥이 x=-1.9, y=0')
def _(p, far):
    p.far = far; n = 8 if far else 18; rust_paint(p, 'blue', '#5b8fb2', 3171, .45, 512); p.mat('mortar', '#ffffff', .95, tex=paint('#77736a', 3172, 128, dirt=.5)); top = 2.24
    for y in (0., 2.2):
        for x in (-1.9, 0., 1.9):
            p.seg('blue', (x, y, -.25), (x, y, top), .0245, n=n); p.lathe_at('mortar', x, y, 0, [(.075, -.05), (.070, .008), (.026, .016)], n)
            for q in (-1, 1):
                if abs(x + q * .32) < 2.: p.seg('blue', (x, y, top - .34), (x + q * .32, y, top), .013, n=n // 2)
        p.seg('blue', (-2.1, y, top), (2.1, y, top), .0215, n=n)
    for x in np.linspace(-1.9, 1.9, 7): p.seg('blue', (x, -.25, top + .036), (x, 2.45, top + .036), .0165, n=n)
    for y in (.55, 1.1, 1.65): p.seg('blue', (-2.1, y, top + .062), (2.1, y, top + .062), .011, n=n // 2)


@prop('hill_wisteria', '시렁 위로 퍼진 등나무. 비틀린 줄기 두 가닥이 안쪽에서 올라가 퍼지고, 가을이라 잎 끝이 노랗다. 자리는 hill_trellis 와 같다. 앞으로 0.45 m, 왼쪽으로 1.1 m 늘어진다')
def _(p, far):
    q = Plant(p, far, 3181); rng = q.rng; top = 2.30; root = np.array((1.05, 1.45, -.05)); crown = root + (-.25, -.15, top + .02)
    for k in range(3):  # 서로 감긴 줄기
        q.stem([root + (math.cos(t * 5 + k * 2.1) * (.055 - .02 * t) - .25 * t ** 2, math.sin(t * 5 + k * 2.1) * (.055 - .02 * t) - .15 * t, t * (top + .05)) for t in np.linspace(0, 1, 7 if far else 16)], .042 - .008 * k, 2)
    ends = []
    for i in range(16):  # 시렁을 따라 뻗은 가지
        a = i * 2.39996; r = .5 + 2.2 * ((i + .5) / 16) ** .6; tip = np.array((np.clip(crown[0] + math.cos(a) * r * 1.25, -2.7, 2.3), np.clip(crown[1] + math.sin(a) * r * .8, -.4, 2.6), top + rng.uniform(.0, .22))); mid = crown * .5 + tip * .5 + (0, 0, rng.uniform(.05, .18)); q.stem([crown, mid, tip], .013, 1); ends += [mid, tip]
    ends = np.array(ends)
    def frond(at, way, L, cols):
        """작은 잎이 마주 난 깃꼴 잎."""
        way = way / np.linalg.norm(way); side = np.cross(way, Z); side /= max(np.linalg.norm(side), 1e-6); m = 3 if far else 6; pos = np.array(at, float)
        for j in range(m):
            d = way * math.cos(j * .16) - Z * math.sin(j * .16 + .10); pos = pos + d * L / m; s = L * (.38 - .02 * j)
            for e in (-1, 1): q.leaf(pos, side * e + d * .45 - Z * .25, Z, s, s * (.6 if far else .46), .6, .25, int(rng.choice(cols)), 0, 'broad', 2)
        q.leaf(pos, d, Z, L * .30, L * .12, .4, .25, int(rng.choice(cols)), 0, 'broad', 2)
    count = 300 if far else 1050
    for i in range(count):
        x = rng.uniform(-2.35, 2.35); y = rng.uniform(-.45, 2.65); lump = math.sin(x * 2.3 + 1.1) * math.sin(y * 2.7 + .4)
        if rng.random() < .10 - .30 * lump and abs(x) > .4: continue
        edge = min(x + 2.35, 2.35 - x, y + .45, 2.65 - y); z = top + .05 + (.42 + .20 * lump) * min(1, edge * 2.2) * rng.uniform(0, 1.6) - (.22 * rng.random() if edge < .3 else 0); out = np.array((x * .3 + rng.normal(0, .8), (y - 1.1) * .4 + rng.normal(0, .8), rng.uniform(-.25, .7))); frond((x, y, z), out, rng.uniform(.30, .46), [2, 3, 3, 5, 1, 7] if z > top + .4 else [0, 1, 2, 6, 7])
    for i in range(9 if far else 26):  # 가장자리로 늘어진 덩굴
        x = rng.uniform(-2.3, 2.2); f = rng.random() < .7; at = np.array((x, -.42 if f else 2.6, top + .05)); L = rng.uniform(.15, .55); tip = at + (rng.normal(0, .1), -.12 if f else .1, -L); q.stem([at, at * .5 + tip * .5 + (0, -.05, .03), tip], .003, 0)
        for t in np.linspace(.2, 1, 4): frond(at * (1 - t) + tip * t, np.array((rng.normal(), -.6 if f else .6, -.5)), .20, [2, 3, 5, 7])
    # 왼쪽 위 난간으로 타고 올라간 가닥
    path = [np.array(v, float) for v in ((-2.1, .8, top), (-2.6, 1.1, top + .35), (-3.0, 1.5, top + .95), (-3.35, 1.7, top + 1.35))]; q.stem(path, .006, 0)
    for t in np.linspace(0, 2.99, 14 if far else 40): i = int(t); at = path[i] * (1 - t + i) + path[i + 1] * (t - i); frond(at, np.array((rng.normal(), rng.normal(), rng.uniform(-.5, .4))), rng.uniform(.16, .28), [2, 3, 5, 5])


# ---------------------------------------------------------------- 계단 앞

@prop('hill_board', '계단 옆의 지붕 달린 마을 게시판. 갈색 쇠기둥 둘, 휘어 내려온 함석 지붕, 유리문 속 초록 바탕에 바랜 종이. 폭 1.62 m, 높이 2.45 m. 앞이 -y. 글은 지어냈다')
def _(p, far):
    p.far = far; s = 1 if far else 2; p.mat('brown', '#ffffff', .5, .1, tex=paint('#4d3529', 3201, 512, streak=.22, rust=.25, dirt=.3, edge=.05)); p.mat('roof', '#ffffff', .5, .15, tex=paint('#584b45', 3202, 512, streak=.35, rust=.2, dirt=.2, edge=.04)); p.mat('mortar', '#ffffff', .95, tex=paint('#8a867c', 3203, 128, dirt=.5)); p.mat('zinc', '#7b7a74', .5, .4)
    for x in (-.665, .665): p.rbox('brown', x - .038, x + .038, -.038, .038, -.10, 2.16, r=.006, seg=s); p.lathe_at('mortar', x, 0, 0, [(.17, -.06), (.15, .012), (.06, .028)], 10 if far else 24)
    p.rbox('brown', -.627, .627, -.055, .045, .98, 2.02, r=.008, seg=s)
    def sheet(d, k):
        rng = np.random.default_rng(3204); d.rectangle([0, 0, 1160 * k, 940 * k], fill='#2f6354'); d.line([(580 * k, 0), (580 * k, 940 * k)], fill='#214a3f', width=5 * k)
        def paper(x, y, w, h, title, tone, lines): d.rectangle([x * k, y * k, (x + w) * k, (y + h) * k], fill=tone); word(d, k, title, x + w / 2, y + 44, 40, '#3c3a35', .8, wide=w - 24); [d.rectangle([(x + 22) * k, (y + 86 + i * 24) * k, (x + 22 + rng.integers(w // 2, w - 44)) * k, (y + 92 + i * 24) * k], fill='#85837a') for i in range(lines)]; [d.ellipse([(x + q * (w - 16) + 4) * k, (y + 6) * k, (x + q * (w - 16) + 14) * k, (y + 16) * k], fill='#8c8f90') for q in (0, 1)]
        paper(24, 30, 250, 400, '坂の町だより', '#a99c78', 12); paper(290, 40, 240, 330, '防火訓練', '#b4ab8c', 9); paper(40, 470, 300, 440, '回覧', '#c3c2b8', 13); paper(860, 40, 250, 350, '清掃の日', '#c8c8c0', 10)
    art(p, 'sheet', (1160, 940), sheet, 3204, .16, .12); p.box('sheet', -.58, .58, -.0585, -.056, 1.03, 1.97, fit=('-y',)); p.mat('glass', '#8fa3a2', .08); p.mat('frame', '#ffffff', .5, .1, tex=paint('#5a4034', 3205, 256, streak=.2, rust=.2))
    for x0, x1 in ((-.60, -.565), (-.015, .015), (.565, .60)): p.box('frame', x0, x1, -.074, -.055, 1.0, 2.0, fit=('-y',))
    for z in (1.0, 1.968): p.box('frame', -.565, .565, -.074, -.055, z, z + .032, fit=('-y',))
    if not far: p.lathe_at('zinc', .0, -.076, 1.45, [(.010, 0), (.010, .03)], 12); [p.seg('zinc', (x, -.074, z - .03), (x, -.074, z + .03), .006, n=8) for x in (-.60, .60) for z in (1.15, 1.85)]
    # 두께 있는 휜 지붕. 앞뒤로 흘러내리며 끝이 들린다.
    k = 7 if far else 17; Q = [(y, 2.17 + .27 * (1 - abs(y) / .36) ** 1.7 + .010 * (abs(y) / .36) ** 6) for y in np.linspace(-.36, .36, k)]; prof = [(y, z) for y, z in Q] + [(y, z - .045) for y, z in Q[::-1]]
    ring = lambda x: np.array([(x, y, z) for y, z in prof]); skin(p, 'roof', [[(x, y, z) for y, z in Q] for x in np.linspace(-.83, .83, 3)], u=2.); skin(p, 'brown', [[(x, y, z - .045) for y, z in Q[::-1]] for x in np.linspace(-.83, .83, 3)], u=2.)
    for x, flip in ((-.83, 1), (.83, -1)): V = [(x, y, z) for y, z in Q] + [(x, y, z - .045) for y, z in Q]; F = sum(([j, j + k, j + 1, j + 1, j + k, j + k + 1][::flip] for j in range(k - 1)), []); p.add('brown', V, F, [(j / k, 0) for j in range(k)] + [(j / k, 1) for j in range(k)])
    for y in (-.36, .36): p.box('brown', -.83, .83, y - .012, y + .012, Q[0][1] - .050, Q[0][1] + .004, fit=('-y', '+y'))
    p.rbox('roof', -.85, .85, -.045, .045, 2.41, 2.475, r=.02, seg=s)
    for x in (-.665, .665): p.box('brown', x - .02, x + .02, -.30, .30, 2.10, 2.15)


@prop('hill_red_bush', '비탈 위의 붉게 물든 떨기나무. 폭 1.5 m, 높이 0.95 m')
def _(p, far): bush(p, far, 3211, .75, .95, 900, .085, True)


@prop('hill_dry_bush', '운동장 담 안쪽의 잎이 반쯤 마른 수국. 폭 1.2 m, 높이 0.85 m')
def _(p, far): bush(p, far, 3221, .60, .85, 520, .10, False)


def bush(p, far, seed, spread, height, count, size, red):
    """밑에서 갈라져 비스듬히 선 가지마다 잎이 달린 떨기. 가지가 군데군데 비친다."""
    q = Plant(p, far, seed); rng = q.rng; tips = []
    for i in range(12 if far else 26):
        a = i * 2.39996; r = math.sqrt((i + .5) / 26) if not far else math.sqrt((i + .5) / 12); tip = np.array((math.cos(a) * spread * r, math.sin(a) * spread * r * .7, height * (1 - .45 * r * r) * rng.uniform(.8, 1.05))); mid = tip * (.42, .42, .55) + rng.normal(0, .02, 3); q.stem([(math.cos(a) * .06, math.sin(a) * .06, -.05), mid, tip], .007, 5); tips.append((mid, tip))
    for i in range(count // 3 if far else count):
        m, t = tips[rng.integers(len(tips))]; k = rng.uniform(.0, 1.) ** .7; at = m * (1 - k) + t * k + rng.normal(0, .035, 3); s = size * rng.uniform(.7, 1.3) * (1.5 if far else 1); out = np.array((*(at[:2] / spread + rng.normal(0, .6, 2)), rng.uniform(-.3, .6)))
        if red: q.leaf(at, out, Z, s, s * .52, .8, .3, *((0, 2) if rng.random() < .22 else (7, 3) if rng.random() < .55 else (7, 0)), 'broad', 2 if far else 4)
        else: q.leaf(at, out, Z, s, s * .62, 1.3, .45, *((7, 0) if rng.random() < .55 else (5, 3) if rng.random() < .6 else (3, 0)), 'broad', 2 if far else 4)


@prop('hill_wall_vine', '돌축대를 덮고 늘어진 덩굴. 위에서 1.7 m 흘러내리고 자잘한 흰 꽃이 핀다. 폭 1.8 m. 벽이 y=0, 위 끝이 z=0')
def _(p, far): vine(p, far, 3231, 4)


@prop('hill_wall_vine_pink', '돌축대에 늘어진 덩굴. 옅은 자주색 꽃이 핀다. 크기는 hill_wall_vine 과 같다')
def _(p, far): vine(p, far, 3241, 5)


def vine(p, far, seed, bloom):
    q = Plant(p, far, seed); rng = q.rng; n = 14 if far else 46
    for i in range(n):
        x = rng.uniform(-.85, .85); L = rng.uniform(.45, 1.7) * (1 - .35 * (abs(x) / .85) ** 2); pts = [np.array((x, .06, .10)), np.array((x + rng.normal(0, .05), -.10 - rng.uniform(0, .12), .08 + rng.uniform(0, .10)))]
        for t in np.linspace(.25, 1, 4): pts.append(np.array((x + rng.normal(0, .07) + .10 * t * math.sin(i), -.05 - rng.uniform(.0, .15) * (1 - .5 * t), -L * t)))
        q.stem(pts, .0035, 0); m = int((8 if far else 20) * (L + .4))
        for k in range(m):
            t = rng.uniform(0, 4.99); j = int(t); at = pts[j] * (1 - t + j) + pts[j + 1] * (t - j); s = rng.uniform(.045, .085) * (1.6 if far else 1); q.leaf(at, (rng.normal(0, 1), -abs(rng.normal(0, .7)) - .15, rng.uniform(-.7, .4)), (0, -.6, 1), s, s * .72, .6, .25, int(rng.choice((0, 1, 1, 2, 3, 6))), 0, 'broad', 2 if far else 3)
        if not far and rng.random() < .7:
            for k in range(rng.integers(3, 9)):
                t = rng.uniform(.8, 4.9); j = int(t); at = pts[j] * (1 - t + j) + pts[j + 1] * (t - j) + (rng.normal(0, .04), -.05, rng.normal(0, .04)); s = rng.uniform(.020, .034)
                for e in range(5): a = e * 1.2566 + k; q.leaf(at, (math.cos(a), -.5, math.sin(a)), (0, -1, 0), s, s * .8, .3, .2, bloom, 2, 'round', 2)
