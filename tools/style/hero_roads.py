# 보행자 중심 도로 표지·횡단보도·신호등·절벽 가드레일(hero_shops.py 가 exec 로 읽음, 같은 전역 공유).
# 원칙: 길 위 정차 차량 없음(차는 공식 주차장·버스전용 구획에만). 최소한의 현실적 교통안전 요소만 배치.
#   1) 3곳 횡단보도 + 신호등(朝霧駅東口 교차로 · 아케이드 끝 押しボタン式 · 학교 정문 앞 スクールゾーン)
#   2) 주요 골목 합류부 止まれ 일시정지 표지 + 정지선
#   3) 학교坂(九十九折) · 옛 국도(旧街道) 축대 절벽면 흰색 강철 ガードレール

HERO_SIGNALS = []   # {"pos":[x,y,z], "yaw":rad, "kind":"veh"|"ped", "phase":0|1} → hero_v9z.json → Town9.gd
HERO_PROMENADE_A = {}   # {"petals_centers": [[x,y,z], ...]} → hero_v9z.json → Town9.gd _setup_promenade_a()


def _road_strip(a, b, w, col, mat="plaster", dy=0.275, step=1.5):
    """도로 리본(RLIFT=0.25) 위에 밀착하는 노면 도색 띠(a→b, 폭 w)."""
    a = np.array(a, float); b = np.array(b, float)
    d = b - a; L = float(np.linalg.norm(d))
    if L < 0.05: return
    t = d / L; n = np.array([-t[1], t[0]]) * (w / 2.0)
    k = max(1, int(math.ceil(L / step)))
    for i in range(k):
        p0 = a + t * (L * i / k); p1 = a + t * (L * (i + 1) / k)
        vs = [p0 - n, p1 - n, p1 + n, p0 + n]
        prim(mat, _up([(float(v[0]), hg(float(v[0]), float(v[1])) + dy, float(v[1])) for v in vs]), [(0, 1, 2, 3)], col)


def _zebra(cx, cz, tx, tz, length=3.0, width=5.0, stop_dirs=(1, -1)):
    """일본식 흰색 횡단보도(폭 0.45m·간격 0.45m) + 상류 정지선.
    (tx, tz) = 보행자가 건너는 방향(도로를 가로지르는 단위벡터), 도로 진행 방향 = (-tz, tx)."""
    L_t = math.hypot(tx, tz)
    tx, tz = tx / L_t, tz / L_t
    rx, rz = -tz, tx                              # 도로 주행축(횡단보도 줄무늬가 길게 놓이는 방향)
    W_COL = (0.95, 0.95, 0.92)
    pitch = 0.90; bar_w = 0.44
    n_bars = max(3, int((width - 0.3) / pitch))
    span = (n_bars - 1) * pitch
    for i in range(n_bars):
        u = -span / 2.0 + i * pitch
        mx, mz = cx + tx * u, cz + tz * u
        a = (mx - rx * (length / 2.0), mz - rz * (length / 2.0))
        b = (mx + rx * (length / 2.0), mz + rz * (length / 2.0))
        _road_strip(a, b, bar_w, W_COL, dy=0.278, step=1.2)
    # 상·하류 정지선(停止線, 횡단보도에서 1.6m 앞, 폭 0.36m)
    for sd in stop_dirs:
        sx, sz = cx + rx * sd * (length / 2.0 + 1.6), cz + rz * sd * (length / 2.0 + 1.6)
        a = (sx - tx * (width / 2.0 - 0.2), sz - tz * (width / 2.0 - 0.2))
        b = (sx + tx * (width / 2.0 - 0.2), sz + tz * (width / 2.0 - 0.2))
        _road_strip(a, b, 0.36, W_COL, dy=0.278, step=1.5)


def _signal_pole(x, z, arm_dir, veh_face_dir, ped_face_dir=None, phase=0,
                 plate_cell=None, pushbutton=False, pole_h=5.8, arm_len=2.5):
    """일본식 아연도금 신호주 + 가로 3색 차량 신호기 + (선택) 세로 2색 보행자 신호기 + 누름버튼."""
    if in_bldg(x, z, 0.25):
        print(f"[roads] signal skip in_bldg ({x:.1f},{z:.1f})")
        return
    y = hg(x, z)
    POLE_C = (0.76, 0.78, 0.79)
    BODY_C = (0.86, 0.87, 0.85)
    HOOD_C = (0.22, 0.23, 0.24)
    # 1) 기둥 + 기초 플랜지
    cyl("paint_metal", (x, y - 0.1, z), (0, 1, 0), pole_h + 0.1, 0.085, 0.068, n=10, col=POLE_C)
    cyl("concrete", (x, y - 0.1, z), (0, 1, 0), 0.22, 0.18, 0.15, n=10, col=(0.72, 0.72, 0.70))
    # 충돌 + 잡소품 배제
    F0 = mkface((x, z), (1.0, 0.0), 1.0)
    hcol(F0, -0.14, 0.14, -0.14, 0.14, y - 0.2, y + 3.0)
    _block([(x - 0.35, z - 0.35), (x + 0.35, z - 0.35), (x + 0.35, z + 0.35), (x - 0.35, z + 0.35)])
    # 2) 수평 캔틸레버 암 + 상단 보조 브레이스
    ax, az = arm_dir; al = math.hypot(ax, az); ax, az = ax / al, az / al
    ya = y + pole_h - 0.55
    cyl("paint_metal", (x, ya, z), (ax, 0, az), arm_len, 0.048, 0.036, n=8, col=POLE_C)
    # 위쪽 대각선 버팀대
    dx_b, dy_b, dz_b = ax * (arm_len * 0.72), -0.45, az * (arm_len * 0.72)
    Lb = math.sqrt(dx_b * dx_b + dy_b * dy_b + dz_b * dz_b)
    cyl("paint_metal", (x, ya + 0.45, z), (dx_b / Lb, dy_b / Lb, dz_b / Lb), Lb, 0.024, n=6, col=POLE_C)
    # 3) 가로 3색 차량용 신호등 몸통(1.26m × 0.40m × 0.28m) + 3개 차광 갓(バイザー)
    hx, hz = x + ax * (arm_len - 0.42), z + az * (arm_len - 0.42)
    vx, vz = veh_face_dir; vl = math.hypot(vx, vz); vx, vz = vx / vl, vz / vl
    Fv = mkface((hx, hz), (vx, vz), 1.0)
    fb(Fv, "paint_metal", 0, ya, 0, 1.26, 0.40, 0.26, BODY_C)
    # 앞면 검은 베젤 + 3개 원형 갓(좌=청/녹, 중=황, 우=적; 일본 신호 기준)
    fb(Fv, "metal_dark", 0, ya, 0.132, 1.18, 0.34, 0.02, HOOD_C)
    for u_l in (-0.38, 0.0, 0.38):
        # 갓(위·옆을 감싸는 짧은 후드)
        fb(Fv, "metal_dark", u_l, ya + 0.145, 0.22, 0.28, 0.025, 0.18, HOOD_C)
        for su in (-1, 1):
            fb(Fv, "metal_dark", u_l + su * 0.135, ya + 0.04, 0.20, 0.022, 0.20, 0.14, HOOD_C)
    # 실시간 점등 렌즈 위치 기록(Town9.gd _setup_signals)
    vp = Fv.P(0, ya, 0.148)
    HERO_SIGNALS.append(dict(pos=[round(vp[0], 3), round(vp[1], 3), round(vp[2], 3)],
                             yaw=round(Fv.yaw, 4), kind="veh", phase=int(phase)))
    # 교차로 지명판(예: 朝霧駅東口)
    if plate_cell is not None:
        mp = Fv.P(0, ya - 0.36, 0.0)
        fb(Fv, "paint_metal", 0, ya - 0.36, 0, 1.20, 0.30, 0.04, (0.90, 0.91, 0.90))
        decal("hero", Fv.P(0, ya - 0.36, 0.024), 1.16, 0.28, rot(Fv.yaw), plate_cell)
        decal("hero", Fv.P(0, ya - 0.36, -0.024), 1.16, 0.28, rot(Fv.yaw + math.pi), plate_cell)
    # 4) 세로 2색 보행자 신호기(y + 3.05m)
    if ped_face_dir is not None:
        px, pz = ped_face_dir; pl = math.hypot(px, pz); px, pz = px / pl, pz / pl
        # 기둥 옆 0.22m 지점에 브래킷으로 부착
        bx_p, bz_p = x + px * 0.18, z + pz * 0.18
        Fp = mkface((bx_p, bz_p), (px, pz), 1.0)
        yp = y + 3.05
        fb(Fp, "paint_metal", 0, yp, 0, 0.36, 0.72, 0.22, BODY_C)
        fb(Fp, "metal_dark", 0, yp, 0.112, 0.30, 0.64, 0.02, HOOD_C)
        for dy_l in (0.16, -0.16):
            fb(Fp, "metal_dark", 0, yp + dy_l + 0.13, 0.19, 0.26, 0.022, 0.16, HOOD_C)
        pp = Fp.P(0, yp, 0.128)
        HERO_SIGNALS.append(dict(pos=[round(pp[0], 3), round(pp[1], 3), round(pp[2], 3)],
                                 yaw=round(Fp.yaw, 4), kind="ped", phase=int(phase)))
        # 누름버튼식 신호기(押しボタン式): 노란 버튼 상자 + 파란 안내판
        if pushbutton:
            Fpb = mkface((x + px * 0.13, z + pz * 0.13), (px, pz), 1.0)
            fb(Fpb, "car_paint", 0, y + 1.12, 0, 0.14, 0.24, 0.11, (0.94, 0.78, 0.14))   # 노란 버튼 박스
            fb(Fpb, "plastic", 0, y + 1.09, 0.06, 0.06, 0.06, 0.02, (0.86, 0.16, 0.14))  # 빨간 누름 버튼
            fb(Fpb, "paint_metal", 0, y + 2.15, 0, 0.42, 0.42, 0.03, (0.90, 0.90, 0.88))
            dsub(Fpb.P(0, y + 2.15, 0.020), 0.40, 0.40, rot(Fpb.yaw), 40, 1)


def _stop_sign(x, z, face_dir, stop_line_pos=None, line_dir=None, line_w=3.2):
    """일본식 빨간 역삼각 止まれ 표지 + 도로 정지선."""
    if not in_bldg(x, z, 0.25):
        y = hg(x, z)
        fx, fz = face_dir; fl = math.hypot(fx, fz); fx, fz = fx / fl, fz / fl
        F = mkface((x, z), (fx, fz), 1.0)
        cyl("paint_metal", (x, y - 0.08, z), (0, 1, 0), 2.55, 0.030, n=8, col=(0.82, 0.83, 0.82))
        fb(F, "paint_metal", 0, y + 2.25, 0, 0.62, 0.62, 0.025, (0.84, 0.85, 0.84))
        dsub(F.P(0, y + 2.25, 0.016), 0.60, 0.60, rot(F.yaw), 40, 0)
        hcol(F, -0.06, 0.06, -0.06, 0.06, y, y + 2.5)
        _block([(x - 0.25, z - 0.25), (x + 0.25, z - 0.25), (x + 0.25, z + 0.25), (x - 0.25, z + 0.25)])
    if stop_line_pos is not None and line_dir is not None:
        sx, sz = stop_line_pos
        lx, lz = line_dir; ll = math.hypot(lx, lz); lx, lz = lx / ll, lz / ll
        a = (sx - lx * (line_w / 2.0), sz - lz * (line_w / 2.0))
        b = (sx + lx * (line_w / 2.0), sz + lz * (line_w / 2.0))
        _road_strip(a, b, 0.34, (0.95, 0.95, 0.92), dy=0.278, step=1.2)


def _flag_box(x, z, face_dir):
    """일본 스쿨존 횡단보도 옆 노란 횡단기(横断旗) 함 + 通学路 주의 표지."""
    if in_bldg(x, z, 0.25): return
    y = hg(x, z)
    fx, fz = face_dir; fl = math.hypot(fx, fz); fx, fz = fx / fl, fz / fl
    F = mkface((x, z), (fx, fz), 1.0)
    cyl("paint_metal", (x, y - 0.08, z), (0, 1, 0), 2.45, 0.032, n=8, col=(0.82, 0.83, 0.82))
    fb(F, "paint_metal", 0, y + 2.15, 0, 0.56, 0.56, 0.025, (0.94, 0.94, 0.90))
    dsub(F.P(0, y + 2.15, 0.016), 0.54, 0.54, rot(F.yaw), 40, 2)
    dsub(F.P(0, y + 2.15, -0.016), 0.54, 0.54, rot(F.yaw + math.pi), 40, 2)
    # 노란 횡단기 통 + 꽂힌 노란 깃발 2개
    cyl("car_paint", F.P(0.10, y + 0.72, 0.0), (0, 1, 0), 0.42, 0.055, n=8, col=(0.96, 0.80, 0.12))
    for k, tilt in enumerate((-0.12, 0.14)):
        base = Vector(F.P(0.10 + (k - 0.5) * 0.04, y + 0.82, 0.0))
        cyl("wood", base, (tilt, 1.0, 0.05), 0.68, 0.010, n=5, col=(0.76, 0.62, 0.40))
        fp = base + Vector((tilt * 0.52, 0.54, 0.03))
        box("cloth", fp, (0.28, 0.22, 0.015), rot(F.yaw + 0.2 * k), (0.96, 0.82, 0.10))
    hcol(F, -0.08, 0.16, -0.08, 0.08, y, y + 2.4)


def _cliff_guardrail_run(pts, half_w, min_drop=0.80):
    """도로 폴리라인의 낭떠러지(내리막) 바깥쪽 가장자리에만 일본식 흰색 강철 ガードレール 배치."""
    P = np.array(pts, float)
    n_seg = 0
    for a, b in zip(P[:-1], P[1:]):
        d = b - a; L = float(np.linalg.norm(d))
        if L < 2.2: continue
        t = d / L; n = np.array([-t[1], t[0]])
        # 양쪽 끝 1.6m 여백(교차로·꺾임 진입부 방해 금지)
        s0 = 1.6; s1 = L - 1.6
        if s1 - s0 < 1.8: continue
        steps = max(1, int((s1 - s0) / 2.2))
        for side in (1, -1):
            run_pts = []
            for i in range(steps + 1):
                s = s0 + (s1 - s0) * i / steps
                c = a + t * s
                edge = c + n * side * (half_w + 0.18)
                outer = c + n * side * (half_w + 3.2)
                yc = hg(float(c[0]), float(c[1]))
                ye = hg(float(edge[0]), float(edge[1]))
                yo = hg(float(outer[0]), float(outer[1]))
                # 바깥이 확실히 내리막이고 건물·다른 도로와 안 겹칠 때만
                ok = (yc - yo >= min_drop) and (not in_bldg(float(edge[0]), float(edge[1]), 0.6))
                if ok:
                    run_pts.append((float(edge[0]), max(ye, yc) + 0.18, float(edge[1])))
                else:
                    if len(run_pts) >= 2:
                        _emit_guardrail(run_pts); n_seg += len(run_pts) - 1
                    run_pts = []
            if len(run_pts) >= 2:
                _emit_guardrail(run_pts); n_seg += len(run_pts) - 1
    return n_seg


def _emit_guardrail(pts3):
    """연속된 3D 점열을 따라 흰색 강철 2리브 ガードレール(높이 0.72m) + 기둥 + 반사판 생성."""
    WC = (0.94, 0.94, 0.91)
    for i, p in enumerate(pts3):
        cyl("car_paint", (p[0], p[1] - 0.40, p[2]), (0, 1, 0), 1.13, 0.045, n=6, col=WC)
    for a, b in zip(pts3[:-1], pts3[1:]):
        va, vb = Vector(a), Vector(b); dv = vb - va; L = dv.length
        if L < 0.2: continue
        mid = (va + vb) * 0.5
        yaw = yaw_of(dv.x, dv.z)
        pitch = math.asin(max(-0.9, min(0.9, dv.y / L)))
        rr = rot(yaw, 0.0, pitch)
        # 2줄 수평 골판 가드레일 보
        box("car_paint", (mid.x, mid.y + 0.58, mid.z), (L + 0.06, 0.28, 0.07), rr, WC)
        box("metal_dark", (mid.x, mid.y + 0.58, mid.z), (L + 0.02, 0.05, 0.08), rr, (0.76, 0.77, 0.76))
        # 충돌 상자(추락 방지)
        Fm = mkface((mid.x, mid.z), (-dv.z / L, dv.x / L), 1.0)
        hcol(Fm, -L / 2.0, L / 2.0, -0.08, 0.08, min(a[1], b[1]) - 0.1, max(a[1], b[1]) + 0.78)
    # 양 끝 주황 반사판(デリネーター)
    for ep in (pts3[0], pts3[-1]):
        box("car_paint", (ep[0], ep[1] + 0.80, ep[2]), (0.09, 0.09, 0.09), None, (0.96, 0.56, 0.10))


def _emit_pipe_rail(pts3, col=(0.24, 0.34, 0.28)):
    """좁은 비탈 골목(等高線の路地 등) 낭떠러지용 일본식 2단 보행자 転落防止柵(높이 0.88m)."""
    for p in pts3:
        cyl("paint_metal", (p[0], p[1] - 0.20, p[2]), (0, 1, 0), 1.08, 0.028, n=6, col=col)
    for a, b in zip(pts3[:-1], pts3[1:]):
        va, vb = Vector(a), Vector(b); dv = vb - va; L = dv.length
        if L < 0.2: continue
        for hy in (0.46, 0.86):
            cyl("paint_metal", (va.x, va.y + hy, va.z), (dv.x / L, dv.y / L, dv.z / L), L, 0.022, n=6, col=col)
        mid = (va + vb) * 0.5
        Fm = mkface((mid.x, mid.z), (-dv.z / L, dv.x / L), 1.0)
        hcol(Fm, -L / 2.0, L / 2.0, -0.06, 0.06, min(a[1], b[1]) - 0.1, max(a[1], b[1]) + 0.90)


_ALLEY_SHORTCUT_GAPS = (
    (-105.1, 20.5, 3.2), (-99.4, 50.0, 2.6), (-116.5, -27.0, 3.2),   # 서쪽 절벽 막다른 길 42·44·46 지름길
    (-53.8, 54.4, 2.6), (-54.2, 29.0, 2.6), (-57.8, -15.4, 2.6), (-58.0, -33.8, 2.6),  # 서쪽 계곡 34·36·38·40 지름길
    (29.2, -9.8, 2.6), (26.5, -48.0, 2.6), (40.0, 87.7, 2.6), (-64.0, 110.2, 2.6),     # 동쪽 계곡 48·북쪽 오르막·히나단 156
    (48.0, -44.7, 2.8), (46.2, -35.5, 4.4), (46.0, 31.0, 4.4),                         # 동쪽 계곡 도보로A 木造小橋·親水デッキ·あじさい休憩所 개구부
)


def _near_other_road(x, z, roads, self_idx, pad=1.4):
    """(x, z)가 자기 도로(self_idx) 외의 다른 도로·계단(또는 hero_alleys 지름길 접속부)에 가까우면 True."""
    for gx, gz, gr in _ALLEY_SHORTCUT_GAPS:
        if (x - gx) ** 2 + (z - gz) ** 2 <= gr * gr:
            return True
    for idx, rd in enumerate(roads):
        if idx == self_idx: continue
        pts = rd.get("pts") or []
        if len(pts) < 2: continue
        rw = rd.get("w", 2.0) * 0.5 + pad
        rw2 = rw * rw
        for a, b in zip(pts[:-1], pts[1:]):
            ax, az = a[0], a[1]; dx, dz = b[0] - ax, b[1] - az
            l2 = dx * dx + dz * dz
            if l2 < 1e-6:
                d2 = (x - ax) ** 2 + (z - az) ** 2
            else:
                t = max(0.0, min(1.0, ((x - ax) * dx + (z - az) * dz) / l2))
                px, pz = ax + dx * t, az + dz * t
                d2 = (x - px) ** 2 + (z - pz) ** 2
            if d2 <= rw2:
                return True
    return False


def _road_retaining_curb(pts, half_w, min_drop=0.65, wall_mat="stone", fence="guardrail", roads=None, self_idx=-1):
    """비탈길 내리막 외측의 붕뜬 도로 리본 아래를 석축/콘크리트 옹벽+연석으로 마감하고 추락 방지 난간 설치."""
    P = np.array(pts, float)
    n_seg = 0
    for a, b in zip(P[:-1], P[1:]):
        d = b - a; L = float(np.linalg.norm(d))
        if L < 2.2: continue
        t = d / L; n = np.array([-t[1], t[0]])
        s0 = 1.4; s1 = L - 1.4
        if s1 - s0 < 1.6: continue
        steps = max(1, int((s1 - s0) / 1.8))
        for side in (1, -1):
            run_pts = []
            for i in range(steps + 1):
                s = s0 + (s1 - s0) * i / steps
                c = a + t * s
                edge = c + n * side * (half_w + 0.14)
                outer = c + n * side * (half_w + 2.8)
                ex, ez = float(edge[0]), float(edge[1])
                yc = hg(float(c[0]), float(c[1]))
                ye = hg(ex, ez)
                yo = hg(float(outer[0]), float(outer[1]))
                # 다른 도로·계단(제방 계단·男坂 등) 진입부를 절대 가로막지 않도록 회피
                other_hit = (roads is not None) and _near_other_road(ex, ez, roads, self_idx, pad=1.35)
                ok = (yc - yo >= min_drop) and (not in_bldg(ex, ez, 0.55)) and (not other_hit)
                if ok:
                    top_y = max(ye, yc) + 0.24
                    bot_y = min(ye, yo) - 0.65
                    run_pts.append((ex, top_y, ez, bot_y))
                else:
                    if len(run_pts) >= 2:
                        n_seg += _emit_curb_run(run_pts, wall_mat, fence)
                    run_pts = []
            if len(run_pts) >= 2:
                n_seg += _emit_curb_run(run_pts, wall_mat, fence)
    return n_seg


def _emit_curb_run(run_pts, wall_mat, fence):
    """연속된 (x, top_y, z, bot_y) 점을 따라 路肩擁壁 + 笠石 연석 + (선택) 가드레일/파이프 난간 생성."""
    for a, b in zip(run_pts[:-1], run_pts[1:]):
        dx, dz = b[0] - a[0], b[2] - a[2]; L = math.hypot(dx, dz)
        if L < 0.2: continue
        mx, mz = (a[0] + b[0]) * 0.5, (a[2] + b[2]) * 0.5
        y_top = (a[1] + b[1]) * 0.5
        y_bot = min(a[3], b[3])
        h_wall = max(0.60, y_top - y_bot)
        rr = rot(yaw_of(dx, dz), 0.0, math.atan2(b[1] - a[1], L))
        # 하부 옹벽(路肩擁壁)
        box(wall_mat, (mx, y_bot + h_wall * 0.5, mz), (L + 0.08, h_wall, 0.34), rr, tint(0.06))
        # 상부 연석(縁石)
        box("stone_cut" if wall_mat == "stone" else "concrete", (mx, y_top + 0.06, mz), (L + 0.06, 0.14, 0.24), rr, tint(0.04))
    pts3 = [(p[0], p[1] + 0.08, p[2]) for p in run_pts]
    if fence == "guardrail":
        _emit_guardrail(pts3)
    elif fence == "pipe":
        _emit_pipe_rail(pts3)
    return len(run_pts) - 1


def _stone_lantern_road(x, z):
    """사찰 돌계단(男坂) 입구·상단용 석등롱(常夜灯)."""
    if in_bldg(x, z, 0.35): return
    y = hg(x, z)
    box("stone_cut", (x, y + 0.12, z), (0.62, 0.30, 0.62), None, tint(0.05))
    cyl("stone_cut", (x, y + 0.26, z), (0, 1, 0), 0.92, 0.12, 0.10, n=8, col=tint(0.05))
    box("stone_cut", (x, y + 1.24, z), (0.44, 0.12, 0.44), None, tint(0.05))
    box("window_lit", (x, y + 1.44, z), (0.28, 0.28, 0.28), None, (1.0, 0.85, 0.55))
    for dx in (-0.14, 0.14):
        for dz in (-0.14, 0.14):
            box("stone_cut", (x + dx, y + 1.44, z + dz), (0.05, 0.28, 0.05), None, tint(0.04))
    box("stone_cut", (x, y + 1.66, z), (0.58, 0.16, 0.58), None, tint(0.06))
    box("stone_cut", (x, y + 1.80, z), (0.22, 0.14, 0.22), None, tint(0.06))
    F0 = mkface((x, z), (1.0, 0.0), 1.0)
    hcol(F0, -0.28, 0.28, -0.28, 0.28, y, y + 1.8)


def _levee_bollard(x, z):
    """제방 계단 상단 양옆 흰색+빨간 반사띠 차량진입방지 볼라드(車止め)."""
    if in_bldg(x, z, 0.25): return
    y = hg(x, z)
    cyl("car_paint", (x, y - 0.08, z), (0, 1, 0), 0.88, 0.055, n=8, col=(0.94, 0.94, 0.91))
    cyl("car_paint", (x, y + 0.62, z), (0, 1, 0), 0.10, 0.058, n=8, col=(0.86, 0.18, 0.14))


def _small_bridge_dress(pts, w):
    """동쪽 개울을 건너는 마을 소교(小橋 51·52·53·98) 4곳: 개울 수면 구간만 바닥 슬래브·양측 欄干·親柱 기둥(양쪽 교차 도로 진입부 1.5m 개방!)."""
    if len(pts) < 2: return
    a0, b0 = np.array(pts[0], float), np.array(pts[-1], float)
    d0 = b0 - a0; L0 = float(np.linalg.norm(d0))
    if L0 < 3.6: return
    t = d0 / L0; n = np.array([-t[1], t[0]])
    # 양쪽 교차 도로 통행을 막지 않도록 양 끝 1.45 m 안쪽(순수 수면 횡단 구간)에만 난간·친주 배치
    inset = min(1.45, L0 * 0.20)
    a = a0 + t * inset; b = b0 - t * inset
    L = L0 - 2.0 * inset
    mx, mz = float((a[0] + b[0]) * 0.5), float((a[1] + b[1]) * 0.5)
    ya, yb = hg(float(a0[0]), float(a0[1])), hg(float(b0[0]), float(b0[1]))
    ym = max(0.5 * (ya + yb), hg(mx, mz)) + 0.18
    rr = rot(yaw_of(t[0], t[1]))
    # 다리 콘크리트 바닥판(개울 위 붕뜸 보강)
    box("concrete", (mx, ym - 0.16, mz), (L + 0.4, 0.34, w + 0.16), rr, tint(0.05))
    Fm = mkface((mx, mz), (t[0], t[1]), w)
    hcol(Fm, -w * 0.5, w * 0.5, -L * 0.5, L * 0.5, ym - 0.30, ym + 0.02, "concrete")
    for side in (1, -1):
        p0 = a + n * side * (w * 0.5 + 0.06)
        p1 = b + n * side * (w * 0.5 + 0.06)
        # 양 끝 석재 親柱(오야바시라)
        for ep in (p0, p1):
            box("stone_cut", (float(ep[0]), ym + 0.48, float(ep[1])), (0.28, 1.06, 0.28), rr, tint(0.04))
            box("stone_cut", (float(ep[0]), ym + 1.04, float(ep[1])), (0.34, 0.08, 0.34), rr, tint(0.05))
        # 강철 2단 난간 + 수직 살대
        for hy in (0.45, 0.88):
            cyl("metal_dark", (float(p0[0]), ym + hy, float(p0[1])), (t[0], 0, t[1]), L, 0.026, n=6, col=(0.24, 0.27, 0.28))
        n_bal = max(4, int(L / 0.85))
        for k in range(1, n_bal):
            bp = p0 + t * (L * k / n_bal)
            cyl("metal_dark", (float(bp[0]), ym, float(bp[1])), (0, 1, 0), 0.88, 0.016, n=5, col=(0.24, 0.27, 0.28))
        # 난간 충돌
        pm = (p0 + p1) * 0.5
        Fs = mkface((float(pm[0]), float(pm[1])), (n[0] * side, n[1] * side), L)
        hcol(Fs, -L * 0.5, L * 0.5, -0.08, 0.08, ym, ym + 0.96)


def _road_mirror(x, z, face_dir):
    """일본 골목·커브용 주황 갓 도로 반사경(カーブミラー, 높이 2.9m)."""
    if in_bldg(x, z, 0.30): return
    y = hg(x, z)
    fx, fz = face_dir; fl = math.hypot(fx, fz); fx, fz = fx / fl, fz / fl
    F = mkface((x, z), (fx, fz), 1.0)
    cyl("car_paint", (x, y - 0.08, z), (0, 1, 0), 2.95, 0.036, n=8, col=(0.94, 0.66, 0.12))   # 노란/주황 기둥
    cyl("car_paint", (x, y + 1.20, z), (0, 1, 0), 0.14, 0.040, n=8, col=(0.14, 0.14, 0.14))   # 검은 안전띠
    # 둥근 반사경 + 주황색 갓
    mp = F.P(0, y + 2.75, 0.14)
    cyl("car_paint", F.P(0, y + 2.75, 0.06), (fx, 0, fz), 0.08, 0.34, n=12, col=(0.94, 0.42, 0.10))
    cyl("glass", mp, (fx, 0, fz), 0.025, 0.29, n=12, col=(0.82, 0.88, 0.92))
    hcol(F, -0.06, 0.06, -0.06, 0.06, y, y + 2.6)


def _hydrant_sign(x, z, face_dir):
    """일본 주택가 붉은 消火栓 표지주(높이 2.8m) + 노면 붉은 맨홀 뚜껑."""
    if in_bldg(x, z, 0.30): return
    y = hg(x, z)
    fx, fz = face_dir; fl = math.hypot(fx, fz); fx, fz = fx / fl, fz / fl
    F = mkface((x, z), (fx, fz), 1.0)
    cyl("car_paint", (x, y - 0.08, z), (0, 1, 0), 2.85, 0.028, n=8, col=(0.88, 0.20, 0.16))
    fb(F, "car_paint", 0, y + 2.55, 0.06, 0.56, 0.46, 0.03, (0.86, 0.16, 0.14))
    dsub(F.P(0, y + 2.55, 0.080), 0.46, 0.42, rot(F.yaw), 35, 2)                              # 消火栓 아틀라스 칸!
    fb(F, "car_paint", 0, y + 0.26, 0.38, 0.38, 0.03, 0.38, (0.88, 0.72, 0.14))               # 노란 테두리 지하 소화전 뚜껑
    hcol(F, -0.05, 0.05, -0.05, 0.05, y, y + 2.5)


def _street_lamp_pole(x, z, arm_dir):
    """일본 동네 골목·통학로 防犯灯(스완넥 LED 방범등, 높이 4.4m)."""
    if in_bldg(x, z, 0.30): return
    y = hg(x, z)
    ax, az = arm_dir; al = math.hypot(ax, az); ax, az = ax / al, az / al
    cyl("paint_metal", (x, y - 0.10, z), (0, 1, 0), 4.45, 0.048, 0.036, n=8, col=(0.74, 0.76, 0.76))
    cyl("paint_metal", (x, y + 4.30, z), (ax * 0.94, 0.34, az * 0.94), 0.85, 0.022, n=6, col=(0.76, 0.78, 0.78))
    lx, ly, lz = x + ax * 0.78, y + 4.56, z + az * 0.78
    box("car_paint", (lx, ly, lz), (0.36, 0.09, 0.16), rot(yaw_of(ax, az)), (0.90, 0.92, 0.92))
    box("lamp", (lx, ly - 0.05, lz), (0.28, 0.03, 0.12), rot(yaw_of(ax, az)), (0.98, 0.95, 0.84))
    # 동네 방범등 노란 스티커 띠
    cyl("car_paint", (x, y + 1.85, z), (0, 1, 0), 0.24, 0.050, n=8, col=(0.94, 0.78, 0.14))
    F0 = mkface((x, z), (1.0, 0.0), 1.0)
    hcol(F0, -0.07, 0.07, -0.07, 0.07, y, y + 2.6)


def _alley_planter_set(x, z, yawv):
    """골목 벽면·모퉁이용 플랜터 화분 + 우유/맥주 상자(생활감 소품)."""
    if in_bldg(x, z, 0.20): return
    y = hg(x, z)
    rr = rot(yawv)
    F = mkface((x, z), (math.sin(yawv), math.cos(yawv)), 1.0)
    fb(F, "terracotta", -0.25, y + 0.16, 0, 0.62, 0.24, 0.26, (0.68, 0.36, 0.24))
    blob("leaf", F.P(-0.25, y + 0.36, 0), (0.30, 0.18, 0.15), sub=1, col=(0.30, 0.56, 0.26))
    fb(F, "plastic", 0.32, y + 0.17, 0, 0.38, 0.30, 0.32, (0.20, 0.42, 0.72))                 # 파란 플라스틱 음료 상자


def roads_build(roads):
    HERO_SIGNALS.clear()
    # ---- 1. 朝霧駅東口 교차로 (駅前東通り × 旧街道, 중심 118.0, 18.0) ----
    # 북쪽 횡단보도(駅前東通り 가로지름), 서쪽·동쪽 횡단보도(旧街道 가로지름)
    _zebra(118.4, 13.6, 0.994, 0.110, length=3.0, width=5.0, stop_dirs=(-1,))   # 북쪽 정지선만
    _zebra(112.8, 18.1, -0.073, 0.997, length=3.0, width=4.6, stop_dirs=(-1,))  # 서쪽 정지선만
    _zebra(123.6, 18.9, -0.073, 0.997, length=3.0, width=4.6, stop_dirs=(1,))   # 동쪽 정지선만
    # NE 신호주: 駅前東通り 북쪽 차량(남향) 대상 + 서쪽 보행자 신호 + 朝霧駅東口 지명판
    _signal_pole(122.0, 14.3, arm_dir=(-0.99, -0.11), veh_face_dir=(0.11, -0.99),
                 ped_face_dir=(-0.99, -0.11), phase=0, plate_cell=41, arm_len=2.8)
    # SE 신호주: 旧街道 서→동 차량 대상 + 북쪽 보행자 신호
    _signal_pole(122.4, 22.1, arm_dir=(-0.07, -0.997), veh_face_dir=(-0.997, -0.073),
                 ped_face_dir=(-0.07, -0.997), phase=1, arm_len=2.6)
    # NW 보조 신호주: 旧街道 동→서 차량 대상 + 남쪽 보행자 신호
    _signal_pole(114.2, 14.6, arm_dir=(0.07, 0.997), veh_face_dir=(0.997, 0.073),
                 ped_face_dir=(0.07, 0.997), phase=1, arm_len=2.4)

    # ---- 2. 아케이드 끝 × 宿場(旧街道) 押しボタン式 횡단보도 (중심 10.5, 0.0) ----
    _zebra(10.5, 0.0, 0.0, 1.0, length=3.2, width=5.4, stop_dirs=(1, -1))
    # NW 신호주(아케이드 출구 옆): 동→서 차량 신호 + 남쪽 보행자 신호 + 노란 누름버튼
    _signal_pole(8.0, -3.2, arm_dir=(0.0, 1.0), veh_face_dir=(1.0, 0.0),
                 ped_face_dir=(0.0, 1.0), phase=0, pushbutton=True, arm_len=2.2)
    # SE 신호주(버스정류장 동쪽 빈 보도): 서→동 차량 신호 + 북쪽 보행자 신호 + 노란 누름버튼
    _signal_pole(14.2, 2.9, arm_dir=(0.0, -1.0), veh_face_dir=(-1.0, 0.0),
                 ped_face_dir=(0.0, -1.0), phase=0, pushbutton=True, arm_len=2.2)

    # ---- 3. 학교 정문 앞 スクールゾーン 횡단보도 + グリーンベルト + 横断旗 (91.0, 123.0) ----
    _zebra(91.0, 123.0, 0.0, 1.0, length=3.4, width=4.2, stop_dirs=(1, -1))
    # 남쪽 보도 가장자리 녹색 보행 안전대(グリーンベルト)
    G_COL = (0.22, 0.54, 0.34)
    _road_strip((72.0, 124.75), (88.4, 124.75), 0.78, G_COL, dy=0.274, step=2.0)
    _road_strip((93.6, 124.75), (114.0, 124.75), 0.78, G_COL, dy=0.274, step=2.0)
    _flag_box(88.2, 124.3, (0.0, -1.0))
    _flag_box(93.8, 120.5, (0.0, 1.0))

    # ---- 4. 주요 골목 합류부 止まれ 일시정지 표지 + 정지선 ----
    _stop_sign(115.6, -6.9, (-1.0, 0.0), stop_line_pos=(114.2, -9.0), line_dir=(0.0, 1.0), line_w=3.4)     # 東の道 서→東通り
    _stop_sign(122.4, -13.1, (1.0, 0.0), stop_line_pos=(123.6, -10.8), line_dir=(0.0, 1.0), line_w=3.4)    # 東の道 동→東通り
    _stop_sign(1.4, 4.2, (0.0, 1.0), stop_line_pos=(-1.0, 3.8), line_dir=(1.0, 0.0), line_w=3.4)           # 尾根道(南)→宿場
    _stop_sign(66.5, 118.2, (0.0, -1.0), stop_line_pos=(64.4, 118.6), line_dir=(1.0, 0.0), line_w=3.4)     # 川沿い通学路→学校前
    _stop_sign(106.5, -104.2, (0.0, 1.0), stop_line_pos=(104.2, -104.6), line_dir=(1.0, 0.0), line_w=4.2)  # 北口通り→北口広場

    # ---- 5. 절벽·축대 외측 흰색 강철 ガードレール + 路肩擁壁·転落防止柵(붕뜬 길 마감) ----
    ng = 0; nc = 0
    for ridx, rd in enumerate(roads):
        nm = rd.get("name", "")
        if "学校坂" in nm:
            ng += _cliff_guardrail_run(rd["pts"], rd["w"] / 2.0, min_drop=0.65)
        elif "旧街道(東の谷の築堤)" in nm and len(rd["pts"]) >= 3:
            ng += _cliff_guardrail_run(rd["pts"][:3], rd["w"] / 2.0, min_drop=0.90)
        elif "女坂" in nm:
            nc += _road_retaining_curb(rd["pts"], rd["w"] / 2.0, min_drop=0.70, wall_mat="stone", fence="guardrail", roads=roads, self_idx=ridx)
        elif "谷の縁(西谷" in nm:
            nc += _road_retaining_curb(rd["pts"], rd["w"] / 2.0, min_drop=0.80, wall_mat="stone", fence="guardrail", roads=roads, self_idx=ridx)
        elif "等高線の路地" in nm:
            nc += _road_retaining_curb(rd["pts"], rd["w"] / 2.0, min_drop=0.85, wall_mat="stone", fence="pipe", roads=roads, self_idx=ridx)
        elif "堤防道路" in nm:
            nc += _road_retaining_curb(rd["pts"], rd["w"] / 2.0, min_drop=1.05, wall_mat="concrete", fence="guardrail", roads=roads, self_idx=ridx)
        elif "川沿いの道(東の谷)" in nm:
            nc += _road_retaining_curb(rd["pts"], rd["w"] / 2.0, min_drop=0.95, wall_mat="stone", fence=None, roads=roads, self_idx=ridx)
        elif "川沿いの道" in nm:
            nc += _road_retaining_curb(rd["pts"], rd["w"] / 2.0, min_drop=0.95, wall_mat="stone", fence="pipe", roads=roads, self_idx=ridx)
        elif "谷の縁(東谷" in nm or "上段の道" in nm or "学校前の道" in nm:
            nc += _road_retaining_curb(rd["pts"], rd["w"] / 2.0, min_drop=0.90, wall_mat="stone", fence="guardrail", roads=roads, self_idx=ridx)
        elif "谷の道(西)" in nm:
            nc += _road_retaining_curb(rd["pts"], rd["w"] / 2.0, min_drop=0.95, wall_mat="stone", fence="pipe", roads=roads, self_idx=ridx)
        elif "線路際の道" in nm:
            nc += _road_retaining_curb(rd["pts"], rd["w"] / 2.0, min_drop=1.05, wall_mat="concrete", fence="pipe", roads=roads, self_idx=ridx)
        elif nm == "小橋":
            _small_bridge_dress(rd["pts"], rd["w"])
        elif "堤防の階段" in nm and len(rd["pts"]) >= 2:
            # 제방 상단 진입부 좌·우 車止め 볼라드
            p0, p1 = np.array(rd["pts"][0], float), np.array(rd["pts"][-1], float)
            top_p = p0 if hg(float(p0[0]), float(p0[1])) >= hg(float(p1[0]), float(p1[1])) else p1
            dv = p1 - p0; L = float(np.linalg.norm(dv))
            if L > 0.5:
                t = dv / L; nn = np.array([-t[1], t[0]])
                for side in (1, -1):
                    bp = top_p + nn * side * (rd["w"] * 0.5 + 0.22)
                    _levee_bollard(float(bp[0]), float(bp[1]))
    # 男坂(寺の石段) 상단·하단 석등롱(常夜灯)
    for lx, lz in ((-31.6, -58.2), (-28.4, -58.2), (-32.6, -74.2), (-29.4, -74.2)):
        _stone_lantern_road(lx, lz)
    # ---- 6. 마을 곳곳 일본식 도로 생활 소품(カーブミラー · 消火栓 · 防犯灯 · 플랜터) ----
    mirrors = [
        (57.6, 38.2, (-1, 0.3)), (48.0, 22.0, (0, 1)), (49.5, -26.5, (0, 1)), (62.5, 98.0, (-1, 0)),
        (-53.5, 22.0, (1, 0)), (-55.5, -28.0, (1, 0)), (-42.5, -66.0, (1, 0.3)),
        (144.0, 96.0, (-1, -0.3)), (134.0, 113.0, (-1, 0.2)),
        (114.5, -97.0, (0, -1)), (64.0, -98.5, (1, 0)), (24.0, -45.0, (1, 0)),
    ]
    for mx, mz, md in mirrors: _road_mirror(mx, mz, md)
    hydrants = [
        (54.2, 62.0, (-1, 0)), (51.0, 4.0, (1, 0)), (108.0, -14.0, (0, 1)),
        (-48.0, 6.0, (0, 1)), (-84.0, -18.0, (1, 0)), (76.0, 121.0, (0, 1)),
        (108.0, -104.0, (0, 1)), (16.0, 26.0, (0, -1)), (-16.0, 72.5, (0, 1)), (32.0, -24.0, (-1, 0)),
    ]
    for hx, hz, hd in hydrants: _hydrant_sign(hx, hz, hd)
    lamps = [
        (51.5, -42.0, (-1, 0)), (50.8, -14.0, (-1, 0)), (47.5, 16.0, (1, 0)), (53.0, 46.0, (-1, 0)),
        (56.0, 74.0, (-1, 0)), (61.5, 102.0, (-1, 0)), (74.0, 120.8, (0, 1)), (108.0, 120.8, (0, 1)),
        (-33.0, -64.0, (1, 0)), (-54.0, -12.0, (-1, 0)), (-53.5, 30.0, (-1, 0)), (-86.0, 10.0, (1, 0)),
        (-89.0, -34.0, (1, 0)), (118.0, -30.0, (-1, 0)), (119.0, -68.0, (-1, 0)),
        (86.0, -101.2, (0, 1)), (122.0, -101.2, (0, 1)), (-10.0, -138.0, (0, -1)),
    ]
    for lx, lz, ld in lamps: _street_lamp_pole(lx, lz, ld)
    planters = [
        (52.8, 28.0, 1.57), (53.5, 58.0, 1.57), (-52.2, 12.0, -1.57),
        (-86.0, -2.0, 1.57), (28.0, -12.0, 0.0), (115.0, -20.0, 1.57),
        (92.0, -100.8, 0.0), (14.0, 22.0, 0.0),
    ]
    for px, pz, pyaw in planters: _alley_planter_set(px, pz, pyaw)
    _east_valley_promenade_a(roads)
    print(f"[roads] signals={len(HERO_SIGNALS)} guardrails={ng} retaining_curbs={nc} mirrors={len(mirrors)} lamps={len(lamps)}")


def _east_valley_promenade_a(roads):
    """[25] 川沿いの道(東の谷)・通学路 (L=183.5m) + [27] 谷頭の石段(通学路) A급 도보로(朝霧せせらぎ遊歩道) 전면 고도화.
    중앙 3.4m 보행 통로 100% 개방(골짜기 길 71 웨이포인트 무간섭), 개울 쪽(-n) 친수 공간·목재/브론즈 난간·
    그린벨트·화강석 연석·레트로 보행등·수국/벚나무/수양버들·3개 포켓 광장(親水デッキ·明治石橋 유래동판·あじさい休憩所) 배치."""
    HERO_PROMENADE_A.clear()
    HERO_PROMENADE_A["petals_centers"] = []
    ridx = next((i for i, r in enumerate(roads) if "川沿いの道(東の谷)" in r.get("name", "")), None)
    if ridx is None:
        return
    rd = roads[ridx]
    P = np.array(rd["pts"], float)
    hw = rd["w"] * 0.5                                               # 2.0m
    # 누적 거리 테이블
    lens = [float(np.linalg.norm(P[i + 1] - P[i])) for i in range(len(P) - 1)]
    cs = [0.0]
    for ln in lens: cs.append(cs[-1] + ln)
    L_tot = cs[-1]

    def sample(s):
        s = float(np.clip(s, 0.0, L_tot))
        k = min(max(int(np.searchsorted(cs, s)) - 1, 0), len(P) - 2)
        t_ = (s - cs[k]) / max(lens[k], 1e-6)
        c = P[k] + (P[k + 1] - P[k]) * t_
        dv = P[k + 1] - P[k]; t = dv / max(float(np.linalg.norm(dv)), 1e-6)
        n = np.array([-t[1], t[0]])                                  # +n: 서쪽(주택), -n: 동쪽(개울)
        return c, t, n, hg(float(c[0]), float(c[1]))

    def _cedar_rail_run(rpts):
        """일본 시가지 개울 산책로 목재·다크브론즈 난간(擬木・木目調転落防止柵)."""
        BRZ = (0.20, 0.19, 0.18)
        CDR = (0.56, 0.40, 0.24)
        for idx_p, (px, py, pz) in enumerate(rpts):
            # 2.4m 마다 브론즈 지주 + 받침 플랜지
            cyl("metal_dark", (px, py - 0.10, pz), (0, 1, 0), 1.06, 0.036, n=7, col=BRZ)
            box("stone_cut", (px, py + 0.03, pz), (0.16, 0.12, 0.16), None, (0.72, 0.71, 0.67))
            if idx_p + 1 < len(rpts):
                qx, qy, qz = rpts[idx_p + 1]
                dx, dy, dz = qx - px, qy - py, qz - pz
                Ln = math.hypot(dx, dz)
                if Ln < 0.25: continue
                mx, my, mz = (px + qx) * 0.5, (py + qy) * 0.5, (pz + qz) * 0.5
                rr = rot(yaw_of(dx, dz), 0.0, math.atan2(dy, Ln))
                # 삼나무 상단 핸드레일 + 브론즈 중간 가로바 + 하부 화강석 턱
                box("wood", (mx, my + 0.96, mz), (Ln + 0.05, 0.068, 0.088), rr, CDR)
                box("metal_dark", (mx, my + 0.52, mz), (Ln + 0.04, 0.036, 0.042), rr, BRZ)
                box("metal_dark", (mx, my + 0.22, mz), (Ln + 0.04, 0.026, 0.032), rr, BRZ)
                box("stone_cut", (mx, my + 0.04, mz), (Ln + 0.05, 0.10, 0.18), rr, (0.76, 0.75, 0.71))

    def _retro_lamp(px, py, pz, yaw_in, add_light=False):
        """산책로 전용 레트로 브론즈 유리구 보행등(높이 3.15m)."""
        BRZ = (0.18, 0.19, 0.18)
        box("stone_cut", (px, py + 0.12, pz), (0.28, 0.30, 0.28), None, (0.68, 0.67, 0.63))
        cyl("metal_dark", (px, py + 0.24, pz), (0, 1, 0), 2.72, 0.046, 0.032, n=8, col=BRZ)
        cyl("metal_dark", (px, py + 1.15, pz), (0, 1, 0), 0.10, 0.058, 0.048, n=8, col=BRZ)
        cyl("metal_dark", (px, py + 2.94, pz), (0, 1, 0), 0.06, 0.09, 0.04, n=8, col=BRZ)
        blob("lantern_gold", (px, py + 3.12, pz), (0.145, 0.165, 0.145), sub=1, rough=0.04, col=(1.0, 0.94, 0.78))
        cyl("metal_dark", (px, py + 3.27, pz), (0, 1, 0), 0.09, 0.18, 0.03, n=10, col=BRZ)  # 작은 갓
        if add_light:
            HERO_LIGHTS.append(dict(pos=[round(px, 2), round(py + 3.05, 2), round(pz, 2)],
                                    color="#ffd894", range=11.0, energy=0.72, shadow=False))

    def _hydrangea(hx, hz, seed_i, scale=1.0):
        """개울가 수국(あじさい) 덤불: 짙은 녹색 잎 + 연보라/하늘/연분홍 꽃송이."""
        if in_bldg(hx, hz, 0.45): return
        hy = hg(hx, hz)
        rr_h = random.Random(7100 + seed_i)
        fc_pal = ((0.46, 0.62, 0.94), (0.66, 0.56, 0.92), (0.86, 0.60, 0.78), (0.78, 0.88, 0.96), (0.52, 0.72, 0.90))
        fc = fc_pal[seed_i % len(fc_pal)]
        blob("leaf", (hx, hy + 0.34 * scale, hz), (0.58 * scale, 0.38 * scale, 0.54 * scale), sub=1, rough=0.18, col=(0.22, 0.44, 0.24))
        for _ in range(5):
            ang = rr_h.uniform(0, 6.28); rad = rr_h.uniform(0.14, 0.42) * scale
            blob("cloth", (hx + math.cos(ang) * rad, hy + rr_h.uniform(0.46, 0.68) * scale, hz + math.sin(ang) * rad),
                 (0.14 * scale, 0.12 * scale, 0.14 * scale), sub=1, rough=0.12, col=fc)

    def _promenade_tree(tx, tz, kind, seed_i):
        """개울가 수양버들(しだれ柳) / 벚나무(桜) — 보행로 밖 개울 비탈 전용(가늘고 우아한 실루엣)."""
        if in_bldg(tx, tz, 1.2): return
        ty = hg(tx, tz)
        rr_t = random.Random(8200 + seed_i)
        if kind == "willow":
            cyl("bark_pine", (tx, ty - 0.15, tz), (rr_t.uniform(-0.10, 0.10), 1.0, rr_t.uniform(-0.10, 0.10)), 3.0, 0.17, 0.10, n=7, col=(0.40, 0.34, 0.26))
            top = (tx, ty + 2.9, tz)
            for kb_w in range(4):
                aw = kb_w * 1.57 + rr_t.uniform(-0.3, 0.3)
                blob("leaf_willow", (top[0] + math.cos(aw) * 0.95, top[1] + 0.55 + rr_t.uniform(-0.15, 0.25), top[2] + math.sin(aw) * 0.95),
                     (1.15, 0.65, 1.15), sub=1, rough=0.28, col=(0.56, 0.78, 0.42))
            for k_w in range(16):
                a_w = k_w * 6.283 / 16 + rr_t.uniform(-0.15, 0.15)
                rx_w = math.cos(a_w) * rr_t.uniform(0.75, 1.55); rz_w = math.sin(a_w) * rr_t.uniform(0.75, 1.55)
                cyl("grass_blade", (top[0] + rx_w, top[1] + 0.15, top[2] + rz_w), (rr_t.uniform(-0.06, 0.06), -1, rr_t.uniform(-0.06, 0.06)),
                    rr_t.uniform(1.5, 2.3), 0.022, 0.008, n=4, col=(0.56, 0.78, 0.42))
        else:
            cyl("bark_cherry", (tx, ty - 0.15, tz), (rr_t.uniform(-0.08, 0.08), 1.0, rr_t.uniform(-0.08, 0.08)), 2.7, 0.18, 0.11, n=7, col=(0.36, 0.26, 0.24))
            for k_b in range(6):
                a_b = k_b * 1.047 + rr_t.uniform(-0.25, 0.25)
                rad_b = rr_t.uniform(0.95, 1.45)
                bx = tx + math.cos(a_b) * rad_b; bz = tz + math.sin(a_b) * rad_b; by = ty + 3.45 + rr_t.uniform(-0.3, 0.45)
                cyl("bark_cherry", (tx, ty + 2.35, tz), (math.cos(a_b) * 0.85, 0.72, math.sin(a_b) * 0.85), 1.45, 0.085, 0.035, n=5, col=(0.36, 0.26, 0.24))
                blob("leaf_sakura", (bx, by, bz), (1.15, 0.68, 1.15), sub=1, rough=0.30, col=(1.0, 0.86, 0.91))
            blob("leaf_sakura", (tx, ty + 4.05, tz), (1.25, 0.72, 1.25), sub=1, rough=0.28, col=(1.0, 0.88, 0.92))

    # 1) 서쪽(주택가 쪽, +n) 통학로 그린벨트(グリーンベルト, 폭 0.82m) + 백선 + 동쪽(개울 쪽, -n) 화강석 연석 + 배수구
    G_BELT = (0.20, 0.50, 0.34)
    W_LINE = (0.94, 0.94, 0.90)
    # 포켓 데크/알코브/木造小橋 개구부(s 구간): 木造小橋(s=11.0..15.5), 親水デッキ(s=19.2..26.8), 쉼터(s=89.2..96.8)
    deck_open = ((11.0, 15.5), (19.2, 26.8), (89.2, 96.8))
    in_open = lambda s_: any(a <= s_ <= b for a, b in deck_open)

    for seg_i in range(len(P) - 1):
        a, b = P[seg_i], P[seg_i + 1]
        dv = b - a; Ln = float(np.linalg.norm(dv))
        if Ln < 1.0: continue
        t = dv / Ln; n = np.array([-t[1], t[0]])
        # 서쪽 그린벨트(도로 중심에서 +1.36m, 폭 0.80m) + 안쪽 흰 테두리 선(+0.92m)
        _road_strip(a + n * 1.36, b + n * 1.36, 0.80, G_BELT, dy=0.274, step=2.0)
        _road_strip(a + n * 0.93, b + n * 0.93, 0.10, W_LINE, dy=0.277, step=2.0)
        # 동쪽 개울가 화강석 테두리 연석(-1.82m, 폭 0.26m) + 간간이 스테인리스 우수받이 그레이팅
        _road_strip(a - n * 1.82, b - n * 1.82, 0.26, (0.76, 0.75, 0.71), mat="stone_cut", dy=0.276, step=2.0)

    # 2) 개울 쪽(-n, lat = -2.02m) 연속 목재·다크브론즈 산책로 난간 + 14m 간격 우수받이 그레이팅 + 15m 간격 레트로 보행등
    rail_run = []
    n_lamps = 0
    s = 2.0
    while s <= L_tot - 2.0:
        c, t, n, yc = sample(s)
        ep = c - n * 2.02
        ex, ez = float(ep[0]), float(ep[1])
        ye = hg(ex, ez)
        blocked = in_open(s) or in_bldg(ex, ez, 0.45) or _near_other_road(ex, ez, roads, ridx, pad=1.65)
        if not blocked:
            rail_run.append((ex, max(yc, ye) + 0.24, ez))
        else:
            if len(rail_run) >= 2:
                _cedar_rail_run(rail_run)
            rail_run = []
        # 14m 마다 개울가 도로 가장자리 빗물받이 그레이팅(雨水桝)
        if int(s) % 14 == 0:
            gp = c - n * 1.56
            box("metal_dark", (float(gp[0]), hg(float(gp[0]), float(gp[1])) + 0.262, float(gp[1])),
                (0.54, 0.025, 0.32), rot(yaw_of(t[0], t[1])), (0.32, 0.34, 0.36))
        # 16m 마다 개울가 레트로 보행등(2기마다 1기만 경량 포인트 라이트 → 총 5~6광원으로 프레임 쾌적!)
        if s >= 6.0 and int((s - 6.0) / 16.0) > n_lamps - 1 and not blocked:
            lp = c - n * 2.18
            if not in_bldg(float(lp[0]), float(lp[1]), 0.35):
                _retro_lamp(float(lp[0]), max(yc, hg(float(lp[0]), float(lp[1]))) + 0.20, float(lp[1]),
                            yaw_of(n[0], n[1]), add_light=(n_lamps % 2 == 0))
                n_lamps += 1
        s += 2.4
    if len(rail_run) >= 2:
        _cedar_rail_run(rail_run)

    # 3) 북쪽 입구(s=3.5, z≈-54.5) & 남쪽 학교 돌계단 입구(s=L_tot-3.5): 보행자 볼라드(車止め) + 대형 안내도(70) + 통학로 표지(71[0])!
    for end_i, s_end in enumerate((3.5, L_tot - 3.5)):
        ce, te, ne, ye = sample(s_end)
        # 양측 브론즈·반사띠 보행자 볼라드(중앙 3.5m 완전 개방!)
        for sd_b in (-1, 1):
            bp = ce + ne * sd_b * 1.88
            bx, bz = float(bp[0]), float(bp[1])
            if not in_bldg(bx, bz, 0.25):
                by = max(ye, hg(bx, bz)) + 0.22
                cyl("metal_dark", (bx, by - 0.08, bz), (0, 1, 0), 0.86, 0.062, n=10, col=(0.22, 0.21, 0.20))
                cyl("car_paint", (bx, by + 0.60, bz), (0, 1, 0), 0.11, 0.066, n=10, col=(0.94, 0.80, 0.18))
        # 개울 쪽 대형 지붕형 나무 안내판(朝霧せせらぎ遊歩道 · 通学路, cell 70!)
        sp_g = ce - ne * 2.42
        gx, gz = float(sp_g[0]), float(sp_g[1])
        if not in_bldg(gx, gz, 0.45):
            gy = max(ye, hg(gx, gz)) + 0.22
            face_d = tuple(ne)                                       # 보행로 중앙(+n) 쪽을 향함!
            Fg = mkface((gx, gz), face_d, 1.8)
            for ug in (-0.78, 0.78):
                fb(Fg, "wood_dark", ug, gy + 1.08, 0, 0.11, 2.24, 0.11, (0.34, 0.24, 0.16))
            fb(Fg, "wood", 0, gy + 1.48, 0, 1.66, 0.66, 0.07, (0.56, 0.42, 0.26))
            fb(Fg, "roof_tile", 0, gy + 2.24, 0, 1.98, 0.10, 0.56, (0.24, 0.34, 0.28))  # 짙은 녹색 작은 지붕
            decal("hero", Fg.P(0, gy + 1.48, 0.042), 1.56, 0.48, rot(Fg.yaw), 70)
            decal("hero", Fg.P(0, gy + 1.48, -0.042), 1.56, 0.48, rot(Fg.yaw + math.pi), 70)
            hcol(Fg, -0.85, 0.85, -0.14, 0.14, gy, gy + 2.2)
        # 스쿨존 통학로 표지주(71[0], 북쪽 입구 전봇대 회피를 위해 s_end + 1.8m)
        ce_s, te_s, ne_s, ye_s = sample(s_end + (1.8 if end_i == 0 else -1.5))
        sp_s = ce_s + ne_s * 2.10 if end_i == 0 else ce_s - ne_s * 2.15
        sx, sz = float(sp_s[0]), float(sp_s[1])
        if not in_bldg(sx, sz, 0.30) and not _near_other_road(sx, sz, roads, ridx, pad=1.2):
            sy = max(ye_s, hg(sx, sz)) + 0.22
            fdir = (-te_s[0], -te_s[1]) if end_i == 0 else (te_s[0], te_s[1])
            Fs = mkface((sx, sz), fdir, 0.6)
            cyl("metal_light", (sx, sy - 0.10, sz), (0, 1, 0), 2.55, 0.032, n=8, col=(0.82, 0.84, 0.82))
            fb(Fs, "car_paint", 0, sy + 2.22, 0, 0.56, 0.56, 0.03, (0.18, 0.54, 0.34))
            dsub(Fs.P(0, sy + 2.22, 0.020), 0.52, 0.52, rot(Fs.yaw), 71, 0)
            dsub(Fs.P(0, sy + 2.22, -0.020), 0.52, 0.52, rot(Fs.yaw + math.pi), 71, 0)

    # 4) 포켓 랜드마크 A: せせらぎ親水デッキ(삼나무 개울 조망 데크, s=23.0, z≈-35.5, 木造小橋·小橋 간섭 0!)
    cd, td, nd, yd0 = sample(23.0)
    yd = yd0 + 0.26                                                  # 노면과 같은 높이로 자연스럽게 밟고 진입!
    Fd = mkface(tuple(cd - nd * 2.02), tuple(-nd), 6.4)              # o=0: 도로 끝, o=+2.4: 개울 쪽 발코니 끝!
    # 삼나무 데크 바닥판(폭 6.2m × 깊이 2.35m) + 목재 하부 교각 + 보행 충돌
    fb(Fd, "wood", 0, yd - 0.06, 1.18, 6.20, 0.12, 2.38, (0.58, 0.42, 0.26))
    fb(Fd, "wood_dark", 0, yd - 0.18, 1.18, 6.00, 0.14, 2.20, (0.36, 0.25, 0.16))
    hcol(Fd, -3.10, 3.10, -0.05, 2.36, yd - 0.24, yd, "wood")
    for up_ in (-2.75, 0.0, 2.75):
        for op_ in (0.35, 2.15):
            pp_ = Fd.P(up_, yd, op_)
            yg_p = hg(pp_[0], pp_[2]) - 0.65
            h_p = max(0.8, yd - 0.18 - yg_p)
            fb(Fd, "wood_dark", up_, yg_p + h_p * 0.5, op_, 0.18, h_p, 0.18, (0.30, 0.22, 0.15))
    # 데크 외곽 3면 삼나무·브론즈 난간(도로 쪽 o=0은 100% 개방!)
    for u_r in (-3.02, -1.5, 0.0, 1.5, 3.02):
        fb(Fd, "metal_dark", u_r, yd + 0.48, 2.32, 0.06, 0.96, 0.06, (0.20, 0.19, 0.18))
    fb(Fd, "wood", 0, yd + 0.96, 2.32, 6.18, 0.07, 0.09, (0.58, 0.42, 0.26))
    fb(Fd, "metal_dark", 0, yd + 0.50, 2.32, 6.12, 0.036, 0.04, (0.20, 0.19, 0.18))
    hcol(Fd, -3.10, 3.10, 2.26, 2.40, yd, yd + 1.02)
    for sd_d in (-1, 1):
        fb(Fd, "metal_dark", sd_d * 3.02, yd + 0.48, 1.16, 0.06, 0.96, 0.06, (0.20, 0.19, 0.18))
        fb(Fd, "wood", sd_d * 3.02, yd + 0.96, 1.18, 0.09, 0.07, 2.38, (0.58, 0.42, 0.26))
        fb(Fd, "metal_dark", sd_d * 3.02, yd + 0.50, 1.18, 0.04, 0.036, 2.34, (0.20, 0.19, 0.18))
        hcol(Fd, sd_d * 3.02 - 0.06, sd_d * 3.02 + 0.06, 0.0, 2.38, yd, yd + 1.02)
    # 데크 위 개울 조망 삼나무 벤치 2조 + 녹색 타일 식수대(水飲み場) + 하천 주의 표지(71[2]) + 데크 조명!
    for ub_d in (-1.35, 1.35):
        fb(Fd, "wood", ub_d, yd + 0.44, 1.55, 1.65, 0.06, 0.46, (0.64, 0.48, 0.28))
        fb(Fd, "wood", ub_d, yd + 0.78, 1.34, 1.65, 0.30, 0.05, (0.64, 0.48, 0.28))
        for du_l in (-0.68, 0.68):
            fb(Fd, "metal_dark", ub_d + du_l, yd + 0.22, 1.55, 0.06, 0.44, 0.44, (0.20, 0.20, 0.22))
        hcol(Fd, ub_d - 0.84, ub_d + 0.84, 1.30, 1.80, yd, yd + 0.85)
    # 녹색 타일 식수대(데크 남쪽 구석)
    fb(Fd, "shop_tile2", -2.55, yd + 0.42, 0.72, 0.56, 0.84, 0.56, (0.34, 0.62, 0.52))
    fb(Fd, "metal_light", -2.55, yd + 0.86, 0.72, 0.44, 0.06, 0.44, (0.86, 0.88, 0.88))
    cyl("metal_light", Fd.P(-2.55, yd + 0.88, 0.72), (0, 1, 0), 0.14, 0.018, n=6, col=(0.88, 0.90, 0.90))
    # 増水注意 하천 안전 표지(71[2])
    fb(Fd, "car_paint", 2.45, yd + 0.68, 2.26, 0.46, 0.46, 0.03, (0.96, 0.84, 0.18))
    dsub(Fd.P(2.45, yd + 0.68, 2.24), 0.42, 0.42, rot(Fd.yaw + math.pi), 71, 2)
    lp_d = Fd.P(2.75, yd, 2.08)
    _retro_lamp(lp_d[0], yd, lp_d[2], Fd.yaw, add_light=True)

    # 5) 포켓 랜드마크 B: 明治石橋のたもと広場(v8_강가길_돌다리 정면: 메이지 석교 유래 동판 71[1] + 레트로 가스등 2기 + 수양버들!)
    cb, tb, nb, yb0 = sample(68.5)                                   # z ≈ 8.0, 明治石橋(z=13.3) 바로 북쪽!
    sp_plq = cb - nb * 2.28
    px_q, pz_q = float(sp_plq[0]), float(sp_plq[1])
    if not in_bldg(px_q, pz_q, 0.35):
        yq = max(yb0, hg(px_q, pz_q)) + 0.22
        Fq = mkface((px_q, pz_q), tuple(nb), 1.0)
        fb(Fq, "stone_cut", 0, yq + 0.46, 0, 0.64, 0.96, 0.42, (0.64, 0.62, 0.58))
        fb(Fq, "metal_dark", 0, yq + 1.06, 0.08, 0.58, 0.54, 0.06, (0.32, 0.24, 0.16), rx=-0.38)
        dsub(Fq.P(0, yq + 1.09, 0.118), 0.50, 0.48, rot(Fq.yaw) @ Matrix.Rotation(-0.38, 3, 'X'), 71, 1)  # 明治三十二年 朝霧石橋!
        hcol(Fq, -0.34, 0.34, -0.24, 0.24, yq, yq + 1.25)
    # 明治石橋 양쪽(남/북) 레트로 가스등 2기
    for s_gl in (66.5, 79.0):
        cg, tg, ng, yg_ = sample(s_gl)
        gp_l = cg - ng * 2.22
        if not in_bldg(float(gp_l[0]), float(gp_l[1]), 0.35):
            _retro_lamp(float(gp_l[0]), max(yg_, hg(float(gp_l[0]), float(gp_l[1]))) + 0.20, float(gp_l[1]), yaw_of(ng[0], ng[1]), add_light=True)

    # 6) 포켓 랜드마크 C: あじさい休憩所＆道標コーナー(s=93.0, z≈31.0, 완전 개방 개울가 벤치 + 나무 이정표 71[3] + 음료 자판기!)
    cr, tr, nr, yr0 = sample(93.0)
    yr = yr0 + 0.25
    Fr = mkface(tuple(cr - nr * 2.02), tuple(-nr), 5.6)
    fb(Fr, "stone_cut", 0, yr - 0.08, 0.95, 5.40, 0.20, 1.95, (0.76, 0.74, 0.70))
    fb(Fr, "stone", 0, yr - 0.85, 0.95, 5.30, 1.40, 1.85, (0.64, 0.62, 0.58))
    hcol(Fr, -2.70, 2.70, -0.05, 1.92, yr - 0.24, yr, "stone")
    # 뒤쪽 난간 + 삼나무 벤치 + 나무 이정표(71[3]) + 파란/흰 동네 자판기
    fb(Fr, "wood", 0, yr + 0.96, 1.86, 5.38, 0.07, 0.09, (0.58, 0.42, 0.26))
    for ur_ in (-2.62, -0.88, 0.88, 2.62):
        fb(Fr, "metal_dark", ur_, yr + 0.48, 1.86, 0.06, 0.96, 0.06, (0.20, 0.19, 0.18))
    hcol(Fr, -2.70, 2.70, 1.80, 1.94, yr, yr + 1.02)
    fb(Fr, "wood", -0.60, yr + 0.44, 1.28, 1.75, 0.06, 0.48, (0.62, 0.46, 0.28))
    fb(Fr, "wood", -0.60, yr + 0.78, 1.50, 1.75, 0.30, 0.05, (0.62, 0.46, 0.28))
    for du_r in (-1.35, 0.15):
        fb(Fr, "metal_dark", du_r, yr + 0.22, 1.28, 0.06, 0.44, 0.44, (0.20, 0.20, 0.22))
    hcol(Fr, -1.50, 0.30, 1.02, 1.56, yr, yr + 0.85)
    # 목재 보행 이정표(←朝霧高校 120m / →朝霧駅, cell 71[3]!)
    cyl("wood_dark", Fr.P(1.95, yr - 0.08, 0.55), (0, 1, 0), 2.38, 0.055, n=8, col=(0.36, 0.26, 0.18))
    fb(Fr, "wood", 1.95, yr + 2.02, 0.55, 0.56, 0.56, 0.04, (0.48, 0.36, 0.22))
    dsub(Fr.P(1.95, yr + 2.02, 0.525), 0.52, 0.52, rot(Fr.yaw + math.pi), 71, 3)
    dsub(Fr.P(1.95, yr + 2.02, 0.575), 0.52, 0.52, rot(Fr.yaw), 71, 3)
    # 동네 자판기(파란/흰 배색 + 진열창 35[1])
    fb(Fr, "car_paint", -2.05, yr + 0.92, 1.22, 0.96, 1.84, 0.68, (0.94, 0.96, 0.98))
    fb(Fr, "car_paint", -2.05, yr + 1.62, 0.88, 0.96, 0.36, 0.04, (0.16, 0.44, 0.78))
    dsub(Fr.P(-2.05, yr + 1.18, 0.872), 0.82, 0.72, rot(Fr.yaw + math.pi), 35, 1)
    hcol(Fr, -2.56, -1.54, 0.86, 1.60, yr, yr + 1.86)

    # 7) 개울 비탈 수국(あじさい 28군락) + 수양버들/벚나무 6그루 + 개울 바닥 자연석(川石)·징검다리(飛び石)·갈대(葦)!
    for hi in range(28):
        sh = 5.0 + hi * (L_tot - 12.0) / 27.0
        ch, th, nh, _ = sample(sh)
        lat_h = -2.75 - (hi % 3) * 0.55
        hp = ch + nh * lat_h
        if not _near_other_road(float(hp[0]), float(hp[1]), roads, ridx, pad=1.7):
            _hydrangea(float(hp[0]), float(hp[1]), hi, scale=0.92 + (hi % 3) * 0.14)

    tree_specs = [(8.5, "willow", -4.6), (55.0, "willow", -4.8), (83.0, "willow", -4.6),
                  (104.0, "sakura", -4.4), (123.0, "sakura", -4.4), (154.0, "sakura", -4.2)]
    for ti_, (st_t, tk, lat_t) in enumerate(tree_specs):
        ct, tt, nt, _ = sample(st_t)
        tp = ct + nt * lat_t
        if not _near_other_road(float(tp[0]), float(tp[1]), roads, ridx, pad=2.0):
            _promenade_tree(float(tp[0]), float(tp[1]), tk, ti_)

    # 개울 바닥(streams[0]) 자연 바위·징검다리·가는 갈대(z -56..+100 구간, 도로에서 충분히 낮은 수면부만!)
    streams = globals()["D"].get("streams", [])
    if streams:
        spts = streams[0].get("pts", [])
        rr_s = random.Random(2525)
        for si in range(0, len(spts), 4):
            sx_, sz_ = float(spts[si][0]), float(spts[si][1])
            if not (-58.0 <= sz_ <= 102.0): continue
            sy_ = hg(sx_, sz_)
            # 도로에서 충분히 떨어진 낮은 개울 바닥인지 확인(보행로 위 솟음 방지)
            if _near_other_road(sx_, sz_, roads, -1, pad=0.8): continue
            ox = rr_s.uniform(-1.0, 1.0); oz = rr_s.uniform(-0.8, 0.8)
            blob("stone", (sx_ + ox, sy_ + 0.10, sz_ + oz),
                 (rr_s.uniform(0.32, 0.72), rr_s.uniform(0.20, 0.40), rr_s.uniform(0.30, 0.65)),
                 sub=1, rough=0.25, col=(0.50, 0.53, 0.48))
            if si % 8 == 0:
                for rk in range(5):
                    rx = sx_ + rr_s.uniform(-1.2, 1.2); rz = sz_ + rr_s.uniform(-0.9, 0.9)
                    ry_ = hg(rx, rz)
                    if ry_ <= sy_ + 0.35:
                        cyl("grass_blade", (rx, ry_ - 0.04, rz), (rr_s.uniform(-0.22, 0.22), 1.0, rr_s.uniform(-0.22, 0.22)),
                            rr_s.uniform(0.55, 0.90), 0.012, 0.004, n=4, col=(0.44, 0.62, 0.32))
        # 친수 데크 바로 아래(z≈-35.5) & 쉼터 아래(z≈31.0) 예쁜 징검다리(飛び石 4개씩)
        for z_ss in (-35.5, 31.0):
            near = min(spts, key=lambda q: abs(q[1] - z_ss))
            for ki_s in range(4):
                qx = float(near[0]) - 1.35 + ki_s * 0.90; qz = float(near[1]) + (ki_s % 2) * 0.28
                box("stone_cut", (qx, hg(qx, qz) + 0.16, qz), (0.58, 0.24, 0.44), rot(ki_s * 0.22), (0.68, 0.67, 0.63))

    # 8) [27] 谷頭の石段(通学路) 양측 브론즈·삼나무 계단 난간(중앙 2.7m 완전 개방!)
    st27 = next((r for r in roads if "谷頭の石段(通学路)" in r.get("name", "")), None)
    if st27 and len(st27["pts"]) >= 2:
        Q = np.array(st27["pts"], float)
        for side_s in (-1, 1):
            pts_s = []
            for a, b in zip(Q[:-1], Q[1:]):
                dv = b - a; Ln = float(np.linalg.norm(dv))
                if Ln < 0.6: continue
                t_ = dv / Ln; n_ = np.array([-t_[1], t_[0]])
                for frac in (0.0, 0.5, 1.0):
                    p_ = a + dv * frac + n_ * side_s * (st27["w"] * 0.5 - 0.08)
                    pts_s.append((float(p_[0]), hg(float(p_[0]), float(p_[1])) + 0.24, float(p_[1])))
            if len(pts_s) >= 2:
                _cedar_rail_run(pts_s)

    # Godot 실시간 꽃잎·계곡 산들바람 입자 중심점 2곳 기록(친수 데크·메이지 석교 상공, 쉼터·벚나무 상공)
    for s_pt in (55.0, 125.0):
        cp_, _, np_, yp_ = sample(s_pt)
        pt3 = cp_ - np_ * 2.5
        HERO_PROMENADE_A["petals_centers"].append([round(float(pt3[0]), 2), round(float(yp_ + 3.2), 2), round(float(pt3[1]), 2)])
    print(f"[promenade_a] East Valley Grade-A walkway built: L={L_tot:.1f}m lamps={n_lamps} hydrangeas=28 trees={len(tree_specs)}")
