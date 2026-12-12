"""땅 가장자리를 격자 말고 정확한 선으로(사용자 2026-12-12 13:19 KST 결정).

격자(0.5 m)는 '어디가 무엇인지'와 法面 모양 계산에만 쓰고, 보이는 땅은
  1) 조성 건마다 정확한 모양(다각형·길 띠 = 끝 납작)을 놓인 순서대로 잘라(앞 것이 이김) 서로 안 겹치게,
  2) 그 경계선 전부를 끊김 없는 선 그물로 묶어(node) 제약 삼각분할(triangle),
  3) 삼각형마다 주인 = 그 건(높이 = 건 높이·길 선 높이) 또는 바깥(높이 = 격자 땅, 건 칸은 가까운 바깥 칸 값으로 메움),
  4) 경계선 토막마다 옹벽인지(높이 차 > 0.35 m 이고 격자에서 옹벽 칸이거나 두 건 사이) 法面인지 판정:
     法面 쪽 경계 정점은 바깥 높이를 건 높이에 붙임(이어짐), 옹벽 쪽은 끊고 세로 면(옹벽 면)을 따로 세움.
결과: 삼각형(설계 좌표) + 칸 종류 + 옹벽 선 목록. 옹벽 선은 3층이 그대로 받는 '정확한 선'.
"""
import numpy as np
from scipy import ndimage

BLEND = 0.35


def _shape(op):
    from shapely.geometry import Polygon, LineString
    if op.poly is not None:
        return Polygon(np.asarray(op.poly, float)[:, :2]).buffer(0)
    P = np.asarray(op.line, float)
    return LineString(P[:, :2]).buffer(op.hw, cap_style=2, join_style=1)


def _z_of(op, x, y):
    if op.poly is not None or op.line is None: return float(op.z)
    P = np.asarray(op.line, float); best = (1e18, P[0, 2])
    for a, b in zip(P, P[1:]):
        d = b[:2] - a[:2]; L2 = max(float(d @ d), 1e-12)
        t = min(1.0, max(0.0, ((x - a[0]) * d[0] + (y - a[1]) * d[1]) / L2))
        r = (x - a[0] - t * d[0]) ** 2 + (y - a[1] - t * d[1]) ** 2
        if r < best[0]: best = (r, a[2] + t * (b[2] - a[2]))
    return float(best[1])


def build(L, box, max_area=0.5):
    from shapely.geometry import box as sbox, Point, LineString, MultiLineString
    from shapely.ops import unary_union
    from shapely.strtree import STRtree
    import triangle as tr
    B = sbox(box[0], box[2], box[1], box[3])
    placed = [k for k, op in enumerate(L.ops) if (L.owner == k).any()]
    shapes, used = [], None
    keeps = [(_shape(o), set(getattr(o, "clip", ()))) for o in L.ops if o.kind == "keepout" and getattr(o, "clip", ())]
    for k in placed:                                     # 놓인 순서대로, 앞 것이 이김
        g = _shape(L.ops[k]).intersection(B)
        for kg, cl in keeps:
            if L.ops[k].kind in cl: g = g.difference(kg)
        if used is not None: g = g.difference(used)
        if g.is_empty or g.area < 0.2: continue
        g = g.buffer(0)
        used = g if used is None else unary_union([used, g])
        polys = [p for p in getattr(g, "geoms", [g]) if p.geom_type == "Polygon" and p.area >= 0.2]
        for p in polys: shapes.append((k, p.simplify(0.01)))
    # 선 그물: 모든 경계 + 상자 테두리, 교점에서 끊음
    lines = unary_union([p.exterior for _, p in shapes] + [r for _, p in shapes for r in p.interiors] + [B.exterior])
    segs_xy, chains = [], []
    for ln in getattr(lines, "geoms", [lines]):
        c = np.round(np.asarray(ln.coords)[:, :2], 3); ch = []
        for a, b in zip(c, c[1:]):
            if np.hypot(*(b - a)) > 1e-3: segs_xy.append((tuple(a), tuple(b))); ch.append((tuple(a), tuple(b)))
        if ch: chains.append(ch)
    vid = {}; V = []; S = []
    for a, b in segs_xy:
        for p in (a, b):
            if p not in vid: vid[p] = len(V); V.append(p)
        if vid[a] != vid[b]: S.append((vid[a], vid[b]))
    T = tr.triangulate(dict(vertices=np.asarray(V, float), segments=np.asarray(S, int)), f"pq20a{max_area}")
    PV, TRI = T["vertices"], T["triangles"]
    # 바깥 높이: 건 칸은 가까운 바깥 칸 값으로 메운 격자
    inside = L.owner >= 0
    _, (ji, ii) = ndimage.distance_transform_edt(inside, return_indices=True)
    Hout = ndimage.gaussian_filter(L.H[ji, ii], 0.8)         # 격자 톱니가 法面 면에 비치지 않게 살짝 고름(경계는 핀으로 붙임)
    def bil(H, x, y):
        fx = (x - L.xs[0]) / (L.xs[1] - L.xs[0]); fy = (y - L.ys[0]) / (L.ys[1] - L.ys[0])
        i0 = np.clip(np.floor(fx).astype(int), 0, H.shape[1] - 2); j0 = np.clip(np.floor(fy).astype(int), 0, H.shape[0] - 2)
        u = np.clip(fx - i0, 0, 1); v = np.clip(fy - j0, 0, 1)
        return (H[j0, i0] * (1 - u) * (1 - v) + H[j0, i0 + 1] * u * (1 - v) + H[j0 + 1, i0] * (1 - u) * v + H[j0 + 1, i0 + 1] * u * v)
    tree = STRtree([p for _, p in shapes])
    cen = PV[TRI].mean(1)
    region = np.full(len(TRI), -1)
    for t, c in enumerate(cen):
        for qi in tree.query(Point(c)):
            if shapes[qi][1].contains(Point(c)): region[t] = qi; break
    # 경계 토막 판정: 옹벽 / 法面(이어짐)
    wall_grid = ndimage.binary_dilation(L.walls, iterations=1)
    def cell(x, y):
        i = int(round((x - L.xs[0]) / (L.xs[1] - L.xs[0]))); j = int(round((y - L.ys[0]) / (L.ys[1] - L.ys[0])))
        return min(max(j, 0), L.H.shape[0] - 1), min(max(i, 0), L.H.shape[1] - 1)
    def side_z(x, y):
        """점의 주인(건 번호 또는 -1)과 높이."""
        pt = Point(x, y)
        for qi in tree.query(pt):
            if shapes[qi][1].contains(pt): return qi, _z_of(L.ops[shapes[qi][0]], x, y)
        return -1, float(bil(Hout, np.array([x]), np.array([y]))[0])
    walls, pins, seams = [], {}, []
    cls = []                                              # (a, b, iswall, r1, r2) 줄(chain)마다
    for ch in chains:
        row = []
        for (a, b) in ch:
            a = np.array(a); b = np.array(b); d = b - a; Ls = np.hypot(*d)
            n = np.array([-d[1], d[0]]) / Ls; m = (a + b) / 2
            r1, z1 = side_z(*(m + n * 0.05)); r2, z2 = side_z(*(m - n * 0.05))
            if r1 == r2 or (r1 < 0 and r2 < 0): row.append(None); continue
            STEPK = ("doorpad", "approach", "landing")
            if any(r >= 0 and L.ops[shapes[r][0]].kind in STEPK for r in (r1, r2)):
                iswall = False                            # 문 앞 판·진입로·이음판 둘레 턱 = 계단 옆면·문턱(옹벽 아님, 2·5층 몫)
            elif r1 >= 0 and r2 >= 0:
                iswall = abs(z1 - z2) > BLEND
            else:
                zin = z1 if r1 >= 0 else z2; zo = z2 if r1 >= 0 else z1
                j, i = cell(*(m + (n if r1 < 0 else -n) * 0.35))
                iswall = abs(zin - zo) > BLEND and bool(wall_grid[j, i])
            row.append([a, b, iswall, r1, r2, Ls])
        # 한 줄 안에서 1 m 안 되는 옹벽/法面 토막이 반대 종류 사이에 끼면 이웃을 따름(격자 칸 판정의 잔떨림)
        for _ in range(2):
            i = 0
            while i < len(row):
                if row[i] is None: i += 1; continue
                j = i
                while j + 1 < len(row) and row[j + 1] is not None and row[j + 1][2] == row[i][2]: j += 1
                Lrun = sum(row[k][5] for k in range(i, j + 1))
                prev = row[i - 1] if i > 0 else None; nxt = row[j + 1] if j + 1 < len(row) else None
                if Lrun < 1.0 and prev is not None and nxt is not None and prev[2] == nxt[2] != row[i][2]:
                    for k in range(i, j + 1): row[k][2] = prev[2]
                i = j + 1
        cls += [r for r in row if r is not None]
    for a, b, iswall, r1, r2, _L in cls:
        seams.append((tuple(a), tuple(b), iswall))
        if iswall:
            walls.append((tuple(a), tuple(b)))
        elif (r1 < 0) != (r2 < 0):                        # 法面 쪽: 바깥 정점을 건 높이에 붙임
            rr = r1 if r1 >= 0 else r2
            for p in (tuple(np.round(a, 3)), tuple(np.round(b, 3))): pins.setdefault(p, rr)
    # 삼각형 꼭짓점 높이
    tri_xyz = np.zeros((len(TRI), 3, 3))
    for t, (tri, rg) in enumerate(zip(TRI, region)):
        for c_, vi in enumerate(tri):
            x, y = PV[vi]
            if rg >= 0: z = _z_of(L.ops[shapes[rg][0]], x, y)
            else:
                p = tuple(np.round((x, y), 3))
                z = _z_of(L.ops[shapes[pins[p]][0]], x, y) if p in pins else float(bil(Hout, np.array([x]), np.array([y]))[0])
            tri_xyz[t, c_] = (x, y, z)
    # 틈 메움(일반): 두 삼각형이 나눠 쓰는 변에서 꼭짓점 높이가 다르면 그 사이 세로 면. 옹벽 선 위면 옹벽 면으로
    from collections import defaultdict
    E = defaultdict(list)
    for t, tri in enumerate(TRI):
        for c_ in range(3):
            i0, i1 = int(tri[c_]), int(tri[(c_ + 1) % 3])
            key = (min(i0, i1), max(i0, i1))
            E[key].append({i0: tri_xyz[t, c_, 2], i1: tri_xyz[t, (c_ + 1) % 3, 2]})
    wl_ = MultiLineString([LineString([a, b]) for a, b in walls]) if walls else None
    wall_quads, seam_quads = [], []
    for (i0, i1), lst in E.items():
        if len(lst) != 2: continue
        za0, za1 = lst[0][i0], lst[0][i1]; zb0, zb1 = lst[1][i0], lst[1][i1]
        if max(abs(za0 - zb0), abs(za1 - zb1)) <= 0.005: continue
        p0, p1 = PV[i0], PV[i1]
        quad = [[*p0, za0], [*p1, za1], [*p1, zb1], [*p0, zb0]]
        isw = wl_ is not None and wl_.distance(Point((p0 + p1) / 2)) < 0.01
        (wall_quads if isw else seam_quads).append(quad)
    kinds = [L.ops[shapes[r][0]] if r >= 0 else None for r in region]
    wl = MultiLineString([LineString([a, b]) for a, b in walls]) if walls else None
    merged = unary_union(wl) if wl is not None else None
    from shapely.ops import linemerge
    runs = list(getattr(linemerge(merged), "geoms", [linemerge(merged)])) if merged is not None else []
    meta = []
    for r in runs:
        c = np.asarray(r.coords)[:, :2]; seglen = np.hypot(*np.diff(c, axis=0).T); Lr = float(seglen.sum())
        i = int(np.argmax(seglen)); a, b = c[i], c[i + 1]; d = b - a; n = np.array([-d[1], d[0]]) / max(np.hypot(*d), 1e-9); m = (a + b) / 2
        r1, z1 = side_z(*(m + n * 0.05)); r2, z2 = side_z(*(m - n * 0.05))
        k1 = L.ops[shapes[r1][0]].kind if r1 >= 0 else "바깥"; k2 = L.ops[shapes[r2][0]].kind if r2 >= 0 else "바깥"
        meta.append(dict(L=round(Lr, 2), sides="/".join(sorted([k1, k2])), dz=round(abs(z1 - z2), 2), at=[round(float(m[0]), 1), round(float(m[1]), 1)]))
    return dict(meta=meta, tri=tri_xyz, region=region, ops=kinds, shapes=shapes, wall_quads=wall_quads, seam_quads=seam_quads,
                wall_runs=[np.asarray(r.coords).tolist() for r in runs], label_at=lambda x, y: L.label[cell(x, y)])
