"""신사 동쪽 문 밖의 북쪽 골목(GateLane.gd). N049·N046·N040·N037.
비탈로 1.8 m 오르던 길을 집 바닥 높이로 낮추고, 북쪽은 shrine_corner.py의 모퉁이로 이어진다."""
import json
import numpy as np
from shapely import LineString,Polygon,contains_xy

WEST = [(305.75,223.95),(305.31,225.69),(304.7,228.3),(303.95,231.5),(303.2,234.7),(302.6,237.3),(302.3,239.2),(302.25,241.2),(302.45,243.3),(302.6,244.2)]
EAST = [(307.55,224.15),(308.1,225.0),(307.97,226.36),(305.27,237.98),(305.12,239.2),(304.95,241.4),(304.75,243.0),(304.75,244.2)]
AREA = Polygon([*WEST,*EAST[::-1]])
LEVEL_Y,LEVEL_Z = [224.,226.,232.,239.2,244.2],[22.60,22.56,22.66,22.90,23.05]
# 새로 덧댈 집 벽(왼쪽 끝, 방향, 바깥, 길이, 걷어 낼 폭)
FACES = [((305.28,237.95),(.227,-.974),(-.974,-.227),11.95,2.3),((307.99,226.31),(.977,.214),(.214,-.977),5.42,1.1),
         ((318.22,226.29),(-.954,-.301),(-.301,.954),9.67,1.1),((309.0,223.38),(.236,-.972),(-.972,-.236),11.97,1.45),((305.12,241.51),(.219,-.976),(-.976,-.219),3.5,1.0),
         ((313.57,246.99),(-.974,-.226),(-.226,.974),7.96,1.2),((315.12,240.13),(-.22,.975),(.975,.22),7.03,1.2),((305.82,245.19),(.23,-.973),(-.973,-.23),3.39,1.3)]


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
    return tri[~gone]


def paving(z,mask,x0,y0,scale):
    left,low = 300,222
    iy,ix = np.indices((24*scale,11*scale)); iy += (low-y0)*scale; ix += (left-x0)*scale
    x,y = ix/scale+x0,iy/scale+y0
    zone = contains_xy(AREA,x,y)
    z[iy[zone],ix[zone]] = height(y[zone])-.22*np.clip(x[zone]-307.3,0,1)*(y[zone]<226.5); mask[iy[zone],ix[zone]] = False
    shut = contains_xy(LineString(WEST).buffer(.42),x,y)&(y>224.6)
    shut |= contains_xy(LineString(EAST[2:]).buffer(.38),x,y)&(y>226.6)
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
