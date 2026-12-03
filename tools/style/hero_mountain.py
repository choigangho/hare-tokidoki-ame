# 작은 산(朝霧山 / 裏山, 중심 -36, 190, 정상 y≈46.3m) + 3겹 산길(메인 등산로·비밀 숲 미로·가드레일 전망 찻길)
# hero_shops.py 가 exec 로 읽음(전역 공유).
# - 신사(-130, 102)와 학교(x=22) 사이 남서쪽 빈 대지에 솟은 작은 산.
# - 1) 정상 전망대(山頂展望台, -36, 189, y=46.5m): 마을·학교 옥상·신사·기차·강·바다 파노라마!
# - 2) 산복 찻길(裏山林道) + 북향 가드레일 전망 커브(-36, 175.5, y=38.6m): 차 없는 한적한 산길, 가드레일 전망대 + 자판기 + 커브미러!
# - 3) 메인 등산로(裏山遊歩道): 신사 뒤쪽 ↔ 農道 ↔ 정상 전망대 ↔ 학교 서쪽 쪽문(통나무 계단·이정표).
# - 4) 비밀 숲 미로(けもの道 / 森の迷路): 빛바랜 빨간 리본을 따라 만나는
#      비밀기지 오두막(秘密基地)·여우 도리이 샛길(稲荷小径)·숲속 잊힌 연못(忘れ池)·옛 벽돌 배수지 유적(旧配水池跡).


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
        # 양쪽 지면 중 높은 쪽에 맞춰 지형 삼각형에 묻히지 않게 살짝 띄움
        yc = hg(xs[i], zs[i])
        yl = max(hg(lx, lz), yc - 0.15) + dy
        yr = max(hg(rx, rz), yc - 0.15) + dy
        vs.append(Vector((lx, yl, lz))); vs.append(Vector((rx, yr, rz)))
    for i in range(n - 1):
        a = 2 * i
        fs.append((a, a + 1, a + 3, a + 2))
    prim(mat, vs, fs, col)
    return list(zip(xs, zs, nv[:, 0], nv[:, 1]))


def _mtn_guardrail(samples, side=1, off=1.95, h=0.78):
    """일본식 하얀 철제 가드레일(ガードレール): 지주 + 2줄 물결 빔."""
    n = len(samples)
    if n < 2: return
    pts = []
    for x, z, nx, nz in samples:
        gx, gz = x + side * nx * off, z + side * nz * off
        pts.append(Vector((gx, hg(gx, gz), gz)))
    for i in range(n):
        if i % 2 == 0 or i == n - 1:
            cyl("metal_light", pts[i] - Vector((0, 0.1, 0)), (0, 1, 0), h + 0.12, 0.042, n=6, col=(0.76, 0.78, 0.80))
    for i in range(n - 1):
        a, b = pts[i], pts[i + 1]; d = b - a; L = d.length
        if L < 0.05: continue
        for hy in (h - 0.10, h - 0.28):
            cyl("car_paint", a + Vector((0, hy, 0)), d, L + 0.02, 0.055, n=6, col=(0.94, 0.94, 0.92))
        # 추락 방지 충돌(살짝 낮게 — 전망 시야 안 가림)
        mid = (a + b) * 0.5
        scol(mid.x - 0.18, mid.x + 0.18, mid.y - 0.1, mid.y + h + 0.15, mid.z - 0.18, mid.z + 0.18)


def _mtn_signpost(x, z, yaw=0.0):
    """산길 나무 이정표(道標, 양쪽 화살표 판)."""
    y = hg(x, z)
    cyl("wood_dark", (x, y - 0.15, z), (0, 1, 0), 1.95, 0.065, n=6)
    F = mkface((x, z), (math.sin(yaw), math.cos(yaw)), 1.0)
    fb(F, "wood", 0.34, y + 1.62, 0, 0.72, 0.16, 0.04, (0.76, 0.64, 0.44))
    fb(F, "wood", -0.34, y + 1.38, 0, 0.72, 0.16, 0.04, (0.76, 0.64, 0.44))
    scol(x - 0.12, x + 0.12, y - 0.1, y + 1.9, z - 0.12, z + 0.12)


def _mtn_bamboo_clump(cx, cz, count=9, seed=0):
    """대나무 숲 한 무더기(竹林): 마디 진 초록 줄기 + 상부 잎 뭉치."""
    rr = random.Random(seed)
    for k_ in range(count):
        x = cx + rr.uniform(-1.6, 1.6); z = cz + rr.uniform(-1.6, 1.6)
        y = hg(x, z); h_ = rr.uniform(6.5, 10.2)
        lean_x, lean_z = rr.uniform(-0.08, 0.08), rr.uniform(-0.08, 0.08)
        cyl("leaf", (x, y - 0.2, z), (lean_x, 1.0, lean_z), h_, 0.048, 0.025, n=6, col=(0.36, 0.56, 0.28))
        if k_ % 2 == 0:
            tx, tz = x + lean_x * h_ * 0.85, z + lean_z * h_ * 0.85
            blob("leaf", (tx, y + h_ * 0.86, tz), (1.35, 0.75, 1.35), sub=1, rough=0.35, seed=seed + k_,
                 colfn=leafcol((0.30, 0.54, 0.26), 0.22))


def _mtn_ribbon_marker(x, z, seed=0):
    """비밀 샛길 나무 줄기에 묶인 빛바랜 빨간 리본(사진부·등산 표식)."""
    y = hg(x, z)
    _sh_cedar(x, z, y, h=11.0 + (seed % 4), rad=1.7, seed=seed)
    box("cloth", (x, y + 1.48, z - 0.24), (0.07, 0.36, 0.03), rot(0.15, 0, 0.1), (0.86, 0.18, 0.16))
    box("cloth", (x + 0.22, y + 1.48, z), (0.03, 0.36, 0.07), rot(0, 0.1, -0.1), (0.86, 0.18, 0.16))


# ------------------------------------------------------------------ 1. 정상 전망대 (-36, 189, y = 46.5m)
def mtn_summit_observatory():
    """朝霧山 山頂展望台(y = 46.5m): 북쪽 마을·학교·신사·기차·강·바다가 한눈에 펼쳐지는 270도 파노라마 데크."""
    cx, cz = -36.0, 189.0; YD = 46.55
    dx0, dx1, dz0, dz1 = cx - 5.2, cx + 5.2, cz - 4.4, cz + 2.6                                  # 북쪽(-z)으로 살짝 내민 넓은 데크
    # 목조 데크 + 비탈 아래 기둥
    sbox("wood", dx0, dx1, YD - 0.22, YD, dz0, dz1, (0.58, 0.45, 0.32))
    scol(dx0, dx1, YD - 0.35, YD, dz0, dz1, "wood")
    for px in (dx0 + 0.5, cx - 1.8, cx + 1.8, dx1 - 0.5):
        for pz in (dz0 + 0.4, cz - 1.0, dz1 - 0.4):
            gy = hg(px, pz)
            if YD - gy > 0.15:
                cyl("wood_dark", (px, gy - 0.6, pz), (0, 1, 0), YD - gy + 0.5, 0.15, n=8)
    # 남쪽·동쪽·서쪽 진입 경사로(자연 지형 y≈46.1 → 데크 46.55 부드럽게 올라섬!)
    sramp_z(cx - 2.0, cx + 2.0, dz1, dz1 + 2.0, 45.2, 45.2, YD, hg(cx, dz1 + 2.0), "wood")
    sbox("wood", cx - 2.0, cx + 2.0, YD - 0.4, YD - 0.05, dz1, dz1 + 1.8, (0.56, 0.44, 0.30))
    sramp_x(dx0 - 2.0, dx0, cz - 1.2, cz + 1.2, 45.0, 45.0, hg(dx0 - 2.0, cz), YD, "wood")
    sramp_x(dx1, dx1 + 2.0, cz - 1.2, cz + 1.2, 45.0, 45.0, YD, hg(dx1 + 2.0, cz), "wood")
    # 북쪽 전망 난간 + 동·서 앞부분 난간(동·서·남 출입구 남김)
    for a_, b_ in (((dx0 + 0.1, YD, dz0 + 0.1), (dx1 - 0.1, YD, dz0 + 0.1)),
                   ((dx0 + 0.1, YD, dz0 + 0.1), (dx0 + 0.1, YD, cz - 1.3)),
                   ((dx1 - 0.1, YD, dz0 + 0.1), (dx1 - 0.1, YD, cz - 1.3))):
        _pipe_rail(a_, b_, h=1.02, posts=1.7, col=(0.30, 0.24, 0.18))
    scol(dx0, dx1, YD, YD + 1.05, dz0, dz0 + 0.18)
    scol(dx0, dx0 + 0.18, YD, YD + 1.05, dz0, cz - 1.3)
    scol(dx1 - 0.18, dx1, YD, YD + 1.05, dz0, cz - 1.3)
    # 중앙 방위표(方位盤) + 관광 쌍안경 2대 + 목조 파고라(정자 쉼터) + 벤치 2개 + 정상 표지석 + 공원등
    cyl("stone_cut", (cx, YD, dz0 + 1.2), (0, 1, 0), 0.92, 0.42, 0.36, n=12, col=(0.74, 0.72, 0.68))
    cyl("metal_light", (cx, YD + 0.92, dz0 + 1.2), (0, 1, 0), 0.05, 0.34, n=12, col=(0.76, 0.64, 0.32))  # 놋쇠 방위표
    scol(cx - 0.42, cx + 0.42, YD, YD + 1.0, dz0 + 0.78, dz0 + 1.62)
    for sx in (-2.6, 2.6):                                                                      # 동전 쌍안경 2대
        cyl("metal_light", (cx + sx, YD, dz0 + 0.65), (0, 1, 0), 1.32, 0.055, n=8, col=(0.76, 0.78, 0.80))
        box("metal_light", (cx + sx, YD + 1.38, dz0 + 0.58), (0.28, 0.14, 0.42), rot(0, -0.15, 0), (0.80, 0.82, 0.84))
    # 동남쪽 목조 파고라(지붕 쉼터) + 벤치
    px0, px1, pz0, pz1 = cx + 1.4, cx + 4.8, cz - 0.4, cz + 2.2
    for px in (px0, px1):
        for pz in (pz0, pz1): cyl("wood_dark", (px, YD, pz), (0, 1, 0), 2.65, 0.09, n=8)
    for uz in np.linspace(pz0 - 0.15, pz1 + 0.15, 7):
        sbox("wood_dark", px0 - 0.2, px1 + 0.2, YD + 2.62, YD + 2.74, uz - 0.05, uz + 0.05)
    for bx_ in (cx - 3.2, cx + 3.1):
        sbox("wood", bx_ - 1.1, bx_ + 1.1, YD + 0.42, YD + 0.48, cz + 0.7, cz + 1.18, (0.62, 0.48, 0.32))
        sbox("wood", bx_ - 1.1, bx_ + 1.1, YD + 0.48, YD + 0.84, cz + 1.14, cz + 1.20, (0.62, 0.48, 0.32))
        scol(bx_ - 1.12, bx_ + 1.12, YD, YD + 0.86, cz + 0.68, cz + 1.22)
    # 정상 공원등(따뜻한 저녁 빛)
    cyl("metal_dark", (dx0 + 0.5, YD, dz1 - 0.5), (0, 1, 0), 3.4, 0.055, n=8)
    blob("lamp", (dx0 + 0.5, YD + 3.55, dz1 - 0.5), (0.22, 0.22, 0.22), sub=1, rough=0.02, col=(1.0, 0.92, 0.72))
    HERO_LIGHTS.append(dict(pos=[dx0 + 0.5, YD + 3.4, dz1 - 0.5], color="#ffdca0", range=14.0, energy=1.15, shadow=False))
    print("[mountain] summit observatory built at y=46.55")


# ------------------------------------------------------------------ 2. 산복 찻길(裏山林道) + 북향 가드레일 전망 커브
def mtn_drive_road():
    """농도(-92, 160)에서 산허리를 감아 오르는 1.5차선 아스팔트 산길(차 없음!).
    북향 커브(-36, 175.5, y≈38.6m)에 하얀 가드레일·전망 포켓·벤치·자판기·커브미러 배치."""
    pts = [
        (-92.0, 158.0), (-82.0, 162.0), (-68.0, 166.0), (-52.0, 171.0),
        (-36.0, 175.5),                                                                         # 북향 가드레일 전망 커브!
        (-20.0, 177.5), (-8.0, 184.0), (-5.0, 194.0), (-14.0, 204.0),
        (-28.0, 204.0), (-36.0, 197.0),                                                         # 정상 아래 회차/전망 포켓
    ]
    samples = _mtn_ribbon(pts, 3.4, "asphalt_old", (0.78, 0.78, 0.76), dy=0.055, step=1.8)
    # 북쪽 바깥 비탈 구간에 하얀 가드레일(ガードレール) 설치
    north_guard = [s for s in samples if -72.0 <= s[0] <= -10.0 and s[1] <= 183.0]
    _mtn_guardrail(north_guard, side=-1, off=1.85, h=0.78)
    # 가드레일 전망 커브(張り出し見晴らし待避所, x -42.8..-29.2, z 173.4..177.2, 평탄 높이 y = 38.6m!)
    # 비탈에 옹벽으로 수평을 잡은 전망 포켓 + 북쪽 끝 하얀 철제 2줄 가드레일 + 벤치 + 자판기 + 커브미러!
    gx, gz = -36.0, 175.3; GY = 38.65
    sbox("stone", gx - 6.8, gx + 6.8, GY - 4.2, GY - 0.08, gz - 2.1, gz + 2.0, (0.64, 0.63, 0.60))  # 북쪽 비탈 옹벽 받침
    sbox("asphalt_old", gx - 6.8, gx + 6.8, GY - 0.08, GY + 0.02, gz - 2.1, gz + 2.0, (0.76, 0.76, 0.74))
    scol(gx - 6.8, gx + 6.8, GY - 0.5, GY + 0.02, gz - 2.1, gz + 2.0, "concrete")
    # 동·서 도로와 완만하게 잇는 6.5m 경사로(기울기 ~22°, 매끄럽게 걸어 오름!)
    sramp_x(gx - 13.3, gx - 6.8, gz - 2.0, gz + 2.0, hg(gx - 13.3, gz) - 1.5, GY - 0.8, hg(gx - 13.3, gz) + 0.05, GY + 0.02, "concrete")
    sramp_x(gx + 6.8, gx + 13.3, gz - 2.0, gz + 2.0, GY - 0.8, hg(gx + 13.3, gz) - 1.5, GY + 0.02, hg(gx + 13.3, gz) + 0.05, "concrete")
    # 북쪽 가장자리 하얀 2줄 가드레일(z = gz - 1.95) — 기대 서서 마을 내려다보는 핵심 전망 스폿!
    gz_n = gz - 1.95
    for px_ in np.arange(gx - 6.6, gx + 6.7, 2.2):
        cyl("metal_light", (px_, GY - 0.05, gz_n), (0, 1, 0), 0.84, 0.042, n=6, col=(0.76, 0.78, 0.80))
    for hy_ in (0.50, 0.70):
        cyl("car_paint", (gx - 6.6, GY + hy_, gz_n), (1, 0, 0), 13.2, 0.058, n=6, col=(0.95, 0.95, 0.93))
    scol(gx - 6.8, gx + 6.8, GY, GY + 0.88, gz_n - 0.14, gz_n + 0.14)
    _vending(gx + 5.2, gz + 1.35, GY, yaw=math.pi, body_col=(0.94, 0.94, 0.92))
    _curve_mirror(gx - 6.4, gz - 1.85, GY, yaw=0.45)
    _curve_mirror(-8.5, 180.5, hg(-8.5, 180.5), yaw=-0.8)
    sbox("wood", gx - 3.2, gx - 1.2, GY + 0.42, GY + 0.48, gz + 1.25, gz + 1.70, (0.60, 0.46, 0.30))
    scol(gx - 3.22, gx - 1.18, GY, GY + 0.50, gz + 1.22, gz + 1.72)
    # 정상 아래 회차 포켓(-36, 197.0) 아스팔트 원판
    py_ = hg(-36.0, 197.0)
    cyl("asphalt_old", (-36.0, py_ - 0.08, 197.0), (0, 1, 0), 0.14, 4.4, n=16, col=(0.78, 0.78, 0.76))
    print("[mountain] scenic drive road + north guardrail overlook built")


# ------------------------------------------------------------------ 3. 메인 등산로(裏山遊歩道) + 비밀 숲 미로(けもの道)
def mtn_trails_and_secrets():
    """메인 등산로(신사 뒤쪽 ↔ 정상 ↔ 학교 서쪽) + 길인지 애매한 비밀 숲 샛길 + 숨은 4대 명소."""
    # ---- A. 메인 등산로(통나무 계단 + 흙길): 신사 뒤쪽(-117, 106) → 農道(-90, 140) → 서쪽 능선 → 정상(-36, 189) → 동쪽 능선 → 학교 서쪽(22, 166 & 22, 200)
    trail_w = [(-117.0, 106.0), (-106.0, 122.0), (-90.0, 140.0), (-82.0, 162.0),
               (-72.0, 178.0), (-56.0, 186.0), (-42.0, 189.0)]
    trail_e = [(-30.0, 189.0), (-16.0, 190.0), (0.0, 193.0), (12.0, 197.0), (21.5, 199.0)]
    trail_sch_n = [(0.0, 193.0), (10.0, 182.0), (15.0, 170.0), (21.5, 166.0)]                   # 학교 1F 테라스(x=22, z=166) 연결!
    for tr in (trail_w, trail_e, trail_sch_n):
        _mtn_ribbon(tr, 1.9, "dirtpath", (0.76, 0.68, 0.56), dy=0.04, step=1.8)
    # 주요 갈림길 나무 이정표(道標 — 길 옆으로 비켜 세움)
    for sx, sz, yw in ((-89.0, 141.5, 0.5), (-43.0, 190.5, 0.0), (-29.0, 190.5, 0.2), (1.5, 191.5, -0.4), (20.2, 164.0, 1.4)):
        _mtn_signpost(sx, sz, yw)
    # 학교 서쪽 뒷마당(2F 레벨 y=30.8) ↔ 동쪽 산길(y=28.0) 연결 돌계단 (x 19..23, z 198..201)
    y_e0 = hg(19.0, 199.5)
    for k_ in range(8):
        xa = 19.0 + k_ * 0.45; yt = y_e0 + (30.8 - y_e0) * (k_ + 1) / 8
        sbox("stone_cut", xa, xa + 0.48, y_e0 - 0.3, yt, 198.2, 200.8, (0.76, 0.74, 0.70))
    sramp_x(19.0, 22.6, 198.2, 200.8, y_e0 - 0.3, 30.2, y_e0, 30.8, "concrete")

    # ---- B. 길인지 아닌지 애매한 비밀 숲 샛길(폭 1.0m 희미한 흙길 + 빨간 리본 표식)
    secret_paths = [
        [(-56.0, 186.0), (-64.0, 194.0), (-68.0, 198.0), (-56.0, 203.0), (-42.0, 204.0)],      # 여우 도리이 샛길
        [(-28.0, 204.0), (-20.0, 212.0), (-12.0, 210.0), (-4.0, 204.0), (0.0, 193.0)],          # 비밀기지 오두막 순환 샛길
        [(-20.0, 177.5), (-8.0, 172.0), (5.0, 173.0), (15.0, 170.0)],                           # 잊힌 숲속 연못 샛길
        [(-68.0, 166.0), (-58.0, 160.0), (-52.0, 158.0), (-44.0, 164.0), (-36.0, 175.5)],       # 옛 벽돌 배수지 지름길
    ]
    for sp in secret_paths:
        _mtn_ribbon(sp, 1.05, "dirt", (0.62, 0.58, 0.48), dy=0.03, step=2.0)

    # ---- C. 숨은 발견 1: 비밀기지 나무 오두막 (秘密基地, -12.0, 210.0, 걸어 들어감!)
    hx, hz = -12.0, 210.0
    # 북쪽 비탈(z=208) 높이에 맞춰 바닥을 수평으로 띄우고 돌 기초로 받쳐 지면이 안 파고들게!
    yh = max(hg(hx, hz - 2.2), hg(hx, hz), hg(hx, hz + 2.0)) + 0.08
    sbox("stone_cut", hx - 2.3, hx + 2.3, yh - 1.8, yh + 0.16, hz - 2.0, hz + 2.0, (0.64, 0.62, 0.58))
    sbox("wood", hx - 2.2, hx + 2.2, yh + 0.12, yh + 0.18, hz - 1.9, hz + 1.9, (0.52, 0.40, 0.28))
    scol(hx - 2.3, hx + 2.3, yh - 1.8, yh + 0.18, hz - 2.0, hz + 2.0, "wood")
    sramp_z(hx - 0.8, hx + 0.8, hz - 3.2, hz - 1.9, yh - 1.2, yh - 0.4, hg(hx, hz - 3.2), yh + 0.18, "wood")
    # 4벽(북벽 z = hz - 1.9 에 출입구 열림 + 열리는 나무 문!)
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
    # 오두막 안 소품(나무 책상·필름 통·옛 사진 핀보드·맥주 상자 의자·따뜻한 등불)
    sbox("wood", hx - 1.8, hx + 1.2, yh + 0.86, yh + 0.92, hz + 0.9, hz + 1.65, (0.62, 0.48, 0.32))
    scol(hx - 1.8, hx + 1.2, yh + 0.18, yh + 0.92, hz + 0.9, hz + 1.65)
    sbox("plastic", hx - 0.4, hx - 0.22, yh + 0.92, yh + 1.02, hz + 1.18, hz + 1.28, (0.12, 0.12, 0.13))  # 낡은 카메라
    for k_ in range(3):
        cyl("plastic", (hx + 0.1 + k_ * 0.12, yh + 0.92, hz + 1.25), (0, 1, 0), 0.06, 0.022, n=8, col=(0.14, 0.14, 0.15))
    sbox("plastic", hx - 0.8, hx - 0.35, yh + 0.18, yh + 0.54, hz + 0.2, hz + 0.65, (0.86, 0.70, 0.16))   # 맥주 상자 의자
    decal("hero", (hx - 2.05, yh + 1.48, hz), 2.0, 0.55, rot(math.pi / 2), 25)                             # 사진부 흑백 사진들!
    HERO_LIGHTS.append(dict(pos=[hx, yh + 2.15, hz], color="#ffc984", range=6.5, energy=1.05, shadow=False))

    # ---- D. 숨은 발견 2: 여우 도리이 샛길 (稲荷小径, -66, 198 → -55, 203)
    for k_ in range(7):
        t_ = k_ / 6.0
        tx_ = -66.5 + t_ * 10.5; tz_ = 197.5 + t_ * 4.8
        _torii(tx_, tz_, hg(tx_, tz_), yaw=-1.15, w=1.55, h=2.05, stone=False, tablet=False)
    # 끝자락 작은 여우 사당(お稲荷様) + 석등
    ix, iz = -54.0, 203.2; yi = hg(ix, iz)
    sbox("stone_cut", ix - 0.85, ix + 0.85, yi - 0.8, yi + 0.55, iz - 0.85, iz + 0.85, SHR_STN)
    sbox("vermilion", ix - 0.48, ix + 0.48, yi + 0.55, yi + 1.48, iz - 0.45, iz + 0.45)
    roof_gable(ix, iz, 0.58, 0.65, yi + 1.48, 0.55, 0.25, 0.2, math.pi / 2, "tile", rafters=False, gutter=False, wave_seg=0)
    scol(ix - 0.88, ix + 0.88, yi - 0.5, yi + 1.9, iz - 0.88, iz + 0.88)
    _stone_lantern(ix - 1.4, iz - 1.1, hg(ix - 1.4, iz - 1.1), lit=True)

    # ---- E. 숨은 발견 3: 숲속 잊힌 연못 & 낡은 나무 데크 (忘れ池, 6.0, 174.0)
    px, pz = 6.0, 174.0; yp = hg(px, pz)
    cyl("stone", (px, yp - 0.6, pz), (0, 1, 0), 0.72, 4.6, n=18, col=(0.54, 0.58, 0.52))
    cyl("water", (px, yp + 0.12, pz), (0, 1, 0), 0.04, 4.15, n=18)
    # 낡은 나무 나루 데크(연못 서쪽에서 수면 위로 뻗음)
    sbox("wood", px - 5.2, px - 1.6, yp + 0.24, yp + 0.34, pz - 0.9, pz + 0.9, (0.50, 0.40, 0.30))
    scol(px - 5.2, px - 1.6, yp - 0.2, yp + 0.34, pz - 0.9, pz + 0.9, "wood")
    for dx_ in (-4.8, -3.2, -1.8):
        for dz_ in (-0.75, 0.75): cyl("wood_dark", (px + dx_, yp - 0.4, pz + dz_), (0, 1, 0), 0.72, 0.07, n=6)
    for k_, ang in enumerate((0.4, 1.2, 2.1, 3.8, 4.9, 5.7)):                                   # 연못가 이끼 바위 + 갈대
        rx, rz = px + math.cos(ang) * 4.3, pz + math.sin(ang) * 4.3
        blob("stone", (rx, yp + 0.25, rz), (0.65, 0.42, 0.55), sub=1, rough=0.35, seed=910 + k_, col=(0.56, 0.60, 0.52))

    # ---- F. 숨은 발견 4: 옛 메이지 벽돌 배수지 유적 (旧配水池跡, -52.0, 158.0, 북쪽 산자락에 반쯤 묻힘)
    rx, rz = -52.0, 158.0; yr = hg(rx, rz)
    sbox("brick", rx - 3.0, rx + 3.0, yr - 0.6, yr + 2.8, rz - 0.5, rz + 2.4, (0.64, 0.38, 0.30))
    sbox("stone_cut", rx - 3.15, rx + 3.15, yr + 2.8, yr + 3.05, rz - 0.62, rz + 2.52, (0.68, 0.67, 0.63))
    sbox("interior", rx - 0.95, rx + 0.95, yr, yr + 2.15, rz - 0.54, rz - 0.44)                 # 어두운 아치 입구
    for gx_ in np.linspace(rx - 0.85, rx + 0.85, 7):                                            # 녹슨 쇠창살 문
        cyl("paint_metal", (gx_, yr, rz - 0.52), (0, 1, 0), 2.12, 0.025, n=6, col=(0.36, 0.24, 0.18))
    scol(rx - 3.1, rx + 3.1, yr - 0.5, yr + 3.0, rz - 0.55, rz + 2.45)

    # ---- G. 숲 미로 식생: 삼나무 군락 + 대나무 숲 + 빨간 리본 표식 나무(북쪽 전망 시야 -46..-24, z<185 는 낮게 비워 전망 확보!)
    ribbon_trees = [(-60.0, 189.0), (-58.0, 196.0), (-24.0, 206.0), (-6.0, 174.0), (-56.0, 162.0)]
    for i_, (tx_, tz_) in enumerate(ribbon_trees):
        _mtn_ribbon_marker(tx_, tz_, seed=920 + i_)
    cedar_ring = [
        # 서쪽 숲(신사 ↔ 산)
        (-108.0, 114.0, 14.0), (-114.0, 128.0, 15.0), (-98.0, 128.0, 13.5), (-102.0, 138.0, 14.5),
        (-86.0, 172.0, 13.0), (-78.0, 188.0, 14.2), (-72.0, 196.0, 15.0), (-66.0, 208.0, 14.5),
        (-58.0, 212.0, 15.2), (-48.0, 214.0, 14.8), (-36.0, 216.0, 15.5), (-22.0, 218.0, 14.6),
        # 동쪽·남쪽 숲(산 ↔ 학교 사이 미로감 형성!)
        (-4.0, 214.0, 14.5), (6.0, 210.0, 15.0), (14.0, 208.0, 13.5), (16.0, 190.0, 13.0),
        (12.0, 182.0, 12.8), (14.0, 162.0, 13.5), (2.0, 164.0, 12.5), (-10.0, 166.0, 12.0),
        (-66.0, 156.0, 13.5), (-76.0, 156.0, 14.0), (-46.0, 202.0, 13.0), (-24.0, 196.0, 12.5),
    ]
    for i_, (cx_, cz_, ch_) in enumerate(cedar_ring):
        _sh_cedar(cx_, cz_, hg(cx_, cz_), h=ch_, rad=2.1 + (i_ % 3) * 0.35, seed=940 + i_)
    # 대나무 숲 군락 6곳(오두막·여우길·연못 주변 신비로운 분위기!)
    for i_, (bx_, bz_) in enumerate(((-16.0, 206.0), (-6.0, 208.0), (-16.0, 214.0), (-62.0, 202.0), (10.0, 178.0), (-46.0, 160.0))):
        _mtn_bamboo_clump(bx_, bz_, count=9, seed=970 + i_)
    _block([(-84.0, 154.0), (16.0, 154.0), (16.0, 224.0), (-84.0, 224.0)])
    print("[mountain] trails, secret forest maze, cabin, inari, pond, brick ruin built")


def mountain_build():
    for fn in (mtn_summit_observatory, mtn_drive_road, mtn_trails_and_secrets):
        try:
            fn()
        except Exception as ex:
            import traceback; traceback.print_exc(); print("[mountain] fail", fn.__name__, ex)
