"""v11 결과 묶기 + 블록아웃 glb: plan11 결과 파일들 → world_v11.json(한 파일 묶음) + Godot 마을이 읽는 SM_*.glb(같은 이름·재질 칸).
읽는 것(tools/terrain/data/): base.json·base_dem.npz(땅), lanes.json(골목·찻길·선로·건널목·사잇길 면, 가운데선), houses.json(벽 없는 지붕),
  pads.json(집 단·문), walls_v11.json(옹벽 줄·두 단), lane_net.json(골목 뼈·계단 토막), channel_v11.json(덮인 물길).
만드는 것(OUT/):
  SM_Terrain.glb   1 m 땅 격자(T_ground). 집 단·길 밑은 그 면보다 살짝 내려서 안 뚫고 나옴. 열린 물길·굴 입구 구덩이는 파냄.
  SM_Paths.glb     길 면: 찻길(asphalt)·골목(roji)·사잇길(informal)·건널목(station_tile)·선로 자갈(S_gravel)+레일, 계단(conc_stair 단마다 디딤 + 챌판),
                   집 단 윗면(T_terrace), 가장자리마다 0.6 m 치마(공중에 뜬 판처럼 안 보이게).
  SM_Walls.glb     옹벽 줄(높이 2 m 넘으면 間知石 W_kenchi, 밑은 막돌 W_ishizumi, 집 사이·맞벽은 W_rc) 앞면 + 높은 쪽으로 1 m 갓(땅 격자 틈 덮음), 두 단은 단마다.
  SM_Houses.glb    집 블록아웃: 몸(벽 재질 해시로) 밑동(H_found)은 집 밑 가장 낮은 땅까지, 지붕은 박공(긴 축)/평지붕(堅ろう 3102).
  SM_Story.glb     이야기 건물 8곳(story_bld.py: 학교·신사·사진관·찻집·목욕탕·여관·아파트·霧屋) — 일반 집에서 빠짐.
  SM_Buildings.glb 벽 없는 지붕(승강장 지붕 등) 판 + 물길 굴(W_tunnel·W_tunnel_floor) + 물길 옆벽(W_rc)·뚜껑(W_ditch_lid).
좌표 m(x 동, y 북, z 위, 구간 남서 = 0,0) → glb 는 glb.py 가 Godot 축(x, z, −y)으로.
python3 make_world.py [data 폴더] OUT폴더
"""
import sys, os, json, math, hashlib
from concurrent.futures import ThreadPoolExecutor
import numpy as np
from scipy import ndimage
from scipy.spatial import cKDTree
from shapely.geometry import Polygon, MultiPolygon, LineString, Point, box
from shapely.ops import unary_union
import shapely
from shapely import constrained_delaunay_triangles
from skimage.draw import polygon as rpoly

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "mesh"))
from glb import Mesh, write_glb, hexc  # noqa: E402
from roles import PLAY, ROLES  # noqa: E402
import story_bld  # noqa: E402

FLOOR, BASE, SKIRT, CAP, WALL_T, GAUGE = 2.8, 0.45, 0.6, 1.0, 0.35, 1.067
POOL = ThreadPoolExecutor(os.cpu_count())


def polys(g):
    if g is None or g.is_empty: return []
    if isinstance(g, Polygon): return [g] if g.area > 1e-7 else []     # 전엔 0.01 m² 밑 조각을 버려서 격자 칸·계단 경계 자투리가 구멍이 됨(넓이 구멍 검사)
    return [p for q in getattr(g, "geoms", []) for p in polys(q)]


def P_(d): return Polygon(d["ext"], d["holes"]).buffer(0)


def cr2(a, b): return a[0] * b[1] - a[1] * b[0]


def tris_of(poly, cell):
    """다각형을 cell 격자로 잘라 조각마다 제약 들로네 삼각형(끝이 늘어진 긴 삼각형 없이 고르게 휘게)."""
    out = []
    mnx, mny, mxx, mxy = poly.bounds
    x, y = np.meshgrid(np.arange(math.floor(mnx / cell) * cell, mxx, cell), np.arange(math.floor(mny / cell) * cell, mxy, cell), indexing="ij")
    cells = shapely.box(x.ravel(), y.ravel(), x.ravel() + cell, y.ravel() + cell)
    shapely.prepare(poly)                                            # 닿지 않는 칸이 대부분이라 먼저 빨리 거름
    for piece in spread(shapely.intersection, poly, cells[shapely.intersects(poly, cells)]):
        for p in polys(piece):
            for t in getattr(constrained_delaunay_triangles(p), "geoms", []):
                c = np.asarray(t.exterior.coords)[:3]
                if abs(cr2(c[1] - c[0], c[2] - c[0])) > 1e-6: out.append(c)
    return out


def spread(cut, poly, cells):
    """칸마다 자르는 셈을 여러 코어에 나눔(shapely 는 셈하는 동안 파이썬을 놓아줌). 순서와 결과는 하나씩 할 때와 같음."""
    if len(cells) < 64: return cut(poly, cells)
    parts = np.array_split(cells, min(len(cells) // 16, 8 * (os.cpu_count() or 1)))
    return np.concatenate(list(POOL.map(lambda part: cut(poly, part), parts)))


def add_top(M, mat, poly, zf, cell=1.0):
    for c in tris_of(poly, cell):
        z = zf(c)
        a, b, d = [(c[i, 0], c[i, 1], z[i]) for i in range(3)]
        if cr2(c[1] - c[0], c[2] - c[0]) < 0: b, d = d, b
        M.tri(mat, a, b, d)


def ring_pts(coords, step):
    """고리 점: 꼭짓점은 꼭 지나고 변마다 step 으로 나눔(모서리를 깎아 먹지 않게)."""
    R_ = np.asarray(coords)[:, :2]; Q = [R_[0]]
    for a_, b_ in zip(R_[:-1], R_[1:]):
        k_ = max(1, int(np.ceil(np.linalg.norm(b_ - a_) / step)))
        Q += [a_ + (b_ - a_) * (j / k_) for j in range(1, k_ + 1)]
    return np.asarray(Q)


def add_skirt(M, mat, poly, zf, depth=SKIRT, step=1.0):
    for ring in [poly.exterior] + list(poly.interiors):
        # 둘레 꼭짓점은 꼭 지나고 변마다 step 으로 나눔(전엔 둘레 길이를 step 으로 고르게 → 짧은 둘레(계단 단 띠)는 점 두 개가 한 자리 = 챌판 없음, 단 사이로 하늘)
        Q = ring_pts(ring.coords, step); n = len(Q); z = zf(Q)
        for i in range(n - 1):
            a, b = Q[i], Q[i + 1]
            M.quad(mat, (a[0], a[1], z[i] - depth), (b[0], b[1], z[i + 1] - depth), (b[0], b[1], z[i + 1]), (a[0], a[1], z[i]))
            M.quad(mat, (b[0], b[1], z[i + 1] - depth), (a[0], a[1], z[i] - depth), (a[0], a[1], z[i]), (b[0], b[1], z[i + 1]))


def wall_strip(M, mat, L, top, bot, cap_mat=None, cap=CAP, t=WALL_T, sink=0.3, avoid=None):
    """옹벽: 선 L(높은 쪽 = 왼쪽) 앞면 bot−sink ~ top, 윗면은 높은 쪽으로 cap 만큼 갓."""
    L = np.asarray(L, float); top = np.asarray(top, float); bot = np.asarray(bot, float)
    if len(L) < 2: return
    T = np.gradient(L, axis=0); T /= np.maximum(np.linalg.norm(T, axis=1), 1e-9)[:, None]; N = np.c_[-T[:, 1], T[:, 0]]
    B = L + N * max(cap, t)
    for i in range(len(L) - 1):
        a, b = L[i], L[i + 1]; ba, bb = B[i], B[i + 1]
        M.quad(mat, (a[0], a[1], bot[i] - sink), (b[0], b[1], bot[i + 1] - sink), (b[0], b[1], top[i + 1]), (a[0], a[1], top[i]))
        q = Polygon([a, b, bb, ba])
        if avoid is not None and q.is_valid and q.intersects(avoid):          # 갓(윗면 1 m)이 걷는 면 위로 나오면 그만큼 잘라 냄(높은 쪽에 길이 붙어 낮게 깎인 곳)
            ab = b - a; L2 = max(float(ab @ ab), 1e-12)
            for pp in polys(q.difference(avoid)):
                for c in tris_of(pp, 50):
                    w_ = np.clip(((c[:, 0] - a[0]) * ab[0] + (c[:, 1] - a[1]) * ab[1]) / L2, 0, 1); z_ = top[i] + (top[i + 1] - top[i]) * w_
                    A_, B_, C_ = [(c[k, 0], c[k, 1], z_[k]) for k in range(3)]
                    if cr2(c[1] - c[0], c[2] - c[0]) < 0: B_, C_ = C_, B_
                    M.tri(cap_mat or mat, A_, B_, C_)
            continue
        M.quad(cap_mat or mat, (a[0], a[1], top[i]), (b[0], b[1], top[i + 1]), (bb[0], bb[1], top[i + 1]), (ba[0], ba[1], top[i]))
    for k, s in ((0, 1), (-1, -1)):                                    # 끝 마구리
        a, ba = L[k], B[k]
        M.quad(mat, (a[0], a[1], bot[k] - sink), (a[0], a[1], top[k]), (ba[0], ba[1], top[k]), (ba[0], ba[1], bot[k] - sink))


def prism(M, mat, poly, z0, z1):
    ring = np.asarray(poly.exterior.coords)
    if Polygon(ring).exterior.is_ccw is False: ring = ring[::-1]
    for i in range(len(ring) - 1):
        a, b = ring[i], ring[i + 1]
        M.quad(mat, (a[0], a[1], z0), (b[0], b[1], z0), (b[0], b[1], z1), (a[0], a[1], z1))


def roof(M, mat, poly, z, flat, pitch=24.0, over=0.45):
    if flat:
        add_top(M, mat, poly.buffer(0.15, join_style=2), lambda c: np.full(len(c), z + 0.35), cell=50); prism(M, "H_parapet", poly.buffer(0.15, join_style=2), z, z + 0.45); return
    R = np.asarray(poly.minimum_rotated_rectangle.exterior.coords)[:4]
    e0, e1 = R[1] - R[0], R[2] - R[1]
    if np.linalg.norm(e0) < np.linalg.norm(e1): R = np.roll(R, -1, axis=0); e0, e1 = R[1] - R[0], R[2] - R[1]
    u = e0 / np.linalg.norm(e0); v = e1 / np.linalg.norm(e1); half = np.linalg.norm(e1) / 2 + over
    c = R.mean(0); Lh = np.linalg.norm(e0) / 2 + over; h = half * math.tan(math.radians(pitch))
    p = lambda a, b, zz: (*(c + u * a + v * b), zz)
    M.quad(mat, p(-Lh, -half, z), p(Lh, -half, z), p(Lh, 0, z + h), p(-Lh, 0, z + h))
    M.quad(mat, p(Lh, half, z), p(-Lh, half, z), p(-Lh, 0, z + h), p(Lh, 0, z + h))
    for s in (-1, 1):                                                  # 박공 삼각 벽
        M.tri("H_wall_mortar_a", p(s * (Lh - over), -half + over, z), p(s * (Lh - over), half - over, z), p(s * (Lh - over), 0, z + h - over * math.tan(math.radians(pitch))))
        M.tri("H_wall_mortar_a", p(s * (Lh - over), half - over, z), p(s * (Lh - over), -half + over, z), p(s * (Lh - over), 0, z + h - over * math.tan(math.radians(pitch))))
    M.quad("H_soffit", p(-Lh, -half, z - 0.02), p(-Lh, 0, z + h - 0.02), p(Lh, 0, z + h - 0.02), p(Lh, -half, z - 0.02))
    M.quad("H_soffit", p(Lh, half, z - 0.02), p(Lh, 0, z + h - 0.02), p(-Lh, 0, z + h - 0.02), p(-Lh, half, z - 0.02))


def main():
    D = sys.argv[1] if len(sys.argv) > 2 else os.path.join(HERE, "data"); OUT = sys.argv[-1]; os.makedirs(OUT, exist_ok=True)
    rd = lambda f: json.load(open(os.path.join(D, f)))
    J = rd("base.json"); LJ = rd("lanes_l2.json" if os.path.exists(os.path.join(D, "lanes_l2.json")) else "lanes.json"); R = rd("pads.json"); WV = rd("walls_v11.json"); LN = rd("lane_net.json"); CH = rd("channel_v11.json"); HJ = rd("houses.json")
    from dem import Ground
    GR = Ground(os.path.join(D, "base.json")); dem = J["dem"]; H = GR.H; Hs = GR.Hs
    zdem = lambda A, x, y: ndimage.map_coordinates(A, [np.asarray(y, float) - dem["y0"], np.asarray(x, float) - dem["x0"]], order=1, mode="nearest")
    # ── 면 높이 함수: 가장 가까운 가운데선 표본 ──
    def cl_tree(lines, quant=None):
        X, Z = [], []
        for pts in lines:
            A = np.asarray(pts, float); ls = LineString(A[:, :2]); s = np.r_[0, np.cumsum(np.hypot(*np.diff(A[:, :2], axis=0).T))]
            for t in np.arange(0, ls.length + 1e-6, 0.25):
                p = ls.interpolate(t); X.append((p.x, p.y)); Z.append(np.interp(t, s, A[:, 2]))
        return cKDTree(np.asarray(X)), np.asarray(Z)
    lane_kd, lane_z = cl_tree([e["pts"] for e in LN["edges"]])
    road_kd, road_z = cl_tree([c["pts"] for c in LJ["road_cl"]])
    rail_kd, rail_z = cl_tree([c["pts"] for c in LJ["rail_cl"]])
    def idw(kd, Z, c, k=6):                                          # 가까운 표본 k 개 거리 가중(면이 골판처럼 안 보이게)
        d_, i_ = kd.query(np.asarray(c)[:, :2], k=k); w_ = 1.0 / np.maximum(d_, 0.05) ** 2; return (Z[i_] * w_).sum(1) / w_.sum(1)
    from layers_common import cl_fn as _cl
    import stairs as _stairs
    _fl, _fr = _cl([e["pts"] for e in LN["edges"]]), _cl([c["pts"] for c in LJ["road_cl"]])
    def f_lane(c): c = np.asarray(c); return _fl(c[:, 0], c[:, 1])        # 1층 면 = layers_common 하나(가장 가까운 가운데선에 수직)
    def f_road(c): c = np.asarray(c); return _fr(c[:, 0], c[:, 1])
    def f_rail(c): return idw(rail_kd, rail_z, c) + 0.25
    def f_side(c): c = np.asarray(c); return zdem(Hs, c[:, 0], c[:, 1])
    lane = unary_union([P_(p) for p in LJ["lane"] if p.get("kind") != "side"]); side = unary_union([P_(p) for p in LJ["lane"] if p.get("kind") == "side"])
    road = unary_union([P_(p) for p in LJ["road"]]); rail = unary_union([P_(p) for p in LJ["rail"]]); cross = unary_union([P_(p) for p in LJ.get("crossings", [])])
    # 실측 땅 상자(1 m DEM 이 있는 곳) 밖으로 나간 길은 자름 — 상자 밖은 땅이 없어 허공에 뜸(맥 사진). 상자 밖은 아래 '바깥 땅·바다'.
    BOX = box(-39.5, -39.5, 379.5, 339.5)
    lane, side, road, rail, cross = [g.intersection(BOX) for g in (lane, side, road, rail, cross)]
    # ── 문 가는 길(pads P9): 바깥 계단·층계참·위층 현관 판. 계단 자리는 골목·단 면에서 빼고 따로 단마다 덩어리로 ──
    DSTAIR = [Polygon(h["door"]["stair"]["poly"]).buffer(0) for h in R["houses"] if h["door"] and h["door"].get("stair")]
    DCUT = unary_union(DSTAIR) if DSTAIR else Polygon()                 # 덧버퍼 없이(전엔 0.01 m 넓혀 빼서 계단 둘레에 1 cm 틈 = 넓이 구멍 검사에 걸림)
    DOPEN = unary_union(DSTAIR + [Polygon(h["door"]["bridge"]).buffer(0) for h in R["houses"] if h["door"] and h["door"].get("bridge")]).buffer(0.15) if R["houses"] else Polygon()
    lane = lane.difference(DCUT); side = side.difference(DCUT)
    # ── 계단: 계단 토막마다 단 띠(디딤 폭)로 골목 면을 잘라 단마다 평평 + 챌판 ──
    MP = Mesh(); MB = Mesh(); stair_cut = []; stair_holes = []
    # 골목 면 나눔: 골목 다각형의 칸마다 가장 가까운 골목 뼈(edge) 하나에만 속함(보로노이). 전엔 계단 토막이 둘레 버퍼 안의
    #   다른 골목 면(갈림목·나란한 골목)까지 제 높이로 단을 깔아 → 단 위 1 m 에 또 단(막힘)·솟은 단이 생겼음.
    import shapely as _shp
    vp, vid, vseen = [], [], set()
    for k, e in enumerate(LN["edges"]):
        lse = LineString(np.asarray(e["pts"])[:, :2])
        for t in np.arange(0, lse.length + 1e-6, 0.4):
            q = lse.interpolate(t); key_ = (round(q.x, 3), round(q.y, 3))
            if key_ in vseen: continue                                    # 갈림목에서 겹치는 점은 한 번만(보로노이는 같은 점 둘을 못 받음)
            vseen.add(key_); vp.append(key_); vid.append(k)
    vor = _shp.voronoi_polygons(_shp.MultiPoint(vp), extend_to=box(-200, -200, 600, 600), ordered=True)
    vcells = {}
    for cpoly, k in zip(vor.geoms, vid): vcells.setdefault(k, []).append(cpoly)
    region = {k: unary_union(v).buffer(0.005) for k, v in vcells.items()}
    for ei, e in enumerate(LN["edges"]):
        A = np.asarray(e["pts"]); ls = LineString(A[:, :2]); s = np.r_[0, np.cumsum(np.hypot(*np.diff(A[:, :2], axis=0).T))]
        for sg in e["segs"]:
            if sg["kind"] != "계단": continue
            t0, t1 = sg["t"]; n = sg["steps"]; z0, z1 = sg["z"]; local = lane.intersection(ls.buffer(max(sg["w"], 1.0) / 2 + 2.0, cap_style=2)).intersection(region.get(ei, Polygon()))
            # 단 끝 자리 = 땅 모양(가운데선 높이)이 단 높이마다 닿는 곳(가파른 데는 디딤이 짧고 완만한 데는 길게) → 단이 땅에 안 묻히고 안 뜸
            dz = (z1 - z0) / n
            if sg.get("edges_t"): edges_t = np.asarray(sg["edges_t"])          # stairs.py(1층)가 정한 단 끝 자리 — 면 높이 함수와 같은 자리
            else:
                m_ = (s >= t0 - 1e-6) & (s <= t1 + 1e-6)
                edges_t = _stairs.step_edges(s[m_], A[m_, 2], t0, t1, z0, z1, n)
            # N060·061. 아래 세 단을 지나면 긴 참이 있고 다시 짧은 단이 이어진다.
            # 위아래 접점과 단수는 보존하고 난간과 보행 지도에도 같은 경계선을 넘긴다.
            if e["id"] == "LN036" and n == 47:
                edges_t[-11:-1] = [45.22,45.55,45.86,46.16,46.49,46.81,47.10,48.27,48.64,48.991]
                # 사진의 참은 세 걸음 가까이 길다. 그 위 단들을 조금씩 좁혀 참의 위쪽 끝을 1.6 m 올린다.
                edges_t = np.interp(edges_t,[28.69,30.275,47.10,48.27,49.83],[28.69,30.275,45.5,48.27,49.83])
                sg["edges_t"] = edges_t.tolist()
            # N067 315도. 널담 옆의 긴 참, 다섯 단, 윗집 앞의 짧은 참.
            # 양쪽 접속과 고도는 두고 단 코와 난간이 함께 움직이도록 한다.
            if e["id"] == "LN023" and n == 44:
                edges_t[27:43] = [7.91,8.25,8.58,8.91,9.23,9.55,10.49,10.82,
                                  11.15,11.48,11.81,12.14,13.60,13.99,14.40,14.79]
                sg["edges_t"] = edges_t.tolist()
                # 함석집 지붕으로 파고들던 계단 뒤쪽만 널담 바깥에서 자른다.
                notch = local.intersection(box(169.69,192.82,171.0,194.58))
                stair_cut.append(notch)  # 비워 둔 자리를 골목 포장이 다시 덮지 않도록 한다.
                local = local.difference(notch)
            def nrm_at(t):                                                    # 단 경계선 방향: 그 자리 가운데선 접선의 수직(앞뒤 단이 같은 선을 나눠 씀 → 쐐기 틈 없음)
                q0, q1 = ls.interpolate(max(t - 0.3, 0)), ls.interpolate(min(t + 0.3, ls.length))
                tv = np.array([q1.x - q0.x, q1.y - q0.y]); tv /= max(np.linalg.norm(tv), 1e-9); return np.array([-tv[1], tv[0]]) * 4
            seg_strips = []
            zfloor = min(z0, z1) - 0.3                                           # 단 덩어리 밑 = 토막 가장 낮은 곳 아래(땅을 빼 냈으니 틈으로 하늘이 안 보이게)
            for k in range(n):
                ta, tb = edges_t[k], edges_t[k + 1]
                pa, pb = np.array(ls.interpolate(ta).coords[0]), np.array(ls.interpolate(tb).coords[0]); na, nb = nrm_at(ta), nrm_at(tb)
                strip = Polygon([pa + na, pb + nb, pb - nb, pa - na]).buffer(0).intersection(local)
                if strip.is_empty: continue
                zk = z0 + dz * (k + 1) if dz > 0 else z0 + dz * k                   # 오르면 단 끝 높이, 내리면 다음 단 높이
                for p in polys(strip):
                    add_top(MP, "R_conc_stair", p, lambda c, zk=zk: np.full(len(c), zk), cell=50)
                    add_skirt(MP, "R_conc_stair", p, lambda c, zk=zk: np.full(len(c), zk), depth=zk - zfloor, step=5)
                stair_cut.append(strip); seg_strips.append(strip)
            # 검사: 이 토막 가운데선 t0~t1 사이 골목 면이 단으로 다 덮였나(덮이지 않은 곳 = 땅도 빠져 하늘이 보임)
            cov_ = unary_union(seg_strips).buffer(0.02) if seg_strips else Polygon(); mnx, mny, mxx, mxy = local.bounds if not local.is_empty else (0, 0, 0, 0)
            spots = np.stack(np.meshgrid(np.arange(mnx, mxx, 0.2), np.arange(mny, mxy, 0.2), indexing="ij"), -1).reshape(-1, 2)
            spots = spots[shapely.contains_xy(local, spots)] if len(spots) else spots
            along = shapely.line_locate_point(ls, shapely.points(spots))
            spots = spots[(along > t0 + 0.05) & (along < t1 - 0.05)]
            stair_holes += [(e["id"], round(X_, 1), round(Y_, 1)) for X_, Y_ in spots[~shapely.contains_xy(cov_, spots)]]
    stair_u = unary_union(stair_cut) if stair_cut else Polygon()         # 덧버퍼 없이(1 cm 틈)
    from collections import Counter
    print("[plan11] 계단 덮개 빈 점(0.2 m)", len(stair_holes), Counter(h[0] for h in stair_holes).most_common(8), stair_holes[:5])
    # ── 물길이 땅 위로 열리는 곳: 굴 입구 구덩이(+ 내려가는 점검 계단), 열린 물길(ledge) + 끝 오름 계단 ──
    CP = np.asarray(CH["pts"]); CK = CH["kind"]; CI = np.asarray(CH["invert"]); CG = np.asarray(CH["ground"])
    ic = [i for i, k in enumerate(CK) if k == "culvert"]; il = [i for i, k in enumerate(CK) if k == "ledge"]
    holes = []                                                       # (다각형, 바닥 높이)
    def unit(a, b): v = np.asarray(b, float) - np.asarray(a, float); return v / max(np.linalg.norm(v), 1e-9)
    PT = CH.get("portal")
    if PT:                                                           # 굴 입구 = channel.py 가 1층에서 길 밖 빈 땅에 놓은 구덩이·점검 계단(여기선 읽기만)
        holes.append((Polygon(PT["pit"]), PT["floor"]))
        st = PT["stair"]; stair_in = (np.asarray(st["s0"]), np.asarray(st["v"]), np.asarray(st["n"]), st["z0"], st["z1"], st["nst"])
        holes.append((Polygon(st["poly"]), st["z1"]))
    else: stair_in = None
    stair_out = None
    if len(il) > 1:
        led = LineString(CP[il]).buffer(1.1, cap_style=2); holes.append((led, float(CI[il].min())))
        j = il[-1]; v = unit(CP[il[-2]], CP[j]); n_ = np.array([-v[1], v[0]]); rise = CG[j] - (CI[j] + 0.3); nst = max(1, int(math.ceil(rise / 0.18)))
        s0 = CP[j] + n_ * 0.75; stair_out = (s0, v, n_, CI[j] + 0.3, CG[j], nst)
        holes.append((LineString([s0, s0 + v * nst * 0.28]).buffer(0.6, cap_style=2), CI[j] + 0.3))
    HOLE = unary_union([h for h, _ in holes]) if holes else Polygon()
    def stair_run(M, s0, v, n_, za, zb, nst, w=1.0):
        dz = (zb - za) / nst
        for k in range(nst):
            a = s0 + v * k * 0.28; b = a + v * 0.28; z = za + dz * (k + 1) if dz > 0 else za + dz * k
            q = [a - n_ * w / 2, b - n_ * w / 2, b + n_ * w / 2, a + n_ * w / 2]
            M.quad("R_conc_stair", *[(p[0], p[1], z) for p in q])
            for p1, p2 in ((q[0], q[1]), (q[1], q[2]), (q[2], q[3]), (q[3], q[0])):
                M.quad("R_conc_stair", (p1[0], p1[1], z - abs(dz) - 0.05), (p2[0], p2[1], z - abs(dz) - 0.05), (p2[0], p2[1], z), (p1[0], p1[1], z))
    if stair_in: stair_run(MP, *stair_in)
    if stair_out: stair_run(MP, *stair_out)
    lane, side, road, cross = [g.difference(HOLE) for g in (lane, side, road, cross)]
    # ── 길 면 ──
    import finish_area
    FAr_, _ = finish_area.finish_area(D)                                        # 마감 조각 안 선로는 finish11_more 가 자갈 도상·레일을 얹음 → 바닥은 0.15 낮추고 블록아웃 레일 안 씀
    rail_f = rail.intersection(FAr_) if FAr_ is not None else Polygon()
    rail_o = rail.difference(FAr_) if FAr_ is not None else rail
    def f_rail_low(c): return f_rail(c) - 0.15
    for g, mat, f, cell in ((lane.difference(stair_u), "R_roji", f_lane, 0.8), (side.difference(stair_u), "R_informal", f_side, 0.8),
                            (road, "R_asphalt", f_road, 1.0), (cross, "R_station_tile", f_rail, 1.0), (rail_o, "S_gravel", f_rail, 2.0), (rail_f, "S_gravel", f_rail_low, 2.0)):
        for p in polys(g):
            add_top(MP, mat, p, f, cell); add_skirt(MP, mat, p, f)
    for c in LJ["rail_cl"]:                                             # 레일 두 줄
        A = np.asarray(c["pts"], float)
        if len(A) < 2: continue
        T = np.gradient(A[:, :2], axis=0); T /= np.maximum(np.linalg.norm(T, axis=1), 1e-9)[:, None]; N = np.c_[-T[:, 1], T[:, 0]]
        for s_ in (-GAUGE / 2, GAUGE / 2):
            Q = A[:, :2] + N * s_; z = A[:, 2] + 0.25
            for i in range(len(Q) - 1):
                if Point(Q[i]).within(cross.buffer(0.3)) or not (BOX.contains(Point(Q[i])) and BOX.contains(Point(Q[i + 1]))): continue
                if FAr_ is not None and FAr_.contains(Point(Q[i])): continue
                a, b = Q[i], Q[i + 1]
                MP.quad("H_rail", (a[0], a[1], z[i]), (b[0], b[1], z[i + 1]), (b[0], b[1], z[i + 1] + 0.16), (a[0], a[1], z[i] + 0.16))
                MP.quad("H_rail", (b[0], b[1], z[i + 1]), (a[0], a[1], z[i]), (a[0], a[1], z[i] + 0.16), (b[0], b[1], z[i + 1] + 0.16))
    # 집 단 윗면
    walk = unary_union([lane, side, road, rail, cross])
    pads_u = []
    for h in R["houses"]:
        pad = Polygon(h["pad"]).buffer(0).difference(walk).difference(HOLE).difference(DCUT); body = Polygon(h["poly"]).buffer(0)
        for p in polys(pad.difference(body.buffer(-0.05))):
            add_top(MP, "T_terrace", p, lambda c, z=h["z"]: np.full(len(c), z), cell=3.0); add_skirt(MP, "T_terrace", p, lambda c, z=h["z"]: np.full(len(c), z), depth=0.5, step=2.0)
        pads_u.append(Polygon(h["pad"]).buffer(0))
    for h in R["houses"]:
        d = h["door"]
        if not d: continue
        if d.get("stair"):
            s = d["stair"]; s0 = np.asarray(s["s0"]); up = np.asarray(s["up"]); sd = np.asarray(s["side"]); n = s["nst"]; za, zb = s["z0"], s["z1"]; dz = (zb - za) / n
            for k in range(n):                                       # 아래 끝(골목)에서 문 쪽으로: 단마다 윗면 + 땅까지 덩어리
                a = s0 + up * k * s["tread"]; b = a + up * s["tread"]; zt = za + dz * (k + 1) if dz > 0 else za + dz * k
                if dz < 0: a, b = s0 + up * k * s["tread"], s0 + up * (k + 1) * s["tread"]
                q = [a - sd * s["w"] / 2, b - sd * s["w"] / 2, b + sd * s["w"] / 2, a + sd * s["w"] / 2]; g_ = Polygon(q)
                if not g_.exterior.is_ccw: q = q[::-1]
                MP.quad("R_conc_stair", *[(p[0], p[1], zt) for p in q])
                zlow = min(za, zb) - 0.4
                for p1, p2 in zip(q, q[1:] + q[:1]): MP.quad("R_conc_stair", (p1[0], p1[1], zlow), (p2[0], p2[1], zlow), (p2[0], p2[1], zt), (p1[0], p1[1], zt))
            ld = Polygon(s["landing"]).buffer(0)
            for p in polys(ld.difference(Polygon(h["poly"]).buffer(0))):
                add_top(MP, "R_conc_stair", p, lambda c, z=h["z"]: np.full(len(c), z + 0.01), cell=50); add_skirt(MP, "R_conc_stair", p, lambda c, z=h["z"]: np.full(len(c), z + 0.01), depth=0.6, step=5)
        if d.get("bridge"):                                          # 위층 현관: 골목 높이 판(두께 0.2) — 밑은 비움(집과 옹벽 사이 틈)
            br = Polygon(d["bridge"]).buffer(0).difference(Polygon(h["poly"]).buffer(-0.02))
            for p in polys(br):
                add_top(MP, "R_conc_plain", p, lambda c, z=d["z"]: np.full(len(c), z), cell=50); add_skirt(MP, "R_conc_plain", p, lambda c, z=d["z"]: np.full(len(c), z), depth=0.2, step=5)
    def zlow_(g):
        q = np.asarray(g.exterior.coords); return float(np.min(zdem(H, q[:, 0], q[:, 1])))
    MS, story_out = story_bld.build(R, zlow_)
    # ── 땅(1층) = 실측 땅 − 덮개(걷는 면·집 단·계단·구덩이) — 덮개 가장자리에서 정확히 끊음(1 m 격자로 누르지 않음) ──
    #   전엔 길 둘레 0.6 m 격자 점을 길 밑으로 눌렀음 → 1 m 삼각형이 길 가장자리를 넘어 계단 사이로 풀이 솟음(맥 사진 b17·b20 …).
    #   이제: 덮개 안 칸은 땅 없음, 걸친 칸은 덮개를 뺀 모양으로 잘라 삼각형, 덮개 가장자리는 면 ↔ 땅 높이 차만큼 세운 띠(아래 '가장자리 띠').
    x0, y0 = -40.0, -40.0; nx, ny = 421, 381
    gx, gy = np.meshgrid(x0 + np.arange(nx), y0 + np.arange(ny)); G = zdem(H, gx.ravel(), gy.ravel()).reshape(ny, nx)
    for hp, zb in holes:                                             # 물길 구덩이 둘레 콘크리트 벽(땅 → 바닥)
        for p in polys(hp):
            Q = ring_pts(p.exterior.coords, 0.5); n = len(Q)
            zt = zdem(Hs, Q[:, 0], Q[:, 1]) + 0.1
            for i in range(n - 1):
                if HOLE.buffer(-0.05).contains(Point((Q[i] + Q[i + 1]) / 2)): continue
                a, b = Q[i], Q[i + 1]
                MB.quad("W_rc", (a[0], a[1], zb - 0.2), (b[0], b[1], zb - 0.2), (b[0], b[1], zt[i + 1]), (a[0], a[1], zt[i])); MB.quad("W_rc", (b[0], b[1], zb - 0.2), (a[0], a[1], zb - 0.2), (a[0], a[1], zt[i]), (b[0], b[1], zt[i + 1]))
    # 덮개 조각(가장자리 띠에 면 높이가 필요): (다각형, 면 높이 함수)
    cov = [(g, f) for g, f in ((lane, f_lane), (cross, f_rail), (side, f_side), (road, f_road), (rail, f_rail))]
    for h in R["houses"]:
        cov.append((Polygon(h["pad"]).buffer(0).difference(walk), lambda c, z=h["z"]: np.full(len(c), z)))
        d = h["door"]
        if d and d.get("stair"):
            s_ = d["stair"]; s0 = np.asarray(s_["s0"]); up = np.asarray(s_["up"]); run = s_["nst"] * s_["tread"]
            cov.append((Polygon(s_["poly"]).buffer(0), lambda c, s0=s0, up=up, run=run, za=s_["z0"], zb=s_["z1"]: za + (zb - za) * np.clip(((np.asarray(c)[:, 0] - s0[0]) * up[0] + (np.asarray(c)[:, 1] - s0[1]) * up[1]) / run, 0, 1)))
            cov.append((Polygon(s_["landing"]).buffer(0), lambda c, z=h["z"]: np.full(len(c), z)))
    for sp_, zt in story_bld.CUTS: cov.append((sp_, lambda c, z=zt: np.full(len(c), z)))
    for hp, zb in holes: cov.append((hp, None))                      # 구덩이 둘레는 위 콘크리트 벽
    COVER = unary_union([g for g, _ in cov]).buffer(0)
    MT = Mesh(uv="world")
    from shapely import contains_xy, intersects_xy
    cx, cy = gx[:-1, :-1] + 0.5, gy[:-1, :-1] + 0.5
    band = COVER.boundary.buffer(0.75)                               # 칸 대각 반(0.71) 안 = 덮개 가장자리가 지나는 칸
    on_band = intersects_xy(band, cx.ravel(), cy.ravel()).reshape(cx.shape)
    inside = contains_xy(COVER, cx.ravel(), cy.ravel()).reshape(cx.shape) & ~on_band
    full = ~on_band & ~inside
    V = np.c_[gx.ravel(), gy.ravel(), G.ravel()]
    jj, ii_ = np.nonzero(full); ii = (jj * nx + ii_)
    I = np.c_[ii, ii + 1, ii + nx + 1, ii, ii + nx + 1, ii + nx].reshape(-1, 3)
    MT.grid("T_ground", V, I)
    j, i = np.nonzero(on_band)                                       # 걸친 칸: 칸 − 덮개
    for piece in spread(lambda cover, part: shapely.difference(part, cover), COVER, shapely.box(x0 + i, y0 + j, x0 + i + 1, y0 + j + 1)):
        for p in polys(piece):
            for t in getattr(constrained_delaunay_triangles(p), "geoms", []):
                c = np.asarray(t.exterior.coords)[:3]
                if abs(cr2(c[1] - c[0], c[2] - c[0])) < 1e-6: continue
                z = zdem(H, c[:, 0], c[:, 1]); a_, b_, d_ = [(c[k, 0], c[k, 1], z[k]) for k in range(3)]
                if cr2(c[1] - c[0], c[2] - c[0]) < 0: b_, d_ = d_, b_
                MT.tri("T_ground", a_, b_, d_)
    # ── 가장자리 띠(3층 자동): 덮개 가장자리 중 바깥이 땅인 곳에 면 ↔ 땅 높이 차만큼 세운 띠. 옹벽(walls.py)·집 벽이 있는 자리는 그쪽이 막음 ──
    closed = [LineString(r["line"]) for r in WV["runs"] if r["family"] != "밑동"] + [Polygon(h["poly"]).buffer(0).exterior for h in R["houses"]]
    ctree = __import__("shapely.strtree", fromlist=["STRtree"]).STRtree(closed)
    n_strip = 0; n_cc = 0
    cov_polys = [(pp, ff) for g_, ff in cov for pp in polys(g_)]
    cov_tree = __import__("shapely.strtree", fromlist=["STRtree"]).STRtree([pp for pp, _ in cov_polys])
    for g, f in cov:
        if f is None: continue
        for p in polys(g):
            for ring in [p.exterior] + list(p.interiors):
                Q = ring_pts(ring.coords, 0.5); n = len(Q)
                zs = f(Q); segs = []
                for k in range(n - 1):
                    a, b = Q[k], Q[k + 1]; m = (a + b) / 2; v = b - a; L_ = np.linalg.norm(v)
                    if L_ < 1e-6: continue
                    nrm = np.array([-v[1], v[0]]) / L_
                    o1, o2 = m + nrm * 0.15, m - nrm * 0.15                  # 바깥 = 이 조각 밖 쪽
                    out = o1 if not p.contains(Point(o1)) else (o2 if not p.contains(Point(o2)) else None)
                    if out is None: continue
                    if any(closed[int(q)].distance(Point(m)) < 0.2 for q in ctree.query(Point(m).buffer(0.2))): continue
                    za_, zb_ = float(zs[k]), float(zs[k + 1])
                    if COVER.contains(Point(out)):                            # 바깥이 다른 덮개(단 ↔ 골목 등): 높은 쪽만 아래 덮개 면까지 띠(전엔 없어서 단 끝 밑으로 하늘)
                        oth = [cov_polys[int(q)] for q in cov_tree.query(Point(out)) if cov_polys[int(q)][0].contains(Point(out)) and cov_polys[int(q)][1] is not None]
                        if not oth: continue
                        zo = np.array([np.ravel(ff(np.array([a, b]) + (out - m)))[:2] for _, ff in oth]).min(0)
                        ga_, gb_ = float(zo[0]), float(zo[1])
                        if not (za_ > ga_ + 0.03 or zb_ > gb_ + 0.03): continue
                        ga_, gb_ = min(ga_, za_), min(gb_, zb_); n_cc += 1
                    else:
                        ga_, gb_ = zdem(H, [a[0], b[0]], [a[1], b[1]])
                    if max(abs(ga_ - za_), abs(gb_ - zb_)) < 0.03: continue
                    segs.append((k, a, b, za_, zb_, float(ga_), float(gb_)))
                # 이어진 띠 토막마다 재질 하나(토막 안 가장 높은 차이 0.45 m 넘으면 막돌, 아니면 흙) — 조각마다 바꾸면 얼룩
                runs_, cur = [], []
                for sg_ in segs:
                    if cur and sg_[0] != cur[-1][0] + 1: runs_.append(cur); cur = []
                    cur.append(sg_)
                if cur: runs_.append(cur)
                for run_ in runs_:
                    mat = "W_ishizumi" if max(max(abs(q[5] - q[3]), abs(q[6] - q[4])) for q in run_) > 0.45 else "T_ground"
                    for _, a, b, za_, zb_, ga_, gb_ in run_:
                        MT.quad(mat, (a[0], a[1], min(za_, ga_)), (b[0], b[1], min(zb_, gb_)), (b[0], b[1], max(zb_, gb_)), (a[0], a[1], max(za_, ga_)))
                        MT.quad(mat, (b[0], b[1], min(zb_, gb_)), (a[0], a[1], min(za_, ga_)), (a[0], a[1], max(za_, ga_)), (b[0], b[1], max(zb_, gb_)))
                        n_strip += 1
    print("[plan11] 땅: 통칸", int(full.sum()), "· 걸친 칸", int(on_band.sum()), "· 가장자리 띠", n_strip, "(덮개끼리", n_cc, ")")
    # ── 바깥 땅·바다(1층 배경): 실측 상자 밖 10 m 격자. 높이 = 상자 가장자리 실측 높이에서 이어서
    #   남쪽(바다 쪽)은 내려가 바다 밑으로, 북쪽(산)은 천천히 오름, 동서는 거의 그대로. 상자 가장자리 칸은 1 m 점을 다 써서 금 없이 잇기.
    #   바다 = 높이 0.25 판(BG_river, 충돌 없음). 실측 땅 안 항구(동남쪽 0 m)도 이 판이 덮음.
    BX0, BY0, BX1, BY1 = -40.0, -40.0, 380.0, 340.0; EX = 400.0; ST = 10.0
    def z_out(x, y):
        x = np.asarray(x, float); y = np.asarray(y, float)
        cx_, cy_ = np.clip(x, BX0, BX1), np.clip(y, BY0, BY1)
        w_ = np.clip(np.hypot(x - cx_, y - cy_) / 80.0, 0, 1)            # 멀어질수록 크게 뭉갠 땅(가장자리 높이를 줄무늬로 끌고 나가지 않게)
        e = (1 - w_) * zdem(H, cx_, cy_) + w_ * zdem(HB, cx_, cy_)
        ds, dn = np.maximum(BY0 - y, 0), np.maximum(y - BY1, 0)
        return np.where(ds > 0, np.maximum(e - 0.12 * ds, -4.0), np.minimum(e + 0.15 * dn, e + 70.0))
    HB = ndimage.gaussian_filter(H, 30, mode="nearest")
    xs_ = np.arange(BX0 - EX, BX1 + EX + 1e-6, ST); ys_ = np.arange(BY0 - EX, BY1 + EX + 1e-6, ST); n_ap = 0
    for j in range(len(ys_) - 1):
        for i in range(len(xs_) - 1):
            xa, xb, ya, yb = xs_[i], xs_[i + 1], ys_[j], ys_[j + 1]
            if xa >= BX0 - 1e-6 and xb <= BX1 + 1e-6 and ya >= BY0 - 1e-6 and yb <= BY1 + 1e-6: continue   # 상자 안 = 실측 땅
            def edge(p, q):                                               # 상자 가장자리 위 변이면 1 m 점
                on = (abs(p[0] - q[0]) < 1e-6 and min(abs(p[0] - BX0), abs(p[0] - BX1)) < 1e-6 and BY0 - 1e-6 <= min(p[1], q[1]) and max(p[1], q[1]) <= BY1 + 1e-6) or \
                     (abs(p[1] - q[1]) < 1e-6 and min(abs(p[1] - BY0), abs(p[1] - BY1)) < 1e-6 and BX0 - 1e-6 <= min(p[0], q[0]) and max(p[0], q[0]) <= BX1 + 1e-6)
                k = int(round(max(abs(q[0] - p[0]), abs(q[1] - p[1])))) if on else 1
                return [(p[0] + (q[0] - p[0]) * t / k, p[1] + (q[1] - p[1]) * t / k) for t in range(k)]
            C = [(xa, ya), (xb, ya), (xb, yb), (xa, yb)]
            ring = sum((edge(C[k], C[(k + 1) % 4]) for k in range(4)), [])
            if len(ring) == 4:
                z = z_out([c[0] for c in C], [c[1] for c in C]); a_, b_, c_, d_ = [(C[k][0], C[k][1], z[k]) for k in range(4)]
                MT.quad("T_ground", a_, b_, c_, d_); n_ap += 1; continue
            for t in getattr(constrained_delaunay_triangles(Polygon(ring)), "geoms", []):
                c = np.asarray(t.exterior.coords)[:3]
                if abs(cr2(c[1] - c[0], c[2] - c[0])) < 1e-9: continue
                z = z_out(c[:, 0], c[:, 1]); a_, b_, d_ = [(c[k, 0], c[k, 1], z[k]) for k in range(3)]
                if cr2(c[1] - c[0], c[2] - c[0]) < 0: b_, d_ = d_, b_
                MT.tri("T_ground", a_, b_, d_)
            n_ap += 1
    SEA_Z = 0.25
    FAR = 3000.0                                                     # 바다 판은 멀리까지(바깥 땅 끝 너머로 하늘이 안 비치게, 안개가 가림)
    MT.quad("BG_river", (BX0 - FAR, BY0 - FAR, SEA_Z), (BX1 + FAR, BY0 - FAR, SEA_Z), (BX1 + FAR, BY0 + 60, SEA_Z), (BX0 - FAR, BY0 + 60, SEA_Z))
    MT.quad("BG_river", (BX0 - FAR, BY0 + 60, SEA_Z - 0.5), (BX1 + FAR, BY0 + 60, SEA_Z - 0.5), (BX1 + FAR, BY1 + FAR, SEA_Z - 0.5), (BX0 - FAR, BY1 + FAR, SEA_Z - 0.5))
    MT.quad("BG_river", (260.0, BY0 + 60, SEA_Z), (BX1 + EX, BY0 + 60, SEA_Z), (BX1 + EX, 40.0, SEA_Z), (260.0, 40.0, SEA_Z))
    print("[plan11] 바깥 땅 칸", n_ap, "· 바다 높이", SEA_Z)
    # ── 옹벽 ──
    MW = Mesh()
    WAVOID = unary_union([walk, DCUT] + [Polygon(h["door"]["stair"]["landing"]).buffer(0) for h in R["houses"] if h["door"] and h["door"].get("stair")]).buffer(0)
    FA_, _ = finish_area.finish_area(D)                                          # 마감 조각 안 돌 옹벽은 finish11 이 쌓음
    for r in WV["runs"]:
        if r["family"] == "밑동": continue                               # 집 밑동은 집 몸이 땅까지 내려감
        if FA_ is not None and finish_area.wall_eligible(r) and finish_area.wall_in(r, FA_): continue
        mat = "W_rc" if r["family"] == "맞벽" or r["kind"] == "집 사이" else ("W_kenchi" if r["hmax"] > 2.0 else "W_ishizumi")
        tiers = r["tiers"] or [dict(line=r["line"], top=r["top"], bot=r["bot"])]
        for t in tiers:
            Lt = np.asarray(t["line"], float); keep = np.array([not DOPEN.contains(Point(p)) for p in Lt]) if not DOPEN.is_empty else np.ones(len(Lt), bool)
            i = 0                                                    # 문 계단·건너는 판 자리는 벽을 끊음
            while i < len(Lt):
                if not keep[i]: i += 1; continue
                j = i
                while j + 1 < len(Lt) and keep[j + 1]: j += 1
                if j > i: wall_strip(MW, mat, Lt[i:j + 1], np.asarray(t["top"])[i:j + 1], np.asarray(t["bot"])[i:j + 1], cap_mat="W_kiso" if mat == "W_kenchi" else None, avoid=WAVOID)
                i = j + 1
    # ── 집 ──
    MH = Mesh(); WALLS = ["H_wall_mortar_a", "H_wall_mortar_b", "H_wall_siding_a", "H_wall_siding_b", "H_wall_wood_a", "H_wall_tin"]
    ROOFS = ["H_roof_kawara_a", "H_roof_kawara_b", "H_roof_metal_brown", "H_roof_slate_a", "H_roof_tin"]
    for h in R["houses"]:
        g = Polygon(h["poly"]).buffer(0)
        if g.area < 3 or h["id"] in story_bld.SITE_OF: continue          # 이야기 건물은 story_bld 가 따로(SM_Story)
        hsh = int(hashlib.md5(h["id"].split(".")[0].encode()).hexdigest()[:8], 16)
        rc = str(h.get("ft")) == "3102"; floors = 3 if rc else (2 if g.area > 35 else 1) + (hsh % 5 == 0 and g.area > 60)
        lo = float(np.min(zdem(H, *np.asarray(g.exterior.coords).T))) - 0.3
        z = h["z"]; d = h["door"]
        if d and d.get("kind") == "위층 현관": floors = max(floors, int(math.ceil((d["z"] + 2.4 - (z + BASE)) / FLOOR)))   # 골목 높이 문이 들어갈 만큼 층
        eave = z + BASE + floors * FLOOR
        prism(MH, "H_found", g, min(lo, z), z + BASE)
        prism(MH, "B_rc" if rc else WALLS[hsh % len(WALLS)], g, z + BASE, eave)
        roof(MH, "B_roof" if rc else ROOFS[(hsh // 7) % len(ROOFS)], g, eave, flat=rc or (g.area / max(g.minimum_rotated_rectangle.area, 1e-6) < 0.72))
        if h["door"]:
            a = np.asarray(h["door"]["at"]); b = np.asarray(h["door"]["lane_at"]); v = b - a
            if np.linalg.norm(v) > 0.05:
                v /= np.linalg.norm(v); t = np.array([-v[1], v[0]]) * 0.45; p0 = a + v * 0.03
                zd = h["door"].get("z", z)
                MH.quad("H_door", (*(p0 - t), zd + 0.02), (*(p0 + t), zd + 0.02), (*(p0 + t), zd + 2.0), (*(p0 - t), zd + 2.0))
    # ── 벽 없는 지붕·물길 구조 ──
    for c in HJ.get("canopies", []):
        if c["id"] == "B2325": continue   # 승강장 지붕은 StationRoof.gd
        g = Polygon(c["poly"]).buffer(0); zt = float(np.max(zdem(H, *np.asarray(g.exterior.coords).T))) + 3.0
        add_top(MB, "B_canopy", g, lambda q, zt=zt: np.full(len(q), zt), cell=50); prism(MB, "B_canopy", g, zt - 0.25, zt)
    from layers_common import surface_fns
    _fw = surface_fns(D, LJ); f_walk_pt = lambda p: _fw(float(p[0]), float(p[1]))
    for i in range(len(CP) - 1):
        k = CK[i]; a, b = CP[i], CP[i + 1]; v = b - a; L_ = np.linalg.norm(v)
        if L_ < 1e-6: continue
        v /= L_; n_ = np.array([-v[1], v[0]]); w = {"open": 0.6, "grate": 0.6, "culvert": 1.8, "ledge": 2.2, "covered": 0.9}[k] / 2; za, zb = CI[i], CI[i + 1]
        ga, gb = CH["ground"][i], CH["ground"][i + 1]
        P = lambda p, s, z: (*(p + n_ * s), z)
        if k == "culvert":
            hc = 1.35; MB.quad("W_tunnel_floor", P(a, -w, za), P(b, -w, zb), P(b, w, zb), P(a, w, za))
            MB.quad("W_tunnel_floor", P(a, w - 0.7, za + 0.3), P(b, w - 0.7, zb + 0.3), P(b, w, zb + 0.3), P(a, w, za + 0.3))           # 마른 턱
            for s in (-w, w):
                MB.quad("W_tunnel", P(a, s, za), P(b, s, zb), P(b, s, zb + hc), P(a, s, za + hc)); MB.quad("W_tunnel", P(b, s, zb), P(a, s, za), P(a, s, za + hc), P(b, s, zb + hc))
            MB.quad("W_tunnel", P(a, -w, za + hc), P(a, w, za + hc), P(b, w, zb + hc), P(b, -w, zb + hc)); MB.quad("W_tunnel", P(b, -w, zb + hc), P(b, w, zb + hc), P(a, w, za + hc), P(a, -w, za + hc))
        elif k == "ledge":
            MB.quad("W_ditch_open", P(a, -w, za), P(b, -w, zb), P(b, w - 0.7, zb), P(a, w - 0.7, za))
            MB.quad("W_tunnel_floor", P(a, w - 0.7, za + 0.3), P(b, w - 0.7, zb + 0.3), P(b, w, zb + 0.3), P(a, w, za + 0.3))
            for s in (-w, w):
                MB.quad("W_rc", P(a, s, za), P(b, s, zb), P(b, s, gb + 0.1), P(a, s, ga + 0.1)); MB.quad("W_rc", P(b, s, zb), P(a, s, za), P(a, s, ga + 0.1), P(b, s, gb + 0.1))
        else:
            if k == "grate":                                             # 길 안 측구 = 쇠살 뚜껑(길 면 높이) — 길에 구멍 없음
                zz_a = (f_walk_pt(a) if f_walk_pt(a) is not None else ga) + 0.02; zz_b = (f_walk_pt(b) if f_walk_pt(b) is not None else gb) + 0.02
                MB.quad("steel_deck", P(a, -w, zz_a), P(b, -w, zz_b), P(b, w, zz_b), P(a, w, zz_a)); continue
            mat = "W_ditch_lid" if k == "covered" else "W_ditch_open"; zz_a = ga + (0.02 if k == "covered" else -0.25); zz_b = gb + (0.02 if k == "covered" else -0.25)
            MB.quad(mat, P(a, -w, zz_a), P(b, -w, zz_b), P(b, w, zz_b), P(a, w, zz_a))
    cols = {}
    plan = json.load(open(os.path.join(HERE, "..", "mesh", "mat_plan.json")))["slots"]
    for Mx in (MP, MT, MW, MH, MB, MS):
        for k in Mx.parts:
            s = plan.get(k[2:] if k.startswith("R_") and k not in plan else k)
            cols[k] = hexc(s["col"]) if s and "col" in s else (0.6, 0.6, 0.6)
    cols["BG_river"] = hexc("#4f6a70")
    import chunk_clip                                                  # 열린 조각 밖은 안 냄(V11_ALL=1 이면 전체)
    A_ = chunk_clip.load_area(D); AH_ = chunk_clip.load_area(D, R["houses"])
    if A_ is not None:
        for Mx, a_ in ((MT, A_), (MP, A_), (MW, A_), (MB, A_), (MH, AH_), (MS, AH_)): chunk_clip.clip(Mx, a_)
        print("[plan11] 열린 조각만 냄:", round(A_.area), "m²")
    write_glb(os.path.join(OUT, "SM_Terrain.glb"), MT, cols); write_glb(os.path.join(OUT, "SM_Paths.glb"), MP, cols)
    write_glb(os.path.join(OUT, "SM_Walls.glb"), MW, cols); write_glb(os.path.join(OUT, "SM_Houses.glb"), MH, cols); write_glb(os.path.join(OUT, "SM_Buildings.glb"), MB, cols)
    write_glb(os.path.join(OUT, "SM_Story.glb"), MS, cols)
    # ── world_v11.json 묶음 ──
    W = dict(meta=dict(version="v11", units="m", axes="x 동, y 북, z 위(구간 남서 = 0,0) → Godot (x, z, −y)", src="tools/terrain", date="2026-12-12",
                       credit="국토지리원 地理院タイル(DEM·건물·道路), © OpenStreetMap contributors (ODbL)"),
             boundary=[list(p) for p in PLAY], roles=ROLES,
             lanes=LN["edges"], roads=LJ["road_cl"], rails=LJ["rail_cl"], bridges=LJ.get("bridges", []), tunnels=LJ.get("tunnels", []),
             side_paths=LJ.get("side_paths", []), houses=R["houses"], canopies=HJ.get("canopies", []), retaining=WV["runs"], slopes=WV["slopes"],
             inner_steps=WV.get("inner_steps", []), channel=CH, story_buildings=story_out,
             spawn=dict(at=[162.0, 56.0, float(f_road(np.array([[162.0, 56.0]]))[0]) + 0.1], note="선로 옆길(조각 C1 안, 1장 시작 근처)"))
    cp = os.path.join(D, "chunks.json")
    if os.path.exists(cp): W["chunks"] = json.load(open(cp))["chunks"]
    json.dump(W, open(os.path.join(OUT, "world_v11.json"), "w"), ensure_ascii=False)
    print("[plan11] world_v11 →", OUT)


if __name__ == "__main__":
    main()
