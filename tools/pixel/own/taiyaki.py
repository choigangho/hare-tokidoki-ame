"""붕어빵집 たいやき みなと 의 그림. 길가에 굽는 칸, 그 옆 작은 마당, 마당 끝 미닫이 너머에 먹고 가는 방.
꾸밈은 한 마리씩 굽는 옛 붕어빵집의 정석(무쇠 틀, 팥 솥, 식힘망, 등받이 없는 의자, 난로와 주전자)이고 색은 흰 타일과 빛바랜 옥색이다."""
import math

from brush import CLEAR, Canvas, HUSH
from parts import mortar, tin
from people import C, S_, V, keys
from ramen import T, plank
from uta import rub

for names, how in (("house flank fence", (.42, .98, .95)), ("tile", (.35, .92, .75)), ("roof eave", (.42, .80, .62)), ("jade", (.45, 1.04, .86)), ("floor yard", (.45, .82, .60)), ("ceil", (.5, .78, .65)), ("pale", (.36, 1., .95)), ("dark", (.36, .85, .7)), ("price fishsign", (.1, 1.35, 1.)), ("cupboard ice", (.12, .92, .75))):
    for n in names.split(): HUSH["ty_" + n] = how


def tiles(c, x, y, w, h):
    """이 빠지고 누렇게 밴 흰 타일"""
    c.rect(x, y, w, h, "s3")
    for j in range(math.ceil(h / 3.2)):
        for i in range(math.ceil(w / 3.2)):
            a, b = x + i * 3.2, y + j * 3.2; ww, hh = min(2.9, x + w - a), min(2.9, y + h - b)
            c.rect(a, b, ww, hh, c.d.choice(["s6", "s6", "s5", "w6"]) if j != 1 else "b3"); c.rect(a, b, ww, T, "s6"); c.rect(a, b + hh - T, ww, T, "s4")
            if c.d.random() < .03: c.rect(a + .6, b + 1, 1.4, 1.2, "s4")
    c.fade(x, y + h - 8, w, 8, -1, 0, .8); c.drips(x, y, w, int(w / 5), 12)


def fishy(c, x, y, k=1., tone="o", lo=3, up=True):
    """붕어빵 한 마리. k 는 크기, 머리가 왼쪽"""
    for j in range(round(11 * k * 3)):
        v = j / (11 * k * 3) * 2 - 1
        for i in range(round(18 * k * 3)):
            u = i / (18 * k * 3); body = u < .74 and (abs(v) < .86 * math.sin(min(1, u / .74 * .93 + .07) * math.pi) ** .62); tail = u >= .68 and abs(v) < .16 + (u - .68) * 2.3 and not (u > .93 and abs(v) < (u - .93) * 5)
            if body or tail:
                g = lo + (v < -.45) - (v > .5) + (0 if (i * 2 + j * 3) % 7 else -1) * (.26 < u < .7); c.rect(x + i * T, y + j * T, T, T, f"{tone}{g}")
    c.rect(x + 3 * k, y + 3.6 * k, T * 2, T * 2, f"{tone}{lo-2}"); c.rect(x + 5 * k, y + 2.4 * k, T, 5.6 * k, f"{tone}{lo-2}"); c.line(x + .8 * k, y + 6 * k, x + 2.4 * k, y + 6.4 * k, f"{tone}{lo-2}", None, T)
    for q in range(3): c.line(x + 14 * k, y + (4 + q * 1.5) * k, x + 17 * k, y + (2.6 + q * 2.6) * k, f"{tone}{lo-2}", None, T)
    c.line(x + 6.6 * k, y + 5.6 * k, x + 9 * k, y + 7.4 * k, f"{tone}{lo-2}", None, T); c.line(x + 7 * k, y + .8 * k, x + 10.6 * k, y + .9 * k, f"{tone}{lo+1}", None, T)


def outside():
    c = Canvas(144, 170, None, 701)      # 안채 앞면: 아래는 바랜 삼나무 널, 위는 회벽과 닫힌 살창
    c.rect(0, 0, 144, 170, "s5"); mortar(c, 0, 0, 144, 70, "s", 4); c.fade(0, 0, 144, 16, -1, 1, 0); plank(c, 0, 72, 144, 98, "s", 2, 8); c.shift(0, 72, 144, 98, 0)
    for y in (0, 69, 100): c.rect(0, y, 144, 4, "w3"); c.rect(0, y, 144, T, "w5"); c.rect(0, y + 4, 144, T * 2, "k1"); c.fade(0, y + 4.6, 144, 6, -1, 1, 0)
    for x in (0, 70, 140): c.rect(x, 0, 4, 170, "w3"); c.rect(x, 0, T, 170, "w5"); c.rect(x + 3.4, 0, T * 2, 170, "w1")
    c.rect(84, 24, 44, 28, "w2"); c.edge(84, 24, 44, 28, "w5", "w1", T * 2); c.rect(86, 26, 40, 24, "k2"); c.fade(86, 26, 40, 24, 1, .5, 0); [c.rect(86 + i * 2.6, 26, 1.1, 24, "w3") for i in range(16)]; c.rect(82, 52, 48, 1.6, "w4")
    c.rect(81.6, 107.6, 57.6, 62.4, None); c.rect(80, 104, 61, 3.6, "w4"); c.rect(80, 104, 61, T, "w6"); c.rect(79.6, 104, 2, 66, "w4"); c.rect(139.2, 104, 1.6, 66, "w4")
    c.rect(20.8, 109, 25.6, 61, None); c.drips(0, 5, 144, 30, 20); c.save("ty_house")
    c = Canvas(136, 170, "w3", 702); plank(c, 0, 0, 136, 170, "w", 2, 8); [c.rect(0, y, 136, 1.6, "w3") for y in (40, 84, 128)]; c.fade(0, 150, 136, 20, -1, 0, .9); c.save("ty_flank")
    c = Canvas(112, 52, "s3", 703); plank(c, 0, 4, 112, 48, "s", 3, 7); c.rect(0, 0, 112, 4, "s3"); c.rect(0, 0, 112, T, "s5"); c.rect(0, 3.4, 112, T * 2, "k1"); c.fade(0, 40, 112, 12, -1, 0, .9); [c.rect(c.d.uniform(0, 110), 44 + c.d.uniform(0, 8), .7, .7, c.d.choice(["g2", "g3"])) for _ in range(160)]; c.save("ty_fence")
    c = Canvas(80, 32, "s6", 704); tiles(c, 0, 0, 80, 32); c.save("ty_tile")
    c = Canvas(96, 64, "b2", 705); tin(c, 0, 0, 96, 64, "b", 1); [c.rect(c.d.uniform(0, 94), c.d.uniform(0, 62), c.d.uniform(.6, 4), T, c.d.choice(["o1", "w3", "o0"])) for _ in range(260)]; [c.rect(0, y, 96, T * 2, "b1") for y in (20, 42)]; c.save("ty_roof")
    c = Canvas(64, 48, "w3", 706); plank(c, 0, 0, 64, 48, "w", 2, 6); [c.rect(x, 0, 2, 48, "w3") for x in range(4, 64, 14)]; c.save("ty_eave")
    c = Canvas(64, 64, "w5", 707); plank(c, 0, 0, 64, 64, "s", 4, 9); c.save("ty_pale")
    c = Canvas(48, 48, "w2", 708); plank(c, 0, 0, 48, 48, "w", 2, 8); c.save("ty_dark")
    c = Canvas(76, 32, None, 709)        # 도미 모양으로 켠 나무 간판
    fishy(c, 2, 2, 2.55, "w", 4); [c.shift(c.d.uniform(6, 48), c.d.uniform(4, 28), c.d.uniform(2, 9), T, c.d.choice([-1, 1])) for _ in range(110)]; c.text("たいやき", 29, 16.6, 9, "k0", None, "min", under="w5"); c.outline("k0"); c.save("ty_fishsign")
    c = Canvas(20, 44, "s6", 710)        # 손으로 쓴 값표
    c.rect(0, 0, 20, 44, "w5"); c.edge(0, 0, 20, 44, "w6", "w2", T); [c.shift(c.d.uniform(0, 19), c.d.uniform(0, 40), T, c.d.uniform(1, 4), -1) for _ in range(60)]
    c.text("たい焼き", 14.6, 17, 4.4, "k0", None, "min", down=True); c.text("百八十円", 5.6, 21, 3.6, "r2", None, "min", down=True); c.save("ty_price")
    c = Canvas(72, 66, "s3", 711)        # 마당: 다진 흙과 징검돌
    c.rect(0, 0, 72, 120, "w2"); c.specks(0, 0, 72, 66, 700, 1, 2); c.specks(0, 0, 72, 66, 700, -1, 3)
    for x, y, w, h in ((8, 50, 17, 13), (10, 32, 15, 14), (7, 15, 17, 13), (9, 0, 15, 11)): c.rect(x + 1, y, w - 2, h, "s3"); c.rect(x, y + 1.4, w, h - 2.8, "s3"); c.specks(x + 1, y + 1, w - 2, h - 2, 60, 1); c.rect(x + 1, y, w - 2, T, "s5"); c.rect(x + 1, y + h, w - 2, T * 2, "k1"); rub(c, x + w / 2, y + h / 2, w * .3, h * .3, 60)
    for _ in range(60): c.rect(c.d.uniform(28, 71), c.d.uniform(0, 64), 1, .7, c.d.choice(["o1", "r2", "o2", "g2"]))
    c.save("ty_yard")


def booth():
    c = Canvas(16, 9, None, 720)         # 한 마리짜리 무쇠 틀(윗면)과 긴 손잡이
    c.rect(0, 0, 16, 9, "k1"); c.edge(0, 0, 16, 9, "s3", "k0", T); c.rect(1, 1, 14, 7, "k0"); fishy(c, 1, .6, .80, "s", 2); c.save("ty_iron")
    c = Canvas(24, 3, None, 721); c.rect(0, .8, 24, .7, "s2"); c.rect(0, .8, 24, T, "s4"); c.rect(16, .4, 8, 1.5, "w3"); c.rect(16, .4, 8, T, "w5"); c.save("ty_handle")
    for n in range(4):                   # 틀 밑의 가스불
        c = Canvas(48, 5, None, 722 + n)
        for i in range(60):
            h = .7 + 1.5 * abs(math.sin(i * 2.3 + n * 1.9)) * c.d.uniform(.5, 1); c.rect(i * .8 + .2, 5 - h, T, h, "b3", 34)
            if (i + n) % 4 == 0: c.rect(i * .8 + .2, 5 - h - .5, T, .7, "o3", 90)
        c.save(f"ty_flame{n}", 0)
    c = Canvas(14, 8, None, 727); fishy(c, 0, .3, .72, "o", 3); c.save("ty_fish", .6)
    c = Canvas(48, 16, None, 728)        # 식힘망에 세워 둔 붕어빵
    for i in range(5):
        k = Canvas(18, 14, None, 7280 + i); fishy(k, 1, 1, .84, "o", 3 - (i % 3 == 1)); k.outline("o0"); m = k.a != CLEAR; part = c.a[7 + i % 2 * 2:, i * 25:][:42, :54]; m = m[:part.shape[0], :part.shape[1]]; part[m] = k.a[:m.shape[0], :m.shape[1]][m]
    c.rect(0, 13.4, 48, .8, "s5"); [c.rect(i * 2, 13.4, T, 2.6, "s4") for i in range(24)]; c.rect(0, 15.4, 48, T, "s3"); c.save("ty_rack")
    c = Canvas(18, 17, None, 729); c.turned(9, 1, [(0, 5), (.6, 7.6), (1.4, 7.8), (13, 7.2), (15, 6)], "s", 3); c.rect(3, 1.2, 12, 1.4, "v1"); c.rect(3.4, 1.4, 8, T, "v3"); c.line(11, 1.6, 15.6, -2, "w4", None, 1); c.rect(.4, 5, 1.4, 3, "k2"); c.rect(16.4, 5, 1.4, 3, "k2"); c.save("ty_pot")
    c = Canvas(12, 14, None, 730); c.turned(6, 1.4, [(0, 5), (.6, 5.3), (9, 4.4), (10, 1.6), (12, .9)], "o", 3.4, None, 1.8); c.rect(1.4, 1.2, 9.2, .8, "w6"); c.rect(10, 4, 1.6, .7, "w3"); c.save("ty_batter")
    c = Canvas(26, 26, None, 731)        # 밀가루 포대
    for x, y, w, h in ((1, 13, 22, 12), (3, 2, 20, 11.6)): c.rect(x, y + 1, w, h - 1, "s5"); c.rect(x + 1, y, w - 2, 1, "s5"); c.rect(x, y + 1, T, h - 2, "s6"); c.rect(x + w - 1, y + 1, 1, h - 1, "s4"); c.rect(x + 5, y + 3, w - 10, 5.4, "b3"); c.text("小麦粉", x + w / 2, y + 5.6, 3.4, "s6", None, "min"); c.fade(x, y + h - 4, w, 4, -1, 0, .8); [c.shift(x + c.d.uniform(1, w - 5), y + c.d.uniform(1, h - 1), c.d.uniform(2, 5), T, -1) for _ in range(12)]
    c.save("ty_sacks")
    c = Canvas(12, 14, None, 732); [c.rect(1 + q * .3, 3 + q * .9, 9, 10 - q * .9, ("w5", "w6", "s6")[q % 3]) for q in range(5)]; fishy(c, 3, 8, .34, "r", 3); c.edge(1, 3, 10, 10.6, None, "w3", T); c.save("ty_bags")
    c = Canvas(52, 40, "w3", 733)        # 굽는 칸 뒷벽의 선반: 팥 깡통, 솔, 저울
    plank(c, 0, 0, 52, 40, "s", 3, 7); 
    for y in (17, 35):
        c.rect(0, y, 52, 1.6, "w4"); c.rect(0, y, 52, T, "w6"); c.fade(0, y + 1.6, 52, 4, -1, .9, 0); x = 2.
        while x < 46:
            r = c.d.uniform(2.4, 4); h = c.d.uniform(6, 11); k = c.d.choice(["s", "b", "o", "w", "s"]); c.turned(x + r, y - h, [(0, r * .9), (.7, r), (h, r)], k, 3); c.rect(x + .6, y - h * .7, r * 2 - 1.2, h * .4, "s6"); c.rect(x + 1.2, y - h * .55, r * 1.2, T, "r2"); x += r * 2 + c.d.uniform(.4, 3)
    c.save("ty_shelf")


def room():
    c = Canvas(14, 14, None, 760); c.ring(7, 7, 6.6, "w2", "s6"); c.ring(7, 7, 6.6, "w4", None, None, .8)
    for k in range(12): a = k * math.pi / 6; c.rect(7 + math.sin(a) * 5 - .2, 7 - math.cos(a) * 5 - .2, T * 1.4, T * 1.4, "k1")
    c.line(7, 7, 7 + 2.6, 7 + 1.5, "k1", None, T * 2); c.line(7, 7, 7 + 1., 7 + 4.2, "k1", None, T); c.save("ty_clock")
    c = Canvas(34, 46, None, 761)        # 못에 건 외투와 목도리, 장바구니
    c.rect(0, 1, 34, 2, "w4"); c.rect(0, 1, 34, T, "w6")
    for x, k, w, h in ((1, "b", 11, 34), (13, "o", 10, 30)):
        for q in range(int(w / T)): u = q * T / w; e = abs(u - .5) * 2; c.rect(x + q * T, 4 + e ** 2 * 5, T, h - 3 * e + math.sin(q * .9) * .15, f"{k}{1 + (math.sin(q * .55) > .1)}")
        c.rect(x + w / 2, 8, T, h - 7, f"{k}0"); c.rect(x + w / 2 - .6, 2.4, 1.2, 2.4, "k2"); [c.rect(x + w / 2 + .8, 12 + b * 5, .7, .7, "w5") for b in range(4)]; c.rect(x + 1.4, 23, 3, .5, f"{k}0")
    c.rect(25, 4, 3, 26, "r2"); c.shift(25, 4, T, 26, 1); c.rect(28.4, 4, 2.4, 20, "r1"); [c.rect(25 + a * .9, 30, T, 2, "r3") for a in range(4)]; [c.rect(25, 8 + a * 5, 3, .7, "s4") for a in range(4)]; c.save("ty_coats")
    c = Canvas(40, 26, "s6", 763)        # 벽에 건 도미 어탁
    c.rect(0, 0, 40, 26, "w6"); c.edge(0, 0, 40, 26, "w3", "w2", T * 2); fishy(c, 4, 4, 1.45, "k", 2)
    for _ in range(420): c.rect(c.d.uniform(4, 31), c.d.uniform(5, 20), c.d.uniform(T, 1.4), T, "w6")
    c.text("真鯛", 35, 9, 3.4, "k0", None, "min", down=True); c.rect(33.8, 17, 2.4, 2.4, "r3"); c.save("ty_print")
    c = Canvas(20, 26, None, 762)        # 벽에 붙은 책꽂이의 만화와 신문
    c.rect(0, 0, 20, 26, "w2"); c.edge(0, 0, 20, 26, "w5", "w1", T * 2)
    for y in (8.2, 16.4, 24.6):
        x = 1.4
        while x < 17: w = c.d.uniform(.6, 1.1); h = c.d.uniform(5, 6.4); k = c.d.choice(["r3", "b3", "s5", "g2", "o3", "w5", "s4"]); c.rect(x, y - h, w, h, k); c.rect(x, y - h, T, h, k[0] + str(min(6, int(k[1]) + 1))); c.rect(x + T, y - h + 1.6, w - T * 2, 1, "s6"); x += w + .1
        c.rect(1, y, 18, .9, "w4")
    c.save("ty_books")
    c = Canvas(136, 82, "t4", 740)       # 옥색으로 칠한 널벽. 위는 그을린 회벽
    c.rect(0, 0, 136, 30, "s5"); mortar(c, 0, 0, 136, 30, "s", 5); c.fade(0, 0, 136, 18, -1, 1, 0); c.rect(0, 30, 136, 52, "t4")
    for i in range(20):
        x = i * 7; c.shift(x, 30, T, 52, 1); c.shift(x + 6.6, 30, T, 52, -2); [c.shift(x + c.d.uniform(.4, 6), 32 + c.d.uniform(0, 44), T, c.d.uniform(1, 7), c.d.choice([-1, 1])) for _ in range(9)]
        if c.d.random() < .8: a, b = x + c.d.uniform(1, 4), 34 + c.d.uniform(4, 42); c.rect(a, b, c.d.uniform(.7, 2), c.d.uniform(1, 3), "w4")      # 칠이 벗겨진 자리
    c.rect(0, 29, 136, 2, "t3"); c.rect(0, 29, 136, T, "t5"); c.rect(0, 77, 136, 5, "w2"); c.rect(0, 77, 136, T, "w4"); rub(c, 40, 58, 30, 6, 160); c.save("ty_jade")
    c = Canvas(96, 96, "s2", 741); mortar(c, 0, 0, 96, 96, "s", 2); [c.rect(0, y, 96, T, "s1") for y in (31, 63, 95)]; [c.rect(x, 0, T, 96, "s1") for x in (47, 95)]; rub(c, 40, 48, 16, 48, 700); c.save("ty_floor")
    c = Canvas(96, 96, "w3", 742); plank(c, 0, 0, 96, 96, "w", 3, 12); c.save("ty_ceil")
    c = Canvas(29.5, 62.4, "w4", 743)    # 간유리 미닫이. 아랫단은 널
    plank(c, 0, 0, 29.5, 62.4, "w", 4, 7.4); c.edge(0, 0, 29.5, 62.4, "w6", "w2", T)
    for j in range(3):
        for i in range(2): c.rect(2.4 + i * 12.8, 2.6 + j * 14, 11.8, 13, None); c.edge(2.1 + i * 12.8, 2.3 + j * 14, 12.4, 13.6, "w2", "w6", T)
    c.rect(1, 30, .9, 5, "k1"); c.rect(1, 30, T, 5, "w2"); rub(c, 2, 33, 1.4, 7, 50); c.fade(0, 54, 29.5, 8, -1, 0, .7); c.save("ty_door")
    c = Canvas(26, 20, None, 744)        # 굽는 칸으로 통하는 짧은 천: 쪽빛 바탕에 흰 물결
    for k in range(3): x = k * 8.8; c.rect(x, 0, 8.4, 20, "b1"); [c.shift(x + a, 0, T * 2, 20, s) for a, s in ((1.4, 1), (4, -1), (6.6, 1))]
    for j in range(2):
        for i in range(6): c.ring(2.2 + i * 4.4 + (j % 2) * 2.2, 14 + j * 2.4, 1.9, "s5", None, None, T)
    c.rect(8.4, 1, .4, 19, None); c.rect(17.2, 1, .4, 19, None); c.save("ty_noren")
    c = Canvas(26, 20, "w5", 745); plank(c, 0, 0, 26, 20, "w", 5, 6.6, False); c.edge(0, 0, 26, 20, "w6", "w3", T * 2); [c.ring(c.d.uniform(4, 22), c.d.uniform(4, 16), 1.7, "w4", None, None, T) for _ in range(7)]; c.save("ty_table")
    c = Canvas(12, 15, None, 746); c.turned(6, 0, [(0, 4.6), (.7, 5.6), (2.6, 5.7), (3.2, 5)], "b", 1.8); c.rect(.8, 3.2, 10.4, .9, "w4"); [c.rect(x, 4, 1.5, 11, "w4") for x in (1.4, 9.1)]; [c.rect(x, 4, T, 11, "w5") for x in (1.6, 9.3)]; c.rect(4.6, 4, .9, 9.6, "w2"); c.rect(1.6, 10, 8.8, .7, "w3"); c.save("ty_stool")
    c = Canvas(24, 40, None, 747)        # 배가 부른 무쇠 난로와 연통. 운모창으로 불이 보인다.
    c.turned(12, 12, [(0, 7), (1.2, 7.6), (2, 7), (8, 9.4), (13, 9.6), (19, 7.4), (20, 8.6), (21.4, 8.6)], "k", 1.8); c.rect(8, 21, 8, 6.4, "k0"); [c.rect(8.6 + i * 2.5, 21.6, 2, 5.2, ("o3", "o4", "r4")[i], 235) for i in range(3)]; c.rect(8, 24, 8, T, "k1"); [c.rect(x, 33.4, 1.4, 5.6, "k1") for x in (6, 16.6)]; c.rect(10, 0, 0, 0, "k1"); c.save("ty_stove", .5)
    c = Canvas(16, 13, None, 748); c.turned(7.4, 4, [(0, 2.6), (.8, 3.4), (3, 5.6), (7, 6), (8.4, 5.2)], "o", 2.8, None, 1.8); c.rect(6.6, 2.8, 1.6, 1.2, "k2"); c.line(12.4, 8.4, 15.6, 5, "o2", None, 1.2); c.ring(7.4, 4.4, 4.2, "k2", None, None, T * 2); c.rect(2, 5, 11, 0, "o2"); c.save("ty_kettle")
    c = Canvas(3, 60, "k2", 749); c.rect(0, 0, 3, 60, "k2"); c.rect(.5, 0, T * 2, 60, "s3"); [c.rect(-.1, y, 3.2, 1, "k3") for y in (14, 38)]; c.save("ty_flue")
    c = Canvas(22, 30, None, 750)        # 손으로 돌리는 얼음 빙수기. 겨울이라 쉬고 있다.
    c.rect(3, 26, 17, 3.6, "t2"); c.edge(3, 26, 17, 3.6, "t4", "t0", T); c.rect(4, 6, 2.4, 20, "t2"); c.rect(4, 6, T, 20, "t4"); c.rect(16.4, 6, 2.4, 20, "t2"); c.rect(16.4, 6, T, 20, "t4"); c.rect(3, 4, 17, 3.4, "t2"); c.edge(3, 4, 17, 3.4, "t4", "t0", T); c.rect(10.6, 1, 1.6, 12, "s4"); c.rect(7, 12, 9, 2, "s4"); c.rect(6.6, 18.6, 10, 1.4, "t3"); c.ring(19, 5.4, 4.4, "t3", None, None, 1); c.line(19, 5.4, 21.6, 2.6, "t4", None, T * 2); c.text("氷", 11.4, 23, 4, "r3", None, "min"); c.save("ty_ice")
    c = Canvas(44, 56, "w3", 751)        # 유리문 찬장: 찻잔, 접시, 유리 그릇
    plank(c, 0, 0, 44, 56, "w", 3, 11); c.edge(0, 0, 44, 56, "w5", "w1", T * 2)
    for k in range(2):
        x = 3 + k * 19.6; c.rect(x, 3, 18, 30, "k1"); c.edge(x - .6, 2.4, 19.2, 31.2, "w5", "w2", T)
        for j in range(3):
            y = 12 + j * 10; c.rect(x, y, 18, .8, "w4"); a = x + 1
            while a < x + 14: n = c.d.randrange(3); (c.turned(a + 1.8, y - 3.8, [(0, 1.7), (2.4, 1.6), (3.8, 1)], c.d.choice(["s", "b", "t"]), 3.6), [c.rect(a, y - 1 - q * .8, 4, .5, "s5") for q in range(4)] if n == 1 else None); a += 4.6
        c.line(x + 3, 32, x + 12, 4, "b2", None, T)
        c.rect(x, 37, 18, 16, "w3"); c.edge(x, 37, 18, 16, "w5", "w1", T); c.ring(x + (15.6 if k == 0 else 2.4), 45, .8, "o3", "o2")
    c.save("ty_cupboard")
    c = Canvas(64, 24, None, 752)        # 벽에 붙인 차림표 종이띠
    for i, w in enumerate(("たい焼き", "ところてん", "あんみつ", "甘酒", "お汁粉", "ほうじ茶", "磯辺焼き")): x = 1 + i * 9; h = 21 - (i * 5 % 3); c.rect(x + .5, 1.5, 6.6, h, "k3"); c.rect(x, 1, 6.6, h, ("s6", "w6", "s6", "s5")[i % 4]); c.rect(x, 1, 6.6, .6, "r2"); c.text(w, x + 3.3, 11.4, 3., "k0" if i != 3 else "r2", None, "min", down=True, gap=-1.7); c.rect(x + 5.4, h - .4, 1.4, 1.4, None)
    c.save("ty_strips")
    c = Canvas(13, 20, "s6", 753); c.rect(0, 0, 13, 9, "b2"); c.fade(0, 0, 13, 9, 1, .9, 0); fishy(c, 2.4, 2.6, .44, "r", 3); c.edge(0, 0, 13, 20, "s6", "s3", T); c.text("十二月", 6.5, 11, 2.2, "k1", None, "min"); [c.rect(1.4 + (q % 7) * 1.5, 13 + (q // 7) * 1.4, .7, .7, "r3" if q % 7 == 0 else "k2") for q in range(31)]; c.save("ty_calendar")
    c = Canvas(12, 6, None, 754); c.turned(6, 3.6, [(0, 5.4), (.8, 5.5), (1.8, 2.6)], "b", 3.6); fishy(c, 1.4, 0, .5, "o", 3); c.save("ty_plate")
    c = Canvas(5, 5, None, 755); c.turned(2.5, .4, [(0, 2.1), (3.6, 1.8), (4.2, 1.2)], "t", 3); c.rect(.8, .5, 3.4, .5, "g4"); c.save("ty_tea")
    c = Canvas(60, 50, None, 756)        # 감나무: 잎은 거의 지고 감만 남았다
    def limb(x, y, a, l, w):
        for _ in range(int(l)):
            c.rect(x - w / 2, y, w, .8, "k2"); c.rect(x - w / 2, y, T, .8, "w3"); x += math.cos(a) * .8; y -= math.sin(a) * .8; a += c.d.uniform(-.10, .10)
        if l > 5: [limb(x, y, a + s * c.d.uniform(.35, .75), l * c.d.uniform(.62, .8), max(T, w * .66)) for s in (-1, 1)]
        elif c.d.random() < .34: c.turned(x, y, [(0, 1), (.7, 1.7), (2, 1.8), (3, 1.1)], "o", 2.6, None, 1.6); c.rect(x - .8, y, 1.6, T, "g3")
        elif c.d.random() < .45: c.rect(x, y, 1.6, 1.2, c.d.choice(["r2", "o1", "o2", "g3"]))
    limb(30, 49, 1.62, 17, 2.4); c.save("ty_tree")
    c = Canvas(6, 60, "k2", 757); c.rect(0, 0, 6, 60, "w2"); [c.shift(c.d.uniform(0, 5.6), c.d.uniform(0, 56), T, c.d.uniform(1, 6), c.d.choice([-1, -1, 1])) for _ in range(130)]; c.rect(0, 0, T * 2, 60, "w4"); c.rect(5, 0, 1, 60, "k1"); c.save("ty_trunk")
    c = Canvas(9, 13, None, 758); c.rect(4.2, 0, T, 5, "k1"); c.turned(4.5, 4, [(0, .9), (1, 1.4), (2, 3.8), (3, 4.2)], "b", 2.6); c.ring(4.5, 8.6, 1.7, "o5", "o5", 235); c.save("ty_bulb", 0)


# ---- 사람
def tray(f, ends, face): h = ends[1][0]; f.limb(h + V(.0, .02, -.04), h + V(-.0, .0, .16), .010, .010, "stick", push=.03)
def fish(f, ends, face):        # 두 손으로 쥔 붕어빵. 밑은 종이로 쌌다
    a = (ends[0][0] + ends[1][0]) / 2 + V(0, .02, .02); f.limb(a + V(0, -.05, .0), a + V(0, .015, .01), .036, .040, "paper", .2, 3, push=.02); f.limb(a + V(0, .01, .01), a + V(0, .075, .0), .036, .026, "crust", .2, 4, push=.03)
def teacup(f, ends, face): h = (ends[0][0] + ends[1][0]) / 2; f.stack(h + V(0, -.02, .0), h + V(0, .055, .0), [(0, .026, .026), (1, .034, .034)], "tea")
def scissors(f, ends, face): h = ends[1][0]; f.limb(h, h + V(-.05, -.01, .10), .010, .006, "steel", push=.03); a = ends[0][0]; f.limb(a + V(.02, .0, .03), a + V(.09, .0, .06), .030, .024, "crust", .2, 3, push=.03)


FLIPS = (.04, .26, .48)          # 틀 하나를 뒤집기 시작하는 때(Taiyaki.gd 의 FLIPS 와 같다)
def flip(t):
    """손잡이를 쥐고 휙 뒤집기를 세 번, 그다음 허리를 펴고 불을 살핀다"""
    x = keys(t, (0, -.28), (.17, -.28), (.25, 0), (.39, 0), (.47, .28), (.62, .28), (.80, 0), (.94, -.28)); u = max(math.sin(min(1, max(0, (t - a) / .13)) * math.pi) for a in FLIPS); r = keys(t, (0, 0), (.62, 0), (.74, 1), (.86, 1), (.97, 0))
    return dict(hip=(x * .22, .905, 0), lean=.24 - .16 * r, nod=.42 - .18 * r, side=x * .16, look=x * .8, hands=((-.22 + x * .3, .99, .24), (x + .02 + .05 * u, 1.00 + .13 * u + .06 * r, .32 - .08 * r)), hold=[tray] if t < .62 else [], blink=.66 < t < .70, mouth=1 if .76 < t < .84 else 0, pole=(.8, -.6, -.3))
def trim(t):
    """가장자리에 붙은 얇은 껍질을 가위로 도려내고 망에 세운다"""
    s = S_(t, 6) * (t < .62); p = keys(t, (0, 0), (.62, 0), (.76, 1), (.86, 1), (.97, 0)); return dict(hip=(.05 * p, .905, 0), lean=.12 + .16 * p, nod=.40, twist=-.35 * p, hands=((-.07 + .22 * p, 1.12 - .08 * p, .26 + .10 * p), (.07 + .01 * s, 1.13 + .012 * s, .24)), hold=[scissors], blink=.5 < t < .54, pole=(.8, -.7, -.2))
def nibble(t, sit):
    """한 입 베어 물고 오물거리며 둘레를 본다"""
    u = keys(t, (0, 0), (.14, 0), (.26, 1), (.36, 1), (.48, 0)); chew = .38 < t < .82 and int(t * 26) % 2; base = dict(sit=1, hip=(0, .49, -.03), feet=((-.09, .075, .34), (.11, .075, .30))) if sit else dict(hip=(.012, .918, 0), feet=((-.09, .075, .02), (.13, .075, -.02)))
    y = (.85 if sit else 1.10) + (.13 if sit else .19) * u; z = .27 - .07 * u; return {**base, "lean": .06 + .05 * u, "nod": .20 + .14 * u, "look": .5 * keys(t, (0, 0), (.56, 0), (.66, 1), (.84, 1), (.95, 0)), "hands": ((-.045, y, z), (.045, y, z)), "hold": [fish], "mouth": 2 if .22 < t < .34 else (1 if chew else 0), "blink": .28 < t < .36, "pole": (.7, -.8, -.1)}
def nibble_sit(t): return nibble(t, True)
def nibble_up(t): return nibble(t, False)
def warm(t):
    """찻잔을 두 손으로 감싸고 한 모금"""
    u = keys(t, (0, 0), (.4, 0), (.54, 1), (.66, 1), (.80, 0)); return dict(sit=1, hip=(0, .49, -.03), lean=.10 - .06 * u, nod=.26 - .20 * u, feet=((-.10, .075, .34), (.12, .075, .30)), hands=((-.04, .86 + .15 * u, .27 - .07 * u), (.04, .86 + .15 * u, .27 - .07 * u)), hold=[teacup], blink=.52 < t < .70, pole=(.7, -.8, -.1))


CRUST = dict(crust="b9762f", tea="7f9a86")
CAST = {
    "baker": dict(colors=C("c08a68", "4a4442", "5f6f7c", "2c3440", "2a2422", over="33506a", hat="dcdad0", trim="33506a", **CRUST), top="tee", low="pants", over="apron", hat="towel", hair="buzz", sleeve="roll", fat=1.06, belly=.02, old=1, seed=21),
    "wife": dict(colors=C("dba887", "3a302e", "b9c4bc", "4a4650", "3a2e2c", over="d6d3c6", hat="33506a", trim="d6d3c6", **CRUST), top="knit", low="pants", over="apron", hat="towel", hair="bun", fem=True, sleeve="roll", tall=.94, seed=22),
    "pupil": dict(colors=C("e6b391", "2e2224", "ded8c8", "2c3448", "3a2a2a", over="36405c", scarf="8a3a34", sock="2a2c3a", **CRUST), top="knit", low="skirt", over="jacket", hair="bob", fem=True, tall=.90, scarf=1, seed=23),
    "boy": dict(colors=C("deaa86", "241c1e", "d8dade", "2e3444", "e4e2de", over="4a5a4a", scarf="c0a068", **CRUST), top="tee", low="pants", over="jacket", hair="mess", fat=.94, tall=.96, scarf=1, seed=24),
    "elder": dict(colors=C("cf9a78", "b0aca8", "7d7466", "46434a", "3a2e2a", over="5c5048", hat="4c4a50", scarf="6e6a5a", **CRUST), top="knit", low="pants", over="coat", hat="beanie", hair="short", old=1, tall=.91, scarf=1, seed=25),
}
CLIPS = {
    "baker_flip": ("baker", flip, 40, 10, 16), "wife_trim": ("wife", trim, 28, 9, 16), "pupil_nibble": ("pupil", nibble_up, 32, 7, 16),
    "boy_nibble": ("boy", nibble_sit, 32, 7, 16), "elder_warm": ("elder", warm, 24, 5, 16),
}


def draw(): outside(); booth(); room()
