"""라멘집: 앞면, 미닫이문, 안쪽 방과 집기. 눈금은 1/32 m, 점은 그 셋으로 쪼갠 1/96 m."""
import math
import numpy as np
from brush import Canvas, STEP, CLEAR, mottle
from parts import *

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


def front():
    """앞면. 문간은 비워 뒤의 방이 그대로 보인다."""
    import shops
    c = Canvas(160, H, "w4", 21); mortar(c, 0, 0, 160, H, "w", 4)
    window(c, 26, 26, 100, 46, 4, "o", "s5", "blind"); c.fade(0, 0, 160, 20, -1, 1.2, 0)
    c.rect(26, 30, 8, 8, "r3"); c.rect(28, 32, 4, 4, "s6")
    for x in (10, 142):     # 홈통과 전선관
        c.rect(x, 0, 4, 136, "s3"); c.rect(x, 0, T * 2, 136, "s5"); c.rect(x + 3, 0, 1, 136, "s1")
        for j in range(12, 136, 30): c.rect(x - 1, j, 6, 1.4, "s2"); c.rect(x - 1, j, 6, T, "s5"); c.drips(x - 1, j + 1.4, 6, 3, 12)
    c.rect(0, 134, 160, 90, "w1"); plank(c, 0, 137, 160, 87, "w", 2, 7)
    c.rect(0, 134, 160, 4, "w3"); c.rect(0, 134, 160, T * 2, "w5"); c.rect(0, 137.3, 160, 1, "k1"); c.fade(0, 138, 160, 14, -1, .9, 0)
    x, y, w, h = OPEN
    # 양옆 기둥과 가로대
    for a in (x - 5, x + w):
        c.rect(a, 138, 5, 86, "w3"); [c.shift(a + c.d.uniform(0, 4.6), c.d.uniform(138, 216), T, c.d.uniform(3, 9), c.d.choice([-1, 1, -1])) for _ in range(46)]
        c.rect(a, 138, T * 2, 86, "w5"); c.rect(a + 4.3, 138, T * 2, 86, "w1"); c.fade(a, 206, 5, 18, -1, 0, 1); c.rect(a - .7, 218, 6.4, 6, "s3"); c.rect(a - .7, 218, 6.4, T, "s5")
    # 왼쪽 세로 판, 오른쪽 차림표
    c.rect(1, 146, 7, 64, "r1"); c.edge(1, 146, 7, 64, "r2", "k1"); c.text("らーめん", 4.5, 178, 6.4, "o4", 90, down=True)
    c.rect(152, 146, 7, 44, "w5"); c.edge(152, 146, 7, 44, "w6", "w3")
    for i, t in enumerate(("醤油", "味噌", "餃子", "塩")): c.text(t, 155.5, 152 + i * 11, 3.2, "r2", 20); c.text("八百円", 155.5, 156 + i * 11, 2, "k2", 20)
    foot(c, 160); c.rect(x, y, w, h, None)
    # 문 위 가로대와 그 위 유리창(살이 가는 창)
    c.rect(x, y + 15, w, 3, "w3"); c.rect(x, y + 15, w, T * 2, "w5"); c.rect(x, y + 17.3, w, T * 2, "w1"); c.rect(x, y, w, 1.6, "w3"); c.rect(x, y, w, T, "w5")
    for i in range(0, 133, 11): c.rect(x + i - (.6 if i else 0), y, 1.2, 15, "w3"); c.rect(x + i - (.6 if i else 0), y, T, 15, "w5")
    c.rect(x, y + 7, w, 1, "w3"); c.rect(x, y + 7, w, T, "w5")
    c.rect(x, y + h - 1.2, w, 1.2, "s3"); c.rect(x, y + h - 1.2, w, T, "s5")     # 문턱의 쇠 홈
    c.save("rm_front")


def door():
    """미닫이 한 짝(33×64). 유리 자리는 비우고, 유리는 따로 끼운다."""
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
        c.save(f"rm_door_in{n}")
        if n == 1: c.rect(6, 38.4, 14, 5, "s6", 30); c.text("営業中", 13, 40.9, 3.6, "r2", 30)
        c.save(f"rm_door{n}")


def over():
    """다른 가게들의 문 위 창살"""
    c = Canvas(44, 24, None, 33); c.rect(0, 0, 44, 1.6, "w3"); c.rect(0, 0, 44, T, "w5"); c.rect(0, 21, 44, 3, "w3"); c.rect(0, 21, 44, T * 2, "w5"); c.rect(0, 23.3, 44, T * 2, "w1")
    for i in range(0, 44, 11): c.rect(i, 0, 1.2, 22, "w3"); c.rect(i, 0, T, 22, "w5")
    c.rect(0, 10, 44, 1, "w3"); c.rect(0, 10, 44, T, "w5"); c.save("rm_over")


def cloth():
    c = Canvas(76, 18, "b1", 5)
    for i in range(0, 76, 1): c.shift(i + c.d.choice([0, T]), 0, T, 18, c.d.choice([-1, 1, 0, 0]))
    c.fade(0, 0, 76, 5, -1, 1, 0); c.rect(0, 0, 76, 1.2, "w4"); c.rect(0, 0, 76, T, "w6")
    for i in range(4):
        cx = 9.5 + i * 19; c.ring(cx - .5, 9.4, 6.6, "s6", None, 40, .6); c.text("満天丸♨"[i] if i < 3 else "麺", cx, 9.6, 8.6, "s6", 40, "min", bold=1)
    c.rect(0, 16.6, 76, T, "b3"); c.fade(0, 12, 76, 6, 1, 0, .5)
    for i in (1, 2, 3): c.rect(i * 19 - T, 1.6, T * 2, 17, None)
    for i in range(0, 76, 2): c.rect(i + c.d.random(), 17.6, T, T * 2, None)
    c.save("rm_noren")


def back():
    """부엌 뒷벽: 흰 타일, 후드, 선반, 걸어 둔 국자"""
    c = Canvas(150, 88, "s4", 61)
    tw = 4.
    for j in range(22):
        for i in range(39):
            x = i * tw - (j % 2) * 2; v = c.d.random(); k = "w6" if v < .93 else "s5"
            c.rect(x, j * tw, tw - T, tw - T, k); c.rect(x, j * tw, tw - T, T, "s6"); c.rect(x + tw - T * 2, j * tw, T, tw - T, "w5")
    c.fade(0, 0, 150, 30, -1, .9, .1); c.fade(0, 60, 150, 28, -1, 0, .8); c.drips(0, 24, 150, 9, 22); c.specks(0, 20, 150, 60, 40, -1)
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
    c.rect(0, 66, 150, 22, "s3"); c.rect(0, 66, 150, .7, "s6"); [c.rect(i, 68, 24, 18, "s4") or c.edge(i, 68, 24, 18, "s5", "s1", T) or c.rect(i + 9, 70, 6, 1, "s1") for i in range(2, 146, 25)]
    c.g[:] = np.maximum(c.g, 10); c.save("rm_back")


def sides():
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
        c.save(f"rm_{'left' if side == 'l' else 'right'}")


def surfaces():
    c = Canvas(96, 96, "w4", 41)      # 바닥 타일: 붉은 벽돌빛과 크림이 엇갈린다
    for j in range(12):
        for i in range(12):
            k = ("w3", "w3", "r1")[c.d.randrange(3)] if (i + j) % 2 else ("w5", "w5", "w4")[c.d.randrange(3)]
            c.rect(i * 8, j * 8, 8 - T, 8 - T, k); c.shift(i * 8, j * 8, 8 - T, T, 1); c.shift(i * 8, j * 8, T, 8 - T, 1); c.rect(i * 8, j * 8 + 8 - T, 8, T, "k1"); c.rect(i * 8 + 8 - T, j * 8, T, 8, "k1"); c.shift(i * 8, j * 8 + 7.3, 7.6, T, -1)
    c.specks(0, 0, 96, 96, 260, -1); c.specks(0, 0, 96, 96, 80, 1, 2); c.save("rm_floor")
    c = Canvas(96, 96, "w2", 42); plank(c, 0, 0, 96, 96, "w", 2, 8); c.fade(0, 0, 96, 96, -1, .4, .4); c.save("rm_ceil")
    c = Canvas(32, 8, "w3", 43); plank(c, 0, 0, 32, 8, "w", 3, 8, False); c.save("rm_beam")
    # 카운터 앞판: 붉은 칠에 세로 살, 발걸이
    c = Canvas(122, 32, "r1", 44)
    for i in range(0, 122, 3): c.rect(i, 3, 2, 25, "r2"); c.rect(i, 3, T, 25, "r3"); c.rect(i + 2, 3, 1, 25, "k1"); c.shift(i + c.d.random(), c.d.uniform(4, 22), T, c.d.uniform(2, 6), 1)
    c.rect(0, 0, 122, 3, "w4"); c.rect(0, 0, 122, T * 2, "w6"); c.rect(0, 2.6, 122, .7, "k1"); c.rect(0, 28, 122, 4, "k2"); c.fade(0, 16, 122, 12, -1, 0, 1); c.specks(0, 14, 122, 14, 60, -1); c.save("rm_counter")
    c = Canvas(122, 20, "w4", 45); plank(c, 0, 0, 122, 20, "w", 4, 7, False); c.rect(0, 0, 122, T, "w6"); [c.ring(c.d.uniform(4, 118), c.d.uniform(4, 16), 2.2, "w3", thick=.4) for _ in range(12)]; c.save("rm_countertop")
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
    c = Canvas(12, 26, None, 6); bottle(c, .6, 26, "w", "s6", 20, 6.4); c.text("港", 3.7, 18.6, 3, "r2", 10, "min"); c.turned(9.8, 17, [(0, 1.9), (9, 1.6)], "o", 3., 30, 2); c.turned(9.8, 15.8, [(0, 1.5), (.6, 1.9), (2.6, 1.9)], "s", 5.2, 30); [c.rect(8.4 + c.d.uniform(0, 2.6), c.d.uniform(18.6, 25), T, T, "o5", 60) for _ in range(12)]; c.save("rm_beer")
    # 법랑 등갓
    c = Canvas(16, 12, None, 7); c.rect(7.7, 0, .6, 3, "k2"); c.turned(8, 1.6, [(0, 1), (1.6, 1.3)], "o", 1.8); c.turned(8, 3.2, [(0, 1.8), (.9, 3), (2, 4.6), (3.4, 6.2), (5, 7.3), (5.6, 7.8)], "g", 2.0, 14, 2.2); c.rect(.2, 8.6, 15.6, T * 2, "s6", 120); c.turned(8, 9.3, [(0, 3), (.8, 3), (1.6, 2.4), (2.4, 1.2)], "o", 5, 255); c.save("rm_lamp")
    c = Canvas(56, 17, None, 8)       # 어서 오라는 말
    c.rect(1, 0, 54, 13, "k1", 255); c.rect(0, 1, 56, 11, "k1", 255); c.rect(1, 1, 54, 11, "s5", 255); c.rect(2, .7, 52, T, "s5", 255)
    for j in range(5): c.rect(24 + j * .8, 12 + j, 6 - j, 1, "k1", 255); c.rect(24.7 + j * .8, 11.7 + j, 4.6 - j, 1, "s5", 255)
    c.text("いらっしゃい！", 28, 6.6, 7.4, "k1", 60, bold=1); c.save("rm_say", 0)
    # 식권 기계
    c = Canvas(20, 52, "s5", 8); c.edge(0, 0, 20, 52, "s6", "s3"); c.rect(1, 1.4, 18, 6, "r2", 120); c.text("食券", 10, 4.2, 5, "s6", 200, bold=1)
    for j in range(5):
        for i in range(4):
            x, y = 1.8 + i * 4.2, 9.4 + j * 4.2; k = c.d.choice(["o3", "o4", "r3", "w6", "g3", "b3"]); c.rect(x, y, 3.6, 3.4, "k2"); c.rect(x + T, y + T, 3, 2, k, 120); c.rect(x + 1, y + 2.6, 1.6, T, "r4" if c.d.random() < .3 else "g5", 200)
    c.rect(2, 32, 8, 3, "k1"); c.rect(2.6, 33, 6, .6, "g4", 180); c.rect(13, 32, 3.4, 5, "s3"); c.rect(14.4, 33, .7, 2.6, "k0"); c.rect(3, 40, 14, 6, "k1"); c.edge(3, 40, 14, 6, "s3", "s6", T); c.fade(0, 40, 20, 12, -1, 0, .7); c.save("rm_ticket")
    c = Canvas(20, 52, "s4", 9); c.edge(0, 0, 20, 52, "s5", "s2"); c.fade(0, 40, 20, 12, -1, 0, .8); c.edge(2, 3, 16, 44, "s3", "s6", T); c.rect(5, 38, 10, 5, "k2"); [c.rect(5, 38 + i, 10, T, "s3") for i in range(5)]; c.save("rm_ticket_side", .5)
    # 유리문 냉장고
    c = Canvas(22, 54, "k3", 10); c.edge(0, 0, 22, 54, "s4", "k0"); c.rect(1.4, 1.4, 19.2, 5, "b2", 150); c.text("冷えてます", 11, 3.8, 3.4, "s6", 220); c.rect(1.6, 8, 18.8, 42, "b3", 90); c.fade(1.6, 8, 18.8, 42, 1, .7, .1)
    for y in (20, 33, 47):
        x = 2.6
        while x < 17: bottle(c, x, y, c.d.choice("gwob"), c.d.choice(["s6", "o4", "r4"]), 10.4, 3, 110); x += 3.5
        c.rect(1.6, y, 18.8, .7, "s6", 120)
    c.line(5, 46, 12, 12, "b5", 130, T); c.line(6.4, 46, 13.4, 12, "b5", 130, T); c.rect(18.4, 24, 1, 9, "s6"); c.save("rm_fridge")
    # 텔레비전: 야구 중계 여덟 장면
    for n in range(8):
        c = Canvas(22, 17, "k2", 11); c.edge(0, 0, 22, 17, "k3", "k0"); c.rect(1.4, 1.4, 19.2, 12.4, "g3", 235); c.rect(1.4, 1.4, 19.2, 3.4, "b1", 200)
        for _ in range(60): c.rect(1.4 + c.d.random() * 19, 1.4 + c.d.random() * 3, T, T, c.d.choice(["r4", "s6", "o4", "b4"]), 200)
        c.rect(1.4, 9, 19.2, 4.8, "w5", 210); c.rect(1.4, 9, 19.2, T, "s6", 220)
        a = min(n, 3); c.rect(4.6, 6 - .3 * a, 1.6, 2.6, "s6", 255); c.rect(4.8, 5 - .3 * a, 1, 1, "w4", 255); c.rect(4.6, 8.4, .6, 2, "s6", 255); c.rect(5.6 + .3 * a, 8.4, .6, 2, "s6", 255); c.rect(6 + .5 * a, 6 - .3 * a, 1, T, "w5", 255)
        c.rect(15.6, 6.6, 1.6, 2.8, "r3", 255); c.rect(15.8, 5.6, 1, 1, "b1", 255); c.rect(15.6, 9.2, .6, 1.8, "s6", 255); c.rect(16.6, 9.2, .6, 1.8, "s6", 255)
        if n < 5: c.line(14.6, 6.4, 14, 3.6, "o4", 255, T)
        else: c.line(15, 7.4, 12.6, 7.8, "o4", 255, T)
        if 2 < n < 6: c.rect(5 + (n - 2) * 2.9, 6.2 + (n - 2) * .2, .7, .7, "s6", 255)
        if n >= 6: c.rect(13 - (n - 5) * 3, 6 - (n - 5) * 1.6, .7, .7, "s6", 255)
        c.rect(1.8, 1.8, 7, 1.7, "k1", 200); c.text("3-2", 5.4, 2.6, 2, "s6", 255); c.rect(3, 14.4, 2, .7, "r3", 200); c.rect(9, 16, 4, 1, "k1"); c.save(f"rm_tv{n}")
    # 손님 자리 뒤 휴지통 우산통, 화분, 신문
    c = Canvas(14, 24, None, 12); c.rect(1, 10, 12, 14, "b1"); c.rect(1, 10, 12, .7, "b3"); c.rect(1, 10, T, 14, "b3"); c.rect(12, 10, 1, 14, "b0")
    for i, k in enumerate(("r3", "k2", "b3", "o3")): x = 2.4 + i * 2.6; c.rect(x, 1 + i % 2, 1.8, 10, k); c.rect(x, 1 + i % 2, T, 10, k[0] + str(int(k[1]) + 1)); c.rect(x + .6, -1 + i % 2, .7, 3, "w3")
    c.save("rm_umbrellas")


def all_ramen():
    front(); door(); over(); cloth(); back(); sides(); surfaces(); things()
