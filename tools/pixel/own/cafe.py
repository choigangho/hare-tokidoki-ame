"""세모 창 카페(라멘집 옆)의 재료. 모양은 Cafe.gd 가 입체로 세우고 여기서는 살결만 그린다. 이름은 모두 cf_ 로 시작한다. 상호는 지어냈다."""
import numpy as np
from brush import STEP, HUSH
from own.outer import Canvas, grid, noise, ink, PAPER


def wood(name, w, h, base, seed, wide=8., grain=.6, worn=False):
    """가로로 결이 흐르는 나무. wide 마다 널이 갈리고 옹이와 갈라진 금이 있다."""
    c = Canvas(w, h, f"{base[0]}{base[1]}", seed); k, n0 = base[0], int(base[1]); d = c.d; y, x = grid(c)
    for i, q in enumerate(np.arange(0, h, wide)):
        s = c.box(0, q, w, wide); m = np.zeros(c.a.shape, bool); m[s] = True; bend = 1.4 * np.sin(x * .05 + i * 2.1) + 2.2 * np.exp(-((x - d.uniform(8, w - 8)) / 5.) ** 2)
        v = np.sin((y + bend) * (2.3 + .5 * (i % 3)) + i) * .5 + (noise(c, .05, .9, seed + i) - .5) * 2.2 + (i % 3 - 1) * .35
        ink(c, m & (v > .98), f"{k}{n0 + 1}"); ink(c, m & (v < -.95), f"{k}{n0 - 1}")
        if worn: ink(c, m & (v > .95) & (noise(c, .2, .5, seed + 9) > .5), "s3")
        for _ in range(int(w // 24)): a, b, l = d.uniform(0, w), q + d.uniform(.8, wide - .8), d.uniform(3, 11); c.rect(a, b, l, .17, f"{k}{max(0, n0 - 2)}")
        if d.random() < .7: a, b = d.uniform(4, w - 4), q + wide * d.uniform(.35, .65); c.ring(a, b, .8, f"{k}{max(0, n0 - 2)}", f"{k}{n0 - 1}")
        c.rect(0, q, w, .17, f"{k}{n0 + 1}"); c.rect(0, q + wide - .34, w, .34, f"{k}{max(0, n0 - 2)}")
    c.specks(0, 0, w, h, int(w * h // 40), -1, 3); c.save(name, grain)


def shell():
    wood("cf_beam", 128, 16, "w3", 9101, 16, .5); wood("cf_slat", 128, 16, "w2", 9102, 4, .6); wood("cf_frame", 128, 16, "w1", 9103, 8, .6); wood("cf_red", 128, 32, "r1", 9104, 32, .5)
    # 회칠 벽 한 장: 흙손 자국, 처마와 창 밑의 물때, 가는 금, 밑동의 이끼
    HUSH["cf_plaster"] = (.60, 1., .85); w, h = 180, 190; c = Canvas(w, h, "s5", 9110); y, x = grid(c); n, f, t = noise(c, .05, .06, 3), noise(c, .34, .22, 5), noise(c, .16, .5, 8)
    ink(c, n * .85 + f * .15 > .62, "s6"); ink(c, n * .8 + f * .2 < .27, "s4")
    run = noise(c, .28, .010, 7); ink(c, (run * .75 + .5 * np.exp(-(y - 8) / 26.) > .80) & (y > 6), "s3"); ink(c, (run * .7 + .42 * np.exp(-(y - 8) / 16.) > .86) & (y > 6), "s2")
    for a, b in ((104, 142), (164, 150), (24, 118)):      # 나무 모서리에서 흘러내린 녹물
        m = (np.abs(x - a) < 5 * run + .6) & (y > b) & (y < b + 60 * noise(c, .5, .001, a)); ink(c, m & (f > .38), "s3"); ink(c, m & (f > .62), "w4")
    for a, b, l in ((152, 60, 40), (10, 40, 52), (166, 118, 30)):
        q = a
        for j in np.arange(0, l, .5): q += c.d.uniform(-.5, .5); c.rect(q, b + j, .17, .7, "s1"); c.rect(q + .17, b + j, .17, .7, "s6")
    for a, b, r in ((12, 160, 5),):      # 떨어져 나간 회칠 밑의 흙벽
        e = np.hypot((x - a) / 1.5, y - b) + (f - .5) * 7; ink(c, e < r, "s2"); ink(c, e < r - .6, "w3"); ink(c, (e < r - .6) & (f > .55), "w2"); ink(c, (e >= r) & (e < r + .4), "s6")
    ink(c, (y > h - 22 * noise(c, .12, .01, 6) - 2) & (f > .40), "s3"); ink(c, (y > h - 11 * noise(c, .16, .01, 9) - 1) & (f > .48), "g2"); ink(c, (y > h - 6 * noise(c, .2, .01, 4)) & (f > .40), "g1"); c.specks(0, 0, w, h, 260, -1, 3); c.save("cf_plaster", .8)
    # 세로 널벽(한 장 2 m): 널마다 색이 다르고 못 자국과 밑동의 물때
    w, h = 64, 80; c = Canvas(w, h, "w2", 9111); y, x = grid(c); d = c.d
    for i, q in enumerate(np.arange(0, w, 5.333)):
        m = (x >= q) & (x < q + 5.333); v = np.sin((x + 1.2 * np.sin(y * .06 + i * 2)) * 3.1 + i) * .5 + (noise(c, .9, .05, 40 + i) - .5) * 2.2 + (i % 3 - 1) * .5; ink(c, m & (v > .6), "w3"); ink(c, m & (v < -.8), "w1"); c.rect(q, 0, .5, h, "k1"); c.rect(q + .5, 0, .17, h, "w4")
        [c.rect(q + e, b, .34, .34, "k2") for e in (1.4, 4.4) for b in (3, 40, 76)]
    ink(c, (y > h - 13 * noise(c, .2, .01, 6)) & (noise(c, .6, .5, 7) > .42), "w1"); ink(c, (y > h - 6 * noise(c, .2, .01, 3)) & (noise(c, .6, .5, 9) > .5), "g1"); c.specks(0, 0, w, h, 90, -1, 3); c.save("cf_board", .6)
    # 현관 바닥: 닳은 육각 타일
    w, h = 64, 32; c = Canvas(w, h, "k3", 9112); d = c.d; s = 4.
    for j in range(-1, 11):
        for i in range(-1, 18): a, b = i * s + (j % 2) * s / 2 + 2, j * 3.2 + 1.6; k = d.choice(["s4", "s3", "s4", "s5"]) if (i + 2 * (j % 2) + j) % 3 else d.choice(["r1", "r2", "w2"]); c.ring(a, b, 1.72, k, k); c.rect(a - 1.1, b - 1.5, 1.6, .17, "s6" if k[0] == "s" else "p1")
    c.specks(0, 0, w, h, 90, -1, 4); ink(c, noise(c, .12, .12, 3) > .70, "s2"); c.save("cf_hex", .6)
    c = Canvas(32, 8, "w4", 9113); c.rect(0, 0, 32, 1, "o4"); c.rect(0, 1, 32, .5, "o5"); c.rect(0, 5, 32, 3, "w2"); c.specks(0, 0, 32, 8, 20); c.save("cf_brass", .5)
    c = Canvas(16, 16, "k2", 9114); c.specks(0, 0, 16, 16, 30, 1); c.save("cf_iron", .5)
    # 간판 판과 글자. 글자는 여러 겹 겹쳐 두께를 낸다
    for nm, k in (("cf_name", "o5"), ("cf_name_side", "w2")): c = Canvas(58, 11, None, 9115); [c.text("喫茶 三角窓", 29, 5. + e, 8.4, k, 70 if k == "o5" else None, "min", bold=1) for e in (0, .34, .68, 1.)]; c.save(nm, .3)
    # 세모 등 간판: 젖빛 유리에 커피잔
    w = 24; c = Canvas(w, 22, None, 9116); y, x = grid(c); m = np.abs(x - 12) < y * .53; ink(c, m, "o5"); c.g[m] = 120; e = m & ((np.abs(x - 12) > y * .53 - 1.1) | (y > 20.7)); ink(c, e, "w1"); c.g[e] = 0
    c.rect(8.2, 13, 6.6, 4.2, "w1"); c.rect(9, 17.2, 5, .8, "w1"); c.rect(14.8, 13.8, 1.8, .7, "w1"); c.rect(16, 13.8, .7, 2.4, "w1"); c.rect(14.8, 15.6, 1.8, .7, "w1"); c.rect(7, 18.5, 9.4, .7, "w1"); [c.rect(q, 9.2 + o, .6, 2.4, "w2") for q, o in ((10, .4), (12, 0), (14, .5))]; c.save("cf_mark", .3)
    # 차림표와 문에 건 패
    w, h = 18, 24; c = Canvas(w, h, "k2", 9117); c.edge(0, 0, w, h, "w3", "w1", 1.); c.text("本日の珈琲", 9, 4, 2.8, PAPER, None, "min", bold=1)
    for i, (a, b) in enumerate((("ブレンド", "四五〇"), ("深煎り", "五〇〇"), ("ミルク", "四八〇"), ("プリン", "三八〇"))): c.text(a, 6.4, 8.6 + i * 3.6, 1.9, "s5", None, "min"); c.text(b, 13.8, 8.6 + i * 3.6, 1.7, "o5", None, "min"); c.rect(2.4, 10.2 + i * 3.6, 13.2, .17, "k3")
    c.save("cf_menu", .3)
    c = Canvas(8, 4, "s6", 9118); c.edge(0, 0, 8, 4, "w3", "w2", .34); c.text("営業中", 4, 2, 2.2, "r2", None, "min", bold=1); c.save("cf_open", .2)


def room():
    c = Canvas(64, 64, "s5", 9120); [c.rect(i * 8, j * 8, 8, 8, "k2" if (i + j) % 2 else "s4") for i in range(8) for j in range(8)]; [c.edge(i * 8, j * 8, 8, 8, None, "k1", .17) for i in range(8) for j in range(8)]; c.specks(0, 0, 64, 64, 120); c.save("cf_check", .5)
    c = Canvas(64, 64, "w4", 9121); f = noise(c, .3, .3, 3); c.specks(0, 0, 64, 64, 60); c.save("cf_warm", .5)
    # 아래층 뒷벽: 허리까지 널, 그 위로 액자와 벽시계. 선반은 입체로 따로 단다
    w, h = 160, 72; c = Canvas(w, h, "o1", 9122); f = noise(c, .12, .12, 4); [c.rect(x, 40, .5, 32, "k1") or c.rect(x + .5, 40, .17, 32, "w4") for x in np.arange(0, w, 6)]
    c.rect(0, 40, w, 32, "w2"); [c.rect(x, 40, .4, 32, "w1") for x in np.arange(0, w, 6)]; c.rect(0, 38.6, w, 1.8, "w3"); c.rect(0, 40.4, w, .4, "k1")
    for x, y, a, b, k in ((8, 12, 16, 12, "b2"), (28, 9, 10, 14, "r1"), (134, 11, 18, 13, "t2")): c.rect(x, y, a, b, "w1"); c.rect(x + 1, y + 1, a - 2, b - 2, "s5"); c.rect(x + 2, y + 2, a - 4, b - 4, k); c.rect(x + 2, y + b * .55, a - 4, b * .3, k[0] + str(int(k[1]) + 1)); c.ring(x + a * .6, y + b * .38, 1.3, "o4", "o5")
    c.ring(124, 14, 4.4, "w1", "s6", 30); c.rect(123.8, 11, .4, 3.2, "k1"); c.rect(124, 13.8, 2.4, .4, "k1"); c.save("cf_back", .5)
    # 위층 뒷벽: 책장이 벽을 채우고 가운데는 큰 그림
    w, h = 160, 96; c = Canvas(w, h, "w3", 9123); d = c.d; f = noise(c, .12, .12, 6); ink(c, f > .55, "w4")
    for X in (6, 40, 116):
        c.rect(X, 8, 32, 88, "w1"); c.edge(X, 8, 32, 88, "w3", "k1", .6)
        for y in range(10, 90, 15):
            c.rect(X + 1.4, y, 29, 13, "k1"); c.rect(X + 1.2, y + 13, 29.6, 1.6, "w3"); q = X + 2
            while q < X + 28:
                a, b = d.uniform(1, 2.6), d.uniform(7.5, 11.8); k = d.choice(["r1", "r2", "b2", "b3", "g2", "t2", "w4", "s4", "s5", "o2", "v2"]); c.rect(q, y + 13 - b, a, b, k); c.rect(q, y + 13 - b, .3, b, k[0] + str(int(k[1]) + 1)); c.rect(q, y + 14.6 - b, a, .4, "o4"); q += a + (.1 if d.random() < .85 else d.uniform(2, 6))
    c.rect(78, 22, 34, 30, "w1"); c.rect(80, 24, 30, 26, "b3"); c.rect(80, 36, 30, 14, "b1"); c.ring(100, 31, 3, "o4", "o5"); [c.rect(80 + i * 3, 37 + (i * 7) % 11, 5, .5, "o3") for i in range(9)]; c.save("cf_loft", .5)
    c = Canvas(32, 16, "r1", 9124); f = noise(c, .4, .3, 3); ink(c, f > .56, "r2"); ink(c, f > .74, "r3"); ink(c, f < .3, "r0"); [c.rect(x, 0, .34, 16, "r0") for x in range(0, 32, 4)]; c.save("cf_velvet", .4)
    c = Canvas(32, 16, "t2", 9125); c.rect(0, 0, 32, 3, "t3"); c.rect(0, 13, 32, 3, "o4"); c.rect(0, 3, 32, .4, "t4"); c.specks(0, 0, 32, 16, 20); c.save("cf_shade", .3)
    c = Canvas(16, 8, "o5", 9126); c.g[:] = 235; c.save("cf_bulb", 0)


def draw(): shell(); room()
