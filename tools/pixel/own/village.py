"""마을 뼈대의 땅과 나무 그림. Village.gd 가 입힌다. 이름은 모두 vg_ 로 시작한다.
흙과 돌담과 집은 Lanes.gd·Hull.gd 의 그림(al_, hu_)을 함께 쓴다."""
import numpy as np
from ramen import T
from own.white import masonry, stones
from brush import CLEAR, Canvas, HUSH, STEP, mottle

for n, how in (("vg_wall", (.55, 1.0, .85)), ("vg_worn", (.5, .95, .9)), ("vg_form", (.5, .95, .85)), ("vg_step", (.5, 1., .9)), ("vg_riser", (.5, .95, .85)), ("vg_pipe", (.5, .95, .9)), ("vg_pole", (.5, .95, .9)), ("vg_grass", (.45, .95, .95)), ("vg_tar", (.6, .95, 1.05)), ("vg_slab", (.5, .95, .8)), ("vg_conc", (.5, .95, .8)), ("vg_sand", (.35, .9, .9)), ("vg_yard", (.3, .86, .9)), ("vg_line", (.5, .95, .8)), ("vg_chalk", (.5, .95, .8)), ("vg_white", (.5, .95, .85))): HUSH[n] = how


def crown(name, wide, high, trunk, blobs, seed, dark=1):
    """잎 뭉치를 겹쳐 쌓은 나무 한 그루. 왼쪽 위에서 빛이 든다. 단위는 m"""
    c = Canvas(wide * 32, high * 32, None, seed, 2); H, W = c.a.shape; r = np.random.default_rng(seed); yy, xx = np.mgrid[0:H, 0:W] / 64
    if trunk:
        for k in range(3):
            x0, y0, x1, y1 = wide / 2, high, wide / 2 + r.uniform(-.22, .22) * wide, high * r.uniform(.35, .5)
            t = ((yy - y1) / (y0 - y1)).clip(0, 1); d = abs(xx - (x1 + (x0 - x1) * t ** .6)); w = trunk * (.35 + .65 * t); m = (d < w / 2) & (yy > y1)
            c.a[m] = STEP["w1"]; c.a[m & (xx < x1 + (x0 - x1) * t ** .6 - w * .1)] = STEP["w2"]
    order = sorted(blobs, key=lambda b: b[1]); n = _leaf(H, W, seed)
    for bx, by, br in order:
        d = np.hypot(xx - bx, (yy - by) * 1.15) / br; m = d + (n - .5) * .55 < .86
        v = 2.2 - dark + ((bx - xx) * .7 + (by - yy) * 1.2) / br * 1.25 + (n - .5) * 2.6
        lv = np.clip(np.round(v), 0, 4).astype(int); c.a[m] = np.array([STEP[f"g{i}"] for i in range(5)], np.uint8)[lv][m]
    c.save(name, .6)


def _leaf(H, W, seed): return mottle(H, W, .16, .16, seed) * .5 + mottle(H, W, .42, .42, seed + 5) * .5


def draw():
    c = Canvas(256, 256, "g1", 8101, 2); d = c.d; H, W = c.a.shape      # 비탈의 풀과 흙. 8 m 마다 되풀이
    m = mottle(H, W, .018, .018, 3) + mottle(H, W, .07, .07, 9) * .4; wrap = np.minimum(np.minimum(np.arange(W), W - np.arange(W)) / 60, 1)
    m = m * wrap * np.minimum(np.minimum(np.arange(H), H - np.arange(H)) / 60, 1)[:, None]; c.a[m > .82] = STEP["w2"]; c.a[(m > .76) & (m <= .82)] = STEP["w1"]
    for _ in range(15000): u, v = d.uniform(0, 255), d.uniform(0, 254); c.rect(u, v, .5, d.uniform(.5, 2), d.choice(["g2", "g3", "g2", "g3", "g1", "g2", "g4"]))
    for _ in range(500): u, v = d.uniform(0, 254), d.uniform(0, 254); c.rect(u, v, 1.5, 1, d.choice(["o1", "o2", "w3", "g3"]))
    c.save("vg_grass")
    c = Canvas(256, 256, "s2", 8102, 2); d = c.d; c.specks(0, 0, 256, 256, 3600, -1, 2); c.specks(0, 0, 256, 256, 1800, 1, 1)
    for _ in range(4):
        u, v = d.uniform(0, 256), d.uniform(20, 230)
        for _ in range(300): c.rect(u % 256, v % 256, .5, .5, "k1"); u += d.uniform(-.2, .9); v += d.choice([-.5, 0, .5])
    c.save("vg_tar")
    c = Canvas(192, 192, "s2", 8103, 2); d = c.d      # 골목 바닥의 시멘트 판. 3 m 마다 줄눈
    c.specks(0, 0, 192, 192, 2600, -1, 3); c.specks(0, 0, 192, 192, 1400, 1, 2)
    for q in (0, 96): c.rect(0, q, 192, .7, "k2"); c.rect(q, 0, .7, 192, "k2"); c.rect(0, q + .7, 192, .5, "s3")
    for _ in range(900): q = d.choice([0, 96]) + d.gauss(0, 2.2); a, b = (q % 192, d.uniform(0, 192)) if d.random() < .5 else (d.uniform(0, 192), q % 192); c.rect(a, b, d.uniform(.5, 1.6), d.uniform(.5, 1.2), d.choice(["g1", "g1", "g2"]))
    c.save("vg_slab")
    c = Canvas(192, 192, "s2", 8104, 2); d = c.d      # 계단과 턱의 시멘트. 비 자국이 흘렀다
    c.specks(0, 0, 192, 192, 2400, -1, 3); c.specks(0, 0, 192, 192, 1500, 1, 2)
    for _ in range(40): c.drips(d.uniform(0, 180), d.uniform(0, 150), 12, 2, 30)
    c.save("vg_conc")
    for n, k, seed in (("vg_step", "s4", 8120), ("vg_riser", "s3", 8121)):      # 계단의 디딤면과 챌면
        c = Canvas(192, 192, k, seed, 2); d = c.d; c.specks(0, 0, 192, 192, 2200, -1, 3); c.specks(0, 0, 192, 192, 1400, 1, 2); [c.fade(d.uniform(-20, 170), d.uniform(-20, 170), d.uniform(20, 60), d.uniform(12, 40), -1, .35, 0) for _ in range(16)]; c.save(n)
    masonry("vg_wall", 256, 192, 14, 8122, ["w3", "s2", "s3", "w3", "s3", "w4"], "s4"); HUSH["vg_wall"] = (.6, .95, .42)            # 비탈의 돌담
    c = Canvas(16, 64, "s3", 8123); c.rect(0, 0, 3, 64, "s4"); c.rect(12, 0, 4, 64, "s2"); [c.rect(c.d.uniform(0, 15), c.d.uniform(0, 62), T, c.d.uniform(.5, 2), c.d.choice(["o1", "s3", "w3"])) for _ in range(20)]; c.save("vg_pipe")
    c = Canvas(64, 16, "s4", 8126); [c.rect(c.d.uniform(0, 62), c.d.uniform(0, 15), c.d.uniform(.5, 2), T, c.d.choice(["o1", "s3", "w3"])) for _ in range(26)]; c.save("vg_bar")
    c = Canvas(12, 96, "s3", 8124); c.rect(0, 0, 3, 96, "s4"); c.rect(9, 0, 3, 96, "s2"); c.specks(0, 0, 12, 96, 90, -1, 2); c.save("vg_pole")
    c = Canvas(14, 6, "o5", 8125); c.rect(0, 0, 14, 6, "o6", 235); c.rect(0, 0, 14, 1.4, "s3"); c.save("vg_lamp")
    c = Canvas(192, 192, "s3", 8140, 2); d = c.d; c.specks(0, 0, 192, 192, 2600, -1, 3); c.specks(0, 0, 192, 192, 1800, 1, 2)      # 닳은 돌계단. 긴 돌을 이어 놓았다
    for y in range(0, 192, 24):
        x = d.uniform(0, 30)
        while x < 192: c.rect(x, y, .8, 24, "k2"); c.rect(x + .8, y, .5, 24, "s4"); [c.rect(x + d.gauss(0, 1), y + d.uniform(0, 23), d.uniform(.5, 1.6), d.uniform(.5, 1.5), d.choice(["g1", "g2"])) for _ in range(9)]; x += d.uniform(22, 44)
    [c.fade(d.uniform(-20, 170), d.uniform(-20, 170), d.uniform(16, 50), d.uniform(10, 30), d.choice([-1, 1]), .35, 0) for _ in range(22)]; c.save("vg_worn")
    c = Canvas(192, 256, "s3", 8141, 2); d = c.d; c.specks(0, 0, 192, 256, 3000, -1, 3); c.specks(0, 0, 192, 256, 1800, 1, 2)      # 시멘트 옹벽. 거푸집 자국과 물 빠지는 구멍
    for y in range(0, 256, 32): c.rect(0, y, 192, .6, "s2"); c.rect(0, y + .6, 192, .5, "s4")
    for x in range(0, 192, 64): c.rect(x, 0, .7, 256, "s2")
    for y in (40, 104, 168, 232):
        for x in (24, 88, 152): u = x + (y // 64 % 2) * 32; c.rect(u % 192, y, 3, 3, "k1"); c.rect(u % 192, y + 3, 3, .6, "s4"); c.drips((u - 1) % 186, y + 3, 5, 5, 46)
    for _ in range(46): c.drips(d.uniform(0, 180), d.uniform(0, 210), 9, 2, 40)
    [c.rect(d.uniform(0, 190), d.uniform(0, 254), d.uniform(.5, 2), d.uniform(.5, 1.5), d.choice(["g1", "g2"])) for _ in range(260)]; c.save("vg_form")
    # 학교 운동장과 길의 흰 선
    c = Canvas(192, 192, "w4", 8130, 2); d = c.d; c.specks(0, 0, 192, 192, 3000, -1, 2); c.specks(0, 0, 192, 192, 2600, 1, 2); [c.fade(d.uniform(-20, 170), d.uniform(-20, 170), d.uniform(30, 70), d.uniform(16, 50), d.choice([-1, 1]), .3, 0) for _ in range(18)]; c.save("vg_yard")
    c = Canvas(96, 64, "w5", 8131, 2); c.specks(0, 0, 96, 64, 900, 1, 2); c.save("vg_sand")
    for n, k, w, seed in (("vg_line", "s5", 420, 8132), ("vg_chalk", "s5", 700, 8133)): c = Canvas(64, 64, k, seed, 2); [c.rect(c.d.uniform(0, 63), c.d.uniform(0, 63), c.d.uniform(.5, 2), c.d.uniform(.5, 1.5), c.d.choice(["s4", "s3", "w3" if n == "vg_chalk" else "s2"])) for _ in range(w)]; c.save(n)
    for n, k, lo, seed in (("vg_iron", "g3", "g2", 8134), ("vg_rust", "o2", "o1", 8135), ("vg_white", "s5", "s4", 8136), ("vg_tire", "k2", "k1", 8137)): c = Canvas(32, 64, k, seed, 2); [c.rect(c.d.uniform(0, 31), c.d.uniform(0, 63), c.d.uniform(.5, 1.5), c.d.uniform(.5, 2), c.d.choice([lo, lo, "w3" if k != "k2" else "s2"])) for _ in range(90)]; c.save(n)
    c = Canvas(32, 32, None, 8138, 2)      # 그물
    for q in range(0, 32, 4): c.rect(q, 0, .7, 32, "g4"); c.rect(0, q, 32, .7, "g3")
    c.save("vg_net")
    r = np.random.default_rng(5)
    ring = lambda n, cx, cy, a, b, lo, hi: [(cx + np.cos(t) * a * r.uniform(.4, 1), cy + np.sin(t) * b * r.uniform(.4, 1), r.uniform(lo, hi)) for t in r.uniform(0, 6.283, n)]
    crown("vg_tree0", 5, 6, .34, ring(22, 2.5, 2.2, 1.7, 1.5, .55, .85), 8110)
    crown("vg_tree1", 5, 6, .28, ring(16, 2.5, 2.6, 1.5, 1.7, .5, .8), 8111, 0)
    crown("vg_bush", 2, 1.4, 0, ring(12, 1, .85, .6, .32, .28, .42), 8112)
    c = Canvas(64, 192, None, 8113, 2); d = c.d      # 대나무 한 무더기
    for _ in range(9):
        x = d.uniform(14, 50); top = d.uniform(4, 40); q = 192
        while q > top: c.rect(x + (192 - q) * .02, q - 9, 1.5, 8.5, "g3"); c.rect(x + (192 - q) * .02, q - 9, .5, 8.5, "g4"); q -= 9
        for _ in range(150): v = d.uniform(top - 4, 130); c.rect(x + d.gauss(0, 7), max(v, 0), d.uniform(1.5, 4), .5 + d.random(), d.choice(["g1", "g2", "g2", "g3"]))
    c.save("vg_bamboo", .6)
