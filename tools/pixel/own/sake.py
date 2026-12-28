"""술 가게 潮待酒店 의 그림. 검게 그을린 비늘판을 댄 키 큰 목조집이고, 길가의 큰 창이 천장까지 술병으로 차 있다.
꾸밈은 됫술집의 정석(됫병 선반, 거적 두른 술통, 통 위에 널을 얹은 선술 자리, 됫박에 넘치게 따르는 술, 통조림, 문 앞의 삼나무 공)이고
색은 그을린 검정과 병 빛깔(풀빛, 밤빛, 물빛)이다. 병 그림의 glow 는 불빛이 아니라 유리가 비치는 정도다(bottle.gdshader)."""
import math

import numpy as np
from brush import Canvas, HUSH
from parts import mortar
from people import C, S_, V, keys
from ramen import T, plank
from uta import rub

for names, how in (("front", (.35, 1.15, .8)), ("char", (.35, 1.1, .7)), ("wood", (.4, 1.0, .9)), ("beam", (.4, .9, .85)), ("floor", (.4, 1.05, .8)), ("wall", (.55, .95, .9)), ("ceil", (.5, .8, .8)), ("name", (0, 1.3, 1.))):
    HUSH["sk_" + names] = how

W, TOP = 160, 224             # 5 m × 7 m
def up(h): return TOP - h * 32


def lap(c, x, y, w, h, lo=2, step=6.):
    """불에 그을린 삼나무를 비늘처럼 겹쳐 댄 벽. 볕 든 데는 은빛으로 바랬다"""
    j = 0.
    while j < h - .01:
        hh = min(step, h - j); c.rect(x, y + j, w, hh, f"k{lo}"); a = x - c.d.uniform(0, 40)
        while a < x + w:
            l = c.d.uniform(40, 80); b, e = max(x, a), min(x + w, a + l); q = c.d.choice([0, 0, 1, -1])
            if q and e > b: c.shift(b, y + j, e - b, hh, q)
            if x < a < x + w: c.rect(a, y + j, T, hh, "k0")
            a += l
        for _ in range(int(w / 3)): u = c.d.uniform(0, w - 2); c.shift(x + u, y + j + c.d.uniform(.6, hh - .6), min(c.d.uniform(2, 12), w - u), T, c.d.choice([1, 1, -1]))
        for _ in range(int(w / 14)): u = c.d.uniform(0, w - 3); c.rect(x + u, y + j + c.d.uniform(1, hh - 1), min(w - u, c.d.uniform(2, 8)), T, "s2")
        c.rect(x, y + j, w, T, "s2"); c.rect(x, y + j + hh - T * 2, w, T * 2, "k0"); j += step


def outside():
    c = Canvas(W, TOP, "k2", 1301); lap(c, 0, 0, W, up(3.55))
    for x in (0, 78, 155): c.rect(x, 0, 5, TOP, "k2"); plank(c, x, 0, 5, TOP, "k", 2, 5); c.rect(x, 0, T, TOP, "s2"); c.rect(x + 5 - T, 0, T, TOP, "k0")
    for y in (0, up(3.62)): c.rect(0, y, W, 5, "w2"); plank(c, 0, y, W, 5, "w", 1, 5, False); c.rect(0, y, W, T, "w4"); c.rect(0, y + 5, W, T * 2, "k0")
    c.fade(0, 5, W, 14, -1, 1, 0)
    for x in (14, 98):                                                                    # 위층: 가는 살을 댄 낮은 창
        c.rect(x - 2, up(5.95) - 2, 52, 46, "w2"); c.edge(x - 2, up(5.95) - 2, 52, 46, "w4", "k0", T * 2); c.rect(x, up(5.95), 48, 42, "k0"); c.rect(x, up(5.95), 48, 42, "b0"); c.rect(x + 2, up(5.95) + 1, 44, 40, "s2"); c.fade(x + 2, up(5.95) + 1, 44, 40, -1, 1, .3)
        for i in range(17): c.rect(x + i * 2.95, up(5.95), 1, 42, "w2"); c.rect(x + i * 2.95, up(5.95), T, 42, "w4")
        for y in (13, 27): c.rect(x, up(5.95) + y, 48, 1.2, "w2"); c.rect(x, up(5.95) + y, 48, T, "w4")
        c.fade(x - 2, up(5.95) + 44, 52, 7, -1, 1, 0)
    c.rect(0, up(3.47), W, TOP, None)                                                     # 아래층은 통째로 비우고 Sake.gd 가 창과 문을 세운다
    for x in (0, 155): c.rect(x, up(3.47), 5, 112, "k2"); plank(c, x, up(3.47), 5, 112, "k", 2, 5); c.rect(x, up(3.47), T, 112, "s2"); rub(c, x + 2.5, up(.9), 2, 12, 60)
    c.save("sk_front")
    c = Canvas(96, 96, "k2", 1302); lap(c, 0, 0, 96, 96); c.save("sk_char")
    c = Canvas(96, 24, "w2", 1303); plank(c, 0, 0, 96, 24, "w", 2, 8, False); c.save("sk_beam")
    c = Canvas(96, 48, "w3", 1304); plank(c, 0, 0, 96, 48, "w", 3, 12, False); c.save("sk_wood")
    c = Canvas(110, 21, None, 1305); c.rect(0, 0, 110, 21, "w2"); plank(c, 0, 0, 110, 21, "w", 2, 21, False); c.edge(0, 0, 110, 21, "w5", "k0", T * 2)
    for i, w in enumerate("潮待酒店"): c.text(w, 19 + i * 24, 10.5, 15, "s6", None, "min", under="k0")
    c.save("sk_name")
    # 큰 널문 한 짝(쪽문 자리는 비었다). 쇠못과 가로대
    c = Canvas(54, 83, "w2", 1306); plank(c, 0, 0, 54, 83, "w", 2, 9)
    for y in (4, 22, 78): c.rect(0, y, 54, 4, "w3"); c.rect(0, y, 54, T, "w5"); c.rect(0, y + 4 - T, 54, T, "k0"); [(c.rect(x, y + 1.2, 1.6, 1.6, "k2"), c.rect(x, y + 1.2, T * 2, T * 2, "s3")) for x in range(3, 54, 8)]
    c.fade(0, 60, 54, 23, -1, 0, .8); c.rect(15, 28.5, 24, 50.5, None); c.edge(15 - 1, 28.5 - 1, 26, 52.5, "k0", "w3", .8); c.rect(15, 28.5, 24, 50.5, None)
    c.rect(4, 34, 7, 24, "s5"); c.edge(4, 34, 7, 24, "s6", "w4", T); c.text("量り売り", 7.5, 46, 4.2, "k1", None, "min", down=True, gap=-1.2); c.save("sk_gate")
    c = Canvas(24, 50.5, "w3", 1307); plank(c, 0, 0, 24, 50.5, "w", 3, 6); c.edge(0, 0, 24, 50.5, "w5", "k1", T * 2)                 # 허리를 숙이고 드는 쪽문
    for y in (5, 41): c.rect(1, y, 22, 3, "w3"); c.rect(1, y, 22, T, "w5"); c.rect(1, y + 3, 22, T, "k0"); [c.rect(x, y + 1, 1, 1, "k1") for x in (3, 11, 19)]
    c.ring(19.6, 25, 1.9, "k3", None, None, T * 2); c.ring(19.6, 23.2, .8, "s4", "k2"); rub(c, 19, 26, 3, 5, 80, 1); c.save("sk_wicket")
    # 삼나무 잎을 뭉친 공. 해를 넘겨 갈색으로 말랐다
    c = Canvas(19, 21, None, 1308); [c.line(9.5 + a, 0, 9.5 + a * 2, 4, "o2", None, T) for a in (-1, 1)]
    for q in range(3600): a, r = c.d.uniform(0, math.tau), 8.4 * c.d.random() ** .5; x, y = 9.5 + math.cos(a) * r, 12 + math.sin(a) * r; l = (-(x - 9.5) * .5 - (y - 12)) / 8.4 + c.d.uniform(-.4, .4); c.rect(x, y, T, c.d.choice([T, T * 2, 1]), "w5" if l > .75 else "o1" if l > .25 else "w3" if l > -.35 else "w2")
    c.save("sk_ball")


def shell():
    c = Canvas(96, 112, "w4", 1310); mortar(c, 0, 0, 96, 112, "w", 4); c.fade(0, 0, 96, 40, -1, 1, 0); c.save("sk_wall")
    c = Canvas(96, 96, "s3", 1311)                                                        # 물 뿌려 쓸던 돌바닥
    for j in range(6):
        for i in range(-1, 5): x, y = i * 24 + (j % 2) * 12, j * 16; k = c.d.choice([2, 3, 3]); c.rect(max(0, x), y, 24 if x >= 0 else 12, 16, f"s{k}"); c.rect(max(0, x), y, 24, T, f"s{k+1}"); c.rect(max(0, x), y + 16 - T * 2, 24, T * 2, "s0"); c.rect(x, y, T * 2, 16, "s0")
    c.specks(0, 0, 96, 96, 420, -1, 2); c.specks(0, 0, 96, 96, 260, 1, 2); c.save("sk_floor")
    c = Canvas(96, 48, "w2", 1312); plank(c, 0, 0, 96, 48, "w", 1, 9, False); c.save("sk_ceil")
    c = Canvas(48, 60, "o3", 1313)                                                        # 병 뒤의 젖빛 창. 뒷골목의 저녁볕이 배어 든다
    c.rect(0, 0, 48, 60, "o4", 150); c.fade(0, 0, 48, 30, -1, .9, 0); c.light(0, 0, 48, 60, 120); [c.shift(c.d.uniform(0, 47), c.d.uniform(0, 59), T, c.d.uniform(1, 5), c.d.choice([1, -1])) for _ in range(500)]
    for x in (0, 15.6, 31.4, 47): c.rect(x, 0, 1, 60, "w2", 0)
    for y in (0, 19, 39, 59): c.rect(0, y, 48, 1, "w2", 0)
    c.save("sk_glow")
    c = Canvas(120, 14, "w3", 1314); plank(c, 0, 0, 120, 14, "w", 2, 7, False); names = ("冷や", "燗", "樽酒", "どぶろく", "梅酒", "焼酎", "鯨缶", "鯖缶", "するめ", "豆", "味噌", "塩昆布")
    for i, w in enumerate(names): x = 1.6 + i * 9.8; c.rect(x, 1.6, 7, 11.4, "w5"); c.edge(x, 1.6, 7, 11.4, "w6", "w2", T); c.rect(x + 3.2, 1, .7, .7, "k1"); c.text(w, x + 3.5, 7.4, 2.9 if len(w) < 4 else 2.4, "k1", None, "min", down=True, gap=-1.5)
    c.save("sk_menu")


# ---- 병: 한 바퀴를 펼친 그림. 가로 .33 m, 세로 .40 m
BOTTLES = (("g", 3, "潮", "s6", "k1"), ("w", 2, "舟", "s5", "r1"), ("b", 3, "凪", "s6", "b0"), ("g", 2, "灯", "o4", "k1"), ("t", 4, "千", "s6", "r2"), ("w", 3, "月", "r1", "o5"))
def bottles():
    for n, (k, lo, word, paper, ink) in enumerate(BOTTLES):
        c = Canvas(10.6, 12.8, f"{k}{lo}", 1320 + n); c.light(0, 0, 10.6, 12.8, 220)
        for i in range(32): c.shift(i * T, c.d.uniform(0, 10), T, c.d.uniform(1, 5), c.d.choice([0, 0, 1, -1]))
        c.rect(0, 0, 10.6, .9, ("o3", "s5", "r2", "k2", "o4", "s4")[n], 0); c.rect(0, .9, 10.6, T, "k1", 0); c.rect(0, 2.6, 10.6, 1.1, paper, 0); c.rect(0, 2.6, 10.6, T, "o3", 0)      # 뚜껑과 목띠
        c.rect(2.9, 6., 4.8, 5.4, paper, 0); c.edge(2.9, 6., 4.8, 5.4, "o4", "w4", T); c.light(2.9, 6., 4.8, 5.4, 0); c.text(word, 5.3, 8.2, 4.2, ink, None, "min"); c.rect(3.7, 10.5, 3.2, T, "s2", 0); c.rect(8.8, 8, 1.4, 3, "s4", 0); c.rect(0, 12.4, 10.6, .4, f"{k}{max(0, lo-2)}", 120); c.save(f"sk_b{n}", .4)
    c = Canvas(64, 40, "s6", 1330); a = np.random.default_rng(4)                           # 볕이 병 사이를 지나 바닥에 던지는 빛 그림
    c.rect(0, 0, 64, 40, "k1")
    for j in range(5):
        c.rect(0, j * 8, 64, .8, "k0")
        for i in range(22): k = ("g4", "o2", "b3", "g3", "t4", "o3")[int(a.integers(6))]; x = i * 2.95; c.rect(x + .3, j * 8 + 3, 2.2, 5, k); c.rect(x + .95, j * 8 + 1, .9, 2, k); c.rect(x + 2.5, j * 8 + .8, .45, 7.2, "o5"); c.rect(x + .3, j * 8 + 1, .5, 1.8, "o5"); c.rect(x + 1.9, j * 8 + 1, .6, 1.8, "o5")
    c.save("sk_cast", 0)


def goods():
    for n, (word, ink) in enumerate((("潮", "r2"), ("千", "b1"))):                      # 거적을 두른 술통: 한 바퀴 1.9 m, 높이 .56 m
        c = Canvas(61, 18, "w6", 1340 + n); c.rect(0, 0, 61, 18, "w6")
        for y in range(54): c.shift(0, y * T, 61, T, c.d.choice([0, 0, -1])); [c.shift(c.d.uniform(0, 58), y * T, c.d.uniform(1, 4), T, -1) for _ in range(4)]
        for q in (15.2, 45.8): c.ring(q, 8.8, 5.6, ink, "s6"); c.text(word, q, 8.8, 7.6, ink, None, "min"); c.rect(q - 8.4, 13.6, 16.8, T * 2, ink)
        for y in (2.2, 14.8): c.rect(0, y, 61, 1.2, "w5"); [c.line(x, y + 1.2, x + .8, y, "w3", None, T) for x in range(61)]
        for x in range(0, 61, 10): c.line(x, 3, x + 5, 0, "w4", None, .7); c.line(x + 5, 0, x + 10, 3, "w4", None, .7); c.line(x, 15, x + 5, 18, "w4", None, .7); c.line(x + 5, 18, x + 10, 15, "w4", None, .7)
        c.save(f"sk_barrel{n}")
    c = Canvas(20, 20, None, 1343); c.ring(10, 10, 9.4, "w4", "w5"); [c.rect(1, y, 18, T, "w3") for y in (5, 10, 15)]; c.ring(10, 10, 9.4, "w3", None, None, 1); c.ring(10, 10, 1, "w3", "w6"); c.save("sk_lid")
    c = Canvas(61, 20, "w4", 1344); plank(c, 0, 0, 61, 20, "w", 4, 3.6); [(c.rect(0, y, 61, 1.4, "o1"), [c.line(x, y + 1.4, x + 1, y, "o3", None, T) for x in range(61)]) for y in (2.4, 5, 14.6)]; c.fade(0, 14, 61, 6, -1, 0, .8); c.save("sk_tub")      # 탁자 다리로 쓰는 빈 통
    c = Canvas(14, 10, "o2", 1345); c.rect(0, 0, 14, 10, "r2"); c.edge(0, 0, 14, 10, "r3", "r0", T * 2); [c.rect(x, 1.6, 2.8, 2.6, "r0") for x in (1, 4.2, 7.4, 10.4)]; c.text("潮待", 7, 6.8, 4, "s5", None, "min"); c.save("sk_crate")
    c = Canvas(11, 10, "r2", 1356); c.edge(0, 0, 11, 10, "r3", "r0", T * 2); [c.rect(x, 1.6, 3.6, 2.6, "r0") for x in (1.4, 6)]; c.specks(0, 0, 11, 10, 40, -1); c.save("sk_crate_side")
    for n, (a, b, w) in enumerate((("b2", "s6", "さば"), ("r2", "o4", "牛"), ("o3", "r1", "貝"))): c = Canvas(9.4, 2.6, a, 1346 + n); c.rect(0, 0, 9.4, T, "s5"); c.rect(0, 2.6 - T, 9.4, T, "s5"); c.rect(3, .5, 3.4, 1.6, b); c.text(w, 4.7, 1.3, 1.5, a, None, "min"); c.save(f"sk_can{n}")
    c = Canvas(2.8, 1.9, "w5", 1350, scale=6); c.edge(0, 0, 2.8, 1.9, "w6", "w3", T / 2); [c.shift(c.d.uniform(0, 2), c.d.uniform(0, 1.8), c.d.uniform(.4, 1), T / 2, -1) for _ in range(9)]; c.rect(.5, 0, T / 2, 1.9, "w4"); c.rect(2.1, 0, T / 2, 1.9, "w4"); c.save("sk_masu")      # 됫박
    c = Canvas(5.6, 2.8, "b3", 1357, scale=6); c.light(0, 0, 5.6, 2.8, 150); c.rect(0, 0, 5.6, T / 2, "b5"); c.rect(0, .5, 5.6, T / 2, "b4"); [c.rect(x, .2, T / 2, 2.6, "s6") for x in (.7, 3.2)]; c.save("sk_cup")
    c = Canvas(23, 12, "o2", 1351)                                                                                                    # 마른안주를 담은 유리 단지: 한 바퀴를 감싼다
    for _ in range(420): c.rect(c.d.uniform(0, 22), c.d.uniform(3.6, 11), c.d.uniform(.5, 1.3), T * 2, c.d.choice(["o3", "o3", "o4", "w3", "o1"]))
    c.rect(0, 1.6, 23, 1.8, "b4"); c.light(0, 1.6, 23, 1.8, 190); c.light(0, 3.4, 23, 8.6, 70); c.rect(0, 0, 23, 1.6, "r2", 0); c.rect(0, 1.2, 23, T, "r1", 0); [c.rect(x, 0, T, 1.2, "r1", 0) for x in range(0, 23, 2)]; [c.rect(x, 3, T, 8, "b5", 200) for x in (4, 15.5)]
    c.rect(9, 6, 5, 3.6, "s6", 0); c.edge(9, 6, 5, 3.6, "o4", "w4", T); c.text("いか", 11.5, 7.8, 2.4, "r1", None, "min"); c.rect(0, 11.6, 23, .4, "b2"); c.save("sk_jar", .4)
    c = Canvas(12, 10, None, 1352); c.rect(0, 3, 12, 7, "w3"); plank(c, 0, 3, 12, 7, "w", 3, 7, False); c.edge(0, 3, 12, 7, "w5", "k1", T); c.rect(1, 4.4, 5.6, 4.4, "w5"); [c.rect(1 + i * .8, 4.4, T, 4.4, "w3") for i in range(7)]; c.ring(9, 6.2, 1.5, "o4", "o2"); c.line(9, 6.2, 10, 5.4, "k0", None, T); c.line(2, 3, 1, 0, "s4", None, T); c.save("sk_radio")
    c = Canvas(11, 9, None, 1353); c.turned(5.5, 0, [(0, .8), (1.6, 1), (2, 1.6), (3.4, 4.6), (4.4, 5.2), (5, 5.2)], "s", 4.4, None, 1.); c.ring(5.5, 6, 1.7, "o5", "o5", 230); c.rect(0, 0, 11, 4.6, None); c.turned(5.5, 0, [(0, .8), (1.6, 1), (2, 1.6), (3.4, 4.6), (4.4, 5.2), (5, 5.2)], "t", 3., None, 1.); c.save("sk_lamp", .3)
    c = Canvas(20, 27, "s5", 1354); c.rect(0, 0, 20, 27, "o4"); c.rect(1, 1, 18, 25, "s6"); c.ring(10, 10, 6, "r2", "r2"); c.text("酒", 10, 10, 8, "s6", None, "min"); c.text("一日一合", 10, 21, 3.6, "k1", None, "min"); c.fade(0, 14, 20, 13, -1, 0, .3); c.edge(0, 0, 20, 27, "w5", "w4", T); c.save("sk_poster")


# ---- 사람
def jug(tilt, flow):
    """됫병을 두 손으로 기울여 따른다. flow 면 가는 술 줄기가 잔으로 떨어진다"""
    def go(f, ends, face):
        a = (ends[0][0] + ends[1][0]) / 2 + V(0, .0, .02); d = V(0, math.cos(tilt), math.sin(tilt)); b = a - d * .16
        f.limb(b, b + d * .24, .052, .052, "glass", push=.03); f.limb(b + d * .24, b + d * .30, .050, .018, "glass", push=.03); f.limb(b + d * .30, b + d * .38, .016, .015, "glass", push=.03); f.limb(b + d * .05, b + d * .17, .0535, .0535, "label", push=.032)
        if flow: tip = b + d * .395; f.limb(tip, V(tip[0], 1.01, tip[2] + .015), .0045, .0035, "liquor", push=.06)
    return go
def tumbler(f, ends, face): h = ends[1][0]; f.stack(h + V(-.02, -.02, .03), h + V(-.02, .06, .03), [(0, .026, .026), (1, .031, .031)], "clear")
def label(f, ends, face): a = (ends[0][0] + ends[1][0]) / 2 + V(0, 0, .03); f.limb(a + V(0, -.17, 0), a + V(0, .07, 0), .05, .05, "glass2"); f.limb(a + V(0, .07, 0), a + V(0, .13, 0), .048, .018, "glass2"); f.limb(a + V(0, .13, 0), a + V(0, .2, 0), .016, .015, "glass2"); f.limb(a + V(0, -.12, 0), a + V(0, .02, 0), .0515, .0515, "label")
def picks(f, ends, face):
    h = ends[1][0]
    for o in (0, .012): f.limb(h + V(.02, .06, -.02), h + V(-.07 + o, -.08, .06), .005, .004, "stick", push=.05)


def brim(t):
    """됫병을 들어 잔이 넘칠 때까지 따르고, 병목을 돌려 끊은 뒤 병을 세운다"""
    u = keys(t, (0, 0), (.10, 0), (.22, 1), (.66, 1), (.76, 0)); tl = .10 + 1.78 * keys(t, (0, 0), (.18, 0), (.30, 1), (.60, 1), (.68, 0)); y = 1.12 + .13 * u
    return dict(hip=(.01 * S_(t), .91, 0), lean=.10 + .06 * u, nod=.36 + .10 * u, look=.30 * keys(t, (0, 0), (.80, 0), (.86, 1), (.96, 0)), hands=((-.045, y - .03, .24), (.045, y + .04, .22)), hold=[jug(tl, .31 < t < .61)], mouth=1 if .84 < t < .95 and int(t * 90) % 3 else 0, blink=.74 < t < .77, pole=(.9, -.6, -.2))
def bow_sip(t):
    """넘칠 듯한 잔에는 손을 대지 않고 허리를 숙여 입부터 가져간다. 그다음 잔을 들어 천천히 마시고 숨을 내쉰다"""
    b = keys(t, (0, 0), (.08, 0), (.20, 1), (.32, 1), (.42, 0)); u = keys(t, (0, 0), (.48, 0), (.58, 1), (.70, 1), (.80, 0))
    return dict(hip=(0, .90 - .03 * b, -.06 * b), lean=.10 + .72 * b - .06 * u, nod=.20 + .30 * b - .18 * u, look=.25 * keys(t, (0, 0), (.84, 0), (.90, 1), (.97, 0)), hands=((-.21, 1.06, .26), (.09 - .05 * u, 1.05 + .29 * u, .32 - .12 * u)), hold=[tumbler] if .46 < t < .82 else [], feet=((-.12, .075, .06), (.13, .075, -.06)), blink=.20 < t < .34 or .58 < t < .74, mouth=1 if .82 < t < .86 else 0, pole=(.9, -.5, -.2))
def nibble(t):
    """통조림에서 한 점 집어 먹고, 턱을 괸 채 옆 사람 말을 듣는다"""
    u = keys(t, (0, 0), (.10, 0), (.20, 1), (.28, 1), (.38, 0)); n = max(0, S_(t, 4)) * (.5 < t < .9)
    return dict(hip=(.03, .89, -.02), lean=.22 - .05 * u, side=.05, nod=.18 + .08 * n, look=.6 * keys(t, (0, 0), (.42, 0), (.52, 1), (.90, 1), (.98, 0)), hands=((-.14, 1.07, .27), (.14 - .10 * u, 1.10 + .26 * u, .30 - .10 * u)), hold=[picks], feet=((-.10, .075, .10), (.16, .075, -.08)), mouth=[0, 1][int(t * 40) % 2] if .24 < t < .44 else 0, blink=.60 < t < .63, pole=(.9, -.5, -.3))
def weigh_label(t):
    """병을 불빛 쪽으로 들어 이름표를 읽고 다시 가슴께로 내린다"""
    u = keys(t, (0, 0), (.14, 0), (.30, 1), (.62, 1), (.78, 0)); return dict(hip=(.01 * S_(t), .918, 0), lean=.03 - .02 * u, nod=.34 - .22 * u, look=.10 * S_(t), hands=((-.05, 1.02 + .16 * u, .24 + .05 * u), (.05, 1.10 + .16 * u, .24 + .05 * u)), hold=[label], feet=((-.09, .075, .02), (.12, .075, -.03)), blink=.44 < t < .48 or .88 < t < .91, pole=(.9, -.7, -.1))


GEAR = dict(glass="3c5a34", glass2="5a3a22", label="e8dec4", liquor="efe6c8", clear="a8bcb4")
CAST = {
    "brewer": dict(colors=C("cb9670", "3a3230", "d4cdbd", "34363e", "2e2622", over="24344a", trim="c8b890", **GEAR), top="shirt", low="pants", over="apron", hair="buzz", sleeve="roll", fat=1.10, belly=.03, beard=1, seed=71),
    "oldhand": dict(colors=C("c8906c", "b4aea6", "6a6e64", "4a463e", "2e2824", over="4e4a40", hat="6a5c48", **GEAR), top="knit", low="pants", over="jacket", hair="short", hat="cap", old=1, tall=.94, seed=72),
    "docker": dict(colors=C("bd8660", "2a2422", "7a4a34", "3e4654", "2c2826", **GEAR), top="knit", low="pants", hair="buzz", sleeve="roll", fat=1.08, seed=73),
    "caller": dict(colors=C("dfaa88", "4a3228", "c8b494", "5a4a44", "40302a", over="6a3a34", **GEAR), top="knit", low="pants", over="jacket", hair="bun", fem=True, tall=.95, seed=74),
}
CLIPS = {
    "brewer_brim": ("brewer", brim, 56, 9, 16), "oldhand_bow": ("oldhand", bow_sip, 56, 8, 16), "docker_nibble": ("docker", nibble, 48, 8, 16), "caller_label": ("caller", weigh_label, 40, 7, 16),
}


def draw(): outside(); shell(); bottles(); goods()
