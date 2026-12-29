"""비탈길 모퉁이의 서예 교실(B2482)의 그림. 그을린 널벽에 붉은 갈색 기와를 얹은 좁고 긴 이층집이다.
꾸밈은 동네 서예 교실의 정석(긴 앉은뱅이책상, 검은 깔개, 줄에 널어 말리는 글씨, 붉은 먹의 동그라미)이고
색은 먹과 종이, 그리고 붉은 먹 한 점이다. 한 눈금이 1/32 m."""
import math
from functools import partial

import numpy as np

from brush import Canvas, HUSH, STEP, mottle
from parts import mortar
from people import C, S_, V, keys
from ramen import T, plank
from own.tea import KNEEL, THING
from own.white import stones

for names, how in (("board", (.5, 1.0, .95)), ("tile", (.5, .95, .55)), ("stone", (.55, 1.05, .9)), ("room koshi", (.45, 1.04, 1.0)), ("dark wood", (.42, .95, .9))):
    for n in names.split(): HUSH["bs_" + n] = how
WORDS = ["夕空", "友", "海", "坂道", "花", "月", "希望", "雲", "石", "秋風"]


def shell():
    c = Canvas(192, 96, "w1", 7201); d = c.d                                              # 불에 그을려 댄 널. 볕과 비에 바랜 자리가 드문드문하다
    for j in range(12):
        y = j * 8; x = -d.uniform(0, 40)
        while x < 192:
            w = d.uniform(46, 80); plank(c, max(x, 0), y, min(w, 192 - max(x, 0)), 8, "w", d.choice([1, 2, 2, 1, 2]), 8, False); c.rect(x + w, y, T, 8, "k0"); x += w
        c.rect(0, y, 192, T, "w3"); c.rect(0, y + 7.1, 192, .9, "k0")
    old = mottle(*c.a.shape, .02, .07, 7202); c.move((slice(None), slice(None)), 1, old > .60); c.move((slice(None), slice(None)), -1, old < .34)
    c.drips(0, 0, 192, 30, 40); c.save("bs_board")
    c = Canvas(96, 96, "r1", 7203)                                                        # 붉은 갈색 유약 기와
    for j in range(16):
        for i in range(12):
            x, y = i * 8, j * 6; c.rect(x, y, 8, 6, c.d.choice(["r1", "o1", "r1", "r2", "w3"])); c.rect(x, y, 2.6, 6, "o1"); c.rect(x + .7, y, T * 2, 6, "o2"); c.rect(x + 6.6, y, 1.4, 6, "w1"); c.rect(x, y + 5.1, 8, .9, "k1"); c.rect(x, y, 8, T, "w4")
    c.save("bs_tile"); c = Canvas(12, 12, None, 7204); c.ring(6, 6, 5.4, "w1", "w3", None, 1.1); c.ring(6, 6, 2.6, "o3", None, None, .8); c.save("bs_round")
    stones("bs_stone", 192, 96, 13, 7205, ["s2", "s3", "s3", "s1", "s2", "s4"])
    c = Canvas(96, 48, "w3", 7206); plank(c, 0, 0, 96, 48, "w", 3, 12, False); c.save("bs_wood"); c = Canvas(96, 48, "w1", 7207); plank(c, 0, 0, 96, 48, "w", 1, 12, False); c.save("bs_dark")
    # 이층의 나무 창. 아래 칸은 젖빛
    c = Canvas(64, 44, "w2", 7208); c.edge(0, 0, 64, 44, "w4", "k1", 1.2)
    for i in range(4):
        x = 2 + i * 15; c.rect(x, 2, 15, 40, "w3"); c.rect(x + 1.2, 3.2, 12.6, 17, "b1" if i in (0, 3) else "o3", None if i in (0, 3) else 120); c.rect(x + 1.2, 21.6, 12.6, 18.6, "o4", 120 if i in (1, 2) else 60); c.fade(x + 1.2, 21.6, 12.6, 9, -1, .8, 0)
        if i in (0, 3): c.line(x + 3, 20, x + 11, 4, "b3", None, .7)
        c.edge(x, 2, 15, 40, "w5", "w1", .8)
    c.save("bs_win")
    # 현관 미닫이. 유리 안쪽에 아이들 글씨를 붙였다
    for n in range(2):
        c = Canvas(29, 65, "w3", 7210 + n); plank(c, 0, 0, 29, 65, "w", 3, 7); c.rect(3, 4, 23, 41, "o4", 95); c.fade(3, 4, 23, 16, -1, .8, 0); [c.rect(3 + i * 7.67, 4, .9, 41, "w3") for i in (1, 2)]; c.rect(3, 23, 23, .9, "w3")
        c.rect(3, 48, 23, 13.6, "w2"); plank(c, 3, 48, 23, 13.6, "w", 2, 4.6); c.edge(3, 48, 23, 13.6, "w1", "w5", .6); c.edge(0, 0, 29, 65, "w5", "k1", .9); c.rect(24.4, 32, 1.6, 6, "k1")
        for x, y, q in (((5, 8, "月"), (15.6, 9, "友")) if n else ((9.6, 8, "海"),)): hanshi(c, x, y, q, .92, 40)
        c.save(f"bs_door{n}")
    c = Canvas(11, 66, "w4", 7213); plank(c, 0, 0, 11, 66, "w", 4, 11); [c.text(q, 5.5, 6.4 + i * 8.9, 8.2, "k0", None, "min", bold=1) for i, q in enumerate("夕坂書道教室")]; c.rect(4, 56, 3, 3.4, "r2"); c.edge(0, 0, 11, 66, "w5", "k1", T * 2); c.drips(0, 0, 11, 4, 20); c.save("bs_sign")
    c = Canvas(18, 24, "s6", 7214); c.rect(0, 0, 18, 24, "o6"); c.text("書道", 9, 4, 5, "k1", None, "min", bold=1); c.text("火 金", 9, 10, 3.2, "r3", None, "min"); c.text("午後四時より", 9, 14, 2.4, "k2", None, "min"); c.text("見学できます", 9, 18, 2.4, "k2", None, "min"); c.edge(0, 0, 18, 24, "s6", "s4", T); c.save("bs_bill")


def hanshi(c, x, y, words, big=1., glow=None, red=False, dry=0):
    """종이 한 장. 큰 글씨와 왼쪽의 작은 이름"""
    w, h = 7.8 * big, 10.7 * big; c.rect(x, y, w, h, "s6", glow); c.edge(x, y, w, h, "s6", "s5", T); n = len(words)
    for i, q in enumerate(words): c.text(q, x + w * .58, y + h * ((i + .5) / n * .86 + .07), (5.9 if n == 1 else 4.6) * big, "k0", None, "min", bold=1)
    [c.rect(x + .4 * big, y + (5.4 + i * 1.1) * big, .6 * big, .7 * big, "k2") for i in range(4)]
    if red: c.ring(x + w * .56, y + h * .5, 3.5 * big, "r3", None, None, T * 1.4); c.line(x + w * .56 + 2.2 * big, y + h * .5 + 2.6 * big, x + w * .95, y + h * .94, "r3", None, T * 1.4)


def paperwork():
    for i, q in enumerate(WORDS): c = Canvas(8, 11, None, 7220 + i, scale=6); hanshi(c, .1, .1, q, 1., 26, i % 3 == 1); c.save(f"bs_work{i}", .2)
    c = Canvas(192, 64, "w6", 7230); mortar(c, 0, 0, 192, 64, "w", 6); c.fade(0, 0, 192, 18, -1, .7, 0)      # 누르스름한 회벽
    for _ in range(500): c.rect(c.d.uniform(0, 190), c.d.uniform(0, 63), .7, T, c.d.choice(["w5", "s5", "s6", "w5"]))
    c.save("bs_room")
    c = Canvas(192, 22, "s5", 7231)                                                       # 벽 밑동에 덧바른 헌 연습 종이
    for i in range(25):
        x = i * 7.8; c.rect(x, 0, 7.8, 22, c.d.choice(["s5", "s6", "w6", "s5"]))
        for j in (0, 1):
            if c.d.random() < .62: c.text(c.d.choice("永木水心花山川日月石風空道大一十光"), x + 3.9, 5.6 + j * 10.7, 6.8, c.d.choice(["s3", "s4", "k3"]), None, "min", bold=1)
        c.rect(x, 0, T, 22, "s4")
    c.rect(0, 0, 192, .7, "w3"); c.fade(0, 12, 192, 10, -1, 0, .8); c.save("bs_koshi", .5)
    c = Canvas(20, 58, "g1", 7232); c.edge(0, 0, 20, 58, "g3", "g0", .8); c.rect(3, 8, 14, 40, "s6"); c.text("静", 10, 18, 12.4, "k0", None, "min", bold=2); c.text("心", 10, 33, 11.4, "k0", None, "min", bold=2); c.rect(4.4, 42, 2, 2.2, "r3"); c.rect(-1, 56, 22, 2, "w2"); c.save("bs_scroll", .4)
    c = Canvas(84, 14, "w3", 7233); plank(c, 0, 0, 84, 14, "w", 3, 7, False); [c.rect(c.d.uniform(0, 82), c.d.uniform(0, 13), c.d.uniform(.3, 1.6), c.d.uniform(.3, 1), "k1") for _ in range(26)]; c.edge(0, 0, 84, 14, "w5", "w1", T * 2); c.save("bs_desk", .6)
    for i, q in enumerate(("坂", "空", "道", "")):                                          # 책상 위 한 사람 자리: 검은 깔개, 종이, 벼루, 붓받침. 위가 앞쪽
        c = Canvas(26, 13, None, 7234 + i, scale=6); c.rect(1, .4, 11, 12.2, "k1"); c.edge(1, .4, 11, 12.2, "k3", "k0", T); c.rect(2.6, 1, 7.8, 10.7, "s6", 20); c.rect(2.4, 1.4, 8.2, .7, "s2")
        if q: c.text(q, 6.8, 6.4, 6.6, "k0", None, "min", bold=1)
        c.rect(14, 1.6, 5, 8, "k1"); c.edge(14, 1.6, 5, 8, "k3", "k0", T); c.rect(14.8, 4.4, 3.4, 4.4, "b0"); c.rect(14.8, 2.4, 3.4, 1.4, "k0"); c.rect(15.2, 2.7, 1.2, .4, "s4"); c.rect(20.6, 2, 1, 9, "w5"); c.rect(20.6, 9.4, 1, 2.4, "k0"); c.rect(22.6, 1.6, 3, 2.6, "b3"); c.rect(23.2, 2, 1.8, 1.4, "b1"); c.save(f"bs_place{i}", .3)
    c = Canvas(26, 13, None, 7239, scale=6); hanshi(c, 3, 1, "友", 1., 20, True); hanshi(c, 14.4, 1.4, "海", 1., 20); c.rect(23.4, 2, 2, 3, "r2"); c.rect(23.8, 2.4, 1.2, 2.2, "r3"); c.save("bs_marked", .3)
    c = Canvas(30, 26, None, 7240); c.rect(0, 0, 30, 1.6, "w4"); c.rect(0, 1.6, 30, .5, "w2"); [c.rect(x, 0, 1.4, 26, "w3") for x in (0, 28.6)]      # 붓걸이
    for i in range(8): x = 3.4 + i * 3.2; L = c.d.uniform(9, 14); c.rect(x + .3, 1.8, T, 2, "s4"); c.rect(x, 3.6, .9, L, c.d.choice(["w5", "o3", "w4", "k2"])); c.rect(x - .2, 3.6 + L, 1.3, 3.2, c.d.choice(["k0", "s5", "w5", "k0"])); c.rect(x + .1, 6.6 + L, .7, .9, "k0")
    c.save("bs_brushes")
    c = Canvas(40, 56, "w2", 7241); plank(c, 0, 0, 40, 56, "w", 2, 10); d = c.d             # 종이와 책을 넣는 선반
    for j in range(4):
        y = 2 + j * 13.5; c.rect(2, y, 36, 11.6, "k1"); x = 3.
        while x < 35:
            if j in (1, 3): r = d.uniform(1.4, 2.2); c.ring(x + r, y + 11.4 - r - d.choice([0, 0, r * 1.7]), r, "s6", "s4", None, .6); x += r * 2 + .1
            else: w = d.uniform(1.2, 2.6); h = d.uniform(7, 10); k = d.choice(["b2", "w4", "g2", "r1", "s5", "w5"]); c.rect(x, y + 11.6 - h, w, h, k); c.rect(x, y + 11.6 - h, T, h, k[0] + str(min(int(k[1]) + 1, 6))); c.rect(x + w * .3, y + 13 - h, w * .4, 3, "s6"); x += w + T
        c.rect(1, y + 11.6, 38, 1.4, "w4")
    c.edge(0, 0, 40, 56, "w4", "k1", .8); c.save("bs_shelf")
    for i, (a, b) in enumerate((("s6", "r3"), ("b2", "s6"), ("r2", "s6"), ("k2", "s4"), ("g2", "s6"))):      # 벗어 놓은 아이들 신발(위에서)
        c = Canvas(9, 9, None, 7242 + i)
        for x in (.6, 4.8): c.rect(x + .3, .4, 2.8, 8, a); c.rect(x, 1.4, 3.4, 4.8, a); c.rect(x + .7, 4.4, 2, 3, "k0"); c.rect(x + .3, 2, 2.8, .7, b); c.rect(x + .3, 3.2, 2.8, .4, b); c.rect(x + .3, .4, 2.8, .4, b)
        c.save(f"bs_kutsu{i}", .3)
    for i, k in enumerate("rk"):                                                          # 벽에 기대 둔 책가방
        c = Canvas(13, 14, None, 7250 + i); c.rect(.6, .8, 11.8, 12.6, k + "2"); c.rect(.6, .8, 11.8, 8.6, k + ("3" if k == "r" else "2")); c.fade(.6, .8, 11.8, 5, 1, .7, 0); c.edge(.6, .8, 11.8, 8.6, k + "3", k + "1", .6); c.rect(5.4, 8.4, 2.2, 1.8, "o4"); c.rect(4, 0, 5, .8, "k1"); c.rect(10.8, 5, .8, 4.6, "o5"); c.save(f"bs_bag{i}")
    c = Canvas(16, 16, None, 7252); c.ring(8, 8, 7.4, "w3", "s6", None, 1.2); [c.rect(8 + math.sin(a * math.tau / 12) * 5.4 - .3, 8 - math.cos(a * math.tau / 12) * 5.4 - .3, .7, .7, "k1") for a in range(12)]; c.line(8, 8, 11, 6, "k0", None, .8); c.line(8, 8, 8.4, 12.6, "k0", None, .5); c.save("bs_clock", .3)
    c = Canvas(7, 40, None, 7253); c.rect(3.3, 0, .4, 38, "w5")                              # 처마에 매단 곶감
    for i in range(6): y = 4 + i * 6; c.turned(3.5, y, [(0, 1.2), (1, 2.3), (3, 2.4), (4.6, 1)], "o", 2.6); c.rect(2.6, y - .4, 1.8, .7, "g1")
    c.save("bs_kaki")
    c = Canvas(56, 96, None, 7254); d = c.d                                               # 대숲 한 무더기
    for i in range(9):
        x = 6 + i * 5 + d.uniform(-2, 2); lean = d.uniform(-6, 6); top = d.uniform(0, 26)
        for q in range(12): a = q / 12; b = (q + 1) / 12; c.line(x + lean * a * a, 96 - (96 - top) * a, x + lean * b * b, 96 - (96 - top) * b, d.choice(["g3", "g4", "g2"]), None, 1.3 - .6 * a); c.rect(x + lean * a * a - .8, 95.6 - (96 - top) * a, 1.8, T, "g5")
        for _ in range(34): a = d.uniform(.30, 1.); u, v = x + lean * a * a, 96 - (96 - top) * a; s = d.choice([-1, 1]); L = d.uniform(2.5, 6); c.line(u + s * d.uniform(0, 5), v, u + s * (L + 3), v + L * .7, d.choice(["g2", "g3", "g4", "g3", "g5"]), None, .8)
    c.save("bs_bamboo")


# ---- 사람. 앉은 키에 맞춰 책상은 높이 0.28
def brush_(f, ends, face): h = ends[1][0]; f.limb(h + V(-.012, -.075, .025), h + V(.0, .10, .0), .006, .007, "pen", push=.04); f.limb(h + V(-.016, -.105, .03), h + V(-.012, -.075, .025), .005, .010, "ink", push=.04)
def writing(t, o=0., n=2):
    """붓을 곧추세워 획을 긋는다. 천천히 긋고, 들어 옮기고, 벼루에 먹을 찍는다"""
    t = (t + o) % 1; d = keys(t, (0, 0), (.70, 0), (.77, 1), (.85, 1), (.92, 0)); k = (t * 7) % 1; i = int(t * 7); u = keys(k, (0, 0), (.62, 1), (.80, 1), (1, 0)); up = .035 * math.sin(math.pi * min(1, max(0, (k - .62) / .38))); g = keys(t, (0, 0), (.50, 0), (.55, 1), (.66, 1), (.70, 0)) * (n % 2)
    at = V(.03 + (.07 * u - .03 if i % 2 else 0), .43 + up, .30 - (.07 * u if i % 2 == 0 else .02)); ink = V(.20, .42 + .02 * S_(t, 18) * d, .27)
    return dict(KNEEL, lean=.24 - .10 * g, nod=.44 - .34 * g + .02 * u, look=.22 * d - .5 * g, hands=((-.10, .37, .26), tuple(at * (1 - d) + ink * d)), hold=[brush_], blink=.40 < t < .43)
def shown(t):
    """다 쓴 종이를 두 손으로 들어 올려 선생님께 보인다"""
    u = keys(t, (0, 1), (.42, 1), (.52, .2), (.70, .2), (.82, 1)); w = .008 * S_(t, 5) * u
    return dict(KNEEL, lean=.04 + .10 * (1 - u), nod=.02 + .34 * (1 - u), tilt=.06 * S_(t, 2) * u, hands=((-.12, .40 + .20 * u + w, .27), (.12, .40 + .20 * u - w, .27)), hold=[sheet_], blink=.20 < t < .23 or .60 < t < .63)
def sheet_(f, ends, face):
    a = (ends[0][0] + ends[1][0]) / 2 + V(0, .02, .035); f.stack(a + V(0, -.15, .02), a + V(0, .15, 0), [(0, .115, .005), (1, .115, .005)], "paper", push=.03); f.limb(a + V(-.04, .07, .012), a + V(.05, .07, .012), .010, .012, "ink", push=.05); f.limb(a + V(.0, .12, .012), a + V(-.01, -.10, .014), .011, .011, "ink", push=.05); f.limb(a + V(.0, .03, .012), a + V(.06, -.09, .014), .010, .010, "ink", push=.05)
def marking(t):
    """붉은 먹으로 동그라미를 크게 그려 주고, 고개를 들어 아이를 보며 끄덕인다"""
    a = keys(t, (0, 0), (.08, 0), (.34, 1), (1, 1)) * math.tau; g = keys(t, (0, 0), (.38, 0), (.46, 1), (.80, 1), (.90, 0)); n = .10 * max(0, S_(t, 6)) * (.50 < t < .70)
    return dict(KNEEL, lean=.20 - .14 * g, nod=.42 - .36 * g + n, look=.10 * g, hands=((-.13, .39, .28), tuple(V(.05 + .05 * math.cos(a), .45, .31 + .05 * math.sin(a)) * (1 - g) + V(.14, .42, .24) * g)), hold=[brush_], blink=.60 < t < .63)


INK = dict(pen="b08a50", ink="201c1e", paper="ece6d6")
CAST = {
    "bsteacher": dict(colors=C("dcae8c", "8a8482", "5a6470", "3c3a40", "3a302c", over="4a4654", trim="cfc6b4", **{**INK, "ink": "b0382e"}), top="knit", low="pants", over="jacket", hair="bun", fem=True, old=1, tall=.93, glasses="4a3a34", seed=101),
    "bskid0": dict(colors=C("e8ba98", "241c1e", "b89a58", "3a4456", "e4e2de", **INK), top="knit", low="pants", hair="bob", fem=True, tall=.72, fat=.92, seed=102),
    "bskid1": dict(colors=C("e0ac88", "2a2020", "5a7078", "4a4238", "e4e2de", **INK), top="tee", low="pants", hair="mess", tall=.74, fat=.95, seed=103),
    "bskid2": dict(colors=C("eaBE9c", "3a2822", "a85a48", "3e3c48", "e4e2de", **INK), top="knit", low="pants", hair="bun", fem=True, tall=.70, fat=.92, seed=104),
    "bskid3": dict(colors=C("dea880", "1e1a1c", "cfcabc", "2e3444", "e4e2de", over="4a5a4a", **INK), top="tee", low="pants", over="jacket", hair="side", tall=.80, fat=.92, glasses="2e2a2c", seed=105),
}
CLIPS = {"bsteacher_mark": ("bsteacher", marking, 64, 8, 16), "bskid0_write": ("bskid0", writing, 64, 7, 16), "bskid1_write": ("bskid1", partial(writing, o=.37, n=1), 64, 7, 16), "bskid2_show": ("bskid2", shown, 48, 6, 16), "bskid3_write": ("bskid3", partial(writing, o=.68), 64, 7, 16)}


def draw(): shell(); paperwork()
