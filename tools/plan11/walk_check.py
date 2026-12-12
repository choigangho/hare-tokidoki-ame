"""걷는 면 2D 검사(선이 운 좋게 틈을 피해 가지 않게): 걷는 자리 전체(골목·찻길·건널목·사잇길·문 계단·층계참·다리·이야기 바깥 계단)를
0.2 m 격자로 덮고, 칸마다 수직 광선으로 glb 의 걷는 면(땅·길·계단·단·이야기 건물)과 막는 것(집·벽·지붕)을 봄.
python3 walk_check.py [data] GLB폴더
 구멍 = 그 칸 수직선에 걷는 면이 하나도 없음(뚫림) · 꺼짐 = 기준 높이보다 0.8 m 넘게 낮은 면뿐 · 솟음 = 기준보다 0.7 m 넘게 높은 면뿐
 막힘 = 찾은 면 + 0.3 ~ + 1.9 m 사이에 무엇이든 있음(머리·몸에 걸림)
 기준 높이 = 1층 면 함수(골목·찻길) / 실측 땅(사잇길) / 문 계단 비탈 / 층계참·다리 판 / 이야기 계단 선. 가장자리 0.1 m 는 뺌(벽·띠 자리).
결과 GLB폴더/walk_check.json(덩어리로 묶어 심한 순).
"""
import sys, os, json
import numpy as np
from shapely.geometry import Polygon, LineString, Point, box
from shapely.ops import unary_union
from shapely import contains_xy
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from layers_common import P_, surface_fns  # noqa: E402
from route_check import load, WALK, SOLID  # noqa: E402
from dem import Ground  # noqa: E402
import story_bld  # noqa: E402

STEP, CELL = 0.2, 2.0


def binned_zs(tr, X, Y):
    """점마다 그 수직선이 만나는 삼각형 높이 목록(2 m 칸으로 묶어 한꺼번에)."""
    lo = np.floor(tr[:, :, :2].min(1) / CELL).astype(int); hi = np.floor(tr[:, :, :2].max(1) / CELL).astype(int)
    keep = (hi - lo).max(1) <= 60; idx = {}
    for i in np.nonzero(keep)[0]:
        for x in range(lo[i, 0], hi[i, 0] + 1):
            for y in range(lo[i, 1], hi[i, 1] + 1): idx.setdefault((x, y), []).append(i)
    kx, ky = np.floor(X / CELL).astype(int), np.floor(Y / CELL).astype(int)
    out = [None] * len(X); order = np.lexsort((ky, kx)); keys = np.c_[kx[order], ky[order]]
    cut = np.r_[0, np.nonzero(np.any(np.diff(keys, axis=0), axis=1))[0] + 1, len(order)]
    for a, b in zip(cut[:-1], cut[1:]):
        ids = order[a:b]; k = (int(keys[a, 0]), int(keys[a, 1]))
        if k not in idx:
            for j in ids: out[j] = np.zeros(0)
            continue
        t = tr[idx[k]]; A, B, C = t[:, 0], t[:, 1], t[:, 2]
        v0 = B[:, :2] - A[:, :2]; v1 = C[:, :2] - A[:, :2]; den = v0[:, 0] * v1[:, 1] - v1[:, 0] * v0[:, 1]; ok = np.abs(den) > 1e-12; den = np.where(ok, den, 1)
        P = np.c_[X[ids], Y[ids]]; v2 = P[:, None, :] - A[None, :, :2]
        u = (v2[..., 0] * v1[None, :, 1] - v1[None, :, 0] * v2[..., 1]) / den; w = (v0[None, :, 0] * v2[..., 1] - v2[..., 0] * v0[None, :, 1]) / den
        m = ok[None] & (u >= -1e-6) & (w >= -1e-6) & (u + w <= 1 + 1e-6)
        z = A[None, :, 2] + u * (B[None, :, 2] - A[None, :, 2]) + w * (C[None, :, 2] - A[None, :, 2])
        for r, j in enumerate(ids): out[j] = z[r][m[r]]
    return out


def main():
    D = sys.argv[1] if len(sys.argv) > 2 else os.path.join(HERE, "data"); G = sys.argv[-1]
    rd = lambda f: json.load(open(os.path.join(D, f)))
    LJ = rd("lanes_l2.json"); R = rd("pads.json"); GR = Ground(os.path.join(D, "base.json")); f = surface_fns(D, LJ)
    BOX = box(-39.0, -39.0, 379.0, 339.0)
    # 걷는 자리 + 기준 높이 함수 조각(뒤에 온 것이 앞을 덮어씀)
    zones = [(unary_union([P_(p) for p in LJ["lane"] if p.get("kind") != "side"] + [P_(p) for p in LJ["road"]] + [P_(p) for p in LJ.get("crossings", [])]), "길", None),
             (unary_union([P_(p) for p in LJ["lane"] if p.get("kind") == "side"]), "사잇길", None)]
    for h in R["houses"]:
        d = h["door"]
        if not d: continue
        if d.get("stair"):
            s = d["stair"]; s0 = np.asarray(s["s0"]); up = np.asarray(s["up"]); run = s["nst"] * s["tread"]
            zones.append((Polygon(s["poly"]).buffer(0), "문 계단", lambda x, y, s0=s0, up=up, run=run, a=s["z0"], b=s["z1"]: a + (b - a) * np.clip(((x - s0[0]) * up[0] + (y - s0[1]) * up[1]) / run, 0, 1)))
            zones.append((Polygon(s["landing"]).buffer(0), "층계참", lambda x, y, z=h["z"]: np.full(np.shape(x), z)))
        if d.get("bridge"): zones.append((Polygon(d["bridge"]).buffer(0), "다리", lambda x, y, z=d["z"]: np.full(np.shape(x), z)))
    for st in story_bld.SITES:
        for e in st.get("extra", []):
            if e["kind"] != "stair": continue
            ls = LineString(e["pts"]); z0, z1 = e["z"]
            zones.append((ls.buffer(e["w"] / 2, cap_style=2), "이야기 계단", lambda x, y, ls=ls, a=z0, b=z1: np.array([a + (b - a) * ls.project(Point(p)) / ls.length for p in zip(np.ravel(x), np.ravel(y))])))
    allw = unary_union([g for g, _, _ in zones]).intersection(BOX).buffer(-0.1)          # 가장자리 0.1 m 는 벽·띠 자리(넓이 구멍 검사는 0.02 m 만 뺌)
    mnx, mny, mxx, mxy = allw.bounds
    gx, gy = np.meshgrid(np.arange(mnx, mxx, STEP) + STEP / 2, np.arange(mny, mxy, STEP) + STEP / 2); X, Y = gx.ravel(), gy.ravel()
    m = contains_xy(allw, X, Y); X, Y = X[m], Y[m]
    ref = np.ravel(GR.z(X, Y, smooth=True)).astype(float); kind = np.array(["사잇길"] * len(X), dtype=object)
    inlane = contains_xy(zones[0][0].buffer(0.05), X, Y)
    if inlane.any():
        ref[inlane] = [f(x, y) if f(x, y) is not None else r for x, y, r in zip(X[inlane], Y[inlane], ref[inlane])]; kind[inlane] = "길"
    for g, k, zf in zones[2:]:
        mm = contains_xy(g, X, Y)
        if mm.any(): ref[mm] = zf(X[mm], Y[mm]); kind[mm] = k
    print("[walk_check] 칸", len(X))
    W = binned_zs(load(G, WALK, skip_mats=("BG_",)), X, Y)
    S = binned_zs(load(G, SOLID, skip_mats=("H_win", "H_glass")), X, Y)
    res = {"구멍": [], "꺼짐": [], "솟음": [], "막힘": []}
    for i in range(len(X)):
        z = W[i]; r = ref[i]; tol_up = 0.7 if kind[i] not in ("문 계단", "이야기 계단") else 0.5
        if len(z) == 0: res["구멍"].append(i); continue
        near = z[(z > r - 0.8) & (z < r + tol_up)]
        if len(near) == 0: res["꺼짐" if z.max() < r else "솟음"].append(i); continue
        zf = near.max()
        zo = np.r_[S[i], z]
        if np.any((zo > zf + 0.3) & (zo < zf + 1.9)): res["막힘"].append(i)
    # 덩어리 묶기(0.5 m 안 이웃)
    from scipy.sparse.csgraph import connected_components
    from scipy.sparse import coo_matrix
    from scipy.spatial import cKDTree
    out = {}
    for k, ids in res.items():
        ids = np.asarray(ids, int)
        if len(ids) == 0: out[k] = []; continue
        P = np.c_[X[ids], Y[ids]]; pr = cKDTree(P).query_pairs(0.45, output_type="ndarray")
        n_, lab = connected_components(coo_matrix((np.ones(len(pr)), (pr[:, 0], pr[:, 1])), shape=(len(ids), len(ids))) if len(pr) else coo_matrix((len(ids), len(ids))))
        cl = []
        for c in range(n_):
            j = ids[lab == c]
            cl.append(dict(n=int(len(j)), m2=round(len(j) * STEP * STEP, 2), x=round(float(X[j].mean()), 1), y=round(float(Y[j].mean()), 1),
                           kind=str(max(set(kind[j]), key=list(kind[j]).count)), ref=round(float(ref[j].mean()), 2)))
        out[k] = sorted(cl, key=lambda q: -q["n"])
    # 구멍은 칸으로 찍지 않고 넓이로 정확히(칸 사이로 빠지는 좁은 틈까지): 걷는 자리 − 걷는 면 삼각형을 위에서 본 모양의 합
    import shapely
    trw = load(G, WALK, skip_mats=("BG_",))
    e1 = trw[:, 1, :2] - trw[:, 0, :2]; e2 = trw[:, 2, :2] - trw[:, 0, :2]; ar = 0.5 * np.abs(e1[:, 0] * e2[:, 1] - e1[:, 1] * e2[:, 0])
    trw = trw[ar > 1e-8]
    tp = shapely.polygons(np.concatenate([trw[:, :, :2], trw[:, :1, :2]], axis=1))
    tree = shapely.STRtree(tp); foot = allw.buffer(0.08); holes = []      # foot = 걷는 자리 − 0.02 m; holes = []
    x0, y0, x1, y1 = foot.bounds; TS = 10.0
    for tx in np.arange(x0, x1, TS):
        for ty in np.arange(y0, y1, TS):
            tile = box(tx, ty, tx + TS, ty + TS); need = foot.intersection(tile)
            if need.is_empty: continue
            cov = shapely.union_all(tp[tree.query(tile)], grid_size=1e-4)
            left = need.difference(cov.buffer(1e-4))
            for g in getattr(left, "geoms", [left]):
                if g.area > 1e-6: holes.append(g)
    hole_u = unary_union(holes) if holes else Polygon()
    out["구멍_넓이"] = sorted([dict(m2=round(g.area, 4), w_max=round(2 * g.area / max(g.length, 1e-9), 3), x=round(g.centroid.x, 2), y=round(g.centroid.y, 2))
                            for g in getattr(hole_u, "geoms", [hole_u]) if not g.is_empty and g.area > 1e-6], key=lambda q: -q["m2"])
    print("[walk_check] 구멍(넓이로) 조각", len(out["구멍_넓이"]), "합", round(sum(q["m2"] for q in out["구멍_넓이"]), 3), "m²", out["구멍_넓이"][:6])
    json.dump(out, open(os.path.join(G, "walk_check.json"), "w"), ensure_ascii=False, indent=0)
    print("[walk_check]", {k: (sum(q["n"] for q in v), len(v)) for k, v in out.items() if k != "구멍_넓이"}, "(칸 수, 덩어리 수)")
    for k, v in out.items():
        if k == "구멍_넓이": continue
        for q in v[:6]: print(" ", k, q)


if __name__ == "__main__": main()
