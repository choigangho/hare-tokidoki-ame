"""LN041. 신사 뒤 사거리 서쪽 참에서 북쪽 능선 갈림길까지."""
from functools import lru_cache
import numpy as np
from shapely import Polygon, contains_xy, union_all
import east_climb
import four_steps


@lru_cache(maxsize=1)
def ascent():
    # 오르막 오른쪽·왼쪽 끝. 첫 참은 LN028 끝에, 두 번째 참은 골목 출입구에 맞춘다.
    edge = [[284.30,269.42],[282.53,269.16]]
    out = []
    z = 36.61
    for right,left,top,count in [
        ([284.37,270.06],[282.53,269.88],36.64,0),
        ([284.20,273.68],[282.32,273.04],38.17,9),
        ([282.14,277.47],[280.32,276.47],39.72,9),
        ([281.49,278.68],[279.66,277.68],40.27,3),
        ([280.46,280.58],[278.59,279.62],40.54,2),
        ([279.91,281.66],[278.03,280.72],40.59,0),
        ([278.04,285.77],[276.09,284.91],43.75,18),
        ([277.73,286.46],[275.78,285.60],43.75,0),
        ([276.92,287.98],[275.14,287.41],45.16,8),
        ([276.10,289.39],[274.51,289.24],46.60,8),
    ]:
        out += four_steps.run(edge,[right,left],z,top,count)
        edge = [right,left]
        z = top
    return out


@lru_cache(maxsize=1)
def forks():
    # LN022·LN108은 정상에서 막히는 골목이므로 끝은 돌아설 만큼 평평하게 둔다.
    a = ascent()[-1][1]
    b = [[275.94,291.04],[274.42,290.98]]
    landing = four_steps.run(a,b,46.60,46.60,0)
    north = four_steps.run(b,[[275.68,292.89],[273.84,292.93]],46.60,47.40,5)
    north += four_steps.run(north[-1][1],[[275.92,294.13],[273.88,294.13]],47.4,47.4,0)
    west = four_steps.run([b[1],a[1]],[[272.43,290.25],[272.52,288.47]],46.6,47.54,6)
    west += four_steps.run(west[-1][1],[[271.14,290.27],[271.14,288.46]],47.54,47.54,0)
    return landing,north,west


@lru_cache(maxsize=1)
def courses():
    return ascent()+sum(forks(),[])


@lru_cache(maxsize=1)
def zone():
    return union_all([Polygon([*a,*b[::-1]]) for a,b,*_ in courses()])


def pads():
    # 계단 옆 아랫집 마당까지 드러나는 부분을 통째로 받친다.
    yield from east_climb.slabs(courses(),depth=5.8)


def trim(name,v,tri):
    if name not in ('R_conc_stair','T_ground','W_ishizumi','W_kenchi','W_kiso','R_roji','T_terrace'):
        return v,tri
    x,z,y = v.T
    y = -y
    near = (x>270.9)&(x<287.6)&(y>268.9)&(y<294.4)
    if not near.any():
        return v,tri
    if name=='R_conc_stair':
        # 예전 두 계단의 몸통 바닥과 18·33단 고유 표고. 겹치는 옆길은 보존한다.
        old = np.r_[36.49,40.24,np.linspace(36.79,39.72,19)[1:],np.linspace(40.54,46.05,34)[1:]]
        on = np.zeros(len(v),bool)
        on[near] = np.min(abs(z[near,None]-old),axis=1)<.00065
        on |= near & (x<276.6) & (y>287.4) & (z>46.12)
        # 사거리 아래에 남은 구 계단의 바깥 모서리.
        on |= (x>284.5)&(x<287.5)&(y>268.)&(y<270.6)&(z<=36.18)
        return v,tri[~on[tri].all(1)]
    if name=='W_kiso':
        # 아랫집의 기초 갓이 높이 2.3 m의 삼각형으로 들린 모서리를 마당에 맞춘다.
        fix = (x>286.38)&(x<288.5)&(y>269.8)&(y<271.55)&(z>34.90)
        if fix.any():
            v = v.copy()
            v[fix,1] = 34.90
    if name.startswith('W_'):
        ids = np.where(near[tri].any(1))[0]
        pts = v[tri[ids]].mean(1)
        remove = contains_xy(zone().buffer(.09),pts[:,0],-pts[:,2])
        return v,np.delete(tri,ids[remove],axis=0)
    ids = np.where(near)[0]
    ids = ids[contains_xy(zone().buffer(.12),x[ids],y[ids])]
    if not len(ids):
        return v,tri
    rows = ascent()
    along = [a[:,1].mean() for a,b,*_ in rows]
    levels = [h for a,b,h,*_ in rows]
    out = v.copy()
    out[ids,1] = np.minimum(z[ids],np.interp(y[ids],along,levels)-.18)
    return out,tri


def info():
    rows = ascent()
    rails = [[],[]]
    lips = []
    walk = []
    for a,b,z,h,step in rows:
        delta = a[1]-a[0]
        side = delta/np.linalg.norm(delta)
        for i in range(2):
            rails[i].append([*(a[i]+side*(.115 if i==0 else -.115)),z+.5*(h-z)])
        if step:
            lips.append([*(a[0]+side*.16),h,*(a[1]-side*.16),h,side[1],-side[0]])
        walk.append([*((a+b)*.5).mean(0),h if step else (h+z)*.5])
    for i in range(2):
        rails[i].append([*b[i],h])
    landing,north,west = forks()
    # 윗참 오른쪽은 북쪽 가지로, 왼쪽은 서쪽 가지로 꺾고 두 길 사이도 잇는다.
    routes = []
    for branch in (north,west):
        route = []
        edge = [[],[]]
        for a,b,z,h,step in branch:
            side = (a[1]-a[0])/np.linalg.norm(a[1]-a[0])
            if step:
                lips.append([*(a[0]+side*.16),h,*(a[1]-side*.16),h,side[1],-side[0]])
            route.append([*((a+b)*.5).mean(0),h])
            for i in range(2):
                edge[i].append([*(a[i]+side*(.115 if i==0 else -.115)),(z+h)*.5])
        for i in range(2):
            edge[i].append([*(b[i]+side*(.115 if i==0 else -.115)),h])
        rails.append(edge[0]+edge[1][::-1])
        routes.append(route)
    rails[0][0] = [284.30,269.31,36.58]
    rails[0].append(rails[2][0])
    rails[1][-1] = rails[3][-1]
    rails[2][-1] = rails[3][0]
    walk.append([*((landing[0][0]+landing[0][1])*.5).mean(0),46.6])
    return dict(forks=routes,lane='LN041',rails=rails,lips=lips,rise_walk=walk)


def beds():
    # 아래쪽 양쪽 절개면과 옹벽 사이. 보행 공간을 침범하지 않고 계단 옆을 흙으로 채운다.
    from shapely import box
    cut = zone().union(four_steps.zone()).buffer(-.035)
    return [(shape.difference(cut),h) for shape,h in [
        (box(281.4,268.97,287.8,273.34),34.73),
        (Polygon([(281.41,269.34),(283,269.32),(283,273.52),(282,274.2),(281.32,272.13)]),36.56),
        (Polygon([(283.83,269.16),(286.96,269.08),(287.34,270.05),(285.14,273.24),(283.62,274.63)]),35.58),
        (Polygon([(284,269.44),(285.44,269.39),(286.36,270.04),(285.07,272.08),(283.8,273.21)]),36.39),
        (Polygon([(282.31,270.54),(282.87,270.54),(282.6,273.81),(281.49,273.22)]),37.02),
    ]]


def garden(path):
    import json
    from shapely import Point
    plants = json.loads(path.read_text())
    rng = np.random.default_rng(41028)
    plots = beds()
    for shape,h in plots[1:]:
        x0,y0,x1,y1 = shape.bounds
        for i in range(58):
            x,y = rng.uniform([x0,y0],[x1,y1])
            p = Point(x,y)
            if not shape.contains(p) or shape.boundary.distance(p)<.13:
                continue
            if any(other.contains(p) and high>h for other,high in plots):
                continue
            plants.append(['ajisai' if i%5==1 else 'sedge',round(x,3),h-.04,round(-y,3),
                           round(rng.uniform(.7,1.04),3),float(rng.uniform(-3,3))])
    plants.extend([['shrub',284.92,36.33,-270.32,.86,1.4],['shrub',285.34,36.34,-270.68,.75,2.9]])
    path.write_text(json.dumps(plants,separators=(',',':')))
