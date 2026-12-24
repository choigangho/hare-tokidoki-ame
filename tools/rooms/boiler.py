"""목욕탕 朝霧湯 뒤 보일러실(釜場). 나무를 때는 가마와 물탱크, 위 골목 문에서 내려오는 철계단.

B2381 남쪽 벽의 동쪽 끝에서 안으로 들인 자리가 원점이다. x 서쪽으로, z 벽에서 안쪽(욕실 쪽)으로, y 는 바닥에서 위로 잰다.
"""
import numpy as np
from science import DARK,PALE,STEEL,bump,away
from stairs import extinguisher

SUN = (0,1,0)
DENSITY = 52.                            # 장작과 관의 그림자가 또렷하게
W,D,H = 3.75,5.40,5.20
UP = 2.90                                # 위 골목 문턱의 높이
HATCH = (1.40,2.22)                      # 위 문
REAR = (1.95,2.77)                       # 아래 뒷문
BATH = (2.86,3.60)                       # 욕실 쪽 문
RUN = (2.92,3.70)                        # 철계단의 폭
LAND = 1.02
STEPS = 13
SOOT,LOW,IRON,RUST,BRICK = '8f8a80','6d6a63','3e3c39','54382c','5f3f34'
BOARD,POST = '8a745a','5e4c3b'          # 그을린 벽널과 기둥


FIRE = (1.04,3.92)                       # 아궁이 앞
LANE = [(3.3,4.35,2.1,3.5),(2.1,3.5,1.15,3.45),(2.36,.3,2.2,3.2),(2.2,3.2,1.2,1.2),(3.2,5.1,2.3,3.9)]   # 계단·뒷문·욕실에서 가마와 땔감으로


def dirt_wall(p):
    """가마 쪽과 천장 가까이는 그을음, 바닥 쪽은 튄 물과 흙, 땔감 뒤는 나무에 긁힌 자국."""
    x,y,z = p[...,0],p[...,1],p[...,2]; near = np.exp(-np.hypot(x-FIRE[0],z-4.6)/1.3); high = (y/H).clip(0,1)
    soot = near*(.34+.55*high)+.24*high**2; foot = np.exp(-y/.11); wood = bump(x,.3)*bump(z-2.2,.8)*bump(y-.5,.5); damp = bump(np.hypot(x-3.0,z-D),.9)*np.exp(-y/.5)
    shade = (1-.80*soot-.30*foot-.22*damp).clip(.12)[...,None]*(1-(.10*soot+.06*foot)[...,None]*np.array([0,.5,1.]))
    return shade,np.where(y<1.2,.20+.45*foot+.45*wood+.30*damp+.16*(.5+.5*np.sin((x+z)*2.3+y)),.18+.45*soot).clip(0,.85)


def dirt_ground(p):
    """시멘트 바닥. 불문 앞은 재와 숯가루, 벽 밑과 배수로는 젖은 때, 다닌 길은 맨들맨들하게 옅다."""
    x,z = p[...,0],p[...,2]; lane = np.max([bump(away(x,z,q),.30) for q in LANE],0); edge = np.minimum.reduce([x,W-x,z,D-z]).clip(0)
    ash = bump(np.hypot((x-FIRE[0])*.8,z-FIRE[1]+.15),.55); wet = bump(x-1.96,.20)*bump(z-2.4,1.5)+bump(np.hypot(x-2.9,z-5.0),.7)
    saw = (bump(np.hypot(x-3.2,(z-1.75)*.9),.42)+bump(x-1.22,.24)*bump(z-2.3,.75))*(.75+.25*np.sin(x*31+z*9)*np.sin(z*27)); saw = .62*saw.clip(0,1)[...,None]
    tone = (1+.12*lane-.42*bump(edge,.13)-.62*ash*(.7+.3*np.sin(x*17)*np.sin(z*13))-.38*wet.clip(0,1))[...,None]*np.ones(3)
    tone = tone*(1-.45*bump(np.hypot((x-FIRE[0])*.8,z-FIRE[1]),.75)[...,None]*np.array([.85,1.,1.1]))
    return tone*(1-saw)+saw*np.array([1.12,.90,.62]),(.45-.18*lane+.35*bump(edge,.25)+.35*ash+.2*wet).clip(0,.9)


def dirt_brick(p):
    """불문 위로 핥고 올라간 그을음"""
    x,y = p[...,0],p[...,1]; lick = bump(x-FIRE[0],.30+.16*(y-.9).clip(0))*((y-.80)/.45).clip(0,1); foot = np.exp(-y/.12)
    return (1-.72*lick-.35*foot).clip(.1)[...,None]*np.ones(3),.4+0*x


def wall(r,x0,x1,y1,holes=(),density=.8):
    """+z 를 보는 그을린 시멘트 벽. holes 는 (x0,x1,y0,y1)."""
    cut = sorted({x0,x1,*[v for h in holes for v in h[:2]]})
    for a,b in zip(cut,cut[1:]):
        y = 0.
        for lo,hi in [*sorted((h[2],h[3]) for h in holes if h[0]<(a+b)/2<h[1]),(y1,y1)]:
            for c,d,mat,tint in ((y,min(lo,1.2),'block',LOW),(max(y,1.2),lo,'siding',BOARD)):
                if d-c>1e-4: r.rough(mat,(a,c,0),(b-a,0,0),(0,d-c,0),tint,dirt_wall,.16,density,(a,c))
            if y<1.2<lo: r.box('wood',(a+b)/2,1.165,.018,b-a,.075,.040,POST,.004,'zxX')     # 블록 위에 얹은 토대
            y = max(y,hi)


def studs(r,wide,posts,gaps=(),low=1.24):
    """벽널을 받친 기둥과 가로대. gaps 는 문이 있어 가로대를 끊는 자리(x0,x1,y0,y1)."""
    for x in posts: r.box('wood',x,low,.024,.105,H-low,.052,POST,.005,'yzY',grain='y')
    for y in (2.36,3.52,4.68):
        cut = sorted([(a-.02,b+.02) for a,b,lo,hi in gaps if lo<y+.09 and hi>y]); at = 0.
        for a,b in [*cut,(wide,wide)]:
            if a-at>.1: r.box('wood',(at+a)/2,y,.016,a-at,.085,.036,'66533f',.004,'z')
            at = max(at,b)


def iron_door(r,m,y,w,h,tint='5f6f6c',side=1):
    """+z 를 보는 외짝 철문"""
    r.face('felt',(m-w/2-.1,y-.01,-.09),(w+.2,0,0),(0,h+.05,0),'15130f',density=.2); r.box('metal',m,y-.02,-.04,w+.12,.03,.12,IRON,.004)
    r.box('paint',m,y,-.05,w,h,.05,tint,.005,'yz')
    for q in (.18,h-.24): r.box('paint',m,y+q,-.018,w-.10,.05,.012,tint,.003,'z')
    r.box('metal',m+side*(w/2-.09),y+h*.5,-.01,.05,.16,.02,STEEL,.004); r.tube('metal',[(m+side*(w/2-.09),y+h*.5+.10,.0),(m+side*(w/2-.09),y+h*.5+.10,.05),(m+side*(w/2-.21),y+h*.5+.10,.05)],.010,'8f9692',8,caps=True)
    for s in (-1,1): r.box('metal',m+s*(w/2+.03),y,-.03,.06,h+.05,.09,IRON,.004,'yz')
    r.box('metal',m,y+h,-.03,w+.12,.06,.09,IRON,.004,'z')


def shell(r):
    r.rough('slab',(0,0,D),(W,0,0),(0,0,-D),'77736b',dirt_ground,.10,1.8); r.rough('siding',(0,H,0),(W,0,0),(0,0,D),'6f5d49',dirt_wall,.3,.6)
    wall(r,0,W,H,[(*HATCH,UP,UP+1.75),(*REAR,0,1.95)])
    with r.place(0,0,D,90): wall(r,0,D,H)
    with r.place(W,0,0,-90): wall(r,0,D,H,density=2.8)   # 철계단 그림자가 지는 벽은 촘촘하게
    with r.place(W,0,D,180): wall(r,0,W,H,[(W-BATH[1],W-BATH[0],0,1.92)])
    studs(r,W,(.985,2.95,W-.05),[(HATCH[0]-.06,HATCH[1]+.06,UP,UP+1.81)])
    with r.place(0,0,D,90): studs(r,D,[D-z for z in (.93,2.35,3.65,5.34)])
    with r.place(W,0,0,-90): studs(r,D,(.05,.96,1.87,2.78,3.69,5.1))
    with r.place(W,0,D,180): studs(r,W,[W-x for x in (.05,2.04,2.74,3.68)],[(W-1.9,W-.2,1.2,2.45),(W-2.36,W-2.2,2.0,2.2)])
    iron_door(r,sum(HATCH)/2,UP,HATCH[1]-HATCH[0],1.75); iron_door(r,sum(REAR)/2,0,REAR[1]-REAR[0],1.95,'6a5a4c',-1)
    # 욕실로 가는 나무문
    with r.place(W,0,D,180):
        m = W-sum(BATH)/2; w = BATH[1]-BATH[0]
        r.face('felt',(m-w/2-.1,-.01,-.09),(w+.2,0,0),(0,2.05,0),'15130f',density=.2); r.box('wood',m,-.012,-.04,w+.14,.022,.12,DARK,.004)
        for i in range(5): r.box('wood',m-w/2+w*(i+.5)/5,.01,-.03,w/5-.004,1.90,.03,'7d5f42',.003,'yz',grain='y')
        for y in (.30,1.45): r.box('wood',m,y,-.008,w-.04,.09,.02,'6d5238',.003,'z')
        for s in (-1,1): r.box('wood',m+s*(w/2+.035),0,-.02,.07,1.97,.08,DARK,.004,'yz',grain='y')
        r.box('wood',m,1.92,-.02,w+.14,.07,.08,DARK,.004,'z')
    # 천장 들보
    for z in (1.5,3.6): r.box('wood',W/2,H-.24,z,W,.24,.17,'4c4036',.008,'xXY')
    for k in range(8): r.box('wood',.24+k*.466,H-.075,D/2,.055,.075,D,'574637',.004,'zZY',grain='z',density=.6)     # 서까래
    # 배수로
    r.box('stone',1.96,-.001,2.4,.17,.004,2.7,'35352f',.001,'y'); [r.box('metal',1.96,.003,1.1+.11*k,.19,.008,.02,'565b58',.002,'y') for k in range(24)]


def stairway(r):
    z1 = LAND+3.05
    # 문 앞 참
    r.box('metal',(HATCH[0]-.25+W)/2,UP-.07,LAND/2,W-HATCH[0]+.25,.07,LAND,'59605e',.004,'Xz')
    for k in range(12): r.box('metal',(HATCH[0]-.25+W)/2,UP,.06+k*.083,W-HATCH[0]+.21,.006,.018,'6a716e',.002,'yX')
    rise = UP/STEPS; run = 3.05/(STEPS-1); out = []
    for k in range(1,STEPS):
        z = LAND+(k-1)*run; y = UP-k*rise; out.append((RUN[0],z,RUN[1],z+run+.02,round(y,3)))
        r.box('metal',sum(RUN)/2,y-.035,z+run/2,RUN[1]-RUN[0]-.05,.035,run+.02,'616866',.003); [r.box('metal',sum(RUN)/2,y,z+q,RUN[1]-RUN[0]-.09,.004,.014,'7a817e',.001,'y') for q in (.05,.13,.21)]
    for x in (RUN[0]+.01,RUN[1]-.01):
        a,b = np.array([x,UP-.10,LAND]),np.array([x,.0,z1+.12]); s = b-a; up = np.array([0,.20,0])
        for side in (-1,1):
            p = np.array([[a-up/2,b-up/2],[a+up/2,b+up/2]]); p = p if side<0 else p[:,::-1]; r.grid('metal',p+[side*.006,0,0],np.broadcast_to((side*1.,0,0),(2,2,3)),np.zeros((2,2,2)),'525957',3.)
        r.grid('metal',np.array([[a+up/2+[-.006,0,0],b+up/2+[-.006,0,0]],[a+up/2+[.006,0,0],b+up/2+[.006,0,0]]])[::-1],np.broadcast_to((0,1.,0),(2,2,3)),np.zeros((2,2,2)),'525957')
    x = RUN[0]+.01; left = HATCH[0]-.22
    path = [(left,UP+.88,LAND-.03),(x,UP+.88,LAND-.03),(x,.90,z1+.05)]
    r.tube('enamel',path[:2],.018,'8a6a3a',8,caps=True); r.tube('enamel',path[1:],.018,'8a6a3a',8,caps=True); r.tube('enamel',[(left,UP+.45,LAND-.03),(x,UP+.45,LAND-.03)],.012,'8a6a3a',7); r.tube('enamel',[(left,UP+.88,LAND-.03),(left,UP+.88,.03)],.018,'8a6a3a',8,caps=True); r.tube('enamel',[(left,UP+.45,LAND-.03),(left,UP+.45,.03)],.012,'8a6a3a',7)
    for q in (left,(left+x)/2,x): r.tube('enamel',[(q,UP,LAND-.03),(q,UP+.88,LAND-.03)],.016,'8a6a3a',7)
    for t in (.33,.66,.99): y = UP*(1-t); z = LAND+3.05*t; r.tube('enamel',[(x,y,z),(x,y+.88,z)],.016,'8a6a3a',7)
    r.tube('metal',[(left+.03,0,LAND-.06),(left+.03,UP-.07,LAND-.06)],.035,IRON,10); r.solid(left-.02,LAND-.11,left+.08,LAND-.01)
    return out


def furnace(r,at):
    """벽돌로 두른 가마. 앞은 남쪽(-z)을 본다."""
    x0,x1,z0 = .16,1.92,3.92; m = (x0+x1)/2
    r.box('brick',m,0,(z0+D)/2,x1-x0,1.52,D-z0,BRICK,0,'yZz'); r.box('slab',m,1.52,(z0+D)/2-.02,x1-x0+.08,.07,D-z0+.06,'7d786d',.010,'Z')
    # 둥근 몸통과 위 뚜껑
    drum(r,'iron',m,1.98,z0+.14,D-.02,.40,'565b58',.0,.35)
    for z in (z0+.24,z0+.75,z0+1.22): r.tube('iron',[(m,1.98,z-.030),(m,1.98,z+.030)],.409,'474c4a',36); rivets(r,m,1.98,z,.409,30,'5a5f5c',.010,'iron')
    for s in (-1,1): r.box('slab',m+s*.30,1.59,(z0+D)/2,.16,.16,D-z0-.3,'6f6a60',.01,'yZ')      # 몸통을 받친 턱
    # 몸통 앞의 둥근 뚜껑과 볼트, 물 높이를 보는 유리관
    with r.place(m,1.98,z0+.14,180):
        r.tube('metal',[(0,0,0),(0,0,.030)],.27,'474c4a',26,caps=True); r.tube('metal',[(0,0,.03),(0,0,.045)],.10,'3b3e3e',18,caps=True); [r.tube('metal',[(.235*np.cos(a),.235*np.sin(a),.028),(.235*np.cos(a),.235*np.sin(a),.044)],.014,'8f9692',6,caps=True) for a in np.arange(12)*np.pi/6]
        r.tube('steel',[(.335,-.17,.05),(.335,.19,.05)],.010,'b9c8c6',8); [r.box('steel',.335,q,.03,.035,.04,.07,'a08a55',.004) for q in (-.20,.19)]
    with r.place(m,0,z0,180):
        # 벽돌 앞면, 주철 앞판, 불문 둘레. 가운데 아궁이는 뚫려 있다.
        w,lo,hi,deep = .25,.58,.94,.44; half = (x1-x0)/2
        def around(mat,x,y0,y1,z,d,tint,**k):
            for a,b,c,e in ((-x,-w,y0,y1),(w,x,y0,y1),(-w,w,y0,lo),(-w,w,hi,y1)): r.box(mat,(a+b)/2,c,z,b-a,e-c,d,tint,0,'z',**k)
        for a,b,c,e in ((-half,-w,0,1.52),(w,half,0,1.52),(-w,w,0,lo),(-w,w,hi,1.52)): r.rough('brick',(a,c,0),(b-a,0,0),(0,e-c,0),BRICK,dirt_brick,.10,shift=(a,c))
        around('iron',.55,.10,1.32,.02,.05,IRON); around('iron',.31,.52,1.02,.055,.03,'2c2f2f')
        # 아궁이 속: 그을린 벽돌, 숯불, 반쯤 탄 장작, 안쪽에서 이는 불길
        r.face('brick',(-w,lo,.05),(0,0,-deep),(0,hi-lo,0),'4a3a32',density=1.5)
        r.face('brick',(w,lo,.05-deep),(0,0,deep),(0,hi-lo,0),'4a3a32',density=1.5); r.face('brick',(-w,hi,.05-deep),(2*w,0,0),(0,0,deep),'2c2624'); r.face('slab',(-w,lo,.05),(2*w,0,0),(0,0,-deep),'2a2624')
        r.face('fire',(-w,lo,.052-deep),(2*w,0,0),(0,hi-lo,0),'2c2422',uv=(0,0,2*w,hi-lo),density=1.5)
        s,t = np.meshgrid(np.linspace(-w,w,19),np.linspace(.015,-deep+.05,15)); q = np.stack([s,lo+.03+.045*np.sin(s*31+1)*np.sin(t*27)+.022*np.sin(s*67+t*41)+.05*((-t)/deep),t],-1); q[0,:,1] = lo
        n = np.cross(np.gradient(q,axis=1),np.gradient(q,axis=0)); n /= np.linalg.norm(n,axis=2,keepdims=True); r.grid('ember',q,n,q[...,[0,2]],'3a322e')
        for x,y,z,yaw,tilt,l in ((-.05,lo+.055,-.17,74,4,.42),(.06,lo+.075,-.12,112,-5,.38),(.02,lo+.125,-.20,88,2,.40)):
            with r.place(x,y,z,yaw,tilt): r.box('ember',0,0,0,.075,.065,l,'3a322e',.012,grain='z')
        for k in range(6): r.box('iron',-.21+k*.084,lo-.01,.018,.016,.055,.012,'1f2020',.003)      # 숯이 쏟아지지 않게 막은 살
        with r.place(.31,.0,.075,-68): r.box('iron',.29,.54,.0,.58,.46,.035,'3f4342',.010); r.box('brick',.29,.58,-.022,.48,.36,.02,'5a4438',.004,'Z'); r.tube('metal',[(.50,.70,.03),(.50,.70,.07),(.50,.84,.07),(.50,.84,.03)],.009,'8f9692',7)
        for y in (.60,.92): r.box('metal',.325,y,.07,.05,.08,.05,'2c2f2f',.006)
        r.box('iron',0,.16,.055,.56,.24,.03,'2c2f2f',.008,'z'); r.box('safe',0,.20,.0715,.44,.045,.002,'ff9a4a',.0005,'z')
        for k in range(10): r.box('iron',-.198+k*.044,.192,.074,.010,.062,.008,'1f2020',0)      # 재받이 앞의 살
        # 압력계와 온도계
        for x,y,name in ((-.42,1.40,'gauge0'),(.40,1.40,'gauge1')): r.tube('steel',[(x,y,.0),(x,y,.075)],.082,'a08a55',22,caps=True); r.disc('pic',(x,y,.0765),(0,0,1),.070,seg=22,uv=at[name])
        r.face('pic',(-.17,1.345,.046),(.34,0,0),(0,.155,0),uv=at['plate']); r.box('metal',0,1.335,.028,.36,.175,.034,IRON,.004,'z')
    # 모서리를 잡은 ㄱ자 쇠와 조임 막대
    for x,s in ((x0,1),(x1,-1)): r.box('iron',x+s*.032,0,z0-.006,.076,1.52,.012,'38393a',.002,'yYZ'); [r.tube('metal',[(x+s*.034,y,z0-.012),(x+s*.034,y,z0-.030)],.013,'77736a',6,caps=True) for y in (.18,.76,1.34)]
    r.box('iron',x1+.005,0,z0+.032,.012,1.52,.076,'38393a',.002,'yYx')
    r.solid(x0,z0-.02,x1,D); r.solid(.70,z0-.62,.95,z0)
    # 굴뚝과 재
    r.tube('metal',[(m,2.35,D-.55),(m,H-.55,D-.55),(m-.12,H-.30,D-.42),(m-.12,H-.30,D)],.15,'4a4f4d',18,caps=True)
    for y in (2.42,3.30,4.15): r.tube('iron',[(m,y,D-.55),(m,y+.05,D-.55)],.163,'5d6260',24)
    r.tube('metal',[(m+.15,2.86,D-.55),(m+.25,2.86,D-.55),(m+.25,2.80,D-.55)],.007,'8a8478',7,caps=True); r.tube('metal',[(m+.25,2.81,D-.55),(m+.26,1.95,D-.60)],.0025,'8a8478',5)      # 연기를 조절하는 손잡이와 당김줄
    heap(r,.60,z0-.23,.21,.060,'413f3c',3); rng = np.random.default_rng(5)
    for k in range(16): r.rock('rock',.62+rng.normal(0,.17),0,z0-.22+rng.normal(0,.09),rng.uniform(.010,.026),['23211f','3a3633','6f6a62'][k%3],k,.7,fine=1)


def heap(r,x,z,rad,h,tint,seed):
    """쏟아 놓은 재나 톱밥"""
    a,t = np.meshgrid(np.linspace(0,2*np.pi,25),np.linspace(1,0,8)); e = 1+.13*np.sin(a*3+seed)+.07*np.sin(a*7+seed*2)
    q = np.stack([x+rad*t*e*np.cos(a),h*(1-t**1.3)**1.2*(1+.12*np.sin(a*4+seed)*t),z+rad*.8*t*e*np.sin(a)],-1)[:,::-1]
    n = np.cross(np.gradient(q,axis=1),np.gradient(q,axis=0)); n *= np.sign(n[...,1:2]+1e-12); k = np.linalg.norm(n,axis=2,keepdims=True); n = np.where(k>1e-9,n/np.maximum(k,1e-9),[0,1.,0]); r.grid('rock',q,n,q[...,[0,2]],tint,density=1.5)


def drum(r,mat,x,y,z0,z1,rad,tint,dome=.0,wet=0.,seg=36):
    """z 를 따라 누운 통. 녹물이 옆구리를 타고 내려오고 배 밑에 맺힌다. dome 은 양 끝이 부푼 깊이."""
    a = np.linspace(0,2*np.pi,seg+1); z = np.linspace(z0,z1,25); d = np.stack([np.cos(a),np.sin(a),0*a],1)
    p = np.array([[x,y,q]+d*rad for q in z]); n = np.broadcast_to(d,p.shape)
    run = .5+.5*np.sin(z[:,None]*23+np.sin(z[:,None]*7)*2); low = ((.35-d[:,1])/1.35).clip(0,1)[None]; rust = (wet*(run**3*low**.7+.8*low**4)).clip(0,1)
    shade = 1-rust[...,None]*np.array([.25,.52,.66]); uv = np.stack(np.broadcast_arrays(z[:,None],a[None]*rad),-1)
    if np.cross(p[1,1]-p[1,0],p[2,0]-p[1,0])@n[1,0]<0: p,n,uv,shade,rust = p[:,::-1],n[:,::-1],uv[:,::-1],shade[:,::-1],rust[:,::-1]
    r.grid(mat,p,n,uv,tint,shade=shade,wear=(r.wear+.35*rust).clip(0,.95))
    for q,s in ((z0,-1),(z1,1)):
        with r.place(x,y,q,0 if s>0 else 180):
            t = np.linspace(1,0,7); b = np.linspace(0,2*np.pi,seg+1); g = np.array([np.stack([rad*k*np.cos(b),rad*k*np.sin(b),0*b+dome*(1-k*k)],1) for k in t]); m = np.array([np.stack([2*dome*k*np.cos(b),2*dome*k*np.sin(b),0*b+rad],1) for k in t]); m /= np.linalg.norm(m,axis=2,keepdims=True)
            r.grid(mat,g,m,g[...,:2],tint)


def rivets(r,x,y,z,rad,n,tint,size=.011,mat='enamel'):
    for a in np.arange(n)*2*np.pi/n+.05:
        d = np.array([np.cos(a),np.sin(a),0]); r.tube(mat,[np.array([x,y,z])+d*rad,np.array([x,y,z])+d*(rad+size*.55)],[size,size*.6],tint,6,caps=True,density=.5)


def flange(r,p,way,rad,tint='6e4733'):
    """관을 잇는 테와 볼트"""
    p,way = np.asarray(p,float),np.asarray(way,float); r.tube('iron',[p-way*.013,p+way*.013],rad*1.75,tint,18,caps=True)
    u = np.cross(way,[0,1.,0] if abs(way[1])<.9 else [1.,0,0]); v = np.cross(way,u)
    for a in np.arange(6)*np.pi/3: c = p+(u*np.cos(a)+v*np.sin(a))*rad*1.42; r.tube('metal',[c-way*.024,c+way*.024],.0075,'8a8478',6,caps=True,density=.5)


def tank(r):
    """벽 높이 매단 물탱크. 철판을 못으로 이어 붙였고 이음매마다 녹물이 흐른다."""
    x = .62; y = 2.86
    drum(r,'enamel',x,y,1.35,3.35,.46,'7d8a86',.07,.9)
    for z in (1.40,2.02,2.68,3.30):
        r.tube('enamel',[(x,y,z-.032),(x,y,z+.032)],.468,'6b7773',36); [rivets(r,x,y,z+q,.468,26,'7a8581') for q in (-.018,.018)]
    a = 2.45; [r.tube('enamel',[(x+.462*np.cos(a),y+.462*np.sin(a),z),(x+.468*np.cos(a),y+.468*np.sin(a),z)],.010,'7a8581',6,caps=True,density=.5) for z in np.arange(1.50,3.26,.085)]
    # 사람 구멍 뚜껑, 물 높이를 보는 유리관, 배 밑의 물 빼는 꼭지
    with r.place(x,y,1.272,180):
        r.tube('enamel',[(0,-.02,-.02),(0,-.02,.012)],.20,'5f6b67',26,caps=True); r.tube('iron',[(0,-.02,.012),(0,-.02,.045)],.030,'8c5a3e',12,caps=True); r.tube('metal',[(-.13,-.02,.036),(.13,-.02,.036)],.013,'8a8478',8,caps=True)
        for q in np.arange(14)*2*np.pi/14: r.tube('metal',[(.172*np.cos(q),-.02+.172*np.sin(q),.008),(.172*np.cos(q),-.02+.172*np.sin(q),.026)],.010,'8f9692',6,caps=True,density=.5)
        r.tube('steel',[(-.33,-.22,.05),(-.33,.24,.05)],.011,'b9c8c6',10)
        for q in (-.24,.24): r.tube('iron',[(-.33,q,-.02),(-.33,q,.05)],.013,'a08a55',8,caps=True); r.box('iron',-.33,q-.02,.05,.035,.04,.035,'a08a55',.004)
    r.tube('metal',[(x,y-.45,2.35),(x,y-.62,2.35),(x+.06,y-.66,2.35)],.018,'8c5a3e',9,caps=True); r.tube('gloss',[(x,y-.55,2.35),(x,y-.55,2.42)],.007,'a83a2e',7,caps=True)
    for z in (1.75,2.95):
        r.box('enamel',.60,y-.60,z,1.20,.09,.10,RUST,.006,'x'); r.tube('enamel',[(1.12,y-.56,z),(.05,y-1.35,z)],.028,RUST,10); r.box('enamel',.06,y-1.46,z,.02,.20,.13,RUST,.003,'x')
        for s in (-1,1): r.box('enamel',x+s*.36,y-.51,z,.08,.24,.09,RUST,.006)
        a = np.linspace(-.35,np.pi+.35,19); r.tube('iron',np.stack([x+.482*np.cos(a),y+.482*np.sin(a),0*a+z],1),.012,'5a4038',8)      # 통을 감아 맨 쇠띠


def pipes(r):
    def run(pts,rad=.032,tint='8c5a3e',lag=False): r.tube('metal' if not lag else 'cloth',pts,rad,tint,12)
    def elbow(p,rad): r.tube('metal',[(p[0],p[1]-.05,p[2]),(p[0],p[1]+.05,p[2])],rad*1.35,'6e4733',12,caps=True)
    # 보온재를 감은 굵은 관: 가마에서 탱크로, 탱크에서 욕실로
    for pts in ([(1.04,2.36,4.35),(1.04,3.62,4.35)],[(1.04,3.62,4.35),(1.04,3.62,2.35)],[(1.04,3.62,2.35),(.72,3.62,2.35)],[(.72,3.62,2.35),(.72,3.28,2.35)]): run(pts,.062,'cfc8b6',True)
    for pts in ([(1.42,2.10,4.7),(2.28,2.10,4.7)],[(2.28,2.10,4.7),(2.28,2.10,D)]): run(pts,.055,'cfc8b6',True)
    for p in ((1.04,3.62,4.35),(1.04,3.62,2.35),(.72,3.62,2.35),(2.28,2.10,4.7)): r.lathe('cloth',p[0],p[1]-.075,p[2],[(.001,0),(.055,.02),(.075,.075),(.055,.13),(.001,.15)],'c6bfac',14)
    for k in range(5): r.tube('metal',[(1.04,2.55+k*.22,4.35),(1.04,2.57+k*.22,4.35)],.0645,'a8a498',12); r.tube('metal',[(1.04,3.62,2.6+k*.35),(1.04,3.62,2.62+k*.35)],.0645,'a8a498',12)
    for p,way,q in (((1.04,2.40,4.35),(0,1.,0),.045),((1.04,3.62,3.95),(0,0,1.),.045),((.72,3.30,2.35),(0,1.,0),.045),((1.48,2.10,4.7),(1.,0,0),.042),((2.28,2.10,5.05),(0,0,1.),.042)): flange(r,p,way,q)
    # 큰 관의 잠금 바퀴
    r.tube('iron',[(1.86,2.02,4.7),(1.86,2.18,4.7)],.066,'5c4a3e',16,caps=True); r.tube('metal',[(1.86,2.18,4.7),(1.86,2.36,4.7)],.011,'8f9692',8); a = np.linspace(0,2*np.pi,25); r.tube('gloss',np.stack([1.86+.095*np.cos(a),0*a+2.35,4.7+.095*np.sin(a)],1),.010,'a83a2e',9)
    for d in (0,np.pi/3,2*np.pi/3): r.tube('gloss',[(1.86+.09*np.cos(d),2.35,4.7+.09*np.sin(d)),(1.86-.09*np.cos(d),2.35,4.7-.09*np.sin(d))],.006,'a83a2e',6)
    # 가는 구리관과 밸브
    for i,(z,t) in enumerate(((1.60,'6f4c38'),(1.75,'8d8f86'),(1.90,'6f4c38'))):
        x = .05+.0*i; run([(x+.02,.35,z),(x+.02,2.45,z)],.018,t); [r.tube('metal',[(x+.02,y,z),(x+.02,y+.045,z)],.025,t,8,caps=True) for y in (.42,1.13+.12*i,2.05)]     # 이음쇠
        r.tube('metal',[(x+.02,1.15+.12*i,z),(x+.10,1.15+.12*i,z)],.010,'8f9692',7); a = np.linspace(0,2*np.pi,17); r.tube('gloss',np.stack([0*a+x+.11,1.15+.12*i+.055*np.cos(a),z+.055*np.sin(a)],1),.008,['a83a2e','3d6d92','a83a2e'][i],7)
        for d in (0,np.pi/2): r.tube('gloss',[(x+.11,1.15+.12*i+.05*np.cos(d),z+.05*np.sin(d)),(x+.11,1.15+.12*i-.05*np.cos(d),z-.05*np.sin(d))],.005,['a83a2e','3d6d92','a83a2e'][i],6)
    run([(.07,.35,1.60),(.07,.35,1.90)],.018,'8d8f86')
    for y in (.6,2.0): r.box('metal',.03,y,1.75,.06,.03,.42,IRON,.003,'x')
    # 순환 펌프
    with r.place(2.42,0,4.98,12):
        r.box('slab',0,0,0,.42,.10,.60,'7a776f',.010,'y'); r.tube('paint',[(0,.30,-.24),(0,.30,.10)],.125,'3f6b78',20,caps=True); r.tube('paint',[(0,.30,.10),(0,.30,.26)],.165,'44575c',20,caps=True); r.tube('metal',[(0,.40,.18),(0,.78,.18)],.035,'6e4733',10); [r.box('metal',s*.10,.10,-.10,.05,.10,.26,IRON,.004,'yY') for s in (-1,1)]
        for k in range(7): r.tube('paint',[(0,.30,-.21+k*.045),(0,.30,-.20+k*.045)],.133,'37606c',18)
        r.solid(-.22,-.31,.22,.31)


def billet(r,l,rad,cut,rng,bark='5a4a3b',flesh='b08a5c',seg=0):
    """장작 하나. 원점이 가운데이고 z 를 따라 눕는다. cut 은 남긴 각(도): 360 이면 통나무, 180 은 반, 90 은 네 쪽."""
    whole = cut>=360; half = np.radians(cut)/2; seg = seg or (19 if whole else max(5,int(cut/18))); a = np.linspace(-half,half,seg)
    wob = 1+.055*np.sin(a*2+rng.uniform(0,6))+.035*np.sin(a*5+rng.uniform(0,6)); wob[-1] = wob[0] if whole else wob[-1]
    arc = np.stack([np.cos(a)*wob,np.sin(a)*wob],1)*rad; heart = np.zeros(2)
    mid = np.zeros(2) if whole else np.array([rad*(.62 if cut<120 else .42),0]); arc = arc-mid; heart = heart-mid
    t = np.linspace(-1,1,5); bend = rng.normal(0,.007,(5,2)); size = 1+rng.normal(0,.025,5); size[0] *= 1.04
    ring = lambda q: np.array([np.c_[q*size[i]+bend[i],np.full(len(q),t[i]*l/2)] for i in range(5)])
    def skin(mat,q,tint,u,shade=1.,wear=None):
        p = ring(q); n = np.cross(np.gradient(p,axis=1),np.gradient(p,axis=0)); n /= np.maximum(np.linalg.norm(n,axis=2,keepdims=True),1e-9)
        out = p[2].mean(0)-np.r_[(heart*.5+arc.mean(0)*.5),0]
        if whole: n = np.sign((n*(p*[1,1,0])).sum(-1,keepdims=True))*n; flip = np.cross(p[2,1]-p[2,0],p[3,0]-p[2,0])@(p[2,0]*[1,1,0])<0
        else: flip = np.cross(p[2,1]-p[2,0],p[3,0]-p[2,0])@out<0; n *= np.sign((n*out).sum(-1,keepdims=True)+1e-9)
        uv = np.stack(np.broadcast_arrays((t*l/2)[:,None]+rng.uniform(0,5),u[None]),-1)
        if flip: p,n,uv = p[:,::-1],n[:,::-1],uv[:,::-1]
        r.grid(mat,p,n,uv,tint,density=.6,shade=shade,wear=wear)
    seed = rng.uniform(0,3); skin('bark',arc,bark,a*rad+seed)
    if not whole:
        for e in (0,-1): skin('wood',np.linspace(heart,arc[e],3),flesh,np.linspace(0,rad,3)+seed)
    for k,s in ((0,-1.),(4,1.)):
        rim = arc if whole else np.r_[[heart],arc,[heart]]; q = np.c_[rim*size[k]+bend[k],np.full(len(rim),s*l/2)]; c = np.r_[(np.zeros(2) if whole else (rim.mean(0)))+bend[k],s*l/2]
        p = np.array([np.broadcast_to(c,q.shape),q]); uv = np.array([np.broadcast_to(c[:2],rim.shape),q[:,:2]])-heart-bend[k]
        if np.cross(p[1,2]-p[1,1],p[0,1]-p[1,1])[2]*s>0: p,uv = p[::-1],uv[::-1]
        else: p,uv = p[::-1,::-1],uv[::-1,::-1]
        r.grid('cut',p,np.broadcast_to((0,0,s),p.shape),uv,flesh,density=.8)


BARKS = ['55493d','625850','453b33','66574a','504840']
FLESH = ['a3835c','8c7050','a8906c','7b654c','96805f','6e604e','857868']


def fuel(r):
    """쪼갠 장작. 동쪽 벽에 마구리가 보이게 쌓고, 뒷줄 위에는 해체한 집에서 나온 기둥을 얹었다."""
    rng = np.random.default_rng(11); pick = lambda t: t[int(rng.integers(len(t)))]
    y = .07; z0,z1 = 1.60,2.78; row = 0
    while y<.98:
        z = z0+.055+(.058 if row%2 else 0.); high = .112 if row<7 else .104
        while z<z1-.045:
            kind = rng.choice([360,180,120,90],p=[.26,.30,.22,.22]); rad = {360:.054,180:.070,120:.078,90:.090}[int(kind)]*rng.uniform(.90,1.10)
            if row<8 or rng.random()<.62:
                l = rng.uniform(.43,.50)
                with r.place(.985-l/2+rng.normal(0,.014),y+rng.normal(0,.004),z+rng.normal(0,.004),90+rng.normal(0,1.6),0,rng.uniform(0,360)): billet(r,l,rad,int(kind),rng,pick(BARKS),pick(FLESH))
            z += .117
        if row>=6:                               # 위에서 보이는 줄만 뒷줄을 채운다
            for z in np.arange(z0+.06,z1-.05,.118):
                with r.place(.27+rng.normal(0,.015),y,z,90+rng.normal(0,2),0,rng.uniform(0,360)): billet(r,rng.uniform(.42,.49),rng.uniform(.054,.066),int(rng.choice([360,180,120])),rng,pick(BARKS),pick(FLESH))
        y += high*.90; row += 1
    r.face('felt',(.53,.0,z1),(0,0,z0-z1),(0,.80,0),'16120e',density=.3)
    for x in (.12,.90): r.box('wood',x,0,(z0+z1)/2,.09,.045,z1-z0+.10,'5d4634',.004,'y',grain='z')
    for x in (.14,1.0):
        for z in (z0-.045,z1+.045): r.tube('enamel',[(x,0,z),(x,1.16,z)],.022,RUST,10,caps=True)
    tones = ['8a6a48','a5825a','6f5239','937556']      # 장붓구멍이 남은 헌 기둥
    for k,(x,h) in enumerate(((.13,1.04),(.25,1.045),(.19,1.135))):
        l = 1.22-.09*k
        with r.place(x,h,2.17+.03*k,rng.normal(0,1.5)):
            r.box('wood',0,0,0,.105,.090,l,tones[k],.006,grain='z'); r.decal = True
            for s in (-1,1): r.face('cut',(-s*.049,.002,s*(l/2+.0008)),(s*.098,0,0),(0,.086,0),FLESH[k],uv=(.01,.06,.108,.146))
            q = (-.31,.22,.05)[k]; r.face('felt',(-.018,.0908,q+.05),(.036,0,0),(0,0,-.10),'1d1712'); r.face('felt',(.0533,.028,q+.18),(0,0,-.07),(0,.036,0),'1d1712'); r.decal = False
    r.solid(0,1.50,1.04,2.86)
    # 불문 앞에 내려놓은 것
    for x,h,z,yaw,cut in ((1.34,.052,3.22,20,120),(1.20,.050,3.36,72,180),(1.47,.055,3.40,-28,90),(1.32,.140,3.30,104,120)):
        with r.place(x,h,z,yaw,rng.normal(0,1),rng.uniform(0,360)): billet(r,rng.uniform(.40,.46),.066,cut,rng,pick(BARKS),pick(FLESH))
    # 떨어진 껍질과 톱밥
    for k in range(130):
        x,z = (1.12+abs(rng.normal(0,.22)),rng.uniform(1.6,3.3)) if k<84 else (3.28+rng.normal(0,.24),1.75+rng.normal(0,.25))
        if x>W-.05: continue
        with r.place(x,.001,z,rng.uniform(0,180),rng.normal(0,5)): r.box('bark' if k%3 else 'wood',0,0,0,rng.uniform(.006,.030),rng.uniform(.003,.008),rng.uniform(.012,.085),pick(BARKS) if k%3 else pick(FLESH),.0,'y',grain='z',density=.6)


TUB = [(.134,0),(.143,.002),(.1445,.008),(.143,.014),(.1375,.017),(.1275,.098),(.1245,.104),(.118,.104),(.1145,.099),(.112,.090),(.001,.088)]   # 엎어 둔 목욕통


def boot(r):
    """발끝이 +z 를 보는 고무장화 한 짝"""
    cut = np.array([(-.078,.004,.02),(-.076,.026,.058),(-.066,.036,.085),(-.03,.041,.100),(.02,.042,.098),(.07,.045,.080),(.12,.047,.066),(.160,.042,.054),(.185,.030,.040),(.198,.014,.024),(.201,.002,.010)])
    a = np.linspace(0,np.pi,13); q = np.array([[(w*np.sign(np.cos(t))*abs(np.cos(t))**.75,.012+h*np.sin(t)**.7,z) for t in a] for z,w,h in cut])
    n = np.cross(np.gradient(q,axis=1),np.gradient(q,axis=0)); n /= np.maximum(np.linalg.norm(n,axis=2,keepdims=True),1e-9); n *= np.sign((n*(q-[0,.03,.05])).sum(-1,keepdims=True)); 
    if (np.cross(q[4,7]-q[4,6],q[5,6]-q[4,6])*n[4,6]).sum()<0: q,n = q[:,::-1],n[:,::-1]
    r.grid('vinyl',q,n,q[...,[0,2]],'2b302f',density=.8)
    z = cut[:,0]*1.03+.0; w = cut[:,1]+.004; ring = np.r_[np.stack([w,0*w,z],1),np.stack([-w,0*w,z],1)[::-1]]; ring = np.r_[ring,ring[:1]][::-1]; out = ring*[1,0,.35]; out /= np.linalg.norm(out,axis=1,keepdims=True)
    r.grid('card',np.stack([ring,ring+[0,.022,0]]),np.stack([out,out]),np.zeros((2,len(ring),2)),'6e5a3c',density=.5)
    r.lathe('vinyl',0,0,-.030,[(.043,.075),(.043,.12),(.047,.20),(.053,.30),(.0545,.318),(.057,.320),(.057,.334),(.053,.336),(.050,.330),(.046,.20),(.040,.11),(.001,.10)],'2b302f',20)


def things(r,at):
    # 일하는 사람 자리: 나무 상자 의자, 방석, 라디오, 물주전자
    with r.place(2.32,0,3.02,14):
        r.box('wood',0,0,0,.44,.36,.34,'9c7a50',.005,'y'); r.box('cloth',0,.36,0,.42,.05,.34,'6b7a4e',.022); r.solid(-.23,-.18,.23,.18)
    with r.place(W-.02,0,4.62,-90):
        r.box('wood',0,1.36,.11,.78,.024,.22,'8f7049',.004); [r.box('metal',s*.30,1.20,.08,.02,.17,.15,IRON,.003) for s in (-1,1)]
        r.box('gloss',-.17,1.384,.11,.27,.16,.085,'8a3f35',.012); r.face('pic',(-.295,1.394,.1531),(.25,0,0),(0,.139,0),uv=at['radio']); r.tube('steel',[(-.28,1.54,.10),(-.34,1.80,.07)],.003,'c2c6c0',5,caps=True)
        r.lathe('steel',.14,1.384,.11,[(.001,0),(.060,0),(.064,.02),(.050,.09),(.026,.11),(.001,.118)],'a9aca8',18); r.lathe('gloss',.29,1.384,.12,[(.001,.004),(.026,0),(.034,.075),(.031,.075),(.024,.008)],'6f8a94',14)
    with r.place(W-.004,0,4.40,-90): r.face('pic',(-.05,1.78,0),(.32,0,0),(0,.448,0),uv=at['calendar'])
    with r.place(1.05,0,.004): r.face('pic',(-.55,1.42,0),(.42,0,0),(0,.56,0),uv=at['rules']); r.face('pic',(-.98,1.62,0),(.34,0,0),(0,.13,0),uv=at['fire2'])
    # 바가지와 통을 씻어 엎어 둔 선반
    with r.place(.0,0,.55,90):
        for y in (.10,.62): r.box('wood',0,y,.22,.94,.026,.40,'8f7049',.004,density=.8)
        for s in (-1,1): [r.box('wood',s*.45,0,z,.04,1.10,.04,'7a5e3e',.003,'y',grain='y') for z in (.05,.39)]
        for j,y in enumerate((.126,.646)):
            for k in range(3):
                for n in range(3 if (j+k)%2 else 4): r.lathe('vinyl',-.30+k*.30+.004*np.sin(n*2.3+k),y+n*.034,.22+.005*np.cos(n*3.1+k*2),TUB,[('d8b23c','d2aa36','dcb949'),('d9c9a0','d3c194','ddd0ac')][1-j][(n+k)%3],30)
        r.solid(-.48,0,.48,.43)
    # 빨랫줄의 수건
    r.tube('cloth',[(.30,2.02,.98),(1.10,1.985,1.02)],.004,'cfc8b6',5)
    for k,(x,t) in enumerate(((.46,'e8e4d8'),(.72,'a9c2cc'),(.95,'e8e4d8'))):
        a = np.linspace(-1,1,9); y = np.linspace(-.50,0,7); p = np.array([[[x+q*.105,2.0+b,1.0+.014*np.sin(q*5+k)*(1-b*1.2)] for q in a] for b in y]); r.thin = True; r.grid('cloth2',p,np.broadcast_to((0,0,1.),p.shape),p[...,:2],t); r.thin = False
    # 삽과 부지깽이, 양동이, 소화기
    r.tube('wood',[(1.98,.28,D-.10),(2.02,1.32,D-.03)],.017,'a5825a',9,caps=True); r.box('metal',1.975,.02,D-.12,.24,.30,.02,'6d716e',.006)
    r.tube('metal',[(2.12,.0,D-.13),(2.10,1.10,D-.03)],.008,IRON,7,caps=True)
    r.lathe('steel',1.13,0,.32,[(.10,0),(.128,.25),(.136,.255),(.122,.245),(.096,.01),(.001,.01)],'8f9692',20); r.solid(.98,.17,1.28,.47)
    with r.place(REAR[1]+.32,0,.14): extinguisher(r,at)
    # 뒷문 옆에 벗어 둔 장화
    for k,s in enumerate((-.07,.07)):
        with r.place(1.62+s,0,.20+.03*k,-9+21*k): boot(r)
    r.solid(1.50,0,1.76,.38)


def chopping(r):
    """계단 밑의 장작 패는 그루터기와 도끼, 불쏘시개로 묶어 둔 신문지"""
    x,z = 3.28,1.62
    rng = np.random.default_rng(8)
    with r.place(x,.19,z,0,90): billet(r,.38,.195,360,rng,'5a4d40','96805f',29)
    with r.place(x+.02,.372,z-.02,35,-34):
        r.box('iron',0,.0,.035,.020,.055,.13,'4c5150',.006); r.box('steel',0,.004,-.036,.010,.075,.03,'9aa3a2',.004); r.tube('wood',[(0,.03,.07),(0,.05,.25),(0,.045,.50)],[.014,.015,.018],'b08a5a',10,caps=True)
    for k in range(16):
        with r.place(x+rng.uniform(-.46,.34),.002,z+rng.uniform(-.42,.46),rng.uniform(0,180)): r.box('wood',0,0,0,.022,.010,rng.uniform(.05,.11),'c09a6a',.002,grain='z')
    with r.place(3.36,0,2.38,82):
        for k in range(14): r.box('paper',.004*np.sin(k*2.1),k*.017,.004*np.cos(k*3.3),.40,.0155,.28,['c9c3b2','bdb6a2','d0cab9'][k%3],0,'y' if k else '')
        r.box('cloth',0,-.001,0,.012,.242,.284,'8a7a5a',.001); r.box('cloth',0,-.001,0,.404,.242,.012,'8a7a5a',.001)
    # 상자 의자에 벗어 둔 목장갑
    for k in range(2):
        with r.place(2.27+.07*k,.412+.012*k,2.98+.03*k,40+35*k):
            r.box('cloth',0,0,0,.085,.014,.10,'d6d1c2',.006); [r.box('cloth',-.031+.0207*f,.001,.078+.006*(f%3),.017,.013,.07,'d6d1c2',.006) for f in range(4)]; r.box('cloth',0,.0,-.068,.075,.015,.04,'c9a23c',.005)


def lamps(r):
    out = []
    for x,y,z in ((2.05,2.62,2.55),(2.75,4.72,.50)):
        r.tube('leather',[(x,H,z),(x,y+.13,z)],.004,'1c1c1b',5); r.lathe('leather',x,y+.055,z,[(.017,0),(.019,.05),(.010,.075),(.001,.078)],'25211d',12)
        r.lathe('paint',x,y-.005,z,[(.150,0),(.145,.012),(.050,.085),(.022,.10)],'56655f',22); r.thin = True; r.lathe('paint',x,y-.005,z,[(.022,.092),(.048,.078),(.142,.010),(.148,.0)],'dcd8cc',22); r.thin = False
        r.lathe('tube0',x,y-.03,z,[(.001,0),(.024,.012),(.030,.035),(.018,.07),(.012,.088)],'ffffff',12)
        out.append(dict(kind=1,o=(x-.05,y-.036,z-.05),u=(.1,0,0),v=(0,0,.1),n=(0,-1,0),rgb=np.array((1.,.72,.40))*460.))
        # 갓 위 구멍과 벽에서 되비친 빛. 구석과 천장의 물건이 까맣게 묻히지 않는다
        out.append(dict(kind=1,o=(x-.05,y+.16,z+.05),u=(.1,0,0),v=(0,0,-.1),n=(0,1,0),rgb=np.array((1.,.74,.46))*170.))
    # 불문에서 새는 불빛
    out.append(dict(kind=2,o=(.79,.60,3.835),u=(.5,0,0),v=(0,.34,0),n=(0,0,-1),rgb=np.array((1.,.45,.14))*5.5))
    return out


def workings(r):
    """일하는 티: 가마 위 주전자, 재 양동이, 솔과 호스, 두꺼비집과 전선"""
    # 김이 오르는 주전자
    with r.place(1.62,1.59,4.16,-38):
        r.lathe('steel',0,0,0,[(.001,0),(.088,.002),(.104,.022),(.108,.055),(.094,.105),(.060,.130),(.056,.134),(.054,.142),(.024,.152),(.001,.154)],'a7a496',26); r.lathe('leather',0,.152,0,[(.010,0),(.015,.012),(.010,.022),(.001,.024)],'25211d',12)
        r.tube('steel',[(.085,.060,0),(.135,.085,0),(.158,.125,0)],[.024,.016,.012],'a7a496',12); a = np.linspace(0,np.pi,13); r.tube('metal',np.stack([.078*np.cos(a),.112+.105*np.sin(a),0*a],1),.005,'77736a',7)
    # 재 양동이와 부삽
    r.lathe('iron',2.16,0,3.98,[(.105,0),(.112,.012),(.140,.27),(.147,.275),(.147,.285),(.136,.285),(.108,.03),(.001,.028)],'6d6f6b',26);
    with r.place(0,.205,0): heap(r,2.16,3.98,.122,.050,'4c4a46',4)
    a = np.linspace(0,np.pi,13); r.tube('metal',np.stack([2.16+.145*np.cos(a),.275-.05*np.sin(a),3.98-.135*np.sin(a)],1),.004,'8a8478',6); r.solid(2.01,3.84,2.31,4.12)
    # 고리에 감아 건 고무호스와 통 닦는 솔
    with r.place(0,0,1.18,90):
        t = np.linspace(0,2*np.pi*4,97); r.tube('vinyl',np.stack([.02+(.150+.006*np.sin(t*.7))*np.cos(t),1.62+(.17+.006*np.cos(t*.45))*np.sin(t),.055+.018*(t/6.2832)*.6+.006*np.sin(t*1.3)],1),.0105,'4f6a58',9,density=.7); r.tube('vinyl',[(.17,1.62,.075),(.185,1.40,.06),(.17,1.22,.05),(.19,1.12,.06)],.0105,'4f6a58',9,caps=True); r.tube('metal',[(.02,1.795,.0),(.02,1.79,.115),(.02,1.83,.125)],.007,'77736a',8,caps=True)
    # 두꺼비집과 벽을 타는 전선
    with r.place(W-.0,0,2.32,-90):
        r.box('wood',0,1.62,.03,.30,.40,.03,'6d5a44',.004,'z'); r.box('enamel',0,1.68,.075,.20,.27,.065,'6f7672',.008,'z'); r.box('leather',0,1.76,.112,.055,.075,.014,'25211d',.003); r.tube('gloss',[(0,1.80,.118),(0,1.835,.150)],.007,'a83a2e',8,caps=True)
        r.tube('metal',[(-.05,1.95,.06),(-.05,3.45,.06)],.010,'77736a',8); r.tube('metal',[(.05,1.95,.06),(.05,H-.18,.06)],.010,'77736a',8); r.tube('metal',[(-.05,1.68,.06),(-.05,1.30,.06)],.010,'77736a',8)
        for y in (2.2,2.7,3.2): r.box('metal',0,y,.050,.15,.016,.014,'5d6260',.002)
    for x,z,b in ((2.05,2.55,2.32),(2.75,.50,2.32)): r.tube('leather',[(W-.06,H-.10,b),(W-.06,H-.10,z),(x,H-.10,z)],.005,'1c1c1b',6,density=.5)


def build(r,at):
    r.level = (-.5,1.9)
    with r.old(.42): shell(r); treads = stairway(r)
    with r.old(.55): furnace(r,at); tank(r)
    with r.old(.40): pipes(r); fuel(r); things(r,at); chopping(r); workings(r)
    lights = lamps(r)
    left = HATCH[0]-.25; z1 = LAND+3.05
    floors = [(0,0,W,D,0),(left,0,W,LAND,UP),*treads]
    walls = [(-.1,-.1,W+.1,0),(-.1,-.1,0,D+.1),(W,-.1,W+.1,D+.1),(-.1,D,W+.1,D+.1),
             (left-.02,LAND-.05,RUN[0]+.02,LAND,UP-.5,H),(left-.05,0,left,LAND,UP-.5,H),(RUN[0]-.02,LAND,RUN[0]+.02,z1-.05,.35,H),(RUN[0],LAND+.1,W,LAND+2.6,-1.,.4)]
    num = lambda rows: [[round(float(v),3) for v in w] for w in rows]
    return lights,dict(kind='shop',probe=[[W*.5,1.5,D*.5,H]],flame=True,top=H,boxes=[[0,0,W,D],[0,999,0,999]],bulbs=[[2.05,2.60,2.55],[2.75,4.69,.50]],floors=num(floors),walls=num(walls),switches=[],tube=[1.,1.,1.],safe=[1.,.46,.15],lamps='on',closed=True,steam=[[1.744,1.715,4.257]])
