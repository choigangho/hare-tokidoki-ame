"""상점가 철판구이 가게 「ともしび」(N277)의 유리문 안. 들어가지는 않고 문 너머로만 보인다.

x 는 문에서 보아 오른쪽, y 위, z 는 길 쪽이 +(안은 음수). 문은 z=0 이고 폭 2.74 m 다.
사진에서 읽은 것: 흰 벽과 천장의 긴 형광등, 오른쪽 벽의 큰 붓글씨와 줄지은 파란 의자, 왼쪽 조리대와 걸린 물건, 붉은 둥근 것, 문 오른쪽의 흰 냉장고.
상 위의 물건과 안쪽 벽은 어림했다."""
import numpy as np

W,H,D = 2.74,2.60,6.0
SUN = (0,1,0)
DENSITY = 26.
WHITE,GREY = 'e6e3da','b3b0a7'


def pic(r,at,name,o,du,dv):
    r.decal = True; r.face('pic',o,du,dv,uv=at[name]); r.decal = False


def shell(r):
    r.face('tile',(0,0,0),(W,0,0),(0,0,-D),'9a9c9b')
    r.face('board',(0,H,-D),(W,0,0),(0,0,D),'e9e7e0')
    r.face('paint',(0,0,0),(0,0,-D),(0,H,0),WHITE); r.face('paint',(W,0,-D),(0,0,D),(0,H,0),WHITE)
    r.face('paint',(0,0,-D),(W,0,0),(0,H,0),'dcd8cc')
    r.face('paint',(W,2.42,0),(-W,0,0),(0,H-2.42,0),WHITE)
    for x,s in ((0,1),(W,-1)): r.box('paint',x+s*.006,0,-D/2,.012,.09,D,'77756d',skip='yzZ')
    # 천장 형광등 두 줄
    for z in (-1.35,-3.45):
        for x in (.92,1.90):
            r.box('gloss',x,H-.055,z,.20,.055,1.30,'f0efea',skip='Y')
            for dx in (-.05,.05): r.tube('tube0',[(x+dx,H-.075,z-.61),(x+dx,H-.075,z+.61)],.015,'ffffff',8)
    r.box('gloss',1.45,H-.02,-4.9,.62,.022,.62,'e2e0d8',skip='Y')
    for i in range(7): r.box('gloss',1.45,H-.028,-5.13+i*.075,.50,.008,.012,'8e8c86',skip='Y')


def bottle(r,at,x,y,z,k,h=.19,rad=.030):
    tint = ('5a2019','e0cf98','31552f','a8602a','2d1e17','dcd8cc')[k%6]
    r.lathe('gloss',x,y,z,[(rad*.9,0),(rad,.01),(rad,h*.62),(rad*.42,h*.78),(rad*.40,h*.92)],tint,12)
    r.lathe('gloss',x,y+h*.90,z,[(rad*.5,0),(rad*.5,h*.08),(.001,h*.12)],('a82a20','c8261c','e6e2d6')[k%3],10)
    u0,v0,u1,v1 = at['labels']; k %= 8; s = (u1-u0)/8
    a = np.linspace(-1.1,1.1,7)
    if x>W/2: d = np.stack([-np.cos(a),0*a,np.sin(a)],1)[::-1]*[1,1,-1]
    else: d = np.stack([np.cos(a),0*a,np.sin(a)],1)[::-1]
    p = np.array([d*(rad+.0008)+[x,y+h*.16,z],d*(rad+.0008)+[x,y+h*.52,z]]); t = np.linspace(0,1,7)
    r.decal = True; r.grid('pic',p,np.array([d,d]),np.array([np.stack([u0+s*(k+t),0*t+v1],1),np.stack([u0+s*(k+t),0*t+v0],1)]),'ffffff'); r.decal = False


def bowls(r,x,y,z,n,rad=.075,tint='e4e0d4'):
    for i in range(n): r.lathe('gloss',x,y+i*.022,z,[(rad*.42,0),(rad*.45,.008),(rad*.86,.040),(rad,.060),(rad*.97,.061),(rad*.80,.040),(.001,.014)],tint if i%3 else '3c5a7c',16)


def kitchen(r,at):
    z0,z1 = -1.05,-4.55; mid,long = (z0+z1)/2,z0-z1
    # 손님 쪽 앞판은 널, 위는 두꺼운 나무 상판, 안쪽은 스테인리스 조리대
    r.box('wood',.66,.06,mid,.05,.98,long,'a3794c',grain='z',skip='y')
    for i in range(24): r.box('wood',.688,.08,z0-.08-i*.146,.008,.92,.128,('a87d4e','9c7146','b0865a')[i%3],bevel=.002,grain='y',skip='x')
    r.box('wood',.66,1.04,mid,.30,.040,long+.06,'b98d5a',grain='z')
    r.box('steel',.26,.0,mid,.52,.84,long,'a5a8a8',skip='yx'); r.box('steel',.27,.84,mid,.56,.030,long,'b4b7b7',skip='x')
    r.box('wood',.36,.0,z0+.02,.66,1.04,.04,'9c7146',grain='y',skip='y')
    # 철판 둘과 뒤집개, 뚜껑
    for z in (-1.95,-3.05):
        r.box('iron',.27,.87,z,.44,.030,.86,'2e2c2a'); r.box('steel',.27,.86,z,.48,.018,.90,'8f9292')
        for dz,rad in ((-.22,.105),(.10,.10)):
            r.lathe('food',.27,.900,z+dz,[(rad*.93,0),(rad,.010),(rad*.95,.024),(.001,.028)],'9a5a26',18)
            for i in range(5): r.tube('gloss',[(.27-rad*.72,.929,z+dz-.06+i*.030),(.27,.932,z+dz-.05+i*.030),(.27+rad*.72,.929,z+dz-.06+i*.030)],.0035,'e6d9a8' if i%2 else '4a2114',5)
    r.lathe('steel',.25,.90,-2.34,[(.12,0),(.125,.01),(.10,.055),(.03,.075),(.001,.077)],'b9bcbc',20); r.lathe('leather',.25,.975,-2.34,[(.012,0),(.02,.012),(.02,.028),(.001,.034)],'221f1d',10)
    for z,a in ((-1.72,25),(-2.82,-15)):
        with r.place(.42,.905,z,yaw=a): r.box('steel',0,0,0,.10,.004,.09,'b5b8b8'); r.tube('leather',[(.05,.006,0),(.19,.045,0)],.008,'2a2623',7)
    # 후드와 굴뚝
    r.box('steel',.36,1.98,-2.5,.72,.30,2.05,'a9acac',skip='x'); r.box('steel',.40,1.955,-2.5,.80,.035,2.13,'c0c2c1',skip='x'); r.box('steel',.24,2.28,-2.5,.34,H-2.28,.42,'9da0a0',skip='xY')
    # 벽 선반 두 단: 그릇, 양념, 깡통
    for y in (1.36,1.68):
        r.box('steel',.13,y,mid,.26,.018,long-.1,'b0b3b3',skip='x')
        for z in np.arange(z0-.3,z1,-.8): r.box('steel',.12,y-.10,z,.02,.10,.02,'8a8d8d')
    rng = np.random.default_rng(3); z = z0-.15; k = 0
    while z>z1+.15:
        if k%4==0: bowls(r,.13,1.378,z,5+k%3); z -= .19
        elif k%4==2: r.lathe('gloss',.13,1.378,z,[(.055,0),(.055,.15),(.05,.155),(.001,.156)],('c23a2a','2f5c86','d8a63a')[k//4%3],16); z -= .15
        else: bottle(r,at,.12,1.378,z,k,.20+.03*(k%2)); z -= .10
        k += 1
    z = z0-.12; k = 1
    while z>z1+.15:
        if z>-1.42 or z<-3.60:
            if k%3==0: bowls(r,.13,1.698,z,4,.085)
            else: bottle(r,at,.12,1.698,z,k+3,.22)
        z -= .16; k += 1
    # 후드 앞 가로대에 매단 국자와 집게, 행주
    r.tube('steel',[(.78,1.90,-1.5),(.78,1.90,-3.5)],.008,'c4c6c6',8)
    for i in range(11):
        z = -1.60-i*.175; l = .20+.05*(i%3); r.tube('steel',[(.78,1.90,z),(.78,1.90-l,z)],.005,'b4b7b7',6)
        if i%3==0: r.lathe('steel',.78,1.90-l-.05,z,[(.001,0),(.03,.008),(.042,.035),(.040,.036)],'b9bcbc',12)
        elif i%3==1: r.box('steel',.78,1.90-l-.09,z,.004,.10,.07,'b9bcbc')
        else: r.box('cloth',.78,1.90-l-.12,z,.012,.20,.10,('e4e0d6','c9d6dc','d9b9a6')[i//3%3])
    # 상판 위: 물통, 컵, 젓가락통, 접시
    for i in range(6): r.lathe('gloss',.66,1.08,-1.22-i*.095,[(.026,0),(.033,.085),(.031,.085),(.024,.006),(.001,.006)],'c9dbe0',12)
    r.lathe('gloss',.66,1.08,-1.90,[(.055,0),(.062,.02),(.060,.19),(.045,.215),(.001,.22)],'9fc0cc',18)
    for z in (-2.35,-3.35,-4.2):
        r.lathe('wood',.67,1.08,z,[(.035,0),(.036,.10),(.030,.10),(.030,.02),(.001,.02)],'6d4328',14)
        for i in range(7): a = i*.9; r.tube('wood',[(.67+.010*np.cos(a),1.10,z+.010*np.sin(a)),(.67+.028*np.cos(a),1.27+.01*(i%3),z+.028*np.sin(a))],.0032,'d2ad74',5)
        bottle(r,at,.64,1.08,z-.11,0); bottle(r,at,.64,1.08,z-.18,1,.17)
    # 조리대 뒷벽의 흰 타일과 쪽지
    r.decal = True; r.face('tilew',(.003,.87,z0),(0,0,-long),(0,.48,0),'e3e3de'); r.decal = False
    # 계산대: 문 안 왼쪽
    r.box('wood',.36,.0,-.62,.60,.86,.58,'8c633c',grain='y',skip='yx'); r.box('wood',.37,.86,-.62,.66,.03,.64,'b0865a',grain='z',skip='x')
    r.box('gloss',.34,.89,-.66,.32,.10,.34,'3a3b3d'); r.box('gloss',.30,.99,-.66,.18,.10,.26,'d6d4cc')
    with r.place(.44,1.0,-.66,yaw=0,pitch=0,roll=28): r.box('gloss',0,0,0,.012,.16,.24,'202326')
    pic(r,at,'till',(.18,.60,-.328),(.30,0,0),(0,.11,0))
    r.lathe('gloss',.56,.89,-.42,[(.05,0),(.055,.05),(.052,.052),(.04,.01),(.001,.01)],'7d3b2c',14)
    for i,(n,y,h) in enumerate((('calendar',1.42,.40),('poster0',1.40,.44))): pic(r,at,n,(.004,y,-.18-i*.42),(0,0,-h*.71),(0,h,0))


def lantern(r,at):
    x,y,z = .98,1.52,-1.62; a = np.linspace(0,2*np.pi,33); d = np.stack([np.sin(a),0*a,np.cos(a)],1); u0,v0,u1,v1 = at['lantern']
    P,N,T = [],[],[]
    for i in range(23):
        t = i/22; s = np.sin(np.pi*(.10+.80*t)); rad = .165*s**.75*(1+.018*(i%2)); P.append(d*rad+[x,y+.36*t,z]); m = d*s+[0,-np.cos(np.pi*(.10+.80*t)),0]; N.append(m/np.linalg.norm(m,axis=1,keepdims=True)); T.append(np.stack([u0+(u1-u0)*((a/(2*np.pi)+.25)%1.0001),0*a+v1+(v0-v1)*t],1))
    # 글자가 앞(길 쪽)에 오도록 그림을 돌린다. 이음은 뒤로 간다.
    for t in T: t[:,0] = u0+(u1-u0)*np.abs(((np.linspace(.25,1.25,33))%1.))
    r.thin = True; r.grid('lantern',np.array(P),np.array(N),np.array(T),'ffffff'); r.thin = False
    for q in (y-.012,y+.352): r.lathe('gloss',x,q,z,[(.055,0),(.064,.004),(.064,.026),(.050,.03)],'1c1a19',20)
    r.tube('leather',[(x,H,z),(x,y+.38,z)],.004,'1c1a19',5)


def chair(r,x,z):
    with r.place(x,0,z):
        for sx in (-1,1):
            for sz in (-1,1): r.tube('steel',[(sx*.17,.0,sz*.17),(sx*.15,.44,sz*.15)],.010,'b7babb',7)
        r.tube('steel',[(-.15,.18,-.158),(.15,.18,-.158)],.007,'b7babb',6); r.tube('steel',[(-.15,.18,.158),(.15,.18,.158)],.007,'b7babb',6)
        r.box('vinyl',0,.44,0,.37,.055,.36,'2c5f9e',bevel=.018)
        for sz in (-1,1): r.tube('steel',[(-.15,.44,sz*.15),(-.19,.62,sz*.155),(-.215,.82,sz*.155)],.010,'b7babb',7)
        with r.place(-.208,.64,0,roll=7): r.box('vinyl',0,0,0,.030,.20,.35,'2c5f9e',bevel=.012)


def tables(r,at):
    """오른쪽 벽을 따라 놓인 긴 상과 파란 의자."""
    r.box('wood',W-.235,.70,-3.30,.47,.036,3.90,'bd9462',grain='z',skip='X')
    r.box('wood',W-.46,.64,-3.30,.03,.06,3.84,'9c7146',grain='z')
    for z in (-1.50,-3.30,-5.10): r.box('steel',W-.40,0,z,.05,.66,.05,'8f9292',skip='yY')
    for z in (-1.75,-2.45,-3.15,-3.85,-4.55): chair(r,W-.80,z)
    for i,z in enumerate((-1.90,-3.00,-4.10)):
        for k,dz in enumerate((0,.07,.14)): bottle(r,at,W-.09,.736,z-dz,k,.18-.02*k)
        r.lathe('wood',W-.10,.736,z+.10,[(.033,0),(.034,.10),(.028,.10),(.028,.02),(.001,.02)],'6d4328',14)
        for j in range(6): a = j*1.05; r.tube('wood',[(W-.10+.010*np.cos(a),.75,z+.10+.010*np.sin(a)),(W-.10+.026*np.cos(a),.93,z+.10+.026*np.sin(a))],.0032,'d2ad74',5)
        r.box('gloss',W-.10,.736,z+.24,.10,.07,.13,'ece9e0')
        with r.place(W-.16,.736,z+.42,roll=-14): r.box('card',0,0,0,.006,.20,.13,'7a2c22')
    r.lathe('gloss',W-.27,.736,-2.62,[(.10,0),(.135,.010),(.137,.014),(.10,.006),(.001,.006)],'e6e3da',24); r.lathe('food',W-.27,.744,-2.62,[(.092,0),(.095,.012),(.001,.018)],'9a5a26',20)
    r.lathe('gloss',W-.34,.736,-2.36,[(.026,0),(.033,.085),(.031,.085),(.024,.006),(.001,.006)],'c9dbe0',12)
    # 큰 붓글씨와 그 위의 차림표
    pic(r,at,'mural',(W-.004,1.10,-3.95),(0,0,2.55),(0,.95,0))
    for i in range(10): pic(r,at,f'menu{i}',(W-.004,2.10,-5.02+i*.30),(0,0,.105),(0,.37,0))
    pic(r,at,'poster1',(W-.004,1.30,-4.75),(0,0,.34),(0,.48,0))


def fridge(r,at):
    """문 오른쪽의 낮은 음료 냉장고. 벽의 붓글씨를 가리지 않는 높이다."""
    x,z = W-.30,-.66
    r.box('gloss',x,.04,z,.58,1.06,.66,'f1f0eb',bevel=.012,skip='y'); r.box('gloss',x-.292,.20,z,.006,.74,.54,'2b3639'); r.box('gloss',x-.300,.17,z,.010,.03,.60,'c3c4c2'); r.box('gloss',x-.300,.95,z,.010,.11,.60,'3c6f9c')
    for sz in (-.285,.285): r.box('gloss',x-.300,.20,z+sz,.012,.75,.030,'d5d6d3')
    for j,y in enumerate((.24,.48,.72)):
        r.box('steel',x-.297,y-.012,z,.006,.008,.53,'a9acac')
        for i in range(7):
            t = ('2c6f58','a83a2a','d2a23a','2c5f9e','e0dccf','6b3a22','4f8a94')[(i*3+j*2)%7]; r.lathe('drink',x-.300,y,z-.225+i*.075,[(.026,0),(.027,.13),(.012,.17),(.012,.195),(.001,.197)],t,10)
    r.tube('steel',[(x-.318,.45,z+.24),(x-.335,.48,z+.24),(x-.335,.76,z+.24),(x-.318,.79,z+.24)],.008,'8f9292',7)
    bowls(r,x+.10,1.10,z-.18,6); bowls(r,x+.10,1.10,z,4,.085); r.box('carton',x+.04,1.10,z+.19,.34,.13,.22,'b48d5c')


def back(r,at):
    z = -D
    r.box('wood',1.30,0,z+.02,1.10,2.06,.04,'6b4a2e',grain='y',skip='yz'); r.face('paint',(.82,0,z+.043),(.96,0,0),(0,1.98,0),'9a9182')
    a = np.linspace(0,1,41); p = np.array([np.stack([.82+.96*a,0*a+y,z+.10+k*.018*np.sin(a*np.pi*9)],1) for y,k in ((1.36,1.),(1.62,.7),(1.92,.15))]); dz = np.gradient(p[0,:,2],p[0,:,0]); n = np.stack([-dz,0*dz,1+0*dz],1); n /= np.linalg.norm(n,axis=1,keepdims=True)
    u0,v0,u1,v1 = at['noren']; uv = np.array([np.stack([u0+(u1-u0)*a,0*a+v],1) for v in (v1,v0+(v1-v0)*.45,v0)]); r.thin = True; r.grid('pic',p,np.array([n]*3),uv,'ffffff'); r.thin = False
    r.tube('wood',[(.78,1.935,z+.10),(1.82,1.935,z+.10)],.014,'4a3020',8)
    r.box('gloss',.40,1.95,z+.11,.62,.24,.20,'e4e2da',bevel=.02); r.box('gloss',.40,1.965,z+.212,.54,.035,.006,'77777a')
    r.disc('gloss',(2.22,2.02,z+.03),(0,0,1),.150,'2b2927',28); r.decal = True; r.disc('pic',(2.22,2.02,z+.034),(0,0,1),.135,'ffffff',28,uv=at['clock']); r.decal = False
    r.box('wood',2.28,1.50,z+.12,.74,.03,.22,'8c633c'); [bowls(r,2.02+.17*i,1.53,z+.12,3+i%2) for i in range(4)]
    for i in range(3): r.box('carton',2.34,.0+.30*i,z+.26,.50-.04*i,.29,.40,('a8804f','b48d5c','9c7648')[i])
    r.box('gloss',.30,0,z+.33,.56,1.70,.60,'d3d4d1',bevel=.012,skip='y'); r.box('gloss',.30,1.10,z+.632,.55,.010,.006,'8b8c8a'); r.box('steel',.10,1.18,z+.65,.02,.34,.02,'9a9d9d')


def build(r,at):
    shell(r); kitchen(r,at); lantern(r,at); tables(r,at); fridge(r,at); back(r,at)
    out = [dict(kind=1,o=(x-.09,H-.095,z-.62),u=(.18,0,0),v=(0,0,1.24),n=(0,-1,0),rgb=np.array((1.,.985,.95))*8.5) for z in (-1.35,-3.45) for x in (.92,1.90)]
    out.append(dict(kind=1,o=(.88,1.50,-1.72),u=(.2,0,0),v=(0,0,.2),n=(0,-1,0),rgb=np.array((1.,.30,.14))*2.5))
    out.append(dict(kind=0,o=(0,.1,.02),u=(W,0,0),v=(0,2.3,0),n=(0,0,-1),rgb=np.array((1.,1.,1.))))
    return out,dict(kind='peek',top=H)
