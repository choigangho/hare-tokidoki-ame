"""육교 가운데의 둥근 쉼터(QuietBridge.gd)의 그림과 쉬는 사람들. 실제 육교에서 본 것(물결 난간, 회색과 흰색을 엇갈린 타일, 등을 두른 나무 의자)을 바탕으로 했다.
이름은 br_ 로 시작한다. 다리 이름과 글은 지어낸 것이다. 한 눈금이 1/32 m."""
import numpy as np
from people import C, S_, V, keys
from brush import CLEAR, Canvas, STEP, mottle
from own.family import poly, S, perm_


def floor():
    n = 10; u = 6.272; W = n * u; c = Canvas(W, W, "s3", 1401, scale=S); d = c.d      # 한 장이 19.6 cm
    for j in range(n):
        for i in range(n):
            x, y = i * u + .16, j * u + .16; white = (i + j) % 2; k = d.choice(["s5", "s4", "s5", "s4", "s5", "s4"]) if white else d.choice(["s2", "s3", "s2", "s3", "s2"])
            c.rect(x, y, u - .32, u - .32, k); c.edge(x, y, u - .32, u - .32, "s5" if white else "s3", "s4" if white else "s2", .22)
            for _ in range(5): c.shift(x + d.uniform(0, 4.6), y + d.uniform(0, 5), d.uniform(.4, 1.6), d.uniform(.3, .8), d.choice([-1, -1, 1]))
    for _ in range(26): c.shift(d.uniform(0, W - 6), d.uniform(0, W - 4), d.uniform(3, 9), d.uniform(1, 3), -1)      # 밟아 앉은 때
    for _ in range(4): x, y = d.uniform(1, W - 3), d.uniform(1, W - 3); c.line(x, y, x + d.uniform(-4, 4), y + d.uniform(-4, 4), "k2", None, .2)
    c.save("br_tile", .7)
    c = Canvas(64, 9.3, "s4", 1402, scale=S); c.rect(0, 0, 64, 2.2, "s5"); [c.rect(x, 0, .25, 9.3, "s2") for x in np.arange(0, 64, 9.4)]; c.drips(0, 2.2, 64, 30, 20, -1); c.save("br_step", .6)


def paint():
    def coat(name, w, h, base, dark, seam, seed, rust=1.):
        c = Canvas(w, h, base, seed, scale=S); d = c.d; H, Wd = c.a.shape; n = mottle(H, Wd, .012, .22, seed); c.a[n + (mottle(H, Wd, .9, .9, seed + 1) - .5) * .5 < .16] = STEP[dark]      # 비에 씻겨 세로로 바랜 칠
        for x in np.arange(0, w, seam):
            c.rect(x, 0, .22, h, dark)
            for _ in range(int(4 * rust)): q = x + d.uniform(-1, 1.4); c.rect(q, d.uniform(0, h * .5), .3, d.uniform(1, h * .4), d.choice(["w5", "w4", "s4"]))
        for _ in range(int(w * h / 130 * rust)): x, y = d.uniform(0, w), d.uniform(0, h); c.rect(x, y, d.uniform(.2, .7), d.uniform(.2, .4), "w4"); c.rect(x + .1, y + .3, .18, d.uniform(.4, 2.2), "w5")
        c.save(name, .5)
    coat("br_rail", 64, 16, "b5", "b4", 47, 1410, .8); coat("br_rim", 64, 8, "b4", "b3", 47, 1411, .6); coat("br_side", 96, 24, "s6", "s5", 42, 1412, 1.1); coat("br_soffit", 96, 64, "s4", "s3", 48, 1413, 1.6)
    c = Canvas(64, 16, "s3", 1414, scale=S); d = c.d      # 볕에 바래 잿빛이 된 나무 살
    for _ in range(90): c.shift(d.uniform(0, 60), d.uniform(0, 16), d.uniform(4, 22), d.uniform(.15, .5), d.choice([-1, 1, 1]))
    [c.rect(d.uniform(0, 62), d.uniform(0, 15), .5, .4, "s1") for _ in range(14)]; c.save("br_slat", .9)
    c = Canvas(32, 16, "s0", 1415, scale=S); [c.shift(c.d.uniform(0, 30), c.d.uniform(0, 15), c.d.uniform(1, 6), .4, 1) for _ in range(30)]; c.save("br_frame", .7)
    c = Canvas(16, 16, "o6", 1416, scale=S); c.g[:] = 235; c.fade(0, 9, 16, 7, -1, 0, .5); c.save("br_globe", .1)
    c = Canvas(32, 10, "s4", 1417, scale=S); [c.shift(c.d.uniform(0, 30), c.d.uniform(0, 9), c.d.uniform(1, 5), .3, c.d.choice([-1, 1])) for _ in range(40)]; c.save("br_steel", .4)


def things():
    c = Canvas(22, 7, "o2", 1420, scale=S); c.edge(0, 0, 22, 7, "o4", "w1", .5); c.text("あさなぎ歩道橋", 11, 3.6, 2.7, "o5", None, "min"); [c.ring(x, 3.5, .35, "w1", "o4") for x in (1.3, 20.7)]; c.save("br_plate", .6)
    # 학교 아이들이 그린 부탁 말
    c = Canvas(19, 13, "s6", 1421, scale=S); c.rect(0, 9.8, 19, 3.2, "g4"); c.rect(0, 9.6, 19, .5, "g3"); c.ring(5.2, 8.6, 1.7, "k2", None, None, .5); c.ring(11.2, 8.6, 1.7, "k2", None, None, .5); [c.line(*q, "b3", None, .5) for q in ((5.2, 8.6, 7.4, 5.6), (7.4, 5.6, 10.4, 5.8), (10.4, 5.8, 11.2, 8.6), (7.4, 5.6, 8, 8.6), (8, 8.6, 10.4, 5.8))]
    c.ring(14.6, 4.9, 1.1, "o5", "o5"); c.rect(13.8, 6, 1.6, 2.6, "r4"); c.rect(13.8, 8.6, .6, 1.9, "b2"); c.rect(14.9, 8.6, .6, 1.9, "b2"); c.text("おりて わたろうね", 9.5, 2.2, 2.1, "r3"); c.edge(0, 0, 19, 13, "w5", "w3", .5); c.save("br_kids", .3)
    c = Canvas(40, 9, "t4", 1422, scale=S); c.rect(0, 0, 40, 1.5, "t5"); c.fade(0, 2, 40, 7, -1, 0, .8); [c.shift(x, 1.6, .5, 7, -1) for x in range(3, 40, 5)]; c.drips(0, 1.5, 40, 14, 12, -1); c.save("br_trough", .5)
    for n, (a, b, e) in enumerate((("o4", "o5", "o3"), ("r4", "r5", "r3"), ("s6", "s6", "b5"))):      # 메리골드, 사루비아, 흰 페튜니아
        c = Canvas(11, 13, None, 1430 + n, scale=S); d = c.d
        for _ in range(34): x, y = d.uniform(1, 9), d.uniform(5, 12); k = d.choice(["g3", "g2", "g4", "t2"]); c.line(x, y, x + d.uniform(-1.5, 1.5), y - d.uniform(.6, 1.8), k, 60, .55)
        for _ in range(9 if n != 1 else 7):
            x, y = d.uniform(1.6, 9.4), d.uniform(1.6, 7.4)
            if n == 1: c.line(5.5, 12, x, y, "g3", 50, .25); [c.ring(x + d.uniform(-.35, .35), y + i * .6, .42, e if i > 3 else b, a, 90) for i in range(6)]
            else: c.ring(x, y, d.uniform(.85, 1.25), e, a, 90); c.ring(x - .15, y - .2, .5, b, b, 110); c.ring(x, y, .18, "o2" if n == 0 else "g5", None, 90)
        c.save(f"br_flower{n}", .15)
    c = Canvas(16, 16, "r2", 1440, scale=S); [c.rect(x, 0, 1.3, 16, "r1") for x in range(0, 16, 4)]; [c.rect(0, y, 16, 1.3, "r1") for y in range(0, 16, 4)]; [c.rect(x + 2.4, 0, .3, 16, "o4") for x in range(0, 16, 8)]; [c.rect(0, y + 2.4, 16, .3, "o4") for y in range(0, 16, 8)]; c.save("br_plaid", .6)
    # 시장에서 본 장: 파가 삐죽 나온 장바구니, 기름 밴 고로케 봉투, 학생 가방
    c = Canvas(13, 24, None, 1441, scale=S); [c.line(7 + i * .9, 12, 8.6 + i * 1.1 + d_, 1 + i * .7, k, 50, .8) for i, (d_, k) in enumerate(((.2, "g3"), (-.3, "g4"), (.5, "g3")))]; [c.rect(7 + i * .9, 9.5, .8, 4, "s6") for i in range(3)]
    poly(c, [(1, 11), (12, 11), (12.6, 23.6), (.4, 23.6)], "o3"); [c.shift(x, 11, .25, 13, -1) for x in np.arange(1, 12.6, .9)]; [c.rect(.6, y, 11.9, .25, "o4") for y in np.arange(12, 23, .9)]; c.fade(0, 17, 13, 7, -1, 0, .7); c.line(3.4, 11, 4.2, 6.6, "w3", None, .5); c.line(4.2, 6.6, 8.2, 6.6, "w3", None, .5); c.line(8.2, 6.6, 9.4, 11, "w3", None, .5); poly(c, [(2, 11.2), (5.4, 9.2), (6.6, 11.2)], "s6"); c.save("br_bag", .4)
    c = Canvas(7, 7, None, 1442, scale=S); poly(c, [(.6, 1.4), (1.8, .8), (3.4, 1.4), (5, .7), (6.4, 1.5), (6.6, 6.9), (.4, 6.9)], "w6"); [c.ring(x, y, r, "w5", "w5") for x, y, r in ((2, 5.4, .9), (4.4, 5.9, .7), (5.4, 4.3, .5))]; c.rect(1.8, 2.8, 3.4, 1.7, "r3"); c.text("肉", 3.5, 3.7, 1.5, "s6"); c.save("br_sack", .4)
    c = Canvas(14, 13, None, 1443, scale=S); c.line(4, 4, 5, .8, "k2", None, .6); c.line(5, .8, 9, .8, "k2", None, .6); c.line(9, .8, 10, 4, "k2", None, .6); poly(c, [(.8, 4), (13.2, 4), (13.6, 12.6), (.4, 12.6)], "b1"); c.rect(.9, 4, 12.2, .5, "b3"); c.rect(2, 7.4, 10, 4.2, "b2"); c.edge(2, 7.4, 10, 4.2, "b3", "b0", .3); c.ring(11.8, 6.4, .8, "r4", "o5"); c.line(11.8, 4.4, 11.8, 5.8, "s5", None, .2); c.save("br_school", .4)
    c = Canvas(5, 27, None, 1444, scale=S); poly(c, [(1.9, 6), (3.1, 6), (4.4, 20), (2.9, 25), (2.1, 25), (.6, 20)], "b2"); [c.line(2.5, 6, x, 20, k, None, .3) for x, k in ((1.2, "b1"), (2.2, "b3"), (3.6, "b1"))]; c.rect(2.3, 24, .5, 2.6, "s4"); c.line(2.5, 6, 2.5, 1.6, "w4", None, .5); c.line(2.5, 1.6, 1.3, .7, "w4", None, .5); c.line(1.3, .7, .5, 2, "w4", None, .5); c.save("br_brolly", .3)      # 잊고 간 우산
    for n, flip in enumerate((1, -1)):      # 비둘기
        c = Canvas(9, 7, None, 1450 + n, scale=S); X = lambda x: x if flip > 0 else 9 - x
        poly(c, [(X(.3), 3.4), (X(3), 2.3), (X(6.4), 2.5), (X(7), 4), (X(5.2), 5.5), (X(3), 5.3)], "s3"); poly(c, [(X(1.4), 3.2), (X(4.6), 2.9), (X(4), 4.6)], "s4"); c.line(X(1.6), 4.1, X(4), 4, "k2", None, .35); head = (7.2, 1.5) if n == 0 else (7.6, 4.6)
        c.line(X(6.2), 3, X(head[0]), head[1], "t3", None, 1.3); c.ring(X(head[0]), head[1], .8, "b2", "s3"); c.rect(X(head[0] + .9) - .2, head[1], .7, .3, "k2"); c.rect(X(head[0] + .2), head[1] - .2, .25, .25, "r4"); [c.line(X(x), 5.2, X(x + .2), 6.7, "r3", None, .3) for x in (3.8, 4.8)]; c.save(f"br_dove{n}", .2)


def ground():
    """다리 끝의 돌바닥: 닳아 둥글어진 작은 돌을 줄 맞춰 깔고, 다리에서 학교 쪽으로 판돌 한 줄이 지난다"""
    W, H, hh = 64, 48, 3.2; c = Canvas(W, H, "s1", 1480, scale=S); d = c.d
    for j in range(15):
        x = -d.uniform(0, 5); first = x; y = j * hh
        while x < W + first - .5:
            w = min(d.uniform(4.2, 6.6), W + first - x); w = w if W + first - x - w > 2.5 else W + first - x; k = d.choice(["s3", "s3", "s4", "s3", "s2", "s3", "s4"])
            for o in (0, W):
                c.rect(x + o + .2, y + .25, w - .45, hh - .5, k); c.rect(x + o + .5, y + .3, w - 1.1, .35, {"s2": "s3", "s3": "s4", "s4": "s5", "w5": "s4"}[k]); c.rect(x + o + .4, y + hh - .6, w - .9, .35, {"s2": "s1", "s3": "s2", "s4": "s3", "w5": "w4"}[k])
                [c.rect(x + o + a, y + b, .3, .3, "s1") for a in (.1, w - .4) for b in (.15, hh - .5)]
            x += w
    for _ in range(70): x, y = d.uniform(0, W - 3), d.randrange(15) * hh - .1; c.rect(x, y, d.uniform(.6, 2.6), .35, d.choice(["g2", "g3", "g2"]))      # 틈의 이끼
    c.save("br_cobble", .8)
    c = Canvas(48, 41.6, "s2", 1481, scale=S); d = c.d
    for j in range(4):
        for i in range(-1, 3): x = i * 20.8 + (j % 2) * 10.4; w = 20.5; k = d.choice(["s4", "s5", "s4"]); c.rect(x, j * 10.4 + .15, w, 10.1, k); c.edge(x, j * 10.4 + .15, w, 10.1, "s5", "s3", .3); [c.shift(x + d.uniform(0, 17), j * 10.4 + d.uniform(.5, 9), d.uniform(.5, 3), d.uniform(.3, .8), d.choice([-1, 1])) for _ in range(16)]
    c.save("br_flag", .8)
    c = Canvas(32, 8, "s6", 1482, scale=S)      # 차 막는 쇠판: 흰 바탕에 주황 빗금
    for x in range(-8, 40, 8): poly(c, [(x, 8), (x + 4, 8), (x + 8, 0), (x + 4, 0)], "r4")
    [c.rect(x, d_, .5, .5, "w4") or c.rect(x + .1, d_ + .5, .25, c.d.uniform(.8, 2.6), "w5") for x, d_ in ((1, 1), (15, 1), (30, 1), (8, 5), (23, 5))]; c.save("br_guard", .6)
    c = Canvas(21, 23, "r3", 1483, scale=S); c.edge(0, 0, 21, 23, "r4", "r1", .6); c.rect(10.3, 1.4, .4, 20, "r1"); c.rect(1.6, 2, 7.8, 5, "s6"); c.text("ホース", 5.5, 3.5, 2.2, "r2"); c.text("格納箱", 5.5, 5.7, 1.9, "r2"); c.rect(11.6, 10, .8, 3.2, "s5"); [c.rect(13, y, 5.6, .35, "r1") for y in (3, 4.2, 5.4)]; c.drips(1, 1, 19, 12, 18, -1); c.rect(0, 21.6, 21, 1.4, "r1"); c.save("br_hose", .7)
    c = Canvas(20, 20, None, 1484, scale=S); R = 9.9; yy, xx = np.mgrid[0:c.a.shape[0], 0:c.a.shape[1]] / c.s - 10; rr = np.hypot(xx, yy); b = yy + .045 * xx ** 2      # 굽은 거울: 둥글게 휜 길과 비탈
    for lo, k in ((-99, "v4"), (-5.5, "r5"), (-3, "o5"), (-1.4, "g3"), (1.2, "s5"), (2.4, "s3"), (6, "s2")): c.a[b > lo] = STEP[k]
    c.a[(np.abs(xx - .6) < .9 + .22 * np.maximum(yy - 1.5, 0)) & (b > 1.8)] = STEP["s4"]; c.a[(xx < -4) & (b > -5) & (b < 1.2)] = STEP["s5"]; c.a[(xx < -4) & (b > -6.4) & (b < -4.8)] = STEP["k3"]; c.a[rr > 8.9] = STEP["r4"]; c.a[rr > R] = CLEAR; c.g[(rr < 8.9) & (b < -1.4)] = 90; c.save("br_mirror", .2)
    c = Canvas(24, 12, "s6", 1485, scale=S); c.edge(0, 0, 24, 12, "s5", "s2", .4); c.rect(.8, .8, 22.4, 3.6, "b3"); c.text("車はここまで", 12, 2.7, 2.8, "s6"); c.text("この先 歩いてどうぞ", 12, 7.2, 2.1, "k2"); c.text("坂の町内会", 12, 10, 1.6, "b3"); c.save("br_stop", .3)
    c = Canvas(20, 7, None, 1486, scale=S); d = c.d
    for _ in range(150): x = d.gauss(10, 3.6); y = 6.6 - abs(d.gauss(0, 1)) * max(.3, 2.6 - abs(x - 10) * .3); c.rect(x, max(0, y), d.uniform(.5, 1.1), d.uniform(.3, .6), d.choice(["o2", "w4", "g3", "o3", "g2", "w5"]))
    c.save("br_heap", .3)      # 쓸어 모은 잎


# --- 사람
KIT = dict(uchi="e4dcc4", uchi2="3f6480", logw="b88a58", croq="b0702c", paper="e4d2a8", can="b8493a", canrim="cfd0cc", leaf="6a8a4a")
def fan_(t):
    """의자에 걸터앉아 숨을 고르며 부채질을 한다. 이따금 철길 쪽을 보고, 무릎을 두드린다"""
    k = keys(t, (0, 0), (.58, 0), (.64, 1), (.86, 1), (.94, 0)); w = S_(t, 7) * (1 - k); g = keys(t, (0, 0), (.22, 0), (.32, 1), (.50, 1), (.60, 0)); b = abs(S_(t, 9)) * k
    def uchiwa(f, ends, face):
        h = ends[1][0]; x = V(.5, .1, .8); x = x / np.linalg.norm(x); u = V(-.55 - .22 * w + .5 * k, .75 - .3 * k, .25 + .3 * k); u = u / np.linalg.norm(u); f.limb(h - u * .05, h + u * .10, .006, .006, "logw")
        f.stack(h + u * .09, h + u * .30, [(0, .045, .007), (.22, .094, .007), (.6, .106, .007), (.86, .076, .007), (1, .03, .007)], "uchi"); f.stack(h + u * .088, h + u * .155, [(0, .048, .010), (.6, .094, .010), (1, .102, .010)], "uchi2")      # 아래쪽만 쪽빛으로 물들인 부채
    return dict(sit=1, hip=(0, .50, -.04), feet=((-.10, .075, .23), (.11, .075, .27)), lean=.16 + .05 * k, nod=.12 - .12 * g + .12 * k, look=-.60 * g, tilt=.05 * g, hands=((-.13, .63 + .05 * b, .17), (.19 - .03 * w - .04 * k, .82 - .16 * k + .012 * w, .27 - .03 * k)), hold=[uchiwa], blink=.14 < t < .17 or .52 < t < .55 or .80 < t < .84, mouth=0, pole=(.7, -.8, -.1))
def lean_(t):
    """난간에 두 팔을 걸치고 철길 끝을 본다. 캔 커피를 한 모금 마시고, 발끝으로 바닥을 톡톡 친다"""
    u = keys(t, (0, 0), (.30, 0), (.38, 1), (.48, 1), (.58, 0)); g = keys(t, (0, 0), (.62, 0), (.70, 1), (.88, 1), (.96, 0)); b = S_(t, 2); tap = max(0, S_(t, 11)) * (.64 < t < .86)
    def can(f, ends, face):
        h = ends[1][0]; a = V(0, .05 * (1 - .7 * u), .05 * u); f.stack(h + V(-.02, -.02, .035) - a, h + V(-.02, .02, .035) + a, [(0, .030, .030), (1, .030, .030)], "can", push=.01); f.stack(h + V(-.02, .02, .035) + a, h + V(-.02, .026, .035) + a * 1.1, [(0, .027, .027), (1, .025, .025)], "canrim", push=.01)
    return dict(hip=(.03, .895, -.15), lean=.40 - .10 * u + .006 * b, nod=-.20 - .22 * u + .05 * b, look=.45 * g - .10, tilt=.04 * g, feet=((-.09, .075, -.22), (.10, .075 + .03 * tap, -.06)), hands=((-.05, 1.15, .36), (.07 - .03 * u, 1.17 + .20 * u, .37 - .12 * u)), hold=[can], blink=.20 < t < .23 or .40 < t < .47 or .78 < t < .81, mouth=0, pole=(.55, -.83, .1))
def bite_(t):
    """시장에서 산 고로케를 종이째 들고 후후 불다가 한 입 베어 문다"""
    u = keys(t, (0, 0), (.06, 1), (.30, 1), (.36, 1.25), (.42, 1.25), (.50, 0), (.90, 0)); ch = .44 < t < .80; g = keys(t, (0, 0), (.54, 0), (.62, 1), (.80, 1), (.88, 0)); eat = t > .40
    def croq(f, ends, face):
        m = (ends[0][0] + ends[1][0]) / 2 + V(0, .02, .02); f.stack(m + V(0, -.005, 0), m + V(0, .075 - .018 * eat, .008), [(0, .036, .016), (.7, .042, .018), (1, .030, .012)], "croq", push=.02); f.stack(m + V(0, -.06, 0), m + V(0, .035, .006), [(0, .034, .018), (1, .048, .024)], "paper", .2, 4, push=.03)
    return dict(sit=1, hip=(0, .50, -.04), feet=((-.07, .075, .28), (.08, .075, .24)), lean=.12 + .05 * u, nod=.12 + .08 * min(1, u) - .10 * g, look=.50 * g, hands=((-.05, .80 + .20 * u, .25 - .02 * u), (.05, .80 + .20 * u, .25 - .02 * u)), hold=[croq], mouth=2 if .33 < t < .40 else (1 if (ch and int(t * 40) % 2) or .08 < t < .28 else 0), blink=.36 < t < .42 or .70 < t < .73, pole=(.75, -.75, -.1))


def sweep_(t):
    """대비로 잎을 쓸어 모은다. 세 번 쓸고 허리를 펴 비탈 위를 본다"""
    r = keys(t, (0, 0), (.62, 0), (.70, 1), (.90, 1), (.98, 0)); q = S_(t, 5) * (1 - r)
    def broom(f, ends, face):
        a, b = ends[1][0], ends[0][0]; u = (b - a) / np.linalg.norm(b - a); tip = b + u * ((b[1] - .28) / max(.3, -u[1])); f.limb(a - u * .22, tip, .011, .011, "logw"); f.stack(tip + u * .24, tip - u * .05, [(0, .105, .045), (.6, .060, .035), (1, .022, .022)], "twig", .1, 6)
    return dict(hip=(.02 * q, .895, -.03), lean=.26 - .20 * r, nod=.26 - .44 * r, look=.35 * r, twist=.16 * q, hands=((-.02 + .12 * q, .86, .33), (.12 - .03 * q, 1.12 + .02 * r, .22)), hold=[broom], feet=((-.13, .075, .06), (.13, .075, -.06)), blink=.30 < t < .33 or .78 < t < .81, mouth=0, pole=(.8, -.5, -.3))


CAST = {
    "br_sweeper": dict(colors=C("c8926c", "bdb8ae", "8a9a94", "55524a", "3a302a", over="5a5f48", trim="4a4f3c", twig="8a6a3c", hat="c9b47c", **KIT), top="tee", low="pants", over="apron", hat="cap", hair="short", old=1, tall=.95, fat=1.02, sleeve="roll", hunch=.02, seed=1464),
    "br_gran": dict(colors=C("dba988", "bcb5ac", "7d6a8c", "4c4a50", "6a5648", over="b9c2b4", trim="a9b4a6", **KIT), top="tee", low="pants", over="jacket", mane=perm_, face="round", fem=True, old=1, tall=.87, fat=1.07, hunch=.045, sleeve="roll", seed=1461),
    "br_boy": dict(colors=C("d8a07a", "241e20", "ecece6", "2e3444", "e4e2de", **KIT), top="tee", low="pants", hair="mess", tall=.99, fat=.94, sleeve="short", seed=1462),
    "br_clerk": dict(colors=C("e6b494", "3e2a26", "a9c0c4", "3c4258", "4a3430", **KIT), top="shirt", low="skirt", hair="bob", fem=True, face="soft", tall=.95, fat=.97, sleeve="roll", hunch=.01, seed=1463),
}
CLIPS = {"br_sweeper_sweep": ("br_sweeper", sweep_, 48, 6.5, 16), "br_gran_fan": ("br_gran", fan_, 48, 7, 16), "br_boy_lean": ("br_boy", lean_, 48, 6, 16), "br_clerk_bite": ("br_clerk", bite_, 48, 6.5, 16)}


def draw(): floor(); paint(); things(); ground()
