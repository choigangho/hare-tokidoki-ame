"""숨은 길 시험 장면. 땅과 물길 → 길 → 축대 → 집 → 숨은 길 → 덧댄 것 → 나무 순서로 짓는다.

땅의 까닭: 산 위 샘에서 내려온 물이 x 30 언저리에 골을 팠다. 사람들은 물 옆으로 계단을 놓고, 큰물이 난 뒤
물길을 돌로 덮고 그 위에 길을 냈다. 그때 옛 골목 하나가 축대 뒤에 통째로 묻혔다. 숨은 길은 그 물길과 옛 골목이다.

만드는 법(numpy, scipy, shapely 필요):
  mkdir -p /tmp/w && g++ -O3 -march=native -ffast-math -pthread bake.cpp -o /tmp/w/bake
  python3 build.py && python3 pack.py 40 나갈폴더 && cp index.html 나갈폴더/
본편(Godot)과는 이어져 있지 않은 따로 된 시험 장면이다. lane.bin 은 생성물이라 커밋하지 않는다.
"""
import sys, json, numpy as np, shapely
from shapely.geometry import Polygon, Point, LineString, box as rect
from shapely.ops import unary_union
from kit import *
from parts import *

G=Geo(); obst=[]; LAMPS=[]; GATES=[]; MARKS=[]
EPS=1e-6

# ================================================================ 1. 땅과 물길
SY=np.array([-30,-14,-6,0,6,12,18,26,37,45,52,60,80]);SZ=np.array([-11,-6.2,-2.6,0,1.35,3.5,5.75,8.7,12.7,16.4,20.1,21.4,23])
def nat(x,y):
    x=np.asarray(x,float);y=np.asarray(y,float)
    w=1.6*np.sin(x*.11+.6)+.9*np.sin(x*.23)
    z=np.interp(y+w*.55,SY,SZ)
    xs=np.interp(y,[-10,3,12,20,26,34,45,60],[31,30.4,31.6,30.2,32.5,32,35,38])
    z=z-1.05*np.exp(-((x-xs)/5.)**2)*np.clip((y+8)/14,0,1)+.35*np.sin(x*.31+y*.17)*np.clip(y/20,0,1)+.03*np.maximum(0,np.abs(x-27)-20)*np.clip(y/20,.2,1)
    return z

# ================================================================ 2. 길
R=[]   # 앞에 넣은 것이 이긴다
def region(name,poly,z,walk=True,ground=True,ceil=None,walls=True,style='rough',under=False,strip=None,**k):
    f=z if callable(z) else (lambda x,y,z=z:np.full(np.shape(x),float(z)))
    c=ceil if ceil is None or callable(ceil) else (lambda x,y,c=ceil:np.full(np.shape(x),float(c)))
    r=dict(name=name,poly=poly,z=f,walk=walk,ground=ground,ceil=c,walls=walls,style=style,under=under,strip=strip,**k);R.append(r);return r
def lane(name,st,style='rough',mat='lane',smat='step',mesh=True,**k):
    s=Strip(name,st,nat,**{q:v for q,v in k.items() if q in('steps','rise','ceil','channel')})
    s.skirt=k.get('walls') is False
    r=region(name,s.poly,s.z,style=style,strip=s,**{q:v for q,v in k.items() if q not in('steps','rise','ceil','channel')});r['mat']=(mat,smat,mesh);return s

# 갈림길 바닥. 네거리는 없다. 재 본 갈림 25곳이 모두 세 갈래였고, 22곳은 갈래마다 길의 종류가 달랐다.
F1=Polygon([(28.0,17.6),(29.0,16.9),(30.6,17.0),(31.3,18.2),(31.2,19.6),(30.9,20.3),(29.5,20.4),(28.2,19.7),(27.7,18.9)])
F2=Polygon([(29.6,35.2),(31.6,35.1),(32.3,36.4),(32.2,38.4),(30.8,39.0),(29.2,38.5),(28.8,37.0)])
region('F1',F1,5.5,style='diamond');region('F2',F2,12.5,style='rough')
low=lane('아랫길',[(-14,4.6,.75,1.2,1.2),(-4,3.9,.55,1.2,1.2),(5,3.2,.45,1.3,1.3),(13,2.5,.35,1.35,1.3),(21,2.2,.2,1.5,1.3),(29,2.5,.25,1.6,1.4),(36,3.1,.35,1.15,1.3),(43,3.0,.5,1.1,1.2),(52,3.6,.9,1.2,1.2),(64,4.6,1.5,1.2,1.2)],style='course')
# 물길을 덮고 낸 큰 계단. 물이 굽은 대로 굽는다. 집 처마에 눌린 곳은 1.2m, 물이 모이던 곳은 2.3m.
main1=lane('물길계단 아래',[(30.2,3.6,.25,1.15,1.15),(30.5,6.2,.75,.95,.95),(31.3,9.0,1.95,.85,.85),(31.8,11.6,3.3,.8,.8),(31.3,14.0,3.75,1.05,.95),(30.3,17.2,5.5,.95,.95)],style='diamond')
main2=lane('물길계단 위',[(30.2,20.36,5.5,.78,.72),(30.3,22.4,6.85,.72,.68),(31.6,25.0,8.0,.64,.6),(32.9,27.8,9.25,.62,.58),(33.2,30.0,9.6,.9,1.0),(32.3,32.8,11.2,.8,.75),(30.9,35.5,12.5,.95,.9)],style='rough')
west=lane('산허리길',[(28.2,18.7,5.5,.9,.8),(24.5,18.2,5.72,.8,.75),(20,17.7,5.85,.85,.85),(15.5,17.8,6.05,.95,.8),(11,18.7,6.45,.75,.75),(7.2,20.9,7.35,.7,.7),(5.2,24.6,8.65,.75,.7),(5.5,28.6,10.0,.7,.75),(8.6,32.7,11.75,.85,.75),(13.2,35.9,12.45,.95,.9),(19,37.1,12.75,1.1,1.0),(24.5,37.4,12.7,1.05,1.0),(29.4,37.2,12.5,.95,1.0)],style='diamond')
east=lane('위뜰길',[(31.9,37.2,12.5,.7,.75),(34.8,38.2,13.1,.65,.65),(38.0,37.7,13.75,.65,.7),(41.0,38.8,14.7,.75,.75),(42.0,42.2,16.6,.7,.7),(40.6,46.0,18.5,.65,.65),(38.6,48.8,19.85,.7,.7)],style='rough')
top=region('전망터',Polygon([(39.9,49.2),(38.9,51.6),(36.8,52.6),(34.6,51.9),(33.9,50.2),(35.4,48.6),(37.8,48.2)]),19.9,style='rough')
# 사람들이 밟아서 난 길. 나무뿌리가 단이 되었다.
trod=lane('밟은길',[(13.2,36.7,12.5,.55,.5),(12.3,39.4,14.0,.42,.42),(13.6,42.8,15.6,.4,.42),(17.4,45.9,17.3,.45,.4),(22.8,47.9,18.5,.42,.42),(29,49.6,19.4,.4,.45),(34.6,50.4,19.9,.5,.5)],style='rough',mat='earth',smat='earth',rise=.21,walls=False)

# ================================================================ 3. 집터와 마당 (축대는 여기서 저절로 생긴다)
gap=region('석축틈',Polygon([(13.6,15.45),(22.4,15.45),(24.6,15.35),(26.7,14.75),(26.9,15.75),(24.8,16.32),(22.4,16.5),(13.6,16.6)]),lambda x,y:np.interp(x,[13,22,24,27],[3.25,3.25,3.05,2.7]),style='diamond')
padA=region('뒤집힌집 터',rect(13.9,8.7,22.1,15.5),3.2,walk=False,style='rough')
yardA=region('아래 앞뜰',Polygon([(12.6,4.1),(22.6,3.9),(22.8,8.75),(12.6,8.75)]),.55,style='rough',walk=False)
COURT=Polygon([(34.5,7.0),(35.9,5.75),(40.2,5.6),(41.5,6.6),(41.9,9.0),(40.4,11.3),(37.4,12.3),(34.9,11.7),(34.1,9.6)])
court=region('빨래터',COURT,-.62,style='rough')
gateS=lane('빨래터 계단',[(41.0,6.4,-.62,.5,.5),(41.6,5.2,-.05,.5,.5),(41.9,4.0,.47,.5,.5)],style='course',steps='all')
padB=region('위길집 터',rect(21.3,30.3,27.7,35.75),6.35,walk=False,walls=False)
PIT=Polygon([(14.1,28.5),(14.3,30.0),(13.5,31.6),(12.0,32.3),(10.2,31.9),(9.1,30.6),(8.9,28.9),(9.7,27.2),(11.3,26.5),(12.9,26.9)])
pit=region('꺼진 자리',PIT,lambda x,y:6.75+.10*np.sin(x*2.1)+.10*np.cos(y*1.7),style='rough')
YARD=Polygon([(13.0,26.2),(17,25.9),(21.4,26.2),(27.9,26.7),(27.9,30.2),(21.3,30.2),(21.3,35.8),(13.6,34.7),(10.6,33.2),(9.9,32.4),(11.5,29.0)])
yard=region('빈집 마당',YARD,lambda x,y:11.2+.05*np.sin(x*1.3+y),style='rough')
wellyard=region('우물 앞뜰',Polygon([(25.0,19.0),(28.2,19.3),(28.9,20.4),(28.7,22.9),(26.8,23.6),(25.0,23.2)]),5.62,style='rough')
pads=[('F',(23.4,4.4,28.9,9.7),.6),('G',(3.6,5.0,11.6,11.4),1.0),('C',(34.0,13.6,41.0,19.8),5.0),('D',(17.6,19.4,24.9,25.3),6.2),('E',(35.4,24.8,42.3,31.3),9.7),
      ('I',(16.8,39.6,24.2,45.4),14.5),('L',(31.4,41.2,38.8,46.0),15.6),('M',(43.6,6.0,51,12.2),2.2),('N',(-6.5,7.0,1.8,13.2),2.0),('O',(-4,17,3.6,23.6),6.6),('P',(44.8,17.0,52,24),7.4),('Q',(45.6,31,53,37.5),12.6),('S',(-3.5,29.5,2.6,36),11.0)]
for n,b,z in pads: region('터'+n,rect(*b),z,walk=False,style=['course','diamond','rough'][int(hsh(b[0],b[1])*3)])
entE=lane('E 어귀',[(33.9,29.6,9.65,.5,.5),(35.8,29.4,9.75,.5,.5)],steps='none')
entD=None

# ================================================================ 4. 숨은 길
V=(1.52,.28)
arch=lane('굴 어귀',[(26.5,15.25,2.72,.5,.5),(27.6,15.0,2.6,.5,.5),(28.8,14.75,2.2,.55,.5),(30.0,14.7,1.75,.6,.6)],under=True,ground=False,ceil=[(1.12,.33),(1.2,.35),(1.45,.4),(1.5,.4)],steps='all')
J=region('물 갈림',Polygon([(29.7,13.9),(30.6,13.3),(31.9,13.6),(32.1,14.7),(31.6,15.8),(30.5,16.2),(29.6,15.7)]),1.72,ground=False,under=True,ceil=3.62)
down=lane('아래 물길',[(31.6,14.1,1.72,.75,.6),(32.8,12.9,1.25,.72,.6),(34.0,11.7,.55,.72,.6),(35.4,10.7,-.62,.8,.65)],under=True,ground=False,ceil=[(1.5,.4),(1.45,.4),(1.35,.4),(1.65,.45)],channel=.42,steps='all')
up=lane('윗 물길',[(30.7,15.9,1.72,.62,.68),(30.6,17.8,2.05,.58,.62),(29.7,19.5,2.55,.55,.6),(28.0,20.9,2.95,.55,.6)],under=True,ground=False,ceil=[(1.45,.35),(1.4,.35),(1.4,.35),(1.6,.35)],channel=.40,steps='all')
R.insert(next(i for i,r in enumerate(R) if r['name']=='빨래터'),R.pop(next(i for i,r in enumerate(R) if r['name']=='아래 물길')))   # 끝 단은 빨래터 바닥 위에 놓인다
wa=np.linspace(0,2*np.pi,15)[:-1];WX,WY=26.85,21.45
WELL=region('우물 바닥',Polygon([(WX+np.cos(a)*(1.55+.12*np.sin(3*a)),WY+np.sin(a)*(1.45+.1*np.cos(2*a))) for a in wa]),2.95,ground=False,under=True,ceil=lambda x,y:5.35-.0*x-np.clip(np.hypot(x-WX,y-WY)-.55,0,1)*1.05)
up2=lane('물길 끝',[(26.6,22.5,2.95,.5,.5),(26.0,24.2,3.75,.42,.45),(26.3,25.9,4.9,.42,.42),(26.0,27.7,6.1,.6,.6)],under=True,ground=False,ceil=[(1.5,.35),(1.35,.3),(1.3,.3),(1.7,.35)],channel=.32,steps='all')
OLD=Polygon([(27.3,27.2),(27.5,30.34),(21.4,30.34),(21.4,30.9),(20.9,31.0),(20.9,31.35),(19.3,31.45),(19.2,30.6),(17.4,30.1),(15.6,30.2),(13.7,30.1),(13.9,28.3),(15.4,27.5),(18.2,27.35),(21,27.6),(24,27.2)])
def oldz(x,y): return np.interp(x,[13.9,15.2,15.25,18.5,18.55,27],[6.75,6.72,6.60,6.52,6.38,6.1])
old=region('묻힌 골목',OLD,oldz,ground=False,under=True,ceil=lambda x,y:10.35-.35*np.sin(x*.9)**2*.6-np.clip(28.2-y,0,1)*.7)
# 위 갈림길에 있는 여덟 단을 좌우로 뒤집은 것. 흙으로 메운 천장 속으로 들어가 버린다.
ghost=lane('막힌 계단',[(20.1,31.2,6.42,.72,.78),(20.0,33.5,7.77,.68,.72)],ground=False,under=True,ceil=[(2.9,.1),(.55,.05)],steps='all')
ramp=lane('뿌리길',[(13.0,29.6,6.75,.5,.5),(12.7,30.8,7.35,.5,.48),(11.5,31.4,8.05,.5,.48),(10.2,30.7,8.75,.48,.46),(9.65,29.2,9.4,.48,.48),(10.2,27.8,10.0,.48,.48),(11.6,27.1,10.6,.5,.48),(13.3,27.3,11.2,.55,.55)],ground=False,mat='earth',smat='earth',rise=.2,walls=False,mesh=True)
# 판자문은 길 가장자리 금 위에 서고, 마당에서는 담을 끼고 단을 올라 문 앞에 선다
GQ,GP=[west.edge('R',*[float(np.interp(i,west.idx,west.t))]*2)[0][0] for i in (8.20,8.37)];GM=(GP+GQ)/2;GT=(GP-GQ)/np.hypot(*(GP-GQ));GN=np.array([GT[1],-GT[0]])
GZ=float(west.z(*[np.array([v]) for v in GM-GN*.1])[0])
gp=lambda a,b:tuple(GM+GT*a+GN*b)
region('판자문 앞',Polygon([gp(-.6,-.12),gp(.55,-.12),gp(.55,1.02),gp(-.6,1.02)]),GZ-.02,style='rough')
doorstep=lane('판자문 단',[(*gp(1.95,.56),11.2,.46,.44),(*gp(.5,.56),GZ-.02,.46,.44)],steps='all',style='rough')
for _ in range(2): R.insert(next(i for i,r in enumerate(R) if r['name']=='빈집 마당'),R.pop())   # 마당보다 먼저 자리를 잡는다

# 집 안
A=(14.6,9.1,21.4,15.3);B=(21.5,30.42,27.5,35.7)
A1Z,A0Z=6.08,3.27
region('다리',Polygon([(17.05,15.25),(18.55,15.25),(18.55,17.15),(17.05,17.15)]),5.98,ground=False,walls=False)
stA=lane('뒤집힌집 계단',[(20.75,13.9,A1Z,.5,.5),(20.75,10.35,A0Z,.5,.5)],ground=False,walls=False,mat='woodlight',smat='woodlight',steps='all',rise=.175)
region('A1',rect(A[0],A[1],A[2],A[3]).difference(rect(20.2,10.2,21.4,13.9)),A1Z,ground=False,walls=False,ceil=A1Z+2.55)
region('A0',rect(A[0],A[1],A[2],A[3]).difference(rect(20.2,10.35,21.4,13.9)),A0Z,ground=False,walls=False,ceil=A1Z-.25)
region('A뒷문',Polygon([(15.3,15.1),(16.25,15.1),(16.25,15.6),(15.3,15.6)]),A0Z,ground=False,walls=False)
B0,B1,B2=6.42,9.7,12.95
stB1=lane('위길집 아래계단',[(22.1,31.3,B0,.45,.45),(22.1,34.45,B1,.45,.45)],ground=False,walls=False,mat='woodlight',smat='woodlight',steps='all',rise=.175)
stB2=lane('위길집 위계단',[(26.95,34.9,B1,.42,.45),(26.95,31.2,B2,.42,.45)],ground=False,walls=False,mat='woodlight',smat='woodlight',steps='all',rise=.175)
bx=rect(*B)
region('B2',bx.difference(rect(26.4,31.2,27.5,34.9)),B2,ground=False,walls=False,ceil=B2+2.5)
region('B1',bx.difference(rect(21.5,31.3,22.65,34.45)).difference(rect(26.4,31.2,27.5,34.9)),B1,ground=False,walls=False,ceil=B2-.25)
region('B0',bx.difference(rect(21.5,31.3,22.65,34.45)),B0,ground=False,walls=False,ceil=B1-.25)
region('B문턱',Polygon([(23.9,35.6),(25.3,35.6),(25.3,36.9),(23.9,36.9)]),12.8,ground=False,walls=False)
region('B아래문턱',Polygon([(23.3,30.2),(25.1,30.2),(25.1,30.6),(23.3,30.6)]),B0,ground=False,walls=False,ceil=8.6)

# 집터는 길을 비켜 앉는다
NOCUT={'padB'}
taken=None
for r in R:
    if not r['ground']: continue
    if taken is not None and r['strip'] is None: 
        p=r['poly'].difference(taken.buffer(.001))
        r['poly']=max(p.geoms,key=lambda g:g.area) if hasattr(p,'geoms') else p
    taken=r['poly'] if taken is None else unary_union([taken,r['poly']])
    shapely.prepare(r['poly'])
for r in R: shapely.prepare(r['poly'])

def over(x,y,z):
    """굴 위의 흙은 천장보다 두껍게 덮는다."""
    z=np.array(z,float)
    for r in R:
        if not r['under']: continue
        m=shapely.contains_xy(r['cover'],x,y)
        if m.any(): z[m]=np.maximum(z[m],(r['ceil'](x[m],y[m]) if r['ceil'] else r['strip'].top(x[m],y[m]))+.36-.95*np.maximum(0,shapely.distance(r['poly'],shapely.points(x[m],y[m]))-.35))
    return z

def H(x,y,with_id=False):
    sh=np.shape(x);x=np.atleast_1d(np.asarray(x,float));y=np.atleast_1d(np.asarray(y,float));z=nat(x,y);i=np.full(x.shape,-1)
    for k in range(len(R)-1,-1,-1):
        r=R[k]
        if not r['ground']: continue
        m=shapely.contains_xy(r['poly'],x,y)
        if m.any(): z=np.where(m,0,z);z[m]=r['z'](x[m],y[m]);i[m]=k
    m=i==-1
    if m.any(): z[m]=over(x[m],y[m],z[m])
    z=z.reshape(sh);i=i.reshape(sh)
    return (z,i) if with_id else z
for r in R:
    if r['under']: r['cover']=r['poly'].buffer(1.9);shapely.prepare(r['cover'])
COVER=unary_union([r['poly'].buffer(.8) for r in R if r['under'] and r['name'] not in('묻힌 골목','막힌 계단')]).difference(unary_union([r['poly'] for r in R if r['ground']]))

# 빛구멍: 길 위에서는 쇠살 덮개, 밑에서는 빛줄기
GRATES=[(30.75,14.75,.42,5.5),(29.35,18.35,.40,5.6),(19.0,28.5,.42,11.4)]
for x,y,r,_ in GRATES: G.hole(x,y,r,-5,30)
G.hole(WX,WY,.50,4.4,4.9)

# ================================================================ 바닥 모형
def ground():
    S=.25;xs=np.arange(-14,64+S,S);ys=np.arange(-20,72+S,S);X,Y=np.meshgrid(xs,ys);Z=H(X,Y).astype(float)
    # 낭떠러지에서는 낮은 쪽을 넓혀, 흙의 비스듬한 면이 담 뒤로 숨게 한다
    from scipy.ndimage import minimum_filter,maximum_filter
    lo=minimum_filter(Z,3);hi=maximum_filter(Z,3);E=np.where(hi-lo>.42,lo,Z)
    _,I=H(X,Y,True);lane_=np.isin(I,[k for k,r in enumerate(R) if r['strip'] is not None or r['name'] in('F1','F2')])
    E=E-.07*lane_-.02
    ny,nx=X.shape;P=np.column_stack([X.ravel(),Y.ravel(),E.ravel()]);i=(np.arange(ny-1)[:,None]*nx+np.arange(nx-1)).ravel()
    T=np.concatenate([np.stack([i,i+1,i+nx+1],1),np.stack([i,i+nx+1,i+nx],1)]);c=P[T].mean(1);zmin=P[T][:,:,2].min(1);zmax=P[T][:,:,2].max(1)
    k=G.cut(c)&(np.hypot(c[:,0]-WX,c[:,1]-WY)>.60)
    for r in R:
        if not r['under']: continue
        q=r['poly'].buffer(.18);m=shapely.contains_xy(q,c[:,0],c[:,1])
        if m.any():
            f=r['z'](c[m,0],c[m,1]);t=r['ceil'](c[m,0],c[m,1]) if r['ceil'] else r['strip'].top(c[m,0],c[m,1]);w=np.where(m)[0]
            k[w[(zmin[m]<t+.1)&(zmax[m]>f+.1)]]=False
    # 굴 위의 흙은 칸이 아니라 금을 따라 정확히 덮는다
    k&=~shapely.contains_xy(COVER.buffer(-.3),c[:,0],c[:,1])
    for q in COVER.geoms if hasattr(COVER,'geoms') else [COVER]: G.poly(q.difference(Point(WX,WY).buffer(.6)),lambda x,y:over(x,y,nat(x,y))-.03,'earth',cell=.3)
    # 길 밑에 완전히 가린 흙은 뺀다
    cov=lane_[:-1,:-1]&lane_[1:,:-1]&lane_[:-1,1:]&lane_[1:,1:];cov=np.concatenate([cov.ravel()]*2);k&=~cov
    m=shapely.contains_xy(rect(21.45,30.4,27.55,35.7),c[:,0],c[:,1]);k&=~m
    gx,gy=np.gradient(E,S)[::-1] if False else (np.gradient(E,S,axis=1),np.gradient(E,S,axis=0));N=np.column_stack([-gx.ravel(),-gy.ravel(),np.ones(nx*ny)]);N/=np.linalg.norm(N,axis=1)[:,None]
    T=T[k];u,inv=np.unique(T,return_inverse=True);G.add(P[u],N[u],inv.reshape(-1,3),'earth',.92+.16*np.array([hsh(round(a,1),round(b,1)) for a,b in P[u][:,:2]]))
    # 먼 땅
    S2=4.;f=lambda x,y:np.where(y<-20,np.interp(y,[-60,-46,-20],[-16,-13.2,-8.2]),nat(np.clip(x,-14,64),y)+np.maximum(0,np.abs(x-25)-39)*.05)
    for x in np.arange(-70,120,S2):
        for y in np.arange(-48,110,S2):
            if -14<=x<62 and -20<=y<72: continue
            q=[(x,y),(x+S2,y),(x+S2,y+S2),(x,y+S2)];G.quad(*[(a,b,float(f(np.array(a),np.array(b)))-.05) for a,b in q],'earth',(0,0,1),9)

def portal(s,t,g,side=.32,up=.45):
    """굴 입구를 두르는 돌테. 굴과 방이 만나는 틈을 막는다. g 는 보이는 쪽(길 방향이면 1)."""
    u=np.linspace(0,1,7);w=float(np.hypot(*(s.pt(t,0)-s.pt(t,1))));zf=float(s.height(t)[0]);zt=s.topt(np.full(7,t),u)-.02
    I=[(0,zf-.3),(0,(zf+zt[0])/2),*zip(u,zt),(1,(zf+zt[0])/2),(1,zf-.3)];e=side/w;hi=zt.max()+up
    O=[(-e,zf-.3),(-e,(zf+zt[0])/2),*[(-e+(1+2*e)*v,hi) for v in u],(1+e,(zf+zt[0])/2),(1+e,zf-.3)]
    d=(s.pt(min(t+.1,s.t[-1]),.5)-s.pt(max(t-.1,0),.5))*g;P=lambda q:(*(s.pt(t,0)*(1-q[0])+s.pt(t,1)*q[0]),q[1])
    for k in range(len(I)-1): G.quad(P(I[k]),P(I[k+1]),P(O[k+1]),P(O[k]),'stone',(*d,0),.4,.85+.3*hsh(k,t,s.C[0,0]))

def backing(r):
    """굴 바닥과 옆벽 뒤를 한 겹 더 막아 바깥빛이 새지 않게 한다."""
    s=r['strip']
    if s is None:
        q=r['poly'].buffer(.16);G.poly(q,lambda x,y:r['z'](x,y)-.12,'joint',cell=.8);return
    n=max(2,int(s.t[-1]/.3));t=np.linspace(.0,s.t[-1],n+1);w=float(np.mean(s.C[:,3]+s.C[:,4]));e=.09/w
    for a,b in zip(t,t[1:]):
        z=float(min(s.height(a)[0],s.height(b)[0]))-.26
        G.quad((*s.pt(a,-.2/w),z),(*s.pt(b,-.2/w),z),(*s.pt(b,1+.2/w),z),(*s.pt(a,1+.2/w),z),'joint',(0,0,1),.8)
        for u,v in ((-e,0.),(1+e,1.)):
            d=(*(s.pt(a,.5)-s.pt(a,v)),0);G.quad((*s.pt(a,u),z),(*s.pt(b,u),z),(*s.pt(b,u),float(s.topt(b,v))+.1),(*s.pt(a,u),float(s.topt(a,v))+.1),'stone',d,.6,.7)

def floors():
    for r in R:
        if r['under']: backing(r)
    for s,t,g in ((arch,.75,-1),(arch,-.1,1),(down,.1,-1),(down,-.12,1),(up,.1,-1),(up,-.1,1),(up2,.1,-1),(up2,-.1,1)): portal(s,t if t>0 else s.t[-1]+t,g)
    for r in R:
        s=r['strip']
        if s is not None:
            mt,sm,ok=r['mat']
            if ok: s.mesh(G,mt,sm)
            if s.ceil: s.roof(G)
        elif r['name'] in('F1','F2'): G.poly(r['poly'],r['z'],'lane',cell=.36,tint=1.03)
        elif r['name']=='전망터': G.poly(r['poly'],lambda x,y:r['z'](x,y)+.01,'lane',cell=.45,tint=.95)
        elif r['name'] in('빨래터','석축틈'): G.poly(r['poly'],lambda x,y,r=r:r['z'](x,y)+.012,'step',cell=.4,tint=.9)
        elif r['under']:
            G.poly(r['poly'],r['z'],'step' if r['name']!='묻힌 골목' else 'lane',cell=.36,tint=.95)
            if r['name']=='우물 바닥':
                h=G.holes;G.holes=[];G.poly(r['poly'].difference(Point(WX,WY).buffer(.5)),r['ceil'],'stone',up=False,cell=.3);G.holes=h;continue
            G.poly(r['poly'],r['ceil'],'stone' if r['name']!='묻힌 골목' else 'earth',up=False,cell=.24 if r['name']!='묻힌 골목' else .4)
        elif r['name'] in('A1','B2','B1'): G.poly(r['poly'],r['z'],'tatami' if r['name']!='B1' else 'woodlight',cell=.45);G.poly(r['poly'],lambda x,y,r=r:r['z'](x,y)-.22,'wood',up=False,cell=.6)
        elif r['name'] in('A0','B0'): G.poly(rect(*(A if r['name']=='A0' else B)),r['z'],'woodlight' if r['name']=='A0' else 'step',cell=.45)
    for b,z in ((A,A1Z+2.55),(B,B2+2.5)): G.poly(rect(*b),z,'woodlight',up=False,cell=.6)

# ================================================================ 축대: 높이가 다른 두 땅이 만나는 금마다 선다
WALLS=[];done_p=[];done_z=[]
OPEN=[]  # (다각형, 뜻) 담을 비우는 자리
def under_at(x,y,z):
    """이 자리 밑으로 이어지는 굴이 있으면 (바닥, 천장)"""
    for r in R:
        if r['under'] and r['poly'].distance(Point(x,y))<.03:
            f=float(r['z'](np.array([x]),np.array([y]))[0])
            if abs(f-z)<.75: return f,float((r['ceil'](np.array([x]),np.array([y])) if r['ceil'] else r['strip'].top(np.array([x]),np.array([y])))[0]),r
    return None
def walls():
    global done_p
    for r in R:
        if not r['walls'] or not(r['ground'] or r['under']): continue
        for ring in [r['poly'].exterior,*r['poly'].interiors]:
            L=ring.length;n=max(8,int(L/.3));s=np.arange(n)*L/n;P=np.array([ring.interpolate(v).coords[0] for v in s]);d=np.roll(P,-1,0)-np.roll(P,1,0);d/=np.hypot(d[:,0],d[:,1])[:,None]+1e-9
            nr=np.column_stack([d[:,1],-d[:,0]])
            if not ring.is_ccw: nr=-nr            # 바깥쪽
            I=P-nr*.14;O=P+nr*.20;rec=[]
            zi=r['z'](I[:,0],I[:,1])
            if r['ground']: zo=np.maximum(H(P[:,0]+nr[:,0]*.20,P[:,1]+nr[:,1]*.20),-99)
            for k in range(n):
                p=P[k];e=None
                if any(q.contains(Point(p)) for q in OPEN): rec.append(None);continue
                if r['under']:
                    c=float((r['ceil'](I[k:k+1,0],I[k:k+1,1]) if r['ceil'] else r['strip'].top(P[k:k+1,0],P[k:k+1,1]))[0]);lo,hi,w=zi[k],c+.05,1
                else:
                    a,b=zi[k],zo[k]
                    if b-a>.26: lo,hi,w=a,b,1
                    elif a-b>.26: lo,hi,w=b,a,-1
                    else: rec.append(None);continue
                bot=lo
                u=None
                if w==1 or r['ground']:
                    q=O[k] if w==1 else I[k]
                    for rr in R:
                        if rr is r or not (rr['under'] or (r['under'] and rr['ground'] and rr['walk'] and rr['name'] in('석축틈','빨래터','꺼진 자리'))): continue
                        if not rr['poly'].contains(Point(q)): continue
                        f=float(rr['z'](q[None,0],q[None,1])[0])
                        if abs(f-lo)>.8: continue
                        c=99. if not rr['under'] else float((rr['ceil'](q[None,0],q[None,1]) if rr['ceil'] else rr['strip'].top(q[None,0],q[None,1]))[0]);u=c if u is None else max(u,c)
                if u is not None:
                    if u>=hi-.12: rec.append(None);continue
                    bot=u
                rec.append((p,nr[k]*(-1 if w==1 else 1),bot,hi,lo,w,u is not None))
            # 이미 세운 담과 겹치면 뺀다
            if len(done_p):
                T_=cKDTree(np.array(done_p));Zd=np.array(done_z)
                for k,v in enumerate(rec):
                    if v is None: continue
                    for m in T_.query_ball_point(v[0],.24):
                        if Zd[m][0]<=v[2]+.35 and Zd[m][1]>=v[3]-.35 and Zd[m][2]*v[1][0]+Zd[m][3]*v[1][1]>.5: rec[k]=None;break
            new=[(v[0],(v[2],v[3],*v[1])) for v in rec if v is not None]
            # 이어진 토막으로
            st=next((k for k in range(n) if rec[k] is None),None);order=list(range(n)) if st is None else [(st+j)%n for j in range(n)]
            run=[]
            def flush(closed=False):
                if len(run)>=3 or (len(run)==2):
                    WALLS.append(dict(r=r,run=list(run),closed=closed))
                run.clear()
            for k in order:
                v=rec[k]
                if v is None or (run and (v[5]!=run[-1][5] or abs(v[3]-run[-1][3])>1.3)): flush()
                if v is not None: run.append(v)
            if st is None and run: run.append(run[0])
            flush(st is None)
            for p,z in new: done_p.append(p);done_z.append(z)
    for i,w in enumerate(WALLS):
        a=w['run'];pts=np.array([v[0] for v in a]);nr=np.array([v[1] for v in a]);zb=np.array([v[2] for v in a]);zt=np.array([v[3] for v in a]);r=w['r']
        if len(a)>4: # 담 윗선은 땅을 그대로 따르지 않고 고르게 다듬는다
            from scipy.ndimage import maximum_filter1d,uniform_filter1d
            if not r['under']: zt=np.maximum(uniform_filter1d(maximum_filter1d(zt,5),7),zt-.02)
            nr=np.column_stack([uniform_filter1d(nr[:,j],3) for j in (0,1)]);nr/=np.hypot(nr[:,0],nr[:,1])[:,None]+1e-9
        h=(zt-zb).max();inside=r['under'];low=a[0][5]==1
        # 담의 종류는 까닭이 있다: 높은 담은 맞물린 돌, 낮은 담은 막돌, 새로 낸 자리는 줄 맞춘 돌, 아주 낮은 턱은 시멘트
        style=r['style'] if h>1.0 else ('concrete' if h<.45 and not inside else 'rough')
        if inside: style='rough' if r['name']!='묻힌 골목' else ('course' if i%2 else 'rough')
        cap=0 if inside or r['name'] in('꺼진 자리',) else .10
        wall(G,pts,zb,zt+(.02 if cap else 0),nr,style,0. if inside else .10 if h>1.2 else .04,seed=i+3)
        w['h']=h;w['pts']=pts;w['nr']=nr;w['zt']=zt;w['zb']=zb
        if cap and h>.3:
            bt=.10 if h>1.2 else .04;o=pts-nr*(bt*(zt-zb)[:,None]+.17)
            if h>1. and style!='concrete':   # 갓돌은 한 장씩
                s=np.concatenate([[0],np.cumsum(np.hypot(*np.diff(o,axis=0).T))]);x=0;k=0
                while x<s[-1]-.05:
                    l=min(s[-1]-x,.6+.5*hsh(i,k));P=[np.array([np.interp(v,s,o[:,j]) for j in(0,1)]) for v in (x+.008,x+l-.008)];zz=[np.interp(v,s,zt) for v in (x,x+l)]
                    G.obox(P[0],P[1],.46,(zz[0]-.16,zz[1]-.16),(zz[0]+.08+.015*hsh(k,i),zz[1]+.08+.015*hsh(k,i)),'cap',.6,.92+.14*hsh(i,k,2));x+=l;k+=1
            else: ribbon(G,o,zt-.1,.40,.17,'concrete')

exec(open(__file__.replace('build.py','dress.py'),encoding='utf8').read())

SPOTS=[('아랫길에서 시작',(29.7,2.0,.25),(.06,1,.15)),('첫 갈림길',(29.6,18.2,5.5),(-1,.15,0)),('뒤집힌 집 앞 다리',(17.8,17.4,5.9),(0,-1,-.1)),('집 아래층',(18.6,12.2,3.3),(-.8,.75,-.05)),
 ('석축 틈',(16.4,16.05,3.25),(1,-.02,.0)),('덮인 물길',(26.1,23.9,3.6),(.05,1,.13)),('우물 밑',(27.7,20.7,2.95),(-.8,.7,.1)),('빨래터',(35.4,9.2,-.6),(1,-.2,.1)),
 ('묻힌 골목',(25.8,28.6,6.15),(-1,.12,.03)),('꺼진 자리',(13.3,28.2,6.75),(-.12,1,.33)),('빈집 마당',(14.6,27.4,11.2),(.8,.35,0)),('위길집',(21.6,37.4,12.7),(.8,-.5,.04)),('전망터',(36.4,49.9,19.9),(-.25,-1,-.2))]
if __name__=='__main__':
    import time;t=time.time()
    ground();print('땅',G.n,round(time.time()-t));floors();print('바닥',G.n,round(time.time()-t));walls();print('담',len(WALLS),G.n,round(time.time()-t))
    closed_houses();house_A();house_B();fences();under_things();tunnel_lamps();plants();sea();print('집과 나무',G.n,round(time.time()-t))
    W=walkmap();print('걷기',round(time.time()-t))
    al=flood(W,SPOTS[0][1]);sh=flood(W,SPOTS[0][1],(1,2,3))
    for n,p,_ in SPOTS:
        c=int((p[1]-W['y0'])/W['S'])*W['nx']+int((p[0]-W['x0'])/W['S']);L=W['cells'][c];k=[i for i,q in enumerate(L) if abs(q[0]-p[2])<.5]
        print(n,[[round(float(v),2) for v in q[:2]] for q in L],'문 열림' if k and (c,k[0]) in al else '못 감','문 닫힘에도' if k and (c,k[0]) in sh else '-',al.get((c,k[0]),0)/10 if k else '')
    import pickle;pickle.dump((G.done(),[dict(g,geo=g['geo'].done()) for g in GATES],LAMPS,W,SPOTS,MATS,al),open('/tmp/w/scene.pkl','wb'))
    print('끝',round(time.time()-t))
