"""신사 북동쪽 골목을 동쪽으로 잇는 길(CornerEast.gd). N033·N032·N031·N030·N028.
길 높이는 그대로 두고 폭을 고르게 다듬는다. 북쪽 석축 사이로 돌계단 둘이 오르고, 남쪽 B2109는 헐고 낮은 기와집을 짓는다."""
import json
import numpy as np
from shapely import LineString,Point,Polygon,contains_xy,unary_union

import gate_lane
import school_pass

CENTER = np.array([(321.8,251.1),(323.5,251.65),(325.,252.0),(326.4,252.45),(327.8,253.0),(329.2,253.6),(330.6,254.05),(332.,254.4),(333.5,254.7),(334.9,255.0),(336.4,255.4),(337.8,255.8),(339.2,256.15),(340.7,256.5),(342.2,256.7),(343.7,256.9),(345.2,257.1),(346.7,257.3),(348.2,257.5),(350.,257.85),(352.,258.3),(354.,258.75),(356.,259.3),(358.,259.95),(360.,260.6),(362.,261.15),(364.,261.5),(366.,261.75),(368.,261.9)])
LEVEL_X,LEVEL_Z = [321.8,326.,328.,332.,336.,340.,344.,345.2,347.,349.,351.,353.,355.,357.,359.,361.,363.,365.,368.],[23.60,23.66,23.55,23.37,23.42,23.42,23.30,23.40,23.62,23.93,24.28,24.63,24.94,25.24,25.54,25.84,26.09,26.29,26.45]
_step = np.gradient(CENTER,axis=0); _step /= np.linalg.norm(_step,axis=1)[:,None]
NORMAL = np.stack([-_step[:,1],_step[:,0]],1)


def height(x):
    return np.interp(x,LEVEL_X,LEVEL_Z)


def side(d,x0=0,x1=999):
    """가운데 선에서 북쪽으로 d만큼 떨어진 선. x0~x1은 가운데 선의 범위다."""
    keep = (CENTER[:,0]>=x0-1e-6)&(CENTER[:,0]<=x1+1e-6)
    return CENTER[keep]+NORMAL[keep]*d


def band(a,b,x0=0,x1=999):
    return Polygon([*side(a,x0,x1),*side(b,x0,x1)[::-1]])


# 서쪽으로 오르는 계단과 동쪽으로 오르는 계단: 발치, 오르는 쪽, 단 수, 디딤, 아래 높이, 위 높이
def spot(x,d):
    """가운데 선의 x 자리에서 북쪽으로 d만큼 떨어진 점(CornerEast.gd의 beside)"""
    line = CENTER+NORMAL*d
    return np.array([np.interp(x,CENTER[:,0],line[:,0]),np.interp(x,CENTER[:,0],line[:,1])])


def way(d,x0,x1):
    mid = [x for x in CENTER[:,0] if x0+.15<x<x1-.15]
    return [tuple(spot(x,d)) for x in (x0,*mid,x1)]


def strip(a,b,x0,x1):
    return Polygon([*way(a,x0,x1),*way(b,x0,x1)[::-1]])


HALF = .70
WEST = (spot(329.65,1.20),np.array([-.940,-.341]),10,.25,23.45,25.34)
_foot = spot(332.2,1.13); _up = spot(334.75,1.13)-_foot
EAST = (_foot,_up/np.linalg.norm(_up),10,.27,23.37,25.03)
DECK = strip(.72,1.60,334.75,344.4)
# 마당에서 윗집으로 오르는 세 단과, 서쪽 계단 위의 참
_yard = spot(336.94,1.64); _in = spot(336.94,2.64)-_yard
YARD = (_yard,_in/np.linalg.norm(_in),3,.32,25.03,25.47)
LANDING = strip(.80,2.5,325.4,327.4)
# 동쪽 오르막. 사거리의 옛 돌계단을 걷고 한 줄기 타일 길로 잇는다(N026·N025·N024·N023).
NORTH_GAP = Polygon([spot(349.15,.6),spot(350.95,.6),(350.75,261.0),(349.1,261.0)])
SOUTH_STEP = (np.array([350.35,255.0]),np.array([.03,.9995]),6,.35,23.09,24.05)
SOUTH_GAP = Polygon([(349.45,254.9),(351.3,254.9),(351.3,257.6),(349.45,257.6)])
RISE = unary_union([strip(-.95,1.15,347.8,367.2),NORTH_GAP,SOUTH_GAP])
OLD_CROSS = unary_union([strip(-2.6,2.6,347.6,366.2),Polygon([(348.9,254.9),(353.2,254.9),(353.2,260.95),(347.6,260.95),(347.9,258.4)])])
AREA = unary_union([strip(-.90,.94,321.8,348.2),strip(.7,1.75,326.4,334.9),strip(.7,1.72,333.5,344.6)])
# 텃밭 위 긴 집(B2099)의 동쪽 끝. 사진(N032·N031)에는 처마가 계단 앞에서 끝나고 그 동쪽은 낮은 지붕이다.
_u = np.array([.952,.307]); _v = np.array([-.307,.952]); _p = np.array([328.75,254.4])
FELL = Polygon([_p,_p+_u*7.2,_p+_u*7.2+_v*6.2,_p+_u*5.6+_v*6.2,_p+_u*5.2+_v*16.4,_p+_v*16.4])
# 집터: 헐 집과 이웃 집
LOW = Polygon([(333.95,244.01),(330.75,243.24),(332.82,233.81),(317.69,230.34),(315.36,240.5),(323.36,242.3),(321.56,250.14),(332.01,252.46)])
NEXT = unary_union([Polygon([(342.57,245.45),(334.57,243.4),(332.63,252.46),(340.63,254.26)]),Polygon([(349.09,234.1),(335.82,229.91),(332.12,241.66),(347.0,245.98)])])
EAVE = LineString([(332.46,253.17),(334.67,243.58)]).buffer(.3).difference(Point(333.27,247.91).buffer(.8))
GONE = LOW.buffer(1.25,join_style=2).difference(NEXT.buffer(.05))
FACES = [((340.63,254.26),(-.9756,-.2195),(-.2195,.9756),8.2,1.4),((348.75,256.19),(-.973,-.231),(-.231,.973),8.35,1.4),((332.63,252.46),(.209,-.978),(-.978,-.209),9.27,1.1)]
OLD = unary_union([strip(.5,3.3,321.8,349.),strip(-.55,-1.45,321.8,347.5),strip(-.9,1.9,347.5,366.)])


def raze(parts):
    """B2109의 옥상 난간, 계량기, 실외기는 다른 모양으로 바뀌기 전에 걷는다."""
    for i,(k,rgb,p,n,uv,t) in enumerate(parts):
        size = {'H_ac':30}.get(k,6)
        if k not in ('H_parapet','H_parapet_cap','H_meter','H_ac','H_frame','H_gutter') or not len(t) or t.size%size:
            continue
        q = t.reshape(-1,size); v = p[q]
        gone = contains_xy(GONE,v[...,0],-v[...,2]).all(1)&(v[...,1]>20.5).all(1)|contains_xy(FELL,v[...,0],-v[...,2]).all(1)&(v[...,1]>25.).all(1)
        if gone.any():
            parts[i] = k,rgb,p,n,uv,q[~gone].reshape(-1,3)
            print('[town12] 헐린 B2109의 부속',k,gone.sum(),'벌 제거')


# 북쪽 골판 울타리의 서쪽 토막(ShrineCorner.gd의 TURN_NORTH)
FENCE = [(315.55,250.2),(317.05,250.7),(318.45,251.1),(319.95,251.5),(321.35,251.9)]


def sweep(name,pos,normals,uv,tri):
    """사거리와 오르막에 남은 옛 포장과 단을 걷는다."""
    if not len(tri):
        return pos,normals,uv,tri
    m = np.asarray(pos)[tri].mean(1)
    near = contains_xy(OLD_CROSS.buffer(1.),m[:,0],-m[:,2])
    if not near.any():
        return pos,normals,uv,tri
    print('[town12] 동쪽 오르막 자리의 옛 포장',name,int(near.sum()),'면 정리')
    return school_pass.cut(name,pos,normals,uv,tri,OLD_CROSS)


SHOP = Polygon([(348.7,248.7),(347.98,246.73),(342.57,245.45),(340.63,254.26),(348.75,256.19)])


def seat_shop(name,pos,tri):
    """사거리 붉은 집(B2117)의 처마를 .45 낮춘다. 사진(N026·N028)에서는 지붕이 눈높이 아래다."""
    if not name.startswith('H_') or not len(tri):
        return pos
    x,y = pos[:,0],-pos[:,2]; roof = any(k in name for k in ('roof','ridge','soffit','fascia','gutter','eave'))
    low = contains_xy(SHOP.buffer(.62 if roof else .12),x,y)&(pos[:,1]>25.85)&(pos[:,1]<(28.1 if roof else 26.4))
    if not low.any():
        return pos
    pos = pos.copy(); pos[low,1] -= .45
    return pos


def fell(name,pos,normals,uv,tri):
    """긴 집을 계단 앞에서 자른다. 지붕은 선을 따라 자르고, 벽은 선 밖으로 나간 점을 선으로 당긴다."""
    if not name.startswith('H_') or not len(tri):
        return pos,normals,uv,tri
    q = pos[tri]; near = contains_xy(FELL.buffer(.02),q[...,0],-q[...,2])&(q[...,1]>24.)
    if not near.any():
        return pos,normals,uv,tri
    whole = near.all(1); tri = tri[~whole]; part = near[~whole].any(1)
    if part.any():
        n = np.cross(pos[tri][:,1]-pos[tri][:,0],pos[tri][:,2]-pos[tri][:,0]); steep = abs(n[:,1])<.05*np.linalg.norm(n,axis=1)
        pull = np.unique(tri[part&steep]); d = (np.stack([pos[pull,0],-pos[pull,2]],1)-_p)@_u
        out = pull[(d>0)&contains_xy(FELL.buffer(.02),pos[pull,0],-pos[pull,2])]; d = (np.stack([pos[out,0],-pos[out,2]],1)-_p)@_u
        pos = pos.copy(); pos[out,0] -= d*_u[0]; pos[out,2] += d*_u[1]
        side = tri[part&steep]; flat = tri[~(part&steep)]
        pos,normals,uv,flat = school_pass.cut(name,pos,normals,uv,flat,FELL)
        tri = np.vstack((flat,side))
    return pos,normals,uv,tri


def clear(name,pos,tri):
    if not len(tri):
        return tri
    if name.startswith('H_'):
        q = pos[tri]
        tri = tri[~(contains_xy(GONE,q[...,0],-q[...,2]).all(1)&(q[...,1]>20.).all(1))]
        if any(k in name for k in ('roof','ridge','soffit','fascia','gutter')):
            q = pos[tri]; m = q.mean(1)
            # 이웃 이층집 벽 속에 묻혀 있던 B2109의 동쪽 처마 끝. 이층집을 한 층 낮추면 드러난다.
            m = q.mean(1); high = (q[...,1]>30.25).all(1)&(np.ptp(q[...,1],1)<.3)
            tri = tri[~(high&contains_xy(EAVE,m[:,0],-m[:,2]))]
            q = pos[tri]; m = q.mean(1)
            tri = tri[~(contains_xy(LOW.buffer(1.4,join_style=2),q[...,0],-q[...,2]).all(1)&contains_xy(LOW.buffer(.6),m[:,0],-m[:,2])&(q[...,1]>20.).all(1))]
        return gate_lane.clear(name,pos,tri,FACES,31.)
    if name.startswith('W_') or name=='T_terrace':
        if name=='T_terrace':
            # 윗집 터의 남쪽 귀가 골판 울타리 밖으로 비어져 나온다. 석축 뒤로 물린다.
            out = np.hypot(pos[:,0]-321.87,pos[:,2]+251.97)<.15
            pos[out,2] = -252.40
            # 비치는 골판 뒤로 마당 바닥의 끝이 보이지 않게, 울타리 가까이 온 끝을 안으로 들인다.
            fence = np.array(FENCE+[p for p in np.asarray(side(.92,321.8,328.)) if p[0]>FENCE[-1][0]])
            n = np.interp(pos[:,0],fence[:,0],fence[:,1]); d = -pos[:,2]-n
            near = (pos[:,0]>316.)&(pos[:,0]<327.)&(pos[:,1]>25.4)&(pos[:,1]<25.9)&(d>-.30)&(d<.42)
            pos[near,2] = -(n[near]+.42)
        q = pos[tri]; m = q.mean(1)
        old = contains_xy(OLD,m[:,0],-m[:,2])&(m[:,1]>21.)&(m[:,1]<28.)
        if name.startswith('W_'):
            old |= contains_xy(OLD_CROSS,m[:,0],-m[:,2])&(m[:,1]>21.)&(m[:,1]<28.5)
        if name=='T_terrace':
            old &= np.ptp(q[...,1],1)>.2
        return tri[~old]
    return tri


def paving(z,mask,x0,y0,scale):
    left,low = 319,248
    iy,ix = np.indices((17*scale,50*scale)); iy += (low-y0)*scale; ix += (left-x0)*scale
    x,y = ix/scale+x0,iy/scale+y0
    zone = contains_xy(unary_union([strip(-.74,.74,321.8,367.4),strip(.6,1.62,329.5,332.3)]),x,y)
    # 옛 사거리의 돌계단과 광장은 새 길 말고는 디딜 수 없다.
    cross = contains_xy(OLD_CROSS,x,y); mask[iy[cross],ix[cross]] = True
    z[iy[zone],ix[zone]] = height(x[zone]); mask[iy[zone],ix[zone]] = False
    # 막는 자리: 북쪽 석축, 계단 옆면과 뒤 석축, 남쪽 울타리와 집
    solid = [LineString(way(.86,321.8,326.6)).buffer(.16),LineString(way(.86,344.5,349.1)).buffer(.16),LineString(way(-.86,321.8,349.3)).buffer(.12),LineString(way(-.88,351.4,367.)).buffer(.14),
             LineString(way(1.78,327.4,336.25)).buffer(.16),LineString([spot(336.25,1.64),spot(336.25,3.0)]).buffer(.12),LineString(way(1.75,337.6,344.5)).buffer(.13),LineString([spot(337.6,1.64),spot(337.6,3.0)]).buffer(.12),
             LineString(way(.76,332.4,344.5)).buffer(.08),LineString(way(1.02,351.1,362.3)).buffer(.26),LineString(way(1.02,364.1,367.)).buffer(.26),
             LineString([spot(349.1,.7),(348.85,261.0)]).buffer(.12),LineString([spot(351.05,.7),(350.95,261.0)]).buffer(.12)]
    shut = contains_xy(unary_union(solid),x,y)
    level = np.full(x.shape,np.nan)
    deck = contains_xy(DECK,x,y); level[deck] = EAST[5]
    rest = contains_xy(LANDING,x,y); level[rest] = WEST[5]
    # 북쪽 돌계단과 이어지는 비탈
    ramp = contains_xy(NORTH_GAP,x,y)&~zone; t = np.clip((y-258.45)/(261.0-258.45),0,1); level[ramp] = (24.12+(24.31-24.12)*t)[ramp]
    for foot,up,count,run,lo,hi in (WEST,EAST,YARD,SOUTH_STEP):
        e = np.stack([x,y],-1)-foot; b = e@up; a = e@np.array([up[1],-up[0]])
        shut |= (abs(a)<(1.0 if count==6 else .62))&(b>.0)&(b<count*run+.3)
        climb = (abs(a)<(.82 if count==6 else .40))&(b>-.35)&(b<count*run+.7)
        level[climb] = lo+(hi-lo)/count*np.clip(np.floor(b[climb]/run)+1,0,count)
    mask[iy[shut],ix[shut]] = True
    ok = np.isfinite(level)
    z[iy[ok],ix[ok]] = level[ok]; mask[iy[ok],ix[ok]] = False


def plants(path):
    rows = json.loads(path.read_text()); rng = np.random.default_rng(33)
    zone = unary_union([band(-2.6,3.0),GONE,OLD_CROSS,NORTH_GAP,SOUTH_GAP])
    # 헛간 뒤의 감나무 무리 자리에는 LaneRise.gd가 단풍나무를 세운다.
    grove = Polygon([(350.,249.8),(363.,249.8),(363.,257.),(350.,257.)])
    keep = [r for r in rows if not contains_xy(zone,r[1],-r[3]) and not (r[0] in ('kaki','lemon','kusu','sakura') and contains_xy(grove,r[1],-r[3]))]
    for d,x0,x1 in ((.80,322.,327.),(-.78,322.,332.),(.80,340.,347.)):
        way = LineString(side(d,x0,x1))
        for t in np.arange(.4,way.length,.8):
            if rng.random()<.45:
                x,y = way.interpolate(t).coords[0]
                keep.append([str(rng.choice(['fern','sedge'])),*np.round([x,height(x)-.03,-y,rng.uniform(.2,.38),rng.uniform(-3,3)],3).tolist()])
    print('[town12] 신사 북동쪽에서 동쪽으로 가는 골목의 풀',len(rows)-len(keep),'포기 감소')
    path.write_text(json.dumps(keep,separators=(',',':')))
