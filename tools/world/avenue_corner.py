"""건널목 건너편 샛길 모퉁이(AvenueCorner.gd). B2522를 헐고 B2532 앞쪽과 B2521 북쪽 날개의 창·차양을 걷는다.
N190·N187·N186·N182·N184 사진에서 읽은 흰 타일 건물, 베이지색 건물, 검은 박공집이 그 자리를 덮는다."""
import json
import numpy as np
from shapely import Polygon,LineString,contains_xy,unary_union

TILE = Polygon([(328.4,114.7),(319.4,110.6),(316.8,116.2),(325.8,120.3)])
# 새 벽이 감싸는 몸체. 이 안쪽의 옛 면은 남겨도 보이지 않는다.
NEWS = Polygon([(326.05,120.3),(333.25,123.65),(335.5,118.8),(328.3,115.4)])
# 동쪽 유료 주차장(옛 B2533·B2534와 B2537의 서쪽 절반)
PARK = Polygon([(333.75,124.1),(344.72,129.05),(347.72,122.75),(347.65,121.05),(344.7,119.0),(339.7,116.7),(336.2,118.9)]); PARK_Z = 4.50
ROWS = Polygon([(343.2,122.6),(336.1,119.3),(333.8,124.1),(340.9,127.3)]).union(Polygon([(344.7,118.9),(339.6,116.5),(337.9,119.8),(343.1,122.2)])).union(Polygon([(350.8,126.),(346.5,124.1),(347.6,121.8),(344.6,120.4),(341.3,127.5),(348.5,130.9)])).union(Polygon([(355.1,125.2),(352.2,123.8),(348.9,131.1),(351.9,132.4)]))
# 구릿빛 삼층집 두 채(BronzeRow.gd)가 서는 자리
BRONZE = Polygon([(344.8,129.2),(348.6,130.95),(351.98,132.42),(355.1,125.2),(351.6,123.6),(347.8,122.7)])
TOWER = Polygon([(345.1,119.9),(352.,123.),(354.4,116.9),(347.4,114.)])
DARK = Polygon([(310.62,107.62),(314.8,109.5),(317.0,104.6),(312.8,102.7)])
LOT = Polygon([(307.85,112.15),(310.72,107.55),(314.85,109.45),(313.05,113.55),(310.6,113.6)])
KEEP = unary_union([Polygon(p) for p in (
    [(323.1,100.6),(322.,100.2),(315.3,115.),(316.5,115.6)],
    [(329.,102.9),(323.2,100.8),(320.,108.7),(322.1,109.6),(321.7,110.2),(325.3,112.)],
    [(333.,104.4),(329.2,102.9),(325.2,113.1),(329.,114.7)],[(336.,105.8),(333.3,104.8),(328.8,115.9),(331.4,117.1)],
    [(357.9,129.6),(354.5,128.),(352.3,132.6),(355.8,134.4)],[(357.3,121.7),(353.7,120.2),(352.3,123.4),(356.,124.9)],[(362.,128.2),(355.8,125.4),(354.6,127.7),(360.9,130.6)],[(348.,110.5),(342.7,108.3),(339.7,115.9),(345.,117.9)],
    [(335.8,118.2),(337.9,119.),(342.4,108.),(336.5,105.6),(331.5,117.8)],[(353.3,119.9),(352.7,119.6),(355.4,112.6),(348.8,110.1),(344.8,120.),(352.1,123.3)])])
# 새 앞면보다 길 쪽으로 나온 옛 차양과 간판, 창틀
FRONTS = [(np.array([333.25,123.65]),np.array([326.05,120.3]),2.0),(np.array([314.8,109.5]),np.array([310.62,107.62]),1.6),
          (np.array([312.8,102.7]),np.array([310.62,107.62]),-1.2),(np.array([314.8,109.5]),np.array([317.0,104.6]),1.5)]


def clear(name,pos,tri):
    if not len(tri) or not name.startswith(('H_','B_')):
        return tri
    q = pos[tri]; x,y = q[...,0],-q[...,2]
    wall = any(k in name for k in ('wall','roof','soffit','found','B_','parapet'))
    gone = contains_xy(TILE.buffer(1.5),x,y).all(1)&~contains_xy(KEEP.buffer(.12 if wall else .4),x,y).all(1)&~contains_xy(NEWS.buffer(.05),x,y).all(1)
    gone |= contains_xy(ROWS.buffer(1.4),x,y).all(1)&~contains_xy(unary_union([KEEP,NEWS]).buffer(.08 if wall else .25),x,y).all(1)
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


def trim(groups):
    """창과 갈대발처럼 묶음으로 바로 들어간 것 가운데 헐린 집에 달렸던 것을 뺀다."""
    zone = unary_union([ROWS.buffer(1.3),TILE.buffer(1.3)]).difference(unary_union([KEEP,NEWS]).buffer(.3)); cut = 0
    for key,rows in groups.items():
        if not 290<=key[0]*48+24<=370 or not -160<=key[1]*48+24<=-90:
            continue
        for i,row in enumerate(rows):
            verts,index = row[:2]
            q = np.asarray(verts)[np.asarray(index).reshape(-1,3)][...,:3]
            gone = contains_xy(zone,q[...,0],-q[...,2]).all(1)&(q[...,1]>4.7).all(1)&(q[...,1]<14.).all(1)
            if gone.any():
                cut += gone.sum(); rows[i] = (verts,np.asarray(index).reshape(-1,3)[~gone].ravel(),*row[2:])
    print('[town12] 샛길 모퉁이의 옛 창·발 삼각형',cut,'개 제거')


def lot(y):
    return np.interp(y,[107.6,113.2],[3.86,4.14])


def lower(name,pos):
    if name not in ('T_ground','T_terrace','W_ishizumi','W_rc') or not len(pos):
        return pos
    x,y = pos[:,0],-pos[:,2]
    hit = contains_xy(LOT.buffer(.35),x,y)&(pos[:,1]>3.5)&(pos[:,1]<4.6)
    base = contains_xy(unary_union([TILE.buffer(.35),NEWS.buffer(.35)]),x,y)&(pos[:,1]>4.18)&(pos[:,1]<4.8)
    park = contains_xy(PARK.buffer(.4),x,y)&(pos[:,1]>4.2)&(pos[:,1]<5.0)
    if hit.any() or base.any() or park.any():
        pos = pos.copy(); pos[hit,1] = np.minimum(pos[hit,1],lot(y[hit])-.10); pos[base,1] = 4.18; pos[park,1] = 4.2
    return pos


def paving(z,mask,x0,y0,scale):
    left,low = 305,100
    iy,ix = np.indices((26*scale,34*scale))
    iy += (low-y0)*scale; ix += (left-x0)*scale
    x,y = ix/scale+x0,iy/scale+y0
    hit = contains_xy(LOT.buffer(-.1),x,y)
    z[iy[hit],ix[hit]] = lot(y[hit]); mask[iy[hit],ix[hit]] = False
    left,low = 332,115
    iy2,ix2 = np.indices((16*scale,17*scale)); iy2 += (low-y0)*scale; ix2 += (left-x0)*scale
    hit = contains_xy(PARK.buffer(-.12).union(Polygon([(334.0,124.3),(344.5,129.0),(344.3,129.65),(333.8,124.9)])),ix2/scale+x0,iy2/scale+y0)
    z[iy2[hit],ix2[hit]] = PARK_Z; mask[iy2[hit],ix2[hit]] = False
    # 헐린 집터와 새 벽은 막는다.
    shut = contains_xy(unary_union([TILE.buffer(.1),NEWS.buffer(.2),DARK.buffer(.2)]),x,y)
    mask[iy[shut],ix[shut]] = True
    left,low = 342,120
    iy3,ix3 = np.indices((14*scale,15*scale)); iy3 += (low-y0)*scale; ix3 += (left-x0)*scale
    shut = contains_xy(BRONZE.buffer(.02),ix3/scale+x0,iy3/scale+y0)
    mask[iy3[shut],ix3[shut]] = True


def weed(path):
    rows = json.loads(path.read_text())
    zone = unary_union([LOT.buffer(.5),TILE.buffer(.6),NEWS.buffer(.6),PARK.buffer(.6)])
    # 역 앞 아파트 화단과 그 옆 3층집 자리(N339·N331). 정원수는 TrackGarden 이, 정류장 뒤 큰 덤불과 긴 생울타리는 StationWalks 가 심는다(N355·N368 잔디에는 나무가 없다).
    old = lambda r: 193<r[1]<210 and -40<r[3]<-20.5 or any(abs(r[1]-x)+abs(r[3]-z)<.1 for x,z in ((174,-32),(163,-34),(168.025,-34.377),(163.487,-21.882),(166.489,-25.619)))
    keep = [r for r in rows if not contains_xy(zone,r[1],-r[3]) and not old(r)]
    print('[town12] 샛길 모퉁이 주차 칸의 식물',len(rows)-len(keep),'포기 제거')
    path.write_text(json.dumps(keep,separators=(',',':')))
