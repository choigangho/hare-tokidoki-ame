"""실내 평면 확인(층마다 가로로 자른 단면): make_meshes.py 출력 glb 를 그대로 잘라 그림.
    python3 tools/ue/draw_interiors.py <glb 폴더> <출력.png> [건물 id ...]
- 회색 칠 = 그 층 바닥(윗면이 층 높이 ±5 cm), 검은 선 = 층 높이 +1.2 m 에서 자른 벽, 파랑 = 계단(층 사이 높이 디딤판),
  빨강 = 실내 길(interiors_out.json paths), 초록 = 학교 SCH 길(그 층 토막), 글자 = 방 이름.
"""
import sys, os, json
import numpy as np
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.collections import LineCollection, PolyCollection
H = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(os.path.dirname(H))
sys.path.insert(0, os.path.join(ROOT, "tools/plan10"))
from walk import read_glb
for f in ("Noto Sans CJK JP", "Noto Sans CJK KR", "AppleGothic", "Hiragino Sans"):
    pass
plt.rcParams["font.family"] = ["Noto Sans CJK JP", "AppleGothic", "WenQuanYi Zen Hei", "IPAGothic", "DejaVu Sans"]   # 클라우드엔 WenQuanYi(한글·일본어 다 됨)

G = sys.argv[1]; OUTP = sys.argv[2]; ONLY = sys.argv[3:]
D = json.load(open(os.path.join(ROOT, "docs/design/v10/world_v10.json")))
SP = json.load(open(os.path.join(H, "interiors_v10.json")))["buildings"]
IO = json.load(open(os.path.join(G, "interiors_out.json")))
T = []
for f in ("SM_Interiors", "SM_Buildings", "SM_Paths", "SM_Walls"):
    for name, tri in read_glb(os.path.join(G, f + ".glb")): T.append((f, name, tri))
ALL = np.concatenate([t[2] for t in T]); NAMES = np.concatenate([[t[1]] * len(t[2]) for t in T])
nrm = np.cross(ALL[:, 1] - ALL[:, 0], ALL[:, 2] - ALL[:, 0]); nz = nrm[:, 2] / (np.linalg.norm(nrm, axis=1) + 1e-12)


def cut(z):
    """평면 z 와 삼각형 교선."""
    s = ALL[:, :, 2] - z; segs = []
    for i in np.where((s.min(1) < 0) & (s.max(1) > 0))[0]:
        p = ALL[i]; d = s[i]; pts = []
        for a, b in ((0, 1), (1, 2), (2, 0)):
            if (d[a] < 0) != (d[b] < 0):
                t = d[a] / (d[a] - d[b]); pts.append(p[a] + (p[b] - p[a]) * t)
        if len(pts) == 2: segs.append([pts[0][:2], pts[1][:2]])
    return segs


B = {b["id"]: b for b in D["buildings"]}
ids = ONLY or list(SP)
rows = []
for bid in ids:
    st = IO["stats"].get(bid)
    if not st: continue
    for li, L in enumerate(st["levels"]): rows.append((bid, li, L))
nc = int(os.environ.get("DRAW_COLS", 4)); nr = (len(rows) + nc - 1) // nc
fw, fh = (float(v) for v in os.environ.get("DRAW_CELL", "5.2,4.6").split(","))     # 긴 건물(학교)은 DRAW_COLS=1 DRAW_CELL=16,3.6
fig, axs = plt.subplots(nr, nc, figsize=(fw * nc, fh * nr), dpi=110)
axs = np.atleast_2d(axs)
for ax in axs.ravel(): ax.axis("off")
for (bid, li, L), ax in zip(rows, axs.ravel()):
    ax.axis("on"); P = np.asarray(B[bid]["poly"]); x0, y0 = P.min(0) - 2.5; x1, y1 = P.max(0) + 2.5
    inb = (ALL[:, :, 0].max(1) > x0) & (ALL[:, :, 0].min(1) < x1) & (ALL[:, :, 1].max(1) > y0) & (ALL[:, :, 1].min(1) < y1)
    fl = inb & (nz > 0.9) & (np.abs(ALL[:, :, 2].mean(1) - L) < 0.06)
    ax.add_collection(PolyCollection(ALL[fl][:, :, :2], facecolor="#d8d4ca", edgecolor="none"))
    nxt = st_levels = IO["stats"][bid]["levels"] + [IO["stats"][bid]["roof"]]
    st_ = inb & (nz > 0.9) & (ALL[:, :, 2].mean(1) > L + 0.06) & (ALL[:, :, 2].mean(1) < st_levels[li + 1] - 0.06)
    ax.add_collection(PolyCollection(ALL[st_][:, :, :2], facecolor="#9cc3e6", edgecolor="none", alpha=0.7))
    lo = inb & (nz > 0.9) & (ALL[:, :, 2].mean(1) < L - 0.06) & (ALL[:, :, 2].mean(1) > L - 3.0) & np.array([n.startswith("I_") for n in NAMES])
    ax.add_collection(PolyCollection(ALL[lo][:, :, :2], facecolor="#f3d9a8", edgecolor="none", alpha=0.6))
    old = ALL; segs = cut(L + 1.2)
    segs = [s for s in segs if x0 < s[0][0] < x1 and y0 < s[0][1] < y1]
    ax.add_collection(LineCollection(segs, colors="k", linewidths=0.8))
    ax.plot(*np.vstack([P, P[:1]]).T, color="#888", lw=0.5, ls="--")
    for p in IO["paths"]:
        if p["bld"] != bid: continue
        Q = np.asarray(p["pts"]); ax.plot(Q[:, 0], Q[:, 1], color="r", lw=0.8)
    for p in D["paths"]:                                     # 학교 길(school_routes): 이 층(±1.8 m)을 지나는 토막만 초록
        if p["src"] != "SCH" or not bid.startswith("SCH"): continue
        Q = np.asarray(p["pts"], float)
        for a, b in zip(Q, Q[1:]):
            if min(a[2], b[2]) < L + 1.8 and max(a[2], b[2]) > L - 0.3: ax.plot([a[0], b[0]], [a[1], b[1]], color="#0a0", lw=1.2, alpha=0.7)
    for r in IO["rooms"]:
        if r["bld"] == bid and r["lv"] == li and r.get("rect"):
            rx0, ry0, rx1, ry1 = r["rect"]; ax.text((rx0 + rx1) / 2, (ry0 + ry1) / 2, r["name"], fontsize=6.5, ha="center", va="center", color="#225")
    ax.set_xlim(x0, x1); ax.set_ylim(y0, y1); ax.set_aspect("equal"); ax.tick_params(labelsize=6)
    ax.set_title(f"{bid}  lv{li}  z {L:g} m", fontsize=9)
fig.tight_layout(); fig.savefig(OUTP); print("wrote", OUTP, len(rows))
