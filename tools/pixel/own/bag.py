"""가방 가게 帆影鞄店 의 그림. 물 빠진 구리판을 두른 옛 간판집이고, 안에서는 주인이 가죽을 손으로 꿰맨다.
꾸밈은 오래된 가죽 가방 가게의 정석(양옆 진열창 사이로 들어가는 문간, 벽을 채운 선반, 가운데 진열 탁자, 안쪽의 작업대)이고
색은 바랜 청록의 구리와 꿀빛 가죽이다. 가방은 앞면과 옆면만 여기서 찍고 둥근 모양과 윤기는 Bag.gd 와 hide.gdshader 가 만든다."""
import math

from brush import Canvas, HUSH
from parts import mortar
from people import C, S_, V, keys
from ramen import T, plank
from uta import rub

for names, how in (("front", (.42, 1.2, .85)), ("copper", (.42, 1.1, .85)), ("shade", (.2, .55, .9)), ("name", (0, 1.35, 1.)), ("skin", (.5, .95, .9)), ("trunk trunk_side boston3 boston3_side", (.1, 1.2, 1.05)), ("case case_side case2 case2_side boston2 boston2_side dulles2 dulles2_side brief brief_side satchel satchel_side satchel2 satchel2_side clasp2 clasp2_side tote tote_side", (.1, 1.05, 1.0)), ("boston boston_side brief2 brief2_side clasp clasp_side randoseru randoseru_side", (.1, 1.2, .95)), ("dulles dulles_side randoseru2 randoseru2_side", (.1, 1.25, .9)), ("stone", (.4, .8, .7)), ("plaster", (.6, 1.0, .85)), ("walnut", (.4, 1.05, .9)), ("oak", (.4, 1.0, .95)), ("parquet", (.45, .95, .9)), ("ceil", (.5, .9, .8)), ("tile", (.35, .9, .8)), ("drawers", (.3, 1.05, .95)), ("velvet", (.4, 1., .8))):
    HUSH["kb_" + names] = how

W, TOP = 224, 224             # 7 m × 7 m
def up(h): return TOP - h * 32


def sheet(c, x, y, w, h, lo=3, tall=5, long=13):
    """한 줄씩 엇갈려 접어 붙인 구리판. 오래된 데는 푸른 녹이 들고 접힌 자리는 붉은 갈색이 남는다"""
    j = 0; n = 0
    while j < h - .01:
        i = -(n % 2) * long / 2
        while i < w:
            a, b = max(0, i), min(w, i + long); hh = min(tall, h - j); q = c.d.random(); c.rect(x + a, y + j, b - a, hh, f"t{lo - (q < .24) + (q > .88)}")
            c.rect(x + a, y + j, b - a, T, f"t{lo + 1}"); c.rect(x + a, y + j + hh - T, b - a, T, "t0"); c.rect(x + b - T, y + j, T, hh, "t1")
            if c.d.random() < .20: c.rect(x + a + c.d.uniform(0, max(.1, b - a - 3)), y + j + hh - T * 2, c.d.uniform(1, 3), T, "o1")
            i += long
        j += tall; n += 1
    c.drips(x, y, w, int(w / 6), 26, 1); c.drips(x, y, w, int(w / 9), 40, -1)


def outside():
    c = Canvas(W, TOP, "t3", 1101); sheet(c, 0, 0, W, up(2.6))
    c.rect(0, 0, W, 9, "t2"); [c.rect(0, y, W, T, k) for y, k in ((0, "t4"), (3, "t1"), (3 + T, "t4"), (6, "t0"), (8.6, "k1"))]; c.fade(0, 9, W, 12, -1, 1, 0)      # 처마 돌림
    for x in (0, W - 9): c.rect(x, 0, 9, TOP, "t2"); sheet(c, x, 9, 9, TOP - 9, 2, 9, 9); c.rect(x, 0, T, TOP, "t4"); c.rect(x + 9 - T, 0, T, TOP, "t0"); rub(c, x + 4, up(1), 4, 26, 160, 1)
    # 가운데 문장: 돛을 단 가방
    c.rect(98, 15, 28, 22, "t2"); c.edge(98, 15, 28, 22, "t4", "t0", T * 2); c.rect(106, 25, 12, 8, "t4"); c.edge(106, 25, 12, 8, "t5", "t1", T); [c.line(112 + a, 24 - b, 112 + a, 24, "t4", None, T) for a in range(0, 6) for b in (6 - a,)]; c.line(112, 17, 112, 25, "t5", None, T * 2)
    for x in (30, 144):                                                                  # 2층 창 둘: 안은 어둡고 무명 커튼이 쳐졌다
        c.rect(x - 4, up(5.75) - 5, 58, 5, "t2"); c.rect(x - 4, up(5.75) - 5, 58, T, "t5"); c.rect(x - 4, up(5.75) - T, 58, T, "t0"); c.fade(x - 4, up(5.75), 58, 6, -1, 1, 0)
        c.rect(x, up(5.75), 50, 44, "w2"); c.rect(x + 2, up(5.75) + 2, 46, 40, "k1")
        for i in range(4):
            a = x + 2.6 + i * 11.4; c.rect(a, up(5.75) + 2.6, 10.6, 38.6, "b1"); c.fade(a, up(5.75) + 2.6, 10.6, 16, -1, 1, 0)
            if i in (0, 3): c.rect(a + (0 if i == 0 else 4), up(5.75) + 3, 6.6, 38, "s2"); [c.rect(a + (0 if i == 0 else 4) + q * 1.7, up(5.75) + 3, T * 2, 38, "s3") for q in range(4)]
            c.rect(a, up(5.75) + 16, 10.6, 1, "w2"); c.line(a + 7, up(5.75) + 20, a + 2, up(5.75) + 32, "b2", None, T)
        c.rect(x - 3, up(5.75) + 44, 56, 2.4, "t3"); c.rect(x - 3, up(5.75) + 44, 56, T, "t5"); c.fade(x - 3, up(5.75) + 46.4, 56, 9, -1, 1, 0)
    # 간판 띠: 나무 바탕
    c.rect(9, up(3.42), W - 18, 27, "w2"); plank(c, 9, up(3.42), W - 18, 27, "w", 1, 9, False); [c.rect(9, up(3.42) + a, W - 18, T, k) for a, k in ((-T, "t5"), (0, "k0"), (25.6, "w4"), (26.6, "k0"))]
    c.rect(9, up(2.6), W - 18, TOP, None); c.save("kb_front")
    c = Canvas(96, 96, "t2", 1102); sheet(c, 0, 0, 96, 96, 2, 6, 14); c.save("kb_copper")
    c = Canvas(122, 15, None, 1103); c.rect(0, 0, 122, 15, "k1"); plank(c, 0, 0, 122, 15, "w", 1, 15, False); c.edge(0, 0, 122, 15, "o2", "o1", T * 2); c.edge(1.4, 1.4, 119.2, 12.2, "o1", "o2", T)
    for i, w in enumerate("帆影鞄店"): c.text(w, 24 + i * 24.6, 7.4, 10.6, "o4", None, "min", under="k0")
    c.save("kb_name")
    c = Canvas(96, 32, "s3", 1104); c.rect(0, 0, 96, 32, "s2"); c.specks(0, 0, 96, 32, 260, -1); c.specks(0, 0, 96, 32, 200, 1, 2); c.rect(0, 0, 96, .8, "s4"); [c.rect(x, 0, T, 32, "s0") for x in range(0, 96, 24)]; c.fade(0, 18, 96, 14, -1, 0, .8); c.save("kb_stone")
    c = Canvas(48, 48, "s4", 1105)                                                        # 문간의 육각 타일
    for j in range(144):
        for i in range(144):
            a, b = i / 9., j / 7.8; best = sorted(((a - (p + .5 * (q % 2))) ** 2 + ((b - q) * .866) ** 2, p, q) for q in (int(b), int(b) + 1) for p in (int(a) - 1, int(a), int(a) + 1)); g = best[1][0] - best[0][0]; p, q = best[0][1] % 16, best[0][2] % 18
            c.rect(i * T, j * T, T, T, "s1" if g < .10 else ("r1" if (p % 4 == 0 and q % 4 == 0) else "s3" if (p * 7 + q * 5) % 9 < 2 else "s4"))
    rub(c, 24, 24, 16, 20, 200, -1); c.save("kb_tile")
    c = Canvas(20, 67, None, 1106)                                                        # 쌍미닫이가 아닌 두 짝 여닫이 문. 유리와 놋쇠 손잡이
    c.rect(0, 0, 20, 67, "w3"); plank(c, 0, 0, 20, 67, "w", 2, 5); c.edge(0, 0, 20, 67, "w5", "k1", T); c.rect(3.4, 4, 13.2, 42, None); c.edge(3.4 - T * 2, 4 - T * 2, 13.2 + T * 4, 42 + T * 4, "k1", "w5", T * 2); c.rect(3.4, 32, 13.2, 1, "w3"); c.rect(3.4, 32, 13.2, T, "w5")
    c.rect(3.4, 50, 13.2, 11, "w2"); c.edge(3.4, 50, 13.2, 11, "k1", "w5", T * 2); c.rect(0, 63, 20, 4, "o2"); c.rect(0, 63, 20, T, "o4"); [c.shift(c.d.uniform(0, 18), c.d.uniform(63, 66), 2, T, -1) for _ in range(20)]
    c.rect(17, 27, 1.7, 13, "o2"); c.rect(17, 27, T * 2, 13, "o4"); c.rect(17.4, 31, T, 5, "o5"); c.save("kb_door")
    c = Canvas(34, 10, None, 1107); c.text("手縫・修理", 17, 5, 5, "o4", None, "min"); c.save("kb_gilt")


def shell():
    c = Canvas(160, 106, "w5", 1110); mortar(c, 0, 0, 160, 106, "w", 5); c.fade(0, 0, 160, 34, -1, .8, 0); c.rect(0, 104, 160, 2, "w2"); c.save("kb_plaster")
    c = Canvas(96, 96, "w2", 1111); plank(c, 0, 0, 96, 96, "w", 2, 12); c.save("kb_walnut")
    c = Canvas(96, 32, "w3", 1112); plank(c, 0, 0, 96, 32, "w", 3, 10, False); c.save("kb_oak")
    c = Canvas(96, 96, "w3", 1113)                                                        # 비스듬히 엇갈려 깐 쪽마루
    for j in range(288):
        for i in range(288):
            a, b = (i + j) / 3 / 1.4142, (i - j) / 3 / 1.4142
            p, q = a / 4., b / 4.; u, v = int(math.floor(p)), int(math.floor(q)); k = (u - v) % 6
            if k < 3: tone, e = (u * 3 + (v + k) * 5) % 4, min(p % 1, 1 - p % 1) if False else q % 1
            else: tone, e = (v * 3 + (u - k) * 7) % 4, p % 1
            c.rect(i * T, j * T, T, T, "k1" if e < .07 else ("w3", "w3", "w4", "w2")[tone])
    [c.shift(c.d.uniform(0, 92), c.d.uniform(0, 95), c.d.uniform(1, 5), T, c.d.choice([-1, 1])) for _ in range(400)]; c.save("kb_parquet")
    c = Canvas(96, 48, "w3", 1114); plank(c, 0, 0, 96, 48, "w", 2, 8, False); c.save("kb_ceil")
    c = Canvas(116, 18, "w3", 1115); plank(c, 0, 0, 116, 18, "w", 3, 9, False)              # 선반 밑 서랍
    for i in range(6): x = .8 + i * 19.2; c.slab(x, 1.4, 18, 15, "w3", "w5", "w1"); plank(c, x + 1, 2.4, 16, 13, "w", 3, 7, False); c.edge(x + 1, 2.4, 16, 13, "w1", "w4", T); c.rect(x + 6.6, 7, 4.8, 1.2, "o2"); c.rect(x + 6.6, 7, 4.8, T, "o4"); c.rect(x + 7.4, 8.2, 3.2, T * 2, "k1"); c.rect(x + 6.4, 4, 5.2, 2, "s5"); c.rect(x + 7.4, 4.8, 3.2, T, "k2")
    c.save("kb_drawers")
    c = Canvas(48, 24, "g2", 1116); [c.rect(c.d.uniform(0, 47), c.d.uniform(0, 23), c.d.uniform(.6, 3), T, c.d.choice(["g1", "g3"])) for _ in range(240)]; c.save("kb_velvet")


# ---- 가죽 가방. 앞면 한 장과 옆면 한 장
def leather(w, h, k, lo, seed):
    c = Canvas(w, h, f"{k}{lo}", seed); [c.shift(c.d.uniform(0, w), c.d.uniform(0, h), T, T, c.d.choice([-1, -1, 1])) for _ in range(int(w * h / 3))]; c.fade(0, h * .72, w, h * .28, -1, 0, .6)
    return c
def seam(c, x, y, w, h, k, hi):
    """가장자리를 따라 도는 손바느질 땀. 땀 밑은 눌려 어둡다"""
    for a, b, l, v in ((x, y, w, 0), (x, y + h, w, 0), (x, y, h, 1), (x + w, y, h, 1)):
        n = max(1, int(l / 1.2))
        for i in range(n): p = i * l / n; c.rect(a + (0 if v else p), b + (p if v else 0), T if v else .7, .7 if v else T, hi[0] + str(max(0, int(hi[1:]) - 1)))
def strap(c, x, y, w, h, k, lo): c.rect(x, y, w, h, f"{k}{lo}"); c.edge(x, y, w, h, f"{k}{lo+1}", f"{k}{max(0, lo-2)}", T)
def buckle(c, x, y, s=2.4): c.rect(x - s / 2, y - s / 2, s, s, "o3"); c.edge(x - s / 2, y - s / 2, s, s, "o5", "o1", T); c.rect(x - s / 2 + T * 2, y - s / 2 + T * 2, max(T, s - T * 4), max(T, s - T * 4), "k1"); c.rect(x - T / 2, y - s / 2, T, s, "o4")
def lock(c, x, y): c.rect(x - 1.4, y, 2.8, 3.2, "o3"); c.edge(x - 1.4, y, 2.8, 3.2, "o5", "o1", T); c.rect(x - T / 2, y + 1.2, T, 1.2, "k0")
def pair(name, w, d, h, k, lo, seed, front, side=None):
    c = leather(w, h, k, lo, seed); front(c, w, h, k, lo); c.save(f"kb_{name}")
    c = leather(d, h, k, max(0, lo - 0), seed + 40); (side or (lambda c, w, h, k, lo: seam(c, .8, .8, w - 1.6, h - 1.6, k, f"{k}{lo+2}")))(c, d, h, k, lo); c.save(f"kb_{name}_side")
def trunk(c, w, h, k, lo):
    for x in (w * .2, w * .8 - 2.2): strap(c, x, 0, 2.6, h, "r", 1); buckle(c, x + 1.3, h * .42, 3)
    for y in (0, h * .34 - .6, h - 1.4): c.rect(0, y, w, 1.4, "w3"); c.rect(0, y, w, T, "w5"); c.rect(0, y + 1.4 - T, w, T, "k1"); [c.rect(x, y + .5, T, T, "o4") for x in range(2, int(w), 3)]
    for x in (0, w - 2.6):
        for y in (0, h - 2.6): c.rect(x, y, 2.6, 2.6, "o2"); c.edge(x, y, 2.6, 2.6, "o4", "o1", T)
    lock(c, w / 2, h * .34 - 1.4); [c.shift(c.d.uniform(1, w - 5), c.d.uniform(1, h - 1), c.d.uniform(1, 5), T, 1) for _ in range(26)]
def suitcase(c, w, h, k, lo):
    c.rect(0, h * .3, w, T, f"{k}0"); c.rect(0, h * .3 + T, w, T, f"{k}{lo+1}"); [(lock(c, x, h * .3 - 1.6)) for x in (w * .22, w * .78)]
    for x, y in ((0, 0), (w - 4, 0), (0, h - 4), (w - 4, h - 4)): c.rect(x, y, 4, 4, f"{k}{max(0, lo-1)}"); seam(c, x + .5, y + .5, 3, 3, k, f"{k}{lo+2}")
    seam(c, 1, 1, w - 2, h - 2, k, f"{k}{lo+2}"); c.rect(w / 2 - 2, h * .3 + 2.4, 4, 2.6, "s5"); c.rect(w / 2 - 1.2, h * .3 + 3.4, 2.4, T, "k2")
def boston(c, w, h, k, lo):
    c.rect(0, 0, w, 1.6, f"{k}{max(0, lo-1)}"); c.rect(0, .6, w, T, "o3"); [c.rect(i * .8, .6 + T, .4, T, "o2") for i in range(int(w / .8))]
    for x in (w * .25, w * .75): strap(c, x - 1, 1.6, 2, h - 1.6, k, lo); c.rect(x - 1, 1.6, 2, 2.4, "o3"); c.rect(x - T, 2.2, T * 2, 1, "k1"); [c.rect(x - .6, 5 + q * 1.2, T, .7, f"{k}{lo+2}") for q in range(int((h - 6) / 1.2))]
    c.rect(0, h - 3, w, 3, f"{k}{max(0, lo-1)}"); c.rect(0, h - 3, w, T, f"{k}{lo+1}"); seam(c, .8, 2.4, w - 1.6, h - 3.2, k, f"{k}{lo+2}"); [c.shift(c.d.uniform(1, w - 4), c.d.uniform(3, h - 3), c.d.uniform(1, 4), T, c.d.choice([1, -1])) for _ in range(20)]
def dulles(c, w, h, k, lo):
    c.rect(0, 0, w, 1.2, "o2"); c.rect(0, 0, w, T, "o4"); c.rect(0, 1.2, w, 5, f"{k}{lo+1}"); c.rect(0, 6.2, w, T, f"{k}0"); lock(c, w / 2, 1.); [strap(c, x - 1, 1.2, 2, 6.6, k, lo) for x in (w * .2, w * .8)]; [c.rect(x - .5, 6.2, 1, 1, "o4") for x in (w * .2, w * .8)]; seam(c, .8, 7, w - 1.6, h - 7.8, k, f"{k}{lo+2}")
def flap(c, w, h, k, lo):
    n = round(w * 3)
    for i in range(n): u = i / (n - 1) * 2 - 1; y = h * (.60 - .07 * u ** 4); c.rect(i * T, y, T, T * 2, f"{k}{max(0, lo-2)}"); c.rect(i * T, y - T, T, T, f"{k}{lo+1}"); (c.rect(i * T, y - 1., T, T, f"{k}{lo+2}") if i % 4 < 2 else None)
    c.fade(0, h * .6 + T, w, 2, -1, 1, 0); strap(c, w / 2 - 1, h * .36, 2, h * .34, k, lo); buckle(c, w / 2, h * .62, 2.2); seam(c, .7, .7, w - 1.4, h - 1.4, k, f"{k}{lo+2}")
def clasp(c, w, h, k, lo):
    c.rect(0, 0, w, 1, "o3"); c.rect(0, 0, w, T, "o5"); c.rect(w / 2 - 1, -.2, .8, 1.6, "o4"); c.rect(w / 2 + .3, -.2, .8, 1.6, "o4")
    for i in range(1, 8): x = i * w / 8; [c.shift(x + math.sin(j * .4 + i) * .5 * (1 - j / h), 1 + j * T, T * 2, T, -1) for j in range(int(h * 1.6))]
def tote(c, w, h, k, lo):
    c.rect(0, 0, w, 1.4, f"{k}{lo+1}"); c.rect(0, 1.4, w, T, f"{k}0"); [strap(c, x - 1, 0, 2, h * .45, "w", 2) for x in (w * .28, w * .72)]; [c.rect(x - .4, h * .40, T * 2, T * 2, "o4") for x in (w * .28, w * .72)]; seam(c, .7, 2, w - 1.4, h - 2.7, k, f"{k}{lo+2}")
def randoseru(c, w, h, k, lo):
    c.rect(0, 0, w, h * .86, f"{k}{lo}"); c.edge(0, 0, w, h * .86, f"{k}{lo+1}", f"{k}0", T); seam(c, .7, .7, w - 1.4, h * .86 - 1.4, k, f"{k}{lo+2}"); c.rect(w / 2 - 1.2, h * .86 - 1, 2.4, 2.6, "o3"); c.rect(w / 2 - .4, h * .86, .8, 1, "k1"); [c.rect(x, h * .5, 1, 1, "s4") for x in (.9, w - 1.9)]


def bags():
    pair("trunk", 26, 8, 17, "w", 3, 1200, trunk); pair("case", 20, 6, 13.6, "o", 1, 1201, suitcase); pair("case2", 19, 6, 13, "w", 4, 1202, suitcase)
    pair("boston", 16, 8, 10, "r", 1, 1203, boston); pair("boston2", 15, 7.6, 9.4, "o", 2, 1204, boston); pair("boston3", 15, 7.6, 9.4, "w", 2, 1216, boston); pair("dulles", 14, 6.4, 10.4, "k", 2, 1205, dulles); pair("dulles2", 14, 6.4, 10.4, "w", 3, 1206, dulles)
    pair("brief", 13.6, 3.2, 9.6, "o", 2, 1207, flap); pair("brief2", 13.6, 3.2, 9.6, "r", 1, 1208, flap); pair("satchel", 9, 3.2, 7.4, "g", 2, 1209, flap); pair("satchel2", 9, 3.2, 7.4, "w", 4, 1210, flap)
    pair("clasp", 9, 3.6, 6.4, "r", 1, 1211, clasp); pair("clasp2", 9, 3.6, 6.4, "w", 5, 1212, clasp); pair("tote", 12, 4, 11, "w", 4, 1213, tote); pair("randoseru", 7.6, 5.4, 10, "r", 2, 1214, randoseru); pair("randoseru2", 7.6, 5.4, 10, "k", 2, 1215, randoseru)
    for n, (k, lo) in enumerate((("w", 4), ("o", 1), ("r", 1), ("k", 2), ("w", 5))):         # 두루마리와 자른 가죽
        c = leather(32, 24, k, lo, 1230 + n); [c.shift(c.d.uniform(0, 28), c.d.uniform(0, 23), c.d.uniform(1, 7), T, c.d.choice([-1, 1])) for _ in range(40)]; c.save(f"kb_hide{n}")
        c = Canvas(6, 6, None, 1240 + n); c.ring(3, 3, 2.8, f"{k}{lo+1}", f"{k}{lo}")
        for q in range(150): a = q * .16; r = 2.6 * (1 - q / 160); c.rect(3 + math.cos(a) * r, 3 + math.sin(a) * r, T, T, f"{k}{max(0, lo-2)}" if q % 9 else f"{k}{lo+2}")
        c.save(f"kb_roll{n}")
    c = leather(40, 46, "w", 4, 1250)                                                     # 벽에 건 소 반 마리 가죽
    for j in range(46 * 3):
        y = j / 46 / 3; r = 14 + .7 * math.sin(y * 13 + .6) + 4.4 * math.exp(-((y - .17) * 13) ** 2) + 4.8 * math.exp(-((y - .82) * 12) ** 2) - 9 * max(0, .06 - y) * 12 - 40 * max(0, y - .93)
        a, b = 20 - r, 20 + r * (.96 + .05 * math.sin(y * 21)); c.rect(0, j * T, a, T, None); c.rect(b, j * T, 40 - b, T, None); c.rect(a, j * T, T * 2, T, "w5"); c.rect(b - T * 2, j * T, T * 2, T, "w3")
    [c.shift(20 + c.d.gauss(0, 1.6), c.d.uniform(3, 42), T, c.d.uniform(1, 4), -1) for _ in range(60)]; c.save("kb_skin")


def tools():
    c = Canvas(74, 38, "w3", 1260); plank(c, 0, 0, 74, 38, "w", 2, 9, False); c.edge(0, 0, 74, 38, "w4", "k1", 1)      # 연장을 건 널
    def handle(x, y, l, k="w5"): c.rect(x - .8, y, 1.7, l, k[0] + str(int(k[1]) - 1)); c.rect(x - .8, y, T * 2, l, k); c.rect(x - .8, y + l - T, 1.7, T, "k1")
    for y in (4, 22): c.rect(2, y, 70, 1, "w4"); c.rect(2, y, 70, T, "w6"); c.rect(2, y + 1, 70, T * 2, "k1")
    for i in range(9): x = 5 + i * 3.6; handle(x, 5.4, 5.6, ("w5", "o3", "r3")[i % 3]); c.rect(x - .4, 11, .8, 3 + i % 3, "s4"); c.rect(x - .4, 11, T, 3 + i % 3, "s6"); c.rect(x - (.4 + (i % 4) * .3), 13.6 + i % 3, .8 + (i % 4) * .6, 1, "s4")
    for i in range(4): x = 42 + i * 7; c.rect(x - 2.4, 5.4, 4.8, 3.4, ("w5", "w4", "s3", "s2")[i]); c.edge(x - 2.4, 5.4, 4.8, 3.4, "w6" if i < 2 else "s5", "k1", T); handle(x, 8.8, 9.6)
    for i in range(3): x = 7 + i * 9; [c.ring(x - 1.4 + q * 2.8, 32.6, 1.5, "k3", None, None, T * 2) for q in (0, 1)]; c.line(x - .8, 31, x + 1, 24, "s4", None, .8); c.line(x + .8, 31, x - 1, 24, "s5", None, .8)
    c.rect(34, 24, 1.8, 13, "s4"); c.rect(34, 24, T, 13, "s6"); [c.rect(34, 24 + q, 1 if q % 2 else 1.6, T, "k1") for q in range(13)]; c.rect(40, 24, 9, 1.8, "s4"); c.rect(40, 24, 1.8, 11, "s4"); c.edge(40, 24, 9, 1.8, "s6", None, T)
    for i in range(5): x = 54 + i * 3.8; c.rect(x - 1.2, 24, 2.4, 1, "w5"); c.rect(x - 1.3, 25, 2.6, 3.6, ("s6", "r2", "k2", "o3", "w4")[i]); [c.rect(x - 1.3, 25 + q * .7, 2.6, T, ("s5", "r1", "k1", "o2", "w3")[i]) for q in range(5)]; c.rect(x - 1.2, 28.6, 2.4, 1, "w5"); c.line(x, 29.6, x + math.sin(i) * 2, 34, ("s6", "r3", "k3", "o4", "w5")[i], None, T)
    c.save("kb_tools")
    c = Canvas(30, 16, "g2", 1261); c.rect(0, 0, 30, 16, "g2"); c.edge(0, 0, 30, 16, "g3", "g1", T); [c.rect(x, 0, T, 16, "g1") for x in range(3, 30, 3)]; [c.rect(0, y, 30, T, "g1") for y in range(3, 16, 3)]; [c.line(c.d.uniform(1, 28), c.d.uniform(1, 14), c.d.uniform(1, 28), c.d.uniform(1, 14), "g3", None, T) for _ in range(14)]; c.save("kb_mat")
    c = Canvas(30, 16, None, 1262)                                                        # 작업대에 흩어진 것: 자른 조각, 송곳, 밀랍, 실
    for x, y, w, h, k in ((2, 3, 7, 5, "w4"), (6, 8, 8, 4, "o2"), (18, 2, 6, 7, "r1")): c.rect(x, y, w, h, k); c.edge(x, y, w, h, k[0] + str(int(k[1]) + 1), k[0] + str(max(0, int(k[1]) - 2)), T); seam(c, x + .6, y + .6, w - 1.2, h - 1.2, k[0], "s5")
    c.rect(15, 11, 5, .9, "o3"); c.rect(20, 11.3, 4, T, "s6"); c.ring(26, 11, 1.6, "o4", "o3"); c.line(25, 3, 29, 8, "s5", None, T); c.line(12, 3, 16, 6, "s4", None, T * 2); [c.rect(c.d.uniform(1, 28), c.d.uniform(1, 14), c.d.uniform(.4, 1.2), T, c.d.choice(["w5", "o3", "r2"])) for _ in range(40)]; c.save("kb_bits")
    c = Canvas(8, 8, None, 1263); c.turned(4, .4, [(0, 2.4), (7.4, 2.8)], "w", 3); [c.line(4 + a, 1.5, 4 + a * 1.7, -1, k, None, .6) for a, k in ((-1.4, "o3"), (0, "s5"), (1.2, "r3"))]; c.save("kb_cup")
    c = Canvas(18, 16, None, 1264)                                                        # 팔이 긴 가죽 재봉틀
    c.rect(1, 14, 16, 2, "k2"); c.rect(1, 14, 16, T, "s3"); c.rect(12, 4, 4, 10, "k1"); c.rect(12, 4, T * 2, 10, "k3"); c.rect(2, 3, 14, 3.4, "k1"); c.rect(2, 3, 14, T, "s3"); c.rect(2, 3, 3, 8, "k1"); c.rect(2, 3, T, 8, "k3"); c.rect(3.2, 11, T, 3, "s5"); c.rect(6, 4.2, 5, T, "o3"); c.rect(7, 5, 3, T, "o3"); c.rect(3.4, 1, .6, 2, "s4"); c.rect(9, .6, 1.8, 2.4, "r2"); c.save("kb_sew")
    c = Canvas(11, 11, None, 1265); c.ring(5.5, 5.5, 5, "k2", None, None, 1.2); c.ring(5.5, 5.5, 5.2, "s2", None, None, T); [c.line(5.5, 5.5, 5.5 + math.cos(q * 1.256) * 4.4, 5.5 + math.sin(q * 1.256) * 4.4, "k2", None, .8) for q in range(5)]; c.ring(5.5, 5.5, 1, "s3", "k2"); c.save("kb_wheel")
    for n, (k, lo) in enumerate((("r", 1), ("w", 4), ("k", 2), ("o", 2))): c = leather(6.4, 4, k, lo, 1266 + n); seam(c, .5, .5, 5.4, 3, k, f"{k}{lo+2}"); c.rect(0, 2, 6.4, T, f"{k}0"); c.rect(2.8, 1.7, .8, .8, "o4"); c.save(f"kb_purse{n}")
    c = Canvas(5, 3.4, "s5", 1270, scale=6); c.edge(0, 0, 5, 3.4, "s6", "w4", T / 2); c.text("手縫", 2.5, 1.1, 1.3, "k1", None, "min"); c.text("一二〇〇〇", 2.5, 2.4, .9, "r1", None, "min"); c.save("kb_tag")
    c = Canvas(18, 24, "s5", 1271); c.edge(0, 0, 18, 24, "w3", "w2", 1); c.text("修理承り〼", 12.4, 12, 3, "k1", None, "min", down=True, gap=-1.4); c.text("持ち手　鋲　縫い", 6.6, 12, 1.9, "k2", None, "min", down=True, gap=-1.6); c.save("kb_note")
    c = Canvas(16, 9, None, 1272); c.turned(8, 0, [(0, 1.2), (1.6, 1.6), (2, 3), (4.6, 6.2), (8, 7.4), (8.6, 7.4)], "o", 2.4, None, 1.6); c.rect(1.4, 7.6, 13.2, T, "o5", 90); c.save("kb_shade")
    c = Canvas(10, 5, None, 1273); c.ring(5, 1.4, 2.6, "o4", "o5", 230, T); c.rect(0, 0, 10, 1, None); c.save("kb_bulb", .2)
    c = Canvas(18, 18, None, 1274); c.rect(1, 0, 16, 3, "r1"); c.edge(1, 0, 16, 3, "r3", "r0", T); [c.rect(3 + i * 3, 1.4, T * 2, T * 2, "o4") for i in range(5)]; [(c.rect(x, 3, 1.4, 15, "w3"), c.rect(x, 3, T, 15, "w5")) for x in (2, 14.6)]; c.rect(3, 12, 12, 1, "w3"); c.save("kb_stool")
    c = Canvas(12, 14, None, 1275); c.rect(2, 9, 8, 5, "k2"); c.edge(2, 9, 8, 5, "s3", "k0", T); c.rect(4.4, 1, 1.4, 9, "w4"); c.rect(6.2, 1, 1.4, 9, "w3"); c.rect(4.4, 1, T, 9, "w6"); c.rect(3.4, 0, 5.2, 2, "o1"); c.save("kb_pony")


# ---- 사람
def awl(f, ends, face):
    """허벅지 사이 집게에 물린 가죽. 두 손의 바늘에서 실이 이어진다"""
    m = V(0, .80, .30)
    for s in (-1, 1): f.limb(m + V(s * .020, -.30, -.06), m + V(s * .012, -.01, 0), .016, .012, "wood")
    f.stack(m + V(0, -.02, 0), m + V(0, .13, 0), [(0, .012, .10), (1, .012, .12)], "hide", .1, 3, 0, None, .02)
    for i, s in enumerate((-1, 1)): h = ends[i][0]; f.limb(m + V(0, .07, .02), h, .0045, .0045, "thread", push=.05); f.limb(h, h + V(-s * .05, .0, .01), .004, .003, "steel", push=.06)
def cloth(f, ends, face): h = ends[1][0]; f.limb(h + V(-.04, -.02, .02), h + V(.04, -.02, .03), .028, .024, "rag", .6, 2)
def small(f, ends, face): h = (ends[0][0] + ends[1][0]) / 2; f.stack(h + V(0, -.16, .03), h + V(0, .02, .03), [(0, .115, .045), (.7, .10, .035), (1, .085, .018)], "hide", .12, 3); f.limb(h + V(-.05, .02, .03), h + V(-.03, .09, .03), .007, .007, "hide"); f.limb(h + V(.05, .02, .03), h + V(.03, .09, .03), .007, .007, "hide"); f.limb(h + V(-.03, .09, .03), h + V(.03, .09, .03), .008, .008, "hide"); f.limb(h + V(-.085, .0, .03), h + V(.085, .0, .03), .010, .010, "brass", push=.02)
def pack(turn):
    """등에 멘 책가방"""
    def go(f, ends, face): c, s = math.cos(turn), math.sin(turn); at = lambda x, y, z: V(x * c + z * s, y, -x * s + z * c); f.stack(at(0, .60, -.17), at(0, .90, -.17), [(0, .115, .078), (.05, .12, .085), (.95, .12, .085), (1, .11, .07)], "pack", 0, 0, turn); [f.limb(at(x, .88, -.10), at(x, .70, .085), .013, .013, "pack", push=.02) for x in (-.075, .075)]
    return go


def stitch(t):
    """송곳으로 뚫고, 두 바늘을 맞질러 넣고, 두 팔을 벌려 실을 끝까지 당긴다. 두 땀에 한 번 들여다본다"""
    u = (t * 2) % 1; o = keys(u, (0, 0), (.30, 0), (.46, 1), (.60, 1), (.66, .92), (.70, 1), (.86, 0)); q = S_(u, 6) * (u < .26) * .012; look = keys(t, (0, 0), (.44, 0), (.50, 1), (.60, 1), (.66, 0))
    return dict(sit=1, hip=(0, .50, -.04), lean=.20 + .08 * look - .06 * o, nod=.46 + .10 * look, look=.05 * S_(t), feet=((-.14, .075, .30), (.14, .075, .26)), hands=((-.07 - .30 * o, .875 + .10 * o + q, .30 - .06 * o), (.07 + .30 * o, .875 + .10 * o - q, .30 - .06 * o)), hold=[awl], blink=.72 < t < .75 or .21 < t < .24, pole=(.9, -.5, -.3))
def buff(t):
    """가방에 밀랍을 바르고 천으로 둥글게 문지른 뒤 비스듬히 들어 윤을 본다"""
    g = keys(t, (0, 1), (.62, 1), (.72, 0), (.90, 0)); return dict(hip=(.01 * S_(t), .905, 0), lean=.20 * g + .05, nod=.40 - .08 * (1 - g), look=-.18 + .15 * (1 - g), hands=((-.19, 1.10, .33), (.03 + .09 * S_(t, 9) * g, 1.19 + .03 * S_(t, 9, .25) * g, .31)), hold=[cloth], blink=.40 < t < .44 or .84 < t < .87, pole=(.8, -.7, -.2))
def weighup(t):
    """손가방을 두 손에 들고 앞뒤로 돌려 보고, 살짝 들어 무게를 가늠한다"""
    a = keys(t, (0, 0), (.15, 0), (.30, 1), (.48, 1), (.62, 0)); b = .02 * max(0, S_(t, 6)) * (.66 < t < .84)
    return dict(hip=(.012 * S_(t), .918, 0), lean=.05, nod=.34 - .06 * a, look=.12 * S_(t), twist=.10 * a, hands=((-.09 + .02 * a, 1.05 + .07 * a + b, .25), (.09 + .02 * a, 1.05 + .07 * a + b, .25)), hold=[small], feet=((-.09, .075, .02), (.12, .075, -.03)), blink=.54 < t < .58, pole=(.8, -.8, -.1))
def try_on(t):
    """새 책가방을 메고 어깨끈을 쥔 채 몸을 돌려 등 뒤를 보려 한다"""
    a = keys(t, (0, 0), (.08, 0), (.24, 1), (.42, 1), (.56, 0), (.64, 0), (.76, -1), (.88, -1)); w = .55 * a; c, s = math.cos(w), math.sin(w); at = lambda x, y, z: (x * c + z * s, y, -x * s + z * c); h = abs(S_(t, 2)) * .008
    return dict(hip=(0, .905 + h, 0), twist=w, look=.55 * a, nod=.12, lean=.02, hands=(at(-.085, .80, .13), at(.085, .80, .13)), feet=((-.08, .070, .01), (.08, .070, .01)), toe=(.02 * max(0, a), .02 * max(0, -a)), hold=[pack(w)], mouth=1 if .26 < t < .40 else 0, blink=.60 < t < .63, pole=(.9, -.6, -.4))
def fond(t):
    """두 손을 모아 쥐고 내려다보며 고개를 끄덕인다"""
    n = keys(t, (0, 0), (.30, 0), (.40, 1), (.48, .2), (.56, 1), (.68, 0)); return dict(hip=(.008 * S_(t), .915, 0), lean=.07 + .02 * n, nod=.26 + .12 * n, look=.06 * S_(t), hands=((-.045, .92, .19), (.045, .925, .20)), feet=((-.08, .075, .02), (.10, .075, -.01)), mouth=1 if .42 < t < .64 and int(t * 60) % 3 else 0, blink=.16 < t < .20 or .80 < t < .84, pole=(.8, -.8, -.1))


GEAR = dict(wood="8a6238", hide="8a4a26", thread="e8dcc0", rag="c8b894", brass="c8963c", pack="8a2c26")
CAST = {
    "bagsmith": dict(colors=C("c9946e", "9a948c", "b9b0a0", "3c3a40", "2e2420", over="6a4226", trim="4a2c1a", **GEAR), top="shirt", low="pants", over="apron", hair="short", old=1, sleeve="roll", beard=1, glasses="3a3030", seed=61),
    "bagwife": dict(colors=C("dcab8a", "5a4a44", "50606a", "3e3a3c", "33262a", over="b8a684", trim="b8a684", **GEAR), top="shirt", low="pants", over="apron", hair="bun", fem=True, sleeve="roll", tall=.95, seed=62),
    "chooser": dict(colors=C("e0ac8a", "2a2024", "d8cfc0", "3a3c4a", "4a2a22", over="4c5a62", scarf="a8683a", **GEAR), top="knit", low="pants", over="coat", hair="bob", fem=True, tall=.97, scarf=1, seed=63),
    "firstgrader": dict(colors=C("e8b898", "2e2220", "cfc4ae", "38405a", "5a2e26", sock="e0dccf", **GEAR), top="knit", low="pants", hair="bob", fem=True, tall=.70, fat=.86, seed=64),
    "nana": dict(colors=C("d6a688", "b8b2aa", "7a6a72", "4a464c", "3a2e2c", over="5e5a50", **GEAR), top="knit", low="pants", over="jacket", hair="bun", fem=True, old=1, tall=.89, seed=65),
}
CLIPS = {
    "bagsmith_stitch": ("bagsmith", stitch, 64, 9, 16), "bagwife_buff": ("bagwife", buff, 48, 10, 16), "chooser_weigh": ("chooser", weighup, 40, 7, 16),
    "firstgrader_try": ("firstgrader", try_on, 48, 8, 16), "nana_fond": ("nana", fond, 40, 6, 16),
}


def draw(): outside(); shell(); bags(); tools()
