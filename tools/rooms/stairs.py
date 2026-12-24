"""학교 현관(신발장)과 1층에서 4층까지의 계단, 층마다 작은 홀. 지학실 복도 끝 방화문의 바깥쪽이다.

좌표는 science.py 와 같은 틀을 쓴다. x 남쪽으로, z 창에서 안쪽으로. y 는 1층 마루에서 위로 잰다.
창은 tools/world/school.py 가 그리는 바깥 창틀 자리에 맞춘다.
"""
import numpy as np
from kit import linear
from science import CREAM,DADO,CEIL,OAK,DARK,PALE,STEEL,GREY,SUN,OUT,SEATS,bump,away,dirt_wall,row,wall_x,sashes,frames,stool,desk,chair,umbrella,plant,cabinet,shelf,telescope,globe

DENSITY = 30.
BASE = 24.06                             # 1층 마루의 세계 높이
FLOOR = [0.,3.04,6.64,10.24]
TOP = [2.72,3.0,3.0,3.0]                 # 층마다 마루에서 천장까지
HIGH = FLOOR[3]+TOP[3]
SILL = [24.4+3.6*i-BASE for i in range(4)]
NORTH,MID0,MID1,SOUTH = -7.85,-3.61,-3.49,-.16
WELL = (-1.89,-1.76)                     # 두 계단 사이의 틈
JOG,FIRE = 6.80,-.87                     # 방화문이 선 튀어나온 벽
LAND,EDGE,BACK = 1.50,4.30,9.0           # 계단참 끝, 홀 끝, 안쪽 벽
PORCH,STEP = -.12,3.90                   # 신 신는 바닥의 높이와 마루가 시작하는 자리
DOOR = (-7.55,-3.77)
BAY = (-7.205,-3.93)                     # 홀의 창
SHAFT = (-3.49,-.225)                    # 계단실 창
TONE = ['5c8a68','c08f3c','4f7f9c','a85c48']   # 층마다 다른 색. 벽의 띠와 층 표시에 쓴다
TREAD,LINO = 'a7a396','7f8d78'


WAY = [(FIRE,7.9,-1.2,5.2),(-1.2,5.2,-1.0,EDGE),(-1.2,5.2,-2.6,EDGE),(FIRE,7.9,-5.4,8.2),(-5.4,8.2,-5.4,9.),(-2.2,6.4,-5.6,5.6),(-5.6,5.6,-5.6,1.2)]   # 홀에서 다닌 길


def dirt_hall(p):
    """홀의 비닐 바닥. 문과 계단을 오간 자리는 탁하고, 벽 밑에는 왁스가 누렇게 남았다."""
    x,z = p[...,0],p[...,2]; way = np.max([bump(away(x,z,q),.46) for q in WAY],0)
    edge = np.minimum(np.minimum(x-NORTH,np.where(z>JOG,FIRE,SOUTH)-x),np.minimum(BACK-z,np.where(x<MID0,np.minimum(z+.0,MID0-x+np.where(z>EDGE,9,0)),z-EDGE+9*(x>MID1)))).clip(0)
    return (1+.04*way-.22*bump(edge,.07))[...,None]*(1-bump(edge,.30)[...,None]*np.array([0,.03,.14])),(.32+.45*way).clip(0,.9)


def dirt_porch(p):
    """신을 신는 바닥. 문간에는 모래와 빗물 자국, 신발장 밑에는 때"""
    x,z = p[...,0],p[...,2]; sand = bump(z-.2,.9); under = np.maximum.reduce([bump(x-NORTH-.40,.10),bump(MID0-.40-x,.10),bump(abs(x+5.73)-.40,.10)])*(z>.8); wet = bump(np.hypot((x+5.66)*.55,z-1.0),.6)
    return (1-.16*under-.12*wet)[...,None]*(1+sand[...,None]*np.array([.06,.03,-.06])),(.25+.35*wet+.35*under+.25*sand).clip(0,.9)


def dirt_step(a,b,back):
    """디딤판. 벽 쪽과 안쪽 구석에 때가 끼고 가운데는 발에 닳아 매끈하다."""
    def dirt(p):
        x,z = p[...,0],p[...,2]; side = np.minimum(x-a,b-x).clip(0); corner = np.maximum(bump(side,.09),.8*bump(z-back,.05)); mid = bump(np.abs(x-(a+b)/2),.36)
        return (1-.34*corner+.07*mid)[...,None]*np.ones(3),(.18+.60*corner).clip(0,.9)
    return dirt


KNOCK = [(MID0,EDGE,.13),(MID1,EDGE,.13),(FIRE,JOG,.15),(FIRE,JOG+.12,.09),(FIRE,BACK-.12,.09),(-4.385,BACK,.12),(-6.415,BACK,.12),(BAY[0],0,.10),(BAY[1],0,.10),(MID0,3.12,.08),(MID0,2.08,.08)]   # 부딪히는 모서리와 문 옆: x, z, 번지는 폭


def on(line):
    """벽의 때를 바닥 높이에 맞춘다. line 은 높이 또는 (z0,y0,z1,y1)"""
    def dirt(p):
        q = np.array(p); q[...,1] -= line if np.isscalar(line) else line[1]+(line[3]-line[1])*(p[...,2]-line[0])/(line[2]-line[0]); q[...,1] = np.clip(q[...,1],0,3); shade,wear = dirt_wall(q); x,y,z = q[...,0],q[...,1],q[...,2]
        hit = np.max([bump(np.hypot(x-a,z-b),w*1.8) for a,b,w in KNOCK],0)*(np.exp(-y/.35)*.6+bump(y-.85,.42)); rail = 0 if np.isscalar(line) else bump(y-.80,.09)*(.5+.5*np.sin(z*5.3+x))
        return shade*(1-.10*np.minimum(hit,1))[...,None],np.maximum(wear,np.maximum(.86*hit,.62*rail)).clip(0,.92)
    return dirt


def wall_z(r,z,x0,x1,face,holes=(),y1=3.0,low=DADO,high=CREAM,dado=.95,y0=0.,dirt=None):
    """z 에 선 벽. face=1 이면 +z 쪽이 방 안. holes 는 (x0,x1,y0,y1)."""
    def strip(a,b,c,d):
        for lo,hi,mat,tint in ((c,min(d,dado),'paint',low),(max(c,dado),d,'plaster',high)):
            if b-a>1e-4 and hi-lo>1e-4:
                spot = ((a,lo,z),(b-a,0,0),(a,lo)) if face>0 else ((b,lo,z),(a-b,0,0),(-b,lo))
                if dirt: r.rough(mat,spot[0],spot[1],(0,hi-lo,0),tint,dirt,shift=spot[2])
                else: r.face(mat,spot[0],spot[1],(0,hi-lo,0),tint,shift=spot[2])
    x = x0
    for a,b,c,d in sorted(holes):
        strip(x,a,y0,y1); strip(a,b,y0,c); strip(a,b,d,y1); x = b
    strip(x,x1,y0,y1)


def flights(i):
    """i 층에서 오르는 두 줄의 (디딤 수, 한 단 높이, 디딤 깊이, 참 높이)"""
    rise = FLOOR[i+1]-FLOOR[i]; n = 10 if i==0 else 11
    return n,rise/(2*n),(EDGE-LAND)/(n-1),FLOOR[i]+rise/2


def treads(i):
    """디딤판 하나하나: 줄(0 오르는 쪽, 1 꺾인 뒤), z0, z1, 높이"""
    n,h,d,mid = flights(i)
    for k in range(1,n):
        yield 0,EDGE-k*d,EDGE-(k-1)*d,FLOOR[i]+k*h
        yield 1,LAND+(k-1)*d,LAND+k*d,mid+k*h


SIDE = ((WELL[1],SOUTH),(MID1,WELL[0]))


def stairway(r):
    # 벽. 창 있는 벽은 네 층이 이어진다.
    holes = [(SHAFT[0],SHAFT[1],flights(0)[3],SILL[0]+1.9)]+[(SHAFT[0],SHAFT[1],SILL[i],SILL[i]+1.9) for i in (1,2,3)]
    for a,b in ((MID1,SHAFT[0]),(SHAFT[1],SOUTH)):
        if b-a>1e-4: r.face('plaster',(a,0,0),(b-a,0,0),(0,HIGH,0),CREAM)
    edge = [0,*[v for q in holes for v in q[2:]],HIGH]
    for c,d in zip(edge[::2],edge[1::2]): r.face('plaster',(SHAFT[0],c,0),(SHAFT[1]-SHAFT[0],0,0),(0,d-c,0),CREAM,shift=(0,c))
    for a,b,c,d in holes: reveal(r,a,b,c,d)
    r.face('plaster',(MID1,0,EDGE),(0,0,-EDGE),(0,HIGH,0),CREAM,density=.8); r.face('plaster',(SOUTH,0,0),(0,0,EDGE),(0,HIGH,0),CREAM,density=.8)
    r.face('plaster',(MID1,HIGH,0),(SOUTH-MID1,0,0),(0,0,EDGE),CEIL,density=.7)
    for i in range(3):
        n,h,d,mid = flights(i); slope = np.array([0,mid-FLOOR[i],-(EDGE-LAND)]); up = np.array([0,mid-FLOOR[i],EDGE-LAND])
        for side,z0,z1,y in treads(i):
            a,b = SIDE[side]; m = (a+b)/2
            r.box('terrazzo',m,y-h,(z0+z1)/2,b-a,h,z1-z0,TREAD,.006,'yxX'+('z' if side==0 else 'Z'))
            u0,u1 = (z0,z1-.05) if side==0 else (z0+.05,z1); r.decal = True; r.rough('terrazzo',(a,y+.0012,u1),(b-a,0,0),(0,0,u0-u1),TREAD,dirt_step(a,b,z0 if side==0 else z1),.09); r.decal = False
            q = z1-.025 if side==0 else z0+.025; r.box('vinyl',m,y-.004,q,b-a-.06,.009,.045,'4b5450',.002,'y')
        # 계단 밑면과 옆판
        a,b = SIDE[0]; r.face('plaster',(b,FLOOR[i]-.18,EDGE),(a-b-.045,0,0),slope,CEIL)
        a,b = SIDE[1]; r.face('plaster',(a,mid-.18,LAND),(b-a+.045,0,0),up,CEIL)
        x = WELL[1]; r.face('paint',(x-.045,mid-.18,LAND),-slope,(0,.43,0),'c3bfae'); r.face('paint',(x+.004,FLOOR[i]-.18,EDGE),slope,(0,.43,0),'c3bfae'); r.face('paint',(x-.045,FLOOR[i]+.25,EDGE),(.049,0,0),slope,'c3bfae')
        x = WELL[0]; r.face('paint',(x+.045,FLOOR[i+1]-.18,EDGE),-up,(0,.43,0),'c3bfae'); r.face('paint',(x-.004,mid-.18,LAND),up,(0,.43,0),'c3bfae'); r.face('paint',(x+.045,mid+.25,LAND),(-.049,0,0),up,'c3bfae')
        # 계단참
        r.rough('lino',(MID1,mid,LAND),(SOUTH-MID1,0,0),(0,0,-LAND),LINO,lambda p: ((1-.24*bump(np.minimum(np.minimum(p[...,0]-MID1,SOUTH-p[...,0]),p[...,2]),.09)-.08*bump(p[...,2]-.85,.4))[...,None]*np.ones(3),.35+.35*bump(p[...,2]-.85,.42)),density=1.4); r.face('plaster',(MID1,mid-.18,0),(SOUTH-MID1,0,0),(0,0,LAND),CEIL)
        r.face('paint',(MID1,mid-.18,LAND),(SOUTH-MID1,0,0),(0,.18,0),'c3bfae'); r.box('paint',(MID1+SOUTH)/2,mid-.18,.06,SOUTH-MID1,.18,.10,'c3bfae',.004,'xXyY')
        # 걸레받이 삼아 칠한 아래쪽 벽. 계단을 따라 기운다.
        r.rough('paint',(SOUTH-.004,mid,LAND),-slope,(0,.95,0),DADO,on((LAND,mid,EDGE,FLOOR[i]))); r.rough('paint',(MID1+.004,FLOOR[i+1],EDGE),-up,(0,.95,0),DADO,on((LAND,mid,EDGE,FLOOR[i+1])))
        r.rough('paint',(SOUTH-.004,mid,0),(0,0,LAND),(0,.95,0),DADO,on(mid)); r.rough('paint',(MID1+.004,mid,LAND),(0,0,-LAND),(0,.95,0),DADO,on(mid))
        # 난간
        for x,p,q in ((WELL[1]-.02,np.array([0,FLOOR[i],EDGE]),np.array([0,mid,LAND])),(WELL[0]+.02,np.array([0,mid,LAND]),np.array([0,FLOOR[i+1],EDGE]))):
            at = lambda t,y: tuple(p+(q-p)*t+[x,y,0])
            rail = [at(0,.93),at(1,.93)]; end = 0 if p[2]==EDGE else 1; x0,y0,z0 = rail[end]
            rail.insert(2*end,(x0,y0,z0+.075))          # 홀 쪽 끝은 기둥을 지나 조금 더 나온다. 여기서 끊으면 기둥 머리가 흰 조각으로 보인다
            r.tube('wood',rail,.026,'8a5c36',20,caps=True); r.tube('metal',[at(0,.89),at(1,.89)],.012,'6d8079',6)
            for k in range(15): t = (k+.5)/15; r.tube('metal',[at(t,.20),at(t,.89)],.0075,'6d8079',6)
            for t in (.0,1.): r.box('metal',x,at(t,0)[1]-.02,at(t,0)[2],.036,.93,.036,'6d8079',.003,'y')
        r.tube('wood',[(WELL[1]-.02,mid+.93,LAND),(WELL[1]-.02,mid+.93,LAND-.05),(WELL[0]+.02,mid+.93,LAND-.05),(WELL[0]+.02,mid+.93,LAND)],.026,'8a5c36',20)
        # 창 앞 막대. 참이 창 가운데를 지난다.
        for y in (.45,.78,1.08): r.tube('steel',[(MID1,mid+y,.10),(SOUTH,mid+y,.10)],.016,'a9aeab',16)
        for x in (-2.6,-1.05): r.tube('steel',[(x,mid,.10),(x,mid+1.08,.10)],.014,'a9aeab',8)
        # 벽 손잡이
        for x,p,q in ((SOUTH-.07,(FLOOR[i],EDGE),(mid,LAND)),(MID1+.07,(mid,LAND),(FLOOR[i+1],EDGE))):
            r.tube('wood',[(x,p[0]+.80,p[1]),(x,q[0]+.80,q[1])],.019,'9a6b40',18,caps=True)
            for t in (.1,.5,.9): y = p[0]+(q[0]-p[0])*t+.79; z = p[1]+(q[1]-p[1])*t; r.tube('metal',[(x,y,z),(x,y-.05,z),(x+(.07 if x>-1 else -.07),y-.05,z)],.007,STEEL,6)
    # 층 바닥의 옆면
    for i in (1,2,3): r.face('paint',(SOUTH,FLOOR[i]-.36,EDGE),(MID1-SOUTH,0,0),(0,.36,0),'c3bfae')
    # 1층 계단 밑은 막아 창고로 쓴다.
    n,h,d,mid = flights(0); x = WELL[1]-.05
    for k in range(n-1):
        z0,z1 = LAND+k*d,LAND+(k+1)*d; r.face('plaster',(x,0,z1),(0,0,z0-z1),(0,mid+k*h-.10,0),CREAM)
    with r.place((MID1+x)/2,0,EDGE):
        w = x-MID1; r.face('paint',(-w/2,0,0),(w,0,0),(0,.95,0),DADO); r.face('plaster',(-w/2,.95,0),(w,0,0),(0,FLOOR[1]-.36-.95,0),CREAM)
        r.box('wood',-.1,0,.02,.86,1.92,.035,'8f7350',.004,'yz',grain='y'); r.box('metal',.24,.95,.045,.03,.10,.02,STEEL,.003,'z')
        for s in (-1,1): r.box('wood',-.1+s*.46,0,.02,.06,1.98,.05,DARK,.004,'yz',grain='y')
        r.box('wood',-.1,1.92,.02,.98,.06,.05,DARK,.004,'z')
    # 맨 위층 난간
    a,b = WELL[1]-.05,SOUTH; y = FLOOR[3]; z = EDGE+.03
    r.tube('wood',[(a,y+1.05,z),(b,y+1.05,z)],.026,'8a5c36',20); r.tube('metal',[(a,y+.10,z),(b,y+.10,z)],.010,'6d8079',6)
    for k in range(16): x = a+(b-a)*(k+.5)/16; r.tube('metal',[(x,y+.10,z),(x,y+1.04,z)],.0075,'6d8079',6)
    for x in (a+.01,(a+b)/2): r.box('metal',x,y,z,.036,1.05,.036,'6d8079',.003,'y')


def reveal(r,a,b,c,d):
    """창 둘레의 벽 두께"""
    r.face('plaster',(a,c,0),(0,0,-OUT),(0,d-c,0),CREAM); r.face('plaster',(b,c,-OUT),(0,0,OUT),(0,d-c,0),CREAM); r.face('plaster',(a,d,-OUT),(b-a,0,0),(0,0,OUT),CREAM)
    r.box('worn',(a+b)/2,c-.04,-.13,b-a,.04,.34,'c6b48f',.008,'z')


def firedoor(r,at,name=None,light=True):
    """+z 를 보는 두 짝 철문"""
    for s in (-1,1):
        r.box('paint',s*.465,0,.02,.922,2.10,.045,'8fa39c',.004,'yz'); r.box('gloss',s*.465,1.25,.044,.20,.62,.004,'3a4444',.001,'z')
        r.box('metal',s*.07,.98,.052,.028,.13,.03,STEEL,.004,'z'); r.box('metal',s*.965,0,.02,.05,2.13,.09,'73827c',.004,'yz')
    r.box('metal',0,2.10,.02,1.98,.06,.09,'73827c',.004,'z')
    if light: r.box('paint',0,2.30,.03,.42,.18,.06,'e8efe8',.004,'z'); r.face('pic',(-.205,2.305,.061),(.41,0,0),(0,.17,0),uv=at['exit'])
    if name: r.box('wood',1.22,1.62,.012,.40,.125,.024,PALE,.003,'z'); r.face('pic',(1.03,1.625,.0245),(.38,0,0),(0,.115,0),uv=at[name])


def board(r,at,w,pins,h=1.0):
    """+z 를 보는 게시판. pins 는 (그림, 왼쪽, 아래, 폭, 높이)."""
    r.box('wood',0,0,.018,w,h,.032,OAK,.005,'z'); r.box('felt',0,.04,.036,w-.08,h-.08,.006,'6f8068',.001,'z')
    for name,x,y,a,b in pins:
        r.face('pic',(x,y,.0405),(a,0,0),(0,b,0),uv=at[name])
        for s in (.02,a-.02): r.tube('paint',[(x+s,y+b-.02,.040),(x+s,y+b-.02,.048)],.005,'c8a24a',7,caps=True)


def extinguisher(r,at):
    r.lathe('gloss',0,.02,0,[(.001,0),(.070,.0),(.074,.012),(.074,.36),(.055,.42),(.022,.44),(.022,.47)],'a83228',20); r.box('gloss',0,.49,0,.03,.04,.10,'26282a',.004)
    r.tube('leather',[(0,.50,.04),(.07,.48,.07),(.095,.32,.07),(.09,.16,.05)],.010,'1c1c1b',8,caps=True); r.face('pic',(-.10,.98,-.136),(.20,0,0),(0,.064,0),uv=at['fire']); r.solid(-.1,-.14,.12,.1)


def tap(r,x):
    """벽에서 나와 둥글게 굽은 수도꼭지. 손잡이는 홈이 다섯 난 둥근 것이다."""
    a = np.linspace(0,np.pi/2,9)[:,None]; bend = np.array([x,.86,.135])+np.array([0,0,1])*.040*np.sin(a)+np.array([0,1,0])*.040*(np.cos(a)-1)
    r.lathe('steel',x,.868,.10,[(.015,0),(.012,.006),(.008,.010),(.008,.024)],'a9aeab',18)
    r.tube('steel',[(x,.86,.004),(x,.86,.010),(x,.86,.011)],[.024,.024,.012],'a9aeab',22); r.tube('steel',np.r_[[[x,.86,.01],[x,.86,.10]],bend,[[x,.800,.175]]],.0115,'a9aeab',18,caps=True); r.lathe('steel',x,.796,.175,[(.007,0),(.0135,0),(.0135,.016),(.0115,.018)],'a9aeab',18)
    a = np.linspace(0,-2*np.pi,41); k = .021+.003*np.cos(a*5); d = np.stack([np.cos(a),0*a,np.sin(a)],1); up = np.array([0,1.,0])
    g = np.stack([[x,.892,.10]+d*k[:,None],[x,.902,.10]+d*k[:,None],[x,.905,.10]+d*k[:,None]*.8,[x,.906,.10]+d*.001]); n = np.stack([d,d*.8+up*.6,d*.2+up,0*d+up]); r.grid('steel',g,n/np.linalg.norm(n,axis=2,keepdims=True),g[...,[0,2]],'a9aeab')


def sink(r,at,w):
    """+z 를 보는 수돗가. 창 아래에 붙인다."""
    r.box('terrazzo',0,.62,.26,w,.10,.52,'a9a69a',.014,'z')
    for z,h in ((.495,.09),(.025,.13)): r.box('terrazzo',0,.72,z,w,h,.05,'a9a69a',.012,'y')
    for s in (-1,1): r.box('terrazzo',s*(w/2-.025),.72,.26,.05,.09,.42,'a9a69a',.012,'y')
    r.box('tile',0,0,.23,w-.2,.62,.40,'c9cdc4',.004,'yYz'); n = round(w/.7)
    for i in range(n):
        x = (i+.5)*w/n-w/2; tap(r,x)
    for s in (-1,1): r.lathe('iron',s*w*.27,.7195,.26,[(.040,0),(.040,.003),(.030,.0035),(.027,.0015)],'a4a9a6',26); r.disc('paint',(s*w*.27,.7212,.26),(0,1,0),.027,'1a1b1a',20)
    r.box('soap',-w/4,.812,.495,.07,.024,.045,'d9c35e',.008); r.box('soap',w/3,.812,.495,.07,.024,.045,'dfe3d6',.008); r.solid(-w/2,0,w/2,.54)


# 신의 뼈대: 앞뒤 자리, 반폭, 높이. 뒤쪽 다섯은 발 넣는 구멍이 열려 있다.
LAST = np.array([(-.124,.012,.064),(-.112,.026,.067),(-.078,.032,.060),(-.038,.031,.055),(-.004,.035,.063),(.006,.036,.062),(.034,.041,.051),(.062,.045,.043),(.085,.043,.040),(.106,.034,.034),(.118,.021,.025),(.124,.004,.012)])


def shoe(r,kind,tone,trim=None):
    """발끝이 +z 를 보는 신 한 짝. kind 는 실내화 indoor, 끈 없는 단화 loafer, 끈 구두 laced."""
    shut = np.array([(1,.10),(1.,.50),(.86,.75),(.60,.93),(.30,.99),(0,1.)]); gape = np.array([(1,.10),(1.03,.55),(.92,1.),(.78,.97),(.66,.28),(0,.26)])
    whole = lambda q: np.r_[q,(q*[-1,1])[:-1][::-1]]
    p = np.array([[(x*w,y*h,z) for x,y in whole(gape if k<5 else shut)] for k,(z,w,h) in enumerate(LAST)])
    n = np.cross(np.gradient(p,axis=1),np.gradient(p,axis=0)); n /= np.maximum(np.linalg.norm(n,axis=2,keepdims=True),1e-9)
    deep = np.ones(p.shape[:2]); deep[:5,3:8] = [.62,.30,.24,.30,.62]; ratio = lambda c: linear(c)/linear(tone)
    shade = np.broadcast_to(deep[...,None],p.shape).copy(); zs = LAST[:,0]
    def cut(z):      # z 자리의 단면 하나
        k = min(np.searchsorted(zs,z)-1,len(zs)-2); f = (z-zs[k])/(zs[k+1]-zs[k]); return [q[k]*(1-f)+q[k+1]*f for q in (p,n,shade)]
    if kind=='indoor': edge,front = .070,ratio(trim)             # 고무 앞코
    else: edge,front = .068,np.ones(3)*.86
    c = cut(edge); k = np.searchsorted(zs,edge); shade[k:] *= front; seam = [c[2]*(.8 if kind=='indoor' else .45),c[2]*front]
    P,N,S = [np.concatenate(q) for q in ((p[:k],[c[0]]*2,p[k:]),(n[:k],[c[1]]*2,n[k:]),(shade[:k],seam,shade[k:]))]
    r.grid('cloth' if kind=='indoor' else 'leather',P,N,np.stack([P[...,0],P[...,2]],-1),tone,density=.6,shade=S)
    def strap(z0,z1,lift,tint,half=slice(None),mat='cloth'):        # 등을 가로지르는 띠
        q = [cut(z) for z in (z0,z1)]; g = np.stack([v[0]+v[1]*lift for v in q])[:,half]; r.grid(mat,g,np.stack([v[1] for v in q])[:,half],g[...,[0,2]],tint,density=.5)
    if kind=='indoor': strap(.010,.036,.0022,'c9c4b4')
    elif kind=='loafer': strap(.020,.042,.0024,tone,mat='leather')
    else:
        for z in (.012,.025,.038,.051): strap(z,z+.0055,.0030,'8a8378',slice(3,8))
    # 고무창과 굽
    w = LAST[:,1]+.0055; z = LAST[:,0]*1.045; ring = np.r_[np.stack([w,0*w,z],1),np.stack([-w,0*w,z],1)[::-1]]; ring = np.r_[ring,ring[:1]][::-1]
    out = ring*[1,0,.35]; out /= np.linalg.norm(out,axis=1,keepdims=True); r.grid('card',np.stack([ring,ring+[0,.012,0]]),np.stack([out,out]),np.zeros((2,len(ring),2)),'ddd7c6' if kind=='indoor' else '2a2420',density=.5)


def tag(r,x,y,z,k):
    """칸 아래 널에 붙인 이름표. 바랜 정도가 다르고 몇 장은 떨어졌다."""
    if .60<k<.70: return
    r.decal = True; r.face('paper',(x-.026,y+.002,z),(.052,0,0),(0,.013,0),['ebe6d6','e2d8bc','d8ccaa'][int(k*97)%3])
    r.face('paper',(x-.016-.004*np.sin(k*50),y+.0065,z+.0006),(.030+.006*np.sin(k*90),0,0),(0,.0035,0),'6c6a68'); r.decal = False


def lockers(r,w,seed,h=1.62,d=.38):
    """+z 를 보는 나무 신발장. 칸마다 실내화나 구두가 들었다."""
    rng = np.random.default_rng(seed); n = round(w/.29); rows = 6; c = w/n; e = (h-.10)/rows
    r.box('wood',0,0,d/2,w,.07,d-.03,DARK,.004,'yY'); r.box('worn',0,h-.03,d/2,w+.02,.03,d+.02,OAK,.006)
    r.face('wood',(-w/2,.07,.012),(w,0,0),(0,h-.10,0),'8d7049')
    for i in range(n+1): r.box('wood',-w/2+i*c,.07,d/2,.018,h-.10,d,PALE if i%3 else OAK,.002,'yYz',grain='y')
    for j in range(rows):
        y = .07+j*e; r.box('wood',0,y,d/2,w,.018,d-.012,PALE,.002,'xXz')
        for i in range(n):
            k = rng.random(); x = -w/2+(i+.5)*c; t = y+.018; tag(r,x,y+.0005,d-.0055,k)
            if k<.38: continue
            tone = ['e8e6dc','dcdad0','efece2','3a342f','5a4334'][int(rng.integers(0,5))]; turn = rng.normal(0,5); back = rng.uniform(0,.05)
            for s in (-1,1):
                with r.place(x+s*.055,t,d-.17-back,turn+s*3): shoe(r,'indoor',tone,['4f7a68','b25a4a','4a6a92'][seed%3]) if tone[0] in 'de' else shoe(r,'laced' if k>.72 else 'loafer',tone)
    r.solid(-w/2,0,w/2,d)


def slats(r,x0,x1,z0,z1,y):
    """마루 앞에 까는 나무 발판"""
    n = 6
    for i in range(n): r.box('worn',(x0+x1)/2,y+.03,z0+(z1-z0)*(i+.5)/n,x1-x0,.022,(z1-z0)/n-.018,'b0885a',.004)
    for t in (.08,.5,.92): r.box('wood',x0+(x1-x0)*t,y,(z0+z1)/2,.05,.03,z1-z0-.02,'8f6c44',.002,'yY',grain='z')


def halls(r,at):
    for i,(y,h) in enumerate(zip(FLOOR,TOP)):
        r.level = (round(y-.2,3),round(y+1.6,3))
        with r.place(0,y,0):
            z0 = STEP if i==0 else 0.
            r.rough('lino',(NORTH,0,BACK),(MID0-NORTH,0,0),(0,0,z0-BACK),LINO,dirt_hall,density=1.4); r.rough('lino',(MID0,0,BACK),(SOUTH-MID0,0,0),(0,0,EDGE-BACK),LINO,dirt_hall)
            r.face('board',(NORTH,h,0),(MID0-NORTH,0,0),(0,0,BACK),CEIL,density=.6); r.face('board',(MID0,h,EDGE),(SOUTH-MID0,0,0),(0,0,BACK-EDGE),CEIL,density=.6)
            if i<3: r.face('paint',(MID1,h,EDGE),(SOUTH-MID1,0,0),(0,.001,0),CEIL)
            base = PORCH if i==0 else 0.
            soil = on(y); wall_x(r,NORTH,0,BACK,1,y1=h,dirt=soil); wall_x(r,MID0,0,EDGE,-1,y1=h,dirt=soil); wall_z(r,BACK,NORTH,FIRE,-1,y1=h,dirt=soil)
            r.rough('plaster',(MID0,0,EDGE),(MID1-MID0,0,0),(0,h,0),CREAM,soil); wall_x(r,SOUTH,EDGE,JOG,-1,y1=h,dirt=soil); wall_z(r,JOG,FIRE,SOUTH,-1,y1=h,dirt=soil); wall_x(r,FIRE,JOG,BACK,-1,y1=h,dirt=soil)
            if i==0:
                wall_z(r,0,NORTH,MID0,1,[(DOOR[0],DOOR[1],PORCH,2.22)],y1=h,y0=PORCH)
                a,b = DOOR; r.face('plaster',(a,PORCH,0),(0,0,-OUT),(0,2.22-PORCH,0),CREAM); r.face('plaster',(b,PORCH,-OUT),(0,0,OUT),(0,2.22-PORCH,0),CREAM); r.face('plaster',(a,2.22,-OUT),(b-a,0,0),(0,0,OUT),CREAM)
            else:
                s = SILL[i]-y; wall_z(r,0,NORTH,MID0,1,[(BAY[0],BAY[1],s,s+1.9)],y1=h,dirt=soil); reveal(r,*BAY,s,s+1.9)
            # 걸레받이
            r.box('wood',NORTH+.012,0,(z0+BACK)/2,.024,.095,BACK-z0,DARK,.004,'yxzZ',grain='z'); r.box('wood',(NORTH+FIRE)/2,0,BACK-.012,FIRE-NORTH,.095,.024,DARK,.004,'yxXZ')
            # 층마다 색이 다른 띠
            q = .004; w = .045; r.face('paint',(NORTH+q,.95,BACK),(0,0,z0-BACK),(0,w,0),TONE[i]); r.face('paint',(MID0-q,.95,z0),(0,0,EDGE-z0),(0,w,0),TONE[i])
            r.face('paint',(SOUTH-q,.95,EDGE),(0,0,JOG-EDGE),(0,w,0),TONE[i]); r.face('paint',(SOUTH,.95,JOG-q),(FIRE-SOUTH,0,0),(0,w,0),TONE[i])
            for c,d in ((FIRE,-4.385),(-6.415,NORTH)): r.face('paint',(c,.95,BACK-q),(d-c,0,0),(0,w,0),TONE[i])
            # 보
            r.box('plaster',(NORTH+SOUTH)/2,h-.26,EDGE+.12,SOUTH-NORTH,.26,.24,CREAM,.010,'YxX',density=.7)
            with r.place(FIRE,0,(JOG+BACK)/2,-90): firedoor(r,at,('staff','library','physics','lab')[i],i==3)
            with r.place(-5.4,0,BACK,180): firedoor(r,at)
            # 층 표시와 시계
            with r.place(-2.55,0,BACK,180): r.face('pic',(-.30,1.45,.004),(.60,0,0),(0,.60,0),uv=at[f'f{i+1}'])
            r.disc('pic',(NORTH+.05,2.30,6.2),(1,0,0),.155,seg=28,uv=at['clock']); r.tube('metal',[(NORTH,2.30,6.2),(NORTH+.055,2.30,6.2)],.165,'5c6462',28)
            with r.place(-1.35,0,BACK-.14,180): extinguisher(r,at)
            r.face('pic',(MID0-.004,1.62,3.55),(0,0,-.45),(0,.15,0),uv=at['slow']) if i else None
        r.level = None


def genkan(r,at):
    r.level = (-.4,1.2)
    r.rough('terrazzo',(NORTH,PORCH,STEP),(MID0-NORTH,0,0),(0,0,-STEP-OUT),'9a988e',dirt_porch); r.box('worn',(NORTH+MID0)/2,-.05,STEP+.02,MID0-NORTH,.052,.11,OAK,.010,'xXZ'); r.face('paint',(MID0,PORCH,STEP),(NORTH-MID0,0,0),(0,.12,0),'8f8c80')
    r.box('felt',sum(DOOR)/2,PORCH,.62,2.6,.016,.80,'59605a',.004,'y')
    # 녹색 철문 네 짝. 유리는 젖빛이다.
    a,b = DOOR; w = (b-a)/4
    for j in range(4):
        m = a+w*(j+.5); z = -.20+(.03 if j in (0,3) else 0)
        for s in (-1,1): r.box('paint',m+s*(w/2-.035),PORCH,z,.07,2.33,.04,'3d5a52',.004,'y')
        for y,h in ((0,.34),(1.00,.08),(2.245,.09)): r.box('paint',m,PORCH+y,z,w-.13,h,.036,'3d5a52',.004)
        r.box('steel',m+(.36 if j%2==0 else -.36),PORCH+.88,z+.035,.025,.36,.03,'a9aeab',.005)
    r.box('metal',(a+b)/2,PORCH,-.14,b-a,.02,.20,'8e9391',.003,'y')
    # 신발장. 가운데 한 줄은 앞뒤로 쓴다.
    with r.place(0,PORCH,0):
        with r.place(NORTH,0,2.30,90): lockers(r,2.90,1)
        with r.place(MID0,0,2.30,-90): lockers(r,2.90,2)
        with r.place(-5.73,0,2.55,90): lockers(r,2.32,0)
        with r.place(-5.73,0,2.55,-90): lockers(r,2.32,4)
    for z in (1.37,3.73): r.box('wood',-5.73,PORCH,z,.78,1.64,.03,OAK,.004,'y',grain='y')
    for x,z,k in ((-6.62,3.60,172),(-6.50,3.61,177)):          # 벗어 놓은 구두 한 켤레
        with r.place(x,PORCH+.052,z,k): shoe(r,'laced','4a3528')
    slats(r,-7.40,-6.20,3.36,3.86,PORCH); slats(r,-5.25,-4.06,3.36,3.86,PORCH)
    r.box('gloss',-5.73,PORCH+1.62,2.4,.30,.004,.42,'7d6a3a',.001); plant(r,-5.73,PORCH+1.62,3.2,1.1)
    # 우산꽂이
    with r.place(-7.63,PORCH,.42,90):
        for y in (.06,.42):
            for s in (-1,1): r.tube('metal',[(-.30,y,s*.10),(.30,y,s*.10)],.007,'5e6a68',7)
            for k in range(6): r.tube('metal',[(-.30+k*.12,y,-.10),(-.30+k*.12,y,.10)],.005,'5e6a68',6)
        for sx in (-1,1):
            for s in (-1,1): r.tube('metal',[(sx*.30,0,s*.10),(sx*.30,.43,s*.10)],.009,'5e6a68',7)
        umbrella(r,-.12,.03,.01,'e4e9e8',True); umbrella(r,.13,.03,-.01,'34506a'); umbrella(r,-.24,.03,-.02,'7a3f3a'); umbrella(r,.25,.03,.01,'2c2f2e'); r.solid(-.33,-.14,.33,.14)
    r.level = (-.2,1.6)
    # 마루 쪽
    with r.place(NORTH,1.02,7.55,90): board(r,at,2.1,[('guide',-.98,.17,.62,.667),('festa',-.28,.28,.36,.48),('lost',.16,.20,.36,.48),('health',.60,.30,.36,.48)])
    with r.place(-6.98,0,BACK,180):
        r.box('wood',0,0,.17,.80,.92,.32,'b48b58',.005,'z',grain='y'); r.face('pic',(-.32,.70,.334),(.64,0,0),(0,.137,0),uv=at['slipper'])
        for j in range(2):
            for k in range(4): r.box('felt',-.29+k*.19,.922+j*.0,.10+j*.15,.085,.05,.13,'6d4a3c',.02,'y')
        r.solid(-.42,0,.42,.34)
    r.face('pic',(NORTH+.004,1.42,4.95),(0,0,-.70),(0,.25,0),uv=at['shoes'])
    with r.place(SOUTH,0,5.5,-90):
        r.box('worn',0,.40,.24,1.5,.035,.36,'b0885a',.008); [r.box('metal',s*.60,0,.24,.04,.40,.30,GREY,.004,'yY') for s in (-1,1)]; r.solid(-.76,0,.76,.42)
    r.level = None


def framed(r,at,name,z,y,w,h):
    """북쪽 벽에 건 액자"""
    with r.place(NORTH,y,z,90):
        r.box('wood',0,0,.012,w+.07,h+.07,.022,PALE,.004,'z'); r.face('pic',(-w/2,.035,.0236),(w,0,0),(0,h,0),uv=at[name])


def library(r,at):
    """2층. 도서실 앞이라 낮은 책장과 돌려줄 책을 실은 수레가 있다."""
    with r.place(NORTH,0,3.75,90):
        shelf(r,-1.6,1.6,at,21)
        for k,(x,t) in enumerate(((-1.25,'7a3a32'),(-.98,'3c5468'),(-.70,'52664e'))):
            with r.place(x,.728,.26,0,-14): r.box('card',0,0,0,.17,.235,.022,t,.003); r.face('pic',(-.06,.07,.0115),(.12,0,0),(0,.12,0),uv=at[f'cover{k}'])
        r.box('wood',.35,.728,.28,.40,.05,.26,OAK,.004); [r.box('card',.22+j*.085,.778,.28,.07,.17-.02*(j%2),.20,['8f7a4c','6d3f3a','44606e','c4b48c'][j],.002) for j in range(4)]
        plant(r,1.25,.728,.27,.8)
    framed(r,at,'bookpost',3.05,1.42,.42,.56); framed(r,at,'week',4.45,1.46,.60,.44)
    with r.place(SOUTH-.32,0,5.5,-90):
        for y in (.16,.52,.88): r.box('worn',0,y,0,.88,.022,.40,OAK,.004); r.box('wood',0,y+.022,-.19,.84,.05,.016,PALE,.002)
        for sx in (-1,1):
            r.box('wood',sx*.44,.10,0,.024,1.02,.40,PALE,.005,grain='y')
            for sz in (-1,1): r.tube('leather',[(sx*.38-.014,.045,sz*.15),(sx*.38+.014,.045,sz*.15)],.045,'2a2c2c',12,caps=True)
        g = np.random.default_rng(8)
        for y in (.182,.542,.902):
            q = -.41
            while q<(.36 if y<.8 else .02):
                row(r,at,g,q,.36 if y<.8 else .02,y,.07,.26); break
        r.solid(-.46,-.21,.46,.21)
    stool(r,-4.3,3.6)


def science(r,at):
    """3층. 이과실 앞이라 표본장과 모형을 내놓았다."""
    for z,k in ((2.55,41),(3.80,42)): cabinet(r,NORTH+.23,z,90,at,k,1)
    framed(r,at,'strata',4.95,1.30,.50,.70); framed(r,at,'rocks',5.62,1.30,.52,.70)
    with r.place(SOUTH-.30,0,5.5,-90):
        r.box('worn',0,.70,0,1.20,.03,.50,'b0885a',.006); [r.box('metal',sx*.55,0,sz*.20,.03,.70,.03,GREY,.003,'yY') for sx in (-1,1) for sz in (-1,1)]; r.box('metal',0,.62,.22,1.07,.05,.02,GREY,.002)
        globe(r,-.32,.73,0); r.solid(-.62,-.26,.62,.26)
        # 분자 모형과 물이 든 플라스크
        c = np.array([.12,.80,.02]); pts = [c+.085*np.array([np.cos(a),.25*np.sin(2*a)+.25,np.sin(a)]) for a in np.arange(6)*np.pi/3]
        for j,p in enumerate(pts):
            r.lathe('gloss',p[0],p[1]-.024,p[2],[(.024*np.sin(t)+.0005,.024-.024*np.cos(t)) for t in np.linspace(0,np.pi,13)],'2c2e30' if j%2 else 'b0382e',24); r.tube('metal',[p,pts[(j+1)%6]],.005,'b9bdb8',12)
        r.box('card',.42,.73,.02,.24,.035,.18,'3c5468',.003); r.box('card',.42,.765,.01,.22,.03,.17,'c4b484',.003)


def atelier(r,at):
    """4층. 미술실과 지학실 앞. 학생 그림과 망원경"""
    for k,z in enumerate((1.62,2.42,3.22,4.02,4.82,5.62)): framed(r,at,f'paint{k}',z,1.34,.56,.42)
    with r.place(NORTH+.004,1.86,4.15,90): r.face('pic',(-.55,.0,0),(1.10,0,0),(0,.15,0),uv=at['show'])
    telescope(r,-7.25,8.35)
    # 이젤과 그리다 만 그림
    with r.place(SOUTH-.42,0,5.7,-72):
        for s in (-1,1): r.tube('wood',[(s*.30,0,.16),(s*.06,1.62,-.06)],.014,PALE,7,caps=True)
        r.tube('wood',[(0,0,-.38),(0,1.50,-.06)],.014,PALE,7,caps=True); r.box('wood',0,.74,.10,.62,.03,.07,PALE,.004)
        with r.place(0,.77,.09,0,-8): r.box('card',0,0,0,.66,.50,.02,'d8d0bc',.002); r.face('pic',(-.32,.01,.0108),(.64,0,0),(0,.48,0),uv=at['paint0'])
        r.solid(-.32,-.36,.32,.2)
    stool(r,-1.25,5.35,20); r.solid(-1.40,5.20,-1.10,5.50)


def upper(r,at):
    mid = sum(BAY)/2
    for i in (1,2,3):
        r.level = (round(FLOOR[i]-.2,3),round(FLOOR[i]+1.6,3))
        with r.place(0,FLOOR[i],0):
            pins = {1:[('books',-.86,.30,.36,.48),('calendar',-.40,.26,.32,.448),('rota',.04,.40,.48,.343)],2:[('news',-.84,.30,.36,.48),('rota',-.38,.40,.48,.343),('photo1',.26,.30,.42,.28)],3:[('clubs',-.84,.26,.38,.507),('festa',-.36,.30,.36,.48),('photo0',.10,.44,.36,.24),('photo2',.50,.22,.36,.24)]}[i]
            with r.place(NORTH,1.02,7.55,90): board(r,at,2.0,pins)
            if i in (1,3):
                with r.place(mid,0,0): sink(r,at,2.8)
                r.face('pic',(NORTH+.004,1.35,.62),(0,0,-.40),(0,.12,0),uv=at['water'])
            if i==2:
                # 창가에 모아 둔 책상
                for k,(x,z,q) in enumerate(((-6.6,.72,0),(-5.75,.74,0),(-4.75,.80,8))): desk(r,x,z,180+q); r.solid(x-.34,z-.26,x+.34,z+.26)
                chair(r,-6.55,1.28,185); chair(r,-4.85,1.42,150); r.solid(-6.76,1.06,-6.34,1.5); r.solid(-5.08,1.18,-4.62,1.66)
                plant(r,-5.75,.70,.72,1.)
            with r.place(MID0,0,2.6,-90):
                # 청소 도구함
                r.box('paint',0,0,.24,.90,1.78,.46,'8d9c98',.006,'yz'); [r.box('metal',s*.05,.88,.475,.02,.12,.02,STEEL,.003,'z') for s in (-1,1)]; r.box('metal',0,.03,.4705,.006,1.72,.002,'4a5552',.0005,'z')
                for s in (-1,1): r.box('metal',s*.22,1.52,.471,.24,.012,.003,'5d6a66',.001,'z'); r.box('metal',s*.22,1.47,.471,.24,.012,.003,'5d6a66',.001,'z')
                r.face('pic',(-.35,1.12,.4712),(.24,0,0),(0,.064,0),uv=at['shut']); r.solid(-.47,0,.47,.48)
            (library,science,atelier)[i-1](r,at)
        r.level = None


def lights(r):
    out = []
    def fitting(x,y,z,yaw=0):
        with r.place(x,y,z,yaw):
            r.box('paint',0,-.055,0,1.27,.055,.15,'dcdcd4',.006,'Y')
            for s in (-1,1):
                r.tube('tube0',[(-.60,-.082,s*.045),(.60,-.082,s*.045)],.0155,'ffffff',8,.4)
                for e in (-1,1): r.box('paint',e*.615,-.105,s*.045,.022,.05,.032,'e6e6de',.003,'Y')
        u = np.array([1.2,0,0]) if yaw==0 else np.array([0,0,1.2]); v = np.array([0,0,.13]) if yaw==0 else np.array([-.13,0,0])
        out.append(dict(kind=1,o=np.array([x,y-.112,z])-u/2-v/2,u=u,v=v,n=(0,-1,0),rgb=np.array((1.,.985,.93))*7.))
        # 갓 없는 등이라 옆과 천장으로도 퍼진다.
        for k in (-1,1):
            side = np.array([0,0,k*1.]) if yaw==0 else np.array([k*1.,0,0]); w = np.array([0,.06,0])+side*.03
            n = np.cross(u,w); n = n/np.linalg.norm(n); n = n if n[1]>0 else -n; n = n*.5+side*.866
            out.append(dict(kind=1,o=np.array([x,y-.15,z])+side*.14-u/2-w/2,u=u,v=w,n=tuple(n/np.linalg.norm(n)),rgb=np.array((1.,.96,.92))*4.))
    for y,h in zip(FLOOR,TOP):
        fitting(-6.0,y+h,6.9); fitting(-2.4,y+h,6.9)
        if y>0: fitting(-5.7,y+h,2.2)
    for x in (-6.80,-4.65): fitting(x,TOP[0],2.0,90)
    for i in range(2): fitting(-1.8,flights(i+1)[3]-.18,.80)
    fitting(-1.8,HIGH,1.6)
    return out


def panes(r):
    r.object = 'panes'; z = -OUT+.05; k = 0
    for i in range(1,4):
        for a,b in (BAY,SHAFT):
            x = frames((a+b)/2,b-a); y = SILL[i]
            for j in range(4):
                r.face('pane',(x[j],y+.03,z),(x[j+1]-x[j],0,0),(0,1.47,0),uv=(k*4+j,1.46,k*4+j+.813,0)); r.face('pane',(x[j],y+1.52,z),(x[j+1]-x[j],0,0),(0,.36,0),uv=(k*4+j+40,.36,k*4+j+40.813,0))
            k += 1
    a,b = SHAFT; y = flights(0)[3]; r.face('pane',(a,y+.02,z),(b-a,0,0),(0,SILL[0]+1.87-y,0),uv=(90,.7,93.2,0))
    r.object = 'frost'; a,b = DOOR; w = (b-a)/4
    for j in range(4):
        q = -.20+(.03 if j in (0,3) else 0)
        for y,h in ((.33,.68),(1.07,1.18)): r.face('frost',(a+w*j+.05,PORCH+y,q),(w-.10,0,0),(0,h,0),'dfe6e0')
    r.object = 'room'


def frames_in(r):
    """안쪽에서 보이는 알루미늄 창짝"""
    for i in range(1,4):
        for a,b in (BAY,SHAFT):
            with r.place(0,SILL[i]-.90,0): sashes(r,frames((a+b)/2,b-a),1)
    a,b = SHAFT; y = flights(0)[3]; z = -OUT+.055; top = SILL[0]+1.9
    for x in frames((a+b)/2,b-a): r.box('metal',np.clip(x,a+.02,b-.02),y,z,.045,top-y,.06,'b3bab6',.003,'yYz')
    for t in (y,top-.408,top-.04): r.box('metal',(a+b)/2,t,z,b-a,.04,.08,'b3bab6',.003,'z')


def build(r,at):
    with r.old(.15): stairway(r); halls(r,at)
    with r.old(.24): genkan(r,at); upper(r,at)
    frames_in(r); panes(r); lamps = lights(r)
    for i in range(1,4):
        for a,b in (BAY,SHAFT): lamps.append(dict(kind=0,o=(a,SILL[i],-OUT),u=(b-a,0,0),v=(0,1.9,0),n=(0,0,1),rgb=(1,1,1)))
    a,b = SHAFT; y = flights(0)[3]; lamps.append(dict(kind=0,o=(a,y,-OUT),u=(b-a,0,0),v=(0,SILL[0]+1.9-y,0),n=(0,0,1),rgb=(1,1,1)))
    a,b = DOOR; lamps.append(dict(kind=3,o=(a+.05,PORCH+.33,-.165),u=(b-a-.1,0,0),v=(0,1.92,0),n=(0,0,1),rgb=(.50,.52,.53)))
    # 디디는 자리: x0, z0, x1, z1, 높이
    floors = [(NORTH,-OUT,MID0,STEP,PORCH),(NORTH,STEP,MID0,BACK,0),(MID0,EDGE,SOUTH,BACK,0)]
    for i in (1,2,3): floors += [(NORTH,0,MID0,BACK,FLOOR[i]),(MID0,EDGE,SOUTH,BACK,FLOOR[i])]
    for i in range(3):
        floors.append((MID1,0,SOUTH,LAND,flights(i)[3])); floors += [(SIDE[s][0],z0,SIDE[s][1],z1,y) for s,z0,z1,y in treads(i)]
    walls = [(-8.1,-.3,.1,.02),(-8.1,-.3,NORTH,9.2),(SOUTH,-.3,.1,9.2),(FIRE,JOG,.1,9.2),(-8.1,BACK,.1,9.2),(MID0,0,MID1,EDGE),(WELL[0],LAND,WELL[1],EDGE),
             (MID1,LAND,WELL[1],EDGE,-1.,1.),(MID1,0,SOUTH,LAND,-1.,1.),(MID1,0,SOUTH,.14,1.,HIGH),(WELL[0],EDGE-.05,SOUTH,EDGE+.05,FLOOR[3]-.2,HIGH)]
    wins = [[BAY[0],SILL[i],BAY[1],SILL[i]+1.9] for i in (1,2,3)]+[[SHAFT[0],SILL[i],SHAFT[1],SILL[i]+1.9] for i in (1,2,3)]+[[DOOR[0],PORCH+.33,DOOR[1],2.1]]
    num = lambda rows: [[round(float(v),3) for v in w] for w in rows]
    return lamps,dict(kind='stairs',top=HIGH,boxes=[[NORTH,0,SOUTH,BACK],[0,999,0,999]],bulbs=[],wins=num(wins),walls=num(walls),floors=num(floors),switches=[],tube=[1.,.985,.94],safe=[1.,.10,.03],lamps='on')
