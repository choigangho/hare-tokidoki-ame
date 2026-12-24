"""3장의 빈집과 텃밭 N218(EmptyHouse.gd). 석축 위 마당은 N237 돌계단 중간에서 들어간다.
길을 사진처럼 석축과 흰 난간 사이의 한 사람 폭으로 좁힌다. 난간 아래로 콘크리트 계단이 층층 텃밭까지 내려간다.
자리는 길을 따라 북서로 가는 s와 산 쪽으로 들어가는 t(m)로 적는다. 방 안(tools/rooms/akiya.py)의 x는 s-6, z는 t-3.6이다."""
import json
import numpy as np
from shapely import LineString,Polygon,box,contains_xy,union_all
from shapely.affinity import affine_transform

ORIGIN,S,T = (30.2,101.9),(-.8111,.5849),(.5849,.8111)
place = lambda shape: affine_transform(shape,[S[0],T[0],S[1],T[1],*ORIGIN])
# 길 높이. s마다
RUN,RISE = [0,2,6,10,14,18,20,22,30],[28.5,28.4,28.3,28.4,28.6,28.9,29.0,29.1,29.1]
# 길의 바다 쪽 끝과 산 쪽 끝. 양 끝은 옛 길 폭으로 벌어진다.
SEA = [(1.4,-3.55),(3.0,-2.6),(4.6,-1.75),(25.4,-1.75),(27.0,-2.6),(28.4,-3.55)]
HILL = [(1.4,-.2),(28.4,-.2)]
LANE = place(Polygon([*SEA,*HILL[::-1]]))
YARD_RUN,YARD_RISE = [1.4,17,28],[30.7,30.7,31.7]
# 북동쪽 귀는 위로 굽어 오르는 계단(upper_bend.py)에 내준다.
YARD = place(Polygon([(1.4,-.2),(28.1,-.2),(29.5,2.0),(29.5,9.9),(3.5,9.75),(2.0,8.1),(1.4,7.1)]))
BANK = place(Polygon([*SEA,(28.4,-3.75),(1.4,-3.75)]))
GARDEN = place(box(12.1,-12.3,25.9,-3.6))
# 칡이 덮은 계단 동쪽 비탈. 걸을 수 없다.
WILD = place(box(2.6,-12.2,12.3,-3.6))
AREA = union_all([LANE,YARD,BANK,GARDEN]).buffer(.03)
# 층층 텃밭: t의 앞과 뒤, 높이. 안쪽으로 붙은 밭둑은 걸을 수 있다.
BEDS = [(-6.6,-3.9,27.20),(-9.4,-6.9,26.55),(-12.2,-9.7,25.90)]
# 계단: s의 두 끝, 내려가기 시작하는 t와 끝, 위 높이, 아래 높이, 단 수
STAIR = (12.4,13.6)
FLIGHTS = [(-1.75,-4.15,28.53,27.20,8),(-6.30,-7.20,27.20,26.55,4),(-9.10,-10.00,26.55,25.90,4)]
END = -12.0
# 마당에서 풀이 눌려 걸을 만한 자리
TRODDEN = place(union_all([box(.71,2.50,3.2,3.42),box(2.6,1.35,16.6,3.45)]))
SITE = Polygon([(6.5,121),(10.5,127.2),(30.2,113.6),(25.5,107)]).buffer(1.0,join_style='mitre')


def flat(x,y):
    x,y = np.asarray(x)-ORIGIN[0],np.asarray(y)-ORIGIN[1]
    return x*S[0]+y*S[1],x*T[0]+y*T[1]


def raze(parts):
    """석축 위의 긴 옛집을 창과 설비를 다시 짜기 전에 걷는다."""
    for i,(k,rgb,p,n,uv,t) in enumerate(parts):
        if not len(t) or not k.startswith(('H_','B_')):
            continue
        q = p[t]; gone = contains_xy(SITE,q[...,0],-q[...,2]).all(1)
        if len(t)%2==0 and not k.startswith(('H_roof','H_soffit')):
            # 계량기처럼 네모를 두 장씩 세는 부품은 짝을 맞춰 걷는다. 지붕은 세모로도 나뉘어 짝이 맞지 않는다.
            gone = np.repeat(gone.reshape(-1,2).all(1),2)
        if gone.any():
            parts[i] = k,rgb,p,n,uv,t[~gone]


def walls(name,pos,tri):
    """길과 옛집을 받치던 옹벽. 세로 면은 가운데만 보고 자르면 남으므로 걸친 것까지 걷는다."""
    if not name.startswith(('W_','T_terrace')) or not len(tri):
        return tri
    q = pos[tri]; near = np.zeros(len(tri),bool); zone = AREA.buffer(.25)
    for w in [(1,0,0),(0,1,0),(0,0,1),(.5,.5,0),(0,.5,.5),(.5,0,.5),(1/3,1/3,1/3)]:
        p = np.tensordot(w,q,(0,1)); near |= contains_xy(zone,p[:,0],-p[:,2])
    return tri[~near]


def brink(parts):
    """새 바닥과 맞닿은 흙 가장자리는 돌로 막지 않는다. EmptyHouse.gd가 흙과 담으로 잇는다."""
    zone = AREA.buffer(.4)
    for name,rgb,pos,normals,uv,tri in parts:
        m = pos[tri].mean(1)
        yield name,rgb,pos,normals,uv,tri[~contains_xy(zone,m[:,0],-m[:,2])]


def paving(z,mask,x0,y0,scale):
    left,low = 0,90
    iy,ix = np.indices((40*scale,36*scale)); iy += (low-y0)*scale; ix += (left-x0)*scale
    x,y = ix/scale+x0,iy/scale+y0; s,t = flat(x,y)
    mask[iy,ix] |= contains_xy(union_all([AREA,WILD,SITE.intersection(place(box(5.,0,30.3,9.95)))]),x,y)
    def lay(on,h):
        z[iy[on],ix[on]] = np.broadcast_to(h,x.shape)[on]; mask[iy[on],ix[on]] = False
    lay(contains_xy(LANE.buffer(.05),x,y),np.interp(s,RUN,RISE))
    lay(contains_xy(TRODDEN,x,y),np.interp(s,YARD_RUN,YARD_RISE))
    inside = (s>STAIR[0]+.08)&(s<STAIR[1]-.08)
    lay(inside&(t<FLIGHTS[0][0]+.1)&(t>END),25.90)
    for (_,back,h),(a,c,_,_,_) in zip(BEDS,FLIGHTS):
        lay(inside&(t<=c+.02)&(t>c-3.0)&(t>END),h)
        lay((s>STAIR[0]+.08)&(s<24.8)&(t<back-.12)&(t>back-.95),h)
    for a,c,top,foot,count in FLIGHTS:
        for i in range(count):
            f,g = a+(c-a)*i/count,a+(c-a)*(i+1)/count
            lay(inside&(t<=f+.02)&(t>g-.02),top+(foot-top)*(i+1)/count)
    # 석축 밑과 흰 난간. 계단 어귀만 튼다.
    shut = contains_xy(place(LineString(HILL)).buffer(.10),x,y)
    rail = place(union_all([LineString([(4.6,-1.66),(12.35,-1.66)]),LineString([(13.65,-1.66),(25.4,-1.66)]),LineString(SEA[:3]),LineString(SEA[3:])]))
    shut |= contains_xy(rail.buffer(.09),x,y)
    mask[iy[shut],ix[shut]] = True


def clear(rows):
    where = union_all([AREA.buffer(.2),SITE,WILD])
    return [r for r in rows if not contains_xy(where,r[1],-r[3])]


def verge(path,terrain,world,scatter):
    """텃밭 서쪽 옆의 녹나무 비탈"""
    from shapely import unary_union
    trees = json.loads(path.read_text())
    bed = place(Polygon([(26.6,-2.7),(37,-2.7),(37,-7.6),(28,-9.0),(26.6,-8.5)]))
    roads = [LineString(np.array(r['pts'])[:,:2]).buffer(r['w']*.5+.23) for r in world['roads']]
    houses = [Polygon(r['poly']).buffer(.4) for r in world['houses']]
    patch = bed.difference(unary_union([p for p in roads+houses if bed.intersects(p)]))
    exclude = Polygon([(-25,60),(60,60),(60,140),(-25,140)]).difference(patch)
    pos,t = next((v,t) for k,_,v,_,_,t in terrain if k=='T_ground')
    x,h,z = pos[t].mean(1).T
    q = pos[t[(x>-15)&(x<36)&(z<-88)&(z>-126)&(h>22)]]
    scatter(q,exclude,np.random.default_rng(225621),trees,'빈집 서쪽 녹나무 비탈',.014)
    path.write_text(json.dumps(trees,separators=(',',':')))


def plants(path):
    """웃자란 마당과 묵은 밭의 풀. 덤불과 생울타리는 EmptyHouse.gd가 심는다."""
    rows = json.loads(path.read_text()); keep = clear(rows); dice = np.random.default_rng(218); new = []
    def put(kind,s,t,h,size):
        x,y = np.add(ORIGIN,np.multiply(S,s)+np.multiply(T,t))
        new.append([kind,round(float(x),3),round(float(h),3),round(float(-y),3),round(float(size),3),round(float(dice.uniform(-3.1,3.1)),3)])
    level = lambda s: np.interp(s,YARD_RUN,YARD_RISE)-.02
    house = lambda s,t: 5.7<s<16.4 and t>3.0
    for kind,count,low,high in [('sedge',900,.75,1.35),('foxtail',130,.8,1.3),('fern',34,.7,1.1)]:
        n = 0
        while n<count:
            s,t = dice.uniform(1.7,29.),dice.uniform(1.0,9.6); trod = 1.35<t<3.45 and s<16.6
            if house(s,t) or (trod and (kind not in ('sedge','foxtail') or dice.random()<.72)):
                continue
            put(kind,s,t,level(s),dice.uniform(low,high)*(.7 if trod else 1.)); n += 1
    # 묵은 윗밭 둘. 맨 아래 밭은 할머니가 가꾼다.
    for (front,back,h),count in zip(BEDS,(150,95,16)):
        for _ in range(count):
            s,t = dice.uniform(14.,25.6),dice.uniform(front+.1,back-1.0 if count>20 else front+.3)
            put('sedge',s,t,h-.02,dice.uniform(.6,1.15))
    for _ in range(240):
        s = dice.uniform(3.,28.); t = dice.uniform(-3.7,-1.95)
        if STAIR[0]-.1<s<STAIR[1]+.1:
            continue
        a = np.interp(s,RUN,RISE); put('sedge',s,t,a-.06+(27.15-a)*np.clip((-1.9-t)/1.9,0,1),dice.uniform(.45,.9))
    put('kaki',3.9,6.6,30.65,1.15); put('kusu',22.6,4.4,31.1,.78); put('kaki',19.0,7.0,30.85,1.0); put('kusu',4.4,-10.6,26.3,.55)
    print('[town12] 빈집 자리의 옛 풀',len(rows)-len(keep),'포기를 걷고',len(new),'포기 심음')
    path.write_text(json.dumps(keep+new,separators=(',',':')))
