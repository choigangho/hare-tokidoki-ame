"""원본 거리를 따른 아케이드 지붕의 그림. RoofTown.gd 가 입힌다. 이름은 모두 mo_ 로 시작한다."""
import numpy as np
from brush import Canvas, HUSH, STEP, mottle
from ramen import T

for names, how in (("mo_white", (.3, .8, 1.)), ("mo_glass", (.3, .7, 1.)), ("mo_ceil", (.35, .6, .95)), ("mo_side", (.3, .7, .95)), ("mo_green", (.4, .8, .95)), ("mo_leaf", (.4, .85, 1.))):
    for n in names.split(): HUSH[n] = how


def sheets():
    c = Canvas(118, 44, "s5", 7402); H, W = c.a.shape; d = c.d      # 철망 든 흐린 유리. 네모 칸마다 때가 조금씩 다르다
    haze = mottle(H, W, .03, .04, 5)
    for i in range(6):
        for j in range(2):
            x, y = i * 19.67, j * 22; k, g = d.choice([("s6", 150), ("s6", 168), ("s6", 138), ("b5", 140), ("s5", 146)]); c.rect(x, y, 19.67, 22, k, g)
            for n in np.arange(0, 19.6, 1.6): c.rect(x + n, y, T, 22, "s4", g - 22)
            for n in np.arange(0, 22, 1.6): c.rect(x, y + n, 19.67, T, "s4", g - 22)
            c.fade(x, y + 15, 19.67, 7, -1, 0., .7)
            for _ in range(d.randint(2, 6)): c.rect(x + d.uniform(1, 17), y + 21 - abs(d.gauss(0, 2)), d.uniform(.6, 2.2), d.uniform(.4, 1.), d.choice(["w3", "o1", "s2", "t3"]), 12)
    c.save("mo_glass", .7)
    c = Canvas(118, 80, "s5", 7403); d = c.d      # 옅은 회갈색 골판 천장. 판 이음과 못, 이음에서 번진 옅은 물때
    for y in np.arange(0, 80, 2.4): c.rect(0, y, 118, .9, "s6"); c.rect(0, y + 1.7, 118, T, "s4")
    for x in (0, 29.5, 59, 88.5):
        c.rect(x, 0, .7, 80, "s2"); c.rect(x + .7, 0, T, 80, "s6"); [c.rect(x + 1.8, y, .6, .6, "s2") for y in np.arange(3, 80, 7.2)]
        for _ in range(3): c.shift(x + d.uniform(-3, 4), d.uniform(0, 26), d.uniform(.8, 3), d.uniform(10, 34), -1)
    c.fade(0, 0, 118, 6, -1, .6, 0.); [c.light(0, y, 118, 1, int(30 + 62 * np.exp(-((y - 39) / 11.) ** 2))) for y in range(80)]; c.save("mo_ceil", .5)
    c = Canvas(59, 46, "s5", 7404); d = c.d      # 처마 바깥의 뿌연 골판과 짙은 살
    c.g[:] = 70
    for x in np.arange(0, 59, 1.5): c.rect(x, 0, .6, 46, "s6", 84)
    for _ in range(12): c.shift(d.uniform(0, 57), 0, d.uniform(.8, 3), d.uniform(14, 44), -1)
    c.fade(0, 30, 59, 16, -1, 0., .9); c.save("mo_side", .5)


def metals():
    c = Canvas(6, 128, "s6", 7405); c.rect(0, 0, T, 128, "s6"); c.rect(4.6, 0, 1.4, 128, "s5"); c.specks(0, 0, 6, 128, 9, -1, 2); c.save("mo_white", .3)      # 흰 칠을 한 쇠
    for name, k, n in (("mo_green", "t2", 30), ("mo_leaf", "g4", 16)):      # 기둥의 짙은 풀색, 아치의 연두
        c = Canvas(8, 128, k, 7407 + n); hi, lo = f"{k[0]}{int(k[1]) + 1}", f"{k[0]}{int(k[1]) - 1}"; c.rect(1.2, 0, 1.3, 128, hi); c.rect(6, 0, 2, 128, lo); c.specks(0, 0, 8, 128, n, -1, 2)
        for _ in range(6): x, y = c.d.uniform(0, 7), c.d.uniform(0, 126); c.rect(x, y, .8, c.d.uniform(.6, 2.6), "r1"); c.rect(x, y, T, .6, hi)
        c.g[:] = 40 if name == "mo_leaf" else 0; c.save(name)
    c = Canvas(64, 12, "s3", 7440); c.rect(0, 0, 64, 1.4, "s5"); c.rect(0, 0, 64, T, "s6"); c.rect(0, 9.6, 64, 2.4, "g2"); c.rect(0, 9.6, 64, T, "g4"); c.drips(0, 1.4, 64, 22, 7); [c.rect(x, 4, .8, .8, "s1") for x in range(4, 64, 8)]; c.save("mo_beam", .5)      # 처마 도리
    c = Canvas(8, 32, "s3", 7441); c.rect(1, 0, 1.4, 32, "s4"); c.rect(6, 0, 2, 32, "s2"); c.rect(0, 0, 8, 1, "s5"); c.specks(0, 0, 8, 32, 14); c.fade(0, 22, 8, 10, -1, 0., 1.); c.save("mo_foot")
    c = Canvas(10, 14, "s4", 7442); c.edge(0, 0, 10, 14, "s6", "s1", .5); c.rect(4, 6, 2, 2.4, "s2"); c.drips(0, 12, 10, 4, 3); c.save("mo_box")


def lights():
    c = Canvas(76, 4, "s6", 7444); c.g[:] = 215; c.rect(0, 0, 2.6, 4, "o5", 150); c.rect(73.4, 0, 2.6, 4, "o5", 150); c.save("mo_tube", .2)


def signs():
    w, h = 268, 66; c = Canvas(w, h, None, 7461)      # 원본의 낮고 넓은 흰 골판 박공
    for x in range(w):
        t = abs(x - 134) / 134; top = 1 + 15 * t; c.rect(x, top, 1, h - top - (0 if 8 < x < w - 8 else (8 - min(x, w - 1 - x)) * 1.6), "s6" if x % 5 < 3 else "s5"); c.rect(x, top, 1, 1.8, "s3"); c.rect(x, top, 1, T, "s6")
        if x % 5 == 4: c.rect(x, top + 1.8, T, h, "s4")
    for x in range(9, w - 9): c.rect(x, h - 9, 1, 9, "g3"); c.rect(x, h - 9, 1, .7, "g4"); c.rect(x, h - 1.2, 1, 1.2, "g1")
    c.drips(6, 17, w - 12, 46, 26); c.text("汐見本通り", 134, 36, 32, "k2", None, "go", bold=3, gap=4); c.ring(69, 18.2, 2.4, "r3", "r3"); c.ring(199, 18.2, 2.4, "b3", "b3")
    a = c.a; a[a.shape[0] - 1:] = 255; c.save("mo_gable", .5)
    c = Canvas(18, 18, None, 7462); H, W = c.a.shape; yy, xx = np.mgrid[0:H, 0:W] / 3.; r = np.hypot(xx - 8.8, yy - 8.8)      # 기둥의 둥근 거리 표지
    c.a[r < 8.6] = STEP["s5"]; c.a[r < 7.9] = STEP["k1"]; c.text("汐見", 9, 5.6, 5.2, "s6", None, "go"); c.text("本通り", 9, 11.4, 4.4, "s6", None, "go"); c.save("mo_disc", .3)


def draw(): sheets(); metals(); lights(); signs()
