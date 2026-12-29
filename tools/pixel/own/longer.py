"""촬영용으로 늘린 거리(game/pixel/Longer.gd)의 간판. 있는 가게를 한 번 더 세우면서 이름만 바꿔 단다. 이름은 모두 지어냈다.
ln_원래그림이름 이 가게 이름판, mo_v_ln_번호 가 기둥의 세로 간판이다. 이름판의 크기는 원래 것과 같아야 한다."""
from brush import Canvas, HUSH
from ramen import T

# 원래 그림: 가로, 세로, 바탕, 글자색, 테, 작은 글, 큰 글
NAMES = {"om_name": (86, 16, "w2", "o5", "w5", "文具", "ことり堂"), "kp_name": (78, 18, "b1", "s6", "s4", "化粧品", "白百合"), "ch_name": (46, 13, "g1", "s6", "w5", "海苔", "磯千鳥"),
         "ys_name": (112, 20, "b0", "o4", "o2", "寝具", "星月夜"), "rc_name": (84, 17, None, "s6", None, "手芸", "糸車"), "bk_name": (96, 15, "s5", "k1", "w4", "額縁", "木洩日堂"),
         "gm_name": (118, 17, "r1", "o5", "o3", "洋食", "ともしび亭"), "gt_name": (62, 15, "k2", "o4", "w4", "金物", "槌音"), "sk_name": (110, 21, "w1", "o4", "w4", "味噌", "汐風醤油"),
         "ck_name": (84, 13, None, "o4", None, "眼鏡", "遠見堂"), "kb_name": (122, 15, "t1", "s6", "o2", "洋品", "渡鳥屋"), "yt_name": (66, 15, "r1", "s6", "w4", "うどん", "白波"),
         "wd_name": (100, 22, "s5", "b0", "w4", "陶器", "土筆窯"), "dg_name": (112, 22, "t1", "s6", "w4", "乾物", "ひなた屋"), "kg_name": (66, 17, "b1", "s6", "s4", "花器", "水鏡"), "fs_name": (112, 19, "s6", "r2", "r2", "惣菜", "瀬音屋"), "kr_name": (44, 13, "r1", "o5", "w4", "切手", "鳩舎")}
VERT = [("文具ことり堂", 14, "t2", "s6", "s5", 0), ("洋食ともしび亭", 14, "r1", "o5", "o3", 80), ("眼鏡遠見堂", 15, "s6", "b1", "k2", 90), ("味噌醤油汐風", 14, "w1", "o4", "w4", 0), ("白百合", 15, "p0", "s6", "s5", 0), ("うどん白波", 15, "s6", "r2", "r2", 90),
        ("寝具星月夜", 15, "b1", "o5", "s4", 0), ("洋品渡鳥屋", 14, "o4", "w1", "w3", 0), ("手芸糸車", 15, "v1", "s6", "s5", 0), ("陶器土筆窯", 14, "g1", "s6", "w4", 0), ("額縁木洩日堂", 14, "k2", "o4", "o2", 0), ("乾物ひなた屋", 14, "r2", "s6", "o3", 0)]


def draw():
    for i, (n, (w, h, base, ink, rim, small, big)) in enumerate(NAMES.items()):
        HUSH["ln_" + n] = (.35, .85, .95); c = Canvas(w, h, base, 8000 + i); d = c.d
        if base:
            for _ in range(w * h // 26): x, y = d.uniform(0, w - 4), d.uniform(1, h - 1); c.shift(x, y, d.uniform(3, 16), T, d.choice([-1, -1, 1]))
            c.edge(0, 0, w, h, rim, "k0", T * 3)
        size = min(h * .66, (w * .66) / (len(big) * 1.22)); left = w * .30; step = (w * .95 - left) / len(big)
        c.text(small, w * .15, h / 2, min(h * .36, w * .24 / len(small)), ink, None, "min", under=None if base else "k1")
        for k, q in enumerate(big): c.text(q, left + step * (k + .5), h / 2, size, ink, None, "min", bold=1, under="k1" if not base else None)
        if base: c.drips(1, 1, w - 2, 8, h * .6)
        c.save("ln_" + n)
    for i, (words, w, base, ink, rim, glow) in enumerate(VERT):
        size = 9.4 if len(words) < 5 else 8.2 if len(words) < 6 else 7.2; h = len(words) * (size + 1.1) + 6; c = Canvas(w, h, base, 8040 + i); c.rect(0, 0, w, h, base, glow or None)
        c.text(words, w / 2, h / 2, size, ink, None, "go", down=True, gap=-.9, bold=1)
        if glow: c.g[c.g == 0] = glow // 3
        for a in ((0, 0, w, .8), (0, h - .8, w, .8), (0, 0, .8, h), (w - .8, 0, .8, h)): c.rect(*a, rim)
        c.fade(1, h - 9, w - 2, 8, -1, 0., .5); c.drips(1, .8, w - 2, 7, 12); c.specks(1, 1, w - 2, h - 2, 12); c.save(f"mo_v_ln_{i}", .5)
    c = Canvas(18, 30, "k2", 8060); c.edge(0, 0, 18, 30, "s2", "k0", T * 2)      # 네거리의 보행 신호등: 위는 꺼진 빨강, 아래는 켜진 초록
    c.rect(3, 3, 12, 11, "r0"); c.rect(3, 16, 12, 11, "t1", 60)
    for y, k, g in ((3, "r1", 0), (16, "t5", 230)): c.rect(8, y + 1.4, 2, 2, k, g); c.rect(7, y + 4, 4, 3.4, k, g); c.rect(6.6, y + 7.4, 1.6, 2.6, k, g); c.rect(9.8, y + 7.4, 1.6, 2.6, k, g)
    c.save("ln_walk")
