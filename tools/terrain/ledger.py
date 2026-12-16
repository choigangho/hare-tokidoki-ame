"""v11 놓기 담당(자리 장부) — 층 순서대로 조각을 놓고, 앞에 놓인 것과 부딪히면 거절.

층(사용자 합의 12-11, land10/RULES.md 를 실측 v11 에 맞춤):
  1 땅·물   실측 땅(고치지 않음) + 집 단(실측 높이 읽기) + 물길·큰 물
  2 길·계단 골목·찻길·선로·건널목·골목 계단·사잇길·문 계단·층계참·위층 현관 다리·이야기 건물 바깥 계단·복도
  3 옹벽    단·길 높이 차에서 생김. 2층 조각이 지나는 자리는 처음부터 비움(나중에 자르지 않음)
  4 담·난간
  5 집      실제 윤곽 몸통 + 이야기 건물 + 덧붙임(도리이·굴뚝·차양)
  6 소품

조각 = id, 층, 종류, 바닥 윤곽(shapely), 높이 함수 zf(x, y) → (바닥, 꼭대기).
걷는 조각(길·계단·판)은 바닥 = 면 − 0.3, 꼭대기 = 면 + 머리 공간 2.0 (그 안에 남의 몸이 들어오면 길 막음).

규칙(번호는 land10/RULES.md 를 이음):
  V1 순서: 앞 층이 이김. 같은 층은 먼저 놓인 것이 이김. 뒤 조각은 앞 조각을 바꾸지 못함(자르기·누르기 없음).
  V2 겹침: 윤곽이 MIN_AREA 넘게 겹치고 높이 범위가 겹치면 거절(이유를 남김).
  V3 만나는 자리(허용 맞닿음만): 걷는 조각끼리 면 높이 차 ≤ JOIN_DZ(이어짐), 문 조각 ↔ 제 집 몸통(문턱),
     아래 지나가는 길 ↔ 위 다리(머리 공간 2.05 m 넘으면 겹침 아님 — 높이 범위로 자연히 갈림).
  V4 땅: 걷는 조각 면이 실측 땅보다 CUT_DZ 넘게 낮으면 "땅 깎음"이 필요 — 그 조각이 깎은 자리의 옆벽을 스스로 가져야 함(side_walls=True).
     아니면 거절(땅을 몰래 누르지 않음).
"""
import numpy as np
from shapely.geometry import Polygon, MultiPolygon, Point
from shapely.strtree import STRtree

LAYERS = {1: "땅·물", 2: "길·계단", 3: "옹벽", 4: "담·난간", 5: "집", 6: "소품"}
WALK = ("골목", "사잇길", "찻길", "건널목", "골목 계단", "문 계단", "층계참", "다리", "바깥 계단", "복도", "집 단")
HEAD = 2.0
MIN_AREA = 0.25          # m² — 이보다 작은 겹침은 맞닿음(모서리 스침)
JOIN_DZ = 0.5            # 걷는 조각끼리 이어지는 높이 차(R3)
CUT_DZ = 0.3             # 이보다 깊게 땅 밑으로 들어가면 깎음
TOL_Z = 0.15             # 몸과 걷는 면 포장(0.3) 사이 위아래 겹침 허용 — 연석·포장 두께 안(옹벽 위 끝 ↔ 길 면 높이 읽기 차)


class Piece:
    def __init__(s, id, layer, kind, poly, zf, owner=None, door_of=None, side_walls=False, note=""):
        s.id, s.layer, s.kind, s.poly, s.zf = id, layer, kind, poly.buffer(0), zf
        s.owner, s.door_of, s.side_walls, s.note = owner, door_of, side_walls, note
        s.over_lane = False          # 골목 끝을 계단으로 바꾸는 조각(골목 면 자리를 차지함 — 실측 골목과는 겹쳐도 됨)

    @property
    def walk(s): return s.kind in WALK


def _own(p):
    """주인 → 건물 바탕 id 모음(옹벽 줄은 여러 집 몫일 수 있음)."""
    o = p.owner
    if o is None: return set()
    return {str(x).split(".")[0] for x in (o if isinstance(o, (list, tuple, set)) else [o])}


def zrange_flat(z, walk=True):
    """평평한 판(면 z)."""
    return (lambda x, y: (z - 0.3, z + HEAD)) if walk else (lambda x, y: (z - 0.3, z + 0.05))


def zrange_solid(z0, z1):
    return lambda x, y: (z0, z1)


class Ledger:
    def __init__(s, ground=None):
        s.pieces, s.rejected, s.joined, s.cuts = [], [], [], []
        s.ground = ground
        s._tree = None; s._dirty = True

    def _index(s):
        if s._dirty:
            s._tree = STRtree([p.poly for p in s.pieces]) if s.pieces else None; s._dirty = False
        return s._tree

    def _z_at(s, piece, g):
        """겹친 자리 대표 점 몇 개에서 높이 범위."""
        pts = [g.representative_point()]
        if g.area > 1.0:
            c = g.centroid
            if g.contains(c): pts.append(c)
            q = np.asarray(g.envelope.exterior.coords)[:4]
            pts += [Point(p) for p in q if g.buffer(0.05).contains(Point(p))]
        out = []
        for p in pts:
            lo, hi = piece.zf(p.x, p.y); out.append((float(lo), float(hi), p))
        return out

    def check(s, new):
        """부딪히는 앞 조각 목록 [(조각, 이유)] — 비면 놓아도 됨."""
        bad = []
        T = s._index()
        if T is None: return bad
        for i in T.query(new.poly):
            old = s.pieces[int(i)]
            if _own(old) & _own(new): continue                                     # 한 덩어리(한 건물의 층 토막 포함)의 조각끼리
            if new.door_of and old.id == new.door_of: continue                     # V3 문 조각 ↔ 제 집
            if getattr(new, "over_lane", False) and old.kind in ("골목", "사잇길"): continue
            if old.door_of and new.id == old.door_of: continue
            g = new.poly.intersection(old.poly)
            if g.is_empty or g.area <= MIN_AREA: continue
            hits = []; dzs = []
            for (lo1, hi1, p), (lo2, hi2, _) in zip(s._z_at(new, g), s._z_at(old, g)):
                if new.walk and old.walk:                                           # V3 이어짐: 면 높이 차
                    d = abs((lo1 + 0.3) - (lo2 + 0.3))
                    if d > JOIN_DZ and min(hi1, hi2) > max(lo1, lo2): hits.append(p); dzs.append(d)
                elif min(hi1, hi2) - max(lo1, lo2) > TOL_Z: hits.append(p); dzs.append(min(hi1, hi2) - max(lo1, lo2))
            if hits:
                bad.append((old, f"{old.layer}층 {old.kind} {old.id} 와 겹침 {g.area:.1f} m², 높이 {max(dzs):.1f} m"))
        return bad

    def ground_cut(s, new):
        """V4: 걷는 조각 면이 땅보다 깊이 들어가는 정도 — 조각 안쪽(가장자리 0.5 m 뺌) 0.5 m 격자의 75 % 값.
        가장자리는 옆 단의 옹벽 턱이 1 m 땅에 번져 있어서 뺌(그건 3층 옹벽 몫). 실측 평면(골목·찻길)·집 단은 땅에서 읽은 높이라 안 봄
        (집 단 둘레 0.6 m 띠는 1 m 땅으로는 못 가림 — 단 가장자리 턱은 3층 옹벽이 맡음)."""
        if s.ground is None or not new.walk or new.owner == "실측 평면" or new.kind == "집 단": return 0.0
        g = new.poly.buffer(-0.5)
        if g.is_empty: g = new.poly.buffer(-0.2)
        if g.is_empty: return 0.0
        x0, y0, x1, y1 = g.bounds
        X, Y = np.meshgrid(np.arange(x0, x1 + 1e-6, 0.5), np.arange(y0, y1 + 1e-6, 0.5))
        from shapely import contains_xy
        m = contains_xy(g, X.ravel(), Y.ravel())
        if not m.any(): P = [g.representative_point()]; xs = np.array([P[0].x]); ys = np.array([P[0].y])
        else: xs, ys = X.ravel()[m], Y.ravel()[m]
        surf = np.array([new.zf(x, y)[0] + 0.3 for x, y in zip(xs, ys)])
        zg = np.ravel(s.ground(xs, ys))
        return float(np.percentile(zg - surf, 75))

    def place(s, new):
        bad = s.check(new)
        if bad:
            s.rejected.append(dict(id=new.id, layer=new.layer, kind=new.kind, why=[w for _, w in bad][:4], note=new.note)); return False
        cut = s.ground_cut(new)
        if cut > CUT_DZ:
            if not new.side_walls:
                s.rejected.append(dict(id=new.id, layer=new.layer, kind=new.kind, why=[f"땅을 {cut:.1f} m 깎아야 함(옆벽 없음)"], note=new.note)); return False
            s.cuts.append(dict(id=new.id, depth=round(cut, 2)))
        s.pieces.append(new); s._dirty = True
        return True

    def report(s):
        from collections import Counter
        by = Counter((r["layer"], r["kind"]) for r in s.rejected)
        return dict(placed=len(s.pieces), rejected=len(s.rejected), cuts=len(s.cuts),
                    by_kind={f"{l}층 {k}": n for (l, k), n in sorted(by.items())})
