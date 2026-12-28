"""장난감 가게 ブリキ堂 의 그림. 물 빠진 겨자색 비늘판 이층집이고 이층에 둥근 창이 하나 있다. 그 창 안으로 이따금 모형 기차가 지나간다.
아래는 양철 장난감과 모형 상자가 천장까지 쌓인 호박색 가게, 위는 이 마을을 줄여 만든 모형 위로 기차가 도는 어둑한 방이다.
꾸밈은 옛 장난감 가게의 정석(유리 진열장, 모형 상자, 양철 로봇과 자동차, 목각 인형, 천장의 비행기)이다. 상자 그림과 이름은 모두 지어냈고 있는 캐릭터는 쓰지 않는다."""
import math

import numpy as np
from brush import CLEAR, STEP, Canvas, HUSH
from own.clock import keep, shape
from parts import mortar
from people import C, S_, V, keys
from ramen import T, plank
from uta import rub

for names, how in (("clap", (.4, .95, .85)), ("wood", (.4, 1., .95)), ("dark", (.4, .9, .9)), ("wall", (.55, .95, .85)), ("floor", (.4, .95, .9)), ("ceil", (.5, .9, .9)), ("night", (.6, .85, .85)), ("tile", (.4, 1., .8)), ("carpet", (.5, .9, .9))):
    HUSH["om_" + names] = how
S6 = 1 / 6


def surfaces():
    c = Canvas(96, 96, "o3", 2201)                                                        # 비늘판. 겨자색 칠이 벗겨져 나무가 드러난다
    for y in range(0, 96, 6):
        c.rect(0, y, 96, 6, "o3" if c.d.random() < .8 else "w5"); c.rect(0, y, 96, T, "o4"); c.rect(0, y + 5.2, 96, .8, "w2"); c.fade(0, y + 2, 96, 3.4, -1, 0, .5)
        for _ in range(9): x = c.d.uniform(0, 90); c.rect(x, y + c.d.uniform(.6, 4), c.d.uniform(1, 9), T * c.d.choice([1, 2]), c.d.choice(["w4", "w3", "w5"]))
        x = c.d.uniform(8, 88); c.rect(x, y, T, 6, "w2")
    c.drips(0, 0, 96, 40, 30); c.save("om_clap")
    c = Canvas(96, 48, "w4", 2202); plank(c, 0, 0, 96, 48, "w", 3, 12, False); c.save("om_wood"); c = Canvas(96, 48, "w2", 2203); plank(c, 0, 0, 96, 48, "w", 2, 12, False); c.save("om_dark")
    c = Canvas(96, 96, "o3", 2204); c.rect(0, 0, 96, 96, "w5"); [c.fade(c.d.uniform(-10, 80), c.d.uniform(0, 80), c.d.uniform(20, 44), c.d.uniform(16, 40), c.d.choice([-1, 1, -1]), .4, .1) for _ in range(14)]; c.drips(0, 0, 96, 20, 36); c.save("om_wall")
    c = Canvas(96, 96, "w3", 2205); plank(c, 0, 0, 96, 96, "w", 3, 8); [rub(c, c.d.uniform(10, 86), c.d.uniform(10, 86), 10, 9, 120, 1) for _ in range(4)]; c.save("om_floor"); c = Canvas(64, 64, "w2", 2206); plank(c, 0, 0, 64, 64, "w", 2, 10); c.save("om_ceil")
    c = Canvas(96, 96, "b1", 2207); [c.fade(c.d.uniform(-10, 80), c.d.uniform(0, 80), c.d.uniform(20, 44), c.d.uniform(16, 40), c.d.choice([-1, 1]), .4, .1) for _ in range(12)]; c.save("om_night")      # 이층의 짙은 남빛 벽
    c = Canvas(64, 64, "r1", 2208); [c.shift(x, y, T, T, 1) for x in np.arange(0, 64, 1) for y in np.arange((x * 2) % 2, 64, 2)]; c.fade(0, 0, 64, 64, -1, .2, .3); c.save("om_carpet")
    c = Canvas(48, 32, "k2", 2209)
    for x in range(0, 48, 8):
        for y in range(0, 32, 8): c.rect(x, y, 8, 8, f"r{c.d.choice([1, 1, 2])}"); c.rect(x + 5, y, T, 8, "k1"); c.rect(x + 6, y, T, 8, "r3"); c.rect(x, y + 7, 8, 1, "k0")
    c.save("om_tile"); c = Canvas(16, 16, "k1", 2210); c.specks(0, 0, 16, 16, 24, 1); c.save("om_iron", .5); c = Canvas(16, 16, "o3", 2211); c.rect(3, 0, 1.4, 16, "o5"); c.rect(10, 0, 2, 16, "o2"); c.save("om_brass", .4)
    c = Canvas(33, 70, "t2", 2212); plank(c, 0, 0, 33, 70, "t", 2, 8); c.edge(0, 0, 33, 70, "t3", "k0", T * 2); c.rect(3, 4, 27, 40, None); c.rect(16, 4, 1, 40, "t2"); c.rect(3, 23, 27, 1, "t2"); c.rect(3, 48, 27, 18, "t1"); c.edge(3, 48, 27, 18, "k0", "t3", T * 2); c.rect(28, 40, 1.4, 7, "o3"); c.rect(9, 10, 12, 6, "s6"); c.text("いらっしゃい", 15, 13, 1.9, "r2"); rub(c, 27, 44, 3, 8, 70, 1); c.save("om_door")
    c = Canvas(86, 16, "t1", 2213); plank(c, 0, 0, 86, 16, "t", 1, 16, False); c.edge(0, 0, 86, 16, "o3", "o1", T * 3); c.text("玩具", 13, 8, 8.6, "o4", None, "min", bold=1); [c.text(q, 33 + i * 13, 8, 12, "s6", None, "min", bold=1) for i, q in enumerate("ブリキ堂")]; c.save("om_name", .7)
    c = Canvas(50, 50, None, 2214)                                                         # 둥근 창틀
    c.ring(25, 25, 24.6, "w2", None, None, 4.2); c.ring(25, 25, 24.6, "w4", None, None, .7); c.ring(25, 25, 20.8, "k1", None, None, .7); c.rect(24.4, 4, 1.2, 42, "w3"); c.rect(4, 24.4, 42, 1.2, "w3"); c.save("om_round", .6)


def goods():
    arts = (("帆船", "b3"), ("天守閣", "o3"), ("電気機関車", "r2"), ("潜水艦", "t2"), ("複葉機", "o4"), ("消防車", "r3"), ("灯台", "b4"), ("路面電車", "g3"), ("気球", "p2"), ("外輪船", "b2"), ("蒸気機関", "s2"), ("赤い車", "r2"))
    for n, (name, k) in enumerate(arts):                                                    # 모형 상자의 그림
        c = Canvas(13, 8, k, 2220 + n, scale=6); lo = int(k[1]); kk = k[0]; c.rect(0, 0, 13, 5.4, f"{kk}{lo + 1}"); [c.rect(c.d.uniform(-1, 11), c.d.uniform(.4, 3.6), c.d.uniform(2, 6), S6 * 2, f"{kk}{lo + 2}") for _ in range(6)]; c.rect(0, 4.6, 13, 1.4, k)
        if n in (0, 9): m = shape(c, [(3, 4.4), (10.6, 4.4), (9.6, 5.8), (4, 5.8)]); c.a[m] = STEP["w2"]; [c.line(x, 1, x, 4.4, "w1", None, S6) for x in (5, 7, 9)]; [c.rect(x - 1, y, 1.9, 1, "s6") for x in (5, 7, 9) for y in (1.2, 2.5)]
        elif n == 1: [c.rect(4 + i * .7, 4.4 - i * 1.2, 5 - i * 1.4, .9, "s6") or c.rect(3.4 + i * .7, 4 - i * 1.2, 6.2 - i * 1.4, S6 * 2, "k1") for i in range(3)]
        elif n in (2, 7, 10): c.rect(2.4, 2.4, 8.4, 2.6, "k1" if n == 10 else "r3" if n == 2 else "g4"); [c.rect(3 + i * 1.6, 2.8, 1.1, .9, "o5") for i in range(5)]; [c.ring(3.4 + i * 1.5, 5.1, .5, "k0", "s4") for i in range(5)]
        elif n == 3: m = shape(c, [(2, 4), (3.4, 3), (9.6, 3), (11, 4), (9.6, 5), (3.4, 5)]); c.a[m] = STEP["s4"]; c.rect(5.6, 2, 2, 1.2, "s3"); [c.ring(4 + i * 1.6, 4, .35, "k0", "o5") for i in range(4)]
        elif n == 4: c.rect(3, 3, 7, 1, "r2"); c.rect(4.4, 1.8, 4.4, S6 * 2, "r3"); c.rect(4.4, 4.4, 4.4, S6 * 2, "r3"); c.rect(10, 2, S6 * 2, 3, "k1"); [c.line(x, 1.8, x, 4.6, "k0", None, S6) for x in (5, 8)]
        elif n in (5, 11): c.rect(2.6, 2.6, 7.8, 2.2, "r3"); c.rect(7.4, 1.8, 2.4, 1.6, "b4"); c.ring(4.2, 5, .7, "k0", "s4"); c.ring(8.8, 5, .7, "k0", "s4"); c.rect(2.6, 3.6, 7.8, S6, "s6")
        elif n == 6: m = shape(c, [(5.6, 5), (7.8, 5), (7.2, 1.6), (6.2, 1.6)]); c.a[m] = STEP["s6"]; c.rect(5.9, .8, 1.6, .9, "o5"); [c.rect(5.8, y, 1.8, .5, "r3") for y in (2.6, 4)]
        else: c.ring(6.5, 2.6, 1.9, "r3", "r3"); c.rect(5.6, .8, .7, 3.6, "o4"); c.rect(5.9, 4.9, 1.2, .8, "w3")
        c.rect(0, 6, 13, 2, "s6"); c.text(name, 5, 7, min(1.7, 8.4 / len(name)), "k1", None, "min"); c.rect(10.4, 6.3, 2.2, 1.4, "r2"); c.text("模型", 11.5, 7, .95, "s6"); c.edge(0, 0, 13, 8, "s6", "k1", S6); [c.shift(c.d.uniform(0, 12), c.d.uniform(0, 8), c.d.uniform(.2, 1.4), S6, c.d.choice([1, -1])) for _ in range(30)]; c.save(f"om_kit{n}", .5); c = Canvas(13, 2.6, k, 2240 + n, scale=6); c.rect(0, 0, 13, S6, f"{kk}{lo + 2}"); c.text(name, 5, 1.4, min(1.6, 8 / len(name)), "s6", None, "min"); c.rect(10.4, .6, 1.8, 1.3, "s6"); c.edge(0, 0, 13, 2.6, None, "k0", S6); c.save(f"om_kitside{n}", .5)
    for n, k in enumerate(("r2", "b3", "o3", "s4", "t2")):                                  # 칠한 양철판. 긁힌 자리마다 은빛이 난다
        c = Canvas(16, 16, k, 2260 + n, scale=6); [c.shift(c.d.uniform(0, 12), c.d.uniform(0, 16), c.d.uniform(.5, 4), S6, c.d.choice([1, -1])) for _ in range(30)]; [c.rect(c.d.uniform(0, 15), c.d.uniform(0, 15), c.d.uniform(.2, 1), S6, "s5") for _ in range(26)]; c.save(f"om_tin{n}", .4)
    c = Canvas(3, 3.4, "s4", 2265, scale=9); u = 1 / 9; c.rect(.4, .5, .8, .8, "k0"); c.rect(1.8, .5, .8, .8, "k0"); c.rect(.55, .65, .45, .45, "o5", 200); c.rect(1.95, .65, .45, .45, "o5", 200); c.rect(.7, 2, 1.6, .7, "k1"); [c.rect(.8 + i * .4, 2.05, .2, .6, "s6") for i in range(4)]; c.edge(0, 0, 3, 3.4, "s6", "s2", u); c.save("om_face", .3)
    c = Canvas(4.4, 4.6, "r2", 2266, scale=9); c.ring(2.2, 1.7, 1.1, "s6", "k1"); c.line(2.2, 1.7, 2.9, 1.1, "o4", None, u); [c.ring(.9 + i * 1.3, 3.7, .32, "k0", ("o4", "t4", "s6")[i], 90) for i in range(3)]; c.edge(0, 0, 4.4, 4.6, "r3", "r0", u); [c.rect(c.d.uniform(0, 4), c.d.uniform(0, 4.4), .3, u, "s5") for _ in range(9)]; c.save("om_chest", .3)
    c = Canvas(10, 9, "w5", 2267, scale=6)                                                   # 목각 인형의 몸. 가로가 둘레다
    c.rect(0, 0, 10, 9, "w6"); [c.rect(0, y, 10, S6 * 2, k) for y, k in ((.4, "r2"), (1.1, "k1"), (7.4, "r2"), (8, "k1"))]
    for x in (1.2, 4.6, 8): c.ring(x, 4.2, 1, "r2", "r3"); c.ring(x, 4.2, .4, "o4", "o4"); c.line(x, 5.2, x, 7, "g2", None, S6 * 2)
    c.save("om_kokeshi", .4); c = Canvas(10, 5, "w6", 2268, scale=6); c.rect(0, 0, 10, 1.8, "k0"); [c.rect(x - .5, 1.8, 1, .8, "k0") for x in (1, 3.4, 5.8, 8.2)]
    for x in (2.4,): c.line(x - .9, 3, x - .4, 3, "k0", None, S6); c.line(x + .4, 3, x + .9, 3, "k0", None, S6); c.rect(x - .15, 3.9, .4, S6, "r2")
    c.save("om_dollface", .4)
    c = Canvas(8, 8, None, 2269); c.ring(4, 4, 3.7, "r2", "r3"); c.ring(4, 4, 2.4, "s6", "o4"); c.ring(4, 4, 1.2, "b2", "b3"); c.save("om_top", .4); c = Canvas(14, 9, None, 2270); c.turned(7, 0, [(0, .6), (1.2, .8), (1.4, 1.8), (2.8, 5.6), (4, 6.6), (4.6, 6.8)], "o", 3); c.ring(7, 6, 2., "o5", "o5", 235); c.save("om_lamp", .3)
    c = Canvas(5, 5, None, 2271, scale=6); c.rect(2.3, 0, .4, 5, "s6"); c.save("om_prop", .2); c = Canvas(20, 27, "s6", 2272); c.rect(0, 0, 20, 6, "r2"); c.text("ゼンマイ", 10, 3, 4, "s6"); c.text("直します", 10, 11, 4, "k1", None, "min"); c.ring(10, 19, 4, "o2", "o4"); c.rect(9, 19, 2, 6.6, "o3"); c.ring(10, 19, 1.4, "o2", "s6"); c.edge(0, 0, 20, 27, None, "w4", T); c.save("om_poster", .5)


def model():
    """이층의 마을 모형. 밤이라 창마다 불이 들었다"""
    c = Canvas(48, 48, "g2", 2280, scale=6); [c.rect(c.d.uniform(0, 48), c.d.uniform(0, 48), S6 * c.d.choice([1, 2, 3]), S6 * c.d.choice([1, 2]), c.d.choice(["g1", "g3", "g3", "w2", "g2"])) for _ in range(6000)]; c.save("om_grass", .7)
    c = Canvas(24, 12, "s3", 2281, scale=6)
    for y in np.arange(0, 12, .7):
        x = c.d.uniform(-.6, 0)
        while x < 24: w = c.d.uniform(.5, 1.2); c.rect(x, y, w - S6, .7 - S6, f"s{c.d.choice([2, 3, 3, 4])}"); x += w
    c.save("om_stone", .5); c = Canvas(24, 24, "s4", 2282, scale=6); [c.rect(c.d.uniform(0, 24), c.d.uniform(0, 24), S6, S6, c.d.choice(["s3", "s5"])) for _ in range(500)]; c.save("om_road", .5)
    c = Canvas(48, 48, "b1", 2283, scale=6)
    for y in np.arange(0, 48, S6 * 2): [c.rect(c.d.uniform(-2, 46), y, c.d.uniform(1, 7), S6, c.d.choice(["b0", "b2", "b2", "b3"])) for _ in range(5)]
    for _ in range(26): x, y = c.d.uniform(2, 46), c.d.uniform(0, 30); [c.rect(x + c.d.gauss(0, .3), y + q * .5, c.d.uniform(.3, 1.1), S6, "o4", 160 - q * 9) for q in range(c.d.randint(5, 14))]
    c.save("om_sea", .4)
    for n, (k, lo) in enumerate((("s", 5), ("w", 4), ("w", 5), ("o", 2), ("s", 4), ("t", 3))):                      # 손가락만 한 집의 벽
        c = Canvas(5, 3, f"{k}{lo}", 2284 + n, scale=9); [c.rect(0, y, 5, u9, f"{k}{lo - 1}") for u9 in (1 / 9,) for y in np.arange(.3, 3, .5)]
        for x in (.5, 1.7, 2.9, 4.1):
            on = c.d.random() < .62; c.rect(x, .7, .7, .8, "o5" if on else "b1", 220 if on else 0); c.rect(x + .3, .7, 1 / 9, .8, "k1", 0); c.edge(x - .1, .6, .9, 1, "k1", "k1", 1 / 9)
        c.rect(2.1, 1.9, .8, 1.1, "w1"); c.save(f"om_house{n}", .4)
    c = Canvas(12, 6, "k2", 2292, scale=6); [c.rect(x, 0, S6, 6, "s3") for x in np.arange(0, 12, .7)]; [c.rect(0, y, 12, S6, "k0") for y in np.arange(.8, 6, 1)]; c.save("om_roof", .5); c = Canvas(12, 6, "r1", 2293, scale=6); [c.rect(x, 0, S6, 6, "r2") for x in np.arange(0, 12, .7)]; [c.rect(0, y, 12, S6, "k0") for y in np.arange(.8, 6, 1)]; c.save("om_roof1", .5)
    for n in range(3):
        c = Canvas(4, 5, None, 2294 + n, scale=6); c.rect(1.85, 3.4, .35, 1.6, "w1"); [c.ring(2 + c.d.gauss(0, .6), 2 + c.d.gauss(0, .7), c.d.uniform(.4, .8), ("g1", "g2", "o1")[n], c.d.choice([("g2", "g3"), ("g3", "g2"), ("o2", "r3")][n])) for _ in range(22)]; c.save(f"om_tree{n}", .4)
    for n, (k, lo, band) in enumerate((("o", 4, "r2"), ("s", 6, "t2"), ("r", 1, "o4"))):                      # 기차 옆면
        c = Canvas(12.8, 3, f"{k}{lo}", 2298 + n, scale=9); c.rect(0, 0, 12.8, .3, "s3"); c.rect(0, 1.9, 12.8, .5, band); [c.rect(.7 + i * 1.5, .6, 1.05, 1, "o5", 230) or c.edge(.7 + i * 1.5, .6, 1.05, 1, "k1", "k1", 1 / 9) for i in range(8)]; c.rect(0, 2.7, 12.8, .3, "k1"); [c.rect(x, .5, .5, 2.2, f"{k}{lo - 1}") for x in (3.2, 9.3)]; c.save(f"om_car{n}", .3)
        c = Canvas(3, 3, f"{k}{lo}", 2302 + n, scale=9); c.rect(.3, .5, 2.4, 1.1, "b3", 60); c.rect(1.4, .5, .2, 1.1, f"{k}{lo - 1}"); c.rect(0, 1.9, 3, .5, band); c.ring(.5, 2.62, .16, "o5", "o6", 250); c.ring(2.5, 2.62, .16, "o5", "o6", 250); c.edge(0, 0, 3, 3, "s5", "k1", 1 / 9); c.save(f"om_nose{n}", .3)
    c = Canvas(16, 10, "s5", 2306); c.edge(0, 0, 16, 10, "s6", "s2", T * 2); c.ring(5, 5, 3, "k1", "s4"); c.line(5, 5, 7, 3, "r2", None, T * 2); [c.ring(10.6 + i * 1.9, 3, .6, "k0", ("r4", "o5", "t4")[i], 200) for i in range(3)]; c.rect(10, 6, 5, 1.8, "k1"); c.rect(10.4, 6.4, 2.4, 1, "o5", 160); c.save("om_control", .3)
    c = Canvas(28, 20, "s6", 2307); c.rect(0, 0, 28, 20, "s5"); c.line(2, 15, 9, 6, "b2", None, T * 2); c.line(9, 6, 19, 6, "b2", None, T * 2); c.line(19, 6, 26, 13, "b2", None, T * 2); c.line(26, 13, 16, 17, "b2", None, T * 2); c.line(16, 17, 2, 15, "b2", None, T * 2); [c.ring(x, y, 1, "r2", "s6") for x, y in ((2.6, 15), (9, 6), (19, 6), (25.4, 13), (16, 17))]; c.text("線路図", 14, 11, 3.6, "k1", None, "min"); c.edge(0, 0, 28, 20, "w5", "w2", T * 2); c.save("om_map", .5)


# ---- 사람
TOY = dict(tin="8a3430", key="c8a050", tool="b8b8b0", hatk="2c3444", cup="a8b0a8")
def wind(t):
    """양철 로봇을 들고 태엽을 감는다. 귀에 대고 소리를 듣고, 고개를 끄덕이며 다시 감는다"""
    e = keys(t, (0, 0), (.52, 0), (.62, 1), (.80, 1), (.90, 0)); r = (1 - e) * S_(t, 16)
    def toy(f, ends, face): a, b = ends[0][0], ends[1][0]; f.stack(a + V(.05, -.06, .03), a + V(.05, .05, .03), [(0, .045, .035), (1, .045, .035)], "tin", push=.03); f.stack(a + V(.05, .055, .03), a + V(.05, .10, .03), [(0, .028, .025), (1, .028, .025)], "tool", push=.03); f.limb(b, a + V(.10, .0, .03), .008, .008, "key", push=.04)
    return dict(sit=1, hip=(0, .50, -.04), feet=((-.12, .07, .20), (.12, .07, .18)), lean=.18 - .06 * e, nod=.34 - .20 * e + .05 * e * S_(t, 6), look=.30 * e, hands=((-.08 + .10 * e, .92 + .24 * e, .28 - .10 * e), (.10 + .06 * e, .93 + .012 * r + .16 * e, .28 - .06 * e)), hold=[toy], blink=e > .6 or .2 < t < .22, pole=(.4, -1., -.1))
def drive(t):
    """조종기 손잡이를 천천히 돌리고, 몸을 기울여 굴을 빠져나오는 기차를 눈으로 좇는다"""
    a = 2 * math.pi * t; return dict(hip=(.03 * math.sin(a), .90, 0), lean=.20 + .05 * math.cos(a), nod=.24, look=.50 * math.sin(a), hands=((-.14, .96, .30), (.12, .97 + .01 * S_(t, 5), .32)), hold=[], blink=.30 < t < .32 or .72 < t < .74, pole=(.5, -1., -.1))
def chin(t):
    """상 모서리에 팔을 포개고 턱을 얹어, 눈높이에서 지나가는 기차를 본다"""
    a = 2 * math.pi * t; return dict(sit=1, hip=(0, .46, -.12), feet=((-.12, .07, .14), (.12, .07, .10)), lean=.42, nod=.02 + .03 * S_(t, 2), look=.42 * math.sin(a), hands=((.06, .80, .26), (-.06, .80, .28)), hold=[], blink=.44 < t < .47, pole=(.8, -.7, .1))


CAST = {
    "tinker": dict(colors=C("cf9a78", "9a958c", "8a7a58", "44444a", "2e2826", over="3e4a44", **TOY), top="shirt", low="pants", over="apron", hair="short", old=1, seed=151),
    "driver_": dict(colors=C("d29e7a", "3a3430", "d0ccc0", "34383f", "26221f", over="3a4250", hat="2c3444", trim="c8a050", **TOY), top="shirt", low="pants", over="jacket", hat="cap", hair="short", fat=1.06, belly=.03, beard=1, seed=152),
    "chinrest": dict(colors=C("dca884", "2e2624", "a8763e", "3e4654", "2e2826", **TOY), top="knit", low="pants", hair="side", seed=153),
}
CLIPS = {"tinker_wind": ("tinker", wind, 72, 8, 16), "driver__drive": ("driver_", drive, 64, 6, 16), "chinrest_look": ("chinrest", chin, 64, 6, 16)}


def draw(): surfaces(); goods(); model()
