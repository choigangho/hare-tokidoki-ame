"""LN043 굽이에서 LN090을 따라 LN025로 올라가는 동쪽 골목."""
from functools import lru_cache
import json
import numpy as np
from scipy.ndimage import gaussian_filter1d
from scipy.spatial import cKDTree
from shapely import LineString, Polygon, union_all, contains_xy
from thresholds import slab

# 지도 표본 번호, 마감 높이, 여기까지의 단 수. 0인 곳은 이웃 문 앞의 완만한 참.
LANDINGS = [(0,12.08,0),(1.6,12.08,0),(11.8,13.77,10),(13.6,13.80,0),
            (18.8,14.44,4),(24,14.48,0),(30,14.44,0),(37,14.61,0),
            (46.8,15.78,7),(49.1,15.86,0),(52,16.36,3),(54,16.41,0),
            (63.4,17.39,6),(65.6,17.46,0),(72,18.45,6),(74,18.51,0),
            (80.4,19.67,7),(83.5,19.88,0),(91,20.27,0),(102,20.55,0),
            (113,20.75,0),(116.7,20.87,0),(123.8,22.02,7),(126.6,22.09,0),
            (132.2,22.73,4),(134.6,22.80,0),(140.6,23.48,4),(142,23.51,0)]


@lru_cache(maxsize=2)
def lane(path):
    world = json.loads(path.read_text())
    p = next(np.array(a['pts'])[::-1,:2] for a in world['lanes'] if a['id']=='LN090')
    if len(p)!=143 or np.linalg.norm(p[0]-[362.9,189.17])>.03:
        raise ValueError('LN090 지도 시작점과 단면 표본 수 확인')
    return p


def zone(world):
    lanes = {a['id']:LineString(np.array(a['pts'])[:,:2]) for a in world['lanes']}
    return union_all([lanes['LN043'].buffer(1.09),lanes['LN090'].buffer(1.23),
                      lanes['LN025'].buffer(.84)])


@lru_cache(maxsize=2)
def courses(path):
    p = lane(path)
    grid = np.arange(len(p))
    # 왼편 B2123의 현관 세 단과 B2121의 모서리, B2118의 문턱을 돌아 오른다.
    bias = np.interp(grid,[0,28,32,35,40,44,53,60,71,77,82,89,118,124,142],
                    [0,0,.18,.38,.37,.21,.09,0,0,.11,.11,0,.07,.08,0])
    n = np.gradient(p,axis=0)[:,::-1]*[1,-1]
    n /= np.linalg.norm(n,axis=1,keepdims=True)
    center = gaussian_filter1d(p+bias[:,None]*n,1.12,axis=0,mode='nearest')
    center[[0,-1]] = p[[0,-1]]
    direction = np.gradient(center,axis=0)
    direction /= np.linalg.norm(direction,axis=1,keepdims=True)
    center[0,1] -= .65
    center[-1,1] += .46
    width = np.interp(grid,[0,12,28,33,38,46,60,72,80,85,107,116,124,140],
                      [1.22,1.11,1.13,.91,.87,.92,1.04,1.08,.96,.98,.99,.91,.91,1.04])

    def edge(t):
        def at(data):
            return np.array([np.interp(t,grid,a) for a in data.T])
        v = at(direction)
        across = np.array([-v[1],v[0]])/np.linalg.norm(v)
        return at(center)+np.outer([-1,1],across)*np.interp(t,grid,width)

    result = []
    for (i,h,_),(j,k,count) in zip(LANDINGS,LANDINGS[1:]):
        m = count or int(np.ceil(j-i))
        rings = [edge(t) for t in np.linspace(i,j,m+1)]
        for r,(a,b) in enumerate(zip(rings,rings[1:])):
            top = h+(k-h)*(r+1)/m
            start = h+(k-h)*r/m
            if not Polygon([a[0],b[0],b[1],a[1]]).is_valid:
                raise ValueError(('LN090 단면 교차',i,r))
            result.append((a,b,start,top,count>0))
    return result


def pads(path):
    yield from slabs(courses(path))
    yield from doorstep()


DOOR = np.array([356.93198,16.85,-214.41443])
FRONT = np.array([.78864419,0.,-.61484981])


def doorstep():
    # B2116의 문 앞. 석축 윗면은 그대로 두고 길까지 42 cm를 두 번에 나눈다.
    at = np.array([347.66736,21.15,-242.27307])
    normal = np.array([.98487312,0.,-.17327696])
    yield slab(at,normal,-.84,.84,.48,1.083,-.207,.72)
    # B2121. 석축을 덮는 참에서 아래쪽 길로 17 cm씩 내려간다.
    yield slab(DOOR,FRONT,-.84,.81,-.055,.61,.009,1.06)
    yield slab(DOOR,FRONT,-.98,.79,.34,.89,-.16,.90)
    yield slab(DOOR,FRONT,-1.11,.028,.53,1.17,-.33,.76)
    # 높은 쪽 계단과 기초 사이의 틈은 낮은 화분대로 잇는다.
    yield slab(DOOR,FRONT,.79,1.56,-.075,.54,.024,1.15)


def slabs(rows,depth=1.32):
    for a,b,base,top,step in rows:
        if step:
            top = max(top,base)
        width = np.linalg.norm(a[1]-a[0])
        run = np.linalg.norm((b-a).mean(0))
        part = slab(np.zeros(3),np.array([0.,0.,1.]),0,width,0,run,top,depth)
        v,n = part[2:4]
        u,t = v[:,0:1]/width,v[:,2:3]/run
        xy = (1-t)*(a[0]+u*(a[1]-a[0]))+t*(b[0]+u*(b[1]-b[0]))
        v[:,[0,2]] = xy*[1,-1]
        if not step:
            v[:,1] += (base-top)*(1-t[:,0])
        p,q,r = v.reshape(-1,3,3).transpose(1,0,2)
        normal = np.cross(q-p,r-p)
        n[:] = np.repeat(normal/np.linalg.norm(normal,axis=1,keepdims=True),3,axis=0)
        if n[0,1]<.92:
            raise ValueError(('LN090 뒤집힌 단',a,b))
        yield part


def trim(v,tri):
    x,h,y = v[tri].mean(1).T
    remove = ((x>361)&(x<365)&(-y>189.08)&(-y<195)&(h<13.8))
    remove |= (x>358)&(x<362)&(-y>209)&(-y<212)
    remove |= (x>351.5)&(x<355)&(-y>222)&(-y<227)
    remove |= (x>348)&(x<351)&(-y>245)&(-y<248.3)
    return tri[~remove]


@lru_cache(maxsize=2)
def profile(path):
    sections = courses(path)
    entries = [(a.mean(0),np.linalg.norm(a[0]-a[1])*.5,h) for a,b,h,k,step in sections]
    pts,w,h = map(np.array,zip(*entries))
    return cKDTree(pts),w,h


def grade(path,name,pos):
    if name not in ('T_ground','T_terrace','R_roji','R_informal'):
        return pos
    x,_,z = pos.T
    use = (x>346)&(x<367)&(z<-188.7)&(z>-257.32)
    if not use.any():
        return pos
    tree,w,h = profile(path)
    v = pos[use].copy()
    d,idx = tree.query(v[:,[0,2]]*[1,-1])
    inside = d<w[idx]+(.55 if name=='T_ground' else .14)
    v[inside,1] = np.minimum(v[inside,1],h[idx[inside]]-.13)
    out = pos.copy()
    out[use] = v
    return out


def info(path):
    lips,rail,route = [],[],[]
    for a,b,h,k,step in courses(path):
        cross = a[1]-a[0]
        cross /= np.linalg.norm(cross)
        up = np.array([cross[1],-cross[0]])
        if step:
            lips.append([*(a[0]+cross*.127),k,*(a[1]-cross*.04),k,*up])
        rail.append([*(a[0]+cross*.11),.5*(h+k) if step else h])
        route.append([*a.mean(0),h])
    rail.append([*(b[0]+cross*.11),k])
    route.append([*b.mean(0),k])
    # 양 끝은 포장이 이웃 골목 안으로 겹치는 곳이다. 보행 경로는 참 안쪽에서 잇는다.
    route[0] = [*((np.array(route[0][:2])+route[1][:2])*.5),route[0][2]]
    route[-1] = [*((np.array(route[-1][:2])+route[-2][:2])*.5),route[-1][2]]
    return dict(lane='east_climb',lips=lips,rails=[rail],walk=route)


def paving(z,x0,y0,scale,path):
    pave_rows(z,x0,y0,scale,courses(path))
    # 기존 계단을 다시 그린 뒤 겹치는 구간에만 발판 높이를 복원한다.
    from ground import draw
    for _,_,v,_,_,tri in doorstep():
        draw(z,v,tri)


def pave_inset(z,x0,y0,scale,rows,inset):
    def inner(edge):
        delta = edge[1]-edge[0]
        offset = delta*(inset/np.linalg.norm(delta))
        return np.array([edge[0]+offset,edge[1]-offset])
    pave_rows(z,x0,y0,scale,[(inner(a),inner(b),h,k,step) for a,b,h,k,step in rows])


def pave_rows(z,x0,y0,scale,rows,*,raise_above=None):
    # 디딤판 모서리의 둥근 줄눈은 보행 높이에서 제외한다.
    for a,b,base,top,step in rows:
        poly = Polygon([a[0],b[0],b[1],a[1]]).buffer(.002)
        left,low,right,high = poly.bounds
        iy,ix = np.mgrid[round((low-y0)*scale):round((high-y0)*scale)+1,
                         round((left-x0)*scale):round((right-x0)*scale)+1]
        x,y = ix/scale+x0,iy/scale+y0
        inside = contains_xy(poly,x,y)
        def distance(edge):
            dx,dy = edge[1]-edge[0]
            return abs((x-edge[0,0])*dy-(y-edge[0,1])*dx)/np.hypot(dx,dy)
        value = max(top,base)
        if not step:
            u,v = distance(a),distance(b)
            value = (base+(top-base)*u/(u+v))[inside]
        if raise_above is not None:
            old = z[iy[inside],ix[inside]]
            value = np.where(old>raise_above,np.maximum(old,value),old)
        z[iy[inside],ix[inside]] = value


def garden(path,read):
    from ground import draw,H,W,X0,Y0,SCALE,VOID
    z = np.full((H,W),VOID,np.float32)
    for name,_,v,_,_,tri in read(path.with_name('SM_Terrain.glb')):
        if name=='T_ground':
            draw(z,v,tri,slope=1.35)
    trees = json.loads(path.read_text())
    across = np.cross([0,1,0],FRONT)
    for side,d,size,yaw in [(1.035,.30,.89,.24),(1.383,.232,.63,2.35)]:
        at = DOOR+across*side+FRONT*d+[0,.024,0]
        trees.append(['bloom',*at.round(3),size,yaw])
    rng = np.random.default_rng(12090)
    data = path.with_name('world_v11.json')
    world = json.loads(data.read_text())
    roads = zone(world)
    # 아래로 내려다보는 바다 쪽 시야는 층계참마다 남긴다.
    for i,(a,b,base,top,step) in enumerate(courses(data)):
        side = (a[0]-a[1])/np.linalg.norm(a[0]-a[1])
        kinds = [('sedge',rng.uniform(.25,.65))]
        if i%23 in (3,5,7,8,10):
            kinds.append(('ajisai' if i%3 else 'shrub',rng.uniform(.74,1.27)))
        if i in (10,23,31,49,58,73,92,105,126):
            kinds.append(('kaki' if i in (23,58,105) else 'lemon',rng.uniform(2.6,3.6)))
        for kind,d in kinds:
            x,y = (a[0]+b[0])*.5+side*d
            h = float(z[round((y-Y0)*SCALE),round((x-X0)*SCALE)])
            if base-3<h<top+1 and not contains_xy(roads,x,y):
                trees.append([kind,round(x,3),round(h-.06,3),round(-y,3),
                              round(rng.uniform(.8,1.25),3),round(rng.uniform(-3,3),3)])
    trees.extend(side_yards(z,roads))
    trees.extend(citrus_bank(z,roads))
    path.write_text(json.dumps(trees,separators=(',',':')))


def side_yards(z,roads):
    from ground import X0,Y0,SCALE
    rng = np.random.default_rng(21182121)
    # 계단 안쪽 둔덕과 윗집 화단 아래. 잎이 통행 폭 안으로 넘어가지 않게 한다.
    clear = roads.buffer(.24)
    for cx,cy,dx,dy,count,species in [
        (351.71,219.92,0,0,1,'lemon'),
        (351.06,221.23,.74,.62,22,'fern'),
        (352.17,220.73,.56,.85,32,'ajisai'),
        (352.38,218.86,.77,.48,24,'meadow'),
        (353.19,218.48,.40,.34,13,'fern'),
        (349.94,229.33,.27,.53,15,'meadow'),
        (350.01,231.12,.24,.63,18,'fern'),
        (348.56,228.18,.52,.16,11,'sedge'),
        (354.93,222.03,.46,.95,28,'fern'),
        (356.26,222.74,.67,.58,22,'ajisai'),
        (354.53,230.29,.48,1.04,26,'meadow')]:
        for i in range(count):
            x,y = rng.normal([cx,cy],[dx,dy])
            if contains_xy(clear,x,y):
                continue
            if cy>227 and cx<351 and abs((x-349.14)*.969+(y-230.21)*.248)<.48:
                continue
            h = z[round((y-Y0)*SCALE),round((x-X0)*SCALE)]
            if 16.6<h<21:
                kind = species if i%4==0 else 'sedge'
                yield [kind,round(x,3),round(float(h)-.06,3),round(-y,3),
                       round(rng.uniform(.82,1.49),3),round(rng.uniform(-3,3),3)]


def citrus_bank(z,roads):
    from ground import X0,Y0,SCALE
    rng = np.random.default_rng(2195)
    clear = roads.buffer(.34)
    # B2195 뒤뜰. 집 뒤와 밭으로 오르는 좁은 돌계단은 비운다.
    for cx,cy,kind,n in [
        (355.30,232.13,'lemon',1),(358.20,234.57,'lemon',1),
        (361.18,235.07,'lemon',1),(359.03,232.11,'lemon',1),
        (353.66,233.64,'meadow',23),(355.32,231.65,'sedge',25),
        (356.35,234.27,'meadow',27),(359.6,233.7,'fern',28),
        (360.46,231.84,'meadow',19),(354.3,235.95,'fern',22),
        (351.9,237.3,'fern',23),(352.8,240.24,'ajisai',27),
        (356.8,237.92,'meadow',28),(355.96,241.03,'fern',22)]:
        for i in range(n):
            x,y = rng.normal([cx,cy],[.77,.52]) if n>1 else (cx,cy)
            if contains_xy(clear,x,y) or (356.82<x<357.98 and 231.55<y<234.7):
                continue
            if (x>359 and y<231.42) or y>241.4 or x>361.75:
                continue
            h = float(z[round((y-Y0)*SCALE),round((x-X0)*SCALE)])
            if 19.<h<21.5:
                size = rng.uniform(1.04,1.42) if n==1 else rng.uniform(.74,1.52)
                yield [kind if i%3==0 else 'sedge',round(x,3),round(h-.06,3),
                       round(-y,3),round(size,3),round(rng.uniform(-3,3),3)]
