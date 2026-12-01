"""경사 미로 지표 (v8~). 생성기 안에서 호출: maze_metrics(...) → 문자열 줄 목록.

걷기 그래프: 모든 길(담장 제외)과 깃대형 路地를 2 m 간격 노드로 나누고, 같은 길의 이웃 노드를 잇는다.
서로 다른 길은 '가깝고(폭 반+1.5 m 이내) 높이 차 1.2 m 이하'일 때만 잇는다
→ 擁壁 위 길과 아래 길은 평면에서 겹쳐도 연결되지 않는다(계단·坂로만 오간다).

지표 (구역별, 출발 노드 기준)
 1. 우회율   = 걷는 거리 ÷ 직선 거리 (직선 40~120 m 쌍). 중앙값과 2배 넘는 쌍의 비율.
 2. 높이 변화 = 최단 경로를 따라 1.5 m 이상 오르거나 내린 '구간 수' / 100 m, 누적 오르내림 m / 100 m.
 3. 보이는데 못 감 = 눈높이 1.5 m에서 지형·건물·담에 가리지 않고 보이는(15~80 m) 노드 중
                    걷는 거리가 직선의 3배를 넘거나 닿지 않는 것. 출발 노드 가운데 그런 '미끼'를 하나라도 가진 비율.
"""
import heapq, math
import numpy as np

def _resample(pts, step):
    pts = np.asarray(pts, float); out = [pts[0]]
    for a, b in zip(pts[:-1], pts[1:]):
        n = max(1, int(np.linalg.norm(b - a) / step))
        for k in range(1, n + 1): out.append(a + (b - a) * k / n)
    return np.array(out)

def build_graph(roads, alleys, hat, step=2.0):
    P, HW, RID, HV = [], [], [], []
    adj = []
    for rid, rd in enumerate(list(roads) + [dict(pts=a, w=1.6, kind="alley") for a in alleys if len(a) == 2]):
        if rd["kind"] in ("fence",): continue
        pts = _resample(rd["pts"], step); base = len(P)
        hv = None
        if rd.get("h") is not None:   # 다리·계단 등 높이를 직접 준 길
            V = np.asarray(rd["pts"], float); cs = np.r_[0, np.cumsum(np.linalg.norm(np.diff(V, axis=0), axis=1))]
            ps = np.r_[0, np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))] * (cs[-1] / max(1e-9, np.linalg.norm(np.diff(pts, axis=0), axis=1).sum()))
            hv = np.interp(ps, cs, rd["h"])
        for k, p in enumerate(pts):
            P.append(p); HW.append(rd["w"] / 2); RID.append(rid); adj.append([]); HV.append(None if hv is None else float(hv[k]))
            if k:
                d = float(np.linalg.norm(pts[k] - pts[k - 1])); adj[base + k].append((base + k - 1, d)); adj[base + k - 1].append((base + k, d))
    P = np.array(P); HW = np.array(HW); RID = np.array(RID)
    Hn = np.array([hat(x, z) if hv is None else hv for (x, z), hv in zip(P, HV)])
    # 공간 해시로 서로 다른 길 노드 연결
    cell = 6.0; grid = {}
    for i, (x, z) in enumerate(P): grid.setdefault((int(x // cell), int(z // cell)), []).append(i)
    for i, (x, z) in enumerate(P):
        cx, cz = int(x // cell), int(z // cell)
        for dx in (-1, 0, 1):
            for dz in (-1, 0, 1):
                for j in grid.get((cx + dx, cz + dz), ()):
                    if j <= i or RID[j] == RID[i]: continue
                    d = math.hypot(P[j, 0] - x, P[j, 1] - z)
                    if d <= max(HW[i], HW[j]) + 1.5 and abs(Hn[i] - Hn[j]) <= 1.2:
                        adj[i].append((j, d)); adj[j].append((i, d))
    return P, Hn, adj

def dijkstra(adj, s):
    n = len(adj); dist = np.full(n, np.inf); prev = np.full(n, -1); dist[s] = 0; pq = [(0.0, s)]
    while pq:
        d, u = heapq.heappop(pq)
        if d > dist[u]: continue
        for v, w in adj[u]:
            nd = d + w
            if nd < dist[v]: dist[v] = nd; prev[v] = u; heapq.heappush(pq, (nd, v))
    return dist, prev

def _level_events(h, thr=1.5):
    ev = 0; anchor = h[0]; tot = float(np.abs(np.diff(h)).sum())
    for x in h[1:]:
        if abs(x - anchor) >= thr: ev += 1; anchor = x
    return ev, tot

def maze_metrics(roads, alleys, H, BLD, BLK, grid, hat, zones, n_src=60, seed=3):
    """grid = (X0, Z0, RES, NX, NZ). zones = [(name, mask)]."""
    X0, Z0, RES, NX, NZ = grid
    P, Hn, adj = build_graph(roads, alleys, hat)
    ij = np.c_[np.clip(((P[:, 1] - Z0) / RES).astype(int), 0, NZ - 1), np.clip(((P[:, 0] - X0) / RES).astype(int), 0, NX - 1)]
    rng = np.random.default_rng(seed)
    # 가림 높이: 지형 + (건물 6 m, 필지 담 1.6 m)
    occ = H + np.where(BLD, 6.0, np.where(BLK == 5, 1.6, 0.0))
    out = ["", "경사 미로 지표 (구역 | 우회율 중앙값 | 2배↑ 쌍 | 높이 변화/100m | 오르내림 m/100m | 보이는데 못 감)"]
    res = {}
    for name, mask in zones:
        inz = np.nonzero(mask[ij[:, 0], ij[:, 1]])[0]
        if len(inz) < 10: continue
        src = rng.choice(inz, min(n_src, len(inz)), replace=False)
        ratios, evs, tots, hooks = [], [], [], 0
        for s in src:
            dist, prev = dijkstra(adj, s)
            e = np.hypot(P[:, 0] - P[s, 0], P[:, 1] - P[s, 1])
            cand = np.nonzero((e > 40) & (e < 120))[0]
            if len(cand):
                r = dist[cand] / e[cand]; ratios += list(np.where(np.isfinite(r), r, 5.0))
                for t in rng.choice(cand, min(4, len(cand)), replace=False):
                    if not np.isfinite(dist[t]): continue
                    path = [t]
                    while path[-1] != s and prev[path[-1]] >= 0: path.append(prev[path[-1]])
                    ev, tot = _level_events(Hn[path]); L = max(dist[t], 1)
                    evs.append(ev / L * 100); tots.append(tot / L * 100)
            # 시선 검사
            near = np.nonzero((e > 15) & (e < 80))[0]
            if len(near):
                near = rng.choice(near, min(250, len(near)), replace=False)
                ts = np.linspace(0.05, 0.95, 48)
                xs = P[s, 0] + (P[near, 0] - P[s, 0])[:, None] * ts; zs = P[s, 1] + (P[near, 1] - P[s, 1])[:, None] * ts
                ii = np.clip(((xs - X0) / RES).astype(int), 0, NX - 1); jj = np.clip(((zs - Z0) / RES).astype(int), 0, NZ - 1)
                ray = (Hn[s] + 1.5) + ((Hn[near] + 1.5) - (Hn[s] + 1.5))[:, None] * ts
                vis = (occ[jj, ii] < ray).all(1)
                far = ~np.isfinite(dist[near]) | (dist[near] > 3 * e[near])
                if (vis & far).any(): hooks += 1
        ratios = np.array(ratios)
        res[name] = dict(detour=float(np.median(ratios)), over2=float((ratios > 2).mean()),
                         events=float(np.median(evs)) if evs else 0.0, vert=float(np.median(tots)) if tots else 0.0, hook=hooks / len(src))
        r_ = res[name]
        out.append(f"{name} | {r_['detour']:.2f} | {r_['over2']:.0%} | {r_['events']:.1f} | {r_['vert']:.1f} | {r_['hook']:.0%}")
    return out, res
