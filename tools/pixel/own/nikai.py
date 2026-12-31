"""라멘집 満天丸 를 옆 골목 폭만큼 넓히며 새로 그린 것: 넓어진 앞면, 2층 내민 창, 서랍 계단, 의자와 탁자, 2층 방, 그리고 그 자리의 손님들.
주방과 카운터의 그림은 manten.py 와 ramen.py 에 그대로 있다. 모양은 Ramen.gd 가 세운다."""
import functools

import numpy as np
from brush import HUSH, Canvas
from own.skewer import CHAIR, REST, THING, call, chat, dig, elbow, laugh, mix
from parts import foot, mortar
from people import C, S_, keys, bowl, sticks, walk
from ramen import H, T, char, grime, plank, post

for n, how in (("front", (.42, .80, .72)), ("bay bay_side", (.30, .82, .7)), ("plaster", (.5, .92, .8)), ("soot", (.55, .9, .8)), ("dado", (.4, .9, .85)), ("floor", (.5, .85, .8)), ("tansu", (.34, .92, .85)), ("beam", (.36, .8, .78)), ("frame", (.3, .95, .9)), ("table desk", (.3, .98, .9)), ("stick", (.3, .95, .9)), ("pillar", (.36, .85, .82)), ("shoji", (.3, .95, .9))):
    for m in n.split(): HUSH["mu_" + m] = how
BAY = 113      # 내민 창의 너비(1/32 m). 여섯 칸


def front():
    """골목이던 자리에 이어 지은 앞면(1.5m). 위는 회벽에 작은 창, 아래는 견본 진열창"""
    W = 48; c = Canvas(W, H, "w5", 3001); mortar(c, 0, 0, W, 112, "w", 5); c.fade(0, 0, W, 26, -1, 1.2, 0); c.fade(0, 60, W, 50, -1, 0, .7)
    for y in (4, 100): post(c, 0, y, W, 6, "w", 3); c.rect(0, y, W, T * 2, "w5"); c.rect(0, y + 5.4, W, T * 2, "w1"); c.fade(0, y + 6, W, 7, -1, 1, 0)
    for x in (0, 43): post(c, x, 0, 5, 112, "w", 3)
    c.rect(11, 40, 26, 30, "w3"); c.edge(11, 40, 26, 30, "w5", "w1", T * 2); c.rect(13, 42, 22, 26, None)      # 2층 구석 창
    for x in (19.8, 27.4): c.rect(x, 42, .8, 26, "w4"); c.rect(x, 42, T, 26, "w6")
    c.rect(13, 54, 22, .8, "w4"); c.rect(9.6, 70, 29, 2, "w4"); c.rect(9.6, 70, 29, T, "w6"); c.fade(10, 72, 28, 9, -1, 1, 0)
    char(c, 0, 112, W, 112); char(c, 0, 112, W, 24, 9); c.fade(0, 136, W, 22, -1, 1.1, .1)
    for a in (0, 42): post(c, a, 136, 6, 88)
    c.rect(6, 150, 36, 40, "w4"); c.edge(6, 150, 36, 40, "w6", "w2", T); c.rect(8, 152, 32, 36, None)
    c.rect(4, 190, 40, 2.6, "w5"); c.rect(4, 190, 40, T, "w6"); c.rect(4, 192.6, 40, 1, "k1")
    for a in range(0, W, 13): c.rect(a, 217, 12.6, 7, "s2"); c.edge(a, 217, 12.6, 7, "s4", "k1", T); c.specks(a, 217, 12, 6, 7, 1)
    c.drips(0, 112, W, 9, 40); c.fade(0, 190, W, 34, -1, 0, .7); foot(c, W); c.rect(8, 152, 32, 36, None); c.save("mu_front")


def bay():
    """내민 창. 예전 네 칸짜리와 같은 발과 살과 난간을 여섯 칸으로 늘리고, 세 칸은 열어 두어 안이 보인다"""
    for name, inner in (("mu_bay", 0), ("mu_bay_in", 1)):
        c = Canvas(BAY, 56, "w3", 3010); post(c, 0, 0, BAY, 56, "w", 3); w = (BAY - 8) / 6
        for i in range(6):
            k = 5 - i if inner else i; a = 4 + i * w; g = w - 2; h = 47
            if k in (2, 4, 5):      # 끝의 두 칸은 한 짝을 밀어 한꺼번에 튼다(2026-12-31, 영상의 드론이 나가는 자리)
                c.rect(a - (2 if inner and k == 4 or not inner and k == 5 else 0), 5, g + (2 if inner and k == 4 or not inner and k == 5 else 0), h, None); continue
            else:
                lit = inner or k in (1, 3); c.rect(a, 5, g, h, "s6" if inner else "o4" if lit else "w4", 26 if inner else 70 if lit else 0)
                if inner: c.fade(a, 5, g, h, -1, .3, .9)
                else: [c.shift(a, 5 + j, g, T, -1) for j in range(h)]; c.fade(a, 5, g, h, -1, .8, 0)
                for x in (g / 3, g * 2 / 3): c.rect(a + x, 5, .7, h, "w3"); c.rect(a + x, 5, T, h, "w5")
                for y in (14, 23, 32, 41): c.rect(a, y, g, .7, "w3"); c.rect(a, y, g, T, "w5")
            c.edge(a - .6, 4.4, g + 1.2, h + 1.2, "w1", "w5", T)
        c.save(name)
    c = Canvas(20, 56, "w3", 3012); post(c, 0, 0, 20, 56, "w", 3); c.rect(3, 5, 14, 47, "w4"); c.fade(3, 5, 14, 47, -1, .9, 0); [c.rect(3 + i * 3.5, 5, .8, 47, "w3") or c.rect(3 + i * 3.5, 5, T, 47, "w5") for i in range(5)]; [c.rect(3, y, 14, .8, "w3") for y in (14, 23, 32, 41)]; c.save("mu_bay_side")


def rooms():
    c = Canvas(96, 87, "o4", 3020); mortar(c, 0, 0, 96, 87, "o", 4)                               # 2층의 흙벽. 위는 그을고 아래는 의자 등에 닳았다
    [c.px(c.d.uniform(0, 95), c.d.uniform(0, 86), c.d.choice(["o4", "o3", "o5", "w5"])) for _ in range(420)]; c.fade(0, 0, 96, 30, -1, 1, 0); c.drips(0, 0, 96, 14, 12); c.save("mu_plaster")
    c = Canvas(96, 30, "w3", 3021); plank(c, 0, 0, 96, 30, "w", 3, 6); c.rect(0, 0, 96, 1.8, "w4"); c.rect(0, 0, 96, T, "w6"); c.rect(0, 1.8, 96, T * 2, "w1"); c.rect(0, 26.6, 96, 3.4, "w2"); c.rect(0, 26.6, 96, T, "w4"); [c.shift(c.d.uniform(0, 88), c.d.uniform(4, 12), c.d.uniform(4, 9), T, 1) for _ in range(40)]; c.save("mu_dado")
    c = Canvas(96, 96, "w3", 3022); plank(c, 0, 0, 96, 96, "w", 4, 12)                              # 넓은 마루널. 사람 다니는 결로 닳았다
    [c.shift(c.d.uniform(0, 95), c.d.uniform(0, 80), T, c.d.uniform(4, 16), c.d.choice([1, 1, -1])) for _ in range(200)]; [c.rect(x + 2, y, T * 2, T * 2, "k1") for x in range(0, 96, 12) for y in (3, 50)]; c.save("mu_floor")
    c = Canvas(64, 16, "w2", 3023); plank(c, 0, 0, 64, 16, "w", 2, 8, False); c.save("mu_beam"); c = Canvas(32, 8, "w3", 3024); plank(c, 0, 0, 32, 8, "w", 3, 4, False); c.save("mu_frame")
    c = Canvas(96, 120, "o3", 3028); mortar(c, 0, 0, 96, 120, "o", 3); [c.px(c.d.uniform(0, 95), c.d.uniform(0, 119), c.d.choice(["o3", "o2", "w4", "o4"])) for _ in range(520)]      # 주방 김과 그을음이 지나는 벽. 위로 갈수록 검고 물이 흐른 자국
    c.fade(0, 0, 96, 70, -1, 2.4, .3); c.drips(0, 0, 96, 40, 60); c.drips(0, 40, 96, 26, 50); c.save("mu_soot")
    c = Canvas(4, 96, "w3", 3035); plank(c, 0, 0, 4, 96, "w", 3, 9); c.save("mu_stick"); c = Canvas(12, 110, "w2", 3036); plank(c, 0, 0, 12, 110, "w", 2, 13); [c.line(x := c.d.uniform(1, 10), y := c.d.uniform(0, 80), x + c.d.uniform(-.4, .4), y + c.d.uniform(14, 40), "w1", None, T) for _ in range(7)]; c.save("mu_pillar")      # 세워 쓰는 나무. 결이 위아래로 곧다
    c = Canvas(48, 22.4, "w4", 3037); plank(c, 0, 0, 48, 22.4, "w", 4, 7.5, False); c.edge(0, 0, 48, 22.4, "w6", "w2", T * 2)      # 2층 상판. 얼룩 대신 길게 닳은 결
    [c.shift(c.d.uniform(0, 38), c.d.uniform(1, 21), c.d.uniform(5, 16), T, c.d.choice([1, -1])) for _ in range(36)]; c.save("mu_desk", .5)
    # 서랍 계단의 옆면. 계단마다 이만큼씩 잘라 쓴다. 두 단(반 미터)마다 서랍 한 짝
    c = Canvas(112, 112, "w3", 3025); plank(c, 0, 0, 112, 112, "w", 3, 7, False)
    for i in range(7):
        x = i * 16
        for j in range(8):
            y = j * 14; k = "w4" if (i * 3 + j) % 4 else "w3"; c.rect(x + .8, y + .8, 14.4, 12.4, k); plank(c, x + .8, y + .8, 14.4, 12.4, "w", 4 if k == "w4" else 3, 6.2, False); c.edge(x + .8, y + .8, 14.4, 12.4, "w6", "w1", T)
            if (i + j) % 3 == 1: c.rect(x + 7.8, y + .8, T * 2, 12.4, "k1"); [c.ring(x + 8 + s * 1.8, y + 7, .9, "k1", None, None, T) for s in (-1, 1)]; [c.rect(x + a, y + b, 1.8, 1.1, "k1") for a in (1, 13) for b in (2, 10)]
            else:
                c.rect(x + .8, y + 6.8, 14.4, T * 2, "k1")
                for q in (3, 9.4): c.rect(x + 5.6, y + q, 4.8, .8, "k1"); c.rect(x + 5.6, y + q + .8, T, 1.1, "k1"); c.rect(x + 10, y + q + .8, T, 1.1, "k1"); c.rect(x + 5.6, y + q, 4.8, T, "o2")
        c.rect(x - T, 0, T * 2, 112, "k1")
    c.save("mu_tansu")
    c = Canvas(28, 9, "w3", 3026); plank(c, 0, 0, 28, 9, "w", 4, 9, False); c.rect(0, 7.8, 28, 1.2, "w5"); c.fade(6, 1, 16, 7, 1, .9, .2); c.rect(0, 8.4, 28, T * 2, "o2"); c.save("mu_tread")


def seats():
    c = Canvas(35.2, 22.4, "w4", 3030); plank(c, 0, 0, 35.2, 22.4, "w", 4, 7.5, False); c.edge(0, 0, 35.2, 22.4, "w6", "w2", T * 2); [c.ring(c.d.uniform(4, 31), c.d.uniform(4, 18), c.d.choice([1.4, 2.2, 3]), "w3", None, None, T) for _ in range(9)]
    for x in (9, 26): [c.fade(x - 6, y, 12, 5, 1, .8, .1) for y in (1, 16)]                             # 그릇 놓이는 자리는 허옇게 닳았다
    c.save("mu_table", .5)
    c = Canvas(12, 12, "r2", 3031); c.fade(0, 0, 12, 12, 1, .8, 0); c.edge(0, 0, 12, 12, "r3", "r0", T * 2); [c.line(x := c.d.uniform(1, 9), y := c.d.uniform(1, 10), x + c.d.uniform(.6, 2.4), y + c.d.uniform(-1, 1), "r1", None, T) for _ in range(12)]; c.rect(6, 2, .7, 8, "r4"); c.save("mu_vinyl", .5)
    c = Canvas(10, 6, "s6", 3032); c.rect(0, 0, 10, 1, "r3"); c.rect(0, 5.4, 10, T, "s4"); c.save("mu_plate", .4)
    c = Canvas(10, 5, "o3", 3033); [c.rect(x, 0, .5, 5, "o4") for x in np.arange(0, 10, 1.6)]; [c.rect(c.d.uniform(0, 9), c.d.uniform(2.6, 5), c.d.uniform(.5, 1.6), .6, c.d.choice(["w3", "o2", "w4"])) for _ in range(22)]; c.save("mu_gyoza", .4)      # 구운 만두
    c = Canvas(10, 10, "w6", 3034); [c.rect(c.d.uniform(0, 9.4), c.d.uniform(0, 9.4), .5, .5, c.d.choice(["o5", "o4", "g4", "s6", "v4", "w6"])) for _ in range(170)]; c.save("mu_rice", .4)      # 볶음밥


def signs():
    c = Canvas(10, 40, "w3", 3040); plank(c, 0, 0, 10, 40, "w", 3, 10); c.edge(0, 0, 10, 40, "w5", "w1", T * 2); c.text("二階お席あります", 5, 20, 4.4, "w6", 16, "min", down=True, gap=-1.0, bold=1); c.save("mu_sign")
    c = Canvas(26, 9, "w5", 3041); plank(c, 0, 0, 26, 9, "w", 5, 9, False); c.edge(0, 0, 26, 9, "w6", "w2", T); c.text("二階席", 10.6, 4.6, 5.6, "k1", 6, "min", bold=1); c.line(21.4, 6.6, 23.8, 3, "r2", 8, .7); c.rect(22, 2.4, 2.2, .7, "r2", 8); c.rect(23.6, 2.4, .7, 2.2, "r2", 8); c.save("mu_guide", .4)
    for n, (a, b) in enumerate((("焼豚麺", "千百円"), ("餃子", "四百円"), ("炒飯", "七百円"), ("替玉", "百五十円"), ("麦酒", "五百円"), ("杏仁", "三百円"))):      # 벽에 붙인 붓글씨
        c = Canvas(9, 24, "w6", 3042 + n); c.edge(0, 0, 9, 24, "s6", "w4", T); c.rect(0, 0, 9, .8, "r3"); c.text(a, 4.5, 9.4, 5, "k1" if n % 3 else "r2", 6, "min", down=True, gap=-1.4, bold=1); c.text(b, 4.5, 20.4, 2.1, "r2", 6, "min"); c.fade(0, 14, 9, 10, -1, 0, .7); c.save(f"mu_menu{n}", .4)
    c = Canvas(44, 28, "w2", 3050); c.edge(0, 0, 44, 28, "w4", "k1", T * 2); c.rect(2.4, 2.4, 39.2, 23.2, "w6")      # 처음 문을 열던 날의 사진
    c.rect(4.4, 4.4, 35.2, 19.2, "o1"); c.fade(4.4, 4.4, 35.2, 9, 1, 2.2, .4); c.rect(4.4, 18, 35.2, 5.6, "w4"); c.rect(9, 8, 25, 11, "w2"); c.rect(8, 7, 27, 1.6, "w3"); c.rect(12, 10, 9, 5, "o3"); c.rect(23, 11, 7, 8, "w5"); c.rect(23, 11, 7, 2, "w3"); c.text("満天丸", 21.6, 9.3, 1.8, "w6", None, "min")
    for x, h in ((13, 6), (16, 5.4), (19.4, 6.2), (22, 4)): c.rect(x, 21 - h, 1.8, h, "w1"); c.ring(x + .9, 20.6 - h, .9, "w5", "w5"); c.rect(x + .2, 21 - h + .4, 1.4, 2.4, "w5")
    c.save("mu_photo", .4)
    c = Canvas(30, 34, "s4", 3051); [c.shift(c.d.uniform(-4, 28), c.d.uniform(0, 34), c.d.uniform(4, 14), T, c.d.choice([1, -1])) for _ in range(70)]; c.edge(0, 0, 30, 34, "s6", "s2", T * 2)      # 음식 승강기의 문틀
    c.rect(3, 7, 24, 22, None); c.edge(2.4, 6.4, 25.2, 23.2, "s2", "s6", T); c.rect(5, 2, 13, 3, "w6"); c.text("料理用", 11.5, 3.5, 2.4, "k1", None, "min"); c.ring(21.4, 3.5, 1.1, "r2", "r3", 60, T); c.ring(25, 3.5, 1.1, "g2", "g4", 20, T); c.save("mu_lift", .4)


# ---- 벽에 걸린 것. 사인도 상도 안내서도 모두 지어냈다. 두 장에 모아 그리고 RamenUp.gd 의 keepsakes() 가 칸을 오려 건다
def brush_(c, pts, col="k1", fat=.5, close=False):
    """붓펜의 한 획. 점을 부드럽게 잇고, 빨리 지난 데는 가늘고 꺾인 데는 굵다"""
    p = np.array(pts, float); q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]]); way = []
    for i in range(1, len(q) - 2):
        for t in np.linspace(0, 1, 26, False): way.append(.5 * (2 * q[i] + (q[i + 1] - q[i - 1]) * t + (2 * q[i - 1] - 5 * q[i] + 4 * q[i + 1] - q[i + 2]) * t * t + (3 * q[i] - q[i - 1] - 3 * q[i + 1] + q[i + 2]) * t ** 3))
    way = np.array(way); v = np.hypot(*np.gradient(way, axis=0).T); v = v / max(v.max(), 1e-6); n = len(way)
    for i, (x, y) in enumerate(way):
        w = fat * (1.15 - .75 * v[i]) * min(1, (n - i) / (n * .16) + .25); c.rect(x - w / 2, y - w / 2, max(w, 1 / c.s), max(w, 1 / c.s), col)


CARD = (8, 9)      # 색지 한 장(1/32 m). 가로 25, 세로 28 센티미터
SIGNS = [      # 바탕, 테, 바랜 정도, 획들(색, 굵기, 점들), 받는 이가 놓이는 쪽, 날짜
    ("w6", "o1", 3, [("k1", .62, [(1.3, 3.4), (2.6, 1.6), (2.2, 5.4), (3.6, 2.4), (3.5, 5.6), (5.4, 2.2)]), ("k1", .5, [(1.2, 5.6), (3.2, 4.6), (5.8, 4.4), (4.4, 6.6), (2.4, 6.4), (5.8, 5.9)])], 7.1, "61.8.3"),
    ("w6", "o2", 2, [("k1", .7, [(3.8, 1), (2.4, 2.8), (4.9, 2.6), (2.6, 4.4), (5, 4.2), (3, 6), (4.8, 6.4), (3.4, 7.8)]), ("k1", .4, [(1.6, 3.6), (5.6, 3)])], 7.1, "3.5.12"),
    ("s6", "o3", 1, [("k1", .5, [(.9, 4.8), (1.7, 2), (2.1, 5), (2.8, 3.4), (3.3, 5), (3.9, 3.6), (4.4, 5), (6, 3.1), (5.6, 1.8), (4.9, 5.8), (1.6, 6.4), (6.2, 6.1)])], 7.1, "11.2.20"),
    ("w6", "o2", 2, [("b1", .6, [(1.2, 2), (4.8, 1.6), (2.2, 4.2), (5.2, 3.8), (3.2, 6.8), (1.4, 5.8), (5.8, 5.4)]), ("b1", .45, [(3.4, 1), (3, 4.6), (4.6, 7.2)])], 7.1, "8.9.1"),
    ("s6", "o3", 0, [("k1", .55, [(1, 2.8), (2.8, 1.4), (3, 3.6), (1.4, 3.8), (4.4, 2.4), (5.9, 1.6), (4.8, 3.6), (6.2, 3.4)]), ("k1", .4, [(1.6, 5.1), (1.9, 6.7), (3, 7.3), (4.4, 6.8), (4.9, 5.1), (1.6, 5.1)]), ("r3", .35, [(2.2, 4.8), (2.8, 4.2), (3.4, 4.8), (4.1, 4.2)])], 7.1, "28.4.9"),
    ("s6", "o3", 0, [("k1", .8, [(1.4, 1.6), (5.4, 1.5), (3.2, 3.4), (2, 6.8)]), ("k1", .7, [(2.8, 3.8), (5.4, 3.6), (4.9, 6.6), (2.6, 6.9), (3.4, 5), (6.1, 5.2)])], 7.1, "30.1.7"),
    ("w6", "o2", 2, [("k1", .45, [(1, 5.4), (1.8, 3.4), (2.5, 5.4), (1.4, 4.6), (3.2, 4), (3.6, 5.2), (4.3, 3), (4.7, 5.2), (5.8, 4), (6.1, 2.2), (5, 2.4), (5.2, 6.6), (1.4, 6.9)])], 7.1, "14.7.6"),
    ("s6", "o3", 1, [("k1", .6, [(4.6, 1), (1.6, 3.2), (5.4, 3), (2.4, 5.2), (5.8, 5.6), (1.6, 7.2)]), ("r2", .4, [(4.8, 6.6), (5.4, 7.4), (6.1, 6.5), (5.4, 6.2), (4.8, 6.6)])], 7.1, "22.11.3"),
    ("w6", "o1", 3, [("k2", .55, [(1.6, 1.4), (1.5, 4.6), (3, 2.2), (3.2, 5), (4.8, 1.6), (4.6, 5.4), (6, 4.4), (3.8, 7), (1.4, 6.4)])], 7.1, "58.3.18"),
    ("s6", "o3", 0, [("b1", .5, [(1.2, 4), (2.2, 2.2), (3.2, 4), (4.2, 2.2), (5.2, 4), (6.1, 2.6), (3.6, 6), (1.4, 5.6), (5.6, 6.8)])], 7.1, "2.10.4"),
    ("w6", "o2", 1, [("k1", .75, [(3.6, 1.2), (3.2, 4), (1.6, 6.8)]), ("k1", .6, [(1.4, 3), (5.6, 2.6), (3.6, 4.6), (5.8, 6.9)]), ("k1", .4, [(4.4, 1.2), (5.6, 1.6)])], 7.1, "17.6.25"),
    ("w6", "o2", 2, [("k1", .5, [(5.6, 1.8), (2.2, 1.6), (1.4, 3.6), (4.6, 3.8), (5.4, 5.4), (2.6, 6.6), (1.2, 5.6), (6, 6.8)])], 7.1, "9.12.30"),
    ("w6", "o2", 3, [("k1", .55, [(1.2, 2.4), (5.6, 2), (3.4, 2.2), (2.6, 7.2)]), ("k1", .5, [(4.6, 3.4), (3.8, 5.2), (5, 6.8), (6, 5.6)])], 7.1, "60.5.4"),
    ("s6", "o3", 1, [("k1", .5, [(1, 3), (1.9, 1.4), (2.6, 3.2), (1.6, 3.6), (3.4, 2.8), (4.2, 1.6), (4.6, 3.4), (6, 2.6)]), ("k1", .5, [(1.4, 5.2), (2.8, 4.6), (2.4, 6.8), (4, 5), (4.6, 6.8), (6.1, 4.8)])], 7.1, "24.3.10"),
    ("w6", "o2", 2, [("r2", .6, [(1.4, 1.8), (5.2, 1.4), (2, 4), (5.6, 4.2), (3.8, 7), (1.6, 6)])], 7.1, "12.8.15"),
    ("s6", "o3", 0, [("k1", .45, [(1.2, 6.6), (1.4, 2), (3, 5), (4.4, 1.8), (4.8, 6.4), (6.2, 5.6)]), ("k1", .35, [(2.2, 7), (6, 7.2)])], 7.1, "4.11.23"),
    ("w6", "o2", 1, [("b1", .65, [(5.4, 1.4), (1.8, 2.6), (3.6, 3.6), (1.4, 5.4), (4.8, 5), (5.6, 7)])], 7.1, "19.2.2")]


def keepsakes():
    W_, H_ = CARD; c = Canvas(W_ * 4, H_ * 5, "s6", 3060, 6)
    for n, (paper, rim, age, lines, side, day) in enumerate(SIGNS):
        x, y = n % 4 * W_, n // 4 * H_; k = Canvas(W_, H_, paper, 3061 + n, 6)
        for col, fat, pts in lines: brush_(k, pts, col, fat)
        k.text("満天丸さん江", side - .15, 4.1, 1.12, "k1", None, "min", down=True, gap=-1.85); k.text(day, 2.5, 8.0, 1.2, "k2", None, "go")
        if age: k.fade(0, 0, W_, H_ * .7, -1, .16 * age, 0); k.fade(0, 6, W_, 3, -1, 0, .2 * age); k.drips(.3, .2, W_ - .6, age, 5); k.specks(.4, .4, W_ - .8, H_ - .8, age * 9, -1, 1)
        if age > 2: k.fade(0, 0, W_, H_, -1, .3, .15)
        for e in ((0, 0, W_, 1 / 3), (0, H_ - 1 / 3, W_, 1 / 3), (0, 0, 1 / 3, H_), (W_ - 1 / 3, 0, 1 / 3, H_)): k.rect(*e, rim)
        c.stamp(k, x, y)
    c.save("mu_shiki", .3)
    c = Canvas(44, 24, "w2", 3080, 6)
    # 상패(0, 0, 9 x 12): 나무판에 금빛 판
    c.rect(0, 0, 9, 12, "w3"); plank(c, 0, 0, 9, 12, "w", 3, 12); c.edge(0, 0, 9, 12, "w5", "w1", .34); c.rect(1.2, 1.2, 6.6, 9.6, "o4"); c.edge(1.2, 1.2, 6.6, 9.6, "o5", "o2", 1 / 6); c.fade(1.4, 1.4, 6.2, 5, 1, .7, 0); c.fade(1.4, 7, 6.2, 3.6, -1, 0, .5)
    c.text("坂町麺番付", 4.5, 2.4, 1.15, "k1", None, "min"); c.text("大関", 4.5, 5.2, 3, "r1", None, "min", bold=.4); c.text("満天丸", 4.5, 8.1, 1.6, "k1", None, "min"); c.text("第七回", 4.5, 9.9, 1.1, "k1", None, "min")
    # 해마다 받은 둥근 딱지(9, 0 부터 5 x 5 다섯): 지어낸 안내서 『湯気めぐり』
    for i, (a, b, yr) in enumerate((("r2", "o4", "27"), ("b2", "s6", "28"), ("t2", "o5", "29"), ("o2", "w6", "30"), ("r3", "s6", "31"))):
        x = 9 + i * 5; c.rect(x, 0, 5, 5, None); c.ring(x + 2.4, 2.4, 2.0, b, a, None, .34); c.text("湯", x + 2.4, 1.35, 1.2, b, None, "min"); c.text(yr, x + 2.4, 3.0, 1.7, b, None, "go", bold=.2)
        if i < 2: c.fade(x, 0, 5, 5, 1 if i else -1, .35, .1)
    # 大入 액자(9, 5, 11 x 8)
    c.rect(9, 5, 11, 8, "k1"); c.edge(9, 5, 11, 8, "k3", "k0", .34); c.rect(9.7, 5.7, 9.6, 6.6, "o3"); c.rect(10, 6, 9, 6, "s6"); c.text("大入", 14.5, 9, 4.2, "r2", None, "min", bold=.5); c.fade(10, 6, 9, 6, -1, .45, .1)
    # 방송국에서 온 날(20, 5, 7 x 5.6): 주인과 손님 둘. 얼굴은 알아볼 수 없게
    c.rect(20, 5, 7, 5.6, "w4"); c.edge(20, 5, 7, 5.6, "w5", "w2", .34); c.rect(20.7, 5.7, 5.6, 4.2, "o3"); c.rect(20.7, 5.7, 5.6, 1, "r2"); [c.rect(20.9 + i * 1.1, 5.7, .17, 1, "o4") for i in range(5)]
    for x, h, top, hair in ((21.7, 2.6, "s6", "s6"), (23.3, 2.9, "b2", "k1"), (24.9, 2.5, "p1", "w2")): c.rect(x, 9.9 - h + .9, 1.3, h - .9, top); c.rect(x + .3, 9.9 - h, .7, .9, "o5"); c.rect(x + .25, 9.9 - h - .17, .8, .4, hair)
    c.rect(22.7, 8.6, .9, .5, "r3")
    # 잡지 기사(27, 5, 9 x 12)
    c.rect(27, 5, 9, 12, "k2"); c.edge(27, 5, 9, 12, "s2", "k0", .34); c.rect(27.7, 5.7, 7.6, 10.6, "s6"); c.rect(28.2, 6.2, 4.6, 4.4, "o2"); c.ring(30.5, 8.6, 1.7, "r2", "o4", None, .34); c.rect(29.6, 8.1, 1.1, .8, "w4"); c.rect(30.9, 7.8, .8, .8, "o5"); c.rect(30.2, 9.2, 1.2, .3, "g3")
    c.text("坂の一杯", 34.2, 8.6, 1.35, "r2", None, "min", down=True, gap=-1.8, bold=.3)
    for i in range(7): c.rect(28.2, 11.3 + i * .67, 3 if i < 6 else 1.6, .17, "s2"); c.rect(31.8, 11.3 + i * .67, 3 if i % 6 else 2.2, .17, "s2")
    c.fade(27.7, 5.7, 7.6, 10.6, -1, .35, .05)
    # 유월 달력(36, 5, 8 x 13): 수국
    c.rect(36, 5, 8, 13, "s6"); c.rect(36, 5, 8, .5, "k1"); c.rect(36.4, 5.9, 7.2, 5, "b3")
    for i in range(3):
        a, b = ((38, 8.9), (41.6, 8.3), (39.9, 7.4))[i]; c.rect(a - 1.7, b + .7, 3.4, 1.1, "t2")
        for _ in range(70):
            u, v = c.d.gauss(0, .62), c.d.gauss(0, .5); c.rect(a + u, b + v, .34, .34, c.d.choice(["v4", "v3", "b4", "v5", "b2"]))
    c.rect(36, 10.9, 8, .17, "s4"); c.text("六月", 40, 12.1, 1.5, "k1", None, "min", bold=.3)
    for i in range(30): c.rect(36.7 + (i + 1) % 7 * .98, 13.4 + (i + 1) // 7 * .85, .5, .5, "r3" if (i + 1) % 7 == 0 else "k2")
    c.fade(36, 5, 8, 13, -1, .12, .05); c.save("mu_prize", .3)


# ---- 의자에 앉은 손님. 상판은 72cm
def noodle(t, way=0, o=0.):
    """면을 집어 올려 후루룩, 씹다가 옆을 본다"""
    t = (t + o) % 1; up = keys(t, (0, 0), (.10, 0), (.30, 1), (.52, .85), (.60, .1), (.95, 0)); down = keys(t, (0, .3), (.26, .5), (.36, 1), (.54, 1), (.64, .1), (.96, .2)); g = keys(t, (0, 0), (.66, 0), (.74, 1), (.88, 1), (.96, 0))
    return dict(CHAIR, lean=.18 + .22 * down, nod=.20 + .34 * down, look=.5 * way * g, hands=((-.14, .85, .33), (.12 - .02 * up, .88 + .12 * up, .34 - .05 * up)), hold=[bowl((0, .735, .37)), sticks(up)], mouth=2 if .30 < t < .56 else 1 if t > .62 and int(t * 36) % 2 else 0, blink=.36 < t < .54, pole=(.30, -.95, -.05))


def broth(t, way=0, o=0.):
    """그릇을 두 손으로 들어 국물을 마시고, 내려놓으며 숨을 내쉰다"""
    t = (t + o) % 1; u = keys(t, (0, 0), (.16, 0), (.32, 1), (.60, 1), (.74, 0)); y = .755 + .30 * u; b = keys(t, (0, 0), (.74, 0), (.80, 1), (.92, 1), (.99, 0))
    return dict(CHAIR, lean=.20 - .14 * u - .06 * b, nod=.24 - .48 * u - .10 * b, look=.3 * way * b, hands=((-.105, y + .03, .37 - .15 * u), (.105, y + .03, .37 - .15 * u)), hold=[bowl((0, y - .02, .37 - .15 * u))], blink=.32 < t < .64 or .80 < t < .86, mouth=1 if b > .5 else 0, pole=(.34, -.93, -.05))


def gaze(t, way=1, o=0.):
    """턱을 괴고 창밖을 내려다본다. 가끔 물을 한 모금"""
    t = (t + o) % 1; s = .5 + .5 * S_(t); u = keys(t, (0, 0), (.55, 0), (.66, 1), (.76, 1), (.86, 0))
    return dict(CHAIR, lean=.20, nod=.22 - .16 * u, look=(-.35 + .7 * s) * way * (1 - u), hands=(mix((-.06, 1.02, .24), REST, u), mix((.14, .80, .32), (.03, 1.05, .20), u)), hold=[], blink=.2 < t < .24 or .66 < t < .76)


def carry(t):
    """승강기에서 올라온 그릇을 쟁반에 옮긴다"""
    r = keys(t, (0, 0), (.10, 0), (.26, 1), (.36, 1), (.52, 0)); g = keys(t, (0, 0), (.36, 0), (.40, 1), (.62, 1), (.66, 0)); w = keys(t, (0, 0), (.66, 0), (.74, 1), (.92, 1), (.99, 0)); h = mix((.10, 1.02, .24), (.12, 1.16, .52), r)
    return dict(hip=(.01 * S_(t), .905, .03 * r), lean=.10 + .18 * r, nod=.30 - .06 * r - .14 * w, look=-.5 * w, hands=((-.17, .99, .26), h), hold=[tray] + ([bowl((h[0] - .06, h[1] - .02, h[2] + .10))] if g > .5 else []), blink=.44 < t < .48, pole=(.9, -.7, -.2))


def tray(f, ends, face): a = ends[0][0] + np.array([.16, .0, .05]); f.stack(a, a + np.array([0, .016, 0]), [(0, .17, .15), (1, .18, .16)], "tray")


def waiter_walk(t):
    """그릇 둘을 올린 쟁반을 두 손으로 받쳐 들고 걷는다"""
    d = walk(t); y = 1.0 + .5 * (d["hip"][1] - .9); d.update(hands=((-.17, y, .30), (.17, y, .30)), hold=[tray, bowl((-.075, y + .02, .35)), bowl((.095, y + .02, .35))], nod=.10, twist=0, lean=.03, pole=(.5, -.85, -.2)); return d


def waiter_serve(t):
    """왼손에 쟁반을 받치고 허리를 굽혀 그릇을 상에 내려놓은 뒤, 고개를 숙이고 빈 그릇을 거둔다"""
    b = keys(t, (0, 0), (.10, 0), (.26, 1), (.36, 1), (.50, 0), (.60, 0), (.72, 1), (.80, 1), (.94, 0)); n = keys(t, (0, 0), (.48, 0), (.54, 1), (.58, 1), (.64, 0)); r = mix((.10, 1.06, .30), (.14, .84, .58), b)
    return dict(hip=(.01 * S_(t), .905, -.06 * b), lean=.05 + .42 * b + .10 * n, nod=.14 + .10 * b + .2 * n, look=.3 * n, hands=((-.20, 1.05 - .05 * b, .24), r), hold=[tray] + ([bowl((r[0], r[1] - .01, r[2] + .06))] if .04 < t < .32 or t > .76 else []), mouth=1 if n > .4 else 0, blink=.54 < t < .58, pole=(.8, -.7, -.2))


def pattern(kind, X):      # 행인의 무늬(passers.py)를 윗옷에. low 가 붙으면 치마까지 한 벌
    from passers import prints
    k = kind.split("+"); prints("", k[0], k[0] if len(k) > 1 else "")(X)
def outfit(names, c, X):      # 행인의 장마철 옷을 덧입힌다
    import passers
    for n in names.split(): (getattr(passers, n) if n in ("vest", "ribbon", "bust") else passers.loose(.03, .006, .0))(c, X)
def rain(kind="", wear="", **k): return dict(sleeve="short", low="pants", **({"print": functools.partial(pattern, kind)} if kind else {}), **({"wear": functools.partial(outfit, wear)} if wear else {}), **k)


# 장마철이라 모두 반소매다. 둘이 나란히 앉아도 무늬와 색이 겹치지 않게
CAST = {
    "mu_waiter": dict(colors=C("d6a27c", "1e1a1c", "a3382e", "2c3040", "2a2630", over="2a2a34", hat="e6dcc8", trim="c9a67e", **THING), top="tee", low="pants", over="apron", hat="towel", hair="short", sleeve="short", tall=1.02, seed=3090),
    "mu_captain": dict(colors=C("c08a64", "b4aeaa", "2f5478", "4a4a50", "2a2424", top2="e4dcc4", **THING), top="camp", hair="buzz", old=1, beard=1, fat=1.10, belly=.03, seed=3061, **rain("leaf")),
    "mu_wife": dict(colors=C("dba884", "6a5c56", "e6dcc8", "4a4450", "3a2c2a", top2="9a4a50", **THING), top="tee", hair="bun", fem=True, old=1, tall=.93, glasses="4a3a34", seed=3062, **rain("stripe")),
    "mu_clerk": dict(colors=C("deab88", "221c20", "eeece4", "343a48", "221c20", top2="8fa6bc", **THING), top="shirt", hair="side", glasses="2a262c", seed=3063, **rain("pin")),
    "mu_nurse": dict(colors=C("e6b596", "3a2822", "7fb0a4", "3a3c48", "3a2e2e", top2="f0ead8", **THING), top="tee", hair="bun", fem=True, tall=.94, seed=3064, **rain("dots")),
    "mu_painter": dict(colors=C("cc9470", "2a2428", "8c8a80", "5a5648", "4a3e34", hat="d8d0bc", top2="c8c0a8", **THING), top="tee", hat="towel", hair="short", fat=1.05, seed=3065, **rain("yoke")),
    "mu_schoolboy": dict(colors=C("e0ae8a", "1c181c", "eeeee8", "26262e", "222024", **THING), top="shirt", hair="short", fat=.93, tall=.95, seed=3066, **rain()),
    "mu_schoolgirl": dict(colors=C("ebbc9c", "2a2024", "eceae2", "2c3448", "3a2a2a", tie="8a2e34", sock="26262e", **THING), top="shirt", hair="long", fem=True, tall=.91, seed=3067, **(rain("", "loose ribbon bust") | {"low": "skirt"})),
    "mu_teacher": dict(colors=C("d29c78", "7a7470", "b8c4cc", "4a4640", "2e2624", top2="6c8296", **THING), top="shirt", hair="side", old=1, glasses="3a322e", seed=3068, **rain("lines")),
    "mu_driver": dict(colors=C("c8906a", "2c2424", "4f7a5c", "3a3e4a", "2e2624", **THING), top="tee", hair="buzz", fat=1.14, belly=.04, seed=3069, **rain()),
    "mu_guest": dict(colors=C("e2b08c", "4a3026", "d8a83e", "38384a", "3a2c2c", top2="f2e6c4", **THING), top="tee", hair="bob", fem=True, tall=.95, seed=3070, **rain("leaf")),
    "mu_student": dict(colors=C("dca684", "33262a", "e8e2d2", "3a3a48", "3a3034", top2="c0503c", **THING), top="tee", hair="mess", fat=.95, seed=3071, **rain("band")),
    "mu_worker": dict(colors=C("c98f6c", "1f1a1c", "2c3a5c", "4a4238", "2a2424", top2="d8d4c8", **THING), top="tee", hair="buzz", fat=1.06, seed=3073, **rain("stripe")),
    "mu_lady": dict(colors=C("ecc0a0", "2e2226", "34486c", "34486c", "3a2a2c", top2="f0ece0", low2="f0ece0", sock="ecc0a0", **THING), top="tee", hair="long", fem=True, tall=.95, seed=3081, **(rain("dots+") | {"low": "skirt"})),
    "mu_elder": dict(colors=C("cf9c78", "c8c2bc", "e4dcc8", "3e3a38", "2c2624", over="7a6a48", trim="3a3028", top2="a89a7c", **THING), top="shirt", hair="short", old=1, glasses="3a322e", tall=.96, seed=3082, **rain("lines", "loose vest")),
    "mu_mate": dict(colors=C("d09a74", "241e20", "3f8494", "3a3a42", "2a2626", top2="f0d890", **THING), top="camp", hair="mess", fat=1.02, seed=3083, **rain("leaf")),
    "mu_father": dict(colors=C("cc946e", "2a2224", "e8e4d8", "3c4048", "2a2624", top2="6f8c74", **THING), top="shirt", hair="side", fat=1.08, belly=.03, seed=3084, **rain("lines")),
    "mu_mother": dict(colors=C("e8b898", "3e2a26", "d88a78", "42404a", "3a2c2a", **THING), top="tee", hair="bob", fem=True, tall=.95, seed=3085, **rain()),
    "mu_maid": dict(colors=C("e2b08e", "33242a", "a3382e", "2c3040", "2a2630", over="2a2a34", hat="a3382e", trim="c9a67e", **THING), top="tee", low="pants", over="apron", hat="towel", hair="bun", sleeve="short", fem=True, tall=.94, seed=3072),
}
P = functools.partial
CLIPS = {"mu_waiter_walk": ("mu_waiter", waiter_walk, 14, 14, 16), "mu_waiter_serve": ("mu_waiter", waiter_serve, 40, 10, 16), "mu_lady_gaze": ("mu_lady", P(gaze, way=-1, o=.4), 40, 5, 16), "mu_elder_broth": ("mu_elder", P(broth, way=1, o=.3), 24, 6, 16), "mu_mate_laugh": ("mu_mate", P(laugh, way=1, o=.3), 32, 7, 16), "mu_father_noodle": ("mu_father", P(noodle, way=.5, o=.55), 24, 8, 16), "mu_mother_dig": ("mu_mother", P(dig, way=1, o=.6), 32, 7, 16),      # 2층을 다시 지으며 는 손님
         "mu_captain_broth": ("mu_captain", P(broth, way=1), 24, 7, 16), "mu_wife_chat": ("mu_wife", P(dig, way=-1), 32, 7, 16), "mu_clerk_noodle": ("mu_clerk", P(noodle, way=.4), 24, 8, 16), "mu_nurse_noodle": ("mu_nurse", P(noodle, way=-1, o=.4), 24, 8, 16),
         "mu_painter_broth": ("mu_painter", P(broth, way=-1, o=.5), 24, 7, 16), "mu_boy_noodle": ("mu_schoolboy", P(noodle, way=1, o=.2), 24, 9, 16), "mu_girl_laugh": ("mu_schoolgirl", P(laugh, way=-1), 32, 7, 16), "mu_teacher_gaze": ("mu_teacher", gaze, 40, 5, 16),
         "mu_driver_noodle": ("mu_driver", P(noodle, way=-.6, o=.7), 24, 9, 16), "mu_guest_gaze": ("mu_guest", P(noodle, way=-.7, o=.55), 24, 8, 16), "mu_student_dig": ("mu_student", P(dig, way=1, o=.3), 32, 8, 16), "mu_worker_noodle": ("mu_worker", P(noodle, way=.5, o=.35), 24, 8, 16), "mu_maid_carry": ("mu_maid", carry, 48, 8, 16, 150)}


def draw(): front(); bay(); rooms(); seats(); signs(); keepsakes()
