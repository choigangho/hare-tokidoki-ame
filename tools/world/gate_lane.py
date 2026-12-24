"""신사 동쪽 문 밖의 북쪽 골목(GateLane.gd). N049·N046·N040·N037.
비탈로 1.8 m 오르던 길을 집 바닥 높이로 낮추고, 북쪽은 shrine_corner.py의 모퉁이로 이어진다."""
import json
import numpy as np
from shapely import LineString,Polygon,contains_xy

WEST = [(305.75,223.95),(305.31,225.69),(304.7,228.3),(303.95,231.5),(303.2,234.7),(302.6,237.3),(302.3,239.2),(302.25,241.2),(302.45,243.3),(302.6,244.2)]
EAST = [(307.55,224.15),(308.1,225.0),(307.97,226.36),(305.27,237.98),(305.12,239.2),(304.95,241.4),(304.75,243.0),(304.75,244.2)]
AREA = Polygon([*WEST,*EAST[::-1]])
# 골함석 집이 옆 골목 쪽으로 나온 덧채(GateLane.gd zinc_side). 어귀를 사진처럼 좁힌다.
ANNEX = Polygon([(307.97,226.4),(308.37,224.62),(310.66,225.35),(310.3,226.9)])
# 덧채와 크림색 집 헛간 사이. 옛 벽이 섰던 자리라 바닥을 따로 연다. 높이는 GateStone.gd fork_y와 같다.
NOOK = Polygon([(307.6,223.9),(309.0,223.4),(312.9,224.6),(312.7,226.2),(311.0,226.0),(310.7,225.3),(308.4,224.6)])
LEVEL_Y,LEVEL_Z = [224.,226.,232.,239.2,244.2],[22.60,22.56,22.66,22.90,23.05]
# 돌계단 밑에서 남쪽으로 가는 길. 사진보다 80 cm 솟아 있던 것을 고른다(GateStone.gd ROAD_N·ROAD_Y).
SOUTH = Polygon([(308.1,213.3),(307.55,215.4),(307.1,217.),(306.78,218.6),(306.72,220.2),(306.3,220.95),(307.5,222.25),(306.15,223.9),(307.55,224.15),(308.95,223.6),(311.47,213.3)])
SOUTH_N,SOUTH_Y = [213.3,215.5,218.,222.,224.15],[22.90,22.78,22.66,22.60,22.58]
HOUSE = LineString([(311.45,213.27),(309.0,223.38)])
# 새로 덧댈 집 벽(왼쪽 끝, 방향, 바깥, 길이, 걷어 낼 폭)
FACES = [((305.28,237.95),(.227,-.974),(-.974,-.227),11.95,2.3),((307.99,226.31),(.977,.214),(.214,-.977),5.42,1.9),
         ((305.12,241.51),(.219,-.976),(-.976,-.219),3.5,1.0),
         ((313.57,246.99),(-.974,-.226),(-.226,.974),7.96,1.2),((315.12,240.13),(-.22,.975),(.975,.22),7.03,1.2),((305.82,245.19),(.23,-.973),(-.973,-.23),3.39,1.3)]

# 크림색 집은 통째로 걷고 GateLane.gd의 cream_house가 다시 짓는다. 동쪽은 이웃집 벽에 닿으므로 자기 벽까지만 걷는다.
CREAM = Polygon([(318.25,226.33),(318.0,227.3),(308.0,224.2),(311.0,210.7),(322.35,214.4),(322.05,215.22)])
CREAM_LOT = Polygon([(309.0,223.38),(311.8,211.8),(322.,215.2),(318.2,226.3)])


def height(y):
    return np.interp(y,LEVEL_Y,LEVEL_Z)


def clear(name,pos,tri,faces=None,high=28.2):
    if not len(tri) or not name.startswith('H_'):
        return tri
    q = pos[tri]; x,y = q[...,0],-q[...,2]; gone = np.zeros(len(tri),bool)
    # 빨래 장대와 창틀은 벽에 닿은 면까지, 벽과 지붕은 앞으로 나온 것만 걷는다.
    near = .03 if any(k in name for k in ('wall','found','roof','ridge','soffit')) else -.04
    for a,u,n,size,deep in faces or FACES:
        e = np.stack([x,y],-1)-np.array(a); s,d = e@np.array(u),e@np.array(n)
        hit = (s>-.4).all(1)&(s<size+.35).all(1)&(d>near).all(1)&(d<deep).all(1)&(q[...,1]>21.).all(1)&(q[...,1]<high).all(1)
        if any(k in name for k in ('soffit','fascia','gutter')) or ('roof' in name or 'ridge' in name):
            hit &= (q[...,1]<27.2).all(1)
        gone |= hit
    if faces is None:
        inside = contains_xy(CREAM,x.mean(1),y.mean(1)) if name=='H_roof_tin' else contains_xy(CREAM,x,y).all(1)
        gone |= inside&(q[...,1]>21.).all(1)&(q[...,1]<31.).all(1)
    return tri[~gone]


def curb(name,pos,tri):
    """신사 석축을 가로질러 앞으로 나와 있던 옛 길 턱의 끝(N040)을 뺀다."""
    if not name.startswith('R_') or not len(tri):
        return tri
    q = pos[tri]; x,y = q[...,0],-q[...,2]
    end = (x>304.6).all(1)&(x<305.5).all(1)&(y>226.9).all(1)&(y<227.25).all(1)&(x.max(1)>305.35)&(np.ptp(q[...,1],axis=1)>.5)
    return tri[~end]


def fork(x,y):
    low = np.where(x<308.5,22.27-(x-308.5)*.157,np.interp(x,[308.5,312.2,313.],[22.27,21.69,21.64]))
    t = np.clip((x-311.5)/2.,0,1); low = low-(y-226.)*.042*(1-t*t*(3-2*t))
    t = np.clip((x-307.4)/.8,0,1); return 22.54+(low-22.54)*t*t*(3-2*t)


def paving(z,mask,x0,y0,scale):
    left,low = 300,222
    iy,ix = np.indices((24*scale,11*scale)); iy += (low-y0)*scale; ix += (left-x0)*scale
    x,y = ix/scale+x0,iy/scale+y0
    zone = contains_xy(AREA,x,y)
    z[iy[zone],ix[zone]] = height(y[zone])-.22*np.clip(x[zone]-307.3,0,1)*(y[zone]<226.5); mask[iy[zone],ix[zone]] = False
    shut = contains_xy(LineString(WEST).buffer(.42),x,y)&(y>224.6)
    shut |= contains_xy(LineString(EAST[2:]).buffer(.38),x,y)&(y>226.6)
    mask[iy[shut],ix[shut]] = True
    left,low = 304,212
    iy,ix = np.indices((14*scale,9*scale)); iy += (low-y0)*scale; ix += (left-x0)*scale
    x,y = ix/scale+x0,iy/scale+y0
    zone = contains_xy(SOUTH,x,y)&~contains_xy(HOUSE.buffer(.50),x,y)
    z[iy[zone],ix[zone]] = np.interp(y[zone],SOUTH_N,SOUTH_Y)
    shut = contains_xy(LineString([(308.45,210.5),(308.5,212.4),(307.95,213.9),(307.45,215.4),(307.,217.),(306.68,218.6),(306.62,220.15)]).buffer(.40),x,y)
    zone = contains_xy(NOOK,x,y)
    z[iy[zone],ix[zone]] = fork(x[zone],y[zone]); mask[iy[zone],ix[zone]] = False
    shut |= contains_xy(ANNEX.buffer(.30),x,y)
    shut |= contains_xy(CREAM_LOT.buffer(.38),x,y)
    mask[iy[shut],ix[shut]] = True


def plants(path):
    rows = json.loads(path.read_text()); rng = np.random.default_rng(40)
    zone = AREA.buffer(.35)
    keep = [r for r in rows if not contains_xy(zone,r[1],-r[3])]
    print('[town12] 신사 동쪽 문 밖 골목의 풀',len(rows)-len(keep),'포기 제거')
    way = LineString(WEST)
    for t in np.arange(1.8,way.length-.6,.55):
        if rng.random()<.5:
            continue
        p = np.array(way.interpolate(t).coords[0])+np.array([.50,.1])
        keep.append([str(rng.choice(['sedge','fern'])),*np.round([p[0],height(p[1])-.03,-p[1],rng.uniform(.25,.5),rng.uniform(-3,3)],3).tolist()])
    path.write_text(json.dumps(keep,separators=(',',':')))
