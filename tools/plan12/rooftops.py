"""여관 주변의 붉은 기와집. 처마와 용마루를 공유하는 닫힌 지붕을 만든다."""
from collections import defaultdict
import numpy as np
from scipy.spatial import ConvexHull

UP = np.array([0.,1.,0.])


def red_tiles(p,triangles):
    # 원본 우진각 두 곳의 짧은 사면은 별개 높이에서 끝난다. 가장 높은 마루 하나에 붙인다.
    faces = p[triangles]
    levels = faces[:,:,1].min(1)
    pieces = defaultdict(list)
    colors = {'H_roof_kawara_red':[.486,.308,.252],'Clay12':[.355,.217,.17],
              'Eaves12':[.29,.214,.158],'Gable12':[.647,.59,.49]}

    def emit(name,tri,out):
        a,b,c = tri
        pieces[name].append([a,b,c] if np.cross(b-a,c-a)@out>0 else [a,c,b])

    def strip(name,a,b,c,d,out):
        emit(name,[a,b,c],out)
        emit(name,[a,c,d],out)

    def cap(a,b,r):
        # 마루기와는 양 끝을 닫고 이음 부분만 조금 더 두껍게 올린다.
        along = (b-a)/np.linalg.norm(b-a)
        across = np.cross(along,UP)
        across /= np.linalg.norm(across)
        angles = np.linspace(0,2*np.pi,11)
        arc = np.cos(angles[:,None])*across+np.sin(angles[:,None])*np.cross(across,along)
        lengths = np.arange(.28,np.linalg.norm(b-a)-.04,.31)
        rings = [(a,b,r)]
        if r>.08:
            rings.extend((a+along*d,a+along*(d+.026),r+.009) for d in lengths)
        for start,end,radius in rings:
            for u,v in zip(arc,arc[1:]):
                strip('Clay12',start+radius*u,end+radius*u,end+radius*v,start+radius*v,u+v)
                if radius==r:
                    emit('Clay12',[start,start+radius*u,start+radius*v],-along)
                    emit('Clay12',[end,end+radius*u,end+radius*v],along)

    for level in np.unique(levels):
        verts = np.unique(faces[levels==level].reshape(-1,3),axis=0).astype(float)
        base = verts[verts[:,1]==level]
        ridge = verts[verts[:,1]==verts[:,1].max()]
        if len(base)!=4 or len(ridge)!=2:
            raise ValueError('여관 처마 또는 마루 끝 확인 필요')
        points = np.vstack([base,ridge])
        hull = ConvexHull(points)
        adjacent = defaultdict(list)
        for ids,plane in zip(hull.simplices,hull.equations):
            n = plane[:3]
            if n[1]<-.9:
                emit('Eaves12',points[ids]-.135*UP,-UP)
                continue
            name = 'Gable12' if abs(n[1])<.01 else 'H_roof_kawara_red'
            emit(name,points[ids],n)
            for i,j in zip(ids,np.roll(ids,1)):
                adjacent[tuple(sorted([i,j]))].append(n)
        for (i,j),normals in adjacent.items():
            a,b = points[[i,j]]
            if len(normals)==1:
                out = (a+b)*.5-base.mean(0)
                strip('Eaves12',a,b,b-.135*UP,a-.135*UP,out)
                if normals[0][1]>.1:
                    cap(a,b,.055)
            elif normals[0]@normals[1]<.999:
                cap(a,b,.124 if i>=4 else .084)
        if sum(len(n)==1 for n in adjacent.values())!=4:
            raise ValueError('기와 지붕 외곽 열림')
    for name,raw in pieces.items():
        q = np.array(raw)
        n = np.cross(q[:,1]-q[:,0],q[:,2]-q[:,0])
        n /= np.linalg.norm(n,axis=1,keepdims=True)
        pos = q.reshape(-1,3).astype('f')
        yield name,colors[name],pos,n.repeat(3,axis=0).astype('f'),pos[:,::2],np.arange(len(pos)).reshape(-1,3)
