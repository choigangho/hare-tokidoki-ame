"""원본 거리를 따른 아케이드 지붕의 그림. RoofTown.gd 가 입힌다. 이름은 모두 mo_ 로 시작한다."""
import numpy as np
from brush import Canvas, HUSH, STEP, mottle
from ramen import T

for names, how in (("mo_white", (.3, .8, 1.)), ("mo_glass", (.3, .7, 1.)), ("mo_ceil", (.35, .6, .95)), ("mo_side", (.3, .7, .95)), ("mo_green", (.4, .8, .95)), ("mo_leaf", (.4, .85, 1.)), ("mo_steel mo_grey", (.4, .8, .8)), ("mo_cream", (.4, .74, .9)), ("mo_ceil2 mo_ceil3", (.35, .6, .9)), ("mo_mint", (.3, .9, .85))):
    for n in names.split(): HUSH[n] = how


def sheets():
    c = Canvas(118, 44, "s5", 7402); H, W = c.a.shape; d = c.d      # 철망 든 흐린 유리. 네모 칸마다 때가 조금씩 다르다
    haze = mottle(H, W, .03, .04, 5)
    for i in range(6):
        for j in range(2):
            x, y = i * 19.67, j * 22; k, g = d.choice([("s6", 150), ("s6", 168), ("s6", 138), ("b5", 140), ("s5", 146)]); c.rect(x, y, 19.67, 22, k, g)
            for n in np.arange(0, 19.6, 1.6): c.rect(x + n, y, T, 22, "s4", g - 22)
            for n in np.arange(0, 22, 1.6): c.rect(x, y + n, 19.67, T, "s4", g - 22)
            c.fade(x, y + 15, 19.67, 7, -1, 0., .7)
            for _ in range(d.randint(2, 6)): c.rect(x + d.uniform(1, 17), y + 21 - abs(d.gauss(0, 2)), d.uniform(.6, 2.2), d.uniform(.4, 1.), d.choice(["w3", "o1", "s2", "t3"]), 12)
    c.save("mo_glass", .7)
    c = Canvas(118, 80, "s5", 7403); d = c.d      # 옅은 회갈색 골판 천장. 판 이음과 못, 이음에서 번진 옅은 물때
    for y in np.arange(0, 80, 2.4): c.rect(0, y, 118, .9, "s6"); c.rect(0, y + 1.7, 118, T, "s4")
    for x in (0, 29.5, 59, 88.5):
        c.rect(x, 0, .7, 80, "s2"); c.rect(x + .7, 0, T, 80, "s6"); [c.rect(x + 1.8, y, .6, .6, "s2") for y in np.arange(3, 80, 7.2)]
        for _ in range(3): c.shift(x + d.uniform(-3, 4), d.uniform(0, 26), d.uniform(.8, 3), d.uniform(10, 34), -1)
    c.fade(0, 0, 118, 6, -1, .6, 0.); [c.light(0, y, 118, 1, int(30 + 62 * np.exp(-((y - 39) / 11.) ** 2))) for y in range(80)]; c.save("mo_ceil", .5)
    c = Canvas(59, 46, "s5", 7404); d = c.d      # 처마 바깥의 뿌연 골판과 짙은 살
    c.g[:] = 70
    for x in np.arange(0, 59, 1.5): c.rect(x, 0, .6, 46, "s6", 84)
    for _ in range(12): c.shift(d.uniform(0, 57), 0, d.uniform(.8, 3), d.uniform(14, 44), -1)
    c.fade(0, 30, 59, 16, -1, 0., .9); c.save("mo_side", .5)


def metals():
    c = Canvas(6, 128, "s6", 7405); c.rect(0, 0, T, 128, "s6"); c.rect(4.6, 0, 1.4, 128, "s5"); c.specks(0, 0, 6, 128, 9, -1, 2); c.save("mo_white", .3)      # 흰 칠을 한 쇠
    for name, k, n in (("mo_green", "t2", 30), ("mo_leaf", "g4", 16)):      # 기둥의 짙은 풀색, 아치의 연두
        c = Canvas(8, 128, k, 7407 + n); hi, lo = f"{k[0]}{int(k[1]) + 1}", f"{k[0]}{int(k[1]) - 1}"; c.rect(1.2, 0, 1.3, 128, hi); c.rect(6, 0, 2, 128, lo); c.specks(0, 0, 8, 128, n, -1, 2)
        for _ in range(6): x, y = c.d.uniform(0, 7), c.d.uniform(0, 126); c.rect(x, y, .8, c.d.uniform(.6, 2.6), "r1"); c.rect(x, y, T, .6, hi)
        c.g[:] = 40 if name == "mo_leaf" else 0; c.save(name)
    c = Canvas(64, 12, "s3", 7440); c.rect(0, 0, 64, 1.4, "s5"); c.rect(0, 0, 64, T, "s6"); c.rect(0, 9.6, 64, 2.4, "g2"); c.rect(0, 9.6, 64, T, "g4"); c.drips(0, 1.4, 64, 22, 7); [c.rect(x, 4, .8, .8, "s1") for x in range(4, 64, 8)]; c.save("mo_beam", .5)      # 처마 도리
    c = Canvas(8, 32, "s3", 7441); c.rect(1, 0, 1.4, 32, "s4"); c.rect(6, 0, 2, 32, "s2"); c.rect(0, 0, 8, 1, "s5"); c.specks(0, 0, 8, 32, 14); c.fade(0, 22, 8, 10, -1, 0., 1.); c.save("mo_foot")
    c = Canvas(10, 14, "s4", 7442); c.edge(0, 0, 10, 14, "s6", "s1", .5); c.rect(4, 6, 2, 2.4, "s2"); c.drips(0, 12, 10, 4, 3); c.save("mo_box")


def lights():
    c = Canvas(76, 4, "s6", 7444); c.g[:] = 215; c.rect(0, 0, 2.6, 4, "o5", 150); c.rect(73.4, 0, 2.6, 4, "o5", 150); c.save("mo_tube", .2)


def signs():
    w, h = 268, 66; c = Canvas(w, h, None, 7461)      # 원본의 낮고 넓은 흰 골판 박공
    for x in range(w):
        t = abs(x - 134) / 134; top = 1 + 15 * t; c.rect(x, top, 1, h - top - (0 if 8 < x < w - 8 else (8 - min(x, w - 1 - x)) * 1.6), "s6" if x % 5 < 3 else "s5"); c.rect(x, top, 1, 1.8, "s3"); c.rect(x, top, 1, T, "s6")
        if x % 5 == 4: c.rect(x, top + 1.8, T, h, "s4")
    for x in range(9, w - 9): c.rect(x, h - 9, 1, 9, "g3"); c.rect(x, h - 9, 1, .7, "g4"); c.rect(x, h - 1.2, 1, 1.2, "g1")
    c.drips(6, 17, w - 12, 46, 26); c.text("汐見本通り", 134, 36, 32, "k2", None, "go", bold=3, gap=4); c.ring(69, 18.2, 2.4, "r3", "r3"); c.ring(199, 18.2, 2.4, "b3", "b3")
    a = c.a; a[a.shape[0] - 1:] = 255; c.save("mo_gable", .5)
    c = Canvas(18, 18, None, 7462); H, W = c.a.shape; yy, xx = np.mgrid[0:H, 0:W] / 3.; r = np.hypot(xx - 8.8, yy - 8.8)      # 기둥의 둥근 거리 표지
    c.a[r < 8.6] = STEP["s5"]; c.a[r < 7.9] = STEP["k1"]; c.text("汐見", 9, 5.6, 5.2, "s6", None, "go"); c.text("本通り", 9, 11.4, 4.4, "s6", None, "go"); c.save("mo_disc", .3)


def parts():
    """실제 거리의 둘째, 셋째 구간. 가운데는 잿빛 쇠와 매끈한 천장, 동쪽은 크림색 골조와 가는 골 천장, 녹슨 민트 기둥."""
    c = Canvas(118, 80, "s4", 7470); d = c.d      # 가운데: 넓은 판을 이어 붙인 잿빛 천장
    for y in np.arange(0, 80, 13.4): c.rect(0, y, 118, T * 2, "s2"); c.rect(0, y + T * 2, 118, T, "s5")
    for x in (0, 29.5, 59, 88.5): c.rect(x, 0, .7, 80, "s2"); c.rect(x + .7, 0, T, 80, "s5"); [c.rect(x + 1.8, y, .6, .6, "s2") for y in np.arange(3, 80, 6.6)]
    for _ in range(16): c.shift(d.uniform(0, 116), d.uniform(0, 50), d.uniform(.3, 1.2), d.uniform(6, 26), -1)
    c.specks(0, 0, 118, 80, 60); [c.light(0, y, 118, 1, int(18 + 34 * y / 80)) for y in range(80)]; c.save("mo_ceil2", .6)
    c = Canvas(118, 80, "s5", 7471); d = c.d      # 동쪽: 가는 골이 길 쪽으로 달리는 크림색 천장, 이음마다 누런 물때
    for y in np.arange(0, 80, 1.4): c.rect(0, y, 118, .6, "s6"); c.rect(0, y + 1., 118, T, "w6")
    for x in (0, 39.3, 78.6): c.rect(x, 0, .6, 80, "s3"); [c.shift(x + d.uniform(-2, 6), 0, d.uniform(1, 5), d.uniform(8, 50), -1) for _ in range(5)]
    for _ in range(40): x, y = d.uniform(0, 116), d.uniform(0, 74); c.rect(x, y, d.uniform(1, 5), .6, d.choice(["w6", "o5", "w5"]))
    c.fade(0, 60, 118, 20, -1, 0., .5); [c.light(0, y, 118, 1, int(26 + 34 * y / 80)) for y in range(80)]; c.save("mo_ceil3", .5)
    for name, k, hi, lo, n in (("mo_steel", "s3", "s5", "s2", 18), ("mo_grey", "s3", "s4", "s2", 34), ("mo_cream", "w6", "s6", "w5", 22)):
        c = Canvas(8, 128, k, 7472 + n); c.rect(1.2, 0, 1.3, 128, hi); c.rect(6, 0, 2, 128, lo); c.specks(0, 0, 8, 128, n, -1, 2)
        for _ in range(5): x, y = c.d.uniform(0, 7), c.d.uniform(0, 126); c.rect(x, y, .8, c.d.uniform(.6, 2.4), "w4")
        c.g[:] = {"mo_steel": 14, "mo_cream": 34}.get(name, 0); c.save(name)
    c = Canvas(8, 205, "t3", 7474); d = c.d      # 두 번 칠한 기둥: 위는 바랜 크림색에 녹, 아래는 민트
    for x in np.arange(0, 8, T):
        e = 66 + 2.4 * np.sin(x * 1.3) + d.uniform(-1, 1); c.rect(x, 0, T, e, "s5"); c.rect(x, e, T, 205 - e, "t4"); c.rect(x, e, T, T, "t2")
    c.rect(1.2, 0, 1.2, 66, "s6"); c.rect(1.2, 68, 1.2, 137, "t5"); c.rect(6, 0, 2, 66, "s4"); c.rect(6, 68, 2, 137, "t3")
    for a, b, m in ((0, 70, 15), (165, 205, 9), (70, 150, 4)):
        for _ in range(m):
            x, y, w, h = d.uniform(-1, 7), d.uniform(a, b), d.uniform(.5, 2.4), d.uniform(1, 6); c.rect(x, y, w, h, "o1"); c.rect(x + .3, y + .3, max(.3, w - .8), h * .6, "r2"); c.rect(x + w * .3, y + h, T, d.uniform(2, 12), "o1")
    c.save("mo_mint")
    for name, foot in (("mo_beam2", "s2"), ("mo_beam3", "t4")):
        c = Canvas(64, 12, "s4" if name[-1] == "3" else "s3", 7475); c.rect(0, 0, 64, 1.4, "s5"); c.rect(0, 9.6, 64, 2.4, foot); c.rect(0, 9.6, 64, T, "s5"); c.drips(0, 1.4, 64, 30, 9)
        [c.rect(c.d.uniform(0, 60), c.d.uniform(1, 10), c.d.uniform(1, 5), c.d.uniform(.6, 2), "o1") for _ in range(9 if name[-1] == "3" else 2)]; c.save(name, .5)
    c = Canvas(64, 13.5, "s6", 7476); [(c.rect(x, 0, .8, 14, "s5"), c.rect(x + .8, 0, T, 14, "s4")) for x in np.arange(0, 64, 2.2)]; c.rect(0, 0, 64, .8, "s3"); c.rect(0, 12.4, 64, 1.1, "s4"); c.drips(0, 1, 64, 12, 9); c.g[:] = 24; c.save("mo_rib", .5)
    c = Canvas(12, 13, None, 7477); c.rect(4.6, 0, 2.8, 1.6, "s3"); c.rect(4.6, 0, 2.8, T, "s5"); H, W = c.a.shape; yy, xx = np.mgrid[0:H, 0:W] / 3.; r = np.hypot(xx - 5.8, yy - 7.2)      # 젖빛 유리알
    c.a[r < 5.5] = STEP["s6"]; c.g[r < 5.5] = 205; c.a[(r < 5.5) & (yy > 9.4)] = STEP["o5"]; c.g[(r < 5.5) & (yy > 9.4)] = 170; c.a[(r >= 4.9) & (r < 5.5)] = STEP["o5"]; c.g[(r >= 4.9) & (r < 5.5)] = 130; c.save("mo_globe", .2)
    c = Canvas(12, 11, None, 7478); [c.rect(6 - (1.4 + q * .42), q, 2.8 + q * .84, 1, "s5" if q % 3 else "s4") for q in range(10)]; c.rect(4.6, 0, 1, 9, "s6"); c.rect(1.4, 9.6, 9.2, 1.4, "o5", 215); c.save("mo_cone", .3)


def plates():
    """집집이 매단 흰 간판등. 위는 물결, 아래는 가게 이름"""
    for kind, words, k in (("a", "金魚 水無月", "r3"), ("b", "柳瀬写真館", "k2"), ("c", "骨董 忘潮堂", "g2"), ("d", "夕霜精肉店", "r2"), ("e", "活版 鉛雨舎", "b2"), ("f", "汐見センター街", "t2"), ("g", "よりみち ひろば", "g2")):
        c = Canvas(38, 21, None, 7480 + ord(kind)); c.rect(1, 0, 36, 21, "s6", 118); c.rect(0, 1, 38, 19, "s6", 118); c.rect(1.4, 1, 35.2, 9.2, "b2", 40)
        for q in range(3):      # 흰 물결 세 줄
            for x in np.arange(1.4, 36.6, T): y = 3.4 + q * 2.3 + 1.25 * np.sin(x * .36 + q * .5); c.rect(x, y, T, .8 + .16 * q, "s6", 118)
        c.text(words, 19, 14.2, 6. if len(words) < 7 else 5., k, None, "go"); c.rect(1.4, 18.4, 35.2, T, "s4", 60)
        for x, y, w, h in ((1, 0, 36, T), (1, 21 - T, 36, T), (0, 1, T, 19), (38 - T, 1, T, 19)): c.rect(x, y, w, h, "s3")
        c.fade(1, 15, 36, 5, -1, 0., .35); c.drips(2, 1, 34, 6, 6); c.save("mo_plate_" + kind, .3)
    c = Canvas(8, 21, "s5", 7490); c.edge(0, 0, 8, 21, "s6", "s2", .5); c.drips(0, 0, 8, 8, 10); c.save("mo_plate_side")
    for n, k in enumerate(("r2", "t3")):      # 간판등 밑의 작은 천
        c = Canvas(15, 19, k, 7491 + n); [c.shift(c.d.uniform(0, 14), c.d.uniform(0, 10), T, c.d.uniform(4, 9), c.d.choice([-1, 1])) for _ in range(40)]; c.fade(0, 0, 15, 6, 1, .6, 0.); c.rect(0, 0, 15, .8, "s2"); c.rect(0, 18.2, 15, .8, f"{k[0]}{int(k[1]) - 1}"); c.ring(7.5, 9.4, 3.4, "s5", None, None, .7); c.text("汐", 7.5, 9.4, 4, "s5", None, "min"); c.save(f"mo_cloth{n}")
    c = Canvas(18, 27, "o3", 7493); d = c.d      # 어귀 구간의 깃발: 누런 바탕에 비탈 마을과 탑의 그림자
    c.fade(0, 0, 18, 10, 1, .7, 0.); H = [8, 9, 9, 12, 12, 10, 10, 14, 14, 13, 16, 17, 15, 15, 12, 12, 9, 8]
    for x, h in enumerate(H): c.rect(x, 27 - h, 1, h, "b2")
    for q in range(4): c.rect(9.2 - q * .1, 7.6 + q * 1.9, 3.6 + q * .2, .7, "b2"); c.rect(10., 8 + q * 1.9, 2., 2, "b2")
    c.rect(10.8, 5.4, .6, 2.4, "b2"); [c.rect(d.uniform(1, 16), 27 - d.uniform(2, 8), .8, .8, "o4") for _ in range(16)]; c.rect(0, 0, 18, .8, "s2"); c.rect(0, 26.2, 18, .8, "b1"); c.save("mo_banner")
    w, h = 268, 68      # 동쪽 끝의 휜 간판
    for name in ("mo_arch", "mo_arch_back"):
        c = Canvas(w, h, None, 7495)
        for x in range(w):
            u = (x - 134) / 134; top = 2 + 24 * (1 - np.exp(-(u * 1.75) ** 2)) / (1 - np.exp(-1.75 ** 2)); c.rect(x, top, 1, h - top, "s6" if x % 6 < 5 else "s5"); c.rect(x, top, 1, 1, "s3")
            if name == "mo_arch":
                for q, k in enumerate(("p0", "r4", "o3")): c.rect(x, top + 3 + q * 4.6, 1, 4.1, k)
        c.drips(4, 44, w - 8, 60, 16); c.rect(0, h - 1.4, w, 1.4, "s3"); [c.rect(c.d.uniform(0, w), h - c.d.uniform(1, 8), c.d.uniform(1, 6), c.d.uniform(.6, 2), "o1") for _ in range(26)]
        if name == "mo_arch": c.text("汐見センター街", 134, 53, 22, "v2", None, "go", bold=2)
        c.save(name, .5)


def draw(): parts(); plates(); sheets(); metals(); lights(); signs()
