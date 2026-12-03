# 버스·택시·주차·자전거(hero_shops.py 가 exec 로 읽음, 같은 전역 공유). 실존 회사·상표는 넣지 않음.
# 조사 요약(쇼와 50년대~헤이세이 초 지방 소도시):
#  - 노선버스는 옛 가도를 따라 다니다 역 앞 로터리에서 돌아 나감(로터리는 좌측통행이라 시계 방향). 정류장은 둥근 판(丸板)을
#    쇠기둥에 단 標柱 + 둥근 콘크리트 무게 받침(옮길 수 있는 것) + 時刻表 판, 큰 곳엔 지붕 있는 待合所와 긴 의자.
#  - 역 앞 로터리: 버스 のりば 하나, タクシーのりば(빈 차가 줄 서 기다림), 一般車 乗降場, 공중전화 부스.
#  - 주차: 역 북쪽 낮은 땅의 작은 コインパーキング(차 바퀴 밑 잠금판 フラップ, 정산기, 노란 요금판, 바퀴 멈춤 턱),
#    역 앞 좁은 땅엔 1층을 비워 2단 승강식 기계 주차(二段式 昇降)를 넣은 작은 3층 건물(月極).
#  - 자전거: 역 앞 지붕 있는 駐輪場(아래 칸 + 위 칸 2단 랙), 학교는 정문 안 긴 지붕 自転車置場(학년별 판).

TRANSIT_COLS = [(0.85, 0.85, 0.83), (0.2, 0.22, 0.25), (0.55, 0.08, 0.08), (0.75, 0.72, 0.62), (0.3, 0.38, 0.5),
                (0.9, 0.9, 0.9), (0.42, 0.45, 0.4), (0.62, 0.55, 0.45)]


def _block(P):
    """뒤에 놓는 전봇대·자전거 같은 잡소품이 이 자리를 피하게(in_bldg 에 넣음). 셀 경계 누락 방지를 위해 ±1.5 m 여유 등록."""
    P = [list(map(float, p)) for p in P]
    xs = [p[0] for p in P]; zs = [p[1] for p in P]
    for gx in range(int((min(xs) - 1.5) // 8), int((max(xs) + 1.5) // 8) + 1):
        for gz in range(int((min(zs) - 1.5) // 8), int((max(zs) + 1.5) // 8) + 1):
            BLDG.setdefault((gx, gz), []).append(P)


def _up(vs):
    """게임 좌표 네모가 위를 보게(블렌더로 옮겼을 때 법선 +Z)."""
    a, b, c = [Vector(G(v)) for v in vs[:3]]
    return vs if (b - a).cross(c - a).z > 0 else vs[::-1]


def ground_quad(P, m, col=(1, 1, 1), dy=0.035, step=2.0):
    """네 점 땅 조각(지형 높이를 따라 칸마다)."""
    P = [np.array(p, float) for p in P]
    nu = max(1, int(np.linalg.norm(P[1] - P[0]) / step)); nv = max(1, int(np.linalg.norm(P[3] - P[0]) / step))
    def at(i, j):
        a, b = i / nu, j / nv
        q = (P[0] * (1 - a) + P[1] * a) * (1 - b) + (P[3] * (1 - a) + P[2] * a) * b
        return (float(q[0]), hg(float(q[0]), float(q[1])) + dy, float(q[1]))
    for i in range(nu):
        for j in range(nv):
            prim(m, _up([at(i, j), at(i + 1, j), at(i + 1, j + 1), at(i, j + 1)]), [(0, 1, 2, 3)], col)


def gline(a, b, w=0.12, col=(0.95, 0.95, 0.92), dy=0.05):
    """땅 위 흰 줄(주차 칸 등)."""
    a = np.array(a, float); b = np.array(b, float); d = b - a; L = float(np.linalg.norm(d)); d /= L
    n = np.array([-d[1], d[0]]) * w / 2; k = max(1, int(L / 2))
    for i in range(k):
        p0 = a + d * L * i / k; p1 = a + d * L * (i + 1) / k
        vs = [p0 - n, p1 - n, p1 + n, p0 + n]
        prim("paint_metal", _up([(float(v[0]), hg(float(v[0]), float(v[1])) + dy, float(v[1])) for v in vs]), [(0, 1, 2, 3)], col)


def dsub(c, w, h, r, idx, k, n=4, col=(1, 1, 1)):
    """hero 아틀라스 한 칸을 n 등분한 k 번째(정사각 표지)."""
    cols, rows = ATLAS["hero"]; cx, cy = idx % cols, idx // cols
    u0 = (cx + k / n) / cols; u1 = (cx + (k + 1) / n) / cols; vt, vb = 1 - cy / rows, 1 - (cy + 1) / rows
    c = Vector(c)
    vs = [c + r @ Vector((x, y, 0)) for (x, y) in ((-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2))]
    prim("atlas_hero", vs, [(0, 1, 2, 3)], col, uvs=[[(u0, vb), (u1, vb), (u1, vt), (u0, vt)]])


def ddisc(c, rad, r, idx, k, n=4, seg=20):
    """둥근 판(아틀라스 정사각 안의 원을 그대로)."""
    cols, rows = ATLAS["hero"]; cx, cy = idx % cols, idx // cols
    u0 = (cx + k / n) / cols; u1 = (cx + (k + 1) / n) / cols; vt, vb = 1 - cy / rows, 1 - (cy + 1) / rows
    c = Vector(c); vs = []; uv = []
    for i in range(seg):
        a = 2 * math.pi * i / seg
        vs.append(c + r @ Vector((math.cos(a) * rad, math.sin(a) * rad, 0)))
        uv.append((u0 + (0.5 + 0.49 * math.cos(a)) * (u1 - u0), vb + (0.5 + 0.49 * math.sin(a)) * (vt - vb)))
    prim("atlas_hero", vs, [tuple(range(seg))], uvs=[uv])


def frust(F, m, y0, y1, w0, w1, o0, o1, col=(1, 1, 1)):
    """아래 (폭 w0, 앞뒤 o0) → 위 (폭 w1, 앞뒤 o1) 로 좁아지는 상자(차 지붕·버스 앞 유리)."""
    vs = []
    for i in range(8):
        sx = 1 if i & 1 else -1; top = bool(i & 2); sz = 1 if i & 4 else 0
        w = w1 if top else w0; oo = (o1 if top else o0)[sz]
        vs.append(Vector(F.P(sx * w / 2, y1 if top else y0, oo)))
    prim(m, vs, BOXF, col)


def _wheel(F, u, o, y, rad, side, wd=0.2):
    p = F.P(u - side * wd, y + rad, o)
    cyl("plastic", p, (F.t[0] * side, 0, F.t[1] * side), wd, rad, n=12, col=(0.08, 0.08, 0.08))
    q = F.P(u + side * 0.005, y + rad, o)
    cyl("metal_light", q, (F.t[0] * side, 0, F.t[1] * side), 0.01, rad * 0.55, n=10, col=(0.75, 0.75, 0.75))


# ------------------------------------------------------------------ 차
def car(x, z, hx, hz, kind="sedan", col=None, taxi=False, seed=0):
    """지어낸 1980~90년대 일본 차 모양(상표 없음). (x,z) 바닥 가운데, (hx,hz) 앞 방향."""
    rr = random.Random(seed)
    col = col or rr.choice(TRANSIT_COLS)
    F = mkface((x, z), (hx, hz), 1.0); y = hg(x, z)
    W, L, Rw = {"sedan": (1.69, 4.6, 0.3), "kei": (1.4, 3.3, 0.27), "van": (1.69, 4.3, 0.3)}[kind]
    for su in (-1, 1):
        for so in (-1, 1):
            _wheel(F, su * (W / 2 - 0.05), so * (L / 2 - (0.85 if kind != "kei" else 0.55)), y, Rw, su)
    GL = (1.0, 1.0, 1.0)
    if kind == "sedan":
        fb(F, "car_paint", 0, y + 0.62, 0, W, 0.6, L, col)                                          # 몸통
        fb(F, "car_paint", 0, y + 0.94, 0.15, W - 0.04, 0.06, L - 0.3, col)                         # 허리선 위 덮개
        frust(F, "glass", y + 0.95, y + 1.38, W - 0.08, W - 0.26, (-1.35, 0.75), (-0.95, 0.2), GL)  # 유리 칸
        fb(F, "car_paint", 0, y + 1.39, -0.38, W - 0.24, 0.04, 1.2, col)                            # 지붕
        for su in (-1, 1):                                                                            # 기둥(B 필러)
            fb(F, "car_paint", su * (W / 2 - 0.1), y + 1.17, -0.38, 0.05, 0.42, 0.12, col)
    elif kind == "kei":
        fb(F, "car_paint", 0, y + 0.6, 0, W, 0.56, L, col)
        frust(F, "glass", y + 0.88, y + 1.5, W - 0.06, W - 0.14, (-1.6, 0.85), (-1.55, 0.3), GL)
        fb(F, "car_paint", 0, y + 1.51, -0.62, W - 0.12, 0.04, 1.9, col)
        for su in (-1, 1): fb(F, "car_paint", su * (W / 2 - 0.05), y + 1.2, -0.3, 0.05, 0.6, 0.1, col)
    else:   # 라이트밴: 뒤까지 긴 유리 칸
        fb(F, "car_paint", 0, y + 0.62, 0, W, 0.6, L, col)
        frust(F, "glass", y + 0.92, y + 1.72, W - 0.06, W - 0.12, (-2.1, 0.9), (-2.1, 0.25), GL)
        fb(F, "car_paint", 0, y + 1.73, -0.92, W - 0.1, 0.04, 2.35, col)
        fb(F, "car_paint", 0, y + 1.32, -2.12, W - 0.08, 0.8, 0.04, col)                             # 뒷문 아래판
        for su in (-1, 1): fb(F, "car_paint", su * (W / 2 - 0.05), y + 1.32, -0.55, 0.05, 0.8, 0.1, col)
    for so in (-1, 1):                                                                                # 범퍼·등
        fb(F, "metal_light", 0, y + 0.45, so * (L / 2 + 0.03), W + 0.02, 0.12, 0.08, (0.7, 0.7, 0.7))
        for su in (-1, 1):
            if so > 0: fb(F, "lamp", su * (W / 2 - 0.25), y + 0.7, L / 2 + 0.005, 0.3, 0.14, 0.02, (0.95, 0.93, 0.85))
            else: fb(F, "plastic", su * (W / 2 - 0.22), y + 0.72, -L / 2 - 0.005, 0.3, 0.16, 0.02, (0.7, 0.08, 0.06))
    fb(F, "metal_dark", 0, y + 0.7, L / 2 + 0.006, W - 0.75, 0.14, 0.02)                              # 앞 그릴
    for su in (-1, 1):                                                                                # 펜더 미러(1990년대 초까지 · 택시는 그 뒤로도)
        mo = L / 2 - (0.6 if kind == "sedan" else 0.35)
        cyl("metal_dark", F.P(su * (W / 2 - 0.2), y + 0.92, mo), (0, 1, 0), 0.16, 0.012, n=4)
        fb(F, "metal_dark", su * (W / 2 - 0.2), y + 1.1, mo, 0.07, 0.09, 0.03)
    if taxi:
        fb(F, "car_paint", 0, y + 1.42, -0.2, 0.42, 0.04, 0.2, (0.2, 0.2, 0.2))
        fb(F, "lamp", 0, y + 1.55, -0.2, 0.4, 0.22, 0.16, (1.0, 0.9, 0.5))                           # 지붕 등(行灯)
        for so in (-1, 1): dsub(F.P(0, y + 1.55, -0.2 + so * 0.081), 0.38, 0.2, rot(F.yaw + (0 if so > 0 else math.pi)), 9, 2)
        dsub(F.P(0.45, y + 1.08, 0.56), 0.26, 0.13, rot(F.yaw), 9, 3)                                 # 앞 유리 안 '空車'
    hcol(F, -W / 2, W / 2, -L / 2, L / 2, y - 0.3, y + 1.45)


def bus(x, z, hx, hz):
    """중형 노선버스(9 m). 크림 몸통 + 빨간 띠, 왼쪽(+u)에 앞문·가운데 문, 앞 위 행선판."""
    F = mkface((x, z), (hx, hz), 1.0); y = hg(x, z) + 0.22
    W, L = 2.3, 9.0; CR = (0.92, 0.9, 0.82); ST = (0.7, 0.12, 0.1); GL = (1.0, 1.0, 1.0)
    for su in (-1, 1):
        for so in (-1.4, 2.9):
            _wheel(F, su * (W / 2 - 0.08), so, y, 0.48, su, 0.28)
    fb(F, "car_paint", 0, y + 0.8, 0, W, 0.9, L, CR)                                               # 아래 몸통
    fb(F, "car_paint", 0, y + 1.18, 0, W + 0.01, 0.16, L + 0.01, ST)                               # 띠
    fb(F, "glass", 0, y + 1.8, 0, W - 0.02, 1.0, L - 0.02, GL)                                     # 창 띠
    fb(F, "car_paint", 0, y + 2.6, 0, W, 0.6, L, CR)                                               # 지붕 쪽
    fb(F, "car_paint", 0, y + 2.93, -0.3, W - 0.3, 0.06, L - 1.0, (0.82, 0.8, 0.74))               # 지붕 위
    n_ = 8
    for i in range(n_ + 1):                                                                          # 창 기둥
        oo = -L / 2 + 0.25 + i * (L - 1.6) / n_
        for su in (-1, 1): fb(F, "car_paint", su * (W / 2 + 0.005), y + 1.8, oo, 0.02, 1.0, 0.1, CR)
    for oo, dw in ((L / 2 - 0.75, 0.9), (-0.2, 1.1)):                                                # 문(왼쪽)
        fb(F, "plastic", W / 2 + 0.012, y + 1.35, oo, 0.02, 2.0, dw, (0.2, 0.24, 0.27))
        fb(F, "metal_light", W / 2 + 0.02, y + 1.35, oo, 0.02, 2.0, 0.04, (0.7, 0.7, 0.7))
    fb(F, "car_paint", 0, y + 0.55, L / 2 + 0.02, W, 0.35, 0.06, (0.75, 0.74, 0.7))                # 앞 범퍼
    fb(F, "glass", 0, y + 1.75, L / 2 + 0.012, W - 0.12, 1.15, 0.02, GL)                           # 앞 유리
    fb(F, "car_paint", 0, y + 1.75, L / 2 + 0.02, 0.06, 1.15, 0.02, CR)
    decal("hero", F.P(0, y + 2.6, L / 2 + 0.03), 1.5, 0.36, rot(F.yaw), 15)                          # 행선판
    decal("hero", F.P(W / 2 + 0.03, y + 2.55, L / 2 - 1.6), 1.0, 0.24, rot(F.yaw + math.pi / 2), 15)
    for su in (-1, 1):
        fb(F, "lamp", su * (W / 2 - 0.3), y + 0.85, L / 2 + 0.015, 0.3, 0.18, 0.02, (0.95, 0.93, 0.85))
        fb(F, "plastic", su * (W / 2 - 0.25), y + 1.0, -L / 2 - 0.01, 0.2, 0.4, 0.02, (0.7, 0.08, 0.06))
        cyl("metal_dark", F.P(su * (W / 2 + 0.25), y + 2.2, L / 2 + 0.25), (0, -1, 0), 0.35, 0.02, n=4)   # 큰 거울 팔
        fb(F, "metal_dark", su * (W / 2 + 0.25), y + 1.75, L / 2 + 0.25, 0.18, 0.3, 0.04)
    hcol(F, -W / 2, W / 2, -L / 2, L / 2, y - 0.3, y + 3.0)


def bike_lite(p, yawv, col):
    """줄 지어 세우는 자전거(가벼운 것): 바퀴 테 10토막, 살 없음."""
    r = rot(yawv); P = Vector(p)
    def W_(x, y): return P + r @ Vector((x, y, 0))
    for xw in (-0.52, 0.52):
        C = W_(xw, 0.33); K = 10
        for i in range(K):
            a0, a1 = 2 * math.pi * i / K, 2 * math.pi * (i + 1) / K
            A_ = C + r @ Vector((math.cos(a0) * 0.31, math.sin(a0) * 0.31, 0)); B_ = C + r @ Vector((math.cos(a1) * 0.31, math.sin(a1) * 0.31, 0))
            cyl("metal_fine_dark", A_, B_ - A_, (B_ - A_).length + 0.004, 0.02, n=3, col=(0.1, 0.1, 0.1), caps=False)
    for (a, b) in (((-0.52, 0.33), (0.0, 0.33)), ((0.0, 0.33), (0.45, 0.85)), ((-0.15, 0.85), (0.45, 0.85)), ((-0.52, 0.33), (-0.15, 0.85)),
                   ((0.0, 0.33), (-0.18, 0.92)), ((0.52, 0.33), (0.42, 0.95))):
        A_, B_ = W_(*a), W_(*b); cyl("metal_fine", A_, B_ - A_, (B_ - A_).length, 0.018, n=4, col=col, caps=False)
    box("metal_fine_dark", W_(-0.2, 0.95), (0.25, 0.05, 0.1), r)
    cyl("metal_fine_dark", W_(0.42, 0.97) - r @ Vector((0, 0, 0.25)), r @ Vector((0, 0, 1)), 0.5, 0.015, n=4)
    if R.random() < 0.6: box("metal_fine_dark", W_(0.62, 0.85), (0.3, 0.2, 0.28), r, (2.6, 2.4, 2.6))


BIKE_COLS = [(0.85, 0.85, 0.85), (0.15, 0.15, 0.15), (0.6, 0.1, 0.1), (0.15, 0.25, 0.5), (0.85, 0.85, 0.85), (0.3, 0.45, 0.3), (0.9, 0.9, 0.85)]


# ------------------------------------------------------------------ 정류장 소품
def bus_pole(x, z, nx, nz, k, timetable=True):
    """標柱: 둥근 콘크리트 받침 + 쇠기둥 + 둥근 판(앞뒤) + 時刻表. (nx,nz) = 판이 보는 쪽(길)."""
    y = hg(x, z); F = mkface((x, z), (nx, nz), 1.0)
    cyl("concrete", (x, y - 0.05, z), (0, 1, 0), 0.2, 0.34, 0.3, n=14, col=(0.72, 0.71, 0.68))
    cyl("paint_metal", (x, y + 0.15, z), (0, 1, 0), 2.3, 0.032, n=8, col=(0.92, 0.92, 0.9))
    for s in (1, -1):
        ddisc(F.P(0, y + 2.2, 0.05 * s), 0.3, rot(F.yaw + (0 if s > 0 else math.pi)), 8, k)
    cyl("paint_metal", F.P(0, y + 2.2, -0.04), (F.n[0], 0, F.n[1]), 0.08, 0.31, n=20, col=(0.85, 0.85, 0.85))
    if timetable:
        fb(F, "paint_metal", 0, y + 1.35, 0.05, 0.42, 0.52, 0.04, (0.9, 0.9, 0.88))
        dsub(F.P(0, y + 1.33, 0.072), 0.38, 0.38, rot(F.yaw), 9, 0)
    hcol(F, -0.34, 0.34, -0.34, 0.34, y - 0.3, y + 0.2)
    hcol(F, -0.05, 0.05, -0.05, 0.05, y, y + 2.4)
    print(f"[transit] pole {k} {x:.1f},{z:.1f}")


def shelter(F, u, o, L=4.5, D=1.5, H=2.4, bench=True, light=True):
    """待合所: 뒤판(아래 쇠판 + 위 젖빛 판) + 기둥 + 앞으로 기운 지붕(폴리카보네이트) + 긴 의자. F.n 이 길 쪽."""
    y = min(hg(*F.P(u + a, 0, o + b)[0::2]) for a in (-L / 2, L / 2) for b in (-D, 0))
    fb(F, "concrete", u, y + 0.05, o - D / 2, L + 0.2, 0.12, D + 0.2, (0.75, 0.74, 0.7))                # 바닥 턱
    for su in (-1, 1):
        for oo in (-D + 0.08, -0.08):
            fb(F, "paint_metal", u + su * (L / 2 - 0.06), y + H / 2 + 0.05, o + oo, 0.08, H, 0.08, (0.6, 0.62, 0.6))
    fb(F, "paint_metal", u, y + 0.6, o - D + 0.05, L - 0.1, 0.9, 0.03, (0.62, 0.64, 0.62))                # 뒤 아래판
    fb(F, "polycarb", u, y + 1.6, o - D + 0.05, L - 0.1, 1.1, 0.02, (0.9, 0.92, 0.92))                     # 뒤 위판
    for su in (-1, 1): fb(F, "polycarb", u + su * (L / 2 - 0.05), y + 1.5, o - D / 2, 0.02, 1.4, D - 0.2, (0.9, 0.92, 0.92))
    fb(F, "polycarb", u, y + H + 0.12, o - D / 2 + 0.1, L + 0.3, 0.03, D + 0.5, (0.92, 0.94, 0.95), rx=-0.12)
    fb(F, "paint_metal", u, y + H + 0.05, o - D / 2 + 0.1, L + 0.3, 0.1, 0.06, (0.6, 0.62, 0.6))
    if bench:
        fb(F, "wood", u, y + 0.45, o - D + 0.4, L - 0.6, 0.05, 0.4, (0.55, 0.42, 0.3))
        for su in (-1, 0, 1): fb(F, "paint_metal", u + su * (L / 2 - 0.5), y + 0.22, o - D + 0.4, 0.05, 0.44, 0.35, (0.5, 0.5, 0.5))
        hcol(F, u - L / 2 + 0.3, u + L / 2 - 0.3, o - D + 0.2, o - D + 0.6, y - 0.2, y + 0.48)
    if light:
        fb(F, "lamp", u, y + H - 0.02, o - D / 2, 1.2, 0.05, 0.12, (1.0, 1.0, 0.95))
        q = F.P(u, y + H - 0.2, o - D / 2); HERO_LIGHTS.append(dict(pos=[q[0], q[1], q[2]], color="#f0f4ff", range=4.5, energy=0.6, shadow=False))
    hcol(F, u - L / 2, u + L / 2, o - D - 0.05, o - D + 0.1, y - 0.2, y + H)
    for su in (-1, 1): hcol(F, u + su * L / 2 - 0.05, u + su * L / 2 + 0.05, o - D, o, y - 0.2, y + H)
    _block([F.P(u + a, 0, o + b)[0::2] for a, b in ((-L / 2, -D), (L / 2, -D), (L / 2, 0.2), (-L / 2, 0.2))])


def sign_board(x, z, nx, nz, idx, h=2.3, w=1.3, two=True):
    """쇠기둥 둘 + 가로 판(앞뒤)."""
    y = hg(x, z); F = mkface((x, z), (nx, nz), 1.0); bh = w / 4; print(f"[transit] board {idx} {x:.1f},{z:.1f}")
    for su in (-1, 1): cyl("paint_metal", F.P(su * (w / 2 - 0.08), y, 0), (0, 1, 0), h + bh / 2, 0.03, n=8, col=(0.85, 0.85, 0.83))
    fb(F, "paint_metal", 0, y + h, 0, w + 0.04, bh + 0.04, 0.04, (0.85, 0.85, 0.83))
    decal("hero", F.P(0, y + h, 0.022), w, bh, rot(F.yaw), idx)
    if two: decal("hero", F.P(0, y + h, -0.022), w, bh, rot(F.yaw + math.pi), idx)
    for su in (-1, 1): hcol(F, su * (w / 2 - 0.08) - 0.05, su * (w / 2 - 0.08) + 0.05, -0.05, 0.05, y, y + h)


def phone_booth(x, z, nx, nz):
    """공중전화 부스: 회색 틀 유리 상자, 지붕 위 '公衆電話' 판, 안에 전화기."""
    y = hg(x, z); F = mkface((x, z), (nx, nz), 1.0); S_ = 0.9; H = 2.2; print(f"[transit] phone {x:.1f},{z:.1f}")
    fb(F, "concrete", 0, y + 0.05, -S_ / 2, S_ + 0.1, 0.1, S_ + 0.1, (0.7, 0.7, 0.68))
    for su in (-1, 1):
        for oo in (0, -S_):
            fb(F, "paint_metal", su * S_ / 2, y + H / 2, oo, 0.06, H, 0.06, (0.55, 0.57, 0.56))
    for (u, oo, sx, sz) in ((0, -S_, S_, 0.02), (-S_ / 2, -S_ / 2, 0.02, S_), (S_ / 2, -S_ / 2, 0.02, S_), (0.2, 0, S_ * 0.55, 0.02)):
        fb(F, "polycarb", u, y + 1.15, oo, sx, 1.7, sz, (0.85, 0.9, 0.9))
    fb(F, "paint_metal", 0, y + H + 0.05, -S_ / 2, S_ + 0.12, 0.1, S_ + 0.12, (0.55, 0.57, 0.56))
    fb(F, "lamp", 0, y + H + 0.22, -S_ / 2, S_ - 0.1, 0.24, 0.1, (1.0, 1.0, 0.95))
    for s in (1, -1): decal("hero", F.P(0, y + H + 0.22, -S_ / 2 + 0.052 * s), S_ - 0.12, (S_ - 0.12) / 4, rot(F.yaw + (0 if s > 0 else math.pi)), 19)
    fb(F, "plastic", 0, y + 1.2, -S_ + 0.12, 0.26, 0.3, 0.18, (0.25, 0.55, 0.35))                       # 전화기
    fb(F, "metal_dark", 0, y + 0.95, -S_ + 0.15, 0.5, 0.03, 0.3)
    HERO_LIGHTS.append(dict(pos=list(F.P(0, y + H - 0.1, -S_ / 2)), color="#f4f8ff", range=3.0, energy=0.4, shadow=False))
    for (a, b, c, d_) in ((-S_ / 2, S_ / 2, -S_ - 0.03, -S_ + 0.03), (-S_ / 2 - 0.03, -S_ / 2 + 0.03, -S_, 0), (S_ / 2 - 0.03, S_ / 2 + 0.03, -S_, 0)):
        hcol(F, a, b, c, d_, y - 0.2, y + H)
    _block([F.P(a, 0, b)[0::2] for a, b in ((-0.6, -1.0), (0.6, -1.0), (0.6, 0.1), (-0.6, 0.1))])


# ------------------------------------------------------------------ 가도 정류장 자리 찾기
def _kaido_spot(tx, side, want=2.0):
    """가도 중심선에서 x≈tx, 쪽 side(+1 = 진행 방향 +x 의 왼쪽=북) 길가 빈 자리. 반환 (x, z, 길 쪽 법선)."""
    best = None
    for r in D["roads"]:
        if r["kind"] not in ("kaido",) and "旧街道" not in (r.get("name") or "") and r.get("name") != "宿場": continue
        P = np.array(r["pts"], float)[:, :2]
        for a, b in zip(P[:-1], P[1:]):
            if not (min(a[0], b[0]) - 17 <= tx <= max(a[0], b[0]) + 17): continue
            e = b - a; L = float(np.linalg.norm(e)); t = e / L
            if t[0] < 0: t = -t
            nn = np.array([t[1], -t[0]]) * side      # +x 로 갈 때 왼쪽(북 = -z)이 side=+1
            for dx in (0, 1.5, -1.5, 3, -3, 4.5, -4.5, 6, -6, 8, -8, 10, -10, 12, -12, 14, -14, 16, -16):
                s_ = (tx + dx - a[0]) / (t[0] if abs(t[0]) > 1e-3 else 1e-3)
                if s_ < 0 or s_ > L * 1.02: continue
                c = a + t * s_
                for off in (r["w"] / 2 + 0.7, r["w"] / 2 + 1.0):
                    q = c + nn * off
                    if in_bldg(q[0], q[1], 0.9) or road_dist(q[0], q[1]) < 0.25 or in_gap(q[0], q[1], 0.8): continue
                    if abs(hg(q[0], q[1]) - hg(c[0], c[1])) > 0.5: continue
                    cand = (abs(dx), float(q[0]), float(q[1]), (-float(nn[0]), -float(nn[1])))
                    if best is None or cand[0] < best[0]: best = cand
                    break
    if best is None: print("[transit] no kaido spot", tx, side); return None
    return best[1:]


# ------------------------------------------------------------------ 구역별
def rotary_dress(roads):
    rot_ = [r for r in roads if r.get("name") == "駅前ロータリー" and len(r["pts"]) > 10]
    if not rot_: print("[transit] no rotary"); return
    P = np.array(rot_[0]["pts"], float)[:, :2]; RCx, RCz = P[:, 0].mean(), P[:, 1].mean()
    rx = (P[:, 0].max() - P[:, 0].min()) / 2; rz = (P[:, 1].max() - P[:, 1].min()) / 2; hw = rot_[0]["w"] / 2
    print(f"[transit] rotary c=({RCx:.1f},{RCz:.1f}) r=({rx:.1f},{rz:.1f})")
    # 남쪽 길가(바깥 가장자리 + 0.3 ~) : 버스 のりば 待合所 + 標柱 + 案内판, 서쪽 끝 공중전화
    zs = RCz + rz + hw                       # 남쪽 바깥 가장자리 z
    Fs = mkface((RCx, zs), (0.0, -1.0), 1.0)  # 길(북) 쪽을 봄, u+ = 서(-x)… mkface 축: t = (cos yaw, -sin yaw)
    def sx(u): return Fs.P(u, 0, 0)[0]
    shelter(Fs, -0.5, -0.35, L=4.6, D=1.5)
    q = Fs.P(-3.4, 0, -0.45); bus_pole(q[0], q[2], 0.0, -1.0, 0)
    q = Fs.P(-3.4, 0, -1.25); sign_board(q[0], q[2], 0.0, -1.0, 18, h=2.5, w=1.4)
    def ring_spot(degs, off, pad):
        for dg in degs:
            a = math.radians(dg); ca, sa = math.cos(a), math.sin(a)
            x_, z_ = RCx + rx * ca, RCz + rz * sa
            nx_, nz_ = ca / rx, sa / rz; k_ = math.hypot(nx_, nz_); nx_, nz_ = nx_ / k_, nz_ / k_
            x_, z_ = x_ + nx_ * (hw + off), z_ + nz_ * (hw + off)
            if not in_bldg(x_, z_, pad) and road_dist(x_, z_) > 0.05 and abs(hg(x_, z_) - hg(RCx, RCz)) < 0.6:
                return x_, z_, -nx_, -nz_
        print("[transit] ring spot none", degs[:2]); return None
    sp = ring_spot([120, 130, 140, 150, 110, 160, 200, 210], 1.0, 0.7)       # 남서 → 서
    if sp: phone_booth(*sp)
    # 버스 전용 정차 구획(バス専用): 남쪽 호 바깥쪽 공식 정차 구역 + 표지
    bz = RCz + rz * math.sqrt(1 - (3.0 / rx) ** 2) + 0.15
    bx0, bx1 = RCx - 6.0, RCx + 5.0
    bz0, bz1 = bz - 1.55, bz + 1.55
    for a_, b_ in (((bx0, bz0), (bx1, bz0)), ((bx0, bz1), (bx1, bz1)), ((bx0, bz0), (bx0, bz1)), ((bx1, bz0), (bx1, bz1))):
        gline(a_, b_, w=0.16, col=(0.95, 0.82, 0.18), dy=0.275)
    _block([(bx0 - 0.5, bz0 - 0.5), (bx1 + 0.5, bz0 - 0.5), (bx1 + 0.5, bz1 + 0.5), (bx0 - 0.5, bz1 + 0.5)])
    # バス専用 파란 표지판(대합소 서쪽 기둥 옆)
    qbp = Fs.P(3.1, 0, -0.45); ybp = hg(qbp[0], qbp[2])
    cyl("paint_metal", (qbp[0], ybp, qbp[2]), (0, 1, 0), 2.5, 0.032, n=8, col=(0.82, 0.83, 0.82))
    dsub((qbp[0], ybp + 2.25, qbp[2] - 0.045), 0.50, 0.50, rot(Fs.yaw), 40, 3)
    dsub((qbp[0], ybp + 2.25, qbp[2] + 0.045), 0.50, 0.50, rot(Fs.yaw + math.pi), 40, 3)
    bus(RCx - 0.5, bz, -1.0, 0.0)
    # 택시 のりば 표지 + 빈 승하차 구획선(차로에 정차 차량 없음)
    ex, ez = RCx + rx * 0.8, RCz + rz * 0.6 + hw + 0.5
    if not in_bldg(ex, ez, 0.4) and road_dist(ex, ez) > 0.1: sign_board(ex, ez, -0.55, -0.83, 10, h=2.4, w=1.3)
    else:
        print("[transit] taxi sign alt"); ex, ez = RCx + 6.0, zs + 0.35; sign_board(ex, ez, 0.0, -1.0, 10, h=2.4, w=1.3)
    eat = [r for r in roads if r.get("name") == "駅前東通り"]
    if eat:
        A = np.array(eat[0]["pts"], float)[:, :2]; a, b = A[0], A[1]; t = (b - a) / np.linalg.norm(b - a)
        nw = np.array([t[1], -t[0]])
        if nw[0] > 0: nw = -nw
        p_a = a + t * 3.5 + nw * (eat[0]["w"] / 2 - 0.25)
        p_b = a + t * 12.5 + nw * (eat[0]["w"] / 2 - 0.25)
        p_c = a + t * 12.5 + nw * (eat[0]["w"] / 2 - 2.15)
        p_d = a + t * 3.5 + nw * (eat[0]["w"] / 2 - 2.15)
        for u_, v_ in ((p_a, p_b), (p_b, p_c), (p_c, p_d), (p_d, p_a)):
            gline(u_, v_, w=0.12, col=(0.94, 0.94, 0.90), dy=0.275)
    # 一般車 乗降場: 북쪽 광장 쪽 바깥 가장자리 표지 + 빈 승하차 구획선(차로 비움)
    sp = ring_spot([250, 240, 260, 230, 270, 280, 220, 290, 300, 310, 320, 330], 0.5, 0.4)               # 북쪽(광장·역 쪽)
    if sp: sign_board(sp[0], sp[1], sp[2], sp[3], 17, h=2.3, w=1.3)
    nx0, nx1 = RCx + 1.5, RCx + 8.5; nz0, nz1 = RCz - rz - 1.1, RCz - rz + 0.9
    for a_, b_ in (((nx0, nz0), (nx1, nz0)), ((nx0, nz1), (nx1, nz1)), ((nx0, nz0), (nx0, nz1)), ((nx1, nz0), (nx1, nz1))):
        gline(a_, b_, w=0.12, col=(0.94, 0.94, 0.90), dy=0.275)


def kaido_stops():
    """노선: 西 → 宿場 → 枡形 → 東 → 駅前東通り → 로터리. 상·하행 판이 길 양쪽에."""
    for tx, side, k, roof in ((8.0, -1, 1, True), (15.5, 1, 1, False), (-40.0, -1, 2, False), (-36.0, 1, 2, False), (110.0, 1, 3, True), (104.0, -1, 3, False)):
        s = _kaido_spot(tx, side)
        if not s: continue
        x, z, (nx, nz) = s
        if roof:
            F = mkface((x, z), (nx, nz), 1.0)
            ok = all(not in_bldg(*F.P(a, 0, b)[0::2]) for a in (-2.3, 2.3) for b in (-1.7, 0))
            if ok:
                shelter(F, 0, 0.1, L=3.6, D=1.4, light=True); q = F.P(2.4, 0, -0.1); bus_pole(q[0], q[2], nx, nz, k)
                continue
            print("[transit] shelter skip", tx)
        bus_pole(x, z, nx, nz, k)
        F = mkface((x, z), (nx, nz), 1.0); q = F.P(1.3, 0, -0.4)
        if not in_bldg(q[0], q[2], 0.5): _bench(mkface((q[0], q[2]), (nx, nz), 1.0), 0, 0)


def _lot(P, front):
    """네 점 땅 + 앞 변 번호 → (앞면 Face, 폭 L, 깊이 Dp). Face.P(u, y, o): o<0 이 땅 안."""
    P = [np.array(p, float) for p in P]; a, b = P[front], P[(front + 1) % 4]
    c = (a + b) / 2; t = (b - a) / np.linalg.norm(b - a); cen = sum(P) / 4
    n = np.array([t[1], -t[0]])
    if np.dot(n, c - cen) < 0: n = -n
    Dp = float(np.linalg.norm(P[(front + 2) % 4] - b))
    F = mkface((float(c[0]), float(c[1])), (float(n[0]), float(n[1])), float(np.linalg.norm(b - a)))
    return F, float(np.linalg.norm(b - a)), Dp


def coin_parking():
    P = [[112.5, -122.4], [102.7, -117.2], [99.8, -122.6], [109.6, -127.8]]
    F, L, Dp = _lot(P, 0)            # 앞 = 0 변(북동), 차는 이 변 쪽으로 코를 둠. 통로는 2 변 쪽 + 바깥 3 m(길까지)
    EXT = 3.2
    ground_quad([F.P(-L / 2, 0, 0)[0::2], F.P(L / 2, 0, 0)[0::2], F.P(L / 2, 0, -Dp - EXT)[0::2], F.P(-L / 2, 0, -Dp - EXT)[0::2]], "asphalt_old")
    n_ = 4; sw = 2.5; u0 = -n_ * sw / 2
    for i in range(n_ + 1): gline(F.P(u0 + i * sw, 0, -0.2)[0::2], F.P(u0 + i * sw, 0, -5.0)[0::2])
    gline(F.P(u0, 0, -0.2)[0::2], F.P(-u0, 0, -0.2)[0::2])
    for i in range(n_):
        u = u0 + (i + 0.5) * sw; y = hg(*F.P(u, 0, -1.0)[0::2])
        fb(F, "concrete", u, y + 0.07, -0.9, 1.6, 0.12, 0.16, (0.8, 0.79, 0.75))                      # 바퀴 멈춤
        fb(F, "metal_dark", u, y + 0.06, -2.9, 0.45, 0.1, 0.9, (0.3, 0.3, 0.32))                          # 잠금판(フラップ)
        fb(F, "paint_metal", u, y + 0.13, -2.55, 0.42, 0.04, 0.12, (0.9, 0.75, 0.1))
        if i in (0, 1, 3):
            car(*F.P(u, 0, -2.7)[0::2], F.n[0], F.n[1], ("sedan", "kei", "van", "sedan")[i], seed=70 + i)
    # 정산기 + 요금판(노란) + P 기둥, 통로 입구(서쪽 끝)
    q = F.P(-L / 2 + 0.5, 0, -5.6); y = hg(q[0], q[2])
    Fm = mkface((q[0], q[2]), (-F.n[0], -F.n[1]), 1.0)
    fb(Fm, "paint_metal", 0, y + 0.7, -0.18, 0.55, 1.4, 0.36, (0.86, 0.86, 0.84))
    fb(Fm, "plastic", 0, y + 1.05, 0.005, 0.35, 0.3, 0.02, (0.15, 0.2, 0.22))
    fb(Fm, "metal_dark", 0.12, y + 0.75, 0.01, 0.12, 0.06, 0.02)
    hcol(Fm, -0.3, 0.3, -0.4, 0.02, y - 0.2, y + 1.4)
    q = F.P(-L / 2 - 0.3, 0, -Dp - EXT + 0.5); y = hg(q[0], q[2])
    cyl("paint_metal", (q[0], y, q[2]), (0, 1, 0), 3.2, 0.05, n=8, col=(0.85, 0.85, 0.83))
    Fp = mkface((q[0], q[2]), (-F.t[0], -F.t[1]), 1.0)
    for s in (1, -1):
        dsub(Fp.P(0, y + 3.0, 0.06 * s), 0.6, 0.6, rot(Fp.yaw + (0 if s > 0 else math.pi)), 9, 1)
        decal("hero", Fp.P(0, y + 2.4, 0.06 * s), 1.2, 0.3, rot(Fp.yaw + (0 if s > 0 else math.pi)), 12)
    fb(Fp, "paint_metal", 0, y + 2.7, 0, 1.24, 1.0, 0.1, (0.85, 0.85, 0.83))
    hcol(Fp, -0.06, 0.06, -0.06, 0.06, y, y + 3.2)
    HERO_LIGHTS.append(dict(pos=list(F.P(0, y + 3.5, -Dp)), color="#f0f4ff", range=9.0, energy=0.5, shadow=False))
    cyl("metal_light", F.P(L / 2 - 0.3, y, -Dp + 0.3), (0, 1, 0), 4.0, 0.06, n=8)               # 조명 기둥
    fb(F, "lamp", L / 2 - 0.8, y + 3.9, -Dp + 0.3, 0.6, 0.08, 0.2)
    _block([F.P(a, 0, b)[0::2] for a, b in ((-L / 2 - 0.5, 0), (L / 2, 0), (L / 2, -Dp - EXT), (-L / 2 - 0.5, -Dp - EXT))])
    print("[transit] coin parking", F.c, round(L, 1), round(Dp, 1))


def lift_parking_bldg():
    """역 앞 좁은 땅(아케이드 뒷길 쪽): 1층을 비운 3층 건물 + 2단 승강식 기계 주차 3칸(月極)."""
    P = [[107.8, -27.5], [103.8, -18.7], [97.2, -21.7], [101.2, -30.4]]
    F, L, Dp = _lot(P, 2)            # 앞 = 2 변(서, 뒷길)
    L -= 0.4; Dp -= 0.3
    y0 = min(hg(*F.P(a, 0, b)[0::2]) for a in (-L / 2, L / 2) for b in (0, -Dp)); yb = y0 + 0.12
    H1, H2 = 4.0, 2.85; yt = yb + H1 + 2 * H2
    WALL = "apt_conc"; WC = (0.88, 0.86, 0.8)
    fb(F, "concrete", 0, (y0 - 0.3 + yb) / 2, -Dp / 2, L, yb - y0 + 0.3, Dp, (0.7, 0.69, 0.66))      # 바닥판
    ground_quad([F.P(-L / 2, 0, 1.6)[0::2], F.P(L / 2, 0, 1.6)[0::2], F.P(L / 2, 0, 0)[0::2], F.P(-L / 2, 0, 0)[0::2]], "asphalt_old")
    fb(F, WALL, 0, yb + H1 / 2, -Dp + 0.1, L, H1, 0.2, WC)                                             # 1층 뒤벽
    for su in (-1, 1): fb(F, WALL, su * (L / 2 - 0.1), yb + H1 / 2, -Dp / 2, 0.2, H1, Dp, WC)          # 1층 옆벽
    for su in (-1 / 6, 1 / 6): fb(F, WALL, su * L, yb + H1 / 2, -0.25, 0.4, H1, 0.4, WC)               # 가운데 기둥
    fb(F, WALL, 0, yb + H1 - 0.3, -0.25, L, 0.6, 0.5, WC)                                              # 앞 보
    fb(F, "concrete", 0, yb + H1 - 0.05, -Dp / 2, L - 0.3, 0.1, Dp - 0.2, (0.8, 0.8, 0.78))            # 천장
    fb(F, WALL, 0, yb + H1 + H2, -Dp / 2, L, 2 * H2, Dp, WC)                                           # 2·3층
    fb(F, WALL, 0, yt + 0.45, -0.1, L, 0.9, 0.2, WC)                                                   # 옥상 난간벽
    fb(F, WALL, 0, yt + 0.45, -Dp + 0.1, L, 0.9, 0.2, WC)
    for su in (-1, 1): fb(F, WALL, su * (L / 2 - 0.1), yt + 0.45, -Dp / 2, 0.2, 0.9, Dp, WC)
    fb(F, "concrete", 0, yt + 0.02, -Dp / 2, L - 0.3, 0.04, Dp - 0.3, (0.6, 0.6, 0.58))
    for k in range(2):                                                                                  # 2·3층 창 + 베란다 난간 + 실외기
        yy = yb + H1 + k * H2
        for i, u in enumerate((-L / 3, 0, L / 3)):
            window(F.P(u, yy + 1.45, 0.01), F.yaw, 1.6, 1.2, kind="wood", depth_m="interior", depth=0.15)
        fb(F, "concrete", 0, yy + 0.05, 0.5, L, 0.12, 1.0, WC)
        fb(F, "paint_metal", 0, yy + 0.6, 0.98, L, 0.06, 0.05, (0.75, 0.75, 0.73))
        for i in range(int(L / 0.12)): fb(F, "paint_metal", -L / 2 + 0.06 + i * 0.12, yy + 0.35, 0.98, 0.02, 0.5, 0.02, (0.75, 0.75, 0.73))
        ac_unit(F, L / 2 - 0.6, yy + 0.4, 0.4)
    decal("hero", F.P(0, yb + H1 - 0.3, 0.012), 2.4, 0.6, rot(F.yaw), 11)                              # 앞 보에 月極駐車場 판
    # 2단 승강식 3칸: 칸마다 네 기둥(은색) + 위 판(차) + 아래 차
    BW = L / 3
    for i in range(3):
        u = -L / 3 + i * L / 3
        for su in (-1, 1):
            for oo in (-0.6, -Dp + 0.7):
                fb(F, "paint_metal", u + su * (BW / 2 - 0.25), yb + 1.8, oo, 0.12, 3.6, 0.12, (0.72, 0.74, 0.76))
        yp = yb + 1.85
        fb(F, "paint_metal", u, yp, -Dp / 2 + 0.05, BW - 0.6, 0.08, Dp - 1.4, (0.55, 0.57, 0.6))           # 위 판
        for su in (-1, 1): fb(F, "metal_dark", u + su * (BW / 2 - 0.42), yp + 0.08, -Dp / 2 + 0.05, 0.06, 0.1, Dp - 1.4)
        fb(F, "paint_metal", u, yb + 3.55, -Dp / 2 + 0.05, BW - 0.4, 0.15, 0.15, (0.95, 0.8, 0.1))        # 노란 위 가로대(조심)
        if i != 1:
            cx_, _, cz_ = F.P(u, 0, -Dp / 2 + 0.05)
            _car_at(cx_, cz_, -F.n[0], -F.n[1], yb, ("sedan", "kei")[i // 2], 90 + i)
        cx_, _, cz_ = F.P(u, 0, -Dp / 2 + 0.05)
        if i != 2: _car_at(cx_, cz_, -F.n[0], -F.n[1], yp + 0.04, ("van", "sedan")[i], 95 + i)
        hcol(F, u - BW / 2 + 0.2, u + BW / 2 - 0.2, -Dp + 0.5, -0.5, yp - 0.05, yp + 1.45)
    hcol(F, -L / 2, L / 2, -Dp, -Dp + 0.2, y0 - 0.3, yt + 0.9)
    hcol(F, -L / 2, -L / 2 + 0.2, -Dp, 0, y0 - 0.3, yt + 0.9); hcol(F, L / 2 - 0.2, L / 2, -Dp, 0, y0 - 0.3, yt + 0.9)
    for su in (-1 / 6, 1 / 6): hcol(F, su * L - 0.2, su * L + 0.2, -0.45, -0.05, y0, yb + H1)
    hcol(F, -L / 2, L / 2, -Dp, 0, yb + H1 - 0.6, yt)
    hcol(F, -L / 2, L / 2, -Dp, 0, y0 - 0.5, yb)
    _block([F.P(a, 0, b)[0::2] for a, b in ((-L / 2 - 1.8, 6.8), (L / 2 + 1.8, 6.8), (L / 2 + 1.8, -Dp - 0.5), (-L / 2 - 1.8, -Dp - 0.5))])
    ARC_POLYS.append([[95.5, -31.0], [108.2, -31.0], [108.2, -18.5], [95.5, -18.5]])            # 앞쪽 아케이드 잔여 차양 기둥(ly_cpost) 제거!
    print("[transit] lift bldg", F.c, round(L, 1), round(Dp, 1), "y0", round(y0, 2))


def _car_at(x, z, hx, hz, y, kind, seed):
    """바닥 높이 y 를 정해 놓고 차(기계 주차 위 판)."""
    global hg
    _hg = hg
    hg = lambda a, b: y
    try: car(x, z, hx, hz, kind, seed=seed)
    finally: hg = _hg


def bike_shed(F, u0, u1, oback, D, H=2.3, two_tier=False, fill=0.7, labels=None, seed=0):
    """긴 지붕 자전거 보관소. F.n 이 앞(드나드는 쪽), oback = 뒤 기둥 줄 o, D = 깊이. 자전거는 앞바퀴를 뒤로."""
    rr = random.Random(seed)
    of = oback + D
    ys = [hg(*F.P(u, 0, oo)[0::2]) for u in np.linspace(u0, u1, 6) for oo in (oback, of)]
    y = min(ys)
    yt_f, yt_b = y + H, y + H - 0.35
    L = u1 - u0; uc = (u0 + u1) / 2
    ground_quad([F.P(u0, 0, of)[0::2], F.P(u1, 0, of)[0::2], F.P(u1, 0, oback)[0::2], F.P(u0, 0, oback)[0::2]], "pave_conc", dy=0.04)
    nposts = max(2, int(L / 3.6) + 1)
    for i in range(nposts):
        u = u0 + 0.1 + i * (L - 0.2) / (nposts - 1)
        for oo, yt in ((oback + 0.1, yt_b), (of - 0.1, yt_f)):
            fb(F, "paint_metal", u, (y + yt) / 2, oo, 0.08, yt - y, 0.08, (0.62, 0.66, 0.64))
            hcol(F, u - 0.05, u + 0.05, oo - 0.05, oo + 0.05, y - 0.2, yt)
        prim("paint_metal", [Vector(F.P(u - 0.03, yt_b, oback)), Vector(F.P(u + 0.03, yt_b, oback)),
                             Vector(F.P(u + 0.03, yt_f, of)), Vector(F.P(u - 0.03, yt_f, of))], [(0, 1, 2, 3), (3, 2, 1, 0)], (0.62, 0.66, 0.64))
    roof = [Vector(F.P(u0 - 0.2, yt_b + 0.05, oback - 0.25)), Vector(F.P(u1 + 0.2, yt_b + 0.05, oback - 0.25)),
            Vector(F.P(u1 + 0.2, yt_f + 0.1, of + 0.35)), Vector(F.P(u0 - 0.2, yt_f + 0.1, of + 0.35))]
    prim("polycarb", roof, [(0, 1, 2, 3), (3, 2, 1, 0)], (0.9, 0.93, 0.92))
    for oo, yy in ((oback - 0.25, yt_b), (of + 0.35, yt_f + 0.05)): fb(F, "paint_metal", uc, yy, oo, L + 0.4, 0.1, 0.06, (0.62, 0.66, 0.64))
    fb(F, "paint_metal", uc, y + 0.35, oback + 0.15, L - 0.2, 0.04, 0.04, (0.7, 0.72, 0.72))                # 앞바퀴 받침 쇠
    fb(F, "paint_metal", uc, y + 0.12, oback + 0.15, L - 0.2, 0.04, 0.04, (0.7, 0.72, 0.72))
    if two_tier:                                                                                          # 위 칸 미끄럼 레일
        for k in range(int((L - 0.4) / 0.55)):
            u = u0 + 0.3 + k * 0.55
            if k % 2: continue
            prim("paint_metal", [Vector(F.P(u - 0.04, y + 1.45, oback + 0.1)), Vector(F.P(u + 0.04, y + 1.45, oback + 0.1)),
                                 Vector(F.P(u + 0.04, y + 1.2, oback + 1.9)), Vector(F.P(u - 0.04, y + 1.2, oback + 1.9))], [(0, 1, 2, 3), (3, 2, 1, 0)], (0.6, 0.62, 0.62))
            if rr.random() < fill * 0.6:
                p = Vector(F.P(u, y + 1.28, oback + 1.0)); yawv = yaw_of(-F.n[0], -F.n[1])
                bike_lite(p, yawv, rr.choice(BIKE_COLS))
        fb(F, "paint_metal", uc, y + 1.47, oback + 0.12, L - 0.2, 0.06, 0.06, (0.6, 0.62, 0.62))
    k = 0; u = u0 + 0.35
    while u < u1 - 0.3:
        if rr.random() < fill:
            yy = hg(*F.P(u, 0, oback + 1.0)[0::2])
            p = Vector(F.P(u, max(yy, y) + 0.04, oback + 1.0)); yawv = yaw_of(-F.n[0], -F.n[1]) + rr.uniform(-0.06, 0.06)
            bike_lite(p, yawv, rr.choice(BIKE_COLS))
        u += 0.55 if two_tier else 0.6; k += 1
    if labels:
        for (lu, cell, sub) in labels:
            if sub is None: decal("hero", F.P(lu, yt_f - 0.25, of + 0.08), 1.6, 0.4, rot(F.yaw), cell)
            else: dsub(F.P(lu, yt_f - 0.35, of - 0.05), 0.42, 0.42, rot(F.yaw), cell, sub)
    hcol(F, u0, u1, oback - 0.1, oback + 2.0, y - 0.2, y + 1.0)
    _block([F.P(a, 0, b)[0::2] for a, b in ((u0 - 0.3, of + 0.4), (u1 + 0.3, of + 0.4), (u1 + 0.3, oback - 0.3), (u0 - 0.3, oback - 0.3))])
    print(f"[transit] bike shed {F.c} u {u0:.1f}..{u1:.1f} y {y:.2f} spread {max(ys) - min(ys):.2f}")


def station_bikes():
    """北口 駐輪場: 광장 쪽이 앞, 서쪽 끝은 계단 쪽으로 땅이 올라가 빼고."""
    P = [[129.5, -90.4], [117.1, -88.6], [115.9, -96.9], [128.3, -98.7]]
    F, L, Dp = _lot(P, 2)
    base = hg(*F.P(0, 0, -Dp / 2)[0::2])
    us = [u for u in np.arange(-L / 2 + 0.3, L / 2 - 0.3, 0.5) if all(abs(hg(*F.P(u, 0, oo)[0::2]) - base) < 0.35 for oo in (-0.5, -Dp + 0.5))]
    if not us: print("[transit] station bikes: no flat"); return
    u0, u1 = min(us), max(us)
    bike_shed(F, u0, u1, -Dp + 0.3, 3.6, H=2.6, two_tier=True, fill=0.8, labels=[((u0 + u1) / 2, 13, None)], seed=11)
    rr = random.Random(12); u = u0 + 0.4                                                               # 앞줄(지붕 밖 낮은 랙)
    fb(F, "paint_metal", (u0 + u1) / 2, base + 0.3, -1.6, u1 - u0 - 0.4, 0.04, 0.04, (0.7, 0.72, 0.72))
    while u < u1 - 0.4:
        if rr.random() < 0.55:
            bike_lite(Vector(F.P(u, hg(*F.P(u, 0, -1.2)[0::2]) + 0.04, -1.1)), yaw_of(-F.n[0], -F.n[1]) + rr.uniform(-0.08, 0.08), rr.choice(BIKE_COLS))
        u += 0.6
    hcol(F, u0, u1, -1.9, -0.4, base - 0.2, base + 0.9)
    print("[transit] station bikes", round(u0, 1), round(u1, 1), "L", round(L, 1))


def school_bikes():
    """정문(91,125) 안 園路 동쪽 + A동/B동 앞 테라스: 720명(18학급×40명) 규모 현립고 2단 자전거 보관소 5동(약 305대 수용!).
    기존 걷기 경로(학교_자전거_통로 x=103.8)를 그대로 살린 채 F1·F2·F3 + A동 앞 F4 + B동 앞 F5 증설."""
    # 공통 콘크리트 포장 바닥(F1..F3)
    ground_quad([(96.0, 128.5), (115.2, 128.5), (115.2, 151.2), (96.0, 151.2)], "pave_conc", col=(0.84, 0.83, 0.80), dy=0.03, step=4.0)
    ua, ub = -10.5, 10.5
    F1 = mkface((99.0, 140.0), (-1.0, 0.0), 1.0)
    bike_shed(F1, ua, ub, -3.0, 3.0, H=2.65, two_tier=True, fill=0.84, labels=[(-6.0, 16, 0), (0.0, 16, 0), (6.0, 16, 1)], seed=21)
    F2 = mkface((105.5, 140.0), (-1.0, 0.0), 1.0)
    bike_shed(F2, ua, ub, -3.0, 3.0, H=2.65, two_tier=True, fill=0.80, labels=[(-6.0, 16, 1), (0.0, 16, 2), (6.0, 16, 2)], seed=22)
    F3 = mkface((111.5, 137.0), (-1.0, 0.0), 1.0)
    bike_shed(F3, -7.5, 7.5, -3.0, 3.0, H=2.65, two_tier=True, fill=0.76, labels=[(-3.5, 16, 2), (3.5, 16, 3)], seed=23)
    # 720명 규모 증설 F4(A동 북쪽 테라스 x 117..135, z 155.5..158.5) & F5(B동 북쪽 테라스 x 27..49, z 157.5..160.5)
    F4 = mkface((126.0, 158.5), (0.0, -1.0), 1.0)
    bike_shed(F4, -9.0, 9.0, -3.0, 3.0, H=2.65, two_tier=True, fill=0.82, labels=[(-5.0, 16, 0), (5.0, 16, 1)], seed=24)
    F5 = mkface((38.0, 160.5), (0.0, -1.0), 1.0)
    bike_shed(F5, -11.0, 11.0, -3.0, 3.0, H=2.65, two_tier=True, fill=0.80, labels=[(-6.0, 16, 1), (0.0, 16, 2), (6.0, 16, 2)], seed=25)
    end = (99.0 - 1.5, 128.4)
    sign_board(end[0], end[1], 0.0, -1.0, 14, h=2.2, w=1.7)
    print("[transit] school bikes (5x 2-tier, ~305 bikes for 720 students)")


def school_staff_parking():
    """東門(x 150) 안쪽 + 남쪽 확장 벨트: 720명/18학급/교직원 ~60명 규모 공식 교직원 주차장(총 46칸!).
      - 제1구역(동문 북쪽 z 127.5..150.0): 서열 9칸 + 동열 9칸 + 숲 동쪽 보조열 8칸 = 26칸
      - 제2구역(A동·체육관 동쪽 z 154.0..204.0, 평탄 27.0m): 20칸 (총 46칸, 교직원 자차 75% 대응!)"""
    # ---- 제1구역 (동문 북쪽 26칸)
    xw0, xw1 = 141.3, 146.5   # 서쪽 줄(9칸, 코는 서쪽 -x)
    xe0, xe1 = 151.8, 157.0   # 동쪽 줄(9칸, 코는 동쪽 +x)
    xs0, xs1 = 135.2, 140.4   # 추가 서쪽 줄(8칸, 코는 서쪽 -x, 숲 동편 133.5와 1.7m 여유!)
    z0, z1 = 127.5, 150.0     # 9칸 × 2.5 m = 22.5 m
    ground_quad([(xs0 - 0.3, z0 - 0.5), (xe1 + 0.3, z0 - 0.5), (xe1 + 0.3, z1 + 0.5), (xs0 - 0.3, z1 + 0.5)], "asphalt_old", dy=0.035, step=4.0)
    for i in range(10):
        zz = z0 + i * 2.5
        gline((xw0 + 0.2, zz), (xw1, zz), w=0.11, dy=0.055)
        gline((xe0, zz), (xe1 - 0.2, zz), w=0.11, dy=0.055)
        if i <= 8:
            gline((xs0 + 0.2, z0 + i * 2.5), (xs1, z0 + i * 2.5), w=0.11, dy=0.055)
    gline((xs0 + 0.2, z0), (xs0 + 0.2, z0 + 20.0), w=0.11, dy=0.055)
    gline((xw0 + 0.2, z0), (xw0 + 0.2, z1), w=0.11, dy=0.055)
    gline((xe1 - 0.2, z0), (xe1 - 0.2, z1), w=0.11, dy=0.055)
    west_cars = ("kei", "sedan", None, "van", "sedan", "kei", None, "sedan", "kei")
    east_cars = ("sedan", None, "kei", "sedan", None, "van", "kei", None, "sedan")
    sub_cars = ("kei", "sedan", None, "sedan", "kei", None, "van", "sedan")
    for i in range(9):
        zc = z0 + 1.25 + i * 2.5
        yw = hg(xw0 + 0.9, zc); ye = hg(xe1 - 0.9, zc)
        box("concrete", (xw0 + 0.85, yw + 0.07, zc), (0.16, 0.12, 1.6), None, (0.8, 0.79, 0.75))
        box("concrete", (xe1 - 0.85, ye + 0.07, zc), (0.16, 0.12, 1.6), None, (0.8, 0.79, 0.75))
        if west_cars[i]:
            car(xw0 + 2.75, zc, -1.0, 0.0, west_cars[i], seed=110 + i)
        if east_cars[i]:
            car(xe1 - 2.75, zc, 1.0, 0.0, east_cars[i], seed=130 + i)
        if i < 8:
            ys = hg(xs0 + 0.9, zc)
            box("concrete", (xs0 + 0.85, ys + 0.07, zc), (0.16, 0.12, 1.6), None, (0.8, 0.79, 0.75))
            if sub_cars[i]:
                car(xs0 + 2.75, zc, -1.0, 0.0, sub_cars[i], seed=150 + i)
    # ---- 제2구역 (A동·체육관 동쪽 z 154.0..204.0, 평탄 27.0m, 20칸!)
    x2a, x2b, x2c = 149.6, 152.2, 157.2   # 통로 149.6..152.2, 주차칸 152.2..157.2(코는 동쪽 +x)
    z2a, z2b = 154.0, 204.0               # 20칸 × 2.5 m = 50.0 m
    ground_quad([(x2a - 0.2, z2a - 0.5), (x2c + 0.3, z2a - 0.5), (x2c + 0.3, z2b + 0.5), (x2a - 0.2, z2b + 0.5)], "asphalt_old", dy=0.035, step=5.0)
    for i in range(21):
        zz = z2a + i * 2.5
        gline((x2b, zz), (x2c - 0.2, zz), w=0.11, dy=0.055)
    gline((x2c - 0.2, z2a), (x2c - 0.2, z2b), w=0.11, dy=0.055)
    s2_kinds = ("sedan", "kei", None, "sedan", "van", "kei", None, "sedan", "kei", None,
                "sedan", "kei", "van", None, "sedan", None, "kei", "sedan", None, "kei")
    for i in range(20):
        zc = z2a + 1.25 + i * 2.5
        y2 = hg(x2c - 0.9, zc)
        box("concrete", (x2c - 0.85, y2 + 0.07, zc), (0.16, 0.12, 1.6), None, (0.8, 0.79, 0.75))
        if s2_kinds[i]:
            car(x2c - 2.65, zc, 1.0, 0.0, s2_kinds[i], seed=170 + i)
    # 東門 진입부 + 제2구역 입구 職員駐車場 표지(양면)
    for px_, pz_ in ((146.2, 126.8), (152.0, 153.6)):
        yp = hg(px_, pz_)
        F = mkface((px_, pz_), (0.0, -1.0), 1.0)
        cyl("paint_metal", (px_, yp, pz_), (0, 1, 0), 2.1, 0.032, n=8, col=(0.84, 0.85, 0.84))
        fb(F, "paint_metal", 0, yp + 1.82, 0, 0.56, 0.56, 0.03, (0.94, 0.94, 0.90))
        dsub(F.P(0, yp + 1.82, 0.020), 0.54, 0.54, rot(F.yaw), 43, 3)
        dsub(F.P(0, yp + 1.82, -0.020), 0.54, 0.54, rot(F.yaw + math.pi), 43, 3)
    _block([(xs0 - 0.5, z0 - 0.5), (xe1 + 0.5, z0 - 0.5), (xe1 + 0.5, z2b + 0.5), (xs0 - 0.5, z2b + 0.5)])
    print("[transit] staff parking (46 stalls: 26 north + 20 east)")


def transit_build(roads):
    for fn in (rotary_dress, kaido_stops, coin_parking, lift_parking_bldg, station_bikes, school_bikes, school_staff_parking):
        try:
            fn(roads) if fn in (rotary_dress,) else fn()
        except Exception as ex:
            import traceback; traceback.print_exc(); print("[transit] fail", fn.__name__, ex)
