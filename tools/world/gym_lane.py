"""체육관 북쪽의 타일 길과 낮은 마당(GymLane.gd). 풀 비탈을 잘라 내고 길 양옆을 담으로 막는다."""
import json
import numpy as np
from shapely import LineString,Polygon,contains_xy,unary_union

CENTER = LineString([(248.6,184.17),(250.44,184.95),(253.2,186.15),(255.96,187.35),(258.72,188.55),(261.48,189.75),(264.24,190.95),(265.62,191.55),(267.05,192.01),(268.49,192.43),(269.94,192.86),(271.2,192.98)])
SOUTH = CENTER.parallel_offset(1.30,'right')
NORTH = CENTER.parallel_offset(1.38,'left')
_s = [p for p in SOUTH.coords if p[0]>252.3]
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
    shut = contains_xy(unary_union([COURT,NORTH.buffer(.22)]),x,y)&~contains_xy(CENTER.buffer(1.0),x,y)&(x>252.3)
    mask[iy[shut],ix[shut]] = True


def plants(path):
    rows = json.loads(path.read_text())
    zone = unary_union([COURT.buffer(.4),CENTER.buffer(2.6)])
    keep = [r for r in rows if not (contains_xy(zone,r[1],-r[3]) and r[1]>250)]
    print('[town12] 체육관 북쪽 길의 풀과 덤불',len(rows)-len(keep),'포기 제거')
    path.write_text(json.dumps(keep,separators=(',',':')))
