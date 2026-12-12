import json, sys, math
import numpy as np
import os; os.chdir(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, '.')
from shapely.geometry import Polygon, Point
from shapely.ops import unary_union
from dem import Ground
G = Ground('data/base.json')
d = json.load(open('data/lanes.json'))
polys = []
for k in ('lane', 'road'):
    for L in d[k]:
        try:
            p = Polygon(L['ext'], L.get('holes') or []).buffer(0)
            if p.area > 0: polys.append(p)
        except Exception: pass
U = unary_union(polys)
inner = U.buffer(-0.4)
T = [("v11_spawn", "선로 옆길 시작점", None, (150, 30)),
     ("v11_school", "학교 본관 앞", (221.4, 197.8), None),
     ("v11_gym_stair", "학교→체육관 덮인 계단", (258.7, 172.3), None),
     ("v11_shrine", "신사 경내", (286.4, 236.8), None),
     ("v11_bath_back", "목욕탕 뒷계단", (185.1, 111.0), None),
     ("v11_ryokan", "옛 여관 골목", (115.3, 91.3), None),
     ("v11_photo", "사진관 앞(역 쪽 번화)", (167.9, 68.0), None),
     ("v11_kiriya", "霧屋·육교 발치", (260.6, 79.4), None),
     ("v11_apart", "비탈 위 아파트", (319.9, 157.6), None),
     ("v11_chaya", "참배길 찻집", (308.5, 183.7), None)]
out = []
for name, note, tgt, at in T:
    if at:
        p = Point(at); p = inner.exterior.interpolate(0) if False else p
        best = min(((inner.distance(Point(at+ (0,)) if False else Point(at)), at),))
        x, y = at
        if not inner.contains(Point(x, y)):
            from shapely.ops import nearest_points
            q = nearest_points(inner, Point(x, y))[0]; x, y = q.x, q.y
        look = (x + 20, y + 10)
    else:
        tx, ty = tgt; best = None
        for r in (12, 15, 18, 22, 26, 30):
            for a in range(0, 360, 10):
                x = tx + r * math.cos(math.radians(a)); y = ty + r * math.sin(math.radians(a))
                pt = Point(x, y)
                if inner.contains(pt):
                    s = inner.boundary.distance(pt) - 0.05 * r
                    if best is None or s > best[0]: best = (s, x, y)
            if best and best[0] > 0.3: break
        _, x, y = best
        look = (tx, ty)
    z = float(np.ravel(G.z(x, y, smooth=False))[0])
    lz = float(np.ravel(G.z(look[0], look[1], smooth=False))[0]) + 3.0
    out.append({"name": name, "note": note, "pos": [round(x, 1), round(y, 1), round(z + 1.6, 2)],
                "look": [round(look[0], 1), round(look[1], 1), round(lz, 2)]})
doc = {"_설명": "v11 마을(--world=v11) fps 재는 자리. 좌표 = 설계 m(x 동, y 북, z 위; 눈 = 땅 + 1.6). tools/plan11 의 1 m 실측 땅과 골목 다각형에서 뽑음. 자리를 바꾸면 이름을 새로.", "spots": out}
json.dump(doc, open('../../game10/bench_spots_v11.json', 'w'), ensure_ascii=False, indent=1)
for o in out: print(o)
