# 朝霧駅(橋上駅舎 + 상대식 승강장 2개 + 복선 선로·전차선) — hero_shops.py 가 exec 로 읽음(전역 공유).
# - 철도 중심선: z_c(x) = -82.0 + 0.012 * x, 지반 y = 0.60 (전 구간 평탄).
# - 1번선(북쪽, 西ヶ原 방면 하행): z_c - 3.40 / 1번 승강장: z_c - 8.55 .. z_c - 5.05 (y = 1.72, 폭 3.5m, x 58..128).
# - 2번선(남쪽, 汐見 방면 상행): z_c + 3.40 / 2번 승강장: z_c + 5.05 .. z_c + 8.55 (y = 1.72, 폭 3.5m, x 58..128).
# - 교상역사(橋上駅舎, y = 11.71): 동쪽 남북자유통로(x 97.6..103.5, 기존 南口↔北口 동선 완전 개방) +
#   서쪽 매표기·창구·자동개찰구(3통로 통과 가능) → 개찰 내 콘코스(x 84.5..97.2) → 1·2번 승강장 계단(2단 완경사, 11.71→6.72→1.72).

RAIL_Z0 = -82.0
RAIL_SL = 0.012
RAIL_Y0 = 0.60          # 지반
RAIL_TOP = 0.90         # 레일 윗면 (기차 바퀴 높이)
PLAT_Y = 1.72           # 승강장 바닥 (레일 윗면 +0.82m, 실제 지방선 홈 높이)
CONC_Y = 11.71          # 교상 콘코스 바닥 (橋上自由通路와 일치)
TRACK_OFF = 3.40        # 복선 중심 간격 반폭 (1번선 -3.40, 2번선 +3.40)

STN_W = (0.91, 0.90, 0.87)       # 역사 외벽 밝은 콘크리트/타일
STN_C = (0.72, 0.72, 0.70)       # 콘크리트 기둥·보
STN_TEAL = (0.14, 0.34, 0.28)    # 아사기리선 포인트 색(짙은 청록)
STN_F = (0.82, 0.81, 0.78)       # 콘코스 테라초 바닥


def rail_zc(x):
    return RAIL_Z0 + RAIL_SL * x


def _rail_face(cx, off_z):
    """선로 방향(+x, +0.012z)을 접선 t 로 삼는 면. u = 동(+)서(-), o = 남(+)북(-)."""
    L_ = math.hypot(1.0, RAIL_SL)
    tx, tz = 1.0 / L_, RAIL_SL / L_
    # mkface(c, n, L): n = (-tz, tx) 가 남쪽(+z)을 향함
    return mkface((cx, rail_zc(cx) + off_z), (-tz, tx), 1.0)


# ------------------------------------------------------------------ 1. 복선 선로·침목·자갈·전차선(x -222..162)
def railway_build():
    """아사기리선 복선 선로(협궤 1.067m) + 자갈 도상 + 침목 + 전차선 기둥·가선."""
    x0, x1 = -222.0, 162.0
    cx = (x0 + x1) * 0.5; L = x1 - x0
    Fc = _rail_face(cx, 0.0)
    # 복선 전체 자갈 도상(バラスト)
    fb(Fc, "gravel", 0, RAIL_Y0 + 0.09, 0, L, 0.18, 9.6, (0.56, 0.55, 0.52))
    # 두 선로: 1번선(-TRACK_OFF), 2번선(+TRACK_OFF)
    gauge = 1.067
    for sgn in (-1, 1):
        oz = sgn * TRACK_OFF
        # 레일 2가닥(연속 강철 바)
        for rg in (-gauge / 2, gauge / 2):
            fb(Fc, "metal_dark", 0, RAIL_Y0 + 0.24, oz + rg, L, 0.12, 0.065, (0.34, 0.31, 0.29))
        # 침목(枕木, 1.35m 간격 — 가볍고 선명하게)
        for u in np.arange(-L / 2 + 0.6, L / 2, 1.35):
            fb(Fc, "wood_dark", u, RAIL_Y0 + 0.185, oz, 0.20, 0.07, 2.05, (0.32, 0.26, 0.22))
    # 전차선 기둥(架線柱, 24m 간격, 승강장 밖/가장자리에 세움) + 가로 빔 + 트롤리선(y = 5.95)
    for u in np.arange(-156.0, 157.0, 24.0):
        if 82.0 <= u <= 108.0: continue                                                         # 교상역사 본체 안쪽은 생략
        # 북쪽·남쪽 H형강 기둥(승강장 구간은 승강장 뒤쪽으로 8.8m, 일반 구간은 5.4m)
        in_plat = (55.0 <= u <= 130.0)
        po = 8.75 if in_plat else 5.35
        for sgn in (-1, 1):
            fb(Fc, "metal_light", u, RAIL_Y0 + 3.7, sgn * po, 0.22, 7.4, 0.22, (0.64, 0.66, 0.68))
        fb(Fc, "metal_light", u, RAIL_Y0 + 6.85, 0, 0.18, 0.24, po * 2.0 + 0.2, (0.64, 0.66, 0.68))
        # 애자·가선 지지암
        for sgn in (-1, 1):
            fb(Fc, "metal_dark", u, RAIL_Y0 + 6.1, sgn * TRACK_OFF, 0.08, 1.35, 0.08, (0.32, 0.34, 0.36))
    for sgn in (-1, 1):
        oz = sgn * TRACK_OFF
        fb(Fc, "wire", 0, RAIL_Y0 + 5.35, oz, L, 0.024, 0.024, (0.16, 0.17, 0.18))              # 트롤리선 (y=5.95, 팬터그래프 5.92 맞춤!)
        fb(Fc, "wire", 0, RAIL_Y0 + 6.25, oz, L, 0.020, 0.020, (0.18, 0.19, 0.20))              # 조가선
    print("[station] double-track railway & catenary built")


# ------------------------------------------------------------------ 2. 朝霧駅(橋上駅舎 + 승강장 2개 + 홈 계단)
def _platform_stair(Fp, side_sgn, u_top, u_bot):
    """콘코스(CONC_Y 11.71) → 중참(6.72) → 승강장(PLAT_Y 1.72) 2단 지붕 계단.
    Fp = 해당 승강장 중심 면(u = 동(+), o = 남(+)), side_sgn = -1(1번 북쪽 홈) / +1(2번 남쪽 홈)."""
    # u_top = -1.0 (x≈92), u_mid = -11.0..-13.5, u_bot = -23.5 (x≈69.5)
    ym = (CONC_Y + PLAT_Y) * 0.5                                                                # 6.715
    u_m0 = u_top - 9.8; u_m1 = u_m0 - 2.4                                                       # 상단 9.8m + 중참 2.4m + 하단 9.8m
    u_end = u_m1 - 9.8
    # 계단 폭은 승강장 뒤쪽에 붙임(앞쪽 선로 쪽으로 0.9m 여유 통로!)
    o0, o1 = (-1.65, 0.80) if side_sgn < 0 else (-0.80, 1.65)
    om = (o0 + o1) * 0.5; sw = o1 - o0                                                          # 폭 2.45m
    # 1) 상단 계단 (u_top → u_m0, CONC_Y → ym, 22단)
    n1 = 22
    for k_ in range(n1):
        ua = u_top - k_ * (u_top - u_m0) / n1; ub = u_top - (k_ + 1) * (u_top - u_m0) / n1
        yt = CONC_Y - (k_ + 1) * (CONC_Y - ym) / n1
        fb(Fp, "concrete", (ua + ub) * 0.5, yt - 0.18, om, abs(ua - ub) + 0.03, 0.36, sw, (0.78, 0.77, 0.74))
        fb(Fp, "metal_dark", ub + 0.03, yt + 0.004, om, 0.05, 0.015, sw - 0.06, (0.28, 0.28, 0.26))
    # 경사 충돌(u 방향 쐐기: hcol/hramp 대신 직접 Fp.P 8점 생성)
    def _uramp(ua_, ub_, ya_, yb_):
        pts = [_v(Fp.P(u_, y_, o_)) for o_ in (o0, o1)
               for u_, yt_ in ((ua_, ya_), (ub_, yb_)) for y_ in (yt_ - 0.35, yt_)]
        HERO_COL.append(dict(p=pts, s="concrete"))
    _uramp(u_top, u_m0, CONC_Y, ym)
    # 2) 중참 (u_m0 → u_m1, y = ym)
    fb(Fp, "terrazzo", (u_m0 + u_m1) * 0.5, ym - 0.16, om, abs(u_m0 - u_m1) + 0.05, 0.32, sw, STN_F)
    hcol(Fp, u_m1, u_m0, o0, o1, ym - 0.32, ym, "concrete")
    # 3) 하단 계단 (u_m1 → u_end, ym → PLAT_Y, 22단)
    for k_ in range(n1):
        ua = u_m1 - k_ * (u_m1 - u_end) / n1; ub = u_m1 - (k_ + 1) * (u_m1 - u_end) / n1
        yt = ym - (k_ + 1) * (ym - PLAT_Y) / n1
        fb(Fp, "concrete", (ua + ub) * 0.5, yt - 0.18, om, abs(ua - ub) + 0.03, 0.36, sw, (0.78, 0.77, 0.74))
        fb(Fp, "metal_dark", ub + 0.03, yt + 0.004, om, 0.05, 0.015, sw - 0.06, (0.28, 0.28, 0.26))
    _uramp(u_m1, u_end, ym, PLAT_Y)
    # 4) 계단 양옆 허리벽·유리창·경사 지붕·손잡이·지지 기둥
    for oo in (o0 - 0.06, o1 + 0.06):
        # 하단·중참·상단 따라 경사 허리벽 + 투명 창 + 지붕 기둥
        for ua_, ub_, ya_, yb_ in ((u_top, u_m0, CONC_Y, ym), (u_m0, u_m1, ym, ym), (u_m1, u_end, ym, PLAT_Y)):
            p0 = Vector(Fp.P(ua_, ya_, oo)); p1 = Vector(Fp.P(ub_, yb_, oo))
            # 허리벽(높이 1.05m)
            vs = [p0, p1, p1 + Vector((0, 1.05, 0)), p0 + Vector((0, 1.05, 0))]
            prim("plaster_3", vs, [(0, 1, 2, 3), (3, 2, 1, 0)], STN_W)
            # 창유리(1.05..2.55m)
            vg = [p0 + Vector((0, 1.05, 0)), p1 + Vector((0, 1.05, 0)), p1 + Vector((0, 2.55, 0)), p0 + Vector((0, 2.55, 0))]
            prim("glass_clear", vg, [(0, 1, 2, 3), (3, 2, 1, 0)])
            # 손잡이 파이프
            d_ = p1 - p0
            cyl("metal_light", p0 + Vector((0, 0.88, 0)), d_, d_.length, 0.025, n=6, col=(0.76, 0.78, 0.80))
            # 충돌 옆벽(추락 방지)
            pts_w = [_v(Fp.P(u_, y_, o_)) for o_ in (oo - 0.08, oo + 0.08)
                     for u_, yt_ in ((ua_, ya_), (ub_, yb_)) for y_ in (yt_, yt_ + 1.2)]
            HERO_COL.append(pts_w)
    # 계단 지붕(경사 판)
    for ua_, ub_, ya_, yb_ in ((u_top, u_m0, CONC_Y, ym), (u_m0, u_m1, ym, ym), (u_m1, u_end, ym, PLAT_Y)):
        vr = [Vector(Fp.P(ua_, ya_ + 2.65, o0 - 0.14)), Vector(Fp.P(ub_, yb_ + 2.65, o0 - 0.14)),
              Vector(Fp.P(ub_, yb_ + 2.65, o1 + 0.14)), Vector(Fp.P(ua_, ya_ + 2.65, o1 + 0.14))]
        prim("tin", vr, [(0, 1, 2, 3), (3, 2, 1, 0)], (0.44, 0.48, 0.46))
    # 계단 중간 지지 기둥(승강장 바닥까지)
    for up_ in (u_m0 + 1.5, u_m1):
        yp_ = ym if up_ <= u_m0 else ym + (CONC_Y - ym) * 0.15
        for oo in (o0 + 0.1, o1 - 0.1):
            p_ = Fp.P(up_, PLAT_Y, oo)
            cyl("concrete", p_, (0, 1, 0), yp_ - PLAT_Y - 0.1, 0.16, n=8, col=STN_C)
    # 계단 조명 2개
    for uu_, yy_ in (((u_top + u_m0) * 0.5, (CONC_Y + ym) * 0.5 + 2.3), ((u_m1 + u_end) * 0.5, (ym + PLAT_Y) * 0.5 + 2.3)):
        HERO_LIGHTS.append(dict(pos=list(Fp.P(uu_, yy_, om)), color="#eef4ff", range=7.5, energy=0.85, shadow=False))


def station_asagiri(b):
    """朝霧駅 교상역사(x 84.5..103.8, z -89.6..-68.6, y = 11.71) + 1·2번 승강장(x 58..128, y = 1.72)."""
    HERO_POLY.append(_grow(b["p"], 0.25))
    # ---- A. 1번(북)·2번(남) 상대식 승강장(x 58..128, 중심 x=93.0, 길이 70m, 폭 3.5m)
    PCX = 93.0; PLEN = 70.0; PW = 3.50
    for idx_, (sgn, sub_k, plat_off) in enumerate(((-1, 0, -6.80), (+1, 1, +6.80))):
        Fp = _rail_face(PCX, plat_off)                                                          # u=동, o=남
        # 승강장 콘크리트 몸통(아래 0.35m 들어간 대피 공간 포함) + 상판
        fb(Fp, "concrete", 0, (RAIL_Y0 + PLAT_Y - 0.18) * 0.5, sgn * 0.16, PLEN, PLAT_Y - RAIL_Y0 - 0.18, PW - 0.32, (0.58, 0.58, 0.56))
        fb(Fp, "pave_conc", 0, PLAT_Y - 0.09, 0, PLEN, 0.18, PW, (0.78, 0.77, 0.74))
        hcol(Fp, -PLEN / 2, PLEN / 2, -PW / 2, PW / 2, RAIL_Y0 - 0.2, PLAT_Y, "concrete")
        # 선로 쪽 노란 점자블록(点字ブロック) + 흰 안전선
        edge_o = -sgn * (PW / 2 - 0.55)
        fb(Fp, "car_paint", 0, PLAT_Y + 0.008, edge_o, PLEN - 0.6, 0.014, 0.30, (0.94, 0.80, 0.14))
        fb(Fp, "car_paint", 0, PLAT_Y + 0.008, edge_o - sgn * 0.26, PLEN - 0.6, 0.012, 0.08, (0.96, 0.96, 0.94))
        # 승강장 뒤쪽 안전 울타리(추락 방지 벽 + 철망/유리)
        back_o = sgn * (PW / 2 - 0.08)
        fb(Fp, "plaster_3", 0, PLAT_Y + 0.55, back_o, PLEN, 1.10, 0.16, STN_W)
        fb(Fp, "metal_dark", 0, PLAT_Y + 1.55, back_o, PLEN, 0.05, 0.06, STN_TEAL)
        for uu in np.arange(-PLEN / 2 + 0.5, PLEN / 2, 4.0):
            fb(Fp, "metal_dark", uu, PLAT_Y + 1.32, back_o, 0.06, 0.50, 0.06, STN_TEAL)
        hcol(Fp, -PLEN / 2, PLEN / 2, back_o - 0.12, back_o + 0.12, PLAT_Y, PLAT_Y + 1.8)
        # 양끝 막음 난간
        for eu in (-PLEN / 2 + 0.08, PLEN / 2 - 0.08):
            fb(Fp, "metal_dark", eu, PLAT_Y + 0.55, 0, 0.08, 1.10, PW - 0.2, STN_TEAL)
            hcol(Fp, eu - 0.1, eu + 0.1, -PW / 2, PW / 2, PLAT_Y, PLAT_Y + 1.2)
        # 승강장 지붕(上屋, u = -26..+24, 길이 50m, 높이 y = 4.65) + 기둥 + 강철 트러스 보
        cu0, cu1 = -26.0, 24.0; cy = PLAT_Y + 2.95
        for uu in np.arange(cu0 + 1.0, cu1, 6.0):
            if -24.0 <= uu <= 1.0: continue                                                     # 계단 구간은 계단 지붕이 덮음
            fb(Fp, "metal_dark", uu, (PLAT_Y + cy) * 0.5, sgn * 0.65, 0.18, cy - PLAT_Y, 0.18, STN_TEAL)
            hcol(Fp, uu - 0.12, uu + 0.12, sgn * 0.65 - 0.12, sgn * 0.65 + 0.12, PLAT_Y, cy)
            fb(Fp, "metal_light", uu, cy - 0.12, 0.0, 0.14, 0.16, PW + 0.15, (0.68, 0.70, 0.72))
            fb(Fp, "metal_dark", uu, cy - 0.34, sgn * 0.32, 0.08, 0.08, PW * 0.55, (0.46, 0.48, 0.50))  # 지붕 트러스 하현재
        fb(Fp, "tin", (cu0 + cu1) * 0.5, cy + 0.05, 0.0, cu1 - cu0 + 0.4, 0.10, PW + 0.3, (0.50, 0.52, 0.54), rx=sgn * 0.08)
        # 일본 철도 고증: 승차위치 표시판(乗車位置 1·2両 바닥 마커 + 천장 현수 乗車位置 표지 59[0]/[1]) + 안전확인 거울 + 비상정지 버튼 + 방송 스피커·시계!
        for idx_b, bu_m in enumerate((-18.0, -8.0, 4.0, 14.0)):
            fb(Fp, "car_paint", bu_m, PLAT_Y + 0.01, edge_o + sgn * 0.42, 0.52, 0.012, 0.42, STN_TEAL)
            fb(Fp, "car_paint", bu_m, PLAT_Y + 0.014, edge_o + sgn * 0.42, 0.34, 0.008, 0.24, (0.96, 0.96, 0.94))
            if idx_b in (1, 2):
                car_sub = 0 if idx_b == 1 else 1
                fb(Fp, "metal_light", bu_m, cy - 0.55, edge_o + sgn * 0.35, 0.48, 0.48, 0.05, (0.94, 0.94, 0.92))
                dsub(Fp.P(bu_m, cy - 0.55, edge_o + sgn * 0.35 + 0.032), 0.44, 0.44, Fp.r, 59, car_sub)
                dsub(Fp.P(bu_m, cy - 0.55, edge_o + sgn * 0.35 - 0.032), 0.44, 0.44, Fp.r @ rot(math.pi), 59, car_sub)
        # 지붕 보 아래 안내 방송 스피커 2쌍 + 승강장 원형 벽시계(3:40) + 3구 분리수거함
        for sp_u in (-14.0, 12.0):
            cyl("metal_light", Fp.P(sp_u, cy - 0.38, sgn * 0.20), (1, 0, 0), 0.28, 0.08, 0.14, n=10, col=(0.86, 0.88, 0.88))
        ddisc(Fp.P(14.5, cy - 0.52, sgn * 0.52), 0.36, Fp.r if sgn < 0 else Fp.r @ rot(math.pi), 27, 0)
        for pt_i, pt_c in enumerate(((0.82, 0.24, 0.20), (0.22, 0.46, 0.76), (0.26, 0.58, 0.34))):
            fb(Fp, "metal_light", 12.2 + pt_i * 0.48, PLAT_Y + 0.42, sgn * 1.18, 0.42, 0.84, 0.42, (0.86, 0.88, 0.88))
            fb(Fp, "car_paint", 12.2 + pt_i * 0.48, PLAT_Y + 0.86, sgn * 1.18, 0.44, 0.08, 0.44, pt_c)
        for em_u in (-24.5, 13.0):                                                              # 기둥 위 빨간 비상정지 버튼!
            fb(Fp, "mail_red", em_u, PLAT_Y + 1.35, sgn * 0.52, 0.24, 0.32, 0.12, (0.92, 0.14, 0.12))
            fb(Fp, "lamp", em_u, PLAT_Y + 1.62, sgn * 0.52, 0.12, 0.14, 0.10, (1.0, 0.25, 0.18))
        # 차장/운전사용 곡면 안전확인 거울(安全確認ミラー, u = +19.0)
        fb(Fp, "metal_dark", 19.0, PLAT_Y + 2.35, edge_o + sgn * 0.25, 0.08, 0.55, 0.65, (0.20, 0.22, 0.24))
        fb(Fp, "glass", 18.95, PLAT_Y + 2.35, edge_o + sgn * 0.25, 0.03, 0.48, 0.58, (0.75, 0.82, 0.88))
        # 매달린 역명표(駅名標 'あさぎり', 2개 — 계단 앞쪽 -25.0 과 동쪽 +10.0 에 잘 보이게!) + 조명
        for uu in (-25.0, 10.0):
            fb(Fp, "metal_light", uu, cy - 0.58, 0.0, 2.05, 0.58, 0.08, (0.94, 0.94, 0.92))
            decal("hero", Fp.P(uu, cy - 0.58, 0.048), 1.96, 0.49, Fp.r, 37)
            decal("hero", Fp.P(uu, cy - 0.58, -0.048), 1.96, 0.49, Fp.r @ rot(math.pi), 37)
            HERO_LIGHTS.append(dict(pos=list(Fp.P(uu, cy - 0.25, 0.0)), color="#eef4ff", range=11.0, energy=0.95, shadow=False))
        # 승강장 LED 발차표(1개) + 번선 판
        fb(Fp, "metal_dark", 5.5, cy - 0.52, 0.0, 1.75, 0.48, 0.12, (0.14, 0.15, 0.16))
        decal("hero", Fp.P(5.5, cy - 0.52, -sgn * 0.068), 1.65, 0.42, Fp.r if sgn < 0 else Fp.r @ rot(math.pi), 39)
        for bu in (-28.5, 16.5):
            fb(Fp, "wood", bu, PLAT_Y + 0.44, sgn * 1.15, 2.1, 0.06, 0.45, (0.58, 0.46, 0.32))
            fb(Fp, "wood", bu, PLAT_Y + 0.78, sgn * 1.35, 2.1, 0.34, 0.05, (0.58, 0.46, 0.32))
            for du in (-0.85, 0.85): fb(Fp, "metal_dark", bu + du, PLAT_Y + 0.22, sgn * 1.15, 0.06, 0.44, 0.40)
            hcol(Fp, bu - 1.08, bu + 1.08, sgn * 1.15 - 0.25, sgn * 1.15 + 0.25, PLAT_Y, PLAT_Y + 0.85)
        vp_ = Fp.P(20.5, PLAT_Y, sgn * 1.10)
        _vending(vp_[0], vp_[2], PLAT_Y, yaw=Fp.yaw if sgn < 0 else Fp.yaw + math.pi, body_col=(0.90, 0.94, 0.94))
        # 콘코스(11.71) ↔ 승강장(1.72) 2단 계단! (u = -1.0 → -23.0, 즉 x ≈ 92 → 70)
        _platform_stair(Fp, sgn, u_top=-1.0, u_bot=-23.0)
        # 계단 입구 위 1번선/2번선 안내판(콘코스 높이)
        dsub(Fp.P(-0.2, CONC_Y + 2.65, 0.0), 0.72, 0.72, Fp.r @ rot(math.pi / 2), 38, sub_k)

    # ---- B. 교상역사 본체(橋上駅舎, x 84.5..103.8, z -89.6..-68.6, 바닥 CONC_Y=11.71, 천장 15.3)
    cx0, cx1, cz0, cz1 = 84.5, 103.8, -89.6, -68.6
    CY = CONC_Y; CT = CY + 3.65                                                                 # 15.36 천장
    # 콘코스 바닥판(자유통로 + 개찰 내 콘코스 — 계단 구멍 x 84.5..92.0, z -89.5..-86.1 및 -75.5..-72.1 제외!)
    for rx0, rx1, rz0, rz1 in ((92.0, cx1, cz0, cz1),                                           # 동쪽 자유통로 + 매표·개찰
                               (cx0, 92.0, -86.1, -75.5)):                                      # 서쪽 개찰 내 중앙 데크(선로 위!)
        sbox("terrazzo", rx0, rx1, CY - 0.45, CY + 0.02, rz0, rz1, STN_F)
        scol(rx0, rx1, CY - 0.50, CY + 0.02, rz0, rz1, "concrete")
    # 개찰 내 서쪽 데크 남·북 계단 구멍 추락 방지 난간벽(x 84.5..92.0)
    for zz_ in (-86.05, -75.55):
        sbox("plaster_3", cx0, 92.0, CY, CY + 1.05, zz_ - 0.08, zz_ + 0.08, STN_W)
        sbox("metal_dark", cx0, 92.0, CY + 1.05, CY + 1.12, zz_ - 0.05, zz_ + 0.05, STN_TEAL)
        scol(cx0, 92.0, CY, CY + 1.15, zz_ - 0.10, zz_ + 0.10)
    # 역사 받침 콘크리트 교각(선로 바깥쪽 승강장 뒤·끝에만 세워 기차 통행 완전 확보!)
    for px in (86.0, 95.5, 102.5):
        for pz in (-89.2, -72.3):
            sbox("concrete", px - 0.35, px + 0.35, RAIL_Y0 - 0.2, CY - 0.45, pz - 0.35, pz + 0.35, STN_C)
    # 역사 천장(격자 흡음 천장 office_ceiling!) + 완만한 지붕
    sbox("office_ceiling", cx0 + 0.1, cx1 - 0.1, CT - 0.04, CT + 0.06, cz0 + 0.1, cz1 - 0.1)
    sbox("plaster_3", cx0, cx1, CT + 0.06, CT + 0.22, cz0, cz1, (0.94, 0.94, 0.92))
    roof_gable((cx0 + cx1) * 0.5, (cz0 + cz1) * 0.5, (cx1 - cx0) * 0.5 + 0.4, (cz1 - cz0) * 0.5 + 0.4,
               CT + 0.22, 0.16, 0.7, 0.6, 0.0, "tin", rafters=False, gutter=False, wave_seg=0)
    # 남쪽 정면 벽(z = cz1 = -68.6): 자유통로 넓은 출입구(x 97.6..102.6 열림!) + 朝霧駅 큰 간판 + 시계!
    swall_z("plaster_3", cz1, 0.22, cx0, cx1, CY, CT,
            holes=[(97.6, 102.6, CY, CY + 2.95), (86.5, 96.2, CY + 1.0, CY + 2.9)], col=STN_W)
    sbox("glass_clear", 86.5, 96.2, CY + 1.0, CY + 2.9, cz1 - 0.02, cz1 + 0.02)
    sbox("concrete", 96.8, 103.4, CY + 3.05, CY + 3.22, cz1, cz1 + 1.4, STN_C)                  # 정면 차양
    sbox("wood_dark", 97.2, 103.0, CT - 0.15, CT + 0.72, cz1 + 0.08, cz1 + 0.22, STN_TEAL)
    decal("hero", (100.1, CT + 0.28, cz1 + 0.24), 5.4, 0.78, rot(0.0), 36)                      # 朝霧駅 정면 역명판
    cyl("metal_dark", (94.8, CT + 0.28, cz1 + 0.08), (0, 0, 1), 0.12, 0.58, n=20, col=(0.18, 0.20, 0.22))
    ddisc((94.8, CT + 0.28, cz1 + 0.21), 0.52, rot(0.0), 27, 0)                                 # 역 시계
    # 북쪽 벽(z = cz0 = -89.6): 北口の階段 연결 출입구(x 98.2..103.2 열림!) + 유리창
    swall_z("plaster_3", cz0, 0.22, cx0, cx1, CY, CT,
            holes=[(98.2, 103.2, CY, CY + 2.95), (86.5, 96.2, CY + 1.0, CY + 2.9)], col=STN_W)
    sbox("glass_clear", 86.5, 96.2, CY + 1.0, CY + 2.9, cz0 - 0.02, cz0 + 0.02)
    decal("hero", (100.5, CT + 0.25, cz0 - 0.15), 4.6, 0.68, rot(math.pi), 36)                  # 북구 쪽 朝霧駅 간판
    # 동쪽 벽(x = cx1 = 103.8): 북구 계단 입구(z -89.4..-86.0 열림!) + 넓은 유리창
    swall_x("plaster_3", cx1, 0.22, cz0, cz1, CY, CT,
            holes=[(-89.4, -86.0, CY, CY + 2.95), (-84.5, -70.5, CY + 1.0, CY + 2.9)], col=STN_W)
    sbox("glass_clear", cx1 - 0.02, cx1 + 0.02, CY + 1.0, CY + 2.9, -84.5, -70.5)
    # 서쪽 벽(x = cx0 = 84.5): 선로 위 파노라마 통유리창(기차가 발밑으로 들어오는 풍경!)
    swall_x("plaster_3", cx0, 0.22, -86.2, -75.4, CY, CT,
            holes=[(-85.4, -76.2, CY + 0.95, CY + 3.0)], col=STN_W)
    sbox("glass_clear", cx0 - 0.02, cx0 + 0.02, CY + 0.95, CY + 3.0, -85.4, -76.2)
    for mz in np.linspace(-85.4, -76.2, 5):
        sbox("metal_dark", cx0 - 0.06, cx0 + 0.06, CY + 0.95, CY + 3.0, mz - 0.035, mz + 0.035, STN_TEAL)
    # 개찰구 북/남 경계 벽(x 97.4: 중앙 z -82.2..-76.2 는 개찰구로 열림!)
    # 남쪽(z -76.0..-68.8): 자동매표기(券売機) 3대 + 운임표 + 투시형 유인 역무실(駅務室 · 窓口)!
    swall_x("plaster_3", 97.3, 0.24, -76.2, -68.8, CY, CT,
            holes=[(-75.9, -74.0, CY + 0.98, CY + 2.18)], col=STN_W)
    for k_ in range(3):                                                                         # 자동매표기 3대(화면·버튼·동전투입구)
        zz = -70.5 - k_ * 1.15
        sbox("car_paint", 97.35, 97.85, CY + 0.02, CY + 1.82, zz - 0.44, zz + 0.44, (0.20, 0.34, 0.48))
        sbox("glass", 97.84, 97.87, CY + 1.12, CY + 1.54, zz - 0.32, zz + 0.32)                 # 터치 화면
        sbox("lamp", 97.84, 97.87, CY + 1.58, CY + 1.74, zz - 0.36, zz + 0.36, (0.94, 0.98, 0.92))
        sbox("metal_light", 97.84, 97.90, CY + 0.86, CY + 1.06, zz - 0.34, zz + 0.34, (0.76, 0.78, 0.80))  # 동전·지폐·카드 슬롯
        sbox("metal_dark", 97.84, 97.88, CY + 0.62, CY + 0.78, zz - 0.18, zz + 0.18, (0.16, 0.16, 0.18))   # 승차권 꺼내는 곳
    sbox("sign", 97.46, 97.52, CY + 1.95, CY + 2.68, -73.8, -69.6, (0.94, 0.95, 0.92))          # 노선·운임표(전광판)
    decal("hero", (97.54, CY + 2.32, -71.7), 4.05, 0.68, rot(math.pi / 2), 58)                  # 실제 朝霧線 運賃表 아틀라스!
    dsub((97.56, CY + 2.98, -71.8), 0.72, 0.72, rot(math.pi / 2), 38, 2)                        # きっぷうりば
    # 유인 역무실(駅務室, x 94.2..97.2, z -76.0..-72.0): 투명 창구 유리 너머 역무원 책상·단말기·서류장·전화기·노선운행판!
    sbox("glass_clear", 97.28, 97.32, CY + 0.98, CY + 2.18, -75.9, -74.0)
    dsub((97.44, CY + 2.48, -74.95), 0.56, 0.56, rot(math.pi / 2), 59, 3)                       # 駅務室 표지!
    sbox("wood", 97.25, 97.85, CY + 0.92, CY + 1.00, -76.0, -73.9, (0.62, 0.48, 0.32))          # 창구 카운터
    sbox("wood", 94.6, 96.8, CY + 0.72, CY + 0.78, -75.5, -74.2, (0.66, 0.56, 0.42))            # 역무원 책상
    sbox("plastic", 95.8, 96.3, CY + 0.78, CY + 1.18, -75.1, -74.6, (0.20, 0.22, 0.24))         # 발권 단말기 모니터
    sbox("metal_dark", 95.0, 95.28, CY + 0.78, CY + 0.90, -75.3, -75.0, (0.16, 0.17, 0.18))     # 업무용 전화기
    sbox("metal_light", 94.3, 94.9, CY + 0.02, CY + 1.92, -73.8, -72.2, (0.72, 0.76, 0.74))     # 철제 서류 보관장
    sbox("sign", 95.2, 96.8, CY + 1.35, CY + 2.15, -72.18, -72.12, (0.94, 0.95, 0.92))          # 운행 상황 보드
    HERO_LIGHTS.append(dict(pos=[95.8, CY + 2.6, -74.8], color="#fff4dc", range=5.5, energy=0.95, shadow=False))
    # 자유통로 바닥 노란 점자유도블록(点字ブロック: 남북 출입구 ↔ 개찰구·매표기 안내!)
    sbox("car_paint", 99.65, 99.95, CY + 0.02, CY + 0.036, -89.2, -69.0, (0.94, 0.80, 0.14))
    sbox("car_paint", 98.10, 99.65, CY + 0.02, CY + 0.036, -79.35, -79.05, (0.94, 0.80, 0.14))
    # 북쪽(z -89.4..-82.2): 코인로커 + 역 매점(あさぎり売店) + 동쪽 관광안내도·분리수거함!
    sbox("plaster_3", 97.1, 97.5, CY, CT, -89.4, -82.2, STN_W)
    scol(97.1, 97.5, CY, CT, -89.4, -82.2)
    sbox("car_paint", 97.5, 98.05, CY + 0.02, CY + 1.85, -88.8, -85.6, (0.26, 0.42, 0.58))      # 코인로커 줄
    for lz in np.linspace(-88.6, -85.8, 6):
        sbox("metal_dark", 98.04, 98.07, CY + 0.05, CY + 1.82, lz - 0.015, lz + 0.015)
    # 역 매점(あさぎり売店, x 97.5..99.2, z -85.2..-82.4): 카운터·차양·실제 あさぎり売店 간판(cell 57)·잡지 진열대·음료 쇼케이스!
    sbox("wood", 97.5, 99.1, CY + 0.02, CY + 0.94, -85.2, -82.4, (0.58, 0.42, 0.26))
    scol(97.5, 99.1, CY, CY + 0.98, -85.2, -82.4)
    sbox("car_paint", 97.5, 99.25, CY + 2.25, CY + 2.68, -85.3, -82.3, STN_TEAL)                # 매점 상단 청록 간판띠
    decal("hero", (99.27, CY + 2.46, -83.8), 2.80, 0.42, rot(math.pi / 2), 57)                  # 실제 あさぎり売店 KIOSK 간판!
    # 진열 잡지·과자·음료 쇼케이스
    for k_m in range(6):
        zm_ = -84.95 + k_m * 0.42
        mc_ = [(0.88, 0.26, 0.22), (0.24, 0.52, 0.80), (0.94, 0.78, 0.20), (0.30, 0.64, 0.36), (0.92, 0.54, 0.26), (0.90, 0.88, 0.84)][k_m]
        sbox("sign", 98.55, 99.02, CY + 0.94, CY + 1.24, zm_, zm_ + 0.32, mc_)                  # 잡지·신문 꽂이
    sbox("car_paint", 97.52, 98.22, CY + 0.94, CY + 2.18, -85.05, -83.85, (0.92, 0.94, 0.96))   # 음료 냉장 쇼케이스
    dsub((98.24, CY + 1.56, -84.45), 1.05, 1.05, rot(math.pi / 2), 35, 1)                       # 냉장 쇼케이스 음료 진열 데칼!
    HERO_LIGHTS.append(dict(pos=[98.6, CY + 2.15, -83.8], color="#ffe2a8", range=6.5, energy=1.05, shadow=False))
    # 자유통로 동벽(x=103.5) 역 주변 관광안내도 + 시각표 + 일본식 3구 분리수거함(燃える/びん・かん/新聞)!
    sbox("wood_dark", 103.55, 103.65, CY + 1.05, CY + 2.25, -78.2, -75.4, (0.30, 0.24, 0.18))
    sbox("sign", 103.50, 103.56, CY + 1.12, CY + 2.18, -78.1, -75.5, (0.92, 0.94, 0.86))        # 아사기리 마을 안내도
    dsub((103.48, CY + 1.65, -79.4), 0.72, 0.72, rot(-math.pi / 2), 59, 2)                      # 時刻表 朝霧線!
    for bt_i, bc_ in enumerate(((0.82, 0.24, 0.20), (0.22, 0.46, 0.76), (0.26, 0.58, 0.34))):
        bz_ = -81.8 + bt_i * 0.52
        sbox("metal_light", 103.15, 103.65, CY + 0.02, CY + 0.88, bz_, bz_ + 0.46, (0.86, 0.88, 0.88))
        sbox("car_paint", 103.12, 103.66, CY + 0.88, CY + 0.96, bz_, bz_ + 0.46, bc_)
    # 개찰 안쪽 서쪽 콘코스 유리 대합실(待合室, x 85.0..90.8, z -85.6..-82.4): 유리 칸막이 + 나무/청록 벤치 2조 + 시각표 + 자판기!
    sbox("plaster_3", 85.0, 90.8, CY, CY + 0.95, -82.48, -82.34, STN_W)
    sbox("glass_clear", 85.0, 88.8, CY + 0.95, CY + 2.65, -82.43, -82.39)                       # 대합실 유리벽(동쪽 88.8..90.8 입구 개방!)
    sbox("metal_dark", 85.0, 90.8, CY + 2.62, CY + 2.70, -82.48, -82.34, STN_TEAL)
    scol(85.0, 88.8, CY, CY + 2.7, -82.5, -82.3)
    dsub((88.2, CY + 1.68, -82.32), 0.62, 0.62, rot(0.0), 59, 2)                                # 대합실 시각표!
    _vending(85.45, -83.40, CY, yaw=math.pi / 2, body_col=(0.90, 0.94, 0.96))                   # 대합실 음료 자판기!
    for bx_w in (86.4, 89.0):                                                                   # 대합실 벤치 2개
        sbox("wood", bx_w - 0.9, bx_w + 0.9, CY + 0.44, CY + 0.50, -85.35, -84.85, (0.58, 0.44, 0.28))
        sbox("car_paint", bx_w - 0.9, bx_w + 0.9, CY + 0.50, CY + 0.86, -85.40, -85.32, STN_TEAL)
        scol(bx_w - 0.92, bx_w + 0.92, CY, CY + 0.88, -85.42, -84.82)
    # 중앙 개찰구(改札口, x = 97.3, z = -82.2 .. -76.2): 자동개찰기 4대 + 푸른 IC 카드 터치패드!
    for gz in (-81.9, -80.1, -78.3, -76.5):
        sbox("metal_light", 96.55, 98.05, CY + 0.02, CY + 0.92, gz - 0.14, gz + 0.14, (0.76, 0.78, 0.80))
        sbox("car_paint", 96.55, 98.05, CY + 0.92, CY + 0.98, gz - 0.14, gz + 0.14, STN_TEAL)
        sbox("lamp", 97.72, 97.96, CY + 0.97, CY + 1.00, gz - 0.09, gz + 0.09, (0.22, 0.62, 1.0))   # 푸른 IC 카드 터치패드!
        sbox("lamp", 96.64, 96.88, CY + 0.97, CY + 1.00, gz - 0.09, gz + 0.09, (0.22, 0.62, 1.0))   # 반대편 IC 터치패드!
        sbox("lamp", 98.04, 98.07, CY + 0.68, CY + 0.86, gz - 0.09, gz + 0.09, (0.36, 0.92, 0.46))  # 초록 통과 표시등
        scol(96.55, 98.05, CY, CY + 1.0, gz - 0.15, gz + 0.15)
    # 개찰구 위 매달린 LED 발차표(発車標) + 改札口 표지
    sbox("metal_dark", 97.2, 97.45, CY + 2.55, CY + 3.05, -80.2, -78.2, (0.14, 0.15, 0.16))
    decal("hero", (97.47, CY + 2.80, -79.2), 1.88, 0.44, rot(math.pi / 2), 39)                  # 발차표(바깥쪽)
    dsub((97.47, CY + 2.80, -77.1), 0.62, 0.62, rot(math.pi / 2), 38, 3)                        # 改札口
    # 남구 자유통로 다리 난간·지붕(x 98..102, z -68.6..-55.0)
    for sx in (97.9, 102.1):
        sbox("plaster_3", sx - 0.09, sx + 0.09, CY, CY + 1.12, -68.6, -55.0, STN_W)
        scol(sx - 0.12, sx + 0.12, CY, CY + 1.2, -68.6, -55.0)
        sbox("metal_dark", sx - 0.04, sx + 0.04, CY + 1.12, CY + 1.18, -68.6, -55.0, STN_TEAL)
    # 콘코스 천장 형광등
    for lx, lz in ((100.5, -72.0), (100.5, -79.2), (100.5, -86.0), (92.0, -79.2), (87.5, -80.8)):
        sbox("lamp", lx - 0.7, lx + 0.7, CT - 0.06, CT, lz - 0.09, lz + 0.09)
        HERO_LIGHTS.append(dict(pos=[lx, CT - 0.45, lz], color="#eef5ff", range=10.0, energy=1.05, shadow=False))
    _block([(83.0, -91.0), (105.0, -91.0), (105.0, -68.0), (83.0, -68.0)])
    print("[station] Asagiri Bridge Station + 2 platforms + stairs built")
