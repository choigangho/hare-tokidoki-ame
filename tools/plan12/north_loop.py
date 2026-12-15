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
         (71,33.88,5),(74,34.04,0),(82,35.86,11),(86,36.21,0),
         (92,36.49,0),(96,36.16,2),(104,35.97,0),(112,36.19,0),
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
    return rows


def zone(path):
    return union_all([Polygon([*a,*b[::-1]]) for a,b,*_ in courses(path)])


def pads(path):
    yield from east_climb.slabs(courses(path),depth=3.6)


@lru_cache(maxsize=2)
def profile(path):
    rows = courses(path)
    return (cKDTree([((a+b)*.5).mean(0) for a,b,*_ in rows]),
            np.array([np.linalg.norm(a[1]-a[0])*.5 for a,*_ in rows]),
            np.array([min(lo,hi) for a,b,lo,hi,step in rows]))


def grade(path,name,v,tri):
    if name not in ('T_ground','R_roji','T_terrace','R_informal','R_conc_stair','W_ishizumi'):
        return v,tri
    tree,w,h = profile(path)
    if name in ('R_conc_stair','W_ishizumi'):
        ctr = v[tri].mean(1)
        x,y = ctr[:,0],-ctr[:,2]
        ids = np.flatnonzero((x>300)&(x<351)&(y>264.5)&(y<303))
        d,i = tree.query(ctr[ids][:,[0,2]]*[1,-1])
        margin = .56 if name=='R_conc_stair' else -.19
        use = np.ones(len(tri),bool)
        use[ids[d<w[i]+margin]] = False
        return v,tri[use]
    x,y = v[:,0],-v[:,2]
    ids = np.flatnonzero((x>300)&(x<351)&(y>264.46)&(y<303))
    if not len(ids):
        return v,tri
    d,i = tree.query(v[ids][:,[0,2]]*[1,-1])
    use = d<w[i]+(np.where(i<59,.79,.42) if name=='T_ground' else .18)
    out = v.copy()
    out[ids[use],1] = np.minimum(out[ids[use],1],h[i[use]]-.115)
    return out,tri


def info(path):
    walk,rails,lips = [],[],[]
    rows = courses(path)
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
    rails.append(sides[0])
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
    rows = np.array(bands)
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


def garden(path,read):
    from ground import W,H,X0,Y0,SCALE,VOID,draw
    from shapely import Point
    z = np.full((H,W),VOID,'f')
    for name,_,v,_,_,tri in read(path.with_name('SM_Terrain.glb')):
        if name=='T_ground':
            draw(z,v,tri,slope=2.)
    rng = np.random.default_rng(57139)
    data = path.with_name('world_v11.json')
    world = json.loads(data.read_text())
    homes = union_all([Polygon(a['poly']).buffer(.35) for a in world['houses']])
    road = zone(data)
    plants = json.loads(path.read_text())

    def plant(kind,x,y,s):
        h = float(z[round((y-Y0)*SCALE),round((x-X0)*SCALE)])
        site = Point(x,y)
        if h==VOID or homes.contains(site) or road.distance(site)<.23:
            return
        plants.append([kind,round(x,3),round(h-.068,3),round(-y,3),
                       round(s,3),round(rng.uniform(-3,3),3)])

    for x,y,s in [(352,273,.8),(351.2,285,.92),(337,294.4,.94),(329,304,1.1),
                  (321,303.8,.85),(309,301,1.16),(304,276.5,.85)]:
        plant('kusu',x,y,s)
    for x,y in [(351.4,267.4),(347.9,289),(340.2,289.6),(332,295.6),(319.1,296.7),
                (313.2,302.5),(299.2,286.9),(302.3,273.3),(293.3,268.6),(299.9,270.3)]:
        plant('kaki',x,y,rng.uniform(.85,1.06))
    for i,(a,b,h,k,step) in enumerate(courses(data)):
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
                plant('ajisai' if i%3 else 'shrub',x,y,rng.uniform(.78,1.18))
    path.write_text(json.dumps(plants,separators=(',',':')))
