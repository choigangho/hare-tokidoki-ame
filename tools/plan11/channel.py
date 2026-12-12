"""v11 덮인 물길(새로 넣는 한 곳): 학교 동쪽 골에서 모인 물이 길 밑으로 → 육교 바로 밑 선로 밑 굴 → 번화가 밑 → 바다.
물 흐름(1 m 땅에서 D8 흐름 모음)이 실제로 선로를 넘는 자리 = 육교 발치(약 267, 90, 모인 넓이 0.6 ha) 라서 그 줄을 따름.
실제 동네처럼 물길은 길 밑을 지나게: 지나는 점(WAY) 사이를 비용 지도(길 1 · 맨땅 4 · 집 밑 60)로 이어 붙임.
토막(kind):
 open      열린 도랑(U자 측구 + 쇠살 뚜껑 군데군데), 폭 0.6, 깊이 0.6
 culvert   상자 굴(ボックスカルバート): 안 폭 1.8(물길 1.1 + 마른 턱 0.7) × 높이 1.35 → 사람이 허리 숙여 지남(3장 「머리 숙여」)
 ledge     열린 물길 + 관리 턱(골목 바닥보다 1.5~2 m 낮음), 霧屋 반지하 뒷문이 이 턱으로 열림
 grate     열린 도랑이 길 안을 지나는 곳: 쇠살 뚜껑을 덮어 길 면과 같은 높이(걸어도 됨)
 covered   뚜껑 덮인 물길(蓋暗渠): 위는 그냥 길(콘크리트 뚜껑 줄), 안은 못 들어감(0.9 × 0.9)
바닥 높이(invert) = 땅 − 덮개 두께 − 안 높이, 아래로 갈수록 내려가기만(기울기 0.5 % 이상). 선로 밑은 선로 높이 − 0.9 − 안 높이.
python3 channel.py data/base.json data/lanes.json PADS.json OUT/channel_v11.json
"""
import sys, json, math
import numpy as np
from scipy import ndimage
from shapely.geometry import Polygon, LineString, Point
from shapely.ops import unary_union
from skimage.graph import MCP_Geometric
from skimage.draw import polygon as rpoly

C = 0.5
# 지나는 점과 그 점부터의 토막 종류(사람이 정한 줄기 — 흐름 계산으로 찾은 골을 길 위로 옮긴 것)
WAY = [((243.0, 150.0), "open"),       # 학교 동쪽 골 머리(찻길 가 측구)
       ((254.4, 111.1), "culvert"),    # 선로 북쪽 옆길 가 빈 땅 = 굴 입구(육교 서쪽 발치) — 입구 구덩이가 길 밖에 들어가는 자리(ledger)
       ((261.5, 86.0), "ledge"),       # 찻길 건너 육교 남쪽 발치 틈 = 굴 출구, 열린 물길
       ((260.0, 77.0), "covered"),     # 번화가(지붕 없앤 상점가) 밑
       ((259.3, 64.0), "covered"),     # 옆 골목 따라 남쪽
       ((276.0, 14.0), "covered"),     # 바닷가 큰길
       ((262.0, -38.0), None)]         # 범위 밖 바다로
SEC = dict(open=dict(w=0.6, h=0.6, cover=0.0), culvert=dict(w=1.8, h=1.35, cover=0.35, ledge=0.7),
           ledge=dict(w=2.2, h=1.8, cover=0.0, ledge=0.7), covered=dict(w=0.9, h=0.9, cover=0.25), grate=dict(w=0.6, h=0.6, cover=0.0))
MIN_SLOPE = 0.005


def main():
    bp, lp, pp, out = sys.argv[1:5]
    J = json.load(open(bp)); LJ = json.load(open(lp)); R = json.load(open(pp)); d = J["dem"]
    from dem import Ground
    Hs = Ground(bp).Hs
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
    cost = np.full((ny, nx), 4.0); cost[rast(walk)] = 1.0; cost[rast([b.buffer(1.3) for b in bld])] = 60.0     # 1층 놓기 담당(ledger V2): 가장 넓은 토막(ledge 폭 2.2)이 집 몸에 안 닿게 반폭 + 0.2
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
    # 1층 놓기 담당: 물길 반폭 + 0.15 안에 집 몸이 있으면 그만큼 밀어냄(물길이 집 벽을 뚫지 않게)
    bld_u = unary_union(bld)
    for _ in range(3):
        for i, (q, k) in enumerate(zip(Q, K)):
            need = SEC[k]["w"] / 2 + 0.15; pt = Point(q); dd = bld_u.distance(pt)
            if dd >= need: continue
            from shapely.ops import nearest_points
            a = np.asarray(nearest_points(bld_u, pt)[0].coords[0]); v = q - a; L_ = np.linalg.norm(v)
            if L_ < 1e-6: continue
            Q[i] = q + v / L_ * (need - dd + 0.02)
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
    # 걷는 면 안을 지나는 열린 도랑 = 쇠살 뚜껑(グレーチング) 덮은 측구 — 길에 구멍을 내지 않음(만나는 자리 모델링)
    walk_u = unary_union(walk)
    K = ["grate" if k == "open" and walk_u.buffer(0.3).contains(Point(q)) else k for q, k in zip(Q, K)]
    # 열린 물길(ledge)이 찻길·골목을 가로지르는 곳 = 굴(덮음) — 길 면에 구멍을 내지 않음. 霧屋 옆 길 밖 토막만 열림
    K = ["culvert" if k == "ledge" and walk_u.buffer(-0.2).intersects(Point(q).buffer(SEC["ledge"]["w"] / 2)) else k for q, k in zip(Q, K)]
    road_pts = np.asarray([p for r in LJ.get("road_cl", []) for p in r["pts"]], float)
    def road_top(x, y):
        if not len(road_pts): return None
        dd = np.hypot(road_pts[:, 0] - x, road_pts[:, 1] - y); m = dd < 9.0
        return float(road_pts[m, 2].min()) if m.any() else None             # 5 m 안 가장 낮은 찻길 면(찻길 폭 안 어디서든 덮이게)
    inv = np.zeros(n)
    for i, (q, k) in enumerate(zip(Q, K)):
        s = SEC[k]; top = zg[i]
        rt = rail_top(*q) if k == "culvert" else None
        if k == "culvert":                                      # 굴 지붕(판 포함)은 위 면(찻길·골목 포장 0.3, 선로 자갈 0.6) 밑에서 끝남 — ledger V2
            rd_ = road_top(*q)
            top = min(top, rd_) if rd_ is not None else top
            top = top - 0.45 if rt is None else min(top - 0.45, rt - 0.6)       # 포장 0.3 + 여유 0.15(찻길 높이 읽기 차)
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
    # 굴 입구(1층 조각): 구덩이(길이 3.3 × 폭 1.8) + 옆 점검 계단(폭 1.1). 걷는 면·집과 안 겹치는 방향만(ledger V2).
    #   들어오는 측구는 구덩이 벽 위에서 떨어짐(낙차). 구덩이 둘레 가드펜스는 4층 몫.
    portal = None
    if "culvert" in K:
        i0 = K.index("culvert"); q0 = Q[i0]; zb = float(inv[i0]); zt = float(zg[i0])
        v_in = Q[i0 + 1] - q0; v_in /= max(np.linalg.norm(v_in), 1e-9)               # 굴이 나아가는 쪽
        block = unary_union([walk_u, unary_union(bld).buffer(0.3)])
        zt_at = lambda p: float(ndimage.map_coordinates(Hs, [[p[1] - d["y0"]], [p[0] - d["x0"]]], order=1, mode="nearest")[0])
        best = None
        for ang in np.radians(np.arange(0, 360, 10)):
            v = np.array([math.cos(ang), math.sin(ang)])
            if v @ v_in < 0.3: continue                                              # 굴 쪽을 향해 내려감
            pit = LineString([q0 - v * 3.0, q0 + v * 0.3]).buffer(0.9, cap_style=2)
            n_ = np.array([-v[1], v[0]])
            for sd in (1, -1):
                s0 = q0 - v * 0.2 + n_ * 1.5 * sd
                for _ in range(3):                                                   # 계단 위 끝 = 그 자리 땅 높이(묻히지 않게)
                    nst = max(1, int(math.ceil((zt_at(s0 - v * (locals().get("run", 3.0))) - (zb + 0.3)) / 0.18))); run = nst * 0.28
                ztop = zt_at(s0 - v * run)
                st = LineString([s0 - v * run, s0]).buffer(0.55, cap_style=2)
                bad = pit.intersection(block).area + st.intersection(block).area
                score = bad * 100 - float(v @ v_in)
                if best is None or score < best[0]: best = (score, bad, v, n_ * sd, pit, st, s0, nst, run, ztop)
        _, bad, v, n_, pit, st, s0, nst, run, ztop = best
        portal = dict(pit=[[round(a, 2), round(b, 2)] for a, b in pit.exterior.coords], floor=round(zb, 2), top=round(zt, 2),
                      stair=dict(poly=[[round(a, 2), round(b, 2)] for a, b in st.exterior.coords], s0=[round(float(x), 2) for x in s0 - v * run],
                                 v=[round(float(x), 3) for x in v], n=[round(float(x), 3) for x in n_], z0=round(ztop, 2), z1=round(zb + 0.3, 2), nst=nst),
                      clash_m2=round(bad, 2))
    out_j = dict(note="덮인 물길(새로 넣음). 좌표 m, invert = 물길 바닥 높이", pts=[[round(float(a), 2), round(float(b), 2)] for a, b in Q],
                 ground=[round(float(v), 2) for v in zg], invert=[round(float(v), 2) for v in inv], kind=K, sections=secs,
                 kiriya_candidates=cand, crawl=dict(clear_h=SEC["culvert"]["h"], ledge_w=SEC["culvert"]["ledge"]), portal=portal)
    json.dump(out_j, open(out, "w"), ensure_ascii=False)
    print("[plan11] 물길", round(ls.length), "m:", " / ".join(f"{s['kind']} {s['t'][1] - s['t'][0]:.0f} m" for s in secs),
          "| 굴 깊이(땅−바닥) 최대", round(float(max(zg[i] - inv[i] for i in range(n) if K[i] == "culvert")), 2), "| 霧屋 후보", [c["id"] for c in cand], "| 굴 입구 겹침", portal and portal["clash_m2"])


if __name__ == "__main__":
    main()
