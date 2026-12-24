"""참배 돌계단 동쪽의 집 앞길과 위 골목(UpperLane.gd). N137·N127·N118·N113·N109·N105.
s는 B2505 남서 모서리에서 동쪽으로, d는 언덕 아래쪽으로 잰다."""
import json
import numpy as np
from shapely import LineString,Polygon,contains_xy,unary_union
import hill_terrace

AT = np.array([297.5,156.4]); U = np.array([.9024,.4309]); N = np.array([.4309,-.9024])
LEVEL = 14.35
FIRST = [(-1.95,-1.30,13.64),(-1.30,-.95,13.82),(-.95,-.60,14.0),(-.60,-.25,14.18)]
STAIR,COUNT,RUN,RISE = 18.3,11,.40,.17


def spot(s,d):
    return AT+s*U+d*N


AREA = Polygon([spot(-1.2,.32),spot(22.6,.22),spot(22.6,1.42),spot(18.3,1.6),spot(-1.2,1.6)])
# 석축 가운데의 대문과 화강암 다섯 단(LaneEnd.gd)
GATE = np.array([335.95,178.0]); GU = np.array([.888,.46]); GN = np.array([-.46,.888])
RECESS = Polygon([GATE+GU*a+GN*b for a,b in [(-.1,-.02),(3.15,-.02),(3.15,3.9),(-.1,3.9)]])
LANE_X,LANE_Z = [322,326,330,334,338,340,342,344],[16.32,16.05,15.55,15.15,14.87,14.75,14.45,14.1]
# 골목 북쪽 석축 위. 큰 나무 대신 사람 키만 한 덤불이 이어진다.
HEDGE = LineString([(321.0,172.9),(322.5,172.75),(324.9,173.35),(329.6,175.65),(334.6,178.2),(340.,180.8)])


def clear(name,pos,tri):
    if not len(tri):
        return tri
    q = pos[tri]; e = np.stack([q[...,0],-q[...,2]],-1)-AT; s,d = e@U,e@N
    # 아래층 앞벽은 사진처럼 물려 새로 짓는다(PathHouse.gd). 위층은 남긴다.
    front = (s>-.4).all(1)&(s<19.85).all(1)&(d>-1.9).all(1)&(d<.2).all(1)&(q[...,1]>13.5).all(1)&(q[...,1]<18.4).all(1)
    front |= (s>-.2).all(1)&(s<.55).all(1)&(d>-1.6).all(1)&(d<.2).all(1)&(q[...,1]>17.5).all(1)
    if not name.startswith('H_'):
        return tri[~front]
    gone = front|(s>-.4).all(1)&(s<20.4).all(1)&(d>.03).all(1)&(d<2.2).all(1)&(q[...,1]>13.6).all(1)&(q[...,1]<18.4).all(1)
    # 동쪽 박공벽 앞으로 나온 창틀과 현관 부속
    a = np.array([317.6,167.9]); u = np.array([-.4472,.8944]); n = np.array([.8944,.4472])
    e = np.stack([q[...,0],-q[...,2]],-1)-a; s,d = e@u,e@n
    gone |= (s>-.4).all(1)&(s<8.7).all(1)&(d>.03).all(1)&(d<1.6).all(1)&(q[...,1]>15.2).all(1)&(q[...,1]<20.1).all(1)
    # 북쪽 옆벽을 분홍 벽으로 덧씌우므로(PinkBack.gd) 창틀과 관, 차양을 걷는다.
    gone |= back_side(q)
    return tri[~gone]


def back_side(q):
    e = np.stack([q[...,0],-q[...,2]],-1)-AT; s,d = e@U,e@N
    near = (s>19.6)&(s<23.4)&(d<-9.99)&(d>-11.2)
    far = (s>7.8)&(s<=19.75)&(d<np.where(q[...,1]<18.1,-10.68,-10.31))&(d>-11.8)
    return ((near|far)&(q[...,1]>14.6)&(q[...,1]<20.0)).all(1)


def trim(groups):
    """물린 앞벽 자리에 떠 있게 되는 옛 계량기와 실외기를 걷는다."""
    cut = 0
    for key,rows in groups.items():
        if not 280<=key[0]*48+24<=330 or not -190<=key[1]*48+24<=-130:
            continue
        for i,row in enumerate(rows):
            verts,index = row[:2]
            q = np.asarray(verts)[np.asarray(index).reshape(-1,3)][...,:3]
            e = np.stack([q[...,0],-q[...,2]],-1)-AT; s,d = e@U,e@N
            gone = ((s>-.4)&(s<19.85)&(d>-1.9)&(d<.6)&(q[...,1]>13.6)&(q[...,1]<18.4)).all(1)
            gone |= back_side(q)
            if gone.any():
                cut += gone.sum(); rows[i] = (verts,np.asarray(index).reshape(-1,3)[~gone].ravel(),*row[2:])
    print('[town12] 집 앞길 옛 벽의 부속 삼각형',cut,'개 제거')


def lower(name,pos):
    # 대문 동쪽 석축(LaneEnd.gd) 앞으로 흘러내린 풀 비탈
    if name not in ('T_ground','W_ishizumi') or not len(pos):
        return pos
    line = LineString([(338.6,179.5),(340.4,180.5),(342.1,181.2),(343.2,181.5)])
    hit = contains_xy(line.buffer(.75),pos[:,0],-pos[:,2])&(pos[:,1]>14.2)&(pos[:,1]<17.4)
    if hit.any():
        pos = pos.copy(); pos[hit,1] = 14.1
    return pos


def open_rail(runs):
    """돌계단 오른쪽 담을 집 앞길 폭만큼 끊는다."""
    out = []
    for run in runs:
        run = np.asarray(run)
        gap = (run[:,2]>13.4)&(run[:,2]<13.7)&(run[:,0]>295.)
        if gap.any() and not gap.all():
            i = np.flatnonzero(gap)
            out += [run[:i[0]],run[i[-1]+1:]]
        else:
            out.append(run)
    return out


def paving(z,mask,x0,y0,scale):
    left,low = 293,152
    iy,ix = np.indices((18*scale,30*scale))
    iy += (low-y0)*scale; ix += (left-x0)*scale
    x,y = ix/scale+x0,iy/scale+y0
    e = np.stack([x,y],-1)-AT; s,d = e@U,e@N
    shut = (s>-1.2)&(s<22.9)&(d>-.3)&(d<1.95)
    mask[iy[shut],ix[shut]] = True
    level = np.full(x.shape,np.nan)
    lane = (d>.36)&(d<1.60)
    for a,b,h in FIRST:
        level[lane&(s>=a)&(s<b)] = h
    level[lane&(s>=-.25)&(s<STAIR)] = LEVEL
    # 갈색 집 현관 앞의 시멘트 바닥
    level[(d>-.26)&(d<=.36)&(s>=13.75)&(s<17.5)] = LEVEL
    level[(d>.20)&(d<=.36)&(s>=10.6)&(s<13.75)] = LEVEL
    climb = (d>.26)&(d<1.36)&(s>=STAIR)&(s<STAIR+COUNT*RUN+.15)
    level[climb] = LEVEL+RISE*np.clip(np.floor((s[climb]-STAIR)/RUN)+1,1,COUNT)
    # 아파트 현관 다리의 옆이 트인 자리
    link = (d>.30)&(d<1.36)&(s>=STAIR+COUNT*RUN)&(s<23.75)
    level[link] = 16.22
    # 대문 앞 화강암 단. 문은 닫혀 있다.
    ok = np.isfinite(level)
    z[iy[ok],ix[ok]] = level[ok]; mask[iy[ok],ix[ok]] = False
    left,low = 333,176
    iy,ix = np.indices((8*scale,9*scale)); iy += (low-y0)*scale; ix += (left-x0)*scale
    e = np.stack([ix/scale+x0,iy/scale+y0],-1)-GATE; a,b = e@GU,e@GN
    level = np.full(a.shape,np.nan)
    shut = (a>-.2)&(a<3.25)&(b>-.05)&(b<4.); mask[iy[shut],ix[shut]] = True
    steps = (a>.22)&(a<2.83)&(b>-.35)&(b<2.0)
    level[steps] = 14.93+.155*np.clip(np.floor((b[steps]-.05)/.33)+1,0,5)
    ok = np.isfinite(level)
    z[iy[ok],ix[ok]] = level[ok]; mask[iy[ok],ix[ok]] = False
    # 집 앞길 난간 사이로 아파트 바깥 계단이 올라온다.
    hill_terrace.stairs(z,mask,x0,y0,scale)


def plants(path):
    rows = json.loads(path.read_text()); rng = np.random.default_rng(118)
    zone = AREA.buffer(.5).union(RECESS.buffer(.3))
    tall = HEDGE.buffer(3.2)
    keep = [r for r in rows if not contains_xy(zone,r[1],-r[3]) and not (r[0] in ('kusu','lemon') and 315.5<r[1]<346 and 170.5<-r[3]<180.5) and not (r[0] in ('sedge','ajisai') and contains_xy(HEDGE.buffer(.8),r[1],-r[3]))]
    keep = [r for r in keep if not (r[0]=='shrub' and 324.<r[1]<344.5 and contains_xy(HEDGE.buffer(1.6),r[1],-r[3]))]
    near = [(r[1],-r[3],r[2]) for r in rows if contains_xy(tall,r[1],-r[3]) and 16.3<r[2]<19.6]
    print('[town12] 위 골목 자리의 나무와 풀',len(rows)-len(keep),'포기 제거')
    p = np.array(near)
    for t in np.arange(.3,HEDGE.length,.62):
        at = np.array(HEDGE.interpolate(t).coords[0]); k = np.argsort(np.hypot(*(p[:,:2]-at).T))[:3]
        # 굽이 동쪽 울타리는 GableGoods.gd, 대문 옆 나무는 LaneGate.gd가 잔잎으로 세운다.
        if at[0]>324.:
            continue
        h = max(float(np.median(p[k,2])),float(np.interp(at[0],LANE_X,LANE_Z))+2.0)
        for side in (0.,.75):
            keep.append(['shrub',*np.round([at[0]-.42*side+rng.uniform(-.12,.12),h-.32,-(at[1]+.85*side+rng.uniform(-.12,.12)),rng.uniform(.8,1.1),rng.uniform(-3,3)],3).tolist()])
    path.write_text(json.dumps(keep,separators=(',',':')))
