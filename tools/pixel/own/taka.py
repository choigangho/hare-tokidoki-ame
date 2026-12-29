"""다카마쓰 중앙상점가를 본뜬 아케이드 지붕의 그림. RoofTaka.gd 가 입힌다. 이름은 모두 tk_ 로 시작한다.
상호와 글귀는 모두 지어냈고, 사진에서는 모양과 색의 짜임만 가져왔다."""
import numpy as np
from brush import Canvas, HUSH, STEP, mottle
from ramen import T

for names, how in (("tk_milk tk_clear", (.3, .75, .95)), ("tk_soffit tk_soffit3", (.35, .68, .9)), ("tk_soffit2", (.35, .8, .85)), ("tk_white tk_white2", (.3, .82, .95)), ("tk_kiwi", (.4, .85, .85)), ("tk_truss", (.4, .8, .8)), ("tk_louver", (.35, .75, .9))):
    for n in names.split(): HUSH[n] = how


def stain(c, w, h, n, long, k=-1):
    for _ in range(n): c.shift(c.d.uniform(0, w - 2), c.d.uniform(0, h * .3), c.d.uniform(.4, 2.2), c.d.uniform(long * .3, long), k)


def roofs():
    # 어귀: 젖빛 폴리카보네이트. 저녁빛이 스며 위는 푸르고 아래는 따뜻하다
    c = Canvas(118, 24, "s5", 7601); d = c.d
    for i in range(3):
        x = i * 39.3; c.rect(x, 0, 39.3, 24, d.choice(["s6", "s5", "s6"]), d.choice([132, 146, 156]))
        for y in np.arange(0, 24, 2.): c.rect(x, y, 39.3, T, "s4", 118)
        for _ in range(7): c.rect(x + d.uniform(1, 36), d.uniform(16, 23), d.uniform(.6, 4), d.uniform(.4, .9), d.choice(["w4", "o1", "s2"]), 20)
        c.fade(x, 17, 39.3, 7, -1, 0., .5)
    c.save("tk_milk", .6)
    # 동쪽: 맑은 유리. 하늘이 비치고 새 발자국과 빗물 자국이 옅다
    c = Canvas(96, 32, "b5", 7602); d = c.d
    for i in range(3):
        x = i * 32; c.rect(x, 0, 32, 32, "b5", d.choice([116, 126, 136]))
        for q in range(1 if i == 1 else 0): u = x + d.uniform(2, 20); [c.rect(u + v * .5, 31 - v, d.choice([1.6, 2.6]), 1, "s5", 128) for v in range(4 + q * 4, 26 - q * 3)]
        c.fade(x, 24, 32, 8, -1, 0., .6); [c.rect(x + d.uniform(0, 30), d.uniform(0, 31), .6, .6, "s3", 40) for _ in range(9)]
    c.save("tk_clear", .4)
    for name, base, hi, lo, seam in (("tk_soffit", "s5", "s6", "s4", 29.5), ("tk_soffit2", "t3", "t4", "t2", 23.6), ("tk_soffit3", "s4", "s5", "s3", 19.7)):      # 알루미늄 판 천장
        c = Canvas(118, 80, base, 7603 + ord(name[-1])); d = c.d
        for y in np.arange(0, 80, 6.4): c.rect(0, y, 118, T, lo); c.rect(0, y + T, 118, T, hi)
        for x in np.arange(0, 117, seam): c.rect(x, 0, .5, 80, lo); c.rect(x + .5, 0, T, 80, hi)
        stain(c, 118, 80, 18, 34); c.fade(0, 0, 118, 10, -1, .7, 0.); [c.light(0, y, 118, 1, int(16 + 22 * y / 80)) for y in range(80)]; c.save(name, .5)
    for name, k, hi, lo, g in (("tk_white", "s5", "s6", "s4", 26), ("tk_white2", "s5", "s5", "s5", 22), ("tk_kiwi", "g5", "s6", "g4", 6), ("tk_truss", "s2", "s4", "s1", 0), ("tk_blue", "b2", "b3", "b1", 0), ("tk_iron", "k1", "k3", "k0", 0)):
        c = Canvas(8, 128, k, 7610 + g); c.rect(1, 0, 1.2, 128, hi); c.rect(6, 0, 2, 128, lo); c.specks(0, 0, 8, 128, 16, -1, 2)
        for _ in range(5): c.rect(c.d.uniform(0, 7), c.d.uniform(0, 126), .7, c.d.uniform(.6, 2.6), "w3" if name != "tk_iron" else "w1")
        c.g[:] = g; c.save(name)
    c = Canvas(64, 14, "s5", 7616); [(c.rect(0, y, 64, .7, "s6"), c.rect(0, y + .7, 64, 1., "s3")) for y in np.arange(0, 14, 2.3)]; [c.rect(x, 0, .8, 14, "s4") for x in (0, 32)]; c.drips(0, 0, 64, 12, 9); c.save("tk_louver")      # 옆으로 바람이 빠지는 살
    c = Canvas(64, 12, "s5", 7617); c.rect(0, 0, 64, 1, "s6"); c.rect(0, 10, 64, 2, "s3"); c.drips(0, 1, 64, 22, 8); c.g[:] = 14; c.save("tk_beam", .5)
    c = Canvas(64, 12, "t2", 7618); c.rect(0, 0, 64, 1, "t4"); c.rect(0, 9, 64, 3, "g5"); c.rect(0, 9, 64, T, "s6"); c.drips(0, 1, 64, 22, 8); c.save("tk_beam2", .5)
    c = Canvas(30, 3, "s6", 7619); c.g[:] = 205; c.save("tk_zig", .1)
    c = Canvas(8, 8, "s6", 7620); c.g[:] = 190; c.save("tk_spot", .1)


def gate():
    """어귀의 큰 반달 문: 흰 판을 끼운 반원에 푸른 테, 가운데로 기운 활 두 쌍이 엇갈린다"""
    w, h = 290, 166; cx, cy, R = 145, 136, 128
    for name in ("tk_gate", "tk_gate_back"):
        c = Canvas(w, h, None, 7630); H, W = c.a.shape; yy, xx = np.mgrid[0:H, 0:W] / 3.; r = np.hypot(xx - cx, yy - cy); up = yy < cy; half = (r < R) & up; sag = 13 * np.clip(1 - (np.abs(xx - cx) / 60) ** 2, 0, 1)
        foot = (yy >= cy) & (yy < cy + 9 + sag) & (np.abs(xx - cx) < 143); c.a[half | foot] = STEP["s5"]; c.g[half] = 0
        c.a[half & ((yy % 13.3) < .5)] = STEP["s4"]; c.a[half & ((xx % 21) < .4)] = STEP["s4"]; c.a[half & (((yy - .5) % 13.3) < .4)] = STEP["s6"]
        ring = half & (r > R - 12); c.a[ring] = STEP["s6"]; c.a[ring & (np.degrees(np.arctan2(cy - yy, xx - cx)) % 9 < .35)] = STEP["s4"]
        if name == "tk_gate":
            c.a[half & (r > R - 15) & (r < R - 12)] = STEP["b3"]; c.a[half & (r > R - 15.6) & (r < R - 15)] = STEP["b2"]
            for dx, rad in ((40, 118), (52, 92)):      # 엇갈린 활: 왼쪽 원과 오른쪽 원이 만나는 뾰족한 문
                a = np.hypot(xx - (cx - dx + 0), yy - cy); b = np.hypot(xx - (cx + dx), yy - cy); m = np.where(xx > cx, a, b); arc = half & (np.abs(m - rad) < 3.2); c.a[arc] = STEP["s6"]; c.a[half & (np.abs(m - rad) < 1.8)] = STEP["b3"]; c.a[half & (m < rad - 3.2) & (m > rad - 4.2)] = STEP["s3"]
            low = (yy > cy) & foot; c.a[low] = STEP["s6"]; edge = foot & (yy > cy + 6 + sag); c.a[edge] = STEP["b3"]; c.a[foot & (yy > cy + 8.2 + sag)] = STEP["b2"]; c.a[foot & (yy < cy + .8)] = STEP["b3"]
            c.text("汐見本通り", cx, cy + 9.6, 13, "r3", None, "go", bold=1, gap=2)
        c.drips(6, cy, w - 12, 50, 8); [c.shift(c.d.uniform(24, w - 24), c.d.uniform(50, cy - 30), .5, c.d.uniform(8, 40), -1) for _ in range(34)]; c.save(name, .5)
    for ch in "SHIOMNDR":      # 반달 위에 세운 글자
        c = Canvas(15, 17, None, 7640 + ord(ch)); c.text(ch, 7.4, 8.4, 17, "r3", None, "go", bold=1, under="r1"); c.save("tk_l_" + ch, .3)


IRON = {"umbrella": ("照降屋", "創業明治"), "taiyaki": ("たい焼", "みなと"), "ramen": ("満天丸", "中華そば"), "tailor": ("はなむら", "洋服店"), "flower": ("花みづき", "生花"), "bag": ("帆影", "鞄店")}
TAGS = {"toy": ("二番街", "ブリキ堂"), "drug": ("二番街", "葛葉堂"), "book": ("三番街", "蓮根書房"), "record": ("三番街", "夜風"), "tea": ("四番街", "朝凪"), "sake": ("二番街", "潮待酒店"), "clock": ("二番街", "時雨時計"), "candy": ("三番街", "あまやどり"), "shoe": ("四番街", "足音堂")}
BOX = {"fish": ("水無月", "k1", "s6"), "photo": ("柳瀬写真館", "s6", "k1"), "meat": ("夕霜精肉店", "r1", "s6"), "coffee": ("霧屋", "k1", "o5"), "old": ("忘潮堂", "s6", "g1"), "print": ("鉛雨舎", "k1", "s6")}
FLAG = {"beer": ("生ビール", "o4", "w1"), "oden": ("おでん", "r2", "s6"), "sea": ("地魚", "b2", "s6"), "sale": ("朝市", "s6", "r2")}


def hung():
    for i, (k, (a, b)) in enumerate(IRON.items()):      # 어귀: 검은 쇠판에 금빛 글자, 위아래에 고사리 모양 쇠장식
        c = Canvas(30, 30, None, 7650 + i); H, W = c.a.shape; yy, xx = np.mgrid[0:H, 0:W] / 3.; u = np.abs(xx - 15); e = 13.2 - 1.6 * np.cos((yy - 14.5) * .52); m = (u < e) & (yy > 6) & (yy < 23 + 1.6 * np.cos(u * .5)); c.a[m] = STEP["o2"]; inn = (u < e - .9) & (yy > 6.9) & (yy < 22.1 + 1.6 * np.cos(u * .5)); c.a[inn] = STEP["k1"]; c.a[inn & (yy < 7.6)] = STEP["k3"]
        c.text(a, 15, 12.6, 7. if len(a) < 4 else 5.6, "o4", 26, "min", bold=1); c.text(b, 15, 19, 3.8, "o3", 16, "min")
        for s in (-1, 1): c.ring(15 + s * 6, 3.4, 2.4, "k1", None, None, .8); c.ring(15 + s * 4.4, 26.6, 2., "k1", None, None, .8); c.line(15 + s * 8, 5, 15 + s * 13, 1, "k1", None, .8)
        c.rect(14.5, 0, 1, 7, "k1"); c.rect(14.6, 24, .8, 5, "k1"); c.save("tk_iron_" + k, .4)
    for i, (k, (a, b)) in enumerate(TAGS.items()):      # 가운데: 기둥에서 내민 두 칸 표찰
        c = Canvas(27, 13, None, 7660 + i); c.rect(0, 0, 27, 6, "g5"); c.rect(0, 7, 27, 6, "s6"); [(c.rect(0, y, 27, T, "s6"), c.rect(0, y + 5.6, 27, .4, "g2")) for y in (0, 7)]
        c.text(a, 13.5, 3, 4.8, "k1", None, "go"); c.text(b, 13.5, 10, 4.4, "k1", None, "go"); [c.rect(x, 5.6, .8, 2, "s2") for x in (3, 23)]; c.drips(0, 7, 27, 5, 4); c.save("tk_tag_" + k, .4)
    for i, (k, (a, base, ink)) in enumerate(BOX.items()):      # 동쪽: 얇은 불빛 상자
        c = Canvas(34, 12, base, 7670 + i); c.g[:] = 60 if base == "s6" else 18; c.text(a, 17, 6, 6.6 if len(a) < 5 else 5.2, ink, 150 if ink != "k1" and ink != "g1" else None, "go", gap=1); [c.rect(*q, "s4") for q in ((0, 0, 34, .5), (0, 11.5, 34, .5), (0, 0, .5, 12), (33.5, 0, .5, 12))]; c.save("tk_box_" + k, .3)
    for i, (k, (a, base, ink)) in enumerate(FLAG.items()):      # 기둥 천
        c = Canvas(20, 30, base, 7680 + i); lo = f"{base[0]}{int(base[1]) - 1}"; c.rect(0, 23, 20, 7, lo); [c.shift(c.d.uniform(0, 19), c.d.uniform(0, 18), T, c.d.uniform(6, 12), c.d.choice([-1, 1])) for _ in range(30)]
        if k == "beer": c.rect(5, 9, 8, 11, "o5"); c.rect(5, 6.6, 8, 3.4, "s6"); [c.rect(5 + q * 2, 5.8 + q % 2 * .6, 2.2, 1.6, "s6") for q in range(4)]; c.rect(13, 11, 2.4, 1, "s6"); c.rect(14.6, 11, .9, 6, "s6"); c.rect(13, 16, 2.4, 1, "s6"); [c.rect(6.4 + q * 2.4, 11, .7, 8, "o3") for q in range(3)]; c.text(a, 10, 26.4, 4.4, "s6", None, "go")
        else: c.text(a, 10, 11.6, 7.4 if len(a) < 3 else 6.2, ink, None, "min", down=True, gap=-.6, bold=1); [c.rect(3 + q * 3.7, 26 + q % 2, 2.8, .6, ink) for q in range(4)]
        c.rect(0, 0, 20, .8, "s2"); c.rect(0, 29.2, 20, .8, lo); c.save("tk_flag_" + k)
    for n, (a, b, base, ink) in enumerate((("大売出し", "毎月 五のつく日", "s6", "r2"), ("汐見八町めぐり", "しおみ はっちょう めぐり", "b2", "s6"), ("ようこそ 汐見本通り", "八つの町をつなぐ屋根", "s6", "t1"))):      # 길을 가로질러 건 천
        c = Canvas(92, 34, base, 7690 + n); c.rect(0, 26, 92, 8, "o3" if n == 0 else "b3" if n == 1 else "t3"); c.text(a, 46, 12, 11.5 if len(a) < 8 else 8.6, ink, None, "go" if n else "min", bold=1, gap=1); c.text(b, 46, 30, 4.4, "k1" if n == 0 else "s6", None, "go")
        [c.shift(c.d.uniform(0, 90), c.d.uniform(0, 18), T, c.d.uniform(6, 14), -1) for _ in range(50)]; [c.rect(x, .6, 1, 1, "s2") for x in np.arange(3, 92, 12.2)]; c.rect(0, 0, 92, .6, "s3"); c.save(f"tk_drop{n}")
    c = Canvas(20, 38, None, 7695); H, W = c.a.shape; yy, xx = np.mgrid[0:H, 0:W] / 3.; m = (yy < 34) & ((yy > 9) | (np.hypot(xx - 9.8, yy - 9.6) < 9.6)); c.a[m] = STEP["o2"]; inn = (np.abs(xx - 9.8) < 7.8) & (yy < 32) & ((yy > 9.4) | (np.hypot(xx - 9.8, yy - 9.6) < 7.8)); c.a[inn] = STEP["s6"]      # 자전거는 밀고 가라는 판
    for x in (6.6, 13.4): c.ring(x, 12.8, 2.5, "g2", None, None, .6)
    c.line(6.6, 12.8, 9, 8.6, "g2", None, .6); c.line(9, 8.6, 13.4, 12.8, "g2", None, .6); c.line(9, 8.6, 12.6, 8.2, "g2", None, .6); c.line(12.2, 6.6, 13.4, 12.8, "g2", None, .6); c.text("自転車は", 9.8, 19.6, 3.6, "k1", None, "go"); c.text("押して", 9.8, 24, 4.4, "r2", None, "go"); c.text("お通り下さい", 9.8, 28.4, 2.6, "k1", None, "go"); c.rect(1, 34, 17.6, 4, "w1"); c.rect(1, 34, 17.6, .6, "o2"); c.save("tk_push", .4)
    w = 236; c = Canvas(w, 22, "s6", 7696); [c.rect(x, 0, T, 22, "s4") for x in range(0, w, 24)]; c.rect(0, 0, w, 1, "s6"); c.rect(0, 20.4, w, 1.6, "s3"); c.text("汐見本通り 丸屋根町", w / 2, 11, 12, "k2", None, "go", bold=1, gap=4); c.drips(0, 1, w, 40, 10); c.g[c.g == 0] = 14; c.save("tk_east", .5)
    w = 236; c = Canvas(w, 18, "s6", 7697); c.rect(0, 0, w, 5, "t2"); c.rect(0, 5, w, .6, "g5"); c.text("潮風通", w / 2 - 74, 11.2, 9, "t1", None, "go", bold=1); c.text("SHIOKAZE STREET", w / 2 + 22, 11.2, 9, "t1", None, "go", bold=1); c.rect(0, 16.6, w, 1.4, "s3"); c.drips(0, 5, w, 36, 8); c.g[c.g == 0] = 20; c.save("tk_mid", .5)
    c = Canvas(12, 15, None, 7698); H, W = c.a.shape; yy, xx = np.mgrid[0:H, 0:W] / 3.; e = 5.4 * np.sqrt(np.clip(1 - ((yy - 7.4) / 7.) ** 2, 0, 1)); m = (np.abs(xx - 5.8) < e) & (yy > 1.6) & (yy < 13.4); c.a[m] = STEP["o4"]; c.g[m] = 150; c.a[m & ((yy % 1.7) < .35)] = STEP["o3"]; c.a[m & (np.abs(xx - 5.8) < e * .5) & (yy > 4) & (yy < 11)] = STEP["o5"]; [c.rect(3.4, y, 4.8, 1.2, "k1") for y in (.8, 13)]; c.save("tk_lantern", .3)


def plaza():
    """둥근 광장 바닥: 빛살로 나눈 돌판과 가운데의 물결 고리"""
    from own.lanes import soak
    n = 230; c = Canvas(n, n, None, 7699, 2); H, W = c.a.shape; yy, xx = np.mgrid[0:H, 0:W] / c.s; r = np.hypot(xx - n / 2, yy - n / 2); a = np.degrees(np.arctan2(yy - n / 2, xx - n / 2)) % 360
    disc = r < n / 2 - 1; c.a[disc] = STEP["s2"]; w = ((a // 15).astype(int) + (r // 26).astype(int)) % 2 == 0; c.a[disc & w] = STEP["s3"]
    for q, k in ((26, "s4"), (52, "t1"), (54, "s4"), (78, "s4"), (104, "s4"), (107, "s1")): c.a[disc & (np.abs(r - q) < (.8 if q not in (52, 107) else 1.8))] = STEP[k]
    c.a[disc & (np.minimum(a % 15, 15 - a % 15) * r * .01745 < .45) & (r > 26)] = STEP["s1"]; wave = 14 + 3 * np.sin(np.radians(a * 8)); c.a[r < 25] = STEP["s2"]; c.a[np.abs(r - wave) < 1.3] = STEP["s5"]; c.a[r < 5] = STEP["t2"]; c.a[np.abs(r - 5) < .7] = STEP["s4"]
    c.a[(r > 80) & (r < 102) & ((a // 45).astype(int) % 2 == 0) & w] = STEP["w3"]
    c.specks(4, 4, n - 8, n - 8, 700); c.save("tk_plaza", .8); soak(c, "tk_plaza", 120, 14, 5)[1]()


GUIDES = {"mid_w": ("汐見本通り", "中央"), "mid_e": ("中央", "汐見本通り"), "alley_w": ("↖ 金魚小路", "石畳小路 ↗"), "alley_e": ("↖ 石畳小路", "金魚小路 ↗"), "yard_w": ("汐見本通り", "ひろば ↗"), "yard_e": ("↖ ひろば", "汐見本通り"), "far_w": ("↖ 写真小路", "東口"), "far_e": ("西口", "写真小路 ↗")}


def one():
    """거리 하나를 한 지붕으로 쭉 덮는 꾸밈: 머리 위 안내판, 어귀 문의 판과 글자, 지붕 바깥"""
    for i, (k, (a, b)) in enumerate(GUIDES.items()):      # 시장이 함께 쓰는 안내판. 어귀의 시계 달린 안내판과 같은 크기와 바탕
        w, h = 206, 26; c = Canvas(w, h, "k2", 7720 + i); c.edge(0, 0, w, h, "s4", "k0", .8); c.rect(3, h - 4.4, w - 6, .8, "b4"); c.rect(3, h - 3.2, w - 6, .5, "b3")
        for t, x in ((a, 46), (b, 160)): c.text(t, x, 11.6, 12.5 if len(t) < 7 else 11.5, "s6", 200, "go")
        H, W = c.a.shape; yy, xx = np.mgrid[0:H, 0:W] / 3.; r = np.hypot(xx - 103, yy - 12.6); c.a[r < 11] = STEP["s6"]; c.g[r < 11] = 90; c.a[(r < 10.2) & (r > 8.6)] = STEP["b3"]; c.text("汐", 103, 12.6, 12, "r3", None, "min", bold=1)
        c.drips(2, 1, w - 4, 16, 5); c.save("tk_guide_" + k, .3)
    c = Canvas(64, 32, "s6", 7740); c.rect(0, 0, 64, .4, "s4"); c.rect(0, .4, 64, .4, "s6"); c.rect(0, 16, 64, .4, "s4"); c.rect(0, 0, .4, 32, "s4"); c.rect(32, 0, .4, 32, "s4"); stain(c, 64, 32, 9, 14); c.specks(0, 0, 64, 32, 14); c.save("tk_panel", .35)      # 어귀 문의 흰 판
    c = Canvas(64, 14, "s5", 7741); [c.rect(x, 0, .8, 14, "s6") for x in range(0, 64, 16)]; c.g[:] = 120; c.fade(0, 9, 64, 5, -1, 0., .6); c.save("tk_slit", .3)      # 판 사이로 빛이 드는 유리 띠
    c = Canvas(20, 128, "s5", 7742); [c.rect(x, y, 1.5, 1.5, c.d.choice(["s4", "s5", "s5", "s6", "b5"])) for y in np.arange(0, 128, 2) for x in np.arange(0, 20, 2)]; [(c.rect(x + q % 2 * 5 - .5, y, 2.5, .6, "b3"), c.rect(x + q % 2 * 5 + .5, y - 1, .6, 2.6, "b3")) for q, y in enumerate(range(5, 128, 9)) for x in (3, 13)]; c.save("tk_star", .4)      # 별무늬 타일 기둥
    c = Canvas(118, 30, "b2", 7743); d = c.d      # 바깥에서 본 푸른 골판. 칸마다 하늘이 다르게 비친다
    for i in range(4):
        x = i * 29.6; c.rect(x, 0, 29.6, 30, d.choice(["b2", "b2", "b3"])); u = d.uniform(5, 14); c.rect(x + u, 0, d.uniform(3, 7), 30, "b3"); c.rect(x + u + 8, 0, 1.2, 30, "b4")
        c.rect(x, 0, .9, 30, "s3"); c.rect(x + .9, 0, .4, 30, "b0")
    c.save("tk_outer", .5)
    c = Canvas(64, 24, None, 7744); [c.rect(0, y, 64, .7, "s3") for y in np.arange(0, 24, 1.6)]; [c.rect(x, 0, .6, 24, "s2") for x in np.arange(0, 64, 3)]; [c.rect(0, y, 64, 1, "s4") for y in (0, 23)]; c.save("tk_grate", .4)      # 점검 통로의 철망 바닥
    for ch in "SHIOMNDR":
        c = Canvas(15, 17, None, 7640 + ord(ch)); c.text(ch, 7.4, 8.4, 17, "p1", None, "min", bold=2, under="p0"); c.save("tk_l_" + ch, .3)
    for n, ch in enumerate("汐見本通り"):
        c = Canvas(15, 15, None, 7745 + n); c.text(ch, 7.4, 7.4, 12.5, "p1", None, "go", bold=1, under="p0"); c.save(f"tk_n{n}", .3)
    c = Canvas(8, 170, "s5", 7753); d = c.d      # 기둥 몸통: 가운데가 옴폭한 철판, 모서리 닳은 자리와 이음의 녹
    c.rect(0, 0, .8, 170, "s6"); c.rect(7.2, 0, .8, 170, "s4"); c.rect(2.2, 0, 3.6, 170, "s4"); c.rect(2.2, 0, .5, 170, "s3"); c.rect(5.4, 0, .5, 170, "s6")
    for y in (28, 74, 120): c.rect(0, y, 8, .5, "s2"); c.rect(0, y + .5, 8, .5, "s6"); [c.rect(d.uniform(0, 7), y + .8, d.uniform(.5, 1.4), d.uniform(1, 6), "o1") for _ in range(3)]
    for _ in range(16): c.rect(d.choice([0, 0, 6.8]) + d.uniform(0, .8), d.uniform(90, 168), d.uniform(.4, 1.2), d.uniform(.6, 3), d.choice(["w4", "s2", "o1"]))
    c.fade(0, 140, 8, 30, -1, 0., .7); c.save("tk_shaft", .5)
    c = Canvas(14, 5, "s3", 7754); c.edge(0, 0, 14, 5, "s5", "s1", .6); [c.rect(x, 1.8, 1.4, 1.4, "s1") or c.rect(x, 1.8, .7, .5, "s6") for x in (2, 10.4)]; c.rect(11, 3.4, 1.4, 1.6, "o1"); c.save("tk_collar")      # 볼트로 조인 띠쇠
    c = Canvas(14, 5, "s4", 7755); c.rect(0, 0, 14, .8, "s6"); c.rect(0, 4, 14, 1, "s2"); c.save("tk_mold")
    c = Canvas(16, 5, "s2", 7756); c.edge(0, 0, 16, 5, "s4", "k2", .6); c.specks(0, 0, 16, 5, 9); c.fade(0, 2, 16, 3, -1, 0., 1.); c.save("tk_plinth")
    c = Canvas(9, 18, "r3", 7757); c.edge(0, 0, 9, 18, "r4", "r1", .6); c.rect(1.6, 2, 5.8, 10, "k1"); c.rect(3, 4.4, 3, 7.2, "r2"); c.rect(3.4, 3, 2.2, 1.6, "s4"); c.rect(3.4, 5, .6, 6, "r4"); c.text("消火器", 4.5, 15, 2.6, "s6", None, "go"); c.save("tk_fire")
    c = Canvas(9, 7, "s4", 7758); c.edge(0, 0, 9, 7, "s6", "s2", .5); [c.rect(1.2, y, 6.6, .5, "k1") for y in np.arange(1.3, 6, 1)]; c.save("tk_horn")
    for n, t in enumerate("一二三四五六七八"):      # 기둥 번호판. 시장이 함께 쓰는 표시라 안내판과 같은 바탕이다
        c = Canvas(8, 14, "k2", 7760 + n); c.edge(0, 0, 8, 14, "s4", "k0", .5); c.ring(3.8, 3.6, 2.3, "b3", "s6"); c.rect(3.2, 2.4, 1.2, 2.4, "r3"); c.text(t, 3.9, 9.6, 5., "s6", 60, "go"); c.save(f"tk_num{n}", .3)
    for n, (a, b, k, i) in enumerate((("よるの市", "第二土曜", "b1", "o5"), ("迷い猫", "さがしています", "s6", "k1"), ("のど自慢", "出場者募集", "o4", "r1"))):      # 기둥에 붙은 벽보
        c = Canvas(9, 13, k, 7770 + n); c.text(a, 4.5, 3.4, 2.4 if len(a) > 3 else 2.8, i, None, "go"); c.rect(1.6, 5.4, 5.8, 4.2, {"b1": "b3", "s6": "w4", "o4": "r3"}[k]); c.rect(3.2, 6.2, 2.4, 2.6, i); c.text(b, 4.5, 11.2, 1.8, i, None, "go"); [c.rect(x, 0, 1.4, .8, "s4") for x in (0, 7.6)]; c.save(f"tk_bill{n}")
    c = Canvas(9, 40, "s3", 7752); [c.rect(x + (0 if int(y / 2) % 2 else -1), y, 2.6, 1.6, c.d.choice(["s2", "s3", "s3", "s4", "b2"])) for y in np.arange(0, 40, 2) for x in np.arange(0, 10, 3)]; c.rect(0, 0, 9, .8, "s5"); c.save("tk_mosaic")


HUSH["tk_panel"] = HUSH["tk_star"] = (.2, .84, .95)


def draw(): roofs(); gate(); hung(); plaza(); one()
