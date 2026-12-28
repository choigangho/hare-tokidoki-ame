"""라멘집: 앞면, 미닫이문, 안쪽 방과 집기. 눈금은 1/32 m, 점은 그 셋으로 쪼갠 1/96 m."""
import math
import numpy as np
from brush import Canvas, STEP, CLEAR, HUSH, mottle
from parts import *

# 주인공은 문의 붉은 천과 주방 창의 불빛 둘뿐이다. 나머지 면은 결만 남기고 물러난다.
for names, how in (("front side", (.42, .80, .72)), ("tile tile_end eave", (.38, .78, .6)), ("bay bay_side uta sign duct", (.30, .82, .7)), ("kitchen kitchen_end", (.52, .86, .62)), ("right part nook", (.45, .88, .76)),
                   ("ceil", (.5, .70, .68)), ("floor", (.5, .76, .62)), ("beam tansu", (.36, .84, .78)), ("counter", (.35, .82, .72)), ("countertop ledge", (.40, .88, .75)), ("tatami", (.55, .72, .6)), ("ticket ticket_side fridge steel stove", (.25, .72, .55)), ("chochin", (.12, .74, .82)), ("noren", (.10, .92, .92)), ("beer set bowl pitcher glass stool umbrellas", (.08, .86, .78))):
    for n in names.split(): HUSH["rm_" + n] = how

T = 1 / 3       # 점 하나
OPEN = (14, 142, 132, 82)      # 앞면에서 트인 자리


def plank(c, x, y, w, h, k="w", lo=3, pitch=5, down=True):
    """결이 보이는 가는 널"""
    n = 0; i = 0
    while i < (w if down else h) - .01:
        p = min(pitch, (w if down else h) - i); tone = lo + (c.d.random() < .22) - (c.d.random() < .25)
        a = (x + i, y, p, h) if down else (x, y + i, w, p)
        c.rect(*a, f"{k}{tone}")
        L = h if down else w
        for _ in range(int(L * p / 14)):       # 나뭇결
            u, v, l = c.d.uniform(0, p - T), c.d.uniform(0, L), c.d.uniform(2, 13)
            l = min(l, L - v); s = c.d.choice([-1, -1, 1])
            c.shift(*((a[0] + u, a[1] + v, T, l) if down else (a[0] + v, a[1] + u, l, T)), s)
        if c.d.random() < .5:      # 옹이
            u, v = c.d.uniform(1, max(1.1, p - 2)), c.d.uniform(2, L - 3)
            c.shift(*((a[0] + u, a[1] + v, 2 * T, 1.3) if down else (a[0] + v, a[1] + u, 1.3, 2 * T)), -2)
        c.shift(*((a[0], y, T, h) if down else (x, a[1], w, T)), 1)
        c.shift(*((a[0] + p - T, y, T, h) if down else (x, a[1] + p - T, w, T)), -2)
        i += pitch; n += 1


def bottle(c, x, y, k, label, h=14., w=4., glow=20):
    m = x + w / 2; r = w / 2; c.turned(m, y - h, [(0, .75), (1, .75), (1.01, .62), (h * .26, .66), (h * .36, r * .8), (h * .42, r), (h, r)], k, 1.6, glow, 1.8)
    c.rect(m - .75, y - h, 1.5, .8, "o3", glow); c.rect(m - .75, y - h, 1.5, T, "o5", glow)
    c.rect(x + T, y - h * .5, w - 2 * T, h * .25, label, glow); c.rect(x + w - 1, y - h * .5, 2 * T, h * .25, "w4", glow); c.rect(x + .8, y - h * .5 + .8, w - 2, T, "k2", glow); c.rect(x + 1, y - h * .5 + 1.7, w - 2.3, T, "r3", glow); c.rect(x + .7, y - h * .5, T, h * .25, "s6", glow + 30)


def bowls(c, x, y, n, k="r", w=9.):
    """엎어 포갠 그릇"""
    for j in range(n):
        b = y - j * 1.5; c.rect(x, b - 2, w, 1, f"{k}3" if k != "s" else "s6", 40); c.rect(x + 1, b - 1.2, w - 2, 1.2, f"{k}2" if k != "s" else "s4", 30); c.rect(x + .6, b - 2, 2.5, T, "s6" if k != "s" else "s6", 70); c.rect(x + 1.4, b - 1, w - 2.8, T, "o4" if k == "r" else "b2", 40)
    b = y - n * 1.5; c.rect(x + 2, b - 1.4, w - 4, 1.2, f"{k}2" if k != "s" else "s5", 40)


def ramen_bowl(c, x, y):
    c.turned(x + 7, y - 6.4, [(0, 6.8), (.7, 6.9), (2.4, 5.8), (4, 3.8), (5, 2.7), (5.1, 2.5), (6.4, 2.7)], "r", 2.4, 20)
    c.rect(x + .3, y - 6.4, 13.4, T, "r5", 60); c.rect(x + .8, y - 6.4 + T, 12.4, T, "r1", 10)
    for i in range(9):      # 테두리의 번개무늬
        a = x + 1.4 + i * 1.25; c.rect(a, y - 5, .9, T, "o4", 40); c.rect(a, y - 5, T, 1, "o4", 40); c.rect(a, y - 4.3, .7, T, "o4", 40)
    c.rect(x + 1, y - 7, 12, .7, "o3", 30); c.rect(x + 1.6, y - 7.4, 10, .5, "o4", 30)
    for i in range(12): c.rect(x + 3 + c.d.uniform(0, 5), y - 7.7 + c.d.uniform(0, .7), c.d.uniform(.7, 2), T, c.d.choice(["o5", "w6", "o4"]), 40)     # 면
    c.turned(x + 4, y - 8.1, [(0, 1.6), (.5, 2.1), (1.2, 1.9)], "r", 3.6, 20); c.rect(x + 3, y - 7.7, 1.6, T, "s6", 20)
    c.rect(x + 7, y - 8.1, 2.6, 1.3, "s6", 30); c.rect(x + 7.6, y - 7.9, 1.4, .9, "o4", 60); c.rect(x + 8, y - 7.7, .7, T, "o5", 80)
    for i in range(9): c.rect(x + 9.4 + c.d.random() * 2.4, y - 7.8 + c.d.random() * .8, T * 2, T, c.d.choice(["g4", "g5", "g3"]), 20)
    c.rect(x + 10.4, y - 10.4, 2.4, 3.2, "g1"); c.rect(x + 10.4, y - 10.4, T, 3.2, "g2"); c.specks(x + 10.4, y - 10.4, 2.4, 3, 5, -1)


W, DOOR, PASS = 160, (78, 160, 52, 64), (8, 158, 42, 34)      # 앞면 너비, 문 자리, 거리로 난 주방 창


def char(c, x, y, w, h, pitch=7):
    """불에 그을려 까매진 삼나무 널. 세로로 갈라진 결에 붉은 속살이 비친다."""
    plank(c, x, y, w, h, "w", 2, pitch)
    for _ in range(int(w * h / 26)):
        a, b, l = c.d.uniform(0, w - T), c.d.uniform(0, h), c.d.uniform(2, 16); l = min(l, h - b)
        c.rect(x + a, y + b, T, l, c.d.choice(["w1", "w1", "k2", "w3", "o0"]))
    for i in range(int(w // pitch) + 1):      # 못 자국
        for j in range(8, int(h), 27): c.rect(x + i * pitch + 2, y + j, T * 2, T * 2, "k1"); c.shift(x + i * pitch + 2, y + j + T * 2, T, 5, -1)


def post(c, x, y, w, h, k="w", lo=4):
    """모를 죽인 굵은 기둥"""
    c.rect(x, y, w, h, f"{k}{lo}")
    for _ in range(int(w * h / 5)): c.shift(x + c.d.uniform(0, w - T), y + c.d.uniform(0, h - 3), T, c.d.uniform(2, 12), c.d.choice([-1, -1, 1]))
    c.rect(x, y, T * 2, h, f"{k}{lo+2}"); c.rect(x + w - T * 2, y, T * 2, h, f"{k}{lo-2}"); c.rect(x + w - T * 4, y, T * 2, h, f"{k}{lo-1}")


def front():
    """앞면. 문과 주방 창은 비워 뒤의 방이 그대로 보인다. 앞으로 나온 처마·2층·간판은 game/pixel/shops/Ramen.gd 가 세운다."""
    c = Canvas(W, H, "w5", 21); mortar(c, 0, 0, W, 112, "w", 5); c.fade(0, 0, W, 26, -1, 1.2, 0); c.fade(0, 60, W, 50, -1, 0, .7)
    for x, y, n in ((96, 18, 60), (30, 66, 30), (140, 40, 44)):      # 미장이 갈라진 금과 떨어져 나간 자리
        for _ in range(n): c.rect(x, y, T, 1, "w2"); c.shift(x + T, y, T, 1, 1); y += 1; x += c.d.choice([-.7, -.33, 0, .33, .7])
    for x, y, w, h in ((108, 84, 13, 8), (147, 66, 9, 12)):
        c.rect(x, y, w, h, "w3"); c.rect(x + 1, y - 1, w - 3, 1, "w3"); [c.rect(x, y + j, w, T, "w5" if j % 3 else "w2") for j in range(h)]; c.rect(x, y, w, T, "w1")
    for y in (4, 100): post(c, 0, y, W, 6, "w", 3); c.rect(0, y, W, T * 2, "w5"); c.rect(0, y + 5.4, W, T * 2, "w1"); c.fade(0, y + 6, W, 7, -1, 1, 0)
    for x in (0, 74, 155): post(c, x, 0, 5, 112, "w", 3)
    for k in range(3): c.line(150 - k * 1.4, 0, 150 - k * 1.4 + (k - 1), 100, "k1", None, T * 2)      # 전선 다발
    c.rect(143, 50, 9, 13, "s4"); c.edge(143, 50, 9, 13, "s6", "s2", T); c.ring(147.5, 54.5, 2.6, "s2", "w6"); c.line(147.5, 54.5, 149, 53, "r3", None, T); c.rect(145, 59.6, 5, 1.6, "k2")
    # 아래층: 그을린 삼나무 널, 굵은 기둥, 돌 받침
    char(c, 0, 112, W, 112); c.rect(0, 112, W, 30, "w1"); char(c, 0, 112, W, 24, 9); c.fade(0, 136, W, 22, -1, 1.1, .1)
    x, y, w, h = PASS
    for a in (0, 53, 72, 131.4): post(c, a, 136, 6.4 if a != 53 else 4, 88)
    c.rect(x - 2, y - 3, w + 4, h + 6, "w4"); c.edge(x - 2, y - 3, w + 4, h + 6, "w6", "w2", T); c.rect(x - 1, y - 1, w + 2, h + 2, "w2")
    c.rect(x, y, w, h, None)
    for i in (14, 28): c.rect(x + i, y, 1.2, h, "w4"); c.rect(x + i, y, T, h, "w6")
    c.rect(x, y + 9, w, 1, "w4"); c.rect(x, y + 9, w, T, "w6")
    c.rect(4, 195, 50, 2.6, "w5"); c.rect(4, 195, 50, T, "w6"); c.rect(4, 197.6, 50, 1, "k1")
    for i in range(16):       # 창 밑의 대나무 발
        c.rect(5 + i * 3, 199, 2.6, 19, "o1"); c.rect(5 + i * 3, 199, T * 2, 19, "o3"); c.rect(6.6 + i * 3, 199, T, 19, "w2"); [c.rect(5 + i * 3, 201 + j * 6 + (i * 5 % 4), 2.6, T, "w2") for j in range(3)]
    for j in (202, 212): c.rect(5, j, 48, 1, "w2"); c.rect(5, j, 48, T, "w4")
    # 문틀과 문 위 창살
    x, y, w, h = DOOR
    c.rect(x - 1, 138, w + 2, y - 138, "w2")
    for i in range(1, 53, 4): c.rect(x + i, 140, 2.4, y - 144, "o2", 46); c.rect(x + i, y - 9, 2.4, 5, "o1", 30)
    c.rect(x - 1, 149, w + 2, 1, "w3"); c.rect(x - 1, 149, w + 2, T, "w5"); post(c, x - 2, y - 4, w + 4, 4, "w", 4); c.rect(x - 2, y - 4, w + 4, T * 2, "w6")
    # 문 오른쪽에는 손으로 쓴 나무패 하나만 건다.
    c.rect(143, 164, 11, 30, "w4"); plank(c, 143, 164, 11, 30, "w", 4, 11); c.edge(143, 164, 11, 30, "w5", "w1", T); c.text("中華そば", 148.5, 179, 5, "k1", None, "min", down=True, gap=-1.4)
    for a in range(0, W, 13): c.rect(a, 217, 12.6, 7, "s2"); c.edge(a, 217, 12.6, 7, "s4", "k1", T); c.specks(a, 217, 12, 6, 7, 1)
    c.drips(0, 112, W, 26, 60); c.fade(0, 112, W, 60, -1, .9, .1); c.fade(0, 190, W, 34, -1, 0, .7); foot(c, W); c.rect(*DOOR, None); c.rect(x, 223, w, 1, "s3"); c.save("rm_front")


def flank():
    """길 쪽으로 드러난 옆벽: 그을린 널과 빗물에 바랜 자국, 작은 창"""
    c = Canvas(243, H, "w2", 22); char(c, 0, 0, 243, H, 8)
    for y in (0, 74, 148): post(c, 0, y, 243, 5, "w", 3); c.fade(0, y + 5, 243, 8, -1, 1, 0)
    for x in (0, 80, 160, 238): post(c, x, 0, 5, H, "w", 3)
    for x, y, k in ((30, 28, "o"), (186, 28, None), (112, 170, "o")): window(c, x, y, 28, 26, 2, k, "w4", "blind")
    c.drips(0, 5, 243, 60, 90); c.drips(0, 79, 243, 40, 70, 1); c.fade(0, 180, 243, 44, -1, 0, 1)
    for i in range(0, 243, 13): c.rect(i, 217, 12.6, 7, "s2"); c.edge(i, 217, 12.6, 7, "s4", "k1", T)
    c.rect(147.6, 44.6, 32, 67.4, "w1"); c.rect(149, 46, 29, 66, None)      # 2층 음악다방의 문 자리(Uta.gd)
    foot(c, 243); c.save("rm_side")


def outside():
    """건물 앞으로 나온 것들: 기와, 2층 창, 간판, 그릇, 등"""
    c = Canvas(96, 32, "s1", 101)       # 기와 한 자락: 물결 모양으로 겹친다
    for j in range(4):
        for i in range(12):
            x, y = i * 8, j * 8; v = c.d.choice([0, 0, 1, -1]); c.rect(x, y, 8, 8, f"s{2 + max(0, v)}")
            for q in range(24): c.shift(x + q * T, y, T, 8, [1, 2, 2, 1, 1, 0, 0, 0, 0, -1, -1, -1, -2, -2, -2, -1, -1, 0, 0, 1, 1, 1, 0, 0][q])
            c.rect(x, y + 7.3, 8, T * 2, "k1"); c.rect(x, y, 5, T, "s5"); c.specks(x, y, 8, 7, 1, -1)
            if c.d.random() < .16: c.rect(x + c.d.uniform(0, 5), y + 6.3, c.d.uniform(1, 3), 1, c.d.choice(["g2", "g3"]))
    c.save("rm_tile")
    c = Canvas(96, 5, None, 102)      # 처마 끝 막새
    for i in range(12): c.ring(i * 8 + 3, 2.2, 2.1, "s4", "s2", None, .8); c.rect(i * 8 + 2.4, 1.6, 1.3, 1.3, "s4"); c.rect(i * 8 + 5, .6, 3, 1.8, "s2"); c.rect(i * 8 + 5, .6, 3, T, "s4")
    c.save("rm_tile_end")
    c = Canvas(96, 32, "w3", 103); plank(c, 0, 0, 96, 32, "w", 3, 6, False); [c.rect(i, 0, 3, 32, "w4") or c.rect(i, 0, T, 32, "w5") or c.rect(i + 2.4, 0, T * 2, 32, "w1") for i in range(2, 96, 12)]; c.save("rm_eave")
    c = Canvas(78, 20, "w2", 104)       # 간판: 비바람에 바랜 널 한 장에 새긴 글자
    plank(c, 0, 0, 78, 20, "w", 2, 10, False); c.edge(0, 0, 78, 20, "w4", "w1", 1)
    c.text("満天丸", 39.6, 10.6, 13, "k1", None, "min", bold=1.4); c.text("満天丸", 39, 10, 13, "w6", 22, "min", bold=1.2); c.save("rm_sign")
    # 2층 내민 창: 노란 발, 가는 살, 난간
    c = Canvas(74, 56, "w3", 105); post(c, 0, 0, 74, 56, "w", 3)
    for i in range(4):
        a = 4 + i * 17; on = i == 2; c.rect(a, 5, 15, 34, "o3" if on else "w4", 95 if on else 0)
        for j in range(0, 34, 1): c.shift(a, 5 + j, 15, T, -1)
        c.fade(a, 5, 15, 34, -1, .8, 0); c.rect(a, 5, 15, 1, "w1"); c.rect(a + 7, 5, .8, 34, "w4"); c.rect(a, 21, 15, .8, "w4"); c.edge(a - .6, 4.4, 16.2, 35.2, "w1", "w5", T)
    c.shift(42, 13, 6, 6, -2); c.shift(40, 19, 10, 20, -2)      # 불 켜진 한 칸에 비친 사람 그림자
    for i in range(0, 74, 3): c.rect(i + .6, 41, 1.6, 12, "w4"); c.rect(i + .6, 41, T, 12, "w6"); c.rect(i + 2.2, 41, .8, 12, "k1")
    c.rect(0, 39.6, 74, 2, "w5"); c.rect(0, 39.6, 74, T, "w6"); c.rect(0, 46, 74, 1, "w5"); c.rect(0, 53, 74, 3, "w3"); c.rect(0, 53, 74, T * 2, "w5"); c.save("rm_bay")
    c = Canvas(20, 56, "w3", 106); post(c, 0, 0, 20, 56, "w", 3); c.rect(3, 5, 14, 34, "w4", 0); c.fade(3, 5, 14, 34, -1, .9, 0); [c.rect(3 + i * 3.5, 5, .8, 34, "w4") for i in range(5)]; c.rect(3, 21, 14, .8, "w4"); [c.rect(i + .6, 41, 1.6, 12, "w4") for i in range(0, 20, 3)]; c.rect(0, 39.6, 20, 2, "w5"); c.save("rm_bay_side")
    c = Canvas(56, 15, "w3", 107); plank(c, 0, 0, 56, 15, "w", 3, 5, False); c.edge(0, 0, 56, 15, "w5", "w1"); c.text("坂のうた", 25, 6.2, 8, "w6", 20, "min", bold=1); c.text("音楽喫茶 ２階", 25, 12.2, 2.8, "w5", 0); c.ring(50, 7, 3.4, "w5", None, None, .7); c.rect(49.6, 6.6, 1, 1, "w5"); c.save("rm_uta")
    # 문 옆의 붉은 등. 오래 켜서 빛이 바랬다.
    c = Canvas(28, 38, None, 113); hh, ww = c.a.shape; yy, xx = np.mgrid[0:hh, 0:ww] / 3.; u = (yy - 3) / 32.; half = 13.2 * np.sqrt(np.clip(1 - np.abs(2 * u - 1) ** 3.4, 0, 1)); x = xx - 14; on = (np.abs(x) < half) & (u > 0) & (u < 1)
    rib = (yy - 3) % 2.4; q = np.abs(x) / np.maximum(half, .1); v = 3.5 - q ** 2 * 2.1 + 1.3 * np.exp(-(q * 2) ** 2 - ((u - .55) * 3) ** 2) - 1. * (rib < .5) + .4 * (rib > 1.7) + (mottle(hh, ww, .2, .2) - .5) * .7
    for i in range(6): c.a[on & (np.clip(np.round(v), 0, 5) == i)] = STEP[f"r{i}"]
    c.g[on] = np.clip(105 - q ** 2 * 80 - 40 * (rib < .5), 0, 255)[on]
    for y in (1, 34): c.rect(8, y, 12, 2.6, "k1"); c.rect(8, y, 12, T, "o2"); c.rect(9, y + 1.6, 10, T, "o3")
    c.text("らあめん", 14, 19, 7.4, "k1", 0, "min", down=True, gap=-1.7, bold=1.4); [c.rect(12 + i * .8, 36.6, T, 1.4, "r3") for i in range(6)]; c.save("rm_chochin")
    # 연통
    c = Canvas(12, 110, "s3", 114); [c.shift(i * T, 0, T, 110, [2, 2, 1, 1, 3, 1, 0, 0][i // 3 % 8] - 1) for i in range(36)]
    for j in range(8, 110, 22): c.rect(0, j, 12, 1.6, "s4"); c.rect(0, j, 12, T, "s6"); c.rect(0, j + 1.6, 12, T, "s1"); c.drips(0, j + 2, 12, 3, 14)
    for _ in range(22): c.rect(c.d.uniform(0, 11), c.d.uniform(0, 108), T * 2, c.d.uniform(1, 5), c.d.choice(["o1", "w3", "o0"]))
    c.save("rm_duct")
    # 줄에 거는 주문표
    for n in range(4):
        c = Canvas(5, 9, "w5", 120 + n); c.rect(0, 0, 5, 9, "w5"); c.edge(0, 0, 5, 9, "w6", "w4", T); c.rect(1.6, -.2, 1.8, 1.4, "r3", 40); c.text(("醤", "味", "塩", "餃")[n], 2.5, 3.4, 2.8, "k1", 20, "min"); [c.rect(.8, 5.4 + j, c.d.uniform(1.6, 3.4), T, "k3", 20) for j in range(3)]; c.save(f"rm_slip{n}")


def door():
    """미닫이 한 짝(34×64). 유리 자리는 비우고, 유리는 따로 끼운다."""
    for n in range(2):
        c = Canvas(34, 64, None, 30 + n); plank(c, 0, 0, 34, 64, "w", 4, 3.4)
        c.rect(3, 3, 28, 42, None)
        for x in (12, 21.4): c.rect(x, 3, 1, 42, "w4"); c.rect(x, 3, T, 42, "w6")
        for y in (14, 25, 36): c.rect(3, y, 28, 1, "w4"); c.rect(3, y, 28, T, "w6")
        c.edge(0, 0, 34, 64, "w6", "w2"); c.edge(2.4, 2.4, 29.2, 43.2, "w2", "w6", T)
        c.rect(3, 47, 28, 14, "w3"); plank(c, 3, 47, 28, 14, "w", 3, 4); c.edge(3, 47, 28, 14, "w1", "w5", T)
        c.fade(0, 52, 34, 12, -1, 0, .9)
        h = 29.6 if n == 0 else 1.4      # 손잡이: 손때로 반질반질하다
        c.rect(h, 27, 2.4, 9, "o1"); c.edge(h, 27, 2.4, 9, "o3", "k1", T); c.rect(h + .7, 28.4, 1, 6, "k1"); c.shift(h - 1, 25, 4, 13, 1)
        if n == 0:
            for x0, y0, x1, y1 in ((22.4, 34, 27, 28.6), (27, 28.6, 31, 27), (27, 28.6, 28.6, 36)): c.line(x0, y0, x1, y1, "s6", 20, T)
            for a, b in ((24.4, 31), (28.4, 27.8), (27.4, 32)): c.rect(a - 2, b - .8, 4, 1.7, "w5"); c.rect(a - 2, b - .8, 4, T, "w6"); c.rect(a - 2, b - .8, T, 1.7, "w3")
        c.save(f"rm_door_in{n}")
        if n == 1: c.rect(6, 38.4, 14, 5, "s6", 30); c.text("営業中", 13, 40.9, 3.6, "r2", 30)
        c.save(f"rm_door{n}")


def over():
    """다른 가게들의 문 위 창살"""
    c = Canvas(44, 24, None, 33); c.rect(0, 0, 44, 1.6, "w3"); c.rect(0, 0, 44, T, "w5"); c.rect(0, 21, 44, 3, "w3"); c.rect(0, 21, 44, T * 2, "w5"); c.rect(0, 23.3, 44, T * 2, "w1")
    for i in range(0, 44, 11): c.rect(i, 0, 1.2, 22, "w3"); c.rect(i, 0, T, 22, "w5")
    c.rect(0, 10, 44, 1, "w3"); c.rect(0, 10, 44, T, "w5"); c.save("rm_over")


def cloth():
    c = Canvas(54, 20, "r2", 5)
    for i in range(0, 54): c.shift(i + c.d.choice([0, T]), 0, T, 20, c.d.choice([-1, 1, 0, 0]))
    c.fade(0, 0, 54, 5, -1, 1, 0); c.rect(0, 0, 54, 1.2, "w4"); c.rect(0, 0, 54, T, "w6")
    for i in range(3): c.text("満天丸"[i], 9 + i * 18, 10, 12, "w5", None, "min", bold=1.4)
    c.rect(0, 17.4, 54, T * 2, "o3"); c.fade(0, 13, 54, 7, 1, 0, .5)
    for i in (1, 2): c.rect(i * 18 - T, 1.6, T * 2, 19, None)
    for i in range(0, 54, 2): c.rect(i + c.d.random(), 19.6, T, T * 2, None)
    c.rect(49.4, 13, 3.6, 3.6, "r3"); [(c.rect(49.2 + q, 12.7, .5, T, "w4"), c.rect(49.2 + q, 16.5, .5, T, "w4")) for q in range(4)]      # 덧대어 기운 자리
    c.save("rm_noren")


def grime(c, w, h, top=1., low=1.):
    """세월: 위쪽은 담배 연기에 누렇게 그을고, 아래쪽은 손때와 기름때가 앉고, 군데군데 얼룩이 흘러내린다."""
    c.fade(0, 0, w, h * .42, -1, top, 0); c.fade(0, h * .62, w, h * .38, -1, 0, low)
    for _ in range(int(w / 22)):
        x, y = c.d.uniform(0, w), c.d.uniform(0, h * .6)
        for _ in range(14): a = c.d.gauss(0, 3.4); c.shift(x + a, y + abs(c.d.gauss(0, 2)), c.d.uniform(.4, 1.6), c.d.uniform(2, 16) * max(.2, 1 - abs(a) / 7), -1)
    c.specks(0, 0, w, h, int(w * h / 90), -1)


def back():
    """부엌 뒷벽: 흰 타일, 후드, 선반, 걸어 둔 국자"""
    c = Canvas(160, 88, "s4", 61)
    tw = 4.
    for j in range(22):
        for i in range(42):
            x = i * tw - (j % 2) * 2; v = c.d.random(); k = "w6" if v < .93 else "s5"
            c.rect(x, j * tw, tw - T, tw - T, k); c.rect(x, j * tw, tw - T, T, "s6"); c.rect(x + tw - T * 2, j * tw, T, tw - T, "w5")
    c.fade(0, 0, 160, 30, -1, .9, .1); c.fade(0, 60, 160, 28, -1, 0, .8); c.drips(0, 24, 160, 9, 22); c.specks(0, 20, 160, 60, 40, -1)
    # 스테인리스 후드
    c.rect(14, 0, 76, 14, "s3"); c.rect(10, 14, 84, 8, "s4"); c.rect(10, 14, 84, T * 2, "s6"); c.rect(10, 21, 84, 1, "s1")
    for i in range(14, 90, 3): c.shift(i, 0, T, 14, c.d.choice([-1, 1]))
    c.fade(10, 14, 84, 8, 1, .7, 0, True); c.rect(22, 22, 60, 1, "s2"); [c.rect(26 + i * 20, 22, 10, 1.4, "o5", 255) for i in range(3)]
    c.drips(10, 16, 84, 26, 7)
    # 후드 밑 봉에 건 국자와 채
    c.rect(16, 29, 72, .8, "s5"); c.rect(16, 29.6, 72, T, "s2")
    for i, k in enumerate("lsltslsl"):
        x = 20 + i * 9; c.rect(x, 29.4, .7, 11, "s3"); c.rect(x + .7, 30, T * 2, 10, "k2")
        if k == "l": c.rect(x - 1.2, 40.6, 5, 4, "w5"); c.rect(x - 1.6, 40, 4, 3, "s3"); c.rect(x - 1.6, 40, 4, T, "s6"); c.rect(x - 1, 43, 2.8, .7, "s3")
        elif k == "s": c.rect(x - 2, 40, 5, 5, "s3"); [c.rect(x - 2 + a * .8, 40, T, 5, "s5") for a in range(6)]; c.rect(x - 2, 40, 5, T, "s6")
        else: c.rect(x - 1, 40, 2.6, 6, "s5"); c.rect(x - 1, 40, T, 6, "s6")
    # 오른쪽 선반: 그릇 더미, 술병
    for j, y in enumerate((24, 42, 58)):
        c.rect(98, y, 48, 1.6, "w4"); c.rect(98, y, 48, T, "w6"); c.rect(98, y + 1.6, 48, 1.4, "w1"); c.shift(98, y + 3, 48, 3, -1)
        x = 100
        while x < 137:
            if j == 0: k = c.d.choice("gwotr"); bottle(c, x, y, k, c.d.choice(["s6", "w6", "o4"]), c.d.uniform(12, 16)); x += 5
            elif j == 1: bowls(c, x, y, c.d.randint(3, 6), c.d.choice("rrs")); x += 10.4
            else:
                if c.d.random() < .5: bowls(c, x, y, c.d.randint(2, 4), "s", 7); x += 8.6
                else: c.rect(x, y - 8, 6, 8, "s4", 20); c.rect(x, y - 8, 1, 8, "s6", 40); c.rect(x - .4, y - 9, 6.8, 1.4, "r3", 30); c.rect(x + 1.4, y - 6, 3.6, 3, "w6", 30); x += 8
    # 왼쪽 위 시계와 부적, 아래 조리대 벽
    c.ring(5, 9, 4.4, "w2", "s6", 90, 1.); c.rect(5, 6, .6, 3.4, "k1", 0); c.rect(5, 9, 2.4, .6, "k1", 0)
    c.rect(2.4, 28, 5, 12, "w6", 30); c.text("商売繁盛", 5, 34, 2.4, "k1", 20, "min", down=True, gap=-1.8); c.rect(3.4, 28.6, 3, 1, "r3", 30)
    c.rect(0, 66, 160, 22, "s3"); c.rect(0, 66, 160, .7, "s6"); [c.rect(i, 68, 24, 18, "s4") or c.edge(i, 68, 24, 18, "s5", "s1", T) or c.rect(i + 9, 70, 6, 1, "s1") for i in range(2, 146, 25)]
    grime(c, 160, 88, 1.1, .8); c.save("rm_kitchen")
    e = Canvas(62, 88, "s4", 62); e.lay(c.a[:, 285:471], c.g[:, 285:471], 0, 0); e.save("rm_kitchen_end")      # 주방 끝벽의 선반


def sides():
    kept = {}
    for side in "lr":
        c = Canvas(160, 88, "w5", 71 if side == "l" else 74)
        mortar(c, 0, 0, 160, 60, "w", 5); c.fade(0, 0, 160, 26, -1, .9, 0)     # 담배 연기와 기름에 누레진 벽
        plank(c, 0, 58, 160, 30, "w", 3, 5); c.rect(0, 57, 160, 1.6, "w4"); c.rect(0, 57, 160, T, "w6"); c.rect(0, 58.6, 160, 1, "w1"); c.rect(0, 85, 160, 3, "w2")
        for a in (0, 78, 156): c.rect(a, 0, 4, 88, "w3"); c.rect(a, 0, T, 88, "w5"); c.rect(a + 3.6, 0, T, 88, "w1"); [c.shift(a + c.d.uniform(0, 3.6), c.d.uniform(0, 80), T, c.d.uniform(3, 9), c.d.choice([-1, 1])) for _ in range(40)]
        def poster(x, y, w, h, k, words, ink, art):
            c.rect(x + .7, y + .7, w, h, "w2"); c.rect(x, y, w, h, k, 12); c.edge(x, y, w, h, "s6", None, T)
            for a, b in ((0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)): c.rect(x + a, y + b, 1, 1, "s6", 20)
            art(x, y, w, h); c.text(words, x + w / 2, y + h - 4, 4.4, ink, 14); c.specks(x, y, w, h, 8, -1)
        def beer(x, y, w, h):
            c.rect(x + 5, y + 5, 9, 14, "o3", 14); c.rect(x + 5, y + 5, 9, 3, "s6", 14); c.rect(x + 14, y + 8, 2, .8, "s5", 14); c.rect(x + 15.4, y + 8, .8, 7, "s5", 14); c.rect(x + 14, y + 14.4, 2, .8, "s5", 14); c.rect(x + 6, y + 9, 1, 9, "o5", 14); [c.rect(x + 7 + c.d.random() * 6, y + 9 + c.d.random() * 9, T, T, "o5", 14) for _ in range(16)]
        def wave(x, y, w, h):
            for j in range(int(h * 3 * .55)):
                for i in range(int(w * 3)):
                    v = math.sin(i * .13 + j * .05) * 4 + j - 10
                    if v > 0: c.rect(x + i * T, y + 6 + j * T, T, T, ["s6", "b3", "b2", "b1"][min(3, int(v / 6))], 10)
            c.ring(x + w * .68, y + 6, 3, "r3", "r3", 10)
        def cat(x, y, w, h):
            c.rows(x + w / 2 - 6, y + 4, ["#..#........", "####.......#", "#x#x.......#", "#######...#.", "##########..", ".#########..", ".##.##.###..", ".#...#.#.#.."], {"#": "k1", "x": "o5"}, {"x": 80})
        if side == "l":
            poster(12, 14, 20, 28, "b1", "生ビール", "s6", beer); poster(37, 10, 17, 24, "w6", "潮祭", "r3", wave); poster(58, 20, 15, 18, "o4", "猫日和", "k1", cat)
            c.rect(37, 38, 13, 15, "s6", 14); c.rect(37, 38, 13, 3, "r3", 14); c.text("十月", 43.5, 39.6, 2.6, "s6", 14)      # 달력
            for j in range(5):
                for i in range(7): c.rect(38 + i * 1.7, 42.6 + j * 2, .7, .7, "r3" if i == 0 else "k3", 0)
            # 손때 묻은 만화책 선반
            c.rect(88, 18, 60, 38, "w1"); c.rect(86, 16, 64, 2, "w4"); c.rect(86, 16, 64, T, "w6")
            for y in (30, 43, 56):
                x = 89.
                while x < 145:
                    if c.d.random() < .08: x += c.d.uniform(1, 4); continue
                    ww, hh = c.d.choice([1.3, 1.7, 2., 2.4]), c.d.uniform(8, 10.4); k = c.d.choice(["r2", "r3", "b2", "b1", "g2", "o3", "o2", "v2", "s5", "w5", "t2", "s6", "w6"])
                    c.rect(x, y - hh, ww, hh, k, 6); c.rect(x, y - hh, T, hh, k[0] + str(int(k[1]) + 1), 6); c.rect(x + T, y - hh + 1.4, ww - 2 * T, c.d.uniform(2, 4), "s6" if k[0] != "s" else "r3", 6); c.rect(x + T, y - 1.6, ww - 2 * T, T, "o4", 6); x += ww
                c.rect(86, y, 64, 1.4, "w4"); c.rect(86, y, 64, T, "w6"); c.shift(88, y + 1.4, 60, 2, -1)
            c.rect(86, 16, 2, 42, "w4"); c.rect(148, 16, 2, 42, "w3")
        else:
            c.rect(10, 12, 62, 30, "k1"); c.edge(10, 12, 62, 30, "w4", "w2", 1.4)       # 까만 칠판에 분필
            c.text("本日のおすすめ", 41, 17, 5, "o5", 12); c.text("潮ラーメン", 30, 25, 5.4, "s6", 12, "min"); c.text("九百円", 62, 25, 4, "r5", 12, "min"); c.text("焼豚丼", 26, 33, 5.4, "s6", 12, "min"); c.text("五百円", 62, 33, 4, "r5", 12, "min"); c.line(14, 38, 66, 38.6, "s4", t=T); c.specks(12, 14, 58, 26, 60, 1)
            c.rect(88, 14, 24, 30, "w2"); c.rect(89, 15, 22, 28, "b1", 20); c.edge(88, 14, 24, 30, "w5", "w2", T); [c.line(92 + i * 3, 40, 100 + i * 3, 18, "b3", 30, T) for i in (0, 1, 3)]     # 거울
            for i, (k, w) in enumerate((("w6", 9), ("w6", 9), ("s6", 9), ("w6", 9))):     # 단골이 쓰고 간 색지
                x = 116 + (i % 3) * 12; y = 12 + (i // 3) * 14 + i % 2; c.rect(x, y, w, 10, k, 12); c.edge(x, y, w, 10, "o4", "o2", T)
                px, py = x + 1.5, y + 5
                for q in range(26): nx = px + c.d.uniform(-.2, .8); ny = min(y + 9, max(y + 1, py + c.d.uniform(-2, 2))); c.line(px, py, min(nx, x + w - 1), ny, "k1", 6, T); px, py = min(nx, x + w - 1), ny
            for i in range(5): c.rect(90 + i * 11, 49, 1.4, 2.6, "o3"); c.rect(90 + i * 11, 49, T, 2.6, "o5")
            c.rect(86, 48, 60, 1.4, "w3"); c.rect(86, 48, 60, T, "w5")
        kept[side] = c
    cut = lambda k, x, w: (kept[k].a[:, round(x * 3):round((x + w) * 3)], kept[k].g[:, round(x * 3):round((x + w) * 3)])
    # 오른쪽 벽: 안쪽(왼쪽)부터 만화 선반, 서랍 계단 위의 빈 벽, 들머리의 포스터
    c = Canvas(238, 88, "w5", 72); mortar(c, 0, 0, 238, 60, "w", 5); c.fade(0, 0, 238, 26, -1, .9, 0); plank(c, 0, 58, 238, 30, "w", 3, 5); c.rect(0, 57, 238, 1.6, "w4"); c.rect(0, 57, 238, T, "w6"); c.rect(0, 58.6, 238, 1, "w1"); c.rect(0, 85, 238, 3, "w2")
    c.lay(*cut("l", 85, 66), 6, 0); c.lay(*cut("l", 10, 66), 163 * 3, 0); c.lay(*cut("r", 113, 40), 92 * 3, 0)
    for a in (0, 78, 157, 233): post(c, a, 0, 5, 88, "w", 3)
    for y, who in ((56, "五つ"), (51.6, "六つ"), (48.4, "七つ"), (43, "九つ"), (34.4, "十二")): c.rect(157.6, y, 3, T, "w6"); c.rect(157.6, y + T, 3, T, "k1"); c.text(who, 164.6, y, 2.4, "k1", None, "min")
    grime(c, 238, 88, 1.2, .9); c.save("rm_right")
    c = Canvas(78, 88, "w5", 75); mortar(c, 0, 0, 78, 60, "w", 5); plank(c, 0, 58, 78, 30, "w", 3, 5); c.lay(*cut("r", 8, 66), 18, 0); [post(c, a, 0, 5, 88, "w", 3) for a in (0, 73)]; grime(c, 78, 88, 1.2, .8); c.save("rm_part")
    # 안쪽 자리의 뒷벽: 노을이 비치는 창호, 족자
    c = Canvas(90, 88, "w5", 76); mortar(c, 0, 0, 90, 88, "w", 5); c.fade(0, 0, 90, 24, -1, 1, 0); c.fade(0, 60, 90, 28, -1, 0, .5)
    c.rect(10, 16, 46, 44, "w2"); c.rect(12, 18, 42, 40, "o5", 215); c.fade(12, 18, 42, 40, -1, .1, 1.0)
    for i in range(9):       # 창호에 비친 나뭇가지
        x, y = 54., 24. + i * .8; a = 2.6 + i * .12
        for q in range(26 - i): c.shift(x, y, 1.2, T * 2, -1); x += math.cos(a) * 1.; y += math.sin(a) * .7; a += c.d.uniform(-.22, .22); c.d.random() < .4 and c.shift(x - 1, y - 1, 2, 1.3, -1)
    for i in range(7): c.rect(12 + i * 7 - .5, 18, 1, 40, "w3"); c.rect(12 + i * 7 - .5, 18, T, 40, "w5")
    for j in range(6): c.rect(12, 18 + j * 8 - .5, 42, 1, "w3"); c.rect(12, 18 + j * 8 - .5, 42, T, "w5")
    c.rect(32, 17, 2, 42, "w3"); c.edge(9, 15, 48, 46, "w5", "w1", 1); c.rect(6, 60, 54, 2.4, "w4"); c.rect(6, 60, 54, T, "w6")
    c.rect(66, 12, 14, 44, "w6", 20); c.rect(66, 12, 14, 5, "b1", 10); c.rect(66, 50, 14, 6, "b1", 10); c.rect(64.6, 10.6, 16.8, 1.4, "w2"); c.rect(64.6, 56, 16.8, 1.6, "w2"); c.text("和敬清友", 73, 33.6, 7, "k1", 10, "min", down=True, gap=-1.6, bold=1); c.rect(76, 45, 2.4, 2.4, "r3", 20)
    for a in (0, 85): post(c, a, 0, 5, 88, "w", 3)
    post(c, 0, 0, 90, 5, "w", 3); grime(c, 90, 88, .8, .6); c.save("rm_nook")


def surfaces():
    c = Canvas(96, 96, "w4", 41)      # 바닥 타일: 붉은 벽돌빛과 크림이 엇갈린다
    for j in range(12):
        for i in range(12):
            k = ("w3", "w3", "r1")[c.d.randrange(3)] if (i + j) % 2 else ("w5", "w5", "w4")[c.d.randrange(3)]
            c.rect(i * 8, j * 8, 8 - T, 8 - T, k); c.shift(i * 8, j * 8, 8 - T, T, 1); c.shift(i * 8, j * 8, T, 8 - T, 1); c.rect(i * 8, j * 8 + 8 - T, 8, T, "k1"); c.rect(i * 8 + 8 - T, j * 8, T, 8, "k1"); c.shift(i * 8, j * 8 + 7.3, 7.6, T, -1)
    c.specks(0, 0, 96, 96, 260, -1); c.specks(0, 0, 96, 96, 80, 1, 2); c.save("rm_floor")
    c = Canvas(96, 96, "w2", 42); plank(c, 0, 0, 96, 96, "w", 2, 8); c.fade(0, 0, 96, 96, -1, .4, .4); c.save("rm_ceil")
    c = Canvas(32, 8, "w3", 43); plank(c, 0, 0, 32, 8, "w", 3, 8, False); c.save("rm_beam")
    c = Canvas(96, 96, "g4", 50)      # 다다미
    for j in range(2):
        y = j * 48; c.rect(0, y, 96, 48, "o2" if j else "w5"); [c.shift(0, y + q * T, 96, T, c.d.choice([-1, 0, 1, 0])) for q in range(144)]; [c.shift(q * 1.6, y, T, 48, -1) for q in range(60)]; c.rect(0, y, 96, 2, "g1"); c.rect(0, y + 2, 96, T, "k1"); [c.rect(q, y + .7, 1.4, .7, "o2") for q in range(0, 96, 4)]
    c.save("rm_tatami")
    # 서랍 계단: 계단마다 서랍과 여닫이를 짜 넣은 옆면. 왼쪽이 높다.
    c = Canvas(70, 70, None, 51)
    for i in range(5):
        x, y = i * 14, i * 14; h = 70 - y; plank(c, x, y, 14, h, "w", 3, 7, False); c.rect(x, y, 14, 1.6, "w5"); c.rect(x, y, 14, T, "w6"); c.edge(x, y, 14, h, "w5", "w1", T)
        for j in range(5 - i):
            b = y + 2.6 + j * 14; c.rect(x + 1, b, 12, 10.6, "w4"); plank(c, x + 1, b, 12, 10.6, "w", 4, 5.3, False); c.edge(x + 1, b, 12, 10.6, "w6", "w1", T)
            if (i + j) % 3 == 1: c.rect(x + 6.7, b, T * 2, 10.6, "k1"); [c.rect(x + a, b + 4, .8, 2.4, "k1") for a in (5.2, 8.2)]; [c.rect(x + a, b + q, 1.6, 1, "k1") for a in (1, 11.4) for q in (1.4, 8)]
            else: c.rect(x + 1, b + 5, 12, T * 2, "k1"); [(c.rect(x + 5, b + q, 4, .7, "k1"), c.rect(x + 5, b + q + .7, T, 1, "k1"), c.rect(x + 8.7, b + q + .7, T, 1, "k1"), c.rect(x + 5, b + q, 4, T, "o2")) for q in (2, 7)]
    c.save("rm_tansu")
    # 카운터 앞판: 붉은 칠에 세로 살, 발걸이
    c = Canvas(122, 32, "r1", 44)
    for i in range(0, 122, 3): c.rect(i, 3, 2, 25, "r2"); c.rect(i, 3, T, 25, "r3"); c.rect(i + 2, 3, 1, 25, "k1"); c.shift(i + c.d.random(), c.d.uniform(4, 22), T, c.d.uniform(2, 6), 1)
    c.rect(0, 0, 122, 3, "w4"); c.rect(0, 0, 122, T * 2, "w6"); c.rect(0, 2.6, 122, .7, "k1"); c.rect(0, 28, 122, 4, "k2"); c.fade(0, 16, 122, 12, -1, 0, 1); c.specks(0, 14, 122, 14, 60, -1); c.save("rm_counter")
    c = Canvas(122, 20, "w4", 45); plank(c, 0, 0, 122, 20, "w", 4, 7, False); c.rect(0, 0, 122, T, "w6"); [c.ring(c.d.uniform(4, 118), c.d.uniform(4, 16), 2.2, "w3", thick=.4) for _ in range(20)]
    for x in (12, 36, 60, 84, 106):
        for q in range(5): c.shift(x - 7 + q * 1.3, 20 - 5 + q, 15 - q * 2.6, 1, 1)
        c.fade(x - 6, 12, 12, 6, 1, 0, .5)
    for _ in range(9): a, b = c.d.uniform(3, 118), c.d.uniform(9, 19); c.rect(a, b, 1.2, T, "k1"); c.rect(a + T, b + T, .6, T, "o1")
    for _ in range(7): a, b = c.d.uniform(6, 112), c.d.uniform(3, 14); [c.shift(a + q * .8 + c.d.random(), b + c.d.uniform(-.6, .6), .8, T * 2, -1) for q in range(8)]
    c.save("rm_countertop")
    c = Canvas(122, 8, "w4", 46); plank(c, 0, 0, 122, 8, "w", 3, 4, False); c.rect(0, 0, 122, T, "w6"); c.save("rm_ledge")
    c = Canvas(40, 28, "s4", 47); c.edge(0, 0, 40, 28, "s6", "s2"); [c.shift(i * T, 0, T, 28, c.d.choice([-1, 0, 0, 1])) for i in range(120)]; [c.rect(x, 18, 3, 3, "k1") or c.rect(x + .6, 18.6, 1.7, 1.7, "r3") for x in (6, 15, 24, 33)]; c.rect(0, 9, 40, T, "s2"); c.drips(0, 0, 40, 20, 10); c.save("rm_stove")
    c = Canvas(24, 24, "s3", 48); [c.shift(i * T, 0, T, 24, c.d.choice([-1, 0, 0, 1])) for i in range(72)]; c.edge(0, 0, 24, 24, "s5", "s1", T); c.save("rm_steel")
    # 부엌 앞에 내린 판자와 차림표 나무패
    c = Canvas(150, 24, "w2", 49); plank(c, 0, 0, 150, 24, "w", 2, 6, False); c.edge(0, 0, 150, 24, "w4", "k1"); c.save("rm_header")
    for n, t in enumerate(["らあめん", "味噌", "塩そば", "担々麺", "餃子", "炒飯", "ビール", "メンマ", "煮玉子", "冷酒", "ゆず塩", "めし", "焼豚"]):
        c = Canvas(8, 21, "w6", 90 + n); plank(c, 0, 0, 8, 21, "w", 6, 8); c.edge(0, 0, 8, 21, "s6", "w3", T); c.rect(3.6, .6, .8, .8, "k1"); c.text(t, 4, 9.6, 4.4, "k1" if n % 5 else "r2", 14, "min", down=True, gap=-1.6, bold=1); c.text("%s百円" % "八九七十五六四三二六九二七"[n], 4, 18.6, 2.1, "r2", 10); c.g[:] = np.maximum(c.g, 16); c.save(f"rm_tag{n}")


def things():
    c = Canvas(12, 23, None, 1)      # 둥근 걸상
    c.turned(6, 0, [(0, 5.2), (.6, 5.8), (2.4, 5.8), (3, 5.3)], "r", 2.8); c.rect(.8, 0, 10.4, T, "r5"); c.rect(.4, 2.3, 11.2, T, "s5"); c.turned(6, 3, [(0, 1), (18, 1)], "s", 3.4, None, 2); c.turned(6, 13.6, [(0, 4), (.8, 4)], "s", 3.6); c.turned(6, 20.6, [(0, 1.6), (.8, 3.6), (1.6, 5), (2.4, 5.2)], "s", 3.2); c.save("rm_stool")
    c = Canvas(22, 12, None, 2)       # 양념통, 젓가락통, 휴지
    bottle(c, 0, 12, "w", "r3", 8.6, 3.2); bottle(c, 3.8, 12, "r", "o4", 7.4, 2.9); c.turned(8.6, 5, [(0, 1.2), (.4, 1.6), (1.4, 1.6)], "s", 4.4); c.turned(8.6, 6.4, [(0, 1.5), (5.6, 1.6)], "o", 1.6, 10, 2); c.rect(7.4, 8, 2.4, 1.6, "s6"); c.rect(7.8, 8.6, 1.6, T, "r3")
    for i in range(9): c.rect(11.4 + (i * 7 % 9) * .42, .5 + (i % 4) * .5, T, 5.6, ["w5", "o2", "w6", "w3"][i % 4])
    c.turned(13, 5, [(0, 2), (7, 2)], "w", 2.6); c.rect(11, 7.4, 4, T * 2, "o3"); c.rect(11, 9.8, 4, T * 2, "o3")
    c.rect(16, 8, 6, 4, "s5"); c.fade(16, 8, 6, 4, -1, 0, 1, True); c.rect(16, 8, 6, T, "s6"); c.rect(16.7, 9.4, 4.4, 1.6, "b2"); c.rect(17.2, 9.9, 3.3, T, "s6"); [c.rect(17.4 + i * T, 7 - (i % 3) * T, T, 1.2, "s6") for i in range(8)]; c.save("rm_set")
    c = Canvas(14, 11, None, 3); ramen_bowl(c, 0, 11); c.save("rm_bowl")
    c = Canvas(4, 5, None, 4); c.turned(2, 0, [(0, 1.8), (5, 1.4)], "b", 3., 14, 2); c.rect(.4, 1.2, 3.2, T, "b5", 60); c.rect(.3, 0, 3.4, T, "b5", 50); c.rect(1.4, 2, .9, .8, "b5", 30); c.rect(2.3, 1.8, .6, .7, "b4", 30); c.save("rm_glass")
    c = Canvas(9, 14, None, 5)        # 물병
    c.turned(3.6, 3, [(0, 2.6), (2, 2.8), (11, 3.2)], "b", 2.6, 14, 1.8); c.turned(3.6, .6, [(0, 1.4), (.5, 2.5), (2.4, 2.8)], "s", 4.4); c.rect(1, 5.2, 5.4, T, "b5", 50); [c.rect(1.4 + c.d.uniform(0, 3.6), c.d.uniform(5.4, 8), .9, .8, "b5", 24) for _ in range(6)]; [c.rect(.8 + c.d.uniform(0, 5), c.d.uniform(4, 13), T, T, "b5", 30) for _ in range(14)]
    c.rect(6.3, 4.4, 2, .8, "s5"); c.rect(7.6, 4.4, .8, 6, "s5"); c.rect(7.6, 4.4, T, 6, "s6"); c.rect(6.4, 9.8, 2, .8, "s4"); c.save("rm_pitcher")
    c = Canvas(12, 26, None, 6); bottle(c, .6, 26, "w", "s6", 20, 6.4); c.text("酒", 3.7, 18.4, 3.8, "r2", 10); c.turned(9.8, 17, [(0, 1.9), (9, 1.6)], "o", 3., 30, 2); c.turned(9.8, 15.8, [(0, 1.5), (.6, 1.9), (2.6, 1.9)], "s", 5.2, 30); [c.rect(8.4 + c.d.uniform(0, 2.6), c.d.uniform(18.6, 25), T, T, "o5", 60) for _ in range(12)]; c.save("rm_beer")
    # 법랑 등갓
    c = Canvas(16, 12, None, 7); c.rect(7.7, 0, .6, 3, "k2"); c.turned(8, 1.6, [(0, 1), (1.6, 1.3)], "o", 1.8); c.turned(8, 3.2, [(0, 1.8), (.9, 3), (2, 4.6), (3.4, 6.2), (5, 7.3), (5.6, 7.8)], "g", 2.0, 14, 2.2); c.rect(.2, 8.6, 15.6, T * 2, "s6", 120); c.turned(8, 9.3, [(0, 3), (.8, 3), (1.6, 2.4), (2.4, 1.2)], "o", 5, 255); c.save("rm_lamp")
    c = Canvas(9, 5, None, 8); [(c.rect(x, 1.6, 3.6, 2.8, k), c.rect(x, 1.6, 3.6, T, "w5"), c.rect(x + .6, 1.6, 2.4, 1.2, "k0"), c.rect(x, 4.2, 3.6, .8, "k1")) for x, k in ((0, "w2"), (4.4, "w3"))]; c.save("rm_shoes")
    # 식권 기계
    c = Canvas(20, 52, "s5", 8); c.edge(0, 0, 20, 52, "s6", "s3"); c.rect(1, 1.4, 18, 6, "r2", 36); c.text("食券", 10, 4.2, 5, "s6", 60, bold=1)
    for j in range(5):
        for i in range(4):
            x, y = 1.8 + i * 4.2, 9.4 + j * 4.2; k = c.d.choice(["o3", "o4", "r3", "w6", "g3", "b3"]); c.rect(x, y, 3.6, 3.4, "k2"); c.rect(x + T, y + T, 3, 2, k, 36); c.rect(x + 1, y + 2.6, 1.6, T, "r4" if c.d.random() < .3 else "g5", 60)
    c.rect(2, 32, 8, 3, "k1"); c.rect(2.6, 33, 6, .6, "g4", 54); c.rect(13, 32, 3.4, 5, "s3"); c.rect(14.4, 33, .7, 2.6, "k0"); c.rect(3, 40, 14, 6, "k1"); c.edge(3, 40, 14, 6, "s3", "s6", T); c.fade(0, 40, 20, 12, -1, 0, .7); c.save("rm_ticket")
    c = Canvas(20, 52, "s4", 9); c.edge(0, 0, 20, 52, "s5", "s2"); c.fade(0, 40, 20, 12, -1, 0, .8); c.edge(2, 3, 16, 44, "s3", "s6", T); c.rect(5, 38, 10, 5, "k2"); [c.rect(5, 38 + i, 10, T, "s3") for i in range(5)]; c.save("rm_ticket_side", .5)
    # 유리문 냉장고
    c = Canvas(22, 54, "k3", 10); c.edge(0, 0, 22, 54, "s4", "k0"); c.rect(1.4, 1.4, 19.2, 5, "b1", 20); c.text("冷えてます", 11, 3.8, 3.4, "s5", 40); c.rect(1.6, 8, 18.8, 42, "b2", 40); c.fade(1.6, 8, 18.8, 42, 1, .7, .1)
    for y in (20, 33, 47):
        x = 2.6
        while x < 17: bottle(c, x, y, c.d.choice("gwob"), c.d.choice(["s6", "o4", "r4"]), 10.4, 3, 34); x += 3.5
        c.rect(1.6, y, 18.8, .7, "s6", 120)
    c.line(5, 46, 12, 12, "b5", 130, T); c.line(6.4, 46, 13.4, 12, "b5", 130, T); c.rect(18.4, 24, 1, 9, "s6"); c.save("rm_fridge")
    # 텔레비전: 야구 중계 여덟 장면
    for n in range(8):
        c = Canvas(22, 17, "k2", 11); c.edge(0, 0, 22, 17, "k3", "k0"); c.rect(1.4, 1.4, 19.2, 12.4, "g3", 98); c.rect(1.4, 1.4, 19.2, 3.4, "b1", 84)
        for _ in range(60): c.rect(1.4 + c.d.random() * 19, 1.4 + c.d.random() * 3, T, T, c.d.choice(["r4", "s6", "o4", "b4"]), 84)
        c.rect(1.4, 9, 19.2, 4.8, "w5", 88); c.rect(1.4, 9, 19.2, T, "s6", 92)
        a = min(n, 3); c.rect(4.6, 6 - .3 * a, 1.6, 2.6, "s6", 107); c.rect(4.8, 5 - .3 * a, 1, 1, "w4", 107); c.rect(4.6, 8.4, .6, 2, "s6", 107); c.rect(5.6 + .3 * a, 8.4, .6, 2, "s6", 107); c.rect(6 + .5 * a, 6 - .3 * a, 1, T, "w5", 107)
        c.rect(15.6, 6.6, 1.6, 2.8, "r3", 107); c.rect(15.8, 5.6, 1, 1, "b1", 107); c.rect(15.6, 9.2, .6, 1.8, "s6", 107); c.rect(16.6, 9.2, .6, 1.8, "s6", 107)
        if n < 5: c.line(14.6, 6.4, 14, 3.6, "o4", 107, T)
        else: c.line(15, 7.4, 12.6, 7.8, "o4", 107, T)
        if 2 < n < 6: c.rect(5 + (n - 2) * 2.9, 6.2 + (n - 2) * .2, .7, .7, "s6", 107)
        if n >= 6: c.rect(13 - (n - 5) * 3, 6 - (n - 5) * 1.6, .7, .7, "s6", 107)
        c.rect(1.8, 1.8, 7, 1.7, "k1", 84); c.text("3-2", 5.4, 2.6, 2, "s6", 107); c.rect(3, 14.4, 2, .7, "r3", 84); c.rect(9, 16, 4, 1, "k1"); c.save(f"rm_tv{n}")
    # 손님 자리 뒤 휴지통 우산통, 화분, 신문
    c = Canvas(14, 24, None, 12); c.rect(1, 10, 12, 14, "b1"); c.rect(1, 10, 12, .7, "b3"); c.rect(1, 10, T, 14, "b3"); c.rect(12, 10, 1, 14, "b0")
    for i, k in enumerate(("r3", "k2", "b3", "o3")): x = 2.4 + i * 2.6; c.rect(x, 1 + i % 2, 1.8, 10, k); c.rect(x, 1 + i % 2, T, 10, k[0] + str(int(k[1]) + 1)); c.rect(x + .6, -1 + i % 2, .7, 3, "w3")
    c.save("rm_umbrellas")


def worn():
    """가까이 가야 보이는 것들: 쓰던 흔적과 저 혼자 움직이는 작은 물건"""
    c = Canvas(18, 60, None, 200)       # 밖에서 묻혀 들어온 젖은 발자국. 들어갈수록 옅다.
    for i in range(6):
        x, y = (11 if i % 2 else 3), 52 - i * 9.6; dry = i / 6
        for a, b, w, h in ((0, 0, 3.4, 5), (.5, -.8, 2.4, .8), (.5, 6, 2.6, 2.4)):
            for q in range(int(w * 3)):
                for r in range(int(h * 3)):
                    if c.d.random() > dry * .95: c.rect(x + a + q * T, y + b + r * T, T, T, "k2" if (q + r) % 3 else "k1")
    c.save("rm_steps", 0)
    c = Canvas(7, 3, None, 201); c.turned(3.5, .6, [(0, 3.2), (1.4, 3), (2.4, 2.4)], "s", 3.4); c.rect(.8, .5, 5.4, .7, "k2"); c.rect(1.6, .2, 1.8, .6, "w6"); c.rect(1.4, .2, T, .6, "o4", 180); c.rect(4.2, 0, 1, .8, "w5"); c.save("rm_ash")
    c = Canvas(12, 22, "w2", 202)       # 태엽 벽시계. 다섯 시 십 분에 가까운 저녁
    plank(c, 0, 0, 12, 22, "w", 2, 4); c.edge(0, 0, 12, 22, "w5", "k1"); c.ring(6, 6, 4.6, "w4", "w6", None, .8); [c.rect(6 + 3.5 * math.sin(a * math.pi / 6) - T / 2, 6 - 3.5 * math.cos(a * math.pi / 6) - T / 2, T, T, "k1") for a in range(12)]
    c.line(6, 6, 7.4, 7.9, "k1", None, T * 2); c.line(6, 6, 8.8, 5.2, "k1", None, T); c.rect(2.4, 12.4, 7.2, 8, "k1"); c.edge(2.4, 12.4, 7.2, 8, "w1", "w4", T); c.save("rm_clock", .6)
    c = Canvas(3, 6.4, None, 203); c.rect(1.3, 0, T, 4.6, "o4"); c.ring(1.5, 5, 1.1, "o4", "o3", None, .5); c.save("rm_pend", 0)
    c = Canvas(14, 14, None, 204)       # 환풍기 날개
    for k in range(4):
        a = k * math.pi / 2
        for r in range(5, 19):
            for q in range(-6, 7):
                u = a + q * .055 + r * .02; c.rect(7 + r * T * math.cos(u), 7 + r * T * math.sin(u), T, T, "s2" if q < 2 else "s3")
    c.ring(7, 7, 1.2, "s4", "s2"); c.save("rm_blade", .5)
    c = Canvas(18, 18, "s2", 205); c.edge(0, 0, 18, 18, "s4", "k1"); c.ring(9, 9, 7.4, "s3", "k0", None, .7); c.drips(2, 14, 14, 9, 4); c.save("rm_vent")
    c = Canvas(18, 18, None, 206); c.rect(0, 8.7, 18, T, "s4"); c.rect(8.8, 0, T, 18, "s4"); [c.ring(9, 9, r, "s4", None, None, T) for r in (3, 5.2, 7.2)]; c.save("rm_grill", 0)
    c = Canvas(14, 4, None, 207); c.turned(7, 1.2, [(0, 3.6), (1, 5.8), (2.4, 6.9)], "s", 3.6, None, 2.); c.rect(6, 0, 2, 1.3, "k2"); c.save("rm_lid")
    c = Canvas(5, 5, None, 208); c.turned(2.5, .4, [(0, 1), (1.4, 2.2), (3.4, 2.2), (4.2, 1.7)], "b", 3.6, 30, 2.); c.rect(1, 2.6, 1.4, T, "r3", 30); c.rect(2.6, 3, 1.4, T, "r3", 30); c.rect(2.3, 0, T, .6, "k1"); c.save("rm_furin", 0)
    c = Canvas(3, 11, None, 209); c.rect(1.3, 0, T, 3.4, "k1"); c.rect(.4, 3.4, 2.2, 7.4, "w5"); c.rect(.4, 3.4, T, 7.4, "w6"); c.rect(1.3, 5, T, 3.6, "b2"); c.rect(1.7, 5.6, T, 2.2, "b2"); c.save("rm_strip", 0)
    for n, w in enumerate((1.6, .7)): c = Canvas(4, 2, None, 210 + n); c.rect(2 - w, .3, w * 2, .8, "w5"); c.rect(1.8, .2, .5, 1.3, "w2"); c.save(f"rm_moth{n}", 0)
    c = Canvas(1, 2, None, 212); c.rect(T, 0, T, 1.4, "s5", 60); c.rect(T, 1, T, T, "s6", 110); c.save("rm_drop", 0)
    for n in range(3):
        c = Canvas(8, 3, None, 213 + n); r = 1 + n * 1.2
        for s_ in (-1, 1): c.rect(4 + s_ * r, 2.6 - (1.4, 1.6, .5)[n], T, T, "s6", 70); c.rect(4 + s_ * r * .5, 2.6 - (1.8, 2.2, .9)[n], T, T, "s5", 50)
        c.rect(4 - r, 2.7, r * 2, T, "s4", 30); c.save(f"rm_splash{n}", 0)


def lines():
    """대사 띠. 음성은 나중에 일본어로 넣고 글자는 한국어다. 빨강에 글자, 초록에 놋쇠 실선, 파랑에 바탕을 나눠 담는다."""
    import json
    from PIL import Image, ImageDraw, ImageFont
    from brush import ART, FONTS
    ft = ImageFont.truetype(str(FONTS / "GowunBatang-Regular.ttf"), 30); found = {}
    for name, words in (("welcome", "어서 오세요."), ("order", "쇼유 하나요."), ("aye", "네, 쇼유 하나.")):
        tw = round(ft.getlength(words) + 3 * len(words)); w, h = tw + 44, 76; im = np.zeros((h, w, 3), np.uint8); im[:58, :, 2] = 255
        ink = Image.new("L", (w, h), 0); d = ImageDraw.Draw(ink); x = 22.
        for ch in words: d.text((x, 9), ch, font=ft, fill=255, stroke_width=0); x += ft.getlength(ch) + 3
        im[..., 0] = np.round(np.array(ink) / 255 * 4) / 4 * 255      # 네 단으로 끊어 점의 맛을 남긴다
        im[58:61, :, 1] = 230; im[60:74, 20:22, 1] = 200; im[72:76, 18:24, 1] = 255
        Image.fromarray(im).save(ART / f"say_{name}.png"); found[name] = [20 / w, (w - 20) / w, len(words)]
    (ART / "say.json").write_text(json.dumps(found))


def all_ramen():
    lines()
    front(); flank(); outside(); door(); over(); cloth(); back(); sides(); surfaces(); things(); worn()
