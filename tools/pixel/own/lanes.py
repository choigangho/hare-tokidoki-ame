"""골목, 마당, 육교, 철길 쪽 길의 그림. Lanes.gd 가 입힌다. 이름은 모두 al_ 로 시작한다."""
import numpy as np
from PIL import Image
from brush import ART, Canvas, HUSH, STEP, mottle
from parts import mortar
from ramen import T, plank

for names, how in (("pave slim side", (.5, .9, .75)), ("road ballast", (.5, .9, .7)), ("stone", (.55, .92, .8)), ("block", (.5, .92, .8)), ("fence", (.42, 1., .62)), ("fencer", (.42, .95, .85)), ("earth", (.5, .9, .8)), ("steel deck", (.5, .92, .8)), ("bark", (.45, .9, .8))):
    for n in names.split(): HUSH["al_" + n] = how


def soak(c, name, base, pools=0, seed=1):
    """젖은 정도. 물길과 웅덩이는 짙고 밟는 데는 옅다"""
    H, W = c.a.shape; r = np.random.default_rng(seed); w = np.full((H, W), base, np.float32); yy, xx = np.mgrid[0:H, 0:W]
    for _ in range(pools):
        x, y, a, b = r.uniform(0, W), r.uniform(0, H), r.uniform(20, 70), r.uniform(12, 40); d = ((xx - x) / a) ** 2 + ((yy - y) / b) ** 2 + .25 * np.sin(xx * .11 + y) + .25 * np.sin(yy * .13 + x)
        w[d < 1.] = 255; w[(d >= 1.) & (d < 1.35)] = 200
    return w, lambda: Image.fromarray(w.astype(np.uint8)).save(ART / f"{name}_wet.png")


def pave(name, wide, seed, gut=.34, moss=1.):
    """가운데는 판석, 양옆은 이끼 낀 물길, 벽 밑은 시멘트 턱. 8 m 마다 되풀이한다"""
    W, H = round(wide * 32), 256; c = Canvas(W, H, "s1", seed, 2); d = c.d; g = gut * 32; ledge = 5
    y = 0; n = 0
    while y < H:
        hh = min(d.choice([13, 15, 17, 19]), H - y); x = g + ledge - (n % 2) * 9; end = W - g - ledge
        while x < end:
            ww = d.choice([18, 22, 26, 30]); a, b = max(x, g + ledge), min(x + ww, end)
            if b - a > 1:
                c.rect(a, y, b - a, hh, d.choice(["s1", "s1", "s2", "s2", "k3"])); c.rect(a, y, b - a, .5, "s3"); c.rect(a, y + hh - .5, b - a, .5, "k1"); c.rect(b - .5, y, .5, hh, "k1")
                for _ in range(int((b - a) * hh / 26)): c.shift(d.uniform(a, b - 1), d.uniform(y, y + hh - 1), d.uniform(.5, 2), .5, d.choice([-1, -1, 1]))
                if d.random() < .12:
                    u, v = d.uniform(a, b), y
                    while v < y + hh: c.rect(u, v, .5, .5, "k0"); v += .5; u += d.choice([-.5, 0, .5])
            x += ww
        y += hh; n += 1
    for x, way in ((0, 1), (W - g - ledge, -1)):
        lx = x if way > 0 else x + g; gx = x + ledge if way > 0 else x
        c.rect(lx, 0, ledge, H, "s2"); c.rect(lx + (ledge - .5 if way > 0 else 0), 0, .5, H, "s4"); [c.rect(lx, q, ledge, .5, "k1") for q in range(0, H, 32)]; c.specks(lx, 0, ledge, H, 60, -1, 2)
        c.rect(gx, 0, g, H, "k2"); c.fade(gx, 0, g, H, -1, .7, .2, True); c.rect(gx, 0, .5, H, "k0"); c.rect(gx + g - .5, 0, .5, H, "s2")
        for _ in range(int(520 * moss)):
            q = gx + d.choice([0, g - 1.2]) + d.gauss(0, 1.1); c.rect(q, d.uniform(0, H), d.uniform(.5, 1.8), d.uniform(.5, 1.5), d.choice(["g1", "g1", "g2", "g2", "g3"]))
        for y0 in (70, 198):      # 물길 덮개
            c.rect(gx, y0, g, 16, "k0"); [c.rect(gx + .5, y0 + q, g - 1, .8, "s2") for q in range(1, 16, 2)]
    for _ in range(26): u, v = d.uniform(0, W - 2), d.uniform(0, H); c.rect(u, v, 1.5, 1, d.choice(["o2", "o1", "g3", "r2"]))
    w, put = soak(c, name, 95, 3, seed); k = c.s; w[:, int(ledge * k):int((ledge + g) * k)] = 215; w[:, int((W - g - ledge) * k):int((W - ledge) * k)] = 215
    c.save(name); put()


def ground():
    pave("al_pave", 4., 6001); pave("al_slim", 2.2, 6002, .22, 1.2); pave("al_side", 3., 6003, .26, .6)
    # 큰길: 보도, 연석, 차도. 위가 가게 쪽(z 가 큰 쪽이 아래), 8.4 m
    c = Canvas(512, 269, "k3", 6004, 2); d = c.d; c.specks(0, 0, 512, 269, 5200, -1, 2); c.specks(0, 0, 512, 269, 2600, 1, 1)
    c.rect(0, 199, 512, 70, "s2")
    for x in range(0, 512, 16):
        for y in range(199, 269, 16): c.rect(x, y, 15.5, 15.5, d.choice(["s1", "s2", "s2"])); c.rect(x, y, 15.5, .5, "s3"); c.rect(x + 15.5, y, .5, 16, "k1"); c.rect(x, y + 15.5, 16, .5, "k1")
    c.rect(0, 225, 512, 10, "o2"); [c.rect(x + a, 226 + b, 1.5, 1.5, "o3") for x in range(0, 512, 10) for a in (2, 6) for b in (1.5, 5.5)]; c.specks(0, 225, 512, 10, 160, -1)      # 노란 점자 줄
    c.rect(0, 193, 512, 6, "s4"); c.rect(0, 193, 512, .5, "k1"); c.rect(0, 198, 512, 1, "s5"); [c.rect(x, 193, .5, 6, "k1") for x in range(0, 512, 19)]
    c.rect(0, 180, 512, 4, "s5"); c.specks(0, 180, 512, 4, 260, -2, 3); c.rect(0, 10, 512, 4, "s5"); c.specks(0, 10, 512, 4, 260, -2, 3)
    for x in range(0, 512, 256): c.rect(x + 20, 95, 150, 4, "o3"); c.specks(x + 20, 95, 150, 4, 90, -2, 3)
    for _ in range(5):
        u, v = d.uniform(0, 512), d.uniform(20, 170)
        for _ in range(240): c.rect(u, v, .5, .5, "k1"); u += d.uniform(-.2, .9); v += d.choice([-.5, 0, .5])
    w, put = soak(c, "al_road", 120, 9, 4); c.save("al_road"); put()
    # 철길 자갈과 침목
    c = Canvas(256, 256, "s1", 6005, 2); d = c.d
    for x in range(0, 256, 20): c.rect(x, 0, 8, 256, "w2"); c.rect(x, 0, .5, 256, "w3"); c.rect(x + 7.5, 0, .5, 256, "k0")
    for y0, y1 in ((0, 20), (102, 142), (222, 256)): c.rect(0, y0, 256, y1 - y0, "s1")
    for _ in range(15000): u, v = d.uniform(0, 255), d.uniform(0, 255); c.rect(u, v, d.uniform(.5, 1.8), d.uniform(.5, 1.4), d.choice(["s2", "s1", "k2", "o0", "s3", "w2", "k3"])) if (u % 20 > 7.5 or d.random() < .12) else None
    c.save("al_ballast")
    c = Canvas(256, 256, "w2", 6006, 2); d = c.d; c.specks(0, 0, 256, 256, 5000, -1, 3); c.specks(0, 0, 256, 256, 3000, 1, 2)      # 마당 흙과 이끼
    for _ in range(26):
        u, v, r = d.uniform(0, 256), d.uniform(0, 256), d.uniform(8, 26)
        for _ in range(int(r * 18)): c.rect(d.gauss(u, r * .5) % 255, d.gauss(v, r * .4) % 255, d.uniform(.5, 1.6), d.uniform(.5, 1.2), d.choice(["g1", "g1", "g2", "g2", "g3"]))
    for _ in range(420): u, v = d.uniform(0, 254), d.uniform(0, 254); c.rect(u, v, 1.5, 1, d.choice(["o2", "o1", "r2", "o3", "g3"])); c.rect(u + .5, v + 1, 1, .5, "o1")
    c.save("al_earth")
    c = Canvas(26, 20, None, 6007, 4); c.ring(13, 10, 9, "s3", "s1", None, .6); c.a[:, :] = c.a      # 징검돌
    yy, xx = np.mgrid[0:c.a.shape[0], 0:c.a.shape[1]] / c.s; q = ((xx - 13) / 12) ** 2 + ((yy - 10) / 9) ** 2 + .10 * np.sin(xx * .9) + .1 * np.cos(yy * 1.1)
    from brush import CLEAR, STEP
    c.a[:] = np.where(q < .72, STEP["s3"], np.where(q < .86, STEP["s2"], np.where(q < .98, STEP["k1"], CLEAR))); c.specks(3, 3, 20, 14, 40, -1, 2); c.save("al_step", .7)


def walls():
    # 막돌을 쌓은 석축. 6 m x 5.4 m
    c = Canvas(192, 173, "k0", 6010); d = c.d; y = 0
    while y < 173:
        hh = d.choice([13, 15, 18, 20]); x = -d.uniform(0, 14)
        while x < 192:
            ww = d.uniform(15, 30); k = d.choice(["s2", "s2", "s3", "s3", "s4", "k3"]); j = d.uniform(-1.2, 1.2); a, b, e, f = x + .8, y + .8 + j, ww - 1.4, hh - 1.4
            c.rect(a + 1, b, e - 2, f, k); c.rect(a, b + 1, e, f - 2, k); c.shift(a + 1, b, e - 2, 1, 1); c.shift(a, b + 1, .8, f - 3, 1); c.shift(a + 1, b + f - 1.4, e - 2, 1.4, -1); c.shift(a + e - 1, b + 1, 1, f - 2, -1)
            for _ in range(int(e * f / 14)): c.shift(d.uniform(a + 1, a + e - 2), d.uniform(b + 1, b + f - 2), d.uniform(.4, 2.4), d.uniform(.3, 1), d.choice([-1, -1, 1]))
            x += ww
        for _ in range(60): u = d.uniform(0, 191); c.rect(u, y + d.uniform(-1, 1.6), d.uniform(.5, 2.4), d.uniform(.4, 1.2), d.choice(["g1", "g1", "g2", "g2", "g3"]))
        y += hh
    for _ in range(14): u = d.uniform(0, 188); c.fade(u, 0, d.uniform(2, 9), 173, -1, .55, .1)
    c.save("al_stone", .9)
    # 시멘트 블록 담. 12 cm 두께, 가로 40 높이 20
    c = Canvas(128, 62, "s3", 6011); d = c.d; mortar(c, 0, 0, 128, 62, "s", 3)
    for j in range(5):
        c.rect(0, j * 12.4, 128, .7, "s1"); c.rect(0, j * 12.4 + .7, 128, T, "s4")
        for i in range(-1, 11): c.rect(i * 12.8 + (j % 2) * 6.4, j * 12.4, .7, 12.4, "s1")
    for i in (3, 7): x = i * 12.8 + .7; c.rect(x, 12.4 + .7, 12.1, 11.7, "k1"); [c.ring(x + a, 12.4 + 6.4, 2.6, "s3", None, None, .8) for a in (3.4, 8.8)]; c.line(x, 13, x + 12, 24.4, "s3"); c.line(x + 12, 13, x, 24.4, "s3")
    c.fade(0, 0, 128, 20, -1, .6, 0); c.fade(0, 40, 128, 22, -1, 0, .8); [c.rect(d.uniform(0, 127), 62 - abs(d.gauss(0, 5)), d.uniform(.5, 2), .8, d.choice(["g1", "g2", "g1"])) for _ in range(260)]; c.save("al_block")
    # 가로널 울타리. 붉은 갈색 칠이 바랜 것
    for name, k, lo, seed in (("al_fence", "r", 1, 6012), ("al_fencer", "w", 2, 6013)):
        c = Canvas(64, 60, "k0", seed); d = c.d
        for j in range(6): y = 1 + j * 9.8; plank(c, 0, y, 64, 8.6, k, lo + j % 2, 8.6, False); c.rect(0, y, 64, T, f"{k}{lo + 2}"); c.rect(0, y + 8, 64, .6, "k0"); [c.rect(x, y + q, .6, .6, "k0") for x in (1.4, 62) for q in (2, 6)]
        for x in (0, 60.5): c.rect(x, 0, 3.5, 60, f"{k}{lo}"); c.rect(x, 0, T, 60, f"{k}{lo + 2}"); c.rect(x + 3.2, 0, T, 60, "k0")
        c.fade(0, 44, 64, 16, -1, 0, .8); c.save(name)
    # 육교의 옆판(칠한 쇠)과 바닥, 디딤판
    c = Canvas(96, 40, "t2", 6014); d = c.d; c.rect(0, 0, 96, 1, "t4"); c.rect(0, 38, 96, 2, "t1")
    for x in (0, 48): c.rect(x, 0, 1.4, 40, "t3"); c.rect(x + 1.4, 0, .6, 40, "k1"); [c.rect(x + 4, y, .9, .9, "t4") for y in range(4, 38, 6)]
    for _ in range(46): u, v = d.uniform(0, 95), d.uniform(0, 30); c.rect(u, v, d.uniform(.4, 1.6), d.uniform(.6, 2), "o1"); c.rect(u + .3, v + 1, T, d.uniform(2, 9), d.choice(["o1", "o0", "r1"]))
    c.fade(0, 26, 96, 14, -1, 0, .6); c.save("al_steel", .8)
    c = Canvas(64, 64, "s2", 6015); d = c.d      # 미끄럼 막는 작은 타일
    [c.rect(x, y, 3.4, 3.4, d.choice(["s2", "s2", "s3", "r1", "o1"])) or c.rect(x, y, 3.4, T, "s4") for x in range(0, 64, 4) for y in range(0, 64, 4)]; c.specks(0, 0, 64, 64, 90, -1, 4); c.save("al_deck")
    c = Canvas(88, 9.3, "s3", 6016); c.rect(0, 0, 88, 1.6, "o3"); c.rect(0, 1.6, 88, .5, "k1"); c.specks(0, 0, 88, 1.6, 30, -2, 2); c.fade(0, 4, 88, 5.3, -1, 0, .9); [c.rect(c.d.uniform(0, 87), 7 + c.d.uniform(0, 2), 1, .6, "g1") for _ in range(40)]; c.save("al_riser")
    c = Canvas(8, 8, "t2", 6017); c.rect(0, 0, 2, 8, "t4"); c.rect(6, 0, 2, 8, "t1"); c.save("al_rail", .6)
    c = Canvas(8, 8, "o1", 6018); c.rect(0, 0, 8, 2.4, "s6"); c.rect(0, 2.4, 8, .6, "k1"); c.save("al_track", .5)
    c = Canvas(32, 64, "w2", 6019)      # 나무껍질
    for _ in range(170): x, y = c.d.uniform(0, 31), c.d.uniform(0, 60); c.rect(x, y, c.d.uniform(.4, 1), c.d.uniform(3, 12), c.d.choice(["w1", "w1", "w3", "k1", "g1"]))
    c.save("al_bark")


def things():
    # 잎 뭉치 셋. 비치는 정도(glow)는 가장자리일수록 크다
    for n in range(3):
        c = Canvas(52, 44, None, 6030 + n); d = c.d
        for i in range(400):
            a, r = d.uniform(0, 6.28), abs(d.gauss(0, .40)); x, y = 26 + 23 * r * np.cos(a), 22 + 18 * r * np.sin(a)
            if r > 1: continue
            up = (22 - y) / 18; k = "g1" if up < -.35 else ("g2" if up < .1 else d.choice(["g2", "g3", "g3"])); k = "o2" if d.random() < .04 else k
            w, h = d.uniform(1.4, 3.2), d.uniform(1., 2.); c.rect(x, y, w, h, k, int(80 + 130 * r)); c.rect(x + T, y - T, w * .6, T, {"g1": "g2", "g2": "g3", "g3": "g4", "o2": "o3"}[k], int(80 + 130 * r))
        c.save(f"al_leaf{n}", .6)
    c = Canvas(26, 46, None, 6034, 4)      # 석등
    for x, y, w, h, k in ((11.5, 0, 3, 3, "s3"), (10, 3, 6, 1.4, "s4"), (6, 4.4, 14, 2, "s4"), (3, 6.4, 20, 2.4, "s3"), (7, 8.8, 12, 9, "s3"), (5, 17.8, 16, 2.6, "s4"), (7, 20.4, 12, 1.6, "s2"), (10, 22, 6, 17, "s3"), (7, 39, 12, 3, "s3"), (4, 42, 18, 4, "s2")): c.rect(x, y, w, h, k); c.rect(x, y, w, T, "s5"); c.fade(x + w * .5, y, w * .5, h, -1, .1, .9, True)
    c.rect(9.5, 10.4, 7, 6, "o4", 210); c.rect(12.7, 10.4, .6, 6, "k1"); [c.rect(c.d.uniform(5, 20), c.d.choice([4.4, 6.4, 17.8, 39, 42]) + .3, c.d.uniform(.5, 1.5), .5, c.d.choice(["g1", "g2", "g3"])) for _ in range(70)]; c.save("al_toro", .6)
    # 게시판의 종이들
    c = Canvas(100, 48, "w2", 6035); plank(c, 0, 0, 100, 48, "w", 2, 8, False); d = c.d
    for x, y, w, h, k, ink in ((4, 5, 18, 25, "s6", "k3"), (25, 4, 24, 17, "o5", "r2"), (25, 24, 14, 19, "s5", "b2"), (42, 24, 20, 14, "s6", "k3"), (53, 4, 15, 18, "p2", "s6"), (71, 6, 24, 33, "s6", "g1"), (6, 33, 15, 11, "o4", "k3")):
        c.rect(x + .7, y + .7, w, h, "k1"); c.rect(x, y, w, h, k); c.rect(x + w / 2, y + .5, .9, .9, "r3"); c.rect(x + 2, y + 3, w - 4, 2, ink); [c.rect(x + 2, q, d.uniform(.5, .95) * (w - 4), .5, ink) for q in np.arange(y + 7, y + h - 2, 1.7)]
    c.text("夕市", 83, 27, 9, "r3", None, "min"); c.save("al_board", .4)
    c = Canvas(40, 20, "b1", 6036); c.edge(0, 0, 40, 20, "s5", "s2", .8); c.text("山手へ", 20, 7.4, 8, "s6"); c.text("↑ 歩道橋", 20, 15.4, 4.6, "s5"); c.save("al_guide", .3)
    c = Canvas(9, 26, "s6", 6037, 4); c.edge(0, 0, 9, 26, "s5", "k1", T); c.light(0, 0, 9, 26, 190); c.text("小路", 4.5, 12, 7, "k1", None, "min", down=True); c.save("al_lane", .2)
    c = Canvas(28, 24, "s4", 6038); c.d.random(); [c.rect(0, y, 28, .8, "s2") or c.rect(0, y + .8, 28, T, "s5") for y in np.arange(0, 24, 2.4)]; c.drips(0, 0, 28, 8, 16); c.save("al_shut", .6)
    c = Canvas(32, 32, "b1", 6039); [c.rect(c.d.uniform(0, 30), c.d.uniform(0, 31), c.d.uniform(1, 5), T, c.d.choice(["b2", "b2", "b0", "o2", "o3", "b3"])) for _ in range(150)]; c.save("al_sea", .4)

    # 글자 없는 기다란 종이 등. 누렇게 바랜 종이에 대나무 살
    c = Canvas(15, 27, None, 6040); hh, ww = c.a.shape; yy, xx = np.mgrid[0:hh, 0:ww] / 3.; u = (yy - 3) / 21.; x = xx - 7.3
    half = 6.1 * np.clip(1 - np.abs(2 * u - 1) ** 5, 0, 1) ** .5; on = (np.abs(x) < half) & (u > 0) & (u < 1); rib = (yy - 3) % 2.6; q = np.abs(x) / np.maximum(half, .1)
    v = 3.7 - q ** 2 * 1.9 + 1.2 * np.exp(-(q * 2.) ** 2 - ((u - .6) * 3) ** 2) - .8 * (rib < .4) + (mottle(hh, ww, .2, .2) - .5) * .9
    for i in range(6): c.a[on & (np.clip(np.round(v), 0, 5) == i)] = STEP[f"o{i}"]
    c.g[on] = np.clip(215 - q ** 2 * 140 - 50 * (rib < .4), 0, 255)[on]
    for y in (1, 24): c.rect(3.6, y, 7.6, 2., "k1"); c.rect(3.6, y, 7.6, T, "w3")
    c.rect(7, 0, .8, 1, "k3"); c.save("al_lamp")


def draw(): ground(); walls(); things()
