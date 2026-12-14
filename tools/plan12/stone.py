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
