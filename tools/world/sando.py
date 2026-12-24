"""참배 돌계단 LN073의 위쪽(N131·N119). 새 집과 담은 ShrineSteps.gd가 세운다.
서쪽 상점집 B2487을 헐고, 동쪽 집 B2505는 몸체만 두고 계단 쪽 벽의 부속을 걷어낸다."""
import json
from functools import lru_cache
from pathlib import Path
import numpy as np
from shapely import LineString,Point,Polygon,contains_xy,unary_union

HOUSE = Polygon([(290.2,155.4),(289.6,155.2),(289.9,154.2),(278.9,151.3),(276.,162.7),(285.5,165.6)])
SOUTH = Polygon([(291.6,149.7),(289.7,148.8),(289.9,147.3),(273.9,142.2),(272.,149.),(290.,153.7)])
# 새 서쪽 벽의 남쪽 끝과 방향(동·북). N131·N119의 벽 방위에서 구했다. ShrineSteps.gd와 같은 값이다.
WEST = np.array([291.64,153.87]); ALONG = np.array([-.4185,.9082]); OUT = np.array([.9082,.4185])
LENGTH = 11.69
# 동쪽 집 B2505의 계단 쪽 벽. 왼쪽(북) 끝에서 남쪽으로 잰다.
EAST = np.array([292.7,166.1]); DOWN = np.array([.4436,-.8963]); FACE = np.array([-.8963,-.4436])
STAIR = 'LN073'
# 가운데 손잡이 구간. 계단을 따라 잰 거리이고 사이는 건너갈 수 있게 비운다.
RAILS = [(9.6,17.6),(18.9,26.6),(27.9,35.3)]


def west(x,z):
    return WEST+x*ALONG+z*OUT


FOOT = Polygon([west(*p) for p in [(0,0),(LENGTH,0),(LENGTH,-3.2),(11.2,-11.2),(0,-11.2)]])
WELL = Polygon([(290.80,164.55),(291.95,164.75),(291.65,166.35),(290.52,166.15)])
RISE = Polygon([(290.15,167.75),(296.2,170.05),(295.75,171.25),(289.75,168.95)])


def frame(origin,right,out,x,y):
    q = np.stack([x,y],axis=-1)-origin
    return q@right,q@out


def clear(name,pos,tri):
    if not len(tri) or not name.startswith('H_'):
        return tri
    q = pos[tri]; x,y = q[...,0],-q[...,2]
    old = contains_xy(HOUSE.buffer(1.55),x,y).all(1)&(q[...,1]>12.4).all(1)
    # 남쪽 집은 용마루가 20.9 m다. 그 위에 걸친 물받이와 창틀은 헌 집에서 남은 것이다.
    old &= ~contains_xy(SOUTH.buffer(.42),x,y).all(1)|(q[...,1]>21.).all(1)
    s,d = frame(EAST,DOWN,FACE,x,y)
    front = (s>-.45).all(1)&(s<11.4).all(1)&(d>-.02).all(1)&(d<2.6).all(1)&(q[...,1]>13.4).all(1)
    if any(k in name for k in ('roof','soffit','fascia','ridge','gutter')):
        front &= (d>.75).any(1)&(q[...,1]<19.9).all(1)
    return tri[~(old|front)]


def trim(name,pos,tri):
    """벽 앞 옹벽과 옛 가게로 오르던 계단. 참배 계단은 남긴다."""
    if not len(tri) or not (name.startswith('W_') or name in ('R_conc_stair','T_terrace')):
        return tri
    q = pos[tri]; s,d = frame(WEST,ALONG,OUT,q[...,0],-q[...,2])
    s,d = s.mean(1),d.mean(1)
    hit = (s>-.5)&(s<13.)&(d>-1.9)&(d<1.6)&(q[...,1]>12.).all(1)
    if name=='T_terrace':
        # 집터 축대가 새 벽 앞으로 나온 부분
        hit &= (d>-.12)&(s>-.3)
    if name=='R_conc_stair':
        # 참배 계단의 디딤판은 폭이 4 m가 넘는다.
        wide = np.linalg.norm(q[:,1]-q[:,0],axis=1); wide = np.maximum(wide,np.linalg.norm(q[:,2]-q[:,1],axis=1))
        hit &= np.maximum(wide,np.linalg.norm(q[:,0]-q[:,2],axis=1))<2.2
    return tri[~hit]


def lower(name,pos):
    # 옆 돌단과 블록 옹벽 자리의 풀 비탈을 길 높이로 내린다.
    if name not in ('T_ground','T_terrace') or not len(pos):
        return pos
    hit = contains_xy(RISE.buffer(.45),pos[:,0],-pos[:,2])&(pos[:,1]>16.95)&(pos[:,1]<20.)
    if hit.any():
        pos = pos.copy(); pos[hit,1] = 16.95
    return pos


def plants(path):
    # 흰 집 앞마당의 다듬은 나무와 화단
    rows = json.loads(path.read_text())
    keep = [r for r in rows if not contains_xy(FOOT.union(RISE).union(WELL).buffer(.2),r[1],-r[3])]
    for s,d,h,size in [(7.2,1.15,14.4,.42),(9.7,1.25,14.0,.30),(5.3,1.2,14.6,.36),(6.5,.9,14.0,.26)]:
        x,y = EAST+s*DOWN+d*FACE
        keep.append(['shrub',*np.round([x,h,-y,size,s*1.7],3).tolist()])
    print('[town12] 참배 돌계단 집터의 식물',len(rows)-len(keep)+4,'포기 제거')
    path.write_text(json.dumps(keep,separators=(',',':')))


@lru_cache
def spine():
    world = json.loads((Path(__file__).resolve().parents[2]/'game/assets/map/world_v11.json').read_text())
    lane = next(l for l in world['lanes'] if l['id']==STAIR)
    return LineString(np.array(lane['pts'])[:,:2])


def middle(lips):
    """손잡이 기둥 자리. 단 끝 높이는 단 경계 자료를 따른다."""
    line = spine(); edge = np.asarray(lips)
    mid = (edge[:,:3]+edge[:,3:6])*.5
    t = np.array([line.project(Point(*p[:2])) for p in mid])
    runs = []
    for a,b in RAILS:
        use = np.flatnonzero((t>=a)&(t<=b))
        runs.append([[*line.interpolate(t[i]).coords[0],mid[i,2]] for i in use])
    return runs


def paving(z,mask,x0,y0,scale):
    left,low = 274,136
    iy,ix = np.indices((38*scale,32*scale))
    iy += (low-y0)*scale; ix += (left-x0)*scale
    x,y = ix/scale+x0,iy/scale+y0
    shut = unary_union([FOOT.buffer(.22),WELL.buffer(.2),RISE.buffer(.12)])
    # 벽 밑의 시멘트 둔덕과 화분
    shut = shut.union(Polygon([west(*p) for p in [(-.2,0),(5.7,0),(5.7,.42),(-.2,.42)]]))
    line = spine()
    for a,b in RAILS:
        run = LineString([line.interpolate(t) for t in np.linspace(a,b,24)])
        shut = shut.union(run.buffer(.15))
    hit = contains_xy(shut,x,y)
    mask[iy[hit],ix[hit]] = True
