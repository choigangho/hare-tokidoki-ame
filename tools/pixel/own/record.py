"""음반 가게 レコード 夜風 의 그림. 작은 타일을 붙인 납작한 옛 건물이고, 문 안에서 세 단 내려가는 반지하다.
꾸밈은 오래된 중고 음반집의 정석(손으로 넘기는 음반 상자, 벽에 건 재킷, 계산대의 턴테이블, 들어 보는 자리)이고 색은 우윳빛과 호두나무, 빛바랜 벽돌색 양탄자다."""
import math
import random

from brush import Canvas, HUSH
from parts import mortar
from people import C, S_, V, keys
from ramen import T, plank
from uta import rub

for names, how in (("front flank", (.40, .95, .85)), ("cream", (.62, 1.0, 1.0)), ("name", (0, 1.35, 1.)), ("carpet", (.45, 1.25, 1.)), ("walnut", (.4, 1.05, 1.05)), ("ceil", (.55, .9, .95)), ("concrete", (.4, 1.05, .3)), ("step", (.4, .95, .7)), ("covers", (.12, 1., .85))):
    for n in names.split(): HUSH["rc_" + n] = how

W, TOP = 192, 147.2           # 6 m × 4.6 m
def up(h): return TOP - h * 32


def mosaic(c, x, y, w, h):
    """손톱만 한 우윳빛 타일. 군데군데 갈아 끼운 것은 색이 다르다"""
    c.rect(x, y, w, h, "w3"); n = 5 / 3
    for j in range(math.ceil(h / n)):
        for i in range(math.ceil(w / n)): c.rect(x + i * n, y + j * n, min(n - T, w - i * n), min(n - T, h - j * n), c.d.choice(["s5", "s5", "s6", "w6", "w5", "s4"]))
    for _ in range(int(w * h / 900)): a, b = c.d.randrange(int(w / n)) * n, c.d.randrange(int(h / n)) * n; c.rect(x + a, y + b, n * c.d.randint(1, 4) - T, n * c.d.randint(1, 2) - T, c.d.choice(["w4", "b4", "w3"]))


def outside():
    c = Canvas(W, TOP, "s5", 901); mosaic(c, 0, 0, W, TOP); c.rect(0, 0, W, 5, "w3"); c.rect(0, 0, W, T, "w6"); c.rect(0, 5, W, T * 2, "k1"); c.fade(0, 5.6, W, 10, -1, .9, 0); c.drips(0, 6, W, 34, 34)
    c.fade(0, up(.5), W, 16, -1, 0, .8); c.rect(0, up(.24), W, 7.7, "w2"); c.rect(0, up(.24), W, T, "w5"); c.specks(0, up(.24), W, 8, 90, 1, 2)
    for k in range(4):                                # 위쪽의 세로로 긴 유리블록 창
        x = 20 + k * 11; c.rect(x - 1, 22, 9.4, 38, "w2"); [c.rect(x + (i % 2) * 3.8, 23 + (i // 2) * 4.6, 3.6, 4.4, ("o3", "o4", "w4", "o3")[(i * 7 + k) % 4], 40) for i in range(16)]; [c.rect(x + (i % 2) * 3.8 + .6, 23.6 + (i // 2) * 4.6, 1.6, T, "w6", 40) for i in range(16)]
    c.rect(12.8, up(2.0), 115.2, 52.8, None); c.rect(139.2, up(2.1), 32, 68, None); c.save("rc_front")
    c = Canvas(96, 147, "s4", 902); mortar(c, 0, 0, 96, 147, "s", 3); c.fade(0, 110, 96, 37, -1, 0, .8); c.save("rc_flank")
    c = Canvas(48, 48, "s4", 903); mortar(c, 0, 0, 48, 48, "s", 3); c.save("rc_concrete")
    c = Canvas(64, 48, "w4", 905); mortar(c, 0, 0, 64, 48, "w", 4); [c.rect(c.d.uniform(0, 63), c.d.uniform(0, 47), c.d.choice([T, T * 2, 1]), T * 2, c.d.choice(["w6", "w2", "s5", "r3", "w3"])) for _ in range(520)]; c.save("rc_step")      # 갈아 낸 인조석 계단
    c = Canvas(84, 17, None, 904)                     # 놋쇠를 오려 붙인 글자
    c.text("レコード", 27, 8.4, 11, "o3", None, "go", bold=1, under="k1"); c.text("夜風", 69, 8.4, 12, "o3", None, "min", bold=1, under="k1"); c.save("rc_name", .8)


def cover(k, d, i):
    """지어낸 음반 재킷 한 장(10×10). 차분한 색면과 간단한 그림"""
    pal = [("b1", "b4", "w6"), ("o2", "w6", "k1"), ("r1", "w5", "o4"), ("s6", "k1", "r2"), ("g1", "w6", "o3"), ("k1", "o4", "s5"), ("w5", "b2", "r2"), ("t2", "w6", "k1"), ("w3", "w6", "k0"), ("b3", "s6", "o4")]
    a, b, e = pal[(i * 7 + 3) % len(pal)]; k.rect(0, 0, 10, 10, a); m = i % 9
    if m == 0: k.ring(6, 5.8, 2.7, b, b); k.rect(0, 7.6, 10, 2.4, e)
    if m == 1: [k.rect(1 + q * 1.4, 9 - h, 1, h, b if q % 2 else e) for q, h in enumerate((3, 5, 7, 4, 6, 2))]
    if m == 2: k.turned(5, 2.4, [(0, 1.1), (1.8, 1.3), (2.6, .7), (3, 1.2), (3.6, 3), (7.6, 3.4)], "w", 3.2); k.rect(3.6, 2, 2.8, 1, e)
    if m == 3: [k.ring(5, 5.4, r, b if q % 2 else e, None, None, .6) for q, r in enumerate((1, 2, 3, 4))]
    if m == 4: [k.line(0, 4 + q * 1.1, 10, 2.4 + q * 1.1 + math.sin(q) * .6, b, None, T) for q in range(5)]; k.ring(7.4, 2.6, 1, e, e)
    if m == 5: k.rect(1, 1, 8, 5.4, b); k.fade(1, 1, 8, 5.4, -1, 0, .9); k.rect(1.4, 7.4, 6, .7, e)
    if m == 6: [k.rect(q * 2.5, r * 2.5, 2.5, 2.5, (a, b, e, b)[(q * 3 + r * 5 + i) % 4]) for q in range(4) for r in range(4)]
    if m == 7: k.line(2, 9, 6, 2, b, None, 1.4); k.ring(3.4, 7.6, 1.7, b, e); k.ring(5, 5.6, 1.1, b, e)
    if m == 8: k.rect(0, 0, 4.4, 10, b); [k.rect(5.2, 2 + q * 1.3, 3.8 - q % 2, .6, e) for q in range(4)]
    k.rect(1, .7, 3 + i % 4, T * 2, b if m in (0, 3, 4, 6) else e); k.rect(1, 1.6, 2 + i % 3, T, b)
    if d.random() < .5: k.ring(5, 5, 4.2, a, None, None, T)      # 안의 판이 배어 나온 둥근 자국
    k.edge(0, 0, 10, 10, "w6", "k1", T); [k.rect(x, y, .7, .7, "w5") for x, y in ((0, 0), (9.4, 9.4))]


def sleeves():
    d = random.Random(77); c = Canvas(80, 40, "k1", 910)
    for i in range(32): k = Canvas(10, 10, "s5", 9100 + i); cover(k, d, i); c.stamp(k, i % 8 * 10, i // 8 * 10)
    c.save("rc_covers")
    for n, (cols, rows) in enumerate(((9, 3), (6, 4))):      # 벽에 걸린 재킷. 얇은 선반 턱에 비닐을 씌워 세웠다
        c = Canvas(cols * 11.4 + 1, rows * 13 + 1, None, 912 + n)
        for r in range(rows):
            for q in range(cols):
                if (r * 5 + q * 3 + n) % 13 == 5: continue
                k = Canvas(10, 10, "s5", 9200 + r * 20 + q + n * 100); cover(k, d, r * 11 + q * 4 + n * 3 + 1); x, y = 1 + q * 11.4, 1 + r * 13; c.rect(x + .6, y + .8, 10, 10, "k1"); c.stamp(k, x, y); c.line(x + 1.6, y + 7.6, x + 4.6, y + .8, "s6", None, T)
                if (r + q) % 3 == 0: c.rect(x + 6.6, y + 8.2, 3.2, 1.6, "w6"); c.rect(x + 7, y + 8.8, 2.2, T, "r2")
            c.rect(0, 11.3 + r * 13, cols * 11.4 + 1, 1.1, "w3"); c.rect(0, 11.3 + r * 13, cols * 11.4 + 1, T, "w5"); c.rect(0, 12.4 + r * 13, cols * 11.4 + 1, T, "k1")
        c.save(f"rc_wall{n}")
    c = Canvas(88, 3, None, 915)                             # 상자 칸막이의 이름표
    for i, w in enumerate(("ア", "カ", "サ", "タ", "ナ", "ハ", "マ", "ヤ")): c.rect(1 + i * 11, 0, 6, 3, ("w6", "s6", "o5")[i % 3]); c.rect(1 + i * 11, 0, 6, T, "s6"); c.text(w, 4 + i * 11, 1.5, 2.6, "k1", None, "go")
    c.save("rc_tab")


def room():
    c = Canvas(224, 92, "s6", 920)                           # 우윳빛 벽, 아랫도리는 호두나무 널
    mortar(c, 0, 0, 224, 92, "w", 6); c.fade(0, 0, 224, 8, -1, .6, 0); plank(c, 0, 66, 224, 26, "w", 2, 6); c.rect(0, 65, 224, 1.6, "w3"); c.rect(0, 65, 224, T, "w5"); [c.rect(c.d.uniform(0, 220), c.d.uniform(8, 60), T * 2, T * 2, "w3") for _ in range(40)]
    for x, y, w, h in ((30, 20, 14, 18), (150, 14, 12, 16)): c.shift(x, y, w, h, 1)        # 포스터를 떼어 낸 자국
    c.save("rc_cream")
    c = Canvas(96, 96, "r2", 921); mortar(c, 0, 0, 96, 96, "r", 1); [c.rect(c.d.uniform(0, 95), c.d.uniform(0, 95), T, T, c.d.choice(["r2", "o1", "r0", "w3"])) for _ in range(2600)]; rub(c, 48, 48, 14, 48, 900); c.save("rc_carpet")
    c = Canvas(64, 48, "w3", 922); plank(c, 0, 0, 64, 48, "w", 3, 9, False); c.save("rc_walnut")
    c = Canvas(96, 96, "s5", 923)                            # 구멍 뚫린 흡음판 천장
    c.rect(0, 0, 96, 96, "s5")
    for j in range(48):
        for i in range(48): c.rect(i * 2 + .7, j * 2 + .7, T, T, "s3")
    for v in range(0, 96, 16): c.rect(v, 0, T, 96, "s3"); c.rect(0, v, 96, T, "s3")
    [c.shift(c.d.randrange(6) * 16, c.d.randrange(6) * 16, 16, 16, -1) for _ in range(9)]; c.save("rc_ceil")
    c = Canvas(32, 67, "w3", 924)                            # 유리문
    plank(c, 0, 0, 32, 67, "w", 3, 16); c.edge(0, 0, 32, 67, "w5", "w1", T * 2); c.rect(4, 4, 24, 46, None); c.edge(3.6, 3.6, 24.8, 46.8, "w1", "w5", T); c.rect(26.6, 32, 3.6, 1, "o4"); c.rect(29, 28, 1, 9, "o3"); c.rect(29, 28, T, 9, "o5"); c.rect(3, 53, 26, 11, "o1"); c.edge(3, 53, 26, 11, "o3", "w1", T); c.save("rc_door")
    c = Canvas(17, 9, None, 925); c.rect(0, 1.4, 17, 7.6, "w6"); c.edge(0, 1.4, 17, 7.6, "s6", "w3", T); c.text("営業中", 8.5, 5.2, 4, "b1", None, "min"); c.line(2, 1.4, 8.5, 0, "k1", None, T); c.line(8.5, 0, 15, 1.4, "k1", None, T); c.save("rc_open")
    c = Canvas(17, 9, None, 926); c.rect(0, 1.4, 17, 7.6, "w6"); c.edge(0, 1.4, 17, 7.6, "s6", "w3", T); c.text("準備中", 8.5, 5.2, 4, "r1", None, "min"); c.line(2, 1.4, 8.5, 0, "k1", None, T); c.line(8.5, 0, 15, 1.4, "k1", None, T); c.save("rc_shut")


def things():
    for n in range(3):                                       # 도는 판. 이름표의 무늬가 돌아간다
        c = Canvas(10, 10, None, 930); c.ring(5, 5, 4.8, "k1", "k1"); [c.ring(5, 5, r, "k2", None, None, T) for r in (2.4, 3, 3.7, 4.3)]; c.ring(5, 5, 1.7, "r2", "r2"); a = n * math.tau / 3; c.line(5, 5, 5 + math.cos(a) * 1.4, 5 + math.sin(a) * 1.4, "w6", None, T * 2)
        for s in (.5, .5 + math.pi): c.line(5 + math.cos(s + n * .12) * 2.2, 5 + math.sin(s + n * .12) * 2.2, 5 + math.cos(s) * 4.4, 5 + math.sin(s) * 4.4, "s4", None, T)
        c.rect(4.8, 4.8, T, T, "s6"); c.save(f"rc_disc{n}", 0)
    c = Canvas(15, 12, "w3", 933); plank(c, 0, 0, 15, 12, "w", 4, 12, False); c.edge(0, 0, 15, 12, "w5", "w2", T); c.ring(6, 6, 5, "s4", "s3"); c.ring(13, 9.6, .8, "s6", "s3"); c.save("rc_deck")
    c = Canvas(26, 13, "s4", 934)                            # 앰프: 바늘 두 개와 손잡이
    c.rect(0, 0, 26, 13, "w3"); c.rect(1, 1, 24, 11, "s5"); c.edge(1, 1, 24, 11, "s6", "s2", T); [(c.rect(3 + q * 6.4, 2.6, 5.4, 3.4, "o5", 170), c.line(5.6 + q * 6.4, 6, 4.2 + q * 6.4, 3.4, "k1", 170, T)) for q in range(2)]; [c.ring(19 + q * 3.2, 4.2, 1.2, "s3", "s6") for q in range(2)]; [c.ring(4 + q * 4, 9, .9, "s3", "s6") for q in range(5)]; c.save("rc_amp")
    c = Canvas(18, 32, "w3", 935); plank(c, 0, 0, 18, 32, "w", 3, 18); c.edge(0, 0, 18, 32, "w5", "w1", T * 2); c.rect(1.6, 1.6, 14.8, 28.8, "k1"); c.ring(9, 20, 6, "k3", "k2"); c.ring(9, 20, 4.4, "k0", "k1"); c.ring(9, 20, 1.6, "k3", "s2"); c.ring(9, 8, 2.8, "k3", "k2"); c.ring(9, 8, 1, "s3", "s2"); c.rect(11, 28, 4, 1, "o3"); c.save("rc_speaker")
    c = Canvas(20, 15, None, 936)                            # 손잡이 돌리는 옛 금전등록기
    c.rect(2, 5, 16, 10, "g1"); c.edge(2, 5, 16, 10, "g3", "g0", T); c.rect(4, 0, 12, 4.6, "g1"); c.edge(4, 0, 12, 4.6, "g3", "g0", T); c.rect(5, 1, 10, 2.4, "w6"); c.text("1200", 10, 2.2, 2.2, "k1", None, "go"); [c.rect(4 + i * 1.8, 6 + j * 1.7, 1.1, 1, "s6" if i < 5 else "r3") for i in range(7) for j in range(3)]; c.rect(2.6, 12, 14.8, T, "g0"); c.rect(0, 14, 20, 1, "w3"); c.save("rc_till")
    c = Canvas(12, 30, None, 937)                            # 지금 틀어 둔 음반을 세우는 받침
    k = Canvas(10, 10, "s5", 9400); cover(k, random.Random(3), 2); c.line(3, 11, 1, 29.6, "w3", None, .8); c.line(9, 11, 11, 29.6, "w3", None, .8); c.rect(0, 12.4, 12, 1, "w4"); c.stamp(k, 1, 2.2); c.rect(1, 14.4, 10, 3.4, "w6"); c.text("演奏中", 6, 16.1, 2.6, "r1", None, "min"); c.save("rc_easel")
    c = Canvas(12, 20, None, 938); [c.rect(5.6 + math.sin(y * .5) * .2, y, .8, 1, "k2") for y in range(8, 19)]; c.turned(6, 17.6, [(0, 3.4), (2, 3.8)], "k", 2); [c.line(6 + math.cos(a) * r, 6 - math.sin(a) * r * .9, 6 + math.cos(a) * (r + .8), 6 - math.sin(a) * (r + .8) * .9, "k3", None, .8) for q in range(20) for a, r in ((q * math.pi / 19, 4),)]; [c.rect(x, 5.4, 1.8, 4, "k2") for x in (1.2, 9)]; [c.rect(x, 5.4, T, 4, "s3") for x in (1.2, 9)]; c.save("rc_phones")
    c = Canvas(13, 13, None, 939); c.turned(6.5, 0, [(0, .4), (1.8, .6), (2, 1.4), (3.4, 4.6), (6.4, 6), (9.4, 4.6), (11.4, 1.6)], "w", 6, 130, .3, .8); c.rect(6.3, 0, T, 2, "k1"); c.save("rc_globe", 0)
    c = Canvas(24, 33, "w6", 940)                            # 연주회 벽보
    c.rect(0, 0, 24, 33, "o2"); c.rect(0, 20, 24, 13, "w6"); c.ring(12, 11, 7, "w6", "w6"); c.turned(12, 6, [(0, 1.4), (3, 1.7), (4, 1), (5, 3), (9, 5.4), (14, 6)], "k", 1.4); c.text("夜風の会", 12, 24.4, 4.6, "k1", None, "min"); c.text("第三土曜 夕六時", 12, 29.2, 2.5, "r1", None, "min"); c.edge(0, 0, 24, 33, "w6", "w3", T); c.save("rc_poster0")
    c = Canvas(24, 33, "b1", 941); c.rect(0, 0, 24, 33, "b1"); [c.line(0, 12 + q * 2.2, 24, 8 + q * 2.6, "b3" if q % 2 else "s5", None, T * 2) for q in range(7)]; c.ring(17, 7, 3, "w6", "w6"); c.text("ジャズと港", 12, 28, 3.8, "w6", None, "min"); c.edge(0, 0, 24, 33, "b4", "b0", T); c.rect(0, 0, 3, 2.4, None); c.save("rc_poster1")
    c = Canvas(12, 16, None, 942); c.turned(6, 0, [(0, 4.6), (.8, 5.6), (3, 5.7), (3.6, 5)], "r", 2.4); c.rect(5.4, 3.6, 1.2, 9, "s3"); c.rect(5.4, 3.6, T, 9, "s6"); [c.line(6, 12, x, 15.4, "s3", None, .8) for x in (1.4, 10.6, 6)]; c.save("rc_stool")
    c = Canvas(12, 12, None, 943); c.rect(1, 1, 10, 10, "w6"); c.edge(1, 1, 10, 10, "s6", "w3", T); c.rect(2, 3, 6, T, "k2"); [c.rect(2, 4.4 + q, 7 - q % 3, T, "s4") for q in range(5)]; c.save("rc_note")
    c = Canvas(22, 30, None, 944)                            # 바닥에 놓인 골판지 상자의 싼 음반
    c.rect(0, 10, 22, 20, "w4"); c.edge(0, 10, 22, 20, "w5", "w2", T); [c.rect(1 + q * .95, 6.4 + (q * 7 % 3) * .5, .7, 4.4, ("r2", "b3", "s5", "o3", "g2", "w6", "k2")[q % 7]) for q in range(21)]; c.rect(4, 15, 14, 8, "w6"); c.text("百円", 11, 19, 6, "r2", None, "min"); c.save("rc_cheap")


# ---- 사람
def leaf(f, ends, face):        # 손에 든 재킷
    a, b = ends[0][0], ends[1][0]; m = (a + b) / 2
    for q in range(13): f.limb(m + V(-.132 + q * .022, -.115, .03), m + V(-.132 + q * .022, .145, .0), .016, .016, "sleeve", push=.01)
    [f.limb(m + V(-.07 + q * .02, -.04, .04), m + V(-.07 + q * .02, .06, .03), .014, .014, "ink", push=.02) for q in range(8)]
def disc(f, ends, face):        # 두 손바닥으로 가장자리만 받쳐 든 판
    a, b = ends[0][0], ends[1][0]; m = (a + b) / 2; n = V(0, .62, -.78); m = m + V(0, .03, .03); f.stack(m - n * .006, m + n * .006, [(0, .148, .148), (1, .148, .148)], "vinyl"); f.stack(m + n * .006, m + n * .012, [(0, .05, .05), (1, .05, .05)], "ink")
def cans(f, ends, face):        # 머리에 쓴 헤드폰
    for s in (-1, 1): f.limb(face(.088 * s, .42, 0), face(.096 * s, .42, 0), .040, .036, "vinyl", push=.03)
    p = [face(.092 * math.cos(q * math.pi / 6), .46 + .66 * math.sin(q * math.pi / 6), 0) for q in range(7)]
    for u, v in zip(p, p[1:]): f.limb(u, v, .012, .012, "vinyl", push=.03)


DIPS = (.06, .18, .30, .42, .54)          # 재킷 한 장을 앞으로 넘기기 시작하는 때(Record.gd 의 DIPS 와 같다)
def dig(t):
    """상자 속 재킷을 손끝으로 한 장씩 앞으로 넘기고, 다 보면 한 번에 되돌린다"""
    u = max(math.sin(min(1, max(0, (t - a) / .11)) * math.pi) for a in DIPS); b = keys(t, (0, 0), (.70, 0), (.80, 1), (.90, 1), (1, 0)); n = sum(t > a for a in DIPS)
    return dict(hip=(.0, .905, 0), lean=.20 + .02 * u, nod=.44 + .04 * u, look=.05 * (n % 2), hands=((-.16, .93, .26), (.05, .97 + .05 * u + .03 * b, .30 + .08 * u - .02 * b)), blink=.72 < t < .77, pole=(.8, -.7, -.2), feet=((-.10, .075, .02), (.13, .075, -.03)))
def study(t):
    """재킷 뒷면의 글을 읽다가 뒤집어 앞면을 본다"""
    u = keys(t, (0, 0), (.55, 0), (.68, 1), (.86, 1), (.97, 0)); return dict(hip=(.012, .918, 0), lean=.02, nod=.34 - .10 * u, look=.10 * S_(t, 2) * (1 - u), hands=((-.13, 1.08 + .05 * u, .27), (.13, 1.08 + .05 * u, .27)), hold=[leaf], blink=.3 < t < .34, pole=(.7, -.8, -.1), feet=((-.09, .075, .02), (.13, .075, -.02)))
def polish(t):
    """판을 기울여 불빛에 비춰 보고, 입김을 불어 먼지를 턴다"""
    u = keys(t, (0, 0), (.20, 1), (.52, 1), (.66, 0)); b = .56 < t < .68; return dict(hip=(0, .915, 0), lean=.08 + .04 * u, nod=.36 - .16 * u, look=.12 * S_(t, 1), hands=((-.155, 1.02 + .13 * u, .27), (.155, 1.02 + .15 * u, .27)), hold=[disc], mouth=1 if b else 0, blink=.80 < t < .84, pole=(.8, -.7, -.1))
def tune(t):
    """헤드폰을 쓰고 앉아 고개로 박자를 탄다"""
    b = abs(S_(t, 4)); return dict(sit=1, hip=(0, .52, -.03), lean=.06 + .02 * b, nod=.18 + .10 * b, look=.10 * S_(t), feet=((-.10, .20, .28), (.12, .075 + .03 * b, .30)), hands=((-.13, .74, .24), (.09, 1.13, .12)), hold=[cans], blink=.12 < t < .85, pole=(.7, -.8, -.1))


HELD = dict(sleeve="b08a4c", ink="5a3030", vinyl="26222a")
CAST = {
    "keeper": dict(colors=C("cf9d7a", "6a6260", "3e5660", "3a3a40", "2a2422", over="5b4a3a", **HELD), top="knit", low="pants", over=None, hair="mess", sleeve="roll", tall=1.02, old=1, seed=41),
    "digger": dict(colors=C("dcaa86", "2a2224", "c8bca4", "3a4660", "8a5a3a", over="52603e", **HELD), top="knit", low="pants", over="jacket", hair="mess", seed=42),
    "perser": dict(colors=C("e2b090", "4a342c", "d8cfc0", "5a3c34", "2e2624", over="8a6a48", scarf="4a5a6a", **HELD), top="knit", low="pants", over="coat", hair="bob", fem=True, tall=.94, scarf=1, seed=43),
    "hearer": dict(colors=C("d8a680", "1e1a1e", "33405a", "2c2c32", "d8d4c8", **HELD), top="knit", low="pants", hair="short", tall=.97, seed=44),
}
CLIPS = {"digger_dig": ("digger", dig, 40, 8, 16), "perser_study": ("perser", study, 32, 5, 16), "keeper_polish": ("keeper", polish, 40, 7, 16), "hearer_tune": ("hearer", tune, 32, 8, 16)}


def draw(): outside(); sleeves(); room(); things()
