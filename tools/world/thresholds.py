"""비탈 현관의 디딤돌. 보행면과 화면이 같은 삼각형을 사용한다."""
import numpy as np
import bath_path
import shop_steps
import porches
import summit
import west_view

UP = np.array([0.,1.,0.])
# 지도상 문 위치와 실제 벽 모서리 사이에 차이가 있어 H_door의 문턱 중앙과 바깥 방향을 쓴다.
ENTRIES = {
    'B2280': ([71.64022,36.5,-99.459755],[-.99994093,0,.01086937]),
    'B2379.2': ([224.18475,22.48,-156.32379],[-.9395571,0,.34239233]),
}


# 미닫이 중심과 도로 쪽 법선. 문턱을 올리고도 비탈 아래쪽에 남은 틈을 막는다.
SLOPE = {
    'B2271': ([63.47295,34.39,-89.95889],[.94398558,0,.32998675]),
    'B2359.1': ([150.62961,27.55,-120.22144],[-.78727615,0,.61660063]),
    'B2393': ([203.81718,15.92,-115.69176],[-.84122807,0,.54068047]),
}


# 위층 문 바로 아래로도 길이 지난다. 아랫길 높이 지도와 독립된 상판과 난간을 만든다.
# 문 중심, 바깥 법선, 왼쪽·오른쪽 끝, 깊이, 진입 방향, 아래 골목 검사 위치
UPPER = {
    'B2119': ([326.74503,20.19,-197.88574],[-.39560184,0,-.91842204],-1.57,.94,1.4,0,[.27,.5]),
    'B2272': ([72.98486,43.86,-121.50449],[.84870666,0,.52886385],-.69,1.48,1.06,1,[0,.58]),
    'B2331': ([124.95069,53.49,-172.80058],[-.7642432,0,.6449282],-1.17,.68,.77,-1,[.2,.4]),
}


def axes(front):
    return np.stack([np.cross(UP,front),UP,front])


def lower(kind, pos):
    pos = porches.recess(kind,pos)
    if kind in ('T_ground','T_terrace'):
        # LN135 윗참. B1972 문 앞 세 단을 가로지르는 집터와 흙의 공유 경계만 참 아래 묻는다.
        ids = np.flatnonzero((abs(pos[:,0]-181.6)<1.3)&(abs(pos[:,2]+262.2)<1.4))
        dx,h,dz = (pos[ids]-[184.08,45.15,-264.02]).T
        side,depth = .598*dx+.801*dz, .598*dz-.801*dx
        rim = ids[(side>-.67)&(side<.55)&(depth>2.8)&(depth<3.18)&(h<=.01)&(h>-.64)]
        pos = pos.copy()
        pos[rim,1] = 44.51
    if kind in ('W_kiso','W_kenchi','W_ishizumi'):
        # B1989 옆 옹벽의 갓과 양쪽 끝면을 함께 줄이고, 차도 쪽으로 비껴 나온 끝은 포장 밑에 묻는다.
        x,h,y = pos[:,0],pos[:,1],-pos[:,2]
        if kind=='W_ishizumi':
            tip = (abs(x-172.45)<.02)&(abs(y-229.34)<.02)&(abs(h-39.67)<.02)
            seam = (abs(x-171.89)<.03)&(abs(y-228.54)<.04)&(abs(h-39.67)<.02)
            pos = pos.copy()
            pos[tip,1] = 39.43
            pos[seam,1] = 39.56
        else:
            rim = ((abs(x-171.43)<.02)&(abs(y-227.46)<.02))|((abs(x-172)<.02)&(abs(y-227.53)<.02))
            pos = pos.copy()
            pos[rim,0] -= .097
            pos[rim,2] -= .81
    if kind=='T_ground':
        # 옛 골목 아래 남은 땅의 봉우리가 새 비탈을 뚫지 않게 한다.
        hit = (abs(pos[:,0]-123)<.01)&(abs(pos[:,2]+135.5)<.55)
        pos = pos.copy()
        pos[hit,1] = np.minimum(pos[hit,1],41.30)
        west_view.grade(pos)
    if kind=='W_kiso':
        # B2335 뒤 옹벽의 갓은 흙 밖으로 뻗은 1 m 폭 대신 벽 앞면에 맞춘다.
        x,h,y = pos[:,0],pos[:,1],-pos[:,2]
        rim = (abs(x-121.78)<.55)&(abs(y-144.55)<1.02)&(abs(h-45)<.13)
        rim &= abs((x-121.78)*.884+(y-144.54)*.468)<.045
        pos = pos.copy()
        pos[rim,0] -= .77
        pos[rim,2] += .405
        # LN126 첫 계단 아래와 LN135 맨 위 참. 꺾인 돌담 뒤의 1 m 덮개가 비탈을 뚫지 않도록
        # 바깥 꼭짓점만 벽 윗변에서 12 cm까지 당긴다. 공유 모서리는 함께 옮긴다.
        for tip, edge in [((243.697,262.246,35.04),(243.52,263.23)),
                          ((244.210,262.338,35.32),(244.02,263.32)),
                          ((245.436,263.067,35.74),(244.50,263.42)),
                          ((179.960,261.060,45.63),(179.94,262.06)),
                          ((179.440,261.050,45.95),(179.43,262.05)),
                          ((178.310,261.265,46.28),(178.93,262.05))]:
            end = np.array([tip[0],tip[2],-tip[1]])
            rim = (np.abs(pos-end)<.003).all(axis=1)
            pos[rim,0] = edge[0]+.12*(tip[0]-edge[0])
            pos[rim,2] = -edge[1]-.12*(tip[1]-edge[1])
    if kind=='R_conc_stair':
        # LN134 양 끝의 옆길보다 높은 계단 기초를 아래로 연장한다.
        x,h,y = pos[:,0],pos[:,1],-pos[:,2]
        lower_end = (abs(h-41.48)<.004)&(abs(x-124)<3)&(abs(y-137)<3)
        upper_end = (abs(h-55.10)<.004)&(abs(x-122)<3)&(abs(y-177)<3)
        pos = pos.copy()
        pos[lower_end,1] = 39.85
        pos[upper_end,1] = 53.45
    # 내리막 쪽은 참으로 받치고 오르막 쪽은 길과 흙을 같은 높이로 눌러 문 아래를 비운다.
    if kind in ('R_asphalt','R_informal','T_ground','W_ishizumi','T_terrace'):
        for key in ('B2359.1','B2393'):
            anchor,direction = SLOPE[key]
            near = np.flatnonzero((abs(pos[:,0]-anchor[0])<2)&(abs(pos[:,2]-anchor[2])<2))
            if not len(near):
                continue
            x,y,d = ((pos[near]-anchor)@axes(direction).T).T
            weight = np.clip((1.48-abs(x))/.58,0,1)*np.clip((1.19-d)/.58,0,1)
            mask = (d>-.1)&(y>-.09)&(y<.53)&(weight>0)
            if mask.any():
                pos = pos.copy()
                pos[near[mask],1] -= ((y+.09)*weight)[mask]

    # 아랫집 미닫이 앞을 가로막은 샛길과 그 옆 지면을 함께 내린다.
    if kind not in ('R_informal','T_ground','W_ishizumi'):
        return pos
    origin,front = ENTRIES['B2280']
    ids = np.flatnonzero((abs(pos[:,0]-origin[0])<3)&(abs(pos[:,2]-origin[2])<1.7))
    if not len(ids):
        return pos
    x,h,d = ((pos[ids]-origin)@axes(front).T).T
    amount = np.clip((2.37-d)/.77,0,1)*np.clip((1.25-abs(x))/.57,0,1)
    rise = np.clip((d-.83)*.23,0,.35)
    delta = np.maximum(0,h-rise+.055)*amount
    use = (d>-.08)&(h<.82)&(delta>0)
    out = pos.copy()
    out[ids[use],1] -= delta[use]
    return out


def slab(origin,front,left,right,start,end,level,depth=.63):
    # 1 cm 모따기. 높이가 다른 이웃 단 옆에서 속이 보이지 않도록 아래를 충분히 내린다.
    ring = np.array([[left,start],[left,end],[right,end],[right,start]])
    points = []
    for y,margin in [(level-depth,0),(level-.012,0),(level,.012)]:
        x,z = (ring + np.sign(ring.mean(0)-ring)*margin).T
        points.extend(np.column_stack([x,np.full(4,y),z]))
    faces = [[8,9,10],[8,10,11]]
    for i in range(8):
        j = (i+1)%4+4*(i//4)
        faces.extend([[i,j,j+4],[i,j+4,i+4]])
    tri = (np.asarray(points)@axes(front)+origin)[faces]
    n = np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0])
    n /= np.linalg.norm(n,axis=1,keepdims=True)
    v = tri.reshape(-1,3).astype('f')
    uv = np.asarray(points)[faces][:,:,[0,2]].copy()
    for i in range(2,len(faces)):
        local = np.asarray(points)[faces[i]]
        uv[i] = local[:,[0 if np.ptp(local[:,0])>np.ptp(local[:,2]) else 2,1]]
    return ('R_conc_stair',[.65,.62,.56],v,n.repeat(3,axis=0).astype('f'),
            (uv.reshape(-1,2)*.65).astype('f'),np.arange(len(v)).reshape(-1,3))


# LN119의 마지막 다섯 단을 낮은 골목 쪽으로 넓히고 아랫길 경사까지 세 단으로 잇는다.
LOW_TURN = np.array([145.45143,0,-106.434])
LOW_AXIS = np.array([.78282325,0,.62224413])
LOW_STEPS = [
    (-.16,.126,-.74,.69,25.407),(.126,.368,-.8,.55,25.243),
    (.368,.611,-.87,.45,25.079),(.611,.91,-.94,.31,24.915),
    (.91,1.19,-1.,.16,24.75),(1.19,1.48,-1.03,.04,24.57),
    (1.48,1.77,-1.06,-.06,24.39),(1.77,2.08,-1.06,-.06,24.21)]


def landings():
    yield from bath_path.steps(slab)
    yield from summit.paving(slab)
    for lo,hi,left,right,h in LOW_STEPS:
        yield slab(LOW_TURN,LOW_AXIS,left,right,lo-.022,hi,h,h-23.85)
    yield from shop_steps.surfaces(slab)
    yield from porches.surfaces(slab)
    a,n = SLOPE['B2271']
    yield slab(a,n,-1.05,.9,-.03,.99,-.045,1.06)
    yield slab(a,n,-1.62,-1.02,-.02,1.15,-.21,.95)
    a,n = SLOPE['B2359.1']
    yield slab(a,n,-.87,.87,-.035,.67,-.044,.88)
    a,n = SLOPE['B2393']
    yield slab(a,n,-.84,.86,-.035,.67,-.045,.93)
    yield slab(a,n,-.25,.86,.64,1.05,-.23,.84)
    a,n = ENTRIES['B2280']
    yield slab(a,n,-.835,.835,-.035,.89,.009)
    yield slab(a,n,-.61,.61,.862,1.44,.18)
    yield slab(a,n,-.61,.61,1.412,2.05,.35)
    a,n = ENTRIES['B2379.2']
    yield slab(a,n,-.69,.64,-.05,1.47,.016)


def trim(source,kind,pos,normals,tri):
    if source=='SM_Paths.glb' and kind=='R_conc_plain':
        # B2379.2의 이전 다리는 실제 문이 없는 창 아래에서 끝났다.
        origin,n = ENTRIES['B2379.2']
        q = (pos[tri]-origin)@axes(n).T
        old = ((q>[-1.89,-.21,-.28]) & (q<[-.53,.01,1.32])).all((1,2))
        # 비탈길과 어긋난 B2122의 옛 상판만 제거하고 새 계단을 놓는다.
        origin,n,*_ = porches.PORCHES['B2122']
        q = (pos[tri]-origin)@axes(n).T
        old |= ((q>[-2.14,-.21,-.21]) & (q<[-.44,.01,1.06])).all((1,2))
        # B1985의 원래 연결판은 실제 미닫이문 옆 집 모서리에 떠 있다.
        q = pos[tri]
        old |= ((q>[237.27,38.43,-281.2]) & (q<[238.48,38.67,-279.84])).all((1,2))
        return tri[~old]
    if source=='SM_Walls.glb' and kind in ('W_kenchi','W_kiso'):
        # 옛 덮개와 양 끝의 날개만 골라 걷어낸다. 아래층 다리 받침은 별도 메시다.
        q = pos[tri]
        old = ((q>[74.23,40.94,-122.11]) & (q<[76.74,44.61,-119.38])).all((1,2))
        return tri[~old]
    if source=='SM_Walls.glb' and kind=='W_ishizumi':
        # 이 집 뒤편은 이미 흙으로 채워져 있다. 비탈 위로 튀어나온 1 m 덮개만 걷어낸다.
        origin,n = ENTRIES['B2280']
        q = (pos[tri]-origin)@axes(n).T
        x,h,d = q.mean(1).T
        cap = (normals[tri[:,0],1]>.3)&(x> -4.05)&(x<0)&(d>.95)&(d<2.01)&(abs(h)<1.48)
        return tri[~cap]
    return tri


def abutment():
    # B2272의 위층 통로 양옆에만 남은 옹벽을 잇는다. 통로 밑면부터 아랫길 아래까지.
    origin,front,*_ = UPPER['B2272']
    _,tone,v,n,uv,t = slab(origin,front,.57,1.64,-.31,1.22,-.185,2.72)
    return 'W_kenchi',tone,v,n,uv,t


def upper_entries():
    for key,(origin,front,left,right,depth,access,below) in UPPER.items():
        # 도로 쪽을 열고 남은 양쪽 가장자리에만 난간을 둔다.
        a,b,end = left+.065,right-.065,depth-.065
        lines = []
        if access>=0:
            lines.append([(a,.10),(a,end)])
        if access<=0:
            lines.append([(b,.10),(b,end)])
        if access:
            # 위층 계단으로 이어지는 끝은 사람이 돌아설 수 있게 비운다.
            lines.append([(a+.38,end),(b,end)] if access<0 else [(a,end),(b-.47,end)])
        rail = []
        for line in lines:
            pts = []
            for x,d in line:
                px,h,pz = origin+np.array([x,.012,d])@axes(front)
                pts.append([px,-pz,h])
            rail.append(pts)
        deck = dict(at=origin,front=front,left=left,right=right,depth=depth,access=access,below=below)
        yield dict(lane=key,lips=[],rails=rail,entry=True,deck=deck)


def rails():
    yield from upper_entries()
    yield from shop_steps.rails()
    yield from porches.details()
    # 계단 단면과 같은 좌표계. 미닫이 앞에는 문 전체를 열 수 있게 기둥을 물린다.
    for key,(origin,front) in SLOPE.items():
        x = -.965 if key=='B2271' else .79
        outer = .9 if key=='B2271' else .59
        line = []
        for d in [.105,outer]:
            a,h,b = origin+np.array([x,-.045,d])@axes(front)
            line.append([a,-b,h])
        yield dict(lane=key,lips=[],rails=[line],entry=True)
    for key,(origin,front) in ENTRIES.items():
        basis = axes(front)
        def pt(x,y,z):
            a,h,b = origin+np.array([x,y,z])@basis
            return [round(a,4),round(-b,4),round(h,4)]
        if key=='B2280':
            lips = [pt(-.55,h,d)+pt(.55,h,d)+[front[0],-front[2]]
                    for d,h in [(.874,.18),(1.424,.35)]]
            line = [pt(-.54,.009,.685),pt(-.54,.35,1.85)]
        else:
            lips = []
            line = [pt(.57,.016,.16),pt(.57,.016,1.35)]
        yield dict(lane=key,lips=lips,rails=[line],entry=True)


def lining():
    # B2383 두 채가 만나는 모서리의 좁은 틈과 뒤뜰 옹벽의 얇은 윗단.
    for at,front,x0,x1,d0,d1,level,depth in [
            ([191.35,0,-101.125],[.18,0,.983666],-.067,.088,-.095,.058,18.58,5.69),
            ([190.61,0,-99.70],[-.9968,0,.0799],-.23,1.67,-.04,.085,13.17,.61),
            ([190.55,0,-99.87],[-.574,0,.819],-1.34,.067,-.029,.109,13.173,.61)]:
        _,_,v,n,uv,t = slab(at,front,x0,x1,d0,d1,level,depth)
        yield 'R_conc_plain',[.52,.51,.48],v,n,uv,t

    # B2231 맞은편 아래채의 평지붕을 뒤쪽 윗벽 안까지 물려 층 사이 틈을 막는다.
    _,_,v,n,uv,t = slab(porches.NARROW,porches.FRONT,.16,8.78,5.38,6.58,-4.205,.17)
    yield 'H_roof_flat',[.49,.48,.45],v,n,uv,t

    # 윗벽이 양 끝에서 짧아진 부분은 기존 벽 뒤로 조금 겹쳐서 닫는다.
    for x,u in [(.119,.64),(8.45,8.77)]:
        d,e = 6.156+.038*x,6.156+.038*u
        q = np.array([[u,-4.3,e],[x,-4.3,d],[x,-1.54,d],[u,-1.54,e]])@axes(porches.FRONT)+porches.NARROW
        normal = np.cross(q[1]-q[0],UP)
        normal /= np.linalg.norm(normal)
        uv = np.array([[u,0],[x,0],[x,2.76],[u,2.76]])
        yield 'H_wall_mortar_a',[.73,.73,.69],q.astype('f'),np.tile(normal,(4,1)).astype('f'),uv.astype('f'),np.array([[0,1,2],[0,2,3]])

    # B2379.2는 아래층과 위층의 윤곽이 다르다. 현관 뒤와 돌아 들어간 벽의 빈 부분을
    # 바깥 마감보다 2 cm 안쪽에서 닫아, 골목에서 아래층과 수면이 비치지 않게 한다.
    origin,n = ENTRIES['B2379.2']
    corners = [(-.97,-1.72),(-1.036,-.05),(2.57,-.05),(2.57,-1.25)]
    for low,high,key,rgb in [(-5.5,-.21,'H_found',[.51,.49,.45]),
                             (-.21,2.29,'H_wall_siding_a',[.73,.73,.69])]:
        for (x,d),(u,e) in zip(corners,corners[1:]):
            q = np.array([[x,low,d],[u,low,e],[u,high,e],[x,high,d]])@axes(n)+origin
            normal = np.cross(q[1]-q[0],UP)
            normal /= np.linalg.norm(normal)
            uv = np.array([[0,low],[np.hypot(u-x,e-d),low],[np.hypot(u-x,e-d),high],[0,high]])
            yield key,rgb,q.astype('f'),np.tile(normal,(4,1)).astype('f'),uv.astype('f'),np.array([[0,1,2],[0,2,3]])


def canopy(groups):
    # 위층 현관이 돌출된 만큼 지붕도 기존 벽 안까지 덮는다.
    from entries import emit
    origin,n = ENTRIES['B2379.2']
    basis = axes(n)
    angle = .081
    cs,sn = np.cos(angle),np.sin(angle)
    pitched = np.array([[1,0,0],[0,cs,sn],[0,-sn,cs]])@basis
    def panel(p,size,hex_color):
        return p,size,(np.array(list(bytes.fromhex(hex_color)))/255.)**2.2
    emit(groups,np.array(origin)+UP*2.36,pitched,[
        panel([.77,0,-.54],[3.91,.073,2.68],'4f6463'),
        panel([.77,-.054,.796],[3.95,.116,.064],'424e4e'),
        panel([-1.177,-.027,-.54],[.045,.091,2.68],'435453'),
        panel([2.717,-.027,-.54],[.045,.091,2.68],'435453'),
        *[panel([x,-.074,.364],[.044,.089,.805],'3c4d4a') for x in [-.91,.62,2.31]]])
    emit(groups,np.array(origin),basis,[
        panel([.77,2.292,-.076],[3.62,.142,.107],'535854'),
        panel([.77,2.314,-.925],[3.62,.134,1.698],'676a60'),
        panel([-.003,2.13,.021],[.308,.088,.124],'414b4b'),
        panel([-.003,2.115,.087],[.258,.043,.015],'e7d6ad')])


# B2272 현관 다리에서 LN011로 내려가는 쪽. 윗길의 포장 가장자리와 난간을 같이 쓴다.
HARBOR_RIM = [[74.37,122.30,44.01],[75.03,121.86,44.18],[75.42,121.46,44.33],
              [75.84,121.08,44.49],[76.06,120.71,44.30],[76.61,120.30,44.28]]


def harbor_wall():
    # 포장 밑으로 물린 윗면과 아랫마당에 박히는 앞면. 양 끝도 옆벽 속으로 접는다.
    edge = np.array(HARBOR_RIM,dtype='f')
    edge = edge[:,[0,2,1]]*[1,1,-1]
    along = np.gradient(edge,axis=0)
    inward = np.cross(UP,along)
    inward /= np.linalg.norm(inward,axis=1,keepdims=True)
    front = edge-inward*.125-UP*.037
    back = edge+inward*.36-UP*.13
    foot = front.copy()
    foot[:,1] = 40.86
    # 계단 옆면과 현관 받침 속까지 감싼다.
    end = np.array([[74.19,43.78,-121.59],[76.98,44.21,-120.12]])
    base = end.copy()
    base[:,1] = 40.86
    quads = []
    for i in range(len(edge)-1):
        quads.append([front[i],foot[i],foot[i+1],front[i+1]])
        quads.append([front[i],front[i+1],back[i+1],back[i]])
    quads.extend([[end[0],base[0],foot[0],front[0]],[front[-1],foot[-1],base[1],end[1]]])
    tris = np.array(quads,dtype='f')[:,[0,1,2,0,2,3]].reshape(-1,3,3)
    n = np.cross(tris[:,1]-tris[:,0],tris[:,2]-tris[:,0])
    n /= np.linalg.norm(n,axis=1,keepdims=True)
    v = tris.reshape(-1,3)
    yield 'W_ishizumi',[.54,.51,.48],v,n.repeat(3,axis=0),v[:,[0,1]],np.arange(len(v)).reshape(-1,3)


def harbor_rail(lips):
    # 아랫마당으로 건너갈 수 있는 높이에서 끝낸다.
    edge = []
    for lip in lips:
        a,b = np.array(lip[:2]),np.array(lip[3:5])
        p = a+(b-a)*(.098/np.linalg.norm(b-a))
        edge.append([*p,lip[2]])
    # 16~19번째 코 사이는 옆마당으로 들어가는 길이다.
    for path in [HARBOR_RIM+edge[:15],edge[19:]]:
        yield np.round(path,4).tolist()
