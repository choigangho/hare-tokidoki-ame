"""열린 가게의 안쪽. 벽·탁자·물건을 찍고, 방은 Shop.gd 가 앞면 바로 뒤에 세운다."""
import json
import math
import numpy as np
from brush import Canvas, ART, STEP, CLEAR, RAMPS, mottle, triple
from parts import *

FLOWERS = ["p2", "r4", "o4", "s6", "v5", "p1", "o3", "b4"]


def ball_art(c, cx, cy, rx, ry, k, base=2.8, glow=0, seed=1):
    """둥근 덩어리 하나. 왼쪽 위에서 빛이 오고 아래는 그늘진다."""
    s = c.s; H_, W_ = c.a.shape; x0, x1, y0, y1 = max(0, int((cx - rx) * s)), min(W_, int((cx + rx) * s) + 1), max(0, int((cy - ry) * s)), min(H_, int((cy + ry) * s) + 1)
    if x0 >= x1 or y0 >= y1: return
    yy, xx = np.mgrid[y0:y1, x0:x1]; u, v = ((xx + .5) / s - cx) / rx, ((yy + .5) / s - cy) / ry; q = u * u + v * v; on = q <= 1
    n = np.sqrt(np.clip(1 - q, 0, 1)); l = (-.5 * u - .62 * v + .62 * n); w = base - 1.1 + 2.5 * l + (mottle(*on.shape, .33, .33, seed) - .5) * .8
    lim = len(RAMPS[k].split()) - 1; idx = np.clip(np.round(w), 0, lim).astype(int); t = np.array([STEP[f"{k}{i}"] for i in range(lim + 1)], np.uint8)
    b = slice(y0, y1), slice(x0, x1); c.a[b][on] = t[idx][on]; c.g[b][on] = glow


def bear(c, x, y, g):
    k, n = c.d.choice([("w", 3.4), ("w", 4.6), ("o", 1.8), ("v", 4.4), ("s", 5.4), ("p", 1.6)]); B = lambda a, b, r, q, m=n, kk=k: ball_art(c, x + a, y - b, r, q, kk, m, g // 3, c.d.randrange(90))
    B(3, 2, 2.2, 2); B(9, 2, 2.2, 2); B(1.6, 6.6, 1.5, 2.6); B(10.4, 6.6, 1.5, 2.6); B(6, 5.4, 4.2, 5); B(6, 5, 2.6, 3.2, 5.4, "w"); B(2.6, 15.4, 1.9, 1.9); B(9.4, 15.4, 1.9, 1.9); B(2.6, 15.3, .9, .9, 5, "w"); B(9.4, 15.3, .9, .9, 5, "w"); B(6, 12, 4.8, 4.3); B(6, 10.7, 2.2, 1.7, 5.6, "w")
    for a in (4, 7.4): c.rect(x + a, y - 13.2, .8, 1, "k0", 0); c.rect(x + a, y - 13.2, T_, T_, "s6", g)
    c.rect(x + 5.4, y - 11.7, 1.2, .7, "k0", 0); c.rect(x + 5.8, y - 11, T_, 1, "w2", 0); c.rect(x + 3.4, y - 8.2, 5.2, .9, c.d.choice(["r3", "b3", "g3"]), g // 3); ball_art(c, x + 6, y - 7.7, .9, .9, "r", 3.4, g // 3); return 14


def robot(c, x, y, g):
    k = c.d.choice("rbog"); R = lambda a, b, w, h, q, gg=g // 3: c.rect(x + a, y - b, w, h, q, gg)
    for a in (2.4, 7.4): c.turned(x + a + 1.4, y - 4.4, [(0, 1.1), (3, 1.1), (3.1, 1.8), (4.4, 1.9)], "s", 3.2, g // 3)
    for a in (.2, 12.4): c.turned(x + a, y - 10.6, [(0, .9), (1.6, 1.1), (1.7, .7), (5, .7), (5.1, 1.2), (6.4, 1)], "s", 3.4, g // 3)
    R(1.4, 11, 10, 7, k + "2"); R(1.4, 11, 10, .7, k + "4"); R(1.4, 11, T_, 7, k + "4"); R(10.7, 11, .7, 7, k + "1"); R(1.4, 4.4, 10, T_ * 2, k + "1")
    for a, b in ((2, 10.4), (10, 10.4), (2, 5), (10, 5)): R(a, b, T_ * 2, T_ * 2, "s5")
    R(3.6, 9.4, 5.6, 3.4, "k1"); R(4, 9, .8, .8, "g5", 250); R(5.6, 9, .8, .8, "r4", 250); R(7.2, 9, .8, .8, "o4", 250); R(4, 7.4, 4.6, T_, "b4", 160); R(4, 6.8, 2.6, T_, "b4", 160)
    c.turned(x + 6.4, y - 17, [(0, 3), (.7, 3.6), (5.4, 3.6)], "s", 3.7, g // 3); R(5.2, 11.6, 2.4, .7, "s2")
    for a in (4, 7): ball_art(c, x + a + .9, y - 14.8, 1.1, 1.1, "k", 1); ball_art(c, x + a + .9, y - 14.8, .75, .75, "o", 4.6, 240)
    [R(4.6 + i * .7, 12.9, T_, .9, "k1") for i in range(6)]; R(6.2, 19, T_, 2, "s5"); ball_art(c, x + 6.4, y - 19.4, .7, .7, "r", 3.6, 240); return 15


def thing(c, x, y, kind, g=70):
    """물건 하나를 놓는다. 곰과 로봇은 잘게 새로 찍고, 나머지는 작은 그림을 세 배로 다듬어 굴곡과 때를 입힌다."""
    if c.s == 1: return tiny(c, x, y, kind, g)
    if kind == "bear": return bear(c, x, y, g)
    if kind == "robot": return robot(c, x, y, g)
    if kind == "ball":
        k = c.d.choice("rbgo"); ball_art(c, x + 5, y - 4.8, 4.8, 4.8, k, 2.8, g // 3); s = c.s
        for i in range(30): u = -1 + i / 15; c.rect(x + 5 + u * 4.4, y - 4.8 - (1 - u * u) * 1.4 + u, T_ * 1.2, 1, "s6", g // 3)
        return 11
    t = Canvas(34, 34, None, 1, 1); t.d = c.d; w = tiny(t, 3, 30, kind, g)
    a = triple(t.a); q = np.kron(t.g, np.ones((3, 3), np.uint8)); m = a != CLEAR
    f = Canvas(34, 34, None, 1); f.a, f.g = a, q; hh, ww = a.shape
    near = lambda dx, dy: m & ~np.roll(np.roll(m, dx, 1), dy, 0)
    n = _tile(hh, ww); full = slice(0, hh), slice(0, ww)
    f.move(full, -1, near(-1, 0) | near(0, -1) | (near(-3, 0) & (n > .35)) | (near(0, -3) & (n > .5))); f.move(full, 1, near(1, 0) | (near(0, 1) & (n > .2)) | (near(2, 0) & (n > .6)))
    f.move(full, -1, m & (n > .93)); f.move(full, 1, m & (n < .05)); c.lay(f.a, f.g, round((x - 3) * 3), round((y - 30) * 3))
    if kind == "barrel": c.text(c.d.choice(["潮", "寿", "鶴", "波"]), x + 9.5, y - 9.4, 9.6, c.d.choice(["r2", "b1", "g1"]), g, "min", bold=1)
    return w


T_ = 1 / 3
def _tile(h, w):
    from brush import _N
    return _N[:h, :w]


def tiny(c, x, y, kind, g=70):
    """밑이 y 에 닿는 물건 하나를 찍고 차지한 너비를 돌려준다."""
    d = c.d; R = lambda a, b, w, h, k, q=g: c.rect(x + a, y - b, w, h, k, q)
    if kind == "bottle":
        k = d.choice(["g3", "g2", "w3", "b3", "t3", "o2", "s5"]); h = d.randint(11, 15)
        R(0, h - 4, 5, h - 4, k); R(1, h, 3, 4, k); R(1, h, 3, 1, d.choice(["r3", "o4", "s6"])); R(0, h - 4, 1, h - 5, k[0] + str(min(5, int(k[1]) + 1))); R(0, 7, 5, 4, d.choice(["s6", "w6", "r3", "o5"])); R(1, 6, 3, 1, "k2"); return 6
    if kind == "barrel":
        R(0, 18, 20, 18, "w6"); R(0, 18, 20, 2, "w5"); R(0, 3, 20, 3, "w5"); R(0, 12, 20, 1, "o2"); R(17, 18, 3, 18, "w5")
        k = d.choice(["r3", "b1", "g2"]); return 21
    if kind == "jar":
        k = d.choice(FLOWERS + ["g4", "t4"]); R(0, 11, 9, 11, "b5"); R(1, 9, 7, 8, k)
        for _ in range(9): c.px(x + 1 + d.randrange(7), y - 1 - d.randrange(8), d.choice(FLOWERS), g + 30)
        R(1, 13, 7, 2, d.choice(["r3", "o3", "b2"])); R(1, 9, 1, 7, "s6", g + 60); return 10
    if kind == "book":
        h = d.randint(8, 12); w = d.randint(2, 4); k = d.choice(["r2", "b1", "g2", "w3", "o2", "v2", "s4", "w5", "t2", "r1"])
        R(0, h, w, h, k); R(0, h, 1, h, k[0] + str(int(k[1]) + 1)); R(0, h - 2, w, 1, "o4"); R(0, 3, w, 1, "o4"); return w
    if kind == "pile":
        for j in range(d.randint(3, 6)): a = d.randint(0, 2); R(a, 3 + j * 3, 13, 3, d.choice(["r2", "b2", "g2", "w3", "o2", "v2", "t2"])); R(a + 1, 2 + j * 3, 12, 1, "w6")
        return 17
    if kind == "bear":
        k = d.choice(["w4", "o2", "v4", "s5", "w5"]); q = k[0] + str(int(k[1]) - 1)
        R(1, 16, 3, 3, k); R(8, 16, 3, 3, k); R(1, 14, 10, 7, k); R(2, 7, 8, 6, k); R(0, 7, 2, 4, q); R(10, 7, 2, 4, q); R(1, 2, 3, 2, q); R(8, 2, 3, 2, q)
        R(3, 12, 1, 2, "k0"); R(8, 12, 1, 2, "k0"); R(4, 10, 4, 2, "w6"); R(5, 10, 2, 1, "k1"); R(4, 7, 4, 1, "r3"); return 14
    if kind == "robot":
        k = d.choice(["r3", "b3", "o3", "g3"]); R(3, 17, 7, 6, "s4"); R(4, 15, 2, 2, "o5", 240); R(7, 15, 2, 2, "o5", 240); R(6, 19, 1, 2, "r4", 240)
        R(1, 11, 11, 7, k); R(1, 11, 11, 1, k[0] + "4"); R(4, 9, 5, 3, "k1"); c.px(x + 5, y - 8, "g5", 250); c.px(x + 7, y - 8, "r4", 250); R(-1, 10, 2, 6, "s4"); R(12, 10, 2, 6, "s4"); R(2, 4, 3, 4, "s3"); R(8, 4, 3, 4, "s3"); return 16
    if kind == "ball":
        k = d.choice(["r3", "b3", "g3", "o3"])
        for j in range(9): q = [2, 1, 0, 0, 0, 0, 0, 1, 2][j]; R(q, 9 - j, 9 - 2 * q, 1, k if j % 4 else "s6")
        R(2, 8, 2, 2, "s6"); return 11
    if kind == "bag":
        k = d.choice(["r3", "w4", "b2", "o2", "g2", "p1", "w5", "t3"]); q = k[0] + str(max(0, int(k[1]) - 1)); w = d.randint(14, 19)
        R(3, 15, w - 6, 1, q); R(3, 14, 1, 5, q); R(w - 4, 14, 1, 5, q); R(0, 10, w, 10, k); R(0, 10, w, 4, q); R(0, 10, w, 1, "s6"); R(w // 2 - 1, 7, 3, 2, "o4"); R(w - 1, 9, 1, 9, q); return w + 2
    if kind == "case":
        k = d.choice(["r2", "w3", "b1", "g2"]); q = k[0] + str(int(k[1]) + 1); R(8, 25, 8, 2, "k1"); R(0, 22, 24, 22, k); R(0, 22, 24, 1, q); R(0, 22, 1, 22, q); R(4, 22, 2, 22, "w5"); R(18, 22, 2, 22, "w5")
        for a, b in ((0, 22), (21, 22), (0, 3), (21, 3)): R(a, b, 3, 3, "o3")
        R(9, 15, 6, 4, "s6"); R(10, 14, 4, 1, "r3"); return 26
    if kind == "clock":
        k = d.choice(["w4", "o3", "s5", "r2", "g2"]); R(1, 12, 10, 12, k); R(0, 11, 12, 10, k); R(2, 10, 8, 8, "s6", 150); R(5, 9, 1, 4, "k1", 0); R(6, 6, d.randint(1, 3), 1, "k1", 0); return 14
    if kind == "cup":
        k = d.choice(["s6", "b3", "r3", "w5", "g3"]); R(0, 5, 6, 5, k); R(6, 4, 2, 2, k); R(0, 5, 6, 1, "w2"); R(1, 4, 1, 3, "s6"); return 10
    if kind == "bowl":
        R(0, 6, 14, 3, "r3"); R(2, 3, 10, 3, "r2"); R(0, 6, 14, 1, "o4"); R(1, 7, 12, 1, "o5"); R(3, 8, 4, 1, "g4"); R(8, 8, 3, 1, "s6"); R(9, 13, 1, 6, "w5"); return 19
    if kind == "cond":
        R(0, 8, 4, 8, "r3"); R(1, 10, 2, 2, "s6"); R(5, 7, 4, 7, "s6"); R(5, 8, 4, 1, "r3"); R(10, 9, 4, 9, "w3"); R(11, 14, 1, 5, "w5"); R(13, 13, 1, 4, "w5"); return 20
    if kind == "record":
        a, b = d.sample(["r3", "o4", "b3", "p2", "g3", "v3", "s6", "t3", "k1", "o2"], 2); R(0, 14, 14, 14, a); s = d.randrange(4)
        if s == 0: c_ = [2, 1, 0, 0, 0, 0, 1, 2]; [R(3 + c_[j], 11 - j, 8 - 2 * c_[j], 1, b) for j in range(8)]
        elif s == 1: [R(0, 13 - j, 14, 2, b) for j in range(0, 13, 4)]
        elif s == 2: [R(j, 14 - j, 2, 1, b) for j in range(13)]; R(8, 12, 4, 4, b)
        else: R(4, 10, 6, 10, b); R(5, 13, 4, 3, b)
        R(1, 2, 7, 1, "s6"); R(0, 14, 14, 1, "s6"); return 16
    if kind == "flower":
        w = d.randint(11, 14); k = d.choice(FLOWERS)
        for _ in range(12): a, b = d.randrange(w - 2), d.randint(8, 20); R(a, b, 1, b - 7, "g2")
        for _ in range(9): R(d.randrange(w - 3), d.randint(9, 17), 3, 2, d.choice(["g3", "g2", "g4"]))
        for _ in range(11): a, b = d.randrange(w - 3), d.randint(12, 22); R(a, b, 3, 3, k, g + 20); R(a + 1, b - 1, 1, 1, "o4" if k != "o4" else "o2")
        R(1, 8, w - 2, 8, "s4"); R(1, 8, w - 2, 1, "s6"); R(w - 3, 7, 2, 7, "s2"); return w + 1
    if kind == "med":
        w = d.randint(5, 9); h = d.randint(6, 11); k = d.choice(["s6", "g4", "b4", "r3", "o4", "p2", "s5"]); R(0, h, w, h, k); R(0, h, w, 1, "s6"); R(1, h - 3, w - 2, 2, "g3" if k == "s6" else "s6"); R(w - 1, h, 1, h, "s3"); return w + 1
    if kind == "cloth":
        k = d.choice("rbgvotw"); w = 8; R(0, 13, w, 13, k + "3"); R(0, 13, 2, 13, k + "4"); R(6, 13, 2, 13, k + "2")
        for j in range(2, 13, 4): R(2, j, 2, 1, "s6"); R(4, j + 1, 1, 1, "o4")
        return w + 1
    if kind == "candy":
        k = d.choice(FLOWERS); R(0, 7, 14, 7, "w5"); R(0, 7, 14, 1, "w6"); R(1, 5, 12, 3, k)
        for _ in range(12): c.px(x + 1 + d.randrange(12), y - 7 + d.randrange(4), d.choice(FLOWERS), g + 40)
        R(4, 3, 6, 2, "s6"); return 15
    if kind == "taiyaki":
        c.rows(x, y - 8, ["...oooo....o", ".ooyoyooo.oo", "oewoyoyoooo.", "ooooyoyooooo", ".oooooooo.oo", "...oooo....."], {"o": "o3", "y": "o2", "e": "k0", "w": "o4"}, {"o": g, "y": g, "w": g}); R(0, 2, 13, 2, "s5"); return 15
    if kind == "bowlfish":
        for j in range(12): q = [3, 1, 0, 0, 0, 0, 0, 0, 1, 1, 2, 3][j]; R(q, 12 - j, 13 - 2 * q, 1, "b4" if j > 2 else "b5", 160)
        R(3, 7, 4, 2, "r4", 200); R(7, 8, 2, 4, "r3", 200); R(9, 4, 1, 4, "g4"); return 15
    if kind == "skewer":
        for i in range(4): R(i * 4, 10, 1, 10, "w6"); [R(i * 4 - 1, 9 - j * 3, 3, 2, "o2" if (i + j) % 3 else "g3") for j in range(3)]
        return 17
    return 8


def row(c, x, y, w, kinds, gap=1, glow=70):
    end = x + w
    size = dict(barrel=21, case=26, record=16, bag=21, robot=16, bear=14, bowl=19, cond=20, flower=15, pile=17, skewer=17, taiyaki=15, candy=15, bowlfish=15)
    while True:
        k = c.d.choice(kinds)
        if x + size.get(k, 12) > end: return
        x += thing(c, x, y, k, glow) + gap


def shelves(c, x, y, w, h, kinds, step=20, glow=70, wood="w3"):
    c.rect(x, y, w, h, wood[0] + str(int(wood[1]) - 1), 20)
    for j in range(y + step - 3, y + h, step):
        row(c, x + 2, j, w - 4, kinds, glow=glow); c.rect(x, j, w, 3, wood, 40); c.rect(x, j, w, 1, wood[0] + str(int(wood[1]) + 2), 60); c.shift(x, j + 3, w, 2, -1)
    c.rect(x, y, 2, h, wood); c.rect(x + w - 2, y, 2, h, wood)


def slips(c, x, y, w, words):
    """벽에 붙인 차림표 종이"""
    for i, t in enumerate(words):
        a = x + i * 13
        if a + 11 > x + w: break
        c.rect(a, y, 11, 36, "s6", 120); c.rect(a, y, 11, 2, "r3", 120); c.text(t, a + 5, y + 19, 8, "k2" if i % 4 else "r2", 40, down=True, gap=-2)


MENU = ["ラーメン", "チャーシュ", "味噌", "塩そば", "ぎょうざ", "炒飯", "ビール", "めし", "メンマ", "煮玉子", "冷酒", "ゆず塩"]
ODEN = ["だいこん", "たまご", "ちくわ", "牛すじ", "こんぶ", "はんぺん", "熱燗", "がんも", "巾着", "めし"]
YAKI = ["もも", "ねぎま", "つくね", "かわ", "レバー", "手羽", "ビール", "ぼんじり", "せせり", "めし"]
CAFE = ["珈琲", "紅茶", "ココア", "プリン", "トースト", "ソーダ水", "カレー", "ケーキ"]


def bar_wall(c, words, kinds):
    w = c.w; slips(c, 4, 10, w - 8, words); shelves(c, 4, 50, w - 8, 24, kinds, 24)


def wall_ramen(c): bar_wall(c, MENU, ["bottle", "bowl", "cup"])
def wall_oden(c): bar_wall(c, ODEN, ["bottle", "bottle", "cup"])
def wall_yaki(c): bar_wall(c, YAKI, ["bottle", "bottle", "cond"])


def wall_sake(c):
    shelves(c, 4, 6, c.w - 8, 44, ["bottle"], 21); shelves(c, 4, 50, c.w - 8, 24, ["barrel"], 24)


def wall_kissa(c):
    for i in range(0, c.w, 40): c.rect(i + 8, 12, 24, 20, "o2", 60); c.edge(i + 8, 12, 24, 20, "o4", "w2"); c.rect(i + 11, 15, 18, 14, c.d.choice(["b2", "g2", "v2", "r2"]), 70); c.rect(i + 14, 22, 12, 7, c.d.choice(["g3", "o3", "b4"]), 80); c.rect(i + 22, 17, 3, 3, "o5", 120)
    shelves(c, 4, 38, c.w - 8, 38, ["cup", "cup", "jar", "bottle"], 18)


def wall_game(c):
    for i in range(4, c.w - 10, 26): c.rect(i, 8, 18, 2, "p2", 255); c.rect(i + 4, 13, 14, 1, "b5", 230)
    for n, i in enumerate(range(3, c.w - 18, 21)): cabinet(c, i, 26, "brgo"[n % 4], c.h - 26)


def cabinet(c, x, y, k, h):
    c.rect(x, y, 19, h, f"{k}1", 10); c.rect(x, y, 1, h, f"{k}3", 40); c.rect(x, y, 19, 7, f"{k}4", 220); c.text(c.d.choice(["STAR", "ZOOM", "UMI", "RUN"]), x + 9, y + 3, 6, "s6", 255)
    c.rect(x + 2, y + 9, 15, 14, "k0"); m = c.d.randrange(3)
    for _ in range(14): c.px(x + 3 + c.d.randrange(13), y + 10 + c.d.randrange(8), c.d.choice(["g5", "p2", "o4", "b5", "r4"]), 255)
    c.rect(x + 3, y + 20, 13, 2, ["g3", "b3", "o3"][m], 220); c.rect(x + 7, y + 17, 5, 3, ["o5", "p2", "s6"][m], 255)
    c.rect(x - 1, y + 25, 21, 4, f"{k}2", 50); c.rect(x + 3, y + 23, 1, 3, "s5"); c.rect(x + 2, y + 22, 3, 2, "r4", 220)
    for i, q in enumerate(("o4", "g4", "p2")): c.rect(x + 9 + i * 3, y + 26, 2, 1, q, 230)
    if h > 34: c.rect(x + 5, y + 33, 9, 7, "k1"); c.px(x + 7, y + 36, "r4", 240); c.px(x + 11, y + 36, "r4", 240)


def wall_toy(c):
    c.rect(0, 0, c.w, 8, "o4", 60)
    for i in range(0, c.w, 8): c.rect(i, 0, 4, 8, "r3", 60)
    shelves(c, 3, 10, c.w - 6, 66, ["bear", "robot", "ball", "bear", "robot"], 22)


def wall_candy(c): shelves(c, 3, 6, c.w - 6, 72, ["jar", "jar", "candy"], 18)
def wall_book(c): shelves(c, 3, 4, c.w - 6, 90, ["book"], 15, 40)
def wall_bag(c): shelves(c, 3, 6, c.w - 6, 66, ["bag"], 22); row(c, 5, 94, c.w - 10, ["case"])
def wall_drug(c): shelves(c, 3, 8, c.w - 6, 80, ["med"], 16, 110, "s4")
def wall_flower(c): shelves(c, 3, 8, c.w - 6, 84, ["flower"], 28)


def wall_clock(c):
    for i in range(4, c.w - 20, 22):
        for j in (12, 34, 56):
            if c.d.random() < .72:
                k = c.d.choice(["w4", "o3", "s5", "r3", "g3", "b2"]); q = 8
                for y in range(-q, q + 1):
                    r = int(math.sqrt(q * q - y * y + 2)); c.rect(i + 9 - r, j + y, 2 * r + 1, 1, k, 60)
                    if abs(y) < 7: r = int(math.sqrt(40 - y * y + (y * y > 39))) if y * y < 40 else 0; c.rect(i + 9 - r, j + y, 2 * r + 1, 1, "s6", 170)
                t = c.d.random() * 6.3; c.line(i + 9, j, i + 9 + 4 * math.sin(t), j - 4 * math.cos(t), "k1", 0); c.line(i + 9, j, i + 9 + 3 * math.sin(t * 5), j - 3 * math.cos(t * 5), "k1", 0)
            else:
                c.rect(i + 3, j - 9, 12, 20, "w3", 40); c.rect(i + 3, j - 9, 12, 1, "w5"); c.rect(i + 5, j - 7, 8, 7, "s6", 160); c.rect(i + 8, j - 6, 1, 4, "k1", 0); c.rect(i + 5, j + 2, 8, 8, "k1"); c.rect(i + 8, j + 2, 1, 5, "o4"); c.rect(i + 7, j + 6, 3, 3, "o4", 160)
    shelves(c, 3, 70, c.w - 6, 24, ["clock"], 20)


def wall_record(c):
    for j in range(8, 60, 17):
        x = 5
        while x < c.w - 16: x += thing(c, x, j + 14, "record", 90) + 2
    c.text("RECORDS", c.w // 2, 70, 13, "p2", 255, bold=1); shelves(c, 3, 76, c.w - 6, 20, ["book"], 17, 40)


def wall_fish(c):
    for j in (6, 40):
        for i in range(4, c.w - 30, 38):
            c.rect(i, j, 34, 28, "k1"); c.rect(i + 1, j + 2, 32, 25, "b3", 190); c.fade(i + 1, j + 2, 32, 25, 1, .9, 0.); c.rect(i + 1, j + 3, 32, 1, "b5", 240); c.rect(i + 1, j + 24, 32, 3, "o4", 120)
            for _ in range(4): a = i + c.d.randint(3, 30); h = c.d.randint(5, 13); [c.px(a + (q // 2 % 2), j + 24 - q, "g4" if q % 3 else "g3", 140) for q in range(h)]
            for _ in range(4):
                a, b = i + c.d.randint(3, 25), j + c.d.randint(6, 20); k = c.d.choice(["r4", "o3", "s6", "r3"]); f = c.d.random() < .5
                c.rect(a, b, 5, 2, k, 230); c.rect(a + (5 if f else -2), b - 1, 2, 4, k, 200); c.px(a + (0 if f else 4), b, "k0")
            for _ in range(3): c.px(i + c.d.randint(3, 30), j + c.d.randint(5, 16), "b5", 255)
    for i in range(6, c.w - 14, 20): thing(c, i, 88, "bowlfish")


def wall_tailor(c):
    shelves(c, 3, 6, c.w - 6, 48, ["cloth"], 16)
    for i in range(6, c.w - 16, 20):
        k = c.d.choice("rbgvo"); c.rect(i + 6, 56, 2, 3, "s5"); c.rect(i, 59, 14, 5, k + "3", 40); c.rect(i + 2, 64, 10, 24, k + "3", 40); c.rect(i + 2, 64, 2, 24, k + "4", 40); c.rect(i + 6, 60, 1, 28, k + "2"); c.rect(i, 63, 2, 9, k + "2")


def wall_barber(c):
    for i in range(6, c.w - 30, 36):
        c.rect(i, 14, 28, 34, "b5", 190); c.edge(i, 14, 28, 34, "s6", "s3"); c.line(i + 5, 40, i + 17, 20, "s6", 230); c.line(i + 9, 42, i + 21, 22, "s6", 230); c.rect(i - 2, 50, 32, 3, "s5", 90); c.rect(i, 8, 28, 3, "s6", 255); row(c, i, 50, 28, ["med", "bottle"], 1, 90)


def wall_locker(c):
    n = 1
    for j in range(8, 90, 17):
        for i in range(4, c.w - 16, 17):
            k = "o3" if j < 40 else "s4"; c.rect(i, j, 16, 16, k, 60); c.edge(i, j, 16, 16, k[0] + str(int(k[1]) + 1), k[0] + str(int(k[1]) - 2)); c.rect(i + 2, j + 3, 6, 5, "s6", 90); c.text(str(n % 10), i + 5, j + 5, 6, "k1", 0); c.rect(i + 12, j + 4, 2, 2, "r4" if c.d.random() < .35 else "g5", 250); c.rect(i + 12, j + 8, 1, 4, "k1"); n += 1


def wall_taiyaki(c):
    slips(c, 4, 8, c.w - 8, ["あんこ", "カスタード", "抹茶", "さつま芋", "チーズ", "二百円", "焼きたて", "お茶", "栗", "チョコ"]); shelves(c, 4, 48, c.w - 8, 24, ["taiyaki", "taiyaki", "cup"], 20, 110)


# 벽 그림, 벽 색, 바닥, 불빛 색, 꾸밈새, 탁자에 올리는 것, 주인, 천에 쓰는 말, 이름
TRADES = {
    "ramen": (wall_ramen, "w3", "check", "ffb45e", "bar", ["bowl", "cond"], 0, "ラーメン", "라멘집"),
    "oden": (wall_oden, "w2", "plank", "ffae52", "bar", ["bowl", "cup", "cond"], 1, "おでん", "오뎅집"),
    "yaki": (wall_yaki, "r1", "plank", "ff9850", "bar", ["skewer", "cond", "cup"], 0, "やきとり", "꼬치집"),
    "sake": (wall_sake, "w2", "plank", "ffb060", "bar", ["cup", "bottle"], 2, "地酒", "술집"),
    "kissa": (wall_kissa, "r1", "plank", "ffb870", "bar", ["cup", "cup", "jar"], 3, "珈琲", "찻집"),
    "game": (wall_game, "v1", "dark", "d070ff", "game", ["robot"], 4, "", "오락실"),
    "toy": (wall_toy, "t2", "check", "ffe0a0", "shop", ["robot", "bear", "ball"], 1, "おもちゃ", "장난감 가게"),
    "candy": (wall_candy, "p0", "check", "ffd890", "shop", ["candy", "candy", "jar"], 2, "だがし", "과자 가게"),
    "book": (wall_book, "w2", "plank", "ffc878", "shop", ["pile", "book"], 3, "古本", "헌책방"),
    "bag": (wall_bag, "w4", "check", "ffe0b0", "shop", ["bag", "case"], 1, "", "가방 가게"),
    "drug": (wall_drug, "s5", "check", "e8fff0", "shop", ["med"], 5, "", "약국"),
    "flower": (wall_flower, "g2", "check", "fff0c0", "shop", ["flower"], 1, "花", "꽃집"),
    "clock": (wall_clock, "b1", "plank", "ffd8a0", "shop", ["clock"], 3, "", "시계방"),
    "record": (wall_record, "k3", "dark", "ff80c0", "shop", ["record"], 4, "", "레코드 가게"),
    "fish": (wall_fish, "b0", "dark", "70c8ff", "shop", ["bowlfish"], 2, "金魚", "금붕어 가게"),
    "tailor": (wall_tailor, "w4", "plank", "ffd8a0", "shop", ["cloth"], 3, "", "양장점"),
    "barber": (wall_barber, "b3", "check", "e0f0ff", "barber", ["bottle"], 5, "", "이발소"),
    "locker": (wall_locker, "s1", "dark", "c0e0ff", "locker", ["case"], 4, "", "짐 맡기는 곳"),
    "taiyaki": (wall_taiyaki, "r2", "check", "ffc060", "bar", ["taiyaki", "taiyaki", "cup"], 0, "たいやき", "붕어빵집"),
}
def base(trade, w, h=96, seed=0):
    f, wall, *_ = TRADES[trade]; c = Canvas(w, h, wall, 7 + seed + len(trade) * 3)
    c.g[:] = 24; c.fade(0, 0, w, h // 2, 1, .5, 0.); c.rect(0, h - 26, w, 26, wall[0] + str(max(0, int(wall[1]) - 1)), 14); c.rect(0, h - 27, w, 1, wall[0] + str(int(wall[1]) + 1) if wall[1] < "3" else "s5", 30)
    for i in range(0, w, 8): c.shift(i, h - 26, 1, 26, -1)
    f(c); c.rect(0, h - 3, w, 3, "k1", 0); return c


def desk(trade, w, h=30):
    wall = TRADES[trade][1]; k = "w3" if wall[0] != "s" else "s4"; c = Canvas(w, h, k, 5); lo = k[0] + str(int(k[1]) - 1); hi = k[0] + str(int(k[1]) + 2)
    c.rect(0, 0, w, 3, hi); c.rect(0, 3, w, 1, "k1")
    for i in range(0, w, 16): c.edge(i + 1, 6, 14, h - 10, lo, hi); c.rect(i + 2, 7, 12, h - 12, lo)
    c.rect(0, h - 3, w, 3, "k1"); return c


def picture(c, x, y, w, h, trade, seed=0):
    """가게 앞의 트인 자리. 여기는 비워 두고, 뒤에 지은 방이 문유리 너머로 보인다(Shop.gd)."""
    c.rect(x, y, w, h, None); c.edge(x - 2, y - 2, w + 4, h + 4, "w4", "w1", 2)


def chair_art(c, x, y):
    c.rect(x + 3, y, 16, 20, "r3", 40); c.rect(x + 3, y, 16, 2, "r4", 60); c.rect(x + 17, y, 2, 20, "r1"); c.rect(x + 6, y - 5, 10, 5, "r2", 40); c.rect(x, y + 14, 4, 4, "s5"); c.rect(x + 18, y + 14, 4, 4, "s5"); c.rect(x + 1, y + 20, 20, 7, "r2", 30); c.rect(x + 8, y + 27, 6, 7, "s4"); c.rect(x + 4, y + 34, 14, 3, "s5"); c.rect(x + 4, y + 36, 14, 1, "s2")


def all_rooms():
    for t, spec in TRADES.items():
        base(t, 192).save(f"in_{t}_back"); base(t, 160, 96, 3).save(f"in_{t}_left"); base(t, 160, 96, 5).save(f"in_{t}_right")
        desk(t, 128, 30).save(f"in_{t}_desk")
        for n in range(3):
            c = Canvas(76, 30, None, 40 + n); row(c, 1, 30, 74, spec[5], 2, 60); c.save(f"in_{t}_row{n}")
    for name, (a, b, g) in dict(check=("s5", "k3", 0), plank=("w3", "w2", 0), dark=("k3", "k2", 0)).items():
        c = Canvas(64, 64, a, 3)
        if name == "plank": boards(c, 0, 0, 64, 64, "w", 3, 8)
        else:
            for j in range(0, 64, 16):
                for i in range(0, 64, 16):
                    if (i + j) // 16 % 2: c.rect(i, j, 16, 16, b)
                    c.shift(i, j, 16, 1, 1); c.shift(i, j + 15, 16, 1, -1)
            c.specks(0, 0, 64, 64, 60, -1)
        c.save("in_floor_" + name)
    c = Canvas(64, 64, "w2", 3); boards(c, 0, 0, 64, 64, "w", 2, 16); c.save("in_ceil")

    c = Canvas(12, 20, None, 1); c.rect(0, 0, 12, 4, "r3"); c.rect(0, 0, 12, 1, "r4"); c.rect(0, 3, 12, 1, "r1"); c.rect(5, 4, 2, 14, "s4"); c.rect(6, 4, 1, 14, "s2"); c.rect(1, 18, 10, 2, "s4"); c.rect(2, 11, 8, 1, "s5"); c.save("in_stool")
    c = Canvas(24, 46, None, 1); chair_art(c, 1, 6); c.save("in_chair")
    for n, k in enumerate("brgo"): c = Canvas(22, 54, None, 9 + n); cabinet(c, 1, 0, k, 54); c.save(f"in_cab{n}"); c = Canvas(24, 54, f"{k}2", 3); c.edge(0, 0, 24, 54, f"{k}3", f"{k}0"); c.line(4, 44, 19, 8, f"{k}4"); c.line(6, 46, 21, 10, "o4"); c.save(f"in_cab{n}_side")
    c = Canvas(30, 26, "s4", 2); c.edge(0, 0, 30, 26, "s6", "s2"); c.rect(0, 5, 30, 1, "s2"); c.rect(3, 9, 24, 1, "s5"); c.rect(1, 1, 28, 2, "s6"); c.save("in_pot")
    # 줄무늬 차양과 아랫자락
    for n, (a, b) in enumerate((("r3", "s6"), ("b2", "s6"), ("g3", "w6"), ("o3", "r2"), ("p1", "s6"), ("t3", "s6"))):
        c = Canvas(32, 32, a, 1); c.rect(16, 0, 16, 32, b); c.fade(0, 0, 32, 10, -1, 1, 0); c.rect(0, 30, 32, 2, "k2"); [c.shift(i, 0, 1, 32, -1) for i in (15, 31)]; c.save(f"awn{n}")
        c = Canvas(32, 9, None, 1)
        for i in range(0, 32, 8):
            k = a if (i // 16) % 2 == 0 else b; c.rect(i, 0, 8, 6, k); c.rect(i + 1, 6, 6, 2, k); c.rect(i + 2, 8, 4, 1, k); c.shift(i + 6, 0, 2, 9, -1)
        c.save(f"awn{n}_hem")
    # 가게 자료(이름, 꾸밈새…)를 장면에 넘긴다.
    (ART / "trades.json").write_text(json.dumps({t: dict(floor=s[2], light=s[3], style=s[4], who=s[6], name=s[8]) for t, s in TRADES.items()}, ensure_ascii=False, indent=1))
