"""종이우산 공방 照降屋 의 그림. 상점가 어귀 모퉁이집이다. 동쪽은 검게 그을린 널의 이층, 서쪽은 단층이고 그 지붕 위가 우산을 말리는 마루다.
빛깔은 우산 종이에만 두고 집은 흙벽과 그을린 나무로 가라앉힌다. 꾸밈은 옛 우산집의 정석(蛇の目, 番傘, 대살 다발, 종이 두루마리, 실)이다.
가게 이름은 맑은 날의 신과 궂은 날의 우산을 함께 팔던 집을 일컫던 옛말에서 따와 지어낸 것이다."""
import math

import numpy as np
from brush import CLEAR, STEP, Canvas, HUSH
from own.clock import shape
from people import C, S_, V, keys
from ramen import T, plank

for names, how in (("wood", (.4, 1., .95)), ("dark", (.4, .92, .9)), ("char", (.4, 1., .8)), ("mud", (.5, .95, .85)), ("floor", (.45, .95, .8)), ("ceil", (.5, .9, .9)), ("deck", (.4, 1., .85)), ("tatami", (.4, .95, .8)), ("roof", (.45, 1., .8)), ("step", (.4, 1., .95)), ("cane", (.45, .82, .7)), ("bundle", (.4, .85, .7)), ("brass", (.4, .9, .8))):
    HUSH["wg_" + names] = how
S6 = 1 / 6
AROUND, ALONG, RIBS = 120, 20, 40
# 우산 빛깔: 바탕, 띠, 가장자리
PAPERS = (("b", 3, "s6", "b1"), ("o", 5, None, "o3"), ("r", 2, "s6", "r1"), ("g", 3, None, "g1"), ("v", 3, None, "v2"), ("o", 5, None, "g2"), ("s", 6, "r3", "r2"), ("k", 3, "w6", "k1"))


def surfaces():
    c = Canvas(96, 48, "w4", 2701); plank(c, 0, 0, 96, 48, "w", 4, 12, False); c.save("wg_wood"); c = Canvas(96, 48, "w2", 2702); plank(c, 0, 0, 96, 48, "w", 2, 12, False); c.save("wg_dark")
    c = Canvas(80, 96, "k2", 2703)                                                         # 불에 그을린 삼나무 널. 거북 등처럼 갈라진 숯 결
    plank(c, 0, 0, 80, 96, "k", 2, 8)
    for x in range(0, 80, 8):
        for _ in range(26): y = c.d.uniform(0, 95); c.shift(x + c.d.uniform(.6, 5), y, c.d.uniform(1, 3), T, c.d.choice([-1, 1, 1]))
        if c.d.random() < .5: c.fade(x, c.d.uniform(0, 60), 8, 30, 1, .5, .0)
    c.fade(0, 78, 80, 18, 1, .1, .6); c.save("wg_char")
    c = Canvas(96, 96, "o3", 2704); c.a[:] = STEP["w5"]                                    # 짚이 섞인 누런 흙벽
    [c.fade(c.d.uniform(-10, 80), c.d.uniform(0, 80), c.d.uniform(20, 44), c.d.uniform(16, 40), c.d.choice([-1, -1, 1]), .4, .1) for _ in range(16)]
    for _ in range(420): x, y, a = c.d.uniform(0, 94), c.d.uniform(0, 95), c.d.uniform(-.5, .5); l = c.d.uniform(.6, 2.4); c.line(x, y, x + l, y + a * l, c.d.choice(["w4", "o4", "w6", "o3"]), None, T)
    c.save("wg_mud")
    c = Canvas(96, 96, "w3", 2705)                                                         # 다져 굳힌 흙바닥
    [c.fade(c.d.uniform(-10, 80), c.d.uniform(0, 80), c.d.uniform(16, 40), c.d.uniform(12, 30), c.d.choice([-1, 1]), .4, .1) for _ in range(18)]
    [c.rect(c.d.uniform(0, 95), c.d.uniform(0, 95), T * c.d.choice([1, 2]), T, c.d.choice(["w2", "w4", "s3", "w4"])) for _ in range(900)]; c.save("wg_floor")
    c = Canvas(64, 64, "w1", 2706); plank(c, 0, 0, 64, 64, "w", 1, 10); c.save("wg_ceil")
    c = Canvas(96, 96, "s3", 2707); plank(c, 0, 0, 96, 96, "s", 3, 6, False)               # 비바람에 바랜 마루
    for y in range(0, 96, 6):
        c.rect(0, y + 6 - T, 96, T, "k1"); [c.fade(c.d.uniform(0, 80), y, c.d.uniform(8, 24), 6, c.d.choice([-1, 1]), .4, .2) for _ in range(3)]
        for x in (12, 60): c.rect(x + (y % 12) * 2, y + 1.6, T, T, "k1"); c.rect(x + (y % 12) * 2, y + 3.8, T, T, "k1")
    c.save("wg_deck")
    c = Canvas(28.8, 57.6, "g5", 2708); [c.rect(0, y, 28.8, T, c.d.choice(["g4", "o4", "g5"])) for y in np.arange(0, 57.6, T * 2)]; [c.shift(x, 0, T, 57.6, -1) for x in np.arange(0, 28.8, 2)]
    c.rect(0, 0, 1.6, 57.6, "g1"); c.rect(27.2, 0, 1.6, 57.6, "g1"); c.save("wg_tatami")
    c = Canvas(48, 32, "k3", 2709)
    for x in range(0, 48, 8):
        for y in range(0, 32, 8): c.rect(x, y, 8, 8, f"{c.d.choice(['k3', 'k2', 's0', 'k3'])}"); c.rect(x + 5, y, T, 8, "k0"); c.rect(x + 6, y, T, 8, "s3"); c.rect(x, y + 7, 8, 1, "k0"); c.specks(x, y, 7, 6, 2, 1)
    c.save("wg_roof")
    c = Canvas(16, 16, "k1", 2710); c.specks(0, 0, 16, 16, 24, 1); c.save("wg_iron", .5); c = Canvas(16, 16, "o3", 2711); c.rect(3, 0, 1.4, 16, "o5"); c.rect(10, 0, 2, 16, "o2"); c.save("wg_brass")
    c = Canvas(12, 48, "o4", 2712)                                                         # 대나무
    c.rect(1, 0, 2, 48, "o5"); c.rect(7, 0, 5, 48, "o3"); [c.rect(0, y, 12, T, "w3") or c.rect(0, y + T, 12, T, "o5") for y in (9, 25, 41)]; c.specks(0, 0, 12, 48, 14); c.save("wg_cane")
    c = Canvas(24, 24, "s6", 2713); [c.line(x, y, x + c.d.uniform(-3, 3), y + c.d.uniform(-2, 2), c.d.choice(["s5", "o5", "s5"]), None, T) for x, y in ((c.d.uniform(0, 23), c.d.uniform(0, 23)) for _ in range(60))]; c.save("wg_paper", .5)
    c = Canvas(48, 9, "w4", 2714); plank(c, 0, 0, 48, 9, "w", 4, 9, False); c.rect(0, 0, 48, T, "w6"); c.save("wg_step"); c = Canvas(24, 24, "k1", 2715); c.specks(0, 0, 24, 24, 30, 1); [c.fade(c.d.uniform(0, 16), 0, 6, 24, 1, .5, .1) for _ in range(2)]; c.save("wg_jar", .6)


def umbrellas():
    """펼친 우산. 가로는 한 바퀴, 세로는 꼭지에서 가장자리까지. glow 는 빛이 비치는 정도다"""
    pitch = AROUND / RIBS
    for n, (k, lo, ring, rim) in enumerate(PAPERS):
        for inner in (0, 1):
            c = Canvas(AROUND, ALONG, f"{k}{lo}", 2720 + n); thin = (150, 235, 165, 170, 175, 235, 240, 70)[n]; c.g[:] = thin
            for _ in range(900): x, y, l, a = c.d.uniform(0, AROUND - 1), c.d.uniform(0, ALONG), c.d.uniform(.6, 3), c.d.uniform(-1, 1); c.shift(x, y, l if abs(a) < .5 else T, T if abs(a) < .5 else l * .5, c.d.choice([-1, 1]))
            for x in range(0, AROUND, 12): c.shift(x, 0, 12, ALONG, c.d.choice([0, 0, -1, 1]))   # 종이를 이은 자리마다 결이 다르다
            if n == 4: c.fade(0, 8, AROUND, 12, 1, 0, 1.1); c.fade(0, 14, AROUND, 6, 1, 0, .9)
            if n == 3: c.fade(0, 2, AROUND, 12, -1, .8, 0)
            if ring: y, h = ((8.6, 5.2), (0, 0), (8.6, 4.4), 0, 0, 0, (8, 8.6), (9.4, 3.2))[n]; c.rect(0, y, AROUND, h, ring, 240 if ring[0] != "r" else 160); [c.shift(c.d.uniform(0, 118), y + c.d.uniform(0, h - T), c.d.uniform(.6, 2), T, -1) for _ in range(120)]
            if n == 5:                                                                 # 댓잎
                for _ in range(26):
                    x, y, a = c.d.uniform(2, 116), c.d.uniform(6, 18), c.d.uniform(-.7, .7); q = c.d.choice(["g3", "g4", "g2"])
                    for w in range(3): b = a + (w - 1) * .6; m = shape(c, [(x, y), (x + 3 * math.cos(b) - .5 * math.sin(b), y + 3 * math.sin(b) + .5 * math.cos(b)), (x + 5.4 * math.cos(b), y + 5.4 * math.sin(b)), (x + 3 * math.cos(b) + .5 * math.sin(b), y + 3 * math.sin(b) - .5 * math.cos(b))]); c.a[m] = STEP[q]; c.g[m] = 120
            if n == 1: [c.text(q, 12 + j * 9 + i * 60, 13, 8, "k1", None, "min", bold=1) for i in range(2) for j, q in enumerate("照降屋")]
            c.rect(0, 0, AROUND, 2.6, "k1", 20); c.rect(0, 2.6, AROUND, T, "o3", 60); c.rect(0, ALONG - 1, AROUND, 1, rim, 60); c.rect(0, ALONG - 1 - T, AROUND, T, "s6" if n in (0, 2, 7) else rim, 120)
            for i in range(RIBS):
                x = i * pitch
                if inner: c.rect(x, 2.6, T * 2, ALONG - 2.6, "w5" if n not in (0, 7) else "w4", 40); c.rect(x + T * 2, 2.6, T, ALONG - 2.6, "w2", 40)
                else: c.shift(x, 2.6, T, ALONG - 2.6, -1); c.g[c.box(x, 2.6, T, ALONG - 2.6)] = 60
            if inner:                                                                  # 살 사이를 엮은 색실
                hue = ("r3", "r2", "o4", "p2", "o4", "r3", "b3", "r3"); two = ("o4", "g3", "s6", "o5", "g4", "b3", "o4", "s6")
                for i in range(RIBS):
                    x = i * pitch
                    for q in range(5): c.line(x, 8 + q * .8, x + pitch, 8.4 + q * .8 + (.5 if i % 2 else -.5), hue[n] if q % 2 else two[n], 40, T)
                c.rect(0, 12.6, AROUND, T, "k1", 30)
            c.save(f"wg_open{n}" + ("i" if inner else ""), .25)
        c = Canvas(12, 36, f"{k}{lo}", 2740 + n)                                         # 접은 우산의 겉
        for x in np.arange(0, 12, 1.5): c.rect(x, 0, T, 36, "w5"); c.shift(x + T, 0, T * 2, 36, -1); c.shift(x + 1, 0, T, 36, 1)
        if ring: c.rect(0, 14, 12, 6, ring); [c.rect(x, 14, T, 6, "s3") for x in np.arange(0, 12, 1.5)]
        c.rect(0, 0, 12, 3.4, "k1"); c.rect(0, 3.4, 12, T, "o3"); c.rect(0, 35, 12, 1, rim); c.rect(0, 26, 12, T * 2, "w2"); c.save(f"wg_shut{n}", .35)
    c = Canvas(AROUND, ALONG, None, 2750)                                                  # 종이를 바르기 전의 살
    for i in range(RIBS): c.rect(i * pitch, 0, T * 2, ALONG, "o5", 60); c.rect(i * pitch + T * 2, 0, T, ALONG, "w3", 60)
    c.rect(0, 0, AROUND, 1.6, "w3"); c.rect(0, 10, AROUND, T, "r3"); c.rect(0, ALONG - T * 2, AROUND, T, "s6"); c.save("wg_bones", .3)
    c = Canvas(AROUND, ALONG, "o5", 2751); c.g[:] = 200                                    # 막 붙여 젖은 종이
    c.save("wg_wet", .2)


def fronts():
    c = Canvas(26, 71, None, 2760); c.rect(0, 0, 26, 71, "w3"); [c.rect(2.6, 3 + i * 9.4, 20.8, 8.6, None) for i in range(5)]; [c.rect(2.6 + i * 2.6, 3, T * 2, 47, "w4") for i in range(1, 8)]; plank(c, 2.6, 52, 20.8, 16, "w", 3, 7)
    c.edge(0, 0, 26, 71, "w5", "k0", T * 2); c.rect(22.6, 34, 1.6, 5, "k1"); c.save("wg_door")
    c = Canvas(84, 20, "w3", 2761); plank(c, 0, 0, 84, 20, "w", 3, 20, False); c.edge(0, 0, 84, 20, "w5", "k0", T * 3); [c.text(q, 24 + i * 18, 10, 15, "o5", None, "min", bold=1) for i, q in enumerate("照降屋")]
    c.text("和傘", 76, 6, 5, "s5", None, "min"); c.text("誂へ", 76, 13, 5, "s5", None, "min"); c.ring(8.6, 10, 5.4, "s6", "r2"); c.ring(8.6, 10, 3.6, "s6", "r2"); c.ring(8.6, 10, 1.2, "s6", "k1"); c.save("wg_name", .5)
    c = Canvas(51.2, 20, "o1", 2762)                                                       # 감물 들인 문가림. 가운데에 우산을 위에서 본 무늬
    [c.rect(0, y, 51.2, T, c.d.choice(["o1", "o1", "r1", "w2"])) for y in np.arange(0, 20, T)]; [c.rect(x, 0, T, 20, "w2") for x in np.arange(0, 51.2, 1)]
    [c.ring(25.6, 10, r, "s5", None, None, th) for r, th in ((8.4, 2.6), (2.6, 2.6))]; c.fade(0, 14, 51.2, 6, 1, 0, .5); c.rect(0, 19.3, 51.2, T * 2, "w1"); c.save("wg_noren", .4)
    c = Canvas(16, 44, "o5", 2766); [c.text(q, 8, 7 + i * 10, 9, "k1", None, "min", bold=1) for i, q in enumerate("傘張替")]; c.rect(5.6, 37, 5, 4, "r2"); c.edge(0, 0, 16, 44, None, "w5", T); c.save("wg_flag", .5)
    c = Canvas(32, 32, None, 2767); c.rect(0, 0, 32, 32, "w2"); c.rect(1.4, 1.4, 29.2, 29.2, None); [c.rect(1.4 + i * 2.1, 1.4, 1, 29.2, "w3") or c.rect(1.4 + i * 2.1, 1.4, T, 29.2, "w5") for i in range(1, 14)]; [c.rect(1.4, y, 29.2, T * 2, "w2") for y in (9, 22)]; c.save("wg_bars", .4)
    c = Canvas(32, 32, None, 2768); c.rect(0, 0, 32, 32, "w3"); [c.rect(1.2 + i * 7.6, 1.2 + j * 7.6, 7, 7, "s6", 90) for i in range(4) for j in range(4)]; c.save("wg_shoji", .3)
    c = Canvas(30, 40, "s6", 2769); c.text("御傘 直し", 15, 5, 5, "k1", None, "min", bold=1)          # 벽에 붙인 값 적은 종이
    for i, (q, p) in enumerate((("張替へ", "三千"), ("骨つぎ", "八百"), ("糸かがり", "千二百"), ("油引き", "六百"), ("柄まき", "五百"))): c.text(q, 9, 12 + i * 5.4, 3.6, "k2", None, "min"); c.text(p, 23, 12 + i * 5.4, 3.6, "r2", None, "min")
    c.edge(0, 0, 30, 40, None, "w5", T); c.save("wg_list", .5)
    c = Canvas(26, 34, "s6", 2770); [c.text(q, 19, 5 + i * 6, 5.4, "k2", None, "min") for i, q in enumerate("降るも佳し")]; [c.text(q, 9, 5 + i * 6, 5.4, "k2", None, "min") for i, q in enumerate("照るも佳し")]; c.rect(4, 29, 3, 3, "r2"); c.edge(0, 0, 26, 34, "w3", "w2", T * 3); c.save("wg_words", .4)


def goods():
    c = Canvas(128, 100, "w3", 2780)                                                       # 계단 옆구리의 층층 서랍장. 왼쪽이 낮다
    c.a[:] = CLEAR
    for i in range(6):
        x, w = i * 21.3, 21.3; top = 100 - (i + 1) * 16.6
        for j in range(i + 1):
            y = 100 - (j + 1) * 16.6; c.rect(x, y, w, 16.6, f"w{c.d.choice([3, 3, 4])}"); [c.shift(x + c.d.uniform(0, 14), y + c.d.uniform(1, 15), c.d.uniform(3, 7), T, c.d.choice([-1, 1])) for _ in range(22)]; c.edge(x, y, w, 16.6, "w5", "k0", T * 2)
            if (i + j) % 3 == 0: c.rect(x + w / 2 - T, y + 1, T * 2, 14.6, "k0"); [c.ring(x + w / 2 + s * 2.4, y + 8, .9, "k1") for s in (-1, 1)]
            elif (i + j) % 3 == 1: c.rect(x, y + 8.2, w, T * 2, "k0"); [c.rect(x + w / 2 - 2.4, y + q, 4.8, T * 2, "k1") or c.rect(x + w / 2 - 2.4, y + q + T * 2, 4.8, T, "o3") for q in (4, 12)]
            else: c.rect(x + w / 2 - 2.6, y + 7, 5.2, 2.4, "k1"); c.rect(x + w / 2 - 1.6, y + 7.6, 3.2, T * 2, "o3")
            for a, b in ((x, y), (x + w - 2, y), (x, y + 14.6), (x + w - 2, y + 14.6)): c.rect(a, b, 2, 2, "k1"); c.rect(a + .6, b + .6, T, T, "o3")
    c.save("wg_tansu", .5)
    c = Canvas(20, 20, None, 2781, scale=6)                                                # 색실 타래를 건 판
    c.rect(0, 0, 20, 20, "w3"); c.edge(0, 0, 20, 20, "w5", "k0", S6 * 2)
    for i in range(6):
        for j in range(4): x, y = .9 + i * 3.1, .9 + j * 4.7; k = c.d.choice(["r3", "p1", "o4", "g3", "b3", "v3", "s6", "r2", "o5", "b2"]); c.rect(x, y, 2.4, 3.9, k); [c.shift(x, y + q * S6, 2.4, S6, c.d.choice([-1, 1])) for q in range(0, 23, 2)]; c.rect(x - .2, y, 2.8, .5, "w5"); c.rect(x - .2, y + 3.5, 2.8, .5, "w5")
    c.save("wg_spools", .5)
    c = Canvas(8, 8, "w1", 2782, scale=6)                                                  # 두루마리 끝동
    c.ring(4, 4, 3.8, "s5", "s6"); [c.ring(4, 4, r, "s4") for r in (3, 2.2, 1.5)]; c.ring(4, 4, .8, "w2", "k1"); yy, xx = np.mgrid[0:48, 0:48]; c.a[np.hypot(xx - 23.5, yy - 23.5) > 23.6] = CLEAR; c.save("wg_roll", .3)
    c = Canvas(16, 16, None, 2783, scale=6); c.ring(8, 8, 7.8, "w3", "w5")                  # 대살 다발의 끝
    for _ in range(260): a, r = c.d.uniform(0, 6.28), 7.2 * math.sqrt(c.d.random()); c.rect(8 + math.cos(a) * r - .25, 8 + math.sin(a) * r - .25, .5, .4, c.d.choice(["o5", "o4", "w5", "w2", "o5"]))
    c.save("wg_ends", .3)
    c = Canvas(12, 26, "o4", 2784)                                                         # 대살 다발의 옆
    for x in np.arange(0, 12, T): c.rect(x, 0, T, 26, c.d.choice(["o4", "o5", "o3", "w5", "o4"]))
    [c.rect(0, y, 12, .8, "w2") for y in (4, 20)]; c.save("wg_bundle")
    c = Canvas(14, 9, None, 2785); c.turned(7, 0, [(0, .6), (1.2, .8), (1.4, 1.8), (2.8, 5.6), (4, 6.6), (4.6, 6.8)], "g", 2); c.ring(7, 6, 2., "o5", "o5", 235); c.save("wg_lamp", .3)
    c = Canvas(6, 9, "s6", 2786, scale=6); c.rect(1, 1.6, .6, 6, "k2"); c.rect(3, 1.6, .5, 4, "k2"); c.rect(4.4, 6, .9, .9, "r2"); c.ring(3, .7, .4, "k1"); c.save("wg_tag", .4)
    c = Canvas(20, 12, "k1", 2787, scale=6)                                                # 외상 장부와 주판
    c.rect(0, 0, 20, 12, "w4"); c.rect(1, 1, 7, 10, "b2"); c.rect(2, 2, 2.4, 7, "s6"); c.rect(10, 2, 9, 7, "w2"); c.rect(10.5, 2.5, 8, 6, "k1"); [c.rect(11 + i * .9, 2.5 + (j if j < 1 else j + .7 + (i * 7 % 3) * .2), .6, .6, "w5") for i in range(8) for j in range(5)]; c.save("wg_ledger", .5)
    c = Canvas(96, 40, "g2", 2788)                                                         # 건너편 지붕들 뒤의 먼 나무
    c.a[:] = CLEAR
    for _ in range(120): x, y, r = c.d.uniform(-2, 98), c.d.uniform(12, 40), c.d.uniform(3, 7); c.ring(x, y, r, "g1", c.d.choice(["g2", "t1", "g2", "g1"]))
    c.specks(0, 8, 96, 32, 240, 1); c.save("wg_trees", .5)


# ---- 사람
UM = dict(brush="8a6238", hair_="2a2220", paste="e8dcc0", needle="d8d0c0", thread="b0463a", rag="c8bca0", pot="3a3230", stick="8a6238")
def paste(t):
    """풀을 찍어 살 위의 종이를 솔로 쓸어 붙인다"""
    dip = keys(t, (0, 0), (.08, 1), (.14, 1), (.22, 0)); on = keys(t, (.22, 0), (.30, 1), (.88, 1), (.96, 0)); s = S_(t, 5) * on
    def brush(f, ends, face): h = ends[1][0]; f.limb(h + V(.02, .05, -.03), h + V(-.02, -.03, .05), .010, .010, "brush", push=.03); f.limb(h + V(-.02, -.03, .05), h + V(-.03, -.055, .075), .026, .020, "paste", push=.03)
    return dict(sit=1, hip=(0, .16, -.06), feet=((-.20, .06, .16), (.20, .06, .16)), lean=.24 + .05 * s, nod=.40 + .10 * dip, look=.30 * dip - .06 * s, hands=((-.22, .46, .36), (.08 + .26 * dip + .05 * s, .52 - .18 * dip - .05 * s, .44 + .06 * s)), hold=[brush], blink=.60 < t < .63)
def stitch(t):
    """펼친 우산 안쪽의 살 사이를 색실로 엮는다"""
    a = keys(t, (0, 0), (.18, 1), (.30, 1), (.50, 0), (.68, 1), (.80, 1), (1., 0)); s = S_(t, 2)
    def needle(f, ends, face): h = ends[1][0]; g = ends[0][0]; f.limb(h, h + V(-.01, .02, .06), .004, .003, "needle", push=.05); f.limb(h + V(0, .02, .05), g + V(.02, .0, .05), .0035, .0035, "thread", push=.05)
    return dict(sit=1, hip=(0, .16, -.06), feet=((-.20, .06, .16), (.20, .06, .16)), lean=.16 + .02 * s, nod=.10 + .06 * a, look=.10 * s, hands=((-.10 + .02 * s, .66, .38), (.06 + .16 * a, .70 + .12 * a, .38 - .10 * a)), hold=[needle], blink=.33 < t < .36 or .88 < t < .90)
def oil(t):
    """쪼그려 앉아 기름 먹인 헝겊으로 우산을 결 따라 문지른다"""
    s = S_(t, 4) * keys(t, (0, 1), (.70, 1), (.76, 0), (.94, 0), (1., 1)); d = keys(t, (.70, 0), (.78, 1), (.88, 1), (.94, 0))
    def cloth_(f, ends, face): h = ends[1][0]; f.limb(h + V(-.04, -.03, .02), h + V(.04, -.03, .03), .036, .030, "rag", .7, 2)
    return dict(hip=(0, .36, -.12), feet=((-.13, .075, .08), (.13, .075, .04)), lean=.42 + .06 * s, nod=.18, look=.30 * d, hands=((-.18, .46, .34), (.10 + .16 * s + .16 * d, .60 - .30 * d, .44 - .10 * d)), hold=[cloth_], blink=.45 < t < .48)
def spread(e, up):
    """손잡이를 쥔 자리. up 은 앞으로 내민 데서 어깨 위로 올린 정도"""
    return (.10 + .02 * up, .98 + .16 * up, .30 - .04 * up)
def try_(t):
    """우산을 앞으로 내밀어 펴고, 머리 위로 올려 안쪽을 올려다본 뒤 도로 접는다"""
    e = keys(t, (.10, 0), (.24, 1), (.80, 1), (.92, 0)); up = keys(t, (.26, 0), (.36, 1), (.68, 1), (.78, 0)); h = spread(e, up); q = keys(t, (.10, 0), (.24, 1), (.30, 1), (.36, 0), (.72, 0), (.80, 1), (.92, 0), (1., 0))
    low = V(-.14, .84, .20); near = V(h[0] - .03, h[1] + .10 + .16 * q, h[2] + .12 + .12 * q); w = keys(t, (.0, .6), (.10, 1), (.30, 1), (.38, .0), (.70, .0), (.78, 1), (.94, 1), (1., .6)); l = low + (near - low) * w
    return dict(hip=(.006 * S_(t), .905, 0), lean=.04 + .05 * q, nod=.22 - .42 * up, look=.16 * up * S_(t, 2), hands=(tuple(l), h), feet=((-.09, .075, .02), (.12, .075, .05)), blink=.48 < t < .50 or .96 < t < .98)


CAST = {
    "gluer": dict(colors=C("cf9c78", "b8b2a8", "5a6468", "3a3a42", "2a2624", over="4a5058", **UM), top="shirt", low="pants", over="apron", hair="buzz", old=1, sleeve="roll", glasses="4a3c30", seed=181),
    "stitcher": dict(colors=C("dcac8c", "3a2c28", "46586a", "4a4248", "2e2826", over="d0c4a8", **UM), top="knit", low="pants", over="apron", hair="bun", fem=True, seed=182),
    "oiler": dict(colors=C("c89270", "241e1c", "8a7a5c", "3c4048", "2a2422", over="3a3a3c", **UM), top="shirt", low="pants", over="apron", hair="short", sleeve="roll", seed=183),
    "umgirl": dict(colors=C("e0b090", "2a201e", "b8a888", "4c4450", "3a2c28", over="5c4a40", scarf="8a4038", **UM), top="knit", low="pants", over="coat", hair="bob", fem=True, tall=.96, scarf=1, seed=184),
}
CLIPS = {"gluer_paste": ("gluer", paste, 72, 9, 16), "stitcher_sew": ("stitcher", stitch, 64, 8, 16), "oiler_rub": ("oiler", oil, 64, 9, 16), "umgirl_try": ("umgirl", try_, 108, 9, 16)}


def draw(): surfaces(); umbrellas(); fronts(); goods()
