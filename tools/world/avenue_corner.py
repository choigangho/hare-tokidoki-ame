"""건널목 건너편 샛길 모퉁이(AvenueCorner.gd). B2522를 헐고 B2532 앞쪽과 B2521 북쪽 날개의 창·차양을 걷는다.
N190·N187·N186·N182·N184 사진에서 읽은 흰 타일 건물, 베이지색 건물, 검은 박공집이 그 자리를 덮는다."""
import json
import numpy as np
from shapely import Polygon,LineString,contains_xy,unary_union

TILE = Polygon([(328.4,114.7),(319.4,110.6),(316.8,116.2),(325.8,120.3)])
# 새 벽이 감싸는 몸체. 이 안쪽의 옛 면은 남겨도 보이지 않는다.
NEWS = Polygon([(326.05,120.3),(333.25,123.65),(335.5,118.8),(328.3,115.4)])
DARK = Polygon([(310.62,107.62),(314.8,109.5),(317.0,104.6),(312.8,102.7)])
LOT = Polygon([(307.85,112.15),(310.72,107.55),(314.85,109.45),(313.05,113.55),(310.6,113.6)])
KEEP = unary_union([Polygon(p) for p in (
    [(323.1,100.6),(322.,100.2),(315.3,115.),(316.5,115.6)],
    [(329.,102.9),(323.2,100.8),(320.,108.7),(322.1,109.6),(321.7,110.2),(325.3,112.)],
    [(333.,104.4),(329.2,102.9),(325.2,113.1),(329.,114.7)],[(336.,105.8),(333.3,104.8),(328.8,115.9),(331.4,117.1)],
    [(343.2,122.6),(336.1,119.3),(333.8,124.1),(340.9,127.3)])])
# 새 앞면보다 길 쪽으로 나온 옛 차양과 간판, 창틀
FRONTS = [(np.array([333.25,123.65]),np.array([326.05,120.3]),2.0),(np.array([314.8,109.5]),np.array([310.62,107.62]),1.6),
          (np.array([312.8,102.7]),np.array([310.62,107.62]),-1.2),(np.array([314.8,109.5]),np.array([317.0,104.6]),1.5)]


def clear(name,pos,tri):
    if not len(tri) or not name.startswith(('H_','B_')):
        return tri
    q = pos[tri]; x,y = q[...,0],-q[...,2]
    wall = any(k in name for k in ('wall','roof','soffit','found','B_','parapet'))
    gone = contains_xy(TILE.buffer(1.5),x,y).all(1)&~contains_xy(KEEP.buffer(.12 if wall else .4),x,y).all(1)&~contains_xy(NEWS.buffer(.05),x,y).all(1)
    for a,b,out in FRONTS:
        size = np.linalg.norm(b-a); u = (b-a)/size; n = np.array((u[1],-u[0]))*np.sign(out)
        s,d = (x-a[0])*u[0]+(y-a[1])*u[1],(x-a[0])*n[0]+(y-a[1])*n[1]
        gone |= (s>-.4).all(1)&(s<size+.4).all(1)&(d>.02).all(1)&(d<abs(out)).all(1)&~contains_xy(KEEP.buffer(.3),x,y).all(1)
    if name=='H_plant':
        # 창가 화분 상자는 삼각형 열 개가 한 벌이다(entries.leaves).
        width = np.linalg.norm(q[:,1]-q[:,0],axis=1)
        for i in np.flatnonzero((abs(width-.24)<.001)&(abs(q[:,2,1]-q[:,0,1]-.15)<.001)&(abs(q[:,1,1]-q[:,0,1])<.001)):
            gone[i:i+10] = gone[i:i+10].any()
    return tri[~gone]


def lot(y):
    return np.interp(y,[107.6,113.2],[3.86,4.14])


def lower(name,pos):
    if name not in ('T_ground','T_terrace','W_ishizumi','W_rc') or not len(pos):
        return pos
    x,y = pos[:,0],-pos[:,2]
    hit = contains_xy(LOT.buffer(.35),x,y)&(pos[:,1]>3.5)&(pos[:,1]<4.6)
    base = contains_xy(unary_union([TILE.buffer(.35),NEWS.buffer(.35)]),x,y)&(pos[:,1]>4.18)&(pos[:,1]<4.8)
    if hit.any() or base.any():
        pos = pos.copy(); pos[hit,1] = np.minimum(pos[hit,1],lot(y[hit])-.10); pos[base,1] = 4.18
    return pos


def paving(z,mask,x0,y0,scale):
    left,low = 305,100
    iy,ix = np.indices((26*scale,34*scale))
    iy += (low-y0)*scale; ix += (left-x0)*scale
    x,y = ix/scale+x0,iy/scale+y0
    hit = contains_xy(LOT.buffer(-.1),x,y)
    z[iy[hit],ix[hit]] = lot(y[hit]); mask[iy[hit],ix[hit]] = False
    # 헐린 집터와 새 벽은 막는다.
    shut = contains_xy(unary_union([TILE.buffer(.1),NEWS.buffer(.2),DARK.buffer(.2)]),x,y)
    mask[iy[shut],ix[shut]] = True


def weed(path):
    rows = json.loads(path.read_text())
    zone = unary_union([LOT.buffer(.5),TILE.buffer(.6),NEWS.buffer(.6)])
    keep = [r for r in rows if not contains_xy(zone,r[1],-r[3])]
    print('[town12] 샛길 모퉁이 주차 칸의 식물',len(rows)-len(keep),'포기 제거')
    path.write_text(json.dumps(keep,separators=(',',':')))
