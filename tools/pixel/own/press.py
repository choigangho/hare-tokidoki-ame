"""활판 인쇄소 鉛雨舎 의 그림. 벽돌 빛 긁은 타일을 붙인 좁은 이층집이고, 간판은 거꾸로 새긴 커다란 활자 세 개다.
아래층은 활자 서랍과 손으로 먹이는 인쇄기, 위층은 종이와 봉투를 골라 편지를 쓰는 방이다. 인쇄기의 모양과 움직임은 Press.gd 가 세운다."""
import math
from functools import partial

import numpy as np
from brush import CLEAR, STEP, Canvas, HUSH
from people import C, S_, V, keys
from ramen import T, plank
from uta import rub

for names, how in (("tile", (.4, 1., .85)), ("mortar", (.55, .9, .8)), ("wood", (.4, 1., .95)), ("dark", (.4, .92, .9)), ("floor", (.4, .95, .9)), ("ceil", (.5, .9, .9)), ("wall", (.5, .95, .8)), ("steel", (.4, .95, .8)), ("green", (.35, 1., .9))):
    HUSH["pr_" + names] = how
S6 = 1 / 6
WORDS = "雨晴風花月海坂道灯影夢手紙声朝夕春夏秋冬空雲波舟町人心音色糸石水火木金土日年時今昔遠近白黒青赤山川田野鳥魚虫草葉実東西南北父母兄弟友君私何思言書読見聞行来帰立休入出上中下左右大小高長古新"
def flip(c): c.a = c.a[:, ::-1].copy(); c.g = c.g[:, ::-1].copy(); return c


def shell():
    c = Canvas(96, 48, "o1", 3001)                                                        # 줄을 긁어 구운 타일. 한 장마다 불 먹은 빛이 다르다
    for j in range(16):
        for i in range(-1, 9):
            x, y = i * 12 + (6 if j % 2 else 0), j * 3; c.rect(x, y, 11.6, 2.7, c.d.choice(["w3", "w3", "o2", "w4", "r1", "w2"])); [c.shift(x + k, y, T, 2.7, -1) for k in np.arange(.6, 11.4, 1)]; c.rect(x, y, 11.6, T, "w5")
    [c.fade(c.d.uniform(-10, 90), c.d.uniform(-6, 40), 26, 18, c.d.choice([-1, 1]), .35, 0) for _ in range(8)]; c.drips(0, 0, 96, 12, 20); c.save("pr_tile", .7)
    c = Canvas(96, 96, "s4", 3002); [c.fade(c.d.uniform(-10, 80), c.d.uniform(0, 80), c.d.uniform(20, 44), c.d.uniform(16, 40), c.d.choice([-1, 1]), .5, .1) for _ in range(20)]; [c.px(c.d.uniform(0, 95), c.d.uniform(0, 95), c.d.choice(["s3", "s5", "w5"])) for _ in range(700)]; c.drips(0, 0, 96, 20, 50); c.save("pr_mortar")
    c = Canvas(96, 48, "w3", 3003); plank(c, 0, 0, 96, 48, "w", 3, 12, False); c.save("pr_wood"); c = Canvas(96, 48, "w2", 3004); plank(c, 0, 0, 96, 48, "w", 2, 12, False); c.save("pr_dark")
    c = Canvas(96, 96, "w2", 3005); plank(c, 0, 0, 96, 96, "w", 2, 8, False)               # 잉크와 기름을 먹은 마루
    for _ in range(26): x, y, r = c.d.uniform(4, 92), c.d.uniform(4, 92), c.d.uniform(.5, 3.4); rub(c, x, y, r, r * .8, int(r * 26), -1)
    c.save("pr_floor"); c = Canvas(64, 64, "w1", 3006); plank(c, 0, 0, 64, 64, "w", 1, 10); c.save("pr_ceil")
    c = Canvas(96, 96, "w6", 3007); [c.fade(c.d.uniform(-10, 80), c.d.uniform(0, 80), c.d.uniform(20, 44), c.d.uniform(16, 40), c.d.choice([-1, 1]), .4, .1) for _ in range(16)]; [c.px(c.d.uniform(0, 95), c.d.uniform(0, 95), c.d.choice(["w5", "o4", "s5"])) for _ in range(500)]; c.save("pr_wall")
    c = Canvas(24, 24, "k1", 3008); c.specks(0, 0, 24, 24, 40, 1); c.rect(0, 0, 24, T, "s2"); c.save("pr_iron", .5); c = Canvas(24, 24, "s4", 3009); [c.shift(c.d.uniform(0, 20), c.d.uniform(0, 23), c.d.uniform(2, 8), T, c.d.choice([1, -1])) for _ in range(30)]; c.save("pr_steel", .5)
    c = Canvas(48, 48, "g1", 3010); c.specks(0, 0, 48, 48, 60, 1); [c.rect(c.d.uniform(0, 47), c.d.uniform(0, 47), T, c.d.uniform(.4, 2), c.d.choice(["s3", "k1", "o1"])) for _ in range(40)]; c.save("pr_green", .6)      # 인쇄기의 짙은 풀빛 주물
    c = Canvas(16, 16, "o3", 3011); c.rect(3, 0, 1.4, 16, "o5"); c.rect(10, 0, 2, 16, "o2"); c.save("pr_brass", .5); c = Canvas(24, 24, "s6", 3012); c.specks(0, 0, 24, 24, 26); c.save("pr_paper", .5); c = Canvas(24, 24, "w6", 3013); c.specks(0, 0, 24, 24, 30, 1); c.save("pr_ream", .5)
    c = Canvas(12, 12, "k0", 3014); c.rect(2, 0, 1.6, 12, "k2"); c.rect(5, 0, .6, 12, "s3"); c.save("pr_roller", .3)
    c = Canvas(24, 24, None, 3015); c.ring(12, 12, 11.4, "s3", "k1"); [c.ring(12, 12, r, k, None, None, T) for r, k in ((9, "k2"), (6.6, "b1"), (4, "k2"))]; c.line(4, 7, 12, 12, "s4", None, T * 2); c.save("pr_disc", .3)      # 잉크 판. 도는 것이 보이게 한 줄기가 비친다
    c = Canvas(30, 30, None, 3016); c.ring(15, 15, 14.4, "g2", None, None, 2.4); c.ring(15, 15, 2.6, "s4", "g1"); [c.line(15 + math.cos(a) * 2, 15 + math.sin(a) * 2, 15 + math.cos(a) * 12.6, 15 + math.sin(a) * 12.6, "g2", None, 1.6) for a in np.arange(0, math.tau, math.tau / 5)]; c.save("pr_wheel", .4)
    c = Canvas(16, 12, "r2", 3017); c.edge(0, 0, 16, 12, "r3", "r0", T * 2); c.rect(2, 3, 12, 6, "s6"); c.text("赤", 8, 6, 4, "r2", None, "min"); c.save("pr_can", .4)


def letters():
    for n, q in enumerate("鉛雨舎"):                                                      # 간판: 거꾸로 새긴 활자의 얼굴
        c = Canvas(22, 22, "s3", 3020 + n); c.rect(1.4, 1.4, 19.2, 19.2, "s2"); c.fade(1.4, 1.4, 19, 19, 1, .5, 0); c.text(q, 11.4, 11.6, 17, "k1", None, "min", bold=1); c.text(q, 11, 11, 17, "s6", None, "min", bold=1); c.edge(0, 0, 22, 22, "s5", "k1", T * 2)
        flip(c).save(f"pr_type{n}", .4)
    c = Canvas(14, 50, "k1", 3024); [c.text(q, 7, 7 + i * 9, 8, "o4", None, "min", bold=1) for i, q in enumerate("活版印刷")]; c.text("名刺", 7, 40, 3.6, "s6", None, "min"); c.text("葉書", 7, 45, 3.6, "s6", None, "min"); c.edge(0, 0, 14, 50, "o3", "o2", T * 2); c.save("pr_sign")
    c = Canvas(28, 70, None, 3025); c.rect(0, 0, 28, 70, "g1"); c.rect(3.4, 4, 21.2, 42, None); [c.rect(3.4, y, 21.2, 1, "g1") for y in (17, 31)]; c.rect(4, 50, 20, 16, "g2"); c.edge(4, 50, 20, 16, "k1", "g3", T * 2); c.edge(0, 0, 28, 70, "g3", "k0", T * 2); c.rect(24.8, 38, 1.6, 6, "o4"); c.save("pr_door")
    c = Canvas(24, 9, None, 3026, scale=6); c.text("鉛雨舎", 12, 2.8, 4.6, "o5", None, "min"); c.text("二階 文具と手紙", 12, 7.2, 2.2, "o5", None, "min"); c.save("pr_glass", .1)
    # 활자 서랍: 칸마다 거꾸로 선 글자의 얼굴이 가득하다
    for n in range(4):
        c = Canvas(30, 22, "w1", 3030 + n, scale=6)
        for j in range(11):
            for i in range(14):
                x, y = .6 + i * 2.08, .5 + j * 1.94; full = c.d.choice([1, 1, 1, .7, .4]); q = c.d.choice(WORDS); c.rect(x, y, 1.9, 1.76, "k0")
                for v in range(3):
                    for u in range(3):
                        if (v * 3 + u) / 9 < full: a, b = x + .06 + u * .6, y + .06 + v * .56; c.rect(a, b, .52, .48, c.d.choice(["s4", "s5", "s3"])); c.rect(a + c.d.choice([.17, 0.]), b + .1, S6, S6 * c.d.choice([1, 2]), "k1"); c.rect(a, b + .32, .34, S6, "k1") if c.d.random() < .5 else 0
        c.edge(0, 0, 30, 22, "w4", "k0", S6 * 3); flip(c).save(f"pr_case{n}", .35)
    c = Canvas(18, 5, "w3", 3035); plank(c, 0, 0, 18, 5, "w", 3, 5, False); c.edge(0, 0, 18, 5, "w4", "k0", T * 1.5); c.ring(9, 2.8, 1.3, "o3", "k0"); c.rect(1.6, 1.2, 4, 2.6, "s6"); c.text("六号", 3.6, 2.4, 1.8, "k1", None, "min"); c.save("pr_drawer")
    c = Canvas(20, 14, "k0", 3036, scale=6)                                                # 짜 놓은 판
    for i in range(12):
        x = 17.6 - i * 1.42
        for j in range(8 if i % 4 else 5): c.rect(x, 1 + j * 1.5, 1.2, 1.3, "s5"); c.text(c.d.choice(WORDS), x + .6, 1.66 + j * 1.5, 1.1, "k1", None, "min")
    c.edge(0, 0, 20, 14, "s3", "s3", S6 * 4); flip(c).save("pr_forme", .3)
    c = Canvas(16, 10, "w3", 3037); c.edge(0, 0, 16, 10, "w5", "k0", T * 2); c.rect(1, 1, 14, 8, "k0"); [c.rect(1.2 + i, 1.2 + j * 1.3, .8, 1.1, c.d.choice(["s4", "s5"])) for i in range(14) for j in range(6 if i < 9 else 3)]; c.save("pr_box", .4)


def prints():
    def sheet(n, w, h, fill="s6"): return Canvas(w, h, fill, 3040 + n, scale=6)
    c = sheet(0, 12, 17); c.rect(1, 1, 10, 15, None); c.rect(1, 1, 10, 15, "s6"); [c.text(q, 9.4 - (i // 7) * 1.8, 2.6 + (i % 7) * 1.7, 1.5, "k1", None, "min") for i, q in enumerate("雨の日に限り店先の傘をお貸し致します")]; c.edge(.6, .6, 10.8, 15.8, "r2", "r2", S6); c.save("pr_print0", .2)
    c = sheet(1, 12, 17, "w6"); c.ring(6, 5.6, 3.4, "r2", "r2"); [c.line(1.6, 9 + i * 1.1, 10.4, 9 + i * 1.1, "b2", None, S6 * 2) for i in range(4)]; c.text("潮見温泉", 6, 14.6, 2, "k1", None, "min"); c.save("pr_print1", .2)
    c = sheet(2, 12, 17); [c.rect(1 + i * 5.3, 1 + j * 3.1, 4.8, 2.7, "w6") and c.text(q, 3.4 + i * 5.3, 2.3 + j * 3.1, 1.1, "k1", None, "min") for (i, j), q in zip(((i, j) for i in range(2) for j in range(5)), ("霧屋", "忘潮堂", "照降屋", "鳥暦", "白球", "葛葉堂", "水無月", "蓮根", "烏鷺", "流星"))]; c.save("pr_print2", .2)      # 이웃 가게들의 명함
    c = sheet(3, 12, 17, "o5"); c.edge(.8, .8, 10.4, 15.4, "b1", "b1", S6 * 2); [c.line(6, 7, 6 + math.cos(a) * 3.6, 7 + math.sin(a) * 3.6, "b1", None, S6 * 1.4) for a in np.arange(0, math.tau, math.tau / 16)]; c.ring(6, 7, 1.6, "b1", "o5", None, .4); c.text("納涼灯籠市", 6, 13.4, 1.8, "b1", None, "min"); c.save("pr_print3", .2)
    c = sheet(4, 12, 17); [c.rect(2, 2 + i * 1.3, c.d.uniform(5, 8), S6 * 1.6, "k2") for i in range(9)]; c.ring(8.4, 14, 1.2, "r2", "r2"); c.save("pr_print4", .2); c = sheet(5, 12, 17, "s5"); [c.line(1, y, 11, y - 3, "g2", None, S6 * 2) for y in range(6, 18, 2)]; c.rect(2, 2, 8, 2.4, "s6"); c.text("海の便り", 6, 3.2, 1.7, "g1", None, "min"); c.save("pr_print5", .2)
    c = Canvas(18, 24, "s6", 3050, scale=6); [c.rect(16 - i * 1.6, 1.4, S6, 21, "r3") for i in range(10)]; [c.text(c.d.choice(WORDS), 15.2 - i * 1.6, 2.6 + j * 1.5, 1.2, "k1", None, "min") for i in range(8) for j in range(c.d.randint(7, 13))]; c.save("pr_draft", .2)      # 손으로 쓴 원고
    for n, (p, k) in enumerate((("b3", "s6"), ("r3", "o5"), ("g3", "s6"), ("o4", "w3"), ("w6", "r2"), ("s5", "b2"), ("t3", "s6"), ("p3", "o5"))):      # 봉투와 무늬 종이
        c = Canvas(9, 6, p, 3051 + n, scale=6)
        if n % 4 == 0: [c.rect(x, 0, S6 * 2, 6, k) for x in np.arange(.6, 9, 1.4)]
        if n % 4 == 1: [c.ring(x + (y % 2) * .9, y * 1.5 + .8, .45, k, k) for x in np.arange(.8, 9, 1.8) for y in range(4)]
        if n % 4 == 2: [c.line(x, 6, x + 6, 0, k, None, S6) or c.line(x, 0, x + 6, 6, k, None, S6) for x in range(-6, 9, 2)]
        if n % 4 == 3: c.line(0, .4, 4.5, 3.6, k, None, S6 * 1.5); c.line(9, .4, 4.5, 3.6, k, None, S6 * 1.5)
        c.save(f"pr_env{n}", .2)
    for n, k in enumerate("brgpto"):                                                      # 색잉크 병. 볕이 비치면 빛깔이 선다
        c = Canvas(5, 6, None, 3060 + n, scale=6); c.turned(2.5, 0, [(0, .9), (1, 1.), (1.2, .8), (1.7, 1.), (2.2, 2.2), (5.6, 2.3), (6, 2.)], k, 3.2); c.rect(1.5, 0, 2, 1.3, "k1"); c.rect(1, 3.2, 3, 1.6, "s6"); c.light(.4, 2.4, 4.2, 3.4, 46); c.light(1, 3.2, 3, 1.6, 0); c.save(f"pr_ink{n}", .2)
    c = Canvas(14, 14, "w6", 3067, scale=6); [c.text(q, 7, 3 + i * 3.6, 3.2, "k1", None, "min") for i, q in enumerate("手紙部")]; c.edge(0, 0, 14, 14, "w3", "w3", S6 * 2); c.save("pr_room", .2); c = Canvas(16, 22, "r2", 3068); c.edge(0, 0, 16, 22, "r4", "r0", T * 3); c.rect(3, 4, 10, 2, "k0"); c.text("〒", 8, 11, 6, "s6"); c.text("郵便", 8, 17.6, 4, "s6", None, "min"); c.save("pr_post")
    c = Canvas(12, 7, "o5", 3069, scale=6); c.light(0, 0, 12, 7, 90); [c.line(x, 0, x, 7, "w6", 60, S6) for x in np.arange(0, 12, 1.5)]; c.rect(0, 0, 12, .5, "w3"); c.rect(0, 6.5, 12, .5, "w3"); c.save("pr_shade", .2)      # 책상 등의 종이 갓


# ---- 사람
def paper(p, w=.05, h=.07, tilt=.05): return lambda f: f.stack(p + V(0, -h, 0), p + V(0, h, 0), [(0, w, .006), (1, w, .006)], "paper", push=.02)
def flat(f, p): f.stack(p, p + V(0, .013, 0), [(0, .075, .052), (1, .075, .052)], "paper", push=.02)
def pick(t):
    """왼손에 원고와 나무 상자를 들고, 오른손으로 서랍에서 활자를 한 자씩 뽑아 상자에 넣는다. 손이 눈보다 빠르다"""
    n = 11; k = (t * n) % 1; i = int(t * n); u = keys(k, (0, 0), (.38, 1), (.52, 1), (.92, 0)); a = ((i * 7) % 5 - 2) * .11; y = 1.02 + ((i * 3) % 4) * .13; rest = keys(t, (0, 0), (.90, 0), (.95, 1))
    u *= 1 - rest
    return dict(hip=(.05 * math.sin(i * 1.7) * u, .915, .0), lean=.08 + .05 * u, twist=-.10 + .3 * a * u, nod=.34 - .20 * u * (y > 1.2), look=-.25 * (1 - u) + a * 2 * u, hands=((-.12, 1.06, .26), tuple(V(-.02, 1.12, .28) * (1 - u) + V(.14 + a, y, .50) * u)), hold=[galley], blink=.5 < t < .53 or rest > .5, mouth=1 if i % 4 == 0 and k < .4 else 0, pole=(.7, -.7, -.3))
def galley(f, ends, face):
    a = ends[0][0]; f.limb(a + V(-.01, .02, .05), a + V(.13, .02, .06), .030, .030, "board", push=.02); f.limb(a + V(.0, .045, .05), a + V(.12, .045, .06), .020, .020, "lead", push=.03); paper(a + V(.03, .12, .08), .055, .075)(f)
def work(t):
    """인쇄기 앞. 오른손으로 흰 종이를 물리고, 왼손으로 찍힌 종이를 뺀다. 한 바퀴에 한 장이고 발판을 밟는 발이 까딱인다"""
    r = keys(t, (0, 1), (.10, 1), (.24, 0), (.80, 0), (.94, 1)); l = keys(t, (0, 0), (.66, 0), (.78, 1), (.86, 1), (.98, 0)); q = S_(t, 2)
    return dict(hip=(.015 * q, .905, .0), lean=.16 + .05 * r, nod=.36, look=.18 * r - .30 * l, twist=.12 * r - .12 * l, feet=((-.11, .075, .0), (.12, .10 + .03 * q, .16)), hands=(tuple(V(-.34, .98, .16) * (1 - l) + V(-.10, 1.06, .46) * l), tuple(V(.32, .98, .16) * (1 - r) + V(.08, 1.07, .46) * r)), hold=[lambda f, ends, face: feeds(f, ends, r, l, t)], blink=.40 < t < .46, pole=(.9, -.5, -.3))
def feeds(f, ends, r, l, t):
    if .30 < t or t < .10: flat(f, ends[1][0] + V(-.03, .0, .07))
    if t > .78 or t < .10: flat(f, ends[0][0] + V(.03, .0, .07))
def pen(f, ends, face): h = ends[1][0]; f.limb(h + V(-.02, -.05, .02), h + V(.05, .10, -.05), .006, .008, "pen", push=.04)
SEAT = dict(sit=1, hip=(0, .50, -.05), feet=((-.11, .075, .30), (.13, .075, .22)), pole=(.6, -.7, -.35))
def write(t, o=0., way=1):
    """편지를 쓴다. 몇 줄 쓰고 손을 멈춘 채 창밖을 보다가, 잉크를 찍어 다시 쓴다"""
    t = (t + o) % 1; g = keys(t, (0, 0), (.44, 0), (.52, 1), (.72, 1), (.80, 0)); d = keys(t, (0, 0), (.78, 0), (.84, 1), (.88, 1), (.94, 0)); w = (1 - g) * (1 - d); row = int(t * 12) % 3
    return dict(SEAT, lean=.26 - .16 * g, nod=.46 - .42 * g, look=.5 * way * g + .3 * d, hands=((-.16, .77, .34), tuple(V(.06 + .010 * S_(t, 30) * w - .03 * row, .80 + .008 * S_(t, 24) * w - .0, .34 + .03 * ((t * 12) % 1)) * (1 - max(g, d)) + V(.10, 1.0, .20) * g + V(.26, .86, .40) * d)), hold=[pen], blink=.60 < t < .63 or .20 < t < .22)
def seal(t):
    """접은 편지를 봉투에 넣어 풀칠하고, 도장을 꾹 눌러 찍고 들여다본다"""
    s = keys(t, (0, 0), (.44, 0), (.52, .4), (.58, 1), (.66, 1), (.74, 0)); q = keys(t, (0, 0), (.76, 0), (.84, 1), (.94, 1), (.99, 0)); r = S_(t, 8) * .06 * (.06 < t < .36)
    return dict(SEAT, lean=.22 + .06 * s - .10 * q, nod=.44 - .20 * q, look=-.1, hands=((-.09, .78 + .20 * q, .34 - .04 * q), (.08 + r - .06 * s, .82 + .12 * math.sin(math.pi * min(1, s * 1.0)) * (t < .58) - .02 * s + .16 * q, .34)), hold=[lambda f, ends, face: sealing(f, ends, t)], blink=.70 < t < .73)
def sealing(f, ends, t):
    a = ends[0][0]; flat(f, a + V(.07, .0, .05))
    if .42 < t < .76: h = ends[1][0]; f.limb(h + V(0, -.05, .02), h + V(0, .06, .02), .014, .012, "pen", push=.04)
def choose(t):
    """칸마다 꽂힌 봉투를 하나 뽑아 무늬를 보고, 볕 쪽으로 들어 비쳐 본 뒤 도로 꽂는다"""
    u = keys(t, (0, 0), (.10, 0), (.20, 1), (.26, 1), (.36, .45), (.50, .45), (.60, .8), (.74, .8), (.86, 1), (.90, 1), (.98, 0)); got = .22 < t < .88; z = keys(t, (0, 1), (.30, 1), (.38, .2), (.70, .2), (.84, 1))
    return dict(hip=(.012 * S_(t), .915, 0), lean=.05, nod=.24 - .34 * (.55 < t < .76), look=.20 * S_(t), hands=((-.10, .98, .20), (.12, .92 + .42 * u, .26 + .20 * z)), hold=[lambda f, ends, face: paper(ends[1][0] + V(-.02, .06, .03), .05, .034)(f) if got else None], blink=.44 < t < .47, pole=(.7, -.7, -.3))


PR = dict(paper="ece4d2", board="7a4e2c", lead="8a8e98", pen="3a4a6a")
CAST = {
    "picker": dict(colors=C("d29a76", "3a3434", "cfd0cc", "34363e", "2a2424", over="3a4a52", trim="b8b0a0", **PR), top="shirt", low="pants", over="apron", hair="side", sleeve="roll", glasses="3a3230", seed=301),
    "printer": dict(colors=C("c98c66", "26202a", "5a6468", "33353c", "2a2424", over="3a3230", hat="8a8270", trim="8a7a60", **PR), top="tee", low="pants", over="apron", hat="cap", hair="buzz", sleeve="roll", beard=1, fat=1.06, seed=302),
    "poet": dict(colors=C("dda884", "2a2226", "d8d2c4", "3c3a42", "2e2624", over="4a4a3e", **PR), top="shirt", low="pants", over="jacket", hair="mess", seed=303),
    "lady": dict(colors=C("e6b494", "3a2824", "5a6a86", "3a3844", "3a2c2a", scarf="c8a878", **PR), top="knit", low="pants", hair="bun", fem=True, scarf=1, tall=.94, seed=304),
    "pr_granny": dict(colors=C("dcaa88", "b4aeaa", "7a5a6a", "46444c", "3a2e2c", over="8a7a68", **PR), top="knit", low="pants", over="jacket", hair="bun", fem=True, old=1, tall=.90, glasses="6a5a4a", seed=305),
    "pr_chooser": dict(colors=C("e8b898", "4a3024", "d0b088", "3e4660", "4a342e", over="6a3a34", **PR), top="knit", low="pants", over="jacket", hair="long", fem=True, tall=.93, seed=306),
}
CLIPS = {"picker_pick": ("picker", pick, 88, 14, 16, 136), "printer_work": ("printer", work, 40, 10, 16, 140), "poet_write": ("poet", write, 72, 9, 16), "lady_seal": ("lady", seal, 72, 9, 16), "granny_write": ("pr_granny", partial(write, o=.45, way=-1), 72, 7, 16), "chooser_choose": ("pr_chooser", choose, 64, 8, 16)}


def draw(): shell(); letters(); prints()
