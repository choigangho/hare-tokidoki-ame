"""동네 비교 숫자(우리 마을 ↔ 실제 마을 오노미치 등). 두 쪽 다 같은 꼴(town.json)로 바꾼 뒤 같은 계산을 돌림.
town.json = {
  "name": "…", "box": [x0, x1, y0, y1],                     # m, y 남+ 이든 북+ 이든 상관없음(거리만 씀)
  "dem": {"x0":…, "y0":…, "S": 격자 m, "H": [[…]]},          # H[i][j] = 땅 높이(i = y, j = x). 실제 마을은 국토지리원 5 m DEM 그대로
  "paths": [{"id":…, "kind": "lane"|"stair"|"road", "pts": [[x,y,z?],…], "w": 폭 m 또는 null}],
  "buildings": [{"id":…, "poly": [[x,y],…]}]
}
python3 metrics.py town.json [--smooth 5] [--out metrics.json]
python3 metrics.py --from-land /tmp/landS2 town_ours.json         # land.py 결과 → town.json
--smooth 5: 땅을 5 m 격자로 뭉갠 뒤 옹벽·단 숫자를 셈(실제 마을 DEM 이 5 m 라 공정하게).
항목 설명은 /mnt/project-files/land_plan/compare_spec.md"""
import sys, json, math, argparse, collections
import numpy as np
from shapely.geometry import LineString, Polygon, Point, box as sbox
from shapely.ops import unary_union
from shapely.strtree import STRtree
from scipy import ndimage

def from_land(d, out):
    A = json.load(open(f"{d}/access.json")); V = np.load(f"{d}/view3d.npz"); J = json.load(open(f"{d}/view3d.json"))
    T = dict(name=d, box=list(A["box"]), dem=dict(x0=float(V["x0"]), y0=float(V["y0"]), S=float(V["S"]), H=np.asarray(V["H"]).round(2).tolist()),
             paths=[dict(id=p["id"], kind="stair" if p["kind"] == "stair" else "lane", pts=p["line"], w=p["w"]) for p in A["paths"]],
             buildings=[dict(id=s["id"], poly=s["poly"]) for s in J["solids"]])
    json.dump(T, open(out, "w")); print("ok", out)

def run(T, smooth):
    x0, x1, y0, y1 = T["box"]; BX = sbox(x0, y0, x1, y1); area_ha = BX.area / 1e4
    D = T["dem"]; H = np.asarray(D["H"], float); S = float(D["S"]); dx0, dy0 = float(D["x0"]), float(D["y0"])
    if smooth and smooth > S:
        k = int(round(smooth / S)); H = ndimage.uniform_filter(H, k, mode="nearest")
    def hz(p):
        return float(ndimage.map_coordinates(H, [[(p[1] - dy0) / S], [(p[0] - dx0) / S]], order=1, mode="nearest")[0])
    bl = [Polygon(b["poly"]).buffer(0) for b in T["buildings"]]
    bl = [b for b in bl if b.area > 4 and b.intersects(BX)]
    tree = STRtree(bl)
    paths = []
    for p in T["paths"]:
        ls = LineString(np.asarray(p["pts"], float)[:, :2]).intersection(BX)
        if ls.is_empty: continue
        for g in getattr(ls, "geoms", [ls]):
            if g.length > 0.5: paths.append((p, g))
    R = collections.OrderedDict()
    # A. 길
    Ltot = sum(g.length for _, g in paths)
    R["A1 길 총길이 m / ha"] = round(Ltot / area_ha, 1)
    R["A4 계단 비율 %"] = round(100 * sum(g.length for p, g in paths if p["kind"] == "stair") / max(Ltot, 1), 1)
    # 1 m 마다: 맑은 폭(양옆 가장 가까운 건물 사이, 8 m 까지 봄), 길 옆 높이차(좌우 3 m 땅), 기울기
    cw_bins = collections.Counter(); runs = []; side_dz = []; grades = []
    for p, g in paths:
        cur = 0.0
        for t in np.arange(0.5, g.length, 1.0):
            a = np.asarray(g.interpolate(max(t - 0.5, 0)).coords[0]); b = np.asarray(g.interpolate(min(t + 0.5, g.length)).coords[0])
            u = b - a; u /= (np.linalg.norm(u) + 1e-9); n = np.array([-u[1], u[0]]); c = np.asarray(g.interpolate(t).coords[0])
            ws = []
            for sgn in (+1, -1):
                ray = LineString([c, c + sgn * n * 8.0]); hit = 8.0
                for i in tree.query(ray):
                    x = ray.intersection(bl[i])
                    if not x.is_empty: hit = min(hit, Point(c).distance(x))
                ws.append(hit)
            cw = ws[0] + ws[1]
            cw_bins["≤1.2" if cw <= 1.2 else "1.2~2" if cw <= 2 else "2~4" if cw <= 4 else "4~8" if cw < 16 else "트임(양옆 8 m 안 건물 없음)"] += 1
            if cw <= 1.6: cur += 1
            else:
                if cur: runs.append(cur); cur = 0
            zl, zr = hz(c + n * 3), hz(c - n * 3); side_dz.append(abs(zl - zr))
            grades.append(abs(hz(b) - hz(a)) / max(np.linalg.norm(b - a), 0.1))
        if cur: runs.append(cur)
    n_ = max(sum(cw_bins.values()), 1)
    R["A2 맑은 폭(건물 사이) 분포 %"] = {k: round(100 * cw_bins[k] / n_, 1) for k in ["≤1.2", "1.2~2", "2~4", "4~8", "트임(양옆 8 m 안 건물 없음)"]}
    runs = sorted(runs, reverse=True)
    R["A3 좁은 구간(맑은 폭 1.6 m 이하) 이어진 길이"] = dict(최대_m=runs[0] if runs else 0, 평균_m=round(float(np.mean(runs)), 1) if runs else 0,
                                               _20m_넘는_수=sum(r >= 20 for r in runs), 합계_m_per_ha=round(sum(runs) / area_ha, 1))
    gr = np.asarray(grades)
    R["A5 길 기울기 %(길이 비율)"] = {"<5%": round(100 * (gr < .05).mean(), 1), "5~12%": round(100 * ((gr >= .05) & (gr < .12)).mean(), 1),
                                 "12~25%": round(100 * ((gr >= .12) & (gr < .25)).mean(), 1), "25%+": round(100 * (gr >= .25).mean(), 1)}
    # A6 길 그물: 끝점·교차점(1 m 안 묶음), 막다른 끝, 고리 수(E − V + 성분)
    U = unary_union([g for _, g in paths]); segs = [s for s in getattr(U, "geoms", [U]) if s.length > 0.3]; E = len(segs)
    key = lambda q: (round(q[0]), round(q[1]))
    deg = collections.Counter(); par = {}
    def f(a):
        while par.setdefault(a, a) != a: par[a] = par[par[a]]; a = par[a]
        return a
    for s in segs:
        a, b = key(s.coords[0]), key(s.coords[-1]); deg[a] += 1; deg[b] += 1; par[f(a)] = f(b)
    # 끝점이 다른 길 선 1.6 m 안이면 이어진 것으로(길 끝이 골목 가장자리에 찍힌 경우)
    stree = STRtree(segs)
    for v, dv in list(deg.items()):
        if dv != 1: continue
        P_ = Point(v)
        for i in stree.query(P_.buffer(1.6)):
            s = segs[i]
            if s.distance(P_) < 1.6 and key(s.coords[0]) != v and key(s.coords[-1]) != v:
                q = key(s.interpolate(s.project(P_)).coords[0]); deg[v] += 1; deg[q] += 2; E += 1; par[f(v)] = f(q); par.setdefault(q, q); break
    V = len(deg); C = len({f(v) for v in deg})
    onedge = lambda v: min(v[0] - x0, x1 - v[0], v[1] - y0, y1 - v[1]) < 1.5
    R["A6 길 그물(ha 당)"] = dict(갈림길=round(sum(d >= 3 for d in deg.values()) / area_ha, 1),
                              막다른_끝=round(sum(d == 1 and not onedge(v) for v, d in deg.items()) / area_ha, 1),
                              고리=round((E - V + C) / area_ha, 1))
    R["A7 길 옆 높이차(좌우 3 m 땅) = 옹벽 높이 대신"] = {f"≥{h} m 길이 %": round(100 * (np.asarray(side_dz) >= h).mean(), 1) for h in (1, 2, 3, 4)}
    # B. 집
    inb = [b.intersection(BX) for b in bl]
    R["B1 건물 수 / ha, 건폐 %"] = dict(수=round(len(bl) / area_ha, 1), 건폐=round(100 * sum(b.area for b in inb) / BX.area, 1))
    ar = np.asarray([b.area for b in bl])
    R["B2 바닥 넓이 m² 분포"] = {k: int(v) for k, v in zip(("10%", "50%", "90%"), np.percentile(ar, [10, 50, 90]))} if len(ar) else {}
    PU = unary_union([g for _, g in paths])
    dpath = np.asarray([b.distance(PU) for b in bl])
    R["B3 길에서 집까지(가장 가까운 변) %"] = {"≤1.5 m(길에 붙음)": round(100 * (dpath <= 1.5).mean(), 1), "1.5~5 m": round(100 * ((dpath > 1.5) & (dpath <= 5)).mean(), 1),
                                    ">5 m(사잇길·남의 땅 지나서)": round(100 * (dpath > 5).mean(), 1)}
    gaps = []
    for i, b in enumerate(bl):
        dd = [b.distance(bl[j]) for j in tree.query(b.buffer(10)) if j != i]
        if dd: gaps.append(min(dd))
    gaps = np.asarray(gaps)
    R["B4 이웃 집 틈 m 분포"] = {k: round(float(v), 2) for k, v in zip(("10%", "50%", "90%"), np.percentile(gaps, [10, 50, 90]))} if len(gaps) else {}
    # B6 줄: 땅 높이(무게중심) 0.6 m 안 + 틈 2 m 안 이웃 → 한 줄
    zc = [hz(b.centroid.coords[0]) for b in bl]; par2 = list(range(len(bl)))
    def g2(a):
        while par2[a] != a: par2[a] = par2[par2[a]]; a = par2[a]
        return a
    for i, b in enumerate(bl):
        for j in tree.query(b.buffer(2.0)):
            if j > i and abs(zc[i] - zc[j]) <= 0.6 and b.distance(bl[j]) <= 2.0: par2[g2(i)] = g2(j)
    rows = collections.Counter(g2(i) for i in range(len(bl))); rs = collections.Counter(min(v, 6) for v in rows.values())
    R["B6 같은 높이 줄 크기(채) 분포 %"] = {("6+" if k == 6 else str(k)): round(100 * v / max(len(rows), 1), 1) for k, v in sorted(rs.items())}
    # C. 땅
    st = []
    for i, b in enumerate(bl):
        for j in tree.query(b.buffer(3.0)):
            if j > i: st.append(abs(zc[i] - zc[j]))
    st = np.asarray(st)
    R["C2 이웃 집(3 m 안) 사이 높이차 %"] = {"<0.6": round(100 * (st < .6).mean(), 1), "0.6~1.5": round(100 * ((st >= .6) & (st < 1.5)).mean(), 1),
                                    "1.5~3": round(100 * ((st >= 1.5) & (st < 3)).mean(), 1), "3+": round(100 * (st >= 3).mean(), 1)} if len(st) else {}
    gy, gx = np.gradient(H, S); sl = np.degrees(np.arctan(np.hypot(gx, gy)))
    ii = (np.arange(H.shape[0]) * S + dy0); jj = (np.arange(H.shape[1]) * S + dx0)
    m = (ii[:, None] >= y0) & (ii[:, None] <= y1) & (jj[None, :] >= x0) & (jj[None, :] <= x1)
    R["C5 땅 기울기 %(넓이)"] = {"<5°": round(100 * (sl[m] < 5).mean(), 1), "5~15°": round(100 * ((sl[m] >= 5) & (sl[m] < 15)).mean(), 1),
                             "15~30°": round(100 * ((sl[m] >= 15) & (sl[m] < 30)).mean(), 1), "30°+": round(100 * (sl[m] >= 30).mean(), 1)}
    R["C6 상자 안 높이 범위 m"] = round(float(H[m].max() - H[m].min()), 1)
    return R

if __name__ == "__main__":
    if sys.argv[1] == "--from-land":
        from_land(sys.argv[2], sys.argv[3]); sys.exit()
    ap = argparse.ArgumentParser(); ap.add_argument("town", nargs="+"); ap.add_argument("--smooth", type=float, default=5.0); ap.add_argument("--out", default="")
    a = ap.parse_args()
    allr = {}
    for t in a.town:
        T = json.load(open(t)); allr[T.get("name", t)] = run(T, a.smooth)
    keys = list(next(iter(allr.values())).keys())
    for k in keys:
        print(k); [print("   ", n, json.dumps(r.get(k), ensure_ascii=False, default=float)) for n, r in allr.items()]
    if a.out: json.dump(allr, open(a.out, "w"), ensure_ascii=False, indent=1, default=float)
