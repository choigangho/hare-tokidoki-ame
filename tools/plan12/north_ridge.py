"""북서쪽 능선의 지도상 포장 구간과 바다 쪽 난간."""
import numpy as np
from shapely import LineString, unary_union


def corridor(world):
    return unary_union([LineString(np.array(l['pts'])[:,:2]).buffer(l['w_med']/2)
                        for l in world['lanes'] if l['id'] in ('LN138','LN086','LN095','LN058')])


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
        start,end = (1.7,1.5) if lane['id']=='LN095' else (1.3,2.5)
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
            # 정상 바로 아래 넓은 50단은 양옆 모두 급경사다.
            runs[0]['rails'].append(trace(-1,lane['segs'][0]['t'][1]))
