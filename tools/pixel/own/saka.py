"""뒷골목의 검은 목조집에 앉힌 음악다방 坂のうた 의 겉과 계단. 다방 안의 그림은 uta.py 그대로이고, 모양은 Uta.gd 가 세운다.
앞면은 본편 N315 의 집을 따른다: 흰 가리개를 친 유리 미닫이, 기와 처마, 물결 모양 쇠살 난간."""
from brush import HUSH, Canvas
from parts import foot, mortar
from ramen import T, char, plank, post
from uta import pleats

for n, how in (("front", (.34, .84, .74)), ("plaster", (.4, .8, .7)), ("iron", (.3, .8, .8))): HUSH["kt_" + n] = how
W, H = 230, 221      # 7.2 x 6.9 m. 왼쪽 끝이 다방의 x -3.5


def front():
    c = Canvas(W, H, "w2", 9101); char(c, 0, 0, W, H, 8); c.fade(0, 0, W, 24, -1, 1.4, 0)
    for x in (0, 108, 165, 224): post(c, x, 0, 6, H, "w", 2)
    for y in (22, 104, 136): post(c, 0, y, W, 6, "w", 2); c.rect(0, y, W, T, "w4"); c.fade(0, y + 6, W, 6, -1, 1, 0)
    # 2층: 유리창 뒤로 다방의 초록 커튼이 늘 쳐져 있다. 한 군데만 벌어졌다
    for x0, n in ((14, 4), (118, 2)):
        w = 22.4; c.rect(x0 - 2, 34, n * w + 4, 64, "w1"); c.edge(x0 - 2, 34, n * w + 4, 64, "w4", "k1", T * 2); pleats(c, x0, 36, n * w, 60, "t", 7 + x0); c.fade(x0, 36, n * w, 30, -1, 1.6, 0)
        if n == 4: c.rect(x0 + 53, 48, 2.2, 46, "o4", 90); c.rect(x0 + 53.8, 44, .8, 52, "o5", 110)
        for i in range(n):
            a = x0 + i * w; c.edge(a, 36, w, 60, "w3", "w1", 1.3); c.rect(a, 66, w, 1.2, "w3"); c.rect(a, 66, w, T, "w5"); c.line(a + 4, 62, a + 15, 40, "t5", None, T); c.line(a + 6, 62, a + 17, 40, "t4", None, T)
    c.rect(180, 44, 26, 34, "w1"); c.edge(180, 44, 26, 34, "w4", "k1", T * 2); c.rect(182, 46, 22, 30, "o3", 60); c.fade(182, 46, 22, 30, -1, .2, 1.); [c.rect(182, 46 + j, 22, T, "o2") for j in range(2, 30, 3)]; c.rect(192.6, 46, .9, 30, "w2")      # 계단 위 창
    # 1층: 유리 미닫이 여섯 짝에 흰 가리개. 아래층은 살림집이라 닫혀 있다
    c.rect(8, 142, 154, 72, "k1")
    for i in (0, 2, 4, 1, 3, 5):
        a = 9 + i * 25.4; g = 26.2; c.rect(a, 143, g, 70, "w1"); c.edge(a, 143, g, 70, "w3", "k0", .5); c.rect(a + 2, 146, g - 4, 46, "s4"); c.rect(a + 2, 146, g - 4, 38, "s5", 22 if i in (2, 3) else 0)
        [c.shift(a + 2 + x * .9, 146, T, 46, -1) for x in range(1, int((g - 4) / .9), 3)]; c.fade(a + 2, 146, g - 4, 20, -1, 1.3, 0); c.rect(a + 2, 184, g - 4, 8, "w2"); c.rect(a + 2, 183.6, g - 4, T, "k1")
        c.line(a + 5, 188, a + 19, 150, "s6", None, T); plank(c, a + 2, 193.6, g - 4, 17, "w", 1, 5); c.edge(a + 2, 193.6, g - 4, 17, "k0", "w3", T); c.rect(a + (g - 3 if i % 2 else 1), 176, 1, 5, "k0")
    for a in range(0, W, 19): c.rect(a, 214, 18.6, 7, "s2"); c.edge(a, 214, 18.6, 7, "s4", "k1", T); c.specks(a, 214, 18, 6, 8, 1)
    # 문간: 문짝 없이 열려 계단이 보인다
    for x in (168, 211): post(c, x, 142, 5, 79, "w", 3)
    post(c, 168, 142, 48, 5, "w", 3); c.drips(0, 0, W, 34, 44); c.fade(0, 180, W, 41, -1, 0, .8); foot(c, W); c.rect(173, 147, 38, 74, None); c.save("kt_front")


def bits():
    c = Canvas(96, 96, "s4", 9102); mortar(c, 0, 0, 96, 96, "s", 4); [c.px(c.d.uniform(0, 95), c.d.uniform(0, 95), c.d.choice(["s3", "s5", "s4"])) for _ in range(160)]; c.fade(0, 0, 96, 40, -1, .7, 0); c.save("kt_plaster")
    c = Canvas(32, 32, "s4", 9103); [c.shift(c.d.uniform(0, 31), c.d.uniform(0, 26), T, c.d.uniform(2, 9), c.d.choice([-1, 1])) for _ in range(120)]
    [c.rect(c.d.uniform(0, 30), c.d.uniform(0, 31), c.d.uniform(.4, 2), c.d.uniform(.4, 1.6), c.d.choice(["r1", "o1", "r2"])) for _ in range(46)]; c.save("kt_iron")
    c = Canvas(27, 27, None, 9104)      # 벽에 기댄 짐수레 바퀴
    c.ring(13.5, 13.5, 12.6, "w3", None, None, 2.2); c.ring(13.5, 13.5, 13, "s2", None, None, T * 2); c.ring(13.5, 13.5, 10.4, "w1", None, None, T)
    import math
    for i in range(10):
        a = i * math.pi / 5 + .15; c.line(13.5, 13.5, 13.5 + 11 * math.cos(a), 13.5 + 11 * math.sin(a), "w3", None, 1.2); c.line(13.5, 13.2, 13.5 + 11 * math.cos(a), 13.2 + 11 * math.sin(a), "w5", None, T)
    c.ring(13.5, 13.5, 3, "w2", "w3", None, .7); c.ring(13.5, 13.5, 1.2, "s1", "s3"); c.save("kt_wheel")


def draw(): front(); bits()
