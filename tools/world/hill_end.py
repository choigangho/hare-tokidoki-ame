"""위 골목 동쪽 끝의 돌계단 어귀(HillEnd.gd). N094·N097, 그 너머 N089·N083.
b는 계단을 오르는 쪽, a는 오른쪽(동)으로 잰다. 북쪽 풀 비탈 앞에는 높은 석축을 세운다."""
import json
import numpy as np
from shapely import LineString,Polygon,contains_xy

FOOT = np.array([344.95,182.35]); UP = np.array([-.286,.958]); SIDE = np.array([.958,.286])
COUNT,RUN,LOW,TOP = 22,.27,13.14,16.98
HIGH = [(345.85, 182.75), (346.75, 183.8), (348.72, 184.85), (350.1, 185.65), (351.45, 186.38), (352.8, 187.02), (354.2, 187.65), (355.6, 188.28), (357.0, 188.85), (358.6, 189.2), (360.6, 189.65)]
CORNER = [(343.1,181.40),(344.12,181.92),(344.0,182.35)]


def spot(a,b):
    return FOOT+a*SIDE+b*UP


END = COUNT*RUN
AREA = Polygon([spot(-.95,-.12),spot(.95,-.12),spot(.95,END+.35),spot(-.95,END+.35)])


def paving(z,mask,x0,y0,scale):
    left,low = 338,178
    iy,ix = np.indices((14*scale,25*scale)); iy += (low-y0)*scale; ix += (left-x0)*scale
    p = np.stack([ix/scale+x0,iy/scale+y0],-1); e = p-FOOT; a,b = e@SIDE,e@UP
    shut = contains_xy(LineString(HIGH).buffer(.24),p[...,0],p[...,1])|contains_xy(LineString(CORNER).buffer(.3),p[...,0],p[...,1])
    shut |= (abs(a)<1.15)&(b>-.05)&(b<END+.3)
    mask[iy[shut],ix[shut]] = True
    level = np.full(a.shape,np.nan)
    climb = (abs(a)<.70)&(b>-.45)&(b<END+.8)
    level[climb] = LOW+(TOP-LOW)/COUNT*np.clip(np.floor(b[climb]/RUN)+1,0,COUNT)
    ok = np.isfinite(level)
    z[iy[ok],ix[ok]] = level[ok]; mask[iy[ok],ix[ok]] = False


def plants(path):
    rows = json.loads(path.read_text()); rng = np.random.default_rng(94)
    zone = AREA.buffer(.4).union(LineString(HIGH).buffer(.5))
    keep = [r for r in rows if not contains_xy(zone,r[1],-r[3])]
    way = LineString(HIGH)
    # 석축 위로 넘어오는 덤불
    for t in np.arange(1.2,way.length-1.,.8):
        x,y = np.array(way.interpolate(t).coords[0])+rng.normal(0,.1,2)+[-.35,.75]
        top = np.interp(x,[346,350,354,360.6],[16.35,16.35,15.9,14.9])
        keep.append(['shrub' if rng.random()<.8 else 'ajisai',*np.round([x,top-.15,-y,rng.uniform(.55,.85),rng.uniform(-3,3)],3).tolist()])
    print('[town12] 언덕 동쪽 끝의 풀',len(rows)-len(keep),'포기 감소')
    path.write_text(json.dumps(keep,separators=(',',':')))
