"""LN119와 LN136 정상. 기존 포장과 단을 잘라 내고 공통 층계참으로 잇는다."""
import numpy as np
import west_view
import west_lane
import north_ridge
import roof_lane
import ridge_forks
import descent

WEST, EAST = 122.40, 124.90
SOUTH, NORTH = 134.91, 136.64
SIDE = 123.16
# 서쪽 오르막과 북쪽 계단을 한 단에서 만나게 한다.
STEPS = [
    (WEST, EAST, SOUTH, NORTH, 41.56),
    (SIDE, EAST, 135.96, NORTH, 41.75),
    (WEST, EAST, 136.34, NORTH, 41.95),
]


# LN136·071·092. 마지막 부채꼴 단 위에서 동서 골목 높이까지 세 단으로 잇는다.
TURN = [(125.79,44.285),(126.10,44.45),(126.41,44.615)]


def inn_wall(pos, tri):
    # B2346 옆 막돌담을 가로질러 계단 한가운데까지 뻗은 마름돌 끝막이 한 장.
    # 뒤쪽의 연속된 막돌담과 그 덮개는 그대로 둔다. 렌더와 보행용 벽을 함께 고친다.
    x,h,z = pos.T
    end = (np.abs(x-117.1484)<.002)&(np.abs(z+110.01934)<.002)
    joint = (np.abs(x-118.14)<.002)&(np.abs(z+109.89)<.002)
    panel = (end|joint)&(h>34.78)&(h<36.61)
    return tri[~(panel[tri].all(1)&end[tri].any(1)&joint[tri].any(1))]


# LN136 아래의 돌담 모퉁이. 도로와 나란히 방향을 바꿔 2 m 아래로 내려간다.
BASE = np.array([129.88,0,-97.09])
FWD = np.array([.82,0,-.572])
FWD /= np.linalg.norm(FWD)
SIDEWAYS = np.cross([0,1,0],FWD)
RUN = .247
DROP = .185
LEVEL = 28.94
START = -.025
COUNT = 10


def at(d,s,h):
    return ((BASE+d*FWD+s*SIDEWAYS)[[0,2,1]]*[1,-1,1]+[0,0,h]).round(4).tolist()


def foot():
    path = [at(-.59,1.73,LEVEL)]
    rail = [at(-1.215,1.25,LEVEL),at(START,1.25,LEVEL)]
    inner = []
    lips = []
    for i in range(COUNT):
        d = START+RUN*(i+1)
        h = LEVEL-(i+1)*DROP
        path.append(at(d-RUN*.5,1.73,h))
        rail.append(at(d,1.25,h))
        inner.append(at(d,2.21,h))
        lips.append(at(d,1.24,h)+at(d,2.21,h)+[-FWD[0],FWD[2]])
    path.extend([at(2.62,1.69,26.88),at(2.77,.54,26.87)])
    return path,rail,inner,lips


def clear_foot(mask,x0,y0,scale):
    # 돌담의 윗면을 덮은 층계참에서만 이전 벽의 통행 금지를 해제한다.
    iy,ix = np.indices((4*scale,4*scale))
    iy += (96-y0)*scale
    ix += (126-x0)*scale
    x,y = ix/scale+x0-BASE[0],iy/scale+y0+BASE[2]
    d = x*FWD[0]-y*FWD[2]
    s = x*SIDEWAYS[0]-y*SIDEWAYS[2]
    hit = (d> -1.16)&(d<.32)&(s>1.2)&(s<2.26)
    mask[iy[hit],ix[hit]] = False


# LN013 마지막 단(47.06)에서 LN092와 합류한 뒤 LN047로 오른다.
# 아래 골목에서는 층계참의 서쪽 면을 밟고, 동쪽 길에서는 그대로 진입한다.
FORK = [(125.13,47.235),(126.35,47.41),(126.62,47.60),(127.02,47.77)]
FORK_TREAD = 82.56,46.91
FORK_LEFT, FORK_RIGHT = 82.96,85.38


# LN012 돌담길에서 LN111의 높이까지 올라 LN064 쪽으로 직각으로 꺾인다.
# 각 단의 앞선과 높이를 난간과 디딤판이 함께 쓴다.
LOWER = [(round(60.36-.28*i,3),round(44.64+.168*i,3)) for i in range(6)]
UPPER = [(round(134.63+.335*i,3),round(45.48+1.06*(i+1)/6,3)) for i in range(6)]
CLIFF, WALL = 132.65, 134.74
INNER, OUTER = 56.94, 60.39
CORNER = LOWER[-2][0]-.04
# LN124의 마지막 기둥부터 LN012로 돌아가는 해안 쪽 포장 가장자리.
COAST_LINK = [[47.48,134.38,45.39],[48.63,134.13,45.37],[49.83,133.91,45.39],
              [51.07,133.72,45.32],[52.33,133.55,45.20],[53.55,133.42,45.22],
              [54.77,133.32,45.38],[55.94,133.17,45.55],[56.83,132.99,45.55]]


def stone_turn():
    lips = [[x-.014,CLIFF+.04,h,x-.014,UPPER[0][0]-.04,h,-1,0] for x,h in LOWER]
    lips += [[INNER+.04,y+.014,h,CORNER-.055,y+.014,h,0,1] for y,h in UPPER]
    coast = [[x-.04,CLIFF+.12,h] for x,h in LOWER]+[[58.09,CLIFF+.12,45.48],[57.08,CLIFF+.12,45.48]]
    coast.extend(reversed(COAST_LINK))
    # 두 계단의 안쪽 손잡이는 같은 모서리에서 한 번만 꺾는다.
    rail = [[INNER+.13,y+.04,h] for y,h in UPPER]
    outside = [[x-.04,UPPER[0][0]-.09,h] for x,h in LOWER[:-1]]
    # 안쪽에서는 두 계단의 코가 한 점에 모인다. 손잡이의 높이차를 굽이 앞뒤로 나눈다.
    outside[-1] = [CORNER+.08,UPPER[0][0]-.12,45.36]
    outside.append([CORNER,UPPER[0][0]+.153,45.60])
    outside.extend([[CORNER,y+.04,h] for y,h in UPPER[1:]])
    return dict(lane='LN012',rails=[coast,rail,outside],lips=lips)


def corner_cap(slab):
    # 집 앞 돌담이 윗계단으로 튀어나오던 부분은 담과 같은 높이의 받침으로 덮는다.
    return slab([0,0,0],[0,0,1],CORNER+.135,OUTER,-136.33,-134.747,46.418,2.35)


def paving(slab):
    yield from west_view.paving(slab)
    yield from west_lane.paving(slab)
    yield from north_ridge.junction(slab)
    yield from roof_lane.paving(slab)
    yield from descent.bend(slab)
    yield from ridge_forks.paving(slab)
    for i,(x,h) in enumerate(LOWER):
        left = LOWER[i+1][0]-.04 if i+1<len(LOWER) else INNER
        yield slab([0,0,0],[0,0,1],left,x,-WALL,-CLIFF,h,2.45)
    for i,(y,h) in enumerate(UPPER):
        end = UPPER[i+1][0]+.04 if i+1<len(UPPER) else 137.16
        yield slab([0,0,0],[0,0,1],INNER,OUTER,-end,-y,h,3.20)
    # 포장 끝과 층계참 사이 5 cm 낙차를 짧은 경사면으로 잇는다.
    name,color,v,n,uv,t = slab([0,0,0],[0,0,1],INNER-.035,INNER+.34,-UPPER[0][0]-.01,-CLIFF,LOWER[-1][1],.65)
    slope = .052/.34
    v[:,1] += (INNER+.34-v[:,0])*slope
    n[:,0] += n[:,1]*slope
    n /= np.linalg.norm(n,axis=1,keepdims=True)
    yield name,color,v,n,uv,t
    # 집 앞 통로 밑은 돌담이 시작되는 지점까지 막는다.
    yield slab([0,0,0],[0,0,1],60.29,60.96,-135.72,-134.69,46.33,3.1)
    # LN013의 대각선 단 끝에서 바로 층계참으로 꺾으면 한 단을 건너뛰던 곳.
    # 기존 46.899 m 단 위에 1 cm 물려 폭 40 cm를 확보한다.
    left,level = FORK_TREAD
    yield slab([0,0,0],[0,0,1],left,FORK_LEFT+.06,-126.47,-FORK[0][0],level,1.8)
    yield slab([0,0,0],[0,0,1],82.96,83.59,-126.50,-125.13,47.075,1.8)
    for i,(y,z) in enumerate(FORK):
        end = FORK[i+1][0]+.11 if i+1<len(FORK) else 128.04
        yield slab([0,0,0],[0,0,1],FORK_LEFT if i else 83.50,FORK_RIGHT,-end,-y,z,2.1)
    # 다음 단의 바깥 날개 밑은 아래 골목에서 바로 보인다.
    yield slab([0,0,0],[0,0,1],82.15,83.04,-128.19,-127.72,47.72,2.4)
    # 아래쪽 개방면은 경사 옆벽 하나로 덮고, 위쪽으로 난간 기초가 이어진다.
    name,color,v,n,uv,t = slab(BASE,FWD,1.115,1.245,START-.02,START+RUN*COUNT,LEVEL+.09,2.47)
    d = (v-BASE)@FWD-START
    v[:,1] -= d*DROP/RUN
    n += n[:,1:2]*FWD*(DROP/RUN)
    n /= np.linalg.norm(n,axis=1,keepdims=True)
    yield name,color,v,n,uv,t
    yield slab(BASE,FWD,1.115,2.30,-1.31,START,LEVEL,2.24)
    for i in range(COUNT):
        yield slab(BASE,FWD,1.15,2.30,START+i*RUN-.022,START+(i+1)*RUN,LEVEL-(i+1)*DROP,2.25)
    # 서쪽 네 단 아래의 옛 기초와 긴 계단 사이의 높이차를 막는다.
    yield slab([0,0,0],[0,0,1],101.86,102.71,-125.24,-124.29,44.84,2.8)
    yield slab([0,0,0],[0,0,1],102.21,103.04,-127.18,-124.56,44.889,2.45)
    yield slab([0,0,0],[0,0,1],103.36,105.26,-126.9,-125.78,44.265,2.45)
    yield slab([0,0,0],[0,0,1],102.96,105.20,-126.85,-125.51,44.108,2.)
    for y,h in TURN:
        yield slab([0,0,0],[0,0,1],103.13,105.19,-126.82,-y,h,2.)
    yield slab([0,0,0],[0,0,1],102.98,103.39,-127.13,-125.22,44.77,2.)

    # 서쪽 포장 끝은 41.89 m. 층계참 쪽으로 흘러내리는 비탈을 유지한다.
    name,color,v,n,uv,t = slab([0,0,0],[0,0,1],WEST-.04,SIDE,-136.35,-133.99,41.75,1.9)
    slope = .15/(SIDE-WEST)
    v[:,1] += (SIDE-v[:,0])*slope
    n[:,0] += n[:,1]*slope
    n /= np.linalg.norm(n,axis=1,keepdims=True)
    yield name,color,v,n,uv,t
    # 옆길의 절단면 아래가 보이지 않도록 받친다.
    yield slab([0,0,0],[0,0,1],WEST-.1,EAST+.055,-NORTH-.15,-134.81,41.34,1.6)
    yield slab([0,0,0],[0,0,1],123.09,123.61,-134.95,-134.64,41.36,1.6)
    for left,right,low,high,z in STEPS:
        yield slab([0,0,0],[0,0,1],left-.014,right+.014,-high-.014,-low-.014,z,z-39.85)


def _outside(poly, planes):
    # 절단면에서 위치와 법선, 무늬 좌표를 같은 비율로 보간한다.
    for axis, limit, sign in planes:
        inside, outside = [], []
        if not poly:
            break
        a = poly[-1]
        da = (a[axis]-limit)*sign
        for b in poly:
            db = (b[axis]-limit)*sign
            if da*db<0:
                cross = a+(b-a)*(da/(da-db))
                inside.append(cross)
                outside.append(cross)
            if db>=0:
                inside.append(b)
            if db<=0:
                outside.append(b)
            a,da = b,db
        if len(outside)>=3:
            yield outside
        poly = inside


def cut(kind,pos,normals,uv,tri):
    # 서쪽 비탈의 끝은 아랫계단 위로 튀어나와 도로 쪽만 더 넓게 걷는다.
    pos,normals,uv,tri = ridge_forks.cut(kind,pos,normals,uv,tri,_cut_boxes)
    wing = SIDE if kind=='R_conc_stair' else 123.58
    boxes = [(WEST,EAST,SOUTH,NORTH),(WEST,wing,134.01,NORTH),
             (103.01,105.04,125.78,126.76),(103.01,103.39,125.44,126.98)]
    if kind=='R_roji':
        boxes.extend([(215.31,217.77,234.21,236.08),(217.76,219.13,233.62,236.18),(219.12,219.95,233.90,236.19),
                      (217.32,218.78,236.07,237.19),(218.78,219.6,236.15,236.88)])
        boxes.append((3.06,5.85,157.77,159.94))
        boxes.append((27.65,29.28,134.85,136.18))
        boxes.extend(west_view.CUT)
        boxes.append((INNER+.002,LOWER[0][0]-.04,CLIFF+.02,136.71))
        boxes.append((102.94,105.18,125.14,126.80))
    else:
        boxes.append((27.9,34.5,134.85,141.9))
        boxes.append((56.9,60.36,134.30,137.19))
        # LN013의 마지막 두 단을 살리고 공중으로 뻗은 윗계단 날개만 정리한다.
        q = pos[tri]
        wing = (q[:,:,1].max(1)>47.4)&(q[:,:,0].min(1)<FORK_LEFT)&(q[:,:,0].max(1)>81.9)
        wing &= (q[:,:,2].max(1)>-127.73)&(q[:,:,2].min(1)<-126.55)
        pos,normals,uv,cut = _cut_boxes(pos,normals,uv,tri[wing],[(81.9,FORK_LEFT,126.55,127.73)])
        tri = np.vstack((tri[~wing],cut))
        # LN092의 기초와 LN136 윗단이 겹친다. 낮은 계단은 그대로 둔다.
        q = pos[tri]
        upper = (q[:,:,1].min(1)>44.2)&(q[:,:,0].min(1)<103.65)&(q[:,:,0].max(1)>102.99)
        upper &= (q[:,:,2].max(1)>-127.15)&(q[:,:,2].min(1)<-124.6)
        pos,normals,uv,cut = _cut_boxes(pos,normals,uv,tri[upper],[(103.,103.65,124.67,127.14)])
        tri = np.vstack((tri[~upper],cut))
    pos,normals,uv,tri = _cut_boxes(pos,normals,uv,tri,boxes)
    if kind=='R_roji':
        return west_view.meet_landing(pos,normals,uv,tri)
    return pos,normals,uv,tri


def _cut_boxes(pos,normals,uv,tri,boxes):
    # 삼각형 중심으로 버리면 경계 밖까지 구멍이 난다. 교차하는 면만 자른다.
    q = pos[tri]
    x0,x1 = q[:,:,0].min(1),q[:,:,0].max(1)
    y0,y1 = -q[:,:,2].max(1),-q[:,:,2].min(1)
    hit = np.zeros(len(q),bool)
    for left,right,low,high in boxes:
        hit |= (x1>left)&(x0<right)&(y1>low)&(y0<high)
    if not hit.any():
        return pos,normals,uv,tri
    parts = [list(row) for row in np.concatenate((q[hit],normals[tri[hit]],uv[tri[hit]]),axis=2).astype(float)]
    for left,right,low,high in boxes:
        planes = [(0,left,1),(0,right,-1),(2,-high,1),(2,-low,-1)]
        parts = [piece for poly in parts for piece in _outside(poly,planes)]
    faces = np.array([[p[0],p[i-1],p[i]] for p in parts for i in range(2,len(p))],dtype='f')
    if not len(faces):
        return pos,normals,uv,tri[~hit]
    a,b,c = faces[:,:,:3].transpose(1,0,2)
    data = faces[np.linalg.norm(np.cross(b-a,c-a),axis=1)>1e-7].reshape(-1,6+uv.shape[1])
    indices = np.arange(len(pos),len(pos)+len(data),dtype=tri.dtype).reshape(-1,3)
    return (np.vstack((pos,data[:,:3])), np.vstack((normals,data[:,3:6])),
            np.vstack((uv,data[:,6:])), np.vstack((tri[~hit],indices)))


def ridge(lane):
    # LN071의 바다 쪽 가장자리. 고갯마루로 갈수록 길이 넓어지는 만큼 바깥으로 벌린다.
    pts = np.array(lane['pts'])
    axis = np.gradient(pts[:,:2],axis=0)
    side = axis[:,::-1]*[1,-1]
    side /= np.linalg.norm(side,axis=1)[:,None]
    rail = pts[4:-2].copy()
    widths = np.interp(rail[:,0],[103,110,117,120,122,123],[.61,.61,.63,.75,1.02,1.13])
    rail[:,:2] += side[4:-2]*widths[:,None]
    rail = np.vstack(([105.06,125.69,44.12],[105.07,126.12,44.45],
                      [105.09,126.58,44.615],rail,[122.99,134.20,41.79]))
    lips = [[SIDE+.04,SOUTH,41.56,EAST-.04,SOUTH,41.56,0,1],
            [SIDE+.04,135.96,41.75,EAST-.04,135.96,41.75,0,1],
            [WEST+.04,136.34,41.95,EAST-.04,136.34,41.95,0,1]]
    lips.extend([[103.43,y+.014,h,105.15,y+.014,h,0,1] for y,h in TURN])
    return dict(lane='LN071',rails=[rail.round(4).tolist()],lips=lips,route=pts[:,:2].tolist())
