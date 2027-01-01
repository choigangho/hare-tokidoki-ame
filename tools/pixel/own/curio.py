"""골동품집 忘潮堂 의 그림. 푸르게 녹슨 동판을 무늬대로 접어 붙인 이층 간판건축이다. 아래층은 물건이 천장까지 쌓인 미로, 위층은 등과 가구를 모아 둔 다락이다.
빛깔은 그을린 나무와 녹청, 등불의 호박색. 물건은 옛집에서 나온 살림(옷장, 화로, 주전자, 가면, 병풍)이 정석이다.
가게 이름은 썰물 뒤 바위틈에 남은 바닷물을 이르는 말에서 따와 지어냈다. 상표와 간판의 글도 모두 지어냈다."""
import math
from functools import partial

import numpy as np
from brush import CLEAR, STEP, Canvas, HUSH
from own.clock import shape
from people import C, S_, V, keys
from ramen import T, plank

for names, how in (("wood", (.4, 1., .95)), ("dark", (.4, .92, .9)), ("copper", (.45, .95, .75)), ("wave", (.45, .95, .75)), ("hemp", (.45, .95, .75)), ("wall", (.5, .95, .8)), ("floor", (.4, 1., .9)), ("ceil", (.5, .9, .9)), ("brass", (.4, .95, .85)), ("tatami", (.4, .95, .8)), ("gold", (.45, .9, .8)), ("sheet", (.5, .95, .8)), ("roof", (.45, 1., .8))):
    HUSH["wd_" + names] = how
S6 = 1 / 6


def surfaces():
    c = Canvas(96, 48, "w3", 2901); plank(c, 0, 0, 96, 48, "w", 3, 12, False); c.save("wd_wood"); c = Canvas(96, 48, "w2", 2902); plank(c, 0, 0, 96, 48, "w", 2, 12, False); c.save("wd_dark")
    def verdigris(c, w, h):
        for _ in range(int(w * h / 240)): c.fade(c.d.uniform(-10, w), c.d.uniform(-10, h), c.d.uniform(14, 40), c.d.uniform(10, 30), c.d.choice([-1, 1]), .5, .1)
        for _ in range(int(w * h / 90)): x, y = c.d.uniform(0, w), c.d.uniform(0, h); c.rect(x, y, T * c.d.choice([1, 2]), c.d.uniform(.6, 4), c.d.choice(["o1", "w3", "t5", "o2"]))
        c.drips(0, 0, w, int(w / 4), 26, 1)
    c = Canvas(96, 72, "t3", 2903); verdigris(c, 96, 72)                                      # 하치카케로 이은 동판
    for y in range(0, 72, 12):
        for x in range(-12 if (y // 12) % 2 else 0, 96, 24): c.edge(x, y, 24, 12, "t4", "t1", T * 1.5); c.shift(x + 1, y + 1, 22, 2, c.d.choice([0, 1, -1]))
    c.save("wd_copper", .7)
    c = Canvas(96, 48, "t3", 2904); verdigris(c, 96, 48)                                      # 청해파 무늬로 두드린 동판
    yy, xx = np.mgrid[0:c.a.shape[0], 0:c.a.shape[1]]; best = np.full(c.a.shape, -1.)
    for j in range(-1, 10):
        for i in range(-1, 10):
            cx, cy = i * 12 + (6 if j % 2 else 0), j * 6 + 6; d = np.hypot(xx / 3 - cx, yy / 3 - cy); m = (d < 6) & (yy / 3 <= cy + .2); best[m] = d[m]
    for a, b, k in ((5.3, 6, "t1"), (4.7, 5.3, "t5"), (3.3, 3.8, "t1"), (1.4, 1.9, "t1")): m = (best >= a) & (best < b); c.a[m] = STEP[k]
    c.save("wd_wave", .6)
    c = Canvas(48, 48, "t3", 2905); verdigris(c, 48, 48)                                      # 삼잎 무늬
    for j in range(5):
        for i in range(5):
            x, y = i * 12, j * 12
            for a, b, p, q in ((0, 0, 12, 12), (12, 0, 0, 12), (0, 0, 12, 0), (0, 0, 0, 12), (6, 0, 6, 12), (0, 6, 12, 6)): c.line(x + a, y + b, x + p, y + q, "t1", None, T * 1.6); c.line(x + a + T * 1.6, y + b, x + p + T * 1.6, y + q, "t5", None, T)
    c.save("wd_hemp", .6)
    c = Canvas(96, 96, "w5", 2906); [c.fade(c.d.uniform(-10, 80), c.d.uniform(0, 80), c.d.uniform(20, 44), c.d.uniform(16, 40), c.d.choice([-1, -1, 1]), .5, .1) for _ in range(20)]; [c.shift(c.d.uniform(0, 94), c.d.uniform(0, 95), c.d.uniform(.6, 2.6), T, c.d.choice([-1, 1])) for _ in range(260)]; c.save("wd_wall")
    c = Canvas(96, 96, "w2", 2907); plank(c, 0, 0, 96, 96, "w", 3, 9, False); [c.fade(c.d.uniform(0, 80), c.d.uniform(0, 80), 20, 12, c.d.choice([-1, 1]), .4, .1) for _ in range(14)]; c.save("wd_floor")
    c = Canvas(64, 64, "w1", 2908); plank(c, 0, 0, 64, 64, "w", 1, 10); c.save("wd_ceil"); c = Canvas(28.8, 57.6, "g5", 2909); [c.rect(0, y, 28.8, T, c.d.choice(["g4", "o4", "g5"])) for y in np.arange(0, 57.6, T * 2)]; c.rect(0, 0, 1.6, 57.6, "b1"); c.rect(27.2, 0, 1.6, 57.6, "b1"); c.save("wd_tatami")
    c = Canvas(16, 16, "k1", 2910); c.specks(0, 0, 16, 16, 24, 1); c.save("wd_iron", .5); c = Canvas(16, 16, "o3", 2911); c.rect(3, 0, 1.4, 16, "o5"); c.rect(10, 0, 2, 16, "o2"); c.save("wd_brass"); c = Canvas(24, 24, "s6", 2912); c.specks(0, 0, 24, 24, 26); c.save("wd_paper", .5)
    c = Canvas(48, 48, "s5", 2913); [c.fade(x, 0, c.d.uniform(3, 7), 48, c.d.choice([-1, -1, 1]), .6, .2) for x in range(0, 48, 5)]; c.save("wd_sheet")
    c = Canvas(48, 32, "k3", 2914)
    for x in range(0, 48, 8):
        for y in range(0, 32, 8): c.rect(x, y, 8, 8, c.d.choice(["k3", "k2", "s0"])); c.rect(x + 5, y, T, 8, "k0"); c.rect(x + 6, y, T, 8, "s3"); c.rect(x, y + 7, 8, 1, "k0")
    c.save("wd_roof"); c = Canvas(24, 24, "r2", 2915); [c.shift(0, y, 24, T, -1) for y in np.arange(0, 24, 1)]; c.save("wd_velvet", .5); c = Canvas(24, 24, "b4", 2916); c.rect(0, 0, 24, 24, "b3"); c.fade(0, 0, 24, 14, 1, 1, .2); [c.line(x, 24, x + 12, 0, "b5", None, T) for x in (-4, 6)]; c.save("wd_mirror", .4)


def fronts():
    c = Canvas(28, 70, None, 2920); c.rect(0, 0, 28, 70, "w2"); [c.rect(3 + i * 11.4, 3 + j * 11.4, 10.6, 10.6, None) for i in range(2) for j in range(4)]; plank(c, 3, 50, 22, 17, "w", 2, 7); c.edge(0, 0, 28, 70, "w4", "k0", T * 2); c.rect(1, 36, 1.4, 5, "o3"); c.save("wd_door")
    c = Canvas(100, 22, "w1", 2921); plank(c, 0, 0, 100, 22, "w", 1, 22, False); c.edge(0, 0, 100, 22, "o3", "o2", T * 4); [c.text(q, 27 + i * 21, 11, 17, "o4", None, "min", bold=1) for i, q in enumerate("忘潮堂")]; c.text("古", 9, 6.6, 6.4, "o3", None, "min"); c.text("道具", 9, 14.6, 5.4, "o3", None, "min"); c.text("諸国", 90, 7, 5, "o3", None, "min"); c.text("時代物", 90, 14.4, 4.4, "o3", None, "min"); c.save("wd_name", .5)
    c = Canvas(18, 40, "s6", 2922); [c.text(q, 9, 7 + i * 9, 8, "k1", None, "min", bold=1) for i, q in enumerate("古物買入")]; c.rect(0, 0, 18, 1, "w4"); c.edge(0, 0, 18, 40, None, "w5", T); c.save("wd_flag", .5)
    c = Canvas(26, 60, "w3", 2923); plank(c, 0, 0, 26, 60, "w", 3, 6); [c.rect(0, y, 26, 1, "w2") for y in (8, 30, 52)]; c.save("wd_shut")
    for n, (bg, fg, words, sub) in enumerate((("b2", "s6", "潮風石鹸", "よく落ちる"), ("r2", "o5", "月見胃散", "食べ過ぎに"), ("o4", "k1", "灯台燐寸", "安全第一"))):       # 법랑 간판
        c = Canvas(14, 30, bg, 2924 + n, scale=6); c.edge(0, 0, 14, 30, fg, fg, S6 * 3); [c.text(q, 7, 5 + i * 5.4, 5, fg, None, "min", bold=1) for i, q in enumerate(words)]; c.text(sub, 7, 26.4, 2.2, fg, None, "min")
        for _ in range(9): x, y, r = c.d.choice([.6, 13.4, c.d.uniform(1, 13)]), c.d.uniform(0, 30), c.d.uniform(.4, 1.3); c.ring(x, y, r, "o1", "o0")
        c.save(f"wd_enamel{n}", .4)


def chests():
    def pull(c, x, y, w=4.): c.rect(x - w / 2, y, w, T, "k0"); c.rect(x - w / 2, y + T, w, T * 2, "k2"); c.rect(x - w / 2, y + T, w, T, "o3")
    for n, (w, h, k, lo, rows, cols) in enumerate(((30, 28, "w", 3, 4, 1), (26, 32, "w", 4, 5, 2), (32, 22, "o", 1, 3, 3), (24, 24, "w", 2, 3, 2), (28, 16, "w", 4, 2, 4))):
        c = Canvas(w, h, f"{k}{lo}", 2930 + n); plank(c, 0, 0, w, h, k, lo, h / rows, False); rh = h / rows
        for r in range(rows):
            q = cols if (r + n) % 2 else max(1, cols - 1)
            for i in range(q): x = i * w / q; c.edge(x + .6, r * rh + .6, w / q - 1.2, rh - 1.2, f"{k}{lo + 1}", "k0", T); pull(c, x + w / q / 2, r * rh + rh / 2 - .5, min(4, w / q * .4)); c.ring(x + w / q / 2, r * rh + rh * .24, .7, "k1", "o3") if n != 4 else None
        for x in (0, w - 2.4):
            for y in (0, h - 2.4, h / 2 - 1.2): c.rect(x, y, 2.4, 2.4, "k1"); c.rect(x + 1, y + 1, T, T, "o3")
        c.edge(0, 0, w, h, None, "k0", T); c.save(f"wd_tansu{n}", .5)
    c = Canvas(26, 15, "o1", 2936); c.specks(0, 0, 26, 15, 40); [c.rect(x, 0, 2.4, 15, "w4") or c.rect(x + .6, 0, T, 15, "w5") for x in (4, 19.6)]; c.rect(0, 5, 26, T * 2, "k0"); c.rect(11, 4, 4, 3, "o4"); c.edge(0, 0, 26, 15, "o2", "k0", T * 2); [c.rect(x, y, 2, 2, "o3") for x in (0, 24) for y in (0, 13)]; c.save("wd_trunk", .4)
    c = Canvas(20, 16, "o4", 2937); plank(c, 0, 0, 20, 16, "w", 5, 8, False); c.text("茶", 10, 7.4, 9, "k1", None, "min", bold=1); c.text("宇内", 4, 13.4, 3, "r2", None, "min"); [c.rect(x, 0, 1, 16, "s3") for x in (0, 19)]; c.save("wd_teabox", .5)
    c = Canvas(24, 14, "o3", 2938)                                                           # 버들고리
    for y in range(0, 14):
        for x in range(0, 24, 2): c.rect(x + (y % 2), y, 1.6, .7, c.d.choice(["o4", "w5", "o3"]))
    c.rect(0, 5, 24, 1, "w3"); c.save("wd_wicker", .5)
    c = Canvas(18, 13, "w3", 2939, scale=6); plank(c, 0, 0, 18, 13, "w", 3, 13, False); c.edge(0, 0, 18, 13, "w5", "k0", S6 * 3); c.rect(2, 2, 8.4, 9, "o2"); [c.rect(2 + i * .7, 2, S6 * 2, 9, "o3") for i in range(12)]; c.ring(13.6, 4.6, 2.3, "o4", "s6"); c.line(13.6, 4.6, 15, 3.4, "r2", None, S6); [c.ring(x, 9.4, .9, "k1", "w1") for x in (12.2, 15)]; c.save("wd_radio", .4)
    c = Canvas(20, 17, "w3", 2940, scale=6); plank(c, 0, 0, 20, 17, "w", 3, 17, False); m = shape(c, [(1.8, 2.4), (3, 1.6), (13, 1.6), (14.2, 2.4), (14.2, 12.6), (13, 13.4), (3, 13.4), (1.8, 12.6)]); c.a[m] = STEP["t1"]; c.fade(2, 2, 12, 6, 1, .6, 0); c.rect(3, 3, 2, 1, "t4"); [c.ring(17, y, 1.2, "k1", "o3") for y in (3.6, 7)]; [c.rect(15.6, 9 + i * .7, 3, S6 * 2, "k1") for i in range(6)]; c.edge(0, 0, 20, 17, "w5", "k0", S6 * 2); c.save("wd_tv", .4)
    c = Canvas(14, 9, "w2", 2941)                                                            # 끈으로 묶은 헌책
    for y in range(0, 9): k = c.d.choice(["b2", "r1", "g2", "w4", "s4", "o2", "v2"]); x = c.d.uniform(0, 1); c.rect(x, y, 13, 1, k); c.rect(x, y, 13, T, f"{k[0]}{int(k[1]) + 1}"); c.rect(x + 11, y, 2, T * 2, "s6")
    c.rect(4, 0, T * 2, 9, "s5"); c.rect(9.4, 0, T * 2, 9, "s5"); c.save("wd_books", .5)
    c = Canvas(16, 12, "k1", 2942, scale=6); c.rect(0, 9, 16, 3, "w3"); m = shape(c, [(2, 9), (2, 5), (5, 5), (5, 2), (12, 2), (14, 3.4), (14, 9), (11.4, 9), (11.4, 5.4), (5, 5.4), (5, 9)]); c.a[:] = np.where(np.arange(c.a.shape[0])[:, None] < 54, CLEAR, c.a); c.a[m] = STEP["k2"]; c.rect(5, 2.4, 7, S6 * 2, "o4"); c.rect(12.4, 6, 1, 3, "s5"); c.ring(3, 6.4, 1.6, "o3", "k1"); c.save("wd_sewing", .4)


def pots():
    for n, (bg, a, b) in enumerate((("s6", "b2", "b3"), ("t4", "t2", "t5"), ("o1", "o2", "k1"), ("r1", "o4", "k1"), ("k2", "o3", "s3"), ("s4", "w4", "s6"))):   # 단지와 꽃병에 감는 그림
        c = Canvas(24, 20, bg, 2950 + n); c.specks(0, 0, 24, 20, 30)
        if n == 0: [c.rect(0, y, 24, T * 2, a) for y in (3, 4.4, 17)]; [c.ring(x, 10.4, 3, a) or c.ring(x, 10.4, 1.4, b, b) or c.line(x - 5, 14, x + 1, 13, a, None, T * 2) for x in (6, 18)]
        elif n == 1: c.fade(0, 0, 24, 9, 1, .9, 0); [c.line(c.d.uniform(0, 24), c.d.uniform(0, 20), c.d.uniform(0, 24), c.d.uniform(0, 20), a, None, T) for _ in range(12)]
        elif n == 2: c.fade(0, 0, 24, 11, -1, 1.2, .2); c.drips(0, 5, 24, 9, 10, -2)
        elif n == 3: [c.ring(x, 9, 2.6, a, a) or c.ring(x, 9, 1.2, "r2", "r3") for x in (4, 12, 20)]; [c.rect(0, y, 24, T, a) for y in (3, 15)]
        elif n == 4: [c.line(x, 18, x + c.d.uniform(-3, 3), 4, a, None, T) for x in range(1, 24, 3)]; c.fade(0, 0, 24, 6, 1, .5, 0)
        else: c.fade(0, 8, 24, 12, -1, .1, .8); [c.rect(x, 6 + (x * 7) % 5, 2, T * 2, a) for x in range(0, 24, 3)]
        c.rect(1.6, 0, T * 2, 20, f"{bg[0]}{min(6, int(bg[1]) + 1)}"); c.save(f"wd_pot{n}", .35)
    c = Canvas(24, 10, "r2", 2957, scale=6)                                                  # 달마에 감는 그림. 얼굴이 한가운데
    c.fade(0, 0, 24, 10, -1, 0, .5); m = shape(c, [(8.4, 3), (10, 1.8), (14, 1.8), (15.6, 3), (15.4, 5.6), (13.6, 6.8), (10.4, 6.8), (8.6, 5.6)]); c.a[m] = STEP["p2"]; [c.ring(x, 3.9, .95, "k1", "s6") for x in (10.6, 13.4)]; c.ring(10.6, 4, .4, "k0", "k0"); [c.line(x, 2.7, x + s * 1.6, 2.3, "k1", None, S6 * 3) for x, s in ((11.2, -1), (12.8, 1))]; c.line(10.8, 5.6, 13.2, 5.6, "k1", None, S6 * 2); [c.line(12 + s * 1.2, 5, 12 + s * 2.6, 6.2, "k1", None, S6 * 2) for s in (-1, 1)]; c.text("福", 12, 8.3, 2.2, "o4", None, "min"); c.save("wd_daruma", .3)
    c = Canvas(11, 15, None, 2958, scale=6)                                                   # 손짓하는 고양이
    m = shape(c, [(2.6, 15), (1.8, 10), (3, 7), (2, 5), (2, 1), (4, 2.4), (6.6, 2.4), (8.6, 1), (8.8, 4), (9, 0.6), (10.4, .4), (10.8, 2), (10, 7), (8.6, 8), (9.2, 11), (8.4, 15)]); c.a[m] = STEP["s6"]; c.fade(6, 3, 5, 12, -1, .1, .5, True); m = m & shape(c, [(1, 0), (4.4, 2.4), (3.6, 4), (1, 4)]); c.a[m] = STEP["k2"]
    c.rect(3.6, 4.4, .9, S6 * 2, "k1"); c.rect(6.4, 4.4, .9, S6 * 2, "k1"); c.rect(5, 5.4, .7, .4, "r3"); c.rect(2.8, 7.2, 5.6, .8, "r2"); c.ring(5.5, 8.2, .7, "o4", "o5"); m = shape(c, [(3.4, 9.6), (7, 9.6), (7, 13.6), (3.4, 13.6)]); c.a[m] = STEP["o4"]; c.text("千", 5.2, 11.6, 3, "k1", None, "min"); c.save("wd_neko", .3)
    for n in range(3):                                                                       # 벽에 거는 가면 셋
        c = Canvas(9, 12, None, 2960 + n, scale=6); k = ("s6", "p2", "o5")[n]; m = shape(c, [(1.4, 1.4), (4.5, .2), (7.6, 1.4), (8.7, 5), (7.6, 9.4), (4.5, 11.8), (1.4, 9.4), (.3, 5)]); c.a[m] = STEP[k]; c.a[m & (np.mgrid[0:c.a.shape[0], 0:c.a.shape[1]][1] > 40)] = STEP[f"{k[0]}{max(0, int(k[1]) - 1)}"]
        if n == 0: [c.rect(x, 2.6, 1.2, .4, "k3") for x in (2.4, 5.4)]; [c.rect(x, 4.6, 1.4, S6 * 2, "k1") for x in (2.2, 5.4)]; c.rect(3.8, 8.2, 1.5, .5, "r3"); c.rect(4.1, 5.4, .7, 1.4, "s4"); m &= shape(c, [(0, 0), (9, 0), (9, 1.8), (4.5, 1.2), (0, 1.8)]); c.a[m] = STEP["k1"]
        elif n == 1: [c.ring(x, 4.6, .9, "k1", "s6") for x in (2.7, 6.3)]; c.ring(5.8, 8.6, .9, "r2", "k1"); [c.line(x, 3, x + s, 2.4, "k1", None, S6 * 3) for x, s in ((3.4, -1.6), (5.6, 1.6))]; c.rect(3.9, 5.4, 1.2, 1.4, "p1"); c.rect(1, .8, 7, 1.3, "s6"); [c.rect(1.6 + i * 1.6, 1.2, .6, .5, "b3") for i in range(4)]
        else: [c.ring(x, 4.4, .8, "o3", "k1") for x in (2.7, 6.3)]; [c.line(x, 3.4, x + s, 2, "k1", None, S6 * 4) for x, s in ((3.8, -2), (5.2, 2))]; m = shape(c, [(1.8, 7.6), (7.2, 7.6), (6, 9.8), (3, 9.8)]); c.a[m] = STEP["r1"]; [c.rect(x, 7.6, .5, 1, "s6") for x in (2.4, 6)]; [c.rect(x, -.0, 1, 2, "w5") for x in (1.4, 6.6)]
        c.save(f"wd_mask{n}", .3)
    for n in range(3):                                                                       # 받침에 세운 접시
        c = Canvas(12, 12, None, 2964 + n, scale=6); c.ring(6, 6, 5.8, ("b2", "r2", "t2")[n], "s6"); c.ring(6, 6, 4.4, ("b3", "o4", "t3")[n])
        [c.ring(6 + math.cos(a) * 5, 6 + math.sin(a) * 5, .5, ("b2", "r2", "t2")[n], ("b3", "o4", "t4")[n]) for a in np.arange(0, 6.2, .52)]; c.line(4, 8.6, 7.4, 3.8, ("b2", "w3", "t1")[n], None, S6 * 3); [c.ring(x, y, .9, ("b3", "r3", "t3")[n], ("b2", "p2", "t4")[n]) for x, y in ((5, 5), (7.4, 4.4), (6.8, 7))]; c.save(f"wd_dish{n}", .3)
    for n, (w, h) in enumerate(((22, 16), (14, 20), (18, 14))):                                 # 액자
        c = Canvas(w, h, "o2", 2968 + n, scale=6); c.edge(0, 0, w, h, "o4", "o0", S6 * 4); c.rect(1.6, 1.6, w - 3.2, h - 3.2, "o5" if n else "b4"); c.fade(1.6, 1.6, w - 3.2, h - 3.2, -1, 0, .7)
        if n == 0: m = shape(c, [(2, 12), (7, 6), (10, 9), (14, 4.6), (20, 12), (20, 14), (2, 14)]); c.a[m] = STEP["b2"]; c.rect(1.6, 11.6, 18.8, 2.8, "t3"); [c.rect(c.d.uniform(2, 18), c.d.uniform(11.6, 14), 1.4, S6, "t5") for _ in range(12)]
        elif n == 1: c.ring(7, 7.6, 2.4, "p2", "p2"); m = shape(c, [(3, 18), (4, 12), (7, 10.4), (10, 12), (11, 18)]); c.a[m] = STEP["b2"]; m = shape(c, [(4.4, 8), (4.6, 5), (7, 4), (9.4, 5), (9.6, 8), (8.6, 6.4), (5.4, 6.4)]); c.a[m] = STEP["k1"]
        else: [c.line(9, 12, 9 + math.cos(a) * 5, 12 - math.sin(a) * 6, "g2", None, S6 * 2) for a in (.6, 1.2, 1.7, 2.3)]; [c.ring(9 + math.cos(a) * 5, 11.4 - math.sin(a) * 6, 1.3, "r3", "p2") for a in (.6, 1.2, 1.7, 2.3)]
        c.save(f"wd_frame{n}", .3)


def attic():
    for n in range(6):                                                                       # 금박 병풍 여섯 폭. 소나무와 물결이 이어진다
        c = Canvas(18, 52, "o4", 2975); W = 108; off = n * 18
        for y in range(0, 52, 9):
            for x in range(0, 18, 9): c.rect(x, y, 9, 9, c.d.choice(["o4", "o4", "o5", "o3"])); c.edge(x, y, 9, 9, "o5", None, T)
        c.d.seed(77)
        for q in range(26):
            x, y, r = c.d.uniform(0, 70), c.d.uniform(2, 24), c.d.uniform(4, 9); m = shape(c, [(x - r - off, y), (x - r * .5 - off, y - r * .4), (x + r * .5 - off, y - r * .4), (x + r - off, y), (x - off, y + r * .22)]); c.a[m] = STEP[c.d.choice(["g2", "t2", "g3"])]
        for q in range(40): t = q / 39; c.rect(20 + 26 * t + 5 * math.sin(t * 5) - off, 50 - 40 * t, 3.6 - 2 * t, 2, "w2")
        for y in range(38, 52, 2):
            for q in range(0, 330): x = q / 3; c.rect(x - off, y + math.sin(x * .32 + y) * 1.2, T, T * 1.6, "b2" if y % 4 else "b3")
        c.rect(0, 0, 18, 1.4, "k1"); c.rect(0, 50.6, 18, 1.4, "k1"); c.rect(0, 0, 1, 52, "k1"); c.rect(17, 0, 1, 52, "k1"); c.save(f"wd_gold{n}")
    c = Canvas(20, 48, "o3", 2982); c.rect(2, 8, 16, 32, "s6"); c.text("潮", 10, 16, 11, "k1", None, "min"); c.text("音", 10, 28, 11, "k1", None, "min"); c.rect(12, 35, 3, 3, "r2"); c.rect(0, 0, 20, 1.4, "w2"); c.rect(0, 46, 20, 2, "w2"); c.save("wd_scroll", .5)
    # 등갓: 우윳빛 유리, 초록 법랑, 종이 행등, 초롱, 뱃등, 구슬 유리
    for n, (k, lo, g) in enumerate((("s", 6, 190), ("t", 2, 0), ("o", 5, 200), ("p", 2, 160), ("o", 4, 210), ("t", 4, 150), ("r", 3, 120))):
        c = Canvas(24, 12, f"{k}{lo}", 2985 + n); c.g[:] = g
        if n == 2: [c.rect(x, 0, .8, 12, "w2", 0) for x in range(0, 24, 6)]; c.rect(0, 5.6, 24, T, "w2", 0)
        if n == 3: [c.rect(0, y, 24, T, "r2", 60) for y in range(0, 12)]
        if n == 5: [c.rect(x, 0, 1, 12, "t3", 90) for x in range(0, 24, 3)]
        if n == 6: [c.rect(x, 0, 1.4, 12, "o4", 150) for x in range(0, 24, 4)]
        c.fade(0, 0, 24, 4, -1, .7, 0); c.save(f"wd_shade{n}", .2)
    c = Canvas(12, 12, "o5", 2993); c.g[:] = 240; c.save("wd_bulb", .1)
    for n in range(4):                                                                       # 환등기의 유리판 그림
        c = Canvas(44, 33, "o5", 2995); c.g[:] = 175; c.fade(0, 0, 44, 33, -1, .2, .5)
        def fill(pts, k): m = shape(c, pts); c.a[m] = STEP[k]
        if n == 0: fill([(0, 20), (12, 9), (22, 17), (33, 6), (44, 18), (44, 33), (0, 33)], "b3"); fill([(0, 33), (0, 24), (18, 21), (44, 26), (44, 33)], "t2"); c.ring(34, 7 - 3, 2.6, "p2", "p2"); [fill([(x, 29), (x + 3, 25), (x + 6, 29)], "k2") or c.rect(x + .8, 29, 4.4, 3, "w4") for x in (6, 13, 26, 33)]
        elif n == 1: fill([(0, 22), (44, 22), (44, 33), (0, 33)], "b2"); fill([(10, 24), (34, 24), (30, 29), (13, 29)], "w2"); fill([(21, 5), (22, 5), (22, 24), (21, 24)], "w2"); fill([(22.6, 6), (33, 21), (22.6, 21)], "s6"); fill([(20.4, 8), (20.4, 21), (13, 21)], "s5"); [c.rect(c.d.uniform(0, 40), c.d.uniform(23, 33), 3, T, "b4", 175) for _ in range(20)]
        elif n == 2: [fill([(x, 33), (x + 1, 14), (x + 4, 12), (x + 7, 14), (x + 8, 33)], k) or c.ring(x + 4, 9.4, 2.6, "p2", "p2") or fill([(x + 1, 9), (x + 2, 6), (x + 6, 6), (x + 7, 9), (x + 4, 7.6)], "k1") for x, k in ((5, "b2"), (17, "r2"), (30, "g2"))]
        else: c.rect(0, 24, 44, 9, "w3"); fill([(8, 12), (36, 12), (36, 26), (8, 26)], "t2"); [c.rect(10 + i * 5, 14, 4, 5, "o4") for i in range(5)]; c.rect(8, 11, 28, 1.4, "k2"); [c.ring(x, 27, 2, "k1", "s3") for x in (14, 30)]; c.rect(0, 29, 44, T * 2, "s5"); c.line(22, 11, 26, 5, "k1", None, T); c.rect(0, 4.6, 44, T, "k1")
        c.edge(0, 0, 44, 33, "k2", "k2", T * 4); c.g[c.box(0, 0, 44, 1.4)] = 20; c.save(f"wd_slide{n}", .15)
    c = Canvas(18, 24, None, 2999, scale=6)                                                  # 차를 나르는 인형
    m = shape(c, [(6, 9.4), (12, 9.4), (14.6, 22), (3.4, 22)]); c.a[m] = STEP["r2"]; m = shape(c, [(8, 9.4), (10, 9.4), (9.6, 22), (8.4, 22)]); c.a[m] = STEP["o4"]; [c.ring(x, y, .7, "o4", "o5") for x, y in ((6, 15), (12, 17), (5.4, 19.4), (12.6, 13))]; c.ring(9, 5.6, 3.4, "s6", "s6"); m = shape(c, [(5.4, 5), (5.6, 2), (9, .8), (12.4, 2), (12.6, 5), (11, 3.4), (7, 3.4)]); c.a[m] = STEP["k1"]; [c.rect(x, 5.4, .9, S6 * 2, "k1") for x in (7.2, 9.9)]; c.rect(8.6, 7.4, .8, .4, "r3"); c.rect(3.2, 12.4, 11.6, .8, "k1"); c.rect(3.4, 22, 11.2, 1.8, "w2"); c.save("wd_doll", .3)


# ---- 사람
WD = dict(rag="b8a888", bowl_="8a4030", fan_="d8c8a0", box_="7a5030")
def polish(t):
    """칠그릇을 무릎 위에서 돌려 가며 닦고, 들어서 비추어 본다"""
    e = keys(t, (.62, 0), (.72, 1), (.86, 1), (.96, 0)); s = S_(t, 8) * (1 - e); c_ = math.cos(2 * math.pi * 8 * t) * (1 - e)
    def bowl_(f, ends, face): h = ends[0][0] + V(.05, .02, .03); f.stack(h, h + V(0, .055, 0), [(0, .03, .03), (.4, .055, .055), (1, .068, .068)], "bowl_", 0, 0, push=.02); g = ends[1][0]; f.limb(g + V(-.03, .0, .02), g + V(.02, -.02, .02), .026, .022, "rag", .7, 2)
    return dict(sit=1, hip=(0, .16, -.06), feet=((-.20, .06, .16), (.20, .06, .16)), lean=.18 - .08 * e, nod=.42 - .30 * e, look=-.10 * e, hands=((-.10, .44 + .26 * e, .30), (.05 + .03 * s - .02 * e, .48 + .02 * c_ + .14 * e, .32)), hold=[bowl_], blink=.40 < t < .43)
def rummage(t):
    """쪼그려 앉아 상자를 뒤지다가 하나를 집어 들고 들여다본다"""
    r = keys(t, (.46, 0), (.56, 1), (.84, 1), (.94, 0)); s = S_(t, 7) * (1 - r)
    def thing(f, ends, face):
        if r > .1: h = (ends[0][0] + ends[1][0]) / 2; f.stack(h + V(0, -.03, .02), h + V(0, .05, .02), [(0, .02, .02), (.5, .034, .034), (1, .016, .016)], "box_", 0, 0, push=.04)
    return dict(hip=(0, .34, -.12), feet=((-.13, .075, .08), (.13, .075, .04)), lean=.46 - .16 * r, nod=.36 - .02 * r, look=.14 * s, hands=((-.12 + .06 * r, .36 + .24 * r + .04 * s, .44 - .06 * r), (.12 - .06 * r, .34 + .26 * r - .04 * s, .42 - .04 * r)), hold=[thing], blink=.70 < t < .73)
def gaze(t):
    """뒷짐을 지고 등불들을 하나씩 올려다본다"""
    a = keys(t, (0, 0), (.20, 0), (.34, 1), (.52, 1), (.68, -1), (.86, -1), (1., 0)); return dict(hip=(.012 * a, .918, 0), lean=-.02, nod=-.22 + .06 * S_(t, 2), look=.55 * a, hands=((-.10, .90, -.14), (.10, .92, -.15)), feet=((-.10, .075, .0), (.11, .075, .04)), blink=.26 < t < .29 or .60 < t < .63)


def watch(t, lean=.04, o=0.):
    """의자에 앉아 광목의 그림을 올려다본다. 그림이 바뀌면 고개를 기울이고, 옆 사람에게 한마디 한다"""
    t = (t + o) % 1; n = keys(t, (0, 0), (.10, 0), (.18, 1), (.40, 1), (.50, 0)); k = keys(t, (0, 0), (.60, 0), (.68, 1), (.84, 1), (.92, 0))
    return dict(sit=1, hip=(0, .50, -.05), feet=((-.11, .075, .30), (.13, .075, .22)), lean=lean + .06 * n, nod=-.10 + .05 * n + .10 * k, tilt=.10 * n, look=(.6 if o else -.6) * k, hands=((-.13, .60, .24), (.13 - .04 * n, .61, .25)), mouth=1 if k > .5 and int(t * 48) % 3 else 0, blink=.30 < t < .33 or .72 < t < .74, pole=(.6, -.8, -.2))
CAST = {
    "watcher": dict(colors=C("d29a78", "9a948e", "5a5a4c", "3a3a42", "2a2624", over="4a3e34", **WD), top="knit", low="pants", over="jacket", hair="side", old=1, seed=204),
    "grandkid": dict(colors=C("e8b898", "2a2022", "4f7484", "34405a", "4a3a34", **WD), top="knit", low="pants", hair="bob", fem=True, tall=.90, fat=.92, seed=205),
    "curioman": dict(colors=C("cda27e", "c8c2b8", "3e4a54", "34343c", "2a2624", over="5a4a3a", **WD), top="knit", low="pants", over="jacket", hair="short", old=1, glasses="7a6a50", beard=1, seed=201),
    "rummager": dict(colors=C("d8a886", "2c2220", "6a7a6a", "4a4650", "332a26", over="a8906a", **WD), top="shirt", low="pants", over="apron", hair="short", sleeve="roll", seed=202),
    "lampgirl": dict(colors=C("e0b090", "3a2a24", "5f7886", "3c3e4a", "2e2826", over="46505a", scarf="b08a50", **WD), top="knit", low="pants", over="coat", hair="bob", fem=True, scarf=1, tall=.97, seed=203),
}
CLIPS = {"watcher_watch": ("watcher", watch, 48, 6, 16), "grandkid_watch": ("grandkid", partial(watch, lean=.10, o=.5), 48, 6, 16), "curioman_polish": ("curioman", polish, 80, 9, 16), "rummager_dig": ("rummager", rummage, 72, 8, 16), "lampgirl_gaze": ("lampgirl", gaze, 72, 8, 16)}


def draw(): surfaces(); fronts(); chests(); pots(); attic()
