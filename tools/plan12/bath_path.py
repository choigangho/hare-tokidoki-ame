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
    draw(ground,p,tri,4.0)
    for kind,a,b,size,yaw in [('kusu',215,159,.78,.46),('kaki',218,153,.79,1.7),
                              ('kusu',220,147,.7,2.5),('kaki',222,141,.67,-1.3)]:
        h = ground[round((b-Y0)*SCALE),round((a-X0)*SCALE)]
        if h!=VOID and not clear.intersects(Point(a,b)):
            plants.append([kind,a,round(float(h)-.21,3),-b,size,yaw])
    (folder/'trees.json').write_text(json.dumps(plants,separators=(',',':')))
    (folder/'hill.json').write_text(json.dumps(records,separators=(',',':')))
