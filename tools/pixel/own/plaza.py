"""상점가 어귀 바깥의 그림. Plaza.gd 가 입힌다. 이름은 모두 pz_ 로 시작한다. 상호는 지어냈다."""
import numpy as np
from brush import Canvas as Brush, HUSH, STEP, SIZES, mottle
from ramen import T

for names, how in (("pz_slab pz_fan", (.55, .8, .9)), ("pz_tar", (.5, .8, .85)), ("pz_white pz_soffit pz_plaster", (.35, .75, .92)), ("pz_gable pz_block pz_lining", (.4, .75, .92)), ("pz_tilew pz_tile", (.55, .8, .92))):
    for n in names.split(): HUSH[n] = how
PAPER = "s6"


def Canvas(w, h, fill=None, seed=1): return Brush(w, h, fill, seed, 6)      # 카메라가 가까이 가는 자리라 1 m 에 192점


def grid(c): H, W = c.a.shape; return np.mgrid[0:H, 0:W] / float(c.s)


def ground():
    # 잔돌을 박은 화강암 판. 원본 N295·N297 을 펴서 잰 75cm×1m 판이 지붕 밑 바닥(own/sato.py 의 pave)과 같은 줄로 이어진다
    c = Canvas(96, 96, "s3", 8801); d = c.d; at = lambda i: (i * 24 + 3.2) % 96
    for i in range(4):
        for j in range(3):
            y = j * 32 + (16 if i % 2 else 0); t = d.choice([0, 0, 0, -1]); [c.shift(x, v, 24, 32, t, np.random.default_rng(i * 9 + j).random((200, 150)) < .5) for x in (at(i), at(i) - 96) for v in (y, y - 96)]
    H, W = c.a.shape; r = np.random.default_rng(5).random((H, W))
    c.a[(r > .90)] = STEP["s4"]; c.a[(r > .975)] = STEP["s5"]; c.a[(r < .11)] = STEP["s2"]; c.a[(r < .03)] = STEP["b2"]
    for i in range(4):
        c.rect(at(i), 0, .34, 96, "k3"); c.shift(at(i) + .34, 0, .17, 96, 1)
        for j in range(3): [c.rect(x, (j * 32 + (16 if i % 2 else 0)), 24, .34, "k3") for x in (at(i), at(i) - 96)]
    c.specks(0, 0, 96, 96, 70, -1, 4); c.save("pz_slab", .8)
    # 부채꼴로 깐 잔돌
    n = 96; c = Canvas(n, n, "s1", 8802); yy, xx = grid(c); R = 24.; out = np.full(yy.shape, -1.); ang = np.zeros(yy.shape)
    for j in range(-1, 10):
        for i in range(-1, 6):
            cx, cy = i * 24 + (12 if j % 2 else 0), 96 - j * 12 + 12; rr = np.hypot(xx - cx, yy - cy); m = (rr < 14.6) & (yy < cy + 1); out = np.where(m & (out < 0), rr + 1, out); ang = np.where(m & (out == rr + 1), np.arctan2(yy - cy, xx - cx), ang)
    ring = np.floor(out / 2.6); cell = np.floor(ang * np.maximum(ring, .6) * 2.6 / 2.9); h = np.abs(np.sin(ring * 91.7 + cell * 47.3)) ; tone = np.array([STEP[k] for k in ("s2", "s3", "s3", "s4", "s3")])[(h * 4.99).astype(int)]; joint = ((out % 2.6) < .5) | ((ang * np.maximum(ring, .6) * 2.6) % 2.9 < .5)
    c.a = np.where(out < 0, STEP["s2"], np.where(joint, STEP["k3"], tone)).astype(np.uint8); c.save("pz_fan", .8)
    # 아스팔트: 잔자갈과 실금, 때운 자국
    c = Canvas(128, 128, "k3", 8803); d = c.d; H, W = c.a.shape; r = np.random.default_rng(6).random((H, W)); c.a[r > .84] = STEP["s1"]; c.a[r > .955] = STEP["s2"]; c.a[r < .12] = STEP["k2"]
    c.shift(20, 30, 42, 26, -1); c.shift(84, 78, 30, 40, 1)
    for _ in range(5):
        x, y = d.uniform(0, 120), d.uniform(0, 120)
        for _ in range(26): u, v = x + d.uniform(-1.4, 2.6), y + d.uniform(-2, 2.4); c.line(x, y, u, v, "k1", None, .34); x, y = u, v
    c.specks(0, 0, 128, 128, 200, -1, 5); c.shift(0, 0, 128, 128, 1); c.save("pz_tar", .8)
    # 노란 점자 띠
    c = Canvas(57.6, 9.6, "o3", 8804)
    for i in range(6):
        x = i * 9.6; c.edge(x, 0, 9.6, 9.6, "o4", "o1", .34); [(c.rect(x + .8, y, 8, 1.1, "o4"), c.rect(x + .8, y + 1.1, 8, .5, "o1")) for y in (1.1, 3.4, 5.7, 7.6)]
    c.specks(0, 0, 57, 9, 60, -1, 3); c.save("pz_tact", .7)
    # 점자 띠가 꺾이고 끝나는 자리의 점 판, 찻길 쪽의 흰 판
    for name, k, hi, lo in (("pz_dots", "o3", "o4", "o1"), ("pz_dotw", "s5", "s6", "s3"), ("pz_dotc", "o4", "s6", "o2")):
        c = Canvas(9.6, 9.6, k, 8807); yy, xx = grid(c); c.edge(0, 0, 9.6, 9.6, hi, lo, .34); u, v = xx % 1.92 - .96, yy % 1.92 - .96; q = np.hypot(u, v); c.a[(q < .66)] = STEP[lo]; c.a[np.hypot(u + .1, v + .1) < .52] = STEP[hi]
        c.specks(0, 0, 9.6, 9.6, 12, -1, 3); c.save(name, .7)
    # 도랑을 덮은 아연 쇠살: 길이로 굵은 살 일곱, 가로로 촘촘한 살, 1.1m 마다 한 장씩 테를 둘렀다
    c = Canvas(70.4, 16, "k0", 8805)
    [c.rect(x, 0, .34, 16, "b3") for x in np.arange(.4, 70, .92)]; [(c.rect(0, y, 70.4, .5, "s5"), c.rect(0, y + .5, 70.4, .34, "b2")) for y in np.arange(0, 15.9, 2.55)]
    for x in (0, 35.2): c.rect(x, 0, .34, 16, "k0"); c.rect(x + .34, 0, .67, 16, "s5"); c.rect(x + 34.5, 0, .67, 16, "s4")
    c.rect(0, 15.3, 70.4, .67, "s4"); c.specks(0, 0, 70, 16, 40); c.save("pz_grate", .5)
    # 기둥 옆을 덮은 푸른 무늬 쇠판, 가겟집 쪽의 좁은 홈
    c = Canvas(48, 24, "s2", 8808); yy, xx = grid(c)
    for a, b in ((xx + yy, xx - yy), (xx - yy, xx + yy)): c.a[(a % 2.4 < .4) & (b % 2.4 < 1.3)] = STEP["b3"]
    c.edge(0, 0, 48, 24, "b4", "k2", .34); c.shift(0, 0, 48, 24, -1, mottle(*c.a.shape, .03, .02, 4) > .62); c.specks(0, 0, 48, 24, 180, -1, 4); c.save("pz_check", .7)
    c = Canvas(64, 8, "b1", 8809); [(c.rect(0, y, 64, .8, "s6"), c.rect(0, y + .8, 64, .34, "k1")) for y in (.2, 6.6)]; [c.rect(x, 1.4, .5, 5.2, "b2") for x in np.arange(0, 64, 1.6)]; c.save("pz_rail", .5)
    # 바닥 흰 글자와 줄. 닳아서 군데군데 벗겨졌다
    for name, w, h, words in (("pz_tomare", 66, 118, "止まれ"), ("pz_band", 118, 14, ""), ("pz_strip", 160, 5, "")):
        c = Canvas(w, h, None, 8806 + w); yy, xx = grid(c)
        if words:
            for k, ch in enumerate(words):
                from PIL import Image, ImageDraw, ImageFont
                from brush import FONTS
                im = Image.new("L", (300, 300), 0); ImageDraw.Draw(im).text((150, 150), ch, font=ImageFont.truetype(str(FONTS / "PretendardJP-Medium.otf"), 240), fill=255, anchor="mm", stroke_width=7, stroke_fill=255); b = im.getbbox(); q = np.array(im.crop(b).resize((round(60 * c.s), round(36 * c.s)))) > 128; y0 = round((2 + k * 39) * c.s); c.a[y0:y0 + q.shape[0], 9:9 + q.shape[1]][q] = STEP["s5"]
        else: c.a[:] = STEP["s5"]
        H, W = c.a.shape; wear = mottle(H, W, .05, .045, 3) * .65 + mottle(H, W, .4, .35, 8) * .35 + (np.random.default_rng(w).random((H, W)) - .5) * .25; c.a[(wear > .70)] = 255; c.a[(c.a != 255) & (wear > .58)] = STEP["s4"]; c.save(name, .6)


def stones():
    # 대좌: 쪼갠 돌 타일 다섯 줄. 맨 윗줄과 윗면은 매끈한 흰 타일
    n = 3.456
    for name, rows, cols in (("pz_tile", 4, 20), ("pz_tilew", 1, 20)):
        c = Canvas(n * cols, n * rows, "k2", 8820 + rows); d = c.d
        for j in range(rows):
            for i in range(cols):
                x, y = i * n, j * n; k = d.choice(["s3", "s4", "s3", "s4", "w4"]) if rows > 1 else d.choice(["s5", "s5", "s5", "s4", "b5"]); c.rect(x + .34, y + .34, n - .5, n - .5, k); c.edge(x + .34, y + .34, n - .5, n - .5, UPK.get(k, "s5"), "s1" if rows > 1 else "s3", .34)
                if rows > 1:
                    for _ in range(9): c.rect(x + d.uniform(.4, n - .9), y + d.uniform(.4, n - .7), d.uniform(.34, 1.1), .34, d.choice(["s1", "s2", "s4", "k3"]))
        c.specks(0, 0, n * cols, n * rows, 26 * rows, -1, 3)
        if rows > 1: c.drips(0, 0, n * cols, 30, 12); c.fade(0, n * 3, n * cols, n, -1, 0., .7)
        c.save(name, .7)
    c = Canvas(96, 8, "s3", 8830); H, W = c.a.shape; r = np.random.default_rng(9).random((H, W)); c.a[r > .85] = STEP["s4"]; c.a[r < .12] = STEP["s2"]; [c.rect(x, 0, .34, 8, "k3") for x in (0, 32, 64)]; c.rect(0, 0, 96, .5, "s5"); c.fade(0, 4, 96, 4, -1, 0., .8); c.specks(0, 0, 96, 8, 30); c.save("pz_curb")
    c = Canvas(40, 16, "s4", 8831); c.specks(0, 0, 40, 16, 60, -1, 3); c.rect(0, 0, 40, 1.4, "s5"); c.rect(0, 1.4, 40, .5, "s2"); c.rect(0, 12.5, 40, .5, "s2"); c.drips(0, 1, 40, 30, 12); c.fade(0, 10, 40, 6, -1, 0., .7); c.save("pz_pot")
    c = Canvas(16, 16, "w1", 8832); c.specks(0, 0, 16, 16, 60, -1, 3); c.specks(0, 0, 16, 16, 20, 1, 2); c.save("pz_soil")
    c = Canvas(24, 30, "s4", 8833); c.rect(0, 5, 24, 2.6, PAPER); c.rect(0, 10, 24, 1.3, "s5"); c.fade(0, 20, 24, 10, -1, 0., .6); c.drips(0, 7, 24, 9, 12); c.save("pz_bollard")
    for n, (stem, hue) in enumerate((("g2", ("r3", "p2")), ("g3", ("s6", "o4")), ("g2", ("v4", "v5")), ("g1", ()))):      # 화분에 심은 것
        c = Canvas(26, 24 if hue else 40, None, 8840 + n); d = c.d; h = c.h
        for _ in range(70 if hue else 150):
            a = d.uniform(-1, 1); u = d.uniform(.35, 1); x = 13 + a * 11 * u * (1 if hue else .8 - .55 * d.random()); y = h - u * (h - 6) * (1 - .35 * a * a) * (1 if hue else d.uniform(.5, 1.05))
            c.line(13 + a * 4, h, x, y, d.choice([stem, "g1", "g3"]), None, .5); c.rect(x - 1, y - .5, d.uniform(1.2, 2.4), 1.1, d.choice([stem, "g3", "g4"]))
        for _ in range(26 if hue else 0): x, y = 13 + d.uniform(-10, 10), d.uniform(3, 13); k = d.choice(hue); c.rect(x - 1, y - 1, 2.2, 2, k); c.rect(x - .3, y - .3, .8, .7, "o4")
        c.save(f"pz_plant{n}")


UPK = {"s2": "s4", "s3": "s5", "s4": "s5", "s5": "s6", "w3": "w4", "b5": "s6"}


def signs():
    def disc(name, n, seed, fn):
        c = Canvas(n, n, None, seed); yy, xx = grid(c); r = np.hypot(xx - n / 2 + .15, yy - n / 2 + .15); fn(c, xx - n / 2 + .15, yy - n / 2 + .15, r, r < n / 2 - .2); c.save(name, .3)
    def ped(c, x, y, r, m):      # 보행자 전용: 파란 원에 흰 어른과 아이
        c.a[m] = STEP[PAPER]; c.a[r < 9.1] = STEP["b3"]
        fig = lambda X, Y, k: (np.hypot(x - X, y - Y) < 1.25 * k) | ((np.abs(x - X) < 1.45 * k) & (y > Y + 1.5 * k) & (y < Y + 5.6 * k)) | ((np.abs(np.abs(x - X) - .8 * k) < .55 * k) & (y > Y + 5 * k) & (y < Y + 10. * k)) | ((np.abs(np.abs(x - X) - 2.0 * k) < .42 * k) & (y > Y + 1.7 * k) & (y < Y + 5.4 * k))
        c.a[fig(-1.6, -5.8, 1.) & (r < 8.3)] = STEP[PAPER]; c.a[fig(3.2, -1.2, .62) & (r < 8.3)] = STEP[PAPER]; c.a[(np.abs(x - 1.1) < 1.1) & (np.abs(y - .4 + x * .1) < .4)] = STEP[PAPER]
    disc("pz_ped", 19.2, 8850, ped)
    def hyd(c, x, y, r, m): c.a[m] = STEP["r3"]; c.a[(r < 9) & (r > 8.4)] = STEP[PAPER]; c.text("消火栓", 9.5, 9.6, 5.2, PAPER, None, "go", bold=1)
    disc("pz_hyd", 19.2, 8851, hyd)
    c = Canvas(14, 8, PAPER, 8852); c.edge(0, 0, 14, 8, None, "s4", .34); c.text("自転車を除く", 7, 2.4, 2.2, "k1", None, "go"); c.text("11−20", 7, 5.6, 3.4, "k1", None, "go"); c.save("pz_sub", .3)
    k = .56; c = Canvas(26 * k, 23 * k, None, 8853); yy, xx = grid(c); xx, yy = xx / k, yy / k; e = 12.6 * (1 - yy / 22.6); m = (np.abs(xx - 12.85) < e) & (yy < 21.5) & (yy > .2); c.a[m] = STEP[PAPER]; m = (np.abs(xx - 12.85) < e - 1.25) & (yy > .95); c.a[m] = STEP["r3"]; c.text("止まれ", 13 * k, 4.8 * k, 5.4 * k, PAPER, None, "go", bold=1); c.text("STOP", 13 * k, 9.8 * k, 3.4 * k, PAPER, None, "go"); c.save("pz_stop", .3)      # 멈춤은 작은 보조 표지
    for name, k, hi, lo in (("pz_red", "r2", "r3", "r0"), ("pz_steel", "s4", "s5", "s2"), ("pz_green", "t3", "t4", "t1"), ("pz_ivory", "s6", "s6", "s4"), ("pz_black", "k1", "k2", "k0")):
        c = Canvas(6, 64, k, 8854); c.rect(1, 0, 1.4, 64, hi); c.rect(4.4, 0, 1.6, 64, lo); c.specks(0, 0, 6, 64, 12); [c.rect(c.d.uniform(0, 5), c.d.uniform(0, 62), .6, c.d.uniform(.6, 2), "w2") for _ in range(4)]; c.save(name)
    # 가드레일
    c = Canvas(128, 10.5, PAPER, 8855); [c.rect(0, y, 128, h, k) for y, h, k in ((0, .7, "s6"), (2.2, 1.2, "s5"), (3.4, 1.4, "s3"), (4.8, .9, "s4"), (5.7, 1., "s6"), (8, 1.2, "s5"), (9.2, 1.3, "s3"))]; [(c.rect(x, 0, .34, 10.5, "s2"), [c.rect(x + 1.4, y, .8, .8, "s2") for y in (1.2, 7)]) for x in (0, 64)]; c.drips(0, 5, 128, 24, 5); [c.rect(c.d.uniform(0, 126), c.d.choice([4., 9.2]), c.d.uniform(1, 4), .5, "w4") for _ in range(12)]; c.save("pz_guard", .5)
    # 노란 틀의 할인 표 가게 간판. 먹판마다 파는 것을 세로로 적었다
    names = ("切手・印紙", "新幹線切符", "旅行券", "テレカ", "ビール券", "商品券"); w, h = 25, 66; c = Canvas(w * 6 + 2, h, "o3", 8856); c.edge(0, 0, w * 6 + 2, h, "o4", "o1", .7)
    for i, t in enumerate(names):
        x = 3.6 + i * w; c.rect(x, 5, w - 5.2, h - 9, "k2"); c.edge(x, 5, w - 5.2, h - 9, "k0", "s1", .5); size = 17.5 if len(t) < 5 else 13.2; c.text(t, x + (w - 5.2) / 2, 5 + (h - 9) / 2, size, PAPER, None, "go", down=True, gap=-2.6 if len(t) < 5 else -2.4, bold=2)
        c.drips(x, 5, w - 5.2, 8, 20); c.shift(x, h - 16, w - 5.2, 11, -1, None) if i == 1 else None
    c.fade(0, h - 9, w * 6, 9, -1, 0., .6); c.drips(0, 0, w * 6, 40, 14); c.save("pz_ticket", .5)
    c = Canvas(120, 15, PAPER, 8857); c.edge(0, 0, 120, 15, None, "s3", .5); c.text("金券ショップ しおかぜ", 60, 7.4, 9., "r2", None, "go", bold=1); c.drips(0, 1, 120, 30, 9); c.save("pz_shopname", .4)
    c = Canvas(18, 30, None, 8858); c.rect(1.5, 0, 15, 19, "b3"); c.edge(1.5, 0, 15, 19, "b4", "b1", .5); c.ring(9, 7, 5, PAPER, "r3"); c.text("車両", 9, 6.8, 3.6, PAPER, None, "go"); c.text("通行止", 9, 15.4, 4., PAPER, None, "go", bold=1); [c.rect(x, 19, 1.2, 11, "b2") for x in (2.4, 14.4)]; c.save("pz_stand", .4)      # 접이 안내판


def walls():
    """흰 은행과 그 옆의 세모 창 카페"""
    c = Canvas(128, 96, "s6", 8870); [c.rect(0, y, 128, .34, "s4") for y in (0, 48)]; [c.rect(x, 0, .34, 96, "s5") for x in (0, 64)]; c.drips(0, 0, 128, 40, 50); c.specks(0, 0, 128, 96, 50); c.save("pz_white", .4)
    c = Canvas(128, 64, "s5", 8871); [c.rect(x, 0, .5, 64, "s4") for x in range(0, 128, 16)]; c.fade(0, 0, 128, 14, -1, .6, 0.); c.save("pz_soffit", .4)
    # 키 큰 유리: 가리개가 반쯤 내려오고 길 건너 비탈의 집들이 비친다
    w, h = 72, 164; c = Canvas(w * 4, h, "b1", 8872); d = c.d; yy, xx = grid(c); y0 = 92 + 5 * np.sin(xx * .05)
    for i in range(4):
        x = i * w; c.rect(x, 0, w, h, "b1"); c.rect(x, 0, w, 58, "s4"); [(c.rect(x + q, 0, .5, 58, "s3"), c.rect(x + q + .5, 0, .5, 58, "s5")) for q in np.arange(0, w, 4.)]; c.light(x, 0, w, 58, 24)
    hill = (yy > y0 - 26 - 8 * np.sin(xx * .021 + 1)) & (yy > 58) & (yy < 118); c.a[(yy > 58) & (yy < 118)] = STEP["o3"]; c.a[(yy > 58) & (yy < 72)] = STEP["v4"]; c.a[hill] = STEP["g1"]
    for _ in range(38):      # 비친 집들
        x, y, a, b = d.uniform(0, w * 4 - 10), d.uniform(84, 106), d.uniform(5, 10), d.uniform(3.5, 6); c.rect(x, y, a, b, d.choice(["s2", "w2", "s1", "v2", "s2"])); c.rect(x - 1, y - 1.8, a + 2, 2, d.choice(["k2", "b2", "r1"])); [c.rect(x + q, y + 2, 1.4, 1.8, "k1") for q in np.arange(1.4, a - 1.5, 3)]
    c.shift(0, 58, w * 4, 60, -1); c.rect(0, 118, w * 4, h - 118, "k2")
    for i in range(4):      # 안쪽: 창구와 불빛
        x = i * w; c.rect(x + 4, 130, w - 8, 14, "w2"); c.rect(x + 4, 129, w - 8, 1.2, "w4"); [c.rect(x + q, 121, 8, 1.4, "o5", 170) for q in (10, 30, 50)]; c.rect(x + 14, 133, 12, 10, d.choice(["t3", "b3", "w3"])); c.rect(x + 40, 124, 9, 14, "s5", 30); c.rect(x + 41.5, 126, 6, 6, d.choice(["r3", "b3", "g4"]))
    for q in range(8): c.shift(q * 36 + d.uniform(2, 20), 58, d.uniform(2, 7), h - 58, 1)
    for i in range(9): x = i * 36 - .9; c.rect(x, 0, 1.8, h, "k1"); c.rect(x, 0, .4, h, "s2")
    for y in (0, 57, 113, h - 2): c.rect(0, y, w * 4, 1.8, "k1"); c.rect(0, y, w * 4, .4, "s2")
    c.save("pz_glass", .4)
    c = Canvas(256, 46, "b2", 8873); [(c.rect(x, 0, 30, 46, d.choice(["b2", "b1", "b3"])), c.rect(x + 2, 0, d.uniform(8, 20), 46, "b3"), c.fade(x, 22, 30, 24, -1, 0., .9)) for x in range(0, 256, 32)]; [c.rect(x - .8, 0, 1.6, 46, "k1") for x in range(0, 257, 32)]; c.rect(0, 0, 256, 1, "k1"); c.rect(0, 45, 256, 1, "k1"); [c.rect(x + 3, 4, 22, 2, "o5", 120) for x in (64, 160)]; c.save("pz_ribbon", .4)
    # 현관: 청동빛 차양과 자동문
    c = Canvas(104, 16, "w1", 8874); c.edge(0, 0, 104, 16, "w3", "k0", .6); c.text("汐見信用金庫  駅前支店", 52, 8, 6.4, "o5", 110, "go"); c.save("pz_bank_eave", .4)
    c = Canvas(104, 84, "b1", 8875)
    for i in range(4): x = i * 26; c.rect(x + 1, 0, 24, 84, "b2"); c.rect(x + 3, 4, 20, 76, "k2"); c.rect(x + 5, 10, 16, 8, "o4", 130); c.rect(x + 3, 46, 20, 9, "t3"); c.text(("引く", "ATM", "自動", "押す")[i], x + 13, 50.4, 4., PAPER, None, "go"); c.shift(x + 5, 4, 5, 76, 1)
    [c.rect(x - .7, 0, 1.4, 84, "s3") for x in range(0, 105, 26)]; c.save("pz_bank_door", .4)
    c = Canvas(22, 118, "t2", 8876); c.edge(0, 0, 22, 118, "t4", "t0", .7); c.ring(11, 12, 7, PAPER, "t3"); c.text("汐", 11, 12, 8, PAPER, 90, "min", bold=1); c.text("汐見信用金庫", 11, 68, 11, PAPER, 120, "go", down=True, gap=1, bold=1); c.g[:] = np.maximum(c.g, 16); c.save("pz_bank_sign", .4)
    c = Canvas(26, 52, "s5", 8877); c.edge(0, 0, 26, 52, "s6", "s2", .6); c.rect(2, 2, 22, 11, "t2"); c.text("ご案内", 13, 7.4, 5.4, PAPER, None, "go"); [c.rect(3, y, 20, 8, k) for y, k in ((16, "o5"), (26, "b4"), (36, "p2"))]; [c.rect(4, y + 5, 14, .7, "k2") for y in (16, 26, 36)]; c.save("pz_board", .4)
    c = Canvas(96, 16, "s3", 8878); c.rect(0, 0, 96, 1.4, "s5"); c.rect(0, 1.4, 96, .5, "k3"); c.specks(0, 0, 96, 16, 60); c.fade(0, 9, 96, 7, -1, 0., .7); c.save("pz_step")
    # 세모 창 카페: 회칠 벽을 비스듬히 갈라 붉은 널살과 유리를 끼웠다
    w, h = 180, 190; c = Canvas(w, h, "s5", 8879); yy, xx = grid(c); d = c.d; c.specks(0, 0, w, h, 120); wood = (yy > 18) & (yy < 118) & (xx > 26 + (yy - 18) * .10) & (xx < 160 - (yy - 18) * .52); c.a[wood] = STEP["w2"]
    c.a[wood & (xx % 4.2 < 1.)] = STEP["k1"]; c.a[wood & (xx % 4.2 > 1.) & (xx % 4.2 < 1.5)] = STEP["r1"]; c.a[wood & (yy % 33 < 1.6)] = STEP["w1"]; low = (yy >= 118) & (yy < 186) & (xx > 30) & (xx < 142); c.a[low] = STEP["w3"]
    beam = (np.abs(xx - (167 - (yy - 14) * .50)) < 8) & (yy > 14); c.a[beam] = STEP["w4"]; c.a[(np.abs(xx - (159.4 - (yy - 14) * .50)) < .6) & (yy > 14)] = STEP["w2"]; c.a[(xx < 26) | (yy < 14)] = STEP["s4"]; c.rect(0, 0, w, 9, "k2"); c.rect(0, 9, w, 1.2, "k0"); [c.rect(x, 0, .5, 9, "k0") for x in range(0, w, 14)]
    c.rect(44, 124, 34, 62, "w1"); c.edge(44, 124, 34, 62, "w3", "k0", .7); c.rect(48, 128, 26, 40, "o3", 92); [c.rect(x, 128, .8, 40, "w1") for x in (56.5, 65)]; [c.rect(48, y, 26, .8, "w1") for y in (141, 154)]; c.rect(74.5, 154, 1.2, 8, "o4")
    c.rect(86, 130, 34, 26, "o3", 84); c.edge(86, 130, 34, 26, "w1", "w1", 1.2); c.rect(102, 130, 1.2, 26, "w1"); [c.rect(x, 146 - q, 5, 10 + q, "k2") for x, q in ((88, 2), (95, 5), (105, 1), (112, 4))]; c.rect(83, 157, 40, 2.4, "w1"); c.text("喫茶 三角窓", 103, 122.8, 7., "w1", None, "min", bold=1)
    c.rect(146, 134, 14, 18, "s6"); c.edge(146, 134, 14, 18, "w2", "w2", .7); [c.rect(148.4, y, 9, .5, "k2") for y in range(138, 150, 2)]; c.drips(0, 10, w, 90, 50); c.fade(0, 164, w, 26, -1, 0., .6); c.save("pz_cafe", .5)
    c = Canvas(96, 128, "s5", 8880); c.specks(0, 0, 96, 128, 90); c.drips(0, 0, 96, 60, 70); [c.line(c.d.uniform(5, 90), c.d.uniform(10, 90), c.d.uniform(5, 90), c.d.uniform(40, 120), "s3", None, .34) for _ in range(3)]; c.fade(0, 96, 96, 32, -1, 0., .7); c.save("pz_plaster", .5)
    c = Canvas(16, 46, PAPER, 8881); c.edge(0, 0, 16, 46, "s6", "s3", .5); c.text("なぎさ内科", 8, 19, 6., "b2", None, "go", down=True, gap=-.6, bold=1); c.text("この先100m", 8, 41, 2.6, "r3", None, "go"); c.save("pz_clinic", .4)


def gate():
    """어귀의 세모 간판(원본 N296): 세로 골이 진 흰 철판, 도톰한 먹빛 글자. 이름은 지어낸 것"""
    w, h = 262, 74; c = Canvas(w, h, None, 8890); H, W = c.a.shape; yy, xx = grid(c); top = .4 + 41 * np.abs(xx - w / 2) / (w / 2); m = yy >= top; q = xx % 4
    c.a[m] = STEP["s6"]; c.a[m & (q > 2.5)] = STEP["s5"]; c.a[m & (q > 3.6)] = STEP["s3"]; c.a[m & (yy < top + 2.2)] = STEP["s5"]; c.a[m & (yy > top + 2.2) & (yy < top + 2.8)] = STEP["s2"]; c.a[m & (yy > h - 1.6)] = STEP["s4"]
    keep = c.a == 255; c.drips(4, 20, w - 8, 60, 22); c.specks(0, 40, w, 34, 40); c.a[keep] = 255; c.save("pz_gable", .5)
    c = Canvas(128, 74, "s4", 8891); yy, xx = grid(c); c.a[yy % 4 > 3.5] = STEP["s2"]; c.a[(yy % 4 > 3.1) & (yy % 4 <= 3.5)] = STEP["s3"]; c.fade(0, 0, 128, 40, -1, .7, 0.); c.save("pz_lining", .4)
    for i, ch in enumerate("汐見本通り"): c = Canvas(29, 32, None, 8892 + i); c.text(ch, 14.5, 15.6, 26, "b0", None, "go", bold=3); c.save(f"pz_g{i}", .25)
    # 흰 페인트를 칠한 블록 벽. 볕에 누레지고 그늘진 쪽은 푸르스름하다. 군데군데 벗겨져 시멘트가 드러난다
    w, h = 224, 134; c = Canvas(w, h, "s5", 8897); d = c.d; bw, bh = 12.5, 6.1
    for j in range(int(h / bh) + 1):
        for i in range(-1, int(w / bw) + 1):
            x, y = i * bw + (j % 2) * bw / 2, j * bh; c.rect(x, y, bw, bh, d.choice(["s5", "s5", "s5", "s6", "s6", "b5", "s4"])); c.rect(x, y + bh - .45, bw, .45, "s3"); c.rect(x, y, .4, bh, "s4"); c.rect(x + .4, y, bw - .4, .32, "s6")
    for _ in range(46):
        x, y, a = d.uniform(0, w - 10), d.uniform(0, h - 6), d.uniform(2, 9); c.rect(x, y, a, d.uniform(.8, 3.4), d.choice(["s3", "s4", "b4", "s3"])); c.rect(x + .5, y - .4, a, .4, "s6")
    c.drips(0, 0, w, 90, 40); c.fade(0, h - 30, w, 30, -1, 0., .8); c.specks(0, 0, w, h, 120); c.save("pz_block", .6)


def draw(): ground(); stones(); signs(); walls(); gate()
