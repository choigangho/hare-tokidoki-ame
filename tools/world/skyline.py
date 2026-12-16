"""수로에서 보이는 지붕선. 지도상 건물의 축과 꼭대기를 기준으로 옥상 구조물을 얹는다."""
import numpy as np


def rooftop_details(mesh,eave,u,v,floors,area,skip=None):
    a = np.linalg.norm(u,axis=1)
    b = np.linalg.norm(v,axis=1)
    dist = np.hypot(eave[:,0]-176,eave[:,2])
    flat = (floors>=3)|(area>=230)
    rng = np.random.default_rng(597)
    indices = np.flatnonzero(flat&(dist<810)&(a>3.2)&(b>2.8))
    # 여덟 꼭짓점으로 그리는 옥탑·환기구. 외벽·지붕과 같은 칸에 묶는다.
    blocks = []
    for i in indices:
        w,d = a[i],b[i]
        cream = rng.choice([[.76,.73,.66],[.68,.67,.62],[.74,.76,.74]])
        edge = [.39,.44,.46]
        metal = [.46,.57,.59]

        def box(x,y,z,sx,sy,sz,color):
            blocks.append((i,[x,y,z],[sx,sy,sz],color))

        # 벽 가장자리에서 물러난 옥탑과 돌출된 물끊기.
        x = w*rng.choice([-.48,.48])
        z = d*rng.choice([-.38,.38])
        size = min(4.6,.79*w)
        depth = min(3.8,.85*d)
        high = rng.uniform(2.15,3.04)
        if floors[i]>=3:
            box(x,high*.5-.05,z,size,high+.1,depth,cream)
            box(x,high+.085,z,size+.27,.17,depth+.27,edge)
            if dist[i]<440:
                box(x,1.07,z+depth*.5,1.04,2.15,.11,edge)
                if rng.random()<.52:
                    box(x+.31,high+1.53,z,.094,2.9,.094,edge)
        if dist[i]<480:
            box(0,-.085,0,2*w+.36,.31,2*d+.36,edge)
            box(0,.078,0,2*w+.18,.08,2*d+.18,cream)
        if area[i]>145:
            count = min(6,max(1,int(w/3)))
            for j in range(count):
                at = (j-(count-1)*.5)*2.6
                box(at,.56,-z,1.82,1.19,1.31,metal)
                box(at,1.16,-z,1.92,.13,1.42,edge)
        if area[i]>350 and floors[i]<3:
            # 해안 창고의 긴 채광 지붕
            box(0,.57,0,1.62*w,1.21,1.15,edge)
            box(0,1.25,0,1.65*w,.18,1.62,cream)
    # 다른 지역의 옥상 난수 순서를 유지한 뒤 근경으로 교체한 집을 뺀다.
    if skip is not None:
        blocks = [b for b in blocks if not skip[b[0]]]
    if not blocks:
        return
    ids,offset,size,tint = map(np.asarray,zip(*blocks))
    corners = np.array([[-1,-1,-1],[1,-1,-1],[1,-1,1],[-1,-1,1],
                        [-1,1,-1],[1,1,-1],[1,1,1],[-1,1,1]])*.5
    basis = np.stack([u[ids]/a[ids,None],np.tile([0,1,0],(len(ids),1)),v[ids]/b[ids,None]],axis=1)
    p = eave[ids,None]+(offset[:,None]+corners*size[:,None])@basis
    faces = [[0,4,5],[0,5,1],[1,5,6],[1,6,2],[2,6,7],[2,7,3],[3,7,4],[3,4,0],[4,7,6],[4,6,5],[0,1,2],[0,2,3]]
    triangles = (np.arange(len(ids))[:,None,None]*8+faces).reshape(-1,3)
    uv = np.tile([3.,0.],(len(ids)*8,1))
    mesh(p.reshape(-1,3),triangles,tint.repeat(8,axis=0),uv)
    print('[town12] 수로 주변 옥상',len(indices),'곳',len(ids),'부재')


def pitched_roofs(mesh,eave,ridge,u,v,axis,hip,colors):
    """가까운 집의 처마를 벽 너머까지 같은 경사로 연장하고 끝판과 용마루를 닫는다."""
    up = np.array([0.,1.,0.])
    a = np.linalg.norm(u,axis=1)[:,None]
    b = np.linalg.norm(v,axis=1)[:,None]
    over = np.minimum(.36,.094*b)
    du = u/a*over
    dv = v/b*over
    low = eave-(ridge-eave)*over/b
    edge = axis+du*(~hip[:,None])
    U,V = u+du,v+dv
    shell = np.stack([low-U-V,low+U-V,low+U+V,low-U+V,ridge-edge,ridge+edge],axis=1)
    top = shell+.145*up
    trim = colors*.73

    def emit(points,faces,tint,kind=3.):
        n,m,_ = points.shape
        if not n:
            return
        triangles = (np.arange(n)[:,None,None]*m+faces).reshape(-1,3)
        uv = np.full((n,m,2),kind)
        uv[:,:,1] = points[:,0:1,1]-points[:,:,1]
        mesh(points.reshape(-1,3),triangles,tint.repeat(m,axis=0),uv.reshape(-1,2))

    for four in (False,True):
        use = hip==four
        roof = [[0,4,5],[0,5,1],[4,3,2],[4,2,5]]
        if four:
            roof.extend([[1,5,2],[3,4,0]])
        emit(top[use],roof,colors[use],2.25)
        emit(shell[use],np.array(roof)[:,::-1],trim[use])
        rim = [0,1,2,3,0] if four else [0,1,5,2,3,4,0]
        sides = []
        for i,j in zip(rim,rim[1:]):
            sides.extend([[i,i+6,j+6],[i,j+6,j]])
        emit(np.concatenate([shell[use],top[use]],axis=1),sides,trim[use])

    # 용마루의 양 끝도 막아 비스듬히 본 집에서 하늘이 새지 않게 한다.
    cap = ridge+.132*up
    lip = v/b*np.minimum(.135,b*.09)
    beam = np.stack([cap-edge-lip,cap+edge-lip,cap+edge+lip,cap-edge+lip,
                     cap-edge+.18*up,cap+edge+.18*up],axis=1)
    emit(beam,[[0,4,5],[0,5,1],[4,3,2],[4,2,5],[1,5,2],[3,4,0]],colors*.85)
    print('[town12] 경사 지붕 처마와 용마루',len(eave),'채')
