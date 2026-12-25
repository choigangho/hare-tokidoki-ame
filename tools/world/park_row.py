"""큰길 서쪽 끝 다섯 집(N366·N369·N370). 옛 집 B2293·B2294·B2296·B2298·B2299를 걷는다.

새 집은 game/world/districts/west/ParkRow.gd가 짓는다. 땅과 뒷골목, 옆집은 그대로 둔다.
"""
import json
from functools import cache

import numpy as np
from shapely.geometry import Polygon,box
from shapely.ops import unary_union

import garage_row

HOMES = ('B2293','B2294','B2296','B2298','B2299')


@cache
def site():
    """다섯 집의 윤곽. 이웃한 B2292·B2303 쪽으로는 넓히지 않는다."""
    rows = {h['id']:Polygon(h['poly']) for h in json.loads(garage_row.MAP.read_text())['houses'] if h['id'] in (*HOMES,'B2292','B2295','B2303')}
    lots = unary_union([rows[key] for key in HOMES])
    # 처마와 앞으로 내민 차양까지 든다.
    wide = lots.buffer(.9).union(box(-3.6,23.6,33.2,27.)).difference(unary_union([rows[key] for key in ('B2292','B2295','B2303')]).buffer(.12))
    # B2296 뒷벽은 B2292 모서리와 한 뼘 겹친다.
    return wide.union(lots.buffer(.2))


def clear(name,pos,tri):
    if not len(tri) or not name.startswith(('H_','B_')):
        return tri
    q = pos[tri]
    ids = np.flatnonzero(((q[:,:,0]>-4.4)&(q[:,:,0]<34.)&(q[:,:,2]>-45.)&(q[:,:,2]<-23.5)).all(1))
    if not len(ids):
        return tri
    keep = np.ones(len(tri),bool)
    keep[ids[garage_row.whole(q[ids],site())]] = False
    return tri[keep]
