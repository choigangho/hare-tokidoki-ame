"""아침 시장에서 선로 쪽으로 오르는 마지막 갈림길. 두 집 모서리를 따라 배수한다."""
import json
import numpy as np
from shapely import LineString, Polygon, box, constrained_delaunay_triangles, contains_xy, get_coordinates, get_parts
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


# B2432 남쪽의 좁은 골목이 시장 공터에 닿는 자리. 흙단 두 모서리를 함께 덮는다.
# 미닫이 뒷길은 두 집 사이로만 연다. 동쪽 끝에서는 시장의 나무 울타리 안쪽을 따른다.
BACK = Polygon([(199.42,19.8),(201.99,13.43),(204.3,13.83),(213.58,16.95),
                (214.35,14.94),(216.85,16.82),(218.24,19.39),(221.77,21.38),
                (221.74,25.25),(214.5,24.81),(207.03,19.6),(201.19,21.22)])
TURN = Polygon([(201.59,18.24),(202.94,18.53),(203.92,16.25),(204.63,16.55),
                (205.02,15.06),(203.88,14.61),(202.86,14.23)])
EXIT = Polygon([(209.36,20.58),(211.91,20.11),(212.45,21.29),(213.46,21.83),
                (213.53,24.48),(212.46,25.53),(209.29,22.72)])
EXIT_X = [209.,209.55,212.27,213.6]
EXIT_H = [3.057,3.057,3.205,3.197]


# 폭 2.8 m의 옛길에서 바다가 보이는 두 건물 사이를 지나 해안도로로 나간다.
NET_PATH = [(187.53,4.18),(187.91,2.51),(188.28,.83),(188.94,-.89),
            (189.86,-2.51),(190.65,-4.11),(191.34,-6.02),(191.65,-7.74),
            (192.03,-9.87),(192.26,-11.95)]
CORNER = np.array([204.86,11.07])
ALONG = np.array([34.26,13.61])
ALONG /= np.linalg.norm(ALONG)
AXES = np.vstack([ALONG,ALONG[::-1]*[-1,1]])


def apron(a,b):
    return Polygon(CORNER+np.array([[-1.55,a],[.56,a],[.56,b],[-1.55,b]])@AXES)


def coast_loop(world):
    road = next(r for r in world['roads'] if abs(r['w']-2.8)<.01 and
                np.linalg.norm(np.array(r['pts'][-1][:2])-CORNER)<.1)
    spine = np.array(road['pts'])[:,:2]
    lane = LineString(spine[spine[:,0]>185.5]).buffer(1.49)
    # 풀밭 가장자리에서 끝낸다. 아래쪽 큰길과 안벽은 고도가 다르다.
    green = Polygon([(187.46,-13.62),(208.65,-5.81),(209.42,-19.42),
                     (188.56,-26.81),(186.34,-21.31)])
    # 벤치에서 시장 쪽 감나무 아래까지. 남쪽 간선도로에 닿기 전에 멈춘다.
    meadow = Polygon([(207.8,-6.1),(231.69,2.56),(238.6,1.9),(244.4,-.4),
                      (242.7,-9.2),(244.,-14.1),(241.,-16.1),(237.48,-16.09),
                      (232.15,-16.47),(226.1,-17.64),(222.43,-18.51),(217.37,-20.37),
                      (212.48,-21.87),(210.65,-21.32),(208.8,-19.48),(207.8,-19.48)])
    # 시장 진입로 서쪽 안내판. 넓어진 보행면에 기둥과 양면 표지 폭을 남긴다.
    meadow = meadow.difference(LineString([(240.91,-3.42),(240.91,-4.58)]).buffer(.27))
    return lane.union(apron(-.55,4.45)).union(LineString(NET_PATH).buffer(2.27)).union(green).union(meadow)


def passage(z,x0,y0,scale,world):
    # 겹쳐 물린 두 건물의 격자 여유를 실제 벽까지의 거리로 다시 잰다.
    homes = [Polygon(t['poly']) for t in world['houses'] if t['id'] in ('B2432','B2433')]
    assert len(homes)==2
    y,x = np.mgrid[20*scale:21*scale+1,206*scale:209*scale]
    safe = np.abs(y/scale-np.interp(x/scale,[206.,207.42,208.95],[20.51,20.52,21.28]))<.36
    for home in homes:
        safe &= ~contains_xy(home.buffer(.305),x/scale,y/scale)
    z[y[safe]-y0*scale,x[safe]-x0*scale] = 3.05


def seat(kind,pos):
    if kind in ('T_ground','W_ishizumi','W_kiso','R_informal'):
        x,h,z = pos.T
        ids = np.flatnonzero((x>201.3)&(x<206)&(z< -10.5)&(z> -15)&(h>2.82)&(h<3.28))
        if len(ids):
            local = (np.column_stack([x[ids],-z[ids]])-CORNER)@AXES.T
            edge = (local[:,0]>-1.65)&(local[:,0]<.64)&(local[:,1]>.62)&(local[:,1]<3.86)
            pos = pos.copy()
            pos[ids[edge],1] = np.minimum(h[ids[edge]],np.where(local[edge,1]<1.19,2.87,3.035))
        x,h,z = pos.T
        ids = np.flatnonzero((x>201.3)&(x<205.3)&(z< -14.)&(z> -18.83)&(h>3.05)&(h<3.24))
        if len(ids):
            ids = ids[contains_xy(TURN.buffer(.24),x[ids],-z[ids])]
            pos = pos.copy()
            pos[ids,1] = 3.05

        x,h,z = pos.T
        ids = np.flatnonzero((x>208.8)&(x<214)&(z< -19.8)&(z> -25.9)&(h>3.05)&(h<3.4))
        if len(ids):
            ids = ids[contains_xy(EXIT.buffer(.36),x[ids],-z[ids])]
            pos = pos.copy()
            pos[ids,1] = np.maximum(3.05,np.minimum(h[ids],np.interp(x[ids],EXIT_X,EXIT_H)-.04))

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


def slabs(boundary,stations,levels,lines):
    # 기울기가 바뀌는 선에서 자른 뒤 삼각형을 나눈다. 보행 격자도 같은 윗면을 읽는다.
    pieces = []
    sides = []
    for a,b in zip(stations,stations[1:]):
        area = boundary.intersection(box(a,boundary.bounds[1]-1,b,boundary.bounds[3]+1))
        triangles = get_parts(constrained_delaunay_triangles(area))
        top = get_coordinates(triangles).reshape(-1,4,2)[:,:3].copy()
        rev = np.linalg.det(top[:,1:]-top[:,:1])<0
        top[rev] = top[rev,::-1]
        x,y = top.reshape(-1,2).T
        pieces.append(np.column_stack([x,np.interp(x,stations,levels),-y]).reshape(-1,3,3))
        for part in get_parts(area):
            ring = get_coordinates(part.exterior)
            if not part.exterior.is_ccw:
                ring = ring[::-1]
            x,y = ring.T
            edge = np.column_stack([x,np.interp(x,stations,levels),-y])
            for u,v in zip(edge,edge[1:]):
                if u[0]==v[0] and u[0] in stations:
                    continue
                drop = np.array([0,.43,0])
                sides.extend([[u,u-drop,v],[v,u-drop,v-drop]])
    top = np.concatenate(pieces)
    tri = np.concatenate([top,sides])
    n = np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0])
    n /= np.linalg.norm(n,axis=1,keepdims=True)
    p = tri.reshape(-1,3).astype('f')
    yield 'R_roji',[.66,.639,.585],p,n.repeat(3,axis=0).astype('f'),p[:,::2]*.59,np.arange(len(p)).reshape(-1,3)
    for line in lines:
        yield project(top,np.array(line),.112)


def paving():
    # 골목으로 내려오는 두 단. 미닫이 문 앞에는 옆으로 통하는 평평한 참을 남긴다.
    yield from slabs(apron(.76,1.24),[201.,206.],[2.941,2.941],[])
    line = CORNER+np.array([[-1.36,1.36],[-1.36,3.41]])@AXES
    yield from slabs(apron(1.24,3.78),[201.,206.],[3.066,3.066],[line])
    yield from slabs(TURN,[201.,206.],[3.062,3.062],[[(202.16,17.92),(203.28,14.73)]])
    yield from slabs(EXIT,EXIT_X,EXIT_H,[[(209.62,22.69),(211.78,24.63)]])
    # 가장 좁은 집 사이에서는 덮개를 벽 쪽으로 붙인다.
    yield from slabs(FORK,STATIONS,LEVELS,[[(212.54,41.68),(215.48,38.345),(219.94,33.29)],
                 [(223.03,36.22),(226.88,37.31),(230.31,38.27)]])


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
