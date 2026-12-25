"""길가에 선 물건 둘째 묶음. 역 앞 검은 전화 부스와 긴 의자, 찻집 앞 푸른 수납 상자, 접이식 운반 상자, 가게 앞 특가 수레·공 철망통·헌책 수레.

부스와 긴 의자는 거리 사진 N303·N293, 수납 상자는 N222 에서 읽었다. 가게 앞 수레 셋은 지어낸 가게의 것이라 흔한 짜임을 따랐다.
바닥이 z=0, 앞이 -y 이다.
"""
import math
import numpy as np
from street_lib import paint, prop, oval, sticker, supersample
from street_meter import font
from street_school import telephone, wood
from street_stone import stone_skin

X, Y, Z = np.eye(3)


@prop('phone_booth', '역 앞의 검은 갈색 전화 부스. 폭·깊이 0.98 m, 높이 2.43 m. 가운데가 접히는 문, 유리 벽, 안에 초록 공중전화와 번호책. 글은 でんわ. 바닥 가운데가 원점, 앞이 -y')
def _(p, far):
    s = 1 if far else 2; R = .475; T = 2.20
    p.mat('frame', '#ffffff', .42, .35, tex=paint('#2b2723', 4701, 256, streak=.16, dirt=.14, edge=.06, fade=.05)); p.mat('trim', '#b4b5ae', .4, .6); p.mat('glass', '#8f8a7c', .08, alpha=.16); p.mat('rubber', '#15181a', .6)
    p.mat('conc', '#ffffff', .95, tex=stone_skin('#77756e', 4702, 256, .15, .06)); p.mat('lime', '#ffffff', .36, tex=paint('#79b03f', 4703, 256, streak=.10, dirt=.12, edge=.05, fade=.04)); p.mat('grey', '#5b625e', .5); p.mat('pale', '#d5d8d1', .4); p.mat('steel', '#a3a7a4', .35, .6); p.mat('lamp', '#eeeadd', .4, emit='#4a463a')
    p.rbox('conc', -.50, .50, -.50, .50, -.10, .100, r=.012, seg=1); p.box('grey', -R + .03, R - .03, -R + .03, R - .03, .100, .106)
    # 네 기둥과 머리 띠, 밝은 테를 두른 평지붕
    for x in (-1, 1):
        for y in (-1, 1): p.rbox('frame', x * R - .034, x * R + .034, y * R - .034, y * R + .034, .095, T, r=.006, seg=1)
    p.rbox('frame', -R - .034, R + .034, -R - .034, R + .034, T - .02, 2.385, r=.008, seg=s); p.rbox('trim', -R - .050, R + .050, -R - .050, R + .050, 2.383, 2.410, r=.005, seg=1); p.rbox('frame', -R + .02, R - .02, -R + .02, R - .02, 2.405, 2.430, r=.01, seg=1)
    # 옆과 뒤: 발치 판, 허리 살, 유리 두 장
    def side(at, turn):
        with p.at(*at, yaw=turn):
            w = R - .034; p.rbox('frame', -w, w, -.016, .016, .10, .235, r=.003, seg=1); p.rbox('frame', -w, w, -.014, .014, 1.085, 1.135, r=.003, seg=1); p.rbox('frame', -w, w, -.016, .016, T - .060, T, r=.003, seg=1)
            for a, b in ((.235, 1.085), (1.135, T - .060)):
                p.box('glass', -w, w, -.003, .003, a, b)
                if not far:
                    for x in (-1, 1): p.box('rubber', x * w - .006, x * w + .006, -.008, .008, a, b)
    side((-R, 0, 0), 90); side((R, 0, 0), 90); side((0, R, 0), 0)
    # 두 폭으로 접히는 문. 가운데 두 살대가 맞붙어 굵은 띠로 보인다
    w = R - .036
    for k in (-1, 1):
        a, b = sorted((k * .004, k * w)); y = -R
        for x0, x1 in ((a, a + (.085 if k > 0 else .040)), (b - (.040 if k > 0 else .085), b)): p.rbox('frame', x0, x1, y - .017, y + .017, .115, T - .028, r=.004, seg=s)
        for z0, z1 in ((.115, .250), (1.090, 1.130), (T - .085, T - .028)): p.rbox('frame', a + .03, b - .03, y - .014, y + .014, z0, z1, r=.003, seg=1)
        p.box('glass', a + .03, b - .03, y - .003, y + .003, .25, T - .08)
    p.path('trim', [(.050, -R - .017, .92), (.050, -R - .052, .94), (.050, -R - .052, 1.24), (.050, -R - .017, 1.26)], .009, n=5 if far else 10, bend=.02)
    def sign(d, k): d.rectangle([0, 0, 320 * k, 64 * k], fill='#2b2723'); d.text((160 * k, 31 * k), 'でんわ', font=font(46 * k), fill='#ded9c8', anchor='mm')
    p.mat('sign', '#ffffff', .5, tex=supersample((320, 64), sign)); p.plate('sign', 0, -R - .0355, 2.235, .56, .112)
    if not far:
        p.rbox('trim', -.09, .09, -R - .040, -R - .016, T - .020, T - .006, r=.003, seg=1)
        for x in (-R, R): p.box('rubber', x - .035, x + .035, -.04, .04, 1.55, 1.552)
    # 안쪽: 천장등, 뒤판, 선반, 전화기, 번호책
    p.rbox('lamp', -.20, .20, -.12, .12, T - .035, T - .018, r=.006, seg=1); p.rbox('steel', -.24, .24, R - .060, R - .030, .84, 1.70, r=.006, seg=s); p.rbox('steel', -.31, .31, .10, R - .030, .895, .920, r=.006, seg=s)
    p.mat('note', '#ffffff', .6, tex=sticker(192, 96, 4704, '#3f7d4d')); p.plate('note', 0, R - .064, 1.52, .34, .10)
    with p.at(.03, .255, .922): telephone(p, far, 1 if far else 2, 6 if far else 12)
    p.rbox('steel', -.28, .28, .12, R - .030, .690, .702, r=.004, seg=1); p.rbox('pale', -.24, .00, .15, .37, .703, .742, r=.004, seg=1); p.rbox('grey', -.235, -.005, .155, .365, .744, .776, r=.004, seg=1)


@prop('bench_iron', '등받이 없는 긴 의자. 폭 1.75 m, 깊이 0.42 m, 앉는 높이 0.44 m. 짙은 널 네 장과 밖으로 휜 검은 주물 다리. 바닥 가운데가 원점')
def _(p, far):
    p.mat('iron', '#ffffff', .5, .3, tex=paint('#2c2d2b', 4711, 256, streak=.12, dirt=.16, rust=.10, edge=.16, fade=.10))
    for i in range(2): p.mat(f'plank{i}', '#ffffff', .75, tex=wood(('#54433a', '#4b3b32')[i], 4712 + i, 128, 512, grey=.35).rotate(90, expand=True))
    for i in range(4): y = -.158 + .1053 * i; p.rbox(f'plank{i % 2}', -.875, .875, y - .047, y + .047, .405, .440, r=.007, seg=1 if far else 2)
    n = 4 if far else 8
    for x in (-.62, .62):
        p.rbox('iron', x - .022, x + .022, -.19, .19, .382, .405, r=.004, seg=1)
        for y in (-1, 1):
            p.path('iron', [(x, y * .165, .390), (x, y * .135, .25), (x, y * .150, .11), (x, y * .205, .018)], .017, n=n, bend=.06, steps=2 if far else 5); p.rbox('iron', x - .032, x + .032, y * .205 - .030, y * .205 + .030, 0, .014, r=.004, seg=1)
        if not far: p.path('iron', [(x, -.137, .235), (x, 0, .165), (x, .137, .235)], .011, n=n, bend=.05)
    if not far: p.path('iron', [(-.62, 0, .17), (.62, 0, .17)], .010, n=6)


@prop('tote_blue', '찻집 앞의 푸른 수납 상자. 폭 0.70 m, 깊이 0.46 m, 높이 0.42 m. 골이 진 짙은 뚜껑과 비치는 연보라 몸통, 흰 걸쇠 둘. 바닥 가운데가 원점, 앞이 -y')
def _(p, far):
    s = 1 if far else 2; W, D = .325, .205
    p.mat('lid', '#ffffff', .42, tex=paint('#27468f', 4721, 256, streak=.08, dirt=.22, edge=.05, fade=.22)); p.mat('body', '#ffffff', .38, tex=paint('#7a86bd', 4722, 256, streak=.10, dirt=.24, edge=.05, fade=.08)); p.mat('clasp', '#dcdacf', .5); p.mat('gap', '#1c2440', .9); p.mat('label', '#ffffff', .6, tex=sticker(160, 96, 4723, '#8a3b34'))
    ring = lambda k, z, e=6.: oval((0, 0, z), X, Y, W * k, D * k, 16 if far else 40, e)
    p.loft('body', [ring(.90, .0), ring(.915, .010), ring(.985, .300)]); p.loft('body', [ring(1.03, .285), ring(1.03, .312)]); p.loft('gap', [ring(1.0, .300), ring(1.0, .322)])
    # 가장자리가 낮고 가운데가 솟은 뚜껑과 앞뒤로 달리는 골
    up = lambda dx, dy, z: oval((0, 0, z), X, Y, W + dx, D + dy, 16 if far else 40, 7.)
    p.loft('lid', [up(.025, .025, .316), up(.027, .027, .346), up(.018, .018, .356), up(-.012, -.010, .362), up(-.040, -.036, .398), up(-.050, -.046, .403)])
    if far: return
    for y in np.linspace(-.105, .105, 5): p.rbox('lid', -.245, .245, y - .011, y + .011, .398, .4115, r=.005, seg=2)
    for x in np.linspace(-.24, .24, 7):
        if abs(abs(x) - .16) < .03: continue
        with p.at(x, -D * .915, .020, pitch=2.9): p.rbox('body', -.013, .013, -.012, .006, 0, .255, r=.005, seg=1)
    for x in (-1, 1):
        for y in np.linspace(-.12, .12, 4):
            with p.at(x * W * .915, y, .020, roll=x * 4.0): p.rbox('body', -.008, .008, -.011, .011, 0, .255, r=.004, seg=1)
        p.rbox('clasp', x * .17 - .040, x * .17 + .040, -D - .040, -D - .024, .262, .352, r=.006, seg=s); p.rbox('gap', x * .17 - .022, x * .17 + .022, -D - .0412, -D - .038, .285, .300, r=.001, seg=1); p.rbox('clasp', x * .17 - .040, x * .17 + .040, -D - .036, -D + .004, .346, .356, r=.004, seg=1)
        p.rbox('lid', x * (W + .030) - .014, x * (W + .030) + .014, -.065, .065, .318, .336, r=.005, seg=1)
    with p.at(0, -D * .955, .14, pitch=2.9): p.plate('label', 0, -.012, -.02, .13, .075)


@prop('fold_crate', '접이식 운반 상자. 폭 0.67 m, 깊이 0.48 m, 높이 0.23 m 로 포개진다. 골과 살을 넣은 옆판, 손잡이 구멍, 접히는 이음. 색을 주면 상자 전체에 곱한다. 바닥 가운데가 원점, 앞이 -y')
def _(p, far):
    W, D, H = .325, .227, .222
    p.mat('box_paint', '#ffffff', .5, tex=paint('#c9d0d0', 4731, 256, streak=.10, dirt=.26, edge=.10, fade=.12)); p.mat('gap', '#23292c', .95)
    if far: p.box('box_paint', -W, W, -D, D, 0, H - .02); p.box('box_paint', -W - .012, W + .012, -D - .012, D + .012, H - .03, H); p.box('gap', -W + .02, W - .02, -D + .02, D - .02, H, H + .001); return
    p.rbox('box_paint', -W + .012, W - .012, -D + .012, D - .012, 0, .020, r=.004, seg=1); p.box('gap', -W + .016, W - .016, -D + .016, D - .016, .018, .030)
    def side(at, turn, w, n):
        with p.at(*at, yaw=turn):
            p.box('box_paint', -w, w, .004, .014, .012, H - .02)                        # 안판
            p.rbox('box_paint', -w, w, -.004, .012, .006, .034, r=.003, seg=1); p.rbox('box_paint', -w, w, -.002, .010, .098, .112, r=.003, seg=1)
            p.rbox('gap', -w + .03, w - .03, -.0005, .006, .1125, .1155, r=.001, seg=1)       # 접히는 이음
            for x in np.linspace(-w + .012, w - .012, n): p.rbox('box_paint', x - .009, x + .009, -.003, .010, .02, H - .02, r=.003, seg=1)
            p.rbox('box_paint', -.090, .090, -.007, .010, .128, .186, r=.006, seg=2); p.rbox('gap', -.066, .066, -.0082, .0, .141, .173, r=.004, seg=1)
    side((0, -D, 0), 0, W, 9); side((0, D, 0), 180, W, 9); side((W, 0, 0), 90, D, 6); side((-W, 0, 0), -90, D, 6)
    # 위 테는 가운데가 비어 있다
    for y in (-1, 1): p.rbox('box_paint', -W - .012, W + .012, y * D - .014, y * D + .012, H - .030, H + .008, r=.004, seg=1) if y > 0 else p.rbox('box_paint', -W - .012, W + .012, -D - .012, -D + .014, H - .030, H + .008, r=.004, seg=1)
    for x0, x1 in ((-W - .012, -W + .014), (W - .014, W + .012)): p.rbox('box_paint', x0, x1, -D, D, H - .030, H + .008, r=.004, seg=1)


def wires(p, mat, x0, x1, y0, y1, z0, z1, gap, r, floor=True, far=False):
    """네모난 철망 바구니. 위 테는 조금 굵다."""
    rim = lambda z, q: p.path(mat, [(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z), (x0, y0, z)], q, n=4 if far else 6)
    rim(z1, r * 1.9); rim(z0, r * 1.5)
    if far: gap *= 2.5
    for z in np.arange(z0 + gap, z1 - gap * .4, gap): rim(z, r)
    for x in np.linspace(x0, x1, max(2, round((x1 - x0) / gap)) + 1)[1:-1]: p.path(mat, [(x, y0, z1), (x, y0, z0), (x, y1, z0), (x, y1, z1)] if floor else [(x, y0, z1), (x, y0, z0)], r, n=3 if far else 4)
    for y in np.linspace(y0, y1, max(2, round((y1 - y0) / gap)) + 1)[1:-1]: p.path(mat, [(x0, y, z1), (x0, y, z0), (x1, y, z0), (x1, y, z1)], r, n=3 if far else 4)


def ball(p, mat, x, y, z, r, n, tilt=(0, 0)):
    with p.at(x, y, z, pitch=tilt[0], roll=tilt[1]): p.lathe_at(mat, 0, 0, 0, [(max(1e-4, r * math.sin(a)), -r * math.cos(a)) for a in np.linspace(0, math.pi, n // 2 + 1)], n)


def shoe(p, up, x, y, z, far):
    """운동화 한 짝. 코가 앞(-y)이고 길이 0.26 m."""
    n = 8 if far else 18
    with p.at(x, y, z):
        foot = lambda y, w, h, z0=.018: oval((0, y, z0 + h / 2), X, Z, w, h / 2, n, 2.4)
        p.loft('sole', [oval((0, .005, q), X, Y, .043 * k, .130 * k, n, 2.6) for q, k in ((0, .96), (.004, 1.), (.020, 1.), (.024, .97))])
        p.loft(up, [foot(-.121, .014, .022), foot(-.112, .029, .036), foot(-.080, .039, .050), foot(-.035, .039, .066), foot(.005, .036, .088), foot(.035, .034, .092), foot(.080, .034, .088), foot(.112, .029, .092), foot(.124, .016, .084)])
        p.loft('dark', [oval((0, .066, q), X, Y, .023, .048, n, 2.4) for q in (.098, .1115)])
        if not far:
            for i in range(4): k = -.030 + .017 * i; p.rbox('lace', -.022, .022, k - .0035, k + .0035, .0815 + .0048 * i, .0895 + .0052 * i, r=.002, seg=1)


@prop('sale_cart', '운동구점 앞의 특가 수레. 폭 0.58 m, 깊이 0.36 m, 팻말까지 높이 0.98 m. 두 단 철망 바구니에 운동화와 공이 담겼다. 글은 特価. 바닥 가운데가 원점, 앞이 -y')
def _(p, far):
    W, D = .285, .175; n = 5 if far else 10
    p.mat('wire', '#a9adaa', .3, .75); p.mat('rubber', '#1f2122', .7); p.mat('sole', '#e9e7df', .7); p.mat('dark', '#1c1b1b', .9); p.mat('lace', '#efeee8', .8)
    for i, c in enumerate(('#33507f', '#dcdad2', '#a5402f', '#2b2e33')): p.mat(f'up{i}', '#ffffff', .75, tex=paint(c, 4741 + i, 128, streak=.05, dirt=.08, edge=.04))
    for x in (-W, W):
        for y in (-D, D): p.path('wire', [(x, y, .055), (x, y, .66)], .011, n=n); p.lathe_at('rubber', x, y, .0, [(.001, .002), (.020, .006), (.026, .025), (.020, .044), (.001, .050)], 6 if far else 12)
    for x in (-W, W): p.path('wire', [(x, D, .64), (x, D, .97)], .008, n=n)
    wires(p, 'wire', -W, W, -D, D, .20, .33, .042, .0022, far=far); wires(p, 'wire', -W, W, -D, D, .50, .64, .042, .0022, far=far)
    for i in range(4):
        for k in (-1, 1): shoe(p, f'up{i}', -.208 + .139 * i + k * .033, -.012 + .012 * k, .504, far)
    def fuzz(tone, seed):
        im = paint(tone, seed, 128, streak=.03, dirt=.05, edge=.0); from PIL import ImageDraw; d = ImageDraw.Draw(im); q = [(x, 64 + 30 * math.sin(x / 128 * 4 * math.pi)) for x in range(-4, 134, 2)]; d.line(q, fill='#eceade', width=5); return im
    p.mat('ball0', '#ffffff', .95, tex=fuzz('#c9d048', 4746)); p.mat('ball1', '#ffffff', .6, tex=fuzz('#e8e6dc', 4747)); rng = np.random.default_rng(4748)
    for lay, (cols, rows) in enumerate(((7, 4), (6, 3))):
        for i in range(cols):
            for j in range(rows): ball(p, f'ball{int(rng.random() < .3)}', (i - (cols - 1) / 2) * .076 + rng.uniform(-.004, .004), (j - (rows - 1) / 2) * .078, .238 + .056 * lay, .034, 6 if far else 12, (rng.uniform(0, 180), rng.uniform(0, 180)))
    def card(d, k): d.rectangle([0, 0, 440 * k, 200 * k], fill='#e6c63f'); d.rectangle([10 * k, 10 * k, 430 * k, 190 * k], outline='#b7352b', width=6 * k); d.text((220 * k, 98 * k), '特価', font=font(140 * k), fill='#b7352b', anchor='mm')
    p.mat('card', '#ffffff', .7, tex=supersample((440, 200), card, 2)); p.rbox('sole', -.235, .235, D - .016, D - .010, .755, .965, r=.002, seg=1); p.plate('card', 0, D - .0165, .757, .462, .206)


@prop('ball_cage', '공을 담은 철망통. 폭 0.58 m, 깊이 0.44 m, 높이 0.62 m. 농구공·배구공·축구공 아홉 개. 바닥 가운데가 원점')
def _(p, far):
    p.mat('wire', '#a9adaa', .3, .75); R, S = .285, .215; n = 16 if far else 36
    hoop = lambda z, q, k=1.: p.path('wire', [(R * k * math.cos(a), S * k * math.sin(a), z) for a in np.linspace(0, 2 * math.pi, n + 1)], q, n=4 if far else 6, bend=1e-4)
    hoop(.62, .008); hoop(.012, .008, .93)
    for z in (.21, .41): hoop(z, .0035, .93 + .07 * z / .62)
    for a in np.linspace(0, 2 * math.pi, 12 if far else 24, endpoint=False): c, s = math.cos(a), math.sin(a); p.path('wire', [(R * .93 * c, S * .93 * s, .012), (R * c, S * s, .62)], .0030, n=3 if far else 5)
    def skin(base, line, kind, seed):
        from PIL import ImageDraw
        im = paint(base, seed, 256, streak=.04, dirt=.10, edge=.0, fade=.05); d = ImageDraw.Draw(im)
        if kind == 'ring':
            for x in (0, 64, 128, 192, 256): d.line([(x, 0), (x, 256)], fill=line, width=4)
            d.line([(0, 128), (256, 128)], fill=line, width=5)
        elif kind == 'panel':
            for i in range(6):
                for x in (i * 43, i * 43 + 14, i * 43 + 28): d.line([(x, 0), (x + 20, 256)], fill=line, width=2 if x % 43 else 4)
        else:
            for i in range(5):
                for x, y in ((i * 51 + 12, 90), (i * 51 + 38, 166)): d.regular_polygon((x, y, 15), 5, fill=line)
            d.rectangle([0, 0, 256, 20], fill=line); d.rectangle([0, 236, 256, 256], fill=line)
        return im
    for i, q in enumerate((('#b5602c', '#2a201b', 'ring', 4751), ('#e6e4db', '#8d8f8c', 'panel', 4752), ('#e4e3dc', '#26282a', 'spot', 4753), ('#d9b93e', '#2f5488', 'panel', 4754))): p.mat(f'ball{i}', '#ffffff', .6, tex=skin(*q))
    for i, (x, y, z, r, k) in enumerate(((-.130, .02, .135, .118, 0), (.120, -.02, .125, .106, 1), (.0, -.09, .30, .104, 3), (-.03, .09, .325, .108, 2), (.150, .03, .345, .104, 1), (-.150, -.02, .365, .118, 0), (.06, -.06, .500, .108, 2), (-.09, .04, .555, .104, 3), (.120, .07, .540, .118, 0))): ball(p, f'ball{k}', x, y, z, r, 10 if far else 22, (37 * i % 180, 71 * i % 180))


@prop('book_cart', '헌책방 앞의 백 엔 수레. 폭 0.70 m, 깊이 0.34 m, 높이 0.86 m. 나무 상자에 문고본이 두 줄로 꽂혔고 아래 칸에 책 묶음이 있다. 글은 百円. 바닥 가운데가 원점, 앞이 -y')
def _(p, far):
    W, D = .340, .160; rng = np.random.default_rng(4761)
    p.mat('wood', '#ffffff', .8, tex=wood('#8a6440', 4762, 128, 256)); p.mat('leg', '#ffffff', .8, tex=wood('#6a4a30', 4763, 64, 256)); p.mat('page', '#d8cba8', .9); p.mat('twine', '#b9a27a', .9); p.mat('iron', '#33302c', .5, .4)
    tones = ('#d9d1bb', '#7c3a2c', '#31506b', '#3e5a43', '#c4a14b', '#2f2d2c', '#a89c82', '#8a4a52')
    for i, c in enumerate(tones): p.mat(f'cover{i}', '#ffffff', .7, tex=paint(c, 4764 + i, 64, streak=.05, dirt=.12, edge=.10))
    for x in (-W + .02, W - .02):
        for y in (-D + .02, D - .02): p.rbox('leg', x - .017, x + .017, y - .017, y + .017, 0, .53, r=.003, seg=1)
        p.rbox('leg', x - .010, x + .010, -D + .03, D - .03, .165, .195, r=.002, seg=1)
    p.rbox('wood', -W + .01, W - .01, -D + .01, D - .01, .195, .212, r=.002, seg=1); p.rbox('wood', -W, W, -D, D, .520, .538, r=.002, seg=1)
    p.rbox('wood', -W, W, -D - .006, -D + .010, .515, .665, r=.003, seg=1); p.rbox('wood', -W, W, D - .010, D + .006, .515, .715, r=.003, seg=1)
    for x in (-1, 1): a, b = sorted((x * W, x * (W - .014))); p.rbox('wood', a, b, -D, D, .515, .700, r=.003, seg=1)
    # 책 한 권: 앞(-y)이 책등이다. 표지 세 면 사이에 책장이 조금 들어가 보인다
    def book(x, y, z, t, h, d, tone):
        if far: p.box(tone, x, x + t, y, y + d, z, z + h); return
        p.box(tone, x, x + .0018, y, y + d, z, z + h); p.box(tone, x + t - .0018, x + t, y, y + d, z, z + h); p.rbox(tone, x, x + t, y - .002, y + .003, z, z + h, r=.0015, seg=1); p.box('page', x + .0018, x + t - .0018, y + .003, y + d - .003, z + .002, z + h - .004)
        if t > .013: p.box('page', x + t * .22, x + t * .78, y - .0026, y - .0018, z + h * .52, z + h * .86)
    for y in (-.138, .012):
        x = -W + .020
        while x < W - .045:
            t = rng.uniform(.010, .024); h = rng.choice((.150, .150, .176, .190)) + rng.uniform(-.003, .003) + (.015 if y > 0 else 0); lean = 0 if rng.random() < .93 else 7
            with p.at(x, y + rng.uniform(-.004, .006), .538, roll=lean): book(0, 0, 0, t, h, .112, f'cover{int(rng.choice((0, 0, 1, 2, 3, 4, 5, 6, 6, 7)))}')
            x += t + (.0012 if not lean else .022)
    # 아래 칸: 끈으로 묶은 전집 두 묶음과 눕힌 화집
    for x0, m in ((-.29, 7), (-.02, 6)):
        c = f'cover{int(rng.integers(8))}'
        for i in range(m): book(x0 + .031 * i, -.11, .212, .030, .205, .15, c)
        p.path('twine', [(x0 - .003, -.115, .30), (x0 + .031 * m + .002, -.115, .30), (x0 + .031 * m + .002, .043, .30), (x0 - .003, .043, .30), (x0 - .003, -.115, .30)], .0022, n=4); p.path('twine', [(x0 + .015 * m, -.115, .213), (x0 + .015 * m, -.115, .419), (x0 + .015 * m, .043, .419)], .0022, n=4)
    for i in range(4):
        with p.at(.245 + rng.uniform(-.008, .008), -.03, .212 + .022 * i, yaw=rng.uniform(-6, 6)): p.box(f'cover{(3, 0, 1, 2)[i]}', -.062, .062, -.095, .095, 0, .0025); p.box('page', -.058, .060, -.092, .092, .0025, .0175); p.box(f'cover{(3, 0, 1, 2)[i]}', -.062, .062, -.095, .095, .0175, .020)
    def tag(d, k): d.rectangle([0, 0, 260 * k, 130 * k], fill='#ece3c8'); d.rectangle([7 * k, 7 * k, 253 * k, 123 * k], outline='#8a2f28', width=4 * k); d.text((130 * k, 63 * k), '百円', font=font(88 * k), fill='#8a2f28', anchor='mm')
    p.mat('tag', '#ffffff', .8, tex=supersample((260, 130), tag, 2)); p.plate('tag', 0, -D - .0072, .528, .240, .120)
    for x in (-.112, .112): p.box('iron', x - .003, x + .003, -D - .0085, -D - .007, .634, .640)
