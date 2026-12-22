"""LN048 옹벽 위 아파트 현관. 문에서 길로 갈수록 비탈의 횡단 기울기에 맞춘다."""
import json
from pathlib import Path

import numpy as np
from thresholds import slab, axes

DOORS = json.loads((Path(__file__).resolve().parents[2]/'game/world/EastDoors.json').read_text())


def trim(pos,tri):
    # 길 옆에 남은 빈 다리 하나와 문에서 옆으로 빗나간 상판 셋만 뺀다.
    x,h,z = pos[tri].mean(1).T
    old = np.zeros(len(x),bool)
    for left,north,top in [(319.6,165.18,16.31),(326.09,168.5,16.05),
                           (331.07,171.14,15.47),(337.2,174.09,14.91)]:
        old |= (x>left)&(x<left+1.85)&(-z>north)&(-z<north+2.2)&(h>top-.21)&(h<top+.01)
    return tri[~old]


def pads():
    for row in DOORS:
        origin = np.array(row['door'])
        front = np.array([row['normal'][0],0,row['normal'][1]])
        side = axes(front)[0]
        half = row['half']
        length = row['depth']+.13
        part = slab(origin,front,-half,half,-.065,length,0,.235)
        v,n = part[2:4]
        u = (v-origin)@side
        t = np.clip((v-origin)@front/length,0,1)
        v += np.outer(t*u*row['skew'],front)
        v[:,1] += t*(row['street']+u*row['grade']-origin[1])
        a,b,c = v.reshape(-1,3,3).transpose(1,0,2)
        normal = np.cross(b-a,c-a)
        n[:] = np.repeat(normal/np.linalg.norm(normal,axis=1,keepdims=True),3,axis=0)
        yield part


def paving(z,mask,x0,y0,scale):
    # 문짝 바로 앞까지만 열고 양쪽 난간과 그 아래 빈 공간은 남긴다.
    for row in DOORS:
        x,h,nz = row['door']
        nx,nz_dir = row['normal']
        iy,ix = np.indices((6*scale,6*scale))
        iy += (int(-nz)-2-y0)*scale
        ix += (int(x)-3-x0)*scale
        dx,dz = ix/scale+x0-x,-iy/scale-y0-nz
        u,d = dx*nz_dir-dz*nx,dx*nx+dz*nz_dir
        deck = (abs(u)<row['half']-.055)&(d>.24)&(d<row['depth']+u*row['skew']+.38)
        mask[iy[deck],ix[deck]] = False


def garden(path,read):
    # 나무는 길 바깥의 높은 단에만 심는다. 돌담 밑이나 집터에 빠진 표본은 버린다.
    from ground import draw, H, W, X0, Y0, SCALE, VOID
    surface = np.full((H,W),VOID,np.float32)
    for source,key in [('Terrain','T_ground'),('Paths','T_terrace')]:
        for name,_,v,_,_,tri in read(path.with_name('SM_'+source+'.glb')):
            if name==key:
                draw(surface,v,tri,slope=.42)
    trees = json.loads(path.read_text())
    rng = np.random.default_rng(11248)

    def plant(kind,x,y,scale):
        h = float(surface[round((y-Y0)*SCALE),round((x-X0)*SCALE)])
        if 16.45<h<19.45:
            trees.append([kind,round(x,3),round(h-.043,3),round(-y,3),round(scale,3),round(rng.uniform(-3,3),3)])

    plant('kusu',318.8,177,.83)
    plant('lemon',315.8,185,1.12)
    plant('lemon',316.9,182.1,1.29)
    plant('lemon',322,173.5,1.36)
    plant('lemon',327,175,1.09)
    plant('lemon',332,178,1.22)
    for i in range(37):
        y = 188.33-i*.343
        x = 313.94+(188.33-y)*.281+rng.uniform(-.12,.42)
        flower = i%13 in (2,4,5,7,12)
        plant('ajisai' if flower else 'sedge',x,y,rng.uniform(.83,1.5))
    for i in range(57):
        x = 318.95+.36*i
        y = 171.44+.459*(x-319)+rng.uniform(-.21,.39)
        plant('shrub' if i%8==0 else 'sedge',x,y,rng.uniform(.64,1.13))
    path.write_text(json.dumps(trees,separators=(',',':')))
