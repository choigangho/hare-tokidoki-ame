"""비탈의 동네 목욕탕 朝霧湯(QuietBath.gd)의 그림과 사람들. 오노미치의 옛 목욕탕 사진에서 본 것(하늘색 칠한 문, 붓글씨 번호를 쓴 나무 장, 청록 포렴)을 바탕으로 했다.
상호와 글은 지어낸 것이다. 탈의실과 탕에는 사람을 두지 않는다."""
import math
import numpy as np
from people import C, V, S_, keys, walk
from brush import CLEAR, Canvas, STEP
from own.dagashi import shape
from own.family import poly, S, perm_

T = 1 / 6
KAN = "一二三四五六七八九十"
num = lambda n: KAN[n - 1] if n <= 10 else ("" if n < 20 else KAN[n // 10 - 1]) + "十" + (KAN[n % 10 - 1] if n % 10 else "")


def tiles():
    def sheet(name, w, h, tw, th, ks, joint, glow=None, seed=1, brick=False, odd=()):
        c = Canvas(w, h, joint, seed, scale=S); d = c.d
        for j in range(round(h / th)):
            for i in range(-1, round(w / tw)):
                x = i * tw + (tw / 2 if brick and j % 2 else 0); k = d.choice(odd) if odd and d.random() < .035 else d.choice(ks)
                c.rect(x + T, j * th + T, tw - T * 1.4, th - T * 1.4, k); c.shift(x + T, j * th + T, tw - T * 1.4, T, 1); c.shift(x + T, j * th + th - T * 2, tw - T * 1.4, T, -1)
                if d.random() < .4: c.shift(x + tw * .2, j * th + T * 2, T, th * .5, 1)
        return c
    c = sheet("ba_teal", 48, 48, 2, 4, ["t2", "t2", "t3", "t2", "b2"], "k2", seed=71, odd=("t4", "t1")); c.specks(0, 0, 48, 48, 26); c.save("ba_teal", 1.)
    c = sheet("ba_white", 48, 48, 3, 3, ["s6", "s6", "s5", "s6"], "s4", seed=72, odd=("b5",)); c.save("ba_white", .9)
    c = Canvas(32, 32, "s4", 73, scale=S); d = c.d      # 현관 바닥: 둥근 자갈 타일 사이의 꽃무늬
    for j in range(20):
        for i in range(-1, 20):
            x, y = i * 1.6 + .8 * (j % 2), j * 1.6; f = ((i - (j // 2) % 6) % 6 == 0 and j % 6 == 0); r = min(abs((i % 6) - 3) + abs((j % 6) - 3), 9)
            c.rect(x + T, y + T, 1.6 - T * 1.6, 1.6 - T * 1.6, "r2" if r == 0 else "t3" if r == 1 else d.choice(["s5", "s6", "s5", "w6"]))
    c.save("ba_floor", .9)
    c = Canvas(96, 52, "b4", 74, scale=S); d = c.d      # 탕의 타일 그림: 섬과 바다, 돛단배
    H, W = c.a.shape; y, x = np.mgrid[0:H, 0:W] / S; c.fade(0, 0, 96, 26, 1, 0., 1.); sea = y > 27; c.a[sea] = STEP["b3"]
    for k, (cx, w, h, b) in enumerate(((16, 30, 13, "t2"), (52, 26, 9, "t3"), (84, 30, 16, "t1"), (36, 18, 6, "b2"))): c.a[(y < 27) & (y > 27 - h * np.exp(-((x - cx) / w * 2.1) ** 2))] = STEP[b]
    for _ in range(90): c.shift(d.uniform(0, 94), d.uniform(28, 51), d.uniform(2, 8), T * 2, d.choice([1, 1, -1]))
    for bx, by, s in ((34, 33, 1.), (62, 30, .6)): poly(c, [(bx, by - 9 * s), (bx + 5 * s, by), (bx, by)], "s6"); poly(c, [(bx - .6, by - 8 * s), (bx - .6, by), (bx - 3.4 * s, by)], "s5"); poly(c, [(bx - 5 * s, by + .4), (bx + 6 * s, by + .4), (bx + 4 * s, by + 2 * s), (bx - 4 * s, by + 2 * s)], "w3")
    c.ring(66, 9, 4, "o4", "o5"); poly(c, [(74, 27), (77, 23), (78, 27)], "r3")
    for i in range(0, 49): c.shift(i * 2, 0, T, 52, -1)
    for j in range(0, 26): c.shift(0, j * 2, 96, T, -1)
    c.g[:] = 46; c.save("ba_mural", .9)


def fronts():
    c = Canvas(44, 26, None, 80, scale=S); m = shape(c, [(0, 0), (44, 0), (44, 25), (0, 25)]); c.rect(0, 0, 44, 25.2, "t4"); d = c.d      # 청록 포렴. 붉은 ゆ 와 물결
    H, W = c.a.shape; y, x = np.mgrid[0:H, 0:W] / S; w1 = 18.6 + 1.6 * np.sin(x * .42) + .5 * np.sin(x * 1.1); c.a[(y > w1) & (y < 25.2)] = STEP["s6"]; c.a[(y > w1 + 1.2) & (y < 25.2)] = STEP["b3"]; c.a[(y > w1 + 3.4 + .4 * np.sin(x)) & (y < 25.2)] = STEP["b2"]
    c.text("ゆ", 22, 10.6, 15, "r3", None, "min", bold=2); c.text("朝霧湯", 38.6, 10, 3.6, "s6", None, "min", down=True, bold=1); poly(c, [(5, 9), (8, 7), (11, 9), (8, 11)], "s6"); poly(c, [(11, 9), (13, 7.4), (13, 10.6)], "s6"); c.rect(6.4, 8.4, .5, .5, "k1"); [c.ring(x_, y_, r, "s6") for x_, y_, r in ((5, 4, 1.), (13, 4.4, .7), (33, 5, 1.1), (31, 13, .7))]
    for i in range(1, 3): c.a[:, round(44 / 3 * i * S) - 1:round(44 / 3 * i * S) + 1][round(3 * S):] = CLEAR
    for i in range(9): c.fade(i * 5 + 1, 0, 1.8, 25.2, -1, .15, .55)
    c.rect(0, 0, 44, .8, "t2"); c.g[c.a != CLEAR] = 20; c.save("ba_noren", .3)
    for name, ch, k, dk in (("ba_men", "男", "b2", "b1"), ("ba_women", "女", "r2", "r1")):
        c = Canvas(36, 24, k, 81, scale=S); c.text(ch, 18, 11, 13, "s6", None, "min", bold=1); c.rect(0, 0, 36, .8, dk); [c.fade(i * 6 + 1.6, 0, 2, 24, -1, .1, .6) for i in range(6)]; c.rect(17.8, 4, .4, 20, dk); c.a[-2:, ::7] = CLEAR; c.g[:] = 22; c.save(name, .3)
    c = Canvas(76, 17, "w4", 82, scale=S)      # 지붕 위 나무 간판
    for i in range(5): c.rect(0, i * 3.4, 76, T, "w2"); c.shift(0, i * 3.4 + T, 76, T, 1)
    c.specks(0, 0, 76, 17, 40); c.edge(0, 0, 76, 17, "w5", "w1", .6)
    for i, ch in enumerate("朝霧湯"): c.text(ch, 17 + i * 21, 8.6, 13.6, "k1", None, "min", bold=2)
    c.g[:] = 34; c.save("ba_sign", .6)
    c = Canvas(18, 18, None, 83, scale=S); c.ring(9, 9, 8.6, "s5", "s6", 210); H, W = c.a.shape; c.text("ゆ", 9, 9.2, 11.5, "r3", 120, "min"); c.save("ba_globe", .12)
    c = Canvas(30, 66, "b5", 84, scale=S)      # 하늘색 칠한 미닫이. 위는 젖빛 유리
    c.specks(0, 0, 30, 66, 34); c.edge(0, 0, 30, 66, "s6", "b3", .5); c.rect(3.4, 4, 23, 34, "o5", 120); [c.shift(3.4, 4 + j * 1.2, 23, T, -1) for j in range(28)]; c.fade(3.4, 20, 23, 18, -1, 0, .5); c.edge(3.4, 4, 23, 34, "b3", "s6", .4)
    for x in (3.4, 15.4): c.edge(x, 43, 11, 18.6, "b3", "s6", .4)
    c.rect(26.8, 36, 1.4, 5, "k2"); [c.shift(c.d.uniform(1, 28), c.d.uniform(44, 64), .8, .5, -2) for _ in range(20)]; c.save("ba_door", .5)
    c = Canvas(17, 24, "s6", 85, scale=S); c.edge(0, 0, 17, 24, "s5", "w3", .5); c.text("営業時間", 8.5, 3.6, 3, "k1", None, "min"); c.text("午後三時より", 8.5, 8.4, 2.2, "k1"); c.text("夜十時まで", 8.5, 11.6, 2.2, "k1"); c.rect(2, 14.2, 13, .3, "r3"); c.text("水曜定休", 8.5, 17.4, 2.6, "r3", None, "min"); c.text("薪で沸かしています", 8.5, 21.2, 1.5, "k2"); c.save("ba_hours", .3)
    for n, (a, b, bg, ink) in enumerate((("港の夏祭", "七月二十日", "r3", "o5"), ("納涼映画会", "小学校の庭", "b1", "s6"), ("ゆず飴", "番台にて", "o5", "g1"))):
        c = Canvas(15, 21, bg, 86 + n, scale=S); c.text(a, 11, 9, 2.9, ink, None, "min", down=True, gap=-1.2); c.text(b, 4.6, 12, 1.7, ink, None, "min", down=True, gap=-1.6)
        if n == 0: [c.ring(6, 4, r, k) for r, k in ((3, "o4"), (2, "s6"), (1, "o5"))]
        if n == 1: c.ring(5, 4, 2.2, "o4", "o4")
        c.edge(0, 0, 15, 21, None, "k2", T); c.save(f"ba_bill{n}", .3)
    c = Canvas(26, 34, "s5", 90, scale=S); [c.rect(1 + i * 6.2, 1, 5.6, 32, "o5", 150) for i in range(4)]; H, W = c.a.shape; [c.shift(0, j * .9, 26, T, 1 if j % 2 else -1) for j in range(38)]; c.save("ba_frost", .5)


def inside():
    c = Canvas(36, 52, "w2", 100, scale=S); d = c.d      # 신발장: 나무 문에 붓글씨 번호, 나무패
    order = list(range(1, 25)); 
    for i in range(24):
        x, y = (i % 4) * 9 + .5, (i // 4) * 8.6 + .4; k = d.choice(["w4", "w5", "w4", "o2"]); c.rect(x, y, 8, 7.8, k); c.shift(x, y + 2.4, 8, T, -1); c.shift(x, y + 5.3, 8, T, -1); c.edge(x, y, 8, 7.8, "w6", "w1", .3)
        if i in (6, 15): c.rect(x + .6, y + .6, 6.8, 6.6, "k0"); c.rect(x + 1.4, y + 5.2, 2.4, 1.6, "r2" if i == 6 else "b2"); c.rect(x + 4, y + 5.2, 2.4, 1.6, "r2" if i == 6 else "b2"); continue
        c.text(num(24 - i), x + 3.4, y + 4, 4.8 if len(num(24 - i)) < 2 else 3. if len(num(24 - i)) < 3 else 2.1, "k0", None, "min", bold=1 if len(num(24 - i)) < 2 else 0); c.rect(x + 6.6, y + 3, .9, 2, "s6" if i % 3 else "k1")
    c.g[:] = 16; c.save("ba_shoes", .5)
    c = Canvas(64, 58, "w1", 101, scale=S); d = c.d      # 옷장: 검은 칠
    for i in range(40):
        x, y = (i % 8) * 8 + .4, (i // 8) * 11.4 + .4; c.rect(x, y, 7.2, 10.6, "w2"); c.rect(x + 1, y + 1, 5.2, 8.4, d.choice(["w3", "r1", "w2", "w3"])); c.edge(x + 1, y + 1, 5.2, 8.4, "w1", "w4", .25); c.rect(x + 3, y + .3, 1.4, .5, "s4")
        if i in (11, 21, 34): c.rect(x + 1, y + 1, 5.2, 8.4, "k0"); c.rect(x + 1.2, y + 7, 4.6, 2.2, d.choice(["b3", "s5", "p1"]))
    c.g[:] = 14; c.save("ba_lockers", .5)
    c = Canvas(52, 35, "w3", 102, scale=S)      # 番台 앞판
    c.rect(0, 0, 52, 2.4, "w5"); c.rect(0, 2.4, 52, .5, "w1"); [(c.rect(1.5 + i * 12.6, 4.4, 11.2, 28, "w2"), c.edge(1.5 + i * 12.6, 4.4, 11.2, 28, "w1", "w4", .4), c.rect(2.6 + i * 12.6, 5.6, 9, 25.6, "w3")) for i in range(4)]; c.specks(0, 3, 52, 30, 40); c.rect(17, 9, 18, 12, "s6"); c.text("大人 450円", 26, 12, 2.2, "k1"); c.text("中人 150円", 26, 15, 2.2, "k1"); c.text("小人 70円", 26, 18, 2.2, "k1"); c.g[:] = 18; c.save("ba_desk", .5)
    c = Canvas(24, 52, "s5", 103, scale=S); d = c.d      # 우유 냉장고
    c.edge(0, 0, 24, 52, "s6", "s2", .6); c.rect(1.4, 1.4, 21.2, 6, "b2", 90); c.text("牛乳", 12, 4.4, 4.4, "s6", 200, "min", bold=1); c.rect(1.6, 9, 20.8, 36, "b1", 60)
    for j in range(4):
        y = 9.6 + j * 8.8; c.light(2, y, 20, 8, 150); c.rect(1.6, y + 7.9, 20.8, .6, "s6", 200)
        for i in range(7): x = 2.6 + i * 2.85; k = ("s6", "w4", "o5", "s6")[j]; c.rect(x, y + 2.6, 2.1, 5.3, k, 190); c.rect(x + .4, y + 1.4, 1.3, 1.4, k, 190); c.rect(x + .3, y + .8, 1.5, .8, ("b3", "r2", "o3", "p2")[j], 160); c.rect(x + .3, y + 4.2, 1.5, 1.6, ("b2", "r3", "s6", "r3")[j], 150)
    c.rect(20.6, 22, .8, 8, "s3"); c.rect(1.4, 46, 21.2, 4.6, "s4"); [c.rect(2.4, 46.8 + i * 1.1, 19, .4, "k2") for i in range(3)]; c.save("ba_milk", .9)
    c = Canvas(18, 18, None, 104, scale=S); c.ring(9, 9, 8.4, "w2", "s6", 60, thick=1.3)
    for i in range(12): a = i * math.tau / 12; c.rect(9 + 6 * math.sin(a) - .3, 9 - 6 * math.cos(a) - .3, .7, .7, "k0")
    c.line(9, 9, 12.4, 11.4, "k0", None, .7); c.line(9, 9, 9.6, 3.6, "k0", None, .4); c.save("ba_clock", .3)
    c = Canvas(22, 28, "s6", 105, scale=S); c.edge(0, 0, 22, 28, "w4", "w2", .6); c.text("入浴の心得", 18.4, 12.6, 2.7, "r3", None, "min", down=True, gap=-1.2)
    for i, w in enumerate(("湯舟の前に掛け湯", "手拭いは湯の外へ", "泳いではいけません", "湯上りに一休み")): c.text(w, 14.6 - i * 3.8, 14, 1.8, "k1", None, "min", down=True, gap=-1.5)
    c.save("ba_rules", .3)
    c = Canvas(20, 40, None, 106, scale=S); c.rect(8.4, 16, 3.2, 20, "s5"); c.rect(3, 35, 14, 4, "s4"); c.edge(3, 35, 14, 4, "s6", "s2", .4); c.ring(10, 9, 8.6, "s4", "s6", thick=1.2); c.ring(10, 9, 5.6, "s4"); c.ring(10, 9, 2.6, "s3"); a_ = [c.line(10, 9, 10 + 6 * math.cos(q), 9 + 6 * math.sin(q), "b4", None, .3) for q in np.linspace(0, math.tau, 9)[:-1]]; c.line(10, 9, 13.4, 3.6, "k1", None, .8); c.ring(10, 9, 1, "k1", "r3"); c.rect(9, 27, 2, 1, "k2"); c.save("ba_scale", .9)      # 대저울
    c = Canvas(18, 7, None, 107, scale=S); poly(c, [(.6, .6), (17.4, .6), (15.8, 6.8), (2.2, 6.8)], "o3")
    for j in range(5):
        for i in range(12): c.rect(1.4 + i * 1.3 + .6 * (j % 2), 1 + j * 1.2, .8, .7, "o4" if (i + j) % 2 else "w4")
    c.rect(.4, .3, 17.2, .9, "o4"); c.rect(3, -.2, 8, 1, "s6"); c.save("ba_basket", .4)
    c = Canvas(12, 5.4, None, 108, scale=S); poly(c, [(.3, .3), (11.7, .3), (10.4, 5.2), (1.6, 5.2)], "o4"); c.rect(.2, .2, 11.6, .8, "o5"); c.rect(2, 4, 8, .5, "o3"); c.save("ba_tub", .6)
    c = Canvas(40, 9, None, 109, scale=S); d = c.d      # 番台 위의 비누, 수건, 사탕 병
    x = 1
    while x < 37:
        k = d.randrange(4)
        if k == 0: c.rect(x, 5, 3.4, 3.8, d.choice(["p2", "t4", "o5"])); c.edge(x, 5, 3.4, 3.8, "s6", "k2", T); x += 3.8
        elif k == 1: c.rect(x, 1.6, 2.2, 7.2, d.choice(["g3", "b3", "r3"])); c.rect(x + .5, .4, 1.2, 1.3, "s6"); c.rect(x + .3, 4, 1.6, 2, "s6"); x += 2.7
        elif k == 2: [c.rect(x, 7.6 - i * 1.3, 4.6, 1.2, ("s6", "b4", "s6", "p2")[i]) for i in range(4)]; x += 5.1
        else: c.rect(x, 2.4, 4.4, 6.4, "b5"); [c.rect(x + .5 + (i % 3) * 1.2, 4.2 + (i // 3) * 1.4, 1, 1, ("r3", "o4", "g3")[i % 3]) for i in range(9)]; c.rect(x - .1, 1.6, 4.6, 1, "r2"); x += 5
    c.g[c.a != CLEAR] = 30; c.save("ba_goods", .4)
    c = Canvas(34, 40, "w3", 110, scale=S); d = c.d      # 장작 단면
    for j in range(12):
        for i in range(-1, 11): x, y = i * 3.3 + (j % 2) * 1.6 + 1.6, j * 3.4 + 1.7; r = d.uniform(1.25, 1.75); c.ring(x, y, r, "w1", d.choice(["w5", "o3", "w4", "w6"])); c.ring(x, y, r * .5, "w3")
    c.save("ba_logs", .9)
    c = Canvas(40, 46, "k2", 111, scale=S); c.specks(0, 0, 40, 46, 60); c.specks(0, 0, 40, 46, 20, 1); c.rect(10, 20, 20, 15, "k0"); c.edge(10, 20, 20, 15, "s2", "k0", 1.); c.rect(12, 22, 16, 11, "o3", 255); c.fade(12, 22, 16, 11, 1, 0, 1.); [poly(c, [(12 + i * 3.2, 33), (13.6 + i * 3.2, 33 - 4 - (i * 7 % 5)), (15.2 + i * 3.2, 33)], "o5") for i in range(5)]; c.light(12, 22, 16, 11, 255); [c.ring(8 + i * 24, 8, 2.6, "s3", "s6") for i in range(2)]; [c.rect(i * 6 + 2, 40, .8, .8, "s3") for i in range(7)]; c.save("ba_boiler", 1.)
    c = Canvas(26, 22, "k1", 112, scale=S); c.edge(0, 0, 26, 22, "w3", "k0", 1.); c.rect(2, 2, 17, 16, "b2", 190); c.rect(2, 12, 17, 6, "g2", 190); c.rect(6, 7, 3, 8, "s6", 220); c.rect(12, 8, 3, 7, "r3", 210); c.ring(22.5, 6, 1.6, "s4", "k2"); c.ring(22.5, 11, 1.6, "s4", "k2"); c.save("ba_tv", .5)
    c = Canvas(40, 26, "s5", 113, scale=S); c.edge(0, 0, 40, 26, "w4", "w2", 1.); c.rect(1.4, 1.4, 37, 19, "b5", 60); c.fade(1.4, 1.4, 20, 19, 1, .8, 0, across=True); c.rect(1.4, 20.6, 37, 4, "s6"); c.text("理容しおかぜ　　みさき薬局　　あまやどり", 20, 22.6, 1.7, "r2"); c.save("ba_mirror", .8)


KIT = dict(milk="f2ece0", cocoa="b8875c", cap="3a5a8a", towel="8fb4be", tub="e0b040", uchi="e8e4d8", uchi2="c04a40", logw="b88a58", coin="c8b070", pail="8a9aa0")
def neck_towel(c, X):      # 목에 건 수건. 납작한 천이 가슴에 눕고 두 자락의 길이가 다르다
    n = X.neck; o = X.out
    for sx, low in ((-1, .30), (1, .40)): c.part(); c.cord([n + o(sx * .040, .005, -.055), n + o(sx * .074, -.030, .0), n + o(sx * .070, -.075, .058), X.hip + X.spine * low * X.k + o(sx * .078, 0, X.d * 1.10 + .012 + X.belly)], [.024, .032, .040, .044], "towel", .012, flat=(X.fore, .24))
def wrap(c, X):      # 머리에 감아 올린 수건
    f = X.face; c.part("hat2"); c.loft(f(0, .60, -.014), f(0, 1.22, -.034), [(0, X.hw + .016, .104, -.010), (.35, X.hw + .024, .112, -.010), (.7, .070, .082, -.012), (1, .030, .034, -.01)], X.fwd, "towel", amp=.004, freq=9)
    c.cord([f(-.074, .76, .050), f(-.02, .86, .086), f(.050, 1.02, .060)], [.014, .017, .012], "towel", .012)

def bottle(tilt, k, i=1):
    def draw(f, ends, face):
        h = ends[i][0] + V(0, .012, .018); u = V(0, math.cos(tilt), -math.sin(tilt)); f.limb(h - u * .060, h + u * .060, .031, .031, k); f.limb(h + u * .060, h + u * .105, .027, .017, k)
    return draw
def gulp(t):
    """한 손을 허리에 얹고 우유를 단숨에 마신다. 커피 우유라 수건과 색이 갈린다"""
    u = keys(t, (0, 0), (.06, 0), (.18, 1), (.66, 1), (.76, 0)); g = keys(t, (0, 0), (.70, 0), (.80, 1), (.92, 0)); b = S_(t, 2)
    return dict(hip=(.0, .915, .03 * u), lean=.02 - .14 * u, nod=.06 - .52 * u + .10 * g, look=.35 * g, feet=((-.13, .075, .03), (.12, .075, -.02)), hands=((-.225, .985, .02), (.14 - .09 * u, 1.10 + .40 * u + .005 * b, .24 - .06 * u)), hold=[bottle(1.75 * u, "cocoa")], mouth=1 if .18 < t < .62 else 0, blink=.20 < t < .64 or .78 < t < .82, pole=(1., -.2, -.55))
def fanning(t):
    """평상에 앉아 부채질을 하며 지나가는 사람을 본다"""
    w = S_(t, 8); g = keys(t, (0, 0), (.36, 0), (.46, 1), (.72, 1), (.84, 0)); 
    def uchiwa(f, ends, face):
        h = ends[1][0]; x = V(.5, .1, .8); x = x / np.linalg.norm(x); u = V(-.55 - .20 * w, .75, .25); u = u / np.linalg.norm(u); f.limb(h - u * .05, h + u * .10, .006, .006, "logw")
        for r_, k in ((.105, "uchi"), (.055, "uchi2")): f.limb(h + u * .185, h + u * .195, r_, r_, k, push=-.09 if k == "uchi" else -.035)
    return dict(sit=1, hip=(0, .48, -.04), feet=((-.10, .075, .24), (.11, .075, .30)), lean=.14, side=-.05, nod=.10 - .06 * g, look=-.55 * g + .1, tilt=.06 * g, hands=((-.13, .60, .16), (.20 - .03 * w, .80 + .012 * w, .27)), hold=[uchiwa], blink=.30 < t < .33 or .7 < t < .73, mouth=1 if .5 < t < .68 and int(t * 40) % 2 else 0, pole=(.7, -.8, -.1))
def swing(t):
    """평상에 걸터앉아 발을 흔들며 우유를 조금씩 마신다"""
    u = keys(t, (0, 0), (.20, 0), (.30, 1), (.46, 1), (.56, 0)); w = .06 * S_(t, 4); g = keys(t, (0, 0), (.60, 0), (.68, 1), (.86, 1), (.95, 0))
    return dict(sit=1, hip=(0, .50, -.03), feet=((-.09, .20 + w * .3, .22 + w), (.09, .20 - w * .3, .22 - w)), lean=.20 - .10 * u, nod=.18 - .34 * u, look=.6 * g, hands=((-.07 - .05 * (1 - u), .74 + .22 * u, .24), (.07, .77 + .23 * u, .25 - .03 * u)), hold=[bottle(1.2 * u, "milk")], blink=.32 < t < .44, mouth=0, pole=(.6, -.8, -.1))
def tend(t):
    """番台 안에 앉아 잔돈을 세어 밀어 주고, 고개를 들어 인사한다"""
    a = keys(t, (0, 0), (.10, 0), (.20, 1), (.30, 0), (.40, 1), (.50, 0)); g = keys(t, (0, 0), (.54, 0), (.64, 1), (.76, 1), (.90, 0))
    return dict(sit=1, hip=(0, .72, -.02), feet=((-.10, .24, .26), (.10, .24, .26)), lean=.20 + .16 * g - .04 * a, nod=.34 - .10 * g, look=.12 * S_(t), hands=((-.14, 1.06, .27), (.10 - .10 * a, 1.06 + .03 * abs(S_(t, 5)) * (1 - g), .28 + .07 * a)), blink=.52 < t < .55 or .92 < t < .95, mouth=1 if .62 < t < .80 and int(t * 44) % 2 else 0, pole=(.8, -.5, -.2))
def stoke(t):
    """장작을 집어 아궁이에 던져 넣고 허리를 편다"""
    d = keys(t, (0, 0), (.12, 1), (.24, 1), (.40, 0), (.50, .55), (.62, .55), (.76, 0)); r = keys(t, (0, 0), (.26, 0), (.44, 1), (.60, 1), (.76, 0)); have = .16 < t < .56
    def log(f, ends, face):
        if have: m = (ends[0][0] + ends[1][0]) / 2; f.limb(m + V(-.20, 0, .03), m + V(.20, .02, .03), .038, .034, "logw")
    return dict(hip=(.0, .91 - .10 * d, -.14 * d), lean=.08 + .75 * d, nod=.12 + .2 * d, twist=.9 * (1 - r) * keys(t, (0, 0), (.10, 1), (.86, 1), (1, 0)), look=.0, hands=((-.16, .98 - .50 * d, .28 + .16 * d), (.16, .98 - .50 * d, .28 + .16 * d)), hold=[log], feet=((-.14, .075, .06), (.14, .075, -.05)), blink=.8 < t < .84, pole=(.8, -.4, -.4))
def basin(t):
    """대야를 옆구리에 끼고 목욕탕으로 간다"""
    p = walk(t, (), .75)
    def tub(f, ends, face): h = ends[0][0]; f.stack(h + V(.045, -.045, .03), h + V(.045, .045, .03), [(0, .085, .115), (1, .105, .140)], "tub"); f.stack(h + V(.045, .035, .03), h + V(.045, .085, .03), [(0, .085, .11), (1, .05, .07)], "towel", .4, 4)
    p["hands"] = ((-.235, .98, .10), p["hands"][1]); p["hold"] = [tub]; p["pole"] = (1., -.2, -.4); return p

CAST = {
    "ba_host": dict(colors=C("d8a888", "8a827c", "8a3a48", "3e3c46", "4a3a34", over="e2dccc", trim="e2dccc", **KIT), top="shirt", low="pants", over="apron", hair="bun", fem=True, old=1, tall=.92, fat=1.10, sleeve="roll", hunch=.02, glasses="5a4634", seed=301),
    "ba_gulp": dict(colors=C("cc8f68", "a8a29c", "dcd6c8", "4a5468", "4a3a30", **KIT), top="tee", low="pants", hair="buzz", old=1, fat=1.10, belly=.035, sleeve="short", wear=neck_towel, seed=302),
    "ba_fan": dict(colors=C("e4b090", "3a2826", "5a8a94", "4a4a5c", "8a6a50", **KIT), top="tee", low="pants", mane=wrap, face="soft", fem=True, tall=.95, fat=1.03, sleeve="short", hunch=.012, seed=303),
    "ba_boy": dict(colors=C("dba07c", "241c1c", "c8a03c", "34466a", "8a5a40", **KIT), top="tee", low="pants", hair="mess", tall=.76, fat=.88, head=1.06, sleeve="short", hunch=.01, seed=304),
    "ba_stoker": dict(colors=C("bc845e", "8a847e", "5c6a7c", "4a4438", "2e2a28", hat="d8d2c4", **KIT), top="tee", low="pants", hair="buzz", old=1, sleeve="short", wear=neck_towel, seed=305),
    "ba_goer": dict(colors=C("d49c76", "2e2624", "a8b8a0", "4c4a44", "8a6a4c", **KIT), top="tee", low="pants", hair="side", fat=1.02, sleeve="short", seed=306),
}
CLIPS = {
    "ba_host_tend": ("ba_host", tend, 28, 5.5, 16), "ba_gulp_milk": ("ba_gulp", gulp, 28, 5.5, 16), "ba_fan_sit": ("ba_fan", fanning, 32, 8, 16), "ba_boy_swing": ("ba_boy", swing, 28, 6, 16),
    "ba_stoker_feed": ("ba_stoker", stoke, 28, 6, 16, 150), "ba_goer_walk": ("ba_goer", basin, 14, 13, 8),
}


def draw(): tiles(); fronts(); inside()
