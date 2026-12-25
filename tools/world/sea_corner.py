"""역 앞 모퉁이 생선가게(N382). 옛 집 B2417을 걷는다.

새 집은 game/world/districts/station/SeaCorner.gd가 짓는다. 땅과 옆집은 그대로 둔다.
"""
import json
from functools import cache

import numpy as np
from shapely.geometry import Polygon
from shapely.ops import unary_union

import garage_row

HOME = 'B2417'
NEXT = ('B2423','B2442')


@cache
def site():
    rows = {h['id']:Polygon(h['poly']) for h in json.loads(garage_row.MAP.read_text())['houses'] if h['id'] in (HOME,*NEXT)}
    return rows[HOME].buffer(.95).difference(unary_union([rows[key] for key in NEXT]).buffer(.05))


def clear(name,pos,tri):
    if not len(tri) or not name.startswith(('H_','B_')):
        return tri
    q = pos[tri]
    ids = np.flatnonzero(((q[:,:,0]>161.)&(q[:,:,0]<172.)&(q[:,:,2]>-1.)&(q[:,:,2]<9.)).all(1))
    if not len(ids):
        return tri
    keep = np.ones(len(tri),bool)
    keep[ids[garage_row.whole(q[ids],site())]] = False
    return tri[keep]
