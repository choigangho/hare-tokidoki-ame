"""LN124. 집 모서리 옆 작은 전망터에서 윗길로 휘어 오르는 계단."""
import numpy as np

FOOT, TOP = 42.88, 47.18
N = 24
HALF = .85
# 세 갈래 윗참. 경사로를 자르는 선과 디딤판 뒤를 같은 좌표로 맞춘다.
BACK = 143.20
LEFT = 31.68
TREADS = [(142.30,34.58,47.36),(142.73,34.25,47.54)]
# 동쪽은 격자 교점까지 잘라 윗길의 삼각형 한 변 전체가 드러나게 한다.
EAST = 35.20
CUT = [(32.55,34.68,140.01,142.40),(LEFT,32.55,141.42,142.40),
       (LEFT,EAST,142.40,BACK)]


def meet_landing(v, n, uv, t):
    # 능선 포장의 끝줄을 마지막 단 높이에 맞추고, 1.3 m에 걸쳐 원래 기울기로 돌아간다.
    x,h,z = v.T
    ids = np.flatnonzero((x>30.35)&(x<=34.68)&(-z>=142.50)&(-z<BACK+1.3)&(h>47.30))
    if not len(ids):
        return v,n,uv,t
    v,n = v.copy(),n.copy()
    right,level = TREADS[-1][1:]
    weight = np.clip((v[ids,2]+BACK+1.3)/1.3,0,1)
    weight *= np.clip((v[ids,0]-30.35)/(31.25-30.35),0,1)*np.clip((34.68-v[ids,0])/(34.68-right),0,1)
    # 난간 쪽에 남은 가느다란 모서리도 마지막 두 단의 높이에 맞춰 낮춘다.
    target = level - .26*np.clip(BACK+v[ids,2],0,.62)
    v[ids,1] += (target-v[ids,1])*weight
    # 잘린 삼각형은 원래 경사의 법선을 갖고 있으므로 이음매 주변만 다시 계산한다.
    changed = np.zeros(len(v),bool)
    changed[ids] = True
    faces = t[changed[t].any(1)]
    a,b,c = v[faces].transpose(1,0,2)
    normal = np.cross(b-a,c-a)
    idx = np.unique(faces)
    sums = np.zeros_like(v)
    np.add.at(sums,faces.ravel(),normal.repeat(3,axis=0))
    length = np.linalg.norm(sums[idx],axis=1)
    valid = length>1e-7
    n[idx[valid]] = sums[idx[valid]]/length[valid,None]
    # 포장 절단면에서 디딤판보다 높은 부분은 아래로 내려 양끝에 틈을 남기지 않는다.
    edges = []
    for axis,value,lo,hi in [(0,LEFT,142.50,BACK+.01),(2,-BACK,LEFT,EAST)]:
        along = -v[:,2] if axis==0 else v[:,0]
        seam = (abs(v[:,axis]-value)<.0001)&(along>=lo-.001)&(along<=hi+.001)
        top = faces[seam[faces].sum(1)==2]
        for face in top:
            i = next(k for k in range(3) if not seam[face[k]])
            a,b = v[face[(i+1)%3]],v[face[(i+2)%3]]
            if min(a[1],b[1])>47.16 and np.linalg.norm((b-a)[::2])>.0001:
                edges.append((b,a))
    if not edges:
        return v,n,uv,t
    a,b = np.array(edges).transpose(1,0,2)
    drop = np.array([0,.65,0],dtype='f')
    side = np.stack([a,b,b-drop,a-drop],axis=1).reshape(-1,3)
    normal = np.cross(b-a,-drop)
    normal /= np.linalg.norm(normal,axis=1)[:,None]
    indices = (len(v)+4*np.arange(len(a))[:,None]+[0,1,2,0,2,3]).reshape(-1,3)
    tex = np.column_stack([side[:,0]-side[:,2],side[:,1]])
    return np.vstack((v,side)),np.vstack((n,normal.repeat(4,axis=0))),np.vstack((uv,tex)),np.vstack((t,indices.astype(t.dtype)))


def sections():
    # 등간격으로 나눈 뒤 각 단 경계에서 접선의 수직 방향으로 폭을 잰다.
    t = np.linspace(0,1,257)[:,None]
    s = 1-t
    curve = np.hstack([s**3,3*s*s*t,3*s*t*t,t**3]) @ np.array([
        [28.38,135.46],[30.94,137.45],[33.40,139.52],[33.40,141.44]])
    dist = np.r_[0,np.cumsum(np.linalg.norm(np.diff(curve,axis=0),axis=1))]
    d = np.linspace(0,dist[-1],N+1)
    pts = np.column_stack([np.interp(d,dist,v) for v in curve.T])
    forward = np.gradient(pts,axis=0)
    forward[-1] = [0,1]
    forward /= np.linalg.norm(forward,axis=1)[:,None]
    return pts, forward, forward[:,::-1]*[1,-1], np.linspace(FOOT,TOP,N+2)[1:]


def grade(v):
    # 곡선 안쪽과 윗길 모서리에 남은 원래 지형을 디딤판 아래에 묻는다.
    ids = np.flatnonzero((v[:,0]>27)&(v[:,0]<35.4)&(v[:,2]<-134)&(v[:,2]>-143))
    if not len(ids):
        return
    pts,_,_,h = sections()
    distance = np.linalg.norm(v[ids,None,::2]*[1,-1]-pts,axis=2)
    j = np.argmin(distance,axis=1)
    floor = h[j]-.36
    floor[distance.min(axis=1)>1.14] = np.inf
    floor[(v[ids,2]<-141.42)&(v[ids,0]>32.4)] = TOP-.22
    v[ids,1] = np.minimum(v[ids,1],floor)


def paving(slab):
    pts,_,side,heights = sections()
    # 같은 단면을 앞 단의 뒷면과 다음 단의 앞면에 쓴다. 안쪽까지 몸체를 채운다.
    for i in range(N):
        length = np.linalg.norm(pts[i+1]-pts[i])
        name,rgb,v,n,uv,tri = slab([0,0,0],[0,0,1],-HALF,HALF,0,length+.036,heights[i],2.1)
        a = pts[i]+v[:,:1]*side[i]
        b = pts[i+1]+v[:,:1]*side[i+1]
        v[:,[0,2]] = (a+(b-a)*v[:,2:3]/length)*[1,-1]
        # 지도 +북을 엔진 -Z로 바꾸면서 뒤집힌 면을 되돌린다.
        tri = tri[:,::-1].copy()
        u,w,z = v[tri].transpose(1,0,2)
        normals = np.cross(w-u,z-u)
        normals /= np.linalg.norm(normals,axis=1)[:,None]
        n[tri] = normals[:,None,:]
        yield name,rgb,v,n,uv,tri
    for left,right,low,high,h in [
        (26.59,29.29,133.76,136.21,FOOT),
        (LEFT,EAST+.01,141.42,143.24,TOP),
        (33.90,34.69,139.97,141.49,46.28),
        (34.24,34.69,139.97,141.49,47.15),
        (34.64,35.12,140.06,141.43,TOP-.025),
        *((LEFT,right,low,BACK+.014,h) for low,right,h in TREADS)]:
        yield slab([0,0,0],[0,0,1],left,right,-high,-low,h,3.2)


def details():
    pts,fwd,side,h = sections()
    a,b = pts-side*(HALF-.045),pts+side*(HALF-.045)
    lips = np.column_stack([a,h,b,h,fwd])
    rails = [np.column_stack([pts+sign*side*(HALF-.095),h]).round(4).tolist() for sign in (-1,1)]
    lips = np.vstack((lips,[[right-.04,y+.01,level,LEFT+.18,y+.01,level,0.,1.]
                            for y,right,level in TREADS]))
    # 해안 쪽 손잡이를 윗길 포장선 안쪽으로 돌려 잇는다.
    rails.append([[34.155,141.44,TOP],[34.35,140.17,47.15],[35.32,140.17,47.19],
                  [36.62,139.72,47.10],[37.64,139.08,46.95],[38.52,138.52,46.79],
                  [39.79,137.72,46.61],[41.08,136.91,46.52],[42.44,136.27,46.44],
                  [43.24,135.91,46.36],[44.04,135.54,46.23],[44.84,135.17,46.00],
                  [45.64,134.81,45.70],[46.44,134.57,45.52]])
    rails.append([[26.71,135.85,FOOT],[26.71,134.79,FOOT],[26.71,133.89,FOOT],
                  [27.92,133.89,FOOT],[29.16,133.89,FOOT],[29.16,134.76,FOOT]])
    return dict(lane='LN124',rails=rails,lips=lips.round(4).tolist(),
                descent=((pts[:-1]+pts[1:])*.5).round(4).tolist())


def ground_heights(a,b,c,x,y):
    dx,dz = x-a[:,0],-y-a[:,2]
    u,w = b-a,c-a
    det = u[:,0]*w[:,2]-u[:,2]*w[:,0]
    with np.errstate(divide='ignore',invalid='ignore'):
        s = (dx*w[:,2]-dz*w[:,0])/det
        t = (dz*u[:,0]-dx*u[:,2])/det
        inside = (s>=0)&(t>=0)&(s+t<=1)
    return a[inside,1]+s[inside]*u[inside,1]+t[inside]*w[inside,1]


def garden(terrain):
    # 같은 지점의 실제 삼각형 위에 심는다. 지면 아래 옹벽과 길 쪽은 비운다.
    v,tri = next((v,t) for key,_,v,_,_,t in terrain if key=='T_ground')
    faces = v[tri]
    region = (faces[:,0,0]>23)&(faces[:,0,0]<48)&(faces[:,0,2]<-129)&(faces[:,0,2]>-144)
    a,b,c = faces[region].transpose(1,0,2)
    normal = np.cross(b-a,c-a)
    ok = normal[:,1]>.55*np.linalg.norm(normal,axis=1)
    a,b,c = a[ok],b[ok],c[ok]
    pts,_,side,h = sections()
    rng = np.random.default_rng(124)
    for j,sign in [(3,1),(7,-1),(11,1),(15,1),(19,-1),(21,1)]:
        for i in range(24):
            p = pts[j]+side[j]*sign*1.37+rng.normal(0,.39,2)
            if np.linalg.norm(pts-p,axis=1).min()<1.14 or p[1]>139.7 or p[1]<135.1:
                continue
            x,y = p
            if x<29.55 and y<136.55:
                continue
            heights = ground_heights(a,b,c,x,y)
            if not len(heights) or abs(heights.max()-h[j])>1.35:
                continue
            kind = 'ajisai' if i%9==0 else 'sedge'
            size = rng.uniform(.95,1.35) if kind=='ajisai' else rng.uniform(.51,.98)
            yield [kind,round(float(x),3),round(float(heights.max()-.04),3),round(float(-y),3),
                   round(size,3),round(rng.uniform(-3,3),3)]


def ridge_bank(terrain, scatter):
    # 전망 계단에서 동쪽으로 돌아가는 돌담. 능선 위는 녹나무, 길 가까이는 낮은 양치류.
    from shapely import LineString, Polygon, box
    v,tri = next((v,t) for key,_,v,_,_,t in terrain if key=='T_ground')
    x,h,z = v[tri].mean(1).T
    q = v[tri[(x>30)&(x<52)&(z<-130)&(z>-151)&(h>43)]]
    bank = Polygon([(32.1,147.3),(35.2,144.15),(36.9,143.05),(41.4,139.65),
                    (44,138.1),(47,137.1),(46.35,140.7),(43.1,143.8),(38.6,147.2),(34,149)])
    # 난간 너머로 수로가 보이는 높이는 비워 둔다.
    lower = Polygon([(33,139),(35,139.8),(38,137.9),(43,135.25),(47,133.9),
                     (45,132.5),(39,134.9),(35.8,136.55),(33.4,136.7)])
    lower = lower.difference(LineString(sections()[0]).buffer(HALF+.32))
    plants = []
    rng = np.random.default_rng(124146)
    scatter(q,box(25,125,60,160).difference(bank.union(lower)),rng,plants,'전망 돌담 양쪽 비탈',.029)
    for row in plants:
        kind,x,h,z,size,angle = row
        if kind=='sedge':
            if z < -138 and rng.random()<.33:
                row[0] = 'fern'
                row[4] *= 1.34
            elif np.sin(x*1.54+z)>.57:
                row[0] = 'meadow'
        yield row
    # 지정한 나무의 뿌리는 각 삼각형 위에 놓는다. 경사가 큰 곳에선 줄기를 조금 더 묻는다.
    a,b,c = q.transpose(1,0,2)
    for species,x,y,size in [
            ('kusu',37.6,144.55,1.04),('kaki',43.35,141.3,.88),
            ('lemon',34.55,146.12,1.05),('lemon',40.65,142.82,1.13),
            ('shrub',35.35,144.55,.69),('shrub',36.2,144.15,.57),
            ('shrub',38.3,142.65,.87),('shrub',39.14,142.23,.61),
            ('shrub',42.2,139.82,.65),('shrub',44.5,138.3,.73),
            ('shrub',45.24,138.25,.52),('lemon',46.12,139.1,.86),
            ('shrub',34.5,138.64,.72),('shrub',36.05,138.5,.59),
            ('lemon',41.24,135.1,.93),('shrub',44.5,134.05,.64)]:
        heights = ground_heights(a,b,c,x,y)
        if not len(heights):
            raise ValueError(f'전망 돌담 비탈에 지면이 없음 {species} {x},{y}')
        height = heights.max()
        yield [species,x,round(float(height)-.13,3),-y,size,round(rng.uniform(-3,3),3)]
