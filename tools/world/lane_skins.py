#!/usr/bin/env python3
"""골목 끝 석축(N094)과 찻집 문(N100)의 재질을 만든다.
- p_stone_yatsumi: 네모난 자연석을 비스듬히 쌓고 흰 모르타르로 메운 벽. 한 변 2.5 m로 이어 붙는다.
- p_stone_quoin: 모서리에 물린 다듬은 돌. 가운데가 모서리이고 돌 바깥은 비친다. 폭 1.7 m, 높이 3.42 m.
- p_glass_leaf: 옛 미닫이의 잎무늬 유리. 한 변 0.6 m로 이어 붙는다.
python3 tools/world/lane_skins.py 로 다시 만들고, HillEnd.gd와 TeaLane.gd가 쓴다."""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree

OUT = Path(__file__).resolve().parents[2]/'game/assets/textures/gen'
TONES = np.array([[172,160,137],[158,149,130],[180,168,146],[163,157,140],[150,149,136],[176,154,127],[154,153,143],[181,160,132],[167,162,147],[147,146,136]],float)/255
MORTAR = np.array([196,190,174],float)/255


def noise(rng,shape,sizes,wrap):
    total = np.zeros(shape)
    for size,weight in sizes:
        layer = gaussian_filter(rng.standard_normal(shape),size,mode='wrap' if wrap else 'nearest')
        total += weight*layer/layer.std()
    return total


def slope(height,metre,wrap):
    """높이(m)를 OpenGL 방향의 노멀맵으로."""
    if wrap:
        dx = (np.roll(height,-1,1)-np.roll(height,1,1))/(2*metre)
        dy = (np.roll(height,-1,0)-np.roll(height,1,0))/(2*metre)
    else:
        dy,dx = np.gradient(height,metre)
    n = np.dstack([-dx,dy,np.ones_like(dx)])
    n /= np.linalg.norm(n,axis=2,keepdims=True)
    return np.uint8(np.clip(n*.5+.5,0,1)*255+.5)


def skin(rng,tone,inside,tilt,metre,wrap):
    """돌 색, 돌 안쪽 거리(m), 돌마다의 기울기로 색과 높이를 만든다."""
    shape = inside.shape
    rough = noise(rng,shape,[(9,.55),(4,.35),(1.6,.3)],wrap)
    fine = noise(rng,shape,[(.7,1.)],wrap)
    stain = noise(rng,shape,[(26,1.)],wrap)
    face = np.clip(inside/.022,0,1)
    face = face*face*(3-2*face)
    height = face*(.016+tilt+.0032*rough)+.0006*fine
    stone = tone*(1+.055*rough+.045*fine+.05*stain)[...,None]
    # 돌 가장자리에 때가 앉아 돌과 모르타르가 갈려 보인다.
    stone = stone*(1-.20*np.exp(-np.maximum(inside,0)/.010))[...,None]
    mortar = MORTAR*(1+.03*fine+.06*stain)[...,None]
    mix = np.clip(inside/.005+.5,0,1)[...,None]
    return mortar*(1-mix)+stone*mix,height


def wall():
    n,size = 1024,2.5
    rng = np.random.default_rng(94)
    metre = size/n
    y,x = np.mgrid[0:n,0:n]*metre
    # 비틀어 돌의 변이 곧지 않게 한다.
    x = x+.008*noise(rng,(n,n),[(20,1.),(5,.35)],True)
    y = y+.008*noise(rng,(n,n),[(20,1.),(5,.35)],True)
    seeds = []
    step = size/5
    for i in range(5):
        for j in range(5):
            for half in (0.,.5):
                seeds.append(((i+half)*step+rng.uniform(-.075,.075),(j+half)*step+rng.uniform(-.065,.065)))
    seeds = np.array(seeds)%size
    count = len(seeds)
    many = np.concatenate([seeds+[a*size,b*size] for a in (-1,0,1) for b in (-1,0,1)])
    dist,near = cKDTree(many).query(np.stack([x,y],2).reshape(-1,2),k=5)
    p = np.stack([x,y],2).reshape(-1,2)
    first = many[near[:,0]]
    edge = np.full(len(p),9.)
    for k in range(1,5):
        other = many[near[:,k]]
        away = other-first
        long = np.linalg.norm(away,axis=1)
        gap = (((first+other)*.5-p)*away).sum(1)/long
        # 부드러운 최솟값이라 돌의 귀가 둥글다.
        h = np.clip(.5+.5*(edge-gap)/.014,0,1)
        edge = edge*(1-h)+gap*h-.014*h*(1-h)
    which = near[:,0]%count
    width = rng.uniform(.006,.013,count)
    inside = (edge-width[which]).reshape(n,n)
    lean = rng.uniform(-.045,.045,(count,2))
    tilt = ((p-first)*lean[which]).sum(1).reshape(n,n)
    tone = (TONES[rng.permutation(np.arange(count)%len(TONES))]*rng.uniform(.92,1.06,(count,1)))[which].reshape(n,n,3)
    color,height = skin(rng,tone,inside,tilt,metre,True)
    save('p_stone_yatsumi',color,slope(height,metre,True))


def quoin():
    wide,high,rows = 1.7,3.42,9
    w,h = 512,1024
    rng = np.random.default_rng(97)
    y,x = np.mgrid[0:h,0:w].astype(float)
    x = (x+.5)/w*wide-wide/2
    y = (y+.5)/h*high
    # 점의 가로세로 크기가 거의 같다(3.3 mm).
    x = x+.004*noise(rng,(h,w),[(14,1.)],False)*np.clip(np.abs(x)/.05,0,1)
    y = y+.004*noise(rng,(h,w),[(14,1.)],False)
    tall = high/rows
    row = np.clip((y/tall).astype(int),0,rows-1)
    left = np.array([[.62,.40][i%2]+rng.uniform(-.05,.05) for i in range(rows)])
    right = np.array([[.38,.60][i%2]+rng.uniform(-.05,.05) for i in range(rows)])
    reach = np.where(x<0,left[row]+x,right[row]-x)
    part = y-row*tall
    side = np.minimum(part,tall-part)
    k = np.clip(.5+.5*(side-reach)/.03,0,1)
    inside = side*(1-k)+reach*k-.03*k*(1-k)-.008
    tones = np.array([[172,165,146],[163,158,143],[180,171,151],[158,156,144],[171,160,143]],float)/255
    tone = tones[rng.integers(0,5,rows)][row]
    color,height = skin(rng,tone,inside,np.zeros_like(inside),wide/w,False)
    alpha = np.clip((inside+.020)/.004+.5,0,1)
    save('p_stone_quoin',np.dstack([color,alpha]),slope(height,wide/w,False))


def glass():
    """바늘잎처럼 갈라진 결마다 조금씩 다른 쪽을 보는 유리. 빛이 조각조각 갈린다."""
    n,size = 512,.6
    rng = np.random.default_rng(100)
    metre = size/n
    height = np.zeros((n,n))
    shade = np.zeros((n,n))
    for _ in range(900):
        at = rng.uniform(0,n,2)
        way = rng.uniform(0,2*np.pi)
        long,thin = rng.uniform(18,46),rng.uniform(3,8)
        r = int(long)+2
        gy,gx = np.mgrid[-r:r+1,-r:r+1]
        u = gx*np.cos(way)+gy*np.sin(way)
        v = -gx*np.sin(way)+gy*np.cos(way)
        # 한쪽은 날카롭고 한쪽은 완만한 잎 하나
        wide = thin*np.clip(1-np.abs(u)/long,0,1)
        leaf = np.where((v>-wide*.25)&(v<wide),1-(v+wide*.25)/np.maximum(wide*1.25,.01),0)
        iy = (gy+int(at[0]))%n
        ix = (gx+int(at[1]))%n
        height[iy,ix] = np.maximum(height[iy,ix],leaf*rng.uniform(.4,1.))
        shade[iy,ix] += leaf*rng.uniform(-.6,1.)*.09
    height = gaussian_filter(height,.8,mode='wrap')*.0011
    cloud = noise(rng,(n,n),[(60,1.),(20,.5)],True)
    tone = np.array([168,163,142],float)/255
    save('p_glass_leaf',tone*(1+np.clip(gaussian_filter(shade,.7,mode='wrap'),-.2,.3)+.08*cloud)[...,None],slope(height,metre,True))


def save(key,color,normal):
    Image.fromarray(np.uint8(np.clip(color,0,1)*255+.5)).save(OUT/f'{key}_Color.png')
    Image.fromarray(normal).save(OUT/f'{key}_NormalGL.png')


if __name__=='__main__':
    wall()
    quoin()
    glass()
