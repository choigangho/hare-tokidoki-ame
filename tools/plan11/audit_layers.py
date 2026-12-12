"""지금 v11 조각을 놓기 담당(ledger.py)에 층 순서대로 넣어 보고 부딪침·몰래 깎기를 셈.
쓰는 법: python3 audit_layers.py [data 폴더] [결과 json]
"""
import os, sys, json, math
import numpy as np
from shapely.geometry import Polygon, LineString, Point
from shapely.ops import unary_union
from scipy.spatial import cKDTree

HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from dem import Ground
from ledger import Ledger, Piece, HEAD, zrange_flat, zrange_solid
import story_bld


def P_(p): return Polygon(p["ext"], p.get("holes") or []).buffer(0)


def parts(g): return [g] if g.geom_type == "Polygon" else [x for x in getattr(g, "geoms", []) if x.geom_type == "Polygon"]


def main():
    D = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "data")
    OUT = sys.argv[2] if len(sys.argv) > 2 else os.path.join(D, "ledger_audit.json")
    rd = lambda f: json.load(open(os.path.join(D, f)))
    LJ = rd("lanes.json"); R = rd("pads.json"); WV = rd("walls_v11.json"); LN = rd("lane_net.json"); CH = rd("channel_v11.json")
    GR = Ground(os.path.join(D, "base.json"))
    gz = lambda x, y: GR.z(x, y, smooth=False)

    def cl(lines):
        X, Z = [], []
        for pts in lines:
            A = np.asarray(pts, float); ls = LineString(A[:, :2]); s = np.r_[0, np.cumsum(np.hypot(*np.diff(A[:, :2], axis=0).T))]
            for t in np.arange(0, ls.length + 1e-6, 0.5):
                p = ls.interpolate(t); X.append((p.x, p.y)); Z.append(np.interp(t, s, A[:, 2]))
        kd = cKDTree(np.asarray(X)); Z = np.asarray(Z)
        def f(x, y):
            d, i = kd.query([x, y], k=4); w = 1 / np.maximum(d, 0.05) ** 2; return float((Z[i] * w).sum() / w.sum())
        return f
    f_lane = cl([e["pts"] for e in LN["edges"]]); f_road = cl([c["pts"] for c in LJ["road_cl"]]); f_rail = cl([c["pts"] for c in LJ["rail_cl"]])
    walk_of = lambda f: (lambda x, y: (f(x, y) - 0.3, f(x, y) + HEAD))
    L = Ledger(ground=gz)
    H = {h["id"]: h for h in R["houses"]}

    # ── 1층: 실측 평면(골목·찻길·선로·건널목) — 자료 그대로라 서로 검사 안 함(같은 주인) ──
    for i, p in enumerate(LJ["lane"]):
        for k, g in enumerate(parts(P_(p))):
            side = p.get("kind") == "side"
            L.place(Piece(f"{'S' if side else 'L'}{i}.{k}", 2 if side else 1, "사잇길" if side else "골목", g,
                          walk_of((lambda x, y: float(np.ravel(gz(x, y))[0])) if side else f_lane), owner=None if side else "실측 평면"))
    for i, p in enumerate(LJ["road"]):
        for k, g in enumerate(parts(P_(p))): L.place(Piece(f"R{i}.{k}", 1, "찻길", g, walk_of(f_road), owner="실측 평면"))
    for i, p in enumerate(LJ.get("crossings", [])):
        for k, g in enumerate(parts(P_(p))): L.place(Piece(f"X{i}.{k}", 1, "건널목", g, walk_of(f_rail), owner="실측 평면"))
    for i, p in enumerate(LJ["rail"]):
        for k, g in enumerate(parts(P_(p))): L.place(Piece(f"T{i}.{k}", 1, "선로", g, lambda x, y: (f_rail(x, y) - 0.3, f_rail(x, y) + 4.5), owner="실측 평면"))
    # 집 단: 길과 겹친 곳은 비켜 줌(R4, 미리 잘라 냄 — 지금 make_world11 과 같음)
    walk = unary_union([p.poly for p in L.pieces if p.layer == 1])
    for h in R["houses"]:
        g = Polygon(h["pad"]).buffer(0).difference(walk).difference(Polygon(h["poly"]).buffer(0))      # 걷는 단 = 단 − 몸통(몸통 밑은 5층)
        for k, gg in enumerate(parts(g)):
            if gg.area > 0.3: L.place(Piece(f"pad:{h['id']}.{k}", 1, "집 단", gg, zrange_flat(h["z"]), owner=h["id"]))

    # ── 2층: 문 계단·층계참·위층 현관 다리 ──
    for h in R["houses"]:
        d = h["door"]
        if not d: continue
        if d.get("stair"):
            s = d["stair"]; s0 = np.asarray(s["s0"]); up = np.asarray(s["up"]); za, zb = s["z0"], s["z1"]; run = s["nst"] * s["tread"]
            def zf(x, y, s0=s0, up=up, za=za, zb=zb, run=run):
                t = np.clip(((x - s0[0]) * up[0] + (y - s0[1]) * up[1]) / max(run, 1e-6), 0, 1); z = za + (zb - za) * t; return (z - 0.3, z + HEAD)
            L.place(Piece(f"door:{h['id']}", 2, "문 계단", Polygon(s["poly"]), zf, owner=h["id"], note=d["kind"]))
            L.place(Piece(f"land:{h['id']}", 2, "층계참", Polygon(s["landing"]), zrange_flat(h["z"]), owner=h["id"]))
        if d.get("bridge"):
            L.place(Piece(f"br:{h['id']}", 2, "다리", Polygon(d["bridge"]), lambda x, y, z=d["z"]: (z - 0.3, z + HEAD), owner=h["id"]))
    # 이야기 건물 바깥 계단·복도(story_bld 표)
    for s in story_bld.SITES:
        for e in s.get("extra", []):
            if e["kind"] != "stair": continue
            P = np.asarray(e["pts"], float); ls = LineString(P); z0, z1 = e["z"]
            def zf(x, y, ls=ls, z0=z0, z1=z1):
                t = ls.project(Point(x, y)) / ls.length; z = z0 + (z1 - z0) * t; return (z - 0.3, z + HEAD)
            L.place(Piece(f"story:{e['name'][:12]}", 2, "바깥 계단", ls.buffer(e["w"] / 2, cap_style=2), zf, note=e["name"]))

    # ── 3층: 옹벽(줄을 1 m 토막으로) ──
    for r in WV["runs"]:
        if r["family"] == "밑동": continue
        A = np.asarray(r["line"], float); top = np.asarray(r["top"], float); bot = np.asarray(r["bot"], float)
        ls = LineString(A); s = np.r_[0, np.cumsum(np.hypot(*np.diff(A, axis=0).T))]
        n = max(1, int(ls.length // 1.0))
        for k in range(n):
            t0, t1 = ls.length * k / n, ls.length * (k + 1) / n
            seg = LineString([ls.interpolate(t0), ls.interpolate((t0 + t1) / 2), ls.interpolate(t1)])
            tm = (t0 + t1) / 2; zt = float(np.interp(tm, s, top)); zb = float(np.interp(tm, s, bot))
            L.place(Piece(f"{r['id']}#{k}", 3, "옹벽", seg.buffer(0.12, cap_style=2), zrange_solid(zb + 0.02, zt - 0.02), owner=(r.get("owners") or [None])[0]))

    # ── 5층: 집 몸통(이야기 건물 포함) ──
    for h in R["houses"]:
        z = h["z"]; d = h["door"]; fl = 2
        if d and d.get("kind") == "위층 현관": fl = max(fl, int(math.ceil((d["z"] + 2.4 - (z + 0.45)) / 2.8)))
        L.place(Piece(h["id"], 5, "집", Polygon(h["poly"]).buffer(-0.02), zrange_solid(z + 0.05, z + 0.45 + fl * 2.8), owner=h["id"]))

    # ── 지금 물길(6층 자리에 있었음): 열린 곳만 ──
    CP = np.asarray(CH["pts"]); CK = CH["kind"]; CI = np.asarray(CH["invert"]); CG = np.asarray(CH["ground"])
    i = 0
    while i < len(CK):
        j = i
        while j + 1 < len(CK) and CK[j + 1] == CK[i]: j += 1
        if CK[i] in ("open", "ledge", "culvert") and j > i:
            w = {"open": 0.6, "ledge": 2.2, "culvert": 1.8}[CK[i]]; top = (lambda a, b: (lambda x, y: (a, b)))
            zlo = float(CI[i:j + 1].min()); zhi = float(CG[i:j + 1].max()) if CK[i] != "culvert" else float(CI[i:j + 1].max() + 1.35)
            L.place(Piece(f"CH{i}", 6, "물길 " + CK[i], LineString(CP[i:j + 1]).buffer(w / 2, cap_style=2), zrange_solid(zlo, zhi)))
        i = j + 1

    rep = L.report(); rep["rejected_list"] = L.rejected; rep["cuts_list"] = L.cuts
    json.dump(rep, open(OUT, "w"), ensure_ascii=False, indent=1)
    print(json.dumps({k: v for k, v in rep.items() if not k.endswith("_list")}, ensure_ascii=False, indent=1))


if __name__ == "__main__":
    main()
