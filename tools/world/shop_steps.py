"""좁은 상점길의 벽을 따라 오르는 계단. 문에서 길 쪽으로 내려가며 단을 센다."""
import numpy as np

# 문, 앞 방향, 내려가는 쪽, 참 폭의 절반, 깊이, 참 아래 단 수, 단 높이
SHOPS = {
    'B2487.left': ([288.14142,17.6,-160.01717],[.9083023,0,-.41831434],1,.59,1.31,3,.154),
    'B2109': ([327.2495,22.5,-232.4914],[.22354269,0,.9746941],1,.62,1.32,5,.185),
    'B2297.2': ([24.89636,18.65,-62.57882],[-.9358661,0,-.35235578],-1,.68,1.01,1,.16),
    'B2297.3': ([32.99675,23.9,-76.26141],[-.77475595,0,-.6322603],-1,.61,1.04,4,.163),
}
RUN = .32
SILL = .055
WIDE = np.array([174.79193,28.05,-199.23792])
NORMAL = np.array([.87806463,0,.4785421])


def surfaces(slab):
    yield from front_pads(slab)
    # 나무살 밑 지지대와 B2109 계단 안쪽 석축의 연속된 덮개.
    yield slab(WIDE,NORMAL,-3.815,-.41,.81,1.49,-.418)
    # 윗집 돌 기초가 매대 아래 맨 아랫단을 뚫는 구간은 앞돌을 넓혀 감싼다.
    yield slab(WIDE,NORMAL,3.34,4.91,.79,1.15,-.398,.57)
    # 이웃 셔터 앞의 마지막 단과 화분대 사이 삼각 틈을 메운다.
    name,rgb,p,n,uv,t = slab(WIDE,NORMAL,-3.79,-1.79,1.47,2.02,-.411,.57)
    side = np.cross([0,1,0],NORMAL)
    outer = (p-WIDE)@side > -2.
    p[outer] -= (((p[outer]-WIDE)@NORMAL-1.47)*2.12)[:,None]*side
    n[outer] += (n[outer]@side)[:,None]*2.12*NORMAL
    n /= np.linalg.norm(n,axis=1,keepdims=True)
    yield name,rgb,p,n,uv,t
    yield slab(WIDE,NORMAL,.55,3.55,.21,.409,-.043,.31)
    anchor,front,*_ = SHOPS['B2109']
    yield slab(anchor,front,1.21,2.34,-.03,.405,-.399,.84)
    for origin,front,sign,half,depth,count,rise in SHOPS.values():
        yield slab(origin,front,-half,half,-.04,depth,-SILL,1.82)
        for j in range(count):
            a = sign*(half+RUN*j-.028)
            b = sign*(half+RUN*(j+1))
            yield slab(origin,front,min(a,b),max(a,b),-.035,depth,-SILL-rise*(j+1),1.45)
    yield slab([285.8064,17.6,-165.08716],[.9083062,0,-.41830605],-.6,.49,-.03,.67,-.125)


def existing_steps(ground,read,tmp,draw,additions):
    # B1996의 기존 전면 계단은 건물 기초에 포함된다. 세 수평면만 보행 지도에 반영한다.
    _,_,p,n,_,tri = next(q for q in read(tmp/'home/SM_Houses.glb') if q[0]=='H_found')
    top = tri[(n[tri,1]>.99).all(1)]
    points = p[top]-WIDE
    across = points@np.cross([0,1,0],NORMAL)
    forward = points@NORMAL
    marks = ((abs(across.min(1)+3.83)<.02)&(abs(across.max(1)-4.93)<.02)&
             (abs(forward.min(1)+.04)<.01)&(forward.max(1)<.88))
    if marks.sum()!=6:
        raise ValueError('B1996 앞 계단의 형상이 바뀌었습니다')
    draw(ground,p,top[marks])

    from thresholds import slab
    for part in bay_porch(slab):
        additions.append(part)
        draw(ground,part[2],part[5])


def rails():
    for key,(origin,front,sign,half,depth,count,rise) in SHOPS.items():
        side = np.cross([0,1,0],front)
        def pt(x,d,y):
            a,h,b = origin+side*x+np.array(front)*d+[0,y,0]
            return [a,-b,h]
        end = depth-.067
        outer = -sign*(half-.07)
        corner = pt(outer,end,-SILL)
        pivot = pt(sign*(half-.16),end,-SILL)
        foot = pt(sign*(half+RUN*count-.16),end,-SILL-count*rise)
        line = [pt(outer,.105,-SILL),corner,pivot]
        if count>=4:
            line.append(pt(sign*(half+RUN*2-.16),end,-SILL-2*rise))
        line.append(foot)
        lips = []
        for j in range(count+1):
            x = sign*(half+RUN*j)
            height = -SILL-j*rise
            inside = .44 if key=='B2109' and j>=2 else .08
            lips.append(pt(x,inside,height)+pt(x,depth-.12,height)+[-sign*side[0],sign*side[2]])
        yield dict(lane=key,entry=True,lips=lips,rails=[line])

def routes():
    # 첫 점은 계단 바깥의 길이다. 나머지 점은 실제 단 높이까지 검사한다.
    result = {}
    for key,(origin,front,sign,half,depth,count,rise) in SHOPS.items():
        side = np.cross([0,1,0],front)
        d = .85 if sign>0 else .54
        def pos(x,h):
            return (origin+side*sign*x+np.array(front)*d+[0,h,0]).tolist()
        path = [pos(half+RUN*count+.48,0)]
        path.extend(pos(half+RUN*(j-.5),-SILL-j*rise) for j in range(count,0,-1))
        path.append(pos(0,-SILL))
        result[key] = path
    result['B2380'] = [(BAY_BASE+BAY_SIDE*x+BAY_FRONT*d-[0,h,0]).tolist()
                       for x,d,h in [(-.32,1.52,0),(.27,.847,.145),(.82,.76,0),(3.44,.69,0),(9.54,.78,0)]]
    result['B1996'] = [(WIDE+NORMAL*d-[0,h,0]).tolist() for d,h in [(1.6,0),(.71,.43),(.43,.215)]]
    result['B2487'] = [(np.array([285.8064,17.6-h,-165.08716])+np.array([.9083062,0,-.41830605])*d).tolist()
                       for d,h in [(1.38,0),(.45,.125)]]
    for key,(left,right,edge,level,rise,count) in FRONT_STEPS.items():
        x = (left+right)*.5
        path = [[x,0,-edge+RUN*count+.5]]
        path.extend([x,level-rise*i,-edge+RUN*(i-.5)] for i in range(count,0,-1))
        path.append([x,level,-edge-.62])
        result[key] = path
    return result


# B2380. 도로가 내려가는 방향을 따라 두 단을 올라 바다가 보이는 툇마루에 닿는다.
BAY_BASE = np.array([166.47, 21.73, -112.93])
BAY_SIDE = np.array([9.32, 0., -4.51])/np.hypot(9.32, 4.51)
BAY_FRONT = np.cross(BAY_SIDE, [0,1,0])


def bay_porch(slab):
    yield slab(BAY_BASE,BAY_FRONT,.04,.55,-.028,1.42,-.145,.74)
    yield slab(BAY_BASE,BAY_FRONT,.53,10.38,-.028,1.42,0.,2.47)


def seat_b2380(kind, pos):
    """돌담과 흙이 툇마루 앞면에 비죽 튀어나오지 않게 기초 안쪽으로 물린다."""
    if kind not in ('W_ishizumi', 'T_terrace', 'T_ground'):
        return pos
    local = pos-BAY_BASE
    along, depth = local@BAY_SIDE, local@BAY_FRONT
    hit = (along>3)&(along<10.39)&(depth>1.325)&(depth<1.60)&(pos[:,1]>19.4)
    if hit.any():
        pos = pos.copy()
        pos[hit] -= (depth[hit]-1.325)[:,None]*BAY_FRONT
    return pos


# 서쪽 해안길 B2311·B2312. 목조 점포와 셔터 앞을 한 높이로 잇고 양쪽에서 오른다.
FRONT_STEPS = {
    # 왼쪽, 오른쪽, 참 앞쪽, 참 높이, 단 높이, 참 아래 단 수
    'B2311': (54.41,56.18,26.39,4.006,.19,5),
    'B2312': (64.22,65.77,26.39,4.006,.163,5),
    'B2314': (70.91,72.29,26.94,3.572,.155,2),
}


def clear_old(v,tri):
    x,h,z = v[tri].mean(1).T
    old = (x>60)&(x<62.1)&(z< -26.5)&(z> -28.84)&(h<3.65)
    # 수국밭 안쪽 B2564의 끊어진 네 단만 제거한다. B2568 참과 골목 쪽 계단은 유지.
    ids = np.flatnonzero((x>270)&(x<274)&(z< -30)&(z> -32))
    if len(ids):
        local = (v[tri[ids]][:,:,[0,2]]*[1,-1]-[272.236,31.192])@np.array([[-.977,.214],[-.214,-.977]])
        old[ids] |= ((local[:,:,0].min(1)>-.003)&(local[:,:,0].max(1)<1.083)&
                     (abs(local[:,:,1]).max(1)<.453))
    return tri[~old]


def front_pads(slab):
    def block(a,b,low,high,level):
        return slab([0,0,0],[0,0,1],a,b,-high,-low,level,level-2.47)
    # 기초와 앞돌은 기존 가게 바닥보다 4.4 cm 낮다.
    yield block(53.58,60.56,26.39,28.56,4.006)
    yield block(60.56,65.81,26.39,28.43,4.006)
    yield block(70.88,72.32,26.94,28.01,3.572)
    for left,right,edge,level,rise,count in FRONT_STEPS.values():
        for i in range(1,count+1):
            yield block(left,right,edge-i*RUN,edge-(i-1)*RUN,level-rise*i)
