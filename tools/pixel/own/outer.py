"""상점가 어귀 바깥의 가까운 것들: 화분과 잎, 은행 타일, 블록 담에 붙은 것. Outer.gd 가 세운다. 이름은 모두 ot_ 로 시작한다.
카메라가 코앞까지 가는 자리라 1 m 에 192점(한 눈금에 여섯 점)으로 찍는다. 안쪽 가게를 볼 때와 화면에서 점 굵기가 같다. 상호는 모두 지어냈다."""
import numpy as np
from brush import Canvas as Base, HUSH, STEP, CLEAR, mottle
FINE = 6
PAPER = "s6"


def Canvas(w, h, fill=None, seed=1): return Base(w, h, fill, seed, FINE)
def grid(c): H, W = c.a.shape; return (np.mgrid[0:H, 0:W] + .5) / float(c.s)
def noise(c, fx, fy, seed=0): return mottle(*c.a.shape, fx * 3 / c.s, fy * 3 / c.s, seed)
def ink(c, m, k): c.a[m] = STEP[k]


# ---- 잎 한 장씩
def blade(name, w, h, wide, tip, tones, rib, seed, wave=0., notch=None):
    """점 w×h 의 잎. wide 는 가장 넓은 자리(0 밑~1 끝), tip 은 끝이 뾰족한 정도. 왼쪽이 밝고 잎맥이 지나며 물방울이 맺힌다."""
    c = Canvas(w / FINE, h / FINE, None, seed); H, W = c.a.shape; y, x = np.mgrid[0:H, 0:W] + .5; t = 1 - y / H; u = (x - W / 2) / (W / 2)
    r = np.where(t < wide, np.sin(np.clip(t / wide, 0, 1) * np.pi / 2) ** .7, np.cos(np.clip((t - wide) / (1 - wide), 0, 1) * np.pi / 2) ** tip) * .98
    if notch: r = r * (1 - notch * (np.sin(t * np.pi * 9) > .3))
    m = np.abs(u) < r; tone = np.clip(np.round(1.6 - u * 1.1 + .7 * (t - .5) + (mottle(H, W, .23, .19, seed) - .5) * 1.6), 0, len(tones) - 1).astype(int)
    c.a[m] = np.array([STEP[k] for k in tones])[tone][m]
    vein = (np.abs((np.abs(u) * W * .32 + y) % 5.2) < 1.0) & (np.abs(u) > .12); c.a[m & vein] = STEP[tones[max(0, 1)]]
    c.a[m & (np.abs(u) < 1.1 / W * 1.6)] = STEP[rib]; c.a[m & (np.abs(u) > r - 2.2 / W) & (u < 0)] = STEP[rib]; c.a[m & (np.abs(u) > r - 2.2 / W) & (u > 0)] = STEP[tones[0]]
    d = np.random.default_rng(seed)
    for _ in range(max(1, w * h // 260)):      # 빗물 한 방울: 밝은 점 밑에 그늘
        X, Y = int(d.integers(2, max(3, W - 2))), int(d.integers(H // 4, max(H // 4 + 1, H - 3)))
        if m[Y, X] and m[Y + 1, X]: c.a[Y, X] = STEP["b5"]; c.a[Y + 1, X] = STEP[tones[0]]
    c.save(name, .35)


def bloom(name, n, petals, tones, eye, seed, gap=.82):
    c = Canvas(n / FINE, n / FINE, None, seed); y, x = np.mgrid[0:n, 0:n] + .5 - n / 2; r = np.hypot(x, y) / (n / 2); a = np.arctan2(y, x)
    edge = gap + (1 - gap) * np.cos(a * petals + .4); m = r < edge; tone = np.clip(np.round((1 - r) * 1.3 + (-(x + y) / n) * 1.4 + .8), 0, len(tones) - 1).astype(int)
    c.a[m] = np.array([STEP[k] for k in tones])[tone][m]; c.a[m & (np.cos(a * petals + .4) < -.72) & (r > .22)] = STEP[tones[0]]; c.a[r < .20] = STEP[eye]; c.save(name, .3)


def leaves():
    blade("ot_leaf_camellia", 13, 21, .45, .8, ["g1", "t1", "t2", "g3"], "t3", 1)
    blade("ot_leaf_hydra", 22, 25, .42, .62, ["g1", "g2", "g3", "g3"], "g4", 2, notch=.10)
    blade("ot_leaf_long", 11, 74, .55, .9, ["t0", "t1", "t2", "t2"], "t3", 3)
    blade("ot_leaf_fern", 15, 52, .35, .9, ["g1", "g2", "g3", "g4"], "g4", 4, notch=.62)
    blade("ot_leaf_ivy", 13, 14, .38, .6, ["g1", "t1", "g2", "g3"], "g4", 5, notch=.22)
    blade("ot_leaf_herb", 9, 12, .5, .6, ["g2", "g3", "g3", "g4"], "g4", 6)
    blade("ot_leaf_wilt", 11, 17, .45, .8, ["w1", "w2", "w3", "o1"], "w4", 7)
    bloom("ot_fl_blue", 10, 4, ["b3", "b4", "b4", "b5"], "b5", 11); bloom("ot_fl_violet", 10, 4, ["v3", "v4", "v5", "b5"], "s6", 12); bloom("ot_fl_pink", 10, 4, ["v3", "v5", "v5", "s6"], "s6", 13)
    bloom("ot_fl_red", 9, 5, ["r1", "r2", "r3", "p2"], "o4", 14); bloom("ot_fl_camellia", 17, 6, ["r1", "p0", "p1", "p2"], "o4", 15, .9); bloom("ot_fl_white", 10, 5, ["s4", "s5", "s6", "s6"], "o4", 16)
    c = Canvas(2, 32, "w2", 20); c.rect(0, 0, .6, 32, "w4"); c.rect(1.4, 0, .6, 32, "w1"); c.specks(0, 0, 2, 32, 40, -1, 2); c.save("ot_twig")


# ---- 화분
def pots():
    W, H = 74, 19
    # 토분: 물 마른 자리에 하얗게 백화가 피고 밑동에는 이끼
    c = Canvas(W, H, "w3", 30); n = noise(c, .10, .16, 2); f = noise(c, .5, .4, 4); y, x = grid(c)
    ink(c, n > .55, "o1"); ink(c, n < .30, "r1"); ink(c, (n > .42) & (f > .52), "w4"); ink(c, (f * .6 + n * .4 > .60) & (y > 5), "o1"); ink(c, (n * .45 + f * .55 + .25 * np.exp(-((y - 9) / 3.) ** 2) > .87), "s4"); [c.rect(0, q, W, .17, "r1") for q in (5.6, 6.2)]
    ink(c, (y > H - 5 * noise(c, .22, .01, 6) - 1) & (f > .42), "g2"); c.rect(0, 0, W, 2.7, "w4"); c.rect(0, 0, W, .4, "w5"); c.rect(0, 2.7, W, .34, "w1"); c.specks(0, 0, W, 2.6, 90, -1, 3); c.drips(0, 2, W, 26, 9); c.fade(0, 12, W, 7, -1, 0., .8); c.save("ot_pot_clay", .8)
    # 남빛 유약 화분: 유약이 흘러 멎은 끝에 갈색 맨흙이 드러난다
    c = Canvas(W, H, "b1", 31); n = noise(c, .06, .10, 3); f = noise(c, .45, .30, 5); y, x = grid(c); ink(c, n > .46, "b2"); ink(c, n * .7 + f * .3 > .66, "b3"); ink(c, f * n < .10, "b0")
    end = 14.2 + 2.6 * (noise(c, .10, .0001, 8) - .5) + 2.2 * (noise(c, .36, .0001, 9) - .5); ink(c, y > end, "w3"); ink(c, (y > end) & (f > .55), "w2"); ink(c, (y > end - .55) & (y <= end), "b4"); ink(c, (y > end) & (y < end + .3), "w1")
    for q in (3.2, 9.6): c.rect(0, q, W, .34, "b0"); c.rect(0, q + .34, W, .17, "b3")
    c.rect(0, 0, W, .8, "b4"); c.rect(0, .8, W, .34, "b1"); [c.rect(q, 1.4 + (i % 3) * .7, .5, 9 - (i % 4), "b4") for i, q in enumerate(np.arange(2, W, 9.3))]; [c.rect(q + .7, 2.6, .17, 6, "b5") for q in np.arange(2, W, 9.3)]; c.specks(0, 0, W, H, 120, -1, 3); c.save("ot_pot_glaze", .7)
    # 콩자갈 씻어낸 시멘트 화분: 알갱이가 드러나고 비 맞은 물때가 세로로
    c = Canvas(W, H, "s3", 32); y, x = grid(c); r = np.random.default_rng(3).random((round(H * 3), round(W * 3))); peb = np.kron(r, np.ones((2, 2)))[:c.a.shape[0], :c.a.shape[1]]
    for lo, k in ((.0, "s2"), (.34, "s3"), (.58, "s4"), (.74, "w4"), (.82, "b3"), (.89, "s5"), (.965, "k3")): ink(c, peb > lo, k)
    m = np.zeros(c.a.shape, bool); m[::2, :] |= np.random.default_rng(4).random(c.a[::2].shape) > .55; ink(c, m & (peb < .5), "s1")
    for q in (0, 15.6): c.rect(0, q, W, 2.6 if q == 0 else 3.4, "s4"); c.rect(0, q, W, .34, "s5"); c.rect(0, q + (2.6 if q == 0 else -.34), W, .34, "s1")
    n = noise(c, .30, .012, 7); c.move((slice(None), slice(None)), -1, (n > .60) & (y > 2.6)); c.move((slice(None), slice(None)), -1, (n > .74)); ink(c, (y > H - 6 * noise(c, .16, .01, 5)) & (noise(c, .7, .6, 9) > .50), "g2"); ink(c, (y > H - 4 * noise(c, .16, .01, 5)) & (noise(c, .9, .8, 2) > .62), "g3"); c.specks(0, 0, W, H, 160, -1, 4); c.save("ot_pot_conc", .8)
    # 흙과 이끼, 떨어진 잎
    c = Canvas(24, 24, "w1", 33); f = noise(c, .8, .8, 3); ink(c, f > .55, "w2"); ink(c, f > .74, "k3"); ink(c, noise(c, .2, .2, 6) * .6 + f * .4 > .60, "g2"); ink(c, noise(c, .2, .2, 6) * .6 + f * .4 > .70, "g3"); c.specks(0, 0, 24, 24, 90, -1, 3); [c.rect(c.d.uniform(1, 22), c.d.uniform(1, 22), .8, .5, k) for k in ("o2", "w4", "w5", "o1", "s4", "p1", "p2", "b4") for _ in range(3)]; c.save("ot_soil", .6)
    # 스티로폼 상자(뒷골목 화분)와 나무 상자
    c = Canvas(26, 11, "s6", 34); f = noise(c, .9, .9, 2); ink(c, f > .60, "s5"); ink(c, f < .22, "s5"); c.rect(0, 2.2, 26, .34, "s3"); c.rect(0, 0, 26, .34, PAPER); c.text("鮮魚", 13, 6.4, 4.4, "b3", None, "go", bold=1); c.drips(0, 0, 26, 40, 9); c.drips(0, 2, 26, 12, 9, -2); c.fade(0, 6, 26, 5, -1, 0., .8); ink(c, (noise(c, .3, .3, 6) > .66) & (grid(c)[0] > 7), "g3"); c.save("ot_foam", .5)


# ---- 벽
def tilewall(name, w, h, tw, th, tones, joint, seed, lift=1., stain=60, moss=False):
    """세로로 어긋나게 붙인 타일. 장마다 색이 다르고 윗변에 하늘빛이 맺힌다."""
    c = Canvas(w, h, joint, seed); d = c.d; g = .34
    for j in range(int(np.ceil(h / th))):
        for i in range(-1, int(np.ceil(w / tw)) + 1):
            x, y = i * tw + (j % 2) * tw / 2, j * th; k = d.choice(tones); c.rect(x + g / 2, y + g / 2, tw - g, th - g, k)
            c.shift(x + g / 2, y + g / 2, tw - g, .17, 1); c.shift(x + g / 2, y + th - g / 2 - .34, tw - g, .34, -1); c.shift(x + tw - g / 2 - .17, y + g / 2, .17, th - g, -1)
            if d.random() < .30: c.shift(x + d.uniform(.4, tw * .6), y + .5, d.uniform(.6, tw * .4), .17, 1)
            if d.random() < .02: c.rect(x + d.uniform(0, tw - 1), y + th - 1, 1.1, .7, "s2")
    H, W = c.a.shape; y, x = grid(c); whole = (slice(None), slice(None)); n = noise(c, .16, .010, seed); c.move(whole, -1, (n > .66) & (noise(c, .7, .05, 3) > .40)); c.move(whole, -1, noise(c, .02, .02, seed + 2) > .70)
    c.specks(0, 0, w, h, int(w * h / 90), -1, 3); c.drips(0, 0, w, stain, 40)
    if moss: ink(c, (y > h - 9 * noise(c, .09, .01, 4)) & (noise(c, .5, .5, 8) > .50), "g2"); c.fade(0, h - 16, w, 16, -1, 0., .8)
    c.save(name, .5); return c


def walls():
    # 은행 벽은 쉬는 면이다: 타일은 한 색, 줄눈은 옅게, 얼룩은 넓고 은은하게(사용자 12-31 "정신없음")
    HUSH["ot_tile"] = (.62, .97, .75); w, h = 120, 88; c = Canvas(w, h, "s5", 40); [c.rect(0, q, w, .17, "s4") for q in np.arange(0, h, 4.4)]
    for j, q in enumerate(np.arange(0, h, 4.4)): [c.rect(e + (j % 2) * 5, q, .17, 4.4, "s4") for e in np.arange(0, w, 10)]
    c.move((slice(None), slice(None)), -1, noise(c, .025, .012, 42) * .8 + noise(c, .9, .9, 3) * .2 > .70); c.save("ot_tile", .25)
    tilewall("ot_tile_dark", 90, 44, 3.75, 3.67, ["b1", "b2", "t1", "b2", "b1", "t2"], "k1", 41, stain=30)
    # 갈아 낸 화강암 밑단
    c = Canvas(120, 26, "s2", 42); r = np.random.default_rng(5).random(c.a.shape); y, x = grid(c); ink(c, r > .62, "s3"); ink(c, r > .86, "s4"); ink(c, r > .965, "s5"); ink(c, r < .16, "s1"); ink(c, r < .05, "k2")
    for q in range(0, 120, 24): c.rect(q, 0, .34, 26, "k1"); c.rect(q + .34, 0, .17, 26, "s4")
    c.rect(0, 0, 120, .5, "s5"); c.rect(0, .5, 120, .34, "s4"); c.rect(0, 13, 120, .34, "k1"); c.rect(0, 13.34, 120, .17, "s4"); n = noise(c, .3, .012, 5); c.move((slice(None), slice(None)), -1, n > .62); c.fade(0, 17, 120, 9, -1, 0., .8); ink(c, (y > 26 - 5 * noise(c, .1, .01, 4)) & (noise(c, .7, .7, 8) > .56), "g2"); c.save("ot_granite", .5)
    # 청동 창틀을 두른 은행 창: 안의 창구 불빛, 반쯤 내린 발, 화분, 젖은 유리의 물줄기
    w, h = 62, 74
    for k in range(2):
        c = Canvas(w, h, "w1", 43 + k); d = c.d; y, x = grid(c); c.edge(0, 0, w, h, "w4", "k0", .5); c.edge(1.4, 1.4, w - 2.8, h - 2.8, "k0", "w3", .34)
        for i in range(2):
            X = 3 + i * 28.6; c.rect(X, 3, 27.4, h - 6, "o2", 60); s = c.box(X, 3, 27.4, h - 6); warm = np.clip(1.15 - np.abs(y[s] - 24) / 44 + (noise(c, .05, .05, 3 + i)[s] - .5) * .5, 0, 1); c.a[s] = np.array([STEP[q] for q in ("w2", "w3", "o1", "o2", "o3", "o4")])[(warm * 5.99).astype(int)]; c.g[s] = (20 + warm * 95).astype(np.uint8)
            c.rect(X, 3, 27.4, 1.6, "o5", 210)      # 천장 등
            for q in range(3): c.rect(X + 2 + q * 9, 7.4, 6, .7, "o5", 235); c.rect(X + 2 + q * 9, 8.1, 6, .34, "o3", 130)
            c.rect(X, 46, 27.4, 3., "w3", 50); c.rect(X, 46, 27.4, .5, "o4", 120); c.rect(X, 49, 27.4, h - 52, "w1", 12); [c.rect(X + q, 49, .34, h - 52, "w2", 12) for q in range(3, 27, 5)]
            for q in (4, 15):      # 창구 칸막이와 번호판, 서류
                c.rect(X + q, 30, .5, 16, "w1", 10); c.rect(X + q + 2, 20, 7, 3.4, "k1", 0); c.text(str(d.randint(1, 9)) + "番", X + q + 5.5, 21.7, 2.6, "o5", 220, "go"); c.rect(X + q + 2.5, 43.6, 5, 2.4, d.choice(["s5", "b3", "r2"]), 40); c.rect(X + q + 3, 42.6, 3, 1, "s6", 70)
            if (i + k) % 2: [(c.rect(X + q, 3, 1.5, 39, "s5" if q % 4 else "s4", 74), c.rect(X + q + 1.5, 3, .34, 39, "w2", 20)) for q in np.arange(0, 27, 2.)]; c.rect(X, 42, 27.4, .7, "w2", 0)      # 세로 발
            else:      # 창가 화분
                [c.line(X + 21 + d.uniform(-1, 1), 46, X + 21 + d.uniform(-6, 6), d.uniform(26, 40), d.choice(["g0", "g1", "t0"]), 0, .5) for _ in range(34)]; c.rect(X + 18.6, 43, 5, 3.2, "k1", 0)
            for _ in range(22): q, l = X + d.uniform(.5, 26.5), d.uniform(4, 26); v = d.uniform(3, h - 8 - l); c.shift(q, v, .17, l, 1); c.rect(q, v + l, .34, .5, "o5", 120)      # 흘러내린 빗물
        c.rect(30.4, 1.6, 1.2, h - 3, "w2"); c.rect(30.4, 1.6, .34, h - 3, "w5"); c.rect(1.6, 58, w - 3.2, 1.1, "w2"); c.rect(1.6, 58, w - 3.2, .34, "w5"); c.save(f"ot_bankwin{k}", .3)
    c = Canvas(40, 6, "w2", 46); c.rect(0, 0, 40, .5, "w5"); c.rect(0, .5, 40, .34, "w3"); c.rect(0, 5.3, 40, .7, "k0"); c.specks(0, 0, 40, 6, 60, -1, 3); c.drips(0, 1, 40, 20, 5); c.save("ot_bronze", .6)
    # 벽에 단 알림 상자: 등 하나가 포스터 넉 장을 비춘다
    c = Canvas(58, 42, "w2", 47); c.edge(0, 0, 58, 42, "w5", "k0", .7); c.rect(2, 2, 54, 38, "s4", 70); c.rect(2, 2, 54, 1., PAPER, 250)
    for X, W, fn in ((3.4, 15, 0), (19.6, 18, 1), (39, 15.6, 2)):
        if fn == 0: c.rect(X, 5, W, 32, "b2", 60); c.ring(X + W / 2, 13, 4.6, "o4", "o4", 120); [c.rect(X, 20 + q * 1.4, W, .8, ("b3", "b4", "b3", "b2")[q % 4], 70) for q in range(7)]; c.rect(X + 3, 17.4, 9, 1.2, "k1", 10); c.rect(X + 6, 14.8, 4, 2.8, "s6", 80); c.text("島めぐり", X + W / 2, 33.4, 3.5, PAPER, 110, "min", bold=1)
        if fn == 1: c.rect(X, 4.6, W, 33, "r2", 60); c.rect(X + 1, 5.6, W - 2, 31, "o4", 70); [c.rect(X + 2.4 + q * 5, 11 + (q % 2), 3.4, 4.4, "r3", 90) for q in range(3)]; [c.rect(X + 2.9 + q * 5, 10.4 + (q % 2), 2.4, .5, "k1", 20) for q in range(3)]; c.text("汐見夜市", X + W / 2, 20.6, 4.2, "r1", 60, "min", bold=1); c.text("七月第三土曜", X + W / 2, 26, 2.6, "w1", 60); [c.rect(X + 3, q, 12, .5, "w3", 50) for q in (29, 30.6, 32.2)]
        if fn == 2: c.rect(X, 5.4, W, 15, PAPER, 90); c.text("定期積金", X + W / 2, 8.6, 3.2, "t2", 80); [c.rect(X + 1.6, q, 12, .5, "s3", 60) for q in (12, 13.6, 15.2, 16.8)]; c.rect(X, 22, W, 15.4, "t3", 60); c.text("津波避難", X + W / 2, 26, 3., PAPER, 100); c.text("山側へ", X + W / 2, 31.8, 3.8, "o5", 120, bold=1)
        c.rect(X + .3, 5.4, .7, .7, "r3", 80); c.rect(X + W - 1, 5.4, .7, .7, "b3", 80)
    c.drips(2, 2, 54, 26, 20, 1); c.save("ot_case", .3)


def bits():
    # 전기 계량기, 배관 상자, 우편함, 녹슨 환풍 갓
    c = Canvas(8, 12, "s4", 60); c.edge(0, 0, 8, 12, "s6", "s1", .5); c.ring(4, 4.4, 3.1, "s2", "b4"); c.ring(4, 4.4, 2.4, "s5", "s6"); c.rect(2.2, 3.8, 3.6, 1.1, "k1"); [c.rect(2.5 + q * .85, 4., .5, .7, PAPER) for q in range(4)]; c.rect(2.6, 6, 2.8, .34, "r3"); c.rect(1.4, 8.4, 5.2, 2.4, "s5"); c.text("37−4", 4, 9.6, 1.8, "k1"); c.drips(0, 1, 8, 10, 8); c.save("ot_meter", .5)
    c = Canvas(14, 18, "s4", 61); c.edge(0, 0, 14, 18, "s6", "s1", .5); c.edge(1.4, 1.4, 11.2, 15.2, "s2", "s5", .34); c.rect(11, 8, .9, 2.2, "k2"); c.rect(3.4, 3.4, 5, 3.4, "o4"); c.text("高圧", 5.9, 5.1, 2., "r2", bold=1); c.drips(0, 1, 14, 24, 12); ink(c, noise(c, .3, .3, 4) > .74, "w4"); c.fade(0, 12, 14, 6, -1, 0., .7); c.save("ot_box", .6)
    # 벽에 붙은 법랑 간판과 바랜 종이
    def enamel(name, w, h, face, words, size, col, sub, seed, down=True, fat=1):
        c = Canvas(w, h, face, seed); c.edge(0, 0, w, h, "s6", "k1", .34); c.text(words, w / 2, h * .46 if sub else h / 2, size, col, None, "go", down=down, gap=-.9, bold=fat)
        if sub: c.text(sub, w / 2, h - 3.4, 2.2, col, None, "go")
        n = noise(c, .13, .13, seed); f = noise(c, .7, .7, seed + 1); rim = np.minimum.reduce([grid(c)[1], w - grid(c)[1], grid(c)[0], h - grid(c)[0]]); m = n * .5 + f * .3 + .32 * np.exp(-rim / 1.4) > .74; ink(c, m, "w3"); ink(c, m & (f > .6), "o1"); ink(c, m & (f < .3), "w1"); c.drips(0, 0, w, 14, 12); c.save(name, .5)
    enamel("ot_en_blue", 11, 34, "b2", "しおかぜ味噌", 5.2, PAPER, None, 62); enamel("ot_en_red", 12, 30, "r2", "旅の切符", 6., "o5", None, 63); enamel("ot_en_white", 22, 11, PAPER, "貸間あり", 4.8, "r2", None, 64, False, 0); enamel("ot_en_street", 5, 26, "b2", "汐見一丁目", 3.6, PAPER, None, 65)
    # 낡은 홈통과 물이 떨어지는 처마 쇠
    c = Canvas(12, 64, "w2", 66); y, x = grid(c); ink(c, x < 3, "w4"); ink(c, (x > 1) & (x < 1.6), "w5"); ink(c, x > 8, "w1"); ink(c, noise(c, .4, .1, 3) > .70, "t3"); [c.rect(0, q, 12, 1.1, "w1") or c.rect(0, q, 12, .34, "w4") for q in (0, 21, 42)]; c.specks(0, 0, 12, 64, 60, -1, 3); c.save("ot_pipe", .7)
    # 갓등: 유백색 유리
    c = Canvas(8, 8, "o5", 67); c.g[:] = 235; c.save("ot_bulb", .1)
    c = Canvas(12, 12, "k2", 68); c.rect(0, 0, 12, .5, "s3"); c.specks(0, 0, 12, 12, 30, 1, 2); c.save("ot_iron", .6)
    # 물이 고인 대야, 물뿌리개의 함석
    c = Canvas(40, 14, "s4", 69); y, x = grid(c); ink(c, noise(c, .35, .3, 3) > .58, "s5"); ink(c, noise(c, .35, .3, 3) < .30, "s3"); [c.rect(0, q, 40, .34, "s2") or c.rect(0, q + .34, 40, .34, "s6") for q in (0, 5, 10)]; c.drips(0, 0, 40, 40, 14); ink(c, noise(c, .2, .4, 6) > .76, "w3"); c.save("ot_tin", .6)


def draw(): leaves(); pots(); walls(); bits()
