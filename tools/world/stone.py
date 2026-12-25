"""높은 골목에서 지면과 기존 옹벽 틈을 지면의 실제 경계로 막는다."""
import numpy as np


def closures(pos, normals, triangles):
    # 수직 마감 띠와 배경은 빼고, 높은 비탈의 윗면만 본다.
    t = triangles[(pos[triangles, 1].max(1) > 15) & (normals[triangles, 1].min(1) > .001)]
    if not len(t):
        return
    vertices, ids = np.unique(pos[t.ravel()], axis=0, return_inverse=True)
    faces = ids.reshape(-1, 3)
    edges = np.vstack([faces[:, [i, (i+1)%3]] for i in range(3)])
    _, idx, count = np.unique(np.sort(edges, axis=1), axis=0, return_index=True, return_counts=True)
    # 고도 필터로 잘린 변과 지도 외곽은 닫지 않는다.
    boundary = edges[idx[count == 1]]
    p = vertices[boundary]
    ok = ((p[:,:,1] > 15) & (p[:,:,0] > -40) & (p[:,:,0] < 380)
          & (p[:,:,2] > -340) & (p[:,:,2] < -20)).all(1)
    a, b = boundary[ok].T
    if not len(a):
        return
    outward = np.cross(vertices[b]-vertices[a], np.array([0,1,0],dtype='f'))
    outward /= np.maximum(np.linalg.norm(outward,axis=1,keepdims=True),1e-7)
    # 윗변은 고정하고 아랫변만 흙쪽으로 넣는다. 꺾이는 곳에서도 같은 발점을 쓴다.
    inset = np.zeros_like(vertices)
    for end in (a,b):
        np.add.at(inset,end,outward)
    foot = vertices - inset * (.04 / np.maximum(np.linalg.norm(inset,axis=1,keepdims=True),1))
    foot[:,1] -= 3.2
    v = np.stack([vertices[a],foot[a],foot[b],vertices[b]],axis=1).reshape(-1,3)
    tri = (np.arange(len(a))[:,None]*4 + [0,1,2,0,2,3]).reshape(-1,3)
    yield 'W_ishizumi', [.48,.46,.42], v, outward.repeat(4,axis=0), np.zeros((len(v),2),'f'), tri


def uncovered(read, path, pos, tris):
    """집터 옆면이 이미 막은 수직 흙띠를 제거한다. 위아래와 양 끝 모두 덮인 경우만 뺀다."""
    from scipy.spatial import cKDTree
    if not len(tris):
        return tris
    _,_,v,n,_,t = next(p for p in read(path.with_name('SM_Paths.glb')) if p[0]=='T_terrace')
    walls = v[t[(np.abs(n[t,1])<.001).all(1)]]
    if not len(walls):
        return tris
    # 각 벽의 가로 변은 2 m 이하다. 가운데에서 가까운 벽을 찾고 두 끝점까지 투영한다.
    flat = walls[:,:,[0,2]]
    a,b = flat.min(1),flat.max(1)
    centers = (a+b)*.5
    pts = pos[tris]
    xy = pts[:,:,[0,2]]
    small = cKDTree(xy.mean(1)).sparse_distance_matrix(cKDTree(centers),1.1,output_type='coo_matrix')
    i,j = small.row,small.col
    # 같은 벽의 두 삼각형은 양쪽 높이가 다를 수 있어 실제 점 범위를 각각 확인한다.
    valid = (walls[j,:,1].max(1)>=pts[i,:,1].max(1)-.002)&(walls[j,:,1].min(1)<=pts[i,:,1].min(1)+.002)
    i,j = i[valid],j[valid]
    origin = flat[j,0]
    u,v = flat[j,1]-origin,flat[j,2]-origin
    vec = np.where((np.sum(u*u,axis=1)>np.sum(v*v,axis=1))[:,None],u,v)
    rel = xy[i]-origin[:,None]
    f = np.einsum('ijk,ik->ij',rel,vec)/np.maximum(1.e-10,np.sum(vec*vec,axis=1))[:,None]
    dist = np.linalg.norm(rel-np.clip(f,0,1)[:,:,None]*vec[:,None],axis=2)
    keep = np.ones(len(tris),bool)
    keep[i[dist.max(1)<.0015]] = False
    print('[town12] 집터와 겹친 수직 마감',int((~keep).sum()),'면 정리')
    return tris[keep]


def low_foundations(world):
    # 선로 옆 평지 집터에서 실제 벽이 지도 윤곽보다 안으로 물러난 틈을 받친다.
    # 같은 높이의 집은 한 장으로 합쳐 겹침을 없애고 보행면 아래 6 cm에 둔다.
    import garage_row
    from shapely import Polygon, union_all, constrained_delaunay_triangles
    pads = union_all([Polygon(h['poly']).buffer(.12,join_style='mitre')
                      for h in world['houses'] if h['z']==3.6 and h['id'] not in garage_row.HOMES])
    # B2368과 B2372 뒤편의 실외기 사이에서 윗집 옹벽 밑까지 이어진다.
    pads = pads.union(Polygon([(158,80),(165,80),(165,84.6),(158,82.3)]))
    points = []
    for tri in constrained_delaunay_triangles(pads).geoms:
        ring = tri.exterior
        points.extend(list(ring.coords)[:3] if ring.is_ccw else list(ring.coords)[2::-1])
    if points:
        xy = np.asarray(points,'f')
        v = np.column_stack([xy[:,0],np.full(len(xy),3.54,'f'),-xy[:,1]])
        yield 'R_conc_plain',[.49,.47,.43],v,np.tile(np.array([0,1,0],'f'),(len(v),1)),xy*.5,np.arange(len(v)).reshape(-1,3)


def stair_corner():
    """B1998 남쪽 집터의 짧은 옹벽들 사이 틈을 잇고 같은 윤곽에 갓돌을 얹는다."""
    from shapely import Polygon, constrained_delaunay_triangles
    # 계단 옆의 얕은 모서리부터 골목 아래쪽 집터까지. 현관 앞은 비워 둔다.
    footprint = Polygon([(208.18,246.14),(211.42,246.97),(211.48,247.105),
                         (212.78,247.105),(212.79,247.93),(212.31,249.12),
                         (211.65,248.88),(208.18,246.94)])
    for shape,key,color,lo,hi in [(footprint,'W_kenchi',[.53,.5,.45],29.22,32.97),
            (footprint.buffer(.031,join_style='mitre'),'R_conc_plain',[.63,.60,.55],32.96,33.075)]:
        ring = shape.exterior
        edge = list(ring.coords)[::1 if ring.is_ccw else -1]
        faces = []
        for (x,y),(u,v) in zip(edge,edge[1:]):
            a,b,c,d = (x,lo,-y),(u,lo,-v),(u,hi,-v),(x,hi,-y)
            faces.extend([[a,b,c],[a,c,d]])
        for tri in constrained_delaunay_triangles(shape).geoms:
            ring = tri.exterior
            faces.append([(x,hi,-y) for x,y in list(ring.coords)[::1 if ring.is_ccw else -1][:3]])
        q = np.array(faces,'f')
        normal = np.cross(q[:,1]-q[:,0],q[:,2]-q[:,0])
        normal /= np.linalg.norm(normal,axis=1,keepdims=True)
        p = q.reshape(-1,3)
        yield key,color,p,normal.repeat(3,axis=0),p[:,[0,2]]*.5,np.arange(len(p)).reshape(-1,3)
