"""한 면뿐인 옥상 난간벽을 안팎이 닫힌 벽과 연속된 덮개로 교체한다."""
from collections import defaultdict

import numpy as np
from shapely import constrained_delaunay_triangles, union_all
from shapely.geometry import LineString
from shapely.geometry.polygon import orient


def solids(pos, triangles):
    # 지붕 외곽선을 중심으로 안팎에 7 cm씩 두고, 같은 높이의 변을 연결한다.
    edges = defaultdict(list)
    for ids in triangles.reshape(-1,6):
        a,b,c = pos[ids[:3]]
        if abs(a[1]-b[1])>1e-4 or c[1]<=a[1]:
            raise ValueError("옥상 난간벽의 정점 순서 변경")
        edge = LineString([a[[0,2]],b[[0,2]]])
        if edge.length>.005:
            edges[(a[1],c[1])].append(edge)
    for cap, width in [(False,.07),(True,.102)]:
        faces = []
        for (base,top), lines in edges.items():
            lo,hi = (top-.035,top+.047) if cap else (base,top-.035)
            shape = union_all([e.buffer(width,cap_style='square') for e in lines],grid_size=.001)
            for poly in getattr(shape,'geoms',[shape]):
                poly = orient(poly.simplify(.001),sign=1)
                for ring in (poly.exterior,*poly.interiors):
                    coords = list(ring.coords)
                    for (x,z),(x2,z2) in zip(coords,coords[1:]):
                        a,b,c,d = (x,lo,z),(x2,lo,z2),(x2,hi,z2),(x,hi,z)
                        faces.extend([(a,d,c),(a,c,b)])
                for t in constrained_delaunay_triangles(poly).geoms:
                    ring = list(orient(t,sign=-1).exterior.coords)[:3]
                    faces.append([(x,hi,z) for x,z in ring])
                    faces.append([(x,lo,z) for x,z in ring[::-1]])
        p = np.asarray(faces,dtype='f')
        n = np.cross(p[:,1]-p[:,0],p[:,2]-p[:,0])
        length = np.linalg.norm(n,axis=1)
        valid = length>1e-8
        verts = p[valid].reshape(-1,3)
        normal = (n[valid]/length[valid,None]).repeat(3,axis=0)
        color = [.35,.37,.36] if cap else [.68,.665,.62]
        yield ('Rim12' if cap else 'Parapet12',color,verts,normal,verts[:,[0,2]],np.arange(len(verts)).reshape(-1,3))
