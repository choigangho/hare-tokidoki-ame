"""의원 동쪽의 텃밭(QuietPlot.gd)의 그림. 유월 말, 장마가 그친 뒤의 밭이다. 잎은 한 장씩 그려 게임에서 줄기에 붙이고, 열매는 둥근 것을 따로 깎는다."""
import math
import numpy as np
from brush import CLEAR, Canvas, STEP
from own.family import poly, S
from people import C, V, S_, keys


def lit(c, name, much=130):
    """저녁 볕이 비쳐 나는 잎. 그늘에서도 푸른빛이 남는다"""
    c.g[c.a != CLEAR] = much; c.save(name, .1)


def leaves():
    def veins(c, x, y0, y1, k, n=3, w=1.6):
        c.line(x, y0, x, y1, k, None, .3)
        for i in range(n): y = y0 + (y1 - y0) * (.25 + .22 * i); c.line(x, y, x - w, y - 1., k, None, .22); c.line(x, y, x + w, y - 1., k, None, .22)
    c = Canvas(8, 10, None, 1001, scale=S)      # 토마토: 잔잎이 어긋나게 달린 긴 잎
    c.line(4, 10, 4, 2, "g2", None, .35)
    for x, y, r in ((4, 1.8, 1.5), (2, 3.6, 1.3), (6.1, 4.1, 1.3), (1.8, 6.2, 1.4), (6.2, 6.8, 1.3), (3, 8, .8)): poly(c, [(x, y - r * 1.2), (x + r * .8, y - r * .1), (x + r * .5, y + r), (x, y + r * .7), (x - r * .6, y + r), (x - r * .8, y)], "g3"); c.line(x, y - r * .8, x, y + r * .6, "g4", None, .25)
    lit(c, "gd_ltom")
    c = Canvas(8, 8, None, 1002, scale=S); poly(c, [(4, 7.8), (1.6, 7), (.3, 4.6), (1.4, 3.6), (1.2, 1.6), (3, 1.7), (4, .2), (5, 1.7), (6.8, 1.6), (6.6, 3.6), (7.7, 4.6), (6.4, 7)], "g3"); veins(c, 4, 7.4, .9, "g5", 3, 2.4); lit(c, "gd_lvine")      # 오이: 모가 난 넓은 잎
    c = Canvas(7, 9, None, 1003, scale=S); poly(c, [(3.5, 8.8), (1.2, 7), (.3, 4.4), (1.6, 1.8), (3.5, .2), (5.4, 1.8), (6.7, 4.4), (5.8, 7)], "g3"); veins(c, 3.5, 8.6, 1, "v4", 3, 1.9); lit(c, "gd_lnas")      # 가지: 자줏빛 잎맥
    c = Canvas(6, 6, None, 1004, scale=S)      # 완두: 둥근 잎이 마주 난다
    for x, y in ((1.7, 3.8), (4.3, 3.8), (3, 1.6)): poly(c, [(x, y - 1.5), (x + 1.3, y), (x, y + 1.5), (x - 1.3, y)], "g4"); c.line(x, y - 1, x, y + 1, "g5", None, .2)
    c.line(3, 6, 3, 2.4, "g3", None, .25); lit(c, "gd_lpea")
    c = Canvas(2.4, 7, None, 1005, scale=S); poly(c, [(1.2, .2), (2.1, 1.6), (2.2, 4.6), (1.2, 6.8), (.3, 4.6), (.3, 1.6)], "g4"); [c.ring(1.2, 1.9 + i * 1.1, .4, "g5", "g5") for i in range(4)]; lit(c, "gd_pod")      # 꼬투리
    c = Canvas(3, 3, None, 1006, scale=S); [c.ring(1.5 + math.cos(a) * .8, 1.5 + math.sin(a) * .8, .6, "o5", "o5") for a in np.linspace(0, 5.02, 5)]; c.ring(1.5, 1.5, .4, "o3", "o3"); lit(c, "gd_bloom")
    c = Canvas(3, 16, None, 1007, scale=S); c.line(1.5, 16, 1.2, 5, "g3", None, .7); c.line(1.2, 5, 2.4, .6, "g4", None, .5); lit(c, "gd_lnegi")      # 양파 줄기


def skins():
    for n, k, hi in (("red", "r3", "r4"), ("orange", "o3", "o4"), ("green", "g4", "g5"), ("nasu", "v1", "v3"), ("cuke", "g2", "g3"), ("potato", "w5", "w6"), ("onion", "o3", "o4")):
        c = Canvas(12, 12, k, 1010, scale=S); c.rect(0, 0, 12, 4, hi); c.save("gd_" + n, .3)
    c = Canvas(96, 48, "w2", 1020, scale=S); d = c.d      # 비 뒤의 물기 있는 두둑 흙
    for _ in range(70): x, y = d.uniform(0, 93), d.uniform(0, 47); c.rect(x, y, d.uniform(.8, 2.4), .8, d.choice(["w3", "w3", "k3"]))
    c.save("gd_soil", .3)
    c = Canvas(128, 128, "s4", 1019, scale=S // 2); d = c.d      # 밟아 다진 밭길. 짚을 깔아 질지 않다
    for _ in range(420): x, y, a, l = d.uniform(0, 124), d.uniform(2, 126), d.uniform(-.5, .5), d.uniform(2, 6); c.line(x, y, x + l * math.cos(a), y + l * math.sin(a), d.choice(["w5", "w5", "s5", "w4", "o5"]), None, .5)
    c.save("gd_path", .3)
    c = Canvas(96, 40, "s3", 1021, scale=S); d = c.d      # 헛간의 널. 비바람에 희게 바랬다
    for i in range(12): x = i * 8; c.rect(x, 0, .5, 40, "s1"); c.rect(x + .5, 0, .4, 40, "s4"); [c.rect(x + d.uniform(1.5, 6), d.uniform(0, 30), .35, d.uniform(4, 10), "s2") for _ in range(2)]
    c.rect(0, 5, 96, .5, "s2"); c.rect(0, 35, 96, .5, "s2"); c.save("gd_board", .1)
    c = Canvas(48, 30, "b3", 1022, scale=S)      # 빗물 받는 파란 통
    for y in (7, 15, 23): c.rect(0, y, 48, 1, "b4"); c.rect(0, y + 1, 48, .6, "b2")
    c.rect(0, 0, 48, 1.4, "b4"); c.save("gd_drum", .1)
    c = Canvas(48, 20, "o4", 1023, scale=S); [c.rect(0, y, 48, .35, "o3") for y in range(0, 20, 1)]; [c.rect(x, 0, .35, 20, "w5") for x in (12, 24, 36)]; c.rect(0, 0, 48, .9, "g2"); c.rect(0, 19, 48, 1, "g2"); c.save("gd_mat", .1)      # 평상의 돗자리
    c = Canvas(15, 15, None, 1024, scale=S)      # 밀짚모자를 위에서
    for r, k in ((7.2, "o4"), (5.6, "o5"), (4.0, "o4"), (3.7, "r2"), (3.1, "o5"), (1.6, "o4")): c.ring(7.5, 7.5, r, k, k, None, r)
    c.save("gd_hat", .3)
    c = Canvas(2, 6, "s6", 1025, scale=S); c.g[:] = 90; c.rect(0, 0, .5, 6, "s5"); c.save("gd_tape0", 0)      # 새 쫓는 반짝이 줄의 앞뒤
    c = Canvas(2, 6, "r3", 1026, scale=S); c.rect(0, 0, .5, 6, "r4"); c.save("gd_tape1", 0)
    c = Canvas(32, 32, None, 1027, scale=S); [(c.line(x, 0, x, 32, "s5", None, .22), c.line(0, x, 32, x, "s5", None, .22)) for x in np.arange(.5, 32, 4)]; c.save("gd_net", .1)
    c = Canvas(24, 12, "o4", 1028, scale=S); c.edge(0, 0, 24, 12, "o5", "w3", .5); c.rect(0, 3.7, 24, .6, "w3"); c.rect(0, 7.7, 24, .6, "w3"); c.save("gd_crate", .2)


def tags():
    """집마다 손으로 쓴 이름표. 글씨도 색도 저마다 다르다"""
    for n, (a, b, k) in enumerate((("みなせ医院", "トマト", "r2"), ("藤井", "きゅうり", "g1"), ("おおの", "なす", "v1"), ("まえだ", "じゃがいも", "w1"), ("ゆいの", "えんどう", "g1"), ("くぼ", "たまねぎ", "o1"))):
        c = Canvas(13, 9, "s6", 1030 + n, scale=6); c.edge(0, 0, 13, 9, "s6", "s4", .3)
        c.text(a, 6.4 + (n % 3 - 1) * .3, 2.8, 2.5 if len(a) > 3 else 3.2, "k1"); c.text(b, 6.6 - (n % 2) * .5, 6.4, 2.5, k); c.save("gd_tag%d" % n, .1)


# --- 토마토를 묶어 주는 이웃 노인 --------------------------------------------------
def straw(c, X):
    f = X.face; c.part("hat2"); c.loft(f(0, .745, 0), f(0, .80, -.01), [(0, .205, .215, 0), (.5, .15, .16, 0), (1, .098, .112, 0)], X.fwd, "straw", amp=.003, freq=9)
    c.loft(f(0, .79, -.01), f(0, 1.04, -.02), [(0, .097, .111, 0), (.7, .088, .10, 0), (1, .04, .05, 0)], X.fwd, "straw", amp=.002, freq=9); c.loft(f(0, .80, -.01), f(0, .85, -.012), [(0, .101, .115, 0), (1, .099, .113, 0)], X.fwd, "rib", amp=.0, freq=4)


def tie(t):
    """버팀대에 줄기를 끈으로 묶고, 잘 익은 것 하나를 따서 돌려 본 뒤 앞치마 주머니에 넣는다"""
    p = keys(t, (0, 0), (.50, 0), (.58, 1), (.64, 1), (.72, 0)); e = keys(t, (0, 0), (.64, 0), (.72, 1), (.86, 1), (.92, 0)); q = keys(t, (0, 0), (.86, 0), (.91, 1), (.95, 0)); w = (1 - p) * (1 - e) * (1 - q); a = math.tau * t * 7
    r = V(.05 + .035 * math.cos(a) * w, 1.20 + .03 * math.sin(a) * w - .34 * p + .06 * e - .36 * q, .43 + .02 * math.sin(a) * w - .06 * e - .22 * q); l = V(-.05 - .035 * math.cos(a) * w, 1.23 + .03 * math.cos(a) * w, .42)
    def ripe(f, ends, face):
        if .60 < t < .91: h = ends[1][0]; f.limb(h + V(-.01, .035, .045), h + V(-.008, .032, .05), .036, .036, "tom", push=.03)
    return dict(hip=(0, .90 - .05 * p, 0), lean=.12 + .20 * p, nod=.12 + .28 * p + .16 * e, look=.12 * e, hands=(tuple(l), tuple(r)), hold=[ripe], feet=((-.12, .075, .02), (.13, .075, -.05)), blink=.32 < t < .335)


KIT = dict(straw="d9b56c", rib="7c3a34", tom="c4402c")
CAST = {"gd_elder": dict(colors=C("cf9870", "b9b4ac", "7f94a0", "5a5648", "3a4034", over="55624a", trim="444f3c", **KIT), top="shirt", low="pants", over="apron", hair="side", sleeve="roll", wear=straw, tall=.95, seed=1041)}
CLIPS = {"gd_elder_tie": ("gd_elder", tie, 48, 7, 16)}


def draw(): leaves(); skins(); tags()
