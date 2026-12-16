"""동쪽 계단 아래 LN089. 철길 위에서 휘는 52m 골목."""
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
    raw = next(np.array(r['pts'])[:,:2] for r in world['lanes'] if r['id']=='LN089')
    p = gaussian_filter1d(raw,1.65,axis=0,mode='nearest')
    n = np.gradient(p,axis=0)[:,::-1]*[1,-1]
    n /= np.linalg.norm(n,axis=1,keepdims=True)
    w = np.interp(np.arange(len(p)),[4,11,20,30,41,46,52],[1.12,1.28,1.19,1.26,1.12,1.24,1.73])
    # 철길 위 집의 북쪽 처마를 피해 도로 폭 안에서 산 쪽으로 중심을 옮긴다.
    along = np.arange(len(p))
    p += -n*np.interp(along,[52,59,66,72,79,87,96,104],[0,.28,.69,.59,.21,.33,.56,.09])[:,None]
    w[52:] = np.interp(along[52:],[52,60,68,84,96,104],[1.73,1.06,.88,.97,.94,1.41])
    rings = p[:,None,:]+n[:,None,:]*w[:,None,None]*np.array([1,-1])[None,:,None]
    # 첫 참은 LN090을 향한 단면을 뒤집어 두 길의 이음새를 공유한다.
    rings[:6] = np.linspace(east_climb.courses(path)[0][0][::-1],rings[5],6)
    stops = [(0,12.08,0),(1,12.08,0),(5,11.44,4),(11,11.42,0),(14,11.47,0),(17,11.95,3),
             (24,12.10,0),(30,12.39,0),(36,12.47,0),(41,13.27,5),
             (44,13.33,0),(48,13.97,4),(52,14.02,0),
             (60,14.09,0),(72,14.11,0),(84,14.26,0),(96,14.38,0),(104,14.37,0)]
    rows = []
    for (start,h,_),(end,k,count) in zip(stops,stops[1:]):
        heights = np.linspace(h,k,end-start+1)
        for i in range(start,end):
            a,b = rings[i:i+2]
            if not Polygon([*a,*b[::-1]]).is_valid:
                raise ValueError(('LN089 단면 교차',i))
            rows.append((a,b,heights[i-start],heights[i+1-start],bool(count)))
    return rows


def zone(path):
    return union_all([Polygon([*a,*b[::-1]]) for a,b,*_ in courses(path)])


def approach(path):
    # LN043의 경사진 끝과 두 계단 사이를 같은 높이의 참으로 메운다.
    rows = courses(path)
    corner = rows[0][0][0]
    start = np.array([[360.71,187.09],[360.62,190.12]])
    end = np.array([[corner[0],186.91],[corner[0],190.24]])
    yield start,end,12.30,12.08,False
    a = np.array([end[0],corner])
    for i in (2,3):
        b = np.array([[rows[i][0][0,0],186.91],rows[i][0][0]])
        yield a,b,12.08,12.08,False
        a = b


def pads(path):
    yield from east_climb.slabs(approach(path))
    # x400 너머의 철길 쪽 지면은 해발 5 m까지 내려간다.
    rows = courses(path)
    yield from east_climb.slabs(rows[:52],depth=8.)
    yield from east_climb.slabs(rows[52:],depth=10.3)


@lru_cache(maxsize=2)
def profile(path):
    return cKDTree([a.mean(0) for a,*_ in courses(path)])


def grade(path,name,pos):
    if name not in ('R_roji','T_ground','T_terrace','R_informal'):
        return pos
    x,h,z = pos.T
    ids = np.flatnonzero((x>362)&(x<414)&(z<-181)&(z>-202.))
    if not len(ids):
        return pos
    rows = courses(path)
    d,i = profile(path).query(pos[ids][:,[0,2]]*[1,-1])
    widths = np.array([np.linalg.norm(a[1]-a[0])*.5 for a,*_ in rows])
    floor = np.array([min(lo,hi) for a,b,lo,hi,_ in rows])
    use = d<widths[i]+(.48 if name=='T_ground' else .21)
    out = pos.copy()
    out[ids[use],1] = np.minimum(h[ids[use]],floor[i[use]]-.14)
    return out


def info(path):
    rails = [[],[]]
    lips = []
    walk = []
    rows = courses(path)
    for i,(a,b,h,k,step) in enumerate(rows):
        cross = a[1]-a[0]
        cross /= np.linalg.norm(cross)
        if step:
            edge = a if k>h else b
            axis = edge[1]-edge[0]
            axis /= np.linalg.norm(axis)
            up = np.array([axis[1],-axis[0]])*np.sign(k-h)
            lips.append([*(edge[0]+axis*.13),max(h,k),*(edge[1]-axis*.13),max(h,k),*up])
        for j in range(2):
            rails[j].append([*(a[j]+cross*(.12 if j==0 else -.12)),(h+k)*.5 if step else h])
        walk.append([*((a+b)*.5).mean(0),max(h,k) if step else (h+k)*.5])
    for j in range(2):
        across = b[1]-b[0]
        rails[j].append([*(b[j]+across/np.linalg.norm(across)*(.12 if j==0 else -.12)),k])
    # 열차 쪽 짧은 전망 참. 안쪽은 위 계단 난간 기둥부터 이어지고 바깥은 접속로를 비운다.
    rails[0] = [[362.02,187.04,12.08],[362.76,187.04,12.08]]+rails[0][3:]
    rails.append([rails[0][-1],[*b.mean(0),k],rails[1][-1]])
    return dict(lane='east_spur',rails=rails,lips=lips,spur_walk=walk)


def garden(path,read):
    """집 사이에 남은 비탈의 감귤밭과 LN089 돌담 위 화단."""
    from coast import blend_border
    from ground import H,W,VOID,SCALE,X0,Y0,draw
    z = np.full((H,W),VOID,'f')
    for key,_,pos,_,_,tri in read(path.with_name('SM_Terrain.glb')):
        if key=='T_ground':
            pos,tri = blend_border(pos,tri)
            draw(z,pos,tri,slope=1.75)
    trees = json.loads(path.read_text())
    rng = np.random.default_rng(12089)
    rows = courses(path.with_name('world_v11.json'))

    def plant(kind,x,y,s):
        foot = float(z[round((y-Y0)*SCALE),round((x-X0)*SCALE)])
        if 6<foot<24:
            trees.append([kind,round(x,3),round(foot-.064,3),round(-y,3),round(s,3),
                          round(rng.uniform(-3,3),3)])

    for x,y,s in [(372.7,208.8,.92),(373.9,192.2,.81),(390.7,200.6,.91),
                  (388.55,192.52,.79),(365.5,218.7,1.04),(377.6,232.3,1.18)]:
        plant('kusu',x,y,s)
    for x,y in [(367,190.9),(374,216),(369,211.6),(368,223.4),(380,189.4),
                (390.7,184.9),(383.2,191.2),(366.4,233.6),(371.3,243.4)]:
        plant('kaki',x,y,rng.uniform(.73,1.02))
    for i in range(3):
        for j in range(5):
            x = 367.48+3.08*i-.49*j
            y = 194.84+3.08*j+.41*i
            if (i,j) not in [(0,2),(2,4)]:
                plant('lemon',x,y,rng.uniform(.83,1.27))
            for k in range(6):
                plant('sedge',x+rng.uniform(-.81,.78),y+rng.uniform(-1.5,1.5),rng.uniform(.88,1.52))
    for i,(a,b,_,_,_) in enumerate(rows[5:52],5):
        cross = a[1]-a[0]
        cross /= np.linalg.norm(cross)
        for t in [.16,.73]:
            x,y = a[1]*(1-t)+b[1]*t+cross*rng.uniform(.28,.82)
            plant('sedge',x,y,rng.uniform(.88,1.52))
        if i%18 in (2,4,6,7,9,12):
            x,y = a[1]+cross*rng.uniform(.79,1.24)
            plant('shrub' if i%3 else 'ajisai',x,y,rng.uniform(.82,1.33))
    for i in range(32):
        x,y = 389.1+rng.uniform(.5,2.3),184.6+i*.21
        plant('ajisai' if i%4==0 else 'shrub',x,y,rng.uniform(.74,1.21))
    path.write_text(json.dumps(trees,separators=(',',':')))
