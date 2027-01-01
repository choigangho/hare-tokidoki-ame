"""전철 보는 자리(QuietSeat.gd)의 그림과 사람. 역에서 일하던 할아버지와 전철을 좋아하는 손자가 저녁마다 나온다.
역 이름은 지어냈다(육교와 같은 あさなぎ). 이름은 rt_ 로 시작한다. 한 눈금이 1/32 m."""
import numpy as np
from people import C, S_, V, keys
from brush import CLEAR, Canvas, STEP
from own.family import poly, S


def things():
    c = Canvas(64, 30, "w2", 1800, scale=S); d = c.d      # 헌 침목으로 깐 바닥
    for j in range(4):
        y = j * 7.5; k = ("w3", "s2", "w3", "w2")[j]; c.rect(0, y + .3, 64, 6.9, k); c.rect(0, y + .3, 64, .4, "w4"); c.rect(0, y + 7, 64, .5, "w0")
        for _ in range(34): c.shift(d.uniform(0, 58), y + d.uniform(.8, 6.4), d.uniform(3, 15), .28, d.choice([-1, -1, 1]))
        for x in (d.uniform(6, 20), d.uniform(38, 56)): c.ring(x, y + 3.7, .8, "k2", "s2"); c.rect(x - .4, y + 4.6, .8, 1.4, "w1")
        for _ in range(3): x = d.uniform(0, 56); c.line(x, y + d.uniform(2, 5), x + d.uniform(3, 8), y + d.uniform(2, 5), "w0", None, .3)
    c.save("rt_deck", .8)
    c = Canvas(48, 30, "s6", 1801, scale=S); c.edge(0, 0, 48, 30, "s5", "s2", .8); c.text("あさなぎ", 24, 9, 9, "k1"); c.text("ASANAGI", 24, 16.4, 2.6, "k2"); c.rect(0, 19, 48, 4.6, "b3"); c.rect(21.7, 19, 4.6, 4.6, "r4"); c.text("しおみ", 9.5, 26.6, 3.2, "k2"); c.text("はまべ", 38.5, 26.6, 3.2, "k2")      # 역에서 물러난 이름판
    for _ in range(26): x, y = c.d.uniform(0, 47), c.d.choice([.6, 29, 18.7]); c.rect(x, y, c.d.uniform(.3, 1), c.d.uniform(.3, 1.4), c.d.choice(["w4", "w5", "r2"]))
    c.drips(0, .8, 48, 16, 18, -1); c.save("rt_name", .5)
    # 손자가 크레용으로 쓴 오늘의 전철
    c = Canvas(26, 32, "w4", 1802, scale=S); c.edge(0, 0, 26, 32, "w5", "w2", .7); c.rect(1.6, 1.6, 22.8, 28.8, "s6"); c.text("きょうの でんしゃ", 13, 4.4, 2.5, "b2")
    c.rect(3.4, 8, 12.4, 5.4, "s4"); c.rect(3.4, 11, 12.4, 1, "b3"); [c.rect(4.6 + i * 2.8, 8.9, 1.9, 1.6, "o5") for i in range(4)]; [c.ring(x, 13.7, .9, "k2", "s3") for x in (5.6, 8, 11.4, 13.8)]; c.line(9, 8, 10.4, 6.5, "k2", None, .3); c.line(10.4, 6.5, 8, 6.3, "k2", None, .3); c.ring(21, 9, 1.7, "r3", "r4"); [c.line(21 + 2.1 * np.cos(a), 9 + 2.1 * np.sin(a), 21 + 3 * np.cos(a), 9 + 3 * np.sin(a), "r3", None, .35) for a in np.arange(0, 6.2, .8)]
    def tally(x, y, n, k):
        for a in ((-1, -1.3, 1, -1.3), (0, -1.3, 0, 1.3), (0, 0, 1, 0), (-.8, -.1, -.8, 1.3), (-1.3, 1.3, 1.3, 1.3))[:n]: c.line(x + a[0], y + a[1], x + a[2], y + a[3], k, None, .38)
    for i, (w, ns, k) in enumerate((("ぎんいろ", (5, 5, 3), "k2"), ("きいろ", (5, 1), "o2"), ("かもつ", (2,), "r3"))): y = 17.6 + i * 4.3; c.text(w, 7, y, 1.9, k); [tally(14 + q * 3.5, y, n, k) for q, n in enumerate(ns)]; c.rect(3, y + 2.1, 20, .2, "s4")
    c.rect(11.9, .3, 2.2, 1.6, "r3"); c.save("rt_tally", .3)
    c = Canvas(20, 13, "s6", 1803, scale=S); c.rect(0, 0, 20, 2.6, "b2"); c.text("上り 下り", 10, 1.4, 1.5, "s6")
    for i in range(6): c.text(str(5 + i * 3), 2.2, 4 + i * 1.6, 1.2, "r3"); [c.rect(4 + q * 2.1, 3.5 + i * 1.6, 1.2, .8, "s3" if (i * q + q) % 4 else "r4") for q in range(7)]
    c.edge(0, 0, 20, 13, "s5", "s2", .3); c.save("rt_times", .2)
    c = Canvas(13, 4.4, "s5", 1804, scale=S); c.rect(0, 2.7, 13, .7, "b3"); [c.slab(.8 + i * 2.4, .7, 1.7, 1.5, "b1", "b3", "k2") for i in range(5)]; c.rect(0, 0, 13, .35, "s6"); c.rect(0, 4, 13, .4, "k2"); c.save("rt_toy", .2)      # 나무를 깎아 칠한 전철
    c = Canvas(10, 10, None, 1805, scale=S); poly(c, [(.4, 5), (5, .6), (9.6, 5), (5, 9.4)], "b3"); poly(c, [(1.6, 5), (5, 1.8), (8.4, 5), (5, 8.2)], "b4"); [c.ring(x, y, 1.75, "s6", "s6") for x, y in ((3.9, 5), (6.3, 5.2))]; [c.rect(x - .7, y + .3, 1.4, 1.2, "k2") for x, y in ((3.9, 5), (6.3, 5.2))]; c.save("rt_rice", .2)
    c = Canvas(16, 8, "b2", 1806, scale=S); c.rect(0, 1.3, 16, .5, "s5"); c.rect(0, 6, 16, .5, "s5"); c.fade(0, 0, 16, 8, 1, .3, 0, True); c.save("rt_flask", .3)
    for n, k, g in (("red", "r4", 210), ("green", "g5", 200)): c = Canvas(8, 8, k, 1807, scale=S); c.g[:] = g; c.ring(4, 4, 2, f"{k[0]}5", f"{k[0]}5", g); c.save(f"rt_{n}", .1)
    c = Canvas(32, 32, None, 1809, scale=S); [c.line(x, 0, x + 32, 32, "s5", None, .28) for x in range(-32, 32, 4)]; [c.line(x + 32, 0, x, 32, "s4", None, .28) for x in range(-32, 32, 4)]; c.save("rt_net", .2)


# --- 사람
KIT = dict(watch="d2ac4a", dial="f4eedc", chain="a88838", toy="b8bcb4", toyb="3f6480")
def point_(t):
    """회중시계를 꺼내 보고, 일어서지 않은 채 팔을 곧게 뻗어 선로를 가리킨다. 역에 있을 때의 버릇이다"""
    w = keys(t, (0, 0), (.08, 0), (.18, 1), (.40, 1), (.48, 0)); p = keys(t, (0, 0), (.50, 0), (.57, 1), (.76, 1), (.86, 0)); g = keys(t, (0, 0), (.86, 0), (.91, 1), (.97, 1), (1, 0)); b = S_(t, 3) * .005
    def watch(f, ends, face):
        h = ends[0][0]
        if w > .15: f.limb(V(-.07, .80, .14), h + V(.01, .0, .02), .004, .004, "chain"); a = h + V(.02, .025, .03); f.stack(a, a + V(0, .014, .012), [(0, .034, .034), (1, .032, .032)], "watch", push=.02); f.stack(a + V(0, .013, .010), a + V(0, .018, .014), [(0, .026, .026), (1, .026, .026)], "dial", push=.03)
    return dict(sit=1, hip=(0, .47, -.05), feet=((-.12, .075, .27), (.12, .075, .25)), lean=.12 - .08 * p, nod=.06 + .30 * w - .08 * p, look=.55 * g, hands=((-.17 + .09 * w, .60 + .24 * w + b, .22 + .08 * w), (.16 - .02 * p, .60 + .66 * p + b, .22 + .40 * p)), hold=[watch], blink=.26 < t < .29 or .62 < t < .64 or .92 < t < .95, mouth=2 if .58 < t < .64 else (1 if .64 < t < .74 else 0))
def wave_(t):
    """발판에 올라서서 난간을 잡고 까치발로 선로 끝을 본다. 전철이 보이면 팔을 크게 흔든다"""
    u = keys(t, (0, 0), (.34, 0), (.42, 1), (.86, 1), (.95, 0)); q = S_(t, 9) * u; h = keys(t, (0, 0), (.10, 1), (.28, 1), (.36, .4), (.5, .8), (.6, .2), (.7, .8), (.8, .2), (1, 0)); g = keys(t, (0, -.5), (.16, -.5), (.24, .5), (.32, .2), (.9, .1), (1, -.5))
    return dict(hip=(.015 * q, .935 + .03 * h, .0), lean=.10 + .05 * (1 - u), nod=-.06, look=g, tilt=.05 * q, feet=((-.09, .075 + .03 * h, -.02), (.09, .075 + .03 * h, .02)), hands=((-.13, .76, .25), (.14 + .10 * q + .10 * u, .76 + .70 * u, .25 - .15 * u)), blink=.12 < t < .15 or .88 < t < .91, mouth=2 if .44 < t < .82 else 0)
CAST = {
    "rt_gramp": dict(colors=C("cf9a76", "c8c4ba", "4e5a72", "3e4450", "2e2a28", over="39465c", trim="2c3648", hat="2c3648", **KIT), top="shirt", low="pants", over="jacket", hat="cap", hair="short", old=1, tall=.96, fat=1.02, hunch=.03, sleeve="roll", glasses="5a4634", seed=1820),
    "rt_boy": dict(colors=C("e0ac86", "2a2122", "e9dfbe", "46566a", "e8e4da", hat="d8a640", **KIT), top="knit", low="pants", hat="cap", hair="short", tall=.70, fat=.88, head=1.07, sleeve="short", seed=1821)}
CLIPS = {"rt_gramp_point": ("rt_gramp", point_, 48, 6, 16), "rt_boy_wave": ("rt_boy", wave_, 48, 8, 16)}


def draw(): things()
