"""현관·진입로를 땅 층에서 미리 확정(사용자 2026-12-12 12:24 KST: "5층에서 하면 길·땅·계단을 또 뒤엎는다 →
지금 현관 자리를 대충 정하고 복잡한 골목 이음을 다듬을 것").

1) fix_overlaps: 집 단끼리 겹치면(높이 다르면 1.2 m 틈 — 단 둘레 0.6 m 씩) 작은 집의 겹친 변을 0.2 m 씩 안으로 밀어 줄임.
   2 m 넘게 밀어야 하거나 넓이가 60 % 밑으로 줄면 그 집은 뺌(빈 땅 = 비탈).
2) plan: 집마다 현관 벽을 고름. 변마다 문 자리를 몇 군데 찍고, 문 앞 방향(바깥)으로 7 m 안 걷는 길 중
   비용 = 거리 + 2·|높이 차| (지금 현관 벽이면 −1) 가 가장 작은 곳.
   높이 차에 따라
     |dz| ≤ 0.3        → 문·문 앞 판 = 단 높이, 길까지 평평한 진입로
     길이 1.6 m 안 낮음 → 土間 현관(문 = 길 높이, 집 안 계단), 진입로 평평
     그 밖             → 문 앞 판 = 단 높이, 길에서 판까지 바깥 계단(1.0 m 폭)
   勝手口 = 현관 벽 옆 변의 뒤쪽 끝에서 1 m, 문 앞 판 = 단 높이(제 마당으로 나감).
"""
import numpy as np
from sockets import _rect, _dist_line, DOOR_W, DOOR_D

GAP = 1.2


def _quad(P):
    return np.asarray(P, float)[:4].copy()


def _inter(A, B):
    from shapely.geometry import Polygon
    return Polygon(A).buffer(0).intersection(Polygon(B).buffer(0)).area


def _grow(P, d):
    from shapely.geometry import Polygon
    g = Polygon(P).buffer(d, join_style=2)
    return np.asarray(g.exterior.coords)[:-1]


def fix_overlaps(houses, obstacles=None):
    """houses: [dict(id, poly, z)] → (고친 houses, 기록). obstacles = {집 id: [다각형…]} 그 집이 비켜야 할 것(문 앞 판·진입로·큰 판)."""
    from shapely.geometry import Polygon
    hs = sorted(houses, key=lambda h: -Polygon(h["poly"]).area)
    kept, log = [], []
    obstacles = obstacles or {}
    for h in hs:
        P = _quad(h["poly"]); A0 = Polygon(P).area; moved = np.zeros(len(P))
        ok = True
        for _ in range(12):
            worst = None
            for o in kept + [dict(poly=q, z=1e9, obs=1) for q in obstacles.get(h["id"], [])]:
                g = 0.05 if abs(o["z"] - h["z"]) < 0.02 else (0.65 if o.get("obs") else GAP)
                a = _inter(P, _grow(o["poly"], g))
                if a > 0.05 and (worst is None or a > worst[0]): worst = (a, o)
            if worst is None: break
            O = Polygon(_grow(worst[1]["poly"], 0.05 if abs(worst[1]["z"] - h["z"]) < 0.02 else (0.65 if worst[1].get("obs") else GAP)))
            best = None
            n = len(P)
            for k in range(n):                                    # 겹침이 가장 많이 줄어드는 변을 0.2 m 안으로
                a, b = P[k], P[(k + 1) % n]; d = b - a; nn = np.array([d[1], -d[0]]) / np.linalg.norm(d)
                if np.dot(nn, (a + b) / 2 - P.mean(0)) < 0: nn = -nn
                Q = P.copy(); Q[k] -= nn * 0.2; Q[(k + 1) % n] -= nn * 0.2
                ar = Polygon(Q).buffer(0).intersection(O).area
                if best is None or ar < best[0]: best = (ar, k, Q)
            P = best[2]; moved[best[1]] += 0.2
            if moved.max() > 2.0 or Polygon(P).area < 0.6 * A0: ok = False; break
        else:
            ok = False
        if not ok:
            log.append(dict(id=h["id"], how="뺌(빈 땅으로)", why=f"옆 집과 겹침 못 풂")); continue
        if moved.any(): log.append(dict(id=h["id"], how=f"변 {int((moved > 0).sum())}개 {moved.max():.1f} m 줄임", area=round(Polygon(P).area / A0 * 100)))
        kept.append(dict(h, poly=P.tolist()))
    return kept, log


RISE = 0.6          # 바깥 계단 높이/길이(단 0.18 · 디딤 0.30)


def _method(dz, gap):
    """dz = 길 − 단, gap = 벽 ~ 길 가장자리. 돌려줌 (방법, 문 앞 판 깊이, 덧비용) 또는 None."""
    need = abs(dz) / RISE
    if abs(dz) <= 0.3: return ("평평", min(1.2, max(gap, 0.6)), 0.0)
    if dz < 0 and -dz <= 1.6: return ("土間", min(1.2, max(gap, 0.6)), 0.3)
    if gap >= 1.2 + need: return ("곧은 계단", 1.2, 1.0)
    if gap >= 1.25: return ("벽 따라 계단", gap - 0.05, 1.5)
    if dz < 0 and -dz <= 2.8: return ("土間", max(gap, 0.6), 1.2)     # RC 기초층 현관 + 집 안 한 층 계단(비탈 집 흔함)
    if 0 < dz <= 3.2 and gap <= 3.0: return ("윗층 현관", max(gap, 0.6), 1.2)  # 길이 단보다 높음 → 2층 문이 길 높이(문 앞 판 = 길 높이 메운 띠)
    return None


def _back_door(P, k, p, nn, c, zc, hid):
    """勝手口: 현관 벽 옆 변 중 현관 쪽을 덜 보는 변, 뒤쪽 끝에서 1 m. 문 앞 판 = 단 높이(제 마당으로)."""
    n = len(P); cand = []
    for sk in ((k + 1) % n, (k - 1) % n):
        a, b = P[sk], P[(sk + 1) % n]; L2 = np.linalg.norm(b - a)
        if L2 < 2.5: continue
        far, near = (b, a) if np.linalg.norm(b - p) > np.linalg.norm(a - p) else (a, b)
        uu = (near - far) / L2; q2 = far + uu * 1.0
        n2 = np.array([uu[1], -uu[0]])
        if np.dot(n2, q2 - c) < 0: n2 = -n2
        cand.append((np.dot(n2, nn), q2, n2))
    if not cand: return None
    _, q2, n2 = min(cand, key=lambda t_: t_[0])
    return dict(bld=hid, kind="勝手口", p=q2.tolist(), face=n2.tolist(), z=float(zc), w=DOOR_W["勝手口"], d=DOOR_D["勝手口"])


def plan(houses, walks, front_edge=None):
    """walks: [(id, pts(N,3), w)]. 돌려줌 doors[], approaches[] (line 두 점 xyz, w, kind walk|stairs), log."""
    doors, apprs, log = [], [], []
    W_of = {wid: W for wid, W, _ in walks}
    for h in houses:
        P = np.asarray(h["poly"], float); n = len(P); zc = h["z"]; c = P.mean(0)
        best = None
        for k in range(n):
            a, b = P[k], P[(k + 1) % n]; d = b - a; L = np.linalg.norm(d)
            if L < 2.0: continue
            u = d / L; nn = np.array([u[1], -u[0]])
            if np.dot(nn, (a + b) / 2 - c) < 0: nn = -nn
            for t in (0.3, 0.5, 0.7):
                p = a + d * t
                for wid, W, ww in walks:
                    r, zp, q = _dist_line(np.r_[p, 0], W)
                    if r > 7.0 or r < 1e-6: continue
                    v = (q - p) / r
                    if np.dot(v, nn) < 0.5: continue                 # 문 앞(바깥)쪽 길만
                    gap = r - ww / 2
                    m = _method(zp - zc, gap)
                    if m is None: continue
                    cost = gap + 2.0 * abs(zp - zc) + m[2] - (1.0 if front_edge and front_edge.get(h["id"]) == k else 0.0)
                    if best is None or cost < best[0]: best = (cost, k, p, nn, u, wid, zp, q, ww, gap, m, t, L)
        if best is None:                                            # 안쪽 집(奥): 가장 가까운 길까지 路地(폭 1.2, 25 m 안)를 냄
            for k in range(n):
                a, b = P[k], P[(k + 1) % n]; d = b - a; L = np.linalg.norm(d)
                if L < 2.0: continue
                u = d / L; nn = np.array([u[1], -u[0]])
                if np.dot(nn, (a + b) / 2 - c) < 0: nn = -nn
                p = a + d * 0.5
                for wid, W, ww in walks:
                    r, zp, q = _dist_line(np.r_[p, 0], W)
                    if r > 25.0 or r < 1e-6 or np.dot((q - p) / r, nn) < 0.3: continue
                    cost = r + 2.0 * abs(zp - zc)
                    if best is None or cost < best[0]: best = (cost, k, p, nn, u, wid, zp, q, ww, r - ww / 2, None, 0.5, L)
            if best is None:
                log.append(dict(id=h["id"], how="현관 못 정함(25 m 안 이을 길 없음)")); continue
            _, k, p, nn, u, wid, zp, q, ww, gap, _m, t, L = best
            doors.append(dict(bld=h["id"], kind="玄関", p=p.tolist(), face=nn.tolist(), z=float(zc), w=DOOR_W["玄関"], d=1.2, to=wid, how="路地"))
            s0 = p + nn * 1.2; e = q - (q - s0) / max(np.linalg.norm(q - s0), 1e-6) * (ww / 2 - 0.1)
            slope = abs(zp - zc) / max(np.linalg.norm(e - s0), 0.1)
            apprs.append(dict(bld=h["id"], kind="walk" if slope <= 0.12 else "stairs", line=[[*s0, zc], [*e, zp]], w=1.2))
            log.append(dict(id=h["id"], how=f"路地 {np.linalg.norm(e - s0):.0f} m → {wid}" + (" (계단)" if slope > 0.12 else "")))
            bd = _back_door(P, k, p, nn, c, zc, h["id"])
            if bd: doors.append(bd)
            continue
        _, k, p, nn, u, wid, zp, q, ww, gap, (how, depth, _c), t, L = best
        zd = zp if how in ("土間", "윗층 현관") else zc
        doors.append(dict(bld=h["id"], kind="玄関", p=p.tolist(), face=nn.tolist(), z=float(zd), w=DOOR_W["玄関"], d=float(depth),
                          to=wid, how=how))
        s = p + nn * depth
        e = q - (q - s) / max(np.linalg.norm(q - s), 1e-6) * (ww / 2 - 0.1)
        if how == "벽 따라 계단":
            sw = min(1.0, gap - 0.15); need = abs(zp - zc) / RISE
            sgn = 1.0 if t <= 0.5 else -1.0                         # 벽의 긴 쪽으로
            mid = p + nn * (depth / 2)
            s2 = mid + u * sgn * (DOOR_W["玄関"] / 2 + 0.3)
            e2 = s2 + u * sgn * need
            apprs.append(dict(bld=h["id"], kind="stairs", line=[[*s2, zd], [*e2, zp]], w=sw))
            r3, z3, q3 = _dist_line(np.r_[e2, 0], W_of[wid])            # 계단 위 끝 → 길 가장자리 평평한 이음
            e3 = q3 - (q3 - e2) / max(np.linalg.norm(q3 - e2), 1e-6) * (ww / 2 - 0.1)
            apprs.append(dict(bld=h["id"], kind="walk", line=[[*e2, zp], [*e3, zp]], w=sw, sub=1))
        elif np.dot(e - s, nn) > 0.2:
            apprs.append(dict(bld=h["id"], kind="stairs" if how == "곧은 계단" else "walk", line=[[*s, zd], [*e, zp]], w=1.0))
        bd = _back_door(P, k, p, nn, c, zc, h["id"])
        if bd: doors.append(bd)
    return doors, apprs, log


def terraces(houses, path_shapes, dz=0.5, gap=3.0):
    """계단식 단 묶기(사용자 12-12 13:31 설명 합의): 같은 높이(dz 안)·가까운(gap 안) 이웃 집 단을 한 단으로.
    둘 사이에 길 띠가 지나면 안 묶음. 돌려줌: [dict(id, members, poly(단 모양), z)], houses 의 z 는 단 높이로 바꿈."""
    from shapely.geometry import Polygon
    from shapely.ops import unary_union
    n = len(houses); par = list(range(n))
    def f(i):
        while par[i] != i: par[i] = par[par[i]]; i = par[i]
        return i
    G = [Polygon(_grow(h["poly"], 0.6)).buffer(0) for h in houses]
    roads = unary_union(path_shapes) if path_shapes else None
    for i in range(n):
        for j in range(i + 1, n):
            if abs(houses[i]["z"] - houses[j]["z"]) > dz or G[i].distance(G[j]) > gap: continue
            u = unary_union([G[i], G[j]]); bridge = u.convex_hull.difference(u)
            if roads is not None and bridge.intersects(roads.buffer(-0.05)): continue
            par[f(i)] = f(j)
    groups = {}
    for i in range(n): groups.setdefault(f(i), []).append(i)
    out = []
    for g in groups.values():
        A = sum(G[i].area for i in g); z = round(sum(houses[i]["z"] * G[i].area for i in g) / A / 0.05) * 0.05
        shp = unary_union([G[i] for i in g])
        if len(g) > 1:
            shp = shp.buffer(gap / 2 + 0.1, join_style=2).buffer(-(gap / 2 + 0.1), join_style=2)
            if roads is not None: shp = shp.difference(roads)
            shp = max(getattr(shp, "geoms", [shp]), key=lambda p: p.area)
        for i in g: houses[i]["z"] = z
        out.append(dict(id="+".join(houses[i]["id"] for i in g), members=[houses[i]["id"] for i in g],
                        poly=np.asarray(shp.exterior.coords)[:-1].round(3).tolist(), z=z))
    return out
