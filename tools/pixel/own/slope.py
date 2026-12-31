"""큰길 건너 비탈 집들의 겉. Slope.gd 가 쓴다. 멀리 보이는 것이라 무늬를 누르고 면의 색이 먼저 읽히게 한다. 이름은 sl_ 로 시작한다."""
import numpy as np
from brush import Canvas, HUSH, STEP, mottle


def draw():
    for n, a, b, seed in (("sl_white", "s6", "s5", 1), ("sl_ivory", "s5", "s6", 2), ("sl_cream", "o5", "s6", 3), ("sl_grey", "s4", "s5", 4), ("sl_sand", "w5", "o5", 5)):
        HUSH[n] = (.2, {"sl_white": 1., "sl_ivory": 1., "sl_cream": .86, "sl_grey": .8, "sl_sand": .74}[n], {"sl_cream": .8, "sl_sand": .85}.get(n, .75)); c = Canvas(128, 96, a, 9400 + seed); d = c.d
        for y in (0, 48):      # 층마다 물끊기 밑에서 흘러내린 빗물 자국. 위가 넓고 아래로 가늘어진다
            for _ in range(15):
                x, w, l = d.uniform(1, 124), d.choice([.5, .8, 1.2, 2.2]), d.uniform(9, 40); c.rect(x, y + .34, w, l * .55, b if d.random() < .6 else "s4"); c.rect(x + w * .25, y + .34 + l * .55, w * .5, l * .45, b)
            c.rect(0, y, 128, .34, "s4")
        c.save(n, .5)
    # 갈색 널벽: 세로 널(짙은 것, 볕에 바랜 것)과 푸른 회색 함석
    for n, k, lo, w, seed in (("sl_wood", ("w2", "w2", "w3"), "w1", 6, 1), ("sl_woodl", ("w3", "w3", "w4"), "w2", 7, 2), ("sl_tin", ("b3", "s3", "s3"), "s2", 3, 3)):
        c = Canvas(126, 96, k[0], 9405 + seed); d = c.d; HUSH[n] = (.35, 1.12, .95)
        for i in range(126 // w): c.rect(i * w, 0, w, 96, d.choice(k)); c.rect(i * w, 0, .5, 96, lo)
        for y in (0, 48): c.rect(0, y, 126, 1.6, lo); [c.rect(d.uniform(0, 122), y + 1.6, d.uniform(.5, 2.5), d.uniform(8, 34), lo) for _ in range(9)]
        c.save(n, .5)
    # 붉은 벽돌
    c = Canvas(64, 32, "w1", 9410); d = c.d
    for j in range(16):
        for i in range(-1, 11): c.rect(i * 6.4 + (j % 2) * 3.2 + .17, j * 2 + .17, 6.06, 1.66, d.choice(["r1", "r1", "w2", "r2", "w3"]))
    HUSH["sl_brick"] = (.35, 1.3, .9); c.save("sl_brick", .5)
    # 기와: 검은 회색, 붉은색, 밤색. 멀리서도 줄이 읽히게 굵게
    for n, k, seed in (("sl_tile", ["k3", "k2", "b2", "k4"], 1), ("sl_tiler", ["r1", "r2", "w2", "r1"], 2), ("sl_tileb", ["w1", "w2", "w2", "k3"], 3),
                       ("sl_tilek", ["k2", "k2", "k3", "k3"], 4), ("sl_tilel", ["s2", "s3", "s2", "s4"], 5), ("sl_tilec", ["b2", "b2", "b3", "b3"], 6), ("sl_tileg", ["g1", "g2", "g2", "s2"], 7)):
        c = Canvas(64, 64, k[0], 9415 + seed); d = c.d
        for j in range(8):
            for i in range(8): x, y = i * 8, j * 8; c.rect(x, y, 8, 8, d.choice(k[:3])); c.rect(x, y, 1.5, 8, k[3]); c.rect(x + 1.5, y, .7, 8, "k1"); c.rect(x, y + 7, 8, 1, "k1")
        HUSH[n] = (.45, 1.1, .8); c.save(n, .5)
    # 알루미늄 미닫이창: 불 켜짐(커튼), 불 꺼짐
    for n, w, lit in (("sl_wide", 54, 1), ("sl_widn", 54, 0), ("sl_pair", 34, 1), ("sl_pain", 34, 0), ("sl_slim", 13, 1)):
        h = 34; c = Canvas(w, h, "s4", 9420 + w + lit); k = 2 if w < 40 else 4
        for i in range(k if w > 20 else 1):
            q = (w - 2.4) / (k if w > 20 else 1); x = 1.2 + i * q; c.rect(x + .6, 1.6, q - 1.2, h - 4, "o4" if lit else "b1", 135 if lit else None)
            if lit: c.rect(x + .6, 1.6, q * (.42 if i % 3 else .8), h - 4, "o3", 100); c.rect(x + .6, h - 9, q - 1.2, 6.6, "o2", 60)
            else: c.rect(x + .6, 1.6, q - 1.2, 9, "b2"); c.rect(x + 1.6, 1.6, 2, h - 4, "b2"); (i % 2 and c.rect(x + .6, 1.6, q * .5, h - 4, "s3"))
        c.edge(0, 0, w, h, "s6", "s2", .7); c.rect(0, h - 1.8, w, 1.8, "s5"); c.rect(0, h - .5, w, .5, "k2"); c.save(n, .3)
    # 비탈의 마른 덤불과 늘어진 덩굴
    r = np.random.default_rng(9430)
    for n, tones, seed in (("sl_dry", ["w4", "o5", "w5", "o4", "w5"], 1), ("sl_scrub", ["g2", "g3", "g4", "g3", "g1"], 2)):
        c = Canvas(64, 44, None, 9430 + seed, 2); H, W = c.a.shape; y, x = np.mgrid[0:H, 0:W]
        for _ in range(150):
            a, l = r.normal(0, .55), r.uniform(.45, 1.) * H; X = W / 2 + r.normal(0, .17) * W; k = tones[int(r.integers(0, 5))]
            for t in np.linspace(0, 1, int(l)): p, q = int(X + np.sin(a) * l * t + 3 * np.sin(t * 5 + a)), int(H - 1 - np.cos(a) * l * t * (1 - .18 * t)); 0 <= p < W and 0 <= q < H and c.a.__setitem__((slice(q, q + 1), slice(p, p + (2 if t < .5 else 1))), STEP[k])
        c.save(n, .4)
    # 축대를 덮은 흙과 풀. 큰 얼룩 대신 풀 줄기를 세로로 쌓고 흙은 그 틈으로 비친다
    c = Canvas(256, 192, "w1", 9440, 2); d = c.d; H, W = c.a.shape; m = mottle(H, W, .03, .012, 7); c.a[m > .58] = STEP["w2"]
    for _ in range(700): c.rect(d.uniform(0, 254), d.uniform(0, 190), d.choice([.5, 1, 1.5]), .5, d.choice(["w3", "k3", "w2", "s2"]))
    for _ in range(9500):
        u, v = d.uniform(0, 255), d.uniform(0, 186); p = m[int(v * H / 192), int(u * W / 256)]
        if p < d.uniform(.42, .72): c.rect(u, v, .5, d.uniform(1.5, 5), d.choice(["g1", "g2", "g2", "g3", "g3", "g4"]))
    HUSH["sl_earth"] = (.75, 1., .95); c.save("sl_earth")
    # 길게 휘는 초록 풀 포기
    c = Canvas(72, 40, None, 9441, 2); H, W = c.a.shape; r = np.random.default_rng(5)
    for _ in range(260):
        x0, l, a = r.uniform(.12, .88) * W, r.uniform(.35, 1.) * H, r.normal(0, .5); k = ["g1", "g2", "g3", "g3", "g4"][int(r.integers(0, 5))]
        for t in np.linspace(0, 1, int(l * 1.3)):
            p, q = int(x0 + a * l * t * t), int(H - 1 - l * t * (1 - .3 * t * abs(a)))
            if 0 <= p < W - 1 and 0 <= q < H: c.a[q, p:p + (2 if t < .55 else 1)] = STEP[k]
    c.save("sl_lush", .4)
