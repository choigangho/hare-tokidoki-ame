"""목욕탕 옆 두부 가게 あさせ豆腐店(QuietTofu.gd)의 그림과 사람들. 진짜 두부 가게 사진에서 본 것(갈색 포렴의 おとうふ, 길로 난 유리 진열장, 물에 잠긴 두부, 기름에 뜬 유부)을 바탕으로 했다.
상호와 글, 값은 지어낸 것이다."""
import math
import numpy as np
from people import C, V, S_, keys
from brush import CLEAR, Canvas, STEP
from own.family import poly, S
from own.dagashi import shape

T = 1 / 6


def slip(c, x, y, w, h, words, price, ink="r3"):      # 붓으로 쓴 값표
    c.rect(x, y, w, h, "s6"); c.edge(x, y, w, h, "s6", "w5", T); c.text(words, x + w / 2, y + h * .34, h * .36, "k1", None, "min"); c.text(price, x + w / 2, y + h * .74, h * .30, ink)


def fronts():
    c = Canvas(88, 22, None, 400, scale=S); shape(c, [(0, 0), (88, 0), (88, 21.4), (0, 21.4)]); c.rect(0, 0, 88, 21.6, "w2"); c.rect(0, 0, 88, 1, "w1")      # 갈색 포렴
    for i, ch in enumerate("おとうふ"): c.text(ch, 11 + i * 17.6, 11, 13, "s6", None, "min", bold=2)
    c.text("手造り", 82.6, 7.4, 3.2, "s6", None, "min", down=True); c.text("あさせ", 77.4, 11, 3.6, "s6", None, "min", down=True)
    for i in range(1, 5): c.a[round(3 * S):, round(17.6 * i * S) - 1:round(17.6 * i * S) + 1] = CLEAR
    for i in range(18): c.fade(i * 5 + 1, 0, 1.7, 21.6, -1, .1, .5)
    c.g[c.a != CLEAR] = 26; c.save("tf_noren", .3)
    c = Canvas(120, 20, "s5", 401, scale=S); c.specks(0, 0, 120, 20, 70); c.edge(0, 0, 120, 20, "s6", "w3", .8); c.rect(2, 2, 116, .5, "b2"); c.rect(2, 17.5, 116, .5, "b2")      # 양철 간판. 가장자리부터 녹
    for i, ch in enumerate("あさせ豆腐店"): c.text(ch, 25 + i * 15, 10, 12, "b2", None, "min", bold=2)
    c.text("電二四七", 113, 10, 2.6, "r3", None, "min", down=True); c.ring(9, 10, 5, "b3", "s6"); c.rect(6.4, 7.6, 5.2, 4.8, "b3"); c.rect(7.2, 8.4, 3.6, 3.2, "s6")
    d = c.d
    for _ in range(26): x = d.choice([d.uniform(0, 6), d.uniform(112, 119), d.uniform(0, 119)]); y = d.choice([.4, 18.4]); c.rect(x, y, d.uniform(.6, 3), d.uniform(.4, 1.4), "o2"); c.drips(x, y, 1.4, 1, 14)
    c.g[:] = 26; c.save("tf_board", .6)
    c = Canvas(13, 40, "w3", 402, scale=S); c.edge(0, 0, 13, 40, "w5", "w1", .8); c.rect(1.4, 1.4, 10.2, 37.2, "s6", 60); c.text("豆腐", 6.5, 14, 10, "k1", None, "min", down=True, bold=2); c.text("揚", 6.5, 31, 8, "r3", None, "min", bold=1); c.g[:] = 110; c.save("tf_tate", .3)      # 불 켜진 세로 간판
    c = Canvas(19, 26, "w4", 403, scale=S); c.edge(0, 0, 19, 26, "w5", "w2", .7); c.rect(1.2, 1.2, 16.6, 23.6, "k2"); c.text("本日", 9.5, 4.6, 4, "s6", None, "min"); c.text("おから", 9.5, 10, 4.4, "o5", None, "min"); c.text("ご自由に", 9.5, 15, 3, "s6", None, "min"); c.text("鍋ご持参", 9.5, 20.4, 2.7, "p2", None, "min"); c.save("tf_okara", .4)


def goods():
    c = Canvas(84, 34, "k2", 410, scale=S); d = c.d      # 진열장 앞. 유리 안에 불이 켜져 있다
    c.rect(1.4, 1.4, 81.2, 26, "s5", 105); c.rect(1.4, 13.6, 81.2, .8, "s3", 90)
    for y, top in ((13.4, 1.4), (27.2, 14.4)): c.fade(1.4, top, 81.2, 5, -1, .8, 0)
    def tofu(x, y, n, k="s6"):
        for i in range(n): c.rect(x + i * 4.6, y - 3.2, 4.1, 3.2, k, 120); c.shift(x + i * 4.6, y - .6, 4.1, .6, -1); c.shift(x + i * 4.6 + 3.6, y - 3.2, .5, 3.2, -1)
    def age(x, y, n):
        for i in range(n): c.rect(x + d.uniform(-.2, .2), y - 1.1 * (i + 1), 7.4, 1., d.choice(["o4", "o3", "o4"]), 110); c.rect(x + 1, y - 1.1 * (i + 1) + .2, 3, .3, "o5", 120)
    def gan(x, y, n):
        for i in range(n): c.ring(x + 2 + i * 3.6, y - 1.6, 1.6, "w3", "o3", 160); c.rect(x + 1.4 + i * 3.6, y - 2.2, .5, .5, "g2")
    for x in (3, 16, 29): c.rect(x - .6, 12.8, 10.6, .7, "s4", 150)
    age(3, 12.8, 5); age(16, 12.8, 7); age(29, 12.8, 4); gan(43, 13.4, 5); gan(45, 10.6, 4); c.rect(63, 12.6, 17, .8, "w4"); tofu(64, 12.6, 3, "o5")
    c.rect(2.4, 26.4, 37, .8, "w4"); tofu(3, 26.4, 7); tofu(5, 23.1, 5); c.rect(42, 26.4, 19, .8, "w4"); tofu(43, 26.4, 4, "s6"); 
    for i in range(5): c.rect(64 + i * 3.4, 22, 2.8, 5, "b5", 150); c.rect(64 + i * 3.4, 21.4, 2.8, .8, "b3")
    for x, y, w, p in ((5, 3, "油揚げ", "60円"), (19, 2.4, "厚揚げ", "90円"), (45, 3.4, "がんも", "70円"), (66, 4, "焼豆腐", "130円"), (12, 15.4, "木綿", "120円"), (46, 16.6, "絹ごし", "130円"), (68, 15.6, "豆乳", "80円")): slip(c, x, y, 9, 5.4, w, p); c.g[c.box(x, y, 9, 5.4)] = 100
    for x in (28.4, 55.6): c.rect(x, 1.4, .5, 26, "s4")
    for i in range(4): c.move((slice(round(2 * S), round(27 * S)), slice(round((8 + i * 22) * S), round((9 + i * 22) * S))), 1)
    c.rect(0, 27.4, 84, 6.6, "b4"); c.edge(0, 27.4, 84, 6.6, "b5", "b2", .5); c.text("できたて", 42, 30.7, 4, "s6", None, "min"); c.edge(0, 0, 84, 28, "s5", "k1", .7); c.save("tf_case", .4)
    c = Canvas(32, 32, "b3", 411, scale=S); d = c.d      # 물통의 하늘색 타일
    for j in range(8):
        for i in range(8): c.rect(i * 4 + T, j * 4 + T, 4 - T * 2, 4 - T * 2, d.choice(["b4", "b4", "b5", "b4"])); c.shift(i * 4 + T, j * 4 + T, 4 - T * 2, T, 1)
    c.drips(0, 0, 32, 7, 26); c.save("tf_tile", .8)
    c = Canvas(76, 28, "b4", 412, scale=S); d = c.d      # 물에 잠긴 두부(위에서). 가장자리에서 물이 넘친다
    c.fade(0, 0, 76, 28, -1, .9, .1)
    for j in range(3):
        for i in range(8):
            if (i, j) in ((6, 0), (7, 0), (7, 1), (5, 2)): continue
            x, y = 3 + i * 8.8 + d.uniform(-.7, .7), 2.6 + j * 8.4 + d.uniform(-.5, .5); c.rect(x + .7, y + .9, 7, 5.8, "b3"); c.rect(x, y, 7, 5.8, "s6", 120); c.edge(x, y, 7, 5.8, "s6", "s4", .4)
    for _ in range(80): x, y = d.uniform(0, 72), d.uniform(0, 27); c.shift(x, y, d.uniform(1, 5), T, d.choice([1, 1, -1]))
    c.ring(66, 6, 4, "b5"); c.ring(66, 6, 2.2, "s6"); c.save("tf_water", .5)
    c = Canvas(40, 28, "o2", 413, scale=S); d = c.d      # 기름 솥(위에서). 유부가 부풀며 떠 있다
    c.specks(0, 0, 40, 28, 90, 1)
    for j in range(3):
        for i in range(4):
            x, y = 1.6 + i * 9.6 + d.uniform(-.5, .5), 1.4 + j * 9 + d.uniform(-.5, .5); c.rect(x, y, 7.6, 6.6, "o4", 120); c.edge(x, y, 7.6, 6.6, "o5", "o3", .7); c.specks(x + .8, y + .8, 6, 5, 9, 1); c.rect(x + 2, y + 2, 3, 2, "o3")
    for _ in range(70): c.rect(d.uniform(0, 39), d.uniform(0, 27), .4, .4, "o5", 120)
    c.g[:] = np.maximum(c.g, 70); c.save("tf_oil", .5)
    c = Canvas(36, 24, "s3", 414, scale=S); d = c.d      # 철망 위에 건진 유부(위에서)
    for i in range(24): c.rect(i * 1.5, 0, T, 24, "s5"); c.rect(0, i, 36, T, "s4")
    for j in range(2):
        for i in range(4): x, y = 1 + i * 8.8 + d.uniform(-.6, .6), 1.4 + j * 11 + d.uniform(-1, 1); c.rect(x + .5, y + .6, 7.4, 9, "w2"); c.rect(x, y, 7.4, 9, "o4", 60); c.edge(x, y, 7.4, 9, "o5", "o3", .6); c.rect(x + 2, y + 2.4, 3.4, 4, "o3")
    c.save("tf_net", .5)


def works():
    c = Canvas(54, 30, "w5", 420, scale=S); d = c.d      # 콩 자루의 삼베. 둘레를 한 바퀴 도는 그림
    for i in range(0, 54): c.shift(i, 0, T, 30, -1 if i % 3 else 1)
    for j in range(0, 30, 1): c.shift(0, j, 54, T, -1)
    for i in range(15): c.fade(i * 3.6 + d.uniform(0, 1.6), 0, d.uniform(.5, 1.3), 30, -1, .9, .15); c.fade(i * 3.6 + d.uniform(1.5, 3), 12, .7, 18, 1, .1, .6)
    for i in range(3): c.text("大豆", 9 + i * 18, 16, 6., "b2", bold=1); c.text("北海道", 9 + i * 18, 21.4, 2.4, "r3")
    c.fade(0, 24, 54, 6, -1, 0, .9); c.save("tf_burlap", .9)
    c = Canvas(24, 24, "w5", 419, scale=S); d = c.d      # 벌어진 자루 속의 콩
    for _ in range(420): x, y = d.uniform(0, 23), d.uniform(0, 23); c.rect(x, y, .8, .6, d.choice(["o5", "s6", "w6", "o5", "o4"])); c.shift(x, y + .5, .8, T, -1)
    c.save("tf_beans", .5)
    c = Canvas(60, 30, None, 429, scale=S); d = c.d      # 벽의 가로대에 건 연장: 건지개, 국자, 주걱, 소쿠리, 고무장갑, 앞치마
    c.rect(0, 2, 60, 1.2, "w3"); c.rect(0, 2, 60, .4, "w5"); [c.rect(3 + i * 6.8, 2.8, .5, 1.6, "s2") for i in range(9)]
    for x, r in ((4, 3.), (11, 2.4)): c.rect(x - .4, 4, .8, 13, "w4"); c.ring(x, 19, r, "s5", "s3"); [c.rect(x - r + .6, 17.4 + k * 1.1, 2 * r - 1.2, T, "s6") for k in range(4)]
    for x, k in ((17.4, "s4"), (24, "s5")): c.rect(x - .4, 4, .8, 12, k); c.ring(x, 17.6, 2.2, "s6", k)
    c.rect(29.6, 4, 1.2, 9, "w4"); c.rect(28.4, 13, 3.6, 8, "w5"); c.edge(28.4, 13, 3.6, 8, "w6", "w2", .3); c.ring(37.6, 10, 4.6, "o3", "w4"); [c.rect(34, 7 + k * 1.6, 7.2, T, "o4") for k in range(5)]
    for x in (43.6, 46.4): poly(c, [(x - 1, 4.4), (x + 1, 4.4), (x + 1.3, 12), (x - 1.3, 12)], "r3"); [c.rect(x - 1.2 + k * .7, 12, .5, 1.8, "r3") for k in range(4)]
    poly(c, [(50.4, 4), (57, 4), (58.6, 27), (49.4, 27)], "g2"); c.rect(51.8, 13, 4.6, 5, "g3"); [c.fade(50 + k * 2, 5, .8, 22, -1, .2, .7) for k in range(4)]; c.g[c.a != CLEAR] = 26; c.save("tf_tools", .5)
    c = Canvas(34, 24, "g1", 431, scale=S); c.edge(0, 0, 34, 24, "w4", "w2", 1.); c.text("配達", 17, 4, 4, "s6", None, "min")      # 배달 칠판
    for i, (a, b) in enumerate((("朝霧湯", "絹二"), ("坂の上", "揚五"), ("みなせ", "木綿一"), ("学校", "六十"))): c.text(a, 10.4, 8.6 + i * 3.7, 2.7, "s5"); c.text(b, 25, 8.6 + i * 3.7, 2.7, "o5"); c.rect(3, 10.4 + i * 3.7, 28, T, "g2")
    c.save("tf_ledger", .4)
    c = Canvas(26, 12, None, 432, scale=S)      # 포장한 두부 쌓은 것
    for j in range(3):
        for i in range(4 - (j == 2)): x, y = 1 + i * 6 + (j % 2) * .5, 8.4 - j * 3.7; c.rect(x, y, 5.6, 3.4, "s6"); c.rect(x, y, 5.6, .9, "b4"); c.rect(x + 1.4, y + 1.4, 2.8, 1.2, "b2"); c.edge(x, y, 5.6, 3.4, "s6", "s4", .3)
    c.g[c.a != CLEAR] = 26; c.save("tf_packs", .4)
    c = Canvas(24, 15, None, 433, scale=S)      # 간장병과 생강, 파
    for i in range(3): x = 1 + i * 3.8; c.rect(x, 5, 3, 9.8, "k2"); c.rect(x + .8, 2.4, 1.4, 2.8, "k2"); c.rect(x + .7, 1.6, 1.6, 1.1, "r3"); c.rect(x + .2, 7.4, 2.6, 4, "s6"); c.rect(x + .8, 8.2, 1.4, 2.4, "r3")
    poly(c, [(12.6, 9), (23.6, 9), (22.4, 14.8), (13.8, 14.8)], "w4"); [c.rect(13.2, 10 + k * 1.3, 10, T, "w2") for k in range(4)]
    for i in range(7): c.line(14 + i * 1.3, 9, 13.6 + i * 1.7, 1.4 + i % 3, "g3", None, .5); c.rect(13.8 + i * 1.3, 7.2, .7, 2, "s6")
    c.g[c.a != CLEAR] = 26; c.save("tf_soy", .4)
    c = Canvas(14, 24, None, 434, scale=S); c.rect(0, 0, 14, 2, "s4"); [c.rect(1.4 + i * .2, 2 + i * .3, 11.4, 20, k) for i, k in enumerate(("s5", "s6"))]; [c.fade(2 + i * 2.6, 3, 1, 19, -1, .1, .5) for i in range(4)]; c.g[c.a != CLEAR] = 40; c.save("tf_bags", .3)      # 비닐봉지 묶음
    c = Canvas(44, 36, "s4", 421, scale=S); d = c.d; c.fade(0, 0, 14, 36, 1, .7, 0, across=True); c.fade(28, 0, 16, 36, -1, 0, .9, across=True); c.rect(0, 0, 44, 2.4, "s5"); c.rect(0, 3, 44, .4, "s2"); c.rect(0, 26, 44, 10, "k2"); c.edge(0, 0, 44, 26, "s6", "s2", .5)      # 콩물 끓이는 솥의 앞
    c.rect(14, 28, 16, 6, "k0"); [poly(c, [(15 + i * 2.6, 34), (16.2 + i * 2.6, 34 - 3 - i * 7 % 3), (17.4 + i * 2.6, 34)], "b4") for i in range(5)]; c.light(14, 28, 16, 6, 200); c.ring(36, 9, 2.6, "k1", "s6"); c.line(36, 9, 37.2, 7.4, "r3", None, .3); [c.rect(3 + i * 4, 29.6, 1.6, 1.6, "r3" if i else "g3") for i in range(2)]; c.drips(2, 2.6, 40, 8, 16, 1); c.save("tf_pot", .8)
    c = Canvas(34, 46, None, 422, scale=S); d = c.d      # 누름틀: 나무 상자 위에 돌
    for x in (1, 30): c.rect(x, 0, 3, 46, "w3"); c.edge(x, 0, 3, 46, "w5", "w1", .4)
    c.rect(0, 1.6, 34, 3, "w4"); c.edge(0, 1.6, 34, 3, "w5", "w2", .4); c.rect(15.4, 4.6, 3, 9, "s3"); c.edge(15.4, 4.6, 3, 9, "s5", "s1", .4)
    for i, (w, h) in enumerate(((13, 5), (17, 5.4))): y = 13.6 + i * 5; poly(c, [(17 - w / 2, y + h), (17 - w / 2 + 1, y + .4), (17 + w / 2 - 1.4, y), (17 + w / 2, y + h)], ("s3", "s4")[i]); c.specks(17 - w / 2 + 1, y + .6, w - 2, h - 1, 14)
    c.rect(5, 24, 24, 1.6, "w5"); 
    for j in range(2): c.rect(5, 25.6 + j * 7, 24, 6.8, "w4"); c.edge(5, 25.6 + j * 7, 24, 6.8, "w5", "w2", .4); [c.ring(8.6 + i * 5.6, 29 + j * 7, .6, "w1", "k1") for i in range(4)]; c.rect(5, 25.6 + j * 7, 24, .9, "s6")
    c.rect(2, 39.6, 30, 2, "s4"); c.drips(5, 39.6, 24, 7, 6, 2); c.save("tf_press", .7)
    c = Canvas(64, 34, None, 423, scale=S); d = c.d      # 선반: 나무틀, 베보자기, 국자, 소쿠리
    for y in (16, 32): c.rect(0, y, 64, 1.4, "w3"); c.rect(0, y, 64, .4, "w5")
    for i in range(3): [c.rect(2 + i * 13, 16 - 3.6 * (j + 1), 11, 3.4, d.choice(["w4", "w5", "w4"])) for j in range(2 + i % 2)]; [c.ring(4 + i * 13 + k * 3.4, 14.2, .5, "w1", "k1") for k in range(3)]
    for i in range(6): c.rect(43, 14.6 - i * 1.4, 9, 1.2, ("s6", "b5", "s6", "s5", "s6", "p2")[i])
    c.ring(58, 11, 4.6, "o3", "w4"); [c.rect(54.4, 8 + k * 1.6, 7.4, T, "o4") for k in range(5)]
    for i in range(3): c.rect(3 + i * 9, 24, 7, 8, ("s5", "s4", "b4")[i]); c.edge(3 + i * 9, 24, 7, 8, "s6", "s2", .4)
    for i in range(4): c.rect(32 + i * 5, 22, 3.6, 10, ("g3", "s6", "o4", "r3")[i]); c.rect(32.8 + i * 5, 20.6, 2, 1.6, "s6"); c.rect(32.4 + i * 5, 25.6, 2.8, 3, "s6")
    [c.rect(54, 30.6 - i * 1.6, 8, 1.4, ("w5", "s6")[i % 2]) for i in range(5)]; c.g[c.a != CLEAR] = 24; c.save("tf_shelf", .5)
    c = Canvas(24, 11, "b3", 424, scale=S); c.edge(0, 0, 24, 11, "b5", "b2", .6); [c.rect(1.6 + i * 4.3, 2.4, 3.4, 6.4, "b2") for i in range(5)]; c.rect(7, 3.6, 10, 3.4, "b4"); c.text("あさせ", 12, 5.3, 2.8, "s6"); c.save("tf_crate", .5)
    c = Canvas(22, 16, "w4", 425, scale=S); c.edge(0, 0, 22, 16, "w5", "w1", .6); [c.rect(0, i * 4, 22, T, "w2") for i in range(1, 4)]; c.text("豆腐", 11, 8, 8.4, "r3", None, "min", bold=2); c.rect(0, 0, 22, 1.4, "s4"); c.save("tf_box", .7)      # 자전거 짐칸의 나무 상자
    c = Canvas(48, 48, "s3", 426, scale=S); c.specks(0, 0, 48, 48, 160); c.specks(0, 0, 48, 48, 60, 1); d = c.d      # 늘 젖어 있는 바닥
    for _ in range(5):
        x, y, r = d.uniform(5, 43), d.uniform(5, 43), d.uniform(1.5, 4)
        H, W = c.a.shape; yy, xx = np.mgrid[0:H, 0:W] / S; m = ((xx - x) / 1.7) ** 2 + (yy - y) ** 2 < r * r; c.a[m] = STEP["s2"]; m2 = m & (((xx - x) / 1.7 + .5) ** 2 + (yy - y + .7) ** 2 > (r * .82) ** 2) & (yy < y); c.a[m2] = STEP["b3"]
    for i in (0, 24): c.rect(0, i, 48, T, "s2"); c.rect(i, 0, T, 48, "s2")
    c.save("tf_wet", .9)
    c = Canvas(34, 22, "b2", 428, scale=S); [c.ring(4 + i * 6.6 + 3.3 * (j % 2), 4 + j * 6, 2, "b4") for j in range(3) for i in range(5)]; c.rect(0, 0, 34, .8, "b1"); c.rect(16.8, 4, .4, 18, "b1"); [c.fade(i * 6 + 1, 0, 2, 22, -1, .1, .6) for i in range(6)]; c.g[:] = 24; c.save("tf_blind", .3)      # 안방 앞 물방울무늬 가리개
    c = Canvas(20, 28, "s6", 427, scale=S); c.rect(0, 0, 20, 8, "g2"); c.text("六月", 10, 4.2, 5, "s6", None, "min", bold=1)      # 달력. 배달 가는 날에 동그라미
    for i in range(30): c.rect(2 + i % 7 * 2.4, 10.4 + i // 7 * 3.4, 1.2, 1.4, "r3" if i % 7 == 0 else "k2")
    for i in (8, 12, 22, 26): c.ring(2.6 + i % 7 * 2.4, 11.1 + i // 7 * 3.4, 1.3, "r3")
    c.save("tf_cal", .3)
    for n, (a, b) in enumerate((("木綿", "百二十"), ("絹", "百三十"), ("厚揚", "九十"), ("がんも", "七十"), ("おぼろ", "百"))): c = Canvas(7, 24, "s6", 430 + n, scale=S); c.edge(0, 0, 7, 24, "s6", "w5", .3); c.text(a, 3.5, 7.4, 4., "k1", None, "min", down=True); c.text(b, 3.5, 18.2, 2.1, "r3", None, "min", down=True); c.g[:] = 26; c.save(f"tf_slip{n}", .2)


KIT = dict(towel="3f5f86", coat="e4e2d8", tofu="f4efe2", board="b48a58", steel="98a4a8", age="d89a3c", pot="aab2b4", boot="e8e6dc")
def scarf(c, X):      # 이마에 동여맨 수건
    f = X.face; c.part("hat2"); c.loft(f(0, .66, -.012), f(0, 1.14, -.026), [(0, X.hw + .012, .104, -.008), (.45, X.hw + .016, .108, -.010), (.8, .064, .078, -.012), (1, .020, .024, -.01)], X.fwd, "towel", amp=.003, freq=12)
    c.cord([f(.0, .80, -.105), f(.03, .66, -.135), f(.045, .46, -.130)], [.014, .017, .010], "towel", .01)


def fry(t):
    """긴 젓가락으로 유부를 하나씩 뒤집고, 잘 부푼 것을 건져 옆 철망에 놓는다"""
    a = keys(t, (0, 0), (.08, 1), (.16, 0), (.26, 1), (.34, 0), (.48, 0), (.56, 1), (.64, .2), (.78, .2), (.88, 0)); s = keys(t, (0, -.5), (.18, -.5), (.26, .4), (.40, .4), (.52, 0), (.62, 0), (.74, 2.2), (.82, 2.2), (.95, -.5)); have = .57 < t < .77
    def tool(f, ends, face):
        h = ends[1][0] + V(0, .01, .02); u = V(-.15, -.62, .72); u = u / np.linalg.norm(u)
        for e in (-.008, .010): f.limb(h - u * .10 + V(e, 0, 0), h + u * .30 + V(e * 1.6, 0, 0), .006, .005, "board")
        if have: m = h + u * .31; f.limb(m + V(-.05, 0, 0), m + V(.05, -.01, 0), .034, .034, "age")
    return dict(hip=(.0, .91, -.03), lean=.20 + .05 * a, nod=.40, look=.12 * s, twist=-.10 * s, hands=((-.20, .96, .18), (.12 + .10 * s, 1.12 - .07 * a, .32)), hold=[tool], feet=((-.13, .075, .03), (.13, .075, -.03)), blink=.40 < t < .44 or .9 < t < .93, pole=(.9, -.5, -.2))
def scoop(t):
    """찬물에 손을 넣어 두부 한 모를 받쳐 올리고, 손님의 냄비 쪽으로 내밀며 웃는다"""
    d = keys(t, (0, 1), (.10, 1), (.24, 0), (.70, 0), (.84, 1)); g = keys(t, (0, 0), (.26, 0), (.38, 1), (.62, 1), (.74, 0)); have = .08 < t < .66
    def block(f, ends, face):
        if have: m = (ends[0][0] + ends[1][0]) / 2 + V(0, .045, .03); f.stack(m - V(0, .028, 0), m + V(0, .034, 0), [(0, .062, .050), (1, .060, .048)], "tofu")
    y = 1.02 - .20 * d
    return dict(hip=(.0, .905, -.05), lean=.16 + .26 * d - .02 * g, nod=.30 - .22 * g + .06 * d, look=-.30 * g, hands=((-.06, y + .03 * g, .33 + .05 * g), (.06, y + .03 * g, .33 + .05 * g)), hold=[block], feet=((-.12, .075, .02), (.12, .075, -.02)), blink=.30 < t < .33 or .88 < t < .91, mouth=1 if .40 < t < .60 and int(t * 46) % 2 else 0, pole=(.9, -.5, -.1))
def errand(t):
    """냄비를 두 손으로 들고 까치발로 두부를 들여다본다"""
    u = keys(t, (0, 0), (.14, 0), (.26, 1), (.58, 1), (.70, 0)); w = S_(t, 2)
    def pan(f, ends, face):
        m = (ends[0][0] + ends[1][0]) / 2 + V(0, -.01, .03); f.stack(m - V(0, .055, 0), m + V(0, .05, 0), [(0, .085, .080), (.1, .098, .092), (1, .100, .094)], "pot"); f.stack(m + V(0, .045, 0), m + V(0, .056, 0), [(0, .092, .086), (1, .088, .082)], "hair")
        for e in (-1, 1): f.limb(m + V(e * .10, .03, 0), m + V(e * .135, .03, 0), .010, .010, "hair")
    return dict(hip=(.008 * w, .935 + .035 * u, .02 * u), lean=.03 + .10 * u, nod=-.08 - .06 * u, look=.10 * w * (1 - u), hands=((-.125, .80 + .07 * u, .25), (.125, .80 + .07 * u, .25)), hold=[pan], feet=((-.08, .075 + .03 * u, .02), (.08, .075 + .03 * u, -.01)), blink=.44 < t < .47 or .8 < t < .83, mouth=1 if .30 < t < .42 and int(t * 44) % 2 else 0, pole=(.8, -.6, -.1))


CAST = {
    "tf_owner": dict(colors=C("c88a62", "3a3430", "e4e2d8", "4a5058", "e8e6dc", over="d8d8d2", trim="b8c0c4", **KIT), top="shirt", low="pants", over="apron", mane=scarf, fat=1.06, belly=.015, sleeve="roll", seed=411),
    "tf_wife": dict(colors=C("dcaa88", "2e2624", "dfe6ea", "3e4450", "e8e6dc", over="2f4a6e", trim="2f4a6e", **KIT), top="shirt", low="pants", over="apron", hair="bun", fem=True, face="soft", tall=.95, fat=1.06, sleeve="roll", seed=412),
    "tf_kid": dict(colors=C("e0ac86", "1e1a1c", "b8483c", "3a4a6a", "8a5a40", **KIT), top="tee", low="pants", hair="bob", face="soft", tall=.70, fat=.88, head=1.07, sleeve="short", seed=413),
}
CLIPS = {"tf_owner_fry": ("tf_owner", fry, 32, 6, 16), "tf_wife_scoop": ("tf_wife", scoop, 32, 6, 16), "tf_kid_pot": ("tf_kid", errand, 28, 5.5, 16)}


def draw(): fronts(); goods(); works()
