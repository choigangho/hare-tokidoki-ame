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


# LN003. 첫 층계참과 도로가 만나는 높이차를 나머지 아홉 단에 균등하게 나눈다.
TURN = 100.60
ROAD = 102.16
SOUTH,NORTH = 254.02,256.54
START,RUN = 75.12,.31
END = START+9*RUN
FLIGHT = [(START+i*RUN,TURN+(ROAD-TURN)*(i+1)/9) for i in range(9)]


def junction(slab):
    def block(x0,x1,y0,y1,h):
        return slab([0,0,0],[0,0,1],x0,x1,-y1,-y0,h,3.6)
    yield block(73.74,START+.04,253.97,NORTH,TURN)
    for x,h in FLIGHT:
        yield block(x,x+RUN+.04,SOUTH,NORTH,h)
    yield block(END-.015,78.28,SOUTH,NORTH,ROAD-.005)
    # 골목과 만나는 아래쪽 어깨를 메워 계단 기초가 밖으로 드러나지 않게 한다.
    yield block(75.09,78.55,253.575,SOUTH+.015,TURN)
    # 계단의 옆을 경사 갓돌로 덮어 옆길에서 톱니가 드러나지 않게 한다.
    name,rgb,v,n,uv,t = block(START,END+.08,SOUTH-.14,SOUTH+.06,TURN+.23)
    slope = (ROAD-TURN)/(END-START)
    v[:,1] += (v[:,0]-START)*slope
    n[:,0] -= n[:,1]*slope
    n /= np.linalg.norm(n,axis=1,keepdims=True)
    yield 'W_ishizumi',rgb,v,n,uv,t
    yield block(END,78.63,SOUTH-.12,SOUTH+.07,ROAD)



def junction_rails():
    lips = [[x+.015,SOUTH+.09,h,x+.015,NORTH-.09,h,1,0] for x,h in FLIGHT]
    rails = [[[x+.05,y,h] for x,h in FLIGHT] for y in (SOUTH+.105,NORTH-.105)]
    rails[1][:0] = [[73.87,NORTH-.105,TURN],[74.78,NORTH-.105,TURN]]
    # 계단 참에서 옆길 쪽 낙차와 차도 가장자리를 따라 난간을 돌린다.
    rails.append([[76.56,251.76,100.60],[77.23,252.13,100.58],[78.13,252.42,100.51],
                  [78.77,252.66,100.51],[79.35,252.98,100.59],[79.50,253.57,100.69]])
    rails[0].extend([[78.25,254.15,ROAD],[79.18,253.91,ROAD],[79.92,253.81,ROAD],
                     [80.83,254.08,ROAD],[81.65,254.73,102.22],[82.42,255.56,102.32],
                     [83.08,256.43,102.38],[83.63,257.51,102.45],[83.90,258.54,102.54],
                     [83.82,259.54,102.61]])
    return dict(lane='LN003',lips=lips,rails=rails)
