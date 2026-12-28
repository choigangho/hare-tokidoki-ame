"""꽃집 花みづき 의 그림. 앞은 물통을 늘어놓은 처마 밑 마당, 안은 흰 쇠틀에 유리를 끼운 온실이다.
꾸밈은 꽃집의 정석(함석 물통, 층층이 놓은 받침, 싸 주는 탁자와 종이 두루마리와 끈, 찬 장)이고
색은 젖은 돌과 칠이 벗겨진 흰 쇠, 해묵은 초록이다. 꽃잎과 잎은 leaf.gdshader 가 뒤에서 든 볕을 비쳐 낸다(glow 가 비치는 정도)."""
import math

import numpy as np
from brush import CLEAR, STEP, Canvas, HUSH
from parts import bricks, mortar
from people import C, S_, V, keys
from ramen import T, plank
from uta import rub

for names, how in (("brick", (.5, 1.0, .75)), ("floor", (.45, 1.0, .85)), ("wood", (.4, 1.0, .85)), ("canvas", (.4, 1.05, .9)), ("iron", (.4, 1.1, .8)), ("gable", (.3, 1.05, .8)), ("zinc", (.35, 1.0, .8))):
    HUSH["hn_" + names] = how

F = 1 / 6      # 꽃은 두 배 잘게 찍는다


def petal(c, cx, cy, a, r0, r1, w, k, lo, hi, tip=1., vein=True):
    """가운데에서 a 쪽으로 뻗은 꽃잎 하나. 안쪽은 짙고 끝은 밝다"""
    s = c.s; yy, xx = np.mgrid[0:c.a.shape[0], 0:c.a.shape[1]]; x, y = (xx + .5) / s - cx, (yy + .5) / s - cy
    u = (x * math.sin(a) - y * math.cos(a) - r0) / (r1 - r0); v = (x * math.cos(a) + y * math.sin(a)) / w
    wide = np.sqrt(np.clip(1 - (np.clip(u, 0, 1) * 2 - 1.15) ** 2 / 1.33, 0, 1)) if tip >= 1 else np.clip(np.sin(np.clip(u, 0, 1) ** .7 * math.pi), 0, 1) ** tip
    m = (u >= 0) & (u <= 1) & (np.abs(v) < wide)
    t = lo + (hi - lo) * u + .5 * (v < -.3 * wide) - .9 * (v > .55 * wide) - (np.abs(v) < .10) * .8 * vein
    top = len([n for n in STEP if n[0] == k]) - 1; lev = np.clip(np.round(t), 0, top).astype(int); lut = np.array([STEP[f"{k}{i}"] for i in range(top + 1)], np.uint8)
    c.a[m] = lut[lev][m]; c.g[m] = 150
    edge = m & ~(np.roll(m, 1, 0) & np.roll(m, -1, 0) & np.roll(m, 1, 1) & np.roll(m, -1, 1)) & (v > 0); c.a[edge] = lut[np.clip(lev - 1, 0, top)][edge]


def sprite(w, h, seed): return Canvas(w, h, None, seed, scale=6)


def blossoms():
    c = sprite(5.4, 5.4, 1501)                                                            # 장미
    for j, (n, r0, r1, w, lo, hi) in enumerate(((6, .5, 2.6, 1.25, 1.4, 4.2), (5, .2, 1.9, 1.0, 1.2, 3.8), (4, 0, 1.25, .7, 1, 3.2), (3, 0, .7, .4, .6, 2.4))): [petal(c, 2.7, 2.7, i * math.tau / n + j * .5, r0, r1, w, "r", lo, hi, vein=False) for i in range(n)]
    c.save("hn_f0", .3)
    c = sprite(6.4, 6.4, 1502)                                                            # 거베라
    [petal(c, 3.2, 3.2, i * math.tau / 17 + .1, .8, 3.1, .42, "o", 2.4, 4.6) for i in range(17)]; [petal(c, 3.2, 3.2, i * math.tau / 14, .5, 2.2, .36, "o", 1.8, 3.8) for i in range(14)]; c.ring(3.1, 3.1, 1.05, "w1", "o1", 40, .4); [c.rect(3.15 + math.cos(a) * r, 3.15 + math.sin(a) * r, F, F, "o4") for r in (.4, .75) for a in np.arange(0, 6.2, .7)]; c.save("hn_f1", .3)
    c = sprite(7, 7, 1503)                                                                # 백합
    [petal(c, 3.5, 3.5, i * math.tau / 6 + (.5 if i % 2 else 0) * .0, .1, 3.4, .86, "s", 3.4, 6.4, .9) for i in (0, 2, 4, 1, 3, 5)]; c.ring(3.4, 3.4, .5, "t4", "g4", 80, .4)
    for a in np.arange(.3, 6.2, 1.05): c.line(3.5, 3.5, 3.5 + math.sin(a) * 1.5, 3.5 - math.cos(a) * 1.5, "g5", 90, F); c.rect(3.4 + math.sin(a) * 1.55, 3.4 - math.cos(a) * 1.55, .34, .5, "o1", 0)
    c.save("hn_f2", .3)
    c = sprite(5.6, 5.6, 1504)                                                            # 국화
    for n, r1, lo, hi in ((20, 2.7, 1.6, 4.4), (16, 2.1, 1.8, 4.8), (12, 1.5, 2, 5), (8, .9, 2.4, 5)): [petal(c, 2.8, 2.8, i * math.tau / n + r1, .1, r1, .27, "v", lo, hi, vein=False) for i in range(n)]
    c.save("hn_f3", .3)
    c = sprite(4.6, 5, 1505)                                                              # 튤립(옆모습)
    for a, k0 in ((-.34, 1.4), (.34, 1.2), (0, 2.2)): petal(c, 2.3 + a * .6, 4.9, a * .7, 0, 4.6, 1.25, "p", k0 * .6, k0 * .6 + 1.4, .8)
    c.save("hn_f4", .3)
    c = sprite(9, 9, 1506)                                                                # 수국 한 송이
    for _ in range(46):
        r, a = 3.6 * c.d.random() ** .5, c.d.uniform(0, 6.28); x, y = 4.5 + math.cos(a) * r, 4.5 + math.sin(a) * r; b = c.d.uniform(0, 1.5); lo = 2.6 - .5 * (y > 5) - .5 * (r > 2.8)
        [petal(c, x, y, b + i * math.pi / 2, .05, .95, .46, "b", lo, lo + 1.8, vein=False) for i in range(4)]; c.rect(x - F / 2, y - F / 2, F, F, "s6")
    c.save("hn_f5", .3)
    c = sprite(9, 10, 1507)                                                               # 안개꽃
    for _ in range(26):
        x, y = c.d.uniform(1, 8), c.d.uniform(.8, 6.5); c.line(4.5, 10, x, y, "t3", 60, F)
    for _ in range(80): x, y = c.d.gauss(4.5, 1.9), c.d.gauss(3.6, 1.6); c.rect(x, y, .34, .34, "s6", 90); c.rect(x + .17, y + .34, F, F, "s4", 60)
    c.save("hn_f6", .2)
    c = sprite(5, 5, 1508)                                                                # 카네이션
    for n, r1, w in ((11, 2.4, .7), (9, 1.8, .6), (7, 1.2, .5), (4, .7, .4)): [petal(c, 2.5, 2.5, i * math.tau / n + r1 * 2, .1, r1 * c.d.uniform(.88, 1.03), w, "p", .4, 2.2, vein=False) for i in range(n)]
    c.save("hn_f7", .3)


def leaves():
    c = sprite(3.4, 9, 1510); petal(c, 1.7, 9, 0, 0, 8.8, 1.5, "t", 1.4, 3.6, .8); c.save("hn_l0", .3)                      # 긴 잎
    c = sprite(6, 14, 1511); c.line(3, 14, 3, 1, "t2", 60, .3)                                                               # 둥근 잎이 마주난 가지
    for i in range(7): y = 12.4 - i * 1.7; r = 1.15 - i * .07; [petal(c, 3, y, s * 1.35, .1, r * 2.1, r * .8, "t", 2.2, 4.6, vein=False) for s in (-1, 1)]
    petal(c, 3, 1.4, 0, 0, 1.3, .5, "t", 3, 4.6); c.save("hn_l1", .3)
    c = sprite(12, 20, 1512)                                                                                                 # 고사리
    for i in range(80):
        u = i / 79; x, y = 6 + 1.6 * math.sin(u * 1.8), 20 - 19 * u; c.rect(x, y, .3, .3, "g2", 60); l = 5.2 * math.sin(min(1, u * 1.1 + .12) * math.pi) ** .8
        if i % 3 == 0: [petal(c, x, y, s * (1.15 - .35 * u), 0, max(.5, l), .42, "g", 1.8, 4.2) for s in (-1, 1)]
    c.save("hn_fern", .3)
    c = sprite(9, 30, 1513)                                                                                                  # 늘어진 담쟁이
    for k in range(3):
        x0 = 2.4 + k * 2.1; l = (29, 22, 26)[k]
        for i in range(l * 3): c.rect(x0 + math.sin(i * .11 + k) * .7, i / 3, .24, .4, "g2", 40)
        for i in range(1, l, 2): x = x0 + math.sin(i * .33 + k) * .7; a = math.pi + c.d.uniform(-1.3, 1.3); r = c.d.uniform(1.3, 2.); [petal(c, x, i, a + d, 0, r * (1 if d == 0 else .75), .52, "g", 1.4, 3.8 + (k == 1) * .6) for d in (-.8, .8, 0)]
    c.save("hn_ivy", .3)
    c = sprite(13, 13, 1514)                                                                                                 # 갈라진 넓은 잎
    petal(c, 6.5, 12.6, 0, 0, 12, 5.8, "t", 1.2, 3.4, 1.0)
    for i in range(5):
        for s in (-1, 1): y = 10 - i * 1.8; c.line(6.5, y + .8, 6.5 + s * 5.6, y - 2.2, "t4", 120, F); [c.rect(6.5 + s * (2.8 + q), y - .2 - q * .52, .5, .34, None) for q in np.arange(0, 3.4, .3)]
    c.save("hn_broad", .3)
    c = Canvas(3, 32, "t2", 1515); [c.shift(x * T, 0, T, 32, (-1, 0, 1, 1, 0, 0, -1, -1, -1)[x]) for x in range(9)]; c.light(0, 0, 3, 32, 60); c.save("hn_stem")


def shell():
    c = Canvas(96, 96, "s4", 1520); bricks(c, 0, 0, 96, 96, "s", 4); c.fade(0, 60, 96, 36, -1, 0, .8)                        # 흰 회를 칠한 벽돌
    for _ in range(26): x, y = c.d.uniform(0, 90), c.d.uniform(0, 92); c.specks(x, y, 7, 4, 5, -1); c.rect(x + 1, y + 1, c.d.uniform(1, 4), c.d.uniform(.7, 2), "r2" if c.d.random() < .5 else "r3")
    c.drips(0, 0, 96, 20, 70); [c.shift(c.d.uniform(0, 90), c.d.uniform(70, 94), c.d.uniform(2, 8), T * 2, -1) for _ in range(40)]; c.fade(0, 84, 96, 12, -1, 0, 1); c.save("hn_brick")
    c = Canvas(96, 96, "s2", 1521)                                                                                           # 물 젖은 판돌
    for j in range(4):
        x = -(j % 2) * 12
        while x < 96: a, b = max(0, x), min(96, x + 24); c.rect(a, j * 24, b - a, 24, f"s{2 + (c.d.random() < .3)}"); c.specks(a, j * 24, b - a, 24, 30, c.d.choice([1, -1])); c.edge(a, j * 24, b - a, 24, "s3", "k1", T * 2); x += 24
    for _ in range(9): x, y, r = c.d.uniform(6, 86), c.d.uniform(6, 86), c.d.uniform(3, 9); c.fade(x - r, y - r * .6, r * 2, r * 1.2, -1, .7, .3)
    for _ in range(34): x, y = c.d.uniform(0, 94), c.d.uniform(0, 94); k = c.d.choice(["p1", "s6", "t3", "t2", "o3", "v3"]); c.rect(x, y, 1, T * 2, k); c.rect(x + T, y - T, T * 2, T, k)
    c.save("hn_floor")
    c = Canvas(32, 32, "s5", 1522); c.specks(0, 0, 32, 32, 60, -1); [(c.rect(x, y, c.d.uniform(.6, 2.4), T * 2, "o1"), c.rect(x, y + T * 2, T * 2, T, "o0")) for x, y in ((c.d.uniform(0, 29), c.d.uniform(0, 31)) for _ in range(20))]; c.save("hn_iron")
    c = Canvas(96, 48, "w3", 1523); plank(c, 0, 0, 96, 48, "w", 3, 8, False); c.fade(0, 0, 96, 48, 1, .3, .3); c.specks(0, 0, 96, 48, 60, -1); c.save("hn_wood")
    c = Canvas(156, 64, "t3", 1524)                                                                                          # 물 빠진 초록 천막
    for x in range(0, 156, 13): c.shift(x, 0, 13, 64, (0, 1, 0, -1)[x // 13 % 4]); c.rect(x, 0, T, 64, "t1"); c.fade(x + 1, 0, 5, 64, 1, .4, .1, True)
    c.fade(0, 0, 156, 24, -1, .9, 0); c.drips(0, 0, 156, 40, 60); c.drips(0, 10, 156, 20, 50, 1); c.specks(0, 0, 156, 64, 80, -1); c.save("hn_canvas")
    c = Canvas(156, 11, "t3", 1525); [c.rect(x, 0, T, 11, "t1") for x in range(0, 156, 13)]; c.rect(0, 0, 156, T * 2, "t5"); c.fade(0, 5, 156, 6, -1, 0, .7)
    for x in range(0, 156, 13): [c.rect(x + q * T, 11 - 2.6 * (1 - math.sin((q + .5) * T / 13 * math.pi)) , T, 3, None) for q in range(39)]
    for i, w in enumerate("花みづき"): c.text(w, 54 + i * 16, 4.6, 7.4, "s6", None, "min")
    c.save("hn_valance")
    c = Canvas(30, 82, None, 1526)                                                                                           # 온실의 유리 여닫이문
    for a in ((0, 0, 30, 3), (0, 79, 30, 3), (0, 0, 2.6, 82), (27.4, 0, 2.6, 82), (0, 52, 30, 2.4), (0, 26, 30, 1.2), (14.4, 0, 1.2, 53)): c.rect(*a, "s5"); c.edge(*a, "s6", "s3", T)
    c.rect(2.6, 54.4, 24.8, 24.6, "s4"); c.edge(2.6, 54.4, 24.8, 24.6, "s3", "s6", T); c.edge(6, 58, 18, 17.6, "s6", "s2", T); c.rect(24.6, 46, 1.6, 8, "o2"); c.edge(24.6, 46, 1.6, 8, "o4", "o0", T); c.fade(2.6, 66, 24.8, 13, -1, 0, .8)
    for _ in range(26): x, y = c.d.uniform(0, 28), c.d.uniform(54, 81); c.rect(x, y, c.d.uniform(.4, 1.6), T * 2, "o1")
    rub(c, 25.4, 50, 3, 5, 30, -1); c.save("hn_door")
    c = Canvas(26, 34, "s5", 1527); c.rect(0, 0, 26, 34, "t1"); c.edge(0, 0, 26, 34, "w3", "w1", 1.2); c.text("本日の花", 13, 5, 4.4, "s6", None, "min"); c.rect(4, 8.4, 18, T, "s4")
    for i, w in enumerate(("ばら", "ゆり", "菊", "かすみ草")): c.text(w, 8.6, 12.4 + i * 5, 3.2, ("p2", "s6", "v5", "s5")[i], None, "min"); c.text(("二百", "三百", "百五十", "百")[i], 19, 12.4 + i * 5, 2.8, "s5", None, "min")
    c.specks(1, 1, 24, 32, 30, 1); c.fade(1, 20, 24, 13, 1, 0, .2); c.save("hn_slate")


def goods():
    c = Canvas(34, 10, "s4", 1530)                                                                                           # 함석 물통: 한 바퀴
    for x in range(102): c.shift(x * T, 0, T, 10, c.d.choice([0, 0, 1, -1]))
    for y in (1.2, 6.8): c.rect(0, y, 34, T * 2, "s6"); c.rect(0, y + T * 2, 34, T, "s2")
    c.rect(0, 0, 34, T, "s6"); c.fade(0, 6, 34, 4, -1, 0, .9); [c.rect(c.d.uniform(0, 33), c.d.uniform(7, 9.6), c.d.uniform(.4, 1.4), T, "o1") for _ in range(16)]; c.rect(16, 0, T * 2, 10, "s3"); c.save("hn_zinc")
    c = Canvas(34, 10, "b3", 1531); c.rect(0, 0, 34, 1, "b1"); c.rect(0, 9, 34, 1, "b1"); [(c.rect(x, y, c.d.uniform(.6, 1.6), c.d.uniform(.4, 1), "k1"), c.rect(x, y - T, 1, T, "o1")) for x, y in ((c.d.uniform(0, 32), c.d.uniform(1, 9)) for _ in range(9))]; c.fade(0, 5, 34, 5, -1, 0, .6); c.save("hn_enamel")      # 법랑 통
    c = Canvas(24, 8, "r3", 1532); [c.shift(0, y * T, 24, T, c.d.choice([0, 0, 1, -1])) for y in range(24)]; c.rect(0, 0, 24, 2, "r4"); c.rect(0, 2, 24, T, "r1"); c.specks(0, 3, 24, 5, 20, 1); [c.rect(c.d.uniform(0, 22), c.d.uniform(4, 7.6), c.d.uniform(.6, 2), T, "s4") for _ in range(14)]; c.save("hn_pot")
    c = Canvas(64, 20, "s3", 1533); [c.specks(0, 0, 64, 20, 60, b) for b in (1, -1)]; c.rect(0, 0, 64, T * 2, "s5"); [c.shift(c.d.uniform(0, 58), c.d.uniform(6, 19), c.d.uniform(2, 7), T * 2, -1) for _ in range(30)]; [c.rect(c.d.uniform(0, 60), c.d.uniform(12, 19.4), c.d.uniform(1, 4), T * 2, "g3") for _ in range(40)]; c.save("hn_stone")      # 돌 물확
    for n, (k, lo) in enumerate((("w", 5), ("s", 5), ("p", 1))): c = Canvas(16, 6, f"{k}{lo}", 1534 + n); [c.rect(0, y * T, 16, T, f"{k}{lo + (y % 5 == 0) - (y % 5 == 3)}") for y in range(18)]; c.save(f"hn_roll{n}")      # 종이 두루마리
    for n, k in enumerate(("r3", "s5", "t4", "o3", "v3")): c = Canvas(5, 2, k, 1538 + n); [c.shift(0, y * T, 5, T, (1, 0, -1)[y % 3]) for y in range(6)]; c.save(f"hn_reel{n}")
    c = Canvas(9, 6.4, None, 1545); c.rect(0, 0, 9, 4.6, "s6"); c.edge(0, 0, 9, 4.6, "s6", "w4", T); c.text("一五〇", 4.5, 2.3, 2.6, "k1", None, "min"); c.rect(4.2, 4.6, T * 2, 1.8, "w4"); c.save("hn_tag")
    c = Canvas(30, 60, None, 1546)                                                                                           # 찬 장의 앞틀
    for a in ((0, 0, 30, 7), (0, 55, 30, 5), (0, 0, 2.4, 60), (27.6, 0, 2.4, 60), (14.2, 7, 1.6, 48)): c.rect(*a, "s5"); c.edge(*a, "s6", "s2", T)
    c.text("生花", 15, 3.6, 4.4, "t2", None, "min"); c.rect(12, 28, .8, 8, "s3"); c.rect(17.2, 28, .8, 8, "s3"); [c.rect(4 + i * 1.4, 56.6, .8, 2, "k1") for i in range(16)]; c.fade(0, 40, 30, 20, -1, 0, .5); c.save("hn_keeper")
    c = Canvas(64, 64, "b2", 1547); mortar(c, 0, 0, 64, 64, "b", 3); [c.rect(0, y, 64, T, "b1") for y in range(0, 64, 8)]; c.save("hn_cold")
    c = Canvas(12, 9, None, 1548); c.turned(6, 0, [(0, .6), (1, .8), (1.2, 1.4), (4, 5), (5.4, 5.6)], "s", 4.6); c.ring(6, 6.2, 1.5, "o5", "o5", 235); c.save("hn_lamp", .3)
    c = Canvas(28, 18, "w5", 1549); c.rect(0, 0, 28, 18, "s4"); [c.shift(0, y * 1., 28, T, -1) for y in range(18)]; [c.line(c.d.uniform(1, 24), c.d.uniform(1, 16), c.d.uniform(1, 24), c.d.uniform(1, 16), "t3", None, T * 1.5) for _ in range(9)]; [c.rect(c.d.uniform(1, 26), c.d.uniform(1, 16), 1, T * 2, c.d.choice(["t3", "p1", "t2", "s6"])) for _ in range(40)]; c.line(18, 4, 23, 9, "k2", None, .6); c.line(18, 8, 23, 5, "k2", None, .6); c.ring(24.4, 10, 1.3, "r2", None, None, .5); c.ring(24.6, 4.4, 1.3, "r2", None, None, .5); c.save("hn_cuttings")      # 줄기를 다듬던 신문지


# ---- 사람
def posy(n, wrap=True):
    """손에 든 꽃다발"""
    def go(f, ends, face):
        a = (ends[0][0] + ends[1][0]) / 2 + V(0, .02, .03)
        if wrap: f.stack(a + V(0, -.13, 0), a + V(0, .15, .02), [(0, .022, .022), (.5, .045, .045), (1, .10, .09)], "paper", .12, 3)
        for i in range(n): q = i * 2.4; r = .022 * math.sqrt(i + .4); p = a + V(math.cos(q) * r * 1.5, .20 + .03 * math.cos(i * 1.7) - r * .4, .02 + math.sin(q) * r * 1.3); f.limb(p + V(0, -.05, 0), p, .008, .010, "leaf"); f.limb(p, p + V(0, .012, .004), .024, .020, ("bloom", "bloom2", "bloom3")[i % 3], .3, i, push=.01)
    return go
def shears(f, ends, face): h = ends[1][0]; f.limb(h, h + V(-.07, .01, .03), .006, .004, "steel", push=.05); f.limb(h, h + V(-.065, .03, .03), .006, .004, "steel", push=.05)
def can(tilt):
    def go(f, ends, face):
        h = ends[1][0]; d = V(0, -math.sin(tilt), math.cos(tilt)); u = V(0, math.cos(tilt), math.sin(tilt)); b = h - u * .16
        f.limb(b, b + u * .12, .075, .070, "can"); f.limb(b + d * .06 + u * .02, b + d * .26 + u * .13, .014, .010, "can"); f.limb(b + d * .26 + u * .13, b + d * .28 + u * .14, .024, .026, "can"); f.limb(b + u * .12 - d * .05, h, .008, .008, "can"); f.limb(h, b + u * .12 + d * .05, .008, .008, "can")
        if tilt > .35: [f.limb(b + d * .28 + u * .14 + V(x, 0, 0), b + d * .33 + u * .14 + V(x * 2.4, -.30, .06), .003, .002, "drop", push=.03) for x in (-.012, 0, .012)]
    return go


def arrange(t):
    """줄기를 하나 골라 비스듬히 자르고, 다발에 끼워 넣은 뒤 돌려 보며 모양을 본다"""
    r = keys(t, (0, 0), (.06, 0), (.16, 1), (.22, 1), (.34, 0)); s = keys(t, (0, 0), (.40, 0), (.46, 1), (.54, 1), (.60, 0)) * max(0, S_(t, 16)); v = keys(t, (0, 0), (.62, 0), (.72, 1), (.88, 1), (.96, 0))
    return dict(hip=(.012 * S_(t), .915, 0), lean=.16 - .10 * v, nod=.42 - .20 * v, look=.22 * r + .16 * math.sin(v * 3) * v, tilt=.06 * v, hands=((-.03 - .02 * v, 1.06 + .08 * v, .27), (.05 + .24 * r + .015 * s, 1.05 - .03 * r + .08 * v, .27 + .05 * r)), hold=[posy(11)] + ([shears] if .38 < t < .62 else []), blink=.30 < t < .33 or .80 < t < .83, pole=(.9, -.6, -.2))
def savour(t):
    """허리를 숙여 꽃에 얼굴을 가까이 대고 향을 맡은 뒤, 천천히 일어나 숨을 내쉰다"""
    b = keys(t, (0, 0), (.10, 0), (.26, 1), (.54, 1), (.72, 0)); q = .012 * S_(t, 3) * b
    return dict(hip=(0, .90 - .02 * b, -.10 * b), lean=.06 + .62 * b + q, nod=.22 + .16 * b, look=.10 * (1 - b), hands=((-.10 + .02 * b, .84 + .10 * b, .10 - .04 * b), (.10, .86 - .02 * b, -.14 - .06 * b)), feet=((-.09, .075, .06), (.10, .075, -.06)), blink=.24 < t < .56 or .86 < t < .89, mouth=1 if .74 < t < .84 else 0, pole=(.8, -.5, -.5))
def water(t):
    """쪼그려 앉아 화분마다 물을 준다"""
    p = keys(t, (0, 0), (.10, 0), (.20, 1), (.44, 1), (.54, 0), (.62, 0), (.70, 1), (.88, 1), (.96, 0)); x = keys(t, (0, -.04), (.50, -.04), (.62, .12), (.94, .12))
    return dict(hip=(0, .34, -.12), lean=.34 + .04 * p, nod=.24, look=x * 1.6, feet=((-.10, .075, .06), (.11, .075, -.02)), hands=((-.14, .46, .16), (.10 + x, .66 + .02 * p, .30)), hold=[can(.05 + .55 * p)], blink=.48 < t < .52, pole=(.9, -.4, -.2))


GEAR = dict(paper="d8c8a4", bloom="b8483c", bloom2="e8dcc8", bloom3="d89a4a", leaf="4e6a42", steel="b8bcbc", can="6c8088", drop="c8d8dc")
CAST = {
    "florist": dict(colors=C("dfa988", "4a3026", "d4c8b0", "3e4a42", "3a2e28", over="3e5a44", trim="c8b890", **GEAR), top="shirt", low="pants", over="apron", hair="bun", fem=True, sleeve="roll", tall=.97, seed=91),
    "strayer": dict(colors=C("cf9b7a", "8e8a86", "d8d0c0", "4a4a52", "2e2622", over="6e6450", hat="5a5446", **GEAR), top="shirt", low="pants", over="jacket", hair="side", hat="cap", old=1, tall=.95, seed=92),
    "helper": dict(colors=C("e4b090", "2a2022", "b86a4a", "3c4660", "5a6a5a", over="4a6650", trim="c8b890", **GEAR), top="tee", low="pants", over="apron", hair="bob", fem=True, sleeve="roll", tall=.92, fat=.94, seed=93),
}
CLIPS = {"florist_arrange": ("florist", arrange, 64, 8, 16), "strayer_savour": ("strayer", savour, 48, 7, 16), "helper_water": ("helper", water, 48, 8, 16)}


def draw(): blossoms(); leaves(); shell(); goods()
