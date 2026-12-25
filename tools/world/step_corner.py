"""돌계단 어귀 흰 3층집과 낮은 가게 세 채(N365). 옛 집 B2303·B2304·B2316과 처마 B2302를 걷는다.

새 집은 game/world/districts/west/StepCorner.gd가 짓는다. 땅과 뒤쪽 비탈은 그대로 둔다.
"""
import json
from functools import cache

import numpy as np
from shapely import contains_xy
from shapely.geometry import Polygon,box
from shapely.ops import unary_union

import garage_row

HOMES = ('B2303','B2304','B2316')
ROOFS = ('B2302',)
# 새 집 네 채와 돌계단이 덮는 자리 (x, z)
# 돌계단 자리 (x0, x1, 북쪽 시작, 끝)
LANE = [(49.10,53.62,25.76,33.95),(51.40,53.30,33.95,35.75)]
PLOTS = unary_union([box(33.,-34.2,49.4,-24.6),box(50.6,-34.,53.7,-26.6)])


@cache
def site():
    town = json.loads(garage_row.MAP.read_text())
    rows = [Polygon(h['poly']) for h in town['houses'] if h['id'] in HOMES]
    rows += [Polygon(c['poly']) for c in town['canopies'] if c['id'] in ROOFS]
    return unary_union(rows).buffer(.95)


def clear(name,pos,tri):
    if not len(tri) or not name.startswith(('H_','B_')):
        return tri
    q = pos[tri]
    ids = np.flatnonzero(((q[:,:,0]>33.)&(q[:,:,0]<51.)&(q[:,:,2]>-37.5)&(q[:,:,2]<-23.5)).all(1))
    if not len(ids):
        return tri
    keep = np.ones(len(tri),bool)
    keep[ids[garage_row.whole(q[ids],site())]] = False
    return tri[keep]


def lay(name,pos,normals,uv,tri,cut):
    """돌계단 어귀의 옛 포장과 비탈을 네모로 도려낸다. 새 땅은 StepCorner.gd가 깐다."""
    if name.startswith(('H_','B_')):
        return pos,normals,uv,tri
    return cut(pos,normals,uv,tri,LANE)


def weed(path):
    rows = json.loads(path.read_text())
    keep = [r for r in rows if not contains_xy(PLOTS,r[1],r[3])]
    print('[town12] 돌계단 어귀 새 집 자리의 식물',len(rows)-len(keep),'포기 제거')
    path.write_text(json.dumps(keep,separators=(',',':')))
