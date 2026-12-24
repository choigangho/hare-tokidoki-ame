"""기리야 뒤의 실제 해안도로로 이어지는 공공 보행 구간과 작은 물가 쉼터."""
import numpy as np
from shapely import LineString, Polygon
from entries import solids
from descent import project

CENTER = np.array([278.83,13.42])
T = np.array([np.sqrt(.75),.5])
N = T[::-1]*[1,-1]
LEVEL = 2.32
HALF = 18.
START = 5.25
END = 16.
BENCHES = [-10.,6.8]
LAMPS = [-14.6,12.8]
LAMP_DEPTH = 5.92
PLANTERS = [-7.3,9.55]
# 돌담 사이, 난간이 남은 배 앞 틈에서 끝난다.
TARGET = CENTER+T*2.4+N*14.8
# 보도 양 끝. 골목 쪽 모서리는 사진처럼 둥글고, 그 둘레 1.5 m 안에서 19 cm 낮아진다. 모습은 SeaWalk.gd가 그린다.
# 동쪽은 해안도로를 따라 6도 휘며 동쪽 골목 앞까지 이어지고, 그 끝 모서리도 둥글다.
WALKS = [(-13.,-.1,-1.),(44.6,3.5,1.),(76.,48.75,1.)]
BEND = .104
BACK, FRONT = -8.5, -4.93
RAMP, DROP, CURVE = 1.5, .19, 3.3
STOP = dict(shelter=[-7.2,-7.45], pole=[-4.24,-5.52], bike=[-10.66,-7.7], post=[-1.3,-7.85])


def back(u):
    return BACK+BEND*np.maximum(0,np.asarray(u,float)-12.5)


def front(u):
    return FRONT+BEND*np.maximum(0,np.asarray(u,float)-5.5)


def walk_area(margin=0.):
    """양쪽 보도의 바깥 윤곽. margin은 차도 쪽으로 더 넓히는 폭이다."""
    u = np.array([-13,5.5,12.5,44.6])
    return Polygon([world_xy(a,b) for a,b in zip(u,back(u))]+[world_xy(a,b) for a,b in zip(u[::-1],front(u[::-1])+margin)])


def far_walk(margin=0.):
    """동쪽 골목 건너편으로 이어지는 보도(SeaLoft.gd 앞). margin을 주면 앞 차도까지 넓힌다."""
    u = np.array([48.75,76.])
    walk = Polygon([world_xy(a,b) for a,b in zip(u,back(u))]+[world_xy(a,b) for a,b in zip(u[::-1],front(u[::-1]))])
    if not margin:
        return walk
    # 골목 어귀의 차도와 겹치게 시작해야 걷는 자리가 끊기지 않는다.
    u = np.array([45.5,75.4])
    return walk.union(Polygon([world_xy(a,b) for a,b in zip(u,front(u)-.1)]+[world_xy(a,b) for a,b in zip(u[::-1],front(u[::-1])+margin)]))


def shore_walk(u,d,inner,outer,sign):
    along = (u-inner)*sign
    length = abs(outer-inner)
    ends = (along>=0)&(along<length)
    if sign>0:
        along = np.minimum(along,length-along)
    t = np.clip(1-along/CURVE,0,1)
    deep = (d-back(u))/(front(u)-back(u))
    inside = ends&(deep>=0)&(deep<=np.sqrt(1-t*t))
    drop = np.clip((3.6-along)/1.6,0,1)*np.clip(1-(1-np.hypot(t,deep))*3.4/RAMP,0,1)
    return inside,LEVEL-DROP*drop


def world_xy(u,d):
    return CENTER+u*T+d*N


def coast_road(world):
    road = next(r for r in world['roads'] if np.linalg.norm(np.asarray(r["pts"][0][:2])-CENTER)<.02 and r['w']<3)
    return np.array(road['pts'])[:,:2]


def east_lane(world):
    # 해안도로 동쪽 교차로에서 철길 쪽 큰길로 올라가는 폭 2.8 m의 두 번째 길.
    junction = next(r['pts'][-1] for r in world['roads'] if r['w']>10
                    and np.linalg.norm(np.array(r['pts'][0][:2])-CENTER)<.05 and r['pts'][-1][0]>CENTER[0])
    lane = next(r for r in world['roads'] if r['w']<3 and
                np.linalg.norm(np.array(r['pts'][-1][:2])-junction[:2])<.05)
    return np.array(lane['pts'][::-1])


# 뒷골목 어귀의 아케이드 기둥(HighStreet.gd의 MOUTH_POST). 지도의 골목 중심선이 바로 옆을 지난다.
MOUTH_POST = np.array((264.18,68.07))


def harbor_loop(world):
    # 동쪽 골목 → 윗길 → 기존 상점길 → 해안도로. 지도의 양 끝점이 실제로 이어지는지 확인한다.
    east = east_lane(world)[:,:2]
    west = coast_road(world)[::-1].copy()
    near = np.linalg.norm(west[:,:2]-MOUTH_POST,axis=1)<.95
    west[near,:2] += np.array((.963,.270))*.5
    upper = next(np.array(r['pts'])[:,:2] for r in world['roads'] if r['w']>8
                 and np.linalg.norm(np.array(r['pts'][0][:2])-east[-1])<.03)
    shore = next(np.array(r['pts'])[:,:2] for r in world['roads'] if r['w']>10
                 and np.linalg.norm(np.array(r['pts'][-1][:2])-east[0])<.03)
    if np.linalg.norm(upper[-1]-west[0])>5.1 or np.linalg.norm(west[-1]-shore[0])>.03:
        raise ValueError('항구 순환길 교차로 확인 필요')
    return np.vstack([east,upper[1:],west,shore[1:]])


# 녹나무 아래 둔덕. 12.5 cm 보행 칸의 경계에 디딤판 끝을 맞춘다.
BROW = 25.1875
RUN = .375
STEPS = (3.87,3.70,3.53,3.35,3.17,2.99,2.81,2.65)
AXIS = 255.


def bank_stairs(groups):
    stone,wood = [],[]
    def block(parts,x,y,z,w,h,l,color,pitch=0.):
        c,s = np.cos(pitch),np.sin(pitch)
        parts.append(([x,y,z],[w,h,l],(np.array(list(bytes.fromhex(color)))/255)**2.2,
                      [[1,0,0],[0,c,s],[0,-s,c]]))
    # 윗참은 비탈이 꺾이기 전까지 물려서 첫 단을 오르내리는 역단차를 없앤다.
    block(stone,0,STEPS[0]-.24,-.375,1.46,.48,.75,'968973')
    for side in (-1,1):
        block(wood,side*.695,STEPS[0]-.12,-.375,.09,.32,.75,'75583d')
    for i,h in enumerate(STEPS):
        z = (i+.5)*RUN
        block(stone,0,h-.26,z,1.46,.48,RUN,'716858')
        block(stone,0,h-.046,z-.022,1.42,.092,RUN-.046,'a3947a' if i%3 else '93856d')
        block(wood,0,h-.145,z+RUN/2-.03,1.5,.302,.061,'785039')
        for side in (-1,1):
            block(wood,side*.695,h-.12,z,.09,.32,RUN,'75583d')
    # 한쪽 손잡이만 세워 앉은 눈높이에서 바다 쪽을 비운다.
    fall = STEPS[0]-STEPS[-1]
    length = RUN*(len(STEPS)-1)
    for i in (0,3,7):
        y = STEPS[0]+.83-fall*i/(len(STEPS)-1)
        block(wood,-.695,y-.55,(i+.5)*RUN,.085,1.1,.085,'604d38')
    block(wood,-.695,(STEPS[0]+STEPS[-1])*.5+.84,RUN*len(STEPS)/2,
          .09,.075,np.hypot(fall,length)+.28,'937055',np.arctan2(fall,length))
    for parts,kind in [(stone,'Paving'),(wood,'Timber')]:
        solids(groups,np.array([AXIS,0.,-BROW]),np.eye(3),parts,kind)


# 아침 시장 건너편의 녹나무 공터. 흙길, 풀을 비우는 띠, 보행 영역이 이 선을 공유한다.
CROSS = np.array([250.8,-16.54])
SEA = np.array([.846,-.533])
MARKET_PATH = [(246.57,-13.875),(244.48,-12.56),(243.31,-11.13),(242.54,-9.32),
               (242.17,-7.21),(242.39,-4.55),(243.32,-2.14),(244.,.25)]
GROVE_PATH = [(222.91,-.73),(222.34,2.04),(222.39,4.97),(222.7,7.37),(223.77,10.2),
              (224.28,12.3),(223.98,14.93),(222.87,17.84),(220.95,21.2),(220.33,24.57),(220.68,27.4)]
BANK_PATH = [(245.96,-.96),(247.3,.48),(247.62,2.74),(249.32,4.42),(251.71,5.82),
             (254.22,7.67),(257.02,9.34),(260.14,10.62),(262.65,12.17),(264.46,13.29)]


# 두 녹나무 사이 공터. 서쪽 목책이 끝나는 지점 위에서 꽃집 골목으로 돌아간다.
PARK_RISE = [(231.69,2.56),(231.34,5.34),(231.48,8.44),(232.25,11.54),
             (232.78,14.86),(232.43,17.72),(231.38,20.21),(230.42,22.55),
             (229.24,24.22),(227.55,25.27),(225.19,26.02),(222.94,26.68),(220.68,27.4)]
PARK_SPUR = [(244.,.25),(243.25,2.71),(242.02,4.77),(240.36,6.46),(238.56,8.16),
             (237.15,10.63),(235.93,12.91),(234.46,14.17),(232.78,14.86)]


def market_road(world):
    road = next(r for r in world['roads'] if abs(r['w']-4.17)<.01 and
                np.linalg.norm(np.array(r['pts'][-1][:2])-[254.5,-7.9])<.2)
    pts = np.array(road['pts'])[:,:2]
    return pts[(pts[:,0]>191.9)&(pts[:,0]<248)]


def zone(world):
    # 집 사이 좁은 길은 차도 안쪽으로 제한한다. 집과 계단의 장애물 검사는 기존 마을과 같다.
    street = LineString(coast_road(world)).buffer(1.32)
    street = street.union(LineString(east_lane(world)[:,:2]).buffer(1.32))
    landing = Polygon([world_xy(u,d) for u,d in [(-17.88,4.4),(-17.88,15.8),(17.88,15.8),(17.88,4.4)]])
    crossing = Polygon([world_xy(u,d) for u,d in [(-3.3,-7.7),(3.3,-7.7),(3.3,6),(-3.3,6)]])
    import sea_tower
    crossing = crossing.union(walk_area(1.93)).union(sea_tower.FOOT.buffer(.05)).union(sea_tower.ALLEY).union(sea_tower.LOT).union(sea_tower.CORNER).union(far_walk(9.9)).union(sea_tower.LOFT)
    main = [LineString(np.array(r['pts'])[:,:2]).buffer(min(5.05,r['w']*.45),cap_style=2)
            for r in world['roads'] if r['w']>10 and np.linalg.norm(np.array(r['pts'][0][:2])-CENTER)<.05]
    # 뒤쪽 난간을 돌아 정류장의 서쪽 끝으로 들어간다.
    bank = Polygon([(253.9,27),(256.1,27),(256.1,22.6),(259,22),(263.6,18.2),
                    (265.5,14),(265,11.5),(261,12),(254,16),(252.9,20),(253.9,22.6)])
    market = LineString(market_road(world)).buffer(1.85)
    for trail in [MARKET_PATH,GROVE_PATH,BANK_PATH]:
        market = market.union(LineString(trail).buffer(1.38))
    # 뒤뜰과 가게의 기단은 남기고, 두 갈래 사이의 잔디는 자유롭게 걷는다.
    park = Polygon([(225.12,.15),(231.69,2.56),(238.6,1.9),(244.,.25),
                    (245.2,5.8),(243.15,13.2),(240.71,19.93),(234.6,20.1),
                    (230.9,28.5),(223.2,28.39),(221.42,23.85),(225.7,19.24),
                    (225.54,15.6),(225.22,12.95),(226.22,8.5)])
    rail = LineString([(225.57,14.94),(224.78,17.26),(223.76,19.47),
                       (222.54,21.6),(222.04,23.99)])
    market = market.union(park).union(LineString(PARK_RISE).buffer(1.16)).difference(rail.buffer(.32))
    crossing = crossing.union(LineString([CROSS-SEA*5,CROSS+SEA*7]).buffer(1.47))
    return market.union(bank).union(street).union(crossing).union(landing).union(east_walk()).union(main[0]).union(main[1])


# 쉼터 동쪽 대기소. 난간 끝과 바닥, 기둥을 같은 좌표에서 만든다.
GATE = (11.85,14.65)
SHELTERS = [(-55.,34.),(24.,14.)]
PIER_END = 43.
PROMENADE = (15.1,18.3,55.35)
LIGHTS = [(-32.65,39.58),(49.6,41.05)]
TREE_BEDS = [(77.3,32.8),(53.7,27.1),(84.1,23.7),(72.2,22.7),
             (56.6,17.2),(66.8,32.9),(59.3,35.9),(65.7,18.4)]
BACK_EDGE = 8.45
SKEW = .104
# 쉼터 동쪽으로 이어지는 바다 쪽 보도의 연석 선. 차선 바깥 30 cm를 따라가며 SeaSide.gd의 CURB와 같다.
CURB_U = [17.7,18.,20.,22.,24.,26.,28.,30.,32.,36.,40.,44.]
CURB_D = [5.25,5.25,5.29,5.65,6.16,6.68,7.19,7.70,7.93,8.34,8.76,9.19]
WALK_END = 43.


def east_walk():
    u = np.linspace(17.6,WALK_END,40)
    return Polygon([world_xy(a,b) for a,b in zip(u,np.interp(u,CURB_U,CURB_D)-.3)]+
                   [world_xy(a,BACK_EDGE+SKEW*(a-HALF)) for a in u[::-1]])


def east_landing(z,blocked,x0,y0,scale):
    row,col = (-4-y0)*scale,(295-x0)*scale
    j,i = np.indices((36*scale,57*scale))
    delta = np.stack([(col+i)/scale+x0,(row+j)/scale+y0],axis=-1)-CENTER
    u,d = delta@T,delta@N
    back = BACK_EDGE+SKEW*(u-HALF)
    through = (d>GATE[0]+.22)&(d<GATE[1]-.22)
    entry = (u>HALF-.55)&(u<=HALF+.32)&through
    pier = (u>HALF+.32)&(u<PIER_END-.27)&(d>back+.5)&(d<19.61)
    # 대기소 끝 울타리를 지나 흰 등표까지 돌아 들어가는 물가 산책로.
    low,high,end = PROMENADE
    gate = (u>=PIER_END-.27)&(u<PIER_END+.27)&(d>low+.24)&(d<high-.24)
    path = (u>=PIER_END+.27)&(u<end-.27)&(d>low+.27)&(d<19.61)
    point = (u>46.39)&(u<end-.27)&(d>low+.27)&(d<44.61)
    floor = pier|entry|gate|path|point
    z[row+j[floor],col+i[floor]] = LEVEL+.025*(u[floor]>HALF)
    curb = np.interp(u,CURB_U,CURB_D)
    walk = (u>HALF-.6)&(u<WALK_END+.3)&(d>=curb)&(d<back+.2)
    z[row+j[walk],col+i[walk]] = LEVEL+.03*np.clip((u[walk]-17.7)/.5,0,1)
    shut = walk&((d>back-.5)|(u>WALK_END-.3))&(u>HALF-.2)
    blocked[row+j[shut],col+i[shut]] = True
    x,y = SHELTERS[1]
    obstacles = (u>x-.21)&(u<x+15.21)&(d>y-2.26)&(d<y-1.02)
    for post in x+3*np.arange(6):
        obstacles |= (abs(u-post)<.23)&(abs(d-y-2.)<.23)
    # 바닷가 계선주와 측면 안벽.
    width = 28/np.ceil(28/3.6)
    for post in np.arange(18+width*.5,46,2*width):
        obstacles |= (abs(u-post)<.38)&(d>18.99)
    obstacles |= (u<18.38)&(d>END-.32)
    obstacles |= (u<18.99)&(abs(d-17.)<.36)
    for x,y in TREE_BEDS:
        obstacles |= (abs(u-x)<1.62)&(abs(d-y)<1.62)
    x,y = LIGHTS[1]
    obstacles |= (abs(u-x)<1.39)&(abs(d-y)<1.39)
    for t in (.5+2*np.arange(4))*25/7:
        obstacles |= (u>46)&(u<47.03)&(abs(d-20-t)<.38)
    for t in (.5+2*np.arange(2))*3.5:
        obstacles |= (abs(u-46-t)<.38)&(d>43.99)
    blocked[row+j[floor&obstacles],col+i[floor&obstacles]] = True


# 해안도로 굽이 난간과 시장 뒤편의 작업 공간을 잇는 경계.
WEST_BACK = [(-18,8.1),(-20.28,8.54),(-24.12,9.69),(-28.67,11.72),
             (-33.67,15.02),(-37.15,17.),(-40.75,18.75),(-46.55,20.12),
             (-51.5,19.59),(-55.17,18.02),(-57.63,16.31)]


def west_landing(z,blocked,x0,y0,scale):
    row,col = (-54-y0)*scale,(234-x0)*scale
    j,i = np.indices((67*scale,40*scale))
    delta = np.stack([234+i/scale,-54+j/scale],axis=-1)-CENTER
    u,d = delta@T,delta@N
    back = np.interp(u,*np.array(WEST_BACK[::-1]).T)
    entry = (u< -HALF+.55)&(u>= -HALF-.32)&(d>GATE[0]+.22)&(d<GATE[1]-.22)
    deck = (u< -HALF-.32)&(u>WEST_BACK[-1][0]+.28)&(d>back+.48)
    # 도로 노면이 끊기는 바깥 50cm까지 안벽 높이를 붙인다.
    delta_cross = delta+CENTER-CROSS
    across = delta_cross@SEA
    opening = (abs(delta_cross@np.array([.533,.846]))<1.47)&(across>4.94)&(across<7.)
    floor = entry | opening | (deck & ((d<17.61)|((u< -29.39)&(d<42.61))))
    z[row+j[floor],col+i[floor]] = LEVEL+.025*(u[floor]< -HALF)
    x,y = SHELTERS[0]
    obstacles = (u>x-.27)&(u<x+15.27)&(d>y-2.37)&(d<y-.62)
    for post in x+3*np.arange(6):
        obstacles |= (abs(u-post)<.24)&(abs(d-y-2.)<.24)
    x,y = LIGHTS[0]
    obstacles |= (abs(u-x)<1.39)&(abs(d-y)<1.39)
    obstacles |= (u> -18.4)&(d>END-.32)
    obstacles |= (u> -19.)&(abs(d-17)<.39)
    for t in (.5+2*np.arange(2))*11/4:
        obstacles |= (abs(u+29-t)<.4)&(d>16.98)
    for t in (.5+2*np.arange(4))*25/7:
        obstacles |= (u> -30.03)&(abs(d-43+t)<.39)
    for t in (.5+2*np.arange(4))*24/7:
        obstacles |= (abs(u+53-t)<.4)&(d>41.98)
    blocked[row+j[floor&obstacles],col+i[floor&obstacles]] = True


def paving(z,blocked,x0,y0,scale):
    for index,height in enumerate(STEPS):
        north = BROW-index*RUN
        bottom = int(np.ceil((north-RUN-y0)*scale))
        top = int(np.ceil((north+(.75 if index==0 else 0.)-y0)*scale))
        x = round((AXIS-x0)*scale)
        radius = round(.75*scale)
        z[bottom:top,x-radius:x+radius+1] = height
    row,col = (-11-y0)*scale,(263-x0)*scale
    j,i = np.indices((37*scale,44*scale))
    delta = np.stack([i/scale+x0+col/scale,j/scale+y0+row/scale],axis=-1)-CENTER
    u,d = delta@T,delta@N
    top = (abs(u)<HALF-.23)&(d>=START)&(d<=END-.28)
    z[row+j[top],col+i[top]] = LEVEL
    # 바깥 연석, 화단, 벤치와 조명 지주를 실제 위치에서 비운다.
    mask = (((abs(u)>HALF-.3)&~((u>0)&(d<7.95)))|(d>END-.36))&(d>=START)
    # 돌담 앞에서 멈춘다. 배에 오르는 틈(SeaSide.gd LANDING)만 난간까지 간다.
    mask |= (abs(u)<=HALF)&(d>15.08)&~((u>.95)&(u<3.85))&(d<=END)
    mask &= abs(u)<=HALF+.17
    mask &= ~((d>GATE[0]+.22)&(d<GATE[1]-.22))
    for x in BENCHES:
        mask |= (abs(u-x)<1.22)&(abs(d-10.8)<.51)
    for x in PLANTERS:
        mask |= (abs(u-x)<1.25)&(abs(d-9.35)<1.25)
    for x in LAMPS:
        mask |= (u-x)**2+(d-LAMP_DEPTH)**2<.32**2
    east_row,east_col = (2-y0)*scale,(264-x0)*scale
    jj,ii = np.indices((60*scale,86*scale))
    wide = np.stack([ii/scale+x0+east_col/scale,jj/scale+y0+east_row/scale],axis=-1)-CENTER
    uu,dd = wide@T,wide@N
    # 연석 앞 빗물받이는 차도 높이로 맞춘다.
    gutter = (uu>13.)&((uu<44.6)|(uu>49.)&(uu<76.))&(dd>back(uu))&(dd<front(uu)+.9)
    z[east_row+jj[gutter],east_col+ii[gutter]] = 2.165-.0016*np.clip(uu[gutter]-13.,0,25)
    for outer,inner,sign in WALKS:
        walk,height = shore_walk(uu,dd,inner,outer,sign)
        z[east_row+jj[walk],east_col+ii[walk]] = height[walk]
    # 둔덕에서 보도 뒤로 접근할 때 정류장 철책을 관통하지 않게 한다.
    mask |= (u>=-12.9)&(u<=-8.)&(abs(d+8.436)<.16)
    for key,w,l in [('pole',.44,.44),('bike',1.12,.51),('post',.45,.45)]:
        x,y = STOP[key]
        mask |= (abs(u-x)<w)&(abs(d-y)<l)
    x,y = STOP['shelter']
    mask |= (abs(u-x)<1.47)&(d>y-.94)&(d<y+.09)
    mask |= (abs(abs(u-x)-1.2)<.25)&(abs(d-y)<.9)
    blocked[row+j[mask],col+i[mask]] = True
    east_landing(z,blocked,x0,y0,scale)
    west_landing(z,blocked,x0,y0,scale)


# 쉼터에서 바라본 항구 양쪽. u는 해안도로, d는 바다 방향 거리.
# 원경 건물(-62,46.7)의 기초를 서쪽 부두 위에 두고 가운데 수로를 비운다.
WHARVES = [(-86,-18,6,18),(-76,-29,18,43),(-73,-53,43,54),
           (18,105,6,20),(46,102,20,45)]


def channel_floor(u,d,z):
    # 10 m 표고 격자가 모서리 밖으로 비스듬히 드러나지 않게 한 칸 안에서 내린다.
    near = (u>-91)&(u<109)&(d>8)&(d<74)
    inset = np.zeros_like(z,bool)
    for left,right,back,front in WHARVES:
        inset |= (u>left+8)&(u<right-8)&(d<front-8)
    cap = np.where(inset,LEVEL-.28,-.48)
    return np.where(near,np.minimum(z,cap),z)


def highway(world):
    """상점길 입구에서 양쪽으로 교차로를 따라간다. 서쪽 삼거리에서는 시가지로 꺾는다."""
    routes = [np.array(r['pts'])[:,:2] for r in world['roads'] if r['w']>9]
    for sign in [-1,1]:
        path = [CENTER]
        for _ in range(3):
            choices = []
            for pts in routes:
                for seq in (pts,pts[::-1]):
                    if np.linalg.norm(seq[0]-path[-1])<.03 and (seq[-1]-seq[0])@T*sign>0:
                        choices.append(seq)
            if not choices:
                raise ValueError(f'해안도로 연결점 확인 필요 {path[-1]}')
            path.extend(min(choices,key=lambda line:(line[-1]-CENTER)@N)[1:])
        raw = np.asarray(path)
        # 도로 폭이 서로 다른 교차점은 중심선을 완만하게 잇는다.
        from scipy.ndimage import gaussian_filter1d
        smooth = gaussian_filter1d(raw,3.4,axis=0,mode='nearest')
        smooth[:10] = raw[:10]
        if sign<0:
            # 삼거리 안쪽 모퉁이에서는 설계 중심과 실제 포장 중심이 최대 1.8 m 어긋난다.
            u = (smooth-CENTER)@T
            smooth += gaussian_filter1d(np.interp(-u,[29,37,39,44,50],[0,1.78,1.84,1.84,0]),1.5)[:,None]*N
        yield sign,smooth


def lanes(world):
    for sign,pts in highway(world):
        # 기존 원본 메시 바깥쪽은 가벼운 배경 도로로 넘긴다.
        pts = pts[4:99:2]
        if sign<0:
            pts = pts[:43]
        tangent = np.gradient(pts,axis=0)
        side = tangent[:,::-1]*[1,-1]*sign/np.linalg.norm(tangent,axis=1)[:,None]
        dist = abs((pts-CENTER)@T)
        # 횡단보도에서 양편으로 벌어지는 차선이 쉼터의 갓돌을 지나지 않게 한다.
        edge = np.minimum(4.29,(4.90-(pts-CENTER)@N)/np.maximum(.8,side@N))
        edge = np.clip(edge,2.65,4.29)
        edge = edge+(4.29-edge)*np.clip((dist-19.6)/11,0,1)
        yield sign,pts,side,edge


def horizon(world):
    # 원본 삼각형이 끝나는 바깥 30~40 m는 지도 선형을 따라 경량 도로로 잇는다.
    for sign,path in highway(world):
        start = 98 if sign>0 else 88
        pts = path[start:]
        axis = np.gradient(pts,axis=0)
        side = axis[:,::-1]*[1,-1]/np.linalg.norm(axis,axis=1)[:,None]
        dist = np.linalg.norm(pts-pts[0],axis=1)
        y = (2.17 if sign>0 else 2.73)+np.minimum(dist/18,1)*(.2 if sign>0 else .54)
        a = np.arange(len(pts)-1)[:,None]*2
        t = (a+[0,1,2,2,1,3]).reshape(-1,3)
        def stripe(center,width,height,kind,tint):
            p = pts[:,None]+side[:,None]*(center+np.array([-width,width]))[None,:,None]
            p = np.column_stack((p[:,0],p[:,1])).reshape(-1,2)
            v = np.column_stack((p[:,0],np.repeat(y+height,2),-p[:,1]))
            n = np.tile([0,1,0],(len(v),1))
            return kind,tint,v,n,p*.4,t
        yield stripe(0,4.91,0,'R_asphalt',[.345,.345,.353])
        for offset in [-4.29,4.29]:
            yield stripe(offset,.063,.014,'Paint',[.82,.81,.76])
        yield stripe(0,.069,.014,'Paint',[.82,.81,.76])


def roadside(world,parts,box):
    # 해안도로의 가로등과 낮은 차도 경계. 대합실 앞은 비운다.
    for sign,pts in highway(world):
        p = (pts-CENTER)@np.stack([T,N],axis=1)
        line = LineString(p).offset_curve(5.47*sign,quad_segs=3)
        def at(t):
            return np.array(line.interpolate(t).coords[0])
        def beam(a,b,y,width,height,color):
            vec = b-a
            length = np.linalg.norm(vec)
            x,d = (a+b)/2
            c,s = vec/length
            box(x,y,d,length+.015,height,width,color)
            parts[-1] = (*parts[-1][:3],np.array([[c,0,s],[0,1,0],[-s,0,c]]))
        for start,end in ([(21,36),(44,59),(62,75)] if sign<0 else [(47,76),(83,102)]):
            run = np.linspace(start,end,int(np.ceil((end-start)/1.9))+1)
            for i,t in enumerate(run):
                x,d = at(t)
                box(x,.34,d,.072,.80,.072,'4c6363')
                box(x,.075,d,.143,.12,.143,'8d948c')
                if i:
                    for h in [.36,.72]:
                        beam(at(run[i-1]),at(t),h,.051,.057,'637776')
            t = end-.85
            a = at(t)
            tangent = at(t+.1)-at(t-.1)
            toward = tangent[::-1]*[1,-1]*sign/np.linalg.norm(tangent)
            x,d = a
            box(x,.41,d,.22,.8,.22,'54605e')
            box(x,2.91,d,.109,5.82,.109,'526262')
            beam(a,a+toward*1.65,5.78,.105,.118,'526262')
            beam(a+toward*1.26,a+toward*2.08,5.72,.32,.143,'485857')
            beam(a+toward*1.31,a+toward*2.03,5.624,.27,.054,'e7e1ca')


def road_cut(world):
    from shapely import union_all
    lines = []
    for sign,pts in highway(world):
        local = (pts-CENTER)@np.stack([T,N],axis=1)
        lines.append(LineString(local).buffer(4.94,quad_segs=3))
    cut = union_all(lines)
    # 선폭까지 포함한 양쪽 차선이 부두 바닥에 가려지지 않아야 한다.
    for sign,pts,side,edge in lanes(world):
        for boundary in (pts-side*4.29,pts+side*edge[:,None]):
            stripe = LineString((boundary-CENTER)@np.stack([T,N],axis=1))
            if not cut.covers(stripe.buffer(.065)):
                raise ValueError(f'해안도로 {sign} 방향 차선과 부두 겹침')
    return cut


def deck(a,b,c,e,cut,origin,frame,groups,box):
    # 안벽의 속은 차도 아래까지 꽉 채우고, 차도와 만나는 윗판은 윤곽대로 자른다.
    from shapely import box as rect, constrained_delaunay_triangles, get_parts, get_coordinates, union_all
    box((a+b)/2,-1.82,(c+e)/2,b-a,2.13,e-c,'8d8980')
    surface = rect(a,c,b,e).difference(cut)
    # 굽은 길을 빼면 녹나무 공터 쪽에도 섬이 남는다. 물가에 닿는 조각만 타설한다.
    shore = LineString([(a,e),(b,e)])
    surface = union_all([part for part in get_parts(surface) if part.intersects(shore)])
    triangles = get_parts(constrained_delaunay_triangles(surface))
    top = get_coordinates(triangles).reshape(-1,4,2)[:,:3]
    pts = []
    for tri in top:
        # 위쪽 법선으로 통일
        if np.linalg.det(tri[1:]-tri[0])>0:
            tri = tri[::-1]
        pts.extend([[x,.025,z] for x,z in tri])
    n = [[0,1,0]]*len(pts)
    for ring in get_parts(surface.boundary):
        coords = np.asarray(ring.coords)
        for (x,z),(xx,zz) in zip(coords,coords[1:]):
            delta = np.array([z-zz,0,xx-x])
            if np.linalg.norm(delta)<1e-6:
                continue
            # GEOS의 차집합 외곽은 시계방향이므로 왼쪽이 바깥이다.
            normal = delta/np.linalg.norm(delta)
            u,v = [x,.025,z],[xx,.025,zz]
            r,s = [x,-.78,z],[xx,-.78,zz]
            pts.extend([u,r,s,u,s,v])
            n.extend([normal]*6)
    pos = np.asarray(pts)
    verts = np.column_stack([pos@frame+origin,np.asarray(n)@frame,pos[:,::2],np.tile([.272,.25,.22],(len(pos),1))])
    key = np.floor(origin[[0,2]]/48).astype(int)
    groups[(*key,'Wharf')].append((verts.astype('f'),np.arange(len(verts))))


def wharves(box,world,origin,frame,groups):
    # 안벽 줄눈, 만조선, 고무 방충재와 계선주. 원점은 쉼터 포장 윗면.
    def edge(x,d,dx,dd):
        length = abs(dx)+abs(dd)
        tx,tz = dx/length,dd/length
        nx,nz = -tz,tx
        def block(t,offset,y,w,h,depth,color):
            box(x+tx*t+nx*offset,y,d+tz*t+nz*offset,
                w if dx else depth,h,depth if dx else w,color)
        block(length/2,.02,-1.87,length,1.34,.12,'465154')
        block(length/2,.08,-2.12,length,.62,.05,'2e4147')
        block(length/2,.02,-.58,length,1.29,.10,'77746e')
        n = int(np.ceil(length/3.6))
        for i in range(n):
            width = length/n
            t = (i+.5)*width
            block(t,.06,-.71,width-.035,1.03,.076,['94928a','868681','918e88'][i%3])
            block(t,-.03,.008,width-.025,.24,.44,'bab5a5')
            if i%2==0:
                block(t,.185,-1.13,.43,1.94,.23,'28333a')
                block(t,-.61,.23,.24,.38,.24,'473d37')
                block(t,-.61,.41,.41,.10,.29,'343633')
            elif i%4==1:
                for j in range(6):
                    block(t+(j-2.5)*.34,.209,-.018,.34,.18,.05,'d5a434' if j%2 else '33373b')
    cut = road_cut(world)
    for a,b,c,e in WHARVES:
        deck(a,b,c,e,cut,origin,frame,groups,box)
        # 두 부두가 이어지는 변에는 방충재를 달지 않는다.
        left = a
        for lo,hi,back,_ in WHARVES:
            if back==e:
                if lo>left:
                    edge(left,e,lo-left,0)
                left = hi
        if b>left:
            edge(left,e,b-left,0)
        if b==-HALF:
            edge(b,e,0,END-e)
        elif b<0:
            edge(b,e,0,c-e)
        elif a==HALF:
            # 쉼터와 이어진 안쪽은 물가가 아니다. 개방한 통로에 연석과 계선주를 두지 않는다.
            edge(a,END,0,e-END)
        else:
            edge(a,c,0,e-c)
    for x,d in TREE_BEDS:
        box(x,.11,d,2.8,.25,2.8,'b4aa94')
        box(x,.22,d,2.46,.075,2.46,'645642')


def lower(kind,pos):
    # 지면에서 나눈 수직 흙띠(W_kiso)도 같은 높이까지 내려 상판에 솟지 않게 한다.
    if kind in ('R_roji','W_ishizumi'):
        # 서쪽 등대 안벽에 남은 옛 길과 돌담은 부두 아래에 묻는다.
        delta = pos[:,[0,2]]*[1,-1]-CENTER
        u,d = delta@T,delta@N
        old = (u>-48)&(u<-26)&(d>13)&(d<43)
        out = pos.copy()
        out[old,1] = np.minimum(out[old,1],LEVEL-.24)
        return out
    if kind not in ('T_ground','W_kiso'):
        return pos
    delta = pos[:,[0,2]]*[1,-1]-CENTER
    u,d = delta@T,delta@N
    # 물가의 낮은 삼각형 언덕이 상판을 뚫거나 난간 밖에서 섬처럼 보이지 않게 한다.
    amount = np.clip((HALF+5-abs(u))/5,0,1)
    hit = (d>6)&(d<24)&(amount>0)
    out = pos.copy()
    cap = np.where(d>14,-.12,LEVEL-.24)
    out[hit,1] -= (np.maximum(0,pos[:,1]-cap)*amount)[hit]
    # 서쪽 삼거리 안쪽 흙까지 깎으면 노면 가장자리가 떠 보인다.
    inland = (u>-58)&(u< -36)&(d<11.1)
    out[:,1] = np.where(inland,out[:,1],channel_floor(u,d,out[:,1]))
    return out


def drain(source,world):
    p,n,t = next((p,n,t) for k,_,p,n,_,t in source if k=='R_asphalt')
    q = p[t[n[t[:,0],1]>.55]]
    x,_,z = q.mean(1).T
    yield from horizon(world)
    east = east_lane(world)[9:-6:2,:2]
    yield project(q[(x>294)&(x<332)&(z< -28)&(z> -96)].astype(float),east,.144)
    road = coast_road(world)[9:-2:2]
    # 해안도로의 횡단보도와 차선도 도로 삼각형의 높이를 그대로 쓴다.
    tri = q[(x>180)&(x<380)&(z> -83)&(z<53)].astype(float)
    for d in np.linspace(-4.6,4.6,12):
        yield project(tri,np.array([world_xy(-1.94,d),world_xy(1.94,d)]),.19,'Paint',[.86,.85,.78])
    branch = market_road(world)
    tangent = np.gradient(branch,axis=0)
    side = tangent[:,::-1]*[1,-1]/np.linalg.norm(tangent,axis=1)[:,None]
    for sign in [-1,1]:
        yield project(tri,branch+side*1.71*sign,.146)
    # 시장에서 공터로 건너는 횡단보도. 양쪽 차선 안에서 끊는다.
    along = np.array([.533,.846])
    for d in np.linspace(-3.77,3.77,10):
        yield project(tri,CROSS+SEA*d+np.outer([-1.54,1.54],along),.203,'Paint',[.86,.85,.78])
    for sign,pts,side,edge in lanes(world):
        yield project(tri,pts-side*4.29,.063,'Paint',[.82,.81,.76])
        yield project(tri,pts+side*edge[:,None],.063,'Paint',[.82,.81,.76])
        yield project(tri,pts,.075,'Paint',[.82,.81,.76])
        # 사진의 파란 자전거 길 표시. 바깥 흰 선 안쪽에 붙는다.
        for blue in (pts-side*4.11,pts+side*(edge-.18)[:,None]):
            yield project(tri,blue,.085,'Paint',[.19,.34,.53])
        yield project(tri,np.array([pts[0],pts[0]+side[0]*sign*4.29]),.175,'Paint',[.86,.85,.78])
    yield project(q[(x>258)&(x<281)&(z> -74)&(z< -17)].astype(float),road)


def build(groups,world):
    bank_stairs(groups)
    origin = np.array([CENTER[0],LEVEL,-CENTER[1]])
    frame = np.array([[T[0],0,-T[1]],[0,1,0],[N[0],0,-N[1]]])
    parts = []
    def box(x,y,d,w,h,l,color):
        parts.append(([x,y,d],[w,h,l],(np.array(list(bytes.fromhex(color)))/255)**2.2,np.eye(3)))
    # 2 m 간격 콘크리트 줄눈. 밑판은 수면 아래까지 내려간다.
    box(0,-1.39,10.625,36,2.72,10.75,'766f65')
    for i in range(18):
        for j in range(5):
            color = ['94928d','9b9b93','919491','989490'][(i*7+j*3+i*j)%4]
            box(-17+2*i,-.037,START+(j+.5)*2.15,1.987,.074,2.138,color)
    for side in [-1,1]:
        for a,b in [(8.25 if side>0 else START,GATE[0]),(GATE[1],END)]:
            box(side*17.91,.065,(a+b)/2,.18,.18,b-a,'958d81')
    box(0,.056,15.88,36,.17,.25,'b6b1a6')
    for x in PLANTERS:
        box(x,.207,9.35,2.1,.427,2.1,'847364')
        box(x,.425,9.35,2.17,.093,2.17,'bcb3a2')
        box(x,.472,9.35,1.92,.02,1.92,'594637')
    solids(groups,origin,frame,parts,'QuayDeck')
    def bench(x):
        for k in range(5):
            box(x,.457,10.68+k*.092,2.04,.06,.084,'925e3c' if k%2 else '865035')
        for k in range(3):
            box(x,.614+k*.119,10.636-k*.018,2.04,.105,.046,'965e38')
        for a in [-.814,.814]:
            box(x+a,.25,10.86,.085,.43,.33,'434e49')
            box(x+a,.044,10.86,.17,.088,.55,'515b57')
            box(x+a,.423,10.861,.086,.066,.56,'414842')
            box(x+a,.648,10.562,.072,.531,.107,'414842')
            for h in [.618,.737,.856]:
                box(x+a,h,10.667-(h-.618)*.15,.022,.022,.009,'d1bc99')
    parts.clear()
    for x in BENCHES:
        bench(x)
    solids(groups,origin,frame,parts,'QuayBench')
    parts.clear()
    # 정류장 승차 위치의 점형 블록
    for i in range(4):
        x = STOP['pole'][0]-(i+1.6)*.3
        box(x,.007,FRONT-.39,.295,.016,.295,'b68d41')
        for a in range(5):
            for b in range(5):
                box(x+.056*(a-2),.017,FRONT-.39+.056*(b-2),.026,.008,.026,'d4a44d')
    # 횡단보도가 끝나는 지점에 점형 유도블록을 놓는다.
    for i in range(12):
        x = (i-5.5)*.3
        box(x,.007,5.76,.295,.016,.295,'c4943c')
        for a in range(5):
            for b in range(5):
                box(x+.056*(a-2),.017,5.76+.056*(b-2),.026,.008,.026,'e3b053')
    roadside(world,parts,box)
    wharves(box,world,origin,frame,groups)
    solids(groups,origin,frame,parts,'Body')


def info():
    return dict(center=CENTER.tolist(),angle=np.pi/6,height=LEVEL,half=HALF,start=START,end=END,
                gate=GATE,west_back=WEST_BACK,park_paths=[PARK_RISE,PARK_SPUR],
                market_paths=[MARKET_PATH,GROVE_PATH,BANK_PATH],promenade=PROMENADE,lights=LIGHTS,shelters=SHELTERS,pier_end=PIER_END,back_edge=BACK_EDGE,skew=SKEW,
                stop=STOP,lamps=LAMPS,lamp_depth=LAMP_DEPTH,benches=BENCHES,planters=PLANTERS)


def edges(source,world,dest):
    # 바닷길을 마주 보는 두 집 앞, 좁은 틈에서만 군락을 만든다.
    from shapely import contains_xy, union_all
    import json
    rows = json.loads(dest.read_text())
    import sea_tower
    walk = walk_area()
    excluded = union_all([walk.buffer(.16),far_walk().buffer(.16),sea_tower.LOFT.buffer(.2),sea_tower.CORNER.buffer(.12)]+[LineString(np.array(r['pts'])[:,:2]).buffer(r['w']*.5+.16)
                          for r in world['roads'] if len(r['pts'])>1]+
                         [Polygon(h['poly']).buffer(.31) for h in world['houses']])
    _,_,p,_,_,t = next(part for part in source if part[0]=='T_ground')
    q = p[t]
    x,_,z = q.mean(1).T
    near_stop = (x>265)&(x<287)&(z< -18)&(z> -32)
    beside_lane = (x>305)&(x<320)&(z< -34)&(z> -56)
    a,b,c = q[near_stop|beside_lane].transpose(1,0,2)
    norm = np.cross(b-a,c-a)
    weight = np.maximum(0,norm[:,1].astype(float))
    rng = np.random.default_rng(1781)
    ids = rng.choice(len(a),int(13*weight.sum()),p=weight/weight.sum())
    u,v = rng.random((2,len(ids),1))
    points = a[ids]*(1-np.sqrt(u))+(b[ids]*v+c[ids]*(1-v))*np.sqrt(u)
    cells = set()
    for x,h,z in points[~contains_xy(excluded,points[:,0],-points[:,2])]:
        if x>300 and not (37<-z<53 and 1.45<(.945*(320.69-x)+.33*(z+32.13))<5.7):
            continue
        cell = round(x*5),round(z*5)
        if cell in cells or rng.random()>.45+.32*np.sin(x*1.55+z)*np.cos(z*1.8):
            continue
        cells.add(cell)
        bloom = rng.random()<.033
        size = rng.uniform(.8,1.14) if bloom else rng.uniform(.42,.89)
        rows.append(['ajisai' if bloom else 'sedge',*np.round([x,h-.038,z,size,rng.uniform(-3,3)],3)])
    # 나무 밑 샛길 가장자리. 큰길과 집터, 흙길 한가운데는 남긴다.
    paths = union_all([LineString(trail) for trail in [GROVE_PATH,MARKET_PATH,BANK_PATH]])
    margin = paths.buffer(2.25).difference(paths.buffer(.68)).difference(excluded)
    x,_,z = q.mean(1).T
    a,b,c = q[(x>215)&(x<269)&(z<19)&(z> -30)].transpose(1,0,2)
    weight = np.maximum(0,np.cross(b-a,c-a)[:,1].astype(float))
    ids = rng.choice(len(a),int(5*weight.sum()),p=weight/weight.sum())
    u,v = rng.random((2,len(ids),1))
    points = a[ids]*(1-np.sqrt(u))+(b[ids]*v+c[ids]*(1-v))*np.sqrt(u)
    for x,h,z in points[contains_xy(margin,points[:,0],-points[:,2])]:
        cell = round(x*3),round(z*3)
        if cell in cells or rng.random()>.32+.24*np.sin(x*1.48+z)*np.cos(z*2.2):
            continue
        cells.add(cell)
        species = rng.choice(['meadow','sedge','foxtail','ajisai'],p=[.35,.44,.18,.03])
        rows.append([species,*np.round([x,h-.035,z,rng.uniform(.47,.92),rng.uniform(-3,3)],3)])
    dest.write_text(json.dumps(rows,separators=(',',':')))
