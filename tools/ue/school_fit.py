"""학교 붙박이(신발장·簀の子·우산꽂이·교실 책상·사물함·칠판·화장실·保健室) — interiors_spec 이 부름.
규모 근거: 「朝霧高校 규모 고증」 문서(2026-12-10) — 2026년 전교 약 290명(학년 3반 × 30~34명), 건물은 1988년 정점(약 540명) 크기.
모두 fixtures 상자(box = [x0, y0, x1, y1, 바닥에서 아래, 위], lv 층 번호)로 냄. 치수(일본 학교 관행):
  下足箱 한 칸 폭 25 cm·높이 28 cm·깊이 35 cm(양면 유닛 깊이 0.7 m), 6단, 줄 사이 통로 1.6 m
  개인 사물함 폭 30 × 높이 40 × 깊이 45 cm, 3단(교실 뒤 벽)
  책상 상판 65 × 45 cm·높이 72 cm, 의자 40 × 38 cm·좌판 44 cm, 줄 간격 0.85 m·열 간격 1.15 m
  칠판 4.5 × 1.2 m(바닥에서 0.85 m), 教壇 높이 20 cm
결정적(무작위 없음).
"""

T = 0.018   # 칸막이 판 두께


def B(lv, x0, y0, x1, y1, z0, z1, mat, what=None):
    d = dict(lv=lv, box=[round(min(x0, x1), 3), round(min(y0, y1), 3), round(max(x0, x1), 3), round(max(y0, y1), 3), round(z0, 3), round(z1, 3)], mat=mat)
    if what: d["what"] = what
    return d


def getabako(lv, xc, y0, y1, cols_per_m=4, tiers=6, h=1.8, depth=0.7):
    """양면 下足箱 한 줄(x 가운데 xc, y0~y1 따라). 양쪽 통로에서 씀. 칸 = 세로판 × 선반."""
    out = []; x0, x1 = xc - depth / 2, xc + depth / 2
    out.append(B(lv, x0, y0, x1, y1, 0.0, 0.1, "I_locker", "下足箱 받침"))
    out.append(B(lv, x0, y0, x1, y1, h - 0.03, h, "I_locker", "下足箱 위판"))
    out.append(B(lv, xc - 0.01, y0, xc + 0.01, y1, 0.1, h - 0.03, "I_locker"))                     # 가운데 등판
    n = max(1, round((y1 - y0) * cols_per_m))
    for i in range(n + 1):                                                                         # 세로판(끝판 포함)
        y = y0 + (y1 - y0) * i / n; tt = 0.03 if i in (0, n) else T
        out.append(B(lv, x0, y - tt / 2, x1, y + tt / 2, 0.1, h - 0.03, "I_locker"))
    for k in range(1, tiers):                                                                      # 선반
        z = 0.1 + (h - 0.13) * k / tiers
        out.append(B(lv, x0, y0, x1, y1, z - T / 2, z + T / 2, "I_locker"))
    return out


def sunoko(lv, x0, x1, y0, y1, board=1.8):
    """簀の子(나무 발판): 받침목 2줄 + 가로살. board m 마다 한 장(사이 2 cm)."""
    out = []; x = x0
    while x < x1 - 0.3:
        xe = min(x + board, x1)
        for yy in (y0 + 0.08, y1 - 0.12): out.append(B(lv, x, yy, xe, yy + 0.04, 0.0, 0.035, "I_sunoko"))
        yy = y0
        while yy < y1 - 0.05:
            out.append(B(lv, x, yy, xe, min(yy + 0.08, y1), 0.035, 0.06, "I_sunoko")); yy += 0.11
        x = xe + 0.02
    return out


def kasatate(lv, x0, y0, x1, y1):
    """긴 우산꽂이(스테인리스 통 + 위 칸살). 비 오는 마을 → 昇降口 문 옆에 크게."""
    out = [B(lv, x0, y0, x1, y1, 0.0, 0.08, "I_metal", "傘立て")]
    for z in (0.45, 0.5):
        out += [B(lv, x0, y0, x1, y0 + 0.02, z - 0.02, z, "I_metal"), B(lv, x0, y1 - 0.02, x1, y1, z - 0.02, z, "I_metal")]
    n = int((x1 - x0) / 0.16) if x1 - x0 > y1 - y0 else int((y1 - y0) / 0.16)
    for i in range(n + 1):
        if x1 - x0 > y1 - y0:
            x = x0 + (x1 - x0) * i / n; out.append(B(lv, x - 0.01, y0, x + 0.01, y1, 0.0, 0.5, "I_metal"))
        else:
            y = y0 + (y1 - y0) * i / n; out.append(B(lv, x0, y - 0.01, x1, y + 0.01, 0.0, 0.5, "I_metal"))
    return out


def desk(lv, cx, cy, face=-1):
    """학생 책상 + 의자. face = 학생이 보는 x 방향(-1 = 서쪽 칠판). 상판 x 0.45 × y 0.65."""
    out = [B(lv, cx - 0.225, cy - 0.325, cx + 0.225, cy + 0.325, 0.70, 0.72, "I_desk"),
           B(lv, cx - 0.2, cy - 0.3, cx + 0.2, cy + 0.3, 0.57, 0.58, "I_metal")]                     # 책 넣는 칸 바닥
    for s in (-1, 1): out.append(B(lv, cx - 0.2, cy + s * 0.3 - 0.012, cx + 0.2, cy + s * 0.3 + 0.012, 0.0, 0.70, "I_metal"))
    ch = cx - face * 0.42                                                                          # 의자는 학생 쪽
    out.append(B(lv, ch - 0.19, cy - 0.2, ch + 0.19, cy + 0.2, 0.42, 0.44, "I_desk"))
    bx = ch - face * 0.19
    out.append(B(lv, bx - 0.012, cy - 0.19, bx + 0.012, cy + 0.19, 0.55, 0.80, "I_desk"))
    for s in (-1, 1): out.append(B(lv, ch - 0.18, cy + s * 0.19 - 0.01, ch + 0.18, cy + s * 0.19 + 0.01, 0.0, 0.44, "I_metal"))
    return out


def lockers(lv, x0, x1, ym, width, tiers=3, w=0.30, h=0.40, along="y"):
    """개인 사물함 덩어리(벽에 붙임): x0~x1 = 깊이 방향, ym 가운데로 width 만큼. 칸 = 세로판 × 선반, 앞은 열림(가방 칸)."""
    y0, y1 = ym - width / 2, ym + width / 2; H = tiers * h + 0.05
    out = [B(lv, x0, y0, x1, y1, 0.0, 0.05, "I_locker", "개인 사물함"), B(lv, x0, y0, x1, y1, H - 0.02, H, "I_locker")]
    n = max(1, round(width / w))
    for i in range(n + 1):
        y = y0 + width * i / n; out.append(B(lv, x0, y - T / 2, x1, y + T / 2, 0.05, H - 0.02, "I_locker"))
    for k in range(1, tiers): out.append(B(lv, x0, y0, x1, y1, 0.05 + h * k - T / 2, 0.05 + h * k + T / 2, "I_locker"))
    return out


def classroom(lv, a, b, y0, y1, seats=34, rows=5, cols=7, front="west", stacked=False):
    """보통 교실(x a~b, y y0~y1): 칠판(앞 벽)·教壇·教卓·학생 책상·뒤 사물함·게시판. 앞 = 서쪽(남쪽 창이 학생 왼쪽)."""
    out = []; ym = (y0 + y1) / 2
    out.append(B(lv, a + 0.02, ym - 2.25, a + 0.06, ym + 2.25, 0.85, 2.05, "I_board", "칠판"))
    out.append(B(lv, a + 0.02, ym - 2.3, a + 0.13, ym + 2.3, 0.80, 0.83, "I_metal", "분필 받침"))
    out.append(B(lv, a + 0.02, ym - 2.3, a + 1.15, ym + 2.3, 0.0, 0.2, "I_kyodan", "教壇"))
    out.append(B(lv, a + 0.6, ym - 0.6, a + 1.0, ym + 0.6, 0.2, 1.05, "I_desk", "教卓"))
    out.append(B(lv, a + 0.02, y1 - 1.6, a + 0.05, y1 - 0.4, 1.0, 1.9, "I_cork", "앞 게시판(시간표)"))
    out += lockers(lv, b - 0.47, b - 0.02, ym, 4.2)
    out.append(B(lv, b - 0.05, ym - 2.5, b - 0.02, ym + 2.5, 1.45, 2.35, "I_cork", "뒤 게시판"))
    if stacked:                                                                                    # 빈 교실: 책상을 뒤에 쌓아 둠
        for k, yy in enumerate((ym - 1.0, ym + 0.2)):
            for j in range(4 - k):
                z = j * 0.72
                out.append(B(lv, b - 1.6, yy, b - 1.15, yy + 0.65, z + 0.70, z + 0.72, "I_desk"))
                for s in (0.02, 0.61): out.append(B(lv, b - 1.58, yy + s, b - 1.17, yy + s + 0.024, z, z + 0.70, "I_metal"))
        return out
    n = 0
    for r in range(rows):
        cx = a + 2.1 + r * 0.85
        for c in range(cols):
            if n >= seats: break
            cy = ym + (c - (cols - 1) / 2) * 1.05
            out += desk(lv, cx, cy); n += 1
    return out


def toilet(lv, x0, x1, y0, y1, door_y, kind="M", stalls=2, urinals=4, sinks=2):
    """화장실 한 칸(x0~x1 × y0~y1, 문은 door_y 쪽 벽). 대변기 칸 = 칸막이(바닥 15 cm 띄움, 높이 2.0) + 문 + 변기.
    남: 안쪽 끝(문 반대)에 대변기 칸을 가로로, 서쪽 벽에 소변기, 문 가까이 동쪽 벽에 세면대.
    여: 서쪽 벽 따라 대변기 칸을 한 줄로(칸 깊이 1.3, 폭 0.95), 세면대는 같은 자리."""
    out = []; dsgn = 1 if door_y > (y0 + y1) / 2 else -1                                          # 문 쪽 방향(+y/-y)
    far = y0 if dsgn > 0 else y1

    def stall(xa, xb, ya, yb, front, door_axis):
        """칸 하나: front = 문 달린 면('x' = x 고정 면 xb, 'y' = y 고정 면 yb)."""
        o = []
        if door_axis == "y":
            dw = min(0.6, xb - xa - 0.2); xm = (xa + xb) / 2
            o += [B(lv, xa, front - 0.012, xm - dw / 2, front + 0.012, 0.15, 2.0, "I_toilet_part"),
                  B(lv, xm + dw / 2, front - 0.012, xb, front + 0.012, 0.15, 2.0, "I_toilet_part"),
                  B(lv, xm - dw / 2, front - 0.01, xm + dw / 2, front + 0.01, 0.15, 1.95, "I_toilet_door"),
                  B(lv, xm - 0.19, min(ya, yb) + 0.05, xm + 0.19, min(ya, yb) + 0.62, 0.0, 0.40, "I_porcelain", "변기") if dsgn > 0 else
                  B(lv, xm - 0.19, max(ya, yb) - 0.62, xm + 0.19, max(ya, yb) - 0.05, 0.0, 0.40, "I_porcelain", "변기")]
        else:
            dw = min(0.6, abs(yb - ya) - 0.2); ym = (ya + yb) / 2
            o += [B(lv, front - 0.012, min(ya, yb), front + 0.012, ym - dw / 2, 0.15, 2.0, "I_toilet_part"),
                  B(lv, front - 0.012, ym + dw / 2, front + 0.012, max(ya, yb), 0.15, 2.0, "I_toilet_part"),
                  B(lv, front - 0.01, ym - dw / 2, front + 0.01, ym + dw / 2, 0.15, 1.95, "I_toilet_door"),
                  B(lv, xa + 0.05, ym - 0.19, xa + 0.62, ym + 0.19, 0.0, 0.40, "I_porcelain", "변기")]
        return o

    if kind == "M":
        sd = 1.4; yf = far + dsgn * sd; sw = (x1 - x0) / stalls
        for i in range(stalls):
            xa = x0 + sw * i
            if i > 0: out.append(B(lv, xa - 0.012, min(far, yf), xa + 0.012, max(far, yf), 0.15, 2.0, "I_toilet_part"))
            out += stall(xa, xa + sw, far, yf, yf, "y")
        yy = yf + dsgn * 0.4
        for i in range(urinals):                                                                   # 소변기(서쪽 벽)
            y = yy + dsgn * (0.35 + i * 0.75)
            out.append(B(lv, x0 + 0.02, y - 0.2, x0 + 0.38, y + 0.2, 0.35, 1.05, "I_porcelain", "소변기"))
    else:
        dep = 1.3
        for i in range(stalls):
            ya = far + dsgn * 0.95 * i; yb = ya + dsgn * 0.95
            out.append(B(lv, x0, yb - 0.012, x0 + dep, yb + 0.012, 0.15, 2.0, "I_toilet_part"))
            out += stall(x0, x0 + dep, ya, yb, x0 + dep, "x")
    for i in range(sinks):                                                                         # 세면대(동쪽 벽, 문 가까이)
        y = door_y - dsgn * (0.9 + i * 0.7)
        out.append(B(lv, x1 - 0.5, y - 0.28, x1 - 0.02, y + 0.28, 0.72, 0.85, "I_porcelain", "세면대"))
        out.append(B(lv, x1 - 0.03, y - 0.25, x1 - 0.02, y + 0.25, 1.0, 1.6, "I_glass", "거울"))
    return out


def shelves(lv, x0, x1, y0, y1, h=2.1, tiers=5, mat="I_shelf"):
    """벽 선반 한 덩이(책장·교재 선반): 바닥판 + 선반 + 양 끝판(긴 쪽 따라)."""
    out = [B(lv, x0, y0, x1, y1, 0.0, 0.05, mat)]
    for k in range(1, tiers + 1): out.append(B(lv, x0, y0, x1, y1, h * k / tiers - 0.02, h * k / tiers, mat))
    if x1 - x0 > y1 - y0:
        for x in (x0, x1 - 0.02): out.append(B(lv, x, y0, x + 0.02, y1, 0.0, h, mat))
    else:
        for y in (y0, y1 - 0.02): out.append(B(lv, x0, y, x1, y + 0.02, 0.0, h, mat))
    return out


def hoken(lv, a, b, y0, y1):
    """保健室: 침대 2(커튼 칸막이), 책상, 세면대, 약장."""
    out = []
    for k, yy in enumerate((y0 + 0.2, y0 + 1.6)):
        out.append(B(lv, b - 2.05, yy, b - 0.1, yy + 0.95, 0.0, 0.55, "I_bed", "침대"))
        out.append(B(lv, b - 2.2, yy + 1.15, b - 0.1, yy + 1.17, 0.3, 2.0, "I_curtain", "커튼"))
    out.append(B(lv, b - 2.22, y0 + 0.1, b - 2.2, y0 + 2.9, 0.3, 2.0, "I_curtain"))
    out.append(B(lv, a + 0.5, y1 - 1.7, a + 1.7, y1 - 1.0, 0.0, 0.72, "I_desk", "保健 선생님 책상"))
    out.append(B(lv, a + 0.02, y0 + 0.3, a + 0.45, y0 + 1.5, 0.0, 1.8, "I_shelf", "약장"))
    out.append(B(lv, a + 0.02, y0 + 2.0, a + 0.5, y0 + 2.6, 0.72, 0.85, "I_porcelain", "세면대"))
    return out


def staff_island(lv, x0, ym, n=4, face="y"):
    """職員室 島型 책상: 2줄 × n 개(마주 봄), 책상 1.0 × 0.7, 의자는 바깥쪽. x0 = 섬 서쪽 끝, ym = 섬 가운데 y."""
    out = []
    for i in range(n):
        x = x0 + i * 1.0
        for s in (-1, 1):
            y0 = ym + (0 if s > 0 else -0.7); y1 = y0 + 0.7
            out.append(B(lv, x + 0.01, y0, x + 0.99, y1, 0.70, 0.73, "I_desk", "교사 책상" if i == 0 and s > 0 else None))
            out.append(B(lv, x + 0.55, y0 + 0.05, x + 0.97, y1 - 0.05, 0.0, 0.68, "I_metal"))                 # 서랍 칸
            out.append(B(lv, x + 0.03, y0 + 0.05, x + 0.06, y1 - 0.05, 0.0, 0.70, "I_metal"))
            cy = ym + s * 0.95
            out.append(B(lv, x + 0.3, cy - 0.22, x + 0.7, cy + 0.22, 0.42, 0.47, "I_chair"))
            out.append(B(lv, x + 0.3, cy + s * 0.22 - 0.02, x + 0.7, cy + s * 0.22 + 0.02, 0.47, 0.95, "I_chair"))
            out.append(B(lv, x + 0.47, cy - 0.04, x + 0.53, cy + 0.04, 0.0, 0.42, "I_metal"))
        out.append(B(lv, x + 0.05, ym - 0.02, x + 0.95, ym + 0.02, 0.73, 1.05, "I_cork"))                 # 섬 가운데 칸막이
    return out


def steel_lockers(lv, x0, x1, y0, y1, n, h=1.8, mat="I_locker"):
    """회색 철 사물함(운동부·교직원 탈의): 긴 쪽 따라 n 칸, 문 줄."""
    out = [B(lv, x0, y0, x1, y1, 0.0, h, mat, "철 사물함")]
    along_x = (x1 - x0) > (y1 - y0)
    for i in range(1, n):
        if along_x:
            x = x0 + (x1 - x0) * i / n; out.append(B(lv, x - 0.006, y0 - 0.006, x + 0.006, y1 + 0.006, 0.05, h - 0.03, "I_metal"))
        else:
            y = y0 + (y1 - y0) * i / n; out.append(B(lv, x0 - 0.006, y - 0.006, x1 + 0.006, y + 0.006, 0.05, h - 0.03, "I_metal"))
    return out


def sento_side(sgn, x_out, x_mid, y_dz0, y_dz1, y_ba0, y_ba1, door_x):
    """銭湯 한쪽(남탕 sgn=+1 = 동쪽 / 여탕 sgn=-1 = 서쪽). 일본 동네 목욕탕 관행:
    脱衣所 = 바깥 벽 따라 나무 열쇠 사물함(칸 33 cm × 3단) + 앞벽 쪽 사물함 + 가운데 긴 의자 + 칸막이 쪽 洗面台,
    浴室 = 바깥 벽·칸막이 벽 따라 カラン(수도·거울·작은 의자) + 가운데 등 맞댄 섬 カラン + 뒤 벽 따라 湯船(큰 탕 + 작은 탕)."""
    out = []; lo, hi = min(x_out, x_mid), max(x_out, x_mid)
    xin = x_out - sgn * 0.47                                                                       # 바깥 벽 사물함 앞면
    out += lockers(0, min(x_out, xin) + 0.02, max(x_out, xin) - 0.02, (y_dz0 + y_dz1) / 2 + 0.1, 1.98, tiers=3, w=0.33, h=0.55)
    a_, b_ = (x_mid + 0.65, door_x - 0.6) if sgn > 0 else (door_x + 0.6, x_mid - 0.65)
    if b_ - a_ > 0.6:                                                                                # 앞벽(로비 쪽) 사물함: 문과 番台 사이
        for i in range(int((b_ - a_) / 0.33)):
            x = a_ + i * 0.33
            out.append(B(0, x + 0.005, y_dz0 + 0.02, x + 0.325, y_dz0 + 0.47, 0.05, 1.7, "I_shelf"))
    cx = (lo + hi) / 2
    out.append(B(0, cx - 0.75, (y_dz0 + y_dz1) / 2 - 0.2, cx + 0.75, (y_dz0 + y_dz1) / 2 + 0.2, 0.0, 0.42, "I_desk", "긴 의자"))
    xm = x_mid + sgn * 0.02
    out.append(B(0, xm, y_dz1 - 1.2, xm + sgn * 0.5, y_dz1 - 0.1, 0.72, 0.85, "I_porcelain", "洗面台"))
    out.append(B(0, xm, y_dz1 - 1.15, xm + sgn * 0.03, y_dz1 - 0.15, 1.0, 1.7, "I_glass", "거울"))
    # 浴室
    tub0 = y_ba1 - 1.05
    out.append(B(0, lo + 0.05, tub0, hi - 0.05, y_ba1 - 0.02, 0.0, 0.6, "I_bath", "湯船(큰 탕·작은 탕)"))
    xs = lo + (hi - lo) * 0.62 if sgn > 0 else lo + (hi - lo) * 0.38
    out.append(B(0, xs - 0.06, tub0, xs + 0.06, y_ba1 - 0.02, 0.0, 0.66, "I_wall_tile", "탕 칸막이"))

    def karan(xw, face, y):
        o = [B(0, xw, y - 0.42, xw + face * 0.38, y + 0.42, 0.0, 0.55, "I_wall_tile", "カラン 받침")]
        o.append(B(0, xw, y - 0.3, xw + face * 0.03, y + 0.3, 0.9, 1.5, "I_glass", "거울"))
        for dy in (-0.15, 0.15): o.append(B(0, xw + face * 0.03, y + dy - 0.03, xw + face * 0.12, y + dy + 0.03, 0.6, 0.66, "I_metal"))
        sx = xw + face * 0.75
        o.append(B(0, sx - 0.14, y - 0.14, sx + 0.14, y + 0.14, 0.0, 0.22, "I_stool", "목욕 의자"))
        o.append(B(0, xw + face * 0.42, y + 0.18, xw + face * 0.6, y + 0.36, 0.55, 0.65, "I_basin", "대야"))
        return o
    ys = [y_ba0 + 0.55 + i * 0.9 for i in range(int((tub0 - 0.35 - y_ba0 - 0.55) / 0.9) + 1)]
    for y in ys:
        out += karan(x_out - sgn * 0.02, -sgn, y) + karan(x_mid + sgn * 0.02, sgn, y)
    ci = (lo + hi) / 2                                                                             # 가운데 섬(등 맞댄 カラン)
    out.append(B(0, ci - 0.4, ys[-1] - 0.42, ci + 0.4, ys[-1] + 0.42, 0.0, 0.55, "I_wall_tile", "가운데 カラン 섬(문 앞은 비움)"))
    out.append(B(0, ci - 0.03, ys[-1] - 0.42, ci + 0.03, ys[-1] + 0.42, 0.55, 1.55, "I_wall_tile"))
    return out
