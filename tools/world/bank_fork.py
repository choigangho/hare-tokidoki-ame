"""덩굴 둑 갈림길 N178·N171·N167(BankFork.gd). 아래 계단은 둑 밑 흙길로 돌아 여섯 단 위의 갈림길로 오르고,
거기서 석축 옆 좁은 돌계단과 고갯길로 갈라진다. 자리와 높이는 BankFork.json을 함께 읽는다."""
import json
from pathlib import Path
import numpy as np
from shapely import LineString,Polygon,contains_xy,union_all

FORK = json.loads((Path(__file__).resolve().parents[2]/'game/world/districts/west/BankFork.json').read_text())


def ribbon(row):
    axis = np.array(row['axis']); way = np.gradient(axis[:,:2],axis=0)
    way /= np.hypot(*way.T)[:,None]
    side = np.stack([way[:,1],-way[:,0]],axis=1)*np.array(row['half'])[:,None]
    return Polygon([*(axis[:,:2]-side),*(axis[:,:2]+side)[::-1]]).buffer(0)


def flight(row):
    a,b = np.array(row['foot'][:2]),np.array(row['top'][:2])
    way = (b-a)/np.linalg.norm(b-a); side = np.array([way[1],-way[0]])*row['half']
    return Polygon([a-side,b-side,b+side,a+side])


PATH,WEST = ribbon(FORK['path']),ribbon(FORK['west'])
LOWER,UPPER = flight(FORK['lower']),flight(FORK['upper'])
LANDING,CREST = Polygon(FORK['landing']),Polygon(FORK['crest'])
FLOOR = union_all([PATH,WEST,LOWER,UPPER,LANDING,CREST]).buffer(.01)
# 걷어 내는 옛 길: 둑을 곧장 오르던 계단, 넓은 참, 첫 계단과 두 옆길의 어귀
ZONE = union_all([FLOOR.buffer(.3),LineString([(124.35,132.3),(123.9,135.3),(123.1,139.9),(123.0,142.2),(123.7,144.6)]).buffer(1.5),
                  LineString([(117.6,134.6),(121.1,135.3),(124,135.6),(127.6,136.2),(130.9,137.4),(133.6,139.4)]).buffer(1.25)])
# 옛 길과 맞닿는 네 끝은 막지 않는다.
ENDS = union_all([LineString(p).buffer(.4) for p in ([(123.6,131.6),(125.2,131.6)],[(133.2,140.4),(134.5,138.7)],
                  [(123.2,146.9),(125.3,146.2)],[(116.9,135.2),(117.6,133.6)])])


def along(axis,x,y):
    """가장 가까운 자리의 높이"""
    best = np.full(x.shape,np.inf); h = np.zeros(x.shape)
    for a,b in zip(axis,axis[1:]):
        way = b[:2]-a[:2]
        t = np.clip(((x-a[0])*way[0]+(y-a[1])*way[1])/(way@way),0,1)
        far = (x-a[0]-t*way[0])**2+(y-a[1]-t*way[1])**2
        h = np.where(far<best,a[2]+t*(b[2]-a[2]),h); best = np.minimum(best,far)
    return h


def tread(row,x,y):
    a,b = np.array(row['foot']),np.array(row['top'])
    way = b[:2]-a[:2]; t = ((x-a[0])*way[0]+(y-a[1])*way[1])/(way@way)
    n = row['count']
    return a[2]+(b[2]-a[2])*np.clip(np.floor(t*n)+1,0,n)/n


def level(x,y):
    upper = np.array(FORK['upper']['top'])
    old = np.array([124.35,146.7]); way = old-upper[:2]
    t = np.clip(((x-upper[0])*way[0]+(y-upper[1])*way[1])/(way@way),0,1)
    h = np.full(x.shape,np.nan)
    for area,value in [(WEST,along(np.array(FORK['west']['axis']),x,y)),(PATH,along(np.array(FORK['path']['axis']),x,y)),
                       (LOWER,tread(FORK['lower'],x,y)),(LANDING,np.full(x.shape,FORK['landing_level'])),
                       (CREST,upper[2]+t*.45),(UPPER,tread(FORK['upper'],x,y))]:
        h = np.where(contains_xy(area.buffer(.012),x,y),value,h)
    return h


def paving(z,mask,x0,y0,scale):
    a,b,c,d = ZONE.bounds
    iy,ix = np.indices((int((d-b+2)*scale),int((c-a+2)*scale)))
    iy += int((b-1-y0)*scale); ix += int((a-1-x0)*scale)
    x,y = ix/scale+x0,iy/scale+y0
    shut = contains_xy(ZONE.difference(FLOOR).difference(ENDS),x,y)
    mask[iy[shut],ix[shut]] = True
    h = level(x,y); on = contains_xy(FLOOR,x,y)&np.isfinite(h)
    z[iy[on],ix[on]] = h[on]; mask[iy[on],ix[on]] = False
