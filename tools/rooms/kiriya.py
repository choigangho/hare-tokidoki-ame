"""霧屋. 중고 카메라와 서서 마시는 커피 가게, 뒤쪽 창고까지.

B2492 의 북동쪽 앞면(Kiriya.gd)이 z=0 이다. x 는 진열장 왼쪽 끝에서 문 쪽으로, z 는 안쪽으로.
문과 커피 창은 바깥에 그려진 자리에 맞춘다. 뒷문은 B2491 의 도로 쪽 골함석 문이다.
"""
import numpy as np
from science import stool

DENSITY = 64.
GLOW = np.array((1.,-.40,-.06))          # 오후에 길 건너 창에 되비쳐 커피 창으로 드는 볕이 가는 쪽
SUN = -GLOW/np.linalg.norm(GLOW)
HAZE = .30                               # 되비친 볕이라 옅다
X0,X1,Z0,Z1 = .85,4.85,.28,5.10        # 가게
NOOK = 5.90; TURN = 2.35                # 오른쪽 안으로 꺾인 칸
S0,S1,BACK0,BACK1 = 1.45,5.15,5.86,9.40 # 창고
TOP,HIGH = 2.62,2.95
GATE = (3.40,4.40)                      # 앞문
PASS = (3.72,4.66)                      # 가게와 창고 사이
REAR = (4.34,5.06)                      # 뒷문
HATCH = (1.38,3.88)                     # 커피 창
WALL,WAIN,BEAM,OAK,WALNUT,PALE = 'd3c2a0','5e4230','4a3527','a87b4a','6d4a30','c09a68'
WARM = (1.,.79,.53)                     # 전구 빛
TIN,IRON,BRASS = '8d938f','3a3d3d','b08d4e'


def bump(d,w):
    return np.exp(-(d/w)**2)


def dirt_back(p):
    """창고 벽과 바닥의 때. 색 배율과 낡은 정도를 자리마다 정한다."""
    x,y,z = p[...,0],p[...,1],p[...,2]; one = np.ones(x.shape); flat = np.ptp(y)<.01
    edge = np.minimum.reduce([x-S0,S1-x,z-BACK0,BACK1-z]).clip(0)
    if flat:
        way = bump(np.abs((x-4.25)-.12*(z-7.6)),.55)*one              # 문에서 문으로 다닌 길은 덜 낀다
        roast = bump(np.hypot(x-2.85,z-6.45),.55); dust = bump(edge,.16)
        shade = (1-.30*roast+.10*way-.30*bump(edge,.05))[...,None]*(1+dust[...,None]*np.array([.16,.13,.06]))
        return shade,(.42+.40*roast-.18*way+.18*dust).clip(0,1)
    plume = np.where(np.minimum(z-BACK0,x-S0)<.02,bump(np.hypot(x-2.36,(z-BACK0)*.9),.16+.17*np.clip(y-1.1,0,2))*np.clip((y-.7)/.9,0,1),0)
    hand = bump(y-1.12,.34)*(np.maximum(bump(np.abs(x-PASS[0]+.06),.22),bump(np.abs(x-PASS[1]-.06),.22))*(z<BACK0+.02)+np.maximum(bump(np.abs(x-REAR[0]+.05),.24),bump(np.abs(x-REAR[1]-.02),.20))*(z>BACK1-.02)+.55*(x>S1-.02)*bump(z-7.5,.9))
    foot = np.exp(-y/.13); damp = np.exp(-y/.42)*(.55+.45*np.sin(x*2.3+z*3.1+1.)); corner = bump(np.minimum(np.where(x-S0<S1-x,x-S0,S1-x)+(np.minimum(x-S0,S1-x)<.01)*9,np.minimum(z-BACK0,BACK1-z)+(np.minimum(z-BACK0,BACK1-z)<.01)*9),.10)
    shade = (one-.86*plume.clip(0,1)-.24*hand-.30*foot-.12*damp-.16*corner-.10*bump(HIGH-y,.35))[...,None]*(1-(.10*foot+.10*hand+.10*plume)[...,None]*np.array([0,.35,.9]))
    return shade.clip(.12,1.2),(.28+.30*hand+.40*foot+.34*damp+.12*plume).clip(0,.92)


def dirt_shop(p):
    """가게 쪽. 매일 닦는 곳이라 구석과 손 닿는 자리에만 옅게 낀다."""
    x,y,z = p[...,0],p[...,1],p[...,2]
    if np.ptp(y)<.01:
        edge = np.minimum(np.minimum(x-X0,np.where(z<TURN,X1,NOOK)-x),np.minimum(Z1-z,z-Z0)).clip(0)
        # 앞문에서 계산대 앞을 지나 창고로 가는 길, 의자 앞, 주인이 서는 자리
        lane = np.maximum(bump(x-3.66-.32*np.sin((z-1.)*.9)*(z<3.4)-.45*np.clip((z-3.6)/1.4,0,1),.30)*np.clip((5.4-z)/.4,0,1),np.maximum(.85*bump(np.hypot(x-3.42,(z-2.55)*.55),.34),.8*bump(x-1.86,.24)*bump(z-2.6,1.2)))
        return (1-.34*bump(edge,.10)-.10*bump(edge,.4)+.50*lane)[...,None]*np.ones(3),(.16+.84*lane).clip(0,.95)
    smoke = bump(TOP-y,.42); rail = bump(y-.98,.13); stove = (x<X0+.02)*bump(z-2.4,.55)*bump(y-2.3,.5)
    return (1-.13*smoke-.15*rail-.18*stove)[...,None]*(1-(.12*smoke+.08*rail+.10*stove)[...,None]*np.array([0,.4,1.])),(.07+.14*rail+.08*smoke+.12*stove)


def wall(r,a,b,top,holes=(),low=WAIN,high=WALL,rail=.95,panel=True,dirt=dirt_shop):
    """a 에서 b 로 선 벽. 방 안에서 볼 때 오른쪽이 a 다. holes 는 a 에서 잰 (시작, 끝, 아래, 위) m."""
    a,b = np.array(b,float),np.array(a,float); L = np.linalg.norm(b-a); d = np.array([(b-a)[0]/L,0,(b-a)[1]/L]); o = np.array([a[0],0,a[1]]); inside = np.cross(d,(0,1,0))
    holes = [(L-e,L-s,y0,y1) for s,e,y0,y1 in holes]
    def part(s,e,y0,y1):
        for c,f,mat,tint in ((y0,min(y1,rail),'wood' if panel else 'plaster',low),(max(y0,rail),y1,'plaster',high)):
            if e-s>1e-4 and f-c>1e-4:
                if mat=='wood':
                    n = max(1,round((e-s)/.115))
                    r.wear = .28
                    for i in range(n): r.face(mat,o+d*(s+(e-s)*i/n)+[0,c,0],d*(e-s)/n,(0,f-c,0),['5a3f2d','6f503a','4e382a','76583f','634632','553b2b','6b4c33'][(i*5+i//3+int(L*10))%7],uv=(i*.37,c+(f-c)*.3,i*.37+(f-c)*.3,c))
                    r.wear = 0.
                else: r.rough(mat,o+d*s+[0,c,0],d*(e-s),(0,f-c,0),tint,dirt,shift=(s+o[0]*3.1+o[2]*1.7,c))
    q = 0
    for s,e,y0,y1 in sorted(holes):
        part(q,s,0,top); part(s,e,0,y0); part(s,e,y1,top); q = e
    part(q,L,0,top)
    if panel:
        yaw = np.degrees(np.arctan2(-d[2],d[0])); q = 0
        for s,e in [(h[0],h[1]) for h in sorted(holes) if h[2]<rail]+[(L,L)]:
            if s-q>.02:
                m = o+d*(q+s)/2+inside*.012
                with r.place(m[0],0,m[2],yaw): r.box('wood',0,rail-.02,0,s-q,.05,.034,BEAM,.004); r.box('wood',0,0,0,s-q,.11,.028,BEAM,.004,'y')
            q = e


def frame(r,x,y,z,w,h,yaw,t=.06,d=.10,tint=BEAM,sill=True):
    with r.place(x,0,z,yaw):
        for s in (-1,1): r.box('wood',s*(w/2+t/2),y,0,t,h,d,tint,.004,grain='y')
        r.box('wood',0,y+h,0,w+2*t,t,d,tint,.004)
        if sill: r.box('worn',0,y-.04,.02,w+2*t+.04,.04,d+.05,OAK,.005)


def shell(r,at):
    r.rough('plank',(X0,0,Z1),(X1-X0,0,0),(0,0,Z0-Z1),'6f4c30',dirt_shop); r.rough('plank',(X1,0,Z1),(NOOK-X1,0,0),(0,0,TURN-Z1),'6f4c30',dirt_shop)
    r.face('plank',(GATE[0],0,Z0),(GATE[1]-GATE[0],0,0),(0,0,-Z0),'6f4c30')
    r.face('slab',(PASS[0],0,BACK0),(PASS[1]-PASS[0],0,0),(0,0,Z1-BACK0),'8b8880'); r.rough('slab',(S0,0,BACK1),(S1-S0,0,0),(0,0,BACK0-BACK1),'8f8c84',dirt_back)
    r.face('plaster',(X0,TOP,Z0),(X1-X0,0,0),(0,0,Z1-Z0),'cdbd9d',density=.7); r.face('plaster',(X1,TOP,TURN),(NOOK-X1,0,0),(0,0,Z1-TURN),'cdbd9d',density=.7)
    r.face('wood',(S0-.01,HIGH-.002,BACK0-.01),(S1-S0+.02,0,0),(0,0,BACK1-BACK0+.02),'6b4f38',density=.7)
    # 벽. 방 안에서 볼 때 오른쪽에서 왼쪽으로
    wall(r,(X1,Z0),(X0,Z0),TOP,[(X1-GATE[1],X1-GATE[0],0,2.40),(X1-3.08,X1-1.02,.92,2.10)])
    wall(r,(X0,Z0),(X0,Z1),TOP,[(HATCH[0]-Z0,HATCH[1]-Z0,.95,2.10)])
    wall(r,(X0,Z1),(NOOK,Z1),TOP,[(PASS[0]-X0,PASS[1]-X0,0,2.05)])
    wall(r,(NOOK,Z1),(NOOK,TURN),TOP); wall(r,(NOOK,TURN),(X1,TURN),TOP); wall(r,(X1,TURN),(X1,Z0),TOP)
    grey = dict(low='85827a',high='a39f95',panel=False,dirt=dirt_back)
    wall(r,(S1,BACK0),(S0,BACK0),HIGH,[(S1-PASS[1],S1-PASS[0],0,2.05)],**grey); wall(r,(S0,BACK0),(S0,BACK1),HIGH,**grey)
    wall(r,(S0,BACK1),(S1,BACK1),HIGH,[(REAR[0]-S0,REAR[1]-S0,0,2.06)],**grey); wall(r,(S1,BACK1),(S1,BACK0),HIGH,**grey)
    # 문과 창의 두께
    for z0,z1,a,b,top in ((0,Z0,*GATE,2.40),(Z1,BACK0,*PASS,2.05),(BACK1,BACK1+.16,*REAR,2.06)):
        r.face('wood',(a,0,z1),(0,0,z0-z1),(0,top,0),WAIN); r.face('wood',(b,0,z0),(0,0,z1-z0),(0,top,0),WAIN); r.face('wood',(a,top,z0),(b-a,0,0),(0,0,z1-z0),WAIN)
    r.face('wood',(X0-.14,.95,HATCH[0]),(.14,0,0),(0,1.15,0),WAIN); r.face('wood',(X0,.95,HATCH[1]),(-.14,0,0),(0,1.15,0),WAIN); r.face('wood',(X0-.14,2.10,HATCH[0]),(.14,0,0),(0,0,HATCH[1]-HATCH[0]),WAIN)
    r.face('wood',(1.02,.92,Z0),(0,0,-.14),(0,1.18,0),WAIN); r.face('wood',(3.08,.92,Z0-.14),(0,0,.14),(0,1.18,0),WAIN); r.face('wood',(1.02,2.10,Z0-.14),(2.06,0,0),(0,0,.14),WAIN)
    r.face('worn',(X0-.14,.95,HATCH[1]),(.14,0,0),(0,0,HATCH[0]-HATCH[1]),OAK)
    # 들보
    for z in (1.55,3.05,4.55): r.box('wood',(X0+(NOOK if z>TURN else X1))/2,TOP-.16,z,(NOOK if z>TURN else X1)-X0,.16,.13,BEAM,.008,'xXY')
    for x in (2.7,3.95): r.box('wood',(S0+S1)/2,HIGH-.15,BACK0+x-2.0,S1-S0,.15,.11,'57412f',.006,'xXY')
    r.box('wood',X1,0,TURN,.12,TOP,.12,BEAM,.006,'yY',grain='y')
    frame(r,sum(GATE)/2,0,Z0,GATE[1]-GATE[0],2.40,180,sill=False); frame(r,sum(PASS)/2,0,Z1,PASS[1]-PASS[0],2.05,180,sill=False); r.wear = .45; frame(r,sum(PASS)/2,0,BACK0,PASS[1]-PASS[0],2.05,0,sill=False,tint='57412f'); r.wear = 0.
    frame(r,X0,.95,sum(HATCH)/2,HATCH[1]-HATCH[0],1.15,90); frame(r,2.05,.92,Z0,2.06,1.18,0)


def openings(r,at):
    # 앞문. 유리는 젖빛이고 안쪽 고리에 팻말이 걸렸다.
    a,b = GATE; z = .12
    for s in (a+.05,b-.05): r.box('wood',s,.02,z,.10,2.06,.045,'7b5233',.004,grain='y')
    for y,h in ((.02,.50),(1.0,.05),(1.98,.10)): r.box('wood',(a+b)/2,y,z,b-a-.2,h,.04,'7b5233',.004)
    r.box('wood',(a+b)/2,2.09,z,b-a,.05,.10,BEAM,.004)
    r.tube('metal',[(a+.05,.94,z+.03),(a+.05,.94,z+.075),(a+.05,1.14,z+.075),(a+.05,1.14,z+.03)],.009,BRASS,8)
    r.face('pic',(a+.33,1.30,z+.026),(.34,0,0),(0,.17,0),uv=at['door']); r.tube('metal',[(a+.36,1.47,z+.026),(a+.5,1.58,z+.026),(a+.64,1.47,z+.026)],.0018,IRON,5)
    # 문 위의 종
    r.box('metal',a+.24,2.12,Z0+.02,.05,.10,.012,BRASS,.002); r.tube('metal',[(a+.24,2.20,Z0+.026),(a+.24,2.225,Z0+.09),(a+.24,2.20,Z0+.15),(a+.24,2.15,Z0+.155)],.004,BRASS,6)
    r.lathe('steel',a+.24,2.06,Z0+.155,[(.040,0),(.036,.008),(.028,.03),(.024,.06),(.012,.078),(.001,.082)],'c09a4e',18); r.lathe('metal',a+.24,2.035,Z0+.155,[(.001,0),(.010,.008),(.008,.02),(.002,.03)],IRON,8)
    # 진열창 뒤의 미닫이 창살
    for i in range(4):
        q = 1.02+2.06*(i+.5)/4; k = .02 if i%2 else -.02
        for s in (-1,1): r.box('wood',q+s*.243,.92,Z0-.10+k,.035,1.18,.028,OAK,0,grain='y')
        for y in (.92,1.31,1.70,2.065): r.box('wood',q,y,Z0-.10+k,.46,.03,.022,OAK,0)
    r.box('worn',2.05,.88,Z0-.07,2.10,.04,.22,OAK,0)
    # 커피 창의 틀 넷
    for i in range(5): r.box('wood',X0-.10,.95,HATCH[0]+.02+(HATCH[1]-HATCH[0]-.04)*i/4,.035,1.15,.045,'7b5233',.003,grain='y')
    for y in (.95,1.52,2.06): r.box('wood',X0-.10,y,sum(HATCH)/2,.030,.04,HATCH[1]-HATCH[0],'7b5233',.003,grain='z')
    # 뒷문. 골함석을 댄 나무 문이라 안쪽에는 널과 가로대가 보인다.
    a,b = REAR; z = BACK1+.09
    with r.old(.7):
        for i in range(6): r.box('wood',a+(b-a)*(i+.5)/6,.01,z,(b-a)/6-.004,2.03,.022,['7d7060','6d6355','877a68','746858'][(i*3)%4],.002,grain='y')
        for y in (.32,1.02,1.72): r.box('wood',(a+b)/2,y,z-.022,b-a-.03,.09,.024,'65594b',.003)
    r.box('metal',a+.10,1.09,z-.045,.10,.05,.03,'6d4a36',.003); r.tube('metal',[(a+.04,1.115,z-.052),(a+.24,1.115,z-.052)],.008,'7c5540',8,caps=True)
    r.face('wood',(b+.05,0,BACK1+.15),(a-b-.1,0,0),(0,2.1,0),'1c1712'); r.face('wood',(a-.05,0,BACK1+.15),(b-a+.1,0,0),(0,0,-.17),'3a3027')
    # 가게와 창고 사이의 짧은 천
    for i in range(3):
        c = PASS[0]+.10+(PASS[1]-PASS[0]-.2)*(i+.5)/3; w = (PASS[1]-PASS[0]-.2)/3-.012; rows,cols = 6,9; s,t = np.meshgrid(np.linspace(-.5,.5,cols),np.linspace(0,1,rows))
        p = np.stack([c-s*w,1.60+.40*t,Z1-.03-.012*np.cos(s*7+i)*(1-t)],-1); n = np.broadcast_to((0,0,-1.),p.shape); u0,v0,u1,v1 = at['noren']
        r.thin = True; r.grid('pic',p,n,np.stack([u0+(u1-u0)*((2-i)+s+.5)/3,v1+(v0-v1)*t],-1),'ffffff'); r.thin = False
    r.tube('wood',[(PASS[0],2.0,Z1-.03),(PASS[1],2.0,Z1-.03)],.011,PALE,8)


def cam(r,x,y,z,yaw,kind,k=1.):
    """상표 없는 카메라들. 0 일안, 1 거리계, 2 이안, 3 렌즈"""
    with r.place(x,y,z,yaw):
        if kind==3:
            r.tube('leather',[(0,0,0),(0,.055*k,0)],.030,'262624',16,caps=True); r.tube('steel',[(0,.014,0),(0,.020,0)],.0305,'a9aca8',16); r.tube('steel',[(0,.055*k,0),(0,.062*k,0)],.027,'8f9390',16); r.disc('lens',(0,.0615*k,0),(0,1,0),.022,'26364a',14); return
        if kind==2:
            r.box('leather',0,0,0,.078,.125,.080,'2a2724',.005); r.box('steel',0,.125,0,.076,.022,.074,'8f9390',.004)
            for q in (.034,.090): r.tube('steel',[(0,q,.040),(0,q,.062)],.024,'a9aca8',16); r.disc('lens',(0,q,.0625),(0,0,1),.018,'24344a',14)
            r.tube('steel',[(.039,.05,.01),(.052,.05,.01)],.014,'a9aca8',12,caps=True); return
        body = ['1f2020','a9aca8'][kind]
        r.box('leather',0,.010,0,.140,.050,.034,'2a2622',.007); r.box('steel',0,0,0,.142,.011,.036,body,.004); r.box('steel',0,.060,0,.142,.018,.036,body,.005)
        if kind==0: r.box('steel',0,.074,.001,.050,.022,.034,body,.007)
        else: r.box('lens',-.040,.064,.0185,.020,.009,.001,'2b3b46',.0003); r.box('lens',.030,.064,.0185,.012,.008,.001,'2b3b46',.0003)
        l = .046 if kind==0 else .024
        r.tube('steel',[(0,.036,.016),(0,.036,.024)],.030,'a9aca8',18); r.tube('leather',[(0,.036,.024),(0,.036,.024+l)],.027,'242422',18); r.tube('steel',[(0,.036,.024+l),(0,.036,.028+l)],.025,'8f9390',18); r.disc('lens',(0,.036,.0285+l),(0,0,1),.021,'24344a',16)
        for q,c in ((-.050,.011),(.046,.009),(.060,.006)): r.lathe('steel',q,.077,0,[(c,0),(c,.009),(.001,.010)],'b4b7b2',12)


def tag(r,at,name,x,y,z,yaw,w=.075):
    with r.place(x,y,z,yaw):
        r.thin = True; r.face('pic',(-w/2,.001,.0),(w,0,0),(0,w*.48,-w*.18),uv=at[name]); r.thin = False


def goods(r,at,x0,x1,y,z,yaw,seed,depth=.0):
    """선반 한 줄. x 는 선반을 따라간 거리"""
    rng = np.random.default_rng(seed)
    with r.place(0,0,0):
        q = x0
        while q<x1-.10:
            kind = int(rng.choice([0,0,1,2,3])); w = [.17,.17,.11,.075][kind]; cam(r,q+w/2,y,depth+rng.uniform(-.015,.015),rng.uniform(-14,14),kind,rng.uniform(.8,1.5)); 
            if kind!=3 and rng.random()<.75: tag(r,at,f'p{[0,1,2][kind] if rng.random()<.85 else 3}',q+w/2+.03,y,depth+.088,0)
            q += w+rng.uniform(.03,.07)


def counter(r,at):
    """진열장을 겸한 카운터. 손님 쪽은 유리, 주인 쪽은 열린 선반이다."""
    z0,z1 = 1.35,4.10; m = (z0+z1)/2; L = z1-z0; x = 2.72
    with r.place(x,0,m,90):          # 앞(손님 쪽)이 +z, 오른쪽이 앞문 쪽
        r.wear = .22; r.box('worn',0,.93,0,L+.06,.045,.62,'86623f',.010); r.wear = 0.
        def rubbed(p):      # 손님 쪽 가장자리와 등록기 앞, 장부 앞이 가장 닳았다
            q = p[...,0]-x; t = m-p[...,2]; edge = bump(.31-np.abs(q),.055); use = np.maximum.reduce([edge,.9*bump(np.hypot(t-.62,q-.16),.20),.75*bump(np.hypot(t+.25,q+.20),.22),.8*bump(np.hypot((t+.85)*.6,q-.15),.17)])
            return (1+.16*use)[...,None]*np.array([1.,.97,.92]),(.16+.62*use).clip(0,.85)
        r.decal = True; r.rough('bar',(-L/2-.018,.9762,.298),(L+.036,0,0),(0,0,-.596),'86623f',rubbed,.05); r.decal = False; r.box('wood',0,0,-.02,L-.06,.08,.46,'33261d',.003,'yY')
        r.box('wood',0,.08,0,L,.30,.54,WALNUT,.005,'y'); r.box('wood',0,.38,-.255,L,.55,.022,WALNUT,.003,'yY')
        for i in range(12): r.box('wood',-L/2+L*(i+.5)/12,.10,.275,L/12-.006,.26,.014,'7a5436',.002,'z',grain='y')
        for q in (-L/2+.02,0,L/2-.02): r.box('wood',q,.38,0,.04,.55,.54,WALNUT,.004,'yY',grain='y')
        r.box('felt',0,.381,.01,L-.08,.006,.50,'3f5a58',.001,'y'); 
        for s in (-1,1): r.box('steel',s*L/4,.655,0,L/2-.06,.008,.40,'c9d8d4',.001)
        for s in (-1,1): r.face('glass',((s-1)*L/4+.04,.385,.262),(L/2-.08,0,0),(0,.54,0),'ffffff')
        goods(r,at,-L/2+.08,-.06,.388,0,0,3,.10); goods(r,at,.07,L/2-.08,.388,0,0,4,.10); goods(r,at,-L/2+.08,-.06,.664,0,0,5,.06); goods(r,at,.07,L/2-.08,.664,0,0,6,.06)
        # 계산대 위. 장부는 펼친 채 둔다.
        with r.place(-.25,.975,-.03,-6):
            r.box('paper',0,0,0,.44,.014,.30,'d8cfb2',.002); r.face('pic',(-.217,.0152,.147),(.434,0,0),(0,0,-.294),uv=at['ledger']); r.box('leather',0,-.0005,0,.455,.006,.312,'5b3c34',.001,'y'); r.tube('paint',[(.06,.020,.10),(.17,.020,.02)],.0038,'2f3d55',7,caps=True)
        register(r,at,.86,.975,-.06)
        # 잔 둘, 설탕, 설거지 전의 잔받침
        for q,d in ((-.95,.12),(-.72,.17)): cup(r,q,.975,d,'e8e0cc',True)
        r.lathe('clear',-1.16,.975,.10,[(.034,0),(.036,.01),(.036,.075),(.030,.09)],'dfe6e2',36); r.lathe('paint',-1.16,.978,.10,[(.031,0),(.031,.05),(.001,.052)],'efe9da',36); r.lathe('steel',-1.16,1.065,.10,[(.032,0),(.030,.016),(.006,.026),(.001,.034)],'a9aca8',36)
        r.box('wood',.30,.975,.16,.26,.012,.18,WALNUT,.003); r.box('leather',.30,.987,.16,.24,.003,.16,'4a332a',.001)
        # 필름 상자를 세워 둔 작은 진열대
        with r.place(.36,.975,-.16): 
            for k in range(3): r.box('wood',0,.05*k,-.045*k,.46,.05+.0,.06,PALE,.003); r.face('pic',(-.21,.05*k+.05,.028-.045*k),(.42,0,0),(0,.075,0),uv=at['films']); r.box('paint',0,.05*k+.05,.006-.045*k,.42,.075,.04,'c9b98e',.001,'zy')
    r.solid(x-.31,z0-.03,x+.31,z1+.03)


def cup(r,x,y,z,tint,full=False):
    r.lathe('gloss',x,y,z,[(.001,0),(.045,.001),(.072,.010),(.074,.013),(.045,.006),(.001,.006)],tint,44)
    r.lathe('gloss',x,y+.007,z,[(.022,0),(.024,.004),(.036,.030),(.040,.060),(.037,.060),(.033,.030),(.020,.008),(.001,.008)],tint,44)
    if full: r.disc('water',(x,y+.055,z),(0,1,0),.0355,'2a170d',44)
    a = np.linspace(-1.3,1.3,13); r.tube('gloss',np.stack([x+.036+.020*np.cos(a),y+.036+.020*np.sin(a),0*a+z],1),.0042,tint,10)


def loaf(r,mat,profile,w,tint):
    """옆모습 (z, y)를 앞 아래에서 위를 넘어 뒤 아래까지 적어 폭 w 로 밀어낸 몸통"""
    q = np.asarray(profile,float); s = np.r_[0,np.hypot(*np.diff(q,axis=0).T).cumsum()]; t = np.gradient(q,axis=0); n = np.stack([0*s,-t[:,0],t[:,1]],1); n /= np.linalg.norm(n,axis=1,keepdims=True)
    p = np.stack([np.stack([0*s+x,q[:,1],q[:,0]],1) for x in (-w/2,w/2)],1); r.grid(mat,p,np.repeat(n[:,None],2,1),np.stack(np.broadcast_arrays([[0,w]],s[:,None]),-1),tint)
    ring = np.r_[q,q[:1]]; m = ring[:-1].mean(0)
    for k in (-1,1):
        e = ring if k<0 else ring[::-1]; f = np.array([[(k*w/2,y,z) for z,y in e],[(k*w/2,m[1],m[0])]*len(e)]); r.grid(mat,f,np.broadcast_to((k*1.,0,0),f.shape),f[...,1:],tint)


def register(r,at,x,y,z):
    """기계식 금전 등록기. 둥근 뚜껑과 비스듬한 자판, 손님 쪽에도 금액 창이 있다."""
    with r.place(x,y,z,180):
        r.box('wood',0,0,-.02,.41,.125,.40,'5c4a3a',.012); r.box('wood',0,.012,.181,.375,.098,.012,'6a5644',.005); r.tube('steel',[(-.05,.060,.187),(-.05,.060,.206),(.05,.060,.206),(.05,.060,.187)],.006,BRASS,8); r.lathe('steel',.14,.055,.188,[(.001,0),(.011,.0),(.011,.012),(.001,.013)],BRASS,12)
        a = np.linspace(.15,1.,9)*np.pi; hood = [(-.085+.085*np.cos(k),.350+.080*np.sin(k)) for k in a]
        loaf(r,'gloss',[(.150,.125),(.150,.140),(.140,.150),(.022,.285),(.010,.300),*hood,(-.180,.30),(-.200,.20),(-.205,.125)],.37,'4d5f58')
        for s in (-1,1):          # 몸통보다 조금 큰 옆판
            with r.place(s*.186): loaf(r,'gloss',[(.160,.125),(.158,.146),(.030,.296),(.008,.360),*[(-.085+.093*np.cos(k),.350+.088*np.sin(k)) for k in a[1:]],(-.188,.30),(-.208,.20),(-.213,.125)],.016,'3c4a45')
        for i in range(6):
            for k in range(4):
                r.lathe('gloss',-.125+.050*i,.148+.0315*k,.126-.0275*k,[(.005,0),(.005,.018),(.013,.020),(.0135,.026),(.010,.029),(.001,.029)],'e4dcc6' if i<4 else 'a8483e' if i==4 else '2c2e2d',14)
        for side,q in ((1,.004),(-1,-.186)):
            r.box('metal',0,.322,q,.27,.062,.010,BRASS,0,'yY'); r.box('lens',0,.328,q+side*.0055,.25,.050,.003,'171c1b',0,'yY')
            for i in range(4):     # 금액 패. 보는 쪽에서 왼쪽부터 읽힌다
                x0 = side*(-.075+.05*i); r.face('pic',(x0-side*.015,.333,q+side*.0085),(side*.030,0,0),(0,.040,0),uv=at[f'till{i}'])
        r.box('metal',0,.165,-.206,.25,.085,.006,BRASS,0,'yY'); r.box('gloss',0,.176,-.2095,.215,.063,.002,'5c4a3a',0,'yY')
        for q in (.140,.268): r.box('metal',0,q,-.2045+.012*(q>.2),.33,.007,.006,BRASS,0,'yY')
        r.tube('steel',[(-.195,.21,-.05),(-.232,.215,-.05),(-.240,.24,-.045),(-.240,.345,.035)],.008,'b2b7b4',10); r.lathe('gloss',-.240,.340,.038,[(.001,0),(.015,.006),(.018,.020),(.013,.034),(.001,.040)],'2a2724',14); r.tube('steel',[(-.186,.21,-.05),(-.204,.21,-.05)],.026,'8f9390',16,caps=True)


def backbar(r,at):
    """주인 뒤쪽, 커피 창 밑의 작업대"""
    z0,z1 = .75,4.60; m = (z0+z1)/2; L = z1-z0
    with r.place(X0+.235,0,m,90):     # 앞이 주인 쪽(+z = +x)
        r.box('steel',0,.86,0,L,.03,.47,'9ea4a1',.004); r.box('wood',0,.08,-.01,L-.03,.78,.42,WALNUT,.004,'yY'); r.box('paint',0,0,-.03,L-.08,.08,.36,'2a2522',.003,'yY')
        for i in range(6): r.box('wood',-L/2+L*(i+.5)/6,.12,.205,L/6-.03,.70,.018,'7a5436',.004,'z',grain='y'); r.lathe('metal',-L/2+L*(i+.5)/6+.22,.60,.216,[(.001,0),(.011,.004),(.001,.016)],BRASS,8)
        # 개수대
        r.box('paint',-1.42,.8905,.02,.40,.003,.30,'454c4a',.0005); r.tube('steel',[(-1.42,.89,-.17),(-1.42,1.12,-.17),(-1.42,1.16,-.14),(-1.42,1.16,-.03),(-1.42,1.13,-.01)],.011,'b2b7b4',10,caps=True)
        # 가스대와 주전자
        r.box('gloss',.30,.89,.0,.56,.05,.36,'2c2e2d',.006)
        for q in (.17,.44): 
            r.tube('metal',[(q+.09*np.cos(t),.952,.09*np.sin(t)) for t in np.linspace(0,2*np.pi,17)],.006,IRON,6); r.lathe('gloss',q,.925,.183,[(.001,0),(.014,.0),(.014,.02),(.001,.021)],'d8d2c2',9)
        kettle(r,.17,.958,0,'b2b7b4'); 
        # 드립 받침 셋
        r.box('wood',-.42,.89,0,.66,.022,.20,OAK,.004); r.box('wood',-.42,1.10,0,.66,.018,.14,OAK,.004)
        for s in (-1,1): r.box('wood',-.42+s*.31,.912,0,.022,.19,.12,OAK,.003,grain='y')
        for i in range(3):
            q = -.63+i*.21; r.lathe('gloss',q,1.118,0,[(.018,0),(.022,.012),(.056,.072),(.052,.072),(.018,.016)],['e8e0cc','8c4230','e8e0cc'][i],16); r.lathe('clear',q,.912,0,[(.050,0),(.056,.02),(.050,.075),(.034,.10),(.038,.115)],'dfe6e2',16)
            if i<2: r.lathe('gloss',q,.914,0,[(.048,0),(.054,.018),(.052,.04+.02*i),(.001,.041+.02*i)],'2a170d',14)
        # 손잡이 분쇄기와 전동 분쇄기
        with r.place(.92,.89,0): r.box('wood',0,0,0,.15,.13,.15,'7d5232',.006); r.lathe('steel',0,.13,0,[(.055,0),(.062,.05),(.030,.07),(.001,.075)],BRASS,16); r.tube('metal',[(0,.20,0),(0,.235,0),(.12,.245,.02)],.006,IRON,7); r.lathe('wood',.12,.245,.02,[(.010,0),(.016,.02),(.001,.034)],WALNUT,9)
        with r.place(1.28,.89,-.02): r.box('gloss',0,0,0,.20,.30,.26,'8c4230',.02); r.lathe('gloss',0,.30,.01,[(.06,0),(.06,.03),(.085,.05)],'2c2e2d',16); r.lathe('clear',0,.35,.01,[(.05,0),(.095,.12),(.095,.20)],'dfe6e2',16); r.lathe('paint',0,.352,.01,[(.048,0),(.088,.10),(.001,.115)],'3a2114',14); r.box('gloss',0,.08,.145,.07,.10,.04,'2c2e2d',.006)
        # 라디오
        with r.place(1.66,.89,-.04,-8):
            r.box('wood',0,0,0,.30,.19,.13,'8a5a34',.016); r.box('cloth',-.055,.03,.066,.16,.13,.004,'b9a67c',.002); r.box('paint',.095,.095,.066,.08,.055,.004,'e6dcba',.001)
            for q in (.07,.12): r.tube('gloss',[(q,.055,.066),(q,.055,.084)],.013,'2a2724',12,caps=True)
            r.tube('steel',[(.13,.18,-.04),(.20,.50,-.06)],.0022,'b2b7b4',6)
        cup(r,-1.02,.89,.10,'c9b98e')
    r.solid(X0,z0,X0+.48,z1)
    # 창 양옆 선반: 원두 병과 잔
    rng = np.random.default_rng(8)
    for a,b in ((.55,1.25),(4.02,4.95)):
        for j,y in enumerate((1.32,1.66,2.0)):
            r.box('wood',X0+.11,y,(a+b)/2,.21,.022,b-a,OAK,.004,'x',grain='z')
            for s in (a+.10,b-.10): r.box('metal',X0+.09,y-.10,s,.16,.10,.010,IRON,.002)
            n = int((b-a)/.135)
            for i in range(n):
                z = a+.075+i*(b-a-.13)/(n-1)
                if j==0:
                    r.lathe('clear',X0+.11,y+.022,z,[(.046,0),(.050,.008),(.050,.14),(.040,.155)],'dfe6e2',14); r.lathe('paint',X0+.11,y+.026,z,[(.046,0),(.046,.07+.05*rng.random()),(.001,.125)],['3a2114','4c2c18','2c1810'][i%3],12); r.lathe('wood',X0+.11,y+.177,z,[(.043,0),(.043,.018),(.001,.020)],PALE,14)
                    r.face('pic',(X0+.163,y+.06,z+.032),(0,0,-.064),(0,.034,0),uv=at[f'jar{i%2}'])
                elif j==1: cup(r,X0+.11,y+.022,z,['e8e0cc','c9b98e','56707a','8c5a40'][int(rng.integers(4))])
                else: r.box('card',X0+.11,y+.022,z,.13,.10+.05*rng.random(),.10,['b08d5e','8c4230','4d5f58','c9b98e'][int(rng.integers(4))],.003)


def kettle(r,x,y,z,tint):
    r.lathe('steel',x,y,z,[(.001,0),(.078,.001),(.084,.012),(.078,.07),(.052,.115),(.036,.122),(.036,.130),(.010,.138),(.010,.150),(.001,.152)],tint,48)
    r.tube('steel',[(x-.07,y+.03,z),(x-.125,y+.06,z),(x-.145,y+.12,z),(x-.175,y+.145,z)],[.010,.0075,.006,.005],tint,9); t = np.linspace(0,1,9); r.tube('metal',np.stack([x+.05+.075*np.sin(t*np.pi),y+.11-.075*t,0*t+z],1),.0065,'2a2724',8)


def shelves(r,at):
    """오른쪽 벽의 유리문 장, 안쪽 칸의 필름 냉장고와 떨이 상자"""
    z0,z1 = .62,2.22; L = z1-z0
    with r.place(X1-.18,0,(z0+z1)/2,-90):
        r.box('wood',0,0,0,L,.09,.32,'33261d',.003,'yY'); r.box('wood',0,.09,0,L,.60,.35,WALNUT,.005); r.box('wood',0,2.02,.0,L+.05,.05,.40,WALNUT,.006); r.box('wood',0,.69,-.16,L-.04,1.33,.014,'8a5f3c',.002,'z',grain='y')
        for s in (-1,1): r.box('wood',s*(L/2-.014),.69,0,.028,1.33,.35,WALNUT,.003,'yY',grain='y')
        for i in range(4): r.box('wood',-L/2+L*(i+.5)/4,.12,.180,L/4-.02,.54,.018,'7a5436',.004,'z',grain='y'); r.lathe('metal',-L/2+L*(i+.5)/4+(.13 if i%2==0 else -.13),.40,.19,[(.001,0),(.010,.004),(.001,.015)],BRASS,8)
        for j,y in enumerate((.70,1.03,1.36,1.69)):
            if j: r.box('wood',0,y-.018,-.01,L-.05,.018,.30,OAK,.002,'xX')
            goods(r,at,-L/2+.07,L/2-.06,y,0,0,20+j,.02)
        for i in range(2):
            q = (i-.5)*L/2
            for s in (-1,1): r.box('wood',q+s*(L/4-.024),.70,.185,.042,1.31,.022,WALNUT,.003,grain='y')
            for y in (.70,1.968): r.box('wood',q,y,.185,L/2-.09,.042,.022,WALNUT,.003)
            r.face('glass',(q-L/4+.045,.742,.184),(L/2-.09,0,0),(0,1.226,0),'ffffff')
        for i,(w,h) in enumerate(((.34,.22),(.30,.16),(.38,.26))): r.box('carton',-.52+i*.50,2.07,-.02,w,h,.28,['b79a72','a59c8b','8c7a60'][i],.005,'y'); r.face('pic',(-.60+i*.50,2.10,.122),(.16,0,0),(0,.09,0),uv=at[['lens','parts','lens'][i]])
    r.solid(X1-.37,z0,X1,z1)
    # 필름 냉장고
    with r.place(NOOK-.31,0,TURN+.36,-90):
        r.box('gloss',0,.04,0,.56,1.52,.56,'d6d4c8',.020); r.box('paint',0,0,-.02,.50,.04,.48,'2a2724',.003,'yY'); r.box('gloss',0,1.42,.282,.54,.12,.012,'467080',.004); r.face('pic',(-.20,1.435,.290),(.40,0,0),(0,.0875,0),uv=at['cold'])
        r.box('paint',0,.16,.281,.46,1.20,.004,'22302f',.002); 
        for j in range(4):
            y = .22+j*.29; r.box('steel',0,y-.01,.286,.44,.008,.004,'b2b7b4',.001); r.face('pic',(-.21,y,.2845),(.42,0,0),(0,.079,0),uv=at['films'])
            if j%2: r.face('pic',(-.21,y+.079,.2843),(.42,0,0),(0,.079,0),uv=at['films'])
        r.face('glass',(-.235,.165,.292),(.47,0,0),(0,1.19,0),'ffffff'); r.tube('steel',[(-.25,.70,.285),(-.25,.70,.315),(-.25,.98,.315),(-.25,.98,.285)],.008,'b2b7b4',8)
        r.box('carton',.08,1.56,-.05,.34,.20,.30,'a59c8b',.005,'y')
    r.solid(NOOK-.62,TURN,NOOK,TURN+.66)
    # 떨이 상자
    rng = np.random.default_rng(12)
    with r.place(NOOK-.30,0,3.92,-90):
        r.box('worn',0,.70,0,1.50,.03,.56,'8e6a42',.006)
        for sx in (-1,1):
            for sz in (-1,1): r.box('wood',sx*.68,0,sz*.22,.055,.70,.055,WALNUT,.004,'yY',grain='y')
        r.box('wood',0,.22,0,1.42,.02,.48,'7a5436',.003)
        for i in range(2):
            c = -.37+i*.74
            for s in (-1,1): r.box('wood',c+s*.33,.73,0,.018,.16,.46,PALE,.002,'y'); r.box('wood',c,.73,s*.225,.66,.16,.018,PALE,.002,'yxX')
            r.box('cloth',c,.731,0,.64,.02,.44,'4d4a44',.002,'y')
            for k in range(11):
                q = c-.25+.125*(k%5)+rng.uniform(-.02,.02); d = -.14+.13*(k//5)
                if k<10: 
                    with r.place(q,.755+.03*rng.random(),d,rng.uniform(0,360),rng.uniform(-50,50)): cam(r,0,0,0,0,int(rng.choice([0,1,2,3])),1.1)
        r.box('wood',-.02,.73,-.24,.62,.34,.012,PALE,.002); r.face('pic',(-.31,.90,-.232),(.58,0,0),(0,.241-.08,0),uv=at['junk'])
        for i in range(3): r.box('carton',-.45+i*.46,.24,0,.38,.24+.05*(i%2),.36,['a59c8b','b79a72','7d8478'][i],.005,'y'); r.face('pic',(-.54+i*.46,.30,.182),(.18,0,0),(0,.10,0),uv=at[['parts','lens','parts'][i]])
    r.solid(NOOK-.60,3.15,NOOK,4.69)


def walls(r,at):
    def pin(name,x,y,z,w,h,yaw):
        with r.place(x,y,z,yaw): r.thin = True; r.face('pic',(-w/2,0,.004),(w,0,0),(0,h,0),uv=at[name]); r.thin = False
    def framed(name,x,y,z,w,h,yaw):
        with r.place(x,y,z,yaw): r.box('wood',0,0,.010,w+.05,h+.05,.020,WALNUT,.004,'z'); r.face('pic',(-w/2,.025,.0215),(w,0,0),(0,h,0),uv=at[name])
    with r.place(X0,2.17,sum(HATCH)/2,90): r.box('wood',0,0,.012,1.13,.40,.022,BEAM,.004,'z'); r.face('pic',(-.54,.02,.0245),(1.08,0,0),(0,.36,0),uv=at['menu'])
    pin('ad0',NOOK,1.42,4.35,.34,.48,-90); pin('ad1',NOOK,1.40,3.88,.34,.48,-90); framed('photo2',NOOK,1.52,3.35,.33,.22,-90)
    framed('photo0',3.10,1.55,Z1,.36,.24,180); framed('photo1',2.62,1.42,Z1,.30,.20,180); framed('photo3',2.62,1.72,Z1,.30,.20,180); pin('calendar',2.10,1.30,Z1,.27,.378,180); pin('contact',1.62,1.40,Z1,.24,.297,180)
    pin('tab',5.28,1.30,Z1,.42,.08,180); r.disc('pic',(5.28,1.92,Z1-.05),(0,0,-1),.135,seg=26,uv=at['clock']); r.tube('wood',[(5.28,1.92,Z1),(5.28,1.92,Z1-.053)],.150,WALNUT,26)
    # 손님 쪽 둥근 의자 둘
    r.wear = .62
    for z,a in ((2.05,12),(3.05,40)): stool(r,3.34,z,a,.12); r.lathe('metal',3.34,.0,z,[(.16,0),(.16,.012),(.02,.03),(.02,.13)],IRON,40); r.solid(3.18,z-.15,3.50,z+.15)
    r.wear = 0.
    # 액자를 옮겨 건 자리. 벽이 덜 바래 네모나게 남고 못만 박혀 있다.
    r.decal = True
    for x,y,w,h in ((3.33,1.90,.26,.20),(2.14,1.80,.22,.28)): r.face('plaster',(x+w/2,y,Z1-.0012),(-w,0,0),(0,h,0),'e2d3b2',shift=(x*3,y)); r.lathe('metal',x,y+h-.03,Z1-.006,[(.001,0),(.004,.001),(.004,.004),(.001,.005)],IRON,6)
    for x,y,w in ((3.10,1.84,.42),(2.62,1.67,.36),(2.62,1.97,.36)): r.rough('plaster',(x+w/2,y,Z1-.0012),(-w,0,0),(0,.07,0),'cbb996',lambda p,y=y: ((1-.10*np.exp(-(p[...,1]-y)/.02))[...,None]*np.ones(3),.1+0*p[...,0]),.02)
    r.decal = False
    # 우산통
    r.lathe('gloss',4.62,0,.46,[(.10,0),(.115,.46),(.122,.47),(.108,.46),(.094,.02),(.001,.02)],'5f7f7a',18); r.solid(4.48,.30,4.78,.60)
    from science import umbrella
    umbrella(r,4.62,.03,.46,'2f4a5e'); pin('umbrella',4.63,1.02,Z0,.30,.07,0)
    # 문 앞 발판
    r.box('felt',3.9,.0,.66,.86,.014,.52,'5a4a3c',.004,'y')


def lamps(r):
    out = []
    def shade(x,y,z,group='tube0',s=1.,power=15.,tint='4d5f58'):
        r.tube('metal',[(x,TOP if group=='tube0' else HIGH,z),(x,y+.13*s,z)],.0035,'26241f',6); r.lathe('gloss',x,y,z,[(.150*s,0),(.142*s,.028*s),(.062*s,.092*s),(.030*s,.135*s),(.001,.137*s)],tint,56); r.thin = True; r.lathe('paint',x,y+.002,z,[(.001,.128*s),(.026*s,.126*s),(.058*s,.086*s),(.138*s,.024*s),(.146*s,.0)],'efe6cc' if group=='tube0' else '857d6c',56); r.thin = False
        r.lathe(group,x,y+.005,z,[(.001,-.001),(.012*s,.001),(.022*s,.007),(.029*s,.016),(.0335*s,.028),(.0335*s,.040),(.029*s,.053),(.021*s,.066),(.014*s,.077),(.012*s,.088)],'ffffff',36)
        w = .10*s; kind = 1 if group=='tube0' else 2; c = np.array(WARM)*power*1.12 if kind==1 else (power,0,0)
        r.face('halo',(x-.01,y+.02,z),(.02,0,0),(0,.02,0),uv=(0,0,.999,.999))      # 셰이더가 보는 쪽으로 돌려 크게 편다
        out.append(dict(kind=kind,o=(x-w,y-.004,z-w),u=(2*w,0,0),v=(0,0,2*w),n=(0,-1,0),rgb=c))
    for z in (1.80,2.72,3.64): shade(2.72,1.78,z)
    shade(4.15,2.16,1.75,power=11.,tint='8c4230'); shade(4.75,2.16,3.75,power=13.,tint='8c4230'); shade(1.65,2.20,4.35,s=.8,power=9.)
    shade(3.3,2.30,7.55,'safe',1.1,33.,'6d7672')
    # 갓 위로 새는 빛. 천장과 벽 위쪽이 새까맣게 죽지 않는다.
    out.append(dict(kind=2,o=(3.2,2.50,7.65),u=(.2,0,0),v=(0,0,-.2),n=(0,1,0),rgb=(4.5,0,0)))
    return out


def sack(r,at,x,z,s,yaw,seed):
    g = np.random.default_rng(seed); t = np.linspace(0,2*np.pi,49); f = g.uniform(0,6.28,6); lean = g.uniform(-.03,.03,2)
    prof = np.array([(.03,.0),(.21,.004),(.262,.03),(.282,.10),(.284,.19),(.274,.29),(.252,.38),(.212,.455),(.150,.505),(.086,.530),(.062,.545),(.070,.562),(.104,.592),(.128,.630),(.122,.632),(.080,.590),(.001,.575)]); rows = []
    for q,y in prof:
        h = np.clip(y/.55,0,1); fold = .10*h**4*np.sin(17*t+f[0])+.05*h**3*np.sin(29*t+f[1]); sag = .045*np.sin(2*t+f[2])+.030*np.sin(3*t+f[3]+3*h)+.014*np.sin(7*t+f[4]+9*h); k = 1+(sag*(1-h**3)+fold)*min(1.,q/.05)
        rows.append(np.stack([q*k*np.cos(-t)*1.10+lean[0]*h,0*t+y+.012*h**6*np.sin(5*t+f[5]),q*k*np.sin(-t)*.88+lean[1]*h],1)*s)
    p = np.array(rows); dt = np.gradient(p,axis=1); dt[:,0] = dt[:,-1] = p[:,1]-p[:,-2]; n = np.cross(dt,np.gradient(p,axis=0)); n /= np.maximum(np.linalg.norm(n,axis=2,keepdims=True),1e-9)
    with r.place(x,.0 if x<S0+1 else .028,z,yaw):
        r.grid('burlap',p,n,np.stack(np.broadcast_arrays(t[None]*.28*s,np.cumsum(np.hypot(*np.diff(prof,axis=0,prepend=prof[:1]).T))[:,None]*s),-1),'b09a72',density=1.6)
        b = np.linspace(0,2*np.pi,19); r.tube('cloth',np.stack([.074*s*np.cos(b)+lean[0]*s,(.545+.004*np.sin(3*b))*s,.060*s*np.sin(b)+lean[1]*s],1),.006,'d2bf92',7); r.tube('cloth',[(.07*s,.545*s,.02*s),(.12*s,.50*s,.07*s),(.15*s,.43*s,.10*s)],.004,'d2bf92',6)
        # 앞면에 찍은 글씨는 천의 굽이를 따라간다.
        u0,v0,u1,v1 = at['bean']; a = np.linspace(-.36,.36,9); h = np.linspace(.13,.27,5); w = lambda ang,y: np.array([np.interp((-(np.pi/2)-ang)%(2*np.pi),t,p[int(np.abs(prof[:8,1]-y).argmin()),:,k]) for k in (0,2)])
        q = np.array([[[*(w(-c,y)*1.012)[:1],y*s,(w(-c,y)*1.012)[1]] for c in a] for y in h]); r.thin = True; r.grid('pic',q,np.broadcast_to((0,0,1.),q.shape),np.stack(np.meshgrid(np.linspace(u0,u1,9),np.linspace(v1,v0,5)),-1),'ffffff'); r.thin = False
        r.solid(-.28*s,-.25*s,.28*s,.25*s)


def lived(r,at):
    """벽에 걸고 매단 것들. 비어 보이던 자리를 채운다."""
    g = np.random.default_rng(77)
    def peg(x,y): r.tube('wood',[(x,y,.018),(x,y+.012,.075)],.008,OAK,8,caps=True)
    def strap(x,y,drop,w,tint):
        a = np.linspace(0,np.pi,9); pts = [(x-.012,y+.008,.05),*[(x-w*np.cos(k),y-drop+.03-w*.9*np.sin(k),.032+.01*np.sin(k)) for k in a],(x+.012,y+.008,.05)]; r.tube('leather',pts,.0065,tint,6)
        for q in (1,-2): r.box('steel',pts[q][0],pts[q][1]+.05,pts[q][2],.018,.022,.008,'a9aca8',.001)
    # 냉장고 옆 좁은 벽: 어깨끈과 고치는 값
    with r.place(5.07,0,TURN,0):
        r.box('wood',0,1.70,.010,.36,.07,.020,BEAM,.004,'z')
        for i in range(4): peg(-.135+.09*i,1.728); strap(-.135+.09*i,1.728,[.42,.34,.46,.38][i],.030,['3a2a22','6b4a30','23272b','7a3b30'][i])
        r.thin = True; r.face('pic',(-.13,1.90,.004),(.26,0,0),(0,.30,0),uv=at['fix']); r.thin = False
    # 창고 오른쪽 벽: 앞치마와 가방, 위에 긴 선반
    with r.place(S1,0,7.86,-90):
        r.wear = .5; r.box('wood',0,1.50,.010,1.36,.08,.020,'5a4a3c',.004,'z'); r.wear = 0.
        for q in (-.58,-.30,.02,.34,.60): peg(q,1.535)
        apron(r,.60,'3f5a73',3); apron(r,-.30,'8a7a5e',8)
        r.box('leather',.02,1.14,.085,.27,.19,.12,'5a3d2a',.020); r.box('leather',.02,1.21,.149,.28,.125,.010,'4c3323',.004); r.box('steel',.02,1.205,.156,.035,.030,.006,BRASS,.002); r.tube('leather',[(-.11,1.29,.085),(-.03,1.49,.06),(.02,1.552,.05),(.07,1.49,.06),(.15,1.29,.085)],.007,'4c3323',7)
        r.wear = .7; r.box('wood',0,1.98,.14,1.62,.026,.26,'857660',.004); r.wear = 0.
        for q in (-.68,0,.68): r.box('metal',q,1.80,.012,.028,.18,.010,IRON,.002); r.tube('metal',[(q,1.81,.02),(q,1.975,.23)],.008,IRON,7)
        q = -.76
        for w,h,d,t in ((.20,.26,.20,'8c4230'),(.20,.26,.20,'4d5f58'),(.20,.22,.20,'c9b98e')): r.lathe('gloss',q+.10,2.006,.14,[(.001,0),(.092,.001),(.094,.008),(.094,h-.03),(.098,h-.028),(.098,h),(.001,h+.004)],t,26); r.box('paper',q+.10,2.06,.236,.09,.08,.002,'e0d6b8',0); q += .225
        for i in range(6): y = 2.006+.048*(1 if i<4 else 2.6)-.01; x = .02+.085*(i if i<4 else i-3.5); r.tube('paper',[(x,y-.012,.02),(x,y-.012,.27)],.040,['d9cfb2','c9bd98','e2dac2'][i%3],16,caps=True)
        r.wear = .5; r.box('carton',.60,2.006,.14,.32,.20,.24,'9a8a72',.006,'y'); r.wear = 0.; r.box('paint',.60,2.207,.14,.05,.0015,.242,'c8b07a',0)
    # 창고 뒷벽: 배달 달력, 빗자루와 쓰레받기
    with r.place(3.86,0,BACK1,180):
        r.thin = True; r.face('pic',(-.13,1.36,.004),(.27,0,0),(0,.378,0),uv=at['calendar']); r.face('pic',(.20,1.50,.004),(.20,0,0),(0,.15,0),uv=at['note']); r.thin = False
        r.tube('wood',[(.33,.30,.10),(.35,1.42,.035)],.012,PALE,9,caps=True)
        with r.place(.33,.02,.10,0,0,2):
            for i in range(26): c = (i%13-6)/6; r.tube('cloth',[(c*.022,.30,.012*(i//13)-.006),(c*.075,.13,.02*(i//13)-.01),(c*.115+g.uniform(-.006,.006),g.uniform(0,.02),.026*(i//13)-.012)],.0055,['b08d4e','c09a58','9c7a40'][i%3],5)
            for q in (.225,.265): r.box('cloth',0,q,0,.085-.6*(q-.225),.012,.040,'8c4230',.003)
    # 전선관과 스위치 상자, 두꺼비집
    r.tube('metal',[(3.60,HIGH-.02,BACK0+.022),(3.60,1.42,BACK0+.022)],.010,'8d938f',9)
    r.box('gloss',3.60,1.28,BACK0+.020,.075,.13,.040,'cfc8b4',.006,'z'); r.box('gloss',3.60,1.325,BACK0+.044,.022,.040,.010,'8f8a7c',.002)
    with r.place(S0,0,9.13,90): r.box('wood',0,1.66,.012,.36,.46,.024,'6f5840',.004,'z'); r.box('gloss',0,1.74,.060,.27,.31,.075,'c4bfae',.012); r.box('gloss',0,1.78,.100,.10,.09,.012,'2a2724',.003); r.tube('metal',[(0,2.05,.045),(0,HIGH-.02,.045)],.013,'8d938f',9); r.box('paper',.0,1.95,.0985,.18,.05,.001,'e6dfca',0)
    # 얇은 서까래
    for x in np.linspace(S0+.30,S1-.30,8): r.box('wood',x,HIGH-.055,(BACK0+BACK1)/2,.05,.055,BACK1-BACK0,'5d4835',.003,'zZY',grain='z')
    # 바닥에 흘린 콩
    for i in range(46):
        a = g.uniform(0,6.28); d = .30+.34*g.random()**2; c = (3.27,6.42) if i<30 else (S1-.36,7.9); x,z = c[0]+d*np.cos(a),c[1]+d*np.sin(a)
        if S0<x<S1-.04 and BACK0+.03<z<BACK1: r.lathe('gloss',x,.0,z,[(.001,0),(.006,.002),(.006,.005),(.001,.007)],['3a2114','4c2c18'][i%2],6)


def bean(r,x,y,z,yaw,tilt,k,tint):
    """볶은 콩 한 알. 등은 둥글고 배에는 어두운 골이 있다."""
    with r.place(x,y,z,yaw,tilt):
        a,b = np.meshgrid(np.linspace(-1,1,6),np.array([-1,-.62,-.16,0,.16,.62,1.])); lon,lat = a*np.sqrt(1-b*b/2),b*np.sqrt(1-a*a/2); up = np.sqrt(np.clip(1-lon**2-lat**2,0,1))
        groove = np.exp(-(b/.13)**2)*(1-a**4); q = np.stack([lon*.0098*k,(up*.0058-groove*.0016)*k,-lat*.0070*k],-1); n = np.stack([lon,up+.15,-lat],-1); n /= np.linalg.norm(n,axis=2,keepdims=True)
        r.grid('bean',q,n,np.stack([a,b],-1)*.01,tint,.4,shade=1-.72*groove)


def roaster(r):
    """작은 볶는 기계. 몸통은 칠한 쇠, 앞판은 그은 놋쇠, 깔때기와 연통은 함석이다."""
    ring = lambda x,y0,k,n=57: np.stack([0*(b:=np.linspace(0,2*np.pi,n))+x,y0+k*np.cos(b),k*np.sin(b)],1)
    with r.place(2.75,0,6.42,0):
        with r.old(.62):
            r.box('enamel',0,0,0,.70,.05,.50,'474b4a',.008,'y')
            for sx in (-1,1):
                r.box('enamel',sx*.27,.05,0,.05,.62,.36,'474b4a',.007,'yY')
                for sz in (-1,1): r.tube('iron',[(sx*.302,.62,sz*.13),(sx*.310,.62,sz*.13)] if sx>0 else [(sx*.310,.62,sz*.13),(sx*.302,.62,sz*.13)],.011,'8b8a84',6,caps=True)
            # 몸통. 이음 띠 둘과 리벳
            r.tube('enamel',np.stack([np.linspace(-.27,.27,7),0*np.arange(7)+.92,0*np.arange(7)],1),.25,'465650',64,caps=True,density=1.6)
        with r.old(.55):
            for q in (-.27,-.09,.09,.27): r.tube('iron',ring(q,.92,.2505),.008 if abs(q)>.2 else .0045,'77756e',7)
            for q in (-.075,.105):
                for i in range(18): c = 2*np.pi*(i+.5)/18; r.disc('iron',(q,.92+.2518*np.cos(c),.2518*np.sin(c)),(0,np.cos(c),np.sin(c)),.0052,'9a9890',7)
            # 앞판: 둥근 테, 나사 여덟, 들여다보는 유리와 테, 콩을 쏟는 뚜껑과 손잡이
            r.tube('iron',[(.27,.92,0),(.292,.92,0),(.30,.92,0)],[.202,.202,.194],'82704a',64,caps=True,density=1.6)
            for i in range(8): c,k = .177*np.cos(np.pi*(i+.5)/4),.177*np.sin(np.pi*(i+.5)/4); r.tube('iron',[(.299,.92+c,k),(.308,.92+c,k)],.009,'a5a196',6,caps=True,density=.5)
            r.tube('iron',ring(.304,.985,.050,33),.007,'a38a50',8); r.tube('lens',[(.298,.985,0),(.304,.985,0)],.046,'171310',28,caps=True)
            r.box('iron',.309,.775,0,.018,.085,.13,'5a5954',.004); r.tube('iron',[(.302,.868,-.05),(.302,.868,.05)],.008,'77756e',10,caps=True); r.tube('iron',[(.315,.835,0),(.350,.845,0),(.385,.835,0)],.006,'6a6862',8,caps=True)
        with r.old(.5): r.tube('wood',[(.380,.836,0),(.395,.832,0),(.435,.824,0),(.452,.820,0)],[.010,.014,.015,.009],'5a3b28',16,caps=True)
        # 온도계
        r.tube('iron',[(.10,1.165,.02),(.10,1.235,.05)],.007,'8b8a84',9); r.tube('iron',[(.10,1.262,.040),(.10,1.270,.072)],.042,'a5a196',28,caps=True); r.disc('paint',(.10,1.2705,.0735),(0,.24,.97),.036,'e6dfca',24); r.tube('metal',[(.10,1.2708,.0745),(.118,1.289,.071)],.0014,'a8382c',5)
        with r.old(.35): r.lathe('iron',-.05,1.155,0,[(.052,0),(.055,.012),(.050,.020),(.060,.06),(.115,.165),(.170,.262),(.176,.268),(.180,.274),(.175,.279),(.168,.270),(.112,.166),(.048,.05)],'868a89',56,density=1.5)
        with r.old(.30): r.lathe('iron',.52,.44,0,[(.001,0),(.200,.004),(.212,.014),(.224,.092),(.230,.098),(.226,.103),(.218,.098),(.205,.018)],'8e9290',56)
        # 식히는 그릇의 볶은 콩. 바탕 더미 위에 낱알을 얹는다.
        r.lathe('leather',.52,.462,0,[(.205,0),(.16,.012),(.09,.024),(.001,.030)],'1d150f',40); g = np.random.default_rng(9)
        r.decal = True
        for _ in range(520):
            q,a = .194*np.sqrt(g.random()),g.uniform(0,6.28); bean(r,.52+q*np.cos(a),.463+.031*(1-(q/.21)**2),q*np.sin(a),g.uniform(0,360),g.uniform(-28,28),g.uniform(.88,1.15),['4a3626','3d2c20','56402d','33261c'][int(g.integers(4))])
        r.decal = False
        # 젓는 날개
        with r.old(.4): r.tube('iron',[(.52,.46,0),(.52,.548,0)],.010,'8b8a84',12,caps=True); r.tube('iron',[(.36,.512,.05),(.52,.530,0),(.68,.512,-.05)],.006,'8b8a84',8,caps=True); r.tube('enamel',[(.52,0,0),(.52,.44,0)],.03,'474b4a',14); r.lathe('enamel',.52,0,0,[(.11,0),(.11,.012),(.04,.028),(.03,.04)],'474b4a',24)
        with r.old(.7):
            pipe = [(-.30,1.08,-.10),(-.36,1.17,-.14),(-.40,1.27,-.17),(-.42,1.38,-.18),(-.42,1.9,-.18),(-.42,2.4,-.18),(-.42,HIGH,-.18)]; r.tube('iron',pipe,.05,'74787a',24,density=1.4)
            for y in (1.42,2.16): r.tube('iron',[(-.42,y,-.18),(-.42,y+.018,-.18)],.0535,'868a88',24,caps=True)
        r.solid(-.48,-.30,.76,.30)


def apron(r,c,tint,seed):
    """걸어 둔 앞치마. 목끈에서 모인 주름이 아래로 벌어지고, 가장자리는 두 겹으로 접혀 있다."""
    g = np.random.default_rng(seed); f = g.uniform(0,6.28,6); rows,cols = 46,57; b,h = np.meshgrid(np.linspace(-1,1,cols),np.linspace(0,1,rows)); k = np.clip((.80-h)/.26,0,1); k = k*k*(3-2*k)
    wide = .078+.092*k; low = np.clip(1-h,0,1)**.8
    phase = b*(5.4+.8*np.sin(f[0]))+.55*np.sin(2.1*h+f[1])+.35*np.sin(b*3+f[2]); wave = np.sin(phase); wave = wave*(1.12-.12*wave*wave)
    z = .040+.022*wave*(.25+.75*low)*(.40+.60*k)+.006*np.sin(b*13+4*h+f[3])*low+.010*np.sin(6*h+f[4])*np.exp(-((h-.62)/.18)**2)*(1-b*b)-.016*np.abs(b)**4*k
    y = .84+.63*h-.006*wave*(1-h)**3-.012*np.sin(b*2+f[5])*(1-h)**2-.030*(1-b*b)*(h>.93)*(h-.93)/.07
    x = c+b*wide+.010*np.cos(phase)*low+.012*np.sin(3*h+f[1])*(1-h); p = np.stack([x,y,z.clip(.010)],-1); du = np.gradient(p,axis=1); dv = np.gradient(p,axis=0); n = np.cross(du,dv); n /= np.linalg.norm(n,axis=2,keepdims=True)
    uv = np.stack([b*.19,h*.63],-1); hem = np.maximum.reduce([(np.abs(b)>.90)*1.,(h<.045)*1.,(h>.965)*1.]); stitch = ((np.abs(np.abs(b)-.89)<.02)|(np.abs(h-.05)<.012)); shade = 1-.10*hem-.20*stitch
    fade = .5+.5*wave; shade = shade*(.90+.16*fade)
    with r.old(.35):
        r.grid('canvas',p,n,uv,tint,2.6,shade=shade); r.grid('canvas',(p-n*.0045)[:,::-1],-n[:,::-1],uv[:,::-1],tint,1.,shade=.8*shade[:,::-1])
        for line,nn in ((p[0],n[0]),(p[-1,::-1],n[-1,::-1]),(p[::-1,0],n[::-1,0]),(p[:,-1],n[:,-1])):       # 천의 두께
            strip = np.stack([line-nn*.0045,line+nn*.0004]); way = np.cross(nn,np.gradient(line,axis=0)); way /= -np.linalg.norm(way,axis=1,keepdims=True); r.thin = True; r.grid('canvas',strip,np.stack([way,way]),np.stack([np.stack([np.arange(len(line))*.01,0*line[:,0]+q],1) for q in (0,.005)]),tint,1.); r.thin = False
        # 주머니
        i0,i1,j0,j1 = 14,28,15,42; q = p[i0:i1,j0:j1]+n[i0:i1,j0:j1]*.006; q[-1] += n[i1-1,j0:j1]*.007; m = shade[i0:i1,j0:j1].copy(); m[-2:] *= .86; m[:,[1,-2]] *= .80; m[1] *= .80; r.grid('canvas',q,n[i0:i1,j0:j1],uv[i0:i1,j0:j1],tint,2.6,shade=m)
        for line,back in ((q[-1,::-1],p[i1-1,j0:j1][::-1]),(q[::-1,0],p[i0:i1,j0][::-1]),(q[:,-1],p[i0:i1,j1-1]),(q[0],p[i0,j0:j1])): r.thin = True; r.grid('canvas',np.stack([back,line]),np.broadcast_to((0,.7,.7),(2,len(line),3)),np.stack([np.stack([np.arange(len(line))*.01,0*line[:,0]+v],1) for v in (0,.006)]),tint,1.,shade=.62); r.thin = False
        # 목끈과 허리끈
        for e in (-1,1):
            r.tube('canvas',[(p[-1,(0 if e<0 else -1),0]-e*.012,1.462,.040),(c+e*.040,1.515,.052),(c+e*.012,1.553,.056),(c,1.560,.056)],.0055,tint,7)
            o = p[29,0 if e<0 else -1]+[0,0,.012]; r.tube('canvas',[o-[e*.008,0,0],o+[e*.012,-.05,.010],o+[e*.006,-.17,.016],o+[e*.016,-.31-.05*e,.012]],[.0055,.005,.005,.006],tint,6,caps=True)


def store(r,at):
    """창고. 볶는 기계와 콩 자루, 부품 상자"""
    rng = np.random.default_rng(31)
    def rack(x,z,yaw,w,d=.42,h=2.1,seed=0):
        g = np.random.default_rng(seed)
        with r.place(x,0,z,yaw):
            for sx in (-1,1):
                for sz in (-1,1): r.wear = .55; r.box('enamel',sx*(w/2-.02),0,sz*(d/2-.02),.036,h,.036,'6a7270',.002,'y',grain='y')
            for y in (.12,.64,1.16,1.68):
                r.wear = .5; r.box('enamel',0,y,0,w,.026,d,'757d7a',.003); r.wear = 0.; q = -w/2+.04
                while q<w/2-.24:
                    k = g.uniform(.24,.42); k = min(k,w/2-.04-q); t = g.uniform(.20,.42); r.wear = [.15,.45,.8,.3,.6][int(g.integers(5))]; r.box('carton',q+k/2,y+.026,(o:=g.uniform(-.02,.02)),k-.012,t,d-.08,['b79a72','8c7a60','a59c8b','cbc6b6','5f7072','75664f','b8a98a','7d8478'][int(g.integers(8))],.006,'y'); r.wear = 0.
                    # 가운데로 만나는 뚜껑과 붙인 테이프, 손잡이 구멍
                    m = q+k/2; e = o+d/2-.040; r.decal = True; r.face('paper',(m-.023,y+.026+t*.70,e+.0012),(.046,0,0),(0,t*.30-.004,0),'c8b07a'); r.face('paper',(m-.04,y+.026+t*.42,e+.0012),(.08,0,0),(0,.022,0),'2a2119') if t>.30 else None
                    if g.random()<.6: r.face('pic',(q+k/2-.07,y+.045,e+.0018),(.14,0,0),(0,.079,0),uv=at[['parts','lens','bean'][int(g.integers(3))]])
                    r.decal = False
                    q += k
            r.solid(-w/2,-d/2,w/2,d/2)
    rack(S0+.24,7.75,90,2.2,seed=1); rack(2.55,BACK1-.24,180,1.3,seed=2)
    roaster(r)
    # 콩 자루. 무게로 아래가 퍼지고 노끈으로 묶은 목에 주름이 모인다.
    for k,(x,z,s,a) in enumerate(((S0+.36,6.24,1.,10),(S1-.36,8.15,1.,50),(S1-.33,7.60,.85,-15))): sack(r,at,x,z,s,a,40+k)
    r.wear = .8
    for q in (-.62,-.44,-.26,-.08): r.box('wood',S1+q,.012,7.87,.13,.016,1.10,['8a7d68','968566','7f735f','8d8068'][int(-q*10)%4],.003,grain='z')
    r.solid(S1-.69,7.32,S1,8.42)
    for q in (7.42,8.32): r.box('wood',S1-.35,0,q,.68,.014,.07,'776b58',.002)
    r.wear = .55
    # 벽에 세운 사다리와 삼각대, 양동이
    for s in (-.17,.17): r.box('wood',S1-.10,0,6.55+s,.05,2.2,.035,'b8a078',.003,'y',grain='y')
    for i in range(6): r.box('wood',S1-.10,.30+.34*i,6.55,.035,.03,.32,'a89272',.003,grain='z')
    r.wear = 0.
    r.solid(S1-.16,6.32,S1,6.78)
    for k,x in enumerate((3.25,3.42)):
        for j in (-1,0,1): r.tube('metal',[(x+.03*j,0,BACK1-.22+.02*j),(x,1.0-.1*k,BACK1-.05)],.009,IRON,7,caps=True)
        r.box('metal',x,.98-.1*k,BACK1-.06,.07,.05,.07,IRON,.004)
    r.solid(3.18,BACK1-.28,3.52,BACK1)
    with r.old(.45): r.lathe('iron',4.02,0,BACK1-.26,[(.108,0),(.112,.012),(.140,.255),(.146,.262),(.143,.268),(.136,.258),(.106,.014),(.001,.012)],'868a89',40,density=1.5); b = np.linspace(-.15,np.pi+.15,17); r.tube('iron',np.stack([4.02+.142*np.cos(b),.255-.03*np.sin(b)+0*b,BACK1-.26+.150*np.sin(b)],1),.0035,'77756e',6); r.solid(3.87,BACK1-.42,4.17,BACK1)


def panes(r):
    r.object = 'frost'; tint = 'e9e4d2'
    a,b = GATE; r.face('frost',(a+.10,.52,.12),(b-a-.2,0,0),(0,.48,0),tint); r.face('frost',(a+.10,1.05,.12),(b-a-.2,0,0),(0,.93,0),tint); r.face('frost',(a-.03,2.10,.12),(b-a+.06,0,0),(0,.34,0),tint)
    r.face('frost',(.98,.88,Z0-.13),(2.14,0,0),(0,1.26,0),tint); r.face('frost',(X0-.10,.91,HATCH[1]+.04),(0,0,HATCH[0]-HATCH[1]-.08),(0,1.23,0),tint)
    # 밝은 창 둘레에 번지는 빛. uv 는 창 가운데에서 잰 거리(창 반쪽이 1)이고, 창 밖으로 M 만큼 넓게 편다
    M = .34
    for o,du,w,y,h in (((a+.10,0,Z0+.05),(1,0,0),b-a-.2,.52,1.46),((.98,0,Z0+.06),(1,0,0),2.14,.88,1.26),((X0+.05,0,HATCH[1]+.04),(0,0,-1),HATCH[1]-HATCH[0]+.08,.91,1.23)):
        du = np.array(du,float); s,t = 1+2*M/w,1+2*M/h
        r.face('veil',np.array(o)-du*M+(0,y-M,0),du*(w+2*M),(0,h+2*M,0),uv=(-s,-t,s,t))
    r.object = 'room'


def build(r,at):
    shell(r,at)
    with r.old(.18): openings(r,at)
    counter(r,at)
    with r.old(.24): backbar(r,at); shelves(r,at)
    walls(r,at); store(r,at); lived(r,at); panes(r); lights = lamps(r)
    a,b = GATE
    # 젖빛 유리는 바깥 빛을 고르게 퍼뜨린다. 진열장 뒤와 차양 밑은 그만큼 어둡다.
    lights += [dict(kind=3,o=(a+.10,.52,.122),u=(b-a-.2,0,0),v=(0,1.46,0),n=(0,0,1),rgb=(.42,.44,.46)),dict(kind=3,o=(a,2.14,.122),u=(b-a,0,0),v=(0,.26,0),n=(0,0,1),rgb=(.30,.31,.33)),
               dict(kind=3,o=(1.02,.92,Z0-.098),u=(2.06,0,0),v=(0,1.18,0),n=(0,0,1),rgb=(.20,.205,.21)),dict(kind=3,o=(X0-.098,.95,HATCH[0]),u=(0,0,HATCH[1]-HATCH[0]),v=(0,1.15,0),n=(1,0,0),rgb=(.40,.42,.45))]
    walls_ = [(X0-.2,Z0-.1,3.40,Z0),(4.40,Z0-.1,X1+.1,Z0),(3.3,-.1,3.40,Z0),(4.40,-.1,4.5,Z0),(3.3,0,4.5,.10),(X0-.1,Z0,X0,Z1),(X1,Z0,X1+.1,TURN),(X1,TURN-.1,NOOK,TURN),(NOOK,TURN,NOOK+.1,Z1),(X0,Z1,PASS[0],BACK0),(PASS[1],Z1,NOOK,BACK0),
              (S0-.1,BACK0,S0,BACK1),(S1,BACK0,S1+.1,BACK1),(S0,BACK1,S1,BACK1+.1)]
    facts = dict(kind='shop',top=TOP,boxes=[[X0,Z0,NOOK,Z1],[S0,Z1,S1,BACK1]],nook=[3.3,2.31,7.55,1],hatch=[HATCH[0]+.02,.97,HATCH[1]-.02,2.06],wins=[[1.02,.94,3.08,2.06],[GATE[0]+.10,.52,GATE[1]-.10,1.98]],warm=WARM,bulbs=[[2.72,1.79,1.80],[2.72,1.79,2.72],[2.72,1.79,3.64],[4.15,2.17,1.75],[4.75,2.17,3.75],[1.65,2.21,4.35]],
                 walls=[[round(float(v),3) for v in w] for w in walls_],switches=[],tube=[1.,1.,1.],safe=[1.,.80,.56],lamps='on',closed=True)
    # 볕 줄기와 먼지(HareBeam), 바에 놓인 두 잔의 김
    facts['beams'] = [dict(at=[X0-.08,.93,HATCH[1]],u=[0,0,round(HATCH[0]-HATCH[1],3)],v=[0,1.2,0],way=(GLOW*2.5).round(3).tolist(),panes=[4,2],dense=.036,dust=420,bright=4.0)]
    facts['steam'] = [[2.865,1.035,3.66],[2.865,1.035,3.47]]
    facts['probe'] = [[3.55,1.35,2.9,TOP],[3.45,1.35,7.45,HIGH]]     # 방이 비친 모습을 찍는 자리와 천장 높이
    return lights,facts
