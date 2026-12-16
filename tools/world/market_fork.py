"""아침 시장에서 선로 쪽으로 오르는 마지막 갈림길. 두 집 모서리를 따라 배수한다."""
import json
import numpy as np
from shapely import Polygon, box, constrained_delaunay_triangles, contains_xy, get_coordinates, get_parts
from descent import project

# B2432 북동쪽 벽, B2431 현관, B2430 상점 뒷벽. 벽 아래로 4~8cm 물린다.
FORK = Polygon([(212.08,41.79),(213.22,40.50),(220.13,32.66),(221.37,33.13),
                (223.94,33.91),(223.41,36.01),(230.76,38.07),(230.31,39.82),
                (230.98,41.86),(230.71,44.72),(221.87,41.37),(222.15,39.28),
                (217.18,38.75),(212.5,43.36),
                (211.55,43.765),(210.24,42.50),(211.63,41.46)])
# 선로 옆 보도 끝에 4cm 정도 물리고, 골목으로 들어갈 때 6cm를 완만하게 내린다.
STATIONS = [210.,211.55,212.48,213.55,215.65,218.7,222.4,226.,229.,231.]
LEVELS = [3.137,3.137,3.076,3.079,3.155,3.231,3.232,3.249,3.244,3.238]


def seat(kind,pos):
    if kind not in ('T_ground','W_kiso','R_informal'):
        return pos
    x,h,z = pos.T
    ids = np.flatnonzero((x>209)&(x<232)&(z< -32)&(z> -46)&(h>3.))
    if not len(ids):
        return pos
    ids = ids[contains_xy(FORK.buffer(.23),x[ids],-z[ids])]
    out = pos.copy()
    out[ids,1] = np.minimum(h[ids],np.interp(x[ids],STATIONS,LEVELS)-.052)
    return out


def paving():
    # 기울기가 바뀌는 선에서 자른 뒤 삼각형을 나눈다. 보행 격자도 같은 윗면을 읽는다.
    pieces = []
    sides = []
    for a,b in zip(STATIONS,STATIONS[1:]):
        area = FORK.intersection(box(a,32,b,46))
        triangles = get_parts(constrained_delaunay_triangles(area))
        top = get_coordinates(triangles).reshape(-1,4,2)[:,:3].copy()
        rev = np.linalg.det(top[:,1:]-top[:,:1])<0
        top[rev] = top[rev,::-1]
        x,y = top.reshape(-1,2).T
        pieces.append(np.column_stack([x,np.interp(x,STATIONS,LEVELS),-y]).reshape(-1,3,3))
        for part in get_parts(area):
            ring = get_coordinates(part.exterior)
            if not part.exterior.is_ccw:
                ring = ring[::-1]
            x,y = ring.T
            edge = np.column_stack([x,np.interp(x,STATIONS,LEVELS),-y])
            for u,v in zip(edge,edge[1:]):
                if u[0]==v[0] and u[0] in STATIONS:
                    continue
                drop = np.array([0,.43,0])
                sides.extend([[u,u-drop,v],[v,u-drop,v-drop]])
    top = np.concatenate(pieces)
    tri = np.concatenate([top,sides])
    n = np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0])
    n /= np.linalg.norm(n,axis=1,keepdims=True)
    p = tri.reshape(-1,3).astype('f')
    yield 'R_roji',[.66,.639,.585],p,n.repeat(3,axis=0).astype('f'),p[:,::2]*.59,np.arange(len(p)).reshape(-1,3)
    # 가장 좁은 집 사이에서는 덮개를 벽 쪽으로 붙인다.
    for line in [[(212.54,41.68),(215.48,38.345),(219.94,33.29)],
                 [(223.03,36.22),(226.88,37.31),(230.31,38.27)]]:
        yield project(top,np.array(line),.112)

def verge(path):
    rows = json.loads(path.read_text())
    keep = []
    for row in rows:
        kind,x,_,z,scale,_ = row
        if 210<x<231 and -45<z<-32 and contains_xy(FORK,x,-z):
            if kind=='sedge':
                continue
            # 포장 한복판에 있던 두 관목은 시장 흙길 감나무와 울타리 뒤로 옮긴다.
            if kind=='shrub':
                row[1:5] = [223.58,2.81,-24.31,scale*.73] if x<227 else [226.45,2.62,-14.95,scale*.82]
        keep.append(row)
    path.write_text(json.dumps(keep,separators=(',',':')))
