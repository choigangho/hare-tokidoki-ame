"""길 아래 바다 쪽 두 집(QuietRadio.gd, QuietPrint.gd)의 그림. 라디오집은 바랜 민트색, 판화 작업실은 쪽빛 하나로 모은다.
상호와 상표는 모두 지어낸 것이고, 판화는 이 비탈의 풍경이다."""
import math
import numpy as np
from brush import Canvas, STEP
from own.family import poly, S
from people import C, V, S_, keys



def walls():
    c = Canvas(192, 64, "t3", 901, scale=S); d = c.d      # 라디오집의 널벽. 민트색 칠 하나에 결만 옅게
    for j in range(8):
        y = j * 8; x = d.uniform(20, 90)
        c.rect(0, y, 192, .5, "t4"); c.rect(0, y + 7.3, 192, .7, "t1")
        for _ in range(5): c.rect(d.uniform(0, 176), y + d.uniform(2, 6), d.uniform(6, 16), .4, "t2")
        c.rect(x, y, .5, 8, "t2")
    c.save("wr_wall", .2)
    c = Canvas(96, 96, "s2", 902, scale=S); d = c.d      # 거멀접기한 함석 지붕
    for i in range(6): x = i * 16; c.rect(x, 0, 1.4, 96, "s3"); c.rect(x + 1.4, 0, .8, 96, "k2"); c.rect(x + 4, d.uniform(0, 60), .5, 30, "k3")
    c.rect(0, 48, 96, .5, "k3"); c.save("wr_roof", .2)
    c = Canvas(192, 96, "s6", 903, scale=S); d = c.d      # 판화 작업실의 회벽. 자리마다 아주 조금 어둡다
    c.save("wp_wall", .3)
    c = Canvas(96, 32, "b2", 904, scale=S); d = c.d      # 쪽물을 먹인 나무
    for j in range(4): c.rect(0, j * 8, 96, .5, "b1"); [c.rect(d.uniform(0, 76), j * 8 + d.uniform(2, 7), d.uniform(8, 18), .4, "b3") for _ in range(3)]
    c.save("wp_blue", .1)
    c = Canvas(64, 32, "g2", 905, scale=S); c.rect(0, 0, 64, 1, "g3"); c.rect(0, 30, 64, 2, "g1"); [c.rect(x, 12, 1, 1, "g4") for x in range(6, 64, 14)]; c.save("wp_iron", .2)      # 압착기의 초록 무쇠


def deck():
    c = Canvas(96, 32, "s3", 906, scale=S); d = c.d      # 라디오집 앞 널마루. 한 장씩 놓으므로 색 차이를 거의 두지 않는다
    [c.rect(d.uniform(0, 74), d.uniform(0, 31), d.uniform(10, 22), .4, "s2") for _ in range(16)]; c.save("wr_deck", .3)


def sets():
    """라디오 네 대의 앞판. 통마다 색과 눈금이 다르고, 셋째만 켜져 있다"""
    for k, (w, h, body, lite, grill) in enumerate(((16, 9, "w4", "w5", "s4"), (13, 9, "r3", "r5", "s5"), (18, 10, "s5", "s6", "w4"), (12, 11, "b3", "b4", "s4"))):
        c = Canvas(w, h, body, 910 + k, scale=S); on = k == 2; c.rect(0, 0, w, .6, lite); c.rect(0, h - .7, w, .7, "k2")
        g = w * .54; c.rect(1, 1.6, g, h - 3.2, grill); [c.rect(1 + i * 1.5, 1.6, .5, h - 3.2, "w2" if grill != "w4" else "w2") for i in range(int(g / 1.5) + 1)]
        c.rect(g + 2, 1.8, w - g - 3, 2.8, "o6" if on else "s3", 220 if on else None); [c.rect(g + 2.5 + i * 1.1, 2.4, .4, 1, "w2", 200 if on else None) for i in range(int((w - g - 3.6) / 1.1))]; c.rect(g + 3.6, 1.8, .5, 2.8, "r3", 220 if on else None)
        for x in (g + 3.2, w - 2.4): c.ring(x, h - 3, 1.1, "k2", "s5", None, .4); c.rect(x - .2, h - 4, .4, 1, "k1")
        c.save("wr_set%d" % k, .1)
    c = Canvas(20, 11, "w2", 915, scale=S)      # 뚜껑을 연 라디오: 새시, 진공관, 콘덴서, 스피커
    c.rect(0, 0, 20, .6, "w5"); c.rect(.8, 1, 18.4, 9, "k1"); c.rect(1, 7, 18, 2.6, "s4"); c.rect(1, 7, 18, .5, "s6"); c.ring(5, 4.6, 3, "s3", "k2", None, .6); c.ring(5, 4.6, 1.1, "s5", "s3", None, .4)
    for i, x in enumerate((9.4, 12, 14.6)): c.rect(x, 3 - (i == 1) * .6, 1.6, 4, "o4", 190); c.rect(x + .5, 3.8, .5, 2.2, "o6", 240); c.rect(x, 6.6, 1.6, .6, "k2")
    c.rect(16.8, 4, 1.8, 3, "b4"); [c.line(3 + i * 3, 9.4, 5 + i * 2.6, 8, k, None, .4) for i, k in enumerate(("r4", "o5", "t4", "b4"))]; c.save("wr_open", .1)
    c = Canvas(24, 24, "w4", 916, scale=S); [c.rect(d_, 0, .5, 24, "w3") for d_ in range(0, 24, 5)]; c.rect(0, 0, 24, .5, "w5"); c.save("wr_case", .2)
    for k, t in enumerate(("済", "名前", "扇")):      # 실로 매단 이름표
        c = Canvas(5, 7, "s6", 917 + k, scale=S); c.edge(0, 0, 5, 7, "s6", "s4", .3); c.ring(2.5, 1.1, .5, "r3", None, None, .3); c.rect(1, 3.4, 3, .4, "k3"); c.rect(1, 4.6, 2.2, .4, "k3")
        if k == 0: c.ring(2.5, 4.2, 1.6, "r3", None, None, .4)
        c.save("wr_tag%d" % k, .1)
    c = Canvas(128, 60, "w5", 920, scale=S); d = c.d; c.g[:] = 60      # 안벽: 구멍 낸 판에 건 연장과 부품 서랍
    c.rect(0, 0, 128, 60, "w4", 66); c.rect(2, 2, 60, 32, "s4", 84)
    for y in range(4, 34, 3): [c.rect(x, y, .4, .4, "s2", 70) for x in range(4, 62, 3)]
    for i, (h, k) in enumerate(((9, "r3"), (11, "o4"), (8, "r3"), (12, "b3"), (10, "o4"), (7, "t3"))): x = 6 + i * 4.4; c.rect(x, 6, 1.5, 4.6, k, 100); c.rect(x + .5, 10.6, .5, h - 3, "s6", 96)
    for x in (36, 43): c.line(x, 6, x + 2, 12, "r3", 100, 1.1); c.line(x + 4, 6, x + 2, 12, "r3", 100, 1.1); c.line(x + 2, 12, x + 1.2, 15, "s2", 90, .8); c.line(x + 2, 12, x + 2.8, 15, "s2", 90, .8)
    for i, k in enumerate(("r4", "o5", "b4", "k2")): c.ring(53 + (i % 2) * 5, 10 + (i // 2) * 7, 2.6, k, None, 100, .9)
    c.rect(6, 25, 26, 6, "s6", 110); c.text("ていねいに", 19, 28, 3, "b2", 110)
    for j in range(5):
        for i in range(9): x = 66 + i * 6.7; y = 3 + j * 6.4; c.rect(x, y, 6, 5.6, "t3", 88); c.rect(x, y, 6, .5, "t4", 100); c.rect(x + 1.4, y + 2, 3.2, 1.4, "s6", 104); c.rect(x + 2.4, y + 4.2, 1.2, .6, "o4", 96)
    for y in (39, 57): c.rect(0, y, 128, 1.4, "w5", 90); c.rect(0, y + 1.4, 128, .5, "w1", 50)
    c.save("wr_back", .2)
    c = Canvas(74, 11, "s6", 921, scale=S); c.edge(0, 0, 74, 11, "t3", "t2", .7); c.text("ラジオ・扇風機 なおします", 40, 4.8, 5, "t1"); c.text("ひぐらし無線", 40, 9, 2.4, "r3"); c.ring(6.6, 5.5, 3.2, "t2", "s6", None, .6); [c.line(4.2, y, 9, y, "t2", None, .4) for y in (4, 5.5, 7)]; c.save("wr_sign", .2)
    c = Canvas(18, 18, None, 922, scale=S)      # 선풍기 날개
    for i in range(3):
        a = i * math.tau / 3 + .4; q = [(9 + math.cos(a + e) * r, 9 + math.sin(a + e) * r) for r, e in ((1, -.4), (7.4, -.36), (8.4, .1), (7, .5), (1.4, .7))]; poly(c, q, "t4"); poly(c, [q[0], q[1], q[2], ((q[2][0] + 9) / 2, (q[2][1] + 9) / 2)], "t5")
    c.ring(9, 9, 1.8, "s6", "s4", None, 1.2); c.save("wr_blade", .1)


# --- 비탈의 풍경을 새긴 판화 여섯. 쪽빛 잉크에 색 하나만 더 얹는다 ------------------------------
def sheet_(k):
    c = Canvas(14, 18, "s6", 930 + k, scale=S); c.edge(0, 0, 14, 18, "s6", "s5", .3); c.rect(5, 16.6, 4, .3, "s4"); c.rect(10.4, 16.2, 1.1, 1.1, "r3"); return c
def cut(c, pts, k="b1"): poly(c, [(1.2 + x, 1.4 + y) for x, y in pts], k)
def prints():
    c = sheet_(0); cut(c, [(0, 0), (11.6, 0), (11.6, 14), (0, 14)], "b2")      # 목욕탕 굴뚝과 달
    c.ring(9.6, 4.4, 1.6, "o6", "o6", None, 1.6); cut(c, [(3.2, 14), (3.6, 3.4), (5.2, 3.4), (5.6, 14)], "s6"); [c.rect(4.9, y, 1.7, .5, "b2") for y in (6, 8, 10)]
    [c.ring(6.4 + i * 1.3, 4 - i * .7, .9 + i * .25, "b4", "b4", None, .8) for i in range(3)]; cut(c, [(0, 14), (0, 11), (3, 9.4), (6.4, 11.4), (9, 10), (11.6, 11.6), (11.6, 14)], "b0"); [c.rect(x, 13.4, .9, .9, "o5") for x in (3, 8.6, 10.6)]; c.save("wp_print0", .1)
    c = sheet_(1); cut(c, [(0, 0), (11.6, 0), (11.6, 14), (0, 14)], "b4")      # 돌계단과 고양이
    cut(c, [(0, 14), (0, 2), (3.4, 4.6), (3.4, 14)], "b1"); cut(c, [(11.6, 14), (11.6, 1), (8.4, 4.4), (8.4, 14)], "b1")
    for i in range(8): w = 1.6 + i * .5; y = 4.6 + i * 1.18; cut(c, [(5.9 - w, y), (5.9 + w, y), (5.9 + w, y + 1.2), (5.9 - w, y + 1.2)], "s6" if i % 2 else "s5"); cut(c, [(5.9 - w, y + .85), (5.9 + w, y + .85), (5.9 + w, y + 1.2), (5.9 - w, y + 1.2)], "b2")
    cut(c, [(6.2, 9.4), (6.4, 7.6), (6.8, 8.1), (7.3, 7.6), (7.5, 9.6), (8.3, 10.8), (6, 10.8)], "b0"); c.save("wp_print1", .1)
    c = sheet_(2); cut(c, [(0, 0), (11.6, 0), (11.6, 14), (0, 14)], "s6")      # 물 건너는 배
    c.ring(4.4, 5.2, 2, "r4", "r4", None, 2); cut(c, [(0, 6.6), (3, 5.2), (6, 6.2), (9.4, 4.8), (11.6, 6), (11.6, 7), (0, 7)], "b3"); cut(c, [(0, 7), (11.6, 7), (11.6, 14), (0, 14)], "b2")
    for i in range(7): x = (i * 3.7) % 9; cut(c, [(x, 8 + i * .85), (x + 2.8, 8 + i * .85), (x + 2.4, 8.35 + i * .85), (x + .4, 8.35 + i * .85)], "b4")
    cut(c, [(3.4, 9.4), (9.6, 9.4), (8.8, 11.2), (4.4, 11.2)], "s6"); cut(c, [(5, 9.4), (5, 7.8), (7.4, 7.8), (7.4, 9.4)], "s6"); cut(c, [(5.4, 8.3), (6.9, 8.3), (6.9, 8.9), (5.4, 8.9)], "b1"); cut(c, [(3.4, 9.4), (9.6, 9.4), (9.45, 9.9), (3.6, 9.9)], "b0"); c.save("wp_print2", .1)
    c = sheet_(3); cut(c, [(0, 0), (11.6, 0), (11.6, 14), (0, 14)], "b3")      # 겹겹의 지붕
    for i, (x, y, w, k) in enumerate(((0, 4, 5, "b1"), (5, 3, 6, "b0"), (1.6, 6.6, 6, "b2"), (6.4, 6.4, 5.2, "b1"), (0, 9.6, 5.4, "b0"), (4.4, 9.8, 7.2, "b2"))): cut(c, [(x, y + 1.6), (x + w * .5, y - .4), (x + w, y + 1.6), (x + w - .5, y + 1.9), (x + w - .5, y + 4.4), (x + .5, y + 4.4), (x + .5, y + 1.9)], k); cut(c, [(x + w * .4, y + 2.4), (x + w * .6, y + 2.4), (x + w * .6, y + 3.4), (x + w * .4, y + 3.4)], "o5" if i in (0, 3, 5) else "b4")
    c.save("wp_print3", .1)
    c = sheet_(4)      # 수국 한 송이
    for i in range(30): a = i * 2.4; r = .62 * math.sqrt(i); c.ring(7 + math.cos(a) * r, 6.4 + math.sin(a) * r * .86, .62, ("b3", "b4", "b2")[i % 3], ("b4", "b3", "b3")[i % 3], None, .5)
    cut(c, [(5.5, 8), (6.1, 8), (6.4, 14), (5.7, 14)], "t2"); cut(c, [(6, 11), (8.4, 8.8), (10.8, 9.2), (9.2, 11.4)], "t2"); cut(c, [(5.8, 12.4), (3.6, 10), (1, 10.4), (2.8, 12.8)], "t2"); c.save("wp_print4", .1)
    c = sheet_(5); cut(c, [(0, 0), (11.6, 0), (11.6, 14), (0, 14)], "b1")      # 빨래와 전봇대
    cut(c, [(2, 14), (2, 1.6), (2.7, 1.6), (2.7, 14)], "s6"); cut(c, [(.4, 2.8), (4.4, 2.8), (4.4, 3.3), (.4, 3.3)], "s6"); [c.line(1.2, 4.4 + i * .8, 12.8, 5.6 + i * 1.1, "b4", None, .3) for i in range(3)]
    for x, k in ((5, "s6"), (7.2, "r4"), (9.4, "s6")): cut(c, [(x, 8.6), (x + 1.7, 8.8), (x + 1.6, 12), (x + .1, 11.8)], k)
    cut(c, [(3.8, 8.2), (11.6, 8.6), (11.6, 8.9), (3.8, 8.5)], "o5"); c.save("wp_print5", .1)
    c = Canvas(15, 25, None, 940, scale=S); d = c.d      # 못에 건 앞치마. 잉크 손자국이 배었다
    poly(c, [(4, 0), (4.6, 0), (5, 4), (10, 4), (10.4, 0), (11, 0), (11, 7), (14.4, 9.4), (14, 24.4), (1, 25), (.6, 9.4), (4, 7)], "s4"); poly(c, [(1, 25), (.6, 9.4), (3, 8), (3.6, 24.8)], "s3"); c.rect(3, 14, 9, 6, "s5"); c.rect(3, 14, 9, .5, "s3"); c.rect(7.3, 14, .4, 6, "s3")
    for _ in range(13): x, y = d.uniform(3.6, 12), d.uniform(9, 23); poly(c, [(x, y), (x + d.uniform(.6, 1.8), y + .3), (x + d.uniform(.4, 1.6), y + d.uniform(.8, 2.2)), (x - .3, y + .9)], d.choice(["b1", "b2", "b1", "r3"]))
    c.save("wp_apron", .1)
    c = Canvas(28, 13, "b2", 941, scale=S)      # 문에 건 짧은 쪽빛 천. 배와 물결 무늬를 하얗게 남겼다
    [c.shift(i * 7, 0, 1.4, 13, -1) for i in range(4)]; poly(c, [(9, 7), (19, 7), (17.4, 9.4), (10.6, 9.4)], "s6"); poly(c, [(13.6, 6.6), (14.2, 1.8), (17.8, 6.6)], "s6"); [c.line(7 + i, 10.8 + (i % 2) * .6, 8 + i, 10.8 + ((i + 1) % 2) * .6, "s6", None, .5) for i in range(14)]; [c.rect(x, 4, .4, 9, "b0") for x in (7, 21)]; c.save("wp_noren", .1)
    c = Canvas(34, 9, "w4", 942, scale=S); c.rect(0, 0, 34, .5, "w5"); c.rect(0, 8.3, 34, .7, "w2"); c.text("さか版画室", 17, 4.6, 5.2, "b0"); c.save("wp_sign", .2)
    c = Canvas(24, 14, "s5", 943, scale=S); d = c.d      # 잉크를 개는 유리판
    c.edge(0, 0, 24, 14, "s6", "s3", .5); poly(c, [(3, 3), (11, 2.4), (11.6, 9), (3.4, 10)], "b1"); poly(c, [(4, 3.6), (10, 3.2), (10, 4.4), (4, 5)], "b3"); poly(c, [(15, 4), (20.4, 3.4), (21, 8), (15.6, 8.6)], "r3"); c.rect(13, 11, 8, .8, "s3"); c.save("wp_slab", .1)

def room():
    """판화 작업실 안에 더 놓는 것"""
    c = Canvas(30, 20, "o4", 950, scale=S); c.edge(0, 0, 30, 20, "o5", "w4", .5)      # 반쯤 새긴 판. 오른쪽은 아직 밑그림뿐이다
    c.rect(1.6, 1.6, 15, 16.8, "b1"); poly(c, [(1.6, 12), (6, 8), (10, 11), (14, 7.4), (16.6, 9.6), (16.6, 18.4), (1.6, 18.4)], "o6"); poly(c, [(3, 14), (12, 14), (10.6, 17), (4.4, 17)], "b1"); c.ring(12, 4.6, 1.8, "o6", "o6", None, 1.8)
    [c.line(16.6 + i * 3, 9.6 + (i % 2) * 2, 19.6 + i * 3, 9.6 + ((i + 1) % 2) * 2, "b2", None, .4) for i in range(4)]; c.line(17, 14, 27, 13.6, "b2", None, .4); c.line(20, 4, 26, 6, "b2", None, .4); c.save("wp_carve", .1)
    c = Canvas(40, 24, None, 951, scale=S); H, W = c.a.shape; y, x = np.mgrid[0:H, 0:W] / S      # 수반 둘레에 튄 물
    r = np.hypot((x - 20) / 19, (y - 12) / 11); a = np.arctan2(y - 12, x - 20); c.a[r + .08 * np.sin(a * 5) + .05 * np.sin(a * 9 + 1) < .9] = STEP["w2"]; c.save("wp_wet", .2)
    c = Canvas(12, 22, "s6", 952, scale=S); c.rect(0, 16, 12, 1.2, "r3"); c.rect(0, 18, 12, .6, "r3"); c.rect(5.7, 0, .5, 22, "s5"); c.save("wp_towel", .1)      # 주홍 줄 하나가 든 수건
    c = Canvas(64, 24, "s6", 953, scale=S); [c.rect(0, i * 2.4, 64, .5, "s4" if i % 3 else "s5") for i in range(10)]; c.save("wp_sheets", .1)      # 쌓은 종이의 옆


# --- 사람 ---------------------------------------------------------------------
def solder(t):
    """돋보기를 쓰고 납땜을 하다가, 손잡이를 돌려 소리를 들어 보고 고개를 끄덕인다"""
    g = keys(t, (0, 0), (.52, 0), (.60, 1), (.84, 1), (.92, 0)); n = keys(t, (0, 0), (.72, 0), (.75, 1), (.78, .2), (.81, 1), (.85, 0)); u = 1 - g; k = S_(t, 11) * u; dip = keys(t, (0, 0), (.16, 1), (.22, 0), (.34, 1), (.40, 0))
    def iron(f, ends, face):
        h = ends[1][0]
        if u > .5: f.limb(h + V(.01, .035, .0), h + V(-.045, -.045, .06), .013, .006, "iron", push=.03); f.limb(h + V(.02, .06, -.01), h + V(.0, .02, .01), .016, .016, "grip", push=.03); a = ends[0][0]; f.limb(a + V(0, .01, .02), a + V(.055, -.02, .06), .005, .004, "iron", push=.03)
    return dict(sit=1, hip=(0, .49, -.06), feet=((-.10, .075, .20), (.10, .075, .22)), lean=.30 - .20 * g, nod=.50 - .34 * g + .16 * n, look=-.10 * u + .34 * g, tilt=.10 * g, hands=(tuple(V(-.12, .73, .30) * u + V(-.16, .71, .26) * g), tuple(V(.10 + .008 * k, .76 - .03 * dip, .30) * u + V(.19 + .012 * S_(t, 14) * g, .78, .34) * g)), hold=[iron], blink=.46 < t < .49 or .66 < t < .72 or .94 < t < .96, mouth=1 if .73 < t < .82 else 0, pole=(.9, -.5, -.2))
def wheel(t):
    """별 모양 손잡이를 두 손으로 번갈아 당겨 압착기를 돌리고, 멈춰 서서 찍힌 종이를 살핀다"""
    on = t < .70; k = t / .70 if on else 1.; a = math.tau * k * 1.5; e = keys(t, (0, 0), (.70, 0), (.79, 1), (.92, 1), (.985, 0)); R = .30
    def grip(o): q = (a + o) % math.tau; y = 1.10 + R * math.cos(q); z = .42 + R * .62 * math.sin(q); return V(0, max(.86, y), min(.52, z))
    b, c = grip(0), grip(math.pi); w = math.sin(a) * (1 - e)
    return dict(hip=(0, .90, -.03 + .03 * w), lean=.17 + .09 * w + .12 * e, nod=.22 + .30 * e, look=.55 * e, twist=.12 * math.cos(a) * (1 - e), hands=(tuple((b + V(-.11, 0, 0)) * (1 - e) + V(-.14, .98, .28) * e), tuple((c + V(.11, 0, 0)) * (1 - e) + V(.12, 1.0, .30) * e)), feet=((-.12, .075, .13), (.12, .075, -.10)), blink=.38 < t < .40 or .84 < t < .87, mouth=0, pole=(.9, -.5, -.3))


KIT = dict(iron="c8ccd0", grip="a8452c", ink="26344a")
CAST = {"wr_fixer": dict(colors=C("d8a27c", "4a4648", "e6dfcc", "4a4e5a", "3a2e2a", over="5a8272", trim="4a6e60", **KIT), top="shirt", low="pants", over="apron", hair="side", sleeve="roll", glasses="2e2a2a", tall=.95, seed=601),
        "wp_maker": dict(colors=C("e4b090", "2e2624", "e9e2d2", "3a4252", "4a3a30", over="2e4460", trim="24364e", **KIT), top="shirt", low="pants", over="apron", hair="bun", fem=True, sleeve="roll", tall=.93, seed=602)}
CLIPS = {"wr_fixer_solder": ("wr_fixer", solder, 48, 7, 16), "wp_maker_wheel": ("wp_maker", wheel, 48, 9, 16)}


def draw(): walls(); deck(); sets(); prints(); room()
