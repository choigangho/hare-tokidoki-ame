"""비탈 사람들의 주차장(QuietPark.gd)의 그림과 사람. 차는 여기까지만 올라와서, 짐은 손수레에 옮겨 싣는다.
차는 옆, 앞, 뒤를 따로 그려 둥근 몸에 입힌다. 상표는 없고 이름과 번호는 지어내거나 비운다. 이름은 pk_ 로 시작한다. 한 눈금이 1/32 m."""
import numpy as np
from people import C, S_, V, keys
from brush import CLEAR, Canvas, STEP, mottle
from own.family import poly, S
U = 32.


def glass(c, q, seed, seats=()):
    """창 하나. 위는 저녁 하늘이 비치고 아래는 어둑한 안이 보인다"""
    H, W = c.a.shape; x = [p[0] for p in q]; y = [p[1] for p in q]; m = Canvas(W / c.s, H / c.s, None, 1, scale=c.s); poly(m, q, "k2"); on = m.a != CLEAR
    yy, xx = np.mgrid[0:H, 0:W] / c.s; v = (yy - min(y)) / max(.1, max(y) - min(y)) + .05 * (xx - min(x)) / 10
    for lo, k in ((-9, "v5"), (.10, "v4"), (.24, "b3"), (.42, "b2"), (.66, "b1")): c.a[on & (v > lo)] = STEP[k]
    for a, b, h in seats:      # 등받이와 머리받이
        s = on & (xx > a) & (xx < b) & (yy > max(y) - h); c.a[s] = STEP["k2"]; s = on & (xx > a + .9) & (xx < b - .9) & (yy > max(y) - h - 3.6) & (yy < max(y) - h - .6); c.a[s] = STEP["k2"]
    for o, w in ((.30, 1.6), (.40, .5)):      # 비스듬히 지나는 비침
        d = xx + yy * .55 - (min(x) + (max(x) - min(x)) * o * 1.5); s = on & (d > 0) & (d < w); c.a[s] = np.array([STEP.up(i) if hasattr(STEP, "up") else i for i in c.a[s]]) if hasattr(STEP, "up") else STEP["v4"]
    c.g[on & (v <= .24)] = 40


def body(w, h, ramp, top, seed, dirt=1.):
    """칠한 쇠: 어깨는 밝고 밑으로 갈수록 가라앉는다. 밑단에는 흙먼지가 튄다"""
    c = Canvas(w, h, f"{ramp}{top}", seed, scale=S); d = c.d
    c.rect(0, h * .50, w, .7, f"{ramp}{top + 1}"); c.rect(0, h * .53, w, .35, f"{ramp}{top - 1}"); c.fade(0, h * .62, w, h * .38, -1, 0, 1)
    for _ in range(int(w * dirt)): c.rect(d.uniform(0, w), h - abs(d.gauss(0, 3.2)), d.uniform(.3, 1.3), .3, d.choice(["w4", "s2", "w3"]))
    return c


def arch(c, x, r, h):
    yy, xx = np.mgrid[0:c.a.shape[0], 0:c.a.shape[1]] / c.s; q = np.hypot(xx - x, yy - h + 8.6); c.a[q < r + 1.1] = STEP["k3"]; c.a[q < r] = CLEAR


def cars():
    # 쑥빛 상자 경차(사진에 있는 차). 길이 3.4 m, 높이 1.88 m, 밑은 땅에서 .24 m
    L, H = 109, 52.6; X = lambda z: z * U + L / 2; Y = lambda y: (1.885 - y) * U
    c = body(L, H, "t", 4, 1600)
    for a, b, s in ((-1.40, -.43, ((29.6, 34.2, 7),)), (-.35, .55, ((52, 57, 8),)), (.63, 1.53, ())):
        q = [(X(a) + (9 if a < -1 else 0), Y(1.63)), (X(b), Y(1.63)), (X(b), Y(1.05)), (X(a), Y(1.05))]; poly(c, [(x + (-.5 if i in (0, 3) else .5), y + (-.5 if i < 2 else .5)) for i, (x, y) in enumerate(q)], "k2"); glass(c, q, 1, s)
    for z in (-1.02, -.39, .59): c.rect(X(z), Y(1.66), .25, 41 if z > -1 else 20, "t2")
    c.rect(X(.59), Y(.99), 31, .4, "t2"); [c.slab(X(z), Y(.93), 4.6, 1.1, "k3", "s3", "k1") for z in (-.60, .36)]; c.rect(0, H - 3, L, 3, "k2"); c.rect(0, Y(.86), 2.6, 6.6, "s5"); c.rect(L - 3, Y(1.02), 3, 9.6, "r3"); c.rect(L - 3, Y(.90), 3, 2.4, "o4")
    [arch(c, X(z), 9.6, Y(0.)) for z in (-1.12, 1.12)]; c.save("pk_van_side", .35)
    c = body(50, H, "t", 4, 1601); Z = lambda x: x * U + 25
    q = [(Z(-.60), Y(1.62)), (Z(.60), Y(1.62)), (Z(.66), Y(1.02)), (Z(-.66), Y(1.02))]; poly(c, [(q[0][0] - .6, q[0][1] - .6), (q[1][0] + .6, q[1][1] - .6), (q[2][0] + .6, q[2][1] + .6), (q[3][0] - .6, q[3][1] + .6)], "k2"); glass(c, q, 2, ((8, 16, 7), (32, 40, 7)))
    c.line(Z(-.5), Y(1.04), Z(-.05), Y(1.10), "k1", None, .5); c.line(Z(.05), Y(1.04), Z(.5), Y(1.10), "k1", None, .5)
    for s in (-1, 1): c.slab(Z(s * .56) - 4, Y(.90), 8, 6, "s5", "s6", "s2"); c.ring(Z(s * .56), Y(.80), 2, "s3", "s6"); c.rect(Z(s * .56) - 4, Y(.70), 8, 1.2, "o3"); c.ring(Z(s * .50), Y(.38), 1.2, "k2", "s5")
    c.rect(Z(-.34), Y(.86), 21.8, 1.2, "k2"); c.rect(Z(-.34), Y(.80), 21.8, .6, "k3"); c.rect(0, Y(.60), 50, .4, "t2"); c.rect(Z(-.36), Y(.50), 23, 4, "k2"); c.slab(Z(-.165), Y(.52), 10.5, 5.3, "o4", "o5", "o2"); c.text("・1 46", 25, Y(.44), 2.7, "k2"); c.rect(0, H - 2, 50, 2, "k2"); c.save("pk_van_front", .35)
    # 뒷문을 올린 모습: 안에 장 봐 온 것이 실려 있다
    c = body(50, H, "t", 4, 1602); c.rect(4, Y(1.70), 42, 1.11 * U, "k1"); c.rect(5.5, Y(1.66), 39, 3, "k3"); c.rect(5.5, Y(1.52), 3, 28, "k3"); c.rect(41.5, Y(1.52), 3, 28, "k3"); c.rect(8.5, Y(1.34), 33, 9, "k2"); [c.slab(x, Y(1.36), 9, 10, "k3", "b2", "k2") for x in (12, 28)]
    c.rect(5, Y(.66), 40, 2.2, "s3"); c.rect(5, Y(.66), 40, .4, "s4")
    c.slab(7, Y(.96), 11, 9.4, "w5", "w6", "w3"); c.text("みかん", 12.5, Y(.84), 2.6, "o3"); c.rect(7, Y(.72), 11, .5, "w3"); [c.ring(8.6 + i * 2.1, Y(.97), 1.1, "o2", "o4") for i in range(5)]
    for i in range(3): c.slab(19 + i * 2.8, Y(1.0), 2.5, 10.6, "b4", "b5", "b3"); c.rect(19 + i * 2.8, Y(.90), 2.5, 3, "s6"); c.rect(19.7 + i * 2.8, Y(1.04), 1.1, 1.2, "b2")      # 물
    poly(c, [(28.4, Y(1.0)), (37, Y(1.03)), (37.6, Y(.665)), (28, Y(.665))], "s6"); c.fade(28, Y(.84), 10, 6, -1, 0, 1); c.text("米", 32.8, Y(.84), 4.2, "r3"); c.rect(28.6, Y(.99), 8, .5, "r3"); poly(c, [(38.4, Y(.90)), (43, Y(.92)), (43.6, Y(.665)), (38, Y(.665))], "g4"); c.line(39.4, Y(.9), 41.8, Y(1.12), "g5", None, .7); c.line(41, Y(.9), 42.6, Y(1.08), "s6", None, .7)
    for s in (-1, 1): c.slab(25 + s * 22.6 - 1.7, Y(1.02), 3.4, 10, "r3", "r4", "r1"); c.rect(25 + s * 22.6 - 1.7, Y(.84), 3.4, 2.2, "o4")
    c.rect(0, Y(.58), 50, .5, "t2"); c.rect(0, Y(.56), 50, 6, "t3"); c.rect(0, Y(.56), 50, .7, "t4"); c.slab(Z(-.165), Y(.50), 10.5, 5.3, "o4", "o5", "o2"); c.text("・1 46", 25, Y(.42), 2.7, "k2"); c.rect(0, H - 2, 50, 2, "k2"); c.save("pk_van_back", .35)
    c = Canvas(40, 30, "t4", 1603, scale=S); q = [(4, 3), (36, 3), (37.5, 19), (2.5, 19)]; poly(c, [(3.4, 2.4), (36.6, 2.4), (38.2, 19.6), (1.8, 19.6)], "k2"); glass(c, q, 3); c.slab(15, 24, 10, 1.5, "k3", "s3", "k1"); c.save("pk_van_gate", .35)
    for n, r, k, s in (("green", "t", 4, 1604), ("white", "s", 6, 1605), ("pale", "b", 5, 1606)):      # 지붕과 보닛: 하늘이 길게 비친다
        c = Canvas(64, 64, f"{r}{k}", s, scale=S); d = c.d; [c.shift(d.uniform(0, 60), d.uniform(0, 60), d.uniform(4, 20), d.uniform(1, 4), d.choice([1, -1])) for _ in range(9)]; [c.rect(d.uniform(0, 63), d.uniform(0, 63), .4, .4, f"{r}{k - 1}") for _ in range(90)]; c.save(f"pk_{n}", .5)
    # 의원의 작은 차: 앞이 나온 둥근 차. 길이 3.3 m, 높이 1.46 m
    L, H = 106, 40.4; X = lambda z: z * U + L / 2; Y = lambda y: (1.46 - y) * U; c = body(L, H, "b", 5, 1610, .6); c.a[c.a == STEP["o6"]] = STEP["s6"]
    for q, s in (([(X(-.34), Y(1.36)), (X(.22), Y(1.37)), (X(.22), Y(.95)), (X(-.74), Y(.95))], ((50.6, 55, 6),)), ([(X(.30), Y(1.37)), (X(.92), Y(1.33)), (X(1.14), Y(.95)), (X(.30), Y(.95))], ((75, 80, 6),))):
        mx, my = np.mean(q, 0); poly(c, [(x + np.sign(x - mx) * .7, y + np.sign(y - my) * .7) for x, y in q], "k2"); glass(c, q, 4, s)
    for z in (-.78, .26, 1.0): c.rect(X(z), Y(.94 if z != .26 else 1.38), .25, 18 if z != .26 else 33, "b3")
    [c.slab(X(z), Y(.86), 4.2, .9, "s5", "s6", "s2") for z in (-.02, .82)]; c.rect(0, H - 2.4, L, 2.4, "k2"); c.slab(0, Y(.76), 3.2, 4.4, "s5", "s6", "s2"); c.slab(L - 2.6, Y(.86), 2.6, 6, "r3", "r4", "r1"); c.text("みなせ医院", X(.20), Y(.66), 3.6, "g2"); c.rect(X(.20) - 9.6, Y(.59), 19.2, .3, "g3")
    [arch(c, X(z), 9.2, Y(0.)) for z in (-1.02, 1.06)]; c.save("pk_hatch_side", .35)
    c = body(48, H, "b", 5, 1611, .6); q = [(7.5, Y(1.36)), (40.5, Y(1.36)), (44, Y(.95)), (4, Y(.95))]; poly(c, [(6.9, Y(1.38)), (41.1, Y(1.38)), (44.8, Y(.93)), (3.2, Y(.93))], "k2"); glass(c, q, 5, ((9, 16, 5), (31, 38, 5))); c.line(9, Y(.95), 22, Y(1.02), "k1", None, .5); c.line(25, Y(.95), 38, Y(1.02), "k1", None, .5)
    for x in (7.4, 40.6): c.ring(x, Y(.69), 3.7, "s3", "s5"); c.ring(x, Y(.69), 2.1, "s4", "s6"); c.rect(x - 2.4, Y(.50), 4.8, 1.5, "o3")
    c.slab(15, Y(.72), 18, 2.6, "k2", "s5", "k1"); c.rect(0, Y(.56), 48, .4, "b3"); c.slab(18.7, Y(.47), 10.5, 5.3, "s6", "s6", "s3"); c.text("20-08", 24, Y(.39), 2.6, "g2"); c.rect(0, H - 2, 48, 2, "k2"); c.save("pk_hatch_front", .35)
    c = body(48, H, "b", 5, 1612, .6); q = [(8, Y(1.34)), (40, Y(1.34)), (42.5, Y(.98)), (5.5, Y(.98))]; poly(c, [(7.4, Y(1.36)), (40.6, Y(1.36)), (43.2, Y(.96)), (4.8, Y(.96))], "k2"); glass(c, q, 6)
    for x in (2.6, 41.4): c.slab(x, Y(.90), 4, 7, "r3", "r4", "r1"); c.rect(x, Y(.76), 4, 1.7, "o4")
    c.slab(19, Y(.90), 10, 1, "s5", "s6", "s2"); c.rect(4, Y(.60), 40, .3, "b3"); c.rect(0, Y(.55), 48, .4, "b3"); c.slab(18.7, Y(.80), 10.5, 5.3, "s6", "s6", "s3"); c.text("20-08", 24, Y(.72), 2.6, "g2"); c.rect(0, H - 2, 48, 2, "k2"); c.save("pk_hatch_back", .35)
    # 두부 가게의 경트럭: 짧은 머리와 낮은 짐칸
    L, H = 42, 48; X = lambda z: (z + 1.66) * U; Y = lambda y: (1.76 - y) * U; c = body(L, H, "s", 6, 1620)
    q = [(X(-1.18), Y(1.56)), (X(-.52), Y(1.57)), (X(-.52), Y(1.0)), (X(-1.44), Y(1.0))]; mx, my = np.mean(q, 0); poly(c, [(x + np.sign(x - mx) * .7, y + np.sign(y - my) * .7) for x, y in q], "k2"); glass(c, q, 7, ((28, 33, 9),)); c.rect(X(-.47), Y(1.62), .25, 38, "s4"); c.rect(X(-1.36), Y(.96), .25, 9, "s4"); c.slab(X(-.72), Y(.90), 4.4, 1, "k3", "s3", "k1"); c.rect(0, H - 3, L, 3, "k2")
    c.slab(0, Y(.84), 2.6, 5, "s5", "s6", "s3"); c.text("あさせ", X(-.88), Y(.76), 3.4, "b2"); c.text("豆腐店", X(-.88), Y(.64), 3.4, "b2"); arch(c, X(-1.10), 9.2, Y(0.)); c.save("pk_truck_side", .35)
    c = body(47, H, "s", 6, 1621); q = [(5, Y(1.56)), (42, Y(1.56)), (44.5, Y(1.0)), (2.5, Y(1.0))]; poly(c, [(4.4, Y(1.58)), (42.6, Y(1.58)), (45.2, Y(.98)), (1.8, Y(.98))], "k2"); glass(c, q, 8, ((7, 15, 7), (31, 39, 7))); c.line(8, Y(1.), 21, Y(1.08), "k1", None, .5); c.line(24, Y(1.), 37, Y(1.08), "k1", None, .5)
    for x in (6.4, 40.6): c.slab(x - 4, Y(.82), 8, 5.2, "s5", "s6", "s2"); c.ring(x, Y(.74), 1.9, "s3", "s6"); c.rect(x - 4, Y(.655), 8, 1.2, "o3")
    c.rect(14, Y(.82), 19, .9, "k3"); c.rect(14, Y(.76), 19, .5, "k3"); c.rect(0, Y(.56), 47, .4, "s4"); c.slab(18.2, Y(.47), 10.5, 5.3, "o4", "o5", "o2"); c.text("・10 2", 23.5, Y(.39), 2.6, "k2"); c.rect(0, H - 2, 47, 2, "k2"); c.save("pk_truck_front", .35)
    c = body(47, H, "s", 6, 1622, .3); glass(c, [(9, Y(1.50)), (38, Y(1.50)), (38, Y(1.10)), (9, Y(1.10))], 9, ((11, 18, 6), (29, 36, 6))); c.edge(9, Y(1.50), 29, .4 * U, "k2", "k2", .6); c.save("pk_truck_rear", .35)
    c = Canvas(64, 9.3, "s6", 1623, scale=S); d = c.d; c.edge(0, 0, 64, 9.3, "s6", "s4", .5); [c.rect(x, 1.4, .4, 6.4, "s5") or c.rect(x + .4, 1.4, .3, 6.4, "s4") for x in np.arange(5, 64, 9.8)]; [c.rect(d.uniform(0, 62), d.uniform(0, 9), d.uniform(.4, 2), .3, d.choice(["w5", "s4", "w4"])) for _ in range(16)]; c.save("pk_gate", .5)
    c = Canvas(20, 20, None, 1624, scale=S); [c.ring(10, 10, r, k, k) for r, k in ((9.3, "k1"), (8.9, "k2"), (6.5, "k1"), (6.1, "s4"), (5.6, "s5"), (4.9, "s4"), (1.7, "s2"), (1.2, "s5"))]; [c.ring(10 + 3.3 * np.cos(a), 10 + 3.3 * np.sin(a), .8, "k2", "k2") for a in np.arange(0, 6.2, np.pi / 4)]; c.save("pk_hub", .4)
    c = Canvas(32, 16, "k2", 1625, scale=S); [c.rect(x, 0, .5, 16, "k1") for x in range(0, 32, 2)]; c.save("pk_tire", .5)


def cart():
    c = Canvas(16, 16, None, 1630, scale=S); c.ring(8, 8, 7.4, "k2", None, None, 1.5); c.ring(8, 8, 6.2, "s4", None, None, .5); [c.line(8 + np.cos(a), 8 + np.sin(a), 8 + 6.1 * np.cos(a), 8 + 6.1 * np.sin(a), "s4", None, .22) for a in np.arange(0, 6.28, np.pi / 8)]; c.ring(8, 8, 1.1, "s2", "s4"); c.save("pk_wheel", .3)
    c = Canvas(32, 16, "b3", 1631, scale=S); d = c.d; [c.rect(d.uniform(0, 31), d.uniform(0, 15), d.uniform(.3, 1.3), d.uniform(.3, .8), d.choice(["w4", "b2", "b4", "w5"])) for _ in range(60)]; c.save("pk_pipe", .5)
    c = Canvas(40, 24, "s6", 1632, scale=S); c.edge(0, 0, 40, 24, "s5", "s2", .5); c.rect(1, 1, 38, 5.2, "g2"); c.text("坂の荷車置き場", 20, 3.7, 3.4, "s6")      # 손수레 두는 곳의 부탁 말
    for i, w in enumerate(("どなたでも どうぞ", "使ったら ここへ戻してください", "雨の日は 荷物に覆いを")): c.ring(4, 9.6 + i * 3.6, .6, "g3", "g3"); c.text(w, 21, 9.6 + i * 3.6, 2.15, "k2")
    c.text("坂の町内会", 30, 21.2, 1.9, "g2"); c.drips(0, 1, 40, 8, 10, -1); c.save("pk_sign", .3)
    for i, (a, k) in enumerate((("あさせ豆腐店", "b2"), ("坂下の荷おろし", "r3"), ("お客さま", "g2"), ("みなせ医院", "g2"))): c = Canvas(20, 6.4, "s6", 1640 + i, scale=S); c.edge(0, 0, 20, 6.4, "s5", "s2", .4); c.text(a, 10, 3.3, 2.7, k); [c.ring(x, 3.2, .3, "w4", "s4") for x in (.9, 19.1)]; c.drips(0, 1, 20, 4, 5, -1); c.save(f"pk_name{i}", .3)
    # 비탈 위 집들의 우편함. 배달하는 사람이 여기까지만 오면 된다
    c = Canvas(44, 29, "w3", 1654, scale=S); d = c.d; [c.rect(0, y, 44, .3, "w2") for y in range(0, 29, 6)]; [c.shift(d.uniform(0, 40), d.uniform(0, 28), d.uniform(2, 9), .3, d.choice([-1, 1])) for _ in range(40)]
    for i, (n, r, k) in enumerate((("みなせ医院", "s", 5), ("朝霧湯", "b", 3), ("あさせ", "s", 4), ("杉本", "w", 5), ("三好", "r", 3), ("木村", "s", 5), ("大西", "b", 2), ("松浦", "s", 4))):
        x, y = 1.4 + (i % 4) * 10.5, 1.6 + (i // 4) * 13.6; c.slab(x, y, 9.6, 11.8, f"{r}{k}", f"{r}{k + 1}", f"{r}{k - 2}"); c.rect(x + .6, y + 12, 9.4, .6, "w1"); c.rect(x + 1.2, y + 2, 7.2, 1, "k1"); c.rect(x + 1.2, y + 1.5, 7.2, .5, f"{r}{k + 1}"); c.rect(x + 1.5, y + 4.6, 6.6, 2.7, "s6"); c.text(n, x + 4.8, y + 6, 1.9 if len(n) < 4 else 1.25, "k2"); c.rect(x + 4.2, y + 9.4, 1.2, .9, "k2"); c.drips(x, y + 3, 9.6, 3, 6, -1)
        if i in (1, 6): poly(c, [(x + 2, y + 2.6), (x + 6.6, y + 2.4), (x + 6.9, y - .8), (x + 2.3, y - .5)], "s6"); c.rect(x + 2.6, y + .2, 3.6, .3, "k3"); c.rect(x + 2.6, y + 1, 2.6, .3, "k3")      # 꽂힌 저녁 신문
    c.save("pk_posts", .4)
    c = Canvas(16, 11, "b3", 1650, scale=S); c.edge(0, 0, 16, 11, "b4", "b1", .5); [c.rect(1.4, y, 13.2, 1.5, "b2") for y in (3, 5.6, 8.2)]; c.slab(4.6, .9, 6.8, 1.5, "b1", "b2", "k2"); c.save("pk_case", .4)      # 두부를 담아 나르는 상자
    c = Canvas(26, 13, "w5", 1651, scale=S); c.edge(0, 0, 26, 13, "w6", "w3", .4); c.rect(0, 5.9, 26, 1.2, "w4"); c.text("みかん", 13, 3.4, 3.2, "r3"); c.text("10kg", 13, 9.8, 2.4, "r3"); c.save("pk_mikan", .4)
    c = Canvas(64, 32, "s3", 1652, scale=S); d = c.d      # 물결 함석
    for x in np.arange(0, 64, 2.4): c.rect(x, 0, .9, 32, "s4"); c.rect(x + 1.5, 0, .6, 32, "s2")
    for _ in range(150): x, y = d.uniform(0, 62), d.uniform(0, 30); c.rect(x, y, d.uniform(.3, .8), d.uniform(.4, 2.6), d.choice(["w4", "w3", "s1", "w4"]))
    c.save("pk_tin", .6)


# --- 사람
KIT = dict(paper="e8dfc8", red="a23f2b", band="c9a23a", crate="4c6672", crat2="6b8791", tofu="ece6d4", logw="b88a58")
def pack_(t):
    """손수레에 쌀자루를 앉히고 고무줄을 당겨 건다. 다 묶으면 허리를 펴고 이마를 훔치며 비탈 위를 본다"""
    r = keys(t, (0, 0), (.60, 0), (.69, 1), (.88, 1), (.97, 0)); p = keys(t, (0, 0), (.10, 0), (.20, 1), (.26, .2), (.36, 1), (.44, .4), (.52, 1), (.60, .2)) * (1 - r); w = S_(t, 14) * .012 * (.72 < t < .86)
    def bag(f, ends, face): f.stack(V(-.05, .46, .50), V(-.05, .78, .50), [(0, .19, .13), (.25, .215, .15), (.75, .205, .14), (1, .15, .07)], "paper", push=.0); f.stack(V(-.05, .58, .50), V(-.05, .64, .50), [(0, .218, .153), (1, .216, .152)], "red", push=.0)
    def cord(f, ends, face):
        a = V(-.26, .80, .42); b = ends[1][0]
        if r < .2: f.limb(a, b, .007, .007, "band")
        else: f.limb(a, V(.16, .79, .44), .007, .007, "band")
    return dict(hip=(0, .875 + .02 * r, -.06), lean=.50 - .50 * r, nod=.24 - .42 * r, look=-.10 + .50 * r, twist=.10 * p, hands=((-.20 + .06 * r, .84 - .02 * r, .36 - .18 * r), (.14 + .14 * p - .10 * r, .84 + .06 * p + .58 * r + w, .36 - .22 * r)), hold=[bag, cord], feet=((-.11, .075, .10), (.12, .075, -.08)), blink=.18 < t < .21 or .50 < t < .53 or .76 < t < .80, mouth=1 if .70 < t < .80 else 0)
def unload_(t):
    """짐칸 끝의 상자를 앞으로 당겨 들었다가 어깨로 추스르고 다시 내려놓아 줄을 맞춘다"""
    u = keys(t, (0, 0), (.14, 0), (.26, 1), (.52, 1), (.66, 0)); g = keys(t, (0, 0), (.30, 0), (.36, 1), (.48, 1), (.54, 0)); b = S_(t, 2) * .006; y = .83 + .16 * u + b; z = .47 - .14 * u
    def crates(f, ends, face):
        for i in range(2):
            a = V(0, y - .06 + i * .17, z); f.stack(a, a + V(0, .15, 0), [(0, .225, .15), (.06, .235, .158), (.94, .235, .158), (1, .24, .162)], "crate" if i == 0 else "crat2", .0, 4, push=.0)
    return dict(hip=(0, .90, -.05 - .03 * u), lean=.26 - .30 * u, nod=.18 - .20 * u, look=.55 * g, hands=((-.25, y, z), (.25, y, z)), hold=[crates], feet=((-.12, .075, .08 - .02 * u), (.13, .075, -.05)), blink=.10 < t < .13 or .40 < t < .44 or .80 < t < .83, mouth=1 if .34 < t < .46 else 0)
CAST = {
    "pk_mother": dict(colors=C("dfae8c", "4a3a34", "7f95a6", "5c6470", "6a4c38", over="e0d6bc", trim="c9b994", **KIT), top="tee", low="pants", over="apron", hair="bob", fem=True, tall=.93, sleeve="roll", seed=1660),
    "pk_tofu": dict(colors=C("cf9a74", "2a2420", "e4e2d6", "3d4a58", "2e2a28", over="3f5f78", trim="2f4a60", hat="e8e4d6", **KIT), top="tee", low="pants", over="apron", hat="cap", hair="short", tall=1.0, sleeve="roll", seed=1661)}
CLIPS = {"pk_mother_pack": ("pk_mother", pack_, 48, 6.5, 16), "pk_tofu_unload": ("pk_tofu", unload_, 48, 6.5, 16)}


def draw(): cars(); cart()
