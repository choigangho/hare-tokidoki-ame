"""공원 앞 삼거리 모퉁이(N363·N356·N375·N385). 옛 집 B2289·B1656과 문 앞 돌계단, 빈터의 나무를 걷는다.

새 집은 game/world/districts/west/ParkCorner.gd가 짓는다. 땅과 피아노 교실 골목은 그대로 둔다.
"""
import json
from functools import cache

import numpy as np
from shapely import contains_xy
from shapely.geometry import Polygon
from shapely.ops import unary_union

import garage_row

HOMES = ('B2289','B1656')
# 골목 쪽 문 앞 돌계단과 낮은 축대 (x, 북쪽)
STOOP = Polygon([(-23.4,31.6),(-22.9,30.4),(-16.6,27.6),(-16.2,28.6),(-19.5,30.4),(-20.4,33.0)])
# 새 집 다섯 채와 저택 마당이 덮는 자리 (x, z)
PLOTS = unary_union([
    Polygon([(-16.3,-23.0),(-28.6,-28.7),(-32.5,-20.5),(-27.4,-6.5),(-34.5,4.6),(-45.,-2.),(-37.,-14.),(-32.,-27.),(-27.,-28.4),(-33.6,4.2)]).convex_hull,
    Polygon([(-11.4,-26.),(-7.6,-38.9),(-10.,-41.6),(-14.2,-44.2),(-20.,-36.5),(-25.6,-38.6),(-26.1,-32.3)])])


@cache
def site():
    rows = [Polygon(h['poly']) for h in json.loads(garage_row.MAP.read_text())['houses'] if h['id'] in HOMES]
    return unary_union(rows).buffer(.95)


def clear(name,pos,tri):
    if not len(tri) or not name.startswith(('H_','B_','W_','T_terrace','R_conc_stair')):
        return tri
    q = pos[tri]
    ids = np.flatnonzero(((q[:,:,0]>-24.)&(q[:,:,0]<-6.5)&(q[:,:,2]>-46.)&(q[:,:,2]<-24.5)).all(1))
    if not len(ids):
        return tri
    p = q[ids]
    if name.startswith(('H_','B_')):
        gone = garage_row.whole(p,site())
    else:
        c = p.mean(1)
        gone = contains_xy(STOOP,c[:,0],-c[:,2])&(p[:,:,1].max(1)<3.9)
    keep = np.ones(len(tri),bool)
    keep[ids[gone]] = False
    return tri[keep]


def weed(path):
    rows = json.loads(path.read_text())
    keep = [r for r in rows if not contains_xy(PLOTS,r[1],r[3])]
    print('[town12] 공원 앞 삼거리 새 집 자리의 식물',len(rows)-len(keep),'포기 제거')
    path.write_text(json.dumps(keep,separators=(',',':')))
