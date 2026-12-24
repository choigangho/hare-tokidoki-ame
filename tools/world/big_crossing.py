"""서부 큰 건널목. 새 선로와 건널판(game/world/railway/Crossing.gd)이 대신하는 옛 연석을 빼고 도상을 낮춘다."""
import numpy as np


def local(v):
    """건널목 틀. s 는 아래쪽 선로를 따라 동북쪽, d 는 산 쪽."""
    x, y = v[:,0]-192.35, -v[:,2]-56.16
    return x*.8165+y*.5774, -x*.5774+y*.8165


def trim(groups):
    for (i,j,kind), parts in groups.items():
        if kind not in ('Wall','Masonry','Ballast','Paving'):
            continue
        for k,(v,loc) in enumerate(parts):
            s, d = local(v)
            if kind=='Ballast':
                # 옛 도상 윗면이 새 자갈을 뚫고 올라오지 않게 한다. 양 끝은 이웃 선로 높이로 돌아간다.
                edge = np.minimum.reduce([(s+46.)/3.,(44.-s)/3.,(d+4.5)/.5,(10.5-d)/.5])
                fall = .40*np.clip(edge,0.,1.)
                if fall.any():
                    v = v.copy()
                    v[:,1] -= fall
                    parts[k] = (v,loc)
                continue
            if kind=='Paving':
                # 새 건널판 위로 비치던 옛 콘크리트 판을 빼고, 그 밑의 차도(UV.y -512)를 건널판 높이까지 올린다.
                box = (s>-5.2)&(s<4.6)&(d>-1.9)&(d<8.5)&(v[:,1]>2.9)&(v[:,1]<3.95)
                road = v[:,7]<-500.
                if (box&~road).any():
                    tri = np.asarray(loc).reshape(-1,3)
                    loc = tri[~(box&~road)[tri].all(1)].ravel()
                deck = 3.733+.0051*s-.05*np.clip((d-7.9)/1.6,0.,1.)
                lift = np.where(road&(v[:,4]>.6)&(s>-5.2)&(s<4.6)&(d>-1.9)&(d<9.5),np.maximum(deck-v[:,1],0.),0.)
                v = v.copy()
                v[:,1] += lift
                parts[k] = (v,loc)
                continue
            near = (s>-6.4)&(s<5.9)&(d>-3.2)&(d<-.8)&(v[:,1]>2.9)&(v[:,1]<3.95)
            if near.any():
                tri = np.asarray(loc).reshape(-1,3)
                parts[k] = (v,tri[~near[tri].all(1)].ravel())
