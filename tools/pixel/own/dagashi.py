"""구멍가게 あまやどり 의 그림. 이층집 사이에 낀 납작한 기와집이고, 뒷마당으로 지는 해가 사탕 병을 지나 바닥에 색빛을 떨군다.
꾸밈은 동네 막과자 가게의 정석(유리 뚜껑 나무 상자, 배불뚝이 사탕 병, 벽에 건 뽑기판, 천장에 매단 장난감, 마루 끝에 앉은 할머니, 처마 밑 뽑기 기계와 긴 의자)이다.
원색은 쓰지 않는다. 포장도 장난감도 볕에 바랜 색이다. 상표와 이름은 모두 지어냈다."""
import math

import numpy as np
from brush import CLEAR, STEP, Canvas, HUSH
from own.clock import keep, shape
from parts import mortar, tin
from people import C, S_, V, keys
from ramen import T, plank
from uta import rub

for names, how in (("wall", (.5, 1.0, .85)), ("side", (.5, .8, .8)), ("wood", (.4, 1.0, .95)), ("beam", (.4, .9, .9)), ("ceil", (.45, .95, .9)), ("doma", (.5, .95, .8)), ("tile", (.4, 1., .8)), ("tatami", (.5, .95, 1.1)), ("board", (.4, 1.0, .95)), ("room", (.55, .95, .85))):
    HUSH["dg_" + names] = how
S6 = 1 / 6


def surfaces():
    c = Canvas(96, 96, "w6", 1901); mortar(c, 0, 0, 96, 96, "w", 6); [c.fade(c.d.uniform(-10, 80), c.d.uniform(0, 80), c.d.uniform(20, 44), c.d.uniform(16, 40), c.d.choice([-1, -1, 1]), .5, .1) for _ in range(14)]; c.fade(0, 64, 96, 32, -1, 0, .9); c.drips(0, 0, 96, 26, 50)      # 누렇게 뜬 회벽
    for _ in range(5):
        x, y = c.d.uniform(6, 88), c.d.uniform(10, 86)
        for k in range(22): c.rect(x, y, T * 2, T, "w3"); x += c.d.uniform(-1, 1); y += c.d.uniform(.2, .9)
    c.save("dg_wall")
    c = Canvas(96, 96, "s3", 1902)                                                        # 드러난 이웃집 옆벽: 물결 함석
    for x in np.arange(0, 96, 3): c.rect(x, 0, 1, 96, "s4"); c.rect(x + 2, 0, 1, 96, "s2")
    for y in (0, 48): c.rect(0, y, 96, T * 2, "k2"); [c.px(x, y + 2, "k1") for x in range(4, 96, 12)]; c.fade(0, y, 96, 20, -1, .6, 0)
    for _ in range(9): x = c.d.uniform(0, 88); y = c.d.choice([0, 48]); [c.rect(x + c.d.gauss(0, 2.4), y + abs(c.d.gauss(0, 12)), T * c.d.choice([1, 2]), c.d.uniform(1, 6), c.d.choice(["o1", "w3", "o0", "r1"])) for _ in range(46)]
    c.save("dg_side")
    c = Canvas(96, 48, "w4", 1903); plank(c, 0, 0, 96, 48, "w", 3, 12, False); c.save("dg_wood"); c = Canvas(96, 48, "w2", 1904); plank(c, 0, 0, 96, 48, "w", 2, 12, False); c.save("dg_beam")
    c = Canvas(64, 64, "w3", 1905); plank(c, 0, 0, 64, 64, "w", 3, 10); [c.fade(c.d.uniform(-10, 50), c.d.uniform(0, 50), c.d.uniform(12, 30), c.d.uniform(10, 24), -1, .5, .1) for _ in range(6)]; c.save("dg_ceil")
    c = Canvas(96, 96, "w4", 1906)                                                        # 다진 흙바닥(土間). 드나드는 길이 닳아 번들거린다
    for _ in range(26): c.fade(c.d.uniform(-10, 80), c.d.uniform(0, 80), c.d.uniform(14, 44), c.d.uniform(10, 34), c.d.choice([1, -1, -1]), .5, .1)
    [c.px(c.d.uniform(0, 95), c.d.uniform(0, 95), c.d.choice(["w3", "w5", "s3", "s4", "w3"])) for _ in range(1500)]
    for _ in range(9):
        x, y = c.d.uniform(0, 90), c.d.uniform(0, 90)
        for k in range(26): c.rect(x, y, T * c.d.choice([1, 2]), T, "w2"); x += c.d.uniform(-.8, 1.1); y += c.d.uniform(-.7, .9)
    c.save("dg_doma")
    c = Canvas(48, 32, "k2", 1907)                                                        # 이끼 낀 기와
    for x in range(0, 48, 8):
        for y in range(0, 32, 8): c.rect(x, y, 8, 8, f"s{c.d.choice([2, 2, 3])}"); c.rect(x + 5, y, 3, 8, "s3"); c.rect(x + 5, y, T, 8, "k1"); c.rect(x + 6, y, T, 8, "s5"); c.rect(x, y + 7, 8, 1, "k0"); c.rect(x, y + 6.6, 8, T, "s4"); c.fade(x, y, 8, 3, -1, .8, 0)
    [c.rect(c.d.uniform(0, 47), c.d.choice([6, 14, 22, 30]) + c.d.gauss(0, .8), T * c.d.choice([1, 2, 3]), T, c.d.choice(["g3", "g4", "g2", "g3"])) for _ in range(240)]; c.save("dg_tile")
    c = Canvas(64, 32, "w6", 1908); [c.shift(c.d.uniform(-4, 60), y, c.d.uniform(4, 18), T, c.d.choice([-1, -1, 0])) for y in np.arange(0, 32, T) for _ in range(3)]
    for y in (0, 30.4): c.rect(0, y, 64, 1.6, "g1"); [c.rect(x, y + .5, T * 2, T * 2, "g3") for x in range(1, 64, 3)]
    c.save("dg_tatami"); c = Canvas(96, 16, "w4", 1909); plank(c, 0, 0, 96, 16, "w", 4, 16, False); [c.shift(c.d.uniform(0, 84), c.d.uniform(0, 15), c.d.uniform(4, 14), T, c.d.choice([1, -1])) for _ in range(40)]; rub(c, 40, 8, 26, 5, 300, 1); c.save("dg_board")
    c = Canvas(96, 80, "g4", 1910); c.rect(0, 0, 96, 80, "s4"); mortar(c, 0, 0, 96, 80, "s", 4); c.fade(0, 0, 96, 30, -1, .8, 0); c.drips(0, 0, 96, 20, 40); c.save("dg_room")      # 안방의 모래벽
    c = Canvas(16, 16, "k1", 1911); c.specks(0, 0, 16, 16, 24, 1); c.save("dg_iron", .5); c = Canvas(16, 16, "s4", 1912); [c.shift(c.d.uniform(0, 12), c.d.uniform(0, 15), c.d.uniform(2, 6), T, c.d.choice([1, -1])) for _ in range(20)]; c.save("dg_steel", .5)


def fronts():
    c = Canvas(39, 72, "w3", 1920); plank(c, 0, 0, 39, 72, "w", 3, 6); c.edge(0, 0, 39, 72, "w5", "k1", T * 2)      # 유리 미닫이 한 짝. 아래 널은 신발에 차여 닳았다
    c.rect(3, 3, 33, 45, None); c.rect(19, 3, 1, 45, "w3"); c.rect(19, 3, T, 45, "w5"); [c.rect(3, y, 33, 1, "w3") or c.rect(3, y, 33, T, "w5") for y in (17.4, 32.6)]
    rub(c, 8, 64, 10, 6, 300, 1); c.fade(0, 60, 39, 12, -1, 0, .9); c.rect(1, 34, 1.3, 7, "k0"); c.edge(1, 34, 1.3, 7, None, "o3", T); c.rect(3, 48, 33, T * 2, "k0"); c.save("dg_door")
    c = Canvas(112, 22, "w5", 1921); plank(c, 0, 0, 112, 22, "w", 5, 22, False); c.fade(0, 0, 112, 22, -1, .1, .4); c.edge(0, 0, 112, 22, "w5", "k1", T * 2)      # 처마 위 나무 간판. 먹이 빗물에 바랬다
    c.text("駄菓子", 18, 11, 9.4, "r1", None, "min", bold=1); [c.text(q, 42 + i * 14, 11.2, 14, "k1", None, "min", bold=1) for i, q in enumerate("あまやどり")]; [c.shift(c.d.uniform(0, 108), c.d.uniform(0, 21), c.d.uniform(2, 11), T, c.d.choice([1, 1, -1])) for _ in range(240)]; c.save("dg_name", .8)
    c = Canvas(12, 30, "s6", 1922); c.rect(0, 0, 12, 1.4, "w3"); [c.text(q, 6, 5.4 + i * 6.4, 5.6, "r2" if i < 2 else "k1", None, "min", bold=1) for i, q in enumerate("くじあり")]; c.fade(0, 14, 12, 16, -1, 0, .7); keep(c, [(0, 0), (12, 0), (11.6, 29), (7, 30), (0, 29.4)]); c.save("dg_flag")
    c = Canvas(17, 38, "r2", 1923); c.fade(0, 0, 17, 38, 0); c.edge(0, 0, 17, 38, "r3", "k0", T * 2)      # 뽑기 기계. 칠이 분홍으로 바랬다
    c.rect(1.6, 6, 13.8, 14.6, "k1"); c.rect(2, 1.2, 13, 3.8, "s5"); c.text("ガチャ", 8.5, 3.1, 3, "r2")
    for _ in range(46):
        x, y = c.d.uniform(2.8, 14.2), 20 - abs(c.d.gauss(0, 5.4))
        if y > 8: k = c.d.choice(["o4", "s6", "p1", "b4", "t4", "r3", "o3"]); c.ring(x, y, 1.5, k, k); c.rect(x - 1.4, y, 2.8, T, "k2"); c.rect(x - .8, y - 1, T * 2, T, "s6")
    c.edge(1.6, 6, 13.8, 14.6, "k0", "s5", T * 2); c.line(4, 7, 3, 17, "s6", None, T); c.line(5, 7, 4.4, 12, "s5", None, T); c.ring(8.5, 26.6, 3.4, "k1", "s4"); c.rect(5.6, 26, 5.8, 1.3, "s6"); c.rect(5.6, 27, 5.8, T, "k1"); c.rect(3, 31.6, 11, 4.8, "k0"); c.edge(3, 31.6, 11, 4.8, "k1", "s4", T * 2); c.rect(12.8, 23, 1, 2.6, "k0"); c.text("百円", 4, 23.6, 2, "s6")
    [c.shift(c.d.uniform(0, 16), c.d.uniform(0, 37), c.d.uniform(.6, 3), T, c.d.choice([1, 1, -1])) for _ in range(90)]; c.save("dg_gacha", .7)
    c = Canvas(16, 38, "r2", 1924); c.edge(0, 0, 16, 38, "r3", "k0", T * 2); [c.shift(c.d.uniform(0, 12), c.d.uniform(0, 37), c.d.uniform(1, 5), T, c.d.choice([1, -1])) for _ in range(60)]; c.fade(0, 26, 16, 12, -1, 0, .8); c.save("dg_red")
    c = Canvas(60, 14, "b2", 1925); plank(c, 0, 0, 60, 14, "b", 3, 4.6, False); [c.rect(c.d.uniform(0, 58), c.d.uniform(0, 14), c.d.uniform(1, 7), T, c.d.choice(["w4", "w3", "b2"])) for _ in range(130)]; rub(c, 18, 7, 9, 5, 160, 1); c.save("dg_bench")      # 물 빠진 푸른 칠의 긴 의자
    c = Canvas(20, 20, None, 1926)                                                        # 바람개비
    for i in range(4):
        a = i * math.pi / 2; k = ("r3", "s6", "b4", "o4")[i]; p = lambda r, t: (10 + r * math.cos(a + t), 10 + r * math.sin(a + t)); m = shape(c, [(10, 10), p(9.4, 0), p(8.8, .72)]); c.a[m] = STEP[k]; m = shape(c, [(10, 10), p(9.4, 0), p(5, .1), p(4, -.3)]); c.a[m] = STEP[k[0] + str(int(k[1]) - 1)]
    c.ring(10, 10, 1.2, "o3", "o4"); c.save("dg_wheel", .3)


NAMES = "うめ きなこ ラムネ ふがし するめ あんず こんぶ のしいか ソース 黒糖 はっか いも けん玉 みかん 水飴 粉末".split()
def packs():
    """낱봉지 열여섯 가지. 투명한 창으로 속이 비치거나, 꼭지를 접었거나, 상자다. 색은 모두 한 번씩 볕에 바랬다"""
    d0 = [("r3", "s6"), ("o3", "k1"), ("b4", "s6"), ("w3", "s6"), ("o4", "r2"), ("p1", "s6"), ("g2", "o5"), ("s5", "r2"), ("r2", "o5"), ("w2", "o4"), ("t3", "s6"), ("v3", "s6"), ("s6", "r2"), ("o4", "g1"), ("s5", "b1"), ("t4", "r1")]
    for n, (k, ink) in enumerate(d0):
        w, h = [(3, 4), (2.4, 4.6), (3.4, 3), (2, 5)][n % 4]; c = Canvas(w, h, k, 1930 + n, scale=9); u = 1 / 9; lo = int(k[1])
        if n % 4 == 0:
            c.rect(.4, h * .50, w - .8, h * .40, f"{k[0]}{max(0, lo - 1)}")
            for _ in range(20): q = c.d.choice(["o4", "o5", "r3", "s6", "p2", "w5"]); c.ring(c.d.uniform(.6, w - .6), c.d.uniform(h * .54, h * .84), .24, q, q)
            c.edge(.4, h * .50, w - .8, h * .40, "k1", f"{k[0]}{lo + 1}", u); [c.rect(x, 0, u, .36, f"{k[0]}{lo + 1}") for x in np.arange(0, w, u * 2)]
        elif n % 4 == 1: [c.rect(0, y, w, u * 2, f"{k[0]}{lo + 1}") for y in np.arange(.5, h, .8)]; c.rect(.2, h * .16, w - .4, h * .52, k); c.ring(w / 2, h * .80, .55, ink, "s6")
        elif n % 4 == 2: c.line(0, h, w, 0, f"{k[0]}{lo + 1}", None, .5); c.ring(w * .78, h * .74, .5, "o4", "o4")
        else: c.rect(0, 0, w, .7, f"{k[0]}{max(0, lo - 1)}"); c.rect(0, h - .6, w, .6, f"{k[0]}{max(0, lo - 1)}")
        t = NAMES[n]; s = min(1.5, (w - .3) / len(t) * 1.02) if n % 4 in (0, 2) else min(1.5, h * .5 / len(t))
        if n % 4 in (0, 2): c.text(t, w / 2, h * (.27 if n % 4 == 0 else .40), s, ink, None, "min" if n % 3 else "go")
        else: [c.text(q, w / 2, h * .22 + s * (i + .4), s, ink, None, "min") for i, q in enumerate(t)]
        c.shift(u, .2, u * 2, h - .5, 1); c.shift(w * .62, .4, u, h * .7, 1); c.edge(0, 0, w, h, f"{k[0]}{lo + 1}", f"{k[0]}{max(0, lo - 1)}", u); [c.shift(c.d.uniform(0, w), c.d.uniform(0, h), c.d.uniform(.1, .8), u, c.d.choice([1, -1])) for _ in range(16)]; c.save(f"dg_pack{n}", .4)
    for n, words in enumerate(("うめ 十円", "ふ菓子 三十円", "きなこ棒 二十円", "ラムネ 五十円", "くじ 三十円", "いか 二十円")):      # 손으로 쓴 값표
        a, b = words.split(); c = Canvas(7, 3.6, "s6", 1950 + n, scale=6); c.text(a, 3.5, 1.2, min(1.7, 6.4 / len(a)), "k1", None, "min"); c.text(b, 3.5, 2.7, 1.3, "r2", None, "min"); c.edge(0, 0, 7, 3.6, None, "w4", S6); c.fade(0, 0, 7, 3.6, -1, .2, .1); c.save(f"dg_tag{n}", .4)


def jars():
    """배불뚝이 유리병에 담긴 사탕. 가로가 둘레다. 뒤에서 볕이 들어 사탕이 스스로 빛나듯 밝다"""
    kinds = [["r3", "r4", "p1"], ["o4", "o5", "o3"], ["t3", "t4", "g5"], ["b4", "b5", "b3"], ["w2", "w3", "o1"], ["s6", "p2", "s5"], ["r3", "o4", "t4", "s6"], ["v3", "v4", "v2"]]
    for n, ks in enumerate(kinds):
        c = Canvas(30, 11, None, 1960 + n, scale=6); top = 3.4 + (n * 7 % 5) * .55
        for j, y in enumerate(np.arange(10.6, top, -.62)):
            for i in range(31):
                x = (i + (j % 2) * .5) * 1. + c.d.uniform(-.2, .2); k = c.d.choice(ks); g = 150 + c.d.randrange(80); yy = y + c.d.uniform(-.15, .15)
                if n == 4: c.rect(x, yy - .2, 1.1, .4, k, g // 2)
                else: c.ring(x, yy, .54, k[0] + str(max(0, int(k[1]) - 1)), k, g, S6 * 1.4); c.rect(x - .24, yy - .3, S6, S6, "s6", 240); c.rect(x + .1, yy + .2, S6 * 2, S6, k[0] + str(max(0, int(k[1]) - 1)), g // 2)
        for x in (3.4, 13.2, 23.4): c.rect(x, .6, S6, 6.4, "s6", 170); c.rect(x + S6, 2.4, S6, 3, "s6", 200); c.rect(x + .7, 1, S6, 3, "b5", 100); c.rect(x + 4.4, 1.4, S6, 7.6, "b4", 80)      # 유리에 앉은 빛줄기
        [c.rect(0, y, 30, S6, "b4", 110) for y in (.1, 10.8)]; c.save(f"dg_jar{n}", .2)
    c = Canvas(12, 4, "s5", 1969); c.rect(0, 0, 12, T, "s6"); [c.rect(x, 0, T, 4, "s3") for x in np.arange(0, 12, .9)]; c.save("dg_lid", .4)
    # 병을 지난 볕이 바닥에 떨구는 색. 등의 빛판으로 쓴다
    c = Canvas(48, 48, "k0", 1970, scale=6); hue = ["r3", "b4", "o4", "t4", "p1", "b5", "g5", "v4"]
    c.rect(3, 9, 42, 30, "o3"); [c.rect(x, 9, 1.2, 30, "k0") for x in (3, 16.4, 30, 43.8)]
    for j in range(3):
        c.rect(3, 17.6 + j * 10, 42, 1.4, "k0")
        for i in range(7): x = 7 + i * 5.7; k = hue[(i * 3 + j * 5) % 8]; y = 10.4 + j * 10; c.rect(x - 2.2, y + 1.8, 4.6, 5.6, k); c.rect(x - 1.5, y + .9, 3.2, 1, k); c.rect(x - 1.2, y, 2.6, .9, "k1"); c.rect(x - 1.1, y + 2.6, .8, 3.4, "s6")
    c.save("dg_rays", 0)


def goods():
    c = Canvas(24, 33, "s5", 1980); c.edge(0, 0, 24, 33, "s6", "w3", T); c.rect(0, 0, 24, 6, "r2"); c.text("当りくじ", 12, 3.1, 4.4, "o5", None, "min", bold=1)      # 벽에 건 종이 뽑기판
    for j in range(6):
        for i in range(6): x, y = 1.4 + i * 3.7, 7.4 + j * 4.1; torn = c.d.random() < .3; c.rect(x, y, 3.1, 3.5, "k1" if torn else c.d.choice(["o5", "s6", "p2", "b5"])); torn or c.text(str(j * 6 + i + 1), x + 1.6, y + 1.8, 1.8, "r2"); torn and c.rect(x, y + 2.8, 3.1, .8, "s6"); c.edge(x, y, 3.1, 3.5, None, "w4", T)
    c.save("dg_kuji", .6)
    for n, (k, w, i2) in enumerate((("s6", "龍", "r2"), ("r2", "寿", "s6"))):                # 벽의 연
        c = Canvas(18, 24, k, 1982 + n); c.text(w, 9, 12, 16, i2, None, "min", bold=1); c.rect(0, 0, 18, 2.4, "b2"); c.rect(0, 21.6, 18, 2.4, "b2"); [c.shift(x, 0, T, 24, -1) for x in (4.5, 9, 13.5)]; [c.shift(0, y, 18, T, -1) for y in (8, 16)]; c.edge(0, 0, 18, 24, "w5", "w3", T); c.fade(0, 0, 18, 24, -1, .1, .4); c.save(f"dg_kite{n}", .7)
    c = Canvas(15, 18, None, 1984); m = shape(c, [(2, 5), (.6, 0), (5, 3), (10, 3), (14.4, 0), (13, 5), (13, 11), (9, 17), (6, 17), (2, 11)]); c.a[m] = STEP["s6"]; c.line(3.4, 8, 6, 9.4, "k0", None, T * 2); c.line(11.6, 8, 9, 9.4, "k0", None, T * 2); c.rect(6.8, 14, 1.4, 1, "k0"); c.line(1.6, 1.4, 3.6, 4, "r2", None, T * 3); c.line(13.4, 1.4, 11.4, 4, "r2", None, T * 3); c.rect(7, 4, 1, 3, "r2"); [c.line(3, 11 + i, 5.6, 11.6 + i * .5, "r2", None, T) or c.line(12, 11 + i, 9.4, 11.6 + i * .5, "r2", None, T) for i in range(2)]; c.fade(8, 3, 7, 14, -1, 0, .8, across=True); c.save("dg_fox", .5)      # 여우 가면
    c = Canvas(16, 16, None, 1985); c.ring(8, 8, 7.4, "r3", "r3")                             # 종이풍선
    for i, k in enumerate(("r3", "s6", "o4", "s6", "b3", "s6")): x = 8 + 7.4 * math.sin(-math.pi / 2 + i * math.pi / 6); x2 = 8 + 7.4 * math.sin(-math.pi / 2 + (i + 1) * math.pi / 6); sub = c.box(x, 0, x2 - x, 16); mm = c.a[sub] != CLEAR; c.a[sub][mm] = STEP[k]
    c.fade(8, 0, 8, 16, -1, 0, 1, across=True); c.fade(0, 9, 16, 7, -1, 0, .8); c.ring(8, 1.2, 1.2, "o3", "o4"); c.save("dg_balloon", .5)
    for n in range(4):                                                                       # 종이에 붙여 매단 잔장난감
        c = Canvas(10, 15, ("s5", "o4", "b4", "s6")[n], 1986 + n); c.rect(0, 0, 10, 3.2, ("r2", "r2", "s6", "b2")[n]); c.text(("ビー玉", "こま", "めんこ", "竹とんぼ")[n], 5, 1.7, 2.2, ("s6", "s6", "b1", "s6")[n]); c.ring(5, .6, .4, "k0", "k0")
        for j in range(3):
            for i in range(3): x, y = 2 + i * 3, 5.4 + j * 3.4; k = c.d.choice(["r3", "t4", "b3", "o3", "w4", "s6"]); c.ring(x, y, 1.15, "k1", k); c.rect(x - .5, y - .6, T, T, "s6")
        c.shift(1, 3.4, T, 11, 1); c.shift(6.8, 3.4, T, 11, 1); c.edge(0, 0, 10, 15, None, "w3", T); c.save(f"dg_toy{n}", .4)
    c = Canvas(26, 58, "b3", 1990); c.edge(0, 0, 26, 58, "b5", "k0", T * 2); c.rect(0, 0, 26, 8, "s6"); c.text("冷たいラムネ", 13, 4, 3.8, "b2", None, "min"); c.rect(1.8, 9, 22.4, 40, "k1", 0)      # 유리문 냉장고
    for j in range(4):
        y = 18.4 + j * 9.6; c.rect(1.8, y, 22.4, .7, "s5", 40)
        for i in range(8): x = 3.1 + i * 2.75; k = ("b5", "t4", "o4", "s6")[(j + i // 4) % 4]; c.rect(x, y - 6.2, 1.9, 6.2, k, 120); c.rect(x + .4, y - 8, 1.1, 2, k, 120); c.rect(x + .4, y - 8.2, 1.1, .8, ("r2", "s6")[j % 2], 60); c.rect(x + .3, y - 5.4, T, 5, "s6", 190); c.rect(x, y - 3.6, 1.9, 1.5, "s6", 90)
    c.rect(1.8, 9, T, 40, "s6", 160); c.light(1.8, 9, 22.4, 1, 220); c.edge(1.8, 9, 22.4, 40, "k0", "s4", T * 2); c.rect(24.4, 26, .9, 7, "s6"); c.rect(0, 50, 26, 8, "b2"); [c.rect(3, y, 20, T, "k0") for y in np.arange(51.6, 57, 1.1)]; c.save("dg_fridge", .5)
    c = Canvas(44, 27, "s6", 1991); c.edge(0, 0, 44, 27, "s6", "s3", T * 2); c.rect(0, 5, 44, 5, "b3"); c.text("アイスクリーム", 22, 7.6, 4.2, "s6"); c.fade(0, 14, 44, 13, -1, 0, .8); [c.rect(c.d.uniform(0, 43), 27 - abs(c.d.gauss(0, 3)), T * 2, T, c.d.choice(["o1", "o2", "w3"])) for _ in range(130)]; c.save("dg_ice", .5)      # 아이스크림 냉동고
    c = Canvas(20, 16, "k1", 1992); c.rect(0, 0, 20, 16, "w2"); c.edge(0, 0, 20, 16, "w4", "k0", T * 2); c.rect(1.4, 1.6, 13, 12, "k0"); c.rect(2, 2.2, 11.8, 10.8, "b4", 180); c.rect(2, 9, 11.8, 4, "t3", 150); c.rect(6, 5, 2.4, 6, "k2", 60); c.rect(9.6, 6, 2, 5, "r2", 120); [c.rect(2, y, 11.8, T, "b5", 200) for y in np.arange(2.4, 13, 1.1)]; c.ring(17, 4, 1.3, "k0", "s4"); c.ring(17, 8, 1.3, "k0", "s4"); [c.rect(15.6, y, 3, T, "k0") for y in (11, 12, 13)]; c.save("dg_tv", .3)      # 안방의 작은 텔레비전
    c = Canvas(40, 40, "r1", 1993); [c.rect(x, y, 4, 4, ("r2", "b2", "r2", "o2")[(x // 5 + y // 5) % 4]) for x in range(0, 40, 5) for y in range(0, 40, 5)]; [c.rect(x + 1, y + 1, 2, 2, "s5") for x in range(0, 40, 10) for y in range(0, 40, 10)]; c.save("dg_quilt", .8)
    c = Canvas(24, 24, "v2", 1994); [c.shift(0, y * T, 24, T, (0, 1, 0, -1)[y % 4]) for y in range(72)]; rub(c, 12, 11, 8, 7, 140, 1); c.edge(0, 0, 24, 24, "v3", "k0", T * 2); c.save("dg_pad")
    c = Canvas(18, 27, "s6", 1995); c.rect(0, 0, 18, 11, "t3"); c.ring(12, 4, 2, "o4", "o4"); [c.line(x, 11, x + 3, 6 + x % 3, "g2", None, T * 2) for x in range(0, 17, 3)]; c.text("十月", 9, 13.4, 3, "r2", None, "min"); [c.text(str(j * 7 + i + 1), 1.8 + i * 2.4, 16.6 + j * 2.3, 1.7, "r2" if i == 0 else "k1") for j in range(4) for i in range(7)]; c.edge(0, 0, 18, 27, None, "w4", T); c.save("dg_calendar", .4)
    c = Canvas(40, 46, "w2", 1996); plank(c, 0, 0, 40, 46, "w", 2, 10, False); [c.edge(x, y, w, h, "w4", "k0", T * 2) or c.ring(x + w / 2, y + h / 2, .8, "k0", "o3") for x, y, w, h in ((1, 28, 18.6, 8), (20.4, 28, 18.6, 8), (1, 37, 38, 8))]; c.rect(1, 2, 38, 24, "k1"); [c.rect(1, y, 38, .8, "w4") for y in (13, 25)]
    for i in range(11): c.rect(2.4 + i * 3.3, 13 - (2 + i % 3), 2.4, 2 + i % 3, c.d.choice(["s6", "b3", "s5", "r2"])); c.rect(2.4 + i * 3.3, 25 - (4 + i % 4), 2.2, 4 + i % 4, c.d.choice(["t2", "s6", "o3", "w4"]))
    c.save("dg_chest")                                                                       # 찻장
    c = Canvas(18, 9, None, 1997)                                                            # 방석에 말린 얼룩 고양이
    m = shape(c, [(1, 8.6), (.6, 6), (2, 3.4), (5, 1.8), (10, 1.4), (13, 2.2), (13.6, .8), (14.6, 2.2), (16.4, 2.2), (17, .9), (17.6, 3), (17.4, 5.6), (15.6, 7), (16.6, 8.6)]); c.a[m] = STEP["w5"]
    for pts, k in (([(4, 2), (8, 1.6), (7, 5), (3, 5)], "o2"), ([(9.6, 1.6), (12.4, 2.2), (11, 5.4), (9.4, 5)], "k2"), ([(13.6, .8), (15.2, 2.2), (14.4, 4), (13, 3)], "k2"), ([(1, 8.6), (.6, 6), (2, 5), (4, 8.6)], "k2")): q = shape(c, pts) & m; c.a[q] = STEP[k]
    c.fade(0, 5, 18, 4, -1, 0, .8); c.line(14.2, 4.6, 15.2, 4.9, "k0", None, T); c.line(16.2, 4.9, 17, 4.6, "k0", None, T); c.rect(15.5, 5.4, T * 2, T, "p1"); c.line(3, 7.6, 12, 7.9, "w3", None, T); c.save("dg_cat", .8)
    c = Canvas(14, 9, None, 1998); c.turned(7, 0, [(0, .6), (1.2, .8), (1.4, 1.8), (2.8, 5.6), (4, 6.6), (4.6, 6.8)], "s", 5); c.ring(7, 6, 2., "o5", "o5", 235); c.save("dg_lamp", .3)
    c = Canvas(192, 144, "o3", 1999, scale=3)                                                # 뒷마당. 지는 해, 판자 울, 감나무
    c.rect(0, 0, 192, 60, "o5"); c.rect(0, 60, 192, 40, "o4"); c.fade(0, 20, 192, 41, -1, 0, 1); c.fade(0, 62, 192, 60, -1, 0, 1); c.fade(0, 96, 192, 48, -1, 0, 1)
    for y in range(144): c.light(0, y, 192, 1, 215 - y)
    for _ in range(26): x, y = c.d.uniform(-10, 180), c.d.uniform(6, 80); c.rect(x, y, c.d.uniform(14, 60), c.d.uniform(.6, 2.4), c.d.choice(["o4", "r5", "o5", "p2"]), 170)
    c.ring(70, 62, 12, "o5", "o5", 255); c.save("dg_dusk", .3)
    c = Canvas(192, 46, "w2", 2000); plank(c, 0, 0, 192, 46, "w", 2, 7); [c.rect(x, 0, T * 2, 46, None) for x in range(0, 192, 7)]; [c.rect(0, y, 192, 2, "w1") for y in (8, 36)]; c.fade(0, 20, 192, 26, -1, 0, .7); c.save("dg_fence")
    for n in range(2):
        c = Canvas(120, 150, None, 2001 + n); d = c.d
        def grow(x, y, a, l, w):
            x2, y2 = x + math.cos(a) * l, y - math.sin(a) * l; c.line(x, y, x2, y2, "k1", None, max(T * 2, w)); w > .8 and c.line(x - w * .2, y, x2 - w * .2, y2, "w2", None, T)
            if l > 6: [grow(x2, y2, a + d.uniform(.25, .75) * s, l * d.uniform(.62, .82), w * .66) for s in ((1, -1) if d.random() < .85 else (d.choice([1, -1]),))]
            else:
                for _ in range(5): q, r = x2 + d.gauss(0, 3.4), y2 + d.gauss(0, 3); c.rect(q, r, d.uniform(.6, 2.2), d.uniform(.5, 1.3), d.choice(["g2", "o1", "r2", "g1", "o2"]))
                if d.random() < .5: q, r = x2 + d.gauss(0, 2), y2 + 2.4; c.ring(q, r, 1.7, "r3", "r4"); c.rect(q - .5, r - 2, 1.2, .7, "g2"); c.rect(q - .8, r - .7, T * 2, T, "o5")
        grow(60, 150, math.pi / 2 + (.1, -.12)[n], 34, 5); c.save(f"dg_kaki{n}", .5)
    c = Canvas(40, 26, None, 2003); c.rect(0, 1, 40, T, "k1"); [c.rect(x, 1.2, w, h, k) or c.fade(x, 1.2 + h * .4, w, h * .6, -1, 0, .7) or c.shift(x + w * .3, 2, T, h - 2, -1) for x, w, h, k in ((3, 9, 18, "s6"), (14, 7, 12, "b4"), (23, 5, 9, "s5"), (30, 8, 20, "r3"))]; c.save("dg_laundry")
    c = Canvas(10, 8, "o3", 2004); c.edge(0, 0, 10, 8, "o4", "w2", T * 2); c.text("銭", 5, 4, 5, "k1", None, "min"); c.save("dg_till"); c = Canvas(12, 14, "s6", 2005); c.fade(0, 0, 12, 14, 0); [c.rect(x, 0, T, 14, "s5") for x in range(1, 12, 2)]; c.save("dg_paper", .4)


# ---- 사람
YARN = dict(yarn="8a4a4a", stick="d8c08a", glass="a8c4bc", pack="c8a24a", bagc="d8ccb0")
def knitting(f, ends, face):
    a, b = ends[0][0], ends[1][0]; m = (a + b) / 2 + V(0, -.02, .02); f.stack(m + V(0, -.16, -.02), m, [(0, .09, .02), (.6, .10, .02), (1, .09, .02)], "yarn", push=.02); f.limb(a, b + V(.05, .07, .03), .004, .004, "stick", push=.05); f.limb(b, a + V(-.05, .07, .03), .004, .004, "stick", push=.05)
def doze(t):
    """마루 끝에 앉아 뜨개질을 한다. 손이 느려지다 꾸벅 졸고, 화들짝 깨어 안경 너머로 가게를 한 번 살핀다"""
    z = keys(t, (0, 0), (.38, 0), (.52, .7), (.55, .5), (.66, 1), (.70, 1), (.72, 0)); s = keys(t, (0, 0), (.73, 0), (.77, 1), (.90, 1), (.97, 0)); w = (1 - z) * (1 - s) * S_(t, 14); return dict(sit=1, hip=(0, .46, -.04), feet=((-.09, .08, .22), (.09, .08, .20)), lean=.14 + .12 * z - .08 * s, nod=.24 + .34 * z - .26 * s, look=.45 * s * math.sin(t * 40), hands=((-.09, .66 + .012 * w, .24), (.09, .66 - .012 * w, .25)), hold=[knitting], blink=z > .35, pole=(.9, -.5, -.3))
def packet(f, ends, face): p = ends[1][0]; f.stack(p + V(-.01, .0, .02), p + V(-.01, .09, .03), [(0, .030, .010), (1, .032, .008)], "pack", push=.03)
def basket(f, ends, face): packet(f, ends, face); p = ends[0][0]; f.stack(p + V(.02, -.09, .03), p + V(.02, .0, .03), [(0, .07, .05), (1, .10, .07)], "bagc", push=.02)
def crouch(t):
    """넥타이를 맨 퇴근길의 어른이 쪼그려 앉아 봉지를 하나 집어 들고 오래 들여다본다. 제자리에 두고 다른 것을 집는다"""
    u = keys(t, (0, 0), (.10, 0), (.22, 1), (.58, 1), (.70, 0), (.86, 0), (1, 0)); r = keys(t, (0, 1), (.08, 1), (.16, .3), (.60, .3), (.72, 1), (.80, .8), (.9, 1)); return dict(sit=1, hip=(0, .34, -.10), feet=((-.13, .06, .10), (.13, .06, -.02)), lean=.34 - .10 * u, nod=.16 + .10 * u, look=.25 * (1 - u) * S_(t, 2), hands=((-.16, .56, .26), (.14 - .08 * u, .60 + .16 * u, .30 + .16 * r - .06 * u)), hold=[basket], mouth=1 if .40 < t < .46 else 0, blink=.30 < t < .33 or .62 < t < .65, pole=(1., -.5, .1))
def marble(f, ends, face): p = ends[1][0]; d = V(0, .9, .42) if p[1] < .96 else V(0, -.35, .94) * -1; d = d / np.linalg.norm(d); f.limb(p - d * .06, p + d * .05, .026, .026, "glass", push=.03); f.limb(p + d * .05, p + d * .11, .015, .014, "glass", push=.03)
def ramune(t):
    """긴 의자에 앉아 다리를 흔들며 라무네를 마신다. 병을 눈높이로 들어 구슬을 본다"""
    u = keys(t, (0, 0), (.18, 0), (.28, 1), (.42, 1), (.52, 0)); g = keys(t, (0, 0), (.58, 0), (.68, 1), (.88, 1), (.97, 0)); return dict(sit=1, hip=(0, .44, -.06), feet=((-.08, .13 + .03 * S_(t, 6), .24 + .06 * S_(t, 6)), (.08, .13 - .03 * S_(t, 6), .24 - .06 * S_(t, 6))), lean=.02 + .04 * g, nod=.06 - .30 * u - .12 * g, look=.10 * S_(t), hands=((-.10, .58, .20), (.10 - .06 * u - .02 * g, .62 + .30 * u + .30 * g, .22 - .04 * u + .06 * g)), hold=[marble], mouth=2 if .28 < t < .42 else 0, blink=.10 < t < .12 or .54 < t < .57)
def reach(t):
    """까치발로 뽑기판의 종이를 하나 뜯어 펴 보고, 어깨를 늘어뜨렸다가 다시 고른다"""
    u = keys(t, (0, 0), (.10, 1), (.34, 1), (.42, 0), (.92, 0), (1, 0)); o = keys(t, (0, 0), (.42, 0), (.50, 1), (.72, 1), (.80, 0)); return dict(hip=(0, .90 + .02 * u, 0), lean=.04 + .10 * o, nod=-.22 * u + .34 * o, look=.12 * S_(t, 3) * u, hands=((-.15 + .10 * o, .62 + .22 * o, .06 + .18 * o), (.15 - .10 * o, .64 + .78 * u + .20 * o, .08 + .24 * u + .16 * o)), hold=[], blink=.52 < t < .55, mouth=1 if .56 < t < .62 else 0)


CAST = {
    "obaba": dict(colors=C("d8a888", "a8a29a", "6a5a6a", "4a4450", "4a3e3a", over="8a7a6a", **YARN), top="knit", low="pants", over="apron", hair="bun", fem=True, old=1, tall=.88, fat=1.06, seed=131),
    "homeward": dict(colors=C("d29c7a", "2c2624", "d8d8d0", "33363e", "241e1e", over="3c4048", tie="6a2f2c", **YARN), top="shirt", low="pants", over="jacket", hair="side", seed=132),
    "dangler": dict(colors=C("e2b090", "2e2426", "d8d2c4", "343c4e", "5a3a2e", over="343c4e", **YARN), top="shirt", low="pants", hair="bob", fem=True, tall=.80, seed=133),
    "plucker": dict(colors=C("d8a27e", "33281f", "56684c", "56604e", "3a3028", **YARN), top="tee", low="pants", hair="short", tall=.72, seed=134),
}
CLIPS = {"obaba_doze": ("obaba", doze, 96, 8, 16), "homeward_crouch": ("homeward", crouch, 72, 8, 16), "dangler_ramune": ("dangler", ramune, 64, 8, 16), "plucker_reach": ("plucker", reach, 56, 8, 16)}


def draw(): surfaces(); fronts(); packs(); jars(); goods()
