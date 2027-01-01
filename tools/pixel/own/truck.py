"""포장마차 트럭(QuietTruck.gd)의 그림. 낡은 민트색 작은 짐차에 나무집을 얹은 라멘집. 상표는 없고 이름과 번호는 지어냈다.
이름은 yr_ 로 시작한다. 한 눈금이 1/32 m. 사람은 under.py 의 것을 그대로 쓴다."""
import numpy as np
from brush import Canvas, STEP
from own.family import poly, S
from own.park import arch, glass, U


def rust(c, n, x0, y0, w, h, run=5):
    """칠이 일어난 자리: 작은 점이 뭉쳐 번지고, 큰 것에서는 녹물이 가늘게 흐른다"""
    d = c.d
    for _ in range(n):
        x, y, r = d.uniform(x0, x0 + w), d.uniform(y0, y0 + h), abs(d.gauss(.5, .35)) + .25
        for _ in range(int(10 * r) + 3): a, b = d.gauss(0, r), d.gauss(0, r * .6); c.rect(x + a, y + b, d.uniform(.17, .5), .17 if d.random() < .5 else .34, "w4" if abs(a) + abs(b) > r * .8 else "w2")
        if r > .6: c.shift(x, y + r * .4, .17, d.uniform(1, run), -1); c.shift(x + .34, y + r * .4, .17, d.uniform(.6, run * .6), -1)


def paint(w, h, seed, k="t4", dirt=1.):
    """오래된 민트색 칠. 어깨는 볕에 바래고 밑단은 흙먼지로 가라앉는다"""
    c = Canvas(w, h, k, seed, scale=S); d = c.d
    c.fade(0, 0, w, h * .34, 1, .5, 0); [c.shift(d.uniform(0, w), d.uniform(0, h), d.uniform(.5, 3), .17, d.choice([-1, 1])) for _ in range(int(w * h / 40))]
    c.fade(0, h * .66, w, h * .34, -1, 0, .9)
    for _ in range(int(w * dirt)): c.rect(d.uniform(0, w), h - abs(d.gauss(0, 2.6)), d.uniform(.3, 1.2), .3, d.choice(["w4", "s2", "s3"]))
    return c


def planks(name, w, h, board, seed, down=True, top=3, wear=1.):
    """널. 널마다 나뭇결은 다르되 색은 한 가지로 가라앉힌다"""
    c = Canvas(w, h, f"w{top}", seed, scale=S); d = c.d; n = int((w if down else h) / board + .5); L = h if down else w
    R = (lambda a, b, x, y, k: c.rect(a, b, x, y, k)) if down else (lambda a, b, x, y, k: c.rect(b, a, y, x, k))
    T = (lambda a, b, x, y, k: c.shift(a, b, x, y, k)) if down else (lambda a, b, x, y, k: c.shift(b, a, y, x, k))
    for i in range(n):
        x = i * board
        if d.random() < .28: T(x, 0, board, L, -1)
        for _ in range(int(board * 1.5)): T(x + d.uniform(.3, board - .5), d.uniform(-6, L), .28, d.uniform(6, L * .8), d.choice([-1, -1, 1]))
        if d.random() < .55: q, z = x + board * d.uniform(.3, .7), d.uniform(4, L - 4); R(q - .5, z - .7, 1., 1.4, "w1"); R(q - .2, z - .3, .4, .6, "w2")
        R(x, 0, .42, L, "w1"); T(x + .42, 0, .3, L, 1)
        for z in (2.2, L - 2.2): R(x + board * .5 - .15, z, .32, .32, "k2")
    if down: c.fade(0, h * .74, w, h * .26, -1, 0, .7 * wear); [c.rect(d.uniform(0, w), h - abs(d.gauss(0, 2.2)), d.uniform(.4, 1.4), .3, "s3") for _ in range(int(w * .4 * wear))]
    c.save(name, .7)


def cab():
    # 머리: 앞이 살짝 누운 둥근 상자. 크림색 지붕과 띠
    L, H = 35.2, 48.; X = lambda z: (z + 1.76) * U; Y = lambda y: (1.75 - y) * U; c = paint(L, H, 2100)
    c.rect(0, 0, L, Y(1.56), "s6"); c.rect(0, Y(1.565), L, .35, "t3")
    q = [(X(-1.33), Y(1.50)), (X(-.83), Y(1.51)), (X(-.83), Y(1.05)), (X(-1.52), Y(1.05))]; m = np.mean(q, 0)
    poly(c, [(x + np.sign(x - m[0]) * 1.1, y + np.sign(y - m[1]) * 1.1) for x, y in q], "s5"); poly(c, [(x + np.sign(x - m[0]) * .6, y + np.sign(y - m[1]) * .6) for x, y in q], "k2"); glass(c, q, 21, ((X(-1.08), X(-.90), 8),)); c.rect(X(-1.37), Y(1.49), .5, 14, "k2")
    c.rect(0, Y(.965), L, 1.5, "s6"); c.rect(0, Y(.965) + 1.5, L, .3, "t3"); c.rect(0, Y(.985), L, .3, "t6")      # 크림색 띠
    c.rect(X(-.76), Y(1.55), .3, 36, "t2"); c.rect(X(-1.46), Y(1.02), .3, 12.4, "t2"); c.rect(X(-1.46), Y(.66), .3, 2, "t2"); c.line(X(-1.46), Y(.64), X(-1.30), Y(.42), "t2", None, .3); c.rect(X(-1.30), Y(.42), 17.4, .3, "t2")
    c.slab(X(-.93), Y(.90), 4.4, 1., "s5", "s6", "s2"); [c.slab(X(-.74), Y(y), 1.1, 1.8, "s4", "s5", "s1") for y in (1.2, .62)]; c.ring(X(-1.56), Y(.80), .9, "o3", "o5")      # 손잡이, 경첩, 옆 깜빡이
    rust(c, 9, 0, Y(.44), L, 4); rust(c, 3, X(-.9), Y(.9), 5, 2, 3); c.rect(0, H - 2.4, L, 2.4, "k2"); arch(c, X(-1.28), 9.4, Y(0.) - 7.6 + 7.6); c.save("yr_side", .35)
    W = 45; c = paint(W, H, 2101); Z = lambda x: x * U + W / 2; c.rect(0, 0, W, Y(1.575), "s6")
    for a, b in ((-.54, -.02), (.02, .54)):      # 가운데를 나눈 앞유리
        q = [(Z(a), Y(1.50)), (Z(b), Y(1.50)), (Z(b + (.03 if b > .1 else 0)), Y(1.07)), (Z(a - (.03 if a < -.1 else 0)), Y(1.07))]; c.slab(q[3][0] - 1.1, q[0][1] - 1.1, q[2][0] - q[3][0] + 2.2, q[2][1] - q[0][1] + 2.2, "s5", "s6", "s2"); c.rect(q[3][0] - .5, q[0][1] - .5, q[2][0] - q[3][0] + 1, q[2][1] - q[0][1] + 1, "k2"); glass(c, q, 22, ((Z(a) + 4, Z(a) + 12, 6),)); c.line(Z(a) + 3, Y(1.07), Z(a) + 13, Y(1.14), "k1", None, .5)
    c.slab(Z(-.50), Y(1.16), 5, 3.2, "s6", "s6", "s4"); c.text("営業中", Z(-.50) + 2.5, Y(1.16) + 1.6, 1.5, "r3")
    c.rect(0, Y(.965), W, 1.5, "s6"); c.rect(0, Y(.965) + 1.5, W, .3, "t3")
    for i in range(4): c.rect(Z(-.25), Y(.86) + i * 2.3, 16, 1.1, "t2"); c.rect(Z(-.25), Y(.86) + i * 2.3 + 1.1, 16, .3, "t6")      # 숨구멍
    for s in (-1, 1): c.ring(Z(s * .45), Y(.76), 4.9, "t3", "t3"); c.slab(Z(s * .45) - 2.2, Y(.555), 4.4, 1.6, "o4", "o5", "o2")
    rust(c, 7, 0, Y(.50), W, 5); rust(c, 2, Z(-.3), Y(.7), 18, 2, 3); c.rect(0, H - 2, W, 2, "k2"); c.save("yr_front", .35)
    c = paint(W, H, 2102, "t3", .4); glass(c, [(10, Y(1.5)), (35, Y(1.5)), (35, Y(1.14)), (10, Y(1.14))], 23); c.edge(10, Y(1.5), 25, .36 * U, "k2", "k2", .6); c.save("yr_back", .35)
    c = Canvas(64, 64, "s6", 2103, scale=S); d = c.d; [c.shift(d.uniform(0, 60), d.uniform(0, 60), d.uniform(.6, 4), .17, -1) for _ in range(90)]; [c.rect(d.uniform(0, 63), d.uniform(0, 63), d.uniform(.3, .9), .35, d.choice(["s4", "w5", "s3"])) for _ in range(70)]; c.save("yr_cream", .5)
    c = paint(64, 32, 2104, "t4", .3); rust(c, 7, 2, 2, 60, 22); c.save("yr_mint", .5)
    c = Canvas(12, 12, None, 2105, scale=S); c.ring(6, 6, 5.6, "s3", "s5"); c.ring(6, 6, 4.5, "s2", "o5"); [c.line(x, 2.4, x, 9.6, "s6", None, .3) for x in (3.4, 4.7, 6, 7.3, 8.6)]; c.ring(4.7, 4.4, 1.3, "s6", "s6"); c.save("yr_eye", .25)
    c = Canvas(12, 6, "o6", 2106, scale=S); c.edge(0, 0, 12, 6, "s6", "s3", .4); c.text("か・10 27", 6, 3.2, 2.7, "g2"); c.rect(1, 1.1, .5, .5, "s2"); c.rect(10.5, 1.1, .5, .5, "s2"); c.save("yr_plate", .2)
    c = Canvas(5, 8, "r3", 2107, scale=S); c.edge(0, 0, 5, 8, "s5", "s2", .5); c.rect(.6, .6, 3.8, 3.8, "r4"); c.rect(.6, 4.6, 3.8, 2.6, "o4"); [c.rect(x, .6, .2, 6.6, "r2") for x in (1.6, 2.7, 3.7)]; c.save("yr_tail", .2)


def house():
    planks("yr_plank", 74, 50, 4.9, 2110); planks("yr_lap", 74, 34, 4.1, 2111, False); planks("yr_pale", 64, 24, 6.2, 2112, False, 5, 0)
    c = Canvas(64, 16, "w2", 2113, scale=S); d = c.d; [c.shift(d.uniform(-6, 60), d.uniform(0, 16), d.uniform(6, 30), .3, d.choice([-1, 1, 1])) for _ in range(70)]; c.save("yr_post", .6)
    c = Canvas(64, 48, "r2", 2114, scale=S); d = c.d      # 기와막대 지붕: 벽돌색 칠이 볕에 바래고 처마 끝에 녹이 돈다
    c.fade(0, 0, 64, 30, 1, .55, 0); [c.shift(d.uniform(0, 64), d.uniform(-4, 30), .17, d.uniform(4, 20), d.choice([1, 1, -1])) for _ in range(150)]; c.fade(0, 34, 64, 14, -1, 0, .8); [c.rect(0, y, 64, .35, "r1") for y in (16, 32)]; rust(c, 16, 0, 36, 64, 10, 2); c.save("yr_roof", .6)
    c = Canvas(54, 10, "r3", 2115, scale=S); d = c.d      # 포렴 네 폭
    [c.shift(x + d.uniform(0, 12), 0, .5, 10, -1) for x in range(0, 54, 4)]; c.fade(0, 0, 54, 10, -1, 0, .5); [c.text(t, 6.75 + i * 13.5, 5.3, 7.4, "s6", bold=.3) for i, t in enumerate("ラーメン")]; [c.rect(x, 0, .4, 10, "r1") for x in (13.3, 26.8, 40.3)]; c.rect(0, 0, 54, .7, "r1"); c.rect(0, 9.5, 54, .5, "r1"); c.save("yr_noren", .5)
    c = Canvas(18, 18, "o5", 2116, scale=S); c.g[:] = 205; c.fade(0, 0, 18, 18, -1, .5, 0); c.rect(1, 9.2, 16, 8, "o4", 150); [c.rect(x, 1, .5, 16, "o3", 90) for x in np.arange(2.5, 17, 2.4)]; c.rect(0, 8.6, 18, .7, "w1", 0); c.rect(8.6, 0, .8, 18, "w1", 0); c.edge(0, 0, 18, 18, "w2", "w1", 1.); c.save("yr_win", .3)
    c = Canvas(64, 5, "t4", 2117, scale=S); c.fade(0, 0, 64, 5, -1, 0, .6); [c.text(t, x, 2.6, 4.2, "t1", bold=.4) for t, x in (("中", 7), ("華", 13), ("そ", 19), ("ば", 25), ("夕", 41), ("凪", 48), ("軒", 55))]; rust(c, 5, 2, 1, 60, 3, 1.5); c.save("yr_name", .35)


def kitchen():
    c = Canvas(32, 32, "s5", 2120, scale=S); d = c.d; [c.shift(d.uniform(-4, 30), d.uniform(0, 32), d.uniform(4, 20), .25, d.choice([-1, 1])) for _ in range(60)]; [c.rect(d.uniform(0, 31), d.uniform(0, 31), .5, .3, "w4") for _ in range(10)]; c.save("yr_steel", .4)
    c = Canvas(24, 9, "s4", 2121, scale=S)      # 고명 통: 돼지고기, 죽순, 파, 달걀
    for i, k in enumerate(("w4", "o3", "g4", "s6")):
        x = .5 + i * 5.9; c.slab(x, .5, 5.4, 8, "s2", "s6", "s3"); c.rect(x + .6, 1.1, 4.2, 6.8, k)
        for _ in range(16):
            a, b = x + .7 + c.d.uniform(0, 3.2), 1.2 + c.d.uniform(0, 5.8)
            if i == 0: c.ring(a + .5, b + .4, .8, "w3", "w5"); c.rect(a + .2, b + .2, .5, .3, "r5")
            elif i == 1: c.rect(a, b, 1.1, .35, c.d.choice(["o2", "w5"]))
            elif i == 2: c.rect(a, b, .5, .4, c.d.choice(["g5", "g3", "s6"]))
        if i == 3: [c.ring(x + 1.8 + 1.9 * (j % 2), 2.3 + 2.1 * (j // 2), .9, "s5", "o5") for j in range(6)]
    c.save("yr_pans", .2)
    c = Canvas(20, 12, "w4", 2122, scale=S); d = c.d; c.edge(0, 0, 20, 12, "w5", "w1", .5); [c.rect(0, y, 20, .4, "w1") for y in (4, 8)]; [c.shift(d.uniform(0, 14), d.uniform(0, 12), d.uniform(3, 9), .25, d.choice([-1, 1])) for _ in range(22)]; c.text("玉子麺", 10, 6.1, 4, "r2"); c.save("yr_case", .5)
    c = Canvas(9, 13, "w5", 2123, scale=S); c.edge(0, 0, 9, 13, "w4", "w2", .5); c.text("本日", 4.5, 2.7, 2., "k2"); c.text("煮玉子", 4.5, 5.5, 2.2, "r3"); c.text("ございます", 4.5, 8, 1.55, "k2"); c.text("夕凪軒", 4.5, 10.8, 1.7, "b2"); c.save("yr_note", .2)

    c = Canvas(32, 32, "r3", 2124, scale=S); d = c.d; [c.shift(d.uniform(0, 31), d.uniform(0, 31), d.uniform(.4, 2), .17, d.choice([-1, 1])) for _ in range(60)]; c.save("yr_vinyl", .4)      # 의자의 비닐 가죽

    c = Canvas(9, 12, "s6", 2126, scale=S); c.edge(0, 0, 9, 12, "b2", "b2", .35); c.text("出店許可証", 4.5, 2.1, 1.5, "k2"); c.text("夕凪軒", 4.5, 4.4, 1.7, "k2"); [c.rect(1.4, y, w, .2, "s3") for y, w in ((6.1, 6.2), (7, 5.4), (7.9, 6))]; c.text("商店街組合", 3.6, 10, .95, "k2"); c.ring(7.2, 9.8, 1., "r3", None, None, .3); c.save("yr_permit", .15)
    c = Canvas(13.5, 22, "k2", 2127, scale=S); c.edge(0, 0, 13.5, 22, "w3", "w1", .8); c.text("今夜も", 6.75, 4.2, 2.6, "s6"); c.text("ラーメン", 6.75, 8.2, 2.7, "o5"); c.text("出てます", 6.75, 12, 2.5, "s6"); c.text("日暮れから", 6.75, 16.4, 1.9, "s5"); c.text("スープ切れまで", 6.75, 19, 1.5, "s5"); c.save("yr_stand", .3)
    c = Canvas(11, 14, "b2", 2128, scale=S); c.edge(0, 0, 11, 14, "s6", "s5", .4); c.ring(3.4, 4.6, 1.7, "s6", None, None, .35); c.ring(7.6, 4.6, 1.7, "s6", None, None, .35); [c.line(*q, "s6", None, .35) for q in ((3.4, 4.6, 5, 2.6), (5, 2.6, 7, 2.6), (7, 2.6, 7.6, 4.6), (5, 2.6, 5.6, 4.6), (3.4, 4.6, 5.6, 4.6), (6.6, 1.7, 7.5, 1.7), (6.9, 1.7, 7, 2.6))]; c.text("自転車置場", 5.5, 8.6, 1.75, "s6"); c.text("線の中へ", 5.5, 11.4, 1.5, "o5"); c.drips(0, .5, 11, 5, 5, -1); c.save("yr_park", .3)


def draw(): cab(); house(); kitchen()
