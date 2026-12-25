"""창문 속 방들의 모양. 들어가지 않고 창밖에서만 보이므로 방마다 앞면이 트인 상자 하나다.

x 는 창에서 보아 오른쪽, y 위, z 는 창에서 안쪽이 음수(m). 창은 z=0 에 있다.
상자 도구는 실내를 만드는 tools/rooms/kit.py 를 그대로 쓴다. 상표와 읽히는 글자는 넣지 않는다.
"""
import numpy as np

PLASTER,SAND,CREAM = 'cfc8b6','a99d7f','ddd6c4'
CEDAR,OAK,DARK,PINE = '7a5236','a37a4c','4a3122','b89462'
SPINES = ('7a3b2e','33506b','c9b98f','556b4a','8a6a3d','d8d2c2','4b3a52','a85a3a','2f3a3f','b7a06a')


def lasting(make):
    """벽과 바닥, 벽에 붙은 문과 선반. 앞에 놓인 물건을 걷어 낸 그림에도 남는다."""
    def kept(r,*a,**k):
        r.object = 'shell'; make(r,*a,**k); r.object = 'stuff'
    return kept


@lasting
def shell(r,w,h,d,floor=('tatami','a8a06c'),wall=('paint',PLASTER),back=None,ceiling=('wood',PINE),hole=None,skirt=CEDAR):
    """바닥, 천장, 세 벽과 창이 뚫린 앞벽. hole 은 창의 (왼쪽, 아래, 오른쪽, 위)"""
    r.face(floor[0],(0,0,0),(w,0,0),(0,0,-d),floor[1]); r.face(ceiling[0],(0,h,-d),(w,0,0),(0,0,d),ceiling[1])
    r.face(wall[0],(0,0,0),(0,0,-d),(0,h,0),wall[1]); r.face(wall[0],(w,0,-d),(0,0,d),(0,h,0),wall[1])
    back = back or wall; r.face(back[0],(0,0,-d),(w,0,0),(0,h,0),back[1])
    a,b,c,e = r.hole = hole or (w*.5-1.,.75,w*.5+1.,2.05)
    for x,y,u,v in ((0,0,a,h),(c,0,w-c,h),(a,0,c-a,b),(a,e,c-a,h-e)):
        if u>.01 and v>.01: r.face('paint',(x+u,y,0),(-u,0,0),(0,v,0),wall[1])
    if skirt:
        r.box('wood',w/2,0,-d+.01,w,.07,.02,skirt); r.box('wood',.01,0,-d/2,.02,.07,d,skirt,grain='z'); r.box('wood',w-.01,0,-d/2,.02,.07,d,skirt,grain='z')


@lasting
def posts(r,w,h,d,tint=CEDAR,rail=1.80):
    """일본 방의 기둥과 문틀 위 가로대"""
    for x in (.05,w-.05): r.box('wood',x,0,-d+.05,.10,h,.10,tint,grain='y')
    r.box('wood',w/2,rail,-d+.03,w,.10,.06,tint)
    for x in (.02,w-.02): r.box('wood',x,rail,-d/2,.04,.09,d,tint,grain='z')
    for i in range(int(d/.45)): r.box('wood',w/2,h-.03,-.2-i*.45,w,.03,.035,'8c6a45')


@lasting
def shoji(r,x,y,z,w,h,yaw=0,rows=6,cols=4,skirt=.28):
    with r.place(x,y,z,yaw=yaw):
        r.box('paper',0,skirt,0,w-.04,h-skirt,.006,'e9e4d2'); r.box('wood',0,0,0,w-.04,skirt,.014,OAK)
        for s in (-1,1): r.box('wood',s*(w/2-.017),0,.004,.034,h,.03,OAK,grain='y')
        for v in (0,skirt,h-.04): r.box('wood',0,v,.004,w,.04,.03,OAK)
        for i in range(1,rows): r.box('wood',0,skirt+(h-skirt)*i/rows,.010,w-.04,.008,.012,OAK,bevel=0)
        for i in range(1,cols): r.box('wood',-w/2+w*i/cols,skirt,.010,.008,h-skirt,.012,OAK,bevel=0,grain='y')


@lasting
def fusuma(r,x,z,w,h,tint='d3c9ae'):
    r.box('paper',x,.02,z,w-.03,h-.02,.02,tint)
    for s in (-1,1): r.box('wood',x+s*(w/2-.012),0,z+.004,.024,h,.03,'2c211b',grain='y')
    for v in (0,h-.025): r.box('wood',x,v,z+.004,w,.025,.03,'2c211b')
    r.box('gloss',x+w*.36,h*.45,z+.02,.05,.07,.006,'2a2622')


def books(r,x0,x1,y,z,seed,top=.24,deep=.17):
    g = np.random.default_rng(seed); x = x0
    while x<x1-.03:
        w = g.uniform(.016,.045); h = top*g.uniform(.68,1.); lean = 0
        if g.random()<.07: x += g.uniform(.05,.14); continue
        if x+w>x1: break
        r.box('paint',x+w/2,y,z,w,h,deep*g.uniform(.8,1.),SPINES[g.integers(len(SPINES))],bevel=.002,skip='y')
        if g.random()<.5: r.box('paint',x+w/2,y+h*.62,z+deep*.5,w*.7,h*.16,.004,'d8cfb4',bevel=0)
        x += w+.002


@lasting
def shelf(r,x,y,z,w,h,d,tint,levels,back=True,seed=0,fill='books',yaw=0):
    with r.place(x,y,z,yaw=yaw):
        for s in (-1,1): r.box('wood',s*(w/2-.012),0,0,.024,h,d,tint,grain='y')
        if back: r.box('wood',0,0,-d/2+.006,w,h,.01,tint)
        for i in range(levels+1): r.box('wood',0,i*(h-.024)/levels,0,w,.024,d,tint)
        gap = h/levels
        for i in range(levels):
            v = i*(h-.024)/levels+.025
            if fill=='books': books(r,-w/2+.03,w/2-.03,v,.0,seed*31+i,min(.27,gap*.82),d*.7)
            elif fill=='goods': goods(r,-w/2+.05,w/2-.05,v,0,seed*31+i,gap*.8,d*.6)
            elif fill=='few' and i%2==seed%2: goods(r,-w/2+.05,w/2-.2,v,0,seed*31+i,gap*.7,d*.5,.55)


def goods(r,x0,x1,y,z,seed,top,deep,gaps=.12):
    """병, 깡통, 상자, 그릇이 섞인 한 줄"""
    g = np.random.default_rng(seed); x = x0
    while x<x1-.05:
        k = g.integers(5); s = g.uniform(.05,.11); tint = SPINES[g.integers(len(SPINES))]
        if g.random()<gaps: x += .12; continue
        c = x+s/2; h = min(top,g.uniform(.09,.24))
        if k==0: r.lathe('gloss',c,y,z,[(s*.45,0),(s*.48,h*.6),(s*.18,h*.8),(s*.17,h),(.001,h)],tint,9)
        elif k==1: r.lathe('gloss',c,y,z,[(s*.5,0),(s*.5,h*.7),(.001,h*.7)],tint,10); r.lathe('paper',c,y+h*.15,z,[(s*.505,0),(s*.505,h*.35)],'d8cfb4',10)
        elif k==2: r.box('paint',c,y,z,s,h,min(deep,.16),tint,bevel=.002)
        elif k==3:
            for i in range(int(g.integers(2,6))): r.lathe('gloss',c,y+i*.018,z,[(s*.25,0),(s*.5,.03),(s*.49,.032),(.001,.012)],'d9d6cc',10)
        else: r.box('cloth',c,y,z,s*1.3,h*.5,min(deep,.2),tint); x += s*.3
        x += s+g.uniform(.008,.035)


def carton(r,x,y,z,w,h,d,yaw=0,tint='a88257'):
    with r.place(x,y,z,yaw=yaw):
        r.box('paper',0,0,0,w,h,d,tint,bevel=.003); r.box('paint',0,h,0,.05,.002,d,'c9b184',bevel=0); r.box('paint',0,h*.55,d/2,.05,h*.45,.002,'c9b184',bevel=0)
        r.box('print',w*.2,h*.2,d/2+.001,w*.4,h*.25,.002,'d8cfbb',bevel=0)


def pendant(r,x,y,z,h,kind='square'):
    """천장에 매단 등. 등빛은 lamps 가 따로 낸다."""
    r.tube('gloss',[(x,h,z),(x,y+.10,z)],.006,'2a2622',6)
    if kind=='square':
        r.box('glow',x,y,z,.40,.10,.40,'ffe2b0'); r.box('wood',x,y+.10,z,.46,.02,.46,DARK)
        for s in (-1,1): r.box('wood',x+s*.22,y-.01,z,.02,.12,.46,DARK,grain='z'); r.box('wood',x,y-.01,z+s*.22,.46,.12,.02,DARK)
    elif kind=='disc': r.lathe('glow',x,y,z,[(.001,0),(.24,.01),(.27,.05),(.24,.09),(.001,.10)],'fff0d4',20)
    else:
        r.lathe('gloss',x,y,z,[(.17,0),(.13,.08),(.05,.15),(.001,.16)],{'red':'8c2f22','green':'33594a'}.get(kind,'d9d4c6'),18); r.lathe('glow',x,y-.03,z,[(.001,0),(.04,.02),(.04,.06),(.001,.08)],'ffd9a0',10)


def bulb(x,y,z,power=1.,size=.34,rgb=(1.,.80,.55)):
    """등 하나. 아래로 고르게 퍼진다."""
    return dict(o=(x-size/2,y,z-size/2),u=(size,0,0),v=(0,0,size),n=(0,-1,0),kind=1,rgb=tuple(c*power for c in rgb))


def tube_lamp(r,x,y,z,w=1.2,power=5.):
    r.box('paint',x,y+.02,z,w+.06,.05,.14,'e4e2da'); r.box('glow',x,y,z,w,.02,.05,'f3f6ee',bevel=0)
    return dict(o=(x-w/2,y-.01,z-.04),u=(w,0,0),v=(0,0,.08),n=(0,-1,0),kind=1,rgb=(power*2.2,power*2.25,power*2.05))


def leafy(r,x,y,z,size,seed,tint='4c7a35',blades=26,slim=.16,droop=.9):
    """휜 잎이 둘러난 화초. slim 은 잎 폭을 길이로 나눈 값"""
    g = np.random.default_rng(seed); t = np.linspace(0,1,5); base = np.array([int(tint[i:i+2],16) for i in (0,2,4)])
    for i in range(blades):
        a = i*2.39996+g.uniform(-.3,.3); up = g.uniform(.35,1.25); l = size*g.uniform(.55,1.); way = np.array([np.cos(a),0,np.sin(a)]); side = np.array([-np.sin(a),0,np.cos(a)])
        start = np.array([x,y,z])+way*.02+[0,size*.35*g.random()**2,0]
        mid = start+np.outer(t*l*np.cos(up),way)+np.outer(l*(t*np.sin(up)-droop*.5*t*t),[0,1,0]); half = l*slim*np.sin(np.pi*(.08+.92*t))**.8*.5
        shade = (base*g.uniform(.65,1.25)).clip(0,255).astype(int); hue = '%02x%02x%02x'%tuple(shade)
        p = np.stack([mid-side*half[:,None],mid+side*half[:,None]],1); r.grid('leaf',p,np.broadcast_to([0,1.,0],p.shape),p[...,::2]*3+i,hue)


def bush(r,x,y,z,size,seed,tint='456f33',n=70,leaf=.075):
    """줄기에 작은 잎이 촘촘한 화초"""
    g = np.random.default_rng(seed); base = np.array([int(tint[i:i+2],16) for i in (0,2,4)])
    for k in range(5):
        a = k*1.26; r.tube('wood',[(x,y,z),(x+np.cos(a)*size*.16,y+size*.5,z+np.sin(a)*size*.16),(x+np.cos(a)*size*.3,y+size*.9,z+np.sin(a)*size*.3)],.006,'5a4a30',5)
    for i in range(n):
        q = g.normal(size=3); q /= np.linalg.norm(q); c = np.array([x,y+size*.62,z])+q*[size*.42,size*.46,size*.42]*g.uniform(.45,1.)
        u = np.cross(q,g.normal(size=3)); u /= np.linalg.norm(u); v = np.cross(q,u)+[0,-.35,0]; s = leaf*g.uniform(.6,1.2)
        p = np.array([[c-v*s,c-v*s*.98],[c-u*s*.45,c+u*s*.45],[c+v*s*.98,c+v*s]]); hue = '%02x%02x%02x'%tuple((base*g.uniform(.6,1.35)).clip(0,255).astype(int))
        r.grid('leaf',p,np.broadcast_to([0,1.,0],p.shape),p[...,:2]*3+i,hue)


def pot(r,x,y,z,rad,h,tint='9c5434'):
    r.lathe('gloss',x,y,z,[(rad*.70,0),(rad*.95,h*.82),(rad*1.05,h*.83),(rad*1.05,h),(rad*.9,h),(rad*.88,h*.88),(.001,h*.87)],tint,14)


def chair(r,x,z,yaw,tint=OAK,seat='7d4a35'):
    with r.place(x,0,z,yaw=yaw):
        for a in (-.18,.18):
            for b in (-.18,.18): r.box('wood',a,0,b,.032,.42 if b>0 else .84,.032,tint,grain='y')
        r.box('cloth',0,.42,0,.42,.04,.42,seat)
        for v in (.58,.74): r.box('wood',0,v,-.18,.40,.06,.02,tint)


def cushion(r,x,y,z,s,tint,mat='floral',yaw=0):
    with r.place(x,y,z,yaw=yaw): r.box(mat,0,0,0,s,.055,s,tint,bevel=.02)


def tansu(r,x,z,w,h,d,rows,tint=CEDAR,yaw=0):
    with r.place(x,0,z,yaw=yaw):
        r.box('wood',0,0,0,w,h,d,tint)
        for i in range(rows):
            v = .03+i*(h-.05)/rows; n = 2 if i==rows-1 else 1
            for k in range(n):
                c = (k-(n-1)/2)*w/n; r.box('wood',c,v,d/2+.006,w/n-.03,(h-.05)/rows-.02,.012,tint)
                for s in (-.25,.25): r.box('gloss',c+s*w/n,v+(h-.05)/rows*.45,d/2+.016,.07,.018,.012,'1f1c1a')


def frame(r,x,y,z,w,h,yaw=0,tint='6f7f86',mat='print',rim=DARK):
    with r.place(x,y,z,yaw=yaw): r.box('wood',0,0,0,w,h,.02,rim); r.box(mat,0,.02,.011,w-.04,h-.04,.004,tint,bevel=0)


def clock(r,x,y,z):
    r.disc('wood',(x,y,z+.01),np.array([0,0,1.]),.15,DARK,20); r.disc('paper',(x,y,z+.016),np.array([0,0,1.]),.13,'e6e0cf',20)
    r.box('gloss',x,y,z+.02,.010,.09,.003,'1c1a18',bevel=0); r.box('gloss',x+.03,y-.004,z+.02,.065,.010,.003,'1c1a18',bevel=0)


# ------------------------------------------------------------------ 집
def tatami(r):
    w,h,d = 3.6,2.4,3.4; shell(r,w,h,d,back=('paint',SAND),wall=('paint',SAND)); posts(r,w,h,d)
    for i in range(3): fusuma(r,.65+i*.9,-d+.03+(i%2)*.02,.9,1.80)
    r.box('paint',w/2,1.9,-d+.012,w-.2,h-1.9,.01,CREAM)
    r.box('wood',1.75,.30,-1.75,1.05,.04,.75,CEDAR)
    for x in (1.30,2.20):
        for z in (-1.45,-2.05): r.box('wood',x,0,z,.06,.30,.06,CEDAR,grain='y')
    for x,z,t in ((1.0,-1.8,'6b2f35'),(2.5,-1.7,'2f4a63'),(1.7,-2.45,'6b2f35')): cushion(r,x,0,z,.52,t,yaw=x*20)
    r.lathe('gloss',1.6,.34,-1.7,[(.05,0),(.09,.05),(.08,.11),(.02,.13),(.001,.14)],'4a3a2c',14); r.lathe('gloss',1.95,.34,-1.6,[(.025,0),(.035,.07),(.03,.07),(.001,.01)],'6b8a86',10)
    r.lathe('wood',1.85,.34,-1.95,[(.10,0),(.14,.05),(.13,.05),(.001,.012)],'5b3020',14)
    for i,t in enumerate(('d08a2c','d98f30','c97f28')): r.lathe('gloss',1.82+.05*i,.36,-1.95+.03*(i%2),[(.001,0),(.036,.03),(.001,.06)],t,8)
    tansu(r,3.32,-2.2,1.0,1.05,.42,4,DARK,yaw=-90); r.box('gloss',3.30,1.05,-2.35,.36,.30,.42,'26282a'); r.box('gloss',3.115,1.08,-2.35,.006,.23,.34,'39454a',bevel=0)
    r.box('cloth',3.32,1.05,-1.9,.3,.01,.3,'c9b9a0'); pot(r,3.32,1.06,-1.9,.06,.10,'5d7a80'); leafy(r,3.32,1.14,-1.9,.30,3,blades=14)
    shelf(r,.20,0,-1.5,.8,1.25,.30,CEDAR,4,seed=2,yaw=90); frame(r,.02,1.55,-2.6,.42,.30,yaw=90,tint='8d8468')
    r.box('print',.9,1.18,-d+.06,.30,.46,.004,'e6e0d0',bevel=0); clock(r,2.55,2.08,-d+.01)
    pendant(r,1.8,1.72,-1.8,h); return (w,h,d),[bulb(1.8,1.70,-1.8,9.)]


def alcove(r):
    w,h,d = 3.8,2.4,3.6; shell(r,w,h,d,back=('paint','8f8a63'),wall=('paint','a39a72'),floor=('tatami','b0a66f')); posts(r,w,h,d,DARK)
    # 도코노마: 한 단 높은 바닥, 굽은 기둥, 족자와 꽃병
    r.box('wood',1.05,0,-d+.35,1.9,.12,.70,DARK); r.tube('wood',[(2.02,0,-d+.68),(1.99,1.2,-d+.69),(2.03,h,-d+.68)],.055,'6a4327',10); r.box('paint',1.05,1.82,-d+.66,1.9,h-1.82,.05,'a39a72')
    r.box('cloth',.95,.55,-d+.03,.46,1.20,.008,'3c4a44',bevel=0); r.box('paper',.95,.72,-d+.036,.34,.82,.008,'ddd5bd',bevel=0); r.box('print',.95,.86,-d+.042,.10,.52,.004,'cfc6ab',bevel=0)
    r.tube('wood',[(.68,.55,-d+.04),(1.22,.55,-d+.04)],.014,'2a1d16',7)
    r.lathe('gloss',1.50,.12,-d+.35,[(.05,0),(.09,.10),(.04,.20),(.05,.24),(.001,.24)],'2f4d5c',14); bush(r,1.50,.32,-d+.35,.42,5,n=30); leafy(r,1.5,.34,-d+.35,.36,8,'a34a5a',7,.2)
    for i in range(2): shoji(r,2.55+i*.86,0,-d+.05+.03*i,.88,1.80)
    # 상과 다리 없는 의자, 난로
    r.box('gloss',1.9,.32,-1.7,1.2,.05,.80,'3a1d14')
    for x in (1.42,2.38): r.box('gloss',x,0,-1.7,.07,.32,.60,'3a1d14')
    for x,yaw in ((1.35,15),(2.5,-10)): cushion(r,x,0,-1.05,.54,'5a4a7a','cloth',yaw)
    r.lathe('gloss',1.8,.37,-1.6,[(.03,0),(.045,.06),(.04,.06),(.001,.01)],'b9b29a',10); r.box('paper',2.15,.37,-1.75,.29,.006,.21,'d8d2c0',bevel=0)
    r.box('steel',3.35,0,-2.3,.44,.50,.34,'8a8478'); r.box('gloss',3.35,.12,-2.12,.34,.26,.02,'3a2a22'); r.lathe('steel',3.35,.50,-2.3,[(.08,0),(.10,.06),(.06,.13),(.001,.15)],'b9a25a',14)
    r.box('wood',.16,0,-1.4,.30,.72,.9,DARK,grain='z'); r.box('cloth',.16,.72,-1.4,.30,.012,.5,'8a2f2f'); goods(r,.06,.28,.735,-1.25,5,.2,.1)
    pendant(r,1.9,1.74,-1.8,h); return (w,h,d),[bulb(1.9,1.72,-1.8,8.)]


def living(r):
    w,h,d = 4.0,2.4,3.6; shell(r,w,h,d,('plank','8c6440'),('paint','cfc6b2'),ceiling=('paint','dcd8cc'),hole=(.9,.1,3.1,2.05))
    r.box('cloth',1.8,.012,-1.6,2.1,.012,1.5,'7a3f36'); r.box('floral',1.8,.022,-1.6,1.8,.004,1.2,'94604a',bevel=0)
    # 소파와 덮개, 낮은 상
    r.box('cloth',1.55,.10,-d+.55,1.9,.32,.80,'5d6b4e',bevel=.04); r.box('cloth',1.55,.36,-d+.24,1.9,.46,.22,'5d6b4e',bevel=.05)
    for x in (.62,2.48): r.box('cloth',x,.12,-d+.55,.18,.48,.80,'56634a',bevel=.04)
    cushion(r,1.05,.44,-d+.45,.40,'c08a4a','cloth',20); r.box('floral',2.0,.43,-d+.5,.62,.03,.75,'c9b9a0',bevel=.01); r.box('floral',2.0,.45,-d+.36,.62,.40,.02,'c9b9a0')
    r.box('wood',1.75,.36,-1.55,.95,.035,.5,OAK)
    for x in (1.34,2.16):
        for z in (-1.36,-1.74): r.box('wood',x,0,z,.045,.36,.045,OAK,grain='y')
    r.box('paper',1.6,.395,-1.5,.21,.012,.29,'8aa0a8'); r.lathe('gloss',2.0,.395,-1.6,[(.04,0),(.045,.09),(.04,.09),(.001,.01)],'d8d2c2',12)
    shelf(r,3.78,0,-2.55,1.5,1.85,.32,OAK,5,seed=7,yaw=-90)
    r.box('wood',.24,0,-1.6,.40,.45,1.3,DARK,grain='z'); r.box('gloss',.26,.50,-1.6,.07,.56,.95,'16181a'); r.box('gloss',.24,.45,-1.6,.2,.05,.3,'16181a')
    frame(r,1.5,1.35,-d+.02,.62,.44,tint='7f8f6e',mat='floral'); frame(r,2.25,1.42,-d+.02,.28,.34,tint='a8977a'); clock(r,.6,1.8,-d+.01)
    pot(r,2.95,0,-d+.38,.15,.26,'e0dccf'); leafy(r,2.95,.24,-d+.38,.95,4,'3f6b34',24,.22,.7)
    r.tube('gloss',[(.42,0,-d+.35),(.42,1.35,-d+.35)],.012,'3a332c',8); r.lathe('glow',.42,1.30,-d+.35,[(.19,0),(.12,.24)],'ffd9a0',16)
    pendant(r,1.9,2.26,-1.7,h,'disc'); return (w,h,d),[bulb(1.9,2.24,-1.7,8.,.44),bulb(.42,1.28,-d+.35,2.5,.24)]


def kitchen(r):
    w,h,d = 3.4,2.4,2.9; shell(r,w,h,d,('plank','96714c'),('paint','d6d0bf'),ceiling=('paint','d8d4c6'),hole=(.8,.9,2.6,2.0)); z = -d+.30
    r.decal = True; r.face('tile',(0,.82,-d+.004),(w,0,0),(0,.60,0),'d3dcd8'); r.decal = False
    r.object = 'shell'
    r.box('wood',1.45,.08,z,2.2,.70,.54,'c2b08c'); r.box('steel',1.45,.80,z,2.24,.035,.60,'b9bdbd')
    for i in range(4): r.box('wood',.63+i*.55,.12,z+.28,.52,.62,.015,'cbb993'); r.box('steel',.63+i*.55,.66,z+.295,.20,.014,.014,'a5a8a8')
    r.box('gloss',1.0,.836,z,.62,.004,.42,'5a6062',bevel=0); r.tube('steel',[(1.0,.84,-d+.08),(1.0,1.10,-d+.08),(1.0,1.12,-d+.22),(1.0,1.04,-d+.25)],.012,'c2c6c6',8)
    r.box('steel',2.15,.835,z,.58,.08,.44,'8f9292')
    for x in (2.02,2.28): r.lathe('iron',x,.915,z,[(.09,0),(.09,.012),(.05,.014)],'221f1d',14)
    r.lathe('gloss',2.28,.93,z,[(.09,0),(.11,.08),(.08,.15),(.02,.17),(.001,.19)],'b23b2c',16); r.lathe('steel',2.02,.93,z,[(.11,0),(.115,.12),(.10,.12),(.001,.01)],'a9adad',16)
    for i in range(4): r.box('wood',.45+i*.56,1.55,-d+.18,.54,.62,.34,'c2b08c'); r.box('steel',.62+i*.56,1.58,-d+.355,.014,.12,.014,'a5a8a8')
    r.object = 'stuff'
    r.tube('steel',[(.35,1.44,-d+.05),(2.5,1.44,-d+.05)],.007,'b9bdbd',6)
    for i in range(9):
        x = .50+i*.22; r.tube('steel',[(x,1.44,-d+.06),(x,1.26,-d+.06)],.005,'9da0a0',5)
        if i%3: r.lathe('steel',x,1.17,-d+.07,[(.001,0),(.045,.02),(.05,.09)],('b9bcbc','3a3633')[i%2],10)
        else: r.box('cloth',x,1.12,-d+.07,.12,.24,.01,'c9d6dc')
    goods(r,.35,.7,.835,z-.12,3,.24,.1); goods(r,1.4,1.82,.835,-d+.12,4,.26,.1)
    r.box('gloss',3.02,0,-d+.36,.60,1.62,.62,'d9d8cf',bevel=.02); r.box('gloss',3.02,1.05,-d+.675,.58,.008,.006,'5a5a55',bevel=0); r.box('steel',2.78,.70,-d+.69,.02,.28,.03,'9a9c9a'); r.box('print',3.1,1.2,-d+.678,.16,.22,.002,'e8d9a0',bevel=0); carton(r,3.02,1.62,-d+.36,.42,.26,.36,5)
    # 식탁
    r.box('floral',1.6,.68,-1.15,1.1,.025,.72,'d9cdb0')
    for x in (1.12,2.08):
        for v in (-.88,-1.42): r.box('wood',x,0,v,.05,.68,.05,CEDAR,grain='y')
    chair(r,1.0,-1.75,190); chair(r,2.1,-1.78,170); r.lathe('gloss',1.6,.705,-1.2,[(.05,0),(.10,.06),(.09,.06),(.001,.012)],'7f9aa0',14); goods(r,1.8,2.05,.705,-1.2,8,.18,.1)
    shelf(r,.18,0,-1.2,.7,1.1,.30,'b89b6a',3,seed=4,fill='goods',yaw=90)
    lamp = tube_lamp(r,1.6,2.33,-1.5,1.1,4.6); return (w,h,d),[lamp]


def study(r):
    w,h,d = 3.2,2.4,3.0; shell(r,w,h,d,('plank','a07a4e'),('paint','c9cdc6'),ceiling=('paint','d8d6cc'))
    r.box('wood',1.15,.70,-d+.34,1.25,.03,.62,OAK)
    for x in (.56,1.74): r.box('wood',x,0,-d+.34,.03,.70,.58,OAK,grain='y')
    r.box('wood',1.52,.12,-d+.34,.40,.56,.54,OAK)
    for i in range(3): r.box('wood',1.52,.14+i*.18,-d+.62,.37,.165,.012,'b58a5a'); r.box('gloss',1.52,.22+i*.18,-d+.63,.08,.014,.012,'2a2622')
    r.box('wood',1.15,1.10,-d+.13,1.25,.025,.24,OAK); books(r,.56,1.45,1.125,-d+.13,5); r.lathe('gloss',1.62,1.125,-d+.14,[(.001,0),(.02,.01),(.02,.05),(.08,.10),(.10,.18),(.08,.26),(.001,.28)],'3f6f8c',16)
    r.tube('steel',[(.70,.73,-d+.2),(.68,1.0,-d+.2),(.90,1.06,-d+.38)],.010,'2f5d52',7); r.lathe('gloss',.93,.98,-d+.40,[(.08,0),(.03,.09),(.001,.10)],'2f5d52',12)
    r.box('paper',1.15,.732,-d+.42,.36,.008,.26,'ddd8c8',bevel=0); goods(r,1.3,1.7,.732,-d+.2,9,.12,.1); chair(r,1.1,-d+1.0,15,'3d3a36','3f5a72')
    # 침대
    r.box('wood',2.72,.0,-1.45,.92,.30,2.0,'c0a06c',grain='z'); r.box('cloth',2.72,.30,-1.45,.90,.16,1.96,'e0dccf',bevel=.04); r.box('floral',2.71,.42,-1.25,.94,.09,1.45,'6f86a0',bevel=.035); r.box('cloth',2.72,.46,-2.22,.55,.10,.34,'d8d4c8',bevel=.04)
    r.box('print',2.45,1.25,-d+.008,.50,.70,.006,'5a7f92',bevel=0); r.box('floral',1.95,1.42,-d+.008,.34,.48,.006,'c9a05a',bevel=0); r.box('paper',3.19,1.3,-1.5,.006,.42,.60,'9ab0a4',bevel=0)
    shelf(r,.18,0,-1.55,.9,1.5,.30,'c0a06c',4,seed=11,yaw=90); carton(r,.5,0,-.7,.42,.30,.34,12); r.lathe('cloth',1.9,0,-.95,[(.10,0),(.14,.12),(.10,.25),(.001,.28)],'b9553a',14)
    pendant(r,1.6,2.24,-1.5,h,'disc'); return (w,h,d),[bulb(1.6,2.22,-1.5,7.,.44,(1.,.88,.70)),bulb(.93,.97,-d+.40,.5,.10)]


def storeroom(r):
    w,h,d = 3.2,2.4,2.8; shell(r,w,h,d,('plank','7d5b3c'),('paint','b3ab98'),ceiling=('wood','8f7550'))
    g = np.random.default_rng(6)
    for x,z,n in ((.42,-2.4,4),(.95,-2.45,3),(.40,-1.75,2),(1.45,-2.5,5),(.95,-1.85,1)):
        y = 0
        for i in range(n): b = g.uniform(.26,.42); carton(r,x+g.uniform(-.03,.03),y,z,g.uniform(.40,.50),b,.40,g.uniform(-7,7),('a88257','b48e62','98754c')[i%3]); y += b
    # 옷걸이대와 비닐 씌운 옷
    r.tube('steel',[(2.0,1.62,-2.2),(3.1,1.62,-2.2)],.013,'b4b7b7',8)
    for x in (2.0,3.1): r.tube('steel',[(x,0,-2.2),(x,1.62,-2.2)],.013,'b4b7b7',8); r.box('steel',x,0,-2.2,.03,.03,.5,'8f9292')
    for i in range(13): r.box('cloth',2.08+i*.078,1.60-g.uniform(.75,1.15),-2.2,.045,1.0*g.uniform(.75,1.),.44,SPINES[(i*3)%10],bevel=.015); 
    r.box('wood',2.6,0,-1.2,.9,.72,.4,CEDAR); r.box('cloth',2.6,.72,-1.2,.95,.012,.44,'c9c2b0'); r.lathe('gloss',2.4,.73,-1.2,[(.06,0),(.12,.14),(.07,.28),(.08,.32),(.001,.32)],'6b8a86',14); carton(r,2.78,.73,-1.2,.34,.22,.28,8,'b9a078')
    r.lathe('gloss',1.75,0,-1.4,[(.14,0),(.15,.02),(.03,.05),(.02,.42),(.001,.42)],'d9d6cc',14); r.tube('steel',[(1.75,.4,-1.4),(1.75,.75,-1.4)],.014,'8f9292',7)
    for k in range(10):
        a = k*np.pi*.2; r.tube('steel',[(1.75+.05*np.cos(a),.92+.05*np.sin(a),-1.36),(1.75+.18*np.cos(a),.92+.18*np.sin(a),-1.33)],.003,'c2c6c6',4)
    r.tube('steel',[(1.75+.19*np.cos(a),.92+.19*np.sin(a),-1.35) for a in np.linspace(0,2*np.pi,21)],.006,'c2c6c6',5)
    pendant(r,1.7,1.95,-1.5,h,'white'); return (w,h,d),[bulb(1.7,1.90,-1.5,6.,.16)]


def hallway(r):
    w,h,d = 2.6,2.4,4.2; shell(r,w,h,d,('plank','6d4a30'),('paint','bdb49c'),ceiling=('wood','96774f'),hole=(.5,.9,2.1,2.0))
    for i in range(3): r.box('wood',.03,1.80,-1.-i*1.2,.05,.09,1.2,CEDAR,grain='z')
    # 끝의 유리문으로 빛이 비치고 왼쪽엔 계단이 오른다
    r.object = 'shell'
    r.box('wood',1.75,0,-d+.04,.86,1.95,.05,CEDAR,grain='y'); r.box('paper',1.75,.85,-d+.075,.62,.90,.012,'dfe4dc'); r.box('gloss',1.45,.92,-d+.09,.05,.05,.05,'b08a3a')
    for i in range(9): r.box('wood',.42,i*.21,-1.7-i*.24,.80,.21,.27,'8a6340'); r.box('wood',.42,0,-1.7-i*.24,.78,i*.21+.001,.24,'5d4029',skip='yY')
    r.object = 'stuff'
    r.tube('wood',[(.86,.85,-1.6),(.86,2.4,-3.35)],.026,DARK,8)
    for i in range(4): r.tube('wood',[(.86,i*.42,-1.65-i*.48),(.86,.88+i*.42,-1.65-i*.48)],.016,DARK,6)
    r.box('wood',2.56,1.55,-1.6,.03,.10,1.1,DARK,grain='z')
    for i,t in enumerate(('3d4b55','7a5a3a','8c2f2a','c2b18c')): z = -1.2-i*.27; r.tube('gloss',[(2.55,1.60,z),(2.47,1.58,z),(2.47,1.63,z)],.008,'b08a3a',5); r.box('cloth',2.47,.72+.1*(i%2),z,.10,.85-.1*(i%2),.24,t,bevel=.04)
    r.box('wood',2.40,0,-2.9,.36,.85,.9,CEDAR,grain='z'); r.box('gloss',2.42,.85,-2.75,.20,.10,.20,'27282a'); r.box('gloss',2.42,.94,-2.75,.07,.04,.22,'27282a'); pot(r,2.42,.85,-3.1,.05,.12,'b9b29a'); bush(r,2.42,.95,-3.1,.28,3,n=26)
    r.box('cloth',1.55,.012,-2.4,.62,.012,1.7,'5a3a33'); r.lathe('gloss',2.35,0,-.8,[(.11,0),(.12,.48),(.11,.48),(.10,.03),(.001,.03)],'5c6f68',14)
    for i in range(3): r.tube('cloth',[(2.33+.03*i,.05,-.8),(2.30+.06*i,.80,-.84+.04*i)],[.02,.03],('27303a','8a2f2f','d9d6cc')[i],7); r.tube('wood',[(2.30+.06*i,.80,-.84+.04*i),(2.295+.063*i,.92,-.845+.043*i)],.009,DARK,6)
    pendant(r,1.5,2.16,-2.4,h,'disc'); return (w,h,d),[bulb(1.5,2.14,-2.4,6.,.3)]


def bedroom(r):
    w,h,d = 3.6,2.4,3.2; shell(r,w,h,d,('tatami','b5ab74'),('paint','c2b896')); posts(r,w,h,d,OAK)
    # 벽장: 한쪽을 열어 두어 갠 이불이 보인다
    r.object = 'shell'
    r.box('wood',1.8,0,-d+.02,3.4,1.8,.02,'3b2a20'); r.box('wood',2.6,.82,-d+.30,1.75,.03,.55,OAK); fusuma(r,.95,-d+.60,1.7,1.80,'c9c2a4'); r.box('wood',1.80,0,-d+.32,.03,1.8,.60,OAK,grain='y'); r.box('wood',3.50,0,-d+.32,.10,1.8,.60,OAK,grain='y'); r.box('paint',1.8,1.8,-d+.61,w,.6,.02,'c2b896')
    for i,(t,m) in enumerate((('e0dccf','cloth'),('b9707a','floral'),('dcd6c4','cloth'),('6f86a0','floral'),('e0dccf','cloth'))): r.box(m,2.62,.85+i*.125,-d+.34,1.25-.03*i,.12,.48,t,bevel=.045)
    r.object = 'stuff'
    for i in range(3): carton(r,2.15+i*.48,.0,-d+.34,.42,.34+.1*(i%2),.40,3*i,'b48e62')
    # 펴 둔 요와 베개
    r.box('cloth',1.35,.0,-1.35,1.0,.09,1.95,'dedacb',bevel=.035); r.box('floral',1.35,.08,-1.15,1.12,.10,1.45,'8c4a52',bevel=.04); r.box('cloth',1.35,.10,-2.12,.50,.11,.30,'c9d0d2',bevel=.04)
    tansu(r,3.30,-1.35,1.1,1.25,.46,5,'8f6238',yaw=-90); r.box('gloss',3.36,1.25,-1.35,.03,.52,.40,'8fa0a4'); r.box('wood',3.38,1.23,-1.35,.03,.56,.46,'8f6238'); goods(r,3.15,3.3,1.25,-1.75,3,.16,.1); goods(r,3.15,3.3,1.25,-1.0,6,.16,.1)
    r.lathe('paper',.42,.02,-2.05,[(.10,0),(.12,.02),(.12,.34),(.10,.36)],'e6dcc0',14); r.lathe('glow',.42,.08,-2.05,[(.05,0),(.05,.22)],'ffd9a0',8); frame(r,.02,1.35,-1.4,.5,.36,90,'8d9a80','floral')
    pendant(r,1.8,1.74,-1.6,h); return (w,h,d),[bulb(1.8,1.72,-1.6,7.5)]


def dining(r):
    w,h,d = 3.8,2.4,3.3; shell(r,w,h,d,('plank','704a2e'),('paint','c8b795'),ceiling=('wood','a5845a'),hole=(.8,.5,3.0,2.05))
    r.object = 'shell'; r.box('wood',w/2,0,-d+.02,w,.90,.02,'6a4529',grain='y'); r.object = 'stuff'
    r.box('wood',1.85,.70,-1.65,1.5,.035,.85,'6a4529')
    for x in (1.2,2.5):
        for z in (-1.32,-1.98): r.box('wood',x,0,z,.06,.70,.06,'6a4529',grain='y')
    for x,z,a in ((1.45,-2.35,180),(2.2,-2.35,178),(1.5,-.95,5),(2.85,-1.65,-85)): chair(r,x,z,a,'6a4529','a5863e')
    r.box('cloth',1.85,.737,-1.65,.36,.004,.86,'b9b08c',bevel=0); r.lathe('gloss',1.85,.742,-1.65,[(.05,0),(.07,.08),(.035,.16),(.04,.20),(.001,.2)],'cfd6d2',14); bush(r,1.85,.90,-1.65,.34,9,'5a7f3a',34); leafy(r,1.85,.92,-1.65,.30,2,'d8b13a',9,.3)
    for x,z in ((1.45,-1.9),(2.2,-1.9),(1.45,-1.4)): r.lathe('gloss',x,.737,z,[(.05,0),(.10,.018),(.098,.02),(.001,.006)],'dcd8cc',16)
    # 그릇장
    r.object = 'shell'
    r.box('wood',1.55,0,-d+.24,1.5,.80,.44,DARK); shelf(r,1.55,.80,-d+.20,1.5,1.10,.34,DARK,3,seed=3,fill='goods')
    r.object = 'stuff'
    for i in range(3): r.box('wood',1.06+i*.49,.06,-d+.465,.46,.68,.012,'5a3b27'); r.lathe('gloss',1.22+i*.4,.40,-d+.48,[(.012,0),(.012,.02)],'b08a3a',8)
    r.box('wood',3.55,0,-2.2,.44,.75,.9,'6a4529',grain='z'); r.box('gloss',3.55,.75,-2.3,.40,.26,.44,'d0ccc0'); r.lathe('steel',3.55,.75,-1.92,[(.09,0),(.11,.12),(.10,.22),(.001,.25)],'c2c6c6',16)
    frame(r,2.85,1.35,-d+.03,.42,.54,tint='c9bfa6'); clock(r,3.35,1.72,-d+.02); frame(r,.02,1.4,-1.6,.6,.42,90,'7f9aa0','floral')
    pendant(r,1.85,1.55,-1.65,h,'red'); return (w,h,d),[bulb(1.85,1.52,-1.65,11.,.18)]


def bare(r):
    """비운 방. 장지와 접어 둔 상 하나"""
    w,h,d = 3.6,2.4,3.6; shell(r,w,h,d,('tatami','9c9160'),('paint','9f9372'),ceiling=('wood','9a7a50')); posts(r,w,h,d,'5d4029')
    for i in range(4): shoji(r,.50+i*.87,0,-d+.05+.03*(i%2),.89,1.80,rows=7,cols=3)
    r.box('paint',w/2,1.9,-d+.012,w-.2,h-1.9,.01,'b5aa88')
    with r.place(.16,0,-2.5,pitch=0,yaw=90): r.box('wood',0,.02,0,.90,.62,.05,CEDAR)
    for i in range(3): cushion(r,3.2,.055*i,-2.9,.52,('5a3a33','4a4f3a','5a3a33')[i],'cloth',i*4)
    r.box('wood',3.40,0,-1.4,.34,.60,.7,DARK,grain='z'); r.lathe('gloss',3.4,.60,-1.4,[(.05,0),(.08,.12),(.04,.22),(.001,.22)],'4a3a2c',12); r.box('print',.02,1.2,-1.4,.006,.5,.34,'d8d0ba',bevel=0)
    pendant(r,1.8,1.86,-1.8,h,'white'); return (w,h,d),[bulb(1.8,1.82,-1.8,7.,.2)]


# ------------------------------------------------------------------ 가게
SHOP = dict(ceiling=('paint','cfccc0'),skirt=None)


def florist(r):
    """큰길의 꽃집(N347·N350). 원본에서 읽은 것: 유리 바로 안의 화초, 흰 상자 더미, 어두운 안쪽, 왼쪽의 하늘빛 통"""
    w,h,d = 5.0,2.6,4.2; shell(r,w,h,d,('tile','8f8574'),('paint','a59c88'),hole=(.2,.05,4.8,2.3),**SHOP)
    g = np.random.default_rng(12)
    r.object = 'shell'
    for x in (.8,2.5,4.2): r.box('wood',x,0,-d+.35,1.5,.42,.5,CEDAR); r.box('wood',x,.42,-d+.22,1.5,.36,.28,CEDAR)
    r.object = 'stuff'
    for i in range(16):
        x = .3+i*.29; k = i%4; y,z = (.42,-d+.50) if i%2 else (.78,-d+.22); t = ('6f8f94','5b7f9c','9c5434','d9d6cc')[k]
        r.lathe('gloss',x,y,z,[(.09,0),(.115,.24),(.105,.24),(.001,.05)],t,12); (bush if i%3 else leafy)(r,x,y+.18,z,g.uniform(.45,.7),i,('4c7a35','3f6b34','5f8a3a')[i%3])
        if i%3==1: leafy(r,x,y+.30,z,.42,i+40,('d8b13a','c2506a','e0d8c8','9a6fb0')[i//3%4],9,.34)
    # 계산대와 포장대
    r.box('wood',3.7,0,-2.3,1.3,.86,.6,'b89462',grain='y'); r.box('wood',3.7,.86,-2.3,1.38,.03,.68,OAK); r.box('gloss',4.05,.89,-2.35,.30,.22,.32,'cfcabd'); r.tube('paper',[(3.2,.98,-2.45),(3.75,.98,-2.45)],.06,'c2a878',12,caps=True); r.tube('floral',[(3.2,.97,-2.25),(3.7,.97,-2.25)],.045,'d9a0a8',12,caps=True)
    carton(r,1.55,0,-1.95,.55,.34,.42,8,'d6d2c8'); carton(r,1.57,.34,-1.95,.50,.30,.40,-4,'dcd9d0'); carton(r,2.05,0,-1.7,.42,.28,.36,14,'b48e62'); carton(r,1.6,.64,-1.96,.40,.20,.30,6,'c9b0a8')
    # 앞쪽 바닥의 화초
    for i,(x,z,s) in enumerate(((.55,-.75,1.15),(1.10,-1.05,.75),(.40,-1.7,1.35),(2.5,-.95,.62),(2.95,-1.15,.95),(3.35,-.8,.60),(4.55,-.95,1.25),(4.2,-1.35,.8),(4.7,-2.0,1.5))):
        pot(r,x,0,z,.13+.03*(i%2),.24,('9c5434','8a4a30','d9d6cc','5b7f9c')[i%4]); (leafy if i%2==0 else bush)(r,x,.20,z,s,i+7,('4f7d38','3f6b34','6a8f3e')[i%3])
    # 매단 화분은 뒷벽에 붙인다. 떨어져 있으면 비스듬히 볼 때 벽에 빈 자국이 남는다.
    r.tube('steel',[(.9,2.2,-d+.13),(4.7,2.2,-d+.13)],.010,'8f9292',6)
    for i in range(6): r.tube('gloss',[(1.1+i*.66,2.2,-d+.13),(1.1+i*.66,1.86,-d+.13)],.003,'5a5a55',4); r.lathe('gloss',1.1+i*.66,1.74,-d+.13,[(.05,0),(.09,.10),(.08,.10),(.001,.03)],'9c5434',10); leafy(r,1.1+i*.66,1.80,-d+.16,.34,i+60,'5a8a3c',16,.12,1.7)
    r.box('gloss',.42,0,-3.2,.65,1.85,.7,'aebfc4'); r.box('gloss',.42,.35,-2.845,.52,1.35,.008,'46565a',bevel=0)
    return (w,h,d),[tube_lamp(r,1.5,2.5,-1.6,1.2,4.),tube_lamp(r,3.6,2.5,-2.4,1.2,4.)]


def closed_shop(r):
    """문을 닫은 가게. 반쯤 빈 선반과 천을 덮은 진열대"""
    w,h,d = 4.6,2.6,4.6; shell(r,w,h,d,('paint','7d776b'),('paint','a39b85'),hole=(.2,.05,4.4,2.3),**SHOP)
    for i in range(3): shelf(r,.75+i*1.53,0,-d+.22,1.45,1.95,.38,'8f7a58',5,seed=i,fill='few')
    shelf(r,.22,0,-2.4,1.8,1.6,.38,'8f7a58',4,seed=5,fill='few',yaw=90)
    for x,z,b,s in ((1.9,-2.1,1.7,.82),(3.55,-1.75,.9,.95)):
        r.box('wood',x,0,z,b,s,.75,CEDAR); r.box('cloth',x,s,z,b+.08,.02,.84,'bdb8aa',bevel=.01); r.box('cloth',x,s-.34,z+.415,b+.08,.35,.014,'b5b0a2',bevel=.004)
        for k in range(8): r.tube('cloth',[(x-b/2+k*b/7,s,z+.42),(x-b/2+k*b/7+.01,s-.34,z+.44)],[.012,.03],'aaa597',6)
    carton(r,3.9,0,-3.2,.5,.36,.4,12); carton(r,3.88,.36,-3.2,.44,.30,.36,-8,'98754c'); carton(r,3.3,0,-3.3,.4,.3,.36,30)
    chair(r,.95,-1.3,140,DARK,'54483a'); r.tube('wood',[(4.35,0,-2.4),(4.45,1.45,-2.7)],.013,'a5845a',6); r.box('cloth',4.35,0,-2.38,.26,.14,.10,'8d7a4c')
    clock(r,2.3,2.25,-d+.02); r.box('print',4.59,1.3,-1.9,.006,.60,.42,'c9c0a4',bevel=0)
    return (w,h,d),[tube_lamp(r,2.3,2.5,-2.2,1.2,4.5)]


def grocer(r):
    """잡화점. 가운데 낮은 진열대와 벽 선반"""
    w,h,d = 4.6,2.6,4.4; shell(r,w,h,d,('tile','a59d8c'),('paint','c9c2ae'),hole=(.2,.05,4.4,2.3),**SHOP)
    for i in range(3): shelf(r,.75+i*1.53,0,-d+.22,1.5,2.0,.38,'d0c8b2',6,seed=i+2,fill='goods')
    for x,yaw in ((.22,90),(4.38,-90)): shelf(r,x,0,-2.6,2.2,1.8,.38,'d0c8b2',5,seed=int(x)+8,fill='goods',yaw=yaw)
    for x in (1.55,3.0):
        shelf(r,x,0,-1.9,1.1,1.0,.34,'b9ae94',3,seed=int(x*3),fill='goods'); r.box('print',x,1.02,-1.76,.3,.12,.004,'d9b04a',bevel=0)
    r.box('gloss',4.05,0,-1.0,.70,.82,.55,'d6dcd8'); r.box('gloss',4.05,.82,-1.0,.72,.05,.57,'7d2f2a'); r.box('wood',.70,0,-.95,.9,.78,.5,OAK); r.box('gloss',.6,.78,-.95,.34,.20,.34,'b9b5a8')
    for i in range(5): r.lathe('gloss',.92+i*.001,.78,-.80-i*.075,[(.03,0),(.035,.12),(.03,.13),(.001,.13)],('b23b2c','d8a63a','4c7a35')[i%3],8)
    return (w,h,d),[tube_lamp(r,1.4,2.5,-2.,1.2,4.5),tube_lamp(r,3.2,2.5,-2.,1.2,4.5)]


def bookshop(r):
    """책과 오래된 종이를 다루는 가게. 이야기 장소가 아니라 이름 없는 집에 쓴다."""
    w,h,d = 4.4,2.6,4.4; shell(r,w,h,d,('plank','6d4a30'),('paint','b5a582'),hole=(.2,.05,4.2,2.3),ceiling=('wood','7d5b3c'),skirt=None)
    for i in range(3): shelf(r,.75+i*1.45,0,-d+.20,1.42,2.25,.32,CEDAR,7,seed=i+20)
    for x,yaw in ((.20,90),(4.20,-90)):
        for k in range(2): shelf(r,x,0,-1.5-k*1.35,1.3,2.1,.30,CEDAR,6,seed=int(x*7)+k,yaw=yaw)
    r.box('wood',2.2,0,-1.7,1.5,.62,.85,DARK)
    for i in range(5):
        for k in range(3):
            for n in range(2+(i*k)%4): r.box('paint',1.62+i*.29,.62+n*.022,-1.42-k*.27,.20,.021,.25,SPINES[(i*3+k+n)%10],bevel=.002)
    r.box('wood',3.1,0,-3.1,.9,.80,.5,OAK); r.tube('steel',[(3.3,.8,-3.1),(3.3,1.15,-3.1),(3.1,1.2,-3.0)],.010,'b08a3a',7); r.lathe('gloss',3.08,1.10,-2.98,[(.10,0),(.04,.10),(.001,.11)],'33594a',14)
    for x in (1.3,3.1): pendant(r,x,1.95,-1.9,h,'white')
    return (w,h,d),[bulb(1.3,1.91,-1.9,7.,.18),bulb(3.1,1.91,-1.9,7.,.18)]


def office(r):
    w,h,d = 4.4,2.5,4.0; shell(r,w,h,d,('tile','8c8f8a'),('paint','c6c6bc'),hole=(.4,.8,4.0,2.1),**SHOP)
    for x,z,yaw in ((1.2,-1.5,0),(3.0,-1.6,0),(2.1,-2.7,180)):
        with r.place(x,0,z,yaw=yaw):
            r.box('steel',0,.70,0,1.15,.03,.68,'9aa09c'); r.box('steel',-.40,0,0,.34,.70,.62,'878d89'); r.box('steel',.55,0,0,.03,.70,.62,'878d89')
            r.box('gloss',.10,.73,-.12,.06,.10,.14,'2a2c2e'); r.box('gloss',.10,.82,-.12,.50,.32,.035,'2a2c2e'); r.box('gloss',.10,.84,-.10,.46,.28,.004,'4a5c66',bevel=0); r.box('gloss',.10,.732,.12,.40,.015,.14,'c9c9c0'); books(r,-.52,-.18,.73,-.18,int(x*9),.28,.22)
            for k in range(4): r.box('paper',-.32,.732+k*.014,.14,.22,.013,.30,('d9d6cc','c9b98f')[k%2],bevel=0)
    for x,z in ((1.2,-.85),(3.0,-.95)):
        r.box('cloth',x,.44,z,.44,.07,.42,'3f5a72',bevel=.02); r.box('cloth',x,.58,z+.20,.40,.36,.05,'3f5a72',bevel=.02); r.tube('steel',[(x,.06,z),(x,.44,z)],.025,'4a4c4c',8)
        for k in range(5): a = k*1.2566; r.tube('steel',[(x,.07,z),(x+.26*np.cos(a),.03,z+.26*np.sin(a))],.016,'4a4c4c',6)
    r.object = 'shell'
    for i in range(4): r.box('steel',.55+i*.92,0,-d+.24,.88,1.78,.42,('9aa39c','a5aaa2')[i%2]); r.box('gloss',.55+i*.92,.95,-d+.455,.80,.70,.004,'5d6a6a',bevel=0); r.box('gloss',.80+i*.92,.80,-d+.46,.10,.02,.012,'3a3c3c')
    r.box('print',2.2,1.86,-d+.012,1.5,.5,.012,'e2e2da',bevel=0); clock(r,3.6,2.15,-d+.01); pot(r,4.05,0,-.9,.16,.28,'d9d6cc'); leafy(r,4.05,.25,-.9,1.1,5,'3f6b34',24,.2)
    r.object = 'stuff'
    return (w,h,d),[tube_lamp(r,1.4,2.42,-1.8,1.2,4.5),tube_lamp(r,3.0,2.42,-1.8,1.2,4.5)]


def cafe(r):
    w,h,d = 4.4,2.6,4.0; shell(r,w,h,d,('plank','5d3f2a'),('paint','b89f78'),hole=(.2,.4,4.2,2.3),ceiling=('wood','6a4a30'),skirt=None)
    r.object = 'shell'
    r.box('wood',w/2,0,-d+.02,w,1.0,.02,DARK,grain='y'); r.box('wood',2.0,0,-2.5,3.2,.98,.40,'5d3a24',grain='y'); r.box('wood',2.0,.98,-2.45,3.3,.05,.58,'8a5a36')
    r.object = 'stuff'
    for i in range(5): x = .75+i*.62; r.tube('steel',[(x,0,-1.95),(x,.62,-1.95)],.022,'8f8a80',8); r.lathe('gloss',x,.62,-1.95,[(.16,0),(.17,.03),(.16,.07),(.001,.08)],'7d2f26',16); r.lathe('steel',x,0,-1.95,[(.17,0),(.16,.02),(.001,.03)],'5a564e',14)
    r.object = 'shell'
    for y in (1.35,1.75): r.box('wood',2.0,y,-d+.15,3.0,.03,.26,'6a4529'); goods(r,.6,3.4,y+.03,-d+.15,int(y*10),.24,.14,.06)
    r.object = 'stuff'
    r.box('steel',3.2,1.03,-2.5,.42,.36,.36,'b4b7b7'); r.box('gloss',3.2,1.10,-2.31,.34,.14,.01,'2a2622')
    for i in range(4): r.lathe('gloss',1.0+i*.30,1.03,-2.42,[(.03,0),(.042,.07),(.037,.07),(.001,.012)],('d9d6cc','6b8a86')[i%2],12)
    r.box('wood',3.75,.66,-.95,.75,.035,.65,'8a5a36'); r.tube('iron',[(3.75,0,-.95),(3.75,.66,-.95)],.03,'2a2622',8); r.lathe('iron',3.75,0,-.95,[(.22,0),(.20,.02),(.001,.03)],'2a2622',14); chair(r,3.1,-1.0,85,DARK,'7d2f26'); chair(r,3.8,-1.55,180,DARK,'7d2f26')
    r.box('wood',1.0,.66,-.85,.75,.035,.65,'8a5a36'); r.tube('iron',[(1.0,0,-.85),(1.0,.66,-.85)],.03,'2a2622',8); chair(r,.4,-.9,85,DARK,'7d2f26'); chair(r,1.62,-.9,-88,DARK,'7d2f26')
    frame(r,.02,1.35,-1.5,.6,.45,90,'8d7a4c','floral'); r.box('print',4.38,1.4,-1.8,.006,.6,.42,'2a3a34',bevel=0)
    for x in (.9,2.0,3.1): pendant(r,x,1.78,-2.25,h,'green')
    return (w,h,d),[bulb(x,1.74,-2.25,5.5,.18) for x in (.9,2.0,3.1)]


# 차례가 곧 그림에서의 자리다. 앞의 열은 집, 뒤의 여섯은 가게. Interior.gdshaderinc 와 Interiors.gd 가 이 차례를 쓴다.
ROOMS = [tatami,alcove,living,kitchen,study,storeroom,hallway,bedroom,dining,bare,florist,closed_shop,grocer,bookshop,office,cafe]
