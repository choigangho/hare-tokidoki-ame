"""통학로 갈래 (v9e~): 역 남쪽 출구 → 학교 정문, '오늘은 이쪽으로 가볼까' 하고 고를 수 있는 길 여러 개.

방법
 1. plan_<ver>.json의 길 + terrain_<ver>.npz 높이로 maze_metrics.build_graph 걷기 그래프를 만든다.
 2. 갈래마다 '반드시 지나는 길(순서)'과 '피하는 길'을 정하고, 단계별 다중 출발 dijkstra로 그 조건의 최단 경로를 찾는다.
 4. 갈래마다 길이, 오름/내림 누적, 계단 길이, 걷는 시간(Tobler 보행 함수, 계단은 수직 0.25 m/s 추가), 지나는 이름 있는 길.

사용: python3 tools/plan/commute_routes.py docs/design/plan v9e [home]
  home: 출발을 주인공 집 후보(저지대, v9g~)로 — 결과 파일 routes_<ver>_home.*
"""
import json, math, sys
import numpy as np
sys.path.insert(0, __import__("os").path.dirname(__file__))
from maze_metrics import build_graph, dijkstra

OUT = sys.argv[1] if len(sys.argv) > 1 else "docs/design/plan"
VER = sys.argv[2] if len(sys.argv) > 2 else "v9e"
MODE = sys.argv[3] if len(sys.argv) > 3 else "station"
HOME = (72, -104)   # 주인공 집 후보(v9g): 저지대, 東の谷川 옆
SUF = "_home" if MODE == "home" else ""
D = json.load(open(f"{OUT}/plan_{VER}.json"))
T = np.load(f"{OUT}/terrain_{VER}.npz")
H, X0, Z0, RES = T["H"], float(T["X0"]), float(T["Z0"]), float(T["RES"])
NZ, NX = H.shape
def hat(x, z):
    i = int(np.clip((x - X0) / RES, 0, NX - 1)); j = int(np.clip((z - Z0) / RES, 0, NZ - 1)); return float(H[j, i])

SKIP = ("구름다리",)   # 학교 안 구름다리는 통학로가 아님
roads = [r for r in D["roads"] if not r["name"].startswith(SKIP)]
P, Hn, adj = build_graph(roads, D["alleys"], hat)
# 노드 → 길 이름·종류 (build_graph와 같은 순서로 다시 셈)
from maze_metrics import _resample
NAME, KIND = [], []
for rd in list(roads) + [dict(pts=a, w=1.6, kind="alley", name="") for a in D["alleys"] if len(a) == 2]:
    if rd["kind"] == "fence": continue
    n = len(_resample(rd["pts"], 2.0)); NAME += [rd.get("name", "")] * n; KIND += [rd["kind"]] * n
NAME = np.array(NAME); KIND = np.array(KIND)
assert len(NAME) == len(P)

def nearest(pt, pref=None):
    d = np.hypot(P[:, 0] - pt[0], P[:, 1] - pt[1])
    if pref is not None: d = d + np.where(np.isin(NAME, pref), 0, 50)
    return int(np.argmin(d))
S = nearest(HOME if MODE == "home" else T["EKI_S"]); G = nearest(T["SCHOOL_GATE"], ["学校前の道", "正門の園路"])
dS, pS = dijkstra(adj, S); dG, pG = dijkstra(adj, G)
def path(prev, s, t):
    out = [t]
    while out[-1] != s and prev[out[-1]] >= 0: out.append(int(prev[out[-1]]))
    return out[::-1]

def stats(nodes):
    xy = P[nodes]; h = Hn[nodes]
    seg = np.linalg.norm(np.diff(xy, axis=0), axis=1); dh = np.diff(h)
    L = float(seg.sum()); up = float(dh[dh > 0].sum()); dn = float(-dh[dh < 0].sum())
    st = (KIND[nodes[:-1]] == "stairs") & (KIND[nodes[1:]] == "stairs")
    t = 0.0
    for s_, d_, isst in zip(seg, dh, st):
        if s_ < 1e-6: t += abs(d_) / 0.25; continue
        if isst: t += s_ / 1.0 + abs(d_) / 0.25        # 계단: 수평 1 m/s + 수직 0.25 m/s
        else:
            v = 6 * math.exp(-3.5 * abs(d_ / s_ + 0.05)) / 3.6 * (5.0 / 6 / math.exp(-3.5 * 0.05))   # 평지 5 km/h로 맞춘 Tobler
            t += s_ / v
    names = []
    for k, nm in enumerate(NAME[nodes]):
        if nm and (not names or names[-1][0] != nm): names.append([nm, 0.0])
        if nm and k: names[-1][1] += float(seg[k - 1])
    names = [n for n, l in names if l >= 12 or "階段" in n or "石段" in n or "坂" in n]
    dedup = []
    for n in names:
        if not dedup or dedup[-1] != n: dedup.append(n)
    return dict(len=round(L), up=round(up, 1), down=round(dn, 1), stairs=round(float(seg[st].sum())), min=round(t / 60, 1),
                hmax=round(float(h.max()), 1), hmin=round(float(h.min()), 1), via=dedup)

# 갈래 = '성격'으로 정의: 반드시 지나는 길(순서대로)과 피하는 길. 기계적 k-최단은 거의 같은 길만 내놓아서(v9e 시험) 이렇게 함.
OPTIONS = [
    ("골짜기 길", "아케이드 → 東の谷 바닥 → 谷頭 돌계단", ["川沿いの道(東の谷)・通学路", "谷頭の石段(通学路)"], ["心臓破りの石段", "踊り場の段"]),
    ("심장破り 돌계단", "東の谷 바닥에서 서쪽 사면 긴 돌계단 한 번에", ["心臓破りの石段"], ["谷頭の石段(通学路)"]),
    ("벼랑 아래 길", "尾根道 → 崖下の道 → 사면 계단 → 上段の道 (ひな壇 앞)", ["崖下の道", "階段", "上段の道"], ["心臓破りの石段", "谷頭の石段(通学路)"]),
    ("학교 언덕 구불길", "東の道 → 坂下の道 → 学校坂(九十九折), 계단 없음", ["東の道", "学校坂(九十九折)"], ["近道の階段"]),
    ("지름 계단", "学校坂 옆 近道の階段으로 곧장", ["東の道", "近道の階段"], []),
]
import heapq
def dij_ms(seeds, blocked):
    n = len(adj); dist = np.full(n, np.inf); prev = np.full(n, -1); pq = []
    for v, d0 in seeds:
        if d0 < dist[v]: dist[v] = d0; heapq.heappush(pq, (d0, v))
    while pq:
        d, u = heapq.heappop(pq)
        if d > dist[u]: continue
        for v, w in adj[u]:
            if blocked[v]: continue
            nd = d + w
            if nd < dist[v]: dist[v] = nd; prev[v] = u; heapq.heappush(pq, (nd, v))
    return dist, prev
if MODE == "home":
    OPTIONS = [
        ("개천 길", "地下道 → 東の谷川 따라 谷頭까지 → 谷頭 돌계단", ["地下道", "川沿いの道(東の谷)・通学路", "谷頭の石段(通学路)"], ["心臓破りの石段", "踊り場の段", "橋上自由通路"]),
        ("개천 + 심장破り 돌계단", "地下道 → 東の谷川 → 서쪽 사면 긴 돌계단", ["地下道", "心臓破りの石段"], ["谷頭の石段(通学路)", "橋上自由通路"]),
        ("역 고가 + 벼랑 아래 길", "橋上自由通路로 철길 건너 → 尾根道 → 崖下の道 → 上段の道", ["橋上自由通路", "崖下の道", "上段の道"], ["地下道", "心臓破りの石段", "谷頭の石段(通学路)"]),
        ("역 고가 + 학교 언덕", "橋上自由通路 → 東の道 → 学校坂(九十九折), 계단 없음", ["橋上自由通路", "学校坂(九十九折)"], ["地下道", "近道の階段"]),
    ]
routes = []
for title, desc, via, avoid in OPTIONS:
    blocked = np.isin(NAME, avoid)
    stages = [dij_ms([(S, 0.0)], blocked)]
    for nm in via:
        idx = np.where(NAME == nm)[0]; dprev = stages[-1][0]
        stages.append(dij_ms([(int(k), float(dprev[k])) for k in idx if np.isfinite(dprev[k])], blocked))
    if not np.isfinite(stages[-1][0][G]): print("닿지 않음:", title); continue
    nodes, cur = [G], G
    for st in range(len(stages) - 1, -1, -1):
        prev = stages[st][1]
        while prev[cur] >= 0: cur = int(prev[cur]); nodes.append(cur)
    nodes = nodes[::-1]
    routes.append(dict(key=title, desc=desc, nodes=nodes, **stats(nodes)))

lines = [f"통학로 갈래 {VER}: {'주인공 집 후보' if MODE == 'home' else '역 남쪽 출구'} {tuple(np.round(P[S],1))} h{Hn[S]:.1f} → 정문 {tuple(np.round(P[G],1))} h{Hn[G]:.1f}",
         "번호 | 길이 | 시간 | 오름/내림 | 계단 | 최저~최고 | 지나는 길"]
for i, r in enumerate(routes):
    lines.append(f"{i+1} {r['key']} | {r['len']} m | {r['min']}분 | +{r['up']} / -{r['down']} m | {r['stairs']} m | {r['hmin']}~{r['hmax']} | " + " → ".join(r["via"]))
print("\n".join(lines))
open(f"{OUT}/routes_{VER}{SUF}.txt", "w").write("\n".join(lines) + "\n")
json.dump([dict(id=i + 1, key=r["key"], desc=r["desc"], len=r["len"], min=r["min"], up=r["up"], down=r["down"], stairs=r["stairs"], via=r["via"],
                pts=[[round(float(P[n, 0]), 2), round(float(Hn[n]), 2), round(float(P[n, 1]), 2)] for n in r["nodes"]]) for i, r in enumerate(routes)],
          open(f"{OUT}/routes_{VER}{SUF}.json", "w"), ensure_ascii=False)

# 그림: 평면 + 갈래별 종단
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Polygon as MPoly
from matplotlib import font_manager as fm
for fpath in ["/System/Library/Fonts/AppleSDGothicNeo.ttc", "/System/Library/Fonts/ヒラギノ角ゴシック W3.ttc"]:
    try: fm.fontManager.addfont(fpath)
    except Exception: pass
plt.rcParams["font.family"] = ["Apple SD Gothic Neo", "Hiragino Sans"]
COL = ["#d6452b", "#2b6fd6", "#2a9d4b", "#a05bd6", "#e09a1a", "#1aa3a3", "#7a5230"]
fig = plt.figure(figsize=(16, 13), dpi=110)
ax = fig.add_axes([0.03, 0.05, 0.55, 0.9])
ext = [X0, X0 + NX * RES, Z0 + NZ * RES, Z0]
ax.imshow(H, extent=ext, cmap="Greys", alpha=0.35, vmin=-3, vmax=34)
ax.contour(np.linspace(X0, X0 + NX * RES, NX), np.linspace(Z0, Z0 + NZ * RES, NZ), H, levels=np.arange(0, 34, 2), colors="#999", linewidths=0.3)
for b in D["buildings"]: ax.add_patch(MPoly(b["poly"], closed=True, fc="#bbb", ec="none"))
for rd in D["roads"]:
    p = np.array(rd["pts"]); ax.plot(p[:, 0], p[:, 1], color="white", lw=max(0.8, rd["w"] * 0.6), solid_capstyle="round")
for i, r in enumerate(routes):
    xy = P[r["nodes"]]; off = (i - len(routes) / 2) * 0.9
    ax.plot(xy[:, 0] + off, xy[:, 1] + off, color=COL[i % 7], lw=2.4, label=f"{i+1}. {r['key']} · {r['len']} m · {r['min']}분 · 계단 {r['stairs']} m")
ax.plot(*P[S], "ks", ms=9); ax.text(P[S, 0] + 3, P[S, 1] - 3, "역", fontsize=12, weight="bold")
ax.plot(*P[G], "k^", ms=9); ax.text(P[G, 0] + 3, P[G, 1] + 5, "정문", fontsize=12, weight="bold")
xs = np.concatenate([P[r["nodes"], 0] for r in routes]); zs = np.concatenate([P[r["nodes"], 1] for r in routes])
ax.set_xlim(xs.min() - 15, xs.max() + 15); ax.set_ylim(zs.max() + 15, zs.min() - 15); ax.set_aspect("equal")
ax.legend(loc="lower left", fontsize=9); ax.set_title("통학로 갈래 (위 = 북·강 쪽, 아래 = 남·학교)", loc="left")
for i, r in enumerate(routes):
    a2 = fig.add_axes([0.63, 0.92 - (i + 1) * (0.86 / max(len(routes), 1)), 0.35, 0.86 / max(len(routes), 1) - 0.035])
    xy = P[r["nodes"]]; s_ = np.r_[0, np.cumsum(np.linalg.norm(np.diff(xy, axis=0), axis=1))]
    a2.fill_between(s_, Hn[r["nodes"]], -2, color=COL[i % 7], alpha=0.25); a2.plot(s_, Hn[r["nodes"]], color=COL[i % 7])
    a2.set_ylim(-2, 34); a2.set_xlim(0, max(rr["len"] for rr in routes) + 5)
    a2.set_title(f"{i+1}. {r['key']} · +{r['up']}/-{r['down']} m · " + " → ".join(r["via"][:6]), fontsize=8, loc="left")
    a2.tick_params(labelsize=7)
fig.savefig(f"{OUT}/routes_{VER}{SUF}.png"); print("saved", f"{OUT}/routes_{VER}{SUF}.png")
