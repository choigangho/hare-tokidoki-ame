"""길 가지 그림(생각 정리용, 땅을 바꾸지 않음): land.py 가 쓴 access.json 을 읽어
왼쪽 = 지금(집마다 제 진입로·계단이 옹벽을 뚫음), 오른쪽 = 가지 치듯 다시 이은 스케치
(같은 높이 이웃 집끼리 단 위 통로로 묶고, 묶음마다 길로 나가는 구멍 하나 — 평평한 이웃 집 문 앞이 있으면 계단 없이).
python3 access.py /tmp/landA [--gap 15 --dz 0.6]
숫자: 옹벽 구멍 수, 같이 쓰는 계단, 단 위 통로 m, 막다른 묶음·고리(나가는 곳 2개 이상) 수."""
import sys, os, json, argparse, collections
import numpy as np
from shapely.geometry import LineString, Polygon, Point
from shapely.ops import unary_union
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib import font_manager as _fm
HERE = os.path.dirname(os.path.abspath(__file__))
_f = os.path.join(HERE, "../../game10/ui/fonts/PretendardJP-Regular.otf")
if os.path.exists(_f): _fm.fontManager.addfont(_f); plt.rcParams["font.family"] = _fm.FontProperties(fname=_f).get_name()

ap = argparse.ArgumentParser(); ap.add_argument("dir"); ap.add_argument("--gap", type=float, default=15.0); ap.add_argument("--dz", type=float, default=0.6)
A_ = ap.parse_args()
A = json.load(open(f"{A_.dir}/access.json")); M = json.load(open(f"{A_.dir}/mesh.json"))
H = {h["id"]: h for h in A["houses"]}
front = {d["bld"]: d for d in A["doors"] if d["kind"] == "玄関" and d["bld"] in H}
CUT = ("土間", "벽 따라 계단", "곧은 계단", "윗층 현관")               # 옹벽을 뚫는 진입
roads = unary_union([LineString(np.asarray(p["line"])[:, :2]).buffer(p["w"] / 2 + 0.1, cap_style=2) for p in A["paths"]])
hpoly = {k: Polygon(h["poly"]) for k, h in H.items()}

def stand(d):                                                    # 문 앞 0.9 m(단 위 통로가 지나는 자리)
    return np.asarray(d["p"]) + np.asarray(d["face"]) * 0.9

def walkable(a, b, ids):
    seg = LineString([a, b])
    if seg.length > A_.gap: return False
    if seg.buffer(0.45).intersection(roads).area > 0.3: return False  # 통로가 길을 건너면 안 됨(길 띠 = 다른 단)
    return all(not seg.intersects(hpoly[k].buffer(-0.15)) for k in H)

# 묶기: 같은 높이(±dz) + 문 앞끼리 통로로 이어짐 → union-find
ids = sorted(front); par = {k: k for k in ids}
def f(k):
    while par[k] != k: par[k] = par[par[k]]; k = par[k]
    return k
links = []
for i, a in enumerate(ids):
    for b in ids[i + 1:]:
        da, db = front[a], front[b]
        if abs(da["z"] - db["z"]) > A_.dz: continue
        pa, pb = stand(da), stand(db)
        if walkable(pa, pb, (a, b)):
            links.append((a, b, float(np.linalg.norm(pa - pb))))
links.sort(key=lambda t: t[2])
used = []
for a, b, L in links:                                            # 짧은 것부터(최소 신장 나무) + 고리용으로 남은 것 따로
    if f(a) != f(b): par[f(a)] = f(b); used.append((a, b, L))
loops_extra = [(a, b, L) for a, b, L in links if (a, b, L) not in used and L < A_.gap * 0.6]
G = collections.defaultdict(list)
for k in ids: G[f(k)].append(k)

appr = collections.defaultdict(list)
for x in A["appr"]: appr[x["bld"]].append(x)
before_cuts = [k for k in ids if front[k]["how"] in CUT]
groups = []
for r, mem in G.items():
    exits_flat = [k for k in mem if front[k]["how"] not in CUT]
    cutters = [k for k in mem if front[k]["how"] in CUT]
    if exits_flat: stairs = []
    else:                                                        # 계단 하나: 진입로가 가장 짧은 집 것을 같이 씀
        best = min(cutters, key=lambda k: sum(LineString(np.asarray(x["line"])[:, :2]).length for x in appr[k]) or 99)
        stairs = [best]
    groups.append(dict(mem=mem, flat=exits_flat, stairs=stairs, exits=len(exits_flat) + len(stairs)))
walk_m = sum(L for a, b, L in used)
after_cuts = sum(len(g["stairs"]) for g in groups)
multi = [g for g in groups if len(g["mem"]) > 1]
res = {"현관 수": len(ids), "옹벽 구멍(지금)": len(before_cuts), "옹벽 구멍(가지 안)": after_cuts,
       "묶음": f"{len(multi)}개({sum(len(g['mem']) for g in multi)}채), 혼자 {len(groups) - len(multi)}채",
       "단 위 통로 m": round(walk_m, 1), "나가는 곳 2개 이상 묶음(고리)": sum(g["exits"] >= 2 for g in groups),
       "막다른 묶음(나가는 곳 1개, 2채 이상)": sum(g["exits"] == 1 and len(g["mem"]) > 1 for g in groups),
       "더 이을 수 있는 짧은 통로(고리 후보)": len(loops_extra)}
runs = M["runs"]; RL = sorted((float(np.linalg.norm(np.subtract(r[-1], r[0]))) for r in runs), reverse=True)
res["옹벽 줄(조각)"] = f"{len(runs)}개, 가장 긴 것 {RL[0]:.1f} m"
print(json.dumps(res, ensure_ascii=False, indent=1)); json.dump(res, open(f"{A_.dir}/access_check.json", "w"), ensure_ascii=False, indent=1)

# 그림
x0, x1, y0, y1 = A["box"]
fig, axs = plt.subplots(1, 2, figsize=(20, 14))
zs = [h["z"] for h in A["houses"]]; zn = plt.Normalize(min(zs) - 2, max(zs) + 2); cm = plt.cm.YlGn
def base(ax, title):
    for r in runs:
        r = np.asarray(r); ax.plot(r[:, 0], r[:, 1], color="#b22", lw=2.2, zorder=2, solid_capstyle="butt")
    for p in A["paths"]:
        P = np.asarray(p["line"]); ax.plot(P[:, 0], P[:, 1], color="#999" if p["kind"] != "stair" else "#777", lw=p["w"] * 5.5, alpha=.55, zorder=1, solid_capstyle="butt")
        ax.text(*P[len(P) // 2, :2], p["id"], fontsize=8, color="#444", zorder=6)
    for k, h in H.items():
        P = np.asarray(h["poly"]); ax.fill(P[:, 0], P[:, 1], color=cm(zn(h["z"])), ec="#333", lw=.8, zorder=3)
        c = P.mean(0); ax.text(c[0], c[1], f"{k}\n{h['z']:.1f}", fontsize=6.5, ha="center", va="center", zorder=7)
    ax.set_xlim(x0, x1); ax.set_ylim(y1, y0); ax.set_aspect("equal"); ax.set_title(title, fontsize=15); ax.grid(alpha=.15)
base(axs[0], f"지금: 집마다 제 진입로 — 옹벽 구멍 {len(before_cuts)}곳")
for x in A["appr"]:
    P = np.asarray(x["line"]); ax = axs[0]
    ax.plot(P[:, 0], P[:, 1], color="#e33" if x["kind"] == "stairs" else "#f90", lw=3.2, zorder=5)
for k in ids:
    d = front[k]; cut = d["how"] in CUT
    axs[0].plot(*d["p"], "o", ms=7, mfc="#e33" if cut else "#2a2", mec="k", zorder=8)
base(axs[1], f"가지 안(스케치): 묶음마다 구멍 하나 — 옹벽 구멍 {after_cuts}곳, 단 위 통로 {walk_m:.0f} m")
for a, b, L in used:
    P = np.array([stand(front[a]), stand(front[b])]); axs[1].plot(P[:, 0], P[:, 1], color="#27c", lw=3.5, zorder=5)
for a, b, L in loops_extra:
    P = np.array([stand(front[a]), stand(front[b])]); axs[1].plot(P[:, 0], P[:, 1], color="#27c", lw=1.5, ls="--", zorder=5)
for g in groups:
    for k in g["mem"]:
        d = front[k]; axs[1].plot(*d["p"], "o", ms=7, mfc="#2a2" if k in g["flat"] else ("#e33" if k in g["stairs"] else "#fff"), mec="k", zorder=8)
    for k in g["stairs"]:
        for x in appr[k]:
            P = np.asarray(x["line"]); axs[1].plot(P[:, 0], P[:, 1], color="#e33", lw=4, zorder=6)
    for k in g["flat"]:
        for x in appr[k]:
            P = np.asarray(x["line"]); axs[1].plot(P[:, 0], P[:, 1], color="#f90", lw=3, zorder=6)
    for k in g["mem"]:
        if k in front and front[k]["how"] in CUT and k not in g["stairs"]:
            for x in appr[k]:
                P = np.asarray(x["line"]); axs[1].plot(P[:, 0], P[:, 1], color="#e33", lw=1.2, ls=":", zorder=6)
                axs[1].plot(*P[-1, :2], "x", color="#e33", ms=11, mew=2.5, zorder=9)
from matplotlib.lines import Line2D
leg = [Line2D([], [], color="#b22", lw=2.2, label="옹벽(지금 땅)"), Line2D([], [], color="#e33", lw=3.5, label="옹벽 뚫는 계단·土間 진입"),
       Line2D([], [], color="#f90", lw=3, label="평평한 진입"), Line2D([], [], color="#27c", lw=3.5, label="단 위 통로(제안)"),
       Line2D([], [], color="#27c", lw=1.5, ls="--", label="더 이으면 고리(후보)"), Line2D([], [], marker="x", color="#e33", lw=0, ms=10, mew=2.5, label="없어지는 구멍"),
       Line2D([], [], marker="o", mfc="#2a2", mec="k", lw=0, label="현관(길 높이)"), Line2D([], [], marker="o", mfc="#e33", mec="k", lw=0, label="현관(옹벽 뚫음)"),
       Line2D([], [], marker="o", mfc="#fff", mec="k", lw=0, label="현관(통로로 감)")]
axs[1].legend(handles=leg, loc="lower right", fontsize=9, framealpha=.9)
fig.suptitle("시범 골짜기 길 가지 — 집 색 = 단 높이(m), 땅은 아직 안 바꿈", fontsize=16)
fig.tight_layout(); fig.savefig(f"{A_.dir}/access.png", dpi=110); print("ok", f"{A_.dir}/access.png")
