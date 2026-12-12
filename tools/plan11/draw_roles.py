"""역할 지도: 바탕(base.json + gsi 선) 위에 이야기 장소를 번호로 얹음.
python3 draw_roles.py BASE.json GSI.json OUT.png [글꼴.otf]"""
import sys, json, os
import numpy as np, matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt, matplotlib.font_manager as fm, matplotlib.patheffects as pe
from scipy import ndimage
import roles
HERE = os.path.dirname(os.path.abspath(__file__))
def main():
    bp, gp, out = sys.argv[1:4]
    font = sys.argv[4] if len(sys.argv) > 4 else os.path.join(HERE, "../../game10/ui/fonts/PretendardJP-Regular.otf")
    fm.fontManager.addfont(font); plt.rcParams["font.family"] = fm.FontProperties(fname=font).get_name()
    J = json.load(open(bp)); H = np.load(bp.replace(".json", "_dem.npz"))["H"].astype(float); G = json.load(open(gp)); W, D = J["size"]; d = J["dem"]
    xs = np.arange(H.shape[1]) + d["x0"]; ys = np.arange(H.shape[0]) + d["y0"]
    fig = plt.figure(figsize=(26, 17)); ax = fig.add_axes([0.01, 0.02, 0.66, 0.95]); lg = fig.add_axes([0.68, 0.02, 0.31, 0.95]); lg.axis("off")
    ax.contourf(xs, ys, H, levels=[-5, 2, 6, 12, 20, 30, 40, 55, 70, 90, 130], colors=["#dfeaf2", "#f4f1e6", "#eef0dc", "#e6eccf", "#dbe6c2", "#cfdfb4", "#c0d6a6", "#aecb98", "#9cc08c", "#8ab480"])
    ax.contour(xs, ys, H, levels=np.arange(0, 120, 2), colors="#7a8a6a", linewidths=.25, alpha=.6)
    cs = ax.contour(xs, ys, H, levels=np.arange(10, 120, 10), colors="#5a6a4a", linewidths=.7); ax.clabel(cs, fmt="+%d m", fontsize=9)
    for b in J["buildings"]:
        p = np.asarray(b["poly"]); ax.fill(p[:, 0], p[:, 1], color="#b9a995" if b.get("ft") != 3102 else "#a59aa6", lw=.4, ec="#5b5046")
    ST = {"2201": ("#3a3a3a", 1.1), "2203": ("#3a3a3a", .7), "2221": ("#b3541e", 1.1), "2223": ("#b3541e", .7)}
    for c, ls in G.get("road", {}).items():
        if c in ST:
            for l in ls:
                p = np.asarray(l); ax.plot(p[:, 0], p[:, 1], color=ST[c][0], lw=ST[c][1])
    for c in ("2801", "2802"):
        for l in G.get("railway", {}).get(c, []):
            p = np.asarray(l); ax.plot(p[:, 0], p[:, 1], color="k", lw=2.2); ax.plot(p[:, 0], p[:, 1], color="w", lw=.8, ls=(0, (4, 4)))
    def z(x, y): return float(ndimage.map_coordinates(H, [[y - d["y0"]], [x - d["x0"]]], order=1)[0])
    for P in J["paths"]:                                   # 길 가운데선: 기울기 색
        q = np.asarray(P["pts"], float); dd = np.r_[0, np.cumsum(np.hypot(*np.diff(q, axis=0).T))]
        if dd[-1] < 1: continue
        t = np.linspace(0, dd[-1], max(2, int(dd[-1] / 3) + 1)); q = np.c_[np.interp(t, dd, q[:, 0]), np.interp(t, dd, q[:, 1])]
        zz = [z(a, b) for a, b in q]
        for i in range(len(q) - 1):
            g = abs(zz[i + 1] - zz[i]) / max(np.hypot(*(q[i + 1] - q[i])), .1) * 100
            col = "#2a7fff" if g < 5 else "#2bb673" if g < 12 else "#f2a100" if g < 25 else "#e02020"
            ax.plot(q[i:i + 2, 0], q[i:i + 2, 1], color=col, lw=2.2, alpha=.55, solid_capstyle="round")
    pl = np.asarray(roles.PLAY + [roles.PLAY[0]]); ax.plot(pl[:, 0], pl[:, 1], color="#d0006f", lw=2.5, ls=(0, (6, 3)))
    CC = {"그대로": "#1a7f37", "손봄": "#0969da", "바꿔 끼움": "#bf5700", "새로 넣음": "#cf222e"}
    for i, R in enumerate(roles.ROLES, 1):
        col = CC[R["change"]]
        if "poly" in R:
            p = np.asarray(R["poly"] + [R["poly"][0]]); ax.fill(p[:, 0], p[:, 1], color=col, alpha=.16); ax.plot(p[:, 0], p[:, 1], color=col, lw=1.6); c = p[:-1].mean(0)
        else: c = np.asarray(R["at"], float)
        ax.text(c[0], c[1], str(i), fontsize=13, color="w", ha="center", va="center", weight="bold", bbox=dict(boxstyle="circle,pad=0.25", fc=col, ec="w", lw=1.2), zorder=20)
        ax.text(c[0] + 5, c[1] + 4, R["name"], fontsize=10.5, color="#111", zorder=21, path_effects=[pe.withStroke(linewidth=3, foreground="w")])
        y = 0.965 - (i - 1) * 0.0355
        lg.text(0.0, y, str(i), fontsize=11, color="w", ha="center", va="center", weight="bold", bbox=dict(boxstyle="circle,pad=0.2", fc=col, ec="none"), transform=lg.transAxes)
        lg.text(0.03, y + 0.006, f"{R['name']}  ·  {R['change']}", fontsize=11.5, color=col, weight="bold", va="center", transform=lg.transAxes)
        lg.text(0.03, y - 0.0095, f"실제: {R['real']}  →  {R['note']}", fontsize=8.6, color="#333", va="center", transform=lg.transAxes)
    y = 0.965 - len(roles.ROLES) * 0.0355 - 0.01
    lg.text(0, y, "길 색(땅 기울기): 파랑 평길 · 초록 완만 · 주황 가파름 · 빨강 계단급   |   갈색 선 = 실제 골목 가장자리(진짜 폭)\n분홍 점선 = 플레이 범위 약 8 ha, 집 259채   |   번호 색: 초록 그대로 · 파랑 손봄 · 주황 바꿔 끼움 · 빨강 새로 넣음\n자료: 국토지리원 地理院タイル, © OpenStreetMap contributors", fontsize=9, va="top", transform=lg.transAxes)
    ax.set_xlim(-30, W + 12); ax.set_ylim(-32, D + 5); ax.set_aspect("equal"); ax.set_xticks([]); ax.set_yticks([])
    ax.plot([-20, 30], [-29, -29], "k-", lw=3); ax.text(5, -27.5, "50 m", ha="center", fontsize=10)
    ax.set_title("v11 바탕 지도 + 이야기 장소 (실제 비탈 동네 한 구간을 그대로)", fontsize=16)
    fig.savefig(out, dpi=75); print("[plan11]", out)
if __name__ == "__main__":
    main()
