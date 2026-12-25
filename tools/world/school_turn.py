"""학교 앞 갈림길(N098)을 원본 자리로 돌린다.

사진의 돌계단은 제본소 벽과 나란히 내려온다. 지도에서 온 계단은 윗참을 축으로 20도 남짓 동쪽으로 벌어져 발치가 3 m쯤 북동쪽에 있었다.
샛계단과 흰 집 모서리, 길 양쪽 턱도 함께 어긋나 있어 낱낱이 고치지 않고 둘레의 땅·길·집·풀을 한 장의 표로 옮긴다. 높이는 그대로다.

굽는 순서는 옛 자리에서 모두 끝낸 뒤 맨 마지막에 옮긴다. 그래서 roof_lane.py·lookout_fork.py·SchoolStair.gd의 좌표는 모두 옛 자리다.
게임에서 짓는 것(Hill·SchoolStair·SchoolTerrace)은 hill.json 의 school_turn 표를 읽어 SchoolTurn.gd 가 똑같이 옮긴다.
"""
import json
import struct
import zlib
from functools import lru_cache

import numpy as np
from shapely import Polygon, contains_xy
from scipy.interpolate import LinearNDInterpolator, RBFInterpolator
from scipy.ndimage import map_coordinates

# 동서, 남북 범위와 표의 칸
WEST,EAST,SOUTH,NORTH = 167.,184.,170.,196.
STEP = .25
HEAD = np.array([168.85,190.95])
OLD = np.array([.77,-.638]),np.array([.638,.77])
# 새 계단이 내려가는 방위와 늘어난 비율, 샛계단이 오르는 방위, 흰 집 모서리
BEARING,STRETCH = 151.3,1.055
LANE = 243.
CORNER = np.array([173.54,179.27])


def _marks():
    rad = np.radians
    down = np.array([np.sin(rad(BEARING)),np.cos(rad(BEARING))])
    east = np.array([-down[1],down[0]])
    marks = []
    for s in (0,1.5,2.95,4,5,6,7,7.9,8.78):
        for d in (-.98,0,1.05):
            d *= 1 if s>2 else .8
            marks.append((HEAD+OLD[0]*s+OLD[1]*d,HEAD+down*s*STRETCH+east*d*.93))
    up = np.array([np.sin(rad(LANE)),np.cos(rad(LANE))])
    side = np.array([-up[1],up[0]])
    side = side if side[1]>0 else -side
    for x in (175.2,173.8,172.3):
        for n in (182.1,183.19):
            marks.append(((x,n),CORNER+up*(174.62-x)+side*(n-181.84)))
    marks.append(((174.62,179.39),CORNER-side*2.57))
    # 제본소(B2232)의 계단 쪽 벽은 한쪽 끝만 조금 들여 곧은 채로 두고 옆문 앞을 한 걸음 남긴다.
    a,b,c = np.array([(168.78,189.06),(171.04,185.03),(165.03,181.9)])
    tip = b+(c-b)*.14
    marks += [(a+(b-a)*k,a+(tip-a)*k) for k in (0,.25,.5,.75,1)]+[(b+(c-b)*k,tip+(c-tip)*k) for k in (.25,.45,.65)]
    marks.append(((168.27,190.16),(168.27,190.16)))
    # 전봇대, 가로등, 길 동쪽 턱
    marks += [((174.98,187.72),(174.05,186.1)),((177.77,186.08),(177.45,183.5))]
    # 자전거 턱은 네모난 채로 옮긴다.
    marks += [((x,n),(x-.2,n-2.5)) for x in (177.05,178.8) for n in (183.1,184.8,186.5)]
    # 움직이지 않는 자리: 윗참, 제본소 옆벽, 북쪽 집과 길, 운동장, 남쪽 길과 집
    marks += [(p,p) for p in ((167.5,192.4),(167.5,190.3),(168.92,192.41),(173,193.5),(175.4,193.5),(177.4,194),(182,190),(183,184),
                              (182,177),(177,172),(175.5,172),(174,170.5),(169,175.5),(168,180.5),(171,195),
                              (168,171),(168,174),(172,171),(178,171),(182.5,171.5),(183,174),(183,180),(183,188),(182.5,194.5),(179,195),(175,195.5))]
    return tuple(np.array(v,float) for v in zip(*marks))


@lru_cache
def table():
    """[동서 칸, 남북 칸, (동서, 남북) 옮길 거리]"""
    a,b = _marks()
    field = RBFInterpolator(a,b-a,kernel='thin_plate_spline',smoothing=.002)
    x,n = np.arange(WEST,EAST+.01,STEP),np.arange(SOUTH,NORTH+.01,STEP)
    grid = np.stack(np.meshgrid(x,n,indexing='ij'),-1)
    out = field(grid.reshape(-1,2)).reshape(grid.shape)
    edge = np.minimum.reduce([(grid[...,0]-WEST)/1.2,(EAST-grid[...,0])/1.5,(grid[...,1]-SOUTH)/1.5,(NORTH-grid[...,1])/1.5])
    edge = np.clip(edge,0,1)
    return np.round(out*(edge*edge*(3-2*edge))[...,None],4)


def inside(x,n):
    return (x>WEST)&(x<EAST)&(n>SOUTH)&(n<NORTH)


def moved(xy):
    """(동서, 남북) 점들을 새 자리로"""
    xy = np.asarray(xy,float)
    out = xy.copy()
    near = inside(xy[:,0],xy[:,1])
    if near.any():
        spot = (xy[near]-[WEST,SOUTH]).T/STEP
        out[near] += np.stack([map_coordinates(table()[...,k],spot,order=1,mode='nearest') for k in (0,1)],1)
    return out


@lru_cache
def _back():
    x,n = np.arange(WEST-1,EAST+1.01,.1),np.arange(SOUTH-1,NORTH+1.01,.1)
    old = np.stack(np.meshgrid(x,n,indexing='ij'),-1).reshape(-1,2)
    return LinearNDInterpolator(moved(old),old)


def before(xy):
    """새 자리에서 옛 자리로"""
    xy = np.asarray(xy,float)
    out = xy.copy()
    near = inside(xy[:,0],xy[:,1])
    if near.any():
        out[near] = _back()(xy[near])
    return out


# 흰 집(B2341)은 지도 윤곽이 사진과 같은 자리다. SchoolFork.gd가 덧댄 앞채만 이 모서리로 옮겨 온다.
HOUSE = Polygon([(174.04,168.49),(170.48,167.35),(165.95,176.26),(168.65,177.52),(168.9,176.91),(173.44,179.16)])


def pack(groups,homes=False):
    """묶음마다 꼭짓점을 옮기고 면의 방향도 그 자리의 도는 각만큼 돌린다."""
    for key,parts in groups.items():
        for i,(verts,local) in enumerate(parts):
            near = inside(verts[:,0],-verts[:,2])
            if not near.any():
                continue
            stay = None
            if homes:
                tri = local.reshape(-1,3)
                middle = verts[tri][:,:,[0,2]].mean(1)
                own = contains_xy(HOUSE.buffer(.9),middle[:,0],-middle[:,1])
                # 1층 가게 창과 차양은 사진에 없고 덧댄 앞채를 뚫고 나온다. 벽면에서 튀어나온 것만 뺀다.
                tall = verts[tri][:,:,1].mean(1)
                bare = own&~contains_xy(HOUSE.buffer(.01),middle[:,0],-middle[:,1])&(tall>28.6)
                size = np.ptp(verts[tri][:,:,:3],axis=1).max(1)
                bare &= (tall<32.63)|((tall<34)&(size<1.6)&(middle[:,1]<-177.8))
                bare &= (middle[:,0]>170.7)&(middle[:,1]<-173.7)&(middle[:,1]>-179.3)
                stay,local = (verts,tri[own&~bare].ravel()),tri[~own].ravel()
            # 집과 돌담의 무늬는 면마다 매긴 값으로 그려 나누면 어긋난다. 바닥만 나눈다.
            verts,local = split(verts,local.reshape(-1,3)) if key[2] in ('Paving','Soil') and not homes else (verts.copy(),local)
            near = inside(verts[:,0],-verts[:,2])
            flat = verts[near][:,[0,2]]*[1,-1]
            verts[np.ix_(near,[0,2])] = moved(flat)*[1,-1]
            turn = angle(flat)
            nx,nn = verts[near,3],-verts[near,5]
            verts[near,3] = nx*np.cos(turn)-nn*np.sin(turn)
            verts[near,5] = -(nx*np.sin(turn)+nn*np.cos(turn))
            if stay is not None and len(stay[1]):
                local = np.concatenate([local,stay[1]+len(verts)])
                verts = np.concatenate([verts,stay[0]])
            parts[i] = (verts,local)


def split(verts,tri,limit=.3):
    """긴 모서리를 나눈다. 큰 판도 잘게 나뉜 돌과 같은 곡선을 따라 틈이나 겹침이 없다."""
    for _ in range(16):
        q = verts[tri][:,:,:3]
        long = np.linalg.norm(np.roll(q,-1,1)-q,axis=2)
        edge = long.argmax(1)
        center = q.mean(1)
        cut = np.flatnonzero((long.max(1)>limit)&(center[:,0]>WEST-1)&(center[:,0]<EAST+1)&(-center[:,2]>SOUTH-1)&(-center[:,2]<NORTH+1))
        if not len(cut):
            break
        a,b,c = (tri[cut,(edge[cut]+k)%3] for k in range(3))
        pair = np.sort(np.stack([a,b],1),1)
        pair,where = np.unique(pair,axis=0,return_inverse=True)
        fresh = (verts[pair[:,0]]+verts[pair[:,1]])/2
        size = np.linalg.norm(fresh[:,3:6],axis=1,keepdims=True)
        fresh[:,3:6] /= np.where(size>1e-6,size,1)
        middle = len(verts)+where.ravel()
        verts = np.concatenate([verts,fresh])
        tri = np.concatenate([np.delete(tri,cut,0),np.stack([a,middle,c],1),np.stack([middle,b,c],1)])
    return verts.copy(),tri.ravel()


def angle(xy):
    h = .05
    dx = (moved(xy+[h,0])-moved(xy-[h,0]))/(2*h)
    dn = (moved(xy+[0,h])-moved(xy-[0,h]))/(2*h)
    return np.arctan2(dx[:,1]-dn[:,0],dx[:,0]+dn[:,1])


def raster(path,kind,width,smooth):
    """걷는 높이와 닿는 그늘처럼 위에서 본 그림"""
    raw = path.read_bytes()
    x0,y0,w,h,scale = struct.unpack('<iiIII',raw[4:24])
    data = np.frombuffer(zlib.decompress(raw[24:]),kind).reshape(h,w,width).copy()
    i,j = np.mgrid[round((SOUTH-y0)*scale):round((NORTH-y0)*scale),round((WEST-x0)*scale):round((EAST-x0)*scale)]
    old = before(np.stack([x0+j/scale,y0+i/scale],-1).reshape(-1,2))
    spot = np.array([(old[:,1]-y0)*scale,(old[:,0]-x0)*scale])
    new = np.stack([map_coordinates(data[...,k].astype('f4'),spot,order=1 if smooth else 0,prefilter=False) for k in range(width)],-1)
    data[i,j] = np.rint(new).reshape(*i.shape,width).astype(kind)
    path.write_bytes(raw[:24]+zlib.compress(data.tobytes(),3))


def after(tmp):
    """굽기 맨 끝. 풀과 길잡이 선, 걷는 높이를 옮기고 게임이 읽을 표를 남긴다."""
    trees = json.loads((tmp/'trees.json').read_text())
    near = [i for i,row in enumerate(trees) if inside(row[1],-row[3])]
    if near:
        spots = moved([[trees[i][1],-trees[i][3]] for i in near])
        for i,(x,n) in zip(near,spots):
            trees[i][1],trees[i][3] = round(x,3),round(-n,3)
    (tmp/'trees.json').write_text(json.dumps(trees,separators=(',',':')))
    routes = json.loads((tmp/'routes.json').read_text())
    for name,way in routes.items():
        if name in ('stoops','shop_steps') or not isinstance(way,list) or not way:
            continue
        flat = np.array([p[:2] for p in way],float)
        for p,(x,n) in zip(way,moved(flat)):
            p[0],p[1] = round(float(x),3),round(float(n),3)
    (tmp/'routes.json').write_text(json.dumps(routes,separators=(',',':')))
    raster(tmp/'walk.bin','<i2',1,False)
    raster(tmp/'contact.bin','u1',4,True)
    records = json.loads((tmp/'hill.json').read_text())
    grid = table()
    records.append(dict(lane='school_turn',rails=[],lips=[],school_turn=dict(at=[WEST,SOUTH],step=STEP,size=list(grid.shape[:2]),
                        shift=grid.reshape(-1).tolist())))
    (tmp/'hill.json').write_text(json.dumps(records,separators=(',',':')))
