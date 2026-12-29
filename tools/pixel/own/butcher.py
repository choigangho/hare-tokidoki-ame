"""정육점 夕霜精肉店 과 이층 스키야키집의 그림. 아래는 흰 타일을 붙인 가게라 길가에서 고로케를 튀기고, 위는 난간을 두른 나무집이라 상마다 전골이 끓는다.
고로케를 싸서 건네는 사람과 받는 손님은 같은 때에 돈다(여덟 초). 위층 손님의 웃고 부딪치는 몸짓은 꼬치구이집의 것을 다른 사람에게 입혔다."""
import math
from functools import partial

import numpy as np
from brush import CLEAR, STEP, Canvas, HUSH
from own.clock import keep, shape
from own.skewer import CHAIR, REST, beer, call, chat, cheer, elbow, laugh, mix, pour, serve
from own.studio import S6
from people import C, S_, V, keys
from ramen import T, plank
from uta import rub

for names, how in (("tile", (.35, 1., .8)), ("wood", (.4, 1., .95)), ("dark", (.4, .92, .9)), ("floor", (.5, .9, .8)), ("plank", (.4, 1., .9)), ("wall", (.5, .95, .85)), ("ceil", (.45, .9, .9)), ("roof", (.4, 1., .8)), ("room", (.45, .95, .85))):
    HUSH["fs_" + names] = how


def shell():
    c = Canvas(96, 96, "s6", 3301)                                                        # 흰 타일. 한 장이 네 치. 이가 빠지고 누레졌다
    for x in range(0, 96, 6):
        for y in range(0, 96, 6): c.rect(x, y, 6, 6, c.d.choice(["s6", "s6", "s6", "w6", "s5"])); c.rect(x, y, 6, T, "s3"); c.rect(x, y, T, 6, "s3"); c.rect(x + T, y + T, 5, T, "s6")
    for _ in range(9): x, y = c.d.randrange(16) * 6, c.d.randrange(16) * 6; c.line(x + 1, y + c.d.uniform(1, 5), x + 5, y + c.d.uniform(1, 5), "k3", None, T)
    c.drips(0, 0, 96, 14, 8); c.save("fs_tile", .5)
    c = Canvas(96, 24, "b2", 3302)
    for x in range(0, 96, 6):
        for y in range(0, 24, 6): c.rect(x, y, 6, 6, c.d.choice(["b2", "b2", "b1", "b3"])); c.rect(x, y, 6, T, "k2"); c.rect(x, y, T, 6, "k2"); c.rect(x + 1, y + 1, 2, T, "b4")
    c.save("fs_blue", .5)
    c = Canvas(96, 48, "w3", 3303); plank(c, 0, 0, 96, 48, "w", 3, 12, False); c.save("fs_wood"); c = Canvas(96, 48, "w2", 3304); plank(c, 0, 0, 96, 48, "w", 2, 8, False); c.drips(0, 0, 96, 14, 20); c.save("fs_dark")
    c = Canvas(96, 96, "s3", 3305)                                                        # 물 뿌려 씻는 바닥: 작은 여섯모 타일
    for j in range(32):
        for i in range(24): x, y = i * 4 + (j % 2) * 2, j * 3; k = c.d.choice(["s3", "s3", "s4", "k3"]); c.rect(x + .6, y, 2.8, 2.7, k); c.rect(x + .2, y + .7, 3.6, 1.3, k)
    [c.fade(c.d.uniform(-10, 80), c.d.uniform(0, 80), 30, 20, -1, .5, .1) for _ in range(12)]; c.save("fs_floor")
    c = Canvas(96, 96, "w3", 3306); plank(c, 0, 0, 96, 96, "w", 3, 9, False); [rub(c, c.d.uniform(6, 90), c.d.uniform(6, 90), 9, 6, 90, 1) for _ in range(6)]; c.save("fs_plank")
    c = Canvas(96, 96, "o2", 3307)                                                        # 붉은 흙을 섞은 모래벽. 스키야키집의 빛깔
    for _ in range(18): c.fade(c.d.uniform(-10, 80), c.d.uniform(0, 80), c.d.uniform(20, 44), c.d.uniform(16, 40), c.d.choice([-1, 1]), .5, .1)
    [c.px(c.d.uniform(0, 95), c.d.uniform(0, 95), c.d.choice(["o1", "o3", "w4", "r2"])) for _ in range(1100)]; c.save("fs_room")
    c = Canvas(64, 64, "w4", 3308); plank(c, 0, 0, 64, 64, "w", 3, 16); [c.rect(0, y, 64, 1.4, "w2") for y in range(0, 64, 16)]; c.save("fs_ceil"); c = Canvas(48, 32, "k2", 3309)
    for x in range(0, 48, 8):
        for y in range(0, 32, 8): c.rect(x, y, 8, 8, f"s{c.d.choice([2, 2, 1])}"); c.rect(x + 5, y, 3, 8, "s3"); c.rect(x + 6, y, T, 8, "s5"); c.rect(x, y + 7, 8, 1, "k0")
    c.save("fs_roof")
    c = Canvas(28, 44, "s6", 3310); c.light(0, 0, 28, 44, 44)                             # 장지
    for x in (0, 9, 18.2, 27): c.rect(x, 0, 1, 44, "w3", 0)
    for y in np.arange(0, 44, 7): c.rect(0, y, 28, .8, "w3", 0)
    c.rect(0, 35, 28, 9, "w3", 0); c.rect(0, 35, 28, T, "w5", 0); c.save("fs_shoji")
    c = Canvas(28, 70, None, 3311); c.rect(0, 0, 28, 70, "w3"); c.rect(3, 3, 22, 26, None); c.rect(3, 31, 22, 17, None); plank(c, 3, 51, 22, 16, "w", 3, 7); c.edge(3, 51, 22, 16, "w1", "w5", T * 2); c.edge(0, 0, 28, 70, "w5", "k0", T * 2); c.rect(1, 34, 1.4, 7, "o4"); c.save("fs_door")
    c = Canvas(16, 16, "s5", 3312); [c.shift(c.d.uniform(0, 12), c.d.uniform(0, 15), c.d.uniform(2, 6), T, c.d.choice([1, -1])) for _ in range(24)]; c.save("fs_steel", .5); c = Canvas(16, 16, "k1", 3313); c.specks(0, 0, 16, 16, 24, 1); c.save("fs_iron", .5); c = Canvas(16, 16, "o3", 3314); c.rect(3, 0, 1.4, 16, "o5"); c.rect(10, 0, 2, 16, "o2"); c.save("fs_brass", .5); c = Canvas(16, 16, "s6", 3315); c.save("fs_white", .5)


def meat():
    def slab_(name, seed, a, b, fat, w=16, h=12):
        """마블링이 든 살. a 살빛, b 짙은 살, fat 기름이 낀 정도"""
        c = Canvas(w, h, a, seed, scale=6); [c.fade(c.d.uniform(-2, w), c.d.uniform(-2, h), 6, 5, -1, .5, .1) for _ in range(5)]
        for _ in range(int(fat * w * h * .32)):
            x, y = c.d.uniform(0, w), c.d.uniform(0, h); q = c.d.uniform(-.6, .6)
            for i in range(c.d.randrange(3, 11)): c.rect(x + i * S6 * 1.6, y + i * q * .3 + c.d.uniform(-.1, .1), S6 * 2, S6 * c.d.choice([1, 1, 2]), c.d.choice(["o6", "s6", "w6"]))
        [c.rect(c.d.uniform(0, w), c.d.uniform(0, h), S6 * 2, S6, b) for _ in range(30)]; c.save(name, .3)
    slab_("fs_beef", 3320, "r3", "r2", .9); slab_("fs_lean", 3321, "r2", "r1", .22); slab_("fs_pork", 3322, "p4", "r4", .5); slab_("fs_fat", 3323, "w6", "o5", .1)
    c = Canvas(20, 15, "s6", 3324, scale=6)                                               # 접시에 겹쳐 편 전골 고기
    c.rect(0, 0, 20, 15, "b1"); c.edge(0, 0, 20, 15, "b3", "k0", S6 * 3)
    for i in range(6):
        for j in range(2):
            x, y = 1 + i * 3, .9 + j * 6.8; c.rect(x, y, 3.9, 6.3, "r3"); c.rect(x, y, S6 * 3, 6.3, "s6"); [c.rect(x + c.d.uniform(.6, 3.2), y + c.d.uniform(.2, 5.6), c.d.uniform(.3, 1), S6, "o6") for _ in range(16)]; c.rect(x + 3.6, y, S6 * 2, 6.3, "r2")
    c.save("fs_plate", .3)
    c = Canvas(20, 15, "s6", 3325, scale=6); c.rect(0, 0, 20, 15, "b2"); c.edge(0, 0, 20, 15, "b4", "k0", S6 * 3)      # 파·쑥갓·두부·곤약·버섯
    [c.rect(1 + i * 1.5, 1, 1.2, 6, "s6") or c.rect(1 + i * 1.5, 1, 1.2, 2, "g4") for i in range(6)]; [c.rect(10.6 + i * 3, 1.2, 2.7, 2.7, "w6") or c.rect(10.6 + i * 3, 3.5, 2.7, .4, "o4") for i in range(3)]
    for _ in range(90): c.rect(c.d.uniform(1, 9), c.d.uniform(8, 13.6), 1, .4, c.d.choice(["g2", "g3", "g4"]))
    [c.ring(11.6 + i * 2.6, 7, 1.2, "w3", "w2") or c.line(10.8 + i * 2.6, 7, 12.4 + i * 2.6, 7, "o5", None, S6 * 2) for i in range(3)]; [c.line(10.6 + c.d.uniform(0, 6), 9.6 + c.d.uniform(0, 4), 12.6 + c.d.uniform(0, 6), 9.6 + c.d.uniform(0, 4), c.d.choice(["s4", "s5"]), None, S6 * 2) for _ in range(22)]; c.save("fs_greens", .3)
    c = Canvas(18, 18, None, 3326, scale=6); c.ring(9, 9, 8.9, "k1", "w1"); c.ring(9, 9, 8, "o1", "o1")                     # 끓는 냄비 속
    for _ in range(26):
        a, r = c.d.uniform(0, 6.3), 7 * math.sqrt(c.d.random()); x, y = 9 + r * math.cos(a), 9 + r * math.sin(a); k = c.d.randrange(5)
        if k == 0: c.rect(x - 1.2, y - 1.2, 2.4, 2.4, "o4"); c.rect(x - 1.2, y - 1.2, 2.4, S6 * 2, "o5")
        elif k == 1: c.rect(x - 1.4, y - .5, 2.8, 1., "o5"); c.rect(x - 1.4, y - .5, .8, 1., "g3")
        elif k == 2: [c.rect(x + c.d.uniform(-1.2, 1), y + c.d.uniform(-1, 1), 1, .4, c.d.choice(["g2", "g3"])) for _ in range(6)]
        else: c.rect(x - 1.6, y - .8, 3.2, 1.6, c.d.choice(["w3", "r2", "w4"])); [c.rect(x + c.d.uniform(-1.4, 1), y + c.d.uniform(-.7, .5), .6, S6, "o5") for _ in range(5)]
    for _ in range(46): a, r = c.d.uniform(0, 6.3), 7.6 * math.sqrt(c.d.random()); c.ring(9 + r * math.cos(a), 9 + r * math.sin(a), c.d.uniform(.2, .55), "o5", None, None, S6)
    c.ring(9, 9, 8.6, "k2", None, None, .7); c.save("fs_stew", .2)
    c = Canvas(10, 7, None, 3327, scale=6); p = [(1, 1), (5, .3), (9, 1), (9.8, 3.5), (9, 6), (5, 6.8), (1, 6), (.2, 3.5)]; m = shape(c, p); c.a[m] = STEP["o2"]      # 고로케
    [c.rect(c.d.uniform(0, 9.6), c.d.uniform(0, 6.8), S6 * c.d.choice([1, 2]), S6, c.d.choice(["o3", "o4", "w4", "o3", "w3", "o1"])) for _ in range(420)]; c.fade(0, 4, 10, 3, -1, 0, .8); keep(c, p); c.save("fs_croq", .2); c = Canvas(12, 8, "o2", 3328, scale=6); [c.rect(c.d.uniform(0, 12), c.d.uniform(0, 8), S6 * c.d.choice([1, 2]), S6, c.d.choice(["o3", "o4", "w4", "w3", "o1"])) for _ in range(520)]; c.save("fs_crumb", .2)
    c = Canvas(32, 20, "o4", 3329, scale=6); c.light(0, 0, 32, 20, 20)                    # 기름
    for _ in range(220): x, y = c.d.gauss(16, 8), c.d.gauss(10, 5); c.ring(x, y, c.d.uniform(.2, .8), c.d.choice(["o5", "o6", "o3"]), None, None, S6)
    c.save("fs_oil", .2)
    c = Canvas(34, 62, None, 3330)                                                        # 매단 반쪽 소
    p = [(13, 0), (17, 0), (20, 6), (25, 14), (28, 24), (27, 36), (29, 46), (25, 58), (18, 61), (12, 58), (8, 48), (6, 34), (5, 20), (9, 8)]; m = shape(c, p); c.a[m] = STEP["r2"]
    for _ in range(70): x, y = c.d.uniform(4, 28), c.d.uniform(0, 60); c.rect(x, y, c.d.uniform(1, 4), c.d.uniform(1, 5), c.d.choice(["r3", "w6", "o6", "r1", "o5"]))
    [c.line(8 + i * .1, 20 + i * 3, 24, 17 + i * 3, "o5", None, T * 2) for i in range(9)]; keep(c, p); c.save("fs_side", .4)


def goods():
    c = Canvas(112, 19, "s6", 3340); c.rect(0, 0, 112, 19, "w6"); c.edge(0, 0, 112, 19, "r2", "r2", T * 3); [c.text(q, 13 + i * 17, 9.6, 14, "r2" if i < 2 else "k1", None, "min", bold=1) for i, q in enumerate("夕霜精肉店")]; c.text("牛 豚", 98, 6, 5, "k1", None, "min"); c.text("コロッケ", 98, 13, 4.4, "r2", None, "min"); c.drips(0, 0, 112, 6, 10); c.save("fs_name", .4)
    c = Canvas(17, 60, "w1", 3341); plank(c, 0, 0, 17, 60, "w", 1, 17); c.edge(0, 0, 17, 60, "o3", "o2", T * 3); [c.text(q, 8.5, 8 + i * 12, 11, "s6", None, "min", bold=1) for i, q in enumerate("すき焼")]; c.text("夕霜", 8.5, 48, 7, "o5", None, "min"); c.text("二階", 8.5, 55, 5, "s5", None, "min"); c.save("fs_side_sign")
    c = Canvas(30, 17, None, 3342); c.rect(0, 0, 30, 17, "r1"); [c.fade(x, 0, 5, 17, -1, .6, 0, across=True) for x in (0, 10, 20)]; [c.text(q, 5 + i * 10, 8.6, 8, "s6", None, "min", bold=1) for i, q in enumerate("すき焼")]; c.rect(0, 0, 30, 1, "k1"); [c.rect(x - T, 1, T * 2, 16, None) for x in (10, 20)]; c.save("fs_noren", .4)
    for n, (a, b) in enumerate((("コロッケ", "八十円"), ("メンチ", "百五十"), ("ロース", "百瓦"), ("すき焼用", "百瓦"), ("合挽", "百瓦"), ("豚バラ", "百瓦"))):
        c = Canvas(11, 7, "w6", 3343 + n, scale=6); c.edge(0, 0, 11, 7, "r3", "r3", S6 * 2); c.text(a, 5.5, 2.4, 2.4, "k1", None, "min"); c.text(b, 5.5, 5, 2.2, "r2", None, "min"); c.save(f"fs_tag{n}", .1)
    c = Canvas(52, 36, "w6", 3350)                                                        # 소의 부위 그림
    c.edge(0, 0, 52, 36, "w3", "w2", T * 3); body = [(9, 10), (14, 8), (22, 9), (32, 8), (42, 9), (45, 13), (44, 21), (43, 32), (40, 32), (39, 23), (33, 22), (24, 24), (18, 23), (17, 32), (14, 32), (13, 23), (10, 18), (6, 18), (3, 15), (4, 11)]; m = shape(c, body); c.a[m] = STEP["o3"]
    for k, p in (("r3", [(14, 8), (22, 9), (21, 16), (13, 16)]), ("r2", [(22, 9), (32, 8), (32, 14), (21, 15)]), ("o4", [(21, 15), (32, 14), (33, 22), (24, 24), (19, 22)]), ("r4", [(32, 8), (42, 9), (45, 13), (44, 21), (34, 21), (32, 14)])): q = shape(c, p); c.a[q & m] = STEP[k]
    for t, x, y in (("肩", 17, 12), ("ロース", 27, 12), ("バラ", 26.5, 19), ("もも", 39, 15)): c.text(t, x, y, 3.8, "s6", None, "min")
    c.line(4, 11, 2, 8, "k1", None, .7); c.line(7, 10, 7, 7, "k1", None, .7); c.line(45, 12, 48, 22, "k1", None, .6); c.text("牛 一頭 の 図", 26, 4, 3.4, "k1", None, "min"); c.save("fs_chart", .4)
    c = Canvas(34, 62, "w4", 3351); plank(c, 0, 0, 34, 62, "w", 4, 11); c.edge(0, 0, 34, 62, "w6", "w1", T * 3); c.rect(6, 6, 22, 24, None); c.edge(5, 5, 24, 26, "o4", "o2", T * 3); [c.rect(0, y, 10, 2.4, "o3") or c.rect(0, y, 10, T, "o5") for y in (10, 48)]; c.rect(29, 36, 3, 9, "o4"); c.rect(27, 39, 6, 1.4, "o5"); c.save("fs_icebox", .5)      # 나무 냉장고의 문
    c = Canvas(18, 18, None, 3352, scale=6); c.ring(9, 9, 8.8, "k1", "s6"); [c.rect(9 + math.sin(a) * 7.4 - .2, 9 - math.cos(a) * 7.4 - .2, .5, .5, "k1") for a in np.arange(0, math.tau, math.tau / 24)]; c.text("瓩", 9, 13, 2.4, "r2", None, "min"); c.line(9, 9, 13, 4.6, "r3", None, .5); c.ring(9, 9, .9, "k1", "k1"); c.save("fs_dial", .2)
    c = Canvas(30, 40, "k1", 3353, scale=3); c.edge(0, 0, 30, 40, "w3", "w2", T * 4); c.text("本日揚げたて", 15, 5.4, 3.8, "o5", None, "min")      # 칠판
    for i, (a, b) in enumerate((("牛肉コロッケ", "八〇"), ("メンチカツ", "一五〇"), ("ハムカツ", "一二〇"), ("串カツ", "一〇〇"))): c.text(a, 11, 12 + i * 6.6, 2.9, "s6", None, "min"); c.text(b, 24, 12 + i * 6.6, 2.7, "r5" if i else "o5", None, "min"); c.line(3, 15 + i * 6.6, 27, 15 + i * 6.6, "k3", None, T)
    c.save("fs_board", .3)
    for n, (a, b) in enumerate((("すき焼 上", "一人前"), ("すき焼 並", "一人前"), ("追加肉", "一皿"), ("うどん", "〆に"), ("瓶ビール", "大"), ("玉子", "一個"))):
        c = Canvas(7, 24, "w6", 3354 + n); c.fade(0, 0, 7, 24, -1, .5, .1); a = a.replace(" ", ""); s = min(5, 16 / len(a)); [c.text(q, 3.5, 3 + i * s, s * .98, "k1", None, "min") for i, q in enumerate(a)]; c.text(b[:2], 3.5, 20.6, 2.6, "r2", None, "min"); c.save(f"fs_menu{n}", .2)
    c = Canvas(14, 9, None, 3362); c.turned(7, 0, [(0, .6), (1.2, .8), (1.4, 1.8), (2.8, 5.6), (4, 6.6), (4.6, 6.8)], "s", 4); c.ring(7, 6, 2., "o5", "o5", 235); c.save("fs_lamp", .3); c = Canvas(14, 8, "o5", 3363, scale=6); c.light(0, 0, 14, 8, 90); [c.rect(x, 0, S6, 8, "o4", 60) for x in np.arange(0, 14, 1.4)]; c.save("fs_shade", .2)
    c = Canvas(12, 12, "s6", 3364, scale=6); c.ring(6, 6, 5.8, "b2", "s6"); c.ring(6, 6, 3.4, "o4", "o4"); c.ring(6.4, 5.6, 1.7, "o5", "o5"); c.save("fs_egg", .2); c = Canvas(12, 4, "s5", 3365); c.rect(0, 0, 12, 1, "s6"); c.save("fs_gas", .4); c = Canvas(24, 24, "w1", 3366); c.specks(0, 0, 24, 24, 40); c.edge(0, 0, 24, 24, "w3", "k0", T * 2); c.save("fs_pad"); c = Canvas(16, 16, "w6", 3367); [c.shift(c.d.uniform(0, 14), c.d.uniform(0, 15), 4, T, -1) for _ in range(12)]; c.save("fs_paper", .4)
    c = Canvas(64, 30, "w6", 3369)                                                        # 볕에 바랜 줄무늬 차양
    for x in range(0, 64, 16): c.rect(x, 0, 8, 30, "r2"); c.rect(x + 7.4, 0, .6, 30, "r3")
    [c.fade(c.d.uniform(-10, 60), c.d.uniform(-4, 20), 16, 14, -1, .5, .1) for _ in range(8)]; c.drips(0, 0, 64, 26, 40); c.save("fs_awning", .5)
    c = Canvas(40, 26, "w2", 3368); plank(c, 0, 0, 40, 26, "w", 2, 40); c.rect(0, 0, 40, 26, "w1"); c.text("夕霜", 20, 11, 14, "o4", None, "min", bold=1); c.text("二階 すき焼", 20, 22, 4, "s6", None, "min"); c.edge(0, 0, 40, 26, "w4", "k0", T * 3); c.save("fs_plaque")


# ---- 아래층 사람
def scoop(f, ends, face): a, b = ends[1][0], ends[1][0] + V(-.06, -.10, .26); f.limb(a, b, .007, .007, "steel", push=.02); f.stack(b + V(0, -.012, .06), b + V(0, .004, .06), [(0, .085, .085), (1, .09, .09)], "steel", push=.0)
def sticks(f, ends, face):
    h = ends[0][0]
    for o in (-.012, .012): f.limb(h, h + V(.05 + o, -.12, .22), .005, .004, "bamboo", push=.02)
def fry(t):
    """긴 젓가락으로 고로케를 뒤집고, 뜰채로 건져 탁탁 기름을 턴 뒤 옆의 망에 옮긴다"""
    l = keys(t, (0, 0), (.40, 0), (.50, 1), (.72, 1), (.84, 0)); m = keys(t, (0, 0), (.58, 0), (.68, 1), (.76, 1), (.86, 0)); s = abs(S_(t, 16)) * (.48 < t < .58); w = S_(t, 9) * (1 - l)
    return dict(hip=(.03 * m, .905, 0), lean=.18, nod=.44 - .12 * m, look=-.35 * m, twist=.20 * m, hands=((-.16 + .05 * w, 1.10 + .02 * S_(t, 18) * (1 - l), .34), (.14 + .16 * m, 1.10 + .12 * l + .035 * s, .32)), hold=[sticks, scoop], blink=.30 < t < .33 or .88 < t < .91, pole=(.9, -.5, -.3))
def wrapped(p, bite=0):
    def go(f): f.stack(p + V(0, -.05, 0), p + V(0, .03, 0), [(0, .03, .012), (1, .048, .02)], "paper", push=.03); f.stack(p + V(0, .015, 0), p + V(0, .066 - .02 * bite, 0), [(0, .042, .015), (.7, .042, .016), (1, .028, .01)], "croq", push=.035)
    return go
def sell(t):
    """집게로 고로케를 종이에 받아 접고, 창턱 너머로 내민다. 손님이 받으면 고개를 숙인다"""
    g = keys(t, (0, 0), (.38, 0), (.48, 1), (.60, 1), (.68, 0)); r = keys(t, (0, 0), (.05, 0), (.13, 1), (.18, 1), (.26, 0)); b = keys(t, (0, 0), (.70, 0), (.76, 1), (.84, 0)); fold = abs(S_(t, 14)) * (.26 < t < .38); held = .12 < t < .58
    hand = mix(mix((.12, 1.04 + .02 * fold, .26), (.30, 1.06, .34), r), (.0, 1.19, .74), g)
    return dict(hip=(.03 * r, .905, -.02 + .03 * g), lean=.08 + .24 * g + .30 * b, nod=.24 - .20 * g + .30 * b, look=.4 * r, hands=(mix((-.10, 1.04 + .03 * fold, .28), (-.14, 1.02, .24), g), hand), hold=[lambda f, e, face: wrapped(e[1][0] + V(0, .02, .02))(f)] if held else [], mouth=1 if (.44 < t < .56 or .72 < t < .96) and int(t * 60) % 3 else 0, blink=.76 < t < .80, pole=(.9, -.5, -.3))
def buy(t):
    """까치발로 진열장을 들여다보다가 고로케를 받아 호호 불고 한입 문다"""
    u = keys(t, (0, 0), (.42, 0), (.52, 1), (.60, 1), (.70, 0)); e = keys(t, (0, .0), (.72, 0), (.80, 1), (.96, 1), (1, .0)); k = keys(t, (0, 0), (.06, 0), (.14, 1), (.36, 1), (.42, 0)); got = t > .575 or t < .03
    hand = mix(mix((.12, .98, .20), (.0, 1.19, .48), u), (.05, 1.30, .22), e)
    return dict(hip=(.03 * S_(t, 2) * k, .905 + .03 * k, .03 * u), lean=.10 + .14 * u + .10 * k, nod=.20 * k + .16 * e, look=.35 * S_(t, 2) * k, feet=((-.09, .075 + .02 * k, .02), (.11, .075 + .02 * k, -.03)), hands=((-.18, .86, .10), hand), hold=[lambda f, q, face: wrapped(q[1][0] + V(0, .02, .02), t > .9)(f)] if got else [], mouth=2 if .88 < t < .93 else 1 if .80 < t < .87 or t > .94 and int(t * 60) % 2 else 0, blink=.90 < t < .94, pole=(.8, -.6, -.3))
def carve(t):
    """긴 칼을 당겨 고기를 얇게 저미고, 한 장을 들어 종이 위에 편다"""
    k = (t * 3) % 1; s = S_(k, 2) * (k < .55); p = keys(k, (0, 0), (.56, 0), (.68, 1), (.80, 1), (.94, 0)); knife = lambda f, e, face: f.stack(e[1][0] + V(0, -.01, .02), e[1][0] + V(-.10, -.02, .30), [(0, .004, .016), (.2, .004, .03), (.8, .004, .024), (1, .003, .006)], "steel", push=.03)
    return dict(hip=(0, .905, 0), lean=.26, nod=.46, look=-.3 * p, twist=.10 * s, hands=(mix((-.10, 1.01, .34), (-.30, 1.06, .30), p), (.14, 1.03 + .03 * p, .26 + .09 * s)), hold=[knife] + ([lambda f, e, face: f.stack(e[0][0] + V(0, -.12, .03), e[0][0] + V(0, -.01, .03), [(0, .06, .006), (1, .045, .006)], "beefy", push=.03)] if p > .2 and k < .82 else []), blink=.70 < t < .73, pole=(.9, -.5, -.3))
def basket(f, ends, face): a = ends[0][0]; f.stack(a + V(0, -.34, .02), a + V(0, -.12, .02), [(0, .12, .09), (1, .15, .11)], "bamboo", push=-.01); f.limb(a + V(0, -.12, -.08), a, .008, .008, "bamboo"); f.limb(a + V(0, -.12, .10), a, .008, .008, "bamboo")
def pick(t):
    """장바구니를 들고 진열장의 고기를 고른다. 손가락으로 짚어 묻고 고개를 끄덕인다"""
    p = keys(t, (0, 0), (.16, 0), (.26, 1), (.48, 1), (.58, 0)); n = max(0, S_(t, 5)) * (t > .66); return dict(hip=(.02 * S_(t), .905, .02 * p), lean=.10 + .16 * p, nod=.30 + .06 * p - .16 * (t > .60) + .12 * n, look=.25 * S_(t, 1, .3), hands=((-.20, .90, .12), mix((.10, 1.02, .20), (.12 - .06 * S_(t, 2), .98, .44), p)), hold=[basket], mouth=1 if .28 < t < .50 and int(t * 50) % 3 else 0, blink=.56 < t < .60, pole=(.8, -.6, -.3))


# ---- 위층: 전골 상
def bowl(f, a, hot=False): f.stack(a, a + V(0, .035, 0), [(0, .032, .032), (1, .058, .058)], "china", push=.02); f.stack(a + V(0, .030, 0), a + V(0, .038, 0), [(0, .046, .046), (1, .046, .046)], "yolk", push=.02)
def chop(f, h, tip, what=None):
    for o in (0., .014): f.limb(h + V(.03, .07, -.03), tip + V(o, o * .6, 0), .0055, .0045, "bamboo", push=.05)
    if what: f.stack(tip + V(0, -.075, 0), tip + V(0, .012, 0), [(0, .020, .008), (.6, .032, .010), (1, .018, .010)], what, push=.05)
def dip(t, way=0, o=0., low=0.):
    """냄비에서 고기를 건져 푼 달걀에 적시고 먹는다. 뜨거워서 한 번 분다"""
    t = (t + o) % 1; r = keys(t, (0, 0), (.06, 0), (.18, 1), (.26, 1), (.36, 0)); u = keys(t, (0, 0), (.44, 0), (.54, 1), (.70, 1), (.80, 0)); d = abs(S_(t, 9)) * (.36 < t < .45); has = .20 < t < .68
    h = mix(mix((.08, .88 - .02 * d - low, .30), (.06, .98 - low, .44), r), (.10, 1.04 - low, .22), u)
    return dict(CHAIR, lean=.18 + .10 * r - .04 * u, nod=.30 - .10 * r - .14 * u, look=.35 * way * (t > .84), hands=((-.10, .82 + .09 * u - low, .26), h), hold=[lambda f, e, face: (bowl(f, e[0][0] + V(.05, .0, .03)), chop(f, e[1][0], e[1][0] + V(-.09, -.09 + .05 * u, .07 - .02 * u), "cooked" if has else None))], mouth=2 if .64 < t < .70 else 1 if .54 < t < .63 or .72 < t < .92 and int(t * 40) % 2 else 0, blink=.55 < t < .62 or .74 < t < .84)
def tend(t, way=0, o=0.):
    """고기를 한 장씩 펴서 냄비에 넣고 뒤집는, 그 상의 살림꾼. 남의 고기까지 챙긴다"""
    t = (t + o) % 1; k = (t * 2) % 1; r = keys(k, (0, 0), (.10, 1), (.22, 1), (.36, 0), (.52, 0), (.60, 1), (.92, 1), (1, 0)); s = S_(k, 5) * (.60 < k < .92); raw = .16 < k < .56
    return dict(CHAIR, lean=.26, nod=.34, look=.3 * way * (k > .62), side=-.06 * r, hands=((-.18, .80, .30), mix((.0 + .05 * s, .97, .44), (.22, .88, .36), r if k < .5 else 0)), hold=[lambda f, e, face: chop(f, e[1][0], e[1][0] + V(-.05, -.12, .10), "beefy" if raw else None)], mouth=1 if .60 < t < .95 and int(t * 44) % 3 else 0, blink=.44 < k < .50)
def beat(t, way=0, o=0.):
    """그릇에 달걀을 깨 넣고 젓가락으로 빠르게 푼다. 냄비를 들여다보며 침을 삼킨다"""
    t = (t + o) % 1; w = t < .60; s, c = S_(t, 22) * w, math.cos(t * 22 * math.tau) * w; g = keys(t, (0, 0), (.62, 0), (.72, 1), (.94, 1), (1, 0))
    return dict(CHAIR, lean=.16 + .16 * g, nod=.36 - .08 * g, look=.5 * way * keys(t, (0, 0), (.20, 0), (.28, 1), (.48, 1), (.56, 0)), hands=((-.08, .81, .28), (.07 + .018 * s, .88 + .008 * s, .30 + .018 * c)), hold=[lambda f, e, face: (bowl(f, e[0][0] + V(.05, .0, .03)), chop(f, e[1][0], e[1][0] + V(-.05, -.07, .04)))], mouth=2 if .74 < t < .80 else 1 if .28 < t < .48 and int(t * 48) % 3 else 0, blink=.60 < t < .63)
def puff(t, way=0, o=0.):
    """입에 넣은 것이 뜨거워 손부채질을 하고, 찬 맥주로 식힌다"""
    t = (t + o) % 1; w = keys(t, (0, 0), (.06, 1), (.40, 1), (.48, 0)); u = keys(t, (0, 0), (.50, 0), (.60, 1), (.74, 1), (.84, 0)); return dict(CHAIR, lean=.12 - .10 * u - .04 * w, nod=.10 - .16 * w - .26 * u, look=.4 * way * (t > .86), hands=(mix(REST, (-.05 + .05 * S_(t, 18), 1.05, .22), w), mix((.14, .82, .32), (.05, 1.02, .19), u)), hold=[beer], mouth=2 if t < .42 or .60 < t < .74 else 0, blink=.08 < t < .30 or .60 < t < .74)


THING = dict(steel="b8b4ae", bamboo="d8c08a", paper="eee4cc", croq="b0702c", beefy="b04a44", cooked="7a5038", beer="d0922c", foam="f0e8d8", bottle="4a3a24", tray="5a3020", china="d8dce0", yolk="e2a23a")
P = lambda *a, **k: C(*a, **k, **THING)
CAST = {
    "fryman": dict(colors=P("cc9068", "2a2422", "e6e2d8", "3a3c46", "2a2420", over="e0dacb", hat="ece6d8", trim="b0a890"), top="tee", low="pants", over="apron", hat="towel", hair="buzz", sleeve="roll", fat=1.08, belly=.02, seed=401),
    "madam": dict(colors=P("e2b090", "3a2a28", "a8bcc0", "4a4650", "3a2e2c", over="e8e0ce", hat="ece6d8", trim="c0b8a0"), top="shirt", low="pants", over="apron", hat="towel", hair="bun", sleeve="roll", fem=True, tall=.95, fat=1.04, seed=402),
    "bu_pupil": dict(colors=P("e4b48e", "1e1a1c", "e6e4de", "2a3044", "2a2222", over="28304a"), top="shirt", low="pants", over="jacket", hair="short", tall=.92, fat=.94, seed=403),
    "carver": dict(colors=P("c48a64", "9a948e", "e2ded4", "3c3e48", "2a2420", over="d8d2c4", trim="b0a890"), top="shirt", low="pants", over="apron", hair="buzz", old=1, beard=1, sleeve="roll", fat=1.12, belly=.03, seed=404),
    "bu_wife": dict(colors=P("e6b896", "2e2224", "8a6a72", "4a4652", "3a2c2a", over="c8b89a"), top="knit", low="pants", over="jacket", hair="bob", fem=True, tall=.94, seed=405),
    "granpa": dict(colors=P("d09c78", "c0bab4", "6a6e5a", "44424a", "2e2826", over="54503e"), top="shirt", low="pants", over="jacket", hair="short", old=1, glasses="3a3230", tall=.95, seed=411),
    "granma": dict(colors=P("dcac8a", "c4beb8", "7a5a6a", "4a4450", "3a2c2a", scarf="d8ccb0"), top="knit", low="pants", hair="bun", fem=True, old=1, tall=.90, scarf=1, seed=412),
    "son": dict(colors=P("d49e78", "241e20", "c8ccc8", "343844", "221c1c"), top="shirt", low="pants", hair="side", sleeve="roll", fat=1.06, seed=413),
    "bride": dict(colors=P("e8ba9a", "3a2622", "c08a5a", "4a4450", "3a2a2a"), top="knit", low="pants", hair="long", fem=True, tall=.94, seed=414),
    "bu_boy": dict(colors=P("ecbe9c", "241c1e", "4a6a84", "4a4238", "3a2e2a"), top="tee", low="pants", hair="bob", tall=.70, fat=.9, seed=415),
    "clerk2": dict(colors=P("dba482", "2a2226", "dcdcd8", "2e3440", "221c20", over="454a58"), top="shirt", low="pants", over="jacket", hair="short", glasses="2a282c", seed=416),
    "chief": dict(colors=P("cc9270", "6a6460", "e0dcd2", "34363e", "241e20", over="4a4038"), top="shirt", low="pants", over="jacket", hair="side", fat=1.14, belly=.04, seed=417),
    "typist": dict(colors=P("e6b696", "2a1e20", "b8564a", "3a3846", "3a2a2a"), top="knit", low="pants", hair="bun", fem=True, tall=.94, seed=418),
    "driver2": dict(colors=P("c48a62", "2a2422", "5a6a5a", "3e3a3a", "2e2622"), top="tee", low="pants", hair="buzz", beard=1, sleeve="roll", fat=1.12, seed=419),
    "pal": dict(colors=P("d6a07a", "4a3428", "c0a05a", "3a3e4a", "2c2424", over="5a4636"), top="tee", low="pants", over="jacket", hair="mess", seed=420),
    "bu_nurse": dict(colors=P("e8bc9e", "4a3028", "d8d0c4", "4a4a56", "3a2c2c", over="7a8a92"), top="shirt", low="pants", over="jacket", hair="bob", fem=True, tall=.95, seed=421),
    "nakai": dict(colors=P("e4b292", "221a1e", "5a3a4a", "3a3440", "2a2222", over="e8e0ce", trim="c0b090"), top="shirt", low="pants", over="apron", hair="bun", sleeve="roll", fem=True, tall=.95, seed=422),
}
CLIPS = {"fryman_fry": ("fryman", fry, 64, 9, 16, 140), "madam_sell": ("madam", sell, 80, 10, 16, 196), "pupil_buy": ("bu_pupil", buy, 80, 10, 16, 160), "carver_carve": ("carver", carve, 60, 9, 16, 140), "wife_pick": ("bu_wife", pick, 48, 7, 16),
    "granpa_dip": ("granpa", partial(dip, way=1), 48, 7, 16, 140), "granma_beat": ("granma", partial(beat, way=-1), 40, 8, 16), "son_tend": ("son", partial(tend, way=1), 48, 7, 16, 140), "bride_laugh": ("bride", partial(laugh, way=1), 40, 8, 16), "boy_dip": ("bu_boy", partial(dip, way=-1, o=.4, low=.20), 48, 8, 16, 140),
    "clerk2_tend": ("clerk2", partial(tend, way=-1, o=.3), 48, 7, 16, 140), "chief_cheer": ("chief", partial(cheer, way=1), 48, 8, 16, 140), "typist_cheer": ("typist", partial(cheer, way=-1, o=.03), 48, 8, 16, 140), "driver2_puff": ("driver2", partial(puff, way=1), 40, 7, 16), "pal_laugh": ("pal", partial(laugh, way=-1, o=.4), 40, 8, 16), "nurse_dip": ("bu_nurse", partial(dip, way=1, o=.7), 48, 7, 16, 140),
    "chief_pour": ("chief", partial(pour, way=-1), 44, 7, 16), "typist_chat": ("typist", partial(chat, way=1, o=.3), 36, 7, 16), "pal_dip": ("pal", partial(dip, way=0, o=.2), 48, 8, 16, 140), "driver2_call": ("driver2", partial(call, way=1), 40, 8, 16), "granma_elbow": ("granma", partial(elbow, way=.5), 40, 6, 16), "nakai_serve": ("nakai", serve, 64, 9, 16, 160)}


def draw(): shell(); meat(); goods()
