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
    # ---- 서쪽 벽(x = 56.0, B동과 맞닿음) & 남쪽 벽(z = 217.0, 뒤뜰 2F 출입구)
    swall_x("plaster_3", x0, 0.24, z0, z1, SY1, SYR,
            holes=[(198.0, 206.0, SY2 + 0.9, SY2 + 3.0)], col=SCH_H)
    sbox("glass_clear", x0 - 0.02, x0 + 0.02, SY2 + 0.9, SY2 + 3.0, 198.0, 206.0)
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
    # ---- 1F 昇降口 소품: 초록 현관 매트, 양옆 나무 신발장(下駄箱), 우산꽂이, 게시판
    sbox("cloth", 60.4, 63.6, SY1 + 0.005, SY1 + 0.02, 175.0, 177.2, (0.18, 0.34, 0.22))       # 현관 매트
    for sx, side in ((57.8, 1), (66.2, -1)):                                                    # 신발장 2줄(중앙 59.4..64.6 = 5.2 m 통로!)
        sbox("wood", sx - 0.9, sx + 0.9, SY1, SY1 + 1.72, 176.2, 181.6, (0.62, 0.48, 0.32))
        scol(sx - 0.9, sx + 0.9, SY1, SY1 + 1.72, 176.2, 181.6)
        for rz in range(7):
            for ry in range(5):
                zz = 176.5 + rz * 0.72
                sbox("interior", sx + side * 0.91 - 0.02, sx + side * 0.91 + 0.02,
                     SY1 + 0.14 + ry * 0.31, SY1 + 0.38 + ry * 0.31, zz, zz + 0.56)
    sbox("metal_dark", 64.5, 65.1, SY1, SY1 + 0.58, 174.9, 175.5, SCH_GRN)                     # 우산꽂이
    dsub((56.16, SY1 + 2.4, 182.5), 0.55, 0.55, rot(math.pi / 2), 26, 1)                        # 1F 표지
    dsub((56.16, SY2 + 2.4, 198.0), 0.55, 0.55, rot(math.pi / 2), 26, 2)                        # 2F 표지
    decal("hero", (56.16, SY2 + 1.65, 202.0), 2.4, 0.65, rot(math.pi / 2), 24)                  # 2F 홀 게시판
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


# ------------------------------------------------------------------ 2. 본관 일반교실동 (x 69..104, z 168..190) + 옥상 개방
def school_main(b):
    """3층 RC 일반교실동. 2F 남쪽 복도(안뜰 조망) + 동쪽 통로(2F 구름다리 연결) + 3F 동쪽 계단실(3F 구름다리 ↔ 옥상 탑옥 ↔ 본관 옥상 개방!)."""
    x0, x1, z0, z1 = 69.0, 104.0, 168.0, 190.0
    HERO_POLY.append(_grow(b["p"], 0.15))
    # 1F 전체 덩어리 + 2F 북쪽 교실 덩어리(x 69..100.4, z 168..186.0) + 3F 서쪽 교실 덩어리(x 69..97.4, z 168..190)
    sbox("plaster_3", x0, x1, S0 - 0.4, SY2, z0, z1, SCH_W)                                     # 1F
    scol(x0, x1, S0 - 0.4, SY2, z0, z1)
    sbox("plaster_3", x0, 100.4, SY2, SY3, z0, 186.0, SCH_W)                                    # 2F 교실 덩어리
    scol(x0, 100.4, SY2, SY3, z0, 186.0)
    sbox("plaster_3", x0, 97.4, SY3, SYR, z0, z1, SCH_W)                                        # 3F 서쪽~중간 교실 덩어리
    scol(x0, 97.4, SY3, SYR, z0, z1)
    sbox("plaster_3", 97.4, x1, SY3, SYR, z0, 169.8, SCH_W)                                     # 3F 동쪽 계단실 북쪽 벽체
    scol(97.4, x1, SY3, SYR, z0, 169.8)
    sbox("plaster_3", 97.4, x1, SY3, SYR, 182.2, z1, SCH_W)                                     # 3F 동쪽 계단실 남쪽 벽체
    scol(97.4, x1, SY3, SYR, 182.2, z1)
    # ---- 3F 동쪽 계단실 (x 97.4..104.0, z 169.8..182.2: 3F 옥상 구름다리 34.6 → 중참 36.5 → 옥상 탑옥 38.4!)
    # 3F 바닥(구름다리 진입 참 + 계단실 아래)
    sbox("terrazzo", 97.4, x1, SY3 - 0.14, SY3 + 0.02, 169.8, 182.2, SCH_F)
    scol(97.4, x1, SY3 - 0.14, SY3 + 0.02, 169.8, 182.2, "concrete")
    # 3F 동쪽 바깥벽(x = 104.0): 3F 구름다리 입구(z 170.2..173.8) 열림 + 계단실 채광창(z 175.4..181.0)
    swall_x("plaster_3", x1 - 0.1, 0.2, 169.8, 182.2, SY3, SYR,
            holes=[(170.2, 173.8, SY3, SY3 + 2.8), (175.4, 181.0, SY3 + 1.0, SYR - 0.5)], col=SCH_W)
    sbox("glass_clear", x1 - 0.11, x1 - 0.09, SY3 + 1.0, SYR - 0.5, 175.4, 181.0)
    dsub((104.04, SY3 + 3.05, 172.0), 0.48, 0.48, rot(math.pi / 2), 26, 3)                      # 3F 표지(구름다리 쪽 동향 정면!)
    # 꺾인 계단 1줄기(동쪽 줄 x 100.7..103.8, z 174.6 → 179.8, y 34.60 → 36.50) + 중참 + 2줄기(서쪽 줄 x 97.5..100.4, z 179.8 → 174.6, y 36.50 → 38.40)
    ym_ = SY3 + 1.90
    ns_ = 11; dz_ = (179.8 - 174.6) / ns_; dy_ = 1.90 / ns_
    for k_ in range(ns_):
        za = 174.6 + k_ * dz_; zb = za + dz_ + 0.02; yt = SY3 + (k_ + 1) * dy_
        sbox("concrete", 100.7, 103.8, yt - dy_ - 0.16, yt, za, zb, (0.76, 0.75, 0.72))
    sramp_z(100.7, 103.8, 174.6, 179.8, SY3 - 0.25, ym_ - 0.25, SY3, ym_, "concrete")
    sbox("terrazzo", 97.5, 103.8, ym_ - 0.16, ym_, 179.8, 182.1, SCH_F)                         # 중참(y 36.50)
    scol(97.5, 103.8, ym_ - 0.16, ym_, 179.8, 182.1, "concrete")
    for k_ in range(ns_):
        zb = 179.8 - k_ * dz_; za = zb - dz_ - 0.02; yt = ym_ + (k_ + 1) * dy_
        sbox("concrete", 97.5, 100.4, yt - dy_ - 0.16, yt, za, zb, (0.76, 0.75, 0.72))
    sramp_z(97.5, 100.4, 174.6, 179.8, SYR - 0.25, ym_ - 0.25, SYR, ym_, "concrete")
    sbox("plaster_3", 100.44, 100.68, SY3, SYR + 0.95, 174.6, 179.8, SCH_IN)                    # 계단 중앙 칸막이 벽
    scol(100.44, 100.68, SY3, SYR + 0.95, 174.6, 179.8)
    _pipe_rail((100.75, SY3, 174.6), (100.75, ym_, 179.8), h=0.9)
    _pipe_rail((100.35, ym_, 179.8), (100.35, SYR, 174.6), h=0.9)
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
    # 2F 복도 바닥 & 천장: 남쪽 복도(x 69..104, z 186.0..190.0) + 동쪽 통로(x 100.4..104.0, z 169.8..186.0)
    sbox("terrazzo", x0, x1, SY2 - 0.15, SY2, 186.0, z1, SCH_F)
    scol(x0, x1, SY2 - 0.15, SY2, 186.0, z1, "concrete")
    sbox("terrazzo", 100.4, x1, SY2 - 0.15, SY2, 169.8, 186.0, SCH_F)
    scol(100.4, x1, SY2 - 0.15, SY2, 169.8, 186.0, "concrete")
    sbox("plaster_3", 100.4, x1, SY3 - 0.25, SY3, 168.0, 190.0, SCH_IN)                         # 2F 천장(동쪽)
    sbox("plaster_3", x0, 100.4, SY3 - 0.25, SY3, 186.0, z1, SCH_IN)                            # 2F 천장(남쪽)
    # 2F 복도 바깥벽(남 z = 190.0: 안뜰 출입구 x 84.5..88.5 + 큰 투명 창들!)
    s_holes = [(84.5, 88.5, SY2, SY2 + 2.5)]
    for cx in (71.5, 75.5, 79.5, 82.8, 91.2, 95.2, 99.2):
        s_holes.append((cx - 1.3, cx + 1.3, SY2 + 0.95, SY2 + 2.75))
    swall_z("plaster_3", z1 - 0.1, 0.2, x0, x1, SY2, SY3, holes=s_holes, col=SCH_W)
    for hx0, hx1, hy0, hy1 in s_holes[1:]:
        sbox("glass_clear", hx0, hx1, hy0, hy1, z1 - 0.11, z1 - 0.09)
        sbox("metal_light", hx0, hx1, hy0 - 0.03, hy0 + 0.03, z1 - 0.14, z1 - 0.06, SCH_SASH)
        sbox("metal_light", (hx0 + hx1) / 2 - 0.025, (hx0 + hx1) / 2 + 0.025, hy0, hy1, z1 - 0.13, z1 - 0.07, SCH_SASH)
    # 2F 동쪽 벽(x = 104.0): 2F 구름다리 입구(z 170.2..173.8) 크게 열림!
    swall_x("plaster_3", x1 - 0.1, 0.2, 169.8, z1, SY2, SY3,
            holes=[(170.2, 173.8, SY2, SY2 + 2.75), (176.5, 183.5, SY2 + 1.0, SY2 + 2.75)], col=SCH_W)
    sbox("glass_clear", x1 - 0.11, x1 - 0.09, SY2 + 1.0, SY2 + 2.75, 176.5, 183.5)
    # 2F 북쪽 끝(x 100.4..104.0, z = 168..169.8 막음)
    sbox("plaster_3", 100.4, x1, SY2, SY3, z0, 169.8, SCH_W)
    scol(100.4, x1, SY2, SY3, z0, 169.8)
    # 2F 복도 안쪽(교실 문 줄 + 소화전 + 형광등)
    for dx in (73.0, 81.0, 91.0, 97.5):
        sbox("wood", dx - 0.65, dx + 0.65, SY2, SY2 + 2.1, 185.98, 186.08, (0.58, 0.45, 0.30))
        sbox("glass", dx - 0.5, dx + 0.5, SY2 + 1.0, SY2 + 1.95, 186.06, 186.10)
    sbox("mail_red", 89.2, 89.9, SY2 + 0.6, SY2 + 1.5, 185.96, 186.14)                          # 소화전
    dsub((89.55, SY2 + 1.25, 186.15), 0.34, 0.34, rot(0), 27, 3)
    for lx in (74.0, 86.5, 97.5):
        sbox("lamp", lx - 0.6, lx + 0.6, SY3 - 0.32, SY3 - 0.26, 187.8, 188.0)
        HERO_LIGHTS.append(dict(pos=[lx, SY3 - 0.55, 187.9], color="#eef4ff", range=7.5, energy=0.85, shadow=False))
    HERO_LIGHTS.append(dict(pos=[102.2, SY3 - 0.55, 176.0], color="#eef4ff", range=7.5, energy=0.85, shadow=False))
    # ---- 겉면: 북(정문 쪽)·남(안뜰 쪽) 연창 + 콘크리트 차양(庇) + 옥상 파라펫 + 교명 + 시계!
    _ribbon_z(z0, -1, x0, x1, [SY1, SY2, SY3], bay=3.5)
    _ribbon_z(z1, +1, x0, x1, [SY3], bay=3.5)
    sbox("concrete", x0 - 0.05, x1 + 0.05, SY2 + 2.92, SY2 + 3.06, z1, z1 + 0.72, SCH_C)        # 2F 남쪽 차양
    _ribbon_x(x1, +1, z0, z1, [SY1], bay=3.6, ledge=False)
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
    print("[school] main + open rooftop built")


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
    # ---- 닫힌 1F·2F 동쪽 교실 덩어리(x 123..149, y S0..SY3) + 3F 동쪽 끝 표본실(x 143..149, y SY3..SYR)
    sbox("plaster_3", XS, x1, S0 - 0.4, SY3, z0, z1, SCH_W)
    scol(XS, x1, S0 - 0.4, SY3, z0, z1)
    sbox("plaster_3", XE, x1, SY3, SYR, z0, ZC, SCH_W)                                          # 3F 표본실(닫힘)
    scol(XE, x1, SY3, SYR, z0, ZC)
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
    # 3F 복도 | 교실 칸막이(z = 173.4): 암실 문(126.5), 지학실 앞문(132.0)·뒷문(141.0), 표본실 닫힌 문(145.5)
    swall_z("plaster_3", ZC, 0.16, XS, x1, SY3, SYR,
            holes=[(125.9, 127.1, SY3, SY3 + 2.1), (131.3, 132.7, SY3, SY3 + 2.15),
                   (140.3, 141.7, SY3, SY3 + 2.15), (134.0, 139.0, SY3 + 2.25, SY3 + 2.85)], col=SCH_IN)
    sbox("glass_clear", 134.0, 139.0, SY3 + 2.25, SY3 + 2.85, ZC - 0.01, ZC + 0.01)             # 복도 쪽 란마 채광창
    # 여닫는 문(Usable): 지학실 앞문은 열어 둠(바로 걸어 들어감), 뒷문 닫힘, 암실 문도 열어 두거나 여닫이
    _suse("slide", "chigaku_front", (132.0, SY3, ZC + 0.06), 1.0, 0.0, w=1.42, h=2.14, koshi=0.6, slide=1.35, state=True)
    _suse("slide", "chigaku_back", (141.0, SY3, ZC + 0.06), 1.0, 0.0, w=1.42, h=2.14, koshi=0.6, slide=-1.35, state=False)
    _suse("slide", "darkroom_door", (126.5, SY3, ZC + 0.06), 1.0, 0.0, w=1.22, h=2.09, koshi=2.0, slide=-1.15, state=True)
    # 표본실 닫힌 문(장식)
    sbox("wood", 144.8, 146.2, SY3, SY3 + 2.1, ZC + 0.04, ZC + 0.1, (0.58, 0.45, 0.30))
    # 복도 교실명 패(돌출, 정사각), 암실 경고, 사진부 모집 게시판, 소화전, 형광등
    for px, sub_ in ((126.5, 1), (132.0, 0), (145.5, 2)):
        sbox("metal_light", px - 0.02, px + 0.02, SY3 + 2.38, SY3 + 2.86, ZC + 0.08, ZC + 0.58, (0.9, 0.9, 0.88))
        for s_ in (-1, 1):
            dsub((px + s_ * 0.024, SY3 + 2.62, ZC + 0.34), 0.44, 0.44, rot(math.pi / 2 if s_ > 0 else -math.pi / 2), 22, sub_)
    dsub((127.55, SY3 + 1.55, ZC + 0.095), 0.42, 0.42, rot(0), 26, 0)                           # 暗室中 경고
    decal("hero", (136.5, SY3 + 1.55, ZC + 0.095), 2.6, 0.7, rot(0), 24)                        # 사진부 모집 게시판
    sbox("mail_red", 123.5, 124.2, SY3 + 0.6, SY3 + 1.5, ZC + 0.08, ZC + 0.22)                  # 소화전
    dsub((123.85, SY3 + 1.25, ZC + 0.23), 0.34, 0.34, rot(0), 27, 3)
    for lx in (127.0, 136.0, 145.0):
        sbox("lamp", lx - 0.6, lx + 0.6, SYR - 0.28, SYR - 0.23, 175.0, 175.2)
        HERO_LIGHTS.append(dict(pos=[lx, SYR - 0.5, 175.1], color="#eef4ff", range=7.0, energy=0.8, shadow=False))
    # ---- 3F 지학실(x 130..143, z 162..173.4) & 암실(x 123..130, z 162..173.4)
    _school_chigaku(XD, XE, z0, ZC)
    _school_darkroom(XS, XD, z0, ZC)
    # 1F·2F 바깥 연창(x 123..149) + 3F 암실(닫힌 외창)·표본실 바깥 창
    _ribbon_z(z0, -1, XS, x1, [SY1, SY2], bay=3.25)
    _ribbon_z(z1, +1, XS, x1, [SY1, SY2], bay=3.25)
    _ribbon_z(z0, -1, XS, XD, [SY3], bay=3.4)                                                   # 암실 바깥쪽 닫힌 창(외관 통일)
    _ribbon_z(z0, -1, XE, x1, [SY3], bay=3.0)
    _ribbon_x(x1, +1, z0, z1, [SY1, SY2], bay=3.6)
    # ---- 옥상 지학 천체 관측 돔 (지학실 바로 위!)
    _school_dome(136.5, SYR, 168.0, rad=2.7)
    print("[school] wing A + chigaku + darkroom built")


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
    """3F 地学準備室(暗室): 어두운 암실 내벽·차광 커튼, 붉은 안전등(스위치), 현상 싱크·트레이 3개(수도꼭지), 확대기, 현상 탱크, 인화지 건조줄."""
    y = SY3
    DK = (0.28, 0.26, 0.28)                                                                     # 암실 어두운 무광 내벽
    sbox("terrazzo", x0, x1, y - 0.04, y + 0.01, z0 + 0.15, z1 - 0.08, (0.32, 0.32, 0.32))      # 어두운 리놀륨 바닥
    scol(x0, x1, y - 0.15, y + 0.01, z0, z1, "concrete")
    # 북쪽 벽(바깥쪽엔 닫힌 외창, 안쪽엔 차광막) + 서쪽·동쪽·천장 암실 어두운 마감
    swall_z("plaster_3", z0 + 0.1, 0.2, x0, x1, y, SYR, col=SCH_W)
    sbox("cloth", x0 + 0.12, x1 - 0.12, y + 0.7, y + 3.0, z0 + 0.21, z0 + 0.25, (0.04, 0.04, 0.045))   # 차광 커튼
    swall_x("plaster_3", x0, 0.18, z0, z1, y, SYR, col=DK)
    sbox("plaster_3", x1 - 0.11, x1 - 0.08, y, SYR - 0.22, z0 + 0.2, 170.55, DK)                # 동쪽 내벽(어둡게)
    sbox("plaster_3", x0 + 0.1, x1 - 0.1, SYR - 0.25, SYR - 0.21, z0 + 0.2, z1 - 0.1, DK)       # 천장(어둡게)
    # 출입구 안쪽 차광 커튼(양옆 젖힘 + 위 발란스)
    for dx in (-0.62, 0.62):
        sbox("cloth", 126.5 + dx - 0.14, 126.5 + dx + 0.14, y + 0.05, y + 2.15, z1 - 0.42, z1 - 0.38, (0.04, 0.04, 0.045))
    sbox("cloth", x1 - 0.18, x1 - 0.14, y + 1.85, y + 2.15, 170.55, 172.05, (0.04, 0.04, 0.045))  # 지학실 연결문 위 차광 커튼
    # 북쪽 벽: 습식 작업대(현상 싱크 + 현상·정지·정착 트레이 3개 + 수도꼭지 Usable)
    sbox("concrete", x0 + 0.3, x1 - 0.3, y, y + 0.84, z0 + 0.26, z0 + 1.06, (0.34, 0.34, 0.34))
    scol(x0 + 0.3, x1 - 0.3, y, y + 0.85, z0 + 0.26, z0 + 1.06)
    sbox("metal_light", x0 + 0.45, x1 - 0.45, y + 0.84, y + 0.87, z0 + 0.34, z0 + 0.98, (0.72, 0.74, 0.75))
    for ti, (tx, tc) in enumerate(((124.8, (0.72, 0.18, 0.14)), (126.3, (0.90, 0.90, 0.86)), (127.8, (0.24, 0.36, 0.62)))):
        sbox("plastic", tx - 0.26, tx + 0.26, y + 0.87, y + 0.93, z0 + 0.44, z0 + 0.88, tc)
        sbox("water", tx - 0.22, tx + 0.22, y + 0.91, y + 0.925, z0 + 0.48, z0 + 0.84)
    cyl("metal_light", (129.0, y + 0.87, z0 + 0.42), (0, 1, 0), 0.36, 0.016, n=6)
    cyl("metal_light", (129.0, y + 1.23, z0 + 0.42), (0, 0, 1), 0.18, 0.015, n=6)
    _suse("tap", "darkroom_tap", (129.0, y + 1.20, z0 + 0.60), 1.0, 0.0, fall=0.33, state=False)
    # 서쪽 벽: 건식 작업대 + 확대기(引伸機) + 현상 탱크 3개 + 타이머
    sbox("wood", x0 + 0.12, x0 + 0.95, y, y + 0.84, 165.0, 170.2, (0.42, 0.34, 0.26))
    scol(x0 + 0.12, x0 + 0.95, y, y + 0.85, 165.0, 170.2)
    ez = 167.2
    sbox("wood", x0 + 0.22, x0 + 0.78, y + 0.84, y + 0.88, ez - 0.28, ez + 0.28, (0.68, 0.56, 0.40))   # 확대기 이젤 판
    cyl("metal_dark", (x0 + 0.28, y + 0.88, ez), (0, 1, 0), 0.96, 0.025, n=8, col=(0.2, 0.2, 0.22))    # 기둥
    sbox("metal_dark", x0 + 0.36, x0 + 0.68, y + 1.44, y + 1.72, ez - 0.14, ez + 0.14, (0.14, 0.14, 0.16))  # 램프 헤드
    cyl("metal_dark", (x0 + 0.52, y + 1.28, ez), (0, 1, 0), 0.18, 0.045, 0.055, n=10, col=(0.14, 0.14, 0.16))  # 렌즈
    for k_ in range(3):                                                                         # 현상 탱크
        cyl("metal_light" if k_ == 1 else "plastic", (x0 + 0.52, y + 0.84, 168.4 + k_ * 0.22), (0, 1, 0), 0.17, 0.055, n=10,
            col=(0.75, 0.76, 0.78) if k_ == 1 else (0.16, 0.16, 0.18))
    sbox("plastic", x0 + 0.42, x0 + 0.64, y + 0.84, y + 0.98, 166.1, 166.25, (0.85, 0.84, 0.78))  # 암실 타이머
    # 동쪽 약품 선반(갈색 시약병들)
    for sy in (0.95, 1.45):
        sbox("wood", x1 - 0.42, x1 - 0.09, y + sy, y + sy + 0.03, 165.0, 168.8, (0.48, 0.38, 0.28))
        for k_ in range(7):
            cyl("plastic", (x1 - 0.24, y + sy + 0.03, 165.3 + k_ * 0.5), (0, 1, 0), 0.24, 0.055, n=8, col=(0.35, 0.16, 0.06))
    # 인화지 건조 빨랫줄 + 매달린 흑백 사진 7장
    cyl("wire", (x0 + 1.2, y + 2.18, 167.8), (1, 0, 0), 5.2, 0.005, n=4)
    for k_ in range(7):
        px = x0 + 1.6 + k_ * 0.72
        g_ = 0.35 + (k_ % 3) * 0.2
        sbox("sign", px - 0.13, px + 0.13, y + 1.84, y + 2.16, 167.79, 167.81, (g_, g_, g_ * 0.98))
    # 붉은 안전등(safelight + red OmniLight3D, 스위치로 켜고 끔)
    sbox("safelight", 126.2, 126.8, y + 2.55, y + 2.72, z0 + 0.65, z0 + 0.85)
    HERO_LIGHTS.append(dict(pos=[126.5, y + 2.35, z0 + 1.1], color="#ff2a14", range=8.5, energy=1.6, shadow=False, tag="darkroom_safe"))
    HERO_LIGHTS.append(dict(pos=[126.5, y + 2.5, 168.5], color="#ff381c", range=7.5, energy=0.9, shadow=False, tag="darkroom_safe"))
    _suse("switch", "darkroom_sw", (127.4, y + 1.3, z1 - 0.09), 1.0, 0.0, tag="darkroom_safe", state=True)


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


# ------------------------------------------------------------------ 5. 나머지 5개 학교 건물(관리동·연결복도·체육관·B동·식당)
def school_admin(b):
    """관리동 (x 69..104, z 209.5..220.5): 2F 안뜰(30.8) 위 2층 높이(30.8..38.4), 職員室 현관."""
    x0, x1, z0, z1 = 69.0, 104.0, 209.5, 220.5
    HERO_POLY.append(_grow(b["p"], 0.15))
    sbox("plaster_3", x0, x1, S0 - 0.4, SYR, z0, z1, SCH_W)
    scol(x0, x1, S0 - 0.4, SYR, z0, z1)
    _ribbon_z(z0, -1, x0, x1, [SY2, SY3], bay=3.5, skip=lambda fi, k, xc: fi == 0 and 84.0 < xc < 89.0)
    _ribbon_z(z1, +1, x0, x1, [SY2, SY3], bay=3.5)
    # 職員室 출입구(안뜰 남쪽 중앙) + 차양 + 職員室 판
    sbox("glass", 84.5, 88.5, SY2, SY2 + 2.4, z0 - 0.05, z0 + 0.05)
    sbox("metal_dark", 86.45, 86.55, SY2, SY2 + 2.4, z0 - 0.07, z0 + 0.07, SCH_GRN)
    sbox("concrete", 83.8, 89.2, SY2 + 2.65, SY2 + 2.85, z0 - 1.6, z0 + 0.05, SCH_C)
    dsub((86.5, SY2 + 2.75, z0 - 1.62), 0.56, 0.56, rot(math.pi), 22, 3)                        # 職員室
    _parapet(x0, x1, z0, z1, SYR, 1.0)
    print("[school] admin built")


def school_corridor(b):
    """연결복도 (x 104..109, z 190..213): 안뜰 동쪽 2F 유리 복도 + 1F 필로티 기초."""
    x0, x1, z0, z1 = 104.0, 109.0, 190.0, 213.0
    HERO_POLY.append(_grow(b["p"], 0.15))
    sbox("concrete", x0, x1, S0 - 0.4, SY2, z0, z1, SCH_C)
    sbox("plaster_3", x0, x1, SY2, SY3 + 0.4, z0, z1, SCH_W)
    scol(x0, x1, S0 - 0.4, SY3 + 0.4, z0, z1)
    _ribbon_x(x0, -1, z0 + 1.0, z1 - 1.0, [SY2], bay=3.0, win_h=2.0, sill=0.85, ledge=True)
    _parapet(x0, x1, z0, z1, SY3 + 0.4, 0.75)
    print("[school] corridor built")


def school_gym(b):
    """체육관 (x 109..149, z 186..213): 기단(27..30.8) + 아레나 RC 벽·버트레스 기둥·고창 + 완만한 박공 함석 지붕."""
    x0, x1, z0, z1 = 109.0, 149.0, 186.0, 213.0
    HERO_POLY.append(_grow(b["p"], 0.15))
    ye = 39.6
    sbox("concrete", x0, x1, S0 - 0.4, SY2, z0, z1, (0.72, 0.71, 0.68))                         # 기단
    sbox("plaster_3", x0, x1, SY2, ye, z0, z1, (0.91, 0.90, 0.86))                              # 아레나 본체
    scol(x0, x1, S0 - 0.4, ye, z0, z1)
    # RC 버트레스 기둥(5 m 간격) + 상부 고창(高窓) 띠
    for gx in np.linspace(x0 + 0.5, x1 - 0.5, 9):
        for gz in (z0 - 0.22, z1 + 0.22):
            sbox("concrete", gx - 0.26, gx + 0.26, SY2, ye, gz - 0.22, gz + 0.22, SCH_C)
    _ribbon_z(z0, -1, x0 + 1.5, x1 - 1.5, [ye - 3.3], bay=4.6, win_h=2.1, sill=0.3, ledge=False)
    _ribbon_z(z1, +1, x0 + 1.5, x1 - 1.5, [ye - 3.3], bay=4.6, win_h=2.1, sill=0.3, ledge=False)
    # 북서 입구 계단 + 体育館 판
    sbox("concrete", 110.2, 115.6, S0 - 0.2, SY2, z0 - 2.6, z0, SCH_C)
    scol(110.2, 115.6, S0 - 0.2, SY2, z0 - 2.6, z0)
    sbox("metal_dark", 111.0, 114.8, SY2, SY2 + 2.6, z0 - 0.05, z0 + 0.05, SCH_GRN)
    dsub((112.9, SY2 + 3.2, z0 - 0.08), 0.68, 0.68, rot(math.pi), 21, 2)                        # 体育館
    # 완만한 맞배 함석 지붕(용마루 동서 방향)
    roof_gable((x0 + x1) / 2, (z0 + z1) / 2, (z1 - z0) / 2, (x1 - x0) / 2, ye, 0.16, 0.6, 0.4, math.pi / 2, "tin",
               fascia=False, rafters=False, gutter=True, ridge=False, wave_seg=0)
    for gx in (x0, x1):                                                                         # 동서 박공 삼각벽
        tri = [Vector((gx, ye, z0)), Vector((gx, ye, z1)), Vector((gx, ye + (z1 - z0) * 0.08, (z0 + z1) / 2))]
        prim("plaster_3", tri, [(0, 1, 2)] if gx == x1 else [(2, 1, 0)], (0.91, 0.90, 0.86))
    for vx in (119.0, 129.0, 139.0):                                                            # 지붕 환기구
        cyl("metal_light", (vx, ye + (z1 - z0) * 0.08 - 0.1, (z0 + z1) / 2), (0, 1, 0), 0.7, 0.35, 0.45, n=10)
    print("[school] gym built")


def school_b(b):
    """B동 일반교실동 (x 22..56, z 172..195, 3F): 본관과 같은 1972년 RC 교사 어휘."""
    x0, x1, z0, z1 = 22.0, 56.0, 172.0, 195.0
    HERO_POLY.append(_grow(b["p"], 0.15))
    sbox("plaster_3", x0, x1, S0 - 0.4, SYR, z0, z1, SCH_W)
    scol(x0, x1, S0 - 0.4, SYR, z0, z1)
    _ribbon_z(z0, -1, x0, x1, [SY1, SY2, SY3], bay=3.4)
    _ribbon_z(z1, +1, x0, x1, [SY1, SY2, SY3], bay=3.4)
    # 서쪽 끝 비상 계단 세로창
    sbox("glass", x0 - 0.04, x0 + 0.04, SY1 + 1.0, SYR - 1.0, 181.5, 185.5)
    for yy in (SY2, SY3): sbox("metal_light", x0 - 0.07, x0 + 0.07, yy - 0.06, yy + 0.06, 181.5, 185.5, SCH_SASH)
    _parapet(x0, x1, z0, z1, SYR, 1.05)
    print("[school] wing B built")


def school_canteen(b):
    """식당·부실동 (x 23..55, z 205..233, 1F): 뒤뜰 높이(30.8) 1층 단층."""
    x0, x1, z0, z1 = 23.0, 55.0, 205.0, 233.0
    HERO_POLY.append(_grow(b["p"], 0.15))
    yt = SY2 + 4.0
    sbox("plaster_3", x0, x1, SY2 - 0.6, yt, z0, z1, (0.89, 0.88, 0.84))
    scol(x0, x1, SY2 - 0.6, yt, z0, z1)
    _ribbon_z(z0, -1, x0 + 1.0, x1 - 1.0, [SY2], bay=3.6, win_h=1.8, sill=0.95)
    _parapet(x0, x1, z0, z1, yt, 0.65)
    print("[school] canteen built")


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
    forest_spots = [(113.5, 132.5, 7.5), (118.0, 131.5, 8.8), (124.5, 132.0, 8.2), (131.0, 133.0, 7.2),
                    (114.0, 138.5, 9.0), (120.5, 137.5, 7.8), (127.0, 138.0, 9.4), (132.5, 139.0, 6.8),
                    (113.0, 143.5, 7.0), (123.5, 144.0, 8.5), (129.5, 145.5, 7.6), (133.5, 148.5, 6.5)]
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


def school_build():
    for fn in (school_skybridge, school_grounds):
        try:
            fn()
        except Exception as ex:
            import traceback; traceback.print_exc(); print("[school] fail", fn.__name__, ex)
