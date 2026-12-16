"""열린 조각 밖은 메시를 안 냄(사용자 12-12: 끝난 조각만 걸을 수 있고 나머지는 숨김).
data/chunks.json 이 있으면 make_world11·house_roofs 가 쓰기 전에 부름. V11_ALL=1 이면 끔(마을 전체 보기).
땅·길·벽 = 삼각형 가운데가 열린 조각 안인 것만. 집 = 바닥 가운데가 열린 조각 안인 집 자리(+2 m)는 통째로 남기고, 그 밖 집 자리는 뺌."""
import os, json
import numpy as np
from shapely.geometry import Polygon
from shapely.ops import unary_union
from shapely import contains_xy


def load_area(D, houses=None):
    p = os.path.join(D, "chunks.json")
    if os.environ.get("V11_ALL") or not os.path.exists(p): return None
    ch = json.load(open(p))["chunks"]
    A = unary_union([Polygon(c["poly"]).buffer(0) for c in ch if c["state"] == "open"])
    if houses is None: return A
    hin, hout = [], []
    for h in houses:
        g = Polygon(h["poly"]).buffer(0)
        (hin if A.contains(g.centroid) else hout).append(g)
    return unary_union([A.difference(unary_union(hout).buffer(0.3)) if hout else A] + [g.buffer(2.0) for g in hin])


def clip(mesh, area, skip=("BG_",)):
    """mesh.parts {재질: (V, I)} 에서 삼각형 가운데가 area 밖인 것을 뺌. skip 재질(바다·먼 배경)은 그대로."""
    if area is None: return mesh
    n0 = n1 = 0
    for m, (V, I) in list(mesh.parts.items()):
        if not I or any(m.startswith(s) for s in skip): continue
        P = np.asarray(V, float); T = np.asarray(I).reshape(-1, 3); c = P[T].mean(1)
        keep = contains_xy(area, c[:, 0], c[:, 1]); n0 += len(T); n1 += int(keep.sum())
        T = T[keep]; used = np.unique(T); remap = -np.ones(len(P), int); remap[used] = np.arange(len(used))
        mesh.parts[m] = ([tuple(p) for p in P[used]], remap[T].ravel().tolist())
    return n0, n1
