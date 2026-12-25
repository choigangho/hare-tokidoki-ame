"""전망 계단 갈림(N060·N061·N062·N057). 네 지점의 거리 사진을 한꺼번에 맞춰 얻은 폭으로 길을 다듬는다.

지도에서 뽑은 길은 자리는 맞지만 폭이 넓다. 전망 계단은 북쪽 끝을, 학교로 내려가는 계단은 동쪽 끝을 들이고
바위 옆 돌계단은 폭 1.2 m로 좁혀 참에 붙인다. 둘레의 집과 다른 길은 그대로다.
"""
import json
from functools import lru_cache
import numpy as np
from scipy.interpolate import RBFInterpolator
import shapely
from shapely import LineString, Point, Polygon, contains_xy

# [지도 자리, 사진 자리] (동서, 남북)
MOVED = [
    # 전망 계단. 남쪽 끝(철망)은 두고 북쪽 끝(물길)만 들인다.
    ((153.2,202.70),(153.2,202.70)),((152.8,205.35),(152.8,204.95)),
    ((155.9,203.28),(155.9,203.33)),((155.5,206.05),(155.6,205.3)),
    ((158.7,203.70),(158.5,203.72)),((158.1,206.84),(157.95,205.65)),
    ((159.93,203.36),(159.3,203.65)),((158.54,206.52),(158.45,205.85)),
    # 학교 쪽으로 내려가는 계단. 서쪽 끝과 동쪽 끝
    ((160.04,203.99),(160.25,203.95)),((162.33,206.62),(162.1,204.75)),
    ((160.75,202.71),(160.95,202.75)),((163.20,205.49),(162.65,203.6)),
    ((161.20,202.20),(161.45,201.9)),((164.07,203.97),(163.2,202.65)),
    ((161.88,201.24),(162.0,201.1)),((164.68,202.91),(163.85,201.85)),
    ((162.60,200.22),(162.65,200.15)),((165.29,201.84),(164.75,201.1)),
    # 바위 옆 돌계단과 참의 둥근 북쪽 끝
    ((158.66,207.75),(158.3,207.05)),((160.42,207.88),(159.55,207.4)),((161.67,207.99),(161.5,206.85)),
    ((158.95,209.93),(158.3,209.0)),((160.54,210.26),(159.45,209.1)),
    ((162.34,206.86),(162.2,205.35)),
]
# 학교 쪽 계단 맨 윗단의 두 끝
TOP = [160.25,203.95],[162.1,204.75]
# 움직이지 않는 자리: 위쪽 계단, 아래 계단, 흙길, 두 집의 벽
KEPT = [(145,199),(145,202),(145,205),(145,209),(148,212),(152,213),(156,214),(159.3,214),(162,213.5),(165,212),
        (164.3,209),(164.4,206.6),(166.8,203.2),(166.4,201),(163.2,199.2),(161.2,200.0),(158,200.2),(154.5,199.6),(150,199),
        (147.5,199),(166,206),(166,209),(142,203),(142,199),(142,208)]


@lru_cache
def field():
    a = np.array([m[0] for m in MOVED]+KEPT,float)
    b = np.array([m[1] for m in MOVED]+KEPT,float)
    return RBFInterpolator(a,b-a,kernel='thin_plate_spline',smoothing=.004)


def moved(xy):
    """(동서, 남북) 점들을 사진 자리로 옮긴다."""
    xy = np.asarray(xy,float)
    out = xy.copy()
    near = (xy[:,0]>144)&(xy[:,0]<166.5)&(xy[:,1]>199)&(xy[:,1]<215.5)
    if near.any():
        p = xy[near]
        edge = np.minimum.reduce([(p[:,0]-144)/2.5,(166.5-p[:,0])/1.,(p[:,1]-199)/1.2,(215.5-p[:,1])/2.])
        edge = np.clip(edge,0,1)
        out[near] = p+field()(p)*(edge*edge*(3-2*edge))[:,None]
    return out


# 전망 계단 양옆. 돌벽과 풀 비탈 자리에 LookoutStair.gd의 바위벽과 너럭바위가 앉는다. [북쪽 끝, 남쪽 끝]
NORTH = [(150.4,204.95),(152.8,205.0),(155.6,205.36),(157.95,205.75),(158.15,207.1),(157.75,209.2),(157.8,211.2),(155.8,211.0),(152.5,207.3),(150.2,206.9)]
SOUTH = [(152.,202.30),(155.9,203.22),(158.5,203.55),(160.1,203.7),(159.7,201.9),(157.5,201.2),(152.4,200.6)]


def grade(name,pos,triangles):
    pos = pos.copy()
    pos[:,[0,2]] = moved(pos[:,[0,2]]*[1,-1])*[1,-1]
    for zone in (NORTH,SOUTH):
        area = Polygon(zone)
        x,n = pos[:,0],-pos[:,2]
        near = (x>149)&(x<161)&(n>199)&(n<211)
        if name.startswith('W_'):
            middle = pos[triangles].mean(1)
            triangles = triangles[~contains_xy(area.buffer(.4),middle[:,0],-middle[:,2])]
        elif name.startswith('T_') and near.any():
            wide = area.buffer(.12)
            depth = shapely.distance(shapely.points(x[near],n[near]),wide.boundary)*contains_xy(wide,x[near],n[near])
            pos[near,1] -= 2.4*np.clip(depth/.10,0,1)
    if not name.startswith(('T_','W_')):
        foot = contains_xy(Polygon(FOOT),pos[:,0],-pos[:,2])
        pos[foot,1] = lower(pos[foot,1])
    return pos,triangles


# 전망 계단 맨 아래. 사진에는 챌판이 셋인데 자료에는 넷이다. 셋으로 줄이고 높이를 고르게 나눈다.
FOOT = [(157.5,206.3),(159.2,206.6),(161.8,204.3),(161.0,203.3),(158.3,203.2)]
LEVELS = {41.5355:41.48,41.367:41.26,41.1985:41.041}


def lower(heights):
    out = np.array(heights,float)
    for old,new in LEVELS.items():
        out[np.abs(np.asarray(heights)-old)<.02] = new
    return out


def trim(groups):
    """땅이 끊긴 자리를 메운 돌벽 가운데 새 바위벽 앞으로 나온 것을 뺀다."""
    zone = shapely.union_all([Polygon(p).buffer(.4) for p in (NORTH,SOUTH)])
    for key,rows in groups.items():
        if key[2]!='Masonry':
            continue
        for i,row in enumerate(rows):
            index = np.asarray(row[1]).reshape(-1,3)
            middle = np.asarray(row[0])[index][...,:3].mean(1)
            gone = contains_xy(zone,middle[:,0],-middle[:,2])
            if gone.any():
                rows[i] = (row[0],index[~gone].ravel(),*row[2:])


def world(dest):
    """길 가운데 선과 단 자리도 함께 옮긴다."""
    data = json.loads(dest.read_text())
    for lane in data['lanes']:
        old = np.array(lane['pts'],float)
        new = old.copy()
        new[:,:2] = moved(old[:,:2])
        if np.abs(new-old).max()<1e-6:
            continue
        before,after = LineString(old[:,:2]),LineString(new[:,:2])
        def along(t):
            return round(after.project(Point(moved([before.interpolate(t).coords[0]])[0])),3)
        for segment in lane['segs']:
            segment['t'] = [along(t) for t in segment['t']]
            if 'edges_t' in segment:
                segment['edges_t'] = [along(t) for t in segment['edges_t']]
        lane['pts'] = new.round(4).tolist()
        lane['len'] = round(after.length,2)
    dest.write_text(json.dumps(data,ensure_ascii=False,separators=(',',':')))


if __name__=='__main__':
    g = np.stack(np.meshgrid(np.arange(144,167,.1),np.arange(199,216,.1),indexing='ij'),-1)
    m = moved(g.reshape(-1,2)).reshape(g.shape)
    dx,dy = np.gradient(m,.1,axis=0),np.gradient(m,.1,axis=1)
    det = dx[...,0]*dy[...,1]-dx[...,1]*dy[...,0]
    k = np.unravel_index(det.argmin(),det.shape)
    print('가장 눌린 곳',det.min().round(3),g[k])
    for a,b in MOVED:
        print(a,b,moved([a])[0].round(2))
