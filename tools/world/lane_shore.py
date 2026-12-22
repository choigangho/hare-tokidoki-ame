"""뒷골목 남쪽 끝(N328·N337). 서쪽 두 집 앞의 옛 돌턱을 낮추고 벽 밑까지 걷게 한다."""
import numpy as np

# 벽의 왼쪽 끝, 오른쪽 끝(골목에서 볼 때), 정리할 구간, 걷는 구간
ROWS = [
    ((269.6,39.3),(268.4,44.6),(-.25,5.55),(-.25,5.5)),
    ((271.9,31.4),(270.2,39.0),(.35,8.0),(1.2,8.0)),
]
# 골목 가운데의 기존 발 높이
LEVEL = ([31.,35.,39.5,45.],[2.24,2.32,2.37,2.42])


def local(a,b,x,y):
    a = np.array(a); u = np.array(b)-a; u = u/np.linalg.norm(u)
    q = np.stack([x,y],axis=-1)-a
    return q@u,q@np.array((u[1],-u[0]))


def lower(name,pos):
    if name not in ('T_terrace','T_ground','W_ishizumi') or not len(pos):
        return pos
    hit = np.zeros(len(pos),bool)
    for a,b,(lo,hi),_ in ROWS:
        s,d = local(a,b,pos[:,0],-pos[:,2])
        hit |= (s>lo)&(s<hi)&(d>-.7)&(d<1.1)&(pos[:,1]>2.2)&(pos[:,1]<3.6)
    if hit.any():
        pos = pos.copy(); pos[hit,1] = 2.18
    return pos


def trim(name,pos,triangles):
    # 책방 기초에 붙어 있던 옛 계단
    if name in ('H_sf_sign','H_sf_stripe') and len(triangles):
        # 남쪽 옆면 모서리에 남는 차양 끝
        a,b,_,_ = ROWS[0]
        c = pos[triangles].mean(axis=1)
        s,d = local(a,b,c[:,0],-c[:,2])
        end = (s>-1.)&(s<5.6)&(d>-.3)&(d<1.8)&(c[:,1]>5.)
        return triangles[~end]
    if name!='H_found' or not len(triangles):
        return triangles
    a,b,(lo,hi),_ = ROWS[0]
    p = pos[triangles]
    s,d = local(a,b,p[:,:,0],-p[:,:,2])
    old = (s>lo)&(s<hi)&(d>-.04)&(d<2.)&(p[:,:,1]<3.6)
    return triangles[~(old.all(1)&(d.max(1)>.06))]


def paving(z,mask,x0,y0,scale):
    left,low = 266,30
    iy,ix = np.indices((16*scale,10*scale))
    iy += (low-y0)*scale; ix += (left-x0)*scale
    x,y = ix/scale+x0,iy/scale+y0
    # 낮은 천막 밑으로는 눈이 천을 뚫으므로 걷지 않는다.
    for (a,b,_,(lo,hi)),near in zip(ROWS,(.95,.24)):
        s,d = local(a,b,x,y)
        area = (s>lo)&(s<hi)&(d>near)&(d<1.35)
        z[iy[area],ix[area]] = np.interp(y[area],*LEVEL)
        mask[iy[area],ix[area]] = False
