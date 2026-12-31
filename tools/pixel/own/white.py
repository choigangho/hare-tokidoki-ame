"""육교 건너 첫 집(B2396)의 그림. 둥근 막돌 석축 위에 선 흰 회벽의 이층 기와집이다.
꾸밈은 비탈 동네 살림집의 정석(기와 얹은 담, 처마 달린 대문, 소나무, 빨래, 유리문 툇마루, 다다미방)이고
색은 물때 앉은 흰 벽과 은회색 기와, 그 안의 누런 등불이다. 한 눈금이 1/32 m."""
import math
from functools import partial

import numpy as np

from brush import Canvas, HUSH, STEP, mottle
from parts import mortar
from people import C, S_, V, keys
from ramen import T, plank
from own.tea import KNEEL, THING, yunomi

for names, how in (("wall", (.42, .96, .95)), ("fence", (.42, 1.02, .8)), ("stone", (.62, 1.1, .9)), ("tile", (.45, .92, .5)), ("wood dark", (.45, .95, .9)), ("sand", (.5, 1.02, .95)), ("room", (.45, 1.05, 1.0))):
    for n in names.split(): HUSH["bw_" + n] = how


def stones(name, w, h, size, seed, tones, joint="k1"):
    """둥근 막돌을 제각각 끼워 쌓은 면. 네 끝이 이어진다"""
    c = Canvas(w, h, joint, seed); d = c.d; H, W = c.a.shape; s = c.s; nx, ny = round(w / size), round(h / (size * .8))
    p = [((i + .5 * (j % 2) + d.uniform(.12, .88)) * w / nx % w, (j + d.uniform(.15, .85)) * h / ny) for j in range(ny) for i in range(nx)]
    yy, xx = np.mgrid[0:H, 0:W] / s; one = np.full((H, W), 1e9); two = one.copy(); who = np.zeros((H, W), int)
    for n, (x, y) in enumerate(p):
        dx = np.abs(xx - x); dx = np.minimum(dx, w - dx); dy = np.abs(yy - y); dy = np.minimum(dy, h - dy); q = np.hypot(dx * .86, dy * 1.12) * (.92 + .16 * ((n * 37) % 10) / 10)
        m = q < one; two = np.where(m, one, np.minimum(two, q)); who = np.where(m, n, who); one = np.minimum(one, q)
    gap = two - one; k = np.array([STEP[d.choice(tones)] for _ in p], np.uint8)[who]; on = gap > 1.0; c.a[on] = k[on]
    px, py = np.array(p).T; dx = (xx - px[who] + w / 2) % w - w / 2; dy = (yy - py[who] + h / 2) % h - h / 2; lit = -(dx * .5 + dy) / size * 2.2 + (mottle(H, W, .22, .22, seed) - .5) * 1.5
    c.move((slice(None), slice(None)), 1, on & (lit > .55)); c.move((slice(None), slice(None)), -1, on & (lit < -.5)); c.move((slice(None), slice(None)), -1, on & (gap < 2.2) & (lit < .3))
    for _ in range(int(w * h / 26)): c.shift(d.uniform(0, w - 2), d.uniform(0, h - 1), d.uniform(.4, 2.2), d.uniform(.3, .9), d.choice([-1, -1, 1]), None)
    moss = (gap < 2.4) & (mottle(H, W, .05, .05, seed + 9) > .56); c.a[moss & (np.random.default_rng(seed).random((H, W)) < .55)] = STEP["g2"]
    c.save(name, .9)


def masonry(name, w, h, size, seed, tones, joint="s3", press=.3, after=None):
    """각진 막돌을 맞물려 쌓고 틈을 시멘트로 메운 담. 돌은 크고 작은 것이 섞이고, 거칠게 쪼갠 결과 튀어나온 정도가 저마다 다르며, 틈은 들어가 그늘진다. 네 끝이 이어진다"""
    c = Canvas(w, h, joint, seed); d = c.d; H, W = c.a.shape; s = c.s; r = np.random.default_rng(seed); nx, ny = round(w / size), round(h / (size * .8))
    p = [((i + .5 * (j % 2) + d.uniform(.05, .95)) * w / nx % w, (j + d.uniform(.1, .9)) * h / ny, size * size * d.choice([0, 0, .12, .3, .5])) for j in range(ny) for i in range(nx)]
    yy, xx = np.mgrid[0:H, 0:W] / s; near = np.full((2, H, W), 1e9); who = np.zeros((2, H, W), int); wob = (mottle(H, W, .35, .35, seed + 3) - .5) * size * 1.6
    for n, (x, y, k) in enumerate(p):      # 무게를 준 거리라 금이 곧다. 가장 가까운 둘을 남긴다
        dx = np.abs(xx - x); dx = np.minimum(dx, w - dx); dy = np.abs(yy - y); dy = np.minimum(dy, h - dy); q = (dx * .9) ** 2 + (dy * 1.15) ** 2 - k
        a = q < near[0]; b = ~a & (q < near[1]); near[1] = np.where(a, near[0], np.where(b, q, near[1])); who[1] = np.where(a, who[0], np.where(b, n, who[1])); near[0] = np.where(a, q, near[0]); who[0] = np.where(a, n, who[0])
    px, py, _ = np.array(p).T; me, by = who; wrap = lambda v, m: (v + m / 2) % m - m / 2
    ex, ey = wrap(px[by] - px[me], w), wrap(py[by] - py[me], h); far = np.hypot(ex, ey) + 1e-3; ex, ey = ex / far, ey / far
    gap = (near[1] - near[0] + wob) / (2 * far)      # 돌 가장자리까지의 거리(그림 단위)
    rough = mottle(H, W, .42, .3, seed + 5) - .5; fine = mottle(H, W, 1.1, .8, seed + 6) - .5; tall = r.uniform(.3, 1., len(p))[me]; on = gap > .62
    c.a[on] = np.array([STEP[tones[int(r.integers(0, len(tones)))]] for _ in p], np.uint8)[me][on]
    tilt = r.normal(0, .5, (2, len(p))); dx, dy = wrap(xx - px[me], w), wrap(yy - py[me], h)
    lit = rough * 2.6 + fine * 1.5 - (dx * tilt[0][me] + dy * tilt[1][me]) / size * 1.3 - (ex * .5 + ey) * np.clip(1.5 - (gap - .62) / 1.1, 0, 1.5) * tall * .75 * -1 * -1
    c.move((slice(None), slice(None)), 1, on & (lit > .52)); c.move((slice(None), slice(None)), -1, on & (lit < -.55)); c.move((slice(None), slice(None)), -1, on & (lit < -1.25))
    deep = ~on & (((ey < -.15) & (gap < .5 + .1 * tall)) | (ex > .75) | (gap < .16)); c.a[deep] = STEP["k3"]; c.a[~on & ~deep & (fine < -.12)] = STEP["s2"]
    if after: after(c)
    c.save(name, press)


def outside():
    c = Canvas(192, 192, "s6", 7001); d = c.d; mortar(c, 0, 0, 192, 192, "s", 6)          # 흰 회벽. 물때가 흘렀다
    c.drips(0, 0, 192, 60, 26); c.drips(0, 60, 192, 40, 20)
    for a, b in ((20, 14), (96, 60), (150, 100)):
        x, y = a, b
        for _ in range(60): c.rect(x, y, T, T, "s4"); y += T * d.choice([0, 1, 1]); x += T * d.choice([-1, 0, 1])
    c.save("bw_wall")
    c = Canvas(160, 48, "b4", 7002); mortar(c, 0, 0, 160, 48, "b", 4); c.drips(0, 0, 160, 40, 14); c.fade(0, 0, 160, 9, -1, .9, 0); c.fade(0, 32, 160, 16, -1, 0, .9)      # 하늘빛이 바랜 담
    for _ in range(150): c.rect(c.d.uniform(0, 158), 48 - abs(c.d.gauss(0, 4)), c.d.uniform(.5, 2), .7, c.d.choice(["g1", "g2", "g2"]))
    c.save("bw_fence")
    stones("bw_stone", 192, 160, 17, 7003, ["s2", "s3", "s3", "s4", "s3", "s4", "s2"])
    stones("bw_step", 96, 48, 24, 7004, ["s4", "s3", "s4"], "s1")
    for i, t in enumerate(("s3", "s2", "s3")):                                            # 석축 모서리의 다듬은 돌
        c = Canvas(28, 14, t, 7100 + i); c.move((slice(None), slice(None)), 1, mottle(*c.a.shape, .16, .16, 7110 + i) > .60); c.move((slice(None), slice(None)), -1, mottle(*c.a.shape, .2, .2, 7120 + i) > .64)
        for _ in range(46): c.shift(c.d.uniform(0, 26), c.d.uniform(0, 13), c.d.uniform(.4, 1.8), c.d.uniform(.3, .7), c.d.choice([-1, 1, -1]), None)
        c.edge(0, 0, 28, 14, "s4", "k2", .7); [c.rect(c.d.uniform(0, 27), 13.2 - abs(c.d.gauss(0, .5)), 1, .6, "g2") for _ in range(16)]; c.save(f"bw_quoin{i}", .9)
    c = Canvas(96, 96, "s3", 7005)                                                        # 은회색 기와
    for j in range(16):
        for i in range(12):
            x, y = i * 8, j * 6; c.rect(x, y, 8, 6, c.d.choice(["s3", "s3", "b2", "s2", "s3"])); c.rect(x, y, 2.6, 6, "s4"); c.rect(x + .7, y, T * 2, 6, "s5"); c.rect(x + 6.6, y, 1.4, 6, "s1"); c.rect(x, y + 5.1, 8, .9, "k2"); c.rect(x, y, 8, T, "s4")
    [c.rect(c.d.uniform(0, 94), c.d.uniform(0, 95), c.d.uniform(.6, 2.4), T * 2, c.d.choice(["g1", "g2", "s1"])) for _ in range(80)]; c.save("bw_tile")
    c = Canvas(12, 12, None, 7006); c.ring(6, 6, 5.4, "s1", "s3", None, 1.1); c.ring(6, 6, 2.6, "s4", None, None, .8); c.rect(5.4, 5.4, 1.2, 1.2, "s5"); c.save("bw_round")      # 기와 끝의 둥근 막새
    c = Canvas(96, 96, "w3", 7007); plank(c, 0, 0, 96, 96, "w", 3, 8); c.save("bw_wood")
    c = Canvas(96, 32, "w2", 7008); plank(c, 0, 0, 96, 32, "w", 2, 6, False); c.save("bw_dark")
    c = Canvas(128, 128, "s4", 7009); d = c.d                                             # 마당의 마사토. 비질 자국
    [c.rect(d.uniform(0, 127), d.uniform(0, 127), d.uniform(.3, 1.2), T * 2, d.choice(["s3", "s5", "w4", "s4", "w5"])) for _ in range(2600)]
    for i in range(46): x = d.uniform(0, 120); y = d.uniform(0, 124); [c.shift(x + q, y + 1.6 * math.sin(q * .12), 1, T, -1) for q in range(int(d.uniform(8, 26)))]
    c.save("bw_sand")


def lites(c, x, y, w, h, frame, across, down, thick=.9):
    for i in range(1, across): c.rect(x + w * i / across - thick / 2, y, thick, h, frame)
    for j in range(1, down): c.rect(x, y + h * j / down - thick / 2, w, thick, frame)


def openings():
    # 이층 미닫이창: 왼쪽은 커튼 너머 등불, 오른쪽은 하늘이 비친 유리
    c = Canvas(56, 42, "w2", 7020); c.edge(0, 0, 56, 42, "w5", "k1", 1.2)
    for i, x in enumerate((2.4, 28.6)):
        c.rect(x, 2.4, 25, 36, "o4" if i == 0 else "b1", 150 if i == 0 else None)
        if i == 0:
            for q in range(12): c.rect(x + q * 2.1, 2.4, .8, 36, "o3", 110)
            c.fade(x, 2.4, 25, 10, -1, .8, 0)
        else: [c.line(x + a, 38, x + a + 13, 2.4, "b3", None, .8) for a in (2, 5, 14)]; c.fade(x, 20, 25, 18, -1, 0, .8)
        c.edge(x, 2.4, 25, 36, "w4", "w3", 1.5)
    c.rect(0, 39.4, 56, 2.6, "w3"); c.rect(0, 39.4, 56, T, "w5"); c.save("bw_win")
    # 부엌의 젖빛 창. 안쪽 선반의 병과 냄비가 그림자로 비친다
    c = Canvas(62, 32, "s4", 7021); c.edge(0, 0, 62, 32, "s6", "s2", 1.2); c.rect(2, 2, 58, 28, "o5", 165); c.fade(2, 2, 58, 9, -1, .7, 0); d = c.d
    for x, w, h, k in ((6, 3, 11, "w5"), (10, 4, 8, "o3"), (16, 9, 7, "w5"), (27, 3, 13, "g4"), (38, 4, 10, "o3"), (44, 10, 6, "w5"), (55, 3, 12, "w5")): c.rect(x, 30 - h, w, h, k, 120); c.fade(x - 1, 29 - h, w + 2, 3, 1, .6, 0)
    lites(c, 2, 2, 58, 28, "s3", 2, 1, 1.6); [c.rect(2 + i * 4.1, 2, .5, 28, "s2") for i in range(15)]; c.save("bw_kitchen")
    # 돌출창. 커튼과 화분 그림자
    c = Canvas(60, 44, "w3", 7022); c.edge(0, 0, 60, 44, "w5", "k1", 1.2); c.rect(2, 2, 56, 38, "o5", 180)
    [c.rect(2 + q * 2.2, 2, .9, 38, "o4", 150) for q in list(range(6)) + list(range(20, 26))]; c.turned(30, 31, [(0, 5), (1.4, 5.4), (9, 3.8)], "w", 2.6); [c.line(30 + a * .3, 32, 30 + a, 19 + abs(a) * .8, "g2", None, 1.) for a in (-9, -6, -3, 0, 2, 5, 8)]
    lites(c, 2, 2, 56, 38, "w3", 4, 1, 1.4); c.rect(2, 13, 56, 1.2, "w3"); c.save("bw_bay")
    # 툇마루의 유리문. 위쪽 두 칸은 트인 유리, 아래는 널
    c = Canvas(29, 64, "w3", 7023); plank(c, 0, 0, 29, 64, "w", 3, 7, False); c.edge(0, 0, 29, 64, "w5", "w1", .8)
    for y, h in ((3, 19), (24, 24)): c.rect(2.6, y, 23.8, h, None); [c.line(5 + a, y + h - 1, 5 + a + h * .4, y + 1, "b5", 20, T) for a in (0, 1.4, 8)]
    c.rect(2.6, 51, 23.8, 10, "w2"); plank(c, 2.6, 51, 23.8, 10, "w", 2, 5); c.edge(2.6, 51, 23.8, 10, "w1", "w4", T); c.save("bw_glass")
    # 현관 미닫이: 가는 세로살과 유리
    c = Canvas(34, 66, "w3", 7024); c.edge(0, 0, 34, 66, "w5", "w1", .9)
    for y, h in ((3, 27), (32, 20)): c.rect(3, y, 28, h, "o5", 120); c.fade(3, y, 28, h, -1, .5, .2); [c.rect(3 + i * 2.8, y, .9, h, "w3") for i in range(11)]
    c.rect(3, 54, 28, 9.4, "w2"); plank(c, 3, 54, 28, 9.4, "w", 2, 5); c.rect(4.2, 34, 1.8, 5, "k2"); c.rect(4.2, 34, T, 5, "s4"); c.save("bw_door")
    # 대문짝, 차고 셔터, 덧문집, 앞을 막은 살
    c = Canvas(24, 56, "w2", 7025); plank(c, 0, 0, 24, 56, "w", 2, 4.8); [c.rect(0, y, 24, 2.4, "w3") or c.rect(0, y, 24, T, "w5") or c.rect(0, y + 2.4, 24, T, "k0") for y in (5, 28, 49)]; [c.rect(x, y + .8, .8, .8, "s3") for x in (3, 12, 20.6) for y in (5, 28, 49)]; c.edge(0, 0, 24, 56, "w4", "k1", .7); c.save("bw_gate")
    c = Canvas(141, 64, "s5", 7026)
    for y in np.arange(0, 64, 2.6): c.rect(0, y, 141, 1.5, "s5"); c.rect(0, y + 1.5, 141, .7, "s3"); c.rect(0, y + 2.2, 141, .4, "s6")
    c.drips(0, 0, 141, 34, 30); [c.rect(c.d.uniform(0, 140), 64 - abs(c.d.gauss(0, 9)), c.d.uniform(.4, 2), c.d.uniform(.4, 1.6), c.d.choice(["o1", "o1", "o0", "w3"])) for _ in range(190)]; c.fade(0, 46, 141, 18, -1, 0, .7); c.save("bw_shutter")
    c = Canvas(30, 58, "w2", 7027); plank(c, 0, 0, 30, 58, "w", 2, 5); c.edge(0, 0, 30, 58, "w4", "k1", 1.4); [c.rect(1, y, 28, 1.2, "w3") for y in (14, 29, 43)]; c.save("bw_case")
    c = Canvas(9, 15, "w5", 7028, 6); plank(c, 0, 0, 9, 15, "w", 5, 9); c.edge(0, 0, 9, 15, "w6", "w3", .4); c.text("浅海", 4.5, 7.3, 5.4, "k1", None, "min", down=True, bold=.3); c.save("bw_name")
    c = Canvas(12, 11, "r2", 7029, 5); c.edge(0, 0, 12, 11, "r4", "r0", .5); c.rect(1.6, 2, 8.8, 1.3, "k0"); c.rect(1.6, 1.7, 8.8, .4, "r4"); c.rect(3, 5, 6, 3, "r1"); [c.rect(c.d.uniform(0, 11), c.d.uniform(8, 10.6), .6, .4, "o1") for _ in range(16)]; c.save("bw_post")


def pine(name, seed, w, h, trunk, pads):
    """가위질한 소나무. 층층이 납작한 솔잎 뭉치"""
    c = Canvas(w, h, None, seed); d = c.d
    for a, b in zip(trunk[:-1], trunk[1:]):
        for t in np.linspace(0, 1, 30):
            x, y, r = (a[i] + (b[i] - a[i]) * t for i in range(3)); c.rect(x - r, y, r * 2, 1.4, "w2"); c.rect(x - r, y, r * .7, 1.4, "w4"); c.rect(x + r * .5, y, r * .5, 1.4, "w1")
            if d.random() < .5: c.rect(x + d.uniform(-r, r * .6), y, .8, .7, d.choice(["w1", "w3", "s2"]))
    for x, y, a, b in pads:
        c.line(trunk[len(trunk) // 2][0], y + b * .6, x, y + b * .2, "w2", None, 1.1)
        for _ in range(int(a * b * 7)):
            u, v = d.uniform(-1, 1), d.uniform(-1, .55)
            if u * u + v * v > 1.02: continue
            k = "g1" if v > .15 else ("g2" if v > -.35 else d.choice(["g3", "g3", "g4"])); p, q = x + u * a, y + v * b; l = d.uniform(1.4, 2.8); s = d.uniform(-.9, .9)
            c.line(p, q, p + s * l, q - l, k, 70 if k in ("g3", "g4") else None, T)
    c.save(name, .5)


def garden():
    pine("bw_pine", 7040, 104, 150, [(48, 148, 4.4), (43, 112, 3.8), (55, 84, 3.2), (47, 56, 2.6), (54, 26, 1.8)], [(54, 20, 20, 10), (30, 44, 20, 9), (74, 50, 22, 9), (28, 76, 22, 10), (78, 82, 24, 10), (52, 62, 14, 8), (22, 104, 18, 8)])
    pine("bw_pine2", 7041, 70, 72, [(30, 71, 3.4), (36, 50, 2.8), (32, 24, 2.)], [(34, 16, 20, 9), (18, 36, 16, 8), (52, 38, 16, 8)])
    for n, k in enumerate((("g1", "g2", "g3"), ("g1", "g2", "o2"))):                      # 둥글게 다듬은 철쭉
        c = Canvas(34, 24, None, 7042 + n); d = c.d
        for _ in range(1500):
            u, v = d.uniform(-1, 1), d.uniform(-1, 1)
            if u * u + v * v > 1: continue
            t = -v * .8 - u * .35 + d.uniform(-.35, .35); c.rect(17 + u * 16, 13 + v * 11, d.uniform(.7, 1.6), .7, k[2] if t > .55 else k[1] if t > -.2 else k[0], 60 if t > .55 else None)
        if n == 0: [c.rect(17 + d.uniform(-13, 13), 5 + d.uniform(0, 12), 1.2, 1., d.choice(["p1", "p2", "p2"])) for _ in range(20)]
        c.save(f"bw_bush{n}")
    for n, (k, w) in enumerate((("s6", 46), ("b4", 34), ("s5", 26))):                     # 빨랫줄의 홑이불, 수건, 셔츠
        c = Canvas(w, 50 if n == 0 else 30, k, 7050 + n); h = c.h; c.rect(0, 0, w, 1.6, f"{k[0]}{int(k[1]) - 1}")
        [c.fade(x, 1, 3.6, h, -1, .7, .4) for x in np.arange(2, w, 7.6)]; [c.rect(x, 0, 1., 2., "w5") for x in (3, w / 2, w - 4)]
        if n == 0: [c.rect(0, y, w, .8, "b3") for y in (40, 43)]
        if n == 1: [c.rect(0, y, w, 1.4, "r3") for y in (6, 22)]
        c.save(f"bw_wash{n}", .6)
    c = Canvas(56, 40, "p1", 7054); c.d.random(); c.rect(0, 0, 56, 40, "v4"); [c.rect(x, 0, 2, 40, "v5") for x in range(4, 56, 9)]; [c.rect(0, y, 56, 1, "r3") for y in range(5, 40, 9)]; c.fade(0, 0, 56, 8, 1, .8, 0); c.fade(0, 28, 56, 12, -1, 0, .8); c.rect(0, 0, 56, 1, "s6"); c.save("bw_futon", .7)
    c = Canvas(54, 36, None, 7055)                                                        # 차고 속의 낡은 짐차(스쿠터)
    for x in (10, 43): c.ring(x, 28, 7, "k0", "k2", None, 2.6); c.ring(x, 28, 2.4, "s4", "s2")
    c.rect(8, 16, 22, 9, "g3"); c.rect(8, 16, 22, 1, "g5"); c.rect(6, 12, 20, 4.4, "k1"); c.rect(6, 12, 20, .8, "k3"); c.rect(24, 22, 14, 3.4, "g2"); c.line(38, 24, 42, 5, "g3", None, 5); c.line(37, 23, 41, 5, "g5", None, .8); c.rect(39, 1, 9, 4, "g3"); c.rect(45, 4, 4, 4.4, "o5", 40); c.line(41, 3, 35, .6, "s3", None, 1.2); c.rect(1, 4, 14, 8, "w4"); c.edge(1, 4, 14, 8, "w5", "w2", .6); c.save("bw_moped")


def room():
    c = Canvas(192, 96, "w5", 7060); mortar(c, 0, 0, 192, 96, "w", 5)                     # 풀빛 도는 모래벽
    for _ in range(1400): c.rect(c.d.uniform(0, 190), c.d.uniform(0, 95), .7, T, c.d.choice(["g4", "w4", "w6", "g4", "s4"]))
    c.fade(0, 0, 192, 22, -1, .8, 0); c.fade(0, 78, 192, 18, -1, 0, .6); c.save("bw_room")
    for n in range(2):                                                                    # 맹장지. 먼 산과 물결
        c = Canvas(29, 58, "s5", 7061 + n); c.rect(0, 0, 29, 58, "s5"); [c.shift(c.d.uniform(0, 28), c.d.uniform(0, 57), c.d.uniform(.6, 3), T, c.d.choice([1, -1])) for _ in range(240)]
        for q, (y, k) in enumerate(((33, "w5"), (38, "s4"), (43, "g4"))): [c.rect(x * T, y + 3.4 * math.sin((x + n * 87) * .034 + q * 1.7) + q, T, 2.4 - q * .5, k) for x in range(87)]
        c.fade(0, 34, 29, 20, -1, .35, 0); c.edge(0, 0, 29, 58, "w2", "w1", 1.1); x = 24 if n == 0 else 4; c.ring(x, 31, 1.7, "k1", "k3", None, .6); c.save(f"bw_fusuma{n}", .5)
    c = Canvas(14, 46, "g3", 7063); c.edge(0, 0, 14, 46, "g4", "g1", .5); c.rect(2, 7, 10, 30, "s6"); [c.line(3 + i * .4, 27 - i * 2.2, 7 + i * .5, 22 - i * 2.4, "k2" if i % 2 else "g2", None, .5) for i in range(6)]; c.ring(9.4, 12, 1.7, "r3", "r3"); c.text("静", 4.2, 33, 3, "k1", None, "min"); c.rect(-1, 44, 16, 2, "w2"); c.save("bw_scroll", .4)
    c = Canvas(30, 24, "w3", 7064); plank(c, 0, 0, 30, 24, "w", 3, 8, False); c.edge(0, 0, 30, 24, "w5", "k1", .8); c.rect(2, 2, 19, 17, "k1"); c.rect(3, 3, 17, 15, "b4", 200)      # 나무 틀 텔레비전. 바둑 중계
    c.rect(4.6, 4.4, 11, 11.6, "o3", 190); [c.rect(4.6 + i * 1.1, 4.4, T, 11.6, "w3", 120) or c.rect(4.6, 4.4 + i * 1.16, 11, T, "w3", 120) for i in range(11)]; [c.ring(5.4 + (i * 37 % 9) * 1.1, 5.4 + (i * 23 % 9) * 1.1, .55, k, k, 190 if k == "s6" else 60) for i, k in enumerate(("k1", "s6") * 7)]
    [c.rect(23, y, 5, .6, "k1") for y in range(10, 19)]; c.ring(25.5, 4.6, 1.8, "s4", "s2"); c.ring(25.5, 8., 1.1, "s4", "s2"); c.save("bw_tv", .4)
    c = Canvas(40, 34, "w2", 7065); plank(c, 0, 0, 40, 34, "w", 2, 8, False)               # 옷장. 검은 쇠장식
    for j in range(3):
        for i in range(2): x, y = 1 + i * 19.4, 1.4 + j * 10.8; c.slab(x, y, 18.6, 9.8, "w3", "w4", "k1"); c.shift(x + 1, y + 3, 16, .5, -1); c.rect(x + 6.6, y + 3.6, 5.4, 1.7, "k1"); c.line(x + 7, y + 5.4, x + 11.4, y + 5.4, "s3", None, .5); c.rect(x + 9, y + 1, .9, 1.4, "k1")
    c.edge(0, 0, 40, 34, "w4", "k0", .8); c.save("bw_tansu")
    c = Canvas(32, 32, "w4", 7066); plank(c, 0, 0, 32, 32, "w", 4, 10, False); c.edge(0, 0, 32, 32, "w5", "w2", .8); [c.ring(x, y, 2.2, "w3", None, None, T) for x, y in ((9, 12), (21, 20), (13, 24))]; c.save("bw_table")
    c = Canvas(18, 7, None, 7067); c.turned(9, 1.4, [(0, 8), (1, 8.6), (5, 6.4)], "w", 3.4); [c.rect(c.d.uniform(2, 15), c.d.uniform(.2, 2.2), 1.7, .7, c.d.choice(["g4", "g3", "g5"])) for _ in range(46)]; c.save("bw_beans")      # 콩깍지 바구니
    c = Canvas(13, 5, None, 7068); c.turned(6.5, 1, [(0, 6), (3.6, 4)], "b", 3.6); [c.rect(c.d.uniform(2, 10), .6 + c.d.uniform(0, .9), .8, .6, c.d.choice(["g5", "g4"])) for _ in range(26)]; c.save("bw_bowl")
    c = Canvas(36, 30, "w3", 7069); plank(c, 0, 0, 36, 30, "w", 3, 9, False)               # 신발장
    for j in range(3): c.rect(1.4, 2 + j * 9.4, 33, 8, "k1"); [c.rect(x, 7 + j * 9.4, 4.6, 2.6, k) or c.rect(x, 7 + j * 9.4, 4.6, T, "s4") for x, k in ((3, "w1"), (8, "w1"), (15, "r1"), (20, "r1"), (27, "s3"))[: 5 - j]]
    c.edge(0, 0, 36, 30, "w5", "k1", .7); c.save("bw_shoes")
    c = Canvas(9, 4, None, 7070); [c.rect(x, 1, 3.4, 2.6, "w1") or c.rect(x, 1, 3.4, .5, "w4") or c.rect(x + .6, 1.6, 2.2, 1, "k0") for x in (.4, 5)]; c.save("bw_pair")
    c = Canvas(20, 26, "s6", 7071); c.rect(0, 0, 20, 10, "b3"); c.fade(0, 0, 20, 10, 1, .6, 0); c.line(0, 8, 9, 3, "g2", None, 1.4); c.line(9, 3, 20, 8, "g2", None, 1.4); c.text("十月", 10, 13, 3.2, "r3", None, "min"); [c.rect(1.6 + (i % 7) * 2.5, 16.4 + i // 7 * 2.1, 1.4, 1, "r3" if i % 7 == 0 else "k3") for i in range(31)]; c.edge(0, 0, 20, 26, "s5", "s3", T); c.save("bw_cal", .3)
    c = Canvas(12, 22, "w2", 7072); c.edge(0, 0, 12, 22, "w4", "k1", .7); c.ring(6, 6.4, 4.6, "o3", "s6"); c.line(6, 6.4, 6, 3.2, "k0", None, .5); c.line(6, 6.4, 8.4, 7.4, "k0", None, .5); c.rect(3, 13, 6, 7, "k1"); c.line(6, 13, 6.6, 17, "o3", None, .4); c.ring(6.6, 17.6, 1.2, "o4", "o3"); c.save("bw_clock", .4)
    c = Canvas(14, 10, None, 7073); c.rect(1, 4.4, 12, 5, "k1"); c.rect(1, 4.4, 12, .5, "k3"); c.ring(7, 6.6, 2.4, "s4", "k2", None, .8); c.rect(.4, 1.6, 13.2, 2, "k1"); c.rect(.4, 1.6, 13.2, .4, "s3"); c.rect(.4, 1.6, 3, 3, "k1"); c.rect(10.6, 1.6, 3, 3, "k1"); c.save("bw_phone")
    c = Canvas(48, 9, "s6", 7075); c.rect(0, 0, 48, 9, "o6", 210); c.rect(0, 0, 48, 1.2, "w3"); c.rect(0, 7.6, 48, 1.4, "s5"); [c.rect(i * 6, 1, .5, 7, "o5") for i in range(8)]; c.save("bw_hood")      # 젖빛 유리 등갓
    c = Canvas(26, 12, None, 7074); c.turned(13, 0, [(0, 2), (1.2, 4), (1.6, 11.6), (3.4, 12.4), (4.2, 12)], "s", 4.6, 60); c.rect(3, 4.2, 20, 2.6, "o5", 235); c.rect(3, 6.8, 20, .6, "s4"); c.save("bw_ring")      # 둥근 형광등
    c = Canvas(20, 9, "s3", 7075); c.d.random(); [c.rect(x, 0, .6, 9, "w4") for x in np.arange(0, 20, 1.3)]; c.edge(0, 0, 20, 9, "g2", "g1", .8); c.save("bw_mat")


# ---- 사람
def bowl_(f, ends, face): h = ends[0][0]; f.stack(h + V(.03, -.03, .05), h + V(.03, .03, .05), [(0, .05, .05), (1, .10, .10)], "bowl")
def shell_(t, look=0.):
    """무릎 위의 바구니에서 콩깍지를 집어 까고, 알을 그릇에 떨군다. 이따금 고개를 들어 길을 본다"""
    p = (t * 4) % 1; u = keys(p, (0, 0), (.25, 1), (.45, 0), (.7, -.6), (1, 0)); g = keys(t, (0, 0), (.70, 0), (.78, 1), (.92, 1), (1, 0)); u *= 1 - g
    return dict(KNEEL, lean=.13 - .06 * g, nod=.36 - .34 * g, look=look + .35 * g, hands=((-.06 - .02 * u, .43 + .03 * abs(u), .27), (.05 + .09 * max(u, 0) - .05 * max(-u, 0), .43 + .03 * abs(u), .28)), hold=[bowl_], blink=.30 < t < .33 or .82 < t < .85)
def watch(t):
    """찻잔을 무릎에 두고 텔레비전의 바둑을 본다. 한 수에 고개를 갸웃한다"""
    u = keys(t, (0, 0), (.34, 0), (.44, 1), (.58, 1), (.68, 0)); n = keys(t, (0, 0), (.74, 0), (.80, 1), (.92, 1), (1, 0))
    return dict(KNEEL, lean=.05 + .02 * u, nod=.06 - .08 * u + .10 * n, look=.12 * n, twist=.04 * n, hands=((-.04, .45 + .26 * u, .26 - .07 * u), (.05, .45 + .26 * u, .26 - .07 * u)), hold=[yunomi], blink=.14 < t < .17 or .60 < t < .63)


CAST = {
    "whitegran": dict(colors=C("d8a888", "cfcac2", "8a6a70", "4a4650", "3a302c", over="d6cdb8", trim="d6cdb8", **THING), top="knit", low="pants", over="apron", hair="bun", fem=True, old=1, tall=.89, seed=91),
    "whitegramps": dict(colors=C("cc9874", "b8b4ac", "5c6450", "3c3a38", "2e2824", over="6a5a44", **THING), top="shirt", low="pants", over="jacket", hair="side", old=1, tall=.97, glasses="3a322c", seed=92),
}
CLIPS = {"whitegran_shell": ("whitegran", shell_, 48, 7, 16), "whitegramps_watch": ("whitegramps", watch, 48, 6, 16)}


def draw(): outside(); openings(); garden(); room()
