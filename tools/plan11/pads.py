"""v11 집 단·옹벽: 집 목록(houses.json, 갈아 끼움) + 실제 골목 면 + 5 m 땅 → 집마다 단 높이, 단 둘레 옹벽 줄, 문·들어가는 계단.
고정된 바탕은 땅과 길뿐. 집 목록은 실제 윤곽을 씨앗으로 시작하지만(houses.py) 모양·자리·개수를 바꿔도 그대로 다시 계산됨.
규칙(P1~P7, docs/design/v11/PADS_v11.md):
 P1 골목 면 높이 = 가운데선을 따라 읽은 땅(가로로는 평평).
 P2 집 몫 = 이웃 집과 가운데서 가른 칸(보로노이). 집 단 = 집 윤곽 + 둘레 MARGIN, 제 몫·골목 밖으로 안 나감.
 P3 단 높이 = 집 윤곽 밑 땅의 가운데값(실제 땅이 이미 그 집 단을 품고 있음). 문 쪽 골목과 SNAP 안이면 골목 높이로 맞춤.
 P4 문 = 골목 면에 가장 가까운 집 변(REACH 안). 높이차는 바깥 계단(단 높이 0.18). 골목에 안 닿는 집은 이웃 틈으로 가는 통로.
 P5 옹벽 = 단과 단·단과 골목·단과 맨땅 경계에서 높이차가 WALL_MIN 넘는 곳. 높은 쪽 집의 것(꼬리표). 그 밑은 그냥 섞음.
 P6 같은 줄: 맞닿은 이웃 단이 ROW_DZ 안이면 한 높이(가중 평균)로 묶음.
 P7 작은 딴채(SHED 밑)는 가장 가까운 집 단에 얹음.
 P8 비탈에 걸친 집(윤곽 밑 땅이 한 층 3 m 넘게 기움)은 비탈 방향으로 층마다 곧게 잘라 토막(id.1, id.2 … 아래부터)마다 바닥 높이를 따로.
python3 pads.py data/base.json data/lanes.json OUT.json [x0,x1,y0,y1|-] [data/houses.json]
"""
import sys, os, json, math
import numpy as np
from scipy import ndimage
from shapely.geometry import Polygon, MultiPolygon, LineString, MultiLineString, Point, box, MultiPoint, GeometryCollection
from shapely.ops import split, unary_union, voronoi_diagram, linemerge, nearest_points
from shapely.strtree import STRtree
from shapely import set_precision

MARGIN, GAPFILL, SNAP, REACH, WALL_MIN, ROW_DZ, SHED, RISER, SILL, APRON_DZ = 1.0, 1.8, 0.45, 6.0, 0.35, 0.3, 14.0, 0.18, 0.15, 1.5
STOREY, PART_MIN, AXIS_TOL = 3.0, 25.0, 40.0                # P8: 집 밑 땅이 한 층(STOREY) 넘게 기울면 층 단위로 나눠 앉힘, 자르는 금은 집 축(AXIS_TOL° 안)

def polys(g):
    if g.is_empty: return []
    if isinstance(g, Polygon): return [g]
    return [p for p in getattr(g, "geoms", []) if isinstance(p, Polygon) and p.area > 0.05]
def lines(g):
    if g.is_empty: return []
    if isinstance(g, LineString): return [g]
    out = []
    for p in getattr(g, "geoms", []):
        out += lines(p) if not isinstance(p, (Polygon, Point)) else []
    return out

class Land:
    def __init__(s, bp):
        s.J = json.load(open(bp)); s.d = s.J["dem"]; p1 = bp.replace(".json", "_dem1.npz"); s.real = os.path.exists(p1)   # 1 m 실측 땅이 있으면 그것을 읽음(추정 대신)
        s.H = np.load(p1 if s.real else bp.replace(".json", "_dem.npz"))["H"].astype(float)
        s.Hs = ndimage.gaussian_filter(s.H, 1.0 if s.real else 2.5)
    def z(s, x, y, smooth=False):
        A = s.Hs if smooth else s.H
        return ndimage.map_coordinates(A, [np.atleast_1d(np.asarray(y, float) - s.d["y0"]), np.atleast_1d(np.asarray(x, float) - s.d["x0"])], order=1, mode="nearest")

def necks(g):
    """P8-0 잘록한 목에서 나눔: 폭 4.4 m 안 되는 이음 복도로 이어진 덩어리(본채 + 오름 복도 + 윗채)는 덩어리마다 따로."""
    fat = [p for p in polys(g.buffer(-2.2, join_style=2).buffer(2.25, join_style=2).intersection(g)) if p.area >= 40]
    if len(fat) < 2: return [g]
    rest = polys(g.difference(unary_union(fat)).buffer(0)); out = list(fat)
    for q in rest:
        if q.area >= PART_MIN: out.append(q)                 # 긴 복도는 제 토막
        else:
            j = max(range(len(out)), key=lambda i: out[i].buffer(0.1).intersection(q.buffer(0.1)).area); u = polys(unary_union([out[j].buffer(0.01), q.buffer(0.01)]).buffer(-0.01)); out[j] = max(u, key=lambda p: p.area)
    return out

def split_steps(L, hid, g, ft, depth=0, axes=None):
    if axes is None: axes = g                                   # 금 방향은 처음 건물 전체 윤곽의 축으로(목 가르기 뒤 토막 축 말고)
    if depth == 0:
        nk = necks(g)
        if len(nk) > 1:
            res = [q for i, p in enumerate(nk) for q in split_steps(L, hid, p, ft, 1, axes)]
            res.sort(key=lambda r: float(L.z(r[1].representative_point().x, r[1].representative_point().y, True)[0]))
            return [(f"{hid.split('.')[0]}.{i + 1}", p, f) for i, (_, p, f) in enumerate(res)]
    out = _split1(L, hid, g, ft, axes)
    if len(out) < 2 or depth >= 2: return out
    res = [q for (i, p, f) in out for q in split_steps(L, i, p, f, depth + 1, axes)]              # 꺾인 큰 건물은 토막을 한 번 더 봄
    base = hid.split(".")[0]; res.sort(key=lambda r: float(L.z(r[1].representative_point().x, r[1].representative_point().y, True)[0]))
    return [(f"{base}.{i + 1}", p, f) for i, (_, p, f) in enumerate(res)]

def _split1(L, hid, g, ft, axes=None):
    """P8 비탈에 걸친 집: 윤곽 밑 땅(고른 땅)에 평면을 맞춰, 비탈 방향으로 STOREY 마다 곧은 금으로 자름 → 토막마다 제 바닥 높이."""
    mnx, mny, mxx, mxy = g.bounds; X, Y = np.meshgrid(np.arange(mnx, mxx + .5, 1.0), np.arange(mny, mxy + .5, 1.0))
    m = np.array([g.contains(Point(a, b)) for a, b in zip(X.ravel(), Y.ravel())])
    if m.sum() < 12: return [(hid, g, ft)]
    x, y = X.ravel()[m], Y.ravel()[m]; z = L.z(x, y, True); rng = float(np.percentile(z, 97) - np.percentile(z, 3))
    if L.real:                                               # 실측: 가장자리 1 m(옆 옹벽 턱)는 빼고 잼
        gi = g.buffer(-1.0); mi = np.array([gi.contains(Point(a_, b_)) for a_, b_ in zip(x, y)]) if not gi.is_empty else np.zeros(len(x), bool)
        if mi.sum() < 8: return [(hid, g, ft)]
        rng = float(np.percentile(z[mi], 90) - np.percentile(z[mi], 10))
    n = int(rng // STOREY) + 1
    n = min(n, max(1, int(g.area // PART_MIN)))
    if n < 2: return [(hid, g, ft)]
    A = np.c_[x - x.mean(), y - y.mean(), np.ones(len(x))]; (a, b, c), *_ = np.linalg.lstsq(A, z, rcond=None); s = math.hypot(a, b)
    if s < 0.05: return [(hid, g, ft)]
    ux, uy = a / s, b / s
    # 자르는 금은 집 벽과 평행·직각(사용자 12-12 "대각선으로 쪼갠 건 무슨 규칙?"): 비탈 방향을 집 주축 중 가까운 쪽으로 물림.
    # 비탈이 두 축의 가운데쯤(AXIS_TOL° 넘게 벗어남)이면 나누지 않고 한 높이 + 집 밑동으로 둠.
    R4 = np.asarray((axes or g).minimum_rotated_rectangle.exterior.coords)[:4]; ax_ = [R4[1] - R4[0], R4[2] - R4[1]]
    ax_ = [v / max(np.linalg.norm(v), 1e-9) for v in ax_]; dots = [v[0] * ux + v[1] * uy for v in ax_]; k_ = int(np.argmax(np.abs(dots)))
    if abs(dots[k_]) < math.cos(math.radians(AXIS_TOL)): return [(hid, g, ft)]
    ux, uy = float(ax_[k_][0] * np.sign(dots[k_])), float(ax_[k_][1] * np.sign(dots[k_]))
    t = (x - x.mean()) * ux + (y - y.mean()) * uy; t0, t1 = np.percentile(t, 1), np.percentile(t, 99); parts = [g]
    for k in range(1, n):
        tc = t0 + (t1 - t0) * k / n; px, py = x.mean() + ux * tc, y.mean() + uy * tc
        cut = LineString([(px - uy * 500, py + ux * 500), (px + uy * 500, py - ux * 500)]); nxt = []
        for p in parts: nxt += polys(split(p, cut)) if p.intersects(cut) else [p]
        parts = nxt
    parts = [p for p in parts if p.area > 1]
    small = [p for p in parts if p.area < SHED]; big = [p for p in parts if p.area >= SHED]     # 자투리는 가장 길게 맞닿은 토막에 붙임
    for q in small:
        if not big: big.append(q); continue
        j = max(range(len(big)), key=lambda i: big[i].buffer(0.05).intersection(q.buffer(0.05)).area); big[j] = polys(unary_union([big[j].buffer(0.01), q.buffer(0.01)]).buffer(-0.01))[0]
    if len(big) < 2: return [(hid, g, ft)]
    big.sort(key=lambda p: (p.centroid.x - x.mean()) * ux + (p.centroid.y - y.mean()) * uy)
    return [(f"{hid}.{i + 1}", p, ft) for i, p in enumerate(big)]

def build(bp, lp, bx=None, hp=None, stage="all", zfix=None, l2=None):
    """stage: "z" = 1층(집 바닥 높이만, 실측 골목만 보고) / "shape" = 2층 뒤(집 단 모양·옹벽 원료, 2층 걷는 조각에 비켜 줌 R4) / "all" = 옛 한 번에.
    zfix = 1층 결과 {id: z}(shape 단계에서 높이 고정), l2 = 2층 결과(access.json: 문·사잇길·걷는 조각 다각형)."""
    L = Land(bp); J = L.J; LJ = json.load(open(lp)); W, D = J["size"]
    bx = bx or (-20, W + 20, -20, D + 20); BX = box(bx[0], bx[2], bx[1], bx[3])
    real_only = stage in ("z", "shape")                        # 층별: 1층은 실측 골목만(사잇길 = 2층)
    lane = unary_union([Polygon(p["ext"], p["holes"]).buffer(0) for k in ("lane", "road") for p in LJ[k] if not (real_only and p.get("kind") == "side")]).intersection(BX.buffer(15))
    if stage == "shape" and l2:                                # 2층 걷는 조각(사잇길·남의 문 계단·다리·바깥 계단)은 단이 비켜 줌 — 제 집 문 조각은 제 단 위라 안 뺌
        lane = unary_union([lane] + [Polygon(p["ext"], p.get("holes") or []).buffer(0) for p in l2["side"]]).intersection(BX.buffer(15))
    cl = [LineString(P["pts"]) for P in J["paths"]]; cl = [c for c in cl if c.length > 1 and c.intersects(BX.buffer(15))]; ctree = STRtree(cl)
    lane_in = lane.buffer(-0.45)
    # P1 골목 면 높이 = 1층이 한 번 정한 면(lane_net 가운데선 → 가로로 평평, 찻길은 찻길 가운데선) — 놓기 담당·옹벽·glb 가 모두 같은 값을 씀
    from layers_common import surface_fns
    f_walk = surface_fns(os.path.dirname(os.path.abspath(lp)), LJ)
    def lane_z(pt):                                         # P1
        if L.real:
            q = nearest_points(pt, lane_in)[1] if not lane_in.is_empty else pt
            if q.distance(pt) > 0.6 and lane.distance(pt) < 0.05: q = pt          # 0.9 m 밑 좁은 길(사잇길)은 안쪽 면이 없음 → 그 자리 땅
            zf = f_walk(q.x, q.y)
            return float(L.z(q.x, q.y)[0]) if zf is None else zf
        i = ctree.nearest(pt); c = cl[i]
        if c.distance(pt) < 5.0:
            q = c.interpolate(c.project(pt)); return float(L.z(q.x, q.y, True)[0])
        return float(L.z(pt.x, pt.y, True)[0])
    # 집(P7: 작은 딴채는 붙임)
    raw = []
    for b in (json.load(open(hp))["houses"] if hp else J["buildings"]):
        if len(b["poly"]) < 4: continue
        g = Polygon(b["poly"]).buffer(0)
        if g.area > 3 and BX.contains(g.centroid): raw.append((b["id"], g, b.get("ft")))
    raw = [q for r in raw for q in split_steps(L, *r)]       # P8
    main = [r for r in raw if r[1].area >= SHED]; sheds = [r for r in raw if r[1].area < SHED]
    G = [r[1] for r in main]; tree = STRtree(G)
    shed_of = {}
    for sid, g, _ in sheds:
        i = int(tree.nearest(g)); shed_of.setdefault(i, []).append((sid, g))
    # P2 집 몫: 윤곽 둘레 점들의 보로노이를 집별로 합침
    pts, own = [], []
    for i, g in enumerate(G):
        e = g.exterior; n = max(8, int(e.length / 0.6))
        for t in np.linspace(0, e.length, n, endpoint=False):
            p = e.interpolate(t); pts.append((p.x, p.y)); own.append(i)
    V = voronoi_diagram(MultiPoint(pts), envelope=BX.buffer(40)); cells = [[] for _ in G]
    ptree = STRtree([Point(p) for p in pts])
    for c in V.geoms:
        j = int(ptree.nearest(c.representative_point())); cells[own[j]].append(c)
    H = []
    bodies = [unary_union([g] + [s_[1] for s_ in shed_of.get(i, [])]) for i, g in enumerate(G)]; btree = STRtree(bodies)
    def others_body(i):
        js = [int(j) for j in btree.query(bodies[i].buffer(2 * GAPFILL + 0.1)) if int(j) != i]
        return unary_union([bodies[j] for j in js]) if js else Polygon()
    def others_buf(i):
        js = [int(j) for j in btree.query(bodies[i].buffer(2 * GAPFILL + 0.1)) if int(j) != i]
        return unary_union([bodies[j].buffer(GAPFILL, join_style=2) for j in js]) if js else Polygon()
    for i, (hid, g, ft) in enumerate(main):
        cell = unary_union([c.buffer(0.02) for c in cells[i]]).buffer(-0.02) if cells[i] else g; body = unary_union([g] + [s[1] for s in shed_of.get(i, [])])
        near = body.buffer(GAPFILL, join_style=2).intersection(others_buf(i))                 # 이웃과 가까운 쪽은 가운데 금까지
        reach = body.buffer(MARGIN, join_style=2).union(near).intersection(cell).difference(lane).difference(others_body(i))
        # P3 높이
        mnx, mny, mxx, mxy = g.bounds; xs = np.arange(mnx, mxx + .5, 1.0); ys = np.arange(mny, mxy + .5, 1.0); X, Y = np.meshgrid(xs, ys)
        inside = np.array([g.contains(Point(a, b)) for a, b in zip(X.ravel(), Y.ravel())])
        zz = L.z(X.ravel()[inside], Y.ravel()[inside]) if inside.sum() >= 3 else L.z([g.centroid.x], [g.centroid.y])
        if L.real:                                           # 실측: 집 바닥 = 윤곽 안쪽(가장자리 1 m 뺌) 땅의 가운데값 그대로. 문에 맞춰 고르지 않음
            gi = g.buffer(-1.0); ins2 = np.array([gi.contains(Point(a_, b_)) for a_, b_ in zip(X.ravel(), Y.ravel())]) if not gi.is_empty else inside
            z2 = L.z(X.ravel()[ins2], Y.ravel()[ins2]) if ins2.sum() >= 3 else zz; md = float(np.median(z2)); zz = np.array([md - 0.05, md, md + 0.05]); zsp = float(np.percentile(z2, 90) - np.percentile(z2, 10))
        H.append(dict(id=hid, ft=ft, g=g, body=body, reach=reach, pad=g, z=float(np.median(zz)), z_nat=float(np.median(zz)), zr=[float(zz.min()), float(zz.max())], sheds=[s[0] for s in shed_of.get(i, [])], spread=round(zsp, 2) if L.real else None))
    # P4 문 먼저: 집 둘레에서 골목 면이 REACH 안인 자리마다 (거리 + 2 × 못 맞추는 높이차) 가 가장 작은 곳
    # P3 단 높이 = 그 골목 높이 + 문턱(SILL)에 가장 가까운, 집 밑 땅 범위 [zr] 안의 값. 골목에 안 닿으면 땅 가운데값.
    lb = lane.boundary
    for h in H:
        dist = h["g"].distance(lane); h["lane_d"] = float(dist); h["door"] = None
        if dist > REACH: continue
        e = h["g"].exterior; best = None; lo, hi = (h["zr"][0], h["zr"][1]) if L.real else (h["zr"][0] - 0.2, h["zr"][1] + 0.2)
        for t in np.linspace(0, e.length, max(12, int(e.length / 1.0)), endpoint=False):
            p = e.interpolate(t); dd = p.distance(lane)
            if dd > REACH: continue
            q = nearest_points(p, lane)[1]; zl = lane_z(q); zp = min(max(zl + SILL, lo), hi); c = dd + 2.0 * abs(zp - SILL - zl)
            if best is None or c < best[0]: best = (c, p, q, zl, zp)
        if best:
            _, p, q, zl, zp = best
            if L.real and abs(zp - zl) > STOREY: h["far_dz"] = round(zp - zl, 2); continue      # 실측으로 한 층 넘게 차이 = 그 골목은 이 집 입구가 아님(옹벽 위·아래 길). 사잇길 찾기로 넘김
            h["z"] = zp; h["door"] = dict(at=[round(p.x, 2), round(p.y, 2)], lane_at=[round(q.x, 2), round(q.y, 2)], lane_z=round(zl, 2), reach=round(p.distance(q), 2))
    # P2-2 띠 확정: 닿을 수 있는 둘레(reach) 중 땅이 (단 − APRON_DZ) ~ (단 + STOREY) 인 곳만. 낮은 쪽은 집 벽이 땅까지(높은 기초), 한 층 넘게 높은 쪽은 집 벽이 흙을 막음(반지하) — 집 뒤를 7 m 깎아 옹벽 세우지 않음
    taken = []
    for h in H:
        r = h["reach"]; keep = []
        if not r.is_empty:
            mnx, mny, mxx, mxy = r.bounds; c = 0.5
            for x in np.arange(mnx, mxx, c):
                for y in np.arange(mny, mxy, c):
                    zc_ = float(L.z(x + c / 2, y + c / 2)[0])
                    if h["z"] - APRON_DZ <= zc_ <= h["z"] + STOREY: keep.append(box(x - 0.02, y - 0.02, x + c + 0.02, y + c + 0.02))
        ap = unary_union(keep).intersection(r) if keep else Polygon()
        pad = unary_union([h["body"].difference(lane), ap]).buffer(0.3, join_style=2).buffer(-0.3, join_style=2)
        pp = polys(pad); pad = max(pp, key=lambda p: p.intersection(h["g"]).area) if pp else h["g"]
        h["pad"] = pad
    order = sorted(range(len(H)), key=lambda i: -H[i]["g"].area); ptmp = STRtree([h["pad"] for h in H])
    for i in order:                                         # 단끼리 겹치지 않게(큰 집 먼저), 남의 집 윤곽은 안 먹음
        cut = [H[int(j)]["pad"] for j in ptmp.query(H[i]["pad"]) if int(j) != i and int(j) in taken]
        if cut:
            pp = polys(H[i]["pad"].difference(unary_union(cut)).buffer(0))
            if pp: H[i]["pad"] = max(pp, key=lambda p: p.intersection(H[i]["g"]).area)
        H[i]["pad"] = Polygon(H[i]["pad"].exterior); taken.append(i)
    # P6 같은 줄 묶기(맞닿은 단, 높이 ROW_DZ 안) → 연결 묶음의 넓이 가중 평균
    ptree2 = STRtree([h["pad"] for h in H]); par = list(range(len(H)))
    def root(i):
        while par[i] != i: par[i] = par[par[i]]; i = par[i]
        return i
    for i, h in enumerate(H):
        for j in ptree2.query(h["pad"].buffer(0.05)):
            j = int(j)
            if j > i and abs(H[j]["z"] - h["z"]) <= ROW_DZ and h["pad"].buffer(0.05).intersection(H[j]["pad"]).area > 0.05: par[root(j)] = root(i)
    grp = {}
    for i in range(len(H)): grp.setdefault(root(i), []).append(i)
    for r, m in grp.items():
        if len(m) > 1:
            zc = sum(H[i]["z"] * H[i]["g"].area for i in m) / sum(H[i]["g"].area for i in m)
            for i in m: H[i]["z"] = zc; H[i]["row"] = r
    for h in H:
        h["z"] = round(h["z"] * 20) / 20
        if h["door"]:
            dz = h["z"] - h["door"]["lane_z"]; n = int(round(max(abs(dz) - SILL, 0) / RISER)); h["door"].update(dz=round(dz, 2), steps=n, kind="평평" if n == 0 else ("오름 계단" if dz > 0 else "내림 계단"))
    if zfix is not None:                                     # shape 단계: 높이는 1층 값 그대로(2층이 그 높이로 문·계단을 놓았음)
        for h in H:
            if h["id"] in zfix: h["z"] = zfix[h["id"]]
    if stage == "shape" and l2:                              # 2층이 놓은 조각 중 남의 것만 단에서 뺌
        own = {}
        for k, pc in l2["pieces"].items(): own.setdefault(pc["owner"], []).append(Polygon(pc["poly"]).buffer(0))
        for h in H:
            other = [g for o, gs in own.items() if o != h["id"] and o != h["id"].split(".")[0] for g in gs]
            if other:
                pp = polys(h["pad"].difference(unary_union([g for g in other if g.intersects(h["pad"])])).buffer(0)) if any(g.intersects(h["pad"]) for g in other) else [h["pad"]]
                if pp: h["pad"] = max(pp, key=lambda q: q.intersection(h["g"]).area)
            h["door"] = l2["doors"].get(h["id"])
    # P9 문 가는 길(실측): 문 높이 = 집 단(고정). 집 둘레마다 들어갈 방법을 재 보고 가장 자연스러운 것 하나.
    #  평평(높이차 ≤ 0.5) / 위층 현관(골목이 단보다 2 m 넘게 높고 2.5 m 안: 골목 높이에 문 + 건너는 판) / 바깥 계단(곧게 또는 벽 따라, 자리가 실제로 비어 있어야)
    if L.real and stage == "all":                           # 층별에선 2층(access.py)이 놓기 담당과 함께 정함
        bodies_all = [h["body"] for h in H]; bt = STRtree(bodies_all)
        for i, h in enumerate(H):
            h["door"] = plan_access(h, i, lane, lane_z, bodies_all, bt)
            if h["door"] is None:
                d0 = h["g"].distance(lane)
                if d0 <= REACH: q = nearest_points(h["g"], lane)[1]; h["far_dz"] = round(h["z"] - lane_z(q), 2)
        grp2 = {}                                                                     # 층 나눈 한 건물: 바깥 계단은 가장 짧은 토막 하나만(나머지 토막은 안 계단으로 이어짐)
        for h in H:
            if h["door"] and "." in h["id"]: grp2.setdefault(h["id"].split(".")[0], []).append(h)
        for b, hs in grp2.items():
            if len(hs) < 2: continue
            keep = min(hs, key=lambda h: (h["door"]["steps"], h["door"]["reach"]))
            for h in hs:
                if h is not keep and h["door"].get("stair"): h["door"] = None
    if stage == "z":
        for h in H: h["door"] = None
    # P5 옹벽 줄
    walls = []
    def run_wall(bd, zpad, zfun, kind, hid, gline):                 # 경계를 0.5 m 로 걸으며 높이차가 WALL_MIN 넘는 토막만
        for ls in lines(bd):
            if ls.length < 0.5: continue
            n = max(2, int(ls.length / 0.5) + 1); T = np.linspace(0, ls.length, n); P = [ls.interpolate(t) for t in T]
            zo = np.array([zfun(p) for p in P]); dz = zpad - zo; on = np.abs(dz) > WALL_MIN; i = 0
            while i < n:
                if not on[i]: i += 1; continue
                j = i
                while j + 1 < n and on[j + 1] and (dz[j + 1] > 0) == (dz[i] > 0): j += 1
                if j > i:
                    seg = [[round(P[k].x, 2), round(P[k].y, 2)] for k in range(i, j + 1)]
                    mid = LineString(seg).interpolate(0.5, normalized=True)
                    k2 = "집 밑동" if gline.distance(mid) < 0.25 else kind          # 집 벽 위 = 집 몸(낮은 쪽이면 기초, 높은 쪽 땅이면 반지하 벽이 흙을 막음)
                    walls.append(dict(line=seg, kind=k2, owner=hid if dz[i] > 0 else None, pad=hid, top=[round(float(max(zpad, zo[k])), 2) for k in range(i, j + 1)], bot=[round(float(min(zpad, zo[k])), 2) for k in range(i, j + 1)]))
                i = j + 1
    lane_b = lane.buffer(0.03)
    allpads = unary_union([h["pad"] for h in H])
    for i, h in enumerate(H):
        bd = h["pad"].exterior
        on_lane = bd.intersection(lane_b); rest = bd.difference(lane_b)
        run_wall(on_lane, h["z"], lane_z, "골목가", h["id"], h["g"].exterior)
        nb = []
        for j in ptree2.query(h["pad"].buffer(0.05)):
            j = int(j)
            if j == i: continue
            sh = bd.intersection(H[j]["pad"].buffer(0.03))
            if sh.is_empty or sh.length < 0.3: continue
            nb.append(H[j]["pad"].buffer(0.03))
            if j > i and abs(H[j]["z"] - h["z"]) > WALL_MIN:
                hi, lo = (h, H[j]) if h["z"] > H[j]["z"] else (H[j], h)
                for ls in lines(sh):
                    k2 = "맞벽" if (h["g"].exterior.distance(ls.interpolate(0.5, normalized=True)) < 0.25 and H[j]["g"].exterior.distance(ls.interpolate(0.5, normalized=True)) < 0.25) else "집 사이"
                    if ls.length >= 0.3: walls.append(dict(line=[[round(x, 2), round(y, 2)] for x, y in ls.coords], kind=k2, owner=hi["id"], pad=hi["id"], other=lo["id"], top=[hi["z"]] * len(ls.coords), bot=[lo["z"]] * len(ls.coords)))
        free = rest.difference(unary_union(nb)) if nb else rest
        run_wall(free, h["z"], lambda p: float(L.z(p.x, p.y)[0]), "맨땅", h["id"], h["g"].exterior)
    if stage == "z": walls = []                               # 옹벽은 3층(2층 뒤 shape 단계)
    out = dict(stage=stage, box=list(bx), ground="1 m 실측(국토지리원 dem1a)" if L.real else "5 m 자료 추정", params=dict(APRON_DZ=APRON_DZ, MARGIN=MARGIN, GAPFILL=GAPFILL, SILL=SILL, SNAP=SNAP, REACH=REACH, WALL_MIN=WALL_MIN, ROW_DZ=ROW_DZ, SHED=SHED, RISER=RISER),
               houses=[dict(id=h["id"], ft=h["ft"], poly=[[round(x, 2), round(y, 2)] for x, y in h["g"].exterior.coords], pad=[[round(x, 2), round(y, 2)] for x, y in h["pad"].exterior.coords],
                            z=h["z"], z_nat=round(h["z_nat"], 2), zr=[round(v, 2) for v in h["zr"]], lane_d=round(h["lane_d"], 2), spread=h.get("spread"), far_dz=h.get("far_dz"), door=h["door"], row=h.get("row"), sheds=h["sheds"]) for h in H],
               walls=walls)
    return out, L, lane, lane_z


TREAD, LAND_D, LAND_W, STAIR_W, UPPER_DZ, UPPER_GAP = 0.27, 0.9, 1.0, 0.9, 2.0, 2.5


def _rect(a, t, n, l0, l1, o0, o1):
    """a 에서 t 방향 l0~l1, n 방향 o0~o1 인 네모."""
    a = np.asarray(a); return Polygon([a + t * l0 + n * o0, a + t * l1 + n * o0, a + t * l1 + n * o1, a + t * l0 + n * o1])


def _zf_flat(z):
    return lambda x, y: (z - 0.3, z + 2.0)


def _zf_ramp(s0, up, run, za, zb):
    s0 = np.asarray(s0, float); up = np.asarray(up, float)
    def f(x, y):
        t = min(max(((x - s0[0]) * up[0] + (y - s0[1]) * up[1]) / max(run, 1e-6), 0.0), 1.0); z = za + (zb - za) * t; return (z - 0.3, z + 2.0)
    return f


def plan_access(h, i, lane, lane_z, bodies, bt, led=None, allow_cut=False):
    """P9: 집 h 의 문과 문까지 가는 길. 둘레 0.5 m 마다 후보 → 자리가 비는 것만 → 값(계단 길이·틈·위층 현관 덤)이 가장 작은 것.
    계단·층계참은 남의 집 몸·제 집 몸을 뚫지 않고, 골목 면은 끝 디딤만 살짝(0.3 m²) 걸칠 수 있음."""
    g = h["g"]; z = h["z"]
    if g.distance(lane) > REACH: return None
    lane_in = lane.buffer(-0.05); near = lane.intersection(g.buffer(REACH + 12))
    others = unary_union([bodies[int(j)] for j in bt.query(g.buffer(REACH + 12)) if int(j) != i]) if True else Polygon()
    own = h["body"].buffer(-0.04)
    def blocked(poly, allow_lane=0.3, zf=None, kind="문 계단", over_lane=False):
        if poly.intersection(own).area > 0.05: return True
        if led is not None and zf is not None:                                         # 2층 놓기 담당: 앞에 놓인 모든 조각(실측 길·물길·집 자리·먼저 놓인 남의 문 조각)
            from ledger import Piece, CUT_DZ
            pc = Piece("?", 2, kind, poly, zf, owner=h["id"])
            if over_lane: pc.over_lane = True
            if led.check(pc): return True
            return (not allow_cut) and led.ground_cut(pc) > CUT_DZ             # 깎음은 마지막 수단(옆벽을 같이 지음) — access.py 두 번째 판
        if not others.is_empty and poly.intersection(others).area > 0.3: return True
        return poly.intersection(lane_in).area > allow_lane
    best = None
    e = g.exterior; ccw = Polygon(e).exterior.is_ccw
    for t0 in np.arange(0, e.length, 0.5):
        p = np.asarray(e.interpolate(t0).coords[0]); p2 = np.asarray(e.interpolate(min(t0 + 0.3, e.length)).coords[0]); p1 = np.asarray(e.interpolate(max(t0 - 0.3, 0)).coords[0])
        tv = p2 - p1; nt = np.linalg.norm(tv)
        if nt < 1e-6: continue
        tv = tv / nt; nv = np.array([tv[1], -tv[0]]) if ccw else np.array([-tv[1], tv[0]])      # 바깥쪽
        if g.contains(Point(p + nv * 0.2)): continue
        P = Point(p); dd = P.distance(near) if not near.is_empty else 99
        if dd > REACH: continue
        q = nearest_points(P, near)[1]; zl = lane_z(q); dz = z - zl
        land = _rect(p, tv, nv, -LAND_W / 2, LAND_W / 2, 0.02, LAND_D)
        if abs(dz) <= 0.5:                                                             # 평평(문턱 1~2단은 문 안 土間에서)
            walkw = land.union(LineString([p + nv * 0.6, (q.x, q.y)]).buffer(0.35)) if dd > 0.6 else land
            if not blocked(walkw.difference(lane) if led is not None else walkw, 9, _zf_flat(z), "층계참"): c = dd
            else: continue
            cand = (c, dict(kind="평평", at=p, lane_at=q, z=z, zl=zl))
        else:
            cand = None
            if dz <= -UPPER_DZ and dd <= UPPER_GAP:                                    # 위층 현관: 골목 높이에 문
                br = land.union(LineString([p + nv * 0.6, (q.x, q.y)]).buffer(LAND_W / 2)) if dd > 0.6 else land
                br2 = br.difference(lane) if led is not None else br                    # 다리는 골목 가장자리에서 시작(골목 면 = 이미 놓인 1층)
                bp_ = polys(br2); br2 = max(bp_, key=lambda g_: g_.area) if bp_ else None
                if br2 is not None and not blocked(br2, 9, _zf_flat(zl + 0.02), "다리"):
                    c = dd + 0.5 + 0.2 * abs(dz); cand = (c, dict(kind="위층 현관", at=p, lane_at=q, z=zl + 0.02, zl=zl, bridge=br2))
            if dd <= 0.8:                                                              # 골목 끝이 집에 닿음: 그 골목 끝을 계단으로(실측 골목이 집 문 앞에서 끝나는 곳)
                piece = lane.intersection(Point(q).buffer(6.0)); pp_ = polys(piece); pc = [x for x in pp_ if x.distance(Point(q)) < 0.05]
                if pc:
                    R4 = np.asarray(pc[0].minimum_rotated_rectangle.exterior.coords)[:4]; e1, e2 = R4[1] - R4[0], R4[2] - R4[1]
                    ax_ = e1 if np.linalg.norm(e1) >= np.linalg.norm(e2) else e2; wl = min(np.linalg.norm(e1), np.linalg.norm(e2))
                    ax_ = ax_ / max(np.linalg.norm(ax_), 1e-9); qa = np.array([q.x, q.y])
                    if ax_ @ (np.asarray(pc[0].centroid.coords[0]) - qa) < 0: ax_ = -ax_
                    sw = float(min(1.2, max(0.7, wl - 0.1))); zl2 = zl; ok = False
                    for _ in range(4):
                        n = max(1, int(round((abs(z - zl2) - 0.02) / RISER))); run = n * TREAD
                        st = _rect(qa, ax_, np.array([-ax_[1], ax_[0]]), 0.0, run, -sw / 2, sw / 2); bot = qa + ax_ * run
                        qb = nearest_points(Point(bot), lane_in)[1] if not lane_in.is_empty else Point(bot); zl2n = lane_z(qb)
                        if abs(zl2n - zl2) < 0.09: ok = True; break
                        zl2 = zl2n
                    if ok and st.intersection(lane.buffer(0.15)).area > 0.8 * st.area and not blocked(st, 1e9, _zf_ramp(bot, -ax_, run, zl2, z), "문 계단", over_lane=True):
                        c = run + dd + 0.2
                        if cand is None or c < cand[0]:
                            cand = (c, dict(kind="오름 계단" if z > zl2 else "내림 계단", at=p, lane_at=qb, z=z, zl=zl2, stair=dict(mode="골목 끝", s0=bot, up=-ax_, side=np.array([ax_[1], -ax_[0]]), nst=n, z0=zl2, z1=z, w=sw), st=st, land=land))
            for mode in ("곧게", "벽 따라+", "벽 따라-"):
                zl2 = zl; ok = False
                for _ in range(4):                                                     # 계단 길이 ↔ 아래 끝 골목 높이가 맞을 때까지
                    n = max(1, int(round((abs(z - zl2) - 0.02) / RISER))); run = n * TREAD
                    if mode == "곧게":                                                   # 계단은 골목 쪽 끝에 붙이고, 문 ~ 계단 위는 단(마당)
                        o = max(LAND_D, dd - run)
                        st = _rect(p, nv, tv, o, o + run, -STAIR_W / 2, STAIR_W / 2); bot = p + nv * (o + run); up = -nv; s0 = bot
                    else:
                        s = 1 if mode.endswith("+") else -1
                        st = _rect(p, tv * s, nv, LAND_W / 2, LAND_W / 2 + run, 0.02, 0.02 + STAIR_W); bot = p + tv * s * (LAND_W / 2 + run) + nv * (0.02 + STAIR_W / 2); up = -tv * s; s0 = bot
                    B = Point(bot); qb = nearest_points(B, near)[1]
                    zl2n = lane_z(qb)
                    if abs(zl2n - zl2) < 0.09: ok = True; break
                    zl2 = zl2n
                if not ok or B.distance(near) > 0.6 or blocked(land, 9, _zf_flat(z), "층계참") or blocked(st, 0.3, _zf_ramp(s0, up, run, zl2, z)): continue
                c = run + B.distance(near) + (0.3 if mode != "곧게" else 0.0) + 0.5 * dd
                if cand is None or c < cand[0]:
                    cand = (c, dict(kind="오름 계단" if z > zl2 else "내림 계단", at=p, lane_at=qb, z=z, zl=zl2, stair=dict(mode=mode, s0=s0, up=up, side=np.array([-up[1], up[0]]), nst=n, z0=zl2, z1=z, w=STAIR_W), st=st, land=land))
        if cand and (best is None or cand[0] < best[0]): best = cand
    if best is None: return None
    _, d = best; P = Point(d["at"]); q = d["lane_at"]
    out = dict(at=[round(float(d["at"][0]), 2), round(float(d["at"][1]), 2)], lane_at=[round(q.x, 2), round(q.y, 2)], lane_z=round(d["zl"], 2), reach=round(P.distance(q), 2),
               dz=round(h["z"] - d["zl"], 2), z=round(d["z"], 2), kind=d["kind"], steps=d["stair"]["nst"] if "stair" in d else 0)
    r2 = lambda a: [round(float(a[0]), 3), round(float(a[1]), 3)]
    if "stair" in d:
        s = d["stair"]; out["stair"] = dict(mode=s["mode"], s0=r2(s["s0"]), up=r2(s["up"]), side=r2(s["side"]), nst=s["nst"], z0=round(s["z0"], 2), z1=round(s["z1"], 2), w=s["w"], tread=TREAD,
                                             poly=[r2(c) for c in d["st"].exterior.coords], landing=[r2(c) for c in d["land"].exterior.coords])
    if "bridge" in d:
        out["bridge"] = [r2(c) for c in d["bridge"].exterior.coords]
    return out


def stats(R):
    H = R["houses"]; Wl = R["walls"]
    def wl(w): return LineString(w["line"]).length
    def wh(w): return float(np.max(np.asarray(w["top"]) - np.asarray(w["bot"])))
    print("집", len(H), "| 골목에 닿는 문", sum(1 for h in H if h["door"]), "| 5 m 넘게 떨어짐 %", round(100 * np.mean([h["lane_d"] > 5 for h in H]), 1))
    st = [abs(h["door"]["dz"]) for h in H if h["door"]]
    print("문 높이차: 평평(0.2 밑)", round(100 * np.mean(np.asarray(st) < 0.2)), "% · 1 m 안", round(100 * np.mean(np.asarray(st) < 1.0)), "% · 2 m 넘음", round(100 * np.mean(np.asarray(st) > 2.0)), "% · 최대", round(max(st), 1))
    for k in ("골목가", "집 사이", "맨땅", "집 밑동", "맞벽"):
        ws = [w for w in Wl if w["kind"] == k]; Ls = np.array([wl(w) for w in ws]); Hs = np.array([wh(w) for w in ws])
        if len(ws): print(f"옹벽 {k}: {len(ws)}줄 {Ls.sum():.0f} m, 높이 중간 {np.median(Hs):.1f} · 2 m 넘음 {100 * np.mean(Hs > 2):.0f}% · 최대 {Hs.max():.1f}, 3 m 안 되는 짧은 줄 {100 * np.mean(Ls < 3):.0f}%")
    rows = {}
    for h in H: rows.setdefault(h["row"] if h["row"] is not None else h["id"], []).append(h)
    n = np.array([len(v) for v in rows.values()]); print("같은 높이 줄: 한 채", round(100 * np.mean(n == 1)), "% · 둘", round(100 * np.mean(n == 2)), "% · 셋 넘음", round(100 * np.mean(n >= 3)), "%")

if __name__ == "__main__":
    # python3 pads.py base lanes OUT [box|-] [houses] [--stage=z|shape] [--z=pads_z.json] [--l2=access.json]
    opt = {a.split("=")[0][2:]: a.split("=", 1)[1] for a in sys.argv if a.startswith("--")}; args = [a for a in sys.argv if not a.startswith("--")]
    bx = tuple(float(v) for v in args[4].split(",")) if len(args) > 4 and args[4] != "-" else None
    zfix = {h["id"]: h["z"] for h in json.load(open(opt["z"]))["houses"]} if "z" in opt else None
    l2 = json.load(open(opt["l2"])) if "l2" in opt else None
    R, L, lane, lane_z = build(args[1], args[2], bx, args[5] if len(args) > 5 else None, opt.get("stage", "all"), zfix, l2); json.dump(R, open(args[3], "w"))
    if opt.get("stage") != "z": stats(R)
    else: print("[plan11] 1층 집 바닥 높이", len(R["houses"]), "채")
