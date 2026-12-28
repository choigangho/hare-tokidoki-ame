"""꼬치구이집 鳥ごよみ 의 그림. 그을린 삼나무 이층집이고, 길가 유리 안에서 숯불에 꼬치를 굽는다.
볼거리는 연기가 가는 길이다: 석쇠 위 기름때 앉은 함석 후드, 나선 이음의 덕트, 벽 밖의 송풍기 상자, 상점가 지붕을 뚫는 굴뚝.
꾸밈은 동네 꼬치구이집의 정석(새끼줄 발, 붉은 초롱 하나, 품목 쪽지, 소스 항아리, 맥주 상자, 이층 다다미방)이다. 후드와 덕트의 모양은 Skewer.gd 가 세운다."""
import math

import numpy as np
from brush import CLEAR, STEP, Canvas, HUSH
from own.clock import keep, shape
from people import C, S_, V, keys
from ramen import T, plank
from uta import rub

for names, how in (("cedar", (.35, .95, .85)), ("wood", (.4, 1.0, .95)), ("beam", (.4, .9, .9)), ("soot", (.5, .95, .85)), ("ceil", (.45, .9, .9)), ("floor", (.55, .85, .8)), ("wall", (.6, 1.0, .85)), ("tatami", (.5, .95, 1.2)), ("tile", (.4, 1., .8)), ("counter", (.3, 1.05, .95)), ("tin", (.25, 1.05, .8)), ("duct", (.25, 1.1, .75)), ("greasy", (.2, 1., .9))):
    HUSH["yt_" + names] = how
for n in range(10): HUSH[f"yt_menu{n}"] = (.1, .82, .95)       # 등 바로 곁에 걸려 하얗게 날아가지 않게


def grease(c, x, y, w, h, n, long=9):
    """기름이 흘러 굳은 줄. 끝에 방울이 맺혔다"""
    d = c.d
    for _ in range(n):
        a, b, l = d.uniform(x, x + w - 1), d.uniform(y, y + h * .7), d.uniform(2, long); k = d.choice(["o1", "w2", "o1", "o2"])
        for q in np.arange(0, l, T):
            if b + q < y + h: c.rect(a + (T if d.random() < .12 else 0), b + q, T if q < l - 1 else T * 2, T, k if d.random() < .85 else "o3")


def shell():
    c = Canvas(96, 96, "w2", 1801); plank(c, 0, 0, 96, 96, "w", 2, 9)                      # 그을린 삼나무 널
    for x in range(0, 96, 9): c.rect(x, 0, T * 2, 96, "k0"); c.rect(x + T * 2, 0, T, 96, "w4")
    [c.shift(c.d.uniform(0, 94), c.d.uniform(0, 80), T, c.d.uniform(5, 22), c.d.choice([1, -1, -1])) for _ in range(160)]; c.drips(0, 0, 96, 14, 40); c.save("yt_cedar")
    c = Canvas(96, 48, "w3", 1802); plank(c, 0, 0, 96, 48, "w", 3, 12, False); c.save("yt_wood"); c = Canvas(96, 48, "w1", 1803); plank(c, 0, 0, 96, 48, "w", 1, 12, False); c.save("yt_beam")
    c = Canvas(96, 96, "w5", 1804)                                                        # 연기에 그을린 회벽: 위로 갈수록 갈색
    for _ in range(14): c.fade(c.d.uniform(-10, 80), c.d.uniform(0, 80), c.d.uniform(20, 44), c.d.uniform(16, 40), c.d.choice([-1, -1, 1]), .5, .1)
    c.fade(0, 0, 96, 60, -2, 1, 0); [c.px(c.d.uniform(0, 95), c.d.uniform(0, 95), c.d.choice(["w4", "o3", "w6"])) for _ in range(500)]; c.drips(0, 0, 96, 30, 60); c.save("yt_soot")
    c = Canvas(96, 96, "w6", 1805); [c.fade(c.d.uniform(-10, 80), c.d.uniform(0, 80), c.d.uniform(20, 44), c.d.uniform(16, 40), c.d.choice([-1, 1]), .4, .1) for _ in range(12)]; [c.px(c.d.uniform(0, 95), c.d.uniform(0, 95), c.d.choice(["w5", "o4", "s5"])) for _ in range(900)]; c.save("yt_wall")
    c = Canvas(64, 64, "w2", 1806); plank(c, 0, 0, 64, 64, "w", 2, 16)
    for y in range(0, 64, 16): c.rect(0, y, 64, 1.6, "w1"); c.rect(0, y, 64, T, "w4"); c.rect(0, y + 1.6, 64, T, "k0")
    c.save("yt_ceil")
    c = Canvas(96, 96, "s3", 1807); [c.fade(c.d.uniform(-10, 80), c.d.uniform(0, 80), c.d.uniform(14, 44), c.d.uniform(10, 40), c.d.choice([1, -1, -1]), .5, .1) for _ in range(20)]      # 기름과 물에 젖은 시멘트 바닥
    [c.px(c.d.uniform(0, 95), c.d.uniform(0, 95), c.d.choice(["s2", "s4", "k3"])) for _ in range(900)]; [c.rect(q, 0, T * 2, 96, "s2") or c.rect(0, q, 96, T * 2, "s2") for q in (0, 48)]; c.save("yt_floor")
    c = Canvas(64, 32, "g4", 1808); c.rect(0, 0, 64, 32, "w6"); [c.shift(c.d.uniform(-4, 60), y, c.d.uniform(4, 18), T, c.d.choice([-1, -1, 0])) for y in np.arange(0, 32, T) for _ in range(3)]; [c.rect(c.d.uniform(0, 60), y, c.d.uniform(3, 10), T, c.d.choice(["g4", "o5"])) for y in np.arange(0, 32, T)]
    for y in (0, 30.4): c.rect(0, y, 64, 1.6, "k2"); [c.rect(x, y + .5, T * 2, T * 2, "g2") for x in range(1, 64, 3)]
    c.save("yt_tatami")
    c = Canvas(48, 32, "k2", 1809)                                                        # 기와: 둥근 줄과 겹친 턱
    for x in range(0, 48, 8):
        for y in range(0, 32, 8): c.rect(x, y, 8, 8, f"s{c.d.choice([2, 2, 1])}"); c.rect(x + 5, y, 3, 8, "s3"); c.rect(x + 5, y, T, 8, "k1"); c.rect(x + 6, y, T, 8, "s5"); c.rect(x, y + 7, 8, 1, "k0"); c.rect(x, y + 6.6, 8, T, "s4"); c.fade(x, y, 8, 3, -1, .8, 0)
    [c.px(c.d.uniform(0, 47), c.d.uniform(0, 31), c.d.choice(["g2", "g3"])) for _ in range(60)]; c.save("yt_tile")
    c = Canvas(96, 16, "w4", 1810); plank(c, 0, 0, 96, 16, "w", 4, 16, False); [c.shift(c.d.uniform(0, 84), c.d.uniform(0, 15), c.d.uniform(4, 14), T, c.d.choice([1, -1])) for _ in range(40)]; [c.ring(c.d.uniform(4, 90), c.d.uniform(4, 12), 1.5, "w3", None, None, T) for _ in range(9)]; c.save("yt_counter")
    c = Canvas(24, 9, "w3", 1811); plank(c, 0, 0, 24, 9, "w", 3, 9, False); c.rect(0, 0, 24, .8, "w5"); rub(c, 12, 4, 8, 3, 140, 1); c.save("yt_tread")
    c = Canvas(28, 48, "s6", 1812); c.light(0, 0, 28, 48, 46)                             # 장지
    for x in (1.2, 9, 17.4, 25.8): c.rect(x, 0, .8, 40, "w3", 0)
    for y in np.arange(0, 40, 6.4): c.rect(0, y, 28, .7, "w3", 0)
    c.rect(0, 0, 1.4, 48, "w3", 0); c.rect(26.6, 0, 1.4, 48, "w3", 0); c.rect(0, 0, 28, 1.4, "w3", 0); c.rect(0, 39, 28, 9, "w3", 0); c.rect(0, 39, 28, T, "w5", 0); c.save("yt_shoji")
    c = Canvas(34, 76, "w2", 1813); plank(c, 0, 0, 34, 76, "w", 2, 6); c.edge(0, 0, 34, 76, "w4", "k0", T * 2)      # 살을 지른 미닫이
    c.rect(3, 3, 28, 46, None); [c.rect(x, 3, .9, 46, "w2") or c.rect(x, 3, T, 46, "w4") for x in np.arange(6.4, 30, 4.4)]; [c.rect(3, y, 28, .8, "w2") for y in (14, 38)]; c.rect(1, 36, 1.2, 8, "k0"); rub(c, 2.6, 44, 3, 8, 80, 1); c.save("yt_door")


def metal():
    c = Canvas(64, 48, "s4", 1820)                                                        # 후드의 함석: 이어 붙인 판, 대갈못, 갈색 기름때
    for x in (0, 32): c.shift(x + 3, 0, 5, 48, 1); c.shift(x + 9, 0, 1, 48, 1); c.shift(x + 26, 0, 6, 48, -1); c.rect(x, 0, T * 2, 48, "s2"); c.rect(x + T * 2, 0, T, 48, "s6"); [c.rect(x + 1.4, y, .8, .8, "s5") or c.rect(x + 1.4, y + .5, .8, T, "k2") for y in range(2, 48, 5)]
    [c.shift(c.d.uniform(0, 60), c.d.uniform(0, 47), c.d.uniform(2, 9), T, c.d.choice([1, -1])) for _ in range(36)]; c.fade(0, 30, 64, 18, -1, 0, .7)
    [c.rect(c.d.uniform(0, 63), 47 - abs(c.d.gauss(0, 12)), T, T, c.d.choice(["o1", "w2", "o2", "w1"])) for _ in range(380)]; grease(c, 0, 22, 64, 26, 34, 14); c.save("yt_tin", .45)
    c = Canvas(64, 24, "w1", 1821)                                                        # 후드 안쪽: 검게 눌어붙은 기름과 비스듬한 거름판
    for x in np.arange(0, 64, 3.2): c.rect(x, 0, 1.6, 24, "s3"); c.rect(x, 0, T, 24, "s5"); c.rect(x + 1.6, 0, 1.6, 24, "k0"); c.fade(x, 10, 1.6, 14, -1, 0, .9)
    for x in (0, 21.4, 42.8): c.edge(x, 0, 21.2, 24, "s5", "k0", T * 2); c.rect(x + 8.6, 18, 4, .8, "s5"); c.rect(x + 8.6, 18.8, 4, T, "k0")
    grease(c, 0, 0, 64, 24, 60, 8); c.save("yt_filter", .7)
    c = Canvas(32, 24, "s4", 1822)                                                        # 나선 이음 덕트. 가로가 둘레, 세로가 길이
    c.fade(0, 0, 32, 24, 0)
    for k in range(-3, 6): c.line(0, k * 6 + 6, 32, k * 6, "s6", None, T); c.line(0, k * 6 + 6.5, 32, k * 6 + .5, "k3", None, T)
    [c.shift(c.d.uniform(0, 30), c.d.uniform(0, 23), c.d.uniform(1, 5), T, c.d.choice([1, -1])) for _ in range(50)]; [c.rect(c.d.uniform(0, 31), c.d.uniform(0, 23), T, T, c.d.choice(["o1", "w3", "o2"])) for _ in range(130)]; c.save("yt_duct", .7)
    c = Canvas(32, 4, "s5", 1823); c.rect(0, 0, 32, T, "s6"); c.rect(0, 3.4, 32, .6, "k2"); [c.rect(x, 1.4, .8, .8, "k2") for x in range(1, 32, 4)]; grease(c, 0, 1, 32, 3, 14, 3); c.save("yt_band", .5)      # 이음 띠
    c = Canvas(24, 6, "s6", 1824); [c.shift(c.d.uniform(0, 20), c.d.uniform(0, 5), c.d.uniform(1, 5), T, -1) for _ in range(20)]; c.save("yt_tape", .4)      # 덧댄 은박 테이프
    c = Canvas(28, 26, "s3", 1825); c.edge(0, 0, 28, 26, "s5", "k1", T * 2)               # 송풍기 상자
    c.ring(14, 13, 10, "k1", "s2"); c.ring(14, 13, 8.8, "s4", None, None, T); [c.rect(14 + math.cos(a) * 10.8 - .5, 13 + math.sin(a) * 10.8 - .5, 1, 1, "s5") for a in np.arange(0, math.tau, math.pi / 3)]; c.ring(14, 13, 3, "s4", "s3"); c.rect(18, 22.4, 8, 2.4, "o4"); c.text("清掃済", 22, 23.6, 1.8, "k1"); grease(c, 0, 8, 28, 18, 26, 9); c.save("yt_blower", .6)
    c = Canvas(16, 16, "s4", 1826); [c.shift(c.d.uniform(0, 12), c.d.uniform(0, 15), c.d.uniform(2, 6), T, c.d.choice([1, -1])) for _ in range(20)]; c.save("yt_steel", .5); c = Canvas(16, 16, "k1", 1827); c.specks(0, 0, 16, 16, 24, 1); c.save("yt_iron", .5)
    c = Canvas(18, 18, None, 1828)                                                        # 석쇠 너머로 보이는 날개
    for i in range(6): a = i * math.tau / 6; m = shape(c, [(9, 9), (9 + 8.4 * math.cos(a), 9 + 8.4 * math.sin(a)), (9 + 8.4 * math.cos(a + .55), 9 + 8.4 * math.sin(a + .55))]); c.a[m] = STEP["s3" if i % 2 else "s4"]
    c.ring(9, 9, 2, "k1", "s5"); c.save("yt_fan", .4)
    c = Canvas(48, 16, "k0", 1829)                                                        # 숯불. 재 밑으로 붉게 숨 쉰다
    for _ in range(130):
        x, y, w = c.d.uniform(0, 46), c.d.uniform(0, 15), c.d.uniform(1, 3.4); k = c.d.choice(["r3", "r4", "o4", "o5", "k2", "s4", "r2", "k1"]); c.rect(x, y, w, c.d.uniform(.7, 1.6), k, {"r": 90, "o": 190}.get(k[0], 0)); c.rect(x, y, w, T, "s4" if k[0] in "ks" else "o5", 0 if k[0] in "ks" else 200)
    c.save("yt_coal", .3)


def goods():
    c = Canvas(12, 6, "o2", 1840); [c.px(c.d.uniform(0, 12), c.d.uniform(0, 6), c.d.choice(["w1", "o4", "k0", "r2", "o5"])) for _ in range(26)]; c.rect(0, 0, 12, T, "o5"); c.save("yt_meat", .3)      # 소스를 바른 살
    c = Canvas(12, 6, "o4", 1841); [c.px(c.d.uniform(0, 12), c.d.uniform(0, 6), c.d.choice(["w2", "o5", "s6", "w3"])) for _ in range(20)]; c.save("yt_salt", .3); c = Canvas(12, 6, "g4", 1842); [c.rect(x, 0, T, 6, "g5") for x in np.arange(0, 12, 1.4)]; [c.px(c.d.uniform(0, 12), c.d.uniform(0, 6), "k1") for _ in range(8)]; c.save("yt_leek", .3); c = Canvas(12, 4, "o5", 1843); c.save("yt_stick", .3)
    for n, (a, b) in enumerate((("もも", "塩・たれ"), ("ねぎま", "二百円"), ("つくね", "自家製"), ("かわ", "ぱりぱり"), ("砂ずり", "塩"), ("手羽先", "二本"), ("レバー", "たれ"), ("生ビール", "中"), ("冷奴", "生姜"), ("茶漬け", "〆に"))):
        c = Canvas(7, 24, "w6", 1850 + n); c.fade(0, 0, 7, 24, -1, .5, .1); s = min(5, 16 / len(a)); [c.text(q, 3.5, 3 + i * s, s * .98, ("k1", "r2")[n == 7], None, "min") for i, q in enumerate(a)]; c.text(b[:2], 3.5, 20.6, 2.6, "k2", None, "min"); c.rect(2.8, .2, 1.2, .7, "r2"); keep(c, [(0, 0), (7, 0), (7, 23.4), (6, 24), (0, 23.6)]); c.save(f"yt_menu{n}")
    c = Canvas(19, 27, None, 1861); p = [(4, 0), (15, 0), (18, 5), (19, 13), (18, 21), (15, 26), (4, 26), (1, 21), (0, 13), (1, 5)]; m = shape(c, p); c.a[m] = STEP["r3"]; c.g[m] = 120      # 붉은 초롱
    for y in range(81):
        if y % 5 == 0: row = c.a[y]; mm = m[y]; row[mm] = STEP["r2"]
    c.fade(12, 0, 7, 27, -1, 0, .9, across=True); c.rect(4, 0, 11, 1.4, "k1", 0); c.rect(4, 25, 11, 1.4, "k1", 0); [c.text(q, 9.5, 6.4 + i * 6.8, 6.2, "k0", 0, "min", bold=1) for i, q in enumerate("鳥暦酒")]; keep(c, p); c.save("yt_lantern", .3)
    c = Canvas(66, 15, "w2", 1862); plank(c, 0, 0, 66, 15, "w", 1, 15, False); c.edge(0, 0, 66, 15, "w4", "k0", T * 2); [c.text(q, 9 + i * 12, 7.4, 10.4, "s6", None, "min", bold=1) for i, q in enumerate("鳥ごよみ")]; c.text("炭火", 58, 7.4, 5, "o4", None, "min"); c.save("yt_name")
    for n, (k, w) in enumerate((("g2", "麦"), ("w2", "米"), ("b2", "芋"), ("k1", "泡"))): c = Canvas(5, 16, None, 1863 + n); c.turned(2.5, 0, [(0, .7), (4, .8), (6, 2.1), (15, 2.2), (15.8, 2)], k[0], 2.4); c.rect(.6, 8, 3.8, 5, "s6"); c.text(w, 2.5, 10.5, 3.2, "k1", None, "min"); c.save(f"yt_bottle{n}", .3)
    c = Canvas(14, 10, "o3", 1867); c.edge(0, 0, 14, 10, "o5", "o1", T * 2); c.rect(4, 2, 6, 1.6, "k0"); c.text("ビール", 7, 6.6, 3, "k0", None); [c.rect(x, 0, T * 2, 10, "o1") for x in (2.4, 11)]; c.save("yt_crate")
    c = Canvas(16, 12, "k1", 1868); c.fade(0, 0, 8, 12, 1, 1, 0, across=True); c.rect(0, 0, 16, 1.4, "w3"); grease(c, 0, 1, 16, 11, 12, 7); c.text("たれ", 8, 7, 3.6, "s5", None, "min"); c.save("yt_pot", .4)      # 소스 항아리
    c = Canvas(12, 12, "s6", 1869); c.ring(6, 6, 5.6, "b2", "s6"); c.ring(6, 6, 3.8, "b3", None, None, T); c.save("yt_plate", .3); c = Canvas(12, 10, "o5", 1870); c.light(0, 2.4, 12, 7.6, 40); c.rect(0, 0, 12, 2.6, "s6"); [c.rect(x, 2.4, T, 7.6, "o4") for x in range(1, 12, 2)]; c.save("yt_beer", .3)
    c = Canvas(12, 12, "w4", 1871); [c.line(x, 0, x + 3, 12, "w6", None, T) for x in np.arange(-3, 12, 1.)]; [c.line(x, 0, x + 3, 12, "w2", None, T) for x in np.arange(-3, 12, 3.)]; c.save("yt_rope", .4)
    c = Canvas(24, 24, "r2", 1872); [c.shift(0, y * T, 24, T, (0, 1, 0, -1)[y % 4]) for y in range(72)]; rub(c, 12, 11, 8, 7, 140, 1); c.edge(0, 0, 24, 24, "r3", "k0", T * 2); c.save("yt_pad"); c = Canvas(24, 24, "b2", 1873); [c.rect(x, y, 2, 2, "b4") for x in range(1, 24, 6) for y in range(1, 24, 6)]; c.edge(0, 0, 24, 24, "b3", "k0", T * 2); c.save("yt_pad1")
    c = Canvas(14, 9, None, 1874); c.turned(7, 0, [(0, .6), (1.2, .8), (1.4, 1.8), (2.8, 5.6), (4, 6.6), (4.6, 6.8)], "s", 4); c.ring(7, 6, 2., "o5", "o5", 235); c.save("yt_lamp", .3)
    c = Canvas(18, 11, "s6", 1875); c.light(0, 0, 18, 11, 120); [c.rect(x, 0, .7, 11, "w2", 0) for x in (0, 5.7, 11.5, 17.3)]; [c.rect(0, y, 18, .6, "w2", 0) for y in (0, 5.2, 10.4)]; c.save("yt_andon", .3)      # 이층의 네모난 등
    c = Canvas(26, 40, "s5", 1876); c.rect(0, 0, 26, 40, "s6"); c.rect(3, 5, 20, 26, "b2"); c.ring(17, 11, 3.4, "o5", "o5"); c.line(3, 24, 12, 16, "k1", None, 1); c.line(12, 16, 23, 25, "k1", None, 1); c.rect(3, 24, 20, 7, "k2"); [c.line(6 + i * 3.4, 12 + i % 3, 7.6 + i * 3.4, 11 + i % 3, "k0", None, T) for i in range(4)]; c.rect(0, 0, 26, 1.4, "w2"); c.rect(0, 38.6, 26, 1.4, "w2"); c.text("鳥暦", 13, 34.6, 4, "k1", None, "min"); c.save("yt_scroll")
    c = Canvas(16, 20, "s6", 1877); c.text("禁", 8, 4, 5, "r2"); c.text("靴はこちらで", 8, 10, 2.2, "k1"); c.text("お脱ぎ下さい", 8, 14, 2.2, "k1"); c.edge(0, 0, 16, 20, "s5", "w3", T); c.rect(5, 1, 6, 6, "s6"); c.text("お二階", 8, 4.6, 4, "r2", None, "min"); c.save("yt_shoes")


# ---- 사람
def spit(p, d, n=4):
    def go(f):
        f.limb(p, p + d * .20, .004, .004, "bamboo", push=.03)
        for i in range(n): q = p + d * (.055 + i * .036); f.limb(q, q + d * .016, .016, .016, "meat" if i % 2 == 0 else "leek", push=.035)
    return go
def fanning(turn, wag):
    def go(f, ends, face):
        a, b = ends[0][0], ends[1][0]; f.limb(a, a + V(.02, .05, .05), .006, .006, "bamboo", push=.03); m = a + V(.03, .09, .10); f.stack(m + V(-.0, -.07, .02 * wag), m + V(0, .08, .05 * wag), [(0, .03, .008), (.4, .10, .008), (.8, .09, .008), (1, .04, .008)], "fan", push=.04); spit(b + V(0, -.01, .02), V(-.25 * turn, -.12, .95))(f)
    return go
def grill(t):
    """왼손의 부채로 숯을 부치고, 오른손으로 꼬치를 집어 뒤집는다. 가끔 허리를 펴고 연기를 피해 고개를 돌린다"""
    f = keys(t, (0, 1), (.30, 1), (.36, 0), (.66, 0), (.72, 1), (1, 1)); w = S_(t, 20) * f; k = (t * 9) % 1; r = keys(k, (0, 0), (.3, 1), (.7, 1), (1, 0)) * (1 - f); up = keys(t, (0, 0), (.80, 0), (.86, 1), (.93, 1), (.98, 0))
    return dict(hip=(.02 * S_(t, 2), .915, -.02), lean=.20 - .16 * up, nod=.40 - .34 * up, look=.5 * up + .15 * S_(t, 3) * (1 - f), hands=((-.17, 1.13 + .04 * w, .30 + .03 * w), (.16 - .20 * (1 - f) * math.floor(t * 9) / 9 + .06 * (1 - f), 1.10 + .07 * r, .36 + .02 * r)), hold=[fanning(math.sin(k * 6.28) if f < .5 else .2, w)], blink=.82 < t < .92, pole=(.9, -.5, -.3))
def jug(p):
    def go(f): f.stack(p + V(0, -.05, 0), p + V(0, .05, 0), [(0, .034, .034), (1, .038, .038)], "beer", push=.02); f.stack(p + V(0, .05, 0), p + V(0, .068, 0), [(0, .040, .040), (1, .032, .032)], "foam", push=.02)
    return go
def beer(f, ends, face): jug(ends[1][0] + V(-.05, .0, .02))(f)
STOOL = dict(sit=1, hip=(0, .66, -.05), feet=((-.12, .30, .22), (.12, .30, .20)), pole=(.9, -.6, -.2))
def gulp(t):
    """맥주잔을 들어 길게 넘기고, 내려놓고 숨을 내쉰다"""
    u = keys(t, (0, 0), (.20, 0), (.32, 1), (.54, 1), (.64, 0)); a = keys(t, (0, 0), (.64, 0), (.70, 1), (.80, 1), (.88, 0)); return dict(STOOL, lean=.12 - .12 * u + .04 * a, nod=.16 - .40 * u + .22 * a, look=.3 * keys(t, (0, 0), (.02, 0), (.08, 1), (.16, 0)), hands=((-.16, 1.05, .30), (.12 - .06 * u, 1.10 + .16 * u, .32 - .12 * u)), hold=[beer], blink=.36 < t < .56 or .70 < t < .78, mouth=2 if .33 < t < .54 else 1 if .68 < t < .80 else 0)
def nibble(f, ends, face): spit(ends[1][0] + V(.01, .01, .02), V(-.90, .30, .10), 3)(f)
def bite(t):
    """꼬치를 옆으로 물고 한 점씩 빼 먹는다"""
    u = keys(t, (0, 0), (.10, 0), (.20, 1), (.32, 1), (.42, 0)); s = keys(t, (0, 0), (.24, 0), (.32, 1), (.40, 0)); return dict(STOOL, lean=.16, nod=.20 + .10 * (1 - u), look=.2 * S_(t), hands=((-.14, 1.06, .30), (.12 + .10 * s, 1.12 + .12 * u, .32 - .14 * u)), hold=[nibble], mouth=2 if .20 < t < .26 else 1 if .34 < t < .80 and int(t * 44) % 2 else 0, blink=.50 < t < .54)
SPREAD = dict(sit=1, hip=(0, .13, -.06), feet=((-.20, .07, .20), (.16, .08, .26)), pole=(1., -.3, .1))
def gaze(t):
    """책상다리로 앉아 창턱에 팔을 걸치고 거리를 내려다본다. 잔을 들어 한 모금"""
    u = keys(t, (0, 0), (.55, 0), (.66, 1), (.78, 1), (.88, 0)); return dict(SPREAD, lean=.08 - .06 * u, twist=.20, look=.55 * (1 - u), nod=.10 + .03 * S_(t) - .10 * u, hands=((-.24, .52, .16), (.14 - .06 * u, .44 + .26 * u, .28 - .08 * u)), hold=[beer], mouth=2 if .67 < t < .77 else 0, blink=.20 < t < .23 or .68 < t < .76)
def bottled(f, ends, face): h = ends[1][0]; d = V(-.80, -.20 if h[1] > .52 else .5, .1); d /= np.linalg.norm(d); f.limb(h - d * .08, h + d * .05, .032, .032, "bottle", push=.03); f.limb(h + d * .05, h + d * .14, .014, .012, "bottle", push=.03)
def treat(t):
    """무릎을 꿇고 앉아 병을 들어 상대의 잔을 채운다. 거두고 웃으며 말을 건다"""
    p = keys(t, (0, 0), (.16, 0), (.28, 1), (.46, 1), (.58, 0)); n = keys(t, (0, 0), (.60, 0), (.68, 1), (.90, 1), (.97, 0)); return dict(sit=1, hip=(0, .21, -.02), feet=((-.08, .15, -.20), (.08, .15, -.20)), lean=.08 + .10 * p, look=.10, nod=.10 + .16 * p + .03 * S_(t, 6) * n, hands=((-.06 - .04 * n, .44 + .08 * p, .26 + .06 * p), (.10 - .02 * p, .46 + .12 * p, .28 + .08 * p)), hold=[bottled], mouth=1 if n > .5 and int(t * 60) % 3 else 0, blink=.50 < t < .54, pole=(.8, -.7, -.2))


THING = dict(meat="8a4a22", leek="8a9a5a", bamboo="d8c08a", fan="c8b48a", beer="d0922c", foam="f0e8d8", bottle="4a3a24")
CAST = {
    "charman": dict(colors=C("c98a66", "2c2624", "3a4252", "2e3038", "2a2420", over="26303e", hat="e6dcc8", trim="c8b48a", **THING), top="tee", low="pants", over="apron", hat="towel", hair="buzz", sleeve="roll", beard=1, fat=1.10, belly=.03, seed=121),
    "gulper": dict(colors=C("d29a78", "3a302e", "d8d8d4", "3a4050", "2a2424", over="4c5a5c", **THING), top="shirt", low="pants", over="jacket", hair="side", fat=1.05, seed=122),
    "biter": dict(colors=C("dfae8c", "4a3228", "a86a4a", "4a4a52", "3a2e2a", scarf="d0c0a0", **THING), top="knit", low="pants", hair="bob", fem=True, tall=.94, scarf=1, seed=123),
    "gazer": dict(colors=C("cf9b78", "7a746e", "8c9080", "46444a", "2e2826", over="6a5a44", **THING), top="shirt", low="pants", over="jacket", hair="short", old=1, seed=124),
    "treater": dict(colors=C("e0b090", "33262a", "6a4a5a", "4a4450", "3a2c2a", over="c8a878", **THING), top="knit", low="pants", over="jacket", hair="long", fem=True, tall=.94, seed=125),
}
CLIPS = {"charman_grill": ("charman", grill, 80, 10, 16), "gulper_gulp": ("gulper", gulp, 56, 8, 16), "biter_bite": ("biter", bite, 48, 8, 16), "gazer_gaze": ("gazer", gaze, 56, 6, 16), "treater_treat": ("treater", treat, 56, 7, 16)}


def draw(): shell(); metal(); goods()
