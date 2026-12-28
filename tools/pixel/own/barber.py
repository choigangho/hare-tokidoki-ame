"""이발소 理容 しおかぜ 와 그 위의 기원 碁会所 烏鷺 의 그림. 흰 잔타일을 붙인 사십 년 묵은 콘크리트 이층집이다.
아래는 옥색 타일과 크림색 벽, 자줏빛 가죽 의자 셋과 긴 거울. 위는 담배 연기에 누렇게 뜬 벽, 갓등, 바둑판이다. 둘은 옆 계단으로만 이어진다.
꾸밈은 동네 이발소와 기원의 정석이고 상호와 이름표는 모두 지어냈다."""
import math

import numpy as np
from brush import CLEAR, STEP, Canvas, HUSH
from own.clock import keep, shape
from parts import mortar
from people import C, S_, V, keys
from ramen import T, plank
from uta import rub

for names, how in (("tile", (.45, 1., .8)), ("band", (.4, 1., .85)), ("conc", (.5, .95, .8)), ("wall", (.6, 1., .8)), ("mint", (.45, 1., .85)), ("floor", (.4, .95, .8)), ("ceil", (.6, .95, .8)), ("wood", (.4, 1., .95)), ("gowall", (.6, .95, .85)), ("gofloor", (.45, .95, .9)), ("goceil", (.5, .9, .85)), ("stair", (.45, .95, .8)), ("dado", (.4, .9, .9))):
    HUSH["rb_" + names] = how
S6, S9 = 1 / 6, 1 / 9


def little(c, k, lo, w, h, gap, seed_jit=1):
    """잔타일. 한 장 한 장 밝기가 조금씩 다르고 드문드문 떨어져 나갔다"""
    for y in np.arange(0, c.h, h):
        for i, x in enumerate(np.arange(0, c.w, w)):
            q = c.d.random(); n = lo + (1 if q > .82 else -1 if q < .16 else 0); c.rect(x, y, w - gap, h - gap, f"{k}{n}"); c.rect(x, y, w - gap, T, f"{k}{n + 1}")
            if c.d.random() < .004: c.rect(x, y, w - gap, h - gap, "s2")


def surfaces():
    c = Canvas(96, 96, "s3", 2101); little(c, "s", 5, 3, 3, T); [c.fade(c.d.uniform(-10, 80), c.d.uniform(0, 80), c.d.uniform(20, 44), c.d.uniform(16, 40), -1, .4, .1) for _ in range(8)]; c.drips(0, 0, 96, 40, 40)
    for _ in range(5): x = c.d.uniform(4, 90); [c.rect(x + c.d.gauss(0, .7), y, T, c.d.uniform(1, 5), c.d.choice(["o2", "w4", "o3"])) for y in np.arange(0, c.d.uniform(20, 70), 1.4)]
    c.save("rb_tile")
    c = Canvas(96, 24, "t0", 2102); little(c, "t", 2, 6, 3, T); c.drips(0, 0, 96, 20, 14); c.save("rb_band"); c = Canvas(96, 32, "s4", 2103); mortar(c, 0, 0, 96, 32, "s", 4); c.drips(0, 0, 96, 9, 12); [c.rect(c.d.uniform(0, 95), c.d.uniform(0, 31), T, T, c.d.choice(["g3", "s2", "g2"])) for _ in range(160)]; c.save("rb_conc")
    c = Canvas(96, 96, "s6", 2104); c.rect(0, 0, 96, 96, "w6"); [c.fade(c.d.uniform(-10, 80), c.d.uniform(0, 80), c.d.uniform(20, 44), c.d.uniform(16, 40), c.d.choice([-1, 1]), .3, .1) for _ in range(12)]; c.drips(0, 0, 96, 12, 30); c.save("rb_wall")
    c = Canvas(96, 32, "t2", 2105); little(c, "t", 4, 4, 4, T); [c.shift(x + .7, y + .7, T, 1.6, 1) for x in range(0, 96, 4) for y in range(0, 32, 4)]; c.fade(0, 20, 96, 12, -1, 0, .7); c.save("rb_mint")
    c = Canvas(96, 96, "s2", 2106)                                                        # 바닥: 크림과 옥색의 작은 둥근 타일
    for j, y in enumerate(np.arange(0, 96, 1.6)):
        for i, x in enumerate(np.arange(0, 96, 1.6)): k = "t3" if (int(x // 16) + int(y // 16)) % 2 and 3 < x % 16 < 13 and 3 < y % 16 < 13 else "s5"; q = c.d.random(); c.rect(x, y, 1.6 - T, 1.6 - T, k[0] + str(int(k[1]) + (1 if q > .9 else -1 if q < .2 else 0)))
    rub(c, 48, 30, 30, 18, 500, -1); c.save("rb_floor")
    c = Canvas(64, 64, "s5", 2107); [c.rect(x, y, T, T, "s3") for x in np.arange(1, 64, 2) for y in np.arange(1, 64, 2)]; [c.rect(q, 0, T * 2, 64, "s3") or c.rect(0, q, 64, T * 2, "s3") for q in (0, 32)]; c.fade(0, 0, 40, 64, -1, .3, 0); c.save("rb_ceil")
    c = Canvas(96, 48, "w3", 2108); plank(c, 0, 0, 96, 48, "w", 3, 12, False); c.save("rb_wood"); c = Canvas(16, 16, "k1", 2109); c.specks(0, 0, 16, 16, 24, 1); c.save("rb_iron", .5)
    c = Canvas(16, 16, "s4", 2110); [c.rect(x, 0, T, 16, "s5") for x in np.arange(0, 16, 1.3)]; c.rect(4, 0, 1.4, 16, "s6"); c.rect(11, 0, 1, 16, "s2"); c.save("rb_steel", .4); c = Canvas(16, 16, "s6", 2111); c.shift(12, 0, 4, 16, -1); c.rect(2, 0, T, 16, "s6"); c.save("rb_china", .3)      # 도기
    c = Canvas(24, 24, "r1", 2112); [c.shift(x, 0, T, 24, 1) or c.shift(x + 1, 0, T, 24, -1) for x in range(2, 24, 4)]; [c.line(c.d.uniform(0, 22), c.d.uniform(0, 22), c.d.uniform(0, 24), c.d.uniform(0, 24), "r2", None, T) for _ in range(12)]; rub(c, 12, 12, 9, 9, 50, 1); c.edge(0, 0, 24, 24, "r3", "k0", T); c.save("rb_hide", .8)
    # 기원
    c = Canvas(96, 80, "w5", 2113); [c.fade(c.d.uniform(-10, 80), c.d.uniform(0, 70), c.d.uniform(20, 44), c.d.uniform(16, 40), c.d.choice([-1, 1, -1]), .4, .1) for _ in range(12)]; c.fade(0, 0, 96, 40, -1, .9, 0); [c.px(c.d.uniform(0, 95), c.d.uniform(0, 79), c.d.choice(["w4", "o3", "w6"])) for _ in range(400)]; c.drips(0, 0, 96, 20, 40); c.save("rb_gowall")
    c = Canvas(96, 96, "w3", 2114); plank(c, 0, 0, 96, 96, "w", 3, 7, False); [rub(c, c.d.uniform(10, 86), c.d.uniform(10, 86), 12, 6, 160, 1) for _ in range(4)]; c.save("rb_gofloor"); c = Canvas(64, 64, "w4", 2115); [c.rect(q, 0, T * 2, 64, "w2") or c.rect(0, q, 64, T * 2, "w2") for q in (0, 32)]; c.specks(0, 0, 64, 64, 240, -1, 2); c.fade(0, 0, 64, 64, -1, .5, .2); c.save("rb_goceil")
    c = Canvas(33, 10, "s3", 2116); mortar(c, 0, 0, 33, 10, "s", 3); c.rect(0, 0, 33, 1.4, "s5"); c.rect(0, 1.4, 33, T, "k1"); [c.rect(0, y, 33, T, "s2") for y in (.5, 1)]; rub(c, 16, 5, 10, 3, 120, 1); c.save("rb_stair"); c = Canvas(96, 32, "w2", 2117); plank(c, 0, 0, 96, 32, "w", 2, 6); c.rect(0, 0, 96, 1.6, "w4"); c.save("rb_dado")


def fronts():
    c = Canvas(80, 53, None, 2120); c.edge(0, 0, 80, 53, "s5", "s3", 1.4); c.rect(39.4, 0, 1.2, 53, "s4"); c.rect(39.4, 0, T, 53, "s6")      # 넓은 유리창에 금박으로 쓴 이름
    [c.text(q, 11 + i * 8.6, 39, 7, "o4", None, "min", bold=1) for i, q in enumerate("理容")]; [c.text(q, 46 + i * 8, 39, 6.6, "o4", None, "min", bold=1) for i, q in enumerate("しおかぜ")]; c.rect(8, 45, 64, T * 2, "o4"); c.rect(8, 46.4, 64, T, "o3"); c.text("顔剃り 洗髪 白髪染", 40, 49, 2.6, "o4", None, "min"); c.save("rb_window", .5)
    c = Canvas(29, 70, None, 2121); c.edge(0, 0, 29, 70, "s5", "s2", 1.8); c.rect(1.8, 54, 25.4, 14, "s4"); [c.rect(1.8, y, 25.4, T, "s3") for y in np.arange(55, 68, 1.4)]; c.rect(1.8, 52.6, 25.4, 1.4, "s5"); c.rect(3.2, 27, 1.2, 16, "o3"); c.rect(3.2, 27, T, 16, "o5"); c.rect(8, 12, 13, 7, "s6"); c.text("営業中", 14.5, 15.5, 3.6, "r2", None, "min"); c.edge(8, 12, 13, 7, "s6", "w3", T); c.rect(14.3, 9.4, T, 2.6, "k0"); c.save("rb_door", .5)
    c = Canvas(16, 40, "s6", 2122); m = np.zeros_like(c.a, bool); yy, xx = np.mgrid[0:120, 0:48]; q = ((yy / 120 * 40 + xx / 48 * 16) % 16); c.a[q < 4] = STEP["r3"]; c.a[(q >= 8) & (q < 12)] = STEP["b3"]; c.g[:] = 120; c.save("rb_pole", .2)      # 도는 기둥. 가로가 둘레
    c = Canvas(20, 62, "w1", 2123); plank(c, 0, 0, 20, 62, "w", 1, 20); c.edge(0, 0, 20, 62, "w3", "k0", T * 2); [c.text(q, 10, 9 + i * 13, 12, "s6", None, "min", bold=1) for i, q in enumerate("囲碁")]; [c.text(q, 10, 37 + i * 11, 9.6, "o4", None, "min", bold=1) for i, q in enumerate("烏鷺")]; c.ring(6, 57.6, 2.2, "k0", "k0"); c.ring(13.6, 57.6, 2.2, "s5", "s6"); c.save("rb_gosign")
    c = Canvas(30, 12, "s6", 2124); c.text("碁会所  二階へ", 15, 4.4, 3.8, "k1", None, "min"); c.text("初めての方も どうぞ", 15, 9, 2.4, "k2", None, "min"); c.edge(0, 0, 30, 12, "s5", "w3", T); c.fade(0, 0, 30, 12, -1, .1, .3); c.save("rb_upsign", .5)
    c = Canvas(26, 40, None, 2125); c.edge(0, 0, 26, 40, "s5", "s2", 1.2); c.rect(12.4, 0, 1.2, 40, "s4"); c.rect(1.2, 26, 23.6, 1, "s4"); c.save("rb_sash", .4)      # 이층의 쇠창틀


def barber_goods():
    c = Canvas(40, 29, "w1", 2130); c.edge(0, 0, 40, 29, "w4", "k0", 1.6)
    for i, k in enumerate(("短髪", "七三", "刈上", "角刈")):                                # 머리 모양 그림 넷
        x = 2.6 + (i % 4) * 8.9; c.rect(x, 2.6, 8, 23.6, "s5"); c.rect(x + 1, 17, 6, 7, ("b2", "g2", "w3", "s2")[i]); c.rect(x + 3, 14.6, 2, 3, "w5"); m = shape(c, [(x + 1.8, 6), (x + 6.2, 6), (x + 6.4, 11), (x + 5.2, 15), (x + 2.8, 15), (x + 1.6, 11)]); c.a[m] = STEP["w6"]; h = shape(c, [(x + 1.3, 10), (x + 1.2, 6), (x + 2.4, 3.8), (x + 5.8, 3.6), (x + 6.9, 6), (x + 6.7, 10), (x + 6, 7.2), ((x + 2.4) if i % 2 else (x + 4.6), 6.4), (x + 2, 7.4)]); c.a[h] = STEP["k1"]; c.rect(x + 2.6, 9.8, .8, T, "k0"); c.rect(x + 4.7, 9.8, .8, T, "k0"); c.rect(x + 3.4, 13, 1.2, T, "r2"); c.text(k, x + 4, 25, 2, "k1", None, "min")
    c.fade(0, 0, 40, 29, -1, .1, .3); c.save("rb_styles", .5)
    c = Canvas(26, 36, "t1", 2131); c.edge(0, 0, 26, 36, "w4", "k0", T * 3); c.text("料金表", 13, 4.6, 4.4, "o5", None, "min"); [c.text(a, 8, 11 + i * 4.8, 2.8, "s6", None, "min") or c.text(b, 20, 11 + i * 4.8, 2.6, "s5", None, "min") or c.rect(12.6, 11 + i * 4.8, 3, T, "s3") for i, (a, b) in enumerate((("調髪", "三千"), ("丸刈", "千八百"), ("顔剃", "千五百"), ("洗髪", "五百"), ("学生", "二千")))]; c.save("rb_price", .4)
    for n, (k, w) in enumerate((("o3", "香"), ("t3", "髪"), ("b3", "化"), ("s5", "粉"), ("r2", "油"))): c = Canvas(5, 13, None, 2132 + n); c.turned(2.5, 0, [(0, .9), (1.6, 1), (1.8, .7), (3.4, .8), (5, 2.1), (12, 2.2), (12.8, 2)], k[0], int(k[1]), 40); c.rect(.7, 6.4, 3.6, 3.8, "s6"); c.text(w, 2.5, 8.2, 2.8, "k1", None, "min"); c.save(f"rb_bottle{n}", .3)
    c = Canvas(18, 22, "s5", 2140); c.edge(0, 0, 18, 22, "s6", "s2", T * 2); c.rect(2, 3, 14, 13, "k1"); [c.rect(3, 5 + j * 3.8, 12, 2.8, "s6", 60) or c.rect(3, 5 + j * 3.8, 12, T, "s5") or [c.ring(4.4 + i * 3, 6.4 + j * 3.8, 1.2, "s5", "s6", 60) for i in range(4)] for j in range(3)]; c.rect(2, 3, T, 13, "s6"); c.ring(15, 19, 1, "r3", "r4", 200); c.text("蒸しタオル", 7, 19, 2, "r2"); c.save("rb_steamer", .4)      # 수건 찜기
    c = Canvas(14, 12, "s4", 2141); c.edge(0, 0, 14, 12, "s6", "s2", T * 2); c.rect(1.4, 2, 11.2, 8, "v2", 200); c.light(1.4, 2, 11.2, 8, 170); [c.rect(x, 3 + (x % 3) * .4, .8, 6, "v5", 200) or c.rect(x, 7.6, 1.2, 1.4, "k1", 60) for x in (3, 5, 7, 9, 11)]; c.save("rb_uv", .3)      # 가위 소독기
    c = Canvas(17, 24, "s6", 2142); [c.rect(1 + (i % 4) * 4, 3 + (i // 4) * 1.2, 3.2, T, "s3") for i in range(60)]; c.rect(1, .7, 9, 1.6, "k1"); c.rect(9, 10, 7, 6, "s4"); c.rect(10, 11, 5, 4, "k2"); c.save("rb_paper", .5)
    c = Canvas(20, 27, None, 2143); [c.rect(1 + (i % 2) * 9.4, 1 + (i // 2) * 8.6, 8.4, 8, k) or c.rect(1.6 + (i % 2) * 9.4, 1.6 + (i // 2) * 8.6, 7.2, 1.8, "s6") or c.ring(5.4 + (i % 2) * 9.4, 6.4 + (i // 2) * 8.6, 1.4, "w5", "w6") for i, k in enumerate(("r2", "b3", "o3", "t2", "v2", "g3"))]; c.save("rb_mags", .5)
    c = Canvas(24, 14, "s6", 2144); c.light(0, 2, 24, 10, 235); c.rect(0, 0, 24, 1.6, "s5", 0); c.rect(0, 12.4, 24, 1.6, "s4", 0); c.rect(0, 0, 1, 14, "s5", 0); c.save("rb_tube", .1)                                         # 형광등
    c = Canvas(16, 16, None, 2145); c.ring(8, 8, 7.6, "s4", "s6"); c.ring(8, 8, 6.6, "s5", None, None, T); [c.rect(8 + 5.6 * math.sin(a) - .3, 8 - 5.6 * math.cos(a) - .3, T * (2 if i % 3 else 3), T * (2 if i % 3 else 3), "k1") for i, a in enumerate(np.arange(0, math.tau, math.pi / 6))]; c.line(8, 8, 10.6, 10.4, "k0", None, T * 3); c.line(8, 8, 9.6, 13, "k0", None, T * 2); c.ring(8, 8, .8, "r2", "r3"); c.save("rb_clock", .3)
    c = Canvas(48, 48, "k0", 2146, scale=6)                                                  # 거울에 되튄 볕. 창틀이 비스듬히 늘어나 있다
    for y in np.arange(4, 44, S6):
        o = (y - 24) * .34
        for x0, x1 in ((7, 22.4), (24, 40)): c.rect(x0 + o, y, x1 - x0, S6, "s6" if 13 < y < 35 or (y * 6 % 3 < 1.4) else "k0")
    for i in range(4): c.fade(0, 34, 48, 10, -2, 0, .5)
    [c.rect(12 + i * 7, 27 - (i % 2), 1.6, 4, "k1") for i in range(4)]; c.save("rb_glint", 0)
    c = Canvas(16, 24, "s6", 2147); [c.shift(0, y, 16, T, -1) for y in np.arange(1, 24, 2.4)]; c.rect(0, 19, 16, 1, "b3"); c.rect(0, 20.6, 16, T, "b3"); c.fade(8, 0, 8, 24, -1, 0, .7, across=True); c.save("rb_towel", .8); c = Canvas(24, 24, "g3", 2148); [c.shift(x, 0, 1.4, 24, -1) for x in range(0, 24, 3)]; rub(c, 12, 12, 9, 9, 40, 1); c.edge(0, 0, 24, 24, "g4", "k0", T * 2); c.save("rb_bench", .8)
    c = Canvas(8, 14, None, 2149); [c.rect(1 + i * 1.6, 1 + (i * 5 % 4) * .6, .7, 7, k) for i, k in enumerate(("k1", "s5", "o3", "k0"))]; c.turned(4, 6, [(0, 3), (7, 2.8), (7.8, 2.4)], "b", 4, 60); c.save("rb_combs", .3)


def go_goods():
    c = Canvas(13.5, 14.4, "o4", 2160, scale=9); [c.shift(c.d.uniform(-2, 12), y, c.d.uniform(2, 8), S9, c.d.choice([1, -1, 0, 0, 0])) for y in np.arange(0, 14.4, S9 * 2)]      # 바둑판 열아홉 줄
    for i in range(19): c.rect(.9 + i * .65, .9, S9, 12.6, "w1"); c.rect(.9, .9 + i * .70, 11.7 + S9, S9, "w1")
    [c.rect(.9 + i * .65 - S9, .9 + j * .7 - S9, S9 * 3, S9 * 3, "w1") for i in (3, 9, 15) for j in (3, 9, 15)]; c.edge(0, 0, 13.5, 14.4, "o5", "w3", S9); c.save("rb_goban", .4)
    c = Canvas(8, 8, "k1", 2161); c.rect(2, 2, 2, T, "k3"); c.save("rb_black", .3); c = Canvas(8, 8, "s6", 2162); [c.rect(0, y, 8, T, "s5") for y in (2, 5)]; c.save("rb_white", .3); c = Canvas(12, 8, "w2", 2163); plank(c, 0, 0, 12, 8, "w", 2, 8, False); c.rect(2, 1, T, 6, "w5"); c.save("rb_bowl", .4)
    c = Canvas(96, 24, "w4", 2164); plank(c, 0, 0, 96, 24, "w", 4, 24, False); rub(c, 48, 12, 30, 7, 300, 1); c.save("rb_table"); c = Canvas(24, 24, "b1", 2165); [c.rect(x, y, 1, 1, "b3") for x in range(1, 24, 4) for y in range(1 + x % 8 // 4 * 2, 24, 4)]; rub(c, 12, 12, 9, 9, 40, 1); c.edge(0, 0, 24, 24, "b2", "k0", T * 2); c.save("rb_pad")
    c = Canvas(96, 50, "w2", 2166); plank(c, 0, 0, 96, 50, "w", 2, 50, False); c.edge(0, 0, 96, 50, "w4", "k0", T * 3); names = "青木 磯村 上田 江口 岡本 加地 木下 栗林 小西 坂井 島 杉原 関 高瀬 千葉 津村 寺尾 中谷 西 野口 浜田 平井 深見 堀 前川 水谷 村瀬 森下 安井 吉岡".split()      # 급과 단이 적힌 이름표
    for j, dan in enumerate(("六段", "五段", "四段", "三段", "二段", "初段", "一級", "二級", "三級")):
        y = 0; x = 4 + j * 10.2; c.rect(x - 1.4, 2, 8, 4.6, "s6"); c.text(dan, x + 2.6, 4.4, 3, "r2", None, "min")
        for i in range(min(6, 2 + (j * 5 + 3) % 4 + j // 3)): xx, yy = x - 1.4 + (i % 2) * 4.2, 8.4 + (i // 2) * 13.4; c.rect(xx, yy, 3.6, 12.4, c.d.choice(["w5", "w6", "w5", "o4"])); n = names[(j * 7 + i * 3) % len(names)]; [c.text(q, xx + 1.8, yy + 3 + k * 3.4, 2.8, "k1", None, "min") for k, q in enumerate(n)]; c.edge(xx, yy, 3.6, 12.4, "w6", "w3", T); c.rect(xx + 1.5, yy + .5, T, T, "k0")
    c.save("rb_ranks", .5)
    c = Canvas(18, 50, "s5", 2167); c.rect(0, 0, 18, 50, "t1"); c.rect(2, 7, 14, 34, "s6"); [c.text(q, 9, 16 + i * 14, 11, "k0", None, "min", bold=1) for i, q in enumerate("坐隠")]; c.rect(11.6, 35, 2, 2.6, "r3"); c.rect(0, 0, 18, 1.4, "w2"); c.rect(-1, 48.6, 20, 1.4, "w2"); c.save("rb_scroll", .6)
    c = Canvas(10, 24, "s6", 2168); [c.text(q, 5, 3.8 + i * 5.2, 4.4, "k1", None, "min") for i, q in enumerate("待った無")]; c.edge(0, 0, 10, 24, None, "w4", T); c.fade(0, 0, 10, 24, -1, .4, .2); c.save("rb_rule", .5)
    c = Canvas(12, 12, None, 2169); c.turned(6, 3, [(0, 1.4), (1, 3.4), (4, 5), (7, 4.8), (8, 4)], "s", 3); c.ring(6, 3.4, 3.2, "k1", None, None, T * 2); c.rect(10, 5, 2, 1, "s3"); c.save("rb_kettle", .4); c = Canvas(8, 5, "b4", 2170); c.rect(0, 0, 8, T, "s6"); [c.rect(x, 1, T, 3, "b2") for x in np.arange(0, 8, 1.6)]; c.save("rb_cup", .3)
    c = Canvas(20, 13, None, 2171); c.turned(10, 0, [(0, .7), (1.2, 1), (1.6, 3), (5, 8.6), (6.6, 9.4), (7.4, 9.4)], "t", 2); c.rect(1, 7, 18, 1, "s6", 200); c.ring(10, 8.4, 2.2, "o5", "o5", 240); c.save("rb_shade", .3)      # 바둑판 위의 초록 갓등
    c = Canvas(28, 34, "w2", 2172); plank(c, 0, 0, 28, 34, "w", 2, 9, False); [c.rect(1.4, y, 25.2, 9, "k0") for y in (1.6, 12, 22.6)]; [c.rect(2 + i * 2.1, y + 9 - h, 1.8, h, c.d.choice(["r2", "t2", "b2", "s5", "o3", "w4"])) or c.rect(2 + i * 2.1, y + 10 - h, 1.8, T, "s6") for y in (1.6, 12, 22.6) for i in range(11) for h in (c.d.uniform(6, 8),)]; c.save("rb_books", .6)


# ---- 사람
CAPE = dict(cape="dcd8cc", towel="ece6d8", comb="2a2422", steel="c4c4bc", paper="d8d0bc", fan="c8b080", tea="8fa0a0", black="1c1a1c", white="e8e2d2")
def caped(f, ends, face): f.stack(V(0, .52, .10), V(0, .99, -.02), [(0, .30, .30), (.45, .27, .24), (.8, .20, .15), (1, .075, .075)], "cape", .5, 6)
def trim(t):
    """빗으로 떠서 가위로 자르고, 한 걸음 물러나 거울로 좌우를 맞춰 본다"""
    look = keys(t, (0, 0), (.62, 0), (.68, 1), (.84, 1), (.90, 0)); s = (1 - look) * abs(S_(t, 18)); p = math.floor(t * 9) / 9; a = (1 - look) * .06 * math.sin(p * 37)
    def tools(f, ends, face):
        b, c = ends[0][0], ends[1][0]; f.limb(b, b + V(.10, .03, .05), .010, .008, "comb", push=.05); f.limb(c, c + V(-.07, .03 + .02 * s, .06), .006, .004, "steel", push=.05); f.limb(c, c + V(-.07, .03 - .02 * s, .07), .006, .004, "steel", push=.05)
    return dict(hip=(.03 * S_(t), .92, -.10 * look), lean=.12 - .10 * look, nod=.26 - .12 * look, look=a * 2 + .3 * look * S_(t, 5), hands=((-.13 + a - .06 * look, 1.30 - .30 * look, .34 - .10 * look), (.12 + a + .04 * look, 1.31 + .012 * s - .32 * look, .35 - .12 * look)), hold=[tools], blink=.70 < t < .72, pole=(1., -.4, -.2))
def sit_still(t):
    """가운을 두르고 얌전히 앉아 눈만 굴린다. 조금씩 졸음이 온다"""
    z = keys(t, (0, 0), (.50, 0), (.64, 1), (.78, .8), (.80, 0)); return dict(sit=1, hip=(0, .56, -.06), feet=((-.10, .24, .36), (.10, .24, .36)), lean=-.06, nod=.06 + .20 * z, look=.12 * S_(t, 2) * (1 - z), hands=((-.10, .74, .16), (.10, .74, .16)), hold=[caped], blink=z > .3 or .2 < t < .22)
def steamed(t):
    """의자를 눕히고 뜨거운 수건을 얼굴에 얹었다. 숨만 오르내린다"""
    b = .008 * S_(t, 2)
    def hot(f, ends, face): caped(f, ends, face); f.limb(face(-.06, .34, .09), face(.06, .34, .09), .055, .055, "towel", push=.04); f.limb(face(-.06, .50, .09), face(.06, .50, .09), .05, .05, "towel", push=.04)
    return dict(sit=1, hip=(0, .56, .02), feet=((-.10, .30, .46), (.10, .30, .46)), lean=-.66, nod=-.62, hands=((-.10, .76 + b, .10), (.10, .76 + b, .10)), hold=[hot], blink=True)
def news(t):
    """신문을 펴 들고 읽다가 한 장 넘기고, 신문 너머로 의자가 비었는지 본다"""
    o = keys(t, (0, 0), (.30, 0), (.38, 1), (.46, 0)); u = keys(t, (0, 0), (.66, 0), (.72, 1), (.86, 1), (.92, 0))
    def sheet(f, ends, face): a, b = ends[0][0], ends[1][0]; m = (a + b) / 2; [f.stack(p + V(0, -.19, .02), p + V(0, .16, .05), [(0, abs(b[0] - a[0]) / 4 + .02, .006), (1, abs(b[0] - a[0]) / 4 + .02, .006)], "paper", push=.03) for p in ((a * 3 + b) / 4 + V(0, 0, .02), (a + b * 3) / 4 + V(0, 0, .02))]
    return dict(sit=1, hip=(0, .46, -.06), feet=((-.12, .07, .30), (.10, .07, .22)), lean=.10, nod=.22 - .22 * u, look=.35 * u, hands=((-.22 + .14 * o, .80 - .10 * u, .30), (.22, .80 - .10 * u, .30)), hold=[sheet], blink=.20 < t < .22 or .60 < t < .62, pole=(1., -.5, 0))
GO = dict(sit=1, hip=(0, .47, -.10), feet=((-.12, .07, .20), (.12, .07, .16)))
def place(t):
    """통에서 돌을 하나 집어 허공에서 잠깐 멈췄다가 딱 놓고, 손을 거두고 다시 판을 들여다본다"""
    g = keys(t, (0, 0), (.30, 0), (.36, 1), (.42, 0)); u = keys(t, (0, 0), (.38, 0), (.44, .8), (.48, .8), (.50, 1), (.54, 1), (.62, 0)); d = keys(t, (0, 0), (.46, 0), (.50, 1), (.54, 1), (.60, 0))
    def stone(f, ends, face):
        if .37 < t < .50: q = ends[1][0]; f.limb(q + V(-.02, -.02, .05), q + V(-.02, -.02, .055), .014, .014, STONE[0], push=.06)
    return dict(GO, lean=.24 + .08 * u, nod=.34, look=.06 * S_(t, 2), hands=((-.20, .74, .24), (.22 - .18 * u, .78 + .10 * u - .10 * d - .03 * g, .22 + .26 * u)), hold=[stone], blink=.12 < t < .14 or .80 < t < .82, pole=(.9, -.5, -.1))
STONE = ["black"]
def place_white(t): STONE[0] = "white"; return place(t)
def place_black(t): STONE[0] = "black"; return place(t)
def ponder(t):
    """턱을 괴고 판을 노려보며 부채를 접었다 편다"""
    w = S_(t, 6) * keys(t, (0, 1), (.5, 1), (.56, 0), (.9, 0), (1, 1))
    def fan(f, ends, face): b = ends[0][0]; m = b + V(.02, .07, .08); f.stack(b, m + V(.02 * w, .06, .03), [(0, .012, .006), (.5, .06, .006), (1, .10, .006)], "fan", push=.03)
    return dict(GO, lean=.30, nod=.26 + .05 * S_(t), look=.08 * S_(t, 2), hands=((-.16, .84 + .02 * w, .24 + .02 * w), (.05, .93, .22)), hold=[fan], blink=.40 < t < .43 or .74 < t < .76, pole=(1., -.6, -.1))
def watch(t):
    """뒷짐을 지고 어깨너머로 판을 보다가 고개를 갸웃하고 차를 한 모금 마신다"""
    u = keys(t, (0, 0), (.60, 0), (.68, 1), (.80, 1), (.88, 0))
    def cup(f, ends, face): q = ends[1][0]; f.stack(q + V(-.02, -.04, .04), q + V(-.02, .04, .04), [(0, .026, .026), (1, .034, .034)], "tea", push=.03)
    return dict(hip=(.02 * S_(t), .90, 0), lean=.12, nod=.36 - .40 * u, look=.16 * keys(t, (0, 0), (.2, 0), (.28, 1), (.44, 1), (.52, 0)), hands=((-.10, .92, -.14), (.14 - .08 * u, 1.04 + .30 * u, .24 - .05 * u)), hold=[cup], blink=.30 < t < .33 or .70 < t < .76)


CAST = {
    "snipper": dict(colors=C("d09a76", "8a857c", "cfd6d0", "3a3c42", "26221f", over="dcdfd6", **CAPE), top="shirt", low="pants", over="jacket", hair="side", old=1, fat=1.04, seed=141),
    "shorn": dict(colors=C("d8a582", "33291f", "d8d8d0", "34383f", "2a2420", **CAPE), top="shirt", low="pants", hair="short", seed=142),
    "steamy": dict(colors=C("cf9a78", "2c2624", "8a8f94", "3a3a40", "2a2624", **CAPE), top="shirt", low="pants", hair="short", fat=1.10, seed=143),
    "waiter_": dict(colors=C("d29c78", "4a4038", "6a5a48", "4a4c52", "3a2e28", over="5a5e50", **CAPE), top="knit", low="pants", over="jacket", hair="side", seed=144),
    "igo_a": dict(colors=C("cc9874", "9a958c", "5a6058", "3e3c40", "2e2826", over="6e6450", **CAPE), top="shirt", low="pants", over="jacket", hair="short", old=1, seed=145),
    "igo_b": dict(colors=C("d8a480", "2a2422", "b8b4a6", "33363e", "2a2422", over="4a3a34", **CAPE), top="shirt", low="pants", over="jacket", hair="side", seed=146),
    "igo_c": dict(colors=C("dba888", "b4aea4", "7a4a44", "4a464c", "3a302c", **CAPE), top="knit", low="pants", hair="bun", fem=True, old=1, tall=.92, seed=147),
    "igo_d": dict(colors=C("cf9a76", "3a322c", "4c5a64", "3a3a3e", "2c2624", **CAPE), top="knit", low="pants", hair="buzz", fat=1.12, belly=.03, seed=148),
    "igo_e": dict(colors=C("cc9672", "a8a29a", "8c8872", "44423f", "2e2826", over="5c5648", **CAPE), top="shirt", low="pants", over="jacket", hair="short", old=1, tall=.96, seed=149),
    "igo_f": dict(colors=C("d6a27e", "2c2523", "5a4a40", "3a3e46", "2c2624", over="3e4a48", **CAPE), top="shirt", low="pants", over="jacket", hair="side", beard=1, seed=150),
}
CLIPS = {"snipper_trim": ("snipper", trim, 80, 10, 16), "shorn_sit": ("shorn", sit_still, 48, 6, 16), "steamy_rest": ("steamy", steamed, 16, 4, 16), "waiter__news": ("waiter_", news, 72, 7, 16), "igo_a_black": ("igo_a", place_black, 64, 8, 16), "igo_b_white": ("igo_b", place_white, 64, 8, 16), "igo_c_black": ("igo_c", place_black, 64, 8, 16), "igo_f_think": ("igo_f", ponder, 56, 7, 16), "igo_d_white": ("igo_d", place_white, 64, 8, 16), "igo_e_watch": ("igo_e", watch, 72, 7, 16)}


def draw(): surfaces(); fronts(); barber_goods(); go_goods()
