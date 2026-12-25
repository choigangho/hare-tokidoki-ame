"""덩굴 비탈길 N084와 그 위 갈림길 N065(VineLane.gd). 넓던 콘크리트 계단과 창고 앞 돌단을 걷고,
왼쪽은 낮은 시멘트 단, 오른쪽은 매끈한 비탈띠인 좁은 길로 다시 깐다. 자리와 높이는 VineLane.json을 함께 읽는다."""
import json
from pathlib import Path
import numpy as np
from shrine_fork import grounds
from shapely import LineString,Polygon,contains_xy,union_all

LANE = json.loads((Path(__file__).resolve().parents[2]/'game/world/districts/west/VineLane.json').read_text())
AXIS = np.array(LANE['axis'])
LEFT,SPLIT,RIGHT,FOOT = (LANE[k] for k in ('left','split','right','foot'))
RUN = np.r_[0,np.hypot(*np.diff(AXIS[:,:2],axis=0).T).cumsum()]
WAY = np.gradient(AXIS[:,:2],axis=0)
WAY /= np.hypot(*WAY.T)[:,None]
SIDE = np.stack([WAY[:,1],-WAY[:,0]],axis=1)
FORK = LANE['fork']


def offset(d,a=0.,b=np.inf):
    use = (RUN>=a-.01)&(RUN<=b+.01)
    return AXIS[use,:2]+SIDE[use]*d


def strip(d0,d1,a=0.,b=np.inf):
    return Polygon([*offset(d0,a,b),*offset(d1,a,b)[::-1]]).buffer(0)


BRANCH = Polygon([*LANE['branch_left'],*LANE['branch_right'][::-1]])
MAIN = strip(LEFT,RIGHT).union(strip(RIGHT-.1,FOOT,*FORK))
# 비탈띠 옆 갈림길 어귀까지 틈 없이 잇는 자리
MOUTH = Polygon([*offset(RIGHT-.2,*FORK),*LANE['branch_left'][:1],*LANE['branch_right'][:1]]).convex_hull
FLOOR = union_all([MAIN,BRANCH,MOUTH]).buffer(.01)
# 새 길 양 끝과 옛 길 사이에 벌어지는 틈. VineLane.gd의 end_plates가 같은 자리를 덮는다.
PLATES = [(Polygon([p[:2] for p in rim]),float(np.mean([p[2] for p in rim]))) for rim in LANE['plates']]
# 항구가 보이는 계단 옆의 흙 비탈. 계단을 옆에서 타고 오르지 않게 막는다.
BESIDE = Polygon([(90.92,173.55),(93.4,173.55),(93.4,174.12),(90.92,174.12)])
# 걷어 내는 옛 바닥과 담: 길 양옆의 턱과 돌담, 창고 앞 돌단
SHED = Polygon([(82.0,198.2),(81.6,199.6),(82.3,201.2),(83.8,202.5),(85.6,203.0),(87.2,201.45),(86.35,200.55),(85.75,199.6),(85.6,198.4),(84.95,196.1)])
ZONE = union_all([strip(LEFT-.62,FOOT+.72),SHED,BRANCH.buffer(.12)])
OLD = ZONE.union(SHED.buffer(.6))
ENDS = union_all([LineString([offset(LEFT-1)[k],offset(FOOT+1)[k]]).buffer(.3) for k in (0,-1)]+
                 [LineString([LANE['branch_left'][-1],LANE['branch_right'][-1]]).buffer(.3)])
# 덩굴이 뒤덮는 비탈. 심은 풀과 수국은 걷고, 바다가 보이는 오른쪽은 나무도 비운다.
VINES = LineString(offset(0.,0,26)).buffer(9.).union(LineString(offset(0.)).buffer(4.5))
OPEN = union_all([strip(FOOT,11.,0,19.),strip(-3.6,FOOT)])


def riser(s):
    """단 위에 더 솟은 높이. 디딤판은 길보다 덜 기울어 다음 단 앞에서 바탕과 만난다."""
    up = np.zeros_like(s)
    for key in ('low','high'):
        q = LANE[key]
        k = (s-q['start'])/q['going']
        on = (k>=0)&(k<q['count'])
        up = np.where(on,q['riser']*(1-(k-np.floor(k))),up)
    return up


def place(x,y):
    """가장 가까운 길 가운데 자리의 (거리, 옆, 바탕 높이)"""
    best = np.full(x.shape,np.inf)
    s = np.zeros(x.shape); d = np.zeros(x.shape); h = np.zeros(x.shape)
    for i,(a,b) in enumerate(zip(AXIS,AXIS[1:])):
        way = b[:2]-a[:2]
        t = np.clip(((x-a[0])*way[0]+(y-a[1])*way[1])/(way@way),0,1)
        ex,ey = x-a[0]-t*way[0],y-a[1]-t*way[1]
        far = ex*ex+ey*ey
        near = far<best
        best = np.where(near,far,best)
        s = np.where(near,RUN[i]+t*(RUN[i+1]-RUN[i]),s)
        d = np.where(near,np.sqrt(far)*np.sign(way[1]*ex-way[0]*ey),d)
        h = np.where(near,a[2]+t*(b[2]-a[2]),h)
    return s,d,h


def branch(x,y):
    """갈림길 오른쪽 길을 따라간 비율"""
    a = np.array(LANE['branch_left']); b = np.array(LANE['branch_right'])
    rail = [np.array([np.interp(np.linspace(0,1,17),np.linspace(0,1,len(q)),q[:,k]) for k in (0,1)]).T for q in (a,b)]
    mid = (rail[0]+rail[1])/2
    run = np.r_[0,np.hypot(*np.diff(mid,axis=0).T).cumsum()]
    best = np.full(x.shape,np.inf); found = np.zeros(x.shape)
    for i,(p,q) in enumerate(zip(mid,mid[1:])):
        way = q-p; t = np.clip(((x-p[0])*way[0]+(y-p[1])*way[1])/(way@way),0,1)
        far = (x-p[0]-t*way[0])**2+(y-p[1]-t*way[1])**2
        near = far<best
        best = np.where(near,far,best); found = np.where(near,(run[i]+t*(run[i+1]-run[i]))/run[-1],found)
    return found


def level(x,y):
    s,d,h = place(x,y)
    main = h+np.where(d<SPLIT,riser(s),0.)
    t = branch(x,y)
    low,high = LANE['branch_level']
    blend = np.clip(t/.55,0,1); blend = blend*blend*(3-2*blend)
    side = contains_xy(BRANCH.union(MOUTH),x,y)&(d>RIGHT)
    return np.where(side,h+(low+(high-low)*t-h)*blend,main)


def paving(z,mask,x0,y0,scale):
    a,b,c,d = ZONE.bounds
    iy,ix = np.indices((int((d-b+2)*scale),int((c-a+2)*scale)))
    iy += int((b-1-y0)*scale); ix += int((a-1-x0)*scale)
    x,y = ix/scale+x0,iy/scale+y0
    shut = contains_xy(ZONE.difference(FLOOR).difference(ENDS),x,y)
    mask[iy[shut],ix[shut]] = True
    on = contains_xy(FLOOR,x,y)
    z[iy[on],ix[on]] = level(x[on],y[on]); mask[iy[on],ix[on]] = False
    for rim,h in [*PLATES,(BESIDE,None)]:
        a,b,c,d = rim.bounds
        iy,ix = np.indices((int((d-b+1)*scale),int((c-a+1)*scale)))
        iy += int((b-.5-y0)*scale); ix += int((a-.5-x0)*scale)
        on = contains_xy(rim,ix/scale+x0,iy/scale+y0)
        mask[iy[on],ix[on]] = h is None
        if h is not None:
            z[iy[on],ix[on]] = h


def walls(name,pos,tri):
    """옛 턱과 돌담, 창고 앞 돌단. 선 흙면은 나중에 돌담으로 바뀌므로 함께 뺀다."""
    if not len(tri) or not name.startswith(('W_','T_terrace','R_','T_ground')):
        return tri
    q = pos[tri]; m = q.mean(1)
    old = contains_xy(OLD,m[:,0],-m[:,2])
    if name=='T_ground':
        n = np.cross(q[:,1]-q[:,0],q[:,2]-q[:,0])
        old &= abs(n[:,1])<.2*np.linalg.norm(n,axis=1)
    return tri[~old]


def brink(parts):
    for name,rgb,pos,normals,uv,tri in parts:
        m = pos[tri].mean(1)
        yield name,rgb,pos,normals,uv,tri[~contains_xy(OLD.buffer(.2),m[:,0],-m[:,2])]


def trim(result):
    """새 바닥의 단 코와 난간을 뺀다. 흰 난간은 능선 쪽으로 남은 줄까지 VineLane.gd가 한 줄로 세운다."""
    upper = []
    for r in result:
        if r['lane'] not in ('LN138','LN095','LN096'):
            continue
        r['lips'] = [p for p in r['lips'] if not contains_xy(ZONE,(p[0]+p[3])/2,(p[1]+p[4])/2)]
        for line in r['rails']:
            upper.extend(p for p in line if r['lane']=='LN095' and p[0]<AXIS[-1,0]-.6)
        r['rails'] = []
    s = np.arange(FORK[0]-7.4,RUN[-1]+.01,.7)
    x,y,h = (np.interp(s,RUN,AXIS[:,k]) for k in range(3))
    side = np.stack([np.interp(s,RUN,SIDE[:,k]) for k in (0,1)],axis=1)*(LEFT-.02)
    own = np.stack([x+side[:,0],y+side[:,1],h],axis=1).round(3).tolist()
    result.append(dict(lane='vine_lane',lips=[],rails=[own+sorted(upper,key=lambda p:-p[0])]))


def clear(rows,source):
    """옛 풀과 나무를 걷고, 왼쪽 비탈 너머에 사진에 보이는 대숲을 심는다."""
    keep = [r for r in rows if not contains_xy(OPEN,r[1],-r[3]) and
            not (r[0] not in ('kusu','kaki','bamboo') and contains_xy(VINES,r[1],-r[3]))]
    height = grounds(source,(60,95,170,215))
    grove = Polygon([*offset(-7.5,6,17),*offset(-13.5,6,13)[::-1]]).buffer(0)
    rng = np.random.default_rng(84); spots = []; x0,y0,x1,y1 = grove.bounds
    for _ in range(4000):
        q = rng.uniform((x0,y0),(x1,y1))
        if len(spots)<44 and contains_xy(grove,*q) and all(np.hypot(*(q-r))>1.0 for r in spots):
            spots.append(q)
    for x,y in spots:
        h = height(x,y)
        if h is not None:
            keep.append(['bamboo',*np.round([x,h-.05,-y,rng.uniform(.75,1.1),rng.uniform(-3,3)],3).tolist()])
    return keep
