"""역 앞 모퉁이 생선가게(N382). 옛 집 B2417을 걷는다.

새 집은 game/world/districts/station/SeaCorner.gd가 짓는다. 땅과 옆집은 그대로 둔다.
가게 줄(N376) 범포점의 새 앞면 앞으로 나와 있던 옛 줄무늬 차양과 진열대도 함께 걷는다.
"""
import json
from functools import cache

import numpy as np
from shapely.geometry import Polygon
from shapely.ops import unary_union

import garage_row

HOME = 'B2417'
NEXT = ('B2423','B2442')
# ShoreRow.gd 의 원점과 가게 앞면 방향
ROW = np.array([183.795,2.96,-15.52])
ALONG = np.array([-.672436,0.,.740156])
OUT = np.array([-ALONG[2],0.,ALONG[0]])


@cache
def site():
    rows = {h['id']:Polygon(h['poly']) for h in json.loads(garage_row.MAP.read_text())['houses'] if h['id'] in (HOME,*NEXT)}
    return rows[HOME].buffer(.95).difference(unary_union([rows[key] for key in NEXT]).buffer(.05))


def clear(name,pos,tri):
    if not len(tri) or not name.startswith(('H_','B_')):
        return tri
    q = pos[tri]-ROW
    x,y,z = q@ALONG,q[:,:,1],q@OUT
    old = ((x>3.)&(x<8.45)&(y<3.95)&(z>-.12)&(z<1.5)).all(1)&(z>.10).any(1)
    tri = tri[~old]
    if not len(tri):
        return tri
    q = pos[tri]
    ids = np.flatnonzero(((q[:,:,0]>161.)&(q[:,:,0]<172.)&(q[:,:,2]>-1.)&(q[:,:,2]<9.)).all(1))
    if not len(ids):
        return tri
    keep = np.ones(len(tri),bool)
    keep[ids[garage_row.whole(q[ids],site())]] = False
    return tri[keep]
