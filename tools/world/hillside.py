"""체육관 아래 B2482. 경사로를 따라 두 칸의 바닥 높이가 다르다."""
import json
import numpy as np
from entries import solids, sprout
from shapely import contains_xy
from shapely.geometry import Polygon, box, LineString
from shapely.ops import unary_union


def check_walls(parts):
    # glb에 실제로 기록한 수직면의 위·아래 끝이 다음 벽과 짝이 되는지 검사한다.
    from collections import Counter
    total = 0
    for name,_,p,_,_,tri in parts:
        if not name.startswith('H_wall') and name!='B_rc':
            continue
        q = p[tri.reshape(-1,6)]
        walls = q[(q[:,2,1]-q[:,0,1]>2.5)&(abs(q[:,5,1]-q[:,2,1])<.001)]
        balance = Counter()
        for a,b,c,_,_,d in np.rint(walls*1000).astype(int):
            balance.update((tuple(a),tuple(c)))
            balance.subtract((tuple(b),tuple(d)))
        gaps = [p for p,v in balance.items() if v]
        if gaps:
            raise ValueError(f"{name} 외벽 연결 끊김 {len(gaps)}곳 {gaps[:2]} — 주택 원본부터 다시 생성 필요")
        total += len(walls)
    print('[town12] 층별 외벽 수직 이음 검사',total,'면')


def check_glazing(parts):
    """주택·가게의 큰 유리 중심 뒤에 같은 높이의 벽이 있는지 본다. 낮은 발코니 난간은 제외한다."""
    from shapely import STRtree, linestrings, points
    walls, centers = [], []
    for name,_,p,_,_,tri in parts:
        if name.startswith(('H_wall','H_sf_tile')) or name=='B_rc':
            q = p[tri]
            # 수평 밑변과 반대편 꼭짓점에서 수직 마감의 높이 범위를 구한다.
            walls.append(q[(abs(q[:,0,1]-q[:,1,1])<.002)&(abs(q[:,2,1]-q[:,0,1])>.4)])
        elif name in ('H_glass','H_glass_frost'):
            q = p[tri.reshape(-1,6)]
            large = (np.ptp(q[:,:,1],axis=1)>1)&(np.linalg.norm(q[:,1]-q[:,0],axis=1)>.2)
            centers.append(q[large].mean(1))
    wall = np.concatenate(walls)
    glass = np.concatenate(centers)
    index = STRtree(linestrings(wall[:,:2,::2]))
    i,j = index.query(points(glass[:,::2]),predicate='dwithin',distance=.15)
    supported = np.zeros(len(glass),dtype=bool)
    same = (wall[j,:,1].min(1)<=glass[i,1])&(glass[i,1]<=wall[j,:,1].max(1))
    supported[i[same]] = True
    if not supported.all():
        raise ValueError(f"외벽과 15 cm 넘게 떨어진 유리 중심 {(~supported).sum()}곳 {glass[~supported][:3]}")
    print('[town12] 큰 유리 중심과 마감벽 간격 검사',len(glass),'면')


def frontage(groups,path):
    lots = {h['id']:h for h in json.loads((path.parent/'data/pads.json').read_text())['houses']}
    lot = lots['B2482']
    look = next(h for h in json.loads((path.parent/'data/house_look.json').read_text())['houses'] if h['id']=='B2482')
    wood = (.237,.114,.055)
    dark = (.081,.041,.026)
    bronze = (.105,.128,.117)
    clay = (.418,.196,.099)
    stone = (.304,.295,.272)
    fabric = (.063,.129,.196)
    up = np.array([0.,1.,0.])
    rng = np.random.default_rng(2482)
    upper = look['pieces'][0]['poly']
    # 위층은 처마 아래로 물러나 있으므로 1층 대지 변과 별개의 좌표계를 쓴다.
    outline = lot['poly']
    edges = [(outline[4],outline[3]),(upper[3],upper[2]),(upper[1],upper[0]),(outline[5],outline[4])]
    shop = lots['B2242']['poly']
    edges.append((shop[2],shop[1]))
    for side,(a,b) in enumerate(edges):
        if side<4:
            # B2482의 네 면은 TilePath.gd와 AlleyRow.gd가 새로 꾸민다.
            continue
        origin = np.array([a[0],0.,-a[1]])
        right = np.array([b[0],0.,-b[1]])-origin
        length = np.linalg.norm(right)
        right /= length
        axes = np.stack([right,up,np.cross(right,up)])
        parts,panes = [],[]

        def block(x,h,d,w,t,l,col):
            parts.append(([x,h,d],[w,t,l],col,np.eye(3)))

        def sash(x,h,d,w,t,count,seed):
            block(x,h,d,w+.12,t+.11,.066,dark)
            face = d+.04
            v = np.array([[x+u*w,h+y*t,face] for u,y in [(-.5,-.5),(.5,-.5),(.5,.5),(-.5,.5)]])
            panes.append(np.column_stack([v@axes+origin,np.tile(axes[2],(4,1)),
                          [[0,0],[1,0],[1,1],[0,1]],np.tile([seed,w/6,t/4],(4,1))]))
            for u in np.linspace(-w/2,w/2,count+1):
                block(x+u,h,d+.073,.044,t+.072,.052,wood)
            for y in (-t/2,t*.29,t/2):
                block(x,h+y,d+.081,w+.055,.043,.046,wood)
            block(x,h-t/2-.063,d+.077,w+.19,.083,.183,bronze)

        if side==0:
            for i in range(3):
                block(.088+3.92*i,14.82,.095,.135,2.53,.14,wood)
            for i,(x,floor) in enumerate([(2.025,14.39),(5.927,13.96)]):
                low = floor+.38
                block(x,14.84,.054,3.78,2.43,.058,dark)
                for j in range(20):
                    block(x+(j-9.5)*.185,14.78,.096,.173,2.36,.032,
                          np.array(wood)*rng.uniform(.65,1.1))
                sash(x-.636,(low+15.87)/2,.108,2.16,15.87-low,6,.147+i*.264)
                # 가게 앞쪽 길 높이에 맞춘 미닫이와 짧은 남색 가림막
                door = x+1.155
                sash(door,(floor+15.98)/2,.109,1.14,15.98-floor,4,.927)
                block(door,floor-.21,.131,1.23,.42,.223,stone)
                block(door+.386,floor+.669,.229,.034,.296,.043,bronze)
                block(door,16.025,.273,1.43,.041,.061,wood)
                for j in range(4):
                    dx = door+(j-1.5)*.301
                    bottom = 15.61-i*.14+rng.uniform(-.023,.023)
                    block(dx,(bottom+16.02)*.5,.277,.285,16.02-bottom,.023,fabric)
                    block(dx,bottom+.044,.29,.285,.014,.006,(.626,.609,.487))
            block(4,16.083,.209,8.09,.132,.503,bronze)
            block(4,16.002,.433,8.11,.092,.071,dark)
            for k in range(23):
                block(.12+.35*k,15.949,.236,.063,.072,.401,wood)
        elif side==4:
            # 서쪽 끝 가게. 기존 차양 아래의 목재 덧벽보다 앞에 유리와 창살을 낸다.
            for x in (.14,3.36,3.66,5.31,length-.13):
                block(x,47.08,.104,.118,2.27,.135,wood)
            block(length/2,48.06,.108,length,.137,.147,dark)
            for j in range(16):
                block(.22+j*.372,48.23,.207,.06,.077,.41,wood)
            for x in (.997,2.504):
                sash(x,47.12,.11,1.407,1.34,3,.46)
                for i in range(9):
                    block(x+.152*(i-4),47.09,.214,.023,1.29,.039,wood)
            block(1.75,46.36,.192,3.21,.101,.31,wood)
            sash(4.485,46.942,.109,1.446,1.912,4,.927)
            block(4.485,45.941,.173,1.56,.105,.34,stone)
            block(5.02,46.823,.232,.033,.293,.043,bronze)
            block(4.48,47.965,.312,1.82,.044,.048,wood)
            for i in range(5):
                x = 3.848+i*.317
                bottom = 47.394+.027*np.cos(i*2.)
                block(x,(47.97+bottom)/2,.307,.304,47.97-bottom,.024,fabric)
                for offset in (.051,.08):
                    block(x,bottom+offset,.321,.304,.011,.005,(.71,.66,.49))
            # 화분은 층계참 쪽으로 돌출되지 않도록 창턱 안에 고정한다.
            for x in (.55,1.02,2.69):
                block(x,46.526,.23,.315,.219,.185,clay)
                block(x,46.629,.23,.352,.045,.212,clay)
                block(x,46.655,.23,.311,.012,.175,(.06,.034,.018))
                for dx in (-.078,.078):
                    sprout(groups,*(origin+[x+dx,46.659,.23]@axes),.109)
        elif side==3:
            # 계단에서 마주 보이는 부엌 창과 빗물받이
            x = length*.53
            sash(x,15.426,.061,1.54,.58,2,.162)
            for k in range(-6,7):
                block(x+.114*k,15.418,.19,.019,.64,.024,bronze)
            for h in [15.125,15.706]:
                block(x,h,.19,1.59,.028,.036,bronze)
            block(x,15.913,.147,1.89,.067,.412,bronze)
            block(length/2,16.443,.073,length+.124,.139,.188,dark)
            block(.239,15.38,.081,.078,2.07,.077,bronze)
            for h in (14.68,15.75,16.34):
                block(.239,h,.072,.128,.051,.137,stone)
            for u in [.054,length-.054]:
                block(u,15.372,.024,.106,2.114,.079,wood)
            block(length/2,14.69,.043,length,.082,.084,wood)
        else:
            runs = [length*.5] if side==1 else [2.28,6.1]
            for x in runs:
                w = 2.34 if side==1 else 1.96
                sash(x,17.726,.044,w,1.424,4,.46 if side==1 else rng.random())
                block(x,18.602,.17,w+.31,.082,.419,bronze)
                for sign in (-1,1):
                    block(x+sign*(w/2+.065),17.421,.322,.046,.741,.048,bronze)
                    block(x+sign*(w/2+.065),17.108,.175,.056,.057,.341,bronze)
                for h in (17.15,17.74):
                    block(x,h,.325,w+.186,.046,.042,bronze)
                for u in np.linspace(-w/2,w/2,15):
                    block(x+u,17.45,.331,.016,.587,.019,bronze)
                if side==1:
                    block(x,17.086,.257,w+.19,.061,.452,dark)
                    for j in range(3):
                        dx = x-.85+.296*j
                        block(dx,17.219,.21,.224,.235,.224,clay)
                        for k in range(7):
                            block(dx+rng.uniform(-.145,.145),17.36+rng.uniform(0,.066),.21+rng.uniform(-.08,.08),
                                  .085,rng.uniform(.11,.236),.076,(.076,.151,.052))
            for u in (.07,length-.07):
                block(u,17.687,.033,.11,2.7,.118,wood)
        solids(groups,origin,axes,parts,'Timber')
        verts = np.vstack(panes).astype('f')
        idx = np.arange(0,len(verts),4)[:,None]+[0,1,2,0,2,3]
        key = np.floor(origin[[0,2]]/48).astype(int)
        groups[(*key,'Window')].append((verts,idx.ravel()))


def verges(source,world,dest):
    # 비탈의 실제 삼각형 안에 뿌리를 놓는다. 수직면과 계단 본체는 제외한다.
    from gym_stairs import lower
    plants = json.loads(dest.read_text())
    rng = np.random.default_rng(1615)
    roads = [LineString(np.array(r['pts'])[:,:2]).buffer(r['w']/2+.12)
             for r in world['roads'] if len(r['pts'])>1]
    closed = unary_union(roads+[box(239.52,155.35,242.59,164.7),box(242.4,161.74,246,165.6)]+
                         [Polygon(a['poly']).buffer(.31) for a in world['houses']])
    p,t = next((lower(k,p),t) for k,_,p,_,_,t in source if k=='T_ground')
    q = p[t]
    x,_,z = q.mean(1).T
    # 육교 직전의 돌담 윗비탈과 배수로 맞은편까지 잇되 흙길 입구는 넓게 열어 둔다.
    banks = (((x>242)&(x<249)&(z< -129)&(z>= -135)) |
             ((x>246)&(x<253)&(z< -115)&(z> -123.7)) |
             ((x>229)&(x<244)&(z< -114)&(z> -126)))
    upper = (x>234)&(x<246)&(z< -135)&(z> -164)
    scatter(q[banks|upper],closed,rng,plants,'체육관 옆 비탈')
    # 학교 서쪽의 낮은 석축과 북쪽 집터 사이. 현관 계단과 큰 나무 옆 샛길은 비운다.
    road = next(r for r in world['roads'] if r['pts'][0][:2]==[175.37,182.99] and len(r['pts'])>60)
    strip = LineString(np.array(road['pts'])[16:68,:2]).buffer(5.1,single_sided=True)
    gap = Polygon([(174,205),(178.9,201.4),(180.1,203),(176,207.3)])
    side = q[contains_xy(strip,x,-z)&(q[:,:,1].mean(1)>27.25)]
    scatter(side,closed.union(gap),np.random.default_rng(1995),plants,'학교 서쪽 돌담',.045)
    bank = Polygon([(218.9,236.7),(223,235.9),(227,237.3),(220,243),(217.5,242)])
    scatter(q[contains_xy(bank,x,-z)],closed,np.random.default_rng(113),plants,'학교 뒤 큰 나무',.028)
    # 능선길 양옆의 돌담 위 흙띠. 골목 중심선에서 각각의 공공 통행 폭만큼 띄운다.
    lane_ids = ('LN075','LN082','LN141','LN140','LN105','LN044','LN021','LN121','LN135')
    strips = [LineString(np.array(l['pts'])[:,:2]).buffer(l['w_med']/2+.22)
              for l in world['lanes'] if l['id'] in lane_ids]
    verge = q[(x>192)&(x<234)&(z<-243)&(z>-274)&(q[:,:,1].mean(1)>34.4)]
    scatter(verge,closed.union(unary_union(strips)),np.random.default_rng(141),plants,'능선 위 돌담길',.042)
    north = [LineString(np.array(l['pts'])[:,:2]).buffer(l['w_med']/2+.22)
             for l in world['lanes'] if l['id'] in ('LN021','LN117','LN026','LN045','LN091')]
    verge = q[(x>205)&(x<236)&(z<-274)&(z>-294)&(q[:,:,1].mean(1)>39)]
    scatter(verge,closed.union(unary_union(north)),np.random.default_rng(117),plants,'북쪽 비탈',.045)
    bend = Polygon([(236,285.6),(239.3,282.3),(241,279.4),(245,281),(244,287),(239,290)])
    scatter(q[contains_xy(bend,x,-z)],closed.union(unary_union(north)),
            np.random.default_rng(45),plants,'위층 현관 뒤 굽이',.038)
    # 역 뒤 첫 오르막. 차도와 집 사이의 돌담 위 흙비탈만 고른다.
    bank = Polygon([(194.7,79.1),(196.2,83.9),(207.8,87.1),(209.5,85.1),
                    (204.4,82.5),(196.2,77.0)])
    verge = q[contains_xy(bank,x,-z)]
    scatter(verge,closed,np.random.default_rng(2391),plants,'선로 옆 돌담')
    # 서쪽 긴 계단. 굽이 안팎으로 풀숲의 폭을 달리하고 층계참과 위쪽 갈림길은 비운다.
    west = next(r for r in world['lanes'] if r['id']=='LN097')
    axis = LineString(np.array(west['pts'])[:,:2])
    edge = Polygon([(3,126),(8.8,126),(11.6,131),(9,135),(11.8,142),
                    (9,145),(10,151),(6.7,156),(1,156),(3,148),(1,143),
                    (3.8,139),(1.5,134),(4.2,130)])
    verge = q[contains_xy(edge,x,-z)]
    scatter(verge,closed.union(axis.buffer(1.19)),np.random.default_rng(9712),plants,'서쪽 긴 계단')
    # 가게 앞 돌담 윗면과 능선길 안쪽. 계단 참과 집 앞문은 비운다.
    ridge = next(r for r in world['lanes'] if r['id']=='LN146')
    ridge_axis = LineString(np.array(ridge['pts'])[:,:2])
    bank = Polygon([(2.5,161),(9,159.9),(9.4,161.9),(6,164),(2.5,162)])
    bend = Polygon([(15.7,158.4),(26,149.4),(29,150),(24,156),(17,159.8)])
    strip = q[contains_xy(bank,x,-z)|contains_xy(bend,x,-z)]
    scatter(strip,closed.union(ridge_axis.buffer(1.28)),np.random.default_rng(146),plants,'서쪽 가게 돌담길')
    # 북서쪽 도로 굽이 윗비탈과 계단 끝의 흙둑. 노면과 난간 아래는 띄운다.
    woods = Polygon([(71,256.8),(78,257.3),(79,261),(75,264),(71,268),(68,262)])
    crest = Polygon([(83,253.7),(89,254),(91,262),(83,262)])
    scatter(q[contains_xy(woods,x,-z)|contains_xy(crest,x,-z)],closed,np.random.default_rng(312),plants,'정상 길굽이')
    # 옆길에서 보이는 급경사 위아래로 관목을 덧대고 수관은 항구가 보이는 틈을 남긴다.
    ledge = q[(x>81)&(x<92)&(z<-243)&(z>-254)]
    a,b,c = ledge.transpose(1,0,2)
    normal = np.cross(b-a,c-a)
    shelf = ledge[normal[:,1]>.76*np.linalg.norm(normal,axis=1)]
    rng = np.random.default_rng(603)
    for east,north,kind,size in [(83,252,'kaki',.92),(86,250,'kusu',.77),(90,249,'kaki',1.12),
                                  (84,246,'kusu',.85),(82,248,'kaki',1.05)]:
        centers = shelf.mean(1)
        distance = np.hypot(centers[:,0]-east,centers[:,2]+north)
        center = centers[distance.argmin()]
        if distance.min()<1.25 and not contains_xy(closed,center[0],-center[2]):
            plants.append([kind,*np.round(center-[0,.08,0],3),size,round(rng.uniform(-3,3),3)])
    scatter(shelf,closed,rng,plants,'정상 바깥 비탈')
    # 윗도로 끝. 숲의 바깥선은 높게, 항구 쪽 시야는 낮은 풀만 남긴다.
    slope = Polygon([(75.8,264),(83,260.8),(85,265),(77,272),(77,277),(72,276)])
    shoulder = Polygon([(72,265.7),(70,278),(65,277),(66,269),(69,266)])
    forest = q[contains_xy(slope,x,-z)|contains_xy(shoulder,x,-z)]
    rng = np.random.default_rng(26658)
    scatter(forest,closed,rng,plants,'윗도로 숲 가장자리')
    centers = forest.mean(1)
    centers = centers[~contains_xy(closed,centers[:,0],-centers[:,2])]
    for east,north,kind,size in [(69,271,'kusu',1.06),(68,268,'kaki',.82),
                                  (76,270,'kusu',1.15),(78,267,'kaki',.93),
                                  (75,275,'kusu',.95),(82,265,'kusu',.9),(68,273,'kaki',.96)]:
        distance = np.hypot(centers[:,0]-east,centers[:,2]+north)
        if len(distance) and distance.min()<1.25:
            root = centers[distance.argmin()]-[0,.12,0]
            plants.append([kind,*np.round(root,3),size,round(rng.uniform(-3,3),3)])
    # 50단을 돌아 내려갈 때 바로 앞에 보이는 사면. 한가운데 낮은 풀밭을 남긴다.
    bend = next(l for l in world['lanes'] if l['id']=='LN058')
    path = LineString(np.array(bend['pts'])[:,:2])
    shoulder = Polygon([(52,227),(73,229),(75,238),(69,251),(65,253),(63,247),
                        (67,241),(68,235),(64,233),(58,235),(54,233)])
    fringe = q[contains_xy(shoulder,x,-z)]
    margin = closed.union(path.buffer(bend['w_med']/2+.32))
    scatter(fringe,margin,np.random.default_rng(580),plants,'정상 계단 안쪽',flower_rate=.012)
    # 위아래 골목 사이의 긴 흙둑과 아랫계단 옆 돌담 위로 낮은 풀을 잇는다.
    upper = next(l for l in world['lanes'] if l['id']=='LN074')
    lower = next(l for l in world['lanes'] if l['id']=='LN053')
    narrow = LineString(np.array(upper['pts'])[:,:2])
    down = LineString(np.array(lower['pts'])[:,:2])
    strip = Polygon([(145,164),(147.75,163),(162,182),(165,190),(154,183),(148,176)])
    margin = closed.union(narrow.buffer(.81)).union(down.buffer(1.28))
    scatter(q[contains_xy(strip,x,-z)],margin,np.random.default_rng(7453),plants,'지붕 옆 골목',flower_rate=.025)
    dest.write_text(json.dumps(plants,separators=(',',':')))


def sea_bend(source,world,dest):
    # 과수원 식재가 끝난 뒤에만 이 굽이를 다듬어 다른 비탈의 돌단과 나무 자리를 보존한다.
    plants = json.loads(dest.read_text())
    p,t = next((p,t) for k,_,p,_,_,t in source if k=='T_ground')
    q = p[t]
    x,_,z = q.mean(1).T
    closed = unary_union([Polygon(a['poly']).buffer(.31) for a in world['houses']])
    # 긴 계단에서 수로가 처음 열리는 굽이. 나무 사이 바다를 비워 두고 풀은 아래쪽에만 둔다.
    ledge = Polygon([(134.2,185.7),(138.6,187.6),(141.3,194.5),(146.4,198.6),
                     (150,201.65),(142,200.1),(138.35,198.6),(136,192)])
    lane = next(l for l in world['lanes'] if l['id']=='LN036')
    axis = LineString(np.array(lane['pts'])[:,:2])
    shoulder = q[contains_xy(ledge,x,-z)&(q[:,:,1].mean(1)>43)]
    scatter(shoulder,closed.union(axis.buffer(1.75)),np.random.default_rng(360),plants,'수로 전망 굽이',.016)
    # 학교 길 굽이의 흙비탈. 낮은 쪽 지붕 위로는 수로가 보여야 한다.
    bank = Polygon([(151,208),(157.9,208),(158.8,215),(160,220),(162,224),
                    (165,227),(169,229),(166,232),(159,229),(153,220)])
    slope = q[contains_xy(bank,x,-z)]
    road = next(l for l in world['lanes'] if l['id']=='LN120')
    clear = closed.union(LineString(np.array(road['pts'])[:,:2]).buffer(1.04)).union(axis.buffer(1.85))
    rng = np.random.default_rng(120)
    centers = slope.mean(1)
    for east,north,size in [(156.1,217.8,.93),(158.5,225.4,.78)]:
        distance = np.hypot(centers[:,0]-east,centers[:,2]+north)
        center = centers[distance.argmin()]
        if distance.min()<1 and not contains_xy(clear,center[0],-center[2]):
            plants.append(['kusu',*np.round(center-[0,.16,0],3),size,round(rng.uniform(-3,3),3)])
    scatter(slope,clear,rng,plants,'학교 위 골목',.014)
    # LN027 끝에서 두 지붕 사이로 보이는 수로 앞은 비워 둔다.
    verge = Polygon([(177,229.25),(182,226),(186,226),(196,239),(194,243.4),
                     (191,240.3),(187,235.7),(183.4,230.55),(181,231),(179,230)])
    lower = q[contains_xy(verge,x,-z)&(q[:,:,1].mean(1)>32)]
    clear = closed.union(unary_union([LineString(np.array(l['pts'])[:,:2]).buffer(l['w_med']*.5+.22)
                                      for l in world['lanes'] if l['id'] in ('LN120','LN027','LN121','LN141')]))
    centers = lower.mean(1)
    rng = np.random.default_rng(121)
    for east,north,kind,size in [(187.4,232.7,'kusu',1.02),(193.6,239,'kaki',.94)]:
        distance = np.hypot(centers[:,0]-east,centers[:,2]+north)
        center = centers[distance.argmin()]
        if distance.min()<1 and not contains_xy(clear,center[0],-center[2]):
            plants.append([kind,*np.round(center-[0,.16,0],3),size,round(rng.uniform(-3,3),3)])
    scatter(lower,clear,rng,plants,'학교 지붕 옆 비탈',.012)
    for tree in plants:
        if tree[0]=='kaki' and np.hypot(tree[1]-147.572,tree[3]+198.43)<.12:
            tree[4] = .78
    dest.write_text(json.dumps(plants,separators=(',',':')))


def scatter(q,closed,rng,plants,label,flower_rate=None):
    if not len(q):
        return
    a,b,c = q.transpose(1,0,2)
    n = np.cross(b-a,c-a)
    w = n[:,1].astype(float)
    w[w<=np.linalg.norm(n,axis=1)*.245] = 0
    if w.sum()<=0:
        return
    ids = rng.choice(len(a),int(w.sum()*14),p=w/w.sum())
    u,v = rng.random((2,len(ids),1))
    xyz = a[ids]*(1-np.sqrt(u))+(b[ids]*v+c[ids]*(1-v))*np.sqrt(u)
    keep = ~contains_xy(closed,xyz[:,0],-xyz[:,2])
    cells = set()
    start = len(plants)
    for x,h,z in xyz[keep]:
        cell = round(x*5),round(z*5)
        if cell in cells or rng.random()>.53+.3*np.sin(1.5*z+.53*x):
            continue
        cells.add(cell)
        if z>=-135 and x>242 and np.hypot(x-245.3,z+133.5)>2.2 and rng.random()<.61:
            continue
        rate = flower_rate if flower_rate is not None else (.069 if z<-135 else .035)
        flower = rng.random()<rate
        size = rng.uniform(.84,1.31) if flower else rng.uniform(.46,1.07)
        plants.append(['ajisai' if flower else 'sedge',*np.round([x,h-.054,z,size,rng.uniform(-3,3)],3)])
    print('[town12]',label,len(plants)-start,'포기')


def tile_bank(source):
    """LN136 난간과 B2347 축대 사이. 북쪽 집터 모퉁이와 아래 창 앞은 비운다."""
    p,t = next((p,t) for k,_,p,_,_,t in source if k=='T_ground')
    q = p[t]
    x,h,z = q.mean(1).T
    strip = (x>113.25)&(x<120.8)&(x-z>224.25)&(x-z<225.7)&(h>32.8)&(h<37.)
    # 돌담과 계단은 x+북 좌표가 거의 일정하다. 잎이 난간을 넘지 않게 뿌리를 안으로 물린다.
    bed = Polygon([(113.33,111.63),(113.33,111.97),(120.7,104.6),
                   (120.7,103.24),(119.38,104.7),(118.94,105.6)])
    plants = []
    scatter(q[strip],box(110,100,125,115).difference(bed),
            np.random.default_rng(2347),plants,'붉은 기와집 아래 비탈',.06)
    return plants


def ridge_bank(source,world):
    """LN134 나팔꽃집 위아래. 계단 안쪽 흙비탈 두 곳에만 뿌리를 둔다."""
    p,t = next((p,t) for k,_,p,_,_,t in source if k=='T_ground')
    q = p[t]
    x,h,z = q.mean(1).T
    q = q[(x>118)&(x<128)&(z< -143)&(z> -173)&(h>44)&(h<57)]
    route = next(l for l in world['lanes'] if l['id']=='LN134')
    axis = LineString(np.array(route['pts'])[:,:2])
    beds = unary_union([Polygon([(119,144),(123,144),(127,153),(127,156),(121,151)]),
                        Polygon([(119,165),(124,163),(127,163),(123.6,172),(119,170)])])
    houses = [Polygon(h['poly']).buffer(.53) for h in world['houses'] if h['id'] in ('B2333','B2335')]
    closed = unary_union([box(115,140,130,175).difference(beds),axis.buffer(1.08),*houses])
    plants = []
    scatter(q,closed,np.random.default_rng(2333),plants,'나팔꽃집 위아래 비탈',.018)
    return plants


def school_pass_garden(source,world):
    """학교 뒤에서 신사로 넘어가는 길. 비탈 아래 작은 창과 현관 앞은 비운다."""
    p,t = next((p,t) for k,_,p,_,_,t in source if k=='T_ground')
    q = p[t]
    x,h,z = q.mean(1).T
    bank = q[(x>239)&(x<279)&(z<-257)&(z>-267)&(h>32.5)&(h<41.)]
    lane = next(l for l in world['lanes'] if l['id']=='LN126')
    route = np.asarray(lane['pts'])[:,:2]
    strips = [LineString(route[1:27]).buffer(4.2,single_sided=True),
              LineString(route[30:59]).buffer(-2.75,single_sided=True),
              LineString(route[56:83]).buffer(3.8,single_sided=True)]
    walls = [Polygon(h['poly']).buffer(.62) for h in world['houses']
             if any(232<x<285 and 251<y<277 for x,y in h['poly'])]
    closed = unary_union([box(230,245,290,275).difference(unary_union(strips)),
                          LineString(route).buffer(1.22),*walls])
    plants = []
    scatter(bank,closed,np.random.default_rng(126),plants,'학교 뒤 고개 비탈',.029)
    # 윗집으로 오르는 LN135의 안쪽 흙둑. 지붕과 계단 밖에서만 자란다.
    lane = next(l for l in world['lanes'] if l['id']=='LN135')
    axis = LineString(np.asarray(lane['pts'])[:,:2])
    margin = axis.buffer(1.02).union(unary_union([Polygon(r['poly']).buffer(.5)
        for r in world['houses'] if any(174<x<195 and 240<y<266 for x,y in r['poly'])]))
    bed = axis.buffer(-4.6,single_sided=True).intersection(box(176,245,192,261.3))
    bed = bed.union(Polygon([(182.26,261.4),(183.79,262.6),(186.42,259.7),
                             (182.85,254.6),(182.23,257.2)]))
    scatter(q[contains_xy(bed,x,-z)],margin,np.random.default_rng(135),plants,'학교 뒤 윗집',.033)
    return plants


def school_west_garden(source):
    """학교 서쪽 돌담 위. 현관 계단과 LN053 아래 아홉 단은 비운다."""
    p,t = next((p,t) for k,_,p,_,_,t in source if k=='T_ground')
    q = p[t]
    x,h,z = q.mean(1).T
    bank = q[(x>167)&(x<178)&(z<-150)&(z>-183)&(h>24)&(h<32)]
    plants = []
    # 모퉁이의 넓은 비탈에는 꽃을 모으고 툇마루 앞 좁은 돌담에는 낮은 풀만 둔다.
    areas = [
        ([(176.32,151.9),(176.04,157.1),(173.48,155.42)],.042),
        ([(175.62,163.25),(175.38,167.91),(172.3,166.49),
          (171.12,165.24),(172.33,163.49)],.015),
        ([(175.13,168.08),(175.45,168.08),(174.69,179.05),(174.48,179.05)],0.),
        ([(169.42,179.68),(170.01,179.21),(173.87,181.02),
          (174.15,181.66),(171.67,181.66)],.067)]
    for i,(ring,rate) in enumerate(areas):
        border = Polygon(ring)
        closed = box(160,145,186,190).difference(border)
        scatter(bank,closed,np.random.default_rng(23410+i),plants,'학교 서쪽 돌담 '+str(i),rate)
    return plants
