"""라멘집 상 위의 것(Meal.gd, Bowl.gd)과 점원·주방장의 손일. 코앞에서 보는 그림이라 1 m 에 512점으로 찍는다. 내 손은 hand3d.py."""
import ctypes, functools, math

import numpy as np
from PIL import Image
import figure, people
from brush import ART, HUSH, SIZES, Canvas
from figure import Clay, lib, unit
from people import V, C, S_, keys

PPM = 512
X, Y, Z = V(1, 0, 0), V(0, 1, 0), V(0, 0, 1)


# ---- 그릇과 먹을 것. 한 점이 1/512 m 다. 색은 몇 단으로만 나눈다
RNG = np.random.default_rng(90)


def blot(h, w, k, seed):
    """부드러운 얼룩 0~1"""
    y, x = np.mgrid[0:h, 0:w]; return people.noise(x / k + seed * 7.1, y / k + seed * 3.7)


def put(name, rgb, alpha=None, ppm=PPM):
    a = np.zeros((*rgb.shape[:2], 4), np.uint8); a[..., :3] = np.clip(rgb, 0, 255); a[..., 3] = 255 if alpha is None else np.where(alpha, 255, 0); a[..., :3][a[..., 3] == 0] = 0; Image.fromarray(a).save(ART / f"{name}.png"); SIZES[name] = ppm


def tones(v, *hexes):
    """0~1 을 몇 가지 색으로 끊는다"""
    c = np.array([[int(h[i:i + 2], 16) for i in (0, 2, 4)] for h in hexes], float); return c[np.clip((v * len(hexes)).astype(int), 0, len(hexes) - 1)]


def grid(h, w): y, x = np.mgrid[0:h, 0:w]; return x + .5, y + .5


def food():
    n = lambda h, w: RNG.random((h, w)) - .5
    # 면: 가로가 둘레, 세로가 길이
    x, y = grid(96, 8); put("me_noodle", tones(.55 + .30 * np.sin(x / 8 * math.tau) + .22 * n(96, 8) + .25 * (blot(96, 8, 9, 1) - .5), "b98a3e", "cf9f4c", "e0b560", "ecc978", "f5dc98"))
    x, y = grid(64, 8); put("me_sprout", tones(.6 + .3 * np.sin(x / 8 * math.tau) + .2 * n(64, 8), "b9b08c", "d6cfae", "ebe6cf", "f6f2e2"))
    # 차슈: 둥글게 만 삼겹. 살과 비계가 소용돌이치고 겉은 조려져 검붉다
    N = 34; x, y = grid(N, N); x = (x / N * 2 - 1); y = (y / N * 2 - 1); r = np.hypot(x, y * 1.06); a = np.arctan2(y, x); w = r + .07 * np.sin(a * 3 + 1) + .05 * np.sin(a * 5); s = (w * 2.35 - a / math.tau) % 1; fat = (s < .30) & (w > .16) | (w < .10)
    meat = tones(.5 + .5 * n(N, N) + .5 * (blot(N, N, 4, 3) - .5), "8a4a30", "a05c3c", "b06d48", "bf7f58"); lard = tones(.55 + .5 * n(N, N), "d8b48a", "e6c8a0", "f0dab8"); c = np.where(fat[..., None], lard, meat); c = np.where((r > .86)[..., None], tones(.5 + .8 * n(N, N), "4a2416", "5e2f1c", "743c22"), c); c = np.where(((r > .72) & (r <= .86) & ~fat)[..., None], c * .84, c); put("me_pork", c, r < .985)
    x, y = grid(4, 90); put("me_rind", tones(.5 + .8 * n(4, 90) - y / 12, "3e1e12", "552a18", "6c3820", "8a4c2c"))
    # 반숙 달걀: 간장이 밴 겉, 흰자, 흐를 듯한 노른자
    x, y = grid(26, 20); u, v = x / 20 * 2 - 1, y / 26 * 2 - 1; r = np.hypot(u, v); k = np.hypot(u * 1.55, (v - .10) * 1.72); c = tones(.6 + .3 * n(26, 20), "e6ddc6", "f2ecda", "faf6ea"); c = np.where((r > .88)[..., None], np.array((196, 142, 84.)), c); yolk = tones(1 - k * .75 + .16 * n(26, 20), "d8791c", "e88c20", "f2a22c", "f8b840"); c = np.where((k < 1)[..., None], yolk, c); c = np.where(((k < .5) & (u < -.05) & (v < .02))[..., None], np.array((255, 214, 120.)), c); put("me_egg", c, r < .99)
    x, y = grid(16, 40); put("me_shell", tones(.55 + .25 * np.sin(x / 40 * math.tau) + .2 * n(16, 40), "a8703c", "bd8450", "cf9a64", "dcae7c"))
    # 김: 결이 비치는 검은 초록
    x, y = grid(46, 32); put("me_nori", tones(.45 + .6 * n(46, 32) * (RNG.random((46, 32)) > .5) + .8 * (blot(46, 32, 5, 5) - .5), "0c110d", "121a13", "19241a", "223022", "2c3d2a"))
    x, y = grid(34, 10); put("me_menma", tones(.55 + .22 * np.sin(x * 2.1) + .35 * n(34, 10), "8a5a26", "a47032", "ba8642", "cc9c56"))
    x, y = grid(6, 24); put("me_leek", tones(.35 + .75 * (x / 24 % 1 > .0) * blot(6, 24, 3, 7) + .2 * n(6, 24), "3f6a2c", "5c8a3a", "82a84c", "b4cc7a", "e2ead0"))
    N = 22; x, y = grid(N, N); u, v = x / N * 2 - 1, y / N * 2 - 1; r = np.hypot(u, v); a = np.arctan2(v, u); edge = .90 + .07 * np.sin(a * 11); s = (r * 1.9 - a / math.tau) % 1; c = tones(.7 + .3 * n(N, N), "e8ddd0", "f5eee4", "fffaf2"); c = np.where(((s < .30) & (r > .12) & (r < .74))[..., None], np.array((222, 112, 128.)), c); put("me_naruto", c, r < edge)
    x, y = grid(6, 6); put("me_corn", tones(.75 - .09 * y + .2 * n(6, 6), "c98a1c", "e0a42a", "f0bf3e", "fbdc70"))
    x, y = grid(24, 4); put("me_chili", tones(.5 + .6 * n(24, 4), "7c1a14", "a02a1c", "c0402a"))
    x, y = grid(20, 60); put("me_lemon", tones(.5 + .3 * n(20, 60), "d8b02c", "ecc844", "f8dc6c"))
    # 그릇: 붉은 겉에 모난 소용돌이 띠, 안은 흰 유약. 바닥에는 가게 이름과 별 하나가 있어 다 마신 사람만 본다
    W, H = 352, 44; x, y = grid(H, W); c = tones(.55 + .25 * n(H, W) + .5 * (blot(H, W, 11, 2) - .5), "7c2018", "8e281c", "a03222", "ae3e2a"); gold = lambda q: np.where(q[..., None], tones(.5 + .5 * n(H, W), "c98a34", "dca24a", "ecbe6c"), c)
    band = (y > 5) & (y < 27); c = gold(((y > 3.9) & (y < 5)) | ((y > 27) & (y < 28.1)) | ((y > 31) & (y < 32.1))); m = (x % 22).astype(int); q = (y - 7).astype(int); key = np.zeros((H, W), bool)
    for x0, y0, x1, y1 in ((1, 0, 19, 2), (17, 0, 19, 17), (5, 15, 19, 17), (5, 5, 7, 17), (5, 5, 14, 7), (12, 5, 14, 12), (9, 10, 14, 12), (1, 0, 3, 17)): key |= (m >= x0) & (m < x1) & (q >= y0) & (q < y1)
    c = gold(key & band); c = np.where((y > 38)[..., None], c * .72, c); put("me_bowl", c)
    W, H = 320, 72; x, y = grid(H, W); c = tones(.62 + .22 * n(H, W) + .4 * (blot(H, W, 14, 4) - .5), "cfc4ae", "ddd3be", "e9e1ce", "f2ecdc"); c = np.where(((y > 3) & (y < 4.2))[..., None], np.array((58, 92, 128.)), c); c = np.where(((y > 5.6) & (y < 6.4))[..., None], np.array((84, 120, 152.)), c); put("me_glaze", c)
    from PIL import ImageDraw, ImageFont; from brush import FONTS
    N = 48; x, y = grid(N, N); r = np.hypot(x - N / 2, y - N / 2); c = tones(.7 + .2 * n(N, N), "ddd3be", "e9e1ce", "f2ecdc"); blue = np.array((46, 78, 118.)); im = Image.new("L", (N, N), 0); d = ImageDraw.Draw(im); d.fontmode = "1"; f = ImageFont.truetype(str(FONTS / "ShipporiMincho-Regular-JIS.ttf"), 15)
    for ch, q in zip("満天丸", ((9, 9), (25, 9), (17, 25))): d.text(q, ch, font=f, fill=255); d.text((q[0] + 1, q[1]), ch, font=f, fill=255)
    c = np.where((np.array(im) > 0)[..., None], blue, c); c = np.where((np.abs(r - 22) < .8)[..., None], blue, c); put("me_seal", c)
    # 나무젓가락을 쪼개기 전의 물건들은 손 그림에 함께 있다. 여기서부터는 상 위에 놓는 것
    menu(); tray(); coins()
    N = 20; x, y = grid(3, 6); put("me_broth0", tones(.5 + .4 * n(3, 6), "4a200c", "5a2a10", "6c3614")); put("me_broth1", tones(.5 + .4 * n(3, 6), "9a5c28", "a86a30", "b87a3c")); put("me_broth2", tones(.5 + .4 * n(3, 6), "b08438", "c09448", "d0a85c"))


NAMES = (("醤油", "八百円"), ("味噌", "九百円"), ("塩そば", "七百円"))


def menu():
    """짚어 고르는 차림표. 나무판에 그릇 셋을 위에서 본 그림과 이름, 값"""
    k = 16; c = Canvas(11, 7.2, "w5", 771, k); d = c.d
    for i in range(7): c.shift(0, i * 1.05, 11, 1 / k, -1); [c.shift(d.uniform(0, 10), i * 1.05 + d.uniform(0, 1), d.uniform(.5, 3), 1 / k, d.choice([-1, 1])) for _ in range(16)]
    c.edge(0, 0, 11, 7.2, "w6", "w2", 2 / k); c.rect(.3, .3, 10.4, 6.6, "s6"); c.fade(.3, 4.4, 10.4, 2.5, -1, 0, .35); c.specks(.3, .3, 10.4, 6.6, 20, -1, 1); c.rect(.3, .3, 10.4, 2 / k, "r3"); c.rect(.3, 6.9 - 2 / k, 10.4, 2 / k, "r3")
    base = ("o1", "o2", "o4"); oil = ("o3", "o4", "o5")
    for i in range(3):
        X = 2.0 + i * 3.5; Y_ = 2.35; c.ring(X, Y_, 1.38, "r3", "r2", None, .12); c.ring(X, Y_, 1.22, "s6", "s6", None, .1); c.ring(X, Y_, 1.10, base[i], base[i], None, .1)
        for _ in range(60): a = d.uniform(0, 6.3); r = 1.0 * d.random() ** .5; c.rect(X + math.cos(a) * r, Y_ + math.sin(a) * r, d.randint(1, 2) / k, 1 / k, oil[i])
        for q in range(16): a = d.uniform(0, 3.1); r = d.uniform(.2, .8); b = d.uniform(0, 6.3); [c.rect(X + math.cos(b + u * .1) * r, Y_ + .15 + math.sin(b + u * .1) * r * .8, 1 / k, 1 / k, "o5" if q % 3 else "o4") for u in range(int(a * 8))]
        if i == 0: [c.rect(X + .30 + j * .07, Y_ - 1.25 + j * .1, .62, .9, ("k1", "t1")[j % 2]) for j in range(2)]; [c.ring(X + dx, Y_ + dy, .40, "w3", "v4", None, .1) for dx, dy in ((-.42, -.34), (.05, .12))]; c.ring(X - .46, Y_ + .46, .27, "s6", "s6"); c.ring(X - .44, Y_ + .48, .14, "o4", "o4"); [c.rect(X + .42 + d.gauss(0, .16), Y_ + .55 + d.gauss(0, .13), 1 / k, 1 / k, d.choice(["g4", "g5"])) for _ in range(34)]
        if i == 1: [c.rect(X - .35 + d.gauss(0, .24), Y_ - .3 + d.gauss(0, .2), 2 / k, 1 / k, d.choice(["s6", "o5", "w6"])) for _ in range(70)]; [c.rect(X + .45 + d.gauss(0, .2), Y_ - .35 + d.gauss(0, .2), .1, .1, "o4") for _ in range(26)]; c.ring(X + .30, Y_ + .42, .38, "w3", "v4", None, .1); [c.rect(X - .45 + d.gauss(0, .14), Y_ + .5 + d.gauss(0, .12), 1 / k, 1 / k, d.choice(["g4", "g5"])) for _ in range(30)]
        if i == 2: c.ring(X - .30, Y_ - .38, .38, "w3", "v4", None, .1); c.ring(X + .45, Y_ - .2, .27, "s6", "s6"); c.ring(X + .46, Y_ - .18, .14, "o4", "o4"); [c.rect(X - .6 + j * .11, Y_ + .28, .07, .5, ("o2", "o3")[j % 2]) for j in range(6)]; [c.rect(X + .35 + d.gauss(0, .16), Y_ + .5 + d.gauss(0, .13), 1 / k, 1 / k, d.choice(["g4", "g5"])) for _ in range(34)]
        c.text(NAMES[i][0], X, 4.75, 1.05 if i < 2 else .95, "k1", None, "min", bold=.11); c.text(NAMES[i][1], X, 6.0, .66, "r2", None, "min", bold=.06)
    c.save("me_menu", .35); SIZES["me_menu"] = 32 * k
    c = Canvas(6, 3, "w3", 772, k); c.edge(0, 0, 6, 3, "w5", "w1", 2 / k); c.save("me_wood", .5)
    c = Canvas(7.6, 5, "s6", 773, 8); c.edge(0, 0, 7.6, 5, None, "s4", 1 / 8); c.text("故障中", 3.8, 2.2, 1.9, "r2", None, "min", bold=.12); c.text("ご注文は席で", 3.8, 4.0, .72, "k1", None, "min"); [c.rect(x, -.1, 1.1, .5, "w6") for x in (.5, 6.)]; c.fade(4, 3, 3.6, 2, -1, 0, .4); c.save("me_broken", .4)


def tray():
    """돈을 놓는 푸른 접시. 고무 돌기가 줄지어 있다"""
    W, H = 92, 62; x, y = grid(H, W); c = tones(.55 + .2 * RNG.random((H, W)) - .1, "27405e", "2f4c6c", "385a7c"); b = ((x % 6 - 3) ** 2 + (y % 6 - 3) ** 2) < 3.2; c = np.where(b[..., None], np.array((84, 122, 158.)), c); c = np.where((((x % 6 - 2) ** 2 + (y % 6 - 2) ** 2) < .9)[..., None], np.array((138, 172, 198.)), c); put("me_tray", c); put("me_trayside", tones(.5 + .4 * RNG.random((6, 40)), "1e3248", "27405e", "385a7c"))


def coins():
    """지어낸 동전. 닢마다 숫자와 물결만 있다"""
    from PIL import ImageDraw, ImageFont; from brush import FONTS
    for name, N, cs, word, size in (("me_coin5", 27, ("8a6a2c", "b08c40", "cfae5c", "e8cf86"), "500", 11), ("me_coin1", 23, ("7c7a74", "a09e96", "c0beb4", "e0ded4"), "100", 9)):
        x, y = grid(N, N); u, v = x / N * 2 - 1, y / N * 2 - 1; r = np.hypot(u, v); c = tones(.62 - .22 * (u + v) * .6 + .12 * (RNG.random((N, N)) - .5), *cs); im = Image.new("L", (N, N), 0); d = ImageDraw.Draw(im); d.fontmode = "1"; f = ImageFont.truetype(str(FONTS / "PretendardJP-Medium.otf"), size); l = d.textlength(word, font=f); d.text(((N - l) / 2, N / 2 - size * .72), word, font=f, fill=255); dark = np.array([int(cs[0][i:i + 2], 16) for i in (0, 2, 4)], float)
        c = np.where((np.array(im) > 0)[..., None], dark, c); c = np.where(((r > .84) & (r < .93))[..., None], dark * 1.15, c); put(name, c, r < 1.0)
        put(name + "e", tones(.5 + .5 * np.sin(np.mgrid[0:3, 0:60][1] * 2.1), *cs))


# ---- 내 자리 앞에서 일하는 두 사람. 앉은 눈에서 보아 손이 턱 위의 진짜 그릇과 겹치도록, 손은 몸 쪽 깊이에서 조금 낮고 넓게 둔다
def give_bowl(at, mat="bowl"):
    def go(f, ends, face): a = V(*at); f.stack(a, a + V(0, .075, 0), [(0, .05, .05), (.35, .082, .082), (1, .108, .108)], mat, 0, 0); f.stack(a + V(0, .060, 0), a + V(0, .078, 0), [(0, .110, .110), (1, .112, .112)], "bowlw")
    return go


def scoop(level, full):
    """국자. level 은 기울인 정도(1이면 쏟는 중)"""
    def go(f, ends, face):
        h = ends[1][0]; tip = h + V(-.03 - .05 * level, -.22 + .05 * level, .17); f.limb(h + V(.01, .07, -.04), tip, .009, .007, "steel"); f.stack(tip + V(0, -.05, .02), tip + V(0, .012, .02), [(0, .030, .030), (.5, .056, .056), (1, .066, .066)], "steel")
        if full: f.stack(tip + V(0, .004, .02), tip + V(0, .018, .02), [(0, .058, .058), (1, .054, .054)], "soup")
    return go


def colander(tilt, full):
    """면 터는 채. 기울이면 면이 쏟아진다"""
    def go(f, ends, face):
        h = ends[1][0]; tip = h + V(-.02, -.02, .26); f.limb(h + V(0, .0, -.08), tip, .010, .008, "stick"); d = V(-math.sin(tilt) * .17, -math.cos(tilt) * .17, 0); b = tip + V(0, 0, .03); n = 5
        for i in range(n): q = b + d * (i / (n - 1)); r = .066 - .007 * i; f.limb(q, q + d * .12, r, r - .004, "steel", .8, 3)
        if full > .05: f.limb(b - d * .02, b + d * .25, .054 * full + .01, .05 * full, "noodle", .9, 3)
        if tilt > .9 and full > .05:
            for i in range(4): a = b + V(-.05 - .012 * i, .01, 0); f.limb(a, a + V(-.03, -.16 - .03 * (i % 2), 0), .008, .006, "noodle")
    return go


def tongs(load):
    def go(f, ends, face):
        h = ends[1][0]; tip = h + V(-.10, -.10, .14)
        for o in (0., .018): f.limb(h + V(.04, .08, -.05), tip + V(o, o * .5, 0), .006, .005, "stick", push=.04)
        if load: f.limb(tip + V(-.03, -.012, 0), tip + V(.03, -.018, 0), .020, .020, load, .3, 2, push=.03)
    return go


def side(t): p = people.walk(t, (), .35); p["feet"] = tuple((a, b, c * .45) for a, b, c in p["feet"]); p["hands"] = ((-.13, 1.0, .20), (.13, 1.0, .20)); return p


def lay_bowl(t):
    """그릇을 턱 위에 놓고 손을 거둔다"""
    u = keys(t, (0, 0), (.36, 1), (.62, 1), (.99, 0)); y = 1.02 + .15 * u; z = .24 + .24 * u; r = .13 + .03 * u; return dict(hip=(0, .90, .03 * u), lean=.10 + .16 * u, nod=.30 + .05 * u, hands=((-r, y + .02, z), (r, y + .02, z)), hold=[give_bowl((0, y - .03, z + .06))] if t < .46 else [], blink=.7 < t < .76, pole=(.8, -.8, -.1))


def dip(t):
    """솥에서 국물을 뜬다"""
    d = keys(t, (0, 0), (.34, 1), (.52, 1), (.90, 0)); return dict(hip=(0, .895 - .02 * d, .04 * d), lean=.14 + .18 * d, nod=.34 + .12 * d, hands=((-.18, .92, .20), (.10, 1.26 - .20 * d, .30 + .08 * d)), hold=[scoop(0, t > .5)], blink=.1 < t < .15, pole=(.8, -.6, -.2))


def pour(t):
    """그릇에 국물을 붓는다"""
    u = keys(t, (0, 0), (.22, 1), (.74, 1), (.98, 0)); q = keys(t, (0, 0), (.24, 0), (.40, 1), (.72, 1), (.84, 0)); return dict(hip=(0, .905, .03 * u), lean=.10 + .12 * u, nod=.20 + .14 * u, hands=((-.17, 1.08, .30), (.07 + .03 * u, 1.34 + .17 * u, .30 + .06 * u)), hold=[scoop(q, t < .62)], blink=.9 < t < .96, pole=(.8, -.5, -.2))


def carry(t): p = people.walk(t, (), .4); p["feet"] = tuple((a, b, c * .8) for a, b, c in p["feet"]); p["hands"] = ((-.20, .98, .14), (.14, 1.24 + .01 * S_(t, 2), .22)); p["hold"] = [colander(0, 1)]; p["nod"] = .12; return p


def tip(t):
    """그릇 위에서 두 번 털고, 기울여 면을 쏟는다"""
    y = keys(t, (0, 0), (.10, 1), (.17, .45), (.25, 1), (.32, .45), (.42, .9), (.80, .7), (.98, 0)); q = keys(t, (0, 0), (.44, 0), (.58, 1.9), (.80, 1.9), (.94, 0)); full = 1 - keys(t, (0, 0), (.52, 0), (.72, 1), (.97, 1))
    return dict(hip=(0, .91, .03), lean=.16, nod=.26, twist=-.06, hands=((-.18, 1.02, .24), (.12, 1.34 + .14 * y, .26)), hold=[colander(q, full if t < .97 else 0)], mouth=1 if t < .3 else 0, blink=.84 < t < .9, pole=(.8, -.5, -.3))


def dress(t):
    """고명을 하나씩 집어 얹는다. 한 바퀴에 둘"""
    k = (t * 2) % 1; u = keys(k, (0, 0), (.30, 0), (.52, 1), (.70, 1), (.95, 0)); load = ("pork", "leek")[int(t * 2)] if .18 < k < .64 else None
    return dict(hip=(.01 * S_(t), .905, .03), lean=.22, nod=.44, look=-.35 * (1 - u), hands=((-.19, 1.10, .30), (.27 - .17 * u, 1.17 + .07 * math.sin(u * math.pi) + .04 * u, .26 + .10 * u)), hold=[tongs(load)], blink=.46 < t < .5, pole=(.8, -.6, -.2))


def hand_over(t):
    """두 손으로 그릇을 내 쪽으로 밀어 놓고 고개를 끄덕인다"""
    u = keys(t, (0, 0), (.22, .6), (.46, 1), (.56, 1), (.84, 0)); return dict(hip=(0, .90, .04 * u), lean=.10 + .22 * u, nod=.14 + .22 * u + .16 * max(0, math.sin((t - .6) * 8)) * (.6 < t < .99), hands=((-.17, 1.02 + .18 * u, .22 + .28 * u), (.17, 1.02 + .18 * u, .22 + .28 * u)), mouth=[0, 1, 2, 1][int(t * 14) % 4] if .40 < t < .72 else 0, blink=.9 < t < .95, pole=(.9, -.8, -.1))


def take(t):
    """상으로 손을 뻗어 돈 접시를 거둔다"""
    u = keys(t, (0, 0), (.34, 1), (.48, 1), (.80, 0)); return dict(hip=(0, .895, .05 * u), lean=.10 + .34 * u, nod=.20 + .10 * u - .2 * (t > .8), hands=((-.13, 1.02, .22), (.06, 1.04 + .10 * u, .24 + .30 * u)), mouth=[0, 1, 2, 1][int(t * 14) % 4] if .62 < t < .92 else 0, blink=.5 < t < .56, pole=(.8, -.7, -.1))


people.THINGS.update(soup="8a5220", pork="a05c3c", leek="6f9a48")
CLIPS = {"me_mate_side": ("mate", side, 12, 12, 16), "me_mate_lay": ("mate", lay_bowl, 14, 11, 16), "me_mate_dip": ("mate", dip, 14, 10, 16), "me_mate_pour": ("mate", pour, 16, 10, 16), "me_mate_take": ("mate", take, 16, 10, 16),
         "me_chef_carry": ("chef", carry, 14, 13, 16, 168), "me_chef_tip": ("chef", tip, 24, 11, 16, 168), "me_chef_top": ("chef", dress, 20, 10, 16), "me_chef_give": ("chef", hand_over, 18, 10, 16)}
figure.FINE |= set(CLIPS)


def draw(): food()
