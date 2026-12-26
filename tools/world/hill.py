"""전망길 계단의 실제 단 경계를 추출한다. 난간과 디딤판 코는 같은 단면을 쓴다."""
import json
import port_steps
import port_road
import port_fork
import piano_lane
import bay_stairs
import tile_pass
import wall_steps
import ridge_link
import west_descent
import bamboo_turn
import vine_lane
import bank_fork
import hotel_yard
import west_loop
import north_rest
import needle_lane
import upper_bend
import descent
import summit
import west_view
import west_lane
import grove_steps
import east_steps
import east_climb
import east_spur
import east_ridge
import north_loop
import four_steps
import shrine_rise
import north_ridge
import roof_lane
import lookout_bend
import sando
import school_front
import upper_lane
import ridge_forks
import quay
import market
from thresholds import harbor_rail, rails as entry_rails, LOW_TURN, LOW_AXIS, LOW_STEPS, axes
from collections import defaultdict
import numpy as np
import bath_path
import lookout_fork
from shapely import LineString, Polygon, Point, union_all, line_merge
from scipy.ndimage import gaussian_filter1d

def sea_bend(lips):
    bend = list(ridge_forks.SEA_BEND)
    for x,y,h,u,v,_,dx,dy in lips:
        side = np.array([u-x,v-y])
        foot = [x,y]+side*(.10/np.linalg.norm(side))+np.array([dx,dy])*.041
        bend.append([*foot,h])
    return dict(lane='sea_bend',lips=[],rails=[np.round(bend,4).tolist()])


def hill(world, read, src, routes, dest):
    _,_,verts,_,_,tri = next(p for p in read(src) if p[0]=='R_conc_stair')
    q = verts[tri]
    levels = defaultdict(list)
    for f in q[np.ptp(q[:,:,1],axis=1)<.0001]:
        levels[round(float(f[0,1]),3)].append(Polygon(f[:,[0,2]]*[1,-1]))
    data_routes = json.loads(routes.read_text())
    path = LineString(data_routes['HARBOR_VIEW'])
    result = []
    for lane in world['lanes']:
        name = lane['id']
        ridge = name in ('LN011','LN023','LN036','LN064','LN119','LN134','LN135','LN136')
        if not ridge and name not in ('LN039','LN040','LN058','LN095','LN097','LN146','LN013','LN087','LN138','LN047','LN073','LN053','LN140','LN032','LN100'):
            continue
        line = LineString(np.asarray(lane['pts'])[:,:2])
        for segment in lane['segs']:
            if 'steps' not in segment:
                continue
            if name=='LN039' and segment['t'][0]==0:
                continue
            if name=='LN138' and vine_lane.ZONE.contains(line.interpolate(sum(segment['t'])/2)):
                # 덩굴 비탈길은 vine_lane.py의 새 바닥이다.
                continue
            if name=='LN058':
                # 대숲 갈림길에서 정상까지는 bamboo_turn.py와 stone_ridge.py의 새 바닥이다. 정상 쪽 짧은 난간만 railing()이 채운다.
                if segment['t'][0]>=40:
                    result.append(dict(lane=name,lips=[],rails=[]))
                continue
            if ridge and segment['steps']<12 and name!='LN134':
                continue
            if name=='LN100':
                # 부채꼴 단과 그 위 단을 사진 자리의 곧은 단으로 바꾼다. 손잡이는 SchoolFront.gd 쪽에서 놓는다.
                if not any(r['lane']==name for r in result):
                    result.append(dict(lane=name,lips=np.round(school_front.lips(),4).tolist(),rails=[]))
                continue
            edges = segment['edges_t']
            z0,z1 = segment['z']
            dz = (z1-z0)/segment['steps']
            last = None
            lips,rail = [],[]
            for i,(ta,tb) in enumerate(zip(edges,edges[1:])):
                if name=="LN040" and i<8:
                    continue
                if name=='LN053' and edges[0]==0 and i<lookout_bend.KEPT:
                    continue
                z = raw = z0+dz*(i+(dz>0))
                if name=='LN023' and z<35.5:
                    # 짧은 참부터 아래는 lookout_fork.py가 놓은 새 단이다.
                    break
                if name=='LN036':
                    z = float(lookout_fork.lower([z])[0])
                if name=='LN040' and z>84.2:
                    # 갈림길부터는 bamboo_turn.py의 새 바닥이다.
                    continue
                center = line.interpolate((ta+tb)/2)
                if name in ('LN119','LN134') and bank_fork.ZONE.buffer(.35).contains(center):
                    # 덩굴 둑 갈림길은 bank_fork.py의 새 바닥이다.
                    last = None
                    continue
                if name=='LN136' and i<wall_steps.KEPT and edges[0]<1:
                    # 맨 아래 열두 단은 wall_steps.py의 새 계단이다.
                    continue
                k = min(levels,key=lambda h:abs(z-h))
                # 첫 디딤판의 아래 절반은 새 층계참이다. 위 단과 접하는 쪽을 찾는다.
                if name=='LN134' and i==0 and ta<.01:
                    center = line.interpolate(tb-.08)
                if abs(z-k)>.003:
                    raise ValueError((name,i,z,k))
                tread = union_all([p for p in levels[k] if p.distance(center)<3.5])
                if tread.geom_type!='Polygon':
                    tread = min(tread.geoms,key=lambda g:g.distance(center))
                if last is not None:
                    shared = tread.boundary.intersection(last.boundary)
                    mid = np.array(line.interpolate(ta).coords[0])
                    tangent = np.array(line.interpolate(ta+.28).coords[0])-line.interpolate(ta-.28).coords[0]
                    tangent /= np.linalg.norm(tangent)
                    normal = np.array([-tangent[1],tangent[0]])
                    # 지도 타일 경계가 같은 계단 코를 둘로 자른 경우 실제 양 끝을 모두 쓴다.
                    if name=='LN040' and shared.length<.25:
                        # 위 굽이 두 단은 타일 절단선에서 1 mm 미만의 틈이 생긴다.
                        shared = tread.boundary.intersection(last.boundary.buffer(.001))
                    shared = line_merge(shared)
                    spans = [s for s in getattr(shared,'geoms',[shared]) if s.length>.25]
                    if spans:
                        edge = max(spans,key=lambda s:s.length)
                        a,b = np.array(edge.coords)[[0,-1]]
                        if (b-a)@normal<0:
                            a,b = b,a
                        along = (b-a)/np.linalg.norm(b-a)
                        uphill = np.array([along[1],-along[0]])*np.sign(dz)
                        h = max(z,z-dz) if name!='LN036' else float(lookout_fork.lower([max(raw,raw-dz)])[0])
                        lips.append([*np.r_[a+along*.035,h],*np.r_[b-along*.035,h],*uphill])
                        end = b if name not in ('LN087','LN073','LN134','LN146') else a
                        lateral = normal if name not in ('LN087','LN073','LN134','LN146') else -normal
                        rail.append([*mid,*lateral,(end-mid)@lateral,h])
                last = tread
            if name=='LN039':
                result.append(grove_steps.upper(lips))
                continue
            if name=='LN040':
                walk = [line.interpolate((a+b)/2).coords[0] for a,b in zip(edges[8:],edges[9:])]
                result.append(west_descent.info(world,lips,walk))
                loop = west_loop.info(world,read(src))
                result.append(loop)
                result.append(north_rest.info(world,read(src),loop["rails"][2][-1]))
                continue
            if name=='LN023':
                # 맨 윗단의 코는 이웃 면이 어긋나 반만 잡힌다. 사진에서 잰 두 끝으로 잇는다.
                lips[0][:2],lips[0][3:5] = lookout_fork.TOP
                lips.extend(lookout_fork.school_lips())
            runs = []
            if len(rail)>6:
                data = np.array(rail)
                offsets = np.clip(data[:,4]-.132,.35,segment['w']*.56)
                offsets = np.minimum(offsets,gaussian_filter1d(offsets,1.25))
                xy = data[:,:2]+data[:,2:4]*offsets[:,None]
                run = []
                # N067 넓은 참의 바깥쪽 난간은 굽어서 단 코 사이가 1.65m를 넘는다.
                for j,p in enumerate(xy):
                    gap = 1.95 if name=='LN023' and 34.37<data[j,5]<34.39 else 1.65
                    # N060 전망 계단은 아래 세 단 위에 긴 참이 있고, 바위 밑 물길은 참 옆에서도 이어진다.
                    if name=='LN036' and 41.6<data[j,5]<41.8:
                        gap = 3.2
                    if path.distance(Point(p))<.52 or (j and np.linalg.norm(xy[j-1]-p)>gap):
                        if len(run)>=4:
                            runs.append(run)
                        run = []
                        continue
                    run.append([*p,data[j,5]])
                if len(run)>=4:
                    runs.append(run)
            if name=='LN023':
                runs = [[p for run in runs for p in run if p[2]>35.5]+lookout_fork.school_rail()]
            if name=='LN135':
                # 서쪽 흙비탈을 따라 한 줄. 지붕이 닿는 안쪽은 비운다.
                if len(lips)!=segment['steps']-1:
                    raise ValueError(('LN135 단 경계 누락',len(lips)))
                edge = np.asarray(lips)
                side = edge[:,3:6]-edge[:,:3]
                runs = [(edge[:,:3]+side*(.083/np.linalg.norm(side,axis=1,keepdims=True))).tolist()]
            if name=='LN140' and runs:
                # 옆 골목의 높은 단에 묻히는 끝 지주는 층계참 앞에서 마친다.
                runs[0] = [p for p in runs[0] if p[1]<253.64]
            if name=='LN032' and lips:
                # 나무 쪽 단 끝에서 안쪽으로 물려 손잡이를 세운다.
                runs.append([[lip[3]-.14,lip[4]+.015,lip[5]] for lip in lips])
            if name=='LN011':
                runs[0].extend((port_steps.RIM-[.12,0,0]).tolist())
                runs.extend(harbor_rail(lips))
                # 능선 골목이 합류하는 세 단 옆만 개방한다.
                bank = runs[0]
                runs[0] = [p for p in bank if p[1]>=112.24]
                runs.append([p for p in bank if p[1]<=110.89])
            if name=='LN013':
                # 넓힌 단과 대각선 코가 만나는 점에서 홈도 함께 꺾는다.
                x,h = summit.FORK_TREAD
                a,b,level,c,d,_,nx,ny = lips[-2]
                y = b+(d-b)*(x-a)/(c-a)
                lips[-2] = [x,y,level,c,d,level,nx,ny]
                lips.insert(-1,[x+.014,125.18,h,x+.014,y,h,1,0])
                lips[-1] = [82.974,125.18,47.075,82.974,126.32,47.075,1,0]
                lips.append([83.514,125.18,47.235,83.514,126.30,47.235,1,0])
            if name=='LN047' and edges[0]==0:
                lips = [lip for lip in lips if lip[2]>47.8]
                lips.extend([[summit.FORK_LEFT+.04,y+.014,h,summit.FORK_RIGHT-.04,y+.014,h,0,1]
                             for y,h in summit.FORK[1:]])
                runs[0] = [[summit.FORK_LEFT+.115,y+.02,h] for y,h in summit.FORK[1:]]+runs[0][1:]
            extra = dict(middle=[np.round(r,4).tolist() for r in sando.middle(lips)]) if name=='LN073' else {}
            if name=='LN073':
                runs = upper_lane.open_rail(runs)
            print('[town12]',name,len(lips),'단 경계, 난간',list(map(len,runs)))
            result.append(dict(lane=name,lips=np.round(lips,4).tolist(),rails=[np.round(r,4).tolist() for r in runs],**extra))
            if ridge:
                walk = np.array([line.interpolate((a+b)/2).coords[0] for a,b in zip(edges,edges[1:])])
                if name=='LN136':
                    # 아래쪽 집 기초 앞에서만 비키고 중간 옹벽 구간은 계단 중앙을 걷는다.
                    lateral = np.gradient(walk,axis=0)[:,::-1]*[-1,1]
                    lateral /= np.linalg.norm(lateral,axis=1)[:,None]
                    walk += lateral*np.interp(np.arange(len(walk)),[0,1,3],[-.32,-.2,0])[:,None]
                if name=='LN119' and len(walk)==14:
                    def at(x,y,d):
                        return (LOW_TURN+np.array([x,y,d])@axes(LOW_AXIS))[[0,2,1]]*[1,-1,1]
                    front = LOW_AXIS[::2]*[-1,1]
                    finish = []
                    for lo,hi,left,right,h in LOW_STEPS:
                        finish.append(at((left+right)/2,h,(lo+hi)/2)[:2])
                        lips.append([*at(left+.03,h,hi),*at(right-.03,h,hi),*front])
                    finish.append(at(-.57,24.04,2.33)[:2])
                    walk = np.vstack([walk[:9],finish])
                    result[-1]['lips'] = np.round(lips[:9]+lips[-len(LOW_STEPS):],4).tolist()
                    cap = [at(right-.08,h,hi) for lo,hi,left,right,h in LOW_STEPS]
                    result[-1]['rails'] = [np.round(runs[0][1:9]+cap,4).tolist()]
                result[-1]['walk'] = walk.round(4).tolist()
    result.append(sea_bend(next(r['lips'] for r in result if r['lane']=='LN036')))
    bottom = next(r for r in result if r['lane']=='LN136')
    wall_steps.link(bottom)
    street = next(r for r in world['roads'] if r['pts'][0][:2]==[129.88,97.09])
    bottom['return_path'] += [p[:2] for p in street['pts'][3:]]
    # LN134는 세 계단 사이 비탈길도 같은 쪽에 난간을 잇는다.
    upper = [r for r in result if r['lane']=='LN134']
    lane = next(l for l in world['lanes'] if l['id']=='LN134')
    pts = np.array(lane['pts'])
    along = np.r_[0,np.linalg.norm(np.diff(pts[:,:2],axis=0),axis=1).cumsum()]
    tangent = np.gradient(pts[:,:2],axis=0)
    lateral = tangent[:,::-1]*[1,-1]
    lateral /= np.linalg.norm(lateral,axis=1)[:,None]
    # 첫 계단은 bank_fork.py가 새로 놓아 난간도 그 위에서 시작한다.
    first = (along>=9.9)&(along<11.2)
    continuous = np.column_stack([pts[first,:2]+lateral[first]*.574,pts[first,2]]).round(4).tolist()
    upper[0]['rails'] = [continuous]
    for start,end,segment in [(float(along[first][-1])+.01,17.92,upper[1]),(21.12,26.85,upper[2])]:
        at = (along>=start)&(along<end)
        join = pts[at].copy()
        # 샛길이 만나는 넓은 굽이에서는 항구 지름길의 통행 폭을 남긴다.
        width = np.interp(along[at],[0,23.7,25.3,26.9],[.574,.574,.81,.81])
        join[:,:2] += lateral[at]*width[:,None]
        # 도로 중심선과 계단 코의 위치가 다르다. 마지막 단 뒤로 되짚는 점과
        # 같은 단에 겹치는 점을 빼고, 참을 벗어날 때까지 마지막 단 높이를 잇는다.
        top = np.array(continuous[-1])
        forward = top[:2]-continuous[-2][:2]
        forward /= np.linalg.norm(forward)
        join = join[(join[:,:2]-top[:2]) @ forward > .15]
        join[:,2] = np.maximum(join[:,2],top[2])
        continuous.extend(join.round(4).tolist())
        continuous.extend(segment['rails'].pop())
    # B2331의 위층 출입구를 가로막지 않는다.
    upper[0]['rails'] = [[p for p in continuous if p[1]<171.82],
                         [p for p in continuous if p[1]>174.05]]
    upper[0]['route'] = pts[:,:2].tolist()
    # 위층 현관 옆 손잡이를 두 내리막의 경계에서 돌려 동쪽 계단으로 잇는다.
    arm = upper[0]['rails'][-1]
    for a,b,h in ridge_forks.FAN:
        start,end = ridge_forks.fan_edge(a,b)
        direction = (end-start)/np.linalg.norm(end-start)
        foot = start+direction*.15+direction[::-1]*[-.06,.06]
        arm.append([*foot,h])
    arm.extend([[127.16,177.96,54.34],[127.61,178.38,54.19],[128.05,178.78,54.03]])
    # 큰 계단에서 갈라지는 27단 현관 계단. 디딤면을 만든 것과 같은 좌표를 쓴다.
    s = next(h for h in world['houses'] if h['id']=='B1966')['door']['stair']
    count = s['nst']
    up,side = np.array(s['up']),np.array(s['side'])
    centers = np.array(s['s0'])+np.arange(count)[:,None]*s['tread']*up
    height = np.linspace(s['z0'],s['z1'],count+1)[1:]
    half = side*(s['w']/2-.035)
    lips = np.column_stack([centers-half,height,centers+half,height,np.tile(up,(count,1))])
    rail = np.column_stack([centers-side*(s['w']/2-.07),height])
    result.append(dict(lane='B1966',lips=lips.round(4).tolist(),rails=[rail[1:].round(4).tolist()]))
    result.append(summit.ridge(next(l for l in world['lanes'] if l['id']=='LN071')))
    turn = summit.stone_turn()
    result.append(turn)
    result.append(bath_path.details())
    result.append(descent.lemon_edge(read(src)))
    view = west_view.details()
    # 해안 쪽 연석과 충돌선을 직각 계단 발치까지 한 줄로 만든다.
    view['rails'][2].extend(reversed(turn['rails'].pop(0)))
    result.append(view)
    # 긴 계단 두 구간 사이의 경사로에서도 같은 쪽 손잡이를 이어 잡을 수 있게 한다.
    lower_rail, upper_rail = [r['rails'] for r in result if r['lane']=='LN097']
    lower_rail[-1].extend([[6.01,146.4,40.85],[5.95,147.2,41.02],
                           [5.86,148.0,41.18],[5.76,148.8,41.36]])
    lower_rail[-1].extend(upper_rail.pop(0))
    north_ridge.railing(world,read(src),result)
    bamboo_turn.trim(result)
    vine_lane.trim(result)
    result.append(grove_steps.details())
    hotel_yard.trim(result)
    from entries import porch_guard
    result.append(roof_lane.lookout(world))
    bank_fork.trim(result)
    result.append(dict(roof_lane.details(world),porch_guard=porch_guard()))
    result.append(roof_lane.exit_details())
    result.append(lookout_bend.details(src.parent/'world_v11.json'))
    result.append(ridge_forks.details())
    result.append(ridge_forks.school_pass())
    result.append(dict(descent.bend_details(),school_edge=descent.school_edge(world),school_corner=descent.school_corner(read(src))))
    west_lane.ridge_rail(result)
    result.append(west_lane.details())
    result.append(port_steps.details())
    result.extend(port_road.details(world,read(src)))
    result.append(dict(port_fork.guard(world),port_crest=port_fork.crest(read(src.parent/"SM_Terrain.glb"))))
    result.extend(entry_rails())
    result.append(dict(lane="market",rails=[],lips=[],shops=market.fronts(read(src.parent/"home/SM_Houses.glb"))))
    result.extend(descent.fences(read(src)))
    result.append(dict(lane="QUAY",rails=[],lips=[],quay=quay.info()))
    # 상점 옆문 난간 지주는 첫 단과 마지막 단의 안쪽에 둔다.
    for item in data_routes['stoops']:
        if item['steps']<3:
            continue
        front = np.array(item['front'])
        side = np.cross([0,1,0],front)
        anchor = np.array(item['at'])+side*(item['half']-.075)
        rail = []
        for d,j in [(item['landing']-.16,1),(item['depth']-.16,item['steps'])]:
            x,y,z = anchor+front*d
            rail.append([x,-z,y-j*item['rise']])
        result.append(dict(lane=f"door{item['id']}",entry=True,lips=[],rails=[rail]))
    result.append(east_steps.info())
    path = src.with_name("world_v11.json")
    result.append(bay_stairs.info(path))
    result.append(tile_pass.info(path))
    result.append(ridge_link.info())
    result.append(needle_lane.info(path))
    result.append(piano_lane.info(path))
    result.append(upper_bend.info(src.with_name("world_v11.json")))
    result.append(four_steps.info())
    result.append(shrine_rise.info())
    result.append(north_loop.twin_info(src.with_name("world_v11.json")))
    for lane in ("north_loop",*north_loop.FORKS):
        result.append(north_loop.info(src.with_name("world_v11.json"),lane))
    result.append(east_ridge.upper_info(src.with_name("world_v11.json")))
    result.append(east_ridge.info(src.with_name("world_v11.json")))
    result.append(east_spur.info(src.with_name("world_v11.json")))
    result.append(east_climb.info(src.with_name("world_v11.json")))
    dest.write_text(json.dumps(result,separators=(',',':')))
    return [rail for item in result if item['lane'] in ('bay_stairs','tile_pass','ridge_link','LN136') for rail in item['rails']]
