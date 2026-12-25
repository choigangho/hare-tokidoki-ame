"""북서쪽 능선의 지도상 포장 구간과 바다 쪽 난간."""
import numpy as np
from shapely import LineString, Point, unary_union, Polygon, box
import vine_lane


def corridor(world):
    road = next(r for r in world['roads'] if r['pts'][-1][:2]==[79.81,255.67])
    bend = LineString(np.array(road['pts'][-18:])[:,:2]).buffer(road['w']/2)
    return unary_union([bend,box(73.74,253.60,78.28,NORTH)]+
                       [LineString(np.array(l['pts'])[:,:2]).buffer(l['w_med']/2)
                        for l in world['lanes'] if l['id'] in ('LN138','LN086','LN095','LN058','LN006')])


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
        if lane['id']=='LN058':
            # 석축 옆 계단 위의 짧은 난간. 정상 샛길 난간과 이어진다. 그 아래는 StoneRidge.gd와 BambooTurn.gd가 막는다.
            next(r for r in records if r['lane']=='LN058')['rails'] = [[[76.2612,251.7198,100.43],[76.1568,250.9885,100.2634]]]
        if lane['id']!='LN095':
            continue
        line = LineString(np.array(lane['pts'])[:,:2])
        # 갈림길을 가로막지 않도록 양쪽 끝은 비운다. 위쪽 갈림길은 bamboo_turn.py의 새 바닥이다.
        # 아래쪽은 vine_lane.py가 갈림길까지 새로 깔고 난간 줄도 그 끝에서 이어 받는다.
        start,end = line.project(Point(vine_lane.AXIS[-1,:2]))+.35,3.6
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


# LN003의 옛 옆 계단이 있던 자리. 새 바닥은 hotel_yard.py가 깐다.
SOUTH,NORTH = 254.02,256.54
