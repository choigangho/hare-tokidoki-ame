"""철길 옆 앞줄의 두 집(B2392 흰 찻집, B2388 문구점). 치수는 본편 뼈대, 생김은 원본 사진을 따르고 이름과 글자는 지어냈다. 이름은 fr_ 로 시작한다."""
import numpy as np
from brush import CLEAR, HUSH, STEP
from own.outer import Canvas, grid, noise, ink
from own.office import run, rust, U
from own.white import masonry


def draw():
    # ---- 찻집 옆 축대 8 x 4 m. 원본처럼 각진 갈색 막돌을 맞물리고 틈을 시멘트로 메웠다
    HUSH["fr_rock"] = (.18, .92, .55)
    def wet(c):      # 마감 띠 밑에서 흘러내린 물때, 틈에 낀 이끼
        d = c.d
        for _ in range(7):
            x, q = d.uniform(0, 250), d.uniform(1, 5)
            for i in range(int(q * 2)): c.shift(x + i * .5, 20 + d.uniform(0, 3), .5, d.uniform(12, 70) * (1 - abs(i / q - 1) * .6), -1, None)
        ink(c, (c.a == STEP["s3"]) & (noise(c, .06, .05, 3) > .68) & (noise(c, .5, .5, 4) > .42), "g2")
    masonry("fr_rock", 256, 128, 10.5, 9611, ["w3", "w4", "w3", "w4", "s3", "w3", "w4"], after=wet)
    # ---- 찻집 앞벽 9.0 x 7.4 m. 창 밑과 턱 밑의 물자국, 벽에 바로 쓴 푸른 글씨
    w, h = 9 * U, 7.4 * U; c = Canvas(w, h, "s6", 9701); d = c.d; HUSH["fr_white"] = (.10, .95, .75); Y = lambda y: (7.05 - y) * U
    for q in (1.04, 2.52, 4.0, 4.91, 6.4, 7.91): run(c, q * U - .5, Y(4.6), 1.4, d.uniform(16, 25), d, "s4", "s5")
    for _ in range(30): run(c, d.uniform(0, w), d.choice([0, Y(3.72)]), d.choice([.34, .5, .8, 1.3]), d.uniform(8, 40), d, "s5", "s5")
    for q, y in ((3.0, 4.3), (8.4, 6.2), (.5, 3.0), (7.6, 3.1), (4.4, 6.6)): rust(c, q * U, Y(y), d.uniform(8, 20), d)
    for x0, y0, s in ((250, 95, -1), (70, 130, 1)):
        x, y = x0, y0
        for _ in range(14): q, r = x + d.uniform(.2, 1.8) * s, y + d.uniform(1, 3); c.line(x, y, q, r, "s4", None, .17); x, y = q, r
    c.text("風待ち茶房", 5.35 * U, Y(4.36), 12, "b2", None, "go", bold=1)
    x, y = 7.5 * U, Y(4.16); c.rect(x, y - 2.4, 6, 4.4, "b2"); c.rect(x + .6, y - 1.8, 4.8, 3.2, "s6"); c.ring(x + 6.6, y - .4, 1.4, "b2"); [c.rect(x + 1 + i * 1.8, y - 5.6 + i % 2, .5, 2.2, "b2") for i in range(3)]
    y, x = grid(c); ink(c, (y > h - 22 * noise(c, .1, .1, 5)) & (noise(c, .4, .3, 6) > .5), "s4"); ink(c, (y > h - 9 * noise(c, .1, .1, 7)) & (noise(c, .6, .4, 8) > .5), "g2"); c.save("fr_white", .25)
    # 칠한 관과 난간: 무늬가 되풀이되지 않게 거의 민무늬로 두고 칠이 까진 자리만 드문드문
    c = Canvas(128, 32, "s5", 9612); d = c.d; HUSH["fr_tube"] = (.1, 1., .7); [c.rect(d.uniform(0, 124), d.uniform(0, 31), d.uniform(.5, 3), .34, d.choice(["s4", "s4", "w4"])) for _ in range(26)]; c.save("fr_tube", .2)
    # 옆벽
    w, h = 5 * U, 7.4 * U; c = Canvas(w, h, "s6", 9702); d = c.d; HUSH["fr_side"] = (.10, .92, .75)
    for _ in range(26): run(c, d.uniform(0, w), d.choice([0, 0, 104]), d.choice([.34, .6, 1.1]), d.uniform(10, 60), d, "s5", "s5")
    for _ in range(5): rust(c, d.uniform(4, w - 4), d.uniform(8, 150), d.uniform(8, 20), d)
    y, x = grid(c); ink(c, (y > h - 26 * noise(c, .1, .1, 5)) & (noise(c, .4, .3, 6) > .48), "s4"); ink(c, (y > h - 12 * noise(c, .1, .1, 7)) & (noise(c, .6, .4, 8) > .48), "g2"); c.save("fr_side", .25)
    # 갈색 주름 셔터 1.4 x 1.2 m
    c = Canvas(45, 77, "w2", 9703); d = c.d; HUSH["fr_shut"] = (.1, 1., .7)
    for i in range(33): y = i * 2.4; c.rect(0, y, 45, .5, "w4"); c.rect(0, y + 1.7, 45, .7, "k2"); [c.rect(d.uniform(0, 42), y + .7, d.uniform(1, 5), .34, d.choice(["w3", "w1"])) for _ in range(3)]
    c.save("fr_shut", .3)
    # 푸른 덧창
    c = Canvas(24, 48, "b3", 9704); d = c.d; HUSH["fr_blue"] = (.1, 1.05, .85)
    for i in range(24): y = 1 + i * 1.95; c.rect(1.4, y, 21.2, .5, "b4"); c.rect(1.4, y + 1.25, 21.2, .6, "b1")
    for x in (0, 11.3, 22.6): c.rect(x, 0, 1.4, 48, "b3"); c.rect(x, 0, .34, 48, "b4"); c.rect(x + 1.1, 0, .34, 48, "b1")
    for y in (0, 46.6): c.rect(0, y, 24, 1.4, "b3"); c.rect(0, y, 24, .34, "b4")
    for _ in range(12): c.rect(d.uniform(0, 23), d.uniform(0, 46), d.uniform(.5, 1.4), .5, "s4")
    c.save("fr_blue", .3)
    # 흰 타일 굽
    c = Canvas(33.6, 33.6, "s4", 9705); d = c.d; HUSH["fr_tile"] = (.1, .95, .7)
    for j in range(7):
        for i in range(7): c.rect(i * 4.8 + .25, j * 4.8 + .25, 4.35, 4.35, d.choice(["s6", "s6", "s6", "s5"])); c.rect(i * 4.8 + .25, j * 4.8 + 4.2, 4.35, .34, "s4")
    c.save("fr_tile", .4)
    # 덧창에 붙인 차림표와 그림 두 장
    c = Canvas(12, 30, "b3", 9706); d = c.d
    for i in range(15): c.rect(0, i * 2, 12, .4, "b4"); c.rect(0, i * 2 + 1.4, 12, .5, "b1")
    c.rect(1.4, 2, 9, 12, "o5"); [c.rect(2.6, 4 + i * 1.7, q, .5, "k3") for i, q in enumerate((5, 6.4, 4.2, 6, 5))]; c.rect(2, 16, 8, 11, "o4"); c.rect(2.7, 17, 6.6, 6, "t3"); c.ring(6, 20, 1.7, "s6"); c.rect(3.4, 24.4, 5, .6, "r1"); c.save("fr_note", .3)
    # 파란 둥근 표지, 세로 간판, 초록 차양
    c = Canvas(20, 20, "b3", 9707); c.ring(10, 10, 8.6, "s6"); c.text("茶", 10, 10, 10, "s6", None, "go"); y, x = grid(c); c.a[np.hypot(x - 10, y - 10) > 9.6] = CLEAR; c.save("fr_round", .2)
    c = Canvas(14, 58, "s6", 9708); c.g[:] = 60; c.edge(0, 0, 14, 58, "k3", "k2", .7); c.text("汐文堂", 7, 24, 12, "b1", None, "min", down=True); c.rect(2, 47, 10, 7, "r2"); c.text("文具", 7, 50.5, 4.6, "s6", None, "go", bold=1); c.save("fr_sign", .3)
    c = Canvas(76, 40, "g2", 9709); d = c.d; HUSH["fr_awn"] = (.12, 1., .8)
    for q in np.arange(0, 76, 12.6): c.rect(q, 0, .4, 40, "g1"); c.rect(q + .5, 0, .5, 40, "g3")
    [run(c, d.uniform(0, 75), 0, d.choice([.5, 1]), d.uniform(12, 38), d, "g1", "g1") for _ in range(18)]; c.save("fr_awn", .3)
    c = Canvas(76, 7, "g2", 9710); c.rect(0, 0, 76, .5, "g3"); c.text("ノート・鉛筆・絵の具", 38, 3.6, 4.6, "s6", None, "go", bold=1); c.save("fr_brim", .3)
    # 문구점 앞벽 6.4 x 6.6 m
    w, h = 6.4 * U, 7. * U; c = Canvas(w, h, "o5", 9711); d = c.d; HUSH["fr_cream"] = (.10, .92, .5); Y = lambda y: (6.75 - y) * U
    for q in (1.1, 2.5, 3.93, 5.55): run(c, q * U - .5, Y(4.8), 1.3, d.uniform(14, 26), d, "w5", "s5")
    for _ in range(26): run(c, d.uniform(0, w), d.choice([0, 0, Y(3.6)]), d.choice([.34, .6, 1.2]), d.uniform(8, 44), d, "w5", "s5")
    y, x = grid(c); ink(c, (y > h - 20 * noise(c, .1, .1, 5)) & (noise(c, .4, .3, 6) > .5), "s4"); ink(c, (y > h - 8 * noise(c, .1, .1, 7)) & (noise(c, .6, .4, 8) > .5), "g2"); c.save("fr_cream", .25)
    # 맨 위층의 갈색 널과 검은 기둥
    c = Canvas(58, 87, "w3", 9712); d = c.d; HUSH["fr_board"] = (.12, 1., .75)
    for i in range(15): x = i * 3.9; c.rect(x, 0, 3.6, 87, d.choice(["w3", "w3", "w2", "w4"])); c.rect(x + 3.6, 0, .34, 87, "k2"); c.rect(x, 0, .34, 87, "w4"); [c.rect(x + d.uniform(.5, 3), d.uniform(0, 80), .2, d.uniform(3, 12), "w1") for _ in range(4)]
    c.save("fr_board", .3)
    # 문구점 안: 형광등 아래 공책과 물감이 쌓인 선반
    w, h = 5 * U, 2.6 * U; c = Canvas(w, h, "s5", 9713); d = c.d; HUSH["fr_shelf"] = (.15, 1., .9); c.g[:] = 60
    for k in range(4):
        x0 = 3 + k * 39.5; c.rect(x0, 8, 37, 70, "w4", 40)
        for j, y in enumerate((20, 32, 44, 56, 68)):
            q = x0 + 1.2
            while q < x0 + 34:
                t = (k + j) % 3
                if t == 0: a = d.uniform(3.4, 5); n = d.randint(3, 6); [c.rect(q, y - 1.3 * (i + 1), a, 1.1, d.choice(["r2", "b3", "o4", "g3", "t3", "s6"]), 70) for i in range(n)]
                elif t == 1: a = d.uniform(1, 2); b = d.uniform(6, 9.6); c.rect(q, y - b, a, b, d.choice(["r1", "b2", "o5", "g2", "t2", "w2", "s6"]), 60)
                else: a = 3; c.rect(q, y - 4, a, 4, "o5", 60); [c.rect(q + .3 + i * .6, y - 7.4 + i % 2, .4, 3.6, d.choice(["r2", "b3", "g3", "o4", "k3"]), 60) for i in range(4)]
                q += a + d.uniform(.2, 1)
            c.rect(x0, y, 37, 1, "w2", 30)
    c.save("fr_shelf", .3)
    # 찻집 이층 방의 뒷벽: 짙은 널, 그림, 찻잔 선반, 괘종시계
    w, h = 7 * U, 2.6 * U; c = Canvas(w, h, "w3", 9714); d = c.d; HUSH["fr_tea"] = (.2, 1., .85); c.g[:] = 25; c.rect(0, 0, w, 46, "o4", 40)
    for q in np.arange(0, w, 7): c.rect(q, 46, .4, 38, "w1", 10)
    c.rect(0, 45, w, 1.4, "w1"); 
    for x, a, b, k in ((14, 22, 17, "b3"), (96, 15, 20, "g2"), (176, 24, 16, "t2")): c.rect(x, 14, a, b, "w1"); c.rect(x + 1.2, 15.2, a - 2.4, b - 2.4, k, 40); c.rect(x + 1.2, 15.2 + b * .5, a - 2.4, b * .4, "o5", 40); c.ring(x + a * .6, 20, 2, "s6")
    for y in (18, 30, 42):
        c.rect(46, y, 40, 1, "w1"); [(c.rect(47.5 + i * 4.2, y - 2.6, 2.6, 2.6, d.choice(["s6", "b3", "o5", "r2", "t3"]), 60), c.rect(50.1 + i * 4.2, y - 2, .7, 1.2, "s5", 60)) for i in range(9)]
    c.rect(136, 8, 12, 34, "w1"); c.edge(136, 8, 12, 34, "w4", "k1", .5); c.ring(142, 15, 4, "o6" if "o6" in STEP else "o5", "o5"); c.rect(141.8, 12, .5, 3.2, "k1"); c.rect(142, 14.8, 2.4, .5, "k1"); c.ring(142, 34, 2, "o4"); c.save("fr_tea", .3)
