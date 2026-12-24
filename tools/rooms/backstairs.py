"""목욕탕 뒷계단. 보일러실 뒷문에서 아래 길까지 두 벽 사이로 내려가는 시멘트 계단(c2_08, c6_03).

아래 문의 문턱이 원점이다. z 는 비탈 안쪽(오르는 쪽), x 는 아래 문을 등지고 서서 오른쪽의 반대, y 는 아래 문턱에서 위로 잰다.
"""
import numpy as np
from scipy.ndimage import gaussian_filter
from science import DARK,STEEL,bump
from boiler import iron_door
from backstairs_art import WIDE as PANEL,TALL as PANEL_H,PER,growth

SUN = (.12,.97,-.20)
HAZE = .16                               # 젖빛 지붕을 지나며 옅어진 볕. 지붕은 빛 계산에서 빠지므로 그대로 두면 디딤판이 하얗게 탄다.
W = 1.36
RISE,RUN = .179,.27
FLIGHTS = (17,16,17)
PAD,REST = 1.75,1.25                      # 양쪽 끝의 바닥, 가운데 참
ROOM = 2.45                               # 디딤판에서 지붕까지
CONC,CONC2,STONE,IRON,RUST = '86827a','7d7a71','8b857b','3b3e3e','7a4a34'
MOSS = ('3f5128','4a5d2e','36472a','55682f')
GUT = .16                                 # 오른쪽 도랑의 폭
HAND = .17                                # 손자국 벽이 시작하는 z


def plan():
    """계단을 토막으로 나눈다: (z0, z1, y0, y1)"""
    out = [(0.,PAD,0.,0.)]; z = PAD; y = 0.
    for i,n in enumerate(FLIGHTS):
        out.append((z,z+n*RUN,y,y+n*RISE)); z += n*RUN; y += n*RISE
        q = REST if i<2 else PAD; out.append((z,z+q,y,y)); z += q
    return out,z,y


PARTS,LONG,HIGH = plan()


def level(z):
    for a,b,c,d in PARTS:
        if z<=b: return c+(d-c)*(z-a)/(b-a)
    return HIGH


def noise(a,b,k=0.):
    return .5+.25*np.sin(a*1.9+b*1.1+k)+.25*np.sin(a*.8-b*2.7+k*2.3)


def height(p):
    return p[...,1]-np.interp(p[...,2],[v for q in PARTS for v in q[:2]],[v for q in PARTS for v in q[2:]])


def dirt_left(p):
    """목욕탕 쪽 벽. 발치는 튄 물에 푸르스름하게 젖었고, 관을 묶은 자리마다 물이 흘러내렸고, 손잡이 위는 손때가 탔다."""
    z = p[...,2]; h = height(p); far = ((z-PAD)/1.1).clip(0,1)
    foot = np.exp(-h.clip(0)/.17)*(.55+.45*noise(z*2.1,0*z)); run = (noise(z*3.3,h*.2,1.)**3+.5*bump(np.mod(z+.2,1.31)-.65,.10))*np.where(h<2.0,np.exp((h-2.0)/.75),np.exp((2.0-h)/.25)); hand = bump(h-.99,.10)*(.6+.4*noise(z,0*z)); top = bump(h-ROOM-.1,.30)
    return (1-far[...,None]*(.42*foot[...,None]*np.array([1.,.72,1.25])+(.36*run+.12*hand+.25*top)[...,None])).clip(.15),far*(.16+.52*foot+.45*run+.12*top).clip(0,.82)


def dirt_tread(z0,z1,flat=False):
    """디딤판. 가운데는 발에 닳아 밝고, 양옆과 안쪽 구석에는 흙과 이끼 물이 남았다."""
    def look(p):
        x,z = p[...,0],p[...,2]; side = np.minimum(x,W-GUT-x).clip(0); worn = bump(x-.60-.05*np.sin(z*1.3),.27); nook = bump(z1-z,.045 if not flat else .02); dirt = np.maximum(bump(side,.13)*(.6+.4*noise(x*3,z*2.3)),.8*nook)
        return (.90+.16*worn+(0 if flat else .20*bump(z-z0,.030)*(.45+.55*worn)))[...,None]*(1-dirt[...,None]*np.array([.48,.38,.58])),(.42+.30*dirt-.22*worn).clip(0,.85)
    return look


def dirt_riser(y0,y1):
    def look(p):
        x,y = p[...,0],p[...,1]; side = np.minimum(x,W-GUT-x).clip(0); dirt = np.maximum(bump(side,.12),.75*np.exp(-(y-y0)/.035)); scuff = bump(x-.6,.25)*bump(y1-y,.05)
        return (1-dirt[...,None]*np.array([.46,.36,.56]))*(1-.14*scuff[...,None]),(.34+.20*dirt).clip(0,.6)
    return look


def dirt_end(p):
    h = height(p); foot = np.exp(-h.clip(0)/.14); return (1-.34*foot-.16*bump(h-2.0,.12))[...,None]*(1-foot[...,None]*np.array([.08,0,.14])),(.22+.45*foot).clip(0,.8)


def slab(r,mat,x,z0,z1,y0,y1,h,left,tint,density=.6,shift=0.,dirt=None):
    """비탈을 따라 기운 벽 한 판. left 면 +x 를 본다."""
    a,b = np.array([x,y0,z0]),np.array([x,y1,z1])
    if left: a,b = b,a
    up = np.array([0,h,0]); p = np.array([[a,b],[a+up,b+up]])
    if not dirt: return r.grid(mat,p,np.broadcast_to((1. if left else -1.,0,0),(2,2,3)),np.stack([p[...,2]+shift,p[...,1]],-1),tint,density)
    def look(m,k): t,v = np.meshgrid(np.linspace(0,1,m+1),np.linspace(0,1,k+1)); q = a+t[...,None]*(b-a)+v[...,None]*up; return (q,*dirt(q))
    q,shade,wear = look(*r.spare(look,8,22)); r.grid(mat,q,np.broadcast_to((1. if left else -1.,0,0),q.shape),np.stack([q[...,2]+shift,q[...,1]],-1),tint,density,shade=shade,wear=wear)


def panel(r,mat,o,du,dv,tint,dirt,step,density,shift=(0.,0.)):
    """딱 맞대는 때 낀 면. kit 의 rough 는 바닥을 벽 속으로 밀어 넣느라 넓혀서 단 모서리에 쓰면 삐져나온다."""
    o,du,dv = (np.asarray(v,float) for v in (o,du,dv)); a,b = np.linalg.norm(du),np.linalg.norm(dv); n = np.cross(du,dv)/a/b
    def look(m,k): s,t = np.meshgrid(np.linspace(0,1,m+1),np.linspace(0,1,k+1)); q = o+s[...,None]*du+t[...,None]*dv; return (q,*dirt(q))
    q,shade,wear = look(*r.spare(look,max(1,round(a/step)),max(2,round(b/step)))); s,t = np.meshgrid(np.linspace(0,a,q.shape[1])+shift[0],np.linspace(0,b,q.shape[0])+shift[1])
    r.grid(mat,q,np.broadcast_to(n,q.shape),np.stack([s,t],-1),tint,density,shade=shade,wear=wear)


def steps(r):
    rng = np.random.default_rng(5); floors = []; x0,x1 = 0.,W-GUT; m,w = (x0+x1)/2,x1-x0
    for i,(a,b,c,d) in enumerate(PARTS):
        if c==d:
            r.rough('slab',(x0,c,b),(w,0,0),(0,0,a-b),'77746c' if i else '706e66',dirt_tread(a,b,True),.10,.8); floors.append((-.1,a-.1,W+.1,b+.02,round(c,3)))
            continue
        n = FLIGHTS[(i-1)//2]
        for k in range(n):
            y = c+(k+1)*RISE; z = a+k*RUN; t = ('7b786f','767369','807c73')[int(rng.integers(3))]
            # 아래 문에서 멀리 올려다보는 단은 모서리를 깎지 않는다(가는 면이 흰 점선으로 끊긴다).
            e = .009 if i==1 else 0; panel(r,'slab',(x0,y,z+RUN+.012),(w,0,0),(0,0,-RUN-.012+e),t,dirt_tread(z,z+RUN),.07,.75,(k*.37,k*.61)); panel(r,'slab',(x1,y-RISE-.004,z),(-w,0,0),(0,RISE+.004-e,0),t,dirt_riser(y-RISE,y),.075,.75,(k*.53,k*.29))
            if e: r.grid('slab',np.array([[(x1,y-e,z),(x0,y-e,z)],[(x1,y,z+e),(x0,y,z+e)]]),np.broadcast_to((0,.7071,-.7071),(2,2,3)),np.array([[(0,0),(w,0)],[(0,e),(w,e)]])+k*.4,'8d8a80',.75)
            floors.append((-.1,z,W+.1,z+RUN+.02 if k<n-1 else z+RUN,round(y,3)))
    return floors


def gutter(r):
    x = W-GUT/2
    for a,b,c,d in PARTS:
        n = max(1,round((b-a)/.9))
        for k in range(n):
            z0,z1 = a+(b-a)*k/n,a+(b-a)*(k+1)/n; y0,y1 = c+(d-c)*k/n,c+(d-c)*(k+1)/n
            p = np.array([[(W,y0-.05,z0),(W-GUT,y0-.05,z0)],[(W,y1-.05,z1),(W-GUT,y1-.05,z1)]]); nrm = np.cross(p[0,1]-p[0,0],p[1,0]-p[0,0]); nrm /= np.linalg.norm(nrm)
            r.grid('stone',p,np.broadcast_to(nrm,(2,2,3)),p[...,[0,2]],'3c3e38',.6)
        # 도랑 옆 턱
        s = np.array([0,d-c,b-a]); L = np.linalg.norm(s); r.tube('slab',[(W-GUT,c-.012,a),(W-GUT,d-.012,b)],.026,'6d6a61',6)


def left_wall(r,at):
    """목욕탕 쪽 시멘트 벽. 거푸집 이음매마다 색이 조금 다르다."""
    rng = np.random.default_rng(3)
    for i,(a,b,c,d) in enumerate(PARTS):
        n = max(1,round((b-a)/1.55))
        for k in range(n):
            z0,z1 = a+(b-a)*k/n,a+(b-a)*(k+1)/n; y0,y1 = c+(d-c)*k/n,c+(d-c)*(k+1)/n
            if i==0:
                continue
            slab(r,'plaster',0,z0,z1,y0-.3,y1-.3,ROOM+.9,True,CONC if i==1 and k==0 else (CONC,'827e75','8a867d')[int(rng.integers(3))],shift=k*3.1,dirt=dirt_left)
            r.tube('felt',[(.001,y1-.25,z1),(.001,y1+ROOM+.4,z1)],.006,'4c4a44',4)
    # 맨 아래 판: 이끼가 손바닥 모양으로 벗겨진 벽
    z0,z1 = HAND,HAND+PANEL
    lift = gaussian_filter(growth()[1],.0035*PER)*1.15; rows,cols = 201,141       # 1 cm 마다 이끼 두께만큼 내민다
    s,t = np.meshgrid(np.linspace(0,1,cols),np.linspace(0,1,rows)); x = lift[((1-t)*(lift.shape[0]-1)).astype(int),(s*(lift.shape[1]-1)).astype(int)]; x[[0,-1]] = 0; x[:,[0,-1]] = 0
    dy,dz = np.gradient(x,PANEL_H/(rows-1),PANEL/(cols-1)); n = np.stack([np.ones_like(x),-dy*.8,dz*.8],-1); n /= np.linalg.norm(n,axis=-1,keepdims=True)
    u0,v0,u1,v1 = at['moss']; r.grid('pic',np.stack([x,t*PANEL_H,z1-s*PANEL],-1),n,np.stack([u0+(u1-u0)*s,v1+(v0-v1)*t],-1),'ffffff',density=1.6)
    r.face('plaster',(0,PANEL_H,PAD),(0,0,-PAD),(0,ROOM+.6-PANEL_H,0),CONC,density=.7)
    r.face('plaster',(0,0,z0),(0,0,-z0),(0,PANEL_H,0),CONC,density=.7); r.face('plaster',(0,0,PAD),(0,0,z1-PAD),(0,PANEL_H,0),CONC,density=.7)


def block(r,rng,x,z0,z1,y0,y1,tint):
    """앞면이 배부르고 모서리가 닳은 돌 하나. 이끼는 발치와 돌 틈에서 번져 나온다."""
    u = np.r_[0,.016,np.linspace(.06,z1-z0-.06,max(2,int((z1-z0)/.13))) if z1-z0>.16 else (z1-z0)/2,z1-z0-.016,z1-z0]; v = np.array([0,.014,(y1-y0)*.35,(y1-y0)*.68,y1-y0-.014,y1-y0]); s,t = np.meshgrid(u,v)
    d = rng.normal(0,.0035,s.shape); d[[1,-2]] += .004; d[:,[1,-2]] += .004; d[[0,-1]] = .040; d[:,[0,-1]] = .040; s = s+np.where(d<.03,rng.normal(0,.003,s.shape),0); t = t+np.where(d<.03,rng.normal(0,.003,s.shape),0)
    p = np.stack([x+d,y0+t,z0+s],-1); n = np.cross(np.gradient(p,axis=1),np.gradient(p,axis=0)); n /= np.linalg.norm(n,axis=2,keepdims=True)
    h = height(p); rim = (d>.03)*1.; wet = np.exp(-(h+.05).clip(0)/.33)*(.45+.75*noise(p[...,2]*1.7,0*h,2.)); top = .30*bump(h-ROOM,.5)*noise(p[...,2]*1.3,h)
    r.grid('ashlar',p,n,np.stack([p[...,2]+rng.uniform(0,9),p[...,1]],-1),tint,.55,shade=(1-.55*rim-.22*np.exp(-h.clip(0)/.2))[...,None]*np.ones(3),wear=(.10+.62*wet+top+.16*rim+.10*noise(p[...,2]*2.3,h*2.,4.)).clip(0,.95))


def right_wall(r):
    """비탈을 받친 돌담. 어두운 바탕 앞에 돌을 하나씩 쌓는다."""
    rng = np.random.default_rng(17); h = .265
    for a,b,c,d in PARTS:
        n = max(1,round((b-a)/2.4))
        for k in range(n): slab(r,'rock',W+.05,a+(b-a)*k/n,a+(b-a)*(k+1)/n,c+(d-c)*k/n-.35,c+(d-c)*(k+1)/n-.35,ROOM+1.1,False,'3a3833',.4)
    row = 0; y = -.10
    while y<HIGH+ROOM+.4:
        z = -rng.uniform(.05,.4)
        while z<LONG:
            w = rng.uniform(.34,.58); lo,hi = level(max(z,0)),level(min(z+w,LONG)); mid = y+h/2
            if mid>lo-.30 and mid<hi+ROOM+.35:
                t = ('8b857b','7e7970','938d83','77736c','857b6c')[int(rng.integers(5))]
                a0,b0 = max(z+.006,.0),min(z+w-.006,LONG)
                if b0-a0>.05: block(r,rng,W-.007-rng.uniform(0,.018),a0,b0,y+.005,y+h-.005,t)
            z += w
        y += h; row += 1


def ends(r,at):
    # 아래 문: 바깥 돌담 쪽
    def wall(m,w,h,top,tint):
        a,b = m-w/2,m+w/2
        r.rough('plaster',(-.02,-.05,0),(a+.02,0,0),(0,top,0),tint,dirt_end,.10,.8); r.rough('plaster',(b,-.05,0),(W+.08-b,0,0),(0,top,0),tint,dirt_end,.10,.8); r.face('plaster',(a,h,0),(w,0,0),(0,top-h-.05,0),tint,density=.8)
    wall(.62,.80,1.86,ROOM+.6,CONC2); iron_door(r,.62,0,.80,1.86,'5e6d66',-1)
    with r.place(W,HIGH,LONG,180): wall(W-.62,.82,1.95,ROOM+.6,CONC2); iron_door(r,W-.62,0,.82,1.95,'5f6f6c',-1); r.face('pic',(W-.62-.15,2.06,.003),(.30,0,0),(0,.0986,0),uv=at['way'])
    with r.place(0,HIGH,LONG-.15,90): r.face('pic',(.10,1.42,.004),(.30,0,0),(0,.092,0),uv=at['step'])


def roof(r):
    """골이 진 젖빛 판. 서까래 사이로 낮빛이 고르게 내려온다."""
    lights = []
    for i,(a,b,c,d) in enumerate(PARTS):
        s = np.array([0,d-c,b-a]); old = r.object; r.object = 'frost'
        n = max(1,round((b-a)/.92))
        for k in range(n):
            p = np.array([-.05,c+ROOM+.06,a])+s*k/n; r.face('frost',p,(W+.12,0,0),s/n,'cfd6cc',uv=(i*3+k,0,i*3+k+.9,.8))
        r.object = old
        for k in range(n+1):
            p = np.array([W/2,c+ROOM,a])+s*k/n
            if k==n and i<len(PARTS)-1: continue
            r.box('wood',p[0],p[1]-.05,min(max(p[2],.03),LONG-.03),W+.06,.08,.045,'5d4e3e',.003,'xX',density=.6)
        for x,rad in ((.005,.045),(W/2,.020),(W+.005,.050)):
            q = np.array([x,c+ROOM+.030,a]); r.tube('wood',[q,q+s],rad,'665645',6,density=.6)
        u = np.array([W-.04,0,0]); o = np.array([.02,c+ROOM+.02,a+.02]); v = s*(1-.04/(b-a)); nrm = -np.cross(v,u); nrm /= np.linalg.norm(nrm); nrm = nrm if nrm[1]<0 else -nrm
        m = max(1,round((b-a)/1.4))
        for k in range(m): lights.append(dict(kind=3,o=o+v*k/m,u=u,v=v/m,n=nrm,rgb=np.array((.62,.66,.62))*(.85 if i in (1,2) else 1.10)))
    return lights


def rail(r):
    x = .075; tint = '7f8a86'
    for i,(a,b,c,d) in enumerate(PARTS):
        z0,z1 = (a+.25 if i==0 else a),(b-.25 if i==len(PARTS)-1 else b)
        if i==0: z0 = HAND+PANEL
        r.tube('enamel',[(x,c+.86,z0),(x,d+.86,z1)],.019,tint,10); n = max(1,round((z1-z0)/1.35))
        for k in range(n+1):
            z = z0+(z1-z0)*k/n; y = c+(d-c)*(z-a)/(b-a)+.86; r.tube('enamel',[(.0,y-.07,z),(x,y-.07,z),(x,y-.015,z)],.009,RUST,6)
    for p in ((x,.86,HAND+PANEL),(x,HIGH+.86,LONG-.25)): r.tube('enamel',[p,(.0,p[1],p[2])],.019,tint,10)


def pipes(r):
    # 위 보일러실에서 내려오는 배수관과 전선
    for x,y,rad,t in ((.055,1.98,.034,'6f5a4a'),(.045,2.09,.020,'8d8f86')):
        for a,b,c,d in PARTS:
            r.tube('metal',[(x,c+y,a),(x,d+y,b)],rad,t,10); n = max(1,round((b-a)/1.5))
            for k in range(n): z = a+(b-a)*(k+.5)/n; q = c+(d-c)*(k+.5)/n+y; r.box('metal',.03,q-rad-.012,z,.075,rad*2+.024,.025,IRON,.003,'x')
        for i in range(1,len(PARTS)): a,_,c,_ = PARTS[i]; r.lathe('metal',x,c+y-rad*1.4,a,[(.001,0),(rad*1.45,.004),(rad*1.45,rad*2.7),(.001,rad*2.8)],'5c4a3e' if rad>.03 else '7a7c74',10)
    # 도랑으로 물을 빼는 짧은 관
    z = PARTS[2][0]+.55; y = PARTS[2][2]; a,b = np.array([W+.03,y+.425,z]),np.array([W-.165,y+.395,z]); n = (b-a)/np.linalg.norm(b-a)
    # 돌 틈을 모르타르로 메우고 꽂은 관. 끝은 비어 있어 속이 검다
    r.tube('slab',[a+n*.03,a+n*.078,a+n*.092],[.050,.044,.029],'4d4a42',14); r.tube('metal',[a,b],.027,'5b554c',18); r.tube('metal',[b-n*.012,b+n*.002],.0305,'544c43',18); r.disc('felt',b+n*.0025,n,.0235,'0e0d0c',18)


def green(r):
    """발치의 이끼와 돌 틈의 풀"""
    rng = np.random.default_rng(23)
    for k in range(210):
        z = LONG*rng.random()**1.35; y = level(z); s = rng.uniform(.012,.034)
        if rng.random()<.62: r.rock('ashlar',W-.022-rng.uniform(0,.02),y-.05+rng.uniform(0,.18)*rng.random(),z,s,MOSS[int(rng.integers(4))],k,.30)
    r.thin = True
    for k in range(34):
        z = rng.uniform(.4,LONG-.6); y = level(z)+rng.uniform(-.04,1.15)*(1 if k%2 else .1); x = W-.005
        for j in range(int(rng.integers(5,9))):
            a = rng.uniform(-1.2,1.2); l = rng.uniform(.07,.17); q = np.array([-rng.uniform(.25,.8)*l,l*.75,np.sin(a)*l*.7]); side = np.array([0,.0,1.])*.006
            o = np.array([x,y,z]); tip = o+q-[.02,.0,0]; mid = o+q*.55+[0,.02,0]
            p = np.array([[o-side,o+side],[mid-side*1.6,mid+side*1.6],[tip-side*.2,tip+side*.2]]); n = np.cross(p[0,1]-p[0,0],p[1,0]-p[0,0]); n /= np.linalg.norm(n)
            for s in (1,-1): r.grid('leaf',p if s>0 else p[:,::-1],np.broadcast_to(n*s,(3,2,3)),np.zeros((3,2,2)),('5f7a3a','6f8a44','4f6a34')[k%3],1.,size=(.04,.08))
    r.thin = False


def leaves(r):
    """지붕 틈으로 날아든 마른 잎. 단 안쪽 구석에 몰린다."""
    rng = np.random.default_rng(41); r.thin = True; r.decal = True
    for k in range(64):
        z = rng.uniform(.3,LONG-.3); i = next(i for i,q in enumerate(PARTS) if z<=q[1]); a,b,c,d = PARTS[i]
        if c!=d: j = int((z-a)/RUN); z = a+j*RUN+RUN-rng.uniform(.03,.09); y = c+(j+1)*RISE
        else: y = c
        x = rng.choice([rng.uniform(.03,.22),rng.uniform(W-GUT-.20,W-GUT-.04),rng.uniform(.2,1.0)],p=[.42,.42,.16]); l = rng.uniform(.020,.036)
        with r.place(x,y+.002,z,rng.uniform(0,360)):
            t = np.linspace(-1,1,5); w = .42*(1-t**2)**.7+.02; p = np.array([[(-l*q*e,.004+.007*abs(e)+.006*u*u,-l*u) for e in (1,0,-1)] for u,q in zip(t,w)])[:,::-1]; p[...,0] *= -1
            p = p[:,::-1]; n = np.cross(np.gradient(p,axis=1),np.gradient(p,axis=0)); n /= np.linalg.norm(n,axis=2,keepdims=True)
            if n[2,1,1]<0: p,n = p[:,::-1],-n[:,::-1]
            r.grid('leaf',p,n,p[...,[0,2]],('7a5a34','8c6b3a','6a4a30','6f6a3a')[k%4],1.,size=(.04,.05))
    r.thin = False; r.decal = False


def things(r,at):
    # 위 참: 식은 재를 담은 통과 빗자루
    y = HIGH; z = LONG-.42
    r.lathe('steel',W-.36,y,z-.50,[(.135,0),(.150,.30),(.158,.305),(.142,.29),(.128,.02),(.001,.02)],'7d8583',22); r.lathe('rock',W-.36,y+.20,z-.50,[(.143,0),(.09,.035),(.001,.05)],'a39f97',14)
    r.tube('wood',[(W-.05,y+1.28,z-.88),(W-.16,y+.30,z-.80)],.013,'a5825a',8,caps=True); r.lathe('cloth',W-.175,y+.0,z-.79,[(.085,0),(.060,.18),(.022,.32)],'9a7c4a',12)
    # 아래: 누가 접어 세워 둔 우산과 화분
    r.tube('metal',[(W-.20,.03,.12),(W-.05,.80,.045)],.007,STEEL,6); r.tube('cloth2',[(W-.193,.08,.117),(W-.125,.40,.083),(W-.085,.62,.062)],[.012,.036,.014],'3d5a78',10)
    r.tube('wood',[(W-.05,.80,.045),(W-.035,.87,.04),(W-.06,.90,.05),(W-.085,.87,.06)],.009,'6b4a30',7,caps=True)
    for zz,s,t in ((1.45,.10,'9a5a3c'),(1.20,.075,'8a6a58')):
        r.lathe('card',W-GUT-.13,0,zz,[(s*.7,0),(s,s*1.5),(s*1.08,s*1.5),(s*1.08,s*1.75),(s*.92,s*1.75),(s*.85,s*1.5),(.001,s*1.45)],t,18)
        for k in range(16):
            a = k*2.4; l = s*(1.4+.5*(k%3)); o = np.array([W-GUT-.13,s*1.5,zz]); tip = o+[np.cos(a)*l*.7,l,np.sin(a)*l*.7]; r.tube('leaf',[o,(o+tip)/2+[0,l*.2,0],tip],[.004,.010,.002],('5c7a40','4c6a38')[k%2],5)
        r.solid(W-GUT-.13-s,zz-s,W,zz+s)


def bulbs(r):
    out,at = [],[]
    for z in (.62,PARTS[2][0]+REST/2,PARTS[4][0]+REST/2,LONG-.75):
        y = level(z)+2.18; x = W-.11
        r.box('metal',W-.01,y-.02,z,.05,.12,.10,IRON,.004); r.tube('metal',[(W-.03,y+.07,z),(x,y+.07,z)],.012,IRON,7); r.lathe('paint',x,y+.02,z,[(.085,0),(.080,.010),(.030,.045),(.014,.06)],'56655f',18)
        r.lathe('tube0',x,y-.05,z,[(.001,0),(.022,.012),(.028,.034),(.017,.066),(.011,.08)],'ffffff',12)
        for k in range(5): a = k*2*np.pi/5; r.tube('metal',[(x+.045*np.cos(a),y+.02,z+.045*np.sin(a)),(x+.045*np.cos(a),y-.055,z+.045*np.sin(a)),(x,y-.085,z)],.0025,'5a605e',4)
        out.append(dict(kind=1,o=(x-.05,y-.055,z-.05),u=(.1,0,0),v=(0,0,.1),n=(0,-1,0),rgb=np.array((1.,.74,.42))*150.)); at.append([x,y,z])
    return out,at


def build(r,at):
    floors = steps(r); left_wall(r,at); right_wall(r); lights = roof(r); leaves(r)
    with r.old(.95): green(r)
    with r.old(.45): gutter(r); ends(r,at); rail(r); pipes(r); things(r,at)
    more,spots = bulbs(r)
    r.solids = [[*s[:4],-1.,1.] for s in r.solids]
    r.solids.append([W-.36-.16,LONG-1.08,W,LONG-.76,HIGH-.5,HIGH+1.])
    walls = [(-.2,-.2,0,LONG+.2),(W,-.2,W+.2,LONG+.2),(-.2,-.2,W+.2,0),(-.2,LONG,W+.2,LONG+.2)]
    num = lambda rows: [[round(float(v),3) for v in w] for w in rows]
    return lights+more,dict(kind='shop',top=HIGH+ROOM,boxes=[[0,0,W,LONG],[0,999,0,999]],bulbs=num(spots),floors=num(floors),walls=num(walls),switches=[],tube=[1.,1.,1.],safe=[1.,.46,.15],lamps='on',closed=True)


if __name__=='__main__':
    print(PARTS,LONG,HIGH)
