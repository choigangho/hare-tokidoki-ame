"""깊은 차양 밑의 여름 대나무 발. 유리와 같은 묶음에서 그린다."""
import numpy as np
from scipy.spatial import cKDTree
from shapely import contains_xy
from entries import emit
from gate_lane import CREAM


def hang(groups,parts):
    hoods = []
    windows = []
    for name,_,p,n,_,t in parts:
        if name not in ('H_canopy','H_glass'):
            continue
        q = p[t.reshape(-1,6)]
        width = np.linalg.norm(q[:,1]-q[:,0],axis=1)
        height = q[:,2,1]-q[:,0,1]
        if name=='H_canopy':
            mask = (abs(width-1.95)<.01)&(abs(height-.05)<.01)
            hoods.extend((q[mask,0]+q[mask,1])*.5)
        else:
            mask = (abs(width-1.65)<.01)&(abs(height-1.1)<.01)
            windows.extend(zip(q[mask].mean(1),n[t[::2,0]][mask]))
    if not hoods:
        return
    tree = cKDTree(hoods)
    up = np.array([0.,1.,0.])
    count = 0
    for center,front in windows:
        # 새로 지은 집의 옛 창에는 달지 않는다.
        if contains_xy(CREAM,center[0],-center[2]):
            continue
        # 유리는 벽에서 12 mm, 차양 끝은 35 cm. 좁은 길에 맞춰 줄어든 차양은 제외한다.
        if tree.query(center+front*.338+up*.70)[0]>.01:
            continue
        rng = np.random.default_rng(int(np.rint(center*100)@[31,103,59])%2**32)
        if rng.random()>.21 and not any(np.linalg.norm(center-p)<.05 for p in
                ([246.07,4.9,-60.4],[161.73,5.45,-76.23],[154.55,5.45,-61.97])):
            continue
        count += 1
        basis = np.stack([np.cross(up,front),up,front])
        key = np.floor(center[[0,2]]/48).astype(int)
        hardware = []
        tint = rng.random()
        for side in (-1,1):
            x = side*.433
            drop = rng.uniform(.52,1.22)
            y = .683-drop
            # UV.x의 2~3 구간은 발. 두 장 사이로 창틀이 드러난다.
            xyz = np.array([[x-.422,y,.218],[x+.422,y,.218],[x+.422,.683,.211],[x-.422,.683,.211]])
            uv = [[2,0],[3,0],[3,1],[2,1]]
            v = np.column_stack([xyz@basis+center,np.tile(front,(4,1)),uv,np.tile([tint,.844/6,drop/4],(4,1))])
            groups[(*key,'Window')].append((v.astype('f'),np.array([0,1,2,0,2,3])))
            hardware.extend([([x,.683,.211],[.858,.04,.032],[.13,.077,.038]),
                             ([x,y,.218],[.858,.052,.053],[.29,.17,.082])])
            for dx in (-.29,.29):
                hardware.append(([x+dx,y,.22],[.019,.059,.059],[.058,.039,.026]))
        emit(groups,center,basis,hardware)
    print(f'[town12] 대나무 발을 단 창 {count}곳')
