"""음악다방 坂のうた 의 그림. 오래된 음악다방의 흔한 꾸밈(큰 스피커 한 쌍, 음반장, 카운터, 우단 의자와 낮은 탁자)에
짙은 초록 공기와 커튼 틈의 빛 한 줄기만 얹는다."""
import math

import numpy as np

from brush import Canvas, HUSH
from parts import mortar
from ramen import T, plank

for names, how in (("wall front", (.30, 1.08, 1.0)), ("carpet ceil", (.5, .70, .8)), ("speaker", (.2, .92, .8)), ("top wood", (.36, .82, .72)), ("cloth", (.30, .82, .9)), ("velvet", (.45, .92, .85)), ("black", (.4, .85, .5)), ("step side", (.45, .84, .55)), ("door", (.2, .92, .8))):
    for n in names.split(): HUSH["ut_" + n] = how


def rub(c, x, y, rx, ry, n, by=1):
    """몸이 오래 닿아 닳은 자리. 가운데일수록 촘촘하고 가장자리는 흩어진다."""
    for _ in range(n):
        a, d = c.d.uniform(0, math.tau), c.d.random() ** .8; c.shift(x + math.cos(a) * d * rx, y + math.sin(a) * d * ry, c.d.uniform(.4, 1.6), T, by)


def pleats(c, x, y, w, h, k="t", seed=0):
    """두꺼운 천의 주름. 골은 깊고 마루에만 빛이 얹힌다."""
    n = round(w * 3); u = np.arange(n) / 3
    v = np.sin(u * 1.05 + seed + .9 * np.sin(u * .23 + seed)) + .35 * np.sin(u * 2.7 + seed * 2)
    for i in range(n):
        lv = 0 if v[i] < -.55 else 1 if v[i] < .35 else 2 if v[i] < 1.05 else 3
        c.rect(x + i * T, y, T, h, f"{k}{lv}"); c.d.random() < .5 and c.shift(x + i * T, y + c.d.uniform(0, h * .8), T, c.d.uniform(3, h * .2), c.d.choice([-1, 1]))


def panels(c, w, h, x0=0):
    """소리를 먹는 벽: 삼베를 씌운 짙은 초록 판과 까만 허리널"""
    c.rect(0, 0, w, h, "t1"); y0 = 68
    for i in range(int(w * 3)): c.d.random() < .5 and c.shift(i * T, c.d.uniform(0, y0), T, c.d.uniform(2, 22), c.d.choice([-1, -1, 1]))
    for j in range(0, y0 * 3, 2): c.shift(0, j * T, w, T, -1, None) if j % 4 == 0 else None
    for x in np.arange(x0, w, 26):
        for y in (3, 36): c.edge(x + 1, y, 24, 31, "t2", "k1", T); [c.rect(x + a, y + b, T * 2, T * 2, "s3") for a in (2.4, 23) for b in (1.6, 28.6)]
        c.rect(x - .4, 0, 1.2, y0, "k1")
    c.rect(0, y0, w, h - y0, "k2"); c.rect(0, y0, w, 1.6, "k3"); c.rect(0, y0, w, T, "s4"); c.rect(0, y0 + 1.6, w, .7, "k0")
    for x in np.arange(x0, w, 13): c.edge(x + 1.5, y0 + 5, 10, h - y0 - 10, "k3", "k0", T)
    c.rect(0, h - 3, w, 3, "k1"); c.rect(0, h - 3, w, T, "k3"); rub(c, w * .5, h - 6, w * .5, 5, int(w * 2)); c.specks(0, 0, w, h, int(w), -1)


def room():
    c = Canvas(237, 99, "t1", 401); panels(c, 237, 99); c.save("ut_wall")
    c = Canvas(150, 99, "t0", 404); panels(c, 150, 99)       # 거리 쪽 벽: 천장부터 내려온 커튼. 한 군데가 덜 닫혔다.
    c.rect(56, 5, 90, 2, "s3"); c.rect(56, 5, 90, T, "s5"); pleats(c, 58, 7, 86, 88, "t", 1.3); c.fade(58, 7, 86, 9, -1, 1, 0); c.fade(58, 80, 86, 15, -1, 0, 1)
    for y in range(27 * 3, 80 * 3):
        q = (y / 3 - 27) / 53; a = 93.4 - .7 * math.sin(q * 5) - 2.3 * q; b = 96. + .5 * math.sin(q * 7 + 1) + 2.9 * q; c.rect(a - .7, y * T, .7, T, "t4"); c.rect(b, y * T, T * 2, T, "t3"); c.rect(a, y * T, b - a, T, None)
    c.save("ut_front")
    c = Canvas(24, 60, "o5", 405); [c.rect(i * T, j * T, T, T, "w6" if c.d.random() < .3 + j / 260 else "o5", 235) for i in range(72) for j in range(180)]; c.rect(0, 44, 24, 16, "s4", 150); c.rect(11, 0, 1.4, 60, "w3"); [c.rect(0, y, 24, 1, "w3") for y in (16, 33)]; c.save("ut_sky", 0)
    c = Canvas(96, 96, "t0", 406); c.rect(0, 0, 96, 96, "t1")      # 발소리를 먹는 융단
    for _ in range(5200): c.shift(c.d.uniform(0, 95), c.d.uniform(0, 95), c.d.uniform(.3, 1.3), T, c.d.choice([-1, -1, 1]))
    for i in range(6):
        for j in range(6): x, y = i * 16 + 8, j * 16 + 8; [c.shift(x + a, y + b, 1, 1, 1) for a, b in ((-2, 0), (0, -2), (2, 0), (0, 2), (-1, -1), (1, 1), (1, -1), (-1, 1))]
    rub(c, 48, 48, 14, 48, 500); c.save("ut_carpet")
    c = Canvas(96, 96, "k1", 407); [c.edge(i * 24 + .5, j * 24 + .5, 23, 23, "k2", "k0", T) for i in range(4) for j in range(4)]; c.specks(0, 0, 96, 96, 900, 1, 1); c.save("ut_ceil")
    c = Canvas(48, 48, "k2", 408)       # 여러 번 덧칠해 모서리가 닳은 까만 칠
    for i in range(144): c.shift(i * T, 0, T, 48, c.d.choice([-1, 0, 0, 0, 1]))
    c.edge(0, 0, 48, 48, "s3", "k0", T); rub(c, 24, 2, 22, 1.6, 120); c.save("ut_black")
    c = Canvas(48, 32, "g1", 409); c.rect(0, 0, 48, 32, "t2")       # 우단: 단추로 누빈 자리마다 골이 지고, 앉는 데는 털이 누웠다
    for _ in range(1500): c.shift(c.d.uniform(0, 47), c.d.uniform(0, 31), c.d.uniform(.3, 1.2), T, c.d.choice([-1, 1]))
    for j in range(32 * 3):
        for i in range(48 * 3):
            u, v = (i / 3 + j / 3) % 11, (i / 3 - j / 3) % 11
            if min(u, 11 - u, v, 11 - v) < .3: c.shift(i * T, j * T, T, T, -1)
    for a in range(5):
        for b in range(7): x, y = a * 11 + (b % 2) * 5.5, b * 5.5; c.rect(x - .4, y - .4, .9, .9, "t0"); c.shift(x - 1, y + .6, 2, T, 1)
    rub(c, 12, 18, 9, 9, 160); rub(c, 36, 18, 9, 9, 160); c.save("ut_velvet")
    c = Canvas(64, 24, "w3", 410); plank(c, 0, 0, 64, 24, "w", 3, 12, False); [c.ring(c.d.uniform(4, 60), c.d.uniform(4, 20), 1.8, "w4", thick=.35) for _ in range(9)]; [rub(c, x, 12, 7, 6, 90) for x in (10, 32, 54)]; c.edge(0, 0, 64, 24, "w5", "w1", T); c.save("ut_top")
    c = Canvas(48, 48, "w2", 411); plank(c, 0, 0, 48, 48, "w", 2, 12); c.save("ut_wood")
    c = Canvas(96, 14, None, 412)       # 카운터 뒤 선반의 잔과 원두 통
    c.rect(0, 12.6, 96, 1.4, "k2"); c.rect(0, 12.6, 96, T, "s3"); x = 2.
    while x < 90:
        if c.d.random() < .25: c.turned(x + 2.6, 4, [(0, 1.6), (1, 1.7), (1.1, 2.5), (8.6, 2.5)], c.d.choice(["s", "b", "w"]), 2.8, 8); c.rect(x + .8, 7.4, 3.6, 2.6, "s5"); x += 6.6
        else: c.turned(x + 1.8, 9, [(0, 1.8), (2.4, 1.7), (3.6, 1.)], "s", 4.6, 10); c.rect(x + 3.5, 9.6, 1, .5, "s5"); c.rect(x + 4.2, 9.6, T, 1.6, "s4"); x += 5.8
    c.save("ut_cups")
    # 벽에 건 액자: 연주자의 그림자만 그린, 지어낸 사진과 음반 표지
    for n in range(4):
        w, h = ((17, 22), (14, 14), (22, 16), (14, 14))[n]; c = Canvas(w, h, "k1", 413 + n); c.edge(0, 0, w, h, "s4", "k0", T * 2); c.rect(1.6, 1.6, w - 3.2, h - 3.2, "s6"); c.rect(3, 3, w - 6, h - 6, ("s3", "t2", "k3", "b1")[n])
        if n == 0: c.turned(8, 6, [(0, 1), (1.4, 1.7), (3, 1.2), (3.6, 2.6), (12, 3.2)], "k", 1.4); c.line(5.6, 11, 11.8, 14.6, "o2", None, T * 2); c.ring(12, 15.6, 1.1, "o3", "k1", None, T)
        if n == 1: [c.ring(7, 7, q, "s5", None, None, T) for q in (1, 2, 3)]
        if n == 2: c.rect(5, 9, 8, 1.4, "k0"); c.rect(5.6, 10, .7, 2.6, "k0"); c.rect(11.6, 10, .7, 2.6, "k0"); c.turned(15.4, 5, [(0, .8), (1.4, 1.3), (2.4, 1), (3, 1.8), (7.6, 2.2)], "k", .8); c.shift(3, 3, 7, 5, 1)
        if n == 3: [c.rect(3.8 + q * 1.4, 4 + (q * 5 % 4), .8, 6.6 - (q * 5 % 4), "s5") for q in range(5)]
        c.save(f"ut_frame{n}")

def things():
    c = Canvas(8, 11, None, 420); c.turned(4, .4, [(0, 1), (1, 2.6), (2.4, 3.6), (3.4, 3.7), (3.8, 3.2)], "s", 5.2, 170); c.rect(3.6, 4, .8, 5, "s3"); c.rect(3.6, 4, T, 5, "s5"); c.turned(4, 9, [(0, 1.2), (1, 2.2), (1.8, 2.4)], "s", 2.6); c.save("ut_lamp", 0)
    c = Canvas(31, 50, "w3", 430); plank(c, 0, 0, 31, 50, "w", 3, 10.4); c.edge(0, 0, 31, 50, "w5", "w1", 1)       # 어른 허리를 넘는 나무 통 스피커. 위는 나팔, 아래는 큰 울림판
    c.rect(2, 2, 27, 45, "k1"); c.edge(2, 2, 27, 45, "k0", "s3", T); c.rect(4, 4.4, 23, 10, "k2"); c.edge(4, 4.4, 23, 10, "s3", "k0", T); [(c.rect(5.6 + i * 3, 5.6, .6, 7.6, "s4"), c.rect(5.6 + i * 3, 5.6, T, 7.6, "s5")) for i in range(7)]
    c.ring(15.5, 30.6, 12.2, "s3", "k0", None, .9); [c.ring(15.5, 30.6, a, "k2", None, None, T) for a in (10.6, 9)]; [c.rect(a, b, T * 2, T * 2, "s5") for a, b in ((5.4, 20.6), (25, 20.6), (5.4, 40.4), (25, 40.4))]
    c.rect(11, 44.4, 9, 1.4, "o1"); c.rect(11, 44.4, 9, T, "o3"); c.save("ut_speaker")
    c = Canvas(20, 20, None, 431); [c.ring(10, 10, a, k, k) for a, k in ((9.6, "k2"), (8, "k3"), (3.4, "s2"), (2.2, "s3"))]; [c.ring(10, 10, a, "k1", None, None, T) for a in (6.8, 5.4, 4.2)]; c.save("ut_cone", .5)
    c = Canvas(24, 10, "s4", 432); c.edge(0, 0, 24, 10, "s6", "s2", T); c.rect(1.4, 1.4, 9, 4, "k1"); c.rect(2, 2, 7.8, 2.8, "o4", 90); c.line(6, 4.6, 7.6, 2.4, "k1", None, T); c.rect(12.4, 1.4, 9, 4, "k1"); c.rect(13, 2, 7.8, 2.8, "o4", 90); c.line(17, 4.6, 16, 2.4, "k1", None, T); [c.ring(3.6 + i * 4.2, 7.8, 1, "s6", "s3", None, T) for i in range(5)]; c.save("ut_amp", .4)
    for n in range(4):       # 사이펀 두 대: 알코올불이 일렁이고 거품이 오른다
        c = Canvas(20, 15, None, 433)
        for k in range(2):
            x = 5 + k * 10; c.rect(x + 3.1, 1, .6, 13, "s3"); c.rect(x - 3, 14, 7.4, 1, "k2"); c.rect(x - 1, 6.4, 4.6, .5, "s4"); c.turned(x, 1, [(0, 2.2), (4.6, 2.4), (5, .7), (6.6, .7)], "b", 3.4, 20); c.rect(x - 2, 3, 4, 2.4, "w2", 14); c.rect(x - 2, 3, 4, T, "w4", 30)
            c.ring(x, 9.6, 2.5, "b3", "b1", 20); c.rect(x - 2, 9.4, 4, 2, "w2" if k else "b2", 40); [c.rect(x - 1.4 + (q * 1.1 + n * .7) % 2.8, 10.8 - (n + q * 1.3) % 2.2, T, T, "s6", 80) for q in range(3)]
            h = (1.2, 1.7, 1.4, 1.9)[(n + k * 2) % 4]; c.rect(x - .8, 13.3, 1.6, .8, "s4"); c.rect(x - T, 13.3 - h, T * 2, h, "b4", 200)
        c.save(f"ut_siphon{n}", 0)
    c = Canvas(12, 22, None, 434); c.turned(6, 0, [(0, 5), (.5, 5.7), (2.6, 5.7), (3, 5.2)], "t", 1.8); c.rect(.6, 3, 10.8, T * 2, "s4"); c.rect(5.3, 3.6, 1.4, 16, "s3"); c.rect(5.3, 3.6, T, 16, "s5"); c.rect(1.6, 14.4, 8.8, .7, "s4"); c.turned(6, 19.4, [(0, 1.4), (1.4, 3.6), (2.4, 4.4)], "s", 2.4); c.save("ut_stool", .5)
    c = Canvas(11, 13, None, 435); c.rect(.6, .6, 9.6, 9.6, "s6"); c.edge(.6, .6, 9.6, 9.6, "s6", "s2", T); c.rect(1.4, 3.4, 8, 6, "t2"); c.ring(5.4, 6.4, 2, "s5", "s5"); c.rect(1.4, 1.6, 5, .6, "k1"); c.rect(0, 10.6, 11, .8, "w4"); c.line(2, 11, .6, 13, "w3", None, T * 2); c.line(9, 11, 10.4, 13, "w3", None, T * 2); c.save("ut_now")
    c = Canvas(17, 9, "s6", 421); c.edge(0, 0, 17, 9, "s6", "s3", T); c.text("お静かに", 8.5, 4.4, 3.6, "k2", None, "min"); c.specks(0, 0, 17, 9, 6, -1); c.save("ut_card")
    c = Canvas(11, 11, None, 422); c.ring(5.5, 5.5, 5.1, "k1", "k0"); [c.ring(5.5, 5.5, r, "k2" if i % 2 else "k1", None, None, T) for i, r in enumerate((4.6, 4.1, 3.6, 3.1, 2.6))]; c.ring(5.5, 5.5, 1.7, "s5", "s6"); c.rect(5.7, 4.3, 1, T, "k2"); c.rect(5.3, 5.3, T, T, "k0")
    for q in range(12): a = .5 + q * .035; [c.rect(5.5 + r * math.cos(a), 5.5 + r * math.sin(a), T, T, "s5", 70) for r in (4.4, 3.4, 2.4)]
    c.save("ut_disc", 0)
    c = Canvas(15, 12, "s4", 423); c.edge(0, 0, 15, 12, "s6", "s2", T); [c.shift(0, j * T, 15, T, c.d.choice([-1, 0, 1])) for j in range(36)]; c.ring(6.3, 6, 5.5, "s6", "k1", None, .5); c.rect(12.6, 1.2, 1.8, 1.8, "s3"); c.rect(13, 9.4, 1, 1, "t5", 200); c.save("ut_deck", 0)
    c = Canvas(9, 2, None, 424); c.rect(0, .6, 8.4, T, "s6"); c.rect(0, .3, 1.2, 1, "s4"); c.rect(7.6, .3, 1.4, 1, "s3"); c.save("ut_arm", 0)
    c = Canvas(64, 40, "k1", 425)       # 음반 칸: 흰 종이 등이 촘촘하다
    for y in (1, 14, 27):
        x = 1.
        while x < 62.6:
            if c.d.random() < .02: x += c.d.uniform(.6, 2); continue
            t = c.d.uniform(.3, 1.4); k = c.d.choice(["s4", "s5", "s5", "s6", "t2", "b2", "b3", "k3", "s3"]); c.rect(x, y + t, T, 11.6 - t, k); c.d.random() < .5 and c.rect(x, y + t + 1, T, c.d.uniform(1, 3), "k2"); x += T * c.d.choice([1, 1, 2])
        c.rect(0, y + 11.6, 64, 1.4, "k2"); c.rect(0, y + 11.6, 64, T, "s3")
    for x in (0, 21, 42, 63): c.rect(x, 0, 1, 40, "k2"); c.rect(x, 0, T, 40, "k3")
    HUSH["ut_shelf"] = (.3, .7, .8); c.save("ut_shelf")
    c = Canvas(6, 5, None, 426); c.turned(2.4, .6, [(0, 1.9), (2.4, 1.7), (3.2, 1.)], "s", 5.4); c.rect(4.2, 1.2, 1, .5, "s6"); c.rect(4.8, 1.2, T, 1.4, "s5"); c.rect(1, .7, 2.8, T, "k1"); c.rect(0, 4, 5.6, .5, "s6"); c.rect(.8, 4.5, 4, T, "s4"); c.save("ut_cup")
    c = Canvas(14, 36, None, 427)       # 문간 옷걸이의 외투와 모자
    c.rect(0, 1, 14, 1, "s4"); c.rect(0, 1, 14, T, "s6"); c.turned(4.6, 3, [(0, 1), (2, 3.4), (12, 3.6), (26, 4.2)], "s", 2.4); c.turned(10.4, 3, [(0, .8), (2, 2.6), (20, 3.2)], "b", 1.8); c.rect(4.4, 5, T, 22, "k1"); c.turned(10.4, 0, [(0, 1.4), (1.8, 1.7), (1.9, 3), (2.6, 3)], "k", 2.4); c.save("ut_coats")


def alley():
    """라멘집과 콘크리트 집 사이, 다방으로만 올라가는 계단"""
    c = Canvas(46, 15, "s3", 440); mortar(c, 0, 0, 46, 8, "s", 3); c.rect(0, 6.6, 46, 1.4, "s4"); c.rect(0, 7.7, 46, T, "s5"); mortar(c, 0, 8, 46, 7, "s", 2); c.fade(0, 11, 46, 4, -1, 0, 1); rub(c, 23, 4, 12, 4, 160)      # 윗면 8, 앞면 7
    for x in (4, 41): rub(c, x, 5, 4, 4, 40, -1); [c.rect(x + c.d.uniform(-4, 4), 7 + c.d.uniform(0, 3), c.d.uniform(.3, 1.2), T, c.d.choice(["g2", "g1", "g3"])) for _ in range(26)]
    for i in range(12): c.rect(6 + i * 3, 5.6, 2, T, "k2")
    c.save("ut_step")
    c = Canvas(40, 60, "s3", 441); mortar(c, 0, 0, 40, 60, "s", 3); [c.rect(0, y, 40, T, "s1") for y in (14, 29, 44, 59)]; [c.rect((j % 2) * 10 + i * 20, j * 15, T, 15, "s1") for j in range(4) for i in range(2)]; c.drips(0, 0, 40, 14, 40); c.save("ut_side")
    c = Canvas(29, 66, "k1", 442)       # 방음문: 솜을 넣고 가죽을 씌워 놋쇠 못을 박았다
    for j in range(66 * 3):
        for i in range(29 * 3):
            u, v = (i / 3 + j / 3 * .55) % 6.2, (i / 3 - j / 3 * .55) % 6.2; q = min(u, 6.2 - u, v, 6.2 - v); c.rect(i * T, j * T, T, T, "k0" if q < .34 else "k2" if q < 1.4 else "k3" if (u < 3.2) == (v > 3) else "k2")
    for j in range(-1, 14):
        for i in range(-1, 7):
            x, y = i * 6.2 + (j % 2) * 3.1, j * 5.63; 0 < x < 28 and 0 < y < 65 and (c.rect(x - .4, y - .4, .9, .9, "o2"), c.rect(x - .4, y - .4, T, T, "o4"))
    c.ring(14.5, 18, 5.6, "s4", "k0", None, 1.1); c.ring(14.5, 18, 5.9, "s5", None, None, T); c.line(11.6, 20, 16.4, 14.4, "s3", None, T)
    c.rect(3, 34, 1.6, 13, "o2"); c.rect(3, 34, T, 13, "o4"); c.rect(3.6, 38, T, 5, "o5"); c.edge(0, 0, 29, 66, "k3", "k0", 1); c.rect(1, 58, 27, 7, "s3"); [c.shift(1, 58 + j * T, 27, T, c.d.choice([-1, 0, 1])) for j in range(21)]; c.save("ut_door")
    c = Canvas(27, 27, None, 443)       # 간판: 나무를 둥글게 켜 까맣게 칠한 음반. 글자만 상아색이다.
    c.ring(13.5, 13.5, 12.8, "k2", "k1", None, .7); [c.ring(13.5, 13.5, r, "k3", None, None, T) for r in (11.6, 10.8, 10., 9.2)]; c.ring(13.5, 13.5, 7.6, "s4", "s5", None, T); c.text("坂のうた", 13.5, 12, 3.4, "k1", None, "min"); c.text("音楽", 13.5, 8, 2.4, "k1", None, "min"); c.text("二階", 13.5, 16.6, 2.6, "k1", None, "min"); c.ring(13.5, 19, .5, "k1", "k1"); c.save("ut_sign", .5)
    c = Canvas(34, 40, None, 444)       # 계단 벽에 겹겹이 붙은 연주회 전단
    for x, y, w, h, k, i, words in ((1, 2, 12, 17, "s5", "k2", "低音の夜"), (15, 0, 10, 14, "t2", "s6", "静寂"), (9, 16, 14, 19, "s6", "b1", "盤を聴く会"), (24, 12, 9, 13, "b1", "s6", "三人"), (22, 27, 11, 12, "s4", "k1", "冬の譜面")):
        c.rect(x + .5, y + .5, w, h, "k1"); c.rect(x, y, w, h, k); c.edge(x, y, w, h, "s6", "s3", T); m = c.d.randrange(3)
        if m == 0: [c.ring(x + w / 2, y + h * .38, r, i, None, None, T) for r in (1.4, 2.4, 3.4)]
        if m == 1: [c.rect(x + 1.5 + q * 1.7, y + 2 + (q * 7 % 5), .9, h * .5 - (q * 7 % 5) * .5, i) for q in range(int((w - 3) / 1.7))]
        if m == 2: c.line(x + 2, y + 3, x + w - 2, y + h * .6, i); c.line(x + 2, y + h * .55, x + w - 2, y + 4, i, None, T)
        c.text(words, x + w / 2, y + h - 3, 2.2, i, None, "min"); c.specks(x, y, w, h, 9, -1); c.rect(x + w - 2, y + h - 1.4, 2, 1.4, None)
    c.save("ut_bills")
    c = Canvas(3, 60, "s3", 445); c.rect(0, 0, 3, 60, "s3"); c.rect(.6, 0, .7, 60, "s5"); c.rect(2.2, 0, .8, 60, "s1"); [c.rect(-.2, y, 3.4, 1.4, "s2") for y in (6, 30, 54)]; c.drips(0, 8, 3, 4, 20); c.save("ut_pipe")
    c = Canvas(64, 64, None, 446); c.rect(0, 0, 64, 64, "k0")      # 커튼 틈으로 든 빛의 모양
    for y in range(64 * 3): q = y / 192; c.rect(29.5 - q * 2.6 - .8 * math.sin(q * 5), y * T, 5 + q * 5, T, "s6") if .06 < q < .94 else None
    c.save("ut_gobo", 0)


def all_uta(): room(); things(); alley()
