# 역 앞 중층 맨션(hero_shops.py 가 exec 로 읽음, 같은 전역 공유).
# 쇼와 40~50년대 도쿄 골목의 작은 맨션: 회백색 칠한 콘크리트, 옆에 밖으로 드러난 꺾인 계단(外階段)이
# 층마다 두꺼운 콘크리트 난간벽으로 지그재그를 그리고, 옥상 계단탑 위엔 루버 울타리·물탱크·TV 안테나.
# 계단은 실제로 걸어서 옥상까지 오름(층마다 경사 충돌 + 참 + 난간 충돌).


def mkface(c, n, L):
    """바깥 법선 n 인 면(faces_of 와 같은 축 규칙)."""
    yw = yaw_out(n[0], n[1])
    return Face(c, (math.cos(yw), -math.sin(yw)), n, L)


def mansion_stair(b):
    """5층 맨션 + 옆 외계단. 정면(f0) 기준: u = 정면 가로, o = 바깥(+)/안쪽(-), 계단은 깊이(o) 방향으로 오르내림.
    계단 띠(폭 SW)는 길 쪽이 더 트인 옆으로. 층마다: 앞 참(층 높이) → 바깥 줄 계단으로 뒤로 반 층 → 뒤 참 → 안쪽 줄로 앞으로 반 층."""
    G = _hero_frame(b); f0 = G["front"]
    L = f0.L
    alongU = abs(f0.n[0] * G["U"][0] + f0.n[1] * G["U"][1]) > 0.7
    full = 2 * G["hu"] if alongU else 2 * G["hv"]
    # 계단 쪽: 역(북서 100, -85) 쪽 옆 — 역에서 걸어오면 지그재그 계단이 먼저 보임
    c0 = f0.P(0, 0, -full / 2)
    s = 1 if f0.t[0] * (100 - c0[0]) + f0.t[1] * (-85 - c0[2]) > 0 else -1
    NF, FH = 5, 2.9
    y0 = b["y"]; yb = y0 + 0.15; yr = yb + NF * FH                     # 옥상 바닥
    SW = 2.6; PT = 0.16                                                # 계단 띠 폭, 난간벽 두께
    ue = s * L / 2                                                     # 계단 바깥 끝(땅 경계)
    ua = ue - s * SW                                                   # 몸채 옆벽
    um = (ua + ue - s * PT) / 2                                        # 두 줄 사이
    OF0, OF1, OM1 = -0.15, -1.35, -4.75                                # 앞 참 앞끝·뒤끝, 뒤 참 뒤끝
    RUN = 2.2; OM0 = OF1 - RUN                                         # 계단 길이, 뒤 참 앞끝
    WALL, WC = "sd_stucco_white", (0.86, 0.85, 0.82)
    def U(a, b_): return (min(a, b_) + max(a, b_)) / 2, abs(b_ - a)   # 두 u 사이 가운데·폭
    gmin = min(hg(*f0.P(uu, 0, oo)[::2]) for uu in (-L / 2, L / 2) for oo in (0, -full))
    print(f"[mansion] L={L:.2f} full={full:.2f} side={s} y0={y0:.2f} roof={yr:.2f} c={[round(v, 2) for v in f0.P(0, yb, -full / 2)]}")

    # ---- 몸채: 계단 옆 큰 덩어리 + 계단 뒤로 넓어지는 뒤 덩어리(ㄱ자로 계단을 품음)
    bu, bw = U(-ue, ua)
    fb(f0, "stone_cut", 0, (gmin - 0.3 + yb) / 2, -full / 2, L, yb - gmin + 0.3, full, (0.7, 0.7, 0.68))   # 기단
    fb(f0, WALL, bu, (yb + yr) / 2, -full / 2, bw, yr - yb, full, WC)
    hcol(f0, min(-ue, ua), max(-ue, ua), -full, 0.0, yb - 1.0, yr)
    ru, rw = U(ua, ue)
    fb(f0, WALL, ru, (yb + yr) / 2, (OM1 - 0.1 - full) / 2, rw, yr - yb, -full - OM1 + 0.1, WC)
    hcol(f0, min(ua, ue), max(ua, ue), -full, OM1 - 0.1, yb - 1.0, yr)
    for k in range(1, NF + 1):                                         # 층 띠(슬래브 끝선)
        fb(f0, WALL, bu, yb + k * FH - 0.05, 0.03, bw + 0.02, 0.12, 0.06, (0.8, 0.79, 0.77))
    # 옥상: 바닥 + 낮은 난간벽(계단 참 쪽은 터서 옥상으로 나감)
    fb(f0, "concrete", bu, yr + 0.02, -full / 2, bw, 0.04, full - 0.02, (0.6, 0.6, 0.58))                  # 계단 띠 위는 뚫림
    fb(f0, "concrete", ru, yr + 0.02, (OM1 - 0.1 - full) / 2, rw, 0.04, -full - OM1 + 0.1, (0.6, 0.6, 0.58))
    PH = 1.05
    for (a_, b_, oo, ln) in ((-ue, ue, -full + 0.08, L), ):
        fb(f0, WALL, 0, yr + PH / 2, oo, ln, PH, 0.16, WC); hcol(f0, -L / 2, L / 2, -full, -full + 0.16, yr, yr + PH)
    fb(f0, WALL, bu, yr + PH / 2, -0.08, bw, PH, 0.16, WC); hcol(f0, min(-ue, ua), max(-ue, ua), -0.16, 0.0, yr, yr + PH)
    fb(f0, WALL, -ue + s * 0.08, yr + PH / 2, -full / 2, 0.16, PH, full, WC)
    hcol(f0, -ue - 0.08, -ue + 0.08, -full, 0, yr, yr + PH)
    fb(f0, WALL, ue - s * 0.08, yr + PH / 2, (OM1 - full) / 2, 0.16, PH, -full - OM1, WC)
    hcol(f0, ue - 0.08, ue + 0.08, -full, OM1, yr, yr + PH)
    fb(f0, "metal_dark", bu, yr + PH + 0.03, -0.08, bw, 0.05, 0.2)                                     # 난간 두겁
    # 물탱크(철골 받침) + TV 안테나 둘
    tu = (-ue + ua) / 2 - s * 0.6
    for du_ in (-0.5, 0.5):
        for do_ in (-0.5, 0.5):
            fb(f0, "metal_dark", tu + du_, yr + 0.6, -full + 2.2 + do_, 0.06, 1.2, 0.06)
    cyl("paint_metal", f0.P(tu, yr + 1.2, -full + 2.2), (0, 1, 0), 1.3, 0.75, n=16, col=(0.62, 0.66, 0.66))
    for (au, ao, ah) in ((tu - s * 1.2, -2.0, 3.6), (bu + s * 0.6, -full + 1.0, 2.8)):
        p0 = f0.P(au, yr, ao)
        cyl("metal_fine", p0, (0, 1, 0), ah, 0.025, n=6)
        for j, (yy, ln) in enumerate(((ah - 0.1, 1.6), (ah - 0.5, 1.3), (ah - 0.9, 1.0))):
            c_ = f0.P(au, yr + yy, ao)
            cyl("metal_fine", f0.P(au - 0.0, yr + yy, ao + ln / 2), (-f0.n[0], 0, -f0.n[1]), ln, 0.012, n=4)
            for e in range(5):
                fb(f0, "metal_fine", au, yr + yy, ao + ln / 2 - e * ln / 4, 0.5 - j * 0.1, 0.012, 0.012)
    # ---- 정면: 1층 가게(유리 진열창 + 밝은 안) · 맨션 입구, 2~5층 창 + 작은 발코니
    fh0 = FH
    sw0, sw1 = -ue + s * 0.25, ua - s * 1.55                           # 가게 유리 폭
    gu, gw = U(sw0, sw1)
    fb(f0, "interior", gu, yb + 1.3, 0.004, gw, 2.4, 0.008, (1.25, 1.18, 1.05))
    fb(f0, "glass", gu, yb + 1.3, 0.02, gw - 0.04, 2.36, 0.006)
    for e in range(4):
        fb(f0, "metal_light", gu - gw / 2 + e * gw / 3, yb + 1.3, 0.04, 0.05, 2.45, 0.05, (0.35, 0.36, 0.38))
    for yy in (yb + 0.06, yb + 2.52):
        fb(f0, "metal_light", gu, yy, 0.04, gw + 0.05, 0.08, 0.05, (0.35, 0.36, 0.38))
    fb(f0, "wood", gu, yb + 0.85, -0.9, gw - 0.4, 0.9, 0.5, (0.55, 0.42, 0.3))                         # 안 진열대(유리 너머)
    fb(f0, "metal_dark", gu, yb + 2.75, 0.25, gw + 0.2, 0.05, 0.5, (0.25, 0.26, 0.27))                 # 얇은 차양
    HERO_LIGHTS.append(dict(pos=list(f0.P(gu, yb + 2.3, -1.0)), color="#ffd9a6", range=4.0, energy=1.0, shadow=False))
    eu = ua - s * 0.8                                                  # 맨션 입구(유리문 + 우편함 불빛)
    fb(f0, "interior", eu, yb + 1.1, 0.004, 1.1, 2.2, 0.008, (0.9, 0.9, 0.85))
    fb(f0, "glass", eu, yb + 1.1, 0.02, 1.06, 2.16, 0.006)
    for e in (-1, 1): fb(f0, "metal_light", eu + e * 0.55, yb + 1.1, 0.04, 0.05, 2.25, 0.05, (0.7, 0.7, 0.68))
    fb(f0, "metal_light", eu, yb + 2.22, 0.04, 1.15, 0.06, 0.05, (0.7, 0.7, 0.68))
    HERO_LIGHTS.append(dict(pos=list(f0.P(eu, yb + 2.4, 0.3)), color="#fff0d8", range=2.6, energy=0.7, shadow=False))
    cyl("lamp", f0.P(eu, yb + 2.45, 0.08), (f0.n[0], 0, f0.n[1]), 0.08, 0.07, n=10)
    for k in range(1, NF):
        yk = yb + k * FH
        wu = -ue + s * 1.15                                            # 왼 창(알루미늄 미서기 + 방범 난간)
        win_front(f0, wu, yk + 1.35, 1.5, 1.25, False)
        for e in range(9): fb(f0, "metal_fine", wu - 0.72 + e * 0.18, yk + 0.92, 0.16, 0.014, 0.4, 0.014, (0.4, 0.42, 0.42))
        fb(f0, "metal_fine", wu, yk + 1.13, 0.16, 1.5, 0.03, 0.03, (0.4, 0.42, 0.42))
        bu2 = ua - s * 1.25                                            # 오른쪽: 얕은 발코니 + 미닫이 유리문
        win_front(f0, bu2, yk + 1.1, 1.7, 2.0, False)
        fb(f0, "concrete", bu2, yk + 0.06, 0.45, 2.1, 0.12, 0.9, (0.82, 0.81, 0.78))
        for e in range(12): fb(f0, "metal_fine", bu2 - 1.0 + e * 2.0 / 11, yk + 0.6, 0.86, 0.016, 0.95, 0.016, (0.45, 0.47, 0.46))
        fb(f0, "metal_fine", bu2, yk + 1.08, 0.86, 2.1, 0.04, 0.05, (0.45, 0.47, 0.46))
        for e in (-1, 1): fb(f0, "metal_fine", bu2 + e * 1.03, yk + 0.6, 0.45, 0.016, 0.95, 0.85, (0.45, 0.47, 0.46))
        if k % 2: box("plastic", f0.P(bu2 + s * 0.55, yk + 0.38, 0.55), (0.7, 0.55, 0.25), f0.r, (0.88, 0.88, 0.85))   # 실외기
    # 반대 옆면·뒷면: 작은 창 + 실외기 + 배관
    so = [F for F in G["sides"] if (F.n[0] * f0.t[0] + F.n[1] * f0.t[1]) * s < 0][0]
    for k in range(NF):
        yk = yb + k * FH
        for uu in (-so.L / 4, so.L / 4):
            win_front(so, uu, yk + 1.5, 0.9, 1.0, False)
        box("plastic", so.P(0.0, yk + 0.5 if k else yk + 0.4, 0.2), (0.7, 0.55, 0.25), so.r, (0.88, 0.88, 0.85))
    cyl("metal_light", so.P(so.L / 2 - 0.4, yb, 0.08), (0, 1, 0), yr - yb, 0.05, n=8, col=(0.75, 0.75, 0.72))   # 빗물 홈통
    bk = G["back"]
    for k in range(1, NF):
        for uu in (-bk.L / 3, 0, bk.L / 3):
            win_front(bk, uu, yb + k * FH + 1.4, 0.8, 0.9, False)

    # ---- 외계단: 층마다 앞 참 → 바깥 줄로 뒤로 오름 → 뒤 참 → 안쪽 줄로 앞으로 오름
    lo_o = (um, ue - s * PT); li_o = (ua, um)                          # 바깥 줄·안쪽 줄 u 범위
    NS = 8; RISE = FH / 2 / NS; TR = RUN / NS
    def lane(uv, ylo, yhi, o_lo, o_hi):
        """계단 한 줄: o_lo(낮은 쪽) → o_hi(높은 쪽). 디딤판 상자 + 아래 경사 슬래브 + 경사 충돌."""
        uc, uw = U(*uv)
        d = 1 if o_hi > o_lo else -1
        for i in range(NS):
            ot = o_lo + d * (i + 0.5) * TR
            fb(f0, "pave_conc", uc, ylo + (i + 0.5) * RISE, ot, uw, RISE, TR, (0.78, 0.77, 0.74))
            fb(f0, "metal_dark", uc, ylo + (i + 1) * RISE - 0.01, o_lo + d * i * TR + d * 0.03, uw, 0.025, 0.05)   # 미끄럼막이 쇠 띠
        ang = math.atan2(FH / 2, RUN)
        fb(f0, WALL, uc, (ylo + yhi) / 2 - 0.18, (o_lo + o_hi) / 2, uw, 0.2, math.hypot(RUN, FH / 2), WC, rx=ang * -d)
        oa, ob = (o_lo, o_hi) if o_lo < o_hi else (o_hi, o_lo)
        hramp(f0, min(uv), max(uv), o_lo - d * 0.05, o_hi + d * 0.05, ylo - 0.35, ylo, yhi + 0.003, y_lo1=yhi - 0.35)
    def landing(o0_, o1_, y, front_wall, back_wall):
        uc, uw = U(ua, ue)
        fb(f0, WALL, uc, y - 0.1, (o0_ + o1_) / 2, uw, 0.2, o1_ - o0_, WC)
        fb(f0, "pave_conc", uc, y + 0.005, (o0_ + o1_) / 2, uw - PT, 0.01, o1_ - o0_, (0.75, 0.74, 0.71))
        hcol(f0, min(ua, ue), max(ua, ue), min(o0_, o1_), max(o0_, o1_), y - 0.4, y)
    # 바깥 난간벽(계단 띠 바깥 끝 ue): 층마다 오르는 경사 띠 — 바깥에서 보면 지그재그
    def side_wall(y_lo_front, y_hi_back):
        oc = (OF1 + OM0) / 2
        ang = math.atan2(y_hi_back - y_lo_front, RUN)
        ym = (y_lo_front + y_hi_back) / 2
        fb(f0, WALL, ue - s * PT / 2, ym + 0.45, oc, PT, 1.25, math.hypot(RUN, y_hi_back - y_lo_front) + 0.12, WC, rx=ang)
        hramp(f0, min(ue, ue - s * PT), max(ue, ue - s * PT), OF1, OM0, y_lo_front - 0.4, y_lo_front + 1.05, y_hi_back + 1.05, y_lo1=y_hi_back - 0.4)
    for k in range(NF):
        yk = yb + k * FH; ym = yk + FH / 2
        lane(lo_o, yk, ym, OF1, OM0)                                    # 바깥 줄: 앞 → 뒤
        lane(li_o, ym, yk + FH, OM0, OF1)                               # 안쪽 줄: 뒤 → 앞
        landing(OM0, OM1, ym, False, True)                              # 뒤 참
        side_wall(yk, ym)
        # 뒤 참 난간벽(뒤·옆) + 둥근 모서리 기둥
        uc, uw = U(ua, ue)
        fb(f0, WALL, uc, ym + 0.5, OM1 + 0.08, uw, 1.2, 0.16, WC); hcol(f0, min(ua, ue), max(ua, ue), OM1, OM1 + 0.16, ym - 0.2, ym + 1.1)
        fb(f0, WALL, ue - s * PT / 2, ym + 0.5, (OM0 + OM1) / 2, PT, 1.2, OM0 - OM1, WC); hcol(f0, ue - s * PT, ue, OM1, OM0, ym - 0.2, ym + 1.1)
        cyl(WALL, f0.P(ue - s * PT, ym - 0.1, OM1 + 0.16), (0, 1, 0), 1.2, 0.17, n=10, col=WC)
    # 두 줄 사이 가운데 벽(바닥부터 옥상 위까지 한 장): 다른 줄로 떨어지지 않게
    fb(f0, WALL, um, (yb + yr + 1.1) / 2, (OF1 + OM0) / 2, 0.12, yr + 1.1 - yb, RUN, WC)
    hcol(f0, um - 0.06, um + 0.06, OM0, OF1, yb - 0.5, yr + 1.1)
    for k in range(NF + 1):                                             # 앞 참(층 높이) + 앞 난간벽 + 철문 + 벽등
        yk = yb + k * FH
        if k > 0: landing(OF0, OF1, yk, True, False)
        else:
            hcol(f0, min(ua, ue), max(ua, ue), OF1, OF0, yk - 0.6, yk)
            fb(f0, "pave_conc", *U(ua, ue)[:1], yk - 0.05, (OF0 + OF1) / 2, SW, 0.1, OF0 - OF1, (0.72, 0.71, 0.68))
        if k > 0:
            uc, uw = U(ua, ue)
            fb(f0, WALL, uc, yk + 0.5, OF0 + 0.08, uw, 1.2, 0.16, WC); hcol(f0, min(ua, ue), max(ua, ue), OF0, OF0 + 0.16 + 0.15, yk - 0.2, yk + 1.1)
            fb(f0, WALL, ue - s * PT / 2, yk + 0.5, (OF0 + OF1) / 2, PT, 1.2, OF0 - OF1, WC); hcol(f0, ue - s * PT, ue, OF1, OF0, yk - 0.2, yk + 1.1)
            cyl(WALL, f0.P(ue - s * PT, yk - 0.1, OF0 - 0.16), (0, 1, 0), 1.2, 0.17, n=10, col=WC)
            fb(f0, WALL, uc, yk - 0.45, OF0 + 0.05, uw + 0.02, 0.5, 0.1, WC)          # 참 앞 두꺼운 끝(띠처럼 보임)
        if 0 < k < NF:                                                  # 집으로 들어가는 철문(몸채 옆벽)
            fw = mkface(f0.P(ua, 0, (OF0 + OF1) / 2)[::2], (f0.t[0] * s, f0.t[1] * s), 1.0)
            fb(fw, "paint_metal", 0, yk + 1.0, 0.02, 0.82, 2.0, 0.04, (0.42, 0.45, 0.48))
            fb(fw, "metal_light", 0.3, yk + 1.0, 0.05, 0.03, 0.15, 0.03)
            cyl("lamp", fw.P(0, yk + 2.25, 0.04), (fw.n[0], 0, fw.n[1]), 0.06, 0.06, n=8)
            HERO_LIGHTS.append(dict(pos=list(fw.P(0, yk + 2.2, 0.4)), color="#fff1dc", range=2.6, energy=0.6, shadow=False))
    # 옥상: 계단 구멍(맨 위 층 계단) 옆 난간벽 — 앞 참 쪽만 터서 옥상으로 나감
    oc_, ol_ = (OF1 + OM1) / 2, OF1 - OM1
    fb(f0, WALL, ua - s * 0.08, yr + PH / 2, oc_, 0.16, PH, ol_, WC); hcol(f0, min(ua, ua - s * 0.16), max(ua, ua - s * 0.16), OM1, OF1, yr - 0.2, yr + PH)
    # 옥상 계단탑: 맨 위 앞 참을 덮는 상자 + 위 루버 울타리
    yt = yr + 2.5
    uc, uw = U(ua, ue)
    fb(f0, WALL, uc, yt + 0.15, (OF0 + OM1) / 2, uw, 0.3, OF0 - OM1, WC)
    fb(f0, WALL, ue - s * PT / 2, (yr + yt) / 2 + 0.6, (OF0 + OM1) / 2, PT, yt - yr - 1.2, OF0 - OM1, WC)
    fb(f0, WALL, uc, (yr + yt) / 2 + 0.6, OF0 + 0.08, uw, yt - yr - 1.2, 0.16, WC)
    for e in range(10):                                                 # 루버(가로 살)
        yy = yt + 0.4 + e * 0.12
        fb(f0, "metal_fine", uc, yy, OF0 + 0.02, uw, 0.03, 0.08, (0.55, 0.57, 0.57))
        fb(f0, "metal_fine", ue - s * 0.02, yy, (OF0 + OM1) / 2, 0.08, 0.03, OF0 - OM1, (0.55, 0.57, 0.57))
        fb(f0, "metal_fine", uc, yy, OM1 + 0.02, uw, 0.03, 0.08, (0.55, 0.57, 0.57))
    for (cu_, co_) in ((ua, OF0), (ue, OF0), (ua, OM1), (ue, OM1)):
        fb(f0, "metal_fine_dark", cu_, yt + 0.95, co_, 0.06, 1.3, 0.06)
    HERO_POLY.append(_grow(b["p"], 0.15))


def corner_cafe(b):
    """길 모서리 2층 흰 가게집(1층 카페: 남색 타일 허리 + 나무틀 유리) + 뒤에 붙은 5층 갈색 타일 맨션(층마다 발코니).
    앞 덩어리 위는 쇠 난간 옥상. 사진처럼 낮고 하얀 건물 뒤로 타일 맨션이 솟는 길 모퉁이."""
    G = _hero_frame(b); f0 = G["front"]
    L = f0.L
    alongU = abs(f0.n[0] * G["U"][0] + f0.n[1] * G["U"][1]) > 0.7
    full = 2 * G["hu"] if alongU else 2 * G["hv"]
    y0 = b["y"]; yb = y0 + 0.12
    gmin = min(hg(*f0.P(uu, 0, oo)[::2]) for uu in (-L / 2, L / 2) for oo in (0, -full))
    WH, WC = "sd_stucco_white", (0.93, 0.92, 0.89)
    TL, TC = "tw_kouguchi_chairo", (1.0, 1.0, 1.0)
    D1 = min(5.2, full * 0.45)                                         # 앞 흰 덩어리 깊이
    H1 = 6.3; NF, FH = 5, 2.85; yt = yb + NF * FH
    print(f"[cafe] L={L:.2f} full={full:.2f} y0={y0:.2f} c={[round(v, 2) for v in f0.P(0, yb, -full / 2)]}")
    fb(f0, "stone_cut", 0, (gmin - 0.3 + yb) / 2, -full / 2, L, yb - gmin + 0.3, full, (0.7, 0.7, 0.68))
    # 앞 흰 덩어리
    fb(f0, WH, 0, yb + H1 / 2, -D1 / 2, L, H1, D1, WC)
    hcol(f0, -L / 2, L / 2, -D1, 0, yb - 1, yb + H1)
    fb(f0, WH, 0, yb + H1 + 0.05, -D1 / 2, L + 0.06, 0.1, D1 + 0.06, (0.85, 0.84, 0.82))              # 옥상 끝 띠
    for e in range(int(L / 0.12) + 1):                                 # 옥상 쇠 난간(앞)
        fb(f0, "metal_fine", -L / 2 + 0.05 + e * (L - 0.1) / int(L / 0.12), yb + H1 + 0.55, -0.1, 0.018, 0.9, 0.018, (0.9, 0.9, 0.88))
    fb(f0, "metal_fine", 0, yb + H1 + 1.0, -0.1, L, 0.04, 0.05, (0.9, 0.9, 0.88))
    for su in (-1, 1):
        for e in range(int(D1 / 0.12)):
            fb(f0, "metal_fine", su * (L / 2 - 0.1), yb + H1 + 0.55, -0.1 - e * 0.12, 0.018, 0.9, 0.018, (0.9, 0.9, 0.88))
        fb(f0, "metal_fine", su * (L / 2 - 0.1), yb + H1 + 1.0, -D1 / 2, 0.05, 0.04, D1, (0.9, 0.9, 0.88))
    # 1층 카페: 남색 타일 허리(60 cm) + 나무틀 큰 유리 셋 + 가운데 유리문, 위 가게 이름 자리(글자 없는 판)
    fb(f0, "tw_shihan_kon", 0, yb + 0.3, 0.03, L + 0.04, 0.6, 0.06)
    fb(f0, "tw_shihan_kon", 0, yb + 3.05, 0.03, L + 0.04, 0.5, 0.06)
    gw = L - 0.6
    fb(f0, "interior", 0, yb + 1.75, 0.004, gw, 1.9, 0.008, (1.3, 1.15, 0.95))
    fb(f0, "glass", 0, yb + 1.75, 0.02, gw, 1.9, 0.006)
    for e in range(5):
        fb(f0, "wood_dark", -gw / 2 + e * gw / 4, yb + 1.75, 0.05, 0.07, 1.95, 0.06, (0.55, 0.4, 0.28))
    for yy in (yb + 0.78, yb + 2.72):
        fb(f0, "wood_dark", 0, yy, 0.05, gw + 0.07, 0.07, 0.06, (0.55, 0.4, 0.28))
    fb(f0, "wood_dark", 0, yb + 1.2, 0.06, 0.95, 2.2, 0.05, (0.5, 0.36, 0.25))                        # 문틀
    fb(f0, "glass", 0, yb + 1.3, 0.09, 0.8, 1.8, 0.01)
    fb(f0, "wood", 0, yb + 3.05, 0.075, 1.8, 0.32, 0.03, (0.85, 0.8, 0.7))                            # 이름판(빈)
    fb(f0, "wood", 0, yb + 0.9, -1.0, gw - 0.6, 0.9, 0.5, (0.6, 0.45, 0.32))                          # 안 카운터
    for e in (-1, 1):
        _bulb(f0, e * L / 4, yb + 2.85, -1.3, "cafe_%d" % (e + 1), en=1.0, rng_=4.0)
    HERO_LIGHTS.append(dict(pos=list(f0.P(0, yb + 3.4, 0.4)), color="#ffe2b8", range=2.5, energy=0.5, shadow=False))
    # 2층: 넓은 가로창 둘 + 화분대
    for e in (-1, 1):
        win_front(f0, e * L / 4.2, yb + 4.75, L / 2 - 0.8, 1.15, False)
        fb(f0, "metal_fine", e * L / 4.2, yb + 4.05, 0.12, L / 2 - 0.7, 0.03, 0.2, (0.85, 0.85, 0.82))
    for F in G["sides"]:                                               # 옆: 1층 유리 하나 + 2층 창 + 간판 기둥 자리
        ou = (F.L / 2 - D1 / 2) * (1 if (F.t[0] * f0.n[0] + F.t[1] * f0.n[1]) > 0 else -1)   # 앞 덩어리 쪽 u
        win_front(F, ou, yb + 1.6, 1.6, 1.6, False)
        win_front(F, ou, yb + 4.75, 1.4, 1.1, False)
    # 뒤 맨션(갈색 二丁掛 타일): 앞 덩어리 뒤로 솟음
    D2 = full - D1 + 0.4
    fb(f0, TL, 0, (yb + yt) / 2, -full + D2 / 2, L, yt - yb, D2, TC)
    hcol(f0, -L / 2, L / 2, -full, -full + D2, yb - 1, yt)
    fb(f0, "concrete", 0, yt + 0.4, -full + D2 / 2, L + 0.1, 0.8, D2 + 0.1, (0.6, 0.55, 0.5))           # 옥상 난간벽
    fT = mkface(f0.P(0, 0, -full + D2)[::2], f0.n, L)                    # 맨션 앞 벽(흰 덩어리 옥상 위로 보임)
    for k in range(2, NF):
        yk = yb + k * FH
        win_front(fT, 0, yk + 1.1, L - 2.0, 2.0, False)                 # 발코니 뒤 유리문
        fb(fT, "concrete", 0, yk + 0.06, 0.55, L - 0.4, 0.14, 1.1, (0.7, 0.66, 0.6))                  # 발코니 바닥
        fb(fT, TL, 0, yk + 0.55, 1.07, L - 0.4, 0.95, 0.12, TC)                                     # 타일 발코니 벽
        for su in (-1, 1): fb(fT, TL, su * (L / 2 - 0.26), yk + 0.55, 0.55, 0.12, 0.95, 1.1, TC)
        fb(fT, "metal_dark", 0, yk + 1.1, 1.07, L - 0.4, 0.05, 0.14)
        if k == 3: fb(fT, "cloth", -L / 4, yk + 1.5, 0.75, 1.0, 0.6, 0.01, (0.85, 0.85, 0.95))          # 빨래
        box("plastic", fT.P(L / 2 - 0.9, yk + 0.38, 0.45), (0.7, 0.55, 0.25), fT.r, (0.88, 0.88, 0.85))
    for F in G["sides"]:                                               # 맨션 옆: 층마다 작은 창 + 발코니 하나
        sgn = 1 if (F.t[0] * f0.n[0] + F.t[1] * f0.n[1]) > 0 else -1
        bu_ = -sgn * (F.L / 2 - D2 / 2)
        for k in range(1, NF):
            yk = yb + k * FH
            if k >= 2: win_front(F, bu_, yk + 1.4, 1.2, 1.0, False)
            fb(F, "concrete", bu_ - sgn * 0.0, yk + 0.06, 0.5, 2.2, 0.12, 1.0, (0.7, 0.66, 0.6)) if k >= 2 and k % 2 == 0 else None
            if k >= 2 and k % 2 == 0:
                fb(F, "metal_dark", bu_, yk + 1.05, 0.98, 2.2, 0.05, 0.05)
                for e in range(12): fb(F, "metal_fine_dark", bu_ - 1.05 + e * 0.19, yk + 0.58, 0.98, 0.015, 0.95, 0.015)
    bk = G["back"]
    for k in range(NF):
        for uu in (-bk.L / 4, bk.L / 4):
            win_front(bk, uu, yb + k * FH + 1.45, 0.8, 0.9, False)
    HERO_POLY.append(_grow(b["p"], 0.15))
