"""v11 덮인 물길(새로 넣는 한 곳): 학교 동쪽 골에서 모인 물이 길 밑으로 → 육교 바로 밑 선로 밑 굴 → 번화가 밑 → 바다.
물 흐름(1 m 땅에서 D8 흐름 모음)이 실제로 선로를 넘는 자리 = 육교 발치(약 267, 90, 모인 넓이 0.6 ha) 라서 그 줄을 따름.
실제 동네처럼 물길은 길 밑을 지나게: 지나는 점(WAY) 사이를 비용 지도(길 1 · 맨땅 4 · 집 밑 60)로 이어 붙임.
토막(kind):
 open      열린 도랑(U자 측구 + 쇠살 뚜껑 군데군데), 폭 0.6, 깊이 0.6
 culvert   상자 굴(ボックスカルバート): 안 폭 1.8(물길 1.1 + 마른 턱 0.7) × 높이 1.35 → 사람이 허리 숙여 지남(3장 「머리 숙여」)
 ledge     열린 물길 + 관리 턱(골목 바닥보다 1.5~2 m 낮음), 霧屋 반지하 뒷문이 이 턱으로 열림
 covered   뚜껑 덮인 물길(蓋暗渠): 위는 그냥 길(콘크리트 뚜껑 줄), 안은 못 들어감(0.9 × 0.9)
바닥 높이(invert) = 땅 − 덮개 두께 − 안 높이, 아래로 갈수록 내려가기만(기울기 0.5 % 이상). 선로 밑은 선로 높이 − 0.9 − 안 높이.
python3 channel.py data/base.json data/lanes.json PADS.json OUT/channel_v11.json
"""
import sys, json
import numpy as np
from scipy import ndimage
from shapely.geometry import Polygon, LineString, Point
from shapely.ops import unary_union
from skimage.graph import MCP_Geometric
from skimage.draw import polygon as rpoly

C = 0.5
# 지나는 점과 그 점부터의 토막 종류(사람이 정한 줄기 — 흐름 계산으로 찾은 골을 길 위로 옮긴 것)
WAY = [((243.0, 150.0), "open"),       # 학교 동쪽 골 머리(찻길 가 측구)
       ((255.5, 109.5), "culvert"),    # 선로 북쪽 옆길 = 굴 입구(육교 서쪽 발치)
       ((261.5, 86.0), "ledge"),       # 찻길 건너 육교 남쪽 발치 틈 = 굴 출구, 열린 물길
       ((260.0, 77.0), "covered"),     # 번화가(지붕 없앤 상점가) 밑
       ((259.3, 64.0), "covered"),     # 옆 골목 따라 남쪽
       ((276.0, 14.0), "covered"),     # 바닷가 큰길
       ((262.0, -38.0), None)]         # 범위 밖 바다로
SEC = dict(open=dict(w=0.6, h=0.6, cover=0.0), culvert=dict(w=1.8, h=1.35, cover=0.35, ledge=0.7),
           ledge=dict(w=2.2, h=1.8, cover=0.0, ledge=0.7), covered=dict(w=0.9, h=0.9, cover=0.25))
MIN_SLOPE = 0.005


def main():
    bp, lp, pp, out = sys.argv[1:5]
    J = json.load(open(bp)); LJ = json.load(open(lp)); R = json.load(open(pp)); d = J["dem"]
    Hd = np.load(bp.replace(".json", "_dem.npz"))["H"].astype(float); Hs = ndimage.gaussian_filter(Hd, 2.5)
    X0, Y0, X1, Y1 = 200.0, -45.0, 300.0, 160.0; nx, ny = int((X1 - X0) / C), int((Y1 - Y0) / C)
    def rast(geoms):
        m = np.zeros((ny, nx), bool)
        for g in geoms:
            for p in getattr(g, "geoms", [g]):
                if p.is_empty or not hasattr(p, "exterior"): continue
                q = np.asarray(p.exterior.coords); r, c = rpoly((q[:, 1] - Y0) / C, (q[:, 0] - X0) / C, (ny, nx)); m[r, c] = True
        return m
    walk = [Polygon(p["ext"], p["holes"]).buffer(0) for k in ("lane", "road", "crossings", "rail") for p in LJ.get(k, [])]
    bld = [Polygon(b["poly"]).buffer(0) for b in J["buildings"] if len(b["poly"]) > 3 and str(b.get("ft")) != "3111"]
    cost = np.full((ny, nx), 4.0); cost[rast(walk)] = 1.0; cost[rast([b.buffer(0.3) for b in bld])] = 60.0
    m = MCP_Geometric(cost, fully_connected=True)
    ij = lambda p: (int((p[1] - Y0) / C), int((p[0] - X0) / C))
    xy = lambda rc: (rc[1] * C + X0 + C / 2, rc[0] * C + Y0 + C / 2)
    pts, kinds = [], []
    for (a, k), (b, _) in zip(WAY[:-1], WAY[1:]):
        m.find_costs([ij(a)], [ij(b)]); tb = m.traceback(ij(b))
        seg = LineString([a] + [xy(rc) for rc in tb[1:-1]] + [b]).simplify(0.6)
        q = list(seg.coords)
        if pts: q = q[1:]
        pts += q; kinds += [k] * len(q)
    P = np.asarray(pts); ls = LineString(P)
    # 1 m 로 다시 찍고 종류·높이
    n = int(ls.length) + 1; S = np.linspace(0, ls.length, n); Q = np.array([ls.interpolate(t).coords[0] for t in S])
    cut = [ls.project(Point(w)) for w, _ in WAY]
    K = [next(WAY[i][1] for i in range(len(cut) - 1) if cut[i] <= s <= cut[i + 1] + 1e-6) for s in S]
    zg = ndimage.map_coordinates(Hs, [Q[:, 1] - d["y0"], Q[:, 0] - d["x0"]], order=1, mode="nearest")
    rail = unary_union([LineString([p[:2] for p in r["pts"]]).buffer(2.0) for r in LJ.get("rail_cl", [])])
    rz = {}
    for r in LJ.get("rail_cl", []):
        for p in r["pts"]: rz[(round(p[0]), round(p[1]))] = p[2]
    def rail_top(x, y):
        best = None
        for r in LJ.get("rail_cl", []):
            A = np.asarray(r["pts"]); i = np.argmin(np.hypot(A[:, 0] - x, A[:, 1] - y))
            dd = np.hypot(A[i, 0] - x, A[i, 1] - y)
            if dd < 3 and (best is None or A[i, 2] > best): best = A[i, 2]
        return best
    inv = np.zeros(n)
    for i, (q, k) in enumerate(zip(Q, K)):
        s = SEC[k]; top = zg[i]
        rt = rail_top(*q) if k == "culvert" else None
        if rt is not None: top = max(top, rt + 0.55)           # 선로: 자갈 + 침목 + 굴 지붕 판
        inv[i] = top - s["cover"] - s["h"]
    for i in range(1, n):                                       # 아래로만
        inv[i] = min(inv[i], inv[i - 1] - MIN_SLOPE * (S[i] - S[i - 1]))
    secs = []
    for i, k in enumerate(K):
        if secs and secs[-1]["kind"] == k: secs[-1]["t"][1] = round(float(S[i]), 2)
        else: secs.append(dict(kind=k, t=[round(float(S[i]), 2), round(float(S[i]), 2)], **SEC[k]))
    # 霧屋 자리 후보: 열린 물길(ledge) 토막에서 3 m 안에 벽이 닿는 집(반지하 뒷문이 턱으로)
    led = unary_union([LineString(Q[[j for j in range(n) if K[j] == "ledge"]]).buffer(3.0)]) if K.count("ledge") > 1 else Polygon()
    cand = [dict(id=h["id"], area=round(Polygon(h["poly"]).area, 1), z=h["z"]) for h in R["houses"] if Polygon(h["poly"]).intersects(led)]
    out_j = dict(note="덮인 물길(새로 넣음). 좌표 m, invert = 물길 바닥 높이", pts=[[round(float(a), 2), round(float(b), 2)] for a, b in Q],
                 ground=[round(float(v), 2) for v in zg], invert=[round(float(v), 2) for v in inv], kind=K, sections=secs,
                 kiriya_candidates=cand, crawl=dict(clear_h=SEC["culvert"]["h"], ledge_w=SEC["culvert"]["ledge"]))
    json.dump(out_j, open(out, "w"), ensure_ascii=False)
    print("[plan11] 물길", round(ls.length), "m:", " / ".join(f"{s['kind']} {s['t'][1] - s['t'][0]:.0f} m" for s in secs),
          "| 굴 깊이(땅−바닥) 최대", round(float(max(zg[i] - inv[i] for i in range(n) if K[i] == "culvert")), 2), "| 霧屋 후보", [c["id"] for c in cand])


if __name__ == "__main__":
    main()
