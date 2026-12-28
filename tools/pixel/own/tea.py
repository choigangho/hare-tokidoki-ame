"""찻집 お茶 朝凪 의 그림. 앞은 찻잎 가게, 가운데는 다다미방, 끝은 작은 뒤뜰인 길쭉한 옛 상가주택이다.
꾸밈은 오래된 일본 찻집의 정석(찻잎 통이 늘어선 벽, 나무 차 궤짝, 저울, 무쇠 주전자와 화로, 다다미, 돌그릇에 물 떨어지는 뜰)이고
색은 누런 흙벽과 마른 풀빛, 그리고 뒤뜰에서 드는 늦은 볕이다."""
import math
import random

from brush import Canvas, HUSH
from parts import mortar
from people import C, S_, V, keys, Figure
from ramen import T, plank
from uta import rub

for names, how in (("front", (.34, 1.25, 1.05)), ("flank", (.42, .92, .85)), ("tile", (.4, .85, .5)), ("clay", (.55, 1.08, 1.25)), ("earth", (.45, 1.25, .9)), ("sail", (0, 1.3, 1.05)), ("name", (0, 1.25, 1.)), ("wood", (.4, .95, .9)), ("ceil", (.45, .85, .8)), ("tatami", (.5, 1.05, .8)), ("moss", (.3, .95, .85)), ("fence", (.35, .9, .8)), ("board", (.35, 1.05, .95))):
    for n in names.split(): HUSH["ch_" + n] = how

W, TOP = 144, 140.8           # 4.5 m × 4.4 m
def up(h): return TOP - h * 32


def outside():
    c = Canvas(W, TOP, "o3", 1001)
    c.rect(0, 0, W, TOP, "w5"); mortar(c, 0, 0, W, int(TOP), "w", 5); c.fade(0, 0, W, 14, -1, 1, 0); c.drips(0, up(4.2), W, 18, 22)
    # 낮은 2층: 흙벽에 굵은 살을 세워 바른 벌레장 창
    for x in (16, 78):
        c.rect(x - 1.4, up(4.05) - 1.4, 52.8, 24, "w6"); c.rect(x, up(4.05), 50, 21, "k1")
        for i in range(10): c.rect(x + 1.4 + i * 5, up(4.05), 2.8, 21, "w5"); c.rect(x + 1.4 + i * 5, up(4.05), T, 21, "w6"); c.rect(x + 4.2 - T, up(4.05), T, 21, "w3")
        c.rect(x, up(4.05), 50, 1.4, "w3"); c.fade(x - 1, up(4.05) + 22.6, 52, 6, -1, .7, 0)
    for a, b in ((8, 3.9), (71, 3.7), (134, 4.0)):                                        # 실금
        x, y = a, up(b)
        for _ in range(34): c.rect(x, y, T, T, "w3"); y += T * c.d.choice([0, 1, 1]); x += T * c.d.choice([-1, 0, 1])
    # 아래층: 기둥과 인방, 허리판
    c.rect(0, up(2.72), W, 87.1, "w2"); plank(c, 0, up(2.72), W, 87.1, "w", 2, 8)
    c.rect(0, up(2.72), W, 5, "w3"); c.rect(0, up(2.72), W, T, "w5"); c.rect(0, up(2.72) + 5, W, T * 2, "k1"); c.fade(0, up(2.72), W, 16, -1, 1, 0)
    for x in (0, 67, 99.4, 138.6): c.rect(x, up(2.72), 5, 88, "w3"); c.rect(x, up(2.72), T, 88, "w5"); c.rect(x + 5 - T, up(2.72), T, 88, "w1"); rub(c, x + 2.5, up(.9), 2, 9, 40)
    c.fade(0, up(.7), W, 23, -1, 0, .9); [c.rect(c.d.uniform(0, W), up(c.d.uniform(0, .16)), c.d.uniform(.6, 2), T, c.d.choice(["g2", "g1", "g3"])) for _ in range(120)]
    c.rect(6, up(2.2), 60, 45, None)                                                      # 격자창
    c.rect(104, up(2.05), 34, 66, None); c.save("ch_front")
    c = Canvas(96, 140, "w4", 1002); mortar(c, 0, 0, 96, 140, "w", 4); c.fade(0, 96, 96, 44, -1, 0, .8); c.save("ch_flank")
    c = Canvas(96, 96, "s2", 1003)                                                        # 기와
    for j in range(16):
        for i in range(14):
            x, y = i * 7, j * 6; c.rect(x, y, 7, 6, c.d.choice(["s2", "s2", "k3", "s1"])); c.rect(x, y, 2, 6, "s3"); c.rect(x + .6, y, T * 2, 6, "s4"); c.rect(x + 5.4, y, 1.6, 6, "k2"); c.rect(x, y + 5.2, 7, .8, "k1"); c.rect(x, y, 7, T, "s3")
    [c.rect(c.d.uniform(0, 94), c.d.uniform(0, 95), c.d.uniform(.6, 2.6), T * 2, c.d.choice(["g1", "g2", "g3"])) for _ in range(130)]; c.save("ch_tile")
    c = Canvas(96, 96, "w2", 1004); plank(c, 0, 0, 96, 96, "w", 2, 9); c.save("ch_wood")
    c = Canvas(96, 24, "w3", 1005); plank(c, 0, 0, 96, 24, "w", 3, 8, False); [c.shift(c.d.uniform(0, 80), c.d.uniform(0, 23), c.d.uniform(5, 20), T, c.d.choice([1, -1])) for _ in range(90)]; c.save("ch_board")
    c = Canvas(44, 66, "g2", 1006)                                                        # 볕을 가리는 큰 천: 茶
    for i in range(44 * 3): c.shift(i * T, c.d.uniform(0, 40), T, c.d.uniform(6, 40), c.d.choice([-1, 0, 0, 1]))
    c.fade(0, 0, 44, 22, 1, .8, 0); c.fade(0, 50, 44, 16, -1, 0, .9); c.text("茶", 22, 27, 28, "s6", None, "min", bold=1); c.text("朝凪", 22, 51, 6, "s5", None, "min"); c.rect(0, 0, 44, 1.6, "w3"); c.rect(0, 64, 44, 2, "w3"); c.rect(0, 64, 44, T, "w5")
    for x in (.6, 43): [c.rect(x, 2 + j, T, .5, "g4") for j in range(62)]
    c.save("ch_sail")
    c = Canvas(46, 13, None, 1007); c.rect(0, 0, 46, 13, "w3"); plank(c, 0, 0, 46, 13, "w", 3, 13, False); c.edge(0, 0, 46, 13, "w5", "k1", T * 2); c.text("お茶　朝凪", 23, 6.6, 7, "s6", None, "min", under="k0"); c.save("ch_name")


def shell():
    c = Canvas(192, 96, "w5", 1010)                                                       # 짚을 섞어 바른 누런 흙벽
    mortar(c, 0, 0, 192, 96, "w", 5)
    for _ in range(900): x, y = c.d.uniform(0, 190), c.d.uniform(0, 95); c.rect(x, y, c.d.choice([1, 1.6, 2.4]), T, c.d.choice(["w4", "w6", "o3", "w4"]))
    c.fade(0, 0, 192, 26, -1, .7, 0); c.fade(0, 74, 192, 22, -1, 0, .6); c.save("ch_clay")
    c = Canvas(96, 96, "w3", 1011); mortar(c, 0, 0, 96, 96, "w", 3)                       # 다져 굳힌 흙바닥
    [c.rect(c.d.uniform(0, 95), c.d.uniform(0, 95), c.d.choice([T, T * 2, 1]), T * 2, c.d.choice(["w4", "w2", "s3", "w4"])) for _ in range(800)]; rub(c, 60, 48, 18, 46, 500); c.save("ch_earth")
    c = Canvas(96, 48, "w3", 1012); plank(c, 0, 0, 96, 48, "w", 2, 12, False); [c.rect(x, 0, 1.6, 48, "w1") for x in range(0, 96, 16)]; c.save("ch_ceil")
    c = Canvas(58, 29, "g4", 1013); c.rect(0, 0, 58, 29, "o4")                            # 다다미
    [c.rect(0, y * T * 2, 58, T, c.d.choice(["o3", "g4", "w5"])) for y in range(44)]; [c.shift(c.d.uniform(0, 54), c.d.uniform(0, 28), c.d.uniform(1, 6), T, -1) for _ in range(140)]
    for y in (0, 27.6): c.rect(0, y, 58, 1.4, "g1"); [c.rect(i * 1.6, y + .5, .7, T, "g3") for i in range(37)]
    c.save("ch_tatami")
    c = Canvas(29, 62, "s6", 1014)                                                        # 장지문: 뜰의 단풍 그림자가 밴다
    c.rect(0, 0, 29, 62, "s6"); d = random.Random(5)
    for _ in range(46):
        x, y = d.uniform(-2, 24), d.uniform(-2, 36); k = d.choice(["w6", "s5", "w6"])
        for a in range(5): q = a * 1.256 + d.random(); c.line(x, y, x + math.cos(q) * 2.4, y + math.sin(q) * 2.4, k, None, T * 2)
    [c.line(30, 4 + q * 9, 6 - q, 12 + q * 8, "w5", None, .7) for q in range(3)]
    for i in range(5): c.rect(i * 7, 0, .7, 50, "w3")
    for j in range(7): c.rect(0, j * 8.2, 29, .7, "w3")
    c.rect(0, 50, 29, 12, "w3"); plank(c, 0, 50, 29, 12, "w", 3, 12, False); c.edge(0, 0, 29, 62, "w4", "w2", 1); c.save("ch_shoji", .5)


NAMES_ = ("煎茶", "玉露", "番茶", "焙茶", "芽茶", "茎茶", "玄米", "抹茶", "粉茶", "新茶", "上煎", "雁音")
def tin(c, x, y, w, h, k, words, seed=0):
    """둥근 찻잎 통: 어깨가 있고 종이 이름표가 붙었다"""
    c.turned(x, y, [(0, w * .30), (.5, w * .34), (1.2, w * .36), (1.6, w * .48), (h, w * .48)], k, 2.3, None, 1.4, 2.0, seed)
    c.rect(x - w * .48, y + 3.4, w * .96, T, f"{k}1"); c.rect(x - 1.9, y + 4.6, 3.8, h - 6.4, "s5"); c.edge(x - 1.9, y + 4.6, 3.8, h - 6.4, "s6", "w4", T); c.text(words, x, y + 4.6 + (h - 6.4) / 2, 3., "k0", None, "min", down=True, gap=-1.7)


def shop():
    c = Canvas(58, 82, "w2", 1020); plank(c, 0, 0, 58, 82, "w", 1, 10); c.edge(0, 0, 58, 82, "w4", "k1", 1)      # 찻잎 통이 늘어선 벽장
    n = 0
    for row, (y, k) in enumerate(((3, "g"), (21, "r"), (39, "g"))):
        c.fade(1, y - 2, 56, 10, -1, 1, 0)
        for i in range(6): tin(c, 5.4 + i * 9.4, y + (0 if (i + row) % 5 else .5), 8, 14.4, k if (i * 3 + row) % 4 else "k", NAMES_[n % 12], n); n += 1
        c.rect(0, y + 14.4, 58, 1.6, "w4"); c.rect(0, y + 14.4, 58, T, "w6"); c.fade(1, y + 16, 56, 3, -1, 1, 0)
    for j in range(2):                                                                    # 아래는 서랍
        for i in range(4): x, y = 1.4 + i * 14, 58 + j * 11.6; c.slab(x, y, 13, 10.6, "w3", "w5", "w1"); c.ring(x + 6.5, y + 6, 1.1, "o3", None, None, T); c.rect(x + 4, y + 2, 5, 2, "s5"); c.rect(x + 5, y + 2.8, 3, T, "k1")
    c.save("ch_tins")
    c = Canvas(22, 17, "w5", 1021); plank(c, 0, 0, 22, 17, "w", 5, 6, False); c.edge(0, 0, 22, 17, "w6", "w3", T * 2)      # 나무 차 궤짝
    for x in (0, 20.6): c.rect(x, 0, 1.4, 17, "s4"); [c.rect(x + .5, 1 + j * 2.4, T, T, "k2") for j in range(7)]
    c.rect(0, 0, 22, 1.4, "s4"); c.rect(6, 4, 10, 9.4, "s5"); c.text("茶", 11, 8, 6, "g1", None, "min", bold=1); c.rect(7, 12, 8, T, "r2"); c.save("ch_chest")
    c = Canvas(22, 17, "w5", 1022); plank(c, 0, 0, 22, 17, "w", 4, 6, False); c.edge(0, 0, 22, 17, "w6", "w2", T * 2); c.save("ch_chest_side")
    c = Canvas(7, 13, None, 1023); tin(c, 3.5, .2, 6.6, 12.4, "g", "煎茶", 3); c.save("ch_tin1")
    c = Canvas(6, 9, None, 1024); c.turned(3, .2, [(0, 2.3), (.4, 2.6), (8.4, 2.6)], "r", 2.2); [c.rect(.5, 2.6 + q * 1.8, 5, T, "o3") for q in range(3)]; [c.ring(1.6 + q * 1.5, 5 + (q % 2), .6, "w6", None, None, T) for q in range(3)]; c.save("ch_tin2")
    c = Canvas(18, 14, None, 1025)                                                        # 접시저울
    c.rect(4, 11, 10, 2.4, "k2"); c.rect(4, 11, 10, T, "s3"); c.rect(8.6, 3, .9, 8, "o3"); c.line(2.6, 3.6, 15.4, 3.2, "o4", None, .7); c.ring(9, 3, .9, "o4", "o2")
    for x, y in ((2.8, 8), (15.2, 7.6)): c.line(x, y - 4.4, x - 2.2, y, "o2", None, T); c.line(x, y - 4.4, x + 2.2, y, "o2", None, T); c.turned(x, y, [(0, 2.6), (1.2, 1.4)], "o", 3.4)
    c.rect(1.4, 7.3, 2.8, .7, "g2"); c.save("ch_scale")
    c = Canvas(14, 6, None, 1026); c.turned(7, 2.4, [(0, 6.4), (.6, 6.6), (3, 5)], "w", 3); [c.rect(c.d.uniform(2, 11), c.d.uniform(1, 2.6), 1, T, c.d.choice(["g1", "g2", "g3", "k3"])) for _ in range(60)]; c.save("ch_leaves")      # 찻잎 담은 쟁반
    c = Canvas(12, 8, None, 1027); c.turned(5, 1.4, [(0, 1.2), (.5, 2.6), (2.4, 3.7), (5, 3.4), (6, 2.4)], "r", 2.); c.rect(4.4, .4, 1.2, 1, "r3"); c.rect(8.4, 3.4, 3.4, 1, "r2"); c.rect(8.4, 3.4, 3.4, T, "r3"); c.save("ch_pot")
    c = Canvas(4, 4, None, 1028); c.turned(2, .2, [(0, 1.7), (2.4, 1.5), (3.4, .9)], "s", 4.2); c.rect(.4, 1.4, 3.2, T, "b3"); c.save("ch_cup")
    c = Canvas(16, 26, "s5", 1029)                                                        # 값을 적은 종이
    c.rect(0, 0, 16, 26, "s5"); c.edge(0, 0, 16, 26, "s6", "w5", T); [c.text(w, 13.2 - i * 3.6, 12, 3., "k1" if i else "r1", None, "min", down=True, gap=-1.7) for i, w in enumerate(("新茶あり", "煎茶百匁", "焙茶百匁", "玉露十匁"))]; c.fade(0, 16, 16, 10, -1, 0, .3); c.save("ch_price")
    c = Canvas(13, 12, None, 1030); c.turned(6.5, 0, [(0, 1), (.8, 1.4), (1.2, 5.8), (9, 6.1), (10.6, 5)], "s", 4.0, 110, .2, .8); [c.rect(.6, 2 + q * 1.8, 11.8, T, "w5", 60) for q in range(5)]; c.rect(4.8, 0, 3.4, 1, "k2"); c.save("ch_lamp", .2)
    c = Canvas(30, 66, None, 1031)                                                        # 유리 미닫이
    c.edge(0, 0, 30, 66, "w4", "w2", 2.4); c.rect(0, 0, 30, 2.6, "w3"); c.rect(0, 0, 2.6, 66, "w3"); c.rect(27.4, 0, 2.6, 66, "w3"); c.rect(0, 0, 30, T, "w5"); c.rect(2.6 - T, 2, T, 64, "w5"); c.rect(30 - T, 0, T, 66, "w5")
    c.rect(2, 46, 26, 20, "w3"); plank(c, 2.6, 47, 25, 17, "w", 3, 6); c.edge(2.6, 47, 25, 17, "w2", "w5", T); [c.rect(2, y, 26, 1.2, "w3") for y in (16, 31, 45)]; [c.rect(2, y, 26, T, "w5") for y in (16, 31, 45)]; c.rect(14.4, 2, 1.2, 44, "w3"); c.rect(14.4, 2, T, 44, "w5"); c.rect(3.6, 36, 1.2, 5, "k1"); rub(c, 4, 36, 1.6, 7, 40); c.save("ch_door")


def parlour():
    c = Canvas(20, 25, None, 1040)                                                        # 흙 화로 위의 무쇠 주전자
    c.turned(10, 12, [(0, 8.4), (1, 9), (3, 8.8), (10, 6.6), (11, 7)], "w", 2.4); c.rect(5, 15.4, 10, 3, "k0"); [c.rect(5.6 + q * 1.4, 16.6 + (q % 2) * .6, 1, .9, "r3", 200) for q in range(7)]; [c.rect(6 + q * 2.2, 16.2, T * 2, T, "o4", 240) for q in range(4)]
    c.turned(10, 4.6, [(0, 2.4), (.7, 4.6), (3.4, 6.6), (6, 6.2), (8, 4.4)], "k", 2.6, None, 1.); c.rect(9.3, 3.4, 1.4, 1.2, "k3"); c.line(15.6, 8.4, 18.6, 5.6, "k3", None, 1.4)
    for q in range(26): a = math.pi * q / 25; c.rect(10 - math.cos(a) * 5.2, 5 - math.sin(a) * 4.6, .7, .7, "k3")
    [c.rect(4.4 + (q % 6) * 1.9 + (q // 6 % 2), 8.6 + q // 6 * 1.1, T, T, "s3") for q in range(24)]; c.save("ch_kettle")
    c = Canvas(16, 16, "g2", 1041); [c.shift(0, y * 1.2, 16, T, c.d.choice([1, -1])) for y in range(13)]; c.edge(0, 0, 16, 16, "g3", "g1", T); c.ring(8, 8, .6, "s5", "s5"); c.save("ch_zabu")
    c = Canvas(16, 16, "r1", 1045); [c.shift(0, y * 1.2, 16, T, c.d.choice([1, -1])) for y in range(13)]; c.edge(0, 0, 16, 16, "r2", "r0", T); c.save("ch_zabu2")
    c = Canvas(26, 5, None, 1042)                                                         # 쟁반 위의 다기
    c.rect(1, 3.8, 24, 1, "r1"); c.rect(1, 3.8, 24, T, "r3"); c.turned(6, .4, [(0, 2.4), (2, 2.3), (3.4, 1.3)], "g", 3); c.rect(12, 3, 8, .8, "s5"); c.rect(13.4, 1.4, 2.6, 1.7, "p2"); c.rect(13.4, 1.4, 2.6, T, "s6"); c.rect(16.6, 1.6, 2.2, 1.5, "g3"); c.rect(20.6, 2.6, 4, T, "w5"); c.save("ch_tray")
    c = Canvas(15, 46, "w5", 1043); c.rect(0, 0, 15, 46, "g2"); c.rect(1.6, 7, 11.8, 31, "s6"); c.text("一服", 7.5, 21, 9, "k0", None, "min", down=True, gap=-1); c.rect(3, 34, 1.6, 1.6, "r2"); c.rect(0, 45, 15, 1, "w2"); c.rect(0, 0, 15, .8, "w3"); [c.rect(x, 0, .8, 7, "g3") for x in (4, 10)]; c.save("ch_scroll")
    c = Canvas(14, 24, None, 1044)                                                        # 대나무 통에 꽂은 들꽃
    for x, y, k in ((3, 4, "s6"), (10, 2, "p2"), (7, 7, "s6")): c.line(7, 15, x, y, "g2", None, T * 2); [c.rect(x + a, y + b, 1, 1, k) for a, b in ((-.8, 0), (.8, 0), (0, -.8), (0, .8))]; c.rect(x, y, .7, .7, "o4")
    [c.line(7, 13, 7 + a, 6 + abs(a) * .6, "g3", None, T * 2) for a in (-5, -2, 3, 5)]; c.turned(7, 13, [(0, 2.1), (4, 2.2), (4.4, 2.4), (5, 2.2), (10.6, 2.2)], "o", 2.2); c.save("ch_flower")


def garden():
    c = Canvas(140, 90, "g2", 1050); d = c.d                                              # 이끼
    for _ in range(5200): c.rect(d.uniform(0, 139), d.uniform(0, 89), d.choice([T, T * 2, 1]), T * d.choice([1, 2]), d.choice(["g1", "g3", "g3", "g2", "g4", "g1"]))
    for _ in range(60): x, y = d.uniform(0, 138), d.uniform(0, 88); k = d.choice(["r3", "r2", "o2", "w4"]); q = d.uniform(0, 6); c.rect(x, y, T * 2, T * 2, k); [c.rect(x + math.cos(q + a) * .7, y + math.sin(q + a) * .7, T, T, k) for a in (0, 1, 2.1, -1, -2.1)]
    c.save("ch_moss")
    c = Canvas(24, 18, None, 1051)                                                        # 디딤돌
    for j in range(54):
        for i in range(72):
            a, b = (i / 3 - 12) / 11.4, (j / 3 - 9) / 8.4; r = a * a + b * b + .08 * math.sin(math.atan2(b, a) * 3 + 1)
            if r < 1: c.rect(i * T, j * T, T, T, "s4" if r < .7 else "s3" if r < .9 else "s1")
    c.specks(0, 0, 24, 18, 60, -1, 2); [c.rect(d.uniform(2, 21), d.uniform(2, 15), 1, T, "g3") for _ in range(26)]; a = c.a.copy(); c.save("ch_stone")
    c = Canvas(96, 64, "o2", 1052)                                                        # 대나무 울타리
    for i in range(32): x = i * 3; k = d.choice(["o2", "o2", "w4"]); c.rect(x, 0, 3, 64, k); c.rect(x + .6, 0, .7, 64, "o3"); c.rect(x + 2.4, 0, T * 2, 64, "w1"); [c.rect(x, y + d.uniform(0, 3), 2.4, T, "w5") for y in range(4, 64, 14)]
    for y in (3, 22, 42, 60): c.rect(0, y, 96, 2.6, "w4"); c.rect(0, y, 96, T * 2, "o4"); c.rect(0, y + 2.6, 96, T * 2, "k1"); [(c.rect(x, y - .6, .9, 3.8, "k1"), c.line(x, y - .6, x + 1.6, y - 2, "k1", None, T)) for x in range(6, 96, 12)]
    c.fade(0, 44, 96, 20, -1, 0, .9); c.save("ch_fence")
    c = Canvas(26, 20, None, 1053); c.turned(13, 4, [(0, 10.4), (1.2, 11.6), (6, 12), (12, 10.6), (15, 9)], "s", 2.6, None, .6); c.rect(3.6, 4, 18.8, 1.2, "b2"); c.rect(5, 4.2, 9, T, "b5"); c.rect(3, 3.4, 20, T * 2, "s5"); c.specks(2, 6, 22, 13, 60, -1); [c.rect(c.d.uniform(2, 22), c.d.uniform(12, 19), 1.4, T * 2, c.d.choice(["g2", "g3"])) for _ in range(46)]; c.save("ch_basin")
    c = Canvas(24, 4, None, 1054); c.rect(0, 1, 24, 2.2, "o2"); c.rect(0, 1, 24, T * 2, "o4"); c.rect(0, 2.6, 24, T, "w2"); [c.rect(x, .8, .8, 2.6, "w5") for x in (5, 14)]; c.rect(0, 1.3, 1, 1.4, "k0"); c.save("ch_spout")
    c = Canvas(20, 46, None, 1055)                                                        # 돌등롱
    c.turned(10, 0, [(0, .6), (2, 1.8), (3, 1.2), (4, 3), (8, 9.4), (9.6, 9.6), (10, 5)], "s", 3.); c.rect(5, 10, 10, 9, "s3"); c.edge(5, 10, 10, 9, "s4", "s1", T * 2); c.rect(7, 11.6, 6, 6, "o4", 150); c.rect(9.7, 11.6, .6, 6, "s1"); c.turned(10, 19, [(0, 6.4), (2.4, 7), (4, 3.4), (18, 3.2), (20, 5), (24, 7.4), (27, 8)], "s", 2.8); c.specks(1, 0, 18, 46, 60, -1); [c.rect(c.d.uniform(2, 16), c.d.choice([7.6, 8.4, 20, 40, 43]), 1.6, T * 2, "g3") for _ in range(26)]; c.save("ch_lantern")
    c = Canvas(60, 90, None, 1056)                                                        # 단풍나무 줄기
    def limb(x, y, a, n, w):
        for _ in range(int(n * 3)): c.rect(x - w / 2, y, w, T * 2, "w2"); c.rect(x - w / 2, y, w * .3, T * 2, "w4"); c.rect(x + w * .3, y, max(T, w * .2), T * 2, "k1"); x += math.sin(a) * T; y -= math.cos(a) * T; a += d.uniform(-.05, .05); w = max(.6, w - .012)
        return x, y, a, w
    x, y, a, w = limb(34, 89, -.12, 34, 4.2)
    for s in (-.7, .5): p = limb(x, y, a + s, 22, w * .7); limb(p[0], p[1], p[2] + .5, 14, 1.2); limb(p[0], p[1], p[2] - .6, 14, 1.2)
    limb(x, y, a, 26, w * .7); c.save("ch_trunk")
    for n in range(3):                                                                    # 잎 뭉치 세 겹
        c = Canvas(70, 46, None, 1060 + n); d = c.d; heaps = [(d.uniform(12, 58), d.uniform(10, 36), d.uniform(6, 13)) for _ in range(8)]
        for q in range(900):
            hx, hy, r = d.choice(heaps); u, v = d.gauss(0, .5), d.gauss(0, .42); x, y = hx + u * r, hy + v * r * .7
            if not (1 < x < 68 and 1 < y < 44): continue
            k = d.choice(("r1", "r2", "r2") if v > .2 else ("r2", "r3", "o2") if v > -.25 else ("r3", "r4", "o3", "r3"))
            c.rect(x - .7, y, 1.6, T, k); c.rect(x, y - .7, T, 1.6, k); c.rect(x - .4, y - .4, 1., 1., k)
        c.save(f"ch_leaf{n}")
    for n, k in enumerate(("r3", "o3", "r2")):                                             # 떨어지는 단풍잎 한 장. 다섯 갈래
        c = Canvas(2, 2, None, 1064 + n, scale=8); [c.line(1, 1.15, 1 + math.sin(a) * l, 1.15 - math.cos(a) * l, k, None, .26) for a, l in ((0, .95), (.95, .85), (-.95, .85), (1.9, .55), (-1.9, .55))]; c.rect(.75, .8, .6, .6, k); c.line(1, 1.3, 1.1, 1.85, "w3", None, .13); c.save(f"ch_fall{n}")
    c = Canvas(26, 16, None, 1065); [c.line(13 + a * .4, 16, 13 + a, 3 + abs(a) * .55 + c.d.random() * 2, c.d.choice(["g2", "g3", "g1", "g4"]), None, T * 2) for a in range(-12, 13) for _ in range(2)]; c.save("ch_grass")
    for n in range(3): c = Canvas(18, 8, None, 1070 + n); [c.ring(9, 4, r, "b5", None, None, T) for r in ((1 + n * 1.2), )]; [c.rect(9 + a, 4 - n * .6, T, T, "b5") for a in (-1, 1)]; c.save(f"ch_ripple{n}")


# ---- 사람
def scoop(f, ends, face): h = ends[1][0]; f.limb(h + V(0, .0, .0), h + V(-.02, -.02, .12), .008, .007, "stick", push=.02); f.stack(h + V(-.02, -.05, .13), h + V(-.02, -.005, .13), [(0, .018, .022), (1, .026, .034)], "stick", push=.02)
def caddy(f, ends, face): h = ends[0][0]; f.stack(h + V(.03, -.06, .03), h + V(.03, .07, .03), [(0, .042, .042), (.92, .042, .042), (1, .036, .036)], "tin")
def chawan(f, ends, face): h = (ends[0][0] + ends[1][0]) / 2; f.stack(h + V(0, -.02, .02), h + V(0, .05, .02), [(0, .026, .026), (.4, .050, .050), (1, .056, .056)], "bowl")
def yunomi(f, ends, face): h = ends[1][0]; f.stack(h + V(-.03, -.02, .02), h + V(-.03, .05, .02), [(0, .022, .022), (1, .030, .030)], "dish")
def kyusu(f, ends, face): h = ends[1][0]; f.stack(h + V(-.07, -.05, .03), h + V(-.07, .03, .03), [(0, .032, .032), (.5, .052, .052), (1, .026, .026)], "pot"); f.limb(h, h + V(-.04, -.01, .02), .010, .010, "pot"); f.limb(h + V(-.11, -.02, .05), h + V(-.15, .01, .08), .012, .008, "pot")


KNEEL = dict(sit=1, hip=(0, .21, -.02), feet=((-.08, .15, -.20), (.08, .15, -.20)), pole=(.8, -.7, -.2))
def weigh(t):
    """통에서 찻잎을 떠 저울에 조금씩 던다. 눈금을 들여다보고 한 숟갈 덜어 낸다"""
    a = keys(t, (0, 0), (.10, 0), (.20, 1), (.34, 1), (.46, 0), (.56, 0), (.66, 1), (.80, 1), (.92, 0)); s = .012 * S_(t, 16) if .22 < t < .34 or .68 < t < .78 else 0
    return dict(hip=(.02 * a, .905, 0), lean=.16 + .05 * a, nod=.34 + .08 * a, look=-.35 + .6 * a, hands=((-.17, 1.02, .25), (-.06 + .26 * a, 1.07 + .06 * a + s, .27 + .04 * a)), hold=[caddy, scoop], blink=.50 < t < .54 or .84 < t < .87, pole=(.8, -.6, -.3))
def whiff(t):
    """건네받은 찻잔을 두 손으로 들고 향을 맡는다"""
    u = keys(t, (0, 0), (.15, 0), (.30, 1), (.62, 1), (.80, 0)); return dict(hip=(.01 * S_(t), .918, 0), lean=.04, nod=.20 + .12 * u, look=.10 * S_(t), hands=((-.05, 1.03 + .20 * u, .26 - .06 * u), (.05, 1.03 + .20 * u, .26 - .06 * u)), hold=[yunomi], feet=((-.09, .075, .02), (.12, .075, -.03)), blink=.34 < t < .60, pole=(.8, -.8, -.1))
def savour(t):
    """찻사발을 두 손으로 받쳐 두 번 돌리고 천천히 마신다. 내려놓고 뜰을 본다"""
    u = keys(t, (0, 0), (.12, 0), (.22, .5), (.38, .5), (.48, 1), (.62, 1), (.74, 0)); r = .03 * S_(t, 7) if .24 < t < .37 else 0
    return dict(KNEEL, lean=.06 + .03 * u, nod=.18 + .10 * u - .30 * max(0, u - .6) , look=.3 * keys(t, (0, 0), (.78, 0), (.86, 1), (.96, 0)), hands=((-.055 + r, .50 + .20 * u, .28 - .07 * u), (.055 - r, .50 + .20 * u, .28 - .07 * u)), hold=[chawan], blink=.46 < t < .66)
def chat(t):
    """잔을 무릎에 두고 옆 사람에게 말을 건다"""
    n = keys(t, (0, 0), (.1, 1), (.42, 1), (.52, 0)); return dict(KNEEL, lean=.05, twist=.14 * n, look=.6 * n, nod=.10 + .04 * S_(t, 5) * n, hands=((-.05, .47, .25), (.06 + .05 * n, .47 + .08 * n * (.5 + .5 * S_(t, 3)), .26)), hold=[yunomi], mouth=1 if .12 < t < .42 and int(t * 60) % 3 else 0, blink=.55 < t < .59)
def steep(t):
    """주전자 물을 찻주전자에 받아 두고, 잔마다 조금씩 나누어 따른다"""
    p = keys(t, (0, 0), (.20, 0), (.30, 1), (.72, 1), (.84, 0)); x = .10 * S_(t, 3) * p
    return dict(KNEEL, lean=.12 + .10 * p, nod=.30 + .12 * p, look=.2 * x, hands=((-.14, .44, .26), (.12 + x, .50 + .05 * p, .30 + .04 * p)), hold=[kyusu], blink=.10 < t < .14 or .76 < t < .80)


def cat(yaw):
    """툇마루에서 식빵처럼 웅크리고 자는 고양이"""
    f = Figure(yaw); f.stack(V(0, .0, -.03), V(0, .175, -.03), [(0, .095, .135), (.35, .105, .150), (.75, .082, .125), (1, .03, .06)], "fur", .25, 3)
    f.limb(V(0, .16, .09), V(0, .165, .115), .062, .056, "fur"); f.limb(V(0, .145, .155), V(0, .142, .165), .024, .018, "white")
    for s in (-1, 1):
        f.limb(V(s * .034, .21, .09), V(s * .044, .255, .085), .020, .005, "fur"); f.limb(V(s * .032, .02, .11), V(s * .028, .02, .14), .022, .020, "white"); f.limb(V(s * .018, .170, .164), V(s * .034, .172, .158), .005, .005, "shut", push=.01)
    f.limb(V(.07, .03, -.15), V(.118, .025, -.02), .020, .018, "stripe"); f.limb(V(.118, .025, -.02), V(.10, .025, .06), .018, .014, "stripe")
    for z in (-.13, -.08, -.03, .02): f.stack(V(0, .10, z - .008), V(0, .180 - abs(z + .03) * .25, z - .008), [(0, .096, .010), (1, .03, .010)], "stripe", push=.004)
    for s in (-1, 0, 1): f.limb(V(s * .02, .222, .10), V(s * .018, .215, .13), .006, .005, "stripe", push=.006)
    return f.finish({"fur": "c08a52", "stripe": "8a5630", "white": "e6dccb", "shut": "4a3020"})


THING = dict(tin="4c5a3a", bowl="4a4038", dish="cfd2c4", pot="8a4a34")
CAST = {
    "teaman": dict(colors=C("cf9b7a", "a8a49e", "d8d2c2", "3e4038", "2e2622", over="46543c", trim="46543c", **THING), top="shirt", low="pants", over="apron", hair="side", old=1, sleeve="roll", glasses="5a4a3a", seed=51),
    "teawife": dict(colors=C("deb090", "4a4442", "8c8468", "5a5648", "3a302a", over="d8cfb8", trim="d8cfb8", **THING), top="knit", low="pants", over="apron", hair="bun", fem=True, sleeve="roll", tall=.94, seed=52),
    "errand": dict(colors=C("dba584", "2a2224", "c8c4b8", "4a5060", "2c2622", over="7a6a4c", **THING), top="shirt", low="pants", over="jacket", hair="short", seed=53),
    "granny": dict(colors=C("d2a182", "c8c4bc", "5a5c70", "44464e", "3a302c", over="6a6078", **THING), top="knit", low="pants", over="jacket", hair="bun", fem=True, old=1, tall=.90, glasses="4a4038", seed=54),
    "niece": dict(colors=C("e4b494", "3a2824", "b06a4a", "4a4038", "4a342c", scarf="d8c8a4", **THING), top="knit", low="pants", hair="bob", fem=True, tall=.93, scarf=1, seed=55),
}
CLIPS = {
    "teaman_weigh": ("teaman", weigh, 48, 7, 16), "errand_whiff": ("errand", whiff, 32, 5, 16), "elder_savour": ("granny", savour, 56, 6, 16),
    "niece_chat": ("niece", chat, 40, 7, 16), "teawife_steep": ("teawife", steep, 40, 6, 16), "cat_loaf": (None, cat, 1, 1, 16),
}


def draw(): outside(); shell(); shop(); parlour(); garden()
