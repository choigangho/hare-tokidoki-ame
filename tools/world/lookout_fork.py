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

from garage_row import MAP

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


# 위쪽 굽이(N070·N080). 지도의 길은 실제보다 산 쪽으로 들어가 있다.
# 두 사진을 학교와 흰 함석집 모서리로 풀고 철망·가로등·나무를 함께 재서 얻었다. 계단 가운데(동서 147)부터 벌어져 모서리에서 가장 크다.
# 바다 쪽은 비탈 아래라 길도 측량한 땅 높이로 내린다.
# [지도의 길 가운데, 옮길 거리와 높이]
BROW = [((123.5,178.49),(0,0,0)),((125.4,179.8),(0,0,0)),((127.64,181.32),(0,0,0)),((129.85,183.37),(.8,-.85,-.17)),((131.23,184.82),(1.4,-1.05,-.32)),
        ((132.67,187.48),(1.75,-.95,-.45)),((134.11,190.13),(1.4,-.8,-.43)),((135.56,192.79),(1.05,-1.05,-.27)),((136.23,194.67),(1.0,-1.65,-.13)),
        ((137.19,197.49),(.65,-2.4,0)),((138.55,198.97),(.2,-2.75,0)),((140.02,200.3),(.05,-2.4,0)),((141.92,200.95),(.05,-1.3,0)),
        ((143.83,201.6),(.05,-.5,0)),((145.73,202.25),(0,-.15,0)),((147.64,202.9),(0,0,0)),((149.6,203.48),(0,0,0))]
# 길 가운데에서 산 쪽과 바다 쪽으로 이만큼은 함께 움직이고, 그 밖에서 잦아든다.
BROW_SIDE = (2.4,1.7)
BROW_FADE = (6.5,5.5)


@lru_cache
def brow_line():
    at,shift = (np.array(v,float) for v in zip(*BROW))
    line = LineString(at)
    along = np.array([line.project(Point(p)) for p in at])
    # 촘촘히 나눠 부드럽게 잇는다.
    from scipy.interpolate import PchipInterpolator
    t = np.arange(0,line.length,.1)
    place,push = PchipInterpolator(along,at)(t),PchipInterpolator(along,shift)(t)
    way = np.gradient(place,axis=0)
    way /= np.linalg.norm(way,axis=1,keepdims=True)
    return place,push,way


# 흰 함석집(B2331)의 길 쪽 벽. 벽에 닿는 땅은 두고 길만 다가간다.
TIN_WALL = LineString([(124.29,173.63),(133.82,182.32),(136.95,178.55)])


def brow(xy):
    return push(xy)[:,:2]


def push(xy):
    """옮긴 (동서, 남북)과 높이 차이."""
    xy = np.asarray(xy,float)
    out = np.c_[xy,np.zeros(len(xy))]
    near = (xy[:,0]>120)&(xy[:,0]<152)&(xy[:,1]>174)&(xy[:,1]<212)
    if not near.any():
        return out
    from scipy.spatial import cKDTree
    place,step,way = brow_line()
    p = xy[near]
    # 가까운 길 토막들을 거리로 섞어 안쪽 모서리에서도 끊기지 않는다.
    far,index = cKDTree(place).query(p,k=60)
    w = np.exp(-((far-far[:,:1])/.8)**2)
    w /= w.sum(1,keepdims=True)
    shift = (step[index]*w[...,None]).sum(1)
    k = index[:,0]
    side = way[k,0]*(p[:,1]-place[k,1])-way[k,1]*(p[:,0]-place[k,0])
    hill = side>0
    keep,fade = np.where(hill,BROW_SIDE[0],BROW_SIDE[1]),np.where(hill,BROW_FADE[0],BROW_FADE[1])
    share = 1-np.clip((far[:,0]-keep)/fade,0,1)
    share = share*share*(3-2*share)
    wall = shapely.distance(shapely.points(p),TIN_WALL)
    share *= np.where(contains_xy(TIN_YARD,p[:,0],p[:,1]),0,np.clip(wall/1.9,0,1))
    out[near] += shift*share[:,None]
    return out


TIN_YARD = Polygon([(124.29,173.63),(133.82,182.32),(136.95,178.55),(131.8,172.7),(128.3,168.9)])


def moved(xy):
    """(동서, 남북) 점들을 사진 자리로 옮긴다."""
    return brow(stair(xy))


def sunk(xy):
    """moved 로 옮길 때 함께 바뀌는 높이."""
    return push(stair(xy))[:,2]


def stair(xy):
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
    pos[:,1] += sunk(pos[:,[0,2]]*[1,-1])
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
    if name=='R_conc_stair':
        triangles = school_old(pos,triangles)
    return pos,triangles


# 전망 계단 맨 아래. 사진에는 챌판이 셋인데 자료에는 넷이다. 셋으로 줄이고 높이를 고르게 나눈다.
FOOT = [(157.5,206.3),(159.2,206.6),(161.8,204.3),(161.0,203.3),(158.3,203.2)]
LEVELS = {41.5355:41.48,41.367:41.26,41.1985:41.041}


def lower(heights):
    out = np.array(heights,float)
    for old,new in LEVELS.items():
        out[np.abs(np.asarray(heights)-old)<.02] = new
    return out


# 널담 갈림길(N067). 짧은 참부터 아래 열한 단은 지도에서 부챗살로 휘어 있지만 사진에서는 위 계단과 나란히 곧게 내려간다.
# 위 계단의 끝 단 가운데에서 내려오며 잰 거리와, 길 가운데에서 왼쪽·오른쪽 끝까지의 폭이다. 맨 위 줄은 그대로 두는 단이다.
UP,ACROSS = np.array((-.423,.906)),np.array((.906,.423))
HEAD = np.array((165.90,197.73))
SCHOOL = [(0.,1.50,1.50,35.5486),(.33,1.40,1.45,35.3817),(1.08,1.30,1.35,35.2149),(1.37,1.28,1.35,35.0480),(1.66,1.25,1.35,34.8812),(1.95,1.22,1.35,34.7143),
          (2.24,1.20,1.38,34.5475),(3.64,1.10,1.50,34.3806),(3.95,1.06,1.56,34.2138),(4.26,1.02,1.62,34.0469),(4.57,.98,1.68,33.8800),(4.88,.95,1.75,33.7132)]
SCHOOL_FLOOR = 33.55
# 계단 왼쪽의 석축과 아래 길의 앞선
WALL = LineString([(163.9,198.3),(164.65,197.06),(165.43,195.58),(166.2,193.55),(166.62,192.75)])
SCHOOL_FOOT = [(166.62,192.72),(169.55,192.35)]


def school_ends():
    """단마다 [왼쪽 끝, 오른쪽 끝, 높이]. 위에서 아래로."""
    return [(HEAD-UP*d-ACROSS*a,HEAD-UP*d+ACROSS*b,z) for d,a,b,z in SCHOOL]


def school_lips():
    return [[*(a+ACROSS*.035),z,*(b-ACROSS*.035),z,*UP] for a,b,z in school_ends()]


def school_rail():
    return [[*(b-ACROSS*.12),z] for _,b,z in school_ends()]


def school_steps(slab):
    """단 돌은 LookoutStair.gd가 놓는다. 여기서는 석축과 널담까지 닿는 바닥을 단마다 깐다."""
    from roof_lane import quad_slab
    rows = school_ends()
    edges = []
    for a,b,_ in rows:
        ray = LineString([a+ACROSS*.2,a-ACROSS*2.])
        hit = ray.intersection(WALL)
        left = a-ACROSS*.12 if hit.is_empty else np.array(hit.coords[0])-ACROSS*.05
        edges.append((left,b+ACROSS*.30))
    edges.append(tuple(np.array(p) for p in SCHOOL_FOOT))
    levels = [z for *_,z in rows[1:]]+[SCHOOL_FLOOR]
    for back,lip,z in zip(edges,edges[1:],levels):
        back = [np.asarray(p)+UP*.03 for p in back]
        yield quad_slab(slab,back,lip,z,z-27.)


def school_old(pos,triangles):
    """지도에서 온 옛 단을 걷어낸다."""
    q = pos[triangles]
    x,_,z = q.mean(1).T
    zone = Polygon([(164.4,197.2),(167.45,198.75),(168.9,196.2),(170.0,194.4),(169.85,192.55),(167.0,192.2),(165.4,193.1),(165.2,195.2)])
    y = q[:,:,1]
    return triangles[~(contains_xy(zone,x,-z)&(y.max(1)<35.40)&(y.max(1)>33.60))]


# 지붕을 새로 얹는 두 집. [윤곽, 지붕마루의 한 점, 옆으로 재는 방향, 마루 높이, 오른쪽·왼쪽 기울기, 이 위의 옛 지붕을 걷는다]
# LookoutBrow.gd tin_roof, LowerRoofs.gd tile_house 와 같은 값이다.
ROOFS = (
    (Polygon([(136.95,178.55),(136.33,178.17),(136.96,177.32),(131.83,172.73),(132.2,172.24),(128.29,168.89),(124.29,173.63),(133.82,182.32)]),
     (135.299,180.360),(-.6738,.7389),56.75,.355,.255,(55.6,55.9)),
    (Polygon([(144.09,178.99),(145.65,183.79),(149.17,188.86),(149.78,189.72),(150.77,188.88),(154.38,185.84),(148.92,177.69),(147.8,178.53),(146.83,177.05)]),
     (150.8,185.8),(.825,-.565),45.60,.42,.42,(44.3,44.4)),
)
# 아랫동네 지붕의 갈래(기와 1, 골판 2)와 색. 색은 선형값이다.
PAINTS = {'B1968':(2,(.105,.088,.085)),'B2341':(2,(.045,.17,.13)),'B2342':(None,(.21,.062,.05)),'B2232':(2,(.115,.08,.06))}
# 갈색 집(B1968)의 위층. 계단에서 보이는 벽(N060)은 그대로 두고 비탈 쪽 벽만 아래층 벽 위까지 내민다(N070).
UPPER = Polygon([(151.42,195.12),(154.26,191.76),(157.2,194.24),(153.88,198.18),(150.96,195.71)]).buffer(.72)
UPPER_FLOOR,UPPER_DEEP,UPPER_GROW = 40.7,3.85,1.85
UPPER_FROM,UPPER_OUT = np.array([157.2,194.24]),np.array([-.764,-.645])


def bare_house(groups):
    """옛 지붕과 물받이를 걷고 벽 머리를 새 지붕 밑으로 낮춘다."""
    for key,rows in groups.items():
        if key[2] not in ('Body','Detail','Roof','Facade'):
            continue
        for home,ridge,side,peak,right,left,(low,high) in ROOFS:
            zone = home.buffer(1.3)
            for i,row in enumerate(rows):
                verts,index = np.asarray(row[0]),np.asarray(row[1]).reshape(-1,3)
                if not len(index):
                    continue
                q = verts[index][...,:3]
                mine = contains_xy(zone,q[...,0].ravel(),-q[...,2].ravel()).reshape(-1,3).all(1)
                if not mine.any():
                    continue
                if key[2]=='Facade':
                    own = np.unique(index[mine])
                    verts = verts.copy()
                    s = (np.stack([verts[own,0],-verts[own,2]],1)-ridge)@np.array(side)
                    verts[own,1] = np.minimum(verts[own,1],peak-.12-np.where(s>0,right,left)*np.abs(s))
                    rows[i] = (verts,row[1],*row[2:])
                else:
                    gone = mine&(q[...,1].min(1)>low)&(q[...,1].max(1)>high)
                    rows[i] = (row[0],index[~gone].ravel(),*row[2:])


def lower_town(groups):
    """위쪽 굽이에서 내려다보이는 집들의 지붕 색과 갈색 집 위층의 깊이"""
    homes = {h['id']:Polygon(h['poly']) for h in json.loads(MAP.read_text())['houses'] if h['id'] in PAINTS}
    for key,rows in groups.items():
        for i,row in enumerate(rows):
            verts,index = np.asarray(row[0]),np.asarray(row[1]).reshape(-1,3)
            if not len(index):
                continue
            q = verts[index][...,:3]
            x,n = q[...,0],-q[...,2]
            if key[2]=='Roof':
                flat = verts[index][:,0,8:11]
                for name,(kind,tint) in PAINTS.items():
                    own = contains_xy(homes[name],x.mean(1),n.mean(1))&(flat.max(1)<.26)
                    if own.any():
                        verts,index = _apart(verts,index,own)
                        ids = index[own].ravel()
                        verts[ids,8:11] = tint
                        if kind is not None:
                            verts[ids,6] = kind
            move = contains_xy(UPPER,x.ravel(),n.ravel()).reshape(-1,3).all(1)&(q[...,1].min(1)>UPPER_FLOOR)
            if move.any():
                verts,index = _apart(verts,index,move)
                ids = index[move].ravel()
                far = (np.stack([verts[ids,0],-verts[ids,2]],1)-UPPER_FROM)@UPPER_OUT
                grow = UPPER_GROW*np.clip(far/UPPER_DEEP,0,1)
                verts[ids,0] += grow*UPPER_OUT[0]
                verts[ids,2] -= grow*UPPER_OUT[1]
            rows[i] = (verts,index.ravel(),*row[2:])


def _apart(verts,index,own):
    """고른 면만 꼭짓점을 따로 가진다."""
    fresh = verts[index[own].ravel()]
    index = index.copy()
    index[own] = np.arange(len(fresh)).reshape(-1,3)+len(verts)
    return np.concatenate([verts,fresh]),index


def trim(groups):
    """땅이 끊긴 자리를 메운 돌벽 가운데 새 바위벽 앞으로 나온 것을 뺀다."""
    bare_house(groups)
    lower_town(groups)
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
        new[:,2] += sunk(old[:,:2])
        if np.abs(new-old).max()<1e-6:
            continue
        before,after = LineString(old[:,:2]),LineString(new[:,:2])
        def along(t):
            return round(after.project(Point(moved([before.interpolate(t).coords[0]])[0])),3)
        for segment in lane['segs']:
            if 'steps' not in segment:
                drop = sunk([before.interpolate(t).coords[0] for t in segment['t']])
                segment['z'] = [round(z+d,2) for z,d in zip(segment['z'],drop.tolist())]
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
