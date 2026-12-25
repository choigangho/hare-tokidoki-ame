"""산 위 호텔 앞마당과 주차장 F118·F116·F110(HotelYard.gd).
석축 옆 계단이 호텔 벽을 따라 앞마당까지 곧장 오르고, 왼쪽 높은 자리는 붉은 난간을 두른 주차장이다.
옛 옆 계단과 굽은 난간, 도랑을 걷고 바닥을 한 장으로 잇는다. 자리와 높이는 HotelYard.json을 함께 읽는다."""
import json
from pathlib import Path
import numpy as np
from scipy.interpolate import RBFInterpolator
from shapely import LineString,Polygon,contains_xy,union_all
import stone_ridge

PLAN = json.loads((Path(__file__).resolve().parents[2]/'game/world/districts/west/HotelYard.json').read_text())
STEPS,SLOPE = PLAN['steps'],PLAN['slope']


def strip(row,a=0.,b=1.):
    (l0,l1),(r0,r1) = np.array(row['left']),np.array(row['right'])
    return [l0+(l1-l0)*a,r0+(r1-r0)*a,r0+(r1-r0)*b,l0+(l1-l0)*b]


YARD = Polygon(PLAN['yard'])
CLIMB = union_all([Polygon(strip(STEPS)),Polygon(strip(SLOPE))])
FLOOR = union_all([YARD,CLIMB]).buffer(.012)
HOTEL = Polygon(PLAN['hotel'])
# 북쪽은 막아 둔 옛 찻길과, 서쪽은 석축 옆 계단의 마지막 단과 이어진다.
ROAD = Polygon([(70.4,267.6),(76.,267.6),(76.,271.),(70.4,271.)])
OLD = Polygon([(73.18,254.8),(76.34,251.64),(75.,250.3),(71.8,253.5)])
# 계단과 호텔 벽 사이의 비스듬한 시멘트 턱
BERM = Polygon([(76.34,251.64),(80.28,253.59),(82.38,255.62),(82.72,255.31),(77.55,249.85),(75.8,250.5)])
# 걷어 내는 것: 옛 옆 계단, 굽은 찻길 가장자리의 도랑과 돌담, 계단과 호텔 사이의 턱
ZONE = union_all([FLOOR.buffer(.55),BERM.buffer(.3)]).difference(ROAD.union(OLD))
CUT = FLOOR.difference(ROAD.union(OLD)).buffer(.001)
CUT = max(getattr(CUT,'geoms',[CUT]),key=lambda g:g.area)
_points = np.array(PLAN['level'])
_sheet = RBFInterpolator(_points[:,:2],_points[:,2],kernel='thin_plate_spline',smoothing=.02)
def parked(row,out=.12):
    """세워 둔 차와 상 [동, 북, 앞이 향한 방위, 길이, 폭]"""
    x,y,turn,long,wide = row; a = np.radians(turn); f = np.array([np.sin(a),np.cos(a)])*(long/2+out); s = np.array([np.cos(a),-np.sin(a)])*(wide/2+out)
    c = np.array([x,y])
    return Polygon([c+f+s,c+f-s,c-f-s,c-f+s])


# 임도 차단기 너머는 막는다.
GATE = Polygon([(69.3,264.55),(76.6,267.82),(79.,271.),(66.,271.),(66.,264.55)])
SHUT = union_all([GATE,*(parked(row) for row in PLAN['parked'].values())])
# 발 폭 안쪽까지만 디딘다. 난간과 벽 쪽은 조금 물린다.
OPEN = union_all([YARD.buffer(-.16),CLIMB.buffer(-.03),Polygon(strip(SLOPE)).buffer(.3).intersection(FLOOR)])


def paving(z,mask,x0,y0,scale):
    a,b,c,d = ZONE.bounds
    iy,ix = np.indices((int((d-b+2)*scale),int((c-a+2)*scale)))
    iy += int((b-1-y0)*scale); ix += int((a-1-x0)*scale)
    x,y = ix/scale+x0,iy/scale+y0
    shut = contains_xy(union_all([ZONE,HOTEL,GATE]),x,y)
    mask[iy[shut],ix[shut]] = True
    on = contains_xy(YARD.buffer(.05).intersection(OPEN).difference(SHUT),x,y)
    z[iy[on],ix[on]] = _sheet(np.stack([x[on],y[on]],axis=1)); mask[iy[on],ix[on]] = False
    def lay(quad,h0,h1,area=None):
        part = Polygon(quad).buffer(.02)
        hit = contains_xy(part if area is None else part.intersection(area),x,y)
        t = stone_ridge.slope(quad,x[hit],y[hit])
        z[iy[hit],ix[hit]] = h0+(h1-h0)*t; mask[iy[hit],ix[hit]] = False
    lay(strip(SLOPE),SLOPE['low'],SLOPE['high'],CLIMB.buffer(-.03).union(OPEN))
    # 단은 stone_ridge.py의 오르막과 같은 꼴: 왼쪽은 수레 비탈, 오른쪽은 돌턱을 박은 디딤이다.
    n = STEPS['count']; each = (STEPS['high']-STEPS['low'])/n
    for i in range(n):
        p,q,r,s = strip(STEPS,i/n,(i+1)/n); low = STEPS['low']+i*each
        u,v = p+(q-p)*stone_ridge.RAMP,s+(r-s)*stone_ridge.RAMP
        lay([p,u,v,s],low,low+each)
        lay([u,q,r,v],low+stone_ridge.RISER,low+each)


# 석축 옆 오르막의 왼쪽에 남아 있던 옛 단의 끝. 그 자리는 HotelYard.gd가 물길과 흙으로 메운다.
EDGE = LineString([p[0] for p in stone_ridge.CLIMB[4:]])
SPILL = EDGE.buffer(2.2).difference(union_all([stone_ridge.AREA,FLOOR]))


def walls(name,pos,tri):
    if not len(tri) or not name.startswith(('W_','T_terrace','R_','T_ground')):
        return tri
    q = pos[tri]; m = q.mean(1)
    # 바닥은 CUT에서 도려냈다. 남은 조각 가운데 옛 도랑과 담만 걷는다.
    old = contains_xy(ZONE.buffer(.15).difference(ROAD.union(OLD)) if name!='T_ground' else CUT.buffer(-.02),m[:,0],-m[:,2])
    if name.startswith('R_'):
        old |= contains_xy(SPILL,m[:,0],-m[:,2])
    return tri[~old]


def brink(parts):
    area = ZONE.buffer(.35).difference(ROAD)
    for name,rgb,pos,normals,uv,tri in parts:
        m = pos[tri].mean(1)
        yield name,rgb,pos,normals,uv,tri[~contains_xy(area,m[:,0],-m[:,2])]


def trim(result):
    """옛 옆 계단의 난간과 단 코를 뺀다. 새 난간은 HotelYard.gd가 세운다."""
    result[:] = [r for r in result if r['lane']!='LN003']
    area = ZONE.buffer(.4)
    for r in result:
        r['rails'] = [line for line in r['rails'] if not any(contains_xy(area,p[0],p[1]) for p in line)]


# 사진에 보이는 언덕의 벚나무 두 그루, 주차장 밑 대숲
CHERRY = [(79.3,268.6,1.0,.7),(84.6,268.2,.92,2.4)]
BAMBOO = [(64.1,256.2),(63.3,257.6),(64.4,258.9),(63.2,260.3),(64.2,261.8),(62.6,262.6),(65.1,263.9),(63.6,264.9),(62.2,259.0),(65.2,254.7),(63.9,254.6),(66.6,254.3),(61.9,261.2),(66.2,265.4)]


def plants(rows,level):
    """옛 길섶 풀과, 사진에 없는 수국을 걷는다."""
    near = union_all([ZONE.buffer(.6),HOTEL.buffer(1.)]); hill = Polygon([(74,262),(94,262),(94,292),(74,292)])
    keep = [r for r in rows if not contains_xy(near,r[1],-r[3]) and not (contains_xy(hill,r[1],-r[3]) and (r[0]=='ajisai' or r[0]=='kusu' and -r[3]<272))]
    print('[town12] 호텔 앞마당의 옛 풀과 나무',len(rows)-len(keep),'그루 제거')
    for x,y,size,turn in CHERRY:
        keep.append(['sakura',x,round(level(x,y)-.05,3),-y,size,turn])
    for i,(x,y) in enumerate(BAMBOO):
        keep.append(['bamboo',x,round(level(x,y)-.05,3),-y,round(.95+.12*(i%3),2),round(i*1.7%6.2,3)])
    return keep
