"""신사 동쪽 아래 자갈 공터와 참배길 찻집 B2503(TeaLane.gd). N081·N077·N073·N100.
찻집은 동쪽 벽의 남쪽 모서리에서 북으로 u, 길 쪽으로 w를 잰다."""
import json
import numpy as np
from shapely import LineString,Polygon,contains_xy

LOT_Z = 20.40
# 골목 북쪽의 블록담, 신사 밑 큰 석축, 윗집 쪽 담
LANE_WALL = [(299.95, 188.78), (302.6, 189.22), (305.0, 189.45), (306.8, 189.8), (308.6, 190.4), (309.9, 191.5), (310.1, 193.0), (310.1, 196.5), (310.05, 199.8)]
HIGH_WALL = [(292.3,203.7),(294.7,204.45),(298.7,205.75),(302.6,206.95),(305.8,208.2),(306.7,206.),(309.3,203.7)]
SIDE_WALL = [(294.4,194.7),(292.9,198.6),(292.3,200.6),(292.3,203.7)]
LOT = Polygon([*LANE_WALL,(310.05,203.2),*HIGH_WALL[::-1],*SIDE_WALL[::-1],(294.7,193.6),(295.1,192.7),(295.4,191.7),(295.8,190.8),(296.2,189.9),(296.3,189.2),(299.2,190.2)])
AT = np.array([312.39,181.43]); U = np.array([-.273,.962]); W = np.array([.962,.273])
DOOR = (-1.62,-.12); SILL = 19.10
STEPS = [(.34,1.0,18.46),(.06,.34,18.68),(-.22,.06,18.89),(-1.02,-.22,SILL)]
TEA = Polygon([(312.39,181.43),(311.4,181.18),(311.79,179.46),(307.49,178.19),(303.94,187.36),(310.34,188.65)])
# 동쪽 담. 북쪽 끝에서 UpperLane.gd의 블록담 머리까지
EAST_WALL = [(313.0,191.9),(312.75,190.6),(312.95,189.5),(313.4,188.65),(313.9,187.7),(314.3,186.6),(314.65,185.6),(315.08,184.75)]


def spot(u,w):
    return AT+u*U+w*W


LOWER_WALL = [(315.05,184.75),(315.72,181.72),(316.1,180.33),(316.6,178.97),(317.08,177.56),(317.59,176.14),(318.09,174.71),(318.6,173.29),(319.15,172.4)]
STRIP = Polygon([spot(*p) for p in [(-1.95,.72),(7.55,.72),(7.55,-.02),(0,-.02),(0.,-1.04),(-1.76,-1.12),(-1.95,-.6)]])
NORTH = Polygon([(303.2,187.15),(310.5,188.62),(310.42,189.2),(303.1,187.75)])
# 언덕 아래 기와집 B2119의 서쪽과 남쪽 면
FACES = [(np.array([314.86,192.75]),np.array([.409,-.912]),np.array([-.912,-.409]),11.11),(np.array([319.41,182.61]),np.array([.914,.405]),np.array([.405,-.914]),9.9)]

# 공터 동쪽 집 B2113 앞의 낮은 채. 평평한 지붕과 앞벽을 걷고 TeaLane.gd의 lot_house가 박공과 헛간으로 짓는다.
ANNEX = Polygon([(311.6,208.75),(312.75,208.2),(316.05,198.75),(316.4,198.1),(315.9,196.2),(311.6,196.2)])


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


def paving(z,mask,x0,y0,scale):
    left,low = 290,171
    iy,ix = np.indices((40*scale,31*scale)); iy += (low-y0)*scale; ix += (left-x0)*scale
    x,y = ix/scale+x0,iy/scale+y0
    lot = contains_xy(LOT,x,y)
    z[iy[lot],ix[lot]] = LOT_Z; mask[iy[lot],ix[lot]] = False
    # 북동쪽 어귀는 찻길 높이까지 완만하게 오른다.
    ramp = (x>308.4)&(x<310.2)&(y>199.9)&(y<203.1)
    z[iy[ramp],ix[ramp]] = np.interp(x[ramp],[308.4,310.1],[LOT_Z,20.62]); mask[iy[ramp],ix[ramp]] = False
    shut = np.zeros(x.shape,bool)
    for line,r in [(LANE_WALL,.26),(HIGH_WALL,.45),(SIDE_WALL,.4),(EAST_WALL,.24),(LOWER_WALL,.3)]:
        shut |= contains_xy(LineString(line).buffer(r,cap_style='flat'),x,y)
    e = np.stack([x,y],-1)-AT; u,w = e@U,e@W
    shut |= (u>-2.0)&(u<7.6)&(w>-1.2)&(w<.74)
    shut |= contains_xy(NORTH.buffer(.02),x,y)
    # 찻집 서쪽에 붙은 낮은 헛간
    shut |= contains_xy(Polygon([(300.6,186.9),(303.6,188.0),(304.1,187.2),(303.,186.)]),x,y)
    mask[iy[shut],ix[shut]] = True
    level = np.full(x.shape,np.nan)
    for lo,hi,h in STEPS:
        level[(u>DOOR[0])&(u<DOOR[1])&(w>=lo)&(w<hi)] = h
    ok = np.isfinite(level)
    z[iy[ok],ix[ok]] = level[ok]; mask[iy[ok],ix[ok]] = False


def plants(path):
    rows = json.loads(path.read_text()); rng = np.random.default_rng(73)
    zone = LOT.buffer(.35).union(STRIP.buffer(.3)).union(NORTH.buffer(.25)).union(LineString(EAST_WALL).buffer(.55)).union(LineString(LOWER_WALL).buffer(.85))
    keep = []
    for r in rows:
        x,y = r[1],-r[3]
        if r[0]=='sakura' and abs(x-302.44)<.1 and abs(y-195.19)<.1:
            # 공터 한가운데의 벚나무는 윗집 담 옆으로 옮긴다.
            r[1],r[2],r[3] = 295.4,20.36,-198.4
            keep.append(r)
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
