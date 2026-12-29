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
    for name, k, hi, lo, g in (("tk_white", "s5", "s6", "s4", 26), ("tk_white2", "s5", "s5", "s5", 22), ("tk_kiwi", "g5", "s6", "g4", 6), ("tk_truss", "s2", "s4", "s1", 0), ("tk_blue", "b3", "b4", "b2", 0), ("tk_iron", "k1", "k3", "k0", 0)):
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


HANG = {"umbrella": "照降屋", "taiyaki": "たい焼みなと", "ramen": "満天丸", "tailor": "はなむら洋服店", "flower": "花みづき", "bag": "帆影鞄店", "arcade": "ゲーム撞球", "toy": "ブリキ堂", "drug": "葛葉堂", "barber": "理容しおかぜ", "book": "蓮根書房", "record": "レコード夜風", "tea": "喫茶 朝凪",
        "sake": "潮待酒店", "clock": "時雨時計店", "oden": "おでん夜汐", "candy": "あまやどり", "skewer": "串焼 炭火", "shoe": "足音堂", "coffee": "霧屋", "fish": "金魚 水無月", "photo": "柳瀬写真館", "meat": "夕霜精肉店", "old": "骨董 忘潮堂", "print": "活版 鉛雨舎", "blank": ""}
INKS = ("k1", "r3", "b2", "k1", "g2", "k1", "t1")


def one():
    """거리 하나를 한 지붕으로 쭉 덮는 꾸밈: 갓등 밑에 매단 방패 모양 간판, 벽돌 무늬 타일 바닥"""
    from own.lanes import soak
    for i, (k, a) in enumerate(HANG.items()):
        c = Canvas(33, 17, None, 7720 + i); H, W = c.a.shape; yy, xx = np.mgrid[0:H, 0:W] / 3.; u = np.abs(xx - 16.4); e = 15.8 - np.clip(yy - 9, 0, 9) * .42; low = 16.4 - 2.4 * (u / 14) ** 2.4; m = (u < e) & (yy < low)
        c.a[m] = STEP["s3"]; inn = (u < e - 1) & (yy > .9) & (yy < low - 1); c.a[inn] = STEP["s6" if a else "b4"]; c.g[inn] = 74 if a else 88; c.a[inn & (yy < 1.4)] = STEP["s4"]
        if a: c.text(a, 16.4, 7.6, {3: 7.4, 4: 6.4, 5: 5.4, 6: 4.9}.get(len(a), 4.3), INKS[i % 7], None, "min" if i % 3 == 0 else "go")
        c.drips(3, 1, 27, 5, 4); c.save("tk_h_" + k, .3)
    c = Canvas(35, 6, "s3", 7750); c.rect(0, 0, 35, 1, "s5"); c.rect(0, 1, 35, .6, "s4"); c.rect(0, 4.6, 35, 1.4, "s2"); c.specks(0, 0, 35, 6, 12); c.save("tk_hood")
    w, h = 256, 236; c = Canvas(w, h, "s3", 7751, 2); d = c.d; y = 0; n = 0      # 벽돌 무늬 타일. 옅은 베이지와 잿빛, 길 북쪽 절반에는 하늘빛 띠와 황토 줄
    while y < h:
        x = -(n % 2) * 4
        band = y < 118 and n % 9 in (2, 3); thin = y < 118 and n % 9 == 6
        while x < w:
            long = 8; far = 96 + 40 * ((n // 9) % 2)
            k = d.choices(["s5", "s4", "w6", "s3", "w5"], [36, 24, 26, 9, 5])[0]
            if band and x % 256 < far + 70: k = d.choice(["b4", "b4", "b4", "b5", "b3"])
            if thin and x % 256 > 40: k = d.choice(["o3", "o3", "w5"])
            c.rect(x, y, long - .5, 3.5, k); c.rect(x, y, long - .5, .5, f"{k[0]}{int(k[1]) + 1}")
            if d.random() < .10: c.shift(x + d.uniform(0, 5), y + .5, d.uniform(1, 3), 2.5, -1)
            x += long
        y += 4; n += 1
    for u, v in ((70, 150),):      # 맨홀
        q = np.mgrid[0:c.a.shape[0], 0:c.a.shape[1]] / c.s; r = np.hypot(q[1] - u, q[0] - v); c.a[r < 10] = STEP["s1"]; c.a[(r < 9) & (((q[1] // 2) + (q[0] // 2)) % 2 == 0)] = STEP["s3"]; c.a[(r < 10) & (r > 9.2)] = STEP["k1"]
    for _ in range(26): c.shift(d.uniform(0, w - 20), d.uniform(0, h - 12), d.uniform(3, 18), d.uniform(2, 9), -1)
    c.specks(0, 0, w, h, 500); c.fade(0, 0, w, 12, -1, 1, 0); c.fade(0, h - 12, w, 12, -1, 0, 1); c.save("tk_tile", .9); soak(c, "tk_tile", 84, 0, 21)[1]()
    c = Canvas(9, 40, "s3", 7752); [c.rect(x + (0 if int(y / 2) % 2 else -1), y, 2.6, 1.6, c.d.choice(["s2", "s3", "s3", "s4", "b2"])) for y in np.arange(0, 40, 2) for x in np.arange(0, 10, 3)]; c.rect(0, 0, 9, .8, "s5"); c.save("tk_mosaic")


HUSH["tk_tile"] = (.12, .98, .95)


def draw(): one(); roofs(); gate(); hung(); plaza()
