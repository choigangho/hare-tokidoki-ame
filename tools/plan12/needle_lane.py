"""LN078과 LN090 사이. B2121의 옆면과 B2123의 외벽 사이에 만든 지름길."""
from functools import lru_cache
import numpy as np
from shapely import Polygon, union_all
import east_climb
from north_loop import stone_faces


@lru_cache(maxsize=1)
def courses(path):
    # 두 벽의 남북 간격 97 cm. 기둥을 세우지 않고 남쪽 벽에 손잡이를 단다.
    # 마지막 참은 LN090의 두 번째 단과 한 변을 공유한다.
    a,b,_,height,_ = next(r for r in east_climb.courses(path)
                         if abs(r[0][1,0]-360.024)<.002 and abs(r[0][1,1]-207.879)<.002)
    stops = [
        (347.36,205.04,346.91,206.21,19.058,0),
        (348.29,205.34,348.02,206.68,19.015,0),
        (350.31,205.64,350.19,206.98,18.155,5),
        (351.94,205.76,352.0,206.99,17.295,5),
        (352.69,205.67,352.66,206.85,17.295,0),
        (353.2,205.60,353.02,206.68,17.295,0),
        (354.22,205.97,353.95,206.87,17.295,0),
        (358.73,207.22,358.48,208.13,height,14),
        (359.25,207.37,359.,208.303,height,0),
        (*a[1],*b[1],height,0)]
    rows = []
    for (x,y,u,v,h,_),(xx,yy,uu,vv,k,steps) in zip(stops,stops[1:]):
        start,end = np.array([[x,y],[u,v]]),np.array([[xx,yy],[uu,vv]])
        count = steps or max(1,int(np.ceil(np.linalg.norm((end-start).mean(0))/.42)))
        edges = np.linspace(start,end,count+1)
        levels = np.linspace(h,k,count+1)
        for near,far,base,top in zip(edges,edges[1:],levels,levels[1:]):
            if not Polygon([*near,*far[::-1]]).is_valid or (steps and np.min(np.linalg.norm(far-near,axis=1))<.26):
                raise ValueError('동쪽 샛길 단면 확인')
            rows.append((near,far,base,top,bool(steps)))
    return rows


def zone(path):
    return union_all([Polygon([*a,*b[::-1]]) for a,b,*_ in courses(path)])


def pave_core(z,x0,y0,scale,path):
    # 93 cm 통로에 집 여백과 격자 침식을 중복 적용하면 길이 사라진다.
    # 실제 계단 양쪽에서 25 cm를 뺀 중앙부만 같은 단면으로 다시 그린다.
    def inner(edge):
        delta = edge[1]-edge[0]
        offset = delta*(.25/np.linalg.norm(delta))
        return np.array([edge[0]+offset,edge[1]-offset])
    rows = [(inner(a),inner(b),h,k,step) for a,b,h,k,step in courses(path) if a[0,0]>=353.2]
    east_climb.pave_rows(z,x0,y0,scale,rows)


def grade(name,v):
    if name not in ('T_ground','T_terrace','W_kenchi','W_kiso','W_ishizumi','W_rc','R_roji','R_informal'):
        return v
    x,h,z = v.T
    ids = np.flatnonzero((x>347.12)&(x<360.15)&(z<-204)&(z>-209.22))
    if not len(ids):
        return v
    east = x[ids]
    center = np.interp(east,[347.15,348.15,350.25,351.94,353.11,354.085,358.6,360.],
                      [205.64,206.01,206.31,206.375,206.14,206.42,207.675,208.23])
    width = np.interp(east,[347.15,348.2,350.6,352.9,353.6,358.8,360.],
                     [.58,.92,1.09,1.08,.78,.79,.49])
    if name=="W_rc":
        width[east>353.6] = 1.24
    inside = abs(-z[ids]-center)<width
    level = np.interp(east,[347.15,348.15,350.25,351.94,354.085,358.6],
                      [19.04,19.015,18.155,17.295,17.295,14.944])
    out = v.copy()
    out[ids[inside],1] = np.minimum(h[ids[inside]],level[inside]-.205)
    return out


def pads(path):
    rows = courses(path)
    yield from east_climb.slabs(rows,depth=4.7)
    # 윗집 기초를 받치는 석축은 계단참 모서리에서 끝난다.
    wall = []
    for edge,level in [(a,h) for a,_,h,_,_ in rows if a[1,0]<352.2]:
        x,y = edge[1]
        top = np.interp(x,[346.9,349.5,351.1,352.],[19.41,19.42,19.32,19.18])
        wall.append([[x,level-2.2,-y+.03],[x,top,-y+.03],[x,top,-y-.34],[x,level-2.2,-y-.39]])
    yield from stone_faces(np.array(wall)[::-1])


def info(path):
    lips,rail,walk = [],[],[]
    for a,b,h,k,step in courses(path):
        walk.append([*((a+b)*.5).mean(0),h if step else (h+k)*.5])
        across = b[1]-b[0]
        across /= np.linalg.norm(across)
        if step:
            lips.append([*(b[0]+across*.071),h,*(b[1]-across*.071),h,-across[1],across[0]])
        if 347.9<b[0,0]<352.85:
            rail.append([*(b[0]+across*.072),h])
    return dict(lane='needle_lane',rails=[rail],lips=lips,passage=walk)
