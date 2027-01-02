"""오노미치 상점가 사진(2026-12-29 21:29 사용자)을 본뜬 세모지붕의 그림. RoofSato.gd 가 입힌다. 이름은 모두 ar_ 로 시작한다.
현수막의 글귀와 골목 이름은 모두 지어냈다."""
import numpy as np
from PIL import Image, ImageDraw
from brush import ART, Canvas, HUSH, STEP, mottle
from ramen import T

for n, how in (("ar_pave", (.12, .98, .95)), ("ar_open", (.12, .98, .95)), ("ar_glass", (.3, .75, .95)), ("ar_corr", (.35, .7, .9)), ("ar_slat", (.35, .7, .9)), ("ar_beam", (.35, .8, .9)), ("ar_web", (.35, .8, .9)), ("ar_wing", (.35, .8, .9)), ("ar_clear", (.3, .75, .95)), ("ar_band", (.35, .8, .9)), ("ar_bell", (.3, .82, .95)), ("ar_outer", (.4, .75, .9))): HUSH[n] = how


def draw():
    c = Canvas(177, 60, "s6", 7801); d = c.d      # 세월 먹은 투명 골판. 위에서 아래로 가는 골, 가운데 겹친 이음에 낀 때
    for i in range(6):
        x = i * 29.5; k, g = d.choice([("s6", 158), ("s6", 172), ("b5", 146), ("s6", 150), ("s5", 118)]); c.rect(x, 0, 29.5, 60, k, g)
        for n in np.arange(0, 29.4, 1.5): c.rect(x + n, 0, T, 60, "s5", g - 26)
        e = 28 + d.uniform(-2, 2); c.rect(x, e, 29.5, .6, "s4", 60); [c.rect(x + d.uniform(0, 28), e - abs(d.gauss(0, 1.6)), d.uniform(.6, 3), d.uniform(.4, 1.1), d.choice(["w5", "w4", "s3", "t3"]), 24) for _ in range(14)]
        for _ in range(9): c.rect(x + d.uniform(0, 28), 59 - abs(d.gauss(0, 3)), d.uniform(.6, 3), d.uniform(.4, 1.2), d.choice(["w4", "s3", "o1"]), 16)
        for _ in range(3): c.shift(x + d.uniform(1, 26), d.uniform(0, 20), d.uniform(.8, 2.4), d.uniform(12, 36), -1)
    c.save("ar_glass", .6)
    c = Canvas(96, 24, "v4", 7802); d = c.d      # 지붕 높이가 바뀌는 자리를 막은 잿빛 골판. 골은 옆으로 눕고 아래 자락이 들떠 있다
    for y in np.arange(0, 24, 1.5): c.rect(0, y, 96, .6, "s5", 60); c.rect(0, y + .9, 96, T, "v3")
    for y in (8, 16): c.rect(0, y, 96, .6, "v2"); [c.rect(d.uniform(0, 92), y + d.uniform(-1, 1), d.uniform(1, 6), .6, d.choice(["w4", "s2"])) for _ in range(9)]
    c.save("ar_corr", .6)
    c = Canvas(118, 90, "s4", 7803); d = c.d      # 옆의 휜 천장: 길 쪽으로 달리는 가는 널, 이음마다 물때
    for y in np.arange(0, 90, 2.6): c.rect(0, y, 118, .5, "s2"); c.rect(0, y + .5, 118, .5, "s5")
    for x in (0, 59): c.rect(x, 0, .6, 90, "s2"); [c.shift(x + d.uniform(-3, 6), d.uniform(0, 20), d.uniform(.8, 4), d.uniform(12, 60), -1) for _ in range(5)]
    for _ in range(26): c.rect(d.uniform(0, 114), d.uniform(50, 88), d.uniform(1, 6), .6, d.choice(["w4", "w5", "s3"]))
    c.fade(0, 66, 118, 24, -1, 0., .8); [c.light(0, y, 118, 1, int(34 - 22 * y / 90)) for y in range(90)]; c.save("ar_slat", .5)
    c = Canvas(118, 13, "w6", 7804); d = c.d      # 세워 댄 철판 보의 옆면. 크림색 칠, 위 모서리의 녹
    c.rect(0, 0, 118, .7, "w4"); c.rect(0, .7, 118, .6, "s6"); c.rect(0, 9, 118, 4, "w5"); c.rect(0, 8.6, 118, T, "s6"); c.specks(0, 1, 118, 11, 60, -1, 2)
    for _ in range(14): x = d.uniform(0, 112); w = d.uniform(1, 7); c.rect(x, .4, w, .6, d.choice(["o1", "o2", "r2"])); c.rect(x + w * .4, 1, .6, d.uniform(1, 4), "o2")
    c.g[:] = 12; c.save("ar_beam", .5)
    c = Canvas(118, 9, "w6", 7813); d = c.d      # H형강의 웹: 위 날개 밑의 그늘, 아래 날개에 앉은 먼지와 녹물
    c.rect(0, 0, 118, 1.3, "w4"); c.rect(0, 1.3, 118, .7, "w5"); c.rect(0, 7.6, 118, 1.4, "w5"); c.specks(0, 2, 118, 6, 44, -1, 2)
    for _ in range(9): x = d.uniform(0, 112); w = d.uniform(1, 6); c.rect(x, 8.2, w, .6, d.choice(["o1", "o2", "r2"])); c.rect(x + w * .4, 5.6, .6, d.uniform(1, 2.6), "w4")
    c.g[:] = 12; c.save("ar_web", .5)
    c = Canvas(118, 4, "w5", 7814); c.rect(0, 0, 118, .5, "w6"); c.rect(0, 1.8, 118, .5, "w4"); c.rect(0, 3.5, 118, .5, "w6"); c.g[:] = 6; c.save("ar_wing", .5)      # 날개의 밑면은 늘 그늘
    c = Canvas(118, 116, "s6", 7815); d = c.d      # 낮은 집 위의 새 투명판. 밝고 골이 옅다
    for i in range(4):
        x = i * 29.5; k, g = d.choice([("s6", 128), ("b5", 120), ("s6", 112), ("s5", 104)]); c.rect(x, 0, 29.5, 116, k, g)
        for n in np.arange(0, 29.4, 1.5): c.rect(x + n, 0, T, 116, "s5", g - 22)
        c.rect(x, 0, .7, 116, "s4", 60); c.rect(x, 57, 29.5, .6, "s4", 60)
        for _ in range(5): c.shift(x + d.uniform(1, 26), d.uniform(0, 40), d.uniform(.8, 2.4), d.uniform(20, 60), -1)
        for _ in range(26): c.rect(x + d.uniform(0, 28), 115 - abs(d.gauss(0, 9)), d.uniform(.6, 3), d.uniform(.4, 1.2), d.choice(["w4", "s3", "t3"]), 24)
    c.save("ar_clear", .6)
    c = Canvas(64, 13, "w6", 7805); d = c.d      # 유리 자리를 두른 골진 띠
    for x in np.arange(0, 64, 1.6): c.rect(x, 0, .5, 13, "w5"); c.rect(x + .5, 0, T, 13, "s6")
    c.rect(0, 0, 64, .8, "s6"); c.rect(0, 12, 64, 1, "s4"); c.drips(0, 1, 64, 18, 8); c.g[:] = 10; c.save("ar_band", .5)
    c = Canvas(12, 26, "s6", 7806); [c.rect(x, 0, .6, 26, "s5") for x in np.arange(0, 12, 2)]; c.rect(0, 0, 12, 1, "s4"); c.rect(0, 24.6, 12, 1.4, "s5"); c.specks(0, 0, 12, 26, 9); c.g[:] = 26; c.save("ar_bell", .4)      # 종 모양 등갓
    c = Canvas(16, 16, "o5", 7807); c.g[:] = 220; c.save("ar_bulb", .1)
    c = Canvas(16, 12, "w4", 7808); c.edge(0, 0, 16, 12, "w5", "w2", .6); H, W = c.a.shape; yy, xx = np.mgrid[0:H, 0:W] / c.s; r = np.hypot(xx - 7.9, yy - 5.9)      # 천장에서 내려온 확성기 상자
    c.a[r < 4.3] = STEP["w2"]; c.a[(r < 3.9)] = STEP["k2"]; c.a[(r < 3.9) & ((xx % 1.) < .34) & ((yy % 1.) < .34)] = STEP["w3"]; [c.rect(x, y, .6, .6, "s5") for x in (1.2, 14.2) for y in (1.2, 10.2)]; c.drips(1, 10, 14, 4, 2); c.save("ar_speaker", .5)
    c = Canvas(8, 12, "w3", 7809); c.edge(0, 0, 8, 12, "w4", "w1", .6); c.save("ar_side")
    c = Canvas(18, 10, None, 7810); d = c.d; [c.line(9 + d.gauss(0, 3.6), 3 + abs(d.gauss(0, 2)), 9 + d.gauss(0, 4), 3 + abs(d.gauss(0, 2.4)), d.choice(["w2", "w3", "w1", "w4"]), None, .5) for _ in range(70)]; c.save("ar_nest")      # 보 위의 새 둥지
    c = Canvas(118, 60, "s4", 7811); d = c.d      # 위에서 본 골판
    for i in range(4):
        x = i * 29.5; c.rect(x, 0, 29.5, 60, d.choice(["s4", "s4", "b4", "s5"]))
        for n in np.arange(0, 29.4, 1.5): c.rect(x + n, 0, .5, 60, "s3")
        [c.shift(x + d.uniform(0, 26), d.uniform(0, 26), d.uniform(1, 4), d.uniform(16, 50), -1) for _ in range(4)]
    c.rect(0, 29, 118, .8, "s2"); c.save("ar_outer", .5)
    pave()
    pave_open()
    banners()


def pave():
    """원본 거리(N277·N269·N265)를 바닥으로 펴서 잰 돌바닥. 잔돌이 박힌 75cm×1m 판을 길을 가로질러 줄줄이 깔고, 줄마다 반 장씩 엇갈린다.
    길을 가로지르는 줄눈은 끝까지 이어지고 길 쪽 줄눈은 끊어진다. 양 가의 가는 배수구 바깥은 엇갈리지 않는 가겟집 앞 판이다."""
    w, h, n, s_ = 384, 236, 31, 205; c = Canvas(w, h, "s4", 7812, 6); d = c.d; H, W = c.a.shape      # n, s_ 는 배수구 가운데(Floor.gd 의 NORTH·SOUTH)
    r = np.random.default_rng(12); cut = []
    for i in range(16):
        x = i * 24; ys = [n] + [v for v in np.arange(n + (16 if i % 2 else 32), s_ - 5, 32)] + [s_]; rows = [(0, 9), (9, n)] + list(zip(ys, ys[1:])) + [(s_, s_ + 24), (s_ + 24, h)]
        for y0, y1 in rows:
            v = d.random(); c.shift(x, y0, 24, y1 - y0, 1 if v > .90 else -1 if v < .10 else 0, r.random((round((y1 - y0) * c.s) + 1, round(24 * c.s) + 1)) < .35); cut.append((x, y0, y1))
    q = r.random((H, W)); big = mottle(H, W, .33, .31, 21) * .7 + q * .3; c.a[q > .93] = STEP["s5"]; c.a[big > .80] = STEP["s5"]; c.a[q < .10] = STEP["s3"]; c.a[big < .17] = STEP["s3"]; c.a[q < .022] = STEP["s2"]      # 박힌 잔돌
    for x, y0, y1 in cut:
        if y0 not in (0, n, s_): c.rect(x, y0, 24, .34, "s2"); c.shift(x, y0 + .34, 24, .17, 1)
    for i in range(16): c.rect(i * 24, 0, .34, h, "s2"); c.shift(i * 24 + .34, 0, .17, h, 1); [c.rect(i * 24, d.uniform(0, h), .5, d.uniform(1, 6), "s1") for _ in range(3)]
    for y in (n, s_): c.rect(0, y - 1.5, w, 3, "s2"); c.rect(0, y - 1, w, .5, "k3"); c.rect(0, y + .5, w, .5, "k3"); c.shift(0, y - 2.3, w, .8, -1)      # 멀리 늘린 거리에서만 보이는 배수구. 가까이는 Floor.gd 가 파낸다
    for _ in range(26): x, y = d.uniform(0, w - 12), d.uniform(10, h - 10); c.shift(x, y, d.uniform(.6, 1.4), d.uniform(.6, 1.2), -1)      # 껌 자국
    c.fade(0, 0, w, 7, -1, .8, .1); c.fade(0, h - 7, w, 7, -1, .1, .8); c.save("ar_pave", .5)
    # 비치는 정도: 밟아서 닳은 가운데가 가장 반들거리고 줄눈과 벽 쪽은 비치지 않는다
    m = 90 + 110 * np.exp(-((np.arange(H) / c.s - h / 2) / 74.) ** 4)[:, None] * np.ones((1, W)); m[np.isin(c.a, [STEP["s2"], STEP["s1"], STEP["k3"]])] *= .35; m *= .86 + .28 * mottle(H, W, .02, .016, 9)
    Image.fromarray(m.clip(0, 255).astype(np.uint8)).resize((W // 2, H // 2), Image.BOX).save(ART / "ar_pave_wet.png")


# 큰 글 석 줄, 작은 글 두 줄, 서쪽 면의 두 칸, 동쪽 면의 두 칸
def cloth(c, seed):
    """걸어 둔 천: 네 귀를 당긴 주름, 위 가장자리의 늘어짐, 테두리 박음질과 쇠고리"""
    H, W = c.a.shape; w, h = c.w, c.h; yy, xx = np.mgrid[0:H, 0:W] / c.s; all_ = (slice(0, H), slice(0, W))
    for cx, cy in ((0, 0), (w, 0), (0, h), (w, h)):
        a = np.arctan2(np.abs(yy - cy), np.abs(xx - cx)); r = np.hypot(xx - cx, yy - cy); f = np.sin(a * 15 + seed + cx) * np.exp(-r / 15.); c.move(all_, -1, f < -.42)
    c.move(all_, -1, np.sin(xx * .30 + seed) * np.exp(-yy / 5.) > .5); c.move(all_, -1, (yy < .7) | (yy > h - .7))
    [c.rect(x, y, 1.2, 1.2, "s5") for x in (1, w / 3, w * 2 / 3, w - 2.2) for y in (.8, h - 2)]


class Ink:
    """천에 물들인 그림. 눈금은 1/32 m, 색은 붓과 같은 번호를 쓴다."""
    def __init__(self, c): self.c, self.im = c, Image.fromarray(c.a); self.d = ImageDraw.Draw(self.im)
    def p(self, q): return [tuple(round(v * self.c.s) for v in k) for k in q]
    def poly(self, q, k): self.d.polygon(self.p(q), fill=STEP[k])
    def oval(self, x, y, rx, ry, k, a=None, b=None):
        z = self.p([(x - rx, y - ry), (x + rx, y + ry)]); (self.d.ellipse(z, fill=STEP[k]) if a is None else self.d.pieslice(z, a, b, fill=STEP[k]))
    def line(self, q, k, t=.7): self.d.line(self.p(q), fill=STEP[k], width=max(1, round(t * self.c.s)), joint="curve")
    def arc(self, x, y, rx, ry, a, b, k, t=.7): self.d.arc(self.p([(x - rx, y - ry), (x + rx, y + ry)]), a, b, fill=STEP[k], width=max(1, round(t * self.c.s)))
    def done(self): self.c.a = np.array(self.im)


def harbor(side):
    """흰 천: 아침 해와 섬, 나룻배, 갈매기. 포구의 아침장을 알린다"""
    c = Canvas(96, 50, "s6", 7821); i = Ink(c)
    i.oval(66, 27, 13, 13, "p1"); i.oval(66, 27, 10.4, 10.4, "p2")
    i.poly([(34, 34), (42, 27), (49, 24), (56, 28), (63, 25), (72, 30), (80, 27), (90, 33), (96, 34), (96, 37), (34, 37)], "b3"); i.poly([(34, 34), (42, 28.6), (48, 27), (54, 31), (60, 34)], "b2")
    i.poly([(0, 35), (96, 35), (96, 50), (0, 50)], "b2")
    for n in range(5):
        y = 37 + n * 2.9
        for x in np.arange(-4 + n % 2 * 5, 100, 10): i.arc(x + 2.5, y + 1.6, 3.4, 1.8, 200, 340, "b4" if n < 3 else "b3", .6)
    i.poly([(56, 38), (86, 38), (82, 43.4), (60, 43.4)], "s6"); i.poly([(57.2, 40.6), (84.8, 40.6), (83.8, 42), (58, 42)], "r3"); i.poly([(62, 33), (79, 33), (80, 38), (61, 38)], "s5"); [i.poly([(64 + k * 4, 34.4), (66.4 + k * 4, 34.4), (66.4 + k * 4, 36.4), (64 + k * 4, 36.4)], "b1") for k in range(4)]; i.poly([(72, 28.4), (75.4, 28.4), (75.4, 33), (72, 33)], "r2"); i.poly([(72, 29.6), (75.4, 29.6), (75.4, 30.8), (72, 30.8)], "s6")
    for x, y, s in ((54, 7.6, .9), (47, 20.5, .6), (86, 12, .8)): i.arc(x - 3.4 * s, y + 1, 3.6 * s, 2.6 * s, 200, 340, "b1", .8 * s); i.arc(x + 3.4 * s, y + 1, 3.6 * s, 2.6 * s, 200, 340, "b1", .8 * s)
    i.done(); c.text("港の朝市", 23, 11, 9., "b1", None, "min", bold=1); c.rect(6, 17.8, 34, .7, "p1"); c.text("毎週日曜 六時から", 23, 22, 3.7, "b1"); c.text("売り切れごめん", 23, 27.4, 3.3, "r3"); c.text("← 浜の裏道" if side == "w" else "浜の裏道 →", 18, 43.6, 4.2, "s6")
    cloth(c, 1); return c


def night(side):
    """쪽빛 천: 달과 등불 줄. 골목 안에도 가게가 있음을 알린다"""
    c = Canvas(84, 56, "b1", 7822); i = Ink(c)
    for n in range(3):
        for x in np.arange(-3 + n % 2 * 5, 90, 10): [i.arc(x, 55.5 - n * 3.2 + 3, r, r, 180, 360, "b2" if r > 2 else "b3", .5) for r in (5, 3.4, 1.8)]
    i.oval(67, 13, 8.6, 8.6, "o5"); i.oval(63.6, 11, 7.6, 7.6, "b1")
    for x, y in ((53, 6), (47, 20), (76, 25), (55, 25), (8, 25), (79, 5)): i.poly([(x, y - 1), (x + 1, y), (x, y + 1), (x - 1, y)], "s6")
    rope = [(x, 31.5 + 5.5 * (1 - ((x - 42) / 42) ** 2)) for x in np.arange(0, 85, 2)]; i.line(rope, "s4", .5)
    for n, x in enumerate((9, 22, 35, 49, 62, 75)):
        y = 31.5 + 5.5 * (1 - ((x - 42) / 42) ** 2) + 4.4; i.oval(x, y, 3.6, 4., "r3" if n % 2 else "o4"); [i.line([(x - 3, y + k), (x + 3, y + k)], "r2" if n % 2 else "o3", .35) for k in (-1.8, 0, 1.8)]; i.poly([(x - 1.7, y - 4.6), (x + 1.7, y - 4.6), (x + 1.7, y - 3.6), (x - 1.7, y - 3.6)], "k1"); i.poly([(x - 1.7, y + 3.5), (x + 1.7, y + 3.5), (x + 1.7, y + 4.5), (x - 1.7, y + 4.5)], "k1")
    i.done(); [c.text(t, 25, 9.6 + n * 9.4, 7.8, "s6", None, "min", bold=1) for n, t in enumerate(("角を曲がると", "もう一軒"))]; c.text("← 金魚小路" if side == "w" else "石畳小路 →", 42, 49, 4.4, "o5")
    cloth(c, 2); return c


def sale(side):
    """붉은 천: 옛날식 대매출. 부챗살 햇발과 흰 동그라미 안의 굵은 글자"""
    c = Canvas(100, 44, "r3", 7823); i = Ink(c)
    for k in range(0, 24, 2): a, b = (np.deg2rad(v * 15 - 4) for v in (k, k + 1)); i.poly([(50, 22), (50 + 80 * np.cos(a), 22 + 80 * np.sin(a)), (50 + 80 * np.cos(b), 22 + 80 * np.sin(b))], "p1")
    i.poly([(0, 0), (100, 0), (100, 3), (0, 3)], "s6"); i.poly([(0, 41), (100, 41), (100, 44), (0, 44)], "s6"); [i.poly([(x, y), (x + 2.6, y), (x + 1.1, y + 3), (x - 1.5, y + 3)], "r3") for x in np.arange(0, 102, 5.2) for y in (0, 41)]
    for n, x in enumerate((17, 39, 61, 83)): i.oval(x, 19.6, 10.6, 10.6, "o4"); i.oval(x, 19.6, 9.7, 9.7, "s6")
    i.done(); [c.text(t, x, 19.6, 13.6, "r2", None, "min", bold=2) for t, x in zip("大売出し", (17, 39, 61, 83))]; c.text("三千円ごとに 福引き一回", 50, 35.6, 4.2, "s6", None, "go")
    cloth(c, 3); return c


def cat(side):
    """겨자색 천: 방석에 웅크린 고양이와 물결 무늬 찻잔"""
    c = Canvas(88, 54, "o4", 7824); i = Ink(c)
    for y in range(0, 60, 6):
        for x in range(0, 96, 6): i.oval(x + y % 12 / 2, y, .8, .8, "o3")
    i.poly([(0, 45), (88, 45), (88, 54), (0, 54)], "r2"); i.oval(27, 43, 21, 5.4, "r3"); i.oval(27, 41.6, 19, 4.2, "p1")
    i.oval(28, 33, 15, 9.6, "s6"); i.oval(15.5, 27.6, 7.6, 6.6, "s6"); i.poly([(8.6, 25), (9.4, 18.4), (14.4, 21.6)], "s6"); i.poly([(16.4, 21.4), (21.6, 18.2), (22.6, 25)], "s6"); i.poly([(9.8, 22.8), (10.4, 20.2), (12.8, 21.8)], "p2")
    i.oval(34, 27.4, 8, 5., "o2"); i.oval(35, 26.6, 5.4, 3.2, "k2"); i.poly([(16.4, 21.6), (21.6, 18.2), (22.6, 25), (19, 24.6)], "k2"); i.arc(29, 39, 15, 4.2, 10, 165, "k2", 2.4)
    i.arc(12.2, 27, 2, 1.6, 20, 160, "k1", .7); i.arc(18.8, 27, 2, 1.6, 20, 160, "k1", .7); i.poly([(14.8, 29.2), (16.4, 29.2), (15.6, 30.2)], "p1"); [i.line([(7.4 - 4, y), (10, y + .6)], "s4", .35) for y in (29.4, 31)]
    for k in (0, 5.4): i.arc(76 + k / 2, 30 - k, 2.2, 3.4, 90, 270, "s6", .7)
    i.poly([(69, 35), (83, 35), (80.6, 45.6), (71.4, 45.6)], "b2"); i.poly([(69, 35), (83, 35), (82.6, 36.8), (69.4, 36.8)], "s6"); [i.arc(72.4 + k * 3.6, 42, 1.8, 1.8, 180, 360, "s6", .5) for k in range(3)]
    i.done(); [c.text(t, 62, 10 + n * 9.8, 8.2, "w1", None, "min", bold=1) for n, t in enumerate(("この通りは", "町の居間"))]; c.text("長椅子とお茶があります", 44, 50, 3.6, "o5")
    cloth(c, 4); return c


def hill(side):
    """옅은 하늘빛 천: 비탈의 지붕과 탑, 연. 손님을 배웅한다"""
    c = Canvas(92, 50, "b4", 7825); i = Ink(c)
    i.poly([(0, 34), (14, 24), (30, 17), (44, 12), (58, 18), (76, 26), (92, 30), (92, 50), (0, 50)], "t2"); i.poly([(0, 40), (22, 32), (50, 26), (74, 33), (92, 37), (92, 50), (0, 50)], "t1")
    for n, (x, y) in enumerate(((44, 12), (44, 8.6), (44, 5.4))): r = 6.2 - n * 1.2; i.poly([(x - r, y), (x - r + 2, y - 1.8), (x + r - 2, y - 1.8), (x + r, y)], "k2"); i.poly([(x - r + 2.4, y), (x + r - 2.4, y), (x + r - 2.4, y + 1.8), (x - r + 2.4, y + 1.8)], "r3")
    i.line([(44, 3.8), (44, .8)], "k2", .5)
    for n, (x, y) in enumerate(((4, 38), (17, 35), (31, 38), (46, 34), (60, 38), (73, 36), (84, 41), (10, 45), (25, 44), (40, 46), (54, 44), (68, 46), (80, 49))): k = ("s6", "o5", "s5", "p2")[n % 4]; i.poly([(x - 4.6, y + 4), (x + 4.6, y + 4), (x + 4.6, y + 10), (x - 4.6, y + 10)], k); i.poly([(x - 6.4, y + 4.4), (x - 3.4, y), (x + 3.4, y), (x + 6.4, y + 4.4)], ("k2", "b2", "r2")[n % 3]); i.poly([(x - 1.4, y + 5.6), (x + 1.4, y + 5.6), (x + 1.4, y + 8), (x - 1.4, y + 8)], "o4")
    i.poly([(78, 6), (83, 11), (79, 17), (74, 12)], "p1"); i.line([(78, 6), (79, 17)], "s6", .5); i.line([(74, 12), (83, 11)], "s6", .5); i.line([(79, 17), (77, 22), (80, 26), (76, 31)], "k2", .4)
    i.done(); [c.text(t, 17, 8 + n * 8.6, 7.2, "k1", None, "min", bold=1) for n, t in enumerate(("また", "明日"))]; c.text("汐見本通り", 62, 8, 4.6, "k1")
    cloth(c, 5); return c


def rainy(side):
    """풀빛 천: 어귀에서 처음 만나는 것. 빗줄기 사이의 종이우산"""
    c = Canvas(92, 54, "t2", 7820); i = Ink(c); d = c.d
    for _ in range(46): x, y = d.uniform(-4, 92), d.uniform(-4, 52); i.line([(x + 1.6, y), (x, y + d.uniform(3, 7))], d.choice(["t3", "t3", "t4"]), .4)
    x, y, r = 72, 30, 15.5; q = lambda a, k=1.: (x + r * k * np.cos(np.deg2rad(a)), y + r * k * .62 * np.sin(np.deg2rad(a)))
    for n in range(10): a = 180 + n * 18; i.poly([(x, y - 9.6), q(a), ((q(a)[0] + q(a + 18)[0]) / 2, y - .4 + abs(q(a + 9)[1] - y) * .0 + 1.2), q(a + 18)] if 0 else [(x, y - 9.6), (x - r + n * r / 5, y), (x - r + (n + 1) * r / 5, y)], "r3" if n % 2 else "p1")
    i.oval(x, y - .2, r, 2.4, "r2"); i.poly([(x - 9.4, y - 3.8), (x + 9.4, y - 3.8), (x + 11.4, y - 2.4), (x - 11.4, y - 2.4)], "s6"); i.poly([(x - .8, y - 11.6), (x + .8, y - 11.6), (x + .8, y - 9), (x - .8, y - 9)], "k1"); i.line([(x, y), (x, y + 13)], "k1", 1.); i.arc(x - 1.6, y + 13, 1.8, 2, 0, 180, "k1", 1.)
    i.done(); [c.text(t, 29, 9 + n * 9.6, 8.2, "s6", None, "min", bold=1, gap=.4) for n, t in enumerate(("雨の日も", "この道は", "傘いらず"))]; c.rect(6, 34.6, 46, T, "s5"); c.text("↖ 山手小径   浜の裏道 ↗" if side == "w" else "↖ 浜の裏道   山手小径 ↗", 29, 40, 3.6, "s6"); c.text("汐見本通り振興会", 29, 46.4, 3.2, "t4")
    cloth(c, 0); return c



def pave_open():
    """지붕 밖으로 이어지는 같은 돌바닥(2027-01-02 사용자: 입구 바닥은 시장과 같게). 돌의 크기, 엇갈림, 색, 잔돌은 pave() 와 같고 배수구와 벽 쪽 때만 없다. 12m×6m 로 사방이 이어진다."""
    w, h = 384, 192; c = Canvas(w, h, "s4", 7813, 6); d = c.d; H, W = c.a.shape; r = np.random.default_rng(13); cut = []
    for i in range(16):
        x = i * 24; odd = 16 if i % 2 else 0
        for y in range(odd - 32 if odd else 0, h, 32):
            y0, y1 = max(y, 0), min(y + 32, h); v = random_of(i, y % h); cut.append((x, y))
            c.shift(x, y0, 24, y1 - y0, 1 if v > .90 else -1 if v < .10 else 0, r.random((round((y1 - y0) * c.s) + 1, round(24 * c.s) + 1)) < .35)
    q = r.random((H, W)); big = mottle(H, W, .33, .31, 22) * .7 + q * .3; c.a[q > .93] = STEP["s5"]; c.a[big > .80] = STEP["s5"]; c.a[q < .10] = STEP["s3"]; c.a[big < .17] = STEP["s3"]; c.a[q < .022] = STEP["s2"]
    for x, y in cut:
        if y >= 0: c.rect(x, y, 24, .34, "s2"); c.shift(x, y + .34, 24, .17, 1)
    for i in range(16): c.rect(i * 24, 0, .34, h, "s2"); c.shift(i * 24 + .34, 0, .17, h, 1); [c.rect(i * 24, d.uniform(0, h - 6), .5, d.uniform(1, 6), "s1") for _ in range(2)]
    for _ in range(20): x, y = d.uniform(0, w - 12), d.uniform(4, h - 4); c.shift(x, y, d.uniform(.6, 1.4), d.uniform(.6, 1.2), -1)
    c.save("ar_open", .5)
    m = np.full((H, W), 190.); m[np.isin(c.a, [STEP["s2"], STEP["s1"]])] *= .35; m *= .86 + .28 * mottle(H, W, .02, .016, 10)
    Image.fromarray(m.clip(0, 255).astype(np.uint8)).resize((W // 2, H // 2), Image.BOX).save(ART / "ar_open_wet.png")


def random_of(i, y):
    """돌 한 장의 밝기. 이음새에서 잘린 돌의 위아래 조각이 같은 값을 쓴다."""
    return np.random.default_rng(700 + i * 50 + y).random()


# 거는 자리마다 색도 그림도 글도 다르다(2026-12-31 사용자: "왜 다 똑같은 거냐")
FLAGS = {"in": rainy, "mid": harbor, "alley": night, "far": sale, "lamp": cat, "last": hill}


def banners():
    for k, make in FLAGS.items():
        for side in "we": make(side).save(f"ar_flag_{k}_{side}", .5)
