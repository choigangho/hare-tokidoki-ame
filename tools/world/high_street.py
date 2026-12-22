"""N290 둘레 상점가. HighStreet.gd가 새로 두른 벽에서 튀어나오는 옛 차양·간판·빨래걸이만 걷어낸다."""
import numpy as np

# 밖에서 보아 왼쪽 끝, 오른쪽 끝(게임 지도 동·북), 걷어낼 구간, 높이
WALLS = [
    ((273.18,71.30),(265.82,68.28),(-.1,8.06),(2.9,8.3)),
    ((292.34,79.35),(273.43,71.42),(15.85,20.55),(3.3,8.3)),
    ((269.64,79.85),(273.69,81.74),(-.1,4.55),(3.9,9.4)),
    ((268.28,80.45),(269.64,79.85),(-.05,1.55),(3.9,9.4)),
    ((274.06,81.74),(279.34,83.88),(-.1,5.8),(3.9,9.4)),
    ((262.65,76.84),(263.73,79.67),(-.1,3.1),(3.4,8.6)),
    ((259.33,75.45),(262.65,76.84),(-.1,3.7),(3.4,8.6)),
    ((262.87,67.14),(255.99,64.37),(-.3,7.75),(3.15,9.6)),
]
# 골함석 3층집으로 높인 창고의 옛 박공지붕
SHED = [(259.08,75.33),(255.4,73.82),(253.88,77.61),(256.94,80.22)]


def open_shed(pos,triangles):
    if not len(triangles):
        return triangles
    p = pos[triangles]
    inside = np.ones(len(p),bool)
    for a,b in zip(SHED,SHED[1:]+SHED[:1]):
        a = np.array(a); u = np.array(b)-a; u /= np.linalg.norm(u)
        out = np.array([-u[1],u[0]])
        d = (np.stack([p[:,:,0],-p[:,:,2]],axis=2)-a)@out
        inside &= (d<.95).all(1)
    return triangles[~(inside&(p[:,:,1]>5.85).all(1)&(p[:,:,1]<9.).all(1))]


def clear(name,pos,triangles):
    if name.startswith(('H_wall','H_roof','H_found')) or not len(triangles):
        return triangles
    p = pos[triangles]
    drop = np.zeros(len(triangles),bool)
    for a,b,(lo,hi),(low,top) in WALLS:
        a = np.array(a); u = np.array(b)-a; u /= np.linalg.norm(u)
        out = np.array([u[1],-u[0]])
        q = np.stack([p[:,:,0],-p[:,:,2]],axis=2)-a
        x,d,y = q@u,q@out,p[:,:,1]
        drop |= ((x>lo)&(x<hi)&(d>-.02)&(d<1.35)&(y>low)&(y<top)).all(1)
    return triangles[~drop]
