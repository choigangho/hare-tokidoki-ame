"""위 골목 동쪽 끝의 돌계단 어귀(HillEnd.gd). N094·N097, 그 너머 N089·N083.
b는 계단을 오르는 쪽, a는 오른쪽(동)으로 잰다. 북쪽 풀 비탈 앞에는 높은 석축을 세운다."""
import json
import numpy as np
from shapely import LineString,Polygon,contains_xy

FOOT = np.array([344.95,182.35]); UP = np.array([-.286,.958]); SIDE = np.array([.958,.286])
COUNT,RUN,LOW,TOP = 22,.27,13.14,16.98
HIGH = [(345.85, 182.75), (346.75, 183.8), (348.72, 184.85), (350.1, 185.65), (351.45, 186.38), (352.8, 187.02), (354.2, 187.65), (355.6, 188.28), (357.0, 188.85), (358.6, 189.2), (360.6, 189.65)]
# 아파트 비탈에서 내려오는 어귀(N094). 북쪽 절반은 빗질한 콘크리트 비탈, 남쪽은 다섯 단이 드러난 계단이다.
# 위아래 끝선의 북쪽과 남쪽 점. 비탈은 옛 디딤판의 코를 모두 덮는 높이다.
RAMP = np.array([[[342.43,181.25],[342.86,179.0]],[[345.70,181.42],[345.70,179.41]]])
RAMP_TOP,RAMP_LOW = 14.365,13.14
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
    # 석축 밑에 뉘어 둔 화강암 장대
    shut |= contains_xy(LineString([(342.75,180.72),(344.55,181.12)]).buffer(.16),p[...,0],p[...,1])
    mask[iy[shut],ix[shut]] = True
    # 비탈. 끝선 둘 사이를 남북 위치마다 곧게 잇는다.
    x,y = p[...,0],p[...,1]
    (n0,s0),(n1,s1) = RAMP
    x0_ = n0[0]+(n0[1]-y)*(s0[0]-n0[0])/(n0[1]-s0[1]); x1_ = n1[0]+(n1[1]-y)*(s1[0]-n1[0])/(n1[1]-s1[1])
    t = (x-x0_)/(x1_-x0_)
    slope = (t>=0)&(t<=1)&(y>s0[1]+(s1[1]-s0[1])*t)&(y<n0[1]+(n1[1]-n0[1])*t)
    z[iy[slope],ix[slope]] = (RAMP_TOP+(RAMP_LOW-RAMP_TOP)*t)[slope]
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
