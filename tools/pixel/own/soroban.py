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
CAST = {
    "sb_kid": dict(colors=C("dfaa84", "231c1c", "b9c4b4", "46566a", "e8e4da", **KIT), top="tee", low="pants", hair="short", tall=.74, fat=.9, head=1.07, sleeve="short", seed=1760),
    "sb_miss": dict(colors=C("e4b692", "2a1e1c", "c9a24a", "5a3a44", "e8e4da", **KIT), top="tee", low="pants", hair="bob", fem=True, face="soft", tall=.76, fat=.88, head=1.06, sleeve="short", seed=1761),
    "sb_sensei": dict(colors=C("cf9c78", "8f8a84", "d8d2c0", "4a4038", "2e2a28", over="6a5a48", trim="4e4236", **KIT), top="shirt", low="pants", hair="short", old=1, tall=.97, fat=1.0, sleeve="roll", glasses="3a3230", seed=1762)}
CLIPS = {"sb_kid_flick": ("sb_kid", flick_, 32, 8, 16), "sb_miss_raise": ("sb_miss", raise_, 32, 7, 16), "sb_sensei_read": ("sb_sensei", read_, 32, 6, 16)}


def draw(): things()
