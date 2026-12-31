"""라멘집 満天丸 주방의 그림. 벽에 그려 두었던 솥과 국자와 선반을 진짜 물건으로 바꾸면서 새로 그린 것들이다.
앞면과 방, 손님은 ramen.py 와 people.py 에 그대로 있고, 여기에는 겉을 두를 결과 웍을 볶는 사람만 둔다. 모양은 Ramen.gd 가 세운다."""
import functools, json, math

import numpy as np
from brush import HUSH, Canvas
import people
from brush import ROOT
from people import C, S_, V, keys
from ramen import T, grime, plank

for n, how in (("wall", (.45, .98, .95)), ("end", (.45, .98, .95)), ("steel", (.35, 1., .9)), ("range", (.2, 1., .95)), ("board", (.3, 1., .95))): HUSH["mt_" + n] = how


def wall():
    """희던 타일에 스무 해 치 김과 기름이 앉았다. 아래는 스테인리스 판"""
    c = Canvas(160, 88, "s4", 2601); tw = 4.
    for j in range(22):
        for i in range(42):
            x = i * tw - (j % 2) * 2; c.rect(x, j * tw, tw - T, tw - T, "w6" if c.d.random() < .92 else "s5"); c.rect(x, j * tw, tw - T, T, "s6"); c.rect(x + tw - T * 2, j * tw, T, tw - T, "w5")
    c.fade(0, 0, 160, 34, -1, 1, .1); c.fade(0, 56, 160, 32, -1, 0, .8); c.drips(0, 10, 160, 14, 30); c.specks(0, 20, 160, 60, 40, -1)
    for _ in range(60): x, y = c.d.uniform(20, 90), c.d.uniform(30, 64); c.rect(x, y, T, c.d.uniform(1, 6), c.d.choice(["w4", "o2", "w4"]))      # 화구 뒤로 튄 기름
    c.rect(0, 62, 160, 26, "s3"); c.rect(0, 62, 160, .7, "s6"); [c.shift(c.d.uniform(0, 150), c.d.uniform(63, 87), c.d.uniform(3, 14), T, c.d.choice([1, -1])) for _ in range(90)]
    for x in range(0, 160, 32): c.rect(x, 62, T * 2, 26, "s1"); [c.rect(x + 1.4, y, .7, .7, "s5") for y in (65, 84)]
    grime(c, 160, 88, 1.1, .7); c.save("mt_wall"); e = Canvas(62, 88, "s4", 2602); e.lay(c.a[:, 285:471], c.g[:, 285:471], 0, 0); e.save("mt_end")


def carton():
    """회사원이 회사에서 들고 나온 상자. 앞판에 손잡이 구멍과 떼다 만 테이프"""
    for name, w, seed in (("mt_carton", 10.4, 2671), ("mt_carton_side", 7.4, 2672)):
        c = Canvas(w, 6.6, "w4", seed, 8); [c.shift(c.d.uniform(-2, w), c.d.uniform(0, 6.6), c.d.uniform(1, 5), T / 2, c.d.choice([1, -1])) for _ in range(26)]      # 골판지의 가로 결
        c.edge(0, 0, w, 6.6, "w6", "w2", T); c.rect(w / 2 - 1.2, 1.5, 2.4, .9, "k1"); c.rect(w / 2 - 1.2, 2.4, 2.4, .15, "w6")
        if name == "mt_carton": c.rect(w / 2 - .7, 3.6, 1.4, 3., "w6"); c.text("私物", 2.2, 4.9, 1.5, "k1", None, "min")
        c.fade(0, 4.6, w, 2., -1, 0, .7); c.save(name)
    c = Canvas(4.4, 5.6, "k2", 2673, 8); c.edge(0, 0, 4.4, 5.6, "w5", "k0", T); c.rect(.6, .6, 3.2, 4.4, "s3"); c.rect(1., 2.4, 1., 2.6, "b2"); c.rect(1.1, 1.5, .8, .9, "w6"); c.rect(2.3, 3.2, .9, 1.8, "r3"); c.rect(1.1, 1.3, .8, .4, "k1"); c.rect(2.4, 2.4, .7, .8, "w6"); c.rect(2.35, 2.2, .8, .4, "k1"); c.save("mt_photo")      # 책상에 두던 식구 사진


def metal():
    c = Canvas(40, 28, "s4", 2610); [c.shift(c.d.uniform(-4, 38), c.d.uniform(0, 28), c.d.uniform(4, 18), T, c.d.choice([1, -1])) for _ in range(120)]      # 솔질한 스테인리스
    c.edge(0, 0, 40, 28, "s6", "s2", T * 2); c.fade(0, 16, 40, 12, -1, 0, .7); c.drips(0, 1, 40, 14, 12); c.save("mt_steel", .5)
    c = Canvas(40, 26, "s4", 2611); [c.shift(c.d.uniform(-4, 38), c.d.uniform(0, 26), c.d.uniform(4, 18), T, c.d.choice([1, -1])) for _ in range(90)]      # 화구 앞판: 손잡이 셋, 불구멍
    c.rect(0, 0, 40, 6.4, "s3"); c.rect(0, 0, 40, T, "s6"); c.rect(0, 6.4, 40, T * 2, "k1")
    for x in (8, 20, 32): c.ring(x, 3.4, 1.9, "k1", "k2"); c.rect(x - T, 1.7, T * 2, 1.8, "s6"); c.rect(x + 2.8, 1.6, .7, .7, "r3")
    for x in (3, 21.6): c.rect(x, 9, 15.4, 12, "s3"); c.edge(x, 9, 15.4, 12, "s5", "k1", T * 2); c.rect(x + 4, 10.6, 7.4, 1, "s5"); c.rect(x + 4, 11.6, 7.4, T, "k1"); [c.rect(x + 2 + i * 2, 18, 1.2, .7, "k0") for i in range(6)]
    c.drips(0, 6, 40, 16, 13); c.fade(0, 14, 40, 12, -1, 0, .8); [c.rect(c.d.uniform(0, 39), c.d.uniform(6, 25), T, c.d.uniform(.6, 3), c.d.choice(["w2", "o1", "w3"])) for _ in range(50)]; c.save("mt_range", .5)
    c = Canvas(50, 16, "s4", 2612)                                                          # 육수 솥: 불에 그을린 밑동과 흘러넘친 국물
    for x in np.arange(0, 50, T): c.shift(x, 0, T, 16, round(1.2 * math.sin(x * .5) + .7 * math.sin(x * 1.3)))
    [c.rect(0, y, 50, T, "s6") or c.rect(0, y + T, 50, T, "s2") for y in (1, 12.4)]; c.fade(0, 9, 50, 7, -2, 0, .9)
    for _ in range(26): x = c.d.uniform(0, 49); l = c.d.uniform(2, 11); c.rect(x, 0, T * 2, l, c.d.choice(["w5", "o3", "w4"])); c.rect(x, l, T * 3, T * 2, "w3")
    c.save("mt_pot", .5)
    c = Canvas(16, 4, "s5", 2613); c.rect(0, 0, 16, T * 2, "s6"); c.rect(0, 3, 16, 1, "s2"); c.save("mt_rim", .4)
    c = Canvas(16, 16, "k1", 2614); c.specks(0, 0, 16, 16, 40, 1); c.save("mt_iron", .5)
    c = Canvas(20, 20, "k0", 2615); [c.ring(10, 10, r, "k2", None, None, T * 2) for r in (3, 5.4, 7.8)]; c.save("mt_soot", .4)
    c = Canvas(12, 8, "b2", 2616); [c.rect(x, 0, T * 2, 8, "b4") for x in np.arange(0, 12, 1.1)]; [c.rect(0, y, 12, T, "b4") for y in np.arange(0, 8, 1.4)]; c.save("mt_net", .3)      # 면 건지는 채
    c = Canvas(40, 2, "s6", 2617); c.light(0, 0, 40, 2, 255); c.rect(0, 0, 1.4, 2, "s4", 60); c.rect(38.6, 0, 1.4, 2, "s4", 60); c.save("mt_tube", 0)      # 형광등
    for n in range(3):                                                                      # 가스불. 파란 밑동에 주황 혀
        c = Canvas(16, 5, None, 2618 + n)
        for i in range(16): h = 1.6 + 2.6 * abs(math.sin(i * 1.7 + n * 2.1)) * (.6 + .4 * math.sin(i + n)); c.rect(i, 5 - h, .7, h, "o4", 230); c.rect(i, 5 - h * .6, .7, h * .6, "b4", 220); c.rect(i, 5 - h, T, T, "o5", 255)
        c.save(f"mt_fire{n}", 0)


def wares():
    c = Canvas(36, 5, "r2", 2630)                                                           # 라멘 그릇 겉: 붉은 바탕에 모난 소용돌이 띠
    c.rect(0, .5, 36, 2.6, "r3"); c.rect(0, .5, 36, T, "o4"); c.rect(0, 3, 36, T, "o4")
    for x in range(0, 36, 3): [c.rect(x + a, .9 + b, w, h, "o5") for a, b, w, h in ((.2, 0, 2.2, T), (2.1, 0, T, 1.7), (.2, 1.5, 2.2, T), (.2, .6, T, 1.1), (.2, .6, 1.3, T))]
    c.fade(0, 3, 36, 2, -1, .2, .9); c.save("mt_bowl", .4)
    c = Canvas(24, 5, "s6", 2631); c.rect(0, .7, 24, T * 2, "b2"); c.rect(0, 1.7, 24, T, "b3"); [c.rect(c.d.uniform(0, 23), c.d.uniform(2, 5), T, T, "s5") for _ in range(24)]; c.save("mt_white", .4)      # 흰 접시와 그릇
    def soup(n, base, oil, tops):
        c = Canvas(14, 14, None, 2632 + n, 6); t = 1 / 6; c.ring(6.9, 6.9, 6.5, "s6", base, 10, .5); d = c.d
        for _ in range(130): a, r = d.uniform(0, 6.3), 6 * d.random() ** .5; x, y = 7 + math.cos(a) * r, 7 + math.sin(a) * r; c.rect(x, y, t * d.randint(1, 3), t, oil, 14)
        for k in range(26):      # 면발
            a = d.uniform(0, 3.1); r = d.uniform(1.4, 4.8); b = d.uniform(0, 6.3); [c.rect(7 + math.cos(b + q * .06) * r, 7.6 + math.sin(b + q * .06) * r * .8, t * 2, t * 2, "o5" if k % 3 else "o4", 12) for q in range(int(a * 12))]
        tops(c, t); c.save(f"mt_soup{n}", .3)
    def slab_(c, x, y, r, t): c.ring(x, y, r, "w3", "v4", 10, .3); [c.rect(x + c.d.uniform(-r, r) * .6, y + c.d.uniform(-r, r) * .6, t * 5, t, "v5", 10) for _ in range(9)]; c.rect(x - r * .4, y - r * .8, r * .8, t * 3, "s6", 10)
    def crowd(c, x, y, k, n, r): [c.rect(x + c.d.gauss(0, r), y + c.d.gauss(0, r), .5, .34, c.d.choice(k), 10) for _ in range(n)]
    def egg(c, x, y): c.ring(x, y, 1.5, "s6", "s6", 14, .4); c.ring(x + .1, y + .1, .8, "o3", "o4", 26, .3)
    def shoyu(c, t): [c.rect(9.4 + i * .3, 1.2 + i * .5, 3, 4.6, ("k1", "g0")[i % 2], 4) for i in range(3)]; slab_(c, 5, 5, 2.3, t); slab_(c, 7.6, 7.4, 2.3, t); egg(c, 4, 9.4); crowd(c, 8.6, 10.6, ["g4", "g5", "s6"], 50, .8); c.ring(10.6, 8.6, 1.1, "s6", "s6", 14, .3); c.rect(10.2, 8.4, .9, .3, "p2", 14)
    def miso(c, t): crowd(c, 5.4, 5.6, ["s6", "o5", "w6"], 120, 1.2); [c.rect(8.6 + c.d.uniform(-1.6, 1.8), 5 + c.d.uniform(-1.4, 1.4), .6, .6, "o4", 26) for _ in range(34)]; slab_(c, 8.6, 9.4, 2.2, t); crowd(c, 4.8, 9.6, ["g4", "g3", "g5"], 60, .8)
    def salt(c, t): slab_(c, 5.4, 4.8, 2.1, t); egg(c, 9.4, 5.2); [c.rect(3.6 + i * .5, 8.4 + (i % 2) * .3, .34, 2.6, ("o2", "o3", "w4")[i % 3], 10) for i in range(6)]; crowd(c, 9, 9.4, ["g4", "g5", "t4"], 60, .9); [c.line(7 + i * .3, 6.4, 7.6 + i * .3, 8.6, "r3", 10, t) for i in range(3)]
    soup(0, "o1", "o3", shoyu); soup(1, "o2", "o4", miso); soup(2, "o3", "o5", salt)
    c = Canvas(20, 9, "k1", 2636, 8); c.fade(0, 0, 10, 9, 1, .8, 0, across=True); c.rect(2, 2.4, 16, 5, "w6"); c.rect(2, 2.4, 16, .7, "r3"); c.text("酢", 6, 5.2, 3, "r2", None, "min"); c.text("醤油", 13, 5.2, 2.6, "k1", None, "min"); c.save("mt_tare", .4)      # 병에 두른 종이
    c = Canvas(20, 12, "o2", 2637, 8); c.light(0, 0, 20, 12, 26); c.fade(0, 0, 8, 12, 1, .9, 0, across=True); c.rect(1, 4, 18, 6.4, "s6", 10); c.text("潮", 10, 7.2, 5, "b1", 10, "min", bold=1); c.rect(1, 4, 18, .6, "o4", 10); c.save("mt_brown", .4)      # 갈색 맥주병
    c = Canvas(12, 10, "o4", 2638); c.light(0, 0, 12, 10, 56); [c.rect(x, 0, T, 10, "o5", 90) for x in np.arange(0, 12, 1.5)]; [c.rect(c.d.uniform(0, 12), c.d.uniform(0, 10), T, T, "s6", 110) for _ in range(34)]; c.save("mt_ale", .2)
    c = Canvas(12, 4, "s6", 2639); c.light(0, 0, 12, 4, 30); [c.rect(c.d.uniform(0, 12), c.d.uniform(0, 4), T, T, "s5", 24) for _ in range(20)]; c.save("mt_foam", .3)
    c = Canvas(12, 10, "b3", 2640); c.light(0, 0, 12, 10, 24); [c.rect(x, 0, T, 10, "b5", 60) for x in np.arange(0, 12, 1.)]; c.rect(0, 0, 12, T, "b5", 70); c.fade(0, 5, 12, 5, -1, 0, .6); c.save("mt_water", .2)      # 물잔
    c = Canvas(12, 8, "o3", 2641, 8); c.rect(0, 0, 12, 1.6, "s6"); c.rect(0, 2.4, 12, 3.6, "s6"); c.text("胡椒", 6, 4.2, 2.6, "k1", None, "min"); c.save("mt_can", .3); c = Canvas(12, 8, "r3", 2642, 8); c.light(0, 0, 12, 8, 30); c.fade(0, 0, 5, 8, 1, .8, 0, across=True); c.rect(1, 3, 10, 3.4, "w6", 6); c.text("辣油", 6, 4.8, 2.4, "r2", None, "min"); c.save("mt_chili", .3)
    c = Canvas(12, 10, "w3", 2643); plank(c, 0, 0, 12, 10, "w", 3, 2.4); c.rect(0, 2, 12, .6, "o3"); c.rect(0, 7.4, 12, .6, "o3"); c.save("mt_cup")
    c = Canvas(20, 5, "w6", 2644, 8); plank(c, 0, 0, 20, 5, "w", 5, 5, False); c.edge(0, 0, 20, 5, "s6", "w3", T); c.rect(7.4, 1.6, 5.2, 1.6, "w1"); c.text("浜風製麺", 3.8, 2.5, 1.7, "r2", None, "min"); c.text("二十玉", 16.6, 2.5, 1.7, "k1", None, "min"); c.rect(0, 4.4, 20, .6, "w2"); c.save("mt_box")      # 면 상자
    c = Canvas(24, 14, "w5", 2645); plank(c, 0, 0, 24, 14, "w", 5, 14, False); [c.line(x := c.d.uniform(3, 20), y := c.d.uniform(2, 11), x + c.d.uniform(-1, 3), y + c.d.uniform(-2, 2), "w4", None, T) for _ in range(60)]; c.save("mt_board")
    c = Canvas(18, 7, "v3", 2646)                                                           # 실로 묶어 조린 돼지고기
    c.fade(0, 0, 18, 3, 1, .9, .1); [c.rect(c.d.uniform(0, 17), c.d.uniform(0, 6), c.d.uniform(.6, 2), T, c.d.choice(["w2", "o2", "v4", "o1"])) for _ in range(60)]; [c.rect(x, 0, T * 2, 7, "w6") or c.rect(x + T * 2, 0, T, 7, "w1") for x in np.arange(1.4, 18, 2.4)]; c.save("mt_pork", .4)
    c = Canvas(8, 8, "v4", 2647, 6); [c.ring(4 + .4 * k, 4, 3.6 - k * .9, ("w2", "v5", "s6", "v5")[k], None, None, .4) for k in range(4)]; c.save("mt_cut", .3)      # 썬 자리
    c = Canvas(10, 10, "g4", 2648); [c.rect(c.d.uniform(0, 9.4), c.d.uniform(0, 9.4), .7, .7, c.d.choice(["g5", "s6", "g3", "t4", "g5"])) for _ in range(150)]; c.save("mt_leek", .3)
    c = Canvas(10, 10, "o2", 2649); [c.rect(c.d.uniform(0, 8), c.d.uniform(0, 9.4), 2, .6, c.d.choice(["o3", "o1", "w4"])) for _ in range(60)]; c.save("mt_menma", .3)
    c = Canvas(8, 6, "o3", 2650); c.fade(0, 0, 8, 3, 1, 1, 0); c.save("mt_egg", .3)
    c = Canvas(9, 15, "w6", 2651, 8); c.text("商売繁盛", 4.5, 8.4, 3, "k1", None, "min", down=True, gap=-1.8); c.rect(1, .8, 7, 1.2, "r3"); c.edge(0, 0, 9, 15, None, "w4", T); c.save("mt_charm")      # 부적
    c = Canvas(13, 16, "s6", 2652, 8)                                                          # 손으로 쓴 하루 준비표
    c.text("仕込み", 6.5, 2.2, 2.6, "r2", None, "min"); [c.text(w, 5, 5.4 + i * 2.4, 1.9, "k1", None, "min") for i, w in enumerate(("豚骨十時間", "煮玉子四十", "ねぎ二束", "麺八箱"))]; [c.line(10.4, 5.6 + i * 2.4, 11, 6.2 + i * 2.4, "r3", None, T) or c.line(11, 6.2 + i * 2.4, 12, 4.8 + i * 2.4, "r3", None, T) for i in range(3)]; c.fade(8, 9, 5, 7, -1, 0, .6); c.save("mt_todo")
    c = Canvas(12, 14, "s5", 2653); [c.shift(x, 0, 1., 14, -1) for x in np.arange(0, 12, 2.6)]; [c.rect(0, y, 12, .5, "b3") for y in (2, 11)]; c.fade(0, 6, 12, 8, -1, 0, .5); c.save("mt_towel")


# ---- 웍을 볶는 사람
def pan(at, tilt, up, seed):
    """왼손에 쥔 웍과 튀어 오르는 밥알. up 은 밥이 떠오른 높이(0~1)"""
    def go(f, ends, face):
        h = V(*at); c = h + V(.10, .02, .24); n = V(0, 1, -tilt); n = n / np.linalg.norm(n)
        f.limb(h + V(0, 0, -.05), c - V(.08, .0, .15), .014, .012, "stick")
        f.stack(c - n * .055, c + n * .035, [(0, .05, .05), (.4, .12, .12), (1, .175, .175)], "pan", .3, 2); f.stack(c + n * .012, c + n * .030, [(0, .13, .13), (1, .14, .14)], "rice", .8, 4)
        for i in range(9 if up > .05 else 0):
            a = i * 2.4 + seed; r = .04 + .018 * (i % 5); p = c + V(math.cos(a) * r, .05 + up * (.10 + .022 * (i % 6)), math.sin(a) * r - .05 * up); f.limb(p, p + V(.008, .006, 0), .011, .010, ("rice", "leek", "rice", "egg")[i % 4], push=.05)
    return go


def scoop(f, ends, face):
    h, u = ends[1]; tip = h + V(-.09, -.17, .20); f.limb(h + V(.02, .06, -.05), tip, .009, .007, "steel"); f.stack(tip + V(0, -.02, .02), tip + V(0, .015, .02), [(0, .02, .02), (1, .05, .05)], "steel")


def wok(t):
    """세 번 까불어 넘기고, 국자로 두 번 훑어 뒤집은 뒤 다시 까분다"""
    if t < .6: k = (t / .6 * 3) % 1; push = keys(k, (0, 0), (.25, 1), (.5, -.6), (.75, 0)); up = max(0, math.sin((k - .3) / .55 * math.pi)) if .3 < k < .85 else 0; stir = 0.
    else: k = 0; push = up = 0.; stir = S_((t - .6) / .4, 2)
    s = keys(t, (0, 0), (.58, 0), (.66, 1), (.92, 1), (.99, 0)); left = (-.10, 1.00 + .05 * max(0, -push) + .015 * up, .34 + .07 * push)
    return dict(hip=(.0, .912, -.02 + .015 * push), lean=.14 - .03 * push + .05 * s, nod=.34 - .10 * up, look=.05 * stir, twist=.05 * push, feet=((-.14, .075, .06), (.13, .075, -.08)),
                hands=(left, (.20 - .06 * s + .07 * stir, 1.10 + .06 * s, .30 + .08 * s + .03 * stir)), hold=[pan(left, .5 * push, up, int(t * 40)), scoop], mouth=1 if up > .6 else 0)


CAST = {"mt_wokker": dict(colors=C("d2966e", "1e1a1c", "d8d2c4", "2c3040", "2a2630", over="7a2c26", hat="d8d2c4", trim="e8dcc4", pan="2a2626", rice="ecd9a0", leek="7f9a4a", egg="e6b13c"), top="tee", low="pants", over="apron", hat="towel", hair="buzz", sleeve="roll", fat=1.02, seed=2660)}
CLIPS = {"mt_wokker_toss": ("mt_wokker", wok, 40, 12, 16)}


# ---- 나를 알아채고 돌아보기. 하던 동작의 쉬는 장면에서 시작해 여섯 장에 돌아보고, 여덟 장은 말하고, 한 장은 가만히, 한 장은 눈을 깜박인다(Folk.gd)
def meet(base, rest, side, look, twist, t):
    i = int(t * 16 + .5); u = min(i, 5) / 5; u = u * u * (3 - 2 * u); say = 6 <= i < 14; k = (i - 6) / 8; p = dict(base(rest)); mix = lambda a, b: a + (b - a) * u
    nod = (.02 if p.get("sit") else .04) + (.07 * S_(k) + .03 * S_(k, 2) if say else 0)
    p.update(lean=mix(p.get("lean", 0), .06), nod=mix(p.get("nod", 0), nod), look=mix(p.get("look", 0), side * look), twist=mix(p.get("twist", 0), side * twist), tilt=side * .05 * u + (.05 * S_(k) if say else 0))
    if twist:      # 걸상째 돌아앉으니 두 손은 허벅지로 내린다
        a, b = p["hands"]; lift = .06 * max(0, S_(k)) if say else 0; near = (side * .19, .69 + lift, .17 + lift); far = (-side * .13, .70, .25)
        to = (near, far) if side < 0 else (far, near); p["hands"] = tuple(tuple(mix(q, r) for q, r in zip(h, g)) for h, g in ((a, to[0]), (b, to[1])))
        if i > 1 and base is not people.sit_phone: p["hold"] = []      # 그릇은 상에 내려놓는다. 상 위의 그릇은 Ramen.gd 가 보여 준다
    p["mouth"] = [0, 1, 2, 1, 0, 2, 1, 1][i - 6] if say else 0; p["blink"] = i in (2, 15)
    return p


for who, base, rest in (("suit", people.eat, 0.), ("girl", people.eat, 0.), ("grandpa", people.sit_phone, 0.), ("worker", people.drink, 0.)):
    for side in (-1, 1): CLIPS[f"mt_{who}_{'in' if side < 0 else 'out'}"] = (who, functools.partial(meet, base, rest, side, .95, .72), 16, 10, 16)
CLIPS["mt_student_meet"] = ("student", functools.partial(meet, people.sit_talk, .7, -1, .85, .35), 16, 10, 16)
CLIPS["mt_aunt_meet"] = ("aunt", functools.partial(meet, people.sit_talk, .7, 1, .85, .35), 16, 10, 16)
CLIPS["mt_mate_meet"] = ("mate", functools.partial(meet, people.note, 0., 1, .0, .0), 16, 10, 16)


def draw(): wall(); metal(); wares(); carton()
