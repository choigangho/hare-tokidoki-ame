"""신사 아랫마당(ShrineYard.gd). 돌문을 지나는 돌단과 모래 마당. a는 돌문 가운데에서 동쪽, b는 안쪽이다."""
import json
import numpy as np
from shapely import LineString,Point,Polygon,contains_xy,unary_union

GATE = np.array([274.202,195.8375]); A = np.array([.9375,.3481]); B = np.array([-.3481,.9375])
TREADS = [(-1.75,-1.4,24.3),(-1.4,-1.05,24.42),(-1.05,1.0,24.54),(1.0,4.9,24.62),(4.9,5.26,24.745),(5.26,5.62,24.87),(5.62,5.98,24.995),(5.98,6.34,25.12),(6.34,6.7,25.245),(6.7,7.35,25.37)]


def spot(a,b):
    return GATE+a*A+b*B


AREA = Polygon([spot(-2.95,-1.72),spot(2.95,-1.72),spot(2.95,7.1),spot(-2.95,7.1)])
# 모래가 드러난 마당
WEST_COURT = Polygon([(262.2,203.4),(267.6,199.8),(271.2,201.9),(274.2,203.4),(276.8,204.8),(277.0,209.3),(279.6,211.3),(287.8,213.4),(291.0,219.2),(287.6,221.4),(279.0,216.2),(270.2,212.9),(263.8,214.3),(260.4,209.0)])
EAST_COURT = Polygon([(285.6,213.2),(290.6,213.3),(291.2,211.6),(291.9,206.6),(296.6,206.6),(300.6,208.6),(303.6,211.6),(304.4,216.4),(304.0,220.6),(300.2,219.9),(296.6,218.6),(292.6,218.6),(291.4,220.6),(287.0,219.4)])
COURT = unary_union([WEST_COURT,EAST_COURT])
# 동쪽 문(ShrineEast.gd). a는 문에서 골목 쪽으로 내려가는 길이, b는 그 왼쪽(북)이다.
EXIT = np.array([302.45,219.0]); DOWN = np.array([.743,.6693]); LEFT = np.array([-.6693,.743])
EXIT_TOP,EXIT_LOW,EXIT_COUNT,EXIT_RUN,EXIT_AT = 25.25,22.62,16,.34,.45
EXIT_END = EXIT_AT+EXIT_COUNT*EXIT_RUN


def door(a,b):
    return EXIT+a*DOWN+b*LEFT


EXIT_AREA = Polygon([door(.40,-1.12),door(4.3,-1.12),door(EXIT_END+.05,-.98),door(EXIT_END+.05,1.12),door(.40,1.12)])
# 手水舎(B2089). 네 모서리의 가운데와 긴 쪽 방향
BASIN = np.array([290.65,209.26]); BASIN_U = np.array([.953,.303]); BASIN_V = np.array([-.303,.953])
# 마당 동쪽과 남쪽을 두르는 기와 담
EDGE = [LineString([(306.2,220.9),(306.3,220.),(306.5,218.5),(306.9,217.),(307.35,215.4),(307.85,213.9),(308.4,212.4),(308.3,210.5),(306.6,209.2),(305.3,208.7),(302.4,207.5),(298.5,206.3),(294.5,205.0),(291.4,204.1),(288.2,203.7)])]
BEDS = [LineString([(268.4,212.6),(272.2,211.6),(276.4,213.6),(281.5,215.8)]),LineString([(277.3,204.2),(277.2,208.6)]),LineString([(261.8,203.8),(266.4,200.4)]),
        LineString([(286.8,213.9),(288.3,214.0),(289.6,214.2)]),LineString([(304.4,215.6),(304.5,212.6),(304.2,209.9),(302.,208.6)]),LineString([(297.6,207.2),(293.4,205.9)])]
# 배전 석축 앞의 꽃밭
FLOWERS = Polygon([(293.9,219.4),(296.6,219.7),(300.2,221.1),(302.4,222.3),(301.8,226.3),(299.4,226.2),(293.6,223.7)])

# 手水舎 앞, 판석 길 안쪽의 수국 화단(N054). 정자로 드는 판석 길은 비운다.
WASH_BEDS = [Polygon([(286.5,214.5),(290.9,215.5),(290.75,213.3),(290.3,212.75),(288.6,212.5),(286.9,212.9)]),
             Polygon([(293.0,215.8),(297.3,216.3),(297.4,214.2),(295.6,213.0),(293.6,212.6),(292.7,213.2)])]


# 돌문 앞마당 동쪽. 풀 둔덕이던 자리를 앞마당 높이로 고른다(N066).
FRONT = Polygon([(275.2,193.4),(275.8,192.1),(276.9,191.9),(279.5,191.45),(281.6,192.6),(283.4,197.1),(282.6,198.3),(277.0,196.4),(274.8,196.0)])


# 돌문 앞마당의 모래흙(GateCourt.gd). 서쪽은 체육관 뒤 길의 여섯 단, 남쪽은 큰 돌계단에서 오른다.
FORE = Polygon([spot(-3.12,-1.0),spot(-3.12,-5.53),spot(5.45,-5.53),spot(5.6,-4.4),spot(9.2,-2.6),spot(9.4,.45),spot(2.05,.15),spot(2.05,-1.0)])
# 걸을 수 있는 자리. 동쪽 끝은 화단이다.
FORE_WALK = Polygon([spot(-3.2,-1.7),spot(-3.2,-5.6),spot(4.9,-5.6),spot(4.9,-.45),spot(2.9,-.45),spot(2.9,-1.7)])
FORE_EDGE = LineString([spot(-3.3,-3.55),spot(-3.3,-5.6),spot(-3.8,-5.75)])


def fore(b):
    """앞마당의 높이. 돌계단 머리에서 돌문 쪽으로 조금 오른다."""
    return np.interp(b,[-5.53,-1.75],[24.10,24.18])


def lower(name,pos):
    """돌문 앞을 고르고, 윗마당 턱 앞에서 둔덕처럼 부푼 마당은 턱 바로 앞 3m만 비탈로 남긴다."""
    if name in ('T_ground','T_terrace','R_informal','R_roji','W_ishizumi','W_kiso') and len(pos):
        # 헐린 집의 기초(W_kiso)는 모래 밑으로 묻는다.
        base = name=='W_kiso'
        hit = contains_xy(FRONT.buffer(.5) if base else FRONT,pos[:,0],-pos[:,2])&(pos[:,1]>23.1)&(pos[:,1]<25)
        if hit.any():
            pos = pos.copy()
            pos[hit,1] = np.minimum(pos[hit,1],np.interp(-pos[hit,2],[192.,194.5,198.],[23.18,23.42,23.55])-(.5 if base else 0))
    if name!='T_ground':
        return pos
    x,y = pos[:,0],-pos[:,2]
    near = (x>280.9)&(x<292.6)&(y>214)&(y<222.05)&(pos[:,1]>25)&(pos[:,1]<26.2)
    if near.any():
        pos = pos.copy()
        pos[near,1] = np.minimum(pos[near,1],np.interp(y[near],[218.8,220,221,222],[25.40,25.54,25.71,25.9]))
    return pos


def paving(z,mask,x0,y0,scale):
    left,low = 262,187
    iy,ix = np.indices((26*scale,24*scale)); iy += (low-y0)*scale; ix += (left-x0)*scale
    e = np.stack([ix/scale+x0,iy/scale+y0],-1)-GATE; a,b = e@A,e@B
    # 옛 앞마당과 그 둘레를 막고 새 높이로 깐다. 여섯 단이 닿는 서쪽 가운데만 틔운다.
    old = contains_xy(FORE.buffer(.45),e[...,0]+GATE[0],e[...,1]+GATE[1])&(b>-5.50)&~((a<-3.1)&(b>-3.15)&(b<-1.65))
    mask[iy[old],ix[old]] = True
    fresh = contains_xy(FORE_WALK,e[...,0]+GATE[0],e[...,1]+GATE[1])&(b>-5.53)
    z[iy[fresh],ix[fresh]] = fore(b[fresh]); mask[iy[fresh],ix[fresh]] = False
    side = contains_xy(FORE_EDGE.buffer(.25),e[...,0]+GATE[0],e[...,1]+GATE[1])
    mask[iy[side],ix[side]] = True
    # 안마당은 돌단 머리에서 가장 높고 바깥으로 고르게 낮아진다.
    hill = 25.36-.03*np.clip(b-7.3,0,None)-.055*np.clip(abs(a)-2.9,0,None)
    raised = (b>6.9)&(z[iy,ix]>np.where(b>7.3,24.,24.6))&(z[iy,ix]<hill)
    z[iy[raised],ix[raised]] = hill[raised]
    shut = (abs(a)<3.2)&(b>-.75)&(b<7.0)
    mask[iy[shut],ix[shut]] = True
    level = np.full(a.shape,np.nan)
    for lo,hi,h in TREADS:
        wide = 1.32 if -.75<=lo+1e-6 or hi<=1.0 and lo>-1.1 else 2.8
        if hi>1.0:
            wide = 2.15
        level[(b>=lo)&(b<hi)&(abs(a)<wide)] = h
    # 앞 디딤단은 돌문 기둥 바깥까지 넓다.
    level[(b>=-1.05)&(b<-.85)&(abs(a)<2.8)] = 24.54
    ok = np.isfinite(level)
    z[iy[ok],ix[ok]] = level[ok]; mask[iy[ok],ix[ok]] = False
    z,mask = exit_steps(z,mask,x0,y0,scale)


def exit_steps(z,mask,x0,y0,scale):
    left,low = 286,202
    iy,ix = np.indices((28*scale,23*scale)); iy += (low-y0)*scale; ix += (left-x0)*scale
    p = np.stack([ix/scale+x0,iy/scale+y0],-1)
    # 담과 手水舎의 물그릇, 기둥
    shut = np.zeros(ix.shape,bool)
    for line in EDGE:
        shut |= contains_xy(line.buffer(.36),p[...,0],p[...,1])
    q = p-BASIN; u,v = q@BASIN_U,q@BASIN_V
    shut |= (abs(u)<1.15)&(abs(v)<.72)
    shut |= (abs(abs(u)-1.62)<.24)&(abs(abs(v)-2.0)<.24)
    e = p-EXIT; a,b = e@DOWN,e@LEFT
    shut |= (a>-.2)&(a<EXIT_END)&(b<1.5)&(b>np.where(a<4.2,-1.5,-1.0))
    mask[iy[shut],ix[shut]] = True
    level = np.full(a.shape,np.nan)
    rise = (EXIT_TOP-EXIT_LOW)/EXIT_COUNT
    # 손잡이(GateStone.gd exit_rail)가 가운데 서 있어 그 양쪽으로 따로 오르내린다.
    lane = (((b>-.82)&(b<-.24))|((b>.28)&(b<.86)))&(a>-.3)&(a<EXIT_END+.25)
    level[lane] = EXIT_TOP-rise*np.clip(np.floor((a[lane]-EXIT_AT)/EXIT_RUN)+1,0,EXIT_COUNT)
    deck = (abs(u)<2.2)&(abs(v)<2.6)&~shut
    level[deck] = 25.50
    ok = np.isfinite(level)
    z[iy[ok],ix[ok]] = level[ok]; mask[iy[ok],ix[ok]] = False
    return z,mask


def wear(field,scale,origin):
    """숲길 자국(trails.py)에 마당을 더한다. 가장자리 60 cm에 걸쳐 흐려진다."""
    import shapely
    l,b,r,t = COURT.bounds
    x0,x1 = int((l-1-origin[0])*scale),int((r+1-origin[0])*scale); y0,y1 = int((b-1-origin[1])*scale),int((t+1-origin[1])*scale)
    y,x = np.mgrid[y0:y1,x0:x1]
    p = shapely.points(x/scale+origin[0],y/scale+origin[1])
    edge = shapely.distance(COURT.boundary,p)*np.where(shapely.contains(COURT,p),1,-1)
    wave = .22*np.sin(x/scale*2.3)+.18*np.sin(y/scale*3.1+x/scale)
    field[y0:y1,x0:x1] = np.maximum(field[y0:y1,x0:x1],np.clip((edge+.25+wave)/.62,0,1)*.93)
    for bed in WASH_BEDS:
        depth = shapely.distance(bed.boundary,p)*np.where(shapely.contains(bed,p),1,-1)
        field[y0:y1,x0:x1] *= 1-np.clip((depth+.05)/.3,0,1)


# 神輿庫 앞의 잔디 둔덕. 돌계단 옆으로 맨 풀밭만 보이던 자리다.
KNOLL = Polygon([(276.0,198.0),(277.6,196.6),(283.4,198.6),(283.4,201.6),(280.6,203.4),(277.4,203.2)])


def plants(path,source):
    rows = json.loads(path.read_text()); rng = np.random.default_rng(58)
    zone = AREA.buffer(.5).union(EXIT_AREA.buffer(.5)).union(Polygon([BASIN+u*BASIN_U+v*BASIN_V for u,v in [(-2.6,-3),(2.6,-3),(2.6,3),(-2.6,3)]]))
    inner = COURT.buffer(-.15)
    keep = [r for r in rows if not contains_xy(zone,r[1],-r[3]) and not (r[0] in ('sedge','bloom','ajisai','shrub') and contains_xy(inner,r[1],-r[3]))]
    print('[town12] 신사 아랫마당의 풀',len(rows)-len(keep),'포기 제거')
    # 길을 막던 감나무 두 그루는 꽃밭과 담 옆으로 옮겨 작게 심는다.
    for r in keep:
        for old,new,size in [((290.96,215.98),(296.3,221.9),.46),((301.05,216.96),(303.3,214.2),.62)]:
            if r[0]=='kaki' and abs(r[1]-old[0])<.1 and abs(-r[3]-old[1])<.1:
                r[1],r[3],r[4] = new[0],-new[1],size
        # 돌계단에서 올려다본 사진(N049)에는 이 자리에 큰 녹나무가 없고 키 작은 성긴 나무만 있다.
        if r[0]=='kusu' and abs(r[1]-298.506)<.1 and abs(r[3]+209.74)<.1:
            r[0],r[4] = 'kaki',.66
    for _ in range(150):
        x,y = rng.uniform([293.6,219.4],[302.4,226.3])
        if not contains_xy(FLOWERS,x,y) or np.hypot(x-298.19,y-223.92)<.9:
            continue
        kind = rng.choice(['sedge','fern','ajisai','shrub'],p=[.42,.34,.12,.12])
        keep.append([str(kind),*np.round([x,25.27,-y,rng.uniform(.3,.5) if kind=='shrub' else rng.uniform(.6,1.05),rng.uniform(-3,3)],3).tolist()])
    for line in BEDS:
        for t in np.arange(0,line.length,.34):
            x,y = np.array(line.interpolate(t).coords[0])+rng.normal(0,.28,2)
            kind = rng.choice(['shrub','ajisai','fern','sedge'],p=[.34,.16,.25,.25])
            keep.append([str(kind),*np.round([x,25.27 if x>287.5 else 25.18 if y>210 else 25.05,-y,rng.uniform(.45,.85) if kind=='shrub' else rng.uniform(.7,1.2),rng.uniform(-3,3)],3).tolist()])
    rng = np.random.default_rng(54)
    for bed in WASH_BEDS:
        l,b,r,t = bed.bounds; inner = bed.buffer(-.22); spots = []
        for _ in range(900):
            x,y = rng.uniform([l,b],[r,t])
            if len(spots)>=46 or not contains_xy(inner,x,y) or any(np.hypot(x-u,y-v)<.36 for u,v in spots):
                continue
            spots.append((x,y))
            # 가운데는 키 큰 수국과 떨기나무, 가장자리는 낮은 풀
            deep = bed.boundary.distance(Point(x,y))>.75
            kind = str(rng.choice(['ajisai','shrub','fern','sedge'],p=[.56,.24,.14,.06] if deep else [.34,0,.34,.32]))
            size = rng.uniform(.38,.56) if kind=='shrub' else rng.uniform(.95,1.35) if kind=='ajisai' else rng.uniform(.7,1.1)
            keep.append([kind,*np.round([x,25.25,-y,size,rng.uniform(-3,3)],3).tolist()])
    import shrine_fork
    level = shrine_fork.grounds(source,(272,288,192,208)); spots = []
    for _ in range(700):
        x,y = rng.uniform(KNOLL.bounds[:2],KNOLL.bounds[2:])
        if len(spots)>=64 or not contains_xy(KNOLL,x,y) or any(np.hypot(x-u,y-v)<.42 for u,v in spots):
            continue
        h = level(x,y)
        if h is None:
            continue
        spots.append((x,y))
        # 벽 쪽은 고사리와 떨기나무, 계단 쪽은 낮은 풀
        kind = str(rng.choice(['fern','ajisai','sedge'],p=[.45,.25,.30] if y>200.6 or x>281.5 else [.30,.06,.64]))
        keep.append([kind,*np.round([x,h-.03,-y,rng.uniform(.55,1.0),rng.uniform(-3,3)],3).tolist()])
    path.write_text(json.dumps(keep,separators=(',',':')))
