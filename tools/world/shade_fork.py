"""숲 그늘 갈림길 N302·N278·N275·N237(ShadeFork.gd). 넓은 찻길을 사진처럼 석축과 흰 난간 사이의 좁은 비탈길로 바꾸고,
가운데에서 오른쪽 숲으로 오르는 돌계단과 작은 돌집 앞자리를 낸다. 길가 두 집(B2253·B2254)과 아래의 3층집(B2252)은 걷고
ShadeHomes.gd의 옛 2층집, ShadeFoot.gd의 갈색 헛간과 ShadeFork.gd의 덩굴 창고가 대신 선다. 자리와 높이는 ShadeFork.json을 함께 읽는다."""
import json
from functools import cache
from pathlib import Path

import numpy as np
from shapely import Polygon,contains_xy,union_all

import bank_fork
import garage_row

FORK = json.loads((Path(__file__).resolve().parents[2]/'game/world/districts/west/ShadeFork.json').read_text())
HOMES = ('B2253','B2254','B2252')
LOW,HIGH = bank_fork.ribbon(FORK['low']),bank_fork.ribbon(FORK['high'])
STEPS,WOOD = bank_fork.flight(FORK['steps']),bank_fork.flight(FORK['wood'])
APRON,TOP,NICHE = (Polygon(FORK[k]) for k in ('apron','top','niche'))
FLOOR = union_all([LOW,HIGH,STEPS,WOOD,APRON,TOP,NICHE]).buffer(.012)
ZONE = Polygon(FORK['zone'])


def beyond(row,at,way):
    """새 바닥의 끝 선 바깥쪽. 옛 길과 이어지도록 막지도 자르지도 않는다."""
    axis = np.array(row['axis'])[:,:2]; p = axis[at]; d = (axis[at]-axis[at-way])/np.linalg.norm(axis[at]-axis[at-way])
    side = np.array([d[1],-d[0]])*2.6
    return Polygon([p-side,p+side,p+side+d*3,p-side+d*3])


# 원본대로 다시 지은 비탈길 아래 끝의 두 집(ShadeFoot.gd)과 위 끝 석축 위의 집(ShadeTop.gd). 터와 걷기 지도는 그대로 막아 둔다.
REBUILT = ('B1655','B2290','B2259')
# 서쪽 기와집과 풀밭 담 사이. 흙을 걷고 낮은 함석지붕을 덮는다.
TIN = Polygon([(-5.35,59.85),(-3.2,62.0),(-3.4,62.58),(-4.3,63.32),(-5.3,64.2),(-6.6,65.08),(-8.,65.95),(-10.,67.35),(-11.9,68.9),(-13.98,65.85)])
# 헛간 앞의 풀밭. 풀은 ShadeFoot.gd가 심는다.
LOT = Polygon([(-1.6,62.4),(-3.2,62.0),(-12.4,69.2),(-6.7,78.),(.9,73.),(3.2,69.6),(.2,64.5)])

# 위 끝(ShadeTop.gd): 계단 왼쪽 기둥을 뚫고 나오던 옛 비탈 흙과, 새 석축이 들어선 자리의 풀.
PIER = Polygon([(28.3,102.3),(29.0,103.6),(30.0,103.0),(30.1,102.2),(29.75,101.5),(29.2,101.2)])
CROWN = Polygon([(31.0,100.8),(31.0,99.3),(33.0,97.5),(37.0,95.6),(41.2,95.3),(41.2,96.6),(36.5,98.6),(34.2,101.),(35.6,107.8),(34.8,108.),(32.3,102.4)])


ENDS = union_all([beyond(FORK['low'],0,-1),beyond(FORK['high'],-1,1)])
CUT = ZONE.difference(ENDS).union(FLOOR).buffer(.001)
CUT = max(getattr(CUT,'geoms',[CUT]),key=lambda g:g.area)


def tilt(x,y):
    """위쪽 끝은 오른쪽이 높은 옛 길과 만난다. 마지막 2m에서 오른쪽을 들어 올려 턱을 없앤다."""
    axis = np.array(FORK['high']['axis'])[:,:2]
    way = (axis[-1]-axis[-2])/np.linalg.norm(axis[-1]-axis[-2])
    s = (x-axis[-1,0])*way[0]+(y-axis[-1,1])*way[1]; r = (x-axis[-1,0])*way[1]-(y-axis[-1,1])*way[0]
    t = np.clip(s/2+1,0,1)
    return FORK['tilt']*t*t*(3-2*t)*np.clip(r/FORK['high']['half'][-1],0,1)


def level(x,y):
    low = bank_fork.along(np.array(FORK['low']['axis']),x,y)
    axis = np.array(FORK['low']['axis'])[:,:2]
    # 돌집 앞자리와 계단 앞은 길 가장자리의 기울기에서 시작해 평평해진다.
    far = np.min([np.hypot(x-a,y-b) for a,b in axis],axis=0)
    t = np.clip((far-.8)/.88,0,1); t = t*t*(3-2*t)
    h = np.full(x.shape,np.nan)
    for area,value in [(APRON,low+t*(FORK['wood']['foot'][2]-.02-low)),(NICHE,low+t*(FORK['niche_level']-low)),(TOP,np.full(x.shape,FORK['wood']['top'][2])),
                       (LOW,low),(HIGH,bank_fork.along(np.array(FORK['high']['axis']),x,y)+tilt(x,y)),
                       (STEPS,bank_fork.tread(FORK['steps'],x,y)),(WOOD,bank_fork.tread(FORK['wood'],x,y))]:
        h = np.where(contains_xy(area.buffer(.012),x,y),value,h)
    return h


def paving(z,mask,x0,y0,scale):
    a,b,c,d = ZONE.bounds
    iy,ix = np.indices((int((d-b+2)*scale),int((c-a+2)*scale)))
    iy += int((b-1-y0)*scale); ix += int((a-1-x0)*scale)
    x,y = ix/scale+x0,iy/scale+y0
    shut = contains_xy(ZONE.difference(FLOOR).difference(ENDS),x,y)
    mask[iy[shut],ix[shut]] = True
    h = level(x,y)
    # 돌집과 그 뒤, 계단 끝의 널문 앞은 막는다.
    shrine = Polygon(FORK['shrine'])
    on = contains_xy(FLOOR,x,y)&np.isfinite(h)&~contains_xy(shrine,x,y)
    z[iy[on],ix[on]] = h[on]; mask[iy[on],ix[on]] = False
    shut = contains_xy(shrine,x,y); mask[iy[shut],ix[shut]] = True


@cache
def lots():
    rows = {h['id']:Polygon(h['poly']) for h in json.loads(garage_row.MAP.read_text())['houses'] if h['id'] in (*HOMES,*REBUILT,'B2250')}
    return union_all([rows[k].buffer(1.5 if k in ('B2253','B2254') else .9) for k in (*HOMES,*REBUILT)]).difference(rows['B2250'].buffer(.12))


def raze(name,pos,tri):
    """길가의 세 집과 아래 끝의 두 집"""
    if not len(tri) or not name.startswith(('H_','B_')):
        return tri
    q = pos[tri]; a,b,c,d = lots().bounds
    ids = np.flatnonzero(((q[:,:,0]>a)&(q[:,:,0]<c)&(-q[:,:,2]>b)&(-q[:,:,2]<d)).all(1))
    if not len(ids):
        return tri
    keep = np.ones(len(tri),bool)
    keep[ids[garage_row.whole(q[ids],lots())]] = False
    return tri[keep]


def walls(name,pos,tri):
    """옛 길의 턱과 배수로, 집터 석축. 바닥은 CUT에서 이미 도려냈다."""
    if not len(tri) or not name.startswith(('W_','T_terrace','R_','T_ground')):
        return tri
    q = pos[tri]; m = q.mean(1)
    area = CUT.union(TIN).buffer(-.02) if name.startswith(('R_','T_ground')) else ZONE.difference(ENDS).buffer(.12).union(TIN.buffer(.3))
    old = contains_xy(area,m[:,0],-m[:,2])
    if name=='T_ground':
        n = np.cross(q[:,1]-q[:,0],q[:,2]-q[:,0])
        old &= abs(n[:,1])<.2*np.linalg.norm(n,axis=1)
    return tri[~old]


def brink(parts):
    for name,rgb,pos,normals,uv,tri in parts:
        m = pos[tri].mean(1)
        yield name,rgb,pos,normals,uv,tri[~contains_xy(ZONE.buffer(.2).union(TIN.buffer(.35)),m[:,0],-m[:,2])]


def clear(rows):
    """새 길과 옛 집터의 풀과 나무를 걷는다. 숲은 ShadeFork.gd가 심는다."""
    area = union_all([ZONE.buffer(.5),TIN.buffer(.4),LOT,CROWN,PIER,lots()])
    return [r for r in rows if not contains_xy(area,r[1],-r[3])]
