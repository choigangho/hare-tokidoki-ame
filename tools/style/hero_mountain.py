# 朝霧山(裏山) — 정상이 지도 남서쪽 바깥에 있는 거대한 산자락 숲 미로 + 비밀 공간 7곳
# hero_shops.py 가 exec 로 읽음(전역 공유).
# 1) 중턱 전망대(-62, 166) + 산복 찻길(裏山林道) & 북향 가드레일 전망 커브(-36, 156)
# 2) 메인 산길(裏山遊歩道: 신사 SE 裏参道 ↔ 중턱 전망대 ↔ 학교 서쪽 1F/2F) + 비밀 숲 미로(けもの道, 빨간 리본)
# 3) 불길하고 무서운 공간(禁足地 · 苔むした古社跡, -148, 174): 기운 돌도리이·이끼 지장·바위 틈 시메나와·立入禁止
# 4) 2단 보행 가능 자연 동굴(朝霧の洞穴, -108, 166..183, y=43.5: 캠프파이어 재·매트·랜턴·분필 표시·상자)
#    → 안쪽 콘크리트 방공호/지하 관측실(第3観測室, -108, 183..195, 열리는 철문 bunker_door·배전반·조사 탁자·밀봉 밸브문)
# 5) 기존 명소 계승·재배치: 여우 도리이 길(稲荷小径), 비밀기지 오두막(秘密基地 mtn_cabin_door), 숲속 잊힌 연못(忘れ池)
# 6) 빽빽한 산림(삼나무·활엽수 ~180그루 + 대나무 숲 14군락 + 양치식물/이끼 바위/쓰러진 통나무 ~95개)


def _mtn_ribbon(pts, w, mat, col=(1, 1, 1), dy=0.055, step=1.8):
    """지형 높이를 1.8m 간격으로 부드럽게 따라가는 길 리본(아스팔트 찻길·흙 산길 공용)."""
    P = np.asarray(pts, float)
    seg = np.linalg.norm(np.diff(P, axis=0), axis=1)
    cs = np.r_[0.0, np.cumsum(seg)]
    if cs[-1] < 0.5: return []
    n = max(2, int(cs[-1] / step) + 1)
    ss = np.linspace(0.0, cs[-1], n)
    xs = np.interp(ss, cs, P[:, 0]); zs = np.interp(ss, cs, P[:, 1])
    d = np.gradient(np.c_[xs, zs], axis=0)
    d /= (np.linalg.norm(d, axis=1, keepdims=True) + 1e-9)
    nv = np.c_[-d[:, 1], d[:, 0]]
    vs, fs = [], []
    hw = w * 0.5
    for i in range(n):
        lx, lz = xs[i] + nv[i, 0] * hw, zs[i] + nv[i, 1] * hw
        rx, rz = xs[i] - nv[i, 0] * hw, zs[i] - nv[i, 1] * hw
        yc = hg(xs[i], zs[i])
        yl = max(hg(lx, lz), yc - 0.15) + dy
        yr = max(hg(rx, rz), yc - 0.15) + dy
        vs.append(Vector((lx, yl, lz))); vs.append(Vector((rx, yr, rz)))
    for i in range(n - 1):
        a = 2 * i
        fs.append((a, a + 1, a + 3, a + 2))
    prim(mat, vs, fs, col)
    return list(zip(xs, zs, nv[:, 0], nv[:, 1]))


def _mtn_guardrail(samples, side=1, off=1.90, h=0.78):
    """일본식 하얀 철제 가드레일(ガードレール): 지주 + 2줄 빔."""
    n = len(samples)
    if n < 2: return
    pts = []
    for x, z, nx, nz in samples:
        gx, gz = x + side * nx * off, z + side * nz * off
        pts.append(Vector((gx, hg(gx, gz), gz)))
    for i in range(n):
        if i % 2 == 0 or i == n - 1:
            cyl("metal_light", pts[i] - Vector((0, 0.2, 0)), (0, 1, 0), h + 0.22, 0.042, n=6, col=(0.76, 0.78, 0.80))
    for i in range(n - 1):
        a, b = pts[i], pts[i + 1]; d = b - a; L = d.length
        if L < 0.05: continue
        for hy in (h - 0.10, h - 0.28):
            cyl("car_paint", a + Vector((0, hy, 0)), d, L + 0.02, 0.055, n=6, col=(0.94, 0.94, 0.92))
        mid = (a + b) * 0.5
        scol(mid.x - 0.18, mid.x + 0.18, mid.y - 0.1, mid.y + h + 0.15, mid.z - 0.18, mid.z + 0.18)


def _mtn_signpost(x, z, yaw=0.0, board=False):
    """산길 나무 이정표(道標)."""
    y = hg(x, z)
    cyl("wood_dark", (x, y - 0.2, z), (0, 1, 0), 2.05, 0.065, n=6)
    F = mkface((x, z), (math.sin(yaw), math.cos(yaw)), 1.0)
    fb(F, "wood", 0.34, y + 1.68, 0, 0.72, 0.16, 0.04, (0.76, 0.64, 0.44))
    fb(F, "wood", -0.34, y + 1.42, 0, 0.72, 0.16, 0.04, (0.76, 0.64, 0.44))
    if board:
        dsub(F.P(0, y + 1.12, 0.07), 0.38, 0.38, rot(F.yaw), 48, 3)
    scol(x - 0.12, x + 0.12, y - 0.1, y + 2.0, z - 0.12, z + 0.12)


def _mtn_bamboo_clump(cx, cz, count=9, seed=0):
    """대나무 숲 한 무더기(竹林)."""
    rr = random.Random(seed)
    for k_ in range(count):
        x = cx + rr.uniform(-2.0, 2.0); z = cz + rr.uniform(-2.0, 2.0)
        y = hg(x, z); h_ = rr.uniform(7.0, 11.2)
        lean_x, lean_z = rr.uniform(-0.08, 0.08), rr.uniform(-0.08, 0.08)
        cyl("leaf", (x, y - 0.25, z), (lean_x, 1.0, lean_z), h_, 0.048, 0.025, n=5, col=(0.35, 0.55, 0.27))
        if k_ % 2 == 0:
            tx, tz = x + lean_x * h_ * 0.85, z + lean_z * h_ * 0.85
            blob("leaf", (tx, y + h_ * 0.86, tz), (1.45, 0.78, 1.45), sub=1, rough=0.35, seed=seed + k_,
                 colfn=leafcol((0.29, 0.53, 0.25), 0.22))


def _mtn_broadleaf(x, z, y, h=11.0, rad=2.6, seed=0, autumn=False):
    """산속 활엽수(가벼운 4덩어리 수관 — 빽빽한 숲 밀도 확보용)."""
    rr = random.Random(seed)
    tr = 0.20 * (h / 11.0)
    cyl("bark", (x, y - 0.5, z), (rr.uniform(-0.05, 0.05), 1.0, rr.uniform(-0.05, 0.05)), h * 0.62, tr, tr * 0.45, n=6, col=(0.46, 0.36, 0.28))
    scol(x - tr, x + tr, y - 0.2, y + 2.4, z - tr, z + tr)
    lf = "leaf_autumn" if autumn else "leaf"
    cf = leafcol((0.86, 0.60, 0.22), 0.26) if autumn else leafcol((0.32, 0.54, 0.26), 0.28)
    for k_ in range(4):
        ox = rr.uniform(-rad * 0.45, rad * 0.45); oz = rr.uniform(-rad * 0.45, rad * 0.45)
        oy = h * (0.62 + 0.11 * k_)
        blob(lf, (x + ox, y + oy, z + oz), (rad * rr.uniform(0.75, 1.05), h * 0.22, rad * rr.uniform(0.75, 1.05)),
             sub=1, rough=0.36, seed=seed + k_ * 5.1, colfn=cf)


def _mtn_cedar_lite(x, z, y, h=15.0, rad=2.2, seed=0):
    """산림 밀집 구역용 경량 삼나무(5단 층상 수관, sub=1 — 180그루 심어도 쾌적!)."""
    rr = random.Random(seed)
    tr = 0.22 * (h / 13.0)
    cyl("bark", (x, y - 0.6, z), (0, 1, 0), h * 0.85, tr, tr * 0.30, n=6, col=(0.50, 0.38, 0.30))
    scol(x - tr, x + tr, y - 0.2, y + 2.4, z - tr, z + tr)
    for ti in range(5):
        f = ti / 4.0
        yy = y + h * (0.30 + f * 0.62)
        r_ = rad * (1.08 - f * 0.74) * rr.uniform(0.90, 1.10)
        bh = h * (0.14 - f * 0.04)
        blob("leaf", (x + rr.uniform(-0.14, 0.14), yy, z + rr.uniform(-0.14, 0.14)),
             (r_, bh, r_), sub=1, rough=0.38, seed=seed + ti * 6.7, colfn=leafcol((0.20, 0.36, 0.19), 0.22))


def _mtn_ribbon_marker(x, z, seed=0):
    """비밀 숲 미로 나무 줄기에 묶인 빛바랜 빨간 리본 표식."""
    y = hg(x, z)
    _mtn_cedar_lite(x, z, y, h=13.5 + (seed % 4), rad=2.0, seed=seed)
    box("cloth", (x, y + 1.50, z - 0.26), (0.07, 0.38, 0.03), rot(0.15, 0, 0.1), (0.86, 0.18, 0.16))
    box("cloth", (x + 0.24, y + 1.50, z), (0.03, 0.38, 0.07), rot(0, 0.1, -0.1), (0.86, 0.18, 0.16))


# ------------------------------------------------------------------ 1. 중턱 전망대(-62, 166) + 산복 찻길 & 가드레일 커브(-36, 156)
def mtn_overlook_and_drive():
    """정상은 지도 남서쪽 바깥에 있고, 산 중턱에 두 개의 마을 조망 명소(전망 데크 + 가드레일 찻길 커브)를 배치."""
    # ---- A. 중턱 목조 전망대 (中腹展望台, -62, 166, y ≈ 44.6m): 신사·마을·학교·강 파노라마!
    cx, cz = -62.0, 166.0; YD = hg(cx, cz) + 0.45
    dx0, dx1, dz0, dz1 = cx - 4.8, cx + 4.8, cz - 4.0, cz + 2.4
    sbox("wood", dx0, dx1, YD - 0.22, YD, dz0, dz1, (0.58, 0.45, 0.32))
    scol(dx0, dx1, YD - 0.35, YD, dz0, dz1, "wood")
    for px in (dx0 + 0.5, cx - 1.6, cx + 1.6, dx1 - 0.5):
        for pz in (dz0 + 0.4, cz - 0.8, dz1 - 0.4):
            gy = hg(px, pz)
            if YD - gy > 0.15:
                cyl("wood_dark", (px, gy - 0.8, pz), (0, 1, 0), YD - gy + 0.7, 0.15, n=8)
    # 동·서·남 진입 경사로
    sramp_z(cx - 2.0, cx + 2.0, dz1, dz1 + 2.2, YD - 1.5, YD - 1.5, YD, hg(cx, dz1 + 2.2), "wood")
    sramp_x(dx0 - 2.2, dx0, cz - 1.2, cz + 1.2, YD - 1.5, YD - 1.5, hg(dx0 - 2.2, cz), YD, "wood")
    sramp_x(dx1, dx1 + 2.2, cz - 1.2, cz + 1.2, YD - 1.5, YD - 1.5, YD, hg(dx1 + 2.2, cz), "wood")
    for a_, b_ in (((dx0 + 0.1, YD, dz0 + 0.1), (dx1 - 0.1, YD, dz0 + 0.1)),
                   ((dx0 + 0.1, YD, dz0 + 0.1), (dx0 + 0.1, YD, cz - 1.3)),
                   ((dx1 - 0.1, YD, dz0 + 0.1), (dx1 - 0.1, YD, cz - 1.3))):
        _pipe_rail(a_, b_, h=1.02, posts=1.7, col=(0.30, 0.24, 0.18))
    scol(dx0, dx1, YD, YD + 1.05, dz0, dz0 + 0.18)
    # 방위표 + 쌍안경 2대 + 벤치 2개 + 저녁 공원등
    cyl("stone_cut", (cx, YD, dz0 + 1.15), (0, 1, 0), 0.92, 0.40, 0.34, n=12, col=(0.74, 0.72, 0.68))
    cyl("metal_light", (cx, YD + 0.92, dz0 + 1.15), (0, 1, 0), 0.05, 0.32, n=12, col=(0.76, 0.64, 0.32))
    for sx in (-2.4, 2.4):
        cyl("metal_light", (cx + sx, YD, dz0 + 0.65), (0, 1, 0), 1.32, 0.055, n=8, col=(0.76, 0.78, 0.80))
        box("metal_light", (cx + sx, YD + 1.38, dz0 + 0.58), (0.28, 0.14, 0.42), rot(0, -0.15, 0), (0.80, 0.82, 0.84))
    for bx_ in (cx - 2.8, cx + 2.8):
        sbox("wood", bx_ - 1.05, bx_ + 1.05, YD + 0.42, YD + 0.48, cz + 0.7, cz + 1.18, (0.62, 0.48, 0.32))
        sbox("wood", bx_ - 1.05, bx_ + 1.05, YD + 0.48, YD + 0.84, cz + 1.14, cz + 1.20, (0.62, 0.48, 0.32))
        scol(bx_ - 1.08, bx_ + 1.08, YD, YD + 0.86, cz + 0.68, cz + 1.22)
    cyl("metal_dark", (dx0 + 0.5, YD, dz1 - 0.5), (0, 1, 0), 3.4, 0.055, n=8)
    blob("lamp", (dx0 + 0.5, YD + 3.55, dz1 - 0.5), (0.22, 0.22, 0.22), sub=1, rough=0.02, col=(1.0, 0.92, 0.72))
    HERO_LIGHTS.append(dict(pos=[dx0 + 0.5, YD + 3.4, dz1 - 0.5], color="#ffdca0", range=14.0, energy=1.1, shadow=False))

    # ---- B. 산복 찻길(裏山林道, 차 없음!) + 북향 가드레일 전망 커브(-36, 156, y ≈ 36.8m)
    pts = [
        (-74.0, 125.0), (-70.0, 138.0), (-56.0, 150.0), (-36.0, 156.0),                         # 북향 가드레일 전망 커브!
        (-18.0, 162.0), (-8.0, 176.0), (-12.0, 192.0), (-26.0, 200.0),                          # 상부 산길 회차 포켓
    ]
    samples = _mtn_ribbon(pts, 3.4, "asphalt_old", (0.78, 0.78, 0.76), dy=0.055, step=1.8)
    north_guard_w = [s for s in samples if -64.0 <= s[0] <= -42.5 and s[1] <= 165.0]
    north_guard_e = [s for s in samples if -29.0 <= s[0] <= -21.0 and s[1] <= 165.0]
    _mtn_guardrail(north_guard_w, side=-1, off=1.85, h=0.78)
    _mtn_guardrail(north_guard_e, side=-1, off=1.85, h=0.78)
    gx, gz = -36.0, 156.0; GY = hg(gx, gz) + 0.35
    sbox("stone", gx - 6.4, gx + 6.4, GY - 4.8, GY - 0.08, gz - 2.1, gz + 2.0, (0.64, 0.63, 0.60))
    sbox("asphalt_old", gx - 6.4, gx + 6.4, GY - 0.08, GY + 0.02, gz - 2.1, gz + 2.0, (0.76, 0.76, 0.74))
    scol(gx - 6.4, gx + 6.4, GY - 0.5, GY + 0.02, gz - 2.1, gz + 2.0, "concrete")
    sramp_x(gx - 12.6, gx - 6.4, gz - 2.0, gz + 2.0, hg(gx - 12.6, gz) - 1.5, GY - 0.8, hg(gx - 12.6, gz) + 0.05, GY + 0.02, "concrete")
    sramp_x(gx + 6.4, gx + 12.6, gz - 2.0, gz + 2.0, GY - 0.8, hg(gx + 12.6, gz) - 1.5, GY + 0.02, hg(gx + 12.6, gz) + 0.05, "concrete")
    gz_n = gz - 1.95
    for px_ in np.arange(gx - 6.2, gx + 6.3, 2.05):
        cyl("metal_light", (px_, GY - 0.08, gz_n), (0, 1, 0), 0.86, 0.042, n=6, col=(0.76, 0.78, 0.80))
    for hy_ in (0.50, 0.70):
        cyl("car_paint", (gx - 6.2, GY + hy_, gz_n), (1, 0, 0), 12.4, 0.058, n=6, col=(0.95, 0.95, 0.93))
    scol(gx - 6.4, gx + 6.4, GY, GY + 0.88, gz_n - 0.14, gz_n + 0.14)
    _vending(gx + 3.6, gz + 1.62, GY, yaw=math.pi, body_col=(0.94, 0.94, 0.92))
    _curve_mirror(gx - 6.0, gz - 1.85, GY, yaw=0.45)
    sbox("wood", gx - 3.0, gx - 1.0, GY + 0.42, GY + 0.48, gz + 1.25, gz + 1.70, (0.60, 0.46, 0.30))
    scol(gx - 3.02, gx - 0.98, GY, GY + 0.50, gz + 1.22, gz + 1.72)
    print(f"[mountain] mid overlook (y={YD:.1f}) + guardrail curve (y={GY:.1f}) built")


# ------------------------------------------------------------------ 2. 불길하고 무서운 공간 (禁足地 · 苔むした古社跡, -148, 174)
def mtn_eerie_ruin():
    """어두운 삼나무 골짜기 속 기운 돌 도리이·이끼 낀 지장보살 군락·시메나와 감긴 바위 틈·녹슨 立入禁止 경고판."""
    cx, cz = -148.0, 174.0
    yc = hg(cx, cz)
    # 지면 경사를 그대로 따르는 이끼 낀 낡은 돌 디딤판 몇 장(공중 부양 방지!)
    for px_, pz_, rx_, rz_ in ((0.4, -3.2, 1.3, 0.9), (0.2, -1.2, 1.5, 1.0), (0.0, 0.6, 1.8, 1.1), (-2.2, 0.2, 1.2, 0.9)):
        py_ = hg(cx + px_, cz + pz_)
        sbox("stone", cx + px_ - rx_, cx + px_ + rx_, py_ - 0.55, py_ + 0.04, cz + pz_ - rz_, cz + pz_ + rz_, (0.34, 0.40, 0.33))
    # 북쪽 입구: 옆으로 8° 기운 낡은 돌 도리이 + 立入禁止 경고판(48, 0)
    tx, tz = cx + 0.5, cz - 4.4; yt = hg(tx, tz)
    F = mkface((tx, tz), (0.08, -0.996), 1.0)
    tilt = Matrix.Rotation(0.12, 3, 'Z')
    for su in (-1.45, 1.45):
        p0 = Vector(F.P(su, yt - 0.5, 0))
        cyl("stone", p0, (0.12, 1.0, 0.0), 3.6, 0.18, 0.15, n=8, col=(0.46, 0.49, 0.43))
    box("stone", F.P(0.28, yt + 2.85, 0), (4.0, 0.25, 0.28), F.r @ tilt, (0.44, 0.47, 0.41))
    box("stone", F.P(0.22, yt + 2.35, 0), (3.5, 0.18, 0.20), F.r @ tilt, (0.46, 0.49, 0.43))
    # 낡은 立入禁止 나무 팻말(입구 왼쪽 앞에 또렷이 세움)
    sx, sz = cx - 2.1, cz - 5.2; ys = hg(sx, sz)
    cyl("wood_dark", (sx, ys - 0.25, sz), (0.04, 1.0, 0.0), 1.75, 0.045, n=6, col=(0.30, 0.25, 0.20))
    f_ban = mkface((sx + 0.05, sz), (0.12, -0.992), 1.0)
    fb(f_ban, "wood_dark", 0, ys + 1.32, 0, 0.54, 0.94, 0.05, (0.34, 0.28, 0.22))
    dsub(f_ban.P(0, ys + 1.32, 0.032), 0.48, 0.86, rot(f_ban.yaw), 48, 0)                         # 立入禁止!
    scol(sx - 0.28, sx + 0.28, ys - 0.1, ys + 1.8, sz - 0.2, sz + 0.2)
    # 중앙 남쪽: 거대한 갈라진 이끼 바위(磐座) + 굵은 낡은 짚 시메나와·종이 시데 + 어두운 바위 틈
    rx, rz = cx, cz + 2.8; yr = hg(rx, rz)
    blob("stone", (rx - 1.35, yr + 1.6, rz), (1.7, 2.3, 1.5), sub=2, rough=0.38, seed=601, col=(0.32, 0.36, 0.31))
    blob("stone", (rx + 1.45, yr + 1.8, rz + 0.2), (1.6, 2.6, 1.6), sub=2, rough=0.38, seed=602, col=(0.30, 0.34, 0.29))
    sbox("interior", rx - 0.55, rx + 0.55, yr - 0.2, yr + 2.4, rz - 0.3, rz + 1.2)              # 바위 사이 칠흑 같은 틈
    scol(rx - 2.8, rx + 2.8, yr - 0.5, yr + 3.4, rz - 1.2, rz + 1.6)
    # 바위 틈을 가로막은 낡은 시메나와 + 찢어진 시데 5장
    cyl("cloth", (rx - 1.4, yr + 1.95, rz - 0.65), (1.0, -0.04, 0.04), 2.85, 0.085, n=8, col=(0.62, 0.58, 0.44))
    for k_ in range(5):
        box("shoji", (rx - 1.0 + k_ * 0.5, yr + 1.65, rz - 0.62), (0.10, 0.30, 0.015), rot(0, 0, 0.12 * (k_ - 2)), (0.86, 0.85, 0.78))
    # 서쪽: 이끼 낀 낡은 지장보살 5기(하나 기움, 빛바랜 검붉은 턱받이)
    for k_ in range(5):
        jx = cx - 4.0 + k_ * 0.62; jz = cz - 0.6 + k_ * 0.52; jy = hg(jx, jz)
        ang_ = 0.22 if k_ == 2 else 0.0
        cyl("stone", (jx, jy, jz), (ang_, 1.0, 0.0), 0.72, 0.17, 0.13, n=8, col=(0.44, 0.48, 0.42))
        if k_ != 3:                                                                             # 4번째는 머리 깨진 옛 석상
            blob("stone", (jx + ang_ * 0.72, jy + 0.82, jz), (0.13, 0.15, 0.13), sub=1, rough=0.18, seed=610 + k_, col=(0.46, 0.50, 0.44))
        box("cloth", (jx + 0.11, jy + 0.52, jz - 0.10), (0.16, 0.18, 0.03), rot(0.65), (0.48, 0.12, 0.10))
    # 동쪽: 깨진 이끼 석등 + 으스스한 창백한 녹황색 희미한 빛
    lx, lz = cx + 3.2, cz - 0.4; ly = hg(lx, lz)
    _stone_lantern(lx, lz, ly, lit=False)
    HERO_LIGHTS.append(dict(pos=[cx, yc + 1.6, cz + 0.8], color="#a8c996", range=8.5, energy=0.55, shadow=False))
    # 사방을 빽빽하게 감싸는 거대 어두운 삼나무(북쪽 진입·도리이 시야만 살짝 열어둠)
    for k_, ang in enumerate(np.linspace(0.35, 2 * math.pi - 0.35, 10)):
        if abs(ang - 1.5 * math.pi) < 0.72: continue                                            # 북쪽 진입 틈만 남김
        px = cx + math.cos(ang) * 8.2; pz = cz + math.sin(ang) * 8.2
        _mtn_cedar_lite(px, pz, hg(px, pz), h=17.5 + (k_ % 3) * 1.5, rad=2.5, seed=630 + k_)
    print(f"[mountain] eerie forbidden ruin (禁足地) built at ({cx},{cz}) y={yc:.1f}")


# ------------------------------------------------------------------ 3. 2단 자연 동굴(朝霧の洞穴) → 콘크리트 방공호/관측실(第3観測室)
def mtn_cave_and_bunker():
    """town_v9.py 에 미리 파 둔 바닥 포켓(x -113..-103, z 164..198, 바닥 y=43.50m) 위에
    암반 아치 지붕과 콘크리트 방공호 구조체를 덮어 진짜 산속으로 깊숙이 걸어 들어가는 2단 비밀 공간 구현!
      - 1단 자연 암굴(朝霧の洞穴, z 165.5..182.8, 길이 17.3m): 젖은 암반 벽·천장·종유석·물웅덩이 +
        사람의 흔적(모닥불 재·야영 매트·켜진 랜턴·나무 상자·필름통·노트·벽면 흰 분필 화살표)
      - 격벽(z = 183.0): 산 바위 속에 부어 만든 전후 콘크리트 벽 + 열리는 녹슨 철문(bunker_door) + 第3観測室 명판
      - 2단 콘크리트 지하 관측실(第3観測室, z 183.2..195.2, 길이 12m): 아치 천장·배전반·녹슨 파이프·
        지질/측량 도면 탁자·접이식 의자·배수구·안쪽 봉인된 붉은 밸브 철문."""
    CX = -108.0
    YF = 43.52                                                                                  # 평탄한 동굴·방공호 바닥
    # ---- A. 공통 바닥 판(지형 포켓 43.50 위 매끄러운 바닥 + 입구 지면 밀착)
    sbox("stone", CX - 3.6, CX + 3.6, YF - 1.0, YF, 165.0, 183.2, (0.34, 0.35, 0.34))           # 동굴 습한 바위 바닥
    scol(CX - 3.6, CX + 3.6, YF - 1.0, YF, 165.0, 183.2, "concrete")
    sbox("concrete", CX - 3.6, CX + 3.6, YF - 1.0, YF + 0.02, 183.0, 195.5, (0.50, 0.51, 0.49))  # 방공호 콘크리트 바닥
    scol(CX - 3.6, CX + 3.6, YF - 1.0, YF + 0.02, 183.0, 195.5, "concrete")

    # ---- B. 동굴 입구(z = 165.2) 암반 절벽 아치(땅속까지 묵직하게 박히고 가운데 구멍은 2.8m 시원하게!) + 危険 落石注意 표지
    for sx in (-1, 1):
        blob("stone", (CX + sx * 3.55, YF + 1.15, 165.6), (2.1, 2.5, 2.2), sub=2, rough=0.38, seed=740 + sx, col=(0.35, 0.36, 0.34))
        blob("stone", (CX + sx * 3.95, YF + 2.85, 166.2), (2.2, 2.6, 2.4), sub=2, rough=0.36, seed=743 + sx, col=(0.37, 0.39, 0.35))
        blob("stone", (CX + sx * 5.40, YF + 2.20, 167.2), (2.6, 3.6, 2.8), sub=2, rough=0.36, seed=745 + sx, col=(0.38, 0.41, 0.35))
    blob("stone", (CX, YF + 4.35, 166.0), (4.8, 1.45, 2.3), sub=2, rough=0.36, seed=749, col=(0.34, 0.37, 0.33))
    # 입구 옆 危険 落石注意 표지판(48, 1)
    cyl("wood_dark", (CX + 2.85, YF - 0.3, 163.6), (0, 1, 0), 1.75, 0.038, n=6)
    f_warn = mkface((CX + 2.85, 163.6), (math.sin(-0.18), -math.cos(-0.18)), 1.0)
    fb(f_warn, "paint_metal", 0, YF + 1.32, 0, 0.56, 0.56, 0.03, (0.94, 0.80, 0.16))
    dsub(f_warn.P(0, YF + 1.32, 0.022), 0.52, 0.52, rot(f_warn.yaw), 48, 1)
    scol(CX + 2.55, CX + 3.15, YF - 0.1, YF + 1.7, 163.4, 163.8)

    # ---- C. 1단 자연 동굴 본체(z = 165.5..183.0): 1.2m 간격 촘촘한 암반 벽·아치 리브 + 두꺼운 외피!
    rr = random.Random(750)
    z_ribs = np.linspace(165.8, 182.6, 15)
    for idx_r, zr in enumerate(z_ribs):
        hw = 2.55 + rr.uniform(-0.22, 0.28)
        ch = 3.45 + rr.uniform(-0.20, 0.28)
        # 양쪽 거친 암반 측벽(바닥까지 밀착, 내부 통로 폭 최소 4.4m 확보!)
        for sx in (-1, 1):
            blob("stone", (CX + sx * (hw + 0.85), YF + 1.45, zr), (1.35, 2.15, 1.45),
                 sub=1, rough=0.36, seed=760 + idx_r * 3 + sx, col=(0.30, 0.31, 0.30))
            blob("stone", (CX + sx * (hw + 0.65), YF + 3.05, zr), (1.25, 1.45, 1.45),
                 sub=1, rough=0.35, seed=820 + idx_r * 3 + sx, col=(0.28, 0.29, 0.29))
        # 아치 천장 암반 블록 + 종유석(stalactites)
        if idx_r % 2 == 0:
            blob("stone", (CX, YF + ch + 0.60, zr), (hw + 1.6, 1.25, 1.85), sub=1, rough=0.35, seed=790 + idx_r, col=(0.27, 0.28, 0.28))
        if idx_r in (2, 5, 9, 12):
            cyl("stone", (CX + rr.uniform(-1.2, 1.2), YF + ch - 0.55, zr), (0, 1, 0), 0.72, 0.03, 0.14, n=6, col=(0.40, 0.41, 0.39))
    # 동굴 좌우 외벽·상단 완전 차광 지붕 슬래브(빛 새는 틈 0% + 위쪽 산 능선 지면과 매끄럽게 덮음!)
    sbox("stone", CX - 5.8, CX - 2.65, YF - 0.3, YF + 6.5, 166.2, 183.2, (0.28, 0.29, 0.28))
    scol(CX - 5.8, CX - 2.65, YF - 0.3, YF + 5.0, 166.2, 183.2)
    sbox("stone", CX + 2.65, CX + 5.8, YF - 0.3, YF + 6.5, 166.2, 183.2, (0.28, 0.29, 0.28))
    scol(CX + 2.65, CX + 5.8, YF - 0.3, YF + 5.0, 166.2, 183.2)
    sbox("stone", CX - 5.8, CX + 5.8, YF + 3.65, YF + 5.6, 166.2, 183.2, (0.25, 0.26, 0.25))
    # 동굴 입구 위 자연스러운 암반·이끼 언덕 덩어리(z=166..170 직각 턱 방지)
    for ox_, oz_, rx_, ry_, rz_, sd_ in ((-2.4, 167.2, 2.8, 2.2, 2.5, 751), (0.0, 167.8, 3.6, 2.0, 2.6, 752), (2.4, 167.2, 2.8, 2.2, 2.5, 753)):
        blob("stone", (CX + ox_, YF + 4.4, oz_), (rx_, ry_, rz_), sub=2, rough=0.36, seed=sd_, col=(0.35, 0.39, 0.33))
    # 동굴·방공호 지붕 위 흙·풀 덮개 + 소나무 몇 그루(산 위에서 봐도 자연스러운 숲 능선!)
    for z_top in np.linspace(170.0, 197.0, 9):
        yt_ = min(hg(CX - 6.5, z_top), hg(CX + 6.5, z_top))
        sbox("grass", CX - 5.6, CX + 5.6, YF + 4.8, max(YF + 5.4, yt_ - 0.1), z_top - 1.9, z_top + 1.9, (0.38, 0.50, 0.30))
        scol(CX - 5.6, CX + 5.6, YF + 4.8, max(YF + 5.4, yt_ - 0.1), z_top - 1.9, z_top + 1.9, "dirt")
    for k_, (ox_, oz_) in enumerate(((-2.5, 174.0), (2.2, 179.0), (-1.8, 186.0), (2.4, 191.0), (-0.5, 195.0))):
        yt_ = max(YF + 5.4, min(hg(CX - 6.5, oz_), hg(CX + 6.5, oz_)) - 0.1)
        _mtn_cedar_lite(CX + ox_, oz_, yt_, h=13.0 + (k_ % 3) * 1.5, rad=2.1, seed=780 + k_)

    # ---- D. 동굴 안 사람의 흔적 (야영지·모닥불 재·랜턴·상자·필름통·벽면 분필 화살표·물웅덩이)
    # 얕은 지하수 웅덩이(z = 170.5)
    cyl("water", (CX + 1.1, YF + 0.015, 170.8), (0, 1, 0), 0.02, 1.25, n=12)
    # 야영 흔적(z = 174.5, 서쪽 벽가): 낡은 푸른 방수포 매트 + 돌 모닥불 자리 + 탄 장작 + 켜진 캠핑 랜턴!
    sbox("cloth", CX - 2.35, CX - 1.25, YF + 0.01, YF + 0.04, 173.4, 175.4, (0.22, 0.36, 0.54))  # 낡은 파란 매트
    for k_ in range(8):                                                                         # 모닥불 돌 테두리
        a_ = k_ * math.pi / 4.0
        blob("stone", (CX - 0.55 + math.cos(a_) * 0.42, YF + 0.08, 174.6 + math.sin(a_) * 0.42), (0.14, 0.10, 0.14), sub=1, seed=795 + k_, col=(0.38, 0.38, 0.36))
    cyl("stone", (CX - 0.55, YF + 0.01, 174.6), (0, 1, 0), 0.04, 0.36, n=10, col=(0.14, 0.14, 0.14))  # 탄 재
    cyl("wood_dark", (CX - 0.72, YF + 0.06, 174.55), (0.95, 0.22, 0.25), 0.44, 0.045, n=6, col=(0.18, 0.14, 0.12))
    # 나무 상자 2개 + 켜진 따뜻한 캠핑 랜턴 + 필름통·수첩
    sbox("wood", CX + 1.45, CX + 2.15, YF, YF + 0.48, 174.2, 174.85, (0.54, 0.42, 0.28))
    sbox("wood", CX + 1.55, CX + 2.08, YF + 0.48, YF + 0.86, 174.3, 174.78, (0.48, 0.38, 0.26))
    scol(CX + 1.42, CX + 2.18, YF, YF + 0.88, 174.18, 174.88)
    cyl("metal_dark", (CX + 1.80, YF + 0.86, 174.52), (0, 1, 0), 0.08, 0.09, n=8, col=(0.24, 0.34, 0.26))
    cyl("lamp", (CX + 1.80, YF + 0.94, 174.52), (0, 1, 0), 0.18, 0.075, n=8, col=(1.0, 0.82, 0.48))
    cyl("metal_dark", (CX + 1.80, YF + 1.12, 174.52), (0, 1, 0), 0.06, 0.11, 0.04, n=8, col=(0.24, 0.34, 0.26))
    HERO_LIGHTS.append(dict(pos=[CX + 1.35, YF + 1.45, 174.5], color="#ffb862", range=11.0, energy=1.35, shadow=False))
    # 바닥에 놓인 낡은 수첩과 필름통
    sbox("sign", CX - 1.72, CX - 1.46, YF + 0.04, YF + 0.065, 174.1, 174.38, (0.90, 0.88, 0.80))
    cyl("plastic", (CX - 1.38, YF + 0.04, 174.25), (0, 1, 0), 0.06, 0.022, n=8, col=(0.14, 0.14, 0.15))
    # 동굴 중간 S자 바위 시야 꺾기 격벽 2곳(입구에서 안쪽 방공호 철문이 바로 안 보이고, 바위를 돌아 들어가야 깜짝 발견!)
    # 1) z=171.8 동쪽 돌출 암반(x -108.3..-105.0, 바닥에 묵직히 밀착, 서쪽 통로 폭 2.2m 확보!)
    blob("stone", (CX + 1.35, YF + 1.35, 171.8), (1.75, 2.35, 1.05), sub=2, rough=0.35, seed=771, col=(0.28, 0.29, 0.28))
    blob("stone", (CX + 0.85, YF + 2.95, 171.8), (1.55, 1.25, 0.95), sub=1, rough=0.35, seed=772, col=(0.26, 0.27, 0.27))
    scol(CX - 0.15, CX + 2.8, YF, YF + 3.5, 171.05, 172.55)
    # 2) z=177.2 서쪽 돌출 암반(x -111.0..-107.7, 바닥에 묵직히 밀착, 동쪽 통로 폭 2.2m 확보!)
    blob("stone", (CX - 1.35, YF + 1.35, 177.2), (1.75, 2.35, 1.05), sub=2, rough=0.35, seed=773, col=(0.28, 0.29, 0.28))
    blob("stone", (CX - 0.85, YF + 2.95, 177.2), (1.55, 1.25, 0.95), sub=1, rough=0.35, seed=774, col=(0.26, 0.27, 0.27))
    scol(CX - 2.8, CX + 0.15, YF, YF + 3.5, 176.45, 177.95)
    # 동쪽 바위 벽면 흰 분필 화살표 표시(안쪽 방공호 방향 → +z 가리킴!)
    sbox("sign", CX + 2.52, CX + 2.56, YF + 1.35, YF + 1.41, 178.2, 179.4, (0.90, 0.90, 0.86))
    sbox("sign", CX + 2.52, CX + 2.56, YF + 1.24, YF + 1.52, 179.25, 179.35, (0.90, 0.90, 0.86))

    # ---- E. 2단 전환 격벽(z = 183.0): 산 바위 속에 박힌 콘크리트 벽 + 열리는 녹슨 철문(bunker_door) + 第3観測室 명판!
    swall_z("concrete", 183.0, 0.38, CX - 3.6, CX + 3.6, YF, YF + 3.9,
            holes=[(CX - 0.72, CX + 0.72, YF, YF + 2.18)], col=(0.56, 0.57, 0.54))
    # 철문 강철 프레임 + 열리는 녹슨 철제 방폭문(bunker_door, 기본 열림으로 걸어 들어감!)
    sbox("metal_dark", CX - 0.80, CX - 0.70, YF, YF + 2.24, 182.78, 183.22, (0.28, 0.24, 0.22))
    sbox("metal_dark", CX + 0.70, CX + 0.80, YF, YF + 2.24, 182.78, 183.22, (0.28, 0.24, 0.22))
    sbox("metal_dark", CX - 0.80, CX + 0.80, YF + 2.16, YF + 2.28, 182.78, 183.22, (0.28, 0.24, 0.22))
    _suse("hinge", "bunker_door", (CX - 0.70, YF + 0.02, 183.12), 1.0, 0.0,
          w=1.38, h=2.14, thick=0.07, mat="paint_metal", col=(0.36, 0.40, 0.36),
          toward=(0.0, 0.0, 1.0), angle=1.55, snd="metal", state=True)
    dsub((CX + 1.32, YF + 1.65, 182.79), 0.54, 0.54, rot(math.pi), 48, 2)                       # 第3観測室 명판!
    # 입구 위 붉은 경고 벌크헤드 등
    cyl("lamp", (CX, YF + 2.52, 182.76), (0, 0, -1), 0.10, 0.09, n=8, col=(0.98, 0.44, 0.22))
    HERO_LIGHTS.append(dict(pos=[CX, YF + 2.45, 182.3], color="#ff8844", range=6.5, energy=0.85, shadow=False))

    # ---- F. 2단 깊이 개발된 비밀 공간: 구 방공호·지하 관측실 (第3観測室, x -111.3..-104.7, z 183.2..195.2, y 43.52..46.92)
    bx0, bx1, bz0, bz1 = CX - 3.3, CX + 3.3, 183.2, 195.2
    YT = YF + 3.40
    # 두꺼운 콘크리트 측벽·뒷벽·천장 + 아치 보 4개
    sbox("concrete", bx0 - 0.4, bx0, YF - 0.2, YT + 1.5, bz0, bz1 + 0.5, (0.52, 0.53, 0.50))
    scol(bx0 - 0.4, bx0, YF - 0.2, YT + 0.5, bz0, bz1 + 0.5)
    sbox("concrete", bx1, bx1 + 0.4, YF - 0.2, YT + 1.5, bz0, bz1 + 0.5, (0.52, 0.53, 0.50))
    scol(bx1, bx1 + 0.4, YF - 0.2, YT + 0.5, bz0, bz1 + 0.5)
    sbox("concrete", bx0 - 0.4, bx1 + 0.4, YF - 0.2, YT + 1.5, bz1, bz1 + 0.6, (0.50, 0.51, 0.48))
    scol(bx0 - 0.4, bx1 + 0.4, YF - 0.2, YT + 0.5, bz1, bz1 + 0.6)
    sbox("concrete", bx0 - 0.4, bx1 + 0.4, YT, YT + 2.5, bz0, bz1 + 0.5, (0.48, 0.49, 0.46))
    for rz_ in (185.5, 188.5, 191.5, 194.2):                                                    # 콘크리트 천장 리브 보
        sbox("concrete", bx0, bx1, YT - 0.32, YT, rz_ - 0.16, rz_ + 0.16, (0.46, 0.47, 0.44))
    # 천장 녹슨 환기 덕트 + 배관 파이프 2줄
    cyl("paint_metal", (bx0 + 0.55, YT - 0.45, bz0 + 0.2), (0, 0, 1), 11.6, 0.16, n=10, col=(0.48, 0.46, 0.42))
    for py_ in (YT - 0.55, YT - 0.72):
        cyl("pipe", (bx1 - 0.22, py_, bz0 + 0.2), (0, 0, 1), 11.6, 0.042, n=6, col=(0.44, 0.36, 0.28))
    # 서쪽 벽: 전후 강철 배전반·계측 패널 2대 + 금속 기자재 선반
    for pz_e in (185.8, 187.8):
        sbox("paint_metal", bx0 + 0.02, bx0 + 0.52, YF + 0.02, YF + 1.95, pz_e - 0.65, pz_e + 0.65, (0.34, 0.40, 0.36))
        sbox("plastic", bx0 + 0.52, bx0 + 0.56, YF + 1.25, YF + 1.72, pz_e - 0.48, pz_e + 0.48, (0.16, 0.17, 0.18))
        for dy_g in (1.42, 1.58):
            for dz_g in (-0.30, 0.0, 0.30):
                sbox("lamp", bx0 + 0.55, bx0 + 0.57, YF + dy_g - 0.04, YF + dy_g + 0.04, pz_e + dz_g - 0.04, pz_e + dz_g + 0.04, (0.90, 0.84, 0.66))
        scol(bx0, bx0 + 0.58, YF, YF + 2.0, pz_e - 0.68, pz_e + 0.68)
    sbox("metal_dark", bx0 + 0.05, bx0 + 0.65, YF + 0.02, YF + 1.85, 190.2, 193.4, (0.36, 0.38, 0.36))  # 철제 보관 선반
    scol(bx0, bx0 + 0.68, YF, YF + 1.9, 190.2, 193.4)
    # 동쪽 벽: 긴 나무 측량·지질 조사 탁자 + 펼쳐진 지형도 + 낡은 삼각대·기재 상자 + 철제 의자 2개
    sbox("wood", bx1 - 1.15, bx1 - 0.15, YF + 0.76, YF + 0.82, 186.2, 191.2, (0.50, 0.38, 0.26))
    for lx_ in (bx1 - 1.08, bx1 - 0.22):
        for lz_ in (186.35, 188.7, 191.05):
            sbox("metal_dark", lx_ - 0.03, lx_ + 0.03, YF + 0.02, YF + 0.76, lz_ - 0.03, lz_ + 0.03)
    scol(bx1 - 1.18, bx1 - 0.12, YF, YF + 0.84, 186.18, 191.22)
    sbox("sign", bx1 - 0.98, bx1 - 0.32, YF + 0.82, YF + 0.84, 187.2, 189.2, (0.90, 0.87, 0.78))   # 펼쳐진 지형도
    sbox("wood_dark", bx1 - 0.92, bx1 - 0.42, YF + 0.82, YF + 1.18, 189.8, 190.4, (0.36, 0.28, 0.20))  # 측량기 상자
    for cz_ in (187.6, 189.0):
        sbox("metal_dark", bx1 - 1.65, bx1 - 1.25, YF + 0.44, YF + 0.48, cz_ - 0.20, cz_ + 0.20, (0.32, 0.34, 0.34))
        sbox("metal_dark", bx1 - 1.65, bx1 - 1.59, YF + 0.48, YF + 0.86, cz_ - 0.20, cz_ + 0.20, (0.32, 0.34, 0.34))
    # 바닥 배수구 철제 격자
    sbox("metal_dark", CX - 0.35, CX + 0.35, YF + 0.01, YF + 0.03, 189.2, 190.2, (0.24, 0.24, 0.25))
    # 남쪽 뒷벽(z = 195.0): 더 깊은 미지의 구역으로 통하는 봉인된 원형 밸브 철문!
    sbox("paint_metal", CX - 0.95, CX + 0.95, YF + 0.02, YF + 2.25, bz1 - 0.08, bz1 + 0.02, (0.32, 0.34, 0.33))
    cyl("mail_red", (CX, YF + 1.18, bz1 - 0.14), (0, 0, 1), 0.06, 0.28, n=12)                   # 붉은 잠금 밸브 핸들
    # 천장 보호망 백열등 2기(어둡고 신비로운 방공호 분위기!)
    for lz_ in (186.8, 192.2):
        cyl("metal_dark", (CX, YT - 0.22, lz_), (0, 1, 0), 0.22, 0.12, n=8, col=(0.24, 0.25, 0.25))
        blob("lamp", (CX, YT - 0.28, lz_), (0.11, 0.11, 0.11), sub=1, col=(1.0, 0.86, 0.56))
        HERO_LIGHTS.append(dict(pos=[CX, YT - 0.45, lz_], color="#ffd28a", range=10.5, energy=1.15, shadow=False))
    print(f"[mountain] 2-stage natural cave + underground concrete bunker (第3観測室) built at x={CX}, z=165..195")


# ------------------------------------------------------------------ 4. 메인 산길 + 비밀 숲 미로 + 오두막·여우길·연못 + 빽빽한 산림
def mtn_trails_and_forest():
    """메인 산길(신사 SE 출구 ↔ 중턱 전망대 ↔ 학교) + 비밀 숲 미로(けもの道) + 오두막·여우길·연못 + 빽빽한 숲."""
    # ---- A. 메인 산길(裏山遊歩道, 폭 2.0m): 신사 SE 출구(-126.5, 118) → 稲荷 분기 → 중턱 전망대(-62, 166) → 가드레일 커브(-36, 156) → 학교 서쪽(21, 166 & 21, 199)
    trail_main_w = [(-126.5, 118.0), (-116.0, 128.0), (-102.0, 138.0), (-86.0, 148.0), (-72.0, 158.0), (-62.0, 166.0)]
    trail_main_e = [(-56.0, 164.0), (-46.0, 158.0), (-36.0, 156.0), (-16.0, 162.0), (0.0, 169.0), (12.0, 168.0), (21.5, 166.0)]
    trail_sch_s = [(0.0, 169.0), (6.0, 184.0), (14.0, 196.0), (21.5, 199.0)]
    for tr in (trail_main_w, trail_main_e, trail_sch_s):
        _mtn_ribbon(tr, 2.0, "dirtpath", (0.76, 0.68, 0.56), dy=0.045, step=1.8)
    for sx, sz, yw in ((-101.0, 136.5, 0.6), (-68.5, 165.0, 0.2), (-54.5, 165.5, -0.3), (-14.5, 160.5, 0.4), (20.2, 164.0, 1.4)):
        _mtn_signpost(sx, sz, yw, board=True)
    # 학교 서쪽 뒷마당(2F 30.8m) 연결 돌계단
    y_e0 = hg(19.0, 199.5)
    for k_ in range(8):
        xa = 19.0 + k_ * 0.45; yt = y_e0 + (30.8 - y_e0) * (k_ + 1) / 8
        sbox("stone_cut", xa, xa + 0.48, y_e0 - 0.3, yt, 198.2, 200.8, (0.76, 0.74, 0.70))
    sramp_x(19.0, 22.6, 198.2, 200.8, y_e0 - 0.3, 30.2, y_e0, 30.8, "concrete")

    # ---- B. 비밀 숲 미로 샛길(けもの道, 폭 1.15m) — 모든 비밀 명소를 그물망처럼 연결!
    secret_paths = [
        [(-126.5, 118.0), (-134.0, 134.0), (-128.0, 148.0), (-138.0, 160.0), (-147.0, 168.0)],  # 신사→여우길→불길한 금족지!
        [(-142.0, 174.0), (-126.0, 166.0), (-108.0, 164.0)],                                     # 금족지→자연 동굴 입구!
        [(-86.0, 148.0), (-96.0, 158.0), (-108.0, 164.0)],                                       # 메인 산길→자연 동굴 입구!
        [(-62.0, 169.0), (-78.0, 174.0), (-96.0, 168.0), (-108.0, 164.0)],                       # 중턱 전망대→동굴 입구!
        [(-62.0, 169.0), (-56.0, 188.0), (-42.0, 204.0), (-22.0, 206.0), (-6.0, 196.0), (6.0, 184.0)],  # 남쪽 깊은 숲→비밀기지 오두막!
        [(-16.0, 162.0), (-4.0, 172.0), (6.0, 174.0)],                                           # 잊힌 연못 샛길
    ]
    for sp in secret_paths:
        _mtn_ribbon(sp, 1.15, "dirt", (0.60, 0.56, 0.46), dy=0.035, step=2.0)

    # ---- C. 여우 도리이 길 (稲荷小径, -134, 134 → -128, 148) + お稲荷様 사당
    for k_ in range(7):
        t_ = k_ / 6.0
        tx_ = -134.0 + t_ * 6.0; tz_ = 134.0 + t_ * 12.5
        _torii(tx_, tz_, hg(tx_, tz_), yaw=-0.44, w=2.15, h=2.30, stone=False, tablet=False)
    ix, iz = -127.2, 148.2; yi = hg(ix, iz)
    sbox("stone_cut", ix - 0.85, ix + 0.85, yi - 0.8, yi + 0.55, iz - 0.85, iz + 0.85, SHR_STN)
    sbox("vermilion", ix - 0.48, ix + 0.48, yi + 0.55, yi + 1.48, iz - 0.45, iz + 0.45)
    roof_gable(ix, iz, 0.58, 0.65, yi + 1.48, 0.55, 0.25, 0.2, math.pi / 2, "tile", rafters=False, gutter=False, wave_seg=0)
    scol(ix - 0.88, ix + 0.88, yi - 0.5, yi + 1.9, iz - 0.88, iz + 0.88)
    _stone_lantern(ix + 1.6, iz - 0.9, hg(ix + 1.6, iz - 0.9), lit=True)

    # ---- D. 비밀기지 나무 오두막 (秘密基地, -22.0, 206.0, 걸어 들어감!)
    hx, hz = -22.0, 206.0
    yh = max(hg(hx, hz), hg(hx, hz + 1.9)) + 0.08
    sbox("stone_cut", hx - 2.3, hx + 2.3, yh - 2.8, yh + 0.16, hz - 2.0, hz + 2.0, (0.64, 0.62, 0.58))
    sbox("wood", hx - 2.2, hx + 2.2, yh + 0.12, yh + 0.18, hz - 1.9, hz + 1.9, (0.52, 0.40, 0.28))
    scol(hx - 2.3, hx + 2.3, yh - 2.8, yh + 0.18, hz - 2.0, hz + 2.0, "wood")
    y_ramp0 = hg(hx, hz - 6.0)
    sramp_z(hx - 1.0, hx + 1.0, hz - 6.0, hz - 1.9, y_ramp0 - 1.2, yh - 0.6, y_ramp0 - 0.10, yh + 0.18, "wood")
    swall_z("wood_dark", hz - 1.85, 0.14, hx - 2.2, hx + 2.2, yh + 0.18, yh + 2.65,
            holes=[(hx - 0.60, hx + 0.60, yh + 0.18, yh + 2.20)], col=(0.42, 0.32, 0.22))
    swall_z("wood_dark", hz + 1.85, 0.14, hx - 2.2, hx + 2.2, yh + 0.18, yh + 2.65,
            holes=[(hx - 0.7, hx + 0.7, yh + 1.0, yh + 1.85)], col=(0.42, 0.32, 0.22))
    sbox("glass_clear", hx - 0.7, hx + 0.7, yh + 1.0, yh + 1.85, hz + 1.84, hz + 1.86)
    swall_x("wood_dark", hx - 2.15, 0.14, hz - 1.85, hz + 1.85, yh + 0.18, yh + 2.65, col=(0.42, 0.32, 0.22))
    swall_x("wood_dark", hx + 2.15, 0.14, hz - 1.85, hz + 1.85, yh + 0.18, yh + 2.65, col=(0.42, 0.32, 0.22))
    roof_gable(hx, hz, 2.3, 2.1, yh + 2.65, 0.36, 0.45, 0.35, 0.0, "tin", rafters=False, gutter=False, wave_seg=0)
    _suse("hinge", "mtn_cabin_door", (hx - 0.58, yh + 0.20, hz - 1.85), 1.0, 0.0,
          w=1.12, h=1.96, thick=0.05, mat="wood", col=(0.50, 0.36, 0.24),
          toward=(0.0, 0.0, -1.0), angle=1.55, snd="wood", state=True)
    sbox("wood", hx - 1.8, hx + 1.2, yh + 0.86, yh + 0.92, hz + 0.9, hz + 1.65, (0.62, 0.48, 0.32))
    scol(hx - 1.8, hx + 1.2, yh + 0.18, yh + 0.92, hz + 0.9, hz + 1.65)
    sbox("plastic", hx - 0.4, hx - 0.22, yh + 0.92, yh + 1.02, hz + 1.18, hz + 1.28, (0.12, 0.12, 0.13))
    sbox("plastic", hx - 0.8, hx - 0.35, yh + 0.18, yh + 0.54, hz + 0.2, hz + 0.65, (0.86, 0.70, 0.16))
    decal("hero", (hx - 2.05, yh + 1.48, hz), 2.0, 0.55, rot(math.pi / 2), 25)
    HERO_LIGHTS.append(dict(pos=[hx, yh + 2.15, hz], color="#ffc984", range=6.5, energy=1.05, shadow=False))

    # ---- E. 숲속 잊힌 연못 & 낡은 나무 데크 (忘れ池, 6.0, 174.0)
    px, pz = 6.0, 174.0; yp = hg(px, pz)
    cyl("stone", (px, yp - 0.8, pz), (0, 1, 0), 0.92, 4.6, n=18, col=(0.54, 0.58, 0.52))
    cyl("water", (px, yp + 0.12, pz), (0, 1, 0), 0.04, 4.15, n=18)
    sbox("wood", px - 5.2, px - 1.6, yp + 0.24, yp + 0.34, pz - 0.9, pz + 0.9, (0.50, 0.40, 0.30))
    scol(px - 5.2, px - 1.6, yp - 0.2, yp + 0.34, pz - 0.9, pz + 0.9, "wood")
    for k_, ang in enumerate((0.4, 1.2, 2.1, 3.8, 4.9, 5.7)):
        rx, rz = px + math.cos(ang) * 4.3, pz + math.sin(ang) * 4.3
        blob("stone", (rx, yp + 0.25, rz), (0.65, 0.42, 0.55), sub=1, rough=0.35, seed=910 + k_, col=(0.56, 0.60, 0.52))

    # ---- F. 빽빽한 산림 & 하층 식생 (정말 산속을 헤치고 뒤지는 느낌! 길·동굴·전망 시야·깊은 산 명소는 자동 회피)
    deep_trails = [
        [(-148.0, 174.0), (-166.0, 178.0), (-184.0, 184.0), (-196.0, 172.0), (-202.0, 152.0), (-202.0, 134.0), (-196.0, 118.0)],
        [(-62.0, 169.0), (-72.0, 188.0), (-82.0, 206.0), (-82.0, 212.0), (-52.0, 210.0), (-22.0, 206.0)],
        [(-170.2, 81.2), (-172.0, 86.5), (-173.6, 94.5), (-173.6, 104.0), (-173.0, 116.0), (-168.0, 126.0), (-154.0, 128.0), (-136.0, 128.0), (-134.0, 134.0)],
        [(6.0, 184.0), (14.0, 196.0), (18.0, 212.0)],
    ]
    all_paths = [trail_main_w, trail_main_e, trail_sch_s] + secret_paths + deep_trails + [[(-74.0, 125.0), (-70.0, 138.0), (-56.0, 150.0), (-36.0, 156.0), (-18.0, 162.0), (-8.0, 176.0), (-12.0, 192.0), (-26.0, 200.0)]]
    def _near_trail(x, z, pad=2.8):
        p = np.array([x, z])
        for tr in all_paths:
            P = np.asarray(tr, float)
            for a, b in zip(P[:-1], P[1:]):
                ab = b - a; L2 = float(ab @ ab)
                if L2 < 1e-6: continue
                t = max(0.0, min(1.0, float((p - a) @ ab) / L2))
                if float(np.linalg.norm(p - (a + ab * t))) < pad: return True
        return False

    def _clear_for_tree(x, z):
        # 신사 경내·북동 시야, 중턱 전망대/가드레일 북향 시야, 동굴 입구/지붕, 오두막, 연못, 금족지, 중계철탑, 배수지, 감시탑, 터널 제외
        if -166 <= x <= -114 and 62 <= z <= 122: return False
        if -70 <= x <= -26 and 126 <= z <= 165: return False                                    # 전망대·가드레일 북향 조망 창!
        if -116 <= x <= -100 and 160 <= z <= 198: return False                                  # 동굴 입구·지붕(지붕 위는 별도 소수 배치)
        if math.hypot(x - (-148.0), z - 174.0) < 7.2: return False                              # 금족지 중앙
        if math.hypot(x - (-22.0), z - 206.0) < 5.5: return False                               # 비밀기지 오두막
        if math.hypot(x - 6.0, z - 174.0) < 6.2: return False                                   # 잊힌 연못
        if math.hypot(x - (-196.0), z - 118.0) < 10.5: return False                             # 서쪽 무인 중계 철탑 기지
        if math.hypot(x - (-184.0), z - 184.0) < 10.0: return False                             # 남서쪽 메이지 배수지 유적
        if math.hypot(x - (-82.0), z - 212.0) < 9.5: return False                               # 남쪽 최상부 산림 감시탑
        if -190 <= x <= -160 and 44 <= z <= 74: return False                                    # 고속도로 터널 진입부
        if _near_trail(x, z, 2.7): return False
        return True

    # 빨간 리본 표식 나무 10그루(비밀 샛길 길잡이)
    ribbon_spots = [(-135.2, 141.5), (-138.0, 156.0), (-142.0, 166.0), (-124.0, 164.0), (-102.0, 161.0),
                    (-92.0, 154.0), (-74.0, 171.0), (-52.0, 186.0), (-36.0, 202.0), (-8.0, 194.0)]
    for i_, (tx_, tz_) in enumerate(ribbon_spots):
        _mtn_ribbon_marker(tx_, tz_, seed=920 + i_)

    # 1) 남서 큰 산자락 밀집 숲 (~155그루: 삼나무 65% + 활엽수/단풍 35%) + 서쪽 터널 능선 숲(~30그루)
    rr_f = random.Random(2026)
    ntrees = 0
    for gx_ in np.arange(-214.0, 16.0, 10.5):
        for gz_ in np.arange(130.0, 231.0, 9.5):
            tx_ = float(gx_ + rr_f.uniform(-3.6, 3.6))
            tz_ = float(gz_ + rr_f.uniform(-3.2, 3.2))
            if not _clear_for_tree(tx_, tz_): continue
            y_ = hg(tx_, tz_)
            if rr_f.random() < 0.65:
                _mtn_cedar_lite(tx_, tz_, y_, h=rr_f.uniform(12.5, 18.5), rad=rr_f.uniform(2.0, 2.9), seed=1200 + ntrees)
            else:
                _mtn_broadleaf(tx_, tz_, y_, h=rr_f.uniform(9.5, 13.5), rad=rr_f.uniform(2.3, 3.2), seed=1200 + ntrees, autumn=(rr_f.random() < 0.25))
            ntrees += 1
    # 서쪽 확장 산자락(고속도로 터널 위·뒤 x -214..-172, z 36..128)
    for gx_ in np.arange(-214.0, -172.0, 10.0):
        for gz_ in np.arange(36.0, 126.0, 10.0):
            tx_ = float(gx_ + rr_f.uniform(-3.0, 3.0))
            tz_ = float(gz_ + rr_f.uniform(-3.0, 3.0))
            if not _clear_for_tree(tx_, tz_): continue
            y_ = hg(tx_, tz_)
            if y_ < 20.0: continue
            _mtn_cedar_lite(tx_, tz_, y_, h=rr_f.uniform(13.0, 18.0), rad=rr_f.uniform(2.1, 2.8), seed=2200 + ntrees)
            ntrees += 1

    # 2) 대나무 숲 군락 12곳(신비·미로감 극대화!)
    bamboos = [(-138, 136), (-120, 146), (-154, 158), (-134, 184), (-92, 176), (-76, 188),
               (-56, 200), (-32, 212), (-16, 208), (10, 182), (-44, 180), (-168, 196)]
    for i_, (bx_, bz_) in enumerate(bamboos):
        _mtn_bamboo_clump(bx_, bz_, count=9, seed=970 + i_)

    # 3) 하층 자연 오브젝트(~85개: 이끼 바위 · 쓰러진 통나무 · 양치식물 덤불)
    nprops = 0
    for k_ in range(95):
        px_ = rr_f.uniform(-205.0, 14.0); pz_ = rr_f.uniform(130.0, 228.0)
        if not _clear_for_tree(px_, pz_): continue
        py_ = hg(px_, pz_)
        kind_ = k_ % 3
        if kind_ == 0:                                                                          # 이끼 바위
            blob("stone", (px_, py_ + 0.35, pz_), (rr_f.uniform(0.6, 1.4), rr_f.uniform(0.4, 0.9), rr_f.uniform(0.6, 1.3)),
                 sub=1, rough=0.38, seed=3000 + k_, col=(0.40, 0.46, 0.38))
        elif kind_ == 1:                                                                        # 쓰러진 낡은 통나무(倒木)
            ang_ = rr_f.uniform(0, math.pi)
            cyl("bark", (px_, py_ + 0.16, pz_), (math.cos(ang_), 0.05, math.sin(ang_)), rr_f.uniform(2.4, 4.2), 0.18, 0.14, n=6, col=(0.38, 0.30, 0.22))
        else:                                                                                   # 산속 양치식물·하층 관목 덤불
            blob("leaf", (px_, py_ + 0.42, pz_), (rr_f.uniform(0.8, 1.5), rr_f.uniform(0.45, 0.75), rr_f.uniform(0.8, 1.5)),
                 sub=1, rough=0.40, seed=3100 + k_, colfn=leafcol((0.26, 0.48, 0.22), 0.24))
        nprops += 1

    _block([(-220.0, 126.0), (19.0, 126.0), (19.0, 235.0), (-220.0, 235.0)])
    print(f"[mountain] forest maze built: trees={ntrees}, bamboos={len(bamboos)}, props={nprops}")


# ------------------------------------------------------------------ 5. 고속도로 서쪽 산 터널 갱구 (朝霧トンネル, -179.5, 59.06)
def mtn_highway_tunnel():
    """東の高架(폭 17m, 상판 y=24.59m)가 서쪽 확장 산자락으로 빨려 들어가는 일본 고속도로 쌍굴 산악 터널(朝霧トンネル).
    o=+0.5..-2.3 구간은 자연 지형이 24.59m 아래여서 잔디 침범 없이 2.8m 깊이의 어두운 내부·제트팬·나트륨등이 온전히 보이고,
    갱구 위·양옆은 흙·잔디 언덕과 삼나무 16그루로 뒤쪽 산 능선과 한 덩어리로 이어짐."""
    F = mkface((-179.50, 59.06), (0.87131, -0.49074), 1.0)
    YR = 24.59                                                                                  # 고속도로 노면 높이
    YB = 22.19                                                                                  # 상판 하면 높이
    CONC = (0.64, 0.64, 0.61)
    CONC_DK = (0.50, 0.50, 0.48)

    # ---- A. 하부 콘크리트 교대(橋台) + 좌우 경사 날개 옹벽(翼壁)
    fb(F, "concrete", 0.0, (11.5 + YR) * 0.5, -1.6, 22.8, YR - 11.5, 4.2, CONC_DK)              # 상판 아래 든든한 교대
    for su in (-1, 1):
        # 좌우 외벽 기둥(폭 3.0m) + 3단 경사 날개 옹벽(산비탈에 깊숙이 꽂힘)
        fb(F, "concrete", su * 9.8, 28.4, -1.0, 3.0, 8.2, 3.2, CONC)
        fb(F, "concrete", su * 12.6, 26.8, -1.8, 2.8, 12.6, 4.4, CONC_DK)
        fb(F, "concrete", su * 15.6, 25.0, -2.8, 3.4, 13.0, 5.4, CONC_DK)
        fb(F, "concrete", su * 18.8, 23.0, -4.0, 3.6, 12.0, 6.2, CONC_DK)
        # 갱구 정면 수직 필라스터 리브(일본 터널 갱구 특유의 묵직한 콘크리트 요철)
        fb(F, "concrete", su * 10.6, 28.8, 0.68, 1.1, 10.4, 0.55, (0.70, 0.70, 0.67))

    # ---- B. 중앙 분리 콘크리트 기둥(u = -0.9..+0.9) + 노랑/검정 충돌방지 경고판
    fb(F, "concrete", 0.0, 28.0, -0.9, 1.8, 7.0, 3.0, CONC)
    fb(F, "paint_metal", 0.0, 26.2, 0.63, 1.15, 1.85, 0.06, (0.94, 0.78, 0.14))                 # 노란 충격흡수 경고판
    for sy_ in (25.65, 26.20, 26.75):
        fb(F, "metal_dark", 0.0, sy_, 0.67, 1.05, 0.18, 0.03, (0.16, 0.16, 0.17))               # 검정 가로 띠
    fb(F, "sign", 0.0, 27.65, 0.64, 0.72, 0.42, 0.05, (0.12, 0.52, 0.28))                       # 녹색 방향 반사표지

    # ---- C. 상부 갱구 이마(파사드 벽) + 처마 띠 + 朝霧トンネル 명판(decal 49!)
    fb(F, "concrete", 0.0, 32.35, -1.0, 23.0, 3.2, 3.2, CONC)                                   # 이마 벽(y=30.75..33.95)
    fb(F, "concrete", 0.0, 34.05, 0.15, 23.6, 0.75, 2.2, (0.72, 0.72, 0.69))                    # 상단 돌출 처마 띠
    fb(F, "metal_dark", 0.0, 32.35, 0.62, 6.24, 1.66, 0.08, (0.20, 0.24, 0.22))                 # 명판 금속 테두리
    decal("hero", F.P(0.0, 32.35, 0.675), 6.00, 1.50, rot(F.yaw), 49)                           # 朝霧トンネル 延長 840m!

    # ---- D. 쌍굴(상행 u=-4.6, 하행 u=+4.6, 각 폭 7.4m × 높이 6.1m) 반원 아치 + 제트팬 + 주황 나트륨등 + 암흑 배경막
    for uc in (-4.6, 4.6):
        # 아치 상단 코너 메우기(spandrel) + 둥근 콘크리트 아치 쐐기 7분할
        fb(F, "concrete", uc - 2.95, 30.25, -1.0, 1.65, 1.65, 3.1, CONC)
        fb(F, "concrete", uc + 2.95, 30.25, -1.0, 1.65, 1.65, 3.1, CONC)
        rad_a = 3.70
        for k_ in range(7):
            a0 = math.radians(15 + k_ * 25.0)
            a1 = math.radians(15 + (k_ + 1) * 25.0)
            am = 0.5 * (a0 + a1)
            au = uc + math.cos(am) * (rad_a + 0.35)
            ay = (YR + 2.75) + math.sin(am) * (rad_a * 0.88 + 0.30)
            rr_a = F.r @ Matrix.Rotation(am - math.pi * 0.5, 3, 'Z')
            box("concrete", F.P(au, ay, -1.0), (1.75, 0.75, 3.15), rr_a, (0.58, 0.58, 0.55))
        # 아치 정면 콘크리트 테두리 링
        for k_ in range(9):
            am = math.radians(10 + k_ * 20.0)
            au = uc + math.cos(am) * (rad_a + 0.15)
            ay = (YR + 2.75) + math.sin(am) * (rad_a * 0.88 + 0.15)
            rr_a = F.r @ Matrix.Rotation(am - math.pi * 0.5, 3, 'Z')
            box("concrete", F.P(au, ay, 0.62), (1.40, 0.42, 0.32), rr_a, (0.72, 0.72, 0.69))
        # 내부 양쪽 점검 보도 턱
        for du_ in (-3.35, 3.35):
            fb(F, "concrete", uc + du_, YR + 0.38, -1.1, 0.65, 0.76, 2.8, CONC_DK)
        # 천장 제트팬(ジェットファン) 2기
        for du_ in (-1.35, 1.35):
            cyl("metal_light", F.P(uc + du_, YR + 5.25, -0.35), (-F.n[0], 0.0, -F.n[1]), 1.45, 0.34, n=10, col=(0.56, 0.58, 0.60))
            fb(F, "metal_dark", uc + du_, YR + 5.70, -1.05, 0.12, 0.45, 0.12)
        # 양쪽 아치 어깨 주황색 나트륨 터널등(lamp) + 따뜻한 오렌지 광원!
        for du_ in (-2.55, 2.55):
            for do_ in (-0.45, -1.55):
                fb(F, "lamp", uc + du_, YR + 4.45, do_, 0.22, 0.16, 0.72, (1.0, 0.62, 0.22))
        lp = F.P(uc, YR + 4.2, -1.0)
        HERO_LIGHTS.append(dict(pos=[lp[0], lp[1], lp[2]], color="#ff9c3a", range=14.0, energy=1.6, shadow=False))
        # 터널 내부 칠흑 마감막(o = -2.25, 자연 지형이 24.59m로 올라오기 직전!)
        fb(F, "interior", uc, YR + 3.25, -2.28, 7.6, 6.6, 0.18)

    # ---- E. 터널 지붕 위·뒤쪽 산자락 봉합(갱구 이마 o=+0.68 뒤 o<=-3.2 부터 시작해 명판 가림 0%!)
    for do_, y_top, sd_ in ((-7.2, 37.8, 4101), (-11.0, 40.0, 4102), (-15.0, 42.5, 4103)):
        for su_ in (-9.0, 0.0, 9.0):
            p_ = F.P(su_, y_top - 2.2, do_)
            blob("grass", p_, (8.0, 3.6, 4.2), sub=2, rough=0.28, seed=sd_ + int(su_), col=(0.36, 0.50, 0.29))
    # 갱구 상단 뒤 암반 노출 바위 몇 개(처마 뒤쪽 o=-3.8)
    for su_, do_, sd_ in ((-10.5, -3.8, 4120), (10.5, -3.8, 4121), (-4.0, -4.4, 4122), (4.5, -4.4, 4123)):
        blob("stone", F.P(su_, 35.4, do_), (2.2, 1.4, 1.8), sub=1, rough=0.36, seed=sd_, col=(0.40, 0.44, 0.37))
    # 갱구 바로 위·양옆 산자락 삼나무 16그루(고속도로가 울창한 숲속 산으로 빨려 들어가는 풍경!)
    rr_t = random.Random(4200)
    for k_ in range(16):
        tu_ = rr_t.uniform(-16.5, 16.5)
        to_ = rr_t.uniform(-4.8, -14.5)
        tp = F.P(tu_, 0.0, to_)
        ty_ = max(hg(tp[0], tp[2]), 34.6 + (-to_ - 4.0) * 0.45) if abs(tu_) < 12.5 else hg(tp[0], tp[2])
        _mtn_cedar_lite(tp[0], tp[2], ty_, h=rr_t.uniform(12.5, 17.5), rad=rr_t.uniform(2.0, 2.7), seed=4300 + k_)

    print("[mountain] expressway twin-bore tunnel (朝霧トンネル) built at (-179.5, 59.06) y_road=24.59")


# ------------------------------------------------------------------ 6. 고속도로 상판 디테일 + 고가 하부 관리자 점검 통로(高架下管理通路) → 산 연결
def mtn_highway_details():
    """1) 東の高架 상판(pt[36]..pt[332]): 중앙분리대 방호벽·차선(노란 중앙선·흰 점선·갓길선)·Y자형 양팔 고속도로 가로등·방음벽 갓 레일.
       2) 고가 하부 관리자 전용 공중 점검 통로(点検キャットウォーク, 일반인 통행로 아닌 관계자 외 출입금지 시설):
          교각 #7 옆 지상 관리문(hw_maint_gate) → 2단 철제 점검 계단 → 고가 하면 공중 그레이팅 보행로(길이 46m, 높이 y=19.05→20.04m,
          H빔 행거·케이블 트레이·분전함·벌크헤드 등·안전난간) → 朝霧トンネル 교대 측면 철제문(hw_tunnel_exit) → 아사기리산 서쪽 관리 샛길 연결!"""
    plan_path = os.path.join(DIR, "../../../docs/design/plan", f"plan_{VER}.json")
    if not os.path.exists(plan_path):
        print("[mountain] skip highway details: plan json not found", plan_path)
        return
    hw = json.load(open(plan_path))["highway"]
    pts = np.asarray(hw["pts"], float)
    hs = np.asarray(hw["h"], float)
    n_pts = len(pts)

    # ---- A. 상판 디테일 (i = 36 .. 332, 강 위 ~ 朝霧トンネル 갱구 앞)
    i0, i1 = 36, min(333, n_pts - 1)
    idxs = list(range(i0, i1 + 1, 2))
    if idxs[-1] != i1: idxs.append(i1)

    def _hw_frame(i):
        j0, j1 = max(0, i - 1), min(n_pts - 1, i + 1)
        t = pts[j1] - pts[j0]
        t /= (np.linalg.norm(t) + 1e-9)                                                         # SW 진행 방향
        r = np.array([t[1], -t[0]])                                                             # 진행 왼쪽(SE, 신사 쪽 +u)
        return pts[i], t, r, float(hs[i])

    # 1) 중앙 분리대 콘크리트 방호벽(w=0.56, h=0.84) + 노면 차선(중앙 노란 2줄, 편도 점선, 갓길 실선)
    def _strip_ribbon(u_off, w, y_off, mat, col, dashed=False):
        hw_ = w * 0.5
        for k_ in range(len(idxs) - 1):
            if dashed and (k_ % 4 >= 2): continue                                               # 6m 선 / 6m 틈 점선
            p0, _, r0, y0 = _hw_frame(idxs[k_])
            p1, _, r1, y1 = _hw_frame(idxs[k_ + 1])
            c0 = p0 + r0 * u_off; c1 = p1 + r1 * u_off
            vs = [
                Vector((c0[0] - r0[0] * hw_, y0 + y_off, c0[1] - r0[1] * hw_)),
                Vector((c0[0] + r0[0] * hw_, y0 + y_off, c0[1] + r0[1] * hw_)),
                Vector((c1[0] + r1[0] * hw_, y1 + y_off, c1[1] + r1[1] * hw_)),
                Vector((c1[0] - r1[0] * hw_, y1 + y_off, c1[1] - r1[1] * hw_)),
            ]
            prim(mat, vs, [(0, 1, 2, 3)], col)

    _strip_ribbon(-0.48, 0.14, 0.045, "sign", (0.94, 0.74, 0.14))                               # 중앙 노란 실선(북서)
    _strip_ribbon(+0.48, 0.14, 0.045, "sign", (0.94, 0.74, 0.14))                               # 중앙 노란 실선(남동)
    _strip_ribbon(-4.15, 0.16, 0.045, "sign", (0.94, 0.94, 0.92), dashed=True)                  # 북서 1·2차선 점선
    _strip_ribbon(+4.15, 0.16, 0.045, "sign", (0.94, 0.94, 0.92), dashed=True)                  # 남동 1·2차선 점선
    _strip_ribbon(-7.45, 0.16, 0.045, "sign", (0.94, 0.94, 0.92))                               # 갓길 실선(북서)
    _strip_ribbon(+7.45, 0.16, 0.045, "sign", (0.94, 0.94, 0.92))                               # 갓길 실선(남동)

    # 중앙 분리대 콘크리트 방호벽(연속 상자) + 28m 간격 Y자 양팔 고속도로 나트륨 가로등!
    nlamp = 0
    for k_ in range(len(idxs) - 1):
        p0, t0, r0, y0 = _hw_frame(idxs[k_])
        p1, _, r1, y1 = _hw_frame(idxs[k_ + 1])
        seg = p1 - p0; L_ = float(np.linalg.norm(seg))
        if L_ < 0.1: continue
        mid = 0.5 * (p0 + p1); ym = 0.5 * (y0 + y1)
        f_m = mkface((mid[0], mid[1]), (r0[0], r0[1]), 1.0)
        fb(f_m, "concrete", 0.0, ym + 0.42, 0.0, L_ + 0.08, 0.84, 0.54, (0.72, 0.72, 0.69))     # 중앙 분리벽
        # 6m 간격 짙은 녹색 눈부심 방지판(遮光板)
        if k_ % 2 == 0:
            fb(f_m, "metal_dark", 0.0, ym + 1.04, 0.0, 0.18, 0.42, 0.06, (0.14, 0.34, 0.22))
        # 양쪽 방음벽 상단 알루미늄 갓 레일
        for su_ in (-8.45, 8.45):
            fb(f_m, "metal_light", 0.0, ym + 1.85, su_, L_ + 0.08, 0.10, 0.14, (0.74, 0.76, 0.78))
        # 28m 마다 중앙 분리대 Y자 양팔 가로등(고속도로 나트륨등)
        if k_ % 10 == 4:
            cyl("metal_light", (mid[0], ym + 0.80, mid[1]), (0, 1, 0), 7.4, 0.10, 0.07, n=8, col=(0.74, 0.76, 0.78))
            for su_ in (-1, 1):
                arm_d = (r0[0] * su_ * 0.92, 0.38, r0[1] * su_ * 0.92)
                cyl("metal_light", (mid[0], ym + 7.75, mid[1]), arm_d, 2.05, 0.045, n=6, col=(0.76, 0.78, 0.80))
                lx_ = mid[0] + r0[0] * su_ * 1.95; lz_ = mid[1] + r0[1] * su_ * 1.95; ly_ = ym + 8.48
                box("metal_light", (lx_, ly_, lz_), (0.85, 0.14, 0.36), f_m.r, (0.78, 0.80, 0.82))
                box("lamp", (lx_, ly_ - 0.08, lz_), (0.68, 0.05, 0.24), f_m.r, (1.0, 0.74, 0.34))
            nlamp += 1

    # ---- B. 고가 하부 관리자·관계자 전용 공중 점검 통로(高架下管理通路 / 点検キャットウォーク) → 산자락 연결!
    STEEL = (0.34, 0.38, 0.40)
    GRATE = (0.28, 0.31, 0.33)
    RAIL_C = (0.76, 0.78, 0.80)
    CW = 1.85                                                                                   # 공중 통로 폭(사람 넉넉히 통과)

    def _cat_span(p0, y0, p1, y1, w=CW, rails=(True, True), hang_y0=None, hang_y1=None, steps=0, rpad=(0.0, 0.0)):
        """두 점 사이 회전된 철제 그레이팅 보행로/계단 + 충돌(hramp) + 양쪽 안전 난간 + 고가 현수 H빔."""
        dx, dz = p1[0] - p0[0], p1[1] - p0[1]
        L_ = math.hypot(dx, dz)
        if L_ < 0.1: return
        F_ = mkface((p0[0], p0[1]), (dx / L_, dz / L_), 1.0)
        hw_ = w * 0.5
        # 바닥 판(경사면이면 계단 발판도 함께 그려 visually 설득력 있게!)
        if steps > 0:
            dy_ = (y1 - y0) / steps; do_ = L_ / steps
            for s_ in range(steps):
                yt_ = y0 + (s_ + 1) * dy_
                fb(F_, "metal_dark", 0.0, yt_ - 0.05, (s_ + 0.5) * do_, w, 0.08, do_ + 0.04, GRATE)
            # 양쪽 철제 계단 스트링거(옆판)
            pitch = -math.atan2(y1 - y0, L_)
            for su_ in (-hw_ - 0.04, hw_ + 0.04):
                fb(F_, "metal_dark", su_, 0.5 * (y0 + y1) - 0.08, 0.5 * L_, 0.07, 0.24, math.hypot(L_, y1 - y0) + 0.1, STEEL, rx=pitch)
        else:
            pitch = -math.atan2(y1 - y0, L_)
            fb(F_, "metal_dark", 0.0, 0.5 * (y0 + y1) - 0.06, 0.5 * L_, w, 0.12, math.hypot(L_, y1 - y0) + 0.06, GRATE, rx=pitch)
            for su_ in (-hw_ - 0.04, hw_ + 0.04):
                fb(F_, "metal_dark", su_, 0.5 * (y0 + y1) - 0.10, 0.5 * L_, 0.08, 0.20, math.hypot(L_, y1 - y0) + 0.06, STEEL, rx=pitch)
        # 매끄러운 경사 충돌(hramp)
        hramp(F_, -hw_, hw_, 0.0, L_, y0 - 0.18, y0, y1, "metal", y1 - 0.18)
        # 양쪽 1.08m 철제 안전 난간 + 난간 충돌(90° 꺾임 참 진입부는 rpad 만큼 물려 통로 개방!)
        ra0, ra1 = rpad[0], L_ - rpad[1]
        if ra1 > ra0 + 0.2:
            ya_r = y0 + (y1 - y0) * (ra0 / L_); yb_r = y0 + (y1 - y0) * (ra1 / L_)
            for side_i, on in enumerate(rails):
                if not on: continue
                su_ = -hw_ + 0.06 if side_i == 0 else hw_ - 0.06
                a_ = F_.P(su_, ya_r, ra0); b_ = F_.P(su_, yb_r, ra1)
                _pipe_rail(a_, b_, h=1.08, posts=1.8, col=RAIL_C)
                hramp(F_, su_ - 0.08, su_ + 0.08, ra0, ra1, ya_r, ya_r + 1.08, yb_r + 1.08, None, yb_r)
        # 위쪽 고가 하면까지 매달아 주는 강철 현수 H빔(hang_y 지정 시)
        if hang_y0 is not None:
            for su_ in (-hw_, hw_):
                pa = F_.P(su_, y0 - 0.10, 0.25)
                cyl("metal_dark", pa, (0, 1, 0), max(0.3, hang_y0 - y0 + 0.25), 0.055, n=6, col=STEEL)
        if hang_y1 is not None:
            for su_ in (-hw_, hw_):
                pb = F_.P(su_, y1 - 0.10, L_ - 0.25)
                cyl("metal_dark", pb, (0, 1, 0), max(0.3, hang_y1 - y1 + 0.25), 0.055, n=6, col=STEEL)

    # 1) 공중 점검 보행로 본선: pt[295] → pt[331] (SE 3.8m 오프셋, 전 구간 건물·교각 충돌 0건 수학 검증!)
    cat_idxs = list(range(295, 332, 3))
    if cat_idxs[-1] != 331: cat_idxs.append(331)
    cat_pts = []
    for ci in cat_idxs:
        p_, _, r_, y_ = _hw_frame(ci)
        q_ = p_ + r_ * 3.8
        cat_pts.append((float(q_[0]), float(q_[1]), float(y_ - 6.05), float(y_ - 2.40), r_))

    for k_ in range(len(cat_pts) - 1):
        x0_, z0_, wy0, u0_, r0_ = cat_pts[k_]
        x1_, z1_, wy1, u1_, r1_ = cat_pts[k_ + 1]
        rp_ = (1.15 if k_ == 0 else 0.0, 1.15 if k_ == len(cat_pts) - 2 else 0.0)
        _cat_span((x0_, z0_), wy0, (x1_, z1_), wy1, w=CW, rails=(True, True),
                  hang_y0=(u0_ if k_ % 2 == 0 else None), hang_y1=(u1_ if k_ == len(cat_pts) - 2 else None), rpad=rp_)
        # 천장(고가 하면 바로 아래) 굵은 전력 케이블 트레이 + 배관 파이프 2줄
        cyl("metal_dark", (x0_, u0_ - 0.28, z0_), (x1_ - x0_, u1_ - u0_, z1_ - z0_), math.hypot(x1_ - x0_, z1_ - z0_), 0.08, n=6, col=(0.30, 0.32, 0.34))
        cyl("pipe", (x0_ + r0_[0] * 0.45, u0_ - 0.32, z0_ + r0_[1] * 0.45), (x1_ - x0_, u1_ - u0_, z1_ - z0_), math.hypot(x1_ - x0_, z1_ - z0_), 0.045, n=6, col=(0.48, 0.42, 0.34))
        # 매 3구간마다 따뜻한 노랑 철망 벌크헤드 등 + 점검 분전함
        if k_ % 3 == 1:
            mx_, mz_, my_ = 0.5 * (x0_ + x1_), 0.5 * (z0_ + z1_), 0.5 * (u0_ + u1_) - 0.35
            blob("lamp", (mx_, my_, mz_), (0.14, 0.11, 0.14), sub=1, col=(1.0, 0.84, 0.44))
            HERO_LIGHTS.append(dict(pos=[mx_, my_ - 0.25, mz_], color="#ffd078", range=11.0, energy=1.1, shadow=False))
        if k_ in (3, 8, 12):
            f_bx = mkface((x0_ - r0_[0] * 0.82, z0_ - r0_[1] * 0.82), (r0_[0], r0_[1]), 1.0)
            fb(f_bx, "paint_metal", 0.0, wy0 + 1.25, 0.0, 0.55, 0.72, 0.26, (0.68, 0.70, 0.68))

    # 2) 지상 진입 2단 철제 점검 계단(교각 #8 북쪽 공터 -156.8, 39.1 → 중참 -152.2, 34.5 y=15.4 → 보행로 시점 -146.6, 40.14 y=17.9)
    # 고가 아래 부지 경계 fence 가 계단 진입부를 막지 않도록 HERO_POLY 로 깔끔히 절개!
    HERO_POLY.append([[-160.0, 32.0], [-145.0, 32.0], [-145.0, 44.0], [-160.0, 44.0]])
    p_top = (cat_pts[0][0], cat_pts[0][1]); y_top = cat_pts[0][2]
    p_mid = (-152.2, 34.5); y_mid = 15.40
    p_bot = (-156.8, 39.1); y_bot = hg(p_bot[0], p_bot[1])
    # 중참 모서리(-150.75, 35.95) & (-153.65, 35.95) 바깥쪽에서 수평 도달 → 단차 0mm!
    _cat_span((-150.7, 36.0), y_mid, (-147.9, 38.8), y_top, w=1.75, rails=(True, True), steps=14, rpad=(0.35, 0.35))
    _cat_span(p_bot, y_bot - 0.25, (-153.7, 36.0), y_mid, w=1.75, rails=(True, True), steps=14, rpad=(0.75, 0.35))
    # 상부 착지 참 + 중참 플랫폼(강철 기둥 지지!)
    for (px_, pz_), py_, hw_p in ((p_top, y_top, 1.30), (p_mid, y_mid, 1.45)):
        sbox("metal_dark", px_ - hw_p, px_ + hw_p, py_ - 0.14, py_, pz_ - hw_p, pz_ + hw_p, GRATE)
        scol(px_ - hw_p, px_ + hw_p, py_ - 0.18, py_, pz_ - hw_p, pz_ + hw_p, "metal")
        for sx_ in (-hw_p + 0.12, hw_p - 0.12):
            for sz_ in (-hw_p + 0.12, hw_p - 0.12):
                gy_ = hg(px_ + sx_, pz_ + sz_)
                cyl("metal_dark", (px_ + sx_, gy_ - 0.3, pz_ + sz_), (0, 1, 0), py_ - gy_ + 0.25, 0.065, n=6, col=STEEL)
    # 지상 진입부 철망 문틀(계단 앞 1.45m 이격, 문 폭 2.0m 확보!) + 열리는 철제 관리문(hw_maint_gate) + 関係者以外立入禁止 표지(50, 0)!
    dx_g, dz_g = p_bot[0] - p_mid[0], p_bot[1] - p_mid[1]; Lg_ = math.hypot(dx_g, dz_g)
    fg = mkface((p_bot[0] + dx_g / Lg_ * 1.45, p_bot[1] + dz_g / Lg_ * 1.45), (dx_g / Lg_, dz_g / Lg_), 1.0)
    for su_ in (-1.12, 1.12):
        fb(fg, "metal_dark", su_, y_bot + 1.15, 0.0, 0.10, 2.30, 0.10, STEEL)
        hcol(fg, su_ - 0.08, su_ + 0.08, -0.08, 0.08, y_bot, y_bot + 2.3)
    fb(fg, "metal_dark", 0.0, y_bot + 2.25, 0.0, 2.34, 0.10, 0.10, STEEL)
    p_hinge = fg.P(-1.02, y_bot + 0.02, 0.0)
    _suse("hinge", "hw_maint_gate", p_hinge, fg.t[0], fg.t[1],
          w=1.96, h=2.12, thick=0.05, mat="metal_fine_dark", col=(0.45, 0.48, 0.50),
          toward=(fg.n[0], 0.0, fg.n[1]), angle=1.55, snd="metal", state=True)
    # 関係者以外立入禁止 경고 표지판(문 옆 기둥)
    fb(fg, "paint_metal", 1.58, y_bot + 1.48, 0.0, 0.72, 0.72, 0.04, (0.95, 0.80, 0.14))
    dsub(fg.P(1.58, y_bot + 1.48, 0.026), 0.66, 0.66, rot(fg.yaw), 50, 0)                       # 関係者以外立入禁止!
    cyl("metal_dark", fg.P(1.58, y_bot - 0.1, 0.0), (0, 1, 0), 1.90, 0.035, n=6, col=STEEL)
    HERO_LIGHTS.append(dict(pos=list(fg.P(0.0, y_bot + 2.5, 0.3)), color="#ffd888", range=9.0, energy=1.0, shadow=False))

    # 3) 터널 교대 앞쪽(날개 옹벽 밖 o=+2.8 라인!) 산쪽 연결 교량(p_end → p_turn -169.2, 72.0 → 산비탈 착지 -170.2, 81.2) + 철제문 + 산길 연결!
    p_end = (cat_pts[-1][0], cat_pts[-1][1]); y_end = cat_pts[-1][2]
    p_turn = (-169.2, 72.0); y_turn = 19.10
    p_mtn = (-170.2, 81.2); y_mtn = hg(p_mtn[0], p_mtn[1]) + 0.04
    for (px_, pz_), py_ in ((p_end, y_end), (p_turn, y_turn)):
        sbox("metal_dark", px_ - 1.25, px_ + 1.25, py_ - 0.14, py_, pz_ - 1.25, pz_ + 1.25, GRATE)
        scol(px_ - 1.25, px_ + 1.25, py_ - 0.18, py_, pz_ - 1.25, pz_ + 1.25, "metal")
        for ox_ in (-1.05, 1.05):
            for oz_ in (-1.05, 1.05):
                gy_ = hg(px_ + ox_, pz_ + oz_)
                if py_ - gy_ > 0.3:
                    cyl("metal_dark", (px_ + ox_, gy_ - 0.3, pz_ + oz_), (0, 1, 0), py_ - gy_ + 0.25, 0.065, n=6, col=STEEL)
    _cat_span(p_end, y_end, p_turn, y_turn, w=1.85, rails=(True, True), rpad=(1.25, 1.25))
    _cat_span(p_turn, y_turn, p_mtn, y_mtn, w=1.85, rails=(True, True), rpad=(1.25, 0.25))
    # 산비탈 착지점 철제 출구 문틀(hw_tunnel_exit) + 関係者以外立入禁止 표지
    fe = mkface((p_mtn[0], p_mtn[1] + 1.0), (0.0, 1.0), 1.0)
    for su_ in (-1.12, 1.12):
        fb(fe, "metal_dark", su_, y_mtn + 1.15, 0.0, 0.10, 2.30, 0.10, STEEL)
        hcol(fe, su_ - 0.08, su_ + 0.08, -0.08, 0.08, y_mtn - 0.2, y_mtn + 2.3)
    fb(fe, "metal_dark", 0.0, y_mtn + 2.25, 0.0, 2.34, 0.10, 0.10, STEEL)
    _suse("hinge", "hw_tunnel_exit", fe.P(-1.02, y_mtn + 0.02, 0.0), fe.t[0], fe.t[1],
          w=1.96, h=2.12, thick=0.05, mat="metal_fine_dark", col=(0.45, 0.48, 0.50),
          toward=(0.0, 0.0, 1.0), angle=1.55, snd="metal", state=True)
    fb(fe, "paint_metal", 1.58, y_mtn + 1.45, 0.0, 0.68, 0.68, 0.04, (0.95, 0.80, 0.14))
    dsub(fe.P(1.58, y_mtn + 1.45, 0.026), 0.62, 0.62, rot(fe.yaw), 50, 0)
    dsub(fe.P(1.58, y_mtn + 1.45, -0.026), 0.62, 0.62, rot(fe.yaw + math.pi), 50, 0)
    # 산비탈 착지 → 신사 서쪽 석축(-173.7) 바깥 완만한 등고선을 따라 아사기리산 서쪽 관리 샛길(保守管理道)로 여우길·금족지까지 자연 연결!
    maint_trail = [(-170.2, 81.2), (-172.0, 86.5), (-173.6, 94.5), (-173.6, 104.0), (-173.0, 116.0), (-168.0, 126.0), (-154.0, 128.0), (-136.0, 128.0), (-134.0, 134.0)]
    _mtn_ribbon(maint_trail, 1.55, "dirtpath", (0.68, 0.62, 0.50), dy=0.045, step=1.8)
    _mtn_signpost(-168.0, 84.5, 0.3, board=True)
    print(f"[mountain] highway details (lamps={nlamp}) + underside maintenance catwalk ({len(cat_pts)} nodes) -> mountain trail built")


# ------------------------------------------------------------------ 7. 산 공간 100% 활용: 깊은 산속 명소 4곳 + 순환 탐험 루프
def mtn_deep_landmarks():
    """아사기리산 서남·남·동남 남은 빈 구역을 100% 채우는 탐험 명소 4곳 & 거미줄 순환 산길:
      1) 서쪽 터널 위 능선 무인 중계 철탑 기지(朝霧無線中継所, -196, 118, y=57.6m): 22m 홍백 격자 철탑·파라볼라·중계기실
      2) 남서쪽 깊은 숲 메이지 41년 벽돌 배수지 유적 & 계곡 나무다리(旧朝霧配水池跡 · 渓谷木橋, -184, 184, y=54.3m)
      3) 남쪽 최상부 산림 감시 망루(山林監視所, -82, 212, 데크 y=61.8m): 외계단으로 직접 올라가는 지도 최고 360° 전망대!
      4) 동남쪽 학교 뒤 대나무 터널 & 이끼 석불길(竹林の小径 · 苔石仏, (-6,196)→(6,184)→(14,196)→(18,212))."""
    # ---- A. 서쪽·남쪽·동남 순환 샛길 리본
    loop_w = [(-148.0, 174.0), (-166.0, 178.0), (-184.0, 181.0), (-178.0, 198.0), (-186.0, 215.0), (-200.0, 215.0), (-202.0, 190.0), (-202.0, 150.0), (-202.0, 134.0), (-196.0, 118.0)]
    loop_s = [(-62.0, 169.0), (-72.0, 188.0), (-82.0, 206.0), (-82.0, 212.0), (-52.0, 210.0), (-22.0, 206.0)]
    loop_se = [(6.0, 184.0), (14.0, 196.0), (18.0, 212.0)]
    for lp in (loop_w, loop_s, loop_se):
        _mtn_ribbon(lp, 1.35, "dirtpath", (0.64, 0.58, 0.48), dy=0.04, step=1.8)

    # ---- B. 서쪽 능선 무인 중계 철탑 기지 (朝霧無線中継所, -196, 118, y ≈ 57.6m)
    rx, rz = -196.0, 118.0; yr = hg(rx, rz) + 0.15
    # 콘크리트 기초 패드(10 × 10m) + 남쪽 진입 완만 경사로
    sbox("concrete", rx - 5.2, rx + 5.2, yr - 3.8, yr, rz - 5.2, rz + 5.2, (0.62, 0.63, 0.60))
    scol(rx - 5.2, rx + 5.2, yr - 3.8, yr, rz - 5.2, rz + 5.2, "concrete")
    sramp_z(rx - 1.6, rx + 1.6, rz + 5.2, rz + 8.5, yr - 2.0, hg(rx, rz + 8.5) - 1.2, yr, hg(rx, rz + 8.5) + 0.05, "concrete")
    # 22m 홍백 격자 통신 철탑(紅白鉄塔, 4단 빨강/하양 교차!)
    H_T = 22.0
    for seg_i in range(4):
        y0_ = yr + seg_i * (H_T / 4.0); y1_ = yr + (seg_i + 1) * (H_T / 4.0)
        w0_ = 2.1 * (1.0 - seg_i * 0.18); w1_ = 2.1 * (1.0 - (seg_i + 1) * 0.18)
        col_t = (0.88, 0.18, 0.16) if seg_i % 2 == 0 else (0.95, 0.95, 0.93)
        mat_t = "mail_red" if seg_i % 2 == 0 else "car_paint"
        for sx_ in (-1, 1):
            for sz_ in (-1, 1):
                p0_ = Vector((rx - 1.2 + sx_ * w0_, y0_, rz - 1.0 + sz_ * w0_))
                p1_ = Vector((rx - 1.2 + sx_ * w1_, y1_, rz - 1.0 + sz_ * w1_))
                cyl(mat_t, p0_, p1_ - p0_, (p1_ - p0_).length, 0.085, 0.075, n=6, col=col_t)
        # 수평 사각 띠 + X 브레이스
        for sy_ in (y0_ + 0.3, y1_ - 0.15):
            wf_ = w0_ + (w1_ - w0_) * ((sy_ - y0_) / (y1_ - y0_))
            for a_, b_ in (
                ((rx - 1.2 - wf_, sy_, rz - 1.0 - wf_), (rx - 1.2 + wf_, sy_, rz - 1.0 - wf_)),
                ((rx - 1.2 + wf_, sy_, rz - 1.0 - wf_), (rx - 1.2 + wf_, sy_, rz - 1.0 + wf_)),
                ((rx - 1.2 + wf_, sy_, rz - 1.0 + wf_), (rx - 1.2 - wf_, sy_, rz - 1.0 + wf_)),
                ((rx - 1.2 - wf_, sy_, rz - 1.0 + wf_), (rx - 1.2 - wf_, sy_, rz - 1.0 - wf_)),
            ):
                va_, vb_ = Vector(a_), Vector(b_)
                cyl(mat_t, va_, vb_ - va_, (vb_ - va_).length, 0.045, n=5, col=col_t)
    # 상단 파라볼라 안테나 2기 + 붉은 항공장애등!
    for py_a, ang_a in ((yr + 17.5, 0.4), (yr + 19.8, -0.5)):
        cyl("car_paint", (rx - 0.3, py_a, rz - 1.0), (math.cos(ang_a), 0.1, math.sin(ang_a)), 0.45, 0.95, 0.12, n=12, col=(0.94, 0.94, 0.92))
    cyl("metal_light", (rx - 1.2, yr + H_T, rz - 1.0), (0, 1, 0), 3.2, 0.045, 0.015, n=6)
    blob("lamp", (rx - 1.2, yr + H_T + 3.25, rz - 1.0), (0.20, 0.20, 0.20), sub=1, col=(1.0, 0.16, 0.12))
    scol(rx - 3.3, rx + 0.9, yr, yr + 4.0, rz - 3.1, rz + 1.1)
    # 무인 중계기실(콘크리트 소형 기기실 + 철문 + 실외기 + 朝霧無線中継所 표지 50, 1)
    sbox("concrete", rx + 1.6, rx + 4.8, yr, yr + 2.9, rz - 2.6, rz + 1.6, (0.74, 0.75, 0.72))
    scol(rx + 1.6, rx + 4.8, yr, yr + 3.0, rz - 2.6, rz + 1.6)
    sbox("metal_dark", rx + 2.4, rx + 3.6, yr, yr + 2.05, rz + 1.56, rz + 1.66, (0.34, 0.38, 0.40))
    dsub((rx + 4.15, yr + 1.55, rz + 1.63), 0.62, 0.62, rot(0.0), 50, 1)                        # 朝霧無線中継所!
    # 둘레 안전 난간(남쪽 진입부만 개방)
    for a_, b_ in (
        ((rx - 5.0, yr, rz - 5.0), (rx + 5.0, yr, rz - 5.0)),
        ((rx - 5.0, yr, rz - 5.0), (rx - 5.0, yr, rz + 5.0)),
        ((rx + 5.0, yr, rz - 5.0), (rx + 5.0, yr, rz + 5.0)),
    ):
        _pipe_rail(a_, b_, h=1.10, posts=2.0, col=(0.56, 0.58, 0.60))

    # ---- C. 남서쪽 깊은 숲 메이지 벽돌 배수지 유적 & 계곡 나무다리 (旧朝霧配水池跡 · 渓谷木橋, -184, 184, y ≈ 54.3m)
    mx, mz = -184.0, 184.0; ym = hg(mx, mz)
    # 붉은 벽돌 반지하 배수지 구조물(폭 9.6m × 깊이 6.4m, 정면 북동향 3연 아치!)
    sbox("brick", mx - 4.8, mx + 4.8, ym - 1.2, ym + 3.3, mz + 1.5, mz + 7.5, (0.58, 0.30, 0.22))
    sbox("concrete", mx - 5.1, mx + 5.1, ym + 3.25, ym + 3.55, mz + 1.3, mz + 7.7, (0.56, 0.58, 0.54))
    scol(mx - 4.9, mx + 4.9, ym - 1.0, ym + 3.6, mz + 1.4, mz + 7.6)
    # 지붕 위 이끼·풀 봉분
    blob("grass", (mx, ym + 4.1, mz + 4.8), (5.4, 1.35, 3.6), sub=2, rough=0.32, seed=4401, col=(0.34, 0.48, 0.28))
    # 3연 아치 요철 벽감 + 가운데 녹슨 철제 문 + 양옆 원형 제수밸브
    for dx_a in (-2.8, 0.0, 2.8):
        sbox("interior", mx + dx_a - 0.85, mx + dx_a + 0.85, ym + 0.1, ym + 2.35, mz + 1.38, mz + 1.54)
        sbox("stone_cut", mx + dx_a - 1.05, mx + dx_a + 1.05, ym + 2.35, ym + 2.60, mz + 1.32, mz + 1.56, (0.64, 0.63, 0.58))
    sbox("paint_metal", mx - 0.78, mx + 0.78, ym + 0.12, ym + 2.28, mz + 1.35, mz + 1.44, (0.34, 0.24, 0.20))  # 녹슨 옛 철문
    for vx_ in (-2.8, 2.8):
        cyl("metal_dark", (mx + vx_, ym + 0.75, mz + 0.6), (0, 1, 0), 0.75, 0.10, n=8, col=(0.36, 0.28, 0.24))
        cyl("mail_red", (mx + vx_, ym + 1.50, mz + 0.6), (0, 1, 0), 0.06, 0.30, n=12, col=(0.56, 0.22, 0.16))
    # 旧朝霧配水池 明治41年 안내판(50, 3)
    cyl("wood_dark", (mx + 4.2, ym - 0.2, mz - 0.4), (0, 1, 0), 1.65, 0.04, n=6)
    box("wood_dark", (mx + 4.2, ym + 1.25, mz - 0.4), (0.68, 0.68, 0.05), rot(0.0), (0.42, 0.34, 0.24))
    dsub((mx + 4.2, ym + 1.25, mz - 0.432), 0.62, 0.62, rot(math.pi), 50, 3)                     # 旧朝霧配水池 明治41年!
    # 배수지 앞 계곡 물웅덩이 & 낡은 나무 소교(渓谷木橋, 양쪽 완만 경사로로 매끄럽게 걸어 건넘!)
    yp_m = hg(mx - 1.0, mz - 3.2)
    cyl("water", (mx - 1.0, yp_m + 0.04, mz - 3.2), (0, 1, 0), 0.03, 2.6, n=14)
    sbox("wood", mx - 4.4, mx + 2.2, yp_m + 0.22, yp_m + 0.34, mz - 4.1, mz - 2.3, (0.48, 0.38, 0.26))
    scol(mx - 4.4, mx + 2.2, yp_m - 0.2, yp_m + 0.34, mz - 4.1, mz - 2.3, "wood")
    sramp_x(mx + 2.2, mx + 3.8, mz - 4.1, mz - 2.3, yp_m - 0.5, hg(mx + 3.8, mz - 3.2) - 0.5, yp_m + 0.34, hg(mx + 3.8, mz - 3.2) - 0.05, "wood")
    sramp_x(mx - 6.0, mx - 4.4, mz - 4.1, mz - 2.3, hg(mx - 6.0, mz - 3.2) - 0.5, yp_m - 0.5, hg(mx - 6.0, mz - 3.2) - 0.05, yp_m + 0.34, "wood")
    _pipe_rail((mx - 4.2, yp_m + 0.34, mz - 4.0), (mx + 2.0, yp_m + 0.34, mz - 4.0), h=0.88, posts=1.8, col=(0.44, 0.34, 0.24))
    HERO_LIGHTS.append(dict(pos=[mx, ym + 2.6, mz + 0.5], color="#ffc67a", range=10.0, energy=0.95, shadow=False))

    # ---- D. 남쪽 최상부 산림 감시 망루 (山林監視所, -82, 212, 지상 57.6m → 감시 데크 61.8m, 직접 올라감!)
    wx, wz = -82.0, 212.0; yw0 = hg(wx, wz); YD2 = yw0 + 4.20
    # 4각 기둥 + X 가새 + 2층 전망 데크(6.4 × 6.4m) + 사방 난간(북쪽 계단 입구만 열림!)
    for sx_ in (-2.8, 2.8):
        for sz_ in (-2.8, 2.8):
            gy_ = hg(wx + sx_, wz + sz_)
            cyl("wood_dark", (wx + sx_, gy_ - 0.6, wz + sz_), (0, 1, 0), YD2 - gy_ + 0.6, 0.17, n=8, col=(0.36, 0.26, 0.18))
            scol(wx + sx_ - 0.22, wx + sx_ + 0.22, gy_ - 0.2, YD2, wz + sz_ - 0.22, wz + sz_ + 0.22)
    sbox("wood", wx - 3.3, wx + 3.3, YD2 - 0.22, YD2, wz - 3.3, wz + 3.3, (0.56, 0.44, 0.30))
    scol(wx - 3.3, wx + 3.3, YD2 - 0.28, YD2, wz - 3.3, wz + 3.3, "wood")
    for a_, b_ in (
        ((wx - 3.2, YD2, wz - 3.2), (wx - 0.9, YD2, wz - 3.2)),                                 # 북쪽 계단 입구(x=-0.9..+0.9) 개방!
        ((wx + 0.9, YD2, wz - 3.2), (wx + 3.2, YD2, wz - 3.2)),
        ((wx - 3.2, YD2, wz + 3.2), (wx + 3.2, YD2, wz + 3.2)),
        ((wx - 3.2, YD2, wz - 3.2), (wx - 3.2, YD2, wz + 3.2)),
        ((wx + 3.2, YD2, wz - 3.2), (wx + 3.2, YD2, wz + 3.2)),
    ):
        _pipe_rail(a_, b_, h=1.06, posts=1.6, col=(0.36, 0.28, 0.20))
    # 북쪽 외계단(z = wz - 9.4 → wz - 3.3, 길이 6.1m, 20단 + 양쪽 나무 옆판 & 경사 난간!)
    yz_s0 = hg(wx, wz - 9.4)
    for k_ in range(20):
        za_ = (wz - 9.4) + k_ * (6.1 / 20.0); yt_ = yz_s0 + (YD2 - yz_s0) * (k_ + 1) / 20.0
        sbox("wood", wx - 0.85, wx + 0.85, yt_ - 0.12, yt_, za_, za_ + 0.34, (0.54, 0.42, 0.28))
    for sx_s in (-0.90, 0.90):
        cyl("wood_dark", (wx + sx_s, yz_s0 - 0.10, wz - 9.4), (0, YD2 - yz_s0, 6.1), math.hypot(6.1, YD2 - yz_s0), 0.09, n=6, col=(0.38, 0.28, 0.20))
        _pipe_rail((wx + sx_s, yz_s0, wz - 9.4), (wx + sx_s, YD2, wz - 3.3), h=0.95, posts=2.0, col=(0.38, 0.28, 0.20))
    sramp_z(wx - 0.88, wx + 0.88, wz - 9.4, wz - 3.3, yz_s0 - 0.35, YD2 - 0.28, yz_s0 - 0.15, YD2, "wood")
    # 2층 감시 초소 캐빈(남쪽 반 3.8 × 2.8m, 360° 유리창 + 함석 지붕 + 감시등 + 山林監視所 표지 50, 2)
    sbox("wood_dark", wx - 1.9, wx + 1.9, YD2, YD2 + 1.05, wz + 0.2, wz + 2.8, (0.44, 0.34, 0.24))
    sbox("glass_clear", wx - 1.86, wx + 1.86, YD2 + 1.05, YD2 + 2.35, wz + 0.24, wz + 2.76)
    sbox("wood_dark", wx - 1.9, wx + 1.9, YD2 + 2.35, YD2 + 2.60, wz + 0.2, wz + 2.8, (0.44, 0.34, 0.24))
    scol(wx - 1.92, wx + 1.92, YD2, YD2 + 2.65, wz + 0.18, wz + 2.82)
    roof_gable(wx, wz + 1.5, 2.2, 1.8, YD2 + 2.60, 0.35, 0.45, 0.4, 0.0, "tin", rafters=False, gutter=False, wave_seg=0)
    dsub((wx + 1.45, YD2 + 1.55, wz - 3.24), 0.62, 0.62, rot(math.pi), 50, 2)                   # 山林監視所 火気厳禁!
    # 지붕 위 산불 감시 스피커 & 등불
    cyl("metal_light", (wx, YD2 + 3.2, wz + 1.5), (0, 1, 0), 1.4, 0.05, n=6)
    blob("lamp", (wx, YD2 + 2.52, wz - 0.2), (0.16, 0.16, 0.16), sub=1, col=(1.0, 0.88, 0.58))
    HERO_LIGHTS.append(dict(pos=[wx, YD2 + 2.4, wz - 0.6], color="#ffda90", range=13.0, energy=1.15, shadow=False))

    # ---- E. 동남쪽 학교 뒤 대나무 터널 & 이끼 석불길 (竹林の小径 · 苔石仏, (-6,196)→(6,184)→(14,196)→(18,212))
    bt_pts = [(-6.0, 196.0), (0.0, 190.0), (6.0, 184.0), (10.0, 190.0), (14.0, 196.0), (16.0, 204.0), (18.0, 212.0)]
    rr_b = random.Random(4500)
    for k_ in range(len(bt_pts) - 1):
        ax_, az_ = bt_pts[k_]; bx_, bz_ = bt_pts[k_ + 1]
        dx_, dz_ = bx_ - ax_, bz_ - az_; L_ = math.hypot(dx_, dz_)
        nx_, nz_ = -dz_ / L_, dx_ / L_
        for f_ in (0.2, 0.5, 0.8):
            cx_ = ax_ + dx_ * f_; cz_ = az_ + dz_ * f_
            for side_ in (-1, 1):
                for j_ in range(2):
                    px_ = cx_ + side_ * nx_ * (1.85 + j_ * 0.65) + rr_b.uniform(-0.3, 0.3)
                    pz_ = cz_ + side_ * nz_ * (1.85 + j_ * 0.65) + rr_b.uniform(-0.3, 0.3)
                    py_ = hg(px_, pz_)
                    # 길 안쪽으로 부드럽게 휘어 우아한 아치를 이루는 대나무(보행 시야 가리지 않게 0.15 기울기!)
                    in_x, in_z = -side_ * nx_ * 0.14, -side_ * nz_ * 0.14
                    cyl("leaf", (px_, py_ - 0.2, pz_), (in_x, 1.0, in_z), rr_b.uniform(8.0, 11.0), 0.050, 0.024, n=5, col=(0.30, 0.52, 0.24))
                    if j_ == 0:
                        blob("leaf", (px_ + in_x * 7.2, py_ + 7.4, pz_ + in_z * 7.2), (1.7, 0.75, 1.7), sub=1, rough=0.35, seed=4550 + k_ * 10 + side_,
                             colfn=leafcol((0.26, 0.50, 0.22), 0.22))
    # 길가 이끼 낀 옛 석불(苔石仏) 4기 + 작은 돌 벤치
    for i_, (sx_, sz_) in enumerate(((2.5, 186.5), (8.2, 186.2), (12.2, 193.5), (15.5, 206.5))):
        sy_ = hg(sx_, sz_)
        sbox("stone", sx_ - 0.38, sx_ + 0.38, sy_ - 0.1, sy_ + 0.32, sz_ - 0.38, sz_ + 0.38, (0.44, 0.49, 0.42))
        cyl("stone", (sx_, sy_ + 0.32, sz_), (0, 1, 0), 0.68, 0.17, 0.13, n=8, col=(0.46, 0.51, 0.44))
        blob("stone", (sx_, sy_ + 1.08, sz_), (0.14, 0.15, 0.14), sub=1, rough=0.15, seed=4600 + i_, col=(0.46, 0.51, 0.44))
    print("[mountain] deep landmarks built: radio tower (-196,118), Meiji reservoir (-184,184), fire watchtower (-82,212), bamboo tunnel SE")


# ------------------------------------------------------------------ 8. 강변 지하 방수로·대형 저류실(영화 '괴물' 한강다리 아래 지하공간 오마주)
def mtn_river_underground_culvert():
    """朝霧川 고속도로 교량(Pier #1/#2) 바로 옆 제방 아래로 뚫린 대형 지하 방수로·대저류실(朝霧川 地下放水路 · 大貯留室):
      - 입구: 河川敷の道(-64.0,-146.5, y=-1.2) 녹슨 반개방 수문·콘크리트 날개옹벽 포털
      - 좁은 암거 미로: 젖은 콘크리트 박스 암거 → 90° 철제 점검 계단 하강(y=-1.2 → -4.6) → 배관·밸브 분기 통로
      - 대형 공간 반전: 17×16×5.15m 거대 콘크리트 기둥 저류 홀(중앙 수로 + 철판 보행교 2기 + 대형 방류관 2기 + 숨은 아지트 천막·랜턴!)
      - 반대편 출구: 북서쪽 점검 계단(y=-4.6 → +0.6) → 마을 북쪽 평지 점검소 철문(culvert_exit_door, -56.4,-126.5)으로 관통!"""
    Y_RIV = -1.20
    Y_LOW = -4.60
    Y_CEIL = 0.52    # 마을 평지 y=0.60 바로 아래! 천장 슬래브 상단이 y=0.58로 지면 충돌을 자연스럽게 대행!

    # 1) 지형 컷 등록(입구·출구만 메시 구멍 hole=True, 지하 본체는 실제 암거·대저류실 바닥만 정밀 분할해 제방/계단 100 보존!)
    HERO_TERRAIN_CUTS.append(dict(x0=-65.8, x1=-62.2, z0=-147.2, z1=-144.0, drop=-12.0, hole=True))
    HERO_TERRAIN_CUTS.append(dict(x0=-66.2, x1=-51.2, z0=-144.2, z1=-134.5, drop=-12.0, hole=False))   # 좁은 암거·하강 계단 구간만
    HERO_TERRAIN_CUTS.append(dict(x0=-58.0, x1=-34.0, z0=-138.2, z1=-121.4, drop=-12.0, hole=False))   # 대저류실·출구 계단 구간만(제방 계단 x=-40 안전!)
    HERO_TERRAIN_CUTS.append(dict(x0=-57.8, x1=-55.0, z0=-130.6, z1=-124.8, drop=-12.0, hole=True))
    # 좁은 암거 위를 지나가는 제방 도로(x -66.5..-51.0, z -142.0..-136.5) 지상 보행 슬래브 보강
    scol(-66.5, -51.0, 3.85, 4.18, -141.0, -137.0, "concrete")

    # 2) 강변 포털 외관(河川敷の道 -64.0,-146.5, y=-1.20): 웅장한 콘크리트 정면벽·날개옹벽·권양기 기어·수위계·경고등·반쯤 열린 수문
    sbox("pier_conc", -67.2, -65.5, Y_RIV - 0.5, Y_RIV + 3.6, -147.0, -144.2, (0.72, 0.73, 0.70))
    sbox("pier_conc", -62.5, -60.8, Y_RIV - 0.5, Y_RIV + 3.6, -147.0, -144.2, (0.72, 0.73, 0.70))
    sbox("pier_conc", -67.4, -60.6, Y_RIV + 2.55, Y_RIV + 3.85, -147.1, -144.2, (0.68, 0.70, 0.67))
    # 좌·우 날개 옹벽(翼壁) — 제방 비탈과 포털을 단단히 결합
    sbox("pier_conc", -68.6, -67.2, Y_RIV - 0.6, Y_RIV + 2.35, -146.8, -144.8, (0.70, 0.71, 0.68))
    sbox("pier_conc", -60.8, -59.4, Y_RIV - 0.6, Y_RIV + 2.35, -146.8, -144.8, (0.70, 0.71, 0.68))
    scol(-67.2, -65.5, Y_RIV - 0.5, Y_RIV + 3.8, -147.0, -144.2, "concrete")
    scol(-62.5, -60.8, Y_RIV - 0.5, Y_RIV + 3.8, -147.0, -144.2, "concrete")
    # 상단 수문 권양기(巻上機) 철골 프레임·대형 톱니바퀴 2기·수직 나사축·녹슨 체인!
    sbox("girder_steel", -65.8, -62.2, Y_RIV + 3.85, Y_RIV + 4.10, -146.95, -146.55)
    for hx_g in (-65.1, -62.9):
        sbox("rust_iron", hx_g - 0.28, hx_g + 0.28, Y_RIV + 4.10, Y_RIV + 4.88, -146.95, -146.55) # 기어박스 하우징
        cyl("rust_iron", (hx_g, Y_RIV + 4.55, -147.04), (0, 0, 1), 0.10, 0.34, n=14)              # 대형 기어 휠
        cyl("metal_dark", (hx_g, Y_RIV + 2.40, -146.78), (0, 1, 0), 2.55, 0.045, n=8)             # 수직 권양 나사축
    cyl("rust_iron", (-65.1, Y_RIV + 4.55, -146.75), (1, 0, 0), 2.20, 0.042, n=8)                 # 좌우 연동 구동축
    # 입구 수문 권양기 빔 + 반쯤 올려 걸려 있는 녹슨 쇠창살 수문(하단 y=+1.10 → 머리 안 닿고 걸어 입장!)
    sbox("rust_iron", -65.7, -62.3, Y_RIV + 2.28, Y_RIV + 2.56, -146.9, -146.65)
    for gx_b in np.linspace(-65.3, -62.7, 9):
        cyl("rust_iron", (gx_b, Y_RIV + 2.28, -146.78), (0, 1, 0), 1.45, 0.032, n=6)
    # 좌측 기둥 수직 水位計(수위 눈금자 0~3m, 적·백 교대 눈금) + 우측 경고 회전등(回転灯)!
    sbox("car_paint", -66.05, -65.65, Y_RIV + 0.05, Y_RIV + 2.85, -147.08, -147.02, (0.94, 0.94, 0.92))
    for k_wl in range(10):
        col_wl = (0.84, 0.16, 0.14) if k_wl % 2 == 0 else (0.16, 0.32, 0.62)
        sbox("car_paint", -66.02, -65.68, Y_RIV + 0.12 + k_wl * 0.26, Y_RIV + 0.24 + k_wl * 0.26, -147.10, -147.07, col_wl)
    sbox("paint_metal", -62.2, -61.2, Y_RIV + 1.55, Y_RIV + 2.25, -147.14, -147.06, (0.94, 0.78, 0.14))
    dsub((-61.7, Y_RIV + 1.90, -147.15), 0.62, 0.62, rot(math.pi), 50, 0)                        # 関係者以外立入禁止!
    cyl("metal_dark", (-61.7, Y_RIV + 2.38, -147.12), (0, 1, 0), 0.12, 0.08, n=8)
    blob("lamp", (-61.7, Y_RIV + 2.58, -147.12), (0.09, 0.13, 0.09), sub=1, col=(1.0, 0.56, 0.12)) # 주황 경고 회전등!
    HERO_LIGHTS.append(dict(pos=[-61.7, Y_RIV + 2.58, -147.35], color="#ff8828", range=6.5, energy=0.85, shadow=False))
    blob("lamp", (-64.0, Y_RIV + 2.48, -146.4), (0.16, 0.12, 0.16), sub=1, col=(0.76, 1.0, 0.86))
    HERO_LIGHTS.append(dict(pos=[-64.0, Y_RIV + 2.15, -146.2], color="#98e8cc", range=10.0, energy=1.15, shadow=False))

    # 3) 1구간 좁은 콘크리트 박스 암거(x -65.5..-62.5, z -146.8..-137.8, y=-1.20..+1.55): 중앙 배수로 + 강철 체크무늬 보행판
    sbox("culvert_conc", -65.6, -62.4, Y_RIV - 0.55, Y_RIV - 0.35, -148.6, -137.6)               # 수로 바닥(포털 진입부 포함)
    sbox("water", -65.35, -64.25, Y_RIV - 0.36, Y_RIV - 0.16, -148.4, -138.0)                    # 흐르는 배수 물길
    sbox("steel_tread", -64.35, -62.55, Y_RIV - 0.12, Y_RIV, -148.6, -137.7, (0.64, 0.66, 0.68)) # 강철 체크판 보행로(포털 에이프런 포함)!
    scol(-65.8, -62.2, Y_RIV - 0.4, Y_RIV, -148.8, -137.6, "metal")
    sbox("culvert_conc", -65.6, -62.4, Y_RIV + 2.55, Y_RIV + 2.85, -146.8, -137.6)               # 암거 천장
    sbox("culvert_conc", -65.8, -65.45, Y_RIV - 0.5, Y_RIV + 2.8, -146.8, -137.6)                # 서벽
    sbox("moss_wall", -65.46, -65.40, Y_RIV - 0.35, Y_RIV + 0.55, -146.6, -138.0)                # 이끼 낀 수위선
    sbox("culvert_conc", -62.55, -62.2, Y_RIV - 0.5, Y_RIV + 2.8, -146.8, -140.4)                # 동벽(남쪽 -140.4..-137.8 열림!)
    sbox("culvert_conc", -65.8, -62.2, Y_RIV - 0.5, Y_RIV + 2.8, -137.8, -137.5)                 # 남쪽 막다른 벽(동쪽 꺾임!)
    scol(-65.8, -65.45, Y_RIV - 0.5, Y_RIV + 2.8, -146.8, -137.6)
    scol(-62.55, -62.2, Y_RIV - 0.5, Y_RIV + 2.8, -146.8, -140.4)
    scol(-65.8, -62.2, Y_RIV - 0.5, Y_RIV + 2.8, -137.8, -137.5)
    # 천장 녹슨 대형 급수/배수 파이프 2줄 + 벌크헤드 조명
    cyl("rust_iron", (-64.8, Y_RIV + 2.25, -146.5), (0, 0, 1), 8.6, 0.14, n=8)
    cyl("rust_iron", (-63.2, Y_RIV + 2.32, -146.5), (0, 0, 1), 8.6, 0.09, n=8)
    HERO_LIGHTS.append(dict(pos=[-63.8, Y_RIV + 2.25, -141.5], color="#9cdcc8", range=9.0, energy=1.05, shadow=False))

    # 4) 2구간 90° 동쪽 하강 철제 점검 계단(x -62.5 → -55.8, z -140.4..-137.8, y=-1.20 → -4.60, 20단!)
    ns_c = 20; xa_c, xb_c = -62.5, -55.8; dx_c = (xb_c - xa_c) / ns_c; dy_c = (Y_LOW - Y_RIV) / ns_c
    for k_ in range(ns_c):
        x0_s = xa_c + k_ * dx_c; yt_s = Y_RIV + (k_ + 1) * dy_c
        sbox("steel_tread", x0_s, x0_s + dx_c + 0.03, yt_s - 0.14, yt_s, -140.3, -137.9, (0.62, 0.64, 0.66))
    sramp_x(xa_c, xb_c, -140.3, -137.9, Y_RIV - 0.28, Y_LOW - 0.28, Y_RIV, Y_LOW, "metal")
    _pipe_rail((xa_c, Y_RIV, -140.2), (xb_c, Y_LOW, -140.2), h=0.95, col=(0.82, 0.64, 0.16))     # 노란 안전 난간
    _pipe_rail((xa_c, Y_RIV, -138.0), (xb_c, Y_LOW, -138.0), h=0.95, col=(0.82, 0.64, 0.16))
    # 계단 터널 외벽·천장(완전 밀폐 지하감!)
    sbox("culvert_conc", xa_c - 0.2, xb_c + 0.3, Y_LOW - 0.4, Y_RIV + 2.8, -140.6, -140.32)      # 북벽
    sbox("culvert_conc", xa_c - 0.2, xb_c - 2.4, Y_LOW - 0.4, Y_RIV + 2.8, -137.88, -137.55)     # 남벽(끝 2.4m는 남쪽 갤러리 연결!)
    sbox("culvert_conc", xa_c - 0.2, xb_c + 0.3, Y_RIV + 2.55, Y_RIV + 2.85, -140.6, -137.55)    # 계단실 천장
    scol(xa_c - 0.2, xb_c + 0.3, Y_LOW - 0.4, Y_RIV + 2.8, -140.6, -140.32)
    scol(xa_c - 0.2, xb_c - 2.4, Y_LOW - 0.4, Y_RIV + 2.8, -137.88, -137.55)
    HERO_LIGHTS.append(dict(pos=[-59.0, -1.0, -139.1], color="#a8dfd0", range=10.0, energy=1.1, shadow=False))

    # 5) 3구간 하부 좁은 배관 분기 갤러리(x -56.0..-51.4, z -140.4..-134.8, y=-4.60, h=2.75m) → 대형 저류실 진입 아치 + 북쪽 분기 補助排水ポンプ室!
    sbox("culvert_conc", -56.2, -51.4, Y_LOW - 0.35, Y_LOW, -140.5, -134.6)
    scol(-56.2, -51.4, Y_LOW - 0.4, Y_LOW, -140.5, -134.6, "concrete")
    sbox("culvert_conc", -56.2, -51.4, Y_LOW + 2.75, Y_LOW + 3.05, -140.5, -134.6)               # 낮은 천장(압박감 → 다음 순간 거대 공간 반전!)
    # 북벽(z=-140.42): 중앙 x=-54.8..-52.8 출입 아치 개방 → 북쪽 補助排水ポンプ室 연결!
    swall_z("culvert_conc", -140.42, 0.26, -56.2, -51.4, Y_LOW, Y_LOW + 2.8,
            holes=[(-54.8, -52.8, Y_LOW, Y_LOW + 2.35)])
    sbox("culvert_conc", -56.2, -51.4, Y_LOW, Y_LOW + 2.8, -134.85, -134.55)                     # 남벽
    sbox("culvert_conc", -56.25, -55.95, Y_LOW, Y_LOW + 2.8, -138.0, -134.6)                     # 서벽
    scol(-56.2, -51.4, Y_LOW, Y_LOW + 2.8, -134.85, -134.55)
    scol(-56.25, -55.95, Y_LOW, Y_LOW + 2.8, -138.0, -134.6)
    # 붉은 대형 제수 밸브 + 굵은 녹슨 배관 다발(남벽·서벽 분기 연출!)
    for py_p in (Y_LOW + 0.85, Y_LOW + 1.55, Y_LOW + 2.15):
        cyl("rust_iron", (-55.8, py_p, -134.95), (1, 0, 0), 4.2, 0.12, n=8)
    cyl("mail_red", (-53.8, Y_LOW + 1.25, -135.15), (0, 0, 1), 0.06, 0.28, n=12, col=(0.76, 0.18, 0.14))  # 붉은 밸브 휠
    HERO_LIGHTS.append(dict(pos=[-53.6, Y_LOW + 2.45, -137.4], color="#98d8cc", range=9.0, energy=1.05, shadow=False))

    # 5b) 북쪽 분기 補助排水ポンプ室(보조 배수 펌프실: x -55.8..-51.4, z -144.0..-140.4, y=-4.60..-1.75)
    sbox("culvert_conc", -55.9, -51.3, Y_LOW - 0.35, Y_LOW, -144.1, -140.3)                      # 바닥
    scol(-55.9, -51.3, Y_LOW - 0.40, Y_LOW, -144.1, -140.3, "concrete")
    sbox("culvert_conc", -55.9, -51.3, Y_LOW + 2.85, Y_LOW + 3.15, -144.1, -140.3)               # 천장
    sbox("culvert_conc", -55.95, -55.65, Y_LOW, Y_LOW + 2.9, -144.1, -140.3)                     # 서벽
    sbox("culvert_conc", -51.55, -51.25, Y_LOW, Y_LOW + 2.9, -144.1, -140.3)                     # 동벽
    sbox("culvert_conc", -55.9, -51.3, Y_LOW, Y_LOW + 2.9, -144.2, -143.9)                       # 북벽
    scol(-55.95, -55.65, Y_LOW, Y_LOW + 2.9, -144.1, -140.3)
    scol(-51.55, -51.25, Y_LOW, Y_LOW + 2.9, -144.1, -140.3)
    scol(-55.9, -51.3, Y_LOW, Y_LOW + 2.9, -144.2, -143.9)
    # 펌프실 내부: 대형 청록 주철 배수 펌프 2기(1号·2号) + 천장 송수관 + 계기 배전반 + 바닥 웅덩이 + 점검 사다리 + 노란 작업등!
    sbox("water", -55.4, -53.8, Y_LOW - 0.01, Y_LOW + 0.03, -142.8, -141.0)                      # 고인 지하수 웅덩이
    sbox("steel_tread", -54.7, -52.8, Y_LOW + 0.01, Y_LOW + 0.07, -142.6, -140.5, (0.62, 0.64, 0.66))
    for px_pm in (-54.9, -52.5):
        sbox("concrete", px_pm - 0.45, px_pm + 0.45, Y_LOW, Y_LOW + 0.34, -143.65, -142.75, (0.58, 0.59, 0.56))
        cyl("car_paint", (px_pm, Y_LOW + 0.62, -143.20), (1, 0, 0), 0.72, 0.26, n=12, col=(0.18, 0.42, 0.46)) # 모터 본체
        cyl("rust_iron", (px_pm + 0.15, Y_LOW + 0.85, -143.20), (0, 1, 0), 2.05, 0.13, n=10)     # 수직 송수관
        cyl("mail_red", (px_pm + 0.15, Y_LOW + 1.55, -143.02), (0, 0, 1), 0.05, 0.18, n=10, col=(0.82, 0.20, 0.16))
        scol(px_pm - 0.48, px_pm + 0.48, Y_LOW, Y_LOW + 1.2, -143.7, -142.7)
    # 동벽 산업용 配電盤(배전반 캐비닛 + 적·녹 표시등 + 압력계 2개)
    sbox("paint_metal", -52.05, -51.58, Y_LOW + 0.02, Y_LOW + 1.95, -142.4, -141.2, (0.58, 0.62, 0.60))
    scol(-52.08, -51.55, Y_LOW, Y_LOW + 2.0, -142.45, -141.15)
    blob("lamp", (-52.07, Y_LOW + 1.65, -141.55), (0.04, 0.04, 0.04), sub=1, col=(0.24, 0.96, 0.42))
    blob("lamp", (-52.07, Y_LOW + 1.65, -141.78), (0.04, 0.04, 0.04), sub=1, col=(0.98, 0.24, 0.18))
    for gz_p in (-141.55, -142.05):
        cyl("porcelain", (-52.08, Y_LOW + 1.32, gz_p), (1, 0, 0), 0.03, 0.10, n=10, col=(0.94, 0.94, 0.90))
    # 서벽 천장 점검 해치로 이어지는 철제 벽 사다리
    for lz_ld in (-142.35, -141.85):
        cyl("rust_iron", (-55.56, Y_LOW + 0.05, lz_ld), (0, 1, 0), 2.75, 0.024, n=6)
    for k_rg in range(8):
        cyl("rust_iron", (-55.56, Y_LOW + 0.30 + k_rg * 0.32, -142.35), (0, 0, 1), 0.50, 0.018, n=5)
    # 천장 작업등(따뜻한 노란 작업등)
    blob("lamp", (-53.7, Y_LOW + 2.72, -142.2), (0.14, 0.12, 0.14), sub=1, col=(1.0, 0.84, 0.46))
    HERO_LIGHTS.append(dict(pos=[-53.7, Y_LOW + 2.40, -142.2], color="#ffc870", range=8.5, energy=1.35, shadow=False))

    # 6) 4구간 THE REVEAL — 거대 콘크리트 기둥 지하 대저류실(朝霧川 大貯留室: x -51.5..-34.5, z -138.0..-122.0, y=-4.60..+0.52 = 높이 5.12m!)
    hx0, hx1, hz0, hz1 = -51.5, -34.5, -138.0, -122.0
    # 양쪽 보행 바닥(서쪽 -51.5..-45.0, 동쪽 -41.0..-34.5, y=-4.60) + 중앙 깊은 배수 운하(-45.0..-41.0, y=-5.25)
    sbox("culvert_conc", hx0, -45.0, Y_LOW - 0.65, Y_LOW, hz0, hz1)
    sbox("culvert_conc", -41.0, hx1, Y_LOW - 0.65, Y_LOW, hz0, hz1)
    scol(hx0, -45.0, Y_LOW - 0.65, Y_LOW, hz0, hz1, "concrete")
    scol(-41.0, hx1, Y_LOW - 0.65, Y_LOW, hz0, hz1, "concrete")
    sbox("culvert_conc", -45.2, -40.8, Y_LOW - 0.85, Y_LOW - 0.62, hz0, hz1)                     # 운하 바닥
    sbox("water", -45.0, -41.0, Y_LOW - 0.62, Y_LOW - 0.34, hz0 + 0.1, hz1 - 0.1)                # 어두운 지하 저류수!
    scol(-45.0, -41.0, Y_LOW - 0.85, Y_LOW - 0.55, hz0, hz1, "concrete")
    # 중앙 운하를 건너는 강철 체크판 보행교 2기(z=-133.2 & z=-126.8) + 노란 난간!
    for bz_ in (-133.2, -126.8):
        sbox("steel_tread", -45.3, -40.7, Y_LOW - 0.14, Y_LOW + 0.02, bz_ - 1.0, bz_ + 1.0, (0.64, 0.66, 0.68))
        scol(-45.3, -40.7, Y_LOW - 0.18, Y_LOW + 0.02, bz_ - 1.0, bz_ + 1.0, "metal")
        for sz_r in (-0.94, 0.94):
            _pipe_rail((-45.1, Y_LOW + 0.02, bz_ + sz_r), (-40.9, Y_LOW + 0.02, bz_ + sz_r), h=0.95, col=(0.82, 0.64, 0.16))
    # 4면 콘크리트 대벽 + 이끼 하부 띠 + 거대 천장 슬래브(상단 y=+0.58 → 마을 지면 충돌 겸용!)
    sbox("culvert_conc", hx0 - 0.3, hx1 + 0.3, Y_CEIL, Y_CEIL + 0.08, hz0 - 0.3, hz1 + 0.3)      # 대홀 천장 = 마을 평지 바닥!
    scol(hx0 - 0.3, hx1 + 0.3, Y_CEIL - 0.05, Y_CEIL + 0.08, hz0 - 0.3, hz1 + 0.3, "concrete")
    sbox("culvert_conc", hx0, hx1, Y_LOW - 0.6, Y_CEIL, hz0 - 0.25, hz0)                         # 북벽
    sbox("culvert_conc", hx0, hx1, Y_LOW - 0.6, Y_CEIL, hz1, hz1 + 0.25)                         # 남벽
    sbox("culvert_conc", hx1, hx1 + 0.25, Y_LOW - 0.6, Y_CEIL, hz0, hz1)                         # 동벽
    scol(hx0, hx1, Y_LOW - 0.6, Y_CEIL, hz0 - 0.25, hz0)
    scol(hx0, hx1, Y_LOW - 0.6, Y_CEIL, hz1, hz1 + 0.25)
    scol(hx1, hx1 + 0.25, Y_LOW - 0.6, Y_CEIL, hz0, hz1)
    # 서벽(x=-51.5): 갤러리 진입 아치(z -137.4..-134.8) & 마을 출구 계단 아치(z -134.2..-131.6) 두 곳 개방!
    swall_x("culvert_conc", hx0, 0.26, hz0, hz1, Y_LOW - 0.6, Y_CEIL,
            holes=[(-137.4, -134.8, Y_LOW, Y_LOW + 2.65), (-134.2, -131.6, Y_LOW, Y_LOW + 2.65)])
    # 이끼 수위선 띠(벽 하단 0.9m)
    sbox("moss_wall", hx0 + 0.14, hx1 - 0.02, Y_LOW, Y_LOW + 0.85, hz0 + 0.01, hz0 + 0.05)
    sbox("moss_wall", hx0 + 0.14, hx1 - 0.02, Y_LOW, Y_LOW + 0.85, hz1 - 0.05, hz1 - 0.01)
    sbox("moss_wall", hx1 - 0.05, hx1 - 0.01, Y_LOW, Y_LOW + 0.85, hz0 + 0.05, hz1 - 0.05)
    # 거대 콘크리트 사각 기둥 6본(0.95 × 0.95m) + 고수위 경고띠 + 점검 철제 사다리 + 천장 횡보·배수관 — '괴물' 지하 대공간 스케일!
    for px_c in (-46.5, -39.5):
        for pz_c in (-135.0, -130.0, -125.0):
            sbox("culvert_conc", px_c - 0.48, px_c + 0.48, Y_LOW, Y_CEIL, pz_c - 0.48, pz_c + 0.48)
            sbox("moss_wall", px_c - 0.50, px_c + 0.50, Y_LOW, Y_LOW + 0.80, pz_c - 0.50, pz_c + 0.50)
            # 기둥 수위 경고 띠(노랑·검정 페인트 띠)
            sbox("car_paint", px_c - 0.50, px_c + 0.50, Y_LOW + 1.48, Y_LOW + 1.62, pz_c - 0.50, pz_c + 0.50, (0.86, 0.72, 0.16))
            sbox("car_paint", px_c - 0.50, px_c + 0.50, Y_LOW + 1.38, Y_LOW + 1.48, pz_c - 0.50, pz_c + 0.50, (0.16, 0.16, 0.17))
            scol(px_c - 0.50, px_c + 0.50, Y_LOW, Y_CEIL, pz_c - 0.50, pz_c + 0.50)
    # 중앙 2기둥(-46.5/-39.5, z=-130.0) 점검용 철제 벽 사다리(바닥→천장)
    for lx_p, side_x in ((-46.5, 0.54), (-39.5, -0.54)):
        for lz_r in (-130.22, -129.78):
            cyl("rust_iron", (lx_p + side_x, Y_LOW + 0.05, lz_r), (0, 1, 0), Y_CEIL - Y_LOW - 0.2, 0.022, n=6)
        for k_r in range(13):
            cyl("rust_iron", (lx_p + side_x, Y_LOW + 0.30 + k_r * 0.35, -130.22), (0, 0, 1), 0.44, 0.016, n=5)
    for pz_b in (-135.0, -130.0, -125.0):
        sbox("culvert_conc", hx0, hx1, Y_CEIL - 0.55, Y_CEIL, pz_b - 0.35, pz_b + 0.35)
    # 천장 종방향 대형 배수 주배관 2줄(남북 관통)
    for px_hd in (-49.2, -36.8):
        cyl("rust_iron", (px_hd, Y_CEIL - 0.85, hz0 + 0.2), (0, 0, 1), hz1 - hz0 - 0.4, 0.20, n=10)
    # 운하 위 떠다니는 나무판자 + 반쯤 잠긴 녹슨 드럼통 + 북동쪽 모래주머니·드럼통·팔레트·콘크리트 파편
    box("wood_dark", (-42.9, Y_LOW - 0.33, -130.2), (0.42, 0.05, 1.95), rot(0.35), (0.44, 0.34, 0.24))
    cyl("rust_iron", (-43.6, Y_LOW - 0.44, -124.2), (0.85, 0.20, 0.48), 0.88, 0.28, n=12)
    for dx_d, dz_d, col_d in ((-35.6, -136.8, (0.22, 0.38, 0.52)), (-36.4, -137.1, (0.52, 0.28, 0.20))):
        cyl("rust_iron", (dx_d, Y_LOW, dz_d), (0, 1, 0), 0.88, 0.29, n=12, col=col_d)
    for sb_i in range(4):
        blob("cloth", (-37.4 + sb_i * 0.36, Y_LOW + 0.14, -137.35), (0.26, 0.14, 0.18), sub=1, col=(0.72, 0.68, 0.56))
    for rx_, rz_ in ((-35.4, -133.2), (-35.2, -131.6), (-50.5, -123.5)):
        blob("concrete", (rx_, Y_LOW + 0.12, rz_), (0.28, 0.16, 0.24), sub=1, col=(0.56, 0.56, 0.54))
    # 동벽 거대 방류관(직경 2.6m) 2기 + 녹슨 철격자!
    for oz_ in (-134.8, -129.6):
        cyl("culvert_conc", (hx1 - 0.45, Y_LOW + 1.45, oz_), (1, 0, 0), 0.50, 1.38, n=16)
        cyl("interior", (hx1 - 0.42, Y_LOW + 1.45, oz_), (1, 0, 0), 0.40, 1.15, n=14)
        for gb_ in np.linspace(-0.9, 0.9, 6):
            cyl("rust_iron", (hx1 - 0.32, Y_LOW + 0.35, oz_ + gb_), (0, 1, 0), 2.2, 0.032, n=6)
    # 숨은 아지트 코너(동남쪽 x -39.2..-34.8, z -126.2..-122.3, 높은 마른 콘크리트 단 y=-4.25): '괴물'풍 비밀 생활 아지트!
    ya_ = Y_LOW + 0.35
    sbox("concrete", -39.2, -34.7, Y_LOW, ya_, -126.2, -122.2, (0.58, 0.58, 0.56))
    scol(-39.2, -34.7, Y_LOW, ya_, -126.2, -122.2, "concrete")
    sbox("tin_rust", -39.0, -34.8, ya_ + 2.10, ya_ + 2.22, -126.0, -122.3)                       # 녹슨 함석 천막 지붕
    for sx_t in (-38.9, -35.0):
        cyl("rust_iron", (sx_t, ya_, -125.9), (0, 1, 0), 2.15, 0.04, n=6)
    sbox("cloth", -38.9, -35.0, ya_ + 0.45, ya_ + 2.08, -125.95, -125.90, (0.14, 0.30, 0.58))     # 북쪽 방풍 블루시트 천막 커튼
    sbox("cloth", -38.4, -35.6, ya_, ya_ + 0.04, -125.2, -122.8, (0.16, 0.32, 0.62))             # 파란 방수 매트
    # 침낭(올리브색) + 베개 + 나무 상자 테이블 위 휴대용 가스버너·냄비·컵라면 2개·생수병·캠핑 랜턴·구형 라디오!
    sbox("cloth", -38.30, -37.45, ya_ + 0.04, ya_ + 0.16, -124.95, -123.15, (0.30, 0.38, 0.24))   # 올리브 침낭
    sbox("cloth", -38.22, -37.55, ya_ + 0.14, ya_ + 0.26, -123.55, -123.18, (0.86, 0.84, 0.78))   # 베개
    sbox("wood", -37.2, -36.1, ya_, ya_ + 0.52, -124.5, -123.6, (0.56, 0.42, 0.26))              # 나무 상자 테이블
    cyl("lamp", (-36.65, ya_ + 0.52, -124.05), (0, 1, 0), 0.28, 0.09, n=10, col=(1.0, 0.72, 0.32))  # 따뜻한 캠핑 랜턴!
    sbox("car_paint", -37.10, -36.78, ya_ + 0.52, ya_ + 0.60, -124.38, -124.10, (0.76, 0.78, 0.78)) # 카세트 가스버너
    cyl("metal_light", (-36.94, ya_ + 0.60, -124.24), (0, 1, 0), 0.12, 0.11, n=10, col=(0.82, 0.84, 0.86)) # 양은 냄비
    for nx_c, nz_c in ((-36.32, -123.82), (-36.50, -123.76)):
        cyl("porcelain", (nx_c, ya_ + 0.52, nz_c), (0, 1, 0), 0.12, 0.045, 0.036, n=8, col=(0.94, 0.90, 0.84)) # 컵라면
        cyl("car_paint", (nx_c, ya_ + 0.58, nz_c), (0, 1, 0), 0.035, 0.046, n=8, col=(0.86, 0.18, 0.16))
    cyl("glass", (-36.24, ya_ + 0.52, -124.28), (0, 1, 0), 0.26, 0.045, n=8, col=(0.76, 0.90, 0.96)) # 생수병
    # 레트로 휴대용 라디오 + 안테나 + 캔버스 백팩 + 벽면 수기 지도 핀보드
    sbox("metal_dark", -37.12, -36.82, ya_ + 0.52, ya_ + 0.70, -123.82, -123.68, (0.22, 0.24, 0.26))
    cyl("metal_light", (-36.84, ya_ + 0.70, -123.74), (0.35, 0.94, 0), 0.42, 0.006, n=5)          # 라디오 안테나
    sbox("cardboard", -35.5, -34.8, ya_, ya_ + 0.65, -125.6, -124.4)                             # 비상 보급 박스
    sbox("cloth", -35.75, -35.35, ya_ + 0.04, ya_ + 0.52, -124.30, -123.95, (0.58, 0.42, 0.22))   # 캔버스 백팩
    sbox("wood", -34.78, -34.72, ya_ + 0.95, ya_ + 1.65, -124.6, -123.4, (0.76, 0.64, 0.46))     # 동벽 손그림 지도 보드
    sbox("plaster", -34.80, -34.77, ya_ + 1.05, ya_ + 1.55, -124.45, -123.55, (0.94, 0.92, 0.84)) # 지하 수로 지도 종이
    HERO_LIGHTS.append(dict(pos=[-36.65, ya_ + 1.05, -124.05], color="#ff9d42", range=11.5, energy=1.75, shadow=False))
    # 대저류실 천장 차가운 청록 형광/수은등 4기(아지트 주황빛과 극적인 대비!)
    for lx_h in (-48.0, -38.0):
        for lz_h in (-134.5, -127.5):
            sbox("lamp", lx_h - 0.6, lx_h + 0.6, Y_CEIL - 0.14, Y_CEIL - 0.06, lz_h - 0.14, lz_h + 0.14, (0.82, 0.96, 0.94))
            HERO_LIGHTS.append(dict(pos=[lx_h, Y_CEIL - 0.55, lz_h], color="#8cd8d0", range=15.0, energy=1.15, shadow=False))

    # 7) 5구간 반대편 마을 출구 점검 계단실(x -57.6..-55.2, z -134.2 → -126.2, y=-4.60 → +0.60, 30단!) + 지상 점검소 철문!
    # 대홀 서벽 출구(-51.5,-132.9) ↔ 계단 하단(-56.4,-132.9) 짧은 연결 복도
    sbox("culvert_conc", -57.8, -51.4, Y_LOW - 0.35, Y_LOW, -134.4, -131.4)
    scol(-57.8, -51.4, Y_LOW - 0.4, Y_LOW, -134.4, -131.4, "concrete")
    sbox("culvert_conc", -57.8, -51.4, Y_LOW + 2.75, Y_LOW + 3.05, -134.4, -131.4)
    sbox("culvert_conc", -57.8, -51.4, Y_LOW, Y_LOW + 2.8, -134.5, -134.25)
    sbox("culvert_conc", -55.2, -51.4, Y_LOW, Y_LOW + 2.8, -131.55, -131.30)
    scol(-57.8, -51.4, Y_LOW, Y_LOW + 2.8, -134.5, -134.25)
    scol(-55.2, -51.4, Y_LOW, Y_LOW + 2.8, -131.55, -131.30)
    # 상승 계단(x -57.6..-55.2, z -132.0 → -125.6, y -4.60 → +0.60, 28단! 남쪽 z=-134.4..-132.0 평탄 참 확보!)
    Y_TOWN = 0.60
    ns_u = 28; zu0, zu1 = -132.0, -125.6; dzu = (zu1 - zu0) / ns_u; dyu = (Y_TOWN - Y_LOW) / ns_u
    for k_ in range(ns_u):
        zz_ = zu0 + k_ * dzu; yt_ = Y_LOW + (k_ + 1) * dyu
        sbox("concrete", -57.6, -55.2, yt_ - 0.25, yt_, zz_, zz_ + dzu + 0.03, (0.64, 0.65, 0.62))
    sramp_z(-57.6, -55.2, zu0, zu1, Y_LOW - 0.30, Y_TOWN - 0.30, Y_LOW, Y_TOWN, "concrete")
    _pipe_rail((-57.5, Y_LOW, zu0), (-57.5, Y_TOWN, zu1), h=0.95, col=(0.82, 0.64, 0.16))
    _pipe_rail((-55.3, Y_LOW, zu0), (-55.3, Y_TOWN, zu1), h=0.95, col=(0.82, 0.64, 0.16))
    sbox("culvert_conc", -57.85, -57.58, Y_LOW - 0.3, Y_TOWN + 2.6, -134.2, -124.8)              # 계단실 서벽
    sbox("culvert_conc", -55.22, -54.95, Y_LOW - 0.3, Y_TOWN + 2.6, -131.5, -124.8)              # 계단실 동벽
    scol(-57.85, -57.58, Y_LOW - 0.3, Y_TOWN + 2.6, -134.2, -124.8)
    scol(-55.22, -54.95, Y_LOW - 0.3, Y_TOWN + 2.6, -131.5, -124.8)
    # 지상 출구 콘크리트 점검소(x -57.8..-55.0, z -130.6..-124.8, y=0.60..3.15) + 열리는 녹슨 철문(culvert_exit_door)!
    sbox("concrete", -57.8, -55.0, Y_TOWN - 0.18, Y_TOWN, -125.6, -124.4, (0.66, 0.66, 0.64))
    scol(-57.8, -55.0, Y_TOWN - 0.25, Y_TOWN, -125.6, -124.4, "concrete")
    sbox("pier_conc", -57.9, -54.9, Y_TOWN + 2.55, Y_TOWN + 2.85, -130.7, -124.7)              # 지상 출구 지붕
    sbox("pier_conc", -57.8, -55.0, Y_TOWN, Y_TOWN + 2.6, -130.7, -130.45)                     # 북벽(계단 위 충분한 머리 높이 확보!)
    scol(-57.8, -55.0, Y_TOWN, Y_TOWN + 2.6, -130.7, -130.45)
    swall_z("culvert_conc", -124.85, 0.22, -57.8, -55.0, Y_TOWN, Y_TOWN + 2.6,
            holes=[(-57.2, -55.6, Y_TOWN, Y_TOWN + 2.15)])                                       # 남쪽 마을 출입문!
    _suse("hinge", "culvert_exit_door", (-57.15, Y_TOWN + 0.02, -124.85), 1.0, 0.0,
          w=1.50, h=2.10, thick=0.06, mat="rust_iron", col=(0.56, 0.42, 0.36),
          toward=(0.0, 0.0, 1.0), angle=1.55, snd="metal", state=True)
    dsub((-55.25, Y_TOWN + 1.75, -124.72), 0.56, 0.56, rot(0.0), 50, 0)                          # 関係者以外立入禁止!
    HERO_LIGHTS.append(dict(pos=[-56.4, Y_TOWN + 2.35, -126.4], color="#b8e4d8", range=8.5, energy=1.0, shadow=False))
    print("[mountain] river underground culvert maze + giant retention hall (朝霧川 大貯留室) + town exit built")


# ------------------------------------------------------------------ 9. 수도고속도로(首都高) 고증 고속도로 하부 구조 디테일 전면 보강
def mtn_highway_underside_shuto():
    """일본 도시고속도로(首都高速道路) 하부 고증 디테일을 고속도로 전 구간(Pier #0~#9, pt[24..332])에 정밀 구현:
      1) 강재 쌍박스거더(鋼箱桁, girder_steel CC0 MetalPlates013) + 9m 간격 강철 가로보(横桁)
      2) 모든 교각(#0~#9) 상부 콘크리트 받침대(支承台) + 내진 고무/강재 교좌장치(支承) + 낙교방지장치(落橋防止)
      3) 교각 내진 보강 강판(鋼板巻立て) + 하부 안전 충돌방지 띠(stripe) + 교각 관리번호판(A-P1..P9)
      4) 교량 우수 배수관(排水管, 클램프 포함) + 지상 콘크리트 집수구(集水桝)
      5) 고가 하부 천장 나트륨/수은등 + 변압기 캐비닛 + 철망 울타리·높이제한 바·공사 라바콘."""
    plan = json.load(open(os.path.join(DIR, "../../../docs/design/plan/plan_v9z.json")))
    hw = plan["highway"]
    pts_hw = [np.array(p, float) for p in hw["pts"]]
    hs_hw = [float(h) for h in hw["h"]]
    piers = hw["piers"]

    def _hf(idx):
        p = pts_hw[idx]
        p0 = pts_hw[max(0, idx - 1)]; p1 = pts_hw[min(len(pts_hw) - 1, idx + 1)]
        t = p1 - p0; t /= max(np.linalg.norm(t), 1e-6)
        r = np.array([-t[1], t[0]])
        return p, t, r, hs_hw[idx]

    # 1) 강재 쌍박스거더(鋼箱桁, girder_steel) + 9m 간격 가로보(横桁) — 교량 하면(y - 1.35..y - 2.45) 전 구간!
    step_g = 9
    idxs_g = list(range(24, 333, step_g))
    if idxs_g[-1] != 332: idxs_g.append(332)
    for k_ in range(len(idxs_g) - 1):
        p0, t0, r0, y0 = _hf(idxs_g[k_])
        p1, t1, r1, y1 = _hf(idxs_g[k_ + 1])
        d_ = p1 - p0; L_ = float(np.linalg.norm(d_))
        if L_ < 0.5: continue
        yaw_ = math.atan2(d_[0], d_[1])
        pitch_ = -math.atan2(y1 - y0, L_)
        rot_g = rot(yaw_) @ Matrix.Rotation(pitch_, 3, 'X')
        pm = 0.5 * (p0 + p1); rm = 0.5 * (r0 + r1); rm /= max(np.linalg.norm(rm), 1e-6)
        ym = 0.5 * (y0 + y1) - 1.88
        for side_ in (-3.15, 3.15):                                                              # 좌·우 쌍박스거더(鋼箱桁)
            gc = pm + rm * side_
            box("girder_steel", (float(gc[0]), ym, float(gc[1])), (2.25, 1.12, L_ + 0.18), rot_g)
            # 하부 플랜지 돌출 띠 + 3m 간격 수직 보강재(垂直補剛材, 수도고 강철 거더 리브!)
            box("metal_dark", (float(gc[0]), ym - 0.58, float(gc[1])), (2.42, 0.08, L_ + 0.18), rot_g, (0.28, 0.32, 0.34))
            for frac_r in (0.18, 0.50, 0.82):
                pr_ = p0 + d_ * frac_r + rm * (side_ + (1.16 if side_ > 0 else -1.16))
                yr_ = y0 + (y1 - y0) * frac_r - 1.88
                box("metal_dark", (float(pr_[0]), yr_, float(pr_[1])), (0.12, 1.08, 0.14), rot_g, (0.26, 0.30, 0.32))
        # 가로보(横桁) + 하부 점검 배관 + 도시 구간(k_ 짝수) 고가 아래 천장 수은등!
        box("girder_steel", (float(p0[0]), y0 - 1.92, float(p0[1])), (5.2, 0.72, 0.42), rot(math.atan2(t0[0], t0[1])))
        if 80 <= idxs_g[k_] <= 290 and k_ % 2 == 0:
            box("metal_dark", (float(pm[0]), ym - 0.68, float(pm[1])), (0.45, 0.14, 0.72), rot(yaw_), (0.24, 0.26, 0.28))
            box("lamp", (float(pm[0]), ym - 0.76, float(pm[1])), (0.36, 0.06, 0.62), rot(yaw_), (1.0, 0.88, 0.64))
            if k_ % 4 == 0:
                HERO_LIGHTS.append(dict(pos=[float(pm[0]), ym - 1.2, float(pm[1])], color="#ffcf82", range=16.0, energy=1.05, shadow=False))

    # 2) 전 교각(#0~#9) 정밀 디테일: 支承台·내진 支承·낙교방지 브래킷·신축이음 배수홈통·교각머리 점검보랑·강판 보강·배수관·실제 아틀라스 번호판!
    for pi, pr in enumerate(piers):
        px, pz = float(pr["x"]), float(pr["z"])
        ang = float(pr["ang"])
        y_top = float(pr["top"])
        y_base = float(pr["base"])
        rr_p = rot(ang + math.pi / 2)
        t_v = np.array([math.cos(ang), math.sin(ang)])
        r_v = np.array([-t_v[1], t_v[0]])
        # (a) 교각 머리 위 좌·우 내진 고무/강재 支承(교좌장치) + 支承台 + 낙교방지 쇠판 + 신축이음 배수홈통(排水樋)
        for side_ in (-3.15, 3.15):
            sc = np.array([px, pz]) + r_v * side_
            box("pier_conc", (float(sc[0]), y_top - 2.68, float(sc[1])), (1.55, 0.42, 1.45), rr_p)       # 支承台
            box("rust_iron", (float(sc[0]), y_top - 2.38, float(sc[1])), (1.15, 0.24, 1.05), rr_p)       # 강재·고무 내진 支承
            box("metal_dark", (float(sc[0]), y_top - 2.22, float(sc[1])), (1.35, 0.10, 1.25), rr_p, (0.20, 0.22, 0.24))
        # 낙교방지 케이블·스토퍼 브래킷(중앙) + 횡방향 신축이음 배수 홈통(排水樋)
        box("rust_iron", (px, y_top - 2.48, pz), (0.85, 0.55, 1.60), rr_p)
        box("metal_dark", (px, y_top - 2.98, pz), (8.6, 0.22, 0.30), rr_p, (0.26, 0.28, 0.30))           # 伸縮継手 배수 홈통
        # 도시 교각(#2,#3,#4,#6,#7,#8) 상부 횡보 아래 매달린 철제 点検用歩廊(점검용 보행 캣워크 + 노란 안전 난간!)
        if pi in (2, 3, 4, 6, 7, 8):
            wp = np.array([px, pz]) + t_v * 1.95
            box("steel_tread", (float(wp[0]), y_top - 3.65, float(wp[1])), (8.8, 0.12, 0.85), rr_p, (0.58, 0.60, 0.62))
            for sy_h in (-3.15, -2.65):
                wp_r = np.array([px, pz]) + t_v * 2.35
                box("car_paint", (float(wp_r[0]), y_top + sy_h, float(wp_r[1])), (8.8, 0.05, 0.05), rr_p, (0.88, 0.72, 0.16))
            for sx_p in (-4.2, -2.1, 0.0, 2.1, 4.2):
                pp_ = np.array([px, pz]) + t_v * 2.35 + r_v * sx_p
                cyl("car_paint", (float(pp_[0]), y_top - 3.65, float(pp_[1])), (0, 1, 0), 1.05, 0.025, n=6, col=(0.88, 0.72, 0.16))
            # 고가교 명판(朝霧高架橋 ASAGIRI VIADUCT, cell 53)을 교각 상부 정면에 부착!
            vp_s = np.array([px, pz]) + t_v * 2.42
            decal("hero", (float(vp_s[0]), y_top - 3.15, float(vp_s[1])), 2.40, 0.56, rot(math.atan2(t_v[0], t_v[1])), 53)

        # (b) 기둥 목록(일반 T형 교각 1본, 문형교각 #9 는 다리 2본!)
        legs = pr.get("legs", [{"x": px, "z": pz, "base": y_base}])
        for li, lg in enumerate(legs):
            lx, lz, lb = float(lg["x"]), float(lg["z"]), float(lg["base"])
            gy = hg(lx, lz)
            h_col = max(1.5, y_top - 3.2 - lb)
            # 내진 보강 강판 띠(하부 3.5m, 2.8m 교각 외피를 2.90m로 감쌈!) + 안전 충돌방지 노랑/검정 줄무늬 띠(2.96m)
            if pr.get("on") != "물":
                box("girder_steel", (lx, gy + 1.65, lz), (2.90, 3.3, 2.90), rr_p, (0.58, 0.60, 0.62))
                box("stripe", (lx, gy + 0.72, lz), (2.96, 0.44, 2.96), rr_p)                             # 시인성 안전 띠!
                # 실제 텍스처 교각 관리번호판(朝霧線 P-4, cell 52[0]) + 반대면 高架下 管理区(cell 52[3])!
                p_sign = np.array([lx, lz]) + t_v * 1.50
                syaw = math.atan2(t_v[0], t_v[1])
                box("car_paint", (float(p_sign[0]), gy + 2.75, float(p_sign[1])), (0.78, 0.78, 0.06), rot(syaw), (0.94, 0.96, 0.98))
                dsub((float(p_sign[0] + t_v[0] * 0.038), gy + 2.75, float(p_sign[1] + t_v[1] * 0.038)), 0.74, 0.74, rot(syaw), 52, 0)
                p_back = np.array([lx, lz]) - t_v * 1.50
                box("car_paint", (float(p_back[0]), gy + 2.75, float(p_back[1])), (0.78, 0.78, 0.06), rot(syaw + math.pi), (0.94, 0.96, 0.98))
                dsub((float(p_back[0] - t_v[0] * 0.038), gy + 2.75, float(p_back[1] - t_v[1] * 0.038)), 0.74, 0.74, rot(syaw + math.pi), 52, 3)
            # 우수 배수관(排水管, 기둥 측면을 타고 내려와 콘크리트 집수구 集水桝으로!)
            dp = np.array([lx, lz]) + r_v * 1.56
            cyl("metal_dark", (float(dp[0]), lb - 0.2, float(dp[1])), (0, 1, 0), max(1.0, y_top - 1.6 - lb), 0.13, n=8, col=(0.24, 0.26, 0.28))
            for cy_ in np.arange(lb + 1.2, y_top - 2.0, 2.8):
                cyl("rust_iron", (float(dp[0]), cy_, float(dp[1])), (0, 1, 0), 0.10, 0.16, n=8)          # 배관 고정 클램프
            if pr.get("on") != "물":
                box("pier_conc", (float(dp[0]), gy + 0.18, float(dp[1])), (0.68, 0.42, 0.68), rr_p)     # 지상 集水桝
                # 교각 옆 고압 변압기 캐비닛 & 도로보수 라바콘(도시 교각 #2,#3,#4,#7,#8)
                if pi in (2, 3, 4, 7, 8) and li == 0:
                    cb = np.array([lx, lz]) - r_v * 2.15
                    yc = hg(float(cb[0]), float(cb[1]))
                    box("paint_metal", (float(cb[0]), yc + 0.85, float(cb[1])), (0.85, 1.65, 0.62), rr_p, (0.70, 0.72, 0.68))
                    for kc in range(3):
                        cp = cb + t_v * (0.95 + kc * 0.48)
                        cyl("mail_red", (float(cp[0]), hg(float(cp[0]), float(cp[1])), float(cp[1])), (0, 1, 0), 0.68, 0.18, 0.04, n=8, col=(0.94, 0.30, 0.12))
    print(f"[mountain] Shuto-style highway underside built: {len(idxs_g)-1} box-girder spans, {len(piers)} piers w/ bearings & drains")


# ------------------------------------------------------------------ 10. 고가 하부(高架下) 도시 활용 공간(月極駐車場·防災倉庫·높이제한 4.2m·변압기 철망)
def mtn_highway_under_urban():
    """수도고속도로 교각 #2·#7·#9 하부 빈 공간을 일본 실존 高架下 활용 방식(월극 주차장·방재창고·변압기 철망·높이제한 게이트)으로 채움."""
    def _fence_run(a, b, h=1.85, col=(0.68, 0.72, 0.72)):
        ax, az = float(a[0]), float(a[1]); bx, bz = float(b[0]), float(b[1])
        L = math.hypot(bx - ax, bz - az)
        if L < 0.3: return
        tx, tz = (bx - ax) / L, (bz - az) / L
        rr = rot(yaw_of(tx, tz))
        n_p = max(2, int(round(L / 2.0)))
        for k in range(n_p + 1):
            px, pz = ax + tx * (L * k / n_p), az + tz * (L * k / n_p)
            yp = hg(px, pz)
            cyl("metal_light", (px, yp - 0.1, pz), (0, 1, 0), h + 0.1, 0.028, n=6, col=col)
        mx, mz = 0.5 * (ax + bx), 0.5 * (az + bz); ym = hg(mx, mz)
        for hy in (0.12, h * 0.5, h - 0.04):
            box("metal_light", (mx, ym + hy, mz), (L, 0.032, 0.032), rr, col)
        # 반투명 철망 느낌의 격자 살대(0.45m 간격 세로 철선)
        n_w = max(4, int(L / 0.45))
        for kw in range(1, n_w):
            wx, wz = ax + tx * (L * kw / n_w), az + tz * (L * kw / n_w)
            cyl("metal_light", (wx, hg(wx, wz) + 0.12, wz), (0, 1, 0), h - 0.16, 0.008, n=4, col=(0.56, 0.60, 0.62))
        Fm = mkface((mx, mz), (-tz, tx), L)
        hcol(Fm, -L * 0.5, L * 0.5, -0.08, 0.08, ym, ym + h)

    def _height_gantry(cx, cz, yawv, span=5.2, h=3.8):
        """노랑·검정 줄무늬 높이제한 게이트(高さ制限 4.2m) + 아틀라스 경고판(cell 52[1])."""
        yc = hg(cx, cz)
        F = mkface((cx, cz), (math.sin(yawv), math.cos(yawv)), span)
        for su in (-span * 0.5, span * 0.5):
            pp = F.P(su, yc - 0.1, 0)
            cyl("car_paint", pp, (0, 1, 0), h + 0.25, 0.075, n=8, col=(0.94, 0.78, 0.14))
            hcol(F, su - 0.10, su + 0.10, -0.10, 0.10, yc, yc + h)
        # 상부 노랑·검정 교대 가로보 + 높이 제한 4.2m 표지판 양면
        n_s = 10; seg = span / n_s
        for ks in range(n_s):
            col_s = (0.94, 0.78, 0.14) if ks % 2 == 0 else (0.14, 0.14, 0.15)
            fb(F, "car_paint", -span * 0.5 + (ks + 0.5) * seg, yc + h, 0, seg + 0.01, 0.24, 0.16, col_s)
        fb(F, "car_paint", 0, yc + h - 0.42, 0, 0.78, 0.78, 0.05, (0.94, 0.80, 0.14))
        dsub(F.P(0, yc + h - 0.42, 0.032), 0.72, 0.72, rot(F.yaw), 52, 1)
        dsub(F.P(0, yc + h - 0.42, -0.032), 0.72, 0.72, rot(F.yaw + math.pi), 52, 1)

    # --- A) 교각 #2 북측(-72.0,-133.5, 평지 y=0.60): 高架下 月極駐車場(4면 아스팔트·주차선·차止め·철망·높이제한 게이트) ---
    yp2 = hg(-72.0, -133.2)
    sbox("asphalt", -76.4, -67.6, yp2 - 0.25, yp2 + 0.03, -137.0, -129.6, (0.34, 0.35, 0.36))
    # 주차 구획 흰 선 5줄 + 콘크리트 차止め(휠스토퍼) 4쌍
    for kx in range(5):
        lx_ = -75.8 + kx * 1.90
        sbox("plaster", lx_ - 0.04, lx_ + 0.04, yp2 + 0.03, yp2 + 0.05, -136.6, -132.2, (0.94, 0.94, 0.92))
        if kx < 4:
            cx_st = lx_ + 0.95
            for ox_ in (-0.42, 0.42):
                sbox("concrete", cx_st + ox_ - 0.26, cx_st + ox_ + 0.26, yp2 + 0.03, yp2 + 0.15, -136.1, -135.92, (0.76, 0.76, 0.74))
    # 3면 아연도금 철망 펜스(동측 -67.6 진입 개방!) + 月極駐車場 간판(cell 11) + 높이제한 4.2m 게이트
    _fence_run((-76.4, -137.0), (-67.6, -137.0))
    _fence_run((-76.4, -137.0), (-76.4, -129.6))
    _fence_run((-76.4, -129.6), (-71.2, -129.6))
    sbox("paint_metal", -67.68, -67.62, yp2 + 1.05, yp2 + 1.65, -136.5, -134.5, (0.94, 0.94, 0.92))
    decal("hero", (-67.60, yp2 + 1.35, -135.5), 1.90, 0.48, rot(math.pi / 2), 11)                 # 月極駐車場
    _height_gantry(-67.6, -132.4, math.pi / 2, span=4.8, h=3.6)

    # --- B) 교각 #7 동북측(-140.5, 29.0, 평지 y=12.8): 朝霧町 高架下 防災倉庫 + 철망 변압기실 + 높이제한 게이트 + 라바콘 ---
    yp7 = hg(-140.0, 29.0)
    sbox("pave_conc", -143.6, -135.2, yp7 - 0.45, yp7 + 0.04, 24.8, 32.2, (0.64, 0.65, 0.63))
    scol(-143.6, -135.2, yp7 - 0.45, yp7 + 0.04, 24.8, 32.2, "concrete")
    # 조립식 강판 防災倉庫(6.0 × 2.8 × 2.65m) + 슬라이딩 철문 + 실제 防災倉庫 朝霧町 표지(cell 52[2])!
    sbox("paint_metal", -142.8, -136.8, yp7 + 0.04, yp7 + 2.65, 25.4, 28.2, (0.86, 0.87, 0.84))
    sbox("tin_2", -143.0, -136.6, yp7 + 2.65, yp7 + 2.82, 25.2, 28.4, (0.48, 0.54, 0.58))
    sbox("metal_dark", -140.8, -138.6, yp7 + 0.06, yp7 + 2.15, 28.18, 28.26, (0.36, 0.40, 0.44))  # 슬라이딩 철문
    dsub((-137.7, yp7 + 1.72, 28.25), 0.86, 0.86, rot(0.0), 52, 2)                                # 防災倉庫 朝霧町!
    scol(-142.85, -136.75, yp7, yp7 + 2.8, 25.35, 28.25)
    # 철망으로 둘러싼 고압 변압기 큐비클(キュービクル) + 関係者以外立入禁止(cell 50[0])
    sbox("paint_metal", -143.2, -141.4, yp7 + 0.04, yp7 + 1.95, 29.5, 31.3, (0.66, 0.70, 0.68))
    scol(-143.25, -141.35, yp7, yp7 + 2.0, 29.45, 31.35)
    _fence_run((-143.5, 29.1), (-140.8, 29.1), h=1.9)
    _fence_run((-140.8, 29.1), (-140.8, 31.8), h=1.9)
    _fence_run((-140.8, 31.8), (-143.5, 31.8), h=1.9)
    dsub((-140.76, yp7 + 1.35, 30.45), 0.60, 0.60, rot(math.pi / 2), 50, 0)                       # 関係者以外立入禁止
    # 방재창고 앞 높이제한 4.2m 게이트 + 빨간 공사 바리케이드·라바콘 + 고가 하부 나트륨등
    _height_gantry(-136.0, 29.8, math.pi / 2, span=4.6, h=3.6)
    for cz_c in (28.7, 29.3, 29.9):
        cyl("mail_red", (-138.2, yp7 + 0.04, cz_c), (0, 1, 0), 0.68, 0.17, 0.04, n=8, col=(0.94, 0.30, 0.12))
    HERO_LIGHTS.append(dict(pos=[-139.6, yp7 + 3.6, 29.8], color="#ffd28a", range=14.0, energy=1.15, shadow=False))

    # --- C) 문형교각 #9(-91.8,-38.8) 도로 상부 횡보에 高さ制限 4.2m & 頭上注意 표지 부착! ---
    yp9 = hg(-91.8, -38.8)
    _height_gantry(-91.8, -34.2, 0.0, span=5.0, h=4.2)
    print("[mountain] Shuto urban under-viaduct facilities (Pier #2 parking, #7 disaster shed+cage, #9 gantry) built")


def mountain_build():
    for fn in (mtn_overlook_and_drive, mtn_eerie_ruin, mtn_cave_and_bunker, mtn_trails_and_forest,
               mtn_highway_tunnel, mtn_highway_details, mtn_deep_landmarks,
               mtn_river_underground_culvert, mtn_highway_underside_shuto, mtn_highway_under_urban):
        try:
            fn()
        except Exception as ex:
            import traceback; traceback.print_exc(); print("[mountain] fail", fn.__name__, ex)
