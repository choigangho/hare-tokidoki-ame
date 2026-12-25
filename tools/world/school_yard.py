"""학교 아래 골목의 흰 박공집과 텃밭 마당(SchoolYard.gd). N159·N155·N163.
구운 B2377은 골목 전체를 한 채로 덮어 네 층 높이의 축대가 마당 자리에 섰다. 북쪽의 주황 널집만 남기고 걷는다.
자리는 (동, 북)이고 u는 흰 집 길가 벽을 따라 북쪽으로 잰다."""
import json
import numpy as np
from shapely import Polygon,contains_xy,unary_union

AT = np.array([215.74,142.03]); ALONG = np.array([-3.80,9.78])/np.hypot(3.80,9.78); OUT = np.array([ALONG[1],-ALONG[0]])
SPLIT = 4.93
BACK = [(205.64,143.40),(207.14,139.24),(210.,131.75)]


def spot(u,d=0.):
    return tuple(AT+u*ALONG+d*OUT)


# 볼록한 조각들(반시계 방향). 땅과 축대는 담 안쪽만, 집은 벽에 달린 것까지 넉넉히 걷는다.
GROUND = [
    [spot(SPLIT),BACK[0],BACK[1],spot(0.)],
    [spot(0.),BACK[1],BACK[2],(212.3,131.9),(217.18,134.41)],
    [spot(0.),(217.18,134.41),(218.22,134.98),(218.90,135.46),(216.40,142.10)]]
HOUSE = [
    [spot(SPLIT,1.2),(205.0,143.15),(206.5,139.0),spot(-1.,1.2)],
    [spot(-1.,1.2),(206.5,139.0),(209.2,130.6),(216.,130.6),(219.6,133.6)]]
# 길 쪽으로 불거진 축대 면과 남쪽 비탈 위에 남는 터 조각. 길바닥은 건드리지 않는다.
SKIRT = [[spot(SPLIT,1.05),spot(SPLIT),spot(-.2),spot(-.45,1.05)],
    [spot(-.1,1.05),spot(-.1,.45),spot(-7.6,.6),spot(-7.6,1.2)]]
RIM = [[(209.95,132.3),(209.2,130.7),(217.4,131.6),(219.0,134.2),(218.2,134.98)]]
YARD = unary_union([Polygon(p) for p in GROUND])


def area(poly):
    p = np.array(poly)[:,:3]
    return np.linalg.norm(np.cross(p[1:-1]-p[0],p[2:]-p[0]).sum(0))*.5


def cut(verts,index,pieces,low):
    """볼록한 기둥(low 위쪽) 안의 면을 잘라 내고 걸친 삼각형은 바깥만 남긴다."""
    tri = np.asarray(index).reshape(-1,3); verts = np.asarray(verts,float)
    removed = 0
    for ring in pieces:
        p = np.array(ring,float)
        if not Polygon(p).exterior.is_ccw:
            p = p[::-1]
        # 안쪽이 양수인 옆면들과 바닥
        q = np.roll(p,-1,0)-p
        planes = [(-e[1],-e[0],0.,e[1]*a[0]-e[0]*a[1]) for a,e in zip(p,q/np.hypot(*q.T)[:,None])]
        planes = np.array(planes+[(0.,0.,1.,-low)])
        # 점은 (x, y, z=-북), 옆면 식은 x·-ey + 북·ex 꼴
        dist = verts[:,0,None]*planes[:,0]+verts[:,2,None]*planes[:,1]+verts[:,1,None]*planes[:,2]+planes[:,3]
        touch = ~(dist[tri]<=1e-4).all(1).any(1)
        keep = [tri[~touch]]; extra = []; count = len(verts)
        for t in tri[touch]:
            poly = [verts[k] for k in t]
            for plane in planes:
                side = [v[0]*plane[0]+v[2]*plane[1]+v[1]*plane[2]+plane[3] for v in poly]
                inside,outside = [],[]
                for k in range(len(poly)):
                    a,b,sa,sb = poly[k],poly[(k+1)%len(poly)],side[k],side[(k+1)%len(poly)]
                    if sa>=0: inside.append(a)
                    if sa<=0: outside.append(a)
                    if sa*sb<0:
                        m = a+(b-a)*(sa/(sa-sb)); inside.append(m); outside.append(m)
                if len(outside)>2 and area(outside)>2e-5:
                    extra.append(outside)
                poly = inside
                if len(poly)<3:
                    break
            removed += len(poly)>2
        fans = []
        for poly in extra:
            fans += [(count,count+k,count+k+1) for k in range(1,len(poly)-1)]; count += len(poly)
        if extra:
            verts = np.concatenate([verts]+[np.array(p) for p in extra]); keep.append(np.array(fans))
        tri = np.concatenate(keep)
    return verts,tri.ravel(),removed


def trim(groups,stem):
    done = 0
    for key,rows in groups.items():
        if key[0]!=4 or key[1] not in (-4,-3):
            continue
        for i,row in enumerate(rows):
            verts,index = row[:2]
            if not len(index):
                continue
            v,t,n = cut(verts,index,HOUSE if stem=='Homes' else GROUND,12.5)
            if stem!='Homes' and key[2]!='Drain':
                stone = key[2] in ('Blockwork','Masonry','Wall')
                v,t,m = cut(v,t,SKIRT,12.5 if stone else 16.9 if key[2]=='Soil' else 18.6); n += m
                if key[2]!='Soil':
                    v,t,m = cut(v,t,RIM,16.6); n += m
            if n:
                done += n; rows[i] = (v,t,*row[2:])
    print('[town12] 학교 아래 마당 자리의 옛 축대와 집 삼각형',done,'개 제거')


def plants(path):
    rows = json.loads(path.read_text())
    zone = YARD.buffer(.5)
    keep = [r for r in rows if not contains_xy(zone,r[1],-r[3])]
    print('[town12] 학교 아래 마당의 옛 풀과 나무',len(rows)-len(keep),'포기 제거')
    path.write_text(json.dumps(keep,separators=(',',':')))
