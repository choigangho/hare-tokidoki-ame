"""학교 앞 갈색 널벽 집(옛 문구점 자리)과 동쪽 골목. 집 모서리 기준으로 계단·보행면을 맞춘다."""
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
    # 골목 어귀의 여섯 단은 길을 완만하게 고르며 없앴다(shrine_lane.py).
    # 현관 앞은 축대를 파고 네 단으로 오른다. 나머지 축대에는 오르지 못한다.
    yield slab(A,N,0,4.2,-.05,1.25,19.17,2.)
    yield slab(A,N,4.2,6.6,-.05,.55,19.17,2.)
    yield slab(A,N,6.6,11.55,-.05,1.25,19.17,2.)
    for i in range(4):
        yield slab(A,N,4.2,6.6,.55+.35*i,.9+.35*i,18.975-.195*i,1.3)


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
