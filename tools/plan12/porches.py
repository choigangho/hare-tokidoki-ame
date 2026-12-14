"""경사와 옆 계단에 맞춰 좌우 폭이 다른 현관참을 쌓는다."""
import numpy as np

# 문 중심, 바깥 방향, (왼끝, 오른끝, 앞끝, 문과 높이차), 난간 쪽, 화분, 접근 거리
PORCHES = {
    'B1976': ([191.74152,37.8,-247.79358],[-.797422,0,.603422],
              [(-.87,1.28,.65,.012),(-.68,.82,1.02,-.193)],1,[(1.01,.33,.89)],1.65),
    'B2120': ([344.25027,19.4,-206.13904],[.347862,0,.937546],
              [(-1.16,.83,.66,.012),(-.85,.73,1.01,-.14)],0,[(-.97,.28,.72)],1.65),
    # 오르막길에서 세 단을 내려간다. 아래쪽으로 넓힌 참은 옛 다리 자리까지 덮는다.
    'B2122': ([340.41214,19.08,-202.5498],[-.41276288,0,-.91083848],
              [(-1.08,1.08,.84,.012),(-.72,.72,1.18,.17),(-.67,.69,1.52,.33),
               (-.62,.66,1.89,.49)],1,[(-.86,.34,.76)],2.37),
    'B2338': ([143.67786,39.75,-165.14166],[.97423,0,.225557],
              [(-.94,.86,.70,-.183)],-1,[],1.23),
    'B2351': ([142.63428,27.45,-109.08144],[.78055,0,-.625093],
              [(-.86,1.24,.66,.012),(-.49,.65,1.01,-.198)],-1,[(1.,.32,1.)],1.74),
    'B2377': ([204.1261,20.05,-150.67618],[-.14735,0,-.989084],
              [(-.99,.68,.76,.012),(-.69,.61,1.11,-.226)],-1,[(-.745,.3,.78)],2.0),
    'B2383.2': ([203.99535,13.15,-104.79328],[.977834,0,-.209382],
                [(-1.26,.88,.63,-.154)],0,[],1.58),
}


def surfaces(slab):
    yield slab(NARROW,FRONT,-.775,.81,-.036,.47,-.086,.5)
    # B2338은 문과 첫 단 사이에 34cm 너비의 돌담 윗면이 드러난다.
    anchor,normal,*_ = PORCHES['B2338']
    yield slab(anchor,normal,-.94,.86,-.03,.386,.012,.38)
    for origin,front,levels,*_ in PORCHES.values():
        start = -.035
        for left,right,end,h in levels:
            yield slab(origin,front,left,right,start,end,h,.94)
            start = end-.03


def details():
    yield from cliff_entries()
    for key,(origin,front,levels,guard,pots,reach) in PORCHES.items():
        side = np.cross([0,1,0],front)
        def point(x,d,h):
            return (origin+side*x+np.array(front)*d+[0,h,0]).tolist()
        left,right,end,h = levels[0]
        rails, lips = [], []
        if guard:
            x = left+.07 if guard<0 else right-.07
            pts = [point(x,d,h) for d in [.1,end-.07]]
            if key=="B2338":
                pts[0] = point(x,.17,.012)
            rails.append([[a,-b,y] for a,y,b in pts])
        if key=="B2122":
            # 2.16 m 폭의 참에서 계단 양쪽으로 꺾는다. 지주는 각 단의 안쪽에 세운다.
            def mark(x,d,h):
                a,y,b = point(x,d,h)
                return [a,-b,y]
            rails = [[mark(x,.1,h),mark(x,end-.07,h),mark(u,end-.07,h),mark(u,1.75,.49)]
                     for x,u in [(left+.07,-.55),(right-.07,.59)]]
            for before,(lo,hi,_,rise) in zip(levels,levels[1:]):
                d = before[2]-.03
                lips.append(mark(lo+.04,d,rise)+mark(hi-.04,d,rise)+[front[0],-front[2]])
        route = [point(0,reach,0)]
        for j in reversed(range(len(levels))):
            d = (levels[j][2]+levels[j-1][2])*.5 if j else end-.16
            route.append(point(0,d,levels[j][3]))
        yield dict(lane=key,entry=True,lips=lips,rails=rails,
                   porch=dict(at=origin,front=front,route=route,
                              pots=[[*point(x,d,h),scale] for x,d,scale in pots]))


NARROW = np.array([150.10411,38.59,-179.43054])
FRONT = np.array([.830793,0,.556581])


def recess(kind,pos):
    # B2231의 좁은 길은 그대로 두고, 문 앞을 막던 집터와 돌담만 낮춘다.
    if kind not in ('T_terrace','W_ishizumi'):
        return pos
    ids = np.flatnonzero((abs(pos[:,0]-NARROW[0])<2)&(abs(pos[:,2]-NARROW[2])<2))
    if not len(ids):
        return pos
    delta = pos[ids]-NARROW
    d = delta@FRONT
    x = delta@np.cross([0,1,0],FRONT)
    use = (abs(d)<.32)&(abs(x)<1.38)&(abs(delta[:,1]-.31)<.02)
    out = pos.copy()
    out[ids[use],1] = NARROW[1]-.12
    return out


def cliff_entries():
    narrow = [(NARROW+FRONT*d+[0,h,0]).tolist() for d,h in [(.92,0),(.39,-.086)]]
    yield dict(lane='B2231',entry=True,lips=[],rails=[],
               porch=dict(at=NARROW.tolist(),front=FRONT.tolist(),pots=[],route=narrow))
    # B2243의 원래 여섯 단에 맞춘 손잡이. 단 중심 간격 27 cm, 총 높이 1.07 m.
    origin = np.array([13.60814,49.55,-159.26968])
    front = np.array([.56766838,0,.82325727])
    side = np.cross([0,1,0],front)
    def point(x,d,h):
        return (origin+side*x+front*d+[0,h,0]).tolist()
    def rail_pt(x,d,h):
        a,y,b = point(x,d,h)
        return [a,-b,y]
    stairs = [(1.021+i*.27,-1.07*i/6) for i in range(6)]
    hand = [rail_pt(-.423,.53,.01)]+[rail_pt(-.423,*stairs[i]) for i in (0,3,5)]
    lips = [rail_pt(-.46,d+.135,h)+rail_pt(.36,d+.135,h)+[-front[0],front[2]] for d,h in stairs]
    path = [point(-.053,2.82,0)]+[point(-.053,*s) for s in reversed(stairs)]+[point(-.053,.57,.01)]
    yield dict(lane='B2243',entry=True,lips=lips,rails=[hand],
               porch=dict(at=origin.tolist(),front=front.tolist(),pots=[],route=path))
