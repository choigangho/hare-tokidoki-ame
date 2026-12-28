"""오락실 流星 과 위층 撞球場 白球 의 그림. 푸르스름한 잔타일을 바른 육십 년대 이층집이고, 이층의 긴 창에 금박 글자가 있다.
아래는 불을 낮춘 옛 오락실(상처럼 생긴 오락기, 세워 둔 오락기, 핀볼, 동전 바꾸는 창구), 위는 초록 천을 깐 네 알 당구대 하나가 놓인 조용한 방이다.
기계 이름과 놀이는 모두 지어냈다. 당구공과 핀볼 공은 여기서 미리 굴려 본 길을 적어 두고(gm_rolls.json) 그대로 구른다."""
import json
import math
import random

import numpy as np
from brush import CLEAR, STEP, Canvas, HUSH, ART
from own.clock import shape
from parts import mortar
from people import C, S_, V, keys, walk
from ramen import T, plank
from uta import rub

for names, how in (("tiles", (.45, .95, .75)), ("wood", (.4, 1., .95)), ("dark", (.4, .9, .9)), ("teal", (.55, .9, .8)), ("wall", (.55, .95, .85)), ("lino", (.45, .9, .8)), ("ceil", (.5, .9, .8)), ("plank", (.4, .95, .9)), ("cloth", (.4, .95, .85)), ("stone", (.4, .95, .8)), ("concrete", (.5, .95, .8)), ("shroud", (.5, .9, .75))):
    HUSH["gm_" + names] = how
S6 = 1 / 6


def surfaces():
    c = Canvas(96, 96, "k2", 2401, scale=6)                                              # 푸르스름한 유약 잔타일
    for y in np.arange(0, 96, 2):
        for x in np.arange(0, 96, 2):
            k = c.d.choice(["t3", "t3", "t2", "b3", "t4", "s3"]); c.rect(x + S6, y + S6, 2 - S6 * 2, 2 - S6 * 2, k); c.rect(x + S6, y + S6, 1.2, S6, "s5" if c.d.random() < .3 else "t4")
            if c.d.random() < .010: c.rect(x, y, 2, 2, "k3")
    c.drips(0, 0, 96, 40, 40); c.save("gm_tiles")
    c = Canvas(96, 48, "w4", 2402); plank(c, 0, 0, 96, 48, "w", 3, 12, False); c.save("gm_wood"); c = Canvas(96, 48, "w2", 2403); plank(c, 0, 0, 96, 48, "w", 2, 12, False); c.save("gm_dark")
    for n, (name, k, dark) in enumerate((("teal", "t2", 1), ("wall", "g3", 1))):
        c = Canvas(96, 96, k, 2404 + n)
        [c.fade(c.d.uniform(-10, 80), c.d.uniform(0, 80), c.d.uniform(20, 44), c.d.uniform(16, 40), c.d.choice([-1, 1, -1]), .4, .1) for _ in range(12)]
        c.rect(0, 60, 96, 36, "w2"); plank(c, 0, 61, 96, 35, "w", 2, 12); c.rect(0, 59.4, 96, 1.6, "w3"); c.rect(0, 59.4, 96, T, "w5"); c.drips(0, 0, 96, 16, 24); c.save("gm_" + name)
    c = Canvas(64, 64, "g2", 2406)                                                        # 닳은 바둑판 리놀륨
    for x in range(0, 64, 8):
        for y in range(0, 64, 8): k = "g2" if (x + y) % 16 else "w5"; c.rect(x, y, 8, 8, k); [c.shift(x + c.d.uniform(0, 6), y + c.d.uniform(0, 7), c.d.uniform(1, 3), T, c.d.choice([1, -1])) for _ in range(4)]; c.edge(x, y, 8, 8, None, "k1", T)
    [rub(c, c.d.uniform(8, 56), c.d.uniform(8, 56), 9, 8, 110, 1) for _ in range(4)]; c.save("gm_lino")
    c = Canvas(64, 64, "k3", 2407)                                                        # 담배 연기에 그을린 구멍 난 천장판
    for x in range(0, 64, 16):
        for y in range(0, 64, 16): c.edge(x, y, 16, 16, "k4", "k1", T); [c.rect(x + i, y + j, T, T, "k1") for i in range(2, 15, 2) for j in range(2, 15, 2)]
    c.save("gm_ceil"); c = Canvas(96, 96, "w3", 2408); plank(c, 0, 0, 96, 96, "w", 3, 6); [rub(c, c.d.uniform(10, 86), c.d.uniform(10, 86), 10, 9, 120, 1) for _ in range(4)]; c.save("gm_plank")
    c = Canvas(64, 64, "g3", 2409, scale=6); [c.rect(c.d.uniform(0, 64), c.d.uniform(0, 64), S6 * c.d.choice([1, 2]), S6, c.d.choice(["g2", "g4"])) for _ in range(5200)]; c.save("gm_cloth", .6)
    c = Canvas(48, 48, "s3", 2410, scale=6); [c.rect(c.d.uniform(0, 48), c.d.uniform(0, 48), S6 * c.d.choice([1, 2, 3, 4]), S6 * c.d.choice([1, 2]), c.d.choice(["s1", "s5", "w4", "s2", "k2"])) for _ in range(3000)]; c.save("gm_stone", .6)      # 돌 조각을 섞어 간 계단
    c = Canvas(64, 64, "s4", 2411); mortar(c, 0, 0, 64, 64, "s", 3); c.drips(0, 0, 64, 14, 40); c.save("gm_concrete")
    c = Canvas(48, 48, "w4", 2419); [c.fade(x, 0, c.d.uniform(3, 8), 48, c.d.choice([-1, 1]), .8, .3, True) for x in np.arange(0, 46, 4.5)]; [c.shift(0, y, 48, T, -1) for y in np.arange(0, 48, 2)]; c.drips(0, 0, 48, 10, 16); c.save("gm_shroud")
    c = Canvas(16, 16, "k1", 2412); c.specks(0, 0, 16, 16, 24, 1); c.save("gm_iron", .5); c = Canvas(16, 16, "o3", 2413); c.rect(3, 0, 1.4, 16, "o5"); c.rect(10, 0, 2, 16, "o2"); c.save("gm_brass", .4)
    c = Canvas(16, 16, "s4", 2414); c.rect(2, 0, 1, 16, "s6"); c.rect(8, 0, 3, 16, "s3"); c.save("gm_steel", .4); c = Canvas(16, 16, "r2", 2415); c.specks(0, 0, 16, 16, 20, 1); c.edge(0, 0, 16, 16, "r3", "r1", T); c.save("gm_seat", .4); c = Canvas(16, 16, "s6", 2416); c.save("gm_white", .3); c = Canvas(8, 8, "o5", 2418); c.rect(0, 0, 8, 8, "o5", 255); c.save("gm_bulb", .1)
    c = Canvas(35, 72, "w2", 2417); plank(c, 0, 0, 35, 72, "w", 2, 8); c.edge(0, 0, 35, 72, "w4", "k0", T * 2); c.rect(4, 4, 27, 50, None); c.rect(4, 57, 27, 11, "o2"); c.edge(4, 57, 27, 11, "o4", "o1", T); [c.shift(c.d.uniform(4, 28), c.d.uniform(57, 67), c.d.uniform(1, 4), T, c.d.choice([1, -1])) for _ in range(20)]; c.rect(27, 30, 2, 14, "o3"); c.rect(27, 30, T, 14, "o6"); c.save("gm_door")


def fronts():
    c = Canvas(118, 17, "k1", 2420); c.edge(0, 0, 118, 17, "s4", "k0", T * 3); c.rect(3, 3, 112, 11, "b1"); c.text("ゲームコーナー", 34, 8.6, 6.6, "s5", None, "go"); c.text("流", 80, 8.6, 12, "o5", 40, "min", bold=1); c.text("星", 97, 8.6, 12, "o5", 40, "min", bold=1)
    [c.rect(66 - i * 1.7, 4.4 + i * .5, 1.7, T, "o4", 60 - i * 9) for i in range(6)]; c.save("gm_name", .6)
    c = Canvas(15, 58, "g2", 2421); c.edge(0, 0, 15, 58, "o4", "o2", T * 3); c.text("撞球場", 7.5, 21, 10.6, "s6", None, "min", down=True, bold=1); c.ring(7.5, 44, 3, "s6", "s6"); c.ring(6.6, 43, .8, "s6", "s6"); c.text("白球", 7.5, 52, 4.6, "o5", None, "min"); c.save("gm_blade", .6)
    for n, ch in enumerate("撞球白球"):                                                      # 유리에 붙인 금박 글자
        c = Canvas(24, 26, None, 2422 + n); c.text(ch, 12, 13, 21, "o4", 26, "min", bold=1); m = c.a[..., 3] > 0 if c.a.ndim == 3 else c.a != CLEAR; c.a[m & (np.random.default_rng(n).random(m.shape) < .10)] = CLEAR if c.a.ndim == 2 else 0; c.save(f"gm_gilt{n}", .4)
    c = Canvas(26, 34, "s6", 2426); c.rect(0, 0, 26, 9, "g2"); c.text("二階", 13, 4.6, 5, "s6", None, "min", bold=1); c.text("四ツ玉", 13, 15, 5.4, "k1", None, "min", bold=1); c.text("一時間", 9, 23, 3, "k1", None, "min"); c.text("百八十円", 13, 28.4, 3.8, "r2", None, "min"); c.edge(0, 0, 26, 34, "w5", "w3", T); c.save("gm_price", .5)
    c = Canvas(24, 32, "b1", 2427); [c.rect(c.d.uniform(0, 24), c.d.uniform(0, 24), T, T, "s6", 40) for _ in range(40)]; [c.rect(5 + i * 1.6, 5 + i * 1.6, 1.8, 1.2, ("o3", "o4", "o5", "o5", "s6")[i]) for i in range(5)]; c.ring(14, 14, 2, "s6", "o6"); m = shape(c, [(0, 24), (8, 19), (14, 23), (20, 18), (24, 22), (24, 32), (0, 32)]); c.a[m] = STEP["k1"]; c.text("流れ星", 12, 27, 5.4, "o5", None, "min", bold=1); c.edge(0, 0, 24, 32, "w5", "w4", T); c.save("gm_poster0", .5)
    c = Canvas(24, 32, "t3", 2428); c.rect(0, 0, 24, 11, "o4"); c.ring(17, 5, 2.6, "s6", "r3"); m = shape(c, [(5, 11), (15, 11), (13, 14), (7, 14)]); c.a[m] = STEP["w2"]; c.line(12, 9, 17, 4, "k1", None, T); c.line(17, 4, 17, 21, "s6", None, T); m = shape(c, [(13, 23), (18, 21), (21, 23), (18, 25)]); c.a[m] = STEP["s6"]; c.text("夜釣り", 12, 28.4, 5.4, "s6", None, "min", bold=1); c.edge(0, 0, 24, 32, "w5", "w4", T); c.save("gm_poster1", .5)


def machines():
    for n, (k, words) in enumerate((("b2", "流れ星"), ("r2", "夜釣り"), ("o3", "石くずし"), ("g2", "下り坂"))):
        c = Canvas(21, 6, f"k1", 2430 + n, scale=6); c.rect(.4, .4, 20.2, 5.2, f"{k[0]}{int(k[1]) + 1}", 150); [c.rect(c.d.uniform(0, 20), c.d.uniform(.5, 5), c.d.uniform(1, 5), S6, f"{k[0]}{int(k[1]) + 2}", 150) for _ in range(8)]; c.text(words, 10.5, 3.1, 3.8, "s6", 220, "go"); c.save(f"gm_marquee{n}", .3)
        c = Canvas(24, 58, k, 2434 + n, scale=6)                                            # 오락기 옆판의 그림
        [c.shift(c.d.uniform(0, 22), c.d.uniform(0, 58), c.d.uniform(.5, 5), S6, c.d.choice([1, -1])) for _ in range(120)]
        for i in range(3): m = shape(c, [(0, 40 - i * 4), (24, 14 - i * 4), (24, 16.4 - i * 4), (0, 42.4 - i * 4)]); c.a[m] = STEP[("s6", "o4", f"{k[0]}{max(0, int(k[1]) - 1)}")[i]]
        c.fade(0, 40, 24, 18, -1, 0, .7); c.save(f"gm_flank{n}", .4)
        c = Canvas(20, 9, "k1", 2438 + n, scale=6); c.edge(0, 0, 20, 9, "k3", "k0", S6); c.rect(1, 1, 18, S6 * 2, k); c.ring(5, 5, 1.5, "k0", "k2"); [c.ring(11 + i * 3, 4.6 + (i % 2) * .7, .95, "k0", ("r3", "o4", "s6")[i], 30) for i in range(3)]; [c.shift(c.d.uniform(0, 19), c.d.uniform(3, 8), c.d.uniform(.2, 1.6), S6, 1) for _ in range(20)]; c.save(f"gm_panel{n}", .3)
        c = Canvas(9, 5.8, "k0", 2442 + n, scale=6); c.rect(0, 0, 9, 5.8, "k0", 200); c.save(f"gm_screen{n}", .1)
    c = Canvas(20, 22, "k2", 2446, scale=6); c.edge(0, 0, 20, 22, "k3", "k0", S6 * 2); c.rect(6, 4, 8, 9, "s3"); c.edge(6, 4, 8, 9, "s6", "s1", S6); [c.rect(7.4 + i * 3.6, 5.4, 1.2, 2.2, "k0") or c.rect(7.8 + i * 3.6, 5.8, S6 * 2, 1.4, "r4", 160) for i in range(2)]; c.text("10円", 10, 9.4, 2, "k1"); c.rect(7.4, 11, 5.2, 1.4, "k0"); c.save("gm_coin", .4)
    c = Canvas(18, 33, "b1", 2447, scale=6)                                                   # 핀볼 판
    [c.rect(c.d.uniform(0, 18), c.d.uniform(0, 33), S6, S6, "s6", 60) for _ in range(90)]; m = shape(c, [(0, 26), (5, 20), (9, 24), (13, 19), (18, 25), (18, 33), (0, 33)]); c.a[m] = STEP["g1"]; [c.ring(9, 9, r, k, None, None, .4) for r, k in ((8, "b3"), (6.6, "t3"))]
    for x, y in ((3, 16), (15, 16), (9, 18), (6, 21), (12, 21)): c.ring(x, y, .8, "o3", "o4", 120)
    c.text("銀河", 9, 26.4, 3.6, "o4", 40, "min"); c.rect(16.6, 6, S6 * 2, 27, "s5"); c.edge(0, 0, 18, 33, "w3", "w2", S6 * 3); c.save("gm_field", .4)
    c = Canvas(20, 18, "k1", 2448, scale=6); c.rect(.6, .6, 18.8, 16.8, "b2", 110); [c.ring(c.d.uniform(1, 19), c.d.uniform(1, 11), c.d.uniform(.2, .7), "s6", "s6", 200) for _ in range(18)]; m = shape(c, [(1, 17), (6, 10), (9, 13), (14, 8), (19, 14), (19, 17)]); c.a[m] = STEP["b0"]; c.text("銀河", 10, 6, 6, "o5", 210, "min"); c.rect(5, 13.6, 10, 2.8, "k0"); c.text("012450", 10, 15, 2.4, "o5", 230); c.save("gm_back", .3)
    c = Canvas(3, 3, None, 2449, scale=6); c.ring(1.5, 1.5, 1.4, "r2", "o4", 90); c.ring(1.5, 1.5, .7, "s6", "s6", 120); c.save("gm_bump", .3); c = Canvas(3, 3, None, 2450, scale=6); c.ring(1.5, 1.5, 1.4, "o5", "o6", 255); c.ring(1.5, 1.5, .7, "s6", "s6", 255); c.save("gm_bumplit", .3)
    c = Canvas(48, 27, "w3", 2451); plank(c, 0, 0, 48, 27, "w", 3, 9, False); c.rect(4, 4, 40, 17, None); c.edge(4, 4, 40, 17, "k1", "w5", T); c.rect(12, 21, 24, 2, "k0"); c.text("両替", 24, 2.2, 3, "o5", None, "min"); c.save("gm_booth", .5)
    c = Canvas(16, 9, "s6", 2452); c.text("百円を十円に", 8, 3, 2.3, "k1"); c.text("いたします", 8, 6.2, 2.3, "r2"); c.edge(0, 0, 16, 9, None, "w4", T); c.save("gm_note", .4)
    c = Canvas(14, 7, None, 2453); c.turned(7, 0, [(0, .8), (1.4, 1), (1.6, 3), (4, 6.2), (5.4, 6.8)], "g", 2); c.ring(7, 5.4, 1.5, "o5", "o5", 230); c.save("gm_lamp", .3)


def parlour():
    for n, k in enumerate(("s6", "r3", "r3", "o5")): c = Canvas(6, 3, k, 2461 + n, scale=6); c.rect(0, 0, 6, .8, f"{k[0]}{min(6, int(k[1]) + 1)}"); c.save(f"gm_ball{n}", .15)
    c = Canvas(8, 2, "w5", 2465, scale=6); [c.rect(0, y, 8, S6, "w4") for y in (.5, 1.2)]; c.save("gm_cue", .3); c = Canvas(8, 2, "r2", 2466, scale=6); [c.rect(x, 0, .5, 2, "o4") for x in (0, 2, 4, 6)]; c.save("gm_butt", .3)
    c = Canvas(40, 40, "s6", 2467); c.rect(0, 0, 40, 40, "w6"); c.text("撞球規則", 20, 5, 5.4, "k1", None, "min"); [c.rect(5, 11 + i * 3.4, c.d.uniform(18, 30), T, "k3") for i in range(7)]; c.text("静粛に", 20, 35, 4.4, "r2", None, "min"); c.edge(0, 0, 40, 40, "w3", "w2", T * 4); c.save("gm_rules", .5)
    c = Canvas(28, 22, "k2", 2468); c.rect(2, 2, 24, 18, "w5"); c.rect(2, 13, 24, 7, "w3"); [c.rect(5 + i * 4.6, 8 + (i % 2), 2.4, 8, "k1") or c.ring(6.2 + i * 4.6, 6.8 + (i % 2), 1.1, "w4", "w4") for i in range(4)]; c.edge(0, 0, 28, 22, "o3", "o1", T * 3); c.save("gm_photo", .5)
    c = Canvas(20, 20, None, 2469); c.ring(10, 10, 9.6, "w3", "s6", None, 1.6); [c.rect(10 + 7 * math.sin(i * math.pi / 6) - .3, 10 - 7 * math.cos(i * math.pi / 6) - .6, .6, 1.2, "k1") for i in range(12)]; c.line(10, 10, 13.6, 7, "k1", None, T * 2); c.line(10, 10, 9, 3.4, "k1", None, T); c.ring(10, 10, .7, "k1", "k1"); c.save("gm_clock", .4)
    c = Canvas(20, 5, "k1", 2470); c.text("白球", 4, 2.5, 3.2, "s6", None, "min"); c.rect(8, 1, T, 3, "o3"); c.text("得点", 14, 2.5, 3.2, "o4", None, "min"); c.edge(0, 0, 20, 5, "o3", "o2", T); c.save("gm_tally", .4)


# ---- 공을 미리 굴려 본다
R, HL, HW = .0327, 1.27, .635
def roll(balls, aim, power):
    """balls (4,2), aim 과 power 는 후보마다. 후보들을 한꺼번에 굴려 자리를 60분의 1초마다 돌려준다"""
    n = len(aim); p = np.repeat(np.asarray(balls)[None], n, 0).astype(float); v = np.zeros_like(p); v[:, 0] = np.stack([np.cos(aim), np.sin(aim)], 1) * power[:, None]
    dt = 1 / 240; out = []; hit = np.zeros((n, 4), bool); clean = np.ones(n, bool)
    for k in range(240 * 11):
        if k % 4 == 0: out.append(p.copy())
        sp = np.linalg.norm(v, axis=2, keepdims=True); v *= np.maximum(0, sp - .22 * dt) / np.maximum(sp, 1e-9); p += v * dt
        for ax, lim in ((0, HW - R), (1, HL - R)):
            o = np.abs(p[..., ax]) > lim; p[..., ax] = np.where(o, np.sign(p[..., ax]) * lim, p[..., ax]); v[..., ax] = np.where(o & (v[..., ax] * p[..., ax] > 0), -v[..., ax] * .80, v[..., ax])
        for i in range(4):
            for j in range(i + 1, 4):
                d = p[:, j] - p[:, i]; l = np.linalg.norm(d, axis=1); m = l < 2 * R
                if not m.any(): continue
                u = d / np.maximum(l, 1e-9)[:, None]; w = ((v[:, i] - v[:, j]) * u).sum(1); g = m & (w > 0); push = (2 * R - l) * .5 * m
                v[:, i] -= u * (w * .96 * g)[:, None]; v[:, j] += u * (w * .96 * g)[:, None]; p[:, i] -= u * push[:, None]; p[:, j] += u * push[:, None]
                if i == 0: hit[:, j] |= m
        if k % 60 == 59 and np.abs(v).max() < 1e-4: break
    return np.array(out), hit


STAND = .93                                                                                   # 흰 공에서 치는 사람의 발까지
def footing(ball, aim):
    """치는 사람이 설 자리. 당구대 바깥이어야 한다"""
    q = ball - np.stack([np.cos(aim), np.sin(aim)], -1) * STAND; return q, (np.maximum(np.abs(q[..., 0]) - .775, np.abs(q[..., 1]) - 1.41) > .10)


def billiards():
    rng = np.random.default_rng(5); balls = np.array([[.20, .88], [0., -.30], [0., -.95], [-.22, .62]]); turns = []; first = balls.copy(); was = None
    def ring(q):                                                                              # 당구대 둘레의 걷는 길 위로 옮긴다
        a, b = 1.12, 1.76; s = max(abs(q[0]) / a, abs(q[1]) / b); return np.array(q) / s
    def path(a, b):
        cs = [np.array(k) for k in ((1.12, 1.76), (-1.12, 1.76), (-1.12, -1.76), (1.12, -1.76))]
        def side(q): return 0 if q[1] > 1.759 else 1 if q[0] < -1.119 else 2 if q[1] < -1.759 else 3
        def go(way):
            i, j = side(a), side(b); pts = [a]
            if i == j and way * ((b - a) @ (cs[(i + 1) % 4] - cs[i])) >= 0: return pts + [b]
            while True:
                pts.append(cs[(i + (1 if way > 0 else 0)) % 4]); i = (i + way) % 4
                if i == j: return pts + [b]
        def size(p): return sum(np.linalg.norm(p[k + 1] - p[k]) for k in range(len(p) - 1))
        return min((go(1), go(-1)), key=size)
    for turn in range(7):
        aim = rng.uniform(0, 2 * math.pi, 1400); power = rng.uniform(1.3, 2.7, 1400); q, ok = footing(balls[0], aim); ok &= np.abs(q[:, 1]) < 2.2; aim, power = aim[ok][:260], power[ok][:260]
        way, hit = roll(balls, aim, power); end = way[-1]
        reach = np.maximum(HW - np.abs(end[:, 0, 0]), 0) < .30; reach |= HL - np.abs(end[:, 0, 1]) < .30; loose = (HW - np.abs(end[:, 0, 0]) > .06) & (HL - np.abs(end[:, 0, 1]) > .06)
        near = np.min(np.linalg.norm(end[:, 1:] - end[:, :1], axis=2), 1); score = 3. * hit[:, 1:3].all(1) + 1.2 * hit[:, 1:].sum(1) + 2. * reach + 2. * loose + (near > .16) - .2 * power
        b = int(np.argmax(score)); foot = footing(balls[0], aim[b])[0]; at = ring(foot); start = ring((-1.12, 1.2)) if was is None else was
        track = way[:, b]; still = np.abs(np.diff(track, axis=0)).max((1, 2)); last = int(np.max(np.nonzero(still > 1e-5)[0])) + 2
        turns.append(dict(path=[[round(float(k), 3) for k in q] for q in path(start, at)], foot=[round(float(k), 3) for k in foot], aim=round(float(aim[b]), 4), good=bool(hit[b, 1:3].all()), track=[[round(float(k), 4) for k in f.ravel()] for f in track[:last:2]])); balls = track[last - 1]; was = at
    return dict(turns=turns, first=[round(float(k), 4) for k in first.ravel()], home=[[round(float(k), 3) for k in q] for q in path(was, ring((-1.12, 1.2)))])


def pinball():
    """판은 가로 .56, 세로 1.03. 위가 0"""
    d = random.Random(8); bumps = [(.19, .24), (.36, .22), (.275, .38)]; x, y, vx, vy = .545, .95, 0., 0.; out = []; hits = [[], [], []]; flips = [[], []]; t = 0.; dt = 1 / 600; r = .0135; wait = 1.; lane = True; n = 0
    while t < 60:
        if n % 20 == 0: out.append([round(x, 4), round(y, 4)])
        n += 1; t += dt
        if wait > 0:
            wait -= dt
            if wait <= 0: vy = -1.95 - d.uniform(0, .25)
            continue
        vy += .95 * dt; x += vx * dt; y += vy * dt
        if lane:
            if y < .16: lane = False; vx = -d.uniform(.5, .9); vy *= .5
            elif y > .95 and vy > 0: y = .95; wait = .6; vy = 0
            continue
        if x < r + .02: x = r + .02; vx = abs(vx) * .7
        if x > .515 - r: x = .515 - r; vx = -abs(vx) * .7
        if y < r + .02: y = r + .02; vy = abs(vy) * .7
        for i, (bx, by) in enumerate(bumps):
            l = math.hypot(x - bx, y - by)
            if l < .047 + r: ux, uy = (x - bx) / l, (y - by) / l; w = vx * ux + vy * uy; vx -= 2 * w * ux; vy -= 2 * w * uy; s = max(.85, math.hypot(vx, vy)); a = math.atan2(uy, ux) + d.uniform(-.3, .3); vx, vy = math.cos(a) * s, math.sin(a) * s; x, y = bx + ux * (.048 + r), by + uy * (.048 + r); hits[i].append(round(t, 2))
        for sx, wall in ((.02, 1), (.515, -1)):                                                     # 아래의 비스듬한 턱
            far = (x - sx) * wall; top = .80 + far * .55
            if 0 < far < .15 and y > top - r and y < top + .06 and vy > 0: s = vx * wall * .876 + vy * .482; vx, vy = wall * s * .876, s * .482; y = top - r
        if y > .885 and vy > 0:
            side = 0 if x < .267 else 1
            if .15 < x < .385 and d.random() < .86: vy = -d.uniform(1.05, 1.42); vx = d.uniform(.15, .62) * (1 if side == 0 else -1); flips[side].append(round(t, 2))
            else: vy = max(vy, .3)
        if y > 1.0: x, y, vx, vy = .545, .95, 0., 0.; wait = d.uniform(1., 1.8); lane = True
    return dict(way=out, hits=hits, flips=flips)


# ---- 사람
BAR = dict(cue="c8a070", cue2="6a2c28", chalk="4a7a9a", cig="e8e4d8", cup="a8b0a8", coin="b0b0b4")
def cue_up(f, ends, face): a = ends[1][0]; f.limb(V(a[0], .06, a[2] + .02), V(a[0], .62, a[2] + .02), .015, .013, "cue2", push=.03); f.limb(V(a[0], .62, a[2] + .02), V(a[0] - .02, 1.47, a[2]), .012, .007, "cue", push=.03)
def stroll(t): p = walk(t, (cue_up,), .5); p["hands"] = (p["hands"][0], (.26, .98 + .01 * S_(t, 2), .20)); return p
def aim(t):
    """허리를 깊이 숙이고 왼손으로 받침을 만들어, 큐를 두어 번 밀어 본다"""
    s = S_(t, 2); return dict(hip=(.04, .86, -.20), feet=((-.12, .075, .16), (.15, .075, -.34)), lean=1.12, nod=-.62, look=0., hands=((.0, .845, .70), (.10, .93, .02 + .05 * s)), hold=[], pole=(.6, .2, -.6))
def stand(t):
    """큐를 세워 짚고 공이 구르는 것을 본다. 고개만 천천히 따라간다"""
    a = 2 * math.pi * t; return dict(hip=(.02, .90, 0), side=.04, nod=.24, look=.35 * math.sin(a), hands=((-.17, .92, .10), (.20, 1.12, .22)), hold=[cue_up], blink=.2 < t < .23 or .6 < t < .62)
def chalk(t):
    """큐 끝에 분필을 문지르고, 후 불고, 판을 본다"""
    e = keys(t, (0, 0), (.08, 1), (.44, 1), (.54, 0)); s = e * S_(t, 14)
    def tip(f, ends, face): a, b = ends[0][0], ends[1][0]; f.limb(V(b[0], .30, b[2] + .10), V(a[0] + .01, 1.24 + .12 * (1 - e), a[2] + .01), .011, .007, "cue", push=.03); e > .3 and f.limb(a + V(0, .03, 0), a + V(0, .055, 0), .017, .017, "chalk", push=.05)
    return dict(hip=(0, .90, -.02), nod=.30 * e + .16, look=.30 * (1 - e) * S_(t, 1), hands=((-.02 + .018 * s, 1.20 - .22 * (1 - e), .26), (.12, 1.00, .24)), hold=[tip], blink=e > .8 and .3 < t < .34)
def bench(t):
    """긴 의자에 앉아 차를 마시며 구경한다"""
    e = keys(t, (.5, 0), (.6, 1), (.72, 1), (.82, 0))
    def cup(f, ends, face): a = ends[1][0]; f.stack(a + V(0, -.02, .03), a + V(0, .055, .03), [(0, .024, .024), (1, .032, .032)], "cup", push=.04)
    return dict(sit=1, hip=(0, .48, -.06), feet=((-.13, .07, .30), (.12, .07, .22)), lean=.10 - .08 * e, nod=.16 - .24 * e, look=.4 * S_(t, 1) * (1 - e), hands=((-.14, .60, .22), (.14 - .08 * e, .74 + .42 * e, .24 - .06 * e)), hold=[cup], blink=e > .7)
def play_down(t):
    """상 오락기에 엎드리듯 앉아 손잡이를 잡고 두드린다"""
    s = S_(t, 3); b = max(0, S_(t, 11)); return dict(sit=1, hip=(.0, .46, -.06), feet=((-.15, .07, .18), (.16, .07, .10)), lean=.50 + .03 * s, side=.05 * s, nod=.62, look=.06 * s, hands=((-.12 + .02 * s, .76, .36), (.13, .755 + .02 * b, .36)), hold=[], blink=.5 < t < .52, pole=(.8, -.7, -.1))
def play_up(t):
    """서서 하는 오락기. 몸이 화면을 따라 기운다"""
    s = S_(t, 2); b = max(0, S_(t, 9)); return dict(hip=(.03 * s, .90, -.04), lean=.16, side=-.05 * s, nod=.26, look=.05 * s, hands=((-.14 + .025 * s, .99, .36), (.13, .985 + .02 * b, .36)), hold=[], blink=.3 < t < .32, pole=(.7, -.8, -.2))
def pin_push(t):
    """핀볼 양옆을 붙들고 공이 빠질 듯하면 허리로 민다"""
    e = keys(t, (.30, 0), (.34, 1), (.42, 0), (.70, 0), (.74, 1), (.80, 0)); return dict(hip=(.03 * e, .90, -.10 + .07 * e), lean=.26 - .06 * e, nod=.48, look=.12 * S_(t, 2), hands=((-.26, .93, .34), (.26, .93, .34)), hold=[], blink=.5 < t < .52, pole=(.7, -.8, -.2))
def count_coin(t):
    """십 원짜리를 다섯 닢씩 쌓아 밀어 놓고 가게 안을 한번 둘러본다"""
    e = keys(t, (.60, 0), (.68, 1), (.86, 1), (.94, 0)); s = (1 - e) * S_(t, 6); return dict(sit=1, hip=(0, .56, -.10), feet=((-.10, .07, .12), (.10, .07, .12)), lean=.24 - .12 * e, nod=.50 - .42 * e, look=.55 * e * S_(t, 3), hands=((-.10, .93, .26), (.10 + .04 * s, .94 + .02 * max(0, s), .27 + .02 * s)), hold=[], blink=.3 < t < .33, pole=(.6, -.8, -.1))


CAST = {
    "cueman": dict(colors=C("cf9a78", "8e8a84", "c8c2b2", "34363e", "26221f", over="3a3e38", **BAR), top="shirt", low="pants", hair="side", sleeve="roll", old=1, seed=161),
    "chalker": dict(colors=C("d6a27e", "2a2422", "5a4238", "3c3c42", "2a2422", **BAR), top="knit", low="pants", hair="side", tall=1.03, seed=162),
    "benchman": dict(colors=C("cc9672", "a8a29a", "7a745e", "44423f", "2e2826", over="5c4c3a", hat="4a4038", **BAR), top="shirt", low="pants", over="jacket", hair="short", hat="cap", old=1, tall=.96, seed=163),
    "joy_a": dict(colors=C("d8a480", "241f1e", "7a3a34", "34404e", "26221f", **BAR), top="knit", low="pants", hair="short", seed=164),
    "joy_b": dict(colors=C("d29e7a", "2c2624", "c0bcae", "2e323c", "26221f", over="3c4658", **BAR), top="shirt", low="pants", over="jacket", hair="side", glasses="2a2a2e", seed=165),
    "joy_c": dict(colors=C("dba888", "3a2a24", "3e5a58", "3a3a44", "26221f", **BAR), top="knit", low="pants", hair="bob", fem=True, tall=.95, seed=166),
    "pinner": dict(colors=C("cc9874", "26201e", "b8b2a2", "3a3632", "26221f", over="6a5a3c", **BAR), top="shirt", low="pants", over="jacket", hair="buzz", seed=167),
    "coinlady": dict(colors=C("d6a684", "a8a29c", "6a5a78", "3e3a40", "2a2624", **BAR), top="knit", low="pants", hair="bun", fem=True, old=1, tall=.92, glasses="6a5a48", seed=168),
}
CLIPS = {"cueman_walk": ("cueman", stroll, 14, 13, 16), "cueman_aim": ("cueman", aim, 16, 10, 16), "cueman_stand": ("cueman", stand, 48, 5, 16), "chalker_chalk": ("chalker", chalk, 72, 8, 16), "benchman_tea": ("benchman", bench, 64, 6, 16),
         "joy_a_play": ("joy_a", play_down, 40, 10, 16), "joy_b_play": ("joy_b", play_down, 40, 9, 16), "joy_c_play": ("joy_c", play_up, 40, 9, 16), "pinner_push": ("pinner", pin_push, 48, 8, 16), "coinlady_count": ("coinlady", count_coin, 72, 7, 16)}


def draw():
    surfaces(); fronts(); machines(); parlour(); rolls = ART / "gm_rolls.json"
    if not rolls.exists(): json.dump(dict(cue=billiards(), pin=pinball()), open(rolls, "w"), separators=(",", ":"))
