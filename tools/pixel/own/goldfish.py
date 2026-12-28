"""금붕어 가게 水無月 의 그림. 대나무 발에 덩굴을 올린 나지막한 단층집이다. 안은 짙은 남빛이고, 천장 가운데가 유리라 볕이 물에 닿아 벽과 천장에 일렁인다.
꾸밈은 옛 금붕어 도매집의 정석(위에서 내려다보는 나무 수조, 쇠 선반의 유리 수조, 처마에 매단 유리 어항)이다. 금붕어는 헤엄치는 입체라 여기서는 비늘 무늬만 그린다."""
import math

import numpy as np
from brush import CLEAR, STEP, Canvas, HUSH
from own.clock import shape
from people import C, S_, V, keys
from ramen import T, plank
from uta import rub

for names, how in (("board", (.4, .95, .85)), ("dark", (.4, .9, .9)), ("wood", (.4, 1., .95)), ("wall", (.55, .9, .85)), ("floor", (.4, .95, .8)), ("ceil", (.5, .9, .9)), ("tub", (.4, 1., .95)), ("roof", (.4, .9, .7))):
    HUSH["kg_" + names] = how
S6 = 1 / 6


def surfaces():
    c = Canvas(96, 48, "w3", 2601); plank(c, 0, 0, 96, 48, "w", 3, 9, False); [c.shift(c.d.uniform(0, 90), c.d.uniform(0, 46), c.d.uniform(2, 9), T, 1) for _ in range(60)]; c.save("kg_board"); c = Canvas(96, 48, "w2", 2602); plank(c, 0, 0, 96, 48, "w", 2, 12, False); c.save("kg_dark"); c = Canvas(96, 48, "w4", 2603); plank(c, 0, 0, 96, 48, "w", 3, 12, False); c.save("kg_wood")
    c = Canvas(96, 96, "b1", 2604); [c.fade(c.d.uniform(-10, 80), c.d.uniform(0, 80), c.d.uniform(20, 44), c.d.uniform(16, 40), c.d.choice([-1, 1]), .4, .1) for _ in range(12)]; c.rect(0, 58, 96, 38, "b2"); [c.shift(c.d.uniform(0, 92), c.d.uniform(58, 95), c.d.uniform(1, 5), T, c.d.choice([-1, 1])) for _ in range(120)]; c.rect(0, 57, 96, 1.4, "t3"); c.save("kg_wall")
    c = Canvas(96, 96, "s2", 2605)                                                        # 젖은 돌바닥
    for y in range(0, 96, 12):
        for x in range(-6 if (y // 12) % 2 else 0, 96, 24): c.rect(x, y, 24, 12, c.d.choice(["s2", "k3", "b2"])); c.edge(x, y, 24, 12, "s3", "k1", T); [c.shift(x + c.d.uniform(0, 20), y + c.d.uniform(0, 11), c.d.uniform(1, 4), T, c.d.choice([-1, 1])) for _ in range(7)]
    c.save("kg_floor"); c = Canvas(64, 64, "w2", 2606); plank(c, 0, 0, 64, 64, "w", 2, 10); c.save("kg_ceil"); c = Canvas(48, 24, "w5", 2607); plank(c, 0, 0, 48, 24, "w", 5, 8, False); c.fade(0, 12, 48, 12, -1, 0, .6); c.save("kg_tub")
    c = Canvas(64, 64, "t1", 2608, scale=6); [c.rect(c.d.uniform(0, 64), c.d.uniform(0, 64), S6 * c.d.choice([2, 3, 5]), S6 * c.d.choice([1, 2]), c.d.choice(["t2", "t0", "g1", "b2", "t2"])) for _ in range(1500)]; c.save("kg_deep", .7)      # 이끼 낀 나무 수조의 바닥
    c = Canvas(48, 32, "s3", 2609)                                                        # 골이 진 함석
    for x in range(0, 48, 3): c.rect(x, 0, T, 32, "s5"); c.rect(x + 1.6, 0, T * 2, 32, "s1")
    c.drips(0, 0, 48, 16, 20); c.save("kg_roof"); c = Canvas(16, 16, "k1", 2610); c.specks(0, 0, 16, 16, 24, 1); [c.rect(c.d.uniform(0, 15), c.d.uniform(0, 15), 1, T, "o1") for _ in range(9)]; c.save("kg_iron", .5); c = Canvas(16, 16, "g4", 2611); [c.rect(x, 0, T, 16, "g3") for x in (3, 9, 13)]; [c.rect(0, y, 16, T, "g5") for y in (4, 12)]; c.save("kg_bamboo", .4)
    c = Canvas(40, 70, None, 2612); c.rect(0, 0, 40, 70, "w3"); [c.rect(3 + i * 17.5, 3, 16, 44, None) for i in range(2)]; [c.rect(3, y, 34, 1, "w3") for y in (17, 32)]; plank(c, 3, 50, 34, 17, "w", 3, 9); c.edge(0, 0, 40, 70, "w5", "k0", T * 2); c.rect(35, 30, 2, 7, "k1"); rub(c, 35, 34, 3, 7, 70, 1); c.save("kg_door")
    c = Canvas(16, 16, "s2", 2613, scale=6); [c.ring(c.d.uniform(0, 16), c.d.uniform(0, 16), c.d.uniform(.25, .5), c.d.choice(["k3", "s1", "k3"]), c.d.choice(["s3", "s2", "w3", "s3", "t2"])) for _ in range(620)]; c.save("kg_gravel", .5); c = Canvas(4, 4, "s6", 2614); c.rect(0, 0, 4, 4, "s6", 150); c.save("kg_bubble", .1)


def fronts():
    c = Canvas(66, 17, "w4", 2620); plank(c, 0, 0, 66, 17, "w", 4, 17, False); c.edge(0, 0, 66, 17, "w5", "w1", T * 2); c.text("金魚", 14, 8.6, 10, "r2", None, "min", bold=1); [c.text(q, 34 + i * 12, 8.6, 10.6, "k1", None, "min", bold=1) for i, q in enumerate("水無月")]; c.save("kg_name", .7)
    c = Canvas(18, 44, "b2", 2621)                                                          # 쪽빛 깃발에 금붕어 한 마리
    m = shape(c, [(9, 8), (12, 12), (12, 18), (9.6, 21), (14, 30), (9.4, 27), (5, 31), (8.2, 21), (6, 18), (6, 12)]); c.a[m] = STEP["r3"]; c.rect(8.4, 11, 1.4, 7, "o4"); c.rect(7, 11, T * 2, T * 2, "k0"); c.rect(10.4, 11, T * 2, T * 2, "k0"); [c.ring(4 + i * 5, 36 + (i % 2) * 2, 1.4, "b4", None) for i in range(3)]; c.edge(0, 0, 18, 44, None, "b1", T); c.save("kg_flag", .6)
    for n, (k, lo) in enumerate((("g", 2), ("g", 3), ("o", 3), ("g", 4))):
        c = Canvas(5, 5, None, 2622 + n, scale=6); m = shape(c, [(2.5, 0), (3.6, 1.4), (5, 1.6), (4, 3), (3.2, 3.4), (2.5, 5), (1.8, 3.4), (1, 3), (0, 1.6), (1.4, 1.4)]); c.a[m] = STEP[f"{k}{lo}"]; c.line(2.5, .4, 2.5, 4.4, f"{k}{lo + 1}", None, S6); c.line(2.5, 2, 4.2, 1.8, f"{k}{lo + 1}", None, S6); c.line(2.5, 2, .8, 1.8, f"{k}{lo + 1}", None, S6); c.shift(0, 2.6, 5, 2.4, -1, m); c.save(f"kg_leaf{n}", .3)
    c = Canvas(4, 4, None, 2626, scale=6); c.ring(2, 2, 1.8, "b3", "b4"); c.ring(2, 2, .7, "s6", "s6"); [c.line(2, 2, 2 + math.cos(a) * 1.7, 2 + math.sin(a) * 1.7, "s6", None, S6) for a in np.arange(0, 6.2, 1.256)]; c.save("kg_bloom", .3)
    for n in range(2):                                                                     # 처마에 매단 유리 어항
        c = Canvas(9, 13, None, 2627 + n, scale=6); c.rect(4.4, 0, S6, 4, "k1"); c.ring(4.5, 8, 4.1, "s5", "b2"); c.rect(.6, 6.4, 7.8, S6, "s6", 90); m = shape(c, [(3, 8.6), (5, 7.6), (6, 8.6), (7.6, 7.4), (7.2, 9.6), (6, 9), (5, 9.8)]) if n else shape(c, [(6, 9.6), (4, 8.6), (3, 9.6), (1.6, 8.4), (2, 10.6), (3, 10), (4, 10.8)]); c.a[m] = STEP["r3"]; c.line(5.4, 11.6, 4.4, 8.6, "g3", None, S6 * 2); c.line(2.4, 5.4, 1.4, 7.6, "s6", 120, S6 * 2); c.rect(3, 3.6, 3, .7, "s5"); c.save(f"kg_globe{n}", .3)


def tanks():
    for n, (a, b) in enumerate((("b2", "t2"), ("t1", "b1"), ("b1", "b3"))):                 # 유리 수조의 등판. 안쪽에서 어슴푸레 빛난다
        c = Canvas(30, 14, a, 2630 + n); c.rect(0, 0, 30, 14, a, 60); [c.fade(c.d.uniform(-6, 24), c.d.uniform(-2, 8), c.d.uniform(8, 20), c.d.uniform(5, 12), c.d.choice([1, -1]), .5, .1) for _ in range(8)]; [c.rect(c.d.uniform(0, 29), c.d.uniform(0, 13), T, T, b, 90) for _ in range(40)]; c.save(f"kg_water{n}", .4)
    c = Canvas(84, 40, "b1", 2634); c.rect(0, 0, 84, 40, "b1", 60)                           # 안쪽 큰 수조
    for i in range(6): x = 6 + i * 14; m = shape(c, [(x, 0), (x + 7, 0), (x + 1, 40), (x - 9, 40)]); c.shift(0, 0, 84, 40, 1, m)
    [c.rect(c.d.uniform(0, 83), c.d.uniform(0, 39), T, T, c.d.choice(["b3", "t3", "s4"]), 90) for _ in range(120)]; c.fade(0, 22, 84, 18, -1, 0, .6); c.save("kg_big", .4)
    for n, k in enumerate(("g", "t", "g")):                                                 # 물풀
        c = Canvas(12, 26, None, 2635 + n, scale=6)
        for _ in range(7):
            x = c.d.uniform(3, 9); top = c.d.uniform(1, 14); ph = c.d.uniform(0, 6); pts = [(x + math.sin(y * .35 + ph) * (26 - y) * .06, y) for y in np.arange(top, 26, .5)]
            for q in range(len(pts) - 1): c.line(*pts[q], *pts[q + 1], f"{k}{c.d.choice([2, 3, 4])}", None, S6 * 2); (q % (2 if n != 1 else 4) == 0) and [c.line(pts[q][0], pts[q][1], pts[q][0] + w * c.d.uniform(.8, 1.7), pts[q][1] - .7, f"{k}{c.d.choice([2, 3, 4])}", None, S6) for w in (-1, 1)]
        c.save(f"kg_weed{n}", .4)
    looks = (("r3", "r2", "r4"), ("s6", "r3", "r3"), ("k1", "k0", "k2"), ("o4", "o3", "o5"))
    for n, (a, b, tail) in enumerate(looks):                                                # 금붕어의 비늘. 가로가 둘레, 세로가 머리에서 꼬리
        c = Canvas(12, 12, a, 2640 + n, scale=6)
        for y in np.arange(3, 12, .8):
            for x in np.arange((y * 1.25) % 1, 12, 1.): c.rect(x, y, S6 * 2, S6, tail if a != "s6" else "s5")
        if n == 1:
            for _ in range(5): x, y, rr = c.d.uniform(0, 12), c.d.uniform(1, 11), c.d.uniform(1, 2.6); c.ring(x, y, rr, "r3", "r3"); c.ring(x, y, rr * .5, "r3", "r3")
        for x in (1.6, 7.6): c.ring(x + .9, 1.9, .55, "o5" if n == 2 else "s6", "k0")
        c.rect(5.2, 3, 1.6, 9, b); c.save(f"kg_scale{n}", .2)
        c = Canvas(8, 8, None, 2644 + n, scale=6)                                            # 너울거리는 꼬리
        m = shape(c, [(3.6, 0), (4.4, 0), (7.6, 5), (7.8, 7.8), (5.4, 6.4), (4, 7), (2.6, 6.4), (.2, 7.8), (.4, 5)]); c.a[m] = STEP[tail]; [c.line(4, 0, x, 7.4, b if n != 1 else "s6", None, S6) for x in (1, 2.4, 5.6, 7)]; c.save(f"kg_tail{n}", .2)
    c = Canvas(20, 13, "s6", 2650); c.text("和金", 5, 3.4, 3.4, "r2", None, "min"); c.text("一匹 三十円", 10, 8.4, 2.8, "k1", None, "min"); c.edge(0, 0, 20, 13, None, "w5", T); c.save("kg_tag0", .4); c = Canvas(20, 13, "s6", 2651); c.text("琉金", 5, 3.4, 3.4, "r2", None, "min"); c.text("一匹 百二十円", 10, 8.4, 2.6, "k1", None, "min"); c.edge(0, 0, 20, 13, None, "w5", T); c.save("kg_tag1", .4); c = Canvas(20, 13, "s6", 2652); c.text("出目金", 7, 3.4, 3.2, "k1", None, "min"); c.text("一匹 八十円", 10, 8.4, 2.8, "k1", None, "min"); c.edge(0, 0, 20, 13, None, "w5", T); c.save("kg_tag2", .4)
    c = Canvas(14, 9, None, 2653); c.turned(7, 0, [(0, .6), (1.2, .8), (1.4, 1.8), (2.8, 5.6), (4, 6.6), (4.6, 6.8)], "b", 3); c.ring(7, 6, 2., "o5", "o5", 235); c.save("kg_lamp", .3); c = Canvas(12, 12, "s5", 2654); c.rect(0, 0, 12, 2, "b3"); c.specks(0, 0, 12, 12, 20, 1); c.save("kg_enamel", .4)


# ---- 사람
POND = dict(pole="8a8c4a", mesh="d0c6ae", fish="b8402a", bag="8ba3a2")
def scoop(t):
    """손잡이 긴 뜰채를 물에 넣고 천천히 따라가다 들어 올려 물을 뺀다"""
    e = keys(t, (.52, 0), (.62, 1), (.80, 1), (.92, 0)); a = 2 * math.pi * t; s = (1 - e) * math.sin(a * 2)
    def net(f, ends, face): h = ends[1][0]; tip = V(.05 + .16 * s, .50 + .36 * e, .86); f.limb(h + V(.0, .08, -.10), tip, .010, .010, "pole", push=.03); f.stack(tip + V(0, -.06, .06), tip + V(0, .005, .06), [(0, .035, .035), (1, .085, .085)], "mesh", .4, 2, push=.03); e > .5 and f.stack(tip + V(0, -.05, .06), tip + V(0, -.01, .06), [(0, .02, .03), (1, .02, .03)], "fish", push=.06)
    return dict(hip=(0, .88, -.12), lean=.42 - .20 * e, nod=.56 - .16 * e, look=.10 * s, hands=((-.02 + .08 * s, .86 + .22 * e, .42), (.12, .98 + .12 * e, .16)), hold=[net], blink=.3 < t < .33)
def squat(t):
    """물가에 쪼그려 앉아 무릎에 턱을 괴고 본다. 가끔 손끝으로 수면을 톡 건드린다"""
    e = keys(t, (.56, 0), (.64, 1), (.68, .8), (.72, 1), (.80, 0)); return dict(sit=1, hip=(0, .26, -.10), feet=((-.10, .06, .10), (.10, .06, .10)), lean=.50 + .10 * e, nod=.10 + .16 * e, look=.24 * S_(t, 1) * (1 - e), hands=((-.09, .50, .30), (.09 + .02 * e, .50 - .06 * e, .30 + .24 * e)), hold=[], blink=.2 < t < .23, pole=(.7, -.8, .1))
def gaze(t):
    """큰 수조 앞에 허리를 조금 굽히고 서서, 지나가는 금붕어를 눈으로 좇는다"""
    a = 2 * math.pi * t
    def bag(f, ends, face): h = ends[0][0]; f.limb(h, h + V(0, -.12, .01), .004, .004, "mesh", push=.03); f.stack(h + V(0, -.30, .01), h + V(0, -.12, .01), [(0, .03, .03), (.3, .07, .07), (.7, .065, .065), (1, .012, .012)], "bag", .2, push=.03); f.stack(h + V(.01, -.25, .03), h + V(.01, -.21, .03), [(0, .014, .024), (1, .014, .024)], "fish", push=.09)
    return dict(hip=(0, .90, -.04), lean=.24, nod=.16, look=.46 * math.sin(a), hands=((-.16, .82, .20), (.05, 1.12, .24)), hold=[bag], blink=.5 < t < .53, pole=(.6, -.8, -.2))


CAST = {
    "netman": dict(colors=C("c48a66", "a8a49c", "4a5c66", "3c3e42", "2a2a2c", over="2c3a44", hat="3a4a56", **POND), top="shirt", low="pants", over="apron", hair="short", hat="cap", old=1, sleeve="roll", seed=181),
    "squatter": dict(colors=C("deac8a", "2a2220", "b8a878", "3e4a5a", "4a3a34", **POND), top="knit", low="pants", hair="bob", tall=.74, seed=182),
    "gazer_": dict(colors=C("dfb090", "2e2522", "6a4a52", "3a3c44", "2e2826", over="8a7a68", **POND), top="knit", low="pants", over="coat", hair="long", fem=True, seed=183),
}
CLIPS = {"netman_scoop": ("netman", scoop, 80, 9, 16), "squatter_look": ("squatter", squat, 64, 7, 16), "gazer__tank": ("gazer_", gaze, 64, 5, 16)}


def draw(): surfaces(); fronts(); tanks()
