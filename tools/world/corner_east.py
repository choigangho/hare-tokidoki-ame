"""신사 북동쪽 골목을 동쪽으로 잇는 길(CornerEast.gd). N033·N032·N031·N030·N028.
길 높이는 그대로 두고 폭을 고르게 다듬는다. 북쪽 석축 사이로 돌계단 둘이 오르고, 남쪽 B2109는 헐고 낮은 기와집을 짓는다."""
import json
import numpy as np
from shapely import LineString,Point,Polygon,contains_xy,unary_union

import gate_lane

CENTER = np.array([(321.8,251.1),(323.5,251.65),(325.,252.0),(326.4,252.45),(327.8,253.0),(329.2,253.6),(330.6,254.05),(332.,254.4),(333.5,254.7),(334.9,255.0),(336.4,255.4),(337.8,255.8),(339.2,256.15),(340.7,256.5),(342.2,256.7),(343.7,256.9),(345.2,257.1),(346.7,257.3),(348.2,257.5)])
LEVEL_X,LEVEL_Z = [321.8,326.,328.,332.,336.,340.,344.,348.4],[23.60,23.66,23.55,23.37,23.42,23.42,23.27,23.54]
_step = np.gradient(CENTER,axis=0); _step /= np.linalg.norm(_step,axis=1)[:,None]
NORMAL = np.stack([-_step[:,1],_step[:,0]],1)


def height(x):
    return np.interp(x,LEVEL_X,LEVEL_Z)


def side(d,x0=0,x1=999):
    """가운데 선에서 북쪽으로 d만큼 떨어진 선. x0~x1은 가운데 선의 범위다."""
    keep = (CENTER[:,0]>=x0-1e-6)&(CENTER[:,0]<=x1+1e-6)
    return CENTER[keep]+NORMAL[keep]*d


def band(a,b,x0=0,x1=999):
    return Polygon([*side(a,x0,x1),*side(b,x0,x1)[::-1]])


# 서쪽으로 오르는 계단과 동쪽으로 오르는 계단: 발치, 오르는 쪽, 단 수, 디딤, 아래 높이, 위 높이
WEST = (np.array([330.50,255.42]),np.array([-.940,-.341]),8,.30,23.42,25.34)
EAST = (np.array([332.62,255.86]),np.array([.968,.252]),5,.30,23.37,24.57)
DECK = band(1.02,2.25,334.9,339.2)
AREA = unary_union([band(-.90,.94),band(.7,1.95,327.8,334.9),band(.7,2.3,333.5,339.2)])
# 집터: 헐 집과 이웃 집
LOW = Polygon([(333.95,244.01),(330.75,243.24),(332.82,233.81),(317.69,230.34),(315.36,240.5),(323.36,242.3),(321.56,250.14),(332.01,252.46)])
NEXT = unary_union([Polygon([(342.57,245.45),(334.57,243.4),(332.63,252.46),(340.63,254.26)]),Polygon([(349.09,234.1),(335.82,229.91),(332.12,241.66),(347.0,245.98)])])
EAVE = LineString([(332.46,253.17),(334.67,243.58)]).buffer(.3).difference(Point(333.27,247.91).buffer(.8))
GONE = LOW.buffer(1.25,join_style=2).difference(NEXT.buffer(.05))
FACES = [((340.63,254.26),(-.9756,-.2195),(-.2195,.9756),8.2,1.4),((348.75,256.19),(-.973,-.231),(-.231,.973),8.35,1.4),((332.63,252.46),(.209,-.978),(-.978,-.209),9.27,1.1)]
OLD = unary_union([band(.55,3.3),band(-.55,-1.45)])


def raze(parts):
    """B2109의 옥상 난간, 계량기, 실외기는 다른 모양으로 바뀌기 전에 걷는다."""
    for i,(k,rgb,p,n,uv,t) in enumerate(parts):
        size = {'H_ac':30}.get(k,6)
        if k not in ('H_parapet','H_parapet_cap','H_meter','H_ac','H_frame','H_gutter') or not len(t) or t.size%size:
            continue
        q = t.reshape(-1,size); v = p[q]
        gone = contains_xy(GONE,v[...,0],-v[...,2]).all(1)&(v[...,1]>20.5).all(1)
        if gone.any():
            parts[i] = k,rgb,p,n,uv,q[~gone].reshape(-1,3)
            print('[town12] 헐린 B2109의 부속',k,gone.sum(),'벌 제거')


# 북쪽 골판 울타리의 서쪽 토막(ShrineCorner.gd의 TURN_NORTH)
FENCE = [(315.55,250.2),(317.05,250.7),(318.45,251.1),(319.95,251.5),(321.35,251.9)]


def clear(name,pos,tri):
    if not len(tri):
        return tri
    if name.startswith('H_'):
        q = pos[tri]
        tri = tri[~(contains_xy(GONE,q[...,0],-q[...,2]).all(1)&(q[...,1]>20.).all(1))]
        if any(k in name for k in ('roof','ridge','soffit','fascia','gutter')):
            q = pos[tri]; m = q.mean(1)
            # 이웃 이층집 벽 속에 묻혀 있던 B2109의 동쪽 처마 끝. 이층집을 한 층 낮추면 드러난다.
            m = q.mean(1); high = (q[...,1]>30.25).all(1)&(np.ptp(q[...,1],1)<.3)
            tri = tri[~(high&contains_xy(EAVE,m[:,0],-m[:,2]))]
            q = pos[tri]; m = q.mean(1)
            tri = tri[~(contains_xy(LOW.buffer(1.4,join_style=2),q[...,0],-q[...,2]).all(1)&contains_xy(LOW.buffer(.6),m[:,0],-m[:,2])&(q[...,1]>20.).all(1))]
        return gate_lane.clear(name,pos,tri,FACES,31.)
    if name.startswith('W_') or name=='T_terrace':
        if name=='T_terrace':
            # 윗집 터의 남쪽 귀가 골판 울타리 밖으로 비어져 나온다. 석축 뒤로 물린다.
            out = np.hypot(pos[:,0]-321.87,pos[:,2]+251.97)<.15
            pos[out,2] = -252.40
            # 비치는 골판 뒤로 마당 바닥의 끝이 보이지 않게, 울타리 가까이 온 끝을 안으로 들인다.
            fence = np.array(FENCE+[p for p in np.asarray(side(.92,321.8,328.)) if p[0]>FENCE[-1][0]])
            n = np.interp(pos[:,0],fence[:,0],fence[:,1]); d = -pos[:,2]-n
            near = (pos[:,0]>316.)&(pos[:,0]<327.)&(pos[:,1]>25.4)&(pos[:,1]<25.9)&(d>-.30)&(d<.42)
            pos[near,2] = -(n[near]+.42)
        q = pos[tri]; m = q.mean(1)
        old = contains_xy(OLD,m[:,0],-m[:,2])&(m[:,1]>21.)&(m[:,1]<28.)
        if name=='T_terrace':
            old &= np.ptp(q[...,1],1)>.2
        return tri[~old]
    return tri


def paving(z,mask,x0,y0,scale):
    left,low = 319,248
    iy,ix = np.indices((13*scale,31*scale)); iy += (low-y0)*scale; ix += (left-x0)*scale
    x,y = ix/scale+x0,iy/scale+y0
    zone = contains_xy(unary_union([band(-.92,.96),band(.7,1.8,330.6,333.5)]),x,y)
    z[iy[zone],ix[zone]] = height(x[zone]); mask[iy[zone],ix[zone]] = False
    # 막는 자리: 북쪽 석축, 계단 옆면과 뒤 석축, 남쪽 울타리와 집
    solid = [LineString(side(1.08,321.8,327.8)).buffer(.16),LineString(side(1.10,339.2,347.)).buffer(.18),LineString(side(-.98,321.8,347.)).buffer(.12),
             LineString(side(2.05,327.8,334.9)).buffer(.16),LineString(side(.95,333.5,339.2)).buffer(.13)]
    shut = contains_xy(unary_union(solid),x,y)
    level = np.full(x.shape,np.nan)
    deck = contains_xy(DECK,x,y); level[deck] = EAST[5]
    for foot,up,count,run,lo,hi in (WEST,EAST):
        e = np.stack([x,y],-1)-foot; b = e@up; a = e@np.array([up[1],-up[0]])
        shut |= (abs(a)<.62)&(b>.0)&(b<count*run+.8)
        climb = (abs(a)<.40)&(b>-.35)&(b<count*run+.7)
        level[climb] = lo+(hi-lo)/count*np.clip(np.floor(b[climb]/run)+1,0,count)
    mask[iy[shut],ix[shut]] = True
    ok = np.isfinite(level)
    z[iy[ok],ix[ok]] = level[ok]; mask[iy[ok],ix[ok]] = False


def plants(path):
    rows = json.loads(path.read_text()); rng = np.random.default_rng(33)
    zone = unary_union([band(-2.2,3.0),GONE])
    keep = [r for r in rows if not contains_xy(zone,r[1],-r[3])]
    for d,x0,x1 in ((.80,322.,327.),(-.78,322.,332.),(.80,340.,347.)):
        way = LineString(side(d,x0,x1))
        for t in np.arange(.4,way.length,.8):
            if rng.random()<.45:
                x,y = way.interpolate(t).coords[0]
                keep.append([str(rng.choice(['fern','sedge'])),*np.round([x,height(x)-.03,-y,rng.uniform(.2,.38),rng.uniform(-3,3)],3).tolist()])
    print('[town12] 신사 북동쪽에서 동쪽으로 가는 골목의 풀',len(rows)-len(keep),'포기 감소')
    path.write_text(json.dumps(keep,separators=(',',':')))
