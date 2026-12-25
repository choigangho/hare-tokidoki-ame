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
from types import SimpleNamespace
import sys, os, json, math, hashlib
import numpy as np
from shapely.geometry import Polygon, MultiPolygon, LineString, Point, box
from shapely.ops import unary_union
from shapely import constrained_delaunay_triangles

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "mesh")); sys.path.insert(0, HERE)
from glb import Mesh, write_glb, hexc  # noqa: E402

FLOOR, BASE = 2.8, 0.45
T_ROOF = 0.12
BIG = 1e4
PITCH = {"H_roof_kawara_blue": 54.0, "H_roof_kawara_a": 24.0, "H_roof_kawara_b": 24.0, "H_roof_kawara_red": 24.0, "H_roof_slate_a": 21.0, "H_roof_slate_b": 21.0,
         "H_roof_metal_brown": 19.0, "H_roof_metal_blue": 19.0, "H_roof_metal_green": 19.0, "H_roof_tin": 17.0}
EAVE_OV = {"kawara": 0.6, "slate": 0.5, "metal": 0.45, "tin": 0.35}
EXTRA_COLS = {"H_wall_siding_rose": "#e3c9c1", "H_roof_kawara_blue": "#315575", "H_wall_mortar_chalk": "#e1dfd4", "H_roof_kawara_red": "#7a4a3a", "H_roof_metal_green": "#4c5f4f", "H_roof_flat": "#8f8e88", "H_ridge_kawara": "#3e4045",
              "H_parapet_cap": "#9b9891"}
WALLS_OLD = [("H_wall_mortar_a", 3), ("H_wall_mortar_c", 2), ("H_wall_mortar_b", 1.5), ("H_wall_wood_a", 1.5), ("H_wall_wood_b", 1.2), ("H_wall_tin", 0.6)]
# N142 모퉁이에서 8방향으로 보이는 집. 사진의 벽 색에 가장 가까운 재질을 고른다.
# B2099는 신사 옆 텃밭 골목(N032~N035)의 오래된 나무집이다.
FACADE = {"B1968": "H_wall_mortar_chalk", "B2099": "H_wall_wood_a", "B2104": "H_wall_wood_b", "B2117": "H_wall_siding_rose", "B2332": "H_wall_mortar_chalk", "B2338": "H_wall_mortar_chalk", "B2335": "H_wall_wood_b", "B2336": "H_wall_wood_a",
          "B2340": "H_wall_mortar_b", "B2343": "H_wall_mortar_c",
          "B1948": "H_wall_mortar_chalk"}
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


CTX_REF = [None]


class Piece:
    def __init__(s, poly, shape, ze, mat, u, main_c=None, z_top=None, eave_ov=None):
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
                s.planes.append((Plane(n * tn, ze - tn * float(n @ a)), a, b, n, eave_ov or EAVE_OV[fam]))
            else:
                s.walls.append((a, b, n, 0.35 if shape == "gable" else 0.12))
        if not s.planes:                                                      # 박공인데 처마 변이 못 잡힘(정사각 조각) → 모임
            s.__init__(poly, "hip", ze, mat, u); return
        # 처마가 걷는 통로(면 + 0.3 ~ + 1.95)에 걸리면 그 변 내밀기를 2 cm 로(골목 위로 낮게 나온 처마·물받이)
        if CTX_REF[0] is not None:
            def _hit(a, b, n, ov, zlo, zhi):
                d_ = (b - a) / max(np.linalg.norm(b - a), 1e-9) * (ov + 0.1)
                strip = Polygon([a - d_, b + d_, b + d_ - n * ov, a - d_ - n * ov]).buffer(0)       # 모서리(두 처마가 만나는 곳)까지
                return CTX_REF[0].blocked(strip, zlo, zhi)
            s.planes = [(pl, a, b, n, (0.02 if _hit(a, b, n, ov, ze - ov * tn - T_ROOF - 0.2, ze + 0.2) else ov)) for (pl, a, b, n, ov) in s.planes]
            s.walls = [(a, b, n, (0.02 if _hit(a, b, n, ov, ze - T_ROOF - 0.2, ze + 3.0) else ov)) for (a, b, n, ov) in s.walls]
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


def closed_storeys(mesh, material, footprint, pieces, floor, stats, spans):
    """처마 높이가 바뀔 때마다 위층의 윤곽을 새로 만든다. 변을 따로 반올림하지 않는다."""
    from shapely.geometry.polygon import orient
    from shapely import set_precision
    levels = [(round(q.ze, 4), set_precision(q.poly, .001)) for q in pieces]
    heights = sorted({h for h, _ in levels} | {round(floor + FLOOR, 4)})
    lower = floor
    shell = previous = set_precision(footprint, .001)
    for index, top in enumerate(heights):
        if index == 0:
            outline = previous
        else:
            core = unary_union([poly for h, poly in levels if h >= top])
            # 기존 창과 발코니를 받치는 바깥 벽은 그대로 둔다. 지붕과 벽 사이의
            # 좁은 차이만 안으로 채우고, 대지 밖으로 돌출한 지붕 밑은 처마로 닫는다.
            strips = [LineString([a, b]).buffer(.46, cap_style=2)
                      for a, b, h in spans if round(h, 4) >= top]
            outline = unary_union([core, *strips]).intersection(shell).simplify(.002)
            for tri in tris(core.difference(shell)):
                up_tri(mesh, "H_soffit", tri, [top]*3, down=True)
            for tri in tris(outline.difference(core)):
                up_tri(mesh, "H_roof_flat", tri, [top]*3)
            # 지붕 아래의 오목한 모서리도 위·아래에서 빛이 새지 않도록 덮는다.
            for slab, down in [(previous.difference(outline), False), (outline.difference(previous), True)]:
                for tri in tris(slab):
                    up_tri(mesh, "H_soffit" if down else "H_roof_flat", tri, [lower]*3, down=down)
        for face in polys(outline):
            shape = orient(face)
            for ring in [shape.exterior, *shape.interiors]:
                coords = np.asarray(ring.coords)
                for a, b in zip(coords, coords[1:]):
                    wall_quad(mesh, material, a, b, lower, lower, top, top)
        stats["closed_levels"] = stats.get("closed_levels", 0) + 1
        lower, previous = top, outline


def build(D, OUT, *, close_storeys=False):
    LK = json.load(open(os.path.join(D, "house_look.json")))["houses"]
    from dem import Ground
    GR = Ground(os.path.join(D, "base.json"))
    PD = {h["id"]: h for h in json.load(open(os.path.join(D, "pads.json")))["houses"]}
    import passages
    for p_ in passages.apply(PD, LK): print("[house_roofs] 통로: %s 깎음(이웃 %s)" % (p_["a"], p_["b"]))   # 집 사이 틈 → 통로
    import c1edits; c1edits.apply(PD, LK)                                    # C1 골목 동선 v2: B2386 2층 북쪽·B2392 북벽·B2385 현관
    M = Mesh(); stats = dict(houses=0, pieces=0, fill=0, win=0, door=0, stoop=0, ac=0, lpg=0, balcony=0, gutter=0)
    import random
    from layers_common import surface_fns
    import house_dress
    LJ = json.load(open(os.path.join(D, "lanes_l2.json" if os.path.exists(os.path.join(D, "lanes_l2.json")) else "lanes.json")))
    HP = {}
    for h_ in PD.values():
        q_ = Polygon(h_["poly"]).buffer(0)
        if not q_.is_empty: HP[h_["id"]] = q_
    # 걷는 자리 조각(walk_check.py 와 같은 묶음)
    from layers_common import P_ as LP_
    import story_bld
    fw = surface_fns(D, LJ)
    zones = [(unary_union([LP_(p) for p in LJ["lane"] if p.get("kind") != "side"] + [LP_(p) for p in LJ["road"]] + [LP_(p) for p in LJ.get("crossings", [])]), lambda x, y: fw(x, y)),
             (unary_union([LP_(p) for p in LJ["lane"] if p.get("kind") == "side"]), lambda x, y: float(GR.z(x, y)[0]))]
    for h_ in PD.values():
        d_ = h_.get("door")
        if not d_: continue
        if d_.get("stair"):
            s_ = d_["stair"]; s0 = np.asarray(s_["s0"]); up = np.asarray(s_["up"]); run = s_["nst"] * s_["tread"]
            zones.append((Polygon(s_["poly"]).buffer(0), lambda x, y, s0=s0, up=up, run=run, a=s_["z0"], b=s_["z1"]: a + (b - a) * float(np.clip(((x - s0[0]) * up[0] + (y - s0[1]) * up[1]) / run, 0, 1))))
            zones.append((Polygon(s_["landing"]).buffer(0), lambda x, y, z_=h_["z"]: z_))
        if d_.get("bridge"): zones.append((Polygon(d_["bridge"]).buffer(0), lambda x, y, z_=d_["z"]: z_))
    for st in story_bld.SITES:
        for e in st.get("extra", []):
            if e["kind"] != "stair": continue
            ls = LineString(e["pts"]); z0_, z1_ = e["z"]
            zones.append((ls.buffer(e["w"] / 2, cap_style=2), lambda x, y, ls=ls, a=z0_, b=z1_: a + (b - a) * ls.project(Point(x, y)) / ls.length))
    CTX = house_dress.Ctx(fw, lambda x, y: float(GR.z(x, y, smooth=False)[0]), HP, zones); CTX_REF[0] = CTX
    CTX.road = unary_union([LP_(p) for p in LJ["road"]])                     # 가게 앞면(storefront.py): 찻길에 면한 벽 찾기
    CTX.shops = []
    for o in LK:
        h = PD[o["id"]]; g = Polygon(h["poly"]).buffer(0)
        if g.geom_type != "Polygon": g = max(g.geoms, key=lambda q: q.area)
        hsh = int(hashlib.md5(o["id"].split(".")[0].encode()).hexdigest()[:8], 16); r1 = ((hsh >> 5) % 1000) / 1000.0
        z = h["z"]; zf = z + BASE
        mat = o["roof_mat"]; flat = o["shape"] == "flat"
        old = mat in ("H_roof_kawara_a", "H_roof_kawara_b", "H_roof_kawara_red", "H_roof_tin")
        wmat = wchoice(r1, WALLS_RC if flat else (WALLS_OLD if old else WALLS_NEW))
        wmat = FACADE.get(o["id"], wmat)
        # 조각
        PC = []
        if close_storeys and o["id"] == "B1967":
            # N060. 다리와 만나는 문 위에만 맞배를 남긴다. 운동장 쪽은 아래층 기와로 잇는다.
            wmat = "H_wall_mortar_chalk"
            porch = Polygon([(164.02,205.89), (163.78,208.62), (166.04,208.82), (166.28,206.09)])
            PC.append(Piece(porch, "gable", 41.94, "H_roof_kawara_b", (.996, .088)))
            # N062. 전망 참을 마주 보는 누런 박공집. 참 쪽 벽선을 앞으로 두고 용마루가 뒤로 뻗는다.
            front = Polygon([(163.4,207.68), (167.0,204.62), (170.6,208.87), (167.0,211.93)])
            PC.append(Piece(front, "gable", 41.36, "H_roof_kawara_b", (.647, .763)))
            # 아래층 기와는 누런 앞벽 뒤에서 시작한다. 앞벽은 사진처럼 난간 밑까지 그대로 내려간다.
            behind = Polygon([(163.4,207.68), (167.0,204.62), (190.,184.8), (215.,214.), (180.,240.), (145.,223.3)])
            PC.append(Piece(g.convex_hull.intersection(behind).convex_hull, "hip", 38.94, "H_roof_kawara_a", (.6494, .7604)))
        elif close_storeys and o["id"] == "B1968":
            # N060·061 270도. 흰 이층은 언덕 쪽 절반뿐이고 나머지는 낮은 함석지붕이다. 폭은 두 사진의 방위로 쟀다.
            along, out = np.array([.645, -.764]), np.array([.764, .645])
            box = lambda a, b, c, d: Polygon([tuple(np.array([153.01, 199.21]) + along * s - out * t) for s, t in ((a, c), (b, c), (b, d), (a, d))])
            PC.append(Piece(box(1.35, 6.5, 0., 3.85), "gable", 43.55, "H_roof_metal_brown", tuple(along)))
            PC.append(Piece(g.difference(box(-1., 6.5, -1., 7.)).convex_hull, "gable", 40.75, "H_roof_metal_brown", tuple(along)))
            PC.append(Piece(box(0., 1.35, 0., 3.85), "gable", 40.75, "H_roof_metal_brown", tuple(along)))
        elif close_storeys and o["id"] == "B1970":
            # N067에서 올려다본 윗집과 N060에서 내려다본 같은 집의 처마 높이.
            # 오목한 집터를 그대로 지붕으로 쓰면 앞쪽 기와 면이 뒤집혀 밑판이 보인다.
            main = Polygon([(162.35,190.59), (165.89,193.69), (160.26,202.23), (154.12,199.47)])
            PC.append(Piece(main, "hip", 39.84, "H_roof_kawara_b", (.6756, -.7373)))
            PC.append(Piece(g.intersection(Polygon([(154,198),(158.4,198),(158.4,202),(154,202)])).convex_hull,
                            "hip", 40.13, "H_roof_kawara_a", (.6756, -.7373)))
        elif close_storeys and o["id"] == "B1997":
            # N067에서 널담 너머로 한 면이 길게 보인다. 아래 점포와 계단은 그대로 둔다.
            canopy = Polygon([(169.87, 192.17), (173.81, 191.2), (174.26, 195.74), (169.96, 195.42)])
            PC.append(Piece(canopy, "gable", zf + FLOOR + o["lift"], "H_roof_metal_blue", (.055, .998)))
        elif close_storeys and o["id"] == "B1948":
            # N084·N065. 덩굴 비탈길 옆의 흰 단층집. 움푹한 집터까지 한 지붕으로 덮고 산울타리 위로 처마를 낸다.
            # 갈림길에 붙은 북쪽만 처마를 접는다.
            CTX_REF[0] = SimpleNamespace(blocked=lambda strip, *_: strip.centroid.y > 200.5)
            roof = Piece(g.convex_hull, "hip", zf + FLOOR, mat, (-.8339, -.5519))
            CTX_REF[0] = CTX
            PC.append(roof)
        elif close_storeys and o["id"] == "B2356":
            # N240~249 윗길에서 눈높이와 처마가 가까우며 용마루까지 기와가 보인다.
            wmat = "H_wall_wood_b"
            PC.append(Piece(g.minimum_rotated_rectangle, "hip", 28.91, "H_roof_kawara_b", (-.74, -.673)))
        elif close_storeys and o["id"] == "B2361":
            # N236. 윗길에서는 처마와 용마루만 보인다. 판화 공방은 아래층으로 내린다.
            # 위층 현관에 붙었던 가게 외벽과 문이 기와를 뚫지 않게 한다.
            axis = (.8667, .4989)
            roof = Polygon([(157.43, 104.12), (159.44, 100.58), (149.39, 94.71), (147.36, 98.32)])
            PC.append(Piece(roof, "gable", 23.32, "H_roof_kawara_b", axis))
        elif close_storeys and o["id"] == "B2375":
            # N148·149. 주차장에서 보이는 좁고 급한 파란 박공과 뒤쪽 낮은 기와를 나눈다.
            # 맞닿는 처마는 위 껍질 계산으로 잇고 기존 문과 집터는 그대로 쓴다.
            wmat = "H_wall_mortar_chalk"
            axis = (-.837, -.547)
            front = Polygon([(175.05,141.62), (177.43,137.84), (167.64,130.99), (164.89,135.01)])
            rear = Polygon([(176.7,137.34), (179.71,132.46), (167.7,124.6), (164.82,129.12)])
            PC.append(Piece(front, "gable", zf+2.82, "H_roof_kawara_blue", axis))
            PC.append(Piece(rear, "hip", zf+2.62, "H_roof_kawara_b", axis))
        elif close_storeys and o["id"] == "B2377":
            # N152. 학교 비탈에 면한 부분만 단층으로 낮추고 뒷길 쪽 주동은 두 층으로 둔다.
            front = Polygon([(200, 142.5), (216, 144.88), (216, 154), (200, 154)])
            PC.append(Piece(g.intersection(front), "gable", zf + 2.17, "H_roof_tin", (.989084, .14735)))
            PC.append(Piece(g.difference(front), "hip", zf + 2 * FLOOR, mat, (.342, -.9397)))
        elif close_storeys and o["id"] == "B2380":
            # N148·149에서 흰집 뒤로 솟던 박공을 낮춘다. 반대쪽 찻집 입구와 툇마루는 그대로 둔다.
            # 주차장 쪽 끝에서도 처마가 내려오도록 긴 지붕의 네 면을 기울인다.
            roof = g.minimum_rotated_rectangle
            PC.append(Piece(roof, "hip", zf + 2 * FLOOR, "H_roof_kawara_b", (1, 0)))
        elif close_storeys and o["id"] == "B2558":
            # N295. 상점가 쪽은 처마가 길과 나란하다. 앞 6m만 맞배를 가로로 돌리고 뒤쪽은 원래 방향으로 둔다.
            axis = (.9291, .3699)
            back = (.3699, -.9291)
            left, right = (249.85, 61.85), (255.25, 64.0)
            strip = Polygon([left, right] + [(x + back[0] * 6, y + back[1] * 6) for x, y in (right, left)])
            strip = strip.buffer(.6, join_style=2)
            PC.append(Piece(g.intersection(strip).convex_hull, "gable", z + 5.93, mat, axis))
            PC.append(Piece(g.difference(strip).minimum_rotated_rectangle, "gable", z + 5.55, mat, (-.3827, .9239)))
        elif flat:
            PC.append(Piece(g.buffer(0.02, join_style=2), "flat", zf + o["floors"] * FLOOR + o.get("lift", 0), mat, (1, 0)))
        else:
            main = max(o["pieces"], key=lambda p: Polygon(p["poly"]).area)
            mc = Polygon(main["poly"]).centroid.coords[0]
            for p in o["pieces"]:
                pg = Polygon(p["poly"]).buffer(0)
                if pg.is_empty or pg.area < 1.0: continue
                ze = zf + p["floors"] * FLOOR + o.get("lift", 0)
                # B2232. 기존 긴 지붕의 끝벽이 새 박공의 기와 위로 솟지 않도록 처마를 낮춘다.
                if close_storeys and o["id"] == "B2232":
                    ze = 36.63
                # N289. 아랫길 현관 높이는 유지하고 윗길 철제 계단참 위에 문과 처마 여유를 둔다.
                if close_storeys and o["id"] == "B2354":
                    ze = z + 8.38
                outside = pg.difference(g.buffer(0.05, join_style=2))
                if not outside.is_empty and outside.area > 0.05 and CTX.blocked(outside.buffer(0.7), ze - 1.0, ze + 3.0):
                    # 조각(볼록 껍질)이 윤곽 밖 골목 쪽으로 나오고 그 골목이 처마 높이 → 윤곽대로 자른 평지붕으로
                    for q in polys(pg.intersection(g)):
                        if q.area > 0.6: PC.append(Piece(q, "flat", ze, "H_roof_flat", (1, 0), z_top=ze + 0.15))
                    stats["clip_flat"] = stats.get("clip_flat", 0) + 1; continue
                if close_storeys and o["id"] == "B2232":
                    # 널담 쪽 벽이 기와 경사면을 뚫지 않도록 끝 두 점을 외벽 바깥으로 뺀다.
                    pg = Polygon([(164.03,188.28) if abs(x-164.1)<.01 else
                                  (165.74,189.12) if abs(x-165.755)<.01 else (x,y)
                                  for x,y in pg.exterior.coords])
                PC.append(Piece(pg, p["shape"], ze, mat if p["shape"] != "shed" or "kawara" not in mat else "H_roof_metal_brown", p["u"], main_c=mc, eave_ov=o.get("eave")))
            cov = unary_union([q.poly for q in PC]) if PC else Polygon()
            for lf in polys(g.difference(cov.buffer(0.05, join_style=2))):        # 자투리 = 한 층 평지붕 덧칸
                lf = lf.buffer(-0.05, join_style=2).buffer(0.1, join_style=2).intersection(g)
                for q in polys(lf):
                    if q.area < 0.6: continue
                    # 북쪽 비탈집의 덧칸은 위층 골목에서 바로 들어가는 현관이다.
                    # 주동 2층과 같은 높이까지 올려 문 중간을 가르던 평지붕을 걷는다.
                    entry = close_storeys and o["id"] == "B2122" and q.distance(Point(h["door"]["at"])) < .08
                    PC.append(Piece(q, "flat", zf + (2 if entry else 1) * FLOOR, "H_roof_flat", (1, 0))); stats["fill"] += 1
        if close_storeys and o["id"] == "B2232":
            # N067 두 방향에서 배수관이 겹치는 모서리. 아래 옆문과 길은 두고
            # 원래 긴 지붕의 교정 쪽 끝에만 낮은 맞배를 교차시킨다.
            end = Polygon([(168.08,189.39), (169.48,186.79), (166.1,184.97), (164.7,187.57)])
            PC.append(Piece(end, "gable", 36.84, "H_roof_kawara_a", (.88,.475)))
        stats["houses"] += 1; stats["pieces"] += len(PC)
        # 지붕 면: 위 껍질
        npipe = [0]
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
                            if abs(za - zb) < 0.02 and L > 0.8:                     # 처마 끝(수평) = 물받이(軒樋): 반원 대신 각진 홈
                                o1, o2 = nn * 0.02, nn * 0.13; zg_ = za - T_ROOF - 0.04
                                M.quad("H_gutter", (*(a + o2), zg_ - 0.1), (*(b + o2), zg_ - 0.1), (*(b + o2), zg_), (*(a + o2), zg_))
                                M.quad("H_gutter", (*(a + o1), zg_ - 0.1), (*(b + o1), zg_ - 0.1), (*(b + o2), zg_ - 0.1), (*(a + o2), zg_ - 0.1))
                                stats["gutter"] += 1
                                # 선홈통(縦樋): 물받이 한쪽 끝 → 가장 가까운 집 모서리 벽 따라 땅까지(집마다 2 개까지)
                                if npipe[0] < 2:
                                    gr_ = np.asarray(g.exterior.coords)[:-1]; cc = gr_[np.argmin(np.hypot(*(gr_ - a).T))]
                                    if np.linalg.norm(cc - a) < 1.3:
                                        gcen = np.asarray(g.centroid.coords[0]); ob = (cc - gcen) / max(np.linalg.norm(cc - gcen), 1e-6)
                                        pc_ = cc + ob * 0.09; zg0 = float(GR.z(pc_[0], pc_[1], smooth=False)[0]); fw_ = CTX.f_walk(pc_[0], pc_[1])
                                        if fw_ is not None: zg0 = fw_
                                        zt = zg_ - 0.45
                                        if zt > zg0 + 1.0 and not CTX.blocked(Point(pc_).buffer(0.12), zg0, zt):
                                            for (dx, dy) in ((1, 0), (0, 1), (-1, 0), (0, -1)):
                                                e1 = np.array([dx, dy]) * 0.035; e2 = np.array([-dy, dx]) * 0.035
                                                M.quad("H_gutter", (*(pc_ + e1 - e2), zg0), (*(pc_ + e1 + e2), zg0), (*(pc_ + e1 + e2), zt), (*(pc_ + e1 - e2), zt))
                                            top_ = a + nn * 0.075
                                            M.quad("H_gutter", (*(pc_ - [0.03, 0]), zt), (*(pc_ + [0.03, 0]), zt), (*(top_ + [0.03, 0]), zg_ - 0.1), (*(top_ - [0.03, 0]), zg_ - 0.1))
                                            M.quad("H_gutter", (*(pc_ + [0, 0.03]), zt), (*(pc_ - [0, 0.03]), zt), (*(top_ - [0, 0.03]), zg_ - 0.1), (*(top_ + [0, 0.03]), zg_ - 0.1))
                                            npipe[0] += 1; stats["pipe"] = stats.get("pipe", 0) + 1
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
        spans = []
        ring = np.asarray(g.exterior.coords)
        if not Polygon(ring).exterior.is_ccw: ring = ring[::-1]
        for a, b in zip(ring[:-1], ring[1:]):
            L = np.linalg.norm(b - a)
            if L < 0.02: continue
            n_ = max(1, int(math.ceil(L / 0.5))); ts = np.linspace(0, 1, n_ + 1)
            ez = [eave_at(a + (b - a) * (t0 + t1) / 2) for t0, t1 in zip(ts[:-1], ts[1:])]
            if close_storeys and L >= 1.2:
                # house_dress와 같은 세 지점을 모두 덮는 변에만 창이 붙는다.
                # 짧은 모서리를 바깥까지 늘리면 벽끝이 처마를 뚫는다.
                supported = min(eave_at(a + (b - a)*t) for t in (.2, .5, .8))
                # 비탈 위 출입문은 변 중앙이 아닌 모서리 쪽에 있어도 문틀 뒤 벽을 남긴다.
                door = h.get("door") or {}
                if door.get("bridge") and LineString([a, b]).distance(Point(door["at"])) < .08:
                    supported = max(ez)
                # B1967 윗문 벽은 박공 윤곽만으로 닫힌다. 바깥 벽을 연장하면 처마를 뚫는다.
                if not (o["id"] == "B1967" and door.get("bridge") and supported > 39.):
                    spans.append((a, b, supported))
            k = 0
            while k < n_:
                e = k
                while e + 1 < n_ and abs(ez[e + 1] - ez[k]) < 0.01: e += 1
                p0, p1 = a + (b - a) * ts[k], a + (b - a) * ts[e + 1]
                # 바깥 = 오른쪽: 반시계 둘레에서 바깥은 진행 방향 오른쪽 → wall_quad 는 두 면 다 그림
                if not close_storeys:
                    wall_quad(M, wmat, p0, p1, zf, zf, ez[k], ez[k])
                wall_quad(M, "H_found", p0, p1, min(lo, z), min(lo, z), zf, zf)
                k = e + 1
        if close_storeys:
            closed_storeys(M, wmat, g, PC, zf, stats, spans)
        # 조각 둘레 벽: 0.5 m 토막마다 밑 = (그 자리 덮는 다른 조각 처마 | 가까운 바깥 벽 윗단 | 1층 바닥) 중 가장 높은 것, 위 = 이 조각 처마
        ext = g.exterior
        for P in ([] if close_storeys else PC):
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
                if CTX.blocked(LineString([a, b]).buffer(0.2, cap_style=2), P.z_top - 0.2, P.z_top + hpar): continue   # 옆 골목이 지붕 높이면 난간벽 없음
                wall_quad(M, "H_parapet", a, b, P.z_top - 0.2, P.z_top - 0.2, P.z_top + hpar, P.z_top + hpar)
                d = b - a; L = np.linalg.norm(d)
                if L < 0.02: continue
                nn = np.array([-d[1], d[0]]) / L * 0.16
                M.quad("H_parapet_cap", (*a, P.z_top + hpar), (*b, P.z_top + hpar), (*(b + nn), P.z_top + hpar), (*(a + nn), P.z_top + hpar))
        # 겉 부품(창·현관·실외기·프로판·발코니) — house_dress.py(v10 make_houses 부품)
        if close_storeys and o["id"] == "B2361":  # 아래층은 Press.gd에서 마감한다.
            continue
        dye_lane = close_storeys and o["id"] == "B2356"
        house_dress.dress(M, CTX, o["id"], g, zf, z, None, eave_at, None if dye_lane else h.get("door"),
                          old, flat, random.Random(hsh), stats, dye_lane=dye_lane)
    plan = json.load(open(os.path.join(HERE, "..", "mesh", "mat_plan.json")))["slots"]
    cols = {}
    for k in M.parts:
        s = plan.get(k); cols[k] = hexc(EXTRA_COLS[k]) if k in EXTRA_COLS else (hexc(s["col"]) if s and "col" in s else (0.6, 0.6, 0.6))
    os.makedirs(OUT, exist_ok=True)
    import chunk_clip                                                  # 열린 조각 밖 집은 안 냄(V11_ALL=1 이면 전체)
    chunk_clip.clip(M, chunk_clip.load_area(D, json.load(open(os.path.join(D, "pads.json")))["houses"]))
    write_glb(os.path.join(OUT, "SM_Houses.glb"), M, cols)
    json.dump(CTX.shops, open(os.path.join(HERE, "data", "shops.json"), "w"), ensure_ascii=False, indent=0)     # 가게 앞면(finish11 이 화분·소품 비킴)
    print("[house_roofs]", stats, "→", OUT)


if __name__ == "__main__":
    D = sys.argv[1] if len(sys.argv) > 2 else os.path.join(HERE, "data")
    build(D, sys.argv[-1])
