"""v11 사잇길: 골목·찻길에 안 닿는 집(문 닿는 거리 REACH 밖)마다 이웃 집 틈으로 가장 가까운 길까지 좁은 길을 냄(실제 동네도 그럼).
- 0.5 m 격자. 집 벽에서 CLEAR 안은 못 지남(길 폭 = 2 × CLEAR 이상 틈만), 선로 자갈 띠도 못 지남(건널목 빼고).
- 비용 = 거리 × (1 + SLOPE_K × 땅 기울기) — 가파른 비탈보다 평평한 틈을 고름. 모든 길 칸에서 한 번에 퍼뜨린 비용 지도를 집마다 거꾸로 따라감.
- 길이 MAXLEN 넘게 걸리거나 못 가면(상점가 뒤채처럼 사방이 막힘) = 앞집에 붙임(attached: 그 집을 지나 들어감).
- 사잇길 폭 W. 여러 집이 같은 틈을 쓰면 하나로 합쳐짐.
python3 sidepaths.py data/base.json data/lanes.json data/houses.json [data/pads.json]   → lanes.json 에 side(면)·side_paths(선)·attached 추가
"""
import sys, json
import numpy as np
from scipy import ndimage
from shapely.geometry import Polygon, LineString, Point
from shapely.ops import unary_union
from skimage.graph import MCP_Geometric
from skimage.draw import polygon as rpoly

C, CLEAR, W, REACH, SLOPE_K, MAXLEN, CLIFF = 0.5, 0.42, 0.9, 6.0, 3.0, 60.0, 1.2


def polys(g):
    if g.is_empty: return []
    return [p for p in (g.geoms if hasattr(g, "geoms") else [g]) if isinstance(p, Polygon) and p.area > 0.3]


def dump(g):
    return [dict(ext=[[round(x, 2), round(y, 2)] for x, y in p.exterior.coords],
                 holes=[[[round(x, 2), round(y, 2)] for x, y in h.coords] for h in p.interiors if Polygon(h).area > 0.3]) for p in polys(g)]


def main():
    bp, lp, hp = sys.argv[1:4]
    LJ = json.load(open(lp)); HS = json.load(open(hp))["houses"]
    PR = json.load(open(sys.argv[4]))["houses"] if len(sys.argv) > 4 else None
    find(bp, LJ, HS, PR=PR)
    json.dump(LJ, open(lp, "w"))


def find(bp, LJ, HS, PR=None, need_ids=None):
    """LJ(골목 자료)를 고쳐 사잇길을 넣고 돌려줌. need_ids 를 주면 그 집들만(2층 access.py: 문을 못 단 집)."""
    J = json.load(open(bp))
    from dem import Ground
    GR = Ground(bp); Hd = GR.Hs; d = J["dem"]
    X0, Y0 = -30.0, -40.0; X1, Y1 = J["size"][0] + 30, J["size"][1] + 30
    nx, ny = int((X1 - X0) / C), int((Y1 - Y0) / C)
    def rast(geoms):
        m = np.zeros((ny, nx), bool)
        for g in geoms:
            for p in polys(g):
                q = np.asarray(p.exterior.coords); r, c = rpoly((q[:, 1] - Y0) / C, (q[:, 0] - X0) / C, (ny, nx)); m[r, c] = True
                for h in p.interiors:
                    q = np.asarray(h.coords); r, c = rpoly((q[:, 1] - Y0) / C, (q[:, 0] - X0) / C, (ny, nx)); m[r, c] = False
        return m
    def P(k): return [Polygon(p["ext"], p["holes"]).buffer(0) for p in LJ.get(k, [])]
    LJ["lane"] = [p for p in LJ["lane"] if p.get("kind") != "side"]           # 다시 돌릴 때 지난 사잇길은 뺌
    walk = P("lane") + P("road") + P("crossings")
    WALK = unary_union(walk)
    bld = [Polygon(b["poly"]).buffer(0) for b in J["buildings"] if len(b["poly"]) > 3 and str(b.get("ft")) != "3111"]
    mB = rast(bld); mW = rast(walk); mR = rast(P("rail"))
    clear = ndimage.distance_transform_edt(~mB) * C
    yy, xx = np.mgrid[0:ny, 0:nx]; gx = xx * C + X0; gy = yy * C + Y0
    Z = ndimage.map_coordinates(Hd, [gy - d["y0"], gx - d["x0"]], order=1, mode="nearest")
    gzy, gzx = np.gradient(Z, C); slope = np.hypot(gzx, gzy)
    cost = (1.0 + SLOPE_K * np.minimum(slope, 1.5)) * C
    cost[(clear < CLEAR) | mR] = np.inf
    if GR.real: cost[slope > CLIFF] = np.inf                    # 실측 땅의 턱(옹벽·벼랑)은 못 넘음
    cost[mW] = C * 0.2
    m = MCP_Geometric(cost, fully_connected=True)
    starts = list(zip(*np.where(mW)))
    cum, _ = m.find_costs(starts)
    paths, attached, lines = [], {}, []
    HP = {h["id"]: Polygon(h["poly"]).buffer(0) for h in HS}
    need = [h for h in HS if HP[h["id"]].area >= 14.0 and HP[h["id"]].distance(WALK) > REACH]      # 14 m² 밑 딴채는 pads P7 이 집에 붙임
    if need_ids is not None:
        need = [h for h in HS if HP[h["id"]].area >= 14.0 and h["id"] in need_ids]
    elif PR is not None:                                       # pads.json 을 주면: 문 못 단 집(실측으로 높이가 안 맞는 골목만 가까운 집 포함)
        has = {p["id"].split(".")[0] for p in PR if p["door"]}
        nd = {p["id"].split(".")[0] for p in PR if not p["door"] and p["id"].split(".")[0] not in has}
        need = [h for h in HS if HP[h["id"]].area >= 14.0 and h["id"] in nd]
    for h in need:
        g = HP[h["id"]]
        ring = g.buffer(CLEAR + 0.6).difference(g.buffer(CLEAR - 0.05))
        mr = rast([ring]) & np.isfinite(cum)
        if not mr.any():
            attached[h["id"]] = None; continue
        idx = np.argmin(np.where(mr, cum, np.inf)); r0, c0 = np.unravel_index(idx, cum.shape)
        tb = m.traceback((r0, c0))
        pts = [(c * C + X0 + C / 2, r * C + Y0 + C / 2) for r, c in tb]
        k = max([i for i, (r, c) in enumerate(tb) if mW[r, c]] or [0])        # traceback = 길 칸 → 집. 마지막 길 칸부터
        pts = pts[k:]
        ls = LineString(pts).simplify(0.35) if len(pts) > 1 else None
        if ls is None or ls.length > MAXLEN:
            attached[h["id"]] = None; continue
        lines.append(ls)
        paths.append(dict(house=h["id"], pts=[[round(x, 2), round(y, 2)] for x, y in ls.coords], len=round(ls.length, 1)))
    # 못 간 집 = 가장 가까운 (문 있는) 이웃 집에 붙임
    ok = [hid for hid in HP if hid not in attached and hid not in {n["id"] for n in need}] + [p["house"] for p in paths]
    for hid in list(attached):
        g = HP[hid]; best = min(ok, key=lambda o: g.distance(HP[o])); attached[hid] = best
    side = unary_union([l.buffer(W / 2, cap_style=1, join_style=1) for l in lines]).difference(unary_union(bld).buffer(0.02)).difference(WALK) if lines else Polygon()
    LJ["lane"] = [p for p in LJ["lane"] if p.get("kind") != "side"] + [dict(p, kind="side") for p in dump(side)]   # pads.py 가 골목으로 읽게
    LJ.update(side=dump(side), side_paths=paths, attached=attached, note_side="sidepaths.py: 골목에 안 닿는 집의 사잇길(폭 %.1f m)·앞집에 붙은 뒤채" % W)
    L = [p["len"] for p in paths]
    print("[plan11] 사잇길: 길 안 닿는 집", len(need), "→ 사잇길", len(paths), "(길이 가운데", round(float(np.median(L)), 1) if L else 0, "m, 최대", max(L) if L else 0,
          ") · 앞집에 붙임", len(attached), "| 면", round(side.area), "m²")
    return LJ


if __name__ == "__main__":
    main()
