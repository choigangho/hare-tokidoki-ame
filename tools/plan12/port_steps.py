"""LN011 하단. 차도 경계에 맞춰 비스듬히 시작해 골목 폭으로 펴지는 계단."""
import numpy as np
import east_climb
from thresholds import slab

LEFT, RIGHT = 64., 65.84
TOP = 85.60
FOOT = np.array([[RIGHT,81.63],[LEFT,82.415]])
HEAD = np.array([[RIGHT,TOP],[LEFT,TOP]])
LEVELS = np.linspace(31.48,33.613,13)


def courses():
    edges = np.linspace(FOOT,HEAD,len(LEVELS)+1)
    return [(a,b,h,h,True) for a,b,h in zip(edges,edges[1:],LEVELS)]


def cut(kind,v,n,uv,t,clip):
    if kind in ('R_conc_stair','R_roji'):
        return clip(v,n,uv,t,[(63.65,66.55,81.95,TOP)])
    if kind == 'W_ishizumi':
        # 아래 집터의 돌담 끝이 길 가운데까지 접혀 나오는 부분만 덜어낸다.
        return clip(v,n,uv,t,[(LEFT,RIGHT+.62,81.55,TOP),(69.55,70.53,104.02,104.31)])
    if kind in ('W_kenchi','W_kiso'):
        x,h,z = v[t].mean(1).T
        fold = (x>64.35)&(x<67.95)&(z< -99.76)&(z> -104.05)&(h>34)
        if kind=='W_kiso':
            # 맞은집의 비탈 속에 남은 덮개만 걷고 뒤의 수직 석축은 남긴다.
            fold |= (x>70.67)&(x<72.3)&(z< -104.57)&(z> -105.64)&(h>38)
            fold |= (x>64.8)&(x<67.4)&(z< -95.8)&(z>= -99.76)&(h>35)
        t = t[~fold]
    if kind == 'T_ground':
        t = bank_faces(v,t)
        return clip(v,n,uv,t,[(LEFT,RIGHT,81.55,TOP)])
    return v,n,uv,t


def paving():
    # 각 단을 바로 위 디딤판 속까지 밀어 넣어 모따기 아래로 하늘이 보이지 않게 한다.
    rows = [(a,b+[0,.035],h,h,True) for a,b,h,_,_ in courses()]
    yield from east_climb.slabs(rows,depth=2.9)
    for x,y in FOOT:
        end = courses()[-1][0][int(x==LEFT),1]
        slope = (LEVELS[-1]-LEVELS[0])/(end-y)
        name,tint,v,n,uv,t = slab([0,0,0],[0,0,1],x-.096,x+.096,-end,-y,LEVELS[0]+.12,3.)
        v[:,1] += (-v[:,2]-y)*slope
        n[:,2] += n[:,1]*slope
        n /= np.linalg.norm(n,axis=1,keepdims=True)
        yield name,tint,v,n,uv,t


def details():
    lips,rails = [],[[],[]]
    for a,b,h,_,_ in courses():
        side = a[1]-a[0]
        side /= np.linalg.norm(side)
        forward = side[::-1]*[1,-1]
        ends = a+np.array([[.115],[-.115]])*side+forward*.014
        lips.append([*ends[0],h,*ends[1],h,*forward])
        for i,p in enumerate(a):
            rails[i].append([p[0]+(.023 if i else -.023),p[1]+.028,h])
    rails.append((BEND+[.1,0,0]).tolist())
    return dict(lane='LN011_port',rails=[np.round(run,4).tolist() for run in rails],lips=np.round(lips,4).tolist())


# 길 가장자리의 실제 단면. 꽃마당 계단과 아래 집 진입로 사이의 옹벽과 난간이 공유한다.
RIM = np.array([[71.566,106.545,38.227],[71.225,105.769,38.044],
                [70.883,104.993,37.846],[70.542,104.216,37.663],
                [70.20,103.44,37.497],[70.04,102.96,37.396],
                [69.795,102.008,37.229],[69.551,101.057,37.093],
                [69.42,100.55,36.99]])


# B2271 모서리 여섯 단의 바깥쪽 코와 위아래 길의 접점.
BEND = np.array([[66.007,95.832,35.47],[66.34,96.716,35.87],
                 [66.525,97.235,36.03],[66.665,97.748,36.19],
                 [66.785,98.213,36.35],[66.902,98.665,36.51],
                 [67.014,99.098,36.67],[67.133,99.562,36.67],
                 [67.31,100.247,36.86]])


def facing(rim,drop=.055):
    for a,b in zip(rim,rim[1:]):
        d = b-a
        length = np.linalg.norm(d[:2])
        front = np.array([-d[1],0,-d[0]])/length
        origin = [a[0],0,-a[1]]
        _,_,v,n,uv,t = slab(origin,front,-length-.02,.02,-.42,.04,a[2]-drop,2.5)
        direction = np.array([d[0],0,-d[1]])/length
        v[:,1] += ((v-origin)@direction)*d[2]/length
        n -= n[:,1:2]*direction*d[2]/length
        n /= np.linalg.norm(n,axis=1,keepdims=True)
        yield 'W_ishizumi',[.54,.51,.48],v,n,uv,t


def wall():
    yield from facing(RIM)
    yield from facing(BEND,drop=.205)
    # 차도 쪽 비탈의 잘린 단면을 계단 옆에서 막는다.
    _,_,v,n,uv,t = slab([0,0,0],[0,0,1],RIGHT+.075,RIGHT+.34,-TOP,-81.72,32.32,2.8)
    slope = .39
    v[:,1] += (-v[:,2]-81.72)*slope
    n[:,2] += n[:,1]*slope
    n /= np.linalg.norm(n,axis=1,keepdims=True)
    yield 'W_ishizumi',[.54,.51,.48],v,n,uv,t


def bank_faces(v,t):
    # B2271 뒷비탈의 옹벽이 길 쪽으로 깊이 접혀 생긴 홈. 양 끝을 잇고 기존 경계
    # 정점을 그대로 재사용해 흙 표면과 보행면이 같은 높이로 이어지게 한다.
    from shapely import LineString, Point, Polygon, constrained_delaunay_triangles, polygonize, union_all
    x,h,z = v.T
    local = (x>63)&(x<69)&(z<-98)&(z>-105)&(h>35)
    q = v[t[local[t].all(1)]]
    if not len(q):
        return t
    ids = {tuple(v[i,[0,2]]):i for i in np.flatnonzero(local)}
    surface = union_all([Polygon(face[:,[0,2]]) for face in q])
    ends = [(64.74,-100.30),(65.39,-99.79)]
    seam = LineString([min(ids,key=lambda p: np.linalg.norm(np.subtract(p,end))) for end in ends])
    patches = polygonize([union_all([surface.boundary,seam])])
    patch = next(p for p in patches.geoms if p.contains(Point(66,-102)))
    if not 3.7<patch.area<4.1 or patch.intersection(surface).area>.001:
        raise ValueError('B2271 뒤 비탈 경계 변경')
    faces = []
    for tri in constrained_delaunay_triangles(patch).geoms:
        a,b,c = [ids[p] for p in list(tri.exterior.coords)[:3]]
        if np.cross(v[b]-v[a],v[c]-v[a])[1]<0:
            b,c = c,b
        faces.append([a,b,c])
    return np.vstack([t,np.asarray(faces,dtype=t.dtype)])


def garden(terrain,scatter):
    from shapely import Polygon, box
    v,t = next((v,t) for key,_,v,_,_,t in terrain if key=='T_ground')
    x,h,z = v[t].mean(1).T
    q = v[t[(x>60)&(x<71)&(z<-98)&(z>-109)&(h>35)]]
    verge = Polygon([(62,103.8),(65.6,100),(66.55,100.2),(67.25,102),
                     (67.8,104.8),(66.8,105.4),(65.8,103.65),(63,104.8)])
    rows = []
    scatter(q,box(59,97,72,110).difference(verge),np.random.default_rng(2271),
            rows,'항구 뒷비탈',.047)
    return rows


def buried_shop(kind,v,t):
    # B2280 북쪽은 언덕 옹벽으로 막혀 있다. 서쪽 보행로의 실제 현관은 그대로 둔다.
    if kind not in ('H_frame','H_glass_frost','H_door','H_sf_shutter','H_sf_sign','H_sf_stripe'):
        return t
    from thresholds import ENTRIES,axes
    origin,front = ENTRIES['B2280']
    x,h,z = ((v-origin)@axes(front).T).T
    inside = (x< -4.16)&(x> -5.38)&(z< -.06)&(z> -6.6)&(h>.43)&(h<3.12)
    return t[~inside[t].all(1)]


def recessed_door(v,n,uv,t,clip):
    """B2279. 미닫이문 앞의 내림 계단과 화단 안으로 튀어나오는 비탈만 자른다."""
    q = v[t]
    hit = ((q[:,:,0].max(1)>75)&(q[:,:,0].min(1)<81)&
           (q[:,:,2].max(1)>-120)&(q[:,:,2].min(1)<-112))
    if not hit.any():
        return v,n,uv,t
    # HarborDoor12와 같은 벽면 축. 기존 메시의 다른 정점은 건드리지 않는다.
    along = np.array([-5.31,0.,10.61])
    along /= np.linalg.norm(along)
    up = np.array([0.,1.,0.])
    axes = np.array([along,up,np.cross(along,up)])
    base = [82.02,42.,-122.39]
    ids,local = np.unique(t[hit],return_inverse=True)
    p = (v[ids]-base)@axes.T
    boxes = [(4.24,5.24,-1.492,-.84),(5.24,6.35,-1.502,-.84),
             (6.35,7.95,-1.553,-.84),(7.95,8.46,-1.62,-.74),
             (8.46,9.834,-1.716,-.71),(9.834,10.63,-1.873,-.72)]
    p,m,u,keep = clip(p,n[ids],uv[ids],local.reshape(-1,3),boxes)
    extra = slice(len(ids),None)
    indices = np.concatenate((ids,np.arange(len(v),len(v)+len(p)-len(ids))))
    return (np.vstack((v,(p[extra]@axes+base).astype(v.dtype))),
            np.vstack((n,m[extra])),np.vstack((uv,u[extra])),
            np.vstack((t[~hit],indices[keep].astype(t.dtype))))


def terrace_pass(vertices, indices, clip):
    """꽃마당과 차도 사이. PortPass12와 같은 축에서 기초 바깥 1.29 m만 걷는다."""
    origin = np.array([58.35, 0., -87.52])
    side = np.array([6., 0., -5.])/np.sqrt(61.)
    axes = np.array([side, [0., 1., 0.], np.cross(side, [0., 1., 0.])])
    tri = indices.reshape(-1, 3)
    p = vertices[tri, :3]
    # 낮은 차도와 배수로는 보존한다. 계단 아래쪽으로 내려간 벽은 면 전체를 자른다.
    mask = ((p[:, :, 0].min(1)<60.) & (p[:, :, 0].max(1)>53.) &
            (p[:, :, 2].min(1)<-86.) & (p[:, :, 2].max(1)>-94.) &
            (p[:, :, 1].max(1)>31.5) & (p[:, :, 1].min(1)<34.))
    if not mask.any():
        return vertices, indices
    xyz = (vertices[:, :3]-origin) @ axes.T
    pos, normals, paint, faces = clip(xyz, vertices[:, 3:6], vertices[:, 6:],
                                      tri[mask], [(-.17, 1.12, -.12, 6.12)])
    # 바깥 원본 정점은 회전 오차가 남지 않도록 그대로 둔다.
    tail = slice(len(vertices), None)
    extra = np.column_stack((pos[tail] @ axes+origin, normals[tail], paint[tail]))
    return np.vstack((vertices, extra.astype('f'))), np.vstack((tri[~mask], faces)).ravel()
