"""교정 굽이에서 감나무 사이를 지나 목욕탕으로 내려가는 레몬밭 샛길."""
import json
import numpy as np
from shapely import LineString, Point, Polygon, box, union_all, contains_xy

CENTER = 196.8
FOOT = 120.81
RUN = .35
LEVELS = [18.39,18.57,18.75,18.93,19.125,19.325]
CUT = (CENTER-.83,CENTER+.83,FOOT-.04,122.99)
WAY = [(191.83,151.18),(191.56,148.7),(190.53,146.15),(190.35,143.66),
       (191.31,140.84),(191.74,138.45),(191.38,135.85),(191.9,133.35),
       (193.43,130.98),(195.92,128.47),(196.8,126.47),(CENTER,123.04)]


def shoulder(pos):
    # 상단 배수로와 흙길 사이의 10 cm 턱을 낮은 경사로 잇는다.
    x,h,z = pos.T
    hit = (x>190.3)&(x<193.28)&(z<-149.8)&(z>-151.05)
    if not hit.any():
        return pos
    x,h,y = x[hit],h[hit],-z[hit]
    road = np.interp(x,[190.418,190.82,191.82,192.82,193.22],[21.996,21.919,21.729,21.529,21.457])
    weight = np.clip((1.46-abs(x-191.82))/.6,0,1)*np.clip((y-149.8)/1.03,0,1)
    moved = pos.copy()
    moved[hit,1] += np.maximum(road-h-.005,0)*weight
    return moved


def steps(slab):
    for i,z in enumerate(LEVELS):
        y = FOOT+i*RUN
        end = y+RUN if i<5 else 123.16
        yield slab([CENTER,0,0],[0,0,-1],-.84,.84,y-.017,end,z,z-17.81)
    # 양쪽 흙을 받치는 날개벽. 차도 쪽 사선 때문에 첫 단의 양 끝에서 시작한다.
    for sign in [-1,1]:
        x = CENTER+sign*.82
        yield slab([x,0,0],[0,0,-1],-.094,.094,FOOT-.006,123.22,19.43,1.64)


def details():
    lips = []
    for i,z in enumerate(LEVELS):
        y = FOOT+i*RUN
        lips.append([CENTER-.71,y,z,CENTER+.71,y,z,0,1])
    rails = []
    for s in [-1,1]:
        x = CENTER+s*.675
        rails.append([[x,FOOT+.05,18.39],[x,FOOT+RUN*2.5,18.84],
                      [x,FOOT+RUN*5,19.325],[x,123.12,19.325]])
    # 계단 양옆의 감나무 단을 따라 돌아가는 짧은 난간.
    for i,end in enumerate([192.5,200.1]):
        x = CENTER+(-.83 if i==0 else .83)
        rails.append([[round(u,3),round(121.28+(u-196.8)*.155,3),round(19.29-(u-196.8)*.031,3)]
                      for u in np.linspace(x,end,4)])
    return dict(lane='bath_path',rails=rails[2:],wall_rails=rails[:2],lips=lips,trunks=[])


def plant(source,world,folder,scatter):
    from ground import draw,X0,Y0,W,H,SCALE,VOID
    records = json.loads((folder/'hill.json').read_text())
    record = next(a for a in records if a['lane']=='bath_path')
    plants = json.loads((folder/'trees.json').read_text())
    plants = [a for a in plants if not (abs(a[1]-CENTER)<1.19 and 120.3<-a[3]<123.5 and a[0] in ('sedge','ajisai'))]
    p,t = next((p,t) for k,_,p,_,_,t in source if k=='T_ground')
    x,_,z = p[t].mean(1).T
    tri = t[(x>174)&(x<229)&(z<-118)&(z>-164)]
    ground = np.full((H,W),VOID,'f')
    draw(ground,p,tri,1.2)
    rng = np.random.default_rng(2376)
    # 두 감나무와 목욕탕 굴뚝 사이에 시선이 통하도록 길 중앙은 비운다.
    rows = [(183.4,145.7),(186.55,146.36),(188,149.03),(193.92,147.03),
            (182.86,141.93),(184.17,138.85),(187.45,138.33),(189.,135.63),
            (195.05,135.87),(198.11,136.54),(188.5,132.53),(196.92,132.52),
            (191.3,129.27),(193.,126.43),(199.4,127.63),(200.,131.32)]
    route = LineString(WAY)
    homes = union_all([Polygon(a['poly']).buffer(0) for a in world['houses']])
    avoid = homes.buffer(1.45).union(route.buffer(1.72))
    trunks = [(a,-b) for kind,a,_,b,_,_ in plants if kind in ('kusu','kaki','sakura')]
    for a,b in rows:
        h = ground[round((b-Y0)*SCALE),round((a-X0)*SCALE)]
        if h==VOID or avoid.intersects(Point(a,b)):
            continue
        if min(np.hypot(a-u,b-v) for u,v in trunks)<2.57:
            continue
        plants.append(['lemon',a,round(float(h)-.046,3),-b,round(rng.uniform(.95,1.28),3),round(rng.uniform(-3,3),3)])
        trunks.append((a,b))
        record['trunks'].append([a,b])
    print('[town12] 목욕탕 샛길 레몬나무',len(record['trunks']),'그루')
    # 배수로와 교정 울타리 아래의 비탈, 감나무 뒤 언덕. 도로와 입구는 비운다.
    clear = homes.buffer(.4).union(route.buffer(.78)).union(box(195.2,120,198.5,123.6))
    clear = clear.union(union_all([LineString(np.asarray(a['pts'])[:,:2]).buffer(a['w']*.5+.22)
                                   for a in world['roads'] if len(a['pts'])>1]))
    area = union_all([Polygon([(176,134),(183,130),(190,126),(192,130),(187,137),
                               (183,144),(191,148),(194,147),(194,152),(176,150)]),
                      Polygon([(185,154),(201,153),(212,146),(218,146),(216,158),(205,158),(191,157)]),
                      route.buffer(1.51)])
    q = p[tri]
    centers = q.mean(1)
    scatter(q[contains_xy(area,centers[:,0],-centers[:,2])],clear,rng,plants,'목욕탕·학교 비탈',.016)
    # 과자점 아래 급커브는 도로보다 낮은 어깨에서 바로 솟는 급경사다.
    # 기존 풀밭과 겹치지 않게 나누고, 수목은 걷는 길 밖 사면에만 심는다.
    bend = Polygon([(215,157),(217,148),(221,136),(225,138),(221,152),
                    (219,159),(213,160),(207,158)]).difference(area)
    bank = q[contains_xy(bend,centers[:,0],-centers[:,2])]
    scatter(bank,clear,np.random.default_rng(15355),plants,'과자점 아래 굽이',.064)
    junction = Polygon([(209,126),(217,126),(222,127),(231,125),(237,129),
                        (237,133),(226,137),(222,142),(215,140)]).difference(bend.union(area))
    local = t[(x>206)&(x<240)&(z<-123)&(z>-145)]
    center = p[local].mean(1)
    verge = local[contains_xy(junction,center[:,0],-center[:,2])]
    paths = union_all([LineString(np.asarray(a['pts'])[:,:2]).buffer(a['w_med']*.5+.26)
                       for a in world['lanes'] if len(a['pts'])>1])
    paths = paths.union(LineString(EDGE[:,:2]).buffer(.52))
    scatter(p[verge],clear.union(paths),np.random.default_rng(13411),plants,'목욕탕 아래 삼거리',.084)
    draw(ground,p,tri,4.0)
    for kind,a,b,size,yaw in [('kusu',215,159,.78,.46),('kaki',218,153,.79,1.7),
                              ('kusu',220,147,.7,2.5),('kaki',222,141,.67,-1.3)]:
        h = ground[round((b-Y0)*SCALE),round((a-X0)*SCALE)]
        if h!=VOID and not clear.intersects(Point(a,b)):
            plants.append([kind,a,round(float(h)-.21,3),-b,size,yaw])
    # N148 교정 아래 주차면. 나무를 먼저 배치한 뒤 빼서 다른 구간의 난수 순서를 유지한다.
    def parking(x, z):
        return -147.1 < z < -134 and 178.35 + .34 * (146.7 + z) < x < 188.75

    plants = [row for row in plants if not parking(row[1], row[3])]
    record['trunks'] = [[a,b] for a,b in record['trunks'] if not parking(a,-b)]
    (folder/'trees.json').write_text(json.dumps(plants,separators=(',',':')))
    (folder/'hill.json').write_text(json.dumps(records,separators=(',',':')))


def junction_bank(p,n,t):
    """삼거리 양쪽의 온전한 1m 흙 격자만 완화한다. 잘린 도로·옹벽 경계는 고정한다."""
    x,h,z = p.T
    near = (x>208)&(x<239)&(z<-124)&(z>-144)
    faces = t[near[t].all(1)]
    faces = faces[(n[faces,1]>0).all(1)]
    # 같은 자리에 갈라져 기록된 정점을 모으고, 네 방향 이웃이 전부 있는 내부만 찾는다.
    groups = {}
    for i in np.unique(faces):
        a,b = round(x[i]),round(z[i])
        if abs(a-x[i])+abs(b-z[i])<.0001:
            groups.setdefault((a,b),[]).append(i)
    grid = {k:v for k,v in groups.items() if np.ptp(h[v])<.001}
    result,normal = p.copy(),n.copy()
    for (a,b),ids in grid.items():
        adj = [grid.get((a+u,b+v)) for u,v in [(1,0),(-1,0),(0,1),(0,-1)]]
        if not all(adj) or not 211<=a<=235 or not -141<=b<=-127:
            continue
        left,right,north,south = [h[g[0]] for g in adj]
        target = (left+right+north+south)*.25
        change = np.clip((target-h[ids[0]])*.61,-.29,.18)
        result[ids,1] += change
        slope = np.array([right-left,2,south-north])
        normal[ids] = slope/np.linalg.norm(slope)
    return result,normal


# 반사경 쪽 마지막 연석에서 기존 석축까지. 포장 바깥 변 x,y,노면 높이,돌담 높이.
EDGE = np.array([(220.44,140.19,15.24,.24),(220.86,139.28,14.86,.62),
                 (221.28,138.37,14.50,.91),(221.70,137.46,14.18,1.08),
                 (222.12,136.55,13.90,1.16),(222.54,135.64,13.68,1.18),
                 (222.94,135.08,13.51,1.19),(223.66,134.47,13.40,1.21),
                 (224.32,133.67,13.27,1.22),(224.98,132.88,13.12,1.25),
                 (225.43,132.30,12.98,1.29),(226.015,131.83,12.83,1.26),
                 (226.80,131.32,12.68,1.23),(227.42,130.98,12.52,1.14),
                 (227.94,130.88,12.45,1.14),(228.30,130.788,12.382,1.23),
                 (229.15,130.515,12.239,1.30),(230.,130.242,12.085,1.40),
                 (230.90,129.96,11.919,1.62),(231.40,129.83,11.83,1.65),
                 (231.87,129.70,11.75,1.59),(232.855,129.485,11.56,1.30),
                 (233.69,129.365,11.44,.99),(234.615,129.235,11.26,.78),
                 (235.14,129.17,11.19,.68)])


def junction_wall():
    from thresholds import slab
    base = EDGE[:,[0,2,1]]*[1,1,-1]
    step = np.diff(base,axis=0)
    length = np.linalg.norm(step[:,::2],axis=1)
    distance = np.r_[0,np.cumsum(length)]
    side = np.cross([0,1,0],step)/length[:,None]
    # 돌·갓·배수판의 가로 단면을 공유한다. 각도에 따라 바깥 모서리만 벌린다.
    join = (side[:-1]+side[1:])/(1+(side[:-1]*side[1:]).sum(1)[:,None])
    axis = np.vstack([side[0],join,side[-1]])
    for i,d in enumerate(length):
        for kind,left,right,top,depth in [
                ('W_ishizumi',-.033,.47,-.055,1.94),
                ('W_kiso',-.06,.49,.022,.093),
                ('Drain',-.438,-.052,.036,.23)]:
            # 아래쪽 기존 돌담은 그대로 두고 갓과 배수판만 연결한다.
            if kind=='W_ishizumi' and EDGE[i,0]>=227.94:
                continue
            _,rgb,v,_,uv,t = slab([0,0,0],[0,0,1],left,right,0,d,top,depth)
            x,y,z = v.T
            f = z[:,None]/d
            vertices = base[i]+step[i]*f + x[:,None]*((1-f)*axis[i]+f*axis[i+1])
            vertices[:,1] += y
            if kind=='Drain':
                # 교차로 부채꼴 포장은 바깥쪽 선형 보간보다 6 cm 높다.
                vertices[:,1] += np.interp(vertices[:,0],[222.3,222.94,223.66],[0,.049,0])
            if kind=='Drain':
                uv = np.column_stack([x+.245,z+distance[i]])
            else:
                vertices[:,1] += (1-f[:,0])*EDGE[i,3]+f[:,0]*EDGE[i+1,3]
            a,b,c = vertices[t].transpose(1,0,2)
            normals = np.cross(b-a,c-a)
            normals /= np.linalg.norm(normals,axis=1,keepdims=True)
            yield kind,rgb,vertices.astype('f'),normals.repeat(3,axis=0).astype('f'),uv,t


# 목욕탕 쪽 석축이 교정 방향으로 꺾이는 도로 경계. 가로 위치만 잡고 실제 높이는 메시에서 얻는다.
BATH_EDGE = np.array([[200.,121.64],[210.29,127.24],[218.91,133.86],[219.19,134.32],
                      [219.35,134.87],[219.38,135.24],[219.17,135.87],[217.79,138.96]])


def bath_drain(road):
    from descent import project
    x,_,z = road.mean(1).T
    local = road[(x>196)&(x<224)&(z<-117)&(z>-144)].astype(float)
    edge = LineString(BATH_EDGE)
    # 도로 안쪽으로 물린 뒤 굽이 바깥쪽도 같은 누적 거리를 쓴다.
    line = np.asarray(edge.offset_curve(-.27,join_style='mitre').coords)
    return project(local,line,.196)


def bath_cap(source):
    from shapely import points, distance, line_locate_point
    from scipy.ndimage import gaussian_filter1d
    p = next(p for k,_,p,_,_,_ in source if k=='W_ishizumi')
    x,y,z = p.T
    xyh = np.unique(p[(x>199)&(x<220)&(z<-121)&(z>-140)][:,[0,2,1]]*[1,-1,1],axis=0)
    edge = LineString(BATH_EDGE)
    on_wall = xyh[distance(points(xyh[:,:2]),edge)<.108]
    # 같은 수직선에서 가장 높은 정점만 남겨 흙과 벽의 이음새를 덮는다.
    station = line_locate_point(edge,points(on_wall[:,:2]))
    chain = np.unique(station)
    height = np.full(len(chain),-np.inf)
    np.maximum.at(height,np.searchsorted(chain,station),on_wall[:,2])
    if np.diff(chain).max()>.65:
        raise ValueError("목욕탕 돌담의 윗변이 이어지지 않습니다")
    path = np.unique(np.r_[np.linspace(0,edge.length,98),np.r_[0,np.linalg.norm(np.diff(BATH_EDGE,axis=0),axis=1).cumsum()]])
    path = path[np.r_[np.diff(path)>.03,True]]
    h = np.interp(path,chain,height)
    # 윗집 앞은 평평하게, 사면 아래는 1 m 단위로 잔 굴곡만 정리한다.
    h = np.maximum(h+.065,gaussian_filter1d(h,1.7)+.104)
    h[path<8.97] = 19.365
    line = np.array([edge.interpolate(u).coords[0] for u in path])
    axis = np.diff(line,axis=0)
    n = axis[:,::-1]*[-1,1]/np.linalg.norm(axis,axis=1)[:,None]
    miter = (n[:-1]+n[1:])/(1+(n[:-1]*n[1:]).sum(1)[:,None])
    side = np.vstack([n[0],miter,n[-1]])
    # 차도 쪽으로 55 mm 돌출. 윗면 양쪽 모서리는 깎고 안쪽은 사면 속으로 내린다.
    profile = [(-.055,-.175),(-.055,-.014),(-.041,0),(.239,0),(.253,-.014),(.253,-.22)]
    cols = []
    for width,dy in profile:
        a,b = (line+side*width).T
        level = h+dy
        if dy<-.15:
            # 수평으로 맞춘 윗밭의 갓돌도 벽 윗변이 패인 곳까지 묻는다.
            level = np.minimum(level,np.interp(path,chain,height)-.063)
        cols.append(np.column_stack([a,level,-b]))
    grid = np.stack(cols,axis=1)
    m = len(profile)
    ids = np.arange(len(line)-1)[:,None]*m+np.arange(m-1)
    faces = (ids[:,:,None]+[0,m,m+1,0,m+1,1]).reshape(-1,3)
    faces = np.vstack([faces,[[0,1,2],[0,2,3],[0,3,4],[0,4,5]],
                       len(line)*m-1-np.array([[0,1,2],[0,2,3],[0,3,4],[0,4,5]])])
    q = grid.reshape(-1,3)[faces]
    normals = np.cross(q[:,1]-q[:,0],q[:,2]-q[:,0])
    normals /= np.linalg.norm(normals,axis=1,keepdims=True)
    vertices = q.reshape(-1,3).astype('f')
    return 'W_kiso',[.56,.54,.49],vertices,normals.repeat(3,axis=0).astype('f'),np.full((len(vertices),2),-128.,'f'),np.arange(len(vertices)).reshape(-1,3)
