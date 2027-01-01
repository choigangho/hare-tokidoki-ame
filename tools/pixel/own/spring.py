"""돌담 밑의 샘물과 작은 돌부처(QuietSpring.gd)의 그림과 사람. 물은 옛 우물 대신 비탈 집들이 함께 쓰던 것이라 다들 들러 간다.
이름은 sp_ 로 시작한다. 한 눈금이 1/32 m."""
import numpy as np
from people import C, S_, V, keys
from brush import Canvas
from own.family import poly, S


def things():
    c = Canvas(64, 48, "s2", 1900, scale=S); d = c.d      # 젖은 판돌 바닥
    for j, (y, h) in enumerate(((0, 15), (15, 17), (32, 16))):
        x = (-9, -2, -14)[j]
        while x < 64:
            w = d.uniform(15, 25); c.rect(x + .4, y + .4, w - .8, h - .8, d.choice(["s2", "s2", "s3"])); c.rect(x + .4, y + .4, w - .8, .5, "s4"); c.rect(x + .4, y + h - .9, w - .8, .5, "s1"); c.shift(x + 2, y + 3, w * .5, h * .4, 1); x += w
    for _ in range(26): x, y = d.uniform(0, 60), d.choice([0, 15, 32]) + d.uniform(-.8, .8); c.rect(x, y, d.uniform(1, 3.4), d.uniform(.5, 1.2), d.choice(["g1", "g2", "g2", "g3"]))
    c.save("sp_floor", .7)
    c = Canvas(48, 20, "s4", 1901, scale=S); c.fade(0, 0, 48, 20, -1, 0, .9); c.specks(0, 0, 48, 20, 80, -1); c.specks(0, 0, 48, 20, 50, 1); c.rect(0, 0, 48, .6, "s5")      # 화강암 물통
    for _ in range(30): x = c.d.uniform(0, 46); h = c.d.expovariate(.42); c.rect(x, 20 - h, c.d.uniform(.8, 2.6), h, c.d.choice(["g1", "g2", "g2", "g3"]))
    for _ in range(12): x = c.d.uniform(0, 46); c.rect(x, 0, c.d.uniform(1, 3), c.d.uniform(.5, 1.6), c.d.choice(["g2", "g3"]))
    c.drips(0, .6, 48, 12, 14, -1); c.save("sp_stone", .9)
    c = Canvas(48, 24, "b2", 1902, scale=S); c.fade(0, 0, 48, 24, 1, .5, 0, True)      # 물낯: 떨어지는 데서 퍼지는 고리
    for r in (2.2, 4.2, 6.8, 9.8): c.ring(24, 17, r, "b4", None, None, .35)
    for _ in range(20): x, y = c.d.uniform(0, 42), c.d.uniform(0, 23); c.rect(x, y, c.d.uniform(2, 6), .3, c.d.choice(["b4", "b5", "o5"]))
    c.save("sp_water", .3)
    c = Canvas(3, 24, "b5", 1903, scale=S); c.g[:] = 40; [c.rect(x, 0, .4, 24, k) for x, k in ((.3, "b4"), (1.2, "s6"), (2.2, "b4"))]; [c.rect(c.d.uniform(0, 2.4), c.d.uniform(0, 22), .4, 1.6, "s6", 90) for _ in range(14)]; c.save("sp_fall", .2)
    c = Canvas(64, 32, "w2", 1904, scale=S); d = c.d      # 삼나무 너와
    for j in range(4):
        y = j * 8; x = -d.uniform(0, 5)
        while x < 64: w = d.uniform(3, 7); k = d.choice(["w2", "w2", "w3", "s3"]); c.rect(x, y, w - .3, 8, k); c.rect(x, y + 7.2, w - .3, .8, "w1"); c.rect(x, y, .3, 8, "w1"); c.shift(x + 1, y + 1, .4, 5, -1); x += w
    for _ in range(40): x, y = d.uniform(0, 62), d.randrange(4) * 8 + d.uniform(5, 8); c.rect(x, y, d.uniform(1, 3), d.uniform(.5, 1.5), d.choice(["g1", "g2", "g3"]))
    c.save("sp_shake", .8)
    c = Canvas(14, 34, "w4", 1905, scale=S); c.edge(0, 0, 14, 34, "w5", "w2", .6); [c.shift(x, 1, .4, 32, -1) for x in (3.2, 6.1, 10.4)]; c.text("坂の水", 7, 14, 7.6, "k1", down=True); c.text("のめます", 7, 29.4, 2.5, "k2"); c.drips(0, .6, 14, 6, 18, -1); c.save("sp_sign", .5)
    c = Canvas(13, 11, "s6", 1906, scale=S); c.edge(0, 0, 13, 11, "s6", "s4", .3); [c.text(t, 6.5, 2.1 + i * 2.2, 1.55, k) for i, (t, k) in enumerate((("トマト", "r3"), ("かえりに", "k2"), ("とりにきます", "k2"), ("浅瀬", "b2")))]; c.ring(11.2, 2, .9, "r3", "r4"); c.save("sp_note", .2)
    c = Canvas(6, 13, None, 1907, scale=S); poly(c, [(1.6, 0), (4.4, 0), (4.4, 3.4), (1.6, 3.4)], "s6"); poly(c, [(.3, 3), (3.1, 3), (3.1, 7.4), (.3, 7.4)], "s5"); poly(c, [(2.8, 6.4), (5.7, 6.4), (5.7, 12.6), (2.8, 12.6)], "s6"); c.save("sp_shide", .2)
    c = Canvas(16, 4, "o3", 1908, scale=S); [c.line(x, 4, x + 2.6, 0, "w2", None, .5) for x in np.arange(-3, 16, 2)]; [c.line(x + .8, 4, x + 3.4, 0, "o4", None, .4) for x in np.arange(-3, 16, 2)]; c.save("sp_rope", .3)
    c = Canvas(20, 16, "r3", 1909, scale=S); c.fade(0, 0, 20, 16, -1, 0, .8); [c.shift(x, 0, .6, 16, -1) for x in (3, 8, 12, 17)]; c.rect(0, .0, 20, .8, "r4"); c.save("sp_bib", .5)
    c = Canvas(16, 16, None, 1910, scale=S)      # 돌부처의 얼굴: 감은 눈과 작은 입
    for s in (-1, 1): c.line(8 + s * 1.4, 7.6, 8 + s * 2.6, 8.1, "s1", None, .45); c.line(8 + s * 2.6, 8.1, 8 + s * 3.9, 7.5, "s1", None, .45); c.line(8 + s * 1.2, 5.6, 8 + s * 4, 5.2, "s2", None, .4); c.ring(8 + s * 4.1, 10.2, .8, "r4", "r4")
    c.line(8, 7.4, 7.7, 9.8, "s2", None, .4); c.line(6.8, 11.6, 9.2, 11.6, "s1", None, .45); c.save("sp_face", .1)
    for n, (a, b, e) in enumerate((("v3", "v4", "v5"), ("v2", "v3", "s6"))):      # 붓꽃: 칼 같은 잎과 늘어진 꽃잎
        c = Canvas(22, 34, None, 1911 + n, scale=S); d = c.d
        for i in range(11): x = 11 + d.gauss(0, 2.6); q = d.gauss(0, 4.6); h = d.uniform(13, 27); poly(c, [(x - .75, 34), (x + .75, 34), (x + q * .55 + .55, 34 - h * .6), (x + q, 34 - h), (x + q * .5 - .55, 34 - h * .6)], ("g2", "g3", "g3", "g4")[i % 4])
        for x, y in ((6.4, 8.6), (12.6, 4.6), (16.6, 11.4))[:3 - n]:
            c.line(11, 32, x, y, "g3", None, .6); poly(c, [(x, y), (x - 3.6, y + .4), (x - 3.8, y + 3.8), (x - 1.6, y + 2.6)], a); poly(c, [(x, y), (x + 3.6, y + .4), (x + 3.8, y + 3.8), (x + 1.6, y + 2.6)], a); poly(c, [(x - 1.3, y), (x + 1.3, y), (x + 1.2, y + 4.6), (x - 1.2, y + 4.6)], b); poly(c, [(x - 1.3, y + .4), (x - 1.5, y - 3.4), (x, y - 2), (x + 1.5, y - 3.4), (x + 1.3, y + .4)], b); c.rect(x - .35, y + .6, .7, 2.2, "o5"); c.rect(x - 2.9, y + .8, 1.4, .4, e)
        c.save(f"sp_iris{n}", .2)
    c = Canvas(7, 5, None, 1913, scale=S); c.ring(3.5, 2.6, 1.5, "r3", "r3"); c.rect(2.4, 1.6, 2, .6, "r4"); [c.line(3.5 + s * 1.2, 2.6 + k, 3.5 + s * 3, 3.4 + k, "r2", None, .3) for s in (-1, 1) for k in (0, .7)]; [c.ring(3.5 + s * 2.3, 1.2, .55, "r4", "r4") for s in (-1, 1)]; c.save("sp_crab", .1)      # 물가의 작은 게


# --- 사람
KIT = dict(tin="b9b4a4", stick="8a6238", wet="a8c4c8", bag="2c3650", bagl="d8d4c8", bead="6a3a2a")
def drink_(t):
    """국자로 물을 떠 왼손에 붓고, 한 번 더 떠서 마신다. 어깨에는 운동 가방"""
    a = keys(t, (0, 1), (.10, 1), (.18, 0), (.30, 0), (.38, 1), (.46, 1), (.58, 0), (1, 0)) if t < .97 else keys(t, (.97, 0), (1, 1)); r = keys(t, (0, 0), (.18, 0), (.22, 1), (.29, 1), (.34, 0), (1, 0)); m = keys(t, (0, 0), (.46, 0), (.58, 1), (.82, 1), (.93, 0), (1, 0)); b = S_(t, 10) * .004 * m
    R = V(.15, .86, .30) * 1.; R = R + V(.0, -.16, .12) * a + V(-.02, .10, .0) * r + V(-.04, .50, -.12) * m + V(0, b, 0)
    def ladle(f, ends, face):
        h = ends[1][0]; e = h + V(-.12, -.05 - .10 * a + .03 * m, .16 - .18 * m + .06 * a); g = h + V(.07, .05, -.10); f.limb(g, e, .008, .008, "stick"); f.stack(e - V(0, .045, 0), e + V(0, .035, 0), [(0, .046, .046), (1, .052, .052)], "tin", push=.02)
        if r > .5: f.limb(e + V(-.03, 0, .01), e + V(-.05, -.16, .01), .010, .006, "wet")
    def bag(f, ends, face): f.stack(V(-.22, .74, -.10), V(-.22, .94, -.10), [(0, .05, .12), (.15, .075, .16), (.5, .08, .17), (.85, .07, .16), (1, .03, .13)], "bag", .0, 10, push=.0); f.limb(V(-.20, .96, .05), V(.07, 1.36, .03), .014, .014, "bagl")
    return dict(hip=(0, .905, -.04), lean=.16 + .20 * a + .06 * r - .14 * m, nod=.16 + .12 * a - .26 * m, look=.0, feet=((-.11, .075, .06), (.12, .075, -.06)), hands=((-.10 - .06 * m, .84 - .06 * r - .02 * m, .30 - .06 * m), tuple(R)), hold=[ladle, bag], blink=.60 < t < .80 or .2 < t < .22, mouth=1 if m > .8 else 0)
def pray_(t):
    """쪼그려 앉아 두 손을 모은다. 잠깐 고개를 들어 돌부처를 보고 옷깃을 매만져 준다"""
    g = keys(t, (0, 0), (.56, 0), (.64, 1), (.84, 1), (.93, 0)); q = S_(t, 2) * .006 * (1 - g); w = S_(t, 8) * .02 * g
    return dict(sit=1, hip=(0, .25, -.14), feet=((-.13, .07, .10), (.13, .07, .12)), lean=.30 + .12 * g, nod=.34 * (1 - g) - .04 * g, look=0, hands=((-.058 + .0 * g, .70 + q - .14 * g, .30 - .05 * g), (.058 + .07 * g + w, .70 + q + .08 * g, .30 + .21 * g)),
                reach={} if g > .6 else {i: (1 - g, (s * .058, .69 + q, .29), (s * .5, -1, .0), (-s, 0, 0), (0, .1, -1), .06) for i, s in enumerate((-1, 1))}, blink=.06 < t < .54 or .74 < t < .76, mouth=0)
CAST = {
    "sp_boy": dict(colors=C("c98e68", "241e20", "e9e6da", "dcd8ca", "2a2628", hat="26345a", **KIT), top="shirt", low="pants", hat="cap", hair="short", tall=.97, fat=.92, sleeve="short", seed=1920),
    "sp_gran": dict(colors=C("d8aa8a", "c8c4bc", "7a6a86", "4a4450", "5a4438", over="c9c2ae", trim="b4ac98", **KIT), top="shirt", low="pants", over="apron", hair="bun", fem=True, old=1, tall=.90, fat=1.05, hunch=.05, sleeve="long", seed=1921)}
CLIPS = {"sp_boy_drink": ("sp_boy", drink_, 60, 6, 16), "sp_gran_pray": ("sp_gran", pray_, 48, 5, 16)}


def draw(): things()
