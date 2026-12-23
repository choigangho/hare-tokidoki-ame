"""목욕탕 朝霧湯 뒤 보일러실(釜場). 나무를 때는 가마와 물탱크, 위 골목 문에서 내려오는 철계단.

B2381 남쪽 벽의 동쪽 끝에서 안으로 들인 자리가 원점이다. x 서쪽으로, z 벽에서 안쪽(욕실 쪽)으로, y 는 바닥에서 위로 잰다.
"""
import numpy as np
from science import DARK,PALE,STEEL
from stairs import extinguisher

SUN = (0,1,0)
W,D,H = 3.75,5.40,5.20
UP = 2.90                                # 위 골목 문턱의 높이
HATCH = (1.40,2.22)                      # 위 문
REAR = (1.95,2.77)                       # 아래 뒷문
BATH = (2.86,3.60)                       # 욕실 쪽 문
RUN = (2.92,3.70)                        # 철계단의 폭
LAND = 1.02
STEPS = 13
SOOT,LOW,IRON,RUST,BRICK = '8f8a80','6d6a63','3b3e3e','7a4a34','6b4335'


def wall(r,x0,x1,y1,holes=(),density=.8):
    """+z 를 보는 그을린 시멘트 벽. holes 는 (x0,x1,y0,y1)."""
    cut = sorted({x0,x1,*[v for h in holes for v in h[:2]]})
    for a,b in zip(cut,cut[1:]):
        y = 0.
        for lo,hi in [*sorted((h[2],h[3]) for h in holes if h[0]<(a+b)/2<h[1]),(y1,y1)]:
            for c,d,mat,tint in ((y,min(lo,1.2),'paint',LOW),(max(y,1.2),lo,'plaster',SOOT)):
                if d-c>1e-4: r.face(mat,(a,c,0),(b-a,0,0),(0,d-c,0),tint,shift=(a,c),density=density)
            y = max(y,hi)


def iron_door(r,m,y,w,h,tint='5f6f6c',side=1):
    """+z 를 보는 외짝 철문"""
    r.face('felt',(m-w/2-.1,y-.01,-.09),(w+.2,0,0),(0,h+.05,0),'15130f',density=.2); r.box('metal',m,y-.02,-.04,w+.12,.03,.12,IRON,.004)
    r.box('paint',m,y,-.05,w,h,.05,tint,.005,'yz')
    for q in (.18,h-.24): r.box('paint',m,y+q,-.018,w-.10,.05,.012,tint,.003,'z')
    r.box('metal',m+side*(w/2-.09),y+h*.5,-.01,.05,.16,.02,STEEL,.004); r.tube('metal',[(m+side*(w/2-.09),y+h*.5+.10,.0),(m+side*(w/2-.09),y+h*.5+.10,.05),(m+side*(w/2-.21),y+h*.5+.10,.05)],.010,'8f9692',8,caps=True)
    for s in (-1,1): r.box('metal',m+s*(w/2+.03),y,-.03,.06,h+.05,.09,IRON,.004,'yz')
    r.box('metal',m,y+h,-.03,w+.12,.06,.09,IRON,.004,'z')


def shell(r):
    r.face('slab',(0,0,D),(W,0,0),(0,0,-D),'6f6c65',density=1.8); r.face('plaster',(0,H,0),(W,0,0),(0,0,D),'77736a',density=.6)
    wall(r,0,W,H,[(*HATCH,UP,UP+1.75),(*REAR,0,1.95)])
    with r.place(0,0,D,90): wall(r,0,D,H)
    with r.place(W,0,0,-90): wall(r,0,D,H,density=2.8)   # 철계단 그림자가 지는 벽은 촘촘하게
    with r.place(W,0,D,180): wall(r,0,W,H,[(W-BATH[1],W-BATH[0],0,1.92)])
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
    r.tube('metal',path[:2],.018,'8a6a3a',8,caps=True); r.tube('metal',path[1:],.018,'8a6a3a',8,caps=True); r.tube('metal',[(left,UP+.45,LAND-.03),(x,UP+.45,LAND-.03)],.012,'8a6a3a',7); r.tube('metal',[(left,UP+.88,LAND-.03),(left,UP+.88,.03)],.018,'8a6a3a',8,caps=True); r.tube('metal',[(left,UP+.45,LAND-.03),(left,UP+.45,.03)],.012,'8a6a3a',7)
    for q in (left,(left+x)/2,x): r.tube('metal',[(q,UP,LAND-.03),(q,UP+.88,LAND-.03)],.016,'8a6a3a',7)
    for t in (.33,.66,.99): y = UP*(1-t); z = LAND+3.05*t; r.tube('metal',[(x,y,z),(x,y+.88,z)],.016,'8a6a3a',7)
    r.tube('metal',[(left+.03,0,LAND-.06),(left+.03,UP-.07,LAND-.06)],.035,IRON,10); r.solid(left-.02,LAND-.11,left+.08,LAND-.01)
    return out


def furnace(r,at):
    """벽돌로 두른 가마. 앞은 남쪽(-z)을 본다."""
    x0,x1,z0 = .16,1.92,3.92; m = (x0+x1)/2
    r.box('brick',m,0,(z0+D)/2,x1-x0,1.52,D-z0,BRICK,.012,'yZ'); r.box('slab',m,1.52,(z0+D)/2-.02,x1-x0+.08,.07,D-z0+.06,'7d786d',.010,'Z')
    # 둥근 몸통과 위 뚜껑
    r.tube('metal',[(m,1.98,z0+.14),(m,1.98,D-.02)],.40,'565b58',28,caps=True)
    for z in (z0+.24,z0+.75,z0+1.22): r.tube('metal',[(m,1.98,z-.025),(m,1.98,z+.025)],.412,'474c4a',28)
    # 몸통 앞의 둥근 뚜껑과 볼트, 물 높이를 보는 유리관
    with r.place(m,1.98,z0+.14,180):
        r.tube('metal',[(0,0,0),(0,0,.030)],.27,'474c4a',26,caps=True); r.tube('metal',[(0,0,.03),(0,0,.045)],.10,'3b3e3e',18,caps=True); [r.tube('metal',[(.235*np.cos(a),.235*np.sin(a),.028),(.235*np.cos(a),.235*np.sin(a),.044)],.014,'8f9692',6,caps=True) for a in np.arange(12)*np.pi/6]
        r.tube('steel',[(.335,-.17,.05),(.335,.19,.05)],.010,'b9c8c6',8); [r.box('steel',.335,q,.03,.035,.04,.07,'a08a55',.004) for q in (-.20,.19)]
    with r.place(m,0,z0,180):
        # 주철 앞판과 불문
        r.box('metal',0,.10,.02,1.10,1.22,.05,IRON,.010,'z')
        r.box('metal',0,.52,.055,.62,.50,.03,'2c2f2f',.008,'z')
        # 불문은 반쯤 열려 안쪽 불이 보인다.
        r.box('safe',0,.58,.0715,.50,.36,.002,'ff9a4a',.0005,'z')
        for k in range(5): r.box('metal',-.20+k*.10,.58,.076,.016,.36,.010,'1f2020',.002)
        with r.place(.31,.0,.075,-68): r.box('metal',.29,.54,.0,.58,.46,.035,'3f4342',.010); r.tube('metal',[(.50,.70,.03),(.50,.70,.07),(.50,.84,.07),(.50,.84,.03)],.009,'8f9692',7)
        for y in (.60,.92): r.box('metal',.325,y,.07,.05,.08,.05,'2c2f2f',.006)
        r.box('metal',0,.16,.055,.56,.24,.03,'2c2f2f',.008,'z'); r.box('safe',0,.20,.0715,.44,.045,.002,'ff9a4a',.0005,'z')
        # 압력계와 온도계
        for x,y,name in ((-.42,1.40,'gauge0'),(.40,1.40,'gauge1')): r.tube('steel',[(x,y,.0),(x,y,.075)],.082,'a08a55',22,caps=True); r.disc('pic',(x,y,.0765),(0,0,1),.070,seg=22,uv=at[name])
        r.face('pic',(-.17,1.345,.046),(.34,0,0),(0,.155,0),uv=at['plate']); r.box('metal',0,1.335,.028,.36,.175,.034,IRON,.004,'z')
    r.solid(x0,z0-.02,x1,D); r.solid(.70,z0-.62,.95,z0)
    # 굴뚝과 재
    r.tube('metal',[(m,2.35,D-.55),(m,H-.55,D-.55),(m-.12,H-.30,D-.42),(m-.12,H-.30,D)],.15,'4a4f4d',18,caps=True)
    for y in (2.42,3.30): r.tube('metal',[(m,y,D-.55),(m,y+.05,D-.55)],.163,'5d6260',18)
    r.rock('rock',.62,.0,z0-.22,.16,'8d8981',4,.28); r.rock('rock',.80,.0,z0-.15,.11,'79756e',9,.30)


def tank(r):
    """벽 높이 매단 물탱크"""
    x = .62; y = 2.86
    r.tube('metal',[(x,y,1.35),(x,y,3.35)],.46,'7d8a86',30,caps=True)
    for z in (1.42,2.35,3.28): r.tube('metal',[(x,y,z-.03),(x,y,z+.03)],.474,'6b7773',30)
    r.tube('metal',[(x,y,1.33),(x,y,1.352)],.30,'6b7773',26,caps=True); r.tube('metal',[(x,y,1.30),(x,y,1.34)],.055,'8c5a3e',14,caps=True)
    for z in (1.75,2.95):
        r.box('metal',.60,y-.60,z,1.20,.09,.10,RUST,.006,'x'); r.tube('metal',[(1.12,y-.56,z),(.03,y-1.35,z)],.028,RUST,8)
        for s in (-1,1): r.box('metal',x+s*.36,y-.51,z,.08,.24,.09,RUST,.006)


def pipes(r):
    def run(pts,rad=.032,tint='8c5a3e',lag=False): r.tube('metal' if not lag else 'cloth',pts,rad,tint,12)
    def elbow(p,rad): r.tube('metal',[(p[0],p[1]-.05,p[2]),(p[0],p[1]+.05,p[2])],rad*1.35,'6e4733',12,caps=True)
    # 보온재를 감은 굵은 관: 가마에서 탱크로, 탱크에서 욕실로
    for pts in ([(1.04,2.36,4.35),(1.04,3.62,4.35)],[(1.04,3.62,4.35),(1.04,3.62,2.35)],[(1.04,3.62,2.35),(.72,3.62,2.35)],[(.72,3.62,2.35),(.72,3.28,2.35)]): run(pts,.062,'cfc8b6',True)
    for pts in ([(1.42,2.10,4.7),(2.28,2.10,4.7)],[(2.28,2.10,4.7),(2.28,2.10,D)]): run(pts,.055,'cfc8b6',True)
    for p in ((1.04,3.62,4.35),(1.04,3.62,2.35),(.72,3.62,2.35),(2.28,2.10,4.7)): r.lathe('cloth',p[0],p[1]-.075,p[2],[(.001,0),(.055,.02),(.075,.075),(.055,.13),(.001,.15)],'c6bfac',14)
    for k in range(5): r.tube('metal',[(1.04,2.55+k*.22,4.35),(1.04,2.57+k*.22,4.35)],.0645,'a8a498',12); r.tube('metal',[(1.04,3.62,2.6+k*.35),(1.04,3.62,2.62+k*.35)],.0645,'a8a498',12)
    # 가는 구리관과 밸브
    for i,(z,t) in enumerate(((1.60,'9a6242'),(1.75,'8d8f86'),(1.90,'9a6242'))):
        x = .05+.0*i; run([(x+.02,.35,z),(x+.02,2.45,z)],.018,t)
        r.tube('metal',[(x+.02,1.15+.12*i,z),(x+.10,1.15+.12*i,z)],.010,'8f9692',7); a = np.linspace(0,2*np.pi,17); r.tube('gloss',np.stack([0*a+x+.11,1.15+.12*i+.055*np.cos(a),z+.055*np.sin(a)],1),.008,['a83a2e','3d6d92','a83a2e'][i],7)
        for d in (0,np.pi/2): r.tube('gloss',[(x+.11,1.15+.12*i+.05*np.cos(d),z+.05*np.sin(d)),(x+.11,1.15+.12*i-.05*np.cos(d),z-.05*np.sin(d))],.005,['a83a2e','3d6d92','a83a2e'][i],6)
    run([(.07,.35,1.60),(.07,.35,1.90)],.018,'8d8f86')
    for y in (.6,2.0): r.box('metal',.03,y,1.75,.06,.03,.42,IRON,.003,'x')
    # 순환 펌프
    with r.place(2.42,0,4.98,12):
        r.box('slab',0,0,0,.42,.10,.60,'7a776f',.010,'y'); r.tube('paint',[(0,.30,-.24),(0,.30,.10)],.125,'3f6b78',20,caps=True); r.tube('paint',[(0,.30,.10),(0,.30,.26)],.165,'44575c',20,caps=True); r.tube('metal',[(0,.40,.18),(0,.78,.18)],.035,'6e4733',10); [r.box('metal',s*.10,.10,-.10,.05,.10,.26,IRON,.004,'yY') for s in (-1,1)]
        for k in range(7): r.tube('paint',[(0,.30,-.21+k*.045),(0,.30,-.20+k*.045)],.133,'37606c',18)
        r.solid(-.22,-.31,.22,.31)


def fuel(r):
    """해체한 집에서 나온 땔감. 동쪽 벽에 쌓았다."""
    rng = np.random.default_rng(11); tones = ['8a6a48','a5825a','6f5239','b59468','5d4634','937556']
    for row in range(9):
        y = .06+row*.098; q = 0.; n = 7 if row<7 else 5
        for k in range(n):
            w = rng.uniform(.085,.118); h = rng.uniform(.070,.094); l = rng.uniform(1.25,1.62); x = .10+k*.122+rng.normal(0,.006)
            with r.place(x,y,2.42+rng.normal(0,.05)-.62+.42,rng.normal(0,1.6),rng.normal(0,.5)): r.box('wood',0,0,0,w,h,l,tones[int(rng.integers(6))],.004,grain='z',density=.7)
    for z in (1.62,2.66): r.box('wood',.48,0,z,.96,.06,.08,'5d4634',.004,'y')
    for z in (1.55,2.80): r.tube('metal',[(1.00,0,z),(1.00,1.02,z)],.022,RUST,8,caps=True)
    r.solid(0,1.36,1.02,3.06)
    # 도끼로 쪼갠 것과 톱밥 통
    for k,(x,z,a) in enumerate(((1.32,3.18,20),(1.18,3.30,75),(1.44,3.33,-30),(1.30,3.28,110))): 
        with r.place(x,.0+.055*(k//2),z,a): r.box('wood',0,0,0,.07,.055,.36,tones[k],.006,grain='z')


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
                for n in range(3 if (j+k)%2 else 4): r.lathe('vinyl',-.30+k*.30,y+n*.042,.22,[(.138,0),(.143,.004),(.128,.10),(.122,.108),(.001,.108)],'d8b23c' if j else 'd9c9a0',22)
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
        with r.place(1.62+s,0,.24,8*k): r.lathe('vinyl',0,0,0,[(.045,0),(.046,.10),(.056,.31),(.050,.31),(.040,.10),(.001,.04)],'2f3533',14); r.box('vinyl',0,0,.07,.088,.075,.20,'2f3533',.030)
    r.solid(1.50,0,1.76,.38)


def lamps(r):
    out = []
    for x,y,z in ((2.05,2.62,2.55),(2.75,4.72,.50)):
        r.tube('leather',[(x,H,z),(x,y+.13,z)],.004,'1c1c1b',5); r.lathe('leather',x,y+.055,z,[(.017,0),(.019,.05),(.010,.075),(.001,.078)],'25211d',12)
        r.lathe('paint',x,y-.005,z,[(.150,0),(.145,.012),(.050,.085),(.022,.10)],'56655f',22); r.thin = True; r.lathe('paint',x,y-.005,z,[(.022,.092),(.048,.078),(.142,.010),(.148,.0)],'dcd8cc',22); r.thin = False
        r.lathe('tube0',x,y-.03,z,[(.001,0),(.024,.012),(.030,.035),(.018,.07),(.012,.088)],'ffffff',12)
        out.append(dict(kind=1,o=(x-.05,y-.036,z-.05),u=(.1,0,0),v=(0,0,.1),n=(0,-1,0),rgb=np.array((1.,.72,.40))*460.))
    # 불문에서 새는 불빛
    out.append(dict(kind=2,o=(.79,.60,3.835),u=(.5,0,0),v=(0,.34,0),n=(0,0,-1),rgb=np.array((1.,.45,.14))*5.5))
    return out


def build(r,at):
    r.level = (-.5,1.9); shell(r); treads = stairway(r); furnace(r,at); tank(r); pipes(r); fuel(r); things(r,at); lights = lamps(r)
    left = HATCH[0]-.25; z1 = LAND+3.05
    floors = [(0,0,W,D,0),(left,0,W,LAND,UP),*treads]
    walls = [(-.1,-.1,W+.1,0),(-.1,-.1,0,D+.1),(W,-.1,W+.1,D+.1),(-.1,D,W+.1,D+.1),
             (left-.02,LAND-.05,RUN[0]+.02,LAND,UP-.5,H),(left-.05,0,left,LAND,UP-.5,H),(RUN[0]-.02,LAND,RUN[0]+.02,z1-.05,.35,H),(RUN[0],LAND+.1,W,LAND+2.6,-1.,.4)]
    num = lambda rows: [[round(float(v),3) for v in w] for w in rows]
    return lights,dict(kind='shop',flame=True,top=H,boxes=[[0,0,W,D],[0,999,0,999]],bulbs=[[2.05,2.60,2.55],[2.75,4.69,.50]],floors=num(floors),walls=num(walls),switches=[],tube=[1.,1.,1.],safe=[1.,.46,.15],lamps='on',closed=True)
