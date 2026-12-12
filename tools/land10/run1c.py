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

import sockets
# 부지 고침(사용자 2026-12-12 12:08 KST): 物干し台の家(H_M2)는 두 골목 사이를 채우던 비스듬한 길쭉 부지(5.6 × 14~16 m)
# → 반듯한 네모 6.6 × 9.8 m, 정면 = 아래 골목(+12). 위 골목(+17)과 남는 틈은 法面/옹벽, 지붕 物干し台 다리판은 2층(길) 몫
POLY = {"H_M2": [[186.4, 124.8], [193.0, 124.8], [193.0, 134.6], [186.4, 134.6]]}
pathsP = []
for P in D["paths"]:
    if not grade.on_ground(P) or P["src"] == "INF" or not any(inb(q) for q in P["pts"]): continue
    pts = [q[:3] for q in P["pts"] if BOX[0] - 6 <= q[0] <= BOX[1] + 6 and BOX[2] - 6 <= q[1] <= BOX[3] + 6]
    if len(pts) >= 2: pathsP.append((P, np.asarray(pts, float)))
# 관통 길의 건물 밖 토막(문 → 골목)은 땅 위 길
from matplotlib.path import Path as _P
for P in D["paths"]:
    if P["kind"] != "through" or P["id"] not in {b["id"] for b in D["buildings"]} or not any(inb(q) for q in P["pts"]): continue
    poly = next(b["poly"] for b in D["buildings"] if b["id"] == P["id"]); pp = _P(poly)
    Q = np.asarray([q[:3] for q in P["pts"]], float)
    dense = np.vstack([Q[i] + (Q[i + 1] - Q[i]) * t for i in range(len(Q) - 1) for t in np.linspace(0, 1, 30, endpoint=False)] + [Q[-1:]])
    out = ~pp.contains_points(dense[:, :2])
    runs, cur = [], []
    for q, o in zip(dense, out):
        if o: cur.append(q)
        elif cur: runs.append(cur); cur = []
    if cur: runs.append(cur)
    for j, r in enumerate(runs):
        if len(r) >= 3: pathsP.append((dict(P, id=f"{P['id']}_out{j}", kind="lane"), np.asarray(r[::3] + [r[-1]], float)))
stairs = [(P["id"], pts, P["w"]) for P, pts in pathsP if P["kind"] == "stair"]
lanes = [(P["id"], pts, P["w"]) for P, pts in pathsP if P["kind"] != "stair"]
landings, newst = sockets.stair_landings(stairs, lanes)
bld_ids = {b["id"] for b in D["buildings"] if b["play"] and b["src"] == "BLD" and inb(cen(POLY.get(b["id"], b["poly"])))}
import entrances
# 현관·진입로를 땅 층에서 확정(사용자 12-12 12:24): 겹친 집 다듬기 → 현관 벽 고르기 → 진입로(평평/계단)
H0 = [dict(id=b["id"], poly=POLY.get(b["id"], b["poly"]), z=b["pad"]["z"]) for b in D["buildings"]
      if b["play"] and b["src"] != "BLD" and b.get("pad") and b["pad"]["type"] != "F" and inb(cen(POLY.get(b["id"], b["poly"])))]
OBST = json.loads(os.environ.get("LAND_OBST", "{}"))       # 2바퀴: 1바퀴에서 거절된 집이 비켜야 할 것
HFIX, fixlog = entrances.fix_overlaps(H0, OBST)
HPOLY = {h["id"]: h["poly"] for h in HFIX}
walks = [(P["id"], np.asarray(newst.get(P["id"], pts), float), P["w"]) for P, pts in pathsP]
walks += [(P["id"], np.asarray([q[:3] for q in P["pts"]], float), P["w"]) for P in D["paths"] if P["src"] == "INF" and any(inb(q) for q in P["pts"])]
FE = {b["id"]: b["pad"].get("front_edge", 0) for b in D["buildings"] if b.get("pad")}
hdoors, happr, entlog = entrances.plan(HFIX, walks, FE)
doors = hdoors + sockets.through_doors(D, bld_ids)
dpads = sockets.door_pads(doors)
# 문이 계단 띠 위에 붙으면 계단에 문 높이 층계참을 끼움
stairpads = []
for dp in dpads:
    c = np.mean(dp["poly"], 0)
    for sid, P0, w in stairs:
        P = newst[sid]; r, z, q = sockets._dist_line(np.r_[c, 0], P)
        if r > w / 2 + 0.9 or abs(z - dp["z"]) < 0.05: continue
        d = P[-1, :2] - P[0, :2]; L = np.linalg.norm(d); d = d / L
        t = float((q - P[0, :2]) @ d)
        if t < 1.0 or t > L - 1.0: continue
        z = dp["z"]
        P2 = np.vstack([P[0], np.r_[P[0, :2] + d * (t - 0.6), z], np.r_[P[0, :2] + d * (t + 0.6), z], P[-1]])
        newst[sid] = P2
        stairpads.append(dict(id=f"stairpad:{sid}@{dp['door']['bld']}", stair=sid, z=z))
pathkinds = tuple({q["kind"] for q in D["paths"]}) + ("landing", "doorpad", "approach")
pilot = []
for l in landings:
    pilot.append(Op(l["id"], "landing", poly=l["poly"], z=l["z"], max_band=2.0, owner="1층(이음판)", note=f"{l['stair']}→{l['lane']}"))
for dp in dpads:
    pilot.append(Op(dp["id"], "doorpad", poly=dp["poly"], z=dp["z"], max_band=1.5, owner="1층(문 앞 판)", note=dp["door"]["kind"],
                    yield_to=("landing", "doorpad"), yield_dz=0.3, yield_frac=0.0))
for P, pts in pathsP:
    line = newst.get(P["id"], pts)
    pilot.append(Op(f"path:{P['id']}", P["kind"], line=np.asarray(line, float), hw=P["w"] / 2 + 0.15, max_band=2.5, owner="2층(시험)",
                    yield_to=pathkinds, yield_dz=0.5 if P["kind"] == "stair" else (0.8 if "_out" in P["id"] else 0.3), yield_frac=0.0, note=P.get("name") or ""))
# 진입로(entrances.plan): 문 앞 판 → 길 가장자리, 평평 또는 바깥 계단
for j, ap in enumerate(happr):
    pilot.append(Op(f"appr:{ap['bld']}" + ("+" if ap.get("sub") else ""), "approach", line=np.asarray(ap["line"], float), hw=ap["w"] / 2, max_band=1.5, owner="1층(진입로)",
                    yield_to=pathkinds + ("approach",), yield_dz=0.5, yield_frac=0.0, note=ap["kind"]))
for b in D["buildings"]:
    poly = POLY.get(b["id"], b["poly"])
    if not b["play"] or not inb(cen(poly)): continue
    if b["src"] == "BLD":
        pilot.append(Op(f"bld:{b['id']}", "building", poly=poly, z=b["z0"], edges="wall", owner="5층(시험)", note=b.get("name") or "",
                        yield_to=pathkinds, yield_frac=0.1))
        continue
    pd = b.get("pad")
    if not pd or pd["type"] == "F" or b["id"] not in HPOLY: continue
    poly = HPOLY[b["id"]]
    pilot.append(Op(f"house:{b['id']}", "house", poly=grade._expand(poly, 0.6), z=pd["z"], max_band=3.0, owner="5층(시험)",
                    yield_to=pathkinds, note=f"유형 {pd['type']}"))

def run(ops):
    L = natural.build(grade._bbox(D["boundary"]))
    EW.apply(L, ops); return L
L = run(big_ops.ops() + pilot)
PASS = int(os.environ.get("LAND_PASS", "1"))
if PASS < 5 and any(rj["id"].startswith("house:") for rj in L.rejected):
    from shapely.geometry import LineString
    ob = {k: list(v) for k, v in OBST.items()}
    allops = {o.id: o for o in L.ops}
    for rj in L.rejected:
        if not rj["id"].startswith("house:"): continue
        hid = rj["id"].split(":")[1]
        names = [x.strip() for x in rj["why"].split(":", 1)[1].rsplit("(", 1)[0].split(",")]
        polys = []
        for nm_ in names:
            o = allops.get(nm_)
            if o is None or o.kind == "house" or nm_.startswith(("path:", "land:")): continue   # 길·이음판엔 이미 비켜 줌
            owner_h = nm_.split(":")[1].rstrip("+") if nm_.startswith(("appr:", "door:")) else None
            if owner_h and owner_h != hid and owner_h.startswith("P") and not hid.startswith("P"):
                # 큰 집(H)이 골목 속 작은 집(P)의 문·진입로에 밀림 → 작은 집 쪽이 비킴
                ob.setdefault(owner_h, []).append(np.asarray(next(o_.poly for o_ in L.ops if o_.id == rj["id"]), float).tolist()); continue
            if o.poly is not None: polys.append(np.asarray(o.poly, float).tolist())
            else:
                g = LineString(np.asarray(o.line, float)[:, :2]).buffer(o.hw, cap_style=2)
                polys.append(np.asarray(g.exterior.coords)[:-1].tolist())
        if polys: ob[hid] = ob.get(hid, []) + polys
    if ob:
        import subprocess
        env = dict(os.environ, LAND_OBST=json.dumps(ob), LAND_PASS=str(PASS + 1))
        print(f"[1c] {PASS}바퀴: 거절된 집 {len(ob)}채 다시 다듬음", flush=True)
        sys.exit(subprocess.call([sys.executable, __file__, OUT], env=env))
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
res["넣은 건"] = collections.Counter(o.kind if o.kind in ("house", "building", "landing", "doorpad") else "path" for o in pilot)
res["문 자리표"] = collections.Counter(d["kind"] for d in doors)
res["현관 잇는 법"] = collections.Counter(d.get("how") for d in doors if d["kind"] == "玄関")
res["집 부지 다듬기"] = fixlog
res["현관 못 정함"] = entlog
res["계단 층계참(문 높이)"] = [s_["id"] for s_ in stairpads]
# 문 앞 판 잇기 검사: 판 둘레 1칸에 길·이음판이 높이 0.25 m 안으로 붙어 있나
kind_of = np.array([o.kind for o in L.ops] + ["-"])
PATHK = set(q["kind"] for q in D["paths"]) | {"landing", "approach"}
conn = collections.Counter(); bad = []
for k, op in enumerate(L.ops):
    if op.kind != "doorpad": continue
    m = L.owner == k
    if not m.any(): bad.append((op.id, "판 못 놓음")); conn["못 놓음"] += 1; continue
    ring = ndimage.binary_dilation(m, iterations=2) & ~m & (L.owner >= 0)
    ks = L.owner[ring]; zz = L.zop[ring]
    ok_path = any(kind_of[x] in PATHK and abs(z_ - op.z) <= 0.35 for x, z_ in zip(ks, zz))
    ok_yard = any(kind_of[x] in ("house", "doorpad") and L.ops[x].id.split(":")[1] == op.id.split(":")[1] and abs(z_ - op.z) <= 0.25
                  for x, z_ in zip(ks, zz))
    if not ok_path:                                   # 샛길(INF)은 땅을 안 깎고 땅 위를 따라감 → 판 근처를 지나고 높이가 맞으면 닿음
        c_ = np.mean(op.poly, 0)
        for P in D["paths"]:
            if P["src"] != "INF": continue
            r_, z_, _ = sockets._dist_line(np.r_[c_, 0], np.asarray([q[:3] for q in P["pts"]], float))
            if r_ <= 1.6 and abs(z_ - op.z) <= 0.4: ok_path = True; break
    if ok_path: conn[op.note + " 길에 닿음"] += 1
    elif ok_yard:
        conn[op.note + " 제 단(마당)으로 나감"] += 1
        if op.note == "玄関": bad.append((op.id, "玄関이 제 단으로만"))
    else: conn[op.note + " 아무 데도 안 닿음"] += 1; bad.append((op.id, "닿는 데 없음(계단·쪽길 필요)"))
res["문 앞 판 잇기"] = conn
res["문 앞 판 문제"] = bad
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
    if op.kind == "landing": col[(L.owner == k)] = (0.15, 0.3, 0.75, 0.95)
    if op.kind == "doorpad": col[(L.owner == k)] = (1.0, 0.75, 0.0, 1.0) if op.note == "玄関" else ((0.0, 0.7, 0.3, 1.0) if op.note == "勝手口" else (0.6, 0.0, 0.8, 1.0))
col[L.walls] = (0.85, 0.1, 0.1, 1.0)
ax.imshow(col, origin="lower", extent=ext, interpolation="nearest")
cs = ax.contour(L.GX, L.GY, L.H, levels=np.arange(0, 40, 1), colors="k", linewidths=0.25, alpha=0.5)
for r in L.rills: ax.plot(r["pts"][:, 0], r["pts"][:, 1], color="#1e88e5", lw=1.4)
for rj in L.rejected:
    k = next(i for i, o in enumerate(L.ops) if o.id == rj["id"]); op = L.ops[k]
    P = np.asarray(op.poly if op.poly is not None else op.line, float)
    ax.plot(P[:, 0], P[:, 1], color="#ff00aa", lw=2.2)
for nm_, bad_ in bad:
    k = next(i for i, o in enumerate(L.ops) if o.id == nm_); c_ = np.mean(L.ops[k].poly, 0); ax.plot(*c_, "X", color="k", ms=9)
setup(ax, "새 땅: 회청 길 · 파랑 계단 이음판 · 노랑 玄関 · 초록 勝手口 · 자주 관통 문\n살구 집 단 · 보라 건물 · 빨강 옹벽 · 분홍 거절 · 검은 X 문이 길에 못 닿음")
ax = axs[2]
ax.imshow(s1, origin="lower", extent=ext, cmap=cm, norm=nm, interpolation="nearest")
ax.contour(L.GX, L.GY, L.H, levels=np.arange(0, 40, 1), colors="k", linewidths=0.25, alpha=0.5)
setup(ax, "새 땅(비탈 색) — 빨강은 옹벽 자리여야 함")
fig.tight_layout(); fig.savefig(f"{OUT}/1c_pilot.png")
# 폰용: 가운데 그림만 크게
ex = axs[1].get_window_extent().transformed(fig.dpi_scale_trans.inverted()).expanded(1.02, 1.1)
fig.savefig(f"{OUT}/1c_doors.png", bbox_inches=ex, dpi=170); plt.close(fig)
print("ok", OUT)
