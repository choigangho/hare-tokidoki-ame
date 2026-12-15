"""LN124. 집 모서리 옆 작은 전망터에서 윗길로 휘어 오르는 계단."""
import numpy as np

FOOT, TOP = 42.88, 47.18
N = 24
HALF = .85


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
        (32.54,34.70,141.44,143.24,TOP),
        (33.90,34.69,139.97,141.49,46.28),
        (34.24,34.69,139.97,141.49,47.15),
        (34.64,35.12,140.06,143.01,TOP-.025),
        (32.10,34.54,142.30,143.24,47.36),
        (31.83,34.21,142.73,143.25,47.54),
        (31.76,32.55,141.79,142.83,47.51),
        (31.77,32.59,141.42,142.03,47.35)]:
        yield slab([0,0,0],[0,0,1],left,right,-high,-low,h,3.2)


def details():
    pts,fwd,side,h = sections()
    a,b = pts-side*(HALF-.045),pts+side*(HALF-.045)
    lips = np.column_stack([a,h,b,h,fwd])
    rails = [np.column_stack([pts+sign*side*(HALF-.095),h]).round(4).tolist() for sign in (-1,1)]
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
            dx,dz = x-a[:,0],-y-a[:,2]
            u,w = b-a,c-a
            det = u[:,0]*w[:,2]-u[:,2]*w[:,0]
            s = (dx*w[:,2]-dz*w[:,0])/det
            t = (dz*u[:,0]-dx*u[:,2])/det
            heights = (a[:,1]+s*u[:,1]+t*w[:,1])[(s>=0)&(t>=0)&(s+t<=1)]
            if not len(heights) or abs(heights.max()-h[j])>1.35:
                continue
            kind = 'ajisai' if i%9==0 else 'sedge'
            size = rng.uniform(.95,1.35) if kind=='ajisai' else rng.uniform(.51,.98)
            yield [kind,round(float(x),3),round(float(heights.max()-.04),3),round(float(-y),3),
                   round(size,3),round(rng.uniform(-3,3),3)]
