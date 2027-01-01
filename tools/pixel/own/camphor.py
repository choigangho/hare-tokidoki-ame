"""큰 계단 옆 녹나무 쉼터(QuietCamphor.gd)의 그림: 녹나무의 껍질과 잎, 손으로 그린 마을 지도판, 물 마시는 수도의 타일. 이름은 cn_ 로 시작한다."""
import math
import numpy as np
from brush import CLEAR, Canvas, STEP
from own.family import poly, S
from own.quiet import leaf, save
from people import Figure, V


def tree():
    c = Canvas(48, 96, "w2", 1310, scale=S); d = c.d      # 껍질: 세로로 깊게 갈라진 잿빛 밤색
    for _ in range(170):
        x, y, l = d.uniform(-1, 48), d.uniform(-6, 94), d.uniform(5, 18); k = d.choice(["w3", "s3", "w3", "s2"]); w = d.uniform(1, 2.6)
        for i in range(int(l)): c.rect(x + math.sin((y + i) * .3) * .7, y + i, w, 1.1, k)
        c.rect(x + w, y + .6, .5, l, "k1"); c.rect(x, y, .35, l * .8, "w4")
    for _ in range(60): x, y = d.uniform(0, 47), d.uniform(0, 90); c.rect(x, y, d.uniform(.4, .9), d.uniform(3, 11), "k1")
    for _ in range(70): c.rect(d.uniform(0, 47), d.uniform(0, 95), d.uniform(.5, 2), .7, d.choice(["g2", "g1", "g3"]))
    c.save("cn_bark", .8)
    kinds = [("g0", "g1", "g2"), ("g1", "g2", "g3"), ("g2", "g3", "g4"), ("g3", "g4", "g5"), ("g4", "o4", "o5"), ("r2", "r3", "r4")]      # 윤이 나는 잔잎. 묵은 잎은 붉게 물들어 진다
    for n, odds in enumerate([(.55, .38, .06, 0, 0, .01), (.12, .45, .34, .07, 0, .02), (0, .12, .42, .32, .12, .02)]):
        R = np.random.default_rng(1320 + n); a = np.full((64, 64), -1)
        for _ in range(44):
            m = leaf(int(R.integers(3, 6)), R.uniform(0, 6.28), R.uniform(1.9, 2.8)); s = m.shape[0]; q, r = R.uniform(0, 6.28), 25 * R.random() ** .62; y, x = int(32 + np.sin(q) * r - s / 2), int(32 + np.cos(q) * r - s / 2); k = kinds[R.choice(6, p=odds)]
            for j, i in zip(*np.nonzero(m)):
                if 0 <= y + j < 64 and 0 <= x + i < 64: a[y + j, x + i] = STEP[k[m[j, i] - 1]]
        save(f"cn_leaf{n}", a, 230)
    for n, k in enumerate((kinds[5], ("o2", "o3", "o4"), kinds[2])): m = leaf(5, .5 + n, 2.8); a = np.full(m.shape, -1); on = m > 0; a[on] = [STEP[k[v - 1]] for v in m[on]]; save(f"cn_fall{n}", a, 90)


def board():
    """마을 지도: 아이들과 어른들이 함께 칠했다. 위가 산, 아래가 바다"""
    W, H = 64, 40; c = Canvas(W, H, "s6", 1330, scale=S); d = c.d
    poly(c, [(0, 7), (9, 3.4), (20, 6.4), (33, 2.6), (47, 5.6), (64, 3), (64, 13), (0, 13)], "g4"); poly(c, [(0, 10), (14, 7.6), (30, 10), (46, 7.6), (64, 9.4), (64, 27), (0, 27)], "g5")
    for _ in range(46): x, y = d.uniform(1, 63), d.uniform(5.5, 25); c.ring(x, y, d.uniform(.5, .9), "g3", "g3"); c.rect(x - .12, y + .5, .25, .9, "w3")
    c.rect(0, 31, W, 9, "b4"); [c.line(x, y, x + 2.4, y, "s6", None, .25) for x, y in ((3, 33.5), (11, 36.5), (20, 34), (31, 37), (42, 34.4), (54, 36.6), (58, 33))]
    c.rect(0, 28.6, W, .5, "k2"); c.rect(0, 30, W, .5, "k2"); [c.rect(x, 28.2, .4, 2.7, "w3") for x in np.arange(.6, 64, 1.5)]; c.rect(24, 27.7, 9, 2.6, "o4"); [c.rect(24.8 + i * 2, 28.3, 1.3, 1, "s6") for i in range(4)]      # 철길과 전차
    way = [(2, 22), (8, 21), (15, 21.6), (24, 20.6), (32, 20.4), (37, 20), (44, 20.6), (50, 21), (55, 20), (59, 21.4), (63, 23)]
    for w, k in ((1.9, "w3"), (1.3, "o5")):
        [c.line(*way[i], *way[i + 1], k, None, w) for i in range(len(way) - 1)]; c.line(37, 20, 38.4, 15, k, None, w); c.line(38.4, 15, 37.6, 9, k, None, w); c.line(37, 20, 37.4, 27.4, k, None, w); c.line(55, 20, 53, 12, k, None, w)
    def house(x, y, roof, words, under=True, wall="s6"):
        c.rect(x - 1.9, y - 1.3, 3.8, 2.7, wall); poly(c, [(x - 2.6, y - 1.2), (x - 1.5, y - 3), (x + 1.5, y - 3), (x + 2.6, y - 1.2)], roof); c.rect(x - .5, y - .2, 1, 1.6, "w2"); c.rect(x + .8, y - .7, .7, .7, "o4"); c.rect(x - 1.5, y - .7, .7, .7, "o4")
        ty = y + 2.7 if under else y - 4.3; c.rect(x - len(words) * 1.05 - .3, ty - 1.15, len(words) * 2.1 + .6, 2.3, "s6"); c.text(words, x, ty, 2.1, "k1")
    house(5, 24.3, "b3", "染めもの"); house(11, 17.4, "w3", "船大工", False); house(13.6, 24.3, "r3", "版画"); house(19.6, 17.2, "o3", "ラジオ", False); house(22.6, 24, "b2", "ゆ", wall="b5"); c.rect(25, 18.6, .8, 4.6, "r3"); house(30, 24.1, "s3", "とうふ")
    house(41.4, 24.2, "g3", "医院"); house(43.4, 11.4, "r3", "パンと文具", False); c.rect(44.2, 15.4, 5.2, 3.2, "w3"); [c.line(44.6, 16 + i, 49, 16 + i, "g3", None, .5) for i in range(3)]; c.text("はたけ", 46.8, 14.3, 2, "k1")
    for x, y in ((34.6, 12.4), (35.4, 14.6), (34.2, 16.2)): c.ring(x, y, 1, "g3", "g3"); c.ring(x + .3, y + .2, .35, "o5", "o5")
    c.rect(29, 6.2, 9, 3, "s6"); c.rect(28.6, 5.5, 9.8, .9, "k2"); [c.rect(29.8 + i * 1.7, 7.2, 1, .9, "b3") for i in range(5)]; c.text("学校", 33.5, 4.2, 2.3, "k1")
    house(54.4, 24.8, "k3", "金魚"); poly(c, [(57.4, 24.4), (58.9, 23.4), (60.2, 24.3), (61.6, 23.3), (61.6, 25.5), (60.2, 24.6), (58.9, 25.4)], "r4")
    c.rect(56.6, 13.4, 1.2, 3.6, "w2"); [c.ring(x, y, r, "g2", "g3") for x, y, r in ((55.6, 12, 1.9), (58.8, 12, 1.9), (57.2, 10.6, 2.1))]; c.ring(57.2, 17.6, .8, "r3", "r4"); c.rect(52.6, 6.1, 9.2, 2.5, "s6"); c.text("いまここ", 57.2, 7.35, 2.1, "r2")
    poly(c, [(44, 34.5), (52, 34.5), (50.6, 36.8), (45.6, 36.8)], "r3"); c.rect(47.6, 31.4, .4, 3.2, "w2"); poly(c, [(48.3, 31.6), (51.4, 34), (48.3, 34)], "s6"); c.ring(9, 34.6, .9, "s6", "s6")
    c.rect(1.6, 1, 21, 4, "s6"); c.text("坂のまち 絵地図", 12, 3, 2.7, "r2"); c.ring(60.5, 2.6, 1.6, "o4", "o4")
    for _ in range(60): c.rect(d.uniform(0, 63), d.uniform(0, 39), d.uniform(.3, 1.6), .3, d.choice(["s5", "w4", "s4"]))      # 볕에 바랜 자국
    c.edge(0, 0, W, H, "w4", "w2", .9); c.g[:] = 14; c.save("cn_map", .2)
    c = Canvas(24, 24, "b4", 1331, scale=S); [c.rect(x + .2, y + .2, 2.7, 2.7, c.d.choice(["b4", "b5", "b3", "s5", "b4"])) for x in range(0, 24, 3) for y in range(0, 24, 3)]; [c.rect(x, 0, .25, 24, "s4") or c.rect(0, x, 24, .25, "s4") for x in range(0, 24, 3)]; c.save("cn_tile", .2)
    c = Canvas(20, 20, None, 1333, scale=S); c.ring(10, 10, 9.6, "s2", "k2"); c.ring(10, 10, 8.4, "s3", None, None, .5); [c.rect(x + (y // 3 % 2) * 1.4, y, 1.6, 1.3, "s3") for y in range(3, 17, 2) for x in range(3, 17, 3) if math.hypot(x - 9, y - 9.4) < 7]; c.save("cn_hole", .3)


def signs():
    """갈림길의 나무 푯말"""
    for n, (words, right) in enumerate((("学校・くすのき", True), ("金魚・はたけ", False), ("駅・海", True))):
        c = Canvas(26.9, 6.7, None, 1340 + n, scale=S); p = [(0, .3), (23.4, .3), (26.6, 3.35), (23.4, 6.4), (0, 6.4)]; p = p if right else [(26.9 - x, y) for x, y in p]
        poly(c, p, "w4"); [c.rect(3, y, 21, .25, "w3") for y in (1.5, 3, 4.7)]; [c.line(*p[i], *p[(i + 1) % 5], "w2", None, .5) for i in range(5)]; c.text(words, 12.4 if right else 14.5, 3.3, 3.3, "k0", bold=.3); c.g[c.a != CLEAR] = 60; c.save(f"cn_way{n}", .3)


def cat(yaw):
    """긴 의자 끝에서 식빵처럼 웅크리고 조는 삼색 고양이"""
    f = Figure(yaw); f.stack(V(0, 0, -.03), V(0, .17, -.03), [(0, .095, .140), (.35, .106, .155), (.75, .082, .128), (1, .03, .06)], "white", .25, 3)
    f.limb(V(0, .155, .09), V(0, .16, .115), .062, .056, "white"); f.limb(V(-.03, .188, .09), V(-.03, .178, .118), .034, .026, "fur"); f.limb(V(.032, .19, .088), V(.034, .178, .112), .032, .024, "dark")
    for s, k in ((-1, "fur"), (1, "dark")):
        f.limb(V(s * .034, .205, .09), V(s * .044, .25, .085), .020, .005, k); f.limb(V(s * .032, .02, .11), V(s * .028, .02, .145), .022, .020, "white"); f.limb(V(s * .018, .165, .166), V(s * .034, .167, .160), .005, .004, "shut")
    f.limb(V(0, .147, .172), V(0, .147, .176), .006, .005, "nose"); f.limb(V(.07, .03, -.16), V(.120, .025, -.02), .021, .018, "dark"); f.limb(V(.120, .025, -.02), V(.10, .025, .07), .018, .014, "fur")
    for o, r, k in ((V(-.05, .12, -.09), .062, "fur"), (V(.05, .13, -.02), .055, "dark"), (V(.01, .15, -.13), .045, "fur")): f.limb(o, o + V(.004, .004, .02), r, r * .8, k, push=.004)
    return f.finish({"fur": "c8844a", "dark": "4a3c36", "white": "e8dfce", "shut": "3a2a22", "nose": "c07a70"})


CAST = {}
CLIPS = {"cn_cat": (None, cat, 1, 1, 16)}


def draw(): tree(); board(); signs()
