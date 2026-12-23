#!/usr/bin/env python3
"""골목 석축과 찻집 문(N094·N100·N034)의 재질을 만든다.
- p_stone_yatsumi: 네모난 자연석을 비스듬히 쌓고 흰 모르타르로 메운 벽. 한 변 2.5 m로 이어 붙는다.
- p_stone_quoin: 모서리에 물린 다듬은 돌. 가운데가 모서리이고 돌 바깥은 비친다. 폭 1.7 m, 높이 3.42 m.
- p_stone_ishigaki: 줄을 맞춰 가며 불규칙하게 쌓은 큰 화강암(N034·N036). 틈이 좁고 어둡다. 한 변 2.6 m로 이어 붙는다.
- p_stone_grain: 줄눈 없는 화강암 결. CarvedWall.gd가 입체로 쌓는 돌에 입힌다. 한 변 1.6 m로 이어 붙는다.
- p_conc_pebbled: 겉이 닳아 잔돌이 드러난 시멘트. WornSteps.gd의 계단. 한 변 1.2 m로 이어 붙는다.
- p_stone_aged: 비스듬히 쌓은 누런 막돌(N017). 틈이 좁고 흙과 이끼가 끼었으며 검은 물때가 앉았다. 한 변 3 m로 이어 붙는다.
- p_conc_streaked: 검은 물때가 흘러내린 난간벽 시멘트(N017). 한 변 2.4 m로 이어 붙는다.
- p_asphalt_worn: 닳아서 굵은 자갈이 드러난 비탈길 아스팔트(N017). 한 변 1.6 m로 이어 붙는다.
- p_block_stained: 줄눈이 가늘고 비 얼룩이 흘러내린 블록담(N035). 한 변 2.4 m, 블록은 40×20 cm다.
- p_fence_rust: 온통 녹슨 골함석(N033). 한 변 1.92 m, 골 하나가 64 mm다.
- p_bank_mortar: 비탈에 바른 시멘트가 낡아 얼룩지고 군데군데 벗겨진 옹벽(N022). 가로세로 3 m, 세로 끝이 바닥이다.
- p_sprig: 잔잎이 달린 잔가지 한 장(가로세로 0.34 m, 바탕은 투명). 색은 게임에서 입힌다.
- p_glass_leaf: 옛 미닫이의 잎무늬 유리. 한 변 0.6 m로 이어 붙는다.
python3 tools/world/lane_skins.py 로 다시 만들고, 동부 골목 스크립트가 쓴다."""
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw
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


def ishigaki():
    n,size = 1024,2.6
    rng = np.random.default_rng(34)
    metre = size/n
    y,x = np.mgrid[0:n,0:n]*metre
    x = (x+.012*noise(rng,(n,n),[(26,1.),(6,.35)],True))%size
    y = y+.012*noise(rng,(n,n),[(26,1.),(6,.35)],True)+.030*noise(rng,(n,n),[(95,1.)],True)
    y = y%size
    edges = np.cumsum([0.,.46,.58,.40,.62,.54])
    edges = edges/edges[-1]*size
    inside = np.full((n,n),-1.)
    which = np.zeros((n,n),int)
    lean = np.zeros((n,n))
    spots = []
    for r in range(5):
        low,high = edges[r],edges[r+1]
        tall = high-low
        cuts = [0.]
        while cuts[-1]<size-tall*.7:
            cuts.append(cuts[-1]+tall*rng.choice([.75,1.05,1.35,1.9]))
        cuts = np.array(cuts)/cuts[-1]*size+rng.uniform(0,size)
        skew = rng.uniform(-.17,.17,len(cuts))
        skew[-1] = skew[0]
        for c in range(len(cuts)-1):
            # 넓은 돌 가운데 몇은 위아래 두 장으로 나뉜다.
            halves = [(low,high)]
            if cuts[c+1]-cuts[c]<tall*1.2 and rng.random()<.30:
                mid = low+tall*rng.uniform(.36,.64)
                halves = [(low,mid),(mid,high)]
            for a,b in halves:
                t = (y-low)/tall-.5
                u = (x-cuts[c]+size*.25)%size-size*.25
                left = u-skew[c]*t*tall
                right = (cuts[c+1]-cuts[c])+skew[c+1]*t*tall-u
                gap = np.full((n,n),9.)
                for d in (left,right,y-a,b-y):
                    h = np.clip(.5+.5*(gap-d)/.075,0,1)
                    gap = gap*(1-h)+d*h-.075*h*(1-h)
                here = (gap>inside)&(y>=a)&(y<b)&(left>-.02)&(right>-.02)
                inside[here] = gap[here]
                which[here] = len(spots)
                tip = rng.uniform(-.06,.06,2)
                lean[here] = (u*tip[0]+(y-(a+b)/2)*tip[1])[here]
                spots.append(1)
    count = len(spots)
    tones = np.array([[151,145,131],[136,134,126],[163,154,136],[128,127,120],[150,137,118],[143,141,134],[156,147,127]],float)/255
    tone = (tones[rng.permutation(np.arange(count)%len(tones))]*rng.uniform(.90,1.08,(count,1)))[which]
    inside = inside-.004
    lump = noise(rng,(n,n),[(34,1.)],True)
    chip = noise(rng,(n,n),[(11,1.),(5,.5)],True)
    fine = noise(rng,(n,n),[(1.7,.7),(.7,.7)],True)
    face = np.clip(inside/.045,0,1)
    face = np.sqrt(np.clip(face*(2-face),0,1))
    height = face*(.034+lean+.0045*lump+.0030*chip)+.0007*fine
    stain = noise(rng,(n,n),[(40,1.),(14,.4)],True)
    # 물때는 위에서 아래로 길게 번진다.
    drip = gaussian_filter(rng.standard_normal((n,n)),(60,7),mode='wrap')
    drip = np.clip(drip/drip.std()-.5,0,2)
    color = tone*(1+.05*chip+.055*fine+.05*stain-.055*drip)[...,None]
    color *= (1-.34*np.exp(-np.maximum(inside,0)/.012))[...,None]
    joint = np.array([74,69,58],float)/255*(1+.12*fine)[...,None]
    # 틈의 몇 군데에는 흙과 시멘트가 남아 밝다.
    patch = np.clip(noise(rng,(n,n),[(30,1.)],True)-.9,0,1)[...,None]
    joint = joint*(1-patch)+MORTAR*.86*patch
    mix = np.clip(inside/.006+.5,0,1)[...,None]
    save('p_stone_ishigaki',joint*(1-mix)+color*mix,slope(height,metre,True))


def aged():
    n,size = 1024,3.
    rng = np.random.default_rng(17)
    metre = size/n
    y,x = np.mgrid[0:n,0:n]*metre
    x = x+.010*noise(rng,(n,n),[(24,1.),(6,.45)],True)
    y = y+.010*noise(rng,(n,n),[(24,1.),(6,.45)],True)
    step = size/5
    seeds = np.array([((i+half)*step+rng.uniform(-.125,.125),(j+half)*step+rng.uniform(-.115,.115))
        for i in range(5) for j in range(5) for half in (0.,.5)])%size
    count = len(seeds)
    many = np.concatenate([seeds+[a*size,b*size] for a in (-1,0,1) for b in (-1,0,1)])
    p = np.stack([x,y],2).reshape(-1,2)
    near = cKDTree(many).query(p,k=7)[1]
    first = many[near[:,0]]
    edge = np.full(len(p),9.)
    for k in range(1,7):
        away = many[near[:,k]]-first
        gap = ((first+away*.5-p)*away).sum(1)/np.linalg.norm(away,axis=1)
        h = np.clip(.5+.5*(edge-gap)/.022,0,1)
        edge = edge*(1-h)+gap*h-.022*h*(1-h)
    which = near[:,0]%count
    inside = (edge-rng.uniform(.002,.006,count)[which]).reshape(n,n)
    lean = rng.uniform(-.085,.085,(count,2))
    tilt = ((p-first)*lean[which]).sum(1).reshape(n,n)
    tones = np.array([[158,151,129],[146,141,123],[168,160,137],[136,133,120],[156,148,126],[146,144,133],[163,151,125],[133,131,121],[152,146,129],[163,143,114]],float)/255
    tone = (tones[rng.permutation(np.arange(count)%len(tones))]*rng.uniform(.88,1.08,(count,1)))[which].reshape(n,n,3)
    lump = noise(rng,(n,n),[(30,1.)],True)
    chip = noise(rng,(n,n),[(10,1.),(4,.6)],True)
    fine = noise(rng,(n,n),[(1.7,.8),(.7,.7)],True)
    face = np.clip(inside/.040,0,1)
    face = np.sqrt(np.clip(face*(2-face),0,1))
    height = face*(.030+tilt+.005*lump+.0042*chip)+.0008*fine
    color = tone*(1+.075*chip+.07*fine+.05*lump)[...,None]
    # 검은 물때는 넓게 번지며 돌의 거친 자리부터 앉는다.
    cloud = noise(rng,(n,n),[(75,1.),(24,.45)],True)
    drip = gaussian_filter(rng.standard_normal((n,n)),(70,9),mode='wrap')
    soot = np.clip(.42*cloud+.30*drip/drip.std()+.16*chip-.06,0,1)[...,None]*.80
    color = color*(1-soot)+np.array([66,65,60],float)/255*(1+.10*fine)[...,None]*soot
    color *= (1-.45*np.exp(-np.maximum(inside,0)/.013))[...,None]
    moss = np.clip(noise(rng,(n,n),[(34,1.),(9,.4)],True)-.2,0,1)[...,None]
    joint = (np.array([58,54,44],float)*(1-moss)+np.array([84,98,50],float)*moss)/255*(1+.15*fine)[...,None]
    creep = moss*np.exp(-np.maximum(inside,0)/.014)[...,None]*.6
    color = color*(1-creep)+np.array([92,104,56],float)/255*creep
    mix = np.clip(inside/.005+.5,0,1)[...,None]
    save('p_stone_aged',joint*(1-mix)+color*mix,slope(height,metre,True))


def grain():
    # 줄눈 없는 화강암 결. 돌의 색은 CarvedWall.gd가 점 색으로 곱하므로 밝고 옅게 둔다.
    n,size = 1024,1.6
    rng = np.random.default_rng(23)
    broad = noise(rng,(n,n),[(90,1.),(30,.6)],True)
    lump = noise(rng,(n,n),[(22,1.),(9,.6)],True)
    chip = noise(rng,(n,n),[(4.5,1.),(2.2,.6)],True)
    fine = noise(rng,(n,n),[(1.3,.9),(.6,.6)],True)
    # 정으로 떼어 낸 면의 각진 자국
    ridge = -np.abs(noise(rng,(n,n),[(16,1.),(7,.4)],True))
    color = np.array([222,219,211],float)/255*(1+.055*broad+.05*lump+.06*chip+.075*fine)[...,None]
    dark = np.clip(fine-1.35,0,1)[...,None]*.55
    color = color*(1-dark)+np.array([70,66,60],float)/255*dark
    stain = np.clip(.55*broad+.45*lump+.40*chip-.30,0,1)[...,None]*.72
    color = color*(1-stain)+np.array([104,102,95],float)/255*stain
    warm = np.clip(noise(rng,(n,n),[(48,1.),(14,.6)],True)-.75,0,1)[...,None]*.25
    color = color*(1-warm)+np.array([205,168,112],float)/255*warm
    save('p_stone_grain',color,slope(.0035*ridge+.0022*lump+.0016*chip+.0004*fine,size/n,True))


def streaked():
    n,size = 1024,2.4
    rng = np.random.default_rng(18)
    broad = noise(rng,(n,n),[(70,1.),(20,.5)],True)
    grit = noise(rng,(n,n),[(2.4,.8),(.8,.8)],True)
    wide = gaussian_filter(rng.standard_normal((n,n)),(150,16),mode='wrap')
    thin = gaussian_filter(rng.standard_normal((n,n)),(110,4),mode='wrap')
    soot = np.clip(.40*wide/wide.std()+.22*thin/thin.std()+.20*broad+.30,0,1)[...,None]*.86
    color = np.array([160,156,145],float)/255*(1+.05*broad+.05*grit)[...,None]
    color = color*(1-soot)+np.array([50,50,47],float)/255*(1+.08*grit)[...,None]*soot
    save('p_conc_streaked',color,slope(.0009*grit+.002*broad,size/n,True))


def worn():
    n,size = 1024,1.6
    rng = np.random.default_rng(19)
    side = 150
    grid = (np.stack(np.meshgrid(np.arange(side),np.arange(side)),2).reshape(-1,2)+rng.uniform(0,1,(side*side,2)))*(n/side)
    many = np.concatenate([grid+[a*n,b*n] for a in (-1,0,1) for b in (-1,0,1)])
    y,x = np.mgrid[0:n,0:n].astype(float)
    dist,near = cKDTree(many).query(np.stack([x,y],2).reshape(-1,2),k=2)
    which = (near[:,0]%len(grid)).reshape(n,n)
    inside = ((dist[:,1]-dist[:,0])/(n/side)).reshape(n,n)
    stone = np.clip(inside*3.2,0,1)
    shade = rng.normal(0,1,len(grid))[which]
    broad = noise(rng,(n,n),[(24,1.),(9,.7)],True)
    fine = noise(rng,(n,n),[(1.1,1.)],True)
    # 자갈 몇 알은 밝게 드러나고, 사이는 검은 아스팔트로 찬다.
    bare = np.clip(shade*.5+.18*broad+.25,0,1.4)*stone
    level = 56+34*bare+4*fine+7*broad
    color = np.dstack([level*1.01,level,level*.985])/255
    height = stone*(.0016+.0011*np.clip(shade,-1,2))+.0002*fine
    save('p_asphalt_worn',color,slope(height,size/n,True))


def pebbled():
    # 겉이 닳아 잔돌이 드러난 시멘트. 계단과 비탈길에 쓴다.
    n,size = 1024,1.2
    rng = np.random.default_rng(29)
    side = 130
    grid = (np.stack(np.meshgrid(np.arange(side),np.arange(side)),2).reshape(-1,2)+rng.uniform(0,1,(side*side,2)))*(n/side)
    many = np.concatenate([grid+[a*n,b*n] for a in (-1,0,1) for b in (-1,0,1)])
    y,x = np.mgrid[0:n,0:n].astype(float)
    dist,near = cKDTree(many).query(np.stack([x,y],2).reshape(-1,2),k=2)
    which = (near[:,0]%len(grid)).reshape(n,n)
    stone = np.clip(((dist[:,1]-dist[:,0])/(n/side)).reshape(n,n)*2.6,0,1)
    shade = rng.normal(0,1,len(grid))[which]
    warm = rng.normal(0,1,len(grid))[which]
    broad = noise(rng,(n,n),[(80,1.),(26,.6)],True)
    lump = noise(rng,(n,n),[(14,1.),(5,.6)],True)
    fine = noise(rng,(n,n),[(1.1,1.)],True)
    # 덜 닳은 자리는 매끈한 시멘트가 남아 잔돌을 덮는다.
    bare = np.clip(.55+.42*broad+.30*lump,0,1)*stone
    color = np.array([186,180,166],float)/255*(1+.045*broad+.06*lump+.05*fine)[...,None]
    grit = np.dstack([164+30*shade+9*warm,160+30*shade+3*warm,150+30*shade-7*warm])/255
    color = color*(1-.62*bare[...,None])+grit*.62*bare[...,None]
    color *= (1-.30*np.clip(.55+.42*broad+.30*lump,0,1)*(1-stone))[...,None]
    save('p_conc_pebbled',color,slope(bare*(.0011+.0006*np.clip(shade,-1,2))+.0009*lump+.0002*fine,size/n,True))


def blocks():
    n,size = 1024,2.4
    rng = np.random.default_rng(35)
    metre = size/n
    y,x = np.mgrid[0:n,0:n]*metre
    row = (y/.2).astype(int)
    u = (x+.2*(row%2))%size
    col = (u/.4).astype(int)
    fx,fy = u%.4,y%.2
    inside = np.minimum(np.minimum(fx,.4-fx),np.minimum(fy,.2-fy))-.0045
    tone = np.array([156,150,137],float)/255*rng.uniform(.91,1.07,(12,6))[row,col][...,None]
    broad = noise(rng,(n,n),[(60,1.),(18,.5)],True)
    grit = noise(rng,(n,n),[(2.2,.8),(.7,.9)],True)
    # 빗물 자국은 세로로 길고 자리마다 짙기가 다르다.
    drip = gaussian_filter(rng.standard_normal((n,n)),(110,5),mode='wrap')
    drip = np.clip(drip/drip.std()-.3,0,2.2)
    color = tone*(1+.055*broad+.05*grit-.075*drip)[...,None]
    joint = np.array([112,106,94],float)/255*(1+.06*broad+.05*grit-.06*drip)[...,None]
    mix = np.clip(inside/.003+.5,0,1)[...,None]
    height = np.clip(inside/.006,0,1)*.0035+.0005*grit
    save('p_block_stained',joint*(1-mix)+color*mix,slope(height,metre,True))


def rust():
    n,size = 1024,1.92
    rng = np.random.default_rng(33)
    metre = size/n
    x = np.mgrid[0:n,0:n][1]*metre
    wave = np.cos(x/.064*2*np.pi)
    broad = noise(rng,(n,n),[(70,1.),(24,.6)],True)
    grit = noise(rng,(n,n),[(2.6,.7),(.8,.8)],True)
    # 녹은 골을 따라 세로로 흐르고, 드물게 칠과 아연이 남아 있다.
    run = gaussian_filter(rng.standard_normal((n,n)),(150,4),mode='wrap')
    run = run/run.std()
    spot = gaussian_filter(rng.standard_normal((n,n)),(15,4),mode='wrap')
    spot = np.clip((spot/spot.std()-2.45)/.35,0,1)
    dark = np.clip(.5+.30*run+.16*broad,0,1)[...,None]
    color = np.array([116,74,54],float)/255*(1-dark)+np.array([74,49,41],float)/255*dark
    color = color*(1+.09*wave+.05*grit)[...,None]
    color = color*(1-.55*spot[...,None])+np.array([139,132,118],float)/255*.55*spot[...,None]
    save('p_fence_rust',color,slope(.009*wave+.00008*grit,metre,True))


def bank():
    n,size = 1024,3.
    rng = np.random.default_rng(22)
    metre = size/n
    broad = noise(rng,(n,n),[(80,1.),(26,.6)],True)
    lump = noise(rng,(n,n),[(34,1.),(11,.45),(4,.2)],True)
    grit = noise(rng,(n,n),[(2.4,.8),(.8,.8)],True)
    drip = gaussian_filter(rng.standard_normal((n,n)),(120,7),mode='wrap')
    drip = np.clip(drip/drip.std()+.1,0,2.4)
    # 시멘트가 떨어져 자갈 섞인 누런 속이 드러난 자리
    bare = np.clip((noise(rng,(n,n),[(48,1.),(13,.35),(4,.12)],True)-1.0)/.10,0,1)
    pebble = noise(rng,(n,n),[(6,1.),(3,.5)],True)
    skin_ = np.array([116,115,108],float)/255*(1+.07*broad+.04*lump+.04*grit-.13*drip)[...,None]
    core = np.array([98,89,72],float)/255*(1+.13*pebble+.06*grit+.05*broad)[...,None]
    color = skin_*(1-bare[...,None])+core*bare[...,None]
    edge = np.clip(1-abs(bare-.5)*2,0,1)[...,None]
    color = color*(1-.30*edge)
    # 이끼는 물이 흐르는 자리에 엷게 앉는다.
    moss = np.clip(.5*drip+.35*broad-.75,0,.55)[...,None]
    color = color*(1-moss)+np.array([70,74,48],float)/255*(1+.08*grit)[...,None]*moss
    height = .010*lump*.5-.012*bare+.0035*pebble*bare+.0005*grit
    save('p_bank_mortar',color,slope(height,metre,True))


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


def sprig():
    """밑에서 갈라져 올라가는 잔가지와 잎. 3배로 그려 줄인다."""
    n = 512; big = n*3; metre = .34/big
    rng = np.random.default_rng(23)
    canvas = Image.new('RGBA',(big,big),(0,0,0,0)); pen = ImageDraw.Draw(canvas)
    twigs,leaves = [],[]
    def grow(at,way,long,wide,depth):
        steps = 8
        for i in range(steps):
            to = at+np.array([np.sin(way),-np.cos(way)])*long/steps
            twigs.append((at,to,wide)); at = to
            way += rng.normal(0,.07)
            for side in (-1,1):
                if depth or i>1:
                    leaves.append((at,way+side*rng.uniform(.55,1.15),rng.uniform(.033,.044)/metre))
                if depth<1 and i in (0,1,2,3,4,5) and (i+side)%2:
                    grow(at,way+side*rng.uniform(.6,.95),long*rng.uniform(.36,.47),wide*.6,depth+1)
        leaves.append((at,way,rng.uniform(.036,.045)/metre))
    grow(np.array([big*.5,big*.99]),0.,big*.84,11,0)
    for a,b,wide in twigs:
        pen.line([*a,*b],fill=(120,104,78,255),width=int(wide)+2)
    for i in rng.permutation(len(leaves)):
        at,way,long = leaves[i]
        d = np.array([np.sin(way),-np.cos(way)]); w = np.array([-d[1],d[0]])
        u = np.linspace(0,1,11); half = .235*np.sin(np.pi*u**.82)**.85
        shade = rng.uniform(.42,1.)
        for s,light in ((-1,1.),(1,.74)):
            edge = [tuple(at+d*long*a+w*s*long*h) for a,h in zip(u,half)]
            v = shade*light*250
            pen.polygon([*edge,tuple(at+d*long),tuple(at)],fill=(int(v*rng.uniform(.92,1.)),int(v),int(v*.88),255))
        pen.line([*at,*(at+d*long*.92)],fill=(int(250*shade),int(255*shade),int(215*shade),255),width=4)
    out = np.asarray(canvas.resize((n,n),Image.LANCZOS)).astype(float)
    # 가장자리에 검은 테가 끼지 않게 투명한 곳을 잎 색으로 채운다.
    solid = out[...,3]>200
    out[~solid,:3] = out[solid,:3].mean(0)
    Image.fromarray(np.uint8(out+.5)).save(OUT/'p_sprig_Color.png')


def save(key,color,normal):
    Image.fromarray(np.uint8(np.clip(color,0,1)*255+.5)).save(OUT/f'{key}_Color.png')
    Image.fromarray(normal).save(OUT/f'{key}_NormalGL.png')


if __name__=='__main__':
    wall()
    quoin()
    ishigaki()
    aged()
    grain()
    streaked()
    worn()
    pebbled()
    blocks()
    rust()
    bank()
    glass()
    sprig()
