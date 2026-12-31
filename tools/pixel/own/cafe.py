"""세모 창 카페(라멘집 옆)의 재료. 모양은 Cafe.gd 가 입체로 세우고 여기서는 살결만 그린다. 이름은 모두 cf_ 로 시작한다. 상호는 지어냈다."""
import numpy as np
from brush import STEP, HUSH
from own.outer import Canvas, grid, noise, ink, PAPER


def wood(name, w, h, base, seed, wide=8., grain=.6, worn=False):
    """가로로 결이 흐르는 나무. wide 마다 널이 갈리고 옹이와 갈라진 금이 있다."""
    c = Canvas(w, h, f"{base[0]}{base[1]}", seed); k, n0 = base[0], int(base[1]); d = c.d; y, x = grid(c)
    for i, q in enumerate(np.arange(0, h, wide)):
        s = c.box(0, q, w, wide); m = np.zeros(c.a.shape, bool); m[s] = True; bend = 1.4 * np.sin(x * .05 + i * 2.1) + 2.2 * np.exp(-((x - d.uniform(8, w - 8)) / 5.) ** 2)
        v = np.sin((y + bend) * (2.3 + .5 * (i % 3)) + i) * .5 + (noise(c, .05, .9, seed + i) - .5) * 2.2 + (i % 3 - 1) * .35
        ink(c, m & (v > .98), f"{k}{n0 + 1}"); ink(c, m & (v < -.95), f"{k}{n0 - 1}")
        if worn: ink(c, m & (v > .95) & (noise(c, .2, .5, seed + 9) > .5), "s3")
        for _ in range(int(w // 24)): a, b, l = d.uniform(0, w), q + d.uniform(.8, wide - .8), d.uniform(3, 11); c.rect(a, b, l, .17, f"{k}{max(0, n0 - 2)}")
        if d.random() < .7: a, b = d.uniform(4, w - 4), q + wide * d.uniform(.35, .65); c.ring(a, b, .8, f"{k}{max(0, n0 - 2)}", f"{k}{n0 - 1}")
        c.rect(0, q, w, .17, f"{k}{n0 + 1}"); c.rect(0, q + wide - .34, w, .34, f"{k}{max(0, n0 - 2)}")
    c.specks(0, 0, w, h, int(w * h // 40), -1, 3); c.save(name, grain)


def shell():
    wood("cf_beam", 128, 16, "w3", 9101, 16, .5); wood("cf_slat", 128, 16, "w2", 9102, 4, .6); wood("cf_frame", 128, 16, "w1", 9103, 8, .6); wood("cf_red", 128, 16, "w1", 9104, 4, .5)
    # 접힌 면마다 다른 살결: 황토(짚 부스러기), 흰 회칠, 잿빛 모르타르. 무늬는 눌러 면의 꺾임이 먼저 읽히게 한다
    HUSH["cf_white"] = (.6, 1., .8); HUSH["cf_grey"] = (.5, .95, .9); HUSH["cf_ochre"] = (.35, .92, .8)
    c = Canvas(128, 128, "w5", 9110); n, f = noise(c, .06, .05, 3), noise(c, .9, .8, 5); ink(c, f > .66, "o3"); ink(c, f < .26, "w4"); d = c.d
    for _ in range(420): a, b, l = d.uniform(0, 126), d.uniform(0, 127), d.uniform(.5, 1.8); c.line(a, b, a + l, b + d.uniform(-.7, .7), d.choice(["w3", "s5", "o5", "w3"]), None, .17)
    c.save("cf_ochre", .6)
    c = Canvas(128, 128, "s6", 9111); n = noise(c, .04, .03, 4); f = noise(c, .3, .1, 6); ink(c, n * .8 + f * .2 < .30, "s5"); ink(c, f > .86, "s5"); c.save("cf_white", .4)
    c = Canvas(128, 128, "s2", 9112); n = noise(c, .05, .04, 5); f = noise(c, .5, .3, 7); ink(c, f > .80, "s3"); c.specks(0, 0, 128, 128, 40); c.save("cf_grey", .5)
    # 현관의 검은 판돌
    c = Canvas(64, 32, "k3", 9119); f = noise(c, .3, .3, 5); ink(c, f > .62, "s1"); ink(c, f < .3, "k2"); [c.rect(0, y, 64, .34, "k1") for y in (0, 16)]; [c.rect(x + o, y, .34, 16, "k1") for y, o in ((0, 0), (16, 11)) for x in range(0, 64, 22)]; c.save("cf_slate", .5)
    # 벽에 건 작은 그림: 접은 종이 같은 세모 산과 해
    c = Canvas(11, 12, "w1", 9127); c.rect(1, 1, 9, 10, PAPER); y, x = grid(c); ink(c, (np.abs(x - 4.6) < (y - 4) * .62) & (y < 9.4) & (y > 4), "b2"); ink(c, (np.abs(x - 7) < (y - 6) * .6) & (y < 9.4) & (y > 6), "r2"); c.ring(7.6, 3.6, .9, "o4", "o4"); c.save("cf_art", .2)
    c = Canvas(28, 10, None, 9128); [c.text("三角窓", 14, 4.5 + e, 8.2, "k1", None, "min", bold=2) for e in (0, .34, .68, 1.)]; c.save("cf_brush", .2)
    c = Canvas(32, 8, "w4", 9113); c.rect(0, 0, 32, 1, "o4"); c.rect(0, 1, 32, .5, "o5"); c.rect(0, 5, 32, 3, "w2"); c.specks(0, 0, 32, 8, 20); c.save("cf_brass", .5)
    c = Canvas(16, 16, "k2", 9114); c.specks(0, 0, 16, 16, 30, 1); c.save("cf_iron", .5)
    # 세모 등 간판: 젖빛 유리에 커피잔
    w = 24; c = Canvas(w, 22, None, 9116); y, x = grid(c); m = np.abs(x - 12) < y * .53; ink(c, m, "o5"); c.g[m] = 120; e = m & ((np.abs(x - 12) > y * .53 - 1.1) | (y > 20.7)); ink(c, e, "w1"); c.g[e] = 0
    c.rect(8.2, 13, 6.6, 4.2, "w1"); c.rect(9, 17.2, 5, .8, "w1"); c.rect(14.8, 13.8, 1.8, .7, "w1"); c.rect(16, 13.8, .7, 2.4, "w1"); c.rect(14.8, 15.6, 1.8, .7, "w1"); c.rect(7, 18.5, 9.4, .7, "w1"); [c.rect(q, 9.2 + o, .6, 2.4, "w2") for q, o in ((10, .4), (12, 0), (14, .5))]; c.save("cf_mark", .3)
    # 차림표와 문에 건 패
    w, h = 18, 24; c = Canvas(w, h, "k2", 9117); c.edge(0, 0, w, h, "w3", "w1", 1.); c.text("本日の珈琲", 9, 4, 2.8, PAPER, None, "min", bold=1)
    for i, (a, b) in enumerate((("ブレンド", "四五〇"), ("深煎り", "五〇〇"), ("ミルク", "四八〇"), ("プリン", "三八〇"))): c.text(a, 6.4, 8.6 + i * 3.6, 1.9, "s5", None, "min"); c.text(b, 13.8, 8.6 + i * 3.6, 1.7, "o5", None, "min"); c.rect(2.4, 10.2 + i * 3.6, 13.2, .17, "k3")
    c.save("cf_menu", .3)


def room():
    c = Canvas(64, 64, "w4", 9121); c.specks(0, 0, 64, 64, 60); c.g[:] = 26; c.save("cf_warm", .4)
    # 널살 뒤로 비치는 불빛: 위층의 등 둘레만 밝다
    c = Canvas(120, 92, "o1", 9122); y, x = grid(c); v = np.exp(-(((x - 36) / 34) ** 2 + ((y - 56) / 40) ** 2)) + .8 * np.exp(-(((x - 88) / 32) ** 2 + ((y - 60) / 38) ** 2)) + (noise(c, .1, .1, 4) - .5) * .12
    for lo, k in ((.45, "o2"), (.95, "o3")): ink(c, v > lo, k)
    c.g[:] = np.clip(8 + v * 70, 0, 110).astype(np.uint8); c.save("cf_lit", .2)
    c = Canvas(32, 16, "r1", 9124); f = noise(c, .4, .3, 3); ink(c, f > .56, "r2"); ink(c, f > .74, "r3"); ink(c, f < .3, "r0"); [c.rect(x, 0, .34, 16, "r0") for x in range(0, 32, 4)]; c.save("cf_velvet", .4)
    c = Canvas(16, 8, "o5", 9126); c.g[:] = 235; c.save("cf_bulb", 0)


def draw(): shell(); room()
