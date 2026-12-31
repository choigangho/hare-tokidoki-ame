"""큰길 건너 비탈 집들의 겉. Slope.gd 가 쓴다. 멀리 보이는 것이라 무늬를 누르고 면의 색이 먼저 읽히게 한다. 이름은 sl_ 로 시작한다."""
import numpy as np
from brush import Canvas, HUSH, STEP, mottle


def draw():
    for n, a, b, seed in (("sl_white", "s6", "s5", 1), ("sl_ivory", "s5", "s6", 2), ("sl_cream", "o5", "s6", 3), ("sl_grey", "s4", "s5", 4)):
        HUSH[n] = (.8, {"sl_white": 1., "sl_ivory": 1., "sl_cream": .94, "sl_grey": 1.}[n], .55 if n == "sl_cream" else .75); c = Canvas(128, 96, a, 9400 + seed); m = mottle(*c.a.shape, .02, .012, seed); c.a[m > .66] = STEP[b]; 
        [c.rect(0, y, 128, .34, "s4") for y in (0, 48)]; c.save(n, .5)
    # 붉은 벽돌
    c = Canvas(64, 32, "w1", 9410); d = c.d
    for j in range(16):
        for i in range(-1, 11): c.rect(i * 6.4 + (j % 2) * 3.2 + .17, j * 2 + .17, 6.06, 1.66, d.choice(["r1", "r1", "w2", "r2", "w3"]))
    HUSH["sl_brick"] = (.35, 1.3, .9); c.save("sl_brick", .5)
    # 기와: 검은 회색, 붉은색, 밤색. 멀리서도 줄이 읽히게 굵게
    for n, k, seed in (("sl_tile", ["k3", "k2", "b2", "k4"], 1), ("sl_tiler", ["r1", "r2", "w2", "r1"], 2), ("sl_tileb", ["w1", "w2", "w2", "k3"], 3)):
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
    for n, tones, seed in (("sl_dry", ["w4", "o5", "w5", "o4", "w5"], 1), ("sl_scrub", ["g2", "g3", "w5", "g4", "o5"], 2)):
        c = Canvas(64, 44, None, 9430 + seed, 2); H, W = c.a.shape; y, x = np.mgrid[0:H, 0:W]
        for _ in range(150):
            a, l = r.normal(0, .55), r.uniform(.45, 1.) * H; X = W / 2 + r.normal(0, .17) * W; k = tones[int(r.integers(0, 5))]
            for t in np.linspace(0, 1, int(l)): p, q = int(X + np.sin(a) * l * t + 3 * np.sin(t * 5 + a)), int(H - 1 - np.cos(a) * l * t * (1 - .18 * t)); 0 <= p < W and 0 <= q < H and c.a.__setitem__((slice(q, q + 1), slice(p, p + (2 if t < .5 else 1))), STEP[k])
        c.save(n, .4)
