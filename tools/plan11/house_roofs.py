"""v11 일반 집 몸·지붕 메시: house_look.json(조각·모양·재질·층수) + pads.json(바닥 높이·문) → SM_Houses.glb.
지붕 = 조각마다 지붕 함수(처마 변에서 올라가는 평면들의 최솟값)의 '위 껍질'.
  - 조각 i 의 면 k 가 보이는 곳 = 면 k 영역 − (다른 조각 j 의 지붕이 더 높은 곳). 그 '더 높은 곳'은 볼록 다각형(반평면 교집합)이라 shapely 로 정확히 뺌
    → ㄱ자·T자 집은 박공 둘이 골(谷)로 만나고, 높은 날개의 박공벽은 낮은 지붕 위로만 드러남.
  - 切妻(박공) = 긴 축에 나란한 변만 처마(비스듬한 변도 처마 = 반쯤 모임), 짧은 변은 박공벽. 寄棟(모임) = 모든 변이 처마.
    片流れ(외쪽) = 큰 조각 반대쪽 긴 변 하나만 처마(낮은 쪽), 나머지 벽. 陸屋根(평지붕) = 윤곽 그대로 판 + 난간벽(パラペット).
  - 조각이 못 덮은 자투리(덮임 < 100 %)는 한 층 높이 평지붕 판으로 덮음(덧댄 칸).
벽 = 실제 윤곽 변(조각 처마 높이 중 가장 높은 것까지), 높은 조각이 낮은 조각과 맞닿는 안쪽 변은 낮은 처마 ~ 높은 처마만.
python3 house_roofs.py [data 폴더] OUT폴더
"""
import sys, os, json, math, hashlib
import numpy as np
from shapely.geometry import Polygon, MultiPolygon, LineString, Point, box
from shapely.ops import unary_union
from shapely import constrained_delaunay_triangles

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "ue")); sys.path.insert(0, HERE)
from glb import Mesh, write_glb, hexc  # noqa: E402

FLOOR, BASE = 2.8, 0.45
T_ROOF = 0.12
BIG = 1e4
PITCH = {"H_roof_kawara_a": 24.0, "H_roof_kawara_b": 24.0, "H_roof_kawara_red": 24.0, "H_roof_slate_a": 21.0, "H_roof_slate_b": 21.0,
         "H_roof_metal_brown": 19.0, "H_roof_metal_blue": 19.0, "H_roof_metal_green": 19.0, "H_roof_tin": 17.0}
EAVE_OV = {"kawara": 0.6, "slate": 0.5, "metal": 0.45, "tin": 0.35}
EXTRA_COLS = {"H_roof_kawara_red": "#7a4a3a", "H_roof_metal_green": "#4c5f4f", "H_roof_flat": "#8f8e88", "H_ridge_kawara": "#3e4045",
              "H_parapet_cap": "#9b9891"}
WALLS_OLD = [("H_wall_mortar_a", 3), ("H_wall_mortar_c", 2), ("H_wall_mortar_b", 1.5), ("H_wall_wood_a", 1.5), ("H_wall_wood_b", 1.2), ("H_wall_tin", 0.6)]
WALLS_NEW = [("H_wall_siding_c", 3), ("H_wall_siding_a", 2), ("H_wall_siding_b", 1.8), ("H_wall_siding_d", 0.8), ("H_wall_tile", 1.0), ("H_wall_mortar_a", 1.2)]
WALLS_RC = [("B_rc", 3), ("H_wall_mortar_c", 1.5), ("H_wall_tile", 1.2), ("H_wall_siding_c", 0.8)]


def polys(g):
    if g is None or g.is_empty: return []
    if isinstance(g, Polygon): return [g]
    return [q for q in getattr(g, "geoms", []) if isinstance(q, Polygon) and not q.is_empty]


def halfplane(n, c):
    """{p : n·p ≥ c} 를 큰 다각형으로."""
    n = np.asarray(n, float); L = np.linalg.norm(n)
    if L < 1e-12: return box(-BIG, -BIG, BIG, BIG) if c <= 0 else Polygon()
    n = n / L; c = c / L; t = np.array([-n[1], n[0]]); o = n * c
    return Polygon([o - t * BIG, o + t * BIG, o + t * BIG + n * BIG, o - t * BIG + n * BIG])


def wchoice(r, table):
    tot = sum(w for _, w in table); x = r * tot
    for k, w in table:
        x -= w
        if x <= 0: return k
    return table[-1][0]


class Plane:
    """z(p) = a·p + b."""
    def __init__(s, a, b): s.a = np.asarray(a, float); s.b = float(b)
    def z(s, p): p = np.asarray(p, float); return p @ s.a + s.b if p.ndim > 1 else float(s.a @ p + s.b)


def tris(poly):
    out = []
    for p in polys(poly):
        for t in getattr(constrained_delaunay_triangles(p), "geoms", []):
            c = np.asarray(t.exterior.coords)[:3]
            if abs((c[1, 0] - c[0, 0]) * (c[2, 1] - c[0, 1]) - (c[1, 1] - c[0, 1]) * (c[2, 0] - c[0, 0])) > 1e-7: out.append(c)
    return out


def up_tri(M, mat, c, zs, down=False):
    a, b, d = [(float(c[i, 0]), float(c[i, 1]), float(zs[i])) for i in range(3)]
    ccw = (c[1, 0] - c[0, 0]) * (c[2, 1] - c[0, 1]) - (c[1, 1] - c[0, 1]) * (c[2, 0] - c[0, 0]) > 0
    if ccw == down: b, d = d, b
    M.tri(mat, a, b, d)


def wall_quad(M, mat, a, b, za0, zb0, za1, zb1):
    """a→b 선분 수직 벽, 바깥 = a→b 진행 방향 오른쪽 한 면만."""
    if max(za1 - za0, zb1 - zb0) < 0.01: return
    A0, B0, B1, A1 = (a[0], a[1], za0), (b[0], b[1], zb0), (b[0], b[1], zb1), (a[0], a[1], za1)
    M.quad(mat, A0, B0, B1, A1)                                            # 한 면: 바깥 = a→b 오른쪽(반시계 둘레면 바깥)


class Piece:
    def __init__(s, poly, shape, ze, mat, u, main_c=None, z_top=None):
        s.poly = poly; s.shape = shape; s.ze = ze; s.mat = mat; s.u = np.asarray(u, float)
        s.planes = []; s.walls = []; s.region = poly; s.ridge = []
        if shape == "flat":
            s.z_top = z_top if z_top is not None else ze + 0.15; return
        fam = "kawara" if "kawara" in mat else ("slate" if "slate" in mat else ("tin" if "tin" in mat else "metal"))
        pitch = math.radians(PITCH.get(mat, 21.0) if shape != "shed" else 13.0); tn = math.tan(pitch)
        ring = np.asarray(poly.exterior.coords)
        if not Polygon(ring).exterior.is_ccw: ring = ring[::-1]
        E = [(ring[i], ring[i + 1]) for i in range(len(ring) - 1) if np.linalg.norm(ring[i + 1] - ring[i]) > 0.05]
        eave = []
        if shape == "shed":
            # 낮은 처마 = 큰 조각 중심에서 가장 먼 긴 변
            cand = sorted(E, key=lambda e: -np.linalg.norm(e[1] - e[0]))[:2]
            mc = np.asarray(main_c if main_c is not None else poly.centroid.coords[0])
            low = max(cand, key=lambda e: np.linalg.norm((e[0] + e[1]) / 2 - mc))
            eave = [low]
        for (a, b) in E:
            d = (b - a) / np.linalg.norm(b - a); par = abs(float(d @ s.u))
            is_eave = (shape == "hip") or (shape == "gable" and par > math.cos(math.radians(58))) or (shape == "shed" and any(a is e[0] for e in eave))
            n = np.array([-d[1], d[0]])                                       # 안쪽(반시계 다각형의 왼쪽)
            if is_eave:
                s.planes.append((Plane(n * tn, ze - tn * float(n @ a)), a, b, n, EAVE_OV[fam]))
            else:
                s.walls.append((a, b, n, 0.35 if shape == "gable" else 0.12))
        if not s.planes:                                                      # 박공인데 처마 변이 못 잡힘(정사각 조각) → 모임
            s.__init__(poly, "hip", ze, mat, u); return
        R = box(-BIG, -BIG, BIG, BIG)
        for (pl, a, b, n, ov) in s.planes: R = R.intersection(halfplane(n, float(n @ a) - ov))
        for (a, b, n, ov) in s.walls: R = R.intersection(halfplane(n, float(n @ a) - ov))
        s.region = R

    def f(s, p):
        if s.shape == "flat": return np.full(len(p), s.z_top) if np.asarray(p).ndim > 1 else s.z_top
        Z = np.stack([pl.z(p) for (pl, *_r) in s.planes]); return Z.min(axis=0)

    def facets(s):
        if s.shape == "flat": return [(s.region, Plane((0, 0), s.z_top))]
        out = []
        for k, (pk, *_r) in enumerate(s.planes):
            F = s.region
            for m, (pm, *_q) in enumerate(s.planes):
                if m == k: continue
                F = F.intersection(halfplane(pm.a - pk.a, pk.b - pm.b))         # pk ≤ pm
                if F.is_empty: break
            if not F.is_empty and F.area > 1e-4: out.append((F, pk))
        return out

    def above(s, pl):
        """이 조각 지붕이 평면 pl 보다 높은 곳(볼록)."""
        if s.shape == "flat":
            H = s.region.intersection(halfplane(-pl.a, pl.b - s.z_top)); return H     # z_top > pl
        H = s.region
        for (pm, *_r) in s.planes:
            H = H.intersection(halfplane(pm.a - pl.a, pl.b - pm.b + 1e-4))
            if H.is_empty: break
        return H


def build(D, OUT):
    LK = json.load(open(os.path.join(D, "house_look.json")))["houses"]
    PD = {h["id"]: h for h in json.load(open(os.path.join(D, "pads.json")))["houses"]}
    from dem import Ground
    GR = Ground(os.path.join(D, "base.json"))
    M = Mesh(); stats = dict(houses=0, pieces=0, fill=0)
    for o in LK:
        h = PD[o["id"]]; g = Polygon(h["poly"]).buffer(0)
        if g.geom_type != "Polygon": g = max(g.geoms, key=lambda q: q.area)
        hsh = int(hashlib.md5(o["id"].split(".")[0].encode()).hexdigest()[:8], 16); r1 = ((hsh >> 5) % 1000) / 1000.0
        z = h["z"]; zf = z + BASE
        mat = o["roof_mat"]; flat = o["shape"] == "flat"
        old = mat in ("H_roof_kawara_a", "H_roof_kawara_b", "H_roof_kawara_red", "H_roof_tin")
        wmat = wchoice(r1, WALLS_RC if flat else (WALLS_OLD if old else WALLS_NEW))
        # 조각
        PC = []
        if flat:
            PC.append(Piece(g.buffer(0.02, join_style=2), "flat", zf + o["floors"] * FLOOR, mat, (1, 0)))
        else:
            main = max(o["pieces"], key=lambda p: Polygon(p["poly"]).area)
            mc = Polygon(main["poly"]).centroid.coords[0]
            for p in o["pieces"]:
                pg = Polygon(p["poly"]).buffer(0)
                if pg.is_empty or pg.area < 1.0: continue
                ze = zf + p["floors"] * FLOOR
                PC.append(Piece(pg, p["shape"], ze, mat if p["shape"] != "shed" or "kawara" not in mat else "H_roof_metal_brown", p["u"], main_c=mc))
            cov = unary_union([q.poly for q in PC]) if PC else Polygon()
            for lf in polys(g.difference(cov.buffer(0.05, join_style=2))):        # 자투리 = 한 층 평지붕 덧칸
                lf = lf.buffer(-0.05, join_style=2).buffer(0.1, join_style=2).intersection(g)
                for q in polys(lf):
                    if q.area < 0.6: continue
                    PC.append(Piece(q, "flat", zf + FLOOR, "H_roof_flat", (1, 0))); stats["fill"] += 1
        stats["houses"] += 1; stats["pieces"] += len(PC)
        # 지붕 면: 위 껍질
        for i, P in enumerate(PC):
            for (F, pl) in P.facets():
                V = F
                for j, Q in enumerate(PC):
                    if j == i: continue
                    Hh = Q.above(pl)
                    if not Hh.is_empty: V = V.difference(Hh)
                    if V.is_empty: break
                if P.shape == "flat": V = V.intersection(P.poly)
                if V.is_empty or V.area < 1e-3: continue
                rm = P.mat
                for c in tris(V):
                    zs = pl.z(c); up_tri(M, rm, c, zs)
                    if P.shape != "flat": up_tri(M, "H_soffit", c, zs - T_ROOF, down=True)
                # 지붕 끝 두께(鼻隠し): 이 면의 경계 중 지붕 덮인 영역 바깥 쪽
                if P.shape != "flat":
                    for vp in polys(V):
                        rc_ = np.asarray(vp.exterior.coords)
                        for a, b in zip(rc_[:-1], rc_[1:]):
                            mid = (a + b) / 2; dvec = b - a; L = np.linalg.norm(dvec)
                            if L < 0.02: continue
                            nn = np.array([dvec[1], -dvec[0]]) / L                  # 바깥(반시계 기준 오른쪽)
                            if not Polygon(rc_).exterior.is_ccw: nn = -nn
                            outside = mid + nn * 0.05
                            if any(Q.region.contains(Point(outside)) and Q.f(outside) >= pl.z(mid) - 0.05 for Q in PC): continue
                            za, zb = pl.z(a), pl.z(b)
                            M.quad("H_fascia", (a[0], a[1], za - T_ROOF - 0.06), (b[0], b[1], zb - T_ROOF - 0.06), (b[0], b[1], zb + 0.01), (a[0], a[1], za + 0.01))
                            M.quad("H_fascia", (b[0], b[1], zb - T_ROOF - 0.06), (a[0], a[1], za - T_ROOF - 0.06), (a[0], a[1], za + 0.01), (b[0], b[1], zb + 0.01))
        # 용마루(같은 조각 안 두 처마 평면이 만나는 선 = 마루·모임 마루): 두 평면이 같은 직선을, 둘이 다른 평면들보다 낮은 영역으로 자름
        for P in PC:
            if P.shape in ("flat", "shed"): continue
            n_pl = len(P.planes)
            for x in range(n_pl):
                for y in range(x + 1, n_pl):
                    pk, pm = P.planes[x][0], P.planes[y][0]
                    dA = pk.a - pm.a; nd = np.linalg.norm(dA)
                    if nd < 1e-9: continue
                    o_ = dA * (pm.b - pk.b) / (nd * nd); t_ = np.array([-dA[1], dA[0]]) / nd
                    line = LineString([o_ - t_ * 500, o_ + t_ * 500])
                    Rg = P.region
                    for w_ in range(n_pl):
                        if w_ in (x, y): continue
                        po = P.planes[w_][0]; Rg = Rg.intersection(halfplane(po.a - pk.a, pk.b - po.b - 1e-4))
                        if Rg.is_empty: break
                    if Rg.is_empty: continue
                    seg = line.intersection(Rg)
                    for Q in PC:
                        if Q is P or seg.is_empty: continue
                        H = Q.above(pk)
                        if not H.is_empty: seg = seg.difference(H.buffer(0.05))
                    for kk in ([seg] if isinstance(seg, LineString) else [q for q in getattr(seg, "geoms", []) if isinstance(q, LineString)]):
                        if kk.is_empty or kk.length < 0.25: continue
                        a, b = np.asarray(kk.coords[0]), np.asarray(kk.coords[-1]); za, zb = pk.z(a), pk.z(b)
                        d = (b - a) / np.linalg.norm(b - a); n = np.array([-d[1], d[0]]); w = 0.14 if "kawara" in P.mat else 0.09; hgt = 0.16 if "kawara" in P.mat else 0.06
                        rmat = "H_ridge_kawara" if "kawara" in P.mat else "H_ridge"
                        A0, B0 = a - n * w, b - n * w; A1, B1 = a + n * w, b + n * w
                        M.quad(rmat, (*A0, za - 0.03), (*B0, zb - 0.03), (*B0, zb + hgt), (*A0, za + hgt))
                        M.quad(rmat, (*B1, zb - 0.03), (*A1, za - 0.03), (*A1, za + hgt), (*B1, zb + hgt))
                        M.quad(rmat, (*A0, za + hgt), (*B0, zb + hgt), (*B1, zb + hgt), (*A1, za + hgt))
        # 박공벽·외쪽 옆벽: 조각의 벽 변 위(처마 높이 ~ 지붕 밑)
        for P in PC:
            if P.shape == "flat": continue
            for (a, b, n, ov) in P.walls:
                ts = np.linspace(0, 1, 2)
                # 꺾임점: 처마 평면들이 이 선 위에서 서로 같아지는 곳
                cuts = [0.0, 1.0]
                for x in range(len(P.planes)):
                    for y in range(x + 1, len(P.planes)):
                        pa, pb = P.planes[x][0], P.planes[y][0]
                        fa, fb = pa.z(a) - pb.z(a), pa.z(b) - pb.z(b)
                        if fa * fb < 0: cuts.append(fa / (fa - fb))
                cuts = sorted(set(round(c, 5) for c in cuts))
                pts = [a + (b - a) * t for t in cuts]
                for p0, p1 in zip(pts[:-1], pts[1:]):
                    z0, z1 = P.f(p0) - T_ROOF, P.f(p1) - T_ROOF
                    wall_quad(M, wmat, p0, p1, P.ze, P.ze, z0, z1)
        # 벽: 윤곽 변마다, 덮는 조각 처마 중 가장 높은 것까지(0.5 m 토막으로 나눠 같은 높이끼리 묶음)
        def eave_at(p):
            best = None
            for Q in PC:
                if Q.poly.buffer(0.35).contains(Point(p)):
                    zq = Q.ze if Q.shape != "flat" else Q.z_top - 0.15
                    best = zq if best is None or zq > best else best
            return best if best is not None else zf + FLOOR
        q_ = np.asarray(g.exterior.coords); lo = float(np.min(GR.z(q_[:, 0], q_[:, 1], smooth=False))) - 0.3
        ring = np.asarray(g.exterior.coords)
        if not Polygon(ring).exterior.is_ccw: ring = ring[::-1]
        for a, b in zip(ring[:-1], ring[1:]):
            L = np.linalg.norm(b - a)
            if L < 0.02: continue
            n_ = max(1, int(math.ceil(L / 0.5))); ts = np.linspace(0, 1, n_ + 1)
            ez = [eave_at(a + (b - a) * (t0 + t1) / 2) for t0, t1 in zip(ts[:-1], ts[1:])]
            k = 0
            while k < n_:
                e = k
                while e + 1 < n_ and abs(ez[e + 1] - ez[k]) < 0.01: e += 1
                p0, p1 = a + (b - a) * ts[k], a + (b - a) * ts[e + 1]
                # 바깥 = 오른쪽: 반시계 둘레에서 바깥은 진행 방향 오른쪽 → wall_quad 는 두 면 다 그림
                wall_quad(M, wmat, p0, p1, zf, zf, ez[k], ez[k])
                wall_quad(M, "H_found", p0, p1, min(lo, z), min(lo, z), zf, zf)
                k = e + 1
        # 조각 둘레 벽: 0.5 m 토막마다 밑 = (그 자리 덮는 다른 조각 처마 | 가까운 바깥 벽 윗단 | 1층 바닥) 중 가장 높은 것, 위 = 이 조각 처마
        ext = g.exterior
        for P in PC:
            ztop = P.ze if P.shape != "flat" else P.z_top - 0.15
            rr = np.asarray(P.poly.exterior.coords)
            if not Polygon(rr).exterior.is_ccw: rr = rr[::-1]
            for a, b in zip(rr[:-1], rr[1:]):
                L = np.linalg.norm(b - a)
                if L < 0.05: continue
                n_ = max(1, int(math.ceil(L / 0.5))); ts = np.linspace(0, 1, n_ + 1); bots = []
                for t0, t1 in zip(ts[:-1], ts[1:]):
                    mid = a + (b - a) * (t0 + t1) / 2; pm = Point(mid); cand = []
                    for Q in PC:
                        if Q is not P and Q.poly.buffer(0.05).contains(pm): cand.append(Q.ze if Q.shape != "flat" else Q.z_top - 0.15)
                    if ext.distance(pm) < 0.4: cand.append(eave_at(np.asarray(ext.interpolate(ext.project(pm)).coords[0])))
                    if not cand: cand.append(zf if g.buffer(0.4).contains(pm) else ztop)
                    bots.append(max(cand))
                k = 0
                while k < n_:
                    e = k
                    while e + 1 < n_ and abs(bots[e + 1] - bots[k]) < 0.01: e += 1
                    if bots[k] < ztop - 0.05:
                        wall_quad(M, wmat, a + (b - a) * ts[k], a + (b - a) * ts[e + 1], bots[k], bots[k], ztop, ztop)
                    k = e + 1
        # 평지붕 난간벽(윤곽 바깥 변만)
        for P in PC:
            if P.shape != "flat": continue
            hpar = 0.55 if P.mat == "H_roof_flat" and flat else 0.18
            rr = np.asarray(P.poly.exterior.coords)
            for a, b in zip(rr[:-1], rr[1:]):
                mid = (a + b) / 2
                if not g.exterior.buffer(0.2).contains(Point(mid)): continue
                if any(Q is not P and Q.shape != "flat" and Q.region.contains(Point(mid)) and Q.f(mid) > P.z_top + hpar for Q in PC): continue
                wall_quad(M, "H_parapet", a, b, P.z_top - 0.2, P.z_top - 0.2, P.z_top + hpar, P.z_top + hpar)
                d = b - a; L = np.linalg.norm(d)
                if L < 0.02: continue
                nn = np.array([-d[1], d[0]]) / L * 0.16
                M.quad("H_parapet_cap", (*a, P.z_top + hpar), (*b, P.z_top + hpar), (*(b + nn), P.z_top + hpar), (*(a + nn), P.z_top + hpar))
        # 문(블록아웃 판, 다음 단계에서 현관 부품으로)
        d = h.get("door")
        if d:
            a = np.asarray(d["at"]); bq = np.asarray(d["lane_at"]); v = bq - a
            if np.linalg.norm(v) > 0.05:
                v /= np.linalg.norm(v); t = np.array([-v[1], v[0]]) * 0.45; p0 = a + v * 0.03; zd = d.get("z", z)
                M.quad("H_door", (*(p0 - t), zd + 0.02), (*(p0 + t), zd + 0.02), (*(p0 + t), zd + 2.0), (*(p0 - t), zd + 2.0))
    plan = json.load(open(os.path.join(HERE, "..", "ue", "mat_plan.json")))["slots"]
    cols = {}
    for k in M.parts:
        s = plan.get(k); cols[k] = hexc(EXTRA_COLS[k]) if k in EXTRA_COLS else (hexc(s["col"]) if s and "col" in s else (0.6, 0.6, 0.6))
    os.makedirs(OUT, exist_ok=True)
    write_glb(os.path.join(OUT, "SM_Houses.glb"), M, cols)
    print("[house_roofs]", stats, "→", OUT)


if __name__ == "__main__":
    D = sys.argv[1] if len(sys.argv) > 2 else os.path.join(HERE, "data")
    build(D, sys.argv[-1])
