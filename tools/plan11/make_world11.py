"""v11 결과 묶기 + 블록아웃 glb: plan11 결과 파일들 → world_v11.json(한 파일 묶음) + Godot 마을이 읽는 SM_*.glb(같은 이름·재질 칸).
읽는 것(tools/plan11/data/): base.json·base_dem.npz(땅), lanes.json(골목·찻길·선로·건널목·사잇길 면, 가운데선), houses.json(벽 없는 지붕),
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
python3 make_world11.py [data 폴더] OUT폴더
"""
import sys, os, json, math, hashlib
import numpy as np
from scipy import ndimage
from scipy.spatial import cKDTree
from shapely.geometry import Polygon, MultiPolygon, LineString, Point, box
from shapely.ops import unary_union
from shapely import constrained_delaunay_triangles
from skimage.draw import polygon as rpoly

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "ue"))
from glb import Mesh, write_glb, hexc  # noqa: E402
from roles import PLAY, ROLES  # noqa: E402
import story_bld  # noqa: E402

FLOOR, BASE, SKIRT, CAP, WALL_T, GAUGE = 2.8, 0.45, 0.6, 1.0, 0.35, 1.067


def polys(g):
    if g is None or g.is_empty: return []
    if isinstance(g, Polygon): return [g] if g.area > 0.01 else []
    return [p for q in getattr(g, "geoms", []) for p in polys(q)]


def P_(d): return Polygon(d["ext"], d["holes"]).buffer(0)


def cr2(a, b): return a[0] * b[1] - a[1] * b[0]


def tris_of(poly, cell):
    """다각형을 cell 격자로 잘라 조각마다 제약 들로네 삼각형(끝이 늘어진 긴 삼각형 없이 고르게 휘게)."""
    out = []
    mnx, mny, mxx, mxy = poly.bounds
    for x in np.arange(math.floor(mnx / cell) * cell, mxx, cell):
        for y in np.arange(math.floor(mny / cell) * cell, mxy, cell):
            for p in polys(poly.intersection(box(x, y, x + cell, y + cell))):
                for t in getattr(constrained_delaunay_triangles(p), "geoms", []):
                    c = np.asarray(t.exterior.coords)[:3]
                    if abs(cr2(c[1] - c[0], c[2] - c[0])) > 1e-6: out.append(c)
    return out


def add_top(M, mat, poly, zf, cell=1.0):
    for c in tris_of(poly, cell):
        z = zf(c)
        a, b, d = [(c[i, 0], c[i, 1], z[i]) for i in range(3)]
        if cr2(c[1] - c[0], c[2] - c[0]) < 0: b, d = d, b
        M.tri(mat, a, b, d)


def add_skirt(M, mat, poly, zf, depth=SKIRT, step=1.0):
    for ring in [poly.exterior] + list(poly.interiors):
        ls = LineString(ring.coords); n = max(2, int(ls.length / step) + 1)
        Q = np.array([ls.interpolate(t).coords[0] for t in np.linspace(0, ls.length, n)]); z = zf(Q)
        for i in range(n - 1):
            a, b = Q[i], Q[i + 1]
            M.quad(mat, (a[0], a[1], z[i] - depth), (b[0], b[1], z[i + 1] - depth), (b[0], b[1], z[i + 1]), (a[0], a[1], z[i]))
            M.quad(mat, (b[0], b[1], z[i + 1] - depth), (a[0], a[1], z[i] - depth), (a[0], a[1], z[i]), (b[0], b[1], z[i + 1]))


def wall_strip(M, mat, L, top, bot, cap_mat=None, cap=CAP, t=WALL_T, sink=0.3):
    """옹벽: 선 L(높은 쪽 = 왼쪽) 앞면 bot−sink ~ top, 윗면은 높은 쪽으로 cap 만큼 갓."""
    L = np.asarray(L, float); top = np.asarray(top, float); bot = np.asarray(bot, float)
    if len(L) < 2: return
    T = np.gradient(L, axis=0); T /= np.maximum(np.linalg.norm(T, axis=1), 1e-9)[:, None]; N = np.c_[-T[:, 1], T[:, 0]]
    B = L + N * max(cap, t)
    for i in range(len(L) - 1):
        a, b = L[i], L[i + 1]; ba, bb = B[i], B[i + 1]
        M.quad(mat, (a[0], a[1], bot[i] - sink), (b[0], b[1], bot[i + 1] - sink), (b[0], b[1], top[i + 1]), (a[0], a[1], top[i]))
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
    def f_lane(c): return idw(lane_kd, lane_z, c)
    def f_road(c): return idw(road_kd, road_z, c, 10)
    def f_rail(c): return idw(rail_kd, rail_z, c) + 0.25
    def f_side(c): c = np.asarray(c); return zdem(Hs, c[:, 0], c[:, 1])
    lane = unary_union([P_(p) for p in LJ["lane"] if p.get("kind") != "side"]); side = unary_union([P_(p) for p in LJ["lane"] if p.get("kind") == "side"])
    road = unary_union([P_(p) for p in LJ["road"]]); rail = unary_union([P_(p) for p in LJ["rail"]]); cross = unary_union([P_(p) for p in LJ.get("crossings", [])])
    # ── 문 가는 길(pads P9): 바깥 계단·층계참·위층 현관 판. 계단 자리는 골목·단 면에서 빼고 따로 단마다 덩어리로 ──
    DSTAIR = [Polygon(h["door"]["stair"]["poly"]).buffer(0) for h in R["houses"] if h["door"] and h["door"].get("stair")]
    DCUT = unary_union(DSTAIR).buffer(0.01) if DSTAIR else Polygon()
    DOPEN = unary_union(DSTAIR + [Polygon(h["door"]["bridge"]).buffer(0) for h in R["houses"] if h["door"] and h["door"].get("bridge")]).buffer(0.15) if R["houses"] else Polygon()
    lane = lane.difference(DCUT); side = side.difference(DCUT)
    # ── 계단: 계단 토막마다 단 띠(디딤 폭)로 골목 면을 잘라 단마다 평평 + 챌판 ──
    MP = Mesh(); MB = Mesh(); stair_cut = []
    for e in LN["edges"]:
        A = np.asarray(e["pts"]); ls = LineString(A[:, :2]); s = np.r_[0, np.cumsum(np.hypot(*np.diff(A[:, :2], axis=0).T))]
        for sg in e["segs"]:
            if sg["kind"] != "계단": continue
            t0, t1 = sg["t"]; n = sg["steps"]; z0, z1 = sg["z"]; local = lane.intersection(ls.buffer(max(sg["w"], 1.0) / 2 + 0.6, cap_style=2))
            # 단 끝 자리 = 땅 모양(가운데선 높이)이 단 높이마다 닿는 곳(가파른 데는 디딤이 짧고 완만한 데는 길게) → 단이 땅에 안 묻히고 안 뜸
            m_ = (s >= t0 - 1e-6) & (s <= t1 + 1e-6); ss, zz = s[m_], A[m_, 2]
            dz = (z1 - z0) / n
            if len(ss) >= 2:
                zm = np.maximum.accumulate(zz) if dz > 0 else np.minimum.accumulate(zz)
                lv = z0 + dz * np.arange(n + 1)
                edges_t = np.interp(lv, zm, ss) if dz > 0 else np.interp(lv[::-1], zm[::-1], ss[::-1])[::-1]
                edges_t[0], edges_t[-1] = t0, t1
                mt = min(0.24, (t1 - t0) / n)                                   # 디딤 최소 0.24 m(넘치면 고르게)
                for k in range(1, n + 1): edges_t[k] = max(edges_t[k], edges_t[k - 1] + mt)
                if edges_t[-1] > t1 + 1e-6:
                    for k in range(n - 1, -1, -1): edges_t[k] = min(edges_t[k], edges_t[k + 1] - mt)
            else: edges_t = np.linspace(t0, t1, n + 1)
            for k in range(n):
                ta, tb = edges_t[k], edges_t[k + 1]
                pa, pb = ls.interpolate(ta), ls.interpolate(tb); q0, q1 = ls.interpolate(max(ta - 0.3, 0)), ls.interpolate(tb + 0.3)
                tv = np.array([q1.x - q0.x, q1.y - q0.y]); tv /= max(np.linalg.norm(tv), 1e-9); nv = np.array([-tv[1], tv[0]]) * 4
                strip = Polygon([np.array(pa.coords[0]) + nv, np.array(pb.coords[0]) + nv, np.array(pb.coords[0]) - nv, np.array(pa.coords[0]) - nv]).intersection(local)
                if strip.is_empty: continue
                zk = z0 + dz * (k + 1) if dz > 0 else z0 + dz * k                   # 오르면 단 끝 높이, 내리면 다음 단 높이
                for p in polys(strip):
                    add_top(MP, "R_conc_stair", p, lambda c, zk=zk: np.full(len(c), zk), cell=50)
                    add_skirt(MP, "R_conc_stair", p, lambda c, zk=zk: np.full(len(c), zk), depth=abs(dz) + 0.05, step=5)
                stair_cut.append(strip)
    stair_u = unary_union(stair_cut).buffer(0.01) if stair_cut else Polygon()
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
    for g, mat, f, cell in ((lane.difference(stair_u), "R_roji", f_lane, 0.8), (side.difference(stair_u), "R_informal", f_side, 0.8),
                            (road, "R_asphalt", f_road, 2.0), (cross, "R_station_tile", f_rail, 1.0), (rail, "S_gravel", f_rail, 2.0)):
        for p in polys(g):
            add_top(MP, mat, p, f, cell); add_skirt(MP, mat, p, f)
    for c in LJ["rail_cl"]:                                             # 레일 두 줄
        A = np.asarray(c["pts"], float)
        if len(A) < 2: continue
        T = np.gradient(A[:, :2], axis=0); T /= np.maximum(np.linalg.norm(T, axis=1), 1e-9)[:, None]; N = np.c_[-T[:, 1], T[:, 0]]
        for s_ in (-GAUGE / 2, GAUGE / 2):
            Q = A[:, :2] + N * s_; z = A[:, 2] + 0.25
            for i in range(len(Q) - 1):
                if Point(Q[i]).within(cross.buffer(0.3)): continue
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
    dst_lo = []                                                      # (계단 다각형, 아래 끝 높이): 땅 누르기용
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
            dst_lo.append((Polygon(s["poly"]).buffer(0), min(za, zb)))
        if d.get("bridge"):                                          # 위층 현관: 골목 높이 판(두께 0.2) — 밑은 비움(집과 옹벽 사이 틈)
            br = Polygon(d["bridge"]).buffer(0).difference(Polygon(h["poly"]).buffer(-0.02))
            for p in polys(br):
                add_top(MP, "R_conc_plain", p, lambda c, z=d["z"]: np.full(len(c), z), cell=50); add_skirt(MP, "R_conc_plain", p, lambda c, z=d["z"]: np.full(len(c), z), depth=0.2, step=5)
    def zlow_(g):
        q = np.asarray(g.exterior.coords); return float(np.min(zdem(H, q[:, 0], q[:, 1])))
    MS, story_out = story_bld.build(R, zlow_)
    # ── 땅 격자(1 m) ──
    x0, y0 = -40.0, -40.0; nx, ny = 421, 381
    gx, gy = np.meshgrid(x0 + np.arange(nx), y0 + np.arange(ny)); G = zdem(H, gx.ravel(), gy.ravel()).reshape(ny, nx)
    def rmask(geoms, grow=0.0):
        m = np.zeros((ny, nx), bool)
        for g in geoms:
            for p in polys(g.buffer(grow) if grow else g):
                q = np.asarray(p.exterior.coords); r, c = rpoly(q[:, 1] - y0, q[:, 0] - x0, (ny, nx)); m[r, c] = True
                for hh in p.interiors:
                    q = np.asarray(hh.coords); r, c = rpoly(q[:, 1] - y0, q[:, 0] - x0, (ny, nx)); m[r, c] = False
        return m
    pts = np.c_[gx.ravel(), gy.ravel()]
    for geoms, f, dz in (([lane, cross], f_lane, 0.12), ([side], f_side, 0.12), ([road], f_road, 0.12), ([rail], f_rail, 0.12)):
        m = rmask(geoms, 0.6).ravel(); z = f(pts[m]) - dz; G.ravel()[m] = np.minimum(G.ravel()[m], z)
    for h in R["houses"]:
        m = rmask([Polygon(h["pad"]).buffer(0)], 0.3).ravel(); G.ravel()[m] = np.minimum(G.ravel()[m], h["z"] - 0.08)
    # 물길 구덩이·열린 물길·계단 자리: 땅을 바닥 밑으로, 둘레는 콘크리트 벽(땅 높이 → 바닥)
    for sp_, zb in dst_lo:
        m = rmask([sp_], 0.3).ravel(); G.ravel()[m] = np.minimum(G.ravel()[m], zb - 0.1)
    for sp_, zt in story_bld.CUTS:                                       # 이야기 건물 바깥 계단(뒷계단·渡り) 밑 땅
        m = rmask([sp_], 0.5).ravel(); G.ravel()[m] = np.minimum(G.ravel()[m], zt - 0.1)
    for hp, zb in holes:
        m = rmask([hp], 0.7).ravel(); G.ravel()[m] = np.minimum(G.ravel()[m], zb - 0.15)
    for hp, zb in holes:
        for p in polys(hp):
            ls = LineString(p.exterior.coords); n = max(2, int(ls.length / 0.5) + 1); Q = np.array([ls.interpolate(t).coords[0] for t in np.linspace(0, ls.length, n)])
            zt = zdem(Hs, Q[:, 0], Q[:, 1]) + 0.1
            for i in range(n - 1):
                if HOLE.buffer(-0.05).contains(Point((Q[i] + Q[i + 1]) / 2)): continue
                a, b = Q[i], Q[i + 1]
                MB.quad("W_rc", (a[0], a[1], zb - 0.2), (b[0], b[1], zb - 0.2), (b[0], b[1], zt[i + 1]), (a[0], a[1], zt[i])); MB.quad("W_rc", (b[0], b[1], zb - 0.2), (a[0], a[1], zb - 0.2), (a[0], a[1], zt[i]), (b[0], b[1], zt[i + 1]))
    MT = Mesh(uv="world")
    V = np.c_[gx.ravel(), gy.ravel(), G.ravel()]
    ii = (np.arange(ny - 1)[:, None] * nx + np.arange(nx - 1)[None, :]).ravel()
    I = np.c_[ii, ii + 1, ii + nx + 1, ii, ii + nx + 1, ii + nx].reshape(-1, 3)
    MT.grid("T_ground", V, I)
    # ── 옹벽 ──
    MW = Mesh()
    for r in WV["runs"]:
        if r["family"] == "밑동": continue                               # 집 밑동은 집 몸이 땅까지 내려감
        mat = "W_rc" if r["family"] == "맞벽" or r["kind"] == "집 사이" else ("W_kenchi" if r["hmax"] > 2.0 else "W_ishizumi")
        tiers = r["tiers"] or [dict(line=r["line"], top=r["top"], bot=r["bot"])]
        for t in tiers:
            Lt = np.asarray(t["line"], float); keep = np.array([not DOPEN.contains(Point(p)) for p in Lt]) if not DOPEN.is_empty else np.ones(len(Lt), bool)
            i = 0                                                    # 문 계단·건너는 판 자리는 벽을 끊음
            while i < len(Lt):
                if not keep[i]: i += 1; continue
                j = i
                while j + 1 < len(Lt) and keep[j + 1]: j += 1
                if j > i: wall_strip(MW, mat, Lt[i:j + 1], np.asarray(t["top"])[i:j + 1], np.asarray(t["bot"])[i:j + 1], cap_mat="W_kiso" if mat == "W_kenchi" else None)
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
    plan = json.load(open(os.path.join(HERE, "..", "ue", "mat_plan.json")))["slots"]
    for Mx in (MP, MT, MW, MH, MB, MS):
        for k in Mx.parts:
            s = plan.get(k[2:] if k.startswith("R_") and k not in plan else k)
            cols[k] = hexc(s["col"]) if s and "col" in s else (0.6, 0.6, 0.6)
    write_glb(os.path.join(OUT, "SM_Terrain.glb"), MT, cols); write_glb(os.path.join(OUT, "SM_Paths.glb"), MP, cols)
    write_glb(os.path.join(OUT, "SM_Walls.glb"), MW, cols); write_glb(os.path.join(OUT, "SM_Houses.glb"), MH, cols); write_glb(os.path.join(OUT, "SM_Buildings.glb"), MB, cols)
    write_glb(os.path.join(OUT, "SM_Story.glb"), MS, cols)
    # ── world_v11.json 묶음 ──
    W = dict(meta=dict(version="v11", units="m", axes="x 동, y 북, z 위(구간 남서 = 0,0) → Godot (x, z, −y)", src="tools/plan11", date="2026-12-12",
                       credit="국토지리원 地理院タイル(DEM·건물·道路), © OpenStreetMap contributors (ODbL)"),
             boundary=[list(p) for p in PLAY], roles=ROLES,
             lanes=LN["edges"], roads=LJ["road_cl"], rails=LJ["rail_cl"], bridges=LJ.get("bridges", []), tunnels=LJ.get("tunnels", []),
             side_paths=LJ.get("side_paths", []), houses=R["houses"], canopies=HJ.get("canopies", []), retaining=WV["runs"], slopes=WV["slopes"],
             inner_steps=WV.get("inner_steps", []), channel=CH, story_buildings=story_out,
             spawn=dict(at=[150.0, 30.0, float(f_road(np.array([[150.0, 30.0]]))[0]) + 0.1], note="선로 옆길(1장 시작 근처)"))
    json.dump(W, open(os.path.join(OUT, "world_v11.json"), "w"), ensure_ascii=False)
    print("[plan11] world_v11 →", OUT)


if __name__ == "__main__":
    main()
