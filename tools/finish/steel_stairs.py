"""바깥 철골 계단(鉄骨外階段) — 사용자 2026-12-09 "철계단 같은 것도 있으면 좋을라나" → ㄱㄱ.

세 종류(모두 걷는 길 밖, 집 벽에 붙임. 길 통로에 조금이라도 걸리면 그 벽은 버림):
  apart  坂の上アパート(T2): 1층 → 2·3층 바깥 복도(外廊下, 난간 + 鋼板 바닥) + 곧은 계단 두 단(엇갈려 겹침)
  house  2층 셋집(貸家) 바깥 계단 3~4 채: 벽 따라 곧은 계단 + 2층 문 앞 층계참 + 철문 + 작은 차양
  fire   개울 가 3층 건물 비상계단(非常階段): 꺾어 오르는 두 단 + 층마다 층계참, 촘촘한 난간살, 녹 많이

자리 고르기(결정적):
  집 다각형 변마다 바깥쪽 1.1 m 띠를 0.25 m 간격으로 찍어 → 다른 집 속·걷는 길 통로(폭/2 + 0.45 m) 안이면 탈락,
  땅이 계단 밑면보다 높아지는 곳도 탈락. 남은 변 중 걷는 길에서 1.2~9 m(보이는 자리)에 있는 것을 점수순.
결과: FMesh(make_finish 가 SM_Finish_STEEL.glb 로 씀) + 표(자리·종류, 로그·문서용).
"""
import math
import hashlib
import numpy as np
from kit import FMesh, bbox, hull, frame, tube

RUN, RISE_MAX = 0.24, 0.205          # 디딤 깊이, 단 높이 최대(일본 공동주택 바깥 계단 ≈ 20 cm)
W_ST = 0.85                          # 계단 폭(유효)
GAP = 0.06                           # 벽과 계단 사이
FH = 2.8                             # 층 높이


def level(b, j):
    """j 층 바닥 높이(j=1 → 2층). 마을 집(LOT)은 make_houses 와 같게(기초 0.45 + 층 2.8), 특수 건물은 높이를 층수로 나눔."""
    if b.get("src") == "LOT": return float(b["z0"]) + 0.45 + 2.8 * j
    return float(b["z0"]) + (float(b["top"]) - float(b["z0"])) / max(1, int(b.get("floors", 1))) * j


def _rng(*k):
    h = hashlib.md5("|".join(map(str, ("steel",) + k)).encode()).digest()
    return np.random.default_rng(int.from_bytes(h[:4], "little"))


def _seg_d(q, A):
    """점 q 에서 꺾은선 A(평면) 까지 거리."""
    best = 1e9
    for a, b in zip(A[:-1], A[1:]):
        ab = b - a; t = np.clip(np.dot(q - a, ab) / max(np.dot(ab, ab), 1e-9), 0, 1)
        best = min(best, float(np.linalg.norm(a + ab * t - q)))
    return best


class Site:
    """빈자리 판정(shapely prepared): 걷는 길 통로(폭/2 + pad) 합, 집마다 다각형."""
    def __init__(s, W, gnd, in_poly, pad=0.45):
        from shapely.geometry import LineString, Polygon
        from shapely.ops import unary_union
        from shapely.prepared import prep
        s.W, s.g = W, gnd
        walk, vis = [], []
        for P in W["paths"]:
            if P["kind"] in ("indoor",): continue
            A = [tuple(q[:2]) for q in P["pts"]]
            if len(A) < 2: continue
            walk.append(LineString(A).buffer(P.get("w", 1.5) / 2 + pad))
            if P["kind"] not in ("shortcut", "tunnel", "ustair"): vis.append(LineString(A))
        s.walk = prep(unary_union(walk)); s.vis = unary_union(vis)
        s.bp = {b["id"]: Polygon([tuple(q) for q in b["poly"]]).buffer(0.05) for b in W["buildings"]}
        s.ball = unary_union(list(s.bp.values()))
        s._P = __import__("shapely.geometry", fromlist=["Point"]).Point

    def path_clear(s, q, pad=0.45):
        return not s.walk.contains(s._P(float(q[0]), float(q[1])))

    def near_walk(s, q):
        return float(s.vis.distance(s._P(float(q[0]), float(q[1]))))

    def in_other(s, q, bid):
        pt = s._P(float(q[0]), float(q[1]))
        if not s.ball.contains(pt): return False
        return any(i != bid and P.contains(pt) for i, P in s.bp.items())


def _edges(b):
    P = np.asarray(b["poly"], float); c = P.mean(0)
    out = []
    for k in range(len(P)):
        a, bb = P[k], P[(k + 1) % len(P)]
        t = bb - a; L = float(np.linalg.norm(t))
        if L < 1e-3: continue
        t /= L; n = np.array([-t[1], t[0]])
        if np.dot((a + bb) / 2 - c, n) < 0: n = -n
        out.append((k, a, bb, t, n, L))
    return out


OBST_GLB = []          # make_finish 가 채움: 머리 위 검사에 쓸 집·건물 glb(SM_Houses·SM_Buildings)
_OB = {}


def _obst():
    """집·건물 삼각형(설계 좌표) 배열 + 1 m 칸 색인. 없으면 None. (rtree 없이 numpy 로)"""
    if "r" in _OB: return _OB["r"]
    import trimesh
    T_ = []
    for f in OBST_GLB:
        try:
            sc = trimesh.load(f, force="scene")
        except Exception:
            continue
        for node in sc.graph.nodes_geometry:
            T, g = sc.graph[node]; mm = sc.geometry[g]
            if not hasattr(mm, "faces"): continue
            V = trimesh.transform_points(mm.vertices, T); V = np.c_[V[:, 0], -V[:, 2], V[:, 1]]
            T_.append(V[mm.faces])
    if not T_: _OB["r"] = None; return None
    TR = np.concatenate(T_)
    lo = np.floor(TR[:, :, :2].min(1)).astype(int); hi = np.floor(TR[:, :, :2].max(1)).astype(int)
    cell = {}
    for i in np.where(((hi - lo) <= 6).all(1))[0]:
        for x in range(lo[i, 0], hi[i, 0] + 1):
            for y in range(lo[i, 1], hi[i, 1] + 1): cell.setdefault((x, y), []).append(i)
    _OB["r"] = (TR, {k: np.array(v) for k, v in cell.items()})
    return _OB["r"]


def _hit_up(o, clear):
    """점 o(설계 x,y,z) 위로 clear m 안에 삼각형이 있나."""
    TR, cell = _OB["r"]
    ids = cell.get((int(np.floor(o[0])), int(np.floor(o[1]))))
    if ids is None: return False
    T = TR[ids]; a, b, c = T[:, 0], T[:, 1], T[:, 2]
    v0 = c[:, :2] - a[:, :2]; v1 = b[:, :2] - a[:, :2]; v2 = o[None, :2] - a[:, :2]
    d00 = (v0 * v0).sum(1); d01 = (v0 * v1).sum(1); d11 = (v1 * v1).sum(1); d02 = (v0 * v2).sum(1); d12 = (v1 * v2).sum(1)
    den = d00 * d11 - d01 * d01; ok = np.abs(den) > 1e-12
    den = np.where(ok, den, 1.0)
    u = (d11 * d02 - d01 * d12) / den; v = (d00 * d12 - d01 * d02) / den
    inside = ok & (u >= 0) & (v >= 0) & (u + v <= 1)
    if not inside.any(): return False
    z = a[:, 2] + u * (c[:, 2] - a[:, 2]) + v * (b[:, 2] - a[:, 2])
    return bool((inside & (z > o[2]) & (z < o[2] + clear)).any())


def head_clear(p0, tt, n, need, z0, z1, vs=(0.15, 0.45, 0.75), clear=2.05):
    """계단 디딤 위 머리 높이(clear m) 안에 집·건물(차양·처마·실외기 등)이 없는지(사용자 2026-12-10 "올라가는 사람 머리에 닿을 듯")."""
    if _obst() is None: return True
    for u in np.arange(0.0, need + 1e-6, 0.24):
        z = z0 + (z1 - z0) * min(1.0, u / max(need - 1.0, 0.5))
        for v in vs:
            q = p0 + tt * u + n * v
            if _hit_up(np.array([q[0], q[1], z + 0.05]), clear): return False
    return True


def _try_edge(site, b, e, need, z_lo, z_hi, sense, vmax=1.15, pre=0.0):
    """변 e 에서 길이 need 짜리 띠(벽 바깥 0~1.1 m)가 비었는지. sense=+1 이면 a→b 로 오름. 비면 (시작점, 방향 t, 바깥 n, 땅높이)."""
    k, a, bb, t, n, L = e
    if L < need + pre + 0.4: return None
    best = None
    vs = list(np.arange(0.12, vmax + 1e-6, 0.4)) + [vmax]
    for off in np.arange(0.2 + pre, L - need - 0.2 + 1e-6, 0.25):
        p0 = a + t * off if sense > 0 else bb - t * off
        tt = t if sense > 0 else -t
        ok = True
        zf = site.g(*(p0 + n * 0.5))
        for u in np.arange(-pre, need + 1e-6, 0.25):
            for v in vs:
                q = p0 + tt * u + n * v
                if site.in_other(q, b["id"]) or not site.path_clear(q): ok = False; break
                zg = site.g(*q)
                zu = zf + (z_hi - zf) * min(1.0, max(u, 0.0) / max(need - 1.0, 0.5)) - 0.25   # 계단 밑면(대략)
                if zg > max(zu, zf + 0.15) or zg < zf - 1.6: ok = False; break
            if not ok: break
        if ok and z_lo - 0.6 <= zf <= z_lo + 1.0 and head_clear(p0, tt, n, need, zf, z_hi):
            best = (p0, tt, n, zf); break
    return best


def _flight(m, p0, t, n, z0, z1, rg, paint, rust_amt, rail_out=True, rail_in=False, width=W_ST, off=GAP):
    """곧은 계단 한 단: 벽에서 off 떨어져 폭 width, p0(평면) 에서 t 방향으로 z0 → z1. 돌려줌: 끝 평면점."""
    H = z1 - z0; nst = max(2, int(math.ceil(H / RISE_MAX))); rise = H / nst
    run_len = (nst - 1) * RUN
    upv = np.array([0, 0, 1.0])
    t3 = np.r_[t, 0.0]; n3 = np.r_[n, 0.0]
    def col(base, k=0.0):
        r = rg.random() * rust_amt
        rc = np.array([0.36, 0.22, 0.14])
        c = np.array(base) * (1 - r) + rc * r
        return (c[0], c[1], c[2], 1.0)
    # 옆판(ささら, 鋼板 9 mm × 높이 0.2)
    for v in (off + 0.02, off + width - 0.02):
        a = np.r_[p0 + n * v, z0 - 0.02]; b = np.r_[p0 + t * run_len + n * v, z1 - 0.02]
        d = b - a; L = np.linalg.norm(d); f = d / L
        u2 = np.cross(n3, f); u2 /= np.linalg.norm(u2)
        if u2[2] < 0: u2 = -u2
        C = [(a + b) / 2 + f * su * (L / 2 + 0.12) + u2 * sv * 0.1 + n3 * sw * 0.006 for su in (-1, 1) for sv in (-1, 1) for sw in (-1, 1)]
        hull(m, "X_steel~v", np.array(C), col(paint), None)
    # 디딤판(縞鋼板 + 앞 코 꺾음): 단마다
    for j in range(nst - 1):
        z = z0 + rise * (j + 1)
        c = p0 + t * (RUN * j + RUN / 2) + n * (off + width / 2)
        bbox(m, "X_steel~v", np.r_[c, z - 0.02], frame(t), (RUN / 2 + 0.005, width / 2 - 0.025, 0.02), 0.003, col((0.33, 0.33, 0.34)))
        bbox(m, "X_steel~v", np.r_[c - t * (RUN / 2 - 0.01), z - 0.05], frame(t), (0.012, width / 2 - 0.025, 0.04), 0.002, col(paint))
    # 손잡이(바깥, 필요하면 벽 쪽도): 기둥 1.2 m 마다 + 윗봉 + 중간봉
    sides = ([off + width + 0.03] if rail_out else []) + ([off - 0.0] if rail_in else [])
    for v in sides:
        if v <= off: continue
        L = run_len; npst = max(2, int(math.ceil(L / 1.2)) + 1)
        for i in range(npst):
            u = L * i / (npst - 1); z = z0 + (H - rise) * (u / max(L, 1e-6)) + rise
            q = p0 + t * u + n * v
            tube(m, "X_steel~v", np.r_[q, z - 0.25], np.r_[q, z + 0.85], 0.02, 6, col(paint))
        A = np.r_[p0 + n * v, z0 + rise + 0.85]; B = np.r_[p0 + t * L + n * v, z1 + 0.85]
        tube(m, "X_steel~v", A, B, 0.022, 8, col(paint))
        tube(m, "X_steel~v", A - np.array([0, 0, 0.45]), B - np.array([0, 0, 0.45]), 0.012, 6, col(paint))
    return p0 + t * run_len, nst


def _landing(m, c, t, n, z, dl, dw, rg, paint, rust_amt, rail_sides=("out", "end"), off=GAP, posts=True, gnd=None):
    """층계참·복도 바닥(鋼板) + 테두리 + 난간(세로살) + 기둥(땅까지). c = 벽 쪽 시작점(평면), t 방향 dl, 벽에서 dw."""
    def col(base):
        r = rg.random() * rust_amt
        cc = np.array(base) * (1 - r) + np.array([0.36, 0.22, 0.14]) * r
        return (cc[0], cc[1], cc[2], 1.0)
    ctr = c + t * dl / 2 + n * (off + dw / 2)
    bbox(m, "X_steel~v", np.r_[ctr, z - 0.025], frame(t), (dl / 2, dw / 2, 0.025), 0.003, col((0.34, 0.34, 0.35)))
    for sv in (-1, 1):                                          # 테두리 보(채널)
        q = ctr + n * sv * dw / 2
        bbox(m, "X_steel~v", np.r_[q, z - 0.1], frame(t), (dl / 2, 0.03, 0.075), 0.003, col(paint))
    if posts:
        for (u, v) in ((0.05, off + dw - 0.05), (dl - 0.05, off + dw - 0.05)):
            q = c + t * u + n * v
            zg = gnd(*q) if gnd else z - 3
            if z - zg > 0.3:
                hw_ = 0.05 if z - zg < 3.5 else 0.075                    # 높은 기둥은 굵게(H형강 느낌)
                bbox(m, "X_steel~v", np.r_[q, (z - 0.1 + zg - 0.15) / 2], frame(t), (hw_, hw_, (z - 0.1 - zg + 0.15) / 2), 0.004, col(paint))
                if z - zg > 3.5:                                         # 가운데 높이에 벽까지 잇는 보(흔들림 막이)
                    zm_ = (z + zg) / 2; qw = c + t * u + n * 0.02
                    bbox(m, "X_steel~v", np.r_[(q + qw) / 2, zm_], frame(n), (float(np.linalg.norm(q - qw)) / 2, 0.04, 0.06), 0.003, col(paint))
                bbox(m, "X_steel~v", np.r_[q, zg + 0.04], frame(t), (0.15, 0.15, 0.06), 0.01, (0.48, 0.47, 0.45, 1.0))   # 기초
    # 난간: 바깥 변(벽과 나란한) + 끝 변
    segs = []
    if "out" in rail_sides: segs.append((c + n * (off + dw), c + t * dl + n * (off + dw)))
    if "end" in rail_sides: segs.append((c + t * dl + n * off, c + t * dl + n * (off + dw)))
    if "start" in rail_sides: segs.append((c + n * off, c + n * (off + dw)))
    for A, B in segs:
        L = float(np.linalg.norm(B - A))
        if L < 0.1: continue
        tube(m, "X_steel~v", np.r_[A, z + 1.1], np.r_[B, z + 1.1], 0.024, 8, col(paint))
        tube(m, "X_steel~v", np.r_[A, z + 0.08], np.r_[B, z + 0.08], 0.012, 6, col(paint))
        nb = max(2, int(L / 0.11))
        for i in range(nb + 1):
            q = A + (B - A) * i / nb
            tube(m, "X_steel~v", np.r_[q, z + 0.06], np.r_[q, z + 1.1], 0.008, 4, col(paint))


def _door(m, c, t, n, z, rg, wood=False):
    """벽에 붙은 철문(0.8 × 1.9) + 문틀 + 작은 차양(庇)."""
    col = (0.38, 0.36, 0.33, 1) if not wood else (0.36, 0.28, 0.2, 1)
    bbox(m, "X_steel~v", np.r_[c + n * 0.02, z + 0.95], frame(t), (0.42, 0.03, 0.98), 0.004, (0.25, 0.25, 0.25, 1))
    bbox(m, "X_steel~v", np.r_[c + n * 0.04, z + 0.95], frame(t), (0.38, 0.02, 0.94), 0.004, col)
    bbox(m, "X_steel~v", np.r_[c + n * 0.065 + t * 0.28, z + 0.95], frame(t), (0.012, 0.012, 0.06), 0.003, (0.6, 0.6, 0.6, 1))   # 손잡이
    bbox(m, "X_steel~v", np.r_[c + n * 0.35, z + 2.12], frame(t), (0.6, 0.33, 0.02), 0.004, (0.55, 0.55, 0.53, 1))           # 차양


def build(W, gnd, in_poly, log=print):
    global_gnd = gnd
    m = FMesh(); site = Site(W, gnd, in_poly); placed = []
    B = {b["id"]: b for b in W["buildings"]}

    # ---- 1) 坂の上アパート(T2): 긴 변 하나에 外廊下(벽에서 1 m, 땅보다 1.8 m 넘게 높은 층마다) + 그 바깥에 계단
    #         층이 둘이면 꺾어 오르는 두 단(나란히), 하나면 곧은 한 단. 비탈 집이라 변마다 땅 높이가 다름
    b = None   # 2026-12-10 실내 스레드: T2 = 실내 階段室型(동쪽 계단실) → 바깥 外廊下·계단 안 만듦
    if b:
        rg = _rng("T2"); paint = (0.6, 0.58, 0.5)
        o1 = 1.08; o2 = o1 + W_ST + 0.08                     # 안쪽 단, 바깥 단
        for e in sorted(_edges(b), key=lambda e: -e[5]):
            k_, a_, bb_, tt, n, L = e
            zm = gnd(*((a_ + bb_) / 2 + n * 1.0))
            levels = [level(b, j) for j in range(1, b.get("floors", 3)) if level(b, j) >= zm + 1.8]
            if not levels: continue
            us = np.arange(0.2, L - 0.2 + 1e-6, 0.3)               # 복도: 변에서 비어 있는 가장 긴 토막(4 m 이상)
            ok_ = [site.path_clear(a_ + tt * u + n * v) and not site.in_other(a_ + tt * u + n * v, "T2") for u in us for v in (0.5, 1.0)]
            ok_ = [ok_[2 * i] and ok_[2 * i + 1] for i in range(len(us))]
            best_, cur = (0, -1, -1), None
            for i, f_ in enumerate(ok_ + [False]):
                if f_ and cur is None: cur = i
                if not f_ and cur is not None:
                    if i - cur > best_[0]: best_ = (i - cur, cur, i - 1)
                    cur = None
            if best_[0] * 0.3 < 4.0: continue
            cstart = a_ + tt * us[best_[1]]; dl = float(us[best_[2]] - us[best_[1]])
            nst = int(math.ceil((levels[0] - zm) / RISE_MAX)); run = (nst - 1) * RUN
            two = len(levels) > 1
            hit = None
            for sense in (1, -1):
                hit = _try_edge(site, b, e, run + 1.0, zm, levels[0], sense, vmax=(o2 if two else o1) + W_ST + 0.1, pre=1.0 if two else 0.0)
                if hit: break
            if not hit: continue
            p0, t, n, zf = hit
            for zc in levels:
                _landing(m, cstart, tt, n, zc, dl, 1.0, rg, paint, 0.25, ("out", "end", "start"), gnd=gnd)
                for j in range(3):                               # 집 문 3개
                    _door(m, cstart + tt * (dl * (j + 0.5) / 3), tt, n, zc, rg)
            e1, _ = _flight(m, p0, t, n, zf, levels[0], rg, paint, 0.3, off=o1, rail_out=not two)
            _landing(m, e1, t, n, levels[0], 1.0, (o2 if two else o1) + W_ST - 1.0, rg, paint, 0.3, ("out", "end"), off=1.0, gnd=gnd)
            if two:
                e2, _ = _flight(m, e1, -t, n, levels[0], levels[1], rg, paint, 0.3, off=o2)
                _landing(m, e2 - t * 1.0, t, n, levels[1], 1.0, o2 + W_ST - 1.0, rg, paint, 0.3, ("out", "start"), off=1.0, gnd=gnd)
            placed.append(("apart", "T2", [round(float(x), 1) for x in p0], round(float(zf), 2)))
            break

    # ---- 2) 2층 셋집 바깥 계단: +17·+22 띠 집 중 보이는 자리 4채
    cands = []
    for b in W["buildings"]:
        if b["id"] == "T2" or b.get("floors", 1) < 2 or not b.get("role"): continue
        if b.get("src") != "LOT" or not b.get("play"): continue               # 지어지는 집만(플레이 범위 밖 LOT 는 안 지음)
        Pq = np.asarray(b["poly"], float)
        if len(Pq) != 4 or min(np.linalg.norm(Pq[1] - Pq[0]), np.linalg.norm(Pq[2] - Pq[1])) < 3.2: continue   # 작은 집은 1층으로 지어짐
        if not any(k in b["role"] for k in ("band17", "band22", "hang22", "長屋", "band12", "hang17")): continue
        for sense in (1, -1):
            for e in _edges(b):
                z2 = level(b, 1)
                zg_ = gnd(*((e[1] + e[2]) / 2 + e[4] * 0.6))
                H = z2 - zg_; nst = int(math.ceil(max(H, 1.0) / RISE_MAX)); run = (nst - 1) * RUN
                if not (2.0 <= H <= 3.8): continue
                hit = _try_edge(site, b, e, run + 1.0, zg_, z2, sense, vmax=W_ST + 0.15)
                if not hit: continue
                p0, t, n, zf = hit
                mid = p0 + t * (run / 2) + n * 0.6
                d = site.near_walk(mid)
                if not (1.2 <= d <= 9.0): continue
                cands.append((abs(d - 3.0), b["id"], e, sense, hit))
    cands.sort(key=lambda c: (c[0], c[1]))
    used, spots = set(), []
    for sc, bid, e, sense, hit in cands:
        if bid in used: continue
        p0 = hit[0]
        if any(np.linalg.norm(p0 - q) < 25 for q in spots): continue          # 한 골목에 몰리지 않게
        used.add(bid); spots.append(p0)
        b = B[bid]; rg = _rng(bid)
        paint = [(0.3, 0.22, 0.18), (0.36, 0.42, 0.38), (0.58, 0.56, 0.5), (0.24, 0.26, 0.3)][len(used) % 4]
        p0, t, n, zf = hit
        z2 = level(b, 1)
        e1, _ = _flight(m, p0, t, n, zf, z2, rg, paint, 0.45)
        _landing(m, e1, t, n, z2, 1.0, W_ST, rg, paint, 0.45, ("out", "end"), gnd=gnd)
        _door(m, e1 + t * 0.5, t, n, z2, rg, wood=rg.random() < 0.4)
        placed.append(("house", bid, [round(float(x), 1) for x in p0], round(float(zf), 2)))
        if len(used) >= 4: break

    # ---- 3) 개울 가 3층 건물 비상계단
    LC = next((np.asarray(P["pts"], float)[:, :2] for P in W["paths"] if P["id"] == "LC"), None)
    if LC is not None:
        best = None
        for b in W["buildings"]:
            if b.get("floors", 1) < 3 or b["id"] in used or b["id"] == "T2": continue
            if b.get("src") == "LOT" and not b.get("play"): continue
            c = np.asarray(b["poly"], float).mean(0)
            if _seg_d(c, LC) > 40: continue
            for e in _edges(b):
                for sense in (1, -1):
                    nst = int(math.ceil(FH / RISE_MAX)); run = (nst - 1) * RUN
                    zg_ = gnd(*((e[1] + e[2]) / 2 + e[4] * 0.6))
                    if not (2.0 <= level(b, 1) - zg_ <= 3.8): continue
                    nst = int(math.ceil((level(b, 1) - zg_) / RISE_MAX)); run = (nst - 1) * RUN
                    hit = _try_edge(site, b, e, run + 1.0, zg_, level(b, 1), sense, vmax=2 * W_ST + 0.25, pre=1.0)
                    if not hit: continue
                    p0, t, n, zf = hit
                    d = _seg_d(p0, LC)
                    if best is None or d < best[0]: best = (d, b, hit)
        if best:
            _, b, (p0, t, n, zf) = best
            rg = _rng("fire", b["id"]); paint = (0.42, 0.3, 0.24)
            z2, z3 = level(b, 1), level(b, 2)
            o2 = GAP + W_ST + 0.08                               # 2→3층 단은 바깥 줄(나란히 꺾어 오름)
            e1, _ = _flight(m, p0, t, n, zf, z2, rg, paint, 0.7, rail_out=False)
            _landing(m, e1, t, n, z2, 1.0, o2 + W_ST - GAP, rg, paint, 0.7, ("out", "end"), gnd=gnd)
            _door(m, e1 + t * 0.5, t, n, z2, rg)
            e2, _ = _flight(m, e1, -t, n, z2, z3, rg, paint, 0.7, off=o2)
            _landing(m, e2 - t * 1.0, t, n, z3, 1.0, o2 + W_ST - GAP, rg, paint, 0.7, ("out", "start", "end"), gnd=gnd)
            _door(m, e2 - t * 0.5, t, n, z3, rg)
            placed.append(("fire", b["id"], [round(float(x), 1) for x in p0], round(float(zf), 2)))
    for p in placed: log("[steel] %s %s 발 %s z %.2f" % (p[0], p[1], p[2], p[3]))
    return m, placed
