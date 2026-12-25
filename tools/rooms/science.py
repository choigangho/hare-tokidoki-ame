"""지학실(사진부)과 앞 복도. 학교 4층 동쪽 벽의 창 자리에 맞춘다.

x 북쪽 뒷벽에서 칠판 쪽(남쪽)으로, z 창에서 복도 쪽으로, y 바닥에서 위로.
tools/world/school.py 가 그리는 바깥 창틀을 방 안에서도 그대로 보게 한다.
"""
import numpy as np
from science_art import SPINES

SPAN = 29.72/8                 # 바깥 창 한 칸의 간격
LAB = 3*SPAN                   # 지학실 길이
DEEP = 6.78                    # 창에서 복도 쪽 벽까지
WALL = .12
HALL0,HALL1 = DEEP+WALL,9.0    # 복도의 두 벽
TOP = 3.0
SILL,HEAD = .90,2.80
OUT = .30                      # 바깥벽 두께
WIDE = SPAN-.45                # 창 폭
WEST = [1.46+3.648*(k+.5) for k in range(4)]   # 복도 창의 가운데
WEST_WIDE = 3.198
NORTH,SOUTH = -.75,4*SPAN+.2   # 복도 양 끝
DENSITY = 48.
SUN = (.4576,.7314,.5057)       # 낮(Alley.AIR[0])에 빛이 오는 쪽
OPEN = 2                       # 열린 창짝(첫 칸의 왼쪽에서 0부터)

CREAM,DADO,CEIL = 'd8cfb8','8d9b8b','e4e0d4'
OAK,DARK,PALE = 'b98d58','76502f','cba878'
SASH,STEEL,GREY = 'b3bab6','8e9594','6f7674'
SEATS = ['b08551','a4773f','bb9361','9c7348']   # 의자 판은 갈아 끼운 때가 달라 색이 조금씩 다르다


TREAD = [(.92,6.7,.95,6.02),(.95,6.02,10.2,6.05),(10.2,6.05,10.4,6.7),(4.65,6.0,4.65,.95),(1.72,6.0,1.72,1.1),(7.62,6.0,7.62,1.2),(1.72,3.34,7.62,3.34)]   # 문과 실험대 사이로 다닌 길


def bump(d,w):
    return np.exp(-(d/w)**2)


def away(x,z,line):
    """점에서 선분까지의 거리"""
    a,b,c,d = line; t = np.clip(((x-a)*(c-a)+(z-b)*(d-b))/((c-a)**2+(d-b)**2),0,1)
    return np.hypot(x-a-t*(c-a),z-b-t*(d-b))


def dirt_floor(p):
    """지학실 마루. 다닌 길은 칠이 닳아 옅고, 벽 밑과 실험대 밑에는 먼지와 왁스가 남아 짙다."""
    x,z = p[...,0],p[...,2]; lane = np.max([bump(away(x,z,q),.36) for q in TREAD],0)*(.72+.28*np.sin(x*2.1+1.)*np.sin(z*2.7))
    for q in ((3.15,2.75),(3.15,3.95),(6.15,2.75),(6.15,3.95),(3.15,1.1),(6.15,1.1),(9.55,2.95)): lane = np.maximum(lane,.62*bump(np.hypot((x-q[0])*.5,z-q[1]),.30))
    edge = np.minimum(np.minimum(x,LAB-x),np.minimum(z,DEEP-z)).clip(0)
    return (1-.30*bump(edge,.09)-.10*bump(edge,.35)+.34*lane)[...,None]*np.ones(3),(.12+.72*lane).clip(0,.9)


def dirt_hall(p):
    """복도 비닐 바닥. 가운데는 신발 자국으로 탁하고 가장자리는 왁스가 누렇게 남았다."""
    x,z = p[...,0],p[...,2]; way = np.maximum(bump(z-7.75,.50),np.maximum(bump(np.hypot(x-.92,z-7.1),.5),bump(np.hypot(x-10.4,z-7.1),.4))); edge = np.minimum(z-HALL0,HALL1-z).clip(0); wet = bump(np.hypot((x-6.95)*.42,z-8.25),.42)
    return (1-.10*way-.22*bump(edge,.07)-.10*wet)[...,None]*(1-bump(edge,.30)[...,None]*np.array([0,.03,.14])),(.35+.45*way+.15*wet).clip(0,.9)


def dirt_wall(p):
    """학교 벽. 의자 등받이와 어깨가 스친 높이, 걸레가 닿은 바닥 쪽, 창 밑이 먼저 상한다."""
    x,y,z = p[...,0],p[...,1],p[...,2]; s = x+z
    foot = np.exp(-y/.10); rub = bump(y-.80,.10)*(.5+.5*np.sin(s*1.9+.7)); hand = bump(y-1.18,.20)*(.5+.5*np.sin(s*1.3+2.)); some = (.5+.5*np.sin(s*.83+y*1.7))*(.5+.5*np.sin(s*2.27+1.3))
    return (1-.24*foot-.07*rub-.05*hand-.05*bump(TOP-y,.25))[...,None]*(1-(.06*foot+.05*hand)[...,None]*np.array([0,.4,1.])),np.where(y<.951,.10+.50*foot+.42*rub+.22*some,.05+.16*hand+.12*some).clip(0,.8)


def frames(mid,wide):
    return [mid-wide/2+wide*i/4 for i in range(5)]


def wall_x(r,x,z0,z1,face,holes=(),y1=TOP,low=DADO,high=CREAM,dirt=None):
    """x 에 선 벽. face=1 이면 +x 쪽이 방 안. holes 는 (z0,z1,y0,y1)."""
    def strip(a,b,c,d):
        for y0,y1_,mat,tint in ((c,min(d,.95),'paint',low),(max(c,.95),d,'plaster',high)):
            if b-a>1e-4 and y1_-y0>1e-4:
                spot = ((x,y0,b),(0,0,a-b),(-b,y0)) if face>0 else ((x,y0,a),(0,0,b-a),(a,y0))
                if dirt: r.rough(mat,spot[0],spot[1],(0,y1_-y0,0),tint,dirt,shift=spot[2])
                else: r.face(mat,spot[0],spot[1],(0,y1_-y0,0),tint,shift=spot[2])
    z = z0
    for a,b,c,d in sorted(holes):
        strip(z,a,0,y1); strip(a,b,0,c); strip(a,b,d,y1); z = b
    strip(z,z1,0,y1)


def shell(r):
    # 바닥
    r.rough('plank',(0,0,DEEP),(LAB,0,0),(0,0,-DEEP),'b98a55',dirt_floor)
    r.rough('lino',(NORTH,0,HALL1),(SOUTH-NORTH,0,0),(0,0,HALL0-HALL1),'7f8d78',dirt_hall,density=1.6)   # 해 그림자의 경계가 계단처럼 끊기지 않게 촘촘히 잰다
    # 천장
    r.face('board',(0,TOP,0),(LAB+.01,0,0),(0,0,HALL0),CEIL,density=.6)   # 칸막이와 칠판 벽 위 틈으로 해가 새지 않게 조금 더 잇는다
    r.face('board',(NORTH,TOP,HALL0),(SOUTH-NORTH,0,0),(0,0,HALL1-HALL0),CEIL,density=.6)
    # 뒷벽, 칠판 벽
    wall_x(r,0,0,DEEP,1,dirt=dirt_wall)
    wall_x(r,LAB,0,DEEP,-1,dirt=dirt_wall)
    # 복도 양 끝
    wall_x(r,NORTH,HALL0,HALL1,1,[(HALL0+.18,HALL1-.18,0,2.1)],dirt=dirt_wall)
    wall_x(r,SOUTH,HALL0,HALL1,-1,dirt=dirt_wall)
    windows(r)
    hall_windows(r)
    partition(r)
    # 보와 창 사이 기둥
    for i in (1,2):
        r.box('plaster',i*SPAN,TOP-.34,DEEP/2,.34,.34,DEEP,CREAM,.012,'YzZ',density=.7)
    for i in range(4):
        x = np.clip(i*SPAN,.09,LAB-.09); w = .30 if i in (1,2) else .18
        r.box('plaster',x,0,.055,w,TOP,.11,CREAM,.012,'YyzX' if i==3 else 'Yyzx' if i==0 else 'Yyz')
        r.box('paint',x,0,.057,w+.004,.95,.115,DADO,.012,'YyzX' if i==3 else 'Yyzx' if i==0 else 'Yyz')
    # 걸레받이
    r.box('wood',LAB/2,0,.012,LAB,.095,.024,DARK,.004,'yxXz')
    r.box('wood',.012,0,DEEP/2,.024,.095,DEEP,DARK,.004,'yxzZ',grain='z')
    r.box('wood',LAB-.012,0,DEEP/2,.024,.095,DEEP,DARK,.004,'yXzZ',grain='z')
    r.box('wood',(NORTH+SOUTH)/2,0,HALL1-.012,SOUTH-NORTH,.095,.024,DARK,.004,'yxXZ')


def windows(r):
    """동쪽 창 셋"""
    for k in range(3):
        a,b = k*SPAN+.225,(k+1)*SPAN-.225
        c,d = k*SPAN,(k+1)*SPAN
        # 창 둘레의 벽
        r.rough('paint',(c,0,0),(SPAN,0,0),(0,SILL,0),DADO,dirt_wall,shift=(c,0))
        r.face('plaster',(c,HEAD,0),(SPAN,0,0),(0,TOP-HEAD,0),CREAM,shift=(c,HEAD))
        r.face('plaster',(c,SILL,0),(a-c,0,0),(0,HEAD-SILL,0),CREAM); r.face('plaster',(b,SILL,0),(d-b,0,0),(0,HEAD-SILL,0),CREAM)
        # 벽 두께
        r.face('plaster',(a,SILL,0),(0,0,-OUT),(0,HEAD-SILL,0),CREAM); r.face('plaster',(b,SILL,-OUT),(0,0,OUT),(0,HEAD-SILL,0),CREAM)
        r.face('plaster',(a,HEAD,-OUT),(b-a,0,0),(0,0,OUT),CREAM)
        # 걸터앉을 만큼 넓은 나무 창턱. 모서리 칠이 닳았다.
        r.box('worn',(a+b)/2,SILL-.045,-.125,b-a+.10,.045,.36,'c6b48f',.010,'z')
        r.box('wood',(a+b)/2,SILL-.115,.028,b-a+.02,.07,.03,DARK,.004,'zY')
        sashes(r,frames((a+b)/2,b-a),k)


def sashes(r,x,k):
    """안쪽에서 보이는 알루미늄 창짝. 세로 틀은 바깥 창틀과 같은 자리다."""
    z = -OUT+.055
    w = x[4]-x[0]; mid = (x[0]+x[4])/2; bar = HEAD-.408
    r.box('metal',mid,SILL,z,w,.034,.10,SASH,.003,'yz'); r.box('metal',mid,HEAD-.03,z,w,.03,.10,SASH,.003,'Yz')
    r.box('metal',mid,bar-.02,z,w,.045,.07,SASH,.003,'z')
    for i in range(4):
        track = z+.022 if i in (0,3) else z-.012
        a,b = x[i],x[i+1]
        if k==0 and i==OPEN:
            a,b = x[i+1]+.03,x[i+2]+.02; track = z-.012      # 옆 창짝 뒤로 밀어 둔 창
        for s,e in ((a,a+.036),(b-.036,b)):
            r.box('metal',(s+e)/2,SILL+.034,track,.036,bar-SILL-.05,.026,SASH,.003,'yYz')
        for y in (SILL+.034,bar-.07):
            r.box('metal',(a+b)/2,y,track,b-a-.07,.05 if y<1.2 else .045,.024,SASH,.003,'xXz')
        r.box('metal',b-.05 if i%2==0 else a+.05,1.62,track+.016,.022,.085,.012,'7d8381',.003,'z')
    for i in range(1,4):
        r.box('metal',x[i],bar+.02,z,.034,HEAD-bar-.05,.05,SASH,.003,'yYz')


def hall_windows(r):
    z = HALL1
    edge = [NORTH]
    for m in WEST:
        a,b = m-WEST_WIDE/2,m+WEST_WIDE/2
        b = min(b,SOUTH-.05)
        edge += [a,b]
        r.rough('paint',(b,0,z),(a-b,0,0),(0,SILL,0),DADO,dirt_wall,shift=(-b,0)); r.face('plaster',(b,HEAD,z),(a-b,0,0),(0,TOP-HEAD,0),CREAM)
        r.face('plaster',(b,SILL,z),(0,0,.25),(0,HEAD-SILL,0),CREAM); r.face('plaster',(a,SILL,z+.25),(0,0,-.25),(0,HEAD-SILL,0),CREAM)
        r.face('plaster',(a,HEAD,z),(b-a,0,0),(0,0,.25),CREAM)
        r.box('worn',(a+b)/2,SILL-.04,z+.09,b-a+.08,.04,.30,'c6b48f',.008,'Z')
        x = [q for q in frames(m,WEST_WIDE) if q<=b+.01]; t = z+.20
        for q in x: r.box('metal',q,SILL,t,.05,HEAD-SILL,.05,SASH,.003,'yYZ')
        for y in (SILL,HEAD-.42,HEAD-.04): r.box('metal',(a+b)/2,y,t,b-a,.045,.06,SASH,.003,'xXZ')
    edge.append(SOUTH)
    for a,b in zip(edge[::2],edge[1::2]):
        if b-a>.01:
            r.rough('paint',(b,0,z),(a-b,0,0),(0,.95,0),DADO,dirt_wall,shift=(-b,0)); r.face('plaster',(b,.95,z),(a-b,0,0),(0,TOP-.95,0),CREAM,shift=(-b,.95))


REAR = (.42,1.42)       # 뒷문. 열려 있다.
FRONT = (LAB-1.28,LAB-.28)


def partition(r):
    """복도와 나누는 나무 칸막이. 아래 판벽, 젖빛 창, 위쪽 맑은 고창."""
    z = DEEP+WALL/2
    posts = [0.03,REAR[0]-.04,REAR[1]+.04,3.2,4.9,6.6,8.2,FRONT[0]-.04,FRONT[1]+.04,LAB-.03]
    for x in posts:
        r.box('wood',x,0,z,.085,TOP,WALL,OAK,.005,'yY',grain='y')
    for y,h in ((2.02,.085),(TOP-.10,.10)):
        r.box('wood',LAB/2,y,z,LAB,h,WALL-.004,OAK,.004,'xX')
    r.box('wood',LAB/2,0,z,LAB,.014,WALL,DARK,.002,'yxX')
    for a,b in zip(posts,posts[1:]):
        w,m = b-a-.085,(a+b)/2
        if w<.05: continue
        door = abs(m-sum(REAR)/2)<.1 or abs(m-sum(FRONT)/2)<.1
        if w<.4 and not door:      # 벽과 문 사이의 좁은 칸은 위까지 널로 막는다
            r.box('wood',m,.014,z,w,TOP-.114,.05,PALE,.002,'xXyY',grain='y'); continue
        # 고창
        n = max(1,round(w/.85))
        for i in range(1,n): r.box('wood',a+.0425+w*i/n,2.105,z,.04,.795,.05,OAK,.003,'yY',grain='y')
        r.box('wood',m,2.105,z,w,.045,.05,OAK,.003,'yxX'); r.box('wood',m,TOP-.145,z,w,.045,.05,OAK,.003,'YxX')
        if door: continue
        r.box('wood',m,.95,z,w,.06,WALL-.02,OAK,.004,'xX')
        k = max(1,round(w/.28))
        r.box('wood',m,.014,z,w,.94,.018,DARK,.001,'xXyY',grain='y')
        for i in range(k):       # 세로 판벽
            r.box('wood',a+.0425+w*(i+.5)/k,.014,z,w/k-.006,.94,.05,[PALE,'c49f6c','cfae80'][(i*7+int(m*10))%3],.004,'yY',grain='y')
        for i in range(2):       # 젖빛 유리 미닫이
            q = a+.0425+w*(i+.5)/2; t = z+(.018 if i else -.018); u = w/2+.02
            for s in (-1,1): r.box('wood',q+s*(u/2-.022),1.01,t,.044,1.01,.032,OAK,.003,'yY',grain='y')
            for y in (1.01,1.50,1.975): r.box('wood',q,y,t,u-.08,.044,.030,OAK,.003,'xX')
    # 앞문은 닫혔고 뒷문은 옆으로 밀려 있다.
    leaf(r,sum(FRONT)/2,z-.030,1.0); leaf(r,sum(REAR)/2+.93,z+.047,1.0,-1)
    # 지학실을 지난 복도 벽
    r.rough('paint',(LAB-.03,0,HALL0),(SOUTH-LAB+.03,0,0),(0,.95,0),DADO,dirt_wall); r.face('plaster',(LAB-.03,.95,HALL0),(SOUTH-LAB+.03,0,0),(0,TOP-.95,0),CREAM)
    r.face('plaster',(NORTH,.95,HALL0),(-NORTH,0,0),(0,TOP-.95,0),CREAM); r.face('paint',(NORTH,0,HALL0),(-NORTH,0,0),(0,.95,0),DADO)


def leaf(r,x,z,w,side=1):
    """유리 끼운 나무 미닫이문"""
    for s in (-1,1): r.box('wood',x+s*(w/2-.045),.016,z,.09,1.99,.034,OAK,.004,'yY',grain='y')
    for y,h in ((.016,.13),(.86,.09),(1.90,.10)): r.box('wood',x,y,z,w-.18,h,.032,OAK,.003,'xX')
    for i in range(3): r.box('wood',x+(i-1)*(w-.18)/3,.146,z,(w-.18)/3-.005,.714,.018,PALE,.002,'yY',grain='y')
    r.box('wood',x,.95,z,.03,.95,.028,OAK,.003,'yY',grain='y')
    for s in (-1,1): r.box('metal',x-side*(w/2-.047),.92,z+s*.018,.032,.12,.004,'5e5a50',.001)


def lights(r):
    """형광등 여섯 개와 칠판등. 켠 빛은 따로 잰다."""
    tubes = []
    def fitting(x,z,yaw=0,y=TOP,room=0):
        with r.place(x,y,z,yaw):
            r.box('paint',0,-.055,0,1.27,.055,.15,'dcdcd4',.006,'Y')
            for s in (-1,1):
                r.tube(f'tube{room}',[(-.60,-.082,s*.045),(.60,-.082,s*.045)],.0155,'ffffff',8,.4)
                for e in (-1,1): r.box('paint',e*.615,-.105,s*.045,.022,.05,.032,'e6e6de',.003,'Y')
        u = np.array([1.2,0,0]) if yaw==0 else np.array([0,0,1.2]); v = np.array([0,0,.13]) if yaw==0 else np.array([-.13,0,0])
        tubes.append((np.array([x,y-.112,z])-u/2-v/2,u,v,(0,-1,0),room))
    for k in range(3):
        for z in (1.75,4.85): fitting((k+.5)*SPAN,z)
    for x in (1.1,5.3,9.6,13.3): fitting(x,(HALL0+HALL1)/2,room=1)
    # 칠판 위 등
    with r.place(LAB-.55,TOP,2.9):
        for s in (-1,1): r.tube('metal',[(0,0,s*1.1),(0,-.34,s*1.1)],.006,STEEL,6)
        r.box('paint',0,-.40,0,.10,.06,2.6,'dcdcd4',.006)
        r.tube('tube0',[(.03,-.415,-1.22),(.03,-.415,1.22)],.0155,'ffffff',8,.4)
    tubes.append((np.array([LAB-.58,TOP-.432,1.7]),np.array([0,0,2.4]),np.array([.06,0,0]),(.55,-.83,0),0))
    return tubes


def blackboard(r,at):
    x = LAB
    r.box('wood',x-.02,.88,2.9,.04,1.34,4.36,DARK,.006,'X',grain='z')
    r.face('chalk',(x-.043,.94,.8),(0,0,4.2),(0,1.2,0),uv=at['board'])
    for y,h in ((.88,.06),(2.14,.05)): r.box('wood',x-.035,y,2.9,.055,h,4.36,OAK,.005,'X',grain='z')
    r.box('metal',x-.085,.875,2.9,.09,.016,4.1,STEEL,.003); r.box('metal',x-.128,.875,2.9,.006,.035,4.1,STEEL,.002)
    for i,c in enumerate(['f0f0e8','f0f0e8','e0b45a','cf7d78','f0f0e8']): r.tube('paint',[(x-.08,.897,2.0+i*.14),(x-.078,.897,2.0+i*.14+.03+.012*(i%3))],.0055,c,6,caps=True)
    r.decal = True
    for z,l in ((1.05,.42),(2.25,.75),(3.75,.36)): r.rough('paper',(x-.126,.8915,z+l/2),(.080,0,0),(0,0,-l),'8e9594',lambda p,z=z,l=l: ((1+.75*bump(p[...,2]-z,l*.30)*bump(p[...,0]-LAB+.075,.035))[...,None]*np.ones(3),0*p[...,0]),.03)
    r.decal = False
    for z in (1.2,3.9): r.box('cloth',x-.082,.891,z,.055,.035,.13,'4b5f78',.008); r.box('wood',x-.082,.926,z,.05,.018,.12,PALE,.004,grain='z')
    r.disc('pic',(x-.05,2.52,2.9),(-1,0,0),.155,seg=28,uv=at['clock']); r.tube('metal',[(x,2.52,2.9),(x-.055,2.52,2.9)],.165,'5c6462',28)
    # 교내 방송 스피커
    r.box('wood',x-.06,2.36,1.1,.12,.30,.24,DARK,.006,'X',grain='z'); r.box('cloth',x-.124,2.39,1.1,.006,.24,.18,'6d6656',.002)
    def pin(name,z,y,w,h): r.face('pic',(x-.006,y,z),(0,0,w),(0,h,0),uv=at[name])
    pin('fox',5.05,.0+1.28,.21,.297); pin('keeper',4.98,2.26,.24,.056)
    r.solid(LAB-.14,.7,LAB,5.1)
    # 교단
    r.box('plankbox',LAB-.60,0,2.9,1.12,.14,4.6,'a87a49',.012,'yX',grain='z')
    r.box('wood',LAB-1.165,.02,2.9,.012,.11,4.6,DARK,.003,'X',grain='z')


def counter(r,mat,w,y,d,h,tint,hole,dirt,step=.06,edge=.006):
    """개수대 자리를 뚫은 상판. hole 은 (x0,z0,x1,z1). dirt 는 가구 기준 x,z 를 받는다."""
    top = y+h; a,b = w/2,d/2; x0,z0,x1,z1 = hole; at,spin = r.at,r.spin
    r.box(mat,0,y,0,w,h-edge,d,tint,0,'Yy')
    for u in ((1,0),(0,1),(-1,0),(0,-1)):          # 살짝 깎은 모서리
        u = np.array([u[0],0,u[1]],float); v = np.array([-u[2],0,u[0]]); m,k = (a,b) if u[0] else (b,a)
        q = np.array([[u*m+v*k,u*m-v*k],[u*(m-edge)+v*(k-edge),u*(m-edge)-v*(k-edge)]]); q[0,:,1] = top-edge; q[1,:,1] = top
        r.grid(mat,q,np.broadcast_to((u+[0,1,0])/2**.5,q.shape),q[...,[0,2]],tint)
    a,b = a-edge,b-edge; local = lambda p: dirt(*((p-at)@spin)[...,[0,2]].transpose(2,0,1))
    for u0,v0,u1,v1 in ((-a,-b,x0,b),(x1,-b,a,b),(x0,-b,x1,z0),(x0,z1,x1,b)):
        r.rough(mat,(u0,top,v1),(u1-u0,0,0),(0,0,v0-v1),tint,local,step,shift=(u0,-v1))


def basin(r,hole,top,deep,tint='6a7270',rim=.018):
    """움푹한 스테인리스 개수대. 테두리, 네 벽, 바닥, 물 빠지는 구멍."""
    x0,z0,x1,z1 = hole; w,d = x1-x0,z1-z0; m,n = (x0+x1)/2,(z0+z1)/2; low = top-deep
    with r.old(.42):
        for s in (-1,1):
            r.box('iron',m,top-.002,n+s*(d/2+rim/2-.003),w+2*rim,.006,rim+.006,tint,.0025,'y'); r.box('iron',m+s*(w/2+rim/2-.003),top-.002,n,rim+.006,.006,d,tint,.0025,'yzZ',grain='z')
        for o,u in (((x0,low,z0),(w,0,0)),((x1,low,z1),(-w,0,0)),((x0,low,z1),(0,0,-d)),((x1,low,z0),(0,0,d))): r.face('iron',o,u,(0,deep,0),tint,density=2.)
        r.face('iron',(x0,low,z1),(w,0,0),(0,0,-d),tint,density=2.)
        r.lathe('iron',m,low,n,[(.036,0),(.036,.003),(.026,.0035),(.024,.001)],'b4b9b6',24)
    r.disc('paint',(m,low+.0015,n),(0,1,0),.0245,'141514',20)


def gooseneck(r,x,y,z,reach,rise=.27,k=.0105,tint='a9aeab',way=(-1,0,0)):
    """둥글게 휜 수도꼭지. way 쪽으로 reach 만큼 나간다."""
    way = np.array(way,float); up = np.array([0,1.,0]); o = np.array([x,y,z],float); a = np.linspace(0,np.pi*1.02,19)[:,None]; q = reach/2
    with r.old(.30):
        r.tube('steel',np.r_[[o,o+up*(rise-q)*.5],o+up*(rise-q)+way*(q-q*np.cos(a))+up*q*np.sin(a),[o+up*(rise-q-.045)+way*reach]],k,tint,16,caps=True)
        r.lathe('steel',x,y,z,[(k*2.5,0),(k*2.5,.005),(k*1.9,.012),(k*1.35,.016),(k*1.35,.045),(k*1.05,.050)],tint,22)
        e = o+up*(rise-q-.045)+way*reach
        r.lathe('steel',*e,[(k*.5,-.016),(k*.92,-.016),(k*1.18,-.008),(k*1.18,.012),(k*1.02,.014)],tint,16)


def bench(r,x,z,w=1.8,d=1.2,seed=0,teacher=False):
    """실험대. 검은 상판, 서랍, 가운데 개수대와 가스 콕."""
    rng = np.random.default_rng(seed)
    with r.place(x,0,z):
        c = w/2-.29 if not teacher else -w/2+.29; hole = (c-.135,-.125,c+.135,.125)
        def used(u,v):      # 팔이 닿는 가장자리는 칠이 닳고, 개수대 둘레는 물때가 앉는다
            edge = np.minimum(w/2-abs(u),d/2-abs(v)).clip(0); wet = bump(np.hypot(u-c,v),.27); arm = bump(edge,.07)*(.45+.55*np.sin(u*5.+v*3.+seed)**2); spill = bump(np.hypot(u+.35-.13*seed,v-.22+.1*seed),.20)
            return (1+.55*arm+.35*wet+.25*spill)[...,None]*np.ones(3),(.34+.40*arm+.30*wet+.34*spill).clip(0,.95)
        counter(r,'stone',w,.80,d,.035,'2b2f30',hole,used); r.box('wood',0,.772,0,w-.03,.028,d-.03,DARK,.003,'Yy')
        r.box('wood',0,.09,0,w-.24,.682,d-.42,OAK,.006,'yY',grain='x'); r.box('paint',0,0,0,w-.32,.09,d-.52,'33312c',.003,'yY')
        for s in (-1,1):
            n = 3
            for i in range(n):
                q = (i-(n-1)/2)*(w-.30)/n; f = s*(d/2-.21+.008)
                r.box('wood',q,.62,f,(w-.30)/n-.02,.135,.018,PALE,.004,'z' if s>0 else 'Z'); r.box('wood',q,.12,f,(w-.30)/n-.02,.48,.018,PALE,.004,'z' if s>0 else 'Z',grain='y')
                r.tube('metal',[(q-.04,.69,f+s*.012),(q-.04,.69,f+s*.034),(q+.04,.69,f+s*.034),(q+.04,.69,f+s*.012)],.0045,STEEL,6,caps=True)
        # 개수대
        basin(r,hole,.835,.17); gooseneck(r,c+.165,.835,0,.13,.25,.009)
        r.tube('steel',[(c+.17,.90,0),(c+.17,.90,.045)],.0065,'a9aeab',12,caps=True); r.tube('gloss',[(c+.17,.90,.045),(c+.17,.90,.050),(c+.17,.90,.062),(c+.17,.90,.066)],[.012,.019,.019,.013],'3f6f8c',20,caps=True)
        for s in (-1,1): r.lathe('metal',c-.24,.835,s*.12,[(.020,0),(.020,.004),(.012,.008)],'b59a4e',18); r.tube('metal',[(c-.24,.835,s*.12),(c-.24,.885,s*.12)],.012,'b59a4e',16,caps=True); r.tube('metal',[(c-.24,.878,s*.12),(c-.24,.878,s*.145),(c-.24,.876,s*.147),(c-.24,.876,s*.17)],[.007,.007,.0085,.0055],'b59a4e',14,caps=True); r.box('paint',c-.24,.887,s*.12,.035,.007,.009,'b8483e',.002)
    r.solid(x-w/2,z-d/2,x+w/2,z+d/2)


def stool(r,x,z,yaw=0,up=0.,flip=False,tint='b08551'):
    with r.place(x,up,z,yaw):
        r.lathe('seat',0,.415,0,[(.001,0),(.148,0),(.155,.006),(.155,.026),(.147,.033)],tint,56); r.disc('seat',(0,.448,0),(0,1,0),.1475,tint,56)
        for i in range(4):
            a = np.pi/4+i*np.pi/2; c,s = np.cos(a),np.sin(a)
            r.tube('metal',[(.105*c,.415,.105*s),(.150*c,.012,.150*s)],.0095,GREY,12); r.lathe('paint',.150*c,0,.150*s,[(.013,0),(.013,.022),(.009,.024)],'2f2f2d',12)
        a = np.linspace(0,2*np.pi,41); r.tube('metal',np.stack([.134*np.cos(a),0*a+.155,.134*np.sin(a)],1),.006,GREY,6)


def desk(r,x,z,yaw):
    """교실에서 옮겨 온 학생 책상"""
    with r.place(x,0,z,yaw):
        r.box('worn',0,.69,0,.65,.022,.45,'c79a5e',.006); r.box('metal',0,.575,.01,.56,.10,.36,'7c8482',.004,'Y')
        for sx in (-1,1):
            for sz in (-1,1): r.tube('metal',[(sx*.285,.69,sz*.18),(sx*.285,.0,sz*.19)],.0125,'87908e',8); r.lathe('paint',sx*.285,0,sz*.19,[(.017,0),(.017,.025)],'393936',8)
            r.tube('metal',[(sx*.285,.13,-.19),(sx*.285,.13,.19)],.010,'87908e',8)
        r.tube('metal',[(-.285,.13,-.05),(.285,.13,-.05)],.010,'87908e',8)
        r.tube('metal',[(.30,.60,.10),(.335,.60,.10),(.340,.575,.10),(.335,.56,.10)],.004,STEEL,6)
        r.solid(-.33,-.24,.33,.24)


def chair(r,x,z,yaw):
    with r.place(x,0,z,yaw):
        r.box('worn',0,.415,0,.385,.014,.38,'c79a5e',.005)
        with r.place(0,.63,.185,0,9): r.box('worn',0,0,0,.37,.17,.013,'c79a5e',.005)
        for s in (-1,1):
            r.tube('metal',[(s*.17,.0,-.17),(s*.165,.40,-.15),(s*.165,.408,.13),(s*.168,.45,.165),(s*.168,.79,.222)],.0105,'87908e',8,caps=True)
            r.tube('metal',[(s*.165,.40,.10),(s*.175,0,.20)],.0105,'87908e',8)
        r.tube('metal',[(-.17,.17,.165),(.17,.17,.165)],.008,'87908e',7)
        r.solid(-.2,-.2,.2,.24)


def cabinet(r,x,z,yaw,at,seed,fine=True):
    """유리문 표본장. 돌마다 이름표가 놓였다."""
    rng = np.random.default_rng(seed)
    with r.place(x,0,z,yaw):
        w,d,h = 1.18,.42,1.86
        r.box('wood',0,0,.0,w,.08,d-.04,DARK,.004,'y'); r.box('wood',0,.08,-d/2+.012,w-.04,h-.1,.018,'8c6238',.002,'z',grain='y')
        for s in (-1,1): r.box('wood',s*(w/2-.013),.08,0,.026,h-.08,d,OAK,.004,'y',grain='y')
        for y in (.08,.70,1.06,1.42,h-.026): r.box('wood',0,y,-.01 if .8<y<1.5 else 0,w-.052,.026 if y in (.08,h-.026,.70) else .016,d-.02 if .8<y<1.5 else d,OAK,.003,'xX')
        for s in (-1,1):
            q = s*(w/4-.008); f = d/2-.01+(.012 if s>0 else 0)
            r.box('wood',q,.11,f,w/2-.03,.58,.02,PALE,.005,'z',grain='y'); r.lathe('metal',q-s*.22,.42,f+.012,[(.001,0),(.011,.004),(.011,.012),(.001,.016)],'5e5a50',8)
            for e in (-1,1): r.box('wood',q+e*(w/4-.032),.73,f,.034,1.10,.022,OAK,.003,'',grain='y')
            for y in (.73,1.796): r.box('wood',q,y,f,w/2-.09,.036,.022,OAK,.003,'xX')
            r.face('glass',(q-w/4+.045,.765,f),(w/2-.09,0,0),(0,1.03,0),'ffffff')
        tones = ['8a8078','5c6064','b39a72','7c8a80','c8c2b4','9a6250','6e6a72','a8a49a','4e5450','b8a68c']
        for row,y in enumerate((.726,1.076,1.436)):
            for i in range(7):
                q = -w/2+.12+i*.156; s = rng.uniform(.030,.052)
                r.rock('rock',q,y,-.03+rng.uniform(-.05,.03),s,tones[int(rng.integers(10))],int(rng.integers(1e6)),rng.uniform(.55,.95),fine)
                r.face('pic',(q-.032,y+.002,.135),(.064,0,0),(0,.018,-.022),uv=at['tag'])
        r.solid(-w/2,-d/2,w/2,d/2)


def row(r,at,rng,q,end,y,z,tall):
    """책 한 줄. 한 권씩 꽂는다. 키와 두께, 꽂힌 깊이가 저마다 다르고 끝 권은 기댄다."""
    u0,v0,u1,v1 = at['spines']; k = int(rng.integers(len(SPINES)))
    while True:
        e0,e1,cut,col = SPINES[k%len(SPINES)]; k += 1; t = (e1-e0)*.24/200; h = min(.24*(1-cut/200)*rng.uniform(.94,1.04),tall)
        if q+t>end: break
        last = q+t+.045>end and rng.random()<.7; deep = rng.uniform(.150,.185); f = rng.uniform(-.014,.012)
        with r.place(q+(.016 if last else 0),y+(.002 if last else 0),z+f,0,0,rng.uniform(5,8) if last else 0):
            r.face('pic',(0,0,0),(t,0,0),(0,h,0),uv=(u0+(u1-u0)*e0/760,v0+(v1-v0)*cut/200,u0+(u1-u0)*e1/760,v1),density=.7)
            r.box('paper',t/2,.003,-deep/2-.002,t-.004,h-.008,deep-.004,'d9d0b8',0,'yzZxX',density=.5)
            for x in (.0008,t-.0008): r.box('card',x,0,-deep/2,.0016,h,deep,'%02x%02x%02x'%col,0,'yz',density=.5)
        q += t+.0008


def shelf(r,a,b,at,seed,sink=False):
    """창 아래 낮은 장"""
    rng = np.random.default_rng(seed); w = b-a; x = (a+b)/2; d = .36; z = .115+d/2
    r.box('wood',x,.70,z+.005,w,.028,d+.03,OAK,.005); r.box('wood',x,0,z,w-.02,.07,d-.05,DARK,.003,'yY')
    r.box('wood',x,.07,.125,w-.04,.63,.016,'8c6238',.002,'zyY',grain='y'); r.box('wood',x,.07,z,w-.02,.02,d-.01,OAK,.003,'y'); r.box('wood',x,.375,z,w-.04,.018,d-.03,OAK,.003,'xX')
    n = round(w/.82)
    for i in range(n+1): r.box('wood',a+.012+(w-.024)*i/n,.09,z,.022,.61,d-.01,OAK,.003,'yY',grain='y')
    for i in range(n):
        q0 = a+.03+(w-.024)*i/n; c = (w-.024)/n-.04
        for y,room in ((.092,.28),(.394,.30)):
            kind = rng.integers(4)
            if kind<2:
                row(r,at,rng,q0,q0+rng.uniform(.55,.95)*c,y,z+.085,room-.03)
            elif kind==2:
                for j in range(2): r.box('card',q0+.15+j*.34,y,z,.30,.14+.05*j,.24,['b08d5e','a5835a'][j],.004,'y'); r.face('pic',(q0+.09+j*.34,y+.04,z+.121),(.12,0,0),(0,.055,0),uv=at['tag'])
            else:
                for j in range(4): r.box('wood',q0+c/2,y+.008+j*.052,z+.01,c*.86,.044,.26,PALE,.003,'y'); r.lathe('metal',q0+c/2,y+.024+j*.052,z+.14,[(.001,-.006),(.008,0),(.001,.006)],'5e5a50',7)
    r.solid(a,0,b,.115+d+.03)


def curtains(r):
    for k in range(3):
        a,b = k*SPAN+.10,(k+1)*SPAN-.10
        r.tube('metal',[(a,HEAD+.075,.135),(b,HEAD+.075,.135)],.011,'c2c0b6',8)
        for s in (0,1):
            edge = a+.02 if s==0 else b-.02; way = 1 if s==0 else -1
            cloth(r,edge,way,.20,k*2+s)


def cloth(r,edge,way,wide,seed):
    """창가에 묶어 둔 커튼"""
    rng = np.random.default_rng(seed); rows,cols = 13,41; p = np.zeros((rows,cols,3)); ph = rng.uniform(0,6,3)
    for j,y in enumerate(np.linspace(.62,HEAD+.06,rows)):
        q = (y-.62)/(HEAD-.56); tie = np.exp(-((y-1.32)/.20)**2); w = wide*(1.55-.95*tie+.35*q); deep = .034*(1-.45*tie)
        s = np.linspace(0,1,cols); fold = np.sin(s*2*np.pi*6.5+ph[0]+.7*np.sin(q*3+ph[1]))
        p[j] = np.stack([edge+way*(s*w-.02*tie+.004*np.sin(s*31+ph[2])),np.full(cols,y),.150+deep*fold],1)
    if way<0: p = p[:,::-1]
    du = np.gradient(p,axis=1); dv = np.gradient(p,axis=0); n = np.cross(du,dv); n /= np.linalg.norm(n,axis=2,keepdims=True)
    uv = np.stack(np.meshgrid(np.linspace(0,1.2,cols),p[:,0,1]),-1)
    r.thin = True; r.grid('cloth2',p,n,uv,'d9caa2',density=.6); r.thin = False
    r.box('cloth',edge+way*wide*.42,1.29,.15,wide*.72,.05,.075,'c4b286',.012)


def corner(r,at):
    """뒷벽 창가의 사진부 자리"""
    desk(r,.30,.95,90); desk(r,.30,1.62,90); chair(r,.86,1.02,96); chair(r,.95,1.72,62)
    r.box('wood',.022,1.12,1.42,.03,.98,1.94,OAK,.006,'x',grain='z'); r.box('cork',.040,1.155,1.42,.01,.91,1.87,'b28a58',.002,'x')
    def pin(name,z,y,w,h,tilt=0.):
        c = np.array([.0478,y,z]); a = np.radians(tilt); u = np.array([0,np.sin(a),-np.cos(a)]); v = np.array([0,np.cos(a),np.sin(a)])
        r.thin = True; r.face('pic',c-u*w/2-v*h/2,u*w,v*h,uv=at[name]); r.thin = False
        r.lathe('paint',.05,y+h/2-.018,z,[(.001,-.004),(.005,0),(.001,.004)],'c25a4c' if len(name)%2 else '4e7aa0',7)
    pin('club',1.42,1.985,.24,.072); pin('photo1',2.14,1.80,.178,.127,1.5); pin('photo3',1.92,1.80,.178,.127,-2); pin('photo2',2.12,1.63,.178,.127,-1)
    pin('photo5',1.70,1.74,.127,.178,2); pin('contact',1.44,1.64,.21,.26,-.6); pin('photo0',1.90,1.62,.178,.127,2.4); pin('photo6',1.14,1.77,.178,.127,1.2)
    pin('photo4',.92,1.74,.178,.127,-2.6); pin('fox',1.16,1.50,.21,.297,1.); pin('calendar',.70,1.62,.24,.336,.4); pin('photo2',.92,1.56,.13,.09,3)
    # 책상 위
    with r.place(.34,.712,.93,96):
        r.box('paper',0,0,0,.185,.012,.26,'e6e0cc',.002); r.face('pic',(-.094,.0135,.131),(.188,0,0),(0,0,-.262),uv=at['logbook'])
        r.tube('wood',[(.12,.004,-.06),(.135,.004,.05)],.0036,'c8a24a',6,caps=True)
    camera(r,.27,.712,1.52,128)
    r.box('paper',.36,.712,1.78,.13,.004,.18,'efeadb',.001); r.box('card',.17,.712,1.84,.13,.075,.17,'c9a94c',.004); r.face('pic',(.102,.788,1.924),(.136,0,0),(0,0,-.168),uv=at['paperbox'])
    for i in range(3): r.lathe('paint',.44+.035*(i%2),.712,1.44+.045*i,[(.0125,0),(.0125,.042),(.008,.046),(.008,.050),(.001,.051)],['3c4a44','c9a13a','3c4a44'][i],10)
    r.lathe('paint',.13,.712,1.22,[(.038,0),(.040,.09),(.036,.09),(.034,.008),(.001,.008)],'5f7f7a',14)
    for i in range(4): r.tube('paint',[(.13+.012*np.cos(i*2),.73,1.22+.012*np.sin(i*2)),(.13+.034*np.cos(i*2),.885-.01*i,1.22+.034*np.sin(i*2))],.0036,['c8a24a','3a5a86','a84a42','4a4a48'][i],6,caps=True)


def camera(r,x,y,z,yaw):
    """상표 없는 낡은 필름 카메라"""
    with r.place(x,y,z,yaw):
        r.box('leather',0,.008,0,.138,.052,.034,'26241f',.008); r.box('steel',0,0,0,.140,.010,.036,'a9aca8',.004); r.box('steel',0,.058,0,.140,.016,.035,'b4b7b2',.005)
        r.box('steel',0,.073,0,.046,.016,.030,'b4b7b2',.005); r.box('paint',0,.077,.0155,.026,.009,.002,'1d2426',.0005)
        r.tube('steel',[(0,.035,.016),(0,.035,.026)],.029,'a9aca8',22); r.tube('leather',[(0,.035,.026),(0,.035,.048)],.026,'23221f',22); r.tube('steel',[(0,.035,.048),(0,.035,.053)],.0245,'b4b7b2',22)
        r.disc('lens',(0,.035,.0505),(0,0,1),.0225,'1c2a33',18)
        for q,k in ((-.048,.011),(.040,.0085),(.058,.006)): r.lathe('steel',q,.073,0,[(k,0),(k,.009),(k*.86,.011),(.001,.011)],'b4b7b2',14)
        a = np.linspace(0,1,14); r.tube('leather',np.stack([-.07-.05*np.sin(a*np.pi)-.04*a,.05*(1-a)**2+.004,.02+.16*a-.10*np.sin(a*np.pi)],1),.0032,'3a2c20',6)


def telescope(r,x,z):
    """천문부가 맡겨 둔 굴절 망원경"""
    with r.place(x,0,z,24):
        for i in range(3):
            a = np.radians(90+120*i); q = (.34*np.cos(a),0,.34*np.sin(a)); r.tube('wood',[q,(.045*np.cos(a),1.02,.045*np.sin(a))],[.013,.017],PALE,8,caps=True)
        r.lathe('metal',0,.99,0,[(.001,0),(.06,.0),(.06,.05),(.03,.07),(.03,.16),(.001,.16)],'3a3e40',14)
        with r.place(0,1.20,0,0,-24):
            r.tube('paint',[(0,0,-.46),(0,0,.36)],.040,'dcdad0',18); r.tube('paint',[(0,0,.36),(0,0,.47)],.049,'2c3032',18); r.tube('paint',[(0,0,-.62),(0,0,-.46)],.020,'2c3032',12); r.tube('metal',[(0,0,-.50),(0,0,-.46)],[.028,.040],'2c3032',14)
            r.disc('lens',(0,0,.44),(0,0,1),.046,'20303a',16); r.tube('paint',[(.02,.066,-.34),(.02,.066,-.10)],.012,'2c3032',10,caps=True)
        r.solid(-.3,-.3,.3,.35)


def globe(r,x,y,z):
    with r.place(x,y,z,35):
        r.lathe('wood',0,0,0,[(.001,0),(.10,0),(.10,.012),(.04,.028),(.012,.04),(.012,.07)],DARK,18)
        a = np.linspace(-1.2,1.9,18); r.tube('metal',np.stack([.158*np.cos(a),.24+.158*np.sin(a),0*a],1),.005,'b09a58',7)
        t = np.linspace(-np.pi/2,np.pi/2,15); r.lathe('globe',0,.24,0,np.stack([np.maximum(.145*np.cos(t),.001),.145*np.sin(t)],1),'6d95a4',28)


def furnish(r,at):
    lab = [(3.15,1.95),(3.15,4.72),(6.15,1.95),(6.15,4.72)]
    for i,(x,z) in enumerate(lab):
        bench(r,x,z,seed=i)
        for s in (-1,1):
            for j in range(2):
                if (i,s,j) in ((1,1,0),(0,1,1)): continue
                k = i*4+j+s; r_ = np.sin(k*7.3)*.05
                q = x-.38+j*.70+r_; w = z+s*(.62+.10+.05*np.cos(k*3.1)); stool(r,q,w,k*37,tint=SEATS[(k*5)%4]); r.solid(q-.15,w-.15,q+.15,w+.15)
    # 수업이 끝나 상 위에 올려 둔 의자 하나는 바닥에, 하나는 창가에
    stool(r,3.05,.72,20); r.solid(2.9,.57,3.2,.87)
    bench(r,8.80,2.95,.72,2.3,9,True); 
    # 상 위의 표본 상자, 현미경, 비커
    with r.place(3.0,.835,4.62,8):
        r.box('wood',0,0,0,.42,.05,.30,PALE,.004)
        rng = np.random.default_rng(5)
        for i in range(12): r.box('paint',-.157+.105*(i%4),.05,-.095+.095*(i//4),.092,.002,.084,'e4dfce',.0005); r.rock('rock',-.157+.105*(i%4),.051,-.10+.095*(i//4),rng.uniform(.020,.031),['8a8078','5c6064','b39a72','c8c2b4','9a6250','7c8a80'][i%6],i+40,.8,True)
    microscope(r,6.55,.835,1.82,160); microscope(r,5.85,.835,4.95,20)
    for q,h in ((8.72,.11),(8.86,.085)): r.lathe('clear',q,.835,3.62,[(.034,0),(.036,.004),(.036,h),(.038,h+.003)],'dfe8e6',16)
    r.box('paper',8.80,.835,2.32,.22,.022,.30,'e9e4d4',.002); r.box('paint',8.80,.857,2.32,.225,.004,.305,'6b8a94',.002)
    with r.place(6.0,.835,1.55,-14):          # 펴 놓은 공책과 연필
        for s in (-1,1):
            t = np.linspace(0,1,7); g = np.stack([np.stack([s*t*.148,.004+.012*np.sin(np.minimum(t*2.2,1)*np.pi*.5)*(1-t*.55),0*t+v],1) for v in (.105,-.105)]); g = g if s>0 else g[:,::-1]
            n = np.cross(np.gradient(g,axis=1),np.gradient(g,axis=0)); r.grid('paper',g,n/np.linalg.norm(n,axis=2,keepdims=True),g[...,[0,2]],'ece8da')
            r.box('paper',s*.076,.0,0,.146,.0045,.208,'d8d2c0',.0008,'y')
        r.decal = True
        for i in range(9): r.face('paper',(.026,.0168-.0002*i,-.075+i*.017),(.055+.045*np.sin(i*2.1)**2,-.0035,0),(0,0,-.0016),'6a7078')
        r.decal = False; r.tube('wood',[(-.10,.020,.03),(-.02,.021,-.075)],.0037,'c8a24a',8,caps=True)
    with r.place(3.42,.835,4.30,30),r.old(.4):          # 돋보기
        a = np.linspace(0,2*np.pi,33); r.tube('steel',np.stack([.040*np.cos(a),0*a+.006,.040*np.sin(a)],1),.0035,'8f9593',10); r.lathe('clear',0,.004,0,[(.001,.004),(.022,.003),(.038,.001)],'dfe8e6',28); r.tube('gloss',[(.043,.006,0),(.055,.006,0),(.062,.007,0),(.140,.007,0)],[.0035,.0035,.0065,.0075],'2a2a28',14,caps=True)
    # 개수대 곁에 접어 둔 걸레
    for x,z,c,k in ((3.44,4.98,'c9c4b2',8),(6.42,2.20,'9fb0b0',-12)):
        with r.place(x,.835,z,k): r.box('cloth2',0,0,0,.15,.009,.105,c,.004,'y'); r.box('cloth2',-.006,.009,.004,.142,.008,.094,c,.004,'y'); r.box('cloth2',.030,.017,.002,.070,.007,.090,c,.0035,'y')
    cabinet(r,.235,3.18,90,at,1); cabinet(r,.235,4.40,90,at,2)
    globe(r,.23,1.86,3.02); r.box('card',.24,1.86,3.44,.30,.20,.24,'b08d5e',.005,'y'); r.box('card',.25,1.86,4.2,.32,.24,.40,'a98a60',.005,'y'); r.box('card',.25,1.86,4.70,.28,.16,.34,'bd9b6b',.005,'y')
    telescope(r,.55,5.45)
    shelf(r,SPAN+.22,2*SPAN-.22,at,3); shelf(r,2*SPAN+.22,LAB-.25,at,4)
    # 장 위의 화분과 상자
    for x,s in ((4.4,1.),(6.7,.8)): plant(r,x,.728,.30,s)
    r.box('card',9.1,.728,.27,.34,.17,.24,'b08d5e',.005,'y'); r.box('wood',10.0,.728,.28,.42,.05,.27,PALE,.004,'y')
    for i in range(6): r.rock('rock',9.84+.065*i,.775,.27+.03*(i%2),.028,['8a8078','b39a72','5c6064'][i%3],i+70,.7,True)
    # 벽 그림
    def pin(name,y,z,w,h):
        r.thin = True; r.face('pic',(.007,y,z+w/2),(0,0,-w),(0,h,0),uv=at[name]); r.thin = False
    pin('strata',2.10,3.2,.50,.70); pin('coast',2.12,4.35,.90,.643)
    r.face('pic',(9.28,1.12,DEEP-.02),(-.44,0,0),(0,.586,0),uv=at['rocks'])
    curtains(r)
    # 쓰레기통, 빗자루 걸이
    r.lathe('paint',10.7,0,6.45,[(.12,0),(.15,.34),(.156,.34),(.156,.35),(.145,.35),(.117,.01),(.001,.01)],'6f8f9a',18); r.solid(10.54,6.29,10.86,6.61)
    # 스위치와 콘센트
    for y in (1.18,): r.box('paint',1.62,y,DEEP-.005,.07,.12,.012,'d9d5c6',.002,'Z'); r.box('paint',1.62,y+.045,DEEP-.013,.022,.034,.006,'c4c0b2',.001,'Z')


def microscope(r,x,y,z,yaw):
    """학생용 현미경. 굽은 팔, 재물대와 집게, 대물렌즈 셋, 거울."""
    cream,black,steel = 'dcd8ca','2c3032','9aa09e'
    with r.place(x,y,z,yaw),r.old(.38):
        r.box('enamel',0,0,-.045,.105,.020,.065,'353b3d',.006)
        for s in (-1,1): r.box('enamel',s*.036,0,.030,.033,.018,.115,'353b3d',.006)
        a = np.linspace(0,1,13); r.tube('enamel',np.stack([0*a,.016+.215*a,-.052-.040*np.sin(a*np.pi)+.012*a],1),.0135,cream,18,caps=True)
        r.box('enamel',0,.094,.014,.108,.008,.100,black,.002); r.disc('paint',(0,.1024,.022),(0,1,0),.010,'101112',18)
        for s in (-1,1): r.lathe('steel',s*.038,.102,-.018,[(.005,0),(.005,.006),(.001,.008)],steel,12); r.tube('steel',[(s*.038,.107,-.018),(s*.030,.105,.012),(s*.020,.1035,.034)],.0016,steel,8,caps=True)
        r.box('clear',0,.1026,.022,.076,.0012,.026,'dfe8e6',0)
        with r.place(0,.052,.022,0,-38): r.tube('enamel',[(0,-.003,0),(0,.003,0)],.024,black,24,caps=True); r.disc('lens',(0,.0034,0),(0,1,0),.021,'8d9a9c',24)
        with r.place(0,.215,-.03,0,-26):
            r.tube('enamel',[(0,-.012,.03),(0,.118,.03)],.0155,cream,22,caps=True); r.tube('steel',[(0,.118,.03),(0,.124,.03)],.0165,steel,22,caps=True); r.tube('gloss',[(0,.124,.03),(0,.150,.03),(0,.152,.03),(0,.166,.03)],[.0115,.0115,.0140,.0140],black,22,caps=True); r.disc('lens',(0,.1665,.03),(0,1,0),.008,'20303a',16)
            r.box('enamel',0,-.024,.012,.030,.030,.046,cream,.006)
        r.lathe('steel',0,.166,.020,[(.001,-.004),(.022,-.004),(.024,.004),(.018,.013),(.001,.015)],steel,24)
        for k,(l,c) in enumerate(((.040,'b8483e'),(.030,'c9a13a'),(.022,'3f6f8c'))):
            q = np.radians(90+120*k); lean = .0 if k==0 else .42; o = np.array([.013*np.cos(q),.163,.020+.013*np.sin(q)]) if k else np.array([0,.163,.022]); v = np.array([np.cos(q)*lean,-1,np.sin(q)*lean]); v /= np.linalg.norm(v)
            r.tube('steel',[o,o+v*l*.72,o+v*l],[.0072,.0068,.0042],steel,14,caps=True); r.tube('gloss',[o+v*l*.50,o+v*l*.58],.0074,c,14)
        for s in (-1,1): r.tube('gloss',[(s*.012,.060,-.082),(s*.034,.060,-.082),(s*.0345,.060,-.082),(s*.050,.060,-.082)],[.006,.006,.018,.018],black,22,caps=True); r.tube('gloss',[(s*.050,.060,-.082),(s*.060,.060,-.082)],.010,black,18,caps=True)


def plant(r,x,y,z,s):
    rng = np.random.default_rng(abs(int(x*100)))
    r.lathe('paint',x,y,z,[(.001,.002),(.055*s,0),(.078*s,.13*s),(.086*s,.13*s),(.086*s,.15*s),(.074*s,.15*s),(.070*s,.135*s)],'a4694a',36); r.disc('cork',(x,y+.136*s,z),(0,1,0),.072*s,'4a3a2c',24)
    r.lathe('paint',x,y-.001,z,[(.001,.001),(.088*s,.001),(.098*s,.018*s),(.094*s,.018*s),(.084*s,.005)],'8f5c42',36)
    r.thin = True
    for i in range(30):          # 가운데가 접힌 긴 잎. 안쪽 잎은 서고 바깥 잎은 늘어진다.
        a = i*2.39996+rng.uniform(-.3,.3); out = (i+.5)/30; l = (.20+.13*out+rng.uniform(-.03,.03))*s; lift = 1.25-.85*out; w = rng.uniform(.013,.019)*s
        t = np.linspace(0,1,9); rise = lift*l*t-(.30+.75*out)*l*t**2.3*.9; q = np.stack([np.cos(a)*l*t*(.26+.38*out)+.018*s*np.cos(a),rise,np.sin(a)*l*t*(.26+.38*out)+.018*s*np.sin(a)],1)+[x,y+.136*s,z]
        side = np.array([-np.sin(a),0,np.cos(a)]); k = (w*np.minimum(1,t*5+.35)*np.sqrt(np.clip(1-t**2.4,0,1)))[:,None]
        g = np.stack([q-side*k,q-[0,1,0]*k*.35,q+side*k],0); n = np.cross(np.gradient(g,axis=1),np.gradient(g,axis=0)); n /= np.maximum(np.linalg.norm(n,axis=2,keepdims=True),1e-9); n *= np.sign(n[...,1:2]+1e-6)
        r.grid('leaf',g,n,np.zeros((3,9,2)),['6f9450','7fa35c','5f8446','8fa862'][i%4],size=(.10,.03),shade=np.stack([.92+0*t,1.18+0*t,.92+0*t])*(.75+.35*t))
    r.thin = False


def corridor(r,at):
    # 북쪽 끝 방화문. 계단으로 이어진다.
    a,b = HALL0+.18,HALL1-.18; m = (a+b)/2
    for s in (-1,1):
        q = m+s*(b-a)/4; w = (b-a)/2-.008
        r.box('paint',NORTH-.03,0,q,.045,2.10,w,'8fa39c',.004,'xy'); r.box('gloss',NORTH-.006,1.25,q,.004,.62,.20,'3a4444',.001,'x')
        r.box('metal',NORTH+.012,.98,q-s*(w/2-.07),.03,.13,.028,STEEL,.004,'x')
    r.box('metal',NORTH,2.10,m,.09,.06,b-a+.10,'73827c',.004); 
    for s in (-1,1): r.box('metal',NORTH,0,m+s*((b-a)/2+.025),.09,2.13,.05,'73827c',.004,'y')
    r.box('paint',NORTH+.03,2.30,m,.06,.18,.42,'e8efe8',.004,'x'); r.face('pic',(NORTH+.061,2.305,m+.205),(0,0,-.41),(0,.17,0),uv=at['exit'])
    # 교실 이름표
    for x,name in ((REAR[1]+.28,'lab'),(FRONT[0]-.28,'lab')):
        z = HALL0+.20; r.box('wood',x,2.30,z,.026,.125,.38,PALE,.003,grain='z')
        for s in (-1,1): r.face('pic',(x+s*.0135,2.305,z+s*.18),(0,0,-s*.36),(0,.115,0),uv=at[name])
        r.box('metal',x,2.42,HALL0+.10,.012,.012,.20,STEEL,.002,'z')
    # 게시판
    r.box('wood',13.35,1.10,HALL0+.018,1.75,1.0,.032,OAK,.005,'z'); r.box('felt',13.35,1.14,HALL0+.036,1.67,.92,.006,'6f8068',.001,'z')
    for name,x,y,w,h in (('news',12.75,1.42,.36,.48),('festa',13.17,1.38,.34,.453),('clubs',13.57,1.45,.32,.427),('calendar',13.95,1.40,.30,.42)):
        r.face('pic',(x-w/2,y,HALL0+.0405),(w,0,0),(0,h,0),uv=at[name])
        for s in (-1,1): r.tube('paint',[(x+s*(w/2-.02),y+h-.02,HALL0+.040),(x+s*(w/2-.02),y+h-.02,HALL0+.048)],.005,'c8a24a',7,caps=True)
    # 소화기
    with r.place(11.75,0,HALL0+.14):
        r.lathe('gloss',0,.02,0,[(.001,0),(.070,.0),(.074,.012),(.074,.36),(.055,.42),(.022,.44),(.022,.47)],'a83228',20); r.box('gloss',0,.49,0,.03,.04,.10,'26282a',.004); r.tube('leather',[(0,.50,.04),(.07,.48,.07),(.095,.32,.07),(.09,.16,.05)],.010,'1c1c1b',8,caps=True)
        r.solid(-.1,-.14,.12,.1)
    r.face('pic',(11.65,.98,HALL0+.004),(.20,0,0),(0,.064,0),uv=at['fire'])
    # 복도 창 밑 수돗가
    x0,x1 = 5.5,8.4; m = (x0+x1)/2; z = HALL1-.26
    r.box('terrazzo',m,.62,z,x1-x0,.10,.52,'a9a69a',.014,'Z'); r.box('terrazzo',m,.72,z-.235,x1-x0,.09,.05,'a9a69a',.012,'y'); r.box('terrazzo',m,.72,z+.235,x1-x0,.13,.05,'a9a69a',.012,'yZ')
    for x in (x0+.025,x1-.025): r.box('terrazzo',x,.72,z,.05,.09,.42,'a9a69a',.012,'y')
    r.box('tile',m,0,z+.03,x1-x0-.20,.62,.40,'c9cdc4',.004,'yYZ')
    for x in (x0+.75,x1-.75): r.lathe('iron',x,.7195,z,[(.040,0),(.040,.003),(.030,.0035),(.027,.0015)],'a4a9a6',26); r.disc('paint',(x,.7212,z),(0,1,0),.027,'1a1b1a',20)
    for i in range(4):
        x = x0+.42+i*.69; r.tube('steel',[(x,1.02,HALL1-.02),(x,1.02,HALL1-.14),(x,1.0,HALL1-.175),(x,.95,HALL1-.18)],.012,'a9aeab',10,caps=True); r.lathe('steel',x,1.035,HALL1-.10,[(.010,0),(.010,.018),(.024,.022),(.024,.032),(.001,.034)],'a9aeab',10)
    r.tube('steel',[(x0+.1,1.02,HALL1-.018),(x1-.1,1.02,HALL1-.018)],.012,'8e9391',8); r.solid(x0,HALL1-.54,x1,HALL1)
    for i,x in enumerate((x0+.55,x1-.5)): r.box('soap',x,.812,z+.235,.07,.024,.045,['d9c35e','dfe3d6'][i],.008)
    # 우산꽂이
    with r.place(2.55,0,HALL0+.17):
        for y in (.06,.42): 
            for s in (-1,1): r.tube('metal',[(-.42,y,s*.10),(.42,y,s*.10)],.007,'5e6a68',7)
            for i in range(8): r.tube('metal',[(-.42+i*.12,y,-.10),(-.42+i*.12,y,.10)],.005,'5e6a68',6)
        for sx in (-1,1):
            for s in (-1,1): r.tube('metal',[(sx*.42,0,s*.10),(sx*.42,.43,s*.10)],.009,'5e6a68',7)
        r.box('metal',0,.012,0,.86,.018,.21,'5e6a68',.004); r.solid(-.45,-.17,.45,.13)
        umbrella(r,-.24,.03,.01,'e4e9e8',True); umbrella(r,.12,.03,-.01,'2d3438')


def umbrella(r,x,y,z,tint,vinyl=False):
    with r.place(x,y,z,40,5,3):
        r.tube('metal',[(0,0,0),(0,.10,0)],.004,'b2b7b4',7); r.lathe('vinyl' if vinyl else 'cloth',0,.08,0,[(.006,0),(.030,.10),(.036,.30),(.028,.50),(.010,.56)],tint,12); r.tube('metal',[(0,.6,0),(0,.70,0)],.0045,'b2b7b4',7)
        a = np.linspace(0,np.pi,9); r.tube('paint',np.r_[[[0,.68,0],[0,.78,0]],np.stack([.035-.035*np.cos(a),.78+.035*np.sin(a),0*a],1),[[.07,.75,0]]],.008,'e6e4da' if vinyl else '3a2c20',8,caps=True)


def panes(r):
    """유리는 빛을 재지 않고 따로 그린다."""
    r.object = 'panes'
    z = -OUT+.05
    for k in range(3):
        x = frames((k+.5)*SPAN,WIDE)
        for i in range(4):
            if not (k==0 and i==OPEN): r.face('pane',(x[i],SILL+.03,z),(x[i+1]-x[i],0,0),(0,HEAD-.43-SILL,0),uv=(k*4+i,1.46,k*4+i+.813,0))
            r.face('pane',(x[i],HEAD-.38,z),(x[i+1]-x[i],0,0),(0,.36,0),uv=(k*4+i+20,.36,k*4+i+20.813,0))
    for k,m in enumerate(WEST):
        a,b = m-WEST_WIDE/2,min(m+WEST_WIDE/2,SOUTH-.05); r.face('pane',(b,SILL+.03,HALL1+.21),(a-b,0,0),(0,HEAD-SILL-.05,0),uv=(40+k*4,1.85,40+k*4+b-a,0))
    r.object = 'frost'
    z = DEEP+WALL/2
    posts = [REAR[1]+.04,3.2,4.9,6.6,8.2,FRONT[0]-.04]
    for a,b in zip(posts,posts[1:]):
        r.face('frost',(a+.04,1.01,z),(b-a-.08,0,0),(0,1.0,0),'dfe6e0'); r.face('frost',(b-.04,1.01,z),(a-b+.08,0,0),(0,1.0,0),'dfe6e0')
    for x,t in ((sum(FRONT)/2,z-.03),(sum(REAR)/2+.93,z+.047)):
        for s in (1,-1): r.face('frost',(x-s*.41,.95,t),(s*.82,0,0),(0,.95,0),'dfe6e0')
    r.object = 'room'


def build(r,at):
    with r.old(.15): shell(r)
    tubes = lights(r)
    with r.old(.20): blackboard(r,at); furnish(r,at); corner(r,at)
    with r.old(.20): corridor(r,at)
    panes(r)
    lamps = [dict(kind=0,o=(k*SPAN+.225,SILL,-OUT),u=(WIDE,0,0),v=(0,HEAD-SILL,0),n=(0,0,1),rgb=(1,1,1)) for k in range(3)]
    for m in WEST:
        a,b = m-WEST_WIDE/2,min(m+WEST_WIDE/2,SOUTH-.05); lamps.append(dict(kind=0,o=(a,SILL,HALL1+.25),u=(b-a,0,0),v=(0,HEAD-SILL,0),n=(0,0,-1),rgb=(1,1,1)))
    for o,u,v,n,room in tubes: lamps.append(dict(kind=1,o=o,u=u,v=v,n=np.array(n)/np.linalg.norm(n),rgb=np.array((1.,.985,.93))*7.))
    wins = [[round(k*SPAN+.225,4),round((k+1)*SPAN-.225,4)] for k in range(3)]
    west = [[round(m-WEST_WIDE/2,4),round(min(m+WEST_WIDE/2,SOUTH-.05),4)] for m in WEST]
    walls = [(-.2,-.4,LAB+.2,.0),(-.12,0,0,DEEP),(NORTH-.1,DEEP,REAR[0],HALL0),(REAR[1],DEEP,SOUTH,HALL0),(LAB,0,LAB+WALL,DEEP),
             (NORTH-.1,HALL0,NORTH,HALL1),(SOUTH,HALL0,SOUTH+.1,HALL1),(NORTH,HALL1,SOUTH,HALL1+.1)]
    facts = dict(kind='school',tube=[1.,.985,.94],safe=[1.,.10,.03],lamps='auto',windows=wins,west=west,sill=SILL,head=HEAD,top=TOP,lab=LAB,deep=DEEP,hall=[HALL0,HALL1],
                 step=[LAB-1.16,.6,LAB,5.2,.14],walls=[[round(float(v),3) for v in w] for w in walls],
                 # 자리 x·z, 닿는 거리, 바라보는 쪽 x·z, 하는 일
                 switches=[[1.62,DEEP,1.,0,1,'light']])
    facts['probe'] = [[4.7,1.45,3.35,TOP]]      # 비침을 찍는 자리와 천장 높이
    return lamps,facts
