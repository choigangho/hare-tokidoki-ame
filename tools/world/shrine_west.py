"""신사 아랫마당 서쪽(ShrineWest.gd). N051 사진에서 읽은 모래 마당과 화단. 자리는 추정이다."""
import json
import numpy as np
from shapely import LineString,Point,Polygon,contains_xy,distance,points

# 돌단 끝에서 큰 녹나무 너머까지 이어지는 모래 마당
COURT = Polygon([(271.4,203.2),(270.9,199.0),(270.6,196.2),(268.0,194.9),(263.0,194.9),(258.0,195.6),(255.0,197.4),(254.2,200.6),(255.4,204.6),(256.4,208.0),(258.8,211.4),(262.6,213.2),(266.4,211.0),(269.2,208.4),(271.6,206.4)])
# 긴 의자 뒤, 社務所로 가는 판석 길의 양옆
BENCH_BED = Polygon([(265.0,199.2),(263.9,201.2),(262.8,203.1),(261.7,204.0),(261.0,202.9),(261.5,200.7),(262.3,198.6),(263.7,197.8)])
# 윗마당으로 가는 길이 화단을 가로지르는 자리는 비운다.
UPPER_WAY = LineString([(272.2,205.0),(272.2,212.9),(273.2,214.0)]).buffer(.75)
PATH_BED = Polygon([(266.9,210.1),(269.1,208.3),(270.4,207.4),(272.3,209.6),(275.9,211.7),(275.2,213.3),(271.6,213.3),(267.6,213.7),(265.9,212.1)]).difference(UPPER_WAY)
WEST_BED = Polygon([(256.4,208.3),(258.7,208.4),(260.6,209.6),(260.9,210.9),(259.4,211.8),(257.5,210.6),(256.2,209.4)])
BEDS = (BENCH_BED,PATH_BED,WEST_BED)
# 의자, 작은 사당, 도구 선반, 비석과 나무를 세우는 자리에는 풀을 두지 않는다.
CLEAR = [LineString([(266.1,199.4),(264.0,203.0)]).buffer(.75),LineString([(259.0,196.4),(256.8,199.5)]).buffer(1.6),Point(261.6,195.9).buffer(1.7),LineString([(269.2,195.8),(263.6,195.3)]).buffer(.9)]


def wear(field,scale,origin):
    """화단만 흙과 풀로 남기고 나머지를 모래로 드러낸다."""
    l,b,r,t = COURT.bounds
    x0,x1 = int((l-1-origin[0])*scale),int((r+1-origin[0])*scale); y0,y1 = int((b-1-origin[1])*scale),int((t+1-origin[1])*scale)
    y,x = np.mgrid[y0:y1,x0:x1]
    p = points(x/scale+origin[0],y/scale+origin[1])
    edge = distance(COURT.boundary,p)*np.where(contains_xy(COURT,x/scale+origin[0],y/scale+origin[1]),1,-1)
    wave = .20*np.sin(x/scale*2.1)+.16*np.sin(y/scale*2.9+x/scale)
    sand = np.clip((edge+.3+wave)/.7,0,1)*.93
    for bed in BEDS:
        inside = contains_xy(bed,x/scale+origin[0],y/scale+origin[1])
        depth = distance(bed.boundary,p)*np.where(inside,1,-1)
        sand *= 1-np.clip((depth+.05)/.3,0,1)
        field[y0:y1,x0:x1] *= 1-np.clip((depth+.05)/.3,0,1)
    field[y0:y1,x0:x1] = np.maximum(field[y0:y1,x0:x1],sand)


def plants(path):
    rows = json.loads(path.read_text()); rng = np.random.default_rng(51)
    zone = COURT.buffer(.2).union(PATH_BED).union(UPPER_WAY)
    keep = [r for r in rows if r[0] in ('kusu','kaki','sakura') or not contains_xy(zone,r[1],-r[3])]
    count = len(rows)-len(keep)
    for bed,number,mix in ((BENCH_BED,60,(.50,.20,.12,.18)),(PATH_BED,120,(.42,.24,.12,.22)),(WEST_BED,58,(.44,.24,.14,.18))):
        l,b,r,t = bed.bounds; inner = bed.buffer(-.28); spots = []
        for _ in range(number*12):
            x,y = rng.uniform([l,b],[r,t])
            if len(spots)>=number:
                break
            if not contains_xy(inner,x,y) or any(c.contains(Point(x,y)) for c in CLEAR) or any(np.hypot(x-u,y-v)<.30 for u,v in spots):
                continue
            spots.append((x,y))
            kind = str(rng.choice(['sedge','fern','ajisai','shrub'],p=mix))
            size = {'shrub':rng.uniform(.28,.46),'ajisai':rng.uniform(.5,.8)}.get(kind,rng.uniform(.65,1.1))
            keep.append([kind,*np.round([x,25.12 if y>206 else 25.07,-y,size,rng.uniform(-3,3)],3).tolist()])
    print('[town12] 신사 마당 서쪽 풀',count,'포기 제거, 화단',len(keep)-len(rows)+count,'포기')
    path.write_text(json.dumps(keep,separators=(',',':')))
