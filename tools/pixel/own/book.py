"""책방 蓮根書房 의 그림. 책이 늘 때마다 옆과 위와 땅속으로 방을 이어 붙인 집이다. 이름은 연뿌리에서 왔다.
꾸밈은 옛 책방과 도서관의 정석(천장까지 닿는 책장, 사다리와 발판, 목록 카드 서랍, 초록 갓등, 균일가 책 상자)이고
색은 황토 회벽과 닳은 나무와 바랜 책등이다. 책등은 한 장에 모아 찍고 자리를 bk_spines.json 에 적는다. 책 한 권 한 권은 Book.gd 가 세운다."""
import json
import math

import numpy as np
from brush import ART, CLEAR, STEP, Canvas, HUSH
from parts import bricks, mortar
from people import C, S_, V, keys
from ramen import T, plank
from uta import rub

for names, how in (("front", (.35, 1.1, .85)), ("ochre", (.5, 1.0, .85)), ("plaster", (.5, 1.0, .85)), ("shelf", (.4, 1.0, .95)), ("floor", (.4, 1.0, .9)), ("ceil", (.45, .9, .9)), ("beam", (.4, .9, .9)), ("brick", (.45, 1.0, .8)), ("cellar", (.45, 1.0, .8)), ("siding", (.4, 1.0, .85)), ("cards", (.25, 1., .95))):
    HUSH["bk_" + names] = how

W, TOP = 160, 224
def up(h): return TOP - h * 32
S6 = 1 / 6


def volume(c, x, top, w, h, tint):
    """책 한 권의 등. 가운데가 밝고 가장자리가 어둡다"""
    c.rect(x, top, w, h, tint); n = round(w * 6)
    for i in range(n): u = (i + .5) / n; c.shift(x + i * S6, top, S6, h, 1 if .22 < u < .5 else (-1 if u > .8 or u < .07 else 0))
    for _ in range(int(w * h * .4)): c.shift(x + c.d.uniform(0, w), top + c.d.uniform(0, h), S6 * c.d.choice([1, 2]), S6, c.d.choice([1, -1]))
    c.shift(x, top, w, S6, 2); c.shift(x, top + h - S6, w, S6, -1)


def families(c, d, words):
    """같은 옷을 입은 책들. 전집은 권수만 다르고, 문고본은 키가 똑같고 얇으며, 화집은 크고 납작하다. 책장이 갈래마다 달라 보이는 까닭이다"""
    sets, small, big = [], [], []; at = lambda *v: [round(q, 4) for q in v]
    LOOK = [("r1", "o4", "k1"), ("b1", "s5", "r2"), ("t1", "o4", "k1"), ("s4", "k1", "r1"), ("w2", "o4", "r1"), ("k2", "o3", "r2"), ("s5", "k2", "b1"), ("r2", "s6", "k1"), ("b2", "s6", "k1"), ("w4", "k1", "s5"), ("v1", "o4", "k1"), ("t2", "s6", "w1"), ("o2", "k0", "s5"), ("s3", "k0", "r1")]
    for n, (tint, ink, band) in enumerate(LOOK):
        x, y = (n % 7) * 13.6, 60 + n // 7 * 10; w = (1.5, 1.33, 1.17)[n % 3]; h = 8.9 - (n * 5 % 7) * .22; name = "".join(d.sample(words, 2)); one = []
        for i in range(8):
            top = y + 9.6 - h; volume(c, x, top, w, h, tint)
            if n % 3 == 0: c.rect(x, top + 1., w, 2.9, band); c.rect(x, top + 1., w, S6, ink); c.rect(x, top + 3.9, w, S6, ink); c.text(name, x + w / 2, top + 2.45, min(1.3, w * .95), "s6" if band[1] in "012" else "k1", None, "min", down=True, gap=-1.6)
            elif n % 3 == 1: [c.rect(x, top + q, w, S6, ink) for q in (.7, 1., 4.7, h - 1.2, h - .9)]; c.text(name, x + w / 2, top + 2.8, min(1.3, w * .95), ink, None, "min", down=True, gap=-1.6)
            else: c.rect(x + S6, top + .8, w - 2 * S6, 3.4, "s6"); c.text(name, x + w / 2, top + 2.5, min(1.2, w * .9), "k1", None, "min", down=True, gap=-1.6)
            c.text("一二三四五六七八"[i], x + w / 2, top + 5.9, min(1.2, w * .9), ink, None, "min"); one.append(at(x, top, w, h)); x += w + S6
        sets.append(one)
    for y in (80, 85.4):                                                                                                      # 문고본. 같은 출판사 것끼리 띠 색이 이어진다
        x = 0.
        while x < 92:
            tint, cap = d.choice([("s5", "r2"), ("s5", "t2"), ("s4", "b2"), ("s6", "o3"), ("w5", "k2"), ("s5", "w3"), ("s4", "g2"), ("o4", "r1")]); part = []
            for _ in range(d.randint(7, 14)):
                w = d.choice([.5, .5, .67, .67, .83, 1.]); h = 4.83
                if x + w > 95.5: break
                volume(c, x, y + .2, w, h, tint); c.rect(x, y + .2, w, d.choice([.67, .67, .83]), cap); c.rect(x, y + h - .6, w, S6 * 2, cap)
                if w > .6: [c.rect(x + w / 2 - S6, y + 1.5 + q * .5, S6 * d.choice([1, 2]), S6 * 2, "k1") for q in range(d.randint(3, 5))]
                else: c.rect(x + w / 2 - S6 / 2, y + 1.5, S6, d.uniform(1.2, 2.2), "k2")
                part.append(at(x, y + .2, w, h)); x += w + S6
            if len(part) > 2: small.append(part)
            x += S6
    x = 0.
    while x < 93:                                                                                                             # 화집과 지도첩
        w, h = d.choice([.5, .67, 1., 1.33, 1.8]), d.uniform(8.8, 9.7); k = d.choice(["k1", "k2", "s6", "s5", "r2", "b1", "t1", "w1", "s4"]); volume(c, x, 101 - h, w, h, k); ink = "k1" if k in ("s6", "s5", "s4") else d.choice(["s6", "o4"])
        if w > .9: c.text("".join(d.sample(words, 3)), x + w / 2, 101 - h * .62, min(1.4, w * .9), ink, None, "min", down=True, gap=-1.2)
        c.rect(x, 100, w, S6 * 2, ink); big.append(at(x, 101 - h, w, h)); x += w + S6
    for i in range(16):                                                                                                       # 가로로 뉘어 쌓은 옛 책(和本)의 밑면 열여섯 무더기. 종이 끝에 먹으로 제목을 적어 둔다
        x, y = i * 6, 101.4; h = 0.
        while h < 10: t = d.choice([.33, .5, .5, .67, .83]); c.rect(x, y + h, 5.83, t, d.choice(["s5", "s4", "s5", "w5"])); c.rect(x, y + h, 5.83, S6, d.choice(["b1", "b2", "t1", "o2", "w3", "k2"])); [c.rect(x + 2 + q * .5, y + h + S6 * 2, S6 * d.choice([1, 2]), S6, "k2") for q in range(d.randint(2, 5)) if t > .4]; h += t
        [c.shift(x + d.uniform(0, 5), y + d.uniform(0, 10), d.uniform(.3, 1.6), S6, d.choice([1, -1])) for _ in range(24)]
    return sets, small, big


def spines():
    """책등 이백여 권. 폭과 키와 빛바램이 다 다르다. 아래쪽 흰 딱지는 옛 도서관의 분류표다"""
    c = Canvas(96, 112, "k1", 1601, scale=6); d = c.d; spots = []; y = 0
    words = "海町花鳥風月山川星雨雪船灯庭旅道夢音色石木草魚夜朝春秋冬夏空雲古今人心水火土金本詩文史地図絵歌"
    for j in range(6):
        x = 0.
        while x < 95:
            w = round(d.choice([.7, .8, 1, 1, 1.2, 1.3, 1.5, 1.8, 2.2]) * 6) / 6; h = round(d.uniform(6.4, 9.2) * 6) / 6
            if x + w > 96: break
            k, lo = d.choice([("r", 1), ("r", 2), ("b", 1), ("b", 2), ("t", 1), ("t", 2), ("g", 2), ("w", 2), ("w", 3), ("w", 4), ("o", 1), ("o", 2), ("s", 3), ("s", 4), ("s", 5), ("s", 5), ("v", 2), ("w", 5), ("k", 2)])
            top = y + 9.6 - h; c.rect(x, top, w, h, f"{k}{lo}"); n = round(w * 6)
            for i in range(n):          # 등이 둥글어 가운데가 밝고 가장자리가 어둡다
                u = (i + .5) / n; c.shift(x + i * S6, top, S6, h, 1 if .22 < u < .5 else (-1 if u > .8 or u < .07 else 0))
            pale = lo >= 4 or k == "s"; ink = ("k1" if pale else d.choice(["o4", "s6", "o3", "s5"])); kind = d.random()
            if kind < .34: [c.rect(x, top + q, w, S6, ink) for q in (.8, 1.2, h - 1.4)]
            elif kind < .5: c.rect(x + S6, top + 1.2, w - 2 * S6, h * .36, "s5" if not pale else "r1"); ink = "k1" if not pale else "s6"
            elif kind < .62: [c.rect(x, top + h * q, w, S6 * 2, f"{k}{lo + 1}") for q in (.2, .4, .6, .8)]
            if w >= .99: c.text("".join(d.choice(words) for _ in range(d.choice([2, 3, 3, 4]))), x + w / 2, top + h * .40, min(1.35, w * .95), ink, None, "min", down=True, gap=-1.75)
            else: [c.rect(x + w / 2 - S6, top + 1.4 + q * .5, S6 * d.choice([1, 2]), S6 * 2, ink) for q in range(d.randint(4, 8))]
            if d.random() < .42: c.rect(x, top + h - 1.7, w, 1., "s6"); c.rect(x + S6, top + h - 1.4, max(S6, w - 2 * S6), S6, "k2" if d.random() < .6 else "r2"); c.rect(x + S6, top + h - 1.05, max(S6, w * .5), S6, "k2")
            for _ in range(int(w * h * .5)): c.shift(x + d.uniform(0, w), top + d.uniform(0, h), S6 * d.choice([1, 2]), S6, d.choice([1, 1, -1]))
            c.shift(x, top, w, S6, 2); c.shift(x, top + h - S6, w, S6, -1)
            spots.append([round(x, 4), round(top, 4), round(w, 4), round(h, 4), 2 if pale else {"r": 0, "o": 0, "v": 0, "w": 3, "k": 3}.get(k, 1)]); x += w + S6
        y += 10
    sets, small, big = families(c, d, words)
    c.save("bk_spines", .5); (ART / "bk_spines.json").write_text(json.dumps(dict(high=112, mix=spots, sets=sets, small=small, big=big)))
    c = Canvas(48, 32, "w3", 1602, scale=6); d = c.d                                                                          # 앞표지 스물네 장
    for j in range(4):
        for i in range(8):
            x, y = i * 6, j * 8; k, lo = d.choice([("r", 2), ("b", 2), ("t", 2), ("s", 5), ("o", 3), ("w", 4), ("v", 2), ("s", 4), ("g", 3), ("b", 3)]); c.rect(x, y, 6, 8, f"{k}{lo}"); ink = "k1" if k == "s" or lo > 3 else "s6"; kind = d.randrange(5)
            if kind == 0: c.rect(x + .8, y + .8, 4.4, 6.4, f"{k}{lo + 1}"); c.text(d.choice(["海", "町", "庭", "星", "船"]), x + 3, y + 3.2, 3, ink, None, "min")
            elif kind == 1: c.ring(x + 3, y + 4.6, 1.7, "o4", "o3"); c.rect(x, y + 5.4, 6, 2.6, f"{k}{max(0, lo - 1)}"); c.text(d.choice(["夕凪", "帰帆", "雨傘"]), x + 3, y + 1.4, 1.7, ink, None, "min")
            elif kind == 2: [c.rect(x + .6, y + q, 4.8, S6, ink) for q in (.8, 1.2, 6.6, 7)]; c.text(d.choice(["地図帖", "植物記", "船乗り"]), x + 3, y + 3.6, 1.5, ink, None, "min")
            elif kind == 3: [c.line(x + d.uniform(.5, 5), y + 7, x + d.uniform(.5, 5), y + 3, f"{k}{lo + 1}", None, S6) for _ in range(7)]; c.rect(x + 1, y + 1, 4, 1.6, "s6"); c.text("詩集", x + 3, y + 1.8, 1.4, "k1", None, "min")
            else: c.rect(x + 1.6, y + 1, 2.8, 5, "s5"); c.text(d.choice(["古今", "郷土", "随筆"]), x + 3, y + 3.4, 1.7, "k1", None, "min", down=True, gap=-1.6)
            c.edge(x, y, 6, 8, f"{k}{lo + 1}", f"{k}{max(0, lo - 1)}", S6); c.rect(x, y, S6 * 2, 8, f"{k}{max(0, lo - 1)}")
            for _ in range(8): c.shift(x + d.uniform(0, 5), y + d.uniform(0, 7.6), d.uniform(.2, 1), S6, d.choice([1, -1]))
    c.save("bk_covers", .4)
    c = Canvas(24, 24, "s5", 1603, scale=6)
    for y in range(144): c.shift(0, y * S6, 24, S6, d.choice([0, 0, 0, -1, -1, 1]))
    c.specks(0, 0, 24, 24, 20, -1); c.save("bk_pages", .4)
    for n in range(3):                                                                                                        # 펼친 책
        c = Canvas(12, 8, "s6", 1604 + n, scale=6); [c.rect(x + .7, y, c.d.uniform(2.6, 4.4), S6, "s3") for x in (0, 6) for y in np.arange(1, 7, .42)]; c.fade(4.6, 0, 1.4, 8, -1, 0, 1, True); c.rect(5.9, 0, S6, 8, "s2"); c.fade(6, 0, 1.4, 8, -1, 1, 0, True); c.edge(0, 0, 12, 8, "s6", "s4", S6)
        if n: c.rect(6.8, 1, 4, 2.6, "s4"); [c.line(7 + i * .5, 3.4, 7.4 + i * .5, 1.4 + (i * 7 % 3) * .4, "k2", None, S6) for i in range(7)]
        c.save(f"bk_open{n}", .3)


def shell():
    c = Canvas(96, 64, "w3", 1610); plank(c, 0, 0, 96, 64, "w", 3, 11, False)                                                 # 책장 널
    c.specks(0, 0, 96, 64, 50, 1); [c.shift(c.d.uniform(0, 80), c.d.uniform(0, 63), c.d.uniform(4, 16), T, 1) for _ in range(40)]; c.save("bk_shelf")
    c = Canvas(160, 128, "w3", 1611)                                                                                          # 마루. 사람 다닌 길은 닳아 밝다
    for j in range(16):
        x = -c.d.uniform(0, 40)
        while x < 160: l = c.d.uniform(40, 70); a, b = max(0, x), min(160, x + l); lo = 3 + (c.d.random() < .3) - (c.d.random() < .3); c.rect(a, j * 8, b - a, 8, f"w{lo}"); [c.shift(a + c.d.uniform(0, max(.1, b - a - 8)), j * 8 + c.d.uniform(.6, 7.4), c.d.uniform(3, 14), T, c.d.choice([1, -1, -1])) for _ in range(int((b - a) / 3))]; c.rect(a, j * 8, b - a, T, "w5" if c.d.random() < .5 else "w4"); c.rect(a, j * 8 + 8 - T, b - a, T, "k0"); c.rect(a, j * 8, T, 8, "k0"); [c.rect(q, j * 8 + v, T, T, "k1") for q in (a + 1.2, b - 1.6) for v in (1.8, 6)]; x += l
    for _ in range(26): c.fade(c.d.uniform(0, 150), c.d.uniform(0, 120), c.d.uniform(8, 26), c.d.uniform(4, 12), c.d.choice([1, 1, -1]), .3, .05)
    c.save("bk_floor")
    c = Canvas(96, 96, "o3", 1612); c.rect(0, 0, 96, 96, "w5")                                                                # 누렇게 뜬 회벽
    for _ in range(12): c.fade(c.d.uniform(-10, 80), c.d.uniform(0, 80), c.d.uniform(20, 40), c.d.uniform(16, 40), c.d.choice([1, -1]), .5, .1)
    for _ in range(5):
        x, y = c.d.uniform(4, 90), c.d.uniform(0, 40)
        for _ in range(40): c.shift(x, y, T, 1, -2); x += c.d.uniform(-.7, .7); y += .9
    c.drips(0, 0, 96, 16, 50); c.specks(0, 0, 96, 96, 120, -1, 2); c.save("bk_plaster")
    c = Canvas(96, 96, "o2", 1613)                                                                                            # 바깥의 황토벽
    for _ in range(16): c.fade(c.d.uniform(-10, 80), c.d.uniform(0, 80), c.d.uniform(20, 50), c.d.uniform(16, 40), c.d.choice([1, -1]), .5, .1)
    [c.shift(c.d.uniform(0, 92), c.d.uniform(0, 95), c.d.uniform(1, 6), T, c.d.choice([1, -1])) for _ in range(500)]; c.drips(0, 0, 96, 20, 60); c.save("bk_ochre")
    c = Canvas(96, 48, "w2", 1614); plank(c, 0, 0, 96, 48, "w", 1, 12, False); c.rect(0, 0, 96, T, "w4"); c.save("bk_beam")
    c = Canvas(96, 96, "w2", 1615); plank(c, 0, 0, 96, 96, "w", 2, 9); [c.rect(x, 0, T, 96, "k0") for x in range(0, 96, 9)]; c.fade(0, 0, 96, 96, -1, .3, .3); c.save("bk_ceil")
    c = Canvas(96, 96, "r2", 1616); bricks(c, 0, 0, 96, 96, "r", 1)                                                            # 지하의 벽돌. 회가 하얗게 배어 나왔다
    for _ in range(14): c.fade(c.d.uniform(-8, 80), c.d.uniform(0, 84), c.d.uniform(12, 34), c.d.uniform(6, 20), 1, .7, 0)
    [c.rect(c.d.uniform(0, 94), c.d.uniform(0, 95), c.d.uniform(.6, 3), T, "s3") for _ in range(160)]; c.fade(0, 60, 96, 36, -1, 0, 1); c.fade(0, 0, 96, 12, -1, 1, 0); c.save("bk_brick")
    c = Canvas(96, 96, "s2", 1617); mortar(c, 0, 0, 96, 96, "s", 2)
    for j in range(6):
        for i in range(6): x, y = i * 16 + (j % 2) * 8, j * 16; [c.rect(q, y, 16, 16, f"s{2 + (c.d.random() < .3)}") for q in (x, x - 96)]; [c.edge(q, y, 16, 16, "s3", "k1", T * 2) for q in (x, x - 96)]
    c.specks(0, 0, 96, 96, 160, -1); c.specks(0, 0, 96, 96, 70, 1); c.save("bk_cellar")
    c = Canvas(28, 9, "w3", 1618); plank(c, 0, 0, 28, 9, "w", 3, 4.5, False); c.rect(0, 0, 28, 1, "w5"); rub(c, 14, 3, 9, 3, 160, 1); c.rect(0, 9 - T, 28, T, "k0"); c.save("bk_tread")
    c = Canvas(28, 8, "w2", 1619); plank(c, 0, 0, 28, 8, "w", 1, 8, False); c.rect(0, 0, 28, 1, "k0"); [c.shift(c.d.uniform(4, 22), c.d.uniform(2, 7), c.d.uniform(1, 4), T * 2, 1) for _ in range(9)]; c.save("bk_riser")
    c = Canvas(20, 34, None, 1620); c.rect(0, 0, 20, 34, "k2"); c.edge(0, 0, 20, 34, "s3", "k0", T * 2); [c.rect(1.6 + i * 2.2, 1.6, 1.3, 30.8, None) for i in range(8)]; [c.rect(1, y, 18, .8, "k2") for y in (8, 16.6, 25)]; c.save("bk_grille")
    c = Canvas(96, 32, "w3", 1621); plank(c, 0, 0, 96, 32, "w", 3, 5, False); [c.rect(0, y, 96, T * 2, "k0") for y in np.arange(5, 32, 5)]; [c.rect(0, y + T * 2, 96, T, "w5") for y in np.arange(0, 32, 5)]; c.drips(0, 0, 96, 30, 20); c.save("bk_siding")      # 나중에 덧댄 비늘판
    c = Canvas(64, 48, "r1", 1622)                                                                                            # 닳은 깔개
    for x, y, w, h, k in ((0, 0, 64, 48, "r1"), (2, 2, 60, 44, "o2"), (3, 3, 58, 42, "r2"), (8, 8, 48, 32, "b1"), (9, 9, 46, 30, "r1")): c.rect(x, y, w, h, k)
    for i in range(6): [c.ring(12 + i * 8, y, 2, "o2", "r2") for y in (16, 31)]; c.line(8 + i * 8, 24, 12 + i * 8, 20, "o2"); c.line(12 + i * 8, 20, 16 + i * 8, 24, "o2")
    c.specks(0, 0, 64, 48, 160, -1); c.fade(20, 10, 26, 30, 1, .5, .2); c.save("bk_rug")


def outside():
    c = Canvas(W, TOP, "o2", 1630); o = Canvas(96, 96, "o2", 1613); o.d.seed(3)
    for _ in range(40): c.fade(c.d.uniform(-10, 150), c.d.uniform(0, 210), c.d.uniform(20, 60), c.d.uniform(16, 40), c.d.choice([1, -1]), .5, .1)
    [c.shift(c.d.uniform(0, 156), c.d.uniform(0, TOP), c.d.uniform(1, 6), T, c.d.choice([1, -1])) for _ in range(1500)]
    c.rect(116, 0, 44, TOP, "w3")                                                                                             # 오른쪽 삼분의 일은 뒤에 이어 붙인 판잣집
    for y in np.arange(0, TOP, 6): c.rect(116, y, 44, 6, f"w{3 + (c.d.random() < .25) - (c.d.random() < .25)}"); [c.shift(116 + c.d.uniform(0, 36), y + c.d.uniform(1, 5), c.d.uniform(3, 10), T, c.d.choice([1, -1])) for _ in range(12)]; c.rect(116, y, 44, T, "w5"); c.rect(116, y + 6 - T * 2, 44, T * 2, "k0")
    for x, w in ((0, 5), (112, 5), (155, 5)): c.rect(x, 0, w, TOP, "w2"); plank(c, x, 0, w, TOP, "w", 1, w); c.rect(x, 0, T, TOP, "w4"); c.rect(x + w, 0, T * 2, TOP, "k0")
    for y, h in ((up(6.85), 7), (up(3.42), 6), (up(5.55), 3)): c.rect(0, y, W, h, "w2"); plank(c, 0, y, W, h, "w", 1, h, False); c.rect(0, y, W, T, "w4"); c.rect(0, y + h, W, T * 2, "k0"); c.fade(0, y + h, W, 7, -1, .9, 0)
    for x in (30, 84): c.rect(x, up(6.6), 3, 104, "w2"); plank(c, x, up(6.6), 3, 104, "w", 1, 3); c.rect(x, up(6.6), T, 104, "w4")
    c.rect(124, up(5.1), 24, 34, "w2"); c.edge(124, up(5.1), 24, 34, "w4", "k0", T * 2); c.rect(126, up(5.1) + 2, 20, 30, "o3", 120); c.fade(126, up(5.1) + 2, 20, 30, -1, .7, .2); [c.rect(126 + q, up(5.1) + 2, 1, 30, "w2", 0) for q in (6, 13)]; c.rect(126, up(5.1) + 16, 20, 1, "w2", 0)
    for i in range(9): h = c.d.uniform(6, 11); c.rect(126.4 + i * 2.1, up(5.1) + 32 - h, 1.8, h, c.d.choice(["k2", "w2", "r0", "b0"]), 0)                      # 창턱에 꽂힌 책들
    c.rect(33, up(5.42), 51, 58, None); c.rect(5, up(3.2), 107, TOP, None); c.rect(117, up(3.2), 38, TOP, None); c.save("bk_front")
    c = Canvas(96, 15, "w4", 1631); plank(c, 0, 0, 96, 15, "w", 3, 15, False); c.edge(0, 0, 96, 15, "w6", "k0", T * 2); [c.text(w, 16 + i * 21, 7.4, 11, "k0", None, "min", under="w6") for i, w in enumerate("蓮根書房")]; c.specks(0, 0, 96, 15, 40, -1); c.save("bk_name")
    c = Canvas(29, 78, "w2", 1632); plank(c, 0, 0, 29, 78, "w", 2, 6); c.edge(0, 0, 29, 78, "w4", "k0", T * 2)                                             # 유리문
    c.rect(3.6, 4, 21.8, 46, None); c.edge(2.6, 3, 23.8, 48, "k0", "w4", 1); c.rect(3.6, 4, 21.8, 46, None); [c.rect(3.6 + x, 4, 1, 46, "w2") for x in (6.6, 14)]; [c.rect(3.6, 4 + y, 21.8, 1, "w2") for y in (14, 30)]
    c.edge(4, 54, 21, 20, "k0", "w4", T * 2); c.ring(25.6, 45, 1.3, "o3", "o4"); rub(c, 25, 45, 3, 6, 60, 1); c.save("bk_door")
    c = Canvas(20, 9, "s6", 1633); c.edge(0, 0, 20, 9, "s6", "w4", T); c.text("均一 百円", 10, 4.4, 4.2, "r2", None, "min"); c.save("bk_cheap")
    for n, (word, sub) in enumerate((("文学", ""), ("詩", ""), ("地図", ""), ("船と海", ""), ("植物", ""), ("郷土史", ""), ("地下 古書", ""), ("二階 閲覧室", ""), ("美術", ""), ("こども", ""))):
        w = 6 + len(word) * 5.2; c = Canvas(w, 8, "w2", 1640 + n); plank(c, 0, 0, w, 8, "w", 2, 8, False); c.edge(0, 0, w, 8, "w4", "k0", T); c.text(word, w / 2, 4, 5, "s6", None, "min"); c.save(f"bk_sign{n}")


def goods():
    c = Canvas(60, 32, "w3", 1650); plank(c, 0, 0, 60, 32, "w", 2, 16, False)                                                 # 목록 카드 서랍
    for j in range(4):
        for i in range(8): x, y = .8 + i * 7.35, .8 + j * 7.8; c.rect(x, y, 6.7, 7, f"w{3 + (c.d.random() < .3)}"); c.edge(x, y, 6.7, 7, "w5", "k0", T); c.rect(x + 1.3, y + 1.2, 4, 2, "s6"); c.edge(x + 1.3, y + 1.2, 4, 2, "o3", "o1", T); c.rect(x + 1.9, y + 2, 2.6, T, "k2"); c.ring(x + 3.1, y + 5, .7, "o2", "o4")
    c.save("bk_cards")
    c = Canvas(20, 5, "w4", 1651); plank(c, 0, 0, 20, 5, "w", 4, 5, False); c.rect(0, 0, 20, T, "w6"); c.save("bk_round"); c = Canvas(12, 12, "w4", 1652); plank(c, 0, 0, 12, 12, "w", 4, 6); rub(c, 6, 6, 4, 4, 120, 1); c.save("bk_seat")      # 둥근 걸상
    for n, k in enumerate(("r", "t", "o")): c = Canvas(32, 32, f"{k}{1 + (n == 1)}", 1653 + n); [c.shift(0, y * T, 32, T, (0, 1, 0, -1)[y % 4]) for y in range(96)]; [c.shift(x, 0, T, 32, -1) for x in range(0, 32, 2)]; rub(c, 16, 14, 10, 9, 200, 1); c.edge(0, 0, 32, 32, f"{k}{3}", "k0", T * 2); c.save(f"bk_cloth{n}")
    c = Canvas(48, 48, "r1", 1656); [c.fade(c.d.uniform(0, 36), c.d.uniform(0, 36), 16, 14, c.d.choice([1, -1]), .5, .1) for _ in range(9)]; c.specks(0, 0, 48, 48, 26, 1)                                                            # 단추 박은 가죽
    for y in range(6, 48, 12):
        for x in range(6 + (y // 12 % 2) * 6, 48, 12): c.ring(x, y, .7, "k1", "r3"); [c.line(x, y, x + a * 6, y + b * 6, "r0", None, T) for a, b in ((1, 1), (-1, 1), (1, -1), (-1, -1))]
    c.save("bk_leather")
    c = Canvas(13, 14, None, 1657); c.turned(6.4, 0, [(0, 4.2), (.6, 5), (4.2, 5.8), (4.6, 5.4)], "t", 3.6); c.rect(3.4, 4.4, 6, .8, "o5", 235); c.rect(6, 5, .9, 7, "o2"); c.rect(6, 5, T, 7, "o4"); c.turned(6.4, 11.4, [(0, 1), (1, 2.6), (2.2, 3.2)], "o", 2.8); c.line(8.8, 5, 8.8, 7.4, "o3", None, T); c.save("bk_green")      # 열람실의 초록 갓등
    c = Canvas(13, 9, None, 1658); c.turned(6.4, 0, [(0, .6), (1.4, .8), (1.6, 1.6), (4, 5.2), (5.2, 6)], "s", 4.6); c.ring(6.3, 6, 1.6, "o5", "o5", 235); c.save("bk_shade", .3)
    c = Canvas(7, 9, None, 1659); c.rect(3, 0, .9, 2.4, "k2"); c.turned(3.4, 2, [(0, .8), (1, 1.6), (3, 2.3), (4.6, 1.4)], "o", 4.6, 240); c.save("bk_bulb", .2)
    c = Canvas(18, 17, None, 1660); c.rect(1, 6, 16, 11, "k2"); c.edge(1, 6, 16, 11, "s3", "k0", T); c.rect(3, 0, 12, 6, "k1"); c.edge(3, 0, 12, 6, "o3", "k0", T); c.rect(4.6, 1.4, 8.8, 3, "s6"); c.text("150", 9, 2.9, 2.6, "k1"); [c.ring(4.4 + i * 2.6, 9 + j * 2.4, .8, "o3", "s6") for j in range(2) for i in range(4)]; c.rect(2, 14, 14, 2, "o1"); c.edge(2, 14, 14, 2, "o3", "o0", T); c.save("bk_till")      # 옛 금전 등록기
    c = Canvas(44, 34, "s5", 1661); c.edge(0, 0, 44, 34, "w3", "w1", 1); c.rect(2, 2, 40, 30, "s5"); d = c.d                                              # 누런 옛 해도
    a = np.array([[math.sin(x * .16 + y * .05) + math.sin(y * .21 - x * .07) + .5 * math.sin(x * .4 + y * .3) for x in np.arange(0, 40, T)] for y in np.arange(0, 30, T)]); box = c.box(2, 2, 40, 30); a = a[:c.a[box].shape[0], :c.a[box].shape[1]]
    c.a[box] = np.where(a > .75, STEP["w6"], np.where(a > .55, STEP["w4"], np.where(np.abs(a - .1) < .04, STEP["b4"], np.where(np.abs(a + .5) < .04, STEP["b4"], c.a[box])))); [c.line(8, 26, 8 + math.cos(q) * 30, 26 - math.sin(q) * 30, "s4", None, T) for q in np.arange(0, 1.7, .26)]; c.ring(8, 26, 3, "r2", None, None, T); c.text("水道図", 34, 6, 3.4, "k1", None, "min"); c.specks(2, 2, 40, 30, 80, -1); c.save("bk_map")
    c = Canvas(28, 40, "b3", 1662); c.rect(0, 0, 28, 40, "o4", 150); c.fade(0, 0, 28, 24, 1, .8, 0); c.fade(0, 22, 28, 18, -1, 0, .9)                      # 뒷마당 창밖의 저녁
    [petals(c, c.d.uniform(0, 28), c.d.uniform(4, 40)) for _ in range(90)]; c.light(0, 0, 28, 40, 120); c.save("bk_yard")
    c = Canvas(10, 9, None, 1663); c.turned(5, 1, [(0, .4), (.6, 2.6), (2, 3.8), (3.8, 4), (5.6, 3.2), (6.6, 1.4)], "b", 3.2); c.line(1, 7.6, 5, 8.6, "o3", None, .6); c.line(5, 8.6, 9, 7.6, "o3", None, .6); c.rect(4, 4, 2, 1.4, "w5"); c.rect(6, 2.6, 1.6, 1, "w5"); c.save("bk_globe")
    c = Canvas(8, 8, "s4", 1665); [c.shift((x + y) % 8, y, T * 2, T, -1) for y in np.arange(0, 8, T) for x in range(0, 8, 1)]; c.save("bk_twine")
    c = Canvas(16, 16, "k2", 1664); c.specks(0, 0, 16, 16, 20, 1); c.save("bk_iron")
    for n, (word, ink) in enumerate((("初版", "k1"), ("揃三千円", "k1"), ("絶版", "r2"), ("美本", "k1"), ("和本", "k1"), ("署名入", "r2"), ("端本", "k1"), ("非売品", "r2"))):      # 책장에 늘어뜨린 값 쪽지
        h = 2.4 + len(word) * 1.5; c = Canvas(1.9, h, "s6", 1670 + n, scale=6); c.rect(0, 0, 1.9, .34, "r2"); c.text(word, .95, h / 2 + .3, 1.45, ink, None, "min", down=True, gap=-1.75); c.specks(0, 0, 1.9, h, 3, -1); c.save(f"bk_tan{n}", .3)
    for n, (word, sub, ink) in enumerate((("古書買入", "一冊より伺います", "r2"), ("お静かに", "店主", "k1"), ("棚の本は", "ご自由にお読み下さい", "k1"))):
        c = Canvas(9, 12, "s5", 1680 + n, scale=6); c.edge(0, 0, 9, 12, "s6", "s3", T); c.text(word, 5.4, 5.6, 2.0, ink, None, "min", down=True, gap=-1.75); c.text(sub, 2.2, 6., .95, "k2", None, "min", down=True, gap=-1.85); c.specks(0, 0, 9, 12, 10, -1); [c.rect(x, .4, .5, .5, "o3") for x in (.6, 7.9)]; c.save(f"bk_note{n}")
    for n in range(3):                                                                                                        # 계단 벽에 건 옛 판화
        c = Canvas(18, 14, "w1", 1690 + n, scale=6); c.edge(0, 0, 18, 14, "w4", "k0", T * 2); c.rect(1, 1, 16, 12, "s5"); c.rect(2.2, 2, 13.6, 9.4, ("b3", "o4", "t2")[n]); c.fade(2.2, 2, 13.6, 5, 1, .9, 0)
        if n == 0: c.rect(2.2, 8, 13.6, 3.4, "b1"); [c.rect(2.2 + i * 1.7, 8.4 + (i % 3) * .9, 1.2, T, "b4") for i in range(8)]; c.line(8, 8.4, 8, 3.4, "k1", None, T * 2); [c.line(8.3, 3.8 + i * .3, 8.3 + i * .32, 3.8 + i * .3, "s6", None, T) for i in range(12)]; c.rect(6, 8, 5.4, 1, "k1")
        elif n == 1: c.ring(11.6, 5.2, 1.5, "r2", "r2"); [c.line(2.7, 10.9 - i * .12, 2.2 + 6 + i * .3, 7. + i * .3, "w2", None, T * 2) for i in range(14)]; [c.line(4 + i * 1.3, 4 + (i % 2) * .6, 4.5 + i * 1.3, 3.7 + (i % 2) * .6, "k1", None, T) for i in range(4)]
        else: c.rect(2.2, 9.6, 13.6, 1.8, "g1"); [c.line(4 + i * 2.1, 10.2, 4.4 + i * 2.1, 3.4 + (i * 5 % 3), "g1", None, T * 3) for i in range(6)]; [petals(c, c.d.uniform(2.6, 14.6), c.d.uniform(3, 7)) for _ in range(40)]
        c.specks(1, 1, 16, 12, 12, -1); c.save(f"bk_print{n}")
    c = Canvas(11, 26, "w2", 1695); plank(c, 0, 0, 11, 26, "w", 2, 11); c.edge(0, 0, 11, 26, "w4", "k0", T * 2); c.rect(1.2, 13, 8.6, 11.6, "k1"); c.edge(1.2, 13, 8.6, 11.6, "k0", "w4", T); c.ring(5.5, 6.4, 4.3, "o2", "s6", None, T * 2)      # 기둥시계. 다섯 시 사십 분
    [c.rect(5.5 + math.sin(i * math.pi / 6) * 3.4 - .2, 6.4 - math.cos(i * math.pi / 6) * 3.4 - .2, .4, .4, "k1") for i in range(12)]; c.line(5.5, 6.4, 5.5 + 1.0, 6.4 + 1.9, "k0", None, T * 2); c.line(5.5, 6.4, 5.5 - 2.6, 6.4 + 1.5, "k0", None, T); c.save("bk_clock")
    c = Canvas(3, 9, None, 1696); c.rect(1.4, 0, .3, 6.4, "o3"); c.ring(1.5, 7.2, 1.3, "o4", "o3"); c.save("bk_bob", .2)
def petals(c, x, y): k = c.d.choice(["g2", "g3", "t2", "g1"]); c.rect(x, y, c.d.uniform(.6, 2.4), c.d.uniform(.6, 1.6), k)


# ---- 사람
def leafbook(a, big=1.):
    """두 손에 펼쳐 든 책. a 는 넘기는 책장"""
    def go(f, ends, face):
        m = (ends[0][0] + ends[1][0]) / 2 + V(0, .03, .015)
        for s in (-1, 1): f.stack(m + V(s * .055 * big, -.075 * big, .012), m + V(s * .055 * big, .075 * big, -.012), [(0, .054 * big, .010), (1, .054 * big, .010)], "page", .10, 5, -s * .30); f.stack(m + V(s * .057 * big, -.08 * big, .026), m + V(s * .057 * big, .08 * big, .002), [(0, .057 * big, .006), (1, .057 * big, .006)], "cover", .1, 2, -s * .30)
        if 0 < a < 1: x = math.cos(a * math.pi); f.stack(m + V(x * .05, -.07, -.015 - .05 * math.sin(a * math.pi)), m + V(x * .05, .075, -.035 - .05 * math.sin(a * math.pi)), [(0, .05 * abs(x) + .006, .004), (1, .05 * abs(x) + .006, .004)], "page", .05, 1, 0, None, .02)
    return go
def shut(f, ends, face): h = ends[1][0]; f.stack(h + V(0, -.10, .02), h + V(0, .10, .02), [(0, .016, .068), (1, .016, .068)], "cover", .12, 3)
def lens(f, ends, face): h = ends[1][0]; f.limb(h, h + V(-.05, -.01, .05), .008, .008, "wood", push=.04); f.limb(h + V(-.085, -.015, .085), h + V(-.085, -.010, .088), .042, .042, "brass", push=.04); f.limb(h + V(-.085, -.005, .088), h + V(-.085, .0, .092), .034, .034, "clear", push=.05)


def flip(t, at): u = (t - at) / .07; return u if 0 < u < 1 else 0
def keepshop(t):
    """계산대 안쪽 의자에 앉아 책을 읽는다. 책장을 넘기고, 안경을 고쳐 쓰고, 고개를 들어 손님을 본다"""
    g = keys(t, (0, 0), (.44, 0), (.52, 1), (.58, 1), (.66, 0)); w = keys(t, (0, 0), (.70, 0), (.76, 1), (.90, 1), (.96, 0)); a = flip(t, .22) or flip(t, .38)
    return dict(sit=1, hip=(0, .54, -.04), lean=.10, nod=.40 - .10 * g - .36 * w, look=.30 * w, feet=((-.12, .075, .30), (.12, .075, .26)), hands=((-.075, .97, .25), (.075 - .02 * g + .05 * math.sin(a * math.pi), .97 + .52 * g + .04 * math.sin(a * math.pi), .25 - .10 * g)), hold=[leafbook(a)] if g < .1 else [], blink=.30 < t < .33 or .78 < t < .81, pole=(.9, -.7, -.1))
def perch(t):
    """발판에 걸터앉아 무릎에 책을 놓고 읽는다"""
    a = flip(t, .30) or flip(t, .72); n = keys(t, (0, 0), (.46, 0), (.54, 1), (.62, 1), (.70, 0)); return dict(sit=1, hip=(0, .40, -.05), lean=.32, nod=.40 + .06 * n, look=.06 * S_(t), feet=((-.10, .075, .26), (.13, .075, .20)), hands=((-.075, .64, .28), (.075 + .05 * math.sin(a * math.pi), .64 + .04 * math.sin(a * math.pi), .28)), hold=[leafbook(a)], blink=.12 < t < .15 or .58 < t < .61, pole=(.9, -.4, -.3))
def reach(t):
    """발판에 올라 높은 칸의 책을 더듬어 고르고, 한 권을 반쯤 뽑았다가 도로 넣는다"""
    x = keys(t, (0, -.16), (.18, -.05), (.34, .06), (.46, .10), (.80, .10), (.94, -.16)); p = keys(t, (0, 0), (.48, 0), (.58, 1), (.70, 1), (.80, 0)); return dict(hip=(.03 * x, .925, 0), lean=-.02, nod=-.24, look=x * .9, tilt=.10 * p, hands=((-.17, 1.12, .24), (.08 + x, 1.66 - .02 * p, .34 - .10 * p)), feet=((-.07, .085, .02), (.08, .085, .02)), hold=[shut] if .50 < t < .79 else [], blink=.24 < t < .27, pole=(.8, -.6, -.2))
def browse_(t):
    """책장에 기대다시피 서서 한 권을 읽는다"""
    a = flip(t, .26) or flip(t, .60); s = keys(t, (0, 0), (.76, 0), (.84, 1), (.94, 0)); return dict(hip=(.03 + .02 * S_(t), .90, -.02), side=.04, lean=.07, nod=.40 - .10 * s, look=.08 * S_(t), feet=((-.06, .075, .10), (.12, .075, -.04)), hands=((-.075, 1.12, .24), (.075 + .05 * math.sin(a * math.pi), 1.12 + .04 * math.sin(a * math.pi), .24)), hold=[leafbook(a)], blink=.44 < t < .47 or .88 < t < .91, pole=(.9, -.6, -.2))
def pore(t):
    """돋보기로 큰 책을 한 줄씩 짚어 내려가고, 가끔 등을 펴 눈을 비빈다"""
    y = (t * 4) % 1; w = keys(t, (0, 0), (.66, 0), (.76, 1), (.86, 1), (.95, 0)); return dict(sit=1, hip=(0, .52, -.04), lean=.40 - .30 * w, nod=.42 - .30 * w, look=.10 * math.sin(y * math.tau) * (1 - w), feet=((-.13, .075, .28), (.12, .075, .26)), hands=((-.17, .84, .30), (-.02 + .14 * y * (1 - w) + .03 * w, .90 + .46 * w, .30 - .14 * w)), hold=[lens] if w < .3 else [], blink=.72 < t < .90, pole=(.9, -.4, -.3))


def pocket(f, ends, face):
    """한 손에 쥔 문고본"""
    h = ends[1][0]; m = h + V(-.02, .055, .02)
    for q in (-1, 1): f.stack(m + V(q * .036, -.06, .010), m + V(q * .036, .062, -.012), [(0, .037, .008), (1, .037, .008)], "page", .1, 5, -q * .34); f.stack(m + V(q * .038, -.064, .020), m + V(q * .038, .066, -.002), [(0, .039, .005), (1, .039, .005)], "cover", .1, 2, -q * .34)
def bundle(f, ends, face):
    """끈으로 묶는 책 묶음. 무릎 앞에 놓였다"""
    b = V(0, .40, .34)
    for i in range(6): f.stack(b + V(0, i * .035, 0), b + V(0, i * .035 + .032, 0), [(0, .10 + .008 * (i % 2), .075), (1, .10 + .008 * (i % 2), .075)], "cover" if i % 2 else "page", .1, i)
    f.limb(b + V(0, .0, .078), b + V(0, .215, .078), .006, .006, "brass", push=.03); f.limb(b + V(-.105, .11, .078), b + V(.105, .11, .078), .006, .006, "brass", push=.03)
    for e in ends: f.limb(b + V(0, .215, .0), e[0], .005, .005, "brass", push=.02)
def tachi(t):
    """서서 읽기. 한 손으로 문고본을 쥐고 다른 손으로는 가방끈을 잡았다. 무게를 옮기고 가끔 가게 주인 쪽을 살핀다"""
    g = keys(t, (0, 0), (.62, 0), (.68, 1), (.78, 1), (.84, 0)); s = keys(t, (0, -1), (.30, -1), (.40, 1), (.88, 1), (.98, -1)); return dict(hip=(.022 * s, .915, 0), side=.03 * s, lean=.02, nod=.42 - .34 * g, look=-.05 - .75 * g, feet=((-.09, .075, .03), (.12, .075, -.02)), hands=((-.13, 1.22, .13), (.05, 1.13 - .05 * g, .27)), hold=[pocket], blink=.20 < t < .23 or .72 < t < .75, pole=(.8, -.7, -.2))
def seated(t):
    """걸상에 앉아 다리를 꼬고 읽는다. 책장을 넘기고, 읽던 데를 덮지 않은 채 창밖을 본다"""
    a = flip(t, .20) or flip(t, .46); w = keys(t, (0, 0), (.58, 0), (.66, 1), (.84, 1), (.92, 0)); return dict(sit=1, hip=(0, .50, -.04), lean=.10 - .06 * w, nod=.42 - .36 * w, look=-.70 * w, feet=((-.08, .075, .30), (.03, .24, .42 + .012 * S_(t, 3))), hands=((-.075, .80 - .05 * w, .28), (.075 + .05 * math.sin(a * math.pi), .80 - .05 * w + .04 * math.sin(a * math.pi), .28)), hold=[leafbook(a)], blink=.32 < t < .35 or .74 < t < .77, pole=(.9, -.5, -.3))
def doze(t):
    """책을 무릎에 편 채 존다. 고개가 천천히 떨어졌다가 흠칫 들린다"""
    n = keys(t, (0, .1), (.62, 1), (.66, 1), (.70, 0), (.82, 0), (1, .1)); o = .70 < t < .84; return dict(sit=1, hip=(0, .50, -.06), lean=-.10 + .07 * n, nod=.10 + .46 * n, tilt=.12 * n, feet=((-.12, .075, .34), (.12, .075, .30)), hands=((-.09, .64, .22), (.09, .64, .22)), hold=[leafbook(0)], blink=not o or .76 < t < .78, pole=(.9, -.5, -.2))
def low_(t):
    """쪼그려 앉아 맨 아래 칸을 훑는다. 한 권을 뽑아 보고 도로 꽂는다"""
    x = keys(t, (0, -.14), (.26, .10), (.80, .10), (1, -.14)); p = keys(t, (0, 0), (.30, 0), (.40, 1), (.70, 1), (.80, 0)); return dict(sit=1, hip=(0, .25, -.10), feet=((-.11, .06, .10), (.11, .06, .08)), lean=.34 - .06 * p, nod=.30 + .18 * p, look=x * .8 * (1 - p), hands=((-.15, .40, .20), (.10 + x * (1 - p) - .05 * p, .46 + .10 * p, .42 - .16 * p)), hold=[shut] if .34 < t < .78 else [], blink=.52 < t < .55, pole=(.8, -.3, -.2))
def floorkid(t):
    """바닥에 주저앉아 그림책을 본다. 손가락으로 짚고 몸을 흔든다"""
    a = flip(t, .34) or flip(t, .76); q = keys(t, (0, 0), (.44, 0), (.50, 1), (.66, 1), (.72, 0)); s = S_(t, 2); return dict(sit=1, hip=(.01 * s, .13, -.06), feet=((-.17, .06, .34), (.17, .06, .34)), lean=.30 + .03 * s, side=.03 * s, nod=.44, look=.12 * math.sin(q * 5), hands=((-.10, .38, .28), (.10 - .10 * q + .05 * math.sin(a * math.pi), .38 + .05 * math.sin(a * math.pi) + .02 * q, .28 + .02 * q)), hold=[leafbook(a, 1.35)], blink=.14 < t < .17 or .56 < t < .59, pole=(.9, -.3, -.3))
def rummage(t):
    """균일가 수레를 굽어보며 책등을 손끝으로 넘긴다. 한 권을 들어 눈앞에 대 보고 내려놓는다"""
    x = keys(t, (0, -.16), (.40, .12), (.82, .12), (1, -.16)); u = keys(t, (0, 0), (.42, 0), (.52, 1), (.72, 1), (.82, 0)); return dict(hip=(.02, .90, -.05), lean=.36 - .20 * u, nod=.40 - .06 * u, look=x * .6 * (1 - u), feet=((-.09, .075, .02), (.13, .075, -.05)), hands=((-.18, .84 + .16 * u, .26), (.06 + x * (1 - u), .82 + .34 * u + .012 * S_(t, 9) * (1 - u), .42 - .14 * u)), hold=[shut] if .46 < t < .80 else [], blink=.60 < t < .63, pole=(.8, -.6, -.2))
def tieup(t):
    """걸상에 앉아 책 묶음에 끈을 두르고, 잡아당겨 조이고, 매듭을 짓는다"""
    r = keys(t, (0, 0), (.36, 1), (1, 1)); p = keys(t, (.36, 0), (.46, 1), (.60, 1), (.70, 0)); q = 1 if t > .70 else 0; a = r * math.tau * 2; return dict(sit=1, hip=(0, .42, -.05), feet=((-.20, .06, .26), (.20, .06, .26)), lean=.34 - .16 * p, nod=.44 - .08 * p, hands=((-.09 - .09 * p + .02 * q * S_(t, 10), .70 + .16 * p, .30), (.09 + .09 * p + .05 * math.sin(a) * (1 - r) - .02 * q * S_(t, 10), .70 + .16 * p + .05 * math.cos(a) * (1 - r), .30)), hold=[bundle], blink=.50 < t < .53 or .86 < t < .89, pole=(.9, -.3, -.3))


GEAR = dict(page="e4dabd", cover="6a3228", wood="6a4a30", brass="c8963c", clear="c8d8d0")
CAST = {
    "bookman": dict(colors=C("d2a080", "8e8780", "d8cfbc", "3c3a40", "2e2622", over="5a4a3a", trim="4a3a2c", **GEAR), top="shirt", low="pants", over="jacket", hair="mess", old=1, glasses="2a2422", beard=1, seed=101),
    "lingerer": dict(colors=C("e2b090", "2a2224", "c8b898", "3a4258", "5a3a2e", over="4a5a50", sock="d8d0c0", **{**GEAR, "cover": "3a5064"}), top="knit", low="pants", hair="bob", fem=True, tall=.93, seed=102),
    "climber": dict(colors=C("dba888", "4a3228", "d0c4ac", "5a4636", "3a2a24", over="8a4a34", **{**GEAR, "cover": "46603e"}), top="shirt", low="skirt", over="jacket", hair="bun", fem=True, tall=.95, seed=103),
    "leaner": dict(colors=C("cd9874", "2e2624", "6a5a4c", "34363e", "2a2422", over="7a6244", scarf="4a5a6a", **{**GEAR, "cover": "a8843c"}), top="knit", low="pants", over="coat", hair="side", scarf=1, seed=104),
    "scholar": dict(colors=C("c8947a", "ccc6be", "8a7e6a", "4a443e", "2e2824", over="4a3a34", **GEAR), top="knit", low="pants", over="jacket", hair="short", old=1, tall=.92, glasses="6a5030", seed=105),
    "bk_student": dict(colors=C("deb08c", "1e1c20", "2a2c34", "2a2c34", "1e1a1a", over="2a2c34", trim="b89040", **{**GEAR, "cover": "c8b890"}), top="shirt", low="pants", over="jacket", hair="short", tall=.97, seed=106),
    "bk_reader": dict(colors=C("e0b294", "3a2a22", "7a4038", "4a4440", "3a2820", over="b8a488", **{**GEAR, "cover": "3e5a50"}), top="knit", low="pants", hair="long", fem=True, tall=.95, seed=107),
    "bk_dozer": dict(colors=C("cc9c80", "b8b2a8", "6a6e60", "4e4438", "2e2622", over="6e6a58", **{**GEAR, "cover": "7a5a30"}), top="knit", low="pants", over="jacket", hair="short", old=1, glasses="4a3a2a", tall=.95, seed=108),
    "bk_croucher": dict(colors=C("d6a684", "2c2422", "a89878", "3a4250", "3a2a22", over="5a6a5e", **{**GEAR, "cover": "8a3c30"}), top="shirt", low="pants", over="jacket", hair="side", seed=109),
    "bk_kid": dict(colors=C("e6b896", "2a2020", "b86a3c", "3e4a5e", "8a4a34", over="b86a3c", **{**GEAR, "cover": "c89a3c"}), top="knit", low="pants", hair="bob", tall=.70, seed=110),
    "bk_hunter": dict(colors=C("cc9674", "6e665e", "7a6e5a", "4a4a46", "2e2622", over="6e5c44", **{**GEAR, "cover": "3a4a6a"}), top="shirt", low="pants", over="coat", hair="side", old=1, seed=111),
    "bk_clerk": dict(colors=C("dcac8a", "2a2322", "c8bca4", "4e4438", "3a2c24", over="3e5058", trim="d8cfbc", **{**GEAR, "brass": "d8c8a0"}), top="shirt", low="pants", over="apron", hair="mess", seed=112),
    "bk_lady": dict(colors=C("deb092", "9a948c", "8a7488", "5a4a54", "3a2c2e", over="8a7488", **{**GEAR, "cover": "a87c4c"}), top="knit", low="pants", hair="bun", fem=True, old=1, tall=.90, seed=113),
}
CLIPS = {"bookman_read": ("bookman", keepshop, 64, 7, 16), "lingerer_perch": ("lingerer", perch, 48, 6, 16), "climber_reach": ("climber", reach, 56, 8, 16), "leaner_browse": ("leaner", browse_, 48, 6, 16), "scholar_pore": ("scholar", pore, 56, 7, 16),
         "bk_student_tachi": ("bk_student", tachi, 56, 6, 16), "bk_reader_seat": ("bk_reader", seated, 56, 6, 16), "bk_dozer_nap": ("bk_dozer", doze, 64, 6, 16), "bk_croucher_low": ("bk_croucher", low_, 56, 7, 16), "bk_kid_floor": ("bk_kid", floorkid, 48, 6, 16), "bk_hunter_cart": ("bk_hunter", rummage, 64, 7, 16), "bk_clerk_tie": ("bk_clerk", tieup, 64, 8, 16), "bk_lady_seat": ("bk_lady", seated, 56, 5, 16), "leaner_seat": ("leaner", seated, 56, 6, 16)}


def draw(): spines(); shell(); outside(); goods()
