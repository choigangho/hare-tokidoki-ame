"""피아노 골목 위 삼거리. LN145를 올라 LN079의 지붕 위 굽이까지."""
from functools import lru_cache
import json
import numpy as np
from scipy.interpolate import CubicSpline
from scipy.spatial import cKDTree
from shapely.geometry import Polygon
import east_climb


@lru_cache(maxsize=2)
def courses(path):
    lanes = {l['id']:np.array(l['pts'])[:,:2] for l in json.loads(path.read_text())['lanes']}
    up,west = lanes['LN145'],lanes['LN079'][::-1]
    points = np.array([[30.25,100.65],[30.85,101.78],up[7],up[14],[34.21,109.02],[34.27,110.05],
                       [34.31,111.28],[34.12,112.21],west[2],west[9],west[21],west[-4]+[0,.4],west[-1]+[0,1.04]])
    level = [28.64,29.31,30.68,32.0,33.0,33.0,33.67,34.01,34.01,34.08,34.54,34.54,33.87]
    steps = [4,8,8,6,0,4,2,0,0,0,0,4]
    width = [.85,.83,.83,.84,.86,.86,.88,.89,.9,.86,.84,.9,1.06]
    t = np.r_[0,np.cumsum(np.linalg.norm(np.diff(points,axis=0),axis=1))]
    curve = CubicSpline(t,points,bc_type=((1,[.58,.815]),(1,[-.86,.51])))
    def ring(s):
        d = curve(s,1)
        side = d[::-1]*[1,-1]/np.linalg.norm(d)
        return curve(s)+np.outer([1,-1],side)*np.interp(s,t,width)
    rows = []
    for i,count in enumerate(steps):
        n = count or int(np.ceil((t[i+1]-t[i])/.48))
        edges = [ring(s) for s in np.linspace(t[i],t[i+1],n+1)]
        h = np.linspace(level[i],level[i+1],n+1)
        for a,b,z,k in zip(edges,edges[1:],h,h[1:]):
            if not Polygon([*a,*b[::-1]]).is_valid or min(np.linalg.norm(b-a,axis=1))<.08:
                raise ValueError(('삼거리 굽이 단 교차',i,a,b))
            rows.append((a,b,z,k,bool(count)))
    # 마지막 단 너머는 앞집 처마와 떨어진 작은 끝참.
    a = rows[-1][1]
    d = a.mean(0)-rows[-1][0].mean(0)
    rows.append((a,a+d/np.linalg.norm(d)*1.42,k,k,False))
    return rows


@lru_cache(maxsize=2)
def profile(path):
    pts = []
    for a,b,h,k,_ in courses(path):
        for f in np.linspace(0,1,9):
            edge = a*(1-f)+b*f
            pts.append([*edge.mean(0),np.linalg.norm(edge[0]-edge[1])*.5,h*(1-f)+k*f])
    x,y,w,z = np.array(pts).T
    return cKDTree(np.c_[x,y]),w,z


def grade(path,name,v,tri):
    if name not in ('T_ground','W_ishizumi','W_kiso','W_kenchi','R_roji','R_conc_stair','R_conc_plain'):
        return v,tri
    if name=='W_kiso':
        # LN067을 옮기기 전 공중에 남은 옛 기초 갓돌.
        x,h,z = v[tri].mean(1).T
        tri = tri[~((x>36.5)&(x<39.25)&(z<-111.3)&(z>-112.98)&(h>35.2)&(h<36.1))]
    tree,w,z = profile(path)
    old = name.startswith('R_')
    points = v[tri].mean(1) if old else v
    x,h,y = points.T
    ids = np.flatnonzero((x>16)&(x<37)&(y<-98)&(y>-125))
    d,i = tree.query(np.c_[x[ids],-y[ids]])
    if old:
        keep = np.ones(len(tri),bool)
        keep[ids[d<w[i]+.87]] = False
        # LN067은 윗집으로 향하는 사유 계단이다. 마지막 꺾임의 기존 현관 단은 남긴다.
        if name=='R_conc_stair':
            keep[(x>34)&(x<38.28)&(y<-111.85)&(y>-114.04)&(h<36)] = False
        return v,tri[keep]
    reach = w[i]+(.91 if name=='T_ground' else .5)
    inner = d<reach
    v = v.copy()
    v[ids[inner],1] = np.minimum(h[ids[inner]],z[i[inner]]-.23)
    return v,tri


def pads(path):
    rows = courses(path)
    yield from east_climb.slabs(rows,depth=4.4)
    # 바깥 난간의 두 지점에서 시작해 윗집 기존 계단참에 맞춘다.
    first = np.array([rows[35][0][0],rows[37][0][0]])
    last = np.array([[38.31,112.72],[38.31,113.78]])
    edges = np.linspace(first,last,12)
    levels = np.linspace(34.01,35.83,12)
    yield from east_climb.slabs([(a,b,h,k,True) for a,b,h,k in
                                zip(edges,edges[1:],levels,levels[1:])],depth=3.6)
    # 사유지 쪽은 문턱에서 끝나는 연결판만 깐다. 걸을 수 있는 길에는 합치지 않는다.
    for side,i,j,door,tangent,level in [
        (0,26,29,[36.9,109.25],[.231,.973],33.),
        (1,49,46,[29.11,114.26],[.81,-.586],34.08)]:
        a = np.array([rows[i][0][side],rows[j][0][side]])
        b = door+np.outer([-.64,.64],tangent)
        yield from east_climb.slabs([(a,b,level-.023,level-.023,False)],depth=.34)


def info(path):
    rails = [[],[]]
    walk,lips = [],[]
    for a,b,h,k,step in courses(path):
        across = a[1]-a[0]
        across /= np.linalg.norm(across)
        if step:
            lip = a if h<k else b[::-1]
            cross = across if h<k else -across
            top = max(h,k)
            lips.append([*(lip[0]+cross*.12),top,*(lip[1]-cross*.12),top,cross[1],-cross[0]])
        for side in range(2):
            rails[side].append([*(a[side]+across*(.105 if side==0 else -.105)),(h+k)*.5 if step else h])
        walk.append([*((a+b)*.5).mean(0),max(h,k) if step else (h+k)*.5])
    for side in range(2):
        rails[side].append([*(b[side]+across*(.105 if side==0 else -.105)),k])
    rails.append([rails[0][-1],np.mean([rails[0][-1],rails[1][-1]],axis=0).tolist(),rails[1][-1]])
    return dict(lane='upper_bend',lips=lips,rails=rails,bend_walk=walk,gates=[[26,29,35,37],[46,49]])


def garden(path,terrain,world,scatter):
    from shapely import LineString, unary_union
    rows = courses(path.with_name('world_v11.json'))
    line = LineString([a.mean(0) for a,*_ in rows]+[rows[-1][1].mean(0)])
    beds = line.buffer(5.2).difference(line.buffer(1.29))
    closed = [Polygon(h['poly']).buffer(.45) for h in world['houses']
              if beds.intersects(Polygon(h['poly']))]
    closed += [LineString(np.array(r['pts'])[:,:2]).buffer(r['w']*.5+.3)
               for r in world['roads'] if beds.intersects(LineString(np.array(r['pts'])[:,:2]))]
    closed += [Polygon([[34,108],[37,108],[38,115],[34,115]]),
               Polygon([[27,114],[30,112],[31,115],[28,116]])]
    pos,tri = next((p,t) for k,_,p,_,_,t in terrain if k=='T_ground')
    x,_,z = pos[tri].mean(1).T
    q = pos[tri[(x>13)&(x<41)&(z<-99)&(z>-130)]]
    trees = json.loads(path.read_text())
    exclude = Polygon([(10,90),(50,90),(50,140),(10,140)]).difference(beds.difference(unary_union(closed)))
    scatter(q,exclude,np.random.default_rng(14579),trees,'삼거리 위 지붕길',.029)
    path.write_text(json.dumps(trees,separators=(',',':')))
