"""큰길 선로 쪽 보도. N253·N268·N264·N226 사진에서는 연석부터 담까지 한 높이의 포장이다.
지도 지형은 도로에서 8 m 떨어진 곳부터 40 cm쯤 솟아 있어 철망 앞까지 도로 높이로 낮춘다."""
import json
from functools import lru_cache
import numpy as np

START = (242.28,79.08)
WEST,EAST = (199.83,45.39),(294.82,114.11)
# Avenue.gd의 중심선 번호. 양 끝 세 칸에서 원래 높이로 돌아간다.
# N293·N282·N283에서 보도는 벤치 서쪽으로도 철망까지 평평하게 이어진다(서쪽 끝은 x 221쯤).
FROM,TO = 27.,112.
# 나무를 뿌릴 때 쓰는 땅은 예전 범위 그대로 둔다. 땅 넓이가 바뀌면 마을 전체 나무 자리가 밀린다.
SCATTER_FROM = 43.


@lru_cache
def centre(path):
    near = lambda p,q: np.hypot(p[0]-q[0],p[1]-q[1])<.1
    west = east = None
    for road in json.loads(path.read_text())['roads']:
        pts = road['pts']
        if pts and near(pts[0],START):
            if near(pts[-1],WEST): west = pts
            if near(pts[-1],EAST): east = pts
    if west is None or east is None:
        raise ValueError('큰길 중심선 변경. 선로 쪽 보도 위치 확인 필요')
    return np.array([p[:3] for p in west[::-1]+east[1:]],float)


def local(path,pos):
    line = centre(path)
    q = np.stack([pos[:,0],-pos[:,2]],1).astype(float)
    best = np.full(len(q),np.inf); index,out,level = np.zeros((3,len(q)))
    for i in range(int(FROM)-6,min(int(TO)+6,len(line)-1)):
        a = line[i,:2]; u = line[i+1,:2]-a; size = np.linalg.norm(u); u /= size
        t = np.clip((q-a)@u,0,size); r = q-a-t[:,None]*u; d = np.hypot(*r.T); hit = d<best
        best[hit] = d[hit]; index[hit] = i+t[hit]/size; out[hit] = (r@np.array((-u[1],u[0])))[hit]
        level[hit] = line[i,2]+(line[i+1,2]-line[i,2])*t[hit]/size
    return index,out,level


def grade(path,name,pos,scatter=False):
    first = SCATTER_FROM if scatter else FROM
    if name not in ('T_ground','W_ishizumi') or not len(pos):
        return pos
    hit = np.flatnonzero((pos[:,0]>(225 if scatter else 214))&(pos[:,0]<300)&(pos[:,2]<(-64 if scatter else -58))&(pos[:,2]>-130)&(pos[:,1]<5.5))
    if not len(hit):
        return pos
    index,out,level = local(path,pos[hit])
    rise = pos[hit,1]-level
    # 자갈을 받치는 옹벽은 아랫단만 함께 내린다. 윗면은 .75 m 높이다.
    use = (index>first)&(index<TO)&(out>6.6)&(out<10.6)&(rise>-.02)&(rise<.56)
    if not use.any():
        return pos
    ease = np.clip(np.minimum(index-first,TO-index)/3,0,1)
    pos = pos.copy()
    target = level-(.02 if name=='T_ground' else .12)
    pos[hit[use],1] = (pos[hit,1]+(target-pos[hit,1])*ease)[use]
    return pos


def clear_plants(path,plants):
    """벤치 서쪽 새 포장 자리에 심긴 풀을 뺀다."""
    if not plants:
        return plants
    index,out,_ = local(path,np.array([p[1:4] for p in plants],float))
    keep = ~((index>FROM+.5)&(index<47)&(out>4.2)&(out<10.75))
    return [p for p,k in zip(plants,keep) if k]


# 골함석 3층집(B2491)의 도로 쪽 벽. N268 사진에서 포장이 벽까지 평평하다.
TOWER = np.array([(255.4,73.82),(253.88,77.61)])


def tower_foot(name,pos):
    if name not in ('T_ground','T_terrace','R_asphalt') or not len(pos):
        return pos
    a,b = TOWER; u = b-a; size = np.linalg.norm(u); u /= size
    r = np.stack([pos[:,0],-pos[:,2]],1)-a
    t = r@u; far = np.abs(r@np.array((-u[1],u[0])))
    level = 3.10+.10*np.clip(t/size,0,1)
    use = (t>-.8)&(t<size+.8)&(far<1.6)&(pos[:,1]>level-.02)&(pos[:,1]<level+.7)
    if name=='R_asphalt':
        # 벽 밑으로 처지는 포장 가장자리는 벽 앞 높이까지 올린다.
        use = (t>-.8)&(t<size+.8)&(far<1.6)&(pos[:,1]<level-.02)&(pos[:,1]>level-.8)
    if use.any():
        pos = pos.copy()
        pos[use,1] = level[use]-(0 if name=='R_asphalt' else .03)
    return pos
