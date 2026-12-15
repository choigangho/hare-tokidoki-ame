"""LN039 녹나무 쉼터 건너편. 좁은 아래 입구에서 넓은 윗골목까지."""
import json
import numpy as np
from entries import solids

FOOT, HEAD = 239.22, 233.54
SOUTH, NORTH = 132.28, 134.36
COUNT = 14
RUN = (FOOT-HEAD)/COUNT
LEVELS = np.linspace(11.56,13.92,COUNT)
# 기존 계단이 윗집 앞에서 부채처럼 벌어지는 자리에 계단식 화단을 둔다.
# 동쪽 끝, 서쪽 끝, 외곽, 담 높이
BEDS = [(236.55,235.67,131.04,12.94),(235.67,234.52,130.47,13.37),
        (234.52,233.44,130.32,13.79),(233.44,232.33,130.54,13.95),
        (237.66,236.4,134.98,12.88),(236.4,235.27,135.54,13.55),
        (235.27,234.05,135.82,13.99),(234.05,232.73,136.09,14.34)]
CUT = [(HEAD,FOOT,SOUTH,NORTH)]


def cut_old(p,t):
    x,h,z = p[t].mean(1).T
    old = (x>232.31)&(x<238.17)&(z< -130.3)&(z> -136.1)&(h>11.9)&(h<13.94)
    return t[~old]


# 마지막 단의 앞 모서리 중앙과 오르막 방향.
TOP = np.array([220.81275,0,-154.21625])
UPHILL = np.array([-.245,0,-.9695])
UPHILL /= np.linalg.norm(UPHILL)


def landing(pos,normals,uv,triangles,cut):
    # 윗길 끝의 부채꼴 면을 계단 좌표에서 잘라 마지막 단의 폭을 일정하게 유지한다.
    axes = np.stack([np.cross([0,1,0],UPHILL),[0,1,0],-UPHILL])
    local = (pos-TOP)@axes.T
    result,normals,uv,triangles = cut(local,normals,uv,triangles,[(-1.969,1.969,-.012,.88)])
    if len(result)>len(pos):
        added = result[len(pos):]@axes+TOP
        pos = np.vstack((pos,added.astype(pos.dtype)))
    return pos,normals,uv,triangles


def steps():
    from thresholds import slab
    yield slab(TOP,UPHILL,-1.97,1.97,-.013,.48,22.275,1.24)
    yield slab(TOP,UPHILL,-1.97,1.97,.455,1.25,22.469,1.39)
    # 윗집 현관은 골목보다 49 cm 높다. 세 단을 올라 벽을 따라 오른쪽으로 돈다.
    for start,end,level in [(157.21,157.61,22.62),(157.59,157.99,22.78),(157.97,159.91,22.94)]:
        yield slab([222.64,0,0],[0,0,-1],-.79,.79,start,end,level,1.18)
    # 문을 지나 교정으로 내려가는 북쪽 한 단. 비스듬한 집 기초와 맞물린다.
    yield slab([222.64,0,0],[0,0,-1],-.79,.79,159.9,160.25,22.94,1.16)
    yield slab([222.64,0,0],[0,0,-1],-.39,.79,160.24,160.88,22.79,1.03)
    yield slab([224.52,0,-160.327],[-.940865,0,.338782],-.79,.79,-.08,1.74,22.958,1.47)
    yield slab(BASE,FRONT,-2.35,.093,-.022,1.354,18.14,1.32)
    yield slab(BASE,FRONT,-1.477,.093,1.329,3.014,18.24,1.54)
    for i,h in enumerate(LEVELS):
        x = FOOT-i*RUN
        # 마지막 단은 윗길의 사선 경계 밑까지 한 장으로 잇는다.
        length = RUN + (1.18 if i == COUNT-1 else .013)
        yield slab([x,0,0],[1,0,0],SOUTH,NORTH,-length,0,h,h-10.65)


def paving(grid,block,x0,y0,scale):
    # 윗골목 서쪽 절벽과 뒤편 화단 경계를 따라 난간 안쪽에 보행 폭을 둔다.
    iy,ix = np.mgrid[(153-y0)*scale:(161-y0)*scale,(217-x0)*scale:(225-x0)*scale]
    x,y = ix/scale+x0,iy/scale+y0
    fence = ((x<218.52)&(y>154.43))|((x<221.93)&(y>157.46))
    block[iy[fence],ix[fence]] = True
    # 뒤쪽 기초가 문 앞 발판의 일부와 맞물린다.
    approach = (x>222.04)&(x<223.26)&(y>157.2)&(y<160.25)
    block[iy[approach],ix[approach]] = False
    grid[iy[approach],ix[approach]] = np.select([y[approach]<157.6,y[approach]<157.98],[22.62,22.78],22.94)
    down = (x>221.96)&(x<222.87)&(y>=160.25)&(y<160.88)
    block[iy[down],ix[down]] = False
    grid[iy[down],ix[down]] = 22.79
    iy,ix = np.mgrid[(129-y0)*scale:(137-y0)*scale,(232-x0)*scale:(240-x0)*scale]
    x,y = ix/scale+x0,iy/scale+y0
    for east,west,edge,h in BEDS:
        bed = (x>=west)&(x<=east)&(y>=min(edge,NORTH))&(y<=max(edge,SOUTH))
        block[iy[bed],ix[bed]] = True
    inside = (x>=HEAD)&(x<=FOOT)&(y>SOUTH+.08)&(y<NORTH-.08)
    index = np.clip(np.floor((FOOT-x)/RUN).astype(int),0,COUNT-1)
    grid[iy[inside],ix[inside]] = LEVELS[index[inside]]
    block[iy[inside],ix[inside]] = False

    iy,ix = np.mgrid[(140-y0)*scale:(147-y0)*scale,(224-x0)*scale:(230-x0)*scale]
    x,d = porch_coords(ix/scale+x0,-iy/scale-y0)
    # 끝의 디딤판과 맞물리는 곳에는 기존 계단 높이를 남긴다.
    porch = (x>.07)&(x<1.39)&(d>.31)&(d<2.967)
    block[iy[porch],ix[porch]] = False
    grid[iy[porch],ix[porch]] = np.maximum(grid[iy[porch],ix[porch]],np.where(d[porch]<1.33,18.14,18.24))
    bank = (x>1.47)&(x<2.44)&(d>.22)&(d<2.77)
    block[iy[bank],ix[bank]] = True


def details():
    rails = []
    for edge in (SOUTH+.085,NORTH-.085):
        rail = [[FOOT-i*RUN-.067,edge,h] for i,h in enumerate(LEVELS)]
        rail.append([HEAD-.62,edge,13.96])
        rails.append(rail)
    lips = [[FOOT-i*RUN,SOUTH+.165,h,FOOT-i*RUN,NORTH-.165,h,-1,0]
            for i,h in enumerate(LEVELS)]
    return dict(lane='LN039',lips=lips,rails=rails,
                route=[[FOOT-(i+.5)*RUN,(SOUTH+NORTH)/2,h] for i,h in enumerate(LEVELS)])


def build(groups):
    parts = []
    def box(x,y,z,w,d,h,tint):
        parts.append(([x-236,z,133-y],[w,h,d],tint,np.eye(3)))
    for east,west,edge,h in BEDS:
        inner = SOUTH if edge<SOUTH else NORTH
        x,y = (east+west)/2,(inner+edge)/2
        w,d = east-west,abs(inner-edge)
        stone,cap = (.214,.197,.176),(.345,.329,.294)
        box(x,y,(h+10)/2,w,d,h-10,stone)
        box(x,y,h+.008,w-.12,d-.12,.026,(.105,.07,.045))
        for s in (-1,1):
            box(x+s*(w-.075)/2,y,h+.03,.075,d-.16,.117,cap)
            box(x,y+s*(d-.08)/2,h+.03,w,.08,.117,cap)
    # 아래 네 단 북쪽 절토면. 돌을 계단 뒤로 충분히 물리고 갓만 비탈에 맞춰 기울인다.
    for j in range(4):
        box(239.035-j*.4,134.455,11.58+.134*j,.406,.211,1.065,stone)
    tilt = np.arctan(.335)
    c,s = np.cos(tilt),np.sin(tilt)
    parts.append(([2.423,12.438,-1.452],[1.694,.101,.229],cap,
                  [[c,-s,0],[s,c,0],[0,0,1]]))
    # 차도에서 보이는 옆면은 앞돌 아래의 단차를 한 장의 기울어진 판으로 가린다.
    tilt = np.arctan((LEVELS[1]-LEVELS[0])/RUN)
    c,s = np.cos(tilt),np.sin(tilt)
    parts.append(([1.826,11.58,.73],[2.625,.99,.083],(.277,.267,.248),
                  [[c,-s,0],[s,c,0],[0,0,1]]))
    solids(groups,np.array([236.,0,-133.]),np.eye(3),parts,'Paving')


def garden(dest,source):
    plants = json.loads(dest.read_text())
    rng = np.random.default_rng(39)
    for k,(east,west,edge,h) in enumerate(BEDS):
        inner = SOUTH if edge<SOUTH else NORTH
        nx = max(2,round((east-west)/.246))
        ny = max(2,round(abs(inner-edge)/.261))
        for i in range(nx):
            for j in range(ny):
                x = west+.19+(east-west-.38)*i/(nx-1)+rng.uniform(-.05,.05)
                y = min(edge,inner)+.19+(abs(inner-edge)-.38)*j/(ny-1)+rng.uniform(-.05,.05)
                bloom = (i+2*j+k)%5==1 and (k%3 or j%2)
                size = rng.uniform(.75,1.27) if bloom else rng.uniform(.59,1.15)
                plants.append(['ajisai' if bloom else 'sedge',*np.round(
                    [x,h+.008,-y,size,rng.uniform(-3,3)],3)])
    # 찻집 뒤로 좁아지는 비탈만 심는다. 지면 위 뿌리 높이는 잘린 흙 삼각형에서 얻는다.
    from hillside import scatter
    from shapely import Polygon,box
    edge = [(-4.2,.18),(-.91,.34),(-.52,1.38),(1.69,1.59),(1.9,1.18),
            (10.98,1.24),(10.7,1.91),(8.18,2.02),(4.41,2.57),(2.08,2.65),
            (1.83,2.55),(1.68,1.65),(-.69,1.63),(-1.27,2.56),(-4.3,1.54)]
    area = Polygon([(BASE+SIDE*x+FRONT*d)[::2]*[1,-1] for x,d in edge])
    blocked = box(210,120,250,160).difference(area)
    for kind,_,p,_,_,t in source:
        if kind!='T_ground':
            continue
        x,h,z = p[t].mean(1).T
        q = p[t[(x>221)&(x<234)&(z< -137)&(z> -155)]]
        scatter(q,blocked,rng,plants,'녹나무 계단 찻집',.082)
    dest.write_text(json.dumps(plants,separators=(',',':')))


def bend(p,n,uv,t):
    """윗계단의 첫 굽이. 원래 3, 4단 안쪽이 한 점으로 모여 두 단이 포개진다."""
    from shapely import LineString, Polygon, constrained_delaunay_triangles
    from shapely.geometry.polygon import orient
    from shapely.ops import substring

    q = p[t]
    x,_,z = q.mean(1).T
    high = q[:,:,1].max(1)
    region = (x>223.8)&(x<230.72)&(z< -132.48)&(z> -139.65)&(high>14.67)&(high<16.77)
    if not region.any():
        return p,n,uv,t
    levels = np.unique(high[region])
    if len(levels)!=12:
        raise ValueError('LN039 윗계단 굽이 원본 확인 필요')
    # 기존 디딤판 외곽의 양쪽 꺾임을 따라 따로 길이를 재어 각각 12등분한다.
    # 양 끝은 기존 층계참과 13단의 정점을 그대로 쓴다.
    xy = np.unique(q[region][:,:,[0,2]].reshape(-1,2)*[1,-1],axis=0)
    def edge(anchors):
        ids = [np.linalg.norm(xy-pt,axis=1).argmin() for pt in anchors]
        if np.max(np.linalg.norm(xy[ids]-anchors,axis=1))>.012:
            raise ValueError('LN039 굽이 외곽선 변경')
        return LineString(xy[ids])
    outer = edge([(229.189,132.511),(228.655,132.745),(228.36,132.87),(227.90,133.18),
                  (225.191,135.72),(224.84,136.17),(224.707,136.432),(224.095,137.595)])
    inner = edge([(230.683,136.539),(229.86,136.87),(229.06,137.52),(228.582,138.217),
                  (228.443,138.47),(227.809,139.621)])
    faces = []
    for i,h in enumerate(levels):
        a,b = i/12,(i+1)/12
        left,right = [np.array(substring(line,a,b,normalized=True).coords) for line in (outer,inner)]
        ring = np.vstack([left,right[::-1]])
        for segment in (ring[0]-ring[-1],left[-1]-right[-1]):
            axis = segment[::-1]*[1,-1]/np.linalg.norm(segment)
            if min((left[-1]-left[0])@axis,(right[-1]-right[0])@axis)<.25:
                raise ValueError('LN039 안쪽 디딤 깊이 부족')
        for face in constrained_delaunay_triangles(Polygon(ring)).geoms:
            a,b = np.array(orient(face,1).exterior.coords)[:3].T
            faces.append(np.column_stack([a,np.full(3,h),-b]))
        for j,(a,b) in enumerate(zip(ring,np.roll(ring,-1,axis=0))):
            if j==len(left)-1:
                continue
            wall = np.array([[a[0],h,-a[1]],[a[0],14.35,-a[1]],
                             [b[0],14.35,-b[1]],[b[0],h,-b[1]]])
            faces.extend(wall[[[0,2,1],[0,3,2]]])
    faces = np.asarray(faces,'f')
    normal = np.cross(faces[:,1]-faces[:,0],faces[:,2]-faces[:,0])
    length = np.linalg.norm(normal,axis=1)
    keep = length>1e-7
    v = faces[keep].reshape(-1,3)
    norms = (normal[keep]/length[keep,None]).repeat(3,axis=0)
    coords = v[:,::2].copy()
    vertical = abs(norms[:,1])<.01
    coords[vertical,0] = np.where(abs(norms[vertical,0])>.707,v[vertical,2],v[vertical,0])
    coords[vertical,1] = v[vertical,1]
    ids = np.arange(len(v)).reshape(-1,3)+len(p)
    return np.vstack((p,v)),np.vstack((n,norms)),np.vstack((uv,coords*.5)),np.vstack((t[~region],ids))


def upper(lips):
    """두 난간과 가운데 검사선을 실제로 이어진 45개 단 경계에서 뽑는다."""
    if len(lips)!=44:
        raise ValueError(f'LN039 윗계단 경계 {len(lips)}/44')
    start = [230.67,136.506,14.819,229.202,132.544,14.819,-.934,.355]
    lips = np.array([start,*lips])
    low,high = lips[:,:2],lips[:,3:5]
    across = high-low
    width = np.linalg.norm(across,axis=1)
    if np.min(width)<3.5:
        raise ValueError('LN039 난간 간격 부족')
    side = across/width[:,None]
    uphill = side[:,::-1]*[1,-1]
    # 굽이에서 기둥이 단의 바깥으로 밀리지 않게 코보다 살짝 안에 둔다.
    rails = [np.column_stack([edge+sign*.14*side+.075*uphill,lips[:,2]])
             for edge,sign in ((low,1),(high,-1))]
    mid = (low+high)*.5
    centers = np.vstack(((mid[1:]+mid[:-1])*.5,mid[-1]+uphill[-1]*.27))
    lips[:,[0,1]] += .22*side
    lips[:,[3,4]] -= .22*side
    # 20~22단 옆에 가게로 비켜서는 폭 1.4 m를 남긴다.
    rail = [rails[0][:19],rails[0][22:],rails[1]]
    return dict(lane='LN039_upper',rails=[r.round(4).tolist() for r in rail]+[porch_rail()],
                lips=lips.round(4).tolist(),route=np.column_stack((centers,lips[:,2])).round(4).tolist())


# B2379.1의 처마 아래 가게. 첫 문설주와 돌계단 쪽 벽의 방향.
BASE = np.array([229.05,0,-143.03])
SIDE = np.array([-3.95,0,-10.87])/np.hypot(3.95,10.87)
FRONT = np.cross([0,1,0],SIDE)


def porch_coords(x,z):
    dx,dz = x-BASE[0],z-BASE[2]
    return dx*SIDE[0]+dz*SIDE[2],dx*FRONT[0]+dz*FRONT[2]


def grade(pos):
    x,d = porch_coords(pos[:,0],pos[:,2])
    hit = (x>-.21)&(x<1.81)&(d>.90)&(d<3.12)
    if not hit.any():
        return pos
    v = pos.copy()
    v[hit,1] = np.minimum(v[hit,1],18.114)
    return v


def porch_rail():
    return [[float(x),float(-z),h] for d,h in [(.16,18.14),(1.24,18.14),(1.42,18.24),(2.81,18.24)]
            for x,_,z in [BASE+SIDE*.011+FRONT*d]]
