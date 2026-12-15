"""피아노 교실 앞에서 LN069와 LN130을 이어 윗길로 나가는 계단."""
from functools import lru_cache
import json
import numpy as np
from scipy.interpolate import CubicSpline
from scipy.spatial import cKDTree
from shapely.geometry import Polygon
import east_climb


@lru_cache(maxsize=2)
def courses(path):
    # 두 옛 계단의 접점은 77 cm 떠 있었다. 굽이 한가운데에 평평한 참을 남긴다.
    world = json.loads(path.read_text())
    lanes = {a['id']:np.array(a['pts'])[::-1,:2] for a in world['lanes']}
    lower,upper = lanes['LN069'],lanes['LN130']
    road = next(r for r in world['roads'] if np.linalg.norm(np.array(r['pts'][-1][:2])-[4.03,67.71])<.01)
    p = np.array([[-5.43,25.38],[-5.86,30],[-6.32,34.9],lower[0],lower[5],
                  [-5.54,41.09],[-5.62,42.04],upper[4],[-7.97,44.65],upper[13],
                  upper[20],upper[24],upper[28],upper[41],upper[48],upper[-1],road['pts'][-1][:2]])
    # 0은 경사판. 마지막 다섯 단은 두 도로의 표고차를 흡수한다.
    heights = [2.76,2.78,2.97,3.67,4.86,5.71,5.71,6.39,7.22,7.56,9.23,9.9,10.23,13.12,14.52,15.27,16.11]
    steps = [0,0,0,4,7,5,0,4,5,2,10,4,2,17,8,4,5]
    widths = [1.66,1.47,1.07,.96,.96,.87,.87,.87,.9,.91,.92,.89,.88,.89,.9,.96,1.07]
    t = np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]
    curve = CubicSpline(t,p,bc_type='natural')
    def ring(s):
        tangent = curve(s,1)
        side = tangent[::-1]*[1,-1]/np.linalg.norm(tangent)
        return curve(s)+np.outer([1.,-1.],side)*np.interp(s,t,widths)
    rows = []
    for i in range(1,len(p)):
        count = steps[i] or int(np.ceil((t[i]-t[i-1])/.51))
        edges = [ring(s) for s in np.linspace(t[i-1],t[i],count+1)]
        levels = np.linspace(heights[i-1],heights[i],count+1)
        for a,b,h,k in zip(edges,edges[1:],levels,levels[1:]):
            if not Polygon([*a,*b[::-1]]).is_valid or np.min(np.linalg.norm(b-a,axis=1))<.085:
                raise ValueError(('피아노 골목 계단 모서리 교차',i,a,b))
            rows.append((a,b,h,k,bool(steps[i])))
    # 왼쪽 미닫이문까지 같은 높이로 포장을 넓혀 뾰족하게 남던 도로 끝을 덮는다.
    for a,b,h,k,step in rows:
        if a[1,1]>=34:
            break
        a[1,0] = np.interp(a[1,1],[25.2,28.6,30.4,32.8,34],[-7.55,-10.36,-10.,-8.25,-7.34])
    return rows


def pads(path):
    rows = courses(path)
    yield from east_climb.slabs(rows,depth=5.6)


@lru_cache(maxsize=2)
def profile(path):
    pts = []
    for a,b,h,k,step in courses(path):
        for f in np.arange(0,1,.2):
            edge = a*(1-f)+b*f
            pts.append([*edge.mean(0),np.linalg.norm(edge[1]-edge[0])*.5,h+(k-h)*f])
    x,y,width,level = np.array(pts).T
    return cKDTree(np.c_[x,y]),width,level


def grade(path,name,v,tri):
    tree,w,level = profile(path)
    if name in ('R_roji','R_conc_stair','R_conc_plain'):
        mid = v[tri].mean(1)
        x,y = mid[:,0],-mid[:,2]
        ids = np.flatnonzero((x>-11)&(x<5)&(y>36)&(y<68))
        d,i = tree.query(np.c_[x[ids],y[ids]])
        # 짧은 LN009는 윗집으로 분기하던 예전 계단이다.
        old = (d<w[i]+.88)|((x[ids]>-9.6)&(x[ids]<-2)&(y[ids]<45.7))
        keep = np.ones(len(tri),bool)
        keep[ids[old]] = False
        return v,tri[keep]
    # 윗집 B2253의 격자식 축대만 새 돌담 안쪽으로 물린다.
    if name in ('W_ishizumi','T_terrace'):
        x,h,z = v.T
        top = (x>0)&(x<7.1)&(z<-71)&(z>-77)&(abs(h-19.65)<.01)
        ids = np.unique(tri[top[tri].any(1)])
        if name=='T_terrace':
            ids = np.flatnonzero(top|((x>0)&(x<7.1)&(z<-71)&(z>-77)&(abs(h-19.15)<.01)))
        if len(ids):
            v = v.copy()
            v[ids,2] = np.minimum(z[ids],np.minimum(x[ids]-77.36,-72.17-(x[ids]-5.22)*1.24))
    if name=='T_ground':
        x,h,z = v.T
        mask = (x>.28)&(x<5.32)&(x-z>74.9)&(x-z<77.47)&(h>15.)
        v = v.copy()
        v[mask,1] = np.minimum(h[mask],18.18-.083*x[mask]+.84*(x[mask]-z[mask]-77.29))
    if name in ('W_ishizumi','T_ground'):
        x,h,z = v.T
        # 차도 위로 솟은 기존 석축의 끝을 새 모서리 뒤로 넣는다.
        edge = (x>5.25)&(x<7.7)&(z<-71.45)&(z>-74.75)&(h<19.53)&(h>17)&(abs(z+72.07+(x-5.22)*1.26)<.7)
        v = v.copy()
        v[edge,0] -= .31
    if name not in ('T_ground','T_terrace','W_ishizumi','W_kenchi','W_kiso','W_rc','R_asphalt'):
        return v,tri
    x,y = v[:,0],-v[:,2]
    ids = np.flatnonzero((x>-12)&(x<7)&(y>25)&(y<69))
    if not len(ids):
        return v,tri
    d,i = tree.query(np.c_[x[ids],y[ids]])
    margin = 1.05 if name=='T_ground' else .31
    use = d<w[i]+margin
    if name=='R_asphalt':
        use &= y[ids]<67.9
    out = v.copy()
    out[ids[use],1] = np.minimum(v[ids[use],1],level[i[use]]-.11)
    if name=='W_ishizumi':
        # 참을 마주보는 돌담 아래가 비탈에 닿을 때까지 내린다.
        face = v[tri]
        mid = face.mean(1)
        inside = (mid[:,0]>-7.3)&(mid[:,0]<-3.7)&(mid[:,2]<-43.7)&(mid[:,2]>-45.4)
        wall = inside & (np.ptp(face[:,:,1],axis=1)>.65)
        foot = tri[wall][face[wall,:,1]<7.35]
        out[foot,1] = np.minimum(out[foot,1],2.31)
    return out,tri


def stairs(path):
    rows = courses(path)
    return rows[next(i for i,row in enumerate(rows) if row[4]):]


def info(path):
    rows = stairs(path)
    rails = [[],[]]
    lips,walk = [],[]
    for a,b,h,k,step in rows:
        cross = a[1]-a[0]
        cross /= np.linalg.norm(cross)
        if step:
            lips.append([*(a[0]+cross*.12),k,*(a[1]-cross*.12),k,cross[1],-cross[0]])
        for side in range(2):
            rails[side].append([*(a[side]+cross*(.105 if not side else -.105)),(h+k)*.5 if step else h])
        walk.append([*((a+b)*.5).mean(0),k if step else (h+k)*.5])
    for side in range(2):
        rails[side].append([*(b[side]+cross*(.105 if not side else -.105)),k])
    landing = [i for i,row in enumerate(rows) if not row[4]]
    return dict(lane='piano_lane',rails=rails,lips=lips,walk=walk,
                gate=[landing[0],landing[-1]+1],
                porch_rail=[[-4.52,41.36,5.71],[-4.2,41.36,5.79],[-3.89,41.36,5.95],
                       [-3.53,41.36,6.03],[-2.36,41.36,6.03],[-2.24,42.83,6.03]])


def bank(path):
    # 이전 계단이 차지했던 지형 구멍. 아래쪽 집터와 계단 몸통 뒤에서 연속된 비탈로 닫는다.
    x,y = np.meshgrid(np.arange(-20,5.01,.5),np.arange(30,62.01,.5))
    tree,w,level = profile(path)
    d,i = tree.query(np.c_[x.ravel(),y.ravel()])
    d = np.maximum(0,d-w[i]).reshape(x.shape)
    h = level[i].reshape(x.shape)-.34-d*.76
    # 집터 경계에서 내려앉혀 바깥쪽 벽이 파묻히지 않게 한다.
    cap = np.interp(y,[32,37,40,44,47,51,57,62],[2.35,2.48,2.66,5.8,6.6,8.7,10.3,11.5])
    h = np.minimum(h,cap)
    h -= np.maximum.reduce([x-1,-11-x,34-y,y-59,np.zeros_like(x)])*1.4
    # 옛 절토면 뒤의 빈 골을 흙으로 채운다. 양쪽 집의 기초로 갈수록 낮춘다.
    shoulder = np.interp(y,[37,41,43,45,49,53,58],[2.2,3.,5.41,6.83,7.37,8.1,9.2])
    shoulder -= np.maximum(0,abs(x+9.1)-1.33)*.58
    shoulder -= np.maximum(0,y-48)*np.maximum(0,-9-x)*.16
    h = np.maximum(h,np.minimum(shoulder,level[i].reshape(x.shape)-.27+.16*d))
    h = np.maximum(h,2.21-np.maximum.reduce([-18-x,x-3,32-y,y-60,np.zeros_like(x)]))
    h -= np.maximum(0,y-58)*1.77
    yield soil(x,y,h)

    # 윗집 축대가 곧아지면서 남은 반 칸씩의 빈 절토면을 비탈로 잇는다.
    x,y = np.meshgrid(np.arange(-.5,6.1,.25),np.arange(69,78.6,.25))
    reach = x+y-77.29
    h = 18.76-.083*x+.84*reach
    h -= 2.4*np.maximum.reduce([np.zeros_like(x),.65-x,x-5.14,reach-.16,-reach-1.3])
    yield soil(x,y,h)

    yield from porch(path)


def soil(x,y,h):
    v = np.stack([x,h,-y],axis=-1).reshape(-1,3).astype('f')
    dy,dx = np.gradient(h,y[:,0],x[0])
    n = np.stack([-dx,np.ones_like(h),dy],axis=-1).reshape(-1,3).astype('f')
    n /= np.linalg.norm(n,axis=1,keepdims=True)
    m = x.shape[1]
    j = np.arange(x.size).reshape(x.shape)[:-1,:-1].ravel()
    t = (j[:,None]+[0,1,m+1,0,m+1,m]).reshape(-1,3)
    return 'T_ground',[.46,.45,.28],v,n,v[:,::2]*.63,t


def porch(path):
    # B2291 현관은 첫 굽이의 사유지 쪽이다. 안쪽 두 단과 현관참은 보행 지도에서 제외한다.
    def section(x,lo,hi):
        return np.array([[x,lo],[x,hi]])
    apron = [section(-4.83,41.26,42.32),section(-4.22,41.26,42.66),
             section(-3.9,41.26,43.05),section(-3.56,41.26,43.48),
             section(-2.93,41.26,44.94),np.array([[-2.26,41.26],[-1.99,44.94]])]
    levels = [5.71,5.71,5.87,6.03,6.03,6.03]
    runs = [(a,b,h,k,k>h) for a,b,h,k in zip(apron,apron[1:],levels,levels[1:])]
    yield from east_climb.slabs(runs,depth=4.05)
    # 옹벽의 세로 면을 계단과 같은 단면에서 뽑아 옆에서 콘크리트 몸통이 보이지 않게 한다.
    from north_loop import stone_faces
    front = []
    for edge,z in zip(apron,levels):
        x,y = edge[0]
        front.append([[x,2.,-y-.12],[x,z-.08,-y-.12],[x,z-.08,-y+.043],[x,2.,-y+.09]])
    yield from stone_faces(np.array(front))
    rows = stairs(path)
    for side in (0,1):
        sections = []
        for edge,z in [(a,h) for a,b,h,k,s in rows]+[(rows[-1][1],rows[-1][3])]:
            normal = edge[side]-edge[1-side]
            normal /= np.linalg.norm(normal)
            def point(offset,alt):
                u,v = edge[side]+normal*offset
                return [u,alt,-v]
            sections.append([point(-.09,z-5.65),point(-.09,z-.066),point(.068,z-.066),point(.086,z-5.65)])
        yield from stone_faces(np.array(sections)[::1 if side==0 else -1])


def upper_road(world):
    # 계단 위부터 다음 굽이까지 한 줄로 이은 실측 차도.
    roads = {tuple(r['pts'][-1][:2]):r for r in world['roads']}
    first = roads[4.03,67.71]
    second = roads[tuple(first['pts'][0][:2])]
    return np.array(first['pts'][::-1]+second['pts'][-2::-1]),first['w']*.5


def drain(road,world):
    from descent import project
    line,half = upper_road(world)
    xy = line[1:-1,:2]
    right = np.gradient(xy,axis=0)[:,::-1]*[1,-1]
    xy = xy+right/np.linalg.norm(right,axis=1)[:,None]*(half-.285)
    x,h,z = road.mean(1).T
    return project(road[(x>2)&(x<32)&(z<-65)&(z>-103)&(h>14)].astype(float),xy,half=.168)


def garden(path,terrain,world):
    # 도로와 계단 사이에 남은 절토면을 따라 심고 바다가 보이는 가운데는 낮게 비운다.
    from shapely import LineString, contains_xy, prepare, unary_union
    line,half = upper_road(world)
    road = LineString(line[:,:2])
    stairs = LineString([a.mean(0) for a,*_ in courses(path.with_name("world_v11.json"))])
    margin = Polygon([(-9,51),(-3,51),(1,57),(17,59),(26,72),(32,95),(27,96),
                      (9,74),(3,69),(-6,64)])
    forbidden = [stairs.buffer(1.24),road.buffer(half+.26)]
    for house in world['houses']:
        poly = Polygon(house['poly']).buffer(0)
        if margin.intersects(poly):
            forbidden.append(poly.buffer(.62))
    bed = margin.difference(unary_union(forbidden))
    prepare(bed)
    trees = json.loads(path.read_text())
    rng = np.random.default_rng(1269130)
    pos,tri = next((p,t) for k,_,p,_,_,t in terrain if k=='T_ground')
    x,_,z = pos[tri].mean(1).T
    q = pos[tri[(x>-10)&(x<34)&(z<-50)&(z>-98)]]
    a,b,c = q.transpose(1,0,2)
    n = np.cross(b-a,c-a)
    weights = np.where(n[:,1]>.36*np.linalg.norm(n,axis=1),n[:,1],0.).astype(float)
    ids = rng.choice(len(q),int(weights.sum()*7),p=weights/weights.sum())
    u,v = rng.random((2,len(ids),1))
    roots = a[ids]*(1-np.sqrt(u))+(b[ids]*v+c[ids]*(1-v))*np.sqrt(u)
    roots = roots[contains_xy(bed,roots[:,0],-roots[:,2])]
    cells = set()
    def put(kind,p,size):
        x,h,z = p
        trees.append([kind,*np.round([x,h-.058,z,size,rng.uniform(-3,3)],3)])
    for p in roots:
        x,h,z = p
        patch = np.sin(.88*x+.54*z)+np.cos(1.62*x-.91*z)+.44*np.sin(3.2*x+.28*z)
        cell = round(x*4),round(z*4)
        if cell in cells or patch<rng.uniform(-1.4,1.1):
            continue
        cells.add(cell)
        kind = 'sedge'
        if patch>1.3 and rng.random()<.087:
            kind = 'ajisai' if z>-76 else 'shrub'
        size = rng.uniform(.38,.67) if kind=='shrub' else rng.uniform(.64,1.29)
        put(kind,p,size)
    # 감귤나무는 위쪽 완경사에만 둔다. 지붕이 내려다보이는 낮은 턱은 그대로 둔다.
    index = cKDTree(roots[:,[0,2]])
    for x,y in [(9,65),(12,68),(15,70),(20,76),(21,80),(24,82),(26,86)]:
        d,i = index.query([x,-y])
        if d<.65:
            put('lemon',roots[i],rng.uniform(.83,1.12))
    path.write_text(json.dumps(trees,separators=(',',':')))
