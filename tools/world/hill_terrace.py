"""선로 북쪽 언덕 위(HillTerrace.gd). 위 골목의 시야를 막던 네 층짜리 집들을 헐고 사진처럼 두 층으로 낮춘다.
자리는 옛 집터 그대로다. N164·N158·N168 사진에서 읽었다."""
import json
import numpy as np
from shapely import Polygon,contains_xy,unary_union
import rail_side

HOUSES = ('B2506','B2508','B2509','B2512','B2513','B2514')
OLD = [Polygon(p) for p in (
    [(330.2,163.2),(326.9,161.4),(323.6,159.8),(321.1,165.3),(327.6,168.9)],
    [(319.6,148.6),(314.2,146.1),(308.4,158.1),(313.8,161.)],
    [(323.6,159.8),(321.5,158.6),(324.9,151.6),(320.2,149.4),(314.3,161.6),(321.1,165.3)],
    [(334.8,165.6),(332.4,164.3),(330.2,163.2),(327.6,168.9),(332.2,171.3)],
    [(341.1,168.8),(334.8,165.6),(332.2,171.3),(338.4,174.4)],
    [(344.1,159.4),(336.8,155.9),(333.4,163.1),(340.5,166.7)])]
ZONE = unary_union([p.buffer(1.7) for p in OLD])
KEEP = Polygon([(317.6,167.9),(314.6,166.4),(315.3,164.9),(308.4,161.6),(307.6,163.2),(301.4,160.2),(297.5,156.4),(292.7,166.1),(313.9,175.3)]).buffer(.35)
# 옛 외복도와 계단까지 걸친 이야기 건물 자리
STORY = Polygon([(306.,157.),(313.,143.5),(327.5,150.5),(325.5,160.5),(322.,167.5),(312.5,163.)])


def clear(name,pos,tri):
    if not len(tri) or not name.startswith(('H_','B_')):
        return tri
    q = pos[tri]; x,y = q[...,0],-q[...,2]
    gone = contains_xy(ZONE,x,y).all(1)&~contains_xy(KEEP,x,y).any(1)&(q[...,1]>6.2).all(1)&(q[...,1]<22.).all(1)
    return tri[~gone]


def story(name,pos,tri):
    if not len(tri):
        return tri
    m = pos[tri].mean(1)
    return tri[~(contains_xy(STORY,m[:,0],-m[:,2])&(m[:,1]>8.7)&(m[:,1]<22.))]


def trim(groups):
    cut = 0
    for key,rows in groups.items():
        if not 280<=key[0]*48+24<=370 or not -200<=key[1]*48+24<=-110:
            continue
        for i,row in enumerate(rows):
            verts,index = row[:2]
            q = np.asarray(verts)[np.asarray(index).reshape(-1,3)][...,:3]
            x,y = q[...,0],-q[...,2]
            gone = contains_xy(ZONE.union(STORY).difference(KEEP),x,y).all(1)&(q[...,1]>7.6).all(1)&(q[...,1]<22.).all(1)
            if gone.any():
                cut += gone.sum(); rows[i] = (verts,np.asarray(index).reshape(-1,3)[~gone].ravel(),*row[2:])
    print('[town12] 언덕 위 헐린 집의 창·소품 삼각형',cut,'개 제거')


def plants(path):
    rows = json.loads(path.read_text()); rng = np.random.default_rng(164)
    def near(r):
        t,d = rail_side.local(r[1],-r[3])
        return (r[0]=='kaki' and 326<r[1]<350 and 140<-r[3]<158) or (20<t<66 and 17.4<d<20.8)
    keep = [r for r in rows if not near(r)]
    print('[town12] 선로 옆 큰 나무와 비탈 풀',len(rows)-len(keep),'포기 제거')
    # 작은 박공집 동쪽의 벚나무, 돌계단 동쪽 빈터의 벚나무(N187·N164)
    keep.append(['sakura',348.6,7.3,-159.4,1.15,.6]); keep.append(['sakura',310.9,8.7,-150.6,1.05,2.1])
    # 빈터의 마른 풀과 덤불
    for _ in range(60):
        x,y = rng.uniform(309.5,319.5),rng.uniform(146.,158.5)
        if contains_xy(OLD[1].buffer(1.),x,y) and not contains_xy(OLD[2].buffer(3.4),x,y) and not contains_xy(APPROACH,x,y):
            keep.append(['sedge' if rng.random()<.8 else 'shrub',round(x,3),8.66,round(-y,3),round(rng.uniform(.5,.9),3),round(rng.uniform(-3,3),3)])
    path.write_text(json.dumps(keep,separators=(',',':')))


# 아파트 서쪽 외복도와 두 계단(HillTerrace.gd outer_stairs). a는 북쪽 끝에서 선로 쪽으로, b는 벽에서 바깥으로 잰다.
STAIR = np.array([314.3,161.6]); ALONG = np.array([5.9,-12.2])/np.hypot(5.9,12.2); OUT = np.array([ALONG[1],-ALONG[0]])
DECK,YARD,TOP = 11.87,8.70,14.35
LOW_X,LOW_RUN,LOW_STEPS = 9.6,.23,17
HIGH_X,HIGH_RUN,HIGH_STEPS = .95,.25,14
TURN,FOOT = HIGH_X+(HIGH_STEPS-1)*HIGH_RUN,LOW_X+(LOW_STEPS-1)*LOW_RUN


def spot(a,b):
    return STAIR+a*ALONG+b*OUT


APPROACH = Polygon([spot(10.4,1.2),spot(14.6,1.2),spot(14.4,9.4),spot(9.6,9.4)])


def stairs(z,mask,x0,y0,scale):
    """빈터에서 외복도를 지나 위쪽 집 앞길까지. 집 앞길의 막힌 자리를 다시 열어야 하므로 upper_lane.paving 다음에 부른다."""
    left,low = 305,143
    iy,ix = np.indices((22*scale,18*scale)); iy += (low-y0)*scale; ix += (left-x0)*scale
    e = np.stack([ix/scale+x0,iy/scale+y0],-1)-STAIR; a,b = e@ALONG,e@OUT
    mask[iy,ix] |= (a>-.8)&(a<14.9)&(b>-.2)&(b<1.6)
    level = np.full(a.shape,np.nan)
    lane = (b>.10)&(b<1.22)
    level[lane&(a>-1.15)&(a<HIGH_X)] = TOP
    up = lane&(a>=HIGH_X)&(a<TURN)
    level[up] = TOP-(TOP-DECK)*(np.floor((a[up]-HIGH_X)/HIGH_RUN)+1)/HIGH_STEPS
    level[lane&(a>=TURN)&(a<LOW_X)] = DECK
    down = lane&(a>=LOW_X)&(a<FOOT)
    level[down] = DECK-(DECK-YARD)*(np.floor((a[down]-LOW_X)/LOW_RUN)+1)/LOW_STEPS
    level[lane&(a>=FOOT)&(a<14.45)] = YARD
    slab = (b>=1.22)&(b<3.5)&(a<14.45)&((a>FOOT)|((b>1.50)&(a>1.3)))
    level[slab] = YARD
    # 시멘트 바닥에서 빈터까지. 지형이 있으면 그 높이를 쓰고 없으면 메운 흙 높이를 쓴다.
    yard = (b>=3.5)&(b<9.4)&(a>4.)&(a<14.3)
    ground = z[iy,ix][yard]
    level[yard] = np.where((ground>8.6)&(ground<9.4),ground,8.60)
    ok = np.isfinite(level)
    z[iy[ok],ix[ok]] = level[ok]
    clear = ok&~(yard&~contains_xy(APPROACH,e[...,0]+STAIR[0],e[...,1]+STAIR[1]))
    mask[iy[clear],ix[clear]] = False
