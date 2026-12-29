"""집의 옆벽, 뒷벽, 지붕. 거리에서 돌아 들어가야 보이는 자리라 앞면보다 수수하고, 비와 볕에 더 바랬다.
Hull.gd 가 집마다 골라 입힌다. 2 m 짜리 그림을 이어 붙이므로 눈에 띄는 얼룩은 넣지 않고, 큰 얼룩은 따로 그려 덧댄다."""
import numpy as np
from brush import Canvas, HUSH
from parts import bricks, mortar
from ramen import T, plank

for names, how in (("tin tinr tinb", (.45, .95, .8)), ("char", (.4, .9, .9)), ("clap", (.42, .95, .85)), ("clapg", (.45, .92, .8)), ("grey cream", (.5, .92, .8)), ("brick", (.42, .95, .85)), ("tile", (.4, .95, .8)), ("seam seamr", (.45, .92, .8)), ("conc", (.5, .92, .8))):
    for n in names.split(): HUSH["hu_" + n] = how


def tin(name, k, lo, rust, seed):
    """물결 함석. 골마다 밝고 어둡고, 못 밑으로 녹이 흐른다"""
    c = Canvas(64, 64, f"{k}{lo}", seed)
    for i in np.arange(0, 64, 2.6): c.rect(i, 0, T * 2, 64, f"{k}{lo + 1}"); c.shift(i + 1.5, 0, T * 2, 64, -1)
    for y in (0, 31): c.rect(0, y, 64, T, f"{k}{lo + 1}"); c.shift(0, y + T, 64, .8, -1); [c.rect(x, y + 1.4, T * 2, T * 2, "k0") for x in np.arange(1.3, 64, 5.2)]
    for _ in range(rust): x, y, l = c.d.uniform(0, 63), c.d.choice([1.6, 32.6, 32.6]), c.d.uniform(3, 24); c.rect(x, y, T, l, c.d.choice(["o1", "o1", "r2"])); c.d.random() < .5 and c.rect(x + T, y, T, l * .6, "o1")
    for _ in range(rust // 3):
        x, y = c.d.uniform(0, 56), c.d.choice([20, 24, 54, 56])
        for _ in range(26): c.rect(x + c.d.gauss(0, 2.4), y + c.d.gauss(3, 3), c.d.uniform(.4, 1.6), c.d.uniform(.4, 2.2), c.d.choice(["o0", "o1", "o1", "r1"]))
    [c.fade(c.d.uniform(-10, 60), 0, 14, 64, c.d.choice([-1, 1]), .3, .3) for _ in range(5)]; c.save(name, .8)


def draw():
    tin("hu_tin", "s", 2, 26, 5001); tin("hu_tinr", "o", 1, 34, 5002); tin("hu_tinb", "b", 2, 22, 5003)
    # 불에 그을린 삼나무 널. 세로로 대고 가는 띠로 누른다
    c = Canvas(64, 64, "k2", 5004); plank(c, 0, 0, 64, 64, "w", 1, 6.4)
    for x in np.arange(0, 64, 6.4): c.rect(x - .5, 0, 1.3, 64, "w1"); c.rect(x - .5, 0, T, 64, "w3"); c.rect(x + .8, 0, T, 64, "k0")
    for _ in range(240): c.rect(c.d.uniform(0, 63), c.d.uniform(0, 63), T, c.d.uniform(.6, 3), c.d.choice(["k1", "k3", "w0", "w2"]))
    c.save("hu_char")
    for name, k, lo, seed in (("hu_clap", "w", 3, 5005), ("hu_clapg", "t", 2, 5006)):      # 겹쳐 댄 널
        c = Canvas(64, 64, f"{k}{lo}", seed); plank(c, 0, 0, 64, 64, k, lo, 5.33, False)
        for y in np.arange(0, 64, 5.33): c.rect(0, y, 64, T, f"{k}{lo + 1}"); c.rect(0, y + 4.8, 64, T * 2, "k0")
        for x in (16, 48): c.rect(x, 0, 1.2, 64, f"{k}{lo - 1}"); c.rect(x, 0, T, 64, f"{k}{lo + 1}"); c.rect(x + 1.2, 0, T, 64, "k0")
        c.save(name)
    for name, k, lo, seed in (("hu_grey", "s", 3, 5007), ("hu_cream", "s", 5, 5008)):
        c = Canvas(64, 64, f"{k}{lo}", seed)
        for _ in range(16): c.fade(c.d.uniform(-10, 58), c.d.uniform(-6, 56), c.d.uniform(12, 30), c.d.uniform(8, 20), c.d.choice([-1, -1, 1]), .4, .1)
        for _ in range(420): c.px(c.d.uniform(0, 63), c.d.uniform(0, 63), f"{k}{lo + c.d.choice([-1, 1])}" if name == "hu_grey" else c.d.choice(["s4", "s4", "w6"]))
        for _ in range(3):
            x, y = c.d.uniform(6, 58), c.d.uniform(4, 30)
            for _ in range(26): c.shift(x, y, T * 1.5, T * 2, -2); x += c.d.choice([-T, 0, T]); y += T * 2
        c.save(name)
    c = Canvas(64, 64, "r2", 5009); bricks(c, 0, 0, 64, 64, "r", 2); [c.fade(c.d.uniform(-10, 58), c.d.uniform(-6, 56), 22, 16, c.d.choice([-1, 1]), .4, .1) for _ in range(8)]; c.save("hu_brick")
    c = Canvas(64, 64, "s2", 5010)
    for y in (0, 21.33, 42.66): c.rect(0, y, 64, T, "s1"); c.shift(0, y + T, 64, T, 1)
    [c.ring(x, y, .5, "s1", "k1") for x in (8, 24, 40, 56) for y in (10.6, 32, 53.3)]; [c.fade(c.d.uniform(-10, 58), c.d.uniform(-6, 56), 22, 16, c.d.choice([-1, 1]), .5, .1) for _ in range(12)]; [c.px(c.d.uniform(0, 63), c.d.uniform(0, 63), c.d.choice(["s1", "s3"])) for _ in range(300)]; c.save("hu_conc")
    # 기와. 한 줄이 한 뼘 반
    c = Canvas(64, 64, "b1", 5011)
    for y in np.arange(0, 64, 8):
        for x in np.arange(0, 64, 8):
            t = c.d.choice(["b1", "b1", "b2", "k2"]); c.rect(x, y, 8, 8, t); c.rect(x + 5.4, y, 2.2, 8, "b2"); c.rect(x + 6, y, T * 2, 8, "b3"); c.rect(x + 7.6, y, T, 8, "k0"); c.rect(x, y + 7, 8, .7, "k0"); c.rect(x, y + 6.5, 8, T, "b3"); c.fade(x, y, 5.4, 3, -1, .9, 0)
    for _ in range(90): c.rect(c.d.uniform(0, 63), c.d.choice(range(7, 64, 8)) + c.d.gauss(-.6, .5), c.d.uniform(.4, 1.6), T * 2, c.d.choice(["g1", "g2", "g3"]))
    c.save("hu_tile", .8)
    for name, k, lo, seed in (("hu_seam", "s", 1, 5012), ("hu_seamr", "r", 1, 5013)):      # 골을 접어 세운 함석지붕
        c = Canvas(64, 64, f"{k}{lo}", seed)
        for x in np.arange(0, 64, 12.8): c.rect(x, 0, T * 2, 64, f"{k}{lo + 1}"); c.rect(x + T * 2, 0, T * 2, 64, "k0")
        [c.fade(c.d.uniform(-10, 58), c.d.uniform(-6, 56), 16, 26, c.d.choice([-1, 1]), .5, .1) for _ in range(12)]; [c.rect(c.d.uniform(0, 63), c.d.uniform(0, 60), T, c.d.uniform(1, 6), "o1") for _ in range(26)]; c.save(name, .8)
    parts()


def parts():
    """벽에 다는 것들"""
    def win(name, w, h, pane, glow, k="w", bars=(2, 2), frost=False, seed=1):
        c = Canvas(w, h, f"{k}2", 5100 + seed); c.edge(0, 0, w, h, f"{k}4", "k0", T * 2); x0, y0, a, b = 1.6, 1.6, w - 3.2, h - 3.4; c.rect(x0, y0, a, b, pane, glow)
        if glow:
            for i in range(3): c.light(x0, y0 + b * (.55 + i * .15), a, b * .15 + T, glow - 34 * (i + 1))
            if not frost: c.rect(x0, y0, a * .24, b, "o2", glow // 2); c.rect(x0 + a * .76, y0, a * .24, b, "o2", glow // 2); [c.rect(x0 + a * u, y0, T, b, "o1", 20) for u in (.05, .12, .19, .81, .88, .95)]
        else: c.fade(x0, y0, a, b, 1, .8, 0); [c.line(x0 + a * u, y0 + b * .5, x0 + a * (u + .24), y0 + T, "b3") for u in (.1, .5)]
        for i in range(1, bars[0]): c.rect(x0 + a * i / bars[0] - .4, y0, .9, b, f"{k}1"); c.rect(x0 + a * i / bars[0] - .4, y0, T, b, f"{k}3")
        for i in range(1, bars[1]): c.rect(x0, y0 + b * i / bars[1] - .3, a, .7, f"{k}1")
        c.rect(0, h - 1.5, w, 1.5, f"{k}3"); c.rect(0, h - T, w, T, "k0"); c.save(name, .4)
    win("hu_win", 26, 30, "o4", 150, seed=1); win("hu_wing", 26, 30, "b1", None, "s", seed=2); win("hu_bath", 20, 14, "o5", 120, "s", (2, 1), True, 3); win("hu_winw", 40, 24, "o3", 120, "w", (4, 2), True, 4); win("hu_slit", 14, 26, "b1", None, "w", (3, 1), seed=5); win("hu_wind", 36, 28, "b1", None, "w", (3, 2), seed=6)
    c = Canvas(12, 12, None, 5111, scale=6); c.ring(6, 6, 5.7, "s2", "s1", None, .8); [c.rect(1.8, y, 8.4, .5, "s3") or c.rect(1.8, y + .5, 8.4, .4, "k0") for y in np.arange(2.6, 9.6, 1.3)]; c.save("hu_vent", .3)
    c = Canvas(12, 18, "s4", 5112, scale=6); c.edge(0, 0, 12, 18, "s5", "k1", T); c.ring(6, 6, 4.2, "s2", "s6"); c.line(6, 6, 8.4, 3.8, "r2", None, .3); c.rect(3, 12, 6, 2.4, "k1"); [c.rect(3.4 + i * 1.1, 12.5, .8, 1.4, "s5") for i in range(5)]; c.save("hu_meter", .3)
    c = Canvas(30, 24, "s3", 5113); c.edge(0, 0, 30, 24, "s5", "k0", T * 2); c.ring(11, 12, 8.6, "k1", "k1"); c.ring(11, 12, 8.6, "s2"); [c.line(11, 12, 11 + 8 * np.cos(a), 12 + 8 * np.sin(a), "s2") for a in np.arange(0, 6.28, .52)]; c.ring(11, 12, 1.6, "s4", "s2"); [c.rect(22, y, 6, .6, "k1") for y in np.arange(4, 20, 1.6)]; c.drips(0, 14, 30, 10, 10); c.save("hu_fan", .5)
    c = Canvas(8, 8, "s2", 5114); c.fade(0, 0, 3, 8, 1, .9, .2, True); c.rect(6, 0, 2, 8, "s1"); c.save("hu_pipe", .4); c = Canvas(8, 8, "w1", 5115); plank(c, 0, 0, 8, 8, "w", 1, 4); c.save("hu_post", .7); c = Canvas(16, 16, "s4", 5116); c.fade(0, 0, 16, 16, -1, .4, .1); c.save("hu_box", .5)
    # 덧대는 얼룩: 처마 물이 튄 자락, 물받이 밑의 물때
    c = Canvas(64, 24, None, 5117)
    for x in np.arange(0, 64, T):
        h = 11 + 3 * np.sin(x * .098) + 2.4 * np.sin(x * .294 + 1) + c.d.uniform(-1.2, 1.2)
        for y in np.arange(max(0, 24 - h), 24, T):
            if c.d.random() < .05 + .62 * max(0, (y - 24 + h) / h) ** 1.7: c.rect(x, y, T, T, c.d.choice(["g1", "w1", "k2", "w1", "k2", "s1"]))
    c.save("hu_damp", .4)
