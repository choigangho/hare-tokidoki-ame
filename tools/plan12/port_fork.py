"""항구 삼거리의 윗길과 내리막. 서로 높이가 다른 포장 사이에 석축을 세운다."""
import numpy as np
from shapely import Polygon, constrained_delaunay_triangles, polygons, union_all
from port_road import offset

# x, y, 윗길, 아랫길. 내리막이 시작되는 끝점은 높이를 공유한다.
SEAM = np.array([[42.11,92.15,29.82,27.73],[42.56,92.51,29.84,27.96],
                 [43.25,92.94,29.87,28.34],[44.15,93.31,29.91,28.75],
                 [45.1,93.65,29.96,29.15],[46.,94.0,30.,29.56],
                 [46.83,94.34,30.04,30.04]])


def corner(v):
    # 동쪽 골목에 붙는 굽이에서 포장 옆면과 석축 윗점을 함께 올린다.
    x,h,z = v.T
    use = (x>=46.)&(x<47.91)&(z< -91.34)&(z> -93.41)&(h>28.51+.60*(x-46.))&(h<29.81)
    use &= abs(-z-91.35-1.21*(x-46.))<.29
    moved = v.copy()
    moved[use,1] += .357*np.clip((x[use]-46.)/1.79,0,1)
    return moved


def fork(v,n,uv,t):
    v = corner(v)
    x,h,z = v.T
    region = (x>=41.92)&(x<=48.02)&(z<=-91)&(z>=-95.01)&(h>26)
    old = region[t].all(1)&(n[t[:,0],1]>.001)
    q = v[t[old]]
    # 기존 포장 경계의 모든 점을 보존한다. 옹벽의 양쪽에서만 같은 위치에 높이를 둘로 나눈다.
    area = union_all(polygons(q[:,:,[0,2]]*[1,-1]))
    keys = {(float(x),float(-z)):float(h) for x,h,z in q.reshape(-1,3)}
    rim = list(area.exterior.coords)[:-1]
    start = min(range(len(rim)),key=lambda i:np.linalg.norm(SEAM[0,:2]-rim[i]))
    rim = rim[start:]+rim[:start]
    if rim[1][1]<rim[0][1]:
        rim = rim[:1]+rim[:0:-1]
    # 윗길 경계에서 합류점까지는 95 m 격자 위의 점으로 잇는다.
    end = rim.index((47.,95.))
    seam = [rim[0]]+list(map(tuple,SEAM[1:,:2]))
    faces = []
    for outline,index in [(rim[:end+1]+seam[:0:-1],2),(rim[end:]+seam,3)]:
        keys.update(zip(seam,SEAM[:,index]))
        patch = Polygon(outline)
        for tri in constrained_delaunay_triangles(patch).geoms:
            ring = list(tri.exterior.coords)[:3]
            if not tri.exterior.is_ccw:
                ring.reverse()
            faces.append([[a,keys[a,b],-b] for a,b in ring])
    faces = np.asarray(faces,dtype='f')
    normal = np.cross(faces[:,1]-faces[:,0],faces[:,2]-faces[:,0])
    if abs(normal[:,1].sum()/2-area.area)>.0001:
        raise ValueError('항구 삼거리 포장 이음 확인')
    # 같은 높이로 이어지는 포장 안에서만 면적 가중 평균으로 삼각형 경계를 누른다.
    pts = faces.reshape(-1,3)
    unique,index = np.unique(pts,axis=0,return_inverse=True)
    smooth = np.zeros_like(unique)
    np.add.at(smooth,index.ravel(),normal.repeat(3,axis=0))
    smooth /= np.linalg.norm(smooth,axis=1,keepdims=True)
    ids = np.arange(len(v),len(v)+len(pts),dtype=t.dtype).reshape(-1,3)
    return (np.vstack([v,pts]),np.vstack([n,smooth[index.ravel()]]),
            np.vstack([uv,pts[:,[0,2]]]),np.vstack([t[~old],ids]))


def wall():
    faces = []
    top = SEAM[:,[0,2,1]]*[1,1,-1]
    base = top.copy()
    base[:,1] = SEAM[:,3]-.32
    for i in range(len(top)-1):
        a,b = top[i:i+2]
        c,d = base[i:i+2]
        faces.extend([[a,c,b],[b,c,d]])
    faces = np.asarray(faces,dtype='f')
    normals = np.cross(faces[:,1]-faces[:,0],faces[:,2]-faces[:,0])
    normals /= np.linalg.norm(normals,axis=1,keepdims=True)
    v = faces.reshape(-1,3)
    return 'W_ishizumi',[.54,.51,.48],v,normals.repeat(3,axis=0),v[:,[0,1]],np.arange(len(v)).reshape(-1,3)


def guard(world):
    road = next(r for r in world['roads'] if r['pts'][0][:2]==[47.16,95.03] and r['pts'][-1][:2]==[28.85,100.37])
    p = np.array(road['pts'][17:5:-1])
    edge = np.column_stack([offset(p,road['w']/2-.19),p[:,2]])
    wall_top = SEAM[:-1,:3].copy()
    wall_top[:,1] += .207
    return dict(lane='port_road',rails=[np.vstack([edge,[41.62,92.83,29.81],wall_top]).round(4).tolist()],lips=[])


def gutter(road,world):
    from descent import project
    r = next(r for r in world['roads'] if r['pts'][0][:2]==[47.16,95.03] and r['pts'][-1][:2]==[12.65,56.26])
    x,h,z = road.mean(1).T
    area = road[(x>23)&(x<47)&(z<-70)&(z>-94)&(h>18)].astype(float)
    return project(area,offset(np.array(r['pts'][4:27]),r['w']/2-.235),half=.136)


def banks(terrain,world,scatter):
    from shapely import LineString, box, unary_union
    patch = Polygon([(38,91),(39,95),(44,95),(47,93.5),(50.8,93.5),
                     (55.6,88),(54.7,85),(51,87),(47,89),(43,88)])
    limits = []
    for r in world['roads']:
        line = LineString([p[:2] for p in r['pts']])
        if line.distance(patch)<2:
            limits.append(line.buffer(r['w']*.5+.17))
    for item in world['houses']:
        house = Polygon(item['poly']).buffer(0)
        if house.distance(patch)<1:
            limits.append(house.buffer(.42))
    bed = patch.difference(unary_union(limits))
    v,t = next((p,t) for k,_,p,_,_,t in terrain if k=='T_ground')
    x,h,z = v[t].mean(1).T
    q = v[t[(x>36)&(x<58)&(z<-84)&(z>-96)&(h>23)]]
    plants = []
    scatter(q,box(35,81,59,98).difference(bed),np.random.default_rng(47095),
            plants,'서쪽 삼거리 석축 아래',.012)
    plants.extend(orchard(v,t,scatter))
    plants.extend(coffee_garden(v,t,scatter))
    return plants


def crest(terrain):
    # 국숫집 맞은편 돌담의 윗점. 도로에 평행하지만 중간에 기울기와 높이가 바뀐다.
    p,t = next((p,t) for k,_,p,_,_,t in terrain if k=='W_ishizumi')
    p = p[np.unique(t)]
    x,h,z = p.T
    edge = p[(x>28)&(x<40)&(-z-x>46)&(-z-x<49)&(h>23.5)]
    edge = edge[np.argsort(-edge[:,1])]
    top = edge[np.unique(edge[:,0],return_index=True)[1]]
    if len(top)<2 or np.linalg.norm(np.diff(top,axis=0),axis=1).max()>.55:
        raise ValueError('국숫집 맞은편 석축 윗선 끊김')
    return top.astype(float).round(4).tolist()


def orchard(v,t,scatter):
    from shapely import box
    from west_view import ground_heights
    # 윗길에서 항구가 보이는 중앙은 풀밭으로 남기고, 돌담 쪽으로만 가지가 걸치게 한다.
    x,h,z = v[t].mean(1).T
    q = v[t[(x>24)&(x<43)&(z<-71)&(z>-94)&(h>22)]]
    bed = Polygon([(26.94,73.26),(28.52,74.8),(39.16,87.63),(41.1,90.1),
                   (38.3,91.6),(34.1,89.1),(30.7,84.7),(29.3,80.3),(26.9,76.6)])
    rows = []
    rng = np.random.default_rng(229731)
    scatter(q,box(20,65,49,98).difference(bed),rng,rows,'국숫집 맞은편 비탈',.023)
    for row in rows:
        if row[0]=='sedge':
            if np.cos(row[1]*1.9+row[3]*.71)>.51:
                row[0] = 'fern'
                row[4] *= 1.34
            elif rng.random()<.32:
                row[0] = 'meadow'
    a,b,c = q.transpose(1,0,2)
    for species,x,y,size in [
            ('kusu',36.95,87.83,.69),('lemon',29.4,78.6,1.08),('lemon',34.25,85.4,.93),
            ('shrub',28.26,75.65,.76),('shrub',29.6,76.88,.52),('shrub',31.18,79.32,.73),
            ('shrub',33.75,82.2,.61),('shrub',34.6,83.18,.49),('shrub',35.68,84.66,.58),
            ('shrub',37.3,87.12,.73),('shrub',38.44,87.76,.52),('shrub',39.1,89.12,.65)]:
        heights = ground_heights(a,b,c,x,y)
        if not len(heights):
            raise ValueError(f'국숫집 앞 나무 아래 지면 없음 {x},{y}')
        rows.append([species,x,round(float(heights.max())-.13,3),-y,size,round(rng.uniform(-3,3),3)])
    return rows


def retaining_banks(v,t):
    # B2254 뒤채와 위쪽 밭 사이. 흙이 수직으로 늘어난 면만 돌담으로 바꾼다.
    x,h,z = v.T
    region = (x>=17)&(x<=23)&(z<=-92.9)&(z>=-96.01)&(h>21)
    # LN145 아래의 옆면은 삼거리 돌담과 직각에 가깝게 만난다.
    fork = (x>31.8)&(x<=34.05)&(z<=-99.88)&(z>=-103.01)&(h>28.4)
    ids = np.flatnonzero(region[t].all(1)|fork[t].all(1))
    a,b,c = v[t[ids]].transpose(1,0,2)
    normal = np.cross(b-a,c-a)
    steep = abs(normal[:,1])<np.linalg.norm(normal,axis=1)*.54
    # 도로로 꺾이는 끝 두 면도 같은 석축으로 잇는다.
    bounds = v[t[ids]]
    # 윗집 주변의 작은 수직 마감은 기존 겹침 정리에 맡긴다.
    steep &= region[t[ids]].all(1)|(np.ptp(bounds[:,:,1],axis=1)>1.1)
    steep |= region[t[ids]].all(1)&(bounds[:,:,0].min(1)>=22)&(bounds[:,:,2].max(1)>-94.7)
    selected = ids[steep]
    if region[t[selected]].all(1).sum()<20 or fork[t[selected]].all(1).sum()<5:
        raise ValueError('찻집과 삼거리 석축 지면 확인')
    # 각 면을 독립시켜 밭의 윗면과 법선을 공유하지 않는다.
    pts = v[t[selected]].reshape(-1,3)
    normals = normal[steep]
    normals /= np.linalg.norm(normals,axis=1,keepdims=True)
    wall = ('W_ishizumi',[.54,.51,.48],pts,normals.repeat(3,axis=0),
            pts[:,[0,1]],np.arange(len(pts),dtype=t.dtype).reshape(-1,3))
    return wall,np.delete(t,selected,axis=0)


def coffee_garden(v,t,scatter):
    from shapely import box
    from west_view import ground_heights
    x,h,z = v[t].mean(1).T
    q = v[t[(x>15)&(x<25)&(z<-94)&(z>-101)&(h>25.9)]]
    bed = Polygon([(16.2,97.2),(18.4,95.14),(22.4,95.08),(23.31,96.18),
                   (23.91,98.6),(19.5,99.4),(15.9,99.1)])
    rows = []
    rng = np.random.default_rng(2254)
    scatter(q,box(14,93,26,102).difference(bed),rng,rows,'찻집 석축 위',.044)
    for species,x,y,size in [
            ('lemon',19.43,96.87,1.08),('shrub',18.34,95.51,.83),
            ('shrub',19.12,95.23,.58),('shrub',21.54,95.36,.68),
            ('shrub',22.38,95.56,.89),('shrub',22.98,96.73,.58)]:
        heights = ground_heights(*q.transpose(1,0,2),x,y)
        if not len(heights):
            raise ValueError(f'찻집 뒷밭 지면 확인 {x},{y}')
        rows.append([species,x,round(float(heights.max())-.13,3),-y,size,round(rng.uniform(-3,3),3)])
    return rows


def coffee_turn(v,n,t,wall=False):
    # 찻집 내리막과 윗길의 표고를 가까운 중심선 하나로 고르면 양쪽 모서리에 턱이 생긴다.
    # 굽이 안에서만 두 종단을 섞고, 포장 옆면과 축대 윗점도 같은 높이에 맞춘다.
    x,h,z = v.T
    ids = np.flatnonzero((x>24.8)&(x<32)&(z<-96)&(z>-101.8)&(h>26))
    if not len(ids):
        return v,n
    dx,dy = x[ids]-28.85,-z[ids]-100.37
    s,d = .81*dx-.5865*dy,-.5865*dx-.81*dy
    def smooth(a):
        a = np.clip(a,0,1)
        return a*a*(3-2*a)
    weight = smooth((3.2-abs(s))/1.3)*smooth((3.95-d)/1.35)*smooth((d+.1)/.86)
    ids,s,d,weight = [a[weight>0] for a in (ids,s,d,weight)]
    if not len(ids):
        return v,n
    # 윗길 종단, 모서리, 찻집 쪽 횡단을 함께 통과하는 완만한 곡면.
    from scipy.interpolate import RBFInterpolator
    controls = np.array([[-3,0,28.39],[-2,0,28.42],[-1,0,28.45],[0,0,28.48],[1,0,28.61],[2,0,28.77],[3,0,28.92],
                         [-3,1.4,28.39],[-2.3,1.75,28.29],[2.3,1.75,28.62],[3,1.4,28.92],
                         [-1.4,3.2,27.58],[1.4,3.2,27.58],[0,3.2,27.58],[0,1.65,28.12]])
    grade = RBFInterpolator(controls[:,:2],controls[:,2],smoothing=.24)(np.column_stack([s,d]))
    key,index = np.unique(v[ids,::2],axis=0,return_inverse=True)
    top = np.full(len(key),-np.inf)
    np.maximum.at(top,index.ravel(),h[ids])
    rim = top[index.ravel()]
    delta = weight*(grade-rim)
    if wall:
        delta[h[ids]<rim-.001] = 0
    v = v.copy()
    v[ids,1] += delta
    if wall:
        return v,n
    # 1 m 격자의 대각선이 빛에 드러나지 않도록 윗면의 법선만 면적으로 가중 평균한다.
    active = np.zeros(len(v),bool)
    active[ids] = True
    tris = t[active[t].any(1)]
    tris = tris[(n[tris,1]>.001).all(1)]
    a,b,c = v[tris].transpose(1,0,2)
    normals = np.cross(b-a,c-a)
    if not len(tris):
        return v,n
    _,index = np.unique(v[tris].reshape(-1,3),axis=0,return_inverse=True)
    blended = np.zeros((index.max()+1,3))
    np.add.at(blended,index.ravel(),normals.repeat(3,axis=0))
    blended /= np.maximum(1.e-9,np.linalg.norm(blended,axis=1,keepdims=True))
    n = n.copy()
    use = active[tris.ravel()]
    n[tris.ravel()[use]] = blended[index.ravel()[use]]
    return v,n
