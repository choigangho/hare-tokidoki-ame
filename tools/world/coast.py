"""바깥 10 m 표고와 건물 방향을 낮은 해상도의 원경으로 묶는다. 좌표는 v11과 같다."""
from pathlib import Path
from collections import defaultdict
import numpy as np
import rail_east
from scipy.ndimage import map_coordinates

DATA = Path(__file__).parent/'data'


def blend_border(pos,tris):
    """옛 지형이 경계 높이를 400 m 반복하며 원경의 시가지를 덮지 않게 한다."""
    x,_,nz = pos.T
    distance = np.maximum.reduce([-40-x,x-380,nz-40,-nz-340])
    # 표고 격자 두 칸만 겹친다. 마지막 줄은 바깥 지형 아래로 넣는다.
    keep = distance[tris].max(1)<=20
    edge = (distance>0)&(distance<=20)
    grid = np.load(DATA/'coast.npz')
    xy = [(-nz[edge]-grid['y'][0])/10,(x[edge]-grid['x'][0])/10]
    target = map_coordinates(grid['h'].astype(float)*.1,xy,order=1)
    target -= 4*np.clip(1-distance[edge]/45,0,1)+.65
    out = pos.copy()
    out[edge,1] += (target-out[edge,1])*(distance[edge]/20)
    out[:,1] = rail_east.grade(x,-nz,out[:,1])
    return out,tris[keep]


def harbor_ground(x,y,z,lots):
    """10 m 표고에서 빠진 물가의 건물 아래와 육지 사이만 이어 준다."""
    from scipy.spatial import cKDTree
    from skimage.draw import polygon
    from shapely.geometry import MultiPoint
    land = np.argwhere(z>1.0)
    nearest = cKDTree(land)
    out = z.copy()
    for cx,cy,a,b,width,area in lots:
        u = np.array([a,b])*.46
        v = np.array([-b,a])*.46*width/np.hypot(a,b)
        corners = np.array([s*u+t*v for s,t in [(1,1),(-1,1),(-1,-1),(1,-1)]])
        center = np.array([cx-x[0],cy-y[0]])/10
        coords = center+corners/10
        if map_coordinates(z,coords.T[::-1],order=1).min()>1:
            continue
        # 바다로 돌출된 선착장 건물은 육지로 향하는 좁은 사다리꼴로 받친다.
        anchor = land[nearest.query(center[::-1])[1]][::-1]
        points = np.vstack([coords,anchor+[.55,0],anchor-[.55,0],anchor+[0,.55],anchor-[0,.55]])
        outline = MultiPoint(points).convex_hull.buffer(.93,join_style='mitre')
        xx,yy = outline.exterior.xy
        j,i = polygon(np.asarray(yy),np.asarray(xx),shape=z.shape)
        out[j,i] = np.maximum(out[j,i],1.15)
    return out


def island_bank(mesh,x,y,z,island):
    """맞은편 섬의 수로를 향하는 해안선. 안벽의 아래쪽을 물에 잠그고 뒤쪽을 육지로 잇는다."""
    from skimage.measure import find_contours
    from shapely.geometry import LineString
    for contour in find_contours(np.where(island,z,-2.),.46):
        if len(contour)<20:
            continue
        # 표고 격자의 짧은 꺾임은 덜어내되 좁은 내항의 양쪽 둑은 보존한다.
        line = LineString(contour[:,::-1]*10+[x[0],y[0]]).simplify(1.05)
        xy = np.asarray(line.coords)
        lengths = np.linalg.norm(np.diff(xy,axis=0),axis=1)
        if not np.all(lengths>0):
            continue
        outward = np.diff(xy,axis=0)[:,::-1]*[1,-1]/lengths[:,None]
        miter = np.vstack((outward[0],outward[:-1]+outward[1:],outward[-1]))
        miter /= np.maximum(.85,np.sum(miter*np.vstack((outward,outward[-1])),axis=1))[:,None]
        mid = (xy[:-1]+xy[1:])*.5
        keep = (mid[:,0]>125)&(mid[:,0]<1180)&(mid[:,1]>-420)&(mid[:,1]<16)
        if not keep.any():
            continue
        # 상단의 밝은 갓돌과 물때 띠. 안쪽 비탈은 포장 아래로 묻는다.
        section = [(.78,-1.,.24),(.67,.75,.32),(.52,1.62,.47),(.65,1.64,.72),
                   (.65,1.92,.75),(-.38,1.92,.64),(-3.55,1.77,.48),(-5.8,-.35,.33)]
        rows = []
        for offset,height,_ in section:
            px,py = (xy+miter*offset).T
            rows.append(np.stack((px,np.full_like(px,height),-py),axis=1))
        strip = np.stack(rows,axis=1)
        n = len(section)
        starts = np.flatnonzero(keep)[:,None]*n+np.arange(n-1)
        faces = (starts[:,:,None]+[0,n,n+1,0,n+1,1]).reshape(-1,3)
        colors = np.asarray(section)[:,2:]*[1.,.994,.933]
        mesh(strip.reshape(-1,3),faces,np.tile(colors,(len(xy),1)),np.tile([3.,0.],(strip.size//3,1)))


def forest(mesh,x,y,z,lots,island,western=False):
    """맞은편 능선의 수관. 집과 해안은 비우고 전경에 보일 봉우리만 입체화한다."""
    from scipy.spatial import cKDTree
    rng = np.random.default_rng(283)
    xx,yy = np.meshgrid(x,y)
    candidates = island&(z>7)&(np.hypot(xx-160,yy-50)<1430)
    if western:
        # 북서쪽 능선은 봉우리와 사면의 볼록한 부분만 입체화한다.
        from scipy.ndimage import gaussian_filter, maximum_filter
        rng = np.random.default_rng(431)
        hill = gaussian_filter(z,1.25)
        ridge = maximum_filter(hill,7)-hill
        islands = gaussian_filter(rng.random(z.shape),1.4)
        candidates = (xx<-65)&~island&(yy>=-260)&(z>17)&(np.hypot(xx-110,yy-140)<1480)
        candidates &= (ridge<3.8)|(islands>.53)
    pts = np.column_stack([xx[candidates],yy[candidates]])+rng.uniform(-4.8,4.8,(candidates.sum(),2))
    # 수로 바로 건너편은 낮은 산의 윤곽이 크게 보여 작은 수관을 두 배 밀도로 놓는다.
    def close_bank(a,b):
        return (a>140)&(b> -510)&(b<60)&(a<1020)
    if not western:
        px,py = np.meshgrid(np.arange(140,1020,6.5),np.arange(-510,60,6.5))
        patch = np.column_stack([px.ravel(),py.ravel()])
        patch = patch+rng.uniform(-2.9,2.9,patch.shape)
        coords = [(patch[:,1]-y[0])/10,(patch[:,0]-x[0])/10]
        keep = map_coordinates(island,coords,order=0)&(map_coordinates(z,coords,order=1)>4.25)
        pts = np.vstack([pts[~close_bank(*pts.T)],patch[keep]])
    nearest = cKDTree(lots[:,:2])
    d,i = nearest.query(pts)
    keep = d>np.clip(np.sqrt(lots[i,5])*.62+6,10,45)
    pts = pts[keep]
    h = map_coordinates(z,[(pts[:,1]-y[0])/10,(pts[:,0]-x[0])/10],order=1)
    inland = h>(6.5 if western else 4.25)
    pts,h = pts[inland],h[inland]
    origin = np.column_stack([pts[:,0],h,-pts[:,1]])
    count = len(pts)
    # 아래는 땅속에 묻고 각 군락의 가장 밝은 꼭대기는 한쪽으로 비껴 놓는다.
    theta = np.arange(5)*np.pi*.4+rng.random((count,1))*6.28
    radius = rng.uniform(6.4,10.5,(count,1))
    scale = np.ones((count,1))
    if not western:
        scale[close_bank(*pts.T)] = .68
        scale *= np.clip((h[:,None]+7.)/14.,.76,1.)
    radius *= scale
    ring = np.stack([np.cos(theta)*radius,rng.uniform(-3.8,-1.5,theta.shape),np.sin(theta)*radius],axis=2)
    crown = ring*[.68,0,.68]
    crown[:,:,1] = rng.uniform(2.6,4.4,theta.shape)*scale
    apex = rng.uniform([-1.8,4.35,-1.8],[1.8,6.15,1.8],(count,1,3))
    apex *= scale[:,:,None]
    p = origin[:,None]+np.concatenate([ring,crown,apex],axis=1)
    faces = []
    for j in range(5):
        k = (j+1)%5
        faces.extend([[j,j+5,k],[k,j+5,k+5],[j+5,10,k+5]])
    faces = (np.arange(count)[:,None,None]*11+faces).reshape(-1,3)
    # 능선마다 한 덩어리씩 햇살을 받도록 수관 색을 연속적으로 바꾼다.
    from scipy.ndimage import gaussian_filter
    field = gaussian_filter(rng.standard_normal(z.shape),2.8)
    tone = map_coordinates(field,[(pts[:,1]-y[0])/10,(pts[:,0]-x[0])/10],order=1)
    tone = np.clip(.47+tone*2.3+rng.uniform(-.18,.18,count),0,1)[:,None,None]
    tint = [.16,.29,.236]+tone*[.23,.196,.024]
    # 빛을 받는 쪽의 윗잎과 아래쪽 그늘을 잇는다. 멀리서 삼각형 단면이 튀지 않게 한다.
    colors = tint*np.repeat([.48,1.,1.18],[5,5,1])[None,:,None]
    colors[:,5:10] *= (1.+.13*np.cos(theta-1.08))[:,:,None]
    if not western:
        from shipyard import clear_aprons
        keep = clear_aprons(pts)
        faces = faces.reshape(count,-1,3)[keep].reshape(-1,3)
        pts = pts[keep]
    mesh(p.reshape(-1,3),faces,colors.reshape(-1,3),np.tile([4.,0.],(count*11,1)))
    print('[town12]', '북서 능선' if western else '맞은편', '수관',len(pts),'곳')
    return pts


def water_relief(dest, x, y, ground, ridge, crowns):
    """수면 반영용 10m 높이 지도. 지붕과 수관은 같은 칸의 지형 위에 얹는다."""
    import struct, zlib
    surface = ground.copy()
    def raise_at(east, north, height):
        col = np.rint((east-x[0])/10).astype(int)
        row = np.rint((north-y[0])/10).astype(int)
        use = (col>=0)&(col<len(x))&(row>=0)&(row<len(y))
        np.maximum.at(surface,(row[use],col[use]),height[use])
    raise_at(ridge[:,0], -ridge[:,2], ridge[:,1])
    for east, north in (points.T for points in crowns):
        base = map_coordinates(ground,[(north-y[0])/10,(east-x[0])/10],order=1)
        raise_at(east,north,base+5.)
    data = np.clip(np.rint(surface-.25),0,255).astype('u1')
    dest.write_bytes(struct.pack('<4sII',b'RF12',len(x),len(y))+zlib.compress(data.tobytes()))


def west_garden(trees):
    """보행 범위 밖 성토 비탈. 높은 쪽에는 나무, 발치에는 관목과 여름풀을 심는다."""
    import json
    grid = np.load(DATA/'coast.npz')
    plants = json.loads(trees.read_text())
    rng = np.random.default_rng(863)
    for side,stop in [(0,49),(1,-19)]:
        for t in np.arange(-37,stop,.65):
            if 9<t<14 or 29<t<32:
                continue
            depth = rng.uniform(1.1,5.6)
            x,y = (-40+depth,t) if side==0 else (t,-40+depth)
            gap = min(x+40,y+40)
            xy = [[(y-grid['y'][0])/10],[(x-grid['x'][0])/10]]
            h = map_coordinates(grid['h'].astype(float)*.1,xy,order=1)[0]-4
            base = h+(1.85-h)*gap/10
            kind,scale = 'shrub',rng.uniform(.81,1.48)
            if depth<3 and rng.random()<.16:
                kind,scale = rng.choice(['kaki','kusu','sakura']),rng.uniform(.62,.86)
            elif depth>4.5:
                kind,scale = 'ajisai',rng.uniform(1.05,1.57)
            plants.append([kind,round(x,3),round(base-.12,3),round(-y,3),round(scale,3),round(rng.uniform(-3.14,3.14),3)])
    trees.write_text(json.dumps(plants,separators=(',',':')))


def coast(build_glb, dest):
    grid = np.load(DATA/'coast.npz')
    x,y = grid['x'],grid['y']
    heights = grid['h'].astype(float)*.1
    rng = np.random.default_rng(332)
    groups = defaultdict(list)

    def mesh(p, triangles, tint, uv=None, material="Coast"):
        tri = p[triangles]
        norm = np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0])
        norm /= np.maximum(1.e-8,np.linalg.norm(norm,axis=1)[:,None])
        key = np.floor(tri.mean(1)[:,[0,2]]/420).astype(int)
        code = key[:,0]*100+key[:,1]
        order = np.argsort(code)
        for ids in np.split(order,np.flatnonzero(np.diff(code[order]))+1):
            if not len(ids):
                continue
            pts = tri[ids].reshape(-1,3)
            colors = tint[triangles[ids]].reshape(-1,3)
            coords = np.zeros((len(pts),2)) if uv is None else uv[triangles[ids]].reshape(-1,2)
            verts = np.column_stack((pts,norm[ids].repeat(3,axis=0),coords,colors**2.2))
            groups[(*key[ids[0]],material)].append((verts.astype('f'),np.arange(len(verts))))

    # 원래 DEM 경계에서 연장한 빈 바탕과 겹치지 않도록 이음부를 서서히 낮춘다.
    xx,yy = np.meshgrid(x,y)
    outside = np.maximum.reduce([-40-xx,xx-380,-40-yy,yy-340])
    z = heights.copy()
    z -= 4*np.clip(1-outside/45,0,1)
    z += np.clip((z-12)/23,0,1)*rng.uniform(0,3,z.shape)
    lots = np.load(DATA/'coast_lots.npz')['lots']
    z = harbor_ground(x,y,z,lots)
    z = rail_east.grade(xx,yy,z,coarse=True)
    # 수리장 동쪽 두 가옥의 자동 기초가 정박한 배 밑까지 돌출된다. 별도 안벽으로 받친다.
    z[(xx>=370)&(xx<=390)&(yy>=-280)&(yy<=-260)] = -2.
    # 서쪽 연락선 옆 창고를 받치던 격자 돌출부는 아래의 연속된 안벽으로 대신한다.
    z[(xx>=60)&(xx<=80)&(yy>=-200)&(yy<=-190)] = -2.
    z[(xx==50)&(yy>=-230)&(yy<=-210)] = -2.
    import quay
    dx,dy = xx-quay.CENTER[0],yy-quay.CENTER[1]
    z = quay.channel_floor(dx*quay.T[0]+dy*quay.T[1],dx*quay.N[0]+dy*quay.N[1],z)
    # 물가에서 떨어진 거리. 정점 사이의 수면 명암은 셰이더에서 부드럽게 잇는다.
    from scipy.ndimage import distance_transform_edt
    import struct, zlib
    depths = distance_transform_edt(z<.25)
    data = np.clip(np.rint(depths*12),0,255).astype('u1')
    dest.with_name('channel.bin').write_bytes(struct.pack('<4sII',b'CH12',len(x),len(y))+zlib.compress(data.tobytes()))
    # 수로가 동쪽에서 북쪽으로 휜다. 고정 위도 대신 원래 표고에서 같은 섬에 속한 칸을 찾는다.
    from scipy.ndimage import label
    regions,_ = label(heights>.25)
    peak = regions[np.argmin(abs(y+250)),np.argmin(abs(x-700))]
    if not peak:
        raise ValueError("건너편 산의 기준점이 수면 아래에 있습니다")
    island = regions==peak
    island_bank(mesh,x,y,z,island)
    south = forest(mesh,x,y,z,lots,island)
    west = forest(mesh,x,y,z,lots,island,western=True)
    p = np.stack([xx,z,-yy],axis=-1).reshape(-1,3)
    trees = np.clip((heights-6)/18,0,1)[...,None]
    tint = np.array([.57,.539,.46])*(1-trees)+np.array([.225,.352,.265])*trees
    tint += rng.normal(0,.024,heights.shape)[...,None]
    # 숲 아래 밝은 표고 격자가 수관 사이에 드러나지 않도록 뿌리에서 거리를 잰다.
    from scipy.spatial import cKDTree
    shadow = cKDTree(np.vstack([south,west])).query(np.column_stack([xx.ravel(),yy.ravel()]))[0]
    shade = np.clip((12-shadow.reshape(z.shape))/9,0,1)*np.clip((z-1)/4,0,1)
    tint *= 1-shade[:,:,None]*[.51,.36,.43]
    import east_pagoda
    # 나무와 집 자리를 정한 뒤 그릴 높이만 낮춰, 동쪽 확장의 길을 덮지 않게 한다.
    p[:,1] = east_pagoda.lower_coast(x,y,z).ravel()
    idx = np.arange(z.size).reshape(z.shape)[:-1,:-1].ravel()
    tris = (idx[:,None]+[0,1,len(x)+1,0,len(x)+1,len(x)]).reshape(-1,3)
    valid = (outside.ravel()[tris].max(1)>0)&(z.ravel()[tris].max(1)>0)&(~east_pagoda.coast_terrain_mask(xx,yy).ravel()[tris].all(1))
    mesh(p,tris[valid],tint.reshape(-1,3))

    # 서남쪽 표고 경계와 보행 지도 사이. 옛 도로 아래는 땅이 잘려 있으므로
    # 길과 흙을 함께 받치는 비탈을 별도로 깔아 원경의 열린 단면을 닫는다.
    sx,sy = np.meshgrid(np.arange(-40,11,2),np.arange(-40,73,2))
    gap = np.minimum(sx+40,sy+40)
    edge = map_coordinates(z,[(sy-y[0])/10,(sx-x[0])/10],order=1)
    fall = np.clip(gap/10,0,1)
    bank = edge*(1-fall)+1.85*fall
    bank -= 8*np.maximum(np.clip((sy-52)/20,0,1),np.clip((sx+20)/30,0,1))
    points = np.stack([sx,bank,-sy],axis=-1).reshape(-1,3)
    idx = np.arange(sx.size).reshape(sx.shape)[:-1,:-1].ravel()
    n = sx.shape[1]
    faces = (idx[:,None]+[0,1,n+1,0,n+1,n]).reshape(-1,3)
    mesh(points,faces[gap.ravel()[faces].min(1)<10],np.tile([.45,.435,.29],(len(points),1)),material="Soil")

    x0,y0,ux,uy,width,area = lots.T
    height = map_coordinates(heights,[(y0-y[0])/10,(x0-x[0])/10],order=1)
    height = np.maximum(height,1.15)
    # 철길을 따라 눌러 둔 10m 격자의 실제 표면에 집 기초를 맞춘다.
    apron = (x0>382)&(x0<493)&(abs(y0-151.5-(x0-374.47)*.459)<23.)
    # 서남쪽 저지대의 바깥 집도 경계에서 낮춘 표고를 따른다.
    apron |= (x0 < 10)&(y0 < 60)&(x0 > -95)&(y0 > -95)
    height[apron] = map_coordinates(z,[(y0[apron]-y[0])/10,(x0[apron]-x[0])/10],order=1)
    # 서쪽 아침 시장 바로 뒤의 집은 표고 격자보다 높은 안벽 위에 있다.
    market = np.hypot(x0-248.54,y0+58.03)<.2
    height[market] = quay.LEVEL+.025
    origin = np.column_stack([x0,height,-y0])
    u = np.column_stack([ux,np.zeros(len(ux)),-uy])*.46
    v = np.cross(u,[0,1,0])*((width*.46)/np.linalg.norm(u,axis=1))[:,None]
    scale = np.sqrt(np.clip(area/(np.hypot(ux,uy)*width),.38,1))[:,None]
    u *= scale
    v *= scale
    floors = rng.choice([1,2,3],len(lots),p=[.18,.72,.10])
    tall = (area>210)&(height<14)&(rng.random(len(lots))<.43)
    floors[tall] = rng.integers(3,7,tall.sum())
    up = np.array([0,1,0])
    eave = origin+(floors*2.85+.32)[:,None]*up
    # 짧은 변에 맞춰 지붕 기울기를 정한다. 우진각은 양끝을 물려 네 면이 만난다.
    styles = np.random.default_rng(126)
    pitched = (area<230)&(floors<3)
    hip = pitched & (styles.random(len(lots))<.38)
    pitch = styles.choice([.13,.177,.215,.24],len(lots),p=[.16,.42,.29,.13])
    ridge = eave+np.where(pitched,np.minimum(width*pitch,3.15),0)[:,None]*up
    from shipyard import workshops
    workshop_roofs = workshops(mesh)
    water_relief(dest.with_name("relief.bin"), x, y, z, np.vstack([ridge,workshop_roofs]), (south,west))
    inset = np.minimum(.93,width/np.hypot(ux,uy))
    axis = u*(1-inset*hip)[:,None]
    corner = np.stack([-u-v,u-v,u+v,-u+v],axis=1)
    verts = np.concatenate([(origin-7*up)[:,None]+corner,eave[:,None]+corner,
                            (ridge-axis)[:,None],(ridge+axis)[:,None]],axis=1)
    # 바깥 벽 8면, 박공 또는 우진각 끝 2면, 지붕 4면.
    faces = [[0,4,5],[0,5,1],[1,5,6],[1,6,2],[2,6,7],[2,7,3],[3,7,4],[3,4,0],
             [5,9,6],[7,8,4],[4,8,9],[4,9,5],[8,7,6],[8,6,9]]
    palette = np.array([[.83,.78,.67],[.78,.77,.72],[.58,.53,.49],[.55,.46,.37],[.75,.71,.62]])
    walls = palette[rng.integers(0,len(palette),len(lots))]
    roofs = np.array([[.32,.35,.37],[.41,.43,.44],[.36,.32,.29],[.51,.34,.27]])[rng.integers(0,4,len(lots))]
    roofs[floors>2] = [.67,.65,.60]
    from harbor import yards, streets, inlet, ferry_landing
    ferry_landing(mesh)
    inlet(mesh,x,y,z)
    from shipyard import repair_yard
    repair_yard(mesh)
    depots = yards(mesh,origin,u,v)
    # 서쪽 타일 경계의 같은 집 두 쌍. 큰 윤곽만 남기되 나머지 집의 난수 순서는 보존한다.
    duplicate = np.zeros(len(lots),bool)
    for center in [[-75.5,179.9],[-80.75,194.1]]:
        pair = np.flatnonzero(np.linalg.norm(lots[:,:2]-center,axis=1)<1.3)
        if len(pair)!=2:
            raise ValueError("서쪽 중복 건물 위치 확인")
        duplicate[pair[np.argmin(area[pair])]] = True
    streets(mesh,origin,u,v,floors,depots,z,x,y,dest,duplicate)
    # 범포점에서 큰길로 오르는 골목의 세 집은 SailRow12에서 창과 처마까지 만든다.
    # 바깥 지도의 단순화한 직사각형은 샛길을 침범하므로 그림자 자리만 유지한다.
    close = np.array([[386.128,139.087],[386.962,129.776],[390.659,111.770]])
    # 철길 굽이 전망 참 바로 앞과 비탈 위쪽 두 집은 EastBank12의 근경으로 대체한다.
    close = np.vstack([close,[[397.985,188.054],[395.823,208.080],[402.392,201.005]]])
    # LN089 연장부. 동쪽 끝 집은 인접 지도 두 장에 중복돼 있다.
    close = np.vstack([close,[[407.423,192.778],[406.618,211.431],[415.692,196.660]]])
    matches = np.linalg.norm(lots[:,None,:2]-close,axis=2)<.02
    # 시장 끝 집은 부두에서 처마가 바로 보이므로 Quay에서 같은 윤곽에 세운다.
    if market.sum()!=1:
        raise ValueError("아침 시장 뒤편 건물 윤곽 확인")
    near = matches.any(axis=1)|duplicate|market|east_pagoda.coast_lot_mask(x0,y0)|east_pagoda.on_path(origin,u,v)
    if not matches.any(axis=0).all():
        raise ValueError('범포점과 동쪽 전망길 원경 중복 확인')
    ordinary = np.delete(np.arange(len(lots)),depots)
    original = ordinary
    ordinary = ordinary[~near[ordinary]]
    # 정점마다 벽·지붕 구분과 처마에서 내려온 거리를 기록한다.
    uv = np.zeros((len(lots),10,2))
    uv[:,:,1] = eave[:,None,1]-verts[:,:,1]
    # 박공 삼각형에만 벽 재질을 쓴다. 평지붕에는 높이 없는 삼각형을 만들지 않는다.
    ends = ordinary[pitched[ordinary]]
    from skyline import pitched_roofs
    distance = np.hypot(np.maximum(abs(x0-170)-210,0),np.maximum(abs(y0-150)-190,0))
    detail = pitched & (distance<250)
    ids = ends[detail[ends]]
    pitched_roofs(mesh,eave[ids],ridge[ids],u[ids],v[ids],axis[ids],hip[ids],roofs[ids])
    # 각 벽에 정수 개의 창을 맞춰 모서리에서 창틀이 잘리지 않게 한다.
    # 음수 U는 벽 시작부터의 칸 수. V는 층수 × 32 + 처마에서 내려온 거리.
    for i,axis in enumerate((u,v,u,v)):
        count = np.clip(np.rint(2*np.linalg.norm(axis,axis=1)/2.86),1,60)
        uv[:,:,0] = -1.
        uv[:,[(i+1)%4,(i+1)%4+4],0] -= count[:,None]
        indices = (ordinary[:,None,None]*10+faces[2*i:2*i+2]).reshape(-1,3)
        wall_uv = uv.copy()
        wall_uv[:,:,1] += 32*floors[:,None]
        mesh(verts.reshape(-1,3),indices,walls.repeat(10,axis=0),wall_uv.reshape(-1,2))
    for kind,subset,colors,ids in [
                                   (1,faces[8:10],walls,ends[~hip[ends]]),
                                   (2,faces[8:10],roofs,ends[hip[ends]&~detail[ends]]),
                                   (2,faces[10:],roofs,ordinary[~detail[ordinary]])]:
        if not len(ids):
            continue
        uv[:,:,0] = kind
        indices = (ids[:,None,None]*10+subset).reshape(-1,3)
        mesh(verts.reshape(-1,3),indices,colors.repeat(10,axis=0),uv.reshape(-1,2))
    from skyline import rooftop_details
    rooftop_details(mesh,eave[original],u[original],v[original],floors[original],area[original],skip=near[original])
    build_glb(dest,groups)


if __name__=='__main__':
    from bake import build_glb,OUT
    coast(build_glb,OUT/'Coast.glb')
