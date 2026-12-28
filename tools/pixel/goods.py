"""길바닥, 지붕, 소품, 사람, 먼 풍경"""
import math
import numpy as np
from PIL import Image
from brush import Canvas, STEP, ART, mottle
from parts import *

# 바닥 그림의 왼쪽 위가 놓이는 자리(m)와 크기
FX, FZ, FW, FD = -50, -16, 100, 32


def floor():
    w, h = FW * 32, FD * 32
    c = Canvas(w, h, "s1", 71, 2); d = c.d
    X = lambda m: int((m - FX) * 32)
    Z = lambda m: int((m - FZ) * 32)
    wet = np.zeros((h, w), np.uint8)
    # 바깥 차도
    c.rect(0, 0, w, h, "k3"); c.specks(0, 0, w, h, 26000, -1, 2); c.specks(0, 0, w, h, 12000, 1, 1)
    # 골목 바닥(시멘트)
    for a, b in ((-16, -10), (-20.5, -16.5)):
        c.rect(X(a), 0, X(b) - X(a), h, "s2"); c.specks(X(a), 0, X(b) - X(a), h, 1500, -1, 3)
        for z in range(-16, 16, 3): c.shift(X(a), Z(z), X(b) - X(a), 1, -2)
    # 돌 포장. 줄마다 어긋난 긴 판석
    x0, x1, z0, z1 = X(-46), w, Z(-3.4), Z(5.2)
    j = z0; n = 0
    while j < z1:
        hh = min(15, z1 - j); i = x0 - (n % 3) * 11
        while i < x1:
            ww = d.choice([26, 30, 30, 34]); a = max(i, x0); q = min(i + ww, x1) - a
            if q > 0:
                v = d.random(); tone = "s1" if v < .7 else ("s2" if v < .93 else "k3")
                c.rect(a, j, q, hh, tone)
                c.shift(a, j, q, 1, 1); c.rect(a, j + hh - 1, q, 1, "k2"); c.rect(a + q - 1, j, 1, hh, "k2")
                for _ in range(q * hh // 34): c.shift(a + d.randrange(q), j + d.randrange(hh), d.randint(1, 2), 1, d.choice([-1, -1, 1]))
                if d.random() < .06:
                    u, y = a + d.randrange(q), j
                    while y < j + hh: c.px(u, y, "k1"); y += 1; u += d.choice([-1, 0, 1])
            i += ww
        j += hh; n += 1
    wet[z0:z1, x0:x1] = 120
    wet[:, :X(-29)] = np.maximum(wet[:, :X(-29)], 170)
    # 지붕 밑은 안으로 갈수록 마른다.
    for x in range(X(-29), w): wet[z0:z1, x] = max(70, int(165 - (x - X(-29)) / 32 * 2.4))
    wet[:Z(-3.6)] = 170; wet[Z(5.2):] = 170
    # 쇠 배수로
    for g in (X(-29.2),):
        c.rect(g, z0, 11, z1 - z0, "k0")
        for y in range(z0, z1, 3): c.rect(g + 1, y, 9, 2, "s1"); c.rect(g + 1, y, 9, 1, "s3")
        wet[z0:z1, g:g + 11] = 40
    # 노란 점자 줄
    def guide(x, y, ww, hh):
        c.rect(x, y, ww, hh, "o3")
        for a in range(0, ww, 10):
            for b in range(0, hh, 10):
                for p in (2, 6):
                    for q in (2, 6): c.px(x + a + p, y + b + q, "o4"); c.px(x + a + p + 1, y + b + q, "o4"); c.px(x + a + p, y + b + q + 1, "o2"); c.px(x + a + p + 1, y + b + q + 1, "o1")
                c.shift(x + a, y + b, 10, 1, -1); c.shift(x + a, y + b, 1, 10, -1)
        c.specks(x, y, ww, hh, ww * hh // 90, -1)
    guide(X(-46), Z(3.0), X(-31) - X(-46), 10); guide(X(-31), Z(-3.4), 10, Z(3.0) - Z(-3.4) + 10)
    # 건널목 줄과 멈춤 줄
    for k in range(9): z = Z(-3.1) + k * 25; c.rect(X(-15.2), z, X(-12) - X(-15.2), 14, "s5"); c.specks(X(-15.2), z, X(-12) - X(-15.2), 14, 46, -2, 4)
    c.rect(X(-17), Z(-2), 10, 150, "s5"); c.specks(X(-17), Z(-2), 10, 150, 40, -2, 3)
    c.rect(X(-46), Z(-7.2), X(-30) - X(-46), 5, "s5"); c.specks(X(-46), Z(-7.2), X(-30) - X(-46), 5, 60, -2, 4)
    c.rect(X(-46), Z(-3.8), X(-30) - X(-46), 13, "s4"); c.rect(X(-46), Z(-3.8), X(-30) - X(-46), 2, "s2"); c.rect(X(-46), Z(-3.42), X(-30) - X(-46), 1, "k1")
    # 맨홀과 측량 뚜껑
    for mx, mz in ((-24, .4), (-34.5, -.6), (2, 1.2), (20, -.8)):
        u, v, r = X(mx), Z(mz), 10
        for y in range(-r, r + 1):
            for x in range(-r, r + 1):
                q = math.hypot(x, y)
                if q <= r: c.px(u + x, v + y, "k0" if q > r - 1.2 else ("s3" if (x // 3 + y // 3) % 2 else "s1"))
    # 떨어진 잎, 껌, 전단지
    for _ in range(70):
        u, v = d.randrange(x0, x1 - 4), d.randrange(z0, z1 - 4); c.rect(u, v, 2, 1, d.choice(["g3", "o2", "o1", "g2"])); c.px(u + 1, v + 1, "g2")
    for _ in range(160): c.shift(d.randrange(x0, x1), d.randrange(z0, z1), 2, 2, -1)
    for mx, mz in ((-22, 2.6), (-9, -2.3), (-31.5, 1.6), (8, 2.2)): c.slab(X(mx), Z(mz), 7, 9, "s5", "s6", "s3"); c.rect(X(mx) + 1, Z(mz) + 2, 5, 2, "r2")
    # 벽 밑 때
    c.fade(X(-29), z0, w, 14, -1, 1, 0); c.fade(X(-29), Z(3.9) - 14, w, 14, -1, 0, 1)
    c.save("floor")
    # 물웅덩이: 큰 물결 셋을 겹쳐 가장자리를 점으로 자른다.
    r = np.random.default_rng(9); yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); f = np.zeros((h, w), np.float32)
    for s, amp in ((150, 1.), (70, .55), (30, .28), (13, .12)):
        g = r.random((h // s + 3, w // s + 3)).astype(np.float32)
        f += amp * np.asarray(Image.fromarray(g).resize(((w // s + 3) * s, (h // s + 3) * s), Image.BICUBIC))[:h, :w]
    f = (f - f.mean()) / f.std()
    lim = np.full(w, 1.95, np.float32); lim[:X(-28)] = .55
    lim[X(-28):X(-18)] = np.linspace(.8, 1.7, X(-18) - X(-28))
    wet[f > lim[None, :] - .22] = np.maximum(wet[f > lim[None, :] - .22], 200); wet[f > lim[None, :]] = 255
    Image.fromarray(wet).save(ART / "floor_wet.png")


def roof():
    c = Canvas(128, 72, "s3", 81)   # 천장 골판
    for i in range(0, 128, 6): c.rect(i, 0, 1, 72, "s4"); c.shift(i + 4, 0, 1, 72, -1)
    c.rect(0, 0, 2, 72, "s1"); c.rect(2, 0, 1, 72, "s4"); c.specks(0, 0, 128, 72, 40, -1, 4)
    c.rect(0, 35, 128, 2, "s2"); c.fade(0, 0, 128, 14, -1, 1, 0); c.save("soffit")
    c = Canvas(96, 64, "b0", 82)    # 비 맞는 유리 지붕
    for x in range(0, 96, 32):
        for y in range(0, 64, 32):
            c.fade(x, y, 32, 32, 1, .5, 0); c.rect(x, y, 32, 2, "g3"); c.rect(x, y, 2, 32, "g3"); c.shift(x, y + 1, 32, 1, -1); c.shift(x + 1, y, 1, 32, -1)
            for _ in range(9): a, b = c.d.randint(3, 30), c.d.randint(4, 27); c.rect(x + a, y + b, 1, c.d.randint(1, 4), "b3"); c.px(x + a, y + b, "b4")
    c.save("glass")
    c = Canvas(32, 16, "g2", 83); c.rect(0, 0, 32, 3, "g3"); c.rect(0, 0, 32, 1, "g4"); c.rect(0, 12, 32, 4, "g1")
    for x in (4, 20): c.rect(x, 7, 2, 2, "g4"); c.px(x + 1, 8, "g0")
    c.save("beam")
    c = Canvas(8, 64, "g2", 84); c.rect(0, 0, 2, 64, "g3"); c.rect(0, 0, 1, 64, "g4"); c.rect(6, 0, 2, 64, "g1")
    c.rect(0, 40, 8, 3, "g1"); c.rect(0, 40, 8, 1, "g4"); c.rect(3, 50, 2, 6, "o1"); c.save("post")
    c = Canvas(4, 77, "s6", 85); c.g[:] = 255; c.save("tube")
    c = Canvas(64, 64, None, 86)    # 옆 골목 위 물결 비막이
    tin(c, 0, 0, 64, 64, "w", 3); c.save("sheet")
    c = Canvas(64, 64, "s1", 87); mortar(c, 0, 0, 64, 64, "s", 1); c.save("wall")
    c = Canvas(64, 32, "k3", 88)    # 기와
    for j in range(0, 32, 8):
        for i in range(0, 64, 8): c.rect(i, j, 7, 7, "s1"); c.rect(i, j, 7, 1, "s3"); c.rect(i + 1, j + 1, 1, 5, "s2"); c.rect(i, j + 7, 8, 1, "k0")
    c.save("rooftile")


def bike(k="r"):
    c = Canvas(62, 38, None, 2)
    def wheel(cx, cy, r):
        c.ring(cx, cy, r, "k1", None, None, 1.1); c.ring(cx, cy, r - 1.1, "s4", None, None, .5)
        for a in range(0, 180, 12): q = math.radians(a); c.line(cx - (r - 1.8) * math.cos(q), cy - (r - 1.8) * math.sin(q), cx + (r - 1.8) * math.cos(q), cy + (r - 1.8) * math.sin(q), "s2", t=1 / 3)
        c.ring(cx, cy, 1, "s3", "s5"); c.line(cx - r + 1, cy - 6, cx - 3, cy - r - .4, "s5", t=1 / 3)
    wheel(12, 26, 11); wheel(48, 26, 11)
    a, b = f"{k}3", f"{k}1"
    for p in ((12, 26, 22, 12), (22, 12, 28, 27), (12, 26, 28, 27), (28, 27, 42, 12), (24, 16, 40, 17), (48, 26, 41, 6)): c.line(*p, a); c.line(p[0], p[1] + 1, p[2], p[3] + 1, b)
    c.rect(17, 8, 10, 3, "k1"); c.rect(18, 8, 7, 1, "w3"); c.line(22, 11, 22, 13, "s4")
    c.line(41, 6, 36, 4, "s5"); c.line(36, 4, 33, 6, "s5"); c.rect(31, 5, 4, 2, "k1")
    c.rect(43, 6, 12, 9, "w4"); 
    for i in range(43, 55, 3): c.rect(i, 6, 1, 9, "w2")
    c.rect(43, 6, 12, 1, "w6"); c.rect(43, 10, 12, 1, "w5")
    c.rect(26, 25, 5, 5, "s4"); c.rect(27, 26, 3, 3, "k2"); c.line(30, 30, 34, 33, "s4"); c.rect(3, 13, 14, 1, "s4"); c.rect(1, 17, 2, 3, "r4", 200)
    c.line(14, 27, 10, 37, "s3")
    c.save("bike_" + k)


def vending(name, k, seed):
    c = Canvas(34, 60, f"{k}2", seed); c.edge(0, 0, 34, 60, f"{k}4", f"{k}0")
    c.rect(3, 3, 28, 6, "s6", 255); c.text("つめた〜い", 17, 6, 5, f"{k}1", 120)
    c.rect(3, 10, 28, 28, "b5", 235); c.fade(3, 10, 28, 28, -1, 0, .5)
    for j in range(3):
        y = 11 + j * 9
        for i in range(6):
            q = c.d.choice(["r3", "g3", "b2", "o3", "w3", "s5", "p1", "t3"]); x = 4 + i * 4 + i // 2
            c.rect(x, y, 3, 6, q, 170); c.rect(x, y, 1, 6, "s6", 220); c.rect(x, y + 2, 3, 1, "s6", 200)
        c.rect(3, y + 7, 28, 1, "k2", 0)
        for i in range(6): c.px(5 + i * 4 + i // 2, y + 7, "r4" if c.d.random() < .3 else "g4", 220)
    c.rect(24, 40, 6, 8, "k1"); c.rect(25, 41, 4, 2, "g4", 200); c.rect(25, 45, 4, 1, "s4"); c.rect(4, 40, 17, 6, f"{k}3"); c.text("DRINK", 12, 43, 5, "s6")
    c.rect(4, 49, 26, 7, "k0"); c.rect(5, 50, 24, 5, "k2"); c.rect(4, 49, 26, 1, f"{k}4"); c.rect(0, 57, 34, 3, "k1")
    c.save(name)
    s = Canvas(24, 60, f"{k}2", seed); s.edge(0, 0, 24, 60, f"{k}3", f"{k}0"); s.drips(0, 0, 24, 5, 30); s.rect(4, 42, 16, 10, f"{k}1")
    for j in range(43, 52, 2): s.rect(5, j, 14, 1, "k1")
    s.rect(0, 57, 24, 3, "k1"); s.save(name + "_side")


def goods():
    bike("r"); bike("b"); bike("s"); vending("vending", "b", 4); vending("vending_red", "r", 6)
    # 종이 등: 대나무 살마다 불룩하고, 가운데가 불빛에 비쳐 밝다
    for name, k, word, ink, glow in (("lantern", "r", "酒", "k1", 0), ("lantern_w", "o", "祭", "r2", 50)):
        c = Canvas(20, 26, None, 3); hh, ww = c.a.shape; yy, xx = np.mgrid[0:hh, 0:ww] / 3.; u = (yy - 3) / 20.
        half = 9.2 * np.sqrt(np.clip(1 - np.abs(2 * u - 1) ** 3.2, 0, 1)); x = xx - 9.8; on = (np.abs(x) < half) & (u > 0) & (u < 1)
        rib = (yy - 3) % 2.2; q = np.abs(x) / np.maximum(half, .1); v = 3.7 - q ** 2 * 2.1 + 1.5 * np.exp(-(q * 2.2) ** 2 - ((u - .55) * 3) ** 2) - .9 * (rib < .5) + .35 * (rib > 1.5) + (mottle(hh, ww, .2, .2) - .5) * .7
        for i in range(6): c.a[on & (np.clip(np.round(v), 0, 5) == i)] = STEP[f"{k}{i}"]
        c.g[on] = np.clip(236 - q ** 2 * 150 - 60 * (rib < .5), 0, 255)[on]
        for y in (1, 23): c.rect(5.4, y, 9, 2.2, "k1"); c.rect(5.4, y, 9, 1 / 3, "k3"); c.rect(6, y + .8, 7.8, 1 / 3, "o2")
        c.rect(9.4, 0, 1, 1, "s3"); c.text(word, 9.8, 13, 10.4, ink, glow, "min", bold=1)
        for i in range(5): c.rect(8.4 + i * .7, 25, 1 / 3, 1, k + "3")
        c.save(name)
    # 화분
    from rooms import ball_art
    for n, (leaf, fl) in enumerate((("g", "p"), ("t", "o"), ("g", "s"))):
        c = Canvas(28, 34, None, 90 + n); P = 1 / 3; d = c.d
        for i in range(9): c.line(14 + d.uniform(-3, 3), 22, 14 + d.gauss(0, 6), d.uniform(5, 14), "g1", t=P)
        for layer in range(3):      # 뒤쪽 어두운 잎부터 앞쪽 밝은 잎까지
            for _ in range(110):
                x, y = d.gauss(13.5, 4.6), d.gauss(12.5, 4.4); a = d.uniform(0, math.tau); L = d.uniform(1.2, 2.6)
                if not (3 < x < 25 and 3 < y < 22): continue
                v = max(0, min(5, round(layer + 1.2 + (12 - y) * .09 + d.uniform(-.5, .5))))
                for i in range(int(L * 6)):
                    t = i / (L * 6); w = .75 * math.sin(math.pi * min(1, t + .12)); u, q = x + math.cos(a) * L * t, y + math.sin(a) * L * t * .8
                    c.rect(u, q - w / 2, P, max(P, w), f"{leaf}{v}"); c.rect(u, q - w / 2, P, P, f"{leaf}{min(5, v + 1)}")
        for _ in range(8 + 3 * n):
            x, y = 13.5 + d.gauss(0, 4.4), d.uniform(4, 17)
            for i in range(5): a = i / 5 * math.tau; ball_art(c, x + math.cos(a) * .85, y + math.sin(a) * .75, .7, .65, fl, 5.4 if fl == "s" else (2.2 if fl == "p" else 3.8))
            c.rect(x - P / 2, y - P / 2, P * 1.5, P * 1.5, "o4" if fl != "o" else "o1")
        c.turned(14, 21, [(0, 8), (2.4, 8.2), (2.5, 7), (13, 5.4)], "o", 1.7, None, 1.4); c.rect(6, 21, 16, P, "o3"); c.fade(7, 23.4, 14, 2, -1, 1, 0); c.specks(8, 25, 12, 8, 8, -1); c.save(f"plant{n}")
    # 맥주 상자
    c = Canvas(16, 12, "o3", 5); c.edge(0, 0, 16, 12, "o4", "o1"); c.rect(5, 2, 6, 2, "o0"); c.rect(2, 6, 12, 4, "r2"); c.text("ｼｵ", 8, 8, 5, "s6"); c.save("crate")
    c = Canvas(16, 12, "g2", 5); c.edge(0, 0, 16, 12, "g3", "g0"); c.rect(5, 2, 6, 2, "g0"); 
    for i in range(2, 14, 3): c.rect(i, 6, 2, 4, "g1")
    c.save("crate_g")
    # 실외기
    c = Canvas(26, 20, "s4", 6); c.edge(0, 0, 26, 20, "s5", "s2"); c.ring(9, 10, 7, "s2", "k1"); c.g[:] = 0
    for r in (2, 4): 
        for a in range(0, 360, 10): c.px(round(9 + r * math.cos(math.radians(a))), round(10 + r * math.sin(math.radians(a))), "s2")
    for j in range(4, 17, 2): c.rect(19, j, 5, 1, "s2")
    c.drips(0, 0, 26, 5, 18); c.save("aircon")
    c = Canvas(26, 10, "s3", 6); c.edge(0, 0, 26, 10, "s5", "s2"); c.save("metal")
    # 접이 간판
    c = Canvas(20, 32, "w2", 6); c.edge(0, 0, 20, 32, "w5", "w1"); c.rect(1.4, 1.4, 17.2, 27, "k1"); c.edge(1.4, 1.4, 17.2, 27, "k0", "w4", 1 / 3); c.text("おすすめ", 10, 4.6, 3.8, "o4", 40)
    for y, a, b in ((9, "味噌", "九百"), (13.2, "塩", "八百"), (17.4, "餃子", "四百")): c.text(a, 2.8, y - 1.6, 3.6, "s6", 20, mid=False); c.text(b, 14.6, y, 3.2, "r5", 20)
    c.rect(2.6, 20.6, 14.6, 1 / 3, "p2", 40); ball_art(c, 6, 25.2, 3.1, 1.2, "s", 5); c.turned(6, 24, [(0, 3.2), (1.6, 2.2), (2.6, 1.4)], "r", 3); [c.line(4.6 + i * 1.4, 23.4, 5 + i * 1.4 + (i % 2), 21.4, "s4", t=1 / 3) for i in range(3)]; c.text("熱々", 13.4, 24.4, 3.2, "o5", 20); c.specks(2, 2, 16, 26, 30, 1); c.save("board")
    c = Canvas(22, 36, "o3", 6); c.edge(0, 0, 22, 36, "o5", "o1"); c.light(2, 2, 18, 32, 190); c.text("営業中", 11, 18, 11, "r1", 60, down=True, gap=-1); c.save("standsign")
    # 쓰레기 봉투
    c = Canvas(26, 18, None, 6)
    for cx, cy, r, k in ((18, 11.6, 6.2, "s"), (8, 10.8, 7.2, "b")):      # 묶은 쓰레기 봉투
        ball_art(c, cx, cy, r, r * .96, k, 2.4); ball_art(c, cx, cy - r + .2, 1.6, 1.5, k, 3.2); c.rect(cx - 1.2, cy - r + 1, 2.6, .7, "r3")
        for i in range(9): a = c.d.uniform(.3, 2.8); c.line(cx + math.cos(a) * 1.4, cy - r + 2, cx + math.cos(a) * r * .75, cy + math.sin(a) * r * .55, f"{k}{c.d.choice([1, 3])}", t=1 / 3)
    c.save("bags")
    # 고양이. 앉은 모습 두 장(꼬리)
    for n in range(8):      # 앉은 고양이: 숨 쉬고, 꼬리를 살랑이고, 가끔 눈을 감는다
        from rooms import ball_art
        c = Canvas(20, 19, None, 5); up = .3 * math.sin(n / 8 * math.tau); B = lambda x, y, r, q, m=2.4, k="o", z=0: ball_art(c, x, y, r, q, k, m, 0, z)
        for i in range(12): t = i / 11; B(13 + t * 4.6, 17.4 - t * t * 5 - .4 * math.sin(n / 8 * math.tau + t * 3), 1.05 - t * .3, 1.05 - t * .3, 2.2 if i % 3 else 1.2)
        B(9.6, 13.2 - up * .4, 4.6, 5.2); B(8, 14.2 - up * .3, 2.4, 3.8, 5.6, "w"); B(11.6, 16, 2.8, 2.6)
        for i in range(4): c.line(12 + i * .5, 9.6 + i * 1.7, 14 - i * .1, 10.4 + i * 1.6, "o1", t=1 / 3)
        for x in (6.6, 9.4): B(x, 17.6, 1.2, .9, 5.4, "w")
        hy = 6.2 - up; B(4.8, hy - 3.2, 1.3, 2); B(10.6, hy - 3.2, 1.3, 2); B(4.9, hy - 2.8, .6, 1.2, 3.4, "r"); B(10.5, hy - 2.8, .6, 1.2, 3.4, "r"); B(7.7, hy, 4.1, 3.5); B(7.6, hy + 1.6, 1.9, 1.4, 5.8, "w")
        for i in (-1, 0, 1): c.rect(7.5 + i * .9, hy - 3.3, 1 / 3, 1.3, "o1")
        for x in (5.4, 9.2):
            if n == 5: c.rect(x, hy, 1.1, 1 / 3, "k1")
            else: c.rect(x, hy - .5, 1.1, 1.1, "g5"); c.rect(x + 1 / 3, hy - .5, 1 / 3, 1.1, "k0")
        c.rect(7.3, hy + .9, .8, 1 / 3, "r3"); c.rect(7.6, hy + 1.3, 1 / 3, .5, "w2")
        for q in (-1, 1): c.line(7.7 + q * 2, hy + 1.4, 7.7 + q * 4.6, hy + 1. , "s6", t=1 / 3)
        c.save(f"cat{n}")
    # 둥근 표지, 십자 등, 이발소 등
    c = Canvas(24, 24, None, 1); c.ring(11.5, 11.5, 11, "s5", "b2"); c.g[:] = 0
    c.rows(8, 4, ["..##..", "..##..", "......", ".####.", "######", "#.##.#", "#.##.#", "..##..", ".####.", ".#..#.", ".#..#.", "##..##"], {"#": "s6"}); c.save("walksign")
    c = Canvas(26, 26, None, 1); c.rect(9, 1, 8, 24, "g4", 255); c.rect(1, 9, 24, 8, "g4", 255); c.rect(11, 3, 4, 20, "g5", 255); c.rect(3, 11, 20, 4, "g5", 255); c.outline("g1"); c.save("cross")
    for n in range(4):
        c = Canvas(10, 34, "s6", 1); c.g[:] = 220
        yy, xx = np.mgrid[0:c.a.shape[0], 0:c.a.shape[1]]; q = ((xx + yy) / c.s + n * 4) % 16
        c.a[:] = np.where(q < 4, STEP["r3"], np.where((q >= 8) & (q < 12), STEP["b2"], STEP["s6"]))
        c.shift(0, 0, 2, 34, -1); c.shift(8, 0, 2, 34, -1); c.rect(0, 0, 10, 4, "s3", 0); c.rect(0, 30, 10, 4, "s3", 0); c.rect(0, 0, 10, 1, "s5", 0); c.save(f"pole{n}")
    # 전봇대와 변압기
    c = Canvas(12, 128, "s3", 7); c.rect(0, 0, 3, 128, "s4"); c.rect(8, 0, 4, 128, "s1"); c.specks(0, 0, 12, 128, 30, -1)
    for y in range(8, 128, 26): c.rect(0, y, 12, 1, "s1"); c.rect(4, y + 9, 4, 1, "k1")
    c.rect(2, 60, 8, 22, "s6"); c.rect(3, 62, 6, 3, "r3"); c.rect(3, 67, 6, 1, "s3"); c.rect(3, 70, 5, 1, "s3"); c.save("pole_wood")
    c = Canvas(20, 32, "s2", 7); c.rect(0, 0, 4, 32, "s3"); c.rect(15, 0, 5, 32, "s1"); c.rect(0, 0, 20, 3, "s4"); c.rect(0, 28, 20, 2, "k1"); c.rect(6, 12, 8, 6, "o3"); c.drips(0, 4, 20, 5, 24); c.save("trans")
    c = Canvas(24, 8, "s6", 1); c.g[:] = 255; c.edge(0, 0, 24, 8, "s3", "s1"); c.light(0, 0, 24, 1, 0); c.save("lamp")
    for n, k in (("o", "o5"), ("r", "r5"), ("b", "b5")):
        c = Canvas(5, 7, None, 1); c.turned(2.5, 0, [(0, .9), (1.8, 1.1)], "k", 2); c.turned(2.5, 1.8, [(0, .9), (.8, 1.7), (2, 2.2), (3.2, 1.9), (4.2, .8)], k[0], int(k[1]) + .4, 255); c.save("bulb_" + n)
    c = Canvas(8, 5, None, 1); c.rows(0, 0, ["...#....", ".#...#..", "........", "#......#", "..#..#.."], {"#": "b5"}); c.save("splash1")
    c = Canvas(8, 5, None, 1); c.rows(0, 0, ["........", "........", "...##...", "..#..#..", "...##..."], {"#": "b4"}); c.save("splash0")
    c = Canvas(28, 20, None, 1)
    for i, (x, k) in enumerate(((3.6, "b"), (8.4, "r"), (13, "k"), (17.6, "g"), (22.4, "o"))):      # 접은 우산
        c.turned(x, 3.4, [(0, .5), (1, .9), (6, 1.6), (13, 1.1), (15, .5)], k, 2.4 if k != "k" else 1.6, None, 1.2, seed=i); c.rect(x - .2, .8, .6, 3, "s4"); c.rect(x - .2, 0, 1.6, .7, "w4"); c.rect(x + 1, 0, .6, 1.6, "w4"); c.rect(x - 1.4, 8, 2.8, .5, f"{k}0")
    c.rect(.6, 10, 26, 10, "w3"); [c.rect(.6 + i * 2.6, 10, 2.4, 10, f"w{3 + (i * 7 % 3 == 0)}") for i in range(10)]; c.edge(.6, 10, 26, 10, "w5", "w1"); c.rect(.6, 12.4, 26, .8, "s4"); c.rect(.6, 17, 26, .8, "s4"); c.fade(.6, 13, 26, 7, -1, 0, .8); c.save("umbrellas")


def far():
    """입구 뒤로 보이는 밤 산비탈 마을. 창마다 불"""
    w, h = 640, 180
    c = Canvas(w, h, None, 99); d = c.d
    top = [int(62 + 26 * math.sin(x / 95 + .6) + 13 * math.sin(x / 37) + 4 * math.sin(x / 11)) for x in range(w)]
    for x in range(w): c.rect(x, top[x] - 26, 1, h, "k2")
    for x in range(w):
        q = top[(x * 3) % w] // 6 + int(3 * math.sin(x * .9)); c.rect(x, top[x] - 28 - q % 5, 1, 5, "k2")
    c.fade(0, 20, w, h - 20, 1, 0, .5)
    spots = sorted((top[x] - 14 + d.randint(0, 110), x) for x in [d.randrange(4, w - 26) for _ in range(190)])
    for y, x in spots:
        ww, hh = d.randint(14, 26), d.randint(9, 15); n = 0 if y < 70 else 1
        c.rect(x, y, ww, hh, ["k1", "k2"][n]); c.rect(x, y, 1, hh, "k3")
        for j in range(5): c.rect(x - 2 + j, y - 1 - j, ww + 4 - 2 * j, 1, "k3" if j % 2 else "b0")
        for i in range(x + 2, x + ww - 4, 5):
            if d.random() < .42:
                k = d.choice(["o4", "o3", "o4", "o5", "b4", "r4"]); c.rect(i, y + 3, 3, 3, k, 200); c.px(i + 1, y + 4, "o5" if k[0] == "o" else k, 230)
    for _ in range(26): x = d.randrange(w); y = top[x] + d.randint(-6, 90); c.px(x, y, "o5", 255); c.rect(x, y + 1, 1, 5, "k0")
    # 산꼭대기 붉은 등 달린 탑
    x = 430; y = top[x] - 26
    for j in range(30): q = 1 + j // 7; c.px(x - q, y - 30 + j, "s1"); c.px(x + q, y - 30 + j, "s1"); (j % 5 == 0) and c.rect(x - q, y - 30 + j, 2 * q, 1, "s1")
    c.px(x, y - 31, "r3", 255); c.px(x, y - 32, "r4", 255); c.save("hill")
    c = Canvas(160, 200, "k1", 98)   # 상점가 끝에 보이는 밤길
    c.fade(0, 0, 160, 120, 1, 0, .8)
    for x, y, ww in ((0, 60, 50), (44, 86, 40), (96, 70, 64)):
        c.rect(x, y, ww, 200 - y, "k2"); c.rect(x, y, ww, 1, "k3")
        for i in range(x + 5, x + ww - 6, 10):
            for j in range(y + 8, 160, 14):
                if d.random() < .5: c.rect(i, j, 5, 7, d.choice(["o4", "o3", "b4"]), 200)
    c.rect(66, 150, 28, 50, "b3", 120); c.rect(0, 176, 160, 24, "k2"); c.save("end")
    c = Canvas(192, 192, "k2", 97); mortar(c, 0, 0, 192, 192, "s", 1); tin(c, 0, 0, 96, 110, "s", 0)
    window(c, 110, 40, 40, 34, 2, "o", "s3"); window(c, 20, 40, 44, 34, 2, None, "s3"); window(c, 30, 124, 36, 34, 2, "b", "s3", "blind"); c.rect(112, 118, 28, 74, "w2"); c.edge(112, 118, 28, 74, "w3", "k1"); c.save("lane")


def all_goods():
    floor(); roof(); goods(); far()
