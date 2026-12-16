"""서쪽 전망 굽이. 지도 도로 두 줄을 LN040에 잇고 LN102 가게 뒤로 계단을 낸다."""
from functools import lru_cache

import numpy as np
from scipy.spatial import cKDTree
from shapely import LineString, Polygon, union_all

import bay_stairs
import descent
import east_climb


def ridge(world):
    roads = {tuple(r['pts'][-1][:2]):r['pts'] for r in world['roads']}
    lower = roads[-1.46,195.56]
    upper = roads[25.36,213.87]
    return np.array(lower[lower.index([-14.86,171.27,49.75]):-1]+upper[:upper.index([20.84,193.11,67.76])+1])


@lru_cache(maxsize=1)
def courses():
    # B2242 뒤 모서리와 B2240 밑을 돌 때 높이 변화는 곧은 구간에 둔다.
    stops = [
        (2.99,160.55,1.57,160.38,45.86,0),
        (2.92,160.96,1.46,160.8,45.87,0),
        (2.49,162.01,1.06,161.85,46.38,3),
        (1.76,162.95,.77,162.13,46.38,0),
        (.45,163.49,-.03,162.31,46.38,0),
        (-1.69,164.02,-1.84,162.75,47.40,6),
        (-2.48,164.14,-2.45,162.85,47.40,0),
        (-6.77,164.02,-6.68,162.58,49.61,13),
        (-10.45,164.14,-10.61,162.53,49.67,0),
        (-11.39,164.62,-12.35,163.24,49.71,0),
        (-11.9,165.52,-13.38,164.85,49.73,0),
        (-12.94,168.91,-14.38,168.18,49.76,0),
        (-13.84,170.55,-15.07,169.54,49.77,0)]
    rows = []
    for (x,y,u,v,h,_),(X,Y,U,V,k,n) in zip(stops,stops[1:]):
        a,b = np.array([[x,y],[u,v]]),np.array([[X,Y],[U,V]])
        count = n or max(1,int(np.ceil(np.linalg.norm((a-b).mean(0))/.52)))
        edges = np.linspace(a,b,count+1)
        levels = np.linspace(h,k,count+1)
        for near,far,lo,hi in zip(edges,edges[1:],levels,levels[1:]):
            if not Polygon([*near,*far[::-1]]).is_valid:
                raise ValueError('서쪽 가게 뒤 층계참 교차')
            rows.append((near,far,lo,hi,bool(n)))
    return rows


def zone(world):
    path = ridge(world)
    apron = LineString([courses()[-1][1].mean(0),path[0,:2]]).buffer(.76)
    return union_all([LineString(path[:,:2]).buffer(1.26),apron]+
                     [Polygon([*a,*b[::-1]]) for a,b,*_ in courses()])


def grade(name,v):
    if name not in ('W_kiso','W_ishizumi','W_kenchi','T_ground','T_terrace','W_rc'):
        return v
    x,h,z = v.T
    ids = np.flatnonzero((x>-16)&(x<3.5)&(z<-160.08)&(z>-170.85))
    if not len(ids):
        return v
    rows = courses()
    mid = [((a+b)*.5).mean(0) for a,b,*_ in rows]
    d,i = cKDTree(mid).query(v[ids][:,[0,2]]*[1,-1])
    take = d<np.where(i<14,1.58,np.where(i<35,1.18,1.55))
    if name=="T_terrace":
        take |= (x[ids]<-10.6)&(d<2.16)
    if name.startswith("W_"):
        take |= (x[ids]<-13.35)&(d<2.55)&(z[ids]>-169.7)
    levels = np.array([h for a,b,h,*_ in rows])
    out = v.copy()
    out[ids[take],1] = np.minimum(h[ids[take]],levels[i[take]]-.19)
    # 차고 앞 옛 삼각형 대지의 돌출 부분을 새 골목의 바깥 비탈 아래로 묻는다.
    lip = (x<-13.5)&(x>-17.7)&(z<-163.8)&(z>-169.86)
    out[lip,1] = np.minimum(out[lip,1],49.13+.35*(x[lip]+13.5))
    return out


def info(world,source):
    data = bay_stairs.markers(courses())
    # 첫 참은 기존 가게의 문 앞이므로 가게 쪽 지주는 첫 단 코에서 시작한다.
    data['rails'][1] = data['rails'][1][1:]
    path = ridge(world)
    d = np.gradient(path[:,:2],axis=0)
    side = d[:,::-1]*[-1,1]/np.linalg.norm(d,axis=1,keepdims=True)
    # 바깥 비탈에만 난간을 세운다. 급한 안쪽 굽이는 머리 위 산길과 만나는 곳이다.
    posts = []
    for start,end,sign in [(0,31,1),(31,41,-1),(41,54,1),(54,72,-1)]:
        rail = path[start:end].copy()
        rail[:,:2] += sign*side[start:end]*1.11
        posts.extend(rail[:,:2])
        data['rails'].append(rail.tolist())
    levels = iter(descent.road_heights(source,posts,(-19,24,168,212)))
    for rail in data['rails'][2:]:
        for pt in rail:
            pt[2] = next(levels)[1]
    data['bank'] = [[r[1][0],-r[1][2],r[1][1]] for r in next(walls())[:18]]
    data.update(lane='west_loop',bend=path.tolist())
    return data


def walls():
    rows = courses()
    # 가게 뒤 층계참과 B2243의 3 m 높이 차를 따라 기초를 받친다.
    for first,last,tops in [(0,26,[(0,46.47),(3,48.04),(5,49.55),(14,49.55),(20,48.33),(26,49.02)]),
                            (38,55,[(38,49.79),(42,50.14),(51,50.15),(55,49.93)])]:
        wall = []
        for i in range(first,last+1):
            edge = rows[i-1][1] if i else rows[0][0]
            side = edge[0]-edge[1]
            side /= np.linalg.norm(side)
            front = edge[0]-side*.027
            back = edge[0]+side*(1.12 if first==0 else 1.43)
            top = np.interp(i,*zip(*tops))
            wall.append([[front[0],top-5,-front[1]],[front[0],top,-front[1]],
                         [back[0],top,-back[1]],[back[0],top-5,-back[1]]])
        yield np.array(wall)


def pads():
    from north_loop import stone_faces
    yield from east_climb.slabs(courses(),depth=4.6)
    for wall in walls():
        yield from stone_faces(wall)
