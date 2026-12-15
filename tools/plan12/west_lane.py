"""LN097의 아랫길과 LN146으로 꺾이는 윗길을 연결한다."""
import numpy as np

LEFT, RIGHT = 4.65, 6.34
FOOT = 119.49
RUN = .31
STEPS = [(FOOT+i*RUN,29.05+(i+1)*2.64/15) for i in range(15)]
END = FOOT+RUN*len(STEPS)
TURN = [(158.51,45.39),(158.87,45.57)]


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
