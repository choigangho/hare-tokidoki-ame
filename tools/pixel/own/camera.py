"""중고 카메라와 커피를 파는 霧屋 의 그림. 길보다 네 단 낮은 반지하 찻집과, 그 뒤로 여섯 단 올라앉은 카메라 다락이 한 천장 아래 엇갈려 있다.
빛깔은 청록 회벽과 호두나무, 놋쇠. 꾸밈은 옛 찻집과 중고 사진기집의 정석이다. 카메라의 이름과 값은 모두 지어냈다."""
import math

import numpy as np
from brush import CLEAR, STEP, Canvas, HUSH
from own.clock import shape
from people import C, S_, V, keys
from ramen import T, plank

for names, how in (("wood", (.4, 1., .95)), ("dark", (.4, .92, .9)), ("wall", (.5, .95, .8)), ("cream", (.5, .92, .8)), ("brick", (.45, 1., .85)), ("floor", (.4, 1., .9)), ("ceil", (.5, .9, .9)), ("stucco", (.5, .95, .85)), ("brass", (.4, .95, .85)), ("tin", (.45, .95, .8))):
    HUSH["kr_" + names] = how
S6 = 1 / 6


def surfaces():
    c = Canvas(96, 48, "w3", 2801); plank(c, 0, 0, 96, 48, "w", 3, 12, False); c.save("kr_wood"); c = Canvas(96, 48, "w2", 2802); plank(c, 0, 0, 96, 48, "w", 2, 12, False); c.save("kr_dark")
    for n, (name, k) in enumerate((("wall", "t2"), ("cream", "w6"), ("stucco", "s5"))):
        c = Canvas(96, 96, k, 2803 + n); [c.fade(c.d.uniform(-10, 80), c.d.uniform(0, 80), c.d.uniform(20, 44), c.d.uniform(16, 40), c.d.choice([-1, -1, 1]), .4, .1) for _ in range(16)]
        for _ in range(240): c.shift(c.d.uniform(0, 94), c.d.uniform(0, 95), c.d.uniform(.6, 2.6), T, c.d.choice([-1, 1]))
        c.save("kr_" + name)
    c = Canvas(96, 48, "w1", 2807)                                                         # 가마에서 그을린 벽돌 타일
    for y in range(0, 48, 4):
        for x in range(-8 if (y // 4) % 2 else 0, 96, 16):
            k = c.d.choice(["r1", "w2", "r2", "w2", "r1", "k3", "o1"]); c.rect(x + T, y + T, 16 - T, 4 - T, k); c.rect(x + T, y + T, 16 - T, T, f"{k[0]}{int(k[1]) + 1}"); c.specks(max(0, x + 1), y + 1, 13, 2.4, 3, c.d.choice([-1, 1]))
    c.save("kr_brick")
    c = Canvas(96, 96, "w3", 2808)                                                         # 조각 나무를 엇갈려 깐 마루
    for y in range(0, 96, 12):
        for x in range(0, 96, 12):
            k = c.d.choice([2, 3, 3]); down = (x // 12 + y // 12) % 2
            for i in range(4): a = (x + i * 3, y, 3, 12) if down else (x, y + i * 3, 12, 3); q = max(1, k + c.d.choice([0, 0, -1])); c.rect(*a, f"w{q}"); c.shift(a[0], a[1], T if down else a[2], a[3] if down else T, -1); [c.shift(a[0] + c.d.uniform(0, a[2] - T), a[1] + c.d.uniform(0, a[3] - T), T if down else c.d.uniform(1, 5), c.d.uniform(1, 5) if down else T, c.d.choice([-1, 1])) for _ in range(5)]
    c.save("kr_floor"); c = Canvas(64, 64, "w1", 2809); plank(c, 0, 0, 64, 64, "w", 1, 10); c.save("kr_ceil")
    c = Canvas(16, 16, "k1", 2810); c.specks(0, 0, 16, 16, 24, 1); c.save("kr_iron", .5); c = Canvas(16, 16, "o3", 2811); c.rect(3, 0, 1.4, 16, "o5"); c.rect(10, 0, 2, 16, "o2"); c.save("kr_brass"); c = Canvas(16, 16, "s3", 2812); c.rect(2, 0, 2, 16, "s6"); c.rect(9, 0, 3, 16, "s1"); c.save("kr_chrome", .4)
    c = Canvas(24, 24, "s6", 2813); c.specks(0, 0, 24, 24, 16); c.save("kr_white", .5); c = Canvas(24, 24, "r2", 2814); [c.shift(0, y, 24, T, -1) for y in np.arange(0, 24, 1)]; c.fade(0, 0, 24, 24, 1, .4, 0); c.save("kr_velvet", .5)
    c = Canvas(48, 24, "t1", 2815)                                                          # 청록으로 구운 기와 타일 차양
    for x in range(0, 48, 6): c.rect(x, 0, 6, 24, c.d.choice(["t2", "t1", "t2", "t3"])); c.rect(x + 1, 0, T * 2, 24, "t4"); c.rect(x + 5, 0, 1, 24, "t0"); [c.rect(x, y, 6, T, "t0") for y in (7.7, 15.7, 23.7)]
    c.save("kr_tin")


def fronts():
    c = Canvas(31, 71, None, 2820); c.rect(0, 0, 31, 71, "w2"); plank(c, 0, 0, 31, 71, "w", 2, 8); c.rect(5, 6, 21, 34, None); c.rect(15, 6, 1, 34, "w3"); c.rect(5, 22, 21, 1, "w3"); c.edge(4, 5, 23, 36, "k0", "w4", T * 2); c.edge(5, 46, 21, 19, "k0", "w4", T * 2); c.edge(0, 0, 31, 71, "w4", "k0", T * 2)
    c.rect(26.6, 38, 1.4, 7, "o4"); c.rect(26.6, 38, T, 7, "o5"); c.rect(9, 30, 13, 6, "s6"); c.text("営業中", 15.5, 33, 4.4, "k1", None, "min"); c.save("kr_door")
    c = Canvas(44, 13, "w1", 2821); plank(c, 0, 0, 44, 13, "w", 1, 13, False); c.edge(0, 0, 44, 13, "w3", "k0", T * 2); [c.text(q, x, 6.6, 9.6, "o4", None, "min", bold=1) for q, x in (("霧", 8), ("屋", 19))]; c.text("中古写真機", 34, 4.2, 3.6, "s5", None, "min"); c.text("珈 琲", 34, 9, 3.8, "s5", None, "min"); c.save("kr_name", .5)
    c = Canvas(24, 24, None, 2822, scale=6); c.ring(12, 12, 11.8, "k1", "k1"); c.ring(12, 12, 11, "o3", "k2"); c.ring(12, 12, 9.6, "k1", "k1")         # 렌즈 모양 간판
    [c.text(q, 12 + math.sin(a) * 8.4, 12 - math.cos(a) * 8.4, 1.8, "o5", None, "min") for a, q in zip(np.linspace(-1.5, 1.5, 9), "KIRIYA 50")]; c.ring(12, 12, 6.8, "o3", "t1"); c.ring(12, 12, 5.8, "t2", "t1"); c.ring(12, 12, 3.4, "t3", "t2"); c.rect(9, 8, 1.6, 2.4, "t5"); c.rect(13.6, 14.4, 1, .8, "v5"); c.text("霧", 12, 12.2, 5, "s6", None, "min"); c.save("kr_lens", .4)
    c = Canvas(24, 44, None, 2823); c.rect(0, 0, 24, 44, "w2"); [c.rect(1.4 + i * 7.4, 1.4 + j * 10.5, 6.4, 9.6, c.d.choice(["b4", "b5", "s5"]), 26) for i in range(3) for j in range(4)]
    for i in range(3):
        for j in range(4): c.fade(1.4 + i * 7.4, 1.4 + j * 10.5, 6.4, 9.6, -1, .1, .5)
    c.save("kr_high", .5)
    c = Canvas(26, 34, "k2", 2824, scale=6); c.edge(0, 0, 26, 34, "w4", "w2", S6 * 5); c.text("お品書", 13, 4.4, 3.4, "s5", None, "min")              # 칠판 차림표
    for i, (q, p) in enumerate((("霧屋珈琲", "三八〇"), ("深煎り", "四〇〇"), ("牛乳珈琲", "四二〇"), ("厚切焼パン", "二八〇"), ("現像一本", "六〇〇"), ("修理", "御相談"))): c.text(q, 8.6, 9.6 + i * 3.9, 2.5, "s6", None, "min"); c.text(p, 20, 9.6 + i * 3.9, 2.3, "o5", None, "min"); c.rect(3, 11.4 + i * 3.9, 20, S6, "s1")
    c.save("kr_menu", .4)


def cameras():
    """사진기 앞모습 여덟. 렌즈 통은 입체로 따로 붙인다"""
    kinds = ((14, 8.4, "k2", "s4", 7, 4.6), (13, 8.8, "k1", "k3", 6.6, 5), (14.6, 9.4, "w3", "o4", 7.3, 5), (9, 13, "k2", "s4", 4.5, 9), (12.4, 7.6, "t1", "s4", 6.2, 4.2), (14, 9.6, "k1", "s5", 7, 5.2), (11, 7.4, "r1", "s4", 5.4, 4.2), (13, 9, "w1", "o3", 6.5, 5.4))
    for n, (w, h, skin, top, cx, cy) in enumerate(kinds):
        c = Canvas(w, h, skin, 2830 + n, scale=6); c.specks(0, 0, w, h, int(w * h / 2), 1, 1); c.rect(0, 0, w, 2.2, top); c.rect(0, 0, w, S6, "s6"); c.rect(0, 2.2, w, S6, "k0"); c.rect(0, h - .8, w, .8, top); c.edge(0, 0, w, h, None, "k0", S6)
        if n == 3: c.ring(4.5, 4.4, 2.3, "s5", "k1"); c.ring(4.5, 4.4, 1.3, "b2", "b3"); c.rect(3.6, 3.6, .5, .6, "s6")
        else:
            c.rect(cx - 1.6, .5, 3.2, 1.3, "k1"); c.rect(cx - 1.2, .8, 1., .5, "b4"); c.rect(1, .6, 1.4, 1, "b2"); c.rect(w - 2.6, .6, 1.6, .9, "o4" if n % 2 else "k1")
        c.ring(cx, cy, 2.9 if n != 3 else 2.3, "s3", "k1"); c.save(f"kr_cam{n}", .3)
    c = Canvas(6, 6, None, 2840, scale=6); c.ring(3, 3, 2.9, "s4", "k1"); c.ring(3, 3, 2.1, "k2", "t1"); c.ring(3, 3, 1.3, "b2", "t2"); c.rect(1.9, 1.7, .7, .9, "s6"); c.rect(3.5, 3.6, .5, .4, "v4"); c.save("kr_eye", .3)
    c = Canvas(8, 8, "k1", 2841, scale=6); [c.rect(0, y, 8, S6 * 2, "k3") for y in np.arange(0, 8, .7)]; c.rect(0, 6.6, 8, .6, "s4"); c.save("kr_barrel", .3)
    c = Canvas(6, 4, "s6", 2842, scale=6); c.edge(0, 0, 6, 4, None, "s4", S6); c.text("一五〇〇", 3, 2, 1.5, "r2", None, "min"); c.save("kr_tag", .4)
    c = Canvas(20, 16, None, 2843, scale=6)                                                # 색색의 필름 상자
    for j in range(4):
        for i in range(5): k = c.d.choice(["r3", "o4", "g3", "b3", "s6", "o3", "t3"]); x, y = i * 4, j * 4; c.rect(x, y, 3.9, 3.9, k); c.rect(x, y + 1.2, 3.9, 1.3, c.d.choice(["s6", "k1", "o5"])); c.edge(x, y, 3.9, 3.9, None, "k0", S6)
    c.save("kr_film", .5)


def prints():
    """벽에 건 사진과 현상 접시 속 인화지. 풍경은 모두 이 마을을 흑백으로 그린 것이다"""
    def view(c, n, x, y, w, h, tone="s"):
        g = lambda v: f"{tone}{max(0, min(6, v))}"
        c.rect(x, y, w, h, g(5)); c.fade(x, y, w, h * .5, -1, .7, .0)
        if n == 0: [c.a.__setitem__(m, STEP[g(v)]) for m, v in ((shape(c, [(x, y + h * .6), (x + w * .4, y + h * .3), (x + w, y + h * .62), (x + w, y + h), (x, y + h)]), 3), (shape(c, [(x + w * .35, y + h), (x + w * .5, y + h * .55), (x + w * .56, y + h * .55), (x + w * .8, y + h)]), 5), (shape(c, [(x, y + h), (x, y + h * .45), (x + w * .3, y + h * .55), (x + w * .3, y + h)]), 1))]
        elif n == 1: c.rect(x, y + h * .55, w, h * .45, g(4)); [c.rect(x + c.d.uniform(0, w * .8), y + c.d.uniform(h * .6, h * .95), c.d.uniform(1, 4), S6 * 2, g(6)) for _ in range(14)]; m = shape(c, [(x + w * .3, y + h * .62), (x + w * .7, y + h * .62), (x + w * .62, y + h * .74), (x + w * .36, y + h * .74)]); c.a[m] = STEP[g(1)]; c.rect(x + w * .48, y + h * .3, S6 * 2, h * .34, g(1))
        elif n == 2: c.ring(x + w * .5, y + h * .42, min(w, h) * .2, g(5), g(5)); m = shape(c, [(x + w * .2, y + h), (x + w * .3, y + h * .68), (x + w * .7, y + h * .68), (x + w * .8, y + h)]); c.a[m] = STEP[g(2)]; m = shape(c, [(x + w * .28, y + h * .4), (x + w * .36, y + h * .16), (x + w * .64, y + h * .16), (x + w * .72, y + h * .4), (x + w * .6, y + h * .28), (x + w * .4, y + h * .28)]); c.a[m] = STEP[g(1)]
        elif n == 3: [c.rect(x + w * (.1 + i * .22), y + h * .2, w * .05, h * .8, g(1)) for i in range(4)]; c.rect(x, y + h * .2, w, h * .07, g(1)); c.rect(x, y + h * .76, w, h * .24, g(2)); [c.rect(x, y + h * q, w, S6, g(5)) for q in (.82, .9)]
        else: c.ring(x + w * .5, y + h * .6, min(w, h) * .26, g(2), g(2)); m = shape(c, [(x + w * .3, y + h * .5), (x + w * .34, y + h * .2), (x + w * .46, y + h * .38)]) | shape(c, [(x + w * .7, y + h * .5), (x + w * .66, y + h * .2), (x + w * .54, y + h * .38)]); c.a[m] = STEP[g(2)]; [c.rect(x + w * q, y + h * .55, w * .06, h * .06, g(6)) for q in (.4, .55)]
    for n in range(5):
        w, h = ((16, 12), (18, 13), (12, 15), (17, 12), (12, 12))[n]; c = Canvas(w, h, "w1", 2850 + n, scale=6); c.edge(0, 0, w, h, "w4", "k0", S6 * 3); c.rect(.8, .8, w - 1.6, h - 1.6, "s6"); view(c, n, 2, 2, w - 4, h - 4); c.save(f"kr_photo{n}", .3)
        c = Canvas(6, 7.6, "s6", 2860 + n, scale=6); view(c, n, .5, .5, 5, 5.6); c.save(f"kr_print{n}", .3)      # 집게로 널어 둔 사진
    for k in range(7):                                                                     # 붉은 등 아래 접시 속에서 떠오르는 상
        c = Canvas(11, 8.4, "p2", 2870, scale=6); view(c, 0, .6, .6, 9.8, 7.2, "s"); lut = {f"s{i}": ("k1", "r0", "r1", "p0", "p1", "p2", "p2")[min(6, max(i, 6 - k))] for i in range(7)}
        for a, b in lut.items(): c.a[c.a == STEP[a]] = 200 + "s0 s1 s2 s3 s4 s5 s6".split().index(a)
        for a, b in lut.items(): c.a[c.a == 200 + "s0 s1 s2 s3 s4 s5 s6".split().index(a)] = STEP[b]
        c.save(f"kr_dev{k}", .3)


def goods():
    c = Canvas(14, 9, None, 2880); c.turned(7, 0, [(0, .6), (1.4, .8), (1.6, 2.2), (4.6, 6.4), (5.2, 6.6)], "t", 2); c.ring(7, 5.8, 2., "o5", "o5", 235); c.save("kr_lamp", .3)
    for n, k in enumerate(("s6", "t3", "r2", "o4")): c = Canvas(12, 8, k, 2881 + n, scale=6); c.rect(0, .5, 12, .5, "o4"); [c.shift(x, 0, 1.2, 8, -1) for x in (8, 9.4)]; c.rect(2, 0, .6, 8, "s6"); c.rect(0, 7.4, 12, .6, f"{k[0]}{max(0, int(k[1]) - 2)}"); c.save(f"kr_cup{n}", .3)
    c = Canvas(12, 14, "w1", 2886, scale=6); [c.ring(c.d.uniform(0, 12), c.d.uniform(4, 14), .5, "w2", c.d.choice(["w1", "w2", "k1"])) for _ in range(200)]; c.rect(0, 0, 12, 3.4, "s4"); c.rect(1, 0, 1, 14, "s6"); c.rect(3.4, 7, 5, 3.6, "s6"); c.rect(4.2, 8.4, 3.4, S6 * 2, "k1"); c.save("kr_beans", .3)
    c = Canvas(24, 14, "w2", 2887); plank(c, 0, 0, 24, 14, "w", 2, 14, False); c.edge(0, 0, 24, 14, "w4", "k0", T * 2); c.rect(10, 6, 4, 1.2, "o4"); c.save("kr_drawer", .5)
    c = Canvas(24, 16, "o5", 2888, scale=6); c.g[:] = 170                                  # 빛 상자 위의 필름
    for y in (1.4, 6.2, 11): c.rect(1, y, 22, 3.8, "w2", 30); [c.rect(1.4 + i * 1.1, y + q, .5, .4, "o5", 170) for i in range(20) for q in (.2, 3.2)]; [c.rect(1.6 + i * 3.6, y + .9, 3.2, 2, c.d.choice(["o3", "o4", "w4", "o2"]), 90) for i in range(6)]
    c.save("kr_table", .3)
    c = Canvas(30, 11, "t1", 2889); [c.rect(x, 0, T, 11, "t0") for x in np.arange(0, 30, 1)]; [c.text(q, x, 5.6, 7, "s6", None, "min", bold=1) for q, x in (("霧", 9), ("屋", 21))]; c.save("kr_curtain", .4)
    c = Canvas(20, 12, "t2", 2890, scale=6); c.edge(0, 0, 20, 12, "t4", "t0", S6 * 3); c.rect(3, 1.4, 14, 3.4, "k1"); [c.rect(4 + i * 2.6, 1.8, 2, 2.6, "s6") or c.text("〇二五〇〇"[i], 5 + i * 2.6, 3.1, 1.8, "k1", None, "min") for i in range(5)]; [c.ring(4 + i * 2.4, 7.4 + j * 2.2, .7, "s5", "s6") for i in range(6) for j in range(2)]; c.save("kr_till", .4)


# ---- 사람
CM = dict(kettle="b8b4a8", spout="8a867c", box="2a2826", chrome_="b0aca0", lens="1c2428", strap="5a3a26", cup="e4dcc8", tongs="a08a5a", ladle_="8a867c")
def drip(t):
    """주전자를 천천히 돌리며 가는 물줄기를 붓고, 멈추어 부푸는 것을 기다린다"""
    p = keys(t, (0, 0), (.12, 1), (.40, 1), (.48, 0), (.58, 0), (.66, 1), (.88, 1), (.96, 0)); a = 2 * math.pi * t * 6
    def kettle(f, ends, face):
        h = ends[1][0]; b = h + V(-.02, -.02 + .02 * p, .07); f.stack(b + V(0, -.12, .02), b + V(0, .02, .02), [(0, .062, .062), (.7, .055, .055), (1, .03, .03)], "kettle", .2, 4, push=.02); f.limb(b + V(-.05, -.07, .04), b + V(-.12, .02 - .05 * p, .08), .010, .006, "spout", push=.03)
    return dict(hip=(0, .915, 0), lean=.12 + .03 * p, nod=.42, look=.06 * math.sin(a) * p, hands=((-.17, 1.00, .22), (.13 + .02 * math.cos(a) * p, 1.22 + .02 * p, .26 + .02 * math.sin(a) * p)), hold=[kettle], blink=.52 < t < .55)
def peer(t):
    """사진기를 눈에 대고 초점을 맞춘 뒤, 내려서 뒤집어 본다"""
    e = keys(t, (.06, 0), (.18, 1), (.54, 1), (.66, 0)); s = S_(t, 5) * e; r = keys(t, (.68, 0), (.78, 1), (.90, 1), (1., 0))
    def cam(f, ends, face):
        m = (ends[0][0] + ends[1][0]) / 2 + V(0, .02, .01); f.limb(m + V(-.055, 0, 0), m + V(.055, 0, 0), .034, .034, "box", push=.03); f.limb(m + V(-.05, .036, 0), m + V(.05, .036, 0), .012, .012, "chrome_", push=.035); f.limb(m, m + V(0, -.03 * r, .07), .026, .024, "lens", push=.03)
    y = 1.00 + .19 * e
    return dict(sit=1, hip=(0, .60, -.04), feet=((-.11, .30, .22), (.12, .28, .24)), lean=.10 - .04 * e, nod=.34 - .30 * e, look=.10 * s - .1, hands=((-.055, y - .012 + .010 * s, .24 - .04 * e), (.065, y + .02 * r, .24 - .04 * e)), hold=[cam], blink=.60 < t < .63)
def soak(t):
    """붉은 등 아래에서 집게로 인화지를 가만가만 흔든다"""
    s = S_(t, 6) * keys(t, (0, 1), (.62, 1), (.70, 0), (.90, 0), (1., 1))
    def tongs(f, ends, face): h = ends[1][0]; f.limb(h, h + V(-.02, -.10, .10), .008, .005, "tongs", push=.03); f.limb(h + V(.012, 0, 0), h + V(-.005, -.10, .10), .008, .005, "tongs", push=.03)
    return dict(hip=(0, .91, 0), lean=.20 + .02 * s, nod=.46, look=.05 * s, hands=((-.15, .92, .24), (.08 + .035 * s, .97, .28)), hold=[tongs], blink=.74 < t < .77)


CAST = {
    "fogman": dict(colors=C("d6a884", "4a4642", "d8d2c4", "34363e", "241f1e", over="2e4240", **CM), top="shirt", low="pants", over="apron", hair="short", old=1, glasses="8a7a58", seed=191),
    "lensman": dict(colors=C("cf9e7a", "2a221e", "6a5a44", "3a4250", "2a2422", over="55604e", **CM), top="knit", low="pants", over="jacket", hair="short", seed=192),
    "soaker": dict(colors=C("deae8e", "241c1c", "7c8478", "3c3c44", "2a2624", over="3c3a3e", **CM), top="shirt", low="pants", over="apron", hair="bun", fem=True, sleeve="roll", seed=193),
}
CLIPS = {"fogman_drip": ("fogman", drip, 80, 9, 16), "lensman_peer": ("lensman", peer, 80, 8, 16), "soaker_tray": ("soaker", soak, 48, 8, 16)}


def draw(): surfaces(); fronts(); cameras(); prints(); goods()
