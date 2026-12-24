"""굽은 포장의 윗면과 측면, 같은 자리에 있는 축대의 윗점을 함께 보정한다."""
import numpy as np

# 목욕탕 화분 앞, 판화 공방 위. 중심 좌표, 높이, 두 방향 기울기, 바깥 반경.
TURNS = [(199.17,118.30,17.60,-.315,.26,2.13),
         (144.04,102.87,24.29,-.473,.023,2.13)]


def dye_footing(v):
    # B2356 모서리. 옹벽에서 1 m씩 뻗어 아래층 창문을 막던 갓돌을 길 가장자리로 물린다.
    # 끝막이와 덮개가 같은 변을 공유하도록 위아래 꼭짓점을 같은 선에 맞춘다.
    x,h,z = v.T
    ids = np.flatnonzero((x>137.)&(x<139.08)&(z<-99.4)&(z>-101.32)&(h>=21.2)&(h<26.5))
    if not len(ids):
        return v
    rim = np.interp(x[ids], [137.01,137.45,138.11,138.58,139.08],
                           [100.31,100.58,101.04,101.29,101.29])
    moved = v.copy()
    # 바깥쪽에만 남은 거리의 9%를 둬 삼각형이 한 줄로 접히지 않게 한다.
    moved[ids,2] -= .91*np.maximum(z[ids]+rim,0.)
    return moved


def bath_footing(v):
    # 구도로에 붙어 있던 축대의 모서리가 새 화분 받침을 뚫지 않게 한다.
    x,h,z = v.T
    hit = (abs(x-199.11)<.01)&(abs(z+118.30)<.01)&(abs(h-17.98)<.01)
    if hit.any():
        v = v.copy()
        cx,cy,level,sx,sy,_ = TURNS[0]
        v[hit,1] = level+sx*(x[hit]-cx)+sy*(-z[hit]-cy)-.035
    return v


def turns(v,n,t,wall):
    for cx,cy,level,sx,sy,radius in TURNS:
        x,h,z = v.T
        ids = np.flatnonzero((abs(x-cx)<radius)&(abs(z+cy)<radius)&(abs(h-level)<2.1))
        dx,dy = x[ids]-cx,-z[ids]-cy
        distance = np.hypot(dx,dy)
        ids,dx,dy,distance = [a[distance<radius] for a in (ids,dx,dy,distance)]
        if not len(ids):
            continue
        # 내측 곡선에선 같은 접평면을 쓰고 외곽에서 원래 도로 높이와 기울기로 돌아간다.
        u = np.clip((radius-distance)/(radius-.36),0,1)
        v,n = fit(v,n,t,ids,u*u*(3-2*u),level+sx*dx+sy*dy,wall)
    return v,n


def fit(v,n,t,ids,weight,grade,wall):
    h = v[:,1]
    key,index = np.unique(v[ids,::2],axis=0,return_inverse=True)
    top = np.full(len(key),-np.inf)
    np.maximum.at(top,index.ravel(),h[ids])
    rim = top[index.ravel()]
    delta = weight*(grade-rim)
    if wall:
        delta[h[ids]<rim-.001] = 0
    v = v.copy()
    v[ids,1] += delta
    if wall:
        return v,n
    # 1 m 격자의 대각선이 빛에 드러나지 않도록 윗면의 법선만 면적으로 가중 평균한다.
    active = np.zeros(len(v),bool)
    active[ids] = True
    tris = t[active[t].any(1)]
    tris = tris[(n[tris,1]>.001).all(1)]
    a,b,c = v[tris].transpose(1,0,2)
    normals = np.cross(b-a,c-a)
    if not len(tris):
        return v,n
    # 보행 격자보다 작은 삼각형도 빛을 받으면 턱으로 보인다. 평균 법선을 내기 전 실제 면을 검사한다.
    bad = np.linalg.norm(normals[:,::2],axis=1)>.75*normals[:,1]
    if bad.any():
        point = a[bad][0]
        raise ValueError(f'굽이 포장의 급경사 확인 {point[0]:.3f}, {-point[2]:.3f}')
    _,index = np.unique(v[tris].reshape(-1,3),axis=0,return_inverse=True)
    blended = np.zeros((index.max()+1,3))
    np.add.at(blended,index.ravel(),normals.repeat(3,axis=0))
    blended /= np.maximum(1.e-9,np.linalg.norm(blended,axis=1,keepdims=True))
    n = n.copy()
    use = active[tris.ravel()]
    n[tris.ravel()[use]] = blended[index.ravel()[use]]
    return v,n


def crossing(v,n,t,terrain=False):
    # 건널목 쪽 포장과 큰길 보도가 다른 종단을 써서 잔디 띠 옆에 32 cm 턱이 생긴다.
    x,h,z = v.T
    near = (x>199.65)&(x<203.05)&(z<-49)&(z>-58.73)
    if terrain:
        # 흙 윗면을 보존하고 옆면에서 포장과 만나는 정점만 옮긴다.
        near &= (z<-56.87)&(((x<201.42)&(h>3.44))|((x>201.42)&(h<3.14)))
    ids = np.flatnonzero(near)
    if not len(ids):
        return v,n
    def ease(u):
        u = np.clip(u,0,1)
        return u*u*(3-2*u)
    a,b = x[ids],-z[ids]
    mix = ease((203.05-a)/3.4)
    west = 3.46+.045*(b-57.33)-.031*(a-201)
    grade = 3.13+mix*(west-3.13)
    weight = ease((b-53.5)/2)*ease((a-199.65)/.83)*ease((203.05-a)/.74)
    if terrain:
        v = v.copy()
        v[ids,1] += weight*(grade-h[ids])
        return v,n
    return fit(v,n,t,ids,weight,grade,False)


def rail_ramp(v,n,t):
    """큰 건널목 앞. 선로 포장 끝에 서 있던 16 cm 턱을 큰길 쪽 5 m에 걸친 오르막으로 바꾼다.
    포장 밑에 겹친 옛 길도 윗면 바로 아래까지 올려 턱 자리가 벌어지지 않게 한다."""
    x,h,z = v.T
    s = (x-192.35)*.8165+(-z-56.16)*.5774
    d = -(x-192.35)*.5774+(-z-56.16)*.8165
    ids = np.flatnonzero((s>-9.)&(s<6.4)&(d>-6.6)&(d<1.4)&(h>3.)&(h<3.66)&(n[:,1]>.6))
    if not len(ids):
        return v,n
    s,d = s[ids],d[ids]
    u = np.clip((d+6.6)/4.9,0,1)
    weight = .5*u+.5*u*u*(3-2*u)
    weight *= np.clip((1.4-d)/1.4,0,1)*np.clip((6.4-s)/2.2,0,1)
    return fit(v,n,t,ids,weight,3.726+.0051*s,False)


def port_bend(v,n,t,wall):
    # 11번 도로와 19번 도로가 같은 굽이를 가리킨다. 바깥 가장자리까지 단일 종단을 쓴다.
    from scipy.interpolate import PchipInterpolator
    x,h,z = v.T
    ids = np.flatnonzero((x>-4.4)&(x<9.35)&(z<-189.1)&(z>-203.6)&(h>54.8)&(h<62.1))
    if not len(ids):
        return v,n
    u,y = x[ids],-z[ids]
    grade = PchipInterpolator([-5,-2,-1.5,0,2,4,5.7,7.6,9.3],
                              [57.32,57.42,57.48,58.04,58.82,59.72,60.45,60.96,61.02])(u)
    # 북쪽 내리막과 서쪽의 갈림길은 원래 높이로 부드럽게 돌아간다.
    grade -= .18*np.maximum(y-196.,0)*np.clip((1-u)*.33,0,1)
    grade -= .08*np.maximum(193.-y,0)
    grade -= .12*np.maximum(y-198.,0)*np.clip((u-4.)*.6,0,1)
    edge = np.minimum.reduce([(u+4.4)/2.,(203.6-y)/3.7,(y-189.1)/4.5,(9.35-u)/.73])
    w = np.clip(edge,0.,1.)
    return fit(v,n,t,ids,w*w*(3.-2.*w),grade,wall)


def bath_corner(kind, v, n, uv, tri):
    """B2393의 높은 길. 아래 현관을 향해 접힌 돌담과 갓을 같은 단면으로 다시 잇는다."""
    origin = [202.30,0,-118.08]
    along = np.array([10.90,0,-6.86])/np.hypot(10.90,6.86)
    basis = np.stack([along,[0,1,0],np.cross(along,[0,1,0])])
    local = (v-origin)@basis.T
    # 북쪽 긴 벽의 첫 4.7 m만 교체한다. 서쪽 현관으로 돌아가는 수직면은 남긴다.
    inside = ((local>[-.04,15.,-1.03]) & (local<[4.71,17.86,.90])).all(1)
    old = inside[tri].all(1)
    if kind=='W_kenchi':
        old &= local[tri,2].max(1)<.1
    if not old.any():
        return v,n,uv,tri
    # 도로 굽이의 정점에서 안쪽으로 약 4 cm 겹치고, 양 끝은 이웃 돌담과 공유한다.
    rim = np.array([[-.02634,17.010,-.05202],[.329,17.012,-.092],
                    [.493,17.070,-.389],[.696,17.16,-.582],[.857,17.21,-.669],
                    [1.319,17.872,-.888],[1.781,17.858,-1.087],
                    [2.82,17.821,-1.071],[3.51,17.773,-1.065],
                    [4.70423,17.64,-.99759]])
    back = rim.copy()
    if kind=='W_kiso':
        back[:,2] = .035
        back[-1] = [4.70111,17.64,.00241]
    else:
        back[:,1] = 15.05
    rows = np.stack([back[:-1],back[1:],rim[1:],rim[:-1]],axis=1)
    faces = rows[:,[[0,1,2],[0,2,3]]].reshape(-1,3,3)
    if kind=='W_kenchi':
        faces = faces[:,::-1]
    world = faces@basis+origin
    normal = np.cross(world[:,1]-world[:,0],world[:,2]-world[:,0])
    normal /= np.linalg.norm(normal,axis=1,keepdims=True)
    verts = world.reshape(-1,3)
    tex = faces.reshape(-1,3)[:,[0,2 if kind=='W_kiso' else 1]]
    extra = np.arange(len(v),len(v)+len(verts),dtype=tri.dtype).reshape(-1,3)
    return (np.vstack([v,verts.astype(v.dtype)]),np.vstack([n,normal.repeat(3,axis=0).astype(n.dtype)]),
            np.vstack([uv,tex.astype(uv.dtype)]),np.vstack([tri[~old],extra]))


def bath_exit(pos, normals, uv, tri, cut_boxes):
    """목욕탕 뒤 골목의 경사로 폭만큼 옛 포장과 옹벽을 연다."""
    x, _, z = pos.T
    near = (x > 197.) & (x < 205.) & (z > -115.) & (z < -108.)
    if not near.any():
        return pos, normals, uv, tri
    selected = near[tri].any(1)
    ids, inverse = np.unique(tri[selected].ravel(), return_inverse=True)
    origin = np.array([184., 0., -106.34])
    basis = np.array([[.95152, 0., -.30759], [0., 1., 0.], [.30759, 0., .95152]])
    local = (pos[ids]-origin)@basis.T
    points, ns, tex, faces = cut_boxes(local, normals[ids], uv[ids],
        inverse.reshape(-1, 3), [(16.38, 18.97, -.655, .655)])
    extra = len(points)-len(ids)
    if not extra and len(faces) == selected.sum():
        return pos, normals, uv, tri
    remap = np.concatenate((ids, np.arange(len(pos), len(pos)+extra)))
    kept = np.vstack((tri[~selected], remap[faces])).astype(tri.dtype)
    return (np.vstack((pos, (points[len(ids):]@basis+origin).astype(pos.dtype))),
            np.vstack((normals, ns[len(ids):])), np.vstack((uv, tex[len(ids):])), kept)
