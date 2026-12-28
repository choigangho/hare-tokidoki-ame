"""오뎅집 おでん 夜汐 의 그림. 흰 회벽 곳간을 고쳐 쓰는 집. 지붕이 뾰족하고 문간이 깊다.
꾸밈은 오래된 오뎅집의 정석(구리 냄비, 통나무 카운터, 나무 차림패, 됫병 술, 데운 술병, 다다미와 고타쓰)이고 색은 그을린 검은 나무와 국물의 호박색이다."""
import math

from brush import Canvas, HUSH
from parts import mortar
from people import C, S_, V, keys
from ramen import T, bottle, plank
from uta import rub

for names, how in (("front flank", (.45, .95, .85)), ("tile", (.35, .9, .6)), ("copper", (.6, .72, .85)), ("soot", (.42, .95, .85)), ("plaster", (.45, .82, .9)), ("lattice", (.3, 1., .9)), ("floor", (.4, 1.3, .9)), ("tatami", (.45, .95, .85))):
    for n in names.split(): HUSH["od_" + n] = how

W, TOP = 144, 211.2           # 4.5 m × 6.6 m
def up(h): return TOP - h * 32


def namako(c, x, y, w, h):
    """검은 기와를 붙이고 이음매를 흰 회로 도톰하게 메운 벽"""
    c.rect(x, y, w, h, "k3"); c.specks(x, y, w, h, int(w * h / 8), 1, 2); n = 12.
    for i in range(int(w * 3)):
        for j in range(int(h * 3)):
            a, b = (i / 3 + j / 3) % n, (i / 3 - j / 3) % n
            if a < 1.7 or b < 1.7: c.rect(x + i * T, y + j * T, T, T, "s6" if a < T or b < T else "s5" if min(a, b) < 1.2 else "s3")
    c.fade(x, y + h - 9, w, 9, -1, 0, .8)


def outside():
    c = Canvas(W, TOP, "s6", 801); mortar(c, 0, 0, W, int(TOP), "s", 5)
    c.fade(0, up(4.6), W, 30, -1, .7, 0); c.drips(0, up(4.7), W, 22, 34); namako(c, 0, up(1.), W, 32)
    for h, t in ((1.0, 2.2), (2.75, 2.6)): c.rect(0, up(h) - t, W, t, "s6"); c.rect(0, up(h) - t, W, T, "s6"); c.rect(0, up(h), W, T * 2, "s2"); c.fade(0, up(h) + 1, W, 5, -1, .8, 0)
    # 지붕 밑의 창: 두꺼운 회벽 덧문이 닫혀 있고 물 수(水) 자가 떠 있다
    for q in range(4): c.rect(52 + q * 1.6, up(4.75) + q * 1.6, 40 - q * 3.2, 38 - q * 3.2, ("s6", "s4", "s6", "s5")[q]); c.edge(52 + q * 1.6, up(4.75) + q * 1.6, 40 - q * 3.2, 38 - q * 3.2, "s6", "s2", T)
    c.rect(71.6, up(4.75) + 5, .8, 28, "s1"); [c.rect(x, up(4.75) + 8, 1.4, 4, "k2") for x in (59, 83)]; [c.rect(x, up(4.75) + 26, 1.4, 4, "k2") for x in (59, 83)]
    c.rect(50, up(4.75) + 38, 44, 2, "s6"); c.rect(50, up(4.75) + 40, 44, T, "s2"); c.text("水", 72, up(5.35), 11, "k2", None, "min", under="s6")
    for x, w, h in ((-1, 6, .6), (139, 6, .7)):       # 비에 젖어 이끼 낀 모서리
        c.fade(x, up(h + 1.6), w, 40, -1, 0, .8)
    for a, b in ((30, 3.9), (112, 3.2), (20, 2.4)):    # 실금
        x, y = a, up(b)
        for _ in range(40): c.rect(x, y, T, T, "s3"); y += T * c.d.choice([0, 1, 1]); x += T * c.d.choice([-1, 0, 1])
    for j in range(int(TOP * 3)):                    # 박공 위를 비운다
        y = j / 3; h = (TOP - y) / 32; half = 72 if h <= 4.65 else max(0, 72 * (6.6 - h) / 1.95); c.rect(0, y, 72 - half, T, None); c.rect(72 + half, y, 72 - half + 1, T, None)
    c.rect(91.8, up(2.), 29.5, 65, None); c.rect(16, up(1.85), 40, 25.6, None); c.save("od_front")
    c = Canvas(96, 150, "s5", 802); mortar(c, 0, 0, 96, 150, "s", 4); namako(c, 0, 118, 96, 32); c.save("od_flank")
    c = Canvas(96, 100, "k2", 803)                   # 기와: 골마다 둥근 등
    for i in range(16):
        x = i * 6; c.rect(x, 0, 6, 100, "k2"); c.rect(x, 0, 2.4, 100, "k3"); c.rect(x + .6, 0, T * 2, 100, "s3"); c.rect(x + 2.4, 0, T * 2, 100, "k0")
        for j in range(13): c.rect(x + 2.4, j * 8 + (i % 2) * .4, 3.6, T * 2, "k0"); c.rect(x + 2.4, j * 8 + 1, 3.6, T, "s2"); c.rect(x, j * 8 + 3, 2.4, T, "k1")
    [c.rect(c.d.uniform(0, 94), c.d.uniform(0, 98), c.d.uniform(.6, 2), T * 2, c.d.choice(["g1", "g2"])) for _ in range(90)]; c.save("od_tile")
    c = Canvas(48, 48, "s6", 804); mortar(c, 0, 0, 48, 48, "s", 5); c.save("od_white")
    c = Canvas(48, 48, "k2", 805); plank(c, 0, 0, 48, 48, "w", 1, 8); c.save("od_black")
    c = Canvas(34, 19, None, 806)                    # 쪽빛 천 네 폭에 おでん
    for k in range(4):
        x = k * 8.5; c.rect(x, 0, 8.2, 19, "b1"); [c.shift(x + a, 0, T * 2, 19, s) for a, s in ((1.6, 1), (4, -1), (6.4, 1))]; c.rect(x, 18.3, 8.2, T, "b0"); c.rect(x + 1, 0, 2, 1.4, "b2"); c.rect(x + 5.4, 0, 2, 1.4, "b2")
    c.text("おでん", 17, 9.8, 9, "s6", None, "min"); [c.rect(x, 1.6, .4, 18, None) for x in (8.2, 16.7, 25.2)]; c.fade(0, 12, 34, 7, 1, 0, .4); c.save("od_noren")
    c = Canvas(13, 20, None, 807); c.turned(6.5, 1.6, [(0, 3), (1.2, 3.2), (1.4, 5), (4, 6), (8.4, 6.2), (13, 5.6), (15.4, 4.2), (15.6, 3.2), (17, 3)], "s", 4.4, 120, .4, 1.2)
    [c.rect(.8, 4 + q * 1.5, 11.4, T, "s4", 90) for q in range(9)]; c.rect(3.2, 1.4, 6.6, 1.4, "k1"); c.rect(3.2, 17, 6.6, 1.4, "k1"); c.rect(6.2, 0, T, 1.6, "k1"); c.text("夜汐", 6.5, 10, 4.4, "k0", None, "min", down=True, gap=-1); c.save("od_chochin", .4)
    c = Canvas(6, 5, None, 808); c.turned(3, 0, [(0, .2), (2.6, 1.7)], "s", 5.2); c.rect(.4, 2.6, 5.2, .7, "s4"); c.rect(1, 3.3, 4, .5, "s2"); c.save("od_salt")


def room():
    c = Canvas(40, 26, "o4", 819)                    # 살창 뒤의 창호지. 안의 불빛과 술병 그림자가 밴다
    for j in range(78):
        for i in range(120): d = math.hypot((i - 74) / 70, (j - 34) / 48); c.rect(i * T, j * T, T, T, ("o5", "o4", "o4", "o3", "o2")[min(4, int(d * 3.4 + c.d.random() * .8))], int(max(40, 150 - 80 * d)))
    for x, h in ((5, 11), (9.6, 10), (31, 12)): c.turned(x, 26 - h, [(0, .8), (h * .4, .9), (h * .5, 1.9), (h, 1.9)], "w", 1.4, 20, .2, .6)
    for x in (13.2, 26.6): c.rect(x, 0, .8, 26, "w2", 10)
    c.rect(0, 12.6, 40, .8, "w2", 10); c.save("od_paper", .5)
    c = Canvas(192, 144, "w4", 820)                  # 그을린 벽: 위는 누렇게 밴 흙벽, 아래는 검은 널
    c.rect(0, 0, 192, 144, "o1"); mortar(c, 0, 0, 192, 104, "w", 3); c.fade(0, 0, 192, 70, -1, 1, 0); plank(c, 0, 104, 192, 40, "w", 1, 7); c.rect(0, 102.4, 192, 2.4, "w3"); c.rect(0, 102.4, 192, T, "w5")
    for x in range(0, 193, 48): c.rect(x - 2, 0, 4, 144, "w2"); c.rect(x - 2, 0, T, 144, "w4")
    c.rect(0, 54, 192, 3.4, "w2"); c.rect(0, 54, 192, T, "w4"); rub(c, 70, 112, 50, 5, 180); c.save("od_soot")
    c = Canvas(96, 96, "s2", 821)                    # 닳은 자갈 바른 바닥
    c.rect(0, 0, 96, 96, "w2"); mortar(c, 0, 0, 96, 96, "w", 2)
    for _ in range(700): x, y = c.d.uniform(0, 95), c.d.uniform(0, 95); c.rect(x, y, c.d.choice([T, T * 2, 1]), T * c.d.choice([1, 2]), c.d.choice(["w3", "w3", "w1", "k2", "w4"]))
    rub(c, 48, 48, 22, 46, 500); c.save("od_floor")
    c = Canvas(64, 32, "w2", 822); plank(c, 0, 0, 64, 32, "w", 2, 9, False); [c.shift(c.d.uniform(0, 50), c.d.uniform(0, 31), c.d.uniform(6, 22), T, c.d.choice([-1, 1])) for _ in range(90)]; [c.ring(c.d.uniform(6, 58), c.d.uniform(6, 26), 1.2, "w0", "w1", None, T) for _ in range(4)]; c.save("od_beam")
    c = Canvas(80, 14, "w5", 823); plank(c, 0, 0, 80, 14, "w", 4, 14, False); [c.ring(c.d.uniform(4, 76), c.d.uniform(3, 11), 1.5, "w3", None, None, T) for _ in range(12)]; [c.shift(c.d.uniform(0, 60), c.d.uniform(0, 13), c.d.uniform(5, 18), T, c.d.choice([1, 1, -1])) for _ in range(60)]; c.rect(0, 0, 80, T * 2, "w6"); c.rect(0, 13.2, 80, .8, "w2"); c.save("od_counter")
    c = Canvas(64, 32, "w2", 824); plank(c, 0, 0, 64, 32, "w", 2, 5); c.rect(0, 0, 64, 1.4, "w4"); [rub(c, c.d.uniform(6, 58), 26, 5, 3, 50) for _ in range(5)]; c.fade(0, 24, 64, 8, -1, 0, .8); c.save("od_skirt")
    c = Canvas(64, 32, "g4", 825)                    # 다다미
    c.rect(0, 0, 64, 32, "o4"); [c.rect(0, y * T * 2, 64, T, c.d.choice(["o3", "w5", "w4"])) for y in range(48)]; [c.shift(c.d.uniform(0, 60), c.d.uniform(0, 31), c.d.uniform(1, 6), T, -1) for _ in range(160)]
    for y in (0, 30.4): c.rect(0, y, 64, 1.6, "g1"); [c.rect(i * 2, y + .5, 1, T, "g3") for i in range(32)]
    c.save("od_tatami")
    c = Canvas(52, 76, "w2", 826)                    # 술병 선반: 됫병이 줄지어 섰다
    plank(c, 0, 0, 52, 76, "w", 1, 9); c.edge(0, 0, 52, 76, "w4", "w0", T * 2)
    for y, h in ((22, 15), (46, 15)):
        c.fade(1, y - 20, 50, 12, -1, 1, 0); x = 2.4
        while x < 46: k = c.d.choice(["g", "o", "g", "b"]); bottle(c, x, y, k, c.d.choice(["s6", "w6", "r3", "s5"]), h, 4.4, 14); x += 5.4
        c.rect(0, y, 52, 1.8, "w4"); c.rect(0, y, 52, T, "w6"); c.fade(0, y + 1.8, 52, 4, -1, 1, 0)
    x = 3
    while x < 46:                                    # 아래 칸: 접시와 대접
        n = c.d.randrange(3, 7); [c.rect(x + q % 2 * .3, 66 - q * 1.1, 7, .8, c.d.choice(["s5", "b4", "s6"])) for q in range(n)]; x += 8.6
    c.rect(0, 67, 52, 1.8, "w4"); c.rect(0, 67, 52, T, "w6"); c.save("od_sake")
    c = Canvas(118, 17, None, 827)                   # 벽에 건 나무 차림패
    c.rect(0, 0, 118, 1, "w3")
    for i, (w, r) in enumerate((("大根", 0), ("玉子", 0), ("牛すじ", 0), ("こんにゃく", 0), ("ちくわ", 0), ("はんぺん", 0), ("昆布", 1), ("がんも", 0), ("厚揚げ", 0), ("つみれ", 0), ("巾着", 0), ("燗酒", 0))):
        x = 1 + i * 9.8; c.rect(x + .6, 1.4, 7, 15, "k0"); c.rect(x, 1, 7, 15, "w5" if i % 3 else "w4"); c.edge(x, 1, 7, 15, "w6", "w2", T); [c.shift(x + c.d.uniform(.4, 6), 2 + c.d.uniform(0, 9), T, c.d.uniform(1, 4), -1) for _ in range(7)]; c.rect(x + 3.2, 1.6, T * 2, T * 2, "k1")
        c.text(w.replace("ー", "ー"), x + 3.5, 9, 3.6 if len(w) < 4 else 2.6, "k0" if not r else "r1", None, "min", down=True, gap=-1.6)
    c.save("od_plaques")
    c = Canvas(23, 33, "w6", 828)                    # 빛바랜 술 광고 그림: 달과 물결
    c.rect(0, 0, 23, 33, "b2"); c.fade(0, 0, 23, 20, -1, 1, 0); c.ring(15, 8, 4, "w6", "w6"); [c.rect(1 + (y * 7 % 5), 15 + y * 1.6, 20 - (y * 5 % 9), T, "b4") for y in range(6)]; c.rect(0, 25, 23, 8, "w5"); c.text("清酒 月の瀬", 11.5, 29, 3.2, "r1", None, "min"); c.edge(0, 0, 23, 33, "w6", "w3", T); [c.shift(c.d.uniform(0, 20), c.d.uniform(0, 32), c.d.uniform(1, 5), T, 1) for _ in range(60)]; c.rect(19, 0, 4, 2, None); c.save("od_poster")
    c = Canvas(12, 15, None, 829); c.turned(6, 0, [(0, 4.8), (.8, 5.6), (2.6, 5.7), (3.2, 5)], "o", 2.2); [c.rect(1.4, .6 + q * .8, 9.2, T, "o1") for q in range(3)]; [c.rect(x, 3.4, 1.6, 11.6, "w3") for x in (1.6, 8.9)]; [c.rect(x, 3.4, T, 11.6, "w4") for x in (1.6, 8.9)]; c.rect(1.6, 10, 8.8, .8, "w2"); c.save("od_stool")


STEW = ("大", "玉", "竹", "蒟", "練", "昆")
def stew(c, n):
    """구리 냄비를 위에서 본 것. 여섯 칸에 건더기가 잠겨 있고 국물이 자글거린다."""
    c.rect(0, 0, 36, 20, "o3"); c.edge(0, 0, 36, 20, "o5", "o1", 1); c.rect(1, 1, 34, 18, "o2")
    for i in range(3):
        for j in range(2):
            x, y = 1.4 + i * 11.4, 1.4 + j * 8.9; k = i + j * 3; c.rect(x, y, 10.6, 8.2, "o2"); c.fade(x, y, 10.6, 8.2, 1, .5, .1)
            if k == 0: [(c.ring(x + 2.8 + a * 5, y + 2.4 + b * 3.7, 1.9, "o4", "w6"), c.ring(x + 2.8 + a * 5, y + 2.4 + b * 3.7, .9, "w5", None, None, T)) for a in range(2) for b in range(2)]
            if k == 1: [c.turned(x + 2 + a * 3.2, y + 1.2 + (a % 2) * 2.6, [(0, .6), (.8, 1.3), (2.2, 1.4), (3.2, .6)], "w", 5) for a in range(3)]
            if k == 2: [(c.rect(x + .8, y + .8 + a * 2.4, 8.4, 1.8, "o4"), c.rect(x + .8, y + .8 + a * 2.4, 8.4, T, "w6"), c.rect(x + 8.4, y + 1.1 + a * 2.4, .8, 1, "o1")) for a in range(3)]
            if k == 3: [c.line(x + 1 + a * 3, y + 6.6, x + 3.6 + a * 3, y + 1.6, "k3", None, 1.6) for a in range(3)]
            if k == 4: [(c.rect(x + 1 + a * 4.6, y + 1.2, 3.6, 5.6, "s6"), c.edge(x + 1 + a * 4.6, y + 1.2, 3.6, 5.6, "s6", "s4", T)) for a in range(2)]
            if k == 5: [(c.rect(x + 1 + a * 3.2, y + 1.4 + b * 3.2, 2.4, 1.6, "g1"), c.rect(x + 1.8 + a * 3.2, y + 1.4 + b * 3.2, .8, 1.6, "g3")) for a in range(3) for b in range(2)]
            c.rect(x + 10.6, y - .4, .8, 9, "o5"); c.rect(x + 11.2, y, T, 8.4, "o1")
    c.rect(1, 9.8, 34, .8, "o5"); c.rect(1, 10.5, 34, T, "o1")
    import random
    d = random.Random(90 + n)
    for _ in range(46): x, y = d.uniform(1.6, 34), d.uniform(1.6, 18); c.rect(x, y, d.choice([T, T * 2]), T, "w6", 60)
    for _ in range(9): c.ring(d.uniform(3, 33), d.uniform(3, 17), d.uniform(.5, 1.), "w6", None, None, T)


def things():
    c = Canvas(13, 32, "o2", 860)                    # 족자: 파도와 달
    c.rect(0, 0, 13, 32, "g1"); c.rect(2, 5, 9, 21, "w6"); c.ring(8, 9, 1.8, "o3", "o4"); [c.line(2.4, 18 + q * 1.8, 6, 16.6 + q * 1.8, "k2", None, T) for q in range(4)]; [c.line(6, 16.6 + q * 1.8, 10.6, 18.6 + q * 1.8, "k2", None, T) for q in range(4)]; c.rect(-1, 0, 15, .9, "w2"); c.rect(0, 31, 13, 1, "w3"); c.save("od_scroll")
    c = Canvas(13, 8, "w3", 861); plank(c, 0, 0, 13, 8, "w", 3, 8, False); c.edge(0, 0, 13, 8, "w5", "w1", T); [c.rect(1 + q * .8, 1.2, T, 5.4, "o4") for q in range(8)]; c.rect(8, 1.2, 4, 2, "o5", 150); c.rect(9.6, 1.2, T, 2, "r3"); c.ring(8.8, 5.4, .8, "w5", "k2"); c.ring(11.2, 5.4, .8, "w5", "k2"); c.save("od_radio")      # 라디오
    c = Canvas(16, 16, "b2", 862); [c.shift(0, y * 1.6, 16, T, 1) for y in range(10)]; [c.shift(x * 1.6, 0, T, 16, -1) for x in range(10)]; c.edge(0, 0, 16, 16, "b3", "b0", T); c.save("od_zabu")
    for n in range(4): c = Canvas(36, 20, None, 840); stew(c, n); c.save(f"od_stew{n}")
    c = Canvas(48, 16, "o2", 845)                    # 구리 냄비의 옆면: 망치 자국과 그을음
    for i in range(24):
        for j in range(8): c.rect(i * 2 + (j % 2), j * 2, 1.4, 1.2, c.d.choice(["o3", "o3", "o2", "o4"]))
    c.rect(0, 0, 48, 1.2, "o5"); c.rect(0, 1.2, 48, T, "o1"); c.fade(0, 7, 48, 9, -1, 0, 1); c.save("od_copper")
    c = Canvas(24, 16, "w5", 846); plank(c, 0, 0, 24, 16, "w", 5, 8, False); c.edge(0, 0, 24, 16, "w6", "w3", T); c.fade(0, 8, 24, 8, -1, 0, .5); c.save("od_lid")
    c = Canvas(12, 6, None, 847); c.turned(6, 2.6, [(0, 5.4), (.8, 5.2), (2.8, 2.6)], "b", 3.4); c.ring(3.6, 2, 1.4, "o4", "w6"); c.turned(7, .4, [(0, .6), (.8, 1.2), (2.2, 1.2)], "w", 5); c.rect(8.2, 1.4, 2.6, 1.2, "k3"); c.rect(1, 2.6, 10, T, "o3"); c.save("od_dish")
    c = Canvas(5, 11, None, 848); c.turned(2.5, .4, [(0, 1.3), (.6, .9), (3, .8), (5, 2), (9, 2.1), (10, 1.5)], "s", 4.4); c.rect(.6, 6.4, 3.8, T, "b3"); c.rect(.6, 7.2, 3.8, T, "b3"); c.save("od_tokkuri")
    c = Canvas(4, 3.4, None, 849); c.turned(2, .2, [(0, 1.7), (2, 1.2), (2.8, .8)], "s", 4.6); c.rect(.5, .4, 3, T, "b3"); c.save("od_choko")
    c = Canvas(6, 9, None, 850); [c.line(1.6 + a * .6, 4, 1 + a * .9, .2, "w5" if a % 2 else "w4", None, T) for a in range(5)]; c.turned(3, 3.4, [(0, 2.2), (5, 2)], "o", 2); c.save("od_sticks")
    c = Canvas(5, 6, None, 851); c.turned(2.5, .4, [(0, .6), (.4, 2), (1.6, 2.2), (4.6, 2)], "r", 2.4); c.line(3, 1, 4.6, -.4, "w4", None, T); c.save("od_jar")
    c = Canvas(26, 15, None, 852)                    # 네모난 술 데우는 통에 담근 술병 넷
    [c.turned(5 + i * 5.2, 0, [(0, 1.1), (.6, .8), (3, .8), (5, 1.8), (8, 1.9)], "s", 4.2) for i in range(4)]; c.rect(1, 6.4, 24, 8, "s3"); c.edge(1, 6.4, 24, 8, "s6", "s1", T * 2); c.rect(1, 8, 24, T, "s5"); c.fade(1, 9, 24, 5, -1, 0, .7); c.save("od_kan")
    c = Canvas(14, 11, None, 853); c.turned(7, 0, [(0, 1.4), (1.2, 1.6), (3.6, 4.4), (6.4, 6.6), (7, 6.8)], "s", 4.4); c.rect(.4, 6.6, 13.2, T * 2, "k2"); c.ring(7, 7.6, 1.9, "o5", "o5", 235); c.save("od_shade", 0)
    c = Canvas(34, 14, "r2", 854)                    # 고타쓰 이불
    c.rect(0, 0, 34, 14, "r1")
    for i in range(6):
        for j in range(3): c.rect(i * 6 + (j % 2) * 3, j * 5, 2.8, 2.4, c.d.choice(["b2", "w4", "r3", "o2", "g2"])); c.rect(i * 6 + (j % 2) * 3 + 1, j * 5 + .8, .8, .8, "w5")
    [c.fade(x, 0, 2.6, 14, -1, .7, .2, True) for x in range(0, 34, 6)]; c.rect(0, 12.8, 34, 1.2, "r0"); c.save("od_quilt")
    c = Canvas(28, 24, "w4", 855); plank(c, 0, 0, 28, 24, "w", 3, 12, False); c.edge(0, 0, 28, 24, "w5", "w1", T * 2); c.save("od_low")
    c = Canvas(9, 6, None, 856); c.turned(4.5, 3, [(0, 4.2), (2.6, 2.6)], "w", 3); [c.turned(x, y, [(0, .8), (.8, 1.6), (2, 1.6), (2.8, .8)], "o", 4) for x, y in ((2.8, 1.2), (6, 1.2), (4.4, .1))]; c.save("od_mikan")
    c = Canvas(14, 22, None, 857)                    # 우산꽂이
    [c.line(3 + i * 2.6, 2 + i % 2, 4 + i * 1.8, 14, k, None, 1.1) for i, k in enumerate(("b2", "k2", "r2", "g2"))]; [c.line(3 + i * 2.6, 2 + i % 2, 2.4 + i * 2.6, 0, "w4", None, T * 2) for i in range(4)]; c.turned(7, 10, [(0, 5.4), (1, 5.7), (11, 4.8)], "o", 1.8); c.save("od_brolly")


# ---- 사람
def longsticks(f, ends, face):
    h = ends[1][0]
    for s in (-1, 1): f.limb(h + V(.006 * s, .04, -.05), h + V(.010 * s, -.13, .13), .006, .005, "stick", push=.03)
def plate(f, ends, face): h = ends[0][0]; f.stack(h + V(.02, .015, .03), h + V(.02, .04, .03), [(0, .03, .03), (1, .070, .060)], "dish")
def shortsticks(f, ends, face):
    h = ends[1][0]
    for s in (-1, 1): f.limb(h + V(.03, .03, -.02), h + V(-.06 + .006 * s, -.01, .06), .008, .006, "stick", push=.03)
def tokkuri(f, ends, face): h = ends[0][0]; f.stack(h + V(.03, -.05, .03), h + V(-.05, .07, .05), [(0, .030, .030), (.5, .034, .034), (.75, .014, .014), (1, .018, .018)], "dish")
def ochoko(f, ends, face): h = ends[1][0]; f.stack(h + V(-.01, .0, .04), h + V(-.01, .035, .04), [(0, .014, .014), (1, .026, .026)], "dish")


SEAT = dict(sit=1, hip=(0, .49, -.03), feet=((-.09, .075, .30), (.11, .075, .26)), pole=(.7, -.8, -.1))
def tend(t):
    """긴 젓가락으로 건더기를 하나씩 뒤집고, 하나를 접시에 덜어 손님 쪽을 본다"""
    x = keys(t, (0, -.16), (.16, -.16), (.24, .04), (.40, .04), (.48, .20), (.60, .20), (.74, -.12), (.92, -.12), (1, -.16)); g = keys(t, (0, 0), (.60, 0), (.72, 1), (.88, 1), (.97, 0)); s = .018 * S_(t, 9) * (1 - g)
    return dict(hip=(.03 * x, .905, 0), lean=.20 - .08 * g, nod=.40 - .24 * g, look=x * .9 + .5 * g, hands=((-.17 + .02 * g, 1.04 + .06 * g, .24), (x + .06, 1.15 + s + .06 * g, .34 - .08 * g)), hold=[longsticks, plate], blink=.78 < t < .82 or .3 < t < .33, mouth=1 if .80 < t < .90 and int(t * 60) % 2 else 0, pole=(.8, -.6, -.3))
def pour(t):
    """옆 사람 잔에 술을 따르고 제 접시로 돌아온다"""
    p = keys(t, (0, 0), (.10, 0), (.24, 1), (.42, 1), (.54, 0)); n = keys(t, (0, 0), (.66, 0), (.74, 1), (.88, 1), (.97, 0))
    return dict(SEAT, lean=.10, twist=-.30 * p, side=-.05 * p, look=-.6 * p + .1 * n, nod=.16 + .1 * p - .06 * n, hands=((-.13 - .20 * p, .92 + .07 * p, .29 + .02 * p), (.14 - .02 * p, .91 + .05 * n, .27)), hold=[tokkuri], mouth=1 if .68 < t < .90 and int(t * 48) % 3 == 0 else 0, blink=.58 < t < .62)
def receive(t):
    """잔을 내밀어 받고, 고개를 젖혀 마시고, 숨을 내쉰다"""
    p = keys(t, (0, 0), (.08, 0), (.20, 1), (.44, 1), (.54, 0)); d = keys(t, (0, 0), (.54, 0), (.64, 1), (.74, 1), (.84, 0))
    return dict(SEAT, lean=.12 - .10 * d + .03 * p, twist=.24 * p, look=.55 * p, nod=.16 - .28 * d + .06 * p, hands=((-.13, .90, .26), (.12 + .12 * p - .09 * d, .92 + .04 * p + .13 * d, .29 - .10 * d)), hold=[ochoko], blink=.62 < t < .84, mouth=1 if .86 < t < .94 else 0)
def blow(t):
    """뜨거운 무를 집어 후후 불고 한입에 넣는다"""
    u = keys(t, (0, 0), (.12, 0), (.24, .8), (.46, .8), (.54, 1), (.60, 1), (.70, 0)); b = .28 < t < .46
    return dict(SEAT, lean=.13 + .03 * u, nod=.30 - .06 * u + (.02 * S_(t, 14) if b else 0), hands=((-.11, .91, .28), (.09 - .06 * u, .92 + .11 * u, .30 - .08 * u)), hold=[shortsticks], mouth=1 if b else 2 if .5 < t < .56 else 1 if .62 < t < .9 and int(t * 40) % 2 else 0, blink=.54 < t < .72)
def doze(t):
    """고타쓰에 발을 넣고 꾸벅거리다 퍼뜩 고개를 든다"""
    n = keys(t, (0, 0), (.55, 1), (.70, 1), (.74, .1), (.90, .1), (1, 0)); return dict(sit=1, hip=(0, .11, -.05), feet=((-.10, .10, .55), (.10, .10, .55)), lean=.10 + .10 * n, nod=.16 + .46 * n, side=.03 * n, hands=((-.10, .40, .26), (.10, .40, .26)), blink=not .74 < t < .88, pole=(.8, -.6, -.2))


DISH = dict(dish="cfd6d8", crust="b9762f", tea="7f9a86")
CAST = {
    "okami": dict(colors=C("dcab8c", "2c2628", "4d5a74", "343a4c", "3a2e2c", over="e2ddd0", trim="e2ddd0", **DISH), top="knit", low="pants", over="apron", hair="bun", fem=True, sleeve="roll", tall=.96, seed=31),
    "clerk_a": dict(colors=C("d2a07c", "262226", "d9dade", "3a3e4c", "2a2424", over="444a5c", **DISH), top="tee", low="pants", over="jacket", hair="short", seed=32),
    "boss": dict(colors=C("c99472", "8a8684", "cdd0d2", "4a4038", "2e2422", over="5e5042", **DISH), top="tee", low="pants", over="jacket", hair="short", fat=1.08, belly=.03, old=1, seed=33),
    "nurse": dict(colors=C("e4b394", "3c2a26", "8a4a44", "3c4252", "4a3630", over="6a6258", scarf="c8b48c", **DISH), top="knit", low="pants", over="coat", hair="bob", fem=True, tall=.95, scarf=1, seed=34),
    "gramps": dict(colors=C("cf9a78", "c4c0ba", "6c6a5c", "4a463e", "3a2e2a", over="4a5648", hat="6a5a48", **DISH), top="knit", low="pants", over="jacket", hat="beanie", hair="short", old=1, tall=.90, seed=35),
}
CLIPS = {
    "okami_tend": ("okami", tend, 48, 9, 16), "clerk_pour": ("clerk_a", pour, 48, 7, 16), "boss_receive": ("boss", receive, 48, 7, 16),
    "nurse_blow": ("nurse", blow, 36, 7, 16), "gramps_doze": ("gramps", doze, 32, 4, 16),
}


def draw(): outside(); room(); things()
