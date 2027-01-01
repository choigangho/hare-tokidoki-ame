"""흰 이층집(homes/B2396.gd)에 사는 浅海 부부의 살림. 축제에 나갈 금붕어를 길러 온 집이다. 마당의 물그릇과 금붕어, 수련, 뜰채,
대문의 나무 간판, 바람을 먹는 금붕어 깃발, 할머니가 종이를 붙이는 뜰채(포이). 이름은 gf_ 로 시작한다."""
import math
import numpy as np
from brush import CLEAR, Canvas, STEP
from own.family import poly, S
from own.tea import KNEEL
from own.white import CAST as HOME
from people import V, keys


def lit(c, name, much=130): c.g[c.a != CLEAR] = much; c.save(name, .1)


def fish():
    """위에서 본 금붕어. 머리가 왼쪽이고 꼬리가 넓게 퍼진다"""
    for n, (body, spot, fin, back) in enumerate((("r4", "r5", "o4", "r3"), ("s6", "r4", "s5", "s5"), ("o4", "o5", "o5", "r4"), ("k1", "k2", "k2", "k0"))):
        c = Canvas(9, 6, None, 1210 + n, scale=S)
        poly(c, [(5, 3), (7, .5), (8.8, .2), (7.6, 3), (8.8, 5.8), (7, 5.5)], fin); [c.line(5.6, 3, 8.4, 3 + k, back, None, .2) for k in (-2.2, -1, 1, 2.2)]
        poly(c, [(3, 1.6), (3.8, .5), (4.4, 1.6)], fin); poly(c, [(3, 4.4), (3.8, 5.5), (4.4, 4.4)], fin)
        poly(c, [(.3, 3), (1.1, 1.7), (2.8, 1.1), (4.6, 1.7), (6, 3), (4.6, 4.3), (2.8, 4.9), (1.1, 4.3)], body); c.line(1.6, 3, 5.4, 3, spot if n != 1 else "s6", None, .9)
        if n == 1: c.ring(2.6, 2.4, .9, "r4", "r4"); c.ring(4.4, 3.5, .8, "r4", "r4"); c.ring(1.1, 3.2, .5, "o4", "o4")
        for y in (1.9, 4.1): c.ring(1.2, y, .35 if n != 3 else .6, "k0", "k0")
        lit(c, f"gf_fish{n}", 170)
    for n, k in enumerate(("r4", "o4", "s6")):      # 옆에서 본 금붕어: 유리 수조에서 헤엄친다
        c = Canvas(10, 7, None, 1216 + n, scale=S); f = ("o4", "o5", "r4")[n]
        poly(c, [(6, 3.4), (8.6, .6), (9.8, 1.2), (8.6, 3.6), (9.8, 6.4), (8, 6)], f); poly(c, [(2.6, 1.6), (4, .2), (5.8, 1.8)], f); poly(c, [(3, 5), (3.6, 6.6), (4.6, 5)], f)
        poly(c, [(.3, 3.4), (1.6, 1.8), (3.6, 1.2), (5.8, 2.2), (6.8, 3.4), (5.8, 4.8), (3.6, 5.6), (1.6, 5)], k); c.line(2, 2.4, 5, 2.2, "o6", None, .5); c.ring(1.7, 3, .5, "k0", "k0"); lit(c, f"gf_side{n}", 200)


def water():
    c = Canvas(64, 64, "b2", 1220, scale=S); d = c.d      # 물낯. 저녁 하늘이 비치고 바닥의 이끼가 어둡게 보인다
    for _ in range(90): c.ring(d.uniform(0, 64), d.uniform(0, 64), d.uniform(1, 4), "b1", d.choice(["b1", "b1", "k2", "g1"]))
    for _ in range(70): x, y, w = d.uniform(-4, 60), d.uniform(0, 63), d.uniform(3, 13); c.rect(x, y, w, .7, d.choice(["b4", "b3", "o4", "p3", "b4"]))
    for _ in range(40): x, y = d.uniform(0, 60), d.uniform(0, 63); c.rect(x, y, d.uniform(1, 4), .5, d.choice(["s6", "o5", "b5"]))
    lit(c, "gf_water", 90)
    c = Canvas(48, 32, "b3", 1221, scale=S); d = c.d      # 불 켠 유리 수조의 속
    c.fade(0, 0, 48, 12, 1, .9, 0); c.rect(0, 28, 48, 4, "t3"); [c.ring(d.uniform(0, 48), d.uniform(28, 32), d.uniform(.5, 1.2), "t2", d.choice(["t4", "s4", "t3", "w4"])) for _ in range(70)]
    for x in (5, 8, 11, 36, 40, 43): [c.line(x + math.sin(i * .7 + x) * 1.2, 28 - i * 1.5, x + math.sin(i * .7 + .7 + x) * 1.2, 26.5 - i * 1.5, d.choice(["g4", "g3", "g5"]), None, 1.1) for i in range(int(d.uniform(9, 16)))]
    [c.ring(25 + math.sin(i) * .6, 26 - i * 2.2, .6, "s6", None, None, .3) for i in range(11)]; c.rect(0, 1.6, 48, .8, "s6"); lit(c, "gf_tank", 235)
    c = Canvas(12, 12, None, 1222, scale=S)      # 수련 잎
    c.ring(6, 6, 5.4, "g2", "g3"); c.a[(lambda y, x: (x > 6 * S) & (np.abs(y - 6 * S) < (x - 6 * S) * .32))(*np.mgrid[0:c.a.shape[0], 0:c.a.shape[1]])] = CLEAR
    [c.line(6, 6, 6 + 4.8 * math.cos(a), 6 + 4.8 * math.sin(a), "g4", None, .3) for a in np.linspace(.6, 5.7, 9)]; lit(c, "gf_pad", 110)
    c = Canvas(10, 8, None, 1223, scale=S)      # 수련 꽃
    for a, l, k in ((-1.2, 4.6, "p2"), (1.2, 4.6, "p2"), (-.75, 5.2, "p3"), (.75, 5.2, "p3"), (-.35, 5.6, "s6"), (.35, 5.6, "s6"), (0, 5.9, "s6")): x, y = 5 + math.sin(a) * l, 7.4 - math.cos(a) * l; m = ((5 + x) / 2, (7.4 + y) / 2); poly(c, [(5, 7.6), (m[0] - .9, m[1]), (x, y), (m[0] + .9, m[1])], k)
    c.ring(5, 6, .9, "o5", "o5"); lit(c, "gf_lily", 150)


def things():
    for n, k in enumerate(("b", "s", "w")):      # 물그릇의 겉: 푸른 유약, 잿빛 돌, 삼나무 널
        c = Canvas(64, 20, k + "3", 1230 + n, scale=S); d = c.d
        if n == 0: c.fade(0, 0, 64, 9, 1, .8, 0); [c.line(x, 0, x + d.uniform(-1, 1), d.uniform(5, 15), d.choice(["b5", "b4", "b2"]), None, d.uniform(.5, 1.4)) for x in np.arange(0, 64, 1.5)]; c.rect(0, 0, 64, 1.4, "b5"); c.rect(0, 17, 64, 3, "b1")
        elif n == 1: [c.rect(d.uniform(0, 63), d.uniform(0, 19), d.uniform(.5, 2), .7, d.choice(["s4", "s2", "s4", "g2"])) for _ in range(420)]; c.rect(0, 0, 64, 1.2, "s5"); [c.rect(d.uniform(0, 62), 20 - abs(d.gauss(0, 3)), 2, .8, "g2") for _ in range(90)]
        else: [c.rect(x, 0, 7.5, 20, d.choice(["w3", "w4", "w3"])) for x in range(0, 64, 8)]; [c.rect(x - .3, 0, .6, 20, "w1") for x in range(0, 64, 8)]; [c.line(d.uniform(0, 64), d.uniform(0, 20), d.uniform(0, 64), d.uniform(0, 20), "w2", None, .1) for _ in range(3)]; c.rect(0, 3.5, 64, 1.6, "k2"); c.rect(0, 14.5, 64, 1.6, "k2"); c.rect(0, 3.5, 64, .4, "s3")
        c.save(f"gf_bowl{n}", .6)
    c = Canvas(22, 44, "w4", 1234, scale=S)      # 대문 옆의 나무 간판
    [c.line(x, 0, x + c.d.uniform(-1, 1), 44, c.d.choice(["w3", "w5"]), None, .4) for x in np.arange(1, 22, 1.7)]; c.text("金", 11, 10.5, 13, "k1", bold=.5); c.text("魚", 11, 23.5, 13, "k1", bold=.5)
    poly(c, [(4, 36), (6.5, 33.2), (11, 32.6), (14, 35), (17.5, 32), (18.6, 32.6), (17, 36), (18.6, 40), (17.5, 40.4), (14, 37.4), (11, 39.6), (6.5, 39)], "r3"); c.ring(7, 35.2, .7, "s6", "k0"); c.edge(0, 0, 22, 44, "w6", "w2", .9); c.save("gf_sign", .4)
    c = Canvas(40, 15, None, 1235, scale=S)      # 금붕어 바람 깃발: 입이 왼쪽
    poly(c, [(0, 2.6), (9, 1), (20, 1.6), (27, 5), (39, .4), (35.6, 7.5), (39, 14.6), (27, 10), (20, 13.4), (9, 14), (0, 12.4)], "r4"); poly(c, [(0, 9), (9, 9.8), (20, 9.6), (27, 8.4), (20, 13), (9, 13.6), (0, 12.2)], "o4")
    for i in range(3): [c.ring(10 + i * 4.6, 3.6 + j * 2.9, 1.5, "o5", None, None, .4) for j in range(3)]
    [c.line(28, 7.5, 38, y, "o5", None, .5) for y in (2, 5, 10, 13)]; c.ring(5, 5.4, 2, "k0", "s6"); c.ring(5, 5.4, .8, "k0", "k0"); c.rect(0, 2.6, .9, 9.8, "s6"); lit(c, "gf_flag", 120)
    c = Canvas(20, 20, None, 1236, scale=S)      # 뜰채의 그물
    c.ring(10, 10, 9, "k2", None, None, 1.3); m = (lambda y, x: np.hypot(x - 10 * S, y - 10 * S) < 8.4 * S)(*np.mgrid[0:c.a.shape[0], 0:c.a.shape[1]])
    for i in np.arange(1, 20, 1.5): c.line(i, 1, i, 19, "b5", None, .25); c.line(1, i, 19, i, "b5", None, .25)
    yy, xx = np.mgrid[0:c.a.shape[0], 0:c.a.shape[1]]; c.a[np.hypot(xx - 10 * S, yy - 10 * S) > 9.8 * S] = CLEAR; c.save("gf_net", .1)
    for n, k in enumerate(("p3", "b5", "g5")):      # 종이를 붙인 포이
        c = Canvas(6, 10, None, 1237 + n, scale=S); c.line(3, 5, 3, 9.8, k, None, .9); c.ring(3, 3, 2.7, k, "s6", None, .7); lit(c, f"gf_poi{n}", 120)
    c = Canvas(30, 22, "s6", 1240, scale=S); c.edge(0, 0, 30, 22, "o4", "w3", 1.2); c.text("賞状", 15, 4.6, 5, "k1"); [c.rect(5 + i * 2.6, 8.5, .6, 8 - (i % 3), "k2") for i in range(8)]; c.rect(22.5, 14, 3.4, 3.4, "r3"); c.save("gf_prize", .1)
    c = Canvas(20, 26, "s6", 1241, scale=S); c.rect(0, 0, 20, 5.4, "b2"); c.text("えさ", 10, 2.8, 4, "s6"); [c.rect(2, 8 + i * 3, 11 + (i * 5) % 6, .7, "k2") for i in range(5)]; c.ring(15, 21.6, 2.4, "r3", None, None, .7); c.edge(0, 0, 20, 26, "s6", "s3", .5); c.save("gf_note", .1)
    c = Canvas(16, 24, "o5", 1242, scale=S); c.rect(0, 0, 16, 5, "r3"); c.text("金魚", 8, 2.6, 4.2, "s6"); poly(c, [(3, 14), (6, 11.4), (9.4, 14), (13, 11), (12, 14.4), (13, 18), (9.4, 15.2), (6, 17.4)], "r4"); c.text("のえさ", 8, 21, 3.6, "k1"); c.edge(0, 0, 16, 24, "o6", "o3", .6); c.save("gf_food", .2)


def poi_(f, ends, face):
    h = ends[0][0]; c = h + V(.01, .035, .085); f.limb(h, h + V(.005, .02, .045), .006, .006, "stick"); f.stack(c, c + V(0, .008, .002), [(0, .048, .048), (1, .048, .048)], "dish")
def brush_(f, ends, face): h = ends[1][0]; f.limb(h + V(0, .05, -.02), h + V(-.015, -.03, .03), .006, .005, "stick")
def paste(t):
    """포이의 테에 풀을 돌려 바르고 종이를 눌러 붙인 뒤, 옆의 쟁반에 놓고 마당의 물그릇을 본다"""
    a = t * math.tau * 5; w = keys(t, (0, 1), (.62, 1), (.68, 0), (.94, 0), (1, 1)); g = keys(t, (0, 0), (.64, 0), (.72, 1), (.80, 1), (.86, 0)); far = keys(t, (0, 0), (.80, 0), (.86, 1), (.95, 1), (1, 0))
    return dict(KNEEL, lean=.13 - .05 * far, nod=.34 - .30 * far, look=.42 * far - .18 * g, hands=((-.05 - .10 * g, .46 - .05 * g, .27), (.035 + .035 * math.cos(a) * w, .505 + .012 * math.sin(a * 2) * w, .33 + .03 * math.sin(a) * w)), hold=[poi_, brush_], blink=.22 < t < .25 or .88 < t < .91)


CAST = {"whitegran": HOME["whitegran"]}
CLIPS = {"whitegran_poi": ("whitegran", paste, 48, 6, 16)}


def draw(): fish(); water(); things()
