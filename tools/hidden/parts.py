"""집, 나무, 난간처럼 되풀이해 쓰는 것. 모양은 자리마다 다르게 부르는 쪽에서 정한다."""
import numpy as np
from kit import hsh, ribbon
from shapely.geometry import Polygon, LineString

def panel(G,p,q,z0,z1,out,ops,mat,thick=.12,inner=None,obst=None,sub=.55,lap=True):
    """구멍 난 벽 한 장. ops: (왼쪽, 오른쪽, 아래, 위, 종류). out 은 바깥쪽. inner 가 있으면 안쪽 면도 만든다."""
    p=np.asarray(p,float);q=np.asarray(q,float);L=np.hypot(*(q-p));d=(q-p)/L;o=np.array([-d[1],d[0]])
    if o@np.asarray(out,float)<0:o=-o
    X=sorted({0,L,*[a for a,*_ in ops],*[b for _,b,*_ in ops]});Z=sorted({z0,z1,*[c[2] for c in ops],*[c[3] for c in ops]})
    P=lambda s,z,e:(p[0]+d[0]*s-o[0]*e,p[1]+d[1]*s-o[1]*e,z)
    for i in range(len(X)-1):
        for j in range(len(Z)-1):
            a,b,c,e=X[i],X[i+1],Z[j],Z[j+1];m,n=(a+b)/2,(c+e)/2
            if any(k[0]<m<k[1] and k[2]<n<k[3] for k in ops): continue
            if lap and mat in('wood','woodlight'):   # 널을 겹쳐 댄 벽
                r0=int(np.floor((c-z0)/.215+1e-6));r1=int(np.ceil((e-z0)/.215-1e-6))
                for r in range(r0,r1):
                    u,v=max(c,z0+r*.215),min(e,z0+(r+1)*.215);f=lambda z:-.022*(1-(z-z0-r*.215)/.215)
                    G.quad(P(a,u,f(u)),P(b,u,f(u)),P(b,v,f(v)),P(a,v,f(v)),mat,(*o,0),1.1,.94+.12*hsh(r,p[0]));G.quad(P(a,u,f(u)),P(b,u,f(u)),P(b,u,.0),P(a,u,.0),mat,(0,0,-1),1.1,.8)
            else: G.quad(P(a,c,0),P(b,c,0),P(b,e,0),P(a,e,0),mat,(*o,0),sub)
            if inner: G.quad(P(a,c,thick),P(b,c,thick),P(b,e,thick),P(a,e,thick),inner,(*-o,0),sub)
    for a,b,c,e,k in ops:
        t=thick
        for u,v,w in (((a,c),(a,e),d),((b,c),(b,e),-d)): G.quad(P(u[0],u[1],0),P(v[0],v[1],0),P(v[0],v[1],t),P(u[0],u[1],t),'wood',(*w,0),.6)
        G.quad(P(a,e,0),P(b,e,0),P(b,e,t),P(a,e,t),'wood',(0,0,-1),.6);G.quad(P(a,c,0),P(b,c,0),P(b,c,t),P(a,c,t),'wood',(0,0,1),.6)
        filling(G,P,a,b,c,e,k,o,d,t)
    if obst is not None:
        s=0
        for a,b,c,e,k in sorted(x for x in ops if x[4] in ('door','hole')): 
            if a>s: obst.append((LineString([P(s,0,.06)[:2],P(a,0,.06)[:2]]).buffer(.07,cap_style='flat'),z0,z1))
            s=b
        obst.append((LineString([P(s,0,.06)[:2],P(L,0,.06)[:2]]).buffer(.07,cap_style='flat'),z0,z1))

def filling(G,P,a,b,c,e,k,o,d,t):
    if k in('door','hole'): return
    bar=lambda u0,v0,u1,v1,w,dep,m='wood':G.obox(P(u0,0,dep)[:2],P(u1,0,dep)[:2],.03,v0,v1,m,2.) if u0!=u1 else None
    # 틀
    f=.05
    for v in (c,e-f): G.obox(P(a,0,.03)[:2],P(b,0,.03)[:2],.07,v,v+f,'woodlight',.8)
    n=max(1,int(round((b-a)/.85))) if k!='s' else 1
    for i in range(n+1):
        x=a+(b-a-f)*i/n;G.obox(P(x,0,.03)[:2],P(x+f,0,.03)[:2],.07,c,e,'woodlight',.8)
    if k=='gate': return
    if k!='open':
        G.quad(P(a,c,t*.8),P(b,c,t*.8),P(b,e,t*.8),P(a,e,t*.8),'glass' if k!='shut' else 'wood',(*o,0),.7)
        if k in('w','b'): G.obox(P(a,0,.05)[:2],P(b,0,.05)[:2],.03,(c+e)/2,(c+e)/2+.03,'woodlight',.8)
    if k in('l','D','open'):   # 살창, 닫힌 미닫이, 안이 보이는 살창
        m=int((b-a)/(.11 if k!='open' else .16))
        for i in range(1,m):
            x=a+(b-a)*i/m;G.obox(P(x-.012,0,.045)[:2],P(x+.012,0,.045)[:2],.025,c,e,'wood',3.,skip='tb')
        if k=='D': G.obox(P(a,0,.04)[:2],P(b,0,.04)[:2],.04,c,c+.55,'wood',.8)

def bays(spec,L,z,h=2.6):
    """'w.D.l' 같은 글자열을 벽 칸으로. w 창, l 살창, D 미닫이, b 큰 창, s 작은 창, S 덧문 닫힘"""
    n=len(spec);w=L/n;o=[]
    for i,k in enumerate(spec):
        c=(i+.5)*w
        if k=='w': o.append((c-min(.82,w*.42),c+min(.82,w*.42),z+.85,z+2.0,'w'))
        if k=='l': o.append((c-min(.8,w*.42),c+min(.8,w*.42),z+.75,z+1.95,'l'))
        if k=='D': o.append((c-min(.85,w*.44),c+min(.85,w*.44),z+.02,z+2.0,'D'))
        if k=='b': o.append((w*i+.12,w*(i+1)-.12,z+.12,z+2.0,'b'))
        if k=='s': o.append((c-.3,c+.3,z+1.35,z+1.9,'s'))
        if k=='S': o.append((c-min(.85,w*.44),c+min(.85,w*.44),z+.3,z+2.0,'shut'))
    return o

def roof(G,x0,y0,x1,y1,z,axis='x',pitch=.45,over=.55,kind='tile',lean=False,tint=1.):
    """박공지붕. 기와는 골이 진 면을 단마다 조금씩 겹쳐 내린다. lean 이면 한쪽으로만 기운다."""
    if axis=='y': f=lambda a,b,c:(b,a,c);x0,y0,x1,y1=y0,x0,y1,x1
    else: f=lambda a,b,c:(a,b,c)
    X0,X1=x0-over*.7,x1+over*.7;ym=(y0+y1)/2;hw=(y1-y0)/2
    zr=z+hw*pitch
    sides=((1,ym,y1+over),(-1,ym,y0-over)) if not lean else ((1,y0-over*.3,y1+over),)
    if lean: zr=z+(y1-y0)*pitch
    mat='roof' if kind=='tile' else 'metal';pt=.27 if kind=='tile' else .2;am=.032 if kind=='tile' else .012
    n=int((X1-X0)/pt)*4;xs=np.linspace(X0,X1,n+1);wv=np.array([0,1,.55,-.35])[np.arange(n+1)%4]*am if kind=='tile' else np.array([0,1,0,-1])[np.arange(n+1)%4]*am
    for g,ya,yb in sides:
        L=abs(yb-ya);rows=max(3,int(L/(.42 if kind=='tile' else 1.2)))
        V=[];T=[];c=0
        for r in range(rows):
            u0,u1=r/rows,(r+1)/rows
            for u,l in ((u0,.0),(u1,.028 if kind=='tile' else .01)):
                yy=ya+(yb-ya)*u;zz=zr-abs(yy-ya)*pitch
                V.append(np.array([f(x,yy,zz+w+l+.06) for x,w in zip(xs,wv)]))
        V=np.concatenate(V);m=n+1
        for r in range(2*rows-1):
            i=np.arange(n)+r*m;T+=[np.stack([i,i+1,i+m+1],1),np.stack([i,i+m+1,i+m],1)]
        T=np.concatenate(T);cr=np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]]);fl=cr[:,2]<0;T[fl]=T[fl][:,::-1];cr[fl]*=-1
        N=np.zeros_like(V)
        for k in range(3): np.add.at(N,T[:,k],cr/(np.linalg.norm(cr,axis=1)[:,None]+1e-9))
        N/=np.linalg.norm(N,axis=1)[:,None]+1e-9
        G.add(V,N,T,mat,tint*np.repeat([.92+.16*hsh(q,x0) for q in range(2*rows)],m))
        zz=lambda y:zr-abs(y-ya)*pitch
        G.quad(f(X0,ya,zz(ya)-.03),f(X1,ya,zz(ya)-.03),f(X1,yb,zz(yb)-.03),f(X0,yb,zz(yb)-.03),'wood',(0,0,-1),.7)
        G.quad(f(X0,yb,zz(yb)-.03),f(X1,yb,zz(yb)-.03),f(X1,yb,zz(yb)+.09),f(X0,yb,zz(yb)+.09),'wood',f(0,g,0),.8)
        for X,s in ((X0,-1),(X1,1)): G.quad(f(X,ya,zz(ya)-.05),f(X,yb,zz(yb)-.05),f(X,yb,zz(yb)+.1),f(X,ya,zz(ya)+.1),'wood',f(s,0,0),.7)
        gy=yb+g*.07;G.tube([f(X0,gy,zz(yb)),f(X1,gy,zz(yb)-.05)],.055,'metal',6)
    if kind=='tile' and not lean:
        for k,(w,h) in enumerate(((.30,.12),(.22,.10),(.13,.10))): 
            a,b=f(X0,ym,0)[:2],f(X1,ym,0)[:2];G.obox(a,b,w,zr+.05+.09*k,zr+.05+.09*k+h,'roof',.8,1.05)
    if not lean:  # 박공 벽
        for X,s in ((x0,-1),(x1,1)):
            G.quad(f(X,y0,z-.02),f(X,ym,z-.02),f(X,ym,zr-.03),f(X,y0,z-.02+.001),'plaster',f(s,0,0),.6)
            G.quad(f(X,y1,z-.02),f(X,ym,z-.02),f(X,ym,zr-.03),f(X,y1,z-.02+.001),'plaster',f(s,0,0),.6)
    return zr

def house(G,obst,b,zf,floors,sides,mat='wood',axis='x',base=None,kind='tile',h=2.75,pitch=.45,over=.55,up='plaster',lean=False,tint=1.,lap=True):
    """닫힌 집. sides={'S':['w.D','www'],...} 층마다 한 줄. base 는 기단 밑 높이."""
    x0,y0,x1,y1=b;base=zf-.4 if base is None else base
    G.box((x0-.06,y0-.06,base),(x1+.06,y1+.06,zf),'concrete',.6,skip='b')
    S={'S':((x0,y0),(x1,y0),(0,-1)),'N':((x1,y1),(x0,y1),(0,1)),'W':((x0,y1),(x0,y0),(-1,0)),'E':((x1,y0),(x1,y1),(1,0))}
    for f in range(floors):
        z=zf+f*h
        for k,(p,q,o) in S.items():
            sp=sides.get(k,['.'])
            sp=sp[f] if f<len(sp) else '.'
            L=np.hypot(q[0]-p[0],q[1]-p[1]);panel(G,p,q,z,z+h,o,bays(sp,L,z),mat if f==0 or up is None else up,sub=.6,lap=lap)
        if f: # 층 사이 띠
            for p,q,o in S.values(): G.obox(np.array(p)+np.array(o)*.03,np.array(q)+np.array(o)*.03,.08,z-.1,z+.06,'wood',.9)
    for cx,cy in ((x0,y0),(x1,y0),(x0,y1),(x1,y1)): G.box((cx-.07,cy-.07,zf),(cx+.07,cy+.07,zf+floors*h),'wood',.9,skip='tb')
    zt=zf+floors*h
    if kind=='flat': G.box((x0-.1,y0-.1,zt),(x1+.1,y1+.1,zt+.35),'concrete',.6)
    else: roof(G,x0,y0,x1,y1,zt,axis,pitch,over,kind,lean,tint)
    obst.append((Polygon([(x0-.05,y0-.05),(x1+.05,y0-.05),(x1+.05,y1+.05),(x0-.05,y1+.05)]),base-1,zt))

def canopy(G,p,q,out,z,dep=.8,kind='metal'):
    """문 위 작은 처마"""
    p=np.array(p,float);q=np.array(q,float);o=np.array(out,float)
    G.quad((*p,z+.25),(*q,z+.25),(*(q+o*dep),z),(*(p+o*dep),z),kind,(0,0,1),.4);G.quad((*p,z+.21),(*q,z+.21),(*(q+o*dep),z-.04),(*(p+o*dep),z-.04),'wood',(0,0,-1),.4)
    G.quad((*(p+o*dep),z-.04),(*(q+o*dep),z-.04),(*(q+o*dep),z),(*(p+o*dep),z),'wood',(*o,0),.5)

def rail(G,pts,z,h=.85,mat='metal',bars=2,gap=1.5,r=.022):
    """쇠 파이프 난간. 기둥은 gap 마다."""
    pts=np.asarray(pts,float);z=np.asarray(z,float);s=np.concatenate([[0],np.cumsum(np.hypot(*np.diff(pts,axis=0).T))]);L=s[-1]
    f=lambda t:np.array([np.interp(t,s,pts[:,0]),np.interp(t,s,pts[:,1]),np.interp(t,s,z)])
    for t in np.linspace(.05,L-.05,max(2,int(round(L/gap))+1)): a=f(t);G.tube([a,a+[0,0,h]],r,mat,6)
    m=max(2,int(L/.5));P=np.array([f(t) for t in np.linspace(0,L,m)])
    for k in range(bars): G.tube(P+[0,0,h*(1-k*.45/max(1,bars-1)) if bars>1 else h],r*1.15,mat,6,cap=True)

def leaves(G,c,r,n,mat,seed,size=.2,flat=.8):
    """잎 뭉치. 작은 마름모 잎을 공 껍질 쪽에 모은다."""
    g=np.random.default_rng(seed);d=g.normal(size=(n,3));d/=np.linalg.norm(d,axis=1)[:,None];rr=(g.random(n)**.35)[:,None]*np.array([r,r,r*flat])
    p=np.asarray(c)+d*rr;N=d*[1,1,1]+[0,0,.35]+g.normal(size=(n,3))*.45;N/=np.linalg.norm(N,axis=1)[:,None]
    a=np.cross(N,g.normal(size=(n,3)));a/=np.linalg.norm(a,axis=1)[:,None];b=np.cross(N,a);s=(size*(.7+.6*g.random(n)))[:,None]
    V=np.stack([p+a*s,p+b*s*.5,p-a*s,p-b*s*.5],1).reshape(-1,3);i=np.arange(n)*4
    M=d*.75+N*.4;M/=np.linalg.norm(M,axis=1)[:,None]
    G.add(V,np.repeat(M,4,0),np.concatenate([np.stack([i,i+1,i+2],1),np.stack([i,i+2,i+3],1)]),mat,np.repeat(.8+.4*g.random(n),4))

def tree(G,obst,x,y,z,h,crown,seed,lean=(0,0),r=.16,kind='broad',base=0.,mat='leaf'):
    """줄기는 빛과 비탈 쪽으로 기운다. crown 은 수관 반지름. base 는 뿌리를 묻는 깊이."""
    g=np.random.default_rng(seed);top=np.array([x+lean[0],y+lean[1],z+h*.62]);b=np.array([x,y,z-base-.2])
    t=np.linspace(0,1,7)[:,None];w=np.column_stack([np.sin(t[:,0]*3+seed)*.12*h*.12,np.cos(t[:,0]*2.5+seed)*.12*h*.12,np.zeros(7)])
    P=b+(top-b)*(t**[1.4,1.4,1])+w*t;G.tube(P,r*np.array([1.55,1.12,1,.9,.8,.68,.5]),'bark',9)
    for k in range(5):  # 뿌리목
        a=k*1.257+seed;q=np.array([np.cos(a),np.sin(a)]);G.tube([(x+q[0]*r*.6,y+q[1]*r*.6,z+r*1.6),(x+q[0]*r*1.8,y+q[1]*r*1.8,z+r*.35),(x+q[0]*r*3.4,y+q[1]*r*3.4,z-.12)],[r*.45,r*.35,r*.15],'bark',6)
    nb=7 if kind=='broad' else 9;few=1. if -2<x<46 and y<53 else .45
    for k in range(nb):
        a=k*2.4+seed;u=.50+.5*k/nb;s=P[min(6,int(u*6))];R=crown*(.75+.35*g.random())*(1.15-.5*(k/nb) if kind=='broad' else 1.1-.75*k/nb)
        zc=z+h*(.60+.36*k/nb) if kind=='broad' else z+h*(.42+.56*k/nb)
        e=np.array([top[0]+np.cos(a)*R*.72,top[1]+np.sin(a)*R*.72,zc]);G.tube([s,(s+e)/2+[0,0,.15],e],[r*.42,r*.3,r*.12],'bark',6)
        leaves(G,e,R*.62,int(190*few*max(1,R)**1.2),mat,seed*31+k,(.10+.035*crown/3)/few**.5,.72 if kind=='broad' else .4)
    leaves(G,top+[0,0,h*.27],crown*.62,int(260*few),mat,seed*31+99,.13/few**.5)
    if obst is not None: obst.append((Polygon([(x+np.cos(a)*r*1.5,y+np.sin(a)*r*1.5) for a in np.linspace(0,6.28,9)[:-1]]),z-base-1,z+2.5))

def bush(G,x,y,z,r,seed,mat='leaf2'): leaves(G,(x,y,z+r*.5),r,int(260*r*r+60),mat,seed,.075,.7)

def pole(G,obst,x,y,z,h=7.5,arms=((1,0),),lamp=None):
    G.tube([(x,y,z-.3),(x,y,z+h)],[.15,.10],'concrete',10,cap=True)
    for k,a in enumerate(arms):
        a=np.array(a,float);G.obox((x-a[0]*.7,y-a[1]*.7),(x+a[0]*.7,y+a[1]*.7),.08,z+h-.5-k*.55,z+h-.42-k*.55,'metal',.8)
    G.box((x-.14,y-.32,z+3.),(x+.14,y-.16,z+3.6),'metal',.5)
    obst.append((Polygon([(x-.16,y-.16),(x+.16,y-.16),(x+.16,y+.16),(x-.16,y+.16)]),z-1,z+3))
    if lamp: lampshade(G,x,y,z+lamp[2],lamp[:2])

def lampshade(G,x,y,z,d):
    """전봇대에서 뻗은 접시 갓 외등"""
    e=np.array([x+d[0],y+d[1],z]);G.tube([(x,y,z-.15),(x+d[0]*.4,y+d[1]*.4,z+.18),(*e[:2],z+.12)],.018,'metal',6)
    G.tube([e+[0,0,.12],e+[0,0,.08],e],[.03,.10,.24],'metal',12);G.tube([e+[0,0,.03],e-[0,0,.07]],[.05,.05],'lamp',8,cap=True)

def wire(G,a,b,sag=.35,r=.012):
    a=np.asarray(a,float);b=np.asarray(b,float);t=np.linspace(0,1,12)[:,None];G.tube(a+(b-a)*t-np.array([0,0,1])*sag*4*t*(1-t),r,'dark',3)
