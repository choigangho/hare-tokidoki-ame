"""기와 골목 서쪽. B2282 기초를 돌아 높은 쪽 산책로와 잇는 돌계단."""
from functools import lru_cache
import json
import numpy as np
from shapely import Polygon, union_all
import bay_stairs
import east_climb
from north_loop import stone_faces


@lru_cache(maxsize=1)
def courses():
    # 높은 집 쪽과 골짜기 쪽 가장자리를 따로 정해 안쪽 꺾임에서도 충분한 폭을 남긴다.
    stations = [
        (98.68,101.15,98.62,99.96,39.95,0),
        (98.17,100.90,98.28,99.59,39.97,0),
        (97.76,100.85,97.53,99.15,39.99,0),
        (97.35,101.03,96.83,99.36,40.01,0),
        (96.74,101.63,95.58,100.44,40.04,0),
        (94.42,103.89,93.19,102.67,40.12,0),
        (92.11,106.14,90.90,104.94,41.82,10),
        (91.52,106.86,89.95,105.55,41.86,0),
        (90.62,107.60,89.40,106.55,41.81,0),
        (89.24,107.97,88.83,106.34,41.88,0),
        (87.25,108.34,86.93,106.71,41.92,0),
        (83.10,109.36,82.78,107.66,41.82,0),
        (80.70,109.38,80.7,107.68,41.78,0),
        (78.45,109.42,78.2,107.76,41.61,0),
        (77.55,109.71,76.57,108.03,41.45,0),
        (76.55,110.12,75.61,109.05,41.30,0),
        (75.68,111.01,74.72,109.98,41.17,0),
        (74.72,112.17,73.96,111.01,41.09,0)]
    rows = []
    start = np.array(stations[0][:4]).reshape(2,2)
    base = stations[0][4]
    for x,y,u,v,z,count in stations[1:]:
        end = np.array([[x,y],[u,v]])
        n = count or max(1,int(np.ceil(np.linalg.norm((end-start).mean(0))/.43)))
        cuts = np.linspace(start,end,n+1)
        heights = np.linspace(base,z,n+1)
        for a,b,h,k in zip(cuts,cuts[1:],heights,heights[1:]):
            if not Polygon([*a,*b[::-1]]).is_valid:
                raise ValueError('윗길 모서리 교차')
            rows.append((a,b,h,k,bool(count)))
        start,base = end,z
    return rows


def area():
    return union_all([Polygon([*a,*b[::-1]]) for a,b,*_ in courses()])


def info():
    data = bay_stairs.markers(courses())
    data['lane'] = 'ridge_link'
    # 낮은 쪽은 난간이 굽이를 돌아 윗참까지 이어지고 집 쪽은 계단만 짚는다.
    inner,outer = data['rails']
    # 두 길이 만나는 바깥 굽이는 계단 마지막 지주를 받아 돌아간다.
    outer[:2] = [[99.2434,99.8414,39.95],[98.71,99.64,39.96]]
    steps = [i for i,row in enumerate(courses()) if row[-1]]
    data['rails'] = [outer[:-1],inner[steps[0]-1:steps[-1]+2]]
    return data


@lru_cache(maxsize=1)
def profile():
    return bay_stairs.sample(courses())


def grade(name,v):
    if name not in ('T_ground','T_terrace','W_ishizumi','W_kiso','W_rc','W_kenchi'):
        return v
    x,h,z = v.T
    ids = np.flatnonzero((x>75)&(x<99)&(z<-98)&(z>-113))
    tree,width,level = profile()
    d,i = tree.query(np.c_[x[ids],-z[ids]])
    margin = .31 if name=='T_ground' else .15
    near = (d<width[i]+margin)&(i<tree.n-2)&(h[ids]>39.6)
    dst = ids[near]
    result = v.copy()
    result[dst,1] = np.minimum(h[dst],level[i[near]]-.16)
    if name=='T_ground':
        # 집터의 큰 흙 삼각형은 새 축대의 안쪽까지 내려서 돌출을 막는다.
        bank = (x>75.1)&(x<81.6)&(z<-108)&(z>-112.2)
        result[bank,1] = np.minimum(result[bank,1],41.02)
    return result


def corner():
    # B2282 앞. 두 길의 안쪽 변 사이에 남은 삼각형을 외벽 밑까지 받친다.
    a = np.array([[98.91,100.65],[98.12,101.41]])
    b = np.array([[99.73,101.49],[98.94,102.26]])
    return [(a,b,39.941,39.941,False)]


def pads():
    rows = courses()
    yield from east_climb.slabs(rows,depth=5.6)
    yield from east_climb.slabs(corner(),depth=1.35)
    # 두 골목 모서리가 맞물리는 난간 발밑을 받친다.
    a = np.array([[99.66,100.77],[99.23,99.55]])
    b = np.array([[98.24,100.86],[98.22,99.39]])
    yield from east_climb.slabs([(a,b,39.934,39.934,False)],depth=5.55)
    # B2279 외벽과 굽어진 길 사이에 하나의 집터를 만들어 기초 단면을 닫는다.
    bank = []
    for x,y,u,v in [(84.58,109.16,84.58,110.28),(83.1,109.37,83.1,110.86),
                    (81.1,109.39,81.1,111.56),(78.4,109.40,79.62,111.08),
                    (77.45,109.70,78.33,111.5),(76.53,110.14,77.54,111.91),
                    (75.7,111.07,76.93,112.13),(75.33,111.72,77.17,112.92),
                    (75.95,112.91,77.5,113.68)]:
        bank.append([[x,38.,-y],[x,42.016,-y],[u,42.016,-v],[u,38.,-v]])
    yield from stone_faces(np.array(bank))
    for side in (0,1):
        wall = []
        for edge,h in [(a,h) for a,_,h,_,_ in rows]+[(rows[-1][1],rows[-1][3])]:
            p = edge[side]
            normal = p-edge[1-side]
            normal /= np.linalg.norm(normal)
            def point(d,z):
                x,y = p+normal*d
                return [x,z,-y]
            width = .43 if side==0 and p[0]>77 else .16
            wall.append([point(-.06,h-5.9),point(-.06,h-.045),point(width,h-.045),point(width+.08,h-5.9)])
        yield from stone_faces(np.array(wall)[::1 if side==0 else -1])


def clear_verge(path):
    from shapely import Point
    cover = area().buffer(.04)
    plants = json.loads(path.read_text())
    plants = [r for r in plants if not (r[0] in ('sedge','shrub','ajisai') and
              74<r[1]<100 and 98<-r[3]<114 and cover.contains(Point(r[1],-r[3])))]
    path.write_text(json.dumps(plants,separators=(',',':')))
