"""LN004·016·028·106이 만나는 신사 위 사거리."""
import numpy as np
from shapely import Polygon, union_all
from functools import lru_cache
import east_climb

SW = np.array([295.45,263.24])
SE = np.array([297.85,263.24])
NW = np.array([295.45,265.21])
NE = np.array([297.85,265.21])
LEVEL = 31.74


def run(a,b,h,k,count):
    n = count or 1
    edges = np.linspace(a,b,n+1)
    levels = np.linspace(h,k,n+1)
    return [(u,v,lo,hi,bool(count)) for u,v,lo,hi in zip(edges,edges[1:],levels,levels[1:])]


@lru_cache(maxsize=1)
def arms():
    # 각 방향에서 바깥으로 걷는 순서로 두 모서리를 잇는다.
    bend = [[298.29,259.06],[300.64,259.06]]
    south = run([SW,SE],bend,LEVEL,27.55,24)
    south += run(bend,[[298.58,258.55],[300.86,258.55]],27.55,27.55,0)
    south += run(south[-1][1],[[299.28,256.73],[301.40,256.73]],27.55,26.43,7)
    south += run(south[-1][1],[[299.68,255.12],[301.82,255.12]],26.43,26.21,0)
    east = run([SE,NE],[[298.51,263.73],[298.51,265.77]],LEVEL,31.74,0)
    east += run(east[-1][1],[[301.44,266.05],[301.44,268.35]],31.74,30.46,8)
    east += run(east[-1][1],[[302.82,267.34],[301.56,268.89]],30.46,30.32,0)
    west = run([NW,SW],[[293.18,264.35],[293.18,262.16]],LEVEL,31.97,0)
    # 서쪽 LN028의 부채꼴 계단을 본채와 신사 마당 사이에 맞추고 LN126에 잇는다.
    west += run(west[-1][1],[[290.72,266.02],[289.73,263.96]],31.97,33.91,11)
    west += run(west[-1][1],[[289.91,266.35],[289.03,264.36]],33.91,33.95,0)
    west += run(west[-1][1],[[288.09,266.93],[287.04,265.02]],33.95,35.08,7)
    west += run(west[-1][1],[[286.76,267.88],[285.68,265.86]],35.08,35.18,0)
    west += run(west[-1][1],[[284.30,269.42],[284.30,267.16]],35.18,36.55,8)
    west += run(west[-1][1],[[283.1,269.32],[283.1,267.24]],36.55,36.61,0)
    north = run([NE,NW],[[296.59,267.99],[294.5,267.99]],LEVEL,33.34,10)
    return south,east,west,north


@lru_cache(maxsize=1)
def courses():
    return run([SE,SW],[NE,NW],LEVEL,LEVEL,0)+sum(arms(),[])


def pads():
    yield from east_climb.slabs(courses(),depth=6.4)


def zone():
    return union_all([Polygon([*a,*b[::-1]]) for a,b,*_ in courses()])


def trim(name,pos,tri):
    if name not in ('R_conc_stair','R_roji','T_ground','W_ishizumi'):
        return pos,tri
    if name in ('R_conc_stair','W_ishizumi'):
        x,_,z = pos[tri].mean(1).T
        cut = (x>293.18)&(x<301.64)&(-z>256.34)&(-z<267.96)
        if name=='R_conc_stair':
            cut |= (x>284.14)&(x<=293.2)&(-z<269.24)&(-z>261.36)
        if name=='W_ishizumi':
            cut &= (-z>260.3)|((x>297)&(x<301.1))
        return pos,tri[~cut]
    x,h,z = pos.T
    ids = (x>293.15)&(x<302.23)&(-z>255.03)&(-z<268.16)
    if not ids.any():
        return pos,tri
    out = pos.copy()
    y = -z[ids]
    level = np.interp(y,[255.03,256.73,259.06,263.24,265.21,268.16],
                      [26.18,26.4,27.48,31.74,31.74,33.4])
    level = np.minimum(level,31.74-np.maximum(x[ids]-298.51,0)*.43)
    out[ids,1] = np.minimum(h[ids],level-.19)
    west = (x>283.1)&(x<293.4)&(-z>262.06)&(-z<269.24)
    cap = np.interp(x[west],[283.1,284.3,286.22,287.55,290.22,293.18],
                    [36.6,36.55,35.18,35.08,33.91,31.97])
    out[west,1] = np.minimum(out[west,1],cap-.25)
    return out,tri


def info():
    rails,lips,walks = [],[],[]
    for rows in arms():
        sides = [[],[]]
        walk = []
        for a,b,h,k,step in rows:
            v = a[1]-a[0]
            v /= np.linalg.norm(v)
            for side in range(2):
                sides[side].append([*(a[side]+v*(.11 if side==0 else -.11)),(h+k)*.5])
            if step:
                edge = a if k>h else b
                axis = edge[1]-edge[0]
                axis /= np.linalg.norm(axis)
                up = np.array([axis[1],-axis[0]])*np.sign(k-h)
                lips.append([*(edge[0]+axis*.13),max(h,k),*(edge[1]-axis*.13),max(h,k),*up])
            walk.append([*((a+b)*.5).mean(0),max(h,k) if step else (h+k)*.5])
        for side in range(2):
            end = b[side]+(b[1]-b[0])*(.05 if side==0 else -.05)
            sides[side].append([*end,k])
            rail = []
            for p,q in zip(sides[side],sides[side][1:]):
                n = int(np.ceil(np.linalg.norm(np.subtract(p,q))/1.4))
                rail.extend(np.linspace(p,q,n,endpoint=False).tolist())
            rails.append(rail+[sides[side][-1]])
        walks.append(walk)
    return dict(lane='four_steps',lips=lips,rails=rails,arms=walks)


@lru_cache(maxsize=1)
def beds():
    from shapely import box
    # 두 계단 사이 옛 포장의 밑면이 보이지 않도록 신사 마당 쪽으로 세 단을 내린다.
    outside = zone().buffer(-.025)
    return [(box(290.5,258.8,299.6,267.98).difference(outside),25.82),
            (box(291.3,259.79,297.64,263.4).difference(outside),28.74),
            (box(291.95,260.61,297.1,263.36).difference(outside),30.15),
            (box(292.35,261.36,296.61,263.47).difference(outside),31.32),
            (box(292.37,264.91,296.1,267.96).difference(outside),32.32)]


def terraces(plots=None):
    from shapely import constrained_delaunay_triangles, get_parts
    for shape,h in beds() if plots is None else plots:
        for poly in get_parts(shape):
            if poly.area<.02:
                continue
            caps,faces = [],[]
            for t in get_parts(constrained_delaunay_triangles(poly)):
                a,b,c = [(x,h,-y) for x,y in list(t.exterior.coords)[:3]]
                caps.append([a,b,c] if t.exterior.is_ccw else [a,c,b])
            for ring in [poly.exterior,*poly.interiors]:
                xy = list(ring.coords)
                for p,q in zip(xy,xy[1:]):
                    if np.linalg.norm(np.subtract(p,q))<.001:
                        continue
                    if poly.exterior.is_ccw:
                        p,q = q,p
                    a = np.array([p[0],h,-p[1]])
                    b = np.array([q[0],h,-q[1]])
                    down = np.array([0.,7.,0.])
                    faces.extend([[a,b,b-down],[a,b-down,a-down]])
            for key,parts,tint in [('W_ishizumi',faces,[.49,.46,.41]),('T_ground',caps,[.49,.48,.31])]:
                q = np.array(parts,dtype='f')
                n = np.cross(q[:,1]-q[:,0],q[:,2]-q[:,0])
                length = np.linalg.norm(n,axis=1)
                ok = length>1.e-6
                v = q[ok].reshape(-1,3)
                if len(v):
                    yield key,tint,v,(n[ok]/length[ok,None]).repeat(3,axis=0),v[:,[0,2]]*.5,np.arange(len(v)).reshape(-1,3)


def garden(path):
    import json
    from shapely import Point
    plants = json.loads(path.read_text())
    rng = np.random.default_rng(41628)
    # 담 갓 가까이는 수국과 잎만 두고, 참에서 내려다보는 바다 가운데는 비운다.
    for shape,h in beds()[1:]:
        x0,y0,x1,y1 = shape.bounds
        for i in range(85):
            x,y = rng.uniform([x0,y0],[x1,y1])
            p = Point(x,y)
            if not shape.contains(p) or any(k>h and other.contains(p) for other,k in beds()):
                continue
            if shape.boundary.distance(p)<.085:
                continue
            kind = 'sedge' if i%5 else 'ajisai'
            plants.append([kind,round(x,3),h-.04,round(-y,3),round(rng.uniform(.73,1.12),3),float(rng.uniform(-3,3))])
    plants.extend([['kaki',293.66,32.22,-266.66,.71,.9],['shrub',294.1,32.23,-266.14,.52,1.4],
                   ['lemon',293.58,31.24,-262.07,.94,.74],['shrub',295.15,31.22,-261.97,.49,2.1]])
    path.write_text(json.dumps(plants,separators=(',',':')))
