"""사진관 柳瀬写真館 의 그림. 빛바랜 푸른 널을 댄 이층집이고 위층 앞이 통째로 비스듬한 유리다. 본편에서는 문을 닫은 가게인데, 여기서는 아직 문을 열던 때의 모습이다.
아래층은 액자가 벽을 메운 대기실, 위층은 유리 지붕 밑의 사진방이다. 찍는 사람과 찍히는 가족은 열두 초에 한 번 같은 때에 멈춘다."""
import math
from functools import partial

import numpy as np
from brush import CLEAR, STEP, Canvas, HUSH
from people import C, S_, V, keys
from ramen import T, plank
from uta import rub

for names, how in (("clap", (.4, 1., .8)), ("trim", (.5, .9, .8)), ("wood", (.4, 1., .95)), ("dark", (.4, .92, .9)), ("lino", (.45, .9, .8)), ("floor", (.4, 1., .9)), ("wall", (.5, .92, .85)), ("ceil", (.5, .9, .8)), ("carpet", (.35, .95, .85)), ("room", (.5, .95, .7)), ("roof", (.45, 1., .8))):
    HUSH["ys_" + names] = how
S6 = 1 / 6


def shell():
    c = Canvas(96, 48, "b4", 3101)                                                        # 겹쳐 댄 널. 물빛 칠이 벗겨져 속이 비친다
    for y in range(0, 48, 6): c.shift(0, y, 96, 1, 1); c.rect(0, y + 5.4, 96, .6, "b1"); [c.shift(c.d.uniform(0, 90), y + c.d.uniform(.6, 5), c.d.uniform(4, 20), T, c.d.choice([-1, 1])) for _ in range(12)]
    for _ in range(70): x, y = c.d.uniform(0, 94), c.d.uniform(0, 47); c.rect(x, y, c.d.uniform(.4, 2.4), T * c.d.choice([1, 1, 2]), c.d.choice(["w4", "w5", "s5"]))
    [c.fade(c.d.uniform(-10, 90), 0, 24, 48, c.d.choice([-1, 1]), .35, .1) for _ in range(7)]; c.drips(0, 0, 96, 16, 24); c.save("ys_clap", .7)
    c = Canvas(48, 48, "s5", 3102); c.specks(0, 0, 48, 48, 60); [c.rect(c.d.uniform(0, 47), c.d.uniform(0, 47), T, c.d.uniform(.4, 3), c.d.choice(["w4", "s3"])) for _ in range(40)]; c.save("ys_trim", .6)
    c = Canvas(96, 48, "w3", 3103); plank(c, 0, 0, 96, 48, "w", 3, 12, False); c.save("ys_wood"); c = Canvas(96, 48, "w2", 3104); plank(c, 0, 0, 96, 48, "w", 2, 12, False); c.save("ys_dark")
    c = Canvas(96, 96, "g2", 3105); [c.rect(x, y, 12, 12, "w5") for x in range(0, 96, 12) for y in range(0, 96, 12) if (x + y) // 12 % 2]; [c.fade(c.d.uniform(-10, 80), c.d.uniform(0, 80), 28, 22, -1, .4, .1) for _ in range(14)]; c.save("ys_lino")
    c = Canvas(96, 96, "w3", 3106); plank(c, 0, 0, 96, 96, "w", 3, 9, False); [rub(c, c.d.uniform(6, 90), c.d.uniform(6, 90), 9, 6, 90, 1) for _ in range(6)]; c.save("ys_floor")
    c = Canvas(96, 96, "o5", 3107); [c.fade(c.d.uniform(-10, 80), c.d.uniform(0, 80), c.d.uniform(20, 44), c.d.uniform(16, 40), c.d.choice([-1, -1, 1]), .5, .1) for _ in range(20)]; [c.px(c.d.uniform(0, 95), c.d.uniform(0, 95), c.d.choice(["w5", "o4", "w6"])) for _ in range(600)]; c.save("ys_wall")
    c = Canvas(96, 96, "s5", 3108); [c.fade(c.d.uniform(-10, 80), c.d.uniform(0, 80), c.d.uniform(20, 44), c.d.uniform(16, 40), c.d.choice([-1, 1]), .5, .1) for _ in range(20)]; [c.px(c.d.uniform(0, 95), c.d.uniform(0, 95), c.d.choice(["s4", "s5", "w5", "w6"])) for _ in range(500)]; c.save("ys_room")
    c = Canvas(64, 64, "w5", 3109); plank(c, 0, 0, 64, 64, "w", 4, 8); c.save("ys_ceil"); c = Canvas(48, 32, "k3", 3110); [c.rect(x, y, 7.6, 7.6, c.d.choice(["k3", "s2", "k2"])) for x in range(0, 48, 8) for y in range(0, 32, 8)]; c.save("ys_roof")
    c = Canvas(64, 48, "r2", 3111); c.edge(0, 0, 64, 48, "o3", "o2", T * 5); c.rect(4, 4, 56, 40, "r1"); c.rect(5, 5, 54, 38, "r2")
    for x in range(10, 60, 11):
        for y in range(10, 44, 9): c.ring(x, y, 3, "o3", None, None, T * 2); c.ring(x, y, 1.1, "b2", "b2"); [c.rect(x + a - .3, y + b - .3, .8, .8, "o4") for a, b in ((4.6, 0), (-4.6, 0), (0, 4), (0, -4))]
    [c.shift(0, y, 64, T, -1) for y in np.arange(0, 48, 1)]; c.save("ys_carpet")
    c = Canvas(16, 16, "k1", 3112); c.specks(0, 0, 16, 16, 24, 1); c.save("ys_iron", .5); c = Canvas(16, 16, "o3", 3113); c.rect(3, 0, 1.4, 16, "o5"); c.rect(10, 0, 2, 16, "o2"); c.save("ys_brass", .5); c = Canvas(24, 24, "k1", 3114); [c.fade(x, 0, 3, 24, 1, .5, .1) for x in range(0, 24, 5)]; c.save("ys_cloth", .6)
    c = Canvas(24, 24, "r1", 3115); [c.fade(x, 0, 3, 24, 1, .7, .2) for x in range(0, 24, 5)]; c.save("ys_velvet", .6); c = Canvas(24, 24, "w2", 3116); c.specks(0, 0, 24, 24, 40); [c.ring(x, y, .7, "w4", "w1") for x in (4, 12, 20) for y in (4, 12, 20)]; c.save("ys_leather", .6); c = Canvas(24, 24, "s6", 3117); c.specks(0, 0, 24, 24, 20); c.save("ys_paper", .5)
    c = Canvas(48, 48, "s6", 3118); [c.fade(x, 0, 4, 48, -1, .6, .3) for x in range(0, 48, 7)]; c.light(0, 0, 48, 48, 60); c.save("ys_blind", .5)      # 유리 밑에 치는 광목. 볕이 비친다


# ---- 사진 속 사람. 바랜 갈색 한 벌로만 그린다
def bust(c, x, y, s, hair="k1", top="w2", kind="", skin="o5"):
    """x, y 는 턱의 자리, s 는 머리 반지름"""
    if "h" in kind: c.ring(x, y - s * 1.15, s * 1.45, "s6", "s4")      # 신부의 솜모자. 얼굴 뒤로 둘러 얼굴을 가리지 않는다
    c.rect(x - s * .4, y - s * .2, s * .8, s * .9, "o4"); c.ring(x, y + s * 2.4, s * 1.9, top, top); c.rect(x - s * 1.9, y + s * 2.4, s * 3.8, 20, top); c.ring(x, y - s * .8, s, skin, skin)
    c.rect(x - s * .5, y - s * .85, S6 * 2, S6 * 2, "k1"); c.rect(x + s * .3, y - s * .85, S6 * 2, S6 * 2, "k1"); c.rect(x - s * .25, y - s * .25, s * .5, S6, "r2")
    c.rect(x - s, y - s * 1.9, s * 2, s * .75, hair); c.rect(x - s * 1.1, y - s * 1.6, s * .3, s * (1.9 if "l" in kind else .9), hair); c.rect(x + s * .8, y - s * 1.6, s * .3, s * (1.9 if "l" in kind else .9), hair)
    if "v" in kind: c.line(x - s * .7, y + s * .5, x, y + s * 1.8, "s6", None, S6 * 3); c.line(x + s * .7, y + s * .5, x, y + s * 1.8, "s6", None, S6 * 3)
    if "h" in kind: c.rect(x - s * 1.0, y - s * 2.2, s * 2., s * .75, "s6"); c.rect(x - s * .25, y - s * .3, s * .5, S6 * 1.5, "r2")      # 모자 앞섶. 앞머리가 조금 보인다
    if "t" in kind: c.rect(x - S6 * 2, y + s * .7, S6 * 4, s * 1.6, "k1")
    if "b" in kind: c.ring(x - s * .9, y - s * 2, s * .4, "r3", "r3"); c.ring(x + s * .9, y - s * 2, s * .4, "r3", "r3")
def portraits():
    F = dict(w="w3", g="o3", k="k1")
    def frame(n, w, h, kind, back, body):
        c = Canvas(w, h, F[kind], 3120 + n, scale=6); c.edge(0, 0, w, h, "o5" if kind == "g" else "w4", "k0", S6 * 3); c.rect(1, 1, w - 2, h - 2, "s6"); m = 2 if w > 9 else 1.6; c.rect(m, m, w - 2 * m, h - 2 * m, back); c.fade(m, m, w - 2 * m, h * .5, -1, .7, 0)
        keep = c.a.copy(); body(c); a = c.a.copy(); c.a = keep; X = slice(round(m * 6), round((h - m) * 6)), slice(round(m * 6), round((w - m) * 6)); c.a[X] = a[X]; c.save(f"ys_photo{n}", .25)
    frame(0, 14, 18, "g", "o3", lambda c: (bust(c, 5.4, 8.6, 1.5, top="k1", kind="v"), bust(c, 9, 9.6, 1.4, top="s6", kind="h")))                             # 혼례
    frame(1, 10, 12, "w", "w5", lambda c: (c.ring(5, 7.6, 3.4, "s6", "s6"), bust(c, 5, 6.6, 1.5, "w2", "s6")))                                             # 백일
    frame(2, 11, 15, "g", "o4", lambda c: bust(c, 5.5, 7.6, 1.6, top="r2", kind="lb"))                                                                       # 일곱 살 나들이옷
    frame(3, 10, 13, "k", "s4", lambda c: bust(c, 5, 6.8, 1.5, top="b1", kind="vlt"))                                                                        # 교복
    frame(4, 10, 13, "w", "w4", lambda c: bust(c, 5, 7., 1.6, "s5", "k2", "v"))                                                                              # 할아버지
    frame(5, 18, 13, "w", "o3", lambda c: (bust(c, 5, 6.4, 1.2, top="k1", kind="vt"), bust(c, 8.6, 6.2, 1.2, top="w3", kind="l"), bust(c, 12.4, 6.6, 1.2, "s5", "k2"), bust(c, 7, 9.4, 1, top="r2", kind="b"), bust(c, 10.6, 9.4, 1, top="b2")))      # 가족
    frame(6, 20, 12, "k", "w5", lambda c: [bust(c, 3 + i * 1.75 + (j % 2) * .8, 4 + j * 2.1, .72, top=("b1", "k1")[j % 2], kind="l" if (i + j) % 3 else "") for j in range(4) for i in range(8)])      # 졸업
    frame(7, 11, 14, "w", "s5", lambda c: (bust(c, 4.2, 7.6, 1.2, "w1", "s6", "l"), bust(c, 7.2, 7.6, 1.2, "w1", "s6", "l")))                             # 쌍둥이
    frame(8, 10, 13, "g", "w3", lambda c: bust(c, 5, 7., 1.6, "s6", "p1", "vl"))                                                                             # 할머니
    frame(9, 15, 11, "w", "b4", lambda c: (c.rect(2, 7.4, 12, 3, "b2"), c.line(4, 7.4, 11, 7.4, "w2", None, 1.4), c.line(7.6, 7, 7.6, 3, "w2", None, .5), c.line(7.6, 3.2, 10.6, 6.6, "s6", None, .6)))      # 바다와 배
    frame(10, 10, 12, "k", "w4", lambda c: (c.ring(5, 6.4, 2, "w5", "w5"), c.rect(2.6, 4, 1.2, 3, "w2"), c.rect(6.2, 4, 1.2, 3, "w2"), c.rect(3.2, 8, 3.6, 4, "w5"), c.rect(4.6, 7, .8, .6, "k0"), c.rect(4, 5.7, .4, .4, "k0"), c.rect(5.6, 5.7, .4, .4, "k0")))      # 개
    frame(11, 11, 14, "g", "o4", lambda c: bust(c, 5.5, 7.4, 1.6, "w1", "s6", "v"))                                                                          # 성인식
    c = Canvas(16, 11, "s6", 3135, scale=6); [bust(c, 2.4 + i * 3.7, 3.4 + j * 5.2, .8, top="k1") or c.rect(4 + i * 3.7, .4, .3, 10.2, "s4") for j in range(2) for i in range(4)]; c.rect(0, 5.3, 16, .3, "s4"); c.save("ys_ident", .2)      # 증명사진


def goods():
    c = Canvas(112, 20, "w1", 3140); plank(c, 0, 0, 112, 20, "w", 1, 20, False); c.edge(0, 0, 112, 20, "o3", "o2", T * 4); [c.text(q, 16 + i * 20, 10, 15, "s6", None, "min", bold=1) for i, q in enumerate("柳瀬写真館")]; c.save("ys_name")
    c = Canvas(16, 46, "s6", 3141); [c.text(q, 8, 4.6 + i * 6, 5, "r2" if i < 3 else "k1", None, "min") for i, q in enumerate("七五三成人婚礼")]; c.edge(0, 0, 16, 46, "w3", "w3", T * 2); c.save("ys_flag", .5)
    c = Canvas(30, 70, None, 3142); c.rect(0, 0, 30, 70, "w3"); c.rect(4, 4, 22, 40, None); plank(c, 4, 48, 22, 18, "w", 3, 7); c.edge(4, 48, 22, 18, "w1", "w5", T * 2); c.edge(0, 0, 30, 70, "w5", "k0", T * 2); c.rect(26.4, 38, 1.8, 6, "o4"); c.save("ys_door")
    c = Canvas(26, 8, None, 3143, scale=6); c.text("御写真", 13, 4, 6, "o5", 150, "min"); c.save("ys_glass", .1); c = Canvas(20, 9, "s6", 3144, scale=6); c.text("撮影中 お静かに", 10, 3, 2.2, "r2", None, "min"); c.text("お二階へどうぞ", 10, 6.4, 1.9, "k1", None, "min"); c.edge(0, 0, 20, 9, "w3", "w3", S6 * 2); c.save("ys_notice", .2)
    # 걸어 내리는 배경 그림. 붓 자국이 남은 바랜 색
    c = Canvas(96, 92, "b5", 3145); [c.rect(0, y, 96, 1, "b4") for y in range(0, 12)]; c.fade(0, 8, 96, 14, -1, .7, 0); c.fade(0, 34, 96, 26, 1, 0, .8)
    for x, y, w in ((26, 24, 13), (62, 15, 10), (76, 38, 15), (34, 46, 9)):      # 붓으로 뭉갠 구름
        for i in range(22): u = c.d.gauss(0, .5); r_ = max(1.2, w * .26 * (1.1 - abs(u))); k = c.d.choice(["s5", "s6", "s6"]); c.ring(x + u * w, y + c.d.uniform(-1.4, 1) * w * .12 - r_ * .3, r_, k, k)
        c.rect(x - w * .9, y + w * .16, w * 1.8, S6 * 3, "b4"); c.fade(x - w, y - 1, w * 2, w * .22, 1, .1, .6)
    for i in range(16): x = i * 6.4; c.ring(x, 58 - 3 * math.sin(i * 1.7), 5 + i % 3, "g4", "g4")      # 먼 숲
    c.fade(0, 48, 96, 12, -1, .5, .1); c.rect(0, 58, 96, 34, "g3"); [c.fade(-2, y, 100, 6, c.d.choice([-1, 1]), .5, .1) for y in range(58, 92, 6)]
    for s_ in (-1, 1):      # 양쪽에서 드리운 가지
        for i in range(120): u = c.d.random() ** 1.6; y = c.d.uniform(-2, 60); x = u * (20 - y * .16); r_ = c.d.uniform(1, 3.2) * (1.1 - u * .5); k = c.d.choice(["g1", "g2", "g2", "g3"]); c.ring(48 - s_ * (48 - x), y, r_, k, k)
        for i in range(90): u = c.d.random(); y = c.d.uniform(-2, 60); x = u * (22 - y * .16); c.rect(48 - s_ * (48 - x), y, c.d.uniform(.6, 1.6), .7, c.d.choice(["g4", "g5", "t4"]))
    c.rect(0, 60, 96, 2.4, "s5"); c.rect(0, 74, 96, 3, "s4"); [c.turned(6 + i * 9.3, 62, [(0, 1.2), (3, 2.2), (7, 2.6), (10, 1), (12, 1.8)], "s", 3.6) for i in range(10)]; c.fade(0, 0, 96, 92, -1, .15, .5); c.save("ys_drop0", .8)
    c = Canvas(96, 92, "s4", 3146); yy, xx = np.mgrid[0:c.a.shape[0], 0:c.a.shape[1]]; d = np.hypot(xx / 3 - 48, (yy / 3 - 40) * 1.1)
    for r, k in ((60, "s3"), (44, "s4"), (30, "s5")): c.a[d < r] = STEP[k]
    [c.fade(c.d.uniform(-10, 90), c.d.uniform(0, 80), 34, 24, c.d.choice([1, -1]), .5, .1) for _ in range(30)]; c.save("ys_drop1", .9)
    c = Canvas(26, 20, "w3", 3147); c.edge(0, 0, 26, 20, "w5", "k0", T * 2); c.rect(2, 2, 22, 16, "w2"); c.edge(2, 2, 22, 16, "k0", "w4", T * 2); c.save("ys_panel"); c = Canvas(18, 12, "s6", 3148, scale=6)
    for i in range(6):
        for j in range(3): c.rect(.3 + i * 3, .3 + j * 4, 2.7, 3.6, c.d.choice(["o5", "o4", "w6"])); c.rect(.6 + i * 3, .6 + j * 4, 2.1, .8, "r2"); c.line(.7 + i * 3, 2 + j * 4, 2.4 + i * 3, 2 + j * 4, "k2", None, S6)
    c.save("ys_dpe", .3)
    c = Canvas(16, 16, "w2", 3149, scale=6); c.edge(0, 0, 16, 16, "w4", "k0", S6 * 3); c.ring(8, 8, 3.8, "o3", "k0", None, .8); c.ring(8, 8, 2.6, "b1", "b1"); c.ring(7, 7, .8, "b5", "b5"); c.ring(8, 8, 5.2, "o2", None, None, .4); [c.ring(x, y, .4, "o4", "o4") for x in (1.6, 14.4) for y in (1.6, 14.4)]; c.save("ys_lens", .3)
    c = Canvas(16, 16, "k1", 3150); [c.rect(0, y, 16, .8, "k3") or c.rect(0, y + 1, 16, .6, "k0") for y in np.arange(0, 16, 2)]; c.save("ys_bellows", .3); c = Canvas(16, 16, "b2", 3151, scale=6); c.rect(0, 0, 16, 16, "w3"); c.rect(1.4, 1.4, 13.2, 13.2, "s5", 60); c.fade(2, 2, 12, 12, -1, .5, 0); c.save("ys_ground", .2)
    for n, (a, b, d) in enumerate((("r2", "o5", "r4"), ("b1", "s6", "b3"), ("p2", "o5", "p4"))):      # 빌려 입는 나들이옷
        c = Canvas(40, 44, None, 3152 + n); c.rect(0, 2, 40, 20, a); c.rect(11, 0, 18, 44, a); c.line(20, 0, 15, 12, b, None, 1.4); c.line(20, 0, 25, 12, b, None, 1.4); c.rect(11, 17, 18, 5, "o4"); c.rect(11, 19, 18, 1, b)
        for _ in range(46):
            x, y = c.d.uniform(1, 39), c.d.uniform(2, 43)
            if y < 21 or 12 < x < 28: c.ring(x, y, c.d.uniform(.6, 1.6), d, b if c.d.random() < .5 else d)
        k = np.ones(c.a.shape, bool); k[6:66, :] = False; k[:, 33:87] = False; c.a[k] = CLEAR; c.fade(0, 0, 40, 44, -1, .1, .5); c.save(f"ys_robe{n}")
    c = Canvas(20, 14, "r1", 3156); c.edge(0, 0, 20, 14, "o3", "o2", T * 2); c.text("写真帖", 10, 7, 4.4, "o4", None, "min"); c.save("ys_album", .4); c = Canvas(14, 14, None, 3157, scale=6); c.ring(7, 7, 6.6, "w3", "s6", None, 1.); [c.rect(7 + math.sin(a) * 4.8 - .2, 7 - math.cos(a) * 4.8 - .2, .5, .5, "k1") for a in np.arange(0, math.tau, math.tau / 12)]; c.line(7, 7, 4.6, 5, "k0", None, .5); c.line(7, 7, 8, 2.8, "k0", None, .35); c.save("ys_clock", .2)
    c = Canvas(12, 12, None, 3161, scale=6); c.ring(6, 6, 5.9, "k0", "k0"); c.ring(6, 6, 4.2, "b1", "b1"); c.ring(4.4, 4.4, 1.3, "b5", "b5"); c.save("ys_eye", .1); c = Canvas(12, 12, None, 3158); c.ring(6, 6, 5.9, "s6", "s6"); c.light(1, 1, 10, 10, 150); c.save("ys_flash", .1); c = Canvas(14, 8, "o5", 3159, scale=6); c.light(0, 0, 14, 8, 80); [c.rect(x, 0, S6, 8, "w5", 50) for x in np.arange(0, 14, 1.4)]; c.rect(0, 0, 14, .5, "o3"); c.rect(0, 7.5, 14, .5, "o3"); c.save("ys_shade", .2)
    c = Canvas(12, 14, None, 3160); c.ring(6, 4, 3, "w4", "w4"); c.ring(3.4, 1.8, 1.4, "w3", "w4"); c.ring(8.6, 1.8, 1.4, "w3", "w4"); c.ring(6, 9.6, 4, "w4", "w4"); c.ring(6, 9.8, 2.2, "w5", "w5"); c.rect(4.6, 3.4, .8, .8, "k0"); c.rect(6.8, 3.4, .8, .8, "k0"); c.rect(5.6, 5, 1, .7, "k0"); c.save("ys_bear", .4)


# ---- 사람. 열두 초 한 바퀴: 0.70 에 불이 번쩍인다(Studio.gd 의 FLASH)
def bulb(f, ends, face): h = ends[1][0]; f.limb(h + V(0, -.01, .02), h + V(0, .02, .02), .024, .024, "rubber", push=.03); f.limb(h + V(0, -.02, .02), h + V(-.10, -.34, .16), .005, .005, "rubber")
def hood(f, ends, face): f.stack(face(0, -.5, .0), face(0, 1.12, .02), [(0, .26, .20), (.4, .20, .20), (.8, .15, .17), (1, .07, .08)], "veil", .5, 4, push=.02); f.limb(face(0, .5, .05), face(0, .35, .05) + V(0, -.03, .30), .19, .23, "veil", push=.02)
def shoot(t):
    """검은 천을 쓰고 초점을 맞춘 뒤, 나와서 가족을 보며 손을 든다. 하나, 둘, 셋에 고무공을 쥔다"""
    u = keys(t, (0, 0), (.06, 0), (.13, 1), (.36, 1), (.43, 0)); up = keys(t, (0, 0), (.48, 0), (.55, 1), (.68, 1), (.76, 0)); n = keys(t, (0, 0), (.76, 0), (.80, 1), (.84, 0), (.88, 1), (.93, 0)); q = abs(S_(t, 25)) * (.56 < t < .68)
    return dict(hip=(.01 * S_(t, 2), .905 - .05 * u, -.10 * u), lean=.06 + .50 * u + .20 * n, nod=.08 + .10 * u + .20 * n, look=-.1 * up, hands=(tuple(V(-.24, .84, .08) * (1 - max(u, up)) + V(-.14, 1.16, .42) * u + V(-.20, 1.52 + .03 * q, .22) * up), (.18, 1.04 + .02 * (.685 < t < .72), .24)), hold=[bulb] + ([hood] if .10 < t < .40 else []), mouth=1 if .5 < t < .68 and int(t * 60) % 2 or n > .4 else 0, blink=.80 < t < .83, pole=(.8, -.6, -.3))
def still(t): return keys(t, (0, 0), (.50, 0), (.56, 1), (.72, 1), (.78, 0))
def stand(t, way=1, o=0.):
    """가족 가운데 선 사람. 옷깃을 여미고 옆을 보다가, 찍을 때는 숨을 멈추고 앞을 본다"""
    s = still(t); q = (t + o) % 1; g = keys(q, (0, 0), (.10, 0), (.20, 1), (.32, 1), (.42, 0)) * (1 - s); a = 1 - s
    return dict(hip=(.014 * S_(t, 1, o) * a, .915, 0), lean=.02 * a, nod=.06 + .10 * g, look=.55 * way * a * max(0, S_(q, 1.0)), hands=(tuple(V(-.20, .84, .08) * (1 - g) + V(-.05, 1.24, .20) * g), (.20, .84, .08)), mouth=1 if .80 < t < .92 and int(t * 60) % 3 == 0 else 0, blink=.73 < t < .76 or .30 < q < .33)
def sit(t):
    """앞에 앉은 할머니. 무릎의 손을 고쳐 모으고 손주를 다독인다"""
    s = still(t); g = keys(t, (0, 0), (.10, 0), (.20, 1), (.38, 1), (.46, 0)); return dict(sit=1, hip=(0, .48, -.05), feet=((-.09, .075, .26), (.09, .075, .26)), lean=.06 - .03 * s, nod=.12 - .08 * s + .06 * g, look=.7 * g, hands=(tuple(V(-.05, .60, .24)), tuple(V(.05, .61, .24) * (1 - g) + V(.34, .78, .16) * g)), blink=.73 < t < .77, mouth=1 if .80 < t < .95 and int(t * 48) % 3 else 0, pole=(.8, -.7, -.2))
def fidget(t):
    """가만히 못 있는 아이. 발을 구르고 뒤를 돌아보다가, 셋에 맞춰 차렷한다"""
    s = still(t); a = 1 - s; b = S_(t, 9) * a; return dict(hip=(.05 * S_(t, 3) * a, .90 + .015 * abs(b), 0), side=.10 * S_(t, 3) * a, twist=.5 * S_(t, 2) * a, look=.6 * S_(t, 2, .1) * a, nod=.04, feet=((-.07, .075 + .06 * max(0, b), .02), (.07, .075 + .06 * max(0, -b), .02)), hands=((-.18, .52 + .10 * abs(b) * a, .06), (.18, .52 + .24 * a * max(0, S_(t, 4)), .08)), mouth=2 if .78 < t < .92 else 1 if a > .5 and int(t * 30) % 3 == 0 else 0, blink=.72 < t < .74)
def snip(t):
    """재단기로 증명사진을 한 장씩 자르고, 봉투에 넣어 이름을 적는다"""
    k = (t * 4) % 1; c = keys(k, (0, 0), (.2, 1), (.5, 0)) * (t < .55); w = .60 < t < .9
    return dict(hip=(.0, .905, 0), lean=.16, nod=.42 - .20 * (t > .93), look=-.15, hands=((-.10, 1.00, .34), (.20 - .10 * w + .012 * S_(t, 26) * w, 1.02 + .20 * c, .32)), hold=[lambda f, ends, face: f.stack(ends[0][0] + V(.05, .0, .04), ends[0][0] + V(.05, .012, .04), [(0, .06, .05), (1, .06, .05)], "print", push=.02)], blink=.93 < t < .96, pole=(.8, -.6, -.3))
def wait(t):
    """발이 바닥에 안 닿는 의자에 앉아 사진첩을 넘긴다. 다리를 흔들다가 문 쪽을 한참 본다"""
    g = keys(t, (0, 0), (.42, 0), (.50, 1), (.78, 1), (.86, 0)); s = S_(t, 7) * (1 - g); p = keys(t, (0, 0), (.16, 0), (.22, 1), (.28, 0)); return dict(sit=1, hip=(0, .48, -.06), feet=((-.07, .20, .22 + .07 * s), (.07, .20, .22 - .07 * s)), lean=.10 - .06 * g, nod=.50 - .46 * g, look=.95 * g, hands=((-.10, .62, .22), (.12 - .16 * p, .63 + .06 * p, .22)), hold=[lambda f, ends, face: f.stack(V(0, .60, .24), V(0, .625, .25), [(0, .13, .09), (1, .13, .09)], "print", push=.0)], blink=.60 < t < .62 or .24 < t < .26, pole=(.6, -.7, -.2))
def admire(t):
    """벽의 옛 사진을 하나씩 짚어 가며 본다"""
    p = keys(t, (0, 0), (.30, 0), (.40, 1), (.62, 1), (.72, 0)); return dict(hip=(.02 * S_(t), .915, 0), lean=.04 + .06 * p, nod=.02 - .10 * S_(t), look=.35 * S_(t, 1, .2), hands=((-.10, .86, -.16), tuple(V(.12, .87, -.16) * (1 - p) + V(.14, 1.36, .40) * p)), blink=.5 < t < .53, mouth=1 if .44 < t < .50 else 0, pole=(.9, -.4, -.5))


YS = dict(rubber="3a2420", veil="1e1a20", **{"print": "e6dcc6"})
CAST = {
    "yanase": dict(colors=C("cfa07c", "c4beb6", "e2dccc", "3e3c40", "2a2424", over="5a4a3c", **YS), top="shirt", low="pants", over="jacket", hair="short", old=1, glasses="3a3230", seed=311),
    "papa": dict(colors=C("d49e78", "241e20", "e4e2da", "2c3040", "221c1c", over="2e3446", **YS), top="shirt", low="pants", over="jacket", hair="side", seed=312),
    "mama": dict(colors=C("e8b898", "2c2022", "e6dcc8", "8a5a62", "4a3432", over="a87278", **YS), top="knit", low="pants", over="jacket", hair="bun", fem=True, tall=.94, seed=313),
    "st_nana": dict(colors=C("dcaa88", "b8b2ae", "6a5a74", "4e4658", "3a2e2c", over="7a6a84", **YS), top="knit", low="pants", over="jacket", hair="bun", fem=True, old=1, tall=.90, seed=314),
    "tot": dict(colors=C("eebf9e", "2a2020", "b0483c", "34405a", "4a342e", **YS), top="knit", low="pants", hair="mess", tall=.62, fat=.78, shoulder=.86, face="round", seed=315),
    "clip": dict(colors=C("e2b090", "3a2a26", "c8ccc4", "4a4650", "3a2e2c", over="6a7a6e", trim="d8d0bc", **YS), top="shirt", low="pants", over="apron", hair="bob", fem=True, sleeve="roll", tall=.95, seed=316),
    "waiter": dict(colors=C("ecbd9c", "2a2226", "d8dade", "3a4664", "3a2e2e", over="4a6278", **YS), top="shirt", low="pants", over="jacket", hair="long", fem=True, tall=.74, fat=.88, seed=317),
    "caller2": dict(colors=C("d29a76", "8a8480", "a89a80", "44424a", "2e2826", over="5a5244", **YS), top="knit", low="pants", over="jacket", hair="side", old=1, seed=318),
}
CLIPS = {"yanase_shoot": ("yanase", shoot, 96, 8, 16, 140), "papa_pose": ("papa", stand, 48, 4, 16), "mama_pose": ("mama", partial(stand, way=-1, o=.3), 48, 4, 16), "nana_pose": ("st_nana", sit, 48, 4, 16), "tot_pose": ("tot", fidget, 96, 8, 16), "clip_snip": ("clip", snip, 72, 9, 16), "waiter_wait": ("waiter", wait, 80, 8, 16), "caller2_admire": ("caller2", admire, 56, 6, 16)}


def draw(): shell(); portraits(); goods()
