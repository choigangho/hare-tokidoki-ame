"""조성 결과 그림: 최종 지형 음영·등고선 + 단(유형별 색) + 옹벽(종류별) + 현관 계단 + 남은 문제(빨강) + 남북 단면 4장.

    python3 draw_grade.py ../../docs/design/v10/world_v10.json ../../docs/design/v10/grade_v10.png
"""
import sys, json
import numpy as np
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Polygon
import grade, geo

# 그림 글자는 일본어·영어만(클라우드 컨테이너에 한글 글꼴이 없어도 깨지지 않게). 뜻은 TERRAIN_FIT_v10.md 에.
plt.rcParams["font.family"] = ["Hiragino Sans", "IPAGothic", "DejaVu Sans"]
D = json.load(open(sys.argv[1])); OUT = sys.argv[2]
G = grade.height_grid(D)
fit = grade.fit_checks(G, D["buildings"], D["paths"], D.get("retaining", []), D.get("approaches", []), lambda p: True)

TYPEC = {"A": "#9e9e9e", "B": "#4caf50", "C": "#ff9800", "C2": "#e65100", "D": "#2196f3", "E": "#0d47a1", "F": "#9c27b0", "奥": "#bcaaa4"}
TYPEN = {"A": "A 平地", "B": "B 石垣+上り階段", "C": "C 掘込車庫・倉庫", "C2": "C2 高擁壁", "D": "D 下り玄関", "E": "E 深く低い", "F": "F 懸造り(道=上階)", "奥": "奥 奥の家"}
WALLC = {"ishizumi": "#6d4c41", "kenchi": "#546e7a", "rc": "#212121"}
WALLN = {"ishizumi": "石積み", "kenchi": "間知ブロック", "rc": "RC擁壁"}
SECX = [113.0, 130.0, 169.0, 200.0]

fig = plt.figure(figsize=(22, 12))
ax = fig.add_axes([0.03, 0.04, 0.62, 0.90])
ls = matplotlib.colors.LightSource(azdeg=315, altdeg=45)
ext = [G.xs[0], G.xs[-1], G.ys[0], G.ys[-1]]
ax.imshow(ls.hillshade(G.H, dx=grade.S, dy=grade.S, vert_exag=1.5), cmap="gray", origin="lower", extent=ext, alpha=0.9)
ax.contour(G.xs, G.ys, G.H, levels=np.arange(0, 40, 1), colors="#ffffff", linewidths=0.3, alpha=0.6)
cs = ax.contour(G.xs, G.ys, G.H0, levels=[6, 12, 17, 22, 26], colors="#d84315", linewidths=0.6, linestyles="--", alpha=0.7)
ax.clabel(cs, fmt="natural %d m", fontsize=7)
for b in D["buildings"]:
    if not b["play"]: continue
    t = (b.get("pad") or {}).get("type")
    ax.add_patch(Polygon(b["poly"], closed=True, fc=TYPEC.get(t, "#e8a07a"), ec="k", lw=0.4, alpha=0.85))
for P in D["paths"]:
    if not grade.on_ground(P): continue
    p = np.asarray(P["pts"]); ax.plot(p[:, 0], p[:, 1], color="#fff59d" if P["src"] != "INF" else "#ffcc80", lw=max(0.6, P["w"] * 1.3), alpha=0.8, solid_capstyle="round")
for w in [w for i, w in enumerate(D.get("retaining", [])) if i not in G.dissolved]:
    p = np.asarray(w["pts"]); ax.plot(p[:, 0], p[:, 1], color=WALLC[w["kind"]], lw=1.2 + min(w["h"], 4) * 0.6)
for a in D.get("approaches", []):
    ax.annotate("", xy=a["b"][:2], xytext=a["a"][:2], arrowprops=dict(arrowstyle="-|>", color="#00e5ff", lw=1.0))
for f in D.get("foundations", []):
    p = np.asarray(f["pts"]); ax.plot(p[:, 0], p[:, 1], color="#000000", lw=1.6, alpha=0.8)
for dr in D.get("drains", []):
    p = np.asarray(dr["pts"]); ax.plot(p[:, 0], p[:, 1], color="#1e88e5", lw=0.7, alpha=0.9)
for o in D.get("outfalls", []):
    ax.scatter([o["at"][0]], [o["at"][1]], s=10, c="#0d47a1", marker="s", zorder=5)
for g in D.get("guards", []):
    p = np.asarray(g["pts"]); ax.plot(p[:, 0], p[:, 1], color="#ff6d00" if g["kind"] == "rail" else "#795548", lw=2.2)
guarded = [(g["pts"][0][0], g["pts"][0][1]) for g in D.get("guards", [])]
if G.open_pts:
    op = np.asarray([p for p in G.open_pts if not guarded or min((p[0] - q[0]) ** 2 + (p[1] - q[1]) ** 2 for q in guarded) > 9]).reshape(-1, 2)
    if len(op): ax.scatter(op[:, 0], op[:, 1], s=14, c="red", marker="x", zorder=5)
by, bx = np.nonzero(G.bare)
ax.scatter(G.xs[bx], G.ys[by], s=1, c="#ff1744", alpha=0.5, zorder=4)
ax.plot(*np.asarray(D["boundary"] + [D["boundary"][0]]).T, color="#c62828", lw=1.5)
for x in SECX: ax.axvline(x, color="#00bcd4", lw=0.8, ls=":")
ax.set_xlim(70, 305); ax.set_ylim(40, 235); ax.set_aspect("equal")
ax.set_title(f"造成 v10 — pads {sum(fit['pad_types'].values())} · retaining walls {fit['wall_count']} ({sum(fit['wall_len'].values()):.0f} m) · approach stairs {fit['approaches']} · "
             f"buried houses {fit['buried']} · doors w/o stairs {fit['door_no_approach']} · open path edge {fit['open_edge_m']} m (red x) · bare >45° {fit['bare_steep_m2']} m² (red dots)", fontsize=10)
from matplotlib.lines import Line2D
hs = [Polygon([[0, 0]], fc=TYPEC[k], ec="k", label=f"{TYPEN[k]} ({fit['pad_types'].get(k, 0)})") for k in TYPEC]
hs += [Line2D([0], [0], color=WALLC[k], lw=3, label=f"{WALLN[k]} {fit['wall_len'].get(k, 0):.0f} m") for k in WALLC]
hs += [Line2D([0], [0], color="#000000", lw=2, label="foundation skirt 基礎 (house floor → lower ground)"),
       Line2D([0], [0], color="#1e88e5", lw=1, label="側溝 drains (U-ditch / center lid / stair channel), ■ 桝"),
       Line2D([0], [0], color="#ff6d00", lw=2, label="転落防止柵 rail / 土留め where no wall")]
hs += [Line2D([0], [0], color="#00e5ff", lw=1.5, label="approach stairs (path → pad)"), Line2D([0], [0], color="#d84315", ls="--", label="natural contours (尾根・沢)")]
ax.legend(handles=hs, loc="lower right", fontsize=8, framealpha=0.9)

# 단면
for k, x in enumerate(SECX):
    sx = fig.add_axes([0.68, 0.76 - k * 0.24, 0.30, 0.19])
    ys = G.ys; i = int(round((x - G.xs[0]) / grade.S))
    sx.fill_between(ys, -2, G.H[:, i], color="#a1887f", alpha=0.8, label="graded ground")
    sx.plot(ys, G.H0[:, i], color="#d84315", ls="--", lw=0.8, label="natural ground")
    for b in D["buildings"]:
        P = np.asarray(b["poly"])
        if not b["play"] or not (P[:, 0].min() <= x <= P[:, 0].max()): continue
        yy = P[:, 1]; sx.add_patch(plt.Rectangle((yy.min(), b["z0"]), yy.max() - yy.min(), b["top"] - b["z0"], fc=TYPEC.get((b.get("pad") or {}).get("type"), "#e8a07a"), ec="k", lw=0.4, alpha=0.7))
    for w in [w for i, w in enumerate(D.get("retaining", [])) if i not in G.dissolved]:
        P = np.asarray(w["pts"])
        for a, b, t, bt in zip(P, P[1:], w["top"], w["bot"]):
            if min(a[0], b[0]) - 0.3 <= x <= max(a[0], b[0]) + 0.3:
                yw = a[1] + (b[1] - a[1]) * ((x - a[0]) / (b[0] - a[0]) if abs(b[0] - a[0]) > 1e-6 else 0.5)
                sx.plot([yw, yw], [bt, t], color=WALLC[w["kind"]], lw=3)
    sx.set_xlim(85, 200); sx.set_ylim(-2, 36); sx.set_title(f"section S→N at x = {x:.0f}", fontsize=9); sx.grid(alpha=0.3)
    if k == 0: sx.legend(fontsize=7, loc="upper left")

fig.savefig(OUT, dpi=110)
print("wrote", OUT, fit)
