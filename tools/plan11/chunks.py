"""v11 조각(사용자 12-12 22:14 KST 확정): 마을 전체를 한꺼번에 고치지 않고 조각 하나씩 끝까지 완성 → 사용자 확인 → 다음 조각.
조각 = 실제 골목을 따라 자른 다각형(설계 m, x 동 y 북). state: open(걸을 수 있음) / locked(숨김·막힘).
집은 바닥 가운데가 들어 있는 조각 것. 경계를 가로지르는 길의 높이는 seams 로 못 박음(다음 조각이 맞춤).

python3 chunks.py data  → data/chunks.json(경계에서 길 높이 못 박기 포함)"""
import sys, os, json
import numpy as np
from shapely.geometry import Polygon, Point
from shapely.ops import unary_union

CHUNKS = [
    # 네모 구역(사용자 12-12 "네모 구역별로"), 50 m 칸(x 50 배수, y 40+50k). 맞닿는 조각은 변을 똑같이 공유
    dict(id="C1", name="역 앞 선로 옆길 · 큰 건널목 · 북쪽 계단", poly=[(150, 40), (200, 40), (200, 90), (150, 90)], state="open", finish=True),
]


def poly_of(c): return Polygon(c["poly"]).buffer(0)


def open_area(chs=None):
    chs = chs or CHUNKS
    return unary_union([poly_of(c) for c in chs if c["state"] == "open"])


def chunk_of_xy(x, y, chs=None):
    p = Point(x, y)
    for c in chs or CHUNKS:
        if poly_of(c).contains(p): return c["id"]
    return None


def main():
    D = sys.argv[1] if len(sys.argv) > 1 else "data"
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    from layers_common import surface_fns
    LJ = json.load(open(os.path.join(D, "lanes_l2.json"))); f = surface_fns(D, LJ)
    from layers_common import P_
    walk = unary_union([P_(p) for p in LJ["lane"]] + [P_(p) for p in LJ["road"]] + [P_(p) for p in LJ.get("crossings", [])])
    out = []
    for c in CHUNKS:
        g = poly_of(c); seams = []
        for a, b in zip(c["poly"], c["poly"][1:] + c["poly"][:1]):          # 경계선이 걷는 자리를 가로지르는 토막마다 높이를 0.5 m 간격으로
            from shapely.geometry import LineString
            cut = LineString([a, b]).intersection(walk)
            for seg in getattr(cut, "geoms", [cut]):
                if seg.is_empty or seg.length < 0.3: continue
                pts = [seg.interpolate(t) for t in np.arange(0, seg.length + 1e-6, 0.5)]
                seams.append(dict(edge=[list(a), list(b)], pts=[[round(p.x, 2), round(p.y, 2), round(float(f(p.x, p.y) or 0), 2)] for p in pts]))
        out.append(dict(c, poly=[list(p) for p in c["poly"]], area=round(g.area), seams=seams))
    json.dump(dict(chunks=out), open(os.path.join(D, "chunks.json"), "w"), ensure_ascii=False, indent=1)
    for c in out: print("[chunks]", c["id"], c["state"], c["area"], "m², 경계 길", len(c["seams"]), "곳")


if __name__ == "__main__":
    main()
