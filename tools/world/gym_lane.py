"""체육관 북쪽의 타일 길과 낮은 마당(GymLane.gd). 풀 비탈을 잘라 내고 길 양옆을 담으로 막는다."""
import json
import numpy as np
import shapely
from shapely import LineString,Polygon,contains_xy,unary_union

# 가운데(동, 북, 높이). GymLane.gd CENTER와 같다.
ROUTE = np.array([(249.22,182.76,22.62),(250.88,183.43,22.67),(252.53,184.1,22.71),(254.33,184.82,22.76),(256.12,185.55,22.81),(258.14,186.43,22.87),(260.16,187.3,22.92),(262.17,188.18,22.98),(264.19,189.06,23.04),(266.21,189.94,23.09),(268.32,190.85,23.15),(269.97,191.57,23.2),(272.13,192.51,24.14)])
# 마지막 두 점 사이는 돌문 앞마당으로 오르는 여섯 단
STEPS = 6
CENTER = LineString(ROUTE[:,:2])
SOUTH = CENTER.parallel_offset(1.02,'right')
NORTH = CENTER.parallel_offset(1.22,'left')
_s = sorted(p for p in SOUTH.coords if p[0]>252.4)
# 남쪽 돌담 가운데 선에서 체육관 벽까지
COURT = Polygon([(252.35,183.4),*[p for p in _s if p[0]<270.9],(270.3,185.45),(252.35,180.45)]).buffer(0)
# 옛 땅을 걷어 내는 자리. 길 바닥은 GymLane.gd가 밑까지 채운다.
DUG = unary_union([COURT,CENTER.buffer(1.3,cap_style='flat')]).buffer(.01)
CLEAR = CENTER.buffer(1.25,cap_style='flat')

def lower(name,pos):
    # 북쪽 담 앞으로 흘러내린 풀 비탈과 옛 막돌
    if name not in ('T_ground','W_ishizumi') or not len(pos):
        return pos
    x,y = pos[:,0],-pos[:,2]
    hit = contains_xy(CLEAR,x,y)&(x>250.5)&(pos[:,1]>22.3)&(pos[:,1]<25.4)
    if hit.any():
        pos = pos.copy(); pos[hit,1] = 22.3
    return pos


def paving(z,mask,x0,y0,scale):
    left,low = 247,179
    iy,ix = np.indices((18*scale,28*scale)); iy += (low-y0)*scale; ix += (left-x0)*scale
    x,y = ix/scale+x0,iy/scale+y0
    # 옛 길 바닥은 담 뒤에 남으니 막고 새 길의 높이를 넣는다.
    old = contains_xy(CENTER.buffer(4.,single_sided=True),x,y)&(x>249.)&(x<270.6)
    shut = old|(contains_xy(unary_union([COURT,NORTH.buffer(.2),SOUTH.buffer(.2)]),x,y)&(x>250.5))
    mask[iy[shut],ix[shut]] = True
    fresh = contains_xy(CENTER.buffer(1.,cap_style='flat'),x,y)
    along = shapely.line_locate_point(CENTER,shapely.points(x[fresh],y[fresh]))
    mark = np.r_[0,np.cumsum(np.linalg.norm(np.diff(ROUTE[:,:2],axis=0),axis=1))]
    level = np.interp(along,mark,ROUTE[:,2])
    tread = (mark[-1]-mark[-2])/(STEPS-1); rise = (ROUTE[-1,2]-ROUTE[-2,2])/STEPS
    up = along>=mark[-2]
    level[up] = ROUTE[-2,2]+rise*np.minimum(np.floor((along[up]-mark[-2])/tread)+1,STEPS)
    z[iy[fresh],ix[fresh]] = level; mask[iy[fresh],ix[fresh]] = False
    edge = fresh&(x>250.5)&contains_xy(unary_union([NORTH.buffer(.2),SOUTH.buffer(.2)]),x,y)
    mask[iy[edge],ix[edge]] = True

def plants(path):
    rows = json.loads(path.read_text())
    zone = unary_union([COURT.buffer(.4),CENTER.buffer(2.6)])
    keep = [r for r in rows if not (contains_xy(zone,r[1],-r[3]) and r[1]>250)]
    print('[town12] 체육관 북쪽 길의 풀과 덤불',len(rows)-len(keep),'포기 제거')
    path.write_text(json.dumps(keep,separators=(',',':')))
