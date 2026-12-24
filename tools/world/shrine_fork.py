"""신사 위 갈림길과 그 서쪽 고개(ShrineFork.gd · PassClimb.gd). N012·N010·N017.
고개의 스물네 단을 사진의 홈 판 비탈길로 바꾸고, 길을 가리던 네 집을 낮은 집으로 다시 지을 자리를 비운다."""
import json
import numpy as np
from shapely import LineString,Point,Polygon,contains_xy,union_all

# 길의 북쪽 끝, 남쪽 끝, 높이. 서쪽 LN148에서 동쪽 갈림길까지
WAY = [((241.4,260.45),(241.4,258.25),33.22),((244.5,261.0),(244.5,258.6),33.35),((250.,262.1),(250.,259.75),34.95),
       ((256.,263.1),(256.,261.05),36.75),((260.6,263.95),(261.,262.15),38.02),((264.5,264.45),(264.5,262.25),38.40),
       ((268.2,263.25),(267.6,261.2),37.95),((271.,262.15),(271.,259.75),37.32),((273.4,263.4),(275.,261.3),37.10),
       ((275.2,265.6),(277.9,264.),36.98),((276.9,267.5),(280.,265.7),36.86),((278.8,269.3),(282.4,266.8),36.66),
       ((280.8,270.3),(283.3,267.1),36.60),((282.55,269.9),(284.35,267.2),36.58)]
LANE = union_all([Polygon([a[0],a[1],b[1],b[0]]) for a,b in zip(WAY,WAY[1:])])
AREA = LANE.buffer(.12)
# 고개 북쪽의 큰 석축, 남쪽의 골함석 담, 갈림길의 블록 옹벽
STONES = [(243.95,265.2),(243.9,261.1),(247.2,261.7),(250.,262.25),(253.,262.85),(255.95,263.35)]
FENCE = [(241.2,258.05),(244.5,258.4),(250.,259.55),(256.,260.85),(261.,261.95),(264.5,262.05),(267.5,261.),(271.,259.5),(275.1,261.05),(278.05,263.8),(280.1,265.5),(282.1,266.55)]
BLOCKS = [(282.25,271.0),(280.7,270.55),(278.65,269.5),(276.7,267.6),(275.,265.7),(273.2,263.6),(271.,262.4),(268.3,263.5),(267.05,263.95),(266.9,265.6)]
# 학교 뒤 찻길이 고개로 꺾이는 모퉁이. 비탈 앞에 비던 바닥과, 길 끝을 막는 턱과 난간
CORNER = Polygon([(239.9,257.7),(239.9,259.3),(241.4,259.3),(241.4,258.05)])
CURB = [(241.25,258.05),(239.9,257.72),(238.3,257.55),(237.5,257.74)]
# 난간 아래로 떠 있던 옛집 현관길. 바다 쪽 비탈로 되돌린다.
DOORWAY = Polygon([(289.3,259.3),(293.7,259.3),(293.7,262.0),(292.9,262.5),(289.3,262.9)])
# 그 비탈의 윗줄과 아랫줄. ShrineFork.gd의 lower_bank와 같다.
SLOPE_HIGH = [(286.6,265.2,34.2),(288.4,264.35,33.35),(289.85,263.75,33.0),(291.5,262.85,32.1),(293.2,261.95,31.5)]
SLOPE_LOW = [(286.7,262.2,30.8),(288.2,260.5,30.0),(289.7,258.5,29.0),(291.4,258.6,28.7),(293.4,259.2,28.8)]
# 옹벽 뒤. 옛 돌담과 흙을 걷고 새로 채운다.
BANK = Polygon([*BLOCKS,(276.5,270.7),(281.3,274.3),(282.2,272.6)])
HOUSES = {'B2073':[(252.1,255.),(239.2,252.),(238.1,256.9),(250.9,259.9)],
          'B2080':[(277.5,279.4),(282.1,272.4),(277.8,269.2),(276.6,270.8),(268.,264.4),(266.9,265.8),(267.8,266.5),(261.9,274.2),(268.9,279.3),(269.4,278.8),(275.6,283.4)],
          'B2081':[(287.6,258.9),(277.1,251.),(274.8,254.1),(275.4,254.7),(272.8,258.2),(283.2,265.7)],
          'B2082':[(302.9,280.9),(291.9,272.2),(290.6,273.5),(288.3,271.5),(284.2,276.5),(297.2,287.6)]}
# 앞뜰의 큰 상록수와 석축 위 정원의 나무. 바닥 높이는 새로 채운 흙이다.
TREES = [('kusu',291.8,34.7,272.6,.60),('kaki',247.6,36.9,263.35,.42),('kaki',254.4,38.2,264.75,.45)]
# 갈림길에서 바다를 가리던 두 그루
# 갈림길 바로 아래에 새로 쌓은 둔덕의 대나무
MOUND = [(280.7,263.3),(279.3,261.9),(281.5,261.6),(277.8,261.0),(280.0,259.9),(276.3,259.4),(278.3,258.4),(274.6,258.0),(276.2,257.0)]
SEA_TREES = Polygon([(288.5,251.8),(291.5,251.8),(294.8,255.),(294.,257.6),(291.8,257.2)])
# 갈림길 돌계단 동쪽의 블록담(ShrineFork.gd의 STEP_LINE)
STEPS = [(284.52,272.9),(284.6,270.6),(286.2,268.75),(288.0,267.5),(290.0,266.95),(292.8,265.05)]
STUB = Polygon([(280.4,270.2),(281.6,270.2),(281.6,270.95),(280.4,270.95)])
SITES = union_all([Polygon(p).buffer(1.35) for p in HOUSES.values()])


def raze(parts):
    """네 집의 옛 몸체. 창과 설비를 다시 짜기 전에 통째로 걷는다."""
    for i,(k,rgb,p,n,uv,t) in enumerate(parts):
        if not len(t) or not k.startswith(('H_','B_')):
            continue
        q = p[t]
        gone = contains_xy(SITES,q[...,0],-q[...,2]).all(1)
        if gone.any():
            parts[i] = k,rgb,p,n,uv,t[~gone]


def spans():
    for a,b in zip(WAY,WAY[1:]):
        yield (np.add(*a[:2])/2,a[2]),(np.add(*b[:2])/2,b[2])


def height(x,y):
    """가운데 선에 가장 가까운 자리의 높이"""
    best = np.full(x.shape,np.inf); level = np.zeros(x.shape)
    for (a,h),(b,k) in spans():
        d = b-a; t = np.clip(((x-a[0])*d[0]+(y-a[1])*d[1])/(d@d),0,1)
        far = np.hypot(x-a[0]-t*d[0],y-a[1]-t*d[1]); near = far<best
        best[near] = far[near]; level[near] = (h+t*(k-h))[near]
    return level


def paving(z,mask,x0,y0,scale):
    import four_steps
    left,low = 236,250
    iy,ix = np.indices((26*scale,59*scale)); iy += (low-y0)*scale; ix += (left-x0)*scale
    x,y = ix/scale+x0,iy/scale+y0
    turn = contains_xy(CORNER,x,y)
    z[iy[turn],ix[turn]] = 33.21; mask[iy[turn],ix[turn]] = False
    lane = contains_xy(AREA,x,y)
    z[iy[lane],ix[lane]] = height(x[lane],y[lane]); mask[iy[lane],ix[lane]] = False
    shut = np.zeros(x.shape,bool)
    for line,r in [(STONES,.22),(FENCE,.16),(BLOCKS,.24),(CURB,.16)]:
        shut |= contains_xy(LineString(line).buffer(r,cap_style='flat'),x,y)
    shut |= contains_xy(doorway(),x,y)
    mask[iy[shut],ix[shut]] = True


def walk():
    """검사와 보행 기록에 쓰는 가운데 선"""
    line = LineString([(238.65,259.42),*[tuple(a) for (a,_),_ in spans()][1:],(283.1,268.45)])
    return [list(line.interpolate(t).coords[0]) for t in np.linspace(0,line.length,98)]


def grounds(source,box=(236,306,240,292)):
    """땅의 삼각형에서 높이를 읽는다."""
    p,t = next((p,t) for k,_,p,_,_,t in source if k=='T_ground')
    q = p[t]; q = q[((q[...,0].max(1)>box[0])&(q[...,0].min(1)<box[1])&(q[...,2].max(1)>-box[3])&(q[...,2].min(1)<-box[2]))]
    a,b,c = q[:,0],q[:,1],q[:,2]; v,w = b-a,c-a; det = v[:,0]*w[:,2]-v[:,2]*w[:,0]
    flat = abs(det)>1e-6; a,v,w,det = a[flat],v[flat],w[flat],det[flat]

    def level(x,y):
        d = np.array([x,-y])-a[:,[0,2]]
        s = (d[:,0]*w[:,2]-d[:,1]*w[:,0])/det; r = (v[:,0]*d[:,1]-v[:,2]*d[:,0])/det
        on = (s>=-1e-4)&(r>=-1e-4)&(s+r<=1.0002)
        return float((a[on,1]+s[on]*v[on,1]+r[on]*w[on,1]).max()) if on.any() else None
    return level


def zone():
    terrace = Polygon([*STONES,(255.95,264.6),(250.,265.1),(245.,265.6)])
    garden = Polygon([(284.15,269.2),(284.3,268.9),(288.,267.6),(292.5,265.6),(293.,268.),(288.6,271.2),(284.3,276.)])
    corner = Polygon([(238.8,260.3),(244.2,261.1),(243.95,264.5),(238.6,263.6)])
    return union_all([AREA.buffer(.35),terrace.buffer(.35),BANK.buffer(.3),SITES.buffer(-.6),garden,corner,GROVE,LineString(FENCE).buffer(.4)])


def clear(rows):
    """길과 담, 새 집터에 걸린 옛 풀을 뺀다."""
    where = zone()
    return [r for r in rows if r[0]=='kusu' and contains_xy(GROVE,r[1],-r[3]) or not contains_xy(where,r[1],-r[3])]


def doorway():
    """돌계단을 뺀 옛 현관길 자리"""
    import four_steps
    return DOORWAY.difference(four_steps.zone().buffer(.05))


def walls(name,pos,tri):
    """헐린 집터를 두르던 옛 옹벽. 돌계단 두 줄을 받치는 돌은 남긴다."""
    if not name.startswith(('W_','R_','T_terrace','T_ground')) or not len(tri):
        return tri
    if name in ('T_ground','R_conc_stair'):
        # 블록 옹벽 앞에 기둥처럼 남은 흙과 디딤돌
        m = pos[tri].mean(1)
        tri = tri[~(contains_xy(STUB,m[:,0],-m[:,2])&(m[:,1]>(37.6 if name=='T_ground' else 36.4)))]
        if name=='T_ground':
            return tri
        # 현관길의 단은 이 자료에 들어 있어 여기서 함께 걷는다.
        m = pos[tri].mean(1)
        return tri[~contains_xy(doorway(),m[:,0],-m[:,2])]
    import four_steps,shrine_rise
    stairs = four_steps.zone().union(shrine_rise.zone()).buffer(.25)
    # 남쪽 담 밑의 옛 턱과 디딤돌
    strip = LineString(FENCE).buffer(1.15).union(LineString([FENCE[-1],(284.4,266.3)]).buffer(.8)).difference(LANE.buffer(-.1))
    old = Polygon() if name.startswith('R_') else BANK.buffer(.6) if name=='T_terrace' else SITES.union(BANK.buffer(.6))
    old = old.union(strip)
    if name.startswith('R_') or name=='W_ishizumi':
        # 현관길을 받치던 막돌담도 비탈 위에 홀로 서지 않게 같이 걷는다.
        old = old.union(DOORWAY)
    old = old.difference(stairs)
    # 돌계단 동쪽의 블록담 앞뒤에 삐져나온 옛 담
    if not name.startswith('R_'):
        old = old.union(LineString(STEPS).buffer(.75,cap_style='flat').difference(four_steps.zone().union(shrine_rise.zone()).buffer(.05)))
    m = pos[tri].mean(1)
    return tri[~contains_xy(old,m[:,0],-m[:,2])]


# 남쪽 담 너머의 대숲. 길과 낮은 기와집 사이의 비탈이다.
GROVE = Polygon([(255.,258.6),(262.,260.4),(267.,259.4),(271.3,257.6),(275.2,258.6),(278.8,261.8),(280.4,262.6),(279.6,260.2),(273.6,253.6),(268.,249.8),(258.,250.4),(253.4,254.6)])


def plants(path,source):
    level = grounds(source)
    rows = json.loads(path.read_text()); rng = np.random.default_rng(1217)
    keep = [r for r in clear(rows) if r[0]!='kusu' or not contains_xy(SEA_TREES,r[1],-r[3])]
    print('[town12] 신사 위 갈림길의 풀',len(rows)-len(keep),'포기 제거')

    def put(kind,x,y,h,size):
        keep.append([kind,*np.round([x,h,-y,size,rng.uniform(-3,3)],3).tolist()])
    # 석축 밑과 담 밑에 난 풀
    for line,off,step in [(STONES[1:],-.42,.45),(BLOCKS[1:],-.42,.7),(FENCE[8:],.45,.5)]:
        way = LineString(line).parallel_offset(abs(off),'right' if off<0 else 'left')
        for t in np.arange(.4,way.length-.3,step):
            if rng.random()<.45:
                continue
            x,y = np.array(way.interpolate(t).coords[0])+rng.normal(0,.05,2)
            if AREA.contains(LineString([(x,y),(x,y+.01)])):
                put(str(rng.choice(['sedge','fern'])),x,y,float(height(np.array([x]),np.array([y]))[0])-.03,rng.uniform(.22,.45))
    spots = []
    x0,y0,x1,y1 = GROVE.bounds
    while len(spots)<46:
        q = rng.uniform((x0,y0),(x1,y1))
        if contains_xy(GROVE,*q) and all(np.hypot(*(q-r))>1.45 for r in spots):
            spots.append(q)
    for x,y in spots:
        h = level(x,y)
        if h is not None:
            put('bamboo',x,y,h-.05,rng.uniform(1.,1.4))
    # 현관길을 걷은 비탈의 고사리와 풀
    high,low = np.array(SLOPE_HIGH),np.array(SLOPE_LOW)
    for _ in range(46):
        i,u,v = rng.integers(4),rng.random(),rng.uniform(.08,.92)
        x,y,h = (high[i]*(1-u)+high[i+1]*u)*(1-v)+(low[i]*(1-u)+low[i+1]*u)*v
        put(str(rng.choice(['sedge','fern','fern'])),x,y,h-.05,rng.uniform(.35,.7))
    for x,y in MOUND:
        put('bamboo',x,y,36.2-1.03*LineString(FENCE).distance(Point(x,y)),rng.uniform(.95,1.2))
    for kind,x,h,y,size in TREES:
        put(kind,x,y,h,size)
    path.write_text(json.dumps(keep,separators=(',',':')))
