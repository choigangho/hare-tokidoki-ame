# 역 주변 도시 건물들(hero_shops.py 가 exec 로 읽음, 같은 전역 공유). 사진 한 장씩 보고 지음:
#  ① 北側斜線 으로 뒤가 비스듬히 깎인 건물 + 철제 외계단 + 공 모양 물탱크 철탑      (lot 436, 로터리 북쪽)
#  ② 운하 옆 좁은 상가주택: 철계단·상자 물탱크 받침·빨간 차양·세로 간판         (lot 245, 큰길 북쪽)
#  ③ 뒷골목: 실외기 층층이·덕트·배관·환기 갓·사다리                               (새 건물들 뒤·옆에)
#  ⑤ 교차로 모퉁이를 깎은 다각형 건물                                               (lot 44 카페, lot 435)
#  ⑥ 길가 셋: 남색 타일 좁은 5층 / 낀 동판 간판건축 2층 / 갈색 세로판 5층          (lot 258·259·260)
# 간판 글자는 모두 지어낸 것(atlas 그림) 또는 빈 판 — 실존 상호 없음.

# ------------------------------------------------------------------ 다각형 도구
def _poly_orient(P):
    """바깥 법선이 (-ez, ex) 쪽이 되게 점 순서를 맞춤."""
    P = [tuple(map(float, p)) for p in P]
    c = np.mean(P, 0)
    a, b = np.array(P[0]), np.array(P[1]); e = b - a
    if np.dot((-e[1], e[0]), (a + b) / 2 - c) < 0: P = P[::-1]
    return P


def pfaces(P):
    """다각형 각 변의 면(바깥 법선). 짧은 변도 포함."""
    P = _poly_orient(P); out = []
    for i in range(len(P)):
        a, b = np.array(P[i]), np.array(P[(i + 1) % len(P)]); e = b - a; L_ = float(np.linalg.norm(e))
        n = (-e[1] / L_, e[0] / L_)
        out.append(mkface(tuple((a + b) / 2), n, L_))
    return out


def prism(P, y0, y1, m, col=(1, 1, 1), coll=True, cap=True):
    """볼록 다각형 기둥(옆면 + 윗면). 충돌은 볼록 한 덩어리."""
    P = _poly_orient(P); n = len(P)
    vs = [(x, y0, z) for x, z in P] + [(x, y1, z) for x, z in P]
    fs = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    if cap: fs.append(tuple(range(2 * n - 1, n - 1, -1)) if _up_rev(P) else tuple(range(n, 2 * n)))
    prim(m, vs, fs, col)
    if coll: HERO_COL.append([[round(x, 4), yy, round(z, 4)] for x, z in P for yy in (y0 - 1.0, y1)])


def _up_rev(P):
    a, b, c = (np.array((p[0], 0, p[1])) for p in P[:3])
    return float(np.cross(b - a, c - b)[1]) < 0


def chamfer(P, i, c):
    """i 번째 꼭짓점을 양쪽 변으로 c m 씩 깎음(모퉁이 면)."""
    P = [np.array(p, float) for p in P]; n = len(P)
    a, v, b = P[(i - 1) % n], P[i], P[(i + 1) % n]
    p1 = v + (a - v) / np.linalg.norm(a - v) * c; p2 = v + (b - v) / np.linalg.norm(b - v) * c
    return [tuple(x) for x in P[:i]] + [tuple(p1), tuple(p2)] + [tuple(x) for x in P[i + 1:]]


def fquad(f, u0, u1, o0, o1):
    """면 기준 네모의 땅 위 네 점(x, z)."""
    return [f.P(u, 0, o)[::2] for u, o in ((u0, o0), (u1, o0), (u1, o1), (u0, o1))]


def nearest_vertex(P, pt):
    return int(np.argmin([np.hypot(p[0] - pt[0], p[1] - pt[1]) for p in P]))


# ------------------------------------------------------------------ 부품
def ac_unit(face, u, y, o=0.0, big=False):
    """에어컨 실외기: 흰 상자 + 앞 둥근 팬 창살 + 옆 배관."""
    w, h, d = (0.95, 0.75, 0.32) if big else (0.78, 0.55, 0.27)
    fb(face, "plastic", u, y, o + d / 2, w, h, d, (0.88, 0.88, 0.85))
    cyl("metal_fine_dark", face.P(u - w * 0.12, y, o + d + 0.002), (face.n[0], 0, face.n[1]), 0.01, h * 0.4, n=12, col=(0.35, 0.35, 0.35))
    for e in range(4): fb(face, "metal_fine", u + w * 0.3, y - h * 0.3 + e * h * 0.2, o + d + 0.004, w * 0.25, 0.012, 0.01, (0.7, 0.7, 0.68))
    cyl("pipe", face.P(u + w / 2 + 0.03, y - h / 2 + 0.05, o + 0.06), (0, 1, 0), h + 0.2, 0.025, n=6, col=(0.85, 0.83, 0.78))


def duct(face, u, y0, y1, o=0.25, r=0.17):
    """은색 각진 배기 덕트(세로) + 위 꺾임."""
    fb(face, "metal_light", u, (y0 + y1) / 2, o, r * 2, y1 - y0, r * 2, (0.78, 0.8, 0.82))
    for k in range(int((y1 - y0) / 1.2)):
        fb(face, "metal_light", u, y0 + 0.6 + k * 1.2, o, r * 2 + 0.04, 0.05, r * 2 + 0.04, (0.7, 0.72, 0.74))
    fb(face, "metal_light", u, y1 + r, o / 2, r * 2, r * 2, o + r, (0.78, 0.8, 0.82))


def pipe_run(face, u, y0, y1, o=0.1, r=0.04, col=(0.88, 0.87, 0.83)):
    cyl("pipe", face.P(u, y0, o), (0, 1, 0), y1 - y0, r, n=8, col=col)
    for k in range(int((y1 - y0) / 1.5) + 1):
        fb(face, "metal_fine", u, y0 + 0.3 + k * 1.5, o / 2, 0.03, 0.04, o, (0.5, 0.5, 0.5))


def vent_hood(face, u, y, o=0.0):
    """환기 갓(벽에 붙은 비스듬한 작은 덮개)."""
    fb(face, "metal_light", u, y, o + 0.12, 0.3, 0.22, 0.24, (0.82, 0.82, 0.8), rx=-0.35)


def ladder(face, u, y0, y1, o=0.2):
    for e in (-0.22, 0.22): fb(face, "metal_fine_dark", u + e, (y0 + y1) / 2, o, 0.04, y1 - y0, 0.04, (0.45, 0.45, 0.43))
    for k in range(int((y1 - y0) / 0.3)): fb(face, "metal_fine_dark", u, y0 + 0.2 + k * 0.3, o, 0.44, 0.03, 0.03, (0.45, 0.45, 0.43))


def alley_clutter(face, yb, NF, FH, dense=1.0, seed=0):
    """뒷골목 벽(사진 ③): 층마다 실외기(받침쇠 위), 덕트·배관 세로줄, 환기 갓, 아래 땅에 실외기 둘."""
    rr = random.Random(seed); L_ = face.L
    if L_ < 2.0: return
    du = rr.uniform(-L_ / 2 + 0.6, -L_ / 6)
    duct(face, du, yb + 0.3, yb + NF * FH - 0.4)
    pipe_run(face, du + 0.45, yb, yb + NF * FH - 0.2)
    pipe_run(face, L_ / 2 - 0.35, yb, yb + NF * FH - 0.2, r=0.05, col=(0.8, 0.8, 0.78))
    for k in range(NF):
        yk = yb + k * FH
        for j in range(max(1, int(L_ / 3.2 * dense))):
            u = rr.uniform(-L_ / 2 + 1.2, L_ / 2 - 0.9)
            if abs(u - du) < 0.9: continue
            if k == 0:
                ac_unit(face, u, yb + 0.3, 0.05, big=rr.random() < 0.5)
            else:
                fb(face, "metal_fine_dark", u, yk + 0.18, 0.2, 0.85, 0.04, 0.4)          # 받침쇠
                ac_unit(face, u, yk + 0.48, 0.03)
        vent_hood(face, rr.uniform(-L_ / 2 + 0.5, L_ / 2 - 0.5), yk + 2.2)
    if dense > 0.8: ac_unit(face, L_ / 2 - 1.2, yb + 0.35, 0.4, big=True)


def water_tower(p, y, h=3.2, ball=True, tank_col=(0.82, 0.78, 0.62)):
    """철골 받침 물탱크(사진 ①: 공 모양 / ②: 상자). 다리 넷 + X 버팀."""
    x, z = p; s = 0.75
    for dx in (-s, s):
        for dz in (-s, s):
            cyl("metal_dark", (x + dx, y, z + dz), (0, 1, 0), h, 0.045, n=6, col=(0.42, 0.25, 0.2))
    for k in range(3):
        yy = y + 0.3 + k * h / 3
        for (ax, az, bx, bz) in ((-s, -s, s, -s), (s, -s, s, s), (s, s, -s, s), (-s, s, -s, -s)):
            A = Vector((x + ax, yy, z + az)); B = Vector((x + bx, yy + h / 3, z + bz))
            cyl("metal_fine_dark", A, B - A, (B - A).length, 0.018, n=4, col=(0.42, 0.25, 0.2))
    if ball:
        blob("paint_metal", (x, y + h + 0.85, z), (0.95, 0.95, 0.95), sub=2, rough=0.0, col=tank_col)
        fb_ = Face((x, z), (1, 0), (0, 1), 1)
        for e in range(16):                                            # 탱크 둘레 난간 기둥
            a = e / 16 * 2 * math.pi
            cyl("metal_fine_dark", (x + math.cos(a) * 1.2, y + h, z + math.sin(a) * 1.2), (0, 1, 0), 0.9, 0.012, n=4)
        cyl("metal_dark", (x, y + h - 0.05, z), (0, 1, 0), 0.08, 1.25, n=16, caps=True, col=(0.4, 0.25, 0.2))
    else:
        box("paint_metal", (x, y + h + 0.7, z), (1.7, 1.4, 1.7), None, tank_col)
        fb_ = Face((x, z), (1, 0), (0, 1), 1)
        box("metal_dark", (x, y + h + 0.02, z), (1.9, 0.08, 1.9), None, (0.42, 0.25, 0.2))


def steel_stair(face, ue, o_out, yb, NF, FH, run_dir=1, W=0.9):
    """철제 외계단(사진 ①②): 벽 밖으로 W 폭, 층마다 참 + 두 줄 꺾임. 보기만(충돌은 한 덩어리 상자).
    face 기준: 계단은 u = ue 근처(벽 끝)에서 run_dir 방향으로, o = o_out 까지 나옴."""
    gc = (0.42, 0.44, 0.44)
    RUN = 2.0
    u_a = ue; u_b = ue - run_dir * (RUN + 1.0)
    uc = (u_a + u_b) / 2
    for k in range(NF):
        yk = yb + k * FH
        for (oc_, ylo, yhi, d) in ((W * 0.5, yk, yk + FH / 2, 1), (W * 1.5 + 0.05, yk + FH / 2, yk + FH, -1)):
            ang = math.atan2(FH / 2, RUN)
            for e in (-1, 1):                                          # 옆판(stringer)
                ue_ = ue - run_dir * 0.5
                du_ = (ue_ - run_dir * RUN / 2)
                A = Vector(face.P(ue_ if d > 0 else ue_ - run_dir * RUN, ylo, oc_ + e * W / 2))
                B = Vector(face.P(ue_ - run_dir * RUN if d > 0 else ue_, yhi, oc_ + e * W / 2))
                cyl("metal_fine_dark", A, B - A, (B - A).length, 0.03, n=4, col=gc)
                cyl("metal_fine", A + Vector((0, 0.95, 0)), B - A, (B - A).length, 0.02, n=4, col=gc)   # 난간
            for i in range(9):                                         # 디딤판
                t = (i + 0.5) / 9
                uu = (ue - run_dir * 0.5) - run_dir * RUN * (t if d > 0 else 1 - t)
                fb(face, "metal_fine_dark", uu, ylo + (yhi - ylo) * t, oc_, 0.24, 0.03, W, gc)
        for (yl, uu) in ((yk + FH / 2, ue - run_dir * (RUN + 0.5 + 0.45)), (yk + FH, ue - run_dir * 0.05)):
            fb(face, "metal_fine_dark", uu, yl - 0.02, W + 0.03, 0.95, 0.05, 2 * W + 0.1, gc)        # 참(그레이팅)
            for e in range(7): fb(face, "metal_fine", uu, yl + 0.5, 0.15 + e * (2 * W - 0.1) / 6, 0.015, 1.0, 0.015, gc)
            fb(face, "metal_fine", uu, yl + 1.0, W + 0.03, 0.95, 0.03, 2 * W + 0.1, gc)
    for e in (0.05, 2 * W + 0.05):                                     # 기둥
        for uu in (ue - run_dir * 0.05, ue - run_dir * (RUN + 0.95)):
            fb(face, "metal_fine_dark", uu, yb + NF * FH / 2, e, 0.07, NF * FH, 0.07, gc)
    uu0, uu1 = sorted((ue + run_dir * 0.4, ue - run_dir * (RUN + 1.5)))
    hcol(face, uu0, uu1, 0.0, 2 * W + 0.15, yb - 0.5, yb + NF * FH + 1.1)


def winf(face, u, yc, w, h, old=False, o=0.0):
    """겉판(타일·골판) 위에 붙는 창: 면을 o 만큼 앞으로 옮겨서 win_front."""
    win_front(mkface((face.c[0] + face.n[0] * o, face.c[1] + face.n[1] * o), face.n, face.L), u, yc, w, h, old)


def blank_sign(face, u, y, o, w, h, col=(0.95, 0.94, 0.9), frame=(0.3, 0.3, 0.3)):
    fb(face, "metal_dark", u, y, o, w + 0.06, h + 0.06, 0.05, frame)
    fb(face, "plastic", u, y, o + 0.03, w, h, 0.02, col)


def storefront(face, u0, u1, yb, h=2.4, frame=(0.35, 0.36, 0.38), lit=(1.25, 1.15, 1.0), mullions=3, m="metal_light"):
    uc, w = (u0 + u1) / 2, abs(u1 - u0)
    # AAA 따뜻한 쇼와 가게 진열창(검은 불투명 유리 대신 따뜻한 shop_glow 배경 + 목재 선반 + 상품 + 펜던트 등 + 투명 glass_clear!)
    lc = (min(1.0, lit[0] * 0.82), min(1.0, lit[1] * 0.82), min(1.0, lit[2] * 0.80))
    fb(face, "shop_glow", uc, yb + h / 2 + 0.05, 0.008, w - 0.04, h - 0.04, 0.012, lc)
    # 목재 진열 선반 2단 + 하부 카운터 + 상부 천장 띠 + 업종별 밀집 상품 + 따뜻한 천장 펜던트 등
    if w > 1.2 and h > 1.4:
        rs = random.Random(int(abs(face.c[0] * 31 + face.c[1] * 17)) & 0xFFFF)
        fb(face, "wood_dark", uc, yb + 0.28, 0.022, w - 0.10, 0.46, 0.032, (0.28, 0.20, 0.14))     # 하부 실내 진열대/카운터
        fb(face, "wood_dark", uc, yb + h - 0.12, 0.022, w - 0.10, 0.24, 0.032, (0.22, 0.17, 0.13)) # 상부 실내 천장 보
        for sy in (yb + h * 0.36, yb + h * 0.64):
            fb(face, "wood_dark", uc, sy, 0.028, w - 0.16, 0.038, 0.044, (0.34, 0.23, 0.15))
        pal = ((0.76, 0.26, 0.22), (0.26, 0.42, 0.66), (0.86, 0.72, 0.34), (0.30, 0.52, 0.36), (0.84, 0.80, 0.72), (0.58, 0.36, 0.22))
        ni = max(6, int(w * 3.8))
        for ki in range(ni):
            ui = uc - (w - 0.36) * 0.5 + ki * (w - 0.36) / max(1, ni - 1)
            for row_i, sy_base in enumerate((yb + h * 0.36, yb + h * 0.64)):
                if (ki + row_i) % 3 == 0: continue
                ih = rs.uniform(0.14, 0.30); iw = rs.uniform(0.08, 0.17)
                fb(face, "car_paint" if (ki + row_i) % 2 == 0 else "cloth", ui, sy_base + ih * 0.5 + 0.02, 0.034, iw, ih, 0.036, pal[(ki * 3 + row_i + rs.randint(0, 5)) % len(pal)])
        for pu in (uc - w * 0.28, uc, uc + w * 0.28):
            fb(face, "wire", pu, yb + h - 0.22, 0.034, 0.012, 0.22, 0.012)
            cyl("lantern_gold", face.P(pu, yb + h - 0.36, 0.036), (0, 1, 0), 0.12, 0.085, 0.03, n=8)
    fb(face, "glass_clear", uc, yb + h / 2 + 0.05, 0.048, w - 0.04, h - 0.04, 0.008)
    for e in range(mullions + 1):
        fb(face, m, uc - w / 2 + e * w / mullions, yb + h / 2 + 0.05, 0.056, 0.055, h + 0.05, 0.05, frame)
    for yy in (yb + 0.08, yb + h + 0.05):
        fb(face, m, uc, yy, 0.056, w + 0.05, 0.075, 0.05, frame)


def _site(b):
    G = _hero_frame(b); f0 = G["front"]
    alongU = abs(f0.n[0] * G["U"][0] + f0.n[1] * G["U"][1]) > 0.7
    full = 2 * G["hu"] if alongU else 2 * G["hv"]
    gmin = min(hg(*f0.P(uu, 0, oo)[::2]) for uu in (-f0.L / 2, f0.L / 2) for oo in (0, -full))
    return G, f0, f0.L, full, gmin


def plinth(f0, L, full, gmin, yb):
    fb(f0, "stone_cut", 0, (gmin - 0.3 + yb) / 2, -full / 2, L, yb - gmin + 0.3, full, (0.7, 0.7, 0.68))


# ------------------------------------------------------------------ ⑤ 모퉁이 깎은 카페(lot 44)
def corner_cafe(b):
    """길 모서리 2층 흰 가게집 — 교차로 쪽 모퉁이를 비스듬히 깎아 그 면에 카페 문(사진 ⑤).
    1층: 남색 타일 허리 + 나무틀 유리, 2층 가로창, 옥상 쇠 난간. 뒤에 5층 갈색 타일 맨션(발코니 층층)."""
    G, f0, L, full, gmin = _site(b)
    y0 = b["y"]; yb = y0 + 0.12
    WH, WC = "sd_stucco_white", (0.93, 0.92, 0.89)
    TL, TC = "tw_kouguchi_chairo", (1.0, 1.0, 1.0)
    D1 = min(5.2, full * 0.45); H1 = 6.3; NF, FH = 5, 2.85; yt = yb + NF * FH
    plinth(f0, L, full, gmin, yb)
    Q = fquad(f0, -L / 2, L / 2, 0.0, -D1)
    # 교차로 쪽 모퉁이: 앞 두 꼭짓점 중 길(다른 길)에 더 가까운 쪽
    ci = 0 if road_dist(*f0.P(-L / 2 - 2.0, 0, 1.0)[::2]) < road_dist(*f0.P(L / 2 + 2.0, 0, 1.0)[::2]) else 1
    P = chamfer(Q, ci, 2.1)
    print(f"[cafe] L={L:.2f} full={full:.2f} corner={ci} y0={y0:.2f} chamfer={[round(v, 2) for v in np.mean([P[ci], P[ci + 1]], 0)]}")
    prism(P, yb, yb + H1, WH, WC)
    prism(P, yb + H1, yb + H1 + 0.1, WH, (0.85, 0.84, 0.82), coll=False)
    for F in pfaces(P):
        dot = F.n[0] * f0.n[0] + F.n[1] * f0.n[1]
        if dot < -0.7: continue                                        # 뒤(맨션에 붙은 면)
        Lf = F.L
        fb(F, "tw_shihan_kon", 0, yb + 0.3, 0.03, Lf + 0.02, 0.6, 0.06)
        fb(F, "tw_shihan_kon", 0, yb + 3.05, 0.03, Lf + 0.02, 0.5, 0.06)
        chamf = 0.3 < abs(dot) < 0.93 and Lf < 3.6                   # 앞에 비스듬한 짧은 면 = 깎은 모퉁이
        if chamf:                                                      # 모퉁이 면: 나무 유리문 + 등 + 빈 이름판
            fb(F, "wood_dark", 0, yb + 1.25, 0.05, 1.1, 2.3, 0.06, (0.5, 0.36, 0.25))
            fb(F, "glass", 0, yb + 1.3, 0.09, 0.9, 1.9, 0.01)
            fb(F, "interior", 0, yb + 1.3, 0.03, 0.9, 1.9, 0.01, (1.3, 1.15, 0.95))
            fb(F, "wood", 0, yb + 3.05, 0.075, 1.3, 0.3, 0.03, (0.85, 0.8, 0.7))
            cyl("lamp", F.P(0, yb + 2.65, 0.06), (F.n[0], 0, F.n[1]), 0.1, 0.08, n=10)
            HERO_LIGHTS.append(dict(pos=list(F.P(0, yb + 2.6, 0.5)), color="#ffe2b8", range=3.0, energy=0.7, shadow=False))
            hcol(F, -0.6, 0.6, -0.05, 0.25, yb - 0.5, yb)              # 문 앞 디딤
        elif Lf > 1.8:
            gw = Lf - 0.6
            storefront(F, -gw / 2, gw / 2, yb + 0.72, 1.95, (0.55, 0.4, 0.28), m="wood_dark")
            for e in range(int(Lf / 2.2)):
                win_front(F, -Lf / 2 + (e + 0.5) * Lf / int(Lf / 2.2), yb + 4.75, min(1.8, Lf / int(Lf / 2.2) - 0.5), 1.15, False)
        for e in range(max(2, int(Lf / 0.12))):                          # 옥상 쇠 난간
            fb(F, "metal_fine", -Lf / 2 + 0.05 + e * (Lf - 0.1) / max(1, int(Lf / 0.12) - 1), yb + H1 + 0.55, -0.1, 0.018, 0.9, 0.018, (0.9, 0.9, 0.88))
        fb(F, "metal_fine", 0, yb + H1 + 1.0, -0.1, Lf, 0.04, 0.05, (0.9, 0.9, 0.88))
    fb(f0, "wood", 0, yb + 0.9, -1.6, L - 1.4, 0.9, 0.5, (0.6, 0.45, 0.32))                         # 안 카운터
    HERO_LIGHTS.append(dict(pos=list(f0.P(0, yb + 2.6, -1.8)), color="#ffcf96", range=4.5, energy=1.1, shadow=False))
    # 뒤 맨션(갈색 二丁掛 타일)
    D2 = full - D1 + 0.4
    fb(f0, TL, 0, (yb + yt) / 2, -full + D2 / 2, L, yt - yb, D2, TC)
    hcol(f0, -L / 2, L / 2, -full, -full + D2, yb - 1, yt)
    fb(f0, "concrete", 0, yt + 0.4, -full + D2 / 2, L + 0.1, 0.8, D2 + 0.1, (0.6, 0.55, 0.5))
    fT = mkface(f0.P(0, 0, -full + D2)[::2], f0.n, L)
    for k in range(2, NF):
        yk = yb + k * FH
        win_front(fT, 0, yk + 1.1, L - 2.0, 2.0, False)
        fb(fT, "concrete", 0, yk + 0.06, 0.55, L - 0.4, 0.14, 1.1, (0.7, 0.66, 0.6))
        fb(fT, TL, 0, yk + 0.55, 1.07, L - 0.4, 0.95, 0.12, TC)
        for su in (-1, 1): fb(fT, TL, su * (L / 2 - 0.26), yk + 0.55, 0.55, 0.12, 0.95, 1.1, TC)
        fb(fT, "metal_dark", 0, yk + 1.1, 1.07, L - 0.4, 0.05, 0.14)
        if k == 3: fb(fT, "cloth", -L / 4, yk + 1.5, 0.75, 1.0, 0.6, 0.01, (0.85, 0.85, 0.95))
        ac_unit(fT, L / 2 - 0.9, yk + 0.4, 0.15)
    for F in G["sides"]:
        sgn = 1 if (F.t[0] * f0.n[0] + F.t[1] * f0.n[1]) > 0 else -1
        bu_ = -sgn * (F.L / 2 - D2 / 2)
        for k in range(1, NF):
            yk = yb + k * FH
            if k >= 2: win_front(F, bu_, yk + 1.4, 1.2, 1.0, False)
            if k >= 2 and k % 2 == 0:
                fb(F, "concrete", bu_, yk + 0.06, 0.5, 2.2, 0.12, 1.0, (0.7, 0.66, 0.6))
                fb(F, "metal_dark", bu_, yk + 1.05, 0.98, 2.2, 0.05, 0.05)
                for e in range(12): fb(F, "metal_fine_dark", bu_ - 1.05 + e * 0.19, yk + 0.58, 0.98, 0.015, 0.95, 0.015)
    alley_clutter(G["back"], yb, NF, FH, 1.0, seed=44)
    HERO_POLY.append(_grow(b["p"], 0.15))


# ------------------------------------------------------------------ ⑤' 로터리 남서 모퉁이 다각형 사무소 맨션(lot 435)
def corner_office(b):
    """네 층 회색 사무소 겸 맨션: 로터리 쪽 모퉁이를 크게 깎아 그 면에 띠창(사진 ⑤의 모퉁이 느낌, 다각형 외곽).
    층마다 수평 띠창 + 흰 띠, 1층은 유리 가게, 옥상 난간 + 작은 계단탑."""
    G, f0, L, full, gmin = _site(b)
    y0 = b["y"]; yb = y0 + 0.12; NF, FH = 4, 3.0; yt = yb + NF * FH
    plinth(f0, L, full, gmin, yb)
    Q = fquad(f0, -L / 2, L / 2, 0.0, -full)
    ci = 0 if road_dist(*f0.P(-L / 2 - 2.0, 0, 1.0)[::2]) < road_dist(*f0.P(L / 2 + 2.0, 0, 1.0)[::2]) else 1
    P = chamfer(Q, ci, 2.6)
    print(f"[office] L={L:.2f} full={full:.2f} corner={ci} y0={y0:.2f}")
    prism(P, yb, yt, "sd_stucco_grey", (0.82, 0.82, 0.8))
    prism(P, yt, yt + 0.9, "sd_stucco_grey", (0.78, 0.78, 0.76), coll=False)
    for F in pfaces(P):
        dot = F.n[0] * f0.n[0] + F.n[1] * f0.n[1]
        Lf = F.L
        if dot < -0.7:
            alley_clutter(F, yb, NF, FH, 1.0, seed=435); continue
        if Lf < 1.2: continue
        storefront(F, -Lf / 2 + 0.3, Lf / 2 - 0.3, yb, 2.6, (0.3, 0.31, 0.33))
        HERO_LIGHTS.append(dict(pos=list(F.P(0, yb + 2.3, -0.8)), color="#eef3ff", range=3.5, energy=0.8, shadow=False)) if Lf > 3 else None
        for k in range(1, NF):
            yk = yb + k * FH
            fb(F, "plaster", 0, yk + 0.05, 0.05, Lf + 0.04, 0.22, 0.1, (0.95, 0.95, 0.93))          # 흰 층 띠
            fb(F, "interior", 0, yk + 1.5, 0.004, Lf - 0.5, 1.2, 0.008, (0.85, 0.88, 0.9))
            fb(F, "glass", 0, yk + 1.5, 0.02, Lf - 0.5, 1.2, 0.006)
            for e in range(int(Lf / 1.2) + 1):
                fb(F, "metal_light", -Lf / 2 + 0.25 + e * (Lf - 0.5) / max(1, int(Lf / 1.2)), yk + 1.5, 0.04, 0.05, 1.25, 0.05, (0.7, 0.72, 0.72))
        if 1.5 < Lf < 4.0:                                             # 모퉁이 면: 세로 빈 간판
            blank_sign(F, 0, yb + 3.0 + 3.0, 0.35, 0.6, 3.5, (0.93, 0.93, 0.9))
    # 옥상 계단탑 + 안테나
    fb(f0, "sd_stucco_grey", 0, yt + 1.3, -full + 1.6, 2.4, 2.6, 2.2, (0.8, 0.8, 0.78))
    cyl("metal_fine", f0.P(0.6, yt + 2.6, -full + 1.6), (0, 1, 0), 2.5, 0.025, n=6)
    for e, ln in enumerate((1.4, 1.1, 0.8)):
        fb(f0, "metal_fine", 0.6, yt + 4.8 - e * 0.35, -full + 1.6, ln, 0.02, 0.02)
    HERO_POLY.append(_grow(b["p"], 0.15))


# ------------------------------------------------------------------ ① 北側斜線 건물(lot 436)
def slope_building(b):
    """뒤(골목 쪽) 위층이 비스듬히 깎인 5층 건물(北側斜線). 비탈엔 회색 금속 지붕 + 비탈 속 발코니(도머) 둘,
    옆엔 철제 외계단, 옥상엔 공 모양 물탱크 철탑과 난간. 앞은 밝은 미색 타일, 아래층 갈색 타일 띠(사진 ①)."""
    G, f0, L, full, gmin = _site(b)
    y0 = b["y"]; yb = y0 + 0.12; NF, FH = 5, 2.9
    W, WC = "sd_tile_beige", (1.0, 0.97, 0.9)
    plinth(f0, L, full, gmin, yb)
    SW = 2.0                                                           # 철계단 띠(오른쪽 옆)
    u0, u1 = -L / 2, L / 2 - SW
    yF = yb + NF * FH; yK = yb + 2 * FH                                # 앞 높이, 비탈 끝(뒤) 높이
    D = full
    print(f"[slope] L={L:.2f} full={full:.2f} y0={y0:.2f}")
    # 몸: 아래 두 층은 전체, 그 위는 앞에서 뒤로 비탈
    fb(f0, W, (u0 + u1) / 2, (yb + yK) / 2, -D / 2, u1 - u0, yK - yb, D, WC)
    hcol(f0, u0, u1, -D, 0, yb - 1, yK)
    Df = 1.6                                                           # 맨 위 평평한 앞 깊이
    vs = []; fs = []
    def V(u, y, o): vs.append(f0.P(u, y, o)); return len(vs) - 1
    a = [V(u0, yK, 0), V(u1, yK, 0), V(u1, yK, -D), V(u0, yK, -D), V(u0, yF, 0), V(u1, yF, 0), V(u1, yF, -Df), V(u0, yF, -Df)]
    prim(W, vs, [(a[0], a[1], a[5], a[4]), (a[1], a[2], a[6], a[5]), (a[3], a[0], a[4], a[7])], WC)          # 앞·옆 두 장
    prim("kakunami_dark", vs, [(a[2], a[3], a[7], a[6]), (a[4], a[5], a[6], a[7])], (0.75, 0.78, 0.8))       # 비탈 + 윗면
    HERO_COL.append([_v(vs[i]) for i in a])
    ang = math.atan2(yF - yK, D - Df)
    for (du, t) in ((u0 + (u1 - u0) * 0.3, 0.35), (u0 + (u1 - u0) * 0.7, 0.7)):   # 비탈 속 발코니(도머)
        oo = -Df - (D - Df) * t; yy = yF - (yF - yK) * t
        fb(f0, "interior", du, yy - 0.9, oo + 0.02, 1.4, 1.5, 0.02, (0.6, 0.6, 0.62))
        fb(f0, W, du, yy - 0.1, oo - 0.3, 1.8, 0.12, 0.8, WC)
        for e in range(9): fb(f0, "metal_fine_dark", du - 0.8 + e * 0.2, yy - 1.2, oo - 0.6, 0.015, 0.9, 0.015)
        fb(f0, "metal_fine_dark", du, yy - 0.75, oo - 0.6, 1.7, 0.03, 0.04)
    # 앞: 1층 가게(빈 간판) + 2층 갈색 타일 띠 + 창
    storefront(f0, u0 + 0.3, u1 - 1.4, yb, 2.5)
    blank_sign(f0, (u0 + u1 - 1.1) / 2, yb + 2.85, 0.1, u1 - u0 - 1.8, 0.45, (0.2, 0.45, 0.6))
    fb(f0, "paint_metal", u1 - 0.75, yb + 1.05, 0.03, 0.9, 2.1, 0.05, (0.55, 0.55, 0.52))             # 위층 들어가는 문
    fb(f0, "tw_kouguchi_chairo", (u0 + u1) / 2, yb + FH + 1.4, 0.03, u1 - u0, 2.8, 0.05)
    for k in range(1, NF):
        for uu in ((u0 + u1) / 2 - 1.4, (u0 + u1) / 2 + 1.4):
            winf(f0, uu, yb + k * FH + 1.45, 1.5, 1.2, False, 0.06 if k == 1 else 0.0)
    for k in range(2, NF):                                             # 위층 작은 발코니(앞)
        yk = yb + k * FH; bu = (u0 + u1) / 2
        fb(f0, W, bu, yk + 0.05, 0.4, 2.2, 0.12, 0.8, WC)
        for e in range(11): fb(f0, "metal_fine", bu - 1.0 + e * 0.2, yk + 0.55, 0.78, 0.015, 0.9, 0.015, (0.9, 0.9, 0.9))
        fb(f0, "metal_fine", bu, yk + 1.0, 0.78, 2.2, 0.03, 0.04, (0.9, 0.9, 0.9))
    # 옥상: 난간 + 공 물탱크 철탑 + 작은 창고
    for e in range(int((u1 - u0) / 0.15)):
        fb(f0, "metal_fine_dark", u0 + 0.1 + e * 0.15, yF + 0.5, -0.1, 0.015, 1.0, 0.015)
    fb(f0, "metal_fine_dark", (u0 + u1) / 2, yF + 1.0, -0.1, u1 - u0, 0.03, 0.04)
    water_tower(f0.P(u0 + 1.0, 0, -0.85)[::2], yF, 2.6, ball=True)
    # 옆 철계단(오른쪽, 위층 집 출입) + 옆벽 창·배관
    sf = [F for F in G["sides"] if (F.n[0] * f0.t[0] + F.n[1] * f0.t[1]) > 0][0]
    sfi = mkface(f0.P(u1, 0, -D / 2)[::2], sf.n, D)
    steel_stair(sfi, -D / 2 + 0.2, 0.0, yb, 3, FH, run_dir=-1, W=0.85)
    for k in range(1, 4): fb(sfi, "paint_metal", -D / 2 + 0.75, yb + k * FH + 1.0, 0.02, 0.85, 2.0, 0.04, (0.5, 0.52, 0.5))
    so = [F for F in G["sides"] if F is not sf][0]
    alley_clutter(so, yb, 2, FH, 1.0, seed=436)
    alley_clutter(G["back"], yb, 2, FH, 0.8, seed=4361)
    HERO_POLY.append(_grow(b["p"], 0.15))


# ------------------------------------------------------------------ ② 좁은 상가주택(lot 245)
def narrow_mixed(b):
    """4층 좁은 미색 상가주택(사진 ②): 1층 빨간 차양 가게 + 세로 간판, 옆 철계단이 3·4층으로, 옥상 철골 위 상자 물탱크,
    위층 작은 발코니 + 내민 창, 옆집 쪽 벽엔 얼룩."""
    G, f0, L, full, gmin = _site(b)
    y0 = b["y"]; yb = y0 + 0.12; NF, FH = 4, 2.8; yt = yb + NF * FH
    W, WC = "plaster_3", (0.95, 0.88, 0.72)
    plinth(f0, L, full, gmin, yb)
    SW = 1.9; u0, u1 = -L / 2 + SW, L / 2                              # 왼쪽에 철계단 띠
    print(f"[narrow] L={L:.2f} full={full:.2f} y0={y0:.2f}")
    fb(f0, W, (u0 + u1) / 2, (yb + yt) / 2, -full / 2, u1 - u0, yt - yb, full, WC)
    hcol(f0, u0, u1, -full, 0, yb - 1, yt)
    fb(f0, W, (u0 + u1) / 2, yt + 0.45, -0.08, u1 - u0, 0.9, 0.16, WC)                               # 옥상 난간벽
    # 1층: 빨간 차양 + 가게 유리 + 화분
    storefront(f0, u0 + 0.2, u1 - 0.2, yb, 2.3, (0.3, 0.3, 0.3), lit=(1.3, 1.1, 0.85))
    fb(f0, "cloth", (u0 + u1) / 2, yb + 2.55, 0.55, u1 - u0 + 0.1, 0.05, 1.2, (0.78, 0.16, 0.14), rx=0.35)
    fb(f0, "cloth", (u0 + u1) / 2, yb + 2.27, 1.12, u1 - u0 + 0.1, 0.3, 0.02, (0.78, 0.16, 0.14))
    HERO_LIGHTS.append(dict(pos=list(f0.P((u0 + u1) / 2, yb + 2.0, -0.9)), color="#ffd6a0", range=3.5, energy=0.9, shadow=False))
    for e in range(4): cyl("pot", f0.P(u0 + 0.4 + e * 0.5, yb, 0.35), (0, 1, 0), 0.3, 0.15, n=10, col=(0.6, 0.35, 0.25))
    decal("signv", f0.P(u1 - 0.35, yb + 4.0, 0.45), 0.45, 1.8, f0.r @ rot(math.pi / 2), 3)            # 세로 간판(지어낸 그림)
    fb(f0, "metal_dark", u1 - 0.35, yb + 4.0, 0.25, 0.04, 1.9, 0.5)
    for k in range(1, NF):
        yk = yb + k * FH
        win_front(f0, (u0 + u1) / 2 - 0.6, yk + 1.4, 1.6, 1.2, False)
        if k >= 2:                                                     # 작은 발코니
            bu = (u0 + u1) / 2 + 0.9
            fb(f0, "concrete", bu, yk + 0.05, 0.35, 1.6, 0.1, 0.7, (0.75, 0.73, 0.7))
            for e in range(9): fb(f0, "metal_fine_dark", bu - 0.75 + e * 0.19, yk + 0.5, 0.68, 0.014, 0.85, 0.014)
            fb(f0, "metal_fine_dark", bu, yk + 0.95, 0.68, 1.6, 0.03, 0.04)
        else:
            fb(f0, "metal_light", (u0 + u1) / 2 + 0.9, yk + 1.4, 0.2, 1.0, 1.0, 0.35, (0.8, 0.82, 0.82))   # 내민 창(出窓)
    # 왼쪽 철계단(앞에서 보임): 2층부터 올라가는 집 출입
    fl = mkface(f0.P(u0, 0, -full / 2)[::2], (-f0.t[0], -f0.t[1]), full)
    steel_stair(fl, full / 2 - 0.2, 0.0, yb, NF - 1, FH, run_dir=1, W=0.8)
    for k in range(1, NF): fb(fl, "paint_metal", full / 2 - 0.75, yb + k * FH + 1.0, 0.02, 0.8, 1.95, 0.04, (0.45, 0.5, 0.52))
    # 옥상: 철골 받침 상자 물탱크 + TV 안테나
    water_tower(f0.P((u0 + u1) / 2 + 0.5, 0, -full + 1.5)[::2], yt, 2.2, ball=False, tank_col=(0.9, 0.82, 0.55))
    cyl("metal_fine", f0.P(u1 - 0.6, yt, -1.0), (0, 1, 0), 2.8, 0.02, n=6)
    for e, ln in enumerate((1.3, 1.0, 0.7)): fb(f0, "metal_fine", u1 - 0.6, yt + 2.6 - e * 0.3, -1.0, ln, 0.02, 0.02)
    alley_clutter(G["back"], yb, NF, FH, 1.0, seed=245)
    so = [F for F in G["sides"] if (F.n[0] * f0.t[0] + F.n[1] * f0.t[1]) > 0][0]
    alley_clutter(so, yb, NF, FH, 0.7, seed=2451)
    HERO_POLY.append(_grow(b["p"], 0.15))


# ------------------------------------------------------------------ ⑥ 길가 셋(lot 258·259·260)
def row_blue_tile(b):
    """좁은 5층 남색 타일 건물(사진 ⑥ 왼쪽): 층마다 하늘색 테두리 가로창(커튼), 1층 빨간 가게(지어낸 간판 그림),
    옥상 난간에 빨래. 옆벽은 민 회녹색 칠 + 작은 창 몇."""
    G, f0, L, full, gmin = _site(b)
    y0 = b["y"]; yb = y0 + 0.12; NF, FH = 5, 2.8; yt = yb + NF * FH
    plinth(f0, L, full, gmin, yb)
    print(f"[blue] L={L:.2f} full={full:.2f} y0={y0:.2f}")
    fb(f0, "plaster_grey2", 0, (yb + yt) / 2, -full / 2, L, yt - yb, full, (0.78, 0.86, 0.84))
    hcol(f0, -L / 2, L / 2, -full, 0, yb - 1, yt)
    fb(f0, "tw_shihan_kon", 0, (yb + FH + yt) / 2, 0.03, L, yt - yb - FH, 0.06)
    for k in range(1, NF):
        yk = yb + k * FH
        winf(f0, 0, yk + 1.35, L - 1.4, 1.3, False, 0.065)
        for (du, dy, w_, h_) in ((0, 0.62, L - 0.9, 0.12), (0, -0.62, L - 0.9, 0.12), (-(L - 1.0) / 2, 0, 0.12, 1.36), ((L - 1.0) / 2, 0, 0.12, 1.36)):
            fb(f0, "plaster", du, yk + 1.35 + dy, 0.08, w_, h_, 0.08, (0.72, 0.85, 0.9))           # 하늘색 테두리
        fb(f0, "cloth", -L / 4, yk + 1.35, 0.073, L / 2 - 0.9, 1.1, 0.005, (0.95, 0.93, 0.88))
    fb(f0, "plaster", 0, yt + 0.06, -0.06, L + 0.1, 0.12, 0.2, (0.72, 0.85, 0.9))
    for e in range(int(L / 0.15)): fb(f0, "metal_fine", -L / 2 + 0.1 + e * 0.15, yt + 0.55, -0.1, 0.015, 1.0, 0.015, (0.9, 0.9, 0.9))
    fb(f0, "metal_fine", 0, yt + 1.05, -0.1, L, 0.03, 0.04, (0.9, 0.9, 0.9))
    for e, cc in enumerate([(0.25, 0.3, 0.5), (0.8, 0.4, 0.4), (0.3, 0.45, 0.5)]):
        fb(f0, "cloth", -L / 4 + e * 0.6, yt + 0.85, -0.25, 0.5, 0.6, 0.01, cc)                      # 빨래
    storefront(f0, -L / 2 + 0.3, L / 2 - 0.3, yb, 2.3, (0.25, 0.25, 0.25), lit=(1.35, 1.15, 0.9))
    fb(f0, "plastic", 0, yb + 2.7, 0.12, L, 0.7, 0.2, (0.8, 0.12, 0.1))                               # 빨간 간판 판(글자 없음)
    fb(f0, "cloth", 0, yb + 2.3, 0.45, L, 0.04, 0.8, (0.75, 0.15, 0.12), rx=0.25)
    for e in range(5):
        cyl("lamp", f0.P(-L / 2 + 0.5 + e * (L - 1.0) / 4, yb + 2.05, 0.75), (0, 1, 0), 0.25, 0.1, n=8, col=(1.0, 0.4, 0.3))   # 초롱
    HERO_LIGHTS.append(dict(pos=list(f0.P(0, yb + 2.0, -0.8)), color="#ffd0a0", range=3.5, energy=0.9, shadow=False))
    so = [F for F in G["sides"] if (F.n[0] * f0.t[0] + F.n[1] * f0.t[1]) > 0][0]
    for k in (2, 3):
        win_front(so, -so.L / 2 + 2.5, yb + k * FH + 1.5, 0.5, 0.6, False)
    alley_clutter(G["back"], yb, NF, FH, 1.0, seed=258)
    HERO_POLY.append(_grow(b["p"], 0.15))


def row_old_doban(b):
    """두 건물 사이에 낀 2층 간판건축(사진 ⑥ 가운데): 정면 전체를 낡은 동판·나무판으로 덮고 녹색 세로 쫄대,
    2층 나무 미닫이 유리창(뿌옇게), 1층 내린 셔터 + 바랜 노란 차양, 빈 나무 간판."""
    G, f0, L, full, gmin = _site(b)
    y0 = b["y"]; yb = y0 + 0.12; H = 6.4
    plinth(f0, L, full, gmin, yb)
    print(f"[doban] L={L:.2f} full={full:.2f} y0={y0:.2f}")
    fb(f0, "tin_rust", 0, (yb + H + yb) / 2, -full / 2, L, H, full, (0.9, 0.88, 0.85))
    hcol(f0, -L / 2, L / 2, -full, 0, yb - 1, yb + H)
    fb(f0, "doban", 0, yb + 2.6 + (H - 2.6) / 2, 0.03, L, H - 2.6, 0.05, (0.85, 0.78, 0.72))
    for e in range(int(L / 0.55) + 1):
        fb(f0, "paint_metal", -L / 2 + 0.1 + e * (L - 0.2) / int(L / 0.55), yb + 2.6 + (H - 2.6) / 2, 0.07, 0.04, H - 2.6, 0.03, (0.25, 0.5, 0.4))
    fb(f0, "wood_dark", 0, yb + 4.1, 0.12, 2.6, 1.3, 0.12, (0.45, 0.38, 0.3))                         # 2층 창틀
    fb(f0, "glass", 0, yb + 4.1, 0.19, 2.4, 1.1, 0.01)
    fb(f0, "interior", 0, yb + 4.1, 0.15, 2.4, 1.1, 0.01, (0.7, 0.68, 0.62))
    for e in range(5): fb(f0, "wood_dark", -1.2 + e * 0.6, yb + 4.1, 0.2, 0.04, 1.15, 0.03, (0.45, 0.38, 0.3))
    fb(f0, "tin_rust", 0, yb + 4.85, 0.35, 2.9, 0.04, 0.6, (0.7, 0.65, 0.6), rx=0.25)                 # 창 위 작은 차양
    fb(f0, "wood", 0, yb + 3.05, 0.1, 2.0, 0.55, 0.05, (0.88, 0.85, 0.75))                            # 빈 나무 간판
    fb(f0, "shutter", 0, yb + 1.15, 0.03, L - 0.4, 2.3, 0.05, (0.75, 0.72, 0.7))
    fb(f0, "cloth", 0, yb + 2.45, 0.4, L - 0.2, 0.04, 0.75, (0.85, 0.7, 0.25), rx=0.3)
    HERO_POLY.append(_grow(b["p"], 0.15))


def row_brown_panel(b):
    """갈색 세로 골판 5층(사진 ⑥ 오른쪽): 층마다 굵은 세로 기둥 사이 창 둘 + 창 아래 판 띠, 1층 큰 흰 간판 판(글자 없음),
    옆으로 굴뚝 배관, 옥상 실외기. 옆벽은 회색 콘크리트."""
    G, f0, L, full, gmin = _site(b)
    y0 = b["y"]; yb = y0 + 0.12; NF, FH = 5, 2.8; yt = yb + NF * FH
    plinth(f0, L, full, gmin, yb)
    print(f"[brown] L={L:.2f} full={full:.2f} y0={y0:.2f}")
    fb(f0, "apt_conc", 0, (yb + yt) / 2, -full / 2, L, yt - yb, full, (0.72, 0.72, 0.7))
    hcol(f0, -L / 2, L / 2, -full, 0, yb - 1, yt)
    fb(f0, "kakunami_brown", 0, (yb + FH + yt) / 2, 0.04, L - 0.3, yt - yb - FH, 0.05, (0.85, 0.78, 0.6))
    nb = max(2, int(L / 1.6))
    for e in range(nb + 1):
        fb(f0, "paint_metal", -L / 2 + 0.15 + e * (L - 0.3) / nb, (yb + FH + yt) / 2, 0.12, 0.14, yt - yb - FH, 0.14, (0.55, 0.48, 0.32))
    for k in range(1, NF):
        yk = yb + k * FH
        fb(f0, "paint_metal", 0, yk + 0.05, 0.11, L - 0.3, 0.12, 0.12, (0.55, 0.48, 0.32))
        for e in range(nb):
            uc_ = -L / 2 + 0.15 + (e + 0.5) * (L - 0.3) / nb
            winf(f0, uc_, yk + 1.5, (L - 0.3) / nb - 0.4, 1.3, True, 0.07)
    blank_sign(f0, 0, yb + 2.65, 0.15, L - 0.4, 0.8)
    fb(f0, "wood_dark", 0, yb + 1.1, 0.03, L - 0.8, 2.2, 0.05, (0.35, 0.28, 0.2))                    # 어두운 나무 입구
    fb(f0, "cloth", 0.3, yb + 1.4, 0.08, 0.9, 1.6, 0.02, (0.55, 0.45, 0.3))                         # 발(簾)
    HERO_LIGHTS.append(dict(pos=list(f0.P(0, yb + 2.2, 0.6)), color="#ffd6a0", range=2.5, energy=0.5, shadow=False))
    cyl("metal_light", f0.P(-L / 2 + 0.12, yb + 2.5, 0.25), (0, 1, 0), yt - yb - 1.5, 0.08, n=8, col=(0.8, 0.8, 0.8))   # 배기 굴뚝
    for k in range(2): ac_unit(f0, L / 2 - 1.0 - k * 1.1, yt + 0.3, -1.5)
    alley_clutter(G["back"], yb, NF, FH, 1.0, seed=260)
    HERO_POLY.append(_grow(b["p"], 0.15))


# ------------------------------------------------------------------ ⑦ 건물 사이 틈새(lot 226, 역 서쪽)
# 사진 ⑦: 두 건물 사이 폭 1.8 m 틈. 사람 사는 흔적 없이 부속품만 — 층층이 실외기, 굵은 은색 덕트가 꺾이며 올라가고,
# 환기 갓이 줄지어, 가는 배관·계량기, 위로 축 늘어진 전선 여러 가닥. 동쪽 큰길 → 서쪽 골목길(谷の縁)로 걸어서 지나감.
def cable(p0, p1, sag=0.4, r=0.012, n=8, m="wire"):
    """두 점 사이 늘어진 전선(포물선 근사)."""
    p0, p1 = np.array(p0, float), np.array(p1, float); pts = []
    for k in range(n + 1):
        t = k / n; q = p0 + (p1 - p0) * t; q[1] -= sag * 4 * t * (1 - t); pts.append(q)
    for a, b_ in zip(pts[:-1], pts[1:]):
        e = b_ - a; L_ = float(np.linalg.norm(e))
        cyl(m, tuple(a), tuple(e / L_), L_, r, n=4, col=(0.12, 0.12, 0.12), caps=False)


def rduct(face, u0, u1, y0, y1, o, w=0.42, dp=0.34, col=(0.74, 0.76, 0.78)):
    """각진 덕트 한 토막(세로면 u0=u1, 가로면 y0=y1) + 이음 띠."""
    if abs(u1 - u0) < 1e-3:
        fb(face, "metal_light", u0, (y0 + y1) / 2, o + dp / 2, w, y1 - y0, dp, col)
        for k in range(int((y1 - y0) / 1.1)):
            fb(face, "metal_light", u0, y0 + 0.55 + k * 1.1, o + dp / 2, w + 0.04, 0.05, dp + 0.04, (0.66, 0.68, 0.7))
    else:
        fb(face, "metal_light", (u0 + u1) / 2, y0, o + dp / 2, abs(u1 - u0) + w, w, dp, col)


def round_duct(face, u, y0, y1, o, r=0.15):
    """둥근 은색 덕트(세로) + 위아래 벽으로 꺾이는 팔꿈치."""
    cyl("metal_light", face.P(u, y0, o + r + 0.03), (0, 1, 0), y1 - y0, r, n=12, col=(0.8, 0.81, 0.82))
    for yy in (y0, y1):
        cyl("metal_light", face.P(u, yy, 0.0), (face.n[0], 0, face.n[1]), o + 2 * r + 0.03, r * 0.9, n=12, col=(0.78, 0.79, 0.8))
    for k in range(int((y1 - y0) / 1.0)):
        cyl("metal_light", face.P(u, y0 + 0.5 + k * 1.0, o + r + 0.03), (0, 1, 0), 0.05, r + 0.02, n=12, col=(0.68, 0.69, 0.7))


def gap_tall_wall(F, yb, yt, seed=7):
    """높은 쪽 벽(사진 오른쪽): 덕트 둘(중간에 옆으로 꺾임), 둥근 덕트, 층마다 환기 갓 줄, 가는 배관, 계량기·팬 상자.
    사람 머리 높이(2.2 m) 아래는 벽에서 0.38 m 안쪽만 차지 — 가운데 통로 남김."""
    rr = random.Random(seed); L_ = F.L; h = yt - yb
    du1, du2 = -L_ / 2 + 0.7, -L_ / 2 + 1.5
    rduct(F, du1, du1, yb + 0.4, yb + h * 0.45, 0.0)                       # 덕트 1: 반쯤 올라가 옆으로 꺾임
    rduct(F, du1, du1 + 0.6, yb + h * 0.45, yb + h * 0.45, 0.0)
    rduct(F, du1 + 0.6, du1 + 0.6, yb + h * 0.45, yt - 0.6, 0.0)
    rduct(F, du2 + 0.8, du2 + 0.8, yb + 2.4, yt - 1.2, 0.0, 0.36, 0.3)    # 덕트 2(위층부터)
    fb(F, "metal_light", du2 + 0.8, yb + 2.4, 0.25, 0.6, 0.5, 0.5, (0.7, 0.72, 0.74))   # 덕트 2 아래 팬 상자(머리 위)
    round_duct(F, L_ / 2 - 1.1, yb + 3.2, yt - 0.8, 0.02)
    pipe_run(F, -L_ / 2 + 0.25, yb, yt - 0.2, 0.08, 0.035)
    pipe_run(F, L_ / 2 - 0.35, yb, yt - 0.2, 0.08, 0.05, (0.8, 0.8, 0.78))
    pipe_run(F, 0.2, yb + 2.3, yt - 0.3, 0.1, 0.03, (0.9, 0.9, 0.88))
    round_duct(F, -0.35, yb + 2.6, yt - 2.0, 0.02, 0.12)
    rduct(F, 0.9, 0.9, yb + 2.5, yb + 7.5, 0.0, 0.3, 0.26, (0.7, 0.72, 0.74))
    NF = int(round(h / 2.85))
    for k in range(1, NF):
        yk = yb + k * 2.85
        for u in (0.25, 0.6, 1.25, 1.6, L_ / 2 - 0.55):                      # 환기 갓 줄(층마다 두 단)
            for dy in (1.2, 2.2):
                if rr.random() < 0.7: vent_hood(F, u + rr.uniform(-0.08, 0.08), yk + dy + rr.uniform(-0.15, 0.15))
        if k >= 2:                                                             # 위층 실외기(받침쇠)
            uu = rr.choice((-0.9, 0.3, 1.9))
            fb(F, "metal_fine", uu, yk + 0.18, 0.2, 0.85, 0.04, 0.4, (0.55, 0.56, 0.55)); ac_unit(F, uu, yk + 0.48, 0.03)
        for e in range(2):                                                     # 작은 상자·배선함
            fb(F, "plastic", rr.uniform(-L_ / 2 + 0.4, L_ / 2 - 0.4), yk + rr.uniform(0.4, 2.4), 0.06, 0.2, 0.26, 0.1, (0.84, 0.84, 0.8))
        fb(F, "pipe", 0.0, yk + 0.1, 0.06, L_ - 0.6, 0.06, 0.06, (0.85, 0.84, 0.8))           # 가로 배관
        if rr.random() < 0.5: fb(F, "metal_light", -0.4, yk + 1.3, 0.1, 0.3, 0.4, 0.18, (0.82, 0.82, 0.8))   # 점검 상자
    # 땅 가까이: 계량기 줄, 빨간 가스관, 회색 상자
    for e in range(3): fb(F, "plastic", 0.35 + e * 0.32, yb + 1.45, 0.07, 0.24, 0.32, 0.13, (0.86, 0.86, 0.84))
    fb(F, "paint_metal", 0.2, yb + 0.25, 0.05, L_ - 1.8, 0.07, 0.07, (0.72, 0.2, 0.16))
    fb(F, "metal_light", L_ / 2 - 0.6, yb + 0.6, 0.2, 0.7, 1.1, 0.38, (0.72, 0.74, 0.75))      # 배전 상자
    hcol(F, -L_ / 2, L_ / 2, -0.1, 0.4, yb - 0.5, yb + 2.3)


def gap_low_wall(F, yb, yt, seed=8):
    """낮은 쪽 벽(사진 왼쪽): 철 받침에 실외기 2단, 벽 받침쇠 실외기, 지붕까지 사다리, 함석 처마·빗물관."""
    rr = random.Random(seed); L_ = F.L
    u0 = -L_ / 2 + 1.1                                                     # 실외기 받침 2단
    def rack(uc, H_):
        for e in (-0.5, 0.5):
            for oo in (0.04, 0.4): fb(F, "metal_fine", uc + e, yb + H_ / 2, oo, 0.035, H_, 0.035, (0.55, 0.56, 0.55))
        for j in range(int(H_ / 0.85) + 1): fb(F, "metal_fine", uc, yb + 0.05 + j * 0.85, 0.22, 1.05, 0.035, 0.42, (0.55, 0.56, 0.55))
    rack(u0, 1.7)
    ac_unit(F, u0, yb + 0.45, 0.02, big=True); ac_unit(F, u0, yb + 1.3, 0.02, big=True)
    hcol(F, -L_ / 2, u0 + 1.75, -0.1, 0.42, yb - 0.5, yb + 2.6)
    rack(u0 + 1.2, 2.6)                                                   # 오른쪽 받침 3단
    for j in range(3): ac_unit(F, u0 + 1.2, yb + 0.35 + j * 0.85, 0.02, big=j == 0)
    for k in (1, 2):
        for u in (rr.uniform(-0.6, -0.1), 0.6, L_ / 2 - 1.2):
            fb(F, "metal_fine", u, yb + k * 2.8 + 0.18, 0.2, 0.85, 0.04, 0.4, (0.55, 0.56, 0.55))
            ac_unit(F, u, yb + k * 2.8 + 0.48, 0.03)
    ladder(F, L_ / 2 - 0.45, yb + 2.4, yt + 0.9, 0.2)
    fb(F, "tin_rust", 0, yt + 0.25, 0.3, L_ + 0.2, 0.04, 0.75, (0.7, 0.68, 0.64), rx=0.3)   # 처마(틈 위로 내민)
    fb(F, "metal_light", 0, yt + 0.05, 0.66, L_ + 0.2, 0.08, 0.08, (0.6, 0.6, 0.6))          # 물받이
    pipe_run(F, -L_ / 2 + 0.2, yb, yt - 0.25, 0.09, 0.04, (0.6, 0.6, 0.58))                          # 빗물관(벽에 붙임)
    fb(F, "pipe", -L_ / 2 + 0.2, yt - 0.12, 0.38, 0.07, 0.07, 0.6, (0.6, 0.6, 0.58), rx=-0.25)        # 물받이 → 벽으로 꺾임
    pipe_run(F, 0.9, yb, yt - 0.3, 0.06, 0.03, (0.85, 0.84, 0.8))
    for e in range(2): fb(F, "plastic", 1.3 + e * 0.3, yb + 1.5, 0.07, 0.24, 0.32, 0.13, (0.86, 0.86, 0.84))


def gap_through(b):
    """lot 226 을 남북 둘로 갈라 가운데 동서로 지나가는 틈새. 북쪽: 6층 회색 콘크리트(덕트 벽), 남쪽: 3층 낡은 집(실외기 벽).
    길 쪽(동)엔 작은 가게 셔터·빈 간판, 서쪽 골목길 쪽엔 창."""
    P = np.array(b["p"], float); c = P.mean(0)
    ax = (P[1] - P[0] + P[2] - P[3]) / 2; Ln = float(np.linalg.norm(ax)); ax = ax / Ln        # 남→북
    cx = (P[0] - P[3] + P[1] - P[2]) / 2; Wd = float(np.linalg.norm(cx)); cx = cx / Wd        # 서→동
    y0 = b["y"]; yb = y0 + 0.12; WA = 1.8; sa = -0.4
    hx = Wd / 2 - 0.15
    print(f"[gap] Ln={Ln:.2f} Wd={Wd:.2f} y0={y0:.2f} c={c.round(2)}")
    blds = []
    for side, NF, FH in ((1, 6, 2.85), (-1, 3, 2.8)):
        a0, a1 = sa + side * WA / 2, side * (Ln / 2 - 0.1)
        lo, hi = min(a0, a1), max(a0, a1); hu = (hi - lo) / 2
        cc = c + ax * (lo + hi) / 2
        F = faces_of(tuple(cc), tuple(ax), tuple(cx), hu, hx)                                 # 0:북 1:남 2:동 3:서
        yt = yb + NF * FH
        m, col = ("apt_conc", (0.74, 0.74, 0.72)) if side > 0 else ("plaster_3", (0.86, 0.84, 0.78))
        fb(F[0], m, 0, (yb + yt) / 2, -hu, 2 * hx, yt - yb, 2 * hu, col)
        fb(F[0], "stone_cut", 0, yb - 0.4, -hu, 2 * hx, 0.9, 2 * hu, (0.66, 0.66, 0.64))
        hcol(F[0], -hx, hx, -2 * hu, 0, yb - 1, yt)
        fb(F[0], m, 0, yt + 0.4, -0.08, 2 * hx, 0.8, 0.16, col)                               # 옥상 난간벽
        for k in range(1, NF):                                                                # 동·서 창
            for Fi in (F[2], F[3]): win_front(Fi, 0, yb + k * FH + 1.4, min(1.6, Fi.L - 1.2), 1.1, side < 0)
        for k in range(1, NF):
            if side > 0: win_front(F[0], 0.6, yb + k * FH + 1.4, 1.2, 1.0, False)
        fe = F[2]                                                                             # 동(큰길) 1층
        if side > 0:
            storefront(fe, -fe.L / 2 + 0.4, fe.L / 2 - 0.4, yb, 2.3, (0.3, 0.3, 0.3), lit=(1.25, 1.1, 0.9))
            blank_sign(fe, 0, yb + 2.7, 0.12, fe.L - 0.6, 0.6, (0.94, 0.93, 0.88))
            decal("signh", fe.P(0, yb + 2.7, 0.165), min(fe.L - 0.8, 2.3), min(fe.L - 0.8, 2.3) / 4, fe.r, 4)
        else:
            fb(fe, "shutter", 0, yb + 1.15, 0.03, fe.L - 0.6, 2.3, 0.05, (0.72, 0.72, 0.7))
            fb(fe, "cloth", 0, yb + 2.5, 0.35, fe.L - 0.3, 0.04, 0.65, (0.3, 0.42, 0.55), rx=0.3)
        blds.append((F, yt))
    (FN, ytN), (FS, ytS) = blds
    gap_tall_wall(FN[1], yb, ytN)                                                             # 북 건물의 남쪽 벽 = 틈 높은 벽
    gap_low_wall(FS[0], yb, ytS)                                                              # 남 건물의 북쪽 벽
    alley_clutter(FS[3], yb, 3, 2.8, 0.6, seed=2261)                                          # 남쪽 집 서쪽(226·230 사이 막다른 틈)
    # 바닥: 콘크리트 + 가운데 배수 뚜껑 줄, 어귀 낮은 턱
    G0 = mkface(tuple(c + ax * sa), tuple(ax), Wd)                                            # u: 동서(t), o: 남북
    fb(G0, "concrete", 0, y0 + 0.04, 0, Wd + 0.6, 0.08, WA, (0.62, 0.62, 0.6))
    fb(G0, "metal_fine_dark", 0, y0 + 0.085, 0.15, Wd, 0.01, 0.22, (0.3, 0.3, 0.3))
    # 머리 위 전선: 틈을 가로지르는 것 + 길게 따라가는 것
    rr = random.Random(226)
    for k in range(9):
        u = rr.uniform(-Wd / 2 + 0.4, Wd / 2 - 0.4); y1 = yb + rr.uniform(3.0, 10.0)
        cable(G0.P(u, y1, -WA / 2), G0.P(u + rr.uniform(-1.2, 1.2), y1 + rr.uniform(-0.8, 1.5), WA / 2), rr.uniform(0.15, 0.5))
    for k in range(3):
        o = rr.uniform(-0.6, 0.6); y1 = yb + 3.0 + k * 0.9
        cable(G0.P(-Wd / 2 - 0.5, y1 + 0.6, o), G0.P(Wd / 2 + 0.5, y1, o + rr.uniform(-0.3, 0.3)), 0.7 + k * 0.2)
    HERO_LIGHTS.append(dict(pos=list(G0.P(0.5, yb + 2.6, 0.5)), color="#ffe2b0", range=3.0, energy=0.45, shadow=False))
    gap_floor(G0, Wd, WA, y0, 226)
    fb(G0, "lamp", 0.5, yb + 2.75, 0.75, 0.12, 0.08, 0.12, (1.4, 1.3, 1.1))                  # 맨 전구 갓
    HERO_POLY.append(_grow(b["p"], 0.15))


# ------------------------------------------------------------------ ⑦' 줄지은 집 사이사이 틈새(자동)
# 상가·술집·町家·미니 건물이 벽을 맞대고 늘어선 곳: 맞닿은 쌍마다(한 집은 한 번만) 양쪽 벽을 GAP_TRIM 씩 안으로 밀어
# 폭 1.6 m 남짓 틈을 내고 부속품(덕트·환기 갓·실외기·배관·전선)을 채움. 뒤가 트였으면 지나갈 수 있음.
GAP_KINDS = ("shop", "mini", "bar", "machiya", "store", "apart", "kanban")
GAP_TRIM = 0.8
GAPS = []


def _lot_edges(P):
    P = np.array(P, float); c = P.mean(0)
    for k in range(len(P)):
        a, b_ = P[k], P[(k + 1) % len(P)]; e = b_ - a; L_ = float(np.linalg.norm(e)); n = np.array([e[1], -e[0]]) / L_
        if np.dot(n, (a + b_) / 2 - c) < 0: n = -n
        yield k, a, b_, n, L_


def gap_trim(B):
    C = [np.array(b["p"], float).mean(0) for b in B]
    used = set()
    for i, bi in enumerate(B):
        if bi["k"] not in GAP_KINDS or len(bi["p"]) != 4 or _hero_find(bi) or i in used: continue
        for j in range(i + 1, len(B)):
            bj = B[j]
            if i in used: break
            if j in used or bj["k"] not in GAP_KINDS or len(bj["p"]) != 4 or _hero_find(bj): continue
            if np.linalg.norm(C[i] - C[j]) > 16 or abs(bi["y"] - bj["y"]) > 0.4: continue
            for k, a, b_, n, L_ in _lot_edges(bi["p"]):
                hit = None
                for k2, a2, b2, n2, L2 in _lot_edges(bj["p"]):
                    if np.dot(n, n2) > -0.97: continue
                    gap = float(np.dot((a2 + b2) / 2 - (a + b_) / 2, n))
                    if not -0.3 < gap < 0.6: continue
                    t = (b_ - a) / L_; s = sorted([np.dot(a2 - a, t), np.dot(b2 - a, t)]); ov = min(L_, s[1]) - max(0, s[0])
                    if ov < 0.7 * min(L_, L2) or ov < 4: continue
                    dep = lambda P_: float(np.ptp(np.array(P_, float) @ n))
                    if min(dep(bi["p"]), dep(bj["p"])) < 4.6: continue
                    hit = (k2, n2); break
                if not hit: continue
                # 틈 가운데 선(네 꼭짓점 평균, 두 변 방향 평균)에서 양쪽 꼭짓점이 어디서나 GAP_TRIM 이상 떨어지게 —
                # 두 땅 변이 비스듬하거나 겹쳐 있어도 한쪽 끝만 좁아지지 않음
                Pi, Pj = np.array(bi["p"], float), np.array(bj["p"], float)
                ki2 = hit[0]
                V4 = np.array([Pi[k], Pi[(k + 1) % 4], Pj[ki2], Pj[(ki2 + 1) % 4]])
                c0 = V4.mean(0); nc = (n - np.array(hit[1])); nc = nc / np.linalg.norm(nc)       # i → j 쪽
                moves = []
                for P, idx, sg in ((Pi, (k, (k + 1) % 4), -1), (Pj, (ki2, (ki2 + 1) % 4), 1)):
                    for v in idx:
                        sd = float(np.dot(P[v] - c0, nc)) * sg
                        moves.append(max(0.0, GAP_TRIM - sd))
                if max(moves) > 2.2: continue
                walls = []
                for b, P, idx, sg in ((bi, Pi, (k, (k + 1) % 4), -1), (bj, Pj, (ki2, (ki2 + 1) % 4), 1)):
                    HERO_POLY.append(_grow(b["p"], 0.05))
                    for v in idx:
                        sd = float(np.dot(P[v] - c0, nc)) * sg
                        if sd < GAP_TRIM: P[v] += nc * sg * (GAP_TRIM - sd)
                    kk = idx[0]; nn = -nc * sg
                    b["p"] = [[float(x), float(z)] for x, z in P]
                    floors = max(1, int(round(b["h"] / 3.0))); yt = b["y"] + 0.15 + floors * 2.8
                    HERO_COL.append([[float(x), yy, float(z)] for x, z in P for yy in (b["y"] - 1.0, yt + 2.5)])
                    e0, e1 = P[kk], P[(kk + 1) % 4]
                    walls.append(dict(c=((e0 + e1) / 2).tolist(), n=[float(nn[0]), float(nn[1])], L=float(np.linalg.norm(e1 - e0)), y=b["y"], yt=yt))
                GAPS.append(dict(walls=walls, seed=i * 1000 + j, lots=[bi, bj]))
                used.update((i, j))
                print("gap", i, j, bi["k"], bj["k"], [round(float(v), 1) for v in (a + b_) / 2])
                break
    print("gaps", len(GAPS))


def gap_dress(g):
    wa, wb = g["walls"]
    if wa["yt"] < wb["yt"]: wa, wb = wb, wa
    Fa = mkface(tuple(wa["c"]), tuple(wa["n"]), wa["L"]); Fb = mkface(tuple(wb["c"]), tuple(wb["n"]), wb["L"])
    y0 = min(wa["y"], wb["y"]); yb = y0 + 0.12
    gap_tall_wall(Fa, wa["y"] + 0.12, wa["yt"], g["seed"])
    gap_low_wall(Fb, wb["y"] + 0.12, wb["yt"], g["seed"] + 1)
    W_ = float(np.dot(np.array(wb["c"]) - np.array(wa["c"]), wa["n"]))
    G0 = mkface(tuple(np.array(wa["c"]) + np.array(wa["n"]) * W_ / 2), tuple(wa["n"]), min(wa["L"], wb["L"]))
    fb(G0, "concrete", 0, y0 + 0.03, 0, G0.L, 0.06, W_ + 0.1, (0.6, 0.6, 0.58))
    gap_floor(G0, G0.L, W_, y0, g["seed"])
    rr = random.Random(g["seed"])
    for b in g["lots"]: gap_front(b, rr)
    for k in range(5):
        u = rr.uniform(-G0.L / 2 + 0.4, G0.L / 2 - 0.4); y1 = yb + rr.uniform(3.0, min(wa["yt"], wb["yt"]) + 1.0)
        cable(G0.P(u, y1, -W_ / 2), G0.P(u + rr.uniform(-1.0, 1.0), y1 + rr.uniform(-0.5, 1.0), W_ / 2), rr.uniform(0.15, 0.45))


AWN_COLS = [(0.72, 0.16, 0.13), (0.2, 0.35, 0.55), (0.25, 0.45, 0.3), (0.82, 0.62, 0.2), (0.5, 0.5, 0.52), (0.55, 0.25, 0.3)]


def gap_front(b, rr):
    """틈 낸 집은 Godot 설계도 처마·차양을 빼므로(hero_export rects) 줄인 폭에 맞춰 앞 차양·처마를 다시 붙임."""
    f0 = _hero_frame(b)["front"]; yb = b["y"] + 0.15; L_ = f0.L
    if b["k"] in ("shop", "bar", "store", "kanban"):
        col = rr.choice(AWN_COLS)
        fb(f0, "cloth", 0, yb + 2.55, 0.5, L_ - 0.2, 0.04, 1.0, col, rx=0.35)
        fb(f0, "cloth", 0, yb + 2.3, 0.98, L_ - 0.2, 0.25, 0.02, col)
        for e in (-1, 1): fb(f0, "metal_fine", e * (L_ / 2 - 0.15), yb + 2.5, 0.5, 0.025, 0.025, 1.0, (0.4, 0.4, 0.4))
    elif b["k"] == "machiya":
        fb(f0, "tin", 0, yb + 2.75, 0.45, L_ + 0.1, 0.05, 0.95, (0.35, 0.33, 0.32), rx=0.3)        # 1층 처마(낮은 함석)
        for e in range(int(L_ / 0.9) + 1): fb(f0, "wood_dark", -L_ / 2 + 0.1 + e * (L_ - 0.2) / max(1, int(L_ / 0.9)), yb + 2.6, 0.45, 0.06, 0.08, 0.9, (0.4, 0.3, 0.22))
    else:
        fb(f0, "concrete", 0, yb + 2.4, 0.4, min(1.8, L_ - 0.6), 0.1, 0.8, (0.75, 0.74, 0.72))     # 현관 차양


def gap_west(b):
    """lot 230: 226 틈새가 谷の縁 골목길을 건너 한 번 꺾여(북으로 1.4 m) 이어지는 둘째 틈. 끝(서쪽)은 비탈 위 난간 —
    좁은 틈 끝에서 아래 동네 지붕과 골짜기가 트여 보임. 북: 4층 회색 미장, 남: 2층 함석 처마 집. 틈 바닥은 비탈 위 돋운 돌 단."""
    P = np.array(b["p"], float); c = P.mean(0)
    ax = (P[1] - P[0] + P[2] - P[3]) / 2; Ln = float(np.linalg.norm(ax)); ax = ax / Ln
    cx = (P[0] - P[3] + P[1] - P[2]) / 2; Wd = float(np.linalg.norm(cx)); cx = cx / Wd
    y0 = b["y"]; yb = y0 + 0.12; WA = 1.6; sa = -0.6; hx = Wd / 2 - 0.15
    gmin = min(hg(*(c + cx * sx * Wd / 2 + ax * sy * Ln / 2)) for sx in (-1, 1) for sy in (-1, 1))
    print(f"[gapw] Ln={Ln:.2f} Wd={Wd:.2f} y0={y0:.2f} gmin={gmin:.2f}")
    blds = []
    for side, NF, FH, m, col in ((1, 4, 2.8, "plaster_grey2", (0.8, 0.8, 0.78)), (-1, 2, 2.8, "tin_rust", (0.85, 0.82, 0.78))):
        a0, a1 = sa + side * WA / 2, side * (Ln / 2 - 0.1)
        lo, hi = min(a0, a1), max(a0, a1); hu = (hi - lo) / 2
        F = faces_of(tuple(c + ax * (lo + hi) / 2), tuple(ax), tuple(cx), hu, hx)             # 0:북 1:남 2:동 3:서
        yt = yb + NF * FH
        fb(F[0], m, 0, (yb + yt) / 2, -hu, 2 * hx, yt - yb, 2 * hu, col)
        fb(F[0], "stone_cut", 0, (gmin - 0.3 + yb) / 2, -hu, 2 * hx, yb - gmin + 0.3, 2 * hu, (0.66, 0.66, 0.64))
        hcol(F[0], -hx, hx, -2 * hu, 0, gmin - 1, yt)
        for k in range(1, NF):
            for Fi in (F[2], F[3]): win_front(Fi, 0, yb + k * FH + 1.4, min(1.6, Fi.L - 1.2), 1.1, side < 0)
        win_front(F[3], 0, yb + 1.4, 1.4, 1.0, side < 0)
        if side > 0: fb(F[0], m, 0, yt + 0.4, -0.08, 2 * hx, 0.8, 0.16, col)
        else: fb(F[0], "tin", 0, yt + 0.6, -hu, 2 * hx + 0.5, 0.08, 2 * hu + 0.5, (0.45, 0.42, 0.4))  # 낮은 함석 지붕
        blds.append((F, yt))
    (FN, ytN), (FS, ytS) = blds
    gap_tall_wall(FN[1], yb, ytN, seed=230)
    gap_low_wall(FS[0], yb, ytS, seed=231)
    # 틈 바닥: 비탈 위로 돋운 돌 단 + 위 콘크리트, 걷기 충돌
    G0 = mkface(tuple(c + ax * sa), tuple(ax), Wd)                                            # u: 동서, o: 남북
    fb(G0, "stone_cut", 0, (gmin - 0.3 + y0) / 2, 0, Wd, y0 - gmin + 0.3, WA, (0.62, 0.62, 0.6))
    fb(G0, "concrete", 0, y0 + 0.03, 0, Wd + 0.4, 0.06, WA, (0.6, 0.6, 0.58))
    hcol(G0, -Wd / 2 - 0.2, Wd / 2 + 0.2, -WA / 2, WA / 2, gmin - 1, y0 + 0.06)
    gap_floor(G0, Wd - 1.5, WA, y0, 230)
    # 서쪽 끝: 비밀 반지하 계단(hero_alleys.py 霧屋)으로 이어지게 정면 난간을 비우고 남·북 짧은 문주만 둠
    ue = -Wd / 2 if np.dot(G0.t, cx) > 0 else Wd / 2
    for e in (-WA / 2 + 0.08, WA / 2 - 0.08):
        fb(G0, "metal_fine", ue, y0 + 0.55, e, 0.05, 1.1, 0.05, (0.5, 0.52, 0.5))
    ui = ue * 0.85
    cyl("pot", G0.P(ui, y0 + 0.06, WA / 2 - 0.25), (0, 1, 0), 0.3, 0.16, n=10, col=(0.55, 0.38, 0.3))
    rr = random.Random(230)
    for k in range(6):
        u = rr.uniform(-Wd / 2 + 0.4, Wd / 2 - 0.4); y1 = yb + rr.uniform(3.0, 7.0)
        cable(G0.P(u, y1, -WA / 2), G0.P(u + rr.uniform(-1.0, 1.0), y1 + rr.uniform(-0.5, 1.0), WA / 2), rr.uniform(0.15, 0.45))
    HERO_POLY.append(_grow(b["p"], 0.15))


CRATE_COLS = [(0.85, 0.7, 0.15), (0.75, 0.15, 0.12), (0.2, 0.35, 0.6), (0.3, 0.5, 0.3)]


def gap_floor(G, L_, W_, y0, seed):
    """틈 바닥 생활 흔적: 물웅덩이, 배수 뚜껑, 벽가 맥주 상자 더미·양동이·기댄 빗자루·묶은 쓰레기 봉투(사람은 안 보이고 흔적만)."""
    rr = random.Random(seed); y = y0 + 0.06
    for k in range(rr.randint(1, 2)):
        fb(G, "water", rr.uniform(-L_ / 2 + 1, L_ / 2 - 1), y + 0.003, rr.uniform(-0.15, 0.15), rr.uniform(0.6, 1.3), 0.006, rr.uniform(0.35, 0.6))
    fb(G, "metal_fine_dark", rr.uniform(-L_ / 4, L_ / 4), y + 0.004, 0, 0.4, 0.008, 0.4, (0.3, 0.3, 0.3))       # 배수 뚜껑
    side = rr.choice((-1, 1)); ob = side * (W_ / 2 - 0.28)
    u = rr.uniform(-L_ / 2 + 0.8, L_ / 2 - 0.8); col = rr.choice(CRATE_COLS)
    for j in range(rr.randint(1, 3)):
        fb(G, "plastic", u + rr.uniform(-0.03, 0.03), y + 0.15 + j * 0.3, ob, 0.45, 0.29, 0.33, col)        # 맥주 상자
    cyl("plastic", G.P(u + 0.55, y, ob), (0, 1, 0), 0.3, 0.14, 0.12, n=10, col=(0.3, 0.45, 0.65))            # 양동이
    fb(G, "wood", u - 0.5, y + 0.6, ob + side * 0.1, 0.03, 1.2, 0.03, (0.6, 0.48, 0.32), rx=side * 0.12)      # 기댄 빗자루
    fb(G, "cloth", u - 0.5, y + 0.08, ob + side * 0.02, 0.25, 0.14, 0.08, (0.45, 0.4, 0.3))
    if rr.random() < 0.7:
        u2 = rr.uniform(-L_ / 2 + 0.6, L_ / 2 - 0.6)
        blob("plastic", G.P(u2, y + 0.2, -ob * 0.95), (0.25, 0.22, 0.2), sub=1, rough=0.25, col=(0.92, 0.92, 0.88), seed=seed % 97)   # 쓰레기 봉투


def in_gap(x, z, pad=0.6):
    """틈새 골목(어귀 바깥 1.5 m 까지) 안이면 True — 전봇대·쓰레기장이 어귀를 막지 않게."""
    q = np.array([x, z])
    for g in GAPS:
        wa, wb = g["walls"]; ca, cb = np.array(wa["c"]), np.array(wb["c"]); n = np.array(wa["n"])
        c = (ca + cb) / 2; t = np.array([-n[1], n[0]]); W_ = abs(float(np.dot(cb - ca, n)))
        d = q - c
        if abs(float(np.dot(d, t))) < max(wa["L"], wb["L"]) / 2 + 1.5 and abs(float(np.dot(d, n))) < W_ / 2 + pad: return True
    return False



# ------------------------------------------------------------------ 상점가 ① 역 앞 아케이드(駅前通り, 1965)
# 설계도 판 지붕(평평한 판 + 6 m 기둥)을 대신: 크림색 칠 철골 기둥 6 m 간격, 아치 트러스, 젖빛 폴리카보네이트 아치 지붕(살 위),
# 트러스마다 매단 형광등 상자, 늘어뜨린 천 현수막(글자 없음), 양옆 초롱 줄, 기둥 스피커, 양 끝 입구 문 간판(전구 테두리·빈 판).
ARC_POLYS = []
ARC_STA = np.array([100.0, -54.0])
BANNER_COLS = [(0.85, 0.35, 0.45), (0.95, 0.75, 0.3), (0.35, 0.6, 0.75), (0.5, 0.75, 0.45)]


HERO_ARCADE_AAA = {}   # Godot 실시간 AAA 연출 좌표(볼류메트릭 광조·회전 사인폴·먼지 입자) → hero_v9z.json


def _arc_y(u, hw, ys, rise):
    return ys + rise * (1 - (u / hw) ** 2)


def arcade_build(roads):
    HERO_ARCADE_AAA.clear()
    HERO_ARCADE_AAA.update({"sunbeams": [], "barber_poles": [], "lanterns": [], "dust_center": None})
    for rd in roads:
        if rd["kind"] != "shotengai": continue
        P = np.array(rd["pts"], float)
        if np.linalg.norm(P - ARC_STA, axis=1).min() > 40: continue                   # 역 앞 토막만(서쪽은 깊은 처마 길)
        cs = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
        hw = rd["w"] / 2 + 0.5; rise = 1.3; NS = 10
        ss = np.linspace(0, cs[-1], int(cs[-1] / 3.0) + 1)
        st = []
        for s_ in ss:
            x, z = float(np.interp(s_, cs, P[:, 0])), float(np.interp(s_, cs, P[:, 1]))
            k = min(max(int(np.searchsorted(cs, s_)), 1), len(P) - 1); t = P[k] - P[k - 1]; t = t / np.linalg.norm(t)
            st.append((np.array([x, z]), t, hg(x, z)))
        print(f"[arcade] AAA L={cs[-1]:.1f} stations={len(st)} y={st[0][2]:.2f}..{st[-1][2]:.2f}")
        arcade_infill(P, cs, hw)
        us = np.linspace(-hw, hw, NS + 1)
        # 1) 아치 지붕 채광판 + 종방향 펄린 리브 + 양옆 청록 빗물 홈통(雨樋) + 바닥 연속 배수 그레이팅(側溝) & 화강석 연석!
        GUT_C = (0.14, 0.34, 0.30)
        for seg_i, ((c0, t0, y0), (c1, t1, y1)) in enumerate(zip(st[:-1], st[1:])):
            n0, n1 = np.array([-t0[1], t0[0]]), np.array([-t1[1], t1[0]])
            ys0, ys1 = y0 + 5.6, y1 + 5.6
            vs = []
            for c, n, ys in ((c0, n0, ys0), (c1, n1, ys1)):
                for u in us: vs.append((float(c[0] + n[0] * u), _arc_y(u, hw, ys, rise), float(c[1] + n[1] * u)))
            m = NS + 1
            prim("polycarb", vs, [(i, i + 1, m + i + 1, m + i) for i in range(NS)], (0.96, 0.97, 0.93))
            for u in us[::2]:
                a = Vector((c0[0] + n0[0] * u, _arc_y(u, hw, ys0, rise) - 0.04, c0[1] + n0[1] * u))
                b = Vector((c1[0] + n1[0] * u, _arc_y(u, hw, ys1, rise) - 0.04, c1[1] + n1[1] * u))
                cyl("metal_fine", a, b - a, (b - a).length, 0.028, n=4, col=(0.76, 0.78, 0.74), caps=False)
            # 양측 처마 빗물 홈통(雨樋) + 아케이드 바닥 양쪽 연속 배수 그레이팅(側溝グレーチング) & 화강석 경계석!
            for sd in (-1, 1):
                ga = Vector((c0[0] + n0[0] * sd * hw, ys0 - 0.08, c0[1] + n0[1] * sd * hw))
                gb = Vector((c1[0] + n1[0] * sd * hw, ys1 - 0.08, c1[1] + n1[1] * sd * hw))
                cyl("metal_dark", ga, gb - ga, (gb - ga).length, 0.085, n=6, col=GUT_C, caps=False)
                # 바닥 側溝 그레이팅(도로 중심에서 ±3.28m, 노면 위 밀착)
                ra = c0 + n0 * sd * (hw - 0.72); rb = c1 + n1 * sd * (hw - 0.72)
                rm = 0.5 * (ra + rb); dv = rb - ra; L_r = float(np.linalg.norm(dv))
                ym_g = 0.5 * (y0 + y1) + 0.255
                rr_g = rot(yaw_of(dv[0], dv[1]))
                box("metal_dark", (float(rm[0]), ym_g, float(rm[1])), (L_r - 0.04, 0.028, 0.28), rr_g, (0.36, 0.38, 0.40))
                # 그레이팅 바깥 화강석 테두리 연석
                ca_ = c0 + n0 * sd * (hw - 0.46); cb_ = c1 + n1 * sd * (hw - 0.46)
                cm_ = 0.5 * (ca_ + cb_)
                box("stone_cut", (float(cm_[0]), ym_g + 0.01, float(cm_[1])), (L_r + 0.02, 0.04, 0.22), rr_g, (0.76, 0.75, 0.71))
                # 중앙 모자이크 석재 산책로 보더 라인(도로 중심 ±1.05m, 일본 아케이드 특유 포장 패턴)
                la_ = c0 + n0 * sd * 1.05; lb_ = c1 + n1 * sd * 1.05
                lm_ = 0.5 * (la_ + lb_)
                box("stone_cut", (float(lm_[0]), ym_g + 0.002, float(lm_[1])), (L_r + 0.02, 0.022, 0.14), rr_g, (0.42, 0.44, 0.46))
            # 중앙 화강석 마름모 메달리온(3m 간격)
            cm_d = 0.5 * (c0 + c1); dv_d = c1 - c0
            ym_d = 0.5 * (y0 + y1) + 0.258
            box("stone_cut", (float(cm_d[0]), ym_d, float(cm_d[1])), (0.44, 0.020, 0.44), rot(yaw_of(dv_d[0], dv_d[1]) + math.pi / 4), (0.88, 0.84, 0.74))
            box("stone_cut", (float(cm_d[0]), ym_d + 0.004, float(cm_d[1])), (0.24, 0.020, 0.24), rot(yaw_of(dv_d[0], dv_d[1]) + math.pi / 4), (0.34, 0.46, 0.42))
            q = [c0 - t0 * 0.2 - n0 * (hw + 0.6), c1 + t1 * 0.2 - n1 * (hw + 0.6), c1 + t1 * 0.2 + n1 * (hw + 0.6), c0 - t0 * 0.2 + n0 * (hw + 0.6)]
            ARC_POLYS.append([[float(p[0]), float(p[1])] for p in q])
            # Godot 실시간 볼류메트릭 햇살 광조(God-rays) 배치점 기록(2칸마다 1줄기)
            if seg_i % 2 == 1 and seg_i < len(st) - 2:
                cm_b = 0.5 * (c0 + c1); ym_b = 0.5 * (y0 + y1)
                HERO_ARCADE_AAA["sunbeams"].append({
                    "pos": [round(float(cm_b[0]), 3), round(float(ym_b + 3.4), 3), round(float(cm_b[1]), 3)],
                    "yaw": round(float(math.atan2(t0[0], t0[1])), 4),
                    "h": 6.4,
                })
        mid_st = st[len(st) // 2]
        HERO_ARCADE_AAA["dust_center"] = [round(float(mid_st[0][0]), 2), round(float(mid_st[2] + 3.2), 2), round(float(mid_st[0][1]), 2)]

        # 2) 아치 트러스 기둥 · 화강석 주초/화분대 · 돌출 발광 간판(突き出し看板 24기!) · 글자 현수막 · 고급 쇼와 초롱(提灯)
        rr = random.Random(1965)
        PC = (0.80, 0.83, 0.76)       # 복고 아이보리-민트 철골
        TEAL_A = (0.13, 0.36, 0.31)   # 쇼와 아케이드 시그니처 딥틸
        GOLD_A = (0.88, 0.74, 0.38)
        BLADE_GLOWS = ["#ffcf86", "#88f0b8", "#a8c8ff", "#ffaa72", "#ffe08c", "#ff9eb8"]
        blade_idx = 0
        for k, (c, t, y) in enumerate(st):
            n = np.array([-t[1], t[0]]); ys = y + 5.6
            F = mkface(tuple(c), tuple(t), 2 * hw)                                       # u: 길 가로(±), o: 길 따라
            sgn = 1.0 if np.dot(F.t, n) > 0 else -1.0
            if k % 2 == 0 or k == len(st) - 1:                                            # 트러스 칸(6 m)
                for sd in (-1, 1):
                    u = sd * hw * sgn
                    # 기둥 본체 + 딥틸 장식 띠 + 화강석 주초 받침(타일/석재 몰딩) + 우수관(縦樋)
                    fb(F, "paint_metal", u, y + (ys - y) * 0.5, 0, 0.24, ys - y, 0.24, PC)
                    fb(F, "car_paint", u, y + 1.25, 0, 0.27, 0.16, 0.27, TEAL_A)
                    fb(F, "car_paint", u, ys - 0.18, 0, 0.28, 0.18, 0.28, TEAL_A)
                    fb(F, "stone_cut", u, y + 0.32, 0, 0.44, 0.64, 0.44, (0.68, 0.67, 0.63))
                    cyl("metal_dark", F.P(u + sd * sgn * 0.14, y, 0.12), (0, 1, 0), ys - y, 0.036, n=6, col=GUT_C)  # 세로 우수관
                    # 장식 철골 까치발 + 아치 모서리 거셋 링
                    fb(F, "paint_metal", u - sd * sgn * 0.42, ys - 0.35, 0, 0.84, 0.09, 0.11, TEAL_A)
                    fb(F, "paint_metal", u - sd * sgn * 0.24, ys - 0.62, 0, 0.48, 0.07, 0.09, GOLD_A)
                    # 기둥 하부 나무/타일 미니 화분 칼라(꽃피는 제라늄/수국 + 自転車/防犯 기둥 표지!)
                    if 0 < k < len(st) - 1:
                        pu = u - sd * sgn * 0.32
                        fb(F, "wood_dark", pu, y + 0.38, 0, 0.36, 0.34, 0.48, (0.42, 0.28, 0.18))
                        blob("leaf", F.P(pu, y + 0.64, 0), (0.20, 0.16, 0.24), sub=1, col=(0.24, 0.50, 0.26))
                        fc_p = ((0.90, 0.28, 0.32), (0.44, 0.62, 0.90), (0.96, 0.72, 0.20), (0.86, 0.46, 0.70))[(k + (1 if sd > 0 else 0)) % 4]
                        blob("cloth", F.P(pu, y + 0.76, 0.06), (0.11, 0.10, 0.11), sub=1, col=fc_p)
                        blob("cloth", F.P(pu, y + 0.74, -0.08), (0.10, 0.09, 0.10), sub=1, col=fc_p)
                        # 기둥에 붙인 소형 안전/상점가 문장(すずらん通り / 自転車は押して通行 / 防犯カメラ)
                        p_sub = (1, 3, 2)[(k // 2 + (1 if sd > 0 else 0)) % 3]
                        dsub(F.P(u, y + 2.05, 0.132), 0.34, 0.34, rot(F.yaw), 69, p_sub)
                        dsub(F.P(u, y + 2.05, -0.132), 0.34, 0.34, rot(F.yaw + math.pi), 69, p_sub)
                    if k % 4 == 0:                                                        # 기둥 안내방송 스피커
                        cyl("plastic", F.P(u - sd * sgn * 0.18, ys - 1.05, 0), (-sd * sgn * F.t[0], -0.3, -sd * sgn * F.t[1]), 0.26, 0.06, 0.14, n=10, col=(0.86, 0.86, 0.82))
                # 아치 트러스: 위 현 + 아래 현 + 사이 살
                for chord in (0.0, 0.40):
                    pts = [Vector(F.P(u * sgn, _arc_y(u, hw, ys, rise) - 0.08 - chord * (1 - abs(u) / hw * 0.6), 0)) for u in us]
                    for a, b in zip(pts[:-1], pts[1:]): cyl("paint_metal", a, b - a, (b - a).length, 0.038, n=6, col=PC, caps=False)
                    if chord: low = pts
                    else: up = pts
                for i in range(1, NS):
                    a, b = up[i], low[i + (1 if i % 2 else -1)]
                    cyl("paint_metal", a, b - a, (b - a).length, 0.022, n=4, col=PC, caps=False)
                # 중앙 천장 레트로 현수 형광등 기구(케이지 + 따뜻한 빛)
                ya = ys + rise - 0.48
                for e in (-1, 1): fb(F, "wire", e * 0.52, ya - 0.35, 0, 0.012, 0.70, 0.012)
                fb(F, "car_paint", 0, ya - 0.70, 0, 1.42, 0.10, 0.22, TEAL_A)
                fb(F, "lamp", 0, ya - 0.77, 0, 1.32, 0.04, 0.14, (1.45, 1.38, 1.24))
                if k % 4 == 0 and 0 < k < len(st) - 1:
                    HERO_LIGHTS.append(dict(pos=list(F.P(0, ya - 1.05, 0)), color="#ffe8c4", range=13.0, energy=0.82, shadow=False))
                # 양면 인쇄된 천장 세로 현수막(65[0..3]: 朝霧商店街 · 大売出し · 夏祭り · 歓迎一番街!)
                if 0 < k < len(st) - 1:
                    for e in (-1, 1):
                        u_b = e * 2.15 * sgn
                        yb_ = _arc_y(2.15, hw, ys, rise) - 0.45
                        b_sub = (k // 2 + (1 if e > 0 else 0)) % 4
                        fb(F, "wood_dark", u_b, yb_ + 0.02, 0, 0.76, 0.04, 0.04, (0.34, 0.24, 0.16))
                        fb(F, "wood_dark", u_b, yb_ - 1.12, 0, 0.76, 0.04, 0.04, (0.34, 0.24, 0.16))
                        fb(F, "cloth", u_b, yb_ - 0.55, 0, 0.70, 1.10, 0.014, (0.96, 0.94, 0.88))
                        dsub(F.P(u_b, yb_ - 0.55, 0.012), 0.68, 1.06, rot(F.yaw), 65, b_sub)
                        dsub(F.P(u_b, yb_ - 0.55, -0.012), 0.68, 1.06, rot(F.yaw + math.pi), 65, b_sub)
            # 3) 리듬감 넘치는 일본 아케이드 돌출 발광 간판 숲(突き出し看板, 12종 업종 × 양측 24기!)
            if 0 < k < len(st) - 1:
                for sd in (-1, 1):
                    if (k + (1 if sd > 0 else 0)) % 1 == 0:
                        u_col = sd * hw * sgn
                        u_in = u_col - sd * sgn * 0.62
                        yb_s = y + 3.25 + ((k * 3 + (1 if sd > 0 else 0)) % 3) * 0.38     # 높낮이 리듬 변주(3.25~4.01m)!
                        bh_s = 1.05 if (blade_idx % 2 == 0) else 0.82
                        bw_s = 0.62
                        cell_b = 62 + (blade_idx // 4) % 3; sub_b = blade_idx % 4
                        # 강철 2단 벽면 브래킷 + 발광 아크릴 간판 박스 + 양면 인쇄 데칼!
                        for dy_br in (-bh_s * 0.34, bh_s * 0.34):
                            fb(F, "metal_dark", u_col - sd * sgn * 0.30, yb_s + dy_br, 0, 0.62, 0.036, 0.036, (0.24, 0.26, 0.28))
                        fb(F, "metal_dark", u_in, yb_s, 0, bw_s + 0.06, bh_s + 0.06, 0.12, (0.22, 0.24, 0.26))
                        fb(F, "lamp", u_in, yb_s, 0, bw_s, bh_s, 0.135, (1.15, 1.12, 1.05))  # 은은한 아크릴 발광 테두리
                        dsub(F.P(u_in, yb_s, 0.074), bw_s - 0.02, bh_s - 0.02, rot(F.yaw), cell_b, sub_b)
                        dsub(F.P(u_in, yb_s, -0.074), bw_s - 0.02, bh_s - 0.02, rot(F.yaw + math.pi), cell_b, sub_b)
                        if blade_idx % 6 == 0:
                            HERO_LIGHTS.append(dict(pos=list(F.P(u_in, yb_s - 0.3, 0)), color=BLADE_GLOWS[blade_idx % len(BLADE_GLOWS)], range=7.5, energy=0.58, shadow=False))
                        blade_idx += 1
            # 4) 양옆 고급 쇼와 종이 초롱 줄(提灯: 나무 위·아래 갓 + 발광 붉은/크림 몸통 + 술)
            if k < len(st) - 1:
                c1, t1, y1 = st[k + 1]; n1 = np.array([-t1[1], t1[0]])
                for sd in (-1, 1):
                    p0 = np.array([c[0] + n[0] * sd * (hw - 0.42), y + 4.45, c[1] + n[1] * sd * (hw - 0.42)])
                    p1 = np.array([c1[0] + n1[0] * sd * (hw - 0.42), y1 + 4.45, c1[1] + n1[1] * sd * (hw - 0.42)])
                    cable(p0, p1, 0.24, 0.007, n=6)
                    for j in range(1, 4):
                        tt = j / 4; q = p0 + (p1 - p0) * tt; q[1] -= 0.24 * 4 * tt * (1 - tt) + 0.24
                        is_red = (j + k) % 2 == 0
                        cyl("lantern_red" if is_red else "lantern_gold", tuple(q), (0, 1, 0), 0.28, 0.115, n=10, col=(1.0, 1.0, 1.0))
                        cyl("wood_dark", (q[0], q[1] + 0.27, q[2]), (0, 1, 0), 0.032, 0.082, n=8, col=(0.16, 0.12, 0.10))  # 위 갓
                        cyl("wood_dark", (q[0], q[1] - 0.028, q[2]), (0, 1, 0), 0.032, 0.082, n=8, col=(0.16, 0.12, 0.10)) # 아래 갓
                        cyl("metal_dark", (q[0], q[1] - 0.12, q[2]), (0, 1, 0), 0.10, 0.013, n=5, col=(0.18, 0.16, 0.16)) # 아래 술
                        if j == 2 and k % 3 == 0:
                            HERO_ARCADE_AAA["lanterns"].append([round(float(q[0]), 2), round(float(q[1]), 2), round(float(q[2]), 2)])

        # 5) 양 끝 웅장한 쇼와 아르데코 입구 문 아치(朝霧駅前商店街 / いらっしゃいませ あさぎり一番街 + 매달린 양면 아케이드 시계 + 전구 줄!)
        for gate_i, (c, t, y) in enumerate((st[0], st[-1])):
            F = mkface(tuple(c), tuple(t), 2 * hw); ys = y + 5.6
            out_s = -1.0 if gate_i == 0 else 1.0                                          # st[0] 바깥=-o(역쪽), st[-1] 바깥=+o(숙바쪽)
            # 딥틸 본체 + 금색 몰딩 테두리 + 상단 계단식 왕관 장식
            fb(F, "car_paint", 0, ys + 0.62, 0, 2 * hw + 0.55, 1.48, 0.34, TEAL_A)
            fb(F, "car_paint", 0, ys + 1.46, 0, 2 * hw - 1.2, 0.26, 0.30, GOLD_A)
            fb(F, "car_paint", 0, ys + 1.66, 0, 2 * hw - 3.0, 0.18, 0.26, TEAL_A)
            # 바깥면 대형 朝霧駅前商店街(cell 60) + 안쪽면 いらっしゃいませ あさぎり一番街(cell 61)!
            r_out = rot(F.yaw if out_s > 0 else F.yaw + math.pi)
            r_in = rot(F.yaw + math.pi if out_s > 0 else F.yaw)
            decal("hero", F.P(0, ys + 0.62, out_s * 0.182), 2 * hw - 0.8, 1.26, r_out, 60)
            decal("hero", F.P(0, ys + 0.62, -out_s * 0.182), 2 * hw - 0.8, 1.26, r_in, 61)
            # 입구 아치 중앙에 황동 봉으로 매달린 양면 쇼와 아케이드 시계(cell 69[0])!
            fb(F, "metal_dark", -0.22, ys - 0.32, 0, 0.035, 0.45, 0.035, GOLD_A)
            fb(F, "metal_dark", 0.22, ys - 0.32, 0, 0.035, 0.45, 0.035, GOLD_A)
            cyl("car_paint", F.P(0, ys - 0.66, -0.09), (F.n[0], 0, F.n[1]), 0.18, 0.44, n=18, col=TEAL_A)
            ddisc(F.P(0, ys - 0.66, 0.098), 0.39, rot(F.yaw), 69, 0)
            ddisc(F.P(0, ys - 0.66, -0.098), 0.39, rot(F.yaw + math.pi), 69, 0)
            # 상·하단 따뜻한 마키 전구 줄(20구) + 입구 조명
            for e in range(19):
                u_m = -hw - 0.10 + e * (2 * hw + 0.20) / 18
                for oo in (0.19, -0.19):
                    for yy in (ys - 0.08, ys + 1.32):
                        cyl("lamp", F.P(u_m, yy, oo), (F.n[0], 0, F.n[1]), 0.025, 0.042, n=6, col=(1.55, 1.32, 0.82))
            HERO_LIGHTS.append(dict(pos=list(F.P(0, ys - 0.2, out_s * 0.9)), color="#ffd690", range=12.0, energy=1.15, shadow=False))

        # 6) AAA 히어로 거리 가구 & 생활 랜드마크(중앙 6.5m 보행 통로 100% 개방, 기둥 옆 틈새에만 정밀 배치!)
        # (a) 공중전화 부스 다음 칸(st[2], u = +hw - 0.46, 본두부점 카운터 간섭 0!): 조명 달린 아케이드 종합 안내도(66) + 이벤트 포스터 진열장(67)!
        if len(st) >= 8:
            c1, t1, y1 = st[1]; F1 = mkface(tuple(c1), tuple(t1), 2 * hw)
            c2, t2, y2 = st[2]; F2 = mkface(tuple(c2), tuple(t2), 2 * hw)
            u_k = hw - 0.44
            fb(F2, "car_paint", u_k, y2 + 1.15, 0.85, 0.16, 2.20, 1.55, TEAL_A)
            fb(F2, "car_paint", u_k, y2 + 2.28, 0.85, 0.28, 0.12, 1.65, GOLD_A)
            decal("hero", F2.P(u_k - 0.088, y2 + 1.58, 0.85), 1.44, 0.52, rot(F2.yaw - math.pi / 2), 66)  # 商店街ご案内マップ!
            decal("hero", F2.P(u_k - 0.088, y2 + 0.96, 0.85), 1.44, 0.56, rot(F2.yaw - math.pi / 2), 67)  # 이벤트 포스터 3연작!
            HERO_LIGHTS.append(dict(pos=list(F2.P(u_k - 0.45, y2 + 2.0, 0.85)), color="#fff0d0", range=5.5, energy=0.75, shadow=False))
            hcol(F2, u_k - 0.10, u_k + 0.10, 0.05, 1.65, y2, y2 + 2.3)

            # (b) 반대편(u = +3.45, st[1]): 레트로 유리·붉은 테두리 공중전화 부스(公衆電話ボックス, 내부 녹색 전화기+조명!)
            u_p = hw - 0.50
            fb(F1, "car_paint", u_p, y1 + 0.10, 0.85, 0.88, 0.16, 0.88, (0.72, 0.72, 0.70))
            fb(F1, "car_paint", u_p, y1 + 2.26, 0.85, 0.94, 0.22, 0.94, (0.82, 0.18, 0.16))  # 붉은 지붕띠
            decal("hero", F1.P(u_p - 0.478, y1 + 2.26, 0.85), 0.82, 0.20, rot(F1.yaw - math.pi / 2), 19)  # 公衆電話!
            for du_p in (-0.42, 0.42):
                for do_p in (0.43, 1.27):
                    fb(F1, "car_paint", u_p + du_p, y1 + 1.18, do_p, 0.05, 2.08, 0.05, (0.82, 0.18, 0.16))
            fb(F1, "glass_clear", u_p + 0.42, y1 + 1.18, 0.85, 0.02, 1.98, 0.80)
            fb(F1, "glass_clear", u_p, y1 + 1.18, 0.43, 0.80, 1.98, 0.02)
            fb(F1, "glass_clear", u_p, y1 + 1.18, 1.27, 0.80, 1.98, 0.02)
            fb(F1, "wood", u_p + 0.18, y1 + 0.92, 0.85, 0.42, 0.05, 0.65, (0.58, 0.46, 0.30))   # 전화번호부 선반
            fb(F1, "car_paint", u_p + 0.24, y1 + 1.28, 0.85, 0.24, 0.36, 0.28, (0.14, 0.56, 0.28))  # 녹색 공중전화 본체!
            fb(F1, "lamp", u_p, y1 + 2.12, 0.85, 0.42, 0.04, 0.42, (1.1, 1.25, 1.05))
            HERO_LIGHTS.append(dict(pos=list(F1.P(u_p, y1 + 1.95, 0.85)), color="#e0ffe8", range=4.5, energy=0.65, shadow=False))
            hcol(F1, u_p - 0.46, u_p + 0.46, 0.39, 1.31, y1, y1 + 2.35)

            # (c) 아케이드 중간 기둥(st[4], st[8]): 삼나무·주철 휴식 벤치 2조 + 3구 분리수거함 + 회전 이발소 사인폴(理容サインポール)!
            for b_st, b_sd in ((4, -1), (8, 1)):
                cb, tb, yb_s = st[b_st]; Fb = mkface(tuple(cb), tuple(tb), 2 * hw)
                ub = b_sd * (hw - 0.46)
                fb(Fb, "wood", ub, yb_s + 0.44, 0.95, 0.46, 0.06, 1.55, (0.60, 0.44, 0.26))
                fb(Fb, "wood", ub + b_sd * 0.20, yb_s + 0.78, 0.95, 0.05, 0.34, 1.55, (0.60, 0.44, 0.26))
                for dob in (0.32, 1.58):
                    fb(Fb, "metal_dark", ub, yb_s + 0.24, dob, 0.44, 0.44, 0.06, (0.20, 0.22, 0.24))
                hcol(Fb, ub - 0.26, ub + 0.26, 0.16, 1.74, yb_s, yb_s + 0.85)
                # 벤치 옆 3구 스테인리스 거리 분리수거함
                for ti_, tc_ in enumerate(((0.82, 0.24, 0.20), (0.22, 0.46, 0.76), (0.26, 0.58, 0.34))):
                    fb(Fb, "metal_light", ub, yb_s + 0.38, -0.55 - ti_ * 0.38, 0.34, 0.72, 0.32, (0.86, 0.88, 0.88))
                    fb(Fb, "car_paint", ub, yb_s + 0.76, -0.55 - ti_ * 0.38, 0.36, 0.06, 0.34, tc_)
            # 이발소 회전 사인폴(st[6] 기둥 브래킷, Godot 에서 실시간 회전!)
            c6, t6, y6 = st[6]; F6 = mkface(tuple(c6), tuple(t6), 2 * hw)
            bp_pos = F6.P(-hw + 0.46, y6 + 1.55, 0.30)
            fb(F6, "metal_light", -hw + 0.22, y6 + 2.02, 0.30, 0.48, 0.04, 0.04, (0.82, 0.84, 0.86))
            fb(F6, "metal_light", -hw + 0.22, y6 + 1.08, 0.30, 0.48, 0.04, 0.04, (0.82, 0.84, 0.86))
            cyl("metal_light", (bp_pos[0], y6 + 2.00, bp_pos[2]), (0, 1, 0), 0.14, 0.12, 0.04, n=12, col=(0.86, 0.88, 0.90))
            cyl("metal_light", (bp_pos[0], y6 + 0.98, bp_pos[2]), (0, 1, 0), 0.14, 0.04, 0.12, n=12, col=(0.86, 0.88, 0.90))
            HERO_ARCADE_AAA["barber_poles"].append([round(float(bp_pos[0]), 3), round(float(bp_pos[1]), 3), round(float(bp_pos[2]), 3)])
            HERO_LIGHTS.append(dict(pos=[float(bp_pos[0]), float(bp_pos[1]), float(bp_pos[2])], color="#dceeff", range=4.5, energy=0.60, shadow=False))
        print(f"[arcade] AAA props built: blades={blade_idx}, sunbeams={len(HERO_ARCADE_AAA['sunbeams'])}, barber={len(HERO_ARCADE_AAA['barber_poles'])}")



# ------------------------------------------------------------------ 상점가 ② 아케이드 빈 땅 메우기: 작은 가게 줄
# 아케이드 양옆 빈 땅(길·집·비탈 아님)에 間口 3.6~5.4 m 2·3층 간판건축 가게를 붙여 줄을 채움. 가게마다 지어낸 간판(atlas signh)과
# 종류에 맞는 앞 진열(생선 얼음판·두부 물통·책 선반·옷걸이·전기 상자·커피 견본장·약 상자·쇠붙이 양동이·과자 유리장·시계 진열).
SHOP_TYPES = [("fish", 7), ("tofu", 6), ("books", 34), ("cafe", 42), ("pharm", 4), ("clothes", 41), ("elec", 10), ("hard", 15),
              ("sweets", 37), ("clock", 13), ("diner", 53), ("craft", 0)]
FACADES = [("tw_shihan_kon", (1, 1, 1)), ("doban", (0.85, 0.8, 0.74)), ("plaster_3", (0.93, 0.9, 0.82)), ("kakunami_brown", (0.85, 0.8, 0.65)),
           ("plaster_grey2", (0.82, 0.84, 0.82)), ("tw_kouguchi_chairo", (1, 1, 1)), ("lithin", (0.92, 0.88, 0.8))]
INFILL = []


def _in_any(x, z):
    if in_bldg(x, z, 0.15): return True
    for Q in INFILL:
        if _inpoly(x, z, Q): return True
    return False


def arcade_infill(P, cs, hw):
    rr = random.Random(77); ti = 0
    front = hw + 0.35
    for side in (-1, 1):
        s_ = 2.5
        while s_ < cs[-1] - 3.0:
            W = rr.choice((3.6, 4.5, 4.5, 5.4)); D = rr.choice((6.0, 7.0, 8.0))
            sm = s_ + W / 2
            if sm > cs[-1] - 2.0: break
            x, z = float(np.interp(sm, cs, P[:, 0])), float(np.interp(sm, cs, P[:, 1]))
            k = min(max(int(np.searchsorted(cs, sm)), 1), len(P) - 1); t = P[k] - P[k - 1]; t = t / np.linalg.norm(t); n = np.array([-t[1], t[0]]) * side
            c = np.array([x, z]); y0 = hg(x, z)
            ok = None
            for D_ in (D, 6.0, 5.0, 4.2, 3.2, 2.6):
                pts = [c + t * (uu * W / 2) + n * (front + dd * D_) for uu in (-1, -0.5, 0, 0.5, 1) for dd in (0.02, 0.35, 0.7, 1.0)]
                if any(_in_any(*q) for q in pts): continue
                if any(road_dist(*q) < 0.25 for q in pts): continue
                hs = [hg(*q) for q in pts]
                if max(hs) - min(hs) > 4.5 or abs(hs[0] - y0) > 0.4: continue
                ok = D_; break
            if ok is None: s_ += 0.5; continue
            D = ok
            Q = [c + t * (-W / 2) + n * front, c + t * (W / 2) + n * front, c + t * (W / 2) + n * (front + D), c + t * (-W / 2) + n * (front + D)]
            INFILL.append([tuple(map(float, q)) for q in Q])
            for q in Q: BLDG.setdefault((int(q[0] // 8), int(q[1] // 8)), []).append(INFILL[-1])
            F = mkface(tuple(c + n * front), tuple(-n), W)
            kind, idx = SHOP_TYPES[ti % len(SHOP_TYPES)]; ti += 1
            gmin = min(hg(*q) for q in Q)
            infill_shop(F, W, D, y0, gmin, kind, idx, rr)
            print(f"[infill] side={side} s={sm:.1f} W={W} D={D} {kind}")
            s_ += W + 0.05
    # 이미 있는 가게 벽 중 아케이드를 마주 보는 면 앞에도 진열(가게 앞이 텅 비지 않게)
    kinds = ("cafe", "clothes", "books", "pharm", "sweets", "elec")
    ki = 0
    for b in globals()["D"]["B"]:
        if b.get("k") not in ("shop", "store", "kanban"): continue
        p = np.array(b["p"], float); cen = p.mean(axis=0)
        for i in range(len(p)):
            a, e2 = p[i], p[(i + 1) % len(p)]; m = (a + e2) / 2; ev = e2 - a; L = float(np.linalg.norm(ev))
            if L < 3.0: continue
            best = None
            for j in range(len(P) - 1):
                t = P[j + 1] - P[j]; Lt = float(np.linalg.norm(t)); t = t / Lt
                s0 = float(np.clip((m - P[j]) @ t, 0, Lt)); dd = float(np.linalg.norm(m - (P[j] + t * s0)))
                if best is None or dd < best[0]: best = (dd, t)
            dd, t = best
            if dd > hw + 0.6 or abs(ev @ t) / L < 0.9: continue
            n = np.array([-ev[1], ev[0]]) / L
            if n @ (m - cen) < 0: n = -n
            F = mkface((float(m[0]), float(m[1])), (float(n[0]), float(n[1])), L)
            kind = kinds[ki % len(kinds)]; ki += 1
            yb = hg(*m) + 0.08
            if not _hero_find(b):
                _aaa_showcase(F, min(L - 0.4, 5.4), yb, kind, rr, overlay=True)
            shop_display(F, min(L - 0.6, 5.0), yb, kind, rr)
            for e in (-1, 1):                                                                  # 맥주 상자·화분 한두 개
                if rr.random() < 0.6:
                    u = e * (L / 2 - 0.45)
                    if rr.random() < 0.5: fb(F, "plastic", u, yb + 0.15, 0.3, 0.45, 0.3, 0.35, rr.choice(CRATE_COLS))
                    else:
                        cyl("pot", F.P(u, yb - 0.08, 0.3), (0, 1, 0), 0.35, 0.18, n=10, col=(0.55, 0.38, 0.28))
                        blob("leaf", F.P(u, yb + 0.55, 0.3), (0.25, 0.3, 0.25), sub=1, col=(0.42, 0.58, 0.33))
            print(f"[infill] 기존 가게 앞 {kind} L={L:.1f} at {m.round(1)}")


def infill_shop(F, W, D, y0, gmin, kind, idx, rr):
    yb = y0 + 0.1; NF = rr.choice((2, 2, 3)); FH = 2.85; yt = yb + NF * FH
    wall, wc = rr.choice((("plaster_grey", (0.85, 0.84, 0.8)), ("tin_rust", (0.85, 0.82, 0.78)), ("plaster", (0.92, 0.9, 0.85))))
    fm, fc = rr.choice(FACADES)
    fb(F, wall, 0, (yb + yt) / 2, -D / 2, W, yt - yb, D, wc)
    fb(F, "stone_cut", 0, (gmin - 0.3 + yb) / 2, -D / 2, W, yb - gmin + 0.3, D, (0.66, 0.66, 0.64))
    hcol(F, -W / 2, W / 2, -D, 0, gmin - 1, yt + 1.0)
    fb(F, fm, 0, (yb + 3.2 + yt + 0.9) / 2, 0.06, W, yt + 0.9 - yb - 3.2, 0.12, fc)             # 간판건축 앞 판(위층 + 난간벽까지)
    fb(F, "metal_light", 0, yt + 0.92, 0.08, W + 0.04, 0.06, 0.18, (0.7, 0.7, 0.68))               # 앞 판 갓
    for k in range(1, NF):
        winf(F, 0, yb + k * FH + 1.45, min(2.6, W - 1.0), 1.2, rr.random() < 0.5, 0.12)
    # 1층: 간판 판 + 가게 입
    fb(F, "metal_dark", 0, yb + 2.95, 0.14, W - 0.1, 0.62, 0.08, (0.3, 0.3, 0.3))
    decal("signh", F.P(0, yb + 2.95, 0.185), min(W - 0.4, 3.2), min(W - 0.4, 3.2) / 4, F.r, idx)
    open_front = kind in ("fish", "tofu", "hard", "diner")
    if open_front:                                                                             # 문 활짝: 안 밝게 + 위 말아 올린 셔터 상자 + 4폭 노렌(暖簾)!
        fb(F, "plaster", 0, yb + 1.25, 0.03, W - 0.3, 2.5, 0.02, (0.88, 0.86, 0.8))            # 밝은 안벽
        for j in range(3): fb(F, "wood", 0, yb + 0.6 + j * 0.55, 0.12, W - 0.6, 0.04, 0.18, (0.55, 0.45, 0.33))   # 안 선반
        fb(F, "lamp", 0, yb + 2.3, 0.2, W - 0.8, 0.05, 0.08, (1.0, 1.0, 0.95))                 # 형광등
        fb(F, "shutter", 0, yb + 2.5, 0.05, W - 0.2, 0.22, 0.2, (0.7, 0.7, 0.68))
        noren_col = {"fish": (0.14, 0.28, 0.52), "tofu": (0.92, 0.90, 0.84), "diner": (0.76, 0.22, 0.18)}.get(kind, (0.24, 0.36, 0.28))
        n_nr = max(3, int((W - 0.4) / 0.72)); nw = (W - 0.5) / n_nr
        for kn in range(n_nr):
            un = -(W - 0.5) * 0.5 + (kn + 0.5) * nw
            fb(F, "cloth", un, yb + 2.12, 0.18, nw - 0.06, 0.58, 0.015, noren_col)             # 4폭 노렌(暖簾)
        for e in (-1, 1): fb(F, "plaster_grey", e * (W / 2 - 0.08), yb + 1.25, 0.06, 0.16, 2.5, 0.12, (0.6, 0.6, 0.58))
    else:
        _aaa_showcase(F, W - 0.35, yb, kind, rr, overlay=False)
    # 2색 줄무늬 쇼와 캔버스 차양(テント庇) + 좌·우 금속 크랭크 암!
    awn_c1 = rr.choice(((0.74, 0.22, 0.18), (0.16, 0.40, 0.30), (0.18, 0.30, 0.54), (0.78, 0.48, 0.16)))
    n_st = max(4, int(W / 0.55)); sw_a = (W - 0.2) / n_st
    for ks in range(n_st):
        us_a = -(W - 0.2) * 0.5 + (ks + 0.5) * sw_a
        fb(F, "cloth", us_a, yb + 2.58, 0.44, sw_a + 0.005, 0.032, 0.78, awn_c1 if ks % 2 == 0 else (0.95, 0.92, 0.84), rx=0.3)
    for ea in (-1, 1):
        fb(F, "metal_dark", ea * (W * 0.46), yb + 2.40, 0.42, 0.035, 0.035, 0.76, (0.30, 0.32, 0.34), rx=0.3)
    shop_display(F, W, yb, kind, rr)


def _aaa_showcase(F, W, yb, kind, rr, overlay=False):
    """따뜻한 내부 조명이 비치는 AAA 쇼와 가게 진열창(ショーウィンドウ): 검은 유리 대신 발광 배경+목재 선반+상품+유리+목재 살."""
    o0 = 0.07 if overlay else 0.02
    h_w = 1.92; y0_w = yb + 0.52
    # 1) 따뜻한 내부 조명 배경(shop_glow) + 상단 펜던트 등기구
    tint_bg = {"cafe": (1.0, 0.90, 0.72), "books": (0.98, 0.92, 0.78), "pharm": (0.92, 0.98, 0.94),
               "clothes": (1.0, 0.94, 0.88), "sweets": (1.0, 0.92, 0.80), "clock": (0.96, 0.94, 0.86),
               "elec": (0.90, 0.95, 1.0)}.get(kind, (0.98, 0.92, 0.80))
    fb(F, "shop_glow", 0, y0_w + h_w * 0.5, o0, W - 0.14, h_w - 0.08, 0.025, tint_bg)
    # 2) 목재 진열 선반 2단 + 업종별 알록달록 실내 상품 실루엣 + 따뜻한 천장 펜던트 등 2기
    for sy in (y0_w + 0.55, y0_w + 1.18):
        fb(F, "wood_dark", 0, sy, o0 + 0.04, W - 0.24, 0.035, 0.09, (0.40, 0.28, 0.18))
    n_it = max(4, int(W * 2.4))
    pal = ((0.84, 0.26, 0.22), (0.24, 0.44, 0.74), (0.94, 0.78, 0.30), (0.28, 0.58, 0.38), (0.92, 0.88, 0.82), (0.68, 0.40, 0.24))
    for k_i in range(n_it):
        ui = -(W - 0.55) * 0.5 + k_i * (W - 0.55) / max(1, n_it - 1)
        sy = y0_w + (0.72 if k_i % 2 == 0 else 1.33)
        ih = rr.uniform(0.16, 0.32); iw = rr.uniform(0.10, 0.22)
        fb(F, "car_paint" if kind in ("elec", "clock", "pharm") else "cloth", ui, sy, o0 + 0.055, iw, ih, 0.06, pal[(k_i + len(kind)) % len(pal)])
    for pl_u in (-W * 0.26, W * 0.26):
        cyl("lantern_gold", F.P(pl_u, y0_w + h_w - 0.26, o0 + 0.06), (0, 1, 0), 0.12, 0.08, 0.03, n=8)
    # 3) 외곽 목재 창틀 + 격자 살 + 투명 유리(glass_clear) + 하부 우드 허리판
    fb(F, "wood_dark", 0, yb + 0.26, o0 + 0.04, W, 0.52, 0.08, (0.34, 0.24, 0.16))
    fb(F, "glass_clear", 0, y0_w + h_w * 0.5, o0 + 0.10, W - 0.10, h_w - 0.04, 0.01)
    mulls = max(3, int(W / 1.15))
    for em in range(mulls + 1):
        um = -W * 0.5 + em * W / mulls
        fb(F, "wood_dark", um, y0_w + h_w * 0.5, o0 + 0.11, 0.065, h_w + 0.04, 0.06, (0.30, 0.20, 0.14))
    for yy_f in (y0_w, y0_w + h_w):
        fb(F, "wood_dark", 0, yy_f, o0 + 0.11, W + 0.04, 0.075, 0.07, (0.30, 0.20, 0.14))
    # 4) 상단 짧은 장식 노렌 또는 줄무늬 처마 + 은은한 진열창 쏟아짐 조명
    if overlay:
        awn_c = rr.choice(((0.16, 0.38, 0.30), (0.72, 0.24, 0.20), (0.20, 0.30, 0.52), (0.64, 0.42, 0.18)))
        n_s2 = max(4, int(W / 0.6)); sw2 = W / n_s2
        for ks in range(n_s2):
            us2 = -W * 0.5 + (ks + 0.5) * sw2
            fb(F, "cloth", us2, yb + 2.52, o0 + 0.32, sw2 + 0.005, 0.03, 0.58, awn_c if ks % 2 == 0 else (0.95, 0.92, 0.84), rx=0.28)


def shop_display(F, W, yb, kind, rr):
    """가게 앞(o 0 → 1.0) 진열. 걷기 충돌은 탁자·선반만."""
    yg = yb - 0.08
    if kind == "fish":
        fb(F, "wood", 0, yg + 0.4, 0.55, W - 0.6, 0.8, 0.9, (0.55, 0.45, 0.35), rx=-0.25)            # 기운 진열대
        fb(F, "plastic", 0, yg + 0.84, 0.55, W - 0.7, 0.05, 0.85, (0.95, 0.97, 1.0), rx=-0.25)        # 얼음 판
        for e in range(int(W * 3)):
            u = -W / 2 + 0.5 + e * (W - 1.0) / max(1, int(W * 3) - 1)
            blob("plastic", F.P(u, yg + 0.9 + rr.uniform(-0.05, 0.05), 0.55 + rr.uniform(-0.25, 0.25)), (0.12, 0.04, 0.05), sub=1, rough=0.1,
                 col=rr.choice(((0.45, 0.5, 0.58), (0.7, 0.35, 0.3), (0.55, 0.58, 0.6))))
        for e in range(2): fb(F, "plastic", -W / 2 + 0.4, yg + 0.15 + e * 0.3, 1.15, 0.6, 0.28, 0.4, (0.97, 0.97, 0.95))   # 스티로폼 상자
        hcol(F, -W / 2 + 0.3, W / 2 - 0.3, 0.1, 1.05, yg, yg + 0.9)
    elif kind == "tofu":
        fb(F, "metal_light", 0, yg + 0.45, 0.5, W * 0.5, 0.9, 0.8, (0.85, 0.86, 0.86))
        fb(F, "glass_clear", 0, yg + 0.85, 0.5, W * 0.5 - 0.1, 0.05, 0.7)
        for e in range(6): fb(F, "plastic", -W * 0.2 + e * W * 0.08, yg + 0.82, 0.5 + rr.uniform(-0.2, 0.2), 0.12, 0.06, 0.1, (0.98, 0.97, 0.9))
        hcol(F, -W * 0.25, W * 0.25, 0.1, 0.9, yg, yg + 0.9)
    elif kind in ("books", "craft"):
        for e in (-1, 1):
            u = e * (W / 2 - 0.7)
            fb(F, "wood", u, yg + 0.6, 0.4, 0.9, 1.2, 0.35, (0.6, 0.48, 0.35), rx=-0.15)
            for j in range(3):
                for m_ in range(6):
                    fb(F, "sign", u - 0.38 + m_ * 0.15, yg + 0.35 + j * 0.35, 0.6 - j * 0.04, 0.12, 0.26, 0.02,
                       rr.choice(((0.85, 0.3, 0.3), (0.3, 0.45, 0.75), (0.95, 0.85, 0.4), (0.9, 0.9, 0.88), (0.4, 0.65, 0.4))), rx=-0.15)
            hcol(F, u - 0.45, u + 0.45, 0.2, 0.65, yg, yg + 1.2)
    elif kind == "clothes":
        for e in (-1, 1):
            u = e * (W / 2 - 0.8)
            fb(F, "metal_fine", u, yg + 1.5, 0.6, 1.0, 0.03, 0.03, (0.7, 0.7, 0.7))
            for side_ in (-0.5, 0.5): fb(F, "metal_fine", u + side_, yg + 0.75, 0.6, 0.03, 1.5, 0.03, (0.7, 0.7, 0.7))
            for m_ in range(7): fb(F, "cloth", u - 0.42 + m_ * 0.14, yg + 1.1, 0.6, 0.04, 0.75, 0.4, rr.choice(BANNER_COLS + [(0.9, 0.9, 0.88), (0.25, 0.28, 0.35)]))
            hcol(F, u - 0.55, u + 0.55, 0.35, 0.85, yg, yg + 1.6)
    elif kind == "elec":
        for e in range(3): fb(F, "plastic", -W / 2 + 0.6 + e * 0.6, yg + 0.25 + (e % 2) * 0.5, 0.35, 0.55, 0.5, 0.45, (0.92, 0.9, 0.85))   # 상자
        cyl("plastic", F.P(W / 2 - 0.6, yg, 0.4), (0, 1, 0), 1.0, 0.03, n=6, col=(0.9, 0.9, 0.9))                                    # 선풍기
        cyl("plastic", F.P(W / 2 - 0.6, yg + 1.05, 0.4), (F.n[0], 0, F.n[1]), 0.08, 0.2, n=14, col=(0.6, 0.8, 0.9))
        hcol(F, -W / 2 + 0.3, -W / 2 + 1.9, 0.1, 0.6, yg, yg + 1.0)
    elif kind in ("cafe", "diner"):
        fb(F, "wood_dark", 0.7 - W / 4, yg + 0.55, 0.45, 0.9, 1.1, 0.4, (0.4, 0.3, 0.22))              # 견본 진열장
        fb(F, "glass_clear", 0.7 - W / 4, yg + 0.85, 0.66, 0.85, 0.5, 0.01)
        for m_ in range(4): blob("plastic", F.P(0.4 - W / 4 + m_ * 0.2, yg + 0.75, 0.45), (0.07, 0.04, 0.07), sub=1, col=rr.choice(((0.9, 0.7, 0.35), (0.85, 0.3, 0.2), (0.95, 0.9, 0.8))))
        ch_p = F.P(W / 2 - 0.7, yg + 0.48, 0.82)
        r_ch = rot(F.yaw + 0.42)
        box("wood", ch_p, (0.62, 0.94, 0.05), r_ch, (0.58, 0.42, 0.26))                                  # A형 세움 칠판 메뉴(행인 쪽 24° 기울임!)
        decal("hero", (ch_p[0] + math.sin(F.yaw + 0.42) * 0.032, yg + 0.58, ch_p[2] + math.cos(F.yaw + 0.42) * 0.032), 0.56, 0.42, r_ch, 68)
        cyl("pot", F.P(-W / 2 + 0.4, yg, 0.4), (0, 1, 0), 0.4, 0.2, n=10, col=(0.6, 0.4, 0.3))
        blob("leaf", F.P(-W / 2 + 0.4, yg + 0.7, 0.4), (0.3, 0.35, 0.3), sub=1, col=(0.45, 0.6, 0.35))
        hcol(F, 0.2 - W / 4, 1.2 - W / 4, 0.2, 0.7, yg, yg + 1.1)
    elif kind == "pharm":
        for e in range(4): fb(F, "plastic", -W / 2 + 0.5 + (e % 2) * 0.5, yg + 0.2 + (e // 2) * 0.4, 0.35, 0.45, 0.38, 0.35, rr.choice(((0.9, 0.95, 1.0), (1.0, 0.9, 0.7), (0.95, 0.75, 0.8))))
        fb(F, "sign", W / 2 - 0.6, yg + 0.6, 0.6, 0.5, 1.0, 0.05, (0.95, 0.95, 0.92))                    # 세움 판(빈)
        hcol(F, -W / 2 + 0.25, -W / 2 + 1.25, 0.15, 0.55, yg, yg + 0.8)
    elif kind == "hard":
        for e in range(4): cyl("plastic", F.P(-W / 2 + 0.5 + e * 0.35, yg, 0.4), (0, 1, 0), 0.32, 0.15, 0.13, n=10, col=rr.choice(((0.3, 0.45, 0.7), (0.85, 0.3, 0.2), (0.9, 0.85, 0.3))))
        for e in range(5): fb(F, "wood", W / 2 - 0.4 - e * 0.1, yg + 0.7, 0.15, 0.03, 1.4, 0.03, (0.6, 0.48, 0.3), rx=0.12)   # 빗자루·자루
        cyl("plastic", F.P(0.3, yg + 0.25, 0.45), (F.t[0], 0, F.t[1]), 0.3, 0.25, n=14, col=(0.3, 0.55, 0.35))                    # 감은 호스
        hcol(F, -W / 2 + 0.3, -W / 2 + 1.7, 0.2, 0.6, yg, yg + 0.4)
    elif kind in ("sweets", "clock"):
        fb(F, "wood", 0, yg + 0.45, 0.4, W * 0.45, 0.9, 0.5, (0.6, 0.48, 0.36))
        fb(F, "glass_clear", 0, yg + 1.05, 0.4, W * 0.45, 0.3, 0.48)
        fb(F, "interior", 0, yg + 0.92, 0.4, W * 0.42, 0.02, 0.44, (1.3, 1.15, 0.95))
        for m_ in range(5): fb(F, "metal_light" if kind == "clock" else "plastic", -W * 0.18 + m_ * W * 0.09, yg + 0.97, 0.4, 0.12, 0.08, 0.12,
                               (0.85, 0.8, 0.6) if kind == "clock" else rr.choice(((0.95, 0.8, 0.85), (0.85, 0.65, 0.4), (0.95, 0.95, 0.9))))
        hcol(F, -W * 0.23, W * 0.23, 0.15, 0.65, yg, yg + 1.2)
