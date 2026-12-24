"""학교 건물 밑 통로와 북쪽 계단(N116·N111·N102). 타일 길이 교사 밑을 지나 체육관 앞마당에 닿고,
곧은 타일 계단으로 윗길 두 갈래에 오른다. 치수와 자리는 SchoolPass.gd와 같다."""
import json
import numpy as np
import shapely
from shapely import LineString,Polygon,contains_xy,unary_union

# 길 가운데(동, 북, 높이)
ROUTE = np.array([(241.1,155.2,14.84),(241.0,158.,15.36),(241.05,161.,15.90),(241.2,164.,16.45),(241.45,167.,17.0),
                  (241.7,170.,17.55),(241.95,173.,18.02),(242.15,175.2,18.12)])
# 석축의 가운데 줄. 왼쪽은 남쪽 어귀에서 계단 위 갈림까지, 오른쪽은 체육관 남쪽 담에서 마당까지다.
WEST = [(239.42,155.2),(239.4,158.),(239.45,161.),(239.6,164.),(239.85,167.),(240.15,170.),(240.45,173.),(240.75,175.4),
        (241.8,181.64),(241.62,183.),(240.85,185.2)]
EAST = [(243.2,157.),(243.3,160.),(243.3,163.),(243.2,166.),(243.1,168.5),(243.05,169.75)]
# 곧은 계단
FOOT = np.array([242.15,175.2]); UP = np.array([.1644,.9864]); SIDE = np.array([.9864,-.1644])
COUNT,TREAD,HALF = 21,.30,1.2
LOW,TOP = 18.12,21.60
RISE = (TOP-LOW)/COUNT
# 갈림: 서북쪽 여섯 단과 동쪽 비탈
NW = np.array([242.75,183.3]); NW_UP = np.array([-.3401,.9404]); NW_SIDE = np.array([.9404,.3401])
NW_COUNT,NW_TREAD,NW_RISE = 6,.36,.165
RAMP = np.array([244.5,182.85]); RAMP_UP = np.array([.9526,.3043]); RAMP_SIDE = np.array([-.3043,.9526])
RAMP_LONG,RAMP_HALF = 4.35,1.1
RAMP_Z = (21.75,22.58)
CROSS = Polygon([(242.,181.61),(244.37,181.21),(244.83,181.8),(244.17,183.9),(243.69,183.64),(241.81,182.96),(241.75,182.2)])
LINK = Polygon([(241.08,184.9),(242.96,185.6),(243.0,187.4),(240.7,187.4),(240.75,185.6)])
YARD = Polygon([(243.15,169.8),(246.85,170.75),(244.85,178.3),(243.75,176.8),(243.45,175.1),(243.2,171.6)])
YARD_Z = 18.05
# 체육관 북쪽의 낮은 바닥과 그것을 받치는 석축
GULLY = Polygon([(243.45,175.),(244.0,178.3),(244.6,181.2),(244.95,181.75),(248.93,183.1),(252.4,184.2),(252.5,180.6),(244.85,178.5)])
DOOR = np.array([245.3,170.26]); OUT = np.array([-.263,.9648]); ALONG = np.array([.9648,.263])
FLOOR = 18.70

ends = NW+NW_UP*NW_COUNT*NW_TREAD
FLIGHT = Polygon([NW-NW_SIDE,NW+NW_SIDE,ends+NW_SIDE,ends-NW_SIDE])
SLOPE = Polygon([RAMP-RAMP_SIDE*RAMP_HALF,RAMP+RAMP_UP*RAMP_LONG-RAMP_SIDE*RAMP_HALF,
                 RAMP+RAMP_UP*RAMP_LONG+RAMP_SIDE*RAMP_HALF,RAMP+RAMP_SIDE*RAMP_HALF])
SPINE = Polygon([*WEST[:9],(244.4,181.2),(243.45,175.1),(243.2,171.6),*EAST[::-1],(243.2,155.2)])
AREA = unary_union([SPINE,CROSS.buffer(.12),FLIGHT.buffer(.08),SLOPE.buffer(.02),LINK,YARD.buffer(.1),GULLY.buffer(.02)]).buffer(.03).buffer(-.03)
AREA = Polygon(AREA.exterior)
BANK = Polygon([(243.0,157.),(246.6,159.3),(243.9,170.),(243.0,170.)])
# 옛 지붕 계단(교사 옆에서 LN099까지)
OLD = Polygon([(240.5,178.5),(245.,178.5),(245.,188.),(240.5,188.)])
GYM_TOP = Polygon([(275.29,166.76),(245.85,158.79),(240.64,178.03),(270.08,185.99)]).buffer(.3)
# 서쪽 석축을 뚫고 나오던 교사 터의 옛 옹벽 자리
OLD_BANK = LineString([(240.8,176.6),*WEST[8:9]]).buffer(.75,cap_style='flat')
# 계단 옆 석축 속으로 파고들어 돌 사이로 비치던 흙과 옛 길 가장자리
OLD_EDGE = LineString([(240.8,176.6),*WEST[8:9]]).buffer(.35,cap_style='flat')
# 절의 담처럼 두른 돌담. 모퉁이에서 두 갈래로 이어진다.
CORNER = (243.95,184.05)
NORTHERN = [CORNER,(248.3,185.45),(249.94,186.1),(252.24,187.1),(255.0,188.3)]
WESTERN = [CORNER,(243.25,185.95),(243.3,188.),(243.35,189.5),(242.4,192.4),(241.8,194.4)]


def trim_walls(pos,normals,uv,tri,area):
    """길이 가로지르는 긴 옛 옹벽 면을 길 밖만 남기고 자른다. 가운데만 보고 빼면 긴 면이 계단 위에 남는다."""
    q = pos[tri]
    x0,y0,x1,y1 = area.bounds
    near = np.flatnonzero((q[...,0].max(1)>x0)&(q[...,0].min(1)<x1)&(-q[...,2].min(1)>y0)&(-q[...,2].max(1)<y1))
    drop,rows = [],[]
    for i in near:
        flat = q[i][:,[0,2]].astype(float)*[1,-1]
        far = np.array([np.linalg.norm(flat[k]-flat[(k+1)%3]) for k in range(3)])
        k = int(far.argmax())
        if far[k]<1e-3:
            continue
        start = flat[k]; way = (flat[(k+1)%3]-start)/far[k]
        side = np.array([-way[1],way[0]])
        if np.abs((flat-start)@side).max()>.02:
            continue
        inside = LineString([start,start+way*far[k]]).intersection(area)
        spans = [g for g in getattr(inside,'geoms',[inside]) if g.length>min(.02,far[k]*.5)]
        if not spans:
            continue
        drop.append(i)
        along = np.stack([(flat-start)@way,q[i][:,1]],axis=1)
        face = Polygon(along)
        for g in spans:
            u = sorted((np.array(g.coords)-start)@way)
            face = face.difference(shapely.box(u[0],-99,u[-1],199))
        if face.area<1e-4:
            continue
        data = np.concatenate((q[i],normals[tri[i]],uv[tri[i]]),axis=1).astype(float)
        base = np.column_stack((along,np.ones(3)))
        for part in shapely.constrained_delaunay_triangles(face).geoms:
            p = np.array(part.exterior.coords)[:3]
            made = np.column_stack((p,np.ones(3)))@np.linalg.inv(base)@data
            turn = np.linalg.det(np.column_stack((p,np.ones(3))))
            rows.append(made if turn*np.linalg.det(base)>0 else made[::-1])
    keep = np.ones(len(tri),bool); keep[drop] = False
    if not rows:
        return pos,normals,uv,tri[keep]
    data = np.vstack(rows).astype('f')
    index = np.arange(len(pos),len(pos)+len(data),dtype=tri.dtype).reshape(-1,3)
    return (np.vstack((pos,data[:,:3])),np.vstack((normals,data[:,3:6])),
            np.vstack((uv,data[:,6:])),np.vstack((tri[keep],index)))


def cut(name,pos,normals,uv,tri,area=None):
    """통로 자리에 걸친 면만 정확히 잘라 낸다. 세로 면은 가운데가 들어오면 뺀다."""
    if not len(tri) or name.startswith('BG_'):
        return pos,normals,uv,tri
    if name.startswith('W_') or name=='T_terrace':
        # 교사 터의 옛 옹벽 가운데 체육관 서쪽 턱 위로 솟은 부분
        m = pos[tri].mean(1)
        tri = tri[~(contains_xy(BANK.buffer(.35),m[:,0],-m[:,2])&(m[:,1]>18.5)&(m[:,1]<23.4))]
    if area is None and (name.startswith('W_') or name=='T_terrace'):
        pos,normals,uv,tri = trim_walls(pos,normals,uv,tri,unary_union([AREA,OLD_BANK]))
    area = unary_union([AREA,OLD_EDGE]) if area is None else area
    q = pos[tri]
    x0,y0,x1,y1 = area.bounds
    near = np.flatnonzero((q[...,0].max(1)>x0)&(q[...,0].min(1)<x1)&(-q[...,2].min(1)>y0)&(-q[...,2].max(1)<y1))
    if not len(near):
        return pos,normals,uv,tri
    drop,rows = [],[]
    for i in near:
        flat = q[i][:,[0,2]].astype(float)*[1,-1]
        a,b,c = flat
        twice = (b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
        if abs(twice)<1e-4:
            if contains_xy(area,*flat.mean(0)):
                drop.append(i)
            continue
        face = Polygon(flat)
        if not face.intersects(area):
            continue
        drop.append(i)
        rest = face.difference(area)
        if rest.area<1e-4:
            continue
        data = np.concatenate((q[i],normals[tri[i]],uv[tri[i]]),axis=1).astype(float)
        for part in shapely.constrained_delaunay_triangles(rest).geoms:
            p = np.array(part.exterior.coords)[:3]
            s = ((p[:,0]-a[0])*(c[1]-a[1])-(p[:,1]-a[1])*(c[0]-a[0]))/twice
            t = ((b[0]-a[0])*(p[:,1]-a[1])-(b[1]-a[1])*(p[:,0]-a[0]))/twice
            made = np.stack([1-s-t,s,t],axis=1)@data
            turn = (p[1,0]-p[0,0])*(p[2,1]-p[0,1])-(p[1,1]-p[0,1])*(p[2,0]-p[0,0])
            rows.append(made if turn*twice>0 else made[::-1])
    keep = np.ones(len(tri),bool); keep[drop] = False
    if not rows:
        return pos,normals,uv,tri[keep]
    data = np.vstack(rows).astype('f')
    index = np.arange(len(pos),len(pos)+len(data),dtype=tri.dtype).reshape(-1,3)
    return (np.vstack((pos,data[:,:3])),np.vstack((normals,data[:,3:6])),
            np.vstack((uv,data[:,6:])),np.vstack((tri[keep],index)))


def lower(name,pos):
    # 체육관 서쪽 턱의 흙과 옛 석축은 새 담 높이 아래로 둔다.
    if name not in ('T_ground','T_terrace','W_ishizumi','R_asphalt','R_conc_stair') or not len(pos):
        return pos
    hit = contains_xy(BANK.buffer(.5),pos[:,0],-pos[:,2])&(pos[:,1]>18.72)&(pos[:,1]<23.4)
    if hit.any():
        pos = pos.copy(); pos[hit,1] = 18.72
    return pos


def story(name,pos,tri):
    """교사 옆의 지붕 덮인 옛 계단을 걷는다."""
    if name in ('H_roof_metal_blue','H_wall_mortar_a') and len(tri):
        # 둥근 지붕(SchoolFront.gd gym_roof) 밑에 남아 타일 계단 위 하늘을 가리던 체육관의 옛 지붕과 박공
        q = pos[tri]
        old = contains_xy(GYM_TOP,q[...,0],-q[...,2]).all(1)&(q[...,1]>26.9).all(1)&(q[...,1]<28.9).all(1)
        return tri[~old]
    if name not in ('H_roof_tin','R_conc_stair','X_handrail') or not len(tri):
        return tri
    m = pos[tri].mean(1)
    return tri[~contains_xy(OLD,m[:,0],-m[:,2])]


def paving(z,mask,x0,y0,scale):
    left,low = 236,154
    iy,ix = np.indices((36*scale,20*scale))
    iy += (low-y0)*scale; ix += (left-x0)*scale
    x,y = ix/scale+x0,iy/scale+y0
    wall = unary_union([LineString(NORTHERN),LineString(WESTERN),LineString(WEST),LineString(EAST)]).buffer(.2)
    shut = contains_xy(unary_union([AREA,wall,OLD.difference(LINK).difference(Polygon([(240.,185.4),(243.,185.4),(243.,188.),(240.,188.)]))]),x,y)
    level = np.full(x.shape,np.nan)
    def put(area,h):
        hit = contains_xy(area,x,y); level[hit] = h[hit] if isinstance(h,np.ndarray) else h
    # 타일 비탈: 가까운 가운데 선의 높이
    line = LineString(ROUTE[:,:2]); along = shapely.line_locate_point(line,shapely.points(x,y))
    mark = np.r_[0,np.cumsum(np.linalg.norm(np.diff(ROUTE[:,:2],axis=0),axis=1))]
    grade = np.interp(along,mark,ROUTE[:,2])
    lane = Polygon([(241.1-1.5,154.8),*[(a+.2,b) for a,b in WEST[:8]],(243.2,175.25),(243.,171.6),*[(a-.2,b) for a,b in EAST[::-1]],(242.9,154.8)])
    put(lane,grade)
    s,d = (np.stack([x,y],-1)-FOOT)@UP,(np.stack([x,y],-1)-FOOT)@SIDE
    put(CROSS.buffer(.1),TOP)
    steps = (s>=0)&(s<COUNT*TREAD)&(abs(d)<HALF)
    level[steps] = LOW+RISE*(np.floor(s[steps]/TREAD)+1)
    s = (np.stack([x,y],-1)-RAMP)@RAMP_UP; d = (np.stack([x,y],-1)-RAMP)@RAMP_SIDE
    slope = (s>=0)&(s<RAMP_LONG+.3)&(abs(d)<RAMP_HALF)
    level[slope] = np.interp(s[slope],[0,RAMP_LONG],RAMP_Z)
    s = (np.stack([x,y],-1)-NW)@NW_UP; d = (np.stack([x,y],-1)-NW)@NW_SIDE
    climb = (s>=0)&(s<NW_COUNT*NW_TREAD)&(abs(d)<1.)
    level[climb] = TOP+NW_RISE*(np.floor(s[climb]/NW_TREAD)+1)
    link = contains_xy(LINK,x,y)&~climb&(s>=NW_COUNT*NW_TREAD)
    level[link] = np.interp(s[link],[NW_COUNT*NW_TREAD,NW_COUNT*NW_TREAD+2.],[TOP+NW_RISE*NW_COUNT,22.90])
    # 마당과 문 앞 네 단
    gate = Polygon([(242.9,171.75),(243.9,171.75),(243.9,173.45),(242.9,173.45)])
    inner = Polygon([(243.5,170.35),(246.55,171.2),(244.95,177.3),(244.05,176.8),(243.65,173.4)])
    put(inner,YARD_Z)
    hit = contains_xy(gate,x,y)&~(contains_xy(lane,x,y)&(x<243.05)); level[hit] = YARD_Z
    e = np.stack([x,y],-1)-DOOR; u,v = e@ALONG,e@OUT
    porch = (abs(u)<1.3)&(v>.2)&(v<1.8)
    level[porch] = FLOOR-(FLOOR-YARD_Z)/4*np.clip(np.floor((v[porch]-.9)/.30)+1,0,3)
    # 기둥, 배수구 옆 문기둥, 계단 손잡이 받침
    posts = unary_union([Polygon([(242.2,166.6),(243.2,166.6),(243.2,168.1),(242.2,168.1)]),
                         shapely.Point(243.25,171.5).buffer(.32),shapely.Point(243.45,173.75).buffer(.32)])
    shut |= contains_xy(posts,x,y)
    walk = np.isfinite(level)&~contains_xy(posts,x,y)
    mask[iy[shut],ix[shut]] = True
    z[iy[walk],ix[walk]] = level[walk]
    mask[iy[walk],ix[walk]] = False


def plants(path):
    rows = json.loads(path.read_text())
    zone = unary_union([AREA.buffer(.35),BANK,LineString(NORTHERN).buffer(.6),LineString(WESTERN).buffer(.6)])
    keep = [r for r in rows if not contains_xy(zone,r[1],-r[3])]
    print('[town12] 학교 밑 통로 자리의 식물',len(rows)-len(keep),'포기 제거')
    rng = np.random.default_rng(111)
    # 교사 앞 철망 안쪽의 동백 울타리
    for t in np.linspace(0,1,9):
        x = np.interp(t,[0,.62,1],[240.75,240.95,240.0]); y = np.interp(t,[0,.62,1],[179.4,182.9,185.4])
        keep.append(['shrub',*np.round([x,23.3+rng.uniform(0,.12),-y,rng.uniform(.42,.58),rng.uniform(-3,3)],3).tolist()])
    path.write_text(json.dumps(keep,separators=(',',':')))
