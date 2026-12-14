"""경사와 옆 계단에 맞춰 좌우 폭이 다른 현관참을 쌓는다."""
import numpy as np

# 문 중심, 바깥 방향, (왼끝, 오른끝, 앞끝, 문과 높이차), 난간 쪽, 화분, 접근 거리
PORCHES = {
    'B1976': ([191.74152,37.8,-247.79358],[-.797422,0,.603422],
              [(-.87,1.28,.65,.012),(-.68,.82,1.02,-.193)],1,[(1.01,.33,.89)],1.65),
    'B2120': ([344.25027,19.4,-206.13904],[.347862,0,.937546],
              [(-1.16,.83,.66,.012),(-.85,.73,1.01,-.14)],0,[(-.97,.28,.72)],1.65),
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
    # B2338은 문과 첫 단 사이에 34cm 너비의 돌담 윗면이 드러난다.
    anchor,normal,*_ = PORCHES['B2338']
    yield slab(anchor,normal,-.94,.86,-.03,.386,.012,.38)
    for origin,front,levels,*_ in PORCHES.values():
        start = -.035
        for left,right,end,h in levels:
            yield slab(origin,front,left,right,start,end,h,.94)
            start = end-.03


def details():
    for key,(origin,front,levels,guard,pots,reach) in PORCHES.items():
        side = np.cross([0,1,0],front)
        def point(x,d,h):
            return (origin+side*x+np.array(front)*d+[0,h,0]).tolist()
        left,right,end,h = levels[0]
        rails = []
        if guard:
            x = left+.07 if guard<0 else right-.07
            pts = [point(x,d,h) for d in [.1,end-.07]]
            if key=="B2338":
                pts[0] = point(x,.17,.012)
            rails.append([[a,-b,y] for a,y,b in pts])
        route = [point(0,reach,0)]
        for j in reversed(range(len(levels))):
            d = (levels[j][2]+levels[j-1][2])*.5 if j else end-.16
            route.append(point(0,d,levels[j][3]))
        yield dict(lane=key,entry=True,lips=[],rails=rails,
                   porch=dict(at=origin,front=front,route=route,
                              pots=[[*point(x,d,h),scale] for x,d,scale in pots]))
