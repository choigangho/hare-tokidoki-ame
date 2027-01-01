"""자전거집 옆 노란 건물 2층의 주산 교실(QuietSoroban.gd)의 그림과 사람. 학교가 끝난 아이들이 자전거를 계단 밑에 세우고 철계단을 오른다.
교실 이름은 지어냈다. 이름은 sb_ 로 시작한다. 한 눈금이 1/32 m."""
import numpy as np
from people import C, S_, V, keys
from brush import CLEAR, Canvas
from own.family import S


def things():
    c = Canvas(16, 8, "r3", 1750, scale=S); c.rect(0, 1, 16, 1.2, "r4"); c.rect(0, 6, 16, 2, "r2"); c.specks(0, 0, 16, 8, 14, 1); c.save("sb_bead", .4)      # 대추나무 주판알
    c = Canvas(64, 8, "w1", 1751, scale=S); d = c.d; c.rect(0, 0, 64, .6, "w3"); [c.shift(d.uniform(0, 54), d.uniform(0, 7.6), d.uniform(4, 16), .3, 1) for _ in range(20)]; c.save("sb_ebony", .3)
    c = Canvas(13, 54, "s6", 1752, scale=S); d = c.d; c.edge(0, 0, 13, 54, "s5", "s2", .7); c.edge(1.2, 1.2, 10.6, 51.6, "r3", "r3", .5)      # 문 옆의 세로 간판
    for i, q in enumerate("珠算教室"): c.text(q, 6.5, 8 + i * 9.6, 8.6, "r2")
    c.rect(2.4, 42.4, 8.2, 8.6, "r3"); c.text("ひ", 6.5, 44.9, 3.4, "s6"); c.text("びき", 6.5, 48.7, 3.2, "s6"); c.drips(1, 1, 11, 7, 20, -1); c.save("sb_vert", .4)
    c = Canvas(170, 36, None, 1756, scale=S); d = c.d      # 윗벽에 바로 쓴 큰 글씨. 볕에 바래고 군데군데 벗겨졌다
    c.text("そろばん", 56, 19, 27, "r3", bold=2); c.text("ひびき", 138, 11, 13, "b1", bold=1); c.text("珠算教室", 138, 26, 13, "b1", bold=1)
    for _ in range(260): x, y = d.uniform(0, 168), d.uniform(0, 35); c.rect(x, y, d.uniform(.2, 1.1), d.uniform(.2, 2.6), None)
    for _ in range(60): c.shift(d.uniform(0, 165), d.uniform(0, 30), d.uniform(.4, 3), d.uniform(2, 10), 1)
    c.save("sb_paint", .3)
    # 교실 안벽: 칠판의 문제, 상장, 시계, 급수표
    c = Canvas(96, 72, "s5", 1753, scale=S); d = c.d; c.fade(0, 0, 96, 30, 1, .6, 0); c.rect(0, 50, 96, 22, "w4"); c.rect(0, 49, 96, 1.2, "w5"); [c.rect(x, 51, .4, 21, "w2") for x in range(0, 96, 5)]
    for i in range(5): x = 5 + i * 11; c.slab(x, 3, 9, 6.6, "o4", "o5", "w3"); c.rect(x + 1, 4, 7, 4.6, "s6"); c.rect(x + 2.4, 4.8, 4.2, .6, "k2"); [c.rect(x + 2, 6.1 + q * .9, 5, .35, "s3") for q in range(2)]; c.ring(x + 6.6, 7.6, .6, "r3", "r3")
    c.ring(68, 6.6, 4, "k2", "s6", 20); c.line(68, 6.6, 68, 3.8, "k1", None, .5); c.line(68, 6.6, 70, 7.8, "k1", None, .5)
    c.slab(4, 12.4, 62, 31, "w3", "w5", "w1"); c.rect(5.2, 13.6, 59.6, 28.6, "g1"); c.fade(5.2, 13.6, 59.6, 28.6, 1, .35, .1)
    for i, q in enumerate((("38", "51", "27", "64", "19"), ("207", "-85", "416", "-93", "152"), ("7×48", "9×36", "6×72", "8×54", "4×97"))):
        for j, w in enumerate(q): c.text(w, 14.6 + i * 19, 17.4 + j * 4.6, 4, "s6")
        if i < 2: c.rect(8 + i * 19, 37.6, 13, .5, "s6")
    c.text("ねがいましては", 50, 39.6, 3, "o5"); c.rect(5.2, 42.2, 59.6, 1.4, "w5"); [c.rect(x, 41.7, 2.4, .6, k) for x, k in ((9, "s6"), (13, "r4"), (17, "s6"))]
    c.slab(70, 13, 22, 32, "s6", "w5", "w2"); c.text("きゅう", 81, 16, 3.2, "r3")      # 이름표를 옮겨 거는 급수표
    for j in range(6):
        c.text(("一", "二", "三", "四", "五", "六")[j], 73, 20.6 + j * 4, 2.6, "k2"); [c.slab(76 + i * 3.6, 18.9 + j * 4, 2.9, 3.3, "w6", "s6", "w3") for i in range((1, 2, 2, 4, 3, 4)[j])]
    c.save("sb_wall", .3)
    c = Canvas(40, 29, "s6", 1754, scale=S); d = c.d; c.edge(0, 0, 40, 29, "s5", "s3", .5)      # 벽보
    c.text("そろばん", 20, 6.6, 7.6, "r3"); c.text("あたまの たいそう", 20, 13.2, 3.2, "b2"); c.text("月・水・金  四時から", 20, 18.2, 3, "k2"); c.text("見学 いつでも どうぞ", 20, 22.6, 2.6, "k2"); c.ring(35, 25, 1.9, "o3", "o4"); [c.ring(x, 1.6, .6, "r3", "r4") for x in (2, 38)]; c.save("sb_bill", .3)
    c = Canvas(26, 9, "w3", 1755, scale=S); c.edge(0, 0, 26, 9, "w5", "w1", .5); c.text("くつを ぬいでね", 13, 4.7, 3, "s6"); c.save("sb_shoe", .2)
    c = Canvas(64, 32, "s6", 1757, scale=S); d = c.d      # 아이보리 칠을 한 비늘판벽
    for j in range(7): y = j * 4.571; c.rect(0, y, 64, 4.2, d.choice(("s6", "s6", "s5"))); c.rect(0, y + 3.7, 64, .5, "s4"); c.rect(0, y + 4.2, 64, .4, "s3"); [c.rect(d.uniform(0, 63), y + d.uniform(.6, 3), d.uniform(.4, 2.6), .3, d.choice(("s4", "w6", "s5"))) for _ in range(8)]; x = d.uniform(4, 60); c.rect(x, y, .3, 3.8, "s4")
    c.save("sb_clap", .35)
    c = Canvas(64, 32, "b1", 1758, scale=S); d = c.d      # 얇은 돌기와. 끝을 둥글게 잘라 비늘처럼 겹쳤다
    for j in range(8):
        for i in range(-1, 17): x = i * 4 + (j % 2) * 2; k = d.choice(("b1", "b2", "s1", "b1", "v2")); c.rect(x + .2, j * 4, 3.6, 3.2, k); c.ring(x + 2, j * 4 + 2.3, 1.7, k, k); c.rect(x + .2, j * 4, 3.6, .4, "k1"); c.rect(x + .2, j * 4 + .5, .3, 2, f"{k[0]}{int(k[1]) + 1}")
    c.save("sb_slate", .4)
    # 1층 방의 안벽: 이 교실에서 삼십 년 동안 받은 상장과 트로피, 벽에 건 옛 주판
    c = Canvas(176, 70, "w4", 1763, scale=S); d = c.d; [c.rect(x, 0, .4, 70, "w2") for x in range(0, 176, 8)]; c.fade(0, 0, 176, 26, 1, .5, 0)
    for i in range(13):
        x = 3 + i * 13.3; c.slab(x, 2.4, 11.4, 8.6, "o4", "o6", "w2"); c.rect(x + 1.1, 3.5, 9.2, 6.4, "s6"); c.rect(x + 3.2, 4.4, 5, .8, "r3"); [c.rect(x + 2.2, 6 + q * 1.1, 7, .4, "s3") for q in range(3)]; c.rect(x + 8, 7.8, 1.6, 1.6, "r3")
    for y, n in ((13, 23), (20.6, 31), (28.6, 17)):      # 긴 주판 세 자루
        w = n * 3.6; x0 = (176 - w) / 2 + (y - 20) * 1.6; c.slab(x0, y, w, 6, "w1", "w3", "k1"); c.rect(x0 + .8, y + .8, w - 1.6, 4.4, "w5"); c.rect(x0 + .8, y + 2.1, w - 1.6, .4, "k2")
        for i in range(n - 1):
            x = x0 + 2 + i * 3.5; c.rect(x + 1, y + .8, .3, 4.4, "w2"); k = d.randint(0, 4); c.rect(x, y + (1.3 if d.random() < .5 else .9), 2.4, .7, "r2"); [c.rect(x, y + (2.6 + q * .6 if q < k else 2.9 + q * .6), 2.4, .5, "r3") for q in range(4)]
    for y in (38.5, 54):      # 트로피 선반
        x = 3
        while x < 168:
            h = d.uniform(7, 12); k = d.choice(("o4", "o5", "s4", "o3")); hi = f"{k[0]}{int(k[1]) + 1}"
            if d.random() < .62: c.rect(x + 1, y + 12 - 2.4, 4, 2.4, "k2"); c.rect(x + 1.4, y + 10.3, 3.2, .7, "o4"); c.rect(x + 2.6, y + 12 - h * .6, .9, h * .6 - 2.4, k); c.ring(x + 3, y + 12 - h * .75, 2.3, k, k); c.rect(x + .8, y + 12 - h * .75 - 2, 4.5, 1.2, hi); c.rect(x + 1.8, y + 12 - h * .75 - .6, .6, 2, hi); c.rect(x + 1.2, y + 9.2, .7, 3, d.choice(("r3", "b4", "s6"))); x += 7
            elif d.random() < .6: c.slab(x, y + 4, 6.6, 8, "w5", "w6", "w2"); c.rect(x + .8, y + 4.8, 5, 6.2, "s4"); [c.ring(x + 2 + q * 1.5, y + 8 + (q % 2) * .5, .8, "s6", "s6") for q in range(3)]; c.rect(x + 1, y + 9.2, 4.4, 1.8, "b3"); x += 8.4
            else: n = d.randint(4, 7); [c.rect(x + q * 1.7, y + 5 + d.uniform(0, 1.6), 1.5, 7, d.choice(("r2", "b2", "g2", "s5", "o3"))) or 0 for q in range(n)]; x += n * 1.7 + 1.4
        c.rect(0, y + 12, 176, 1.3, "w6"); c.rect(0, y + 13.3, 176, 1.6, "w1")
    c.save("sb_prize", .35)
    # 신발장: 칸마다 벗어 둔 신
    c = Canvas(64, 56, "w3", 1759, scale=S); d = c.d; c.edge(0, 0, 64, 56, "w5", "w1", .8)
    for j in range(6):
        for i in range(8):
            x, y = 1.6 + i * 7.65, 1.6 + j * 8.9; c.rect(x, y, 7, 8, "w1"); c.fade(x, y, 7, 5, -1, .8, 0); c.rect(x, y + 8, 7, .7, "w5")
            if d.random() < .72:
                k = d.choice(("r3", "s6", "b3", "s6", "o4", "g3", "s5")); [c.rect(x + .7 + q * 3, y + 5.4, 2.6, 2.5, k) or c.rect(x + .7 + q * 3, y + 5.4, 2.6, .6, "s6") or c.rect(x + 1.2 + q * 3, y + 5.9, 1.5, .8, "k1") for q in (0, 1)]
    c.save("sb_geta", .3)


KIT = dict(frame="2e1d16", beads="8a3a26", book="e6dcc0", red="a23f2b")
def soro(f, a, b):      # 책상 위의 작은 주판
    f.stack(a, b, [(0, .05, .012), (1, .05, .012)], "frame", .0, 4, push=.0)
def flick_(t, k=0):
    """책상에 바짝 붙어 오른손으로 알을 튕기고, 답을 적는다"""
    w = keys(t, (0, 0), (.62, 0), (.70, 1), (.86, 1), (.94, 0)); q = S_(t, 14) * (1 - w); s = S_(t, 1)
    def things_(f, ends, face):
        f.limb(V(-.15, .60, .27), V(.15, .60, .27), .030, .012, "frame")
        for i in range(7): f.limb(V(-.12 + i * .04, .612, .25), V(-.12 + i * .04, .612, .29), .014, .014, "beads")
    return dict(sit=1, hip=(0, .36, -.06), feet=((-.10, .075, .16), (.10, .075, .18)), lean=.24 + .05 * w, nod=.30 + .05 * s, look=.10 * s, tilt=.05 * s, hands=((-.15, .62, .25), (.10 + .05 * s + .02 * q, .635 + .012 * q, .27 - .04 * w)), hold=[things_], blink=.20 < t < .23 or .55 < t < .58, mouth=1 if .74 < t < .84 else 0)
def raise_(t):
    """가장 먼저 풀고 손을 번쩍 든다"""
    u = keys(t, (0, 0), (.40, 0), (.47, 1), (.84, 1), (.92, 0)); q = S_(t, 12)
    d = flick_(t); b = .10 + .01 * q
    d.update(lean=.22 - .18 * u, nod=.30 - .38 * u, look=.35 * u, hands=((-.15, .62, .25), (b + .08 * u, .635 + .62 * u + .02 * q * u, .27 - .22 * u)), mouth=2 if .46 < t < .72 else 0, blink=.25 < t < .28); return d
def read_(t):
    """책을 들고 수를 읽어 내려간다. 이따금 아이들 쪽을 본다"""
    u = keys(t, (0, 0), (.45, 0), (.53, 1), (.72, 1), (.80, 0)); q = S_(t, 1)
    def book(f, ends, face):
        m = (ends[0][0] + ends[1][0]) / 2 + V(0, .04, .03); f.stack(m - V(0, .09, .03), m + V(0, .09, .04), [(0, .13, .012), (1, .13, .012)], "book", .0, 4, push=.0)
    return dict(hip=(.015 * q, .895, 0), lean=.04, nod=.24 - .22 * u, look=.10 * q - .35 * u, feet=((-.09, .075, .02), (.10, .075, .04)), hands=((-.11, 1.10, .27), (.11, 1.10, .27)), hold=[book], blink=.16 < t < .19 or .60 < t < .63, mouth=1 if int(t * 16) % 2 and u < .5 else 0)
def rail_(t):
    """툇마루 난간의 커다란 알을 두 손으로 번갈아 민다"""
    a = S_(t, 2) * .5 + .5; b = 1 - a
    return dict(hip=(.02 * S_(t, 2), .80, -.04), lean=.30, nod=.34 + .04 * S_(t, 4), look=.12 * S_(t, 2), feet=((-.11, .075, .0), (.12, .075, -.10)), hands=((-.16, .84 + .10 * a, .34), (.17, .84 + .10 * b, .34)), blink=.30 < t < .33 or .74 < t < .77, mouth=1 if .48 < t < .62 else 0)
def wave_(t):
    """난간에 기대 지나가는 전철을 보고 손을 흔든다"""
    u = keys(t, (0, 0), (.30, 0), (.38, 1), (.80, 1), (.90, 0)); q = S_(t, 8)
    return dict(hip=(.01 * S_(t, 1), .80, -.02), lean=.20 - .10 * u, nod=.05 - .05 * u, look=-.25 + .15 * u, feet=((-.10, .075, .02), (.11, .075, -.04)), hands=((-.15, .98, .26), (.15 + .10 * u + .07 * q * u, .98 + .52 * u, .26 - .10 * u)), blink=.20 < t < .23, mouth=2 if .40 < t < .76 else 0)
CAST = {
    "sb_kid": dict(colors=C("dfaa84", "231c1c", "b9c4b4", "46566a", "e8e4da", **KIT), top="tee", low="pants", hair="short", tall=.74, fat=.9, head=1.07, sleeve="short", seed=1760),
    "sb_miss": dict(colors=C("e4b692", "2a1e1c", "c9a24a", "5a3a44", "e8e4da", **KIT), top="tee", low="pants", hair="bob", fem=True, face="soft", tall=.76, fat=.88, head=1.06, sleeve="short", seed=1761),
    "sb_sensei": dict(colors=C("cf9c78", "8f8a84", "d8d2c0", "4a4038", "2e2a28", over="6a5a48", trim="4e4236", **KIT), top="shirt", low="pants", hair="short", old=1, tall=.97, fat=1.0, sleeve="roll", glasses="3a3230", seed=1762)}
CLIPS = {"sb_kid_flick": ("sb_kid", flick_, 32, 8, 16), "sb_miss_raise": ("sb_miss", raise_, 32, 7, 16), "sb_kid_rail": ("sb_kid", rail_, 32, 8, 16), "sb_miss_wave": ("sb_miss", wave_, 32, 8, 16), "sb_sensei_read": ("sb_sensei", read_, 32, 6, 16)}


def draw(): things()
