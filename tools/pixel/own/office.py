"""비탈의 흰 이층집(B2397)과 옆집(B2391)의 겉. 치수는 본편 뼈대(bones.py)에서 재고 그림은 도트로 새로 그린다. 이름은 of_ 로 시작한다.
벽은 되풀이하지 않고 한 면을 통째로 그려, 빗물 자국이 창 밑과 처마 끝에서 흘러내리게 한다."""
import numpy as np
from brush import HUSH, STEP
from own.outer import Canvas, grid, noise, ink
U = 32      # 1 m


def run(c, x, y, w, l, d, dark="s4", mid="s5"):
    """흘러내린 물자국 한 줄. 위가 진하고 아래로 갈수록 가늘고 끊긴다"""
    c.rect(x, y, w, l * .35, dark); c.rect(x + w * .15, y + l * .35, w * .7, l * .35, mid)
    q = y + l * .7
    while q < y + l: a = d.uniform(.6, 2.4); c.rect(x + w * .3, q, max(w * .35, .17), a, mid); q += a + d.uniform(.4, 1.6)


def rust(c, x, y, l, d):
    c.rect(x - .25, y - .25, .6, .6, "w1"); c.rect(x - .1, y + .3, .34, l * .4, "w3"); c.rect(x, y + .3 + l * .4, .17, l * .6, "w5")


def draw():
    # ---- 흰 이층집 위층: 15.5 x 3.47 m. 창 둘과 세로창 자리는 뼈대의 것
    w, h = 15.5 * U, 3.47 * U; c = Canvas(w, h, "s6", 9601); d = c.d; HUSH["of_front"] = (.12, .93, .8)
    Y = lambda y: (5.72 - y) * U; wins = [(3.94, 3.69), (9.45, 3.69), (12.84, .468)]
    for y in (2.63, 3.27, 4.81, 5.48): c.rect(0, Y(y), w, .34, "s4"); c.rect(0, Y(y) + .34, w, .17, "w5")
    for j in range(9): x = (8.95 + j * .81) * U; c.rect(x, 0, .34, h, "s4"); c.rect(x + .34, 0, .17, h, "s6")
    for _ in range(46): run(c, d.uniform(0, w), 0, d.choice([.34, .5, .8, 1.4]), d.uniform(8, 46), d)      # 윗띠 밑
    for x, a in wins:
        x0, x1, yb = (x - a / 2) * U, (x + a / 2) * U, Y(3.40)
        for _ in range(int(3 + a * 5)): run(c, d.uniform(x0 - 1, x1 + 1), yb, d.choice([.34, .34, .7, 1.1]), d.uniform(6, 30), d)
        for e in (x0 - 1.4, x1 + .6): run(c, e, yb - 1, 1.6, d.uniform(26, 36), d, "s3", "s4"); rust(c, e + .8, yb - .4, d.uniform(9, 20), d)
        for _ in range(3): run(c, d.uniform(x0, x1), Y(5.02) - 5, .34, 4, d)
    for x, y in ((8.95, 5.1), (12.2, 3.0), (.4, 4.9), (6.7, 2.95), (15.2, 5.2)): rust(c, x * U, Y(y), d.uniform(10, 24), d)
    x = 15.31 * U; [c.rect(x - 5.6, Y(2.63) + k * 1.5, 11.2, .8, "s3") or c.rect(x - 5.6, Y(2.63) + k * 1.5 + .8, 11.2, .3, "k2") for k in range(7)]
    y, x = grid(c); g = noise(c, .5, .1, 9); ink(c, (y > h - 2.6) & (g > .45), "s4"); ink(c, (y > h - 1.1) & (g > .3), "s3")
    c.save("of_front", .25)
    # 윗띠: 16.6 x 1.76 m. 흰 철판을 세워 이음매마다 못이 있고 아래 끝에 녹이 돈다
    w, h = 16.6 * U, 1.76 * U; c = Canvas(w, h, "s5", 9602); d = c.d; HUSH["of_band"] = (.12, .95, .8)
    c.rect(0, 0, w, 3, "s6")
    for x in np.arange(0, w, 14.5):
        c.rect(x, 0, .34, h, "s3"); c.rect(x + .34, 0, .5, h, "s6"); [c.rect(x + 1.6, y, .5, .5, "s3") for y in (4, 27, 51)]
        if d.random() < .4: rust(c, x + 1.8, d.choice([4, 27]), d.uniform(6, 16), d)
        for _ in range(3): run(c, x + d.uniform(1, 13), 0, d.choice([.34, .7, 1.2]), d.uniform(10, 40), d)
    c.rect(0, h - 1.6, w, .5, "s6"); c.rect(0, h - 1.1, w, 1.1, "s3"); y, x = grid(c); g = noise(c, .35, .2, 5); ink(c, (y > h - 1.3) & (g > .55), "w3"); ink(c, (y > h - 3.6) & (g > .72), "w5"); c.save("of_band", .25)
    # ---- 벽돌: 25.2 x 8.2 cm. 한 장씩 반 장 어긋나고 줄눈이 파였다
    n = 8; w, h = 8.064 * n / 2, 2.624 * 12; c = Canvas(w, h, "k2", 9603); d = c.d; HUSH["of_brick"] = (.10, 1.1, .62)
    for j in range(12):
        for i in range(-1, 5):
            x, y = i * 8.064 + (j % 2) * 4.032, j * 2.624; k = d.choice(["r1", "r1", "r1", "w2", "r2"])
            c.rect(x + .2, y + .2, 7.66, 2.22, k); c.rect(x + .2, y + .2, 7.66, .34, "r2" if k != "r2" else "w3"); c.rect(x + .2, y + 2.1, 7.66, .34, "r0" if d.random() < .7 else "k3")
            for _ in range(3): c.rect(x + d.uniform(.5, 7), y + d.uniform(.6, 1.9), .34, .17, d.choice(["w3", "r0", "w1"]))
    c.save("of_brick", .4)
    c = Canvas(12, 7.2, "r2", 9604); [c.rect(i * 2.6 + .2, 0, 2.3, 7.2, k) or c.rect(i * 2.6 + .2, 0, .34, 7.2, "w3") for i, k in enumerate(("r1", "w2", "r1", "r2", "r1"))]; c.save("of_solid", .4)
    # 벽돌 밑의 시멘트 굽. 땅에서 올라온 물기와 이끼
    c = Canvas(8.95 * U, 32, "s3", 9605); d = c.d; HUSH["of_base"] = (.15, .92, .85); g = noise(c, .06, .10, 4); y, x = grid(c); ink(c, (y > 32 - 12 * noise(c, .12, .1, 6)) & (noise(c, .5, .5, 7) > .42), "g1"); ink(c, (y > 32 - 7 * noise(c, .15, .1, 8)) & (noise(c, .6, .5, 9) > .5), "g2")
    c.rect(0, 0, 8.95 * U, .8, "s5"); c.rect(0, .8, 8.95 * U, .34, "k2"); [run(c, d.uniform(0, 280), 1, .5, d.uniform(6, 20), d, "s2", "s2") for _ in range(26)]; c.save("of_base", .3)
    # 나무 널문
    c = Canvas(24, 76, "w2", 9606); d = c.d; HUSH["of_plank"] = (.1, 1.1, 1.)
    for i in range(29): y = i * 2.62; k = d.choice(["w2", "w2", "w3", "r1"]); c.rect(0, y, 24, 2.3, k); c.rect(0, y, 24, .34, "w4"); c.rect(0, y + 2.3, 24, .34, "k1"); [c.rect(d.uniform(0, 20), y + d.uniform(.6, 1.9), d.uniform(2, 8), .17, "w1") for _ in range(3)]
    c.save("of_plank", .3)
    # 현관 계단의 타일
    c = Canvas(32, 32, "s2", 9607); d = c.d
    for i in range(10):
        for j in range(4): c.rect(i * 3.2 + .17, j * 8 + .17, 2.86, 7.66, d.choice(["s3", "s3", "s4", "s3"])); c.rect(i * 3.2 + .17, j * 8 + .17, 2.86, .34, "s4")
    c.save("of_step", .3)
    # 옆벽의 흰 골판
    c = Canvas(28.8, 96, "s5", 9608); d = c.d; HUSH["of_side"] = (.12, .92, .8); c.rect(0, 0, .34, 96, "s3"); c.rect(.34, 0, .5, 96, "s6"); [c.rect(q, 0, .2, 96, "s4") for q in np.arange(4.8, 28, 4.8)]; [run(c, d.uniform(1, 27), d.choice([0, 0, 40]), d.choice([.34, .7]), d.uniform(14, 50), d) for _ in range(9)]; c.save("of_side", .3)
    # 발라 놓은 크림색 벽(옆집)
    w, h = 11 * U, 7.8 * U; c = Canvas(w, h, "o5", 9609); d = c.d; HUSH["of_cream"] = (.12, .84, .42)
    for _ in range(42): run(c, d.uniform(0, w), d.choice([0, 0, 4.8 * U * .6]), d.choice([.34, .5, .8, 1.3]), d.uniform(12, 60), d, "w5", "s5")
    for x in (.45, 7.6): c.rect(x * U, 0, .2, h, "w5")
    for x0, y0, s in ((60, 120, 1), (250, 60, -1), (180, 190, 1)):      # 실금
        x, y = x0, y0
        for _ in range(12): q, r = x + d.uniform(.2, 1.6) * s, y + d.uniform(1, 3); c.line(x, y, q, r, "w4", None, .17); x, y = q, r
    y, x = grid(c); ink(c, (y > h - 16 * noise(c, .1, .1, 5)) & (noise(c, .4, .3, 6) > .5), "s4"); ink(c, (y > h - 6 * noise(c, .1, .1, 7)) & (noise(c, .6, .4, 8) > .5), "g2"); c.save("of_cream", .25)
    # 알루미늄
    c = Canvas(16, 4, "s4", 9610); c.rect(0, 0, 16, .5, "s6"); c.rect(0, 3.2, 16, .8, "s2"); c.save("of_alu", .2)
    # 레이스 커튼, 두꺼운 커튼
    c = Canvas(32, 48, "s6", 9611); d = c.d; [c.rect(q, 0, d.uniform(.5, 1.3), 48, "s5") for q in np.arange(0, 32, 2.4)]; [c.rect(q, 0, .34, 48, "s4") for q in np.arange(1.6, 32, 4.8)]; [c.ring(q, y, .7, "s5") for q in np.arange(2, 32, 4) for y in (40, 44)]; c.g[:] = 26; c.save("of_lace", .3)
    for n, a, b, e in (("of_drape0", "w4", "w3", "w2"), ("of_drape1", "t3", "t2", "t1")):
        c = Canvas(16, 48, a, 9612); d = c.d; [(c.rect(q, 0, 1.4, 48, b), c.rect(q + 1.4, 0, .5, 48, e)) for q in np.arange(.6, 16, 3.2)]; c.rect(0, 0, 16, 1.4, e); c.save(n, .3)
    # 위층 방의 뒷벽: 책장, 액자, 문, 걸린 옷
    w, h = 5 * U, 2.6 * U; c = Canvas(w, h, "o5", 9613); d = c.d; HUSH["of_room"] = (.3, .95, .7); c.rect(0, h - 26, w, 26, "w3"); c.rect(0, h - 27, w, 1, "w5"); [c.rect(q, h - 26, .34, 26, "w2") for q in range(0, 160, 6)]
    c.rect(8, 14, 40, 70, "w1"); 
    for y in (16, 30, 44, 58):
        q = 9.5
        while q < 45: a, b = d.uniform(1.2, 2.8), d.uniform(8, 11.4); c.rect(q, y + 12 - b, a, b, d.choice(["r2", "t3", "b3", "o4", "s5", "g3", "w4", "k4"])); q += a + .17
        c.rect(8, y + 12, 40, 1, "w4")
    c.rect(60, 18, 20, 15, "k3"); c.rect(61.5, 19.5, 17, 12, "b3"); c.rect(61.5, 26, 17, 5.5, "g2"); c.rect(66, 22, 3, 3, "o5"); c.rect(96, 12, 26, 72, "w2"); c.edge(96, 12, 26, 72, "w5", "k1", .5); c.rect(118, 48, 1.6, 1.6, "o4"); c.ring(140, 24, 5, "k2", "s6"); c.rect(139.8, 20.5, .4, 3.6, "k1"); c.rect(140, 23.8, 2.6, .4, "k1"); c.save("of_room", .3)
    # 난간 너머 현관 안의 물건: 메뉴 없는 칠판, 포스터
    c = Canvas(20, 28, "g1", 9614); c.edge(0, 0, 20, 28, "w4", "w1", 1); [c.rect(3, 5 + i * 4, x, .5, "s5") for i, x in enumerate((13, 9, 12, 7, 11))]; c.ring(14, 22, 2.6, "o4"); c.save("of_chalk", .3)
    # 아치창 너머로 보이는 가게 안: 병을 늘어놓은 선반과 갓등
    c = Canvas(32, 93, "o3", 9615); d = c.d; c.g[:] = 70; c.rect(0, 0, 32, 30, "o4", 120); c.rect(0, 60, 32, 33, "w2", 30)
    for y in (34, 48, 62):
        c.rect(0, y, 32, 1, "w1", 20); q = 1
        while q < 30: a, b = d.uniform(1.4, 2.6), d.uniform(5, 10); k = d.choice(["g2", "r1", "w1", "t2", "o5", "b2"]); c.rect(q, y - b * .7, a, b * .7, k, 50); c.rect(q + a * .3, y - b, a * .4, b * .3, k, 50); c.rect(q + .17, y - b * .6, .2, b * .4, "s6", 120); q += a + d.uniform(.3, 1.2)
    c.rect(11, 12, 10, 1, "k1", 0); c.rect(12, 8, 8, 4, "r1", 90); c.rect(13, 13, 6, 1.4, "o6" if "o6" in STEP else "o5", 230); c.rect(15.8, 0, .4, 8, "k1", 0); c.save("of_shop", .2)
    # 겹쳐 댄 크림색 널
    c = Canvas(64, 24.6, "o5", 9616); d = c.d; HUSH["of_lap"] = (.12, .9, .55)
    for j in range(4): y = j * 6.15; c.rect(0, y, 64, .5, "s6"); c.rect(0, y + 5.4, 64, .5, "w5"); c.rect(0, y + 5.9, 64, .34, "w3"); [run(c, d.uniform(0, 63), y + .5, d.choice([.34, .7]), d.uniform(2, 5), d, "w5", "s5") for _ in range(9)]; c.rect(d.uniform(4, 60), y, .2, 6, "w4")
    c.save("of_lap", .3)
    # 붉은 갈색 나무문
    c = Canvas(19, 62, "r1", 9617); c.edge(0, 0, 19, 62, "w3", "k1", .8); [(c.rect(3, y, 13, 14, "w1"), c.edge(3, y, 13, 14, "k1", "w3", .5), c.rect(4.4, y + 1.4, 10.2, 11.2, "r1")) for y in (24, 42)]; c.rect(4, 5, 11, 14, "o4", 120); [c.rect(4 + q, 5, .5, 14, "w1") for q in (0, 3.5, 7, 10.6)]; c.rect(15.6, 31, 1.4, 1.4, "o4"); c.save("of_door", .3)
