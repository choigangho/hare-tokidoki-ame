"""LN136 맨 아래. 석축과 크림색 집 사이를 곧게 오르는 열두 단과 그 위 참, 윗계단까지 아홉 단(N243 H315)."""
import numpy as np
from shapely import Polygon, contains_xy, union_all
import bay_stairs
import east_climb

UP = np.array([-.6645,.7473])
RIGHT = np.array([UP[1],-UP[0]])
FOOT = np.array([130.56,99.80])
LOW, LEVEL, COUNT = 27.09, 29.26, 12
RUN = .262
# 가운데 줄에서 집 석축까지와 길가 석축까지. 두 담 사이를 꽉 채운다.
HOUSE, WALL = 1.0, .84
TOP = FOOT+UP*RUN*COUNT
# 윗계단은 LN136의 열두째 단(30.95)에서 그대로 이어진다.
KEPT = 12
AXIS = np.array([-1.,1.])/np.sqrt(2)
SIDE = np.array([1.,1.])/np.sqrt(2)
JOIN = np.array([124.222,102.706])
JOIN_LEVEL, RISES, TREAD, WIDE = 30.95, 9, .29, .74


def line(center,right,half,other=None):
    return np.array([center+right*half,center-right*(half if other is None else other)])


def courses():
    rows = [(line(FOOT-UP*.34,RIGHT,HOUSE,WALL),line(FOOT,RIGHT,HOUSE,WALL),LOW-.19,LOW,True)]
    rise = (LEVEL-LOW)/COUNT
    for i in range(COUNT):
        a,b = (line(FOOT+UP*RUN*(i+k),RIGHT,HOUSE,WALL) for k in (0,1))
        rows.append((a,b,LOW+rise*i,LOW+rise*(i+1),True))
    # 참. 담 끝을 안쪽에 두고 왼쪽으로 꺾는다.
    start = JOIN-AXIS*TREAD*(RISES-1)
    bend = [line(TOP,RIGHT,HOUSE,WALL)]
    bend.append(np.array([TOP+RIGHT*HOUSE+UP*1.20,TOP-RIGHT*(WALL+.02)+UP*.02]))
    bend.append(np.array([start+SIDE*(WIDE+.45)-AXIS*.05,TOP-RIGHT*1.6+UP*.02]))
    bend.append(line(start,SIDE,WIDE))
    for a,b in zip(bend,bend[1:]):
        rows.append((a,b,LEVEL,LEVEL,False))
    rise = (JOIN_LEVEL-LEVEL)/RISES
    for i in range(RISES-1):
        a,b = (line(start+AXIS*TREAD*(i+k),SIDE,WIDE) for k in (0,1))
        rows.append((a,b,LEVEL+rise*i,LEVEL+rise*(i+1),True))
    return rows


def area():
    return union_all([Polygon([*a,*b[::-1]]) for a,b,*_ in courses()])


# 담 뒤로 메우는 옛 계단 자리. 길 쪽 석축과 계단 옆 석축 사이다.
FILL = Polygon([(127.95,97.62),(130.05,98.80),(127.62,101.45),(125.90,99.88),(126.82,99.12),(127.60,98.14)])


def old():
    """걷어 낼 옛 아래 굽이와 LN136의 처음 열두 단."""
    path = Polygon([(127.4,97.6),(131.6,99.2),(130.6,100.55),(128.5,102.9),(126.3,102.75),
                    (125.1,103.55),(123.4,102.0),(125.2,100.0),(126.6,98.6)])
    return path.union(area()).union(FILL)


def grade(name,v,tri):
    drop = name in ('R_roji','R_conc_stair','R_conc_plain','R_informal')
    if not drop and name not in ('W_kiso','W_kenchi','W_ishizumi','W_rc','T_ground','T_terrace'):
        return v,tri
    near = (v[:,0]>121)&(v[:,0]<134)&(v[:,2]<-95)&(v[:,2]>-106)
    if not near.any():
        return v,tri
    if drop:
        x,h,z = v[tri].mean(1).T
        hit = near[tri].any(1)&contains_xy(old(),x,-z)&(h>26.9)&(h<31.6)
        # 이어 쓰는 열두째 단부터는 남긴다.
        hit &= np.c_[x-JOIN[0],-z-JOIN[1]]@AXIS<-.02
        return v,tri[~hit]
    out = v.copy()
    if name not in ('T_ground','T_terrace'):
        # 길가의 옛 담은 새 석축 속에 묻고 계단 옆으로 드러나는 것만 걷는다.
        x,h,z = v[tri].mean(1).T
        hit = near[tri].any(1)&contains_xy(area().buffer(.32,join_style='mitre'),x,-z)&(h>26.)&(h<31.6)
        hit &= np.c_[x-JOIN[0],-z-JOIN[1]]@AXIS<-.02
        return v,tri[~hit]
    ids = np.flatnonzero(near)
    rows = courses()
    pts = np.c_[v[ids,0],-v[ids,2]]
    for a,b,h,k,_ in rows:
        hit = contains_xy(Polygon([*a,*b[::-1]]).buffer(.42,join_style='mitre'),*pts.T)
        out[ids[hit],1] = np.minimum(out[ids[hit],1],h-.24)
    return out,tri


def pads():
    yield from east_climb.slabs(courses(),depth=2.6)


def clear(obstacles,x0,y0,scale):
    """새 계단에서는 옛 담의 통행 금지를 풀고, 담 뒤로 메운 자리는 막는다."""
    left,low,right,high = old().bounds
    iy,ix = np.mgrid[int((low-y0)*scale):int((high-y0)*scale)+2,int((left-x0)*scale):int((right-x0)*scale)+2]
    x,y = ix/scale+x0,iy/scale+y0
    inside = contains_xy(FILL,x,y)
    obstacles[iy[inside],ix[inside]] = True
    inside = contains_xy(area().buffer(-.03),x,y)
    obstacles[iy[inside],ix[inside]] = False


def link(record):
    """LN136 기록에서 처음 열두 단을 새 단으로 바꾼다. walk의 뒤쪽 번호는 그대로 둔다."""
    marks = bay_stairs.markers(courses())
    a,b = line(JOIN,SIDE,WIDE-.02)
    record['lips'] = [np.round(p,4).tolist() for p in [*marks['lips'],[*a,JOIN_LEVEL,*b,JOIN_LEVEL,*AXIS]]]+record['lips']
    right,left = marks['rails']
    far = next(i for i,p in enumerate(record['rails'][0]) if p[2]>JOIN_LEVEL+.05)
    record['bank'] = len(left)-3
    record['rails'] = [np.round(left,4).tolist()+record['rails'][0][far:],np.round(right[:-RISES+1],4).tolist()]
    points = np.array(marks['walk'])
    top = 1+COUNT
    upper = points[top:]
    # 윗계단 앞쪽 열두 자리를 참부터 고르게 다시 놓는다.
    s = np.r_[0,np.linalg.norm(np.diff(upper[:,:2],axis=0),axis=1).cumsum()]
    even = np.linspace(0,s[-1],KEPT)
    record['walk'][:KEPT] = np.c_[np.interp(even,s,upper[:,0]),np.interp(even,s,upper[:,1])].round(4).tolist()
    record['return_path'] = points[top-1::-1,:2].round(4).tolist()
