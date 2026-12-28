"""가게 앞면과 간판을 한 채씩 찍는다."""
from brush import Canvas
from parts import *


def coin():
    c = Canvas(256, H, "s1", 11); tin(c, 0, 0, 256, H, "s", 0)
    window(c, 128, 12, 68, 40, 4, "o", "w3", "curtain")
    # 나무 창살 달린 창
    c.rect(18, 0, 56, 34, "k0")
    for i in range(18, 74, 5): c.rect(i, 0, 2, 34, "w2"); c.rect(i, 0, 1, 34, "w3")
    for j in (8, 20, 32): c.rect(16, j, 60, 2, "w2"); c.rect(16, j, 60, 1, "w3")
    c.rect(0, 104, 256, 5, "s1"); c.rect(0, 104, 256, 1, "s3"); c.fade(0, 109, 256, 10, -1, 1, 0)
    # 자판기 놓인 열린 칸
    c.rect(18, 126, 72, 98, "k0"); c.rect(20, 128, 68, 96, "b0", 40); c.fade(20, 128, 68, 40, 1, .8, 0.)
    for j in range(136, 210, 14): c.rect(20, j, 68, 1, "k1")
    c.rect(20, 212, 68, 12, "k3")
    shutter(c, 104, 132, 138, 92, "w", 3)
    c.slab(212, 150, 22, 28, "s5", "s6", "s3"); c.text("20時", 223, 158, 10, "r2"); c.rect(215, 166, 16, 1, "s3"); c.rect(215, 170, 13, 1, "s3"); c.rect(215, 174, 15, 1, "s3")
    foot(c, 256); c.save("n_coin")
    c = neon(152, 22, "コインロッカー", 16, "b", "k1"); c.save("sign_coin")
    c = Canvas(256, H, "s1", 12); tin(c, 0, 0, 256, H, "s", 0)
    window(c, 40, 20, 60, 40, 3, None, "s3"); window(c, 160, 20, 60, 40, 3, "b", "s3", "blind")
    window(c, 40, 118, 60, 48, 3, None, "s3")
    for x in (128, 130): c.rect(x, 0, 3, H, "s1"); c.rect(x, 0, 1, H, "s3")
    for y in range(16, H, 44): c.rect(126, y, 9, 3, "s2")
    c.drips(36, 172, 70, 14, 50); c.drips(156, 66, 70, 14, 60)
    foot(c, 256); c.save("n_coin_side")


def exchange():
    c = Canvas(144, H, "w1", 13); boards(c, 0, 0, 144, 104, "w", 1, 6)
    window(c, 26, 28, 92, 42, 4, "r", "w2", "curtain")
    # 이층 난간
    c.fade(0, 60, 144, 40, -1, .2, .9)
    for i in range(6, 140, 8): c.rect(i, 66, 2, 34, "w5"); c.rect(i + 1, 66, 1, 34, "w3")
    for j in (64, 82, 98): c.rect(2, j, 140, 3, "w5"); c.rect(2, j, 140, 1, "w6"); c.rect(2, j + 2, 140, 1, "w3")
    c.rect(0, 101, 144, 22, "w4"); c.rect(0, 101, 144, 2, "w5"); awning_shade(c, 0, 104, 144, 12)
    mortar(c, 0, 123, 144, 101, "w", 4)
    shutter(c, 16, 136, 112, 88, "w", 5)
    foot(c, 144); c.save("n_exchange")
    c = Canvas(26, 80, None, 5)   # 천 깃발
    c.rect(1, 1, 24, 78, "r3", 0); c.rect(1, 1, 2, 78, "r2"); c.rect(23, 1, 2, 78, "r2")
    c.rect(3, 4, 20, 10, "r4"); c.text("両替", 13, 9, 9, "s6"); c.text("外貨両替", 13, 47, 15, "s6", down=True)
    for y in (24, 25, 52, 53): c.shift(1, y, 24, 1, -1)
    c.save("flag_red")
    c = Canvas(26, 80, None, 5)
    c.rect(1, 1, 24, 78, "v5"); c.rect(1, 50, 24, 29, "p1"); c.rect(1, 48, 24, 2, "p2"); c.text("荷物預り", 13, 25, 12, "r2", down=True, gap=-1)
    c.slab(6, 58, 14, 12, "s6", None, "v5"); c.rect(10, 55, 6, 3, "s6"); c.rect(11, 56, 4, 2, "p1"); c.rect(6, 63, 14, 1, "p1")
    c.save("flag_pink")


def ramen():
    c = Canvas(160, H, "w4", 21); mortar(c, 0, 0, 160, H, "w", 4)
    window(c, 26, 26, 100, 46, 4, "o", "s5", "blind")
    c.fade(0, 0, 160, 20, -1, 1.2, 0)
    c.rect(26, 30, 8, 8, "r3"); c.rect(28, 32, 4, 4, "s6")
    # 아래층 문간
    c.rect(0, 136, 160, 88, "w1"); c.rect(0, 136, 160, 3, "w3")
    counter(c, 30, 142, 100, 82)
    doors(c, 30, 142, 100, 82, 4, "w3")
    c.rect(3, 142, 22, 82, "r1"); c.edge(3, 142, 22, 82, "r2", "k1"); c.text("らーめん", 14, 180, 14, "o4", 90, down=True)
    c.rect(135, 142, 22, 82, "w5"); c.edge(135, 142, 22, 82, "w6", "w3")
    for i, t in enumerate(("醤油", "味噌", "塩", "餃子")): c.rect(138, 146 + i * 18, 16, 15, "s6"); c.text(t, 146, 153 + i * 18, 7, "r2")
    foot(c, 160); c.save("s_ramen")
    c = Canvas(152, 34, "k1", 7)
    c.g[:] = 0; c.edge(0, 0, 152, 34, "w4", "k0"); c.edge(2, 2, 148, 30, "w3", "w3")
    c.text("中華そば", 38, 17, 16, "s6", 210, bold=1); c.text("満天丸", 119, 17, 20, "o4", 230, "min", bold=1)
    c.rect(72, 4, 22, 26, "r2", 160); c.edge(72, 4, 22, 26, "r3", "r1"); c.text("汐見", 83, 17, 10, "s6", 220, "min", down=True, gap=-1)
    c.save("sign_ramen")
    c = Canvas(104, 30, "w1", 8); c.edge(0, 0, 104, 30, "w4", "k0")
    c.text("坂のうた", 60, 11, 16, "o5", 220, "min", bold=1); c.text("音楽喫茶", 60, 23, 8, "o3", 150)
    c.rows(6, 4, ["....####", "....####", "....#..#", "....#..#", "....#..#", "....#..#", "....#..#", "..###..#", ".####.##", ".###.###", ".....##."], {"#": "o3"}, {"#": 200})
    c.save("sign_uta")


def yosai():
    c = Canvas(96, H, "w3", 22); boards(c, 0, 0, 96, 110, "w", 2, 6)
    window(c, 12, 42, 72, 38, 4, None, "s3")
    c.rect(10, 6, 76, 24, "r1"); c.edge(10, 6, 76, 24, "r2", "k1"); c.text("はなむら洋裁", 48, 18, 11, "o4", font="min"); c.specks(10, 6, 76, 24, 26, -1)
    tin(c, 0, 110, 96, 28, "s", 2); awning_shade(c, 0, 110, 96, 8)
    uprights(c, 0, 138, 96, 86, "w", 4, 9); awning_shade(c, 0, 138, 96)
    c.rect(18, 150, 28, 74, "o1"); c.edge(18, 150, 28, 74, "o2", "o0"); c.rect(22, 154, 20, 30, "o3", 90); c.fade(22, 154, 20, 30, -1, 0, .7); c.rect(31, 154, 1, 30, "o1"); c.rect(22, 168, 20, 1, "o1")
    c.rect(26, 172, 12, 7, "s6"); c.rect(28, 174, 8, 1, "r2"); c.rect(28, 176, 6, 1, "r2"); c.rect(41, 192, 2, 5, "o4"); c.rect(23, 200, 18, 16, "o0"); c.edge(23, 200, 18, 16, "k0", "o2")
    shutter(c, 56, 150, 34, 74, "s", 2)
    foot(c, 96); c.save("s_yosai")


def concrete():
    c = Canvas(208, H, "s3", 23)
    c.specks(0, 0, 208, H, 260, -1, 4); c.drips(0, 0, 208, 30, 60)
    for x in range(0, 208, 52): c.shift(x, 0, 1, H, -1); c.shift(x + 1, 0, 1, H, 1)
    for y in range(0, H, 56):
        c.shift(0, y, 208, 1, -1)
        for x in range(12, 208, 26): c.rect(x, y + 28, 2, 2, "s1")
    # 붉은 세로 널로 덮은 위층과 비스듬한 기둥
    for y in range(0, 112):
        a, b = 36 + y // 5, 168 - y // 6
        for x in range(a, b): c.px(x, y, "r1" if x % 5 else "r0")
        if y % 3 == 0:
            for x in range(a + 2, b, 5): c.px(x, y, "r2")
    c.fade(30, 0, 150, 20, -1, 1, 0); c.rect(50, 112, 104, 3, "k1")
    inside(c, 56, 118, 92, 106, "o", False)
    c.fade(56, 180, 92, 44, -1, 0, .8)
    c.rect(108, 126, 30, 90, "w3"); c.edge(108, 126, 30, 90, "w4", "w1"); c.rect(114, 132, 18, 44, "o4", 220); c.rect(122, 132, 1, 44, "w3"); c.rect(114, 152, 18, 1, "w3"); c.rect(110, 178, 2, 8, "o4")
    c.slab(64, 134, 30, 22, "s6", None, "w4"); c.text("夕凪", 79, 142, 10, "w1", 0, "min"); c.rect(70, 150, 18, 1, "r3")
    for y in range(0, H):   # 앞으로 나온 비스듬한 기둥
        a = 150 + (H - y) // 7
        c.rect(a, y, 20, 1, "s5"); c.rect(a, y, 2, 1, "s6"); c.rect(a + 16, y, 4, 1, "s3")
        b = 18 + y // 9
        c.rect(b, y, 14, 1, "s4"); c.rect(b, y, 2, 1, "s6"); c.rect(b + 11, y, 3, 1, "s2")
    foot(c, 208); c.save("s_concrete")
    c = Canvas(256, H, "s2", 24); mortar(c, 0, 0, 256, H, "s", 2)
    tiles(c, 0, 168, 256, 56, "s", 2, 12, 7); c.rect(0, 165, 256, 3, "s3"); c.rect(0, 165, 256, 1, "s5")
    for x in (150, 154): c.rect(x, 0, 3, H, "s1"); c.rect(x, 0, 1, H, "s4")
    for y in range(20, H, 50): c.rect(148, y, 11, 3, "s3")
    window(c, 176, 112, 52, 36, 2, "o", "w3", "blind")
    # 벽에 붙은 벽보
    for x, y, k, t in ((66, 112, "r3", "祭"), (90, 116, "s6", "猫"), (112, 110, "b2", "港")):
        c.slab(x, y, 20, 28, k, "s6", "k3"); c.text(t, x + 10, y + 11, 14, "s6" if k != "s6" else "k2", font="min"); c.rect(x + 3, y + 21, 14, 1, "s4"); c.rect(x + 3, y + 24, 10, 1, "s4")
    window(c, 60, 30, 44, 34, 2, "o", "s4", "curtain"); window(c, 160, 30, 44, 34, 2, None, "s4")
    foot(c, 256); c.save("s_concrete_side")


def brickhouse():
    c = Canvas(160, H, "w5", 31); mortar(c, 0, 0, 160, H, "w", 5)
    window(c, 20, 34, 56, 34, 3, None, "s4"); window(c, 96, 40, 40, 26, 2, "b", "s4", "blind")
    c.rect(0, 96, 160, 4, "w4"); c.rect(0, 96, 160, 1, "w6"); c.fade(0, 100, 160, 12, -1, 1, 0)
    bricks(c, 0, 178, 160, 46); c.rect(0, 175, 160, 3, "s4"); c.rect(0, 177, 160, 1, "s1")
    shutter(c, 20, 132, 62, 92, "s", 4)
    c.slab(94, 126, 48, 34, "k1", "s4", "s2")
    for i, (a, k) in enumerate((("貸", "r3"), ("店", "r3"))): c.slab(97 + i * 22, 130, 20, 26, "s6", None, "s4"); c.text(a, 107 + i * 22, 143, 16, k)
    foot(c, 160); c.save("s_brick")


def kaban():
    c = Canvas(224, H, "r1", 32); mortar(c, 0, 0, 88, 118, "r", 1); mortar(c, 88, 0, 136, 118, "w", 3)
    for y in (24, 72):   # 팔각 붉은 창
        for j in range(32):
            q = max(0, 9 - j, j - 22); c.rect(28 + q, y + j, 32 - 2 * q, 1, "r3", 150); 
            for i in range(28 + q, 60 - q, 4): c.px(i + (j % 4 > 1) * 2, y + j, "r1")
        c.rect(26, y + 9, 2, 14, "s4"); c.rect(60, y + 9, 2, 14, "s4"); c.rect(37, y - 2, 14, 2, "s4"); c.rect(37, y + 32, 14, 2, "s4")
        for j in range(9): c.px(27 + j + 1, y + 8 - j, "s4"); c.px(60 - j - 1, y + 8 - j, "s4"); c.px(27 + j + 1, y + 23 + j, "s4"); c.px(60 - j - 1, y + 23 + j, "s4")
    c.rect(102, 18, 108, 66, "k1")   # 쇠 격자
    for i in range(102, 210, 6): c.rect(i, 18, 2, 66, "w2"); c.rect(i, 18, 1, 66, "w4")
    for j in (18, 40, 60, 82): c.rect(100, j, 112, 2, "w3"); c.rect(100, j, 112, 1, "w5")
    c.rect(0, 118, 224, 14, "s4"); c.rect(0, 118, 224, 2, "s6"); c.fade(0, 126, 224, 6, -1, 0, 1)
    for i in range(3): shutter(c, 6 + i * 73, 142, 66, 82, "t", 2)
    # 셔터에 남은 낙서
    c.text("SHIO", 40, 184, 24, "p1", font="min", bold=1, under="v2")
    foot(c, 224); c.save("s_kaban")


def shop(name, w, wall, k, lo, upper, ground, seed, lit="o", col="r", words="", blind="curtain", room=None):
    room = room or inside
    c = Canvas(w, H, None, seed)
    dict(boards=lambda: boards(c, 0, 0, w, 116, k, lo), mortar=lambda: mortar(c, 0, 0, w, 116, k, lo), tin=lambda: tin(c, 0, 0, w, 116, k, lo), tiles=lambda: tiles(c, 0, 0, w, 116, k, lo))[wall]()
    c.fade(0, 0, w, 24, -1, 1.2, 0.)
    if upper == "wide": window(c, 14, 34, w - 28, 40, max(3, w // 34), lit, "s4", blind)
    elif upper == "two": window(c, 12, 34, w // 2 - 22, 38, 2, lit, "s4", blind); window(c, w // 2 + 10, 34, w // 2 - 22, 38, 2, None, "s4")
    elif upper == "dark": window(c, 18, 36, w - 36, 36, max(2, w // 40), None, "w3")
    c.rect(0, 116, w, 10, "s2"); c.rect(0, 116, w, 1, "s4"); c.fade(0, 121, w, 5, -1, 0, 1)
    if ground == "shut":
        c.rect(0, 126, w, 98, f"{k}{max(lo-1,0)}"); n = max(1, w // 84); q = (w - 8) // n
        for i in range(n): shutter(c, 8 + i * q, 138, q - 10, 86, col, 3 if col in "sw" else 2)
        if words: c.slab(w // 2 - 11, 164, 22, 30, "s6", None, "s4"); c.text(words, w // 2, 178, 9, "k2", down=True)
    elif ground == "glass":
        c.rect(0, 126, w, 98, f"{k}{max(lo-1,0)}"); room(c, 10, 136, w - 20, 88); doors(c, 10, 136, w - 20, 88, max(2, w // 40), "s4", "o")
    elif ground == "wood":
        uprights(c, 0, 126, w, 98, "w", 2, 7); room(c, 16, 146, w - 60, 78); doors(c, 16, 146, w - 60, 78, 2, "w3")
        window(c, w - 36, 150, 26, 30, 2, "o", "w4", "plain")
        for j in range(150, 180, 5): c.rect(w - 36, j, 26, 1, "w2")
    foot(c, w); c.save(name); return c


def signs():
    S = lambda n, c: c.save("sign_" + n)
    S("barber", sign(120, 24, "s5", "理容 しおかぜ", 15, "b1", "s2", 170, 60))
    S("drug", sign(136, 26, "g3", "みさき薬局", 18, "s6", "g1", 160, 255, under="g1", bold=1))
    S("game", neon(150, 30, "ゲームコーナー", 18, "p", "v0", border="b"))
    S("kissa", neon(112, 26, "喫茶 ともしび", 14, "o", "w0", font="min", bold=1))
    S("book", sign(130, 24, "b1", "古書 かもめ堂", 16, "s6", "k1", 90, 220, font="min", bold=1))
    S("sake", sign(136, 26, "r2", "地酒 なみのや", 16, "o5", "r0", 140, 255, font="min", under="r0", bold=1))
    S("watch", sign(108, 24, "w5", "時計 眼鏡", 16, "w1", "w2", 0, 0))
    S("oden", sign(118, 26, "w1", "おでん 夜汐", 16, "o5", "k0", 60, 235, font="min", bold=1))
    S("futon", sign(130, 24, "s5", "ふとんの丸福", 16, "r2", "s2", 0, 0, bold=1))
    S("bag", sign(120, 24, "s5", "かばん コタニ", 15, "r2", "s2", 0, 0, bold=1))
    # 길 쪽으로 내민 세로 간판
    S("v_kissa", neon(26, 84, "喫茶店", 18, "p", "k1", True, "o"))
    S("v_game", neon(26, 100, "ゲーム", 20, "b", "k1", True, "p"))
    S("v_sake", sign(26, 72, "o4", "酒場", 20, "r1", "r1", 220, 60, down=True, bold=1))
    S("v_drug", sign(26, 70, "s6", "くすり", 17, "g2", "g1", 210, 60, down=True, bold=1))
    S("v_book", sign(24, 72, "b3", "古本", 18, "s6", "b0", 170, 255, down=True, under="b0", bold=1))
    S("v_bag", sign(28, 112, "r3", "カバン", 20, "s6", "r0", 170, 255, down=True, under="r0", bold=1))
    S("v_pawn", sign(26, 50, "o4", "質", 20, "k1", "r2", 220, 40, down=True, bold=1))
    S("v_oden", sign(24, 74, "r3", "おでん", 17, "o5", "r0", 180, 255, down=True, bold=1))
    S("v_ramen", neon(28, 104, "ラーメン", 18, "r", "k1", True, "o"))
    S("v_hotel", neon(28, 116, "旅館みなと", 16, "t", "k1", True))
    S("v_watch", sign(24, 64, "s5", "時計", 18, "k2", "s2", 120, 30, down=True, bold=1))
    # 입구 걸이 간판
    c = Canvas(204, 26, "b0", 3); c.edge(0, 0, 204, 26, "b3", "k0"); c.edge(2, 2, 200, 22, "b1", "b1")
    c.text("山手小径 入口", 46, 13, 13, "s6", 220); c.text("汐見本通り", 160, 13, 14, "s6", 220); c.save("sign_hang")
    c = Canvas(33, 33, None, 1); c.ring(16, 16, 15, "s2", "s6", 235, 2); c.g[c.a == 0] = 0
    for a in range(12):
        import math; c.px(round(16 + 11 * math.sin(a * math.pi / 6)), round(16 - 11 * math.cos(a * math.pi / 6)), "k1")
    c.line(16, 16, 16, 7, "k1"); c.line(17, 16, 17, 8, "k1"); c.line(16, 16, 21, 20, "k1"); c.px(16, 16, "r3"); c.save("clock")


def gable():
    """입구 박공. 흰 골판 위에 네온 글자"""
    w, h = 268, 92
    c = Canvas(w, h, None, 41); mid, side = 124, 46
    for x in range(w):
        t = abs(x - mid) / (mid if x < mid else w - mid)
        top = round(side * t); low = h - max(0, round((14 - min(x, w - 1 - x)) * 1.7))
        c.rect(x, top, 1, low - top, "b0" if x % 4 else "k2")
        if x % 4 == 1: c.rect(x, top, 1, low - top, "b1")
        c.rect(x, top, 1, 3, "s6"); c.rect(x, top + 3, 1, 1, "s1"); c.rect(x, low - 2, 1, 2, "g2")
    c.drips(10, 34, w - 20, 40, 40); c.fade(0, 0, w, 40, -1, .7, 0)
    c.text("汐見本通り", w // 2 + 2, 57, 44, "k0", None, bold=2)
    c.text("汐見本通り", w // 2, 55, 44, "b4", 255, bold=2)
    c.line(24, 82, 244, 82, "p2", 255); c.line(24, 83, 244, 83, "p1", 200)
    c.line(24, 84, 244, 84, "s2")
    c.save("gable")


def all_shops():
    for f in (coin, exchange, ramen, yosai, concrete, brickhouse, kaban, signs, gable): f()
    shop("n_barber", 160, "tiles", "b", 2, "wide", "glass", 51, "b", blind="blind", room=salon)
    shop("n_drug", 160, "mortar", "s", 4, "two", "glass", 52, "o")
    shop("n_game", 192, "tin", "v", 1, "dark", "glass", 53, "v", room=arcade_room)
    c = shop("n_kissa", 144, "boards", "w", 2, "two", "wood", 54, "o", room=counter)
    shop("n_shut", 176, "mortar", "w", 4, "wide", "shut", 55, None, "s", "閉店")
    shop("n_book", 160, "boards", "w", 3, "wide", "glass", 56, "o")
    shop("n_shut2", 192, "tin", "s", 2, "dark", "shut", 57, None, "t")
    shop("s_sake", 160, "boards", "w", 2, "wide", "wood", 61, "r")
    shop("s_watch", 128, "tiles", "w", 4, "dark", "shut", 62, None, "s", "休業")
    shop("s_oden", 144, "mortar", "w", 3, "two", "wood", 63, "o", room=counter)
    shop("s_futon", 192, "mortar", "s", 3, "wide", "shut", 64, "b", "w", blind="blind")
    shop("s_shut", 176, "boards", "w", 2, "dark", "shut", 65, None, "g")
