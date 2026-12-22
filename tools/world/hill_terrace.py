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
        if contains_xy(OLD[1].buffer(1.),x,y) and not contains_xy(OLD[2].buffer(3.4),x,y):
            keep.append(['sedge' if rng.random()<.8 else 'shrub',round(x,3),8.66,round(-y,3),round(rng.uniform(.5,.9),3),round(rng.uniform(-3,3),3)])
    path.write_text(json.dumps(keep,separators=(',',':')))
