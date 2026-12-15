"""LN090 위층 참에서 LN083을 따라 동쪽 바다로 이어지는 능선."""
from functools import lru_cache
import json

import numpy as np
from scipy.ndimage import gaussian_filter1d
from scipy.spatial import cKDTree
from shapely import Polygon, union_all

import east_climb


@lru_cache(maxsize=2)
def courses(path):
    world = json.loads(path.read_text())
    raw = next(np.array(r['pts'])[::-1] for r in world['lanes'] if r['id']=='LN083')
    if len(raw)!=105 or np.linalg.norm(raw[0,:2]-[350.15,258.42])>.04:
        raise ValueError('LN083 지도 표본 확인')
    p = gaussian_filter1d(raw[:,:2],1.5,axis=0,mode='nearest')
    grid = np.arange(len(raw))
    # B2183의 현관 계단 아래를 남기고, 바깥쪽으로 살짝 휘어 돌담을 따라간다.
    p[:,1] -= np.interp(grid,[0,10,20,26,29,36,52,62],[0,.05,.14,.36,.37,.09,.12,0])
    v = np.gradient(p,axis=0)
    v /= np.linalg.norm(v,axis=1,keepdims=True)
    across = v[:,::-1]*[1,-1]
    width = np.interp(grid,[0,10,23,27,32,42,53,64,76,86,93,100],
                      [1.,1.03,1.,.96,1.01,1.08,.88,1.05,1.16,1.25,2.23,2.23])
    rings = p[:,None]+np.array([1,-1])[None,:,None]*across[:,None]*width[:,None,None]
    corner = east_climb.courses(path)[-1][1]
    end = np.array([corner[0],[corner[0,0],259.61]])
    start = np.array([corner[1],[corner[1,0],259.61]])
    rows = [(start,end,23.51,23.51,False)]
    rings[2] = end
    stops = [(2,23.51,0),(8,24.87,8),(15,25.21,0),(17,25.32,0),(23,26.14,5),
             (29,26.26,0),(39,26.48,0),(42,26.60,0),(46,27.24,4),
             (53,27.48,0),(61,27.77,0),(74,27.93,0),(89,28.24,0),(94,28.40,0),(100,28.40,0)]
    for (i,lo,_),(j,hi,count) in zip(stops,stops[1:]):
        n = count or j-i
        edges = np.linspace(rings[i],rings[j],n+1) if n!=j-i else rings[i:j+1]
        heights = np.linspace(lo,hi,n+1)
        for a,b,h,k in zip(edges,edges[1:],heights,heights[1:]):
            if not Polygon([*a,*b[::-1]]).is_valid:
                raise ValueError(('LN083 단면 교차',i))
            rows.append((a,b,h,k,bool(count)))
    return rows


def zone(path):
    return union_all([Polygon([*a,*b[::-1]]) for a,b,*_ in courses(path)+upper(path)])


def pads(path):
    yield from east_climb.slabs(courses(path),depth=7.6)
    yield from east_climb.slabs(upper(path),depth=3.)
    yield from east_climb.slabs(door(),depth=2.5)
    # 서쪽 접속부와 경사진 돌담 안쪽의 빈 삼각형을 아래에서 받친다.
    a = np.array([[347.32,256.66],[347.32,259.75]])
    b = np.array([[348.88,256.66],[348.88,259.75]])
    yield from east_climb.slabs([(a,b,23.60,23.50,False)],depth=3.)
    supports = []
    for a,b,h,k,_ in upper(path):
        widen = np.array([[.44,0.],[-.94,0.]])
        supports.append((a+widen,b+widen,h-.08,h-.08,False))
    yield from east_climb.slabs(supports,depth=3.)
    for a,b,h,k,step in courses(path)[1:9]:
        widen = np.array([[0.,-1.05],[0.,.67]])
        yield from east_climb.slabs([(a+widen,b+widen,h-.12,h-.12,False)],depth=3.)


@lru_cache(maxsize=2)
def profile(path):
    rows = courses(path)+upper(path)
    return (cKDTree([a.mean(0) for a,*_ in rows]),
            np.array([np.linalg.norm(a[1]-a[0])*.5 for a,*_ in rows]),
            np.array([h for a,b,h,k,step in rows]))


def grade(path,name,pos):
    if name not in ('T_ground','R_roji','T_terrace','R_informal'):
        return pos
    x,h,z = pos.T
    ids = np.flatnonzero((x>348.55)&(x<402)&(z<-257.79)&(z>-268))
    if not len(ids):
        return pos
    tree,w,level = profile(path)
    d,i = tree.query(pos[ids][:,[0,2]]*[1,-1])
    use = d<w[i]+(.42 if name=='T_ground' else .19)
    out = pos.copy()
    out[ids[use],1] = np.minimum(h[ids[use]],level[i[use]]-.13)
    if name=='R_roji':
        old = (x>347.92)&(x<354.51)&(-z>256.33)&(-z<260.46)
        out[old,1] = np.minimum(out[old,1],23.33+np.clip((x[old]-351.05)*.385,0,1.34))
    return out


def trim(name,pos,tri):
    if name not in ('R_conc_stair','W_ishizumi'):
        return tri
    x,h,y = pos[tri].mean(1).T
    y = -y
    if name=='R_conc_stair':
        cut = (x>347.48)&(x<352.7)&(y>257.77)&(y<264.81)
        cut |= (x>362.3)&(x<364.05)&(y>261.)&(y<264.6)
    else:
        cut = (x>362.65)&(x<363.95)&(y>261.02)&(y<261.94)
    return tri[~cut]


def info(path):
    lips,rails,walk = [],[[],[]],[]
    rows = courses(path)
    for i,(a,b,h,k,step) in enumerate(rows):
        axis = a[1]-a[0]
        axis /= np.linalg.norm(axis)
        if step:
            lips.append([*(a[0]+axis*.14),k,*(a[1]-axis*.055),k,axis[1],-axis[0]])
        if i:
            rails[0].append([*(a[0]+axis*.105),.5*(h+k) if step else h])
        if a[0,0]>379.6:
            rails[1].append([*(a[1]-axis*.105),h])
        walk.append([*((a+b)*.5).mean(0),k if step else (h+k)*.5])
    axis = b[1]-b[0]
    axis /= np.linalg.norm(axis)
    for j in range(2):
        rails[j].append([*(b[j]+axis*(.105 if j==0 else -.105)),k])
    rails.append(np.linspace(rails[0][-1],rails[1][-1],4).tolist())
    # 마지막 표본은 가로 난간의 충돌 폭 밖에서 멈춘다.
    walk[-1][:2] = (.75*a.mean(0)+.25*b.mean(0)).tolist()
    # 길 양쪽이 함께 휘는 마지막 참은 난간 안쪽까지 같은 단면으로 판재를 놓는다.
    planks = []
    for a,b,h,k,step in rows[-6:]:
        for t in (.125,.375,.625,.875):
            right,left = a*(1-t)+b*t
            planks.append([*right,*left,k])
    return dict(lane='east_ridge',rails=rails,lips=lips,ridge_walk=walk,planks=planks)


@lru_cache(maxsize=2)
def upper(path):
    # LN057의 아래 열다섯 단. 윗골목 삼거리와 첫 단은 같은 변을 쓴다.
    start,end,*_ = courses(path)[0]
    edges = np.linspace([end[1],start[1]],[[349.90,264.93],[347.78,264.48]],16)
    return [(a,b,23.51+i*.16,23.51+(i+1)*.16,True)
            for i,(a,b) in enumerate(zip(edges,edges[1:]))]


def door():
    # B2183. 골목에서 문까지 높이차를 골목 밖의 9단과 문 앞 참으로 나눈다.
    base = np.array([363.44,262.10])
    axis = np.array([-.18,.984])
    along = np.array([.984,.18])*.44
    edges = [base+t*axis+np.stack([along,-along]) for t in np.linspace(0,1.67,10)]
    for i,(a,b) in enumerate(zip(edges,edges[1:])):
        yield a,b,26.23+i*.192,26.23+(i+1)*.192,True
    yield edges[-1],edges[-1]+axis*.76,27.958,27.958,False


def upper_info(path):
    rails,lips,walk = [],[],[]
    for a,b,h,k,_ in upper(path):
        v = a[1]-a[0]
        v /= np.linalg.norm(v)
        lips.append([*(a[0]+v*.13),k,*(a[1]-v*.045),k,v[1],-v[0]])
        rails.append([*(a[0]+v*.11),(h+k)*.5])
        walk.append([*((a+b)*.5).mean(0),k])
    rails.append([*(b[0]+v*.11),k])
    return dict(lane='east_upper',rails=[rails],lips=lips,upper_walk=walk)


def bank_height(x,y):
    # 능선의 1m 지형과 배경 10m 지형이 만나는 곳에 둥근 흙비탈을 잇는다.
    yy = 260.8+np.maximum(0,x-384)*.19
    shoulder = np.minimum(1.,np.maximum(0,(x-378)/10))
    h = 27.08+(x-380)*.039+(y-yy)*.205
    h += shoulder*(.46*np.sin((y-yy)*.36)+.21*np.sin(x*.39))
    edge = np.minimum.reduce([x-373,425-x,y-231,292-y])
    return h-.14-np.maximum(0,7-edge)*.97


def bank(rgb):
    x,y = np.meshgrid(np.arange(373.,426.),np.arange(231.,293.))
    h = bank_height(x,y)
    dy,dx = np.gradient(h)
    v = np.stack([x,h,-y],axis=-1).reshape(-1,3)
    n = np.stack([-dx,np.ones_like(h),dy],axis=-1).reshape(-1,3)
    n /= np.linalg.norm(n,axis=1,keepdims=True)
    idx = np.arange(h.size).reshape(h.shape)[:-1,:-1].ravel()
    w = x.shape[1]
    tri = (idx[:,None]+[0,1,w+1,0,w+1,w]).reshape(-1,3)
    return 'T_ground',rgb,v.astype('f'),n.astype('f'),(v[:,[0,2]]*.5).astype('f'),tri


def garden(path,read):
    from ground import H,W,SCALE,VOID,X0,Y0,draw
    from coast import blend_border
    z = np.full((H,W),VOID,'f')
    for key,_,v,_,_,tri in read(path.with_name('SM_Terrain.glb')):
        if key=='T_ground':
            pos,tri = blend_border(v,tri)
            draw(z,pos,tri,slope=2.2)
    _,_,v,_,_,tri = bank(None)
    draw(z,v,tri,slope=2.2)
    rng = np.random.default_rng(12083)
    trees = json.loads(path.read_text())

    def plant(kind,x,y,s):
        h = float(z[round((y-Y0)*SCALE),round((x-X0)*SCALE)])
        if 17<h<36:
            trees.append([kind,round(x,3),round(h-.073,3),round(-y,3),
                          round(s,3),round(rng.uniform(-3,3),3)])

    # 가까운 나뭇가지 사이로 수로와 맞은편 섬을 남긴다.
    for x,y,s in [(357.5,252.7,.78),(370.8,251.5,.83),(379.8,252.1,.94),
                  (388.3,268.5,.92),(394.4,269.1,1.03),(404.4,263.,1.28),
                  (408.1,270.4,.92),(385.1,247.7,.67),(411.8,247.6,.83),
                  (399.,282.,1.28),(403.,275.,1.01),(383.,246.,.77)]:
        plant('kusu',x,y,s)
    for x,y in [(354.2,251.9),(362.,253.),(366.3,266.),(371.,249.),(378.3,254.6),
                (385.1,255.),(387.4,255.2),(401.,267.),(406.,259.),(411.,255.4),
                (391.,270.6),(391.,274.4),(386.,268.6),(395.,273.2),(408.,267.)]:
        plant('kaki',x,y,rng.uniform(.76,1.21))
    for i in range(32):
        x,y = rng.uniform(372,412),rng.uniform(236,250)
        plant('lemon',x,y,rng.uniform(.77,1.26))
    for i,(a,b,*_) in enumerate(courses(path.with_name('world_v11.json'))[8:],8):
        axis = a[1]-a[0]
        axis /= np.linalg.norm(axis)
        for side in ([0,1] if i>=61 else [0]):
            v = axis*(side*2-1)
            for t in (.16,.56,.87):
                x,y = a[side]*(1-t)+b[side]*t+v*rng.uniform(.21,.94)
                plant('sedge',x,y,rng.uniform(1.,1.68))
            if i%15 in (4,6,8,10,12) and (side or i<82):
                x,y = a[side]+v*rng.uniform(1.48,2.05)
                plant('ajisai' if i%3 else 'shrub',x,y,rng.uniform(.8,1.12))
    for i in range(15):
        plant('shrub',402.42+rng.uniform(.18,1.6),262.5+i*.29,rng.uniform(.91,1.24))
    path.write_text(json.dumps(trees,separators=(',',':')))
