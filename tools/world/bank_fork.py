"""덩굴 둑 갈림길 N178·N171·N167(BankFork.gd). 아래 계단은 둑 밑 흙길로 돌아 여섯 단 위의 갈림길로 오르고,
거기서 석축 옆 좁은 돌계단과 고갯길로 갈라진다. 자리와 높이는 BankFork.json을 함께 읽는다."""
import json
from pathlib import Path
import numpy as np
from shapely import LineString,Polygon,contains_xy,union_all

FORK = json.loads((Path(__file__).resolve().parents[2]/'game/world/districts/west/BankFork.json').read_text())


def ribbon(row):
    axis = np.array(row['axis']); way = np.gradient(axis[:,:2],axis=0)
    way /= np.hypot(*way.T)[:,None]
    side = np.stack([way[:,1],-way[:,0]],axis=1)*np.array(row['half'])[:,None]
    return Polygon([*(axis[:,:2]-side),*(axis[:,:2]+side)[::-1]]).buffer(0)


def flight(row):
    a,b = np.array(row['foot'][:2]),np.array(row['top'][:2])
    way = (b-a)/np.linalg.norm(b-a); side = np.array([way[1],-way[0]])*row['half']
    return Polygon([a-side,b-side,b+side,a+side])


PATH,WEST = ribbon(FORK['path']),ribbon(FORK['west'])
LOWER,UPPER = flight(FORK['lower']),flight(FORK['upper'])
LANDING,CREST = Polygon(FORK['landing']),Polygon(FORK['crest'])
# B2335 옆문은 석축 위 마당으로 난다. 돌계단 맨 위의 흰 창살문에서 다섯 단 내려간다.
# 아랫집 현관 앞과 아래 계단 첫 단 앞을 길과 잇는 자리
APRON = union_all([Polygon(q) for q in FORK['aprons']])
GATE,YARD = flight(FORK['gate']),Polygon(FORK['yard'])
FLOOR = union_all([PATH,WEST,LOWER,UPPER,LANDING,CREST,GATE,YARD,APRON]).buffer(.01)
# 걷어 내는 옛 길: 둑을 곧장 오르던 계단, 넓은 참, 첫 계단과 두 옆길의 어귀
ZONE = union_all([FLOOR.buffer(.3),LineString([(124.35,132.3),(123.9,135.3),(123.1,139.9),(123.0,142.2),(123.7,144.6)]).buffer(1.5),
                  LineString([(117.6,134.6),(121.1,135.3),(124,135.6),(127.6,136.2),(130.9,137.4),(133.6,139.4)]).buffer(1.25)])
# 옛 길과 맞닿는 네 끝. 새 바닥의 끝 선부터 바깥쪽은 막지도 자르지도 않는다.
def beyond(a,b,out):
    a,b,out = np.array(a),np.array(b),np.array(out)/np.hypot(*out)
    side = (b-a)/np.linalg.norm(b-a)
    a,b = a-side*1.2,b+side*1.2
    return Polygon([a,b,b+out*3,a+out*3])


ENDS = union_all([beyond((123.6,131.76),(125.2,131.76),(0,-1)),beyond((133.2,140.0),(134.4,139.0),(.76,.65)),
                  beyond((123.4,146.9),(125.05,146.3),(.34,.94)),beyond((116.9,135.05),(117.5,133.75),(-.9,-.4))])


# 옛 바닥을 도려내는 자리. 네 끝은 새 바닥이 닿는 데까지만 잘라야 옛 길과 이어진다.
CUT = ZONE.difference(ENDS).union(FLOOR).buffer(.001)
CUT = max(getattr(CUT,'geoms',[CUT]),key=lambda g:g.area)

THICKET = Polygon(FORK['thicket'])


def along(axis,x,y):
    """가장 가까운 자리의 높이"""
    best = np.full(x.shape,np.inf); h = np.zeros(x.shape)
    for a,b in zip(axis,axis[1:]):
        way = b[:2]-a[:2]
        t = np.clip(((x-a[0])*way[0]+(y-a[1])*way[1])/(way@way),0,1)
        far = (x-a[0]-t*way[0])**2+(y-a[1]-t*way[1])**2
        h = np.where(far<best,a[2]+t*(b[2]-a[2]),h); best = np.minimum(best,far)
    return h


def tread(row,x,y):
    a,b = np.array(row['foot']),np.array(row['top'])
    way = b[:2]-a[:2]; t = ((x-a[0])*way[0]+(y-a[1])*way[1])/(way@way)
    n = row['count']
    return a[2]+(b[2]-a[2])*np.clip(np.floor(t*n)+1,0,n)/n


def level(x,y):
    upper = np.array(FORK['upper']['top'])
    old = np.array([124.35,146.7]); way = old-upper[:2]
    t = np.clip(((x-upper[0])*way[0]+(y-upper[1])*way[1])/(way@way),0,1)
    h = np.full(x.shape,np.nan)
    for area,value in [(WEST,along(np.array(FORK['west']['axis']),x,y)),(PATH.union(APRON),along(np.array(FORK['path']['axis']),x,y)),
                       (YARD,np.full(x.shape,FORK['yard_level'])),(GATE,tread(FORK['gate'],x,y)),(LANDING,np.full(x.shape,FORK['landing_level'])),
                       (CREST,upper[2]+t*.45),(LOWER,tread(FORK['lower'],x,y)),(UPPER,tread(FORK['upper'],x,y))]:
        h = np.where(contains_xy(area.buffer(.012),x,y),value,h)
    return h


def paving(z,mask,x0,y0,scale):
    a,b,c,d = ZONE.union(THICKET).bounds
    iy,ix = np.indices((int((d-b+2)*scale),int((c-a+2)*scale)))
    iy += int((b-1-y0)*scale); ix += int((a-1-x0)*scale)
    x,y = ix/scale+x0,iy/scale+y0
    shut = contains_xy(ZONE.difference(FLOOR).difference(ENDS),x,y)
    mask[iy[shut],ix[shut]] = True
    # 사진에서 사람이 들어갈 수 없게 우거진 서쪽 비탈
    mask[iy[contains_xy(THICKET,x,y)],ix[contains_xy(THICKET,x,y)]] = True
    h = level(x,y); on = contains_xy(FLOOR,x,y)&np.isfinite(h)
    z[iy[on],ix[on]] = h[on]; mask[iy[on],ix[on]] = False


def walls(name,pos,tri):
    """옛 계단 옆의 턱과 돌담. 새 석축과 블록 담은 BankFork.gd가 세운다."""
    if not len(tri) or not name.startswith(('W_','T_terrace','R_','T_ground')):
        return tri
    q = pos[tri]; m = q.mean(1)
    # 바닥은 CUT에서 이미 정확히 도려냈다. 가운데만 보고 버리면 네 끝에서 걸친 단까지 사라진다.
    area = CUT.buffer(-.02) if name.startswith(('R_','T_ground')) else ZONE.buffer(.12)
    old = contains_xy(area,m[:,0],-m[:,2])
    if name=='T_ground':
        n = np.cross(q[:,1]-q[:,0],q[:,2]-q[:,0])
        old &= abs(n[:,1])<.2*np.linalg.norm(n,axis=1)
    return tri[~old]


def brink(parts):
    for name,rgb,pos,normals,uv,tri in parts:
        m = pos[tri].mean(1)
        yield name,rgb,pos,normals,uv,tri[~contains_xy(ZONE.buffer(.2),m[:,0],-m[:,2])]


def fine(points,gap=.25):
    """걷는 선을 촘촘히 나눈다."""
    line = LineString(points); n = int(np.ceil(line.length/gap))
    return [[round(v,4) for v in line.interpolate(i/n,normalized=True).coords[0]] for i in range(n+1)]


def centre():
    """동쪽 길, 갈림길, 돌계단 위와 고갯길을 잇는 걷는 선"""
    f = FORK
    up = [f['path']['axis'][4],f['lower']['foot'],f['lower']['top'],[126.35,138.75],f['upper']['foot'],f['upper']['top'],[124.3,146.3]]
    return [p[:2] for p in up]


def trim(result):
    """새 바닥에 걸친 옛 단 코와 난간을 빼고, 걷는 선을 새 길로 바꾼다."""
    area = ZONE.buffer(.25)
    for r in result:
        if r['lane'] not in ('LN119','LN134','LN143','LN071'):
            continue
        r['lips'] = [p for p in r['lips'] if not contains_xy(area,(p[0]+p[3])/2,(p[1]+p[4])/2)]
        rails = []
        for line in r['rails']:
            run = []
            for p in line:
                if contains_xy(area,p[0],p[1]):
                    if len(run)>1:
                        rails.append(run)
                    run = []
                else:
                    run.append(p)
            if len(run)>1:
                rails.append(run)
        r['rails'] = rails
        if r['lane']=='LN119' and 'walk' in r:
            r['walk'] = [p for p in r['walk'] if not contains_xy(CUT.buffer(.1),p[0],p[1])]
        if r['lane']=='LN134' and 'route' in r:
            r['route'] = centre()[3:]+[p for p in r['route'] if p[1]>146.6]
            # 첫 계단의 디딤면마다 한 점. 단 코는 BankFork.gd의 돌이 대신한다.
            foot,top,n = (np.array(FORK['upper'][k]) for k in ('foot','top','count'))
            r['walk'] = [np.round(foot[:2]+(top-foot)[:2]*(i+.5)/n,4).tolist() for i in range(int(n))]
        if r['lane']=='LN071':
            r['route'] = [p for p in r['route'] if p[0]<117.1]+[p[:2] for p in FORK['west']['axis']]+[[126.35,138.75]]
        if r['lane']=='LN143':
            r['walk'] = fine([p[:2] for p in FORK['path']['axis'][1:]])+[p for p in r['walk'] if p[0]>134.1]


def clear(rows):
    """새 길과 옛 둑에 심은 풀과 나무를 걷는다. 칡과 벚나무는 BankFork.gd가 심는다."""
    area = ZONE.union(THICKET).buffer(.5)
    return [r for r in rows if not contains_xy(area,r[1],-r[3])]
