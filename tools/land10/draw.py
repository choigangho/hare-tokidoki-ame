"""1-A 그림: 비탈 색 비교·음영+물길·단면·3D. python3 draw.py 출력폴더"""
import sys, os, json
import numpy as np
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.colors import ListedColormap, BoundaryNorm, LightSource
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "plan10"))
import geo, grade, natural
from matplotlib import font_manager as _fm
_f = os.path.join(HERE, "../../game10/ui/fonts/PretendardJP-Regular.otf")
if os.path.exists(_f): _fm.fontManager.addfont(_f); plt.rcParams["font.family"] = _fm.FontProperties(fname=_f).get_name()
OUT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/land1a"; os.makedirs(OUT, exist_ok=True)
D = json.load(open(os.path.join(HERE, "../../docs/design/v10/world_v10.json")))
B = np.asarray(D["boundary"], float)
L = natural.build(grade._bbox(D["boundary"]))
H1 = L.H; H0 = geo.ground_np(L.GX, L.GY)
from matplotlib.path import Path
ins = Path(B).contains_points(np.stack([L.GX.ravel(), L.GY.ravel()], 1)).reshape(H1.shape)
ext = [L.xs[0], L.xs[-1], L.ys[0], L.ys[-1]]
def slope(H):
    gy, gx = np.gradient(H, natural.S); return np.degrees(np.arctan(np.hypot(gx, gy)))
cm = ListedColormap(["#7fbf6a", "#e9d98a", "#e0a050", "#c0392b"]); nm = BoundaryNorm([0, 5, 30, 45, 90], 4)
lim = (B[:, 0].min() - 3, B[:, 0].max() + 3, B[:, 1].min() - 3, B[:, 1].max() + 3)
def frame(ax):
    ax.plot(*np.vstack([B, B[:1]]).T, "k-", lw=1); ax.set_xlim(lim[0], lim[1]); ax.set_ylim(lim[2], lim[3]); ax.set_aspect("equal"); ax.axis("off")
# 1. 비탈 색 비교
fig, axs = plt.subplots(1, 2, figsize=(14, 6.6), dpi=110)
for ax, H, t in ((axs[0], H0, "지금 자연 땅"), (axs[1], H1, "새 자연 땅")):
    ax.imshow(np.ma.masked_where(~ins, slope(H)), origin="lower", extent=ext, cmap=cm, norm=nm, interpolation="nearest")
    ax.contour(L.GX, L.GY, np.ma.masked_where(~ins, H), levels=np.arange(-2, 60, 1), colors="k", linewidths=0.25, alpha=0.55)
    if H is H1:
        for r in L.rills: ax.plot(r["pts"][:, 0], r["pts"][:, 1], color="#1565c0", lw=1.6)
    frame(ax); ax.set_title(t, fontsize=15)
fig.tight_layout(); fig.savefig(f"{OUT}/1a_slope_compare.png"); plt.close(fig)
# 2. 음영(햇빛 북서) + 등고선 + 물길 + 이름 붙은 높이
ls = LightSource(azdeg=315, altdeg=58)
fig, axs = plt.subplots(1, 2, figsize=(14, 6.6), dpi=110)
for ax, H, t in ((axs[0], H0, "지금 자연 땅(음영)"), (axs[1], H1, "새 자연 땅(음영) · 파랑 = 물길")):
    sh = ls.hillshade(H, vert_exag=2.0, dx=natural.S, dy=natural.S)
    ax.imshow(np.ma.masked_where(~ins, sh), origin="lower", extent=ext, cmap="gray", vmin=0.15, vmax=1.0)
    cs = ax.contour(L.GX, L.GY, np.ma.masked_where(~ins, H), levels=[2, 6, 9, 12, 17, 22, 26, 31], colors="#8a3b12", linewidths=0.9)
    ax.clabel(cs, fmt="%d", fontsize=8)
    if H is H1:
        for r in L.rills: ax.plot(r["pts"][:, 0], r["pts"][:, 1], color="#1e88e5", lw=2)
        C = 92 + 6 * np.sin(L.xs / 50) - 0.02 * (L.xs - 160); ax.plot(L.xs, C, color="#1e88e5", lw=3)
    frame(ax); ax.set_title(t, fontsize=15)
fig.tight_layout(); fig.savefig(f"{OUT}/1a_shade.png"); plt.close(fig)
# 3. 단면(남→북)
xs_ = [(128, "x 128 (서쪽: 裏参道·西の小沢)"), (168, "x 168 (S4 골짜기)"), (300 - 70, "x 230 (S3 골짜기·학교)")]
fig, axs = plt.subplots(3, 1, figsize=(13, 9), dpi=110, sharex=True)
for ax, (x, t) in zip(axs, xs_):
    i = int(round((x - L.x0) / natural.S))
    m = ins[:, i]
    ax.fill_between(L.ys[m], -3, H1[m, i], color="#d9cfa8", alpha=0.8, label="새 땅")
    ax.plot(L.ys[m], H0[m, i], "k--", lw=1.2, label="지금 땅")
    ax.plot(L.ys[m], H1[m, i], color="#6d4c1f", lw=1.6)
    for z in (6, 12, 17, 22, 26): ax.axhline(z, color="#bbb", lw=0.5)
    ax.set_title(t, fontsize=12, loc="left"); ax.set_ylabel("높이 m"); ax.set_aspect(1.0); ax.set_ylim(-3, 45)
axs[0].legend(loc="upper left"); axs[-1].set_xlabel("y (남 → 북, m)  ·  세로 과장 없음")
fig.tight_layout(); fig.savefig(f"{OUT}/1a_sections.png"); plt.close(fig)
# 4. 3D(남동쪽 위에서)
from mpl_toolkits.mplot3d import Axes3D  # noqa
k = 4
fig = plt.figure(figsize=(16, 8), dpi=110)
for n, (H, t) in enumerate(((H0, "지금 자연 땅"), (H1, "새 자연 땅"))):
    ax = fig.add_subplot(1, 2, n + 1, projection="3d")
    Hm = np.where(ins, H, np.nan)[::k, ::k]
    rgb = ls.shade(np.nan_to_num(Hm, nan=0), cmap=plt.cm.gist_earth, vert_exag=2, blend_mode="soft", vmin=-4, vmax=45)
    ax.plot_surface(L.GX[::k, ::k], L.GY[::k, ::k], Hm, facecolors=rgb, rstride=1, cstride=1, linewidth=0, antialiased=False, shade=False)
    if H is H1:
        for r in L.rills:
            zz = [float(H1[int(round((p[1] - L.y0) / natural.S)), int(round((p[0] - L.x0) / natural.S))]) + 0.3 for p in r["pts"]]
            ax.plot(r["pts"][:, 0], r["pts"][:, 1], zz, color="#1e88e5", lw=1.5)
    ax.view_init(elev=24, azim=-100); ax.set_xlim(lim[0], lim[1]); ax.set_ylim(lim[2], lim[3]); ax.set_box_aspect((lim[1] - lim[0], lim[3] - lim[2], 60 * 2.2), zoom=1.35); ax.set_axis_off(); ax.set_title(t, fontsize=15)
fig.tight_layout(); fig.savefig(f"{OUT}/1a_3d.png"); plt.close(fig)
print("ok", OUT)
