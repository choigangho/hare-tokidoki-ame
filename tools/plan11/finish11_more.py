"""C1 다듬기 3차(2026-12-13, 스레드 「첫 구역 제대로 다듬기」): finish11 위에 '있을 법한 것'을 손으로 더함.
finish11.main 이 F11 을 다 만든 뒤 run(F) 를 부름. 구역 밖으로 걸치는 것(전차선 문형 기둥 등)은 잘라 내지 않고 통째로 만듦.

  - 선로 자갈 도상(道床): 두 선로를 한 둑으로(윗면 = 침목 반쯤 묻힘, 옆은 비탈), 건널목 안은 비움. 곁선(측선)은 따로 좁게.
  - 선로 울타리: 둑 끝에서 1.6 m 바깥(예전엔 레일 바로 옆 1.35 m 라 침목 끝에 붙어 있었음).
  - 전차선(전철 구간 1500 V 가공 전차선): 문형 기둥(콘크리트 기둥 둘 + 강관 들보) 약 40 m 마다, 선로마다 매다는 관·지지 팔,
    조가선(위)·전차선(아래, 레일 위 5 m)·드로퍼(5 m 마다), 기둥 꼭대기 급전선 둘·애자.
  - 사진관(B2373) 앞면: 알루미늄 미닫이 유리문 + 진열창(액자 이젤) + 차양 + 앞면 간판 글씨 + 세로 돌출 간판(Label3D, signs 표).
  - 선로 옆길 생활: 집 앞 콘크리트 화단·자전거·물 호스 통·화분, 아스팔트 땜질 판·실금, 골목 입구 '止まれ' 노면 글씨, 건널목 이름판.
"""
import math
import numpy as np
from shapely.geometry import Polygon, LineString, Point
from shapely.ops import unary_union
from kit import bbox, tube, strip, hull, Line

GREY = (0.42, 0.40, 0.37, 1)


def _ax(t):
    t = np.array([t[0], t[1], 0.0]); t /= np.linalg.norm(t) or 1
    n = np.array([-t[1], t[0], 0.0])
    return t, n, np.stack([n, t, [0, 0, 1.0]], 1)


def run(F):
    F.signs = list(getattr(F, "signs", []))   # 전봇대 번호판 글(finish11 _pole)은 남김
    tracks = [c for c in F.LJ["rail_cl"] if LineString([p[:2] for p in c["pts"]]).intersects(F.A.buffer(4))]
    bed = ballast(F, tracks)
    fence(F, bed)
    catenary(F, tracks)
    photo_front(F)
    road_life(F)
    bus_stop(F)
    lamps_signs(F)
    F.log["간판"] = len(F.signs)


# ------------------------------------------------------------------ 자갈 도상
def ballast(F, tracks):
    """선로마다 단면(발끝 ±2.15 m 는 바닥 −0.08, 어깨 ±1.5 는 바닥 +0.20) 을 1 m 마다 이어 붙임. 두 선로가 7 m 안이면 사이도 채움."""
    rg = np.random.default_rng(11)
    Ls = [(c["id"], Line(np.asarray(c["pts"], float))) for c in tracks]
    polys = []
    nb = 0
    for k, (tid, Ln) in enumerate(Ls):
        # 짝 선로(7 m 안 가장 가까운 것) — 그쪽으로는 어깨를 짝까지 이어 평평하게
        mate = None
        for tid2, L2 in Ls:
            if tid2 == tid: continue
            d = LineString(L2.P[:, :2]).distance(Point(*Ln.at(Ln.L / 2)[:2]))
            if d < 7.5 and (mate is None or d < mate[0]): mate = (d, L2)
        xs = np.arange(0.0, Ln.L, 1.0)
        secs = []
        for x in xs:
            p = Ln.at(x)
            if not F.A.buffer(3).contains(Point(*p[:2])) or F.cross.buffer(0.6).contains(Point(*p[:2])):
                secs.append(None); continue
            t, n, _ = _ax(Ln.tan(x))
            top = p[2] + 0.20
            jit = lambda: rg.uniform(-0.015, 0.015)
            L_toe, L_sh = -2.15, -1.5
            R_toe, R_sh = 2.15, 1.5
            if mate is not None:                                  # 짝 쪽은 가운데(짝까지 반)까지 평평하게
                L2 = mate[1]; q = np.array(LineString(L2.P[:, :2]).interpolate(LineString(L2.P[:, :2]).project(Point(*p[:2]))).coords[0])
                side = float(np.dot(q - p[:2], n[:2])); half = abs(side) / 2 + 0.05
                if side > 0: R_toe = R_sh = half
                else: L_toe = L_sh = -half
            pts = []
            for off, dz in ((L_toe, -0.08), (L_sh, 0.0), (R_sh, 0.0), (R_toe, -0.08)):
                z = (top + jit()) if dz == 0.0 else min(F.gz(*(p[:2] + n[:2] * off)), top) - 0.08
                pts.append(np.r_[p[:2] + n[:2] * off, z])
            secs.append(pts)
        run = []
        for sc in secs + [None]:
            if sc is not None: run.append(sc); continue
            if len(run) >= 2:
                for j in range(3):
                    strip(F.m, "F_ballast~v", [r[j] for r in run], [r[j + 1] for r in run], (0.36 + rg.uniform(-0.02, 0.02), 0.34, 0.31, 1))
                nb += len(run)
                polys.append(LineString([r[1][:2] for r in run]).buffer(1.6, cap_style=2).union(LineString([r[2][:2] for r in run]).buffer(1.6, cap_style=2)))
            run = []
    F.log["도상 단면"] = nb
    # 선로 띠 = 선로 가운데선 ± 2.15 (+ 짝 사이) — 울타리·전차선 기둥 자리 계산용
    band = unary_union([LineString(Ln.P[:, :2]).buffer(2.15) for _, Ln in Ls])
    return band.buffer(1.0).buffer(-1.0)


def _rail_bar(F, A, B, col):
    """헌 레일 한 토막(古レール): 머리·몸·발 세 판 — A→B 축(설계 m)."""
    A = np.asarray(A, float); B = np.asarray(B, float); d = B - A; L = float(np.linalg.norm(d))
    if L < 0.02: return
    t = d / L
    up = np.array([0, 0, 1.0]) if abs(t[2]) < 0.9 else np.array([1.0, 0, 0])
    u = np.cross(up, t); u /= np.linalg.norm(u); v = np.cross(t, u)        # u = 레일 높이 방향(머리↔발), v = 폭
    ax = np.stack([v, u, t], 1); c = (A + B) / 2
    bbox(F.m, "X_steel~v", c + u * 0.045, ax, (0.03, 0.016, L / 2), 0.004, col)                    # 머리
    bbox(F.m, "X_steel~v", c, ax, (0.008, 0.04, L / 2), 0.0, col)                                  # 몸
    bbox(F.m, "X_steel~v", c - u * 0.046, ax, (0.052, 0.006, L / 2), 0.002, col)                   # 발


def fence(F, band):
    """선로 경계 울타리 = 헌 레일 울타리(古レール柵, 사용자 핀 "농장 울타리 같음·끊김"): 기둥·가로대 모두 레일 단면(머리·몸·발),
    칠 바랜 짙은 갈색, 기둥 밑 콘크리트 받침. 둑 발끝에서 1.6 m 바깥, 건널목·찻길·집에서만 끊고 끝은 기둥으로 마감."""
    edge = band.buffer(1.6).boundary.intersection(F.A)
    gap = unary_union([F.cross.buffer(2.0), F.road.buffer(0.35), F.HU.buffer(0.4)])
    nf = 0
    for L_ in getattr(edge, "geoms", [edge]):
        if L_.is_empty or L_.length < 3: continue
        seg = L_.difference(gap)
        for q in getattr(seg, "geoms", [seg]):
            if q.is_empty or q.length < 1.2: continue
            rg_ = np.random.default_rng(int(q.length * 1000) % 99991)
            col = (0.3 + rg_.uniform(-0.02, 0.02), 0.25, 0.21, 1)
            xs = np.linspace(0, q.length, max(2, int(math.ceil(q.length / 2.0)) + 1))
            P = [np.array(q.interpolate(x).coords[0]) for x in xs]
            Z = [F.gz(*p) for p in P]
            for p, z in zip(P, Z):
                _rail_bar(F, [p[0], p[1], z - 0.25], [p[0], p[1], z + 1.15], col)
                bbox(F.m, "W_kiso~v", np.array([p[0], p[1], z - 0.05]), np.eye(3), (0.13, 0.13, 0.08), 0.015, (0.55, 0.55, 0.53, 1))   # 받침
            for hh in (0.45, 1.05):
                for (p, z), (p2, z2) in zip(zip(P, Z), list(zip(P, Z))[1:]):
                    _rail_bar(F, [p[0], p[1], z + hh], [p2[0], p2[1], z2 + hh], col)
            nf += 1
    F.log["울타리 줄"] = nf


# ------------------------------------------------------------------ 전차선
def catenary(F, tracks):
    main = [c for c in tracks if LineString([p[:2] for p in c["pts"]]).intersection(F.A).length > 25]
    if not main: return
    Ls = [Line(np.asarray(c["pts"], float)) for c in main]
    base = max(Ls, key=lambda L: LineString(L.P[:, :2]).intersection(F.A).length)
    others = [L for L in Ls if L is not base]
    # 구역 안 기준 선로 구간
    seg = LineString(base.P[:, :2]).intersection(F.A)
    s0 = base.project(np.array(seg.coords[0]))[0]; s1 = base.project(np.array(seg.coords[-1]))[0]
    if s0 > s1: s0, s1 = s1, s0
    # 문형 기둥 자리: 구역 안 끝에서 9 m 안쪽부터 약 38 m 마다, 건널목 7 m 안·걷는 곳·집은 피해 밀어 봄
    want = list(np.arange(s0 + 9.0, s1 - 2.0, 38.0))
    portals = []
    for w in want:
        for dx in (0, 2, -2, 4, -4, 6, -6, 8, -8):
            x = w + dx
            if not (base.L * 0.0 <= x <= base.L): continue
            p = base.at(x); t, n, ax = _ax(base.tan(x))
            if F.cross.buffer(7).contains(Point(*p[:2])): continue
            # 짝 선로 쪽 부호
            offs = [0.0]
            for L2 in others:
                q = np.array(LineString(L2.P[:, :2]).interpolate(LineString(L2.P[:, :2]).project(Point(*p[:2]))).coords[0])
                d = float(np.dot(q - p[:2], n[:2]))
                if abs(d) < 8: offs.append(d)
            lo, hi = min(offs) - 2.95, max(offs) + 2.95
            m1 = p[:2] + n[:2] * lo; m2 = p[:2] + n[:2] * hi
            bad = any(F.walk.buffer(0.3).contains(Point(*m)) or F.HU.buffer(0.3).contains(Point(*m)) for m in (m1, m2))
            if bad: continue
            portals.append((x, p, t, n, offs, m1, m2)); break
    rg = np.random.default_rng(5)
    for x, p, t, n, offs, m1, m2 in portals:
        zr = p[2]
        tops = []
        for m in (m1, m2):
            zg = F.gz(*m)
            for k in range(6):                                                    # 콘크리트 기둥(밑 0.2 → 위 0.14), 땅 속 0.8
                r0 = 0.2 - 0.06 * k / 6; r1 = 0.2 - 0.06 * (k + 1) / 6
                tube(F.m, "X_conc_pole~v", [m[0], m[1], zg - 0.8 + (zr + 8.4 - zg + 0.8) * k / 6], [m[0], m[1], zg - 0.8 + (zr + 8.4 - zg + 0.8) * (k + 1) / 6],
                     (r0 + r1) / 2, 12, (0.62, 0.61, 0.58, 1), caps=(k == 5))
            bbox(F.m, "X_conc_pole~v", np.array([m[0], m[1], zg + 0.05]), np.eye(3), (0.32, 0.32, 0.12), 0.02, (0.55, 0.54, 0.5, 1))   # 기초 머리
            tops.append(np.array([m[0], m[1], zr + 8.4]))
            # 급전선 받침(바깥으로 0.5 m 팔 + 애자 둘)
            out = n[:2] * (1 if np.dot(m - p[:2], n[:2]) > 0 else -1)
            arm0 = np.r_[m, zr + 8.1]; arm1 = arm0 + np.r_[out * 0.6, 0]
            tube(F.m, "X_steel~v", arm0, arm1, 0.035, 8, (0.45, 0.46, 0.47, 1))
            tube(F.m, "X_porcelain~v", arm1, arm1 + np.array([0, 0, 0.35]), 0.06, 10, (0.55, 0.32, 0.22, 1))
        # 들보(강관 두 줄 + 사이 지그재그 = 트러스)
        a = tops[0] - np.array([0, 0, 0.6]); b = tops[1] - np.array([0, 0, 0.6])
        for dz in (0.0, 0.45):
            tube(F.m, "X_steel~v", a + np.array([0, 0, dz]), b + np.array([0, 0, dz]), 0.05, 8, (0.5, 0.51, 0.52, 1))
        nseg = max(2, int(np.linalg.norm(b - a) / 0.9))
        for k in range(nseg):
            u0 = k / nseg; u1 = (k + 1) / nseg
            tube(F.m, "X_steel~v", a + (b - a) * u0 + np.array([0, 0, 0.45 * (k % 2)]), a + (b - a) * u1 + np.array([0, 0, 0.45 * ((k + 1) % 2)]), 0.02, 6, (0.5, 0.51, 0.52, 1))
        # 선로마다: 매다는 관(들보 → 조가선 높이) + 비스듬한 지지 팔 + 애자
        for o in offs:
            c = p[:2] + n[:2] * o
            top = np.r_[c + n[:2] * 0.35, zr + 7.8]
            tube(F.m, "X_steel~v", top, np.r_[c + n[:2] * 0.35, zr + 5.7], 0.03, 8, (0.5, 0.51, 0.52, 1))
            tube(F.m, "X_porcelain~v", np.r_[c + n[:2] * 0.35, zr + 6.6], np.r_[c + n[:2] * 0.35, zr + 6.35], 0.055, 10, (0.55, 0.32, 0.22, 1))
            tube(F.m, "X_steel~v", np.r_[c + n[:2] * 0.35, zr + 6.0], np.r_[c, zr + 6.45], 0.022, 6, (0.5, 0.51, 0.52, 1))     # 조가선 받침
            tube(F.m, "X_steel~v", np.r_[c + n[:2] * 0.35, zr + 5.75], np.r_[c + n[:2] * 0.05, zr + 5.47], 0.016, 6, (0.5, 0.51, 0.52, 1))   # 곡선당김 팔
    # 선(구역 안 전 구간 + 2 m): 조가선(레일 위 6.0)·전차선(5.0), 기둥 사이 처짐, 드로퍼
    pxs = sorted(x for x, *_ in portals)
    for Ln in Ls:
        segl = LineString(Ln.P[:, :2]).intersection(F.A.buffer(2))
        if segl.is_empty: continue
        for g in getattr(segl, "geoms", [segl]):
            a0 = Ln.project(np.array(g.coords[0]))[0]; a1 = Ln.project(np.array(g.coords[-1]))[0]
            if a0 > a1: a0, a1 = a1, a0
            xs = np.arange(a0, a1 + 0.01, 1.0)
            def sag(x):
                # 기준 선로 좌표로 가까운 기둥까지 거리 → 처짐(기둥 사이 가운데 0.25 m)
                q = base.project(Ln.at(x)[:2])[0]
                if not pxs: return 0.2
                left = [px for px in pxs if px <= q]; right = [px for px in pxs if px > q]
                l = left[-1] if left else q - 20; r = right[0] if right else q + 20
                u = (q - l) / max(1.0, r - l); return 1.0 * u * (1 - u)
            M = [np.r_[Ln.at(x)[:2], Ln.at(x)[2] + 6.45 - sag(x)] for x in xs]
            C = [np.r_[Ln.at(x)[:2] + Ln.nor(x) * 0.12 * math.sin(x / 7.0), Ln.at(x)[2] + 5.45] for x in xs]
            for P, r in ((M, 0.007), (C, 0.008)):
                for u, v in zip(P, P[1:]): tube(F.m, "X_wire~v", u, v, r, 5, (0.25, 0.2, 0.15, 1), caps=False)
            for k in range(0, len(xs), 5):
                tube(F.m, "X_wire~v", M[k], C[k], 0.003, 4, (0.3, 0.3, 0.3, 1), caps=False)
    # 급전선 둘(기둥 꼭대기 바깥 애자 위, 처짐 크게)
    for side in (0, 1):
        pts = []
        for x, p, t, n, offs, m1, m2 in portals:
            m = (m1, m2)[side]; out = n[:2] * (1 if np.dot(m - p[:2], n[:2]) > 0 else -1)
            pts.append(np.r_[m + out * 0.6, p[2] + 8.45])
        if not pts: continue
        # 구역 끝까지 늘림(기준 선로 방향)
        t0 = base.tan(s0); t0 = np.r_[t0 / (np.linalg.norm(t0) or 1), 0]
        ends = [pts[0] - t0 * (base.project(pts[0][:2])[0] - s0), pts[-1] + t0 * (s1 - base.project(pts[-1][:2])[0])]
        chain = [ends[0]] + pts + [ends[1]]
        for u, v in zip(chain, chain[1:]):
            if np.linalg.norm(v - u) < 0.5: continue
            F._sag(u, v, r=0.012, sag=0.035 * np.linalg.norm((v - u)[:2]) * 0.6, mat="X_wire~v")
    F.log["전차선 문형"] = len(portals)


# ------------------------------------------------------------------ 사진관 앞면
def photo_front(F):
    h = next((h for h in F.houses if h["id"] == "B2373"), None)
    if h is None: return
    g = F.hpoly["B2373"]
    C = np.asarray(g.exterior.coords)
    # 찻길에 가장 가까운 긴 변
    best = None
    for a, b in zip(C[:-1], C[1:]):
        L = np.hypot(*(b - a))
        if L < 4: continue
        d = F.road.distance(LineString([a, b]))
        if best is None or d < best[0]: best = (d, a, b, L)
    _, a, b, L = best
    t = (b - a) / L; n = np.array([t[1], -t[0]])
    if g.contains(Point(*((a + b) / 2 + n * 0.2))): n = -n
    z0 = float(h["z"]) + 0.15
    ax = np.stack([np.r_[t, 0], np.r_[n, 0], [0, 0, 1.0]], 1)
    def P(u, o, z): return np.r_[a + t * u + n * o, z]
    # 어느 쪽이 문(문 자리 쪽 끝)
    door = np.array(h["door"]["at"]) if h.get("door") else a
    u_door = float(np.dot(door - a, t)); u_door = min(max(u_door, 1.2), L - 1.2)
    sgn = 1 if u_door < L / 2 else -1
    dw = 1.8; u_d0 = u_door - dw / 2 if sgn > 0 else u_door - dw / 2
    u_d0 = min(max(0.4, u_d0), L - 0.4 - dw)
    sil = (0.72, 0.73, 0.74, 1)
    # 문틀 + 미닫이 유리문 두 짝(가운데 세로살, 아래 판)
    def frame_rect(u0, u1, zb, zt, o=0.05, w=0.045):
        for uu in (u0, u1): bbox(F.m, "X_paint~v", P(uu, o, (zb + zt) / 2), ax, (w, 0.05, (zt - zb) / 2), 0.004, sil)
        for zz in (zb, zt): bbox(F.m, "X_paint~v", P((u0 + u1) / 2, o, zz), ax, ((u1 - u0) / 2 + w, 0.05, w), 0.004, sil)
    frame_rect(u_d0, u_d0 + dw, z0 + 0.02, z0 + 2.15)
    for k in range(2):
        uu = u_d0 + dw * (0.25 + 0.5 * k); oo = 0.03 + 0.04 * k
        bbox(F.m, "H_glass", P(uu, oo, z0 + 1.15), ax, (dw / 4 - 0.02, 0.006, 0.88), 0.0, (0.5, 0.55, 0.6, 1))
        bbox(F.m, "X_paint~v", P(uu, oo + 0.005, z0 + 0.15), ax, (dw / 4, 0.02, 0.12), 0.003, sil)
        bbox(F.m, "X_paint~v", P(uu + dw / 4 - 0.02, oo + 0.005, z0 + 1.15), ax, (0.02, 0.02, 0.9), 0.003, sil)
        bbox(F.m, "X_paint~v", P(uu - dw / 4 + 0.15, oo + 0.03, z0 + 1.05), ax, (0.01, 0.02, 0.12), 0.003, (0.3, 0.3, 0.3, 1))   # 손잡이
    bbox(F.m, "F_kerb~v", P(u_d0 + dw / 2, 0.35, z0 - 0.06), ax, (dw / 2 + 0.3, 0.35, 0.08), 0.012, (0.6, 0.58, 0.55, 1))     # 문 앞 디딤
    # 진열창(문 옆, 길게): 낮은 타일 허리벽 + 유리 + 안쪽 진열대·액자 이젤(소품)
    if sgn > 0: w0, w1 = u_d0 + dw + 0.35, min(L - 0.5, u_d0 + dw + 4.2)
    else: w0, w1 = max(0.5, u_d0 - 4.2), u_d0 - 0.35
    if w1 - w0 > 1.5:
        bbox(F.m, "H_wall_tile", P((w0 + w1) / 2, 0.08, z0 + 0.3), ax, ((w1 - w0) / 2 + 0.05, 0.1, 0.3), 0.01, (0.5, 0.5, 0.5, 1))
        bbox(F.m, "F_kerb~v", P((w0 + w1) / 2, 0.14, z0 + 0.62), ax, ((w1 - w0) / 2 + 0.08, 0.13, 0.025), 0.006, (0.7, 0.68, 0.64, 1))
        frame_rect(w0, w1, z0 + 0.64, z0 + 2.15)
        nm = max(1, int((w1 - w0) / 1.3))
        for k in range(1, nm): bbox(F.m, "X_paint~v", P(w0 + (w1 - w0) * k / nm, 0.05, z0 + 1.4), ax, (0.03, 0.05, 0.75), 0.004, sil)
        bbox(F.m, "B_glass", P((w0 + w1) / 2, 0.04, z0 + 1.4), ax, ((w1 - w0) / 2, 0.006, 0.75), 0.0, (0.45, 0.5, 0.55, 1))
        bbox(F.m, "X_paint~v", P((w0 + w1) / 2, -0.25, z0 + 0.66), ax, ((w1 - w0) / 2 - 0.05, 0.25, 0.02), 0.004, (0.35, 0.22, 0.14, 1))  # 안쪽 진열대(나무)
        q = P((w0 + w1) / 2, -0.3, z0 + 0.68)
        F.props.append(dict(asset="wedding_frame_easel", at=[float(q[0]), float(q[1]), float(q[2])], yaw=math.atan2(n[0], -n[1]), house="B2373"))
        q2 = P(w0 + 0.45 if sgn > 0 else w1 - 0.45, -0.25, z0 + 0.68)
        F.props.append(dict(asset="camera_old", at=[float(q2[0]), float(q2[1]), float(q2[2])], yaw=math.atan2(n[0], -n[1]) + 0.4, house="B2373"))
    # 차양(앞면 전체, 2.45 m, 0.75 m 나옴, 앞으로 기움) + 받침 쇠 셋
    cz = z0 + 2.45
    for k in range(int(L / 0.35)):
        u = 0.15 + k * 0.35
        if u > L - 0.15: break
        bbox(F.m, "H_roof_tin", P(u + 0.17, 0.42, cz - 0.04), np.stack([np.r_[t, 0], np.r_[n, -0.12] / np.linalg.norm(np.r_[n, -0.12]), [0, 0.12, 1.0]], 1), (0.175, 0.4, 0.012), 0.0, (0.55, 0.53, 0.5, 1))
    bbox(F.m, "X_paint~v", P(L / 2, 0.8, cz - 0.12), ax, (L / 2 - 0.05, 0.02, 0.06), 0.004, (0.25, 0.27, 0.3, 1))       # 차양 앞판
    for u in (0.3, L / 2, L - 0.3):
        tube(F.m, "X_steel~v", P(u, 0.03, cz - 0.55), P(u, 0.75, cz - 0.1), 0.012, 6, (0.3, 0.3, 0.32, 1))
    # 간판 글씨: 앞면 높은 판(看板建築 판 가운데) + 세로 돌출 간판(형광 상자, 2층 높이)
    top = float(h["z"]) + 0.15 + 2 * 3.3
    import story_bld as SB                                                   # 看板 판 자리 = story_bld 와 같은 축(앞 = front 점 쪽)
    cc, uu, vv, Lu, Lv = SB.axes_of(g, (168.0, 55.0)); fr = cc + uu * (Lu / 2) + uu * 0.215
    for txt, zz, px, sz, fk in (("朝霧写真館", top + 1.2, 0.0045, 150, "mincho"), ("ASAGIRI PHOTO STUDIO", top + 0.4, 0.0016, 110, "")):
        F.signs.append(dict(text=txt, at=[float(fr[0]), float(fr[1]), float(zz)], n=[float(uu[0]), float(uu[1]), 0.0], px=px, size=sz, col="#2a2622", outline=0, font=fk))
    us = L - 0.4 if sgn > 0 else 0.4
    sb = P(us, 0.45, z0 + 4.4)
    bbox(F.m, "S_paper", sb, ax, (0.07, 0.4, 0.75), 0.01, (0.92, 0.9, 0.84, 1))             # 돌출 간판 상자(흰 아크릴)
    tube(F.m, "X_steel~v", P(us, 0.02, z0 + 5.1), P(us, 0.2, z0 + 5.1), 0.02, 6, (0.3, 0.3, 0.3, 1))
    tube(F.m, "X_steel~v", P(us, 0.02, z0 + 3.7), P(us, 0.2, z0 + 3.7), 0.02, 6, (0.3, 0.3, 0.3, 1))
    for sd in (1, -1):
        q = sb + np.r_[t * 0.075 * sd, 0]
        F.signs.append(dict(text="写\n真", at=[float(q[0]), float(q[1]), float(q[2])], n=[float(t[0] * sd), float(t[1] * sd), 0.0],
                            px=0.0028, size=150, col="#8a1f18", outline=0, font="mincho"))
    F.log["사진관 앞면"] = 1


# ------------------------------------------------------------------ 선로 옆길 생활
def road_life(F):
    rg = np.random.default_rng(23)
    # 1) 집 앞 화단(콘크리트 블록 틀 + 관목·꽃) — 찻길 가장자리와 집 벽 사이 0.6~2 m 빈 땅
    nbed = 0
    for h in F.houses:
        g = F.hpoly[h["id"]]
        if not F.A.buffer(-0.5).contains(g.centroid) or g.distance(F.road) > 2.2: continue
        C = np.asarray(g.exterior.coords)
        for a, b in zip(C[:-1], C[1:]):
            L = np.hypot(*(b - a))
            if L < 2.5: continue
            t = (b - a) / L; n = np.array([t[1], -t[0]])
            if g.contains(Point(*((a + b) / 2 + n * 0.2))): n = -n
            if F.road.distance(LineString([a, b])) > 2.2: continue
            for u0 in np.arange(0.4, L - 1.6, 3.2):
                if rg.random() < 0.35: continue
                ln = rg.uniform(1.0, 1.8); dep = 0.45
                foot = Polygon([a + t * u0 + n * 0.05, a + t * (u0 + ln) + n * 0.05, a + t * (u0 + ln) + n * (0.05 + dep), a + t * u0 + n * (0.05 + dep)])
                if F.walk.buffer(-0.05).intersects(foot) or F.HU.intersects(foot.buffer(-0.02)) or not F.A.contains(foot): continue
                if h.get("door") and Point(*h["door"]["at"]).distance(foot) < 1.0: continue
                zz = [F.g(*p) for p in foot.exterior.coords]
                if max(zz) - min(zz) > 0.2: continue
                z = min(zz); ax = np.stack([np.r_[t, 0], np.r_[n, 0], [0, 0, 1.0]], 1)
                c = a + t * (u0 + ln / 2) + n * (0.05 + dep / 2)
                for oo, hw in ((-dep / 2 + 0.05, ln / 2), (dep / 2 - 0.05, ln / 2)):
                    bbox(F.m, "F_kerb~v", np.r_[c + n * oo, z + 0.1], ax, (hw, 0.05, 0.2), 0.008, (0.58, 0.57, 0.54, 1))
                for uu in (-ln / 2 + 0.05, ln / 2 - 0.05):
                    bbox(F.m, "F_kerb~v", np.r_[c + t * uu, z + 0.1], ax, (0.05, dep / 2 - 0.05, 0.2), 0.008, (0.58, 0.57, 0.54, 1))
                bbox(F.m, "F_joint~v", np.r_[c, z + 0.22], ax, (ln / 2 - 0.09, dep / 2 - 0.09, 0.02), 0.0, (0.25, 0.2, 0.15, 1))   # 흙
                for k in range(int(ln / 0.35)):
                    q = c + t * (-ln / 2 + 0.2 + k * 0.35 + rg.uniform(-0.05, 0.05)) + n * rg.uniform(-0.08, 0.08)
                    r = rg.uniform(0.14, 0.24); hh = rg.uniform(0.25, 0.6)
                    lc = (0.16 + rg.uniform(0, .08), 0.3 + rg.uniform(0, .12), 0.12, 1)
                    from finish11 import foliage
                    foliage(F.m, q, z + 0.22, r, hh, rg, lc)
                    if rg.random() < 0.4:                                           # 꽃(작은 점 몇 개)
                        fc = [(0.85, 0.3, 0.35, 1), (0.95, 0.85, 0.3, 1), (0.9, 0.9, 0.92, 1), (0.6, 0.4, 0.75, 1)][int(rg.integers(0, 4))]
                        for _ in range(3):
                            f = np.r_[q + rg.uniform(-r, r, 2) * 0.7, z + 0.24 + hh + rg.uniform(-0.05, 0.03)]
                            bbox(F.m, "X_paint~v", f, np.eye(3), (0.03, 0.03, 0.02), 0.0, fc)
                nbed += 1
    F.log["화단"] = nbed
    # 2) 아스팔트 땜질 판(어두운 네모, 가장자리 살짝)·실금(가는 검은 선) — 찻길 안
    rd = F.road.intersection(F.A.buffer(-0.5)).difference(F.cross.buffer(1.0))
    x0, y0, x1, y1 = rd.bounds
    npatch = 0
    for _ in range(60):
        c = np.array([rg.uniform(x0, x1), rg.uniform(y0, y1)])
        if not rd.buffer(-1.2).contains(Point(*c)): continue
        an = rg.uniform(0, 6.28); t = np.array([math.cos(an), math.sin(an)]); n = np.array([-t[1], t[0]])
        if rg.random() < 0.45:
            w, d = rg.uniform(0.5, 1.6), rg.uniform(0.4, 1.1)
            Lp = [np.r_[c - n * d / 2 + t * u, F.g(*(c - n * d / 2 + t * u)) + 0.004] for u in np.linspace(-w / 2, w / 2, 4)]
            Rp = [np.r_[c + n * d / 2 + t * u, F.g(*(c + n * d / 2 + t * u)) + 0.004] for u in np.linspace(-w / 2, w / 2, 4)]
            strip(F.m, "R_asphalt_patch~v", Lp, Rp, (0.2 + rg.uniform(0, 0.04), 0.2, 0.21, 1))
        else:
            pts = [c]; d = t.copy()
            for _k in range(int(rg.integers(4, 9))):
                d = d + rg.normal(0, 0.45, 2); d /= np.linalg.norm(d); pts.append(pts[-1] + d * rg.uniform(0.2, 0.45))
            Lp = [np.r_[p - n * 0.008, F.g(*p) + 0.004] for p in pts]; Rp = [np.r_[p + n * 0.008, F.g(*p) + 0.004] for p in pts]
            strip(F.m, "R_asphalt_patch~v", Lp, Rp, (0.08, 0.08, 0.08, 1))
        npatch += 1
    F.log["땜질·실금"] = npatch
    # 3) 집 벽 생활 소품 더(물 호스 감개·화분 줄·자전거 하나 더·우산 기댄 것·종이 상자)
    hs = [h for h in F.houses if F.A.contains(F.hpoly[h["id"]].centroid)]
    rg.shuffle(hs)
    used = {p.get("house") for p in F.props} | set(getattr(F, "code_houses", set()))
    more = [("bicycle", 0.7, 1.9), ("cardboard_stack", 0.6, 0.7), ("umbrella_vinyl_lean", 0.3, 0.3), ("clothesline_pins", 0.5, 2.0), ("hydrant_sign", 0.3, 0.3)]
    for name, dep, wid in more:
        for h in hs:
            if h["id"] in used: continue
            r = F._against_wall(h, name, dep, wid, np.random.default_rng(len(F.props)))
            if not r: continue
            _, c, nv, z = r
            if name == "bicycle":  # 자전거는 코드 부품으로
                F.bicycle(c, np.asarray(nv, float), z, h["id"] + "m"); used.add(h["id"]); break
            if F.small_prop(name, c, nv, z, h["id"] + "m"): used.add(h["id"]); break
            yaw = math.atan2(nv[0], -nv[1]) + (math.pi / 2 if name in ("bicycle", "clothesline_pins") else 0)
            F.props.append(dict(asset=name, at=[float(c[0]), float(c[1]), z], yaw=yaw, house=h["id"])); used.add(h["id"]); break
    # 4) '止まれ' 노면 글씨: 골목이 찻길에 닿는 입구 바로 안(골목 폭 2.5 m 넘을 때만 — 좁은 골목엔 안 씀)
    for e in F.LN["edges"]:
        A_ = np.asarray(e["pts"], float)
        for end, nxt in ((A_[0], A_[min(2, len(A_) - 1)]), (A_[-1], A_[max(-3, -len(A_))])):
            if not F.A.buffer(-2).contains(Point(*end[:2])) or not F.road.buffer(0.6).contains(Point(*end[:2])): continue
            if F.cross.buffer(6).contains(Point(*end[:2])): continue
            d = nxt[:2] - end[:2]; d /= np.linalg.norm(d) or 1
            q = end[:2] + d * 1.6
            ray = LineString([q - np.array([-d[1], d[0]]) * 3, q + np.array([-d[1], d[0]]) * 3]).intersection(F.lane)
            if ray.is_empty or ray.length < 2.5: continue
            F.signs.append(dict(text="止まれ", at=[float(q[0]), float(q[1]), F.g(*q) + 0.012], n=[0.0, 0.0, 1.0], up=[float(-d[0]), float(-d[1]), 0.0],
                                px=0.006, size=160, col="#e8e6df", outline=0, flat=True))
    # 5) 건널목 이름판: 선로 옆길 쪽 경보기 기둥(1.9 m)에 흰 판 + 글씨, 들어오는 차 쪽을 봄
    cbs = getattr(F, "cb_bases", [])
    if cbs:
        B, f = min(cbs, key=lambda bf: F.HU.distance(Point(*bf[0][:2])))
        side = np.array([-f[1], f[0], 0.0]); pz = B[2] + 1.95
        c = np.array([B[0] + f[0] * 0.075, B[1] + f[1] * 0.075, pz])
        bbox(F.m, "X_plate~v", c, np.stack([side, f, [0, 0, 1.0]], 1), (0.3, 0.008, 0.1), 0.003, (0.93, 0.93, 0.9, 1))
        F.signs.append(dict(text="朝霧駅北踏切", at=[float(c[0] + f[0] * 0.01), float(c[1] + f[1] * 0.01), float(pz)], n=[float(f[0]), float(f[1]), 0.0],
                            px=0.0011, size=120, col="#1c2a55", outline=0))


def bus_stop(F):
    """선로 옆 풀밭(찻길 가장자리 0.5~1.2 m 밖, 선로 쪽)에 버스 정류장 표지 + 긴 의자. 역에서 오는 길이라 있을 법함."""
    band = unary_union([LineString([p[:2] for p in c["pts"]]).buffer(2.4) for c in F.LJ["rail_cl"]])
    best = None
    W = F.walk.buffer(0.45); A2 = F.A.buffer(-2); CR = F.cross.buffer(8)
    from shapely.prepared import prep
    W, A2, CR, BD = prep(W), prep(A2), prep(CR), band
    for x in np.arange(160, 182, 0.5):
        for y in np.arange(45, 66, 0.5):
            P_ = Point(x, y)
            if not A2.contains(P_) or W.contains(P_) or band.contains(P_) or CR.contains(P_): continue
            d = F.road.distance(P_)
            if d > 1.0 or band.distance(P_) > 3.5: continue
            sc = abs(x - 170) + d
            if best is None or sc < best[0]: best = (sc, np.array([x, y]))
    if best is None: return
    q = best[1]
    e = np.array(F.road.boundary.interpolate(F.road.boundary.project(Point(*q))).coords[0])
    v = e - q; v /= np.linalg.norm(v) or 1                                   # 찻길 쪽
    t = np.array([-v[1], v[0]])
    F.props.append(dict(asset="busstop_sign_eki", at=[float(q[0]), float(q[1]), F.gz(*q)], yaw=math.atan2(v[0], -v[1]), note="bus"))
    b = q + t * 1.6 - v * 0.15
    F.props.append(dict(asset="busstop_bench", at=[float(b[0]), float(b[1]), F.gz(*b)], yaw=math.atan2(v[0], -v[1]), note="bus"))
    # 정류장 앞 풀을 밟아 다진 흙 자리(데칼)
    F.decals.append(dict(k="dirt_edge", at=[float(q[0] + t[0] * 0.8), float(q[1] + t[1] * 0.8), F.gz(*q) + 0.1], up=[0, 0, 1], along=[float(t[0]), float(t[1]), 0], size=[3.2, 0.4, 1.4]))
    F.log["버스 정류장"] = 1


def lamps_signs(F):
    """전봇대마다 방범등(LED 등 머리 + 굽은 팔, 4.8 m, 길 쪽) + 선로 울타리에 '線路内立入禁止' 흰 판 하나."""
    n = 0
    for B, f in getattr(F, "pole_bases", []):
        a0 = B + np.array([0, 0, 4.8]); a1 = a0 + f * 0.55 + np.array([0, 0, 0.18])
        tube(F.m, "X_steel~v", a0, a0 + f * 0.3 + np.array([0, 0, 0.16]), 0.022, 8, (0.78, 0.78, 0.76, 1))
        tube(F.m, "X_steel~v", a0 + f * 0.3 + np.array([0, 0, 0.16]), a1, 0.022, 8, (0.78, 0.78, 0.76, 1))
        side = np.array([-f[1], f[0], 0.0])
        bbox(F.m, "X_steel~v", a1 + f * 0.14 - np.array([0, 0, 0.02]), np.stack([side, f, [0, 0, 1.0]], 1), (0.07, 0.17, 0.035), 0.012, (0.82, 0.82, 0.8, 1))
        bbox(F.m, "W_lamp", a1 + f * 0.14 - np.array([0, 0, 0.06]), np.stack([side, f, [0, 0, 1.0]], 1), (0.055, 0.14, 0.006), 0.0, (0.95, 0.93, 0.88, 1))
        bbox(F.m, "X_steel~v", B + np.array([0, 0, 4.4]) + f * 0.17, np.stack([side, f, [0, 0, 1.0]], 1), (0.05, 0.03, 0.08), 0.006, (0.6, 0.6, 0.58, 1))   # 자동 점멸기 상자
        n += 1
    F.log["방범등"] = n
    # 울타리 판: 찻길에서 보이는 울타리 기둥 근처(구역 가운데쯤)
    band = unary_union([LineString([p[:2] for p in c["pts"]]).buffer(2.15) for c in F.LJ["rail_cl"]]).buffer(1.0).buffer(-1.0)
    edge = band.buffer(1.6).boundary.intersection(F.A.buffer(-6))
    best = None
    for L_ in getattr(edge, "geoms", [edge]):
        if L_.is_empty: continue
        for x in np.arange(0, L_.length, 1.0):
            q = np.array(L_.interpolate(x).coords[0])
            if F.cross.buffer(6).contains(Point(*q)): continue
            d = F.road.distance(Point(*q))
            if d > 1.5: continue
            sc = abs(q[0] - 178)
            if best is None or sc < best[0]: best = (sc, q)
    if best is None: return
    q = best[1]
    e = np.array(F.road.boundary.interpolate(F.road.boundary.project(Point(*q))).coords[0]); v = e - q; v /= np.linalg.norm(v) or 1
    side = np.array([-v[1], v[0], 0.0]); vv = np.r_[v, 0]; z = F.gz(*q)
    c = np.r_[q, z + 1.25] + vv * 0.05
    bbox(F.m, "X_plate~v", c, np.stack([side, vv, [0, 0, 1.0]], 1), (0.3, 0.006, 0.2), 0.003, (0.94, 0.94, 0.92, 1))
    F.signs.append(dict(text="線路内立入禁止", at=[float(c[0] + v[0] * 0.01), float(c[1] + v[1] * 0.01), float(c[2] + 0.07)], n=[float(v[0]), float(v[1]), 0.0], px=0.0009, size=120, col="#b01818", outline=0))
    F.signs.append(dict(text="危険ですから線路に入らないでください", at=[float(c[0] + v[0] * 0.01), float(c[1] + v[1] * 0.01), float(c[2] - 0.09)], n=[float(v[0]), float(v[1]), 0.0], px=0.00042, size=110, col="#202020", outline=0))
