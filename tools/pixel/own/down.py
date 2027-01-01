"""시장에서 육교로 오르는 계단 어귀(QuietDown.gd)의 그림과 사람. 물결 지붕과 벽보 담은 거리 사진에서, 글은 모두 지어냈다.
반장 할아버지가 고양이를 찾는 벽보를 붙이는데, 그 고양이는 네 걸음 옆 스쿠터 위에 앉아 있다. 이름은 dn_ 로 시작한다."""
import numpy as np
from PIL import Image
import people
from people import C, S_, V, keys
from brush import Canvas
from own.family import S


def things():
    c = Canvas(44, 64, "s5", 2100, scale=S); d = c.d      # 빛이 비치는 물결 지붕. 몇 장은 갈아서 밝다
    c.rect(0, 0, 44, 64, "s5", 40)
    for p, (k, g) in enumerate((("s4", 26), ("s6", 60), ("s5", 38))):
        c.rect(p * 14.67, 0, 14.67, 64, k, g)
        for i in range(7): x = p * 14.67 + i * 2.1; c.rect(x, 0, .6, 64, "s3", 12); c.rect(x + .9, 0, .5, 64, "s6", g + 20)
    for _ in range(26): x = d.uniform(0, 42); c.rect(x, d.uniform(0, 60), d.uniform(.5, 2.6), d.uniform(.6, 5), d.choice(["g2", "s2", "g3"]), 8)
    c.save("dn_wave", .4)
    c = Canvas(40, 40, "s4", 2101, scale=S); d = c.d      # 계단 앞의 작은 타일
    for j in range(10):
        for i in range(10): k = d.choice(["s4", "s4", "s5", "s4", "b4", "b3"]) if (i // 2 + j // 2) % 2 else d.choice(["s5", "s5", "s4"]); c.rect(i * 4 + .25, j * 4 + .25, 3.5, 3.5, k)
    c.save("dn_mosaic", .6)
    c = Canvas(48, 16, "k1", 2102, scale=S)      # 물 빠지는 쇠 격자
    for i in range(24): c.rect(i * 2, 0, .9, 16, "s2"); c.rect(i * 2, 0, .3, 16, "s3")
    for y in (0, 5, 10.3, 15): c.rect(0, y, 48, .9, "s3")
    c.save("dn_grate", .5)
    c = Canvas(64, 80, "s5", 2103, scale=S); d = c.d      # 벽보 담의 회벽. 떼어 낸 종이 자국과 금
    c.fade(0, 50, 64, 30, -1, 0, .9); c.drips(0, 0, 64, 40, 14, -1)
    for _ in range(9): x, y = d.uniform(3, 50), d.uniform(10, 48); w, h = d.uniform(5, 10), d.uniform(6, 12); c.edge(x, y, w, h, "s6", "s4", .3)
    c.line(44, 0, 47, 14, "s3", None, .4); c.line(47, 14, 43, 30, "s3", None, .4); c.rect(0, 72, 64, 8, "s3"); c.save("dn_wall", .7)
    def sheet(name, w, h, fill, seed, lines, band=None):
        c = Canvas(w, h, fill, seed, scale=S); c.edge(0, 0, w, h, "s6", "s4", .25)
        if band: c.rect(0, 0, w, band[1], band[0])
        for t, x, y, s, k in lines: c.text(t, x, y, s, k)
        c.save(name, .25); return c
    sheet("dn_lost", 15, 21, "s6", 2104, [("さがしています", 7.5, 2.2, 1.75, "r3"), ("茶トラ オス", 7.5, 14.4, 2.0, "k1"), ("名前 だいず", 7.5, 17.0, 1.8, "k1"), ("町内会まで", 7.5, 19.3, 1.5, "b2")])
    p = people.ART / "dn_lost.png"; im = Image.open(p).convert("RGBA"); cat = Image.open(people.ART / "cat2.png").convert("RGBA"); k = 9.6 * S / cat.height; cat = cat.resize((int(cat.width * k), int(cat.height * k)), 0); im.alpha_composite(cat, (int(7.5 * S - cat.width / 2), int(3.7 * S))); im.save(p)
    sheet("dn_clean", 17, 12, "g5", 2105, [("清掃の日", 8.5, 3.6, 3.0, "k1"), ("第一日曜 朝七時", 8.5, 7.4, 1.8, "k1"), ("階段下に集合", 8.5, 9.9, 1.8, "k1")])
    sheet("dn_abacus", 11, 16, "o5", 2106, [("そろばん", 5.5, 3.2, 2.3, "k1"), ("生徒", 5.5, 7.4, 3.0, "r3"), ("募集", 5.5, 10.8, 3.0, "r3"), ("二階教室", 5.5, 14.0, 1.7, "k1")])
    sheet("dn_film", 14, 20, "b2", 2107, [("港の", 7, 7.6, 3.2, "s6"), ("灯台守", 7, 11.6, 3.6, "s6"), ("名画座", 7, 17.2, 2.2, "o5")], ("o4", 3.2))
    sheet("dn_duty", 13, 9, "s6", 2108, [("今月の当番", 6.5, 2.2, 1.8, "k1"), ("三班", 6.5, 5.8, 2.8, "b2")])
    sheet("dn_push", 30, 9, "s6", 2109, [("自転車は押して", 15, 2.9, 2.9, "b2"), ("お渡りください", 15, 6.3, 2.5, "b2")])
    sheet("dn_steps", 34, 9, "b2", 2110, [("この上 歩道橋 山手へ", 17, 4.6, 2.9, "s6")])
    c = Canvas(8, 18, "r3", 2111, scale=S); c.edge(0, 0, 8, 18, "r4", "r2", .5); c.rect(1.4, 1.6, 5.2, 10, "k1"); c.slab(2.8, 3.4, 2.4, 8, "r4", "s6", "r2"); c.text("消火器", 4, 14.6, 2.0, "s6"); c.save("dn_fire", .3)
    c = Canvas(20, 20, "b3", 2112, scale=S); c.edge(0, 0, 20, 20, "s6", "s6", .8)      # 건널목 표지: 걷는 사람과 줄무늬
    c.ring(10, 4.8, 1.5, "s6", "s6"); c.line(10, 6.4, 9.4, 11, "s6", None, 1.9); c.line(9.6, 10.6, 6.6, 15.4, "s6", None, 1.3); c.line(9.6, 10.6, 12.6, 15.2, "s6", None, 1.3); c.line(9.8, 7.4, 13, 9.8, "s6", None, 1.0); c.line(9.8, 7.4, 6.8, 10, "s6", None, 1.0)
    for x in (2.6, 6.4, 10.2, 14): c.rect(x, 16.2, 2.6, 1.9, "s6")
    c.save("dn_cross", .3)
    c = Canvas(14, 20, "g1", 2113, scale=S); c.edge(0, 0, 14, 20, "w3", "w2", .9); c.text("やきたて", 7, 4.2, 2.3, "s6"); c.text("あん", 7, 8.6, 2.6, "o5"); c.text("クリーム", 7, 12.2, 2.2, "r5"); c.text("一尾百五十円", 7, 16.2, 1.7, "s6"); c.save("dn_chalk", .5)
    c = Canvas(12, 3, "s6", 2114, scale=S); c.rect(0, 0, 12, 3, "s6", 235); c.save("dn_tube", 0)
    c = Canvas(20, 20, "g4", 2115, scale=S); c.fade(0, 0, 20, 20, -1, 0, .5); c.rect(0, 9, 20, .5, "g5"); c.save("dn_scoot", .5)
    c = Canvas(10, 5, "s6", 2116, scale=S); c.edge(0, 0, 10, 5, "s6", "s4", .3); c.text("さ 20-51", 5, 2.6, 2.0, "b2"); c.save("dn_plate", .1)


KIT = dict(tape="e8dcb0", bagc="5a6a78", strap="4a4038", hair2="c8c4bc")
def paste_(t):
    """벽보의 위 귀퉁이를 왼손으로 누르고 오른손으로 테이프를 꾹꾹 문지른다. 한 걸음 물러나듯 고개를 젖혀 비뚤지 않은지 본다"""
    a = keys(t, (0, 0), (.06, 1), (.56, 1), (.66, 0), (1, 0)); s = np.sin(t * 2 * np.pi * 7) * a; b = keys(t, (0, 0), (.66, 0), (.73, 1), (.92, 1), (1, 0)); k = keys(t, (0, 0), (.28, 0), (.34, 1), (.60, 1), (.68, 0))
    def bag(f, ends, face): f.limb(V(-.17, 1.34, .02), V(.17, .96, .10), .012, .012, "strap"); f.stack(V(.20, .74, .06), V(.19, .98, .06), [(0, .12, .06), (1, .13, .065)], "bagc", push=.03)
    def roll(f, ends, face): h = ends[1][0]; f.stack(h + V(.01, -.02, .02), h + V(.01, .02, .02), [(0, .034, .034), (1, .034, .034)], "tape", push=.02)
    return dict(hip=(0, .895, -.02 - .03 * b), lean=.05 - .09 * b, nod=-.02 + .04 * s - .16 * b, look=.05 - .14 * k, tilt=.10 * b, feet=((-.11, .075, .03), (.11, .075, -.04)),
                hands=((-.17 + .03 * b, 1.40 - .42 * b, .36 - .22 * b), (.13 - .20 * k - .01 * b, 1.39 + .02 * s - .45 * b, .36 - .20 * b)), hold=[bag, roll], blink=.18 < t < .20 or .48 < t < .50 or .80 < t < .82, mouth=1 if .76 < t < .88 else 0)
def stroke_(t):
    """스쿠터 안장에 앉은 고양이의 등을 쓸어 준다. 머리부터 등까지 천천히 두 번, 그러고는 턱 밑을 긁는다"""
    p = (t * 3) % 1; on = keys(t, (0, 1), (.62, 1), (.68, 0), (.94, 0), (1, 1)); lift = np.sin(np.pi * np.clip((p - .7) / .3, 0, 1)); go = np.clip(p / .7, 0, 1) if p < .7 else 1 - (p - .7) / .3; q = S_(t, 10) * (1 - on)
    def pack(f, ends, face):
        f.stack(V(0, 1.00, -.20), V(0, 1.30, -.17), [(0, .13, .075), (.5, .15, .09), (1, .12, .06)], "bagc", push=.04)
        for x in (-.10, .10): f.limb(V(x, 1.32, -.10), V(x * 1.1, 1.10, .10), .014, .014, "strap")
    return dict(hip=(0, .86, -.06), lean=.16, nod=.22, look=.10 * S_(t), tilt=.10, feet=((-.08, .075, .05), (.08, .075, -.04)),
                hands=((-.12, .80, .16), (.06 + .13 * (go - .4) * on, (1.17 - .10 * go + .09 * lift) * on + (.99 + .012 * q) * (1 - on), .44)), hold=[pack], blink=.30 < t < .33 or .74 < t < .82, mouth=2 if .68 < t < .90 else 1)
CAST = {
    "dn_warden": dict(colors=C("c89470", "c8c4bc", "d8d4c0", "5a5a4e", "3a302a", over="7a7458", trim="5e5a44", hat="6a705a", **KIT), top="shirt", low="pants", over="vest", hat="cap", hair="short", old=1, tall=.97, fat=1.03, hunch=.03, sleeve="roll", seed=2120),
    "dn_girl": dict(colors=C("e6b496", "3a2824", "ecece6", "2e3a58", "40302a", **{**KIT, "bagc": "4a3a34"}), top="shirt", low="skirt", hair="bob", fem=True, tall=.90, fat=.95, sleeve="short", seed=2121)}
CLIPS = {"dn_warden_paste": ("dn_warden", paste_, 48, 6, 16), "dn_girl_stroke": ("dn_girl", stroke_, 48, 7, 16)}


def draw(): things()
