"""길 서쪽 끝의 염색집(QuietDye.gd)의 그림. 황토벽과 검은 나무는 가라앉히고, 색은 바람에 날리는 쪽빛 천에만 쓴다."""
import math
import numpy as np
from brush import Canvas, STEP
from own.family import poly, S
from people import C, V, S_, keys


def walls():
    c = Canvas(192, 96, "w5", 951, scale=S); d = c.d      # 짚을 섞은 황토벽. 짚 토막만 드문드문
    for _ in range(46): x, y = d.uniform(0, 186), d.uniform(0, 95); c.line(x, y, x + d.uniform(1.5, 4), y + d.uniform(-1, 1), "s5", None, .4)
    c.save("dy_wall", .2)
    c = Canvas(192, 96, "s5", 958, scale=S); c.save("dy_wall2", .3)      # 해를 곧장 받는 바다 쪽 벽. 같은 흙인데 볕에 붉어지지 않게 옅게 둔다
    c = Canvas(96, 32, "k3", 952, scale=S); d = c.d      # 연기에 그을린 기둥
    for j in range(4): c.rect(0, j * 8, 96, .5, "k2"); [c.rect(d.uniform(0, 76), j * 8 + d.uniform(2, 7), d.uniform(8, 18), .4, "s1") for _ in range(3)]
    c.save("dy_wood", .1)
    c = Canvas(96, 8, "s4", 956, scale=S); c.rect(0, 1, 96, 1.6, "s5"); c.rect(0, 5.6, 96, 2.4, "s3"); [(c.rect(6 + i * 24, 0, .8, 8, "g2"), c.rect(6.8 + i * 24, 0, .6, 8, "s5")) for i in range(4)]; c.save("dy_pole", .1)      # 마른 대나무
    c = Canvas(48, 24, "w3", 957, scale=S); c.rect(0, 3, 48, .8, "w5"); c.save("dy_jar", .2)      # 항아리 주둥이
    c = Canvas(192, 192, "w4", 953, scale=S // 2)      # 단단히 다진 마당 흙. 잔돌은 적다
    for _ in range(50): c.rect(c.d.uniform(0, 190), c.d.uniform(0, 191), 1.4, .7, "s4")
    c.save("dy_earth", .3)
    c = Canvas(96, 96, "w3", 954, scale=S); c.save("dy_clay", .4)      # 집 안의 흙바닥
    c = Canvas(64, 32, "b3", 955, scale=S); d = c.d      # 돌 물길을 흐르는 물
    for j in range(9): x = d.uniform(0, 40); c.rect(x, 2 + j * 3.2, d.uniform(8, 22), .6, "b4" if j % 3 else "b5")
    c.save("dy_water", .2)


def cloths():
    """장대에서 내려온 긴 천 다섯 폭(0.8 x 5.5 m). 멀리서도 읽히게 무늬를 크게 둔다"""
    L = 176
    c = Canvas(26, L, "b1", 960, scale=S); c.rect(0, L - 9, 26, 9, "s6"); c.rect(0, L - 13, 26, 1.4, "s6"); c.save("dy_cloth0", .3)
    c = Canvas(26, L, "b1", 961, scale=S)      # 담근 만큼 짙어지는 바림
    for i, k in enumerate(("s6", "b5", "b4", "b3", "b2")): c.rect(0, i * 24, 26, 24, k)
    H, W = c.a.shape; y = np.mgrid[0:H, 0:W][0] / S; q = np.random.default_rng(961).random((H, W))
    for i, k in enumerate(("b5", "b4", "b3", "b2", "b1")): m = (y > i * 24 + 12) & (y < i * 24 + 24) & (q < (y - i * 24 - 12) / 12); c.a[m] = STEP[k]
    c.save("dy_cloth1", .1)
    c = Canvas(26, L, "b2", 962, scale=S); [c.rect(x, 0, w, L, "s6") for x, w in ((4, 2.4), (8.4, .9), (17, .9), (19.8, 2.4))]; c.save("dy_cloth2", .3)      # 굵은 줄
    c = Canvas(26, L, "b1", 963, scale=S)      # 물결. 풀로 막아 하얗게 남겼다
    for j in range(15):
        for i in range(4):
            x = i * 8.6 + (j % 2) * 4.3 - 2; y = 8 + j * 11.4
            for r in (4, 2.3): [c.line(x + math.cos(a) * r, y - math.sin(a) * r, x + math.cos(a + .32) * r, y - math.sin(a + .32) * r, "b5", None, .8) for a in np.linspace(0, math.pi - .32, 9)]
    c.save("dy_cloth3", .2)
    c = Canvas(26, L, "b2", 964, scale=S)      # 묶어서 물들인 동그라미
    for j in range(9): x = 13 + (4.6 if j % 2 else -4.6); y = 11 + j * 19; c.ring(x, y, 6, "s6", None, None, 1.5); c.ring(x, y, 3, "b4", None, None, 1.2); c.ring(x, y, 1.2, "s6", "s6", None, .5)
    c.save("dy_cloth4", .2)


def things():
    c = Canvas(26, 26, None, 970, scale=S); c.ring(13, 13, 12.6, "b0", "b0", None, 12.6)      # 쪽물이 든 항아리. 가운데에 거품꽃이 핀다
    for i in range(16): a = i * 2.4; r = .9 * math.sqrt(i); c.ring(13 + math.cos(a) * r, 12.4 + math.sin(a) * r, 1.1, "b3" if i % 3 else "v4", "b2", None, .5)
    [c.line(13 + math.cos(a) * 9.5, 13 + math.sin(a) * 9.5, 13 + math.cos(a + .25) * 9.5, 13 + math.sin(a + .25) * 9.5, "b2", None, .6) for a in np.linspace(.4, 5.6, 14)]; c.save("dy_vat", .1)
    c = Canvas(28, 28, None, 971, scale=S); c.ring(14, 14, 13.4, "w4", "w4", None, 13.4)      # 널 뚜껑
    H, W = c.a.shape; y, x = np.mgrid[0:H, 0:W] / S; m = np.hypot(x - 14, y - 14) < 13; c.a[m & (x % 7 < .5)] = STEP["w2"]; c.a[m & (np.abs(y - 14) < 1.8)] = STEP["w3"]; c.save("dy_lid", .2)
    for k, (a, b) in enumerate((("b2", "s6"), ("b4", "b1"), ("s6", "b2"))):      # 풀 먹인 천을 붙인 널
        c = Canvas(13, 72, "w5", 972 + k, scale=S); c.edge(0, 0, 13, 72, "w6", "w3", .5); c.rect(1.2, 3, 10.6, 64, a)
        for j in range(8):
            y = 7 + j * 7.6
            if k == 0: c.ring(6.5, y, 2.2, b, None, None, .8)
            elif k == 1: [c.line(1.2 + i * 2.65, y + (i % 2) * 2, 3.85 + i * 2.65, y + ((i + 1) % 2) * 2, b, None, .8) for i in range(4)]
            else: c.rect(1.2, y, 10.6, 2, b)
        c.save("dy_board%d" % k, .1)
    c = Canvas(30, 10, "k3", 976, scale=S); c.edge(0, 0, 30, 10, "s2", "k1", .5); c.text("なみかげ染場", 15, 5, 4.6, "s6"); c.save("dy_sign", .1)
    c = Canvas(34, 26, None, 977, scale=S); d = c.d      # 바닥에 밴 쪽물
    for _ in range(15): c.ring(d.uniform(6, 28), d.uniform(5, 21), d.uniform(.5, 1.9), "b1", "b1", None, 2)
    c.save("dy_drip", .1)
    c = Canvas(20, 20, None, 978, scale=S); c.ring(10, 10, 9.4, "w4", "w4", None, 9.4)      # 물들인 천이 담긴 소쿠리를 위에서 본 것
    for i, k in enumerate(("b1", "b3", "b2", "b4", "b1")): a = i * 1.26; c.ring(10 + math.cos(a) * 3.6, 10 + math.sin(a) * 3.6, 3.6, "b0", k, None, .5)
    c.save("dy_basket", .1)


# --- 쪽물에서 천을 건져 올리는 사람 ----------------------------------------------------
KIT = dict(cloth="3f6f94", wet="5fa39a", band="e6e2d4")
def band(c, X):
    f = X.face; c.part("hat2"); c.loft(f(0, .70, -.004), f(0, .86, -.012), [(0, .088, .106, 0), (1, .085, .100, 0)], X.fwd, "band", amp=.001, freq=4)
    k = f(-.088, .77, -.03); c.rod(k, k + V(-.03, -.05, -.03), .016, .010, "band", .01)


def lift(t):
    """천을 담갔다가 두 손으로 천천히 들어 올리고, 물이 빠지기를 기다렸다가 다시 담근다. 두 번에 한 번은 색을 들여다본다"""
    u = keys(t, (0, 0), (.10, 0), (.26, 1), (.40, 1), (.50, 0), (.58, 0), (.72, 1), (.90, 1)); e = keys(t, (0, 0), (.70, 0), (.77, 1), (.88, 1), (.93, 0)); s = .012 * S_(t, 10) * (1 - u)
    y = .50 + .52 * u + .06 * e; z = .44 - .05 * u
    def wet(f, ends, face):
        a, b = ends[0][0], ends[1][0]
        for i in range(11):      # 항아리까지 늘어진 천. 갓 건진 데는 푸르스름한 옥색이고 위로 갈수록 쪽빛이다
            q = a + (b - a) * (i / 10.); w = .012 * math.cos(i * 1.9); m = V(q[0], (q[1] + .16) / 2 + .10 * u, z + .03 + w)
            f.limb(q + V(0, .012, .02 + w), m, .021, .022, "cloth", .03, 2, push=.01); f.limb(m, V(q[0] * .94, .16, z + .02 - w), .022, .023, "wet", .03, 2, push=.01)
    return dict(hip=(0, .84 + .05 * u, -.10), lean=.62 - .38 * u, nod=.42 - .16 * u - .10 * e, look=.18 * e, hands=((-.15 + s, y, z), (.15 + s, y + .02 * e, z)), hold=[wet], feet=((-.17, .075, .02), (.17, .075, -.06)), blink=.44 < t < .47 or .90 < t < .92, mouth=1 if .79 < t < .87 else 0, pole=(.9, -.4, -.3))


CAST = {"dy_dyer": dict(colors=C("cf9870", "2a2422", "d9d2c0", "3a3a40", "2e2a2a", over="24384c", trim="1c2c3c", **KIT), top="shirt", low="pants", over="apron", hair="side", sleeve="roll", wear=band, tall=.96, seed=611)}
CLIPS = {"dy_dyer_lift": ("dy_dyer", lift, 48, 7, 16)}


def draw(): walls(); cloths(); things()
