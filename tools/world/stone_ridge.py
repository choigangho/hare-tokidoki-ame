"""서쪽 능선의 큰 석축과 계단 N042·N039·N038·F125·N041(StoneRidge.gd).
산책길이 석축 모서리를 돌아 비탈길과 돌계단으로 오른다. 옛 쉰 단을 사진의 낮고 기운 디딤으로 바꾸고, 석축과 집이 설 자리를 비운다."""
import json
import numpy as np
from shapely import LineString,Polygon,contains_xy,union_all

# 산책길의 산 쪽 끝, 바다 쪽 끝, 높이. 서쪽 LN058에서 석축 모서리까지
WAY = [((55.75,228.95),(56.25,225.6),88.62),((62.0,229.6),(62.4,226.5),89.95),((66.0,230.1),(66.4,227.0),90.95),
       ((69.0,230.6),(69.6,227.5),91.75),((71.0,231.6),(72.3,228.2),92.30),((72.2,233.2),(74.0,229.0),92.55)]
# 모서리 앞 빈터. 동쪽은 골함석 울타리, 남쪽은 난간이다.
CURVE = [(56.0,227.3,88.62),(62.2,228.05,89.95),(66.2,228.55,90.95),(69.3,229.05,91.75),(72.0,230.0,92.30),(73.9,232.2,92.60),(74.0,236.4,92.80)]
# 오르막의 왼쪽(석축) 끝과 오른쪽(블록담) 끝
CLIMB = [((72.25,235.6),(75.75,237.4)),((70.9,238.1),(74.6,239.4)),((69.75,240.15),(73.65,240.85)),((68.85,242.3),(73.05,242.45)),
         ((68.5,244.45),(72.85,244.05)),((68.5,246.85),(72.9,245.8)),((69.0,248.3),(73.2,246.9)),((70.4,250.75),(74.25,248.65)),
         ((72.0,253.45),(75.74,250.4)),((73.18,254.8),(76.34,251.64))]
LOW,HIGH,COUNT,RISER = 92.80,100.43,33,.158
RAMP = .39
APRON = Polygon([(69.0,230.6),(71.0,231.6),(72.2,233.2),(72.25,235.6),(75.75,237.4),(76.25,236.6),(76.1,230.2),(74.0,229.0),(72.3,228.2),(69.6,227.5)])
FLIGHT = union_all([Polygon([a[0],a[1],b[1],b[0]]) for a,b in zip(CLIMB,CLIMB[1:])])
LANE = union_all([*(Polygon([a[0],a[1],b[1],b[0]]) for a,b in zip(WAY[:4],WAY[1:4])),APRON,FLIGHT])
# 석축의 윗선. StoneRidge.gd와 같다.
WALL = [(56.4,243.2),(56.6,232.2),(71.3,234.6),(70.35,237.0),(69.1,239.6),(68.1,242.1),(67.8,244.5),(67.8,246.9),(68.3,248.5)]
BLOCK = Polygon([*WALL,(66.4,248.5),(66.4,243.2)]).buffer(.5,join_style='mitre')
STRIP = Polygon([(55.75,228.95),(62.0,229.6),(66.0,230.1),(69.0,230.6),(71.0,231.6),(72.2,233.2),(72.25,235.6),(70.9,238.1),(69.75,240.15),(68.85,242.3),(68.5,244.45),
                 (68.5,246.85),(69.0,248.3),(68.0,248.5),(67.4,244.),(69.,238.),(70.8,234.),(56.2,231.8)])
# 블록담 안쪽의 낮은 마당과 이층집
YARD = Polygon([(76.25,236.6),(75.75,237.4),(74.6,239.4),(73.65,240.85),(73.05,242.45),(72.85,244.05),(72.9,245.8),(73.2,246.9),(73.8,247.85),
                (74.55,248.1),(79.3,248.9),(83.9,242.4),(80.6,240.0),(80.6,237.6)])
FENCE = [(76.25,236.6),(76.1,230.2)]
AREA = union_all([LANE,BLOCK,STRIP,YARD,LineString(FENCE).buffer(.2)]).buffer(.05)
# 난간 밖의 옛 옹벽도 걷고 흙과 덤불로 덮는다.
BRINK = LineString([(70.3,227.7),(72.3,228.2),(74.0,229.0),(76.1,230.2),(79.2,231.6)]).buffer(1.35)
ZONE = AREA.buffer(.3).union(BRINK).difference(Polygon([(72.9,255.2),(76.8,251.3),(79.,254.),(75.,257.)]))
# 빈터 가장자리에 줄지은 벚나무와 석축 뒤 대숲. 줄기의 충돌은 StoneRidge.gd가 둔다.
CHERRY = [(59.9,89.36,226.5,.62,2.6),(64.0,90.4,227.0,.66,2.1),(67.9,91.4,227.5,.74,4.0)]
BAMBOO = [(65.9,250.6),(66.9,251.9),(64.6,251.4),(65.7,252.8),(67.3,250.1),(63.6,250.2),(67.8,253.4),(64.3,253.6),(66.7,254.6),(62.6,252.2)]


def along():
    """단마다의 [왼쪽 앞, 오른쪽 앞, 오른쪽 뒤, 왼쪽 뒤], 앞턱과 뒤끝의 높이"""
    left,right = (LineString([p[k] for p in CLIMB]) for k in (0,1))
    mid = np.array([np.add(a,b)/2 for a,b in CLIMB]); run = np.r_[0,np.hypot(*np.diff(mid,axis=0).T).cumsum()]
    knots = [np.r_[0,np.hypot(*np.diff([p[k] for p in CLIMB],axis=0).T).cumsum()] for k in (0,1)]
    def edge(t):
        return [np.array(side.interpolate(np.interp(t*run[-1],run,knot)).coords[0]) for side,knot in zip((left,right),knots)]
    each = (HIGH-LOW)/COUNT
    for i in range(COUNT):
        a,b = edge(i/COUNT),edge((i+1)/COUNT)
        yield (a[0],a[1],b[1],b[0]),LOW+i*each,LOW+(i+1)*each


def height(x,y):
    best = np.full(x.shape,np.inf); level = np.zeros(x.shape)
    for a,b in zip(CURVE,CURVE[1:]):
        a,b = np.array(a),np.array(b); d = b[:2]-a[:2]
        t = np.clip(((x-a[0])*d[0]+(y-a[1])*d[1])/(d@d),0,1)
        far = np.hypot(x-a[0]-t*d[0],y-a[1]-t*d[1]); near = far<best
        best[near] = far[near]; level[near] = (a[2]+t*(b[2]-a[2]))[near]
    return level


def slope(quad,x,y):
    """디딤 앞턱에서 뒤끝까지의 비율"""
    a,b,c,d = quad; f = (a+b)/2; g = (c+d)/2; w = g-f
    return np.clip(((x-f[0])*w[0]+(y-f[1])*w[1])/(w@w),0,1)


def paving(z,mask,x0,y0,scale):
    left,low = 54,224
    iy,ix = np.indices((34*scale,32*scale)); iy += (low-y0)*scale; ix += (left-x0)*scale
    x,y = ix/scale+x0,iy/scale+y0
    # 옛 길과 이어지는 서쪽 끝과 정상 쪽 끝은 막지 않는다.
    ends = union_all([LineString(WAY[0][:2]).buffer(.35),LineString(CLIMB[-1]).buffer(.35)])
    shut = contains_xy(AREA.buffer(.1).difference(LANE.union(ends)),x,y)
    mask[iy[shut],ix[shut]] = True
    lane = contains_xy(LANE.difference(FLIGHT).buffer(.03),x,y)
    z[iy[lane],ix[lane]] = height(x[lane],y[lane]); mask[iy[lane],ix[lane]] = False
    for quad,y0_,y1 in along():
        a,b,c,d = quad; p = a+(b-a)*RAMP; q = d+(c-d)*RAMP
        for part,lift in [((a,p,q,d),0.),((p,b,c,q),RISER)]:
            on = contains_xy(Polygon(part).buffer(.02),x,y); t = slope(quad,x[on],y[on])
            z[iy[on],ix[on]] = y0_+lift+(y1-y0_-lift)*t; mask[iy[on],ix[on]] = False
    edge = LineString([(56.25,225.6),(62.4,226.5),(66.4,227.0),(69.6,227.5),(72.3,228.2),(74.0,229.0),(76.1,230.2),(76.25,236.6),(75.75,237.4),*[p[1] for p in CLIMB[1:]]])
    rim = contains_xy(union_all([edge.buffer(.13),LineString([p[0] for p in CLIMB[:-1]]).buffer(.05)]).difference(ends),x,y)
    mask[iy[rim],ix[rim]] = True


def walls(name,pos,tri):
    """계단을 받치던 옛 옹벽과 턱"""
    if not name.startswith(('W_','T_terrace','R_roji')) or not len(tri):
        return tri
    q = pos[tri]; near = np.zeros(len(tri),bool)
    for w in [(1,0,0),(0,1,0),(0,0,1),(.5,.5,0),(0,.5,.5),(.5,0,.5),(1/3,1/3,1/3)]:
        p = np.tensordot(w,q,(0,1)); near |= contains_xy(ZONE,p[:,0],-p[:,2])
    if name=='R_roji':
        m = q.mean(1); near = contains_xy(BRINK,m[:,0],-m[:,2])
    return tri[~near]


def brink(parts):
    """난간 밖 흙 가장자리는 돌로 막지 않는다. StoneRidge.gd가 흙과 덤불로 잇는다."""
    for name,rgb,pos,normals,uv,tri in parts:
        m = pos[tri].mean(1)
        yield name,rgb,pos,normals,uv,tri[~contains_xy(BRINK,m[:,0],-m[:,2])]


def clear(rows):
    where = union_all([AREA.buffer(.35),Polygon([(56.,243.),(68.5,243.),(68.5,249.),(56.,249.)]),Polygon([(74.,236.),(98.,236.),(98.,250.),(74.,250.)])])
    sea = Polygon([(62,219),(88,219),(88,230),(79,236),(78.5,228.5),(62,226)])
    return [r for r in rows if not contains_xy(where,r[1],-r[3]) and not (r[0] in ('kusu','kaki') and contains_xy(sea,r[1],-r[3]))]


def plants(path):
    rows = json.loads(path.read_text()); keep = clear(rows)
    print('[town12] 큰 석축 자리의 옛 풀',len(rows)-len(keep),'포기 제거')
    keep.extend(['sakura',x,h-.05,-y,size,turn] for x,h,y,size,turn in CHERRY)
    keep.extend(['bamboo',x,96.6+(x-62.6)*.55,-y,.9+.1*(i%3),round(i*1.7%6.2,3)] for i,(x,y) in enumerate(BAMBOO))
    path.write_text(json.dumps(keep,separators=(',',':')))
