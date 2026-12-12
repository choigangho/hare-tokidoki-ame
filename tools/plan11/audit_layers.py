"""층별 짓기 결과를 놓기 담당(ledger.py)에 처음부터 다시 넣어 보는 검사 — 거절 0 이어야 함(겹침 없음).
1층 실측 길 면·물길·집 자리 → 2층 사잇길·문 계단·층계참·다리·바깥 계단 → 집 단(2층에 비켜 준 모양) → 3층 옹벽.
쓰는 법: python3 audit_layers.py [data 폴더] [결과 json]
"""
import os, sys, json
import numpy as np
from shapely.geometry import Polygon, LineString, Point
from shapely.ops import unary_union

HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from dem import Ground
from ledger import Ledger, Piece, HEAD, zrange_flat, zrange_solid
from layers_common import add_real_plane, add_channel, add_house_sites, P_, parts
import pads as PADS
import story_bld


def main():
    D = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "data")
    OUT = sys.argv[2] if len(sys.argv) > 2 else os.path.join(D, "ledger_audit.json")
    rd = lambda f: json.load(open(os.path.join(D, f)))
    LJ = rd("lanes.json"); R = rd("pads.json"); WV = rd("walls_v11.json"); CH = rd("channel_v11.json"); A = rd("access.json")
    GR = Ground(os.path.join(D, "base.json"))
    gz = lambda x, y: GR.z(x, y, smooth=False); gz_s = lambda x, y: GR.z(x, y, smooth=True)
    LJ["lane"] = [p for p in LJ["lane"] if p.get("kind") != "side"]
    L = Ledger(ground=gz)
    # 1층
    add_real_plane(L, LJ, gz_s, D=D)
    add_channel(L, CH)
    add_house_sites(L, R["houses"])
    # 2층
    for k, p in enumerate(A["side"]):
        for j, g in enumerate(parts(P_(p))):
            L.place(Piece(f"S{k}.{j}", 2, "사잇길", g, lambda x, y: (float(np.ravel(gz(x, y))[0]) - 0.3, float(np.ravel(gz(x, y))[0]) + HEAD)))
    H = {h["id"]: h for h in R["houses"]}
    for hid, d in A["doors"].items():
        if not d: continue
        if d.get("stair"):
            s = d["stair"]; run = s["nst"] * s["tread"]
            pc = Piece(f"door:{hid}", 2, "문 계단", Polygon(s["poly"]), PADS._zf_ramp(s["s0"], s["up"], run, s["z0"], s["z1"]), owner=hid, side_walls=bool(s.get("cut")))
            pc.over_lane = s["mode"] == "골목 끝"; L.place(pc)
            L.place(Piece(f"land:{hid}", 2, "층계참", Polygon(s["landing"]), zrange_flat(H[hid]["z"] if hid in H else d["z"]), owner=hid, side_walls=bool(s.get("cut"))))
        if d.get("bridge"):
            L.place(Piece(f"br:{hid}", 2, "다리", Polygon(d["bridge"]), zrange_flat(d["z"]), owner=hid))
    for s in story_bld.SITES:
        for e in s.get("extra", []):
            if e["kind"] != "stair": continue
            ls = LineString(e["pts"]); z0, z1 = e["z"]
            def zf(x, y, ls=ls, z0=z0, z1=z1):
                t = ls.project(Point(x, y)) / ls.length; z = z0 + (z1 - z0) * t; return (z - 0.3, z + HEAD)
            L.place(Piece(f"story:{e['name'][:14]}", 2, "바깥 계단", ls.buffer(e["w"] / 2, cap_style=2), zf, owner=s["parts"][0]["bld"], note=e["name"]))
    # 집 단(걷는 띠 = 단 − 몸통), 2층에 비켜 준 모양 그대로
    walk = unary_union([p.poly for p in L.pieces if p.kind in ("골목", "찻길", "건널목", "선로")])
    for h in R["houses"]:
        g = Polygon(h["pad"]).buffer(0).difference(walk).difference(Polygon(h["poly"]).buffer(0))
        for k, gg in enumerate(parts(g)):
            if gg.area > 0.3: L.place(Piece(f"pad:{h['id']}.{k}", 2, "집 단", gg, zrange_flat(h["z"]), owner=h["id"]))
    # 3층 옹벽(1 m 토막) — 벽 앞면 = 줄, 몸은 높은 쪽(walls.py W1: 높은 쪽이 왼쪽)으로 0.24 m
    for r in WV["runs"]:
        if r["family"] == "밑동": continue
        A_ = np.asarray(r["line"], float); top = np.asarray(r["top"], float); bot = np.asarray(r["bot"], float)
        ls = LineString(A_); s_ = np.r_[0, np.cumsum(np.hypot(*np.diff(A_, axis=0).T))]
        n = max(1, int(ls.length // 1.0))
        for k in range(n):
            t0, t1 = ls.length * k / n, ls.length * (k + 1) / n
            seg = LineString([ls.interpolate(t0), ls.interpolate((t0 + t1) / 2), ls.interpolate(t1)])
            tm = (t0 + t1) / 2; zt = float(np.interp(tm, s_, top)); zb = float(np.interp(tm, s_, bot))
            L.place(Piece(f"{r['id']}#{k}", 3, "옹벽", seg.buffer(0.24, cap_style=2, single_sided=True), zrange_solid(zb + 0.02, zt - 0.32), owner=tuple(r.get("owners") or []) or None))      # 위 면 포장(0.3) 밑에서 끝남 = 높은 쪽 단이 벽 위에 얹힘
    rep = L.report(); rep["rejected_list"] = L.rejected; rep["cuts_list"] = L.cuts
    json.dump(rep, open(OUT, "w"), ensure_ascii=False, indent=1)
    print("[audit] 층별 다시 놓기:", json.dumps({k: v for k, v in rep.items() if not k.endswith("_list")}, ensure_ascii=False))


if __name__ == "__main__":
    main()
