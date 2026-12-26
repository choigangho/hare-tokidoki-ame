"""골함석집 옆 주차장 오른쪽 집(N344·N338)의 옛 몸채 B2402 를 걷는다.

새 옆벽은 game/world/districts/west/NorthRow.gd 의 white_flank, 앞면은 station/PaperToys.gd 의 bindery_front 가 짓는다.
땅과 뒤 비탈은 그대로 둔다.
"""
import json
from functools import cache

import numpy as np
from shapely.geometry import Polygon

import garage_row

HOME = 'B2402'


@cache
def site():
    """처마까지 드는 집 윤곽과, 뒤에 40cm 떨어져 서서 남길 B2399 의 둘레."""
    rows = {h['id']:Polygon(h['poly']) for h in json.loads(garage_row.MAP.read_text(encoding='utf-8'))['houses'] if h['id'] in (HOME,'B2399')}
    return rows[HOME].buffer(1.2),rows['B2399'].buffer(.2)


def clear(name,pos,tri):
    if not len(tri) or not name.startswith(('H_','B_')):
        return tri
    q = pos[tri]
    wide,behind = site()
    x0,y0,x1,y1 = wide.bounds
    ids = np.flatnonzero(((q[:,:,0]>x0)&(q[:,:,0]<x1)&(-q[:,:,2]>y0)&(-q[:,:,2]<y1)).all(1))
    if not len(ids):
        return tri
    keep = np.ones(len(tri),bool)
    gone = np.zeros(len(tri),bool)
    gone[ids[garage_row.whole(q[ids],wide)&~garage_row.whole(q[ids],behind)]] = True
    if name=='H_ac':
        # 상자 하나가 삼각형 열 장. 실외기는 몸통과 배관 세 상자가 한 벌이라 함께 걷거나 함께 남긴다(utilities.py).
        boxes = q.reshape(-1,10,3,3)
        wide = np.linalg.norm(boxes[:,0,1]-boxes[:,0,0],axis=1)
        gone = gone.reshape(-1,10).all(1)
        for j in np.flatnonzero(abs(wide-.8)<.001):
            gone[j:j+4] = gone[j]
        gone = gone.repeat(10)
    keep[gone] = False
    return tri[keep]
