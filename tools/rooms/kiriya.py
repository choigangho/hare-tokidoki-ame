"""霧屋. 중고 카메라와 서서 마시는 커피 가게, 뒤쪽 창고까지.

B2492 의 북동쪽 앞면(Kiriya.gd)이 z=0 이다. x 는 진열장 왼쪽 끝에서 문 쪽으로, z 는 안쪽으로.
문과 커피 창은 바깥에 그려진 자리에 맞춘다. 뒷문은 B2491 의 도로 쪽 골함석 문이다.
"""
import numpy as np
from science import stool

SUN = (0,1,0)
X0,X1,Z0,Z1 = .85,4.85,.28,5.10        # 가게
NOOK = 5.90; TURN = 2.35                # 오른쪽 안으로 꺾인 칸
S0,S1,BACK0,BACK1 = 1.45,5.15,5.86,9.40 # 창고
TOP,HIGH = 2.62,2.95
GATE = (3.40,4.40)                      # 앞문
PASS = (3.72,4.66)                      # 가게와 창고 사이
REAR = (4.34,5.06)                      # 뒷문
HATCH = (1.38,3.88)                     # 커피 창
WALL,WAIN,BEAM,OAK,WALNUT,PALE = 'd3c2a0','5e4230','4a3527','a87b4a','6d4a30','c09a68'
TIN,IRON,BRASS = '8d938f','3a3d3d','b08d4e'


def wall(r,a,b,top,holes=(),low=WAIN,high=WALL,rail=.95,panel=True):
    """a 에서 b 로 선 벽. 방 안에서 볼 때 오른쪽이 a 다. holes 는 a 에서 잰 (시작, 끝, 아래, 위) m."""
    a,b = np.array(b,float),np.array(a,float); L = np.linalg.norm(b-a); d = np.array([(b-a)[0]/L,0,(b-a)[1]/L]); o = np.array([a[0],0,a[1]]); inside = np.cross(d,(0,1,0))
    holes = [(L-e,L-s,y0,y1) for s,e,y0,y1 in holes]
    def part(s,e,y0,y1):
        for c,f,mat,tint in ((y0,min(y1,rail),'wood' if panel else 'plaster',low),(max(y0,rail),y1,'plaster',high)):
            if e-s>1e-4 and f-c>1e-4:
                if mat=='wood':
                    n = max(1,round((e-s)/.115))
                    for i in range(n): r.face(mat,o+d*(s+(e-s)*i/n)+[0,c,0],d*(e-s)/n,(0,f-c,0),low if i%3 else '654935',uv=(i*.37,c+(f-c)*.3,i*.37+(f-c)*.3,c))
                else: r.face(mat,o+d*s+[0,c,0],d*(e-s),(0,f-c,0),tint,shift=(s,c))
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
    r.face('plank',(X0,0,Z1),(X1-X0,0,0),(0,0,Z0-Z1),'6f4c30'); r.face('plank',(X1,0,Z1),(NOOK-X1,0,0),(0,0,TURN-Z1),'6f4c30')
    r.face('plank',(GATE[0],0,Z0),(GATE[1]-GATE[0],0,0),(0,0,-Z0),'6f4c30')
    r.face('slab',(PASS[0],0,BACK0),(PASS[1]-PASS[0],0,0),(0,0,Z1-BACK0),'8b8880'); r.face('slab',(S0,0,BACK1),(S1-S0,0,0),(0,0,BACK0-BACK1),'8b8880')
    r.face('plaster',(X0,TOP,Z0),(X1-X0,0,0),(0,0,Z1-Z0),'cdbd9d',density=.7); r.face('plaster',(X1,TOP,TURN),(NOOK-X1,0,0),(0,0,Z1-TURN),'cdbd9d',density=.7)
    r.face('wood',(S0,HIGH,BACK0),(S1-S0,0,0),(0,0,BACK1-BACK0),'6b4f38',density=.7)
    # 벽. 방 안에서 볼 때 오른쪽에서 왼쪽으로
    wall(r,(X1,Z0),(X0,Z0),TOP,[(X1-GATE[1],X1-GATE[0],0,2.40),(X1-3.08,X1-1.02,.92,2.10)])
    wall(r,(X0,Z0),(X0,Z1),TOP,[(HATCH[0]-Z0,HATCH[1]-Z0,.95,2.10)])
    wall(r,(X0,Z1),(NOOK,Z1),TOP,[(PASS[0]-X0,PASS[1]-X0,0,2.05)])
    wall(r,(NOOK,Z1),(NOOK,TURN),TOP); wall(r,(NOOK,TURN),(X1,TURN),TOP); wall(r,(X1,TURN),(X1,Z0),TOP)
    grey = dict(low='85827a',high='a39f95',panel=False)
    wall(r,(S1,BACK0),(S0,BACK0),HIGH,[(S1-PASS[1],S1-PASS[0],0,2.05)],**grey); wall(r,(S0,BACK0),(S0,BACK1),HIGH,**grey)
    wall(r,(S0,BACK1),(S1,BACK1),HIGH,[(REAR[0]-S0,REAR[1]-S0,0,2.06)],**grey); wall(r,(S1,BACK1),(S1,BACK0),HIGH,**grey)
    # 문과 창의 두께
    for z0,z1,a,b,top in ((0,Z0,*GATE,2.40),(Z1,BACK0,*PASS,2.05),(BACK1,BACK1+.16,*REAR,2.06)):
        r.face('wood',(a,0,z1),(0,0,z0-z1),(0,top,0),WAIN); r.face('wood',(b,0,z0),(0,0,z1-z0),(0,top,0),WAIN); r.face('wood',(a,top,z0),(b-a,0,0),(0,0,z1-z0),WAIN)
    r.face('wood',(X0-.14,.95,HATCH[0]),(.14,0,0),(0,1.15,0),WAIN); r.face('wood',(X0,.95,HATCH[1]),(-.14,0,0),(0,1.15,0),WAIN); r.face('wood',(X0-.14,2.10,HATCH[0]),(.14,0,0),(0,0,HATCH[1]-HATCH[0]),WAIN)
    r.face('worn',(X0-.14,.95,HATCH[1]),(.14,0,0),(0,0,HATCH[0]-HATCH[1]),OAK)
    # 들보
    for z in (1.55,3.05,4.55): r.box('wood',(X0+(NOOK if z>TURN else X1))/2,TOP-.16,z,(NOOK if z>TURN else X1)-X0,.16,.13,BEAM,.008,'xXY')
    for x in (2.7,3.95): r.box('wood',(S0+S1)/2,HIGH-.15,BACK0+x-2.0,S1-S0,.15,.11,'57412f',.006,'xXY')
    r.box('wood',X1,0,TURN,.12,TOP,.12,BEAM,.006,'yY',grain='y')
    frame(r,sum(GATE)/2,0,Z0,GATE[1]-GATE[0],2.40,180,sill=False); frame(r,sum(PASS)/2,0,Z1,PASS[1]-PASS[0],2.05,180,sill=False); frame(r,sum(PASS)/2,0,BACK0,PASS[1]-PASS[0],2.05,0,sill=False,tint='57412f')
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
        for s in (-1,1): r.box('wood',q+s*.243,.92,Z0-.10+k,.035,1.18,.028,OAK,.003,grain='y')
        for y in (.92,1.31,1.70,2.065): r.box('wood',q,y,Z0-.10+k,.46,.03,.022,OAK,.002)
    r.box('worn',2.05,.88,Z0-.07,2.10,.04,.22,OAK,.004)
    # 커피 창의 틀 넷
    for i in range(5): r.box('wood',X0-.10,.95,HATCH[0]+.02+(HATCH[1]-HATCH[0]-.04)*i/4,.035,1.15,.045,'7b5233',.003,grain='y')
    for y in (.95,1.52,2.06): r.box('wood',X0-.10,y,sum(HATCH)/2,.030,.04,HATCH[1]-HATCH[0],'7b5233',.003,grain='z')
    # 뒷문. 골함석을 댄 나무 문이라 안쪽에는 널과 가로대가 보인다.
    a,b = REAR; z = BACK1+.09
    for i in range(6): r.box('wood',a+(b-a)*(i+.5)/6,.01,z,(b-a)/6-.004,2.03,.022,['8a7156','7c654c','947a5c'][i%3],.002,grain='y')
    for y in (.32,1.02,1.72): r.box('wood',(a+b)/2,y,z-.022,b-a-.03,.09,.024,'6f5840',.003)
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
        r.box('worn',0,.93,0,L+.06,.045,.62,'9a6b40',.010); r.box('wood',0,0,-.02,L-.06,.08,.46,'33261d',.003,'yY')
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
        register(r,.86,.975,-.06)
        # 잔 둘, 설탕, 설거지 전의 잔받침
        for q,d in ((-.95,.12),(-.72,.17)): cup(r,q,.975,d,'e8e0cc',True)
        r.lathe('clear',-1.16,.975,.10,[(.034,0),(.036,.01),(.036,.075),(.030,.09)],'dfe6e2',14); r.lathe('paint',-1.16,.978,.10,[(.031,0),(.031,.05),(.001,.052)],'efe9da',12); r.lathe('steel',-1.16,1.065,.10,[(.032,0),(.030,.016),(.006,.026),(.001,.034)],'a9aca8',14)
        r.box('wood',.30,.975,.16,.26,.012,.18,WALNUT,.003); r.box('leather',.30,.987,.16,.24,.003,.16,'4a332a',.001)
        # 필름 상자를 세워 둔 작은 진열대
        with r.place(.36,.975,-.16): 
            for k in range(3): r.box('wood',0,.05*k,-.045*k,.46,.05+.0,.06,PALE,.003); r.face('pic',(-.21,.05*k+.05,.028-.045*k),(.42,0,0),(0,.075,0),uv=at['films']); r.box('paint',0,.05*k+.05,.006-.045*k,.42,.075,.04,'c9b98e',.001,'zy')
    r.solid(x-.31,z0-.03,x+.31,z1+.03)


def cup(r,x,y,z,tint,full=False):
    r.lathe('gloss',x,y,z,[(.001,0),(.045,.001),(.072,.010),(.074,.013),(.045,.006),(.001,.006)],tint,18)
    r.lathe('gloss',x,y+.007,z,[(.022,0),(.024,.004),(.036,.030),(.040,.060),(.037,.060),(.033,.030),(.020,.008),(.001,.008)],tint,18)
    if full: r.disc('water',(x,y+.055,z),(0,1,0),.0355,'2a170d',16)
    a = np.linspace(-1.3,1.3,8); r.tube('gloss',np.stack([x+.036+.020*np.cos(a),y+.036+.020*np.sin(a),0*a+z],1),.0042,tint,7)


def register(r,x,y,z):
    """기계식 금전 등록기"""
    with r.place(x,y,z,180):
        r.box('gloss',0,0,0,.40,.13,.40,'5c4a3a',.010); r.box('steel',0,.035,.203,.34,.07,.006,BRASS,.002); r.box('gloss',0,.13,-.05,.38,.17,.24,'4d5f58',.022); r.box('gloss',0,.30,-.09,.32,.10,.12,'4d5f58',.018); r.box('lens',0,.325,-.029,.25,.05,.004,'1e2624',.001)
        for i in range(5):
            for j in range(4): r.lathe('gloss',-.13+.055*i,.135+.036*j,.10-.022*j,[(.006,0),(.006,.02),(.012,.022),(.012,.028),(.001,.030)],'e4dcc6' if i<4 else 'a8483e',9)
        r.tube('steel',[(-.205,.18,-.03),(-.245,.20,.0),(-.245,.32,.05)],.008,'b2b7b4',8); r.lathe('gloss',-.245,.315,.05,[(.001,0),(.016,.01),(.016,.03),(.001,.04)],'2a2724',10)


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
    r.lathe('steel',x,y,z,[(.001,0),(.078,.001),(.084,.012),(.078,.07),(.052,.115),(.036,.122),(.036,.130),(.010,.138),(.010,.150),(.001,.152)],tint,22)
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
        for i,(w,h) in enumerate(((.34,.22),(.30,.16),(.38,.26))): r.box('card',-.52+i*.50,2.07,-.02,w,h,.28,['b08d5e','a98a60','9c8a68'][i],.005,'y'); r.face('pic',(-.60+i*.50,2.10,.122),(.16,0,0),(0,.09,0),uv=at[['lens','parts','lens'][i]])
    r.solid(X1-.37,z0,X1,z1)
    # 필름 냉장고
    with r.place(NOOK-.31,0,TURN+.36,-90):
        r.box('gloss',0,.04,0,.56,1.52,.56,'d6d4c8',.020); r.box('paint',0,0,-.02,.50,.04,.48,'2a2724',.003,'yY'); r.box('gloss',0,1.42,.282,.54,.12,.012,'467080',.004); r.face('pic',(-.20,1.435,.290),(.40,0,0),(0,.0875,0),uv=at['cold'])
        r.box('paint',0,.16,.281,.46,1.20,.004,'22302f',.002); 
        for j in range(4):
            y = .22+j*.29; r.box('steel',0,y-.01,.286,.44,.008,.004,'b2b7b4',.001); r.face('pic',(-.21,y,.2845),(.42,0,0),(0,.079,0),uv=at['films'])
            if j%2: r.face('pic',(-.21,y+.079,.2843),(.42,0,0),(0,.079,0),uv=at['films'])
        r.face('glass',(-.235,.165,.292),(.47,0,0),(0,1.19,0),'ffffff'); r.tube('steel',[(-.25,.70,.285),(-.25,.70,.315),(-.25,.98,.315),(-.25,.98,.285)],.008,'b2b7b4',8)
        r.box('card',.08,1.56,-.05,.34,.20,.30,'a98a60',.005,'y')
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
        for i in range(3): r.box('card',-.45+i*.46,.24,0,.38,.24+.05*(i%2),.36,['b08d5e','9c8a68','a5835a'][i],.005,'y'); r.face('pic',(-.54+i*.46,.30,.182),(.18,0,0),(0,.10,0),uv=at[['parts','lens','parts'][i]])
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
    for z,a in ((2.05,12),(3.05,40)): stool(r,3.34,z,a,.12); r.lathe('metal',3.34,.0,z,[(.16,0),(.16,.012),(.02,.03),(.02,.13)],IRON,16); r.solid(3.18,z-.15,3.50,z+.15)
    # 우산통
    r.lathe('gloss',4.62,0,.46,[(.10,0),(.115,.46),(.122,.47),(.108,.46),(.094,.02),(.001,.02)],'5f7f7a',18); r.solid(4.48,.30,4.78,.60)
    from science import umbrella
    umbrella(r,4.62,.03,.46,'2f4a5e'); pin('umbrella',4.63,1.02,Z0,.30,.07,0)
    # 문 앞 발판
    r.box('felt',3.9,.0,.66,.86,.014,.52,'5a4a3c',.004,'y')


def lamps(r):
    out = []
    def shade(x,y,z,group='tube0',s=1.,power=15.,tint='4d5f58'):
        r.tube('metal',[(x,TOP if group=='tube0' else HIGH,z),(x,y+.13*s,z)],.0035,'26241f',6); r.lathe('gloss',x,y,z,[(.150*s,0),(.142*s,.028*s),(.062*s,.092*s),(.030*s,.135*s),(.001,.137*s)],tint,24); r.thin = True; r.lathe('paint',x,y+.002,z,[(.001,.128*s),(.026*s,.126*s),(.058*s,.086*s),(.138*s,.024*s),(.146*s,.0)],'efe6cc' if group=='tube0' else '857d6c',24); r.thin = False
        r.lathe(group,x,y+.005,z,[(.001,0),(.024*s,.010),(.034*s,.034),(.024*s,.062),(.012*s,.085)],'ffffff',14)
        w = .10*s; kind = 1 if group=='tube0' else 2; c = np.array((1.,.74,.42))*power if kind==1 else (power,0,0)
        out.append(dict(kind=kind,o=(x-w,y-.004,z-w),u=(2*w,0,0),v=(0,0,2*w),n=(0,-1,0),rgb=c))
    for z in (1.80,2.72,3.64): shade(2.72,1.78,z)
    shade(4.15,2.16,1.75,power=11.,tint='8c4230'); shade(4.75,2.16,3.75,power=13.,tint='8c4230'); shade(1.65,2.20,4.35,s=.8,power=9.)
    shade(3.3,2.30,7.55,'safe',1.1,26.,'6d7672')
    return out


def store(r,at):
    """창고. 볶는 기계와 콩 자루, 부품 상자"""
    rng = np.random.default_rng(31)
    def rack(x,z,yaw,w,d=.42,h=2.1,seed=0):
        g = np.random.default_rng(seed)
        with r.place(x,0,z,yaw):
            for sx in (-1,1):
                for sz in (-1,1): r.box('metal',sx*(w/2-.02),0,sz*(d/2-.02),.036,h,.036,'6f7674',.002,'y',grain='y')
            for y in (.12,.64,1.16,1.68):
                r.box('metal',0,y,0,w,.026,d,'7d8481',.003); q = -w/2+.04
                while q<w/2-.24:
                    k = g.uniform(.24,.42); k = min(k,w/2-.04-q); t = g.uniform(.20,.42); r.box('card',q+k/2,y+.026,g.uniform(-.02,.02),k-.012,t,d-.08,['b08d5e','a5835a','9c8a68','6f7f82','c0a478'][int(g.integers(5))],.005,'y')
                    if g.random()<.6: r.face('pic',(q+k/2-.07,y+.07,d/2-.0155),(.14,0,0),(0,.079,0),uv=at[['parts','lens','bean'][int(g.integers(3))]])
                    q += k
            r.solid(-w/2,-d/2,w/2,d/2)
    rack(S0+.24,7.75,90,2.2,seed=1); rack(2.55,BACK1-.24,180,1.3,seed=2)
    # 작은 볶는 기계
    with r.place(2.75,0,6.42,0):
        r.box('metal',0,0,0,.70,.05,.50,IRON,.006,'y')
        for sx in (-1,1): r.box('metal',sx*.27,.05,0,.05,.62,.36,IRON,.005,'yY')
        r.tube('gloss',[(-.27,.92,0),(.27,.92,0)],.25,'3c4846',28,caps=True); r.tube('steel',[(.27,.92,0),(.30,.92,0)],.20,'9a8452',24,caps=True); r.tube('lens',[(.30,.96,0),(.304,.96,0)],.045,'171310',16,caps=True)
        r.lathe('steel',-.05,1.16,0,[(.05,0),(.06,.06),(.17,.26),(.18,.27)],'a9aca8',20); r.lathe('steel',.52,.44,0,[(.001,0),(.21,.01),(.22,.10),(.21,.10),(.20,.02)],'a9aca8',24); r.lathe('paint',.52,.47,0,[(.20,0),(.12,.022),(.001,.028)],'3a2114',18); r.tube('metal',[(.52,0,0),(.52,.44,0)],.03,IRON,10)
        r.tube('steel',[(-.30,1.08,-.10),(-.42,1.30,-.18),(-.42,HIGH,-.18)],.05,'8f9390',14)
        r.solid(-.48,-.30,.76,.30)
    # 콩 자루
    for x,z,s,a in ((S0+.34,6.24,1.,10),(S1-.34,8.15,1.,50),(S1-.30,7.62,.85,-15)):
        with r.place(x,0,z,a):
            t = np.linspace(0,2*np.pi,25); prof = [(.05,.0),(.23,.02),(.27,.16),(.26,.36),(.21,.50),(.12,.56),(.15,.64)]; p = np.array([[[q*s*np.cos(-k)*(1.12+.05*np.sin(3*k+j)),y*s,q*s*np.sin(-k)*(.86+.05*np.cos(4*k+j))] for k in t] for j,(q,y) in enumerate(prof)])
            n = np.cross(np.gradient(p,axis=1),np.gradient(p,axis=0)); n /= np.maximum(np.linalg.norm(n,axis=2,keepdims=True),1e-9); n[:,-1] = n[:,0]; r.grid('cloth',p,n,np.stack(np.meshgrid(t*.25,np.array(prof)[:,1]),-1),'a88a5c')
            r.face('pic',(-.10*s,.17*s,.262*s),(.20*s,0,0),(0,.113*s,0),uv=at['bean']); r.solid(-.28*s,-.25*s,.28*s,.25*s)
    # 벽에 세운 사다리와 삼각대, 양동이
    for s in (-.17,.17): r.box('wood',S1-.10,0,6.55+s,.05,2.2,.035,PALE,.003,'y',grain='y')
    for i in range(6): r.box('wood',S1-.10,.30+.34*i,6.55,.035,.03,.32,PALE,.003,grain='z')
    r.solid(S1-.16,6.32,S1,6.78)
    for k,x in enumerate((3.25,3.42)):
        for j in (-1,0,1): r.tube('metal',[(x+.03*j,0,BACK1-.22+.02*j),(x,1.0-.1*k,BACK1-.05)],.009,IRON,7,caps=True)
        r.box('metal',x,.98-.1*k,BACK1-.06,.07,.05,.07,IRON,.004)
    r.solid(3.18,BACK1-.28,3.52,BACK1)
    r.lathe('steel',4.02,0,BACK1-.26,[(.11,0),(.14,.26),(.148,.265),(.134,.255),(.106,.01),(.001,.01)],'8f9390',18); r.solid(3.87,BACK1-.42,4.17,BACK1)


def panes(r):
    r.object = 'frost'; tint = 'e9e4d2'
    a,b = GATE; r.face('frost',(a+.10,.52,.12),(b-a-.2,0,0),(0,.48,0),tint); r.face('frost',(a+.10,1.05,.12),(b-a-.2,0,0),(0,.93,0),tint); r.face('frost',(a-.03,2.10,.12),(b-a+.06,0,0),(0,.34,0),tint)
    r.face('frost',(.98,.88,Z0-.13),(2.14,0,0),(0,1.26,0),tint); r.face('frost',(X0-.10,.91,HATCH[1]+.04),(0,0,HATCH[0]-HATCH[1]-.08),(0,1.23,0),tint)
    r.object = 'room'


def build(r,at):
    shell(r,at); openings(r,at); counter(r,at); backbar(r,at); shelves(r,at); walls(r,at); store(r,at); panes(r); lights = lamps(r)
    a,b = GATE
    # 젖빛 유리는 바깥 빛을 고르게 퍼뜨린다. 진열장 뒤와 차양 밑은 그만큼 어둡다.
    lights += [dict(kind=3,o=(a+.10,.52,.122),u=(b-a-.2,0,0),v=(0,1.46,0),n=(0,0,1),rgb=(.42,.44,.46)),dict(kind=3,o=(a,2.14,.122),u=(b-a,0,0),v=(0,.26,0),n=(0,0,1),rgb=(.30,.31,.33)),
               dict(kind=3,o=(1.02,.92,Z0-.098),u=(2.06,0,0),v=(0,1.18,0),n=(0,0,1),rgb=(.20,.205,.21)),dict(kind=3,o=(X0-.098,.95,HATCH[0]),u=(0,0,HATCH[1]-HATCH[0]),v=(0,1.15,0),n=(1,0,0),rgb=(.40,.42,.45))]
    walls_ = [(X0-.2,Z0-.1,3.40,Z0),(4.40,Z0-.1,X1+.1,Z0),(3.3,-.1,3.40,Z0),(4.40,-.1,4.5,Z0),(3.3,0,4.5,.10),(X0-.1,Z0,X0,Z1),(X1,Z0,X1+.1,TURN),(X1,TURN-.1,NOOK,TURN),(NOOK,TURN,NOOK+.1,Z1),(X0,Z1,PASS[0],BACK0),(PASS[1],Z1,NOOK,BACK0),
              (S0-.1,BACK0,S0,BACK1),(S1,BACK0,S1+.1,BACK1),(S0,BACK1,S1,BACK1+.1)]
    facts = dict(kind='shop',top=TOP,boxes=[[X0,Z0,NOOK,Z1],[S0,Z1,S1,BACK1]],bulbs=[[2.72,1.79,1.80],[2.72,1.79,2.72],[2.72,1.79,3.64],[4.15,2.17,1.75],[4.75,2.17,3.75],[1.65,2.21,4.35]],
                 walls=[[round(float(v),3) for v in w] for w in walls_],switches=[],tube=[1.,1.,1.],safe=[1.,.72,.40],lamps='on',closed=True)
    return lights,facts
