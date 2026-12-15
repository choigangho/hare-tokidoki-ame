"""LN011 아래의 해안 굽이와 B2277.3 현관. 길 가장자리와 계단의 자리를 공유한다."""
import numpy as np
import east_climb
from thresholds import axes, slab

DOOR = np.array([67.01412,29.5,-74.38787])
BASIS = axes(np.array([-.91883737,0,-.39463639]))
DEPTH = 2.18


def at(x,d,h):
    return (np.array([x,h,d])@BASIS+DOOR)[[0,2,1]]*[1,-1,1]


def courses():
    # 차도와 문이 비스듬히 만나 바깥쪽 디딤판이 넓어진다.
    start = np.array([at(-.48,d,0)[:2] for d in [-.015,DEPTH]])
    end = np.array([at(-1.605-.49*d,d,0)[:2] for d in [-.015,DEPTH]])
    edges = np.linspace(start,end,8)
    return [(a,b,29.5+.185*i,29.5+.185*i,True)
            for i,(a,b) in enumerate(zip(edges,edges[1:]),1)]


def trim(kind,v,t):
    if kind not in ('R_conc_stair','W_ishizumi'):
        return t
    x,h,z = v.T
    near = (x>63)&(x<70)&(h>27)&(h<32)&(z< -72)&(z> -79)
    ids = np.flatnonzero(near[t].all(1))
    a,y,d = ((v[t[ids]].mean(1)-DOOR)@BASIS.T).T
    old = (a> -2.59)&(a<.37)&(d>-.05)&(d<.92)&(y<1.34)
    if kind=='W_ishizumi':
        # 모서리 돌담이 문틀까지 돌아 들어오는 삼각형도 제거한다.
        q = (v[t[ids]]-DOOR)@BASIS.T
        old |= ((q[:,:,0]>-.74)&(q[:,:,0]<-.4)&(q[:,:,2]>-.025)&(q[:,:,1]>1.3)).any(1)
    return np.delete(t,ids[old],axis=0)


def paving():
    yield slab(DOOR,BASIS[2],-.502,.98,-.05,DEPTH,.012,2.85)
    for a,b,h,_,_ in courses():
        yield from east_climb.slabs([(a,b+.08*(b-a),h,h,True)],depth=3.7)


def line(world):
    west,east = sorted([r for r in world['roads'] if r['pts'][0][:2]==[65.93,80.]],
                       key=lambda r:r['pts'][1][0])
    return np.array(west['pts'][:22][::-1]+east['pts'][1:16]),west['w']*.5


def offset(pts,d):
    tangent = np.gradient(pts[:,:2],axis=0)
    return pts[:,:2]+tangent[:,::-1]*[1,-1]*d/np.linalg.norm(tangent,axis=1,keepdims=True)


def drain(road,world):
    from descent import project
    pts,half = line(world)
    west = next(r for r in world['roads'] if r['pts'][0][:2]==[47.16,95.03] and r['pts'][-1][:2]==[28.85,100.37])
    pts = np.vstack([west['pts'][17::-1],[48.19,94.92,30.15],pts])
    x,h,z = road.mean(1).T
    return project(road[(x>28)&(x<81)&(z< -65)&(z> -103)&(h>26)].astype(float),
                   offset(pts,-half+.285),half=.158)


def details(world,source):
    from shapely import Point, STRtree, polygons
    pts,half = line(world)
    # 굽이에서 난간 지주가 포장 밖에 뜨지 않도록 실제 차도 삼각형에 내린다.
    p,n,t = next((p,n,t) for k,_,p,n,_,t in source if k=='R_asphalt')
    q = p[t[n[t[:,0],1]>.55]]
    x,h,z = q.mean(1).T
    tri = q[(x>40)&(x<71)&(z< -74)&(z> -99)&(h>24)].astype(float)
    # 국숫집 계단 아래는 아랫집 지붕과 길이 맞닿는다. 지붕의 긴 변에 평행한 난간.
    from rooftops import ANNEX, ALONG, FRONT
    from west_view import ground_heights
    local = q[(x>25)&(x<35)&(h>19)&(h<24)&(z<-68)&(z>-78)].transpose(1,0,2)
    rail = []
    for station in np.linspace(.42,6.92,6):
        px,_,pz = ANNEX+station*ALONG+.238*FRONT
        elevation = ground_heights(*local,px,-pz)
        if not len(elevation):
            raise ValueError('항구 지붕 옆 난간 아래 포장 누락')
        rail.append([px,-pz,elevation.max()])
    yield dict(lane='port_road',rails=[np.round(rail,4).tolist()],lips=[])
    tree = STRtree(polygons(tri[:,:,[0,2]]*[1,-1]))
    # 위쪽 차도에서 꺾여 내려가는 난간은 아래 목조집 직전까지 한 줄이다.
    slope = next(r for r in world['roads'] if r['pts'][0][:2]==[47.16,95.03] and r['pts'][-1][:2]==[12.65,56.26])
    bend = offset(np.array(slope['pts'][2:10]),.19-slope['w']/2)[::-1]
    posts = np.vstack([bend,[47.47,93.365],[48.02,93.632],[48.72,93.601],offset(pts,half-.19)[:23]])
    road = []
    for x,y in posts:
        a,b,c = tri[tree.query(Point(x,y),predicate='intersects')[0]]
        normal = np.cross(b-a,c-a)
        h = a[1]-np.dot([x-a[0],-y-a[2]],normal[::2])/normal[1]
        road.append([x,y,h])
    road.append(at(-2.83,DEPTH-.09,1.52))
    yield dict(lane='port_road',rails=[np.round(road,4).tolist()],lips=[])
    lips = []
    rail = [road[-1]]
    for a,b,h,_,_ in reversed(courses()):
        side = (a[1]-a[0])/np.linalg.norm(a[1]-a[0])
        forward = (b-a).mean(0)
        forward /= np.linalg.norm(forward)
        lips.append([*(a[0]+side*.094),h,*(a[1]-side*.17),h,*forward])
        rail.append([*(a[1]-side*.09+forward*.03),h])
    rail.extend([at(.2,DEPTH-.09,0),at(.9,DEPTH-.09,0),at(.9,1.06,0),at(.9,.12,0)])
    yield dict(lane='port_door',rails=[np.round(rail,4).tolist()],lips=np.round(lips,4).tolist())


def abutments():
    # 차도 아래 보이는 기초의 열린 모서리를 막고 경사에 맞춰 단 끝을 덮는다.
    _,_,v,n,uv,t = slab(DOOR,BASIS[2],-1.68,-1.04,-.32,.045,1.309,2.38)
    yield 'W_rc',[.57,.54,.48],v,n,uv,t
    _,_,v,n,uv,t = slab([0,0,0],[0,0,1],-1.86,-1.54,-.07,DEPTH+.04,1.312,1.15)
    v[:,0] -= v[:,2]*.49
    v[:,1] += np.maximum(v[:,2]-.23,0)*.086
    v = (v@BASIS+DOOR).astype('f')
    a,b,c = v[t].transpose(1,0,2)
    norms = np.cross(b-a,c-a)
    norms /= np.linalg.norm(norms,axis=1,keepdims=True)
    yield 'W_rc',[.61,.58,.54],v,norms.repeat(3,axis=0),uv,t


def garden(terrain,world,scatter):
    from shapely import box, LineString, Polygon, unary_union
    line_pts,half = line(world)
    verge = Polygon([(53.3,93.6),(55.4,89.7),(60.3,82.1),(64,79.8),(66.5,75.7),
                     (63.4,75.9),(59.6,79.4),(53,87.4),(51.5,91.2)])
    upper = Polygon([(66,81.6),(68.4,79.8),(72,75.5),(76.4,72.9),(80,72.4),
                     (79,74.9),(74.5,75.5),(69,81.9),(66.3,83.3)])
    region = verge.union(upper)
    avoid = [LineString(line_pts[:,:2]).buffer(half+.12)]
    for a in world['houses']:
        poly = Polygon(a['poly']).buffer(0)
        if region.intersects(poly):
            avoid.append(poly.buffer(.55))
    bed = region.difference(unary_union(avoid))
    v,t = next((p,t) for k,_,p,_,_,t in terrain if k=='T_ground')
    x,h,z = v[t].mean(1).T
    q = v[t[(x>50)&(x<82)&(z<-71)&(z>-95)&(h>27)]]
    plants = []
    scatter(q,box(48,69,84,97).difference(bed),np.random.default_rng(22773),
            plants,'항구 굽이 양쪽 풀',.009)
    return plants
