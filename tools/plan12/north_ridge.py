"""북서쪽 능선의 지도상 포장 구간과 바다 쪽 난간."""
import numpy as np
from shapely import LineString, unary_union, Polygon


def corridor(world):
    return unary_union([LineString(np.array(l['pts'])[:,:2]).buffer(l['w_med']/2)
                        for l in world['lanes'] if l['id'] in ('LN138','LN086','LN095','LN058')])


def upper_flight(q):
    x,_,z = q.mean(1).T
    return (x>64)&(x<81)&(z<-234)&(z>-258)


def step_area(v,t):
    # 도로의 중간 폭만 쓰면 굽이 바깥쪽의 실제 디딤면까지 통행이 막힌다.
    q = v[t]
    tops = q[upper_flight(q)&(q[:,:,1].max(1)<100.44)&(np.ptp(q[:,:,1],axis=1)<.001)]
    return unary_union([Polygon(p[:,::2]*[1,-1]) for p in tops])


def railing(world, source, records):
    # 굽은 구간은 설계 폭과 실제 디딤판 폭이 다르다. 포장 삼각형 위에서 끝을 찾는다.
    from scipy.spatial import cKDTree
    faces = []
    for name,_,v,_,_,t in source:
        if name not in ('R_roji','R_conc_stair'):
            continue
        q = v[t][:,:,[0,2,1]]*[1,-1,1]
        q = q[(q[:,0,0]<90)&(q[:,0,1]>190)]
        n = np.cross(q[:,1]-q[:,0],q[:,2]-q[:,0])
        faces.extend(q[n[:,2]>.001])
    a,b,c = np.asarray(faces).transpose(1,0,2)
    index = cKDTree(((a+b+c)/3)[:,:2])
    u,w = b-a,c-a
    det = u[:,0]*w[:,1]-u[:,1]*w[:,0]
    for lane in world['lanes']:
        if lane['id'] not in ('LN095','LN058'):
            continue
        line = LineString(np.array(lane['pts'])[:,:2])
        # 갈림길을 가로막지 않도록 양쪽 끝은 비운다.
        start,end = (1.7,1.5) if lane['id']=='LN095' else (lane['segs'][0]['t'][1],2.5)
        def trace(sign,stop):
            rail = []
            for s in np.arange(start,stop,.36):
                center = np.array(line.interpolate(s).coords[0])
                direction = np.subtract(line.interpolate(s+.6).coords[0],line.interpolate(s-.6).coords[0])
                side = sign*np.array([-direction[1],direction[0]])/np.linalg.norm(direction)
                width = min(lane['segs'],key=lambda seg:max(seg['t'][0]-s,s-seg['t'][1],0))['w']
                probes = center+np.arange(.4,width*.58,.025)[:,None]*side
                ids = index.query_ball_point(center,5.)
                dx,dy = (probes[:,None]-a[ids,:2]).transpose(2,0,1)
                f = (dx*w[ids,1]-dy*w[ids,0])/det[ids]
                g = (dy*u[ids,0]-dx*u[ids,1])/det[ids]
                inside = (f>=-1e-6)&(g>=-1e-6)&(f+g<=1.000001)
                distance = np.flatnonzero(~inside.any(1))
                i = (distance[0] if len(distance) else len(probes))-6
                if i<10:
                    raise ValueError((lane['id'],s,'난간 설치 폭 부족'))
                z = (a[ids,2]+f[i]*u[ids,2]+g[i]*w[ids,2])[inside[i]].max()
                rail.append([*probes[i],z])
            # 부채꼴 계단 안쪽은 여러 단이 한 점에 몰려 손잡이가 수직으로 꺾인다.
            # 가로 거리로 높이를 평활화하고 평탄한 중간참으로 이어 준다.
            rail = np.array(rail)
            length = np.r_[0,np.linalg.norm(np.diff(rail[:,:2],axis=0),axis=1).cumsum()]
            weight = np.maximum(0,1-abs(length[:,None]-length)/.92)
            rail[:,2] = weight@rail[:,2]/weight.sum(1)
            return rail.round(4).tolist()
        runs = [r for r in records if r['lane']==lane['id']]
        for r in runs:
            r['rails'] = []
        runs[0]['rails'] = [trace(1,line.length-end)]
        if lane['id']=='LN058':
            # 안팎 손잡이는 다시 나눈 계단 코의 양 끝에서 11 cm 물린다.
            top = runs[0]
            if len(top['lips'])!=lane['segs'][0]['steps']-1:
                raise ValueError('LN058 정상 계단 코 이음 누락')
            lips = np.asarray(top['lips'])
            along = lips[:,3:6]-lips[:,:3]
            inset = along*(.11/np.linalg.norm(along,axis=1)[:,None])
            top['rails'][0][:0] = (lips[:,3:6]-inset).round(4).tolist()
            top['rails'].append((lips[:,:3]+inset).round(4).tolist())


def rebuild_steps(v,n,uv,t,segment):
    """LN058 정상 50단. 갈림길과 닿는 위 두 단과 아래 한 단은 유지한다."""
    from shapely import constrained_delaunay_triangles
    from shapely.geometry.polygon import orient
    from shapely.ops import substring

    high,low = segment['z']
    levels = np.linspace(high,low,segment['steps']+1)[:-1]
    q = v[t]
    height = q[:,:,1].max(1)
    run = upper_flight(q)&(height<=high+.001)&(height>low)
    tops = q[run & (np.ptp(q[:,:,1],axis=1)<.001)]
    def tread(level):
        return unary_union([Polygon(p[:,::2]*[1,-1]) for p in tops[abs(tops[:,0,1]-level)<.001]])

    # 원본 디딤판 사이의 가느다란 틈은 바깥 고리만 취해 닫는다.
    middle = unary_union([tread(level) for level in levels[2:-1]])
    ring = np.asarray(orient(middle,1).exterior.coords)[:-1]
    def ends(level):
        edge = middle.boundary.intersection(tread(level).boundary)
        return [np.linalg.norm(ring-p,axis=1).argmin() for p in sorted(edge.coords)]
    a,b = ends(levels[1])
    c,d = ends(levels[-1])
    def side(start,end,sign):
        count = ((end-start)*sign)%len(ring)
        return LineString(ring[(start+sign*np.arange(count+1))%len(ring)])

    # 각 변을 자체 길이 기준으로 나눈다. 원래 경사 변화도 일부 남긴다.
    edges = np.array(segment['edges_t'][2:-1])
    ratio = .55*np.linspace(0,1,len(edges))+.45*(edges-edges[0])/(edges[-1]-edges[0])
    left,right = side(a,c,1),side(b,d,-1)
    rows = []
    for i,(start,end) in enumerate(zip(ratio,ratio[1:])):
        l = np.array(substring(left,start,end,normalized=True).coords)
        r = np.array(substring(right,start,end,normalized=True).coords)
        section = np.vstack([l,r[::-1]])
        # 양쪽 모서리에서 두 단면에 수직인 깊이를 모두 검사한다.
        across = r[[0,-1]]-l[[0,-1]]
        down = across[:,::-1]*[1,-1]/np.linalg.norm(across,axis=1)[:,None]
        depth = np.array([l[-1]-l[0],r[-1]-r[0]])@down.T
        if depth.min()<.25:
            raise ValueError(f"LN058 {i+3}단 디딤 깊이 부족 {depth.min():.3f} m")
        level = levels[i+2]
        for face in constrained_delaunay_triangles(Polygon(section)).geoms:
            xy = np.array(orient(face,1).exterior.coords)[:3]
            rows.append(np.column_stack([xy[:,0],np.full(3,level),-xy[:,1]]))
        # 윗단을 향한 뒷면은 그 단의 챌판이 막는다. 바깥 옆면은 원래 기초까지 내린다.
        for j,(p0,p1) in enumerate(zip(section,section[1:])):
            base = levels[i+3] if j==len(l)-1 else low-.30
            wall = np.array([[p0[0],level,-p0[1]],[p0[0],base,-p0[1]],
                             [p1[0],base,-p1[1]],[p1[0],level,-p1[1]]])
            rows.extend(wall[[[0,1,2],[0,2,3]]])
    faces = np.asarray(rows,'f')
    normals = np.cross(faces[:,1]-faces[:,0],faces[:,2]-faces[:,0])
    lengths = np.linalg.norm(normals,axis=1)
    valid = lengths>1e-7
    verts = faces[valid].reshape(-1,3)
    normals = (normals[valid]/lengths[valid,None]).repeat(3,axis=0)
    keep = ~(run & (height<levels[1]-.001)&(height>levels[-1]+.001))
    new = np.arange(len(verts)).reshape(-1,3)+len(v)
    # 챌판은 가로 방향과 높이로 무늬를 매겨 수직으로 늘어나는 줄무늬를 방지한다.
    coords = verts[:,::2].copy()
    vertical = abs(normals[:,1])<.01
    coords[vertical,0] = np.where(abs(normals[vertical,0])>.707,verts[vertical,2],verts[vertical,0])
    coords[vertical,1] = verts[vertical,1]
    return (np.vstack([v,verts]),np.vstack([n,normals]),np.vstack([uv,coords*.5]),
            np.vstack([t[keep],new]))
