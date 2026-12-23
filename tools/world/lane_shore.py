"""뒷골목 남쪽 끝(N328·N337). 서쪽 두 집 앞의 옛 돌턱을 낮추고 벽 밑까지 걷게 한다."""
import json
import numpy as np
import quay
import sea_tower
from shapely import LineString,Polygon,contains_xy,unary_union

# 벽의 왼쪽 끝, 오른쪽 끝(골목에서 볼 때), 정리할 구간, 걷는 구간
ROWS = [
    ((269.6,39.3),(268.4,44.6),(-.25,5.55),(-.25,5.5)),
    ((271.9,31.4),(270.2,39.0),(.35,8.0),(1.2,8.0)),
]
# 동쪽 다다미 가게와 밥집 앞의 시멘트 턱. LaneShore.gd의 STEP_LINE과 같은 선이다(벽 쪽 북쪽 끝, 남쪽 끝, 폭, 높이).
STEP = [(272.98,40.45),(273.10,40.),(274.60,34.88)]
STEP_WIDE = .46
STEP_HIGH = .12
# 골목 가운데의 기존 발 높이
LEVEL = ([20.5,23.,25.,27.,29.,31.,35.,39.5,45.],[2.09,2.11,2.13,2.16,2.20,2.24,2.32,2.37,2.42])
# LaneMouth.gd의 건물 셋(생선 가게, 밥집, 빵집)과 그 사이 골목
SITES = [Polygon([(277.45,22.5),(285.42,27.1),(282.17,32.73),(275.69,29.87)]),
         Polygon([(275.69,29.87),(282.17,32.73),(280.3,36.1),(274.62,34.35)]),
         Polygon([(274.55,20.82),(267.88,16.97),(264.9,22.1),(267.,30.2),(272.03,31.25)])]
MOUTH = Polygon([(274.62,34.35),(277.45,22.5),(274.55,20.82),(272.03,31.25),(271.3,34.3)])
BUILT = unary_union(SITES)
# 바닷가 보도와 골목 끝 콘크리트 바닥. 풀밭이 뚫고 나오지 않게 낮춘다.
SHORE = unary_union([quay.walk_area().buffer(.15),sea_tower.FOOT.buffer(.3),sea_tower.ALLEY,sea_tower.LOT.buffer(.2),sea_tower.CORNER,sea_tower.LOFT.buffer(.15),
    quay.far_walk().buffer(.15).difference(Polygon([sea_tower.place(*p) for p in [(34,-9),(34,2.75),(38.6,2.75),(38.6,-9)]])).difference(Polygon([sea_tower.place(*p) for p in [(55.75,-9),(55.75,2.9),(64,2.9),(64,-9)]]))]+[p.buffer(.3) for p in sea_tower.BLOCKS])
SEA_FRONTS = unary_union([LineString([(278.1,22.88),(285.42,27.1)]),LineString([(267.88,16.97),(274.,20.5)])]).buffer(.72,cap_style='flat')


def local(a,b,x,y):
    a = np.array(a); u = np.array(b)-a; u = u/np.linalg.norm(u)
    q = np.stack([x,y],axis=-1)-a
    return q@u,q@np.array((u[1],-u[0]))


def lower(name,pos):
    if name in ('T_terrace','T_ground') and len(pos):
        hit = contains_xy(BUILT.union(MOUTH.buffer(.4)).union(SHORE),pos[:,0],-pos[:,2])&(pos[:,1]>1.9)&(pos[:,1]<3.6)
        if hit.any():
            pos = pos.copy(); pos[hit,1] = 1.9
    if name not in ('T_terrace','T_ground','W_ishizumi') or not len(pos):
        return pos
    hit = np.zeros(len(pos),bool)
    for a,b,(lo,hi),_ in ROWS:
        s,d = local(a,b,pos[:,0],-pos[:,2])
        hit |= (s>lo)&(s<hi)&(d>-.7)&(d<1.1)&(pos[:,1]>2.2)&(pos[:,1]<3.6)
    if hit.any():
        pos = pos.copy(); pos[hit,1] = 2.18
    return pos


def trim(name,pos,triangles):
    if name in ('W_ditch_lid','R_conc_stair','W_ishizumi') and len(triangles):
        # 수국밭과 회벽집 바다 쪽 현관에 있던 덮개·계단·돌담
        c = pos[triangles].mean(axis=1)
        old = contains_xy(BUILT.union(MOUTH).union(SHORE).buffer(.12),c[:,0],-c[:,2])&(c[:,1]<3.7)
        return triangles[~old]
    # 책방 기초에 붙어 있던 옛 계단
    if name in ('H_sf_sign','H_sf_stripe') and len(triangles):
        # 남쪽 옆면 모서리에 남는 차양 끝
        a,b,_,_ = ROWS[0]
        c = pos[triangles].mean(axis=1)
        s,d = local(a,b,c[:,0],-c[:,2])
        end = (s>-1.)&(s<5.6)&(d>-.3)&(d<1.8)&(c[:,1]>5.)
        return triangles[~end]
    if name!='H_found' or not len(triangles):
        return triangles
    a,b,(lo,hi),_ = ROWS[0]
    p = pos[triangles]
    s,d = local(a,b,p[:,:,0],-p[:,:,2])
    old = (s>lo)&(s<hi)&(d>-.04)&(d<2.)&(p[:,:,1]<3.6)
    return triangles[~(old.all(1)&(d.max(1)>.06))]


def paving(z,mask,x0,y0,scale):
    left,low = 266,30
    iy,ix = np.indices((16*scale,10*scale))
    iy += (low-y0)*scale; ix += (left-x0)*scale
    x,y = ix/scale+x0,iy/scale+y0
    # 낮은 천막 밑으로는 눈이 천을 뚫으므로 걷지 않는다.
    for (a,b,_,(lo,hi)),near in zip(ROWS,(.95,.24)):
        s,d = local(a,b,x,y)
        area = (s>lo)&(s<hi)&(d>near)&(d<1.35)
        z[iy[area],ix[area]] = np.interp(y[area],*LEVEL)
        mask[iy[area],ix[area]] = False
    edge = LineString(STEP)
    area = contains_xy(unary_union([edge.buffer(STEP_WIDE,cap_style='flat')]),x,y)
    z[iy[area],ix[area]] = np.interp(y[area],*LEVEL)+STEP_HIGH
    left,low = 263,15
    iy,ix = np.indices((23*scale,24*scale))
    iy += (low-y0)*scale; ix += (left-x0)*scale
    x,y = ix/scale+x0,iy/scale+y0
    lane = contains_xy(MOUTH.buffer(-.24),x,y)&(y<34.)
    z[iy[lane],ix[lane]] = np.interp(y[lane],*LEVEL)
    mask[iy[lane],ix[lane]] = False
    # 보도 쪽은 낮은 천막이 눈에 걸리지 않게 앞을 조금 더 비운다.
    shut = contains_xy(BUILT.buffer(.2).union(SEA_FRONTS),x,y)
    mask[iy[shut],ix[shut]] = True
    sea_tower.paving(z,mask,x0,y0,scale)


def weed(path):
    zone = BUILT.union(MOUTH).union(SHORE).buffer(.35)
    rows = json.loads(path.read_text())
    keep = [r for r in rows if not contains_xy(zone.buffer(2. if r[0] in ('kaki','kusu') else 0.),r[1],-r[3])]
    print('[town12] 뒷골목 어귀 건물 자리의 식물',len(rows)-len(keep),'포기 제거')
    path.write_text(json.dumps(keep,separators=(',',':')))
