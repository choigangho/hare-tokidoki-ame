"""항구 내리막 막다른 끝과 LN130의 넓은 디딤판을 잇는 창작 샛계단."""
from functools import lru_cache
import numpy as np
from shapely import Polygon, points, distance, contains_xy
from scipy.spatial import cKDTree
import piano_lane
import east_climb


def junction(path):
    rows = piano_lane.stairs(path)
    return next(i for i,(a,b,h,k,_) in enumerate(rows) if abs(k-14.7075)<.001)


@lru_cache(maxsize=2)
def courses(path):
    a,b,_,top,_ = piano_lane.stairs(path)[junction(path)]
    # 처음에는 목조집과 나란히 오르고, 두 번째 참에서 산 쪽으로 방향을 튼다.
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


def pads(path):
    yield from east_climb.slabs(courses(path),depth=4.6)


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


def details(path):
    rows = courses(path)
    lips,walk = [],[]
    rails = [[],[]]
    for a,b,h,k,step in rows:
        cross = a[1]-a[0]
        cross /= np.linalg.norm(cross)
        if step:
            lips.append([*(a[0]+cross*.12),k,*(a[1]-cross*.12),k,cross[1],-cross[0]])
        for side in range(2):
            rails[side].append([*(a[side]+cross*(.09 if not side else -.09)),(h+k)*.5])
        walk.append([*((a+b)*.5).mean(0),k])
    # 위층 계단 난간의 양 끝점까지 손잡이를 이어 붙인다.
    rail = piano_lane.info(path)['rails'][0]
    i = junction(path)
    rails[0].append(rail[i+1])
    rails[1].append(rail[i])
    for side,line in enumerate(rails):
        posts = [line[0]]
        for left,right in zip(line,line[1:]):
            if np.linalg.norm(np.subtract(right,left))>1.4:
                posts.append(np.mean([left,right],axis=0).tolist())
            posts.append(right)
        rails[side] = posts
    return dict(lane='port_link',rails=rails,lips=lips,walk=walk,bank=bank(path).tolist())


def bank(path):
    # 돌담을 길 가장자리에서 물린다. 낮은 쪽의 보행 진입부와 위쪽 계단참은 비운다.
    line = []
    for i,(a,b,h,k,step) in enumerate(courses(path)):
        normal = a[0]-a[1]
        normal /= np.linalg.norm(normal)
        height = np.interp(i,[0,1,6,7,13,15,17],[1.17,1.47,1.82,1.83,1.54,1.38,.78])
        line.append([*(a[0]+.18*normal),h+height,*normal])
    return np.array(line)


def clear(trees,path):
    shape = corridor(path)[0].buffer(.32)
    xy = np.array([[r[1],-r[3]] for r in trees])
    keep = [row for row,inside in zip(trees,contains_xy(shape,*xy.T)) if not inside]
    rng = np.random.default_rng(13031)
    edge = bank(path)
    for i,(a,b) in enumerate(zip(edge,edge[1:])):
        length = np.linalg.norm(a[:2]-b[:2])
        count = round(6*length)
        for t in (np.arange(count)+.5)/count:
            x,y,h,nx,ny = (1-t)*a+t*b
            depth = rng.uniform(.24,.55)
            species = 'fern' if rng.random()<.63 else 'sedge'
            if i in (0,1,5,6,11,14) and abs(t-.5)<.14:
                species = 'ajisai'
            scale = rng.uniform(.8,1.25)
            keep.append([species,x+nx*depth,h-.13,-y-ny*depth,scale,rng.uniform(-3,3)])
    return keep
