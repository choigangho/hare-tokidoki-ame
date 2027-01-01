"""상점가 어귀 북쪽 담의 안내판 세 칸: 알림, 상점가 지도, 행사(Plaza.gd 의 notice_board). 이름은 yq_ 로 시작한다.
지도의 가게 자리는 game/pixel/shops/*.gd 의 LOT 을 읽어 그리므로 거리의 실제 차례와 같다."""
import re
import numpy as np
from brush import ROOT, Canvas, STEP
from own.family import S

H = 42.88
TRADES = {"game": "ゲーム", "bag": "かばん", "barber": "理髪", "book": "本", "butcher": "精肉", "camera": "カメラ", "clock": "時計", "curio": "骨董", "dagashi": "駄菓子", "flower": "花", "fish": "金魚", "oden": "おでん", "drug": "薬", "press": "印刷", "record": "レコード", "sake": "酒", "shoe": "くつ", "skewer": "串焼", "studio": "写真", "tailor": "洋服", "taiyaki": "たい焼", "tea": "お茶", "toy": "おもちゃ", "umbrella": "傘"}


def lots():
    out = []
    for f in sorted((ROOT / "game/pixel/shops").glob("*.gd")):
        t = f.read_text(); a = re.search(r"const LOT := \[([^\]]+)\]", t); b = re.search(r'trade = "(\w+)"', t)
        if a and b: x0, x1, side = map(float, a.group(1).split(",")); out.append((x0, x1, side, TRADES.get(b.group(1), "")))
    return out + [(-28.6, -23.6, 1., "ラーメン")]


def felt(name, w, seed, k="t"):
    c = Canvas(w, H, k + "2", seed, scale=S); d = c.d; c.specks(0, 0, w, H, int(w * 9), -1, 1); c.specks(0, 0, w, H, int(w * 4), 1, 1)
    c.fade(0, 0, w, 7, -1, .8, 0); c.fade(0, 30, w, 13, -1, 0, .5)
    for _ in range(26): c.rect(d.uniform(1, w - 1), d.uniform(1, H - 1), .2, .2, k + "0")      # 지난 종이를 뗀 압정 자국
    return c


def paper(c, x, y, w, h, k="s6", pins=2):
    c.shift(x + .35, y + .45, w, h, -2); c.rect(x, y, w, h, k); c.rect(x + w - .2, y, .2, h, "s4"); c.rect(x, y + h - .2, w, .2, "s4")
    return [(x + .8, y + .7), (x + w - .8, y + .7)][:pins] if pins > 1 else [(x + w / 2, y + .7)]


def pin(c, spots, k="r3"):
    for x, y in spots: c.rect(x - .25, y - .2, .6, .6, "k2"); c.rect(x - .3, y - .3, .5, .5, k); c.rect(x - .3, y - .3, .17, .17, "s6")


def lines(c, x, y, w, n, step=1.15, k="s2"):
    for i in range(n): c.rect(x, y + i * step, w * (1 if i < n - 1 else c.d.uniform(.4, .8)), .28, k)


def lantern(c, x, y, r, k="r"):
    yy, xx = np.mgrid[0:c.a.shape[0], 0:c.a.shape[1]] / c.s; m = ((xx - x) / r) ** 2 + ((yy - y) / (r * 1.12)) ** 2
    c.a[m < 1] = STEP[k + "3"]; c.a[(m < .55)] = STEP[k + "4"]; c.a[(m < 1) & ((yy - y) % (r * .36) < .17)] = STEP[k + "2"]
    c.rect(x - r * .45, y - r * 1.25, r * .9, .5, "k2"); c.rect(x - r * .45, y + r * 1.0, r * .9, .5, "k2")


def news():
    w = 39.68; c = felt("yq_news", w, 2211); d = c.d
    p = paper(c, 2, 2, 20, 14.2); c.rect(2, 2, 20, 3.2, "b2"); c.text("七月の行事", 12, 3.7, 2.1, "s6"); pin(c, p)      # 달력
    for i in range(7): c.rect(3 + i * 2.6, 6.2, .18, 9, "s4")
    for j in range(6): c.rect(3, 6.2 + j * 1.8, 18.2, .18, "s4")
    for j in range(5):
        for i in range(7):
            if 3 <= j * 7 + i < 34: c.rect(3.4 + i * 2.6, 6.7 + j * 1.8, .7, .5, "r3" if i == 0 else "b3" if i == 6 else "s2")
    for i, j, k in ((3, 1, "o3"), (6, 1, "r3"), (6, 2, "r3"), (0, 2, "b3"), (6, 3, "r3")): c.rect(4.3 + i * 2.6, 7.0 + j * 1.8, 1.1, .7, k)
    p = paper(c, 24.2, 2.6, 13, 18.4); c.rect(25, 4.4, 11.4, 3, "o3"); c.text("お願い", 30.7, 5.9, 2.1, "k1"); pin(c, p)      # 점자 블록 위에 물건을 두지 말 것
    for i in range(4): c.rect(26 + i * 2.5, 9, 2.3, 2.3, "o3"); [c.rect(26.25 + i * 2.5 + a * .5, 9.25, .25, 1.8, "o5") for a in range(4)]
    c.text("点字ブロックに", 30.7, 13, 1.55, "k2"); c.text("物を置かないで", 30.7, 15.1, 1.55, "k2"); c.text("ください", 30.7, 17.2, 1.55, "k2"); lines(c, 27, 19, 7.4, 1)
    p = paper(c, 2.6, 18.6, 9.4, 12.6); c.text("自転車は", 7.3, 21, 1.6, "b1"); c.text("押して", 7.3, 23.2, 1.9, "b1"); lines(c, 4, 25.4, 6.6, 4); pin(c, p, "b3")
    p = paper(c, 13.4, 18, 9.4, 12.6, "w6"); c.text("清掃の日", 18.1, 20.4, 1.7, "t1"); c.text("第一日曜 朝七時", 18.1, 22.7, 1.2, "k2"); lines(c, 14.8, 24.6, 6.6, 4); pin(c, p, "o3")
    p = paper(c, 24.6, 22.8, 11.6, 15.6, "s6", 1); c.text("さがしています", 30.4, 25.2, 1.45, "r2"); c.rect(26.4, 26.8, 8, 6.2, "s4"); pin(c, p)      # 고양이를 찾는 벽보
    yy, xx = np.mgrid[0:c.a.shape[0], 0:c.a.shape[1]] / c.s; m = ((xx - 30.4) / 2.3) ** 2 + ((yy - 31) / 1.8) ** 2 < 1; h = ((xx - 30.4) / 1.5) ** 2 + ((yy - 29.3) / 1.25) ** 2 < 1; e = (np.abs(np.abs(xx - 30.4) - .95) < .42) & (yy > 27.4) & (yy < 29)
    c.a[m | h | e] = STEP["o3"]; c.a[(m | h) & (np.sin(xx * 5) > .55)] = STEP["o2"]; [c.rect(30.3 + s * .55, 29.0, .3, .5, "k1") for s in (-1, 1)]; lines(c, 26.6, 34.2, 7.6, 3)
    p = paper(c, 3, 33, 9, 7.6, "s6"); c.text("定休日", 7.5, 34.9, 1.4, "k2"); lines(c, 4.2, 36.4, 6.6, 3); pin(c, p, "b3")
    p = paper(c, 13.8, 32.6, 9, 8, "s5"); c.text("おとしもの", 18.3, 34.6, 1.25, "k2"); lines(c, 15, 36.2, 6.4, 3); pin(c, p)
    c.drips(0, 0, w, 6, 8, -1); c.save("yq_news", .35)


def chart():
    w = 62.72; c = Canvas(w, H, "s6", 2212, scale=S); d = c.d; c.fade(0, 0, w, H, -1, .22, .05); c.edge(.6, .6, w - 1.2, H - 1.2, "s5", "s4", .2)
    c.rect(0, 0, w, 5.4, "t2"); c.text("商店街のご案内", w / 2, 2.75, 3.0, "s6", bold=.15)
    X = lambda x: 6.4 + (x + 29) * .742      # 거리의 x 를 판의 자리로
    N, R, Q = 17.0, 24.0, 30.0
    c.rect(1.4, 7.4, w - 2.8, 2.5, "s4"); [c.rect(x, 8.55, 1.5, .25, "s6") for x in np.arange(2.2, w - 3, 2.8)]; c.text("大通り", 56.5, 8.65, 1.35, "k2")      # 큰길
    c.rect(X(-29), R, X(43.5) - X(-29), Q - R, "w5"); c.rect(1.4, R, X(-29) - 1.4, Q - R, "s5"); c.rect(1.4, 9.9, 3.6, R - 9.9, "s5")
    for x0, x1, side, word in lots():      # 북쪽 줄과 남쪽 줄
        a, b = X(x0) + .12, X(x1) - .12; y, h = (N - 3.2, R - N + 3.0) if side < 0 else (Q + .2, 10.0)
        k = {"ラーメン": "p2", "たい焼": "o4", "おでん": "o4", "串焼": "o4", "駄菓子": "o4", "お茶": "t4", "薬": "t4", "花": "t4", "金魚": "b4"}.get(word, "s5"); c.slab(a, y, b - a, h, k, "s6", "s3")
        n = len(word); size = min(1.75, (b - a) * .78, (h - .8) / n * .82)
        if (b - a) > n * 1.55: c.text(word, (a + b) / 2, y + h / 2, 1.55, "k1")
        else: c.text(word, (a + b) / 2, y + h / 2, size, "k1", down=True, gap=-1.7)
    c.text("アーケード", X(8), (R + Q) / 2, 1.5, "w2", gap=0)
    a = X(-14.7); b = X(-11.8); c.rect(a, 6.2, b - a, R - 6.2, "b3"); [c.rect(a + .2, y, b - a - .4, .25, "s5") for y in np.arange(10.4, R - .4, .75)]; c.text("歩道橋", b + 3.0, 11.0, 1.3, "b1"); c.text("山手へ", b + 3.0, 12.7, 1.3, "b1")      # 육교
    y = (R + Q) / 2 + 1.1; c.rect(1.6, y, 3.2, .45, "o3"); c.rect(4.6, 11.2, .45, y - 11.0, "o3"); c.rect(4.6, 11.2, X(-15.3) - 4.6, .45, "o3")      # 점자 블록이 깔린 길
    c.ring(3.1, 20.6, .8, "r2", "r3"); c.text("現在地", 3.3, 22.8, 1.3, "r2"); 
    c.rect(44, 11.3, 1.6, .45, "o3"); c.text("点字ブロック", 50.9, 11.55, 1.35, "k2")
    c.drips(0, 0, w, 7, 9, -1); [c.ring(x, y, .4, "w2", "s4") for x in (1.2, w - 1.2) for y in (1.2, H - 1.2)]; c.save("yq_map", .35)


def fest():
    w = 39.68; c = felt("yq_fest", w, 2213); d = c.d
    x, y, a, b = 2, 2, 17, 24; p = paper(c, x, y, a, b, "b1"); c.fade(x, y + 12, a, 12, 1, 0, 1.); [c.rect(x + d.uniform(.6, a - .6), y + d.uniform(.5, 16), q, q, "s6") for q in [.17] * 50 + [.34] * 12]      # 칠석
    for k in range(5): u = x + 2 + k * 3.2; c.line(u, y + .5, u + .5, y + 17 - k % 2 * 3, "t4", None, .25); [(c.line(u + .2, y + q, u + 2.0, y + q + 1.5, "t5", None, .3), c.rect(u - .9, y + q + .8, .9, 2.5, ["r4", "o4", "s6", "p2", "b4"][(k + int(q)) % 5])) for q in (3, 7.5, 12)]
    c.rect(x + 1.2, y + 17.3, a - 2.4, 5.4, "s6"); c.text("七夕まつり", x + a / 2, y + 19.2, 2.3, "b1", bold=.12); c.text("七月七日 夕六時", x + a / 2, y + 21.5, 1.25, "r2"); pin(c, p, "s6")
    x = 20.8; a = 17; p = paper(c, x, y, a, b, "o5"); c.rect(x + .6, y + .6, a - 1.2, 15, "k2"); [lantern(c, x + 3 + i * 3.7, y + 4.6 + (i % 2) * 1.0, 1.55) for i in range(4)]; c.line(x + .6, y + 2, x + a - .6, y + 2.3, "w4", None, .2)      # 토요 야시장
    for i in range(3): u = x + 1.4 + i * 5; c.rect(u, y + 9, 4.4, 1.5, ["r3", "b3", "r3"][i]); [c.rect(u + q * 1.1, y + 9, .55, 1.5, "s6") for q in range(4)]; c.rect(u + .3, y + 10.5, 3.8, 2.6, "o4"); c.rect(u + .3, y + 12.4, 3.8, 2, "w3")
    c.text("土曜夜市", x + a / 2, y + 18.3, 3.2, "r2", bold=.2); c.text("毎週土曜 六時から", x + a / 2, y + 21.7, 1.3, "k2"); pin(c, p, "s6")
    x, y, a, b = 2.6, 28.4, 13.4, 12; p = paper(c, x, y, a, b, "s6"); c.rect(x + .6, y + .6, a - 1.2, 5.6, "b3"); [c.line(x + 1 + i * 2.6, y + 5, x + 2.3 + i * 2.6, y + 4.2, "s6", None, .25) for i in range(5)]      # 일요 아침장
    yy, xx = np.mgrid[0:c.a.shape[0], 0:c.a.shape[1]] / c.s; m = ((xx - x - 6) / 3.2) ** 2 + ((yy - y - 3) / 1.1) ** 2 < 1; c.a[m | ((xx > x + 8.6) & (xx < x + 10.4) & (np.abs(yy - y - 3) < (xx - x - 8.4) * .7))] = STEP["s5"]; c.rect(x + 3.9, y + 2.6, .35, .35, "k1")
    c.text("日曜朝市", x + a / 2, y + 8.1, 2.1, "b1", bold=.1); c.text("朝六時 広場にて", x + a / 2, y + 10.4, 1.3, "k2"); pin(c, p)
    x, y, a, b = 18, 27.6, 9.4, 13; p = paper(c, x, y, a, b, "w6"); c.text("町の", x + a / 2, y + 2.4, 1.5, "k2"); c.text("写真展", x + a / 2, y + 4.8, 2.1, "k2"); c.slab(x + 1.4, y + 6.6, 6.6, 4.4, "s3", "s5", "k2"); c.rect(x + 1.9, y + 9, 5.6, 1.5, "s1"); c.line(x + 2, y + 9, x + 5, y + 7.5, "s1", None, .8); pin(c, p)
    x, y, a, b = 29, 28.2, 8.8, 12.4; p = paper(c, x, y, a, b, "s6"); c.text("スタンプ", x + a / 2, y + 2.3, 1.45, "r2"); c.text("ラリー", x + a / 2, y + 4.3, 1.45, "r2"); [c.ring(x + 2.1 + i * 2.3, y + 7 + j * 2.4, .9, "r3", "p2" if (i + j) % 2 else None) for i in range(3) for j in range(2)]; pin(c, p)
    c.drips(0, 0, w, 6, 8, -1); c.save("yq_fest", .35)


def draw():
    c = Canvas(64, 12, "w2", 2204, scale=S); [c.shift(c.d.uniform(-6, 60), c.d.uniform(0, 12), c.d.uniform(6, 30), .25, c.d.choice([-1, 1, 1])) for _ in range(60)]; c.save("yq_wood", .6)
    news(); chart(); fest()
