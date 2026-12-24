"""서쪽 능선의 대숲 갈림길과 돌계단 N048·N045·N043(BambooTurn.gd).
부채꼴로 어긋나던 옛 단을 걷고, 갈림길에서 큰 석축 모서리까지 수레 비탈과 돌턱 계단을 나란히 올린다."""
import json
import numpy as np
from shapely import LineString,Polygon,contains_xy,union_all
from shrine_fork import grounds
from stone_ridge import RAMP,RISER,slope

# 오르막의 북쪽(비탈)과 남쪽(계단) 끝. 아래에서 위로
CLIMB = [((45.9,224.9),(48.0,222.2)),((47.4,226.1),(49.2,223.3)),((49.6,227.5),(50.9,224.6)),((52.3,228.6),(53.1,225.5))]
LOW,HIGH,TOP = 84.45,88.0,88.62
# 아래 석 단은 디딤이 깊다.
DEEP = np.array([1.5,1.35,1.2]+[1.]*14)
CUTS = np.r_[0,DEEP.cumsum()/DEEP.sum()]
# 석축 모서리 앞의 참. 동쪽 끝은 stone_ridge.py의 산책길과 만난다.
REST = [(52.3,228.6),(53.1,225.5),(56.25,225.6),(55.75,228.95)]
# 갈림길. 서쪽 계단의 단 끝, 바닷길과 만나는 선, 오르막 첫 단이 둘레다.
WEST = [(44.65,219.13),(42.73,223.49)]
SOUTH = [(47.35,218.5),(49.45,220.85)]
NORTH = [(42.73,223.49),(43.6,224.05),(44.9,224.75),(45.9,224.9)]
EDGE = [(44.65,219.13),(45.6,219.1),(46.5,219.2),(47.35,218.5)]
FORK = Polygon([*NORTH,(48.0,222.2),SOUTH[1],*EDGE[::-1]])
LEVELS = [(WEST,(84.05,84.05)),(SOUTH,(83.90,83.97)),(CLIMB[0],(LOW,LOW))]
FLIGHT = union_all([Polygon([a[0],a[1],b[1],b[0]]) for a,b in zip(CLIMB,CLIMB[1:])])
LANE = union_all([FORK,FLIGHT,Polygon(REST)])
# 비탈 옆의 낮은 담과 배전함, 계단 옆의 턱이 설 자리
SIDES = union_all([LineString([p[0] for p in CLIMB]).buffer(.45),LineString([p[1] for p in CLIMB]+[REST[2]]).buffer(.28)]).difference(
    union_all([Polygon([(55.6,224.),(58.,224.),(58.,230.),(55.6,230.)]),Polygon([SOUTH[1],(48.35,221.95),(52.,221.95),(52.,218.)])]))
NOOK = Polygon([(42.73,223.49),(42.75,224.55),(44.0,225.1),(45.6,225.2),(45.9,224.9)])
AREA = union_all([LANE,SIDES,NOOK])
# 옛 바닥과 옹벽을 걷는 자리. 남겨 둔 서쪽 계단과 바닷길 쪽으로는 넘지 않는다.
KEEP = union_all([Polygon([(40.,218.),WEST[0],WEST[1],(42.4,225.),(38.,225.)]),Polygon([SOUTH[0],SOUTH[1],(53.,218.),(49.,214.)]),Polygon([(55.75,228.95),(56.25,225.6),(60.,225.),(60.,230.)])])
# 부채꼴 단과 그 북쪽을 두른 옛 옹벽
OLD = Polygon([(42.3,223.7),(42.3,226.9),(43.4,228.9),(52.,229.1),(52.3,228.6),(49.6,227.5),(45.9,224.9)])
ZONE = AREA.buffer(.45).union(OLD).difference(KEEP)
SEAMS = union_all([LineString(line).buffer(.35) for line in (WEST,SOUTH,REST[2:])])
GROVES = [Polygon([(34.5,222.8),(41.0,223.2),(42.2,225.2),(44.6,227.2),(47.4,229.0),(48.6,232.5),(45.5,237.),(38.,236.)]),
          Polygon([(35.5,217.9),(46.2,217.9),(48.3,215.4),(49.4,213.2),(45.,210.6),(37.,211.5)]),
          Polygon([(48.6,233.2),(54.8,233.6),(55.4,236.),(55.4,243.),(48.6,243.)])]
# 덤불로 덮을 비탈: 석축 서쪽 면 앞과 계단 남쪽 둔덕
SCRUB = [Polygon([(47.2,230.2),(55.3,231.6),(55.3,240.),(47.2,240.)]),Polygon([(51.8,221.6),(55.4,224.2),(62.,224.8),(62.,220.),(55.,218.4),(52.8,219.9)])]
TREES = [('kusu',43.2,84.55,226.1,1.02)]


def edges(t):
    """오르막 길이의 비율 t에서 양쪽 끝"""
    mid = np.array([np.add(a,b)/2 for a,b in CLIMB]); run = np.r_[0,np.hypot(*np.diff(mid,axis=0).T).cumsum()]
    return [np.array([np.interp(t*run[-1],run,[p[k][j] for p in CLIMB]) for j in (0,1)]) for k in (0,1)]


def along():
    each = (HIGH-LOW)/len(DEEP)
    for i,(s,t) in enumerate(zip(CUTS,CUTS[1:])):
        a,b = edges(s),edges(t)
        yield (a[0],a[1],b[1],b[0]),LOW+i*each,LOW+(i+1)*each


def height(x,y):
    """갈림길 바닥. 세 갈래의 끝 높이를 가까운 만큼 섞는다."""
    total = np.zeros(x.shape); mix = np.zeros(x.shape)
    for (a,b),(p,q) in LEVELS:
        a,b = np.array(a),np.array(b); d = b-a
        t = np.clip(((x-a[0])*d[0]+(y-a[1])*d[1])/(d@d),0,1)
        w = 1/(np.hypot(x-a[0]-t*d[0],y-a[1]-t*d[1])**2+1e-4)
        total += w; mix += w*(p+(q-p)*t)
    return mix/total


def paving(z,mask,x0,y0,scale):
    left,low = 40,216
    iy,ix = np.indices((16*scale,18*scale)); iy += (low-y0)*scale; ix += (left-x0)*scale
    x,y = ix/scale+x0,iy/scale+y0
    shut = contains_xy(ZONE.difference(LANE.union(SEAMS)),x,y)
    mask[iy[shut],ix[shut]] = True
    fork = contains_xy(FORK.buffer(.03),x,y)
    z[iy[fork],ix[fork]] = height(x[fork],y[fork]); mask[iy[fork],ix[fork]] = False
    rest = contains_xy(Polygon(REST).buffer(.03),x,y)
    z[iy[rest],ix[rest]] = HIGH+(TOP-HIGH)*np.clip((x[rest]-52.7)/3.3,0,1); mask[iy[rest],ix[rest]] = False
    for quad,y0_,y1 in along():
        a,b,c,d = quad; p = a+(b-a)*RAMP; q = d+(c-d)*RAMP
        for part,lift in [((a,p,q,d),0.),((p,b,c,q),RISER)]:
            on = contains_xy(Polygon(part).buffer(.02),x,y); t = slope(quad,x[on],y[on])
            z[iy[on],ix[on]] = y0_+lift+(y1-y0_-lift)*t; mask[iy[on],ix[on]] = False
    rim = contains_xy(union_all([LineString([p[1] for p in CLIMB]+[REST[2]]).buffer(.13),LineString([*NORTH,*[p[0] for p in CLIMB],REST[3]]).buffer(.06),
                                 LineString(EDGE).buffer(.12),LineString([CLIMB[0][1],SOUTH[1]]).buffer(.08)]).difference(SEAMS),x,y)
    mask[iy[rim],ix[rim]] = True


def walls(name,pos,tri):
    """부채꼴 단을 받치던 옛 옹벽과 턱"""
    if name in ('R_conc_stair','R_roji') and len(tri):
        m = pos[tri].mean(1)
        return tri[~contains_xy(OLD.difference(KEEP),m[:,0],-m[:,2])]
    if not name.startswith(('W_','T_terrace')) or not len(tri):
        return tri
    q = pos[tri]; near = np.zeros(len(tri),bool)
    for w in [(1,0,0),(0,1,0),(0,0,1),(.5,.5,0),(0,.5,.5),(.5,0,.5),(1/3,1/3,1/3)]:
        p = np.tensordot(w,q,(0,1)); near |= contains_xy(ZONE,p[:,0],-p[:,2])
    return tri[~near]


def brink(parts):
    """새 턱과 담이 막는 흙 가장자리에는 돌을 덧대지 않는다."""
    for name,rgb,pos,normals,uv,tri in parts:
        m = pos[tri].mean(1)
        yield name,rgb,pos,normals,uv,tri[~contains_xy(ZONE,m[:,0],-m[:,2])]


def trim(result):
    """새 바닥 위에 남는 옛 단 코와 난간을 뺀다. 난간은 BambooTurn.gd가 새로 세운다."""
    inside = LANE.buffer(.12); bare = AREA.buffer(.3)
    for r in result:
        if r['lane'] not in ('LN040','LN095'):
            continue
        r['lips'] = [p for p in r['lips'] if not (p[2]>84. or contains_xy(inside,(p[0]+p[3])/2,(p[1]+p[4])/2))]
        # 갈림길로 들어선 길 가운데 점은 새 바닥 높이를 따른다.
        for p in r.get('descent',[]):
            if contains_xy(FORK,p[0],p[1]):
                p[2] = float(height(np.array(p[0]),np.array(p[1])))
        rails = []
        for line in r['rails']:
            run = []
            for p in line+[None]:
                if p is not None and not contains_xy(bare,p[0],p[1]):
                    run.append(p)
                    continue
                if len(run)>1:
                    rails.append(run)
                run = []
        r['rails'] = rails


def plants(path,source):
    level = grounds(source,(30,64,205,242))
    rows = json.loads(path.read_text()); rng = np.random.default_rng(48)
    bare = union_all([AREA.buffer(.3),*GROVES])
    keep = [r for r in rows if not contains_xy(bare if r[0] in ('kusu','kaki') else AREA.buffer(.3),r[1],-r[3])]
    print('[town12] 대숲 갈림길의 옛 풀',len(rows)-len(keep),'포기 제거')
    for grove,count in zip(GROVES,(46,34,26)):
        spots = []; x0,y0,x1,y1 = grove.bounds
        for _ in range(4000):
            q = rng.uniform((x0,y0),(x1,y1))
            if len(spots)<count and contains_xy(grove,*q) and all(np.hypot(*(q-r))>1.15 for r in spots):
                spots.append(q)
        for x,y in spots:
            h = level(x,y)
            if h is not None:
                keep.append(['bamboo',*np.round([x,h-.05,-y,rng.uniform(.85,1.25),rng.uniform(-3,3)],3).tolist()])
    for part,count in zip(SCRUB,(30,22)):
        spots = []; x0,y0,x1,y1 = part.bounds
        for _ in range(4000):
            q = rng.uniform((x0,y0),(x1,y1))
            if len(spots)<count and contains_xy(part,*q) and all(np.hypot(*(q-r))>1.05 for r in spots):
                spots.append(q)
        for x,y in spots:
            h = level(x,y)
            if h is not None:
                keep.append(['shrub',*np.round([x,h-.08,-y,rng.uniform(.75,1.25),rng.uniform(-3,3)],3).tolist()])
    for kind,x,h,y,size in TREES:
        keep.append([kind,x,h,-y,size,1.4])
    path.write_text(json.dumps(keep,separators=(',',':')))


def clear(rows):
    """새 바닥에 걸리는 풀을 비우고, 거리 사진에 꽃이 없는 이 능선에서는 수국을 뺀다."""
    ridge = LineString([(38.,222.),(48.,221.),(56.,227.),(70.,229.),(74.,237.),(71.,248.),(76.,253.)]).buffer(12.)
    floor = AREA.buffer(.2)
    return [r for r in rows if not (r[0]=='ajisai' and contains_xy(ridge,r[1],-r[3])) and not (r[0]!='bamboo' and contains_xy(floor,r[1],-r[3]))]
