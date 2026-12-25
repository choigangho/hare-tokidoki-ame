"""흰 기와집과 흙 벼랑 사이의 골. 사진에 없던 창작 샛계단은 걷고, 그 자리로 낮춘 땅만 남긴다(2026-12-25 사용자)."""
from functools import lru_cache
import numpy as np
from shapely import Polygon, points, distance, contains_xy
from scipy.spatial import cKDTree
import piano_lane


def junction(path):
    rows = piano_lane.stairs(path)
    return next(i for i,(a,b,h,k,_) in enumerate(rows) if abs(k-14.7075)<.001)


@lru_cache(maxsize=2)
def courses(path):
    a,b,_,top,_ = piano_lane.stairs(path)[junction(path)]
    def section(x,y,slope):
        return np.array([x,y])+np.outer([.81,-.81],[slope,1.])/np.hypot(1,slope)
    start = 12.39
    rise = (top-start)/14
    stations = [(np.array([[11.94,57.53],[11.91,56.2]]),0),
                (section(10.78,57.55,.25),0),
                (section(8.42,58.14,.25),5),
                (section(6.75,58.56,.26),5),
                (section(4.34,59.32,.42),11),
                (section(3.21,59.87,.54),11),
                (section(2.03,60.61,.69),14),
                (np.array([b[0],a[0]]),14)]
    rows = []
    for (first,i),(last,j) in zip(stations,stations[1:]):
        edges = np.linspace(first,last,max(1,j-i)+1)
        for n,(left,right) in enumerate(zip(edges,edges[1:])):
            if np.linalg.norm(right-left,axis=1).min()<.26:
                raise ValueError('항구 샛계단 안쪽 디딤 폭 확인')
            h = start+(i+n)*rise
            rows.append((left,right,h,h+(rise if j>i else 0),j>i))
    return rows


@lru_cache(maxsize=2)
def corridor(path):
    rows = courses(path)
    edges = np.array([r[0] for r in rows]+[rows[-1][1]])
    shape = Polygon(np.vstack([edges[:,0],edges[::-1,1]]))
    samples = []
    for a,b,h,k,_ in rows:
        for f in np.linspace(0,1,13):
            samples.append([*((1-f)*a+f*b).mean(0),h+f*(k-h)])
    samples = np.array(samples)
    return shape,cKDTree(samples[:,:2]),samples[:,2]


def grade(path,kind,v):
    if kind=='R_asphalt':
        # 첫 참 북쪽 모서리의 포장이 디딤판을 뚫지 않게 한 줄만 낮춘다.
        x,h,z = v.T
        corner = (abs(x-12)<.005)&(z< -57.6)&(z> -57.75)&(h>12.4)
        v = v.copy()
        v[corner,1] = 12.374
        return v
    if kind not in ('T_ground','W_ishizumi','W_kenchi','W_kiso'):
        return v
    x,h,z = v.T
    ids = np.flatnonzero((x>-.9)&(x<14)&(z<-55)&(z>-64)&(h>10))
    if not len(ids):
        return v
    shape,tree,heights = corridor(path)
    xy = v[ids,::2]*[1,-1]
    gap = distance(shape,points(xy))
    limit = .88 if kind=='T_ground' else .24
    hit = (gap<limit)|((kind=="T_ground")&(xy[:,0]<3.1)&(gap<1.34))
    v = v.copy()
    _,idx = tree.query(xy[hit])
    v[ids[hit],1] = np.minimum(h[ids[hit]],heights[idx]-.23)
    return v


def clear(trees,path):
    """골의 옛 풀을 걷는다. 덤불은 ShadeFoot.gd가 심는다."""
    shape = corridor(path)[0].buffer(.32)
    xy = np.array([[r[1],-r[3]] for r in trees])
    return [row for row,inside in zip(trees,contains_xy(shape,*xy.T)) if not inside]
