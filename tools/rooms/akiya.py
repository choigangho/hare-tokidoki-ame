"""빈집(空き家). 툇마루, 다다미방 둘, 흙바닥 부엌. 할머니가 부엌만 텃밭 창고로 쓴다.

툇마루 앞에 바다를 보고 섰을 때 오른쪽이 x, 마루 끝에서 집 안쪽이 z, 마당 높이에서 위가 y 다.
"""
import numpy as np
from science import bump,away
from kiriya import kettle
from stairs import shoe

DENSITY = 56.
LIFT = 3.0                               # 어두운 방에 눈이 익은 만큼 되비친 빛을 밝힌다
SUN = (-.045,.731,-.680)                 # 낮(Alley.AIR[0])에 빛이 오는 쪽
W,D = 10.,5.40                           # 집 전체
PORCH,MAT = .42,.46                      # 툇마루와 다다미 높이
E0,E1 = .92,4.56                         # 툇마루와 방의 경계, 방의 뒷벽
R8,R6 = (0.,3.64),(3.72,6.45)            # 여덟 장 방과 여섯 장 방
DOMA = 6.57                              # 흙바닥 부엌이 시작되는 자리
LINTEL,CEIL,BARN = 2.22,2.86,3.30        # 문 위 가로대, 방 천장, 부엌 천장
OPENING = (.91,2.73)                     # 덧문이 떨어지고 밀려 트인 자리
HALF = (4.62,5.46)                       # 덧문 하나만 밀린 자리
STEP = (3.72,1.83,3.65)                  # 두 방 사이로 지나는 자리의 z
SLIDE = (1.95,3.60)                      # 여섯 장 방에서 부엌으로 내려서는 자리의 z
DOOR = (8.30,9.16)                       # 부엌문
SKYLIGHT = (8.10,1.10,8.75,1.95)
LEAK = (2.95,3.62)                       # 비가 새는 자리
HOLE = (2.50,3.20,3.42,4.02)             # 떨어져 나간 천장널
POST,BEAM,BOARD,WALL,CLAY = '5f4a34','54412e','7a6648','a3987a','8d8570'
LANE = [(1.8,.0,1.8,3.0),(1.8,2.7,5.2,2.7),(5.2,2.7,7.4,2.8),(5.1,.4,5.1,2.7)]


def path(x,z,wide):
    return np.max([bump(away(x,z,q),wide) for q in LANE],0)


def leak(p):
    """새는 자리에서 번진 물 얼룩. 가장자리에 때가 몰려 테가 진다."""
    x,z = p[...,0],p[...,2]; far = np.hypot(x-LEAK[0],(z-LEAK[1])*.85)+.07*np.sin(x*9+z*4)+.05*np.sin(z*13-x*6); return 1/(1+np.exp((far-.62)/.05)),np.exp(-((far-.62)/.05)**2)


def dirt_mat(p):
    x,z = p[...,0],p[...,2]; wet,ring = leak(p) if x.mean()<R6[0] else (0*x,0*x); sun = np.exp(-(z-E0)/.9); lane = path(x,z,.30)
    dust = .5+.5*np.sin(x*2.3+z*1.1)*np.sin(z*3.1-x)
    c = (1+.16*sun+.05*lane-.10*dust)[...,None]*np.ones(3); c *= 1-wet[...,None]*[.70,.72,.74]; c *= 1-ring[...,None]*[.30,.36,.44]
    return c,(.22+.25*lane+.55*wet+.3*ring+.12*dust).clip(0,1)


def dirt_porch(p):
    x,z = p[...,0],p[...,2]; rain = np.exp(-z/.34)*(bump(x-1.8,1.1)+.8*bump(x-5.0,.6)); lane = path(x,z,.28)
    return (1.02+.22*rain.clip(0,1)-.20*np.exp(-(E0-z).clip(0)/.07)+.05*lane)[...,None]*[1.,1.-0,1.02],(.45+.45*rain+.15*lane).clip(0,1)


def dirt_wall(p):
    x,y,z = p[...,0],p[...,1],p[...,2]; drip = bump(x-3.2,.55)*bump(z-4.3,.7)*(.4+.6*(y/CEIL)) if x.max()<R8[1]+.1 else 0*x
    foot = np.exp(-(y-MAT).clip(0)/.10); high = np.exp(-(CEIL-y).clip(0)/.16); run = .5+.5*np.sin(x*23+z*19+2*np.sin(y*1.7))
    return (1-.26*foot-.18*high)[...,None]*(1-(drip*(.45+.35*run))[...,None]*np.array([.8,.95,1.1])).clip(.1),(.16+.30*foot+.78*drip).clip(0,.95)


def dirt_ceiling(p):
    x,z = p[...,0],p[...,2]; far = np.hypot(x-LEAK[0],z-LEAK[1])+.09*np.sin(x*7+z*5); wet = 1/(1+np.exp((far-.95)/.10)); ring = np.exp(-((far-.95)/.06)**2)
    return (1-(.52*wet+.30*ring))[...,None]*np.ones(3),(.25+.6*wet+.3*ring).clip(0,1)


def dirt_doma(p):
    x,z = p[...,0],p[...,2]; way = np.maximum(bump(away(x,z,(8.7,.0,8.7,3.6)),.36),bump(away(x,z,(7.2,2.8,9.0,3.4)),.34)); edge = np.minimum.reduce([x-DOMA,W-x,z,D-z]).clip(0); wet = bump(np.hypot(x-8.6,z-4.75),.6)
    return (1+.12*way-.30*bump(edge,.16)-.34*wet)[...,None]*[1.,.97,.92],(.55-.25*way+.30*bump(edge,.3)+.2*wet).clip(0,.9)


def dirt_barn(p):
    x,y,z = p[...,0],p[...,1],p[...,2]; soot = bump(np.hypot(x-W,z-3.4),1.2)*(y/BARN).clip(0,1)+.45*(y/BARN).clip(0,1)**3; foot = np.exp(-y/.16)
    return (1-.62*soot-.36*foot).clip(.12)[...,None]*[1.,.96,.90],(.30+.4*foot+.35*soot).clip(0,.9)


def plaster(r,x0,x1,y0,y1,dirt,tint=WALL,mat='plaster',step=.14):
    r.rough(mat,(x0,y0,0),(x1-x0,0,0),(0,y1-y0,0),tint,dirt,step,1.,(x0,y0))


def mats(r,x0,z0,rows,skip=()):
    """다다미를 깐다. rows 는 (칸 x, 칸 z, 가로 1 세로 0). 칸은 91cm"""
    u = .91
    for i,(a,b,flat) in enumerate(rows):
        if i in skip: continue
        x,z = x0+a*u,z0+b*u; w,d = (2*u,u) if flat else (u,2*u); e = .0025
        o,s,t = ((x+e,MAT,z+d-e),(w-2*e,0,0),(0,0,-d+2*e)) if flat else ((x+w-e,MAT,z+d-e),(0,0,-d+2*e),(-w+2*e,0,0))
        r.rough('tatami',o,s,t,('b59c62','ad955e','b9a168')[i%3],dirt_mat,.09,1.,(i*2.3,i*1.7))
        o,s,t = (np.array(q) for q in (o,s,t)); k = t/np.linalg.norm(t); r.decal = True
        for q in (0,np.linalg.norm(t)-.03): r.rough('cloth',o+k*q+[0,.0012,0],s,k*.03,'4a5440',dirt_mat,.12,.6)     # 긴 변에 댄 천
        r.decal = False


def shell(r):
    # 여덟 장 방과 여섯 장 방. 여섯 장 방의 안쪽 한 장은 들려 벽에 기대 있다
    mats(r,R8[0],E0,[(0,0,1),(2,0,1),(0,1,0),(1,1,1),(1,2,1),(3,1,0),(0,3,1),(2,3,1)])
    mats(r,R6[0],E0,[(0,0,1),(2,0,0),(0,1,0),(1,1,0),(2,2,0),(0,3,1)],skip=(5,))
    a,b = R6[0],E1; bare = lambda p:((1-.5*np.exp(-(E1-p[...,2]).clip(0)/.2))[...,None]*np.ones(3),.7+0*p[...,0])
    for k in range(6): r.box('wood',a+.91,MAT-.062-.004*(k%2),b-.91+.0755+.151*k,1.82,.012,.146,('8a7658','7d6a4e','92805f')[k%3],0,'yxX')
    r.face('felt',(a,MAT-.09,b),(1.82,0,0),(0,0,-.91),'1a1713',density=.3); r.box('wood',a+1.822,MAT-.06,b-.455,.004,.06,.91,'6b5a3e',0,'yX'); r.face('cork',(a,MAT-.06,b-.912),(1.82,0,0),(0,.058,0),'6e5f3c')
    a = R6[0]
    for x,z,w,d in ((0,E1,R8[1],E1-E0),(a,E1-.91,R6[1]-a,E1-E0-.91),(a+1.826,E1,R6[1]-a-1.826,.91)): r.face('cork',(x,MAT-.004,z),(w,0,0),(0,0,-d),'2c2a22',density=.3)      # 장 사이 틈으로 아래가 새지 않게
    # 툇마루: 앞뒤로 긴 널 여덟 장
    for k in range(8):
        z = E0*(k+.5)/8; r.rough('wood',(0,PORCH,z+E0/16-.0015),(6.5,0,0),(0,0,-E0/8+.003),('8f8370','857a68','988b75')[k%3],dirt_porch,.10,1.,(k*1.9,k*.7))
    r.face('felt',(0,PORCH-.02,E0),(6.5,0,0),(0,0,-E0),'15120f',density=.3); r.box('wood',3.25,PORCH-.13,.02,6.5,.128,.04,'6f6352',.004,'y')
    # 문지방과 문 위 가로대
    for z in (E0,):
        r.box('wood',3.22,MAT-.05,z,6.5,.052,.10,'75624a',.003,'y'); r.box('wood',3.22,LINTEL,z,6.5,.055,.10,BEAM,.003); r.box('wood',3.22,LINTEL+.055,z+.052,6.5,.095,.018,BEAM,.003)
    r.box('wood',R8[1]+.04,MAT-.05,(E0+E1)/2,.10,.053,E1-E0,'75624a',.003,'y',grain='z'); r.box('wood',R8[1]+.04,LINTEL,(E0+E1)/2,.10,.055,E1-E0,BEAM,.003,grain='z')
    for s in (-1,1): r.box('wood',R8[1]+.04+s*.052,LINTEL+.055,(E0+E1)/2,.018,.095,E1-E0,BEAM,.003,grain='z')
    # 기둥
    for x,z,y1 in ((.03,.03,2.5),(2.73,.05,2.5),(4.56,.05,2.5),(6.47,.05,2.5),(.03,E0,CEIL),(R8[1]+.04,E0,CEIL),(6.50,E0,CEIL),(.03,E1,CEIL),(R8[1]+.04,E1,CEIL),(6.50,E1,CEIL),(1.81,E1+.02,CEIL),(6.50,SLIDE[0]-.05,CEIL),(6.50,SLIDE[1]+.05,CEIL)):
        r.box('worn',x,0,z,.105,y1,.105,POST,.005,'yY',grain='y')
    # 벽: 방의 양옆과 뒤, 가로대 위
    with r.place(0,0,E1,90): plaster(r,0,E1-E0,MAT,CEIL,dirt_wall)
    with r.place(0,0,E0,90): plaster(r,0,E0,PORCH,2.62,dirt_wall)
    with r.place(0,0,E0,180): plaster(r,-6.5,0,LINTEL+.055,2.62,dirt_wall)
    with r.place(0,0,E0,0): plaster(r,0,6.5,LINTEL+.055,CEIL,dirt_wall)
    with r.place(6.47,0,0,-90): plaster(r,0,E0,PORCH,2.62,dirt_wall); plaster(r,E0,SLIDE[0],MAT,CEIL,dirt_wall); plaster(r,SLIDE[1],E1,MAT,CEIL,dirt_wall); plaster(r,*SLIDE,LINTEL,CEIL,dirt_wall)
    with r.place(R6[1],0,E1,180): plaster(r,0,R6[1]-R6[0],MAT-.1,CEIL,dirt_wall)
    alcove(r); closet(r); ceilings(r); ranma(r)


def alcove(r):
    """도코노마. 걸려 있던 족자 자리만 벽이 덜 바랬다."""
    a,b,z = .08,1.76,D-.10; y = MAT+.11
    r.box('wood',(a+b)/2,MAT-.02,E1+.02,b-a,.13,.10,'3f2c1e',.006,'y'); r.rough('wood',(a,y,z),(b-a,0,0),(0,0,E1+.05-z),'7d6446',lambda p:(1-.25*bump(p[...,2]-z,.1)[...,None]*np.ones(3),.5+0*p[...,0]),.12)
    def faded(p):
        c,w = dirt_wall(p); x,h = p[...,0],p[...,1]; ghost = 1/(1+np.exp((np.maximum(abs(x-.90)/.27,abs(h-1.62)/.62)-1)/.03)); return c*(1-.10*(1-ghost))[...,None]*(1+.10*ghost[...,None]*[.9,1.,1.1]),w*(1-.7*ghost)
    with r.place(b,0,z,180): plaster(r,0,b-a,y,CEIL-.25,faded,'938a6c',step=.07)
    with r.place(a,0,z,90): plaster(r,0,z-E1,y,CEIL-.25,dirt_wall,'938a6c')
    with r.place(b,0,E1,-90): plaster(r,0,z-E1,y,CEIL-.25,dirt_wall,'938a6c')
    r.face('board',(a,CEIL-.25,E1),(b-a,0,0),(0,0,z-E1),'5b4c38'); r.box('worn',(a+b)/2,CEIL-.62,E1+.01,b-a,.075,.07,'4d3826',.006); plaster_z = E1+.01
    with r.place(b,0,plaster_z,180): plaster(r,0,b-a,CEIL-.545,CEIL,dirt_wall)
    r.tube('metal',[(.90,2.28,z),(.90,2.28,z-.03),(.90,2.31,z-.035)],.003,'3b3835',6)
    # 물이 마른 꽃병과 마른 가지
    r.lathe('gloss',.62,y,z-.32,[(.001,0),(.055,.0),(.082,.06),(.085,.12),(.052,.20),(.028,.25),(.036,.285),(.030,.285),(.022,.25),(.001,.24)],'4b6a68',28)
    rng = np.random.default_rng(5)
    for k in range(5):
        q = np.array([.62,y+.24,z-.32]); d = np.array([rng.uniform(-.4,.5),1.,rng.uniform(-.35,.1)]); pts = [q]
        for j in range(4): d += rng.normal(0,.22,3); pts.append(pts[-1]+d*.085)
        r.tube('wood',pts,np.linspace(.0035,.0012,5),'5a4632',5)


def closet(r):
    """이불장. 한 짝은 열려 있고 이불과 상자가 남아 있다."""
    a,b,z = 1.862,3.63,D-.10; mid = 1.34
    inner = lambda p:((1-.35*np.exp(-(z-p[...,2]).clip(0)/.3))[...,None]*np.ones(3),.55+0*p[...,0])
    with r.place(b,0,z,180): plaster(r,0,b-a,MAT,LINTEL,inner,'6f6048','wood')
    with r.place(a,0,z,90): plaster(r,0,z-E1,MAT,LINTEL,inner,'7a6b51','wood')
    with r.place(b,0,E1,-90): plaster(r,0,z-E1,MAT,LINTEL,inner,'7a6b51','wood')
    r.face('wood',(a,MAT+.02,z),(b-a,0,0),(0,0,E1-z),'7a6a50'); r.face('wood',(a,LINTEL,E1),(b-a,0,0),(0,0,z-E1),'5e503c'); r.box('wood',(a+b)/2,mid,(E1+z)/2+.02,b-a,.05,z-E1-.04,'77654a',.004)
    r.box('wood',(a+b)/2,MAT-.03,E1,b-a,.055,.10,'6b563e',.003,'y'); r.box('wood',(a+b)/2,LINTEL,E1,b-a,.055,.10,BEAM,.003)
    with r.place(b,0,E1,180): plaster(r,0,b-a,LINTEL+.055,CEIL,dirt_wall)


def ceilings(r):
    # 방 천장. 널 사이로 가는 막대가 지난다. 새는 자리는 널이 떨어져 지붕 밑이 보인다
    a,b,c,d = HOLE
    for x0,x1 in (R8,R6):
        w = (x1-x0)/8
        for k in range(8):
            u,v = x0+k*w,x0+(k+1)*w; parts = [(E0,E1)] if not (a<(u+v)/2<c) else [(E0,b+.10*((k*7)%3-1)*.6),(d+.08*((k*5)%3-1),E1)]
            for p,q in parts: r.rough('wood',(u,CEIL,p),(v-u,0,0),(0,0,q-p),('6d5a40','65533b','74614a')[k%3],dirt_ceiling,.14,1.,(k*1.3,k*2.1))
        for k in range(1,8): r.box('wood',(x0+x1)/2,CEIL-.018,E0+(E1-E0)*k/8,x1-x0,.020,.024,'4d3d2b',.002,'YxX')
    for x0,x1 in (R8,R6):
        for z in (E0+.05,E1-.05): r.box('wood',(x0+x1)/2,CEIL-.045,z,x1-x0,.046,.028,BEAM,.002,'YxX')
    r.box('wood',R8[1]+.04,CEIL-.03,(E0+E1)/2,.12,.05,E1-E0+.1,BEAM,.003,'Y',grain='z'); r.box('wood',3.25,CEIL-.03,E0+.02,6.6,.05,.08,BEAM,.003,'Y')
    # 지붕 밑
    top = 3.35; dark = lambda p:((1-.4*np.exp(-(p[...,1]-CEIL).clip(0)/.2))[...,None]*np.ones(3),.6+0*p[...,0]); x0,x1,z0,z1 = a-.35,c+.3,b-.35,d+.35
    with r.place(x0,0,z1,90): plaster(r,0,z1-z0,CEIL,top,dark,'4a3f31','wood')
    with r.place(x1,0,z0,-90): plaster(r,0,z1-z0,CEIL,top,dark,'4a3f31','wood')
    with r.place(x1,0,z1,180): plaster(r,0,x1-x0,CEIL,top,dark,'4a3f31','wood')
    with r.place(x0,0,z0,0): plaster(r,0,x1-x0,CEIL,top,dark,'4a3f31','wood')
    h = (2.86,3.50,3.10,3.86)                              # 기와가 밀려 하늘이 보이는 틈
    for p,q,s,t in ((x0,z0,x1,h[1]),(x0,h[3],x1,z1),(x0,h[1],h[0],h[3]),(h[2],h[1],x1,h[3])): r.face('wood',(p,top,q),(s-p,0,0),(0,0,t-q),'54483a')
    for x in (x0+.35,x0+.80,x0+1.25): r.box('wood',x,top-.10,(z0+z1)/2,.05,.10,z1-z0,'5b4a36',.004,'YzZ',grain='z')
    # 한쪽 끝만 붙어 늘어진 널과 다다미에 떨어진 널
    with r.place(2.72,CEIL-.01,b+.02,0,52): r.box('wood',0,-.008,.36,.44,.009,.74,'5f4d37',.002,grain='z')
    with r.place(2.30,MAT+.012,3.95,28,2): r.box('wood',0,0,0,.44,.010,.66,'5a4936',.002,grain='z')
    with r.place(2.55,MAT+.030,3.72,-41,-4,3): r.box('wood',0,0,0,.16,.010,.52,'665440',.002,grain='z')
    # 툇마루 천장. 처마 쪽으로 낮아지고 서까래가 드러난다
    y = lambda z: 2.30+.30*z/E0
    s = np.array([0,-1.,.33]); s /= np.linalg.norm(s)
    m = 34; g = np.array([[(6.6*i/m,y(z),z) for i in range(m+1)] for z in np.linspace(-.80,E0,8)]); r.grid('wood',g,np.broadcast_to(s,g.shape),g[...,[0,2]],'6f5e48',1.,wear=.6*np.ones(g.shape[:2]))
    for k in range(15): x = .07+k*.455; r.tube('wood',[(x,y(-.80)-.03,-.80),(x,y(E0)-.03,E0)],.030,'5d4b37',8)
    r.box('wood',3.3,2.17,.02,6.5,.11,.10,BEAM,.004); r.box('wood',3.3,y(-.8)-.06,-.81,6.6,.10,.022,'66543f',.003)


def ranma(r):
    """두 방 사이 위의 살창"""
    y0,y1 = LINTEL+.15,CEIL-.05; x = R8[1]+.04
    for z in (E0+.05,(E0+E1)/2,E1-.05): r.box('wood',x,LINTEL+.05,z,.05,CEIL-LINTEL-.05,.05,BEAM,.003,'yY',grain='y')
    for k in range(46):
        z = E0+.10+k*(E1-E0-.2)/45
        if k not in (17,18,31): r.box('wood',x,y0,z,.012,y1-y0,.014,'6b5338',0,'yY',grain='y',density=.6)
    for y in (y0-.012,(y0+y1)/2,y1): r.box('wood',x,y,(E0+E1)/2,.022,.018,E1-E0,BEAM,.002,'zZ',grain='z')


def shoji(r,x,z,seed,torn):
    """미닫이 창호. 한 장은 폭 91cm, 살은 3칸 6줄. 종이는 찢기고 누렇게 떴다. +z 가 방 안쪽"""
    rng = np.random.default_rng(seed); w,h = .91,LINTEL-MAT; low = .32; t = .030
    with r.place(x,MAT,z):
        for s in (-1,1): r.box('worn',s*(w/2-.016),0,0,.032,h,t,'8a7252',.003,'yY',grain='y')
        for y,k in ((0,.045),(low,.035),(h-.035,.035)): r.box('worn',0,y,0,w-.064,k,t,'8a7252',.003,'xX')
        r.box('wood',0,.045,0,w-.064,low-.045,.008,'92794f',0,'xXyY')
        cw,ch = (w-.064)/3,(h-low-.07)/6; y0 = low+.035
        for i in (1,2): r.box('wood',-w/2+.032+i*cw,y0,0,.009,6*ch,.016,'947c58',0,'yY',grain='y')
        for j in range(1,6): r.box('wood',0,y0+j*ch,0,w-.064,.009,.016,'947c58',0,'xX')
        r.thin = True
        for i,j in np.ndindex(3,6):
                a,b = -w/2+.032+i*cw,y0+j*ch; q = rng.random()
                if q<torn*.35: continue
                m = 8; u = np.linspace(0,1,m+1)
                if q<torn:                      # 위쪽 살에 붙어 남은 조각. 끝이 말린다
                    keep = np.clip(rng.uniform(.15,.75)+.35*np.sin(u*rng.uniform(2,6)+rng.uniform(0,6))+rng.uniform(-.09,.09,m+1),.02,1.); v = np.linspace(0,1,4)[::-1]
                    p = np.array([[(a+cw*k,b+ch*(1-e*f),-.009-.05*(e*f)**3*(e<.98)) for k,e in zip(u,keep)] for f in v])
                else: p = np.array([[(a+cw*k,b+ch*f,-.009) for k in u] for f in (0,1)])
                tone = ('dccfae','d5c69f','e0d5b8')[int(rng.integers(3))]; n = np.broadcast_to((0,0,-1.),p.shape); shade = 1-.22*rng.random()*np.exp(-((p[...,1]-b)/.05)**2)
                uv = p[...,:2]*1.; r.grid('shoji',p[:,::-1],n,uv[:,::-1],tone,.55,shade=shade[:,::-1]); r.grid('shoji',p+[0,0,.0012],n,uv,'b9a57c',.55,shade=shade)      # 안쪽은 밖에서 받은 빛이 비친다
        r.thin = False


def fusuma(r,at,x,z,k,yaw=90.,lift=0.,lean=0.):
    """맹장지 한 짝"""
    w,h = .91,LINTEL-MAT
    with r.place(x,MAT+lift,z,yaw,lean):
        for s in (-1,1):
            r.box('gloss',s*(w/2-.009),0,0,.018,h,.026,'2a1c14',.002,'yY',grain='y')
        for y in (0,h-.018): r.box('gloss',0,y,0,w-.036,.018,.026,'2a1c14',.002,'xX')
        r.face('pic',(-w/2+.018,.018,.009),(w-.036,0,0),(0,h-.036,0),uv=at[f'fusuma{k}']); r.face('pic',(w/2-.018,.018,-.009),(-w+.036,0,0),(0,h-.036,0),uv=at[f'fusuma{(k+1)%4}'])
        for s in (-1,1): r.disc('metal',(.36*(1 if k%2 else -1),.86,s*.0115),(0,0,s),.030,'3b332a',20)


def shutter(r,x,z,seed,broken=False,yaw=0.,lean=0.,y=PORCH):
    """덧문. 볕과 비에 잿빛으로 삭은 널 넉 장"""
    w,h = .905,LINTEL-PORCH-.02; rng = np.random.default_rng(seed)
    with r.place(x,y,z,yaw,lean):
        for k in range(4):
            cut = .46 if broken and k==2 else .0; r.box('wood',-w/2+w*(k+.5)/4,cut,0,w/4-.0035,h-cut-(.0 if not broken or k!=1 else .12),.011,('8d8676','81796a','989080')[int(rng.integers(3))],0,grain='y')
        for q in (.10,.62,1.14,h-.12):
            if broken and q==.10: continue
            r.box('wood',0,q,.013,w-.01,.045,.016,'766d5d',.002)
        for s in (-1,1): r.box('wood',s*(w/2-.015),0,.012,.03,h,.02,'7a7161',.002,'yY',grain='y')


def doors(r,at):
    # 덧문: 트인 두 자리 말고는 닫혔고, 그중 하나는 아래 널이 부러졌다
    for x,s,b in ((.455,1,0),(3.20,2,0),(4.10,3,1),(5.95,5,0)): shutter(r,x,.045,s,b)
    shutter(r,3.12,.085,9); shutter(r,6.02,.085,8)
    # 창호: 여덟 장 방은 가운데 두 짝을 양옆으로 밀었고, 여섯 장 방은 가운데가 열렸다
    shoji(r,.51,E0-.020,11,.30); shoji(r,.58,E0+.020,12,.55); shoji(r,3.14,E0-.020,13,.45); shoji(r,3.06,E0+.020,14,.20)
    shoji(r,4.17,E0-.020,15,.35); shoji(r,5.98,E0-.020,16,.60); shoji(r,5.90,E0+.020,17,.25)
    # 방 사이 맹장지: 한 짝은 문틀에서 빠져 기대 있다
    x = R8[1]+.04; fusuma(r,at,x-.018,E0+.50,0); fusuma(r,at,x+.018,E0+.56,1); fusuma(r,at,x-.018,E1-.50,2); fusuma(r,at,.17,3.35,3,82,.01,-6)
    # 이불장 문은 왼쪽에 겹쳐 있다
    fusuma(r,at,2.36,E1-.018,1,180); fusuma(r,at,2.44,E1+.018,2,180)
    r.solid(0,E0-.05,1.06,E0+.05); r.solid(2.60,E0-.05,4.65,E0+.05); r.solid(5.43,E0-.05,6.5,E0+.05); r.solid(x-.05,E0,x+.05,E0+1.03); r.solid(x-.05,E1-.96,x+.05,E1); r.solid(0,2.85,.30,3.85)


def quilt(r,x,y,z,w,d,tints,seed):
    """접어 쌓은 이불. 가장자리가 둥글고 조금씩 어긋난다"""
    rng = np.random.default_rng(seed)
    for k,t in enumerate(tints):
        h = .085; e = np.linspace(-1,1,9); a = np.linspace(-np.pi/2,np.pi/2,7); dx,dz = rng.uniform(-.02,.02,2)
        ring = np.r_[[(1-.05+.05*np.cos(q),.5+.5*np.sin(q)) for q in a],[(-1+.05-.05*np.cos(q),.5-.5*np.sin(q)) for q in a]]; ring = np.r_[ring,ring[:1]]
        p = np.array([[(x+dx+u*w/2,y+k*h*.93+h*v*(1-.10*c*c)+.006*np.sin(u*7+c*5+k),z+dz+c*d/2) for u,v in ring] for c in e]); n = np.cross(np.gradient(p,axis=1),np.gradient(p,axis=0)); n /= np.maximum(np.linalg.norm(n,axis=2,keepdims=True),1e-9)
        if n[4,3,0]<0: p = p[::-1]; n = np.cross(np.gradient(p,axis=1),np.gradient(p,axis=0)); n /= np.maximum(np.linalg.norm(n,axis=2,keepdims=True),1e-9)
        r.grid('cloth2',p,n,p[...,[0,2]]*1.5,t,.8); f = p[0] if p[0,0,2]<p[-1,0,2] else p[-1]
        # 앞면은 접힌 겹이 보인다
        for q in range(3): r.box('cloth2',x+dx,y+k*h*.93+.004+q*.027,z+dz-d/2+.004,w*.95,.025,.02,t,.009,'Z')


def carton(r,at,x,y,z,w,h,d,yaw,k,open=False):
    with r.place(x,y,z,yaw):
        r.box('carton',0,0,0,w,h,d,'a5865a',.003,'Y' if open else 'y'); r.face('pic',(w*.3,h*.30,-d/2-.0012),(-w*.6,0,0),(0,w*.3,0),uv=at[f'box{k}'])
        if open:
            r.face('felt',(-w/2,h*.55,d/2),(w,0,0),(0,0,-d),'1c1813')
            for s in (-1,1):
                with r.place(s*w/2,h,0,0,0,s*-38): r.box('carton',s*w*.24,0,0,w*.48,.004,d,'ab8c60',0)
        else: r.box('cloth',0,h,0,.05,.0008,d,'b9a06c',0,'yxX')


def tatami_room(r,at):
    # 들어 올려 벽에 기댄 다다미
    with r.place(5.42+.30,MAT,E1-.17,0,-9): r.box('cork',0,0,.03,.91,1.82,.05,'8d7a4c',.004); r.rough('tatami',(.455,1.82,.004),(0,-1.82,0),(-.91,0,0),'b7a26c',lambda p:(np.ones(3)*.96,.5+0*p[...,0]),.2); [r.box('cloth',s*.44,0,.002,.03,1.82,.006,'4a5440',0,'Z') for s in (-1,1)]
    r.solid(5.25,E1-.34,6.2,E1)
    # 서랍장. 가운데 서랍 하나가 빠져나와 있다
    with r.place(4.42,MAT-.05,E1-.24,180):
        w,h,d = 1.06,1.06,.42; r.box('wood',0,0,-.0,w,h,d,'5b3b24',.006,'yZ'); y = .05
        for k,q in enumerate((.26,.26,.24,.19)):
            for s in ((0,) if k<3 else (-1,1)):
                ww = w-.05 if k<3 else w/2-.03; out = .17 if k==1 else .035 if (k,s)==(3,1) else 0.; cx = s*w/4
                r.box('wood',cx,y,d/2-.012+out,ww,q-.012,.022,('6d4a2c','74502f','694628')[k%3],.003)
                if out>.1: [r.box('wood',cx+e*(ww/2-.02),y+.01,d/2-.02+out/2,.012,q-.05,out,'9a8058',0,'zZ') for e in (-1,1)]; r.box('wood',cx,y+.012,d/2-.02+out/2,ww-.05,.01,out,'8c744e',0,'zZ'); r.box('cloth2',cx-.2,y+.03,d/2-.02+out/2,.36,.13,out*.9,'6c7a8c',.02); r.box('cloth2',cx+.22,y+.03,d/2-.02+out/2,.34,.10,out*.9,'a78a80',.02)
                for e in ((-.26,.26) if k<3 else (0,)):
                    zz = d/2+out; r.box('iron',cx+e,y+q*.52,zz,.075,.032,.003,'2c2a28',.001); t = np.linspace(0,np.pi,9); r.tube('iron',np.stack([cx+e+.032*np.cos(t),y+q*.52+.010-.030*np.sin(t),zz+.010+.008*np.sin(t)],1),.0032,'2c2a28',6)
            y += q
        for s in (-1,1):
            for q in (.02,h-.07): r.box('iron',s*(w/2-.03),q,d/2,.06,.05,.004,'2c2a28',.001)
        r.box('wood',0,h,0,w+.03,.022,d+.03,'5b3b24',.004)
        # 서랍장 위: 덮개를 씌운 자리만 먼지가 덜 앉았고, 인형 둘과 빈 사진틀
        for x,s,t in ((-.36,1.,'c25a42'),(-.25,.72,'5b7a5a')):
            r.lathe('worn',x,h+.022,.02,[(.001,0),(.034*s,0),(.036*s,.02*s),(.030*s,.10*s),(.026*s,.125*s),(.001,.127*s)],'d8bd8c',22); r.lathe('worn',x,h+.022+.118*s,.02,[(.001,0),(.030*s,.008*s),(.041*s,.040*s),(.030*s,.072*s),(.001,.082*s)],'dcc393',22); r.lathe('worn',x,h+.022+.150*s,.02,[(.0405*s,.0),(.0412*s,.012*s),(.030*s,.042*s),(.001,.0525*s)],'2a2420',22)
            for q in (.03,.055,.08): r.lathe('worn',x,h+.022+q*s,.02,[(.0362*s-.004*s*q*10+.0015,0),(.0362*s-.004*s*q*10+.0010,.010*s)],t,22)
        with r.place(.24,h+.024,.03,-12,-14): r.box('wood',0,0,0,.20,.26,.014,'4a3524',.004); r.face('paper',(-.08,.02,.0078),(.16,0,0),(0,.22,0),'b5a888')
    r.solid(3.86,E1-.62,4.98,E1)
    # 접이식 둥근 상과 방석, 주전자와 엎어 둔 잔
    x,z = 4.42,2.05; r.lathe('worn',x,MAT+.265,z,[(.001,0),(.395,0),(.405,.012),(.400,.028),(.385,.033),(.001,.033)],'6e4526',56)
    for i in (-1,1):
        for j in (-1,1): r.box('worn',x+i*.22,MAT,z+j*.20,.045,.268,.032,'5c3a20',.004,'Y',grain='y')
        r.box('worn',x+i*.22,MAT+.06,z,.028,.035,.40,'5c3a20',.003,grain='z')
    r.solid(x-.38,z-.38,x+.38,z+.38)
    r.lathe('gloss',x+.12,MAT+.298,z+.06,[(.001,0),(.045,0),(.066,.03),(.066,.06),(.040,.085),(.036,.09),(.012,.096),(.010,.108),(.001,.110)],'5d4534',26); r.tube('gloss',[(x+.18,MAT+.335,z+.06),(x+.225,MAT+.365,z+.06),(x+.245,MAT+.385,z+.06)],[.012,.009,.007],'5d4534',9); r.tube('gloss',[(x+.12,MAT+.36,z+.0),(x+.12,MAT+.375,z-.055),(x+.12,MAT+.37,z-.09)],[.008,.008,.009],'5d4534',8,caps=True)
    for a,b in ((-.10,.13),(-.17,-.06)): r.lathe('gloss',x+a,MAT+.298,z+b,[(.036,0),(.037,.004),(.030,.045),(.018,.052),(.018,.058),(.001,.058)],'cfd0c4',22)
    for a,b,yaw,t in ((4.0,1.36,14,'7a4a48'),(4.95,2.5,-32,'6e6a58')):
        with r.place(a,MAT,b,yaw):
            m = np.linspace(-1,1,11); p = np.array([[(u*.27,.012+.05*(1-abs(u)**4)*(1-abs(v)**4)-.022*np.exp(-(u*u+v*v)/.03),-v*.27) for u in m] for v in m]); n = np.cross(np.gradient(p,axis=1),np.gradient(p,axis=0)); n /= np.linalg.norm(n,axis=2,keepdims=True); r.grid('cloth2',p,n,p[...,[0,2]]*2,t,.9); r.box('cloth2',0,0,0,.545,.014,.545,t,.006,'yY')
    television(r,at)
    # 달력, 멈춘 시계
    with r.place(R6[1]+.016,1.62,1.45,-90): r.face('pic',(-.15,-.21,.004),(.30,0,0),(0,.42,0),uv=at['calendar']); r.box('metal',0,.208,.004,.30,.012,.005,'8d8a80',.001)
    with r.place(5.05,1.92,E1-.012,180):
        r.box('worn',0,-.24,.05,.27,.52,.10,'4b2f1c',.008); r.box('worn',0,.28,.055,.33,.035,.13,'4b2f1c',.006); r.disc('card',(0,.12,.1012),(0,0,1),.105,'d8ceb0',40)
        for k in range(12): a = k*np.pi/6; r.decal = True; r.tube('card',[(.083*np.sin(a),.12+.083*np.cos(a),.1016),(.097*np.sin(a),.12+.097*np.cos(a),.1016)],.0016,'33291f',4); r.decal = False
        for a,l,k in ((2.2,.058,.0030),(5.6,.082,.0022)): r.tube('iron',[(0,.12,.103),(l*np.sin(a),.12+l*np.cos(a),.103)],k,'201c18',5)
        r.face('felt',(-.09,-.20,.1012),(.18,0,0),(0,.17,0),'17120e'); r.tube('metal',[(0,.0,.099),(0,-.12,.103)],.002,'8c7440',5); r.disc('metal',(0,-.135,.1035),(0,0,1),.028,'96793c',24)
    # 여덟 장 방의 이불장 속
    quilt(r,3.16,1.39,E1+.42,.78,.52,('8f7264','c6bda4','8c8574','a89a7c'),4); carton(r,at,3.12,MAT+.02,E1+.36,.46,.32,.36,6,2); carton(r,at,2.70,MAT+.02,E1+.44,.36,.26,.32,-9,0); r.solid(1.88,E1,3.6,D)
    # 다다미 위의 신문, 떨어진 흙벽 조각, 마른 잎
    r.decal = True
    for x,z,yaw,k in ((4.15,3.98,8,0),(4.95,4.02,-17,1),(1.05,2.25,31,2)):
        with r.place(x,(MAT-.045 if z>3.7 else MAT+.003),z,yaw): r.face('pic',(-.20,0,.27),(.40,0,0),(0,.0,-.54),uv=at[f'news{k}'])
    r.decal = False


def television(r,at):
    with r.place(6.12,MAT,1.62,-68):
        r.box('worn',0,.0,-.02,.62,.30,.40,'55361f',.006); r.box('worn',0,.30,-.03,.60,.46,.38,'5d3c22',.014); r.box('paint',0,.325,.162,.57,.41,.012,'2b2826',.006)
        m = np.linspace(-1,1,13); q = np.sign(m)*(1-(1-abs(m))**1.15); p = np.array([[(-.075+u*.185,.53+v*.150,.168+.028*(1-u*u*.8)*(1-v*v*.8)) for u in q] for v in q]); n = np.cross(np.gradient(p,axis=1),np.gradient(p,axis=0)); n /= np.linalg.norm(n,axis=2,keepdims=True); r.grid('lens',p,n,p[...,:2],'23282a',1.2)
        r.face('pic',(.135,.345,.1695),(.125,0,0),(0,.365,0),uv=at['dial'])
        for y in (.655,.545): r.tube('gloss',[(.1975,y,.170),(.1975,y,.192)],[.017,.015],'3a3632',16,caps=True)
        for s in (-1,1): r.tube('steel',[(s*.02,.77,-.05),(s*.26,1.13,-.10)],.0025,'a4a8a4',6)
        r.lathe('gloss',0,.76,-.05,[(.001,0),(.05,0),(.045,.03),(.001,.045)],'2a2724',18); r.face('cloth',(-.22,.7612,.10),(.44,0,0),(0,0,-.24),'c9c0a6')
    r.solid(5.86,1.28,6.45,1.98)


def sewing(r):
    """발로 밟는 재봉틀. 볕이 드는 툇마루 곁에 두고 쓰던 자리 그대로다."""
    with r.place(.34,MAT,1.62,90):
        r.box('worn',0,.70,0,.86,.030,.42,'6a4326',.005); r.box('worn',0,.62,.0,.60,.08,.36,'5a3820',.004,'Y'); r.box('worn',-.62,.703,0,.36,.024,.40,'6a4326',.004)
        # 주물 다리와 발판
        for s in (-1,1):
            x = s*.33
            for e in (-1,1): t = np.linspace(0,1,9); r.tube('iron',np.stack([0*t+x,.03+.60*t,e*(.19-.13*np.sin(t*np.pi)**.8)],1),.011,'24252a',8)
            for y in (.16,.46): r.tube('iron',[(x,y,-.13),(x,y,.13)],.008,'24252a',7)
            a = np.linspace(0,2*np.pi,17); r.tube('iron',np.stack([0*a+x,.31+.075*np.cos(a),.075*np.sin(a)],1),.006,'24252a',6); r.box('iron',x,0,0,.035,.030,.44,'24252a',.006)
        r.tube('iron',[(-.33,.16,0),(.33,.16,0)],.009,'24252a',7); r.box('iron',0,.10,.02,.36,.012,.24,'2c2d31',.004); [r.box('iron',-.15+k*.05,.112,.02,.022,.006,.20,'202126',.001) for k in range(7)]
        a = np.linspace(0,2*np.pi,33); r.tube('iron',np.stack([.27+0*a,.40+.155*np.cos(a),-.02+.155*np.sin(a)],1),.012,'24252a',8); [r.tube('iron',[(.27,.40,-.02),(.27,.40+.15*np.cos(b),-.02+.15*np.sin(b))],.006,'24252a',6) for b in np.arange(6)*np.pi/3]
        r.tube('leather',[(.27,.40,.137),(.27,.82,.055)],.0035,'4a3424',5); r.tube('leather',[(.27,.40,-.177),(.27,.82,-.055)],.0035,'4a3424',5)
        # 머리: 검은 칠에 금빛 줄
        r.box('gloss',-.02,.730,0,.40,.022,.17,'17181b',.006); r.tube('gloss',[(.145,.745,0),(.140,.84,0),(.128,.93,0),(.085,.965,0),(-.02,.970,0),(-.13,.955,0)],[.046,.034,.036,.041,.036,.034],'17181b',18); r.tube('gloss',[(-.145,.985,0),(-.148,.93,0),(-.148,.83,0)],[.028,.034,.028],'17181b',16,caps=True)
        r.tube('steel',[(-.148,.83,0),(-.148,.755,0)],.0045,'a9adaa',7); r.box('steel',-.148,.753,.006,.018,.005,.030,'a9adaa',.001); r.tube('steel',[(-.12,.98,0),(-.12,1.045,0)],.003,'a9adaa',6); r.lathe('cloth2',-.12,.995,0,[(.012,0),(.013,.004),(.011,.036),(.013,.04)],'b86a58',14)
        r.tube('steel',[(.172,.86,0),(.196,.86,0)],.058,'9ea3a0',24,caps=True); r.tube('gloss',[(.196,.86,0),(.206,.86,0)],.040,'17181b',20,caps=True); r.tube('metal',[(-.09,.998,.012),(.07,1.003,.012)],.0014,'b0904a',4)
        r.box('cloth2',-.60,.728,.02,.24,.012,.26,'9a8f86',.005); r.box('cloth2',-.62,.740,.0,.20,.012,.22,'7d8a92',.005)
    r.solid(.0,1.10,.60,2.50)


def pole(r,at):
    """도코노마 옆 기둥의 키 재기 자국"""
    with r.place(1.81,MAT+.88,E1+.02-.0535,180): r.decal = True; r.face('pic',(-.042,0,.0006),(.084,0,0),(0,.68,0),uv=at['heights']); r.decal = False


def grow(r):
    """비가 새는 자리와 툇마루 끝에 들어온 풀과 덩굴, 날아든 잎"""
    rng = np.random.default_rng(12); r.thin = True
    def blade(o,a,l,lift,w,tint):
        t = np.linspace(0,1,5); q = np.array(o)+np.stack([np.cos(a)*l*t**1.4*(1-lift),l*lift*(1.25*t-.45*t*t),np.sin(a)*l*t**1.4*(1-lift)],1); s = np.array([-np.sin(a),0,np.cos(a)])*w; k = np.sqrt(1-t**3*.98)[:,None]; p = np.stack([q-s*k,q+s*k],1); n = np.cross(p[1,1]-p[0,1],p[0,0]-p[0,1]); n /= np.linalg.norm(n)+1e-9
        for e in (1,-1): r.grid('leaf',p if e<0 else p[:,::-1],np.broadcast_to(n*e if n[1]*e>0 else -n*e*-1,(5,2,3)),np.zeros((5,2,2)),tint,.6,size=(.02,.08))
    for k in range(70):
        a,d = rng.uniform(0,6.28),rng.uniform(0,.34)*rng.random()**.5; o = (LEAK[0]+d*np.cos(a),MAT,LEAK[1]+d*np.sin(a)*.9)
        for j in range(3): blade(o,rng.uniform(0,6.28),rng.uniform(.06,.24)*(1.15-d*2),rng.uniform(.55,.92),.0028,('6d8a3e','809a4a','5c7836')[int(rng.integers(3))])
    for k in range(46):
        a,d = rng.uniform(0,6.28),.50*rng.random()**.6; r.rock('ashlar',LEAK[0]+d*np.cos(a),MAT-.006,LEAK[1]+d*np.sin(a)*.9,rng.uniform(.018,.050),('3f4c26','4a5829','36431f')[k%3],k,.12)
    # 처마 밑에서 툇마루 기둥을 타고 들어온 덩굴
    def leaf(c,n,s,tint):
        n = n/np.linalg.norm(n); u = np.cross((0,1.,0),n); u /= np.linalg.norm(u); v = np.cross(n,u); a = np.linspace(0,2*np.pi,11); q = s*(.72+.28*np.cos(a*3)); rim = c+np.outer(q*np.sin(a),u)-np.outer(q*np.cos(a),v); p = np.stack([np.repeat([c-n*s*.18],11,0),rim])
        r.grid('leaf',p[::-1],np.broadcast_to(n,p.shape),np.zeros((2,11,2)),tint,1.,size=(.04,.04)); r.grid('leaf',p,np.broadcast_to(n,p.shape),np.zeros((2,11,2)),tint,1.,size=(.04,.04))
    for path_ in ([(2.72,PORCH-.1,-.02),(2.66,.9,.0),(2.74,1.45,-.01),(2.66,1.95,.01),(2.50,2.20,.06),(2.10,2.26,.20),(1.72,2.33,.32)],[(4.56,PORCH-.1,-.02),(4.60,1.0,-.01),(4.54,1.6,-.01),(4.62,2.12,.03),(4.95,2.24,.12),(5.22,2.18,.10)],[(.05,PORCH-.1,-.03),(.02,.8,-.03),(.08,1.3,-.03),(.22,1.72,-.02)]):
        q = np.array(path_,float); t = np.linspace(0,len(q)-1,len(q)*7); c = np.stack([np.interp(t,np.arange(len(q)),q[:,k]) for k in range(3)],1); c[:,0] += .012*np.sin(t*5); r.tube('wood',c,np.linspace(.0055,.002,len(c)),'6a5a40',6)
        for i in range(1,len(c)):
            for j in range(2):
                n = np.array([rng.uniform(-.7,.7),rng.uniform(.1,.9),-1.+rng.uniform(-.2,.5)]); leaf(c[i]+rng.uniform(-.055,.055,3)*[1,1,.4]+[0,0,-.02],n,rng.uniform(.022,.042),('5f7f36','6f9040','4f6e30','86984a')[int(rng.integers(4))])
    # 마른 잎
    r.decal = True
    for k in range(130):
        q = rng.random(); x,z,y = (rng.uniform(.95,2.7),.05+.85*rng.random()**2,PORCH) if q<.42 else (rng.uniform(.1,6.3),E0-.07-.09*rng.random(),PORCH) if q<.70 else (rng.uniform(1.1,2.6),E0+.1+1.0*rng.random()**2,MAT) if q<.85 else (rng.uniform(4.6,5.4),rng.uniform(.05,1.2),MAT); y = PORCH if z<E0-.05 else MAT
        l = rng.uniform(.018,.034)
        with r.place(x,y+.0025,z,rng.uniform(0,360)):
            t = np.linspace(-1,1,5); w = .42*(1-t**2)**.7+.02; p = np.array([[(l*b*e,.003+.008*abs(e)+.006*u*u,-l*u) for e in (-1,0,1)] for u,b in zip(t,w)]); n = np.cross(np.gradient(p,axis=1),np.gradient(p,axis=0)); n /= np.linalg.norm(n,axis=2,keepdims=True); r.grid('leaf',p,n,p[...,[0,2]],('7a5a34','8c6b3a','6a4a30','75703c')[k%4],1.,size=(.04,.05))
    r.decal = False; r.thin = False


def doma(r,at):
    """흙바닥 부엌. 다른 방은 비었어도 여기만은 할머니가 연장을 두러 드나든다."""
    a,b,c,d = SKYLIGHT; e,f = DOOR
    r.rough('slab',(DOMA-.05,0,D),(W-DOMA+.05,0,0),(0,0,-D),'86785f',dirt_doma,.10,1.)
    with r.place(DOMA-.04,0,D,90):
        q = lambda z: D-z; plaster(r,q(D),q(SLIDE[1]),0,BARN,dirt_barn,CLAY); plaster(r,q(SLIDE[0]),q(0),0,BARN,dirt_barn,CLAY); plaster(r,q(SLIDE[1]),q(SLIDE[0]),LINTEL,BARN,dirt_barn,CLAY); r.box('wood',(q(SLIDE[1])+q(SLIDE[0]))/2,0,.01,SLIDE[1]-SLIDE[0],MAT-.02,.03,'6a5740',.003)
    with r.place(W,0,0,-90): plaster(r,0,D,0,BARN,dirt_barn,CLAY)
    win = (7.75,9.45,1.12,1.92)
    with r.place(W,0,D,180):
        q = lambda x: W-x; plaster(r,0,q(win[1]),0,BARN,dirt_barn,CLAY); plaster(r,q(win[0]),W-DOMA+.05,0,BARN,dirt_barn,CLAY); plaster(r,q(win[1]),q(win[0]),0,win[2],dirt_barn,CLAY); plaster(r,q(win[1]),q(win[0]),win[3],BARN,dirt_barn,CLAY)
    with r.place(DOMA,0,0,0): plaster(r,-.05,e-DOMA,0,BARN,dirt_barn,CLAY); plaster(r,f-DOMA,W-DOMA,0,BARN,dirt_barn,CLAY); plaster(r,e-DOMA,f-DOMA,2.0,BARN,dirt_barn,CLAY)
    # 천장과 들보, 천창
    for p,q,s,t in ((DOMA,0,W,b),(DOMA,d,W,D),(DOMA,b,a,d),(c,b,W,d)): r.rough('wood',(p,BARN,q),(s-p,0,0),(0,0,t-q),'4d4031',lambda v:(np.ones(3),.6+0*v[...,0]),.4,.7)
    for z in (1.0,2.6,4.2): r.tube('worn',[(DOMA,BARN-.18,z),(7.8,BARN-.13,z),(9.1,BARN-.14,z),(W,BARN-.19,z)],[.10,.115,.11,.095],'463627',14)
    for p,q,s,t in ((a,b,c,b),(a,d,c,d),(a,b,a,d),(c,b,c,d)): r.box('wood',(p+s)/2,BARN,(q+t)/2,max(s-p,.02)+.02,.22,max(t-q,.02)+.02,'6a5842',0,'yY')
    r.object = 'frost'; r.face('frost',(a,BARN+.21,b),(c-a,0,0),(0,0,d-b),'dfe6e2'); r.face('frost',(win[1],win[2],D+.04),(win[0]-win[1],0,0),(0,win[3]-win[2],0),'cfd8d0'); r.face('frost',(e+.09,.98,-.03),(f-e-.18,0,0),(0,.86,0),'cfd8d0'); r.object = 'room'
    # 창틀
    m = (win[0]+win[1])/2
    for x in (win[0]+.02,m,win[1]-.02): r.box('worn',x,win[2],D-.0,.045,win[3]-win[2],.07,'6b5841',.003,'yY',grain='y')
    for y in (win[2]-.03,win[3]-.01): r.box('worn',m,y,D-.0,win[1]-win[0]+.06,.04,.09,'6b5841',.003)
    for x in (win[0]+.43,win[1]-.43): r.box('wood',x,win[2],D+.01,.014,win[3]-win[2],.02,'6b5841',0,'yY',grain='y')
    # 부엌문
    for s in (-1,1): r.box('worn',(e+f)/2+s*(f-e)/2,0,.0,.07,2.03,.10,'5a4833',.004,'y',grain='y')
    r.box('worn',(e+f)/2,2.0,0,f-e+.07,.07,.10,'5a4833',.004); w = f-e-.07
    r.box('wood',(e+f)/2,.02,-.02,w,.96,.024,'766247',.002,grain='y'); [r.box('wood',(e+f)/2+q*w/5,.05,-.004,.010,.90,.006,'4f4130',0,'z',grain='y') for q in (-1.5,-.5,.5,1.5)]
    for y in (.96,1.40,1.84): r.box('worn',(e+f)/2,y,-.01,w,.035,.03,'6d5a42',.003)
    for s in (-1,0,1): r.box('worn',(e+f)/2+s*(w/2-.02),.96,-.01,.035,.92,.03,'6d5a42',.003,'yY',grain='y')
    r.box('worn',(e+f)/2,1.875,-.01,w,.13,.03,'6d5a42',.003)
    r.box('worn',(e+f)/2,-.01,-.01,f-e+.07,.035,.12,'5a4833',.004,'y')      # 문지방
    # 방으로 오르는 디딤널
    r.box('worn',DOMA+.24,.02,(SLIDE[0]+SLIDE[1])/2,.42,.20,1.25,'7b6547',.006,grain='z'); r.box('wood',6.5,LINTEL,sum(SLIDE)/2,.12,.055,SLIDE[1]-SLIDE[0],BEAM,.003,grain='z'); r.box('wood',6.5,MAT-.05,sum(SLIDE)/2,.14,.052,SLIDE[1]-SLIDE[0],'75624a',.003,'y',grain='z')
    sink(r,at); stove(r); tools(r,at)


def sink(r,at):
    x0,x1,z = 7.55,9.55,D-.02
    # 인조석 개수대와 벽돌 다리
    for x in (x0+.18,8.62,x1-.18): r.box('brick',x,0,z-.27,.22,.66,.46,'8a5a46',.004,'y')
    y = .66; r.box('terrazzo',(x0+x1)/2,y,z-.27,x1-x0,.05,.54,'9a988e',.006); r.box('terrazzo',(x0+x1)/2,y+.05,z-.525,x1-x0,.13,.035,'9a988e',.008); r.box('terrazzo',(x0+x1)/2,y+.05,z-.02,x1-x0,.20,.03,'94928a',.005)
    for x in (x0+.018,8.62,x1-.018): r.box('terrazzo',x,y+.05,z-.27,.036,.13,.48,'9a988e',.006,'zZ')
    r.box('terrazzo',(x0+8.60)/2,y+.09,z-.27,8.60-x0-.04,.085,.47,'a3a197',.004)      # 왼쪽은 물 빠지는 판
    r.disc('metal',(9.05,y+.0515,z-.27),(0,1,0),.03,'4a4c4a',16)
    r.tube('metal',[(9.05,.95,z+.02),(9.05,1.02,z-.02),(9.05,1.02,z-.16),(9.05,.985,z-.18)],.011,'8a8c86',10); r.tube('metal',[(9.05,1.03,z-.09),(9.05,1.065,z-.09)],.008,'8a8c86',8); [r.tube('metal',[(9.05,1.068,z-.09),(9.05+.026*np.cos(a),1.068,z-.09+.026*np.sin(a))],.0055,'8a8c86',6,caps=True) for a in (.4,2.5,4.6)]
    # 엎어 말리는 할머니의 컵과 물뿌리개, 양은 대야
    r.lathe('enamel',7.98,y+.175,z-.26,[(.150,0),(.158,.006),(.125,.09),(.118,.095),(.001,.096)],'c9c4a0',30); r.lathe('enamel',8.34,y+.175,z-.18,[(.038,0),(.040,.004),(.036,.075),(.001,.077)],'dfe3dc',22)
    with r.place(9.36,y+.05,z-.30,20): r.lathe('steel',0,0,0,[(.001,0),(.08,0),(.10,.16),(.104,.165),(.095,.16),(.076,.01),(.001,.01)],'8f9692',24)
    r.solid(x0-.02,z-.56,x1+.02,z+.02)
    # 벽의 선반과 냄비
    r.box('worn',8.6,2.10,D-.12,1.9,.025,.22,'6c5840',.004); [r.box('worn',x,1.98,D-.10,.03,.12,.16,'5c4a35',.003) for x in (7.9,9.3)]
    for x,s,t in ((7.95,.11,'b9b8aa'),(8.28,.095,'a9aa9e')): r.lathe('steel',x,2.125,D-.13,[(.001,0),(s*.9,0),(s,.02),(s,.10),(s*1.04,.105),(s*.7,.125),(.012,.135),(.012,.150),(.001,.152)],t,28)
    for x,t in ((8.62,'7a4a34'),(8.80,'52483c'),(8.98,'7f8a7c'),(9.22,'6b4a32')): r.lathe('gloss',x,2.125,D-.12,[(.001,0),(.055,0),(.074,.05),(.074,.10),(.050,.135),(.052,.150),(.001,.152)],t,22)


def stove(r):
    """부뚜막과 그 위의 가스대"""
    x0,x1,z0,z1 = 9.28,W,2.35,4.15; r.box('tile',(x0+x1)/2,0,(z0+z1)/2,x1-x0,.62,z1-z0,'8f8c7e',.010,'yX',grain='z')
    r.face('felt',(x0-.001,.08,z0+.30),(0,0,.34),(0,.26,0),'0d0b0a'); r.box('iron',x0-.006,.07,z0+.47,.012,.29,.40,'34312e',.003)
    for z in (z0+.47,):
        r.lathe('iron',9.62,.62,z,[(.24,0),(.24,.018),(.20,.022),(.205,.05),(.19,.055),(.17,.0)],'3a3835',32); r.lathe('worn',9.62,.665,z,[(.001,0),(.20,0),(.205,.03),(.20,.035),(.001,.035)],'8c7552',32); r.box('worn',9.62,.70,z,.30,.030,.04,'7d6746',.004)
    with r.place(9.60,.62,3.55,-90):
        r.box('steel',0,.0,0,.56,.10,.36,'a3a69e',.010); r.box('enamel',0,.03,-.182,.52,.05,.006,'4c5a52',.002)
        for s in (-1,1):
            r.lathe('iron',s*.14,.10,.02,[(.045,0),(.05,.012),(.028,.02),(.001,.02)],'3a3835',18); r.lathe('gloss',s*.14,.03,-.20,[(.001,0),(.02,0),(.02,.04),(.001,.04)],'2a2826',14)
            for k in range(5): a = k*2*np.pi/5; r.tube('iron',[(s*.14+.105*np.cos(a),.102,.02+.105*np.sin(a)),(s*.14+.10*np.cos(a),.135,.02+.10*np.sin(a)),(s*.14+.045*np.cos(a),.135,.02+.045*np.sin(a))],.004,'35322f',6)
    kettle(r,9.62,.757,3.41,'b0b2a8')
    r.tube('leather',[(9.86,.66,3.80),(9.94,.40,4.05),(9.96,.05,4.30)],.010,'8a5a40',8)
    r.solid(x0-.02,z0,x1,z1)


def tools(r,at):
    """할머니의 텃밭 연장: 괭이와 낫, 장화, 비닐 두루마리, 모종판, 씨앗 봉투"""
    x = DOMA
    for z,top,kind in ((.42,1.38,'hoe'),(.62,1.30,'fork'),(.84,1.45,'broom')):
        with r.place(x+.16,0,z,90,0,0):
            r.tube('wood',[(0,.04,.17),(0,top,-.09)],.0145,'a68a60',10,caps=True)
            if kind=='hoe': r.box('iron',0,.02,.27,.13,.012,.24,'5c5a56',.003)
            elif kind=='fork': [r.tube('iron',[(s*.045,.10,.15),(s*.05,.04,.22),(s*.05,.01,.38)],.006,'5c5a56',6) for s in (-1,0,1)]; r.box('iron',0,.09,.15,.12,.02,.02,'5c5a56',.003)
            else: r.lathe('cloth',0,.0,.18,[(.10,0),(.075,.20),(.022,.38),(.016,.44)],'a5854c',14)
    r.solid(x-.05,.25,x+.34,1.02)
    # 흙 묻은 장화
    with r.place(7.28,0,.40,12):
        for s in (-1,1):
            q = s*.065; r.lathe('gloss',q,.05,-.02,[(.046,0),(.045,.10),(.056,.27),(.058,.275),(.050,.27),(.040,.08),(.001,.06)],'3c5a48',20); r.tube('gloss',[(q,.048,-.05),(q,.048,.05),(q,.040,.12),(q,.034,.155)],[.046,.047,.043,.024],'3c5a48',14,caps=True); r.box('card',q,0,.05,.095,.022,.25,'8a7a58',.008)
    # 밭에 덮을 비닐 두루마리와 노끈
    with r.place(7.02,.085,4.62,24):
        r.tube('vinyl',[(-.55,0,0),(.55,0,0)],.082,'c9d2cf',26); [r.disc('vinyl',(s*.55,0,0),(s,0,0),.082,'b5bfbb',26) for s in (-1,1)]; [r.disc('card',(s*.5515,0,0),(s,0,0),.026,'5a4a34',16) for s in (-1,1)]
        g = np.array([[(u,-.078+.002*np.sin(u*17+v*9),.02+v*.42) for u in np.linspace(-.54,.54,16)] for v in np.linspace(0,1,8)])[::-1]; n = np.broadcast_to((0,1.,0),g.shape); r.grid('vinyl',g,n,g[...,[0,2]],'bcc7c4',1.)
    r.solid(6.55,4.28,7.5,5.02)
    # 볕이 드는 자리의 모종판: 나무 상자에 비닐 화분
    with r.place(8.42,0,2.42,3):
        r.box('worn',0,.0,0,.66,.018,.44,'8f7a56',.002)
        for s in (-1,1): r.box('worn',0,.0,s*.215,.66,.09,.014,'8f7a56',.003); r.box('worn',s*.323,.0,0,.014,.09,.43,'8f7a56',.003,grain='z')
        rng = np.random.default_rng(8); r.thin = True
        for i in range(5):
            for j in range(3):
                x_,z_ = -.25+i*.125,-.135+j*.135; r.lathe('gloss',x_,.018,z_,[(.036,0),(.052,.085),(.054,.085),(.050,.080)],'26241f',14); r.disc('cork',(x_,.092,z_),(0,1,0),.050,'4a3a28',14)
                if (i,j)==(3,0): continue
                h = rng.uniform(.07,.13); r.tube('leaf',[(x_,.09,z_),(x_+.006,.09+h,z_+.004)],.0025,'7f9a50',5)
                for k in range(6):
                    a = k*2.4+i; l = rng.uniform(.035,.06); o = np.array([x_+.003,.09+h*(.35+.13*k),z_]); t = np.linspace(0,1,5); q = o+np.stack([np.cos(a)*l*t,.012*np.sin(t*3)-.012*t,np.sin(a)*l*t],1); s = np.array([-np.sin(a),0,np.cos(a)])*l*.34*np.sqrt(np.sin(np.pi*np.clip(t*.94+.04,0,1)))[:,None]; p = np.stack([q-s,q+s],1)
                    for g in (p,p[:,::-1]): n = np.cross(g[2,1]-g[2,0],g[3,0]-g[2,0]); n /= np.linalg.norm(n); r.grid('leaf',g,np.broadcast_to((0,1.,0),g.shape),np.zeros((5,2,2)),('5f8a3e','6f9a48')[k%2],.6,size=(.03,.05))
        r.thin = False
    r.solid(8.05,2.18,8.79,2.66)
    # 사과 상자 위의 씨앗 봉투와 전지가위, 목장갑, 밀짚모자
    with r.place(9.62,0,1.25,-90):
        r.box('worn',0,0,0,.62,.34,.36,'9a8258',.004,'y'); [r.box('worn',0,.02+k*.108,-.184,.62,.085,.010,'a58c60',.002) for k in range(3)]
        for k,(u,v,yaw) in enumerate(((-.18,-.05,12),(-.06,-.02,-8))):
            with r.place(u,.342+.001*k,v,yaw+180): r.face('pic',(-.045,.0,.063),(.09,0,0),(0,.0,-.126),uv=at[f'seed{k}'])
        for k in range(2):
            with r.place(.10+.06*k,.342+.010*k,.02+.02*k,150+35*k): r.box('cloth',0,0,0,.085,.012,.10,'cfc6b0',.005); [r.box('cloth',-.031+.0207*f,.001,.078+.006*(f%3),.017,.011,.07,'cfc6b0',.005) for f in range(4)]
    r.solid(9.40,.92,W,1.58)
    with r.place(W-.03,1.72,1.35,-90,74): r.lathe('burlap',0,0,0,[(.205,.0),(.207,.004),(.115,.018),(.105,.075),(.075,.105),(.001,.112)],'c7ab6c',36); r.lathe('cloth',0,.018,0,[(.1165,0),(.1115,.030)],'5a4632',36)
    # 문 옆의 앞치마와 벽의 바구니
    for k,(y,s) in enumerate(((1.72,.17),(1.30,.14))):
        with r.place(W-.03,y,4.68,-90,82): r.lathe('burlap',0,0,0,[(s,0),(s*1.05,.012),(s*.98,.012),(s*.8,.05),(.001,.055)],'a88a56',30)


def lamps(r):
    """창으로 드는 낮빛. 트인 자리마다 하늘이 보이는 네모를 둔다."""
    out = [dict(kind=0,o=(a,PORCH,-.02),u=(b-a,0,0),v=(0,LINTEL-PORCH,0),n=(0,0,1),rgb=(1,1,1)) for a,b in ((OPENING[0]-.02,OPENING[1]),(HALF[0]-.05,HALF[1]+.05),(4.08,4.34))]
    out[2]['v'] = (0,.46,0)
    a,b,c,d = SKYLIGHT; e,f = DOOR
    out.append(dict(kind=3,o=(a,BARN+.20,b),u=(c-a,0,0),v=(0,0,d-b),n=(0,-1,0),rgb=(1.05,1.10,1.12)))
    for x in (7.80,8.64): out.append(dict(kind=3,o=(x,1.14,D+.02),u=(.76,0,0),v=(0,.76,0),n=(0,0,-1),rgb=(.34,.42,.30)))      # 뒤는 축대와 풀숲이라 푸르스름하다
    out.append(dict(kind=3,o=(e+.10,1.0,-.0),u=(f-e-.2,0,0),v=(0,.8,0),n=(0,0,1),rgb=(.50,.54,.52)))
    out.append(dict(kind=0,o=(2.86,3.34,3.50),u=(.24,0,0),v=(0,0,.36),n=(0,-1,0),rgb=(1,1,1)))
    return out


def beams():
    """볕 줄기. 트인 덧문 두 자리는 처마 그늘 아래로, 부엌은 천창과 문유리로 든다."""
    way = -np.array(SUN); a,b,c,d = SKYLIGHT; e,f = DOOR; top = 1.54; line = lambda k: (way*k).round(3).tolist(); out = []
    for x0,x1,dust in ((*OPENING,320),(*HALF,180)): out.append(dict(at=[x0,PORCH,0],u=[round(x1-x0,3),0,0],v=[0,round(top-PORCH,3),0],way=line(1.55),dense=.042,dust=dust,bright=3.5))
    out.append(dict(at=[a,BARN+.18,b],u=[round(c-a,3),0,0],v=[0,0,round(d-b,3)],way=line(4.9),dense=.036,dust=420,bright=4.0))
    out.append(dict(at=[e+.09,.98,.03],u=[round(f-e-.18,3),0,0],v=[0,.86,0],way=line(2.4),panes=[2,2],bar=.03,dense=.042,dust=200,bright=3.5))
    return out


def build(r,at):
    with r.old(.55): shell(r); doors(r,at); doma(r,at)
    with r.old(.45): tatami_room(r,at); sewing(r); pole(r,at)
    with r.old(.6): grow(r)
    x = R8[1]+.04
    # 디딜 자리: 툇마루, 방, 들린 다다미 밑, 디딤널, 흙바닥
    floors = [(-.1,-.2,6.5,E0,PORCH),(-.1,E0,6.6,E1,MAT),(DOMA-.0,sum(SLIDE)/2-.63,DOMA+.45,sum(SLIDE)/2+.63,.22),(DOMA,0,W,D,0)]
    walls = [(-.2,-.2,.02,D),(-.2,-.2,6.6,.10),(0,E1,6.6,D),(6.44,-.2,DOMA,SLIDE[0]),(6.44,SLIDE[1],DOMA,D),(W,0,W+.1,D),(DOMA,-.2,W,0.),(DOMA,D-.02,W,D+.1),(x-.05,E0,x+.05,E0+.05)]
    num = lambda rows: [[round(float(v),3) for v in w] for w in rows]
    return lamps(r),dict(kind='shop',top=CEIL,boxes=[[0,0,6.5,E1],[DOMA,0,W,D]],bulbs=[],floors=num(floors),walls=num(walls),switches=[],tube=[1.,1.,1.],safe=[1.,.8,.56],lamps='none',adapt=1.8,shell='EmptyHouse',beams=beams(),
        probe=[[2.4,1.55,2.4,CEIL],[8.3,1.5,3.0,BARN]])
