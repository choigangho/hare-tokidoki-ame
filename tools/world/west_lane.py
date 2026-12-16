"""LN097의 아랫길과 LN146으로 꺾이는 윗길을 연결한다."""
import numpy as np

LEFT, RIGHT = 4.65, 6.34
FOOT = 119.49
RUN = .31
STEPS = [(FOOT+i*RUN,29.05+(i+1)*2.64/15) for i in range(15)]
END = FOOT+RUN*len(STEPS)
TURN = [(158.51,45.39),(158.87,45.57)]


def trim_cap(name, v, triangles):
    # B1653 뒤편에서는 흙비탈이 옹벽을 덮고 남은 폭 1 m 갓돌만 허공으로 튀어나왔다.
    if name != 'W_kiso':
        return triangles
    x,h,z = v[triangles].mean(1).T
    overhang = (x>-1.26)&(x<1.2)&(z<-137.8)&(z>-142.8)&(h>33)&(h<38.7)
    return triangles[~overhang]


def paving(slab):
    for i,(y,h) in enumerate(STEPS):
        yield slab([0,0,0],[0,0,1],LEFT-.015,RIGHT+.015,-y-RUN-.034,-y,h,3.0)
    yield slab([0,0,0],[0,0,1],LEFT,6.81,-125.04,-END,31.70,3.1)
    for x in [LEFT,RIGHT]:
        # 굴착 단면은 난간보다 낮은 경사 옆벽으로 막는다.
        name,color,v,n,uv,t = slab([0,0,0],[0,0,1],x-.096,x+.096,-END,-FOOT,29.34,3.26)
        slope = 2.64/(END-FOOT)
        v[:,1] += (-v[:,2]-FOOT)*slope
        n[:,2] += n[:,1]*slope
        n /= np.linalg.norm(n,axis=1,keepdims=True)
        yield name,color,v,n,uv,t
    # LN146 옛 길 끝을 자른 자리. 아래 계단과 만나는 쪽까지 층계참을 받친다.
    yield slab([0,0,0],[0,0,1],5.17,6.04,-157.86,-157.54,45.696,2.16)
    # 아래서 마지막 단까지는 부채꼴을 살린다.
    yield slab([0,0,0],[0,0,1],3.04,5.86,-158.61,-158.12,45.218,2.1)
    for i,(y,h) in enumerate(TURN):
        yield slab([0,0,0],[0,0,1],3.04,5.86,-(159.99 if i else 158.91),-y,h,2.12)
    yield slab([0,0,0],[0,0,1],5.16,5.98,-159.96,-157.84,45.70,2.2)


def details():
    lips = [[LEFT+.08,y+.015,h,RIGHT-.08,y+.015,h,0,1] for y,h in STEPS]
    lips += [[3.13,y+.01,h,5.13,y+.01,h,0,1] for y,h in TURN]
    rails = [[[x,y+.04,h] for y,h in STEPS] for x in (LEFT+.035,RIGHT-.035)]
    return dict(lane='LN097_link',rails=rails,lips=lips)


def apron():
    # 가게 앞 비스듬한 포장과 마지막 부채꼴 단이 만나는 절단면을 아래까지 내린다.
    edge = np.array([[2.38,45.63,-157.83],[3.055,45.56,-158.145],
                     [3.055,45.729,-159.86],[3.055,45.74,-160.0]],dtype='f')
    a,b = edge[:-1],edge[1:]
    foot = edge.copy()
    foot[:,1] = 43.1
    v = np.stack([a,foot[:-1],foot[1:],b],axis=1).reshape(-1,3)
    n = np.cross(b-a,[0,1,0])
    n /= np.linalg.norm(n,axis=1,keepdims=True)
    t = (np.arange(len(a))[:,None]*4+[0,1,2,0,2,3]).reshape(-1,3)
    return 'W_kiso',[.54,.51,.48],v,n.repeat(4,axis=0),v[:,1:],t


def shop_corner(kind, v):
    # 가게 입구 쪽으로 뻗은 옹벽 마구리를 흙담 시작점에 맞춘다.
    if kind not in ('W_kenchi','W_kiso'):
        return v
    out = v.copy()
    if kind=='W_kenchi':
        tip = (abs(v[:,0]-2.406)<.002)&(abs(v[:,2]+160.195)<.002)
        out[tip,0],out[tip,2] = 2.115,-161.01
    else:
        # 돌담 갓의 폭을 좁혀 비탈 바깥으로 뜨지 않게 한다.
        lip = (abs(v[:,0]-2.974)<.002)&(abs(v[:,2]+160.885)<.002)
        out[lip] = [2.61,47.16,-161.47]
        back = (abs(v[:,0]-3.388)<.002)&(abs(v[:,2]+161.817)<.002)
        out[back] = [2.57,47.16,-161.61]
    return out


def ridge_rail(records):
    # LN146의 바다쪽 포장 끝. 현관이 맞은편에 있고 길이 가장 좁은 곳은 폭 1.35 m.
    first,short = [r for r in records if r['lane']=='LN146']
    rail = first['rails'][0]
    rail[:0] = [[6.26,157.92,45.79],[7.14,158.02,45.93],[7.98,158.26,46.21]]
    rail.extend([[13.89,156.34,48.41],[14.86,156.35,48.48],[15.84,156.36,48.45],
                 [16.4,156.26,48.41],[16.95,156.17,48.33],[17.44,155.88,48.16],
                 [17.92,155.59,47.95],[18.14,155.4,47.86]])
    # 네 단의 꺾임은 계단 코의 남쪽 끝을 따라간다.
    rail.extend([lip[:3] for lip in short['lips']])
    rail.extend([[19.65,154.09,47.25],[20.35,153.48,47.07],[21.06,152.87,46.99],
                 [21.77,152.25,47.02],[22.47,151.64,47.12],[23.18,151.03,47.19],
                 [23.88,150.42,47.2],[24.59,149.8,47.18],[25.29,149.19,47.18],[26,148.58,47.24],
                 [26.85,147.74,47.44],[27.54,147.05,47.65],[28.23,146.36,47.85],
                 [28.93,145.68,47.97],[29.62,144.99,48.02]])
    # 능선 끝에서 계단을 내려다보는 쪽. 포장 외곽을 돌아 LN124 안쪽 난간의 마지막 지주에 잇는다.
    stair = next(r for r in records if r['lane']=='LN124')
    rail.extend([[30.31,144.30,48.02],[31.00,143.61,47.82],[31.36,143.11,47.62],
                 [31.76,142.74,47.51],[31.78,142.32,47.33],[31.79,141.91,47.18],[31.84,141.51,47.18],
                 [32.23,141.47,47.18],stair['rails'][0][-1]])
