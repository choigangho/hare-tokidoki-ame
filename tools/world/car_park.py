"""선로 위 길의 월세 주차장(N223). 옛 가게 B2490을 헐고 흰 옹벽 앞까지 포장한다.

좌표 틀은 옛 가게 앞면의 서쪽 모서리에서 길을 따라 동쪽으로 a, 선로 쪽으로 d(m)다.
game/world/roads/CarPark.gd가 같은 틀과 바닥 높이를 쓴다. 치수는 N223 방위로 쟀고 눈높이 2.3 m는 추정이다.
"""
import numpy as np

ORIGIN = np.array([235.11,-104.79])
U = np.array([8.57,-6.22]); U /= np.linalg.norm(U)
N = np.array([-U[1],U[0]])
# YARD는 접이 울타리 뒤 빈터의 서쪽 끝이다.
WEST,EAST,BACK,YARD = -4.6,12.3,-4.6,-12.3
ROAD = [-14,7.22,-12,7.33,-10,7.46,-8,7.61,-6,7.76,-4,7.92,-2,8.07,0,8.2,2,8.32,4,8.5,6,8.7,8,8.9,10,9.1,12,9.3,14,9.5,16,9.6]
# 차가 서 있는 자리: 가운데, 앞쪽 방향, 길이와 폭의 절반
VAN = ((6.55,-2.70),(-.62,-.785),1.70,.74)


def local(x,z):
    dx,dz = x-ORIGIN[0],z-ORIGIN[1]
    return dx*U[0]+dz*U[1], dx*N[0]+dz*N[1]


def level(a,d):
    back = np.maximum(0,-np.asarray(d,float))
    return np.interp(a,ROAD[::2],ROAD[1::2])+back*np.interp(a,[-4,12],[.03,.10])


def clear(name,pos,normal,uv,tri):
    pos,tri,*copied = _clear(name,pos,tri)
    if copied:
        normal,uv = [np.concatenate([v,v[copied[0]]]) for v in (normal,uv)]
    return pos,normal,uv,tri


def _clear(name,pos,tri):
    """옛 가게와 그 뒤 담, 집터, 새 바닥에 걸친 흙비탈을 걷는다."""
    if not len(tri):
        return pos,tri
    if name.startswith(('H_','B_')):
        a,d = local(pos[tri][:,:,0],pos[tri][:,:,2]); y = pos[tri][:,:,1]
        gone = ((a>-1.4)&(a<12.2)&(d>-5.35)&(d<2.6)&(y>7.2)&(y<17.5)).all(1)
        return pos,tri[~gone]
    if name in ('W_kenchi','W_kiso','W_ishizumi','W_rc','T_terrace'):
        mid = pos[tri].mean(1); a,d = local(mid[:,0],mid[:,2])
        gone = (a>YARD)&(a<EAST+.1)&(d>(-5.35 if name!='W_kiso' else -5.6))&(d<1.2)&(mid[:,1]>7.6)&(mid[:,1]<13.2)
        return pos,tri[~gone]
    if name=='T_ground':
        # 윗마당과 이어진 삼각형은 담 뒤로 물려 접는다. 내리면 옹벽 앞으로 튀어나오고 빼면 구멍이 난다.
        q = pos[tri]; a,d = local(q[:,:,0],q[:,:,2])
        hit = ((a>YARD)&(a<EAST)&(d>-5.2)&(d<.95)&(q[:,:,1]>7.2)&(q[:,:,1]<13.5)).any(1)
        high = (d<-5.2)&(q[:,:,1]>9.)
        fold = hit&high.any(1)
        extra = q[fold].copy(); keep = high[fold]
        fa,fd = a[fold],d[fold]
        top = np.where(keep,extra[:,:,1],0).sum(1)/keep.sum(1)
        for i in range(3):
            low = ~keep[:,i]
            extra[low,i,0] = ORIGIN[0]+fa[low,i]*U[0]-5.2*N[0]
            extra[low,i,2] = ORIGIN[1]+fa[low,i]*U[1]-5.2*N[1]
            extra[low,i,1] = top[low]
        first = len(pos)
        added = np.arange(first,first+3*len(extra)).reshape(-1,3).astype(tri.dtype)
        return np.concatenate([pos,extra.reshape(-1,3).astype(pos.dtype)]),np.concatenate([tri[~hit],added]),tri[fold].ravel()
    return pos,tri


def weed(dest):
    """새 포장 위에 남은 덤불을 뺀다."""
    import json
    rows = json.loads(dest.read_text())
    def inside(r):
        a,d = local(r[1],r[3])
        return YARD-.3<a<EAST+.1 and BACK-.6<d<1.6 and abs(r[2]-level(a,d))<2.5
    dest.write_text(json.dumps([r for r in rows if not inside(r)],separators=(',',':')))


def paving():
    a = np.linspace(YARD-.9,EAST+.9,37); d = np.linspace(BACK-.15,.95,12)
    A,D = np.meshgrid(a,d)
    # 바깥 가장자리는 원래 길 밑으로 조금 숨긴다.
    y = level(A,D)-.03*np.clip((D+.3)/.6,0,1)-.04*np.clip((A-EAST)/.5,0,1)-.05*np.clip((YARD-A)/.5,0,1)
    # UV.y -512는 차도 재질 표식, UV.x는 담까지의 거리다(descent.asphalt_uv).
    p = np.stack([ORIGIN[0]+A*U[0]+D*N[0],y,ORIGIN[1]+A*U[1]+D*N[1]],2).reshape(-1,3)
    i = (np.arange(11)[:,None]*37+np.arange(36)).ravel()
    tri = np.concatenate([np.stack([i,i+37,i+1],1),np.stack([i+1,i+37,i+38],1)])
    q = p[tri]; n = np.cross(q[:,1]-q[:,0],q[:,2]-q[:,0])
    if n[:,1].mean()<0:
        tri = tri[:,::-1]
    normal = np.tile([0,1,0],(len(p),1))
    yield 'R_asphalt',[.47,.46,.445],p.astype('f'),normal.astype('f'),np.column_stack([np.clip(D.ravel()-BACK+.1,.1,3.),np.full(len(p),-512.)]).astype('f'),tri.astype('<u4')


def block(obstacles,x0,y0,scale):
    """옹벽, 세워 둔 차, 서쪽 접이 울타리는 막고 주차장 바닥은 연다."""
    y,x = np.mgrid[round((98-y0)*scale):round((120-y0)*scale),round((226-x0)*scale):round((251-x0)*scale)]
    a,d = local(x/scale+x0,-y/scale-y0)
    lot = (a>YARD)&(a<EAST)&(d>BACK+.15)&(d<.9)
    obstacles[y[lot],x[lot]] = False
    (ca,cd),(ua,ud),long,wide = VAN
    norm = np.hypot(ua,ud); ua,ud = ua/norm,ud/norm
    s,t = (a-ca)*ua+(d-cd)*ud,-(a-ca)*ud+(d-cd)*ua
    shut = (abs(s)<long+.12)&(abs(t)<wide+.12)
    shut |= (a>YARD)&(a<EAST+.05)&(d<BACK+.15)&(d>BACK-.8)
    shut |= (abs(a-WEST)<.14)&(d<-.85)&(d>BACK-.3)
    # 옛 녹색 철망 밑의 낮은 돌단
    shut |= (a>-2.4)&(a<.65)&(d<-3.95)&(d>BACK-.3)
    obstacles[y[shut],x[shut]] = True
