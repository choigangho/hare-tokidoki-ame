"""전철 보는 자리 앞 벽돌집의 빵집(QuietBread.gd) 그림과 사람. 벽돌 화덕에서 저녁 빵을 한 번 더 굽는다. 집 이름은 지어냈다.
이름은 bd_ 로 시작한다. 한 눈금이 1/32 m."""
import numpy as np
from people import C, S_, V, keys
from brush import CLEAR, Canvas
from own.family import S


def things():
    def crust(name, k, lo, hi, seed, flour=0, slash=False):
        c = Canvas(20, 12, k, seed, scale=S); d = c.d; c.fade(0, 0, 20, 5, 1, .8, 0); c.fade(0, 7, 20, 5, -1, 0, .8); c.specks(0, 0, 20, 12, 16, -1); c.specks(0, 0, 20, 12, 10, 1)
        if slash: [c.line(x, 9, x + 3.4, 2, "o5", None, .8) or c.line(x + .8, 9, x + 4.2, 2, lo, None, .35) for x in range(0, 20, 5)]
        for _ in range(flour): c.rect(d.uniform(0, 19), d.uniform(0, 11), d.uniform(.3, 1.4), d.uniform(.2, .6), "s6")
        c.save(name, .4)
    crust("bd_bun", "o2", "o1", "o3", 1770); crust("bd_dark", "w3", "w2", "w4", 1771); crust("bd_long", "o3", "o2", "o4", 1772, 0, True); crust("bd_round", "w4", "w2", "w5", 1773, 46); crust("bd_loaf", "o2", "o1", "o3", 1774)
    c = Canvas(12, 12, "o5", 1775, scale=S); c.edge(0, 0, 12, 12, "o2", "o1", 1.1); c.specks(1, 1, 10, 10, 16, -1); c.save("bd_crumb", .3)
    # 벽에 세운 글자. 같은 모양을 겹쳐 두께를 낸다
    for n, k, q in (("bd_name", "o3", 1776), ("bd_name_b", "w1", 1777)):
        c = Canvas(176, 30, None, q, scale=S); c.text("あけぼの製パン", 88, 15, 24, k, bold=1)
        if n == "bd_name": y = np.arange(c.a.shape[0])[:, None]; c.fade(0, 0, 176, 13, 1, .9, .1); c.fade(0, 18, 176, 12, -1, 0, .6)
        c.save(n, .3)
    c = Canvas(30, 31, "o5", 1778, scale=S); d = c.d; c.specks(0, 0, 30, 31, 50, -1); c.specks(0, 0, 30, 31, 30, 1); c.text("パン", 15, 14.6, 11.6, "r2", bold=1); c.text("焼きたて", 15, 24.6, 4.8, "r2"); c.save("bd_slice", .3)      # 식빵 한 쪽 모양의 간판
    c = Canvas(31, 44, "g1", 1779, scale=S); d = c.d; c.edge(0, 0, 31, 44, "w5", "w3", 1.6); c.fade(1.6, 1.6, 27.8, 40, 1, .3, .1); c.text("焼きあがり", 15.5, 6.4, 4.8, "o5")
    for i, (a, b) in enumerate((("朝", "六時"), ("昼", "十一時半"), ("夕", "五時"))): c.text(a, 7, 14 + i * 7, 4.4, "r4" if i == 2 else "s6"); c.text(b, 20, 14 + i * 7, 4.4, "s6")
    c.line(4, 32.4, 27, 32.4, "s5", None, .3); c.text("本日 あんぱん", 15.5, 36, 3.4, "s6"); c.text("レモンぱん", 15.5, 40.2, 3.4, "o5"); c.save("bd_hours", .3)
    c = Canvas(9, 6, "s6", 1780, scale=S); c.edge(0, 0, 9, 6, "s5", "s3", .4); c.text("八十円", 4.5, 3.1, 2.5, "r3"); c.save("bd_tag", .2)
    # 나무 빵 상자
    c = Canvas(26, 6, "w5", 1781, scale=S); d = c.d; c.edge(0, 0, 26, 6, "w6", "w3", .5); [c.shift(d.uniform(0, 20), d.uniform(0, 5.6), d.uniform(3, 9), .25, -1) for _ in range(10)]; c.text("あけぼの", 13, 3.2, 3.6, "r2"); c.rect(3, 2, 2.4, 1.4, "k1"); c.rect(20.6, 2, 2.4, 1.4, "k1"); c.save("bd_box", .3)
    # 안벽: 흰 타일 위의 선반. 밀가루 자루, 틀, 잼 병
    c = Canvas(128, 80, "s5", 1782, scale=S); d = c.d
    for j in range(20):
        for i in range(33): x = i * 4 - (j % 2) * 2; c.rect(x + .15, j * 4 + .15, 3.7, 3.7, d.choice(("s6", "s6", "s5"))); c.rect(x + .15, j * 4 + 3.5, 3.7, .35, "s4")
    for y in (20, 38):
        x = 2
        while x < 122:
            q = d.random()
            if q < .34: w = 6.5; c.slab(x, y - 9, w, 9, "s6", "s6", "s4"); c.rect(x + .6, y - 10, w - 1.2, 1.4, "s5"); c.text(d.choice(("粉", "糖", "塩")), x + w / 2, y - 4.6, 4, d.choice(("b2", "r3", "g2"))); x += w + .6
            elif q < .68:
                k = d.choice(("r3", "o3", "r2", "v3", "o4")); c.slab(x, y - 6, 3.6, 6, k, f"{k[0]}{int(k[1]) + 1}", f"{k[0]}{int(k[1]) - 1}"); c.rect(x - .1, y - 7, 3.8, 1.4, "s6"); c.rect(x + .5, y - 4.2, 2.6, 2, "s6"); x += 4.2
            else: [c.slab(x + n * .5, y - 2.2 - n * 2, 9 - n, 2, "s3", "s5", "k3") for n in range(3)]; x += 10
        c.rect(0, y, 128, 1.3, "w5"); c.rect(0, y + 1.3, 128, .8, "w2"); c.fade(0, y + 2.1, 128, 4, -1, .7, 0)
    c.save("bd_back", .3)
    c = Canvas(30, 20, "r3", 1783, scale=S); d = c.d      # 화덕 속의 숯불
    for _ in range(260): x, y = d.uniform(0, 29), 20 - abs(d.gauss(0, 7)); c.rect(x, y, d.uniform(.5, 2.2), d.uniform(.5, 2), d.choice(("o3", "o4", "o5", "r4", "r3")), d.choice((140, 220, 255)))
    c.fade(0, 0, 30, 8, -1, .9, .1); c.save("bd_fire", .3)
    c = Canvas(20, 26, "s6", 1784, scale=S); d = c.d; c.edge(0, 0, 20, 26, "s6", "s3", .7); c.rect(2, 5, 16, 15, "b2"); c.rect(2.8, 5.8, 14.4, 13.4, "s6"); c.text("強力粉", 10, 9.6, 4.4, "b2"); c.text("二十五瓩", 10, 15.6, 3, "r3"); [c.shift(d.uniform(0, 17), d.uniform(0, 25), d.uniform(1, 6), .3, -1) for _ in range(16)]; c.save("bd_sack", .3)
    # 윗벽에 쓴 오래된 광고. 밀 이삭 둘과 글씨
    c = Canvas(290, 44, None, 1785, scale=S); d = c.d
    c.text("夕がたの 焼きたて", 128, 16, 21, "r3", bold=1); c.text("五時の鐘が なったら あけぼの製パン", 128, 35, 10, "b2", bold=1)
    for s, x0 in ((1, 8), (-1, 248)):
        for i in range(9): y = 4 + i * 3.6; x = x0 + 9; [c.line(x, y + 4, x + q * 4.4, y, "o2", None, 1.5) for q in (-1, 1)]
        c.line(x0 + 9, 3, x0 + 9, 42, "o2", None, 1)
    for _ in range(420): c.rect(d.uniform(0, 289), d.uniform(0, 43), d.uniform(.2, 1.1), d.uniform(.2, 2.4), None)
    c.save("bd_paint", .3)
    c = Canvas(48, 12, "w4", 1786, scale=S); d = c.d; c.rect(0, 0, 48, 1, "w6"); c.rect(0, 1, 48, .5, "w2"); [c.shift(d.uniform(0, 42), d.uniform(1.6, 11), d.uniform(3, 14), .3, d.choice((-1, 1))) for _ in range(22)]; [c.rect(x, 1.5, .4, 10.5, "w2") for x in range(0, 48, 8)]; c.save("bd_wood", .3)
    for i, q in enumerate("あけぼの製パン"):      # 아치를 따라 둘러 붙일 한 글자씩
        for n, k in (("a", "o4"), ("b", "w1")): c = Canvas(27, 27, None, 1787, scale=S); c.text(q, 13.5, 13.8, 25, k, bold=1); c.save(f"bd_{n}{i}", .3)
    c = Canvas(64, 48, "t4", 1788, scale=S); d = c.d      # 푸르게 녹슨 구리 지붕. 이음매가 돋아 있다
    for _ in range(90): c.specks(d.uniform(0, 60), d.uniform(0, 44), 6, 5, 3, d.choice((-1, -1, 1)))
    for x in range(0, 64, 16): c.rect(x, 0, .9, 48, "t3"); c.rect(x + .9, 0, .5, 48, "t5"); c.rect(x + 1.4, 0, .4, 48, "t2")
    for y in (12, 36): c.rect(0, y, 64, .35, "t3")
    for _ in range(16): c.shift(d.uniform(0, 63), d.uniform(0, 20), d.uniform(.5, 1.6), d.uniform(8, 26), d.choice((-1, 1)))
    c.save("bd_copper", .4)
    c = Canvas(26, 92, None, 1789, scale=S); d = c.d      # 굴뚝에 흰 칠로 쓴 두 글자
    for i, q in enumerate("パン"): c.text(q, 13, 24 + i * 34, 25, "s6", bold=2)
    for _ in range(300): c.rect(d.uniform(0, 25), d.uniform(0, 91), d.uniform(.3, 1.3), d.uniform(.3, 1.6), None)
    c.save("bd_stack", .3)


KIT = dict(peel="a77c4e", loaf="b9742f", bag="d9c9a0", tong="9a958a")
def peel_(t):
    """긴 나무 주걱으로 화덕에 반죽을 넣고, 부푼 빵을 꺼내 돌아본다"""
    u = keys(t, (0, 0), (.16, 1), (.34, 1), (.50, 0), (.62, 0), (.74, 1), (.84, 1), (.96, 0)); w = S_(t, 2)
    full = .40 < t < .70
    z = .18 + .26 * u
    def tool(f, ends, face):
        a = V(.10, .98, z - .55); b = V(.02, 1.06, z + .95); f.limb(a, b, .016, .016, "peel"); f.stack(b - V(0, .012, .04), b + V(0, .012, .30), [(0, .13, .012), (1, .13, .012)], "peel", .0, 4, push=.0)
        if full: [f.ball(b + V(q, .06, .14 + r), .07, "loaf") if hasattr(f, "ball") else f.stack(b + V(q, .01, .14 + r), b + V(q, .09, .14 + r), [(0, .07, .07), (.6, .07, .07), (1, .02, .02)], "loaf", .0, 8, push=.0) for q, r in ((-.06, 0), (.07, .02), (0, -.11))]
    return dict(hip=(.0, .875, .06 * u), lean=.10 + .16 * u, nod=.16, look=.10 * w, feet=((-.10, .075, .16), (.12, .075, -.16)), hands=((-.02, 1.05, z + .22), (.10, .99, z - .18)), hold=[tool], blink=.20 < t < .23 or .66 < t < .69, mouth=0)
def sell_(t):
    """집게로 빵을 집어 종이봉투에 담고 고개를 숙인다"""
    u = keys(t, (0, 0), (.12, 1), (.24, 1), (.36, 0), (.46, 1), (.56, 1), (.66, 0)); b = keys(t, (0, 0), (.74, 0), (.81, 1), (.88, 1), (.96, 0)); q = S_(t, 1)
    def bag(f, ends, face): h = ends[0][0]; f.stack(h + V(.03, -.10, .03), h + V(.03, .14, .03), [(0, .075, .05), (1, .085, .055)], "bag", .0, 4, push=.0)
    def tong(f, ends, face):
        h = ends[1][0]; e = h + V(.0, -.10 - .03 * u, .15); f.limb(h, e, .008, .008, "tong")
        if u > .5 or .24 < t < .36 or .56 < t < .66: f.stack(e - V(0, .03, 0), e + V(0, .04, 0), [(0, .05, .05), (.6, .05, .05), (1, .015, .015)], "loaf", .0, 8, push=.0)
    return dict(hip=(.02 * q, .895, 0), lean=.05 + .30 * b + .06 * u, nod=.14 + .25 * b, look=.20 * u, feet=((-.09, .075, .02), (.10, .075, .03)), hands=((-.14, 1.04, .24), (.10 + .16 * u, 1.10 - .08 * u, .26 + .08 * u)), hold=[bag, tong], blink=.30 < t < .33 or .78 < t < .86, mouth=1 if .68 < t < .78 else 0)
def wait_b(t):
    """퇴근길에 들러 지갑을 쥐고 진열장을 훑어본다"""
    g = keys(t, (0, -.5), (.25, -.3), (.40, .4), (.70, .5), (.85, -.4)); n = keys(t, (0, 0), (.50, 0), (.57, 1), (.66, 1), (.74, 0)); q = S_(t, 1)
    def bag(f, ends, face): h = ends[0][0]; f.stack(h + V(0, -.30, 0), h + V(0, -.06, 0), [(0, .05, .15), (1, .045, .14)], "bag2", .0, 4, push=.0)
    return dict(hip=(.02 * q, .895, 0), lean=.06 + .10 * n, nod=.16 + .10 * n, look=g, feet=((-.09, .075, .03), (.10, .075, -.03)), hands=((-.24, .74, .04), (.12 + .08 * n, 1.02 + .12 * n, .20 + .20 * n)), hold=[bag], blink=.12 < t < .15 or .60 < t < .63, mouth=1 if .54 < t < .62 else 0)
CAST = {
    "bd_baker": dict(colors=C("c98f6a", "3a3230", "e8e2d2", "8a8e90", "2e2a28", over="efe9da", trim="d4ccb8", hat="f0eadc", **KIT), top="tee", low="pants", over="apron", hat="cap", hair="short", old=1, tall=1.0, fat=1.10, sleeve="roll", seed=1790),
    "bd_girl": dict(colors=C("e3b494", "3a2620", "d98f5a", "5a4a42", "3a2c28", over="efe6d0", trim="d8c9a8", **KIT), top="tee", low="pants", over="apron", hair="bob", fem=True, face="soft", tall=.95, fat=.94, sleeve="short", seed=1791),
    "bd_guest": dict(colors=C("d9a582", "2a2222", "6f8a96", "3a4048", "2a2422", bag2="6b4830", **KIT), top="shirt", low="pants", hair="short", tall=1.0, fat=1.0, sleeve="roll", glasses="2a2422", seed=1792)}
CLIPS = {"bd_baker_peel": ("bd_baker", peel_, 48, 6, 16), "bd_girl_sell": ("bd_girl", sell_, 48, 7, 16), "bd_guest_look": ("bd_guest", wait_b, 48, 6, 16)}


def draw(): things()
