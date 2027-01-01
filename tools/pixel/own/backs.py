"""육교 밑의 두 뒷벽(QuietBacks.gd)의 그림과 사람: 오락실 流星 의 뒤는 벽만 한 핀볼 기계, 붕어빵집의 뒤는 활짝 벌린 커다란 무쇠 틀.
이름은 pb_ 로 시작한다. 한 눈금이 1/32 m."""
import numpy as np
from people import C, S_, V, keys
from brush import CLEAR, Canvas, STEP
from own.family import S


def star(c, x, y, r, k, glow=None, turn=-np.pi / 2, n=5, inner=.42):
    yy, xx = np.mgrid[0:c.a.shape[0], 0:c.a.shape[1]]; X, Y = xx / c.s - x, yy / c.s - y
    a = (np.arctan2(Y, X) - turn) % (2 * np.pi / n); a = np.minimum(a, 2 * np.pi / n - a); w = np.pi / n
    # 두 꼭짓점을 잇는 변
    px, py = r, 0; qx, qy = r * inner * np.cos(w), r * inner * np.sin(w); R = np.hypot(X, Y); ex, ey = R * np.cos(a), R * np.sin(a)
    m = (qx - px) * (ey - py) - (qy - py) * (ex - px) > 0
    c.a[m] = STEP[k]
    if glow: c.g[m] = glow


def things():
    # 놀이판: 밤하늘에서 별똥별이 바닷가 마을로 떨어진다
    c = Canvas(174, 106, "b0", 2100, scale=S); d = c.d
    c.rect(0, 40, 174, 66, "b1"); c.fade(0, 26, 174, 14, 1, 0, 1); c.rect(0, 74, 174, 32, "v2"); c.fade(0, 66, 174, 8, 1, 0, 1); c.rect(0, 88, 174, 18, "v3"); c.fade(0, 80, 174, 8, 1, 0, 1)
    for _ in range(190): x, y = d.uniform(0, 172), d.uniform(0, 80); q = d.choice((.34, .34, .5, .8)); c.rect(x, y, q, q, d.choice(("s6", "b5", "o5")), 130)
    for i, k in enumerate(("r3", "o3", "o5", "b4")):      # 꼬리
        for j in range(150): t = j / 149; x = 128 - 112 * t; y = 24 + 34 * t * t + (i - 1.5) * (4.4 + 4.6 * t); c.rect(x, y - (2.2 + 2.2 * t) / 2, 1.2, 2.2 + 2.2 * t, k, 70 if t < .5 else 30)
    c.ring(130, 24, 12.5, "o5", "o5", 150); star(c, 130, 24, 18, "s6", 190); star(c, 130, 24, 11, "o5", 160)
    for P in (((20, 12), (33, 17), (40, 9), (55, 14), (62, 24)), ((72, 8), (80, 20), (94, 16), (101, 27)), ((22, 66), (34, 72), (46, 63), (42, 52))):
        for a, b in zip(P, P[1:]): c.line(*a, *b, "b4", 60, .34)
        for x, y in P: star(c, x, y, 2.3, "o5", 170)
    for x, y, r, t, k in ((52, 42, 11, "100", "r3"), (86, 34, 11, "300", "o3"), (118, 50, 11, "100", "r3")): c.ring(x, y, r + 3, "s6", None, 80, .7); c.ring(x, y, r + 1.4, k, None, 60, 1.); c.text(t, x, y + r + 6, 3.4, "s6", 120)
    for i in range(5):      # 부채꼴 과녁과 화살
        x = 64 + i * 11.5; c.rect(x - 3.4, 66, 6.8, 3.6, "o4", 120); c.text("りゅうせい"[i], x, 67.9, 3, "k1"); [c.rect(x - 1.8 + q * .36, 72 - q * .7 + 2, 3.6 - q * .72, .7, "r4", 120) for q in range(5)]
    hill = 92 - 5 * np.sin(np.arange(174) / 21.) - 3 * np.sin(np.arange(174) / 7.7)
    for x in range(174): c.rect(x, hill[x], 1.1, 106, "v0")
    for _ in range(40):
        x = d.uniform(2, 166); y = hill[int(x)] + d.uniform(-1, 7); w = d.uniform(4, 8); c.rect(x, y, w, 6, "v1"); [c.rect(x - 1 + q * .5, y - q * .6, w + 2 - q, .7, "r1") for q in range(4)]; [c.rect(x + 1 + q * 2.2, y + 1.6, 1.2, 1.4, "o5", 150) for q in range(int(w / 2.4)) if d.random() < .7]
    for x in (34, 84, 134): c.text("2倍" if x != 84 else "もう一回", x, 99, 4.4, "o5", 110)
    c.edge(0, 0, 174, 106, "o3", "o2", 1.1); c.save("pb_field", .3)
    # 머리판: 이름과 점수
    c = Canvas(182, 64, "b1", 2101, scale=S); d = c.d; c.fade(0, 0, 182, 40, -1, .9, 0); c.rect(0, 50, 182, 14, "v2"); c.fade(0, 42, 182, 8, 1, 0, 1); c.g[:] = 46
    for _ in range(110): x, y = d.uniform(0, 180), d.uniform(0, 44); c.rect(x, y, .5, .5, "s6", 170)
    for i, k in enumerate(("r3", "r4", "o4", "o5")):
        for j in range(170): t = j / 169; x = 36 + 146 * t; y = 24 - 13 * t + (i - 1.5) * (4.6 + 3 * t); c.rect(x, y, 1.2, 3.4 + 2.6 * t, k, 120)
    star(c, 30, 25, 21, "k1"); star(c, 30, 25, 19.4, "s6", 230); star(c, 30, 25, 12, "o5", 210)
    c.text("流星", 98, 24, 38, "s6", 235, under="k0", bold=2); c.text("りゅうせい", 157, 15, 7, "s6", 220, under="k0", bold=1); c.text("げえむ", 157, 29, 11, "o5", 220, under="k0", bold=1)
    c.slab(40, 46, 102, 15, "k1", "o3", "o2"); [c.slab(44.5 + i * 16, 48.3, 13.4, 10.4, "k2", "k3", "k0") or c.text(q, 51.2 + i * 16, 53.5, 9, "o5", 210) for i, q in enumerate("027500")]
    for i, t in enumerate(("一人", "二人")): c.slab(9 + i * 15, 48.5, 12.5, 10, "r2" if i else "r3", "r4", "r1"); c.text(t, 15.2 + i * 15, 53.6, 4.6, "s6", 160)
    c.text("玉", 150, 53.5, 6, "s6", 160); [c.ring(158 + i * 7, 53.5, 2.5, "s5", "s6" if i < 2 else "k2", 150 if i < 2 else 0) for i in range(3)]; c.edge(0, 0, 182, 64, "o4", "o2", 1.3); c.save("pb_head", .3)
    c = Canvas(18, 18, None, 2102, scale=S); c.ring(9, 9, 8.6, "s6", "r3", 120, 1.4); star(c, 9, 9, 6.6, "o5", 200); c.save("pb_cap", .2)
    c = Canvas(64, 32, "b2", 2103, scale=S); d = c.d; [c.shift(d.uniform(0, 60), d.uniform(0, 31), d.uniform(3, 16), .4, d.choice((-1, 1))) for _ in range(40)]; [star(c, x, y, r, "o4", 20) for x, y, r in ((12, 9, 4), (36, 22, 5.6), (54, 7, 3))]; c.drips(0, 0, 64, 9, 18, -1); c.save("pb_side", .35)
    c = Canvas(64, 16, "r3", 2104, scale=S); d = c.d; c.rect(0, 0, 64, 1, "r4"); c.rect(0, 14.6, 64, 1.4, "r1"); [c.shift(d.uniform(0, 60), d.uniform(0, 15), d.uniform(2, 12), .4, -1) for _ in range(20)]; c.save("pb_red", .35)
    # 동전 넣는 문
    c = Canvas(36, 46, "s3", 2105, scale=S); d = c.d; c.edge(0, 0, 36, 46, "s5", "s1", .8); c.edge(2, 2, 32, 42, "s1", "s4", .4)
    for i in (0, 1): x = 5 + i * 14; c.slab(x, 6, 11, 15, "k2", "s4", "k0"); c.rect(x + 5, 8, 1, 6, "k0"); c.rect(x + 2.4, 16, 6.2, 3.4, "r3", 130); c.text("10円", x + 5.5, 17.8, 2.3, "s6", 180)
    c.slab(8, 27, 20, 9, "k1", "s4", "s2"); c.text("かえし口", 18, 39.6, 3, "k1"); c.ring(31, 24, 1.3, "o4", "o3"); c.text("一回 三ツ玉", 18, 3.9, 2.6, "k1"); c.save("pb_coin", .4)
    # 고치는 칸의 안벽: 부품 상자, 전선, 연장
    c = Canvas(112, 62, "w2", 2106, scale=S); d = c.d; [c.rect(0, y, 112, .4, "w1") for y in range(0, 62, 7)]
    for j in range(4):
        for i in range(8): x, y = 2 + i * 6.2, 3 + j * 6.4; c.slab(x, y, 5.6, 5.4, d.choice(("s3", "b3", "s4", "o2")), "s5", "s1"); c.rect(x + 1.2, y + 1, 3.2, 1.4, "s6"); c.rect(x + 2, y + 3.6, 1.6, .6, "k1")
    for i, h in enumerate((9, 11, 8, 12, 7, 10, 9, 13, 8)): x = 56 + i * 5.6; c.rect(x, 4, .9, h, "s5"); c.rect(x - .7, 4 + h * .5, 2.3, h * .5, d.choice(("r3", "o3", "b3", "w4"))); c.rect(x - .3, 3, 1.5, 1, "k1")
    for k, x in zip(("r3", "o4", "b4", "g3", "s5"), range(58, 108, 9)): [c.ring(x + 3, 24, r, k, None, None, .5) for r in (3.6, 2.9, 2.2)]
    c.rect(0, 30, 112, 1.4, "w5"); c.rect(0, 31.4, 112, 1, "w0")
    for i in range(5): x = 3 + i * 21; c.slab(x, 34, 17, 15, "k2", "s3", "k0"); c.rect(x + 1.6, 35.6, 13.8, 10.4, ("b1", "t1", "b1", "v1", "b1")[i], 90); [c.rect(x + 2.4 + d.randint(0, 11), 36.6 + d.randint(0, 8), 1, 1, d.choice(("o5", "g5", "r4", "s6", "b5")), 200) for _ in range(16)]
    c.rect(0, 49.4, 112, 1.2, "w5"); [c.rect(d.uniform(0, 108), d.uniform(51, 60), d.uniform(2, 5), d.uniform(1, 4), d.choice(("k2", "s3", "r2", "b2"))) for _ in range(44)]; c.save("pb_parts", .35)
    # --- 붕어빵 틀
    c = Canvas(64, 64, "k3", 2110, scale=S); d = c.d; c.specks(0, 0, 64, 64, 220, 1); c.specks(0, 0, 64, 64, 160, -1); [c.rect(d.uniform(0, 62), d.uniform(0, 62), d.uniform(.5, 2.4), d.uniform(.3, 1.6), d.choice(("s1", "r1", "s1", "s2", "k2"))) for _ in range(90)]; c.save("pb_iron", .5)
    c = Canvas(128, 80, "o3", 2111, scale=S); d = c.d      # 구워진 붕어빵 한 마리. 주둥이가 왼쪽
    c.fade(0, 0, 128, 26, -1, .9, 0); c.fade(0, 54, 128, 26, -1, 0, 1); c.fade(96, 0, 32, 80, -1, 0, .8, True)
    for i in range(13):
        for j in range(-6, 7):
            x = 41 + i * 5.2; y = 37 + j * 5.6 + (i % 2) * 2.8
            for q in range(22): a = -1.45 + 2.9 * q / 21; c.rect(x - 2.6 + 3.4 * np.cos(a), y + 3. * np.sin(a), .8, .8, "w3"); c.rect(x - 3.5 + 3.4 * np.cos(a), y + 3. * np.sin(a), .6, .6, "o4")
    for q in range(60): a = -1.2 + 2.4 * q / 59; c.rect(30 + 8 * np.cos(a), 37 + 23 * np.sin(a), 1.5, 1.5, "w2"); c.rect(28.6 + 8 * np.cos(a), 37 + 23 * np.sin(a), 1, 1.2, "o5")      # 아가미
    c.ring(20, 27, 5.4, "w2", "o4", None, 1.4); c.ring(20, 27, 2.4, "w1", "w1"); c.rect(18.6, 25.2, 1.2, 1.2, "o5"); [c.rect(2 + q * .5, 41 + 3 * np.sin(q / 9.), .9, 1.1, "w2") for q in range(20)]
    for i in range(9): a = -.6 + 1.2 * i / 8; c.line(97, 37 + i * .9 - 4, 127, 37 + 42 * np.sin(a), "w3", None, .9); c.line(97, 36 + i * .9 - 4, 127, 36 + 42 * np.sin(a), "o5", None, .5)
    for i in range(6): c.line(44 + i * 4, 50 - i * .6, 52 + i * 3.4, 60 - i * .9, "w2", None, .9)
    for _ in range(70): c.shift(d.uniform(0, 124), d.uniform(0, 76), d.uniform(1, 6), d.uniform(.5, 3), d.choice((-1, -1, 1)))
    c.save("pb_tai", .5)
    c = Canvas(48, 24, "o3", 2112, scale=S); d = c.d; [c.rect(x, 0, .9, 24, "w3") or c.rect(x + .9, 0, .6, 24, "o5") for x in np.arange(1, 48, 4.)]; c.save("pb_fin", .5)
    c = Canvas(138, 66, "s5", 2113, scale=S); d = c.d      # 팥 삶는 부엌의 안벽: 흰 타일, 국자, 콩 단지
    [c.rect(x, 0, .34, 66, "s3") for x in np.arange(0, 138, 4.6)]; [c.rect(0, y, 138, .34, "s3") for y in np.arange(0, 66, 4.6)]; c.fade(0, 0, 138, 22, -1, 1, 0)
    c.rect(3, 9, 62, .7, "k2")
    for i in range(11): x = 6 + i * 5.4; h = d.uniform(8, 14); c.rect(x, 9, .7, h, d.choice(("s3", "w4"))); c.ring(x + .3, 9 + h + 1.2, d.uniform(1.4, 2.4), "s2", d.choice(("s4", "w3", "o3")), None, .5)
    for y in (16, 31): c.rect(70, y, 64, 1.3, "w4"); c.rect(70, y + 1.3, 64, .8, "w1")
    for j, y in enumerate((16, 31)):
        for i in range(8): x = 71.5 + i * 7.8; h = 8.6; c.slab(x, y - h, 6, h, "b5", "s6", "b3"); c.rect(x + .7, y - h * d.uniform(.5, .8), 4.6, h * .5, ("r1", "r2", "s6", "o4", "r1", "r2", "w2", "r1")[(i + j * 3) % 8]); c.rect(x + .5, y - h - 1, 5, 1.2, "r3"); c.rect(x + 1.4, y - 3.6, 3.2, 1.8, "s6")
    c.slab(8, 29, 24, 17, "s6", "o4", "w3"); c.text("七月", 20, 33, 4, "r3"); [c.rect(10.5 + i * 2.8, 37 + j * 2, 1.6, 1, "k2" if i else "r3") for i in range(7) for j in range(4)]
    c.slab(38, 27, 24, 21, "o5", "s6", "o3"); c.text("小豆", 50, 32.4, 6, "r2"); c.text("しお ひとつまみ", 50, 39, 2.7, "k2"); c.text("あわてない", 50, 43.6, 2.9, "r3"); c.save("pb_kitchen", .35)
    c = Canvas(24, 24, None, 2114, scale=S); d = c.d; c.ring(12, 12, 11.6, "r1", "r1"); [c.ring(12 + 10.6 * np.sqrt(u) * np.cos(a), 12 + 10.6 * np.sqrt(u) * np.sin(a), .75, "r1", d.choice(("r2", "r3", "r2", "v2"))) for u, a in [(d.random(), d.uniform(0, 6.3)) for _ in range(150)]]; c.save("pb_bean", .2)
    c = Canvas(20, 26, "w5", 2115, scale=S); [c.rect(0, y, 20, .34, "w4") for y in np.arange(0, 26, 1.)]; c.fade(0, 0, 20, 26, -1, 0, .7); c.text("小豆", 10, 9, 6.4, "r2"); c.text("十勝", 10, 17.4, 4, "k2"); c.ring(10, 22.6, 1.8, "r2"); c.save("pb_sack", .5)
    c = Canvas(64, 17, "k1", 2116, scale=S); c.edge(0, 0, 64, 17, "o3", "o2", .7); c.text("みなと あん炊き場", 32, 8.6, 6.4, "o5", 90); c.save("pb_sign", .4)


KIT = dict(wood="9a6c3c", iron="8a8c88", red="a23f2b", copper="b0683a", wire="c8ccc6")
def fix_(t):
    """작업대 뒤에 앉아 드라이버로 판을 조이고, 가끔 들어 올려 비춰 본다"""
    u = keys(t, (0, 0), (.56, 0), (.66, 1), (.84, 1), (.94, 0)); q = S_(t, 12) * (1 - u)
    def set_(f, ends, face):
        m = V(.0, .93 + .20 * u, .36 - .04 * u); f.stack(m - V(.0, .02, 0), m + V(0, .02 + .06 * u, .02), [(0, .15, .09), (1, .15, .09)], "red", .0, 4, push=.0)
        h = ends[1][0]; f.limb(h, h + V(-.06, -.09 * (1 - u) + .02, .05), .012, .006, "iron")
    return dict(sit=1, hip=(0, .52, -.06), lean=.22 - .12 * u, nod=.40 - .26 * u, look=.05, feet=((-.13, .075, .20), (.13, .075, .16)), hands=((-.17, .93 + .20 * u, .32), (.13, 1.0 + .17 * u + .01 * q, .30 + .02 * q)), hold=[set_], blink=.30 < t < .33 or .70 < t < .72, mouth=1 if .68 < t < .76 else 0)
def pull_(t):
    """손잡이를 힘껏 당겼다가 놓고, 공이 올라가는 것을 올려다본다"""
    a = keys(t, (0, 0), (.06, 0), (.34, 1), (.44, 1), (.46, 0), (1, 0)); g = keys(t, (0, 0), (.45, 0), (.50, 1), (.90, 1), (1, 0)); q = S_(t, 7) * g
    return dict(hip=(0, .86, -.05 - .10 * a), lean=.20 - .26 * a - .10 * g, nod=.05 - .42 * g, look=.10 * S_(t, 2) * g, feet=((-.13, .075, .10), (.14, .075, -.16)), hands=((-.05 - .17 * g, .98 + .16 * g + .05 * max(0, q), .46 - .24 * a - .10 * g), (.06 + .15 * g, .97 + .15 * g + .05 * max(0, -q), .46 - .24 * a - .10 * g)), blink=.20 < t < .23, mouth=2 if .48 < t < .70 else 0)
def stir_(t):
    """긴 나무 주걱으로 팥 솥을 바닥까지 천천히 젓는다. 한 번 떠서 들여다본다"""
    u = keys(t, (0, 0), (.62, 0), (.72, 1), (.86, 1), (.95, 0)); a = 2 * np.pi * 4 * t; x, z = .11 * np.cos(a) * (1 - u), .07 * np.sin(a) * (1 - u)
    def paddle(f, ends, face):
        h0, h1 = ends[0][0], ends[1][0]; b = V(x * 1.5, .66 + .36 * u, .50 + z); f.limb(h0 + (h0 - b) * .25, b, .014, .014, "wood"); f.stack(b - V(0, .09, 0), b + V(0, .05, 0), [(0, .05, .014), (1, .03, .014)], "wood", push=.01)
    return dict(hip=(x * .2, .86, 0), lean=.22 - .10 * u + z * .5, nod=.34, look=.3 * x, feet=((-.11, .075, .02), (.12, .075, -.04)), hands=((-.07 + x, 1.16 + .10 * u, .26 + z), (.07 + x, .99 + .16 * u, .34 + z)), hold=[paddle], blink=.25 < t < .28 or .78 < t < .80, mouth=1 if .74 < t < .84 else 0)
CAST = {
    "pb_fixer": dict(colors=C("cb9a74", "3a3432", "5c6c78", "3c444c", "2e2a28", over="46545e", trim="36424c", **KIT), top="shirt", low="pants", hair="short", tall=1.0, fat=1.05, sleeve="roll", glasses="2e2a28", seed=2130),
    "pb_boy": dict(colors=C("dfaa84", "1f1a1a", "4f7f8c", "6a5a3c", "e8e4da", hat="9a3a2c", **KIT), top="tee", low="pants", hair="short", hat="cap", tall=.80, fat=.92, head=1.05, sleeve="short", seed=2131),
    "pb_gran": dict(colors=C("d2a07c", "aaa69e", "b9a9b4", "4a4250", "5a4636", over="e6e2d6", trim="cfcabc", hat="e6e2d6", **KIT), top="shirt", low="skirt", over="apron", hat="scarf", hair="bun", fem=True, old=1, tall=.92, fat=1.10, sleeve="roll", seed=2132)}
CLIPS = {"pb_fixer_fix": ("pb_fixer", fix_, 48, 7, 16), "pb_boy_pull": ("pb_boy", pull_, 48, 9, 16), "pb_gran_stir": ("pb_gran", stir_, 48, 8, 16)}


def draw(): things()
