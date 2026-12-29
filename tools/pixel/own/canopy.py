"""아케이드 지붕의 그림. Canopy.gd 가 입힌다. 이름은 모두 ap_ 로 시작한다."""
import math
import numpy as np
from brush import Canvas, HUSH, STEP, mottle
from ramen import T

for names, how in (("glass", (.35, .95, .85)), ("ceil", (.5, .88, .8)), ("iron", (.4, .95, .85))):
    for n in names.split(): HUSH["ap_" + n] = how


def glass():
    """철망 든 흐린 유리. 저녁 하늘이 비치고, 아래 끝에는 먼지와 낙엽이 쌓였다"""
    c = Canvas(192, 64, "v3", 7101); d = c.d; H, W = c.a.shape; haze = mottle(H, W, .02, .03, 7)
    for i, x in enumerate(range(0, 192, 24)):
        for j, y in enumerate(range(0, 64, 32)):
            k = d.choice(["v3"] * 9 + ["v2"] * 3 + ["v4"] * 2 + ["b2"]); q = c.box(x, y, 24, 32); c.a[q] = STEP[k]; c.g[q] = {"v2": 34, "v3": 52, "v4": 60, "b2": 40}[k]
            c.fade(x, y, 24, 32, -1, 0., .75); c.fade(x, y + 23, 24, 9, -1, 0., .9)
            for n in range(0, 24, 4): c.shift(x + n, y, T, 32, -1)
            for n in range(0, 32, 4): c.shift(x, y + n, 24, T, -1)
            for _ in range(d.randint(2, 5)): a = x + d.uniform(2, 21); c.shift(a, y + 2, d.uniform(.4, 1.2), d.uniform(8, 27), -1)      # 빗물 자국
            for _ in range(d.randint(3, 10)):
                a, b = x + d.uniform(2, 20), y + 31 - abs(d.gauss(0, 3)) - 1.5; c.rect(a, b, d.uniform(.7, 2.), d.uniform(.5, 1.2), d.choice(["w1", "w2", "o1", "k2", "r2"]), 0)
            if d.random() < .05: c.line(x + d.uniform(4, 20), y, x + d.uniform(2, 22), y + 32, "v4", 60, T)      # 금
            c.rect(x, y, 1.4, 32, "g1", 0); c.rect(x, y, T, 32, "g3", 0); c.rect(x, y, 24, 1.6, "g1", 0); c.rect(x, y, 24, T, "g3", 0)
    c.a[(haze > .72) & (c.g > 0)] = np.where(c.a[(haze > .72) & (c.g > 0)] == STEP["v3"], STEP["v2"], c.a[(haze > .72) & (c.g > 0)]); c.save("ap_glass", .8)


def ceil():
    """바랜 칠을 한 널 천장. 널마다 색이 조금씩 다르고, 처마 쪽은 비가 새어 얼룩졌다"""
    c = Canvas(192, 100, "w3", 7102); d = c.d
    for i, x in enumerate(range(0, 192, 4)):
        k = d.choice(["w3", "w3", "w4", "w3", "w2"]); c.rect(x, 0, 4, 100, k); c.rect(x, 0, T, 100, "w1"); c.rect(x + T, 0, T, 100, "w4")
        for _ in range(3): c.shift(x + d.uniform(.8, 3), d.uniform(0, 80), T, d.uniform(8, 30), -1)
        if d.random() < .5: c.shift(x, 0, 4, d.uniform(2, 24), -1)      # 처마에서 번진 물 얼룩
        if d.random() < .12: c.shift(x, d.uniform(10, 70), 4, d.uniform(6, 22), 1)
    for y in (31, 65): c.rect(0, y, 192, 3, "w2"); c.rect(0, y, 192, T, "w4"); c.rect(0, y + 3, 192, .8, "w0"); [c.rect(x + 1.7, y + 1.2, .7, .7, "k1") for x in range(0, 192, 4)]
    c.fade(0, 0, 192, 18, -1, .9, 0.); c.save("ap_ceil")


def iron():
    c = Canvas(5, 128, "g2", 7103); c.rect(0, 0, T, 128, "g3"); c.rect(3, 0, 2, 128, "g1"); c.specks(0, 0, 5, 128, 14, -1, 2)      # 결이 긴 쪽으로 흐른다
    for _ in range(9): c.rect(c.d.uniform(0, 3), c.d.uniform(0, 126), .7, c.d.uniform(.6, 2.4), "r1")
    c.save("ap_iron")
    # 처마 끝 띠장식: 둥근 톱니와 뚫린 구멍
    c = Canvas(64, 12, None, 7104); H, W = c.a.shape; yy, xx = np.mgrid[0:H, 0:W] / 3.; u = (xx % 8) - 4
    c.rect(0, 0, 64, 6, "g2"); m = (yy >= 6) & (np.hypot(u, yy - 6) < 3.9); c.a[m] = STEP["g2"]; rim = m & (np.hypot(u, yy - 6) > 3.2); c.a[rim] = STEP["g1"]
    c.rect(0, 0, 64, 1, "g3"); c.rect(0, 0, 64, T, "g4"); c.rect(0, 5.2, 64, .7, "g1"); c.a[np.hypot(u, yy - 6.4) < 1.25] = 255; c.a[(np.abs(((xx + 4) % 8) - 4) + np.abs(yy - 3)) < 1.1] = 255
    for _ in range(14): x = c.d.uniform(0, 62); y = c.d.uniform(1, 5); c.rect(x, y, c.d.uniform(.5, 1.4), .6, "r2")
    c.save("ap_lace")
    # 기둥 머리의 까치발. 왼쪽 위가 기둥과 도리가 만나는 구석
    c = Canvas(34, 34, None, 7105); P = 1.5
    c.rect(0, 0, 34, 1.7, "g2"); c.rect(0, 0, 34, T, "g4"); c.rect(0, 0, 1.7, 34, "g2"); c.rect(0, 0, T, 34, "g4")
    for i in range(400): a = i / 400 * math.pi / 2; c.rect(32.4 - 31 * math.sin(a), 32.4 - 31 * math.cos(a), P, P, "g2"); c.rect(32.4 - 31 * math.sin(a), 32.4 - 31 * math.cos(a), P, T, "g3")
    c.ring(6.6, 6.6, 4.6, "g2", None, None, 1.3); c.ring(6.6, 6.6, 1.6, "g3", None, None, 1.)
    for x, y in ((15, 4.2), (4.2, 15)): c.ring(x, y, 2.3, "g2", None, None, 1.)
    c.save("ap_brace")


def lights():
    # 은방울등: 젖빛 유리갓이 아래로 벌어지고 놋쇠 꼭지에 매달린다
    c = Canvas(13, 16, None, 7106); hh, ww = c.a.shape; yy, xx = np.mgrid[0:hh, 0:ww] / 3.; x = xx - 6.3; u = np.clip((yy - 3) / 11., 0, 1)
    half = 1.6 + 3.5 * np.clip(u * 1.9, 0, 1) ** .6 + 1.1 * np.clip((u - .78) / .22, 0, 1) ** 2; on = (np.abs(x) < half) & (yy > 3) & (yy < 14); q = np.abs(x) / half
    v = 5.6 - q ** 2 * 1.6 - .5 * (np.abs(((x / np.maximum(half, .1) * 3.5) % 1) - .5) > .42) - .8 * (u < .15)
    for i in range(7): c.a[on & (np.clip(np.round(v), 0, 6) == i)] = STEP["s6" if i == 6 else "o5" if i > 3 else "o4" if i > 2 else "o3"]
    c.g[on] = np.clip(205 - q ** 2 * 110, 0, 255)[on]; c.rect(4.4, 1.3, 4, 2, "o2"); c.rect(4.4, 1.3, 4, T, "o4"); c.rect(5.9, 0, 1, 1.4, "o1"); c.save("ap_bell", .3)
    # 형광등을 덮는 법랑 갓(옆)과 한결 누런 등
    c = Canvas(80, 6, "g2", 7107); c.rect(0, 0, 80, T, "g4"); c.rect(0, 4.6, 80, 1.4, "s4"); c.specks(0, 0, 80, 5, 20, -1, 2); [c.rect(x, 4.4, 1.4, 1, "r2") for x in (3, 22, 61, 74)]; c.save("ap_shade")
    c = Canvas(76, 4, "s6", 7108); c.g[:] = 220; c.rect(0, 0, 3, 4, "o4", 120); c.rect(73, 0, 3, 4, "o4", 120); c.rect(0, 0, 1, 4, "k2", 0); c.rect(75, 0, 1, 4, "k2", 0); c.save("ap_tube", .2)


def draw(): glass(); ceil(); iron(); lights()
