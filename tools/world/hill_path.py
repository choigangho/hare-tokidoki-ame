"""흰 널벽 집 옆 오르막길(N022). 국토지리원 1 m 실측(tools/terrain/data/base_dem1.npz)에서 이 길은
돌계단 위 쉼터가 아니라 그 아래 길에서 갈라져 28 m쯤부터 오른다. 아래쪽을 2 m쯤 낮추고 위로 갈수록 줄여, 위쪽 옛 층계의 첫 단(30.93) 앞에서 옛 높이와 만난다."""
import numpy as np
from shapely import LineString,Polygon,contains_xy

# 가운데 선, 옛 높이, 새 높이
WAY = [((301.6,265.9),30.30,28.10),((302.2,268.),30.30,28.58),((303.6,270.),30.40,29.38),((305.1,272.),30.60,30.18),
       ((305.95,273.3),30.76,30.68),((306.3,274.),30.85,30.85)]
FLOOR = 26.8
# 쉼터에서 옛 길로 내려서던 단. 걷고 ShrineBack.gd가 석축으로 막는다.
STUB = Polygon([(300.55,264.6),(301.9,264.6),(301.9,268.3),(300.75,268.3),(300.55,267.4)])
# 아래 길에서 새 어귀까지. 왼쪽 끝, 오른쪽 끝, 높이
MOUTH = [((300.35,258.9),(301.55,258.75),27.42),((300.55,261.4),(301.85,261.3),27.62),((300.75,263.9),(302.15,263.5),27.86),((300.95,266.3),(302.6,265.8),28.10),((301.45,268.95),(303.05,267.15),28.56)]
LINK = Polygon([m[0] for m in MOUTH]+[m[1] for m in MOUTH[::-1]])


def nearest(x,y):
    """가운데 선까지의 거리와 그 자리의 옛 높이, 새 높이"""
    far = np.full(x.shape,np.inf); old = np.zeros(x.shape); new = np.zeros(x.shape)
    for (a,h0,k0),(b,h1,k1) in zip(WAY,WAY[1:]):
        a,b = np.array(a),np.array(b); d = b-a
        t = np.clip(((x-a[0])*d[0]+(y-a[1])*d[1])/(d@d),0,1)
        r = np.hypot(x-a[0]-t*d[0],y-a[1]-t*d[1]); on = r<far
        far[on] = r[on]; old[on] = (h0+t*(h1-h0))[on]; new[on] = (k0+t*(k1-k0))[on]
    return far,old,new


def lower(name,pos):
    """길바닥은 새 높이로, 길 아래 옆면은 그만큼 눌러서, 길 위 언덕은 밑동만 늘여 내린다."""
    if not name.startswith(('R_','W_','T_')):
        return pos
    x,h,y = pos[:,0],pos[:,1],-pos[:,2]
    box = (x>299.)&(x<311.)&(y>264.)&(y<279.5)&(h>FLOOR)&(h<34.)
    if not box.any():
        return pos
    pos = pos.copy(); x,h,y = x[box],h[box],y[box]
    far,old,new = nearest(x,y); drop = old-new
    part = np.where(h<old-.1,(h-FLOOR)/(old-.1-FLOOR),np.where(h<old+.35,1.,np.clip((old+2.2-h)/1.85,0,1)))
    near = np.clip((2.0-far)/.9,0,1)
    pos[box,1] = h-drop*np.clip(part,0,1)*near
    return pos


def clear(name,pos,tri):
    if not name.startswith(('R_','W_','T_')) or not len(tri):
        return tri
    m = pos[tri].mean(1); x,h,y = m[:,0],m[:,1],-m[:,2]
    gone = contains_xy(STUB,x,y)&(h>26.9)
    # 새 어귀 자리의 옛 풀밭과 둔덕
    gone |= contains_xy(LINK,x,y)&(h>27.2)&(h<31.2)
    if gone.any(): print('[town12] 오르막길 어귀',name,int(gone.sum()),'면 걷음')
    return tri[~gone]


# 따로 짓는 옛 층계(pads)의 동쪽 끝 단들. 새 어귀 위에 2 m 높이로 남는다.
PADS = Polygon([(300.55,264.6),(301.5,265.7),(303.0,267.35),(301.6,269.05),(300.55,268.5)])


def pads(name,pos,tri):
    if not name.startswith('R_') or not len(tri):
        return tri
    q = pos[tri]; m = q.mean(1)
    gone = contains_xy(PADS,m[:,0],-m[:,2])&((q[...,1].max(1)>29.6)|(q[...,1].min(1)<25.))
    if gone.any(): print('[town12] 오르막길 어귀의 옛 층계',name,int(gone.sum()),'면 걷음')
    return tri[~gone]


def height(x,y):
    a = [LineString([m[0],m[1]]).interpolate(.5,True).coords[0] for m in MOUTH]
    return np.interp(y,[p[1] for p in a],[m[2] for m in MOUTH])


def paving(z,mask,x0,y0,scale):
    left,low = 298,257
    iy,ix = np.indices((14*scale,7*scale)); iy += (low-y0)*scale; ix += (left-x0)*scale
    x,y = ix/scale+x0,iy/scale+y0
    on = contains_xy(LINK,x,y)
    z[iy[on],ix[on]] = height(x[on],y[on]); mask[iy[on],ix[on]] = False
    # 쉼터 끝의 석축과 난간
    shut = contains_xy(LineString([(300.55,264.5),(300.55,267.4),(300.75,268.4)]).buffer(.13),x,y)
    mask[iy[shut],ix[shut]] = True
