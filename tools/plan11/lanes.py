"""길 면: 국토지리원 골목 가장자리 선(gsi.json) → 길 다각형(진짜 폭).
방법: 가장자리 선을 r 만큼 부풀렸다가 r 만큼 줄이면, 폭 2r 안으로 마주 보는 두 선 사이만 남음(= 길). 혼자 있는 선은 사라짐.
     골목(2221·2223)은 r 3.2 m, 찻길(2201·2203)은 r 7.5 m. 집 윤곽은 뺌.
python3 lanes.py data/base.json data/gsi.json OUT.json [그림.png]  → {"lane": [{"ext": […], "holes": [[…]…]}…], "road": […]} + 길 가운데선마다 폭(가장자리까지 거리×2)
"""
import sys, json
import numpy as np
from shapely.geometry import LineString, Polygon, MultiPolygon, Point, mapping
from shapely.ops import unary_union

def strip(lines, r, q=4):
    U = unary_union([LineString(l) for l in lines if len(l) > 1])
    return U.buffer(r, quad_segs=q).buffer(-r * 0.985, quad_segs=q).buffer(0.05)

def polys(g):
    return [p for p in (g.geoms if isinstance(g, MultiPolygon) else [g]) if not p.is_empty and p.area > 1.5]

def main():
    bp, gp, out = sys.argv[1:4]; J = json.load(open(bp)); G = json.load(open(gp)); R = G["road"]
    Bu = unary_union([Polygon(b["poly"]).buffer(0) for b in J["buildings"] if len(b["poly"]) > 3])
    lane = strip(R.get("2221", []) + R.get("2223", []), 3.2).difference(Bu.buffer(0.05))
    road = strip(R.get("2201", []) + R.get("2203", []), 7.5).difference(Bu.buffer(0.05))
    lane = lane.difference(road.buffer(0.02))
    # 길 가운데선(OSM) 위 폭: 가장 가까운 길 면 가장자리까지 거리 × 2
    allp = unary_union([lane, road]); edge = allp.boundary; W = []
    for P in J["paths"]:
        ls = LineString(P["pts"]); ws = []
        for t in np.arange(1.0, ls.length, 2.0):
            p = ls.interpolate(t)
            if allp.contains(p): ws.append(round(2 * p.distance(edge), 2))
        if ws: W.append(dict(id=P["id"], kind=P["kind"], n=len(ws), w_med=float(np.median(ws)), w_min=min(ws), w_max=max(ws)))
    def dump(g): return [dict(ext=[[round(x, 2), round(y, 2)] for x, y in p.exterior.coords], holes=[[[round(x, 2), round(y, 2)] for x, y in h.coords] for h in p.interiors if Polygon(h).area > 0.5]) for p in polys(g)]
    D = dict(lane=dump(lane), road=dump(road), widths=W)      # 길 면마다 바깥 테두리 + 구멍(길로 둘러싸인 블록)
    json.dump(D, open(out, "w")); wl = [w["w_med"] for w in W if w["kind"] != "road"]
    print("[plan11] 길 면: 골목", round(lane.area), "m², 찻길", round(road.area), "m² | 골목 폭 중간", round(float(np.median(wl)), 2), "m, 1.6 m 밑", round(100 * np.mean(np.asarray(wl) < 1.6)), "%")
    if len(sys.argv) > 4:
        import matplotlib; matplotlib.use("Agg"); import matplotlib.pyplot as plt
        fig, ax = plt.subplots(figsize=(20, 18))
        for b in J["buildings"]:
            p = np.asarray(b["poly"]); ax.fill(p[:, 0], p[:, 1], color="#cfc4b4", ec="#776", lw=.3)
        for g, c in ((road, "#9aa0a8"), (lane, "#e08a3c")):
            for p in polys(g):
                x, y = p.exterior.xy; ax.fill(x, y, color=c, ec="k", lw=.3, alpha=.9)
                for h in p.interiors:
                    x, y = h.xy; ax.fill(x, y, color="w", ec="k", lw=.3)
        for P in J["paths"]:
            q = np.asarray(P["pts"]); ax.plot(q[:, 0], q[:, 1], color="#06c", lw=.7, ls="--")
        ax.set_xlim(-10, J["size"][0] + 10); ax.set_ylim(-10, J["size"][1] + 10); ax.set_aspect("equal"); fig.tight_layout(); fig.savefig(sys.argv[4], dpi=70)
if __name__ == "__main__":
    main()
