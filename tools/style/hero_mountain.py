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

    # ---- F. 빽빽한 산림 & 하층 식생 (정말 산속을 헤치고 뒤지는 느낌! 길·동굴·전망 시야는 자동 회피)
    all_paths = [trail_main_w, trail_main_e, trail_sch_s] + secret_paths + [[(-74.0, 125.0), (-70.0, 138.0), (-56.0, 150.0), (-36.0, 156.0), (-18.0, 162.0), (-8.0, 176.0), (-12.0, 192.0), (-26.0, 200.0)]]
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
        # 신사 경내·북동 시야, 중턱 전망대/가드레일 북향 시야, 동굴 입구/지붕 앞, 오두막, 연못, 금족지 중앙, 고속도로 터널 앞 제외
        if -166 <= x <= -114 and 62 <= z <= 122: return False
        if -70 <= x <= -26 and 126 <= z <= 165: return False                                    # 전망대·가드레일 북향 조망 창!
        if -116 <= x <= -100 and 160 <= z <= 198: return False                                  # 동굴 입구·지붕(지붕 위는 별도 소수 배치)
        if math.hypot(x - (-148.0), z - 174.0) < 7.2: return False                              # 금족지 중앙
        if math.hypot(x - (-22.0), z - 206.0) < 5.5: return False                               # 비밀기지 오두막
        if math.hypot(x - 6.0, z - 174.0) < 6.2: return False                                   # 잊힌 연못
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


def mountain_build():
    for fn in (mtn_overlook_and_drive, mtn_eerie_ruin, mtn_cave_and_bunker, mtn_trails_and_forest, mtn_highway_tunnel):
        try:
            fn()
        except Exception as ex:
            import traceback; traceback.print_exc(); print("[mountain] fail", fn.__name__, ex)
