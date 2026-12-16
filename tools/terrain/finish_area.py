"""이미 마감한 구역에서 중복되는 선로와 돌담을 거르는 기준."""
import json, os
import numpy as np
from shapely.geometry import LineString, Polygon
from shapely.ops import unary_union


def wall_eligible(r):
    if r["family"] == "밑동":                                           # 집 밑 단이 0.6 m 넘게 서면 맨 판 대신 돌로 쌓음(시공자라면 기초 앞을 돌·블록으로)
        return float(np.max(np.asarray(r["top"], float) - np.asarray(r["bot"], float))) > 1.0 and r["kind"] != "집 사이"
    return r["family"] != "맞벽" and r["kind"] != "집 사이"


def finish_area(D):
    p = os.path.join(D, "chunks.json")
    if not os.path.exists(p): return None, []
    ch = [c for c in json.load(open(p))["chunks"] if c["state"] == "open" and c.get("finish")]
    if not ch: return None, []
    return unary_union([Polygon(c["poly"]).buffer(0) for c in ch]), ch


def wall_in(r, A):
    L = LineString(r["line"]); return A is not None and A.contains(L.interpolate(0.5, normalized=True))
