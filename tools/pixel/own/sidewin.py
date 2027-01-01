"""상점가 어귀 북쪽 담의 그림: 우산 공방이 옆벽으로 낸 진열창과 상점가 안내도(Plaza.gd 의 side_window). 이름은 yq_ 로 시작한다."""
import numpy as np
from brush import CLEAR, Canvas, STEP
from own.family import poly, S


def gasa(name, base, band, seed):
    """펼친 종이우산 한 장을 위에서 본 것. 대오리마다 종이가 조금씩 눌리고 가운데로 갈수록 빛이 밴다"""
    c = Canvas(28, 28, None, seed, scale=S); H, W = c.a.shape; yy, xx = np.mgrid[0:H, 0:W] / c.s - 14 + .08; r = np.hypot(xx, yy); a = (np.arctan2(yy, xx) / (2 * np.pi) * 32) % 1; on = r < 13.6 - .5 * np.abs(a - .5)
    k = np.clip(np.round(2.6 + 1.1 * (r < 7) + .8 * (r < 3.5) - 1.0 * (a > .55)), 1, 5).astype(int); c.a[on] = np.array([STEP[f"{base}{i}"] for i in range(6)], np.uint8)[k[on]]
    if band: b = on & (r > 7.2) & (r < 10.2); c.a[b] = np.where(a[b] > .55, STEP["s5"], STEP["s6"])
    c.a[on & ((a < .07) | (a > .95)) & (r > 2)] = STEP["w2"]; c.a[on & (r > 12.9)] = STEP["w3"]; c.a[r < 1.9] = STEP["k2"]; c.a[r < 1.1] = STEP["w4"]
    c.g[on] = np.clip(70 - r[on] * 4, 8, 70).astype(np.uint8); c.save(name, .35)


def draw():
    gasa("yq_gasa0", "r", True, 2200); gasa("yq_gasa1", "b", False, 2201); gasa("yq_gasa2", "o", False, 2202)
    c = Canvas(64, 48, "w4", 2203, scale=S); d = c.d      # 진열창 뒤판: 가는 널에 밴 등불
    for x in np.arange(0, 64, 3.2): c.rect(x, 0, .3, 48, "w2"); c.shift(x + .3, 0, .25, 48, 1)
    [c.shift(d.uniform(0, 63), d.uniform(-4, 40), .17, d.uniform(4, 22), d.choice([-1, 1])) for _ in range(90)]; c.fade(0, 0, 64, 22, 1, .7, 0); c.fade(0, 30, 64, 18, -1, 0, .7); c.save("yq_back", .5)
    c = Canvas(64, 12, "w2", 2204, scale=S); [c.shift(c.d.uniform(-6, 60), c.d.uniform(0, 12), c.d.uniform(6, 30), .25, c.d.choice([-1, 1, 1])) for _ in range(60)]; c.save("yq_wood", .6)
    c = Canvas(24, 5.6, "w3", 2205, scale=S); c.edge(0, 0, 24, 5.6, "w4", "w1", .5); [c.shift(c.d.uniform(-4, 20), c.d.uniform(0, 5), c.d.uniform(4, 14), .2, c.d.choice([-1, 1])) for _ in range(20)]; c.text("傘　張り替え", 12, 2.9, 2.9, "s6", bold=.2); c.save("yq_sign", .4)
    # 상점가 안내도: 바랜 종이에 길 하나와 가게 칸, 지금 선 자리
    c = Canvas(40, 30, "s6", 2206, scale=S); d = c.d; c.fade(0, 0, 40, 30, -1, .25, .1); c.text("商店街のご案内", 20, 3.2, 2.7, "k2"); c.rect(3, 5.4, 34, .25, "w3"); c.rect(3, 14, 34, 3.4, "w5")
    for row, y in ((0, 8), (1, 17.8)):
        x = 3.
        while x < 36: w = min(d.choice([2.2, 2.6, 3.1, 3.6]), 37 - x); c.slab(x, y, w - .3, 5.6, d.choice(["s5", "s5", "w5", "s5"]), "s4", "s3"); c.rect(x + .5, y + 2, max(.3, w - 1.4), .25, "s2"); c.rect(x + .5, y + 2.8, max(.3, w - 1.9), .25, "s2"); x += w
    c.ring(4.6, 15.7, .9, "r3", "r4"); c.text("現在地", 8.2, 15.8, 1.6, "r3"); c.line(3, 26, 37, 25, "b3", None, .5); c.text("駅", 34.6, 27.4, 1.7, "k2"); c.text("石段の道", 8, 27.6, 1.5, "k2"); [c.ring(x, y, .35, "w2", "s4") for x in (1, 39) for y in (1, 29)]; c.drips(0, 0, 40, 12, 10, -1); c.save("yq_map", .4)
