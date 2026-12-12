"""2층(길·계단): 1층(실측 길 면·물길·집 자리·집 바닥 높이) 위에, 문 가는 길·사잇길·이야기 건물 바깥 계단·복도를 놓기 담당을 거쳐 놓음.
순서(R1 을 v11 에 맞춤): 1층 → 문(큰 집부터, P9 후보마다 놓기 담당 검사) → 문 못 단 집만 사잇길 → 그 집들 문 다시 → 이야기 건물 바깥 계단·복도.
뒤 조각은 앞 조각을 바꾸지 않음. 거절된 건 거절 목록(rejected)에 이유와 함께 — 0 이 되거나 까닭이 적힐 때까지가 이 층의 일.
python3 access.py data/ pads_z.json OUT/access.json OUT/lanes_l2.json
"""
import os, sys, json, math, copy
import numpy as np
from shapely.geometry import Polygon, LineString, Point
from shapely.ops import unary_union, nearest_points
from shapely.strtree import STRtree

HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from dem import Ground
from ledger import Ledger, Piece, HEAD, zrange_flat, zrange_solid
from layers_common import add_real_plane, add_channel, add_house_sites, P_, parts
import pads as PADS
import sidepaths as SIDE
import story_bld


def r2(a): return [round(float(a[0]), 3), round(float(a[1]), 3)]


def main():
    D, PZ, OUT, OUTL = sys.argv[1:5]
    rd = lambda f: json.load(open(os.path.join(D, f)))
    LJ = rd("lanes.json"); CH = rd("channel_v11.json"); HJ = rd("houses.json"); R = json.load(open(PZ))
    GR = Ground(os.path.join(D, "base.json"))
    gz_s = lambda x, y: GR.z(x, y, smooth=True); gz = lambda x, y: GR.z(x, y, smooth=False)
    LJ["lane"] = [p for p in LJ["lane"] if p.get("kind") != "side"]        # 1층 = 실측 골목만
    L = Ledger(ground=gz)
    add_real_plane(L, LJ, gz_s, D=D)
    add_channel(L, CH)
    H = R["houses"]
    add_house_sites(L, H)
    n1 = len(L.pieces); rej1 = len(L.rejected)

    # ── 문(P9): 큰 집부터. 후보마다 놓기 담당에 물어보고, 고른 조각은 바로 놓음(다음 집이 봄) ──
    shed = {s["id"]: Polygon(s["poly"]).buffer(0) for s in HJ["houses"]}
    def lane_geom(LJx):
        return unary_union([P_(p) for k in ("lane", "road") for p in LJx[k]])
    from layers_common import surface_fns
    f_walk = surface_fns(D, LJ)
    def make_lane_z(lane):
        lane_in = lane.buffer(-0.45)
        def lane_z(pt):
            q = nearest_points(pt, lane_in)[1] if not lane_in.is_empty else pt
            if q.distance(pt) > 0.6 and lane.distance(pt) < 0.05: q = pt
            zf = f_walk(q.x, q.y)
            return float(np.ravel(gz(q.x, q.y))[0]) if zf is None else zf
        return lane_z
    hs = []
    for h in H:
        g = Polygon(h["poly"]).buffer(0); body = unary_union([g] + [shed[s] for s in h.get("sheds", []) if s in shed])
        hs.append(dict(id=h["id"], g=g, body=body, z=h["z"]))
    bodies = [x["body"] for x in hs]; bt = STRtree(bodies)
    doors, pieces, reasons = {}, {}, {}
    from ledger import CUT_DZ
    def place_door(x, i, lane, lane_z, allow_cut=False):
        d = PADS.plan_access(x, i, lane, lane_z, bodies, bt, led=L, allow_cut=allow_cut)
        if d is None: return None
        hid = x["id"]
        if d.get("stair"):
            s = d["stair"]; run = s["nst"] * s["tread"]
            pc = Piece(f"door:{hid}", 2, "문 계단", Polygon(s["poly"]), PADS._zf_ramp(s["s0"], s["up"], run, s["z0"], s["z1"]), owner=hid, note=d["kind"])
            pl = Piece(f"land:{hid}", 2, "층계참", Polygon(s["landing"]), zrange_flat(x["z"]), owner=hid)
            if s["mode"] == "골목 끝": pc.over_lane = True
            cut = max(L.ground_cut(pc), L.ground_cut(pl))
            if cut > CUT_DZ:                                                         # 깎은 계단(掘り込み): 옆벽을 계단이 스스로 가짐 → make_world11 이 벽을 짓고 그 자리 땅만 내림
                pc.side_walls = pl.side_walls = True; s["cut"] = round(cut, 2)
            ok = L.place(pc)
            ok2 = L.place(pl)
            pieces[f"door:{hid}"] = dict(owner=hid, kind="문 계단", poly=s["poly"], cut=s.get("cut")); pieces[f"land:{hid}"] = dict(owner=hid, kind="층계참", poly=s["landing"], cut=s.get("cut"))
            if not (ok and ok2): print("[access] 이상: 고른 문 조각이 거절됨", hid, L.rejected[-1])
        if d.get("bridge"):
            L.place(Piece(f"br:{hid}", 2, "다리", Polygon(d["bridge"]), zrange_flat(d["z"]), owner=hid))
            pieces[f"br:{hid}"] = dict(owner=hid, kind="다리", poly=d["bridge"])
        return d
    order = sorted(range(len(hs)), key=lambda i: -hs[i]["g"].area)
    lane = lane_geom(LJ); lane_z = make_lane_z(lane)
    for i in order:
        d = place_door(hs[i], i, lane, lane_z)
        if d: doors[hs[i]["id"]] = d
    first = len(doors)
    # 문 못 단 집 → 사잇길(이웃 틈, 1층 집 자리를 안 뚫게 sidepaths 가 이미 벽에서 0.42 m 띄움) → 사잇길도 놓기 담당에 → 그 집들 문 다시
    base_has = {k.split(".")[0] for k in doors}
    need = sorted({x["id"].split(".")[0] for x in hs if x["id"] not in doors and x["id"].split(".")[0] not in base_has})
    LJ2 = copy.deepcopy(LJ)
    LJ2 = SIDE.find(os.path.join(D, "base.json"), LJ2, HJ["houses"], need_ids=set(need))
    side_ok = []
    for k, p in enumerate(LJ2.get("side", [])):
        g = P_(p)
        for j, gg in enumerate(parts(g)):
            pc = Piece(f"S{k}.{j}", 2, "사잇길", gg, lambda x_, y_: (float(np.ravel(gz(x_, y_))[0]) - 0.3, float(np.ravel(gz(x_, y_))[0]) + HEAD))   # 사잇길 = 실측 땅 그대로
            if L.place(pc): side_ok.append(gg); pieces[pc.id] = dict(owner="사잇길", kind="사잇길", poly=[r2(c) for c in gg.exterior.coords])
    lane2 = unary_union([lane] + side_ok); lane_z2 = make_lane_z(lane2)
    for i in order:
        x = hs[i]
        if x["id"] in doors or x["id"].split(".")[0] not in set(need): continue
        d = place_door(x, i, lane2, lane_z2)
        if d: doors[x["id"]] = d
    # 층 나눈 한 건물: 바깥 계단은 가장 짧은 토막 하나만(나머지 토막은 안 계단) — 놓기 담당에서 빼진 않음(자리는 비어 있음)
    grp = {}
    for hid, d in doors.items():
        if "." in hid: grp.setdefault(hid.split(".")[0], []).append(hid)
    for b, ids in grp.items():
        if len(ids) < 2: continue
        keep = min(ids, key=lambda k: (doors[k]["steps"], doors[k]["reach"]))
        for k in ids:
            if k != keep and doors[k].get("stair"): doors[k] = None
    no_door = [x["id"] for x in hs if not doors.get(x["id"]) and x["id"].split(".")[0] not in {k.split(".")[0] for k, v in doors.items() if v}]
    for i in order:                                                                  # 마지막 수단: 땅을 깎는 계단(옆벽 포함)
        x = hs[i]
        if x["id"] not in no_door: continue
        d = place_door(x, i, lane2, lane_z2, allow_cut=True)
        if d: doors[x["id"]] = d; no_door.remove(x["id"])

    # ── 문 앞 흙길: 문 자기 조각(단·문 계단·층계참·다리)이 닿는 골목 점 2 m 안 걷는 면에 안 붙으면(사이에 마당 흙이 남음 — gaps.py G1),
    #    문 → 골목 점을 폭 1.1 m 흙길(사잇길처럼 실측 땅 면)로 놓기 담당에 올림. 주인 = 그 집(자기 단과는 안 겹침 검사).
    PZ_pad = {h["id"]: Polygon(h["pad"]).buffer(0) for h in H}
    allb = unary_union(bodies); n_dp = 0
    for hid, d in doors.items():
        if not d: continue
        own = [PZ_pad.get(hid, Polygon())]
        if d.get("stair"): own += [Polygon(d["stair"]["poly"]).buffer(0), Polygon(d["stair"]["landing"]).buffer(0)]
        if d.get("bridge"): own.append(Polygon(d["bridge"]).buffer(0))
        own = unary_union(own).buffer(0.05); b = Point(d["lane_at"])
        if own.intersects(lane2.intersection(b.buffer(2.0))): continue
        a = np.asarray(d["at"], float); bb = np.asarray(d["lane_at"], float); v = bb - a; n_ = np.linalg.norm(v)
        if n_ < 1e-6: continue
        ls = LineString([a, bb + v / n_ * 0.3]); g = ls.buffer(0.55, cap_style=2).difference(allb)
        g = max(parts(g), key=lambda q: q.area) if not g.is_empty else g
        if g.is_empty or g.area < 0.3: continue
        pc = Piece(f"dp:{hid}", 2, "사잇길", g, lambda x_, y_: (float(np.ravel(gz(x_, y_))[0]) - 0.3, float(np.ravel(gz(x_, y_))[0]) + HEAD), owner=hid, note="문 앞 흙길")
        if L.place(pc):
            rec = dict(ext=[r2(c) for c in g.exterior.coords], holes=[], kind="side", door_path=hid)
            LJ2["lane"].append(rec); LJ2.setdefault("side", []).append(rec); pieces[pc.id] = dict(owner=hid, kind="사잇길", poly=rec["ext"]); n_dp += 1
    print("[access] 문 앞 흙길", n_dp)

    # ── 이야기 건물 바깥 계단·복도(story_bld 표) ──
    story = []
    Hz = {x["id"]: x for x in hs}
    for s in story_bld.SITES:
        for e in s.get("extra", []):
            if e["kind"] != "stair": continue
            P = np.asarray(e["pts"], float); ls = LineString(P); z0, z1 = e["z"]
            def zf(x_, y_, ls=ls, z0=z0, z1=z1):
                t = ls.project(Point(x_, y_)) / ls.length; z = z0 + (z1 - z0) * t; return (z - 0.3, z + HEAD)
            pid = f"story:{s['id']}:{len(story)}"
            ok = L.place(Piece(pid, 2, "바깥 계단", ls.buffer(e["w"] / 2, cap_style=2), zf, owner=s["parts"][0]["bld"], note=e["name"]))
            story.append(dict(site=s["id"], name=e["name"], ok=ok, why=None if ok else L.rejected[-1]["why"]))
            if ok: pieces[pid] = dict(owner=s["parts"][0]["bld"], kind="바깥 계단", poly=[r2(c) for c in ls.buffer(e["w"] / 2, cap_style=2).exterior.coords])

    rej2 = L.rejected[rej1:]
    out = dict(note="2층(길·계단) — access.py. 문·사잇길·바깥 계단, 놓기 담당(ledger.py) 통과한 것만", doors=doors, pieces=pieces,
               side=LJ2.get("side", []), side_paths=LJ2.get("side_paths", []), attached=LJ2.get("attached", {}), story=story,
               no_door=no_door, rejected_l1=L.rejected[:rej1], rejected_l2=[r for r in rej2 if r["id"] != "?"],
               cuts=L.cuts, stats=dict(pieces_l1=n1, doors=sum(1 for v in doors.values() if v), first_pass=first, need_side=len(need), side=len(side_ok), no_door=len(no_door)))
    json.dump(out, open(OUT, "w"), ensure_ascii=False, default=lambda o: o.tolist() if hasattr(o, "tolist") else str(o))
    json.dump(LJ2, open(OUTL, "w"))
    print("[access] 2층:", json.dumps(out["stats"], ensure_ascii=False), "| 바깥 계단", [(x["site"], x["ok"]) for x in story], "| 1층 거절", len(out["rejected_l1"]), "| 2층 거절", len(out["rejected_l2"]))


if __name__ == "__main__":
    main()
