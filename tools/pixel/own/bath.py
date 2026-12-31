"""비탈의 동네 목욕탕 朝霧湯(QuietBath.gd)의 그림과 사람들. 오노미치의 옛 목욕탕 사진에서 본 것(하늘색 칠한 문, 붓글씨 번호를 쓴 나무 장, 청록 포렴)을 바탕으로 했다.
상호와 글은 지어낸 것이다. 탈의실과 탕에는 사람을 두지 않는다."""
import math
import numpy as np
from people import C, V, S_, keys, walk
from brush import CLEAR, Canvas, DOWN, STEP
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
    c = sheet("ba_white", 48, 48, 3, 3, ["s6"], "s4", seed=72)      # 흰 타일. 한 빛깔로 쉬게 하고 줄눈만 살린다
    d = c.d; [c.shift(3 * i + T, 3 * j + T, 3 - T * 1.4, 3 - T * 1.4, -1) for i, j in {(d.randrange(16), d.randrange(16)) for _ in range(6)}]; c.save("ba_white", .22)
    c = Canvas(96, 72, "s6", 70, scale=S); [c.shift(c.d.uniform(0, 90), c.d.uniform(0, 70), c.d.uniform(2, 6), T, -1) for _ in range(16)]      # 회벽. 흙손 자국 몇뿐
    c.save("ba_plaster", .22)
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
    for j in range(5): c.rect(1.6 + j * .28, 1.3 + j * 1.1, 14.8 - j * .56, .8, "o4" if j % 2 else "o3"); [c.shift(2 + j * .3 + i * 2 + j % 2, 1.3 + j * 1.1, .5, .8, -1) for i in range(7)]      # 가로살이 날대를 번갈아 넘는다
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


def mural(name, seed, light=False):
    """탕의 벽 하나를 채우는 타일 그림. 섬 사이의 바다와 소나무, 하나는 등대"""
    W_, H_ = 138, 52; c = Canvas(W_, H_, "b4", seed, scale=S); d = c.d; H, W = c.a.shape; y, x = np.mgrid[0:H, 0:W] / S; sky = 29
    c.fade(0, 0, W_, 26, 1, 0., 1.); c.rect(0, 22, W_, 7, "s6"); c.fade(0, 20, W_, 6, -1, .9, 0.); c.a[y >= sky] = STEP["b3"]
    for cx, cy, w in ((22, 8, 15), (30, 10.4, 11), (92, 6, 20), (102, 8.6, 12), (66, 12.4, 9)):      # 뭉게구름
        for i in range(7): c.ring(cx + (i - 3) * w * .15, cy - 1.5 * math.cos((i - 3) * .5), w * (.13 - .012 * abs(i - 3)), "s6", "s6")
        c.rect(cx - w * .55, cy + .6, w * 1.1, .8, "b5")
    for cx, w, h, k, k2 in ((16, 34, 9, "b2", "b1"), (58, 40, 6, "b2", "b1"), (122, 42, 11, "b2", "b1"), (40, 22, 12, "t3", "t2"), (100, 20, 9, "t3", "t2"), (134, 18, 16, "t2", "t1")):
        top = h * np.exp(-((x - cx) / w * 2.4) ** 2) * (1 + .10 * np.sin(x * 1.1 + cx) + .05 * np.sin(x * 2.9)); m = (y < sky) & (y > sky - top) & (top > .7); c.a[m] = STEP[k]
        c.a[m & (x > cx + 1) & (y > sky - top * .72 + np.sin(x * 1.7) * .8)] = STEP[k2]; c.a[m & (y > sky - .5)] = STEP["s5"]
    for j in range(16):      # 물결은 가까울수록 굵고 길다
        yy = sky + .8 + (j / 15) ** 1.4 * 21
        for _ in range(16): l = d.uniform(2, 5) * (.6 + j * .09); c.shift(d.uniform(-2, W_), yy + d.uniform(-.5, .5), l, T * (1 + j // 6), d.choice([1, 1, -1]))
    c.rect(60, sky + .4, 9, .3, "o5"); [c.rect(64.5 - w / 2, sky + 1.2 + i * 1.5, w, .35, "o5") for i, w in enumerate((8, 6, 7, 4, 5, 3, 3.4, 2))]; c.ring(64.5, 20.6, 4.2, "o4", "o5")
    for bx, by, s in ((82, 41, 1.3), (24, 36, .8), (112, 34, .6)):      # 돛단배
        poly(c, [(bx + .3 * s, by - 11 * s), (bx + 5.4 * s, by - .6), (bx + .3 * s, by - .6)], "s6"); poly(c, [(bx - .5, by - 9.6 * s), (bx - .5, by - .6), (bx - 4 * s, by - .6)], "s5"); [c.line(bx + .4 * s, by - q * s, bx + (5 - q * .45) * s, by - q * s, "b4", None, .2) for q in (3, 5.4, 7.8)]
        poly(c, [(bx - 5.4 * s, by), (bx + 6.6 * s, by), (bx + 4.6 * s, by + 2.2 * s), (bx - 4.2 * s, by + 2.2 * s)], "w3"); c.rect(bx - 5 * s, by, 11 * s, .35, "w5"); c.shift(bx - 5 * s, by + 2.4 * s, 11 * s, .9, -1)
    if light:
        poly(c, [(0, 52), (0, 36), (9, 34), (20, 38), (27, 44), (31, 52)], "k3"); poly(c, [(0, 36), (9, 34), (20, 38), (12, 38), (6, 40), (0, 40)], "t3"); poly(c, [(8, 35), (9.2, 17), (13.8, 17), (15, 35)], "s6"); c.shift(12.6, 17, 2, 18, -1); c.rect(8.8, 22, 5.6, 3.4, "r3"); c.rect(8.4, 28.6, 6.3, 3.4, "r3"); c.rect(8.4, 16, 6.2, 1.1, "k3"); c.rect(9.8, 12.8, 3.4, 3.2, "o5", 90); poly(c, [(9, 12.8), (11.5, 10.4), (14, 12.8)], "r3")
    else:
        poly(c, [(138, 52), (138, 38), (128, 37), (118, 42), (110, 48), (107, 52)], "k3"); poly(c, [(138, 38), (128, 37), (118, 42), (126, 41), (138, 43)], "t3")
        for px, py, s in ((130, 38, 1.), (121, 42, .75)):
            c.line(px, py, px - 2.4 * s, py - 9 * s, "w3", None, 1.); c.line(px - 2.4 * s, py - 9 * s, px + .6 * s, py - 16 * s, "w3", None, .8)
            for ox, oy, w in ((-6.4, -9, 8), (2.6, -12, 8), (-3, -15.4, 7), (1, -18.4, 5)): [c.ring(px + (ox + q * w * .3) * s, py + (oy + .5 * abs(q)) * s, 1.8 * s, "t1", "t2") for q in (-1, 0, 1)]; c.rect(px + (ox - w * .4) * s, py + (oy - 1.7) * s, w * .7 * s, .4, "t3")
    for i in range(0, 70): c.shift(i * 2, 0, T, H_, -1)
    for j in range(0, 27): c.shift(0, j * 2, W_, T, -1)
    for _ in range(26): i, j = d.randrange(69), d.randrange(26); c.shift(i * 2 + T, j * 2 + T, 2 - T, 2 - T, d.choice([1, -1]))
    c.g[:] = 34; c.save(name, .7)


def water_rooms():
    """탕과 씻는 자리"""
    mural("ba_mural_a", 201); mural("ba_mural_b", 202, True)
    c = Canvas(160, 64, "t3", 203, scale=S); H, W = c.a.shape; y, x = np.mgrid[0:H, 0:W] / S; d = c.d      # 더운물. 한 장이 5 m 라 되풀이가 안 보인다
    from brush import mottle
    c.a[:] = STEP["b3"]; n = mottle(H, W, .010, .022, 5) + .5 * mottle(H, W, .03, .06, 9); q = np.random.default_rng(8).random((H // 2, W // 2)).repeat(2, 0).repeat(2, 1); c.a[n > .86 + .22 * q] = STEP["b4"]; c.a[n < .52 - .2 * q] = STEP["b2"]
    r = np.abs(mottle(H, W, .022, .075, 21) + .22 * mottle(H, W, .09, .2, 33) - .6); c.a[(r < .05) & (n > .5)] = STEP["b4"]; c.a[(r < .022) & (n > .66)] = STEP["b5"]
    c.g[:] = 26; c.save("ba_water", .35)
    c = Canvas(48, 24, "k3", 204, scale=S); d = c.d      # 탕 둘레의 잔 타일
    for j in range(16):
        for i in range(32): c.rect(i * 1.5 + T, j * 1.5 + T, 1.5 - T * 1.5, 1.5 - T * 1.5, d.choice(["b3", "b3", "b2", "b4", "t3", "b3"])); c.shift(i * 1.5 + T, j * 1.5 + T, 1.2, T, 1)
    c.save("ba_mosaic", .7)
    c = Canvas(12, 16, "b5", 205, scale=S); c.fade(0, 0, 12, 16, -1, 0, .7); poly(c, [(1, 9), (7, 1), (9, 1), (1, 12)], "s6"); poly(c, [(6, 14), (11, 7), (11, 9), (7.4, 14)], "s6"); c.specks(0, 11, 12, 5, 24, 1); c.specks(0, 13, 12, 3, 16, -1); c.edge(0, 0, 12, 16, "s6", "s3", .4); c.save("ba_glass", .3)      # 물때 앉은 낮은 거울
    c = Canvas(138, 8, "s6", 206, scale=S)      # 벽화 밑의 동네 가게 광고판
    for i, (a, b, bg, ink) in enumerate((("あさせ豆腐店", "朝六時から", "s6", "b2"), ("理容しおかぜ", "坂の上", "r3", "s6"), ("みさき薬局", "かぜ・腰痛に", "o5", "t1"), ("あまやどり", "珈琲と軽食", "t2", "o5"), ("朝霧町内会", "火の用心", "b2", "s6"))):
        x = i * 27.6; c.rect(x + .4, .4, 26.8, 7.2, bg); c.text(a, x + 13.8, 3, 3.3, ink, None, "min", bold=.5); c.text(b, x + 13.8, 6.2, 1.7, ink); c.edge(x + .4, .4, 26.8, 7.2, None, "k3", T); [c.rect(x + q, .9, .5, .5, "s3") for q in (.9, 26.2)]
    c.specks(0, 0, 138, 8, 60); c.g[:] = 20; c.save("ba_ads", .7)
    c = Canvas(6, 12, "s6", 207, scale=S); c.edge(0, 0, 6, 12, "w4", "w2", .5); c.rect(2.7, 2.6, .6, 7, "s4"); c.rect(2.7, 5, .6, 4.6, "r3"); c.ring(3, 9.8, .8, "r3", "r3"); [c.rect(3.6, 3 + i * 1.1, 1, .16, "k1") for i in range(6)]; c.text("42", 1.7, 1.7, 1.6, "r3"); c.save("ba_therm", .3)
    c = Canvas(48, 16, "w5", 208, scale=S)      # 김 빼는 높은 창. 저녁 하늘이 비친다
    for i in range(6): c.rect(i * 8 + .6, .8, 6.8, 14.4, "o5", 130); c.fade(i * 8 + .6, .8, 6.8, 9, 1, .7, 0); c.fade(i * 8 + .6, 7, 6.8, 8, -1, 0, .6); c.shift(i * 8 + .6, 7.6, 6.8, .5, -3); c.edge(i * 8 + .6, .8, 6.8, 14.4, "w3", "s6", .3)
    c.save("ba_high", .5)
    c = Canvas(64, 64, "s5", 209, scale=S); d = c.d      # 탕의 널 천장. 물방울 자국
    for i in range(16): c.shift(i * 4, 0, T * 1.5, 64, -2); c.shift(i * 4 + T * 1.5, 0, T, 64, 1); d.random() < .4 and c.shift(i * 4 + .4, 0, 3.4, 64, -1)
    for _ in range(26): c.ring(d.uniform(0, 64), d.uniform(0, 64), d.uniform(.5, 2.2), "s4", None, None, .25)
    c.specks(0, 0, 64, 64, 70); c.save("ba_boards", .9)
    c = Canvas(16, 16, "o4", 212, scale=S); c.specks(0, 0, 16, 16, 10); c.specks(0, 0, 16, 16, 6, 1); c.save("ba_yellow", .6)      # 노란 바가지와 의자
    c = Canvas(20, 8, "s6", 210, scale=S); c.edge(0, 0, 20, 8, "s6", "b3", .4); c.text("ふかい", 10, 4, 4, "b2", None, "min"); c.save("ba_deep", .3)
    c = Canvas(20, 8, "s6", 211, scale=S); c.edge(0, 0, 20, 8, "s6", "b3", .4); c.text("あさい", 10, 4, 4, "r3", None, "min"); c.save("ba_low", .3)


def dressing():
    """탈의실: 등나무 바닥과 바구니, 큰 거울, 알림"""
    def weave(c, x0, y0, w, h, post, t, ks):
        """등나무 엮음: 가로로 길게 이어지는 살이 날대마다 앞뒤로 넘나든다. 이음매가 없어 벽돌로 안 보인다"""
        c.rect(x0, y0, w, h, "w3"); H, W = c.a.shape; y, x = np.mgrid[0:H, 0:W] / S; on = (x >= x0) & (x < x0 + w) & (y >= y0) & (y < y0 + h); j = np.floor((y - y0) / t).astype(int); v = (y - y0) / t - j
        bow = np.cos((x - x0) / post * math.pi + j * math.pi)      # 1 이면 날대 앞으로 불룩, -1 이면 뒤로 숨는다
        tone = np.array([STEP[k] for k in ks], np.uint8)[(j * 7 + j // 3) % len(ks)]; c.a[on] = tone[on]
        m = on & (bow < -.86); c.a[m] = DOWN[c.a[m]]; m = on & (v > .72); c.a[m] = DOWN[c.a[m]]      # 날대 밑으로 숨는 데와 살 사이의 그늘
    c = Canvas(48, 48, "w5", 220, scale=S); weave(c, 0, 0, 48, 48, 4, 1, ["w5", "o3", "w5", "w5"]); c.save("ba_rush", .8)      # 등나무를 엮은 바닥
    c = Canvas(24, 12, "w3", 221, scale=S); weave(c, 0, 0, 24, 12, 2, 1, ["o3", "w5", "o3"])      # 바구니의 겉
    c.rect(0, 0, 24, 1, "w5"); [c.shift(i * 1.2, 0, .4, 1, -1) for i in range(20)]; c.save("ba_wick", .6)
    c = Canvas(44, 40, "b5", 222, scale=S)      # 큰 거울. 마을 사람들이 보탠 것
    c.fade(0, 0, 44, 40, -1, .1, .7); poly(c, [(3, 26), (22, 1), (28, 1), (3, 34)], "s6"); poly(c, [(24, 38), (42, 14), (42, 18), (28, 38)], "s6"); c.rect(1, 33, 42, 6, "b4"); c.fade(1, 31, 42, 4, -1, 0, .8); c.specks(1, 34, 42, 5, 20, -1); c.text("寄贈　朝霧町内会", 22, 3.6, 2.2, "o2", None, "min"); c.edge(0, 0, 44, 40, "w4", "w2", 1.1); c.edge(1.1, 1.1, 41.8, 37.8, "o3", "s3", .3); c.save("ba_big", .4)
    c = Canvas(15, 22, "s6", 223, scale=S); d = c.d; c.rect(0, 0, 15, 9.6, "b4"); poly(c, [(0, 9.6), (0, 6), (4, 3.4), (8, 7), (11, 5), (15, 8), (15, 9.6)], "t2"); c.ring(11.4, 2.6, 1.2, "o5", "s6"); c.text("七月", 3.6, 11.7, 2.4, "r3", None, "min")      # 달력
    for j in range(5):
        for i in range(7):
            if 3 <= j * 7 + i < 34: c.rect(1.2 + i * 1.9, 14 + j * 1.5, .9, .7, "r3" if i == 0 else "b2" if i == 6 else "k2")
    c.ring(8.2, 17.4, .9, "r3"); c.text("あさせ豆腐店", 10, 11.7, 1.3, "k1"); c.rect(0, 0, 15, .5, "s3"); c.edge(0, 0, 15, 22, None, "s3", T); c.save("ba_cal", .3)
    for n, (w, h, ls, ink) in enumerate(((16, 10, ("貴重品は", "番台へ"), "r3"), (16, 10, ("足もとに", "ご用心"), "b1"), (12, 13, ("ドライヤー", "三分", "十円"), "k1"), (12, 15, ("忘れもの", "あずかって", "います"), "t1"))):
        c = Canvas(w, h, "s6", 224 + n, scale=S); [c.text(q, w / 2, (i + .75) * h / (len(ls) + .4), 2.5 if n < 2 else 1.7, ink, None, "min") for i, q in enumerate(ls)]; c.edge(0, 0, w, h, "s5", "s3", .25); [c.rect(q, .4, .7, .7, "r3") for q in (.7, w - 1.4)]; c.fade(0, h * .5, w, h * .5, -1, 0, .35); c.save(f"ba_note{n}", .4)
    c = Canvas(14, 14, None, 228, scale=S); c.ring(7, 7, 6.6, "s3", "k2", thick=.6); [poly(c, [(7, 7), (7 + 5.6 * math.cos(a), 7 + 5.6 * math.sin(a)), (7 + 5.6 * math.cos(a + 1.1), 7 + 5.6 * math.sin(a + 1.1))], "b4") for a in (0.3, 2.4, 4.5)]      # 벽 선풍기
    [c.line(7, 7, 7 + 6.4 * math.cos(q), 7 + 6.4 * math.sin(q), "s5", None, .22) for q in np.linspace(0, math.tau, 19)[:-1]]; [c.ring(7, 7, r, "s5", None, None, .3) for r in (2.6, 4.6, 6.6)]; c.ring(7, 7, 1.5, "b3", "s6"); c.save("ba_fan", .3)
    c = Canvas(30, 18, "b4", 229, scale=S); [c.rect(0, 2 + i * 3, 30, 1, "s6" if i % 2 else "b5") for i in range(5)]; c.specks(0, 0, 30, 18, 80, -1); [c.rect(q, 0, .5, 18, "s5") for q in (.0, 29.5)]; c.save("ba_mat", 1.)
    c = Canvas(32, 32, "w2", 230, scale=S); [(c.shift(0, j * 8, 32, .5, -1), c.shift(0, j * 8 + 1.2, 32, 1.2, 1), c.shift(0, j * 8 + 1.7, 32, .3, 1)) for j in range(4)]; c.specks(0, 0, 32, 32, 26); c.save("ba_vinyl", .7)
    c = Canvas(32, 32, "s5", 231, scale=S); d = c.d      # 수건 천
    for j in range(64): c.shift(0, j * .5, 32, T, 1 if j % 2 else 0)
    c.rect(0, 5, 32, .8, "b3"); c.rect(0, 6.6, 32, .5, "b3"); c.specks(0, 0, 32, 32, 60); c.save("ba_cloth", .8)
    c = Canvas(12, 30, "s6", 232, scale=S); c.rect(0, 0, 12, 3, "b3"); [c.rect(0, 5 + i * .9, 12, .3, "b4") for i in range(3)]; c.text("朝霧湯", 6, 17, 3.4, "b2", None, "min", down=True); c.rect(0, 27, 12, .7, "b3"); [c.fade(i * 4 + 1, 0, 1.2, 30, -1, .1, .5) for i in range(3)]; c.save("ba_towel", .5)


def hall():
    """현관과 番台 둘레"""
    c = Canvas(44, 34, "b1", 240, scale=S); d = c.d; c.light(0, 0, 44, 34, 40)      # 유리장: 수건, 비누, 면도기
    for j in range(3):
        y = 1.4 + j * 10.4; c.rect(1, y, 42, 9.4, "w4", 70); c.rect(1, y, 42, 1, "o5", 150); x = 2
        while x < 39:
            k = d.randrange(4) if j else 0
            if k == 0: [c.rect(x, y + 7.8 - i * 1.7, 6.6, 1.5, ("s6", "b4", "s6", "p2", "o5")[(i + j + int(x)) % 5], 60) for i in range(4 if j else 3)]; x += 7.4
            elif k == 1: c.rect(x, y + 2.8, 2.6, 6.6, d.choice(["r3", "t3", "b3"]), 60); c.rect(x + .5, y + 1.6, 1.6, 1.3, "s6", 60); c.rect(x + .3, y + 4.6, 2, 2.2, "s6", 60); x += 3.2
            elif k == 2: [(c.rect(x, y + 7.4 - i * 2, 4, 1.8, ("p2", "s6", "o5")[i], 60), c.edge(x, y + 7.4 - i * 2, 4, 1.8, "s6", "k2", T)) for i in range(3)]; x += 4.6
            else: c.rect(x, y + 3.4, 5, 6, "s6", 60); [c.rect(x + .6 + i * 1.1, y + 4.2, .5, 4.4, ("b3", "p2", "t3", "o3")[i], 60) for i in range(4)]; x += 5.6
        c.rect(1, y + 9.4, 42, 1, "s5")
    poly_ = [(4, 32), (18, 2), (20, 2), (6, 32)]; m = shape(c, poly_); c.move((slice(None), slice(None)), 1, m); c.edge(0, 0, 44, 34, "w5", "w2", 1.); c.rect(21.6, 1, .8, 32, "w4"); [c.ring(q, 17, .7, "o3", "k1") for q in (20.4, 23.6)]; c.save("ba_case", .4)
    c = Canvas(40, 46, "s6", 245, scale=S); d = c.d; c.edge(0, 0, 40, 46, "w4", "w2", .9); c.rect(1.4, 1.4, 37.2, 43.2, "o5"); c.text("朝霧湯常連番付", 20, 4.4, 3.4, "k1", None, "min", bold=.5)      # 단골 번호표. 이름은 모두 지어낸 것
    c.text("東", 9, 9, 3., "r3", None, "min"); c.text("西", 31, 9, 3., "r3", None, "min"); c.rect(19.8, 7.6, .4, 36, "k2")
    names = "豆腐屋の父 理髪の旦那 坂上の祖母 薬局の先生 郵便の若衆 船宿の主 角の煙草屋 三番の姉さん 大工の留 猫の隠居 パン屋の娘 駅長さん 魚屋の辰 写真館の弟 八百屋の嫁 町会長".split()
    for i, q in enumerate(names):
        s = i % 2; j = i // 2; size = (2.5, 2.1, 1.8, 1.6)[min(j // 2, 3)]; c.text(q, (17.3 if s == 0 else 37) - (j % 4) * 4.2, 19 + (j // 4) * 17, size, "k1", None, "min", down=True, gap=-1.5)
    c.save("ba_rank", .4)
    for n, (w, bg, ink) in enumerate((("福", "s6", "k0"), ("湯", "s6", "b1"), ("笑", "o5", "r2"))): c = Canvas(8.6, 9.6, bg, 246 + n, scale=S); c.text(w, 4.3, 4.6, 6.4, ink, None, "min", bold=1); c.rect(6.6, 7.4, 1, 1, "r3"); c.edge(0, 0, 8.6, 9.6, "o4", "o3", .3); c.save(f"ba_shiki{n}", .3)
    for n in range(3):      # 아이들 그림
        c = Canvas(13, 9.6, "s6", 250 + n, scale=S)
        if n == 0: c.rect(1, 6, 11, 2.6, "b4"); [c.ring(3.4 + i * 3.2, 5.6, 1.1, "k2", "o5") for i in range(3)]; [c.line(3 + i * 3.2, 5.7, 3.8 + i * 3.2, 5.7, "r3", None, .3) for i in range(3)]; [c.line(3 + i * 3, 3.6, 3.6 + i * 3, 1.4, "s3", None, .3) for i in range(3)]
        if n == 1: c.rect(4, 1, 1.6, 7.6, "r3"); c.rect(6.4, 5, 5, 3.6, "b3"); c.ring(10.6, 2.2, 1.2, "o4", "o4"); [c.ring(4.8 + i * 1.2, 1.2 + i * .1 - i * .3, .9, "s4") for i in range(3)]; c.rect(.8, 8.6, 11.4, .4, "g3")
        if n == 2: c.ring(5, 5, 2.6, "o3", "o4"); poly(c, [(3, 3.2), (3.4, 1), (5, 2.6)], "o4"); poly(c, [(5.4, 2.6), (6.8, 1), (7, 3.4)], "o4"); c.rect(4, 4.4, .5, .6, "k1"); c.rect(5.8, 4.4, .5, .6, "k1"); c.line(4.6, 6, 5.6, 6, "r3", None, .3); c.text("ねこ", 10.4, 4.6, 2, "b2", None, "min", down=True)
        [c.rect(q, .2, 1.4, .6, "o4") for q in (.6, 11)]; c.edge(0, 0, 13, 9.6, None, "s4", T); c.save(f"ba_kid{n}", .3)
    c = Canvas(30, 20, "w3", 254, scale=S); c.edge(0, 0, 30, 20, "w5", "w1", .7)      # 못에 건 신발장 나무패
    for i in range(18):
        x, y = 2 + (i % 6) * 4.5, 1.6 + (i // 6) * 6; c.rect(x + 1.3, y, .5, .6, "s4")
        if i in (2, 7, 13, 16): continue
        c.rect(x, y + .8, 3.2, 4.2, "w6"); c.edge(x, y + .8, 3.2, 4.2, "o5", "w3", .25); c.text(num(i + 1), x + 1.7, y + 3, 1.7 if len(num(i + 1)) > 1 else 2.4, "k0", None, "min")
    c.save("ba_tags", .4)
    c = Canvas(17, 12, "s5", 255, scale=S); c.rect(.6, .6, 15.8, 2.6, "s6"); c.text("海辺新聞", 5, 1.9, 1.9, "k1", None, "min"); c.rect(9.6, 3.6, 6.4, 4, "k3"); poly(c, [(9.6, 7.6), (12, 5), (14, 6.6), (16, 5.6), (16, 7.6)], "s4"); [c.rect(.8, 4 + i * .75, 8.2, .25, "s3") for i in range(10)]; [c.rect(9.6, 8.4 + i * .75, 6.4, .25, "s3") for i in range(4)]; c.edge(0, 0, 17, 12, "s6", "s4", .2); c.save("ba_news", .4)
    c = Canvas(9, 9, "p1", 256, scale=S); c.edge(0, 0, 9, 9, "p2", "p0", .4); c.ring(4.5, 5, 3, "s5", "s6"); [c.ring(4.5 + 2 * math.cos(a), 5 + 2 * math.sin(a), .34, "k1", "k1") for a in np.linspace(.4, 5.6, 10)]; c.rect(3.8, 4.4, 1.4, 1.2, "s4"); c.rect(6.6, 1, 1.4, .3, "k0"); c.save("ba_dial", .3)
    c = Canvas(21, 29, "b2", 257, scale=S); d = c.d; c.rect(0, 17, 21, 12, "b1")      # 불꽃 그림
    for x, y, r, k in ((7, 8, 6, "o5"), (15, 11, 4.4, "r5"), (12, 4, 2.8, "s6")): [c.line(x + r * .3 * math.cos(a), y + r * .3 * math.sin(a), x + r * math.cos(a), y + r * math.sin(a), k, 40, .25) for a in np.linspace(0, math.tau, 17)[:-1]]
    c.text("港の花火", 10.5, 20.6, 4., "o5", None, "min", bold=.5); c.text("八月一日　夜八時", 10.5, 25, 1.9, "s6"); c.edge(0, 0, 21, 29, None, "k1", T); c.save("ba_fire", .4)


def outer():
    """바깥의 얼룩과 이끼, 기와 끝, 계량기 옆의 것들. 바탕이 비치는 그림은 그늘 점만 찍는다"""
    from brush import mottle
    def stain(name, w, h, k, f, seed, big=(.05, .08)):
        c = Canvas(w, h, None, seed, scale=S); H, W = c.a.shape; y, x = np.mgrid[0:H, 0:W] / S; n = mottle(H, W, *big, seed) * .75 + mottle(H, W, big[0] * 5, big[1] * 5, seed + 2) * .25; q = np.random.default_rng(seed).random((H // 2 + 1, W // 2 + 1)).repeat(2, 0).repeat(2, 1)[:H, :W]
        c.a[f(x / w, y / h, n) > .30 + .62 * q] = STEP[k]; return c
    c = stain("ba_splash", 128, 20, "k3", lambda x, y, n: (y ** 1.6) * (.25 + 1.1 * n), 260, (.03, .05)); c.save("ba_splash", .5)      # 벽 밑에 튄 흙물
    c = stain("ba_drip", 128, 44, "s3", lambda x, y, n: (1 - y) ** 1.1 * (n - .30) * 1.9, 261, (.10, .004)); c.save("ba_drip", .5)      # 처마에서 흐른 물때
    c = stain("ba_wet", 96, 36, "b1", lambda x, y, n: (1 - (2 * y - 1) ** 2) * (1 - (2 * x - 1) ** 4) * (n * 2.1 - .35), 262, (.018, .012)); m = c.a != CLEAR; H, W = c.a.shape; r = mottle(H, W, .012, .05, 77); c.a[m & (r > .70)] = STEP["b2"]; c.save("ba_wet", .3)
    c = stain("ba_damp", 96, 36, "s3", lambda x, y, n: (1 - (2 * y - 1) ** 2) * (1 - (2 * x - 1) ** 4) * (n * 1.9 - .45), 267, (.018, .012)); c.save("ba_damp", .3)      # 탕 바닥에 넘친 물
    c = stain("ba_moss", 128, 6, "g2", lambda x, y, n: y * .7 + n * .9 - .35, 263, (.05, .06)); m = c.a != CLEAR; H, W = c.a.shape; r = mottle(H, W, .2, .2, 5); c.a[m & (r > .55)] = STEP["g3"]; c.a[m & (r > .8)] = STEP["g4"]; c.save("ba_moss", .8)
    c = Canvas(4, 4, None, 264, scale=S); c.ring(2, 2, 1.9, "s1", "s3", thick=.5); [c.ring(2 + .55 * math.cos(a), 2 + .55 * math.sin(a), .42, "s1", "s1") for a in (0.3, 2.4, 4.5)]; c.save("ba_tomoe", .3)      # 기와 끝의 소용돌이
    c = Canvas(10, 14, "w5", 265, scale=S); c.edge(0, 0, 10, 14, "w6", "w2", .5); c.text("傘", 5, 4, 4, "k1", None, "min"); c.text("お忘れなく", 5, 10, 1.7, "k1", None, "min"); c.save("ba_kasa", .4)
    c = Canvas(18, 26, "k2", 266, scale=S); c.edge(0, 0, 18, 26, "w4", "w1", .8); c.text("本日のお湯", 9, 3.8, 2.4, "s6", None, "min"); c.text("ゆず湯", 9, 10, 4.6, "o5", None, "min", bold=.5); c.text("四十二度", 9, 16, 2.4, "s6", None, "min"); c.ring(6, 21.4, 1.8, "o4", "o4"); c.ring(11, 21.8, 1.5, "o4", "o4"); c.rect(6, 19.2, 1.2, .5, "g4"); c.save("ba_today", .5)


def fire_yard():
    """불 때는 마당"""
    from brush import mottle
    c = Canvas(96, 80, "w2", 270, scale=S); d = c.d      # 물때 낀 세로 널벽. 밑은 젖어 검고 위는 볕에 바랬다
    x = 0
    while x < 96:
        w = d.uniform(5, 7.6); k = d.choice(["w2", "w3", "w2", "s2", "w2"]); c.rect(x, 0, w, 80, k); [c.shift(x + d.uniform(.3, w - .5), d.uniform(0, 60), T, d.uniform(10, 40), d.choice([-1, -1, 1])) for _ in range(9)]; c.rect(x, 0, T * 2, 80, "k0"); c.shift(x + T * 2, 0, T, 80, 1)
        for y in (6, 40, 74): c.rect(x + w * .3, y, .4, .4, "k1"); c.rect(x + w * .7, y, .4, .4, "k1"); c.shift(x + w * .3, y + .4, .4, d.uniform(1, 4), -1)
        x += w
    c.fade(0, 48, 96, 32, -1, 0, 1.); c.fade(0, 66, 96, 14, -1, 0, .9); c.fade(0, 0, 96, 20, 1, .6, 0); c.save("ba_board", .9)
    c = Canvas(64, 44, "s3", 271, scale=S); d = c.d      # 아연 물통
    [(c.shift(0, y, 64, .5, 1), c.shift(0, y + .5, 64, .4, -2)) for y in (3, 15, 27, 39)]; [c.rect(i * 4 + 1, y - 1, .4, .4, "s5") for i in range(16) for y in (3, 39)]; c.drips(0, 4, 64, 16, 22); c.specks(0, 0, 64, 44, 60)
    for _ in range(9): x, y = d.uniform(0, 60), d.choice([3.6, 15.6, 27.6]); c.rect(x, y, d.uniform(.4, 1.6), d.uniform(2, 8), "o1"); c.rect(x + .2, y, .4, d.uniform(2, 6), "o2")
    c.save("ba_tank", .9)
    c = Canvas(7, 7, None, 272, scale=S); c.ring(3.5, 3.5, 3.2, "o3", "s6", thick=.7); [c.line(3.5 + 2 * math.cos(a), 3.5 + 2 * math.sin(a), 3.5 + 2.5 * math.cos(a), 3.5 + 2.5 * math.sin(a), "k1", None, .2) for a in np.linspace(2.4, 7, 9)]; c.line(3.5, 3.5, 5, 2, "r3", None, .4); c.ring(3.5, 3.5, .5, "k1", "k1"); c.save("ba_gauge", .2)
    c = Canvas(20, 27, None, 273, scale=S); m = poly(c, [(7.6, 1), (12.4, 1), (15.6, 2), (19, 13), (16.6, 14.2), (15, 9), (15.6, 26), (4.4, 26), (5, 9), (3.4, 14.2), (1, 13), (4.4, 2)], "b2")      # 벽에 건 작업복
    for a, b in ((7, 6), (9, 8.6), (12.6, 13.4)): q = c.a.copy(); c.line(a, 8, b, 25.6, "b1", None, .5); c.line(a + .5, 9, b + .5, 25, "b3", None, .3); c.a[~m] = q[~m]
    c.rect(9.8, 2, .5, 24, "b1"); [c.rect(9.8, 4 + i * 4, .6, .6, "s5") for i in range(5)]; c.edge(11.4, 8, 3, 3.4, "b3", "b0", .25); c.rect(5.4, 17, 3.2, 3.6, "b1"); c.rect(8.6, .6, 2.8, 1.2, "b1"); c.save("ba_coat", .6)
    c = Canvas(9, 10, None, 274, scale=S)      # 목장갑
    for x, k in ((.4, "s6"), (4.6, "s5")): c.rect(x + .5, 1, 3, 5.4, k); c.rect(x + .5, 0, 3, 1.2, "o4"); [c.rect(x + .5 + i * .8, 6.2, .66, 2.2 + (i in (1, 2)) * .8, k) for i in range(4)]; c.rect(x + 3.3, 3.4, .7, 2.6, k); c.rect(x + .7, 3.4, 2.6, 4, "s4" if k == "s5" else "s5")
    c.save("ba_glove", .6)
    c = Canvas(24, 7, None, 275, scale=S); poly(c, [(0, 2.6), (16, .8), (16, 5.4), (0, 4)], "s4"); [poly(c, [(i * .9, 4 + i * .09), (i * .9 + .9, 4 + i * .09), (i * .9 + .45, 5 + i * .09)], "s4") for i in range(17)]; c.rect(16, 2.2, 7.6, 2.2, "w4"); c.rect(16, 2.2, 7.6, .4, "w5"); c.save("ba_saw", .5)
    c = Canvas(96, 64, None, 276, scale=S); d = c.d      # 톱밥과 부스러기
    H, W = c.a.shape; n = mottle(H, W, .012, .014, 9) + .3 * mottle(H, W, .06, .06, 12); q = np.random.default_rng(3).random((H // 3 + 1, W // 3 + 1)).repeat(3, 0).repeat(3, 1)[:H, :W]; y, x = np.mgrid[0:H, 0:W]; rim_ = np.minimum(np.minimum(x, W - x) / W, np.minimum(y, H - y) / H) * 4
    v = n * np.clip(rim_, 0, 1); c.a[v > .42 + .75 * q] = STEP["w5"]; c.a[v > .62 + .9 * q] = STEP["o4"]
    for _ in range(150): x, y, a, l = d.uniform(3, 93), d.uniform(3, 61), d.uniform(0, 3.14), d.uniform(.6, 2.2); c.line(x, y, x + l * math.cos(a), y + l * math.sin(a), d.choice(["w5", "o4", "w4", "w2", "w6"]), None, d.choice([.3, .5]))
    c.save("ba_dust", .6)
    c = Canvas(48, 8, "w4", 277, scale=S); d = c.d      # 장작의 자른 면 여섯 가지. 가운데가 나무의 심
    for i in range(6):
        k = ("w5", "o3", "w4", "w6", "o3", "w5")[i]; c.rect(i * 8, 0, 8, 8, k); ox, oy = i * 8 + 4 + d.uniform(-1.6, 1.6), 4 + d.uniform(-1.6, 1.6); H, W = c.a.shape; y, x = np.mgrid[0:H, 0:W] / S; m = (x >= i * 8) & (x < i * 8 + 8); r = np.hypot((x - ox) * d.uniform(.9, 1.1), y - oy) + .3 * mottle(H, W, .06, .06, i); b = np.zeros_like(m); b[:] = m & ((r % .9) < .24); c.move((slice(None), slice(None)), -1, b); c.a[m & (r < .3)] = STEP["w2"]
        for _ in range(3): a = d.uniform(0, 6.3); l = d.uniform(1.4, 3.4); c.line(ox, oy, ox + l * math.cos(a), oy + l * math.sin(a), "w2", None, .2)
        c.fade(i * 8, 0, 8, 8, -1, .15, .15)
    c.save("ba_end", .6)
    c = Canvas(64, 32, "w2", 278, scale=S); d = c.d      # 나무껍질과 쪼갠 면
    for j in range(32): k = d.choice(["w1", "w2", "w3", "w2", "k2"]); c.rect(0, j, 64, 1, k); [c.shift(d.uniform(0, 60), j + d.uniform(0, .8), d.uniform(3, 12), T, d.choice([1, -1])) for _ in range(6)]
    c.save("ba_bark", 1.)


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


def draw(): tiles(); fronts(); inside(); water_rooms(); dressing(); hall(); outer(); fire_yard()
