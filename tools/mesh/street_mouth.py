"""상점가 서쪽 입구(N297)의 물건: 깃발 셋, 표 파는 기계, 파란 아치 안내판, 붉은 송수구, 라멘집 앞 그림판, 간판 조명.

모양과 비례는 N295·N297 거리 사진에서 읽었다. 글과 그림은 새로 그렸고 실제 상호와 연락처는 넣지 않는다.
"""
import math
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from street_lib import noise, oval, paint, prop, sticker, supersample
from street_signs import clamp, panel, post, rounded, sign_mats, wear

FONTS = Path(__file__).resolve().parents[2] / 'game/assets/fonts'


def face(px, serif=False):
    return ImageFont.truetype(str(FONTS / ('ShipporiMincho-Regular-JIS.ttf' if serif else 'PretendardJP-Medium.otf')), max(1, int(px)))


def word(d, k, text, x, y, px, fill, bold=0., serif=False, wide=None, anchor='mm'):
    """가운데에 쓴 글자. bold 는 획에 더하는 두께, wide 는 넘지 않을 폭."""
    f = face(px * k, serif)
    if wide and f.getlength(text) > wide * k: f = face(px * k * wide * k / f.getlength(text), serif)
    d.text((x * k, y * k), text, font=f, fill=fill, anchor=anchor, stroke_width=round(bold * k), stroke_fill=fill)


def column(d, k, text, x, y, px, fill, bold=0., step=1.06, serif=False):
    """세로쓰기. 긴소리표는 세워 쓴다."""
    for i, ch in enumerate(text):
        cy = y + i * px * step
        if ch in 'ー〜': d.rounded_rectangle([(x - px * .055) * k, (cy - px * .36) * k, (x + px * .055) * k, (cy + px * .36) * k], px * .05 * k, fill=fill)
        elif ch in '。、': word(d, k, ch, x + px * .62, cy - px * .62, px, fill, bold, serif)
        else: word(d, k, ch, x, cy, px, fill, bold, serif)


# ---------------------------------------------------------------- 깃발

def cloth(p, mat, w, h, bend, nx, nz):
    """왼쪽 위가 (0, 0)인 천. bend(u, v) 는 (옆, 앞, 위)로 옮긴 거리이고 v 는 아래로 간다."""
    V, UV, F = [], [], []
    for j in range(nz + 1):
        for i in range(nx + 1):
            u, v = i / nx, j / nz; dx, dy, dz = bend(u, v)
            V.append((u * w + dx, dy, -v * h + dz)); UV.append((u, v))
    for j in range(nz):
        for i in range(nx):
            a = j * (nx + 1) + i; b = a + nx + 1; F += [a, b, b + 1, a, b + 1, a + 1]
    p.add(mat, V, F, UV, smooth=True)


def folds(seed, sway, curl):
    """장대에 묶인 쪽은 팽팽하고 바깥 아래로 갈수록 물결치는 천."""
    r = np.random.default_rng(seed).uniform(0, 6.28, 4)
    def bend(u, v):
        loose = u ** 1.2 * (.25 + .75 * v)
        y = -sway * loose * (.55 * math.sin(7.5 * u + 2.1 * v + r[0]) + .30 * math.sin(14 * u - 3.2 * v + r[1]) + .5 * math.sin(2.6 * v + r[2]))
        y += .006 * math.sin(30 * v + r[3]) * (1 - u) ** 2                    # 묶은 자리 사이의 주름
        y -= curl * max(0., v - .72) ** 2 * 9 * u ** 2
        return (-.035 * loose * (1 + .5 * math.sin(3 * v + r[1])), y, .055 * curl * 9 * max(0., v - .80) ** 2 * u - .012 * math.sin(math.pi * u) * (1 - v))
    return bend


def weave(im, seed, sun=.10, dirt=.16):
    """폴리에스터 천: 가는 올, 접었던 자국, 아래쪽 흙먼지."""
    a = np.asarray(wear(im, seed, sun, dirt), float); h, w = a.shape[:2]; rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:h, 0:w]
    a *= (1 + .022 * np.sin(x * 2.1) * np.sin(y * 2.1) + (rng.random((h, w)) - .5) * .03)[..., None]
    crease = np.zeros((h, w))
    for q in (.25, .5, .75): crease += np.exp(-((y / h - q) * 380) ** 2) * .07
    a *= (1 - crease * noise(w, h, 40, rng))[..., None]
    low = np.clip((y / h - .80) / .20, 0, 1) ** 2 * noise(w, h, 30, rng) * .28
    return Image.fromarray((a * (1 - low[..., None]) + np.array([112, 101, 86]) * low[..., None]).clip(0, 255).astype(np.uint8))


def flag_pole(p, far, h, cw, top, ties, arm=.04):
    """휘지 않는 장대와 가로대, 천을 묶은 흰 고리. 천은 x=.03 부터 오른쪽으로 걸린다."""
    n = 8 if far else 14
    p.mat('pole', '#e4e3dc', .35); p.mat('black', '#1d1e20', .55); p.mat('tab', '#e9e8e2', .7)
    p.seg('black', (0, 0, .10), (0, 0, h * .52), .0125, n=n); p.seg('pole', (0, 0, h * .50), (0, 0, h), .0100, n=n)
    if not far:
        p.seg('pole', (0, 0, h * .50), (0, 0, h * .50 + .035), .0145, n=n)       # 늘였다 줄이는 이음
        p.lathe_at('pole', 0, 0, h - .004, [(.0115, 0), (.0125, .012), (.006, .022), (.0005, .024)], n)
    p.seg('pole', (-arm, 0, top + .035), (cw + .055, 0, top + .035 + .012), .0062, n=n)
    if not far:
        p.rbox('black', -.017, .017, -.017, .017, top + .012, top + .058, r=.005, seg=1)
    for z in ties:
        if far: p.box('tab', -.014, .040, -.004, .004, z - .017, z + .017); continue
        with p.at(0, 0, z): p.lathe('tab', [(.0150, -.017), (.0156, -.017), (.0156, .017), (.0150, .017)], n=n, cap0=False, cap1=False)
        p.box('tab', .010, .048, -.0032, .0032, z - .017, z + .017)
    for x in (.06, cw * .5 + .03, cw):
        p.box('tab', x - .017, x + .017, -.0085, .0085, top - .018, top + .048)


def pour_base(p, far, seed):
    """위가 좁은 콘크리트 받침. 가운데에 쇠 대롱이 꽂혀 있다."""
    p.mat('base_paint', '#ffffff', .95, tex=paint('#b9b5a9', seed, 256, streak=.25, dirt=.75, edge=.12, fade=.16))
    p.mat('steel', '#7f8382', .45, .55)
    X, Y = (1, 0, 0), (0, 1, 0); n = 16 if far else 32
    ring = lambda s, z: oval((0, 0, z), X, Y, s, s, n, 9)
    p.loft('base_paint', [ring(.128, 0), ring(.134, .012), ring(.130, .05), ring(.084, .262), ring(.076, .272), ring(.05, .274)])
    p.lathe('steel', [(.0215, .26), (.0215, .385), (.0165, .385), (.0165, .30)], n=8 if far else 18, cap0=False, cap1=False)
    if not far:
        p.seg('steel', (.02, 0, .352), (.050, 0, .352), .005, n=8); p.seg('steel', (.050, -.014, .352), (.050, .014, .352), .0035, n=6)


@prop('flag_bag', '짐 보관 깃발(분홍). 높이 2.5 m, 콘크리트 받침. 천은 +X로 걸린다')
def _(p, far):
    def art(d, k):
        for i in range(90):
            t = i / 90; c = tuple(int(a + (b - a) * abs(2 * t - .8) ** .8) for a, b in zip((226, 186, 226), (238, 200, 214)))
            d.rectangle([0, 1536 * t * k, 512 * k, 1536 * (t + .02) * k], fill=c)
        d.rounded_rectangle([170 * k, 70 * k, 342 * k, 190 * k], 22 * k, outline='#f1dcea', width=20 * k)
        d.rounded_rectangle([36 * k, 158 * k, 476 * k, 700 * k], 26 * k, fill='#ece6ee')
        word(d, k, '荷物', 256, 290, 176, '#bf2532', 5); word(d, k, '預かり所', 256, 450, 112, '#bf2532', 4, wide=400); word(d, k, 'サービス', 256, 588, 104, '#bf2532', 4, wide=400)
        for x in (70, 442): d.ellipse([(x - 13) * k, 715 * k, (x + 13) * k, 741 * k], fill='#f0e2ec')
        c = '#cf1d5c'; d.rounded_rectangle([146 * k, 772 * k, 366 * k, 920 * k], 24 * k, outline=c, width=24 * k)
        d.rounded_rectangle([34 * k, 868 * k, 478 * k, 1424 * k], 34 * k, fill=c)
        for x in (92, 420): d.ellipse([(x - 29) * k, 1420 * k, (x + 29) * k, 1478 * k], fill=c)
        for i, t in enumerate(('Baggage', 'Storage', 'Service')): word(d, k, t, 256, 985 + i * 152, 108, '#f3e4ec', 4, wide=390)
    flag_pole(p, far, 2.53, .60, 2.44, (2.30, 1.98, 1.62, 1.26, .92, .69), .16); pour_base(p, far, 131)
    p.mat('cloth', '#ffffff', .72, tex=weave(supersample((512, 1536), art, 2), 131, .07, .10), double=True)
    with p.at(.03, 0, 2.45): cloth(p, 'cloth', .60, 1.80, folds(4, .095, .06), 5 if far else 26, 10 if far else 64)


def blossom(d, k, x, y, r, fill, turn=0.):
    """다섯 잎 꽃. 둥근 잎 끝이 조금 갈라진다."""
    for i in range(5):
        a = turn + i * math.tau / 5; q = [(x * k, y * k)]
        for t in np.linspace(-1, 1, 13): m = .62 + .38 * math.cos(t * 1.15) - (.16 if abs(t) < .1 else 0); q.append(((x + r * m * math.sin(a + t * .55)) * k, (y - r * m * math.cos(a + t * .55)) * k))
        d.polygon(q, fill=fill)
    d.ellipse([(x - r * .13) * k, (y - r * .13) * k, (x + r * .13) * k, (y + r * .13) * k], fill='#bd2027')


@prop('flag_money', '환전 깃발(빨강). 받침 없이 기둥에 기대 묶는다. 위로 갈수록 +X로 13도 기운다')
def _(p, far):
    def art(d, k):
        d.rectangle([0, 0, 512 * k, 1536 * k], fill='#bd2027'); rng = np.random.default_rng(3); ink = '#eee2da'
        for y0, up in ((62, 1), (1474, -1)):
            for i in range(13):
                x = 20 + i * 41; r = rng.uniform(26, 50); blossom(d, k, x, y0 + up * rng.uniform(-26, 40), r, ink if i % 3 else '#e3a9a4', rng.uniform(0, 1))
        word(d, k, 'EXCHANGE', 256, 232, 98, ink, 0, wide=430)
        for i, ch in enumerate('外貨両替'): word(d, k, ch, 256, 430 + i * 258, 236, ink, 7)
    p.mat('cloth', '#ffffff', .72, tex=weave(supersample((512, 1536), art, 2), 137, .06, .12), double=True); p.mat('rope', '#c9c3b2', .9)
    with p.at(roll=13):
        flag_pole(p, far, 2.42, .62, 2.34, (2.20, 1.88, 1.52, 1.16, .82, .62))
        with p.at(.03, 0, 2.35): cloth(p, 'cloth', .62, 1.78, folds(11, .085, .04), 5 if far else 24, 10 if far else 64)
        if not far:
            for z in (.98, 1.04, 1.72): p.ring('rope', (0, .02, z), .036, .0035, axis='z', n=18, m=5)


@prop('flag_tape', '테이프 복사 깃발(남색·노랑). 높이 2.1 m, 콘크리트 받침. 글은 지어냈다')
def _(p, far):
    def art(d, k):
        d.rectangle([0, 0, 512 * k, 1280 * k], fill='#2b3672'); d.rectangle([0, 262 * k, 296 * k, 1280 * k], fill='#dfcf3c')
        # 카세트 그림
        d.rounded_rectangle([60 * k, 46 * k, 452 * k, 236 * k], 20 * k, fill='#dcdce4'); d.rounded_rectangle([92 * k, 74 * k, 420 * k, 176 * k], 12 * k, fill='#6b74ad')
        for x in (180, 332): d.ellipse([(x - 34) * k, 90 * k, (x + 34) * k, 158 * k], fill='#dcdce4'); d.ellipse([(x - 13) * k, 111 * k, (x + 13) * k, 137 * k], fill='#2b3672')
        d.rectangle([218 * k, 108 * k, 294 * k, 142 * k], fill='#2b3672'); d.polygon([(150 * k, 236 * k), (172 * k, 192 * k), (340 * k, 192 * k), (362 * k, 236 * k)], fill='#a9aec9')
        column(d, k, 'ダビング承ります', 148, 338, 116, '#20284f', 4, 1.03)
        column(d, k, '思い出のテープ', 404, 352, 92, '#ecebf0', 2, 1.10); word(d, k, '録音・映像', 404, 1120, 44, '#e6d84c', 1, wide=180); word(d, k, '一本から', 404, 1190, 44, '#e6d84c', 1, wide=180)
    flag_pole(p, far, 2.10, .50, 2.02, (1.90, 1.62, 1.34, 1.06, .86)); pour_base(p, far, 141)
    p.mat('cloth', '#ffffff', .72, tex=weave(supersample((512, 1280), art, 2), 141, .12, .20), double=True)
    with p.at(.03, 0, 2.03): cloth(p, 'cloth', .50, 1.28, folds(23, .095, .03), 5 if far else 22, 8 if far else 46)


@prop('base_white', '깃발을 꽂는 흰 물통 받침. 폭 0.44 m')
def _(p, far):
    p.mat('tank_paint', '#ffffff', .6, tex=paint('#d5d4cc', 145, 256, streak=.1, dirt=.7, edge=.06)); p.mat('cap', '#55585a', .6); X, Y = (1, 0, 0), (0, 1, 0); n = 20 if far else 44
    p.loft('tank_paint', [oval((0, 0, z), X, Y, r, r, n, e) for z, r, e in ((0, .205, 5), (.012, .218, 5), (.075, .218, 5), (.100, .200, 5), (.112, .150, 4), (.120, .085, 2.4), (.170, .055, 2), (.185, .046, 2))])
    p.lathe('tank_paint', [(.030, .18), (.030, .250), (.020, .252), (.020, .20)], n=n // 2, cap0=False, cap1=False)
    with p.at(.145, .100, .105): p.lathe('cap', [(.026, 0), (.026, .014), (.020, .018)], n=n // 2)
    if not far:
        for a in range(4):
            with p.at(yaw=45 + a * 90): p.rbox('tank_paint', .085, .200, -.010, .010, .098, .116, r=.006, seg=1)


# ---------------------------------------------------------------- 표 파는 기계

@prop('ticket_machine', '짐 보관 표 파는 기계. 폭 0.76 m, 앞면은 뒤에서 0.60 m, 높이 1.80 m. 화면이 은은하게 빛난다')
def _(p, far):
    W, D, H = .76, .60, 1.80; f = -D; s = 1 if far else 3
    p.mat('shell_paint', '#ffffff', .46, tex=paint('#d2cdbd', 151, 512, streak=.26, rust=.06, dirt=.42, edge=.05, fade=.06)); p.mat('door_paint', '#ffffff', .42, tex=paint('#d8d3c4', 152, 512, streak=.20, dirt=.45, edge=.03, fade=.05))
    p.mat('dark', '#191b1c', .6); p.mat('steel', '#969a99', .32, .6); p.mat('trim', '#6b6d6b', .45, .3); p.mat('black', '#202326', .35)
    # 몸통, 앞문, 받침
    p.rbox('shell_paint', -W / 2, W / 2, f + .055, 0, .07, H, r=.012, seg=s); p.rbox('door_paint', -W / 2 + .004, W / 2 - .004, f, f + .048, .215, H - .012, r=.016, seg=s); p.box('dark', -W / 2 + .010, W / 2 - .010, f + .046, f + .058, .09, H - .02)
    p.rbox('shell_paint', -W / 2 + .004, W / 2 - .004, f + .012, f + .06, .075, .205, r=.008, seg=1 if far else 2)
    for x in (-.31, .31):
        for y in (f + .10, -.08): p.cyl('steel', x, y, 0, .072, .020, n=8 if far else 14)
    q = f - .0015
    # 위쪽 등판
    def head(d, k):
        d.rectangle([0, 0, 640 * k, 150 * k], fill='#dfe6f2'); d.rectangle([0, 0, 640 * k, 10 * k], fill='#3c55a8'); d.rectangle([0, 140 * k, 640 * k, 150 * k], fill='#3c55a8'); word(d, k, '荷物預かりチケット', 320, 74, 78, '#27409a', 3, wide=590)
    p.mat('head', '#ffffff', .35, tex=supersample((640, 150), head), emit='#8a8f9c', emit_tex=True); p.rbox('trim', -.352, .158, f - .010, f + .01, 1.625, 1.752, r=.006, seg=1); p.face('head', (-.343, f - .0115, 1.634), (1, 0, 0), (0, 0, 1), .492, .109, fit=True)
    # 화면
    def screen(d, k):
        d.rectangle([0, 0, 512 * k, 400 * k], fill='#e9eef5'); d.rectangle([0, 0, 512 * k, 58 * k], fill='#3557a6'); word(d, k, 'お荷物の大きさを選んでください', 256, 29, 30, '#f4f6fa', wide=480)
        for i, (a, b, c) in enumerate((('小', '三百円', '#cfe6d6'), ('中', '五百円', '#f2e3b4'), ('大', '七百円', '#f0c9c6'), ('終日', '八百円', '#d5d3ec'))):
            x, y = 22 + i % 2 * 240, 76 + i // 2 * 134; d.rounded_rectangle([x * k, y * k, (x + 226) * k, (y + 122) * k], 12 * k, fill=c, outline='#8d95a3', width=2 * k); word(d, k, a, x + 62, y + 61, 54 if len(a) == 1 else 40, '#2c3442', 2); word(d, k, b, x + 156, y + 61, 34, '#2c3442', 1)
        d.rounded_rectangle([22 * k, 346 * k, 244 * k, 390 * k], 8 * k, fill='#b9c0cc'); word(d, k, 'English', 133, 368, 26, '#2c3442'); d.rounded_rectangle([262 * k, 346 * k, 488 * k, 390 * k], 8 * k, fill='#b9c0cc'); word(d, k, 'とりけし', 375, 368, 26, '#2c3442')
    p.rbox('black', -.310, .090, f - .016, f + .006, 1.215, 1.555, r=.012, seg=s)
    p.mat('screen', '#ffffff', .12, tex=supersample((512, 400), screen), emit='#c9ced6', emit_tex=True); p.face('screen', (-.286, f - .0175, 1.244), (1, 0, 0), (0, 0, 1), .352, .282, fit=True)
    # 화면 아래 안내: 검은 표 둘과 하늘색 종이
    def rows(d, k):
        d.rectangle([0, 0, 420 * k, 250 * k], fill='#1e2422')
        for i, (a, b) in enumerate((('受付', '午前九時〜午後六時'), ('お渡し', '午後七時まで'), ('お休み', '水曜日'))): word(d, k, a, 16, 46 + i * 80, 40, '#d9c65b', 1, anchor='lm'); word(d, k, b, 150, 46 + i * 80, 36, '#e6e5dc', wide=260, anchor='lm')
    p.mat('rows', '#ffffff', .4, tex=wear(supersample((420, 250), rows), 153, .04, .1)); p.plate('rows', -.205, f - .003, 1.030, .235, .150, t=.004, back_mat='dark')
    def note(d, k):
        d.rectangle([0, 0, 420 * k, 300 * k], fill='#bcd6d4')
        for i, t in enumerate(('お預けの前に', 'なまもの・割れ物は', 'お預かりできません', '半券はお荷物と', '引きかえです')): word(d, k, t, 210, 44 + i * 54, 36 if i else 40, '#2e4348', 1 if i == 0 else 0, wide=380)
    p.mat('note', '#ffffff', .8, tex=wear(supersample((420, 300), note), 154, .10, .15)); p.mat('tape', '#cfc9b4', .5, alpha=.7)
    with p.at(.000, 0, .955, roll=-2): p.face('note', (-.075, f - .0025, 0), (1, 0, 0), (0, 0, 1), .205, .150, fit=True)
    if not far:
        for x, z in ((-.070, 1.098), (.122, 1.094)): p.face('tape', (x - .02, f - .0035, z), (1, 0, 0), (0, 0, 1), .045, .016, fit=True)
    # 오른쪽 조작부: 지폐, 동전, 단추, 거스름
    p.rbox('black', .205, .330, f - .012, f + .004, 1.500, 1.665, r=.006, seg=s); p.rbox('steel', .218, .317, f - .024, f - .010, 1.548, 1.590, r=.004, seg=1); p.box('dark', .226, .309, f - .0255, f - .022, 1.564, 1.572)
    p.mat('lit', '#6fd08a', .3, emit='#3f9a58'); p.box('lit', .232, .240, f - .0135, f - .011, 1.632, 1.640); p.mat('amber', '#e0a040', .3, emit='#8a5a14'); p.box('amber', .250, .258, f - .0135, f - .011, 1.632, 1.640)
    def coins(d, k):
        d.rectangle([0, 0, 200 * k, 90 * k], fill='#254238'); word(d, k, '硬貨・千円札', 100, 28, 28, '#e4e8dc', wide=180); word(d, k, 'のみ使えます', 100, 62, 26, '#e4e8dc', wide=180)
    p.mat('coins', '#ffffff', .45, tex=supersample((200, 90), coins)); p.plate('coins', .2675, q, 1.425, .125, .056)
    p.rbox('trim', .205, .330, f - .010, f + .004, 1.255, 1.395, r=.006, seg=s); p.rbox('steel', .220, .315, f - .018, f - .008, 1.330, 1.378, r=.004, seg=1); p.box('dark', .264, .270, f - .0195, f - .016, 1.337, 1.371); p.mat('led', '#0d1210', .3); p.box('led', .222, .313, f - .0125, f - .009, 1.274, 1.306)
    p.mat('digit', '#e06a4a', .4, emit='#a83a1c'); [p.box('digit', .298 - i * .020 - .012, .298 - i * .020, f - .0135, f - .012, 1.281, 1.299) for i in range(1)]
    for x in (.232, .303):
        with p.at(x, f - .001, 1.205, pitch=90): p.lathe('steel', [(.021, 0), (.021, .006), (.016, .009)], n=12 if far else 24); p.lathe('dark', [(.012, .0092), (.012, .013), (.009, .015)], n=12 if far else 20)
    p.rbox('black', .205, .258, f - .010, f + .002, 1.110, 1.165, r=.004, seg=1); p.rbox('black', .277, .330, f - .010, f + .002, 1.110, 1.165, r=.004, seg=1); p.box('steel', .213, .250, f - .0115, f - .009, 1.122, 1.150); p.box('steel', .285, .322, f - .0115, f - .009, 1.122, 1.150)
    p.rbox('black', .222, .318, f - .010, f + .002, .620, .775, r=.006, seg=1); p.rbox('steel', .236, .304, f - .016, f - .008, .690, .755, r=.004, seg=1); p.box('dark', .240, .300, f - .0165, f - .009, .640, .676)
    # 표가 나오는 곳: 안이 깊고 투명한 덮개가 걸린다.
    p.rbox('steel', -.325, .135, f - .012, f + .004, .420, .680, r=.012, seg=s); p.box('dark', -.300, .110, f - .0135, f - .010, .445, .655)
    p.mat('flap', '#5a6263', .12, .1); p.mat('slip', '#d9d4c2', .8)
    with p.at(0, f - .016, .652, pitch=-8): p.rbox('flap', -.296, .106, -.004, .004, -.185, 0, r=.003, seg=1); p.rbox('steel', -.140, -.050, -.012, -.003, -.165, -.138, r=.004, seg=1)
    def red(d, k): d.rectangle([0, 0, 420 * k, 70 * k], fill='#d8d3c4'); word(d, k, '半券をお取りください', 210, 35, 44, '#b32a34', 2, wide=400)
    p.mat('red', '#ffffff', .45, tex=supersample((420, 70), red)); p.plate('red', -.095, q, .715, .36, .060)
    p.mat('tag', '#ffffff', .5, tex=wear(sticker(128, 160, 155), 155, .1, .2)); p.plate('tag', -.300, q, .245, .075, .095)
    # 자물쇠, 경첩, 옆에 단 회색 신호 상자, 통풍구, 나사
    with p.at(.345, f, .960, pitch=90): p.lathe('steel', [(.016, 0), (.016, .010), (.011, .014)], n=10 if far else 20)
    p.rbox('trim', W / 2 - .004, W / 2 + .075, f + .030, f + .110, 1.470, 1.520, r=.006, seg=1 if far else 2)
    p.path('dark', [(W / 2 + .035, f + .075, 1.472), (W / 2 + .035, f + .085, 1.30), (W / 2 + .010, f + .16, 1.10), (W / 2 + .010, f + .30, .30), (W / 2 + .06, -.06, .02)], .006, n=5 if far else 8, bend=.08)
    if far: return
    for z in (.42, 1.02, 1.60): p.seg('steel', (-W / 2 - .003, f + .050, z - .035), (-W / 2 - .003, f + .050, z + .035), .006, n=8)
    for j in range(8):
        for x in (-W / 2 - .0015, W / 2): p.box('dark', x, x + .0015, -.40, -.16, .22 + j * .030, .233 + j * .030)
    for x, z in ((-.355, .24), (.355, .24), (-.355, 1.765), (.355, 1.765), (-.35, .10), (.35, .10)):
        with p.at(x, f + (.012 if z < .15 else 0), z, pitch=90): p.lathe('steel', [(.0065, 0), (.0065, .002), (.003, .0036)], n=10, cap0=False)
    for i in range(7): p.box('dark', -.18 + i * .055, -.145 + i * .055, f + .0105, f + .0125, .125, .150)


# ---------------------------------------------------------------- 파란 아치 안내판

def bent(im, text, cx, cy, R, px, fill, k, spread):
    """원호를 따라 도는 글자. 위 가운데에서 좌우로 고르게 편다."""
    n = len(text)
    for i, ch in enumerate(text):
        a = (i - (n - 1) / 2) * spread / max(1, n - 1); s = int(px * k * 1.6); t = Image.new('RGBA', (s, s), (0, 0, 0, 0))
        ImageDraw.Draw(t).text((s / 2, s / 2), ch, font=face(px * k), fill=fill, anchor='mm', stroke_width=k, stroke_fill=fill); t = t.rotate(-math.degrees(a), resample=Image.BICUBIC)
        im.paste(t, (int((cx + R * math.sin(a)) * k - s / 2), int((cy - R * math.cos(a)) * k - s / 2)), t)


def arch_art(size=640):
    k = 2; w = h = size; im = Image.new('RGB', (w * k, h * k), '#dfddd2'); d = ImageDraw.Draw(im); c = w / 2
    bent(im, '午前11時〜午後8時', c, c + 8, 238, 54, '#33373c', k, 2.15)
    ink = '#b4383a'
    def man(x, y, s):
        d.ellipse([(x - .11 * s) * k, (y - .50 * s) * k, (x + .11 * s) * k, (y - .28 * s) * k], fill=ink); d.rounded_rectangle([(x - .14 * s) * k, (y - .25 * s) * k, (x + .14 * s) * k, (y + .12 * s) * k], .06 * s * k, fill=ink)
        for q in (-1, 1): d.line([(x * k, (y + .05 * s) * k), ((x + q * .17 * s) * k, (y + .50 * s) * k)], fill=ink, width=int(.11 * s * k)); d.line([((x + q * .10 * s) * k, (y - .20 * s) * k), ((x + q * .27 * s) * k, (y + .08 * s) * k)], fill=ink, width=int(.08 * s * k))
    man(196, 268, 104); man(256, 282, 72)
    # 자동차 앞모습과 가로지른 줄
    x, y = 408, 272; d.rounded_rectangle([(x - 58) * k, (y - 10) * k, (x + 58) * k, (y + 34) * k], 10 * k, fill=ink); d.polygon([((x - 44) * k, (y - 8) * k), ((x - 30) * k, (y - 46) * k), ((x + 30) * k, (y - 46) * k), ((x + 44) * k, (y - 8) * k)], fill=ink); d.polygon([((x - 32) * k, (y - 12) * k), ((x - 23) * k, (y - 38) * k), ((x + 23) * k, (y - 38) * k), ((x + 32) * k, (y - 12) * k)], fill='#dfddd2')
    for q in (-1, 1): d.ellipse([(x + q * 40 - 9) * k, (y + 3) * k, (x + q * 40 + 9) * k, (y + 21) * k], fill='#dfddd2'); d.rectangle([(x + q * 40 - 12) * k, (y + 32) * k, (x + q * 40 + 12) * k, (y + 46) * k], fill=ink)
    d.line([((x - 70) * k, (y + 54) * k), ((x + 70) * k, (y - 60) * k)], fill='#dfddd2', width=20 * k); d.line([((x - 70) * k, (y + 54) * k), ((x + 70) * k, (y - 60) * k)], fill=ink, width=9 * k)
    word(d, k, '歩行者専用道路', c, 392, 84, '#b4282c', 3, wide=560); d.rectangle([22 * k, 452 * k, (w - 22) * k, 530 * k], fill='#b4282c'); word(d, k, '自転車は降りて通りましょう', c, 491, 46, '#ece7dc', 1, wide=560)
    word(d, k, '汐見本通り', c, 578, 46, '#33373c', 1)
    return wear(im.resize((w, h), Image.LANCZOS), 161, .10, .30, .06)


@prop('arch_sign', '보행자 도로를 알리는 파란 아치 안내판. 폭 0.80 m, 높이 0.98 m, 앞뒤에 글이 있다')
def _(p, far):
    R, H = .375, .60; n = 10 if far else 20; m = 12 if far else 36; r = .024
    p.mat('tube_paint', '#ffffff', .42, tex=paint('#2f62ad', 162, 256, streak=.18, rust=.20, dirt=.35, edge=.0, fade=.10)); p.mat('rubber', '#1f2021', .85); p.mat('bolt', '#9a9d9c', .4, .6); p.mat('sheet', '#ffffff', .45, tex=arch_art()); p.mat('edge', '#b9b8b0', .5, .3)
    arc = [(-R * math.cos(t), 0, H + R * .95 * math.sin(t)) for t in np.linspace(0, math.pi, m + 1)]
    p.path('tube_paint', [(-R, 0, .03)] + arc + [(R, 0, .03)], r, n=n, bend=.004, steps=2)
    q = R - r * .55; low = .345
    pts = [(-q, low), (q, low)] + [(q * math.cos(t), H + q * .95 * math.sin(t)) for t in np.linspace(0, math.pi, m + 1)]
    panel(p, far, pts, -.004, .008, 'sheet', 'edge')
    with p.at(yaw=180): panel(p, far, pts, -.0055, .001, 'sheet', 'edge')
    for s in (-1, 1):
        p.seg('tube_paint', (s * R, -.35, .030), (s * R, .35, .030), r, n=n)
        for e in (-1, 1):
            with p.at(s * R, e * .35, .030, pitch=-90 * e): p.lathe('rubber', [(r + .0045, -.035), (r + .0045, .010), (r - .003, .016)], n=n, cap0=False)
            p.box('rubber', s * R - .016, s * R + .016, e * .325 - .020, e * .325 + .020, 0, .012)
        if far: continue
        with p.at(s * R, 0, 0): p.lathe('tube_paint', [(r + .008, .045), (r + .010, .050), (r + .001, .064)], n=n, cap0=False, cap1=False)   # 용접 자국
        for z in (.42, .60):
            p.box('bolt', s * (R - .036) - .014, s * (R - .036) + .014, -.0085, .0085, z - .012, z + .012)
            for e in (-1, 1):
                with p.at(s * (R - .036), e * .0085, z, pitch=-90 * e): p.lathe('bolt', [(.0085, 0), (.0085, .005), (.0045, .007)], n=6, cap0=False)


@prop('mouth_box_mark', '바닥에 흰 칠로 두른 매설함 자리. 0.52×0.46 m, 닳아서 군데군데 지워졌다. 바닥에 눕혀 쓴다', far=False)
def _(p, far):
    w, h = 832, 736; rng = np.random.default_rng(171)
    im = Image.new('L', (w * 2, h * 2), 0); d = ImageDraw.Draw(im); a = 40
    # 안쪽 귀퉁이는 롤러가 돌아가 둥글게 메워졌다.
    d.polygon([(a, a), (2 * w - a - 60, a + 26), (2 * w - a, 2 * h - a - 30), (a + 34, 2 * h - a)], fill=255)
    d.rounded_rectangle([a + 104, a + 110, 2 * w - a - 112, 2 * h - a - 120], 190, fill=0)
    d.polygon([(w - 118, h - 96), (w + 104, h - 88), (w + 112, h + 92), (w - 108, h + 84)], fill=255)
    m = np.asarray(im.resize((w, h), Image.LANCZOS).filter(ImageFilter.GaussianBlur(1.2)), float) / 255
    n = .45 * noise(w, h, 90, rng) + .30 * noise(w, h, 18, rng) + .25 * noise(w, h, 4, rng)
    m *= np.clip((n - .30) * 9, 0, 1)
    tone = (226 - 46 * noise(w, h, 40, rng) - 22 * noise(w, h, 5, rng))[..., None] * np.array([1., .985, .95])
    art = Image.fromarray(np.dstack([tone, m * 255]).clip(0, 255).astype(np.uint8), 'RGBA').resize((416, 368), Image.LANCZOS)
    p.mat('mark', '#ffffff', .85, tex=art, mask=True); p.face('mark', (-.26, -.23, .003), (1, 0, 0), (0, 1, 0), .52, .46, fit=True)


# ---------------------------------------------------------------- 기둥에 달린 것

@prop('siamese', '기둥에 묶은 붉은 송수구. 원점은 기둥 가운데의 바닥, 관은 앞(+Z)으로 0.15 m 나온다. 높이 2.3 m')
def _(p, far):
    n = 14 if far else 32; y = -.150
    p.mat('red_paint', '#ffffff', .40, tex=paint('#b3222a', 171, 256, streak=.16, rust=.22, dirt=.35, edge=.0, fade=.10)); p.mat('chrome', '#a9acab', .25, .8); p.mat('zinc', '#8a8e8c', .5, .5); p.mat('band', '#c6c8c3', .5); p.mat('dark', '#17191a', .7)
    with p.at(0, y, 0):
        p.lathe('red_paint', [(.034, .40), (.070, .405), (.074, .425), (.074, .445), (.058, .455), (.062, .48), (.078, .54), (.080, .80), (.074, .88), (.056, .98), (.050, 1.02), (.050, 1.90)], n=n)
        p.lathe('band', [(.050, 1.90), (.060, 1.90), (.060, 2.00), (.050, 2.00)], n=n, cap0=False); p.cyl('zinc', 0, 0, 2.0, 2.30, .040, n=n); p.cyl('zinc', 0, 0, .02, .41, .028, n=n)
        if not far:
            for z in (.435,):                                                       # 이음 테의 볼트
                for a in range(8): p.cyl('red_paint', .064 * math.cos(a * .785), .064 * math.sin(a * .785), .444, .458, .008, n=6)
            for z in (1.02, 1.60): p.lathe('red_paint', [(.050, z), (.057, z + .004), (.057, z + .034), (.050, z + .038)], n=n, cap0=False, cap1=False)
    # 물 넣는 입 둘: 비스듬히 왼쪽 앞을 본다.
    for z, a in ((.79, -38), (.57, -24)):
        with p.at(0, y, z, yaw=a):
            with p.at(0, 0, 0, pitch=84):
                p.lathe('red_paint', [(.046, .04), (.044, .105), (.052, .110), (.052, .124)], n=n, cap0=False); p.lathe('chrome', [(.046, .120), (.046, .150), (.051, .152), (.051, .188), (.047, .194), (.018, .197)], n=n, cap0=False)
                if not far:
                    for b in range(3): 
                        with p.at(yaw=b * 120): p.rbox('chrome', .047, .062, -.010, .010, .156, .184, r=.003, seg=1)
                    p.cyl('dark', 0, 0, .1965, .1985, .010, n=12)
            if not far: p.path('chrome', [(.0, -.19, -.045), (.015, -.17, -.105), (.030, -.10, -.110), (.035, -.055, -.055)], .0032, n=5, bend=.03)
    # 기둥을 감은 띠와 붉은 이름표
    for z in (1.18, 1.76):
        p.path('zinc', [(-.066, y, z), (-.105, y + .06, z), (-.125, .02, z), (-.09, .085, z), (.09, .085, z), (.125, .02, z), (.105, y + .06, z), (.066, y, z)], .007, n=5 if far else 8, bend=.03)
        p.lathe_at('zinc', 0, y, z, [(.0565, -.014), (.060, -.014), (.060, .014), (.0565, .014)], n)
    def tag(d, k): d.rectangle([0, 0, 110 * k, 420 * k], fill='#e4e0d8'); d.rectangle([8 * k, 8 * k, 102 * k, 412 * k], outline='#b02a2c', width=4 * k); column(d, k, '送水口', 55, 92, 84, '#b02a2c', 2, 1.4)
    p.mat('tag', '#ffffff', .45, tex=wear(supersample((110, 420), tag), 172, .12, .30, .2))
    V, UV, F = [], [], []; m = 4 if far else 9                                      # 관을 따라 휘어 붙은 표
    for z, v in ((2.03, 1), (2.27, 0)):
        for i in range(m): a = -math.pi / 2 + (i / (m - 1) - .5) * 1.55; V.append((.0415 * math.cos(a), y + .0415 * math.sin(a), z)); UV.append((i / (m - 1), v))
    for i in range(m - 1): F += [i, i + 1, i + m + 1, i, i + m + 1, i + m]
    p.add('tag', V, F, UV, smooth=True)


@prop('post_sleeve', '기둥 밑동을 감싼 찌그러진 쇠판. 지름 0.34 m, 높이 0.72 m')
def _(p, far):
    n = 18 if far else 56; m = 5 if far else 22; R, H = .168, .72; rng = np.random.default_rng(175); dents = [(rng.uniform(0, 6.28), rng.uniform(.10, .60), rng.uniform(.05, .11), rng.uniform(.006, .016)) for _ in range(11)]
    p.mat('zinc_paint', '#ffffff', .42, .55, tex=paint('#8f9291', 175, 512, streak=.30, rust=.42, dirt=.65, edge=.04, fade=.14)); p.mat('rivet', '#7b7e7d', .4, .6)
    V, UV, F = [], [], []
    for j in range(m + 1):
        for i in range(n + 1):
            a = i / n * math.tau; z = H * j / m; r = R + .002 * math.sin(3 * a + 1)
            for da, dz, s, k in dents: q = abs((a - da + math.pi) % math.tau - math.pi) * R; r -= k * math.exp(-(q * q + (z - dz) ** 2) / (s * s))
            V.append((r * math.cos(a), r * math.sin(a), z)); UV.append((i / n, 1 - z / H))
    for j in range(m):
        for i in range(n): a = j * (n + 1) + i; b = a + n + 1; F += [a, a + 1, b + 1, a, b + 1, b]
    p.add('zinc_paint', V, F, UV, smooth=True); p.lathe('zinc_paint', [(R - .012, H - .03), (R + .003, H), (R + .003, H + .006), (R - .012, H + .006)], n=n, cap0=False, cap1=False)
    p.mat('lid', '#4a4d4b', .7); p.lathe('lid', [(R - .012, H - .018), (.02, H - .004)], n=n, cap0=False)                # 위를 덮은 판
    if far: return
    p.box('rivet', -.010, .010, R - .004, R + .003, .01, H - .01)
    for i in range(7):
        with p.at(0, R + .002, .06 + i * .10, pitch=-90): p.lathe('rivet', [(.006, 0), (.005, .003), (.002, .004)], n=8, cap0=False)


@prop('post_notice', '기둥에 끈으로 묶은 주의 표 둘. 원점은 기둥 가운데, 판은 앞(+Z)으로 0.14 m')
def _(p, far):
    def one(d, k): d.rectangle([0, 0, 170 * k, 440 * k], fill='#e6e2d9'); d.rectangle([0, 0, 170 * k, 128 * k], fill='#b9272c'); d.ellipse([42 * k, 22 * k, 128 * k, 108 * k], outline='#ece6da', width=9 * k); d.line([(56 * k, 38 * k), (114 * k, 94 * k)], fill='#ece6da', width=9 * k); column(d, k, '駐輪ご遠慮', 85, 168, 52, '#2f3236', 1, 1.05)
    def two(d, k): d.rectangle([0, 0, 170 * k, 340 * k], fill='#b9272c'); d.rounded_rectangle([12 * k, 12 * k, 158 * k, 328 * k], 10 * k, outline='#ece6da', width=4 * k); column(d, k, '火の用心', 85, 62, 64, '#ece6da', 2, 1.12)
    p.mat('one', '#ffffff', .5, tex=wear(supersample((170, 440), one), 177, .12, .25, .1)); p.mat('two', '#ffffff', .5, tex=wear(supersample((170, 340), two), 178, .16, .25, .15)); p.mat('back', '#8b8d8a', .6); p.mat('wire', '#b7b8b2', .5, .5)
    with p.at(.004, -.142, 1.12, roll=7, pitch=-2): p.plate('one', 0, 0, 0, .125, .325, t=.003, back_mat='back')
    with p.at(-.006, -.140, 1.56, roll=-2): p.plate('two', 0, 0, 0, .115, .230, t=.003, back_mat='back')
    if far: return
    for z in (1.165, 1.40, 1.60, 1.755): p.path('wire', [(-.05, -.138, z), (-.128, -.05, z + .004), (-.128, .05, z), (0, .090, z - .004), (.128, .05, z), (.128, -.05, z + .004), (.05, -.138, z)], .0018, n=4, bend=.04)


# ---------------------------------------------------------------- 벽에 달린 것

def spot(p, far, m):
    """m 이 1 이면 +X, -1 이면 -X 를 비춘다."""
    n = 10 if far else 24; p.mat('black_paint', '#ffffff', .45, .2, tex=paint('#2a2b2c', 181, 128, streak=.25, rust=.15, dirt=.2, edge=.05, fade=.14)); p.mat('steel', '#8b8e8d', .4, .6); p.mat('glass', '#dfe2da', .10, emit='#26241c'); p.mat('cord', '#1a1b1c', .7)
    p.rbox('black_paint', -.045, .045, -.028, 0, -.055, .055, r=.008, seg=1 if far else 2); p.path('black_paint', [(0, -.02, 0), (0, -.10, .01), (m * .07, -.56, .13)], .0105, n=n // 2, bend=.05)
    c = np.array((m * .07, -.575, .118))
    with p.at(*c, yaw=m * 62, pitch=0):
        p.rbox('steel', -.014, .014, -.020, .020, -.030, .022, r=.004, seg=1)
        for s in (-1, 1): p.bar('steel', (s * .052, 0, -.030), (s * .052, .0, -.095), .004, .020)
        p.bar('steel', (-.054, 0, -.030), (.054, 0, -.030), .020, .004)
        with p.at(0, 0, -.095, pitch=128):
            p.lathe('black_paint', [(.012, -.085), (.030, -.080), (.038, -.055), (.042, .000), (.060, .060), (.063, .064), (.063, .078), (.058, .080), (.056, .066)], n=n, cap1=False); p.lathe('glass', [(.056, .062), (.040, .070), (.001, .073)], n=n, cap0=False, cap1=False)
            if not far:
                for i in range(5): p.lathe('black_paint', [(.036, -.050 + i * .011), (.046, -.048 + i * .011), (.036, -.046 + i * .011)], n=n, cap0=False, cap1=False)
    if not far: p.path('cord', [(.0, -.030, -.03), (m * .03, -.10, -.08), (m * .05, -.34, .015), (m * .07, -.55, .075), (m * .10, -.60, .06)], .0042, n=6, bend=.08)


@prop('sign_spot', '간판을 비추는 팔 달린 조명. 벽에서 0.62 m 나와 +X 아래쪽을 본다')
def _(p, far): spot(p, far, 1)


@prop('sign_spot_left', 'sign_spot 을 뒤집은 것. -X 아래쪽을 본다')
def _(p, far): spot(p, far, -1)


@prop('duct_box', '위층 벽의 네모 배기함. 폭 0.52 m. 아래가 열려 있다')
def _(p, far):
    p.mat('tin_paint', '#ffffff', .5, .35, tex=paint('#77746a', 185, 256, streak=.5, rust=.55, dirt=.6, edge=.08, fade=.12)); p.mat('dark', '#121314', .85); p.mat('rim', '#5c5a52', .5, .4); w, d = .26, .34
    P = lambda x, y, z: (x, y, z); prof = [(0, .17), (-.20, .17), (-d, .06), (-d, -.17)]
    for (y0, z0), (y1, z1), v0, v1 in zip(prof, prof[1:], (0, .35, .6), (.35, .6, 1)): p.add('tin_paint', [P(-w, y0, z0), P(-w, y1, z1), P(w, y1, z1), P(w, y0, z0)], [0, 1, 2, 0, 2, 3], [(0, v0), (0, v1), (1, v1), (1, v0)])
    for s in (-1, 1):
        V = [P(s * w, y, z) for y, z in prof] + [P(s * w, 0, -.17)]; F = sum(([0, i, i + 1] for i in (1, 2, 3)), []); p.add('tin_paint', V, F if s > 0 else np.array(F).reshape(-1, 3)[:, ::-1], [(-y / d, .5 - z / .34) for y, z in prof] + [(0, 1)])
    p.box('dark', -w + .006, w - .006, -d + .006, 0, -.150, -.146)
    for a, b in (((-w, -d, -.17), (w, -d, -.17)), ((-w, -d, -.17), (-w, 0, -.17)), ((w, -d, -.17), (w, 0, -.17))): p.bar('rim', a, b, .014, .022)
    p.box('rim', -w - .025, w + .025, -.006, 0, -.19, .195)
    if far: return
    for i in range(5): p.bar('rim', (-w + .01, -.04 - i * .065, -.160), (w - .01, -.04 - i * .065, -.160), .010, .004)
    for x in (-w - .012, w + .012):
        for z in (-.15, 0, .15):
            with p.at(x, -.006, z, pitch=90): p.lathe('rim', [(.008, 0), (.008, .005), (.004, .007)], n=6, cap0=False)
    p.path('rim', [(.10, -.12, .17), (.10, -.12, .30), (.10, 0, .34)], .030, n=14, bend=.06)


@prop('flood_box', '벽 위쪽의 네모 투광등. 폭 0.36 m. 아래를 비춘다')
def _(p, far):
    s = 1 if far else 2; p.mat('case_paint', '#ffffff', .4, .3, tex=paint('#b9bcba', 187, 256, streak=.35, rust=.12, dirt=.25)); p.mat('glass', '#93a9bd', .08, .1); p.mat('arm', '#7d8180', .45, .5); p.mat('cord', '#26282a', .7)
    for x in (-.15, .15): p.bar('arm', (x, 0, .02), (x, -.17, .05), .005, .03); p.box('arm', x - .02, x + .02, -.006, 0, -.03, .07)
    with p.at(0, -.21, .03, pitch=-32):
        p.rbox('case_paint', -.18, .18, -.10, .10, -.040, .055, r=.014, seg=s); p.rbox('arm', -.170, .170, -.090, .090, -.050, -.038, r=.004, seg=1); p.box('glass', -.155, .155, -.076, .076, -.0525, -.048)
        if not far:
            for i in range(9): p.box('case_paint', -.15 + i * .036, -.145 + i * .036, -.07, .07, .053, .068)
    if not far: p.path('cord', [(.05, -.14, .06), (.06, -.05, .10), (.06, -.012, .02), (.06, -.012, -.30)], .006, n=6, bend=.05)


@prop('cable_coil', '벽 모서리에 감아 매단 전선 뭉치. 원점은 매단 고리, 1.0 m 아래까지 처진다')
def _(p, far):
    rng = np.random.default_rng(191); p.mat('cord', '#1d1f21', .55); p.mat('tie', '#8d8f8a', .5); p.mat('steel', '#8b8e8d', .4, .6); p.mat('grey', '#55595b', .55)
    p.path('steel', [(0, 0, .02), (0, -.05, .02), (0, -.07, .0), (0, -.05, -.02)], .007, n=6 if far else 10, bend=.03)
    for i in range(8):
        a, b, t = rng.uniform(.13, .20), rng.uniform(.24, .36), rng.uniform(-.25, .25); y = -.045 - rng.uniform(0, .045); q = []
        for u in np.linspace(0, math.tau, 13 if far else 30): q.append((a * math.sin(u) * (1 + .12 * math.sin(2 * u + i)) + t * b * (1 - math.cos(u)) * .5, y + .012 * math.sin(3 * u + i), -b * (1 - math.cos(u))))
        p.path('grey' if i == 2 else 'cord', q, rng.uniform(.005, .010), n=3 if far else 7, bend=.01, steps=1 if far else 2, caps=False)
    for x, z in ((.0, -.03), (.02, -.50)): p.ring('tie', (x, -.065, z), .045, .004, axis='x', n=10 if far else 18, m=5)
    p.path('cord', [(.02, -.06, -.02), (.05, -.05, .40), (.02, -.03, 1.10)], .012, n=6 if far else 10, bend=.2); p.path('cord', [(-.05, -.06, -.55), (-.09, -.05, -.78), (.02, -.03, -1.0)], .008, n=6 if far else 8, bend=.10)


# ---------------------------------------------------------------- 라멘집

def bowl(size, seed, kind=0):
    """비스듬히 내려다본 라멘 한 그릇. 국물, 면, 고기, 달걀, 파, 김을 겹쳐 그린다."""
    k = 2; s = size * k; rng = np.random.default_rng(seed); im = Image.new('RGB', (s, s), ('#2a1512', '#3a1a14', '#1f1a18')[kind % 3]); d = ImageDraw.Draw(im, 'RGBA')
    P = lambda x, y: ((.5 + x) * s, (.56 + y * .74) * s)
    def el(x, y, a, b, c): u, v = P(x, y); d.ellipse([u - a * s, v - b * s, u + a * s, v + b * s], fill=c)
    el(0, .30, .40, .15, (8, 5, 4, 150)); d.pieslice([.08 * s, .20 * s, .92 * s, 1.02 * s], 0, 180, fill='#8c1f1b'); d.pieslice([.11 * s, .22 * s, .89 * s, .99 * s], 0, 60, fill='#6f1613')
    el(0, 0, .435, .325, '#d9cdb8'); el(0, .006, .410, .302, '#7a1c18'); el(0, .012, .395, .288, '#5e2c12')
    broth = ((168, 104, 48), (196, 150, 92), (120, 66, 30))[kind % 3]; el(0, .018, .383, .276, broth)
    for _ in range(90): a, r = rng.uniform(0, 6.28), math.sqrt(rng.random()) * .35; q = rng.uniform(.006, .020); el(r * math.cos(a), r * math.sin(a) * .98 + .018, q, q * .72, (232, 178, 92, int(rng.uniform(40, 110))))
    for i in range(70):                                                          # 면발
        x0, y0 = rng.uniform(-.26, .20), rng.uniform(-.10, .24); a = rng.uniform(-.35, .35); L = rng.uniform(.10, .24); pts = [P(x0 + L * t, y0 + math.sin(t * 3 + a * 9) * .022 + a * L * t) for t in np.linspace(0, 1, 9)]
        if max(math.hypot(x0, y0), math.hypot(x0 + L, y0 + a * L)) < .33: d.line(pts, fill=(150, 104, 48, 255), width=int(.017 * s)); d.line(pts, fill=(int(rng.uniform(222, 240)), int(rng.uniform(190, 208)), 130, 255), width=int(.011 * s))
    for x, y in ((-.17, -.10), (-.05, -.15), (-.22, .03)):                        # 고기
        el(x, y + .012, .112, .082, (50, 24, 14, 160)); el(x, y, .110, .080, '#8a4c34'); el(x, y, .098, .070, '#c08a6c'); el(x + .01, y - .004, .066, .043, '#d9b097'); el(x + .012, y - .002, .044, .027, '#a9664c'); el(x + .015, y, .020, .012, '#dcb8a0')
    for x, y in ((.16, .02), (.21, .12))[:1 + kind % 2]: el(x, y + .010, .074, .056, (60, 30, 14, 140)); el(x, y, .072, .054, '#efe6d6'); el(x + .004, y + .002, .043, .032, '#e08a1c'); el(x - .008, y - .006, .016, .011, '#f6c25c')
    u, v = P(.17, -.20); d.polygon([(u - .075 * s, v - .12 * s), (u + .085 * s, v - .09 * s), (u + .075 * s, v + .11 * s), (u - .065 * s, v + .08 * s)], fill='#16211a'); d.line([(u - .05 * s, v - .09 * s), (u - .04 * s, v + .06 * s)], fill='#2c3d30', width=int(.006 * s))
    for _ in range(75): a, r = rng.uniform(0, 6.28), rng.random() * .10; q = rng.uniform(.007, .013); x, y = .03 + r * math.cos(a), .05 + r * math.sin(a); c = ('#5f9a3c', '#8cbf55', '#cfe0a0')[rng.integers(3)]; el(x, y, q, q * .7, c); el(x, y, q * .45, q * .3, '#dfe8bf')
    glow = Image.new('L', (s, s), 0); g = ImageDraw.Draw(glow); g.ellipse([.24 * s, .34 * s, .52 * s, .44 * s], fill=46); g.arc([.075 * s, .245 * s, .925 * s, .885 * s], 190, 262, fill=150, width=int(.010 * s)); im.paste('#fff3dc', (0, 0), glow.filter(ImageFilter.GaussianBlur(.008 * s)))
    return im.resize((size, size), Image.LANCZOS)


def framed(p, far, w, h, d, seed):
    """붉은 틀. 앞은 비워 두고 그림을 따로 붙인다."""
    p.mat('red_paint', '#ffffff', .42, tex=paint('#a81f22', seed, 256, streak=.15, rust=.10, dirt=.45, edge=.06, fade=.10)); p.mat('steel', '#8b8e8d', .4, .6)
    p.rbox('red_paint', -w / 2, w / 2, -d, 0, 0, h, r=.008, seg=1 if far else 2)


@prop('ramen_pillar', '라멘 사진을 세로로 붙인 붉은 기둥판. 폭 0.44 m, 높이 2.10 m. 벽에 붙인다')
def _(p, far):
    framed(p, far, .44, 2.10, .10, 201); S = 384; names = (('正油そば', '八百円'), ('味玉そば', '九百円'), ('焼豚そば', '千百円'), ('みそそば', '九百円')); W = Image.new('RGB', (S, 4 * 480), '#a81f22')
    for i, (a, b) in enumerate(names):
        W.paste(bowl(S - 24, 210 + i * 7, i), (12, i * 480 + 12)); d = ImageDraw.Draw(W); d.rectangle([12, i * 480 + 372, S - 12, i * 480 + 466], fill='#151112'); word(d, 1, a, 26, i * 480 + 419, 54, '#f0e6d2', 1, anchor='lm', wide=210); word(d, 1, b, S - 26, i * 480 + 419, 40, '#e8b93c', 1, anchor='rm')
    p.mat('photos', '#ffffff', .30, tex=wear(W, 202, .10, .12), emit='#161412', emit_tex=True)
    if far: p.face('photos', (-.195, -.1015, .52), (1, 0, 0), (0, 0, 1), .39, 1.50, fit=True)
    else:            # 사진 네 장은 따로 붙인 얇은 판이다. 가운데가 살짝 부르고 한 장은 아래 귀가 들떴다.
        p.mat('rim', '#ffffff', .5, tex=paint('#7e1a1c', 204, 64, streak=.2, dirt=.4))
        for i in range(4):
            z1 = 2.02 - i * .375 - .008; z0 = z1 - .359; n = 6; rows = []
            for k in range(n + 1):
                b = k / n; rows.append([(-.189 + .378 * j / n, -.1055 - .004 * math.sin(math.pi * j / n) * math.sin(math.pi * b) - (.010 * max(0, j / n - .6) * max(0, .4 - b) / .16 if i == 2 else 0), z0 + (z1 - z0) * b) for j in range(n + 1)])
            uv = lambda j, k: (.015 + .97 * j / n, (i + 1 - (.022 + .956 * k / n)) / 4)
            for k in range(n):
                for j in range(n): p.add('photos', [rows[k][j], rows[k][j + 1], rows[k + 1][j + 1], rows[k + 1][j]], [0, 1, 2, 0, 2, 3], [uv(j, k), uv(j + 1, k), uv(j + 1, k + 1), uv(j, k + 1)])
            edge = rows[0] + [r[-1] for r in rows[1:]] + rows[-1][-2::-1] + [r[0] for r in rows[-2:0:-1]]
            for a, b in zip(edge, edge[1:] + edge[:1]): p.add('rim', [(a[0], -.100, a[2]), (b[0], -.100, b[2]), b, a], [0, 1, 2, 0, 2, 3], [(0, 1), (1, 1), (1, 0), (0, 0)])
    def low(d, k): d.rectangle([0, 0, 390 * k, 440 * k], fill='#a81f22'); word(d, k, '中華そば', 195, 90, 82, '#efe3cc', 3, wide=350); word(d, k, '満天丸', 195, 212, 104, '#efe3cc', 4, wide=350); word(d, k, '昼 十一時〜三時', 195, 322, 40, '#e8b93c', wide=340); word(d, k, '夜 五時〜九時', 195, 380, 40, '#e8b93c', wide=340)
    p.mat('low', '#ffffff', .42, tex=wear(supersample((390, 440), low), 203, .10, .35, .1)); p.face('low', (-.195, -.1015, .06), (1, 0, 0), (0, 0, 1), .39, .44, fit=True)
    if not far:
        for i in range(5): p.box('steel', -.205, .205, -.1035, -.100, .518 + i * .375, .523 + i * .375)
        for x in (-.208, .208):
            for z in (.04, 1.05, 2.06):
                with p.at(x, -.10, z, pitch=90): p.lathe('steel', [(.005, 0), (.005, .003), (.002, .004)], n=8, cap0=False)


@prop('ramen_board', '라멘집 앞 접이식 입간판. 폭 0.56 m, 높이 1.06 m. 앞뒤에 그림이 있다')
def _(p, far):
    k = 1; W = Image.new('RGB', (512, 860), '#17191a'); W.paste(bowl(440, 251, 0), (36, 150)); d = ImageDraw.Draw(W); d.rectangle([0, 0, 512, 138], fill='#a3231f'); word(d, 1, '営業中', 256, 70, 104, '#f0e6d2', 5)
    word(d, 1, '本日の一杯', 256, 634, 52, '#e8b93c', 1); word(d, 1, '焼豚中華そば', 256, 706, 66, '#efe9dc', 1, wide=460); word(d, 1, '半ライス付き 千円', 256, 788, 44, '#cfc9ba', wide=460)
    p.mat('art', '#ffffff', .38, tex=wear(W, 252, .10, .30)); p.mat('frame', '#ffffff', .4, .5, tex=paint('#8a8d8c', 253, 128, streak=.2, rust=.15, dirt=.5)); p.mat('back', '#2a2c2d', .7); p.mat('rubber', '#1b1c1d', .9); n = 8 if far else 14; t = 13.5
    for yaw in (0, 180):
        with p.at(yaw=yaw):
            with p.at(0, 0, 1.03, pitch=-t):
                p.plate('art', 0, -.012, -.92, .50, .84, t=.006, back_mat='back')
                for x in (-.265, .265): p.seg('frame', (x, -.008, -1.045), (x, -.008, .008), .0135, n=n); p.lathe_at('rubber', x, -.008, -1.058, [(.0175, 0), (.0175, .030), (.014, .034)], n)
                for z in (-.935, -.062, .008): p.seg('frame', (-.265, -.008, z), (.265, -.008, z), .0115, n=n)
                if not far:
                    for x in (-.235, .235):
                        for z in (-.90, -.50, -.10):
                            with p.at(x, -.012, z, pitch=90): p.lathe('frame', [(.006, 0), (.005, .003), (.002, .004)], n=8, cap0=False)
    if not far:
        for x in (-.268, .268): p.bar('frame', (x, -.150, .42), (x, .150, .42), .003, .016)


@prop('info_arch', '회색 아치 틀의 길 안내판. 폭 0.52 m, 높이 1.42 m')
def _(p, far):
    R, H = .24, 1.18; n = 8 if far else 16; m = 10 if far else 30; r = .021; p.mat('pipe_paint', '#ffffff', .45, .25, tex=paint('#8f9391', 261, 256, streak=.25, rust=.35, dirt=.4, edge=0, fade=.1)); p.mat('back', '#a3a59f', .6)
    p.path('pipe_paint', [(-R, 0, -.05)] + [(-R * math.cos(t), 0, H + R * math.sin(t)) for t in np.linspace(0, math.pi, m + 1)] + [(R, 0, -.05)], r, n=n, bend=.004, steps=2)
    def art(d, k):
        w, h = 440, 760; d.rectangle([0, 0, w * k, h * k], fill='#dcd8c8'); word(d, k, '汐見本通り', 220, 116, 60, '#b03a34', 2); word(d, k, 'まちあるき案内', 220, 176, 40, '#b03a34', wide=330); road = '#b7b09c'
        d.line([(30 * k, 330 * k), (180 * k, 300 * k), (410 * k, 352 * k)], fill=road, width=20 * k); d.line([(30 * k, 440 * k), (230 * k, 420 * k), (410 * k, 470 * k)], fill='#cf9c5c', width=16 * k)
        for a in (((120, 312), (150, 432)), ((250, 312), (262, 424)), ((340, 335), (330, 240)), ((90, 322), (70, 232))): d.line([(x * k, y * k) for x, y in a], fill=road, width=9 * k)
        d.line([(20 * k, 378 * k), (420 * k, 408 * k)], fill='#6d7276', width=4 * k); d.rectangle([0, 520 * k, w * k, 556 * k], fill='#93b0bb')
        for x, y, t in ((70, 226, '学校'), (330, 232, '神社'), (222, 372, '踏切'), (150, 486, '本通り'), (350, 538, '港')): word(d, k, t, x, y, 27, '#3b4145')
        d.ellipse([58 * k, 432 * k, 78 * k, 452 * k], fill='#b8282c'); word(d, k, '現在地', 100, 410, 22, '#b8282c')
        for i in range(5): y = 596 + i * 30; d.rectangle([36 * k, y * k, (330 - 40 * (i % 3)) * k, (y + 8) * k], fill='#8c8b82')
    p.mat('face', '#ffffff', .5, tex=wear(supersample((440, 760), art), 262, .16, .35, .06)); q = R - r * .6; low = .60
    pts = [(-q, low), (q, low)] + [(q * math.cos(t), H + q * math.sin(t)) for t in np.linspace(0, math.pi, m + 1)]; panel(p, far, pts, -.006, .010, 'face', 'back')
    p.seg('pipe_paint', (-R, 0, low - .02), (R, 0, low - .02), .013, n=n)
    if not far:
        for s in (-1, 1): p.lathe_at('pipe_paint', s * R, 0, 0, [(r + .035, 0), (r + .033, .008), (r + .002, .012)], n)


# ---------------------------------------------------------------- 어귀 난간 끝의 표지

def round_plate(p, far, r, z, y, front, back='back', x=0.):
    A = np.linspace(0, math.tau, 24 if far else 56, endpoint=False); panel(p, far, [(x + r * math.cos(a), z + r * math.sin(a)) for a in A], y, .003, front, back)


@prop('sign_walk', '보행자 도로, 시간, 「止まれ」를 한 기둥에 단 표지. 높이 3.1 m')
def _(p, far):
    sign_mats(p, 271); post(p, far, .030, 3.12, 'pipe', foot=False)
    def walk(d, k):
        s = 480 * k; d.rectangle([0, 0, s, s], fill='#e3e2da'); d.ellipse([s * .018, s * .018, s * .982, s * .982], fill='#2a5fae'); w = '#e8e8e2'
        # 어른과 아이가 손을 잡고 걷는다.
        def person(x, y, h, side):
            d.ellipse([(x - h * .085) * s, (y - h * .50) * s, (x + h * .085) * s, (y - h * .33) * s], fill=w); d.rounded_rectangle([(x - h * .115) * s, (y - h * .30) * s, (x + h * .115) * s, (y + h * .10) * s], h * .06 * s, fill=w)
            for q in (-1, 1): d.line([((x + q * h * .05) * s, (y + h * .04) * s), ((x + q * h * .115) * s, (y + h * .50) * s)], fill=w, width=int(h * .095 * s)); d.line([((x + q * h * .10) * s, (y - h * .25) * s), ((x + q * h * (.24 if q == side else .17)) * s, (y + h * (.02 if q == side else .08)) * s)], fill=w, width=int(h * .070 * s))
        person(.42, .47, .62, 1); person(.66, .60, .36, -1)
    p.mat('walk', '#ffffff', .42, tex=wear(supersample((480, 480), walk), 272, .10, .22, .08))
    def hours(d, k): d.rectangle([0, 0, 400 * k, 210 * k], fill='#e3e2da'); d.rounded_rectangle([8 * k, 8 * k, 392 * k, 202 * k], 12 * k, outline='#2b2d30', width=4 * k); word(d, k, '自転車を除く', 200, 66, 56, '#2b2d30', 2, wide=350); word(d, k, '11 - 20', 200, 146, 76, '#2b2d30', 2)
    p.mat('hours', '#ffffff', .42, tex=wear(supersample((400, 210), hours), 273, .10, .25))
    def stop(d, k):
        w, h = 512 * k, 444 * k; d.rectangle([0, 0, w, h], fill='#e4e0d8'); m = .044; d.polygon([(w * m * 1.35, h * m * .9), (w * (1 - m * 1.35), h * m * .9), (w / 2, h * (1 - m * 1.9))], fill='#a92a25'); word(d, k, '止まれ', 256, 96, 96, '#ebe7de', 3); word(d, k, 'STOP', 256, 190, 68, '#ebe7de', 3)
    p.mat('stop', '#ffffff', .42, tex=wear(supersample((512, 444), stop), 274, .10, .25, .10))
    round_plate(p, far, .30, 2.80, -.050, 'walk'); panel(p, far, rounded([(-.20, 2.27), (.20, 2.27), (.20, 2.48), (-.20, 2.48)], .02, 3 if far else 6), -.050, .003, 'hours', 'back'); panel(p, far, rounded([(-.30, 2.24), (0, 2.24 - .52), (.30, 2.24)], .028, 3 if far else 7), -.050, .003, 'stop', 'back')
    for z, w in ((2.95, .16), (2.66, .16), (2.38, .14), (2.14, .11), (1.98, .05)): p.box('zinc', -w, w, -.046, -.030, z - .014, z + .014); clamp(p, z, .031)
    if not far:
        for z in (1.18, 1.23): p.lathe('zinc', [(.0305, z), (.0325, z + .002), (.0325, z + .016), (.0305, z + .018)], n=16, cap0=False, cap1=False)


@prop('hydrant_hoop', '붉은 고리에 끼운 「消火栓」 표지. 높이 3.5 m, 양면')
def _(p, far):
    n = 10 if far else 20; m = 16 if far else 48; R, H = .335, 3.13
    p.mat('red_paint', '#ffffff', .42, .1, tex=paint('#ab2227', 281, 256, streak=.20, rust=.30, dirt=.35, edge=0, fade=.12)); p.mat('zinc', '#8b8f8e', .5, .4); p.mat('back', '#a92a25', .5)
    # 곧은 기둥 끝이 굽어 표지를 한 바퀴 감는다.
    p.path('red_paint', [(0, 0, -.05), (0, 0, 1.55)], .038, n=n); p.lathe('red_paint', [(.038, 1.54), (.041, 1.55), (.030, 1.60)], n=n, cap0=False, cap1=False)
    p.path('red_paint', [(0, 0, 1.55), (0, 0, H)] + [(R - R * math.cos(t), 0, H + R * math.sin(t)) for t in np.linspace(.1, math.pi * 1.42, m)], .024, n=n, bend=.01, steps=2)
    def go(d, k): s = 384 * k; d.rectangle([0, 0, s, s], fill='#e4e0d8'); d.ellipse([s * .035, s * .035, s * .965, s * .965], fill='#a92a25'); word(d, k, '消火栓', 192, 192, 112, '#ebe7de', 4, wide=322)
    p.mat('face', '#ffffff', .42, tex=wear(supersample((384, 384), go), 282, .12, .28, .12)); round_plate(p, far, .262, H, -.004, 'face', x=R)
    with p.at(R, 0, 0, yaw=180): round_plate(p, far, .262, H, -.0045, 'face')
    for s in (-1, 1): p.box('zinc', R + s * .285 - .040, R + s * .285 + .040, -.007, .007, H - .012, H + .012)
    if not far:
        for z in (.52, 1.02): p.lathe('red_paint', [(.038, z), (.0405, z + .003), (.0405, z + .012), (.038, z + .015)], n=n, cap0=False, cap1=False)
