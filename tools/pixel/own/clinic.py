"""네거리 모퉁이의 오래된 의원 みなせ医院(QuietClinic.gd)의 그림과 사람들. 옛 동네 의원에서 본 것(겹쳐 댄 널벽과 네모지붕, 세로로 긴 오르내리창, 접수와 약을 주고받는 작은 창)을 바탕으로 했다.
상호와 글은 지어낸 것이다. 붉은 십자 표지는 쓰지 않는다. draw() 하나로 모두 다시 그려진다."""
import math
import numpy as np
from people import C, V, S_, keys
from brush import CLEAR, Canvas, STEP, mottle
from own.dagashi import shape
from own.family import poly, S, perm_

T = 1 / 6


def stains(c, x, y, w, h, much=1.):      # 처마 밑과 밑동에만 앉는 때
    c.fade(x, y, w, h * .10, -1, .5 * much, 0); c.fade(x, y + h * .86, w, h * .14, -1, 0, .55 * much)


def outside():
    c = Canvas(120, 90, "t4", 600, scale=S); d = c.d      # 연한 초록으로 칠한 겹널. 널마다 위는 빛, 밑은 그늘 한 줄. 면은 쉰다
    for j in range(24):
        y = j * 3.75; c.rect(0, y, 120, T, "t5"); c.rect(0, y + 3.75 - T * 2, 120, T, "t3"); c.rect(0, y + 3.75 - T, 120, T, "t2")
        x = d.uniform(8, 50)
        while x < 118: c.rect(x, y + T, T, 3.75 - T * 2, "t3"); c.rect(x - .5, y + 1.6, .34, .34, "t2"); c.rect(x + .5, y + 1.6, .34, .34, "t2"); x += d.uniform(44, 80)
    for _ in range(7): x, y = d.uniform(2, 112), d.randrange(24) * 3.75; c.rect(x, y + 2.6, d.uniform(1, 3.4), .7, "w5"); c.rect(x, y + 2.5, d.uniform(1, 2), T, "t5")      # 칠이 일어난 자리 몇
    c.save("mn_clap", .22)
    c = Canvas(48, 48, "s6", 601, scale=S); [c.shift(c.d.uniform(0, 40), c.d.uniform(0, 47), c.d.uniform(4, 14), T, -1) for _ in range(14)]; c.save("mn_trim", .2)      # 흰 칠한 나무
    c = Canvas(48, 48, "t1", 602, scale=S); [c.shift(c.d.uniform(0, 40), c.d.uniform(0, 47), c.d.uniform(4, 14), T, 1) for _ in range(16)]; c.save("mn_green", .3)      # 짙은 초록 칠
    for n, word in enumerate(("みなせ", "医院")):      # 젖빛 유리를 끼운 여닫이문 두 짝. 상호는 유리에
        c = Canvas(23.5, 65, "t2", 603 + n, scale=S); c.edge(0, 0, 23.5, 65, "t3", "k1", .5); x0, w = 3.4, 16.7
        c.rect(x0, 4, w, 36, "o5", 128); [c.shift(x0, 4 + j * 1.2, w, T, 1 if j % 2 else -1) for j in range(30)]; c.fade(x0, 30, w, 10, -1, 0, .7); c.edge(x0, 4, w, 36, "t0", "t4", .5)
        c.text(word, 11.75, 21, 9.2 if n else 8., "k1", None, "min", down=True, bold=1)
        c.rect(x0, 45, w, 15.6, "t1"); c.edge(x0, 45, w, 15.6, "k1", "t3", .5); c.edge(x0 + 1.6, 46.6, w - 3.2, 12.4, "t3", "k1", .4)
        hx = 1. if n else 20.8; c.rect(hx, 34, 1.8, 9.4, "o4"); c.edge(hx, 34, 1.8, 9.4, "o5", "o2", .3); c.rect(0, 62.4, 23.5, 2.6, "o2"); c.edge(0, 62.4, 23.5, 2.6, "o4", "o1", .3)
        c.save(f"mn_door{n}", .4)
    c = Canvas(47, 11, "o5", 606, scale=S); c.g[:] = 135; [c.shift(0, j * 1.2, 47, T, 1 if j % 2 else -1) for j in range(9)]; c.text("みなせ医院", 23.5, 5.6, 6.6, "k1", None, "min", bold=1); c.edge(0, 0, 47, 11, "t1", "t3", .6); c.save("mn_transom", .3)
    c = Canvas(12, 52, "w5", 607, scale=S); d = c.d      # 세로 나무 간판
    for i in range(12): c.rect(d.uniform(0, 12), 0, T, 52, d.choice(["w4", "w6", "w4"]))
    c.edge(0, 0, 12, 52, "w6", "w2", .6); c.text("みなせ医院", 7.4, 28, 7.2, "k1", None, "min", down=True, bold=1); c.text("内科小児科", 2.4, 18, 2.4, "k2", None, "min", down=True); c.rect(5.7, .9, .6, .6, "k1"); c.fade(0, 0, 12, 8, -1, .5, 0); c.g[:] = 18; c.save("mn_plate", .5)
    c = Canvas(20, 25, "s6", 608, scale=S)      # 법랑 진료 시간표
    c.edge(0, 0, 20, 25, "b3", "b2", .7); c.rect(1, 1, 18, 4.6, "b2"); c.text("診療時間", 10, 3.4, 3.4, "s6")
    for i, (a, b) in enumerate((("午前", "9:00－12:00"), ("午後", "3:00－7:00"))): c.text(a, 3.9, 8.4 + i * 3.8, 2.3, "k1"); c.text(b, 12.9, 8.4 + i * 3.8, 1.9, "k1")
    c.rect(2, 14.8, 16, T, "s4"); c.text("休診", 4.4, 17.2, 2.4, "r3"); c.text("木曜午後 日祝", 12.8, 17.2, 1.9, "k1"); c.text("往診いたします", 10, 21.6, 2.1, "b2"); [c.rect(x, y, .7, .7, "o1") for x, y in ((.9, .9), (18.4, .9), (.9, 23.4), (18.4, 23.4))]; c.drips(1, 23.6, 1.4, 1, 5); c.g[:] = 16; c.save("mn_hours", .2)
    c = Canvas(15, 15, None, 609, scale=S); c.ring(7.5, 7.5, 7.2, "s5", "s6", 215); c.text("医", 7.5, 7.7, 7.6, "t1", 90, "min", bold=1); c.save("mn_globe", .1)      # 문 위의 둥근 유리등
    # 문 앞마당 한 장(세로 1.75 m, 가로 5.7 m). 시멘트에 납작돌을 박았다
    c = Canvas(182, 56, "s3", 610, scale=S); d = c.d; H, W = c.a.shape; big = mottle(H, W, .010, .014, 4); fine = mottle(H, W, .5, .5, 5); c.a[(big > .60) & (fine > .5)] = STEP["s4"]; c.a[(big < .36) & (fine < .42)] = STEP["s2"]
    R = np.random.default_rng(7); at = [(80, 38), (94, 37), (107, 38), (120, 36), (132, 39), (145, 37), (158, 41), (171, 39), (100, 46), (127, 47), (151, 48), (66, 37), (54, 33)]
    y, x = np.mgrid[0:H, 0:W] / S
    for k, (cx, cy) in enumerate(at):      # 큰 납작돌. 문에서 서쪽 길로 이어진다
        a = np.arctan2(y - cy, x - cx); r = np.hypot((x - cx) / 6.4, (y - cy) / 5.0) * (1 + .10 * np.sin(a * 3 + k) + .07 * np.sin(a * 5 + k * 2)); on = r < 1; c.a[(r < 1.07) & ~on] = STEP["k3"]; c.a[on] = STEP[("s4", "w5", "s4", "s5")[k % 4]]; c.a[on & (r > .93) & (y < cy)] = STEP["s5"]; c.a[on & (r > .93) & (y >= cy)] = STEP["s2"]; c.a[on & (fine > .66)] = STEP["s4"]
    c.a[(np.abs(x - 91) < .16) | (np.abs(x - 136) < .16)] = STEP["k3"]; c.save("mn_court", .5)

    c = Canvas(32, 36, "b0", 611, scale=S); c.fade(0, 0, 32, 20, -1, .7, 0)      # 불 꺼진 방의 창: 어둑한 유리와 양쪽에 묶은 커튼
    for s in (0, 1):
        for j in range(36 * 6):
            y = j / 6; w = 8.5 - 3.6 * math.exp(-((y - 23) / 7) ** 2); c.rect(32 - w if s else 0, y, w, T, "s4")
        for i in range(4): c.shift(26 + i * 1.6 if s else 1 + i * 1.6, 0, .5, 36, -1)
    c.save("mn_night", .2)
    c = Canvas(8, 8, "g4", 613, scale=S); c.fade(0, 0, 8, 8, 1, 0, .4); c.save("mn_lime", .3)      # 푸른 레몬
    c = Canvas(23, 27.5, None, 612, scale=S)      # 장대에 널어 말리는 흰 가운
    m = shape(c, [(0, 2.5), (6, .6), (9, .2), (11.5, 1.4), (14, .2), (17, .6), (23, 2.5), (23, 7.5), (18.4, 6.6), (18.8, 27), (4.2, 27.4), (4.6, 6.6), (0, 7.5)]); c.a[m] = STEP["s6"]
    c.rect(11.4, 1.6, T * 1.5, 25.4, "s4"); [c.rect(12.6, 6 + i * 4.6, .7, .7, "s3") for i in range(4)]; c.rect(6.4, 16.4, 3.6, T, "s4"); c.rect(6.4, 16.4, T, 3.6, "s4"); c.rect(10, 16.4, T, 3.6, "s4"); c.rect(6.4, 20, 3.8, T, "s4"); c.rect(17, 8, .7, 18, "s5"); c.rect(5.4, 9, .7, 17, "s5"); c.save("mn_coat", .3)


def doctor():      # 책상에 몸을 숙이고 진료 기록을 쓰는 의사의 옆모습. 목에 청진기를 걸었다
    from PIL import Image, ImageDraw
    k = 24; im = Image.new("L", (31 * k, 58 * k)); q = ImageDraw.Draw(im)
    P = lambda *ps: q.polygon([(x * k, y * k) for x, y in ps], 255)
    O = lambda x, y, a, b: q.ellipse([(x - a) * k, (y - b) * k, (x + a) * k, (y + b) * k], 255)
    def L(w, *ps):
        q.line([(x * k, y * k) for x, y in ps], 255, round(w * k), "curve"); [O(x, y, w / 2, w / 2) for x, y in ps]
    O(16.6, 21.2, 3.0, 3.5); O(15.6, 19.9, 3.1, 2.9); P((19.2, 20.6), (20.5, 22.4), (19.4, 22.7), (19.2, 24.2), (17, 24.6)); L(2.5, (14.4, 23), (12.4, 27))      # 숙인 머리와 코, 목
    P((13.6, 25.4), (10.2, 25.8), (7.0, 29.4), (5.2, 35), (5.0, 41.6), (5.6, 44), (13.2, 44), (14.2, 38), (15.2, 31), (15, 27))      # 굽은 등
    P((5.0, 41), (3.9, 50.5), (8.2, 51), (10, 43))      # 의자 뒤로 늘어진 가운 자락
    L(4.2, (8.4, 42.6), (18.4, 42.4)); L(3.1, (18.6, 42.6), (18, 55)); L(2.0, (17.6, 56), (21, 56.4))
    L(2.6, (12.6, 28.4), (15.8, 34.6)); L(2.0, (15.8, 34.6), (22, 34.2)); L(.5, (22, 34.6), (23.4, 31.2))      # 팔과 펜
    L(.6, (15.0, 26.0), (17.0, 29.6), (16.8, 33)); O(16.7, 33.4, .9, .9)      # 청진기
    q.rectangle([18.6 * k, 35.6 * k, 31 * k, 37 * k], 255); q.rectangle([29 * k, 37 * k, 30.4 * k, 57 * k], 255); L(1.3, (9, 44), (9, 57)); L(1., (5.6, 57), (12.4, 57))
    L(.7, (27.4, 35.6), (28.6, 30), (25.6, 26.4)); P((23.4, 28.6), (24.6, 25.4), (27, 25.6), (28, 28))      # 책상 등
    return im


def veil(c, im, W, H):      # 주름마다 어긋나고 번지게 비친다. 천에 가까운 책상 쪽은 또렷하고 등은 흐리다
    from PIL import Image, ImageFilter
    from brush import BAYER
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(11)).resize((W, H), Image.LANCZOS), float) / 255
    b = np.asarray(im.filter(ImageFilter.GaussianBlur(26)).resize((W, H), Image.LANCZOS), float) / 255
    y, x = np.mgrid[0:H, 0:W] / S; m = np.clip(x / 31, 0, 1); v = b * (1 - m) + a * m
    t = x % 4 / 4; at = x + .75 * np.sin(t * 2 * np.pi) + .25 * np.sin(y * .3 + x // 4 * 1.7); jj = np.clip((at * S).round().astype(int), 0, W - 1); v = v[np.arange(H)[:, None], jj] * (.86 + .14 * np.cos(t * 2 * np.pi))
    n = (np.tile(BAYER, (H // 4 + 1, W // 4 + 1))[:H, :W] + .5) / 16
    lo, hi = v > .22 + n * .34, v > .60 + n * .34; c.a[lo] = STEP["s5"]; c.g[lo] = 74; c.a[hi] = STEP["w5"]; c.g[hi] = 58


def walls():      # 대기실 벽 위에 붙은 것들과 큰 잎, 골목 쪽의 쉬는 벽
    c = Canvas(192, 128, "s5", 650, scale=S); d = c.d      # 쉬는 벽: 한 빛깔. 흙손 자국 몇 줄뿐
    [c.shift(d.uniform(0, 184), d.uniform(0, 126), d.uniform(3, 8), T, d.choice([-1, 1])) for _ in range(20)]; c.save("mn_rest", .16)
    c = Canvas(14, 70, None, 651, scale=S); d = c.d      # 홈통 밑의 물자국
    for _ in range(11): x = 7 + d.gauss(0, 2.4); y0 = d.uniform(0, 14); [c.rect(x + math.sin(y * .2) * .3, y0 + y, T * d.randint(1, 3), .5, "s4") for y in np.arange(0, d.uniform(16, 54), .5) if d.random() < .8 - y * .011]
    c.save("mn_drip", .1)
    c = Canvas(96, 13, None, 652, scale=S); H, W = c.a.shape; y, x = np.mgrid[0:H, 0:W] / S      # 밑동에 튄 흙물
    n = mottle(H, W, .10, .10, 7); m = y / 13 > .30 + n * .75; c.a[m] = STEP["s4"]; m = y / 13 > .62 + n * .6; c.a[m] = STEP["s3"]; c.save("mn_foot", .2)
    c = Canvas(22, 17, "s6", 653, scale=S); c.edge(0, 0, 22, 17, "s6", "s4", .3); c.rect(0, 0, 22, 3.4, "t2"); c.text("診療のご案内", 11, 1.8, 2.2, "s6")      # 요일 표
    for i, w in enumerate("月火水木金土"): c.text(w, 6.6 + i * 2.7, 5.4, 1.9, "k2", None, "min")
    for j, w in enumerate(("朝", "昼", "夕")):
        c.text(w, 2.9, 8.4 + j * 3, 2, "k2", None, "min"); c.rect(1, 6.9 + j * 3, 20, T, "s4")
        for i in range(6):
            if (j, i) in ((1, 2), (2, 2), (1, 5), (2, 5)): c.rect(5.8 + i * 2.7, 8.3 + j * 3, 1.6, T * 1.4, "r3")
            else: c.ring(6.6 + i * 2.7, 8.4 + j * 3, .75, "b2", None, None, .35)
    c.g[:] = 26; c.save("mn_week", .1)
    c = Canvas(17, 24, "o5", 654, scale=S); c.edge(0, 0, 17, 24, "s6", "s4", .3); c.text("予防接種", 8.5, 3, 3.1, "t2"); c.text("よぼうせっしゅ", 8.5, 5.9, 1.4, "w3")      # 예방접종 안내
    c.ring(8.5, 12, 3.6, "o4", "o5"); c.ring(7.3, 11.4, .4, "k1", "k1"); c.ring(9.7, 11.4, .4, "k1", "k1"); c.line(7.4, 13.4, 9.6, 13.4, "r3", None, .35); poly(c, [(4.6, 10.4), (8.5, 7), (12.4, 10.4), (11, 9.4), (6, 9.4)], "w2"); c.rect(3.4, 15.6, 10.2, 3.6, "b3"); c.rect(12.2, 14.8, 1.8, 1.8, "s6"); c.edge(12.2, 14.8, 1.8, 1.8, "s6", "s4", .3)
    c.text("六月十日から", 8.5, 21.2, 1.9, "k2"); c.g[:] = 26; c.save("mn_shot", .1)
    for n in range(4):      # 아이들이 그려 준 그림
        c = Canvas(13, 10, "s6", 655 + n, scale=S); d = c.d; wax = lambda ps, k, t=.45: [c.line(*(ps[i]), *(ps[i + 1]), k, None, t) for i in range(len(ps) - 1)]
        if n == 0:      # 의원
            wax([(3, 9), (3, 4.6), (6.4, 2.2), (9.8, 4.6), (9.8, 9)], "t2"); wax([(5.4, 9), (5.4, 6), (7.4, 6), (7.4, 9)], "w3"); c.ring(11.2, 2, 1, "o3", "o4"); wax([(.6, 9.2), (12.4, 9)], "g3", .6)
        elif n == 1:      # 의사와 아이
            for x, h, k in ((4.4, 3, "b3"), (8.6, 5, "r3")): c.ring(x, h, 1.2, "w3", "o5"); wax([(x, h + 1.3), (x, 8)], k, 1.4 if x < 5 else 1.1); wax([(x - 1.6, h + 2.6), (x + 1.6, h + 2.6)], k); wax([(x - .5, 8), (x - .6, 9.4)], "k2"); wax([(x + .5, 8), (x + .6, 9.4)], "k2")
        elif n == 2:      # 고양이
            c.ring(6, 5, 2.2, "k2", "o3"); wax([(4.2, 3.8), (4.2, 2), (5.4, 3)], "k2"); wax([(7.8, 3.8), (7.8, 2), (6.6, 3)], "k2"); wax([(8, 6.4), (10.6, 7.6), (11.4, 5)], "o2", .7); c.ring(5.2, 4.8, .3, "k1", "k1"); c.ring(6.8, 4.8, .3, "k1", "k1")
        else:      # 배와 바다
            for y in (7.4, 8.6): wax([(x, y + (.4 if i % 2 else 0)) for i, x in enumerate(np.arange(.6, 12.6, 1.2))], "b3")
            wax([(3, 5.6), (4, 7), (8.6, 7), (9.8, 5.6), (3, 5.6)], "r3"); wax([(6.2, 5.4), (6.2, 1.4), (9, 4.8), (6.2, 4.8)], "b4")
        c.rect(6, .1, 1, .7, ("r3", "b4", "g4", "o3")[n]); c.g[:] = 26; c.save(f"mn_kid{n}", .1)
    c = Canvas(6, 58, "w5", 660, scale=S); c.edge(0, 0, 6, 58, "w6", "w3", .3); [c.rect(.5, 1 + i, (3.6 if i % 10 == 0 else 2.4 if i % 5 == 0 else 1.4), T, "k1") for i in range(56)]; [c.text(str(150 - i * 30), 4, 3 + i * 10, 1.8, "k1") for i in range(5)]; c.save("mn_rule", .1)
    c = Canvas(12, 16, "s6", 661, scale=S); c.edge(0, 0, 12, 16, "s6", "k2", .3); c.rect(.4, .4, 11.2, 3.6, "r3"); c.text("くらし", 6, 2.3, 2.6, "s6"); c.rect(1.4, 5, 9.2, 8, "b4"); c.ring(6, 9.4, 2.3, "o4", "o5"); c.rect(1.4, 13.6, 7, .6, "s3"); c.save("mn_mag0", .2)
    c = Canvas(12, 16, "o4", 662, scale=S); c.edge(0, 0, 12, 16, "o5", "k2", .3); c.text("山と海", 6, 2.6, 2.8, "t1"); poly(c, [(.6, 12), (4, 6.6), (6.4, 9.4), (8.4, 7), (11.4, 12)], "g3"); c.rect(.6, 12, 10.8, 3, "b3"); c.save("mn_mag1", .2)
    c = Canvas(14, 34, None, 663, scale=S); H, W = c.a.shape; y, x = np.mgrid[0:H, 0:W] / S; t = y / 34      # 넓은 잎 한 장. 가운데 잎맥과 옅은 결
    wide = 6.7 * np.sin(np.pi * np.clip(t, 0, 1) ** .8) ** .75; e = np.abs(x - 7); m = e < wide; c.a[m] = STEP["g2"]; c.a[m & (e < wide * .8) & ((y * 1.1 - e * .8) % 4 < .55)] = STEP["g3"]; c.a[m & (x > 7) & ((y * 1.1 - e * .8) % 4 > 3.3)] = STEP["g1"]; c.a[(e < .35) & m] = STEP["g4"]; c.a[m & (e > wide - .3)] = STEP["g3"]; c.save("mn_leaf", .25)
    c = Canvas(8, 8, "g3", 664, scale=S); c.fade(0, 0, 8, 8, -1, 0, .5); c.save("mn_lime", .2)      # 푸른 레몬: 잎보다 조금 밝다
    c = Canvas(8, 8, "g5", 665, scale=S); c.fade(0, 4, 8, 4, -1, 0, .6); c.save("mn_lemon", .2)


def rooms():
    c = Canvas(96, 40, "w3", 619, scale=S); d = c.d      # 오래 닦은 마루. 널 사이는 가는 선 하나, 결은 드문드문
    for j in range(10):
        y = j * 4; c.rect(0, y, 96, T, "w2"); c.rect(0, y + T, 96, T, "w4"); [c.shift(d.uniform(0, 80), y + d.uniform(.8, 3.6), d.uniform(6, 16), T, d.choice([-1, 1])) for _ in range(3)]; c.rect(d.uniform(5, 90), y, T, 4, "w2")
    c.save("mn_floor", .2)
    c = Canvas(96, 34, "t5", 620, scale=S); d = c.d      # 허리 높이까지의 세로 널. 옅은 초록 칠
    for i in range(32): c.rect(i * 3, 0, T, 34, "t3"); c.rect(i * 3 + T, 0, T, 34, "s6")
    c.rect(0, 0, 96, 1.6, "t3"); c.rect(0, 0, 96, .4, "t5"); c.rect(0, 30.4, 96, 3.6, "t3"); c.rect(0, 30.4, 96, .4, "t5"); c.save("mn_wain", .2)
    c = Canvas(64, 64, "o3", 621, scale=S)      # 닳은 리놀륨. 큰 네모 두 빛깔
    for j in range(8):
        for i in range(8): c.rect(i * 8, j * 8, 8, 8, "w5" if (i + j) % 2 else "s5"); c.rect(i * 8, j * 8, 8, T, "w4")
    c.save("mn_lino", .3)
    c = Canvas(56, 46, "w1", 622, scale=S); d = c.d      # 약 선반(작은 창 너머): 갈색 약병과 흰 단지, 이름 쓴 서랍
    c.g[:] = 60
    for j in range(3):
        y = 11 + j * 10.4; c.rect(0, y, 56, 1, "w4"); c.rect(0, y, 56, .3, "w5"); x = 1.4
        while x < 53:
            k = d.random(); w = d.uniform(2.4, 3.8)
            if k < .55: h = d.uniform(5, 7); c.rect(x, y - h, w, h, "o2", 95); c.rect(x + w * .3, y - h - 1.4, w * .4, 1.5, "k1"); c.rect(x + .3, y - h * .66, w - .6, h * .4, "s6", 110); c.rect(x + .4, y - h + .4, .4, h - 1, "o4", 110)
            elif k < .85: h = d.uniform(4, 5.4); c.rect(x, y - h, w, h, "s6", 110); c.rect(x - .1, y - h - .7, w + .2, .9, d.choice(["b3", "s5", "s5"])); c.rect(x + .4, y - h * .6, w - .8, .9, "b2")
            else: w = 1.4
            x += w + .7
    for j in range(2):
        for i in range(8): c.rect(i * 7, 33 + j * 6.5, 7, 6.5, "w4", 70); c.edge(i * 7, 33 + j * 6.5, 7, 6.5, "w5", "w1", .4); c.rect(i * 7 + 1.6, 34.4 + j * 6.5, 3.8, 1.7, "s6", 100); c.rect(i * 7 + 3, 37.4 + j * 6.5, 1, .8, "o4", 100)
    c.save("mn_meds", .4)
    c = Canvas(18, 11, None, 623, scale=S)      # 세워 둔 약봉지
    for i in range(4): x = .4 + i * 4.2; c.rect(x, 1 + i % 2 * .5, 4.4, 9.6, "s6"); c.edge(x, 1 + i % 2 * .5, 4.4, 9.6, "s6", "s4", .3); c.rect(x + .5, 1.6 + i % 2 * .5, 3.4, 1.6, "b3"); c.text("薬", x + 2.2, 5.4 + i % 2 * .5, 2.4, "b2", None, "min"); c.rect(x + .7, 8 + i % 2 * .5, 3, T, "s4")
    c.g[c.a != CLEAR] = 60; c.save("mn_bags", .2)
    for n, (w, h, words, k) in enumerate(((30, 7, "受付・おくすり", "t1"), (22, 6, "診察室", "t1"), (9, 24, "お静かに", None))):
        if k: c = Canvas(w, h, k, 624 + n, scale=S); c.edge(0, 0, w, h, "t3", "k1", .4); c.text(words, w / 2, h / 2, h * .56, "s6")
        else: c = Canvas(w, h, "s6", 624 + n, scale=S); c.edge(0, 0, w, h, "s6", "w5", .3); c.text(words, w / 2, h / 2, 4.2, "k1", None, "min", down=True)
        c.g[:] = 34; c.save(f"mn_sign{n}", .2)
    c = Canvas(13, 21, "w3", 628, scale=S)      # 흔들이 벽시계
    c.edge(0, 0, 13, 21, "w5", "w1", .6); c.ring(6.5, 6.6, 5.2, "o4", "s6", 70, .6); [c.line(6.5 + 3.7 * math.sin(a), 6.6 - 3.7 * math.cos(a), 6.5 + 4.4 * math.sin(a), 6.6 - 4.4 * math.cos(a), "k1", None, .3) for a in np.arange(12) * math.pi / 6]; c.line(6.5, 6.6, 4.4, 8.4, "k0", None, .5); c.line(6.5, 6.6, 9.8, 5.4, "k0", None, .35); c.rect(3, 13.2, 7, 6.4, "k1"); c.line(6.5, 13.2, 7.2, 16.8, "o4", None, .3); c.ring(7.3, 17.4, 1.3, "o5", "o4"); c.save("mn_clock", .3)
    c = Canvas(4, 13, "s6", 629, scale=S); c.edge(0, 0, 4, 13, "w4", "w3", .4); c.rect(1.8, 1.4, .4, 9, "r3"); c.ring(2, 11, .7, "r3", "r3"); [c.rect(2.6, 1.6 + i, .8 if i % 2 else .5, T, "k1") for i in range(9)]; c.g[:] = 30; c.save("mn_thermo", .1)
    c = Canvas(34, 30, "w4", 630, scale=S); d = c.d      # 그림책 꽂이. 표지가 앞을 본다
    c.edge(0, 0, 34, 30, "w5", "w2", .7)
    for j in range(2):
        y = 13.6 + j * 14.4
        for i in range(4):
            x = 1.6 + i * 8; w, h, k = 7, d.uniform(9.4, 11), ("r3", "b4", "g3", "o4", "p2", "t4", "o5", "b3")[j * 4 + i]; c.rect(x, y - h, w, h, k); c.edge(x, y - h, w, h, "s6", "k2", .25); c.rect(x + 1, y - h + 1, 5, 1.5, "s6"); q = (j * 4 + i) % 4
            if q == 0: c.ring(x + 3.5, y - h * .42, 1.9, "s6", "s6"); c.rect(x + 2.4, y - h * .42 - 3, .8, 2, "s6"); c.rect(x + 3.9, y - h * .42 - 3, .8, 2, "s6")      # 토끼
            elif q == 1: poly(c, [(x + 1.2, y - 3), (x + 5.8, y - 3), (x + 4.8, y - 1.4), (x + 2.2, y - 1.4)], "r3"); poly(c, [(x + 3.5, y - 7), (x + 5.4, y - 3.4), (x + 3.5, y - 3.4)], "s6")      # 배
            elif q == 2: c.ring(x + 3.5, y - h * .45, 1.8, "o4", "o5"); c.rect(x + 1, y - 2, 5, .8, "g2")
            else: c.rect(x + 1.6, y - 4.6, 3.8, 2.6, "s6"); c.ring(x + 2.4, y - 1.8, .7, "k1", "k1"); c.ring(x + 4.6, y - 1.8, .7, "k1", "k1")      # 버스
        c.rect(.7, y - 3, 32.6, .6, "w3"); c.rect(.7, y, 32.6, .9, "w5")
    c.save("mn_books", .3)
    c = Canvas(30, 26, "w2", 631, scale=S)      # 슬리퍼장. 이름은 없고 초록 슬리퍼만 가지런하다
    c.edge(0, 0, 30, 26, "w5", "w1", .7)
    for j in range(4):
        y = 6.6 + j * 6.2; c.rect(.8, y, 28.4, .6, "w4")
        for i in range(4):
            if (i, j) in ((1, 1), (2, 3), (3, 0)): continue
            for e in (0, 2.8): c.rect(1.8 + i * 7 + e, y - 2.6, 2.4, 2.6, "g3" if i % 2 else "r2"); c.rect(1.8 + i * 7 + e, y - 2.6, 2.4, .5, "s5"); c.rect(1.9 + i * 7 + e, y - .5, 2.2, .5, "w5")
    c.save("mn_shoes", .4)
    # 진찰실의 흰 커튼. 등불에 비친 의사의 그림자
    for n in range(2):
        c = Canvas(31, 58, "s6", 632 + n, scale=S); c.g[:] = 92; H, W = c.a.shape; y, x = np.mgrid[0:H, 0:W] / S
        if not n:
            veil(c, doctor(), W, H)
        for i in range(8): c.fade(i * 4 + .6, 0, 1.2, 58, -1, .75, .75); c.shift(i * 4 + 1.8, 0, .5, 58, 1)
        c.rect(0, 0, 31, .8, "s4"); c.rect(0, 56.6, 31, .4, "s4"); c.save(f"mn_curtain{n}", .2)
    c = Canvas(34, 56, "s5", 635, scale=S); d = c.d      # 유리 끼운 흰 기구장
    c.edge(0, 0, 34, 56, "s6", "s3", .8); c.rect(2, 2, 30, 34, "b1"); c.g[c.box(2, 2, 30, 34)] = 50
    for j in range(3):
        y = 12 + j * 11; c.rect(2, y, 30, .7, "s5", 80)
        for i in range(5): x = 3.4 + i * 5.6; k = d.randrange(3); h = d.uniform(3, 7); c.rect(x, y - h, 3 if k else 4.4, h, ("s5", "s6", "o3")[k], 90); c.rect(x + .4, y - h - .8, 2.2, .9, "s4", 80)
    c.rect(16.4, 2, 1.2, 34, "s5"); c.line(5, 30, 13, 6, "b4", None, .3); c.line(20, 28, 28, 5, "b4", None, .3); [c.edge(2, 38 + j * 8, 30, 7, "s6", "s3", .4) for j in range(2)]; [c.rect(15, 41 + j * 8, 4, .9, "k2") for j in range(2)]; c.save("mn_case", .2)
    c = Canvas(20, 36, "s6", 636, scale=S); c.edge(0, 0, 20, 36, "s6", "s4", .3)      # 시력표
    for j in range(8):
        r = 3 - j * .33; n = 1 + (j + 1) // 2 + (j > 1); y = 4 + j * 4.2 - j * j * .06
        for i in range(n): x = 10 + (i - (n - 1) / 2) * min(5.4, 17 / n); c.ring(x, y, r * .62, "k1", None, None, max(.3, r * .2)); q = (i + j) % 4; g = max(.4, r * .28); c.rect(x + (r * .62 - g * .7 if q == 0 else -r * .62 - g * .3 if q == 1 else -g / 2), y + (-g / 2 if q < 2 else r * .62 - g * .7 if q == 2 else -r * .62 - g * .3), g, g, "s6")
    c.g[:] = 30; c.save("mn_eyes", .1)
    c = Canvas(18, 25, "s6", 637, scale=S); c.rect(0, 0, 18, 5, "b3"); c.text("手を洗おう", 9, 2.6, 2.9, "s6"); poly(c, [(4, 13), (8, 10), (13, 11), (14, 14), (9, 16)], "o5"); poly(c, [(5, 16), (10, 13.6), (14.6, 15), (13, 18), (7, 19)], "p2"); [c.ring(x, y, r, "b4", "s6") for x, y, r in ((4, 9, 1.1), (14, 9, 1.4), (15.4, 18, .9), (3.4, 19, 1.3), (9, 8.4, .8))]; c.text("うがいもね", 9, 22.4, 2.3, "b2"); c.edge(0, 0, 18, 25, "s6", "s4", .3); c.g[:] = 26; c.save("mn_poster", .2)
    c = Canvas(24, 14, "b3", 638, scale=S); d = c.d; c.g[:] = 120      # 금붕어 어항
    c.rect(0, 0, 24, 1.6, "s5", 150); c.rect(0, 11.6, 24, 2.4, "w5"); [c.line(x, 12, x + d.uniform(-1.4, 1.4), d.uniform(4, 8), "g3", 120, .5) for x in (2.4, 3.6, 4.6, 19, 20.4, 21.4)]
    for x, y, f in ((8, 6, 1), (14, 8.4, -1), (17, 4.6, 1)): poly(c, [(x - 1.6, y), (x, y - .9), (x + 1.4, y), (x, y + .9)], "r4"); poly(c, [(x - f * 1.4, y), (x - f * 2.8, y - 1), (x - f * 2.8, y + 1)], "r5")
    c.g[c.a != CLEAR] = 120; [c.rect(12 + (i % 2) * .4, 10 - i * 1.6, .4, .4, "s6", 160) for i in range(5)]; c.edge(0, 0, 24, 14, "s5", "k2", .4); c.save("mn_tank", .2)
    c = Canvas(48, 16, "g1", 639, scale=S); [c.shift(i * 8, 0, T, 16, -1) for i in range(6)]; c.shift(0, .6, 48, .5, 1); [c.rect(i * 4 + 1.8, 1.6, .4, .4, "o4") for i in range(12)]; c.save("mn_seat", .3)      # 긴 의자의 인조 가죽


KIT = dict(cap="f2efe6", paper="f4f0e4", stripe="4a6e8a", book="c4543c", leaf="f0e4c8", bagk="6a4a5a", cane="7a5638", strap="4a3a30")
def nurse_cap(c, X):      # 뒤로 접어 올린 흰 모자와 쪽 찐 머리
    f = X.face; c.part("hat2"); c.loft(f(0, 1.04, -.030), f(0, 1.30, -.062), [(0, .058, .034, -.004), (.5, .066, .040, -.006), (1, .050, .026, -.012)], X.fwd, "cap", amp=.001, freq=4)


def give(t):
    """약봉지를 창턱 위로 들어 보이며 먹는 때를 이르고, 고개를 숙여 인사한 뒤 다음 봉지를 적는다"""
    u = keys(t, (0, 0), (.10, 1), (.52, 1), (.64, 0)); g = keys(t, (0, 0), (.20, 0), (.27, 1), (.33, .3), (.39, 1), (.46, 0)); b = keys(t, (0, 0), (.50, 0), (.57, 1), (.66, 0)); w = keys(t, (0, 1), (.08, 0), (.68, 0), (.76, 1)); s = S_(t, 9) * w
    def bag(f, ends, face):
        h = ends[0][0] + V(.035, .02 + .05 * u, .03); n = V(0, .06, .03 * (1 - u) + .004)
        f.stack(h - n, h + n, [(0, .052, .010), (1, .052, .010)], "paper"); f.stack(h + n * .45, h + n * .75, [(0, .054, .012), (1, .054, .012)], "stripe")
    return dict(hip=(.0, .92, -.02), lean=.07 + .20 * b + .06 * w, nod=.10 + .26 * w + .16 * b - .04 * g, look=.18 * u * (1 - b), tilt=.05 * u, hands=((-.13, 1.06 + .10 * u, .27), (.13 - .05 * g * u + .012 * s, 1.05 + .13 * g * u, .27 + .03 * g)), hold=[bag], feet=((-.09, .075, .02), (.09, .075, -.01)), blink=.30 < t < .33 or .60 < t < .64 or .88 < t < .91, mouth=1 if .14 < t < .48 and int(t * 46) % 2 else 0, pole=(.9, -.5, -.2))
def wait(t):
    """손가방을 무릎에 얹고 기다린다. 옆에서 책 읽는 손주를 보고 웃고, 시계를 올려다본다"""
    k = keys(t, (0, 0), (.16, 0), (.26, 1), (.46, 1), (.56, 0)); c = keys(t, (0, 0), (.64, 0), (.72, 1), (.84, 1), (.92, 0)); b = S_(t, 2)
    def purse(f, ends, face):
        m = V(0, .60, .20); f.stack(m - V(0, .065, 0), m + V(0, .055, 0), [(0, .105, .050), (.7, .098, .046), (1, .080, .030)], "bagk", .1, 3)
        for e in (-1, 1): f.limb(m + V(e * .060, .05, 0), m + V(e * .030, .115, 0), .007, .007, "strap")
        f.limb(m + V(-.03, .115, 0), m + V(.03, .115, 0), .007, .007, "strap")
    return dict(sit=1, hip=(0, .49, -.05), feet=((-.08, .075, .22), (.08, .075, .24)), lean=.12 + .008 * b, nod=.14 + .10 * k - .22 * c, look=-.75 * k + .35 * c, tilt=-.07 * k, hands=((-.055, .715, .22), (.055, .715, .22)), hold=[purse], blink=.12 < t < .15 or .50 < t < .53 or .94 < t < .97, mouth=1 if .30 < t < .42 and int(t * 40) % 2 else 0, pole=(.8, -.6, -.1))
def read(t):
    """긴 의자에 걸터앉아 발을 흔들며 그림책을 넘긴다"""
    w = .05 * S_(t, 5); p = keys(t, (0, 0), (.40, 0), (.47, 1), (.54, 0)); g = keys(t, (0, 0), (.22, 0), (.30, 1), (.38, 0))
    def book(f, ends, face):
        m = V(0, .70, .255); tip = V(0, .10, .055)
        for e in (-1, 1):
            a = m + V(e * .062, 0, 0); f.stack(a - tip, a + tip, [(0, .062, .008), (1, .062, .008)], "book"); f.stack(a - tip * .93 + V(0, .008, -.012), a + tip * .93 + V(0, .008, -.012), [(0, .056, .006), (1, .056, .006)], "leaf")
        if p: q = m + V(.06 - .12 * p, .02 + .04 * math.sin(p * math.pi), -.03); f.stack(q - tip * .9, q + tip * .9, [(0, .030, .005), (1, .030, .005)], "leaf")
    return dict(sit=1, hip=(0, .49, -.02), feet=((-.08, .20 + w * .3, .22 + w), (.08, .20 - w * .3, .22 - w)), lean=.24, nod=.42 - .30 * g, look=.65 * g, hands=((-.13, .69, .25), (.13 - .10 * p, .70 + .04 * p, .25 - .04 * p)), hold=[book], blink=.24 < t < .27 or .70 < t < .73, mouth=0, pole=(.8, -.7, -.1))


CAST = {
    "mn_nurse": dict(colors=C("e6b698", "2e2422", "f0ede4", "eceae0", "f0ede6", over="f2efe6", trim="d8dcd8", **KIT), top="shirt", low="skirt", over="apron", hair="bun", fem=True, face="soft", tall=.96, sleeve="short", wear=nurse_cap, seed=501),
    "mn_gran": dict(colors=C("dcae90", "c0bab4", "6a5a78", "4a4650", "4a3a34", over="8a9a8c", trim="8a9a8c", **KIT), top="shirt", low="pants", over="jacket", mane=perm_, face="round", fem=True, old=1, tall=.88, fat=1.05, hunch=.05, glasses="6a5040", seed=502),
    "mn_kid": dict(colors=C("e2ae88", "241c1c", "d8a83c", "3a4a6a", "8a4a3a", **KIT), top="tee", low="pants", hair="bob", face="soft", fem=True, tall=.68, fat=.88, head=1.08, sleeve="short", seed=503),
}
CLIPS = {"mn_nurse_bag": ("mn_nurse", give, 32, 5.5, 16), "mn_gran_wait": ("mn_gran", wait, 32, 5, 16), "mn_kid_book": ("mn_kid", read, 28, 5.5, 16)}


def draw(): outside(); rooms(); walls()
