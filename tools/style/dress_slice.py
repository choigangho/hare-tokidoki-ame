# 한 골목 끝까지 다듬기(시험 구역): 길가 축대·담, 집 겉면 잔짐, 인입선, 풀.
# build_town9_detail.py 가 exec 로 읽음(같은 전역 공유). 여기서 쓰는 난수는 R 상태를 저장했다 되돌려
# 시험 구역 밖 마을 모양(집 색·변형)이 바뀌지 않게 함.
SLICE = HAND.get("slice_box", [33, 67, 70, 125])
POLES = []        # 전봇대 완금 끝 점(시험 구역 안)
DROPS = []        # 집 처마 밑 인입선 붙는 점


def in_slice(x, z, pad=0.0):
    return SLICE[0] - pad <= x <= SLICE[1] + pad and SLICE[2] - pad <= z <= SLICE[3] + pad


class keepR:   # with keepR(): ... → R 상태 보존
    def __enter__(s): s.st = R.getstate()
    def __exit__(s, *a): R.setstate(s.st)


# ------------------------------------------------------------------ 집 겉면
def hood(f, u, y_top, w):
    """창 위 작은 차양(함석): 벽에서 45 cm 나오고 기움."""
    box("tin", f.P(u, y_top + 0.12, 0.24), (w + 0.25, 0.03, 0.48), f.r @ Matrix.Rotation(-0.3, 3, 'X'), tint(0.06))
    for su in (-1, 1):
        box("metal_light", f.P(u + su * (w / 2 + 0.1), y_top + 0.02, 0.22), (0.025, 0.2, 0.42), f.r)


def win_front(f, u, yc, w, h, old):
    """벽 겉에 붙인 창: 어두운 안쪽판 → 유리 → 튀어나온 틀(벽 뒤로 숨지 않게)."""
    box("interior", f.P(u, yc, 0.003), (w, h, 0.006), f.r)
    box("glass", f.P(u, yc, 0.013), (w - 0.02, h - 0.02, 0.004), f.r)
    fm = "wood_dark" if old else "metal_light"; t = 0.05 if old else 0.04
    box(fm, f.P(u, yc + h / 2 + t / 2, 0.03), (w + 2 * t, t, 0.06), f.r)
    box(fm, f.P(u, yc - h / 2 - t / 2, 0.03), (w + 2 * t, t, 0.06), f.r)
    for sx in (-1, 1):
        box(fm, f.P(u + sx * (w / 2 + t / 2), yc, 0.03), (t, h, 0.06), f.r)
    box(fm, f.P(u, yc, 0.02), (0.03, h, 0.03), f.r)   # 미서기 가운데 살
    if old:
        for yy in (-h / 6, h / 6): box(fm, f.P(u, yc + yy, 0.018), (w, 0.02, 0.02), f.r)


def window_plus(f, u, yc, w, h):
    """벽 겉에 붙는 창의 깊이감: 커튼·창턱·두꺼운 틀 그림자."""
    cur = R.choice([(0.92, 0.9, 0.82), (0.75, 0.8, 0.85), (0.85, 0.75, 0.6), (0.95, 0.95, 0.95)])
    if R.random() < 0.7:   # 한쪽으로 몰린 커튼
        cw = w * R.uniform(0.25, 0.5); su = R.choice([-1, 1])
        box("cloth", f.P(u + su * (w / 2 - cw / 2 - 0.03), yc, 0.008), (cw, h - 0.08, 0.008), f.r, cur)
    box("concrete", f.P(u, yc - h / 2 - 0.08, 0.06), (w + 0.2, 0.05, 0.14), f.r, tint(0.05, -0.05))   # 창턱
    if R.random() < 0.25:  # 방범 창살
        for k in range(int(w / 0.12) + 1):
            box("metal_fine", f.P(u - w / 2 + k * w / int(w / 0.12), yc, 0.09), (0.015, h, 0.015), f.r)
        for dy in (-h / 2 + 0.05, h / 2 - 0.05):
            box("metal_fine", f.P(u, yc + dy, 0.09), (w + 0.04, 0.025, 0.03), f.r)


def wall_pipes(f, y0, yb, hgt):
    """가스관·수도관: 바닥에서 올라와 꺾여 벽 따라감 + 계량기 상자."""
    u = R.uniform(-f.L / 2 + 0.5, f.L / 2 - 0.5)
    col = R.choice([(0.85, 0.78, 0.35), (0.75, 0.75, 0.72), (0.6, 0.62, 0.6)])
    yt = yb + R.uniform(0.9, 2.2)
    cyl("metal_light", f.P(u, y0 - 0.1, 0.06), (0, 1, 0), yt - y0 + 0.1, 0.022, n=8, col=col)
    L = R.uniform(0.8, 2.0) * R.choice([-1, 1])
    a = Vector(f.P(u, yt, 0.06)); b = Vector(f.P(u + L, yt, 0.06))
    cyl("metal_light", a, b - a, abs(L), 0.022, n=8, col=col)
    for k in range(int(abs(L) / 0.6) + 1):   # 관 고정쇠
        p = a.lerp(b, k / max(1, int(abs(L) / 0.6)))
        box("metal_dark", p, (0.04, 0.06, 0.07), f.r)
    if R.random() < 0.7:   # 계량기 상자
        box("metal_light", f.P(u + 0.35 * R.choice([-1, 1]), y0 + R.uniform(0.9, 1.4), 0.07), (0.28, 0.34, 0.12), f.r, (0.9, 0.9, 0.85))
        box("glass", f.P(u, y0 + 1.15, 0.135), (0.14, 0.12, 0.01), f.r)


def ground_clutter(f, y0, du_door):
    """현관 옆·벽 밑: 화분 줄, 양동이, 가스통, 플라스틱 상자, 우산, 빗자루, 스티로폼 화분."""
    us = sorted(R.uniform(-f.L / 2 + 0.3, f.L / 2 - 0.3) for _ in range(R.randint(4, 8)))
    for u in us:
        if abs(u - du_door) < 0.9: continue
        k = R.random(); p = f.P(u, y0, R.uniform(0.2, 0.45))
        if k < 0.3:     # 화분 무리
            for i in range(R.randint(1, 3)):
                q = f.P(u + i * 0.32, y0, R.uniform(0.18, 0.4)); s = R.uniform(0.7, 1.3)
                cyl("pot", q, (0, 1, 0), 0.22 * s, 0.11 * s, 0.14 * s, n=10, col=tint(0.12))
                leafcards("card_leaf", (q[0], y0 + 0.22 * s + 0.15 * s, q[2]), (0.17 * s, 0.17 * s, 0.17 * s), int(60 * s), leafcol((0.6, 0.8, 0.45), 0.35), size=0.07, seed=q[0] * 3 + i)
        elif k < 0.42:  # 양동이
            cyl("plastic", p, (0, 1, 0), 0.28, 0.13, 0.15, n=12, col=R.choice([(0.3, 0.45, 0.8), (0.85, 0.3, 0.25), (0.9, 0.9, 0.85)]))
        elif k < 0.54:  # 프로판 가스통 두 개 + 쇠사슬 자리
            for i in (-0.2, 0.2):
                q = f.P(u + i, y0, 0.22)
                cyl("metal_light", q, (0, 1, 0), 1.1, 0.16, n=12, col=(0.82, 0.84, 0.86))
                cyl("metal_dark", (q[0], q[1] + 1.1, q[2]), (0, 1, 0), 0.12, 0.08, 0.06, n=8)
            box("metal_dark", f.P(u, y0 + 0.75, 0.05), (0.7, 0.03, 0.03), f.r)
        elif k < 0.64:  # 플라스틱 상자 쌓기
            yy = y0
            for i in range(R.randint(1, 3)):
                box("plastic", f.P(u, yy + 0.15, 0.3), (0.5, 0.3, 0.35), f.r @ Matrix.Rotation(R.uniform(-0.1, 0.1), 3, 'Y'), R.choice([(0.9, 0.75, 0.2), (0.3, 0.5, 0.75), (0.85, 0.85, 0.85)]))
                yy += 0.3
        elif k < 0.72:  # 스티로폼 상자 텃밭
            box("plastic", f.P(u, y0 + 0.13, 0.3), (0.6, 0.26, 0.38), f.r, (1.6, 1.6, 1.55))
            leafcards("card_leaf", f.P(u, y0 + 0.32, 0.3), (0.28, 0.12, 0.17), 90, leafcol((0.55, 0.78, 0.4), 0.4), size=0.06, seed=u * 7)
        elif k < 0.8:   # 우산·빗자루 기대 놓기
            a = Vector(f.P(u, y0, 0.12)); b = Vector(f.P(u + 0.1, y0 + 0.95, 0.03))
            cyl("metal_dark" if R.random() < 0.5 else "wood", a, b - a, (b - a).length, 0.012, n=6)
            box("cloth" if R.random() < 0.5 else "wood", a.lerp(b, 0.35), (0.09, 0.4, 0.06), f.r, R.choice(CLOTH))
        elif k < 0.88:  # 물 호스 감개
            cyl("plastic", f.P(u, y0 + 0.3, 0.15), (f.t[0], 0, f.t[1]), 0.25, 0.2, n=14, col=(0.35, 0.65, 0.35))
        else:           # 자전거
            bike(f.P(u, y0, 0.6), f.yaw + math.pi / 2)


def yard(F, front, y0, small):
    """집 둘레 마당: 앞은 쓸린 콘크리트, 나머지는 자갈·흙 띠, 뒤·옆 경계에 블록 담(길·남의 집과 안 겹칠 때)."""
    gm = R.choice(["gravel", "gravel", "soil", "conc_broom"])
    for f in F:
        dep = 1.4 if f is front else R.uniform(0.8, 1.3)
        m = "conc_broom" if f is front else gm
        ok = all(road_dist(*f.P(u, 0, dep)[0::2]) > 0.1 and not in_bldg(*f.P(u, 0, dep)[0::2]) for u in (-f.L / 2, 0, f.L / 2))
        if not ok: dep = 0.5
        box(m, f.P(0, y0 - 0.24, dep / 2), (f.L + 0.02, 0.5, dep), f.r, tint(0.05))
        if f is front or small or R.random() < 0.35: continue
        q = [f.P(u, 0, dep + 0.15)[0::2] for u in np.linspace(-f.L / 2 - 1.0, f.L / 2 + 1.0, 7)]
        if any(road_dist(*p) < 0.4 or in_bldg(*p, 0.3) for p in q): continue
        hh = R.choice([0.8, 1.0, 1.2, 1.4])
        box(R.choice(["block", "block", "split_block"]), f.P(0, y0 + hh / 2 - 0.3, dep + 0.15), (f.L + 2.0, hh + 0.3, 0.12), f.r, tint(0.05))
        box("stone_cut", f.P(0, y0 + hh + 0.03, dep + 0.15), (f.L + 2.04, 0.06, 0.15), f.r, tint(0.04))
        if R.random() < 0.5:   # 담 너머로 넘치는 덤불
            c = f.P(R.uniform(-f.L / 3, f.L / 3), y0 + hh + 0.2, dep - 0.2)
            leafcards("card_leaf", c, (R.uniform(0.4, 0.9), 0.4, 0.35), 90, leafcol((0.45, 0.6, 0.32), 0.3), size=0.08, seed=c[0])


def jp_wall(F, front, y0, yb, fh, floors, du_door, small, old):
    """일본 집 벽 밑동·뼈대: 기초 환기구, 腰板(아래 90 cm 판 + 물끊기 띠), 真壁(드러난 기둥·보)."""
    wall = globals().get("WALL", "plaster"); pm = ALIAS.get("plaster", "plaster"); kind = globals().get("KIND", "house")
    arai = yb - y0 > 0.25 and not small and R.random() < (0.35 if old else 0.15)
    if arai:                                                           # 洗い出し 기초 마감(자갈 드러낸 면)
        for f in F:
            box("araidashi", f.P(0, (y0 + yb) / 2 - 0.05, 0.045), (f.L + 0.1, yb - y0 + 0.1, 0.02), f.r)
    if yb - y0 > 0.3 and not arai:                                     # 기초 환기 쇠살창(약 3 m 마다)
        for f in F:
            for u in np.arange(-f.L / 2 + 1.0, f.L / 2 - 0.5, 2.7):
                if f is front and abs(u - du_door) < 1.0: continue
                box("metal_dark", f.P(float(u), y0 + (yb - y0) * 0.55, 0.035), (0.36, 0.13, 0.012), f.r, (0.35, 0.35, 0.33))
                for j in range(5): box("metal_fine_dark", f.P(float(u) - 0.14 + j * 0.07, y0 + (yb - y0) * 0.55, 0.043), (0.015, 0.12, 0.01), f.r, (0.25, 0.25, 0.24))
    if wall != "plaster" or small or globals().get("LOWER"): return
    if kind in ("kura", "naya", "warehouse", "honjin") or (old and R.random() < 0.1):   # なまこ壁 허리(검은 평기와 + 흰 줄눈)
        hh = 0.9                                                       # 창 아래 끝(0.95)보다 낮게
        for f in F:
            spans = [(-f.L / 2, f.L / 2)]
            if f is front and du_door != 99: spans = [(-f.L / 2, du_door - 0.85), (du_door + 0.85, f.L / 2)]
            elif f is front: continue
            for (a_, b_) in spans:
                if b_ - a_ < 0.3: continue
                box("namako", f.P((a_ + b_) / 2, yb + hh / 2, 0.014), (b_ - a_, hh, 0.026), f.r)
                box("shikkui", f.P((a_ + b_) / 2, yb + hh + 0.025, 0.025), (b_ - a_, 0.05, 0.05), f.r)
        return
    earth = pm in ("lithin", "lithin_grey", "juraku", "shikkui", "plaster", "plaster_old", "plaster_old3", "plaster_2")
    if earth and (old or R.random() < 0.4):                             # 腰板 + 水切り
        km = R.choice(["shitami", "shitami", "yakisugi"])
        for f in F:
            spans = [(-f.L / 2, f.L / 2)]
            if f is front:
                if du_door == 99: continue
                spans = [(-f.L / 2, du_door - 0.85), (du_door + 0.85, f.L / 2)]
            for (a_, b_) in spans:
                if b_ - a_ < 0.2: continue
                box(km, f.P((a_ + b_) / 2, yb + 0.45, 0.012), (b_ - a_, 0.9, 0.022), f.r)
                box("metal_light", f.P((a_ + b_) / 2, yb + 0.915, 0.03), (b_ - a_, 0.03, 0.05), f.r, (0.75, 0.74, 0.7))
    if pm in ("juraku", "shikkui") or (old and earth):                  # 真壁: 기둥 1.82 m 간격 + 층 보
        for f in F:
            n = max(1, int(round(f.L / 1.82)))
            for i in range(n + 1):
                u = -f.L / 2 + f.L * i / n
                if f is front and abs(u - du_door) < 0.85 and 0 < i < n: continue
                box("wood_dark", f.P(u, yb + floors * fh / 2, 0.015), (0.11, floors * fh, 0.03), f.r, tint(0.05))
            for k in range(1, floors + 1):
                box("wood_dark", f.P(0, yb + k * fh - 0.12, 0.015), (f.L + 0.02, 0.18, 0.03), f.r, tint(0.05))


def dress_house(F, front, y0, yb, hgt, floors, fh, du_door, small, old, lite=False, wins=True):
    with keepR():
        yard(F, front, y0, small)
        jp_wall(F, front, y0, yb, fh, floors, du_door, small, old)
        for f in F:
            if R.random() < (0.3 if lite else 0.6): wall_pipes(f, y0, yb, hgt)
        if not lite or R.random() < 0.55: ground_clutter(front, y0, du_door)
        side = R.choice([f for f in F if f is not front])
        if not small and not lite and R.random() < 0.8: ground_clutter(side, y0, 99)
        for f in (F if wins else []):   # 창 둘레: 차양·커튼·창턱(창 위치는 _house 와 같은 규칙으로 다시 계산하지 않고 층마다 고르게)
            n = max(1, int(f.L / 2.4))
            for k in range(floors):
                for i in range(n):
                    if R.random() < 0.2: continue
                    u = -f.L / 2 + f.L * (i + 0.5) / n
                    if f is front and k == 0 and abs(u - du_door) < 1.2: continue
                    if f is front and k == 0 and du_door == 99: continue   # 가게 앞·아파트 복도
                    if in_bldg(*f.P(u, 0, 0.5)[0::2]): continue            # 옆집이 붙은 벽엔 창 없음
                    w = min(1.2, f.L - 0.6)
                    win_front(f, u, yb + k * fh + 1.45, w, 1.0, old)
                    window_plus(f, u, yb + k * fh + 1.45, w, 1.0)
                    if R.random() < 0.55: hood(f, u, yb + k * fh + 1.45 + 0.5, w)
        if R.random() < 0.18:   # 벽보 한 장(옆벽 눈높이)
            f = R.choice([g for g in F if g is not front] or F)
            if f.L > 1.2: decal("poster", f.P(R.uniform(-f.L / 2 + 0.4, f.L / 2 - 0.4), y0 + R.uniform(1.25, 1.6), 0.02), 0.4, 0.566, f.r @ Matrix.Rotation(R.uniform(-0.04, 0.04), 3, 'Z'))
        if not small:   # 처마 밑 인입선 붙는 점 + 애자
            f = front
            p = f.P(f.L / 2 - 0.4, yb + hgt - 0.35, 0.1)
            box("metal_dark", p, (0.12, 0.06, 0.12), f.r)
            DROPS.append(Vector(p))
        if not small and R.random() < (0.2 if lite else 0.5):   # 덧붙인 함석 창고(옆면)
            f = side; d = R.uniform(1.0, 1.6); w = min(f.L - 0.4, R.uniform(1.6, 3.0)); u = R.uniform(-f.L / 2 + w / 2, f.L / 2 - w / 2)
            hh = 2.0
            for su in (-1, 1):
                box("wood", f.P(u + su * w / 2, y0 + hh / 2, d / 2), (0.03, hh, d), f.r, tint(0.08))
            box("wood", f.P(u, y0 + hh / 2, d), (w, hh, 0.03), f.r, tint(0.08))
            box("wood_dark", f.P(u + w * 0.2, y0 + 0.9, d + 0.02), (0.75, 1.8, 0.02), f.r)   # 창고 문
            box("metal_dark", f.P(u + w * 0.2 - 0.3, y0 + 0.95, d + 0.04), (0.03, 0.12, 0.03), f.r)
            box("tin", f.P(u, y0 + hh + 0.12, d / 2), (w + 0.2, 0.03, d + 0.25), f.r @ Matrix.Rotation(-0.12, 3, 'X'), tint(0.08))


# ------------------------------------------------------------------ 길가: 깎은 쪽 축대, 평지 쪽 담
def _road_y(rd, s, cs, x, z):
    if rd.get("h"): return float(np.interp(s, cs, rd["h"]))
    return hg(x, z)


def merge_seg(seg, n=4):
    out = []
    for i in range(0, len(seg), n):
        ch = seg[i:i + n]
        out.append((ch[0][0], ch[-1][1], min(c[2] for c in ch), max(c[3] for c in ch)))
    return out


def conc_wall(run, side):
    """콘크리트 옹벽: 2 m 판 + 줄눈 + 물빠짐 구멍 + 아래 물때 + 위 넘치는 풀."""
    for (a, b, y0, top) in run:
        d = b - a; L = float(np.linalg.norm(d)); t = d / L; m_ = (a + b) / 2; rr = rot(yaw_of(t[0], t[1]))
        n = np.array([-t[1], t[0]]) * side   # 길 쪽
        box("concrete", (float(m_[0]), (y0 + top) / 2, float(m_[1])), (L + 0.01, top - y0, 0.3), rr @ Matrix.Rotation(0.0, 3, 'X'), tint(0.04, -0.03))
        fq = m_ + n * 0.152
        if top - y0 > 1.0 and R.random() < 0.5:   # 물빠짐 관 + 물때 줄
            yy = y0 + R.uniform(0.35, 0.6)
            cyl("pipe", (float(fq[0]), yy, float(fq[1])), (float(n[0]), -0.05, float(n[1])), 0.06, 0.04, n=8, caps=False)
            box("mortar", (float(fq[0]), (y0 + yy) / 2 + 0.05, float(fq[1])), (0.1, yy - y0, 0.006), rr, (0.5, 0.5, 0.45))
        box("mortar", (float(fq[0]), y0 + 0.18, float(fq[1])), (L, 0.36, 0.006), rr, (0.62, 0.62, 0.55))   # 밑 물때 띠
    # 줄눈(2 m 마다)
    acc_ = 0.0
    for (a, b, y0, top) in run:
        d = b - a; L = float(np.linalg.norm(d)); t = d / L; n = np.array([-t[1], t[0]]) * side
        acc_ += L
        if acc_ >= 2.0:
            acc_ = 0.0; q = b + n * 0.153
            box("mortar", (float(q[0]), (y0 + top) / 2, float(q[1])), (0.02, top - y0, 0.006), rot(yaw_of(t[0], t[1])), (0.6, 0.6, 0.58))


def wall_top_green(run, side):
    """옹벽 위: 넘쳐 늘어진 풀·덩굴."""
    for (a, b, y0, top) in run:
        d = b - a; L = float(np.linalg.norm(d)); t = d / L; n = np.array([-t[1], t[0]]) * side
        q = (a + b) / 2
        if R.random() < 0.8:
            tuft("grass_blade", (float(q[0] - n[0] * 0.1), top, float(q[1] - n[1] * 0.1)), h=R.uniform(0.25, 0.6), n=R.randint(6, 12), spread=0.25)
        if R.random() < 0.35:
            hang = R.uniform(0.3, min(1.6, top - y0 - 0.2))
            if hang > 0.25:
                c = (float(q[0] + n[0] * 0.2), top - hang / 2 + 0.05, float(q[1] + n[1] * 0.2))
                leafcards("card_leaf", c, (0.4, hang / 2, 0.07), int(90 * hang), leafcol((0.6, 0.82, 0.45), 0.4), size=0.08, seed=q[0] + q[1])
        if top - y0 > 1.5 and R.random() < 0.85:   # 윗마당 울타리: 블록 두 줄 + 철 난간
            rr = rot(yaw_of(t[0], t[1])); qq = q - n * 0.05
            box("concrete", (float(qq[0]), top + 0.2, float(qq[1])), (L + 0.01, 0.4, 0.15), rr, tint(0.03, -0.06))
            box("mortar", (float(qq[0] + n[0] * 0.078), top + 0.2, float(qq[1] + n[1] * 0.078)), (L, 0.012, 0.004), rr, (0.7, 0.7, 0.68))
            box("metal_light", (float(qq[0]), top + 1.0, float(qq[1])), (L + 0.01, 0.04, 0.04), rr, (0.35, 0.42, 0.38))
            box("metal_light", (float(qq[0]), top + 0.7, float(qq[1])), (0.035, 0.6, 0.035), rr, (0.35, 0.42, 0.38))
        if R.random() < 0.6:   # 벽 밑 풀
            tuft("grass_blade", (float(q[0] + n[0] * 0.2), y0 + 0.3, float(q[1] + n[1] * 0.2)), h=R.uniform(0.12, 0.35), n=R.randint(4, 9), spread=0.15)


def block_fence(run, side):
    """평지 쪽 블록 담(시멘트 블록 줄 + 갓돌) 또는 나무 판 울타리."""
    kind = R.choice(["block", "block", "wood", "hedge"])
    for (a, b, y0, top) in run:
        d = b - a; L = float(np.linalg.norm(d)); t = d / L; m_ = (a + b) / 2; rr = rot(yaw_of(t[0], t[1]))
        n = np.array([-t[1], t[0]]) * side
        if kind == "block":
            h = 1.2
            box("concrete", (float(m_[0]), y0 + h / 2 - 0.1, float(m_[1])), (L + 0.01, h + 0.2, 0.15), rr, tint(0.04, -0.06))
            fq = m_ + n * 0.077
            for k in range(1, 6):
                box("mortar", (float(fq[0]), y0 - 0.1 + k * 0.2, float(fq[1])), (L, 0.012, 0.004), rr, (0.7, 0.7, 0.68))
            box("concrete", (float(m_[0]), y0 + h + 0.03, float(m_[1])), (L + 0.01, 0.06, 0.19), rr, tint(0.03, -0.1))
            if R.random() < 0.4: tuft("grass_blade", (float(m_[0] + n[0] * 0.1), y0, float(m_[1] + n[1] * 0.1)), h=R.uniform(0.1, 0.3), n=6)
        elif kind == "wood":
            h = 1.5
            for k in range(int(L / 0.11)):
                q = a + t * (k * 0.11 + 0.05)
                box("wood", (float(q[0]), y0 + h / 2, float(q[1])), (0.09, h * R.uniform(0.97, 1.0), 0.02), rr, tint(0.1))
            box("wood_dark", (float(m_[0]), y0 + 1.2, float(m_[1])), (L, 0.07, 0.04), rr)
        else:
            leafcards("card_leaf", (float(m_[0]), y0 + 0.65, float(m_[1])), (L / 2 + 0.1, 0.6, 0.3), int(140 * L), leafcol((0.45, 0.62, 0.32), 0.3), size=0.07, seed=m_[0])
            box("leaf", (float(m_[0]), y0 + 0.6, float(m_[1])), (L, 1.1, 0.4), rr, (0.35, 0.45, 0.25))


def dress_edges():
    nw = nf = 0
    with keepR():
        for rd in D["roads"]:
            if rd["kind"] not in ("street", "lane", "alley", "stairs", "kaido") or len(rd["pts"]) < 2: continue
            P = np.array(rd["pts"], float)
            if not any(in_slice(*p, 5) for p in P): continue
            cs = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
            stone = rd["kind"] == "stairs" and "石" in rd.get("name", "")
            w = rd["w"] / 2
            for side in (1, -1):
                runs, cur, curk = [], [], None
                for s in np.arange(0, cs[-1], 0.5):
                    x, z = float(np.interp(s, cs, P[:, 0])), float(np.interp(s, cs, P[:, 1]))
                    k = min(int(np.searchsorted(cs, s, side="right")), len(P) - 1); t = P[k] - P[k - 1]; t = t / (np.linalg.norm(t) + 1e-9)
                    n = np.array([-t[1], t[0]]) * side
                    e = np.array([x, z]) + n * (w + 0.15)
                    kk = None
                    if in_slice(*e) and not in_bldg(float(e[0] + n[0] * 0.4), float(e[1] + n[1] * 0.4), 0.2) and not underground(float(e[0]), float(e[1])):
                        yr = _road_y(rd, s, cs, x, z)
                        bank = max(hg(float(e[0] + n[0] * d), float(e[1] + n[1] * d)) for d in (0.3, 0.7, 1.1, 1.5, 2.0, 2.5, 3.0, 3.5, 4.0)) - yr
                        bank2 = max(hg(float(e[0] + n[0] * d), float(e[1] + n[1] * d)) for d in (2.0, 3.0, 4.0, 5.0, 6.0)) - yr
                        other = road_dist(float(e[0] + n[0] * 0.9), float(e[1] + n[1] * 0.9))
                        near_ch = HC and min(math.hypot(e[0] - c[0], e[1] - c[1]) for c in HC[::2]) < 3.0
                        if other > 0.3 and not near_ch:
                            if bank > 0.6: kk = ("cut", yr - 0.3, yr + min(bank, 4.5), (yr + min(bank2, 9.0)) if bank2 > 5.0 else None, n)
                            elif bank > -0.4 and rd["kind"] != "stairs": kk = ("flat", yr, yr)
                    if kk and curk == kk[0]:
                        cur.append((s, e, kk))
                    else:
                        if cur: runs.append((curk, cur))
                        cur = [(s, e, kk)] if kk else []; curk = kk[0] if kk else None
                if cur: runs.append((curk, cur))
                for (kind_, pts) in runs:
                    if len(pts) < 3: continue
                    seg = []
                    tops = np.array([p[2][2] for p in pts])
                    if kind_ == "cut":   # 윗선 고르게 + 30 cm 단위
                        k_ = 3; tops = np.convolve(np.pad(tops, k_, mode="edge"), np.ones(2 * k_ + 1) / (2 * k_ + 1), mode="valid")
                    for i in range(len(pts) - 1):
                        seg.append((pts[i][1], pts[i + 1][1], min(pts[i][2][1], pts[i + 1][2][1]), float(max(tops[i], tops[i + 1]))))
                    if kind_ == "cut":
                        seg = merge_seg(seg)
                        t2 = [(p[1] + p[2][4] * 1.5, p[2][3]) for p in pts]   # 둘째 단
                        seg2 = []
                        for i in range(len(t2) - 1):
                            if t2[i][1] and t2[i + 1][1]:
                                seg2.append((t2[i][0], t2[i + 1][0], min(pts[i][2][2], pts[i + 1][2][2]) - 0.4, float(max(t2[i][1], t2[i + 1][1]))))
                        seg2 = merge_seg(seg2)
                        if seg2:
                            if stone: masonry_run([dict(a=a, b=b, half=0.2, y0=y0, top=top, src="slice") for (a, b, y0, top) in seg2], -side, capc=(0.42, 0.41, 0.38))
                            else: conc_wall(seg2, -side)
                            wall_top_green(seg2, -side)
                        if stone:
                            pcs = [dict(a=a, b=b, half=0.2, y0=y0, top=top, src="slice") for (a, b, y0, top) in seg]
                            masonry_run(pcs, -side, capc=(0.42, 0.41, 0.38))
                        else:
                            conc_wall(seg, -side)
                        wall_top_green(seg, -side); nw += 1
                    elif kind_ == "flat" and rd["kind"] != "street" or (kind_ == "flat" and R.random() < 0.5):
                        block_fence(seg, -side); nf += 1
    print("slice edges: walls", nw, "fences", nf)


def dress_floor():
    """시험 구역 길바닥: 양옆 U 측구(콘크리트 턱 + 어두운 홈, 8 m 마다 쇠 덮개), 땜질 자국, 잔금."""
    ng = 0
    with keepR():
        for rd in D["roads"]:
            if rd["kind"] not in ("street", "lane", "alley", "kaido") or len(rd["pts"]) < 2: continue
            P = np.array(rd["pts"], float)
            if not any(in_slice(*p, 3) for p in P): continue
            cs = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; w = rd["w"] / 2
            def at(s_, off):
                x, z = float(np.interp(s_, cs, P[:, 0])), float(np.interp(s_, cs, P[:, 1]))
                k = min(int(np.searchsorted(cs, s_, side="right")), len(P) - 1); t = P[k] - P[k - 1]; t = t / (np.linalg.norm(t) + 1e-9)
                n = np.array([-t[1], t[0]]); q = np.array([x, z]) + n * off
                return q, _road_y(rd, s_, cs, x, z) + 0.25, t, n
            def flat(m, s0, s1, off, y_add, wid, th, col):
                a_, ya, t, n = at(s0, off); b_, yb_, _, _ = at(s1, off); L = float(np.linalg.norm(b_ - a_))
                if L < 0.05 or not in_slice(*a_) or in_bldg(float(a_[0]), float(a_[1]), 0.0): return
                c = (a_ + b_) / 2; d = (b_ - a_) / L
                box(m, (float(c[0]), (ya + yb_) / 2 + y_add, float(c[1])), (L + 0.01, th, wid),
                    rot(yaw_of(d[0], d[1])) @ Matrix.Rotation(math.atan2(yb_ - ya, L), 3, 'Z'), col)
            for side in (1, -1):
                if w < 1.2 and side < 0: continue                        # 좁은 골목은 한쪽만
                off = side * (w - 0.2)
                for s0 in np.arange(0, cs[-1] - 0.5, 2.0):
                    s1 = min(s0 + 2.0, cs[-1])
                    flat("concrete", s0, s1, off, 0.012, 0.36, 0.03, tint(0.06))        # 측구 턱
                    flat("mortar", s0, s1, off, 0.03, 0.17, 0.008, (0.55, 0.55, 0.52))   # 홈(물때)
                    if int(s0 / 2) % 4 == 1:                                              # 쇠 덮개
                        flat("metal_dark", s0 + 0.7, s0 + 1.2, off, 0.034, 0.3, 0.012, (0.5, 0.5, 0.5))
                        for j in range(6):
                            flat("metal_dark", s0 + 0.72 + j * 0.08, s0 + 0.745 + j * 0.08, off, 0.044, 0.28, 0.008, (0.3, 0.3, 0.3))
                        ng += 1
            for s0 in np.arange(R.uniform(0, 4), cs[-1] - 1, R.uniform(4, 7)):           # 땜질·잔금
                if R.random() < 0.5:
                    L = R.uniform(0.8, 2.4); off = R.uniform(-w + 0.6, w - 0.6) if w > 0.8 else 0
                    flat("asphalt_old", s0, s0 + L, off, 0.006, R.uniform(0.5, min(1.6, 2 * w - 0.5)), 0.006, tint(0.08))
                if R.random() < 0.6:
                    off = R.uniform(-w + 0.4, w - 0.4) if w > 0.6 else 0
                    for i in range(R.randint(2, 5)):
                        flat("asphalt", s0 + i * 0.35, s0 + i * 0.35 + 0.4, off + R.uniform(-0.15, 0.15), 0.005, 0.014, 0.004, (0.35, 0.35, 0.35))
    print("slice floor: gratings", ng)


def dress_wires():
    """시험 구역: 전봇대 → 집 인입선, 전봇대 사이 통신선 몇 가닥 더."""
    nd = 0
    with keepR():
        for p in DROPS:
            best = min(POLES, key=lambda q: (q - p).length, default=None)
            if best is not None and (best - p).length < 22:
                wire(best - Vector((0, 0.9, 0)), p, 0.25 + 0.02 * (best - p).length, r=0.008, n=10); nd += 1
        ps = sorted(POLES, key=lambda q: (q.x, q.z))
        for i in range(0, len(ps) - 1, 2):
            a, b = ps[i], ps[min(i + 2, len(ps) - 1)]
            if 5 < (a - b).length < 40:
                for k in range(3):
                    wire(a - Vector((0, 2.0 + k * 0.25, 0)), b - Vector((0, 2.0 + k * 0.25, 0)), 0.6 + 0.1 * k, r=0.014 + 0.006 * k, n=14)
    print("slice wires: drops", nd)
