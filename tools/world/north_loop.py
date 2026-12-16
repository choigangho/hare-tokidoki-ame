"""동쪽 능선에서 LN057, LN133, LN139를 거쳐 LN106으로 돌아오는 윗골목."""
from functools import lru_cache
import json
import numpy as np
from scipy.ndimage import gaussian_filter1d
from scipy.spatial import cKDTree
from shapely import Polygon, union_all

import east_climb
import east_ridge

# 지도 표본, 참 높이, 직전 참에서부터의 계단 수. 0이면 경사 포장이다.
STOPS = [(12,25.91,0),(15,26.24,2),(22,26.54,0),(26,26.78,0),
         (30,27.26,3),(32,27.34,0),(40,28.98,10),(43,29.12,0),
         (51,30.57,9),(53,30.64,0),(63,32.92,14),(66,33.06,0),
         (71,33.88,5),(74,34.04,0),(82,36.03,11),(86,36.03,0),
         (90,36.49,0),(92,36.49,0),(96,36.16,2),(104,35.97,0),(112,36.19,0),
         (121,37.14,6),(132,36.98,0),(142,37.31,0),(152,37.6,0),
         (159,36.94,4),(166,36.49,0),(172,35.84,4),(174,35.74,0),
         (181,34.45,8),(183,34.36,0),(191,32.05,14),(194,31.89,0),
         (200,31.09,5),(202,30.9,0)]


@lru_cache(maxsize=2)
def courses(path):
    lanes = {a['id']:np.array(a['pts'])[:,:2] for a in json.loads(path.read_text())['lanes']}
    p = np.vstack([lanes['LN057'],lanes['LN133'][::-1],lanes['LN139'],lanes['LN106'][:11]])
    if len(p)!=203 or np.linalg.norm(p[191]-[306.65,279.42])>.02:
        raise ValueError("북쪽 순환길 지도 표본 확인")
    grid = np.arange(len(p))
    # B2103의 모서리와 B2082의 축대를 피한다.
    p[:,0] += np.interp(grid,[12,23,33,43,55,165,173,183,191,202],
                         [0,.04,.53,.51,0,0,.18,.12,0,0])
    p = gaussian_filter1d(p,1.56,axis=0,mode='nearest')
    p[-1] = lanes['LN106'][10]
    v = np.gradient(p,axis=0)
    v /= np.linalg.norm(v,axis=1,keepdims=True)
    across = v[:,::-1]*[1,-1]
    widths = np.interp(grid,[12,22,29,40,54,70,86,97,115,128,140,154,166,180,192,202],
                       [1.08,1.04,.90,.91,1.08,1.04,1.09,1.01,1.,1.06,1.14,1.02,.97,.93,1.,1.01])
    def ring(t):
        if t==12:
            return east_ridge.upper(path)[-1][1]
        a = min(int(t),len(p)-2)
        f = t-a
        center = p[a]*(1-f)+p[a+1]*f
        normal = across[a]*(1-f)+across[a+1]*f
        return center+np.outer([1,-1],normal)*np.interp(t,grid,widths)
    rows = []
    for (i,h,_),(j,k,count) in zip(STOPS,STOPS[1:]):
        n = count or j-i
        edges = [ring(t) for t in np.linspace(i,j,n+1)]
        levels = np.linspace(h,k,n+1)
        for a,b,lo,hi in zip(edges,edges[1:],levels,levels[1:]):
            if not Polygon([*a,*b[::-1]]).is_valid:
                raise ValueError(('북쪽 순환길 단면 교차',i))
            rows.append((a,b,lo,hi,bool(count)))
    # 휜 참의 바깥 변만 입구 선분에 맞춰 바닥이 포개지지 않게 한다.
    for first,last,_ in FORKS.values():
        origin = rows[first][0][0]
        span = rows[last][0][0]-origin
        for i in range(first+1,last):
            edge = rows[i][0][0]
            edge[:] = origin+span*((edge-origin)@span)/(span@span)
            rows[i-1][1][0] = edge
    return rows


# 순환길 바깥쪽 참의 양 끝을 입구로 공유한다. 마지막 두 표본은 전망 참.
FORKS = {
    'LN098': (78,82,[(2,36.03,0),(4,36.13,0),(13,38.34,13),(16,38.49,0),
                      (25,39.66,7),(31,39.83,0)]),
    'LN029': (86,89,[(2,36.49,0),(4,36.61,0),(13,38.72,13),(16,38.93,0),
                      (26,40.21,8),(32,40.38,0),(39,41.54,7),(41,41.65,0),
                      (51,43.52,11),(54,43.67,0),(63,45.03,8),(66,45.15,0)])
}


@lru_cache(maxsize=4)
def fork(path,lane):
    first,last,stops = FORKS[lane]
    main = courses(path)
    points = next(l['pts'] for l in json.loads(path.read_text())['lanes'] if l['id']==lane)
    p = gaussian_filter1d(np.array(points)[:,:2],1.8,axis=0,mode='nearest')
    # 끝점을 평활화하면서 잃은 폭을 복원하고 마지막 발 앞에 난간 여유를 둔다.
    p[-1] = np.array(points[-1][:2])*1.92-np.array(points[-2][:2])*.92
    v = np.gradient(p,axis=0)
    normal = v[:,::-1]*[1,-1]/np.linalg.norm(v,axis=1,keepdims=True)
    def ring(t):
        i = min(int(t),len(p)-2)
        w = t-i
        radius = np.interp(t,[2,7,len(p)-6,len(p)-1],[.94,.87,.91,1.12])
        return ((1-w)*p[i]+w*p[i+1]+np.outer([1,-1],(1-w)*normal[i]+w*normal[i+1])*radius)
    rows = []
    a = np.array([main[first][0][0],main[last][0][0]])
    for (i,h,_),(j,k,count) in zip(stops,stops[1:]):
        n = count or j-i
        lo = h
        for t,hi in zip(np.linspace(i,j,n+1)[1:],np.linspace(h,k,n+1)[1:]):
            b = ring(t)
            poly = Polygon([*a,*b[::-1]])
            if not poly.is_valid or poly.exterior.is_ccw:
                raise ValueError((lane,t,a,b))
            rows.append((a,b,lo,hi,bool(count)))
            a,lo = b,hi
    return rows


def all_rows(path):
    yield from courses(path)
    for lane in FORKS:
        yield from fork(path,lane)


def zone(path):
    tiles = [Polygon([*a,*b[::-1]]) for a,b,*_ in all_rows(path)]
    area = union_all(tiles)
    if (area.geom_type!='Polygon' or any(Polygon(r).area>1e-6 for r in area.interiors) or
            abs(sum(t.area for t in tiles)-area.area)>1e-6):
        raise ValueError('북쪽 순환길과 갈림길 사이에 틈 또는 겹침')
    return area


def pads(path):
    yield from east_climb.slabs(all_rows(path),depth=3.6)
    yield from east_climb.slabs(twin(path),depth=6.2)


@lru_cache(maxsize=2)
def profile(path):
    rows = list(all_rows(path))
    return (cKDTree([((a+b)*.5).mean(0) for a,b,*_ in rows]),
            np.array([np.linalg.norm(a[1]-a[0])*.5 for a,*_ in rows]),
            np.array([min(lo,hi) for a,b,lo,hi,step in rows]))


# 북쪽 고갯마루의 두 줄 돌축대. 아래부터 차례로 해발 높이를 기록한다.
BANKS = (
    [(309,311.5,44.39),(311.9,313.5,44.21),(314,315.9,44.08),
     (316,317.1,43.98),(318.1,317.44,43.88),(319,317.55,43.44),(320.15,317.56,42.17)],
    [(306.1,315.6,47.56),(308,317.1,47.64),(309.4,318.9,47.73),
     (310,320.7,47.87),(310.8,322.7,48.06),(311.32,323.49,48.1),(312,324.2,47.15)])


@lru_cache(maxsize=1)
def banks():
    result = []
    for curve in BANKS:
        keys = np.asarray(curve[::-1])
        s = np.r_[0,np.cumsum(np.linalg.norm(np.diff(keys[:,:2],axis=0),axis=1))]
        t = np.linspace(0,s[-1],int(s[-1]*9))
        samples = np.stack([np.interp(t,s,c) for c in keys.T],axis=1)
        p = gaussian_filter1d(samples[:,:2],3.4,axis=0,mode='nearest')
        n = np.gradient(p,axis=0)[:,::-1]*[1,-1]
        n /= np.linalg.norm(n,axis=1,keepdims=True)
        result.append((p,n,samples[:,2],cKDTree(p)))
    return result


def garden_beds(v):
    ids = np.flatnonzero((v[:,0]>303)&(v[:,0]<323)&(v[:,2]<-309)&(v[:,2]>-327))
    xy = v[ids][:,[0,2]]*[1,-1]
    for p,n,h,tree in banks():
        d,i = tree.query(xy)
        side = np.sum((xy-p[i])*n[i],axis=1)
        # 아래쪽 경사는 그대로 두고 갓돌 안쪽만 거의 평평한 밭으로 잇는다.
        weight = np.clip((side-.08)/.51,0,1)*np.clip((2.45-d)/.92,0,1)
        target = h[i]-.095+.08*side
        v[ids,1] += weight*(target-v[ids,1])


def field_wall(p,n,h):
    rows = []
    for i in range(0,len(p),3):
        def point(dist,z):
            x,y = p[i]+n[i]*dist
            return [x,z,-y]
        top = h[i]+.018*np.sin(1.3*i)
        rows.append([point(-.13,top-2.38),point(.07,top),point(.54,top),point(.59,top-2.38)])
    yield from stone_faces(np.asarray(rows))


def grade(path,name,v,tri):
    if name not in ('T_ground','R_roji','T_terrace','R_informal','R_conc_stair','W_ishizumi'):
        return v,tri
    tree,w,h = profile(path)
    if name in ('R_conc_stair','W_ishizumi'):
        ctr = v[tri].mean(1)
        x,y = ctr[:,0],-ctr[:,2]
        ids = np.flatnonzero((x>300)&(x<358)&(y>264.5)&(y<324))
        d,i = tree.query(ctr[ids][:,[0,2]]*[1,-1])
        margin = .56 if name=='R_conc_stair' else -.19
        use = np.ones(len(tri),bool)
        use[ids[d<w[i]+margin]] = False
        return v,tri[use]
    x,y = v[:,0],-v[:,2]
    ids = np.flatnonzero((x>300)&(x<358)&(y>264.46)&(y<324))
    if not len(ids):
        return v,tri
    d,i = tree.query(v[ids][:,[0,2]]*[1,-1])
    # 1m 지형 격자의 대각선도 연석 안쪽을 가로지르지 않게 한다.
    use = d<w[i]+(1.32 if name=='T_ground' else .18)
    out = v.copy()
    if name=='T_ground':
        garden_beds(out)
    out[ids[use],1] = np.minimum(out[ids[use],1],h[i[use]]-.115)
    return out,tri


def info(path,lane="north_loop"):
    walk,rails,lips = [],[],[]
    rows = courses(path) if lane=="north_loop" else fork(path,lane)
    sides = [[],[]]
    for a,b,h,k,step in rows:
        v = a[1]-a[0]
        v /= np.linalg.norm(v)
        if step:
            edge = a if h<k else b
            across = edge[1]-edge[0]
            across /= np.linalg.norm(across)
            up = np.array([across[1],-across[0]])*np.sign(k-h)
            lips.append([*(edge[0]+across*.12),max(h,k),*(edge[1]-across*.12),max(h,k),*up])
        walk.append([*((a+b)*.5).mean(0),max(h,k) if step else (h+k)*.5])
        for side in range(2):
            sides[side].append([*(a[side]+v*(.105 if side==0 else -.105)),(h+k)*.5 if step else h])
    for side in range(2):
        sides[side].append([*(b[side]+v*(.105 if side==0 else -.105)),k])
    # 안쪽 집과 길이 이어지는 평탄한 참에는 울타리를 두지 않는다.
    if lane in FORKS:
        # 안쪽과 바깥쪽 길이가 다른 굽이에서도 기둥 간격을 지킨다.
        for side in sides:
            run = [side[0]]
            for start,end in zip(side,side[1:]):
                if np.linalg.norm(np.subtract(end,start))>1.6:
                    run.append(np.mean([start,end],axis=0).tolist())
                run.append(end)
            rails.append(run)
        rails.append([sides[0][-1],[*b.mean(0),k],sides[1][-1]])
        return dict(lane=lane,rails=rails,lips=lips,loop_walk=walk)
    start = 0
    for first,last,_ in FORKS.values():
        rails.append(sides[0][start:first+1])
        start = last
    rails.append(sides[0][start:167])
    rails.append(sides[0][168:])
    rails.append([r for r in sides[1] if r[1]>279])
    return dict(lane='north_loop',rails=rails,lips=lips,loop_walk=walk)


def wall(path):
    # B2103 맞은편의 절토면. 돌담 발과 갓돌을 같은 점에서 잇는다.
    bands = []
    for i,(a,b,h,k,_) in enumerate(courses(path)[:59]):
        right = a[0]-a[1]
        right /= np.linalg.norm(right)
        high = np.interp(i,[0,11,15,21,26,37,44,54,58],[26.31,27.45,29.13,30.95,31.63,32.04,32.55,33.12,33.28])
        def point(d,z):
            x,y = a[0]+right*d
            return [x,z,-y]
        bands.append([point(.025,h-.56),point(.21,high),point(.71,high),point(.54,h-.56)])
    yield from stone_faces(np.array(bands))
    for p,n,h,_ in banks():
        yield from field_wall(p,n,h)


def stone_faces(rows):
    for cap in (False,True):
        parts = []
        for a,b in zip(rows,rows[1:]):
            # 골목 쪽에서 보이는 면, 윗면과 배면.
            for j in ((1,) if cap else (0,2)):
                parts.extend([[a[j],b[j],b[j+1]],[a[j],b[j+1],a[j+1]]])
        if not cap:
            a,b = rows[0],rows[-1]
            parts.extend([a[[0,1,2]],a[[0,2,3]],b[[2,1,0]],b[[3,2,0]]])
        faces = np.array(parts,dtype='f')[:,::-1]
        normal = np.cross(faces[:,1]-faces[:,0],faces[:,2]-faces[:,0])
        normal /= np.linalg.norm(normal,axis=1,keepdims=True)
        v = faces.reshape(-1,3)
        yield ('W_kiso' if cap else 'W_ishizumi',[.51,.48,.445],v,normal.repeat(3,axis=0),
               np.full((len(v),2),-128.,'f'),np.arange(len(v)).reshape(-1,3))


def check_clearance(path,z):
    from ground import SCALE,X0,Y0
    span = np.linspace(.055,.945,17)[:,None]
    t = np.linspace(.05,.95,7)[:,None,None]
    for i,(a,b,lo,hi,step) in enumerate(all_rows(path)):
        edges = a*(1-t)+b*t
        across = edges[:,0:1]*(1-span)+edges[:,1:2]*span
        x,y = np.rint((across-[X0,Y0])*SCALE).astype(int).transpose(2,0,1)
        tread = max(lo,hi) if step else lo+t[:,:,0]*(hi-lo)
        excess = (z[y,x]-tread).max()
        if excess>.045:
            raise ValueError(('북쪽 계단 지형 관통',i,float(excess)))


def garden(path,read):
    from ground import W,H,X0,Y0,SCALE,VOID,draw
    from shapely import Point
    z = np.full((H,W),VOID,'f')
    for name,_,v,_,_,tri in read(path.with_name('SM_Terrain.glb')):
        if name=='T_ground':
            draw(z,v,tri,slope=2.)
    rng = np.random.default_rng(57139)
    data = path.with_name('world_v11.json')
    check_clearance(data,z)
    world = json.loads(data.read_text())
    homes = union_all([Polygon(a['poly']).buffer(.35) for a in world['houses']])
    road = zone(data)
    plants = json.loads(path.read_text())

    # 동쪽 참에서 물길을 향해 내려다보는 시야를 남긴다.
    for tree in plants:
        if tree[0]=='kusu' and 347<tree[1]<349 and -294<tree[3]<-292:
            tree[4] = .55
        if tree[0]=='kusu' and 311<tree[1]<312 and -305<tree[3]<-303:
            tree[0] = 'shrub'

    def plant(kind,x,y,s):
        h = float(z[round((y-Y0)*SCALE),round((x-X0)*SCALE)])
        site = Point(x,y)
        if h==VOID or homes.contains(site) or road.distance(site)<.23:
            return
        plants.append([kind,round(x,3),round(h-.068,3),round(-y,3),
                       round(s,3),round(rng.uniform(-3,3),3)])

    for x,y,s in [(352,273,.8),(351.2,285,.48),(337,294.4,.94),(329,304,1.1),
                  (321,303.8,.45),(309,301,1.16),(304,276.5,.85),
                  (349,307,.96),(357,305,1.08),(338,310,.86),(324,323,1.04),
                  (312,325,1.13),(308,319,.92),(328,316,.85)]:
        plant('kusu',x,y,s)
    for x,y in [(351.4,267.4),(347.9,289),(340.2,289.6),(332,295.6),(319.1,296.7),
                (310.2,302.5),(299.2,286.9),(302.3,273.3),(293.3,268.6),(299.9,270.3)]:
        plant('kaki',x,y,rng.uniform(.85,1.06))
    for i,(a,b,h,k,step) in enumerate(all_rows(data)):
        axis = a[0]-a[1]
        axis /= np.linalg.norm(axis)
        for side in (0,1):
            v = axis*(1-2*side)
            if i<56 and side==0:
                x,y = a[0]+v*rng.uniform(.95,1.36)
                plant('sedge',x,y,rng.uniform(.74,1.23))
                continue
            x,y = a[side]+v*rng.uniform(.43,.91)
            plant('sedge',x,y,rng.uniform(.84,1.34))
            if i%19 in (1,3,5,8,10,11):
                x,y = a[side]+v*rng.uniform(1.21,1.76)
                plant('ajisai' if i%3 or i>=len(courses(data)) else 'shrub',x,y,rng.uniform(.78,1.18))
    # 아래 비탈은 무리지어 핀 수국 사이로 바다 쪽 지붕이 보이게 한다.
    for x,y in [(312,306),(316,310),(321,312.3),(310,311),(351,286),(355,291),(357,289),
                (329.3,305.6),(338.4,305.4),(354.3,305.1),(314,311.7),(323,312.1)]:
        for i in range(12):
            plant('ajisai' if i%4 else 'shrub',x+rng.normal(0,1.14),y+rng.normal(0,.7),rng.uniform(.76,1.18))
    # 돌담 위의 과수와 아래 그늘의 낮은 풀은 서로 다른 간격으로 심는다.
    for p,n,h,_ in banks():
        for i in range(13,len(p)-8,26):
            x,y = p[i]+n[i]*1.13
            plant('lemon',x,y,rng.uniform(.91,1.24))
        for i in range(3,len(p),3):
            x,y = p[i]-n[i]*rng.uniform(.24,.51)
            plant('sedge',x,y,rng.uniform(.84,1.32))
    for x,y in [(313,318),(318,319),(306,317),(311,321),(314,314),(317,316),
                (325,321),(321,323.5),(337.7,304),(340,302.6),(350,298),
                (355,297),(357,300),(359,295),(361,292),(359,302),(330,303)]:
        for _ in range(30):
            a,b = x+rng.normal(0,1.2),y+rng.normal(0,.82)
            if b>326 or any(tree.query([a,b])[0]<.22 for _,_,_,tree in banks()):
                continue
            plant('sedge',a,b,rng.uniform(.69,1.35))
    # 능선 너머의 숲이 끊어져 보이지 않게 키가 다른 수관을 겹친다.
    for x,y,s in [(319.3,325.72,.97),(326.9,325.6,1.12),(330.7,323.86,.81)]:
        plant('kusu',x,y,s)
    for x,y in [(318.1,323.9),(322.3,324.45),(327.6,323.25),(316.3,325.1)]:
        plant('kaki',x,y,rng.uniform(.79,.97))
    for x,y in [(317,324.6),(319.4,323.8),(322,324.4),(326,322.9),(320.2,317.5),
                (311.45,323.35),(357,295.1),(360.7,298.7),(358,300.9)]:
        for j in range(11):
            a,b = x+rng.normal(0,.75),y+rng.normal(0,.53)
            if b<326.72:
                plant('shrub' if j%5==0 else 'sedge',a,b,rng.uniform(.72,1.21))
    # 기존 나무도 바뀐 밭 높이에 맞춘다.
    for tree in plants:
        kind,x,_,nz,_,_ = tree
        if not (303<x<323 and 309<-nz<326.8):
            continue
        level = z[round((-nz-Y0)*SCALE),round((x-X0)*SCALE)]
        if level!=VOID and any(t.query([x,-nz])[0]<2.65 for _,_,_,t in banks()):
            tree[2] = round(float(level)-.068,3)
    # 길과 계단 사이의 비탈에만 심고 두 현관의 참과 난간 앞은 비운다.
    for kind,x,y,size in twin_bank():
        plant(kind,x,y,size)
    clear_homes(plants)
    path.write_text(json.dumps(plants,separators=(',',':')))


def home_sites():
    from pathlib import Path
    data = Path(__file__).resolve().parents[1]/'terrain/data/base.json'
    houses = [r for r in json.loads(data.read_text())['buildings']
              if r['id'] in ('B2093','B2101','B2105')]
    if len(houses)!=3:
        raise ValueError('북쪽 주택 윤곽 확인')
    return houses


def clear_homes(plants):
    from shapely import Point
    houses = [Polygon(r['poly']) for r in home_sites()]
    # 아래쪽 쪽문에 이어지는 현관 네 단과 위쪽 측면 계단까지 비운다.
    bounds = union_all(houses+[Polygon([(317.17,300.29),(319.21,300.4),(319.14,301.56),(317.09,301.46)]),
                               Polygon([(341.42,303.0),(344.77,303.21),(344.66,304.55),(341.34,304.34)])])
    plants[:] = [p for p in plants if not (310<p[1]<358 and -316<p[3]<-276 and
                bounds.distance(Point(p[1],-p[3]))<(.75 if p[0] in ('kusu','kaki') else .06))]


# B2079와 B2092가 한 계단을 공유한다. 좌우 두 문 앞에서만 폭을 넓힌다.
ORIGIN = np.array([297.09,291.01])
FRONT = np.array([.53324109,-.8459633])
SIDE = np.array([-FRONT[1],FRONT[0]])


def twin_cut(name,v,n,uv,tri,cut):
    if name not in ('R_conc_stair','W_ishizumi','W_kenchi','T_ground','T_terrace'):
        return v,n,uv,tri
    x,h,z = v[tri].mean(1).T
    near = (x>294)&(x<304)&(z< -281)&(z> -294)
    if name=='R_conc_stair':
        # 두 집에 따로 붙어 서로 겹치던 30단과 31단, 각 현관의 짧은 참.
        old = (x>296.6)&(x<302.65)&(z< -282.3)&(z> -291.46)
        return v,n,uv,tri[~old]
    if not near.any():
        return v,n,uv,tri
    local = v.copy()
    local[:,0] = (v[:,::2]*[1,-1]-ORIGIN)@SIDE
    local[:,2] = -(v[:,::2]*[1,-1]-ORIGIN)@FRONT
    # 계단 몸통 안쪽만 자른다. 난간 바깥 돌은 남겨서 비탈을 받친다.
    q,n,uv,t = cut(local,n,uv,tri[near],[(-.26,.67,.16,9.14),(-2.19,1.78,.07,1.13)])
    extra = q[len(v):]
    extra[:,::2] = (ORIGIN+extra[:,:1]*SIDE-extra[:,2:3]*FRONT)*[1,-1]
    return np.vstack([v,extra]),n,uv,np.vstack([tri[~near],t])


@lru_cache(maxsize=2)
def twin(path):
    rows = courses(path)
    start = np.array([rows[166][0][0],[301.6,283.28]])
    bottom = np.array([rows[168][0][0],[301.98,282.56]])
    top = ORIGIN+FRONT*1.16+np.outer([.84,-.41],SIDE)
    edges = np.linspace(start,top,31)
    levels = np.linspace(34.69,40.31,31)
    stairs = [(bottom,start,levels[0],levels[0],False)]
    stairs += [(a,b,h,k,True) for a,b,h,k in zip(edges,edges[1:],levels,levels[1:])]
    edge = np.outer([1.81,-2.23],SIDE)+ORIGIN
    stairs.append((edge+FRONT*1.16,edge-FRONT*.07,40.31,40.31,False))
    tiles = [Polygon([*a,*b[::-1]]) for a,b,*_ in stairs]
    landing = union_all(tiles)
    if (landing.geom_type!='Polygon' or landing.interiors or
            abs(sum(tile.area for tile in tiles)-landing.area)>1.e-6 or
            landing.intersection(zone(path)).area>1.e-6):
        raise ValueError("공동 계단과 고갯길 사이의 디딤판 중첩 또는 틈")
    return stairs


def twin_info(path):
    rows = twin(path)
    rails,lips,walk = [],[],[]
    for a,b,h,k,step in rows:
        walk.append([*((a+b)*.5).mean(0),k])
        if step:
            u = (a[1]-a[0])/np.linalg.norm(a[1]-a[0])
            lips.append([*(a[0]+.1*u),k,*(a[1]-.1*u),k,*(-FRONT)])
    for side in (0,1):
        edge = []
        for i in [1,5,9,13,17,21,25,29,30]:
            a,b,h,k,_ = rows[i]
            p = (a+b)*.5
            edge.append([*(p[side]*.92+p[1-side]*.08),k])
        end = rows[-1][0][side]
        corner = [*(end-FRONT*.08+SIDE*(.09 if side else -.09)),40.31]
        if np.linalg.norm(np.subtract(corner,edge[-1]))>1.4:
            edge.append(np.mean([edge[-1],corner],axis=0).tolist())
        edge.append(corner)
        rails.append(edge)
    return dict(lane='twin_porch',rails=rails,lips=lips,entry=True,porch_walk=walk)

def twin_bank():
    rng = np.random.default_rng(2092)
    for i in range(63):
        d = rng.uniform(1.54,6.95)
        u = rng.uniform(1.18,2.65)
        x,y = ORIGIN+SIDE*u+FRONT*d
        flower = i%11==0
        yield ('ajisai' if flower else 'sedge'),x,y,rng.uniform(.86,1.28)


def seat_twin(v):
    x,h,z = v.T
    foot = (x>301.58)&(x<303.01)&(z> -283.35)&(z< -281.94)
    h[foot] = np.minimum(h[foot],34.66)
    corner = (x>298.28)&(x<298.76)&(z> -290.58)&(z< -290.0)
    h[corner] = np.minimum(h[corner],40.08)
