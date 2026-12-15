"""학교 앞 문구점과 동쪽 골목. 가게 모서리 기준으로 계단·보행면을 맞춘다."""
import numpy as np
from thresholds import slab

A = np.array([285.14,0,-181.28])
R = np.array([4.79,0,10.51])
R /= np.linalg.norm(R)
N = np.cross(R,[0,1,0])


def footing(pos):
    # 부채꼴로 겹치던 여섯 단은 모서리까지 연결되는 밑판으로만 남긴다.
    x,d = np.stack([R,N]) @ (pos-A).T
    old = (x>-4.25)&(x<1.25)&(d>-.78)&(d<2.95)&(pos[:,1]>18.86)&(pos[:,1]<19.81)
    pos[old,1] = 18.86
    # 윗집 문 앞 네 단이 골목 가운데로 튀어나오지 않도록 문 쪽으로 물린다.
    shift_door(pos)


def shift_door(pos):
    door = (pos[:,0]>294.1)&(pos[:,0]<295.4)&(pos[:,2]>-188.27)&(pos[:,2]<-186.9)
    pos[door] += [-.18,0,-.45]


def pads():
    # 옮긴 현관 아래, 예전 첫 단이 차지하던 길바닥을 양옆 포장 높이에 맞춘다.
    front = np.array([.37,0,.92903])
    patch = slab(np.array([294.55,0,-186.91]),front,-.05,.97,-.52,.07,20.75)
    v = patch[2]
    v[:,1] -= .087*(v[:,0]-294.55)
    yield patch
    for i in range(6):
        edge = 2.48-.5*i
        yield slab(A,N,-2.55,.015,edge-.5 if i<5 else -.82,edge,19.025+.155*i,1.8)
    yield slab(A,N,0,11.55,-.05,1.25,19.17,2.)
    for i in range(3):
        yield slab(A,N,.38,3.06,1.25+.35*i,1.6+.35*i,19.02-.15*i,1.1)


def paving(z,mask,x0,y0,scale):
    iy,ix = np.indices((18*scale,13*scale))
    iy += (168-y0)*scale
    ix += (279-x0)*scale
    dx,dz = ix/scale+x0-A[0],-iy/scale-y0-A[2]
    x,d = dx*R[0]+dz*R[2],dx*N[0]+dz*N[2]
    lane = (x>-2.4)&(x<-.14)&(d>-.82)&(d<2.48)
    porch = (x>.12)&(x<11.4)&(d>.32)&(d<1.25)
    stair = (x>.4)&(x<3.04)&(d>=1.25)&(d<2.3)
    for area,level in [(lane,19.025+.155*np.minimum(5,np.floor((2.48-d)/.5))),
                       (porch,np.full_like(x,19.17)),(stair,19.02-.15*np.floor((d-1.25)/.35))]:
        z[iy[area],ix[area]] = level[area]
        mask[iy[area],ix[area]] = False


def seat(name,pos):
    if name not in ('W_ishizumi','T_ground','T_terrace'):
        return pos
    x,d = np.stack([R,N]) @ (pos-A).T
    shelf = (x>-.12)&(x<11.65)&(d>-.12)&(d<2.05)
    if not shelf.any() and name!="W_ishizumi":
        return pos
    v = pos.copy()
    if name=="W_ishizumi":
        shift_door(v)
    v[shelf,1] = np.minimum(v[shelf,1],18.69-.095*x[shelf])
    return v
