"""N142. 전망길에서 동쪽 돌계단으로 내려와 밭 돌담 밑을 따라 북쪽으로 꺾이는 모퉁이.

촬영 자리는 집 모서리의 방위로 구했다(150.95, 154.25, 마을 방위=사진 방위-77도).
옛 갈림길이 있던 자리는 사진의 밭이다. 치수는 눈높이 1.55 m를 가정한 추정값이다.
"""
from functools import lru_cache
import json
import numpy as np
from shapely import LineString, Polygon, Point, contains_xy, union_all
import east_climb
from north_loop import stone_faces

FENCE = 145.22          # 윗골목과 밭 사이의 울타리
JOIN = 6.817            # LN053의 옛 단 가운데 이 거리부터 남긴다
JOIN_LEVEL = 33.58
KEPT = 19

# 서쪽 갈림에서 동쪽 모퉁이까지. (x, 남쪽 끝 y, 북쪽 끝 y, 윗면)
STAIR = [(146.35,153.96,154.98,37.75),(146.72,153.98,154.96,37.59),(147.10,154.00,154.93,37.42),
         (147.49,154.02,154.92,37.25),(147.90,154.03,154.91,37.08),(148.46,154.00,154.91,36.93),
         (148.80,153.97,154.91,36.78),(149.13,153.93,154.90,36.63),(149.46,153.88,154.90,36.48),
         (149.79,153.82,154.89,36.33),(150.13,153.76,154.89,36.18),(150.48,153.68,154.88,36.03)]
FOOT = 35.90
# 모퉁이 뒤 북쪽 내리막. (밭 쪽 x,y, 집 쪽 x,y, 높이)
LANE = [(150.42,154.92,151.86,154.98,35.90),(150.16,156.35,151.44,156.45,35.52),
        (150.04,157.75,151.24,157.70,35.10),(150.22,159.35,151.46,158.95,34.68),
        (150.72,161.05,151.96,160.40,34.24)]


@lru_cache(maxsize=1)
def lower(path):
    world = json.loads(path.read_text())
    return next(l for l in world['lanes'] if l['id']=='LN053')


def end_edge(path):
    line = LineString(np.asarray(lower(path)['pts'])[:,:2])
    p,q = (np.array(line.interpolate(JOIN+d).coords[0]) for d in (-.3,.3))
    t = (q-p)/np.linalg.norm(q-p)
    left = np.array([-t[1],t[0]])
    mid = (p+q)/2
    return mid+left*.72,mid-left*.68


def stairs():
    rows = []
    for (x,s,n,h),(u,a,b,_) in zip(STAIR,STAIR[1:]+[(150.86,153.62,154.90,0)]):
        rows.append((np.array([[u,b],[u,a]]),np.array([[x,n],[x,s]]),h,h,True))
    return rows


def corner():
    # 디딤 끝에서 곧바로 방향을 트는 참. 배수구가 있는 바깥쪽을 조금 넓힌다.
    a = np.array([[150.84,154.93],[150.84,153.58]])
    b = np.array([[151.90,154.99],[151.98,153.72]])
    return [(b,a,FOOT,FOOT,False)]


def descent(path):
    stations = [*LANE,(*np.concatenate(end_edge(path)),JOIN_LEVEL)]
    rows = []
    for (*p,h),(*q,k) in zip(stations,stations[1:]):
        # 길을 따라 볼 때 오른쪽(집), 왼쪽(밭) 순서.
        a,b = np.array(p).reshape(2,2)[::-1],np.array(q).reshape(2,2)[::-1]
        n = max(2,round(np.linalg.norm((b-a).mean(0))/.4))
        for i in range(n):
            r,s = i/n,(i+1)/n
            rows.append((a+(b-a)*r,a+(b-a)*s,h+(k-h)*r,h+(k-h)*s,False))
    # 모퉁이 첫 줄은 계단 끝 참과 겹치지 않게 참의 높이에서 시작한다.
    return rows


def link(path):
    # 비스듬한 이음 끝에서 절단 상자가 함께 잘라 낸 옛 단 세 개를 같은 높이로 다시 놓는다.
    edges = [np.array(end_edge(path))[::-1],
             np.array([[152.75,163.72],[151.627,164.567]]),
             np.array([[153.00,163.98],[151.892,164.848]]),
             np.array([[153.348,164.168],[152.221,165.197]])]
    return [(a,b,h,h,False) for a,b,h in zip(edges,edges[1:],[33.557,33.388,33.219])]


def courses(path):
    return [*link(path),*descent(path),*corner(),*stairs()]


def cuts(path):
    boxes = [(146.35,151.98,152.35,156.32),(FENCE,150.12,156.3,163.95)]
    for a,b,*_ in descent(path):
        p = np.vstack((a,b))
        boxes.append((p[:,0].min(),p[:,0].max()+.06,p[:,1].min(),p[:,1].max()))
    return boxes


def cut(path,name,pos,normals,uv,tri,clip):
    if name.startswith(('R_','T_','W_')):
        pos,normals,uv,tri = clip(pos,normals,uv,tri,cuts(path))
        if name=='T_ground':
            # 이웃 땅의 이음 처리를 같이 받도록 따로 두지 않고 한 면망에 넣는다.
            for _,_,v,n,t,f in ground(path):
                tri = np.vstack((tri,f.astype(tri.dtype)+len(pos)))
                pos,normals,uv = np.vstack((pos,v)),np.vstack((normals,n)),np.vstack((uv,t))
    return pos,normals,uv,tri


def rim(path):
    # 밭 끝을 받치는 돌담. 길 왼쪽 가장자리를 그대로 따른다.
    pts = [np.array([150.40,155.02])]+[np.array(p[:2]) for p in LANE[1:]]+[end_edge(path)[0]]
    return np.array(pts)


def field_level(x,y):
    # 울타리 밑이 가장 높고 길 쪽으로 낮아진다. 북쪽은 돌담과 함께 천천히 내려간다.
    t = np.clip((np.asarray(x)-FENCE)/5.,0,1)
    n = np.clip((np.asarray(y)-155.)/9.,0,1)
    return 37.06-.72*t**1.4-.55*n*t+.045*np.sin(1.9*x+.7*y)*np.sin(1.3*y)


def bank_level(x,y):
    x,y = np.asarray(x),np.asarray(y)
    step = np.interp(x,[s[0] for s in STAIR],[s[3] for s in STAIR])
    t = np.clip((153.95-y)/1.5,0,1)
    return step+.10+.34*np.sin(t*np.pi*.62)+.03*np.sin(5*x+3*y)


def sheet(area,level,name='T_ground',cell=.32):
    from shapely import constrained_delaunay_triangles,get_parts,get_coordinates,box
    x0,y0,x1,y1 = area.bounds
    faces = []
    for x in np.arange(x0,x1,cell):
        for y in np.arange(y0,y1,cell):
            part = area.intersection(box(x,y,x+cell,y+cell))
            if part.area<1e-5:
                continue
            for t in get_parts(constrained_delaunay_triangles(part)):
                p = get_coordinates(t)[:3]
                if np.linalg.det(p[1:]-p[:1])<0:
                    p = p[::-1]
                faces.append(np.column_stack([p[:,0],level(p[:,0],p[:,1]),-p[:,1]]))
    q = np.array(faces,dtype='f')
    n = np.cross(q[:,1]-q[:,0],q[:,2]-q[:,0])
    n /= np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9)
    n *= np.sign(n[:,1:2])
    v = q.reshape(-1,3)
    return name,[.42,.36,.27],v,n.repeat(3,axis=0).astype('f'),(v[:,[0,2]]*.5).astype('f'),np.arange(len(v)).reshape(-1,3)


def field(path):
    edge = rim(path)
    # 윗골목 울타리에서 돌담 윗면까지. 계단 옆 블록담이 남쪽 경계다.
    return Polygon([(FENCE,155.12),*edge.tolist(),(edge[-1][0]-.9,163.95),(FENCE,163.95)]).buffer(0)


def bank():
    return Polygon([(146.35,152.35),(151.2,152.35),(151.2,153.64),(150.48,153.68),(149.46,153.88),
                    (148.46,154.0),(146.35,153.98)])


def ground(path):
    yield sheet(field(path),field_level)
    yield sheet(bank(),bank_level)


def walls(path):
    pts = rim(path)
    line = LineString(pts)
    row = []
    for s in np.linspace(0,line.length,26):
        p,q = (np.array(line.interpolate(np.clip(s+d,0,line.length)).coords[0]) for d in (-.2,.2))
        t = (q-p)/np.linalg.norm(q-p)
        out = np.array([t[1],-t[0]])
        c = np.array(line.interpolate(s).coords[0])
        top = float(field_level(*c))+.06+.05*np.sin(4.1*s)
        def at(d,h):
            a = c+out*d
            return [a[0],h,-a[1]]
        row.append([at(.09,33.),at(-.03,top),at(-.13,top),at(-.13,33.)])
    yield from stone_faces(np.array(row)[::-1])
    # 울타리 밑 낮은 축대와 바깥 비탈의 받침.
    row = [[[FENCE+.13,36.2,-y],[FENCE+.05,z+.05,-y],[FENCE-.13,z+.05,-y],[FENCE-.13,36.2,-y]]
           for y,z in [(155.1,37.42),(157.2,37.32),(158.6,37.36),(160.2,37.78),(162.,38.5),(163.9,39.12)]]
    yield from stone_faces(np.array(row))
    row = [[[x,32.2,-152.22],[x,float(bank_level(x,152.36)),-152.36],[x,float(bank_level(x,152.36)),-152.62],[x,32.2,-152.62]]
           for x in np.linspace(146.3,151.25,12)]
    yield from stone_faces(np.array(row))


def pads(path):
    yield from east_climb.slabs(stairs(),depth=2.4)
    yield from east_climb.slabs(corner(),depth=4.2)
    yield from east_climb.slabs(descent(path),depth=3.6)
    yield from east_climb.slabs(link(path),depth=2.4)


def area(path):
    return union_all([Polygon([*a,*b[::-1]]).buffer(.01) for a,b,*_ in courses(path)])


def details(path):
    lips = [[u,a+.05,h,u,b-.05,h,-1,0] for (x,s,n,h),(u,a,b,_) in zip(STAIR,STAIR[1:]+[(150.86,153.62,154.90,0)])]
    wall = [[146.48,155.04,37.60],[147.5,155.04,37.2],[148.5,155.03,36.86],[149.72,155.03,36.32]]
    # 마을 안쪽으로 미끄러지지 않게 비탈 바깥에 세운 흰 난간.
    white = [[146.56,152.72,38.05],[147.6,152.66,37.70],[148.8,152.62,37.2],[150.0,152.66,36.66],
             [150.95,152.98,36.2]]
    side = np.array([r[0][0] for r in descent(path)]+[descent(path)[-1][1][0]])
    levels = [r[2] for r in descent(path)]+[JOIN_LEVEL]
    fence = [[151.92,153.80,FOOT]]+[[*p,h] for p,h in zip(side,levels)]
    walk = [[*((a+b)/2).mean(0),(h+k)/2] for a,b,h,k,_ in stairs()+corner()+descent(path)]
    # 맨흙. 울타리에서 밭 가운데까지와 계단 남쪽 비탈은 풀빛 땅 위에 흙을 한 겹 얹는다.
    soil = []
    for area_,level in [(field(path),field_level),(bank(),bank_level)]:
        v = sheet(area_,level)[2]+[0,.018,0]
        soil.extend(np.round(v,3).ravel().tolist())
    return dict(lane='lookout_bend',soil=soil,lips=np.round(lips,4).tolist(),rails=[],
                wall=np.round(wall,4).tolist(),white=np.round(white,4).tolist(),
                mesh=np.round(fence,4).tolist(),rim=[[*np.round(p,4).tolist(),round(float(field_level(*p)),4)] for p in rim(path)],
                walk=np.round(walk,4).tolist())


def garden(trees,path):
    plants = json.loads(trees.read_text())
    closed = union_all([field(path),bank(),area(path).buffer(.1)])
    plants = [r for r in plants if not (144<r[1]<153 and 151<-r[3]<165 and closed.contains(Point(r[1],-r[3])))]
    rng = np.random.default_rng(142)
    edge = LineString(rim(path))
    bed = field(path)
    for _ in range(900):
        x,y = rng.uniform(FENCE+.4,152.),rng.uniform(155.3,163.6)
        if not contains_xy(bed,x,y):
            continue
        d = edge.distance(Point(x,y))
        # 넓은 잎은 길 쪽 돌담 위에 모이고 울타리 쪽은 맨흙이다.
        if d>2.5 or rng.random()<d/2.6:
            continue
        kind = 'ajisai' if rng.random()<.34 else ('fern' if rng.random()<.5 else 'shrub')
        size = rng.uniform(.5,.95)*(1. if kind!='shrub' else .5)
        plants.append([kind,round(x,3),round(float(field_level(x,y))-.05,3),round(-y,3),round(size,3),round(rng.uniform(-3,3),3)])
    # 두 낮은 집 사이의 골짜기. 난간 너머 발밑이 온통 수풀로 덮인다.
    low = Polygon([(151.3,151.2),(153.4,152.3),(156.2,153.6),(160.5,151.6),(157.5,150.6),(153.6,152.2),(151.6,149.6),(149.2,146.6),(147.6,147.4),(148.6,151.6)])
    houses = union_all([Polygon(h['poly']).buffer(.25) for h in json.loads(path.read_text())['houses'] if h['id'] in ('B2340','B2343','B2344')])
    low = low.difference(houses)
    x0,y0,x1,y1 = low.bounds
    for _ in range(420):
        x,y = rng.uniform(x0,x1),rng.uniform(y0,y1)
        if contains_xy(low,x,y) and np.hypot(x-150.95,y-154.25)>2.1 and y<152.1+max(0.,x-151.)*.6:
            h = 31.1+max(0.,150.8-x)*.6
            plants.append(['shrub' if rng.random()<.75 else 'fern',round(x,3),round(h,3),round(-y,3),round(rng.uniform(1.,1.9),3),round(rng.uniform(-3,3),3)])
    trees.write_text(json.dumps(plants,separators=(',',':')))
