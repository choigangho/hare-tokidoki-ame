"""C1 골목(LN144) 동선 다시 짜기(사용자 2026-12-13 15~17시 KST, 그림 /mnt/project-files/c1/plan/ln144_network_v2.png + 맥 C1_tunnel_loop.png).

집 손보기(house_roofs.py 와 finish11.py 가 passages.apply 바로 뒤에 같은 함수로 부름 → 지붕·마감이 같은 윤곽을 씀):
  - B2386: 2층 북쪽만 깎음(조각 poly 에서 T 띠를 뺌, 윤곽은 그대로 → 남는 띠는 house_roofs 의 '자투리 = 한 층 평지붕'(7.65)이 됨 = T 터널길 바닥)
  - B2392: 북쪽 벽을 E 틈길 띠만큼 들임(윤곽·조각 모두)
  - B2385: 현관을 북쪽 N 뒤 골목(9.45)으로 옮기고 남쪽 24단 문 계단을 지움(골목 계단과 겹치던 것)
길 자리(c1net.py 가 씀): 아래 상수.
"""
import numpy as np
from shapely.geometry import Polygon, Point, LineString

# ---- 길 띠(설계 m) ----
FLOOR1 = 4.4 + 0.45 + 2.8           # B2386 1층 지붕(자투리 평지붕) 높이 = T 바닥
T_POLY = Polygon([(172.75, 81.75), (179.15, 81.75), (179.15, 84.8), (172.75, 83.1)])          # B2386 2층에서 빼는 띠(북쪽 ≈1.2 m)
E_POLY = Polygon([(186.6, 79.05), (189.1, 78.85), (194.9, 79.95), (196.6, 80.3), (196.6, 81.6), (192.85, 81.47), (186.9, 81.06), (186.55, 80.9)])   # B2392 북쪽 틈길


def _poly(g):
    if g.is_empty: return g
    if g.geom_type == "Polygon": return g
    gs = [q for q in getattr(g, "geoms", []) if q.geom_type == "Polygon"]
    return max(gs, key=lambda q: q.area) if gs else Polygon()


def _coords(g):
    return [list(map(float, c)) for c in g.exterior.coords[:-1]]


def apply(PD, LK=None):
    """PD(id → pads 집)·LK(house_look 목록)를 제자리에서 고침."""
    look = {o["id"]: o for o in (LK or [])}
    # B2392 북쪽 들임
    h = PD.get("B2392")
    if h:
        g = _poly(Polygon(h["poly"]).buffer(0).difference(E_POLY.buffer(0.02)))
        if not g.is_empty: h["poly"] = _coords(g)
        for pc in look.get("B2392", {}).get("pieces", []):
            q = _poly(Polygon(pc["poly"]).buffer(0).difference(E_POLY.buffer(0.02)))
            if not q.is_empty: pc["poly"] = _coords(q)
    # B2386 2층 북쪽만 깎음(조각만)
    for pc in look.get("B2386", {}).get("pieces", []):
        q = _poly(Polygon(pc["poly"]).buffer(0).difference(T_POLY))
        if not q.is_empty: pc["poly"] = _coords(q)
    # B2385 현관 → 북쪽(N 뒤 골목, 같은 높이 9.45)
    h = PD.get("B2385")
    if h and h.get("door"):
        a, b = np.array([171.3, 88.2]), np.array([182.6, 91.0])
        at = a + (b - a) * 0.42; t = (b - a) / np.linalg.norm(b - a); n = np.array([-t[1], t[0]])      # 바깥(북)
        if Polygon(h["poly"]).contains(Point(*(at + n * 0.5))): n = -n
        d = h["door"]
        d.update(at=[float(at[0]), float(at[1])], lane_at=[float(at[0] + n[0] * 0.6), float(at[1] + n[1] * 0.6)], lane_z=9.5, reach=0.6, dz=-0.05,
                 z=h["z"], kind="평평", steps=0)
        d.pop("stair", None); d.pop("bridge", None)
    return PD
