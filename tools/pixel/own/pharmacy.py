"""약재 가게 葛葉堂 의 그림. 회칠한 두꺼운 벽에 기와를 마름모로 붙인 곳간(土蔵) 한 채다. 문짝도 벽만큼 두껍다.
안은 천장이 높고, 오른쪽 벽 하나가 통째로 작은 서랍(百味箪笥)이다. 높은 창에서 볕이 한 줄기 떨어진다.
꾸밈은 옛 약재상의 정석(약연, 저울, 사기 단지, 매단 약초, 봉투 모양 나무 간판)이다. 가게와 약 이름은 모두 지어냈다."""
import math

import numpy as np
from brush import CLEAR, STEP, Canvas, HUSH
from own.clock import shape
from people import C, S_, V, keys
from ramen import T, plank
from uta import rub

for names, how in (("plaster", (.5, .98, .8)), ("inner", (.55, .95, .85)), ("wood", (.4, 1., .95)), ("dark", (.4, .9, .9)), ("chest", (.4, 1., .95)), ("floor", (.45, .95, .85)), ("ceil", (.5, .9, .9)), ("tatami", (.4, .95, .8)), ("roof", (.4, .9, .7)), ("namako", (.4, .95, .7))):
    HUSH["kp_" + names] = how
S6 = 1 / 6
HERB = ("当帰", "川芎", "甘草", "桂皮", "陳皮", "生姜", "大棗", "芍薬", "葛根", "麻黄", "黄芩", "人参", "茯苓", "杏仁", "半夏", "柴胡", "地黄", "牡丹", "山薬", "紫蘇", "薄荷", "菊花", "枸杞", "丁子", "竜胆", "黄連", "桔梗", "防風", "独活", "白朮")


def surfaces():
    for n, (name, k, lo) in enumerate((("plaster", "s", 6), ("inner", "w", 5))):
        c = Canvas(96, 96, f"{k}{lo}", 2501 + n); [c.fade(c.d.uniform(-10, 80), c.d.uniform(0, 80), c.d.uniform(20, 44), c.d.uniform(16, 40), c.d.choice([-1, -1, 1]), .4, .1) for _ in range(16)]
        for _ in range(5):                                                                # 가는 금
            x, y = c.d.uniform(5, 90), c.d.uniform(0, 60)
            for _ in range(c.d.randint(8, 20)): nx, ny = x + c.d.uniform(-1.4, 1.4), y + c.d.uniform(.6, 2); c.line(x, y, nx, ny, f"{k}{lo - 2}", None, T); x, y = nx, ny
        c.save("kp_" + name)
    c = Canvas(96, 48, "k2", 2503)                                                         # 마름모로 붙인 기와와 볼록한 흰 줄눈
    for i in range(-3, 9):
        for x0, way in ((i * 16, 1), (i * 16 + 48, -1)): [c.rect(x0 + way * y, y, 2.6, T * 1.5, "s6") or c.rect(x0 + way * y, y + T, .7, T, "s4") for y in np.arange(0, 48, T)]
    [c.shift(c.d.uniform(0, 92), c.d.uniform(0, 46), c.d.uniform(.6, 4), T, c.d.choice([1, -1])) for _ in range(260)]; c.save("kp_namako", .6)
    c = Canvas(96, 48, "w4", 2504); plank(c, 0, 0, 96, 48, "w", 4, 12, False); c.save("kp_wood"); c = Canvas(96, 48, "w2", 2505); plank(c, 0, 0, 96, 48, "w", 2, 12, False); c.save("kp_dark")
    c = Canvas(96, 96, "w3", 2506); [c.fade(c.d.uniform(-10, 80), c.d.uniform(0, 80), c.d.uniform(16, 40), c.d.uniform(12, 30), c.d.choice([-1, 1]), .4, .1) for _ in range(16)]; [c.rect(c.d.uniform(0, 95), c.d.uniform(0, 95), T * c.d.choice([1, 2, 3]), T, c.d.choice(["k3", "w4", "w2"])) for _ in range(500)]; [rub(c, c.d.uniform(10, 86), c.d.uniform(10, 86), 10, 9, 130, 1) for _ in range(5)]; c.save("kp_floor")      # 다진 흙바닥
    c = Canvas(64, 64, "w1", 2507); plank(c, 0, 0, 64, 64, "w", 1, 10); c.save("kp_ceil"); c = Canvas(28.8, 57.6, "g5", 2508); [c.rect(0, y, 28.8, T, c.d.choice(["g4", "o4", "g5"])) for y in np.arange(0, 57.6, T * 2)]; [c.shift(x, 0, T, 57.6, -1) for x in np.arange(0, 28, 1.4)]; c.rect(0, 0, 1.3, 57.6, "k2"); c.rect(27.5, 0, 1.3, 57.6, "k2"); c.save("kp_tatami")
    c = Canvas(48, 32, "k2", 2509)
    for x in range(0, 48, 8):
        for y in range(0, 32, 8): c.rect(x, y, 8, 8, f"k{c.d.choice([2, 2, 3])}"); c.rect(x + 5, y, T, 8, "k0"); c.rect(x + 6, y, T, 8, "s3"); c.rect(x, y + 7, 8, 1, "k0")
    c.save("kp_roof"); c = Canvas(16, 16, "k1", 2510); c.specks(0, 0, 16, 16, 24, 1); c.save("kp_iron", .5); c = Canvas(16, 16, "o3", 2511); c.rect(3, 0, 1.4, 16, "o5"); c.rect(10, 0, 2, 16, "o2"); c.save("kp_brass", .4); c = Canvas(16, 16, "s6", 2512); c.save("kp_paper", .4)
    c = Canvas(36, 72, None, 2513)                                                         # 격자 미닫이가 아니라 여닫는 격자문
    c.rect(0, 0, 36, 72, "w3"); c.rect(3, 3, 30, 50, None); [c.rect(3 + i * 3, 3, 1, 50, "w4") for i in range(1, 10)]; [c.rect(3, y, 30, 1, "w3") for y in (18, 36)]; plank(c, 3, 55, 30, 14, "w", 3, 10); c.edge(0, 0, 36, 72, "w5", "k0", T * 2); c.rect(30, 38, 2, 6, "k1"); rub(c, 30, 41, 3, 6, 70, 1); c.save("kp_door")


def fronts():
    c = Canvas(26, 40, "w3", 2520); m = shape(c, [(4, 0), (22, 0), (26, 6), (26, 40), (0, 40), (0, 6)]); c.a[~m] = CLEAR                                                     # 약봉투 모양 나무 간판
    plank(c, 0, 0, 26, 40, "w", 3, 13, False); c.a[~m] = CLEAR; c.rect(0, 6, 26, T * 2, "k1"); c.text("薬", 13, 19, 20, "s6", None, "min", bold=1); c.text("葛葉堂", 13, 34, 6, "o4", None, "min"); c.save("kp_bag", .6)
    c = Canvas(78, 18, "w2", 2521); plank(c, 0, 0, 78, 18, "w", 2, 18, False); c.edge(0, 0, 78, 18, "w4", "k0", T * 3); [c.text(q, 14 + i * 17, 9, 14, "o4", None, "min", bold=1) for i, q in enumerate("葛葉堂")]; c.text("和漢", 68, 5.4, 5.4, "s6", None, "min"); c.text("薬種", 68, 12.6, 5.4, "s6", None, "min"); c.save("kp_name", .7)
    c = Canvas(26, 72, "s6", 2522)                                                          # 벽만큼 두꺼운 문짝. 가장자리가 층층이다
    [c.edge(i * 2, i * 2, 26 - i * 4, 72 - i * 4, "s6", "s3", T * 2) for i in range(4)]; c.rect(8, 8, 10, 56, "s5"); c.ring(13, 36, 2, "k1", "k2"); c.drips(0, 0, 26, 12, 20); [c.fade(c.d.uniform(0, 20), c.d.uniform(0, 60), 10, 14, -1, .3, 0) for _ in range(6)]; c.save("kp_thick", .7)
    c = Canvas(18, 46, "s6", 2523); [c.text(q, 9, 6.6 + i * 11, 9, "k1", None, "min", bold=1) for i, q in enumerate("煎じ薬")]; c.rect(6, 40, 6, 4, "r2"); c.edge(0, 0, 18, 46, None, "w5", T); c.save("kp_flag", .5)


def chest():
    """서랍 벽. 한 칸이 가로 24, 세로 20센티미터"""
    u, h = 7.68, 6.4; c = Canvas(u * 22, h * 17, "w2", 2530, scale=6); n = 0
    for r in range(17):
        for q in range(22):
            x, y = q * u, r * h; k = c.d.choice([3, 3, 4, 4, 4, 5]); c.rect(x + .5, y + .5, u - 1, h - 1, f"w{k}"); [c.rect(x + .5 + c.d.uniform(0, 3), y + c.d.uniform(1, 5.4), c.d.uniform(1, 3.4), T, f"w{k + c.d.choice([-1, 1])}") for _ in range(4)]; c.edge(x + .5, y + .5, u - 1, h - 1, f"w{min(6, k + 1)}", "w1", T)
            c.rect(x + 2, y + 1.1, 3.7, 1.9, "s6" if c.d.random() < .8 else "w6"); c.text(HERB[(q * 7 + r * 11) % len(HERB)], x + 3.85, y + 2.05, 1.8, "k1", None, "min"); c.rect(x + 3.2, y + 3.7, 1.3, T, "o3"); c.ring(x + 3.85, y + 4.4, .7, "k0", None)
    c.save("kp_chest", .5)
    c = Canvas(u - 1, h - 1, "w4", 2531, scale=6); c.rect(1.5, .6, 3.7, 1.9, "s6"); c.text("甘草", 3.35, 1.55, 1.7, "k1", None, "min"); c.ring(3.35, 3.9, .7, "k0", None); c.edge(0, 0, u - 1, h - 1, "w6", "w1", T); c.save("kp_drawer", .4)


def wares():
    for n, (k, words) in enumerate((("s6", "川芎"), ("s6", "桂皮"), ("b2", "丁子"), ("w5", "陳皮"), ("t3", "薄荷"))):     # 사기 단지의 몸. 가로가 둘레다
        c = Canvas(20, 9, k, 2540 + n, scale=6); [c.shift(c.d.uniform(0, 18), c.d.uniform(0, 9), c.d.uniform(.5, 3), S6, c.d.choice([1, -1])) for _ in range(40)]; kk = "b2" if k == "s6" else "s6"
        for x in (0, 10): c.rect(x + 2.6, 1.6, 4.4, 4.6, "s6"); c.edge(x + 2.6, 1.6, 4.4, 4.6, kk if k == "s6" else "k1", kk if k == "s6" else "k1", S6); c.text(words, x + 4.8, 3.9, 2.4, "k1", None, "min")
        [c.rect(0, y, 20, S6 * 2, kk) for y in (.6, 7.6)]; c.save(f"kp_jar{n}", .4)
    for n, k in enumerate(("w4", "o3", "r2", "g3", "w6", "o4")):                             # 바구니에 말리는 약재
        kk, lo = k[0], int(k[1]); c = Canvas(16, 12, f"{kk}{max(0, lo - 2)}", 2550 + n, scale=6)      # 네모난 나무 상자에 수북이
        for _ in range(620): x, y = c.d.uniform(.6, 15.4), c.d.uniform(.6, 11.4); q = c.d.choice([lo - 1, lo - 1, lo, lo, lo + 1]); b = c.d.uniform(0, 6.28); l = (1.2, .7, .5, .8, 1., .6)[n]; c.line(x, y, x + math.cos(b) * l, y + math.sin(b) * l, f"{kk}{max(0, min(6, q))}", None, S6 * c.d.choice([1, 2]))
        c.save(f"kp_herb{n}", .4)
    for n, (k, m) in enumerate((("g2", "g3"), ("g3", "o3"), ("w4", "o3"), ("v3", "g2"))):       # 들보에 매단 약초 다발
        c = Canvas(12, 22, None, 2560 + n)
        for _ in range(46): x = 6 + c.d.gauss(0, .5); a = c.d.gauss(0, .30); l = c.d.uniform(11, 19); c.line(x, 2, x + math.sin(a) * l, 2 + math.cos(a) * l, c.d.choice([k, m, f"{k[0]}{int(k[1]) - 1}"]), None, T); y = 2 + math.cos(a) * l; xx = x + math.sin(a) * l; c.rect(xx - .5, y - 1, 1, c.d.uniform(1, 2.4), c.d.choice([k, m]))
        c.rect(4.8, 3, 2.4, 1.2, "w6"); c.save(f"kp_bunch{n}", .5)
    c = Canvas(30, 30, "w5", 2566); c.rect(1, 1, 28, 28, "s6"); c.text("人体之図", 15, 3.4, 2.6, "k1", None, "min")                                        # 경혈 그림
    m = shape(c, [(12.6, 11), (17.4, 11), (20.6, 13), (22.4, 21), (21, 21.4), (18.6, 15), (18, 20), (18.4, 28), (15.8, 28), (15, 21), (14.2, 28), (11.6, 28), (12, 20), (11.4, 15), (9, 21.4), (7.6, 21), (9.4, 13)]); c.a[m] = STEP["w6"]; c.ring(15, 8.4, 2.1, "w4", "w6"); c.ring(15, 8.4, 1.3, "w6", "w6"); c.rect(14.2, 7.6, 1.6, 1.6, "w6"); c.rect(14.3, 10, 1.4, 1.4, "w6"); [c.rect(15 + dx, y, T, T, "r2") for dx, y in ((-3, 12), (3, 12), (0, 13), (0, 15), (0, 17), (-2, 18), (2, 18), (-5.4, 17), (5.4, 17), (-2, 23), (2, 23), (-2, 26), (2, 26))]; [c.line(15 + dx, 12, 15 + dx * .7, 26, "b2", None, T) for dx in (-3, 3)]; c.edge(0, 0, 30, 30, "w3", "w2", T * 2); c.save("kp_chart", .5)
    c = Canvas(20, 26, "w6", 2567); [c.rect(15 - i * 3.4, 3, T, c.d.uniform(14, 20), "k2") for i in range(4)]; c.edge(0, 0, 20, 26, None, "w4", T); c.save("kp_scroll", .5)
    c = Canvas(14, 9, None, 2568); c.turned(7, 0, [(0, .6), (1.2, .8), (1.4, 1.8), (2.8, 5.6), (4, 6.6), (4.6, 6.8)], "s", 5); c.ring(7, 6, 2., "o5", "o5", 235); c.save("kp_lamp", .3); c = Canvas(6, 8, "s6", 2569, scale=6); c.edge(0, 0, 6, 8, None, "w5", S6); c.text("内服薬", 3, 2.4, 1.5, "r2", None, "min"); [c.rect(1, 4 + i * 1., 4, S6, "k3") for i in range(3)]; c.save("kp_packet", .3)
    c = Canvas(12, 7, "w4", 2570, scale=6); plank(c, 0, 0, 12, 7, "w", 4, 7, False); [c.rect(.8 + i * 1.75, .6, 1.3, 5.8, None) for i in range(6)]; c.save("kp_lattice", .3)


# ---- 사람
JARS = dict(powder="ece4cc", spoon="c8a050", root="8a6a44", wheel="3a3634", stick="6b4830", cup="a8b0a8", pouch="7a5a4a")
def weigh(t):
    """작은 숟가락으로 가루를 떠서 저울에 톡톡 덜고, 눈금을 들여다본다"""
    e = keys(t, (0, 0), (.16, 1), (.24, 1), (.40, 0), (.50, 0), (.62, 1), (.68, 1), (.80, 0)); s = (1 - e) * S_(t, 14)
    def scoop(f, ends, face): a = ends[1][0]; f.limb(a, a + V(-.05, .015, .07), .006, .005, "spoon", push=.04); f.stack(a + V(-.055, .008, .075), a + V(-.055, .024, .075), [(0, .008, .008), (1, .016, .016)], "powder" if e < .9 else "spoon", push=.05)
    return dict(sit=1, hip=(0, .16, -.06), feet=((-.20, .06, .16), (.20, .06, .16)), lean=.22, nod=.46 - .10 * (1 - e), look=.34 * e - .10, hands=((-.17, .47, .24), (.05 + .19 * e, .56 + .04 * math.sin(e * math.pi) + .006 * s, .30)), hold=[scoop], blink=.44 < t < .47)
def grind(t):
    """약연의 바퀴를 앞뒤로 굴린다. 몸이 통째로 따라 움직인다"""
    s = S_(t, 6) * (1 - keys(t, (.80, 0), (.84, 1), (.96, 1), (1., 0)))
    def wheel(f, ends, face): a, b = ends[0][0], ends[1][0]; f.limb(a + V(-.03, 0, 0), b + V(.03, 0, 0), .012, .012, "stick", push=.03)
    return dict(sit=1, hip=(0, .17, -.10 + .02 * s), feet=((-.20, .06, .12), (.20, .06, .12)), lean=.40 + .12 * s, nod=.44, look=0., hands=((-.11, .33, .36 + .10 * s), (.11, .33, .36 + .10 * s)), hold=[wheel], blink=.5 < t < .53)
def drawer_(t):
    """사다리에 올라 서랍을 빼내 약재를 한 줌 집고 도로 밀어 넣는다"""
    e = keys(t, (.10, 0), (.26, 1), (.62, 1), (.78, 0)); g = keys(t, (.32, 0), (.38, 1), (.44, 0), (.48, 1), (.54, 0)); return dict(hip=(0, .90, -.05), feet=((-.12, .075, .06), (.12, .335, .12)), lean=.12, nod=.10 + .22 * g, look=.14, hands=((-.20, 1.10, .24), (.12, 1.42 + .03 * g, .46 - .20 * e + .06 * g)), hold=[], blink=.88 < t < .91)
def await_(t):
    """보자기를 무릎에 얹고 서랍 벽을 올려다보며 기다린다"""
    a = 2 * math.pi * t
    def pouch(f, ends, face): f.stack(V(0, .56, .20), V(0, .72, .20), [(0, .13, .09), (.6, .12, .08), (1, .03, .03)], "pouch", .5, 3, push=.03)
    return dict(sit=1, hip=(0, .47, -.06), feet=((-.10, .07, .24), (.10, .07, .26)), lean=.12, nod=-.06 + .10 * S_(t, 1), look=.40 * math.sin(a), hands=((-.09, .66, .28), (.09, .66, .28)), hold=[pouch], blink=.30 < t < .33 or .74 < t < .76)


CAST = {
    "herbalist": dict(colors=C("dba888", "8e8a86", "4a5450", "3a3a40", "2a2624", over="d8d2c0", **JARS), top="knit", low="pants", over="apron", hair="bun", fem=True, old=1, glasses="6a5a48", seed=171),
    "grinder_": dict(colors=C("d29e7a", "2a2422", "5c6a70", "3c3a38", "2a2624", over="4a4038", **JARS), top="shirt", low="pants", over="apron", hair="buzz", sleeve="roll", seed=172),
    "herbgirl": dict(colors=C("deac8a", "2e2522", "4c6672", "3e4450", "2e2826", over="c8c0aa", **JARS), top="knit", low="pants", over="apron", hair="bob", fem=True, tall=.95, seed=173),
    "cougher": dict(colors=C("cc9874", "b0aca4", "6a5a4c", "44424a", "2e2826", over="4a4c44", scarf="8a4a3c", **JARS), top="knit", low="pants", over="jacket", hair="short", old=1, scarf=1, tall=.95, seed=174),
}
CLIPS = {"herbalist_weigh": ("herbalist", weigh, 80, 9, 16), "grinder__roll": ("grinder_", grind, 64, 12, 16), "herbgirl_drawer": ("herbgirl", drawer_, 72, 8, 16), "cougher_wait": ("cougher", await_, 64, 6, 16)}


def draw(): surfaces(); fronts(); chest(); wares()
