"""비탈의 가정집(한적한 자리)에서 쓰는 그림과 식구들. 장마가 갠 6월 끝 저녁.
널어 둔 교복 웃옷과 체육복, 할머니의 텃밭(토마토, 오이, 가지), 나팔꽃 화분, 처마의 양파, 발, 대비, 세탁기."""
import math
import numpy as np
from people import C, V, S_, keys, walk, walk_bag
from brush import CLEAR, Canvas, STEP
from own.dagashi import shape

S = 6      # 1 m 에 192점. 한 칸(1)은 1/32 m


def poly(c, pts, k, light=None):
    m = shape(c, pts); c.a[m] = STEP[k]; return m


def garment(name, w, h, pts, k, dark, light, folds=5, more=None):
    c = Canvas(w, h, None, len(name) * 77, scale=S); m = poly(c, pts, k); d = c.d
    for i in range(folds):      # 위에서 아래로 벌어지는 주름
        x = w * (.2 + .6 * (i + .5) / folds) + d.uniform(-.6, .6); x2 = x + (x - w / 2) * .22
        for off, col in ((0, dark), (.35, light)):
            q = c.a.copy(); c.line(x + off, h * d.uniform(.18, .4), x2 + off, h * .97, col, None, .34); c.a[~m] = q[~m]
    if more: more(c, m)
    return c


def wash():
    tee = lambda w, h, s=4.6: [(w * .36, .8), (w * .64, .8), (w * .80, 1.8), (w - .3, 7), (w - s, 8.6), (w - s, h - .5), (s, h - .5), (s, 8.6), (.3, 7), (w * .20, 1.8)]
    def shirt(c, m):      # 교복 웃옷: 깃, 단추, 가슴 주머니, 옷걸이
        w = 20; c.line(10, .4, 10, 21, "s4", None, .3); [c.rect(9.8, y, .5, .5, "b4") for y in range(5, 21, 3)]; poly(c, [(7, .8), (10, 3.6), (8.2, 4.4), (6.4, 1.6)], "s6"); poly(c, [(13, .8), (10, 3.6), (11.8, 4.4), (13.6, 1.6)], "s6"); c.line(8.2, 4.4, 10, 3.6, "s3", None, .2); c.line(11.8, 4.4, 10, 3.6, "s3", None, .2)
        c.edge(12, 7, 2.8, 3.2, "s6", "s3", .2); c.line(12, 7.6, 14.8, 7.6, "s4", None, .2)
    c = garment("fy_shirt", 20, 22, tee(20, 22), "s6", "b5", "s6", 5, shirt); c.save("fy_shirt", .3)
    def gym(c, m):        # 체육복: 남색 테두리와 가슴의 이름표
        c.rect(8, .8, 4, .9, "b2"); [c.line(x0, y0, x1, y1, "b2", None, .8) for x0, y0, x1, y1 in ((.6, 6.6, 4.2, 8.2), (19.4, 6.6, 15.8, 8.2))]; c.rect(6.8, 6.6, 6.4, 3.4, "s6"); c.edge(6.8, 6.6, 6.4, 3.4, "b3", "b2", .2); c.text("藤井", 10, 8.3, 2.6, "b1")
    c = garment("fy_gym", 20, 21, tee(20, 21), "s5", "s4", "s6", 4, gym); c.save("fy_gym", .3)
    def tank(c, m): c.line(5, 16, 15, 16.4, "s4", None, .2)
    c = garment("fy_tank", 17, 21, [(4.6, .5), (6.2, .5), (6.6, 4.4), (10.4, 4.4), (10.8, .5), (12.4, .5), (13, 6), (15, 8), (15, 20.5), (2, 20.5), (2, 8), (4, 6)], "s6", "s4", "s6", 4, tank); c.save("fy_tank", .3)
    c = Canvas(17, 18, None, 811, scale=S); m = poly(c, [(3.4, .6), (13.6, .6), (16.6, 17.4), (.4, 17.4)], "b2")      # 주름치마
    for i in range(9): x = 3.6 + i * 1.2; x2 = .8 + i * 1.95; c.line(x, 2, x2, 17.2, "b0", None, .3); c.line(x + .4, 2, x2 + .5, 17.2, "b3", None, .25)
    c.rect(3.3, .6, 10.4, 1.3, "b1"); c.save("fy_skirt", .3)
    c = Canvas(17, 11, None, 812, scale=S); m = poly(c, [(2.6, .4), (14.4, .4), (16.6, 10.4), (9.4, 10.6), (8.5, 5), (7.6, 10.6), (.4, 10.4)], "b2"); c.rect(2.5, .4, 12, 1, "s5"); c.line(1.4, 9.6, 2.9, 1.4, "s6", None, .4); c.line(15.6, 9.6, 14.1, 1.4, "s6", None, .4); c.line(8.5, 1.6, 8.5, 5, "b0", None, .25); c.save("fy_shorts", .3)
    c = Canvas(26, 30, None, 813, scale=S)                                                            # 할머니의 흰 앞치마(갓포기)
    m = poly(c, [(9, .8), (17, .8), (20, 2), (25.6, 13), (22, 15), (19.6, 11), (20.6, 29.4), (5.4, 29.4), (6.4, 11), (4, 15), (.4, 13), (6, 2)], "s6"); [c.line(x, 6 + x % 3, x + (x - 13) * .2, 29, "s4", None, .3) for x in (8, 10.4, 13, 15.6, 18)]; c.rect(9, .8, 8, .7, "s4"); c.edge(8.4, 17, 4, 4.4, "s6", "s4", .2); c.save("fy_kappo", .3)
    c = Canvas(20, 19, None, 814, scale=S); d = c.d                                                    # 집게 걸이의 양말과 손수건
    c.line(10, 0, 10, 2.4, "s4", None, .3); [c.line(10, .4, x, 3, "b4", None, .2) for x in (1, 6, 14, 19)]; c.rect(.6, 2.8, 18.8, .7, "b4"); c.rect(.6, 3.3, 18.8, .3, "b2")
    for i, (x, k, l) in enumerate(((1, "s6", 9), (3.4, "s6", 9), (6, "k2", 8), (8.4, "k2", 8), (11, "p1", 7), (13.4, "p1", 7), (16, "t4", 6))):
        c.rect(x + .5, 3.2, .6, 1.4, ("o4", "t4", "r3")[i % 3])
        if i == 6: c.rect(x - .4, 4.4, 3.6, 5.4, k); c.edge(x - .2, 4.6, 3.2, 5, "s6", "t3", .2); continue
        c.rect(x, 4.4, 1.9, l, k); c.rect(x, 4.4 + l - 2, 3., 2., k); c.rect(x, 4.4, 1.9, .8, {"s6": "b3", "k2": "s3", "p1": "r3"}[k]); c.line(x + 1.7, 5.4, x + 1.7, 3 + l, {"s6": "s4", "k2": "k0", "p1": "p0"}[k], None, .2)
    c.save("fy_socks", .3)


def leafy(c, x, y, r, ks, n=1):
    d = c.d
    for _ in range(n):
        a = d.uniform(0, 6.28); u, v = math.cos(a) * r, math.sin(a) * r * .8; k = d.choice(ks)
        p = [(x + u, y + v), (x - v * .5, y + u * .5), (x - u * .8, y - v * .8), (x + v * .5, y - u * .5)]; poly(c, p, k); c.line(x - u * .6, y - v * .6, x + u * .7, y + v * .7, "g5" if k != "g1" else "g3", None, .18)


def garden():
    for n in range(2):      # 토마토: 대나무 버팀대를 타고 오른 줄기, 아래부터 익는다
        c = Canvas(18, 46, None, 830 + n, scale=S); d = c.d; c.rect(8.5, 0, .9, 46, "o3"); c.rect(9.1, 0, .3, 46, "o1"); [c.rect(8.4, y, 1.1, .3, "w2") for y in range(4, 46, 6)]
        x = 9.
        for y in range(45, 5, -1): x = 9 + 1.1 * math.sin(y * .4 + n); c.rect(x, y, .6, 1.1, "g2")
        for y in range(40, 4, -3):
            for s in (-1, 1): q = d.uniform(3, 6.4) * (.55 + .45 * min(1, (y - 2) / 14)); c.line(9, y, 9 + s * q, y - 1.4, "g2", None, .3); leafy(c, 9 + s * q, y - 1.2, 2.3, ["g2", "g3", "g3", "g4"], 2); leafy(c, 9 + s * q * .5, y, 1.8, ["g1", "g2", "g3"], 2)
        for y, k in ((36, "r3"), (33.6, "r3"), (29, "r3"), (26, "o3"), (21, "o4"), (16, "g4"), (12, "g4")):
            for i in range(2): X = 9 + (-1) ** (int(y) + i) * d.uniform(1.4, 4); r = 1.25 if y > 14 else .8; c.ring(X, y, r, k, k); c.rect(X - .6, y - .7, .5, .4, {"r3": "r5", "o3": "o5", "o4": "o5", "g4": "g5"}[k]); c.rect(X - .5, y - r - .1, 1, .3, "g2")
        for y in (8, 10): c.rect(9 + d.uniform(-4, 4), y, .8, .6, "o5")
        c.save(f"fy_tomato{n}", .3)
    c = Canvas(44, 46, None, 833, scale=S); d = c.d      # 오이: 그물에 붙은 넝쿨
    [c.line(x, 1, x, 46, "s4", None, .17) for x in range(1, 44, 4)]; [c.line(0, y, 44, y, "s4", None, .17) for y in range(2, 46, 4)]
    for x0 in (5, 14, 24, 34, 40):
        x = x0; top = d.randint(3, 13)
        for y in range(45, top, -1): x += d.uniform(-.5, .5); c.rect(x, y, .45, 1.1, "g2"); y % 3 == 0 and leafy(c, x + d.uniform(-2.4, 2.4), y, d.uniform(1.8, 2.9), ["g2", "g3", "g3", "g4", "g1"], 2)
        for _ in range(2): X, Y = x0 + d.uniform(-2.5, 2.5), d.uniform(20, 36); c.rect(X, Y, 1.1, 5.4, "g2"); c.rect(X + .2, Y, .3, 5, "g4"); c.rect(X + .2, Y + 5.2, .8, .6, "o5")
        c.rect(x0 + 1, d.uniform(9, 18), 1.2, 1., "o5")
    c.save("fy_kyuri", .3)
    c = Canvas(18, 19, None, 834, scale=S); d = c.d      # 가지: 자줏빛 줄기와 잎맥, 늘어진 열매
    for x1, y1 in ((3, 6), (7, 2.5), (12, 3), (15.6, 7), (9, 7)): c.line(9, 19, x1, y1, "p0", None, .5); leafy(c, x1, y1, 3.1, ["g2", "g3", "g2"], 3); leafy(c, (x1 + 9) / 2, (y1 + 19) / 2 - 1, 2.4, ["g1", "g2"], 2)
    for x, y in ((4.5, 9.4), (12.6, 9), (8.6, 11)): c.rect(x, y, 1.5, 4.6, "v1"); c.rect(x - .3, y + 2.6, 2.1, 2.4, "v1"); c.rect(x + .2, y + .8, .35, 3, "v4"); c.rect(x - .1, y - .3, 1.7, .9, "g1")
    c.ring(6.6, 5, .8, "v4", "v5"); c.save("fy_nasu", .3)
    c = Canvas(16, 38, None, 835, scale=S); d = c.d      # 나팔꽃 화분: 둥근 테 셋을 감아 오른다
    [c.line(x, 4, x, 32, "g4", None, .3) for x in (3, 13)]; [c.line(3, y, 13, y, "g4", None, .3) for y in (6, 14, 22)]
    for i in range(54): a = i * .55; leafy(c, 8 + 5.2 * math.sin(a) + d.uniform(-1, 1), 31 - i * .5, d.uniform(1.2, 2.), ["g2", "g3", "g4", "g3"])
    for x, y, k, l in ((4, 9, "b3", "s6"), (11.6, 13, "v4", "s6"), (6.6, 19, "b3", "s6"), (12.2, 23, "p1", "s6"), (4.4, 26, "v4", "s6"), (9.4, 5.4, "b3", "s6")): c.ring(x, y, 1.75, k, k); c.ring(x, y, .7, l, l)
    c.rect(2.6, 31, 10.8, 1.2, "b4"); m = poly(c, [(3, 32), (13, 32), (11.8, 38), (4.2, 38)], "b3"); c.rect(3.6, 32.2, .7, 5.4, "b5"); c.rect(6, 33.6, 4.4, 2.6, "s6"); c.save("fy_asagao", .3)
    c = Canvas(11, 20, None, 836, scale=S); d = c.d      # 처마에 매단 양파 한 묶음
    for i in range(12): c.line(5.5 + d.uniform(-.6, .6), .3, 5.5 + d.uniform(-3.4, 3.4), 11, d.choice(["w5", "o3", "w4", "w6"]), None, .4)
    c.rect(4.4, 2.4, 2.4, .9, "b4")
    for i, (x, y) in enumerate(((2.4, 10), (5.6, 9.4), (8.6, 10.4), (3.6, 13), (7.2, 13), (2.2, 15.6), (5.4, 16.2), (8.6, 15.6), (6.4, 18.2))): c.ring(x, y, 1.75, "o2", ("o3", "o2")[i % 2]); c.line(x - .9, y - .9, x - .7, y + .9, "o5", None, .3); c.line(x + .5, y - 1.2, x + .7, y + 1.1, "o1", None, .2); c.rect(x - .2, y - 1.9, .5, .7, "w4")
    c.save("fy_onion", .3)
    for n in range(2):      # 남천, 수국 잎이 섞인 담 위 떨기는 게임에서 짓는다. 이것은 화분의 만년청과 채송화
        c = Canvas(13, 13, None, 838 + n, scale=S); d = c.d; c.rect(1.4, 7.4, 10.2, 1.1, ("o2", "b2")[n]); poly(c, [(2, 8.4), (11, 8.4), (9.8, 13), (3.2, 13)], ("o1", "b1")[n]); c.rect(3, 8.6, .6, 3.8, ("o3", "b4")[n])
        if n == 0: [c.line(6.5, 7.6, 6.5 + 5.4 * math.sin(a), 7 - 5.6 * abs(math.cos(a)), d.choice(["g2", "g3", "g1"]), None, .9) or c.line(6.5, 7.4, 6.5 + 5 * math.sin(a), 7 - 5.2 * abs(math.cos(a)), "g4", None, .2) for a in np.linspace(-1.1, 1.1, 9)]
        else: [leafy(c, d.uniform(1.6, 11.4), d.uniform(4.6, 8), .9, ["g3", "g4", "g2"]) for _ in range(40)]; [c.ring(d.uniform(2, 11), d.uniform(4.2, 7), .65, k, k) for k in ("r4", "o5", "p1", "r4", "s6", "o5", "p1")]
        c.save(f"fy_pot{n}", .3)


def hydra():
    """수국: 톱니 난 넓은 잎 한 장과 둥근 꽃송이 둘(파랑, 보라)"""
    c = Canvas(4.4, 5.4, None, 841, scale=3); m = poly(c, [(2.2, .1), (3.6, 1.3), (4.2, 3), (3.4, 4.6), (2.2, 5.3), (1, 4.6), (.2, 3), (.8, 1.3)], "g2"); poly(c, [(2.2, .1), (.8, 1.3), (.2, 3), (1, 4.6), (2.2, 5.3)], "g3"); c.line(2.2, .4, 2.2, 5, "g5"); [c.line(2.2, y + .8, x, y, "g4") for y in (1.4, 2.8) for x in (.7, 3.7)]; c.a[~m] = Canvas(4.4, 5.4, None, 1, scale=3).a[~m]; c.g[m] = 80; c.save("fy_hydraleaf", 0)
    for n, (a, b, d_, e) in enumerate((("b2", "b3", "b4", "b5"), ("v2", "v3", "v4", "p2"))):
        c = Canvas(6, 6, None, 842 + n, scale=3)
        for _ in range(60):
            q, r = c.d.uniform(0, 6.28), 2.5 * math.sqrt(c.d.random()); x, y = 3 + math.cos(q) * r, 3 + math.sin(q) * r * .92; v = (x - 3) * .4 + (y - 3); k = a if v > 1.1 else b if v > -.1 else d_ if v > -1.3 else e
            c.rect(x - .5, y - .17, 1.05, .34, k); c.rect(x - .17, y - .5, .34, 1.05, k); c.rect(x - .17, y - .17, .34, .34, "s6" if v < -.5 else e)
        c.g[c.a != CLEAR] = 60; c.save(f"fy_hydra{n}", 0)


def things():
    c = Canvas(56, 48, None, 850, scale=S); d = c.d      # 발(갈대). 위쪽 절반은 촘촘히, 사이로 안이 비친다
    for i in range(96): y = i * .5; k = d.choice(["o3", "w5", "o4", "w6"]); c.rect(0, y, 56, .26, k); c.rect(d.uniform(0, 50), y, d.uniform(2, 6), .26, "w4")
    [c.rect(x, 0, .3, 48, "w2") for x in (5, 20, 36, 51)]; c.rect(0, 0, 56, .9, "w3"); c.rect(0, 47.2, 56, .8, "w3"); c.save("fy_sudare", .3)
    c = Canvas(7, 40, None, 851, scale=S); d = c.d; c.rect(3.1, 0, .9, 25, "o3"); c.rect(3.7, 0, .3, 25, "o1"); [c.rect(3, y, 1.1, .25, "o1") for y in (4, 9, 14, 19)]      # 대비
    for i in range(44): x = d.gauss(0, 1.); c.line(3.5 + x * .5, 23, 3.5 + x * 1.5, 39.6 - abs(x) * 1.2, d.choice(["w3", "w2", "w4", "o1"]), None, .28)
    [c.rect(2.2, y, 2.7, .5, "k1") for y in (23.4, 26)]; c.save("fy_broom", .3)
    c = Canvas(22, 27, "s5", 852, scale=S)      # 두 칸짜리 세탁기의 앞
    c.fade(0, 14, 22, 13, -1, 0, .7); c.edge(0, 0, 22, 27, "s6", "s2", .4); c.rect(0, 0, 22, 4.4, "b4"); [c.ring(x, 2.2, 1.2, "s6", "s4") or c.rect(x - .12, 1.1, .3, 1.2, "k1") for x in (3.4, 8.4, 18)]; c.rect(11.4, 1.2, 3.8, 1.8, "s6"); c.text("洗濯", 13.3, 2.1, 1.5, "b1"); c.line(13, 4.4, 13, 25, "s3", None, .25); c.rect(2, 7, 6, .9, "b2"); [c.rect(d_, 19 + d_ % 3, .8, 3, "o2") for d_ in (1, 19.6)]; c.rect(0, 25.4, 22, 1.6, "k2"); c.save("fy_washer", .4)
    c = Canvas(20, 27, "s4", 853, scale=S); c.edge(0, 0, 20, 27, "s6", "s1", .4); c.fade(0, 12, 20, 15, -1, 0, .8); c.rect(0, 25.4, 20, 1.6, "k2"); c.save("fy_washer_side", .4)
    c = Canvas(22, 18, "s6", 854, scale=S); c.edge(0, 0, 22, 18, "s6", "s3", .3); c.edge(1, 2, 11.4, 14.6, "b4", "s4", .3); c.edge(13.6, 2, 7.4, 14.6, "b4", "s4", .3); c.rect(5, 14.4, 3.4, 1, "b3"); c.save("fy_washer_top", .3)
    c = Canvas(12, 10, "r3", 855, scale=S); c.edge(0, 0, 12, 10, "r5", "r1", .4); c.rect(1.6, 1.6, 8.8, 1.3, "k0"); c.rect(1.6, 1.3, 8.8, .4, "r5"); c.text("郵便", 6, 5.8, 3, "s6", None, "min"); c.rect(5.4, 8.2, 1.2, .9, "o4"); c.save("fy_post", .4)
    c = Canvas(5, 10, "o3", 856, scale=S); [c.shift(x, 0, .2, 10, -1) for x in (1, 2.6, 3.9)]; c.edge(0, 0, 5, 10, "o5", "w1", .3); c.text("藤井", 2.5, 5, 3.8, "k0", None, "min", down=True); c.save("fy_name", .3)
    c = Canvas(7, 8, "o4", 857, scale=S); c.edge(0, 0, 7, 8, "o5", "o1", .3); c.rect(0, 0, 7, 1.4, "s6"); c.text("牛乳", 3.5, 4.6, 2.8, "r2"); c.save("fy_milk", .4)
    c = Canvas(4, 7, None, 858, scale=S); c.line(2, 0, 2, 1.6, "s4", None, .15); poly(c, [(1.6, 3), (2.4, 3), (3.8, 6.8), (2, 6.4), (.2, 6.8)], "s6"); c.ring(2, 2.2, 1.1, "s6", "s6"); c.rect(1.4, 2, .3, .35, "k0"); c.rect(2.3, 2, .3, .35, "k0"); c.rect(1.7, 2.7, .7, .18, "r3"); c.rect(1.4, 3.1, 1.2, .3, "b3"); c.rect(2.6, 4, .3, 2.4, "s4"); c.save("fy_teru", .3)
    c = Canvas(3, 9, None, 859, scale=S); c.line(1.5, 0, 1.5, 4, "s4", None, .15); c.rect(.5, 3.6, 2, 5, "s6"); c.fade(.5, 5.4, 2, 3, -1, 0, .6); c.rect(.9, 4.2, 1.2, 1.4, "b3"); c.save("fy_strip", .3)
    c = Canvas(9, 5, None, 860, scale=S)                  # 빨아서 세워 둔 흰 운동화
    for x in (.3, 4.8): poly(c, [(x, 4.4), (x + .2, 1), (x + 1.4, .3), (x + 2.4, .3), (x + 3.6, 1), (x + 3.9, 4.4)], "s6"); c.rect(x + 1.1, .8, 1.7, 2, "b4"); [c.rect(x + 1.2, y, 1.5, .2, "s6") for y in (1.2, 1.8, 2.4)]; c.rect(x, 4, 3.9, .7, "b3")
    c.save("fy_shoes", .3)
    c = Canvas(14, 11, "b1", 861, scale=S); c.edge(0, 0, 14, 11, "b3", "k0", .4); c.rect(0, 0, 14, 5, "b2"); c.line(0, 5, 14, 5, "k0", None, .3); [c.rect(x, 4.2, 1.4, 2, "s4") for x in (3, 9.6)]; c.ring(7, 2.6, 1.1, "o4", "s6"); c.save("fy_bag", .4)
    c = Canvas(14, 14, "v2", 862, scale=S); [c.rect(x, 0, .5, 14, "b2") for x in range(1, 14, 3)]; [c.rect(0, y, 14, .4, "v4") for y in range(2, 14, 4)]; c.edge(0, 0, 14, 14, "v4", "k0", .4); c.ring(7, 7, .5, "o4", "o4"); c.save("fy_cushion", .6)
    c = Canvas(16, 44, "w4", 863, scale=S); [c.shift(x, 0, .3, 44, (-1, 1)[x % 2]) for x in range(0, 16, 1)]; [c.rect(0, y, 16, .6, "s3") for y in (1, 22, 42)]; c.save("fy_slat", .5)
    c = Canvas(9, 8, None, 864, scale=S); poly(c, [(.3, 2.4), (8.7, 2.4), (4.5, 7.6)], "r3"); c.line(.3, 2.2, 8.7, 2.2, "s6", None, .5); c.rect(.2, .9, 8.6, 1.1, "g3"); [c.rect(x, 3 + (x * 7 % 3) * .8, .35, .5, "k0") for x in (2, 3.4, 4.6, 5.9, 7)]; c.save("fy_melon", .3)


# ---- 식구들과 여름옷의 행인
FOOD = dict(rind="4e7a3c", flesh="c8443c", bean="7a9a48", tray="b08a58", joro="8a9aa0", drop="c8dce0", linen="e8e6dc", wood="c8a870")
def slice_(f, ends, face):
    m = (ends[0][0] + ends[1][0]) / 2; f.stack(m + V(0, -.035, .03), m + V(0, .0, .03), [(0, .085, .016), (1, .10, .016)], "rind", push=.02); f.stack(m + V(0, .0, .03), m + V(0, .07, .03), [(0, .09, .014), (1, .012, .010)], "flesh", push=.02)
def beans(f, ends, face):
    """무릎의 소쿠리와 두 손끝에 걸린 콩깍지"""
    m = V(0, .55, .22); f.stack(m, m + V(0, .05, 0), [(0, .11, .10), (1, .15, .13)], "tray"); f.stack(m + V(0, .045, 0), m + V(0, .075, 0), [(0, .13, .11), (1, .05, .04)], "bean", .5, 4)
    a, b = ends[0][0], ends[1][0]; c = (a + b) / 2 + V(0, -.012, .022); u = (b - a) / (np.linalg.norm(b - a) + 1e-6); f.limb(c - u * .045, c + u * .045 + V(0, .012, 0), .011, .009, "bean", push=.03)
def melon(t):
    """툇마루 끝에 구부정히 앉아 팔꿈치를 무릎께에 두고 수박을 베어 문다. 물 때는 고개가 수박으로 내려가고, 삼키고는 할머니를 본다"""
    b = keys(t, (0, 0), (.12, 0), (.22, 1), (.32, 1), (.42, 0), (.60, 0), (.68, 1), (.76, 1), (.85, 0)); w = .05 * S_(t, 3); g = keys(t, (0, 0), (.43, 0), (.50, 1), (.57, 1), (.62, 0))
    return dict(sit=1, hip=(0, .50, -.04), feet=((-.10, .15 + w * .4, .25 + w), (.07, .17 - w * .4, .30 - w)), lean=.34 + .10 * b - .10 * g, side=.05, twist=-.10 * g, tilt=.10 - .14 * g, nod=.30 + .20 * b - .26 * g, look=-.75 * g,
                hands=((-.075, .74 + .13 * b, .34 - .01 * b), (.085, .73 + .13 * b, .34 - .01 * b)), hold=[slice_], mouth=2 if .20 < t < .24 or .66 < t < .70 else 1 if .24 < t < .40 and int(t * 40) % 2 else 0, blink=.48 < t < .50 or .9 < t < .92, pole=(.45, -.9, .0))
def shell(t):
    """등을 굽히고 무릎의 소쿠리 위에서 콩깍지를 훑는다. 한 손은 쥐고 한 손이 밀어 훑고, 깍지를 옆에 놓고, 가끔 손을 멈추고 손녀를 본다"""
    p = (t * 6) % 1; g = keys(t, (0, 0), (.64, 0), (.71, 1), (.88, 1), (.96, 0)); h = 1 - g
    rub = keys(p, (0, 0), (.16, 1), (.24, .2), (.42, 1), (.52, 0), (1, 0)) * h; toss = keys(p, (0, 0), (.56, 0), (.72, 1), (.80, 1), (1, 0)) * h
    return dict(sit=1, hip=(0, .48, -.05), feet=((-.11, .09, .20), (.08, .09, .25)), lean=.46 - .10 * g + .015 * S_(t, 6), side=-.03 + .04 * toss, twist=.12 * toss + .12 * g, tilt=.06 - .10 * g, nod=.52 - .34 * g + .05 * rub, look=.10 * toss + .55 * g,
                hands=((-.050, .685 + .012 * rub, .29), (.040 + .055 * rub + .17 * toss, .690 - .015 * rub - .05 * toss, .30 - .05 * toss)), hold=[beans], blink=.30 < t < .33 or .78 < t < .81, mouth=1 if .73 < t < .86 and int(t * 48) % 2 else 0, pole=(.6, -.8, -.15))
def hang(t):
    """장대에 넌 것을 집게로 물리고, 두 손으로 탁탁 펴고, 허리를 굽혀 바구니에서 하나 더 집는다"""
    d = keys(t, (0, 0), (.52, 0), (.64, 1), (.72, 1), (.86, 0)); s = keys(t, (0, 0), (.30, 0), (.36, 1), (.48, 1), (.52, 0)); q = max(0, S_(t, 14)) * s
    def cloth(f, ends, face):
        if .70 < t < .92: m = (ends[0][0] + ends[1][0]) / 2; f.stack(m + V(0, -.34, .02), m + V(0, .0, .02), [(0, .17, .02), (1, .13, .02)], "linen", .6, 5, push=.02)
    return dict(hip=(.03 * S_(t), .915 - .10 * d, -.12 * d), lean=.02 + .85 * d, nod=-.16 + .4 * d, look=.2 * S_(t), hands=((-.20 + .04 * d, 1.62 - 1.12 * d - .30 * s - .05 * q, .22 + .20 * d), (.14 + .10 * S_(t, 2) * (1 - d), 1.64 - 1.14 * d - .30 * s - .05 * q, .24 + .18 * d)), hold=[cloth], feet=((-.11, .075, .03), (.13, .075, -.04)), blink=.2 < t < .23 or .6 < t < .63, pole=(.9, -.3, -.3))
def pour(t):
    """물뿌리개로 텃밭을 따라 물을 준다"""
    x = .16 * S_(t); p = keys(t, (0, 1), (.42, 1), (.48, .3), (.56, .3), (.62, 1), (.95, 1))
    def joro(f, ends, face):
        h = ends[1][0]; b = h + V(-.01, -.17, .03); f.stack(b, b + V(0, .16, .02), [(0, .085, .085), (1, .075, .075)], "joro"); f.limb(b + V(0, .04, .06), b + V(0, .17 - .13 * p, .30), .016, .013, "joro"); f.stack(b + V(0, .165 - .13 * p, .30), b + V(0, .15 - .13 * p, .34), [(0, .02, .02), (1, .045, .045)], "joro"); f.limb(h + V(0, .0, -.05), h + V(0, .01, .09), .011, .011, "joro")
        if p > .8:
            for i in range(9): a = b + V((i % 3 - 1) * .035, .02, .34 + (i // 3) * .03); k = (t * 9 + i * .37) % 1; q = lambda k: a + V((i % 3 - 1) * .05 * k, -.62 * k * k - .06 * k, .16 * k); f.limb(q(k), q(min(1, k + .16)), .005, .005, "drop")
    return dict(hip=(x * .4, .90, -.03), lean=.20, nod=.36, look=x * 1.2, hands=((-.22, .80, .03), (.17 + x, .88 + .05 * (1 - p), .24)), hold=[joro], blink=.5 < t < .54, pole=(.8, -.5, -.5))


def perm_(c, X):
    import passers; passers.perm(c, X, .021, .20, .013)      # 짧게 볶은 흰 머리
def granny(X):
    """할머니의 쪽빛 꽃무늬 블라우스와 웃는 눈가. 살색과 헷갈리지 않게 천은 어둡고 차게"""
    top = X.is_("top"); fl = np.where(X.tag == "torso", X.bx, X.round_); up = np.where(X.tag == "torso", X.by, X.along); w = .040; r = np.floor(up / w); a = (fl + (r % 2) * w / 2) / w; q = np.floor(a); dx = (a - q - .5) * w; dy = up - (r + .5) * w
    th = np.arctan2(dy, dx) + q * 1.3 + r * 2.1; d = np.hypot(dx, dy); X.put(top & (d < .0085 + .0045 * np.cos(5 * th)), "petal"); X.put(top & (d < .0030), "pollen"); X.put(top & (np.hypot(dx - .0145, dy + .011) < .0038), "sprig"); X.put(top & (X.tag == "sleeve") & (X.left < .008) & (X.left > .001), "petal")
    if not X.face.any(): return
    f, x, y, ax, L = X.face, X.x, X.y, X.ax, X.L; px = X.px
    X.put(f & (np.hypot((ax - .046) / 1.25, y - .074) < .0125), "blush"); L[f & (np.hypot((ax - .046) / 1.25, y - .074) < .0125)] += .10
    for k in (-1, 0, 1): L[f & (ax > .052) & (ax < .064) & (np.abs(y - .1045 - k * .55 * (ax - .050) - k * .002) < px * .5)] -= .10      # 눈꼬리의 잔주름
    L[f & (np.abs(y - .0925 + .10 * np.abs(ax - .034)) < px * .5) & (ax > .024) & (ax < .046)] -= .10      # 눈 밑
    L[f & (np.abs(ax - .0165 - .60 * np.maximum(0, .072 - y)) < px * .6) & (y < .070) & (y > .040)] -= .12      # 팔자주름
    if not X.p.get("mouth"): X.put(f & (ax > .0145) & (ax < .0205) & (np.abs(y - .0462 - .45 * (ax - .0145)) < px * .6), "dark")      # 살짝 올라간 입꼬리
    if not X.p.get("blink"): X.put(f & (np.abs(X.ex) < 1.1) & (X.ey < -.12 - .30 * X.lid + .22 * X.ex ** 2) & (X.ey > -.95), "skin"); L[f & (np.abs(X.ex) < 1) & (np.abs(X.ey + .16 + .28 * X.lid) < .13)] -= .14      # 웃느라 올라온 아랫눈꺼풀
CAST = {
    "fam_gran": dict(print=granny, colors=C("dfb094", "b4aea8", "2c3e6a", "4a4658", "5a4a42", over="d9d6cc", trim="d9d6cc", petal="e6dfe0", pollen="d8a040", sprig="5f8a72", blush="dc9080", lash="4e3830", brow="a49a94", lip="bc6e66", **FOOD), top="shirt", low="pants", over="apron", mane=perm_, face="round", fem=True, old=1, tall=.89, fat=1.05, sleeve="roll", neck=-.030, poke=.040, slope=.024, hunch=.05, seed=191),
    "fam_mom": dict(colors=C("deaa88", "3a2a28", "c8b05a", "4a5468", "c8b8a0", over="7a9aa8", trim="d8e0dc", **FOOD), top="tee", low="pants", over="apron", hair="bun", fem=True, tall=.95, sleeve="roll", seed=192),
    "fam_dad": dict(colors=C("c08a64", "2a2428", "e6e4dc", "6a6a58", "4a4238", hat="d8b868", **FOOD), top="tee", low="pants", hat="cap", hair="short", fat=1.06, belly=.02, sleeve="roll", seed=193),
    "fam_girl": dict(colors=C("e8b494", "2c2226", "ecece6", "2c3858", "6a4a3a", **FOOD), top="tee", low="pants", hair="bob", fem=True, tall=.93, fat=.96, sleeve="short", hunch=.012, seed=194),
    "fam_pal": dict(colors=C("deaa84", "221c20", "ecece6", "2e3444", "e4e2de", bag="3a4660"), top="tee", low="pants", hair="mess", bag=1, fat=.93, tall=.95, sleeve="roll", seed=195),
    "fam_pal2": dict(colors=C("e8b494", "4a2e26", "ecece6", "2c3858", "4a3430"), top="tee", low="skirt", hair="long", fem=True, tall=.92, fat=.95, sleeve="roll", seed=196),
    "fam_aunt": dict(colors=C("dca684", "3c2e30", "b86a62", "5a5a66", "c8b498", bag="c8a868"), top="tee", low="pants", hair="bun", fem=True, tall=.94, fat=1.08, sleeve="roll", seed=197),
}
CLIPS = {
    "fam_gran_shell": ("fam_gran", shell, 32, 5.5, 16), "fam_girl_melon": ("fam_girl", melon, 32, 5.5, 16), "fam_mom_hang": ("fam_mom", hang, 32, 6, 16, 150), "fam_dad_pour": ("fam_dad", pour, 20, 4.6, 16, 170),
    "fam_pal_walk": ("fam_pal", walk, 14, 13, 8), "fam_pal2_walk": ("fam_pal2", walk, 14, 14, 8), "fam_aunt_walk": ("fam_aunt", walk_bag, 14, 12, 8),
}


def draw(): wash(); garden(); hydra(); things()
