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
ROAD = [9.57,9.60,9.63,9.68,9.73,9.79,9.89,9.98,10.08,10.19,10.30,10.42,10.52,10.62,10.71,10.79,10.87,10.93,10.99,11.04,11.08]
FENCE = 6.3
LOT = 9.94
# 포장 윤곽 (s,o)
PAVED = Polygon([(-.85,-1.32),(-.85,2.2),(-1.35,3.35),(1.3,6.2),(1.9,FENCE+.1),(13.,FENCE+.1),(13.3,3.4),(13.9,2.62),(16.2,2.62),(17.5,2.0),(19.9,1.2),(20.1,-3.),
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
TERRACE = Polygon([world(6.7,-3.15),world(13.7,-3.15),world(13.7,-7.2),world(6.7,-7.2)])
# 담 위의 흰 2층집(PlazaHouse.gd). 옛 B2396의 윤곽과 새 집·마당·차고 자리 (s,o)
OLD_HOUSE = Polygon([(11.56,-7.4),(11.35,-10.02),(9.09,-9.84),(8.79,-14.2),(11.06,-14.37),(10.31,-24.72),(23.45,-25.6),
                     (24.55,-11.15),(22.19,-11.06),(22.45,-8.1)])
# 북쪽 가장자리는 찻길 옆 낮은 옹벽(school_road.py의 LOW)이다.
KERB = [local(x,-y) for x,y in ((234.04,125.99),(231.9,125.85),(229.4,126.45),(227.4,126.75))]
SITE = Polygon([(7.3,-3.2),(18.85,-3.2),*KERB,(24.6,-13.8),(23.4,-25.6),(7.6,-25.6)])
GARAGE = box(12.55,-5.8,18.8,-3.25)


def paved(s,o):
    # 서쪽은 월세 주차장과 아래 길의 높이로 기울어 내려간다.
    # 차고 앞부터는 옛 포장의 양쪽 기울기를 따라 이어 붙인다.
    left = np.clip((-np.asarray(o,float)-.3)/2.6,0,1); right = np.clip(np.asarray(o,float)/1.5,0,1)
    return (road(s)-np.interp(s,[0,2.4,3.7,6.3],[.20,.14,.07,0])*left
            +np.interp(s,[15.6,17.2,20.1],[0,.07,.15])*left+np.interp(s,[15.6,16.4,18,20],[0,.08,.10,.05])*right)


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


# 육교 북쪽 받침(game/world/districts/east/RailAbut.gd)과 아치 담. 옛 날개벽과 흙이 새 면 앞으로 나오지 않게 낮춘다(N230 H315).
FACE,FACE_ON,FACE_OUT = np.array([248.9,-109.78]),np.array([.9,-.436]),np.array([.436,.9])
ARCH,ARCH_ON,ARCH_OUT = np.array([252.9,-114.35]),np.array([.896,-.444]),np.array([.444,.896])


def abut(name,pos):
    if name not in ('W_rc','W_ishizumi','T_ground','W_kiso') or not len(pos):
        return pos
    p = pos[:,[0,2]]
    s,d = (p-FACE)@FACE_ON,(p-FACE)@FACE_OUT; t,o = (p-ARCH)@ARCH_ON,(p-ARCH)@ARCH_OUT
    limit = np.full(len(pos),np.inf)
    if name!='T_ground':
        wing = (s>1.5)&(s<9)&(d>1.)&(d<5)&(pos[:,1]>3.9)&(pos[:,1]<9.7)
        limit[wing] = np.maximum(8.74-(d[wing]-1.2)/1.28*4.99-.25,3.9)
    else:
        bay = (t>2.)&(t<13.)&(o>-2.5)&(o<4.)&(pos[:,1]>6)&(pos[:,1]<10.5)
        limit[bay] = 8.1+.9*np.clip((abs(t[bay]-7.7)-3.6)/1.6,0,1)
    if (pos[:,1]>limit).any():
        pos = pos.copy(); pos[:,1] = np.minimum(pos[:,1],limit)
    return pos


# 골함석 3층집(B2491)의 상점가 쪽 앞벽. 표 파는 기계가 벽 안 칸에 들어가도록 걷고, 겉은 StreetMouth.gd가 짓는다.
TIN_A,TIN_B = np.array([255.4,-73.82]),np.array([259.08,-75.33])


def tin_front(name,pos,tri):
    if not name.startswith(('H_','W_itabei')):
        return tri
    on = (TIN_B-TIN_A)/np.linalg.norm(TIN_B-TIN_A); q = pos[tri]; p = q[...,[0,2]]-TIN_A
    s,d = p@on,p@np.array([-on[1],on[0]])
    return tri[~((abs(d)<.12)&(s>-.12)&(s<4.1)&(q[...,1]<6.4)).all(1)]


def clear(name,pos,normal,uv,tri):
    if not len(tri):
        return pos,normal,uv,tri
    tri = tin_front(name,pos,tri)
    pos = abut(name,pos)
    mid = pos[tri].mean(1); s,o = local(mid[:,0],mid[:,2])
    near = (mid[:,0]>208)&(mid[:,0]<268)&(mid[:,2]<-108)&(mid[:,2]>-142)
    if not near.any():
        return pos,normal,uv,tri
    if name.startswith(('H_','B_')):
        q = pos[tri]; s,o = local(q[...,0],q[...,2])
        gone = (contains_xy(OLD_HOUSE.buffer(1.15),s,o)&(q[...,1]>11.4)&(q[...,1]<25)&(o>-26.5)).all(1)&~(o<-25.95).all(1)
        # 벽과 계량기 정리는 네모(삼각형 둘) 단위로 읽는다. 반쪽만 빼지 않는다.
        if len(gone)%2==0 and not any(k in name for k in ('roof','soffit','found')):
            gone = np.repeat(gone.reshape(-1,2).all(1),2)
        return pos,normal,uv,tri[~gone]
    if name=='T_terrace':
        return pos,normal,uv,tri[~(near&contains_xy(SITE.buffer(.15),s,o)&(mid[:,1]<14.2)&(((s<15.1)&(o>-12.6))|(o>-5.9)|(s>18.4)))]
    if name=='R_conc_stair':
        # 물길 점검구로 내려가던 계단과 옛 집 뒷문 계단
        gone = near&(s>21.8)&(s<24.6)&(o<-7.6)&(o>-9.6)&(mid[:,1]>11.8)&(mid[:,1]<13.3)
        gone |= near&(s>-3.2)&(s<9)&(o>2.5)&(o<8)&(mid[:,1]>4.5)
        return pos,normal,uv,tri[~gone]
    if name=='W_ishizumi':
        gone = near&(mid[:,1]>8.9)&((contains_xy(SITE.buffer(.6),s,o)&(mid[:,1]<13.2))|((s>-.8)&(s<13.4)&(o>1.5)&(o<7))|((s>6.2)&(s<16.4)&(o<-3.)&(o>-5.6)&(mid[:,1]<13.1)))
        return pos,normal,uv,tri[~gone]
    if name=='W_rc':
        # 옛 점검구 계단통의 벽 윗단은 새 바닥 밑으로 내린다.
        s,o = local(pos[:,0],pos[:,2]); hit = (s>-1.6)&(s<9)&(o>2.4)&(o<6.8)&(pos[:,1]>9.2)&(pos[:,1]<10.4)
        pos = pos.copy(); pos[hit,1] = 9.2
        return pos,normal,uv,tri
    if name=='W_kiso':
        return pos,normal,uv,tri[~(near&(mid[:,1]<13.2)&(contains_xy(SITE.buffer(.6),s,o)|((s>6.2)&(s<16.4)&(o>-5.6)&(o<-3.))))]
    if name=='R_asphalt' and np.ptp(pos[:,0])>100:
        s,o = local(pos[:,0],pos[:,2])
        hit = (pos[:,1]>8.8)&(pos[:,1]<12)&contains_xy(PAVED.buffer(-.02).union(box(13.7,-4.2,20.,-2.9)),s,o)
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
        pos[up,1] = np.maximum(y[up],12.80)
        # 차고 속과 집 밑의 흙은 새 벽 밖으로 비치지 않게 내린다.
        dig = level&contains_xy(GARAGE.buffer(.35),s,o); pos[dig,1] = np.minimum(y[dig],10.6)
        yard_low = (y>11.)&(y<15)&contains_xy(SITE,s,o)&~up&~dig; pos[yard_low,1] = np.minimum(y[yard_low],12.75)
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


GARDEN = [('sakura',9.0,-5.4,.40,.4),('shrub',9.6,-18.4,1.0,.3),('shrub',9.0,-19.8,.9,1.9),
          ('shrub',9.8,-15.2,.75,2.7),('shrub',8.9,-12.8,.7,.9),('fern',9.9,-7.4,.9,.2),('fern',8.6,-7.8,.9,1.2)]


# 세워 둔 차 (x, z, 앞쪽 방위(도, 북 0 동 90))와 길이·폭의 절반
CARS = [(256.0,-121.6,145),(251.3,-128.75,155),(253.75,-129.9,155),(258.8,-132.2,155)]


def block(obstacles,z,x0,y0,scale):
    """담, 울타리, 소화 상자, 말뚝, 차는 막고 새 바닥은 연다."""
    row,col = np.mgrid[round((108-y0)*scale):round((141-y0)*scale),round((214-x0)*scale):round((267-x0)*scale)]
    x,zz = col/scale+x0,-(row/scale+y0); s,o = local(x,zz)
    floor = contains_xy(PAVED,s,o)|contains_xy(YARD,x,zz)
    obstacles[row[floor],col[floor]] = False
    shut = (s>6.2)&(s<16.4)&(o<-2.8)&(o>-6)
    shut |= (s>6.3)&(s<8.95)&(o<-2.35)&(o>-4)
    shut |= contains_xy(SITE.buffer(.06),s,o)|(contains_xy(OLD_HOUSE,s,o)&~contains_xy(SITE,s,o)&(s<20.))|contains_xy(LineString(KERB).buffer(.16),s,o)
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
        return bool(8<r[2]<14.5 and (contains_xy(zone,r[1],r[3]) or contains_xy(PAVED.buffer(1.1),s,o) or contains_xy(SITE.union(OLD_HOUSE).buffer(.3),s,o)))
    rows = json.loads(path.read_text())
    keep = [r for r in rows if not inside(r)]
    print('[town12] 광장과 주차장 자리의 식물',len(rows)-len(keep),'포기 제거')
    # 하늘색 담 안쪽 마당의 나무 둘과 떨기나무
    for kind,s,o,size,turn in GARDEN:
        x,z = world(s,o); keep.append([kind,round(float(x),3),12.86,round(float(z),3),size,turn])
    path.write_text(json.dumps(keep,separators=(',',':')))
