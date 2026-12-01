"""골목 경우의 수 (v9e~): 두 스팟 사이를 '같은 교차점을 두 번 지나지 않고' 걸어가는 서로 다른 경로가 몇 개인가.

- 걷기 그래프(maze_metrics.build_graph, 2 m 노드)를 교차점·막다른 끝만 남기고 압축 → 교차점 그래프.
- 경로 = 교차점 열(같은 교차점 재방문 없음). 길이 상한 = 최단 × k (k = 1.1 / 1.2 / 1.3 / 1.5).
  상한 없이 세면 동네 전체를 빙 도는 길까지 들어가 의미가 없음.
- 같은 쌍을 '골목 빼고'(roji·alley·좁은 계단·袋路 제외) 다시 세어 골목이 경우의 수를 얼마나 늘리는지 비교.
- 경로마다 갈림길(3갈래 이상 교차점)을 몇 번 지나는지도 셈 = 걷는 동안 고를 기회.
사용: python3 tools/plan/path_count.py docs/design/plan v9e
"""
import json, sys, os, heapq
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from maze_metrics import build_graph, _resample
sys.setrecursionlimit(10000)

OUT = sys.argv[1] if len(sys.argv) > 1 else "docs/design/plan"
VER = sys.argv[2] if len(sys.argv) > 2 else "v9e"
D = json.load(open(f"{OUT}/plan_{VER}.json")); T = np.load(f"{OUT}/terrain_{VER}.npz")
H, X0, Z0, RES = T["H"], float(T["X0"]), float(T["Z0"]), float(T["RES"]); NZ, NX = H.shape
def hat(x, z):
    i = int(np.clip((x - X0) / RES, 0, NX - 1)); j = int(np.clip((z - Z0) / RES, 0, NZ - 1)); return float(H[j, i])
SMALL = {"roji", "alley", "cul"}
def is_small(rd): return rd["kind"] in SMALL or (rd["kind"] == "stairs" and rd["w"] <= 2.0)

def junction_graph(roads, alleys, pins=()):
    """pins: 스팟 좌표. 가장 가까운 세밀 노드를 교차점으로 고정 — 스팟이 엉뚱한 먼 교차점에 붙지 않게."""
    P, Hn, adj = build_graph(roads, alleys, hat)
    deg = np.array([len(set(v for v, _ in a)) for a in adj])
    pin = {int(np.argmin(np.hypot(P[:, 0] - x, P[:, 1] - z))) for x, z in pins}
    J = np.array(sorted(set(np.where(deg != 2)[0].tolist()) | pin)); jid = {int(n): k for k, n in enumerate(J)}
    E = {}   # (a,b) -> length (짧은 쪽)
    for s in J:
        for v0, w0 in adj[s]:
            prev, cur, L = int(s), int(v0), w0
            while int(cur) not in jid:
                nxt = [(v, w) for v, w in adj[cur] if v != prev]
                if not nxt: break
                prev, (cur, w) = cur, nxt[0]; L += w
                if L > 5000: break
            if int(cur) in jid and int(cur) != int(s):
                a, b = sorted((jid[int(s)], jid[int(cur)]))
                E[(a, b)] = min(E.get((a, b), 1e9), L)
    # 5 m 안의 교차점 노드는 한 교차점으로 합침(길이 만나는 곳에 2 m 노드 여러 개가 생겨 '작은 고리'가 경로 수를 부풀림)
    # 실제로 짧게(≤ 5 m) 이어진 교차점끼리만 합치고, 한 묶음의 지름은 6 m 이내(연쇄로 길게 합쳐지는 것 방지)
    PJ = P[J]; par = list(range(len(J))); mem = {k: [k] for k in range(len(J))}
    def f(x):
        while par[x] != x: par[x] = par[par[x]]; x = par[x]
        return x
    for (a, b), L in sorted(E.items(), key=lambda kv: kv[1]):
        if L > 5.0: break
        ra, rb = f(a), f(b)
        if ra == rb: continue
        M = PJ[mem[ra] + mem[rb]]
        if np.hypot(*(M.max(0) - M.min(0))) > 6.0: continue
        par[rb] = ra; mem[ra] += mem.pop(rb)
    roots = sorted(mem); rid = {r: i for i, r in enumerate(roots)}; cl = np.array([rid[f(k)] for k in range(len(J))])
    f = lambda x: x; rid = {r: r for r in range(len(roots))}; roots = list(range(len(roots)))
    JP = np.array([PJ[cl == r].mean(0) for r in roots])
    off = np.hypot(*(PJ - JP[cl]).T)   # 묶음 중심 ↔ 구성 노드 거리: 묶음을 점으로 만들며 잃는 길이를 되돌림
    E2 = {}
    for (a, b), L in E.items():
        ra, rb = cl[a], cl[b]
        if ra == rb: continue
        L = L + off[a] + off[b]
        key = (min(ra, rb), max(ra, rb)); E2[key] = min(E2.get(key, 1e9), L)   # 같은 두 교차점 사이 평행한 길은 짧은 쪽 하나
    G = [[] for _ in roots]
    for (a, b), L in E2.items(): G[a].append((b, L)); G[b].append((a, L))
    return JP, G, (P, adj)

def dij(G, s):
    d = np.full(len(G), np.inf); d[s] = 0; pq = [(0.0, s)]
    while pq:
        x, u = heapq.heappop(pq)
        if x > d[u]: continue
        for v, w in G[u]:
            if x + w < d[v]: d[v] = x + w; heapq.heappush(pq, (x + w, v))
    return d

CAP = 200_000
def count(G, s, t, limit, dt):
    vis = np.zeros(len(G), bool); res = dict(n=0, forks=[])
    def go(u, L, f):
        if res["n"] >= CAP: return
        if u == t:
            res["n"] += 1
            if len(res["forks"]) < 20000: res["forks"].append(f)
            return
        vis[u] = True
        f2 = f + (1 if len(G[u]) >= 3 else 0)
        for v, w in G[u]:
            if not vis[v] and L + w + dt[v] <= limit: go(v, L + w, f2)
        vis[u] = False
    go(s, 0.0, 0)
    return res["n"], (float(np.median(res["forks"])) if res["forks"] else 0)

SPOTS = {"역 남쪽": (100, -54), "상점가": (40, -28), "사진관 후보": (1, -10), "절": (-13, -40), "목욕탕": (-82, -40),
         "강·다리": (-100, -150), "공민관·망루": (8, 56), "골짜기 끝 광장": (61, 106), "윗단 주택가": (-10, 126), "학교 정문": (91, 125),
         "주인공 집 후보": (72, -104), "河川敷": (0, -151)}
PAIRS = [("역 남쪽", "학교 정문"), ("윗단 주택가", "학교 정문"), ("학교 정문", "상점가"), ("역 남쪽", "상점가"), ("상점가", "사진관 후보"),
         ("사진관 후보", "공민관·망루"), ("절", "목욕탕"), ("목욕탕", "강·다리"), ("윗단 주택가", "역 남쪽"), ("골짜기 끝 광장", "공민관·망루"),
         ("주인공 집 후보", "학교 정문"), ("주인공 집 후보", "역 남쪽"), ("주인공 집 후보", "河川敷"), ("주인공 집 후보", "상점가")]
KS = (1.1, 1.2, 1.3)
roads_all = [r for r in D["roads"] if not r["name"].startswith("구름다리")]
nets = {"골목 포함": (roads_all, D["alleys"]), "골목 빼고": ([r for r in roads_all if not is_small(r)], [])}
lines = [f"골목 경우의 수 {VER} — 같은 교차점 재방문 없는 경로 수 (상한 = 최단 × k, {CAP:,}에서 끊음)", ""]
res = {}
for net, (rs, al) in nets.items():
    JP, G, (PF, AF) = junction_graph(rs, al, SPOTS.values())
    comp = -np.ones(len(G), int); cn = 0
    for st in range(len(G)):
        if comp[st] >= 0: continue
        stack = [st]; comp[st] = cn
        while stack:
            u = stack.pop()
            for v, _ in G[u]:
                if comp[v] < 0: comp[v] = cn; stack.append(v)
        cn += 1
    big = np.argmax(np.bincount(comp))
    near = lambda p: int(np.argmin(np.hypot(JP[:, 0] - p[0], JP[:, 1] - p[1]) + np.where(comp == big, 0, 1e6)))
    forks = sum(1 for g in G if len(g) >= 3)
    lines.append(f"[{net}] 교차점·끝 {len(G)}개, 갈림길(3갈래+) {forks}개")
    lines.append("A → B | 최단 m | " + " | ".join(f"×{k}" for k in KS) + " | 고를 기회(×1.3 경로의 갈림길 수 중앙값)")
    for a, b in PAIRS:
        s, t = near(SPOTS[a]), near(SPOTS[b]); dt = dij(G, t); L0 = dt[s]
        if not np.isfinite(L0): lines.append(f"{a} → {b} | 끊김"); continue
        cs = []; fk = 0
        for k in KS:
            n, f = count(G, s, t, L0 * k, dt); cs.append(n)
            if k == 1.3: fk = f
        res[(net, a, b)] = cs
        from maze_metrics import dijkstra as _dj
        fs = int(np.argmin(np.hypot(PF[:, 0] - JP[s, 0], PF[:, 1] - JP[s, 1]))); ft = int(np.argmin(np.hypot(PF[:, 0] - JP[t, 0], PF[:, 1] - JP[t, 1])))
        chk = _dj(AF, fs)[0][ft]
        lines.append(f"{a} → {b} | {L0:.0f} | " + " | ".join((f"{c:,}" if c < CAP else f"{CAP:,}+") for c in cs) + f" | {fk:.0f}" + (f"  (세밀 그래프 {chk:.0f} m)" if abs(chk - L0) > 15 else ""))
    lines.append("")
lines.append("골목이 늘린 배수 (×1.3 기준): " + ", ".join(
    f"{a}→{b} {res[('골목 포함', a, b)][2] / max(1, res[('골목 빼고', a, b)][2]):.1f}배" for a, b in PAIRS if ("골목 빼고", a, b) in res and ("골목 포함", a, b) in res))
print("\n".join(lines)); open(f"{OUT}/path_count_{VER}.txt", "w").write("\n".join(lines) + "\n")
