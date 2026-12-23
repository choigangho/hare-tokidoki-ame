"""LN094. 선로 옆 도로에서 두 집의 문턱을 지나 위 골목까지 한 단면표를 공유한다."""
import json
import numpy as np
from entries import solids

FOOT = np.array([210.38,85.50])
AXIS = np.array([205.72,104.10])-FOOT
AXIS /= np.linalg.norm(AXIS)
RIGHT = np.array([AXIS[1],-AXIS[0]])
HALF = .737
# 거리, 높이, 단 수. 현관 앞에서는 턱 없이 옆으로 비킬 수 있도록 한다.
# N245·257. 문 앞 두 단은 간격이 넓고 그 뒤부터 여섯 단이 이어진다.
FLIGHTS = [(0.86,2.41,6.08,6.95,5), (6.90,7.69,6.95,7.15,1),
           (7.69,8.12,7.15,7.35,1), (8.12,9.50,7.35,8.70,6), (10.02,12.55,8.70,10.55,10),
           (13.76,18.69,10.55,12.81,13)]
START,END = .44,19.23


def local(x,y):
    dx,dy = x-FOOT[0],y-FOOT[1]
    return dx*RIGHT[0]+dy*RIGHT[1],dx*AXIS[0]+dy*AXIS[1]


def level(t):
    z = np.full_like(t,FLIGHTS[0][2],dtype=float)
    for a,b,lo,hi,count in FLIGHTS:
        z += np.clip(np.floor((t-a)*count/(b-a))+1,0,count)*(hi-lo)/count
    return z


def lower(name,pos):
    if name not in ('T_ground','T_terrace','R_roji','R_conc_stair','R_asphalt',
                    'W_kiso','W_kenchi','W_ishizumi','W_rc','R_conc_plain'):
        return pos
    if name=='T_ground':
        # 윗길 목욕탕의 새 옹벽에 끼어 있던 풀비탈을 도로 밑으로 내린다.
        east,north = pos[:,0],-pos[:,2]
        slope = (east>200.65)&(east<202.42)&(north>110.65)&(north<114.93)
        if slope.any():
            pos = pos.copy()
            pos[slope,1] = np.minimum(pos[slope,1],14.04+.38*(north[slope]-111.))
    x,t = local(pos[:,0],-pos[:,2])
    margin = 1.13 if name=='R_roji' else .96
    hit = (abs(x)<margin)&(t>START)&(t<END)
    # 윗집 B2383.2의 현관참은 계단 옆까지 나온다. 발판은 보존하고 옛 집터만 묻는다.
    if name=='R_conc_stair':
        hit &= ~((x<-.85)&(t>18.96))
    if name in ('W_ishizumi','W_kenchi','W_kiso','W_rc','T_ground','T_terrace'):
        # N257 오른쪽 화단 밑의 옛 석축 한 면이 긴 참을 가로지르지 않게 한다.
        hit |= (x>.4)&(x<1.32)&(t>5.71)&(t<FLIGHTS[1][0])
        # 서쪽 목조 주택의 옛 집터가 4번째 화단으로 튀어나오는 뿔을 새 석축 뒤로 묻는다.
        hit |= (x> -1.91)&(x<-.72)&(t>4.05)&(t<7.98)
        under = (x> -1.58)&(x<-.72)&(t>18.94)&(t<20.51)&(pos[:,1]<=13.16)
        if under.any():
            pos = pos.copy()
            pos[under,1] = np.minimum(pos[under,1],12.945)
    if name in ('W_ishizumi','W_kenchi','W_kiso','W_rc'):
        hit |= (abs(x)<1.64)&(t>1.12)&(t<5.72)
        hit |= (x>.4)&(x<1.63)&(t>10.4)&(t<12.43)
    if name=='T_ground':
        # 두 도로에서 갈라지는 기존 경사면의 뾰족한 모서리까지 화단 밑으로 묻는다.
        hit |= (abs(x)<1.65)&(t>1.0)&(t<FLIGHTS[1][0])
        hit |= (x>.4)&(x<1.6)&(t>9.8)&(t<12.7)

    # B2395 욕실 창 밑 옛 경사로의 옹벽이 실외기와 배수로를 덮지 않게 한다.
    utility = (x>.74)&(x<2.04)&(t>13.31)&(t<17.32)
    if utility.any():
        pos = pos.copy()
        pos[utility,1] = np.minimum(pos[utility,1],10.42)
    if not hit.any():
        return pos
    v = pos.copy()
    v[hit,1] = np.minimum(v[hit,1], level(t[hit])-.30)
    if name=='R_roji':
        v[hit,1] -= .65
    return v


def paving(z,mask,x0,y0,scale):
    row,col = (84-y0)*scale,(203-x0)*scale
    iy,ix = np.indices((22*scale,10*scale))
    yy,xx = row+iy,col+ix
    x,t = local(xx/scale+x0,yy/scale+y0)
    here = (t>=START)&(t<=END)
    side = here&(abs(x)<.98)&(t>.92)&(t<18.8)
    # 아래 집 실외기 받침과 화단 앞쪽으로 파고들지 않게 한다.
    side |= (t>.54)&(t<FLIGHTS[1][0])&(abs(x)>.52)&(abs(x)<1.9)
    side |= (t>1.1)&(t<5.2)&(x>1.27)&(x<3.94)
    side |= (t>1.)&(t<4.9)&(x<-.76)&(x> -2.9)
    # 윗집 돌담과 발판이 만나는 선까지 옛 집터의 보행 높이를 걷어낸다.
    side |= (x<-.72)&(x> -1.7)&(t>13.68)&(t<19.04)
    mask[yy[side],xx[side]] = True
    path = here&(abs(x)<HALF-.19)
    z[yy[path],xx[path]] = level(t[path])
    mask[yy[path],xx[path]] = False


def build(groups):
    parts = []
    stone = (.305,.309,.303)
    cap = (.405,.413,.39)
    iron = (.094,.159,.15)
    seam = (.113,.104,.083)

    def box(x,t,h,w,d,r,col,angle=0):
        c,s = np.cos(angle),np.sin(angle)
        parts.append(([x,h,-t],[w,r,d],col,[[1,0,0],[0,c,s],[0,-s,c]]))

    def slab(a,b,h):
        box(0,(a+b)/2,h-2,2*HALF,b-a,4,stone)
        for side in (-1,1):
            box(side*.674,(a+b)/2,h+.007,.124,b-a,.022,cap)

    last = START
    for a,b,lo,hi,n in FLIGHTS:
        if a>last:
            slab(last,a,lo)
        last = b
        run,rise = (b-a)/n,(hi-lo)/n
        for i in range(n):
            t = a+i*run
            h = lo+(i+1)*rise
            slab(t,t+run,h)
            box(0,t,h-.052,2*HALF,.023,.101,cap)
            for offset in (.039,.060,.081):
                box(0,t+offset,h+.001,1.19,.008,.003,seam)
        # N256 입구 다섯 단은 콘크리트 담을 따라 오른 뒤 N257의 긴 참과 안쪽 담으로 이어진다.
        if hi<=8.70:
            continue
        # 동쪽 집 옆의 낙차를 따라 세우고 현관 앞에서는 끊는다.
        x = .665
        angle = np.arctan2(hi-lo,b-a)
        # B2395의 여닫이문은 참보다 네 단 아래에서 시작한다. 마지막 기둥과
        # 손잡이, 하부 턱을 같은 단에서 끝내고 문 앞은 옆으로 열어 둔다.
        stop = n-4 if a==10.02 else n
        end = a+stop*run
        mid = lo+(stop+1)*rise/2
        length = np.hypot(stop*run,stop*rise)
        for offset,w,color in ((.87,.052,iron),(.42,.026,iron),(.085,.128,cap)):
            box(x,(a+end)/2,mid+offset,w,length,w,color,angle)
        for i in np.unique(np.rint(np.linspace(0,stop-1,int(np.ceil((end-a)/1.45))+1))):
            t = a+(i+.5)*run
            h = lo+(i+1)*rise
            box(x,t,h+.432,.052,.052,.886,iron)
            box(x,t,h+.174,.091,.091,.059,seam)
        for t,h in [(a,lo+rise/2),(end,lo+(stop+.5)*rise)]:
            box(x,t,h+.786,.053,.051,.179,iron)
    slab(last,END,12.81)
    # 2개 현관의 기초와 층계참 사이를 채운다.
    box(-1.108,9.34,7.69,.76,1.88,1.998,stone)
    box(1.059,13.155,9.548,.66,1.21,1.998,stone)
    # 집 사이 기초가 열린 틈을 막는다. 깊은 쪽은 건물 밑까지 이어지는 낮은 단이다.
    base = (.205,.193,.167)
    box(2.36,17.07,8.91,3.32,7.82,3.18,base)
    box(3.15,19.54,9.80,4.73,2.69,3.11,base)
    box(2.208,16.36,10.37,1.532,1.423,1.094,stone)
    # 양쪽 집의 기초가 짧게 끝나는 곳을 받친다. 실외기 받침 밑면까지 채운다.
    box(2.72,3.23,6.386,2.23,3.57,2.58,base)
    box(2.72,3.23,7.646,2.27,3.60,.074,stone)
    box(1.99,1.827,6.381,.828,.82,2.56,base)
    box(1.994,1.82,7.676,.85,.853,.065,stone)
    box(-2.19,3.35,6.86,1.23,3.33,3.60,base)
    box(-2.19,3.35,8.674,1.256,3.35,.047,stone)
    # 회전하는 옛 기초의 뾰족한 끝을 계단과 평행한 줄눈 벽 안에 넣는다.
    box(1.912,11.093,9.04,2.28,2.956,2.888,base)
    box(1.912,11.093,10.511,2.31,2.98,.072,stone)
    # 마지막 네 단의 안쪽 가장자리까지 문 앞을 넓혀 맨 윗단에 붙인다.
    box(.666,12.052,10.503,.202,1.03,.088,stone)
    box(.668,12.052,10.062,.19,1.026,.80,base)
    for row in range(5):
        for col in range(4):
            box(.771,9.99+.736*col,8.844+.363*row,.041,.728,.355,
                (.257,.244,.216) if (col+row)%3 else (.235,.229,.209))
        for col in range(3):
            box(1.153+.757*col,9.612,8.844+.363*row,.748,.053,.355,stone)
    box(1.91,9.606,10.522,2.348,.16,.11,cap)
    box(1.55,11.53,7.31,1.70,2.12,2.41,base)
    box(-1.43,5.41,5.42,1.75,6.28,1.9,base)
    box(1.98,5.83,5.23,2.6,8.92,1.86,base)
    # 양쪽 옹벽 윗면은 좁은 흙단으로, 각 단의 윗끝은 가까운 디딤판을 기준으로 잡는다.
    for x,t,depth,h in beds():
        sign = np.sign(x)
        inner = sign*.798
        box(x,t,h-1.21,.78,depth,2.39,base)
        box(x,t,h-.01,.735,depth,.036,(.114,.078,.045))
        box(inner,t,h-1.18,.124,depth,2.49,stone)
        box(inner,t,h+.082,.153,depth,.049,cap)
        for end in (-1,1):
            box(x,t+end*(depth-.09)/2,h-1.12,.82,.092,2.39,stone)
    origin = np.array([FOOT[0],0,-FOOT[1]])
    axes = np.array([[RIGHT[0],0,-RIGHT[1]],[0,1,0],[-AXIS[0],0,AXIS[1]]])
    solids(groups,origin,axes,parts,'Paving')


def beds():
    for sign,count,start in [(-1,6,1.25),(1,4,2.15)]:
        for i in range(count):
            t = start+(i+.5)*1.12
            if t<7.2:
                continue
            yield sign*1.154,t,1.12,float(level(t))+.185


def garden(dest):
    plants = json.loads(dest.read_text())
    for x,t,size,yaw in [(1.20,10.81,.81,2.4),(1.015,10.45,.61,.15)]:
        at = FOOT+RIGHT*x+AXIS*t
        plants.append(['bloom',round(at[0],3),10.547,round(-at[1],3),size,yaw])
    rng = np.random.default_rng(94)
    for x,t,_,h in beds():
        for i in range(6):
            at = FOOT+RIGHT*(x+rng.uniform(-.148,.148))+AXIS*(t+(i-2.5)*.141)
            bloom = i==2 and rng.random()<.47
            size = rng.uniform(.65,.9) if bloom else rng.uniform(.54,1.03)
            plants.append(['ajisai' if bloom else 'sedge',*np.round(
                [at[0],h-.013,-at[1],size,rng.uniform(-3,3)],3)])
    # 목욕탕 맞은편 돌담 위 감나무와 화단. 도로보다 약 1 m 높은 평지다.
    plants.append(['kaki',194.76,19.23,-122.32,.89,.32])
    for i in range(68):
        x = rng.uniform(192.8,200.1)
        y = 121.18+.16*(x-193)+rng.uniform(0,.76)
        h = 19.36-.029*(x-193)
        plants.append(['ajisai' if i%13==0 else 'sedge',*np.round(
            [x,h,-y,rng.uniform(.66,1.09),rng.uniform(-3,3)],3)])
    dest.write_text(json.dumps(plants,separators=(',',':')))


def track_drain(tri,world):
    """건널목 게시판에서 LN094를 지나 육교 쪽까지 포장 외곽을 따라가는 측구."""
    from shapely import LineString,Point,polygons,unary_union
    from descent import project
    x,_,z = tri.mean(1).T
    road = tri[(x>180)&(x<245)&(z< -65)&(z> -111)].astype(float)
    boundary = unary_union(polygons(road[:,:,[0,2]]*[1,-1])).boundary

    def bank(first,start,end):
        pts = next(r['pts'] for r in world['roads'] if r['pts'][0][:2]==first)
        line = np.array(pts)[:,:2]
        side = np.gradient(line,axis=0)[:,::-1]*[-1,1]
        side /= np.linalg.norm(side,axis=1)[:,None]
        result = []
        for p,n in zip(line[start:end],side[start:end]):
            edge = boundary.intersection(LineString([p,p+n*4.]))
            if edge.is_empty:
                raise ValueError(f'선로 옆 포장 외곽 누락 {p}')
            result.append(p+n*(Point(p).distance(edge)-.315))
        return result

    # 계단 입구에서는 안쪽 도로 경계가 사라진다. 첫 단 아래 평탄부로 두 구간을 잇는다.
    lower = bank([188.36,69.94],3,26)
    upper = bank([211.4,83.68],3,30)
    line = np.array(lower+[[210.56,85.09],[211.48,85.47]]+upper)
    return project(road,line)


def embankment(terrain,world):
    # 건널목에서 철망 바깥쪽까지. 아스팔트와 노반은 비우고 짧은 풀 무리 사이로 흙을 남긴다.
    from shapely import LineString,points,distance
    track = next(np.array(r['pts']) for r in world['rails'] if r['id']=='w741234082')
    line = LineString(track[(track[:,0]>193)&(track[:,0]<237),:2])
    v,t = next((v,t) for k,_,v,_,_,t in terrain if k=='T_ground')
    rows = crossing_verge(v,t,world)
    rng = np.random.default_rng(741234)
    at = soil_samples(v,t,198,230,-86,-56,rng)
    x,_,z = at.T
    d = distance(points(x,-z),line)
    # 주택 쪽 사면이 아닌 보도 쪽 띠만 사용한다.
    road = LineString(next(r['pts'] for r in world['roads'] if r['pts'][0][:2]==[242.28,79.08] and r['w']>17))
    margin = distance(points(x,-z),road)-8.63
    mask = (x>199.9)&(x<228)&(d>2.05)&(d<3.93)&(margin>.19)&(margin<2.8)
    cells = set()
    for x,h,z in at[mask]:
        key = round(x*5),round(z*5)
        # 육교 쪽으로 갈수록 군락 사이를 넓혀 한 줄로 잘린 듯한 끝을 없앤다.
        taper = np.clip((228-x)/6.,0.,1.)
        if key in cells or rng.random()>taper*(.57+.32*np.sin(x*1.26+z*.53)):
            continue
        cells.add(key)
        size = rng.uniform(.42,.96)
        species = 'meadow' if rng.random()<.24 else 'sedge'
        rows.append([species,*np.round([x,h-.049,z,size,rng.uniform(-3,3)],3)])
    return rows


def soil_samples(v,t,left,right,near,far,rng):
    x,h,z = v[t].mean(1).T
    q = v[t[(x>left)&(x<right)&(z>near)&(z<far)&(h<4.4)]]
    a,b,c = q.transpose(1,0,2)
    n = np.cross(b-a,c-a)
    area = n[:,1].astype(float)
    area[area<.8*np.linalg.norm(n,axis=1)] = 0.
    ids = rng.choice(len(q),int(area.sum()*16),p=area/area.sum())
    u,v = rng.random((2,len(ids),1))
    at = a[ids]*(1-np.sqrt(u))+(b[ids]*v+c[ids]*(1-v))*np.sqrt(u)
    return at


def crossing_verge(v,t,world):
    # 역 뒤 첫 건널목 양쪽. 철길이 도로에 가까워지는 지점에서 자연스럽게 폭이 줄어든다.
    from shapely import LineString,points,distance
    rng = np.random.default_rng(679824)
    at = soil_samples(v,t,146,201,-76,-35,rng)
    x,h,z = at.T
    pos = points(x,-z)
    rails = [LineString(r['pts']) for r in world['rails'] if r['id'] in ('w679824249','w741237686')]
    tracks = np.minimum.reduce([distance(pos,line) for line in rails])
    roads = [r for r in world['roads'] if r['pts'][0][:2] in
             ([164.46,55.1],[183.95,67.32],[188.36,69.94],[199.83,45.39])]
    curb = np.minimum.reduce([distance(pos,LineString(r['pts']))-r['w']*.5 for r in roads])
    # 건널목 중앙과 양쪽 차단기 주변은 넓게 비운다.
    crossing = next(LineString(r['pts']) for r in roads if r['pts'][-1][:2]==[183.95,67.32])
    keep = ((x>148)&(x<199.4)&(h>3.19)&(-z>.65*x-60)&(tracks>2.23)&(tracks<6.5)&
            (curb>.28)&(curb<2.56)&(distance(pos,crossing)>5.23))
    cells = set()
    rows = []
    for x,h,z in at[keep]:
        key = round(x*5),round(z*5)
        patch = .42+.29*np.cos(x*1.37-z*.56)+.26*np.sin(z*3.13+x*.64)
        if key in cells or rng.random()>patch:
            continue
        cells.add(key)
        species = 'foxtail' if np.sin(x*1.62+z*.71)+rng.random()>.91 else 'sedge'
        if np.cos(z*1.48)+rng.random()>1.46:
            species = 'meadow'
        size = rng.uniform(.64,1.18)*(.77+.37*patch)
        rows.append([species,*np.round([x,h-.052,z,size,rng.uniform(-3,3)],3)])
    return rows
