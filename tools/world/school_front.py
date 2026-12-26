"""학교 앞길(N110·N107·N103). 문구점 집터 B2485에 갈색 널벽 단층집을 세우고 학교 쪽에 옹벽과 철망을 두른다.
치수와 자리는 SchoolFront.gd와 같다. 계단 아래 부채꼴 다섯 단은 위 계단과 같은 곧은 단으로 바꾼다."""
import json
import numpy as np
from shapely import LineString,Point,Polygon,contains_xy,unary_union
import stationery
from sando import SOUTH as SOUTHERN

HOUSE = Polygon([(306.9,177.3),(289.9,170.8),(285.1,181.3),(294.2,185.3),(294.6,184.6),(303.1,187.2)])
EASTERN = Polygon([(312.4,181.4),(311.4,181.2),(311.8,179.5),(307.5,178.2),(303.9,187.4),(310.3,188.7)])
UPPER = np.array([(281.1,193.6),(284.4,185.1)])
# 학교 쪽 옹벽: 골목 안쪽에서 모퉁이를 돌아 문기둥까지, 문 다음부터 계단 옆까지
WALL = [(242.5,157.0),(242.6,155.5),(243.0,154.4),(244.5,153.77),(245.9,154.2),(247.8,155.0),(250.1,155.9),(252.4,156.9),(254.5,157.9),(256.75,159.2),(258.95,160.6),(261.35,161.35),(271.1,164.08),(276.0,165.5),(280.6,166.98),(283.0,167.95),(283.75,168.75),(283.3,170.6),(281.9,173.2),(280.35,175.4),(279.3,176.75)]
REST = [(278.75,178.35),(277.1,181.3),(276.3,182.75)]
YARD = Polygon([*WALL[12:],*REST,(275.6,183.0),(270.6,185.),(274.9,167.4),(270.5,166.2)])
# 화강암 계단: 맨 윗단 코의 가운데(동·북)와 높이, 오르는 방향, 단
TOP = np.array([276.0826,190.6436]); TOP_Z = 24.10
UP = np.array([-.3481,.9375]); SIDE = np.array([.9375,.3481])
RUN,RISE,COUNT = .3200,.1875,28
# 맨 아랫단 코까지의 거리와 앞바닥 높이. N110·N107·N103 사진에서 함께 쟀다.
LONG = RUN*(COUNT-1); FOOT_Z = TOP_Z-RISE*COUNT
# 가운데에서 왼쪽·오른쪽 끝까지. 왼쪽은 시멘트 비탈이 따로 있다.
LEFT,RIGHT,SLOPE = -1.95,2.85,-3.75
RAIL = .40
# 다듬은 소나무(SchoolSteps.gd)의 자리
PINE = Point(281.05,188.35)
PILLARS = [(282.30,183.42),(277.52,181.47)]
# 갈색 집 앞의 도랑과 길바닥(GateHouse.gd의 DITCH·ROAD). 집 틀의 x, z다.
GATE = np.array([285.14,181.28]); GATE_X = np.array([.41472,-.90995]); GATE_Z = np.array([-.90995,-.41472])
DITCH = [[(-.72,-.1),(-.72,.85),(-.45,1.25),(.0,1.45),(4.70,1.45)],[(6.98,1.52),(11.5,1.52)]]
# 새로 까는 앞마당: 걷어 낸 단 자리부터 옆 골목 어귀까지
COURT = [(.3,6.9),(.3,1.75),(-.6,1.2),(-2.4,.35),(-3.7,.35),(-5.3,1.3),(-6.0,8.0),(-3.6,7.8),(-3.5,7.2)]


def lips():
    # hill.py의 단 경계와 같은 꼴. 높은 단부터 낮은 단 순서다.
    rows = []
    for i in range(COUNT):
        c = TOP-UP*RUN*i
        a,b = c+SIDE*LEFT,c+SIDE*RIGHT
        rows.append([*a,TOP_Z-RISE*i,*b,TOP_Z-RISE*i,*UP])
    return rows


# 골목 남쪽 집들(AlleyRow.gd). x는 서쪽으로, z는 골목 쪽으로 잰다.
ROW = np.array([285.5,165.6]); ROW_X = np.array([-.9581,-.2864]); ROW_Z = np.array([-.2864,.9581])


def row(x,z):
    return ROW+x*ROW_X+z*ROW_Z


OLD = unary_union([Polygon(p) for p in [[(267.2,148.3),(263.3,147.3),(260.3,158.1),(264.3,159.2)],
    [(271.1,149.3),(267.2,148.3),(264.3,159.2),(268.3,160.4)],[(278.9,151.3),(271.1,149.3),(268.3,160.4),(276.,162.7)]]])
LOWER = Polygon([(258.0,143.3),(252.8,140.6),(247.4,152.4),(253.7,154.9)])
BROWN = Polygon([(263.1,144.6),(258.,143.3),(253.7,154.9),(259.9,157.2)])
FRONTS = Polygon([row(*p) for p in [(-.2,.12),(15.1,.12),(15.1,-.70),(19.4,-.70),(19.4,-.1),(25.45,.08),(25.45,.2),(28.9,.2),(28.9,-.5),(34.2,-.8),(34.2,-9.),(-.2,-9.)]])


# 골목 서쪽 끝 두 집의 앞면(AlleyRow.gd west_end). 몸체는 기존 집 B2483·B2482를 쓴다.
END = np.array([253.7,154.9]); END_X = np.array([-.9294,-.3688]); END_Z = np.array([-.3688,.9294])


# 타일 길 동쪽 집 B2482의 길 쪽과 남쪽 면(TilePath.gd). 왼쪽 끝, 방향, 길 쪽 방향, 길이
PATH_FACES = [(np.array([243.2,150.4]),np.array([.1577,-.9875]),np.array([-.9875,-.1577]),12.05),
              (np.array([245.1,138.5]),np.array([.9637,.2669]),np.array([.2669,-.9637]),6.75)]


# 타일 길 서쪽 석축의 줄(TilePath.gd west_wall)
TILE_WALL = LineString([(233.6,135.6),(236.4,135.15),(238.7,135.05),(240.0,135.5),(240.7,136.3),(241.4,137.7),(241.75,139.7),(241.8,142.),(241.52,144.),(241.22,146.),(240.98,149.5),(240.62,152.5),(240.3,154.)])


# 큰 계단과 층계참 자리. 옛 풀 비탈과 낮은 돌담이 디딤돌 위로 나오지 않게 한다.
BIG = Polygon([(239.4,130.0),(231.7,130.3),(231.7,135.3),(239.3,134.8)])


def gate(points):
    return [tuple(GATE+x*GATE_X+z*GATE_Z) for x,z in points]


# 새 바닥과 단이 덮는 자리. 옛 땅과 포장, 단을 잘라 낸다.
HOLE = unary_union([LineString(gate(p)).buffer(.16,cap_style='flat') for p in DITCH]+[Polygon(gate(COURT)),Polygon(gate([(-.1,1.2),(11.6,1.2),(11.6,2.7),(-.1,2.7)])),
    Polygon([tuple(TOP+UP*s+SIDE*d) for s,d in [(.02,LEFT-.05),(.02,RIGHT+.05),(-LONG-.35,RIGHT+.05),(-LONG-.35,LEFT-.05)]])])


def flight(x,y):
    q = np.stack([x,y],axis=-1)-TOP
    return q@UP,q@SIDE


def clear(name,pos,tri):
    if not len(tri) or not name.startswith('H_'):
        return tri
    q = pos[tri]; x,y = q[...,0],-q[...,2]
    old = contains_xy(HOUSE.buffer(1.5),x,y).all(1)&~contains_xy(EASTERN.buffer(.35),x,y).all(1)&(q[...,1]>17.).all(1)
    # 골목 집 셋은 헐고, 그 서쪽 집은 새 벽으로 감싸는 앞쪽만 걷는다.
    old |= contains_xy(OLD.buffer(1.3),x,y).all(1)&~contains_xy(SOUTHERN.buffer(.3),x,y).all(1)&~contains_xy(BROWN.buffer(.25),x,y).all(1)
    # 남쪽 집보다 높은 헌 집 처마의 물받이와 널은 남쪽 집 위에 걸쳐 있어도 함께 걷는다.
    old |= contains_xy(OLD.buffer(1.3),x,y).all(1)&(q[...,1]>21.).all(1)&~contains_xy(BROWN.buffer(.25),x,y).all(1)
    old |= contains_xy(BROWN.buffer(1.2),x,y).all(1)&~contains_xy(LOWER.buffer(.3),x,y).all(1)&(q[...,1]>16.6).all(1)
    e = np.stack([x,y],axis=-1)-END; s,d = e@END_X,e@END_Z
    near = (s>-.4).all(1)&(s<11.7).all(1)&(d<2.2).all(1)&(q[...,1]>14.).all(1)
    old |= near&(d>.02).all(1)&(q[...,1]<18.6).all(1)
    old |= near&(s>6.9).all(1)&(d>-1.5).all(1)
    for origin,right,out,size in PATH_FACES:
        e = np.stack([x,y],axis=-1)-origin; s,d = e@right,e@out
        hit = (s>-.35).all(1)&(s<size+.35).all(1)&(d>.02).all(1)&(d<2.4).all(1)&(q[...,1]>12.6).all(1)
        if any(k in name for k in ('roof_tin','ridge','soffit','fascia','gutter')):
            hit &= (q[...,1]<18.4).all(1)
        old |= hit
    a = UPPER[0]; u = UPPER[1]-a; size = np.linalg.norm(u); u = u/size
    p = np.stack([x,y],axis=-1)-a; s,d = p@u,p@np.array((-u[1],u[0]))*-1
    front = (s>-.3).all(1)&(s<size+.05).all(1)&(d>.0).all(1)&(d<1.4).all(1)&(q[...,1]>21.3).all(1)
    if any(k in name for k in ('roof','soffit','fascia','ridge','gutter','found')):
        front[:] = False
    gone = old|front
    if name=='H_plant':
        # 창가 화분 상자는 삼각형 열 개가 한 벌이다(avenue_shops.py). 걸친 상자는 통째로 뺀다.
        width = np.linalg.norm(q[:,1]-q[:,0],axis=1)
        for i in np.flatnonzero((abs(width-.24)<.001)&(abs(q[:,2,1]-q[:,0,1]-.15)<.001)&(abs(q[:,1,1]-q[:,0,1])<.001)):
            gone[i:i+10] = gone[i:i+10].any()
    return tri[~gone]


def trim(name,pos,tri):
    if name!='R_conc_stair' or not len(tri):
        return tri
    c = pos[tri].mean(1); s,d = flight(c[:,0],-c[:,2])
    return tri[~((s<.03)&(s>-LONG-6.)&(d>-4.6)&(d<3.6)&(c[:,1]>17.9)&(c[:,1]<TOP_Z-.005))]


def lower(name,pos):
    if name not in ('T_ground','T_terrace','W_ishizumi','R_roji') or not len(pos):
        return pos
    x,y = pos[:,0],-pos[:,2]
    s,d = flight(x,y)
    # 단 밑과 그 양옆의 비탈. 단이 뒤로 물러난 만큼 낮춘다.
    under = TOP_Z-RISE-.32+np.clip(s,-LONG-.4,0.)*RISE/RUN
    under = np.where((d<LEFT-.1)|(d>RIGHT+.1),under+.22,under)
    hit = (s<-.05)&(s>-LONG-.4)&(d>SLOPE-1.)&(d<RIGHT+1.7)&(pos[:,1]>18.)&(pos[:,1]<24.2)
    yard = np.zeros_like(hit)
    if name!='R_roji':
        yard = contains_xy(YARD.buffer(.5),x,y)&(pos[:,1]>17.4)&(pos[:,1]<19.9)
        # 골목 북쪽의 옛 돌담과 풀 턱. 새 옹벽 밑으로 묻는다.
        verge = contains_xy(LineString(WALL[:14]).buffer(1.1),x,y)&(pos[:,1]>13.8)&(pos[:,1]<19.9)
        if verge.any():
            pos = pos.copy(); pos[verge,1] = np.minimum(pos[verge,1],np.interp(x[verge],[244,250,256,260],[13.9,14.4,15.6,16.2]))
        # 옛 낮은 돌담과 그 위의 풀 턱
        bank = contains_xy(TILE_WALL.buffer(1.05),x,y)&(pos[:,1]>13.2)&(pos[:,1]<17.3)
        if bank.any():
            pos = pos.copy(); pos[bank,1] = np.interp(y[bank],[134,139,146,153],[11.2,12.0,13.4,14.1])
        big = contains_xy(BIG.buffer(.25),x,y)&(pos[:,1]>10.9)&(pos[:,1]<14.8)
        if big.any():
            pos = pos.copy(); pos[big,1] = 10.8
    # 계단 앞바닥(SchoolFront.gd stairs) 위로 솟는 옛 흙과 포장
    front = contains_xy(Polygon(gate(COURT)).buffer(.6),x,y)&~hit&(pos[:,1]>18.3)&(pos[:,1]<21.5)
    if hit.any() or yard.any() or front.any():
        pos = pos.copy()
        pos[front,1] = np.minimum(pos[front,1],18.45)
        pos[hit,1] = np.minimum(pos[hit,1],under[hit]); pos[yard,1] = np.minimum(pos[yard,1],17.7 if name=='W_ishizumi' else 18.3)
    return pos


# 골목 동쪽(AlleyEast.gd lane_y)의 바닥 높이. 0.9 m까지 꺼져 있던 자리를 양옆 높이에 맞춰 메운다.
LANE_X = [15.,16.,17.,27.,28.4]; LANE_Y = [17.93,17.93,17.90,17.76,17.72]


def lane_fill(z,mask,x0,y0,scale):
    left,low = 256,156
    iy,ix = np.indices((12*scale,18*scale))
    iy += (low-y0)*scale; ix += (left-x0)*scale
    x,y = ix/scale+x0,iy/scale+y0
    q = np.stack([x,y],axis=-1)-ROW; a,d = q@ROW_X,q@ROW_Z
    hit = (a>15.)&(a<28.2)&(d>.05)&(d<2.62)
    z[iy[hit],ix[hit]] = np.interp(a[hit],LANE_X,LANE_Y)
    # 집 앞 시멘트 띠까지 걸을 수 있다. 옹벽 쪽 발치와 처마 밑 벽 앞만 막는다.
    walk = hit&(d>.32)&(d<2.36)
    mask[iy[walk],ix[walk]] = False


def paving(z,mask,x0,y0,scale):
    left,low = 260,158
    iy,ix = np.indices((36*scale,48*scale))
    iy += (low-y0)*scale; ix += (left-x0)*scale
    x,y = ix/scale+x0,iy/scale+y0
    s,d = flight(x,y)
    # 맨 윗단 앞은 계단 위 갈림길의 바닥이다.
    steps = (s<.02)&(s>=-LONG)&(d>LEFT+.1)&(d<RIGHT-.1)
    z[iy[steps],ix[steps]] = TOP_Z-RISE*np.floor(-np.minimum(s[steps],0.)/RUN)-RISE
    mask[iy[steps],ix[steps]] = False
    bank = (s<.02)&(s>=-LONG-.1)&(((d>=RIGHT-.1)&(d<RIGHT+.6))|((d<=LEFT+.1)&(d>SLOPE)))
    # 옛 부채꼴 단이 있던 앞바닥
    e = np.stack([x,y],axis=-1)-GATE; gx,gz = e@GATE_X,e@GATE_Z
    front = contains_xy(Polygon(gate(COURT)),x,y)&~contains_xy(YARD,x,y)&(s<-LONG)
    z[iy[front],ix[front]] = np.interp(gx[front],[-5.3,-2.4,.3],[FOOT_Z,FOOT_Z-.03,18.58])
    mask[iy[front],ix[front]] = False
    lane_fill(z,mask,x0,y0,scale)
    # 집터와 별채, 마당
    px,pd = x-stationery.A[0],-y-stationery.A[2]
    u = px*stationery.R[0]+pd*stationery.R[2]; v = px*stationery.N[0]+pd*stationery.N[2]
    wall = unary_union([LineString(WALL),LineString(REST),LineString([WALL[-1],REST[0]])]).buffer(.2)
    shut = contains_xy(unary_union([HOUSE.buffer(.12),YARD,wall,FRONTS,Polygon([END+a*END_X+b*END_Z for a,b in [(-.2,-3.),(-.2,.15),(11.2,.15),(11.2,-3.)]])]),x,y)
    shut |= (u>.3)&(u<3.95)&(v>-.2)&(v<1.4)
    shut |= (u>6.95)&(u<11.8)&(v>-.2)&(v<1.4)
    # 옛 포장을 도려낸 띠(HOLE)는 바로 앞 길 높이로 잇는다.
    strip = (u>-.05)&(u<11.55)&(v>1.62)&(v<3.0)
    q = stationery.A+u[strip,None]*stationery.R+3.08*stationery.N
    near = z[np.rint((-q[:,2]-y0)*scale).astype(int),np.rint((q[:,0]-x0)*scale).astype(int)]
    good = near>0.
    z[iy[strip][good],ix[strip][good]] = near[good]
    mask[iy[strip][good],ix[strip][good]] = False
    # 현관 계단(GateHouse.gd steps)
    porch = (u>4.80)&(u<6.90)&(v>.2)&(v<1.94)
    z[iy[porch],ix[porch]] = 19.165-.225*np.clip(np.floor((v[porch]-.95)/.33)+1,0,4)
    shut &= ~porch
    # 가운데 손잡이
    shut |= (s>-LONG+.3)&(s<-.6)&(abs(d-RAIL)<.15)
    shut |= bank
    # 돌기둥 둘
    for px_,py_ in PILLARS:
        shut |= np.hypot(x-px_,y-py_)<.32
    mask[iy[shut],ix[shut]] = True
    mask[iy[porch],ix[porch]] = False


def plants(path):
    rows = json.loads(path.read_text())
    zone = unary_union([HOUSE.buffer(.6),YARD.buffer(.3),FRONTS.buffer(.3),LineString(WALL).buffer(1.),TILE_WALL.buffer(1.15),BIG.buffer(.3)])
    keep = [r for r in rows if not contains_xy(zone,r[1],-r[3])]
    cut = len(rows)-len(keep)
    rng = np.random.default_rng(107)
    # 계단 오른쪽 비탈을 덮은 덤불과 윗집 돌담 앞. s는 위쪽 단에서, d는 계단 가운데에서 잰다.
    for i in range(23):
        along,side = -.7-.345*i,3.55+.42*(i%3)+rng.uniform(-.1,.1)
        p = TOP+UP*along+SIDE*side
        if PINE.distance(Point(p))<.55:
            continue
        low = TOP_Z-RISE+along*RISE/RUN
        keep.append(['shrub',*np.round([p[0],low+.02+.10*(i%3),-p[1],rng.uniform(.40,.62),rng.uniform(-3,3)],3).tolist()])
    for x,y,h,size in [(283.6,185.4,20.2,.62),(284.6,184.5,20.2,.5),(285.7,184.9,20.9,.55),(287.,185.5,21.1,.5),(283.0,186.6,20.9,.7),(282.3,188.0,21.6,.6)]:
        keep.append(['shrub',x,h,-y,size,x])
    for x,y in [(273.3,187.2),(273.0,188.4)]:
        keep.append(['shrub',x,19.2+(y-182.9)*.52,-y,.5,x])
    print('[town12] 학교 앞길 집터·마당의 식물',cut,'포기 제거')
    path.write_text(json.dumps(keep,separators=(',',':')))
