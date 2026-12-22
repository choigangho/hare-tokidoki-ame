"""육교 북쪽 광장과 옆 주차장(N198, 2025-02). 돌 포장을 울타리까지 넓히고 옛 풀밭을 주차장으로 바꾼다.

좌표 틀은 육교 입구에서 길을 따라 북서쪽으로 s, 동쪽으로 o(m)다. game/world/roads/Plaza.gd와 같다.
울타리·담·돌판의 위치는 N198 방위로 쟀고 눈높이(해발 12.1 m)는 추정이다.
"""
import json
import numpy as np
from shapely import Polygon,LineString,box,contains_xy
from shapely.ops import triangulate

ORIGIN = np.array([249.33,-112.91])
ALONG = np.array([-.6016,-.7988])
OUT = np.array([.7988,-.6016])
ROAD = [9.57,9.60,9.63,9.68,9.73,9.79,9.89,9.98,10.08,10.19,10.30,10.42,10.52,10.62,10.71,10.79,10.87,10.93]
FENCE = 6.3
LOT = 9.94
# 포장 윤곽 (s,o)
PAVED = Polygon([(-.85,-1.32),(-.85,2.2),(-1.35,3.35),(1.3,6.2),(1.9,FENCE+.1),(13.,FENCE+.1),(13.3,3.4),(13.9,2.62),(16.2,2.62),(16.2,-3.),
                 (6.3,-3.),(6.3,-2.35),(2.2,-2.95)])


def world(s,o):
    return ORIGIN+np.multiply.outer(s,ALONG)+np.multiply.outer(o,OUT)


def local(x,z):
    dx,dz = x-ORIGIN[0],z-ORIGIN[1]
    return dx*ALONG[0]+dz*ALONG[1], dx*OUT[0]+dz*OUT[1]


def road(s):
    return np.interp(s,np.arange(len(ROAD))*1.014,ROAD)


# 주차장 윤곽 (x,z). 북쪽은 뒷집 축대, 남쪽은 선로 비탈 어깨.
BACK = np.array([[249.6,-130.4],[261.6,-135.9]])
SOUTH = np.array([[253.35,-116.35],[264.2,-122.35]])
YARD = Polygon([world(1.9,FENCE),SOUTH[0],SOUTH[1],(264.2,-135.9),BACK[1],BACK[0],(249.4,-127.0),world(13.,FENCE)])
# 축대 위로 채우는 뒷마당과 서쪽 파란 담 위의 집터
FILL = Polygon([BACK[0],BACK[1],(261.6,-139.4),(249.6,-136.2)])
TERRACE = Polygon([world(6.7,-3.15),world(16.3,-3.15),world(16.3,-7.2),world(6.7,-7.2)])


def paved(s,o):
    # 서쪽은 월세 주차장과 아래 길의 높이로 기울어 내려간다.
    return road(s)-np.interp(s,[0,2.4,3.7,6.3],[.20,.14,.07,0])*np.clip((-np.asarray(o,float)-.3)/2.6,0,1)


def yard(x,z):
    s,o = local(x,z)
    t = np.clip((o-FENCE)/6,0,1); t = t*t*(3-2*t)
    return road(s)*(1-t)+LOT*t


def wall_top(x):
    return np.interp(x,[249.6,255.5,262],[11.95,12.62,12.66])


def _signed(area,at):
    # 안쪽은 음수
    from shapely import contains,distance
    return np.where(contains(area,at),-1,1)*distance(area.exterior,at)


def clear(name,pos,normal,uv,tri):
    if not len(tri):
        return pos,normal,uv,tri
    mid = pos[tri].mean(1); s,o = local(mid[:,0],mid[:,2])
    near = (mid[:,0]>232)&(mid[:,0]<268)&(mid[:,2]<-108)&(mid[:,2]>-142)
    if not near.any():
        return pos,normal,uv,tri
    if name=='R_conc_stair':
        # 물길 점검구로 내려가던 계단
        gone = near&(s>-3.2)&(s<9)&(o>2.5)&(o<8)&(mid[:,1]>4.5)
        return pos,normal,uv,tri[~gone]
    if name=='W_ishizumi':
        gone = near&(mid[:,1]>8.9)&(((s>-.8)&(s<13.4)&(o>1.5)&(o<7))|((s>6.2)&(s<16.4)&(o<-3.)&(o>-5.6)&(mid[:,1]<13.1)))
        return pos,normal,uv,tri[~gone]
    if name=='W_rc':
        # 옛 점검구 계단통의 벽 윗단은 새 바닥 밑으로 내린다.
        s,o = local(pos[:,0],pos[:,2]); hit = (s>-1.6)&(s<9)&(o>2.4)&(o<6.8)&(pos[:,1]>9.2)&(pos[:,1]<10.4)
        pos = pos.copy(); pos[hit,1] = 9.2
        return pos,normal,uv,tri
    if name=='W_kiso':
        return pos,normal,uv,tri[~(near&(s>6.2)&(s<16.4)&(o>-5.6)&(o<-3.)&(mid[:,1]<13.1))]
    if name=='R_asphalt' and np.ptp(pos[:,0])>100:
        s,o = local(pos[:,0],pos[:,2])
        hit = (pos[:,1]>8.8)&(pos[:,1]<12)&contains_xy(PAVED.buffer(-.02),s,o)
        pos = pos.copy(); pos[hit,1] = paved(s[hit],o[hit])-.12
        # 월세 주차장과 만나는 귀퉁이의 옛 턱을 주차장 바닥에 맞춘다.
        from car_park import local as lot,level
        a,d = lot(pos[:,0],pos[:,2])
        side = ~hit&(s>2.)&(s<7.2)&(o<-1.8)&(o>-5.5)&(a>9)&(a<15.5)&(pos[:,1]>8.8)&(pos[:,1]<11)
        pos[side,1] = np.minimum(pos[side,1],level(a[side],d[side])-.09)
        return pos,normal,uv,tri
    if name=='T_ground':
        pos = pos.copy(); x,z = pos[:,0],pos[:,2]; y = pos[:,1].copy()
        s,o = local(x,z)
        level = (y>7.)&(y<13.6)
        low = level&(contains_xy(YARD.buffer(-.1),x,z)|contains_xy(PAVED.buffer(-.1),s,o))
        # 깊이 묻되 북쪽 쉼터와 맞닿는 곳은 조금만 내려 잔디와 단이 지지 않게 한다.
        from shapely import points
        deep = np.maximum(-_signed(YARD,points(x[low],z[low])),-_signed(PAVED,points(s[low],o[low])))
        pos[low,1] = np.minimum(y[low],yard(x[low],z[low]))-.5+.45*np.clip((s[low]-11.8)/.6,0,1)*np.clip((1.8-deep)/1.2,0,1)*(x[low]<249)
        a = BACK[0]; u = BACK[1]-a; size = np.hypot(*u); u = u/size; n = np.array([-u[1],u[0]])
        t = (x-a[0])*u[0]+(z-a[1])*u[1]; d = (x-a[0])*n[0]+(z-a[1])*n[1]
        rise = level&contains_xy(FILL,x,z)&(d<=-.12)
        pos[rise,1] = np.maximum(y[rise],wall_top(x[rise])-.03)
        up = level&contains_xy(TERRACE,x,z)
        pos[up,1] = np.maximum(y[up],12.92)
        # 축대를 가로지르는 삼각형은 앞쪽 꼭짓점을 벽 뒤로 접는다. 내리기만 하면 벽 앞으로 비스듬히 나온다.
        inside = level&(t>-.4)&(t<size+.1); front = inside&(d>-.12); back = inside&(d<=-.12)
        cross = front[tri].any(1)&back[tri].any(1)
        ids = tri[cross].ravel(); extra = pos[ids].copy(); turn = front[ids]
        extra[turn,0] -= n[0]*(d[ids][turn]+.16); extra[turn,2] -= n[1]*(d[ids][turn]+.16)
        extra[turn,1] = wall_top(extra[turn,0])-.03
        added = np.arange(len(pos),len(pos)+len(ids)).reshape(-1,3).astype(tri.dtype)
        # 벽 앞은 주차장 바닥이 덮으므로 비워 두어도 된다.
        return np.concatenate([pos,extra]),np.concatenate([normal,normal[ids]]),np.concatenate([uv,uv[ids]]),np.concatenate([tri[~cross],added])
    return pos,normal,uv,tri


def mesh(area,size,height):
    """윤곽을 size 격자로 잘라 삼각형으로 나눈다."""
    x0,y0,x1,y1 = area.bounds; points = []
    for x in np.arange(np.floor(x0/size)*size,x1,size):
        for y in np.arange(np.floor(y0/size)*size,y1,size):
            cell = area.intersection(box(x,y,x+size,y+size))
            for part in getattr(cell,'geoms',[cell]):
                if part.geom_type=='Polygon' and part.area>1e-5:
                    ring = np.asarray(part.exterior.coords)[:-1]
                    if part.convex_hull.area-part.area<1e-6:
                        points += [ring[[0,k,k+1]] for k in range(1,len(ring)-1)]
                    else:
                        points += [np.asarray(t.exterior.coords)[:3] for t in triangulate(part) if part.contains(t.representative_point())]
    q = np.array(points)
    return q,height(q[...,0],q[...,1])


def surface(p,uv):
    q = p.reshape(-1,3,3); n = np.cross(q[:,1]-q[:,0],q[:,2]-q[:,0]); flip = n[:,1]<0
    tri = np.arange(len(p)).reshape(-1,3); tri[flip] = tri[flip][:,::-1]
    return 'R_asphalt',[.47,.46,.445],p.astype('f'),np.tile([0,1,0],(len(p),1)).astype('f'),uv.astype('f'),tri.astype('<u4')


def paving():
    q,h = mesh(PAVED,1.014,lambda s,o: paved(s,o)+.012)
    flat = world(q[...,0].ravel(),0*q[...,0].ravel())+np.multiply.outer(q[...,1].ravel(),OUT)
    p = np.column_stack([flat[:,0],h.ravel(),flat[:,1]])
    # UV.y -640은 돌 포장 표식이다(Ground.gdshader).
    yield surface(p,np.column_stack([np.full(len(p),3.),np.full(len(p),-640.)]))
    q,h = mesh(YARD,1.,yard)
    p = np.column_stack([q[...,0].ravel(),h.ravel(),q[...,1].ravel()])
    edge = YARD.exterior
    from shapely import points
    far = np.array([edge.distance(v) for v in points(p[:,[0,2]])])
    yield surface(p,np.column_stack([np.clip(far+.1,.1,3.),np.full(len(p),-512.)]))


# 세워 둔 차 (x, z, 앞쪽 방위(도, 북 0 동 90))와 길이·폭의 절반
CARS = [(256.0,-121.6,145),(251.3,-128.75,155),(253.75,-129.9,155),(258.8,-132.2,155)]


def block(obstacles,z,x0,y0,scale):
    """담, 울타리, 소화 상자, 말뚝, 차는 막고 새 바닥은 연다."""
    row,col = np.mgrid[round((108-y0)*scale):round((141-y0)*scale),round((234-x0)*scale):round((267-x0)*scale)]
    x,zz = col/scale+x0,-(row/scale+y0); s,o = local(x,zz)
    floor = contains_xy(PAVED,s,o)|contains_xy(YARD,x,zz)
    obstacles[row[floor],col[floor]] = False
    shut = (s>6.2)&(s<16.4)&(o<-2.8)&(o>-6)
    shut |= (s>6.3)&(s<8.95)&(o<-2.35)&(o>-4)
    shut |= (abs(s-8.)<.42)&(o<-1.95)&(o>-3)
    bars = [LineString([world(1.55,FENCE+.12),world(9.05,FENCE+.12)]),LineString([world(1.4,6.2),world(-1.25,3.4),world(-.75,2.3)]),
            LineString(SOUTH),LineString([world(1.55,FENCE+.12),SOUTH[0]]),LineString(BACK),LineString([BACK[0],(249.4,-127.5)])]
    for bar in bars:
        shut |= contains_xy(bar.buffer(.14),x,zz)
    shut |= (abs(s-.75)<.12)&(abs(o-.97)<.36)
    for a,b,angle in CARS:
        c,t = np.cos(np.radians(angle)),np.sin(np.radians(angle))
        shut |= (abs((x-a)*t-(zz-b)*c)<1.82)&(abs((x-a)*c+(zz-b)*t)<.86)
    obstacles[row[shut],col[shut]] = True


def weed(path):
    """새 포장과 축대, 담 위에 남은 식물을 뺀다."""
    zone = YARD.buffer(.5).union(FILL.buffer(.3)).union(TERRACE.buffer(.6))
    def inside(r):
        s,o = local(r[1],r[3])
        return bool(8<r[2]<14.5 and (contains_xy(zone,r[1],r[3]) or contains_xy(PAVED.buffer(1.1),s,o)))
    rows = json.loads(path.read_text())
    keep = [r for r in rows if not inside(r)]
    print('[town12] 광장과 주차장 자리의 식물',len(rows)-len(keep),'포기 제거')
    path.write_text(json.dumps(keep,separators=(',',':')))
