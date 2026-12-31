"""계단 골목의 나무 격자문 집(QuietKoshi.gd)의 그림. 두부 가게에 냄비를 들고 온 아이네 집이다. 저녁을 짓는 부엌, 불 켜진 방, 널어 둔 작은 옷.
이름은 지어낸 것이다. draw() 하나로 모두 다시 그려진다."""
import math
import numpy as np
from brush import CLEAR, Canvas, STEP, mottle
from own.dagashi import shape
from own.family import poly, S

T = 1 / 6


def blocks():
    c = Canvas(50, 48, "s3", 700, scale=S); d = c.d      # 시멘트 블록. 줄눈만 있고 면은 쉰다
    for j in range(8):
        for i in range(-1, 5):
            x = i * 12.5 + (6.25 if j % 2 else 0); y = j * 6
            if d.random() < .22: c.shift(x + .3, y + .3, 12, 5.5, d.choice([-1, 1]) if d.random() < .3 else 0)
            c.rect(x, y, 12.5, .3, "s2"); c.rect(x, y, .3, 6, "s2"); c.shift(x + .3, y + .3, 12.2, T, 1)
    c.specks(0, 0, 50, 48, 14); c.save("kh_block", .25)
    c = Canvas(12.5, 12, "s3", 701, scale=S); H, W = c.a.shape; y, x = np.mgrid[0:H, 0:W] / S; x = x - 6.25; y = y - 6      # 소용돌이를 눌러 찍은 무늬 블록
    r = np.hypot(x, y); a = np.arctan2(y, x); v = (r - a / (2 * np.pi) * 1.75) % 1.75; m = r < 5.1; c.a[m & (v < .62)] = STEP["s1"]; c.a[m & (v > .62) & (v < .95)] = STEP["s5"]; c.a[m & (v >= .95) & (v < 1.5)] = STEP["s4"]
    c.a[(r > 5.1) & (r < 5.5)] = STEP["s2"]; c.edge(0, 0, 12.5, 12, "s5", "s1", .3); c.save("kh_spiral", .25)


def boards():
    c = Canvas(76.8, 64, "k2", 715, scale=S); d = c.d      # 그을린 삼나무 널. 널이 넓고 결을 눌러 걸을 때 자글거리지 않는다
    for i in range(8):
        x = i * 9.6; c.rect(x, 0, 9.6, 64, ("w1", "w0", "w1", "w1", "w0", "w1", "w1", "w0")[i]); c.rect(x, 0, .5, 64, "k1"); c.rect(x + .5, 0, .34, 64, "w2")
        for _ in range(3): c.rect(x + d.uniform(1.5, 8), d.uniform(0, 40), .5, d.uniform(8, 24), "w0" if i % 3 else "w1")
    c.save("kh_char", .2)
    c = Canvas(128, 26, "s2", 716, scale=S); d = c.d      # 다듬은 화강석 담. 줄눈과 물때만 있고 돌의 면은 쉰다
    for j in range(2):
        for i in range(-1, 5):
            x = i * 25.6 + (12.8 if j else 0); y = j * 13
            if d.random() < .4: c.rect(x, y, 25.6, 13, "s3")
            c.rect(x, y, .4, 13, "k2"); c.rect(x + .4, y, .3, 13, "s4")
    for j in range(2): c.rect(0, j * 13, 128, .4, "k2"); c.rect(0, j * 13 + .4, 128, .3, "s4")
    for _ in range(16): c.shift(d.uniform(0, 126), 0, d.uniform(.8, 2.6), d.uniform(8, 26), -1)
    c.save("kh_stone", .3)


def views():
    c = Canvas(48, 31, "o4", 703, scale=S); d = c.d; c.g[:] = 96      # 부엌 창 너머: 타일 벽과 선반, 냄비를 젓는 어머니의 등
    for i in range(17): c.rect(i * 3, 9, T, 13, "o3", 90)
    for j in range(5): c.rect(0, 9 + j * 3, 48, T, "o3", 90)
    c.rect(0, 0, 48, 9, "o5", 100); c.rect(0, 7.6, 30, .9, "w3", 60)
    for x, w, h, k in ((1, 3.4, 4.2, "b3"), (5, 2.6, 5.2, "r3"), (8.4, 3, 3.4, "s6"), (12, 4.2, 2.8, "o2"), (17, 2.4, 5, "g3"), (20.4, 3.2, 3.6, "s5"), (24.4, 4, 2.6, "t3")): c.rect(x, 7.6 - h, w, h, k, 74); c.rect(x, 7.6 - h, .4, h, "s6", 90)
    for x, l in ((32, 6), (34.4, 4.6), (37, 6.6)): c.line(x, 8.4, x, 8.4 + l, "w2", 50, .35); c.ring(x, 9 + l, 1., "k2", "w2", 50)
    c.rect(0, 23.4, 48, 1.2, "s6", 84); c.rect(0, 24.6, 48, 7, "w4", 60)
    m = shape(c, [(14.8, 31), (15.2, 18.6), (17.4, 15.8), (20.4, 14.8), (23.6, 14.8), (26.6, 15.8), (28.6, 18.6), (29.4, 31)]); c.a[m] = STEP["b3"]; c.g[m] = 52      # 어깨와 등
    c.ring(22, 10.2, 3.4, "w1", "w1", 34); c.ring(22, 7, 1.7, "w1", "w1", 34); c.rect(20.8, 13, 2.4, 2, "w5", 60)
    c.line(18.4, 15.6, 25.4, 23, "s6", 74, .7); c.line(25.6, 15.6, 18.6, 23, "s6", 74, .7); c.rect(15.4, 22.6, 13.4, 1, "s6", 74); c.line(28, 18.4, 33.4, 21, "b3", 52, 2.2); c.ring(33.6, 20.6, .9, "w5", "w5", 60); c.line(33.6, 20.6, 36, 17.6, "w3", 60, .5)
    c.rect(33, 20.4, 8.4, 4, "b2", 60); c.rect(32.4, 20, 9.6, .6, "s5", 80); c.rect(43, 18.6, 3.4, 4.8, "s5", 80); c.rect(3, 20, 7, 3.4, "o1", 64)
    c.save("kh_kitchen", .3)
    c = Canvas(52, 52, "o4", 704, scale=S); c.g[:] = 92      # 불 켜진 방: 낮은 상, 신문을 펴 든 아버지, 달력과 텔레비전
    c.rect(0, 0, 52, 5, "w3", 50); c.rect(0, 4.6, 52, .7, "w2", 40); c.rect(26, 5, .9, 34, "w3", 50); c.rect(5, 9, 8, 11, "s6", 100); c.rect(5, 9, 8, 4, "b3", 80); [c.rect(5.8 + i * 1.7, 14.4 + j * 1.6, .7, .7, "k2", 60) for i in range(4) for j in range(3)]
    c.rect(34, 24, 13, 10, "w2", 40); c.rect(35.2, 25, 8.6, 7.6, "b4", 110); c.rect(45, 26, 1, 1, "o4", 90); c.rect(33, 34, 15, 5, "w3", 50); c.rect(0, 39, 52, 13, "g4", 60); [c.rect(0, 39 + i * 3.4, 52, T, "g3", 50) for i in range(4)]; c.line(17, 39, 12, 52, "g2", 40, .5)
    m = shape(c, [(8, 46), (8.8, 31), (12, 27.6), (18.6, 27.6), (21.4, 31), (22.6, 46)]); c.a[m] = STEP["t2"]; c.g[m] = 50; c.ring(15.2, 22.6, 3.5, "w5", "w5", 66); c.line(12.8, 22.4, 14.2, 22.6, "w1", 40, .35); c.line(16.2, 22.6, 17.6, 22.4, "w1", 40, .35); m = shape(c, [(11.6, 22.6), (11.8, 19), (15.2, 18), (18.8, 19), (18.9, 22), (17.6, 20.6), (13, 20.6)]); c.a[m] = STEP["w1"]; c.g[m] = 40
    c.rect(8.6, 29.6, 15.4, 10.4, "s6", 92); c.rect(16.2, 29.6, .3, 10.4, "s4", 70); [c.rect(9.6 + (i % 2) * 7.6, 31 + i // 2 * 1.5, 5.4, .5, "s3", 64) for i in range(12)]
    c.rect(4, 42, 32, 1.5, "w4", 74); c.rect(5.6, 43.4, 1.5, 7, "w2", 44); c.rect(32.6, 43.4, 1.5, 7, "w2", 44); [c.ring(x, 41.2, 1.2, "s6", "b3", 84) for x in (24.6, 28.4, 32)]
    c.rect(25, 0, .3, 10, "k1"); poly(c, [(20.4, 13), (22.6, 9.6), (27.8, 9.6), (30, 13)], "o5"); c.g[c.box(20, 9.4, 10.4, 4)] = 126; c.save("kh_room", .3)


def bits():
    for n, (k, e) in enumerate((("r3", "s6"), ("b4", "o4"), ("s6", "r3"))):      # 작은 셔츠
        c = Canvas(14, 14, None, 710 + n, scale=S); m = shape(c, [(0, 3), (4, .4), (5.6, 1.2), (8.4, 1.2), (10, .4), (14, 3), (12.4, 6), (10.8, 5.2), (10.8, 13.6), (3.2, 13.6), (3.2, 5.2), (1.6, 6)]); c.a[m] = STEP[k]
        if n < 2: [c.rect(3.2, 6 + i * 2.6, 7.6, .8, e) for i in range(3)]
        else: c.ring(7, 7.4, 1.8, e, "o3")
        c.save(f"kh_tee{n}", .2)
    c = Canvas(11, 9, None, 714, scale=S); m = shape(c, [(.4, 0), (10.6, 0), (11, 8.6), (6.2, 8.8), (5.5, 4), (4.8, 8.8), (0, 8.6)]); c.a[m] = STEP["b2"]; c.rect(.4, 0, 10.2, 1, "b3"); c.rect(.4, 1, .5, 7.6, "s6"); c.save("kh_shorts", .2)
    c = Canvas(9, 8, None, 715, scale=S)
    for x in (.4, 5): c.rect(x, 0, 2.2, 5.6, "s6"); c.rect(x, 4.6, 3.4, 2.2, "s6"); c.rect(x, .7, 2.2, .5, "b3")
    c.save("kh_socks", .1)
    c = Canvas(12, 14, "o3", 716, scale=S); c.edge(0, 0, 12, 14, "o4", "o1", .5); c.rect(0, 0, 12, 1.6, "o2"); c.text("牛乳", 6, 6, 3.8, "b1"); c.text("朝 二本", 6, 10.6, 2, "w2"); c.save("kh_milk", .3)
    c = Canvas(6, 14, "w5", 717, scale=S); c.edge(0, 0, 6, 14, "w6", "w3", .4); c.text("汐見", 3, 7, 4, "k1", None, "min", down=True); c.save("kh_name", .2)
    c = Canvas(10, 10, None, 718, scale=S); H, W = c.a.shape; y, x = np.mgrid[0:H, 0:W] / S      # 나팔꽃 잎: 세 갈래
    m = shape(c, [(5, 9.6), (3.4, 7.4), (.4, 6.8), (1.6, 4.2), (3.4, 3.9), (5, .4), (6.6, 3.9), (8.4, 4.2), (9.6, 6.8), (6.6, 7.4)]); c.a[m] = STEP["g3"]; c.a[m & (x > 5)] = STEP["g2"]; c.line(5, 9.4, 5, 1.6, "g4", None, .3); c.line(5, 7.6, 2, 5.6, "g4", None, .25); c.line(5, 7.6, 8, 5.6, "g4", None, .25); c.save("kh_asaleaf", .2)
    c = Canvas(8, 8, None, 719, scale=S); c.ring(4, 4, 3.6, "b4", "b3"); c.ring(4, 4, 1.4, "s6", "s6"); [c.line(4, 4, 4 + 3.4 * math.cos(a), 4 + 3.4 * math.sin(a), "b4", None, .3) for a in np.arange(5) * math.tau / 5]; c.save("kh_asagao", .1)


def draw(): blocks(); views(); bits(); boards()
