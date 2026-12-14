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
    blocked[row+j[mask],col+i[mask]] = True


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
    # 횡단보도가 끝나는 지점에 점형 유도블록을 놓는다.
    for i in range(12):
        x = (i-5.5)*.3
        box(x,.007,5.76,.295,.016,.295,'c4943c')
        for a in range(5):
            for b in range(5):
                box(x+.056*(a-2),.017,5.76+.056*(b-2),.026,.008,.026,'e3b053')
    solids(groups,origin,frame,parts,'Body')


def info():
    return dict(center=CENTER.tolist(),angle=np.pi/6,height=LEVEL,half=HALF,start=START,end=END,
                lamps=LAMPS,lamp_depth=LAMP_DEPTH,benches=BENCHES,planters=PLANTERS)


def edges(source,world,dest):
    # 바닷길을 마주 보는 두 집 앞, 좁은 틈에서만 군락을 만든다.
    from shapely import contains_xy, union_all
    import json
    rows = json.loads(dest.read_text())
    excluded = union_all([LineString(np.array(r['pts'])[:,:2]).buffer(r['w']*.5+.16)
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
