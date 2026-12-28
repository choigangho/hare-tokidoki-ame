"""길바닥, 지붕, 소품, 사람, 먼 풍경"""
import math
import numpy as np
from PIL import Image
from brush import Canvas, STEP, ART
from parts import *

# 바닥 그림의 왼쪽 위가 놓이는 자리(m)와 크기
FX, FZ, FW, FD = -50, -16, 100, 32


def floor():
    w, h = FW * 32, FD * 32
    c = Canvas(w, h, "s1", 71); d = c.d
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
        for a in range(0, 360, 3):
            q = math.radians(a); c.px(round(cx + r * math.cos(q)), round(cy + r * math.sin(q)), "k1"); c.px(round(cx + (r - 1) * math.cos(q)), round(cy + (r - 1) * math.sin(q)), "s3")
        for a in range(0, 180, 30):
            q = math.radians(a); c.line(cx - (r - 2) * math.cos(q), cy - (r - 2) * math.sin(q), cx + (r - 2) * math.cos(q), cy + (r - 2) * math.sin(q), "s2")
        c.rect(cx - 1, cy - 1, 3, 3, "s5")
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
    # 붉은 등. 살마다 그늘
    c = Canvas(20, 26, None, 3)
    for y in range(3, 23):
        q = [4, 2, 1, 0][min(3, min(y - 3, 22 - y))]; c.rect(1 + q, y, 18 - 2 * q, 1, "r4" if y % 3 else "r2", 235); c.rect(1 + q, y, 2, 1, "r2", 120); c.rect(17 - q, y, 2, 1, "r2", 120); c.rect(7, y, 5, 1, "o4" if y % 3 else "r3", 255)
    c.rect(6, 1, 8, 2, "k1"); c.rect(6, 23, 8, 2, "k1"); c.rect(9, 0, 2, 1, "s3"); c.text("酒", 10, 13, 11, "k1", 0, bold=0); c.save("lantern")
    c = Canvas(20, 26, None, 3)
    for y in range(3, 23):
        q = [4, 2, 1, 0][min(3, min(y - 3, 22 - y))]; c.rect(1 + q, y, 18 - 2 * q, 1, "o5" if y % 3 else "o3", 235); c.rect(1 + q, y, 2, 1, "o3", 160); c.rect(17 - q, y, 2, 1, "o3", 160)
    c.rect(6, 1, 8, 2, "k1"); c.rect(6, 23, 8, 2, "k1"); c.rect(9, 0, 2, 1, "s3"); c.text("祭", 10, 13, 11, "r2", 60); c.save("lantern_w")
    # 화분
    for n, (leaf, fl) in enumerate((("g", "p2"), ("t", "o4"), ("g", "s6"))):
        c = Canvas(28, 34, None, 90 + n)
        for _ in range(60):
            x, y = c.d.gauss(14, 5), c.d.gauss(13, 5); v = 3 if y < 12 else 2
            if 1 < x < 25 and 1 < y < 24: c.rect(x, y, 3, 2, f"{leaf}{v}"); c.px(int(x), int(y), f"{leaf}{v+1}"); c.px(int(x) + 2, int(y) + 1, f"{leaf}1")
        for _ in range(7): x, y = c.d.randint(5, 22), c.d.randint(3, 17); c.rect(x, y, 2, 2, fl)
        c.rect(7, 22, 14, 12, "o1"); c.rect(6, 21, 16, 3, "o2"); c.rect(6, 21, 16, 1, "o3"); c.rect(18, 24, 3, 10, "o0"); c.rect(8, 25, 1, 7, "o2"); c.save(f"plant{n}")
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
    c = Canvas(20, 32, "w1", 6); c.edge(0, 0, 20, 32, "w4", "w3"); c.rect(2, 2, 16, 26, "k2"); c.text("おすすめ", 10, 6, 5, "o4", 60)
    for y, q in ((11, "s5"), (15, "s5"), (19, "p2"), (23, "s5")): c.rect(4, y, c.d.randint(8, 12), 1, q)
    c.save("board")
    c = Canvas(22, 36, "o3", 6); c.edge(0, 0, 22, 36, "o5", "o1"); c.g[2:34, 2:20] = 190; c.text("営業中", 11, 18, 11, "r1", 60, down=True, gap=-1); c.save("standsign")
    # 쓰레기 봉투
    c = Canvas(26, 18, None, 6)
    for cx, cy, r, k in ((8, 11, 7, "b"), (18, 12, 6, "s")):
        for y in range(18):
            for x in range(26):
                q = math.hypot(x - cx, y - cy)
                if q < r: c.px(x, y, f"{k}{3 if (x - cx) + (y - cy) < -4 else (2 if q < r - 2 else 1)}")
        c.rect(cx - 1, cy - r - 1, 3, 2, f"{k}3")
    c.outline("k1"); c.save("bags")
    # 고양이. 앉은 모습 두 장(꼬리)
    for n in range(2):
        c = Canvas(20, 20, None, 1)
        c.rows(1, 1, [
            "..#...#.........", "..##.##.........", "..#####.........", ".#e###e#........", ".#######........", "..##n##.........", "..######........", ".#wwx####.......",
            ".#www#####......", ".#www######.....", "..#ww#######....", "..#ww#######....", "..#.w##x####....", "..#.#######.....", ".##.##.####.....", ".ww.ww.####....."],
            {"#": "o2", "x": "o1", "w": "s5", "n": "r4", "e": "g5"}, {"e": 230})
        t = [(12, 15), (13, 14), (14, 13), (15, 12), (15, 11), (15, 10)] if n else [(12, 15), (13, 15), (14, 15), (15, 15), (16, 14), (16, 13)]
        for x, y in t: c.rect(x + 1, y + 1, 2, 2, "o2"); c.px(x + 1, y + 2, "o1")
        c.outline("k0"); c.save(f"cat{n}")
    # 비닐우산 쓴 사람(뒷모습). 걸음 넉 장
    for n in range(4):
        c = Canvas(40, 72, None, 1); bob = 1 if n % 2 else 0
        for y in range(16):   # 우산
            r = [5, 9, 11, 13, 14, 15, 16, 17, 17, 18, 18, 18, 18, 18, 18, 18][y]
            for x in range(-r, r + 1): c.px(20 + x, 1 + y + bob, "b5" if x < -r * .45 and y > 2 else ("b4" if (x + 40) % 9 else "s6"))
        for x in range(2, 39): 
            if (x // 6) % 2 == 0: c.px(x, 17 + bob, "b3")
        c.rect(20, 0 + bob, 1, 2, "s5")
        b = bob
        c.rect(16, 15 + b, 9, 10, "w1"); c.rect(17, 14 + b, 7, 2, "w2"); c.rect(16, 23 + b, 9, 3, "w0"); c.rect(17, 16 + b, 2, 5, "w2")   # 머리
        c.rect(13, 26 + b, 15, 20, "o3"); c.rect(13, 26 + b, 2, 20, "o4"); c.rect(24, 26 + b, 4, 20, "o2"); c.rect(20, 28 + b, 1, 17, "o2")   # 노란 외투
        c.rect(11, 28 + b, 3, 14, "o2"); c.rect(27, 24 + b, 3, 10, "o3"); c.rect(28, 16, 1, 12 + b, "s4"); c.rect(11, 42 + b, 3, 2, "r5")
        c.rect(12, 45 + b, 17, 4, "o3"); c.rect(12, 48 + b, 17, 1, "o1")
        l = [(0, 0), (0, 3), (0, 0), (3, 0)][n]
        for i, x in enumerate((15, 22)):
            up = l[i]; c.rect(x, 49 + b, 4, 14 - up, "b0"); c.rect(x, 49 + b, 1, 14 - up, "b1"); c.rect(x - 1, 62 - up + b * 0, 5, 7, "r2"); c.rect(x - 1, 62 - up, 1, 7, "r3"); c.rect(x - 1, 68 - up, 5, 2, "k0")
        c.outline("k0"); c.save(f"walker{n}")
    # 둥근 표지, 십자 등, 이발소 등
    c = Canvas(24, 24, None, 1); c.ring(11.5, 11.5, 11, "s5", "b2"); c.g[:] = 0
    c.rows(8, 4, ["..##..", "..##..", "......", ".####.", "######", "#.##.#", "#.##.#", "..##..", ".####.", ".#..#.", ".#..#.", "##..##"], {"#": "s6"}); c.save("walksign")
    c = Canvas(26, 26, None, 1); c.rect(9, 1, 8, 24, "g4", 255); c.rect(1, 9, 24, 8, "g4", 255); c.rect(11, 3, 4, 20, "g5", 255); c.rect(3, 11, 20, 4, "g5", 255); c.outline("g1"); c.save("cross")
    for n in range(4):
        c = Canvas(10, 34, "s6", 1); c.g[:] = 220
        for y in range(34):
            for x in range(10):
                q = (x + y + n * 4) % 16; c.a[y, x] = STEP["r3" if q < 4 else ("s6" if q < 8 else ("b2" if q < 12 else "s6"))]
        c.shift(0, 0, 2, 34, -1); c.shift(8, 0, 2, 34, -1); c.rect(0, 0, 10, 4, "s3", 0); c.rect(0, 30, 10, 4, "s3", 0); c.rect(0, 0, 10, 1, "s5", 0); c.save(f"pole{n}")
    # 전봇대와 변압기
    c = Canvas(12, 128, "s3", 7); c.rect(0, 0, 3, 128, "s4"); c.rect(8, 0, 4, 128, "s1"); c.specks(0, 0, 12, 128, 30, -1)
    for y in range(8, 128, 26): c.rect(0, y, 12, 1, "s1"); c.rect(4, y + 9, 4, 1, "k1")
    c.rect(2, 60, 8, 22, "s6"); c.rect(3, 62, 6, 3, "r3"); c.rect(3, 67, 6, 1, "s3"); c.rect(3, 70, 5, 1, "s3"); c.save("pole_wood")
    c = Canvas(20, 32, "s2", 7); c.rect(0, 0, 4, 32, "s3"); c.rect(15, 0, 5, 32, "s1"); c.rect(0, 0, 20, 3, "s4"); c.rect(0, 28, 20, 2, "k1"); c.rect(6, 12, 8, 6, "o3"); c.drips(0, 4, 20, 5, 24); c.save("trans")
    c = Canvas(24, 8, "s6", 1); c.g[:] = 255; c.edge(0, 0, 24, 8, "s3", "s1"); c.g[0] = 0; c.save("lamp")
    for n, k in (("o", "o5"), ("r", "r5"), ("b", "b5")):
        c = Canvas(5, 7, None, 1); c.rect(1, 0, 3, 2, "k1"); c.rect(0, 2, 5, 4, k, 255); c.rect(1, 6, 3, 1, k, 255); c.rect(1, 3, 1, 1, "s6", 255); c.save("bulb_" + n)
    c = Canvas(8, 5, None, 1); c.rows(0, 0, ["...#....", ".#...#..", "........", "#......#", "..#..#.."], {"#": "b5"}); c.save("splash1")
    c = Canvas(8, 5, None, 1); c.rows(0, 0, ["........", "........", "...##...", "..#..#..", "...##..."], {"#": "b4"}); c.save("splash0")
    c = Canvas(28, 20, None, 1)
    for x, k in ((3, "b4"), (9, "r3"), (14, "s5"), (20, "g3")): c.rect(x, 2, 2, 14, k); c.rect(x + 1, 5, 2, 9, k); c.shift(x + 2, 5, 1, 9, -1); c.px(x, 0, "s5"); c.px(x + 1, 0, "s5"); c.px(x, 1, "s3")
    c.rect(1, 10, 25, 10, "s2"); c.edge(1, 10, 25, 10, "s4", "k1"); c.rect(1, 14, 25, 1, "s1"); c.save("umbrellas")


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
