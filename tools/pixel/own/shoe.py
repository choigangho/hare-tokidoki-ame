"""수제화집 足音堂 의 그림. 손님 구두를 받아 고치는 집이다. 앞은 구리판을 두드려 붙인 옛 간판 건물이고, 위층 창 안이 작업실이다.
꾸밈은 일본 동네 신기료 가게의 정석(봉당과 낮은 접수대, 꼬리표를 단 수선 구두, 서랍 달린 계단, 들보에 매단 구두골, 낮은 걸상과 가죽끈)이고
색은 밤색 구리와 푸른 녹, 꿀빛 나무다. 구두와 구두골의 모양은 Shoe.gd 의 last_() 가 빚고 여기서는 가죽과 나무 결만 찍는다."""
import math

import numpy as np
from brush import CLEAR, STEP, Canvas, HUSH
from own.clock import keep, number, shape
from people import C, S_, V, keys
from ramen import T, plank
from uta import rub

for names, how in (("front", (.3, 1.3, .85)), ("copper", (.3, 1.3, .85)), ("wood", (.4, 1.0, .95)), ("beam", (.4, .95, .9)), ("boards", (.4, 1.05, .9)), ("earth", (.55, .85, .8)), ("wall", (.6, 1.0, .85)), ("ceil", (.45, .95, .9)), ("chest", (.3, 1., .95)), ("last", (.35, 1.05, .9))):
    HUSH["gt_" + names] = how

W, TOP = 160, 224
def up(h): return TOP - h * 32


def copper(c, x, y, w, h, cell=16, green=False):
    """두드려 붙인 구리판. 이음매가 볼록하고, 빗물이 흐른 자리에 푸른 녹이 앉았다"""
    d = c.d
    for j in range(int(h / cell) + 1):
        for i in range(-1, int(w / cell) + 2):
            a, b = x + i * cell + (j % 2) * cell / 2, y + j * cell; x0, x1, y1 = max(x, a), min(x + w, a + cell), min(y + h, b + cell)
            if x1 <= x0 or y1 <= b: continue
            c.rect(x0, b, x1 - x0, y1 - b, d.choice(["t2", "t2", "t3", "o2", "w3", "t2"] if green else ["w3", "w3", "o1", "w4", "o2", "w3", "t2"])); c.fade(x0, b, x1 - x0, (y1 - b) * .5, 1, .5, 0); c.rect(x0, b, x1 - x0, T, "w5"); c.rect(x0, y1 - T, x1 - x0, T, "k1"); c.rect(x0, b, T, y1 - b, "w4"); c.rect(x1 - T, b, T, y1 - b, "k1")
            if x1 - x0 > 5: [c.px(x0 + q, b + 1, "o3") for q in (1, x1 - x0 - 1.4)]
    for _ in range(int(w * h / 90)):      # 푸른 녹
        a, b, l = d.uniform(x, x + w - 1), d.uniform(y, y + h - 2), d.uniform(3, 14)
        for q in np.arange(0, l, T):
            if b + q < y + h and d.random() < .8 - q / l * .6: c.rect(a + d.uniform(-.5, .5), b + q, d.choice([T, T, T * 2, 1]), T, d.choice(["t4", "t3", "t3", "t2"]))
    for q in np.arange(y + cell, y + h, cell):
        for _ in range(int(w / 3)): c.rect(d.uniform(x, x + w - 2), q - d.uniform(0, 1), d.uniform(.6, 2.4), T, d.choice(["t3", "t2", "t4"]))


def outside():
    c = Canvas(W, TOP, "w3", 1701); copper(c, 0, 0, W, TOP, 16); copper(c, 0, up(6.75), W, up(5.6) - up(6.75), 16, True); copper(c, 0, up(3.46), W, 14, 16, True)
    c.rect(0, up(3.02), W, 8, "w2"); plank(c, 0, up(3.02), W, 8, "w", 2, 8, False)
    for y, h in ((up(6.75), 6), (up(5.72), 4), (up(3.42), 6)):      # 물끊기와 띠
        c.rect(0, y, W, h, "o1"); c.edge(0, y, W, h, "o3", "k0", T * 2); [c.rect(x, y + h * .5, 1.4, T * 2, "t3") for x in np.arange(0, W, 5.3)]; c.fade(0, y + h, W, 6, -1, .9, 0)
    for i in range(20):                                             # 띠 사이의 거북등 무늬
        x, y = i * 8 + 4, up(6.12); p = [(x + 3.8 * math.cos(a), y + 3.8 * math.sin(a)) for a in np.arange(0, math.tau, math.tau / 6)]; m = shape(c, p); c.a[m] = STEP["o2" if i % 3 else "t2"]; m2 = shape(c, [(x + (q - x) * .6, y + (r - y) * .6) for q, r in p]); c.a[m2] = STEP["w2"]
    x, y, w, h = 20, up(5.32), 120, 50                              # 작업실의 넓은 창
    c.rect(x - 3, y - 3, w + 6, h + 6, "w2"); c.edge(x - 3, y - 3, w + 6, h + 6, "w4", "k0", T * 2); c.rect(x, y, w, h, None); c.rect(x - 5, y + h + 3, w + 10, 2.4, "o2"); c.edge(x - 5, y + h + 3, w + 10, 2.4, "t3", "k0", T); c.fade(x - 3, y + h + 5.4, w + 6, 8, -1, .9, 0)
    c.rect(4, up(2.78), W - 8, TOP, None); c.save("gt_front")
    c = Canvas(64, 64, "w3", 1702); copper(c, 0, 0, 64, 64, 16); c.save("gt_copper")
    c = Canvas(62, 15, "s5", 1703); plank(c, 0, 0, 62, 15, "s", 5, 15, False); c.edge(0, 0, 62, 15, "w6", "k0", T * 2); [c.text(q, 12 + i * 19, 7.4, 11.5, "k0", None, "min", bold=1) for i, q in enumerate("足音堂")]; c.specks(0, 0, 62, 15, 26, -1); c.save("gt_name")
    c = Canvas(28, 8, "w2", 1704); plank(c, 0, 0, 28, 8, "w", 2, 8, False); c.edge(0, 0, 28, 8, "w4", "k0", T); c.text("手縫靴 修理", 14, 3.9, 4.6, "s6", None, "min"); c.save("gt_sub")
    c = Canvas(29, 78, "w3", 1705); plank(c, 0, 0, 29, 78, "w", 3, 5); c.edge(0, 0, 29, 78, "w5", "k0", T * 2); c.rect(3, 4, 23, 46, None); c.edge(2, 3, 25, 48, "k0", "w5", 1); c.rect(3, 4, 23, 46, None); [c.rect(3, 4 + q, 23, .9, "w3") for q in (14.6, 30)]; c.rect(14, 4, .9, 46, "w3"); c.rect(3, 54, 23, 19, "w3"); [c.rect(q, 54, T * 2, 19, "k1") for q in np.arange(3, 26.5, 3.3)]; c.rect(1, 40, 1, 7, "k1"); c.edge(1, 40, 1, 7, "k0", "o3", T); rub(c, 2, 44, 2.6, 7, 60, 1); c.save("gt_door")


def shell():
    c = Canvas(96, 64, "w4", 1710); plank(c, 0, 0, 96, 64, "w", 4, 11, False); [c.shift(c.d.uniform(0, 84), c.d.uniform(0, 63), c.d.uniform(4, 14), T, c.d.choice([1, -1])) for _ in range(50)]; c.save("gt_wood")
    c = Canvas(96, 48, "w2", 1711); plank(c, 0, 0, 96, 48, "w", 2, 12, False); c.save("gt_beam")
    c = Canvas(160, 128, "w4", 1712)                                                      # 작업실 마루. 징과 약칠과 칼자국이 남았다
    for j in range(16):
        x = -c.d.uniform(0, 40)
        while x < 160: l = c.d.uniform(44, 74); a, b = max(0, x), min(160, x + l); lo = 4 - (c.d.random() < .3); c.rect(a, j * 8, b - a, 8, f"w{lo}"); [c.shift(a + c.d.uniform(0, max(.1, b - a - 8)), j * 8 + c.d.uniform(.6, 7.4), c.d.uniform(3, 14), T, c.d.choice([1, -1, -1])) for _ in range(int((b - a) / 3))]; c.rect(a, j * 8, b - a, T, "w5"); c.rect(a, j * 8 + 8 - T, b - a, T, "k1"); c.rect(a, j * 8, T, 8, "k1"); x += l
    for _ in range(14): c.fade(c.d.uniform(0, 140), c.d.uniform(0, 116), c.d.uniform(6, 22), c.d.uniform(4, 12), -1, .7, .1)
    [c.px(c.d.uniform(0, 159), c.d.uniform(0, 127), c.d.choice(["o4", "s4", "k0", "o2"])) for _ in range(240)]; c.save("gt_boards")
    c = Canvas(96, 96, "w4", 1713)                                                        # 다진 흙바닥
    for _ in range(20): c.fade(c.d.uniform(-10, 80), c.d.uniform(0, 80), c.d.uniform(14, 44), c.d.uniform(10, 40), c.d.choice([1, -1]), .5, .1)
    [c.px(c.d.uniform(0, 95), c.d.uniform(0, 95), c.d.choice(["w3", "w5", "s3", "w3"])) for _ in range(1500)]; c.save("gt_earth")
    c = Canvas(96, 96, "s5", 1714); c.rect(0, 0, 96, 96, "w6")                            # 연기와 약에 그을린 회벽
    for _ in range(12): c.fade(c.d.uniform(-10, 80), c.d.uniform(0, 80), c.d.uniform(20, 44), c.d.uniform(16, 40), c.d.choice([-1, -1, 1]), .5, .1)
    [c.px(c.d.uniform(0, 95), c.d.uniform(0, 95), c.d.choice(["w5", "w5", "o4"])) for _ in range(900)]; c.drips(0, 0, 96, 14, 40); c.save("gt_wall")
    c = Canvas(96, 96, "w3", 1715); plank(c, 0, 0, 96, 96, "w", 3, 12); [c.rect(x, 0, T, 96, "k0") for x in range(0, 96, 12)]; c.save("gt_ceil")
    c = Canvas(24, 9, "w4", 1716); plank(c, 0, 0, 24, 9, "w", 4, 9, False); c.rect(0, 0, 24, .8, "w6"); rub(c, 12, 3, 7, 3, 120, 1); c.save("gt_tread")
    c = Canvas(96, 96, "w3", 1717); plank(c, 0, 0, 96, 96, "w", 3, 8, False)              # 서랍 달린 계단의 옆면. 쇠 장식과 고리. 디딤판 위는 비운다
    for i in range(12):
        h = 8 * (12 - i); x = i * 8
        if i % 2 == 0:
            n = max(1, int(h - 8) // 14)
            for j in range(n): hh = (h - 8) / n; y = 96 - h + 8 + j * hh; c.rect(x + .6, y + .5, 14.8, hh - 1, f"w{4 - (c.d.random() < .3)}"); c.edge(x + .6, y + .5, 14.8, hh - 1, "w6", "k0", T * 2); c.rect(x + 6.4, y + hh * .5 - 1, 3.2, 1.6, "k1"); c.ring(x + 8, y + hh * .5 + .6, 1.2, "k2", None, None, T); [c.rect(x + q, y + r, 1.6, 1.6, "k1") for q in (1, 13.4) for r in (1, hh - 2.6)]
    for i in range(12): h = 8 * (12 - i); c.rect(i * 8, 96 - h, 8, 1, "w5"); c.rect(i * 8, 0, 8, 96 - h, None) if i else None
    c.save("gt_chest")


COLORS = (("w", 2), ("k", 1), ("r", 1), ("o", 2), ("w", 4), ("b", 1))
def goods():
    for n, (k, lo) in enumerate(COLORS):                                                  # 구두 가죽: 위가 코, 아래가 뒤축
        c = Canvas(12, 14, f"{k}{lo}", 1720 + n); [c.shift(c.d.uniform(0, 11), c.d.uniform(0, 13), c.d.uniform(.6, 3), T, c.d.choice([1, -1])) for _ in range(26)]; c.fade(3, 0, 6, 3.4, 1, .9, .1); c.fade(3, 5, 6, 3, 1, .4, 0)
        if n != 4: c.rect(0, 3.9, 12, T, f"{k}{max(0, lo - 1)}"); [c.px(x, 4.4, f"{k}{lo + 2}") for x in np.arange(0, 12, T * 2)]
        c.rect(0, 9.4, 3.4, T, f"{k}{lo + 2}"); c.rect(8.6, 9.4, 3.4, T, f"{k}{lo + 2}"); c.rect(0, 13, 12, 1, f"{k}{max(0, lo - 1)}"); c.save(f"gt_hide{n}", .3)
    for n, (k, lo) in enumerate((("w", 6), ("w", 5), ("w", 4))):                          # 구두골: 너도밤나무 새것, 손때 묻은 것, 기름 먹은 것
        c = Canvas(12, 14, f"{k}{lo}", 1730 + n); [c.shift(x, c.d.uniform(0, 9), T, c.d.uniform(3, 8), c.d.choice([-1, 1, 0])) for x in np.arange(0, 12, T * 2)]; c.fade(3, 5, 6, 6, 1, .5, 0); c.fade(0, 0, 12, 3, -1, .5, 0)
        c.ring(6, 11.6, .7, "k1", "k1"); number(c, str(23 + n), 6, 8, "k2"); c.save(f"gt_last{n}")
    c = Canvas(12, 12, "k1", 1731); c.specks(0, 0, 12, 12, 12, 1); c.save("gt_sole", .3); c = Canvas(12, 4, "w5", 1732); [c.rect(x, 1.6, T * 2, T, "s6") for x in np.arange(0, 12, 1.2)]; c.save("gt_welt", .3)
    c = Canvas(12, 12, "k0", 1733); c.save("gt_dark", .1)
    for n, (k, lo) in enumerate((("w", 4), ("o", 2), ("k", 1), ("r", 1))): c = Canvas(32, 24, f"{k}{lo}", 1735 + n); [c.shift(c.d.uniform(0, 28), c.d.uniform(0, 23), c.d.uniform(1, 7), T, c.d.choice([-1, 1])) for _ in range(60)]; c.save(f"gt_roll{n}")
    for n, (a, b) in enumerate((("踵", "三日"), ("底", "木曜"), ("縫", "明日"), ("紐", "済"))): c = Canvas(3.6, 5.4, "w6", 1740 + n); c.rect(1.4, .3, .8, .8, "r2"); c.text(a, 1.8, 2.3, 2.4, "k1", None, "min"); c.rect(.5, 4, 2.6, T, "k2"); c.save(f"gt_tag{n}")      # 꼬리표
    c = Canvas(48, 26, "w3", 1745); plank(c, 0, 0, 48, 26, "w", 3, 13, False); d = c.d    # 벽에 건 연장
    c.rect(0, 5, 48, 1.4, "w1"); c.rect(0, 5, 48, T, "w5"); c.rect(0, 16, 48, 1.4, "w1"); c.rect(0, 16, 48, T, "w5")
    for i in range(8): x = 2 + i * 3; c.rect(x, 6.4, .5 + .3 * (i % 2), 5.4, "s4"); c.rect(x - .3, 2.4, 1.3, 4, ("w5", "o3", "r2")[i % 3])
    for i in range(3): x = 28 + i * 6.4; c.rect(x + 1.6, 3, 1, 9.6, "w5"); c.rect(x, 2, 4.4, 2, "k2"); c.rect(x, 2, 4.4, T, "s4")
    for i in range(6): x = 2.4 + i * 4; c.rect(x, 17.4, 2.8, 4 + i % 3, "s5"); c.rect(x, 17.4, T, 4 + i % 3, "s6"); c.rect(x + .7, 13.6, 1.4, 4, "w5")
    c.ring(31, 20.6, 3.2, "o4", None, None, 1.2); c.ring(39, 20.6, 3.2, "s6", None, None, 1.2); c.ring(39, 20.6, 1.4, "r2", None, None, .6); c.save("gt_tools", .7)
    c = Canvas(26, 34, None, 1746); d = c.d                                               # 팔 긴 재봉틀
    c.rect(2, 31, 22, 3, "k1"); c.rect(5, 14, 3, 18, "k2"); c.rect(18, 14, 3, 18, "k2"); c.line(6, 30, 19, 16, "k2", None, 1); c.ring(13, 23, 5, "k1", None, None, .9); c.rect(3, 12, 20, 2.4, "w3"); c.rect(3, 12, 20, T, "w5"); c.rect(17, 2, 4, 10, "k1"); c.rect(5, 2, 14, 3.4, "k1"); c.rect(5, 2, 14, T, "s3"); c.rect(5, 5, 2.4, 6, "k1"); c.rect(6, 11, T, 1.4, "s5"); c.ring(21.6, 6.4, 3, "k2", "o2"); c.text("足音", 12, 3.8, 2, "o4", None, "min"); c.rect(9, .4, 1.4, 1.8, "r2"); c.rect(13, .4, 1.4, 1.8, "s6"); c.save("gt_machine", .5)
    c = Canvas(18, 25, "w6", 1747); c.edge(0, 0, 18, 25, "w3", "w1", .8)                  # 발 모양을 뜬 종이
    for s, x in ((-1, 5.4), (1, 12.4)): p = [(x + s * (math.sin(a) * (2.5 - .7 * math.cos(a)) + .5 * math.cos(a)), 12 - math.cos(a) * 8) for a in np.arange(0, math.tau, .16)]; [c.line(*p[i], *p[(i + 1) % len(p)], "k2", None, T) for i in range(len(p))]; c.rect(x - 2.6, 8, 5.2, T, "r2"); c.rect(x - 2, 14, 4, T, "r2")
    c.text("廿五", 9, 22, 2.4, "b2", None, "min"); c.save("gt_print")
    c = Canvas(30, 20, "w5", 1748); c.rect(1.2, 1.2, 27.6, 17.6, "k2"); [c.text(q, 8 + (i // 3) * 13, 4.6 + i % 3 * 5, 3.2, "s6", None, "min") for i, q in enumerate(("踵直し", "底張替", "縫直し", "鋲打ち", "紐・墨", "型取り"))]; c.edge(0, 0, 30, 20, "w6", "w2", 1); c.save("gt_menu")
    c = Canvas(16, 16, "w5", 1749); [c.shift(x, 0, T, 16, -1) for x in np.arange(0, 16, 1.4)]; [c.shift(0, y, 16, T * 2, 1 if int(y / 1.4) % 2 else -1) for y in np.arange(0, 16, 1.4)]; c.save("gt_basket")
    for n, k in enumerate("rbg"): c = Canvas(24, 24, f"{k}{2}", 1750 + n); [c.shift(0, y * T, 24, T, (0, 1, 0, -1)[y % 4]) for y in range(72)]; rub(c, 12, 11, 8, 7, 140, 1); c.edge(0, 0, 24, 24, f"{k}3", "k0", T * 2); c.save(f"gt_pad{n}")
    c = Canvas(14, 9, None, 1753); c.turned(7, 0, [(0, .7), (1.2, 1), (1.6, 2), (5, 6.2), (6, 6.4)], "g", 3.8); c.ring(7, 6.6, 1.8, "o5", "o5", 235); c.save("gt_lamp", .3)
    c = Canvas(7, 5, "k1", 1754); c.ring(3.4, 2.4, 2.1, "s4", "o2"); c.text("墨", 3.4, 2.4, 2.2, "s6"); c.save("gt_tin")


# ---- 사람
def shoeat(p, way=1.):
    def go(f): f.stack(p + V(-.12 * way, -.01, 0), p + V(.12 * way, -.01, 0), [(0, .045, .034), (.3, .05, .036), (.55, .034, .04), (.85, .026, .042), (1, .012, .02)], "shoe_", .12, 3); f.stack(p + V(-.12 * way, .040, 0), p + V(.12 * way, .028, 0), [(0, .010, .036), (1, .008, .036)], "sole_", 0, 1, push=.02)
    return go
def stitchup(pull):
    def go(f, ends, face):
        c = V(0, .60, .24); shoeat(c)(f)
        for s, e in ((-1, ends[0][0]), (1, ends[1][0])): f.limb(e, c + V(s * .03, .05, .02), .0035, .0035, "thread", push=.04)
        f.limb(V(-.10, .30, .22), c + V(-.02, .055, .03), .010, .010, "strap", push=.03); f.limb(V(.10, .30, .22), c + V(.02, .055, .03), .010, .010, "strap", push=.03)
    return go
def stitch(t):
    """무릎에 구두를 엎어 끈으로 누르고, 실 두 가닥을 양쪽으로 힘껏 당겨 한 땀씩 꿰맨다. 가끔 이마를 훔치고 바늘땀을 들여다본다"""
    a = (t * 4) % 1; w = keys(a, (0, 0), (.30, 0), (.48, 1), (.62, 1), (.80, 0)); r = keys(t, (0, 0), (.76, 0), (.84, 1), (.92, 1), (.98, 0)); w *= 1 - r
    return dict(sit=1, hip=(0, .38, -.06), lean=.30 - .12 * w - .06 * r, nod=.42 - .10 * w - .10 * r, look=.05 * S_(t, 2), feet=((-.17, .075, .24), (.17, .075, .24)), hands=((-.07 - .30 * w, .68 + .16 * w, .27 + .02 * w), (.07 + .30 * w - .02 * r, .68 + .16 * w + .50 * r, .27 - .12 * r)), hold=[stitchup(w)], blink=.12 < t < .14 or .86 < t < .90, pole=(1., -.3, -.3))
def knife(f, ends, face): h = ends[1][0]; f.limb(h + V(0, .09, .0), h + V(0, -.01, .0), .011, .012, "strap", push=.03); f.stack(h + V(0, -.07, .01), h + V(0, -.01, .0), [(0, .022, .003), (1, .014, .003)], "steel", 0, 1, push=.03)
def cutting(t):
    """가죽을 눌러 잡고 칼을 몸 쪽으로 천천히 당긴다. 끝까지 오면 떼고 가죽을 돌려 놓는다"""
    a = (t * 3) % 1; q = keys(a, (0, 0), (.56, 1), (.66, 1), (.90, 0)); l = keys(a, (0, 0), (.60, 0), (.72, 1), (.88, 0))
    return dict(hip=(.0, .90, -.03 * q), lean=.34 - .06 * q, nod=.36, look=.06 * S_(t), feet=((-.10, .075, .04), (.12, .075, -.04)), hands=((-.17 + .03 * l, .93 + .02 * l, .40), (.05 + .02 * math.sin(q * 3), .985 + .06 * l, .52 - .26 * q)), hold=[knife], blink=.30 < t < .33 or .70 < t < .73, pole=(.9, -.5, -.3))
def tagged(f, ends, face): c = (ends[0][0] + ends[1][0]) / 2; shoeat(V(-.02, .92, .30))(f); f.limb(ends[1][0], V(.02, .955, .30), .003, .003, "thread", push=.04); f.stack(ends[1][0] + V(.01, -.05, .02), ends[1][0] + V(.01, .0, .02), [(0, .018, .003), (1, .018, .003)], "paper", 0, 1, push=.04)
def tie(t):
    """맡은 구두에 꼬리표를 매고, 매듭을 조인 뒤 안경 너머로 손님을 본다"""
    p = keys(t, (0, 0), (.12, 0), (.24, 1), (.34, 0), (.46, 1), (.56, 0)); g = keys(t, (0, 0), (.62, 0), (.70, 1), (.88, 1), (.96, 0)); return dict(sit=1, hip=(0, .54, -.04), lean=.20 - .10 * g, nod=.44 - .42 * g, look=.45 * g, feet=((-.12, .075, .26), (.12, .075, .24)), hands=((-.08 - .05 * p, .96 + .05 * p, .27), (.05 + .07 * p, .98 + .08 * p, .28)), hold=[tagged], mouth=1 if .74 < t < .80 else 0, blink=.20 < t < .23 or .82 < t < .85, pole=(.9, -.6, -.2))
def waitsock(t):
    """한쪽 구두를 맡기고 실내화를 걸친 발을 까딱이며 기다린다. 손목시계를 한 번 본다"""
    w = keys(t, (0, 0), (.50, 0), (.60, 1), (.76, 1), (.86, 0)); k = .05 * math.sin(t * math.tau * 6) * (1 - w); return dict(sit=1, hip=(0, .52, -.04), lean=.06 + .10 * w, nod=.10 + .30 * w, look=.35 * (1 - w) * S_(t), feet=((-.10, .075, .30), (.05, .30 + k, .44)), hands=((-.12 + .06 * w, .66 + .34 * w, .20 + .06 * w), (.10, .68 + .10 * w, .20)), blink=.30 < t < .33 or .90 < t < .93, pole=(.9, -.5, -.3))


GEAR = dict(shoe_="6a3424", sole_="c89a62", thread="efe6d0", strap="8a5a34", steel="c4c8c8", paper="e6d8b0")
CAST = {
    "cobbler": dict(colors=C("c98f6e", "b4aca2", "b8b0a0", "38363c", "2a2420", over="5a3c28", trim="8a6a44", **GEAR), top="shirt", low="pants", over="apron", hair="buzz", old=1, sleeve="roll", glasses="4a3a2a", beard=1, seed=111),
    "clicker": dict(colors=C("d9a07c", "2a2224", "7a8478", "3a3a44", "3a2a24", over="6a4a30", trim="9a7a50", **GEAR), top="tee", low="pants", over="apron", hair="mess", sleeve="roll", seed=112),
    "cobwife": dict(colors=C("d8a486", "8a827c", "7a5a56", "4a4448", "3a2c2a", over="d4c8b0", trim="b09a7a", **GEAR), top="knit", low="pants", over="apron", hair="bun", fem=True, old=1, tall=.92, glasses="6a4a3a", seed=113),
    "footsore": dict(colors=C("dba684", "33262a", "d8d2c4", "4a4a58", "7a4438", over="6a5a4c", scarf="8a4a34", **GEAR), top="shirt", low="pants", over="coat", hair="side", scarf=1, seed=114),
}
CLIPS = {"cobbler_stitch": ("cobbler", stitch, 64, 9, 16), "clicker_cut": ("clicker", cutting, 48, 8, 16), "cobwife_tie": ("cobwife", tie, 56, 7, 16), "footsore_wait": ("footsore", waitsock, 60, 7, 16)}


def draw(): outside(); shell(); goods()
