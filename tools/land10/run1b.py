"""1-B 돌리기: 자연 땅(1-A) + 큰 판 → 검사·그림. python3 run1b.py [그림폴더]"""
import sys, os, json
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "plan10"))
import grade, natural, earthwork as EW, big_ops
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.colors import ListedColormap, BoundaryNorm, LightSource
from matplotlib.path import Path
from matplotlib import font_manager as _fm
from scipy import ndimage
_f = os.path.join(HERE, "../../game10/ui/fonts/PretendardJP-Regular.otf")
if os.path.exists(_f): _fm.fontManager.addfont(_f); plt.rcParams["font.family"] = _fm.FontProperties(fname=_f).get_name()
OUT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/land1b"; os.makedirs(OUT, exist_ok=True)
D = json.load(open(os.path.join(HERE, "../../docs/design/v10/world_v10.json")))
B = np.asarray(D["boundary"], float)
L = natural.build(grade._bbox(D["boundary"]))
EW.apply(L, big_ops.ops())
ins = Path(B).contains_points(np.stack([L.GX.ravel(), L.GY.ravel()], 1)).reshape(L.H.shape)
def slope(H):
    gy, gx = np.gradient(H, EW.S); return np.degrees(np.arctan(np.hypot(gx, gy)))
s1 = slope(L.H)
near_wall = ndimage.binary_dilation(L.walls, iterations=2)
res = {}
flat_err = {}
for k, op in enumerate(L.ops):
    m = L.owner == k
    if not m.any(): continue
    m2 = ndimage.binary_erosion(m, iterations=1)
    zf = EW.footprint(L, op)[1]
    flat_err[op.id] = round(float(np.abs(L.H - zf)[m2].max()) if m2.any() else 0.0, 3)
res["판 평평 오차 최대(m)"] = flat_err
res["이름 없는 45° 넘는 칸(범위 안)"] = int(((s1 > 45) & ins & ~near_wall).sum())
res["45° 넘는 칸 중 옹벽 자리"] = int(((s1 > 45) & ins & near_wall).sum())
res["옹벽 줄 길이(m, 범위 안)"] = round(float((L.walls & ins).sum() * EW.S), 1)
res["法面 넓이(m², 범위 안)"] = int((((L.label == EW.CUT) | (L.label == EW.FILL) | (L.label == EW.BERM)) & ins).sum() * EW.S ** 2)
res["판 넓이(m², 범위 안)"] = int(((L.label == EW.FLAT) & ins).sum() * EW.S ** 2)
res["자연 땅에서 0.3 m 넘게 바뀐 넓이(%)"] = round(float(((np.abs(L.H - L.Hnat) > 0.3) & ins).sum() / ins.sum() * 100), 1)
res["평평(<5°) 넓이(%)"] = round(float(((s1 < 5) & ins).sum() / ins.sum() * 100), 1)
res["옹벽 칸(판 가장자리/판 사이/날개벽)"] = L.wall_parts
res["거절된 건"] = L.rejected
print(json.dumps(res, ensure_ascii=False, indent=1))
json.dump(res, open(f"{OUT}/1b_check.json", "w"), ensure_ascii=False, indent=1)
# ---- 그림 1: 이름표 지도 + 음영
ext = [L.xs[0], L.xs[-1], L.ys[0], L.ys[-1]]
lim = (B[:, 0].min() - 3, B[:, 0].max() + 3, B[:, 1].min() - 3, B[:, 1].max() + 3)
def frame(ax):
    ax.plot(*np.vstack([B, B[:1]]).T, "k-", lw=1); ax.set_xlim(lim[0], lim[1]); ax.set_ylim(lim[2], lim[3]); ax.set_aspect("equal"); ax.axis("off")
ls = LightSource(azdeg=315, altdeg=58)
fig, axs = plt.subplots(1, 2, figsize=(15, 7), dpi=110)
ax = axs[0]
sh = ls.hillshade(L.H, vert_exag=2.0, dx=EW.S, dy=EW.S)
ax.imshow(np.ma.masked_where(~ins, sh), origin="lower", extent=ext, cmap="gray", vmin=0.15, vmax=1.0)
col = np.zeros(L.H.shape + (4,))
for lab, c in ((EW.FLAT, (0.55, 0.62, 0.75, 0.55)), (EW.CUT, (0.72, 0.45, 0.2, 0.55)), (EW.FILL, (0.2, 0.62, 0.55, 0.55)), (EW.BERM, (0.95, 0.85, 0.2, 0.8))):
    col[L.label == lab] = c
col[L.walls] = (0.85, 0.1, 0.1, 1.0)
col[~ins] = 0
ax.imshow(col, origin="lower", extent=ext, interpolation="nearest")
cs = ax.contour(L.GX, L.GY, np.ma.masked_where(~ins, L.H), levels=[2, 6, 9, 12, 17, 22, 26, 31, 35], colors="#5a2a0a", linewidths=0.6)
ax.clabel(cs, fmt="%d", fontsize=7)
for k, op in enumerate(L.ops):
    m = L.owner == k
    if m.any():
        j, i = np.argwhere(m).mean(0); ax.text(L.xs[int(i)], L.ys[int(j)], op.id, fontsize=8, ha="center", color="#102040")
frame(ax); ax.set_title("큰 판 + 가장자리: 파랑 판 · 갈색 깎은 法面 · 청록 쌓은 法面 · 빨강 옹벽 줄", fontsize=11)
ax = axs[1]
cm = ListedColormap(["#7fbf6a", "#e9d98a", "#e0a050", "#c0392b"]); nm = BoundaryNorm([0, 5, 30, 45, 90], 4)
ax.imshow(np.ma.masked_where(~ins, s1), origin="lower", extent=ext, cmap=cm, norm=nm, interpolation="nearest")
ax.contour(L.GX, L.GY, np.ma.masked_where(~ins, L.H), levels=np.arange(-2, 60, 1), colors="k", linewidths=0.25, alpha=0.5)
frame(ax); ax.set_title("비탈 색 (빨강 = 45° 넘음, 옹벽 자리만 있어야 함)", fontsize=11)
fig.tight_layout(); fig.savefig(f"{OUT}/1b_map.png"); plt.close(fig)
# ---- 그림 2: 단면
xs_ = [(113, "x 113 신사 경내(두 단) → 참도 돌계단 비탈"), (210, "x 210 학교(위 단 12 · 앞 단 9) → 개울 → 북쪽"), (170, "x 170 S4 골짜기를 지나는 선로 노반")]
fig, axs = plt.subplots(3, 1, figsize=(13, 9.5), dpi=110, sharex=True)
for ax, (x, t) in zip(axs, xs_):
    i = int(round((x - L.x0) / EW.S)); m = ins[:, i]
    ax.fill_between(L.ys[m], -3, L.H[m, i], color="#d9cfa8", alpha=0.85)
    ax.plot(L.ys[m], L.Hnat[m, i], "k--", lw=1.0, label="자연 땅(1-A)")
    ax.plot(L.ys[m], L.H[m, i], color="#6d4c1f", lw=1.6, label="큰 판 넣은 땅")
    wj = np.where(L.walls[:, i] & m)[0]
    ax.scatter(L.ys[wj], L.H[wj, i], s=10, color="#c0392b", zorder=5, label="옹벽 줄")
    ax.set_title(t, fontsize=12, loc="left"); ax.set_ylabel("높이 m"); ax.set_aspect(1.0); ax.set_ylim(-3, 45)
axs[0].legend(loc="upper left", fontsize=9); axs[-1].set_xlabel("y (남 → 북, m) · 세로 과장 없음")
fig.tight_layout(); fig.savefig(f"{OUT}/1b_sections.png"); plt.close(fig)
print("ok", OUT)
import collections
bad = (s1 > 45) & ins & ~near_wall
c = collections.Counter()
for j, i in zip(*np.where(bad)):
    c[(int(L.xs[i] // 10) * 10, int(L.ys[j] // 10) * 10, EW.LABELS[int(L.label[j, i])])] += 1
print(c.most_common(15))
