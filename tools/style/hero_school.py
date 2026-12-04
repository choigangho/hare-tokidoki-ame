# 県立朝霧高等学校 (hero_shops.py 가 exec 로 읽음, 같은 전역 공유).
# 설계도 v9e-3 (汐見台小 배치 180° 회전 + 2단 구름다리) 기반.
# 부지 x 22..158, z 125..235. 레벨: 운동장 26.3 / 1F·테라스 27.0(실내 27.28) / 2F·안뜰 30.8 / 3F 34.6 / 옥상 38.4.
# 걸어 다니는 곳: 정문 → 園路 → 테라스 → 大階段ホール(1F 昇降口·신발장 → 大階段 → 2F 로비) → 2F 안뜰(은행나무)
#                ↔ 본관 2F 복도 ↔ 2F 실내 구름다리 ↔ A동 계단(1F~3F) → 3F 복도 → 지학실(사진부) + 암실(지학준비실)
#                → 3F 옥상 구름다리(지붕 없음, 1.3 m 철망 난간).
# 기존 자전거 보관소(x 95.5..108.5, z 129.5..150.5)와 교직원 주차(x 143..148.4, z 129..139)는 건드리지 않음.

SG = 26.30     # 운동장단
S0 = 27.00     # 테라스단
SY1 = 27.28    # 1F 실내 바닥(길 리본 27.25 위)
SY2 = 30.80    # 2F 바닥 = 안뜰 = 2F 구름다리
SY3 = 34.60    # 3F 바닥 = 3F 옥상 구름다리
SYR = 38.40    # 옥상 바닥 (3F + 3.8)
SFH = 3.80     # 2F→3F, 3F→옥상 층고

SCH_W = (0.95, 0.94, 0.90)      # 교사 RC 바깥벽(밝은 오프화이트)
SCH_C = (0.76, 0.75, 0.71)      # 노출 콘크리트 띠·차양(庇)·파라펫
SCH_H = (0.87, 0.79, 0.68)      # 大階段ホール 따뜻한 황토/베이지 포인트
SCH_IN = (0.94, 0.93, 0.89)     # 실내 회벽
SCH_F = (0.84, 0.83, 0.80)      # 복도 테라초 바닥
SCH_SASH = (0.74, 0.76, 0.78)   # 알루미늄 창틀
SCH_GRN = (0.18, 0.30, 0.24)    # 학교 칠 쇠(짙은 녹색)


# ------------------------------------------------------------------ 축 정렬 도구(학교 건물은 모두 동서·남북 정렬)
def sbox(m, x0, x1, y0, y1, z0, z1, col=(1, 1, 1)):
    if x1 - x0 <= 1e-4 or y1 - y0 <= 1e-4 or z1 - z0 <= 1e-4: return
    box(m, ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (x1 - x0, y1 - y0, z1 - z0), None, col)


def scol(x0, x1, y0, y1, z0, z1, surf=None):
    if x1 - x0 <= 1e-4 or y1 - y0 <= 1e-4 or z1 - z0 <= 1e-4: return
    pts = [[round(float(x), 4), round(float(y), 4), round(float(z), 4)]
           for x in (x0, x1) for z in (z0, z1) for y in (y0, y1)]
    HERO_COL.append(dict(p=pts, s=surf) if surf else pts)


def sramp_z(x0, x1, z0, z1, yl0, yl1, yt0, yt1, surf=None):
    """z0 → z1 방향 경사 충돌 상자(계단)."""
    pts = [[round(float(x), 4), round(float(y), 4), round(float(z), 4)]
           for x in (x0, x1) for z, yl, yt in ((z0, yl0, yt0), (z1, yl1, yt1)) for y in (yl, yt)]
    HERO_COL.append(dict(p=pts, s=surf) if surf else pts)


def sramp_x(x0, x1, z0, z1, yl0, yl1, yt0, yt1, surf=None):
    """x0 → x1 방향 경사 충돌 상자(계단)."""
    pts = [[round(float(x), 4), round(float(y), 4), round(float(z), 4)]
           for z in (z0, z1) for x, yl, yt in ((x0, yl0, yt0), (x1, yl1, yt1)) for y in (yl, yt)]
    HERO_COL.append(dict(p=pts, s=surf) if surf else pts)


def _carve_rect(u0, u1, v0, v1, holes):
    """직사각형 [u0,u1]×[v0,v1] 에서 구멍 목록 [(hu0,hu1,hv0,hv1), ...] 을 빼고 남은 조각들."""
    rects = [(u0, u1, v0, v1)]
    for hu0, hu1, hv0, hv1 in (holes or ()):
        nxt = []
        for a0, a1, b0, b1 in rects:
            if hu1 <= a0 + 1e-4 or hu0 >= a1 - 1e-4 or hv1 <= b0 + 1e-4 or hv0 >= b1 - 1e-4:
                nxt.append((a0, a1, b0, b1)); continue
            cu0, cu1 = max(a0, hu0), min(a1, hu1)
            cv0, cv1 = max(b0, hv0), min(b1, hv1)
            if cu0 > a0 + 1e-4: nxt.append((a0, cu0, b0, b1))
            if a1 > cu1 + 1e-4: nxt.append((cu1, a1, b0, b1))
            if cv0 > b0 + 1e-4: nxt.append((cu0, cu1, b0, cv0))
            if b1 > cv1 + 1e-4: nxt.append((cu0, cu1, cv1, b1))
        rects = nxt
    return rects


def swall_z(m, z, th, x0, x1, y0, y1, holes=None, col=SCH_W, coll=True):
    """z 고정 벽(동서 방향). holes = [(hx0, hx1, hy0, hy1), ...]."""
    for a0, a1, b0, b1 in _carve_rect(x0, x1, y0, y1, holes):
        sbox(m, a0, a1, b0, b1, z - th / 2, z + th / 2, col)
        if coll: scol(a0, a1, b0, b1, z - th / 2, z + th / 2)


def swall_x(m, x, th, z0, z1, y0, y1, holes=None, col=SCH_W, coll=True):
    """x 고정 벽(남북 방향). holes = [(hz0, hz1, hy0, hy1), ...]."""
    for a0, a1, b0, b1 in _carve_rect(z0, z1, y0, y1, holes):
        sbox(m, x - th / 2, x + th / 2, b0, b1, a0, a1, col)
        if coll: scol(x - th / 2, x + th / 2, b0, b1, a0, a1)


def _suse(kind, id_, pos, tx, tz, **kw):
    """세계 좌표로 Usable(문·스위치·수도꼭지) 추가."""
    f = mkface((pos[0], pos[2]), (-tz, tx), 1.0)
    use_add(kind, id_, f, 0.0, pos[1], 0.0, x=(tx, 0.0, tz), **kw)


def _ribbon_z(z, out_s, x0, x1, floors_y, bay=3.5, win_h=1.75, sill=0.95, clear=False, ledge=True, skip=None):
    """남북 면(z 고정, out_s=+1 남 / -1 북) 1972년 학교 연창(連窓) + 콘크리트 차양(庇)."""
    n = max(1, int(round((x1 - x0) / bay)))
    bw = (x1 - x0) / n
    gmat = "glass_clear" if clear else "glass"
    for fi, fy in enumerate(floors_y):
        wy0, wy1 = fy + sill, fy + sill + win_h
        for k in range(n):
            if skip and skip(fi, k, x0 + (k + 0.5) * bw): continue
            wx0, wx1 = x0 + k * bw + 0.28, x0 + (k + 1) * bw - 0.28
            if not clear:
                sbox("interior", wx0, wx1, wy0, wy1, z + out_s * 0.01 - 0.04, z + out_s * 0.01 + 0.04)
            sbox(gmat, wx0, wx1, wy0, wy1, z + out_s * 0.03 - 0.01, z + out_s * 0.03 + 0.01)
            # 상·하·중간 알루미늄 창틀
            sbox("metal_light", wx0 - 0.03, wx1 + 0.03, wy0 - 0.04, wy0 + 0.03, z + out_s * 0.05 - 0.04, z + out_s * 0.05 + 0.04, SCH_SASH)
            sbox("metal_light", wx0 - 0.03, wx1 + 0.03, wy1 - 0.03, wy1 + 0.04, z + out_s * 0.05 - 0.04, z + out_s * 0.05 + 0.04, SCH_SASH)
            for m_ in (0.0, 0.5, 1.0):
                xm = wx0 + (wx1 - wx0) * m_
                sbox("metal_light", xm - 0.025, xm + 0.025, wy0, wy1, z + out_s * 0.05 - 0.035, z + out_s * 0.05 + 0.035, SCH_SASH)
            sbox("metal_light", wx0, wx1, wy0 + win_h * 0.72, wy0 + win_h * 0.72 + 0.035, z + out_s * 0.05 - 0.03, z + out_s * 0.05 + 0.03, SCH_SASH)
        if ledge:
            lz0, lz1 = (z, z + 0.72) if out_s > 0 else (z - 0.72, z)
            sbox("concrete", x0 - 0.05, x1 + 0.05, fy + sill + win_h + 0.22, fy + sill + win_h + 0.36, lz0, lz1, SCH_C)


def _ribbon_x(x, out_s, z0, z1, floors_y, bay=3.5, win_h=1.75, sill=0.95, clear=False, ledge=True, skip=None):
    """동서 면(x 고정, out_s=+1 동 / -1 서) 학교 연창 + 콘크리트 차양(庇)."""
    n = max(1, int(round((z1 - z0) / bay)))
    bw = (z1 - z0) / n
    gmat = "glass_clear" if clear else "glass"
    for fi, fy in enumerate(floors_y):
        wy0, wy1 = fy + sill, fy + sill + win_h
        for k in range(n):
            if skip and skip(fi, k, z0 + (k + 0.5) * bw): continue
            wz0, wz1 = z0 + k * bw + 0.28, z0 + (k + 1) * bw - 0.28
            if not clear:
                sbox("interior", x + out_s * 0.01 - 0.04, x + out_s * 0.01 + 0.04, wy0, wy1, wz0, wz1)
            sbox(gmat, x + out_s * 0.03 - 0.01, x + out_s * 0.03 + 0.01, wy0, wy1, wz0, wz1)
            sbox("metal_light", x + out_s * 0.05 - 0.04, x + out_s * 0.05 + 0.04, wy0 - 0.04, wy0 + 0.03, wz0 - 0.03, wz1 + 0.03, SCH_SASH)
            sbox("metal_light", x + out_s * 0.05 - 0.04, x + out_s * 0.05 + 0.04, wy1 - 0.03, wy1 + 0.04, wz0 - 0.03, wz1 + 0.03, SCH_SASH)
            for m_ in (0.0, 0.5, 1.0):
                zm = wz0 + (wz1 - wz0) * m_
                sbox("metal_light", x + out_s * 0.05 - 0.035, x + out_s * 0.05 + 0.035, wy0, wy1, zm - 0.025, zm + 0.025, SCH_SASH)
        if ledge:
            lx0, lx1 = (x, x + 0.65) if out_s > 0 else (x - 0.65, x)
            sbox("concrete", lx0, lx1, fy + sill + win_h + 0.22, fy + sill + win_h + 0.36, z0 - 0.05, z1 + 0.05, SCH_C)


def _parapet(x0, x1, z0, z1, yr, ph=1.05, m="plaster_3", col=SCH_W):
    """옥상 바닥 + 둘레 파라펫 + 콘크리트 두겁."""
    sbox("concrete", x0 + 0.1, x1 - 0.1, yr - 0.18, yr + 0.02, z0 + 0.1, z1 - 0.1, (0.62, 0.62, 0.60))
    for a0, a1, b0, b1 in ((x0, x1, z0, z0 + 0.22), (x0, x1, z1 - 0.22, z1),
                           (x0, x0 + 0.22, z0 + 0.22, z1 - 0.22), (x1 - 0.22, x1, z0 + 0.22, z1 - 0.22)):
        sbox(m, a0, a1, yr, yr + ph, b0, b1, col)
        sbox("concrete", a0 - 0.04, a1 + 0.04, yr + ph, yr + ph + 0.09, b0 - 0.04, b1 + 0.04, SCH_C)


def _pipe_rail(a, b, h=1.05, posts=1.8, col=SCH_GRN):
    a, b = Vector(a), Vector(b); d = b - a; L = d.length
    if L < 0.05: return
    cyl("metal_dark", a + Vector((0, h, 0)), d, L, 0.024, n=6, col=col)
    cyl("metal_dark", a + Vector((0, h * 0.52, 0)), d, L, 0.016, n=6, col=col)
    n = max(1, int(round(L / posts)))
    for i in range(n + 1):
        p = a.lerp(b, i / n)
        cyl("metal_dark", p, (0, 1, 0), h, 0.02, n=6, col=col)


# ------------------------------------------------------------------ 1. 大階段ホール (x 56..68, z 174.5..217)
def school_hall(b):
    """1F 昇降口(신발장) → 大階段(27.28 → 30.80) → 2F 로비 → 동쪽 2F 안뜰 / 본관 2F 복도."""
    x0, x1, z0, z1 = 56.0, 68.0, 174.5, 217.0
    HERO_POLY.append(_grow(b["p"], 0.15))
    # 1F 바닥(앞~계단 밑, z 174.5..197) + 2F 바닥(뒤 로비 z 196.5..217 + 동쪽 2F 갤러리 x 64.2..68.0, z 186.0..196.5)
    sbox("terrazzo", x0, x1, S0 - 0.4, SY1, z0, 197.0, SCH_F)
    scol(x0, x1, S0 - 0.4, SY1, z0, 197.0, "concrete")
    # 昇降口 밖 돌 계단(27.0 → 27.14 → 27.28) + 콘크리트 차양(庇)
    sbox("stone_cut", x0 + 2.0, x1 - 2.0, S0 - 0.2, S0 + 0.14, z0 - 1.2, z0 - 0.5, (0.78, 0.77, 0.74))
    scol(x0 + 2.0, x1 - 2.0, S0 - 0.2, S0 + 0.14, z0 - 1.2, z0 - 0.5, "concrete")
    sbox("stone_cut", x0 + 2.0, x1 - 2.0, S0 - 0.2, SY1, z0 - 0.5, z0 + 0.05, (0.78, 0.77, 0.74))
    scol(x0 + 2.0, x1 - 2.0, S0 - 0.2, SY1, z0 - 0.5, z0 + 0.05, "concrete")
    sbox("concrete", x0 + 0.5, x1 - 0.5, SY1 + 3.05, SY1 + 3.35, z0 - 3.0, z0 + 0.1, SCH_C)   # 현관 차양
    for px in (x0 + 1.0, x1 - 1.0):
        sbox("concrete", px - 0.16, px + 0.16, S0 - 0.2, SY1 + 3.05, z0 - 2.7, z0 - 2.38, SCH_C)
        scol(px - 0.16, px + 0.16, S0 - 0.2, SY1 + 3.05, z0 - 2.7, z0 - 2.38)
    dsub((62.0, SY1 + 3.22, z0 - 3.02), 0.56, 0.56, rot(math.pi), 21, 1)                        # 昇降口 판(정사각, 북쪽을 봄)
    # 2F 뒤 로비 바닥(z 196.5..217) + 동쪽 2F 갤러리(x 64.2..68.0, z 186.0..196.5) + 1m 틈(x 68..69) 다리
    sbox("terrazzo", x0, x1, SY2 - 0.28, SY2, 196.5, z1, SCH_F)
    scol(x0, x1, SY2 - 0.28, SY2, 196.5, z1, "concrete")
    sbox("terrazzo", 64.2, 69.2, SY2 - 0.25, SY2, 186.0, 196.5, SCH_F)
    scol(64.2, 69.2, SY2 - 0.25, SY2, 186.0, 196.5, "concrete")
    sbox("pave_conc", 67.8, 69.4, SY2 - 0.25, SY2, 196.5, 207.0, (0.82, 0.81, 0.78))            # 홀 ↔ 안뜰 1m 연결판
    scol(67.8, 69.4, SY2 - 0.25, SY2, 196.5, 207.0, "concrete")
    # 천장(2층 높이 아트리움 z 174.5..217 = y 38.4, 위에 천창)
    sbox("plaster_3", x0, x1, SYR - 0.22, SYR, z0, z1, SCH_IN)
    _parapet(x0, x1, z0, z1, SYR, 1.0, "plaster_3", SCH_H)
    for sz in (182.0, 191.0, 202.0):                                                            # 지붕 천창(天窓)
        sbox("concrete", 58.2, 65.8, SYR, SYR + 0.55, sz - 1.4, sz + 1.4, SCH_C)
        sbox("polycarb", 58.4, 65.6, SYR + 0.55, SYR + 0.62, sz - 1.3, sz + 1.3, (0.92, 0.96, 0.98))
    # ---- 북쪽 정면(z = 174.5): 거대한 유리 커튼월 + 1F 열린 昇降口 유리문
    swall_z("plaster_3", z0, 0.24, x0, x1, SY1, SYR,
            holes=[(59.6, 64.4, SY1, SY1 + 2.65), (57.2, 66.8, SY1 + 3.4, SYR - 0.6)], col=SCH_H)
    sbox("glass_clear", 57.2, 66.8, SY1 + 3.4, SYR - 0.6, z0 - 0.02, z0 + 0.02)                 # 위 대형 아트리움 유리
    for mx in np.linspace(57.2, 66.8, 7):                                                       # 수직 멀리온
        sbox("metal_light", mx - 0.04, mx + 0.04, SY1 + 3.4, SYR - 0.6, z0 - 0.08, z0 + 0.08, SCH_SASH)
    for my in (SY2 + 0.8, SY3 + 0.4):
        sbox("metal_light", 57.2, 66.8, my - 0.05, my + 0.05, z0 - 0.08, z0 + 0.08, SCH_SASH)
    # 1F 현관 좌우 고정 유리 + 중앙 3.8 m 열림(걸어 들어감)
    for gx0, gx1 in ((59.6, 60.2), (63.8, 64.4)):
        sbox("metal_dark", gx0, gx1, SY1, SY1 + 2.65, z0 - 0.06, z0 + 0.06, SCH_GRN)
        scol(gx0, gx1, SY1, SY1 + 2.65, z0 - 0.08, z0 + 0.08)
    sbox("metal_dark", 59.6, 64.4, SY1 + 2.58, SY1 + 2.68, z0 - 0.08, z0 + 0.08, SCH_GRN)
    # ---- 서쪽 벽(x = 56.0, B동·식당 연결): 2F 평탄 로비(z 196.8..200.0) → B동 연결브릿지 & 2F 식당 연결(z 207.8..212.2) 개방!
    swall_x("plaster_3", x0, 0.24, z0, z1, SY1, SYR,
            holes=[(196.8, 200.0, SY2, SY2 + 2.75), (200.8, 206.4, SY2 + 0.9, SY2 + 3.0),
                   (207.8, 212.2, SY2, SY2 + 2.75)], col=SCH_H)
    sbox("glass_clear", x0 - 0.02, x0 + 0.02, SY2 + 0.9, SY2 + 3.0, 200.8, 206.4)
    # 홀 서쪽 ↔ B동 남쪽(x 51.4..56.2, z 194.8..200.4) 2F 실내 유리 연결브릿지!
    sbox("terrazzo", 51.4, 56.2, SY2 - 0.25, SY2, 194.8, 200.4, SCH_F)
    scol(51.4, 56.2, SY2 - 0.25, SY2, 194.8, 200.4, "concrete")
    sbox("plaster_3", 51.4, 56.2, SY3 - 0.22, SY3 + 0.1, 194.8, 200.4, SCH_W)
    swall_x("plaster_3", 51.5, 0.18, 194.8, 200.4, SY2, SY3 - 0.22, holes=[(195.8, 199.4, SY2 + 0.9, SY2 + 2.65)], col=SCH_W)
    sbox("glass_clear", 51.49, 51.51, SY2 + 0.9, SY2 + 2.65, 195.8, 199.4)
    swall_z("plaster_3", 200.3, 0.18, 51.4, 56.2, SY2, SY3 - 0.22, holes=[(52.2, 55.4, SY2 + 0.9, SY2 + 2.65)], col=SCH_W)
    sbox("glass_clear", 52.2, 55.4, SY2 + 0.9, SY2 + 2.65, 200.29, 200.31)
    HERO_LIGHTS.append(dict(pos=[54.0, SY3 - 0.55, 197.6], color="#eef4ff", range=7.0, energy=0.85, shadow=False))
    # 홀 서쪽 ↔ 식당 동쪽(x 54.8..56.2, z 207.5..212.5) 1m 실내 연결통로(바닥·벽·지붕)
    sbox("terrazzo", 54.8, 56.2, SY2 - 0.25, SY2, 207.5, 212.5, SCH_F)
    scol(54.8, 56.2, SY2 - 0.25, SY2, 207.5, 212.5, "concrete")
    sbox("plaster_3", 54.8, 56.2, SY2 + 2.75, SY2 + 3.05, 207.5, 212.5, SCH_W)
    for zz_c in (207.6, 212.4):
        sbox("plaster_3", 54.9, 56.1, SY2, SY2 + 2.78, zz_c - 0.1, zz_c + 0.1, SCH_W)
        scol(54.9, 56.1, SY2, SY2 + 2.78, zz_c - 0.1, zz_c + 0.1)
    swall_z("plaster_3", z1, 0.24, x0, x1, SY2, SYR,
            holes=[(59.5, 64.5, SY2, SY2 + 2.6), (57.5, 66.5, SY3 + 0.6, SYR - 0.6)], col=SCH_H)
    sbox("glass_clear", 57.5, 66.5, SY3 + 0.6, SYR - 0.6, z1 - 0.02, z1 + 0.02)
    # ---- 동쪽 벽(x = 68.0): 2F 본관 복도(z 186.2..189.8) & 2F 안뜰(z 197.5..205.5) 크게 열림 + 위 아트리움 채광창!
    swall_x("plaster_3", x1, 0.24, z0, z1, SY1, SYR,
            holes=[(186.2, 189.8, SY2, SY2 + 3.0), (197.5, 205.5, SY2, SY2 + 2.9),
                   (194.5, 207.5, SY3 + 0.1, SYR - 0.7)], col=SCH_H)
    sbox("glass_clear", x1 - 0.02, x1 + 0.02, SY3 + 0.1, SYR - 0.7, 194.5, 207.5)
    for mz in np.linspace(194.5, 207.5, 6):
        sbox("metal_light", x1 - 0.06, x1 + 0.06, SY3 + 0.1, SYR - 0.7, mz - 0.035, mz + 0.035, SCH_SASH)
    sbox("concrete", x1, x1 + 0.65, SY2 + 2.92, SY2 + 3.08, 196.8, 206.2, SCH_C)                # 안뜰 출입구 위 차양
    # 2F 갤러리 아래 1F 벽(x 64.2..68.0, z 186..196.5 막아 깔끔하게)
    sbox("plaster_3", 64.15, 67.9, SY1, SY2 - 0.25, 186.0, 196.5, SCH_IN)
    scol(64.15, 67.9, SY1, SY2 - 0.25, 186.0, 196.5)
    # 2F 갤러리 난간(계단을 내려다보는 유리·쇠 난간)
    _pipe_rail((64.3, SY2, 186.2), (64.3, SY2, 196.5), h=1.05)
    scol(64.15, 64.45, SY2, SY2 + 1.05, 186.2, 196.5)
    # ---- 1F 昇降口(720명·18학급 전원 1인 1칸 = 720칸 + 교직원/내빈 60칸 = 780칸!): 外履き/上履き 단차 + 4열 양면 격자 下駄箱 + 우산꽂이
    sbox("pave_conc", x0 + 0.15, x1 - 0.15, SY1 - 0.01, SY1 + 0.015, 174.6, 182.6, (0.64, 0.65, 0.64))  # 外履き 어두운 토마 타일
    sbox("wood_dark", x0 + 0.2, x1 - 0.2, SY1, SY1 + 0.08, 182.55, 182.75, (0.48, 0.36, 0.24))          # 上がり框(실내화 경계 턱)
    sbox("terrazzo", x0 + 0.15, x1 - 0.15, SY1, SY1 + 0.07, 182.72, 183.52, (0.88, 0.86, 0.81))         # 上履き 밝은 실내 구역
    sbox("cloth", 60.2, 63.8, SY1 + 0.015, SY1 + 0.032, 174.8, 176.2, (0.16, 0.32, 0.20))               # 대형 현관 매트
    # 4열 下駄箱(6면 × 가로 20칸 × 세로 6단 = 정확히 720칸! 각 칸 32cm×29cm 실제 일본 현립고 규격, 선반+세로 칸막이 경량 격자)
    rr_shoe = random.Random(720)
    locker_specs = [
        (56.65, 0.42, (1,), 0),         # 서벽 단면 (1年 1~3반: 120칸)
        (59.45, 0.72, (-1, 1), 0),      # 서쪽 양면 섬 (1年 4~6반 / 2年 1~3반: 240칸)
        (64.55, 0.72, (-1, 1), 1),      # 동쪽 양면 섬 (2年 4~6반 / 3年 1~3반: 240칸)
        (67.35, 0.42, (-1,), 2),        # 동벽 단면 (3年 4~6반: 120칸)
    ]
    z_sh0, z_sh1 = 175.8, 182.4                                                                         # 길이 6.6m ÷ 20칸 = 33cm/칸!
    for lx_, lw_, sides_, g_idx in locker_specs:
        hw_ = lw_ / 2.0
        sbox("concrete", lx_ - hw_, lx_ + hw_, SY1, SY1 + 0.12, z_sh0, z_sh1, (0.68, 0.68, 0.66))       # 콘크리트 걸레받이
        sbox("wood", lx_ - hw_ + 0.04, lx_ + hw_ - 0.04, SY1 + 0.12, SY1 + 1.92, z_sh0, z_sh1, (0.62, 0.48, 0.32))
        sbox("wood_dark", lx_ - hw_ - 0.02, lx_ + hw_ + 0.02, SY1 + 1.92, SY1 + 1.98, z_sh0 - 0.04, z_sh1 + 0.04)
        scol(lx_ - hw_, lx_ + hw_, SY1, SY1 + 1.98, z_sh0, z_sh1)
        dsub((lx_, SY1 + 1.62, z_sh0 - 0.02), 0.38, 0.38, rot(math.pi), 16, g_idx)                      # 학년 표지(1年·2年·3年)
        for s_ in sides_:
            fx_ = lx_ + s_ * hw_
            # 어두운 내부 배경 1장 + 가로 7선반 + 세로 21칸막이 = 20열×6단(120칸/면) 초고밀도 격자!
            sbox("interior", min(fx_ - s_ * 0.05, fx_), max(fx_ - s_ * 0.05, fx_), SY1 + 0.14, SY1 + 1.90, z_sh0 + 0.04, z_sh1 - 0.04)
            for ry in range(7):
                yy_ = SY1 + 0.12 + ry * 0.30
                sbox("wood", min(fx_ - s_ * 0.08, fx_ + s_ * 0.015), max(fx_ - s_ * 0.08, fx_ + s_ * 0.015), yy_, yy_ + 0.022, z_sh0, z_sh1, (0.66, 0.52, 0.36))
            for rz in range(21):
                zz_ = z_sh0 + rz * ((z_sh1 - z_sh0) / 20.0)
                sbox("wood", min(fx_ - s_ * 0.08, fx_ + s_ * 0.015), max(fx_ - s_ * 0.08, fx_ + s_ * 0.015), SY1 + 0.12, SY1 + 1.92, zz_ - 0.01, zz_ + 0.01, (0.64, 0.50, 0.34))
            # 대표 실내화(上履き)·운동화 22켤레/면 배치
            for _ in range(22):
                rz_i = rr_shoe.randrange(20); ry_i = rr_shoe.randrange(6)
                zz_c = z_sh0 + (rz_i + 0.5) * ((z_sh1 - z_sh0) / 20.0)
                yy_c = SY1 + 0.15 + ry_i * 0.30
                sc_ = (0.92, 0.92, 0.90) if rr_shoe.random() < 0.72 else (0.24, 0.28, 0.42)
                sbox("cloth", min(fx_ - s_ * 0.04, fx_ + s_ * 0.025), max(fx_ - s_ * 0.04, fx_ + s_ * 0.025), yy_c, yy_c + 0.085, zz_c - 0.09, zz_c + 0.09, sc_)
    # 교직원·내빈 전용 신발장 60칸(1F 동쪽 벽면 z 183.0..185.8, 職員 표지)
    sbox("wood", 64.5, 67.6, SY1 + 0.12, SY1 + 1.85, 185.45, 185.95, (0.56, 0.44, 0.30))
    sbox("interior", 64.56, 67.54, SY1 + 0.16, SY1 + 1.80, 185.42, 185.46)
    for ry in range(7): sbox("wood", 64.5, 67.6, SY1 + 0.12 + ry * 0.285, SY1 + 0.145 + ry * 0.285, 185.40, 185.50, (0.62, 0.48, 0.32))
    for rx in range(11): sbox("wood", 64.5 + rx * 0.31 - 0.01, 64.5 + rx * 0.31 + 0.01, SY1 + 0.12, SY1 + 1.85, 185.40, 185.50, (0.60, 0.46, 0.32))
    dsub((66.05, SY1 + 2.15, 185.44), 0.38, 0.38, rot(math.pi), 16, 3)                                  # 職員 표지!
    scol(64.5, 67.6, SY1, SY1 + 1.9, 185.4, 185.98)
    # 입구 양옆 쇠 우산꽂이 줄(傘立て)
    for ux0, ux1 in ((56.4, 59.2), (64.8, 67.6)):
        sbox("metal_dark", ux0, ux1, SY1, SY1 + 0.56, 174.75, 175.32, SCH_GRN)
        sbox("metal_light", ux0 + 0.06, ux1 - 0.06, SY1 + 0.52, SY1 + 0.56, 174.82, 175.25, (0.78, 0.80, 0.78))
    dsub((56.16, SY1 + 2.4, 182.8), 0.55, 0.55, rot(math.pi / 2), 26, 1)                        # 1F 표지
    dsub((56.16, SY2 + 2.4, 198.0), 0.55, 0.55, rot(math.pi / 2), 26, 2)                        # 2F 표지
    decal("hero", (56.16, SY2 + 1.65, 202.0), 2.4, 0.65, rot(math.pi / 2), 24)                  # 2F 홀 게시판
    dsub((67.84, SY2 + 2.55, 192.0), 0.44, 0.44, rot(-math.pi / 2), 43, 1)                      # 保健室 안내 표지
    # ---- 大階段 (x 56.3..64.1, z 183.5..196.5, y 27.28 → 30.80, 20단!)
    ns = 20; sz0, sz1 = 183.5, 196.5; dz = (sz1 - sz0) / ns; dy = (SY2 - SY1) / ns
    for k in range(ns):
        yt = SY1 + (k + 1) * dy; za = sz0 + k * dz; zb = za + dz + 0.02
        sbox("terrazzo", 56.3, 64.1, SY1 - 0.1, yt, za, zb, SCH_F)
        sbox("wood_dark", 56.3, 64.1, yt - 0.03, yt + 0.005, za, za + 0.05)                     # 미끄럼 방지 코
    sramp_z(56.3, 64.1, sz0, sz1, SY1 - 0.2, SY1 - 0.2, SY1, SY2, "concrete")                    # 부드러운 경사 충돌!
    _pipe_rail((56.45, SY1, sz0), (56.45, SY2, sz1), h=0.95)
    _pipe_rail((60.2, SY1, sz0), (60.2, SY2, sz1), h=0.95)                                      # 중앙 손잡이(좌 3.7m·우 3.9m 넉넉!)
    _pipe_rail((63.95, SY1, sz0), (63.95, SY2, sz1), h=0.95)
    # 조명(1F 현관 + 대계단 위 + 2F 로비)
    for p, en in (((62.0, SY1 + 3.0, 178.5), 1.1), ((60.5, SY2 + 3.8, 190.0), 1.1),
                  ((62.0, SY2 + 3.4, 203.0), 1.0), ((66.2, SY2 + 3.2, 191.5), 0.9)):
        sbox("lamp", p[0] - 0.6, p[0] + 0.6, p[1] + 0.15, p[1] + 0.22, p[2] - 0.08, p[2] + 0.08)
        HERO_LIGHTS.append(dict(pos=list(p), color="#eef4ff", range=9.0, energy=en, shadow=False))
    print("[school] hall built")


# ------------------------------------------------------------------ 공통 복도 표지·수음대(水飲み場)·안전소품 도우미
def _sch_protruding_sign(x, y, z, cell, sub, out_z=1.0):
    """일본 학교 복도 특유의 突き出し室名札(복도로 수직 돌출된 양면 교실 명판, 높이 y+2.42m)."""
    zc = z + out_z * 0.24
    sbox("metal_light", x - 0.025, x + 0.025, y + 2.26, y + 2.66, min(z, z + out_z * 0.46), max(z, z + out_z * 0.46), (0.88, 0.90, 0.90))
    dsub((x - 0.032, y + 2.46, zc), 0.38, 0.38, rot(-math.pi / 2), cell, sub)
    dsub((x + 0.032, y + 2.46, zc), 0.38, 0.38, rot(math.pi / 2), cell, sub)


def _sch_drinking_fountain(x0, x1, y, z_wall, out_z=1.0):
    """일본 학교 복도 흰 타일 水飲み場(음수대·손씻기 수조 + 크롬 수도꼭지 4개 + 거울 + 주황망 비누)."""
    za = z_wall + out_z * 0.06; zb = z_wall + out_z * 0.56
    z_lo, z_hi = min(za, zb), max(za, zb)
    sbox("tile100", x0, x1, y, y + 0.78, z_lo, z_hi, (0.90, 0.92, 0.92))                        # 흰 타일 수조 본체
    sbox("tile100", x0, x1, y + 0.78, y + 1.48, min(z_wall, za), max(z_wall, za), (0.92, 0.94, 0.94))  # 타일 물튐벽
    sbox("glass", x0 + 0.25, x1 - 0.25, y + 1.15, y + 1.75, min(z_wall, z_wall + out_z * 0.09), max(z_wall, z_wall + out_z * 0.09), (0.80, 0.88, 0.92))
    for fx_ in np.linspace(x0 + 0.35, x1 - 0.35, 4):
        cyl("metal_light", (fx_, y + 0.94, z_wall + out_z * 0.14), (0, 0, out_z), 0.16, 0.016, n=6, col=(0.86, 0.88, 0.90))
        blob("car_paint", (fx_, y + 0.82, z_wall + out_z * 0.24), (0.045, 0.055, 0.035), sub=1, col=(0.94, 0.54, 0.18))  # 주황망 비누!
    scol(x0, x1, y, y + 0.82, z_lo, z_hi)


def _sch_hallway_safety(x, y, z_wall, out_z=1.0):
    """복도 벽 붉은 소화기(消火器) + 3:40 학교 벽시계."""
    zc = z_wall + out_z * 0.18
    cyl("car_paint", (x, y + 0.02, zc), (0, 1, 0), 0.48, 0.075, n=10, col=(0.86, 0.16, 0.14))
    cyl("metal_dark", (x, y + 0.50, zc), (0, 1, 0), 0.10, 0.035, n=6, col=(0.18, 0.20, 0.22))
    ddisc((x, y + 2.48, z_wall + out_z * 0.06), 0.34, rot(0.0 if out_z > 0 else math.pi), 27, 0)


# ------------------------------------------------------------------ 공통 실내 교실 가구 도우미(40명급 일본 고교 표준 교실)
def _sch_classroom(x0, x1, z0, z1, yf, yt, seed=0, cols=5, rows=6):
    """일반 교실 내부 채우기: 서쪽 녹색 칠판·교단·교탁 + 학생 책걸상(cols×rows + 열별 통로 보존 충돌) + 동쪽 개인 사물함(ロッカー)·청소도구함 + 형광등."""
    # 밝은 원목 교실 마루
    sbox("wood", x0 + 0.12, x1 - 0.12, yf - 0.02, yf + 0.015, z0 + 0.12, z1 - 0.12, (0.72, 0.58, 0.40))
    # 서벽(x0) 녹색 대형 칠판 + 분필받이 + 목재 교단 + 교탁
    zc_ = 0.5 * (z0 + z1)
    sbox("wood_dark", x0 + 0.14, x0 + 0.22, yf + 0.96, yf + 2.26, zc_ - 2.35, zc_ + 2.35, (0.42, 0.30, 0.20))
    sbox("blackboard", x0 + 0.20, x0 + 0.25, yf + 1.02, yf + 2.20, zc_ - 2.25, zc_ + 2.25)
    sbox("wood", x0 + 0.22, x0 + 1.45, yf, yf + 0.16, zc_ - 2.4, zc_ + 2.4, (0.64, 0.50, 0.34))         # 교단
    sbox("wood_dark", x0 + 1.05, x0 + 1.65, yf + 0.16, yf + 1.04, zc_ - 0.42, zc_ + 0.42, (0.48, 0.36, 0.24))  # 교탁
    # 학생 책걸상 (cols × rows = 30조, 서쪽 칠판을 바라봄; 열 사이 보행 통로 100% 확보!)
    dx_d = (x1 - x0 - 3.6) / max(1, cols)
    dz_d = (z1 - z0 - 2.4) / max(1, rows)
    for ci in range(cols):
        cx_ = x0 + 2.45 + ci * dx_d
        for ri in range(rows):
            cz_ = z0 + 1.25 + ri * dz_d
            sbox("wood", cx_ - 0.22, cx_ + 0.22, yf + 0.70, yf + 0.74, cz_ - 0.30, cz_ + 0.30, (0.72, 0.58, 0.38))  # 책상 상판
            sbox("metal_dark", cx_ - 0.20, cx_ + 0.20, yf, yf + 0.70, cz_ - 0.27, cz_ - 0.24, (0.34, 0.36, 0.38))   # 다리
            sbox("metal_dark", cx_ - 0.20, cx_ + 0.20, yf, yf + 0.70, cz_ + 0.24, cz_ + 0.27, (0.34, 0.36, 0.38))
            sbox("wood", cx_ + 0.28, cx_ + 0.58, yf + 0.42, yf + 0.45, cz_ - 0.20, cz_ + 0.20, (0.66, 0.52, 0.34))  # 의자 좌판
            sbox("wood", cx_ + 0.54, cx_ + 0.58, yf + 0.45, yf + 0.78, cz_ - 0.20, cz_ + 0.20, (0.66, 0.52, 0.34))  # 등받이
        # 각 책상 열에 경량 블록 충돌(열 사이 보행 통로는 완전 개방!)
        if dx_d > 1.35:
            scol(cx_ - 0.22, cx_ + 0.52, yf, yf + 0.74, z0 + 0.95, z0 + 1.25 + (rows - 1) * dz_d + 0.28)
    # 동벽(x1) 뒤쪽 학생 개인 사물함(ロッカー) + 청소도구함
    sbox("metal_light", x1 - 0.55, x1 - 0.14, yf, yf + 1.35, z0 + 1.2, z1 - 2.4, (0.76, 0.78, 0.78))
    sbox("wood_dark", x1 - 0.60, x1 - 0.14, yf, yf + 1.95, z1 - 2.2, z1 - 1.2, (0.48, 0.36, 0.24))      # 청소도구함
    # 천장 형광등 2줄 + 조명 1기
    for fx_ in (x0 + (x1 - x0) * 0.33, x0 + (x1 - x0) * 0.68):
        sbox("lamp", fx_ - 0.12, fx_ + 0.12, yt - 0.28, yt - 0.23, zc_ - 1.8, zc_ + 1.8)
    HERO_LIGHTS.append(dict(pos=[0.5 * (x0 + x1), yt - 0.55, zc_], color="#f2f6ff", range=11.0, energy=0.90, shadow=False))


# ------------------------------------------------------------------ 2. 본관 일반교실동 (x 69..104, z 168..190) — 1F·2F·3F 전면 내부 개방 + 옥상 개방
def school_main(b):
    """3층 RC 일반교실동.
      - 1F(27.28): 남쪽 복도 + 도서실(図書室) + 보건실(保健室) 개방(북쪽 중앙 현관으로 입장!)
      - 2F(30.80): 남쪽 복도 + 동쪽 통로 + 1-1 · 1-2 · 2-1 교실 3실 전면 개방!
      - 3F(34.60): 동쪽 계단실(옥상 탑옥 개방!) + 3F 남쪽 복도 + 3-1 교실 + 음악실(音楽室, 그랜드 피아노) 전면 개방!"""
    x0, x1, z0, z1 = 69.0, 104.0, 168.0, 190.0
    HERO_POLY.append(_grow(b["p"], 0.15))
    # ---- 공통 층 바닥 슬래브(1F SY1: 동쪽 지하 계단 구멍 x 98.4..100.8, z 171.2..177.8 제외! / 2F SY2 / 3F SY3) + 흰 흡음 천장!
    for fx0, fx1, fz0, fz1 in (
        (x0, 98.4, z0, z1),
        (100.8, x1, z0, z1),
        (98.4, 100.8, z0, 171.2),
        (98.4, 100.8, 177.8, z1),
    ):
        sbox("terrazzo", fx0, fx1, S0 - 0.4, SY1, fz0, fz1, SCH_F)
        scol(fx0, fx1, S0 - 0.4, SY1, fz0, fz1, "concrete")
    # 1F 지하 보일러실 계단 구멍 추락 방지 난간(남쪽 z=177.8 입구만 열림!)
    _pipe_rail((98.4, SY1, 171.2), (100.8, SY1, 171.2), h=1.0)
    _pipe_rail((98.4, SY1, 171.2), (98.4, SY1, 177.8), h=1.0)
    _pipe_rail((100.8, SY1, 171.2), (100.8, SY1, 177.8), h=1.0)
    scol(98.35, 98.48, SY1, SY1 + 1.05, 171.2, 177.8)
    scol(100.72, 100.85, SY1, SY1 + 1.05, 171.2, 177.8)
    scol(98.4, 100.8, SY1, SY1 + 1.05, 171.1, 171.25)
    sbox("office_ceiling", x0 + 0.1, x1 - 0.1, SY2 - 0.24, SY2 - 0.16, z0 + 0.1, z1 - 0.1)       # 1F 격자 흡음 천장
    sbox("terrazzo", x0, x1, SY2 - 0.16, SY2, z0, z1, SCH_F)                                     # 2F 전체 바닥
    scol(x0, x1, SY2 - 0.22, SY2, z0, z1, "concrete")
    sbox("office_ceiling", x0 + 0.1, x1 - 0.1, SY3 - 0.24, SY3 - 0.16, z0 + 0.1, z1 - 0.1)       # 2F 격자 흡음 천장
    sbox("terrazzo", x0, x1, SY3 - 0.16, SY3, z0, z1, SCH_F)                                     # 3F 전체 바닥
    scol(x0, x1, SY3 - 0.22, SY3, z0, z1, "concrete")
    sbox("office_ceiling", x0 + 0.1, 97.3, SYR - 0.24, SYR - 0.18, z0 + 0.1, z1 - 0.1)           # 3F 격자 흡음 천장
    # 1F 북쪽 중앙 출입구 돌계단(테라스 27.00 → 1F 27.28)
    sbox("stone_cut", 88.0, 92.0, S0 - 0.1, SY1, z0 - 1.1, z0 + 0.05, (0.78, 0.77, 0.74))
    sramp_z(88.0, 92.0, z0 - 1.1, z0 + 0.05, S0 - 0.15, S0 - 0.15, S0, SY1, "concrete")
    # ---- 외벽(북 z0, 서 x0, 동 x1, 남 z1) — 층별 창문 및 출입구 전부 정밀 개방!
    # 북벽(z0 = 168.0): 1F 중앙 출입구(88.2..91.8) + 1~3F 채광 투명창들!
    n_holes = [(88.2, 91.8, SY1, SY1 + 2.55)]
    for fl_y in (SY1, SY2, SY3):
        for wx_ in np.arange(71.2, 102.5, 4.2):
            if fl_y == SY1 and 86.5 < wx_ < 93.5: continue
            n_holes.append((wx_ - 1.45, wx_ + 1.45, fl_y + 0.95, fl_y + 2.70))
    swall_z("plaster_3", z0 + 0.1, 0.22, x0, x1, SY1, SYR, holes=n_holes, col=SCH_W)
    for hx0, hx1, hy0, hy1 in n_holes[1:]:
        sbox("glass_clear", hx0, hx1, hy0, hy1, z0 + 0.09, z0 + 0.11)
        sbox("metal_light", (hx0 + hx1) * 0.5 - 0.025, (hx0 + hx1) * 0.5 + 0.025, hy0, hy1, z0 + 0.06, z0 + 0.14, SCH_SASH)
    # 서벽(x0 = 69.0): 2F 대계단 홀 연결(z 186.2..189.8) 크게 열림!
    swall_x("plaster_3", x0 + 0.1, 0.22, z0, z1, SY1, SYR,
            holes=[(186.2, 189.8, SY2, SY2 + 3.0)], col=SCH_W)
    # 동벽(x1 = 104.0): 1F 남쪽 출구(186.4..189.4), 2F 구름다리(170.2..173.8) + 창, 3F 구름다리(170.2..173.8) + 창!
    swall_x("plaster_3", x1 - 0.1, 0.22, z0, z1, SY1, SYR,
            holes=[(186.4, 189.4, SY1, SY1 + 2.55),
                   (170.2, 173.8, SY2, SY2 + 2.75), (176.5, 183.5, SY2 + 1.0, SY2 + 2.75),
                   (170.2, 173.8, SY3, SY3 + 2.80), (175.4, 181.0, SY3 + 1.0, SYR - 0.5)], col=SCH_W)
    sbox("glass_clear", x1 - 0.11, x1 - 0.09, SY2 + 1.0, SY2 + 2.75, 176.5, 183.5)
    sbox("glass_clear", x1 - 0.11, x1 - 0.09, SY3 + 1.0, SYR - 0.5, 175.4, 181.0)
    dsub((104.04, SY3 + 3.05, 172.0), 0.48, 0.48, rot(math.pi / 2), 26, 3)                      # 3F 표지
    # 남벽(z1 = 190.0): 2F 안뜰 출입구(84.5..88.5) + 남동 연결복도 출구(100.8..103.6) + 1~3F 투명 복도 창들!
    s_holes = [(84.5, 88.5, SY2, SY2 + 2.55), (100.8, 103.6, SY2, SY2 + 2.65)]
    for fl_y in (SY1, SY2, SY3):
        for cx in (71.5, 75.5, 79.5, 82.8, 91.2, 95.2, 99.2):
            s_holes.append((cx - 1.3, cx + 1.3, fl_y + 0.95, fl_y + 2.75))
    swall_z("plaster_3", z1 - 0.1, 0.22, x0, x1, SY1, SYR, holes=s_holes, col=SCH_W)
    for hx0, hx1, hy0, hy1 in s_holes[2:]:
        sbox("glass_clear", hx0, hx1, hy0, hy1, z1 - 0.11, z1 - 0.09)
        sbox("metal_light", (hx0 + hx1) * 0.5 - 0.025, (hx0 + hx1) * 0.5 + 0.025, hy0, hy1, z1 - 0.13, z1 - 0.07, SCH_SASH)

    # ---- 1F 내부(y = SY1): 남쪽 복도(z 186..190) + 도서실(図書室, x 69..85) + 보건실(保健室, x 85..97.4) + 1F 로비(x 97.4..104)
    # 1F 복도 칸막이벽(z = 186.0): 도서실 문(72..73.8, 82..83.8), 보건실 문(87..88.8), 로비 개방(97.6..103.6)
    swall_z("plaster_3", 186.0, 0.16, x0, x1, SY1, SY2 - 0.22,
            holes=[(72.0, 73.8, SY1, SY1 + 2.2), (82.0, 83.8, SY1, SY1 + 2.2),
                   (87.0, 88.8, SY1, SY1 + 2.2), (97.6, 103.6, SY1, SY1 + 2.65)], col=SCH_IN)
    swall_x("plaster_3", 85.0, 0.16, z0, 186.0, SY1, SY2 - 0.22, col=SCH_IN)                    # 도서실/보건실 칸막이
    swall_x("plaster_3", 97.4, 0.16, z0, 186.0, SY1, SY2 - 0.22,
            holes=[(182.0, 184.2, SY1, SY1 + 2.2)], col=SCH_IN)                                 # 보건실/로비 칸막이
    # 1F 도서실(図書室, x 69..85, z 168..186): 대형 양면 서가 5열(컬러 책등!) + 열람 테이블 4대 + 대출 카운터
    sbox("wood", 69.2, 84.8, SY1 - 0.01, SY1 + 0.02, 168.2, 185.8, (0.68, 0.55, 0.38))
    rr_lib = random.Random(721)
    book_cols = [(0.74, 0.22, 0.18), (0.18, 0.34, 0.58), (0.24, 0.50, 0.30), (0.86, 0.72, 0.24), (0.88, 0.86, 0.80)]
    for sx_l in (71.2, 74.0, 76.8, 79.6, 82.4):
        sbox("wood_dark", sx_l - 0.30, sx_l + 0.30, SY1, SY1 + 2.05, 170.2, 177.2, (0.44, 0.32, 0.22))
        scol(sx_l - 0.32, sx_l + 0.32, SY1, SY1 + 2.05, 170.2, 177.2)
        for sh_y in (0.35, 0.72, 1.09, 1.46, 1.80):
            for bz_ in np.arange(170.5, 176.8, 0.95):
                sbox("cloth", sx_l - 0.33, sx_l + 0.33, SY1 + sh_y, SY1 + sh_y + 0.24, bz_, bz_ + 0.80, rr_lib.choice(book_cols))
    for tx_l in (72.5, 76.5, 80.5):                                                             # 열람 테이블 & 의자
        sbox("wood", tx_l - 1.2, tx_l + 1.2, SY1 + 0.72, SY1 + 0.77, 179.5, 181.1, (0.72, 0.58, 0.40))
        sbox("metal_dark", tx_l - 1.1, tx_l - 1.02, SY1, SY1 + 0.72, 179.6, 181.0)
        sbox("metal_dark", tx_l + 1.02, tx_l + 1.1, SY1, SY1 + 0.72, 179.6, 181.0)
        scol(tx_l - 1.22, tx_l + 1.22, SY1, SY1 + 0.78, 179.48, 181.12)
    sbox("wood_dark", 81.8, 84.4, SY1, SY1 + 0.96, 182.8, 183.7, (0.48, 0.36, 0.24))            # 사서 대출 카운터
    dsub((73.0, SY1 + 2.48, 186.12), 0.42, 0.42, rot(0.0), 42, 3)                               # 図書室 표지
    HERO_LIGHTS.append(dict(pos=[77.0, SY2 - 0.6, 177.0], color="#f5f8ff", range=13.0, energy=1.0, shadow=False))
    # 1F 보건실(保健室, x 85..97.4, z 168..186): 흰 침대 3대 + 커튼 칸막이 + 흰 약품장 + 양호교사 책상
    for bx_h in (86.8, 89.2, 91.6):
        sbox("metal_light", bx_h - 0.55, bx_h + 0.55, SY1 + 0.42, SY1 + 0.52, 179.5, 181.6, (0.90, 0.92, 0.92))
        sbox("cloth", bx_h - 0.52, bx_h + 0.52, SY1 + 0.52, SY1 + 0.68, 179.55, 181.55, (0.96, 0.96, 0.98))
        sbox("cloth", bx_h - 0.35, bx_h + 0.35, SY1 + 0.68, SY1 + 0.80, 179.6, 180.05, (0.98, 0.98, 0.98))  # 베개
        sbox("cloth", bx_h + 0.95, bx_h + 1.00, SY1 + 0.35, SY1 + 2.25, 179.2, 181.8, (0.94, 0.96, 0.92))   # 커튼 칸막이
        scol(bx_h - 0.58, bx_h + 0.58, SY1, SY1 + 0.82, 179.48, 181.62)
    sbox("metal_light", 95.8, 97.1, SY1, SY1 + 1.95, 171.0, 175.5, (0.94, 0.95, 0.95))          # 흰 약품장
    sbox("wood", 93.2, 95.2, SY1 + 0.72, SY1 + 0.78, 172.5, 173.7, (0.76, 0.66, 0.52))          # 양호교사 책상
    dsub((88.0, SY1 + 2.48, 186.12), 0.42, 0.42, rot(0.0), 43, 1)                               # 保健室 표지
    HERO_LIGHTS.append(dict(pos=[91.5, SY2 - 0.6, 177.0], color="#f8fff8", range=12.0, energy=0.95, shadow=False))

    # ---- 2F 내부(y = SY2): 기존 남쪽 복도(z 186..190) + 동쪽 통로(x 100.4..104) + 북쪽 3개 일반교실(1-1, 1-2, 2-1) 전면 개방!
    # 2F 북쪽 끝(x 100.4..104.0, z = 168..169.8 막음)
    sbox("plaster_3", 100.4, x1, SY2, SY3, z0, 169.8, SCH_W)
    scol(100.4, x1, SY2, SY3, z0, 169.8)
    # 2F 복도 북벽(z = 186.0): 1-1(69..79.4), 1-2(79.4..89.8), 2-1(89.8..100.4) 각 앞뒤 열린 출입구 2개 + 상부 채광창!
    c2_holes = [
        (70.5, 72.3, SY2, SY2 + 2.15), (76.8, 78.6, SY2, SY2 + 2.15), (72.8, 76.3, SY2 + 1.1, SY2 + 2.4),
        (80.8, 82.6, SY2, SY2 + 2.15), (87.2, 89.0, SY2, SY2 + 2.15), (83.1, 86.7, SY2 + 1.1, SY2 + 2.4),
        (91.2, 93.0, SY2, SY2 + 2.15), (97.6, 99.4, SY2, SY2 + 2.15), (93.5, 97.1, SY2 + 1.1, SY2 + 2.4),
    ]
    swall_z("plaster_3", 186.0, 0.16, x0, 100.4, SY2, SY3 - 0.22, holes=c2_holes, col=SCH_IN)
    for hx0, hx1, hy0, hy1 in (c2_holes[2], c2_holes[5], c2_holes[8]):
        sbox("glass_clear", hx0, hx1, hy0, hy1, 185.99, 186.01)
    # 2F 교실 간 칸막이벽 + 동쪽 복도 벽(x = 100.4)
    for px_w in (79.4, 89.8, 100.4):
        swall_x("plaster_3", px_w, 0.16, z0, 186.0, SY2, SY3 - 0.22, col=SCH_IN)
    # 2F 교실 3실(1-1, 1-2, 2-1) 40명급 내부 가구 채우기!
    _sch_classroom(69.2, 79.3, 168.2, 185.8, SY2, SY3, seed=11, cols=4, rows=6)
    _sch_classroom(79.5, 89.7, 168.2, 185.8, SY2, SY3, seed=12, cols=4, rows=6)
    _sch_classroom(89.9, 100.3, 168.2, 185.8, SY2, SY3, seed=21, cols=4, rows=6)
    # 2F 복도 돌출 교실명판(1-1, 1-2, 2-1) + 소화전 + 형광등
    for dx_, cell_i, sub_k in ((71.4, 42, 0), (81.7, 51, 0), (92.1, 42, 1)):
        sbox("metal_light", dx_ - 0.02, dx_ + 0.02, SY2 + 2.34, SY2 + 2.78, 186.08, 186.54, (0.90, 0.90, 0.88))
        for s_ in (-1, 1):
            dsub((dx_ + s_ * 0.024, SY2 + 2.56, 186.32), 0.42, 0.42, rot(math.pi / 2 if s_ > 0 else -math.pi / 2), cell_i, sub_k)
    sbox("mail_red", 89.3, 90.0, SY2 + 0.6, SY2 + 1.5, 186.04, 186.20)
    dsub((89.65, SY2 + 1.25, 186.21), 0.34, 0.34, rot(0), 27, 3)
    for lx in (74.0, 86.5, 97.5):
        sbox("lamp", lx - 0.6, lx + 0.6, SY3 - 0.32, SY3 - 0.26, 187.8, 188.0)
        HERO_LIGHTS.append(dict(pos=[lx, SY3 - 0.55, 187.9], color="#eef4ff", range=7.5, energy=0.85, shadow=False))
    HERO_LIGHTS.append(dict(pos=[102.2, SY3 - 0.55, 176.0], color="#eef4ff", range=7.5, energy=0.85, shadow=False))

    # ---- 3F 동쪽 계단실 (x 97.4..104.0, z 169.8..182.2: 3F 옥상 구름다리 34.6 → 중참 36.5 → 옥상 탑옥 38.4!) + 서쪽 3F 복도 연결!
    sbox("plaster_3", 97.4, x1, SY3, SYR, z0, 169.8, SCH_W)                                     # 계단실 북쪽 벽체
    scol(97.4, x1, SY3, SYR, z0, 169.8)
    # 3F 계단실 남쪽 벽체(z = 182.2) + 서쪽 벽체(x = 97.4): 3F 구름다리 ↔ 음악실 직결 문(z 170.6..173.4) & 남쪽 복도 개방!!
    swall_z("plaster_3", 182.2, 0.20, 97.4, x1, SY3, SYR, holes=[(97.6, 100.2, SY3, SY3 + 2.65)], col=SCH_IN)
    swall_x("plaster_3", 97.4, 0.20, z0, 186.0, SY3, SYR, holes=[(170.6, 173.4, SY3, SY3 + 2.45)], col=SCH_IN)
    # 꺾인 계단 1줄기(동쪽 줄 x 100.7..103.8, z 174.6 → 179.8, y 34.60 → 36.50) + 중참 + 2줄기(서쪽 줄 x 97.5..100.4, z 179.8 → 174.6, y 36.50 → 38.40)
    ym_ = SY3 + 1.90
    ns_ = 11; dz_ = (179.8 - 174.6) / ns_; dy_ = 1.90 / ns_
    for k_ in range(ns_):
        za = 174.6 + k_ * dz_; zb = za + dz_ + 0.02; yt = SY3 + (k_ + 1) * dy_
        sbox("concrete", 100.7, 103.8, yt - dy_ - 0.16, yt, za, zb, (0.76, 0.75, 0.72))
    sramp_z(100.7, 103.8, 174.6, 179.8, SY3 - 0.25, ym_ - 0.25, SY3, ym_, "concrete")
    sbox("terrazzo", 97.5, 103.8, ym_ - 0.08, ym_, 179.8, 182.1, SCH_F)                         # 중참(y 36.50, 하부 1.82m 확보)
    scol(97.5, 103.8, ym_ - 0.08, ym_, 179.8, 182.1, "concrete")
    for k_ in range(ns_):
        zb = 179.8 - k_ * dz_; za = zb - dz_ - 0.02; yt = ym_ + (k_ + 1) * dy_
        sbox("concrete", 97.5, 100.4, yt - dy_ - 0.10, yt, za, zb, (0.76, 0.75, 0.72))
    sramp_z(97.5, 100.4, 174.6, 179.8, SYR - 0.10, ym_ - 0.10, SYR, ym_, "concrete")
    sbox("plaster_3", 100.44, 100.68, SY3, SYR + 0.95, 174.6, 179.8, SCH_IN)                    # 계단 중앙 칸막이 벽
    scol(100.44, 100.68, SY3, SYR + 0.95, 174.6, 179.8)
    _pipe_rail((100.75, SY3, 174.6), (100.75, ym_, 179.8), h=0.9)
    _pipe_rail((100.35, ym_, 179.8), (100.35, SYR, 174.6), h=0.9)
    # ---- 3F 내부(y = SY3): 남쪽 복도(x 69..104, z 186..190) + 3-1 일반교실(x 69..83.2) + 음악실(音楽室, x 83.2..97.4) 개방!
    c3_holes = [
        (71.0, 72.8, SY3, SY3 + 2.15), (79.5, 81.3, SY3, SY3 + 2.15), (73.5, 78.8, SY3 + 1.1, SY3 + 2.4),
        (85.0, 86.8, SY3, SY3 + 2.15), (94.0, 95.8, SY3, SY3 + 2.15), (87.5, 93.2, SY3 + 1.1, SY3 + 2.4),
    ]
    swall_z("plaster_3", 186.0, 0.16, x0, 97.4, SY3, SYR - 0.20, holes=c3_holes, col=SCH_IN)
    for hx0, hx1, hy0, hy1 in (c3_holes[2], c3_holes[5]):
        sbox("glass_clear", hx0, hx1, hy0, hy1, 185.99, 186.01)
    swall_x("plaster_3", 83.2, 0.16, z0, 186.0, SY3, SYR - 0.20, col=SCH_IN)
    _sch_classroom(69.2, 83.1, 168.2, 185.8, SY3, SYR, seed=31, cols=5, rows=6)                 # 3-1 교실!
    # 3F 음악실(音楽室, x 83.2..97.4, z 168..186): 검은 그랜드 피아노(열린 날개 뚜껑·건반·의자) + 오선지 칠판 + 3단 합창 계단 좌석 + 보면대!
    sbox("wood", 83.35, 97.25, SY3 - 0.01, SY3 + 0.02, 168.2, 185.8, (0.68, 0.54, 0.36))
    sbox("blackboard", 83.36, 83.44, SY3 + 1.0, SY3 + 2.25, 173.5, 180.5)                       # 오선지 칠판
    # 대형 검은 그랜드 피아노(x 84.8..87.8, z 174.4..177.2): 몸체 + 꼬리 곡면 + 열린 뚜껑 + 지지대 + 흰 건반 + 의자!
    sbox("plastic", 85.1, 87.0, SY3 + 0.72, SY3 + 1.08, 174.6, 177.0, (0.07, 0.07, 0.08))       # 피아노 앞몸체
    sbox("plastic", 86.9, 88.2, SY3 + 0.74, SY3 + 1.08, 175.0, 176.6, (0.07, 0.07, 0.08))       # 꼬리(길쭉한 공명부)
    sbox("sign", 84.88, 85.14, SY3 + 0.74, SY3 + 0.81, 174.8, 176.8, (0.98, 0.98, 0.95))        # 흰 건반
    sbox("plastic", 85.00, 85.14, SY3 + 0.81, SY3 + 0.84, 174.9, 176.7, (0.08, 0.08, 0.09))     # 검은 건반 띠
    # 비스듬히 열어 세운 피아노 날개 뚜껑(斜め蓋) + 황동 지지봉 + 악보대
    box("plastic", (86.4, SY3 + 1.52, 175.55), (2.7, 0.05, 1.85), rot(0.0, 0.0, 0.52), (0.06, 0.06, 0.07))
    cyl("metal_light", (86.2, SY3 + 1.06, 176.35), (0.0, 0.92, -0.38), 0.78, 0.018, n=6, col=(0.82, 0.70, 0.32))  # 황동 뚜껑 지지대
    sbox("sign", 85.30, 85.42, SY3 + 1.08, SY3 + 1.38, 175.4, 176.2, (0.97, 0.96, 0.92))        # 흰 악보
    for px_p, pz_p in ((85.2, 174.8), (85.2, 176.8), (87.9, 175.8)):
        cyl("plastic", (px_p, SY3, pz_p), (0, 1, 0), 0.74, 0.065, n=8, col=(0.07, 0.07, 0.08))
    sbox("plastic", 84.05, 84.55, SY3 + 0.44, SY3 + 0.52, 175.3, 176.3, (0.10, 0.10, 0.11))     # 피아노 의자
    scol(84.8, 88.3, SY3, SY3 + 1.4, 174.5, 177.1)
    # 3단 계단식 합창·감상 좌석(동쪽 x 90.0..96.8, 북쪽 z 168.2..173.8 입구 통로 비움!) + 보면대 6대
    for st_i in range(3):
        xa_ = 90.2 + st_i * 2.1; yst_ = SY3 + (st_i + 1) * 0.24
        sbox("wood", xa_, xa_ + 2.0, SY3, yst_, 173.8, 183.5, (0.62, 0.48, 0.32))
        scol(xa_, xa_ + 2.0, SY3, yst_, 173.8, 183.5, "wood")
        for mz_ in (176.2, 180.8):
            cyl("metal_dark", (xa_ + 0.65, yst_, mz_), (0, 1, 0), 1.05, 0.018, n=6)
            sbox("metal_dark", xa_ + 0.60, xa_ + 0.68, yst_ + 0.96, yst_ + 1.24, mz_ - 0.24, mz_ + 0.24, (0.16, 0.16, 0.18))
            sbox("sign", xa_ + 0.67, xa_ + 0.69, yst_ + 0.99, yst_ + 1.22, mz_ - 0.19, mz_ + 0.19, (0.96, 0.95, 0.90))
    dsub((71.8, SY3 + 2.48, 186.12), 0.42, 0.42, rot(0.0), 42, 2)                               # 3-1 표지
    dsub((85.9, SY3 + 2.48, 186.12), 0.42, 0.42, rot(0.0), 43, 0)                               # 音楽室 표지
    for lx_m in (86.5, 92.8):
        sbox("lamp", lx_m - 0.12, lx_m + 0.12, SYR - 0.29, SYR - 0.24, 174.5, 180.5)
        HERO_LIGHTS.append(dict(pos=[lx_m, SYR - 0.55, 177.2], color="#fff6e8", range=13.0, energy=1.15, shadow=False))
    # 계단실 위 옥상 탑옥(屋上塔屋, x 97.2..104.0, z 170.0..182.2, y SYR..SYR+3.05) + 옥상 문(HingeDoor)!
    sbox("terrazzo", 97.4, 100.6, SYR - 0.16, SYR + 0.02, 170.0, 174.6, SCH_F)                  # 탑옥 출구 참(y 38.40)
    scol(97.4, 100.6, SYR - 0.16, SYR + 0.02, 170.0, 174.6, "concrete")
    sbox("plaster_3", 100.6, 103.9, SYR - 0.16, SYR + 0.02, 170.0, 174.6, SCH_W)                # 3F 입구 위 천장/탑옥 바닥
    scol(100.6, 103.9, SYR - 0.16, SYR + 0.02, 170.0, 174.6, "concrete")
    _pipe_rail((100.6, SYR, 174.5), (103.7, SYR, 174.5), h=1.05)                                # 계단 구멍 추락 방지 난간
    scol(100.6, 103.8, SYR, SYR + 1.05, 174.4, 174.65)
    swall_z("plaster_3", 170.0, 0.2, 97.2, 104.0, SYR, SYR + 3.05, col=SCH_W)                   # 탑옥 북벽
    swall_z("plaster_3", 182.2, 0.2, 97.2, 104.0, SYR, SYR + 3.05, col=SCH_W)                   # 탑옥 남벽
    swall_x("plaster_3", 103.9, 0.2, 170.0, 182.2, SYR, SYR + 3.05,
            holes=[(175.4, 180.6, SYR + 0.9, SYR + 2.3)], col=SCH_W)                            # 탑옥 동벽 + 창
    sbox("glass_clear", 103.89, 103.91, SYR + 0.9, SYR + 2.3, 175.4, 180.6)
    swall_x("plaster_3", 97.3, 0.2, 170.0, 182.2, SYR, SYR + 3.05,
            holes=[(171.2, 172.8, SYR, SYR + 2.25)], col=SCH_W)                                 # 탑옥 서벽(옥상 출입구!)
    sbox("concrete", 96.9, 104.2, SYR + 3.05, SYR + 3.28, 169.7, 182.5, SCH_C)                  # 탑옥 지붕 슬래브
    sbox("concrete", 96.2, 97.3, SYR + 2.32, SYR + 2.46, 170.8, 173.2, SCH_C)                   # 옥상 문 위 작은 차양
    _suse("hinge", "school_roof_door", (97.25, SYR + 0.02, 171.25), 0.0, 1.0,
          w=1.50, h=2.18, thick=0.06, mat="metal_dark", col=(0.32, 0.40, 0.36),
          toward=(-1.0, 0.0, 0.0), angle=1.55, snd="metal", state=True)                         # 열리는 철제 옥상 문!
    dsub((97.18, SYR + 1.65, 173.45), 0.44, 0.44, rot(-math.pi / 2), 27, 2)                     # 屋上 표지
    dsub((97.42, SYR + 1.65, 173.45), 0.44, 0.44, rot(math.pi / 2), 27, 2)                      # 탑옥 안쪽 屋上 표지
    for lp in ((102.2, SY3 + 3.4, 172.2), (100.5, SYR + 2.6, 178.0), (96.7, SYR + 2.2, 172.0)):
        HERO_LIGHTS.append(dict(pos=list(lp), color="#eef4ff", range=8.0, energy=0.95, shadow=False))
    # ---- 겉면 차양(庇)
    sbox("concrete", x0 - 0.05, x1 + 0.05, SY2 + 2.92, SY2 + 3.06, z1, z1 + 0.72, SCH_C)        # 2F 남쪽 차양
    sbox("concrete", x0 - 0.05, x1 + 0.05, SY1 + 2.92, SY1 + 3.06, z0 - 0.72, z0, SCH_C)        # 1F 북쪽 차양
    # ---- 걸어 다니는 본관 옥상 바닥(계단실 구멍 x 97.4..104.0, z 170.0..182.2 제외!) + 파라펫 + 2.2m 철망 안전 울타리!
    for rx0, rx1, rz0, rz1 in ((x0 + 0.1, 97.4, z0 + 0.1, z1 - 0.1),
                               (97.4, x1 - 0.1, z0 + 0.1, 170.0),
                               (97.4, x1 - 0.1, 182.2, z1 - 0.1)):
        sbox("concrete", rx0, rx1, SYR - 0.18, SYR + 0.02, rz0, rz1, (0.66, 0.66, 0.64))
        scol(rx0, rx1, SYR - 0.22, SYR + 0.02, rz0, rz1, "concrete")
    for a0, a1, b0, b1 in ((x0, x1, z0, z0 + 0.22), (x0, x1, z1 - 0.22, z1),
                           (x0, x0 + 0.22, z0 + 0.22, z1 - 0.22), (x1 - 0.22, x1, z0 + 0.22, z1 - 0.22)):
        sbox("plaster_3", a0, a1, SYR, SYR + 1.1, b0, b1, SCH_W)
        sbox("concrete", a0 - 0.04, a1 + 0.04, SYR + 1.1, SYR + 1.19, b0 - 0.04, b1 + 0.04, SCH_C)
        scol(a0, a1, SYR, SYR + 2.3, b0, b1)
    # 일본 고등학교 옥상 특유의 높은 철망 울타리(파라펫 위 +1.1m, 총 2.25m)
    for za in (z0 + 0.11, z1 - 0.11):
        sbox("net", x0 + 0.2, x1 - 0.2, SYR + 1.18, SYR + 2.25, za - 0.015, za + 0.015, (0.34, 0.42, 0.36))
        sbox("metal_dark", x0 + 0.1, x1 - 0.1, SYR + 2.23, SYR + 2.29, za - 0.03, za + 0.03, SCH_GRN)
        for px in np.arange(x0 + 0.2, x1 - 0.1, 3.0):
            sbox("metal_dark", px - 0.03, px + 0.03, SYR + 1.16, SYR + 2.28, za - 0.03, za + 0.03, SCH_GRN)
    for xa in (x0 + 0.11, x1 - 0.11):
        sbox("net", xa - 0.015, xa + 0.015, SYR + 1.18, SYR + 2.25, z0 + 0.2, z1 - 0.2, (0.34, 0.42, 0.36))
        sbox("metal_dark", xa - 0.03, xa + 0.03, SYR + 2.23, SYR + 2.29, z0 + 0.1, z1 - 0.1, SCH_GRN)
        for pz in np.arange(z0 + 0.2, z1 - 0.1, 3.0):
            sbox("metal_dark", xa - 0.03, xa + 0.03, SYR + 1.16, SYR + 2.28, pz - 0.03, pz + 0.03, SCH_GRN)
    # 옥상 소품: 마을을 내려다보는 나무 벤치 2개 + 실외기 3대 + 천창·급수탑 충돌
    for bx_ in (81.5, 91.0):
        sbox("wood", bx_ - 1.0, bx_ + 1.0, SYR + 0.42, SYR + 0.48, 173.0, 173.48, (0.60, 0.46, 0.30))
        sbox("wood", bx_ - 1.0, bx_ + 1.0, SYR + 0.48, SYR + 0.84, 173.44, 173.50, (0.60, 0.46, 0.30))
        for dx_ in (-0.82, 0.82): sbox("metal_dark", bx_ + dx_ - 0.04, bx_ + dx_ + 0.04, SYR, SYR + 0.44, 173.05, 173.45)
        scol(bx_ - 1.02, bx_ + 1.02, SYR, SYR + 0.86, 172.98, 173.52)
    for kz in (176.2, 177.8, 179.4):                                                            # 탑옥 서쪽 실외기 3대
        sbox("metal_light", 96.4, 97.15, SYR + 0.05, SYR + 0.92, kz - 0.45, kz + 0.45, (0.78, 0.80, 0.78))
        scol(96.35, 97.2, SYR, SYR + 0.95, kz - 0.48, kz + 0.48)
    # 교명판(県立 朝霧高等学校, 북쪽 파라펫) + 학교 시계(3:40) + 옥상 천창·물탱크
    sbox("plaster_3", 78.0, 95.0, SYR + 0.15, SYR + 1.45, z0 - 0.15, z0 + 0.15, SCH_W)
    decal("hero", (86.5, SYR + 0.82, z0 - 0.17), 8.2, 1.35, rot(math.pi), 20)                   # 県立 朝霧高等学校
    cyl("metal_dark", (99.5, SYR + 0.45, z0 - 0.05), (0, 0, -1), 0.14, 0.95, n=24, col=(0.18, 0.20, 0.22))
    ddisc((99.5, SYR + 0.45, z0 - 0.20), 0.88, rot(math.pi), 27, 0)                             # 학교 시계(정문 쪽)
    for tx in (76.0, 90.0):
        sbox("concrete", tx - 4.5, tx + 4.5, SYR, SYR + 0.55, 177.5, 180.5, SCH_C)              # 중복도 천창
        sbox("polycarb", tx - 4.3, tx + 4.3, SYR + 0.55, SYR + 0.62, 177.7, 180.3, (0.92, 0.96, 0.98))
        scol(tx - 4.55, tx + 4.55, SYR, SYR + 0.65, 177.45, 180.55)
    water_tower((73.0, 185.0), SYR, h=2.8, ball=False, tank_col=(0.82, 0.84, 0.84))             # 옥상 급수탑
    scol(71.5, 74.5, SYR, SYR + 4.2, 183.5, 186.5)
    # 본관 전 층(1F~3F) 복도 돌출 교실명판 + 水飲み場(음수대) + 消火器·벽시계 + 지하 보일러실 표지!
    for fy_m in (SY1, SY2, SY3):
        _sch_drinking_fountain(94.6, 97.2, fy_m, 186.18, out_z=1.0)                             # 본관 남쪽 복도 동끝 水飲み場
        _sch_hallway_safety(70.5, fy_m, 186.18, out_z=1.0)
    _sch_protruding_sign(78.0, SY1, 186.18, 42, 3, out_z=1.0)                                   # 1F 図書室
    _sch_protruding_sign(91.5, SY1, 186.18, 43, 1, out_z=1.0)                                   # 1F 保健室
    _sch_protruding_sign(73.5, SY2, 186.18, 42, 0, out_z=1.0)                                   # 2F 1-1
    _sch_protruding_sign(84.5, SY2, 186.18, 51, 0, out_z=1.0)                                   # 2F 1-2
    _sch_protruding_sign(93.5, SY2, 186.18, 42, 1, out_z=1.0)                                   # 2F 2-1
    _sch_protruding_sign(77.5, SY3, 186.18, 42, 2, out_z=1.0)                                   # 3F 3-1
    _sch_protruding_sign(90.5, SY3, 186.18, 43, 0, out_z=1.0)                                   # 3F 音楽室
    dsub((99.6, SY1 + 2.38, 178.12), 0.56, 0.56, rot(0.0), 56, 0)                               # 1F 지하 계단 위 地下ボイラー室 표지!
    print("[school] main + hallway fountains/signs + open rooftop built")


# ------------------------------------------------------------------ 3. 2단 구름다리 (x 103.8..116.2, z 170..174)
def school_skybridge():
    """설계 확정안: 아래 단 = 2F 완전 실내 복도(30.8 m, 腰壁+유리+천장), 위 단 = 3F 옥상 통로(34.6 m, 지붕 없음, 0.5 m 턱 + 1.3 m 철망 난간)."""
    bx0, bx1, bz0, bz1 = 103.8, 116.2, 170.0, 174.0
    # ---- 아래 단: 2F 실내 구름다리 (y = 30.82 바닥, 34.15 천장)
    sbox("concrete", bx0, bx1, SY2 - 0.42, SY2 + 0.02, bz0, bz1, SCH_C)                         # 2F 바닥판(road_8f8a80 덮음)
    scol(bx0, bx1, SY2 - 0.42, SY2 + 0.02, bz0, bz1, "concrete")
    for zz, sgn in ((bz0, -1), (bz1, 1)):
        sbox("plaster_3", bx0, bx1, SY2, SY2 + 1.08, zz - 0.09, zz + 0.09, SCH_W)               # 腰壁
        scol(bx0, bx1, SY2, SY3, zz - 0.1, zz + 0.1)
        sbox("glass_clear", bx0, bx1, SY2 + 1.08, SY2 + 2.75, zz - 0.015, zz + 0.015)           # 양쪽 긴 유리창
        sbox("plaster_3", bx0, bx1, SY2 + 2.75, SY3 - 0.38, zz - 0.09, zz + 0.09, SCH_W)        # 창 위 벽(완전 실내)
        for mx in np.arange(bx0 + 0.4, bx1, 2.0):
            sbox("metal_dark", mx - 0.035, mx + 0.035, SY2 + 1.05, SY2 + 2.78, zz - 0.05, zz + 0.05, SCH_GRN)
        sbox("metal_light", bx0, bx1, SY2 + 1.06, SY2 + 1.12, zz - 0.07, zz + 0.07, SCH_SASH)
        sbox("metal_light", bx0, bx1, SY2 + 2.72, SY2 + 2.78, zz - 0.07, zz + 0.07, SCH_SASH)
    for lx in (107.0, 113.0):
        sbox("lamp", lx - 0.6, lx + 0.6, SY3 - 0.44, SY3 - 0.38, 171.9, 172.1)
        HERO_LIGHTS.append(dict(pos=[lx, SY3 - 0.65, 172.0], color="#eef4ff", range=6.5, energy=0.85, shadow=False))
    # ---- 위 단: 3F 옥상 통로 (y = 34.62 바닥, 지붕 없음, 0.5 m 콘크리트 턱 + 철망 난간 1.3 m)
    sbox("concrete", bx0, bx1, SY3 - 0.38, SY3 + 0.02, bz0, bz1, SCH_C)                         # 3F 통로 바닥(road_8f8a80 덮음)
    scol(bx0, bx1, SY3 - 0.38, SY3 + 0.02, bz0, bz1, "concrete")
    for zz in (bz0 + 0.1, bz1 - 0.1):
        sbox("plaster_3", bx0, bx1, SY3 + 0.02, SY3 + 0.52, zz - 0.1, zz + 0.1, SCH_W)          # 0.5 m 낮은 콘크리트 턱
        sbox("net", bx0 + 0.1, bx1 - 0.1, SY3 + 0.52, SY3 + 1.30, zz - 0.015, zz + 0.015, (0.35, 0.45, 0.38))  # 철망
        sbox("metal_dark", bx0, bx1, SY3 + 1.28, SY3 + 1.35, zz - 0.04, zz + 0.04, SCH_GRN)     # 가슴 높이 윗 난간(1.3 m)
        for px in np.arange(bx0 + 0.2, bx1 + 0.01, 2.0):
            sbox("metal_dark", px - 0.035, px + 0.035, SY3 + 0.50, SY3 + 1.32, zz - 0.035, zz + 0.035, SCH_GRN)
        scol(bx0, bx1, SY3, SY3 + 1.35, zz - 0.12, zz + 0.12)
    print("[school] 2-tier skybridge built")


# ------------------------------------------------------------------ 4. A동 특별교실동 + 3F 지학실(사진부) + 암실
def _a_flight(x0, x1, z0, z1, y0, y1):
    """A동 折り返し階段 한 줄기(x0 → x1, z0..z1, y0 → y1)."""
    n = 11; dx = (x1 - x0) / n; dy = (y1 - y0) / n
    for k in range(n):
        xa, xb = x0 + k * dx, x0 + (k + 1) * dx
        yt = y0 + (k + 1) * dy
        sbox("concrete", min(xa, xb), max(xa, xb), yt - abs(dy) - 0.12, yt, z0, z1, (0.76, 0.75, 0.72))
        sbox("metal_dark", xa if dx > 0 else xa - 0.04, xa + 0.04 if dx > 0 else xa, yt - 0.02, yt + 0.004, z0, z1, (0.28, 0.3, 0.28))
    sramp_x(min(x0, x1), max(x0, x1), z0, z1,
            (y0 if x0 < x1 else y1) - 0.22, (y1 if x0 < x1 else y0) - 0.22,
            y0 if x0 < x1 else y1, y1 if x0 < x1 else y0, "concrete")


def school_a(b):
    """A동 특별교실동 (x 116..149, z 162..177, 3F).
    서쪽 계단실(116..123, 1F↔2F↔3F) + 3F 남쪽 복도 + 3F 북쪽 지학실(사진부, 130..143) & 암실(지학준비실, 123..130) + 옥상 지학 돔."""
    x0, x1, z0, z1 = 116.0, 149.0, 162.0, 177.0
    XS = 123.0     # 계단실 | 교실 경계
    XD = 130.0     # 암실(地学準備室) | 지학실(地学室)
    XE = 143.0     # 지학실 | 표본실
    ZC = 173.4     # 교실 | 3F 남쪽 복도 경계
    HERO_POLY.append(_grow(b["p"], 0.15))
    # ---- 1F·2F 동쪽 특별교실동(x 123..149) 전면 개방 + 3F 표본실(x 143..149) 개방!
    # 1F·2F 바닥 + 격자 흡음 천장(office_ceiling)
    sbox("terrazzo", XS, x1, S0 - 0.4, SY1, z0, z1, SCH_F)
    scol(XS, x1, S0 - 0.4, SY1, z0, z1, "concrete")
    sbox("office_ceiling", XS + 0.1, x1 - 0.1, SY2 - 0.24, SY2 - 0.16, z0 + 0.1, z1 - 0.1)
    sbox("terrazzo", XS, x1, SY2 - 0.16, SY2, z0, z1, SCH_F)
    scol(XS, x1, SY2 - 0.22, SY2, z0, z1, "concrete")
    sbox("office_ceiling", XS + 0.1, x1 - 0.1, SY3 - 0.24, SY3 - 0.16, z0 + 0.1, z1 - 0.1)
    # 1F·2F 외벽(북 z0, 남 z1, 동 x1 투명 채광창!)
    a12_nh = [(wx_ - 1.35, wx_ + 1.35, fl_y + 0.95, fl_y + 2.70) for fl_y in (SY1, SY2) for wx_ in np.arange(125.0, 148.0, 3.8)]
    swall_z("plaster_3", z0 + 0.1, 0.20, XS, x1, SY1, SY3, holes=a12_nh, col=SCH_W)
    swall_z("plaster_3", z1 - 0.1, 0.20, XS, x1, SY1, SY3, holes=a12_nh, col=SCH_W)
    for hx0, hx1, hy0, hy1 in a12_nh:
        sbox("glass_clear", hx0, hx1, hy0, hy1, z0 + 0.09, z0 + 0.11)
        sbox("glass_clear", hx0, hx1, hy0, hy1, z1 - 0.11, z1 - 0.09)
    swall_x("plaster_3", x1 - 0.1, 0.20, z0, z1, SY1, SY3, col=SCH_W)
    # 1F·2F 복도 칸막이벽(z = ZC = 173.4) & 방 칸막이(x = 136.0)
    for fl_y, fl_t in ((SY1, SY2 - 0.22), (SY2, SY3 - 0.22)):
        swall_z("plaster_3", ZC, 0.16, XS, x1, fl_y, fl_t,
                holes=[(125.2, 127.0, fl_y, fl_y + 2.15), (133.2, 135.0, fl_y, fl_y + 2.15),
                       (138.0, 139.8, fl_y, fl_y + 2.15), (146.0, 147.8, fl_y, fl_y + 2.15)], col=SCH_IN)
        swall_x("plaster_3", 136.0, 0.16, z0, ZC, fl_y, fl_t, col=SCH_IN)
        for lx_a in (129.5, 142.5):
            HERO_LIGHTS.append(dict(pos=[lx_a, fl_t - 0.35, 167.5], color="#f2f7ff", range=12.0, energy=1.0, shadow=False))
            HERO_LIGHTS.append(dict(pos=[lx_a, fl_t - 0.35, 175.1], color="#eef4ff", range=9.0, energy=0.85, shadow=False))
    # 1F 가정과 조리실(家庭科室, x 123..136): 스테인리스 조리대 6대(싱크·가스레인지) + 시범대!
    sbox("tile100", 123.2, 135.8, SY1 - 0.01, SY1 + 0.02, z0 + 0.2, ZC - 0.1, (0.86, 0.88, 0.86))
    for cx_k in (126.0, 130.0, 134.0):
        for cz_k in (165.6, 170.0):
            sbox("metal_light", cx_k - 1.15, cx_k + 1.15, SY1, SY1 + 0.85, cz_k - 0.55, cz_k + 0.55, (0.78, 0.80, 0.82))
            sbox("metal_dark", cx_k - 0.9, cx_k - 0.2, SY1 + 0.84, SY1 + 0.89, cz_k - 0.35, cz_k + 0.35, (0.20, 0.22, 0.24))  # 가스레인지
    # 1F 시청각·컴퓨터실(視聴覚室, x 136..149): PC 책상 4열 + 모니터 + 대형 스크린!
    sbox("wood", 136.2, 148.8, SY1 - 0.01, SY1 + 0.02, z0 + 0.2, ZC - 0.1, (0.66, 0.54, 0.38))
    sbox("sign", 148.65, 148.75, SY1 + 0.95, SY1 + 2.55, 164.5, 171.0, (0.96, 0.96, 0.95))      # 대형 프로젝터 스크린
    for rx_pc in (138.2, 141.0, 143.8, 146.4):
        sbox("metal_light", rx_pc - 0.38, rx_pc + 0.38, SY1 + 0.70, SY1 + 0.76, 163.8, 171.8, (0.76, 0.78, 0.78))
        for pz_pc in (164.8, 166.6, 168.4, 170.2):
            sbox("plastic", rx_pc + 0.08, rx_pc + 0.28, SY1 + 0.76, SY1 + 1.12, pz_pc - 0.24, pz_pc + 0.24, (0.18, 0.20, 0.22))
    # 2F 화학실(化学室, x 123..136) & 생물실(生物室, x 136..149): 검은 내산성 실험대 6대씩 + 후드·시약장·현미경!
    for room_x0, is_chem in ((123.2, True), (136.2, False)):
        sbox("terrazzo", room_x0, room_x0 + 12.6, SY2 - 0.01, SY2 + 0.02, z0 + 0.2, ZC - 0.1, (0.78, 0.80, 0.78))
        sbox("blackboard", room_x0 + 0.12, room_x0 + 0.18, SY2 + 1.0, SY2 + 2.2, 165.0, 170.5)
        for lx_b in (room_x0 + 3.2, room_x0 + 6.8, room_x0 + 10.2):
            for lz_b in (165.5, 169.8):
                sbox("plastic", lx_b - 1.05, lx_b + 1.05, SY2 + 0.76, SY2 + 0.84, lz_b - 0.55, lz_b + 0.55, (0.16, 0.17, 0.18))
                sbox("wood_dark", lx_b - 0.95, lx_b + 0.95, SY2, SY2 + 0.76, lz_b - 0.48, lz_b + 0.48, (0.38, 0.30, 0.22))
                if is_chem:
                    cyl("glass_clear", (lx_b, SY2 + 0.84, lz_b), (0, 1, 0), 0.22, 0.045, n=8)    # 비커·플라스크
                else:
                    sbox("metal_dark", lx_b - 0.08, lx_b + 0.08, SY2 + 0.84, SY2 + 1.14, lz_b - 0.08, lz_b + 0.08, (0.20, 0.22, 0.26))  # 현미경
    # 3F 표본실(標本室, x 143..149, z 162..173.4) 개방! 유리 지질·화석 표본장 3대 + 광물 탁자!
    sbox("floor_wood", XE, x1, SY3 - 0.06, SY3 + 0.01, z0 + 0.15, ZC, (0.70, 0.56, 0.40))
    scol(XE, x1, SY3 - 0.15, SY3 + 0.01, z0, ZC, "wood")
    swall_z("plaster_3", z0 + 0.1, 0.20, XE, x1, SY3, SYR, holes=[(144.2, 147.8, SY3 + 0.95, SY3 + 2.7)], col=SCH_W)
    sbox("glass_clear", 144.2, 147.8, SY3 + 0.95, SY3 + 2.7, z0 + 0.09, z0 + 0.11)
    swall_x("plaster_3", x1 - 0.1, 0.20, z0, ZC, SY3, SYR, col=SCH_W)
    sbox("wood_dark", 147.6, 148.6, SY3, SY3 + 2.05, 163.5, 171.5, (0.36, 0.26, 0.18))          # 동벽 유리 표본장
    sbox("wood", 144.6, 146.4, SY3 + 0.72, SY3 + 0.78, 166.5, 169.5, (0.64, 0.50, 0.34))        # 중앙 화석/암석 작업대
    HERO_LIGHTS.append(dict(pos=[146.0, SYR - 0.55, 167.5], color="#fff4e0", range=9.0, energy=0.95, shadow=False))
    # A동 1~3F 복도 돌출 교실명판(家庭科室·視聴覚室·化学室·生物室·地学室·準備室·標本室) + 水飲み場 + 소화기/시계!
    _sch_protruding_sign(128.5, SY1, ZC + 0.08, 54, 0, out_z=1.0)                               # 1F 家庭科室
    _sch_protruding_sign(141.5, SY1, ZC + 0.08, 54, 3, out_z=1.0)                               # 1F 視聴覚室
    _sch_protruding_sign(128.5, SY2, ZC + 0.08, 54, 1, out_z=1.0)                               # 2F 化学室
    _sch_protruding_sign(141.5, SY2, ZC + 0.08, 54, 2, out_z=1.0)                               # 2F 生物室
    _sch_protruding_sign(129.0, SY3, ZC + 0.08, 22, 0, out_z=1.0)                               # 3F 地学室
    _sch_protruding_sign(139.0, SY3, ZC + 0.08, 22, 1, out_z=1.0)                               # 3F 準備室
    _sch_protruding_sign(146.0, SY3, ZC + 0.08, 22, 2, out_z=1.0)                               # 3F 標本室
    for fy_a in (SY1, SY2, SY3):
        _sch_drinking_fountain(134.8, 137.4, fy_a, ZC + 0.08, out_z=1.0)                        # A동 복도 중앙 水飲み場
        _sch_hallway_safety(123.6, fy_a, ZC + 0.08, out_z=1.0)
    # ---- 서쪽 계단실(x 116..123, z 162..177, 1F~3F 걸어 다님!)
    # 바닥판: 1F 전체, 2F·3F 남쪽 로비(z 168.8..177) + 서쪽 통로(x 116..117.6, z 162..168.8)
    sbox("terrazzo", x0, XS, S0 - 0.4, SY1, z0, z1, SCH_F)
    scol(x0, XS, S0 - 0.4, SY1, z0, z1, "concrete")
    for fy in (SY2, SY3):
        sbox("terrazzo", x0, XS, fy - 0.22, fy, 168.8, z1, SCH_F)
        scol(x0, XS, fy - 0.22, fy, 168.8, z1, "concrete")
        sbox("terrazzo", x0, 117.6, fy - 0.22, fy, z0, 168.8, SCH_F)
        scol(x0, 117.6, fy - 0.22, fy, z0, 168.8, "concrete")
    # 계단실 1F→2F, 2F→3F 折り返し階段 (x 117.6..120.6, 남줄 z 166.0..168.5 오름 → 동참 x 120.6..122.8 → 북줄 z 163.0..165.5 오름)
    for y_lo, y_hi in ((SY1, SY2), (SY2, SY3)):
        ym = (y_lo + y_hi) / 2
        _a_flight(117.6, 120.6, 166.0, 168.5, y_lo, ym)
        sbox("concrete", 120.6, XS - 0.08, ym - 0.2, ym, 162.8, 168.6, (0.78, 0.77, 0.74))      # 중간 참
        scol(120.6, XS - 0.08, ym - 0.2, ym, 162.8, 168.6, "concrete")
        _a_flight(120.6, 117.6, 163.0, 165.5, ym, y_hi)
        _pipe_rail((117.6, y_lo, 165.9), (120.6, ym, 165.9), h=0.9)
        _pipe_rail((120.6, ym, 165.6), (117.6, y_hi, 165.6), h=0.9)
    sbox("plaster_3", 117.6, 120.6, SY1, SYR - 0.2, 165.62, 165.88, SCH_IN)                     # 계단 사이 중앙 벽
    scol(117.6, 120.6, SY1, SYR - 0.2, 165.62, 165.88)
    _pipe_rail((117.6, SY3, 165.8), (117.6, SY3, 168.7), h=1.05)                                # 3F 계단 구멍 난간
    _pipe_rail((117.6, SY3, 168.7), (XS - 0.1, SY3, 168.7), h=1.05)
    scol(117.5, 117.7, SY3, SY3 + 1.05, 165.8, 168.7)
    scol(117.6, XS, SY3, SY3 + 1.05, 168.6, 168.8)
    for k_, fy in enumerate((SY1, SY2, SY3)):
        dsub((116.22, fy + 2.2, 168.2), 0.55, 0.55, rot(math.pi / 2), 26, k_ + 1)               # 1F·2F·3F 표지
        HERO_LIGHTS.append(dict(pos=[119.5, fy + 3.0, 172.0], color="#eef4ff", range=7.5, energy=0.85, shadow=False))
    # 계단실 바깥벽: 서쪽(116.0: 1F 출입구 + 2F 구름다리 + 3F 옥상 구름다리 열림!), 북(세로 계단창), 남(창)
    swall_x("plaster_3", x0 + 0.1, 0.2, z0, z1, SY1, SYR,
            holes=[(170.5, 173.5, SY1, SY1 + 2.5), (170.2, 173.8, SY2, SY2 + 2.75),
                   (170.2, 173.8, SY3, SY3 + 2.75)], col=SCH_W)
    sbox("stone_cut", x0 - 0.7, x0 + 0.1, S0 - 0.2, SY1, 170.3, 173.7, (0.76, 0.75, 0.72))      # 1F 서쪽 출입 디딤
    scol(x0 - 0.7, x0 + 0.1, S0 - 0.2, SY1, 170.3, 173.7, "concrete")
    swall_z("plaster_3", z0 + 0.1, 0.2, x0, XS, SY1, SYR,
            holes=[(118.4, 121.6, SY1 + 1.0, SYR - 0.9)], col=SCH_W)                            # 북쪽 세로 계단창
    sbox("glass_clear", 118.4, 121.6, SY1 + 1.0, SYR - 0.9, z0 + 0.09, z0 + 0.11)
    for yy in (SY2, SY3): sbox("metal_light", 118.4, 121.6, yy - 0.06, yy + 0.06, z0 + 0.05, z0 + 0.15, SCH_SASH)
    swall_z("plaster_3", z1 - 0.1, 0.2, x0, XS, SY1, SYR,
            holes=[(118.0, 121.5, fy + 1.0, fy + 2.7) for fy in (SY1, SY2, SY3)], col=SCH_W)
    for fy in (SY1, SY2, SY3):
        sbox("glass_clear", 118.0, 121.5, fy + 1.0, fy + 2.7, z1 - 0.11, z1 - 0.09)
    # ---- 3F 남쪽 복도(x 123..149, z 173.4..177.0) + 천장/옥상(전체)
    sbox("terrazzo", XS, x1, SY3 - 0.15, SY3, ZC, z1, SCH_F)
    scol(XS, x1, SY3 - 0.15, SY3, ZC, z1, "concrete")
    sbox("plaster_3", x0, x1, SYR - 0.22, SYR, z0, z1, SCH_IN)                                  # 3F 천장
    _parapet(x0, x1, z0, z1, SYR, 1.05)
    # 3F 남쪽 복도 바깥벽(큰 투명 연창) + 동쪽 끝 창
    c_holes = [(124.5 + k * 3.8, 127.6 + k * 3.8, SY3 + 0.95, SY3 + 2.75) for k in range(6)]
    swall_z("plaster_3", z1 - 0.1, 0.2, XS, x1, SY3, SYR, holes=c_holes, col=SCH_W)
    for hx0, hx1, hy0, hy1 in c_holes:
        sbox("glass_clear", hx0, hx1, hy0, hy1, z1 - 0.11, z1 - 0.09)
        sbox("metal_light", hx0, hx1, hy0 - 0.03, hy0 + 0.03, z1 - 0.14, z1 - 0.06, SCH_SASH)
        sbox("metal_light", (hx0 + hx1) / 2 - 0.025, (hx0 + hx1) / 2 + 0.025, hy0, hy1, z1 - 0.13, z1 - 0.07, SCH_SASH)
    sbox("concrete", XS, x1 + 0.05, SY3 + 2.95, SY3 + 3.09, z1, z1 + 0.65, SCH_C)               # 3F 남쪽 차양
    swall_x("plaster_3", x1 - 0.1, 0.2, ZC, z1, SY3, SYR, holes=[(174.2, 176.2, SY3 + 1.0, SY3 + 2.7)], col=SCH_W)
    sbox("glass_clear", x1 - 0.11, x1 - 0.09, SY3 + 1.0, SY3 + 2.7, 174.2, 176.2)
    # 3F 복도 | 교실 칸막이(z = 173.4): 암실 문(126.5), 지학실 앞문(132.0)·뒷문(141.0), 표본실 열린 문(145.5)
    swall_z("plaster_3", ZC, 0.16, XS, x1, SY3, SYR,
            holes=[(125.9, 127.1, SY3, SY3 + 2.1), (131.3, 132.7, SY3, SY3 + 2.15),
                   (140.3, 141.7, SY3, SY3 + 2.15), (144.8, 146.2, SY3, SY3 + 2.15),
                   (134.0, 139.0, SY3 + 2.25, SY3 + 2.85)], col=SCH_IN)
    sbox("glass_clear", 134.0, 139.0, SY3 + 2.25, SY3 + 2.85, ZC - 0.01, ZC + 0.01)             # 복도 쪽 란마 채광창
    # 여닫는 문(Usable): 지학실 앞문은 열어 둠(바로 걸어 들어감), 뒷문 닫힘, 암실 문도 열어 두거나 여닫이
    _suse("slide", "chigaku_front", (132.0, SY3, ZC + 0.06), 1.0, 0.0, w=1.42, h=2.14, koshi=0.6, slide=1.35, state=True)
    _suse("slide", "chigaku_back", (141.0, SY3, ZC + 0.06), 1.0, 0.0, w=1.42, h=2.14, koshi=0.6, slide=-1.35, state=False)
    _suse("slide", "darkroom_door", (126.5, SY3, ZC + 0.06), 1.0, 0.0, w=1.22, h=2.09, koshi=2.0, slide=-1.15, state=True)
    _suse("slide", "specimen_door", (145.5, SY3, ZC + 0.06), 1.0, 0.0, w=1.36, h=2.14, koshi=0.6, slide=1.25, state=True)
    # 복도 교실명 패(돌출, 정사각), 암실 경고, 사진부 모집 게시판, 소화전, 형광등
    for px, sub_ in ((126.5, 1), (132.0, 0), (145.5, 2)):
        sbox("metal_light", px - 0.02, px + 0.02, SY3 + 2.38, SY3 + 2.86, ZC + 0.08, ZC + 0.58, (0.9, 0.9, 0.88))
        for s_ in (-1, 1):
            dsub((px + s_ * 0.024, SY3 + 2.62, ZC + 0.34), 0.44, 0.44, rot(math.pi / 2 if s_ > 0 else -math.pi / 2), 22, sub_)
    dsub((127.55, SY3 + 1.55, ZC + 0.095), 0.42, 0.42, rot(0), 26, 0)                           # 暗室中 경고
    dsub((125.45, SY3 + 1.55, ZC + 0.095), 0.42, 0.42, rot(0), 43, 2)                           # 使用中は開けない(자료조사 반영)
    sbox("safelight", 126.32, 126.68, SY3 + 2.22, SY3 + 2.36, ZC + 0.08, ZC + 0.16)             # 복도 위 붉은 暗室使用中 표시등
    decal("hero", (136.5, SY3 + 1.55, ZC + 0.095), 2.6, 0.7, rot(0), 24)                        # 사진부 모집 게시판
    sbox("mail_red", 123.5, 124.2, SY3 + 0.6, SY3 + 1.5, ZC + 0.08, ZC + 0.22)                  # 소화전
    dsub((123.85, SY3 + 1.25, ZC + 0.23), 0.34, 0.34, rot(0), 27, 3)
    for lx in (127.0, 136.0, 145.0):
        sbox("lamp", lx - 0.6, lx + 0.6, SYR - 0.28, SYR - 0.23, 175.0, 175.2)
        HERO_LIGHTS.append(dict(pos=[lx, SYR - 0.5, 175.1], color="#eef4ff", range=7.0, energy=0.8, shadow=False))
    # ---- 3F 지학실(x 130..143, z 162..173.4) & 암실(x 123..130, z 162..173.4)
    _school_chigaku(XD, XE, z0, ZC)
    _school_darkroom(XS, XD, z0, ZC)
    # 3F 암실 바깥쪽 닫힌 창(외관 통일) + 동벽 1F·2F 장식창
    _ribbon_z(z0, -1, XS, XD, [SY3], bay=3.4)                                                   # 암실 바깥쪽 닫힌 창(외관 통일)
    _ribbon_x(x1, +1, z0, z1, [SY1, SY2], bay=3.6)
    # ---- 옥상 지학 천체 관측 돔 (지학실 바로 위!)
    _school_dome(136.5, SYR, 168.0, rad=2.7)
    print("[school] wing A (ALL 1F~3F + chigaku + darkroom + specimen room) built")


def _school_chigaku(x0, x1, z0, z1):
    """3F 地学室 (= 사진부 부실): 나무 마루, 칠판·교탁·지구본, 검은 실험대 6개+의자, 표본장, 지층 모형, 창가 사진부 책상, 핀보드."""
    y = SY3
    # 나무 마루 바닥 + 북쪽 창벽(4개 큰 투명 창 → 마을·골짜기 조망!) + 동쪽 벽 + 서쪽 암실 칸막이(안쪽 통로문!)
    sbox("floor_wood", x0, x1, y - 0.04, y + 0.01, z0 + 0.15, z1 - 0.08, (0.78, 0.64, 0.46))
    scol(x0, x1, y - 0.15, y + 0.01, z0, z1, "wood")
    nw_holes = [(130.8 + k * 3.0, 133.2 + k * 3.0, y + 0.9, y + 2.75) for k in range(4)]
    swall_z("plaster_3", z0 + 0.1, 0.2, x0, x1, y, SYR, holes=nw_holes, col=SCH_W)
    sbox("concrete", x0, x1, y + 2.95, y + 3.09, z0 - 0.7, z0, SCH_C)                           # 북쪽 3F 차양
    for hx0, hx1, hy0, hy1 in nw_holes:
        sbox("glass_clear", hx0, hx1, hy0, hy1, z0 + 0.09, z0 + 0.11)
        sbox("metal_light", hx0, hx1, hy0 - 0.03, hy0 + 0.03, z0 + 0.05, z0 + 0.15, SCH_SASH)
        sbox("metal_light", (hx0 + hx1) / 2 - 0.025, (hx0 + hx1) / 2 + 0.025, hy0, hy1, z0 + 0.06, z0 + 0.14, SCH_SASH)
        for ex in (hx0 - 0.12, hx1 + 0.12):                                                     # 걷어 둔 크림색 커튼
            sbox("cloth", ex - 0.14, ex + 0.14, y + 0.35, y + 2.85, z0 + 0.22, z0 + 0.30, (0.93, 0.91, 0.84))
    # 서쪽 벽(암실과 사이): 남쪽 z 170.6..172.0 안쪽 연결 출입구!
    swall_x("plaster_3", x0, 0.16, z0, z1, y, SYR, holes=[(170.6, 172.0, y, y + 2.1)], col=SCH_IN)
    # 칠판(서쪽 벽) + 분필 턱 + 교단 + 교탁 + 지구본
    sbox("blackboard", x0 + 0.08, x0 + 0.13, y + 0.95, y + 2.25, 164.2, 169.4)
    decal("hero", (x0 + 0.135, y + 1.60, 166.8), 4.9, 1.22, rot(math.pi / 2), 23)               # 칠판 글씨 + 지층 스케치
    sbox("wood_dark", x0 + 0.08, x0 + 0.22, y + 0.88, y + 0.95, 164.1, 169.5)                   # 분필 턱
    sbox("wood", x0 + 0.08, x0 + 1.15, y, y + 0.16, 164.0, 169.8, (0.68, 0.54, 0.38))           # 교단
    scol(x0 + 0.08, x0 + 1.15, y, y + 0.16, 164.0, 169.8, "wood")
    sbox("wood_dark", x0 + 0.35, x0 + 0.95, y + 0.16, y + 1.0, 166.3, 167.5)                    # 교탁
    scol(x0 + 0.35, x0 + 0.95, y + 0.16, y + 1.0, 166.3, 167.5)
    cyl("metal_dark", (x0 + 0.65, y + 1.0, 166.7), (0, 1, 0), 0.14, 0.08, 0.02, n=10)           # 지구본 받침
    blob("car_paint", (x0 + 0.65, y + 1.32, 166.7), (0.2, 0.2, 0.2), sub=2, rough=0.02, col=(0.24, 0.48, 0.68))  # 지구본
    # 검은 상판 실험대 6개(2줄 × 3열) + 스테인리스 싱크·수도꼭지 + 나무 둥근 의자 4개씩
    rr = random.Random(301)
    for bx in (133.8, 137.0, 140.2):
        for bz in (166.2, 169.8):
            sbox("metal_light", bx - 0.78, bx + 0.78, y, y + 0.78, bz - 0.52, bz + 0.52, (0.58, 0.59, 0.57))
            sbox("plastic", bx - 0.84, bx + 0.84, y + 0.78, y + 0.84, bz - 0.58, bz + 0.58, (0.09, 0.09, 0.10))  # 검은 내산 상판
            sbox("metal_light", bx + 0.42, bx + 0.72, y + 0.83, y + 0.86, bz - 0.18, bz + 0.18, (0.8, 0.82, 0.83))
            cyl("metal_light", (bx + 0.70, y + 0.84, bz), (0, 1, 0), 0.28, 0.014, n=6)
            scol(bx - 0.84, bx + 0.84, y, y + 0.85, bz - 0.58, bz + 0.58)
            for sx, sz in ((-0.42, -0.80), (0.42, -0.80), (-0.42, 0.80), (0.42, 0.80)):
                px, pz = bx + sx + rr.uniform(-0.04, 0.04), bz + sz + rr.uniform(-0.03, 0.03)
                cyl("wood", (px, y + 0.48, pz), (0, 1, 0), 0.045, 0.15, n=10, col=(0.56, 0.42, 0.28))
                cyl("metal_dark", (px, y, pz), (0, 1, 0), 0.48, 0.022, n=6, col=(0.45, 0.45, 0.44))
    # 동쪽 벽 표본장(앞이 트인 유리 진열장 + 광물·암석·화석 표본)
    sbox("wood", x1 - 0.14, x1 - 0.08, y, y + 2.0, 164.0, 171.8, (0.42, 0.34, 0.24))            # 뒤판
    sbox("wood", x1 - 0.55, x1 - 0.08, y, y + 0.18, 164.0, 171.8, (0.52, 0.40, 0.28))           # 바닥턱
    sbox("wood", x1 - 0.55, x1 - 0.08, y + 1.92, y + 2.02, 164.0, 171.8, (0.52, 0.40, 0.28))    # 윗판
    for sz_e in (164.0, 166.6, 169.2, 171.8):                                                   # 세로 칸막이·틀
        sbox("wood", x1 - 0.55, x1 - 0.08, y, y + 2.0, sz_e - 0.04, sz_e + 0.04, (0.52, 0.40, 0.28))
    scol(x1 - 0.55, x1 - 0.08, y, y + 2.0, 164.0, 171.8)
    for r_ in range(4):
        sy = y + 0.24 + r_ * 0.42
        sbox("wood", x1 - 0.52, x1 - 0.14, sy, sy + 0.03, 164.08, 171.72, (0.64, 0.52, 0.36))
        for k_ in range(13):
            sz = 164.45 + k_ * 0.56; sz_ = rr.uniform(0.06, 0.12)
            col_ = rr.choice([(0.78, 0.70, 0.54), (0.48, 0.46, 0.44), (0.86, 0.82, 0.72), (0.62, 0.44, 0.32), (0.36, 0.58, 0.66)])
            blob("stone", (x1 - 0.33, sy + 0.03 + sz_ * 0.65, sz), (sz_ * 1.1, sz_ * 0.85, sz_ * 1.2), sub=1, rough=0.3, seed=r_ * 20 + k_, col=col_)
    sbox("glass_clear", x1 - 0.56, x1 - 0.54, y + 0.18, y + 1.92, 164.06, 171.74)
    # 북서 창가 지층 모형(단층이 엇갈린 퇴적층)
    sbox("wood", 130.6, 132.4, y, y + 0.78, z0 + 0.22, z0 + 0.92, (0.55, 0.42, 0.28))
    scol(130.6, 132.4, y, y + 0.78, z0 + 0.22, z0 + 0.92)
    beds = [(0.62, 0.50, 0.36), (0.80, 0.72, 0.54), (0.44, 0.38, 0.30), (0.72, 0.64, 0.48), (0.36, 0.35, 0.32)]
    for bi, bc in enumerate(beds):
        sbox("stone", 130.8, 131.48, y + 0.78 + bi * 0.08, y + 0.86 + bi * 0.08, z0 + 0.32, z0 + 0.82, bc)
        sbox("stone", 131.52, 132.2, y + 0.73 + bi * 0.08, y + 0.81 + bi * 0.08, z0 + 0.32, z0 + 0.82, bc)   # 단층 낙차
    # 북동 창가 사진부 책상(필름 카메라 + 밀착 인화지 + 캔커피 + 노트 + 의자 + 삼각대) — 창밖 마을이 바로 보임!
    sbox("wood", 139.2, 141.2, y + 0.70, y + 0.74, z0 + 0.25, z0 + 1.05, (0.64, 0.50, 0.34))
    for lx in (139.3, 141.1):
        for lz in (z0 + 0.32, z0 + 0.98): sbox("metal_dark", lx - 0.03, lx + 0.03, y, y + 0.70, lz - 0.03, lz + 0.03, (0.4, 0.4, 0.4))
    scol(139.2, 141.2, y, y + 0.74, z0 + 0.25, z0 + 1.05)
    sbox("plastic", 139.65, 139.82, y + 0.74, y + 0.84, z0 + 0.58, z0 + 0.67, (0.10, 0.10, 0.11))   # SLR 카메라 몸체
    cyl("metal_dark", (139.74, y + 0.79, z0 + 0.58), (0, 0, -1), 0.07, 0.032, n=10, col=(0.12, 0.12, 0.13))  # 렌즈
    sbox("sign", 140.15, 140.48, y + 0.742, y + 0.748, z0 + 0.52, z0 + 0.78, (0.95, 0.95, 0.92))    # 밀착 인화지
    sbox("cloth", 139.32, 139.56, y + 0.742, y + 0.768, z0 + 0.72, z0 + 0.95, (0.20, 0.32, 0.44))   # 부 활동 노트
    cyl("car_paint", (140.78, y + 0.74, z0 + 0.68), (0, 1, 0), 0.12, 0.032, n=10, col=(0.56, 0.34, 0.18))   # 캔커피
    # 부실 의자(책상 앞) + 창가 사진 삼각대
    sbox("wood", 140.0, 140.46, y + 0.43, y + 0.47, z0 + 1.25, z0 + 1.65, (0.58, 0.44, 0.28))
    sbox("wood", 140.0, 140.46, y + 0.47, y + 0.84, z0 + 1.61, z0 + 1.65, (0.58, 0.44, 0.28))
    for lx in (140.03, 140.43):
        for lz in (z0 + 1.28, z0 + 1.62): sbox("metal_dark", lx - 0.02, lx + 0.02, y, y + 0.45, lz - 0.02, lz + 0.02)
    tx_, tz_ = 141.75, z0 + 0.65                                                                    # 카메라 삼각대
    for a_ in (0.0, 2.094, 4.188):
        p0_ = Vector((tx_ + math.cos(a_) * 0.28, y, tz_ + math.sin(a_) * 0.28))
        p1_ = Vector((tx_, y + 1.35, tz_))
        cyl("metal_dark", p0_, p1_ - p0_, (p1_ - p0_).length, 0.012, n=6, col=(0.15, 0.15, 0.16))
    sbox("metal_dark", tx_ - 0.07, tx_ + 0.07, y + 1.35, y + 1.44, tz_ - 0.07, tz_ + 0.07, (0.14, 0.14, 0.15))
    # 남쪽 벽 안쪽 사진부 핀보드(흑백 인화 사진들) + 부실 철제 캐비닛
    decal("hero", (136.5, y + 1.55, z1 - 0.095), 3.2, 0.82, rot(math.pi), 25)                   # 흑백 사진 핀보드
    dsub((136.5, y + 2.18, z1 - 0.095), 0.36, 0.36, rot(math.pi), 21, 3)                        # 写真部
    sbox("metal_light", 138.6, 139.6, y, y + 1.8, z1 - 0.58, z1 - 0.1, (0.68, 0.70, 0.68))      # 기자재 캐비닛
    scol(138.6, 139.6, y, y + 1.8, z1 - 0.58, z1 - 0.1)
    # 지학실 형광등 4개 + 벽 스위치(앞문 안 오른쪽)
    for lx in (133.8, 139.2):
        for lz in (166.2, 169.8):
            sbox("metal_light", lx - 0.7, lx + 0.7, SYR - 0.26, SYR - 0.22, lz - 0.09, lz + 0.09, (0.9, 0.9, 0.9))
            HERO_LIGHTS.append(dict(pos=[lx, SYR - 0.5, lz], color="#fff9ef", range=8.5, energy=0.95, shadow=False,
                                    tag="chigaku_light", tube=[1.3, 0.035, 0.04], tube_dy=0.22, t=[1.0, 0.0, 0.0]))
    _suse("switch", "chigaku_sw", (133.1, y + 1.3, z1 - 0.09), 1.0, 0.0, tag="chigaku_light", state=True)


def _school_darkroom(x0, x1, z0, z1):
    """3F 地学準備室(남쪽 밝은 준비실 z 168.6..173.4) + 본격 사진부 暗室(북쪽 차광 암실 z 162.1..168.6).
    실제 일본 고등학교 사진부 암실 고증:
      - 전실(地学準備室): 밝은 교실 회벽·형광등·지질 표본 선반·지도통·교사용 준비 책상 + 붉은 暗室使用中 파일럿 램프/경고판
      - 차광 칸막이(z=168.6) + 이중 암막 커튼 차광 전실(迷路式遮光入口, 기존 걷기 경로 x=127.0 그대로 통과 가능!)
      - 암실 습식 구역(북벽): 깊은 스테인리스 대형 싱크·나무 발판(すのこ)·4단 트레이(現像·停止·定着·水洗)·대나무 집게·
        쌍구 거위목 수도꼭지(darkroom_tap)·수세 호스·갈색 시약병·메스실린더·깔때기·현상 공정표(decal 44)·차광 환기팬(遮光換気扇)
      - 암실 건식 구역(서벽): 습식과 완전 분리된 나무 작업대·경사 기둥 확대기(引伸機) 2대(이젤·주름상자·콘덴서 헤드·적색 스윙필터)·
        아날로그 암실 타이머·인화지 상자·현상 탱크
      - 조명·건조: 벽부착 금속 갓 세이프라이트(セーフライト) 2기(떠 있는 막대 없음!) + 동벽 인화지 건조줄·35mm 세로 필름 건조 클립."""
    y = SY3
    ZP = 168.60                                                                                 # 준비실 | 본 암실 경계
    DK = (0.20, 0.19, 0.21)                                                                     # 본 암실 무광 차광 내벽

    # ---- 공통 바닥 충돌 + 구역별 바닥 마감(준비실: 밝은 테라초 / 암실: 어두운 내약품 리놀륨)
    scol(x0, x1, y - 0.15, y + 0.01, z0, z1, "concrete")
    sbox("terrazzo", x0, x1, y - 0.04, y + 0.01, ZP, z1 - 0.08, SCH_F)                          # 남쪽 준비실 밝은 바닥
    sbox("terrazzo", x0, x1, y - 0.04, y + 0.01, z0 + 0.15, ZP, (0.26, 0.27, 0.28))             # 북쪽 본 암실 어두운 방수 바닥

    # ---- 외벽·서벽·동벽·천장
    swall_z("plaster_3", z0 + 0.1, 0.2, x0, x1, y, SYR, col=SCH_W)                              # 북쪽 외벽
    swall_x("plaster_3", x0, 0.18, ZP, z1, y, SYR, col=SCH_IN)                                  # 서벽(남쪽: 밝은 준비실)
    swall_x("plaster_3", x0, 0.18, z0, ZP, y, SYR, col=DK)                                      # 서벽(북쪽: 어두운 암실)
    sbox("plaster_3", x1 - 0.11, x1 - 0.08, y, SYR - 0.22, z0 + 0.2, ZP, DK)                    # 동쪽 내벽(암실 구간만 어둡게)
    sbox("plaster_3", x0 + 0.1, x1 - 0.1, SYR - 0.25, SYR - 0.21, z0 + 0.2, ZP, DK)             # 암실 천장(어둡게)
    # 북쪽 창 완전 차광 패널(검은 무광 차광판 + 고정 바 + 遮光換気扇 차광 루버 환기팬)
    sbox("plastic", x0 + 0.18, x1 - 0.18, y + 0.85, y + 2.85, z0 + 0.20, z0 + 0.25, (0.12, 0.12, 0.13))
    for rx_s in (125.0, 127.8):
        sbox("metal_light", rx_s - 0.04, rx_s + 0.04, y + 0.90, y + 2.80, z0 + 0.24, z0 + 0.27, (0.45, 0.46, 0.45))
    # 차광 환기팬(遮光換気扇, 북동쪽 상단)
    sbox("plastic", 128.45, 129.25, y + 2.25, y + 2.85, z0 + 0.24, z0 + 0.44, (0.16, 0.17, 0.18))
    for ly_ in range(5):
        sbox("metal_light", 128.52, 129.18, y + 2.32 + ly_ * 0.10, y + 2.36 + ly_ * 0.10, z0 + 0.43, z0 + 0.46, (0.28, 0.30, 0.30))

    # ---- A. 남쪽 전실: 地学準備室 (x 123.0..130.0, z 168.6..173.4) — 밝은 지학 준비실!
    # 서쪽 교사 준비 책상 + 의자 + 현미경 상자 + 지질도 두루마리 통
    sbox("wood", 123.25, 124.75, y + 0.72, y + 0.76, 169.8, 171.6, (0.64, 0.50, 0.34))
    for lx_ in (123.35, 124.65):
        for lz_ in (169.9, 171.5): sbox("metal_dark", lx_ - 0.03, lx_ + 0.03, y, y + 0.72, lz_ - 0.03, lz_ + 0.03, (0.42, 0.42, 0.42))
    scol(123.25, 124.75, y, y + 0.78, 169.8, 171.6)
    sbox("wood_dark", 123.55, 123.95, y + 0.76, y + 1.12, 170.0, 170.35, (0.42, 0.30, 0.20))    # 현미경 나무 보관함
    sbox("sign", 124.05, 124.55, y + 0.76, y + 0.78, 170.55, 171.25, (0.94, 0.92, 0.86))        # 지질 조사 도면
    cyl("cardboard", (123.45, y + 0.02, 172.3), (0, 1, 0), 0.95, 0.16, n=10, col=(0.68, 0.56, 0.40))   # 지도통
    for k_m in range(4):
        cyl("sign", (123.40 + (k_m % 2) * 0.09, y + 0.20, 172.24 + (k_m // 2) * 0.09), (0, 1, 0), 1.08, 0.035, n=8, col=(0.94, 0.92, 0.85))
    # 서쪽 벽 상단 표본 수납장(암석 상자·표본병)
    sbox("wood", 123.12, 123.62, y, y + 2.0, 171.85, 173.15, (0.58, 0.46, 0.32))
    scol(123.12, 123.62, y, y + 2.0, 171.85, 173.15)
    for r_ in range(4):
        sy_ = y + 0.28 + r_ * 0.44
        sbox("cardboard", 123.18, 123.56, sy_, sy_ + 0.24, 171.95, 172.45, (0.76, 0.68, 0.54))
        sbox("cardboard", 123.18, 123.56, sy_, sy_ + 0.24, 172.55, 173.05, (0.70, 0.64, 0.52))
    # 준비실 밝은 형광등(전실이 밝아야 암실의 대비가 확 살아남!)
    sbox("lamp", 126.0, 127.6, SYR - 0.27, SYR - 0.22, 170.8, 171.0)
    HERO_LIGHTS.append(dict(pos=[126.8, SYR - 0.48, 170.9], color="#fff9ee", range=6.8, energy=1.05, shadow=False, tag="chigaku_light"))

    # ---- B. 암실 차광 칸막이벽(z = 168.60) + 暗室使用中 파일럿 램프 + 이중 암막 커튼(迷路式遮光入口)
    # 출입구 x 126.0..127.8 열림(기존 걷기 경로 x=127.0 그대로 통과 가능!)
    swall_z("plaster_3", ZP, 0.16, x0, x1, y, SYR, holes=[(126.0, 127.8, y, y + 2.15)], col=SCH_IN)
    sbox("plaster_3", x0 + 0.1, 126.0, y, SYR - 0.22, ZP - 0.11, ZP - 0.08, DK)                 # 암실 쪽 면 어둡게
    sbox("plaster_3", 127.8, x1 - 0.1, y, SYR - 0.22, ZP - 0.11, ZP - 0.08, DK)
    # 준비실 쪽 입구 위: 붉은 暗室使用中 박스 표시등 + 경고 표지 2종
    sbox("metal_dark", 126.45, 127.35, y + 2.24, y + 2.48, ZP + 0.08, ZP + 0.20, (0.16, 0.16, 0.18))
    sbox("safelight", 126.50, 127.30, y + 2.28, y + 2.44, ZP + 0.19, ZP + 0.22)
    dsub((125.45, y + 1.55, ZP + 0.095), 0.48, 0.48, rot(0), 43, 2)                             # 使用中は開けない
    dsub((128.35, y + 1.55, ZP + 0.095), 0.44, 0.44, rot(0), 26, 0)                             # 暗室中
    # 차광 이중 암막 커튼(입구 앞·뒤로 엇갈린 두 겹 검은 커튼, 양옆으로 살짝 젖혀 걷기 통과 확보)
    sbox("metal_dark", 125.85, 127.95, y + 2.10, y + 2.16, ZP - 0.18, ZP - 0.14, (0.20, 0.20, 0.22))   # 커튼 레일
    for cx_c in (126.08, 127.72):
        sbox("cloth", cx_c - 0.16, cx_c + 0.16, y + 0.02, y + 2.12, ZP - 0.22, ZP - 0.14, (0.04, 0.04, 0.05))
    sbox("cloth", 125.95, 127.85, y + 1.92, y + 2.14, ZP - 0.22, ZP - 0.14, (0.04, 0.04, 0.05)) # 상단 차광 발란스
    # 안쪽 짧은 차광 칸막이(迷路式 L자 날개: 서쪽 x=125.55, z 167.1..168.55 — 빛 차단 + 건식 작업대 보호)
    sbox("cloth", 125.52, 125.60, y + 0.02, y + 2.18, 167.2, ZP - 0.08, (0.05, 0.05, 0.06))
    scol(125.50, 125.62, y, y + 2.2, 167.2, ZP - 0.08)

    # ---- C. 본 암실(北: x 123.0..130.0, z 162.1..168.6)
    # 1) 북쪽 벽 — 습식 대형 암실 싱크(湿式作業台 · 暗室用大型シンク) + 나무 발판(すのこ) + 4단 트레이(現像·停止·定着·水洗)
    sx0, sx1 = x0 + 0.45, x1 - 0.35
    sbox("plastic", sx0, sx1, y, y + 0.78, z0 + 0.26, z0 + 1.22, (0.24, 0.25, 0.26))             # 하부 수납장(무광 회색)
    scol(sx0, sx1, y, y + 0.94, z0 + 0.26, z0 + 1.24)
    # 깊은 스테인리스 싱크 턱(앞·뒤·양옆 테두리 + 바닥 수조 + 뒷면 물튀김 방지 턱)
    sbox("metal_light", sx0, sx1, y + 0.78, y + 0.82, z0 + 0.28, z0 + 1.22, (0.72, 0.74, 0.76)) # 수조 바닥
    sbox("metal_light", sx0, sx1, y + 0.82, y + 0.95, z0 + 1.16, z0 + 1.22, (0.74, 0.76, 0.78)) # 앞 턱
    sbox("metal_light", sx0, sx1, y + 0.82, y + 1.18, z0 + 0.26, z0 + 0.32, (0.74, 0.76, 0.78)) # 뒤 스플래시백
    for ex_ in (sx0, sx1 - 0.06):
        sbox("metal_light", ex_, ex_ + 0.06, y + 0.82, y + 0.95, z0 + 0.28, z0 + 1.22, (0.74, 0.76, 0.78))
    # 나무 발판(すのこ: 수조 바닥에 깐 7줄 삼나무 격자)
    for k_sl in range(6):
        zz_s = z0 + 0.38 + k_sl * 0.13
        sbox("wood", sx0 + 0.12, sx1 - 0.12, y + 0.825, y + 0.85, zz_s, zz_s + 0.08, (0.64, 0.50, 0.32))
    # 4단 현상 트레이(現像=빨강 · 停止=노랑 · 定着=흰색 · 水洗=파랑) + 액체 + 대나무 집게(竹ピンセット)
    trays = [
        (124.25, (0.76, 0.20, 0.16)),   # 現像 (Developer)
        (125.60, (0.86, 0.74, 0.22)),   # 停止 (Stop bath)
        (126.95, (0.90, 0.90, 0.87)),   # 定着 (Fixer)
        (128.35, (0.24, 0.40, 0.66)),   # 水洗 (Wash)
    ]
    for tx, tc in trays:
        sbox("plastic", tx - 0.34, tx + 0.34, y + 0.85, y + 0.93, z0 + 0.44, z0 + 1.02, tc)
        sbox("water", tx - 0.30, tx + 0.30, y + 0.90, y + 0.915, z0 + 0.48, z0 + 0.98)
        # 대나무 집게(트레이 가장자리에 걸쳐 둠)
        box("wood", (tx + 0.24, y + 0.945, z0 + 0.92), (0.03, 0.02, 0.24), rot(0.35), (0.78, 0.68, 0.42))
    # 쌍구 거위목 수도꼭지 + 수세 고무 호스 + 상호작용 darkroom_tap
    for fx_t in (126.25, 128.85):
        cyl("metal_light", (fx_t, y + 0.95, z0 + 0.36), (0, 1, 0), 0.38, 0.016, n=6)
        cyl("metal_light", (fx_t, y + 1.32, z0 + 0.36), (0, 0, 1), 0.22, 0.015, n=6)
    cyl("metal_dark", (128.85, y + 1.30, z0 + 0.56), (-0.42, -0.88, 0.20), 0.46, 0.012, n=6, col=(0.14, 0.14, 0.15))  # 수세 호스
    _suse("tap", "darkroom_tap", (128.85, y + 1.29, z0 + 0.58), 1.0, 0.0, fall=0.40, state=False)
    # 싱크 위 약품 선반(2단) + 갈색 1L/2L 시약병 + 메스실린더 + 깔때기 + 현상 공정표(decal 44)
    decal("hero", (126.4, y + 1.50, z0 + 0.265), 2.2, 0.56, rot(0), 44)                         # 現像→停止→定着→水洗 공정표
    sbox("wood", 123.55, 125.15, y + 1.42, y + 1.45, z0 + 0.26, z0 + 0.58, (0.48, 0.38, 0.28))
    sbox("wood", 127.65, 129.45, y + 1.42, y + 1.45, z0 + 0.26, z0 + 0.58, (0.48, 0.38, 0.28))
    for bx_j in (123.75, 124.02, 124.30, 124.60, 124.88):                                       # 갈색 시약 폴리통
        cyl("plastic", (bx_j, y + 1.45, z0 + 0.42), (0, 1, 0), 0.26, 0.062, n=8, col=(0.36, 0.16, 0.06))
        cyl("plastic", (bx_j, y + 1.71, z0 + 0.42), (0, 1, 0), 0.04, 0.025, n=6, col=(0.88, 0.86, 0.80))
    for k_c, cx_j in enumerate((127.90, 128.18, 128.48)):                                       # 메스실린더(반투명 유리)
        cyl("glass_clear", (cx_j, y + 1.45, z0 + 0.42), (0, 1, 0), 0.24 + k_c * 0.05, 0.032, n=8)
    cyl("plastic", (128.95, y + 1.45, z0 + 0.42), (0, 1, 0), 0.16, 0.075, 0.015, n=8, col=(0.92, 0.92, 0.88))  # 흰 깔때기

    # 2) 서쪽 벽 — 건식 작업대(乾式作業台) + 경사 기둥 확대기(引伸機) 2대 + 암실 타이머 + 인화지 상자 + 현상 탱크
    sbox("wood", x0 + 0.12, x0 + 1.05, y, y + 0.82, 163.7, 168.3, (0.36, 0.28, 0.22))
    scol(x0 + 0.12, x0 + 1.05, y, y + 0.84, 163.7, 168.3)
    for ez in (164.85, 166.95):                                                                 # 정통 확대기(引伸機) 2대!
        # 합판 베이스보드 + 4날 검은 마스킹 이젤(인화지 포함)
        sbox("wood", x0 + 0.20, x0 + 0.92, y + 0.82, y + 0.86, ez - 0.34, ez + 0.34, (0.68, 0.56, 0.40))
        sbox("metal_dark", x0 + 0.34, x0 + 0.84, y + 0.86, y + 0.885, ez - 0.24, ez + 0.24, (0.14, 0.14, 0.16))
        sbox("sign", x0 + 0.40, x0 + 0.78, y + 0.882, y + 0.892, ez - 0.18, ez + 0.18, (0.94, 0.93, 0.89))
        # 경사 철골 기둥(앞으로 살짝 기울어진 일본식 확대기 기둥)
        cyl("metal_dark", (x0 + 0.25, y + 0.86, ez), (0.20, 0.98, 0.0), 0.98, 0.026, n=8, col=(0.24, 0.25, 0.27))
        # 콘덴서 램프 하우징(둥근 상단 + 각진 본체) + 주름 벨로우즈 + 렌즈 + 적색 스윙 필터
        hx_ = x0 + 0.56
        sbox("metal_dark", hx_ - 0.14, hx_ + 0.14, y + 1.54, y + 1.78, ez - 0.13, ez + 0.13, (0.12, 0.12, 0.14))
        cyl("metal_dark", (hx_, y + 1.78, ez), (0, 1, 0), 0.16, 0.11, 0.08, n=10, col=(0.14, 0.14, 0.16))
        for kb in range(4):                                                                     # 주름 벨로우즈
            by_ = y + 1.38 + kb * 0.038; bw_ = 0.085 + (kb % 2) * 0.015
            sbox("metal_dark", hx_ - bw_, hx_ + bw_, by_, by_ + 0.032, ez - bw_, ez + bw_, (0.08, 0.08, 0.09))
        cyl("metal_light", (hx_, y + 1.29, ez), (0, 1, 0), 0.09, 0.036, 0.042, n=10, col=(0.35, 0.36, 0.38))
        cyl("safelight", (hx_ + 0.09, y + 1.26, ez + 0.05), (0, 1, 0), 0.015, 0.038, n=8)       # 붉은 스윙 안전필터
    # 아날로그 암실 타이머(두 확대기 사이, 은은한 황색 다이얼) + 검은 인화지 상자 + 현상 탱크 3개
    sbox("metal_dark", x0 + 0.42, x0 + 0.66, y + 0.82, y + 1.00, 165.72, 165.98, (0.20, 0.21, 0.22))
    sbox("lamp", x0 + 0.65, x0 + 0.67, y + 0.86, y + 0.97, 165.77, 165.93, (0.96, 0.72, 0.26))
    for kp in range(3):                                                                         # 검은 인화지 박스(積)
        sbox("plastic", x0 + 0.34, x0 + 0.76, y + 0.82 + kp * 0.04, y + 0.858 + kp * 0.04, 167.62, 168.02, (0.12, 0.12, 0.14))
    for kt in range(3):                                                                         # 35mm 스테인리스 현상 탱크
        cyl("metal_light", (x0 + 0.56, y + 0.82, 163.92 + kt * 0.16), (0, 1, 0), 0.17, 0.052, n=10, col=(0.76, 0.78, 0.80))

    # 3) 동쪽 벽 — 인화지 건조줄(나무 집게 + 말린 흑백 사진) + 35mm 세로 필름 건조 클립 + 약품 캐비닛
    sbox("metal_light", x1 - 0.56, x1 - 0.12, y, y + 1.78, 163.8, 165.2, (0.48, 0.50, 0.50))    # 기자재 보관 캐비닛
    scol(x1 - 0.56, x1 - 0.12, y, y + 1.78, 163.8, 165.2)
    cyl("wire", (x1 - 0.34, y + 2.15, 165.3), (0, 0, 1), 3.0, 0.005, n=4)                       # 동벽 건조줄
    for k_ in range(6):
        pz_ = 165.6 + k_ * 0.48
        g_ = 0.32 + (k_ % 3) * 0.20
        sbox("wood", x1 - 0.36, x1 - 0.32, y + 2.12, y + 2.20, pz_ - 0.02, pz_ + 0.02, (0.76, 0.62, 0.40))   # 나무 집게
        sbox("sign", x1 - 0.35, x1 - 0.33, y + 1.80, y + 2.12, pz_ - 0.13, pz_ + 0.13, (g_, g_, g_ * 0.98))  # 흑백 인화 사진
    # 35mm 현상 완료 필름 세로 건조(무게추 클립 포함)
    sbox("plastic", x1 - 0.78, x1 - 0.75, y + 1.05, y + 2.25, 166.2, 166.245, (0.28, 0.24, 0.20))
    sbox("metal_dark", x1 - 0.80, x1 - 0.73, y + 0.96, y + 1.06, 166.19, 166.26, (0.14, 0.14, 0.16))  # 필름 무게추 클립

    # 4) 벽·천장 부착 금속 갓 세이프라이트(セーフライト) 2기 (습식 싱크 위 + 건식 확대기 위) + 스위치
    for sl_x, sl_z, lx_dir in ((126.4, z0 + 0.85, (0.0, -0.7, 0.7)), (x0 + 0.78, 165.9, (0.7, -0.7, 0.0))):
        # 천장 파이프 지지대 + 둥근 금속 갓(검은 쇠) + 붉은 안전등 필터 유리
        cyl("metal_dark", (sl_x, y + 2.38, sl_z), (0, 1, 0), SYR - 0.24 - (y + 2.38), 0.018, n=6, col=(0.16, 0.16, 0.18))
        cyl("metal_dark", (sl_x, y + 2.22, sl_z), (0, 1, 0), 0.22, 0.13, 0.09, n=12, col=(0.14, 0.15, 0.16))
        cyl("safelight", (sl_x, y + 2.20, sl_z), (0, 1, 0), 0.025, 0.12, n=12)
        HERO_LIGHTS.append(dict(pos=[sl_x, y + 2.02, sl_z], color="#ff2e12", range=6.2, energy=1.35, shadow=False, tag="darkroom_safe"))
    # 입구 표시등 붉은 약광(준비실 쪽)
    HERO_LIGHTS.append(dict(pos=[126.9, y + 2.32, ZP + 0.45], color="#ff2a14", range=2.4, energy=0.55, shadow=False, tag="darkroom_safe"))
    _suse("switch", "darkroom_sw", (127.95, y + 1.3, ZP + 0.09), 1.0, 0.0, tag="darkroom_safe", state=True)


def _school_dome(cx, y0, cz, rad=2.7):
    """옥상 지학 천체 관측 돔(흰 반구 + 관측 슬릿 + 콘크리트 드럼)."""
    cyl("plaster_3", (cx, y0, cz), (0, 1, 0), 1.3, rad, n=20, col=SCH_W)
    cyl("concrete", (cx, y0 + 1.25, cz), (0, 1, 0), 0.14, rad + 0.08, n=20, col=SCH_C)
    # 반구(세로 6단 × 가로 20각)
    ns, nr = 20, 6; vs = []; fs = []
    for j in range(nr + 1):
        ph = (math.pi / 2) * j / nr; r_ = math.cos(ph) * rad; yy = y0 + 1.38 + math.sin(ph) * rad
        for i in range(ns):
            a = 2 * math.pi * i / ns
            vs.append((cx + math.cos(a) * r_, yy, cz + math.sin(a) * r_))
    for j in range(nr):
        for i in range(ns):
            a0, a1 = j * ns + i, j * ns + (i + 1) % ns
            b0, b1 = (j + 1) * ns + i, (j + 1) * ns + (i + 1) % ns
            fs.append((a0, a1, b1, b0))
    prim("car_paint", vs, fs, (0.94, 0.94, 0.92), smooth=True)
    # 슬릿 셔터 띠(북쪽을 향한 관측 문)
    for j in range(nr):
        ph = (math.pi / 2) * (j + 0.5) / nr; r_ = math.cos(ph) * (rad + 0.08); yy = y0 + 1.38 + math.sin(ph) * (rad + 0.08)
        sbox("metal_light", cx - 0.38, cx + 0.38, yy - 0.2, yy + 0.2, cz - r_ - 0.06, cz - r_ + 0.06, (0.72, 0.74, 0.76))


# ------------------------------------------------------------------ 5. 나머지 5개 학교 건물 전면 내부 개방(관리동·연결복도·체육관·B동·식당)
def school_admin(b):
    """관리동 (x 69..104, z 209.5..220.5): 2F 교무실(職員室: 교사 책상 24석·캐비닛·복사기·화이트보드) & 교장실(校長室) 전면 개방!
    안뜰 북문(x 84.5..88.5) & 동쪽 연결복도(x = 104, z 210.0..212.8) 양쪽 출입 가능."""
    x0, x1, z0, z1 = 69.0, 104.0, 209.5, 220.5
    HERO_POLY.append(_grow(b["p"], 0.15))
    # 1F 기단(S0..SY2) + 2F 바닥(SY2+0.06) + 3F 바닥(동쪽 계단 구멍 x 101.6..103.8, z 213.0..219.8 제외!) + 3F 천장!
    yf_a = SY2 + 0.06
    sbox("concrete", x0, x1, S0 - 0.4, yf_a - 0.22, z0, z1, SCH_C)
    sbox("terrazzo", x0, x1, yf_a - 0.22, yf_a, z0, z1, SCH_F)
    scol(x0, x1, S0 - 0.4, yf_a, z0, z1, "concrete")
    # 3F 바닥(계단 구멍 x 101.6..103.8, z 213.0..219.8 비움) + 2F/3F 흡음 격자 천장
    for rx0, rx1, rz0, rz1 in ((x0, 101.6, z0, z1), (101.6, x1, z0, 213.0)):
        sbox("office_ceiling", rx0 + 0.1, rx1 - 0.1, SY3 - 0.24, SY3 - 0.16, rz0 + 0.1, rz1 - 0.1)
        sbox("terrazzo", rx0, rx1, SY3 - 0.16, SY3, rz0, rz1, SCH_F)
        scol(rx0, rx1, SY3 - 0.22, SY3, rz0, rz1, "concrete")
    sbox("office_ceiling", x0 + 0.1, x1 - 0.1, SYR - 0.24, SYR - 0.16, z0 + 0.1, z1 - 0.1)
    # 2F→3F 동쪽 실내 계단(x 101.7..103.7, z 219.5 → 213.0, 20단! 남쪽에서 북쪽으로 올라 3F 북쪽 복도 직결!)
    for ks_ in range(20):
        zz_s = 219.5 - ks_ * (6.5 / 20.0); yt_s = yf_a + (ks_ + 1) * ((SY3 - yf_a) / 20.0)
        sbox("concrete", 101.7, 103.7, yt_s - 0.22, yt_s, zz_s - 0.35, zz_s + 0.02, (0.76, 0.75, 0.72))
    sramp_z(101.7, 103.7, 213.0, 219.5, SY3 - 0.22, yf_a - 0.22, SY3, yf_a, "concrete")
    _pipe_rail((101.72, yf_a, 219.5), (101.72, SY3, 213.0), h=0.95)
    _pipe_rail((101.65, SY3, 213.0), (101.65, SY3, 219.8), h=1.0)
    scol(101.58, 101.72, SY3, SY3 + 1.05, 213.0, 219.8)
    # 2F·3F 외벽(북 z0, 남 z1, 서 x0, 동 x1 — 양 층 투명 채광창!)
    n_holes = [(84.5, 88.5, SY2, SY2 + 2.55)]
    for fl_y in (SY2, SY3):
        for wx_ in (72.5, 76.5, 80.5, 92.0, 96.0, 100.5):
            n_holes.append((wx_ - 1.4, wx_ + 1.4, fl_y + 0.95, fl_y + 2.65))
    swall_z("plaster_3", z0 + 0.1, 0.22, x0, x1, SY2, SYR, holes=n_holes, col=SCH_W)
    for hx0, hx1, hy0, hy1 in n_holes[1:]:
        sbox("glass_clear", hx0, hx1, hy0, hy1, z0 + 0.09, z0 + 0.11)
    s_holes = [(wx_ - 1.4, wx_ + 1.4, fl_y + 0.95, fl_y + 2.65) for fl_y in (SY2, SY3) for wx_ in np.arange(72.5, 101.5, 4.2)]
    swall_z("plaster_3", z1 - 0.1, 0.22, x0, x1, SY2, SYR, holes=s_holes, col=SCH_W)
    for hx0, hx1, hy0, hy1 in s_holes:
        sbox("glass_clear", hx0, hx1, hy0, hy1, z1 - 0.11, z1 - 0.09)
    swall_x("plaster_3", x0 + 0.1, 0.22, z0, z1, SY2, SYR, col=SCH_W)
    swall_x("plaster_3", x1 - 0.1, 0.22, z0, z1, SY2, SYR,
            holes=[(210.0, 212.8, SY2, SY2 + 2.55)], col=SCH_W)                                 # 동쪽 연결복도 문!
    # 職員室 현관 차양 & 표지 + 옥상 파라펫
    sbox("concrete", 83.8, 89.2, SY2 + 2.65, SY2 + 2.85, z0 - 1.6, z0 + 0.05, SCH_C)
    dsub((86.5, SY2 + 2.75, z0 - 1.62), 0.56, 0.56, rot(math.pi), 22, 3)                        # 職員室
    _parapet(x0, x1, z0, z1, SYR, 1.0)
    # ---- 3F 내부(y = SY3): 회의실(会議室, x 69..87) + 방송실(放送室, x 87..95) + 진로자료실(進路指導室, x 95..101.6)
    swall_z("plaster_3", 212.8, 0.16, x0, 101.6, SY3, SYR - 0.20,
            holes=[(72.5, 74.3, SY3, SY3 + 2.15), (84.0, 85.8, SY3, SY3 + 2.15),
                   (89.2, 91.0, SY3, SY3 + 2.15), (97.2, 99.0, SY3, SY3 + 2.15)], col=SCH_IN)
    swall_x("plaster_3", 87.0, 0.16, 212.8, z1, SY3, SYR - 0.20, col=SCH_IN)
    swall_x("plaster_3", 95.0, 0.16, 212.8, z1, SY3, SYR - 0.20, col=SCH_IN)
    # 3F 회의실(会議室): 대형 회의 테이블 + 의자 + 전면 스크린
    sbox("wood", 72.5, 83.5, SY3 + 0.72, SY3 + 0.78, 215.2, 217.6, (0.58, 0.44, 0.28))
    sbox("sign", 69.25, 69.32, SY3 + 1.05, SY3 + 2.45, 214.0, 219.0, (0.96, 0.96, 0.95))
    # 3F 방송실(放送室): 방음 유리 부스 + 대형 오디오 믹싱 콘솔(빨간 ON AIR 표시등!) + 마이크 + CD/LP 랙!
    sbox("wood_dark", 88.0, 94.2, SY3, SY3 + 0.85, 216.5, 217.6, (0.26, 0.22, 0.18))
    sbox("plastic", 88.6, 93.4, SY3 + 0.85, SY3 + 1.04, 216.7, 217.4, (0.16, 0.18, 0.20))       # 믹싱 콘솔
    sbox("safelight", 90.6, 91.4, SY3 + 2.25, SY3 + 2.45, 212.70, 212.76)                       # ON AIR 붉은 등!
    sbox("glass_clear", 88.0, 94.2, SY3 + 0.95, SY3 + 2.15, 217.85, 217.90)                     # 방음 부스 유리
    # 3F 진로자료실(進路指導室): 대학·취업 자료 서가 2열 + 상담 테이블
    sbox("wood_dark", 95.5, 100.8, SY3, SY3 + 1.95, 219.4, 220.1, (0.44, 0.32, 0.22))
    sbox("wood", 96.5, 99.8, SY3 + 0.72, SY3 + 0.78, 215.4, 216.8, (0.70, 0.56, 0.38))
    for lx_3 in (76.0, 91.0, 98.5):
        HERO_LIGHTS.append(dict(pos=[lx_3, SYR - 0.55, 216.0], color="#f4f8ff", range=11.0, energy=0.95, shadow=False))
    # 관리동 3F 복도 돌출 표지(会議室·放送室·進路資料室) + 소화기/시계
    _sch_protruding_sign(79.0, SY3, 212.72, 55, 2, out_z=-1.0)                                  # 3F 会議室
    _sch_protruding_sign(91.2, SY3, 212.72, 55, 3, out_z=-1.0)                                  # 3F 放送室
    _sch_protruding_sign(98.2, SY3, 212.72, 56, 2, out_z=-1.0)                                  # 3F 進路資料室
    _sch_hallway_safety(70.8, SY3, 212.72, out_z=-1.0)
    # ---- 2F 내부: 교무실(職員室, x 69..96) + 교장실(校長室, x 96..104)
    swall_x("plaster_3", 96.0, 0.16, z0 + 3.2, z1, SY2, SY3 - 0.20, col=SCH_IN)                 # 교무실/교장실 칸막이(북쪽 통로 z 209.6..212.7 개방!)
    # 교사 책상 24석(4개 섬 × 6석: x 72.5, 78.0, 83.5, 91.5 / 마주보는 2열 × 3석) + 모니터·서류·의자
    for ix_ in (73.0, 78.2, 83.4, 91.8):
        for rz_ in (214.0, 215.6, 217.2):
            sbox("metal_light", ix_ - 1.25, ix_ + 1.25, SY2 + 0.70, SY2 + 0.75, rz_ - 0.55, rz_ + 0.55, (0.76, 0.78, 0.78))
            sbox("metal_dark", ix_ - 1.20, ix_ - 0.85, SY2, SY2 + 0.70, rz_ - 0.50, rz_ + 0.50, (0.64, 0.66, 0.66))
            sbox("metal_dark", ix_ + 0.85, ix_ + 1.20, SY2, SY2 + 0.70, rz_ - 0.50, rz_ + 0.50, (0.64, 0.66, 0.66))
            sbox("sign", ix_ - 0.45, ix_ + 0.45, SY2 + 0.75, SY2 + 0.84, rz_ - 0.22, rz_ + 0.22, (0.94, 0.93, 0.88))  # 서류더미
            sbox("plastic", ix_ - 0.18, ix_ + 0.18, SY2 + 0.75, SY2 + 1.10, rz_ - 0.05, rz_ + 0.05, (0.20, 0.22, 0.24))  # 모니터
        scol(ix_ - 1.3, ix_ + 1.3, SY2, SY2 + 0.85, 213.4, 217.8)
    # 서벽(x0): 대형 화이트보드 시간표 + 철제 서류 캐비닛 줄 + 대형 복사기/인쇄기 2대
    sbox("sign", x0 + 0.24, x0 + 0.30, SY2 + 1.05, SY2 + 2.25, 212.0, 218.0, (0.95, 0.96, 0.96))
    sbox("metal_light", 70.5, 84.0, SY2, SY2 + 1.85, z1 - 0.80, z1 - 0.22, (0.76, 0.78, 0.78))  # 남벽 캐비닛 줄
    scol(70.5, 84.0, SY2, SY2 + 1.9, z1 - 0.85, z1 - 0.2)
    for cx_p in (86.5, 88.4):                                                                   # 복사기/인쇄기 2대
        sbox("plastic", cx_p - 0.45, cx_p + 0.45, SY2, SY2 + 1.05, z1 - 1.15, z1 - 0.35, (0.86, 0.87, 0.85))
    # 교장실(x 96..104, z 213..220): 중역 책상 + 응접 소파 & 테이블
    sbox("wood_dark", 98.2, 101.6, SY2, SY2 + 0.76, 217.6, 218.8, (0.36, 0.24, 0.16))
    sbox("cloth", 97.4, 102.0, SY2, SY2 + 0.82, 214.0, 214.9, (0.24, 0.32, 0.28))               # 응접 소파
    sbox("wood_dark", 98.5, 101.0, SY2 + 0.38, SY2 + 0.44, 215.3, 216.2, (0.42, 0.30, 0.20))
    for lx_ in (75.0, 86.5, 99.5):
        sbox("lamp", lx_ - 0.8, lx_ + 0.8, SY3 - 0.30, SY3 - 0.24, 214.8, 215.0)
        HERO_LIGHTS.append(dict(pos=[lx_, SY3 - 0.55, 214.9], color="#f2f6ff", range=12.0, energy=1.0, shadow=False))
    print("[school] admin (open 2F staffroom + principal office) built")


def school_corridor(b):
    """연결복도 (x 104..109, z 190..213): 본관 2F ↔ 관리동 2F 교무실 ↔ 체육관 2F 아레나를 실내로 관통하는 유리 복도!"""
    x0, x1, z0, z1 = 104.0, 109.0, 190.0, 213.0
    HERO_POLY.append(_grow(b["p"], 0.15))
    sbox("concrete", x0, x1, S0 - 0.4, SY2 - 0.20, z0, z1, SCH_C)                               # 1F 기초
    sbox("terrazzo", x0 - 0.2, x1 + 0.2, SY2 - 0.20, SY2 + 0.06, z0 - 0.2, z1, SCH_F)           # 2F 바닥(+6cm, 지형 Z-fighting 차단!)
    scol(x0 - 0.2, x1 + 0.2, S0 - 0.4, SY2 + 0.06, z0 - 0.2, z1, "concrete")
    sbox("plaster_3", x0, x1, SY3 - 0.18, SY3 + 0.4, z0, z1, SCH_W)                             # 천장/지붕
    # 서벽(x = 104): 본관/안뜰 문(190.2..193.8) + 교무실 직결 문(210.0..212.8) + 중간 투명 유리창!
    swall_x("plaster_3", x0 + 0.1, 0.20, z0, z1, SY2, SY3 - 0.18,
            holes=[(190.2, 193.8, SY2, SY2 + 2.65), (195.2, 208.5, SY2 + 0.85, SY2 + 2.75),
                   (210.0, 212.8, SY2, SY2 + 2.55)], col=SCH_W)
    sbox("glass_clear", x0 + 0.09, x0 + 0.11, SY2 + 0.85, SY2 + 2.75, 195.2, 208.5)
    # 동벽(x = 109): 체육관 아레나 직결 문(192.0..195.8) 개방!
    swall_x("plaster_3", x1 - 0.1, 0.20, z0, z1, SY2, SY3 - 0.18,
            holes=[(192.0, 195.8, SY2, SY2 + 2.65)], col=SCH_W)
    swall_z("plaster_3", z0 + 0.1, 0.20, x0, x1, SY2, SY3 - 0.18, col=SCH_W)
    swall_z("plaster_3", z1 - 0.1, 0.20, x0, x1, SY2, SY3 - 0.18, col=SCH_W)
    _parapet(x0, x1, z0, z1, SY3 + 0.4, 0.75)
    for lz_ in (194.0, 202.0, 210.5):
        sbox("lamp", 106.2, 106.8, SY3 - 0.24, SY3 - 0.19, lz_ - 0.5, lz_ + 0.5)
        HERO_LIGHTS.append(dict(pos=[106.5, SY3 - 0.55, lz_], color="#eef4ff", range=9.0, energy=0.90, shadow=False))
    print("[school] corridor (walkable 2F glass link) built")


def school_gym(b):
    """체육관 (x 109..149, z 186..213): 2F 대형 원목 농구 아레나 전면 개방!
    서쪽 연결복도 문(x=109, z 192..195.8) & 북서 외부 계단 문(z=186, x 111..114.8) 양쪽 입장!
    원목 마루 + 흰 농구 코트 라인 + 양쪽 농구 골대 2기 + 동쪽 무대 단상(붉은 벨벳 막·계단·연단) + 강철 트러스·수은등."""
    x0, x1, z0, z1 = 109.0, 149.0, 186.0, 213.0
    HERO_POLY.append(_grow(b["p"], 0.15))
    ye = 39.6
    # 기단(S0..SY2) + 2F 광택 원목 아레나 마루 바닥(+6cm, 지형 Z-fighting 차단!)
    yf_g = SY2 + 0.06
    sbox("concrete", x0, x1, S0 - 0.4, yf_g - 0.20, z0, z1, (0.72, 0.71, 0.68))
    sbox("wood", x0, x1, yf_g - 0.20, yf_g, z0, z1, (0.76, 0.58, 0.36))                         # 광택 원목 체육관 마루!
    scol(x0, x1, S0 - 0.4, yf_g, z0, z1, "wood")
    # 4면 외벽(북 z0: 북서 입구 111..114.8 + 상부 고창 / 남 z1: 상부 고창 / 서 x0: 연결복도 입구 192..195.8 / 동 x1)
    n_holes = [(111.0, 114.8, SY2, SY2 + 2.65)] + [(gx - 1.8, gx + 1.8, ye - 3.0, ye - 0.9) for gx in np.arange(x0 + 3.8, x1 - 2.5, 4.8)]
    s_holes = [(gx - 1.8, gx + 1.8, ye - 3.0, ye - 0.9) for gx in np.arange(x0 + 3.8, x1 - 2.5, 4.8)]
    swall_z("plaster_3", z0 + 0.18, 0.36, x0, x1, SY2, ye, holes=n_holes, col=(0.91, 0.90, 0.86))
    swall_z("plaster_3", z1 - 0.18, 0.36, x0, x1, SY2, ye, holes=s_holes, col=(0.91, 0.90, 0.86))
    for hx0, hx1, hy0, hy1 in n_holes[1:]: sbox("glass_clear", hx0, hx1, hy0, hy1, z0 + 0.16, z0 + 0.20)
    for hx0, hx1, hy0, hy1 in s_holes: sbox("glass_clear", hx0, hx1, hy0, hy1, z1 - 0.20, z1 - 0.16)
    swall_x("plaster_3", x0 + 0.18, 0.36, z0, z1, SY2, ye, holes=[(192.0, 195.8, SY2, SY2 + 2.65)], col=(0.91, 0.90, 0.86))
    swall_x("plaster_3", x1 - 0.18, 0.36, z0, z1, SY2, ye, col=(0.91, 0.90, 0.86))
    # RC 버트레스 기둥(5 m 간격)
    for gx in np.linspace(x0 + 0.5, x1 - 0.5, 9):
        for gz in (z0 - 0.22, z1 + 0.22):
            sbox("concrete", gx - 0.26, gx + 0.26, SY2, ye, gz - 0.22, gz + 0.22, SCH_C)
    # 북서 입구 발코니(2F 추락방지 난간 포함) + 体育館 판 + 축하 현수막
    sbox("concrete", 110.2, 115.6, S0 - 0.2, SY2, z0 - 2.6, z0, SCH_C)
    scol(110.2, 115.6, S0 - 0.2, SY2, z0 - 2.6, z0, "concrete")
    _pipe_rail((110.3, SY2, z0 - 2.5), (115.5, SY2, z0 - 2.5), h=1.05)
    _pipe_rail((110.3, SY2, z0 - 2.5), (110.3, SY2, z0), h=1.05)
    _pipe_rail((115.5, SY2, z0 - 2.5), (115.5, SY2, z0), h=1.05)
    scol(110.2, 115.6, SY2, SY2 + 1.1, z0 - 2.6, z0 - 2.4)
    dsub((112.9, SY2 + 3.2, z0 - 0.08), 0.68, 0.68, rot(math.pi), 21, 2)                        # 体育館
    sbox("wood_dark", 126.3, 131.7, SY2 + 4.95, SY2 + 5.03, z0 - 0.14, z0 - 0.06)
    sbox("wood_dark", 126.3, 131.7, SY2 + 6.22, SY2 + 6.30, z0 - 0.14, z0 - 0.06)
    decal("hero", (129.0, SY2 + 5.62, z0 - 0.10), 5.2, 1.24, rot(math.pi), 45)
    # ---- 아레나 내부 디테일: 흰색 농구 코트 라인 + 농구 골대 2기 + 동쪽 무대(붉은 벨벳 막) + 천장 강철 트러스!
    yc_l = yf_g + 0.014; cx_c, cz_c = 125.0, 199.5
    # 외곽 코트 라인(24 × 15m) + 하프라인 + 페인트존 + 센터서클
    for lx0, lx1, lz0, lz1 in (
        (113.0, 137.0, 192.0, 192.10), (113.0, 137.0, 206.9, 207.0),
        (113.0, 113.10, 192.0, 207.0), (136.9, 137.0, 192.0, 207.0),
        (124.95, 125.05, 192.0, 207.0),
        (113.0, 118.2, 197.1, 197.20), (113.0, 118.2, 201.8, 201.90), (118.1, 118.2, 197.1, 201.9),
        (131.8, 137.0, 197.1, 197.20), (131.8, 137.0, 201.8, 201.90), (131.8, 131.9, 197.1, 201.9),
    ):
        sbox("sign", lx0, lx1, yf_g, yc_l, lz0, lz1, (0.96, 0.96, 0.94))
    cyl("sign", (cx_c, yf_g + 0.008, cz_c), (0, 1, 0), 0.008, 1.85, n=20, col=(0.96, 0.96, 0.94))
    cyl("wood", (cx_c, yf_g + 0.011, cz_c), (0, 1, 0), 0.008, 1.72, n=20, col=(0.76, 0.58, 0.36))
    # 동·서 농구 골대 2기(백보드·주황 림·지지대)
    for gx_b, s_dir in ((113.6, 1), (136.4, -1)):
        cyl("metal_dark", (gx_b - s_dir * 0.9, yf_g, cz_c), (0, 1, 0), 3.45, 0.11, n=8, col=(0.24, 0.26, 0.28))
        sbox("metal_dark", min(gx_b - s_dir * 0.9, gx_b), max(gx_b - s_dir * 0.9, gx_b), yf_g + 3.25, yf_g + 3.40, cz_c - 0.08, cz_c + 0.08)
        sbox("sign", gx_b - 0.04, gx_b + 0.04, yf_g + 2.90, yf_g + 3.95, cz_c - 0.90, cz_c + 0.90, (0.96, 0.96, 0.94))  # 백보드
        sbox("mail_red", gx_b + s_dir * 0.04, gx_b + s_dir * 0.50, yf_g + 3.02, yf_g + 3.07, cz_c - 0.24, cz_c + 0.24, (0.94, 0.34, 0.12))  # 림
        scol(gx_b - s_dir * 0.9 - 0.2, gx_b - s_dir * 0.9 + 0.2, yf_g, yf_g + 3.5, cz_c - 0.2, cz_c + 0.2)
    # 동쪽 무대 단상(x 141.0..148.6, z 190.5..208.5, 높이 +1.05m) + 붉은 벨벳 막 + 연단 + 양쪽 계단(무대 정면 밀착!)
    sbox("wood_dark", 141.0, 148.6, yf_g, yf_g + 1.05, 190.5, 208.5, (0.48, 0.34, 0.22))
    scol(141.0, 148.6, yf_g, yf_g + 1.05, 190.5, 208.5, "wood")
    for sz_s in (191.5, 207.5):                                                                 # 무대 양끝 정면 계단(무대에 틈 없이 밀착!)
        for ks_ in range(5):
            xa_s = 138.8 + ks_ * 0.44; yt_s = yf_g + (ks_ + 1) * 0.21
            sbox("wood", xa_s, xa_s + 0.46, yf_g, yt_s, sz_s - 0.8, sz_s + 0.8, (0.58, 0.44, 0.28))
        sramp_x(138.8, 141.1, sz_s - 0.8, sz_s + 0.8, yf_g - 0.1, yf_g - 0.1, yf_g, yf_g + 1.05, "wood")
    # 무대 양옆·상단 붉은 벨벳 막(緞帳) + 중앙 연단
    sbox("cloth", 140.95, 141.20, SY2 + 4.8, ye - 0.4, 190.5, 208.5, (0.58, 0.12, 0.14))        # 상단 붉은 막
    sbox("cloth", 140.95, 141.25, SY2 + 1.05, ye - 0.4, 190.5, 193.0, (0.56, 0.11, 0.13))       # 왼쪽 커튼
    sbox("cloth", 140.95, 141.25, SY2 + 1.05, ye - 0.4, 206.0, 208.5, (0.56, 0.11, 0.13))       # 오른쪽 커튼
    sbox("wood_dark", 142.2, 143.0, SY2 + 1.05, SY2 + 2.15, cz_c - 0.55, cz_c + 0.55, (0.38, 0.26, 0.16))  # 연단
    # 남쪽 벽면 체육 매트 3장 + 뜀틀 + 강철 천장 트러스 보 & 수은등 6기!
    for mx_ in (116.0, 121.0, 126.0):
        sbox("cloth", mx_ - 1.3, mx_ + 1.3, SY2, SY2 + 0.14, 210.4, 212.2, (0.26, 0.48, 0.34))  # 체육 매트
    for tx_g in np.linspace(113.0, 145.0, 7):                                                   # 천장 강철 트러스 빔
        sbox("metal_light", tx_g - 0.16, tx_g + 0.16, ye - 0.65, ye - 0.10, z0 + 0.4, z1 - 0.4, (0.76, 0.78, 0.78))
    for lx_g in (118.0, 128.0, 138.0):
        for lz_g in (194.5, 204.5):
            sbox("lamp", lx_g - 0.45, lx_g + 0.45, ye - 0.85, ye - 0.65, lz_g - 0.45, lz_g + 0.45, (0.96, 0.98, 1.0))
        HERO_LIGHTS.append(dict(pos=[lx_g, ye - 1.8, cz_c], color="#f4f8ff", range=19.0, energy=1.35, shadow=False))
    # 완만한 맞배 함석 지붕(용마루 동서 방향) + 박공벽 + 환기구
    roof_gable((x0 + x1) / 2, (z0 + z1) / 2, (z1 - z0) / 2, (x1 - x0) / 2, ye, 0.16, 0.6, 0.4, math.pi / 2, "tin",
               fascia=False, rafters=False, gutter=True, ridge=False, wave_seg=0)
    for gx in (x0, x1):
        tri = [Vector((gx, ye, z0)), Vector((gx, ye, z1)), Vector((gx, ye + (z1 - z0) * 0.08, (z0 + z1) / 2))]
        prim("plaster_3", tri, [(0, 1, 2)] if gx == x1 else [(2, 1, 0)], (0.91, 0.90, 0.86))
    for vx in (119.0, 129.0, 139.0):
        cyl("metal_light", (vx, ye + (z1 - z0) * 0.08 - 0.1, (z0 + z1) / 2), (0, 1, 0), 0.7, 0.35, 0.45, n=10)
    print("[school] gym (open 2F basketball arena + stage) built")


def school_b(b):
    """B동 일반교실동 (x 22..56, z 172..195, 3F): 1F·2F·3F 전면 내부 개방 + 서쪽 실내 계단실(x 22..26.5, 1F↔2F↔3F)!
      - 1F: 북쪽 출입구 + 1-3 교실 + 학생회·동아리실(生徒会室)
      - 2F: 대계단 홀 유리 브릿지 직결 + 2-2 교실 + 미술실(美術室)
      - 3F: 3-2 교실 + 서예·작법실(書道室 · 다다미 화실)"""
    x0, x1, z0, z1 = 22.0, 56.0, 172.0, 195.0
    XS_B = 26.4                                                                                 # 서쪽 계단실 | 교실 경계
    HERO_POLY.append(_grow(b["p"], 0.15))
    # 1F 전체 바닥 + 2F/3F 바닥(서쪽 계단 구멍 x 22.2..26.2, z 176.5..187.5 비움!) + 격자 흡음 천장
    sbox("terrazzo", x0, x1, S0 - 0.4, SY1, z0, z1, SCH_F)
    scol(x0, x1, S0 - 0.4, SY1, z0, z1, "concrete")
    for fy in (SY2, SY3):
        for rx0, rx1, rz0, rz1 in ((XS_B, x1, z0, z1), (x0, XS_B, z0, 176.5), (x0, XS_B, 187.5, z1)):
            sbox("office_ceiling", rx0 + 0.1, rx1 - 0.1, fy - 0.24, fy - 0.16, rz0 + 0.1, rz1 - 0.1)
            sbox("terrazzo", rx0, rx1, fy - 0.16, fy, rz0, rz1, SCH_F)
            scol(rx0, rx1, fy - 0.22, fy, rz0, rz1, "concrete")
    sbox("office_ceiling", x0 + 0.1, x1 - 0.1, SYR - 0.24, SYR - 0.16, z0 + 0.1, z1 - 0.1)
    # 1F 북쪽 출입구 디딤(x 38.0..41.2, z=172.0)
    sbox("stone_cut", 37.8, 41.4, S0 - 0.1, SY1, z0 - 1.0, z0 + 0.05, (0.78, 0.77, 0.74))
    sramp_z(37.8, 41.4, z0 - 1.0, z0 + 0.05, S0 - 0.15, S0 - 0.15, S0, SY1, "concrete")
    # 서쪽 실내 계단(1F→2F, 2F→3F: z 187.5 → 176.5, 폭 3.8m 완만 20단 折り返し/직선 계단!)
    for y_lo, y_hi in ((SY1, SY2), (SY2, SY3)):
        ym_ = 0.5 * (y_lo + y_hi)
        # 동줄(x 24.4..26.2, z 187.5 → 181.5 오름) → 중참(x 22.3..26.2, z 178.5..181.5) → 서줄(x 22.3..24.1, z 181.5 → 187.5 오름)
        for k_ in range(11):
            zb_ = 187.5 - k_ * (6.0 / 11.0); yt_ = y_lo + (k_ + 1) * ((ym_ - y_lo) / 11.0)
            sbox("concrete", 24.4, 26.2, yt_ - 0.22, yt_, zb_ - 0.58, zb_ + 0.02, (0.76, 0.75, 0.72))
        sramp_z(24.4, 26.2, 181.5, 187.5, ym_ - 0.22, y_lo - 0.22, ym_, y_lo, "concrete")
        sbox("concrete", 22.3, 26.2, ym_ - 0.18, ym_, 178.2, 181.5, (0.78, 0.77, 0.74))
        scol(22.3, 26.2, ym_ - 0.22, ym_, 178.2, 181.5, "concrete")
        for k_ in range(11):
            za_ = 181.5 + k_ * (6.0 / 11.0); yt_ = ym_ + (k_ + 1) * ((y_hi - ym_) / 11.0)
            sbox("concrete", 22.3, 24.1, yt_ - 0.22, yt_, za_ - 0.02, za_ + 0.58, (0.76, 0.75, 0.72))
        sramp_z(22.3, 24.1, 181.5, 187.5, ym_ - 0.22, y_hi - 0.22, ym_, y_hi, "concrete")
        _pipe_rail((24.3, y_lo, 187.5), (24.3, ym_, 181.5), h=0.92)
        _pipe_rail((24.2, ym_, 181.5), (24.2, y_hi, 187.5), h=0.92)
    _pipe_rail((22.3, SY3, 187.4), (26.2, SY3, 187.4), h=1.0)
    # 1~3F 외벽(북·남 전 층 투명 채광창 + 1F 북문 38.0..41.2 + 2F 남동 브릿지 문 51.8..55.2!)
    n_h = [(38.0, 41.2, SY1, SY1 + 2.55)]
    s_h = [(51.8, 55.2, SY2, SY2 + 2.75)]
    for fl_y in (SY1, SY2, SY3):
        for wx_ in np.arange(24.5, 54.0, 4.2):
            if not (fl_y == SY1 and 36.5 < wx_ < 42.5):
                n_h.append((wx_ - 1.4, wx_ + 1.4, fl_y + 0.95, fl_y + 2.65))
            if not (fl_y == SY2 and wx_ > 50.5):
                s_h.append((wx_ - 1.4, wx_ + 1.4, fl_y + 0.95, fl_y + 2.65))
    swall_z("plaster_3", z0 + 0.1, 0.22, x0, x1, SY1, SYR, holes=n_h, col=SCH_W)
    swall_z("plaster_3", z1 - 0.1, 0.22, x0, x1, SY1, SYR, holes=s_h, col=SCH_W)
    for hx0, hx1, hy0, hy1 in n_h[1:]: sbox("glass_clear", hx0, hx1, hy0, hy1, z0 + 0.09, z0 + 0.11)
    for hx0, hx1, hy0, hy1 in s_h[1:]: sbox("glass_clear", hx0, hx1, hy0, hy1, z1 - 0.11, z1 - 0.09)
    swall_x("plaster_3", x0 + 0.1, 0.22, z0, z1, SY1, SYR, holes=[(181.5, 185.5, SY1 + 1.0, SYR - 1.0)], col=SCH_W)
    sbox("glass_clear", x0 + 0.09, x0 + 0.11, SY1 + 1.0, SYR - 1.0, 181.5, 185.5)
    swall_x("plaster_3", x1 - 0.1, 0.22, z0, z1, SY1, SYR, col=SCH_W)
    # 1F·2F·3F 남쪽 복도 칸막이(z = 191.0) & 교실 칸막이(x = 26.4 계단실, x = 41.0 동서 방 구분!)
    for fl_y, fl_t in ((SY1, SY2 - 0.20), (SY2, SY3 - 0.20), (SY3, SYR - 0.20)):
        bh_ = [(27.8, 29.6, fl_y, fl_y + 2.15), (38.0, 39.8, fl_y, fl_y + 2.15), (30.4, 37.2, fl_y + 1.1, fl_y + 2.4),
               (42.5, 44.3, fl_y, fl_y + 2.15), (51.8, 53.6, fl_y, fl_y + 2.15), (45.2, 50.8, fl_y + 1.1, fl_y + 2.4)]
        swall_z("plaster_3", 191.0, 0.16, XS_B, x1, fl_y, fl_t, holes=bh_, col=SCH_IN)
        for hx0, hx1, hy0, hy1 in (bh_[2], bh_[5]): sbox("glass_clear", hx0, hx1, hy0, hy1, 190.99, 191.01)
        swall_x("plaster_3", XS_B, 0.16, z0, 191.0, fl_y, fl_t, col=SCH_IN)
        swall_x("plaster_3", 41.0, 0.16, z0, 191.0, fl_y, fl_t, col=SCH_IN)
    # ---- 1F 내부: 1-3 교실(26.5..40.9) + 학생회·동아리실(生徒会室, 41.1..55.6)
    _sch_classroom(26.6, 40.8, 172.2, 190.8, SY1, SY2, seed=13, cols=4, rows=6)
    sbox("wood", 41.2, 55.6, SY1 - 0.01, SY1 + 0.02, 172.2, 190.8, (0.68, 0.56, 0.40))
    for tx_s in (44.5, 51.0):                                                                   # 학생회 회의 테이블 & 화이트보드
        sbox("wood", tx_s - 1.5, tx_s + 1.5, SY1 + 0.72, SY1 + 0.78, 178.0, 183.5, (0.72, 0.58, 0.40))
    sbox("sign", 41.22, 41.28, SY1 + 1.0, SY1 + 2.2, 176.5, 184.5, (0.96, 0.96, 0.96))
    HERO_LIGHTS.append(dict(pos=[48.5, SY2 - 0.55, 181.5], color="#f6f9ff", range=13.0, energy=1.0, shadow=False))
    # ---- 2F 내부: 2-2 일반교실 + 미술실(美術室: 이젤·캔버스·석고상·대형 싱크!)
    _sch_classroom(26.6, 40.8, 172.2, 190.8, SY2, SY3, seed=22, cols=4, rows=6)
    sbox("wood", 41.2, 55.6, SY2 - 0.01, SY2 + 0.02, 172.2, 190.8, (0.68, 0.56, 0.40))
    for tx_a in (43.5, 47.8, 52.0):                                                             # 미술 작업대 & 이젤
        for tz_a in (177.5, 184.0):
            sbox("wood", tx_a - 1.1, tx_a + 1.1, SY2 + 0.76, SY2 + 0.82, tz_a - 0.65, tz_a + 0.65, (0.72, 0.60, 0.44))
            sbox("metal_dark", tx_a - 1.0, tx_a - 0.92, SY2, SY2 + 0.76, tz_a - 0.58, tz_a + 0.58)
            sbox("metal_dark", tx_a + 0.92, tx_a + 1.0, SY2, SY2 + 0.76, tz_a - 0.58, tz_a + 0.58)
            sbox("wood_dark", tx_a - 0.04, tx_a + 0.04, SY2 + 0.82, SY2 + 1.65, tz_a - 0.04, tz_a + 0.04)
            sbox("sign", tx_a - 0.32, tx_a + 0.32, SY2 + 0.92, SY2 + 1.56, tz_a - 0.06, tz_a - 0.02, (0.96, 0.95, 0.90))
    sbox("wood_dark", 47.3, 48.3, SY2, SY2 + 0.95, 173.4, 174.4, (0.42, 0.32, 0.22))
    cyl("plaster", (47.8, SY2 + 0.95, 173.9), (0, 1, 0), 0.58, 0.24, 0.16, n=10, col=(0.96, 0.96, 0.95))
    blob("plaster", (47.8, SY2 + 1.66, 173.9), (0.14, 0.17, 0.14), sub=1, col=(0.96, 0.96, 0.95))
    sbox("tile100", 54.6, 55.6, SY2, SY2 + 0.82, 175.0, 181.0, (0.86, 0.88, 0.88))              # 붓 세척 대형 싱크
    dsub((38.9, SY2 + 2.50, 191.12), 0.42, 0.42, rot(0.0), 51, 1)                               # 2-2 표지
    dsub((52.7, SY2 + 2.50, 191.12), 0.42, 0.42, rot(0.0), 51, 2)                               # 美術室 표지
    HERO_LIGHTS.append(dict(pos=[48.5, SY3 - 0.55, 181.5], color="#f8fbff", range=13.0, energy=1.05, shadow=False))
    # ---- 3F 내부: 3-2 일반교실 + 서예·작법실(書道室 · 다다미 화실 + 서예 족자 + 긴 서예 탁자!)
    _sch_classroom(26.6, 40.8, 172.2, 190.8, SY3, SYR, seed=32, cols=4, rows=6)
    sbox("tatami", 41.2, 55.6, SY3 - 0.01, SY3 + 0.03, 172.2, 190.8)                            # 일본식 작법실 다다미 바닥!
    for tx_c in (44.0, 48.0, 52.0):                                                             # 낮은 서예·다도 탁자 6조
        for tz_c in (177.0, 184.5):
            sbox("wood_dark", tx_c - 1.1, tx_c + 1.1, SY3 + 0.34, SY3 + 0.39, tz_c - 0.55, tz_c + 0.55, (0.36, 0.24, 0.16))
            sbox("sign", tx_c - 0.7, tx_c + 0.7, SY3 + 0.39, SY3 + 0.41, tz_c - 0.32, tz_c + 0.32, (0.96, 0.95, 0.90))  # 화선지
    for kz_s in (176.0, 179.0, 182.0, 185.0):                                                   # 서벽 족자(掛け軸) 4폭
        sbox("sign", 41.22, 41.26, SY3 + 1.1, SY3 + 2.35, kz_s - 0.35, kz_s + 0.35, (0.94, 0.92, 0.84))
    HERO_LIGHTS.append(dict(pos=[48.5, SYR - 0.55, 181.5], color="#fff4df", range=13.0, energy=1.05, shadow=False))
    # B동 1~3F 복도 돌출 교실명판(生徒会室·2-2·美術室·書道室) + 水飲み場 + 소화기/시계!
    _sch_protruding_sign(48.0, SY1, 191.08, 55, 0, out_z=1.0)                                   # 1F 生徒会室
    _sch_protruding_sign(34.0, SY2, 191.08, 51, 1, out_z=1.0)                                   # 2F 2-2
    _sch_protruding_sign(48.0, SY2, 191.08, 51, 2, out_z=1.0)                                   # 2F 美術室
    _sch_protruding_sign(48.0, SY3, 191.08, 55, 1, out_z=1.0)                                   # 3F 書道室
    for fy_b in (SY1, SY2, SY3):
        _sch_drinking_fountain(40.1, 41.8, fy_b, 191.08, out_z=1.0)                             # B동 복도 중앙 水飲み場(양쪽 출입문 39.8/42.5 여유 확보!)
        _sch_hallway_safety(27.0, fy_b, 191.08, out_z=1.0)
    for yy in (SY2, SY3): sbox("metal_light", x0 - 0.07, x0 + 0.07, yy - 0.06, yy + 0.06, 181.5, 185.5, SCH_SASH)
    _parapet(x0, x1, z0, z1, SYR, 1.05)
    print("[school] wing B (ALL 1F~3F + west stair + 1-3/2-2/3-2 + council + art + calligraphy/tatami) built")


def school_canteen(b):
    """식당·매점동 (x 23..55, z 205..233, 2F 뒤뜰 높이 30.8m): 학생 식당 전면 개방!
    동벽(x=55, z 207.8..212.2) 대계단 홀 직결 → 배식 카운터·주방 창·식권 자판기·음료 자판기·긴 식당 테이블 12조!"""
    x0, x1, z0, z1 = 23.0, 55.0, 205.0, 233.0
    HERO_POLY.append(_grow(b["p"], 0.15))
    yt = SY2 + 4.0
    # 바닥(SY2+0.06: 지형 Z-fighting 완전 차단!) + 천장/지붕(yt)
    sbox("terrazzo", x0, x1, SY2 - 0.6, SY2 + 0.06, z0, z1, (0.86, 0.84, 0.78))
    scol(x0, x1, SY2 - 0.6, SY2 + 0.06, z0, z1, "concrete")
    sbox("plaster_3", x0, x1, yt - 0.25, yt, z0, z1, (0.89, 0.88, 0.84))
    # 4면 외벽(동벽 x=55 입구 z 207.8..212.2 크게 열림! 북벽 투명 채광창들!)
    n_hc = [(wx_ - 1.5, wx_ + 1.5, SY2 + 0.95, SY2 + 2.75) for wx_ in np.arange(25.5, 53.0, 4.4)]
    swall_z("plaster_3", z0 + 0.12, 0.24, x0, x1, SY2, yt, holes=n_hc, col=(0.89, 0.88, 0.84))
    for hx0, hx1, hy0, hy1 in n_hc: sbox("glass_clear", hx0, hx1, hy0, hy1, z0 + 0.11, z0 + 0.13)
    swall_z("plaster_3", z1 - 0.12, 0.24, x0, x1, SY2, yt, col=(0.89, 0.88, 0.84))
    swall_x("plaster_3", x0 + 0.12, 0.24, z0, z1, SY2, yt, col=(0.89, 0.88, 0.84))
    swall_x("plaster_3", x1 - 0.12, 0.24, z0, z1, SY2, yt, holes=[(207.8, 212.2, SY2, SY2 + 2.75)], col=(0.89, 0.88, 0.84))
    dsub((55.14, SY2 + 2.95, 210.0), 0.56, 0.56, rot(math.pi / 2), 51, 3)                       # 食堂 표지!
    _parapet(x0, x1, z0, z1, yt, 0.65)
    # ---- 학생 식당 내부: 서쪽 주방 & 스테인리스 배식 카운터 + 밝은 주방 조명 & 메뉴판 + 식권 자판기 2대 + 긴 식당 테이블 12조!
    swall_x("tile100", 29.0, 0.18, z0, z1, SY2, yt - 0.25,
            holes=[(210.0, 219.0, SY2 + 0.95, SY2 + 2.20), (221.0, 228.0, SY2 + 0.95, SY2 + 2.20)], col=(0.90, 0.92, 0.92))
    sbox("metal_light", 28.9, 29.85, SY2, SY2 + 0.94, 209.5, 228.5, (0.78, 0.80, 0.82))         # 스테인리스 배식 카운터
    scol(28.8, 29.9, SY2, SY2 + 0.96, 209.5, 228.5)
    sbox("tile100", 23.3, 28.8, SY2, yt - 0.3, z0 + 0.3, z1 - 0.3, (0.86, 0.84, 0.80))          # 밝은 주방 타일 뒷벽
    sbox("wood_dark", 29.10, 29.18, SY2 + 2.40, SY2 + 3.15, 211.0, 227.0, (0.36, 0.24, 0.16))   # 배식대 위 메뉴판 틀
    for mz_k in np.arange(212.2, 226.0, 1.35):
        sbox("wood", 29.18, 29.21, SY2 + 2.48, SY2 + 3.06, mz_k - 0.36, mz_k + 0.36, (0.90, 0.82, 0.64))  # 메뉴 목패
    for kz_l in (214.5, 224.5):
        HERO_LIGHTS.append(dict(pos=[27.2, SY2 + 2.5, kz_l], color="#fff2d6", range=7.0, energy=1.0, shadow=False))
    # 입구 옆 식권 판매기 2대 + 음료 자판기 2대(북벽 z = 205.8)
    for vx_c, vc_ in ((49.5, (0.92, 0.90, 0.82)), (51.0, (0.92, 0.90, 0.82)), (46.0, (0.86, 0.22, 0.18)), (47.5, (0.18, 0.42, 0.72))):
        sbox("car_paint", vx_c - 0.52, vx_c + 0.52, SY2, SY2 + 1.85, z0 + 0.30, z0 + 1.05, vc_)
        sbox("lamp", vx_c - 0.42, vx_c + 0.42, SY2 + 1.05, SY2 + 1.65, z0 + 1.04, z0 + 1.08, (0.98, 0.96, 0.90))
        scol(vx_c - 0.54, vx_c + 0.54, SY2, SY2 + 1.88, z0 + 0.28, z0 + 1.08)
    # 긴 학생 식당 테이블 12조(3열 × 4줄, 약 100석!) + 양옆 벤치 의자
    for tx_c in (34.0, 40.5, 47.0):
        for tz_c in (212.5, 217.0, 221.5, 226.0):
            sbox("wood", tx_c - 2.1, tx_c + 2.1, SY2 + 0.72, SY2 + 0.78, tz_c - 0.55, tz_c + 0.55, (0.78, 0.66, 0.48))
            sbox("metal_dark", tx_c - 1.9, tx_c - 1.8, SY2, SY2 + 0.72, tz_c - 0.48, tz_c + 0.48)
            sbox("metal_dark", tx_c + 1.8, tx_c + 1.9, SY2, SY2 + 0.72, tz_c - 0.48, tz_c + 0.48)
            for sb_ in (-0.95, 0.95):
                sbox("wood_dark", tx_c - 2.0, tx_c + 2.0, SY2 + 0.42, SY2 + 0.47, tz_c + sb_ - 0.18, tz_c + sb_ + 0.18, (0.56, 0.42, 0.28))
    for lx_c in (35.0, 44.0):
        for lz_c in (213.0, 223.0):
            sbox("lamp", lx_c - 0.8, lx_c + 0.8, yt - 0.34, yt - 0.28, lz_c - 0.15, lz_c + 0.15)
            HERO_LIGHTS.append(dict(pos=[lx_c, yt - 0.65, lz_c], color="#fff5e4", range=14.0, energy=1.05, shadow=False))
    print("[school] canteen (open 2F dining hall, ~100 seats) built")


# ------------------------------------------------------------------ 6. 교정 전체(담장·정문·동문·운동장·숲·원형계단·테라스 계단·2F 안뜰)
def _sleaf_patch(x, z, y, rad, kind, seed):
    rr = random.Random(seed); n = 12
    vs = [(x, y + 0.05, z)]
    for i in range(n):
        a = 2 * math.pi * i / n; r_ = rad * rr.uniform(0.65, 1.1)
        vs.append((x + math.cos(a) * r_, y + 0.05, z + math.sin(a) * r_))
    prim(kind, vs, [(0, 1 + (i + 1) % n, 1 + i) for i in range(n)], tint(0.06))


def school_grounds():
    """정문·동문·울타리, 운동장②(흙·트랙·골대·방구망·조회대·국기게양대·철봉), 숲·원형계단, 테라스 계단 4곳, 2F 안뜰."""
    # ---- A. 북쪽 담장(z = 125.5) + 서·동쪽 운동장 울타리(x = 22.2, 157.8)
    def fence_run_x(xa, xb, z=125.5, h=2.0):
        sbox("concrete", xa, xb, SG - 0.25, SG + 0.65, z - 0.16, z + 0.16, (0.72, 0.71, 0.68))  # 콘크리트 블록 기초
        sbox("net", xa, xb, SG + 0.65, SG + h, z - 0.015, z + 0.015, (0.32, 0.42, 0.36))        # 철망
        sbox("metal_dark", xa, xb, SG + h - 0.04, SG + h + 0.02, z - 0.03, z + 0.03, SCH_GRN)
        for px in np.arange(xa, xb + 0.01, 2.5):
            sbox("metal_dark", px - 0.03, px + 0.03, SG + 0.62, SG + h, z - 0.03, z + 0.03, SCH_GRN)
        scol(xa, xb, SG - 0.2, SG + h, z - 0.18, z + 0.18)

    for xa, xb in ((22.2, 87.8), (94.2, 146.8), (153.2, 157.8)):
        fence_run_x(xa, xb)
    for fx in (22.2, 157.8):                                                                    # 서·동쪽 운동장 경계 울타리
        sbox("net", fx - 0.015, fx + 0.015, SG, SG + 2.0, 125.5, 152.5, (0.32, 0.42, 0.36))
        for pz in np.arange(125.5, 152.6, 3.0):
            sbox("metal_dark", fx - 0.03, fx + 0.03, SG, SG + 2.0, pz - 0.03, pz + 0.03, SCH_GRN)
        scol(fx - 0.1, fx + 0.1, SG - 0.2, SG + 2.0, 125.5, 152.5)

    # ---- B. 정문(x = 91, z = 125.5, 폭 6 m 열림) & 동문(x = 150, z = 125.5)
    for gx, main_g in ((91.0, True), (150.0, False)):
        pw = 0.78 if main_g else 0.56; ph = 2.25 if main_g else 1.85
        for sx in (-3.2, 3.2):
            px = gx + sx
            sbox("stone_cut", px - pw / 2, px + pw / 2, SG - 0.2, SG + ph, 125.5 - pw / 2, 125.5 + pw / 2, (0.76, 0.74, 0.70))
            sbox("concrete", px - pw / 2 - 0.06, px + pw / 2 + 0.06, SG + ph, SG + ph + 0.12, 125.5 - pw / 2 - 0.06, 125.5 + pw / 2 + 0.06, SCH_C)
            scol(px - pw / 2, px + pw / 2, SG - 0.2, SG + ph + 0.12, 125.5 - pw / 2, 125.5 + pw / 2)
        if main_g:
            # 동쪽 기둥 앞면: 세로 동판 '朝霧高校'
            sbox("wood_dark", 94.2 - 0.20, 94.2 + 0.20, SG + 0.72, SG + 1.92, 125.08, 125.12, (0.36, 0.30, 0.22))
            dsub((94.2, SG + 1.32, 125.07), 0.36, 1.15, rot(math.pi), 21, 0)
            # 열어 둔 슬라이딩 철문(동쪽 담장 안쪽에 접어 둠)
            sbox("metal_dark", 94.6, 98.4, SG + 0.12, SG + 1.45, 125.92, 126.02, SCH_GRN)
            for rx in np.arange(94.8, 98.3, 0.35):
                sbox("metal_dark", rx - 0.02, rx + 0.02, SG + 0.12, SG + 1.45, 125.9, 126.04, SCH_GRN)
            # 정문 좌우 교목(잎 카드 넉넉하게) + 학교 안내 게시판
            for tx in (86.2, 95.8):
                tree((tx, SG, 127.0), 5.8, (2.2, 1.8, 2.2), leaf="leaf", nblob=8, trunk_r=0.14, seed=tx,
                     colfn=leafcol((0.55, 0.76, 0.42), 0.3), sub=2, cards=220, card_size=0.13)
            # 정문 옆 학교 안내 게시판(지붕 달린 유리 게시판)
            sbox("wood_dark", 84.5, 86.5, SG + 1.0, SG + 2.0, 126.1, 126.25)
            decal("hero", (85.5, SG + 1.5, 126.08), 1.85, 0.52, rot(math.pi), 24)
            for sx in (84.6, 86.4): sbox("wood_dark", sx - 0.05, sx + 0.05, SG, SG + 2.1, 126.12, 126.22)

    # ---- C. 운동장② (x 23..85.5, z 126.5..151.5, y = 26.30): 흙 운동장 + 트랙 선 + 골대 + 방구망 + 조회대 + 국기 게양대 + 철봉
    ground_quad([(23.0, 126.8), (85.5, 126.8), (85.5, 151.6), (23.0, 151.6)], "dirt", col=(0.94, 0.85, 0.70), dy=0.04, step=4.0)
    # 100m 직선 트랙 흰 선 5줄 + 축구장 외곽선
    for k_ in range(5):
        zz = 131.0 + k_ * 1.15
        gline((27.0, zz), (81.0, zz), w=0.09, col=(0.96, 0.96, 0.93), dy=0.055)
    for a_, b_ in (((28.0, 138.0), (80.0, 138.0)), ((28.0, 148.5), (80.0, 148.5)),
                   ((28.0, 138.0), (28.0, 148.5)), ((80.0, 138.0), (80.0, 148.5)), ((54.0, 138.0), (54.0, 148.5))):
        gline(a_, b_, w=0.09, col=(0.96, 0.96, 0.93), dy=0.055)
    # 축구 골대 둘(x = 28.0, 80.0, z = 143.25)
    for gx, sgn in ((28.0, -1), (80.0, 1)):
        for sz in (-2.2, 2.2):
            cyl("car_paint", (gx, SG, 143.25 + sz), (0, 1, 0), 2.3, 0.055, n=8, col=(0.96, 0.96, 0.95))
            cyl("car_paint", (gx, SG + 2.25, 143.25 + sz), (sgn, -0.45, 0), 1.6, 0.035, n=6, col=(0.92, 0.92, 0.90))
        cyl("car_paint", (gx, SG + 2.3, 141.05), (0, 0, 1), 4.4, 0.055, n=8, col=(0.96, 0.96, 0.95))
        sbox("net", gx + sgn * 1.15, gx + sgn * 1.19, SG, SG + 1.8, 141.1, 145.4, (0.9, 0.9, 0.88))
        scol(gx - 0.1, gx + 0.1, SG, SG + 2.3, 141.0, 145.5)
    # 북쪽 도로 변 높은 방구망(防球ネット, 높이 5.5 m, x 24..64, z = 126.2)
    sbox("net", 24.0, 64.0, SG + 2.0, SG + 5.6, 126.18, 126.22, (0.28, 0.38, 0.32))
    for px in np.arange(24.0, 64.1, 5.0):
        cyl("metal_dark", (px, SG, 126.2), (0, 1, 0), 5.7, 0.055, n=6, col=SCH_GRN)
    # 朝礼台(조회대) + 국기 게양대 3개(운동장 남동쪽)
    sbox("concrete", 75.5, 78.5, SG, SG + 0.55, 149.2, 151.0, SCH_C)
    sbox("wood", 75.7, 78.3, SG + 0.55, SG + 0.60, 149.3, 150.9, (0.62, 0.48, 0.32))
    scol(75.5, 78.5, SG, SG + 0.60, 149.2, 151.0)
    for k_, fx in enumerate((81.5, 83.0, 84.5)):
        h_ = 10.5 if k_ == 1 else 9.0
        cyl("metal_light", (fx, SG, 150.4), (0, 1, 0), h_, 0.06, 0.032, n=8, col=(0.86, 0.86, 0.88))
        sbox("concrete", fx - 0.25, fx + 0.25, SG, SG + 0.25, 150.15, 150.65, SCH_C)
    # 철봉(鉄棒, 서쪽 가장자리)
    for k_, (hx, hh) in enumerate(((32.0, 1.4), (33.8, 1.7), (35.6, 2.0))):
        cyl("metal_dark", (hx, SG, 150.5), (0, 1, 0), hh, 0.035, n=6, col=SCH_GRN)
        if k_ < 2: cyl("metal_light", (hx, SG + hh, 150.5), (1, 0, 0), 1.8, 0.022, n=6)
    cyl("metal_dark", (37.4, SG, 150.5), (0, 1, 0), 2.0, 0.035, n=6, col=SCH_GRN)
    cyl("metal_light", (35.6, SG + 2.0, 150.5), (1, 0, 0), 1.8, 0.022, n=6)

    # ---- D. 숲·원형계단 (x 111..135, z 130..152) — 자전거 보관소(x 95.5..108.5) 동쪽!
    rr = random.Random(709)
    # 원형 계단(円形階段, 중심 (117, 148), 반지름 4.2 m → 3단 돌 벤치)
    cx_, cz_ = 117.0, 148.0
    for r_i, (rad, hh) in enumerate(((4.2, 0.24), (3.1, 0.48), (2.0, 0.72))):
        cyl("stone_cut", (cx_, SG, cz_), (0, 1, 0), hh, rad, n=20, col=(0.80 - r_i * 0.03, 0.78 - r_i * 0.03, 0.73 - r_i * 0.03))
    scol(cx_ - 3.6, cx_ + 3.6, SG, SG + 0.72, cz_ - 3.6, cz_ + 3.6)
    forest_spots = [(116.5, 132.5, 7.5), (120.5, 131.5, 8.8), (125.5, 132.0, 8.2), (131.0, 133.0, 7.2),
                    (116.8, 138.5, 9.0), (122.0, 137.5, 7.8), (127.5, 138.0, 9.4), (132.5, 139.0, 6.8),
                    (116.5, 143.5, 7.0), (123.5, 144.0, 8.5), (129.5, 145.5, 7.6), (133.5, 148.5, 6.5)]
    for i_, (tx, tz, th) in enumerate(forest_spots):
        lf = "leaf_autumn" if i_ in (2, 7) else "leaf"
        cf = leafcol((0.92, 0.72, 0.28), 0.25) if lf == "leaf_autumn" else leafcol((0.50, 0.72, 0.38), 0.32)
        _sleaf_patch(tx, tz, SG, 2.2, "leaves_brown" if lf == "leaf_autumn" else "leaves_ground", 900 + i_)
        tree((tx, SG, tz), th, (2.4 + rr.uniform(-0.3, 0.5), 2.2, 2.4 + rr.uniform(-0.3, 0.5)),
             leaf=lf, nblob=8, trunk_r=0.16, seed=900 + i_, colfn=cf, sub=2, cards=200 if i_ in (4, 8, 9) else 0, card_size=0.14)
        scol(tx - 0.25, tx + 0.25, SG, SG + 2.4, tz - 0.25, tz + 0.25)

    # ---- E. 기단 테라스(z 152.5..168, y = 27.00) 턱벽 + 4곳 넓은 계단 + 수돗가(手洗い場)
    stairs_x = [(58.0, 66.0), (88.0, 94.0), (121.0, 132.0), (147.0, 153.0)]
    ground_quad([(22.5, 153.2), (150.0, 153.2), (150.0, 162.0), (22.5, 162.0)], "pave_conc", col=(0.88, 0.87, 0.84), dy=0.035, step=4.0)
    # 턱벽(z = 152.7): 계단 4곳을 빼고 난간 + 콘크리트 턱
    cur = 22.5
    for sa, sb in stairs_x:
        if sa > cur + 0.2:
            sbox("concrete", cur, sa, SG - 0.1, S0 + 0.04, 152.5, 153.0, SCH_C)
            scol(cur, sa, SG - 0.1, S0 + 0.04, 152.5, 153.0)
            _pipe_rail((cur + 0.2, S0, 152.75), (sa - 0.2, S0, 152.75), h=0.85, posts=2.4)
        # 계단 4단 + 부드러운 경사 충돌(26.30 → 27.00)
        for k_ in range(4):
            yt = SG + (S0 - SG) * (k_ + 1) / 4
            za = 151.8 + k_ * 0.35
            sbox("stone_cut", sa, sb, SG - 0.1, yt, za, za + 0.38, (0.80, 0.79, 0.76))
        sramp_z(sa, sb, 151.8, 153.25, SG - 0.15, SG - 0.15, SG, S0 + 0.02, "concrete")
        cur = sb
    if cur < 157.5:
        sbox("concrete", cur, 157.5, SG - 0.1, S0 + 0.04, 152.5, 153.0, SCH_C)
        scol(cur, 157.5, SG - 0.1, S0 + 0.04, 152.5, 153.0)
    # 학교 야외 수돗가(手洗い場, 테라스 x 78..83, z = 166.4)
    sbox("tile100", 78.0, 83.0, S0, S0 + 0.78, 166.1, 166.9, (0.86, 0.88, 0.88))
    sbox("concrete", 78.2, 82.8, S0 + 0.78, S0 + 0.84, 166.2, 166.8, (0.65, 0.66, 0.66))
    for k_ in range(5):
        fx = 78.7 + k_ * 0.9
        cyl("metal_light", (fx, S0 + 0.84, 166.75), (0, 1, 0), 0.26, 0.015, n=6)
        cyl("metal_light", (fx, S0 + 1.08, 166.75), (0, 0, -1), 0.16, 0.014, n=6)
    scol(78.0, 83.0, S0, S0 + 0.85, 166.1, 166.9)

    # ---- F. 2F 안뜰 (中庭, x 69..104, z 190..209.5, y = 30.80): 잔디 + 포장 둘레 + 큰 은행나무 + 원형 벤치 + 디딤돌 + 화단
    sbox("pave_conc", 68.8, 104.2, SY2 - 0.22, SY2 + 0.01, 189.8, 209.6, (0.84, 0.83, 0.79))
    scol(68.8, 104.2, SY2 - 0.22, SY2 + 0.01, 189.8, 209.6, "concrete")
    sbox("grass", 72.5, 100.5, SY2 + 0.01, SY2 + 0.04, 193.5, 206.0, (0.58, 0.72, 0.42))
    # 안뜰 은행나무(노란 가을 잎) + 둘레 나무 벤치
    gx_, gz_ = 80.5, 200.5
    cyl("wood", (gx_, SY2 + 0.02, gz_), (0, 1, 0), 0.44, 1.75, n=16, col=(0.55, 0.42, 0.28))
    cyl("dirt", (gx_, SY2 + 0.04, gz_), (0, 1, 0), 0.43, 1.25, n=16)
    scol(gx_ - 1.5, gx_ + 1.5, SY2, SY2 + 0.46, gz_ - 1.5, gz_ + 1.5)
    _sleaf_patch(gx_, gz_, SY2 + 0.01, 3.8, "leaves_brown", 777)
    tree((gx_, SY2 + 0.4, gz_), 9.2, (3.6, 3.2, 3.6), leaf="leaf_autumn", nblob=10, trunk_r=0.22, seed=777,
         colfn=leafcol((1.05, 0.84, 0.24), 0.22), sub=2, cards=420, card_size=0.15)
    # 안뜰 가로지르는 디딤돌 + 남북 화단
    for k_ in range(8):
        sbox("stone_cut", 85.8, 87.2, SY2 + 0.01, SY2 + 0.08, 194.2 + k_ * 1.55, 195.0 + k_ * 1.55, (0.82, 0.80, 0.76))
    for fx0, fx1, fz0, fz1 in ((72.5, 83.0, 192.6, 193.5), (90.0, 100.5, 192.6, 193.5), (72.5, 83.0, 206.0, 206.9), (90.0, 100.5, 206.0, 206.9)):
        sbox("brick", fx0, fx1, SY2, SY2 + 0.34, fz0, fz1, (0.68, 0.42, 0.32))
        sbox("dirt", fx0 + 0.1, fx1 - 0.1, SY2 + 0.32, SY2 + 0.36, fz0 + 0.1, fz1 - 0.1)
        scol(fx0, fx1, SY2, SY2 + 0.36, fz0, fz1)

    # 학교 전체를 _block 에 등록해 외부 잡소품(전봇대·쓰레기장)이 교정 안으로 안 들어오게
    _block([(21.0, 125.0), (159.0, 125.0), (159.0, 236.0), (21.0, 236.0)])
    print("[school] grounds + gates + forest + courtyard built")


# ------------------------------------------------------------------ 7. 학교 지하 공간(地下ボイラー室 · 地下配管通路 · 旧校史資料倉庫 + 외부 반입구 출구)
def school_basement():
    """본관 1F 동쪽 로비 지하 계단(99.6, 177.8 → 171.4)으로 내려가는 본격 학교 지하 공간(y = 23.60..26.55):
      - 지하 보일러실(地下ボイラー室, x 92..108.5, z 166.5..178.0): 대형 증기 보일러 2기·배관·밸브·배전반
      - 지하 배관 통로(地下配管通路, x 74..92, z 168.5..171.5): 본관 밑 좁은 체크판·배관 점검 복도
      - 옛 학교 기록 창고(旧校史資料倉庫, x 66..74, z 166.5..176.5): 낡은 졸업앨범 서가·쌓인 구식 책걸상·백열전구
      - 외부 반입구 계단(x 106.1..108.5, z 167.2→161.2, y 23.60→27.00): 구름다리 밑 골목 옆 지상 철문(school_b1_exit)으로 탈출!"""
    Y_B1 = 23.60
    Y_BC = 26.55

    # 1) 지형 컷(본관 1F 계단 구멍 + 지하 본체 충돌 절개 + 외부 반입구 계단 구멍)
    HERO_TERRAIN_CUTS.append(dict(x0=98.3, x1=100.9, z0=171.1, z1=177.9, drop=20.0, hole=True))
    HERO_TERRAIN_CUTS.append(dict(x0=65.5, x1=108.4, z0=165.8, z1=178.5, drop=20.0, hole=False))
    HERO_TERRAIN_CUTS.append(dict(x0=106.0, x1=108.4, z0=161.0, z1=167.4, drop=20.0, hole=True))

    # 2) 본관 1F 로비 → 지하 보일러실 계단(x 98.45..100.75, z 177.8 → 171.4, y 27.28 → 23.60, 20단!)
    ns_b = 20; zb0, zb1 = 177.8, 171.4; dzb = (zb1 - zb0) / ns_b; dyb = (Y_B1 - SY1) / ns_b
    for k_ in range(ns_b):
        zz_ = zb0 + k_ * dzb; yt_ = SY1 + (k_ + 1) * dyb
        sbox("concrete", 98.45, 100.75, yt_ - 0.24, yt_, zz_ + dzb - 0.02, zz_ + 0.02, (0.66, 0.66, 0.64))
    sramp_z(98.45, 100.75, zb1, zb0, Y_B1 - 0.28, SY1 - 0.28, Y_B1, SY1, "concrete")
    _pipe_rail((98.55, SY1, zb0), (98.55, Y_B1, zb1), h=0.95, col=(0.80, 0.62, 0.16))
    _pipe_rail((100.65, SY1, zb0), (100.65, Y_B1, zb1), h=0.95, col=(0.80, 0.62, 0.16))

    # 3) 지하 보일러실(地下ボイラー室, x 92.0..108.6, z 166.5..178.0, y=23.60..26.55)
    sbox("culvert_conc", 92.0, 108.6, Y_B1 - 0.35, Y_B1, 166.5, 178.0)
    scol(92.0, 108.6, Y_B1 - 0.40, Y_B1, 166.5, 178.0, "concrete")
    # 천장 슬래브(계단 구멍 98.4..100.8, 171.2..177.8 제외! 동쪽 외부 테라스 104.0..108.6 상단은 S0=27.0 지면 충돌 겸용!)
    for cx0, cx1, cz0, cz1 in (
        (92.0, 98.4, 166.5, 178.0), (100.8, 104.0, 166.5, 178.0),
        (98.4, 100.8, 166.5, 171.2), (104.0, 108.6, 167.2, 178.0),
    ):
        sbox("culvert_conc", cx0, cx1, Y_BC, Y_BC + 0.44, cz0, cz1)
        scol(cx0, cx1, Y_BC, S0, cz0, cz1, "concrete")
    scol(108.5, 111.6, Y_BC, S0, 160.5, 179.5, "concrete")                                      # 구름다리 밑 골목(x=110) 지상 바닥 완전 보강!
    # 보일러실 4면 벽(서벽 x=92: 배관 통로 문 z 168.5..171.5 열림! 북벽 z=166.5: 동쪽 출구 계단 x 106.1..108.5 열림!)
    swall_z("culvert_conc", 166.5, 0.24, 92.0, 108.6, Y_B1, Y_BC, holes=[(106.1, 108.5, Y_B1, Y_BC)])
    sbox("culvert_conc", 92.0, 108.6, Y_B1, Y_BC, 177.9, 178.15)
    scol(92.0, 108.6, Y_B1, Y_BC, 177.9, 178.15)
    sbox("culvert_conc", 108.5, 108.75, Y_B1, Y_BC, 166.5, 178.15)
    scol(108.5, 108.75, Y_B1, Y_BC, 166.5, 178.15)
    swall_x("culvert_conc", 92.0, 0.24, 166.5, 178.0, Y_B1, Y_BC, holes=[(168.5, 171.5, Y_B1, Y_B1 + 2.45)])
    # 대형 원통형 증기 보일러 2기(서쪽 93.2..97.2 & 동쪽 102.0..106.8, 남쪽 z 173.0..177.2) + 압력계·연도덕트·붉은 밸브 + 중유탱크 + 정비 작업대!
    for bx_bo in (95.2, 104.4):
        sbox("concrete", bx_bo - 1.8, bx_bo + 1.8, Y_B1, Y_B1 + 0.45, 173.4, 176.8, (0.56, 0.57, 0.55))
        sbox("car_paint", bx_bo - 1.85, bx_bo + 1.85, Y_B1 + 0.01, Y_B1 + 0.04, 173.15, 173.32, (0.90, 0.74, 0.14))  # 노란 안전선
        cyl("rust_iron", (bx_bo, Y_B1 + 1.38, 173.6), (0, 0, 1), 3.0, 0.92, n=14)                # 보일러 원통 몸체
        cyl("metal_dark", (bx_bo, Y_B1 + 1.38, 173.45), (0, 0, 1), 0.18, 0.72, n=12, col=(0.20, 0.22, 0.24))  # 전면 버너 해치
        cyl("porcelain", (bx_bo - 0.52, Y_B1 + 1.92, 173.52), (0, 0, -1), 0.05, 0.14, n=12, col=(0.94, 0.94, 0.90))  # 압력계 다이얼!
        cyl("mail_red", (bx_bo + 1.15, Y_B1 + 1.45, 173.5), (0, 0, -1), 0.06, 0.24, n=10, col=(0.82, 0.20, 0.16))   # 증기 밸브
        cyl("rust_iron", (bx_bo, Y_B1 + 2.25, 174.5), (0, 1, 0), 0.42, 0.18, n=10)               # 상부 연도(煙道) 덕트
        cyl("girder_steel", (bx_bo, Y_B1 + 2.48, 174.5), (0, 0, -1), 5.2, 0.20, n=10)            # 수평 배기 연도 덕트
        scol(bx_bo - 1.85, bx_bo + 1.85, Y_B1, Y_B1 + 2.4, 173.3, 176.9)
    # 북서 코너 중유 보조 탱크(重油タンク, x 92.6..95.4, z 166.7..168.0) + 火気厳禁(56[3]) 표지!
    sbox("concrete", 92.7, 95.3, Y_B1, Y_B1 + 0.32, 166.8, 167.9, (0.56, 0.56, 0.54))
    cyl("girder_steel", (92.8, Y_B1 + 0.92, 167.35), (1, 0, 0), 2.4, 0.52, n=12, col=(0.30, 0.38, 0.44))
    scol(92.65, 95.35, Y_B1, Y_B1 + 1.5, 166.75, 167.95)
    dsub((94.0, Y_B1 + 2.05, 166.66), 0.62, 0.62, rot(0.0), 56, 3)                               # 火気厳禁!
    # 북벽 정비 작업대(x 96.0..98.6, z 166.7..167.6) + 빨간 공구함 + 붉은 소화기 2기!
    sbox("wood_dark", 96.0, 98.6, Y_B1 + 0.78, Y_B1 + 0.85, 166.75, 167.55, (0.42, 0.30, 0.20))
    for tx_w in (96.15, 98.45):
        sbox("metal_dark", tx_w - 0.05, tx_w + 0.05, Y_B1, Y_B1 + 0.78, 166.80, 167.50)
    sbox("car_paint", 96.45, 97.10, Y_B1 + 0.85, Y_B1 + 1.12, 166.95, 167.32, (0.84, 0.16, 0.14)) # 빨간 철제 공구함
    sbox("plaster", 97.45, 97.95, Y_B1 + 0.85, Y_B1 + 0.88, 166.98, 167.36, (0.94, 0.92, 0.84))   # 점검 일지 클립보드
    scol(95.95, 98.65, Y_B1, Y_B1 + 1.15, 166.70, 167.60)
    for ex_f, ez_f in ((99.2, 167.0), (105.6, 167.0)):
        cyl("car_paint", (ex_f, Y_B1 + 0.02, ez_f), (0, 1, 0), 0.52, 0.08, n=8, col=(0.86, 0.16, 0.14))  # 消火器
    # 천장 대형 난방 배관 2줄(보일러실 → 서쪽 배관 통로로 관통!) + 배전반(적·녹 표시등·계기) + 地下ボイラー室 표지 + 호박색 산업등 2기!
    cyl("rust_iron", (74.0, Y_BC - 0.32, 169.1), (1, 0, 0), 33.5, 0.12, n=8)
    cyl("metal_light", (74.0, Y_BC - 0.32, 170.9), (1, 0, 0), 33.5, 0.09, n=8, col=(0.68, 0.72, 0.74))
    sbox("paint_metal", 107.7, 108.45, Y_B1, Y_B1 + 1.95, 168.5, 171.8, (0.56, 0.60, 0.58))       # 고압 배전반
    blob("lamp", (107.68, Y_B1 + 1.62, 169.4), (0.04, 0.04, 0.04), sub=1, col=(0.24, 0.96, 0.42))
    blob("lamp", (107.68, Y_B1 + 1.62, 169.7), (0.04, 0.04, 0.04), sub=1, col=(0.98, 0.24, 0.18))
    dsub((107.66, Y_B1 + 1.65, 170.8), 0.60, 0.60, rot(-math.pi / 2), 56, 0)                      # 地下ボイラー室
    for lx_b in (96.0, 104.2):
        blob("lamp", (lx_b, Y_BC - 0.18, 169.8), (0.14, 0.11, 0.14), sub=1, col=(1.0, 0.80, 0.44))
        HERO_LIGHTS.append(dict(pos=[lx_b, Y_BC - 0.45, 169.8], color="#ffc674", range=11.0, energy=1.15, shadow=False))

    # 4) 지하 배관 점검 통로(地下配管通路, x 74.0..92.0, z 168.5..171.5, y=23.60..26.35)
    sbox("culvert_conc", 74.0, 92.0, Y_B1 - 0.35, Y_B1, 168.5, 171.5)
    sbox("steel_tread", 74.2, 91.8, Y_B1 - 0.02, Y_B1 + 0.03, 169.0, 171.0, (0.60, 0.62, 0.64)) # 중앙 체크판 통로
    scol(74.0, 92.0, Y_B1 - 0.40, Y_B1 + 0.03, 168.5, 171.5, "metal")
    sbox("culvert_conc", 74.0, 92.0, Y_BC - 0.20, Y_BC + 0.15, 168.4, 171.6)                    # 낮은 천장
    sbox("culvert_conc", 74.0, 92.0, Y_B1, Y_BC, 168.3, 168.55)                                 # 북벽
    sbox("culvert_conc", 74.0, 92.0, Y_B1, Y_BC, 171.45, 171.7)                                 # 남벽
    scol(74.0, 92.0, Y_B1, Y_BC, 168.3, 168.55)
    scol(74.0, 92.0, Y_B1, Y_BC, 171.45, 171.7)
    for lx_t in (78.5, 86.5):
        sbox("lamp", lx_t - 0.55, lx_t + 0.55, Y_BC - 0.25, Y_BC - 0.19, 169.9, 170.1, (0.86, 0.96, 0.92))
        HERO_LIGHTS.append(dict(pos=[lx_t, Y_BC - 0.50, 170.0], color="#b8e4d8", range=9.5, energy=0.95, shadow=False))

    # 5) 옛 학교 기록·자료 창고(旧校史資料倉庫, x 66.0..74.0, z 166.5..176.5, y=23.60..26.55)
    sbox("culvert_conc", 66.0, 74.0, Y_B1 - 0.35, Y_B1, 166.5, 176.5)
    scol(66.0, 74.0, Y_B1 - 0.40, Y_B1, 166.5, 176.5, "concrete")
    sbox("culvert_conc", 66.0, 74.0, Y_BC, Y_BC + 0.42, 166.5, 176.5)
    scol(66.0, 74.0, Y_BC, S0, 166.5, 176.5, "concrete")
    sbox("culvert_conc", 65.8, 66.05, Y_B1, Y_BC, 166.5, 176.5)
    sbox("culvert_conc", 66.0, 74.0, Y_B1, Y_BC, 166.3, 166.55)
    sbox("culvert_conc", 66.0, 74.0, Y_B1, Y_BC, 176.45, 176.7)
    scol(65.8, 66.05, Y_B1, Y_BC, 166.5, 176.5)
    scol(66.0, 74.0, Y_B1, Y_BC, 166.3, 166.55)
    scol(66.0, 74.0, Y_B1, Y_BC, 176.45, 176.7)
    swall_x("culvert_conc", 74.0, 0.24, 166.5, 176.5, Y_B1, Y_BC, holes=[(168.5, 171.5, Y_B1, Y_B1 + 2.45)])
    dsub((74.16, Y_B1 + 2.52, 170.0), 0.62, 0.62, rot(math.pi / 2), 56, 1)                       # 旧校史資料倉庫 표지!
    # 오래된 졸업앨범·교사 기록 철제 서가 3열 + 먼지 낀 유리 트로피 진열장 + 구형 16mm 영사기 카트 + 말린 옛 교정 지도통 + 구식 책상!
    for sx_a in (67.2, 69.8, 72.4):
        sbox("metal_dark", sx_a - 0.35, sx_a + 0.35, Y_B1, Y_B1 + 2.1, 172.2, 175.8, (0.36, 0.38, 0.40))
        scol(sx_a - 0.38, sx_a + 0.38, Y_B1, Y_B1 + 2.1, 172.2, 175.8)
        for sy_a in (0.45, 0.95, 1.45, 1.88):
            sbox("cardboard", sx_a - 0.38, sx_a + 0.38, Y_B1 + sy_a, Y_B1 + sy_a + 0.32, 172.5, 175.5)
    # 북벽 유리 트로피 진열장(トロフィー棚, x 69.4..72.8, z 166.6..167.4) + 황동 우승컵 4기!
    sbox("wood_dark", 69.4, 72.8, Y_B1, Y_B1 + 0.72, 166.65, 167.35, (0.38, 0.26, 0.18))
    sbox("glass_clear", 69.45, 72.75, Y_B1 + 0.72, Y_B1 + 1.92, 166.68, 167.32)
    sbox("wood_dark", 69.38, 72.82, Y_B1 + 1.92, Y_B1 + 2.04, 166.62, 167.38, (0.36, 0.24, 0.16))
    for tx_tr in (69.95, 70.72, 71.50, 72.25):
        cyl("car_paint", (tx_tr, Y_B1 + 0.74, 167.00), (0, 1, 0), 0.36, 0.08, 0.11, n=10, col=(0.86, 0.70, 0.26))  # 황동 트로피
        cyl("car_paint", (tx_tr, Y_B1 + 1.32, 167.00), (0, 1, 0), 0.28, 0.06, 0.09, n=10, col=(0.82, 0.84, 0.86))  # 은빛 트로피
    scol(69.35, 72.85, Y_B1, Y_B1 + 2.05, 166.60, 167.40)
    # 북측 중앙 구형 16mm 필름 영사기 카트(x 69.95..71.05, z 168.10..168.90 — 중앙 통로 z=170.0 완전 개방!) + 두 알루미늄 릴 + 필름통!
    sbox("metal_dark", 69.95, 71.05, Y_B1 + 0.72, Y_B1 + 0.78, 168.10, 168.90, (0.34, 0.38, 0.40))
    for cx_c in (70.02, 70.98):
        for cz_c in (168.17, 168.83):
            sbox("metal_dark", cx_c - 0.03, cx_c + 0.03, Y_B1, Y_B1 + 0.74, cz_c - 0.03, cz_c + 0.03)
    sbox("metal_dark", 70.25, 70.75, Y_B1 + 0.78, Y_B1 + 1.08, 168.30, 168.67, (0.20, 0.22, 0.24)) # 16mm 영사기 본체
    cyl("metal_light", (70.30, Y_B1 + 1.18, 168.47), (0, 0, 1), 0.05, 0.15, n=12, col=(0.80, 0.82, 0.84))  # 앞 필름 릴
    cyl("metal_light", (70.72, Y_B1 + 1.16, 168.47), (0, 0, 1), 0.05, 0.14, n=12, col=(0.80, 0.82, 0.84))  # 뒤 필름 릴
    for k_fc in range(3):
        cyl("metal_light", (70.85, Y_B1 + 0.78 + k_fc * 0.05, 168.73), (0, 1, 0), 0.04, 0.13, n=12, col=(0.76, 0.78, 0.80))  # 필름통
    scol(69.92, 71.08, Y_B1, Y_B1 + 1.32, 168.05, 168.95)
    # 말아 세워둔 옛 교정 지도통 + 세워둔 구식 녹색 칠판 + 겹쳐 쌓은 나무 책상
    cyl("wood_dark", (66.55, Y_B1, 169.6), (0, 1, 0), 0.56, 0.22, n=10, col=(0.44, 0.30, 0.20))
    for k_mp, ox_m in enumerate((-0.07, 0.04, 0.09)):
        cyl("plaster", (66.55 + ox_m, Y_B1 + 0.35, 169.6 + (k_mp - 1) * 0.05), (0.08 * (k_mp - 1), 1, 0.05), 0.78, 0.032, n=8, col=(0.92, 0.88, 0.78))
    sbox("blackboard", 66.10, 66.18, Y_B1 + 0.05, Y_B1 + 1.35, 170.2, 172.0)                     # 벽에 기대둔 옛 칠판
    for k_d in range(3):                                                                        # 겹쳐 쌓은 구식 나무 책상
        sbox("wood", 66.8, 68.4, Y_B1 + k_d * 0.72, Y_B1 + k_d * 0.72 + 0.08, 167.0, 168.2, (0.58, 0.44, 0.28))
        sbox("wood_dark", 66.9, 68.3, Y_B1 + k_d * 0.72, Y_B1 + (k_d + 1) * 0.72, 167.1, 167.2, (0.38, 0.28, 0.18))
    cyl("lamp", (70.0, Y_BC - 0.45, 170.0), (0, 1, 0), 0.16, 0.10, n=10, col=(1.0, 0.84, 0.50))
    HERO_LIGHTS.append(dict(pos=[70.0, Y_BC - 0.65, 170.0], color="#ffd282", range=11.0, energy=1.35, shadow=False))

    # 6) 외부 반입구 탈출 계단(ボイラー室 搬入口: x 106.1..108.5, z 167.2 → 161.4, y 23.60 → 27.00, 20단!) + 지상 철문(school_b1_exit)!
    ns_e = 20; ze0, ze1 = 167.2, 161.4; dze = (ze1 - ze0) / ns_e; dye = (S0 - Y_B1) / ns_e
    for k_ in range(ns_e):
        zz_ = ze0 + k_ * dze; yt_ = Y_B1 + (k_ + 1) * dye
        sbox("concrete", 106.1, 108.5, yt_ - 0.24, yt_, zz_ + dze - 0.02, zz_ + 0.02, (0.64, 0.65, 0.62))
    sramp_z(106.1, 108.5, ze1, ze0, S0 - 0.28, Y_B1 - 0.28, S0, Y_B1, "concrete")
    _pipe_rail((106.2, Y_B1, ze0), (106.2, S0, ze1), h=0.95, col=(0.80, 0.62, 0.16))
    _pipe_rail((108.4, Y_B1, ze0), (108.4, S0, ze1), h=0.95, col=(0.80, 0.62, 0.16))
    # 지상 반입구 콘크리트 해치 헛간(x 106.0..108.6, z 160.2..166.8, y=27.00..29.65, 북쪽 z=160.2 문 개방!)
    sbox("concrete", 106.0, 108.6, S0 - 0.18, S0, 160.0, 161.4, (0.68, 0.68, 0.66))
    scol(106.0, 108.6, S0 - 0.25, S0, 160.0, 161.4, "concrete")
    sbox("pier_conc", 105.9, 108.7, S0 + 2.55, S0 + 2.82, 160.1, 166.9)
    sbox("pier_conc", 105.9, 106.12, Y_B1, S0 + 2.6, 160.2, 167.2)
    sbox("pier_conc", 108.48, 108.7, Y_B1, S0 + 2.6, 160.2, 167.2)
    sbox("pier_conc", 106.0, 108.6, S0, S0 + 2.6, 166.65, 166.9)
    scol(105.9, 106.12, Y_B1, S0 + 2.6, 160.2, 167.2)
    scol(108.48, 108.7, Y_B1, S0 + 2.6, 160.2, 167.2)
    scol(106.0, 108.6, S0, S0 + 2.6, 166.65, 166.9)
    swall_z("pier_conc", 160.25, 0.22, 106.0, 108.6, S0, S0 + 2.6, holes=[(106.5, 108.1, S0, S0 + 2.15)])
    _suse("hinge", "school_b1_exit", (106.55, S0 + 0.02, 160.25), 1.0, 0.0,
          w=1.50, h=2.10, thick=0.06, mat="metal_dark", col=(0.30, 0.38, 0.34),
          toward=(0.0, 0.0, -1.0), angle=1.55, snd="metal", state=True)
    dsub((108.32, S0 + 1.65, 160.12), 0.52, 0.52, rot(math.pi), 50, 0)                          # 関係者以外立入禁止!
    HERO_LIGHTS.append(dict(pos=[107.3, S0 + 2.35, 162.5], color="#ffe4a8", range=8.5, energy=0.95, shadow=False))
    print("[school] school basement (boiler room + pipe tunnel + old archives + exterior exit) built")


def school_build():
    for fn in (school_skybridge, school_grounds, school_basement):
        try:
            fn()
        except Exception as ex:
            import traceback; traceback.print_exc(); print("[school] fail", fn.__name__, ex)
