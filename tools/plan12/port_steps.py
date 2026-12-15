"""LN011 하단. 차도 경계에 맞춰 비스듬히 시작해 골목 폭으로 펴지는 계단."""
import numpy as np
import east_climb
from thresholds import slab

LEFT, RIGHT = 64., 65.84
TOP = 85.60
FOOT = np.array([[RIGHT,81.63],[LEFT,82.415]])
HEAD = np.array([[RIGHT,TOP],[LEFT,TOP]])
LEVELS = np.linspace(31.48,33.613,13)


def courses():
    edges = np.linspace(FOOT,HEAD,len(LEVELS)+1)
    return [(a,b,h,h,True) for a,b,h in zip(edges,edges[1:],LEVELS)]


def cut(kind,v,n,uv,t,clip):
    if kind in ('R_conc_stair','R_roji'):
        return clip(v,n,uv,t,[(63.65,66.55,81.95,TOP)])
    if kind == 'W_ishizumi':
        # 아래 집터의 돌담 끝이 길 가운데까지 접혀 나오는 부분만 덜어낸다.
        return clip(v,n,uv,t,[(LEFT,RIGHT+.62,81.55,TOP),(69.55,70.53,104.02,104.31)])
    if kind == 'T_ground':
        return clip(v,n,uv,t,[(LEFT,RIGHT,81.55,TOP)])
    return v,n,uv,t


def paving():
    # 각 단을 바로 위 디딤판 속까지 밀어 넣어 모따기 아래로 하늘이 보이지 않게 한다.
    rows = [(a,b+[0,.035],h,h,True) for a,b,h,_,_ in courses()]
    yield from east_climb.slabs(rows,depth=2.9)
    for x,y in FOOT:
        end = courses()[-1][0][int(x==LEFT),1]
        slope = (LEVELS[-1]-LEVELS[0])/(end-y)
        name,tint,v,n,uv,t = slab([0,0,0],[0,0,1],x-.096,x+.096,-end,-y,LEVELS[0]+.12,3.)
        v[:,1] += (-v[:,2]-y)*slope
        n[:,2] += n[:,1]*slope
        n /= np.linalg.norm(n,axis=1,keepdims=True)
        yield name,tint,v,n,uv,t


def details():
    lips,rails = [],[[],[]]
    for a,b,h,_,_ in courses():
        side = a[1]-a[0]
        side /= np.linalg.norm(side)
        forward = side[::-1]*[1,-1]
        ends = a+np.array([[.115],[-.115]])*side+forward*.014
        lips.append([*ends[0],h,*ends[1],h,*forward])
        for i,p in enumerate(a):
            rails[i].append([p[0]+(.023 if i else -.023),p[1]+.028,h])
    return dict(lane='LN011_port',rails=np.round(rails,4).tolist(),lips=np.round(lips,4).tolist())


# 길 가장자리의 실제 단면. 꽃마당 계단과 아래 집 진입로 사이의 옹벽과 난간이 공유한다.
RIM = np.array([[71.566,106.545,38.227],[71.225,105.769,38.044],
                [70.883,104.993,37.846],[70.542,104.216,37.663],
                [70.20,103.44,37.497],[70.04,102.96,37.396],
                [69.795,102.008,37.229],[69.551,101.057,37.093],
                [69.42,100.55,36.99]])


def wall():
    for a,b in zip(RIM,RIM[1:]):
        d = b-a
        length = np.linalg.norm(d[:2])
        front = np.array([-d[1],0,-d[0]])/length
        origin = [a[0],0,-a[1]]
        _,_,v,n,uv,t = slab(origin,front,-length-.02,.02,-.42,.04,a[2]-.055,2.5)
        direction = np.array([d[0],0,-d[1]])/length
        v[:,1] += ((v-origin)@direction)*d[2]/length
        n -= n[:,1:2]*direction*d[2]/length
        n /= np.linalg.norm(n,axis=1,keepdims=True)
        yield 'W_ishizumi',[.54,.51,.48],v,n,uv,t
    # 차도 쪽 비탈의 잘린 단면을 계단 옆에서 막는다.
    _,_,v,n,uv,t = slab([0,0,0],[0,0,1],RIGHT+.075,RIGHT+.34,-TOP,-81.72,32.32,2.8)
    slope = .39
    v[:,1] += (-v[:,2]-81.72)*slope
    n[:,2] += n[:,1]*slope
    n /= np.linalg.norm(n,axis=1,keepdims=True)
    yield 'W_ishizumi',[.54,.51,.48],v,n,uv,t
