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
TARGET = CENTER+N*14.8
# 보도 양 끝과 경사로가 시작되는 곳. 골목 쪽으로 1.5 m 동안 19 cm 낮춘다.
WALKS = [(-13.,-1.5,-1.),(13.75,3.75,1.)]
BACK, FRONT = -8.5, -4.93
RAMP, DROP = 1.5, .19
STOP = dict(shelter=[-7.2,-7.45], pole=[-4.24,-5.52], bike=[-10.66,-7.7], post=[6.2,-7.49])


def world_xy(u,d):
    return CENTER+u*T+d*N


def coast_road(world):
    road = next(r for r in world['roads'] if np.linalg.norm(np.asarray(r["pts"][0][:2])-CENTER)<.02 and r['w']<3)
    return np.array(road['pts'])[:,:2]


def zone(world):
    # 집 사이 좁은 길은 차도 안쪽으로 제한한다. 집과 계단의 장애물 검사는 기존 마을과 같다.
    street = LineString(coast_road(world)).buffer(1.32)
    landing = Polygon([world_xy(u,d) for u,d in [(-17.88,5.32),(-17.88,15.8),(17.88,15.8),(17.88,5.32)]])
    crossing = Polygon([world_xy(u,d) for u,d in [(-3.3,-7.7),(3.3,-7.7),(3.3,6),(-3.3,6)]])
    pavement = Polygon([world_xy(u,d) for u,d in [(-13,BACK),(13.75,BACK),(13.75,-3),(-13,-3)]])
    crossing = crossing.union(pavement)
    main = [LineString(np.array(r['pts'])[:,:2]).buffer(min(5.05,r['w']*.45),cap_style=2)
            for r in world['roads'] if r['w']>10 and np.linalg.norm(np.array(r['pts'][0][:2])-CENTER)<.05]
    return street.union(crossing).union(landing).union(main[0]).union(main[1])


def paving(z,blocked,x0,y0,scale):
    row,col = (-11-y0)*scale,(264-x0)*scale
    j,i = np.indices((37*scale,43*scale))
    delta = np.stack([i/scale+x0+col/scale,j/scale+y0+row/scale],axis=-1)-CENTER
    u,d = delta@T,delta@N
    top = (abs(u)<HALF-.23)&(d>=START)&(d<=END-.28)
    z[row+j[top],col+i[top]] = LEVEL
    # 바깥 연석, 화단, 벤치와 조명 지주를 실제 위치에서 비운다.
    mask = ((abs(u)>HALF-.3)|(d>END-.36)|((d<START+.22)&(abs(u)>2.32)))&(d>=START)
    mask &= abs(u)<=HALF+.17
    for x in BENCHES:
        mask |= (abs(u-x)<1.22)&(abs(d-10.8)<.51)
    for x in PLANTERS:
        mask |= (abs(u-x)<1.25)&(abs(d-9.35)<1.25)
    for x in LAMPS:
        mask |= (u-x)**2+(d-LAMP_DEPTH)**2<.32**2
    for outer,inner,sign in WALKS:
        along = (u-inner)*sign
        walk = (along>=0)&(along<abs(outer-inner))&(d>=BACK)&(d<=FRONT)
        z[row+j[walk],col+i[walk]] = LEVEL-DROP*np.clip(1-along[walk]/RAMP,0,1)
    for key,w,l in [('pole',.44,.44),('bike',1.12,.51),('post',.45,.45)]:
        x,y = STOP[key]
        mask |= (abs(u-x)<w)&(abs(d-y)<l)
    x,y = STOP['shelter']
    mask |= (abs(u-x)<1.47)&(d>y-.94)&(d<y+.09)
    mask |= (abs(abs(u-x)-1.2)<.25)&(abs(d-y)<.9)
    blocked[row+j[mask],col+i[mask]] = True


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


def wharves(box):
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
    for a,b,c,e in WHARVES:
        box((a+b)/2,-1.43,(c+e)/2,b-a,2.91,e-c,'8d8980')
        # 두 부두가 이어지는 변에는 방충재를 달지 않는다.
        left = a
        for lo,hi,back,_ in WHARVES:
            if back==e:
                if lo>left:
                    edge(left,e,lo-left,0)
                left = hi
        if b>left:
            edge(left,e,b-left,0)
        if b<0:
            edge(b,e,0,c-e)
        else:
            edge(a,c,0,e-c)
    for x,d in [(77.3,32.8),(53.7,27.1),(84.1,23.7),(72.2,22.7),
                (56.6,17.2),(66.8,32.9),(59.3,35.9),(65.7,18.4)]:
        box(x,.11,d,2.8,.25,2.8,'b4aa94')
        box(x,.22,d,2.46,.075,2.46,'645642')
    # 창고 앞 짧은 차양과 선착장 대기 지붕
    for x,d,n in [(-55,34,5),(24,14,5)]:
        for i in range(n+1):
            for z in [d-2,d+2]:
                box(x+3*i,1.64,z,.14,3.26,.14,'476168')
            box(x+3*i,3.12,d,.16,.26,5.25,'394b52')
        box(x+1.5*n,3.37,d,3*n+1,.25,5.52,'64848a')
        box(x+1.5*n,3.18,d+2.7,3*n+1,.22,.15,'ded6bc')
        for i in range(n):
            box(x+3*i+1.5,.51,d-1.6,2.58,1.,.58,'665948')
            box(x+3*i+1.5,1.52,d-1.85,2.78,.96,.09,'b5b7ac')
    # 부두 가장자리의 낮은 등표. 아래 받침부터 등실 위 갓까지.
    for x,d,tint in [(-31.5,40,'c34128'),(49,42,'ebe4cb')]:
        for y,w,h in [(.29,2.22,.55),(1.4,1.54,1.72),(3.6,1.19,2.74),(5.05,1.94,.22),
                      (5.34,.95,.42),(6.31,1.16,.18),(6.5,.68,.23)]:
            box(x,y,d,w,h,w,tint)
        box(x,5.89,d,.78,.73,.78,'ffe4a6')
        for side in [-1,1]:
            for j in [-1,0,1]:
                box(x+side*.9,5.51,d+.9*j,.05,.77,.05,tint)
            box(x+side*.9,5.88,d,.054,.05,1.85,tint)
            box(x,5.88,d+side*.9,1.8,.05,.054,tint)
        box(x,7.04,d,.044,.94,.044,'39494a')


def lower(kind,pos):
    if kind!='T_ground':
        return pos
    delta = pos[:,[0,2]]*[1,-1]-CENTER
    u,d = delta@T,delta@N
    # 물가의 낮은 삼각형 언덕이 상판을 뚫거나 난간 밖에서 섬처럼 보이지 않게 한다.
    amount = np.clip((HALF+5-abs(u))/5,0,1)
    hit = (d>6)&(d<24)&(amount>0)
    out = pos.copy()
    cap = np.where(d>14,-.12,LEVEL-.24)
    out[hit,1] -= (np.maximum(0,pos[:,1]-cap)*amount)[hit]
    out[:,1] = channel_floor(u,d,out[:,1])
    return out


def drain(source,world):
    p,n,t = next((p,n,t) for k,_,p,n,_,t in source if k=='R_asphalt')
    q = p[t[n[t[:,0],1]>.55]]
    x,_,z = q.mean(1).T
    road = coast_road(world)[9:-2:2]
    # 해안도로의 횡단보도와 차선도 도로 삼각형의 높이를 그대로 쓴다.
    tri = q[(x>250)&(x<325)&(z> -39)&(z<13)].astype(float)
    for d in np.linspace(-4.6,4.6,12):
        yield project(tri,np.array([world_xy(-1.94,d),world_xy(1.94,d)]),.19,'Paint',[.86,.85,.78])
    for r in world['roads']:
        if r['w']<10 or np.linalg.norm(np.array(r['pts'][0][:2])-CENTER)>.05:
            continue
        pts = np.asarray(r['pts'])[4:-1:2,:2]
        tangent = np.gradient(pts,axis=0)
        side = tangent[:,::-1]*[1,-1]/np.linalg.norm(tangent,axis=1)[:,None]
        for sign in (-1,1):
            yield project(tri,pts+sign*side*4.29,.063,'Paint',[.82,.81,.76])
        yield project(tri,pts,.069,'Paint',[.88,.59,.22])
        yield project(tri,np.array([pts[0],pts[0]+side[0]*4.29]),.175,'Paint',[.86,.85,.78])
    yield project(q[(x>258)&(x<281)&(z> -74)&(z< -17)].astype(float),road)


def build(groups):
    origin = np.array([CENTER[0],LEVEL,-CENTER[1]])
    frame = np.array([[T[0],0,-T[1]],[0,1,0],[N[0],0,-N[1]]])
    parts = []
    def box(x,y,d,w,h,l,color):
        parts.append(([x,y,d],[w,h,l],(np.array(list(bytes.fromhex(color)))/255)**2.2,np.eye(3)))
    # 경사판은 윗면 중심을 기준으로 돌려서 평지 판과 꼭 맞춘다.
    for outer,inner,sign in WALKS:
        start = inner+sign*RAMP
        length = abs(outer-start)
        center = (BACK+FRONT)/2
        box((outer+start)/2,-.225,center,length,.41,FRONT-BACK,'5e5e5a')
        count = round(length/.96)
        for i in range(count):
            x = start+sign*(i+.5)*length/count
            box(x,-.057,center-.015,length/count-.009,.114,FRONT-BACK-.31,'9b9b90' if i%3 else '95958d')
            box(x,-.076,FRONT-.084,length/count-.008,.16,.168,'bdb9ad')
            box(x,.01,BACK+.066,length/count-.01,.21,.132,'a39f92')
        angle = sign*np.arctan2(DROP,RAMP)
        c,s = np.cos(angle),np.sin(angle)
        box((inner+start)/2+.18*s,-DROP/2-.18*c,center,np.hypot(RAMP,DROP),.36,FRONT-BACK,'aaa99e')
        parts[-1] = (*parts[-1][:3],np.array([[c,s,0],[-s,c,0],[0,0,1]]))
    solids(groups,origin,frame,parts,'Paving')
    parts.clear()
    # 2 m 간격 콘크리트 줄눈. 밑판은 수면 아래까지 내려간다.
    box(0,-1.39,10.625,36,2.72,10.75,'766f65')
    for i in range(18):
        for j in range(5):
            color = ['94928d','9b9b93','919491','989490'][(i*7+j*3+i*j)%4]
            box(-17+2*i,-.037,START+(j+.5)*2.15,1.987,.074,2.138,color)
    for side in [-1,1]:
        box(side*10.25,.045,START+.12,15.5,.126,.23,'aba497')
        box(side*17.91,.065,10.625,.18,.18,10.75,'958d81')
    box(0,.056,15.88,36,.17,.25,'b6b1a6')
    for x in PLANTERS:
        box(x,.207,9.35,2.1,.427,2.1,'847364')
        box(x,.425,9.35,2.17,.093,2.17,'bcb3a2')
        box(x,.472,9.35,1.92,.02,1.92,'594637')
    solids(groups,origin,frame,parts,'Timber')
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
    wharves(box)
    solids(groups,origin,frame,parts,'Body')


def info():
    return dict(center=CENTER.tolist(),angle=np.pi/6,height=LEVEL,half=HALF,start=START,end=END,
                stop=STOP,lamps=LAMPS,lamp_depth=LAMP_DEPTH,benches=BENCHES,planters=PLANTERS)


def edges(source,world,dest):
    # 바닷길을 마주 보는 두 집 앞, 좁은 틈에서만 군락을 만든다.
    from shapely import contains_xy, union_all
    import json
    rows = json.loads(dest.read_text())
    walk = Polygon([world_xy(u,d) for u,d in [(-13,BACK),(13.75,BACK),(13.75,FRONT),(-13,FRONT)]])
    excluded = union_all([walk.buffer(.16)]+[LineString(np.array(r['pts'])[:,:2]).buffer(r['w']*.5+.16)
                          for r in world['roads'] if len(r['pts'])>1]+
                         [Polygon(h['poly']).buffer(.31) for h in world['houses']])
    _,_,p,_,_,t = next(part for part in source if part[0]=='T_ground')
    q = p[t]
    x,_,z = q.mean(1).T
    a,b,c = q[(x>265)&(x<287)&(z< -18)&(z> -32)].transpose(1,0,2)
    norm = np.cross(b-a,c-a)
    weight = np.maximum(0,norm[:,1].astype(float))
    rng = np.random.default_rng(1781)
    ids = rng.choice(len(a),int(13*weight.sum()),p=weight/weight.sum())
    u,v = rng.random((2,len(ids),1))
    points = a[ids]*(1-np.sqrt(u))+(b[ids]*v+c[ids]*(1-v))*np.sqrt(u)
    cells = set()
    for x,h,z in points[~contains_xy(excluded,points[:,0],-points[:,2])]:
        cell = round(x*5),round(z*5)
        if cell in cells or rng.random()>.45+.32*np.sin(x*1.55+z)*np.cos(z*1.8):
            continue
        cells.add(cell)
        bloom = rng.random()<.033
        size = rng.uniform(.8,1.14) if bloom else rng.uniform(.42,.89)
        rows.append(['ajisai' if bloom else 'sedge',*np.round([x,h-.038,z,size,rng.uniform(-3,3)],3)])
    dest.write_text(json.dumps(rows,separators=(',',':')))
