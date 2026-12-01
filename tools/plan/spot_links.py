"""스팟 간 링크와 '갈래 수' (v9e~).

갈래 수 = 두 스팟 사이에서 '서로 다른' 길이 몇 개인가.
  1) 최단 경로 P1 (길이 L1).
  2) 지금까지 찾은 경로의 간선 비용을 ×4 로 올리고 다시 최단 경로 → 후보.
  3) 후보의 실제 길이 ≤ 1.35 × L1 이고, 이미 고른 어느 경로와도 겹치는 길이가 50% 이하면 새 갈래로 셈.
  4) 8번 반복. (1.35배: 보행자가 '취향으로' 받아들이는 우회 폭으로 잡은 값)
사용: python3 tools/plan/spot_links.py docs/design/plan v9e
"""
import json, sys, heapq, os
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from maze_metrics import build_graph

OUT = sys.argv[1] if len(sys.argv) > 1 else "docs/design/plan"
VER = sys.argv[2] if len(sys.argv) > 2 else "v9e"
D = json.load(open(f"{OUT}/plan_{VER}.json")); T = np.load(f"{OUT}/terrain_{VER}.npz")
H, X0, Z0, RES = T["H"], float(T["X0"]), float(T["Z0"]), float(T["RES"]); NZ, NX = H.shape
def hat(x, z):
    i = int(np.clip((x - X0) / RES, 0, NX - 1)); j = int(np.clip((z - Z0) / RES, 0, NZ - 1)); return float(H[j, i])
roads = [r for r in D["roads"] if not r["name"].startswith("구름다리")]
P, Hn, adj = build_graph(roads, D["alleys"], hat)

# 스팟 (게임 동선 후보). 위치는 plan_v9e의 예약지·건물 중심, 사진관·집은 아직 미정이라 후보 위치
SPOTS = [
    ("역 남쪽", (100, -54)), ("역 북쪽(저지대)", (114, -99)), ("상점가", (40, -28)), ("사진관 후보", (1, -10)),
    ("우체국", (86, 4)), ("절", (-13, -40)), ("목욕탕", (-82, -40)), ("강·다리", (-100, -150)),
    ("서쪽 골짜기 샘", (-58, 74)), ("신사 돌계단", (-128, 61)), ("공민관·망루", (8, 56)), ("문구·빵", (66, 97)),
    ("골짜기 끝 광장", (61, 106)), ("윗단 주택가", (-10, 126)), ("학교 정문", (91, 125)),
    ("주인공 집 후보", (72, -104)), ("河川敷", (0, -151)),
]
def near(pt):
    return int(np.argmin(np.hypot(P[:, 0] - pt[0], P[:, 1] - pt[1])))
SN = [near(p) for _, p in SPOTS]
SNAP = [float(np.hypot(*(P[n] - np.array(p)))) for n, (_, p) in zip(SN, SPOTS)]

def sp(s, t, pen):
    n = len(adj); dist = {s: 0.0}; prev = {}; pq = [(0.0, s)]
    while pq:
        d, u = heapq.heappop(pq)
        if u == t: break
        if d > dist.get(u, 1e18): continue
        for v, w in adj[u]:
            nd = d + w * pen.get((min(u, v), max(u, v)), 1.0)
            if nd < dist.get(v, 1e18): dist[v] = nd; prev[v] = u; heapq.heappush(pq, (nd, v))
    if t not in dist: return None
    path = [t]
    while path[-1] != s: path.append(prev[path[-1]])
    return path[::-1]
def edges(path): return {(min(a, b), max(a, b)): float(np.hypot(*(P[a] - P[b]))) for a, b in zip(path[:-1], path[1:])}

N = len(SPOTS); CNT = np.zeros((N, N), int); LEN = np.zeros((N, N)); RAT = np.zeros((N, N))
rows = []
for i in range(N):
    for j in range(i + 1, N):
        p1 = sp(SN[i], SN[j], {})
        if p1 is None: CNT[i, j] = CNT[j, i] = -1; rows.append((SPOTS[i][0], SPOTS[j][0], None, -1, None)); continue
        E1 = edges(p1); L1 = sum(E1.values()); acc = [E1]; pen = {}; last = E1
        for _ in range(8):
            for e in last: pen[e] = pen.get(e, 1.0) * 4      # 찾은 후보는 받든 버리든 벌점
            p = sp(SN[i], SN[j], pen); E = edges(p); L = sum(E.values()); last = E
            if L > 1.35 * L1: continue
            if all(sum(E[e] for e in E if e in A) / L <= 0.5 for A in acc): acc.append(E)
        n_ = len(acc)
        straight = float(np.hypot(*(np.array(SPOTS[i][1]) - SPOTS[j][1])))
        CNT[i, j] = CNT[j, i] = n_; LEN[i, j] = LEN[j, i] = L1; RAT[i, j] = RAT[j, i] = L1 / max(straight, 1)
        rows.append((SPOTS[i][0], SPOTS[j][0], round(L1), n_, round(L1 / max(straight, 1), 2)))

lines = [f"스팟 간 링크 {VER} (갈래 = 최단의 1.35배 안, 서로 50% 이하 겹침)", "스팟 스냅 거리(m): " + ", ".join(f"{s[0]} {d:.0f}" for s, d in zip(SPOTS, SNAP)), "",
         "A | B | 최단 m | 갈래 | 우회율(걷기/직선)"]
for a, b, L, n_, r in sorted(rows, key=lambda r: (r[3], r[2] or 0)):
    lines.append(f"{a} | {b} | {L if L is not None else '-'} | {'끊김' if n_ < 0 else n_} | {r if r else '-'}")
vals = CNT[np.triu_indices(N, 1)]
lines += ["", "갈래 분포: " + ", ".join(f"{k}갈래 {int((vals == k).sum())}쌍" for k in sorted(set(vals.tolist())))]
for i in range(N):
    v = CNT[i][np.arange(N) != i]
    lines.append(f"{SPOTS[i][0]}: 평균 갈래 {v[v > 0].mean():.1f}, 1갈래뿐인 상대 {int((v == 1).sum())}, 끊김 {int((v < 0).sum())}")
print("\n".join(lines)); open(f"{OUT}/spot_links_{VER}.txt", "w").write("\n".join(lines) + "\n")
json.dump(dict(spots=[dict(name=n, xz=p) for n, p in SPOTS], count=CNT.tolist(), length=np.round(LEN).tolist()), open(f"{OUT}/spot_links_{VER}.json", "w"), ensure_ascii=False)

import matplotlib; matplotlib.use("Agg"); import matplotlib.pyplot as plt
from matplotlib import font_manager as fm
for f in ["/System/Library/Fonts/AppleSDGothicNeo.ttc"]:
    try: fm.fontManager.addfont(f)
    except Exception: pass
plt.rcParams["font.family"] = ["Apple SD Gothic Neo"]; plt.rcParams["axes.unicode_minus"] = False
fig = plt.figure(figsize=(17, 8.5), dpi=110)
ax = fig.add_axes([0.02, 0.06, 0.45, 0.88])
ax.imshow(H, extent=[X0, X0 + NX * RES, Z0 + NZ * RES, Z0], cmap="Greys", alpha=0.3, vmin=-3, vmax=34)
for b in D["buildings"]: ax.fill(*np.array(b["poly"]).T, color="#ccc", lw=0)
for rd in D["roads"]:
    p = np.array(rd["pts"]); ax.plot(p[:, 0], p[:, 1], color="white", lw=0.8)
CC = {1: "#d6452b", 2: "#e09a1a", 3: "#8bbf3f", 4: "#2a9d4b"}
for i in range(N):
    for j in range(i + 1, N):
        c = CNT[i, j]
        if c < 0 or c == 0 or LEN[i, j] > 200 and c != -1: continue          # 가까운 링크만(260 m 이내) 그림
        a, b = SPOTS[i][1], SPOTS[j][1]
        ax.plot([a[0], b[0]], [a[1], b[1]], color="#555" if c < 0 else CC.get(min(c, 4)), lw=1 + min(max(c, 1), 4) * 0.8, ls=":" if c < 0 else "-", alpha=0.8)
for n, p in SPOTS:
    ax.plot(*p, "ko", ms=6); ax.text(p[0] + 3, p[1] - 3, n, fontsize=9, weight="bold", bbox=dict(fc="white", ec="none", alpha=0.7, pad=0.5))
ax.set_xlim(-160, 160); ax.set_ylim(150, -175); ax.set_aspect("equal")
ax.set_title("가까운 링크(걷기 200 m 이내): 선 색·굵기 = 갈래 수 (빨강 1 · 주황 2 · 연두 3 · 초록 4+, 점선 = 끊김)", loc="left", fontsize=10)
a2 = fig.add_axes([0.55, 0.2, 0.42, 0.72])
M = CNT.astype(float); M[M < 0] = np.nan; np.fill_diagonal(M, np.nan)
im = a2.imshow(M, cmap="YlGn", vmin=0, vmax=6)
for i in range(N):
    for j in range(N):
        if i != j: a2.text(j, i, "×" if CNT[i, j] < 0 else CNT[i, j], ha="center", va="center", fontsize=8)
a2.set_xticks(range(N)); a2.set_xticklabels([s[0] for s in SPOTS], rotation=60, ha="right", fontsize=8)
a2.set_yticks(range(N)); a2.set_yticklabels([s[0] for s in SPOTS], fontsize=8)
a2.set_title("스팟 쌍별 갈래 수 (× = 걸어서 못 감)", loc="left", fontsize=10)
fig.savefig(f"{OUT}/spot_links_{VER}.png"); print("saved")
