"""학교 체육관. 앞마당 유리문에서 들어서는 현관, 경기장, 그 옆 기구 창고.

B2481 의 북서쪽 안쪽 모서리에서 벽 두께 .2 를 들인 자리가 원점이다. x 동쪽 끝으로, z 남쪽으로, y 는 경기장 마루에서 위로 잰다.
창과 문은 바깥에 그려진 자리(tools/world/school.py, SchoolPass·SchoolFront·AlleyRow.gd)에 맞춘다.
"""
import numpy as np
from science import bump,away,CREAM,OAK,DARK,PALE,STEEL,GREY,SUN as SCHOOL_SUN,umbrella
from stairs import board,extinguisher,firedoor,lockers,slats

LONG,WIDE = 25.30,18.25
WEST,FRONT,SPLIT = -3.50,8.11,13.60      # 현관 서쪽 벽, 유리문이 선 벽, 현관과 창고 사이
IN = -.20                                # 현관 쪽에서 본 경기장 벽
EAVE,CROWN,LOW = 9.30,12.95,2.75         # 처마, 지붕 꼭대기, 현관 천장
PORCH,STEP = -.15,10.75                  # 신 신는 바닥과 마루가 시작하는 자리
WOOD,DECK = 2.70,4.55                    # 널벽 높이, 위쪽 통로 높이
SILL,HEAD = 5.95,7.55
ENTRY,STORE = (11.05,12.95),(14.15,17.35)
GATE = (-3.05,-.73)
NORTHS = [(.4+(j+.5)*4.085-1.82,.4+(j+.5)*4.085+1.82) for j in range(6)]
SOUTHS = [(-3.12+(j+.5)*4.014-1.78,-3.12+(j+.5)*4.014+1.78) for j in range(1,7)]
WESTS = [(.4+(j+.5)*3.455-1.5,.4+(j+.5)*3.455+1.5) for j in range(2)]
LOWS = [(-1.95+2.75*i,.10+2.75*i) for i in range(1,10)]
EXIT = (7.18,9.34)
EASTS = [(10.36,12.56,1.90,3.40),(3.36,5.16,1.45,2.80),(1.06,2.86,1.45,2.80)]
RIBS = [.42+4.085*k for k in range(7)]
PANEL,FLOOR,WHITE,IRON,MAT = 'bd9259','c9984f','e6e2d4','6f7c78','3f6b5a'


TREAD = [(.2,12.,5.,11.),(5.,11.,LONG/2,WIDE/2),(.2,15.,3.2,13.),(3.2,13.,5.,11.),(5.,11.,LONG-.6,8.3),(9.,WIDE-1.9,18.,WIDE-1.9)]   # 두 문에서 코트로, 창 앞 탁자로 다닌 길


def noise(x,z,k=0.):
    """0~1 로 천천히 바뀌는 얼룩"""
    return .5+.25*np.sin(x*1.31+z*.83+k)+.25*np.sin(x*.57-z*1.73+k*2.1)


def dirt_floor(p):
    """경기장 마루. 골 밑과 가운데 원, 문에서 오간 자리는 칠이 닳았고 벽 밑에는 왁스가 짙다."""
    x,z = p[...,0],p[...,2]; way = np.max([bump(away(x,z,q),.75) for q in TREAD],0)*.6
    under = np.max([bump(np.hypot((x-a)*.8,z-WIDE/2),1.7) for a in (3.6,LONG-3.6)]+[.7*bump(np.hypot(x-LONG/2,z-WIDE/2),1.6)],0)
    lane = np.maximum(way,under)*(.55+.45*noise(x*2,z*2)); edge = np.minimum(np.minimum(x,LONG-x),np.minimum(z,WIDE-z)).clip(0)
    return (1-.24*bump(edge,.16)-.08*bump(edge,.8)+.20*lane)[...,None]*np.ones(3),(.03+.50*lane).clip(0,.8)


def dirt_panel(p):
    """널벽. 공과 신발이 닿는 아래쪽이 긁혔고 문 옆은 손때로 짙다."""
    x,y,z = p[...,0],p[...,1],p[...,2]; kick = np.exp(-np.maximum(y,0)/.28); hand = bump(y-1.15,.35)*np.where(x<.1,np.maximum.reduce([bump(z-q,.30) for q in (*ENTRY,*STORE)]),0); hit = bump(y-1.7,.9)*noise(x*1.7,z*1.7,1.)
    return (1-.20*kick-.20*hand-.06*hit)[...,None]*np.ones(3),(.04+.42*kick+.40*hand+.18*hit).clip(0,.85)


def dirt_high(p):
    """널벽 위의 회벽. 공 자국이 군데군데 남고 처마 밑은 빗물이 배어 누렇다."""
    x,y,z = p[...,0],p[...,1],p[...,2]; ball = bump(y-3.6,.8)*np.maximum(0,noise(x*3.1,z*3.1,2.)-.55)*2; leak = bump(EAVE-y,.9)*np.maximum(0,noise(x*1.1,z*1.1,4.)-.6)*2
    return (1-.10*ball-.10*leak)[...,None]*(1-leak[...,None]*np.array([0,.04,.14])),(.06+.30*ball+.38*leak).clip(0,.6)


def dirt_store(p):
    """창고. 시멘트 바닥과 벽 아래가 거칠다."""
    x,y,z = p[...,0],p[...,1],p[...,2]
    if np.ptp(y)<.01: edge = np.minimum(np.minimum(x-WEST,IN+.3-x),np.minimum(z-SPLIT-.12,WIDE-z)).clip(0); return (1-.28*bump(edge,.12)+.06*bump(x+1.4,.6))[...,None]*np.ones(3),(.46+.22*bump(edge,.4)).clip(0,.9)
    foot = np.exp(-np.maximum(y,0)/.22); rub = bump(y-1.0,.4)*noise(x*2.3,z*2.3); door = bump(y-1.1,.4)*(x>IN-.05)*np.maximum(bump(z-STORE[0],.25),bump(z-STORE[1],.25))
    return (1-.26*foot-.12*rub-.18*door)[...,None]*(1-(.08*foot+.06*rub)[...,None]*np.array([0,.4,1.])),(.12+.44*foot+.26*rub+.35*door).clip(0,.9)


def dirt_entry(p):
    """현관 바닥"""
    x,z = p[...,0],p[...,2]; way = bump(away(x,z,(sum(GATE)/2,FRONT,-1.6,STEP+.6)),.55); way = np.maximum(way,bump(away(x,z,(-1.6,STEP+.6,IN,12.)),.5)); edge = np.minimum(np.minimum(x-WEST,IN-x),np.minimum(z-FRONT,SPLIT-z)).clip(0)
    return (1-.24*bump(edge,.08)-.05*way)[...,None]*np.ones(3),(.30+.35*way+.25*bump(edge,.15)).clip(0,.85)


def turned(v):
    """학교 교사 틀로 적은 방향을 체육관 틀로 옮긴다."""
    a,b = np.array([.27319,0,.96196]),np.array([.96600,0,-.25850]); side = lambda k: np.cross(k,(0,1.,0))
    w = a*v[0]+np.array([0,v[1],0])+side(a)*v[2]
    return np.array([w@b,w[1],w@side(b)])


SUN = turned(np.asarray(SCHOOL_SUN,float))
SUN = SUN/np.linalg.norm(SUN)


def arch(z):
    t = np.clip(np.abs(z-WIDE/2)/(WIDE/2),0,1)
    return EAVE+(CROWN-EAVE)*np.sqrt(np.maximum(0,1-t**2.2))


def skin(r,x0,x1,y0,y1,holes=(),wood=WOOD,high=CREAM,density=.42,dirt=None):
    """+z 를 보는 벽. holes 는 (x0,x1,y0,y1). 아래쪽은 세로 널을 댄다."""
    cut = sorted({x0,x1,*[np.clip(v,x0,x1) for h in holes for v in h[:2]]})
    for a,b in zip(cut,cut[1:]):
        if b-a<1e-4: continue
        gaps = sorted((h[2],h[3]) for h in holes if h[0]<(a+b)/2<h[1]); y = y0
        for lo,hi in [*gaps,(y1,y1)]:
            for c,d,low in ((y,min(lo,wood),True),(max(y,wood),lo,False)):
                if d-c<1e-4: continue
                q = (dirt or (dirt_panel if low else dirt_high)); m,k = max(1,int(np.ceil((b-a)/.30))),max(1,int(np.ceil((d-c)/(.18 if low or dirt else .45))))
                def look(m,k): s,t = np.meshgrid(np.linspace(a,b,m+1),np.linspace(c,d,k+1)); g = np.stack([s,t,0*s],-1); return (g,*q(g@r.spin.T+r.at))
                p,shade,wear = look(*r.spare(look,m,k))
                r.grid('panel' if low else 'plaster',p,np.broadcast_to((0,0,1.),p.shape),p[...,[1,0]] if low else p[...,:2],PANEL if low else high,density,shade=shade,wear=wear)
            y = max(y,hi)


def reveal(r,a,b,c,d,deep=.20,tint=CREAM):
    r.face('plaster',(a,c,0),(0,0,-deep),(0,d-c,0),tint,density=.5); r.face('plaster',(b,c,-deep),(0,0,deep),(0,d-c,0),tint,density=.5)
    r.face('plaster',(a,d,-deep),(b-a,0,0),(0,0,deep),tint,density=.5); r.face('worn',(a,c,0),(b-a,0,0),(0,0,-deep),'c6b48f',density=.5)


def window(r,a,b,c,d,n=4,rail=None,frost=False,seed=0):
    """+z 를 보는 알루미늄 창. 유리는 따로 그린다. 볕을 받는 모서리가 멀리서 흰 점선이 되지 않게 깎지 않는다."""
    z = -.15; reveal(r,a,b,c,d)
    for x in np.linspace(a,b,n+1): r.box('metal',np.clip(x,a+.02,b-.02),c,z,.045,d-c,.06,'b3bab6',0,'yYz',density=.4)
    rows = [c,*([rail] if rail else []),d]
    for y in rows: r.box('metal',(a+b)/2,min(y,d-.04),z,b-a,.04,.07,'b3bab6',0,'z',density=.4)
    old = r.object; r.object = 'frost' if frost else 'panes'; x = np.linspace(a,b,n+1)
    for lo,hi in zip(rows,rows[1:]):
        for j in range(n): r.face('frost' if frost else 'pane',(x[j],lo+.02,z),(x[j+1]-x[j],0,0),(0,hi-lo-.03,0),'dfe6e0',uv=(seed*7+j,hi-lo,seed*7+j+.9,0))
    r.object = old


def shell(r):
    r.rough('plank',(0,0,WIDE),(LONG,0,0),(0,0,-WIDE),FLOOR,dirt_floor,.30,density=.69)
    # 북쪽과 남쪽 벽
    skin(r,0,LONG,0,EAVE,[(a,b,SILL,HEAD) for a,b in NORTHS])
    for k,(a,b) in enumerate(NORTHS): window(r,a,b,SILL,HEAD,4,HEAD-.41,seed=k)
    with r.place(LONG,0,WIDE,180):
        far = lambda h: (LONG-h[1],LONG-h[0])
        skin(r,0,LONG,0,EAVE,[(*far(h),SILL,HEAD) for h in SOUTHS]+[(*far(h),.10,2.45) for h in LOWS])
        for k,h in enumerate(SOUTHS): window(r,*far(h),SILL,HEAD,4,HEAD-.41,seed=k+8)
        for h in LOWS:
            window(r,*far(h),.10,2.45,3,1.75,True); a,b = far(h)
            # 공을 막는 나무 살
            for y in (.42,.86,1.30,1.74,2.18): r.box('wood',(a+b)/2,y,.03,b-a+.10,.055,.035,OAK,0,'xX',density=.5)
    # 문이 있는 서쪽 벽, 비상문이 있는 동쪽 벽
    with r.place(0,0,WIDE,90):
        far = lambda h: (WIDE-h[1],WIDE-h[0])
        skin(r,0,WIDE,0,EAVE,[(*far(h),SILL,HEAD) for h in WESTS]+[(*far(ENTRY),0,2.25),(*far(STORE),0,2.45)]); gable(r)
        for k,h in enumerate(WESTS): window(r,*far(h),SILL,HEAD,3,HEAD-.41,seed=k+16)
    with r.place(LONG,0,0,-90):
        skin(r,0,WIDE,0,EAVE,[(EXIT[0],EXIT[1],0,2.5)]+list(EASTS)); gable(r)
        for h in EASTS: window(r,*h,2,None,True)
        a,b = EXIT; reveal(r,a,b,0,2.5,.12)
        # 두 짝이 맞물리는 쇠띠와 문 둘레를 막는 문틀. 틈으로 바깥이 비치면 흰 점선이 된다
        r.box('paint',(a+b)/2,0,-.050,.050,2.46,.008,'7c3f37',.002,'yz'); r.box('paint',(a+b)/2,0,-.112,b-a,2.5,.006,'4a2c28',0,'yYxXz')
        for s in (-1,1):
            m = (a+b)/2+s*.54; r.box('paint',m,0,-.08,1.06,2.46,.05,'8f4a40',.005,'yz'); r.box('gloss',m,1.42,-.053,.60,.62,.004,'39443f',.001,'z'); r.tube('steel',[(m-.44,1.02,-.03),(m+.44,1.02,-.03)],.014,'b4b8b8',8,caps=True)
        r.box('paint',(a+b)/2,2.62,.03,.42,.18,.06,'e8efe8',.004,'z')
    # 걸레받이
    for x,z,yaw,l in ((LONG/2,0,0,LONG),): r.box('wood',x,0,z+.012,l,.12,.024,DARK,.004,'yxXz',density=.4)
    r.box('wood',LONG-.012,0,EXIT[0]/2,.024,.12,EXIT[0],DARK,.004,'yXzZ',density=.4,grain='z'); r.box('wood',LONG-.012,0,(EXIT[1]+WIDE)/2,.024,.12,WIDE-EXIT[1],DARK,.004,'yXzZ',density=.4,grain='z')
    r.box('wood',.012,0,ENTRY[0]/2,.024,.12,ENTRY[0],DARK,.004,'yxzZ',density=.4,grain='z')
    # 널벽 위의 가로대
    for z,s in ((.02,0),(WIDE-.02,0)): r.box('wood',LONG/2,WOOD-.03,z,LONG,.07,.04,OAK,.004,'xX',density=.4)
    for x in (.02,LONG-.02): r.box('wood',x,WOOD-.03,WIDE/2,.04,.07,WIDE,OAK,.004,'zZ',density=.4,grain='z')


def gable(r):
    """둥근 지붕 밑의 마구리 벽"""
    x = np.linspace(0,WIDE,41); y = arch(x)+.015
    p = np.stack([np.stack([x,0*x+EAVE,0*x],1),np.stack([x,y,0*x],1)])
    r.grid('plaster',p,np.broadcast_to((0,0,1.),p.shape),p[...,:2],CREAM,.35)


def roof(r):
    z = np.linspace(WIDE,0,41); y = arch(z); dy = np.gradient(y,z)
    n = np.stack([0*z,-np.ones_like(z),dy],1); n /= np.linalg.norm(n,axis=1,keepdims=True)
    run = np.r_[0,np.hypot(np.diff(z),np.diff(y)).cumsum()]
    for k in range(4):
        a,b = LONG*k/4,LONG*(k+1)/4
        p = np.stack([np.stack([np.full_like(z,x),y,z],1) for x in (a,b)],1)
        r.grid('plaster',p[::-1],np.stack([n,n],1)[::-1],np.stack(np.broadcast_arrays(np.array([a,b])[None],run[:,None]),-1)[::-1],'cbc7b8',.32)
    # 지붕을 받치는 도리
    for t in np.linspace(.05,.95,15):
        q = WIDE*t; h = arch(q); k = (arch(q+.05)-arch(q-.05))/.1
        with r.place(0,h-.10,q,0,-np.degrees(np.arctan(k))): r.box('metal',LONG/2,-.05,0,LONG,.11,.06,'9aa39e',.004,'YxX',density=.22)
    # 휜 트러스
    s = np.linspace(.12,WIDE-.12,25); top = arch(s)-.24; low = top-.62*np.minimum(1,np.minimum(s,WIDE-s)/1.6+.35)
    for x in RIBS[1:-1]:
        for h in (top,low):
            for d in (-.07,.07): r.tube('metal',np.stack([np.full_like(s,x+d),h,s],1),.030,'8b9691',10,density=.25)
        for j in range(24):
            a,b = ((s[j],top[j]),(s[j+1],low[j+1])) if j%2 else ((s[j],low[j]),(s[j+1],top[j+1])); r.tube('metal',[(x,a[1],a[0]),(x,b[1],b[0])],.017,'8b9691',5,density=.25)
        # 벽기둥과 밑동에 두른 보호대
        for q,e in ((0,1),(WIDE,-1)):
            # 남쪽 아래는 창이 이어지므로 위쪽 통로에서 선다.
            y = 0 if e>0 else DECK
            r.box('plaster',x,y,q+e*.13,.30,arch(.13)-y,.26,'d2cbb6',.012,'yY'+('z' if e>0 else 'Z'),density=.4)
            if e<0: continue
            pad(r,x); r.solid(x-.2,min(q,q+e*.33),x+.2,max(q,q+e*.33))


def pad(r,x):
    """기둥을 감싼 두꺼운 비닐 덮개. 모서리가 둥글고 속이 뭉쳐 울퉁불퉁하며, 끈 세 줄로 묶었다."""
    g = np.random.default_rng(int(x*10)); w,d,k = .215,.345,.055; a = np.linspace(0,np.pi/2,5)
    edge = np.r_[[[w,.0],[w,.12]],np.stack([w-k+k*np.cos(a),d-k+k*np.sin(a)],1),[[.10,d],[0,d]]]; edge = np.r_[edge,(edge*[-1,1])[:-1][::-1]]; out = np.r_[[[1,0],[1,0]],np.stack([np.cos(a),np.sin(a)],1),[[0,1],[0,1]]]; out = np.r_[out,(out*[-1,1])[:-1][::-1]]
    y = np.r_[.02,.05,np.linspace(.12,1.72,13),1.79,1.82]; tie = np.max([bump(y-q,.05) for q in (.38,.95,1.52)],0); fat = .010*np.sin(y*7.1+g.uniform(0,6))-.016*tie-.030*(np.exp(-(y-.02)/.03)+np.exp(-(1.82-y)/.03))
    puff = fat[:,None]+.006*np.sin(np.arange(len(edge))*1.9+y[:,None]*5.3); q = edge+out*puff[...,None]; p = np.stack([x+q[...,0],np.broadcast_to(y[:,None],puff.shape),q[...,1]],-1)
    n = np.cross(np.gradient(p,axis=1),np.gradient(p,axis=0)); n /= np.linalg.norm(n,axis=2,keepdims=True); rub = bump(y-.55,.45)[:,None]*(.5+.5*np.sin(np.arange(len(edge))*1.3+x)); s = 1-.22*np.exp(-y/.12)[:,None]-.18*tie[:,None]+.22*rub
    p,n,s = p[:,::-1],-n[:,::-1],s[:,::-1]; r.grid('leather',p,n,np.stack([p[...,0]+p[...,2],p[...,1]],-1),MAT,.6,shade=s)
    r.grid('leather',np.stack([p[-1],np.broadcast_to([x,1.80,.12],p[-1].shape)]),np.broadcast_to((0,1.,0),(2,len(edge),3)),np.stack([p[-1][:,[0,2]]]*2),MAT,.5)
    for h in (.38,.95,1.52):
        j = np.argmin(abs(y-h)); c = edge+out*(fat[j]+.004); r.tube('cloth',np.stack([x+c[:,0],0*c[:,0]+h,c[:,1]],1),.006,'d9d2bc',6,density=.5)


def deck(r):
    """창 닦고 막을 여닫을 때 걷는 위쪽 통로"""
    for q,e in ((0,1),(WIDE,-1)):
        back = 'z' if e>0 else 'Z'
        r.box('plaster',LONG/2,DECK-.14,q+e*.48,LONG,.14,.96,'cfc8b4',.006,'xX'+back,density=.35)
        for h in (.12,.55,1.02): r.tube('metal',[(0,DECK+h,q+e*.92),(LONG,DECK+h,q+e*.92)],.020 if h>1 else .012,IRON,10 if h>1 else 6,density=.3)
        for x in np.linspace(.05,LONG-.05,22): r.box('metal',x,DECK,q+e*.92,.035,1.02,.035,IRON,.003,'y',density=.3)
        for x in RIBS[1:-1]: r.box('metal',x,DECK-.42,q+e*.52,.07,.28,.62,IRON,.006,'Y'+back,density=.4)
        for x in np.linspace(1.2,LONG-1.2,9): r.tube('metal',[(x,DECK-.13,q+e*.90),(x,DECK-.55,q+e*.02)],.018,IRON,6,density=.3)
    # 오르는 사다리
    for s in (-.2,.2): r.tube('metal',[(.10,.6,7.1+s),(.10,DECK+1.,7.1+s)],.018,IRON,14,density=.5)
    for k in range(14): r.tube('metal',[(.10,.75+k*.28,6.9),(.10,.75+k*.28,7.3)],.012,IRON,10,density=.5)


def goal(r,out,rim=3.05):
    """벽에서 +z 로 내민 농구대"""
    y = rim-.15; z = out
    r.box('enamel',0,y,z,1.80,1.05,.035,'dfe1da',.004,density=.8)
    for a,b,w,h in ((0,.0,1.80,.05),(0,1.0,1.80,.05)): r.box('paint',a,y+b,z+.019,w,h,.003,'33383a',.0005,'z')
    for s in (-1,1): r.box('paint',s*.875,y,z+.019,.05,1.05,.003,'33383a',.0005,'z'); r.box('paint',s*.28,y+.15,z+.019,.045,.45,.003,'b5402f',.0005,'z')
    for b in (.15,.56): r.box('paint',0,y+b,z+.0195,.60,.045,.003,'b5402f',.0005,'z')
    t = np.linspace(0,2*np.pi,37); c = np.array([0,rim,z+.40]); r.tube('gloss',np.stack([c[0]+.228*np.cos(t),0*t+rim,c[2]+.228*np.sin(t)],1),.010,'c5522c',12); r.box('gloss',0,rim-.05,z+.10,.14,.06,.16,'c5522c',.004)
    # 그물
    r.thin = True
    for k in range(12):
        for d in (1,-1):
            a = 2*np.pi*(k+np.array([0,.5,1.,1.5])*d)/12; q = np.array([.226,.185,.150,.135]); r.tube('cloth',np.stack([q*np.cos(a),rim-np.array([.01,.15,.29,.42]),c[2]+q*np.sin(a)],1),.0032,'e6e2d6',4,density=.3)
    r.thin = False
    for s in (-1,1):
        r.tube('metal',[(s*.55,y+.85,.02),(s*.55,y+.85,z-.02)],.030,IRON,14,density=.5); r.tube('metal',[(s*.55,y+.18,.02),(s*.55,y+.18,z-.02)],.030,IRON,14,density=.5)
        r.tube('metal',[(s*.55,y+.18,.05),(s*.55,y+.85,z-.05)],.018,IRON,10,density=.5)
    for h in (.18,.85): r.tube('metal',[(-.7,y+h,z-.04),(.7,y+h,z-.04)],.024,IRON,12,density=.5)


def ball(r,x,y,z,tint,rad=.12,mark='4b2a1c'):
    t = np.linspace(-1,1,15); prof = [(max(rad*np.sqrt(max(1-k*k,0)),.002),rad*(1+k)) for k in np.sin(t*np.pi/2)]; r.lathe('leather',x,y,z,prof,tint,28)
    if mark:
        a = np.linspace(0,2*np.pi,21); c = np.array([x,y+rad,z]); e = rad*1.004
        for u,v in (((1,0,0),(0,0,1)),((1,0,0),(0,1,0)),((0,0,1),(0,1,0))): r.tube('leather',c+e*(np.cos(a)[:,None]*np.array(u)+np.sin(a)[:,None]*np.array(v)),.0022,mark,4,density=.3)


def cart(r,kind,seed):
    """공 담는 수레"""
    rng = np.random.default_rng(seed); w,d = .92,.62
    for sx in (-1,1):
        for sz in (-1,1): r.tube('metal',[(sx*w/2,.10,sz*d/2),(sx*w/2,.92,sz*d/2)],.013,'8e9793',7); r.tube('leather',[(sx*w/2-.018,.05,sz*d/2),(sx*w/2+.018,.05,sz*d/2)],.048,'2a2c2c',12,caps=True)
    for y in (.16,.54,.92):
        for s in (-1,1): r.tube('metal',[(-w/2,y,s*d/2),(w/2,y,s*d/2)],.010,'8e9793',6); r.tube('metal',[(s*w/2,y,-d/2),(s*w/2,y,d/2)],.010,'8e9793',6)
    for k in range(1,7):
        for s in (-1,1): r.tube('metal',[(-w/2+w*k/7,.16,s*d/2),(-w/2+w*k/7,.92,s*d/2)],.005,'8e9793',5,density=.4)
    r.box('metal',0,.15,0,w,.012,d,'8e9793',.002)
    tones,rad = ((['b5642f','a85a2b','c06d35'],.121),(['e2dcc6','d9c14a','4d6f9c'],.106))[kind]
    for j,y in enumerate((.165,.38,.60)):
        for a in range(3):
            for b in range(2):
                if j==2 and rng.random()<.35: continue
                ball(r,(a-1)*.27+rng.normal(0,.01),y,(b-.5)*.27+rng.normal(0,.01),tones[int(rng.integers(3))],rad,'4b2a1c' if kind==0 else None)
    r.solid(-w/2,-d/2,w/2,d/2)


def folding(r,x,z,yaw):
    """접이의자"""
    with r.place(x,0,z,yaw):
        r.box('leather',0,.43,.0,.40,.035,.37,'50606e',.012); r.box('leather',0,.64,-.235,.40,.19,.028,'50606e',.010)
        for s in (-1,1):
            r.tube('metal',[(s*.215,.0,.21),(s*.215,.44,-.10),(s*.205,.82,-.25)],.011,'8d9590',7); r.tube('metal',[(s*.195,.0,-.23),(s*.195,.43,.15)],.011,'8d9590',7)
        for q in ((.03,.19),(.03,-.21)): r.tube('metal',[(-.21,*q),(.21,*q)],.008,'8d9590',6)
        r.solid(-.22,-.25,.22,.22)


def table(r,x,z,yaw,cloth=None):
    with r.place(x,0,z,yaw):
        r.box('worn',0,.68,0,1.80,.028,.45,'c9b48c',.006); r.box('metal',0,.655,0,1.70,.025,.36,GREY,.003,'Y')
        for s in (-1,1):
            for k in (-1,1): r.tube('metal',[(s*.78,.66,k*.17),(s*.78,.01,k*.20)],.013,'8d9590',7)
            r.tube('metal',[(s*.78,.10,-.20),(s*.78,.10,.20)],.010,'8d9590',6)
        r.solid(-.9,-.23,.9,.23)


def chair_cart(r):
    """접은 의자를 세워 실은 수레"""
    r.box('metal',0,.10,0,1.75,.04,.56,'5f7a8c',.004); [r.tube('leather',[(sx*.72-.02,.05,sz*.2),(sx*.72+.02,.05,sz*.2)],.05,'2a2c2c',12,caps=True) for sx in (-1,1) for sz in (-1,1)]
    for s in (-1,1):
        for k in (-1,1): r.tube('metal',[(s*.86,.12,k*.24),(s*.86,1.0,k*.24)],.016,'5f7a8c',7)
        r.tube('metal',[(s*.86,1.0,-.24),(s*.86,1.0,.24)],.016,'5f7a8c',7)
    g = np.random.default_rng(6)
    for i in range(17):          # 접은 의자. 쇠 테 안에 등받이와 앉는 판이 들었고 기운 정도가 조금씩 다르다.
        with r.place(-.77+i*.092,.14,g.uniform(-.012,.012),0,0,4+g.uniform(-2,3)):
            t = np.linspace(0,np.pi,9)[:,None]; bow = np.r_[[[0,0,.205]],[[0,.79,.200]],np.array([0,.79,0])+np.array([0,1,0])*.055*np.sin(t[1:-1])+np.array([0,0,1])*.200*np.cos(t[1:-1]),[[0,.79,-.200]],[[0,0,-.205]]]
            r.tube('metal',bow,.0105,'9aa29d',8,density=.4); r.tube('metal',[(.018,.02,.172),(.018,.60,.172)],.0095,'9aa29d',7,density=.4); r.tube('metal',[(.018,.02,-.172),(.018,.60,-.172)],.0095,'9aa29d',7,density=.4)
            for h,q in ((.05,.172),(.60,.172)): r.tube('metal',[(.018,h,-q),(.018,h,q)],.008,'9aa29d',7,density=.4)
            r.box('leather',.004,.655,0,.022,.155,.375,'50606e' if i%6!=4 else '6a5a4c',.009,density=.6); r.box('leather',.024,.16,0,.028,.36,.315,'50606e' if i%6!=4 else '6a5a4c',.010,density=.6)
            for k in (-1,1): r.lathe('paint',0,-.004,k*.205,[(.014,0),(.014,.028),(.010,.030)],'2a2c2c',9)
    r.solid(-.9,-.29,.9,.29)


def drape(r):
    """피아노에 씌운 천. 모서리에서 접혀 늘어지고 앞자락에는 술이 달렸다."""
    path = np.array([(-.225,.66),(-.228,1.0),(-.225,1.285),(-.205,1.312),(-.10,1.318),(.10,1.318),(.185,1.312),(.205,1.285),(.208,1.0),(.212,.745),(.235,.722),(.33,.720),(.43,.716),(.452,.695),(.458,.62),(.462,.545)]); side = np.gradient(path,axis=0); side = np.stack([-side[:,1],side[:,0]],1); side /= np.linalg.norm(side,axis=1,keepdims=True)
    x = np.linspace(.775,-.775,45); hang = np.clip((np.arange(len(path))-12)/3,0,1)[:,None]; fold = .010*hang*np.sin(x*23)+.004*np.sin(x*9+path[:,:1]*20)+.003*np.sin(x*31+path[:,1:]*13)
    q = path[:,None]+side[:,None]*(fold+.006)[...,None]; p = np.stack([np.broadcast_to(x,q.shape[:2]),q[...,1],q[...,0]],-1); n = np.cross(np.gradient(p,axis=1),np.gradient(p,axis=0)); n /= np.linalg.norm(n,axis=2,keepdims=True); n *= np.sign((n[...,1:]*np.broadcast_to(side[:,None,::-1],q.shape)).sum(-1,keepdims=True)+1e-9)
    if np.cross(p[0,1]-p[0,0],p[1,0]-p[0,0])@n[0,0]<0: p,n = p[:,::-1],n[:,::-1]
    r.grid('canvas',p,n,np.stack([p[...,0],np.broadcast_to(np.r_[0,np.linalg.norm(np.diff(path,axis=0),axis=1).cumsum()][:,None],q.shape[:2])],-1),'6d3038')
    for s in (-1,1):          # 옆자락
        z = np.linspace(-.222,.205,15); y = np.linspace(.70,1.312,8)[:,None]; g = np.stack([s*(.782+.012*np.sin(z*40+y*2)*(1.35-y)),np.broadcast_to(y,(8,15)),np.broadcast_to(-s*z if s>0 else z,(8,15))],-1)
        if s>0: g[...,2] = z[::-1]
        m = np.cross(np.gradient(g,axis=1),np.gradient(g,axis=0)); r.grid('canvas',g,m/np.linalg.norm(m,axis=2,keepdims=True),g[...,[2,1]],'65292f')
    for k in range(62): q = -.765+.0251*k; r.box('cloth',q,.510,.462+.010*np.sin(q*23),.011,.042,.005,'c2a45c',0,'y',density=.4)


def piano(r):
    """천을 씌운 세로 피아노"""
    r.box('gloss',0,.0,.0,1.50,.58,.36,'17181a',.008,'y'); r.box('gloss',0,.58,.11,1.48,.10,.58,'17181a',.010)
    for s in (-1,1): r.box('gloss',s*.68,0,.32,.08,.58,.08,'17181a',.008,'y'); r.lathe('metal',s*.68,-.0,.32,[(.03,0),(.03,.02)],'a08a4a',10)
    drape(r)
    r.box('leather',0,.44,.78,.66,.06,.34,'1d1d1f',.02); [r.box('gloss',sx*.29,0,.78+sz*.13,.04,.44,.04,'17181a',.004,'yY') for sx in (-1,1) for sz in (-1,1)]
    r.solid(-.78,-.22,.78,.45); r.solid(-.34,.6,.34,.96)


def ends(r,at):
    """동쪽 앞벽과 양쪽 농구대"""
    with r.place(LONG,0,0,-90):
        with r.place(WIDE/2,0,0): goal(r,1.45)
        r.face('pic',(EXIT[0]+EXIT[1])/2*np.array([1,0,0])+np.array([-.205,2.625,.061]),(.41,0,0),(0,.17,0),uv=at['exit'])
        r.box('wood',WIDE/2,6.55,.03,1.30,1.30,.05,OAK,.010,'z'); r.face('pic',(WIDE/2-.60,6.60,.0555),(1.2,0,0),(0,1.2,0),uv=at['crest'])
        r.box('wood',4.2,4.0,.03,3.10,2.16,.05,OAK,.010,'z'); r.face('pic',(2.70,4.05,.0555),(3.0,0,0),(0,2.06,0),uv=at['song'])
        r.disc('pic',(WIDE-4.3,5.15,.07),(0,0,1),.36,seg=30,uv=at['clock']); r.tube('metal',[(WIDE-4.3,5.15,0),(WIDE-4.3,5.15,.075)],.38,'5c6462',30)
        r.box('gloss',WIDE-4.3,3.72,.05,1.70,.86,.09,'20262a',.008,'z'); r.face('pic',(WIDE-5.12,3.75,.0955),(1.64,0,0),(0,.80,0),uv=at['score'])
    with r.place(0,0,WIDE,90):
        with r.place(WIDE/2,0,0): goal(r,1.45)
        r.face('pic',(12.0,3.05,.006),(4.2,0,0),(0,.70,0),uv=at['motto'])
        for a,b in ((ENTRY,2.25),(STORE,2.45)):
            m = WIDE-sum(a)/2; w = a[1]-a[0]
            for s in (-1,1): r.box('wood',m+s*(w/2+.05),0,.0,.10,b+.10,.12,DARK,.006,'y',grain='y')
            r.box('wood',m,b,.0,w,.10,.12,DARK,.006,'xX')
        # 현관 쪽 두 짝 문은 벽에 붙여 열어 두었다.
        m = WIDE-sum(ENTRY)/2
        for s in (-1,1): 
            c = m+s*(.95+.10+.475)
            if s<0: continue
            r.box('wood',c,.01,.05,.94,2.20,.04,'a5794a',.005,'y',grain='y'); r.box('gloss',c,1.20,.071,.30,.70,.004,'48524f',.001,'z'); r.box('steel',c-.38,.95,.085,.03,.22,.03,'a9aeab',.004)
        # 창고 미닫이 철문 한 짝은 열려 있다.
        a = WIDE-STORE[1]; w = (STORE[1]-STORE[0])/2
        r.box('paint',a+w/2,.02,-.11,w,2.42,.05,'8fa39c',.005,'y'); [r.box('paint',a+w/2,y,-.082,w-.10,.06,.012,'7d928b',.003,'z') for y in (.35,1.15,1.95)]; r.box('metal',a+w-.12,1.0,-.07,.05,.18,.03,STEEL,.004)
        r.face('pic',(a+w*.5-.24,1.55,-.0838),(.48,0,0),(0,.126,0),uv=at['store'])
    # 옆 농구대는 위쪽 통로에 달았다.
    for x in (6.3,LONG-6.3):
        with r.place(x,0,.92): goal(r,.42,2.9)
        with r.place(x,0,WIDE-.92,180): goal(r,.42,2.9)


def lobby(r,at):
    r.level = (-.5,2.)
    w = IN-WEST
    r.rough('slab',(WEST,PORCH,STEP),(w,0,0),(0,0,FRONT-STEP-.18),'8f8c82',dirt_entry); r.rough('lino',(WEST,0,SPLIT),(w,0,0),(0,0,STEP-SPLIT),'a39678',dirt_entry)
    r.face('plank',(IN,0,ENTRY[1]),(-IN,0,0),(0,0,ENTRY[0]-ENTRY[1]),FLOOR)
    r.box('worn',(WEST+IN)/2,-.06,STEP+.02,w,.062,.11,OAK,.010,'xXZ'); r.face('paint',(IN,PORCH,STEP),(-w,0,0),(0,-PORCH,0),'8f8c80')
    r.face('board',(WEST,LOW,FRONT),(w,0,0),(0,0,SPLIT-FRONT),'d9d5c8',density=.6)
    kind = dict(wood=1.0,density=.8)
    with r.place(0,0,FRONT): skin(r,WEST,IN,PORCH,LOW,[(GATE[0],GATE[1],PORCH,2.42)],**kind); reveal(r,GATE[0],GATE[1],PORCH,2.42,.18)
    with r.place(IN,0,0,-90): skin(r,FRONT,SPLIT,PORCH,LOW,[(ENTRY[0],ENTRY[1],PORCH,2.25)],**kind)
    with r.place(WEST,0,0,90): skin(r,-SPLIT,-FRONT,PORCH,LOW,**kind)
    with r.place(0,0,SPLIT,180): skin(r,-IN,-WEST,PORCH,LOW,**kind)
    for z in ENTRY: r.face('plaster',(0,0,z) if z==ENTRY[1] else (IN,0,z),(IN if z==ENTRY[1] else -IN,0,0),(0,2.25,0),CREAM)
    r.face('plaster',(IN,2.25,ENTRY[0]),(-IN,0,0),(0,0,ENTRY[1]-ENTRY[0]),CREAM)
    # 바깥에 그려진 두 짝 유리문의 안쪽
    m = sum(GATE)/2; z = FRONT-.10
    for x in (-1.16,-.42,.42,1.16): r.box('steel',m+x,PORCH,z,.06,2.55,.06,'b4b8b8',.004,'y')
    for y in (PORCH,1.70,2.35): r.box('steel',m,y,z,2.36,.06,.06,'b4b8b8',.004)
    r.box('steel',m,PORCH,z,.05,1.85,.05,'b4b8b8',.004); [r.box('steel',m+x,.55,z+.05,.03,.36,.03,'b4b8b8',.004) for x in (-.09,.09)]
    old = r.object; r.object = 'frost'
    for a,b in ((-1.13,-.45),(-.39,-.025),(.025,.39),(.45,1.13)): r.face('frost',(m+a,PORCH+.06,z),(b-a,0,0),(0,1.79,0),'dfe6e0')
    r.face('frost',(m-1.13,1.76,z),(2.26,0,0),(0,.58,0),'dfe6e0'); r.object = old
    # 신발장과 발판
    with r.place(0,PORCH,0):
        with r.place(WEST,0,9.62,90): lockers(r,2.03,1)
    slats(r,-2.9,-1.3,STEP-.50,STEP-.04,PORCH)
    r.box('felt',m,PORCH,FRONT+.50,1.7,.014,.70,'4f5a55',.004,'y')
    # 주인 없는 우산을 모아 둔 통
    with r.place(-.52,PORCH,10.05,-90):
        r.lathe('metal',0,0,0,[(.13,0),(.15,.02),(.165,.46),(.172,.47),(.160,.46),(.142,.03),(.001,.03)],'5d7681',22); umbrella(r,-.05,.03,.02,'1f2224'); umbrella(r,.06,.03,-.03,'e4e9e8',True); umbrella(r,.02,.03,.07,'39546c'); r.solid(-.17,-.17,.17,.17)
    r.box('wood',IN-.012,1.05,10.05,.024,.52,.40,PALE,.003,'X'); r.face('pic',(IN-.0245,1.07,9.87),(0,0,.36),(0,.48,0),uv=at['lost'])
    # 마루 쪽 게시판과 소화기
    with r.place(WEST,1.02,12.2,90): board(r,at,2.2,[('hours',-1.02,.24,.42,.56),('rules',-.50,.24,.42,.56),('clubs',.04,.30,.36,.48),('health',.50,.26,.36,.48)])
    with r.place(-.85,0,SPLIT-.14,180): extinguisher(r,at)
    with r.place(-2.35,0,SPLIT,180):
        r.box('wood',0,0,.17,.80,.92,.32,'b48b58',.005,'z',grain='y'); r.face('pic',(-.32,.70,.334),(.64,0,0),(0,.137,0),uv=at['slipper'])
        for k in range(4): r.box('felt',-.29+k*.19,.922,.18,.085,.05,.24,'4f6a5c',.02,'y')
        r.solid(-.42,0,.42,.34)
    r.box('wood',IN-.02,2.32,12.,.03,.125,.60,PALE,.003,'X'); r.face('pic',(IN-.0355,2.325,11.71),(0,0,.58),(0,.115,0),uv=at['gym'])
    r.level = None


def racket(r,x,y,tint):
    """벽에 건 배드민턴 채. 머리가 위로 간다."""
    a = np.linspace(0,2*np.pi,25); r.tube('steel',np.stack([x+.102*np.sin(a),y+.125*np.cos(a),0*a+.045],1),.0055,tint,7)
    for q in np.linspace(-.075,.075,7): h = .125*np.sqrt(1-(q/.102)**2); r.tube('paint',[(x+q,y-h,.045),(x+q,y+h,.045)],.0011,'e8e6da',4)
    for q in np.linspace(-.095,.095,8): w = .102*np.sqrt(1-(q/.125)**2); r.tube('paint',[(x-w,y+q,.045),(x+w,y+q,.045)],.0011,'e8e6da',4)
    r.tube('steel',[(x,y-.125,.045),(x,y-.36,.045)],.0042,'a9aca8',7); r.tube('leather',[(x,y-.36,.045),(x,y-.54,.045)],.0125,'2a2c2c',9,caps=True)


def hung(r):
    """창고 벽에 걸고 얹은 것"""
    z0 = SPLIT+.12; g = np.random.default_rng(19)
    # 뜀틀 뒤 벽: 채 여섯과 셔틀콕 통
    with r.place(-2.55,0,z0,0):
        r.box('wood',0,1.70,.014,1.40,.07,.028,'9a7a50',.004,'z')
        for k in range(6):
            x = -.58+.232*k; [r.tube('metal',[(x+s*.030,1.735,.02),(x+s*.030,1.742,.075)],.004,IRON,6,caps=True) for s in (-1,1)]; racket(r,x,1.875,['8a4038','4f7f9c','d8d4c4','8a4038','4f8a62','4f7f9c'][k])
    # 서쪽 벽의 긴 선반: 바구니, 접은 조끼, 말아 둔 그물, 확성기
    with r.place(WEST,0,15.95,90):
        r.box('worn',0,2.16,.20,3.50,.028,.40,'a4845a',.004,'z')
        for q in (-1.6,-.55,.55,1.6): r.box('metal',q,1.92,.010,.032,.24,.016,IRON,.002); r.tube('metal',[(q,1.93,.02),(q,2.15,.34)],.009,IRON,7)
        for q,t in ((-1.40,'5f8fa6'),(-.93,'c9b04a')):          # 플라스틱 바구니
            for sx in (-1,1): r.box('vinyl',q+sx*.205,2.188,.20,.012,.20,.30,t,.004,'y')
            for sz in (-1,1): r.box('vinyl',q,2.188,.20+sz*.15,.41,.20,.012,t,.004,'y')
            r.box('vinyl',q,2.188,.20,.41,.010,.30,t,.002,'y'); r.box('vinyl',q,2.375,.357,.43,.020,.016,t,.004)
            for k in range(7): ball(r,q-.13+.13*(k%3)+g.uniform(-.01,.01),2.20+.075*(k//3),.11+.12*((k//2)%2)+g.uniform(-.02,.02),['d8dc7a','e6e2d4'][q<-1],.062,'b9b890')
        for j,(q,t) in enumerate(((-.42,'c5562e'),(-.08,'4f7f9c'))):     # 색 조끼
            for k in range(6): r.box('cloth',q+g.uniform(-.008,.008),2.188+.024*k,.20,.27,.023,.30,t if k%2 else ('d0683e' if j==0 else '5d8dab'),.009)
        for k,(q,y) in enumerate(((.30,2.27),(.47,2.27),(.385,2.415))):         # 말아 둔 그물
            r.tube('cloth',[(q,y,.02),(q,y,.38)],.082,['3c5148','2f3f52','3c5148'][k],18,caps=True)
            for d in (.10,.30): r.tube('cloth',[(q,y,d-.012),(q,y,d+.012)],.0845,'d8d4c4',18)
        with r.place(.88,2.188,.20,25): r.tube('vinyl',[(-.02,.10,-.11),(-.02,.10,.0),(-.02,.10,.12),(-.02,.10,.15)],[.035,.045,.098,.104],'e6e2d4',22); r.tube('vinyl',[(-.02,.10,-.13),(-.02,.10,-.10)],.030,'c5562e',16,caps=True); r.box('vinyl',-.02,.0,-.04,.035,.075,.05,'2a2c2c',.008)
        r.box('card',1.36,2.188,.20,.46,.28,.32,'b08d5e',.006,'y'); r.decal = True; r.face('paper',(1.337,2.36,.3615),(.046,0,0),(0,.105,0),'c8b07a'); r.face('paper',(1.32,2.29,.3615),(.08,0,0),(0,.022,0),'2a2119'); r.decal = False
    # 줄넘기 다발
    with r.place(WEST,0,14.72,90):
        r.box('wood',0,1.66,.012,.62,.07,.024,'9a7a50',.004,'z')
        for k in range(5):
            x = -.24+.12*k; r.tube('metal',[(x,1.69,.02),(x,1.70,.075)],.005,IRON,6,caps=True); t = ['c5562e','4f7f9c','d2b23a','4f8a62','d8d4c4'][k]
            for j in range(2): a = np.linspace(0,2*np.pi,17); d = .30-.05*j; r.tube('vinyl',np.stack([x+(.030-.008*j)*np.sin(a),1.69-d*(1-np.cos(a))/2,.050+.012*j+.010*np.sin(2*a)],1),.0045,t,6)
            for j in (-1,1): r.tube('vinyl',[(x+j*.012,1.40,.075),(x+j*.018,1.27,.078)],.0105,'e6e2d4' if k%2 else '2a2c2c',9,caps=True)
    # 창 옆에 세운 마루 걸레 둘
    for k,x in enumerate((-1.62,-1.36)):
        r.tube('wood',[(x,.07,WIDE-.24),(x+.03,1.42,WIDE-.035)],.013,'c09a68',9,caps=True); r.box('wood',x,.045,WIDE-.24,.21,.03,.10,'8a5a34',.006)
        for j in range(15): q = x-.105+.015*j; r.tube('cloth',[(q,.055,WIDE-.24),(q+g.uniform(-.005,.005),.030,WIDE-.315),(q+g.uniform(-.012,.012),.007,WIDE-.36-g.uniform(0,.03))],.0085,['cfcabb','bdb7a6','d9d5c8'][j%3],5)
    r.solid(-1.75,WIDE-.36,-1.24,WIDE)


def store(r,at):
    r.level = (-.5,2.)
    w = IN-WEST; z0 = SPLIT+.12
    r.rough('slab',(WEST,0,WIDE),(w,0,0),(0,0,z0-WIDE),'8a877d',dirt_store); r.face('slab',(IN,0,STORE[1]),(-IN,0,0),(0,0,STORE[0]-STORE[1]),'8a877d'); r.face('plaster',(WEST,LOW,z0),(w,0,0),(0,0,WIDE-z0),'c9c4b4',density=.6)
    kind = dict(wood=0,high='c8c2b0',density=.6,dirt=dirt_store)
    with r.place(0,0,z0): skin(r,WEST,IN,0,LOW,**kind)
    with r.place(IN,0,0,-90): skin(r,z0,WIDE,0,LOW,[(STORE[0],STORE[1],0,2.45)],**kind)
    with r.place(WEST,0,0,90): skin(r,-WIDE,-z0,0,LOW,**kind)
    with r.place(0,0,WIDE,180): skin(r,-IN,-WEST,0,LOW,[(.35,1.95,1.15,2.45)],**kind); window(r,.35,1.95,1.15,2.45,2,None,True)
    r.face('plaster',(IN,0,STORE[0]),(-IN,0,0),(0,2.45,0),CREAM); r.face('plaster',(0,0,STORE[1]),(IN,0,0),(0,2.45,0),CREAM); r.face('plaster',(IN,2.45,STORE[0]),(-IN,0,0),(0,0,STORE[1]-STORE[0]),CREAM)
    # 뜀틀
    with r.place(-2.75,0,14.75,90):
        y = 0
        for k in range(6):
            q = .80-.055*k; r.box('worn',0,y,0,1.10-.05*k,.155,q,'c39a5e' if k%2 else 'b98d52',.006,grain='x'); r.face('pic',(-.09,y+.02,q/2+.0008),(.18,0,0),(0,.115,0),uv=at[f'n{6-k}']); y += .160
        r.box('cloth',0,y,0,.84,.16,.46,'e2dccb',.05); r.solid(-.56,-.41,.56,.41)
    # 말아 세운 매트와 쌓은 매트
    with r.place(-2.75,0,16.75,0):
        r.box('metal',0,.10,0,1.30,.04,1.75,IRON,.004); [r.tube('leather',[(sx*.5-.02,.05,sz*.7),(sx*.5+.02,.05,sz*.7)],.05,'2a2c2c',12,caps=True) for sx in (-1,1) for sz in (-1,1)]
        for k in range(8):
            with r.place(.01*((k*7)%5-2),.14+k*.062,.012*((k*5)%7-3),.6*((k*3)%5-2)):
                r.box('cloth',0,0,0,1.20,.056,1.70,'dcd8c6' if k%3 else '6f93ab',.018); [r.box('cloth',s*.61,.012,j*.5,.03,.03,.14,'8a4038',.008) for s in (-1,1) for j in (-1,1)]
        r.solid(-.63,-.88,.63,.88)
    with r.place(-.62,0,17.72,0): cart(r,1,5)
    # 구석에 세운 기둥과 고깔
    for k in range(2): r.tube('metal',[(-1.72+.13*k,0,z0+.16),(-1.72+.13*k,2.45,z0+.08)],.038,'4e6c86' if k else 'c2c6c0',12,caps=True)
    r.solid(-1.80,z0,-1.50,z0+.22)
    for k in range(4): r.lathe('vinyl',-1.18,.004+k*.05,z0+.24,[(.17,0),(.17,.012),(.115,.016),(.022,.36),(.018,.36)],['c5562e','d2b23a'][k%2],18)
    r.solid(-1.35,z0+.07,-1.01,z0+.41)
    # 벽에 건 고리와 줄
    for k,t in enumerate(('c5562e','4f7f9c','d2b23a','4f8a62')):
        a = np.linspace(0,2*np.pi,25); r.tube('vinyl',np.stack([0*a+WEST+.05+.03*k,1.72-.02*k+.36*np.sin(a),15.75+.36*np.cos(a)],1),.011,t,6)
    hung(r)
    r.level = None


def things(r,at):
    """경기장에 나와 있는 것"""
    with r.place(LONG-1.35,0,1.02,0): piano(r)
    with r.place(2.1,0,1.0,0): chair_cart(r)
    with r.place(LONG-.60,0,WIDE-2.1,90): cart(r,0,3)
    for x in (12.6,14.6,16.6): table(r,x,WIDE-1.35,0)
    for k,(x,z,a) in enumerate(((12.1,-2.0,178),(12.75,-2.05,184),(14.2,-2.02,176),(15.0,-1.98,182),(16.4,-2.1,190),(17.05,-2.0,180))): folding(r,x,WIDE+z,a)
    # 식탁 위의 찻주전자와 종이컵
    r.lathe('steel',14.4,.708,WIDE-1.34,[(.001,0),(.115,0),(.125,.03),(.12,.13),(.07,.17),(.035,.18),(.030,.20),(.001,.205)],'b8b39a',22); a = np.linspace(0,np.pi,11); r.tube('steel',np.stack([14.4+.10*np.cos(a),.87+.10*np.sin(a),0*a+WIDE-1.34],1),.006,'b8b39a',7); r.tube('steel',[(14.51,.76,WIDE-1.34),(14.58,.80,WIDE-1.34),(14.62,.87,WIDE-1.34)],[.02,.015,.011],'b8b39a',9)
    for k,(x,z) in enumerate(((14.75,-1.28),(14.86,-1.36),(14.97,-1.27),(13.2,-1.42),(12.3,-1.30),(16.4,-1.38))): r.lathe('paper',x,.708,WIDE+z,[(.001,.004),(.026,.0),(.036,.075),(.038,.077),(.034,.074),(.025,.006)],'f0ede4',14)
    ball(r,7.15,0,12.1,'b5642f',.121)
    # 점수판과 심판대
    with r.place(LONG/2,0,1.05):
        for s in (-1,1): r.tube('metal',[(s*.42,0,-.22),(s*.42,.05,0),(s*.42,1.42,0)],.014,IRON,7); r.tube('metal',[(s*.42,.03,.24),(s*.42,.05,0)],.014,IRON,7)
        r.box('paint',0,.86,0,.92,.58,.03,'2f4a40',.005); r.face('pic',(-.42,.90,.0155),(.84,0,0),(0,.50,0),uv=at['flip']); r.solid(-.46,-.25,.46,.26)


def lamps(r):
    """높이 매단 등. 방공용 철망을 씌웠다."""
    out = []
    for x in (3.1,9.45,15.85,22.2):
        for z in (4.9,WIDE-4.9):
            y = 8.65; r.tube('metal',[(x,y+.40,z),(x,arch(z)-.02,z)],.012,IRON,6,density=.3)
            r.lathe('paint',x,y,z,[(.300,0),(.306,.004),(.25,.14),(.11,.27),(.085,.40),(.001,.41)],'c9cdc6',22); r.thin = True; r.lathe('paint',x,y,z,[(.085,.27),(.11,.262),(.245,.135),(.298,.002)],'f0eee4',22); r.thin = False
            r.lathe('tube0',x,y+.02,z,[(.001,0),(.15,.02),(.20,.08),(.12,.16),(.001,.18)],'ffffff',18)
            for k in range(6): a = np.pi*k/6; r.tube('metal',[(x+.30*np.cos(a),y-.004,z+.30*np.sin(a)),(x-.30*np.cos(a),y-.004,z-.30*np.sin(a))],.0035,IRON,4,density=.3)
            out.append(dict(kind=1,o=(x-.25,y-.02,z-.25),u=(.5,0,0),v=(0,0,.5),n=(0,-1,0),rgb=np.array((1.,.965,.88))*42.))
    for x,z,long in ((-1.85,9.6,True),(-1.85,12.3,True),(-1.85,15.9,True)):
        r.box('paint',x,LOW-.055,z,1.27,.055,.15,'dcdcd4',.006,'Y'); [r.tube('tube0',[(x-.60,LOW-.082,z+s*.045),(x+.60,LOW-.082,z+s*.045)],.0155,'ffffff',8,.4) for s in (-1,1)]
        out.append(dict(kind=1,o=(x-.6,LOW-.112,z-.065),u=(1.2,0,0),v=(0,0,.13),n=(0,-1,0),rgb=np.array((1.,.985,.93))*6.))
    return out


def daylight():
    out = [dict(kind=0,o=(a,SILL,-.2),u=(b-a,0,0),v=(0,HEAD-SILL,0),n=(0,0,1),rgb=(1,1,1)) for a,b in NORTHS]
    out += [dict(kind=0,o=(a,SILL,WIDE+.2),u=(b-a,0,0),v=(0,HEAD-SILL,0),n=(0,0,-1),rgb=(1,1,1)) for a,b in SOUTHS]
    out += [dict(kind=0,o=(-.2,SILL,a),u=(0,0,b-a),v=(0,HEAD-SILL,0),n=(1,0,0),rgb=(1,1,1)) for a,b in WESTS]
    pale = np.array((.50,.52,.53))
    out += [dict(kind=3,o=(a+.02,.12,WIDE+.148),u=(b-a-.04,0,0),v=(0,2.3,0),n=(0,0,-1),rgb=pale) for a,b in LOWS]
    out += [dict(kind=3,o=(LONG+.148,c+.02,a+.02),u=(0,0,b-a-.04),v=(0,d-c-.05,0),n=(-1,0,0),rgb=pale*.8) for a,b,c,d in EASTS]
    out.append(dict(kind=3,o=(GATE[0]+.05,PORCH+.06,FRONT-.098),u=(GATE[1]-GATE[0]-.1,0,0),v=(0,2.4,0),n=(0,0,1),rgb=pale)); out.append(dict(kind=3,o=(-1.94,1.16,WIDE+.148),u=(1.58,0,0),v=(0,1.26,0),n=(0,0,-1),rgb=pale))
    return out


def build(r,at):
    with r.old(.12): shell(r)
    roof(r); deck(r)
    with r.old(.26): ends(r,at); lobby(r,at); things(r,at)
    with r.old(.34): store(r,at)
    lights = lamps(r)+daylight()
    floors = [(WEST,FRONT-.2,IN,STEP,PORCH),(WEST,STEP,IN,WIDE,0),(IN,0,LONG,WIDE,0)]
    s = STORE[0]+(STORE[1]-STORE[0])/2
    walls = [(-3.7,FRONT-.3,IN,FRONT),(-3.7,FRONT-.3,WEST,WIDE+.2),(-3.7,WIDE,LONG+.2,WIDE+.2),(IN,-.2,LONG+.2,0),(LONG,-.2,LONG+.2,WIDE+.2),
             (IN,-.2,0,ENTRY[0]),(IN,ENTRY[1],0,STORE[0]),(IN,s,0,WIDE),(WEST,SPLIT,IN,SPLIT+.12)]
    num = lambda rows: [[round(float(v),3) for v in w] for w in rows]
    return lights,dict(kind='gym',probe=[[LONG*.5,1.7,WIDE*.5,EAVE]],top=EAVE,boxes=[[0,0,LONG,WIDE],[WEST,FRONT,IN,WIDE]],bulbs=[],
        rows=num([(NORTHS[0][0],4.085,3.64,6),(SOUTHS[0][0],4.014,3.56,6),(LOWS[0][0],2.75,2.05,9)]),glass=[SILL,HEAD,.10,2.45],hang=num([(3.1,6.367,4.9,8.65)])[0],
        floors=num(floors),walls=num(walls),switches=[],court=[LONG/2,WIDE/2,LONG/2-6.3],tube=[1.,.975,.90],safe=[1.,.10,.03],lamps='auto',closed=True)
