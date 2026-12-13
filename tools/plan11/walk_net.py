"""걷는 길 그물 검사(실제 충돌 면으로): 조각 안 걷는 자리(골목·사잇길·찻길·건널목·통로·문 앞)가 몸(반지름 0.24, 키 1.76)으로
실제로 서로 이어지는지 본다. 게임처럼 턱 0.48 m 까지는 걸어 오르고(턱오르기 1.28 m 는 따로 셈), 머리 위가 막히면 못 섬.
python3 walk_net.py [data] GLB폴더 [x0,y0,x1,y1]
결과: 못 가는 걷는 자리 덩어리(넓은 순) · 턱오르기로만 닿는 곳 · 걷는 자리 밖으로 떨어지는 가장자리(난간 없이 1 m 넘는 낙차).
"""
import sys, os, json
import numpy as np
import trimesh
from shapely.geometry import Polygon, box
from shapely.ops import unary_union
from shapely import contains_xy
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from layers_common import P_  # noqa: E402

STEP = 0.2; CELL = 2.0; RISE = 0.5; MANTLE = 1.28; HEAD = 1.76; R = 0.24
NOCOL = ("F_pebble", "F_crack", "F_hole", "X_pvc", "X_grass", "W_stain", "W_weep", "R_line_white", "LM_wire", "BG_", "T_trunk")


def tris(G, BB):
    T = []
    fs = [os.path.join(G, n + ".glb") for n in ("SM_Terrain", "SM_Paths", "SM_Story", "SM_Buildings", "SM_Houses", "SM_Walls")]
    fin = os.path.join(G, "finish")
    if os.path.isdir(fin): fs += [os.path.join(fin, f) for f in sorted(os.listdir(fin)) if f.endswith(".glb")]
    for f in fs:
        if not os.path.exists(f): continue
        sc = trimesh.load(f)
        for node in sc.graph.nodes_geometry:
            xf, gname = sc.graph[node]; g = sc.geometry[gname]
            mat = getattr(getattr(g.visual, "material", None), "name", "") or gname
            if any(mat.startswith(k) for k in NOCOL): continue
            v = trimesh.transform_points(g.vertices, xf); tr = v[g.faces][:, :, [0, 2, 1]]; tr[:, :, 1] *= -1
            lo = tr.min(1); hi = tr.max(1); m = (hi[:, 0] > BB[0] - 3) & (lo[:, 0] < BB[2] + 3) & (hi[:, 1] > BB[1] - 3) & (lo[:, 1] < BB[3] + 3)
            if m.any(): T.append(tr[m])
    return np.concatenate(T)


def hits(tr, X, Y):
    """점마다 (높이, 윗면 법선 z) 목록."""
    n = np.cross(tr[:, 1] - tr[:, 0], tr[:, 2] - tr[:, 0]); nz = np.abs(n[:, 2]) / np.maximum(np.linalg.norm(n, axis=1), 1e-12)
    lo = np.floor(tr[:, :, :2].min(1) / CELL).astype(int); hi = np.floor(tr[:, :, :2].max(1) / CELL).astype(int); idx = {}
    for i in np.nonzero((hi - lo).max(1) <= 200)[0]:
        for x in range(lo[i, 0], hi[i, 0] + 1):
            for y in range(lo[i, 1], hi[i, 1] + 1): idx.setdefault((x, y), []).append(i)
    kx, ky = np.floor(X / CELL).astype(int), np.floor(Y / CELL).astype(int)
    out = [(np.zeros(0), np.zeros(0))] * len(X)
    keys = {}
    for j, k in enumerate(zip(kx, ky)): keys.setdefault(k, []).append(j)
    for k, ids in keys.items():
        if k not in idx: continue
        ii = np.asarray(idx[k]); t = tr[ii]; A, B, C = t[:, 0], t[:, 1], t[:, 2]; ids = np.asarray(ids)
        v0 = B[:, :2] - A[:, :2]; v1 = C[:, :2] - A[:, :2]; den = v0[:, 0] * v1[:, 1] - v1[:, 0] * v0[:, 1]; ok = np.abs(den) > 1e-12; den = np.where(ok, den, 1)
        P = np.c_[X[ids], Y[ids]]; v2 = P[:, None, :] - A[None, :, :2]
        u = (v2[..., 0] * v1[None, :, 1] - v1[None, :, 0] * v2[..., 1]) / den; w = (v0[None, :, 0] * v2[..., 1] - v2[..., 0] * v0[None, :, 1]) / den
        m = ok[None] & (u >= -1e-6) & (w >= -1e-6) & (u + w <= 1 + 1e-6)
        z = A[None, :, 2] + u * (B[None, :, 2] - A[None, :, 2]) + w * (C[None, :, 2] - A[None, :, 2])
        for r, j in enumerate(ids): out[j] = (z[r][m[r]], nz[ii][m[r]])
    return out


def main():
    a = [x for x in sys.argv[1:] if not ("," in x and x.replace(",", "").replace(".", "").replace("-", "").isdigit())]
    bb = [x for x in sys.argv[1:] if x not in a]
    D = a[0] if len(a) > 1 else os.path.join(HERE, "data"); G = a[-1]
    BB = tuple(float(v) for v in bb[0].split(",")) if bb else (150.0, 40.0, 200.0, 90.0)
    rd = lambda f: json.load(open(os.path.join(D, f)))
    LJ = rd("lanes_l2.json"); RH = rd("pads.json")
    import passages as PSG
    pas = PSG.apply({h["id"]: h for h in RH["houses"]})
    walk = unary_union([P_(p) for p in LJ["lane"]] + [P_(p) for p in LJ["road"]] + [P_(p) for p in LJ.get("crossings", [])] + [p["poly"] for p in pas])
    doors = []
    for h in RH["houses"]:
        d = h.get("door") or {}
        if d.get("stair"): doors += [Polygon(d["stair"]["poly"]).buffer(0), Polygon(d["stair"]["landing"]).buffer(0)]
        if d.get("bridge"): doors.append(Polygon(d["bridge"]).buffer(0))
    walk = unary_union([walk] + doors).intersection(box(*BB))
    tr = tris(G, BB); print("[walk_net] 삼각형", len(tr))
    xs = np.arange(BB[0], BB[2], STEP) + STEP / 2; ys = np.arange(BB[1], BB[3], STEP) + STEP / 2
    gx, gy = np.meshgrid(xs, ys, indexing="ij"); X, Y = gx.ravel(), gy.ravel(); NX, NY = len(xs), len(ys)
    H = hits(tr, X, Y)
    # 칸마다 설 수 있는 층(윗면 법선 z > cos50°, 바로 위 0.05~HEAD 안에 다른 면 없음)
    floors = []
    for i in range(len(X)):
        z, nz = H[i]; fl = []
        for zz in np.unique(np.round(z[nz > 0.64], 3)):
            above = z[(z > zz + 0.05) & (z < zz + HEAD)]
            if len(above) == 0: fl.append(zz)
        floors.append(np.array(fl))
    # 몸 둘레(R): 이웃 칸(±1)에 zz+0.5~zz+HEAD 사이 면이 있으면 못 섬(벽에 몸이 걸림)
    zl = [H[i][0] for i in range(len(X))]
    node = []; nid = {}
    for i in range(len(X)):
        ix, iy = divmod(i, NY); keep = []
        for zz in floors[i]:
            bad = False
            for dx in (-1, 0, 1):
                for dy in (-1, 0, 1):
                    jx, jy = ix + dx, iy + dy
                    if not (0 <= jx < NX and 0 <= jy < NY): continue
                    zj = zl[jx * NY + jy]
                    if np.any((zj > zz + RISE) & (zj < zz + HEAD)): bad = True; break
                if bad: break
            if not bad: nid[(i, len(keep))] = len(node); node.append((i, zz)); keep.append(zz)
        floors[i] = np.array(keep)
    N = len(node); print("[walk_net] 설 수 있는 점", N)
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    ea, eb, ma, mb = [], [], [], []
    for i in range(len(X)):
        ix, iy = divmod(i, NY)
        for dx, dy in ((1, 0), (0, 1)):
            jx, jy = ix + dx, iy + dy
            if jx >= NX or jy >= NY: continue
            j = jx * NY + jy
            for a_, za in enumerate(floors[i]):
                for b_, zb in enumerate(floors[j]):
                    d = abs(za - zb)
                    if d <= RISE: ea.append(nid[(i, a_)]); eb.append(nid[(j, b_)])
                    elif d <= MANTLE: ma.append(nid[(i, a_)]); mb.append(nid[(j, b_)])
    Mw = coo_matrix((np.ones(len(ea)), (ea, eb)), shape=(N, N))
    nc, lab = connected_components(Mw, directed=False)
    NI = np.array([n[0] for n in node]); NZ = np.array([n[1] for n in node])
    inw = contains_xy(walk.buffer(-0.15).intersection(box(BB[0] + 0.3, BB[1] + 0.3, BB[2] - 0.3, BB[3] - 0.3)), X, Y)
    # 걷는 자리 안 점들의 덩어리 크기 → 가장 큰 것이 본 그물
    wl = lab[inw[NI]]; cnt = np.bincount(wl, minlength=nc); main_c = int(np.argmax(cnt))
    print("[walk_net] 걷는 자리 칸", int(inw.sum()), "본 그물 칸", int(cnt[main_c]), "덩어리", int((cnt > 0).sum()))
    # 턱오르기로 본 그물에 붙는 덩어리
    Mm = coo_matrix((np.ones(len(ea) + len(ma)), (ea + ma, eb + mb)), shape=(N, N)); _, lab2 = connected_components(Mm, directed=False)
    reach_m = set(np.nonzero(lab2 == lab2[np.nonzero(lab == main_c)[0][0]])[0])
    # 못 가는 걷는 자리 칸 = 그 칸에 본 그물 점이 하나도 없음
    good = np.zeros(len(X), bool); good[NI[lab == main_c]] = True
    mantle = np.zeros(len(X), bool)
    for k in reach_m:
        if lab[k] != main_c: mantle[NI[k]] = True
    bad = inw & ~good
    from scipy.spatial import cKDTree
    def clusters(mask, tag):
        ids = np.nonzero(mask)[0]
        if len(ids) == 0: return []
        P = np.c_[X[ids], Y[ids]]; pr = cKDTree(P).query_pairs(STEP * 1.5, output_type="ndarray")
        n_, lb = connected_components(coo_matrix((np.ones(len(pr)), (pr[:, 0], pr[:, 1])), shape=(len(ids), len(ids))) if len(pr) else coo_matrix((len(ids), len(ids))))
        out = []
        for c in range(n_):
            j = ids[lb == c]
            if len(j) < 4: continue
            smp = j[:: max(1, len(j) // 5)][:5]
            out.append(dict(smp=[(round(float(X[q]),1), round(float(Y[q]),1)) for q in smp], kind=tag, m2=round(len(j) * STEP * STEP, 2), x=round(float(X[j].mean()), 1), y=round(float(Y[j].mean()), 1),
                            box=[round(float(X[j].min()), 1), round(float(Y[j].min()), 1), round(float(X[j].max()), 1), round(float(Y[j].max()), 1)],
                            nofloor=int(sum(len(floors[q]) == 0 for q in j))))
        return sorted(out, key=lambda q: -q["m2"])
    res = {"못감": clusters(bad & ~mantle, "못감"), "턱오르기만": clusters(bad & mantle, "턱오르기만")}
    # 낙차: 본 그물 점 옆(0.4 m)이 1 m 넘게 낮고 그 사이에 막는 것(난간·벽) 없음
    zmain = np.full(len(X), np.nan);
    for k in np.nonzero(lab == main_c)[0]:
        i = NI[k]; zmain[i] = NZ[k] if np.isnan(zmain[i]) else max(zmain[i], NZ[k])
    drop = np.zeros(len(X), bool)
    for i in np.nonzero(~np.isnan(zmain) & inw)[0]:
        ix, iy = divmod(i, NY); z0 = zmain[i]
        for dx, dy in ((2, 0), (-2, 0), (0, 2), (0, -2)):
            jx, jy = ix + dx, iy + dy
            if not (0 <= jx < NX and 0 <= jy < NY): continue
            j = jx * NY + jy; zj = zl[j]
            if len(zj) == 0 or zj.max() > z0 - 1.0: continue
            m_ = (ix + dx // 2) * NY + iy + dy // 2
            if np.any((zl[m_] > z0 + 0.3) & (zl[m_] < z0 + 1.3)) or np.any((zj > z0 + 0.3) & (zj < z0 + 1.3)): continue
            drop[i] = True; break
    res["낙차"] = clusters(drop, "낙차")
    json.dump(res, open(os.path.join(G, "walk_net.json"), "w"), ensure_ascii=False, indent=0)
    for k, v in res.items():
        print(k, len(v), "덩어리", round(sum(q["m2"] for q in v), 1), "m²")
        for q in v[:12]: print("  ", q)


if __name__ == "__main__": main()
