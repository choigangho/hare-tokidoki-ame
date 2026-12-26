"""체육관 북쪽의 타일 길과 낮은 마당(GymLane.gd). 풀 비탈을 잘라 내고 길 양옆을 담으로 막는다."""
import json
import numpy as np
import shapely
from shapely import LineString,Polygon,contains_xy,unary_union

# 가운데(동, 북, 높이). GymLane.gd CENTER와 같다.
ROUTE = np.array([(249.22,182.76,22.62),(250.44,183.46,22.71),(251.82,184.24,22.76),(253.2,185.03,22.80),(254.58,185.82,22.89),(255.96,186.60,22.92),(257.34,187.39,22.98),(258.72,188.18,23.18),(260.1,188.96,23.33),(261.48,189.75,23.31),(262.86,190.35,23.26),(264.24,190.95,23.29),(265.62,191.55,23.40),(267.05,192.01,23.40),(268.49,192.43,23.31),(269.94,192.86,23.27),(271.2,192.98,23.32)])
CENTER = LineString(ROUTE[:,:2])
SOUTH = CENTER.parallel_offset(1.30,'right')
NORTH = CENTER.parallel_offset(1.38,'left')
_s = [p for p in SOUTH.coords if p[0]>252.4]
_s = sorted(_s)
# 남쪽 돌담 가운데 선에서 체육관 벽까지
COURT = Polygon([(252.35,185.0-.55),*_s[:],(270.3,185.45),(252.35,180.45)]).buffer(0)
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
    # 새로 옮긴 서쪽 절반의 길 바닥. 옛 바닥은 담 뒤에 남으니 막는다.
    fresh = contains_xy(CENTER.buffer(1.0,cap_style='flat'),x,y)&(x<262.)
    along = shapely.line_locate_point(CENTER,shapely.points(x[fresh],y[fresh]))
    mark = np.r_[0,np.cumsum(np.linalg.norm(np.diff(ROUTE[:,:2],axis=0),axis=1))]
    old = contains_xy(CENTER.buffer(3.2,single_sided=True),x,y)&(x<262.)&(x>249.)&~fresh
    mask[iy[old],ix[old]] = True
    z[iy[fresh],ix[fresh]] = np.interp(along,mark,ROUTE[:,2]); mask[iy[fresh],ix[fresh]] = False
    shut = contains_xy(unary_union([COURT,NORTH.buffer(.22)]),x,y)&~contains_xy(CENTER.buffer(1.0),x,y)&(x>252.3)
    mask[iy[shut],ix[shut]] = True


def plants(path):
    rows = json.loads(path.read_text())
    zone = unary_union([COURT.buffer(.4),CENTER.buffer(2.6)])
    keep = [r for r in rows if not (contains_xy(zone,r[1],-r[3]) and r[1]>250)]
    print('[town12] 체육관 북쪽 길의 풀과 덤불',len(rows)-len(keep),'포기 제거')
    path.write_text(json.dumps(keep,separators=(',',':')))
