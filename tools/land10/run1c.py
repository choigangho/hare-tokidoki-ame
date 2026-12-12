"""1-C 시범: S4 골짜기(x 150~200, y 105~180)에 지금 길 띠·집 단을 조성 건으로 넣어 엔진 시험.
집·길을 새로 짜는 건 2·5층 — 여기선 '지금 자리 그대로' 넣어 보고 엔진이 무엇을 거절하는지 봄.
python3 run1c.py [그림폴더]"""
import sys, os, json, collections
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "plan10"))
import grade, geo, natural, earthwork as EW, big_ops
from earthwork import Op
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.colors import ListedColormap, BoundaryNorm, LightSource
from matplotlib.path import Path
from matplotlib import font_manager as _fm
from scipy import ndimage
_f = os.path.join(HERE, "../../game10/ui/fonts/PretendardJP-Regular.otf")
if os.path.exists(_f): _fm.fontManager.addfont(_f); plt.rcParams["font.family"] = _fm.FontProperties(fname=_f).get_name()
OUT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/land1c"; os.makedirs(OUT, exist_ok=True)
D = json.load(open(os.path.join(HERE, "../../docs/design/v10/world_v10.json")))
B = np.asarray(D["boundary"], float)
BOX = (150.0, 200.0, 105.0, 180.0)
inb = lambda p: BOX[0] <= p[0] <= BOX[1] and BOX[2] <= p[1] <= BOX[3]
cen = lambda P: np.mean(np.asarray(P, float), 0)

pilot = []
# 2층 몫(시험): 땅 위 공식 길(골목·계단) 띠. 샛길(INF)은 땅을 깎지 않고 따라가므로 뺌
for P in D["paths"]:
    if not grade.on_ground(P) or P["src"] == "INF" or not any(inb(q) for q in P["pts"]): continue
    pts = [q for q in P["pts"] if BOX[0] - 6 <= q[0] <= BOX[1] + 6 and BOX[2] - 6 <= q[1] <= BOX[3] + 6]
    if len(pts) < 2: continue
    pad = 0.15
    pilot.append(Op(f"path:{P['id']}", P["kind"], line=np.asarray(pts, float), hw=P["w"] / 2 + pad, max_band=2.5, owner="2층(시험)", yield_to=("path",) + tuple({q["kind"] for q in D["paths"]}),
                    note=P.get("name") or ""))
# 5층 몫(시험): 집 단. 매달린 집(F)은 기둥으로 비탈 위 → 단 없음. 관통 건물(BLD)은 건물 벽이 흙을 막음(edges=wall)
for b in D["buildings"]:
    if not b["play"] or not inb(cen(b["poly"])): continue
    if b["src"] == "BLD":
        pilot.append(Op(f"bld:{b['id']}", "building", poly=b["poly"], z=b["z0"], edges="wall", owner="5층(시험)", note=b.get("name") or ""))
        continue
    pd = b.get("pad")
    if not pd or pd["type"] == "F": continue
    pilot.append(Op(f"house:{b['id']}", "house", poly=grade._expand(b["poly"], 0.6), z=pd["z"], max_band=3.0, owner="5층(시험)", yield_to=tuple({q["kind"] for q in D["paths"]}),
                    note=f"유형 {pd['type']}"))

def run(ops):
    L = natural.build(grade._bbox(D["boundary"]))
    EW.apply(L, ops); return L
L = run(big_ops.ops() + pilot)
ins = Path(B).contains_points(np.stack([L.GX.ravel(), L.GY.ravel()], 1)).reshape(L.H.shape)
box = ins & (L.GX >= BOX[0]) & (L.GX <= BOX[1]) & (L.GY >= BOX[2]) & (L.GY <= BOX[3])
def slope(H):
    gy, gx = np.gradient(H, EW.S); return np.degrees(np.arctan(np.hypot(gx, gy)))
s1 = slope(L.H)
G = grade.height_grid(D)                       # 지금 게임 땅
assert (G.x0, G.y0) == (L.x0, L.y0)
s_now = slope(G.H); s_nat = slope(L.Hnat)
near_wall = ndimage.binary_dilation(L.walls, iterations=2)
res = {}
res["넣은 건(길/집/관통 건물)"] = collections.Counter(o.kind if o.kind in ("house", "building") else "path" for o in pilot)
res["거절"] = L.rejected
res["비켜 줌(만나는 자리 규칙)"] = L.yielded
res["평평(<5°) %: 자연 / 지금 게임 / 새 땅"] = [round(float((s < 5)[box].mean() * 100), 1) for s in (s_nat, s_now, s1)]
res["45° 넘는 칸 %: 지금 게임 / 새 땅(이름 없는 것)"] = [round(float((s_now > 45)[box].mean() * 100), 1), round(float(((s1 > 45) & ~near_wall)[box].mean() * 100), 2)]
res["0.3 m 넘게 바뀐 땅 %: 지금 게임 / 새 땅"] = [round(float((np.abs(G.H - L.Hnat) > 0.3)[box].mean() * 100), 1), round(float((np.abs(L.H - L.Hnat) > 0.3)[box].mean() * 100), 1)]
res["옹벽 줄 m(시범 구역)"] = round(float((L.walls & box).sum() * EW.S), 1)
warn = []
for k, op in enumerate(L.ops):
    if op.kind != "house": continue
    m = L.owner == k
    if not m.any(): continue
    dz = float(op.z - np.median(L.Hnat[m]))
    if abs(dz) > 3.2: warn.append((op.id, round(dz, 1)))
res["단 높이가 자연 땅에서 3.2 m 넘게 벗어난 집(묻힘 −/뜸 +)"] = warn
print(json.dumps(res, ensure_ascii=False, indent=1, default=str))
json.dump(res, open(f"{OUT}/1c_check.json", "w"), ensure_ascii=False, indent=1, default=str)
# ---- 그림: 지금 게임 땅 / 새 땅(이름표) / 새 땅 비탈
x0, x1, y0, y1 = BOX
ext = [L.xs[0], L.xs[-1], L.ys[0], L.ys[-1]]
ls = LightSource(azdeg=315, altdeg=58)
cm = ListedColormap(["#7fbf6a", "#e9d98a", "#e0a050", "#c0392b"]); nm = BoundaryNorm([0, 5, 30, 45, 90], 4)
fig, axs = plt.subplots(1, 3, figsize=(18, 9.2), dpi=110)
def setup(ax, t):
    ax.set_xlim(x0, x1); ax.set_ylim(y0, y1); ax.set_aspect("equal"); ax.set_xticks([]); ax.set_yticks([]); ax.set_title(t, fontsize=12)
ax = axs[0]
ax.imshow(s_now, origin="lower", extent=ext, cmap=cm, norm=nm, interpolation="nearest")
ax.contour(L.GX, L.GY, G.H, levels=np.arange(0, 40, 1), colors="k", linewidths=0.25, alpha=0.5)
setup(ax, "지금 게임 땅(비탈 색) — 판·절벽 투성이")
ax = axs[1]
sh = ls.hillshade(L.H, vert_exag=1.5, dx=EW.S, dy=EW.S)
ax.imshow(sh, origin="lower", extent=ext, cmap="gray", vmin=0.15, vmax=1.0)
col = np.zeros(L.H.shape + (4,))
for lab, c in ((EW.FLAT, (0.55, 0.62, 0.75, 0.6)), (EW.CUT, (0.72, 0.45, 0.2, 0.55)), (EW.FILL, (0.2, 0.62, 0.55, 0.55)), (EW.BERM, (0.95, 0.85, 0.2, 0.8))):
    col[L.label == lab] = c
for k, op in enumerate(L.ops):
    if op.kind == "house": col[(L.owner == k)] = (0.93, 0.6, 0.5, 0.75)
    if op.kind == "building": col[(L.owner == k)] = (0.6, 0.45, 0.7, 0.75)
col[L.walls] = (0.85, 0.1, 0.1, 1.0)
ax.imshow(col, origin="lower", extent=ext, interpolation="nearest")
cs = ax.contour(L.GX, L.GY, L.H, levels=np.arange(0, 40, 1), colors="k", linewidths=0.25, alpha=0.5)
for r in L.rills: ax.plot(r["pts"][:, 0], r["pts"][:, 1], color="#1e88e5", lw=1.4)
for rj in L.rejected:
    k = next(i for i, o in enumerate(L.ops) if o.id == rj["id"]); op = L.ops[k]
    P = np.asarray(op.poly if op.poly is not None else op.line, float)
    ax.plot(P[:, 0], P[:, 1], color="#ff00aa", lw=2.2)
setup(ax, "새 땅: 회청 길·판 · 살구 집 단 · 보라 관통 건물 · 갈색/청록 法面 · 빨강 옹벽 · 분홍 = 거절")
ax = axs[2]
ax.imshow(s1, origin="lower", extent=ext, cmap=cm, norm=nm, interpolation="nearest")
ax.contour(L.GX, L.GY, L.H, levels=np.arange(0, 40, 1), colors="k", linewidths=0.25, alpha=0.5)
setup(ax, "새 땅(비탈 색) — 빨강은 옹벽 자리여야 함")
fig.tight_layout(); fig.savefig(f"{OUT}/1c_pilot.png"); plt.close(fig)
print("ok", OUT)
