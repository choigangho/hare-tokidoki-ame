"""집 사이 좁은 틈 → 사람이 지나갈 통로(路地)로 넓힘(사용자 2026-12-13: "조금만 넓히면 그것도 하나의 골목").

두 집 사이가 0.05~1.0 m 로 붙어 있고(같은 단 높이, 0.3 m 안) 마주 보는 길이가 3 m 넘으면,
한 채(문이 그 쪽에 없고 덜 깎이는 쪽)를 틈 방향과 나란한 곧은 선으로 깎아 틈을 WIDTH 로 만든다.
깎인 집 윤곽·지붕 조각은 house_roofs.py 와 finish11.py 가 같은 함수로 같은 결과를 씀(결정적).
결과: cut(PD, LK, box) → [dict(a=깎인 집, b=이웃, poly=통로 다각형, z=바닥, t=통로 방향, n=깎인 쪽)]
"""
import math
import numpy as np
from shapely.geometry import Polygon, Point, box as sbox
from shapely.ops import unary_union

WIDTH = 1.25          # 새 통로 폭(m)
CHUNK = (145.0, 35.0, 205.0, 95.0)   # C1 조각(다른 조각은 다듬을 때 늘림)


def _axis(g):
    """다각형의 긴 방향(최소 회전 사각형 긴 변)."""
    r = g.minimum_rotated_rectangle
    c = np.asarray(r.exterior.coords)[:4]
    e = [c[1] - c[0], c[2] - c[1]]
    t = max(e, key=lambda v: np.hypot(*v)); return t / (np.linalg.norm(t) or 1)


def _poly(g):
    if g.is_empty: return g
    if g.geom_type == "Polygon": return g
    gs = [q for q in getattr(g, "geoms", []) if q.geom_type == "Polygon"]
    return max(gs, key=lambda q: q.area) if gs else Polygon()


def plan(PD, chunk=CHUNK):
    """통로 계획(집 자료는 안 바꿈)."""
    C = sbox(*chunk)
    H = sorted([h for h in PD.values() if len(h["poly"]) > 2 and C.intersects(Polygon(h["poly"]))], key=lambda h: h["id"])
    G = {h["id"]: Polygon(h["poly"]).buffer(0) for h in H}
    out, cut_ids = [], set()
    for i, a in enumerate(H):
        for b in H[i + 1:]:
            ga, gb = G[a["id"]], G[b["id"]]
            d = ga.distance(gb)
            if not (0.05 <= d <= 1.0) or abs(a["z"] - b["z"]) > 0.3: continue
            R = ga.buffer(1.0).intersection(gb.buffer(1.0))
            if R.is_empty or R.area < 2.0: continue
            t = _axis(R)
            if R.minimum_rotated_rectangle.length / 2 - 2.2 < 3.0: continue      # 마주 보는 길이 3 m 안 되면 그냥 둠
            n0 = np.array([-t[1], t[0]])
            best = None
            for A, B in ((a, b), (b, a)):
                if A["id"] in cut_ids: continue
                gA, gB = G[A["id"]], G[B["id"]]
                n = n0 if (np.asarray(gA.centroid.coords[0]) - np.asarray(gB.centroid.coords[0])) @ n0 > 0 else -n0   # B → A
                loc = R.buffer(1.5)
                sB = max(np.asarray(gB.intersection(loc).exterior.coords) @ n) if not gB.intersection(loc).is_empty else None
                if sB is None: continue
                c_ = sB + WIDTH
                # 깎는 띠: n 쪽 거리 < c_ 이고 틈 근처(마주 보는 길이 + 1 m)
                big = 400.0
                o = np.asarray(R.centroid.coords[0])
                strip = Polygon([o + t * big + n * (c_ - (o @ n)) , o - t * big + n * (c_ - (o @ n)), o - t * big - n * big, o + t * big - n * big])
                L = R.buffer(0.6).minimum_rotated_rectangle
                ext = np.asarray(L.exterior.coords) @ t
                lo, hi = ext.min() - 0.3, ext.max() + 0.3
                band = Polygon([n * (o @ n - big) + t * lo, n * (o @ n - big) + t * hi, n * (o @ n + big) + t * hi, n * (o @ n + big) + t * lo])
                cut = strip.intersection(band)
                newA = _poly(gA.difference(cut))
                if newA.is_empty or newA.area < 0.7 * gA.area or newA.area < 25: continue
                dA = A.get("door") or {}
                if dA.get("at") and cut.buffer(0.8).contains(Point(*dA["at"][:2])): continue
                lost = gA.area - newA.area
                if best is None or lost < best[0]: best = (lost, A, B, newA, n, cut)
            if best is None: continue
            if not C.buffer(-1.0).contains(R.centroid): continue              # 조각 가장자리(반쯤 밖)는 손대지 않음
            lost, A, B, newA, n, cut = best
            sl = lambda v0, v1: Polygon([n * v0 + t * lo, n * v0 + t * hi, n * v1 + t * hi, n * v1 + t * lo])
            gA0 = G[A["id"]]; sB_ = max(np.asarray(G[B["id"]].intersection(R.buffer(1.5)).exterior.coords) @ n)
            slab = sl(sB_ - 0.4, sB_ + WIDTH + 0.02)
            corridor = _poly(slab.intersection(gA0.union(G[B["id"]]).union(R).convex_hull).difference(G[B["id"]]).difference(newA).buffer(0.02).buffer(-0.02))
            G[A["id"]] = newA; cut_ids.add(A["id"])
            out.append(dict(lo=lo, hi=hi, a=A["id"], b=B["id"], poly=corridor, z=float(min(A["z"], B["z"])), t=t, n=n, lost=lost))
    return out, G


def apply(PD, LK=None, chunk=CHUNK):
    """PD(pads houses dict id→h)·LK(house_look 목록)를 제자리에서 깎음. → 통로 목록."""
    P, G = plan(PD, chunk)
    cut = {p["a"] for p in P}
    for hid in cut:
        g = G[hid]
        PD[hid]["poly"] = [list(map(float, c)) for c in g.exterior.coords[:-1]]
        if LK is not None:
            for o in LK:
                if o["id"] != hid: continue
                for pc in o.get("pieces", []):
                    q = _poly(Polygon(pc["poly"]).buffer(0).intersection(g))
                    if not q.is_empty and q.area > 0.5:
                        pc["poly"] = [list(map(float, c)) for c in q.exterior.coords[:-1]]
                    else:
                        pc["poly"] = [[0, 0], [0, 0.01], [0.01, 0]]          # 없어진 조각(면적 작아 버려짐)
    return P


if __name__ == "__main__":
    import json, os, sys
    D = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "data")
    PD = {h["id"]: h for h in json.load(open(os.path.join(D, "pads.json")))["houses"]}
    P = apply(PD)
    for p in P: print(p["a"], "←", p["b"], "통로", round(p["poly"].area, 1), "m²", "깎임", round(p["lost"], 1), "m²")
