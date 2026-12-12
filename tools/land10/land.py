"""땅 층 짓기: 자연 땅(1-A) + 큰 판(1-B) + 길 띠·계단 이음판·문 앞 판·진입로·집 단(1-C).
규칙 = RULES.md(번호), 손으로 정한 예외 = overrides.json. 매번 처음부터 다시 지음(땜질 없음).
python3 land.py [그림폴더] [--box x0,x1,y0,y1 | --all] [--prev 지난번.json]
지난번 결과(snapshot)와 달라진 것을 changes.json 으로 뽑음."""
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
import argparse
ap_ = argparse.ArgumentParser(); ap_.add_argument("out", nargs="?", default="/tmp/land1c")
ap_.add_argument("--box", default="150,200,105,180"); ap_.add_argument("--all", action="store_true"); ap_.add_argument("--prev", default=""); ap_.add_argument("--vector", action="store_true")
ARGS = ap_.parse_args()
OUT = ARGS.out; os.makedirs(OUT, exist_ok=True)
D = json.load(open(os.path.join(HERE, "../../docs/design/v10/world_v10.json")))
B = np.asarray(D["boundary"], float)
BOX = (float(B[:, 0].min()), float(B[:, 0].max()), float(B[:, 1].min()), float(B[:, 1].max())) if ARGS.all else tuple(float(v) for v in ARGS.box.split(","))
OV = json.load(open(os.path.join(HERE, "overrides.json")))
inb = lambda p: BOX[0] <= p[0] <= BOX[1] and BOX[2] <= p[1] <= BOX[3]
cen = lambda P: np.mean(np.asarray(P, float), 0)

import sockets
POLY = {k: v["poly"] for k, v in OV["plots"].items()}        # 손으로 고친 부지(overrides.json)
DROP = set(OV.get("drop_houses", {}))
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
PLAN = json.load(open(os.environ["LAND_PLAN"])) if os.environ.get("LAND_PLAN") else None   # shelves.py: 집 다시 앉힌 안(집 + 단 위 통로·같이 쓰는 계단)
if PLAN:
    for q in PLAN["paths"]: pathsP.append((dict(id=q["id"], kind=q["kind"], w=q["w"], src="PLAN", name=q.get("note", "")), np.asarray(q["pts"], float)))
stairs = [(P["id"], pts, P["w"]) for P, pts in pathsP if P["kind"] == "stair"]
lanes = [(P["id"], pts, P["w"]) for P, pts in pathsP if P["kind"] != "stair"]
landings, newst = sockets.stair_landings(stairs, lanes)
bld_ids = {b["id"] for b in D["buildings"] if b["play"] and b["src"] == "BLD" and inb(cen(POLY.get(b["id"], b["poly"])))}
import entrances
# 현관·진입로를 땅 층에서 확정(사용자 12-12 12:24): 겹친 집 다듬기 → 현관 벽 고르기 → 진입로(평평/계단)
H0 = [dict(id=b["id"], poly=POLY.get(b["id"], b["poly"]), z=b["pad"]["z"]) for b in D["buildings"]
      if b["play"] and b["src"] != "BLD" and b.get("pad") and b["id"] not in DROP and b["pad"]["type"] != "F" and inb(cen(POLY.get(b["id"], b["poly"])))]
if PLAN: H0 = [dict(id=h["id"], poly=h["poly"], z=h["z"]) for h in PLAN["houses"]]
OBST = json.loads(os.environ.get("LAND_OBST", "{}"))       # 2바퀴: 1바퀴에서 거절된 집이 비켜야 할 것
HFIX, fixlog = entrances.fix_overlaps(H0, OBST)
# 계단식 단 묶기: 같은 줄 이웃 집 단 → 한 단(옹벽 한 줄). 길 띠는 건너지 않음
from shapely.geometry import LineString as _LS
_roads = [_LS(np.asarray(pts, float)[:, :2]).buffer(P["w"] / 2 + 0.15, cap_style=2) for P, pts in pathsP]
TERR = entrances.terraces(HFIX, _roads) if not os.environ.get("LAND_NO_TERRACE") else [dict(id=h["id"], members=[h["id"]], poly=None, z=h["z"]) for h in HFIX]
TERR_OF = {m: t for t in TERR for m in t["members"]}
HPOLY = {h["id"]: h["poly"] for h in HFIX}
walks = [(P["id"], np.asarray(newst.get(P["id"], pts), float), P["w"]) for P, pts in pathsP]
walks += [(P["id"], np.asarray([q[:3] for q in P["pts"]], float), P["w"]) for P in D["paths"] if P["src"] == "INF" and any(inb(q) for q in P["pts"])]
FE = {b["id"]: b["pad"].get("front_edge", 0) for b in D["buildings"] if b.get("pad")}
hdoors, happr, entlog = entrances.plan(HFIX, walks, FE)
doors = hdoors + sockets.through_doors(D, bld_ids)
for od in OV.get("doors", []):                                   # 손으로 정한 문: 같은 집·종류 줄을 갈아 끼움(문 앞 판·진입로는 자동 대신 이 문 기준)
    doors = [d for d in doors if not (d["bld"] == od["bld"] and d["kind"] == od["kind"])] + [dict(od, w=sockets.DOOR_W[od["kind"]], d=sockets.DOOR_D[od["kind"]], manual=1)]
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
# R1 놓는 순서(2026-12-12 마을 전체 첫 판 뒤 바꿈): 이음판 → 玄関류 문 앞 판 → 길 → 관통 건물 → 큰 판(길·건물에 비켜 줌)
#    → 진입로 → 勝手口 판(무엇에든 비켜 잘림) → 집 단
OVER = set(OV.get("no_ground", {}))                               # 땅에 안 닿는 건물(橋上駅舎 등)
G_land, G_door, G_path, G_bld, G_appr, G_back, G_house = [], [], [], [], [], [], []
for l in landings:
    G_land.append(Op(l["id"], "landing", poly=l["poly"], z=l["z"], max_band=2.0, owner="1층(이음판)", note=f"{l['stair']}→{l['lane']}"))
for dp in dpads:
    back = dp["door"]["kind"] == "勝手口"
    (G_back if back else G_door).append(Op(dp["id"], "doorpad", poly=dp["poly"], z=dp["z"], max_band=1.5, owner="1층(문 앞 판)", note=dp["door"]["kind"],
                    yield_to=(pathkinds + ("building", "house", "school", "shrine", "rail", "plaza")) if back else ("landing", "doorpad"),
                    yield_dz=0.3, yield_frac=0.6 if back else 0.0))
for P, pts in pathsP:
    line = newst.get(P["id"], pts)
    G_path.append(Op(f"path:{P['id']}", P["kind"], line=np.asarray(line, float), hw=P["w"] / 2 + 0.15, max_band=2.5, owner="2층(시험)",
                    yield_to=pathkinds, yield_dz=0.5 if P["kind"] in ("stair", "lane") else (0.8 if "_out" in P["id"] else 0.35), yield_frac=0.0, note=P.get("name") or ""))
# 진입로(entrances.plan): 문 앞 판 → 길 가장자리, 평평 또는 바깥 계단. 계단 위 끝 이음(+)은 제 계단과 높이가 달라도 됨
for j, ap in enumerate(happr):
    G_appr.append(Op(f"appr:{ap['bld']}" + ("+" if ap.get("sub") else ""), "approach", line=np.asarray(ap["line"], float), hw=ap["w"] / 2, max_band=1.5, owner="1층(진입로)",
                    yield_to=pathkinds + ("approach",), yield_dz=3.0 if ap.get("sub") else 0.5, yield_frac=0.0, note=ap["kind"]))
for b in D["buildings"]:
    poly = POLY.get(b["id"], b["poly"])
    if not b["play"] or not inb(cen(poly)) or b["id"] in OVER: continue
    if b["src"] == "BLD":
        G_bld.append(Op(f"bld:{b['id']}", "building", poly=poly, z=b["z0"], edges="wall", owner="5층(시험)", note=b.get("name") or "",
                        yield_to=pathkinds, yield_frac=0.1))
        continue
    pd = b.get("pad")
    if not pd or pd["type"] == "F" or b["id"] not in HPOLY: continue
    t_ = TERR_OF[b["id"]]
    if len(t_["members"]) > 1:
        if t_["members"][0] != b["id"]: continue
        G_house.append(Op(f"house:{t_['id']}", "house", poly=t_["poly"], z=t_["z"], max_band=3.0, owner="5층(시험)",
                          yield_to=pathkinds, yield_frac=0.15, note=f"계단식 단 {len(t_['members'])}채"))
        continue
    poly = HPOLY[b["id"]]
    G_house.append(Op(f"house:{b['id']}", "house", poly=grade._expand(poly, 0.6), z=t_["z"], max_band=3.0, owner="5층(시험)",
                    yield_to=pathkinds, note=f"유형 {pd['type']}"))
if PLAN:                                                          # 새 집: world 에 없으니 HFIX 로 직접
    _done = set()
    for h in HFIX:
        t_ = TERR_OF[h["id"]]
        if t_["id"] in _done: continue
        _done.add(t_["id"])
        if len(t_["members"]) > 1:
            G_house.append(Op(f"house:{t_['id']}", "house", poly=t_["poly"], z=t_["z"], max_band=3.0, owner="5층(시험)", yield_to=pathkinds, yield_frac=0.15, note=f"계단식 단 {len(t_['members'])}채"))
        else:
            G_house.append(Op(f"house:{h['id']}", "house", poly=grade._expand(h["poly"], 0.6), z=t_["z"], max_band=3.0, owner="5층(시험)", yield_to=pathkinds, note="새 자리"))
G_big = big_ops.ops()
for o in G_big:                                                   # 큰 판은 길·건물 자리를 비워 줌(넓이 절반까지)
    o.yield_to, o.yield_dz, o.yield_frac = pathkinds + ("building",), 0.35, 0.5
pilot = G_land + G_door + G_path + G_bld + G_appr + G_back + G_house
import reserve
G_res, reslog = reserve.ops(D, inb)
ALL = G_res + G_land + G_door + G_path + G_bld + G_big + G_appr + G_back + G_house

if os.environ.get("LAND_DUMP_BASE"):                              # shelves.py 용 바탕: 길·건물·큰 판·자리 잡기만
    L = natural.build(grade._bbox(D["boundary"])); EW.apply(L, G_res + G_land + G_path + G_bld + G_big)
    np.savez_compressed(os.environ["LAND_DUMP_BASE"], H=L.H, Hn=L.Hnat, occ=(L.owner >= 0) | L.walls, lab=L.label, x0=L.x0, y0=L.y0, S=EW.S)
    print("base", os.environ["LAND_DUMP_BASE"]); sys.exit(0)
def run(ops):
    L = natural.build(grade._bbox(D["boundary"]))
    EW.apply(L, ops); return L
L = run(ALL)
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
        if polys:
            for hm in hid.split("+"): ob[hm] = ob.get(hm, []) + polys
    if ob:
        import subprocess
        env = dict(os.environ, LAND_OBST=json.dumps(ob), LAND_PASS=str(PASS + 1))
        print(f"[1c] {PASS}바퀴: 거절된 집 {len(ob)}채 다시 다듬음", flush=True)
        sys.exit(subprocess.call([sys.executable, __file__] + sys.argv[1:], env=env))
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
res["계단식 단"] = dict(단=len(TERR), 묶인_단=sum(1 for t in TERR if len(t["members"]) > 1), 묶인_집=sum(len(t["members"]) for t in TERR if len(t["members"]) > 1))
res["현관 못 정함"] = entlog
res["땅 자리 잡기"] = reslog
res["계단 층계참(문 높이)"] = [s_["id"] for s_ in stairpads]
# 문 앞 판 잇기 검사: 판 둘레 1칸에 길·이음판이 높이 0.25 m 안으로 붙어 있나
kind_of = np.array([o.kind for o in L.ops] + ["-"])
PATHK = set(q["kind"] for q in D["paths"]) | {"landing", "approach"}
conn = collections.Counter(); bad = []
for k, op in enumerate(L.ops):
    if op.kind != "doorpad": continue
    m = L.owner == k
    if not m.any():
        if op.note == "勝手口": conn["勝手口 뺌(문 앞이 바로 높이 다른 길)"] += 1
        else: bad.append((op.id, "판 못 놓음")); conn["못 놓음"] += 1
        continue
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
res["확인 필요(굴 위 집 등)"] = L.keep_warns
res["비켜 줌(만나는 자리 규칙)"] = L.yielded
res["평평(<5°) %: 자연 / 지금 게임 / 새 땅"] = [round(float((s < 5)[box].mean() * 100), 1) for s in (s_nat, s_now, s1)]
res["45° 넘는 칸 %: 지금 게임 / 새 땅(이름 없는 것)"] = [round(float((s_now > 45)[box].mean() * 100), 1), round(float(((s1 > 45) & ~near_wall)[box].mean() * 100), 2)]
res["0.3 m 넘게 바뀐 땅 %: 지금 게임 / 새 땅"] = [round(float((np.abs(G.H - L.Hnat) > 0.3)[box].mean() * 100), 1), round(float((np.abs(L.H - L.Hnat) > 0.3)[box].mean() * 100), 1)]
kind_cell = np.where(L.owner >= 0, L.owner, len(L.ops))
fl = (s1 < 5) & box
cnt = collections.Counter()
for k_, n_ in zip(*np.unique(kind_cell[fl], return_counts=True)):
    nm_ = "자연·法面" if k_ == len(L.ops) else (L.ops[k_].id if L.ops[k_].kind in ("school", "shrine", "rail", "plaza") else L.ops[k_].kind)
    cnt[nm_] += int(n_)
tot_ = int(box.sum())
res["평평 칸 나눔 %(전체 대비)"] = {k_: round(v_ / tot_ * 100, 1) for k_, v_ in cnt.most_common()}
res["옹벽 줄 m(시범 구역)"] = round(float((L.walls & box).sum() * EW.S), 1)
warn = []
for k, op in enumerate(L.ops):
    if op.kind != "house": continue
    m = L.owner == k
    if not m.any(): continue
    dz = float(op.z - np.median(L.Hnat[m]))
    if abs(dz) > 3.2: warn.append((op.id, round(dz, 1)))
res["단 높이가 자연 땅에서 3.2 m 넘게 벗어난 집(묻힘 −/뜸 +)"] = warn
# 지난번과 달라진 것: 건마다 (종류, 높이, 칸 수), 문마다 자리
snap = {"ops": {}, "doors": {}}
for k, op in enumerate(L.ops):
    if op.owner.startswith(("1-B",)) and not ARGS.all: pass
    snap["ops"][op.id] = [op.kind, round(float(op.z), 2) if op.z is not None else None, int((L.owner == k).sum())]
for d in doors: snap["doors"][f"{d['bld']}:{d['kind']}"] = [round(d["p"][0], 1), round(d["p"][1], 1), round(d["z"], 2), d.get("how")]
json.dump(snap, open(f"{OUT}/snapshot.json", "w"), ensure_ascii=False)
# 길 가지 그림(access.py)용: 집·문·진입로·길 선
_placed = {op.id for k_, op in enumerate(L.ops) if (L.owner == k_).any()}
json.dump(dict(box=BOX, houses=[dict(id=h["id"], poly=np.asarray(h["poly"], float).round(2).tolist(), z=float(TERR_OF[h["id"]]["z"]), terr=TERR_OF[h["id"]]["id"]) for h in HFIX],
               doors=[dict(bld=d["bld"], kind=d["kind"], p=[float(v) for v in d["p"][:2]], z=float(d["z"]), how=d.get("how"), face=[float(v) for v in d["face"]]) for d in doors],
               appr=[dict(bld=a["bld"], kind=a["kind"], line=np.asarray(a["line"], float).round(2).tolist(), w=a["w"], sub=a.get("sub", 0),
                          placed=(f"appr:{a['bld']}" + ("+" if a.get("sub") else "")) in _placed) for a in happr],
               paths=[dict(id=P["id"], kind=P["kind"], w=P["w"], line=np.asarray(newst.get(P["id"], pts), float).round(2).tolist()) for P, pts in pathsP]),
          open(f"{OUT}/access.json", "w"), ensure_ascii=False)
if ARGS.prev and os.path.exists(ARGS.prev):
    old = json.load(open(ARGS.prev)); ch = []
    for sec in ("ops", "doors"):
        for kk in sorted(set(old[sec]) | set(snap[sec])):
            a_, b_ = old[sec].get(kk), snap[sec].get(kk)
            if a_ is None: ch.append(f"+ {kk} {b_}")
            elif b_ is None: ch.append(f"- {kk} {a_}")
            elif sec == "ops" and (a_[1] != b_[1] or abs(a_[2] - b_[2]) > max(4, 0.1 * a_[2])): ch.append(f"~ {kk} {a_} → {b_}")
            elif sec == "doors" and a_ != b_: ch.append(f"~ {kk} {a_} → {b_}")
    res["지난번과 달라진 것"] = ch
    json.dump(ch, open(f"{OUT}/changes.json", "w"), ensure_ascii=False, indent=0)
print(json.dumps(res, ensure_ascii=False, indent=1, default=str))
json.dump(res, open(f"{OUT}/check.json", "w"), ensure_ascii=False, indent=1, default=str)
# 3D 보기용(render3d.py): 상자 안 높이·칸 종류·집/건물 다각형
_ix = (L.xs >= BOX[0] - 2) & (L.xs <= BOX[1] + 2); _iy = (L.ys >= BOX[2] - 2) & (L.ys <= BOX[3] + 2)
KC = {"자연": 0, "法面": 1, "옹벽": 2, "길": 3, "계단": 4, "이음판": 5, "玄関": 6, "勝手口": 7, "집": 8, "건물": 9, "큰 판": 10, "진입로": 11}
kc = np.zeros(L.H.shape, np.int8)
kc[(L.label == EW.CUT) | (L.label == EW.FILL) | (L.label == EW.BERM)] = 1
for k_, op in enumerate(L.ops):
    m_ = L.owner == k_
    if not m_.any(): continue
    c_ = {"landing": 5, "house": 8, "building": 9, "approach": 11}.get(op.kind)
    if op.kind == "doorpad": c_ = 7 if op.note == "勝手口" else 6
    if c_ is None: c_ = 4 if op.kind in ("stair", "sando") else (10 if op.kind in ("school", "shrine", "rail", "plaza") else 3)
    kc[m_] = c_
kc[L.walls] = 2
solids = []
for op in L.ops:
    if op.kind in ("house", "building") and op.poly is not None and (L.owner == L.ops.index(op)).any():
        P_ = np.asarray(op.poly, float)
        if op.kind == "house": P_ = np.asarray(grade._expand(P_.tolist(), -0.6), float)
        solids.append(dict(id=op.id, kind=op.kind, poly=P_.round(2).tolist(), z=float(op.z)))
np.savez_compressed(f"{OUT}/view3d.npz", H=L.H[np.ix_(_iy, _ix)].astype(np.float32), Hn=L.Hnat[np.ix_(_iy, _ix)].astype(np.float32),
                    K=kc[np.ix_(_iy, _ix)], x0=L.xs[_ix][0], y0=L.ys[_iy][0], S=EW.S)
json.dump(dict(solids=solids, doors=[dict(d, p=list(map(float, d["p"])), face=list(map(float, d["face"]))) for d in doors]),
          open(f"{OUT}/view3d.json", "w"), ensure_ascii=False, default=float)
if ARGS.vector:                                                  # 가장자리 = 정확한 선(vector.py)
    import vector, time as _t
    _t0 = _t.time(); VM = vector.build(L, BOX)
    def _kc(op):
        if op is None: return None
        if op.kind == "doorpad": return 7 if op.note == "勝手口" else 6
        c_ = {"landing": 5, "house": 8, "building": 9, "approach": 11}.get(op.kind)
        if c_ is None: c_ = 4 if op.kind in ("stair", "sando") else (10 if op.kind in ("school", "shrine", "rail", "plaza") else 3)
        return c_
    tc = []
    for t_, op in enumerate(VM["ops"]):
        c_ = _kc(op)
        if c_ is None:
            cx_, cy_ = VM["tri"][t_, :, :2].mean(0); lb = VM["label_at"](cx_, cy_)
            c_ = 1 if lb in (EW.CUT, EW.FILL, EW.BERM) else 0
        tc.append(c_)
    json.dump(dict(tri=VM["tri"].round(3).reshape(-1).tolist(), tc=tc, walls=np.asarray(VM["wall_quads"]).round(3).reshape(-1).tolist(), seams=np.asarray(VM["seam_quads"]).round(3).reshape(-1).tolist(),
                   runs=VM["wall_runs"]), open(f"{OUT}/mesh.json", "w"))
    lens = sorted((sum(np.hypot(*np.diff(np.asarray(r)[:, :2], axis=0).T)) for r in VM["wall_runs"]), reverse=True)
    # 문·계단 구멍(2 m 안)으로 끊긴 토막은 한 줄(구멍 있는 옹벽)로 셈 — 눈에는 문 달린 한 담
    R_ = [np.asarray(r)[:, :2] for r in VM["wall_runs"]]; par_ = list(range(len(R_)))
    def _f(i):
        while par_[i] != i: par_[i] = par_[par_[i]]; i = par_[i]
        return i
    for i in range(len(R_)):
        for j in range(i + 1, len(R_)):
            dmin = min(np.hypot(*(p - q)) for p in (R_[i][0], R_[i][-1]) for q in (R_[j][0], R_[j][-1]))
            if dmin <= 2.0: par_[_f(i)] = _f(j)
    grp_ = collections.defaultdict(float)
    for i, r in enumerate(R_): grp_[_f(i)] += float(np.hypot(*np.diff(r, axis=0).T).sum())
    res["옹벽 줄(문·계단 구멍 2 m 안은 한 줄)"] = dict(줄=len(grp_), 줄_3m_안=sum(1 for v in grp_.values() if v < 3), 줄_평균_m=round(float(np.mean(list(grp_.values()))), 1))
    res["선으로: 삼각형·옹벽 줄"] = dict(삼각형=len(tc), 옹벽_줄_개수=len(lens), 옹벽_m=round(float(sum(lens)), 1),
                                    옹벽_3m_미만_줄=int(sum(1 for x in lens if x < 3)), 걸린_초=round(_t.time() - _t0, 1))
    _sh = collections.Counter(); _all = collections.Counter()
    for mt in VM["meta"]:
        _all[mt["sides"]] += 1
        if mt["L"] < 3: _sh[mt["sides"] + (" (1 m 안)" if mt["L"] < 1 else "")] += 1
    res["옹벽 줄: 양쪽 종류별(전체)"] = dict(_all.most_common()); res["짧은 옹벽(3 m 안): 양쪽 종류별"] = dict(_sh.most_common())
    json.dump(VM["meta"], open(f"{OUT}/wall_runs.json", "w"), ensure_ascii=False)
    json.dump(res, open(f"{OUT}/check.json", "w"), ensure_ascii=False, indent=1, default=str)
    print(res["선으로: 삼각형·옹벽 줄"])
# ---- 그림: 지금 게임 땅 / 새 땅(이름표) / 새 땅 비탈
x0, x1, y0, y1 = BOX
ext = [L.xs[0], L.xs[-1], L.ys[0], L.ys[-1]]
ls = LightSource(azdeg=315, altdeg=58)
cm = ListedColormap(["#7fbf6a", "#e9d98a", "#e0a050", "#c0392b"]); nm = BoundaryNorm([0, 5, 30, 45, 90], 4)
_asp = (x1 - x0) / (y1 - y0); fig, axs = plt.subplots(1, 3, figsize=(3 * 8.6 * _asp + 0.6, 9.2), dpi=110)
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
fig.tight_layout(); fig.savefig(f"{OUT}/compare.png")
# 폰용: 가운데 그림만 크게
ex = axs[1].get_window_extent().transformed(fig.dpi_scale_trans.inverted()).expanded(1.02, 1.1)
fig.savefig(f"{OUT}/doors.png", bbox_inches=ex, dpi=170); plt.close(fig)
print("ok", OUT)
