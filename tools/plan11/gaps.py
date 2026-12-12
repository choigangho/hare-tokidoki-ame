"""빈 곳 검사(층마다): 겹침은 ledger 가 막지만 '안 이어짐'은 따로 봄.
python3 gaps.py [data]  →  data/gaps.json + 요약 출력
 G1 문 → 골목: 문 앞(at)과 닿는 골목 점(lane_at)이 걷는 면(단·문 계단·층계참·다리·골목·사잇길·찻길) 한 덩어리 안에 있는가.
    아니면 사이 땅이 문↔골목 높이 선에서 0.35 m 안·4 m 안·1:3 보다 완만할 때만 "흙 이음"(G1_soil, 마당 흙길) — 그 밖은 빈 곳.
 G2 높이 이음: 닿는 점에서 문 쪽 끝 높이(lane_z) ↔ 그 자리 걷는 면 높이 차 0.3 m 넘으면 턱.
 G3 문 없는 집: 앞집을 통해 들어가는 것(access attached)만 허용, 나머지는 빈 곳.
 G4 상자 밖: 걷는 면·집이 실측 땅 상자(−40..380 × −40..340) 밖에 있으면 허공.
"""
import sys, os, json
import numpy as np
from shapely.geometry import Polygon, LineString, Point, box
from shapely.ops import unary_union
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from layers_common import P_, surface_fns  # noqa: E402

def main():
    D = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "data")
    rd = lambda f: json.load(open(os.path.join(D, f)))
    LJ = rd("lanes_l2.json" if os.path.exists(os.path.join(D, "lanes_l2.json")) else "lanes.json"); R = rd("pads.json")
    AC = rd("access.json") if os.path.exists(os.path.join(D, "access.json")) else {}
    f = surface_fns(D, LJ)
    walk = unary_union([P_(p) for p in LJ["lane"]] + [P_(p) for p in LJ["road"]] + [P_(p) for p in LJ.get("crossings", [])])
    parts = [walk]; WALKONLY = walk.buffer(0.05)
    for h in R["houses"]:
        parts.append(Polygon(h["pad"]).buffer(0)); d = h["door"]
        if d and d.get("stair"): parts += [Polygon(d["stair"]["poly"]).buffer(0), Polygon(d["stair"]["landing"]).buffer(0)]
        if d and d.get("bridge"): parts.append(Polygon(d["bridge"]).buffer(0))
    WALK = unary_union(parts).buffer(0.05)
    out = dict(G1=[], G1_soil=[], G2=[], G3=[], G4=[])
    from dem import Ground
    GR = Ground(os.path.join(D, "base.json"))
    has_door = {h["id"].split(".")[0] for h in R["houses"] if h["door"]}
    for h in R["houses"]:
        d = h["door"]
        if not d:
            att = AC.get("attached", {}); ok = h["id"] in att or h["id"].split(".")[0] in att or h["id"].split(".")[0] in has_door   # 나뉜 건물은 한 문(바깥 계단)으로
            if not ok: out["G3"].append(dict(id=h["id"]))
            continue
        a, b = Point(d["at"]), Point(d["lane_at"]); seg = LineString([a, b])
        own = [Polygon(h["pad"]).buffer(0)]
        if d.get("stair"): own += [Polygon(d["stair"]["poly"]).buffer(0), Polygon(d["stair"]["landing"]).buffer(0)]
        if d.get("bridge"): own.append(Polygon(d["bridge"]).buffer(0))
        own = unary_union(own).buffer(0.05); near_lane = WALKONLY.intersection(b.buffer(2.0))
        comp = [own] if own.distance(a) < 0.3 and own.intersects(near_lane) else []   # 문 자기 조각이 닿는 골목 점 2 m 안 걷는 면에 붙음
        if not comp and seg.difference(WALK).length <= 0.05: comp = [seg]   # 선 전체가 걷는 면 위(문 앞 흙길 등)
        if not comp:                                                     # 같은 걷는 면 덩어리로 안 이어짐 → 그 사이 땅이 걸을 만한가
            miss = seg.difference(WALK); ts = np.linspace(0, 1, 9)
            gz = np.array([GR.z(*seg.interpolate(t, normalized=True).coords[0]) for t in ts]).ravel()
            line = d["z"] + (d["lane_z"] - d["z"]) * ts; bad = float(np.max(np.abs(gz - line)))
            rec = dict(id=h["id"], gap=round(miss.length, 2), off=round(bad, 2), at=d["at"])
            if miss.length <= 4.0 and bad <= 0.35 and abs(d["lane_z"] - d["z"]) / max(seg.length, 0.5) < 0.33: out["G1_soil"].append(rec)
            else: out["G1"].append(rec)
        zs = f(b.x, b.y)
        if zs is not None:
            dz = abs(float(np.ravel(zs)[0]) - d["lane_z"])
            if dz > 0.3: out["G2"].append(dict(id=h["id"], dz=round(dz, 2), at=d["lane_at"]))
    BOX = box(-40, -40, 380, 340)
    for k in ("lane", "road", "rail"):
        for i, p in enumerate(LJ[k]):
            g = P_(p); o = g.difference(BOX).area
            if o > 0.5: out["G4"].append(dict(kind=k, i=i, area_out=round(o, 1), note="make_world11 이 상자에서 자름"))
    for h in R["houses"]:
        if Polygon(h["poly"]).buffer(0).difference(BOX).area > 0.1: out["G4"].append(dict(kind="집", id=h["id"]))
    json.dump(out, open(os.path.join(D, "gaps.json"), "w"), ensure_ascii=False, indent=1)
    print("[gaps]", {k: len(v) for k, v in out.items()}, "(G4 길은 make_world11 이 잘라 냄)")
    for k in ("G1", "G2", "G3"):
        for x in out[k][:12]: print(" ", k, x)

if __name__ == "__main__": main()
