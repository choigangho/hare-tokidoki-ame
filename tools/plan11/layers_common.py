"""층별 짓기 공용: 1층 조각(실측 길 면·물길·집 자리)을 놓기 담당에 올리는 함수들. access.py(2층)·audit_layers.py 가 씀."""
import numpy as np
from shapely.geometry import Polygon, LineString, Point
from shapely.ops import unary_union
from scipy.spatial import cKDTree
from ledger import Piece, HEAD, zrange_flat, zrange_solid


def P_(p): return Polygon(p["ext"], p.get("holes") or []).buffer(0)


def parts(g): return [g] if g.geom_type == "Polygon" else [x for x in getattr(g, "geoms", []) if x.geom_type == "Polygon"]


def cl_fn(lines, off=0.0):
    """가운데선(점마다 높이) → 높이 함수: 가장 가까운 가운데선 하나에 수직으로 내려 그 선의 높이를 읽음.
    (전엔 가까운 점 4~10 개 거리 가중 → 갈지자 찻길·나란한 골목에선 다른 줄 높이가 섞여 면이 1 m 솟거나 꺼짐 — walk_check 솟음)
    f(x, y): 둘 다 숫자면 float, 배열이면 배열."""
    import shapely
    L, S, Zs = [], [], []
    for pts in lines:
        A = np.asarray(pts, float)
        if len(A) < 2: continue
        L.append(LineString(A[:, :2])); S.append(np.r_[0, np.cumsum(np.hypot(*np.diff(A[:, :2], axis=0).T))]); Zs.append(A[:, 2])
    G = np.array(L, dtype=object); tree = shapely.STRtree(G)
    def f(x, y):
        sc = np.isscalar(x) or np.ndim(x) == 0
        X = np.atleast_1d(np.asarray(x, float)); Y = np.atleast_1d(np.asarray(y, float))
        P = shapely.points(X, Y); idx = tree.nearest(P)
        t = shapely.line_locate_point(G[idx], P); out = np.empty(len(X))
        for k in np.unique(idx): m = idx == k; out[m] = np.interp(t[m], S[k], Zs[k])
        out += off
        return float(out[0]) if sc else out
    return f


def surface_fns(D, LJ):
    """1층이 정한 걷는 면 높이 f(x, y): 실측 골목 안 = lane_net(골목 가운데선, 가로 평평), 찻길 안 = 찻길 가운데선, 그 밖 = None(땅을 읽을 것).
    pads·access·walls·ledger·make_world11 이 모두 이 함수 하나를 씀(도구마다 따로 읽던 것 → 옹벽 위 끝과 길 면이 어긋났음)."""
    import os, json
    from shapely import contains_xy
    p = os.path.join(D, "lane_net.json")
    LN = json.load(open(p)) if os.path.exists(p) else None
    f_lane = cl_fn([e["pts"] for e in LN["edges"]]) if LN else None
    f_road = cl_fn([c["pts"] for c in LJ["road_cl"]])
    lane = unary_union([P_(q) for q in LJ["lane"] if q.get("kind") != "side"] + [P_(q) for q in LJ.get("crossings", [])]).buffer(0.05)
    road = unary_union([P_(q) for q in LJ["road"]]).buffer(0.05)
    def f(x, y):
        if f_lane is not None and contains_xy(lane, x, y): return f_lane(x, y)
        if contains_xy(road, x, y): return f_road(x, y)
        return None
    return f


def walk_of(f): return lambda x, y: (f(x, y) - 0.3, f(x, y) + HEAD)


def add_real_plane(L, LJ, gz_s, f_lane=None, sides=True, D=None):
    """1층 실측 평면: 골목·찻길·건널목·선로(서로는 같은 주인 = 자료 그대로). 골목 면 = surface_fns(D)(없으면 고른 땅)."""
    gzf = lambda x, y: float(np.ravel(gz_s(x, y))[0])
    if f_lane is None and D is not None:
        import os, json
        p = os.path.join(D, "lane_net.json")
        if os.path.exists(p): f_lane = cl_fn([e["pts"] for e in json.load(open(p))["edges"]])
    f_road = cl_fn([c["pts"] for c in LJ["road_cl"]]); f_rail = cl_fn([c["pts"] for c in LJ["rail_cl"]])
    for i, p in enumerate(LJ["lane"]):
        side = p.get("kind") == "side"
        if side and not sides: continue
        for k, g in enumerate(parts(P_(p))):
            L.place(Piece(f"{'S' if side else 'L'}{i}.{k}", 2 if side else 1, "사잇길" if side else "골목", g,
                          walk_of(gzf if (side or f_lane is None) else f_lane), owner=None if side else "실측 평면"))
    for i, p in enumerate(LJ["road"]):
        for k, g in enumerate(parts(P_(p))): L.place(Piece(f"R{i}.{k}", 1, "찻길", g, walk_of(f_road), owner="실측 평면"))
    for i, p in enumerate(LJ.get("crossings", [])):
        for k, g in enumerate(parts(P_(p))): L.place(Piece(f"X{i}.{k}", 1, "건널목", g, walk_of(f_rail), owner="실측 평면"))
    for i, p in enumerate(LJ["rail"]):
        for k, g in enumerate(parts(P_(p))): L.place(Piece(f"T{i}.{k}", 1, "선로", g, lambda x, y: (f_rail(x, y) - 0.3, f_rail(x, y) + 4.5), owner="실측 평면"))
    return f_road, f_rail


def add_channel(L, CH):
    """1층 물길: 열린 도랑·굴·덮인 물길 몸통 + 굴 입구 구덩이·점검 계단. 쇠살 뚜껑 토막은 길 면 그 자체라 안 올림."""
    CP = np.asarray(CH["pts"]); CK = CH["kind"]; CI = np.asarray(CH["invert"]); CG = np.asarray(CH["ground"])
    W = {"open": 0.6, "ledge": 2.2, "culvert": 1.8, "covered": 0.9}
    for i in range(len(CK) - 1):
        k = CK[i]
        if k not in W: continue
        zlo = float(min(CI[i], CI[i + 1]))
        zhi = {"culvert": float(max(CI[i], CI[i + 1]) + 1.35 + 0.35), "covered": float(max(CI[i], CI[i + 1]) + 0.8)}.get(k, float(max(CG[i], CG[i + 1])))
        L.place(Piece(f"CH{i}", 1, "물길 " + k, LineString(CP[i:i + 2]).buffer(W[k] / 2, cap_style=2), zrange_solid(zlo, zhi), owner="물길"))
    PT = CH.get("portal")
    if PT:
        L.place(Piece("CH:pit", 1, "굴 입구", Polygon(PT["pit"]), zrange_solid(PT["floor"], PT["top"] + 0.1), owner="물길"))
        st = PT["stair"]; s0 = np.asarray(st["s0"]); vv = np.asarray(st["v"]); run = st["nst"] * 0.28
        def zf(x, y, s0=s0, vv=vv, run=run, za=st["z0"], zb=st["z1"]):
            t = np.clip(((x - s0[0]) * vv[0] + (y - s0[1]) * vv[1]) / run, 0, 1); z = za + (zb - za) * t; return (z - 0.3, z + HEAD)
        L.place(Piece("CH:stair", 1, "바깥 계단", Polygon(st["poly"]), zf, owner="물길", side_walls=True))


def add_house_sites(L, houses, shed_polys=None):
    """1층 집 자리(실측 윤곽): 몸통 = 바닥 + 0.05 ~ 바닥 + 15. 지붕 모양은 5층에서 3D 로 다시 봄."""
    for h in houses:
        g = Polygon(h["poly"]).buffer(-0.02)
        L.place(Piece(h["id"], 1, "집 자리", g, zrange_solid(h["z"] + 0.05, h["z"] + 15.0), owner=h["id"]))
