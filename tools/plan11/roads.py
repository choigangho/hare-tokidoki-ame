"""v11 평지 찻길·선로 면: 가운데선 + 양쪽 진짜 가장자리까지 잰 폭(lanes.py 의 닫기 연산 덩어리를 대신함).
찻길: 국토지리원 道路中心線(2701)을 1 m 마다 걸으며 양옆으로 빛살을 쏴 道路縁(2201·2203)·집 벽에 처음 닿는 거리 = 그쪽 반폭.
      못 닿은 자리는 그 선의 이웃 값(이동 가운데값)으로 메움. 반폭 1.4~9 m. 갈림목은 가운데선 둘레 작은 반폭 원으로 메우고 1 m 닫기.
      지붕만 있는 상점가 덮개(ft 3111)는 벽이 아님(빛살이 지나감) — 번화가는 지붕 없는 길이 됨(역할표 SHOTEN).
선로: OSM 선로마다 자갈 띠 1.7 m, 6 m 안 나란한 선로 사이는 메움. 높이는 선로를 따라 땅을 길게(σ 15 m) 고름(선로는 거의 곧은 기울기).
건널목 = 선로 띠 ∩ (찻길 ∪ 골목). 선로 면에서는 빼고 길 쪽에 둠.
python3 roads.py data/base.json data/gsi.json data/lanes.json   → lanes.json 의 road 를 바꾸고 lane 은 찻길을 뺌, rail·crossings·road_cl·rail_cl 추가
"""
import sys, json
import numpy as np
from scipy import ndimage
from shapely.geometry import LineString, Polygon, MultiPolygon, Point
from shapely.ops import unary_union
from shapely.strtree import STRtree

HMIN, HMAX, RAY, BALLAST, RAIL_GAP = 1.4, 9.0, 12.0, 1.7, 6.0


def polys(g):
    if g.is_empty: return []
    return [p for p in (g.geoms if hasattr(g, "geoms") else [g]) if isinstance(p, Polygon) and p.area > 1.0]


def dump(g):
    return [dict(ext=[[round(x, 2), round(y, 2)] for x, y in p.exterior.coords],
                 holes=[[[round(x, 2), round(y, 2)] for x, y in h.coords] for h in p.interiors if Polygon(h).area > 0.5]) for p in polys(g)]


def load_polys(L):
    return unary_union([Polygon(p["ext"], p["holes"]).buffer(0) for p in L]) if L else Polygon()


from dem import Ground as DEM


def resample(ls, step=1.0):
    n = max(2, int(ls.length / step) + 1)
    P = np.array([ls.interpolate(t).coords[0] for t in np.linspace(0, ls.length, n)])
    T = np.gradient(P, axis=0); T /= np.maximum(np.linalg.norm(T, axis=1), 1e-9)[:, None]
    return P, np.c_[-T[:, 1], T[:, 0]]


def ray_hits(P, N, edges, sign):
    out = np.full(len(P), np.nan)
    for i, (p, n) in enumerate(zip(P, N)):
        seg = LineString([p + sign * n * 0.3, p + sign * n * RAY])
        best = None
        for j in edges.query(seg):
            x = seg.intersection(edges.geometries[int(j)])
            if x.is_empty: continue
            d = Point(p).distance(x)
            best = d if best is None or d < best else best
        if best is not None: out[i] = best
    return out


def fill(a, w=15):
    a = a.copy(); ok = ~np.isnan(a)
    if ok.sum() == 0: return np.full(len(a), 3.0)        # 가장자리를 하나도 못 찾으면 2차로 반폭
    med = np.nanmedian(a)
    for i in np.where(~ok)[0]:
        win = a[max(0, i - w): i + w + 1]; v = win[~np.isnan(win)]
        a[i] = np.median(v) if len(v) else med
    return ndimage.median_filter(a, 5, mode="nearest")


def join_nodes(CL, snap=1.0, blend=12.0):
    """찻길 가운데선끼리 만나는 끝점 높이를 하나로(선마다 따로 고르게 해서 갈림목에서 0.5~1 m 어긋남 → 면이 솟거나 꺼짐, walk_check).
    끝점이 다른 선 끝·몸통에 snap m 안이면 그 자리 높이(끝끼리는 평균, 몸통이면 그 선 높이)로 맞추고, 고친 양을 blend m 에 걸쳐 0 으로 녹임."""
    A = [np.asarray(c["pts"], float) for c in CL]; Ls = [LineString(a[:, :2]) for a in A]
    S = [np.r_[0, np.cumsum(np.hypot(*np.diff(a[:, :2], axis=0).T))] for a in A]
    ends = [(i, e) for i in range(len(A)) for e in (0, -1)]
    target = {}
    for i, e in ends:
        p = A[i][e]; zs = [p[2]]; body = None
        for j, f in ends:
            if (j, f) != (i, e) and np.hypot(*(A[j][f][:2] - p[:2])) < snap: zs.append(A[j][f][2])
        if len(zs) == 1:
            for j in range(len(A)):
                if j != i and Ls[j].distance(Point(p[:2])) < snap:
                    body = float(np.interp(Ls[j].project(Point(p[:2])), S[j], A[j][:, 2])); break
        if body is not None: target[(i, e)] = body
        elif len(zs) > 1: target[(i, e)] = float(np.mean(zs))
    dmax = max([0.0] + [abs(z - A[i][e][2]) for (i, e), z in target.items()])
    for (i, e), z in target.items():
        d = z - A[i][e][2]; s = S[i] if e == 0 else S[i][-1] - S[i]
        A[i][:, 2] += d * np.clip(1 - s / blend, 0, 1)
    for c, a in zip(CL, A): c["pts"] = [[round(x, 2), round(y, 2), round(float(h), 2)] for x, y, h in a]
    print("[roads] 갈림목 높이 맞춤", len(target), "끝점, 가장 큰 고침", round(dmax, 2), "m")


def main():
    bp, gp, lp = sys.argv[1:4]
    J = json.load(open(bp)); G = json.load(open(gp)); LJ = json.load(open(lp)); D = DEM(bp)
    W, H = J["size"]; M = J["margin"]
    bld = [Polygon(b["poly"]).buffer(0) for b in J["buildings"] if len(b["poly"]) > 3 and str(b.get("ft")) != "3111"]
    BU = unary_union(bld)
    edge_lines = [LineString(l) for k in ("2201", "2203") for l in G["road"].get(k, []) if len(l) > 1]
    edge_lines += [g.exterior for g in bld]
    edges = STRtree(edge_lines)
    # ── 찻길 ──
    cls = [LineString(l) for l in G["road"].get("2701", []) if len(l) > 1]
    pieces, CL = [], []
    for c in cls:
        if c.length < 2: continue
        P, N = resample(c)
        dl = fill(ray_hits(P, N, edges, +1)); dr = fill(ray_hits(P, N, edges, -1))
        dl = np.clip(dl, HMIN, HMAX); dr = np.clip(dr, HMIN, HMAX)
        L_ = P + N * dl[:, None]; R_ = P - N * dr[:, None]
        for i in range(len(P) - 1):
            q = Polygon([L_[i], L_[i + 1], R_[i + 1], R_[i]]).buffer(0.05)
            if q.is_valid and q.area > 0.01: pieces.append(q)
        pieces.append(c.buffer(float(min(np.median(dl), np.median(dr))), cap_style=1))
        z = D.z(P[:, 0], P[:, 1]); z = ndimage.gaussian_filter1d(z, 3, mode="nearest")
        CL.append(dict(pts=[[round(a, 2), round(b, 2), round(float(h), 2)] for (a, b), h in zip(P, z)], w=round(float(np.median(dl + dr)), 2)))
    join_nodes(CL)
    road = unary_union(pieces).buffer(1.0, join_style=1).buffer(-1.0, join_style=1).difference(BU.buffer(0.05))
    # ── 선로 ──
    tracks = [LineString(r["pts"]) for r in J["rails"] if len(r["pts"]) > 1]
    rail = unary_union([t.buffer(BALLAST, cap_style=2) for t in tracks])
    rail = rail.buffer(RAIL_GAP / 2, join_style=2).buffer(-RAIL_GAP / 2, join_style=2).union(rail)
    RCL = []
    for r, t in zip(J["rails"], tracks):
        P, _ = resample(t, 2.0); z = D.z(P[:, 0], P[:, 1], smooth=False); z = ndimage.gaussian_filter1d(z, 7.5, mode="nearest")
        RCL.append(dict(id=r["id"], kind=r["tags"].get("service") or r["tags"].get("usage"), pts=[[round(a, 2), round(b, 2), round(float(h), 2)] for (a, b), h in zip(P, z)]))
    lane = load_polys(LJ["lane"]).difference(road.buffer(0.02))
    # 육교(OSM bridge)·지하도(tunnel) 자리는 건널목이 아님: 선로는 그 밑/위로 그대로
    BR = [P for P in J["paths"] if P.get("bridge") == "yes"]; TU = [P for P in J["paths"] if P.get("tunnel") == "yes"]
    over = unary_union([LineString(P["pts"]).buffer(2.0, cap_style=2) for P in BR + TU]) if BR + TU else Polygon()
    walk = unary_union([road, lane]).difference(over)
    cross = unary_union([p for p in polys(rail.intersection(walk)) if p.area > 8.0])     # 육교 끝 자투리는 건널목 아님
    walk = walk.intersection(cross.buffer(0.05)).union(walk.difference(rail))
    rail = rail.difference(walk.buffer(0.02))
    lane = lane.difference(rail.buffer(0.02)); road = road.difference(rail.buffer(0.02))
    LJ.update(lane=dump(lane), road=dump(road), rail=dump(rail), crossings=dump(cross), road_cl=CL, rail_cl=RCL,
              bridges=[dict(id=P["id"], kind=P["kind"], pts=P["pts"]) for P in BR], tunnels=[dict(id=P["id"], kind=P["kind"], pts=P["pts"]) for P in TU],
              note_roads="road·rail = roads.py(가운데선 + 잰 폭). lane = lanes.py − road")
    json.dump(LJ, open(lp, "w"))
    play = Polygon(__import__("roles").PLAY)
    print("[plan11] 찻길", round(road.area), "m²(범위 안", round(road.intersection(play).area), ") 덩어리", len(polys(road)),
          "| 선로", round(rail.area), "m² | 건널목", len(polys(cross)), "| 골목", round(lane.area), "m²")
    print("  찻길 폭 가운데값", round(float(np.median([c["w"] for c in CL])), 2), "m, 가운데선", len(CL))


if __name__ == "__main__":
    main()
