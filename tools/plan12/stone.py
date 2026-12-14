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
