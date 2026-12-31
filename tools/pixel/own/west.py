"""가정집 서쪽 두 집(QuietVacant.gd, QuietBoat.gd)의 그림. 사람이 떠난 집과 은퇴한 배 목수네.
빈집은 낡았지만 돌보는 손이 있다. 배 목수는 처마 밑에서 아직 나무를 깎는다."""
import math
import numpy as np
from brush import CLEAR, Canvas, STEP
from own.dagashi import shape
from own.family import poly, S
from people import C, V, S_, keys

T = 1 / 6


def vacant():
    c = Canvas(30, 59, "w3", 801, scale=S); d = c.d      # 볕에 바래 은빛이 도는 나무 덧문
    for i in range(5):
        x = i * 6; c.rect(x, 0, 6, 59, ("w3", "w4", "w3", "w3", "w4")[i]); c.rect(x, 0, .4, 59, "w1"); c.rect(x + .4, 0, .3, 59, "s4")
        for _ in range(2): c.rect(x + d.uniform(1.4, 4.6), d.uniform(0, 30), .4, d.uniform(10, 24), "w2" if i != 3 else "w3")
    c.shift(0, 44, 30, 15, -1)
    for y in (0, 18.6, 38, 56.4): c.rect(0, y, 30, 2.6, "w2"); c.rect(0, y, 30, .4, "w4"); c.rect(0, y + 2.6, 30, .4, "k2")
    for x in (0, 28): c.rect(x, 0, 2, 59, "w2"); c.rect(x, 0, .4, 59, "w4")
    c.rect(13.4, 29, 3.2, 4.4, "k3"); c.rect(13.8, 29.4, 2.4, .5, "s3"); c.save("wv_shut", .25)
    c = Canvas(44, 62, "k3", 802, scale=S)      # 닫힌 현관. 안은 어둡고 유리에 저녁 하늘이 옅게 비친다
    for k in (0, 1):
        x = k * 22; c.rect(x, 0, 22, 62, "w2"); c.rect(x + 2.4, 2.4, 17.2, 40, "k3"); poly(c, [(x + 2.4, 30), (x + 19.6, 12), (x + 19.6, 22), (x + 2.4, 40)], "v2"); poly(c, [(x + 2.4, 15), (x + 14, 2.4), (x + 17, 2.4), (x + 2.4, 18.4)], "v2")
        for i in range(1, 5): c.rect(x + 2.4 + i * 3.44 - .5, 2.4, 1, 40, "w3")
        for y in (15, 28): c.rect(x + 2.4, y, 17.2, .9, "w3")
        c.rect(x + 2.4, 45, 17.2, 14.6, "w1"); c.rect(x + 2.4, 45, 17.2, .4, "k2"); c.rect(x + 2.4, 52, 17.2, .4, "k2"); c.rect(x, 0, .4, 62, "w4"); c.rect(x + 21.6, 0, .4, 62, "k2")
    c.rect(19.4, 32, .9, 4, "k1"); c.rect(23.8, 32, .9, 4, "k1"); c.save("wv_door", .2)
    c = Canvas(11, 14, "r2", 803, scale=S); c.edge(0, 0, 11, 14, "r4", "r0", .5); c.rect(1.4, 3, 8.2, 1.5, "k1"); c.rect(1.4, 4.5, 8.2, .4, "r4"); c.rect(3, 7, 5, 4.4, "s5"); c.text("〒", 5.5, 9.2, 3.4, "r1"); c.fade(0, 0, 11, 4, 1, .5); c.save("wv_box", .3)
    c = Canvas(40, 26, None, 804, scale=S); H, W = c.a.shape; y, x = np.mgrid[0:H, 0:W] / S      # 물을 준 자리의 젖은 흙
    r = np.hypot((x - 20) / 19, (y - 13) / 12) + .07 * np.sin(np.arctan2(y - 13, x - 20) * 5) + .05 * np.sin(np.arctan2(y - 13, x - 20) * 9 + 1); c.a[r < .92] = STEP["w1"]; c.save("wv_wet", .2)


def woods():
    """잔점이 없는 나무 결 넷. 걸을 때 자글거리지 않게 색 차이를 작게 둔다"""
    for name, base, dark, light, seam, n, seed in (("wb_pale", "o5", "o4", "o6", "w4", 4, 821), ("wb_pine", "w4", "w3", "w5", "w2", 5, 822), ("wv_grey", "s3", "w3", "s4", "k3", 5, 823)):
        c = Canvas(96, 32, base, seed, scale=S); d = c.d; h = 32 / n
        for j in range(n):
            if j % 3 == 1: c.rect(0, j * h, 96, h, dark if name != "wb_pale" else base)
            for _ in range(5): x = d.uniform(0, 70); c.rect(x, j * h + d.uniform(1.2, h - 1.2), d.uniform(12, 26), .4, light if (j % 3 == 1) else dark)
            c.rect(0, j * h, 96, .5, seam)
        c.save(name, .15)
    c = Canvas(96, 8, "g5", 824, scale=S)      # 볕에 바랜 대나무 장대. 마디가 있다
    c.rect(0, 0, 96, 8, "w5"); c.rect(0, 1, 96, 1.6, "s4"); c.rect(0, 5.6, 96, 2.4, "w4")
    for i in range(6): x = 6 + i * 16; c.rect(x, 0, .8, 8, "w3"); c.rect(x + .8, 0, .6, 8, "s4")
    c.save("wv_pole", .1)
    c = Canvas(96, 96, "w2", 825, scale=S); d = c.d      # 마당의 흙. 결만 옅게 두어 풀과 화분이 먼저 보인다
    H, W = c.a.shape; y, x = np.mgrid[0:H, 0:W] / S; q = 2 * math.pi / 96      # 다져진 데와 이끼 앉은 데를 둥근 덩이로. 네 변이 이어진다
    n = sum(d.uniform(.6, 1) / (abs(u) + abs(v)) ** .5 * np.sin(q * (u * x + v * y) + d.uniform(0, 6.3)) for u, v in ((1, 2), (2, -1), (3, 1), (-2, 3), (4, -3), (1, -5), (5, 4), (-6, 3), (7, 6), (9, -5)))
    c.a[n > .75] = STEP["w3"]; c.a[n < -1.5] = STEP["g1"]; c.a[n < -1.85] = STEP["g2"]
    for _ in range(26): X, Y = d.uniform(2, 92), d.uniform(2, 92); c.rect(X, Y, 1.6, 1.1, d.choice(["s2", "s3"])); c.rect(X, Y + 1.1, 1.6, .4, "w1")
    for _ in range(12): X, Y = d.uniform(2, 90), d.uniform(2, 92); c.rect(X, Y, 1.4, .7, "o3"); c.rect(X + .9, Y + .5, 1.1, .6, "w4")
    c.save("wv_soil", .2)


def moss():
    """담 윗머리의 이끼. 점을 흩지 않고 덩이로 칠해, 걸으며 겹쳐 보여도 자글거리지 않는다"""
    for k in range(2):
        c = Canvas(13, 6, None, 830 + k, scale=S); d = c.d
        n = 14; top = [(.3 + i * 12.4 / n, 5.7 - (3.4 + d.uniform(-.8, .9)) * max(0, math.sin(math.pi * (i + .4) / (n + .8))) ** .6) for i in range(n + 1)]
        poly(c, [(0, 6)] + top + [(13, 6)], "g2"); poly(c, [(.9, 4.7)] + [(x, y + .1) for x, y in top[1:-1]] + [(12.1, 4.7)], "t2")
        for i in range(6): x = 2 + i * 1.8 + d.uniform(-.4, .4); y = d.uniform(3, 3.9); c.rect(x, y, d.uniform(.9, 1.7), .5, "g3"); c.rect(x + .3, y - .4, .7, .4, "g3")
        c.save("wv_moss%d" % k, .1)
    c = Canvas(96, 96, "s2", 832, scale=S); d = c.d      # 배 목수네 일터의 시멘트 바닥. 이음매와 묵은 얼룩만
    for _ in range(14): x, y, w, h = d.uniform(0, 70), d.uniform(0, 84), d.uniform(10, 26), d.uniform(3, 9); poly(c, [(x, y + h * .4), (x + w * .3, y), (x + w, y + h * .3), (x + w * .8, y + h), (x + w * .2, y + h * .9)], d.choice(["s3", "w3", "k3"]) if _ % 4 == 0 else "s2")
    c.rect(0, 0, 96, .5, "k3"); c.rect(0, 0, .5, 96, "k3"); c.save("wb_floor", .2)
    c = Canvas(53, 36, "o5", 833, scale=S)      # 등이 비치는 무명 커튼. 주름을 굵게
    c.g[:] = 105
    for i in range(7): x = i * 7.6; c.rect(x, 0, 2.6, 36, "w5", 92); c.rect(x + 2.6, 0, .6, 36, "w4", 84)
    c.rect(25.9, 0, 1.2, 36, "w4", 90); c.save("wb_cur", .1)


def boat():
    c = Canvas(192, 64, "b2", 811, scale=S); d = c.d      # 남은 배 칠로 한 빛깔로 칠한 널. 다시 칠한 두어 군데만 조금 밝다
    for j in range(10):
        y = j * 6.4; x = 0.
        while x < 192:
            w = d.uniform(44, 90); k = "b3" if (j, x > 60) in ((2, True), (7, False)) else "b2"; c.rect(x, y, w, 6.4, k); c.rect(x, y, .5, 6.4, "k2")
            for _ in range(int(w / 26)): c.rect(x + d.uniform(2, max(3, w - 16)), y + d.uniform(1.6, 5), d.uniform(6, 14), .4, "b1" if k[0] in "bt" else "s2")
            x += w
        c.rect(0, y, 192, .5, "b3"); c.rect(0, y + 5.7, 192, .7, "k2")
    c.save("wb_board", .25)
    c = Canvas(92, 56, "w2", 812, scale=S); d = c.d; c.g[:] = 70      # 작업실 안벽: 톱, 대패, 끌, 먹통, 배 본
    for i in range(9): c.rect(i * 10.4, 0, .5, 56, "w1", 60); c.rect(i * 10.4 + .5, 0, .3, 56, "w3", 70)
    for y in (9, 33): c.rect(2, y, 88, 1.4, "w4", 86); c.rect(2, y + 1.4, 88, .5, "k2", 60)
    for i, l in enumerate((19, 17, 14)):      # 톱
        x = 5 + i * 7.6; poly(c, [(x, 11), (x + 4.6, 11), (x + 3.6, 11 + l), (x + 1, 11 + l)], "s4"); c.rect(x + 1.4, 11 + l, 1.7, 3.4, "o3", 86); c.rect(x + .4, 12, .4, l - 2, "s6", 96)
    for i in range(11): x = 30 + i * 2.7; h = 5 + (i * 3) % 4; c.rect(x, 11, 1.3, h, "s4", 80); c.rect(x, 11 + h, 1.3, 4.6, "o3" if i % 3 else "r2", 86); c.rect(x, 11 + h, .4, 4.6, "o5", 96)      # 끌
    for i, w in enumerate((9, 11, 7)): x = 62 + i * 9.6 + (i > 1) * 2; c.rect(x, 11.6, w * .86, 3.6, "o4", 90); c.rect(x + w * .4, 10.4, 1.2, 1.6, "s5", 96); c.rect(x, 15, w * .86, .5, "w1", 60)      # 대패
    poly(c, [(6, 50), (12, 41), (34, 38), (58, 40), (68, 45), (60, 50), (30, 52)], "o3"); poly(c, [(10, 48.6), (14, 43), (34, 40.4), (56, 42), (63, 45.4), (56, 48.6), (30, 50)], "w2")      # 벽에 건 배의 본
    for x in (20, 34, 48): c.rect(x, 39.4, .8, 11, "o4", 86)
    c.ring(78, 43, 6, "o4", None, 86, 1.); c.ring(78, 43, 4, "w4", None, 80, .7); c.rect(86, 35, 2, 14, "o4", 86); c.save("wb_tools", .2)
    c = Canvas(26, 18, "w1", 813, scale=S); d = c.d      # 새끼로 묶은 땔감의 마구리
    for j in range(4):
        for i in range(6):
            x = 2.2 + i * 4.3 + (j % 2) * 1.2; y = 2.4 + j * 4.3; r = d.uniform(1.75, 2.3); c.ring(x, y, r, "w2", "w5", None, .5); c.ring(x + .2, y, r * .4, "w4", None, None, .3)
    for x in (6.6, 18): c.rect(x, 0, 1, 18, "w6"); c.rect(x + 1, 0, .3, 18, "w1")
    c.save("wb_ends", .2)
    c = Canvas(44, 16, None, 814, scale=S); d = c.d      # 발밑에 쌓인 대팻밥
    m = shape(c, [(0, 16), (5, 11), (11, 9), (17, 5), (24, 3.4), (30, 6), (36, 10), (44, 16)]); c.a[m] = STEP["o4"]
    for _ in range(34):
        x = d.uniform(3, 40); y = 16 - d.uniform(.6, 11) * (1 - ((x - 22) / 23) ** 2); r = d.uniform(1.1, 2.3); c.ring(x, y, r, d.choice(["o5", "o6", "w5"]), "o4", None, .6); c.ring(x + .3, y, r * .4, "o3", None, None, .4)
    c.save("wb_heap", .1)
    for k in range(2):      # 돌돌 말린 대팻밥 한 가닥
        c = Canvas(6, 5, None, 815 + k, scale=S); c.ring(2.4, 2.6, 1.9, "o6", None, None, .8); c.ring(2.6, 2.6, .8, "o4", None, None, .5); c.line(3.6, 4, 5.8, 4.4 - k, "o5", None, .7); c.save("wb_curl%d" % k, .1)
    c = Canvas(9, 13, "w5", 817, scale=S); c.edge(0, 0, 9, 13, "o6", "w3", .4); c.text("ゆ", 4.5, 5, 6, "b1"); c.rect(2, 9.8, 5, .5, "w2"); c.save("wb_tag", .1)      # 목욕탕에 보낼 것이라는 꼬리표


# --- 나무를 깎는 노인 -------------------------------------------------------------
KIT = dict(cloth="e6e8ea", plank="d8a870", wood="b07840", iron="9aa4ae", curl="f0d8a8")
def band(c, X):      # 이마에 동여맨 수건
    f = X.face; c.part("hat2"); c.loft(f(0, .70, -.004), f(0, .84, -.010), [(0, .088, .106, 0), (1, .086, .102, 0)], X.fwd, "cloth", amp=.001, freq=4)
    k = f(.088, .76, -.03); c.rod(k, k + V(.03, -.05, -.03), .016, .010, "cloth", .01)


def plane(t):
    """대패를 몸 쪽으로 길게 세 번 당기고, 널을 손바닥으로 쓸어 본 뒤 한쪽 눈을 감고 끝을 겨눈다"""
    n = 3; on = t < .62; k = (t / .62 * n) % 1 if on else 0.; u = keys(k, (0, 0), (.16, 0), (.62, 1), (.92, 0)) if on else 0.
    s = keys(t, (0, 0), (.62, 0), (.68, 1), (.80, 1), (.86, 0)); e = keys(t, (0, 0), (.80, 0), (.87, 1), (.94, 1), (.99, 0)); x = .26 - .46 * u
    w = .22 * S_(t, 8) * s
    def tool(f, ends, face):
        q = V(x if on else .34, .845, .27); f.limb(q - V(.10, 0, 0), q + V(.10, 0, 0), .030, .030, "wood", .1, 3, push=.02); f.limb(q + V(.02, .03, 0), q + V(-.015, .075, 0), .014, .016, "iron", push=.03)
        if on and u > .12 and k < .7:
            for i in range(4): f.limb(q + V(.03 + i * .014, .05 + .022 * i, .0), q + V(.045 + i * .016, .075 + .016 * i, .01), .013, .010, "curl", push=.03)
    a = V(x + .06, .87, .26) * (1 - s) + V(-.02 + w, .85, .27) * s; b = V(x - .05, .87, .28) * (1 - s) + V(-.16 + w, .85, .28) * s
    a = a * (1 - e) + V(.16, .86, .20) * e; b = b * (1 - e) + V(-.12, .86, .22) * e
    return dict(hip=(.05 * (.5 - u), .90 - .05 * e, -.02), side=.10 * (.5 - u) * on, lean=.26 + .10 * e, nod=.40 - .16 * e, look=.25 * (.5 - u) * on + .75 * e, twist=.16 * (.5 - u) * on, hands=(tuple(b), tuple(a)), hold=[tool], feet=((-.17, .075, .05), (.15, .075, -.03)), blink=.84 < t < .95 or .30 < t < .32, pole=(.9, -.4, -.3))


CAST = {"wb_elder": dict(colors=C("c8906a", "c8c4be", "38486a", "4a4a50", "3a2e2a", **KIT), top="shirt", low="pants", hair="buzz", old=1, tall=.92, fat=.94, hunch=.04, sleeve="roll", face="round", wear=band, glasses="4a4038", seed=511)}
CLIPS = {"wb_elder_plane": ("wb_elder", plane, 48, 7, 16)}


def draw(): vacant(); woods(); moss(); boat()
