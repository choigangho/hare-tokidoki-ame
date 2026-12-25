"""신사 북동쪽 모퉁이와 동쪽 골목(ShrineCorner.gd). N036·N035·N034.
GateLane.gd의 낮춘 길을 그대로 이어 모퉁이를 돌고, 북쪽 윗길(LN004)은 열다섯 단으로 오른다."""
import json
import numpy as np
from shapely import LineString,Polygon,contains_xy

NORTH = [(304.80,246.85),(306.0,247.72),(306.85,248.00),(308.35,248.20),(309.75,248.40),(311.25,248.80),(312.65,249.20),(314.15,249.60),(315.55,250.00),(317.05,250.50),(318.45,250.90),(319.95,251.30),(321.35,251.70)]
SOUTH = [(304.95,243.90),(305.88,245.22),(313.57,247.06),(314.65,248.00),(316.05,248.65),(317.55,249.15),(318.95,249.60),(320.45,250.00),(321.85,250.40)]
AREA = Polygon([(302.6,244.1),(302.7,245.3),(303.2,246.2),*NORTH,*SOUTH[::-1]])
LEVEL_X,LEVEL_Z = [304.,306.,314.,318.,321.8],[23.05,23.08,23.20,23.42,23.60]
FOOT = np.array([304.0,246.4]); UP = np.array([-.42,.9075]); SIDE = np.array([.9075,.42])
COUNT,RUN,LOW,TOP = 15,.22,23.06,25.93
HALF,END = .74,COUNT*RUN
STAIR = Polygon([FOOT+a*SIDE+b*UP for a,b in [(-.98,-.12),(.98,-.12),(.98,END+.02),(-.98,END+.02)]])

# 새 석축 자리에 겹쳐 삐져나오는 옛 옹벽 조각을 걷을 범위
OLD = LineString([(301.95,239.5),(302.0,241.2),(302.2,243.2),(302.6,245.3),(303.1,246.1),(301.75,249.2)]).buffer(.62).union(LineString(NORTH).buffer(1.3)).union(STAIR.buffer(.5))


def clear(name,pos,tri):
    if not (name.startswith('W_') or name=='T_terrace') or not len(tri):
        return tri
    q = pos[tri]; m = q.mean(1)
    old = contains_xy(OLD,m[:,0],-m[:,2])&(m[:,1]>21.)&(m[:,1]<28.)
    if name=='T_terrace':   # 집터는 옆면만
        old &= np.ptp(q[...,1],1)>.2
    return tri[~old]


def height(x):
    return np.interp(x,LEVEL_X,LEVEL_Z)


def paving(z,mask,x0,y0,scale):
    left,low = 300,242
    iy,ix = np.indices((13*scale,23*scale)); iy += (low-y0)*scale; ix += (left-x0)*scale
    x,y = ix/scale+x0,iy/scale+y0
    zone = contains_xy(AREA.buffer(.02),x,y)
    z[iy[zone],ix[zone]] = height(x[zone]); mask[iy[zone],ix[zone]] = False
    shut = contains_xy(LineString(NORTH).buffer(.18),x,y)&(x>304.9)
    shut |= contains_xy(LineString(SOUTH[1:3]).buffer(.22),x,y)|contains_xy(LineString(SOUTH[3:]).buffer(.12),x,y)
    e = np.stack([x,y],-1)-FOOT; a,b = e@SIDE,e@UP
    shut |= (abs(a)<1.15)&(b>.0)&(b<END)
    mask[iy[shut],ix[shut]] = True
    level = np.full(x.shape,np.nan)
    climb = (abs(a)<HALF-.06)&(b>-.3)&(b<END+.45)
    level[climb] = LOW+(TOP-LOW)/COUNT*np.clip(np.floor(b[climb]/RUN)+1,0,COUNT)
    ok = np.isfinite(level)
    z[iy[ok],ix[ok]] = level[ok]; mask[iy[ok],ix[ok]] = False


def plants(path):
    rows = json.loads(path.read_text()); rng = np.random.default_rng(36)
    zone = AREA.buffer(.3).union(STAIR.buffer(.3))
    keep = [r for r in rows if not contains_xy(zone,r[1],-r[3])]
    way = LineString(NORTH[1:])
    for t in np.arange(.5,way.length,.9):
        if rng.random()<.5:
            x,y = np.array(way.interpolate(t).coords[0])+[.10,-.34]
            keep.append([str(rng.choice(['fern','sedge'])),*np.round([x,height(x)-.03,-y,rng.uniform(.22,.42),rng.uniform(-3,3)],3).tolist()])
    print('[town12] 신사 북동쪽 골목의 풀',len(rows)-len(keep),'포기 감소')
    path.write_text(json.dumps(keep,separators=(',',':')))
