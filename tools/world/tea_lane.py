"""신사 동쪽 아래 자갈 공터와 참배길 찻집 B2503(TeaLane.gd). N081·N077·N073·N100.
찻집은 동쪽 벽의 남쪽 모서리에서 북으로 u, 길 쪽으로 w를 잰다."""
import json
import numpy as np
from shapely import LineString,Polygon,contains_xy

LOT_Z = 20.40
# 골목 북쪽의 블록담, 신사 밑 큰 석축, 윗집 쪽 담
LANE_WALL = [(296.4,188.6),(297.9,189.08),(299.9,189.45),(300.45,189.78),(302.45,189.75),(305.0,189.95),(306.7,190.25),(308.3,190.9),(309.6,191.9),(310.1,193.3),(310.1,196.5),(310.05,199.8)]
HIGH_WALL = [(292.3,203.7),(294.7,204.45),(298.7,205.75),(302.6,206.95),(305.8,208.2),(306.7,206.),(309.3,203.7)]
# 흰 집을 받친 담. 골목 석축 끝에서 신사 밑까지 곧게 이어진다.
SIDE_WALL = [(295.24,188.3),(294.75,189.6),(293.3,193.7),(292.0,197.3),(291.9,200.6),(292.3,203.7)]
LOT = Polygon([*LANE_WALL,(310.05,203.2),*HIGH_WALL[::-1],*SIDE_WALL[::-1]])
AT = np.array([312.39,181.43]); U = np.array([-.273,.962]); W = np.array([.962,.273])
DOOR = (-1.62,-.12); SILL = 19.10
STEPS = [(.34,1.0,18.46),(.06,.34,18.68),(-.22,.06,18.89),(-1.02,-.22,SILL)]
TEA = Polygon([(312.39,181.43),(311.4,181.18),(311.79,179.46),(307.49,178.19),(303.94,187.36),(310.34,188.65)])
# 동쪽 담. 북쪽 끝에서 UpperLane.gd의 블록담 머리까지
EAST_WALL = [(313.0,191.9),(312.75,190.6),(312.95,189.5),(313.4,188.65),(313.9,187.7),(314.3,186.6),(314.65,185.6),(315.08,184.75)]


def spot(u,w):
    return AT+u*U+w*W


STRIP = Polygon([spot(*p) for p in [(-1.95,.72),(7.55,.72),(7.55,-.02),(0,-.02),(0.,-1.04),(-1.76,-1.12),(-1.95,-.6)]])
NORTH = Polygon([(301.7,186.85),(310.5,188.55),(310.45,188.80),(301.65,187.05)])
# 문 앞 네 단. 옛 옹벽이 단 위로 비집고 나오지 않게 자른다.
DOORSTEP = Polygon([spot(*p) for p in [(-1.80,1.0),(.04,1.0),(.04,-1.04),(-1.80,-1.10)]])
# 함석집과 낮은 집(TinRow.gd)과 담 사이의 골목 바닥. 눈에 보이는 면은 TeaLane.gd의 lane_floor가 깐다.
LANE = Polygon([(297.72,186.0),(300.64,186.86),(302.0,186.9),(310.35,188.60),(310.35,191.9),*LANE_WALL[8::-1]])
LANE_X,LANE_H = [296.4,299.6,300.7,303.2,304,305,306,307,308,309,310.2],[19.47,19.52,19.49,19.40,19.45,19.55,19.67,19.75,19.81,19.86,19.88]
ROW = Polygon([(302.30,187.12),(300.73,187.80),(294.70,185.05),(295.5,183.3),(303.,186.)])
# 언덕 아래 기와집 B2119의 서쪽과 남쪽 면
FACES = [(np.array([314.86,192.75]),np.array([.409,-.912]),np.array([-.912,-.409]),11.11),(np.array([319.41,182.61]),np.array([.914,.405]),np.array([.405,-.914]),9.9)]

# 공터 동쪽 집 B2113 앞의 낮은 채. 평평한 지붕과 앞벽을 걷고 TeaLane.gd의 lot_house가 박공과 헛간으로 짓는다.
ANNEX = Polygon([(311.6,208.75),(312.75,208.2),(316.05,198.75),(316.4,198.1),(315.9,196.2),(311.6,196.2)])


# 공터 옆 집 B2090. LotHome.gd가 사진의 흰 회벽 집으로 새로 짓는다.
HOME = Polygon([(281.1,193.6),(291.8,197.8),(295.1,189.2),(284.4,185.1)])


def raze(pos,tri):
    # 찻집의 옛 몸체는 이야기 건물 묶음에 들어 있다.
    q = pos[tri]
    return tri[~(contains_xy(TEA.buffer(3.5),q[...,0],-q[...,2]).all(1)&(q[...,1]>17.).all(1))]


def clear(name,pos,tri):
    """찻집의 옛 껍데기와 동쪽 기와집 두 면의 부속을 걷는다."""
    if not len(tri) or not name.startswith('H_'):
        return tri
    q = pos[tri]; x,y = q[...,0],-q[...,2]
    gone = contains_xy(TEA.buffer(1.35),x,y).all(1)&(q[...,1]>17.6).all(1)
    gone |= contains_xy(HOME.buffer(1.45),x,y).all(1)&(q[...,1]>20.6).all(1)
    for a,u,n,size in FACES:
        e = np.stack([x,y],-1)-a; s,d = e@u,e@n
        hit = (s>-.4).all(1)&(s<size+.3).all(1)&(d>.03).all(1)&(d<1.7).all(1)&(q[...,1]>17.9).all(1)&(q[...,1]<23.3).all(1)
        if any(k in name for k in ('roof','ridge','soffit','fascia','gutter')):
            hit[:] = False
        gone |= hit
    # 앞벽과 그 부속은 전부, 남쪽 문 둘레는 지붕 판과 처마만 걷는다.
    near = contains_xy(ANNEX,x,y).all(1)
    front = (x<313.05).all(1)&(y>197.0).all(1)&(q[...,1]>20.9).all(1)
    front |= name.startswith('H_wall')&(x<312.75).all(1)&(q[...,1]>20.9).all(1)
    gone |= near&(front|(q[...,1]>23.55).all(1))&(q[...,1]<24.7).all(1)
    return tri[~gone]


def trim(groups):
    """묶음으로 바로 들어간 창·계량기 가운데 헐린 B2090에 달렸던 것을 뺀다."""
    zone = HOME.buffer(1.45); cut = 0
    for key,rows in list(groups.items()):
        if abs(key[0]*48+24-288)>48 or abs(key[1]*48+24+191)>48:
            continue
        for i,row in enumerate(rows):
            verts,index = row[:2]
            faces = np.asarray(index).reshape(-1,3); q = np.asarray(verts)[faces][...,:3]
            gone = contains_xy(zone,q[...,0],-q[...,2]).all(1)&(q[...,1]>20.6).all(1)
            if gone.any():
                cut += gone.sum(); rows[i] = (verts,faces[~gone].ravel(),*row[2:])
        groups[key] = [row for row in rows if len(row[1])]
        if not groups[key]:
            del groups[key]
    print('[town12] 공터 옆 흰 집의 옛 창·계량기 삼각형',cut,'개 제거')


def paving(z,mask,x0,y0,scale):
    left,low = 290,171
    iy,ix = np.indices((40*scale,31*scale)); iy += (low-y0)*scale; ix += (left-x0)*scale
    x,y = ix/scale+x0,iy/scale+y0
    lot = contains_xy(LOT,x,y)
    z[iy[lot],ix[lot]] = LOT_Z; mask[iy[lot],ix[lot]] = False
    lane = contains_xy(LANE,x,y)
    z[iy[lane],ix[lane]] = np.interp(x[lane],LANE_X,LANE_H)+np.maximum(0,y[lane]-190.5)*.065; mask[iy[lane],ix[lane]] = False
    # 북동쪽 어귀는 찻길 높이까지 완만하게 오른다.
    ramp = (x>308.4)&(x<310.2)&(y>199.9)&(y<203.1)
    z[iy[ramp],ix[ramp]] = np.interp(x[ramp],[308.4,310.1],[LOT_Z,20.62]); mask[iy[ramp],ix[ramp]] = False
    shut = np.zeros(x.shape,bool)
    for line,r in [(LANE_WALL,.26),(HIGH_WALL,.45),(SIDE_WALL,.4),(EAST_WALL,.24)]:
        shut |= contains_xy(LineString(line).buffer(r,cap_style='flat'),x,y)
    e = np.stack([x,y],-1)-AT; u,w = e@U,e@W
    shut |= (u>-2.0)&(u<7.6)&(w>-1.2)&(w<.74)
    shut |= contains_xy(NORTH.buffer(.02),x,y)
    shut |= contains_xy(ROW,x,y)|contains_xy(HOME,x,y)
    mask[iy[shut],ix[shut]] = True
    level = np.full(x.shape,np.nan)
    for lo,hi,h in STEPS:
        level[(u>DOOR[0])&(u<DOOR[1])&(w>=lo)&(w<hi)] = h
    ok = np.isfinite(level)
    z[iy[ok],ix[ok]] = level[ok]; mask[iy[ok],ix[ok]] = False


def plants(path):
    rows = json.loads(path.read_text()); rng = np.random.default_rng(73)
    zone = LOT.buffer(.35).union(STRIP.buffer(.3)).union(NORTH.buffer(.25)).union(LANE.buffer(.2)).union(LineString(EAST_WALL).buffer(.55))
    keep = []
    for r in rows:
        x,y = r[1],-r[3]
        if r[0]=='sakura' and abs(x-302.44)<.1 and abs(y-195.19)<.1:
            # 공터 한가운데의 벚나무는 사진에 없다.
            continue
        elif not contains_xy(zone,x,y):
            keep.append(r)
    print('[town12] 신사 아래 공터의 풀',len(rows)-len(keep),'포기 제거')
    # 석축과 담 밑에만 풀을 남긴다.
    for line,step in [(HIGH_WALL[:5],.42),(SIDE_WALL,.5),(LANE_WALL,.8)]:
        way = LineString(line)
        for t in np.arange(.3,way.length-.2,step):
            p = np.array(way.interpolate(t).coords[0])+rng.normal(0,.12,2)
            q = p+(np.array([301.5,197.5])-p)/np.linalg.norm(np.array([301.5,197.5])-p)*rng.uniform(.5,.85)
            if rng.random()<.72:
                keep.append([str(rng.choice(['sedge','fern'],p=[.75,.25])),*np.round([q[0],LOT_Z-.02,-q[1],rng.uniform(.35,.85),rng.uniform(-3,3)],3).tolist()])
    path.write_text(json.dumps(keep,separators=(',',':')))
