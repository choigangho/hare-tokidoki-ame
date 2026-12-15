"""네 길이 겹치는 LN119 정상. 기존 포장과 단을 잘라 내고 공통 층계참으로 잇는다."""
import numpy as np

WEST, EAST = 122.40, 124.90
SOUTH, NORTH = 134.91, 136.64
SIDE = 123.16
# 서쪽 오르막과 북쪽 계단을 한 단에서 만나게 한다.
STEPS = [
    (WEST, EAST, SOUTH, NORTH, 41.56),
    (SIDE, EAST, 135.96, NORTH, 41.75),
    (WEST, EAST, 136.34, NORTH, 41.95),
]


def paving(slab):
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
    # 삼각형 중심으로 버리면 경계 밖까지 구멍이 난다. 교차하는 면만 두 직사각형으로 자른다.
    q = pos[tri]
    hit = ((q[:,:,0].max(1)>WEST)&(q[:,:,0].min(1)<EAST)&
           (q[:,:,2].max(1)>-NORTH)&(q[:,:,2].min(1)<-134.01))
    if not hit.any():
        return pos,normals,uv,tri
    parts = [list(row) for row in np.concatenate((q[hit],normals[tri[hit]],uv[tri[hit]]),axis=2).astype(float)]
    # 서쪽 비탈의 끝은 아랫계단 위로 튀어나와 도로 쪽만 더 넓게 걷는다.
    wing = SIDE if kind=='R_conc_stair' else 123.58
    for right,low in [(EAST,SOUTH),(wing,134.01)]:
        planes = [(0,WEST,1),(0,right,-1),(2,-NORTH,1),(2,-low,-1)]
        parts = [piece for poly in parts for piece in _outside(poly,planes)]
    faces = np.array([[p[0],p[i-1],p[i]] for p in parts for i in range(2,len(p))],dtype='f')
    if not len(faces):
        return pos,normals,uv,tri[~hit]
    a,b,c = faces[:,:,:3].transpose(1,0,2)
    data = faces[np.linalg.norm(np.cross(b-a,c-a),axis=1)>1e-7].reshape(-1,8)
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
    rail = np.vstack((rail,[122.99,134.20,41.79]))
    lips = [[SIDE+.04,SOUTH,41.56,EAST-.04,SOUTH,41.56,0,1],
            [SIDE+.04,135.96,41.75,EAST-.04,135.96,41.75,0,1],
            [WEST+.04,136.34,41.95,EAST-.04,136.34,41.95,0,1]]
    return dict(lane='LN071',rails=[rail.round(4).tolist()],lips=lips,route=pts[:,:2].tolist())
