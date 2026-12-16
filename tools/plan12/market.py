"""바닷길의 셔터와 차양을 실제 벽면 좌표로 교체한다. 옆문과 기존 계단은 남긴다."""
import numpy as np

# 가게 중심을 찾기 위한 지도 위치. 높이, 폭, 기울기는 원본 삼각형에서 얻는다.
SHOPS = {'citrus': (266.54,66.01), 'cloth': (263.63,64.43),
         'books': (269.11,41.54), 'clay': (271.49,47.53), 'boat': (272.34,43.37),
         'laundry': (318.24,42.78), 'bells': (314.44,52.87), 'mural': (311.58,55.25)}


def fronts(parts):
    _,_,p,n,_,t = next(part for part in parts if part[0]=='H_sf_shutter')
    q = p[t.reshape(-1,6)]
    width = np.linalg.norm(q[:,1]-q[:,0],axis=1)
    bottom = q[:,:,1].min(1)
    center = q.mean(1)
    ids = np.flatnonzero((width>2.6)&(np.ptp(q[:,:,1],axis=1)>2.2))
    result = []
    for key,xy in SHOPS.items():
        match = ids[np.linalg.norm(center[ids,::2]*[1,-1]-xy,axis=1)<.08]
        if len(match)!=1:
            raise ValueError(f'{key} 가게 셔터 위치 확인 필요')
        i = match[0]
        at = center[i].copy()
        at[1] = bottom[i]
        result.append(dict(shop=key,at=at.tolist(),width=float(width[i]),normal=n[t[2*i,0]].tolist()))
    return result


def port_front(kind,p,t):
    # B2297.3 비탈의 국숫집과 옆 셔터. 문설주와 셔터 상자는 두고 차양 받침만 걷는다.
    if kind not in ('H_sf_sign','H_sf_stripe','H_frame','H_sf_noren'):
        return t
    along = np.array([-6.7,0.,8.21])
    along /= np.linalg.norm(along)
    up = np.array([0.,1.,0.])
    x,h,d = ((p-[39.38,23.9,-84.02])@np.array([along,up,np.cross(along,up)]).T).T
    if kind=='H_sf_noren':
        mask = (x>3.73)&(x<4.98)&(h>1.34)&(h<1.96)&(d>.04)&(d<.05)
    else:
        mask = (x>5.39)&(x<10.51)&(h>2.19)&(h<2.66)&(d>-.01)&(d<.97)
        if kind=='H_frame':
            mask &= ((x>5.52)&(x<5.57))|((x>10.32)&(x<10.37))
    return t[~mask[t].all(1)]


def downhill_wall(kind,p,t):
    # B2297.2에서 도로 아래에 잠긴 출입구와 셔터를 걷고, 계단이 붙은 오른쪽 문만 남긴다.
    if kind not in ('H_frame','H_sf_sign','H_sf_stripe','H_sf_shutter','H_sf_noren','H_sf_wood','H_door'):
        return t
    front = np.array([-.935866,0.,-.352356])
    up = np.array([0.,1.,0.])
    x,h,d = ((p-[24.89636,18.65,-62.57882])@np.array([np.cross(up,front),up,front]).T).T
    limit = .47 if kind in ('H_frame','H_sf_sign','H_sf_stripe') else -.46
    old = (x> -7.46)&(x<limit)&(h>-.06)&(h<2.66)&(d>-.05)&(d<.37)
    if kind=='H_frame':
        old &= (x<-.46)|(h>2.19)
    return t[~old[t].all(1)]


def link_front(kind,p,t):
    # 샛계단 아래 B2295의 도로에 잠긴 셔터, B2290의 난간 뒤 천막.
    if kind not in ('H_sf_shutter','H_sf_stripe','H_sf_sign','H_frame'):
        return t
    up = np.array([0.,1.,0.])
    for origin,front in [([13.24944,12.35,-54.98223],[-.756493,0.,-.654002]),
                         ([7.4536,10.65,-56.78227],[.239214,0.,-.970967])]:
        x,h,d = ((p-origin)@np.array([np.cross(up,front),up,front]).T).T
        if origin[0]>10:
            low = (x> -3.46)&(x<.46)&(d>-.05)&(d<.3)&(h>-.01)&(h<2.66)
            if kind=='H_frame':
                low &= (x<-.45)|(h>2.19)
        else:
            if kind not in ('H_sf_stripe','H_sf_sign'):
                continue
            low = (x> -5.02)&(x<.46)&(d>-.05)&(d<.03)&(h>2.60)&(h<2.66)
        t = t[~low[t].all(1)]
    return t


def coffee_front(kind,p,t):
    # B2254. 기존 외벽은 충돌·그림자 계산까지 유지하고 렌더링 때만 아래층을 걷는다.
    if kind not in ('H_wall_mortar_a','H_frame','H_glass','H_door','H_trim','H_sf_mortar',
                    'H_sf_copper','H_sf_shutter','H_sf_awning','H_sf_wood','H_sf_sign',
                    'H_sf_noren','H_roof_kawara_a'):
        return p,t
    axis = np.array([6.08,0.,-8.53])
    axis /= np.linalg.norm(axis)
    up = np.array([0.,1.,0.])
    x,h,d = ((p-[15.09,20.1,-83.66])@np.array([axis,up,np.cross(axis,up)]).T).T
    near = (x>-.04)&(x<10.55)&(h>-.06)&(h<9.46)&(d>-.005)&(d<.40)
    faces = near[t].all(1)
    if not faces.any():
        return p,t
    low = h<4.74
    keep = ~(faces & low[t].all(1))
    # 윗층으로 이어지는 구리판과 회벽은 상인방까지 줄인다. 옆벽의 공유 정점은 그대로 둔다.
    across = faces & keep & low[t].any(1)
    if across.any():
        cut = np.intersect1d(t[across],np.flatnonzero(low))
        if np.intersect1d(t[~faces],cut).size:
            raise ValueError('B2254 모서리 정점 공유 확인')
        p = p.copy()
        p[cut,1] = 24.84
    return p,t[keep]


def orchard_back(kind,p,t):
    """B2263 과수원 쪽 벽은 폭 1 m 남짓인 옹벽 틈. 가게 네 칸의 앞면만 걷는다."""
    if not kind.startswith('H_sf_') and kind not in (
            'H_frame','H_door','H_glass','H_glass_frost','H_roof_kawara_a'):
        return t
    axis = np.array([-17.,0.,-10.63])
    width = np.linalg.norm(axis)
    axis /= width
    up = np.array([0.,1.,0.])
    x,y,d = ((p-[82.17,46.4,-131.84])@np.array([axis,up,np.cross(axis,up)]).T).T
    local = (x>.05)&(x<width-.05)&(d>-.003)&(d<.98)&(y>.35)&(y<6.86)
    if kind=='H_roof_kawara_a':
        local &= (y>2.84)&(y<3.02)
    return t[~local[t].all(1)]


def replace(parts):
    shops = fronts(parts)
    # 가게가 있는 두 골목을 먼저 추린 뒤 각 셔터의 로컬 좌표로 판정한다.
    area = np.array([s["at"] for s in shops])
    for kind,col,p,n,uv,t in parts:
        t = orchard_back(kind,p,t)
        t = port_front(kind,p,t)
        t = downhill_wall(kind,p,t)
        t = link_front(kind,p,t)
        p,t = coffee_front(kind,p,t)
        if kind in ('H_sf_sign','H_sf_stripe','H_frame','H_sf_shutter'):
            mid = p[t].mean(1)
            x,h,z = mid.T
            lo = area.min(0)-[4,.1,4]
            hi = area.max(0)+[4,2.7,4]
            local = np.flatnonzero((x>lo[0])&(x<hi[0])&(z>lo[2])&(z<hi[2])&(h>lo[1])&(h<hi[1]))
            keep = np.ones(len(t),bool)
            for shop in shops:
                front = shop['normal']
                side = np.cross([0,1,0],front)
                a,y,d = ((mid[local]-shop['at'])@np.array([side,[0,1,0],front]).T).T
                w = shop['width']*.5
                # 계단처럼 분리된 세 장의 천과 낡은 받침쇠는 옆문 위까지 함께 걷는다.
                canopy = (a> -w-.102)&(a<w+1.002)&(y>2.19)&(y<2.66)&(d>-.032)&(d<.94)
                shutter = (abs(a)<w+.051)&(y>-.001)&(y<2.26)&(d>-.032)&(d<.032)
                if kind=='H_frame':
                    canopy &= d>.035
                if kind not in ('H_frame','H_sf_shutter'):
                    shutter[:] = False
                keep[local[canopy|shutter]] = False
            t = t[keep]
        # B2376의 낮은 출입문과 격자, 천만 교체한다. 기와 차양과 바깥 파풍판은 남긴다.
        if kind in ('H_sf_wood','H_sf_noren','H_door','H_frame'):
            x,y,z = (p[t]-[201.85,20.05,-150.48]).mean(1).T
            along = -x-.007112*z
            depth = .007112*x-z
            top = 2.48 if kind=='H_frame' else 2.96
            front = ((along>-.01)&(along<7.05)&(depth>-.002)&(depth<.405)&(y>.36)&(y<top))
            if front.any():
                print('[town12] 레몬밭 과자점 기존 앞면 교체',kind,front.sum())
                t = t[~front]
        if len(t):
            yield kind,col,p,n,uv,t


def orchard_awnings(kind,pos,normal,triangles,color):
    """과수원 아래 B2262. 계단식 차양 세 판을 한 경사로 잇는다."""
    mid = pos[triangles].mean(1)
    x,y,z = mid.T
    near = (x>62)&(x<91)&(z>-153)&(z<-127)
    p,n = pos.copy(),normal.copy()
    colors = np.broadcast_to(color,(len(pos),3)).copy()
    top,stripe = 53.4,[.29,.438,.426]
    # 이 두 처마는 깊이 95 cm. 원본의 판은 깊이 방향으로 1 cm 겹친다.
    band = near&(y<top+.005)&(y>top-.224)
    panels = triangles[band].reshape(-1,30)
    front = normal[panels[:,0]]
    depth = np.einsum('ijk,ik->ij',pos[panels],front)
    if not (np.allclose(np.ptp(depth,axis=1),.95/3+.01,atol=.001)
            and np.allclose(np.ptp(pos[panels,1],axis=1),.04,atol=.001)):
        raise ValueError('레몬밭 아래 차양 단면 확인 필요')
    fraction = (depth-depth.min(1,keepdims=True))/(.95/3+.01)
    p[panels] -= front[:,None,:]*(.01*fraction[:,:,None])
    p[panels,1] -= .09*fraction
    slope = normal[panels]+normal[panels,1,None]*front[:,None,:]*(.27/.95)
    n[panels] = slope/np.linalg.norm(slope,axis=2,keepdims=True)
    cloth = stripe if kind=='H_sf_stripe' else [.768,.73,.624]
    colors[panels] = np.power(cloth,2.2)
    if kind=='H_sf_sign':
        hem = triangles[near&(y>top-.361)&(y<top-.224)]
        colors[hem] = np.power(stripe,2.2)*.76
    return p,n,colors
