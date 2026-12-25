"""LN143에서 지붕 옆 윗골목 LN074와 아랫골목 LN053으로 갈라지는 계단."""
import numpy as np
from shapely import LineString
from lookout_bend import FENCE

# 옛 부채꼴 단이 한 점으로 모이는 구간. 왼쪽 현관 앞까지 폭을 줄여 간다.
LEFT = 143.33
TURN = 158.93
END = 163.59
RUN = (END-TURN)/11
# N142 사진의 갈색 울타리 자리. 그 동쪽은 길이 아니라 밭이다.
RIGHT = [FENCE] * 11
# 난간 기둥은 기존 간격으로 두고 디딤돌은 점검 덮개 아래에서 따로 자른다.
RAIL = [(TURN+i*RUN,37.31+i*.178,x) for i,x in enumerate(RIGHT)]
PIVOT = 144.6
# N142 아래를 향한 사진에서 왼쪽 돌둑과 오른쪽 손잡이 쪽 단 끝을 각각 읽었다.
# 앞의 다섯 단은 12cm 안팎씩 오르며 위로 갈수록 비스듬한 각도가 풀린다.
FLIGHT = [(158.22,37.24,FENCE),(158.56,37.36,FENCE),(158.90,37.48,FENCE),
          (159.26,37.60,FENCE),(159.65,37.72,FENCE)]
FLIGHT += [(y+shift,h,x) for (y,h,x),shift in zip(RAIL[3:],[-.028,-.045,-.02,0.,0.,0.,0.,0.],strict=True)]
SPLAY = [0.] * 14


def nose(i, x):
    return SPLAY[i] * np.clip((x-PIVOT)/(FENCE-PIVOT), 0., 1.)


LANDING = [(143.33,FENCE,157.83,TURN,37.12)]


# 오르막에서 갈림길로 들어오는 경사진 포장. 앞·뒤 모서리의 높이는 각각
# 기존 골목 높이와 층계참 단차를 따르고 각 판의 공통 변은 같은 높이로 잇는다.
APRON = [(143.28,37.46,37.14),(144.8,37.42,37.13),(FENCE,37.40,37.12)]
START = 157.19
BACK = 157.84


def cut(name,pos,normals,uv,tri,clip):
    if name=='R_conc_stair':
        q = pos[tri]
        x,_,z = q.mean(1).T
        upper = (x>143.2)&(x<147.55)&(z<-157.74)&(z>-163.61)&(q[:,:,1].max(1)>37.20)
        old = (x>167.5)&(x<173.4)&(z<-186.9)&(z>-193.5)&(q[:,:,1].max(1)<33.01)
        tri = tri[~(upper|old)]
        return pos,normals,uv,tri
    boxes = [(a,b,c,d) for a,b,c,d,_ in LANDING]
    boxes.extend((a[0],b[0],START,end) for a,b,end in panels())
    return clip(pos,normals,uv,tri,boxes)


def panels():
    return zip(APRON[:-1],APRON[1:],[BACK,BACK],strict=True)


# N098 샛길. 함석담과 화단에 닿는 단코를 따로 잡는다.
# 아래 다섯 단은 입구로 벌어지고 그 위 긴 발판에서 다시 방향이 바뀐다.
SHORT_X = np.linspace(172.76,175.19,10)
SHORT_TIN = [172.76,172.99,173.21,173.46,173.91,174.15,174.42,174.68,174.97,175.19]
SHORT_BANK = [172.76,173.01,173.24,173.43,173.79,173.99,174.23,174.46,174.78,175.19]


def short_point(x, y):
    t = (y-182.1)/1.09
    return (1-t)*np.interp(x,SHORT_X,SHORT_TIN)+t*np.interp(x,SHORT_X,SHORT_BANK),y


def fan_slab(part, point=short_point):
    name,rgb,p,_,uv,tri = part
    x,y = point(p[:,0],-p[:,2])
    p[:,0],p[:,2] = x,-y
    a,b,c = p[tri].transpose(1,0,2)
    normal = np.cross(b-a,c-a)
    normal /= np.linalg.norm(normal,axis=1,keepdims=True)
    return name,rgb,p,normal.repeat(3,axis=0),uv,tri


def paving(slab):
    # 윗참은 제본소 모서리에서 널담까지 비스듬히 열린다.
    bay = [[[167.514,190.32],[167.514,192.41]],[[168.36,190.28],[168.92,192.41]],BEND[0]]
    for back,lip in zip(bay[:-1],bay[1:]):
        yield quad_slab(slab,back,lip,TOP_Z,6.63)
    for i,(start,end) in enumerate(zip(BEND[:-1],BEND[1:]),1):
        # 앞판 밑을 이웃 단까지 겹쳐 틈을 막는다.
        yield quad_slab(slab,start+(start-end)*.09,end,LEVELS[i],LEVELS[i]-26.92,RISE[i])
    # 옆문 단에서 문 앞 발판까지 같은 높이로 잇는다.
    yield quad_slab(slab,[[170.30,188.85],[170.67,188.53]],[[170.78,187.90],[171.27,187.96]],DOOR_Z,4.2)
    flight = exits()
    for cheek in cheeks(slab,flight):
        yield cheek
    for i,(a,b,c,d,z) in enumerate(flight):
        step = slab([0,0,0],[0,0,1],a-.026,b,-d,-c,z,z-26.92 if i==0 else .43)
        yield fan_slab(step) if i else step
    # 차도 쪽에서 비탈 아래가 보이지 않게 기존 석축 뒤까지 기초를 잇는다.
    for a,b,c,d,z in [(167.24,169.33,190.05,192.48,32.62),
                      (168.17,170.74,189.18,191.42,31.12),
                      (170.09,171.70,187.25,190.51,29.18),
                      (170.92,172.35,185.26,189.93,28.35),
                      (170.08,173.99,182.14,192.1,27.49),
                      (173.9,174.86,185.25,189.4,27.47)]:
        yield slab([0,0,0],[0,0,1],a,b,-d,-c,z,z-26.58)
    def block(x0,x1,y0,y1,h):
        return slab([0,0,0],[0,0,1],x0,x1,-y1,-y0,h,h-34.6)
    for a,b,end in panels():
        left,h0,h1 = a
        right,h2,h3 = b
        _,_,p,_,uv,t = block(left,right,START-.018,end,37.)
        # 판의 뒤쪽을 층계참까지 늘리되 아랫계단 첫 단은 덮지 않는다.
        x = (p[:,0]-left)/(right-left)
        y = (-p[:,2]-START)/(BACK-START)
        p[:,1] += (h0-37)+(h2-h0)*x+(h1-h0)*y+(h3-h2-h1+h0)*x*y
        a0,b0,c0 = p[t].transpose(1,0,2)
        face = np.cross(b0-a0,c0-a0)
        face /= np.linalg.norm(face,axis=1,keepdims=True)
        yield 'R_roji',[.55,.53,.49],p,face.repeat(3,axis=0),uv,t
    for entry in LANDING:
        yield block(*entry)
    # 옛 길 삼각형이 톱니 모양으로 끝난 곳을 받치되 디딤면 위로 내밀지 않는다.
    yield block(142.95,FENCE,156.08,158.65,36.88)

    for i,(y,h,right) in enumerate(FLIGHT):
        # 보행면과 렌더의 모서리가 같은 선을 쓰도록 원판 자체를 변형한다.
        spans = [(LEFT,PIVOT),(PIVOT,right)] if SPLAY[i] or SPLAY[i+1] else [(LEFT,right)]
        for a,b in spans:
            end = FLIGHT[i+1][0] if i+1<len(FLIGHT) else END
            name,rgb,p,n,uv,t = block(a,b,y,end+.025,h)
            front = -p[:,2] < y+RUN*.5
            p[:,2] -= np.where(front,nose(i,p[:,0]),nose(i+1,p[:,0]))
            a0,b0,c0 = p[t].transpose(1,0,2)
            face = np.cross(b0-a0,c0-a0)
            face /= np.linalg.norm(face,axis=1,keepdims=True)
            yield name,rgb,p,face.repeat(3,axis=0),uv,t


def details(world):
    lips = []
    for i,(y,h,right) in enumerate(FLIGHT):
        lips.append([LEFT+.12 if i else PIVOT,y+.016,h,
                     right-.11,y+.016+nose(i,right-.11),h,0,1,PIVOT])
    inside = [[LEFT+.14,y+.052,h] for i,(y,h,_) in enumerate(FLIGHT) if i]
    # 계단 아래에서 돌아설 폭을 남기고, 밭 귀퉁이로 새는 틈은 블록담까지 이어 막는다.
    edge = [[146.42,155.06,37.70],[145.80,155.55,37.73],[FENCE-.13,156.1,37.6],[FENCE-.13,156.6,37.42],[FENCE-.13,157.8,37.14],[FENCE-.13,158.5,37.2]]+[[right-.13,y+.08,h] for y,h,right in RAIL]
    edge.extend([[FENCE-.12,163.57,39.09],[FENCE-.05,164.1,39.15]])
    # 지붕 옆 난간은 골목을 따라 꺾는다. 집의 현관들은 반대편에 있다.
    pts = np.asarray(next(l['pts'] for l in world['lanes'] if l['id']=='LN074'))
    line = LineString(pts[:,:2])
    station = np.r_[0,np.linalg.norm(np.diff(pts[:,:2],axis=0),axis=1).cumsum()]
    for s in np.arange(6.5,39.5,.48):
        tangent = np.subtract(line.interpolate(s+.5).coords[0],line.interpolate(s-.5).coords[0])
        offset = np.interp(s,[6.5,7.6,18,25,30,34,39],[.65,.41,.42,.38,.42,.55,.60])
        # 두 현관을 지날 때 바깥쪽에 여유를 둔다. 난간 받침도 같이 굽힌다.
        offset += np.interp(s,[6.5,7.4,8.6,10.3,20.1,21.7,23.8,25.3],[0,.25,.30,0,0,.17,.17,0])
        p = line.interpolate(s).coords[0]+offset*tangent[::-1]*[1,-1]/np.linalg.norm(tangent)
        edge.append([*p,np.interp(s,station,pts[:,2])])
    return dict(lane='LN074',lips=lips,rails=[inside,np.round(edge,4).tolist()])


# N067과 N098 사이. 사진처럼 윗참에서 길까지 곧게 내려간다. s는 윗참 끝에서 내려간 거리,
# d는 가운데 선에서 학교 쪽(동)으로 벗어난 거리다. 맨 아래 단들은 길과 나란해지도록 조금씩 돌아간다.
HEAD = np.array([168.85,190.95])
DOWN = np.array([.77,-.638])
EAST = np.array([.638,.77])
# 제본소 옆문 발판과 높이가 같은 단. 이 단에서 서쪽으로 나가면 문 앞이다.
DOOR = 12
DOOR_Z = 31.128
TOP_Z,ROAD_Z = 33.55,27.67
# 사진에는 낮은 단 대여섯을 오른 곳에 깊이 2m쯤의 넓은 참이, 세 단 더 오른 곳에 참이 있고 둘 다 위로 갈수록 조금씩 높아진다.
# 그 위 참은 옆문 앞이 맡는다. 지도의 계단이 사진보다 짧아 참은 1.7m까지만 늘렸다.
FLIGHT_KEYS = np.array([
    # 단, 서쪽 끝 s·d, 동쪽 끝 s·d
    [0,0.,-.55,0.,.95],
    [DOOR-1,2.95,-.72,2.95,1.25],
    [DOOR,3.75,-.76,3.65,1.27],
    [18,5.12,-.83,4.95,1.24],
    [19,5.67,-.87,5.46,1.19],
    [21,6.14,-.90,5.89,1.14],
    [22,7.74,-.95,7.39,1.05],
    [26,8.92,-.98,8.56,.95]])
COUNT = 27


def flight_at(s,d):
    return HEAD+np.multiply.outer(s,DOWN)+np.multiply.outer(d,EAST)


def _bend():
    keys = [np.interp(np.arange(COUNT),FLIGHT_KEYS[:,0],v) for v in FLIGHT_KEYS[:,1:].T]
    # 오래된 돌계단이라 디딤 깊이가 단마다 조금씩 다르다. 끝 단과 옆문 단은 그대로 둔다.
    sway = .012*np.sin(np.arange(COUNT)*2.3)
    sway[[0,DOOR-1,DOOR,COUNT-1]] = 0
    return np.stack([flight_at(keys[0]+sway,keys[1]),flight_at(keys[2]+sway*.7,keys[3])],1)


BEND = _bend()
# 단 번호마다 앞턱에서 안쪽 끝까지 비스듬히 높아지는 정도. 두 참만 기운다.
REST = 22
RISE = np.zeros(COUNT)
RISE[[19,REST]] = .10,.30
REST_Z = 28.52


def _levels():
    # 참의 기운 몫을 뺀 나머지를 단마다 고르게 나눈다.
    step = (DOOR_Z-REST_Z-RISE.sum())/(REST-DOOR)
    upper = DOOR_Z-step*np.arange(1,REST-DOOR+1)-np.cumsum(RISE[DOOR+1:REST+1])
    return np.r_[np.linspace(TOP_Z,DOOR_Z,DOOR+1),upper,np.linspace(REST_Z,ROAD_Z,COUNT-REST+1)[1:-1]]


LEVELS = _levels()


def exits():
    short = [(172.32,172.76,182.1,183.19,29.435)]
    short += [(172.76+(i-1)*.27,172.76+i*.27,182.1,183.19,29.435-i*.181)
              for i in range(1,10)]
    return short


def quad_slab(slab,back,lip,h,depth,rise=0.):
    """back과 lip은 [서쪽 끝, 동쪽 끝]. 네 모서리를 그대로 쓰는 덩어리 한 장. rise만큼 안쪽이 높다."""
    back,lip = np.asarray(back,float),np.asarray(lip,float)
    name,rgb,p,_,uv,t = slab([0,0,0],[0,0,1],0,1,-1,0,h,depth)
    u = p[:,0,None]
    v = -p[:,2,None]
    edge = back[0]+v*(back[1]-back[0])
    front = lip[0]+v*(lip[1]-lip[0])
    p[:,1] += rise*(1-p[:,0])
    p[:,[0,2]] = (edge+u*(front-edge))*[1,-1]
    a,b,c = p[t].transpose(1,0,2)
    face = np.cross(b-a,c-a)
    face /= np.linalg.norm(face,axis=1,keepdims=True)
    uv[:,0] *= np.linalg.norm((lip-back).mean(0))
    return name,rgb,p,face.repeat(3,axis=0),uv,t


def cheeks(slab,flight):
    # 경사진 몸통과 양옆 턱을 층계참 사이에 한 장씩 놓는다.
    a,b,c,d,top = flight[0]
    left,right,low,_,bottom = flight[-1]
    length = right-b
    width = d-c
    rise = top-flight[1][-1]
    for lo,hi,offset in [(0,width,-.26),(-.035,.075,.11),(width-.075,width+.035,.11)]:
        edge = top-rise+offset
        x0,x1,z0,z1 = (b,right,-c-hi,-c-lo)
        name,rgb,p,n,uv,t = slab([0,0,0],[0,0,1],x0,x1,z0,z1,edge,edge-26.9)
        ratio = (p[:,0]-b)/length
        p[:,1] -= ratio*(top-bottom)
        u,v,w = p[t].transpose(1,0,2)
        face = np.cross(v-u,w-u)
        face /= np.linalg.norm(face,axis=1,keepdims=True)
        yield name,rgb,p,face.repeat(3,axis=0),uv,t


def exit_details():
    lips = []
    outside,upper,lower,low,high = [],[],[],[],[]
    for i,(a,b) in enumerate(BEND):
        z = LEVELS[i]
        side = (b-a)/np.linalg.norm(b-a)
        up = np.array([-side[1],side[0]])
        lips.append([*(a+.035*side+.014*up),z,*(b-.035*side+.014*up),z,*up])
        # 서쪽 난간은 옆문 앞 한 단 위에서 끊어 드나들 폭을 둔다.
        if i<DOOR-2:
            upper.append([*(a+.09*side),z])
        elif i>=DOOR:
            if i==DOOR:
                lower.append([170.74,187.90,z])
            lower.append([*(a+.09*side),z])
        outside.append([*(b-.09*side),z])
    for i,(a,b,c,d,z) in enumerate(exits()):
        if i:
            left,right = short_point(b-.014,c+.035),short_point(b-.014,d-.035)
            dx,dy = np.subtract(right,left)
            length = np.hypot(dx,dy)
            lips.append([*left,z,*right,z,-dy/length,dx/length])
            low.append([*short_point(b-.045,c+.105),z])
            high.append([*short_point(b-.045,d-.105),z])
        else:
            lips.append([b-.014,c+.035,z,b-.014,d-.035,z,-1,0])
            low.append([b-.045,c+.105,z])
            high.append([b-.045,d-.105,z])
    return dict(lane='LN114',rails=[outside,upper,low,high,lower],lips=lips,rise=RISE.tolist())


def verge(path, terrain):
    """서쪽 계단과 가게 사이. 좁은 비탈의 잘린 지형 삼각형 위에서만 자란다."""
    import json
    plants = json.loads(path.read_text())
    rng = np.random.default_rng(19035)
    occupied = []
    for name,_,v,_,_,tri in terrain:
        if name != 'T_ground':
            continue
        q = v[tri]
        x,_,z = q.mean(1).T
        patch = q[(x>171.7)&(x<174.8)&(z<-186.8)&(z>-190.5)]
        if not len(patch):
            continue
        a,b,c = patch.transpose(1,0,2)
        area = abs((b[:,0]-a[:,0])*(c[:,2]-a[:,2])-(c[:,0]-a[:,0])*(b[:,2]-a[:,2]))
        if not area.sum():
            continue
        for j in rng.choice(len(area),550,p=area/area.sum()):
            x,h,z = rng.dirichlet([1.,1.,1.]) @ patch[j]
            if not (172.35<x<174.13 and 187.42<-z<189.91 and 27.83<h<29.23):
                continue
            if (np.array([x,-z])-HEAD)@EAST<1.62:
                continue
            if any((x-u)**2+(z-w)**2<.125**2 for u,w in occupied):
                continue
            occupied.append((x,z))
            kind = 'fern' if rng.random()<.36 else 'sedge'
            if x<173.35 and len(occupied)%8==0:
                kind = 'ajisai'
            size = rng.uniform(.56,1.18) if kind!='ajisai' else .78
            plants.append([kind,round(x,3),round(h-.044,3),round(z,3),round(size,3),round(rng.uniform(-3,3),3)])
    path.write_text(json.dumps(plants,separators=(',',':')))


def lookout(world):
    """LN143. 목욕탕 갈림길에서 학교가 보이는 부채꼴 계단까지 바다 쪽만 잇는다."""
    route = np.asarray(next(l['pts'] for l in world['lanes'] if l['id']=='LN143'))[::-1]
    normal = np.gradient(route[:,:2],axis=0)[:,::-1]*[1,-1]
    normal /= np.linalg.norm(normal,axis=1)[:,None]
    # 폭이 가장 좁은 집 앞에서는 바깥쪽으로 물려 걷는 폭을 남긴다.
    idx = np.arange(5,54)
    width = np.interp(idx,[5,8,11,15,37,43,53],[1.5,1.01,.76,.72,.62,.72,.76])
    rim = route[idx].copy()
    rim[:,:2] += width[:,None]*normal[idx]
    # 코 양 끝과 높이. 옆집 문으로 갈라지는 계단 앞은 한쪽 끝을 줄인다.
    steps = [(144.246,151.841,146.003,151.578,39.410),
             (144.253,152.273,146.196,151.975,39.242),
             (144.256,152.607,146.354,152.303,39.074),
             (144.259,152.94,146.543,152.562,38.905),
             (144.221,153.293,146.761,152.735,38.737),
             (144.14,153.697,146.936,152.874,38.569),
             (144.062,154.089,147.164,153.055,38.401),
             (144.65,153.898,147.502,153.324,38.233),
             (144.811,154.221,148.281,153.515,38.065),
             (145.052,154.704,148.465,153.56,37.896),
             (143.746,155.663,148.587,153.92,37.728)]
    lips = []
    # 과수원으로 내려가는 난간의 첫 기둥에서 다섯 단 옆으로 꺾는다.
    edge = [[124.7942,134.8231,41.37],[125.15,134.75,41.38],[125.57,134.64,41.24],
            [126.,134.55,41.10],[126.41,134.49,40.96]]
    edge.extend(rim.tolist())
    edge.append([145.71,151.19,39.41])
    for i,(x,y,u,v,h) in enumerate(steps):
        if u>146.5:
            # 동쪽 돌계단으로 갈라지는 어귀에서 단을 끊는다.
            v += (146.36-u)*(v-y)/(u-x)
            u = 146.36
        a,b = np.array([x,y]),np.array([u,v])
        axis = (b-a)/np.linalg.norm(b-a)
        up = axis[::-1]*[1,-1]
        start = a+axis*(1.49 if i==10 else .12)
        lips.append([*start,h,*(b-axis*.23),h,*up])
        # 아래 세 단은 폭이 급격히 넓어져 손잡이가 가파르게 꺾이지 않게 한다.
        inset = np.interp(i,[0,6,7,8,9,10],[.15,.14,.2,.69,.52,.29])
        if i<4:
            edge.append([*(b-axis*inset+up*.055),h])
    # 갈림길의 첫 1 m는 오르막 계단의 옆면을 피해 평평한 참 한가운데서 시작한다.
    # 새 갈림에서 윗골목 쪽으로 돌아 참 한가운데까지 간다.
    walk = route[route[:,1]<154.6,:2].copy()
    walk = np.vstack((walk,[[145.4,154.8],[144.75,155.6],[144.45,156.2],[144.4,156.95]]))
    walk[:5,1] = [135.45,135.51,135.59,135.77,135.96]
    return dict(lane='LN143',rails=[np.round(edge,4).tolist()],lips=np.round(lips,4).tolist(),
                walk=walk.tolist())


def lookout_garden(source,world,scatter):
    from shapely import Polygon, box, unary_union
    route = np.asarray(next(l['pts'] for l in world['lanes'] if l['id']=='LN143'))[::-1]
    line = LineString(route[6:54,:2])
    # 계단과 양쪽 현관을 비우고 돌담 위 좁은 흙띠와 지붕 아래 비탈만 남긴다.
    bed = line.buffer(3.15,cap_style='flat').difference(line.buffer(1.08))
    houses = [Polygon(h['poly']).buffer(.42) for h in world['houses'] if h['id']=='B2336']
    closed = unary_union([box(120,125,155,160).difference(bed),*houses,
                          box(128.85,137.4,132.25,141.15)])
    p,t = next((p,t) for k,_,p,_,_,t in source if k=='T_ground')
    q = p[t]
    x,h,z = q.mean(1).T
    verge = q[(x>126)&(x<148)&(z<-131)&(z>-152)&(h>36.9)&(h<40.87)]
    plants = []
    scatter(verge,closed,np.random.default_rng(143),plants,'학교 전망길 양쪽 풀',.032)
    return plants


def porch_cut(pos,normals,uv,tri,clip,*,informal=False):
    """현관의 새 디딤에 겹치는 흙과 돌만 덜어낸다."""
    if informal:
        # LN148. 문에서 허공으로 뻗던 흙길 토막은 디딤판으로 교체한다.
        x,h,z = pos[tri].mean(1).T
        old = (x>235.7)&(x<238.3)&(z<-265)&(z>-267.4)&(h>33.6)&(h<34.8)
        return pos,normals,uv,tri[~old]
    for origin,axis,box in [
        ([130.44,40.5,-139.45],[5.84,0.,-7.18],(.35,1.42,-1.685,-.76)),
        ([141.74,39.75,-155.52],[1.45,0.,-2.96],(-.152,.684,-1.98,-1.06)),
        ([236.39,34.65,-270.02],[2.67,0.,7.34],(3.248,4.622,-1.67,-.815)),
    ]:
        along = np.asarray(axis)/np.linalg.norm(axis)
        frame = np.array([along,[0,1,0],np.cross(along,[0,1,0])])
        local = ((pos-origin)@frame.T).astype('f')
        cut,normals,uv,tri = clip(local,normals,uv,tri,[box])
        # 잘리지 않은 정점은 기존 좌표를 보존한다.
        if len(cut)>len(pos):
            extra = (cut[len(pos):]@frame+origin).astype('f')
            pos = np.vstack((pos,extra))
    return pos,normals,uv,tri
