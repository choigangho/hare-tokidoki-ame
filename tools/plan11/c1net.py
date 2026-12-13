"""C1 골목(LN144) 동선 v2 짓기(사용자 2026-12-13: "서로 연결되게", 한 길 + 작은 마당, 간접 터널길 T, 서쪽 계단 W, 뒤 골목 N, F 돌계단).

그림: /mnt/project-files/c1/plan/ln144_network_v2.png(평면·단면·간단 3D), 맥 docs/proposals/C1_tunnel_loop.png.
바닥 재질은 한 가지(콘크리트 W_kiso + 미끄럼 홈), 가파른 곳(12 % 넘음)은 콘크리트 단(≤0.18 m, 디딤 ≥0.26 m) + 코 돌띠.
몸통은 땅 밑까지(옆에서 뜨지 않게), 바깥이 높으면(0.35 m 넘음) 콘크리트 옹벽, 낮으면(0.6 m 넘음) 파이프 난간.

  prepare(F)  — F.walls() 전에: 길 자리 표·걷는 자리·옛 LN144/샛길 마감 끄기·벽 걸러 내기
  build(F)    — lanes10 뒤에: 바닥·계단·벽·난간·터널 덮개 + 땅 누름
"""
import math
import numpy as np
from shapely.geometry import Polygon, LineString, Point, box
from shapely.ops import unary_union
import c1edits as CE

# ------------------------------------------------------------------ 길 정의(설계 m, z)
ZP = 4.95                                   # 작은 마당(B·E·A 합류)
ZL = 7.05                                   # 층계참(B2386 2층 문)
ZT = CE.FLOOR1 + 0.17                       # T 터널길 바닥(B2386 1층 평지붕 7.80 위 판)

A_POLY = Polygon([(184.62, 72.2), (184.6, 74.1), (184.4, 74.9), (182.45, 78.15), (182.65, 78.55), (185.9, 78.65), (188.1, 73.5), (189.0, 72.4), (186.5, 71.3)])
A_AX = ((186.9, 71.9), (184.3, 78.6))       # 한 길 비탈 축(큰길 → 마당)
PLAZA = Polygon([(182.65, 78.55), (185.9, 78.65), (186.62, 79.0), (186.62, 80.95), (186.5, 82.85), (184.75, 82.85), (184.75, 81.0), (183.2, 80.95), (182.65, 80.6)])
LANDING = Polygon([(179.15, 82.78), (183.5, 82.78), (184.72, 83.2), (184.72, 83.55), (183.75, 83.55), (183.62, 85.0), (179.15, 84.5)])
W_LAND = Polygon([(171.35, 82.45), (172.78, 82.45), (172.78, 83.05), (172.32, 83.1), (172.12, 84.0), (171.35, 84.0)])
W_TOP = Polygon([(170.25, 86.85), (171.45, 86.85), (171.3, 88.2), (171.05, 88.95), (170.25, 88.6)])
YARD = Polygon([(184.75, 82.9), (186.5, 82.9), (186.5, 85.7), (184.75, 85.7)])           # B2390 앞마당(움푹한 곳)

# 선 길: (이름, [(x, y, z)…], 폭). z 는 꼭짓점 높이(사이는 직선), 가파르면 단으로.
ROUTES = [
    ("C2", [(172.85, 72.9, None), (173.7, 75.4, None), (174.55, 77.45, 4.4)], 1.2),             # C 샛길 끝 → B 통로
    ("B_up", [(181.5, 78.8, 4.4), (182.95, 79.1, ZP)], 1.1),                                   # B 통로 → 마당(3단)
    ("S", [(184.6, 80.35, ZP), (183.3, 83.15, ZL)], 1.3),                                        # 마당 → 층계참(12단)
    ("W1", [(172.55, 75.6, None), (172.25, 77.1, None), (171.98, 82.6, ZT)], 1.1),               # 서쪽 계단 아래(→ T 높이)
    ("W2", [(171.6, 83.95, ZT), (171.25, 85.3, None), (170.85, 86.95, 9.45)], 1.0),              # 서쪽 계단 위(→ 9.45)
    ("N", [(170.85, 88.4, 9.45), (173.5, 89.55, 9.5), (176.5, 90.5, 9.7), (179.2, 91.45, 9.95), (179.9, 92.3, 10.12)], 1.2),
    ("T_dn", [(178.75, 83.65, ZT), (180.35, 83.65, ZL)], 1.5),                                  # T 동쪽 끝 → 층계참(5단)
    ("D", [(184.2, 83.45, ZL), (184.25, 86.3, 8.67), (184.0, 88.0, 8.95), (183.62, 90.2, 9.6), (182.9, 91.35, 9.9), (181.0, 91.6, 10.0), (179.9, 92.3, 10.12)], 0.9),
    ("E_out", [(196.0, 80.95, 5.05), (198.5, 78.9, None)], 1.3),                                  # E 틈길 → 큰길 동쪽
    ("F", [(195.55, 81.45, 5.05), (195.55, 86.95, 8.6)], 1.0),                                   # F 돌계단(20단) → 동쪽 단
]
# 넓은 판(높이 함수)
def _zA(F):
    a, b = np.array(A_AX[0]), np.array(A_AX[1]); L = np.linalg.norm(b - a); u = (b - a) / L
    z0 = F.g(*a)
    return lambda x, y: z0 + (ZP - 0.02 - z0) * float(np.clip((np.array([x, y]) - a) @ u / L, 0, 1))


def _decks(F):
    return [("A", A_POLY, _zA(F)), ("P", PLAZA, lambda x, y: ZP), ("E", CE.E_POLY, lambda x, y: 5.05),
            ("L", LANDING, lambda x, y: ZL), ("T", CE.T_POLY, lambda x, y: ZT), ("WL", W_LAND, lambda x, y: ZT), ("WT", W_TOP, lambda x, y: 9.45)]


def _route_z(F, pts):
    P = []
    for x, y, z in pts:
        P.append((x, y, F.g(x, y) if z is None else z))
    return np.array(P, float)


def footprint(F):
    """모든 길 발자국(땅 누름·벽 거르기·소품 피하기)."""
    gs = [p for _, p, _ in _decks(F)]
    for _, pts, w in ROUTES:
        gs.append(LineString([p[:2] for p in pts]).buffer(w / 2, cap_style=2, join_style=2))
    return unary_union(gs)


def prepare(F):
    F.net_skip_edges = {"LN144"}
    F.net_skip_side = {"B2384", "B2390"}
    NET = footprint(F)
    F.net_clear = NET
    F.walk = F.walk.union(NET)
    # 길을 가로지르는 데이터 옹벽(walls_v11 runs) 걸러 냄
    keep = []
    for r in F.WV["runs"]:
        ln = LineString(r["line"]) if len(r["line"]) > 1 else None
        if ln is not None and (ln.intersection(NET.buffer(-0.15)).length > 0.4 or ln.intersection(NET.buffer(0.7)).length > 0.6 * ln.length): continue
        keep.append(r)
    F.log["동선 v2 지운 옛 벽"] = len(F.WV["runs"]) - len(keep)
    F.WV["runs"] = keep
    # 걷는 면 높이: 동선 v2 가 먼저
    zf = net_z_fn(F)
    old_f = F.f
    def f2(x, y):
        z = zf(x, y)
        return z if z is not None else old_f(x, y)
    F.f = f2


def net_z_fn(F):
    D = _decks(F)
    R = []
    for name, pts, w in ROUTES:
        P = _route_z(F, pts); ls = LineString(P[:, :2]); S = np.r_[0, np.cumsum(np.hypot(*np.diff(P[:, :2], axis=0).T))]
        R.append((ls.buffer(w / 2, cap_style=2), ls, S, P[:, 2]))
    def fn(x, y):
        q = Point(x, y)
        for name, g, zz in D:
            if g.contains(q): return float(zz(x, y))
        for g, ls, S, Z in R:
            if g.contains(q): return float(np.interp(ls.project(q), S, Z))
        return None
    return fn


# ------------------------------------------------------------------ 짓기
def _col(F, k, base=0.66):
    import make_finish as MF
    rg = F.Z.rng("net2", k); return MF.tint(rg, base, 0.025), rg


def _slab(F, poly, zfn, key, thick_to_ground=True):
    """판: 위 = zfn, 옆 = 땅 밑까지 띠. 0.5 m 격자로 쪼갠 볼록 조각을 hull 로(각 조각 위면이 거의 평면)."""
    from kit import hull
    col, rg = _col(F, key)
    minx, miny, maxx, maxy = poly.bounds
    n = 0
    for x0 in np.arange(minx, maxx, 0.6):
        for y0 in np.arange(miny, maxy, 0.6):
            c = poly.intersection(box(x0, y0, x0 + 0.6, y0 + 0.6))
            for q in getattr(c, "geoms", [c]):
                if q.geom_type != "Polygon" or q.area < 0.004: continue
                ring = np.asarray(q.convex_hull.exterior.coords)[:-1]
                if len(ring) < 3: continue
                tops = [zfn(*p) for p in ring]
                gb = min(min(F.gz(*p) for p in ring), min(tops)) - 0.3 if thick_to_ground else min(tops) - 0.18
                hull(F.m, "W_kiso~v", [np.r_[p, t] for p, t in zip(ring, tops)] + [np.r_[p, gb] for p in ring], col)
                n += 1
    return n


def _steps(F, P, w, key):
    """선 길: 0.2 m 마다 기울기 → 12 % 넘는 구간은 단, 아니면 비탈 판. 돌려줌 (판 수, 단 수, 코 선 점들)."""
    from kit import bbox, frame, Line
    import make_finish as MF
    col, rg = _col(F, key)
    ls = LineString(P[:, :2]); S = np.r_[0, np.cumsum(np.hypot(*np.diff(P[:, :2], axis=0).T))]; L = S[-1]
    ts = np.linspace(0, L, max(2, int(L / 0.1) + 1)); zs = np.interp(ts, S, P[:, 2])
    gr = np.abs(np.gradient(zs, ts))
    steep = gr > 0.12
    ns = nsl = 0; rail = []
    i = 0
    while i < len(ts) - 1:
        j = i
        while j + 1 < len(ts) - 1 and steep[j + 1] == steep[i]: j += 1
        ta, tb = ts[i], ts[j + 1]
        za, zb = float(np.interp(ta, S, P[:, 2])), float(np.interp(tb, S, P[:, 2]))
        if steep[i] and abs(zb - za) > 0.12:
            n = max(1, int(math.ceil(abs(zb - za) / 0.18)))
            tr = (tb - ta) / n
            for q in range(n):
                xa, xb = ta + q * tr, ta + (q + 1) * tr
                zt = za + (zb - za) * (q + 1) / n if zb > za else za + (zb - za) * q / n      # 오르는 쪽 단 윗면
                pa = np.array(ls.interpolate(xa).coords[0]); pb = np.array(ls.interpolate(xb).coords[0])
                Ln = Line(np.c_[[pa, pb], [zt, zt]])
                if Ln.L < 0.05: continue
                gzv = min(F.gz(*Ln.at(Ln.L / 2)[:2]), F.gz(*pa), F.gz(*pb), zt - 0.3) - 0.3
                c = Ln.uv(Ln.L / 2, 0.0, (zt + gzv) / 2)
                bbox(F.m, "W_kiso~v", c, frame(Ln.tan(Ln.L / 2)), (Ln.L / 2 + 0.05, w / 2, (zt - gzv) / 2), 0.012, col)
                # 코 돌띠(단 앞 끝, 윗면 위)
                d_ = (pb - pa) / (np.linalg.norm(pb - pa) or 1)
                nose, uph = (pa, d_) if zb > za else (pb, -d_)
                nv = np.array([-uph[1], uph[0]])
                F._nosings(nose - nv * (w / 2 - 0.03), nose + nv * (w / 2 - 0.03), zt, uph, w)
                rail.append((xa, zt)); rail.append((xb, zt))
                ns += 1
        else:
            for x0 in np.arange(ta, tb, 0.5):
                x1 = min(x0 + 0.5, tb)
                if x1 - x0 < 0.03: continue
                pa = np.array(ls.interpolate(x0).coords[0]); pb = np.array(ls.interpolate(x1).coords[0])
                z0, z1 = float(np.interp(x0, S, P[:, 2])), float(np.interp(x1, S, P[:, 2]))
                t = (pb - pa) / (np.linalg.norm(pb - pa) or 1); nv = np.array([-t[1], t[0]]) * (w / 2)
                ring = [pa - nv - t * 0.02, pa + nv - t * 0.02, pb + nv + t * 0.02, pb - nv + t * 0.02]
                tops = [z0, z0, z1, z1]
                gb = min(min(F.gz(*p) for p in ring), min(tops)) - 0.3
                from kit import hull
                hull(F.m, "W_kiso~v", [np.r_[p, z] for p, z in zip(ring, tops)] + [np.r_[p, gb] for p in ring], col)
                rail.append((x0, z0)); rail.append((x1, z1))
                nsl += 1
        i = j + 1
    return nsl, ns, (ls, sorted(rail))


def _wall_run(F, run, col):
    """연속 옹벽: run = [(가장자리 점 e(2), 바깥 방향 nv(2), 길 높이 zin, 바깥 땅 zo)…] → 이어진 판(윗면은 매끈하게 기움, 톱니 없음)."""
    from kit import hull
    if len(run) < 2: return 0
    E = np.array([r[0] for r in run]); NV = np.array([r[1] for r in run]); Zi = np.array([r[2] for r in run]); Zo = np.array([r[3] for r in run])
    top = np.minimum(Zo + 0.05, Zi + 3.5)
    if len(top) >= 3:
        k = np.ones(3) / 3; tp = np.convolve(np.r_[top[0], top, top[-1]], k, "valid"); top = np.maximum(tp, Zi + 0.4)
    n = 0
    for j in range(len(E) - 1):
        a, b = E[j], E[j + 1]
        na = NV[j]; nb = NV[j + 1]
        pts = []
        for p_, nv_, zt, zi in ((a, na, top[j], Zi[j]), (b, nb, top[j + 1], Zi[j + 1])):
            for o in (0.0, 0.16):
                q = p_ + nv_ * o
                pts += [np.r_[q, zt], np.r_[q, zi - 0.35]]
        hull(F.m, "W_kiso~v", pts, col); n += 1
    # 갓(위 끝 덮개 띠)
    for j in range(len(E) - 1):
        a, b = E[j], E[j + 1]; na = NV[j]; nb = NV[j + 1]
        pts = []
        for p_, nv_, zt in ((a, na, top[j]), (b, nb, top[j + 1])):
            for o in (-0.02, 0.18):
                q = p_ + nv_ * o; pts += [np.r_[q, zt], np.r_[q, zt + 0.04]]
        hull(F.m, "W_kiso~v", pts, (0.6, 0.6, 0.58, 1))
    return n


def _edges(F, poly, zfn, key, skip=None):
    """길 가장자리: 바깥 땅이 0.35 m 넘게 높으면 콘크리트 옹벽(길 쪽 면), 0.6 m 넘게 낮으면 파이프 난간. 집 벽·다른 길 붙은 곳은 그냥 둠."""
    from kit import bbox, frame
    col, rg = _col(F, "edge" + key, 0.6)
    ring = poly.exterior; L = ring.length; ccw = ring.is_ccw
    nw = 0; rails = []; run = []; wrun = []
    other = F.net_clear.difference(poly.buffer(0.02))
    def flush():
        nonlocal nw
        if len(run) > 1: rails.append(list(run))
        run.clear()
        nw += _wall_run(F, wrun, col); wrun.clear()
    for t in np.arange(0, L, 0.4):
        a = np.array(ring.interpolate(t).coords[0]); b = np.array(ring.interpolate(min(t + 0.4, L)).coords[0])
        tv = b - a; ln = np.linalg.norm(tv)
        if ln < 0.05: flush(); continue
        tv /= ln; nout = np.array([tv[1], -tv[0]]) if ccw else np.array([-tv[1], tv[0]])
        m = (a + b) / 2; q = Point(*(m + nout * 0.35))
        if F.HU.buffer(0.15).contains(q) or other.contains(q) or (skip is not None and skip.contains(Point(*m))) or not F.A.buffer(-0.1).contains(Point(*m)):
            flush(); continue
        zin = zfn(*m)
        zo = F.f(*q.coords[0]); zo = F.gz(*q.coords[0]) if zo is None else zo
        if zo - zin > 0.35:
            if len(run) > 1: rails.append(list(run))
            run.clear()
            wrun.append((a, nout, zin, zo))
        elif zin - zo > 0.6:
            if wrun: nw += _wall_run(F, wrun + [(b, nout, zin, wrun[-1][3])], col); wrun.clear()
            p = m - nout * 0.1; run.append([p[0], p[1], zin + 0.02])
        else:
            if wrun: wrun.append((a, nout, zin, wrun[-1][3]))
            flush()
    flush()
    for r in rails:
        F._rail_line(r, h=1.0, gap=1.5)
    return nw, len(rails)


def _route_rails(F, P, w, key):
    """선 길 양옆: 바깥이 0.6 m 넘게 낮으면 손잡이(계단 코 높이 따라), 높으면 옹벽."""
    from kit import bbox, frame
    col, rg = _col(F, "redge" + key, 0.6)
    ls = LineString(P[:, :2]); S = np.r_[0, np.cumsum(np.hypot(*np.diff(P[:, :2], axis=0).T))]; L = S[-1]
    other = F.net_clear.difference(ls.buffer(w / 2 + 0.02, cap_style=2))
    nw = nr = 0
    for sd in (1, -1):
        run = []; wrun = []
        def flush():
            nonlocal nr, nw
            if len(run) > 1: F._rail_line(list(run), h=0.9, gap=1.4); nr += 1
            run.clear()
            nw += _wall_run(F, wrun, col); wrun.clear()
        for t in np.arange(0.15, L - 0.15, 0.35):
            p = np.array(ls.interpolate(t).coords[0]); q0, q1 = ls.interpolate(max(t - 0.2, 0)), ls.interpolate(min(t + 0.2, L))
            tv = np.array([q1.x - q0.x, q1.y - q0.y]); tv /= np.linalg.norm(tv) or 1; nv = np.array([-tv[1], tv[0]]) * sd
            zin = float(np.interp(t, S, P[:, 2]))
            e = p + nv * (w / 2); q = Point(*(e + nv * 0.35))
            if F.HU.buffer(0.15).contains(q) or other.contains(q) or not F.A.buffer(-0.1).contains(Point(*p)): flush(); continue
            zo = F.f(*q.coords[0]); zo = F.gz(*q.coords[0]) if zo is None else zo
            if zo - zin > 0.35:
                if len(run) > 1: F._rail_line(list(run), h=0.9, gap=1.4); nr += 1
                run.clear(); wrun.append((e, nv, zin, zo))
            elif zin - zo > 0.6:
                if wrun: nw += _wall_run(F, wrun, col); wrun.clear()
                r = e - nv * 0.12; run.append([r[0], r[1], zin + 0.02])
            else: flush()
        flush()
    return nw, nr


def _canopy(F):
    """T 터널길 덮개: B2386 2층 북벽에서 B2385 쪽으로 기운 골함석 지붕(下屋 庇) + 받침 — 일부러 만든 굴이 아니라 집 사이가 덮여 터널처럼 된 길."""
    from kit import bbox, frame, tube
    import make_finish as MF
    col, rg = _col(F, "canopy", 0.5)
    x0, x1 = 172.8, 179.1
    n = 0
    from kit import hull
    for x in np.arange(x0, x1, 0.9):
        xa, xb = x, min(x + 0.92, x1)
        yn = lambda xx: 83.05 + (xx - 172.75) * (84.8 - 83.1) / (179.15 - 172.75) - 0.05     # B2385 벽 쪽 끝
        zs, zn = ZT + 2.35, ZT + 2.05
        P = [(xa, 81.65, zs), (xb, 81.65, zs), (xb, yn(xb), zn), (xa, yn(xa), zn)]
        hull(F.m, "X_steel~v", [np.array(p) for p in P] + [np.array(p) - np.array([0, 0, 0.03]) for p in P], (0.42, 0.36, 0.3, 1))
        n += 1
    for x in np.arange(x0 + 0.5, x1, 1.8):                                   # 받침 각재(2층 벽에서 내민 까치발)
        tube(F.m, "X_steel~v", np.array([x, 81.72, ZT + 1.75]), np.array([x, 82.5, ZT + 2.28]), 0.025, 6, (0.3, 0.28, 0.26, 1))
    return n


def build(F):
    import kit
    log = {}
    zfn = net_z_fn(F)
    D = _decks(F)
    HU = F.HU
    nd = 0
    for name, poly, z in D:
        g = poly if name == "T" else poly.difference(HU.buffer(0.02))
        g = g.intersection(F.A.buffer(-0.05))
        for q in getattr(g, "geoms", [g]):
            if q.geom_type != "Polygon" or q.area < 0.05: continue
            nd += _slab(F, q, z, "deck" + name, thick_to_ground=(name != "T"))
            e = _edges(F, q, z, name)
            log.setdefault("가장자리 벽·난간", [0, 0]); log["가장자리 벽·난간"][0] += e[0]; log["가장자리 벽·난간"][1] += e[1]
    log["판 조각"] = nd
    nsl = nst = 0
    for name, pts, w in ROUTES:
        P = _route_z(F, pts)
        a, b, (ls, rail) = _steps(F, P, w, "r" + name); nsl += a; nst += b
        e = _route_rails(F, P, w, name)
        log.setdefault("길 옆 벽·난간", [0, 0]); log["길 옆 벽·난간"][0] += e[0]; log["길 옆 벽·난간"][1] += e[1]
    log["비탈 판"] = nsl; log["계단 단"] = nst
    log["터널 덮개"] = _canopy(F)
    # 땅·옛 길 누름: 발자국 안 정점을 동선 면 − 0.06 아래로(T 는 지붕 위라 빼고)
    from shapely import contains_xy
    NETg = F.net_clear.difference(CE.T_POLY.buffer(0.05))
    def fn(V):
        out = np.full(len(V), np.nan)
        m = contains_xy(NETg, V[:, 0], V[:, 1])
        for i in np.where(m)[0]:
            z = zfn(V[i, 0], V[i, 1])
            if z is not None: out[i] = z - 0.06
        return out
    n = 0
    import os
    for fn_ in ("SM_Terrain.glb", "SM_Paths.glb"):
        n += kit.clamp_glb(os.path.join(F.mesh_dir, fn_), fn)
    log["땅 누름 정점"] = n
    # 발자국 위로 걸쳐 지나가는 큰 땅 삼각형(정점은 밖이라 안 눌림) → 지움. 가장자리는 옹벽·판 옆면이 가림
    from shapely import prepared
    Zp = prepared.prep(NETg.buffer(0.1))
    def drop(V, idx, mname):
        T3 = V[idx]; c = T3.mean(1); out = np.zeros(len(idx), bool)
        for i in range(len(idx)):
            if not Zp.contains(Point(c[i, 0], c[i, 1])): continue
            z = zfn(c[i, 0], c[i, 1])
            if z is not None and T3[i, :, 2].max() > z - 0.03: out[i] = True
        return out
    nc = 0
    for fn_ in ("SM_Terrain.glb", "SM_Paths.glb"):
        nc += kit.cut_glb(os.path.join(F.mesh_dir, fn_), drop, tri=True)
    log["길 위 땅 삼각형 지움"] = nc
    F.log["동선 v2"] = log
