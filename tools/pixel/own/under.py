"""육교 밑(QuietUnder.gd)의 그림과 사람. 해가 기울면 계단 밑에 서는 라멘 수레, 두 가게가 뒤로 내놓은 짐.
수레 이름과 글자는 지어냈다. 이름은 ub_ 로 시작한다. 한 눈금이 1/32 m."""
import numpy as np
from people import C, S_, V, keys
from brush import Canvas
from own.family import poly, S


def things():
    c = Canvas(64, 64, "s3", 2000, scale=S); d = c.d      # 보도 타일: 30 cm 네모, 몇 장은 갈아 끼웠다
    for j in range(7):
        for i in range(8): x, y = (i - .5 * (j % 2)) * 9.15, j * 9.15; k = d.choice(["s3"] * 9 + ["s4"]); c.rect(x + .3, y + .3, 8.6, 8.6, k); c.rect(x + .3, y + .3, 8.6, .4, "s4"); c.rect(x + .3, y + 8.5, 8.6, .4, "s2")
    for _ in range(18): c.rect(d.uniform(0, 60), d.randrange(7) * 9.15 - .2, d.uniform(1, 3), .5, d.choice(["g2", "g2", "s1"]))
    for _ in range(9): c.ring(d.uniform(3, 60), d.uniform(3, 60), d.uniform(.4, .8), "s2", "s2")
    c.save("ub_pave", .8)
    c = Canvas(54, 11, "r3", 2001, scale=S); [c.rect(x, 0, .5, 11, "r1") for x in (10.8, 21.6, 32.4, 43.2)]; c.fade(0, 0, 54, 11, -1, 0, .5); [c.text(t, 5.4 + i * 10.8, 5.7, 7, "s6") for i, t in enumerate("中華そば")]; c.ring(48.6, 5.5, 3.4, "s6", None, None, .6); c.text("夕", 48.6, 5.6, 4, "s6"); c.rect(0, 0, 54, .7, "r4"); c.save("ub_noren", .5)
    c = Canvas(22, 20, "r4", 2002, scale=S); c.g[:] = 150; [c.rect(0, y, 22, .4, "r2") for y in np.arange(1.6, 20, 2.3)]; c.fade(0, 0, 4, 20, -1, .8, 0, True); c.fade(18, 0, 4, 20, -1, 0, .8, True); c.text("らーめん", 11, 10, 3.5, "k1", down=True); c.save("ub_lamp", .3)
    c = Canvas(64, 24, "w2", 2003, scale=S); [c.rect(0, y, 64, .4, "w1") for y in (5.8, 11.8, 17.8)]; [c.shift(c.d.uniform(0, 50), c.d.uniform(0, 23), c.d.uniform(4, 14), .3, c.d.choice([-1, 1])) for _ in range(40)]; c.edge(0, 0, 64, 24, "w4", "w1", .8)      # 수레 앞판
    c.rect(13, 4, 38, 15.6, "w1"); c.rect(13.6, 4.6, 36.8, 14.4, "b1"); c.text("夕凪軒", 32, 12, 9.4, "o5"); c.save("ub_front", .5)
    for i, (t, p) in enumerate((("中華そば", "三百円"), ("おでん", "五十円"), ("燗酒", "二百円"), ("ゆで玉子", "四十円"))): c = Canvas(5, 15, "s6" if i % 2 else "o5", 2004 + i, scale=S); c.edge(0, 0, 5, 15, "s6", "s4", .25); c.text(t, 2.5, 5.6, 1.9, "k1", down=True); c.text(p, 2.5, 12.9, 1.35, "r3"); c.save(f"ub_menu{i}", .2)
    c = Canvas(10, 10, "o3", 2008, scale=S); c.ring(5, 5, 4.9, "s6", "o3"); [c.line(2 + i, 3 + (i * 7 % 3), 7 + i * .3, 6 + (i * 5 % 3), "o5", None, .35) for i in range(4)]; c.ring(3.6, 4, 1.3, "w4", "r5"); c.ring(6.6, 6.2, 1.1, "s6", "o5"); c.rect(5.6, 1.4, 2.4, 2, "k1"); [c.rect(x, y, .5, .4, "g4") for x, y in ((3, 7), (4.4, 6.6), (5.2, 3.6), (7.6, 4.4))]; c.save("ub_soup", .2)
    c = Canvas(20, 12, "w1", 2009, scale=S)      # 오뎅 냄비: 칸막이와 건더기
    for i in range(3):
        for j in range(2): x, y = 1 + i * 6.2, 1 + j * 5.2; c.rect(x, y, 5.6, 4.6, "o2")
    [c.ring(x, y, r, k, k) for x, y, r, k in ((3, 3, 1.2, "o5"), (5, 4, 1.1, "w5"), (9.6, 3, 1.5, "s6"), (16, 3.4, 1.2, "w3"))]; c.rect(14, 7, 3.8, 1.4, "w4"); c.rect(2, 7.4, 3, 2, "k3"); poly(c, [(8, 9.4), (10, 6.8), (12, 9.4)], "o5"); c.save("ub_oden", .2)
    c = Canvas(38, 11, "s6", 2010, scale=S); c.fade(0, 0, 38, 11, -1, 0, .5); c.rect(0, 2.6, 38, 1, "s4"); c.rect(0, 7.2, 38, 1, "s4"); c.rect(0, 3.6, 38, .5, "s5"); [c.rect(x, c.d.uniform(0, 9), c.d.uniform(.4, 1.4), c.d.uniform(.4, 1), c.d.choice(["r2", "w3", "w4"])) for x in (2, 9, 18.6, 19.4, 30)]; c.drips(0, 2.6, 38, 8, 7, -1); c.save("ub_beam", .5)
    c = Canvas(32, 32, "o4", 2011, scale=S); [poly(c, [(x, 32), (x + 8, 32), (x + 40, 0), (x + 32, 0)], "k1") for x in range(-48, 32, 16)]; c.specks(0, 0, 32, 32, 60, -1); c.save("ub_hazard", .6)
    c = Canvas(64, 20, "o4", 2012, scale=S); c.edge(0, 0, 64, 20, "k1", "k1", 1.2); c.text("けた下 4.7m", 32, 10.4, 9, "k1"); c.drips(0, 1.2, 64, 10, 9, -1); c.save("ub_limit", .5)
    c = Canvas(9, 9, "b2", 2013, scale=S); c.edge(0, 0, 9, 9, "s6", "s6", .6); c.text("三七", 4.5, 4.7, 3.6, "s6"); c.save("ub_num", .3)
    c = Canvas(16, 23, "b1", 2014, scale=S); c.edge(0, 0, 16, 23, "s6", "s5", .5); c.fade(0, 0, 16, 14, 1, 0, 1); [c.line(8, 7, 8 + 5 * np.cos(a), 7 + 5 * np.sin(a), k, None, .4) for a, k in zip(np.arange(0, 6.2, .45), ["o5", "r4", "s6"] * 5)]; c.text("みなと花火", 8, 15, 2.7, "s6"); c.text("七月二十四日", 8, 18.4, 1.9, "o5"); c.rect(1.4, 20.4, 13.2, .5, "s5"); c.save("ub_post", .3)
    c = Canvas(20, 26, "s5", 2015, scale=S); c.fade(0, 0, 20, 26, -1, .2, .8); c.text("小麦粉", 10, 9, 5, "r3"); c.rect(3, 13.6, 14, .7, "r3"); c.text("薄力", 10, 18, 3.2, "b2"); [c.shift(x, 1, .5, 24, -1) for x in (2, 6.6, 14, 18)]; c.save("ub_sack", .4)
    c = Canvas(20, 13, "o3", 2016, scale=S); c.rect(0, 0, 20, 1.2, "s5"); c.rect(0, 11.8, 20, 1.2, "s3"); c.ring(10, 6.5, 4, "s6", "r3"); c.text("あん", 10, 6.7, 3.2, "s6"); c.save("ub_can", .4)
    c = Canvas(28, 62, "s3", 2017, scale=S); c.edge(0, 0, 28, 62, "s4", "s1", .8); c.rect(4, 5, 20, 20, "w2"); c.rect(5, 6, 18, 18, "s5"); c.fade(5, 6, 18, 18, -1, .8, 0); [c.rect(5, y, 18, .3, "s3") for y in np.arange(8, 24, 2.4)]; c.rect(19.6, 33, 2.6, 2.6, "s6"); c.rect(0, 55, 28, 7, "s2"); c.drips(0, 48, 28, 8, 7, -1); c.save("ub_door", .5)
    c = Canvas(22, 52, "k2", 2018, scale=S); d = c.d      # 뒤판을 뗀 오락기: 브라운관과 전선
    c.edge(0, 0, 22, 52, "w3", "k1", 1.2); c.rect(2, 5, 18, 17, "k1"); c.ring(11, 13, 6.2, "s3", "s2"); c.ring(11, 13, 2.2, "s5", "k2"); c.rect(3, 26, 9, 11, "g2"); [c.rect(3.6 + (i % 4) * 2, 27 + (i // 4) * 2.6, 1.3, 1.1, d.choice(["o4", "k1", "s5", "r3"])) for i in range(16)]; c.slab(14, 28, 5, 6, "s3", "s5", "s1")
    for i, k in enumerate(("r3", "o4", "b4", "g4", "s6")): x = 8 + i * .8; c.line(x, 15, x + 5 - i, 24, k, None, .4); c.line(x + 5 - i, 24, 5 + i * 2.4, 27, k, None, .4); c.line(12 + i * .5, 36, 15 + i, 47, k, None, .4)
    c.save("ub_guts", .3)
    c = Canvas(12, 9, "s6", 2019, scale=S); c.edge(0, 0, 12, 9, "s6", "s4", .3); c.text("修理中", 6, 3.4, 3.1, "r3"); c.text("さわるな", 6, 6.8, 1.9, "k2"); c.save("ub_fix", .2)
    c = Canvas(48, 32, "b3", 2020, scale=S); [c.rect(x, 0, .8, 32, "b2") for x in range(3, 48, 7)]; [c.rect(x + 1.4, 0, .6, 32, "b4") for x in range(3, 48, 7)]; [c.ring(x, 30, .7, "s6", "k2") for x in range(4, 48, 9)]; c.save("ub_sheet", .5)


# --- 사람
KIT = dict(stick="c89a58", wire="c8ccc6", pot="a8aca8", noodle="e8cf84", bowl="d8dcd4", glass="c4d8d8", tie="7a2c34", soup="b8763a")
def boil_(t):
    """체를 솥에 담가 저어 가며 면을 삶고, 들어 올려 물을 두 번 턴다. 이따금 손님 쪽을 보고 웃는다"""
    a = keys(t, (0, 0), (.44, 0), (.52, 1), (.72, 1), (.80, 0)); k = abs(S_(t, 9)) * keys(t, (0, 0), (.53, 0), (.55, 1), (.68, 1), (.71, 0)); r = (1 - a); g = keys(t, (0, 0), (.06, 0), (.12, 1), (.34, 1), (.42, 0)); q = t * 2 * np.pi * 5
    R = V(.17 + .03 * np.cos(q) * r, .96 + .20 * a - .12 * k, .34 + .03 * np.sin(q) * r - .05 * a)
    def net(f, ends, face):
        h = ends[1][0]; e = h + V(-.10, -.10, .13); f.limb(h + V(.03, .03, -.05), e, .010, .008, "stick"); f.stack(e - V(0, .13, 0), e, [(0, .025, .025), (.4, .055, .055), (1, .062, .062)], "wire", push=.02)
        if a > .3: f.stack(e - V(0, .03, 0), e + V(0, .025, 0), [(0, .05, .05), (1, .03, .03)], "noodle", push=.03)
    return dict(hip=(0, .905, 0), lean=.10 - .04 * a, nod=.22 * (1 - g) + .10 * k, look=-.35 * g, feet=((-.11, .075, .02), (.11, .075, -.02)), hands=((-.19, .93, .26), tuple(R)), hold=[net], blink=.2 < t < .22 or .6 < t < .62 or .9 < t < .92, mouth=2 if .14 < t < .22 else (1 if .22 < t < .30 else 0))
def slurp_(t):
    """수레 앞 의자에 앉아 넥타이를 어깨 뒤로 넘기고 면을 건져 올려 후루룩 먹는다. 한 번은 그릇을 들고 국물을 마신다"""
    u = keys(t, (0, 0), (.08, 1), (.20, 1), (.26, 0), (.34, 1), (.48, 1), (.54, 0), (1, 0)); d = keys(t, (0, 0), (.60, 0), (.68, 1), (.84, 1), (.92, 0)); j = S_(t, 14) * .006 * u
    def set_(f, ends, face):
        b = V(-.02, .80 + .30 * d, .40 - .12 * d); f.stack(b, b + V(0, .07, -.03 * d), [(0, .05, .05), (1, .105, .105)], "bowl", push=.01); f.stack(b + V(0, .066, -.028 * d), b + V(0, .071, -.03 * d), [(0, .09, .09), (1, .09, .09)], "soup", push=.02)
        if d < .4:
            h = ends[1][0]; e = h + V(-.10, -.02 - .05 * (1 - u), .07)
            for o in (-.008, .008): f.limb(h + V(.05, .05 + o, -.03), e + V(0, o, 0), .005, .004, "stick")
            if u > .3:
                for o in (-.02, 0, .02): f.limb(e + V(o, .05 * u, -.03 * u), b + V(o, .06, 0), .006, .006, "noodle")
    return dict(sit=1, hip=(0, .52, -.06), lean=.34 - .14 * d, nod=.22 + .10 * u - .30 * d, look=0, feet=((-.14, .14, .18), (.15, .14, .12)), hands=((-.14 + .02 * d, .83 + .31 * d, .34 - .10 * d), (.15 - .03 * d, .93 + .10 * u + .16 * d + j, .27 + .03 * d)), hold=[set_], blink=.10 < t < .22 or .70 < t < .82, mouth=1 if u > .7 or d > .8 else 0)
def sake_(t):
    """잔술을 홀짝이고 내려놓은 뒤 옆 사람과 주인에게 손짓하며 이야기한다"""
    d = keys(t, (0, 0), (.08, 1), (.18, 1), (.28, 0), (1, 0)); g = keys(t, (0, 0), (.34, 0), (.40, 1), (.78, 1), (.88, 0)); q = S_(t, 6) * g
    def cup(f, ends, face): h = ends[1][0]; f.stack(h + V(-.02, -.05, .03), h + V(-.02, .045, .03), [(0, .028, .028), (1, .034, .034)], "glass", push=.02)
    return dict(sit=1, hip=(0, .52, -.06), lean=.24 - .16 * d + .02 * q, nod=.12 - .22 * d + .05 * q, look=.10 + .55 * g, feet=((-.15, .14, .16), (.14, .14, .20)), hands=((-.17 - .06 * g, .86 + .20 * g + .05 * q, .30 + .02 * g), (.16 - .05 * d, .88 + .23 * d, .33 - .10 * d)), hold=[cup], blink=.10 < t < .18 or .5 < t < .52 or .8 < t < .82, mouth=(2 if int(t * 48) % 4 < 2 else 1) if .42 < t < .74 else 0)
CAST = {
    "ub_cook": dict(colors=C("c8906a", "5a5450", "e4e0d4", "3c4456", "2e2a28", over="3a4a62", trim="2c3a50", hat="e4ded0", **KIT), top="tee", low="pants", over="apron", hat="cap", hair="short", old=1, tall=.97, fat=1.10, sleeve="short", seed=2030),
    "ub_man": dict(colors=C("d8a480", "262024", "dfe3e4", "3a4050", "2a2422", **KIT), top="shirt", low="pants", hair="short", tall=1.0, fat=1.0, sleeve="roll", seed=2031),
    "ub_uncle": dict(colors=C("bf8660", "b8b4ac", "b8a478", "56604e", "4a3a2e", over="6a745e", trim="4e5846", hat="8a7a58", **KIT), top="tee", low="pants", over="jacket", hat="cap", hair="short", old=1, tall=.95, fat=1.08, hunch=.04, sleeve="roll", seed=2032)}
CLIPS = {"ub_cook_boil": ("ub_cook", boil_, 48, 8, 16), "ub_man_slurp": ("ub_man", slurp_, 48, 7, 16), "ub_uncle_sake": ("ub_uncle", sake_, 48, 6, 16)}


def draw(): things()
