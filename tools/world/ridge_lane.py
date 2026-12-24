"""학교 뒤 능선 골목 N027·N013(RidgeLane.gd). 서쪽 비탈길에서 바위 계단 앞을 지나 고갯길 쪽으로 가는 길.
1 m 넘게 솟았던 길을 사진처럼 펴고, 바위 계단만 길에서 북쪽으로 올린다. 시야를 막던 네 집은 비우고 다시 짓는다."""
import json
import numpy as np
from shapely import LineString,Polygon,box,contains_xy,union_all

# 북쪽 끝, 남쪽 끝, 높이. 서쪽 LN141에서 동쪽 LN082까지
WAY = [((204.55,254.0),(205.65,252.0),35.82),((206.6,255.4),(207.7,253.1),35.62),((209.0,256.75),(210.45,254.35),35.16),
       ((210.6,257.9),(210.9,256.45),34.82),((212.6,259.75),(212.95,256.45),34.76),((213.9,260.85),(214.4,257.95),34.72),((215.3,261.75),(216.1,259.5),34.67),
       ((218.75,263.75),(219.2,261.1),34.52),((221.4,264.45),(222.2,262.25),34.45),((224.6,265.45),(225.4,263.35),34.55),
       ((228.4,266.65),(229.3,264.65),34.60),((232.2,267.95),(232.8,265.7),34.60)]
LANE = union_all([Polygon([a[0],a[1],b[1],b[0]]) for a,b in zip(WAY,WAY[1:])])
# 바위 계단. 오르는 사람의 오른쪽 끝, 왼쪽 끝, 단 수, 끝 높이
FOOT = [(218.6,263.5),(216.1,261.95)]
FOOT_Y = 34.55
RISE = [((218.15,265.55),(215.15,264.35),9,36.18),((215.35,268.3),(213.45,268.0),9,37.78)]
FLIGHT = Polygon([FOOT[1],RISE[0][1],RISE[1][1],RISE[1][0],RISE[0][0],FOOT[0]])
# 석축, 바위, 화단 담의 앞선. RidgeLane.gd와 같다.
WALL = [(204.4,254.35),(206.7,256.6),(209.5,258.1),(211.5,259.15),(213.35,260.75),(215.25,262.1)]
ROCK = [(214.8,261.75),(215.95,262.35),(215.5,263.4),(215.0,264.45),(214.2,266.2),(213.35,268.0)]
PLANTER = [(219.75,265.35),(220.8,263.95),(224.6,265.45),(228.4,266.65),(232.1,267.95),(233.3,268.4)]
LOW = [(206.4,255.35),(209.0,256.8),(210.95,258.1),(211.3,258.95)]
EDGE = [(212.95,256.35),(214.6,258.1),(216.2,259.55),(218.2,260.6),(220.2,261.55),(222.4,262.3),(224.9,263.15),(227.4,264.05),(231.9,265.45)]
# 석축 위 정원과 바위가 차지하는 자리
BANK = Polygon([*WALL,*ROCK[1:],(212.4,267.4),(214.1,264.2),(206.8,258.7),(204.6,256.4)])
GARDEN = Polygon([*PLANTER[:5],(231.7,269.3),(227.9,268.3),(220.2,266.2)])
# 계단 옆담과 화단 담 사이, 전봇대 뒤의 세모난 자리
NOOK = Polygon([(218.75,263.6),(218.6,265.3),(219.75,265.35),(220.85,263.9)])
# 난간 턱과 기와집 사이의 낮은 뒷마당
YARD = Polygon([*EDGE,(234.2,264.6),(213.1,256.2)])
# 서쪽 흰 집 벽 밑까지 이어지는 콘크리트
SIDE = Polygon([(210.9,256.45),(210.45,254.35),(207.7,253.1),(205.65,252.0),(203.6,250.6),(203.9,249.6),(209.9,253.45),(210.86,254.2)])
# 아랫골목에서 올라오는 LN140의 마지막 단
LN140 = box(210.88,246,213.05,256.43)
AREA = union_all([LANE,FLIGHT,BANK,GARDEN,NOOK,SIDE,YARD]).buffer(.5,join_style='mitre').buffer(-.45,join_style='mitre').difference(LN140)
HOUSES = {'B1982':[(213.8,264.0),(206.7,258.9),(202.7,264.0),(208.2,268.1),(211.1,268.3)],
          'B1984':[(227.5,267.6),(220.0,265.4),(217.6,274.0),(222.7,275.4),(222.4,276.3),(224.8,277.0)],
          'B1987':[(237.3,255.1),(216.5,247.6),(213.1,256.2),(234.1,264.7)],
          'B1998':[(211.8,248.8),(201.9,243.3),(199.9,246.9),(203.4,249.1),(203.1,249.7),(209.7,253.4)]}
B1985 = Polygon([(239.7,271.9),(228.0,268.8),(225.8,276.5),(237.7,280.2)]).buffer(.5)
# 길 동쪽 끝을 막아선 집. 뒷집과 가까워 여유를 적게 둔다.
B2072 = Polygon([(242.9,264.2),(239.1,262.7),(236.4,270.0),(240.2,271.4)])
B2074 = Polygon([(249.0,266.1),(244.2,265.2),(240.6,276.7),(247.2,279.0)])
SITES = union_all([Polygon(p).buffer(.9) for p in HOUSES.values()]).difference(B1985).union(B2072.buffer(1.4,join_style='mitre').difference(B2074.buffer(.1))).union(box(211.5,264.4,214.3,268.2))


def raze(parts):
    """다섯 집의 옛 몸체를 창과 설비를 다시 짜기 전에 걷는다."""
    for i,(k,rgb,p,n,uv,t) in enumerate(parts):
        if not len(t) or not k.startswith(('H_','B_')):
            continue
        q = p[t]
        gone = contains_xy(SITES,q[...,0],-q[...,2]).all(1)
        if len(t)%2==0 and not k.startswith(('H_roof','H_soffit')):
            # 계량기처럼 네모를 두 장씩 세는 부품은 짝을 맞춰 걷는다. 지붕은 세모로도 나뉘어 짝이 맞지 않는다.
            gone = np.repeat(gone.reshape(-1,2).all(1),2)
        if gone.any():
            parts[i] = k,rgb,p,n,uv,t[~gone]


def height(x,y):
    """길 가운데 선에서 가장 가까운 자리의 높이"""
    line = [(np.add(a,b)/2,h) for a,b,h in WAY]
    best = np.full(x.shape,np.inf); level = np.zeros(x.shape)
    for (a,h),(b,k) in zip(line,line[1:]):
        d = b-a; t = np.clip(((x-a[0])*d[0]+(y-a[1])*d[1])/(d@d),0,1)
        far = np.hypot(x-a[0]-t*d[0],y-a[1]-t*d[1]); near = far<best
        best[near] = far[near]; level[near] = (h+t*(k-h))[near]
    return level


def treads():
    """단마다의 네모와 윗면 높이"""
    edge,y = FOOT,FOOT_Y
    for right,left,count,top in RISE:
        at = lambda t: [np.array(a)*(1-t)+np.array(b)*t for a,b in zip(edge,(right,left))]
        for i in range(count):
            a,b = at(i/count),at((i+1)/count)
            yield Polygon([a[0],a[1],b[1],b[0]]),y+(top-y)*(i+1)/count
        edge,y = (right,left),top


def paving(z,mask,x0,y0,scale):
    left,low = 200,246
    iy,ix = np.indices((26*scale,38*scale)); iy += (low-y0)*scale; ix += (left-x0)*scale
    x,y = ix/scale+x0,iy/scale+y0
    lane = contains_xy(union_all([LANE,NOOK,SIDE]).buffer(.06).difference(LN140),x,y)
    z[iy[lane],ix[lane]] = height(x[lane],y[lane]); mask[iy[lane],ix[lane]] = False
    for tread,h in treads():
        on = contains_xy(tread.buffer(.03),x,y)
        z[iy[on],ix[on]] = h; mask[iy[on],ix[on]] = False
    shut = contains_xy(union_all([BANK,GARDEN,YARD,Polygon(HOUSES['B1998'])]),x,y)
    for line,r in [(WALL,.16),(ROCK,.12),(PLANTER,.14),(LOW,.12),(EDGE,.12),(GATE,.12),(DOOR,.12)]:
        shut |= contains_xy(LineString(line).buffer(r,cap_style='flat'),x,y)
    mask[iy[shut],ix[shut]] = True


# 옛 옹벽을 걷는 범위. 아랫골목 계단과 이어지는 담은 남긴다.
ZONE = AREA.buffer(.25).difference(LN140.buffer(.35))
# 계단 오른쪽 담과 기와 문이 서는 줄
GATE = [(218.68,263.66),(218.6,264.35),(218.38,265.72),(217.0,267.05),(215.55,268.42)]
DOOR = [(218.38,265.72),(219.95,265.45)]


def clear(rows):
    """새 길과 담, 다시 지은 집에 걸린 풀과 나무를 뺀다."""
    where = union_all([AREA.buffer(.4),SITES])
    return [r for r in rows if not contains_xy(where,r[1],-r[3])]


def walls(name,pos,tri):
    """길가를 두르던 옛 옹벽과 턱"""
    if not name.startswith(('W_','T_terrace')) or not len(tri):
        return tri
    # 긴 벽면은 가운데가 멀리 있어도 새 길에 걸치면 걷는다.
    q = pos[tri]; near = np.zeros(len(tri),bool)
    for w in [(1,0,0),(0,1,0),(0,0,1),(.5,.5,0),(0,.5,.5),(.5,0,.5),(1/3,1/3,1/3)]:
        p = np.tensordot(w,q,(0,1)); near |= contains_xy(ZONE,p[:,0],-p[:,2])
    return tri[~near]


# 석축 서쪽 위에서 뒷집을 가리는 큰 나무
TREES = [('kusu',204.6,37.3,257.9,.62),('kusu',201.9,37.4,255.2,.55),('kusu',207.2,37.4,259.6,.42)]


def plants(path):
    rows = json.loads(path.read_text()); keep = clear(rows)
    keep.extend([kind,x,h,-y,size,round(x%3,3)] for kind,x,h,y,size in TREES)
    print('[town12] 능선 골목의 옛 풀',len(rows)-len(keep)+len(TREES),'포기 제거')
    path.write_text(json.dumps(keep,separators=(',',':')))
