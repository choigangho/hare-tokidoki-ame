"""덮밥집 서쪽 세 집(N362). 옛 가게 B2311·B2312·B2314와 1 m 높은 앞마루, 집터를 걷는다.

새 집은 game/world/districts/west/GarageRow.gd가 길 높이에 짓는다. 뒤쪽 흙비탈과 옆집은 그대로 둔다.
"""
import json
from functools import cache
from pathlib import Path

import numpy as np
import shapely
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from shapely.geometry import Polygon,box
from shapely.ops import unary_union

HOMES = ('B2311','B2312','B2314')
MAP = Path(__file__).resolve().parents[2]/'game/assets/map/world_v11.json'


@cache
def site():
    """세 집의 윤곽. 이웃한 B2313과 B2315 쪽으로는 넓히지 않는다."""
    near = (*HOMES,'B2313','B2315')
    rows = {h['id']:Polygon(h['poly']) for h in json.loads(MAP.read_text())['houses'] if h['id'] in near}
    lots = unary_union([rows[key] for key in HOMES])
    # 앞으로 길게 내민 차양까지 든다.
    return lots.buffer(.62).union(box(53.3,26.2,72.45,28.6)).difference(unary_union([rows['B2313'],rows['B2315']]).buffer(.12))


def whole(p,wide):
    """실외기처럼 여러 면이 한 벌인 물건을 쪼개지 않도록, 이어진 덩어리가 통째로 wide 안에 든 면만 고른다."""
    inside = shapely.contains_xy(wide,p[:,:,0],-p[:,:,2]).all(1)
    _,spot = np.unique(np.round(p.reshape(-1,3),3),axis=0,return_inverse=True)
    spot = spot.reshape(-1,3)
    link = coo_matrix((np.ones(2*len(p)),(np.r_[spot[:,0],spot[:,0]],np.r_[spot[:,1],spot[:,2]])),shape=(spot.max()+1,)*2)
    part = connected_components(link,directed=False)[1][spot[:,0]]
    return (np.bincount(part,~inside)==0)[part]


def clear(name,pos,tri):
    if not len(tri) or not name.startswith(('H_','B_','W_','T_terrace')):
        return tri
    q = pos[tri]
    near = ((q[:,:,0]>52.5)&(q[:,:,0]<73.4)&(q[:,:,2]>-41.5)&(q[:,:,2]<-26.2)).all(1)
    if not near.any():
        return tri
    wide = site()
    ids = np.flatnonzero(near)
    p = q[ids]
    if name.startswith(('H_','B_')):
        gone = whole(p,wide)
    else:
        # 집터와 앞 축대만 걷는다. 뒤 비탈을 받치는 높은 담은 남긴다.
        c = p.mean(1)
        gone = shapely.contains_xy(wide.union(box(53.0,26.2,72.55,28.6)),c[:,0],-c[:,2])&(p[:,:,1].max(1)<4.2)
    keep = np.ones(len(tri),bool)
    keep[ids[gone]] = False
    return tri[keep]
