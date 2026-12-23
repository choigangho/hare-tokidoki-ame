"""집 옆 실외기와 온수기. 원래 벽과 기기 앞면을 기준으로 지지대와 배관을 맞춘다."""
import numpy as np
from scipy.spatial import cKDTree
from entries import emit
import high_street

UP = np.array([0.,1.,0.])


def clear_heaters(parts):
    # 위층 창 아래 높이에 맞춰 본체를 내린다. 땅까지 20 cm가 안 남으면 그 자리는 비운다.
    glass = [p[t.reshape(-1,6)] for k,_,p,_,_,t in parts if k in ('H_glass','H_glass_frost')]
    if not glass:
        return
    windows = np.concatenate(glass)
    tree = cKDTree(windows.mean(1))
    for i,(k,rgb,p,n,uv,t) in enumerate(parts):
        if k!='H_ac':
            continue
        boxes = t.reshape(-1,5,6)
        front = p[boxes[:,0]]
        width = np.linalg.norm(front[:,1]-front[:,0],axis=1)
        keep = np.ones(len(boxes),bool)
        moved = 0
        p = p.copy()
        for j in np.flatnonzero(abs(width-.48)<.001):
            center = front[j].mean(0)
            out = n[boxes[j,0,0]]
            axes = np.stack([np.cross(UP,out),UP,out])
            local = (windows[tree.query_ball_point(center,4)]-center)@axes.T
            low,high = local.min(1),local.max(1)
            hit = ((low[:,0]<.33)&(high[:,0]>-.33)&(low[:,2]<-.20)&(high[:,2]>-.26)
                   &(low[:,1]<.46)&(high[:,1]>-.39))
            if not hit.any():
                continue
            drop = .46-low[hit,1].min()
            if drop>.50:
                keep[j] = False
            else:
                p[boxes[j].ravel(),1] -= drop
                moved += 1
        parts[i] = k,rgb,p,n,uv,boxes[keep].reshape(-1,3)
        print(f'[town12] 창 앞 온수기 {moved}대 낮춤, 여유 없는 {sum(~keep)}곳 제외')


def clear_meters(parts,windows,tree):
    """계량기·뚜껑·위아래 관을 한 묶음으로 옮긴다. 창밖에 같은 벽이 없으면 생략한다."""
    keys = ('H_meter','H_frame','H_gutter')
    ids = {k:i for i,(k,*_) in enumerate(parts) if k in keys}
    if len(ids)!=3:
        return
    faces,indices,positions,keep,trees = {},{},{},{},{}
    for k,i in ids.items():
        _,_,p,_,_,t = parts[i]
        indices[k] = t.reshape(-1,6)
        faces[k] = p[indices[k]]
        trees[k] = cKDTree(faces[k].mean(1))
        keep[k] = np.ones(len(faces[k]),bool)
        positions[k] = p.copy()
    q = faces['H_meter']
    width = np.linalg.norm(q[:,1]-q[:,0],axis=1)
    meters = np.flatnonzero((abs(width-.24)<.001)&(abs(q[:,2,1]-q[:,0,1]-.28)<.001))
    walls = np.concatenate([p[t.reshape(-1,6)] for k,_,p,_,_,t in parts if k.startswith('H_wall') or k=='B_rc'])
    wall_tree = cKDTree(walls.mean(1))
    fixtures = np.concatenate([p[t.reshape(-1,6)] for k,_,p,_,_,t in parts
                               if k in ('H_shutter','H_door','H_ac','H_sf_shutter','H_sill','H_frame','H_gutter','H_plate')])
    busy = cKDTree(fixtures.mean(1))
    moved = omitted = 0
    for i in meters:
        center = q[i].mean(0)
        normal = parts[ids['H_meter']][3][indices['H_meter'][i,0]]
        axes = np.stack([np.cross(UP,normal),UP,normal])
        near = (windows[tree.query_ball_point(center,6)]-center)@axes.T
        def spans(points,back,front):
            lo,hi = points.min(1),points.max(1)
            hit = (lo[:,2]<front)&(hi[:,2]>back)&(lo[:,1]<.7)&(hi[:,1]>-1.32)
            return lo[hit,0],hi[hit,0]
        left,right = spans(near,-.18,-.006)
        # B1976의 지붕보다 높은 옛 계량기. 벽이 없으므로 덮개와 관도 걷어 낸다.
        above_roof = np.linalg.norm(center-[184.243,42.953,-252.752])<.01
        if not above_roof and not ((left<.21)&(right>-.21)).any():
            continue
        group = {'H_meter':[i,i+1]}
        for k in ('H_frame','H_gutter'):
            rows = np.asarray(trees[k].query_ball_point(center,12),int)
            a = (faces[k][rows]-center)@axes.T
            mid = a.mean(1)
            if k=='H_frame':
                hit = (abs(mid[:,0])<.001)&(abs(a.min(1)[:,1]-.14)<.001)&(abs(a.max(1)[:,1]-.17)<.001)
                selected = rows[hit&(abs(mid[:,2])<.13)]
                group[k] = np.r_[selected,selected+1]
            else:
                lower = (abs(mid[:,0])<.001)&(abs(a.max(1)[:,1]+.14)<.001)
                upper = (abs(mid[:,0]-.0625)<.001)&(abs(a.min(1)[:,1]-.17)<.001)
                group[k] = rows[(lower|upper)&(abs(mid[:,2])<.13)]
            if len(group[k])!=2:
                raise ValueError(f'계량기 부속 확인 필요 {center} {k}')
        wall = (walls[wall_tree.query_ball_point(center,14)]-center)@axes.T
        support = (abs(wall[:,:,2]+.1).max(1)<.012)&(wall[:,:,1].min(1)<-.22)&(wall[:,:,1].max(1)>.71)
        strips = wall[support,:,0]
        low,high = spans((fixtures[busy.query_ball_point(center,7)]-center)@axes.T,-.155,.31)
        offsets = (np.arange(1,32)[:,None]*[.06,-.06]).ravel()
        off = offsets[:,None]
        valid = ((strips.min(1)+.21<off)&(strips.max(1)-.21>off)).any(1)
        valid &= ~((left-.22<off)&(right+.22>off)).any(1)
        valid &= ~((low-.166<off)&(high+.166>off)).any(1)
        options = offsets[valid]
        if len(options) and not above_roof:
            moved += 1
            for k,rows in group.items():
                positions[k][indices[k][rows].ravel()] += options[0]*axes[0]
        else:
            omitted += 1
            for k,rows in group.items():
                keep[k][rows] = False
    for k,i in ids.items():
        _,rgb,_,n,uv,_ = parts[i]
        parts[i] = k,rgb,positions[k],n,uv,indices[k][keep[k]].reshape(-1,3)
    print(f'[town12] 창 앞 계량기 {moved}곳 벽으로 이동, 빈 벽 없는 {omitted}곳 생략')


def meter_cases(groups,p,n,t):
    # 같은 재질의 우편함·화분을 제외하고 가스 계량기 앞판과 윗판의 깊이를 잰다.
    faces = t.reshape(-1,6)
    q = p[faces]
    width = np.linalg.norm(q[:,1]-q[:,0],axis=1)
    height = q[:,2,1]-q[:,0,1]
    meters = np.flatnonzero((abs(width-.24)<.001)&(abs(height-.28)<.001))
    for i in meters:
        center = q[i].mean(0)
        if high_street.covered(center):
            continue
        front = n[faces[i,0]]
        axes = np.stack([np.cross(UP,front),UP,front])
        depth = (q[i+1,1]-q[i+1,2])@front
        if not .03<depth<.11 or np.linalg.norm(q[i,2]-q[i+1,1])>.001:
            raise ValueError('계량기 윗판 위치 확인 필요')
        # 배관이 지나는 뒤쪽은 벽에 묻고, 앞에 작은 검침창과 봉인, 아래 이음쇠를 단다.
        zinc = [.38,.39,.365]
        emit(groups,center,axes,[
            ([0,-.003,-depth*.5],[.242,.277,depth+.008],zinc),
            ([0,.051,.009],[.169,.078,.018],[.14,.15,.14]),
            ([0,.055,.02],[.13,.039,.007],[.032,.043,.045]),
            ([-.039,-.051,.008],[.092,.043,.011],[.66,.64,.55]),
            ([.065,-.051,.013],[.026,.026,.022],[.34,.077,.042]),
            ([0,-.163,-depth*.54],[.057,.052,.054],zinc)])
    print(f'[town12] 벽면 계량기 {len(meters)}개')


def prepare(groups, parts):
    windows = np.concatenate([p[t.reshape(-1,6)] for k,_,p,_,_,t in parts
                              if k in ('H_glass','H_glass_frost')])
    tree = cKDTree(windows.mean(1))
    clear_meters(parts,windows,tree)
    bodies = heaters = shortened = 0
    for i,(k,rgb,p,n,uv,t) in enumerate(parts):
        if k=='H_meter':
            meter_cases(groups,p,n,t)
        if k!='H_ac':
            continue
        p = p.copy()
        parts[i] = k,rgb,p,n,uv,t
        # 원본 상자는 앞·왼쪽·오른쪽·위·아래 다섯 면이다.
        boxes = t.reshape(-1,5,6)
        front = p[boxes[:,0]]
        w = np.linalg.norm(front[:,1]-front[:,0],axis=1)
        h = front[:,2,1]-front[:,0,1]
        for j in np.flatnonzero((abs(w-.8)<.001)|(abs(w-.48)<.001)):
            heater = w[j]<.5
            center = front[j].mean(0)
            out = n[boxes[j,0,0]]
            axes = np.stack([np.cross(UP,out),UP,out])
            hardware = []
            dark = [.115,.117,.11]
            zinc = [.34,.34,.31]
            if heater:
                heaters += 1
                # 벽에서 2 cm 떨어진 본체를 잡는 위·아래 고정판과 아래쪽 관 연결구
                for s in (-1,1):
                    hardware.append(([0,.318*s,-.245],[.36,.067,.045],zinc))
                    hardware.extend([([s*.105,-.36,-.195],[.061,.075,.067],dark),
                                     ([s*.105,-.65,-.201],[.034,.528,.036],zinc),
                                     ([s*.105,-.90,-.23],[.042,.042,.10],zinc),
                                     ([s*.105,-.90,-.246],[.077,.078,.018],dark)])
            else:
                bodies += 1
                # 받침이 바닥에 닿지 않는 비탈에서도 두 발을 모두 벽에 고정한다.
                for s in (-1,1):
                    x = s*.31
                    hardware.extend([([x,-.43,-.16],[.083,.037,.36],zinc),
                                     ([x,-.421,-.317],[.085,.538,.06],dark),
                                     ([x,-.347,-.137],[.073,.026,.297],dark)])
                # 가로대의 앞끝에서 뒤판으로 대각선 버팀쇠를 잇는다.
                brace = np.array([[1,0,0],[0,.6,.8],[0,-.8,.6]])@axes
                pivot = center+np.array([0,-.55,-.166])@axes
                emit(groups,pivot,brace,[([x,0,0],[.036,.39,.027],zinc) for x in (-.31,.31)])
                # 연결부, 곧은 관, 벽으로 들어가는 캡이 한 세트다.
                if not np.allclose(w[j+1:j+4],[.12,.08,.12],atol=.001):
                    raise ValueError('실외기 배관 순서 확인 필요')
                pipe = front[j+2].mean(0)
                side = (pipe-center)@axes[0]
                top = front[j+2,:,1].max()-center[1]
                local = (windows[tree.query_ball_point(pipe,4)]-center)@axes.T
                low,high = local.min(1),local.max(1)
                cross = (low[:,0]<side+.13)&(high[:,0]>side-.13)&(low[:,2]<-.29)&(high[:,2]>-.36)&(high[:,1]>0)
                if cross.any():
                    limit = max(.075,low[cross,1].min()-.19)
                    if limit<top:
                        cap = boxes[j+3].ravel()
                        tube = boxes[j+2].ravel()
                        p[cap,1] -= top-limit
                        p[tube,1] = np.minimum(p[tube,1],center[1]+limit)
                        top = limit
                        shortened += 1
                for y in np.arange(.22,top-.09,.85):
                    hardware.append(([side,y,-.296],[.093,.024,.096],zinc))
            # 판금 덮개와 하단 접합부
            hardware.extend([([0,h[j]/2,-.132],[w[j]+.016,.024,.299 if not heater else .279],[.69,.665,.61]),
                             ([0,-h[j]/2+.01,-.008],[w[j]+.005,.021,.049],zinc)])
            emit(groups,center,axes,hardware)
            plate(groups,center,axes,w[j],h[j],heater)
    # 새 관 뒤에 남는 원래의 단면 두 장과 덮개 밑에 숨은 팬·격자는 빼낸다.
    for i,(k,rgb,p,n,uv,t) in enumerate(parts):
        if k not in ('H_gutter','H_fan','H_grille'):
            continue
        a = p[t]
        height = np.ptp(a[:,:,1],axis=1)
        if k=='H_gutter':
            hide = abs(height-.7)<.001
        elif k=='H_fan':
            hide = height>.03
        else:
            q = p[t.reshape(-1,6)]
            width = np.linalg.norm(q[:,1]-q[:,0],axis=1)
            hide = ((abs(width-.46)<.001)|(abs(width-.16)<.001)).repeat(2)
        parts[i] = k,rgb,p,n,uv,t[~hide]
    print(f'[town12] 실외기 {bodies}대, 온수기 {heaters}대, 창 아래 배관 조정 {shortened}곳')


def plate(groups,center,axes,width,height,heater):
    # 기존 단순 팬과 격자의 앞쪽에 테두리가 접힌 금속판을 씌운다.
    a,b = width/2,height/2-.012
    ring = np.array([[-a,-b],[a,-b],[a,b],[-a,b]])
    local = np.vstack([np.column_stack([ring,np.full(4,-.003)]),
                       np.column_stack([ring*.979,np.full(4,.018 if not heater else .027)])])
    indices = [[4,5,6,4,6,7]]
    for i in range(4):
        j = (i+1)%4
        indices.append([i,j,j+4,i,j+4,i+4])
    q = local[np.array(indices).reshape(-1,3)]
    normal = np.cross(q[:,1]-q[:,0],q[:,2]-q[:,0])
    normal /= np.linalg.norm(normal,axis=1,keepdims=True)
    xyz = q.reshape(-1,3)
    seed = float(abs(center@[.73,1.13,2.71])%1)
    v = np.column_stack([xyz@axes+center,normal.repeat(3,axis=0)@axes,
                         xyz[:,:2],np.tile([seed,float(heater),0.],(len(xyz),1))])
    key = np.floor(center[[0,2]]/48).astype(int)
    groups[(*key,'Appliance')].append((v.astype('f'),np.arange(len(v))))
