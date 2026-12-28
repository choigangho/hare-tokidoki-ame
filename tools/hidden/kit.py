"""숨은 길 시험 장면의 모형 도구. 좌표는 동쪽 x, 북쪽 y, 높이 z (m).

면은 quad 하나로 만들고, 바깥을 향할 쪽을 toward 로 준다. 색은 재료의 종류만 구분한다(재질 아님).
"""
import numpy as np, shapely
from shapely.geometry import Polygon, box as rect
from scipy.spatial import Voronoi, cKDTree

# 재료 이름: 바탕색(반사율). 형태만 보는 단계라 종류만 구분될 만큼 옅게 둔다.
MATS = {
 'earth':(.20,.19,.145),'lane':(.33,.325,.305),'step':(.37,.36,.335),'stone':(.32,.30,.265),'joint':(.12,.115,.10),
 'cap':(.38,.375,.35),'concrete':(.36,.36,.345),'wood':(.21,.165,.13),'woodlight':(.33,.27,.21),'plaster':(.52,.50,.45),
 'roof':(.13,.14,.155),'metal':(.24,.27,.27),'glass':(.05,.065,.075),'leaf':(.12,.18,.085),'leaf2':(.17,.225,.10),
 'bark':(.18,.15,.125),'water':(.05,.10,.105),'dark':(.05,.05,.05),'lamp':(.95,.85,.65),'tatami':(.34,.33,.22),
 'red':(.33,.13,.10),'patch':(.42,.41,.38),'sea':(.17,.25,.30),'far':(.25,.30,.30)}
NAMES = list(MATS)

def hsh(*a):
    """같은 자리에는 늘 같은 값(0~1)."""
    v = np.sin(sum((i+1)*12.9898*float(x) for i,x in enumerate(a))+4.1)*43758.5453
    return v-np.floor(v)

class Geo:
    def __init__(s):
        s.V=[];s.N=[];s.T=[];s.M=[];s.C=[];s.n=0;s.holes=[]
    def add(s,v,n,t,mat,tint=1.):
        v=np.asarray(v,float).reshape(-1,3);t=np.asarray(t,int).reshape(-1,3)
        s.V.append(v);s.N.append(np.broadcast_to(np.asarray(n,float),v.shape));s.T.append(t+s.n)
        s.M.append(np.full(len(v),NAMES.index(mat)));s.C.append(np.broadcast_to(np.asarray(tint,float),(len(v),)));s.n+=len(v)
    def hole(s,x,y,r,z0,z1): s.holes.append((x,y,r,z0,z1))
    def cut(s,c):
        k=np.ones(len(c),bool)
        for x,y,r,a,b in s.holes: k&=~((np.hypot(c[:,0]-x,c[:,1]-y)<r)&(c[:,2]>a)&(c[:,2]<b))
        return k
    def quad(s,a,b,c,d,mat,toward=None,sub=.5,tint=1.):
        a,b,c,d=(np.asarray(p,float) for p in (a,b,c,d))
        n=np.cross(c-a,d-b);l=np.linalg.norm(n)
        if l<1e-7: return
        n/=l
        if toward is not None and n@np.asarray(toward,float)<0: b,d=d,b;n=-n
        nu=max(1,int(np.ceil(max(np.linalg.norm(b-a),np.linalg.norm(c-d))/sub-.01)))
        nv=max(1,int(np.ceil(max(np.linalg.norm(d-a),np.linalg.norm(c-b))/sub-.01)))
        u=np.linspace(0,1,nu+1)[None,:,None];v=np.linspace(0,1,nv+1)[:,None,None]
        p=((a*(1-u)+b*u)*(1-v)+(d*(1-u)+c*u)*v).reshape(-1,3)
        i=(np.arange(nv)[:,None]*(nu+1)+np.arange(nu)[None,:]).ravel()
        t=np.concatenate([np.stack([i,i+1,i+nu+2],1),np.stack([i,i+nu+2,i+nu+1],1)])
        if s.holes:
            t=t[s.cut(p[t].mean(1))]
            if not len(t): return
        s.add(p,n,t,mat,tint)
    def box(s,lo,hi,mat,sub=.6,tint=1.,skip=''):
        x0,y0,z0=lo;x1,y1,z1=hi
        s.obox((x0,(y0+y1)/2),(x1,(y0+y1)/2),y1-y0,z0,z1,mat,sub,tint,skip)
    def obox(s,p,q,w,z0,z1,mat,sub=.6,tint=1.,skip=''):
        """p→q 를 따라 폭 w 인 상자. z0·z1 은 값 하나 또는 (p쪽, q쪽)."""
        p=np.asarray(p,float);q=np.asarray(q,float);d=q-p;L=np.hypot(*d)
        if L<1e-6: return
        d/=L;n=np.array([-d[1],d[0]])*w/2
        a0,a1=(z0,z0) if np.isscalar(z0) else z0;b0,b1=(z1,z1) if np.isscalar(z1) else z1
        P=lambda e,g,z:(e[0]+g*n[0],e[1]+g*n[1],z)
        N=(n[0],n[1],0);D=(d[0],d[1],0)
        if 't' not in skip: s.quad(P(p,-1,b0),P(q,-1,b1),P(q,1,b1),P(p,1,b0),mat,(0,0,1),sub,tint)
        if 'b' not in skip: s.quad(P(p,-1,a0),P(q,-1,a1),P(q,1,a1),P(p,1,a0),mat,(0,0,-1),sub,tint)
        s.quad(P(p,1,a0),P(q,1,a1),P(q,1,b1),P(p,1,b0),mat,N,sub,tint)
        s.quad(P(p,-1,a0),P(q,-1,a1),P(q,-1,b1),P(p,-1,b0),mat,(-N[0],-N[1],0),sub,tint)
        if 'e' not in skip:
            s.quad(P(p,-1,a0),P(p,1,a0),P(p,1,b0),P(p,-1,b0),mat,(-D[0],-D[1],0),sub,tint)
            s.quad(P(q,-1,a1),P(q,1,a1),P(q,1,b1),P(q,-1,b1),mat,D,sub,tint)
    def tube(s,pts,rs,mat,n=8,cap=False,tint=1.):
        pts=np.asarray(pts,float);rs=np.broadcast_to(np.asarray(rs,float),(len(pts),))
        d=np.gradient(pts,axis=0);d/=np.linalg.norm(d,axis=1)[:,None]+1e-9
        ref=np.array([0,0,1.]) if abs(d[0][2])<.9 else np.array([1.,0,0])
        V=[];N=[]
        for i in range(len(pts)):
            a=np.cross(d[i],ref);a/=np.linalg.norm(a)+1e-9;b=np.cross(d[i],a);ref=np.cross(a,d[i])
            t=np.arange(n)/n*2*np.pi;r=np.cos(t)[:,None]*a+np.sin(t)[:,None]*b
            V.append(pts[i]+r*rs[i]);N.append(r)
        t=[]
        for i in range(len(pts)-1):
            for k in range(n):
                a,b=i*n+k,i*n+(k+1)%n;t+=[(a,b+n,b),(a,a+n,b+n)]
        s.add(np.concatenate(V),np.concatenate(N),t,mat,tint)
        if cap:
            for i,g in ((0,-1),(-1,1)):
                r=V[i];s.add(np.vstack([pts[i],r]),d[i]*g,[(0,1+k,1+(k+1)%n) if g>0 else (0,1+(k+1)%n,1+k) for k in range(n)],mat,tint)
    def poly(s,P,z,mat,up=True,cell=.45,tint=1.):
        """평면 다각형을 잘게 나눠 z(x,y) 높이로 덮는다."""
        if P.is_empty: return
        f=z if callable(z) else (lambda x,y:np.full(np.shape(x),float(z)))
        x0,y0,x1,y1=P.bounds
        xs=np.linspace(x0,x1,max(2,int(np.ceil((x1-x0)/cell))+1));ys=np.linspace(y0,y1,max(2,int(np.ceil((y1-y0)/cell))+1))
        tris=[]
        shapely.prepare(P)
        for i in range(len(xs)-1):
            for j in range(len(ys)-1):
                c=rect(xs[i],ys[j],xs[i+1],ys[j+1])
                if P.contains_properly(c): g=[c]
                elif P.intersects(c):
                    g=P.intersection(c);g=[q for q in (g.geoms if hasattr(g,'geoms') else [g]) if q.geom_type=='Polygon' and q.area>1e-5]
                else: continue
                for q in g:
                    if q.interiors or not q.equals(q.convex_hull) and q.area<q.convex_hull.area*.999:
                        tt=[h for h in shapely.delaunay_triangles(q).geoms if q.contains(h.representative_point())]
                    else:
                        r=list(q.exterior.coords)[:-1];tt=[Polygon([r[0],r[k],r[k+1]]) for k in range(1,len(r)-1)]
                    tris+=[list(h.exterior.coords)[:3] for h in tt]
        if not tris: return
        a=np.array(tris)[:,:,:2].reshape(-1,2);key=np.round(a,4);u,inv=np.unique(key,axis=0,return_inverse=True)
        p=np.column_stack([u,f(u[:,0],u[:,1])]);t=inv.reshape(-1,3)
        cr=np.cross(p[t[:,1]]-p[t[:,0]],p[t[:,2]]-p[t[:,0]]);fl=(cr[:,2]<0) if up else (cr[:,2]>0)
        t[fl]=t[fl][:,::-1];ok=np.abs(cr[:,2])>1e-7;t=t[ok]
        if s.holes: t=t[s.cut(p[t].mean(1))]
        nn=np.zeros_like(p);cr=np.cross(p[t[:,1]]-p[t[:,0]],p[t[:,2]]-p[t[:,0]])
        for k in range(3): np.add.at(nn,t[:,k],cr)
        nn/=np.linalg.norm(nn,axis=1)[:,None]+1e-9
        s.add(p,nn,t,mat,tint)
    def done(s):
        return tuple(np.concatenate(a) for a in (s.V,s.N,s.T,s.M,s.C))

# ---------------------------------------------------------------- 길과 계단
def curve(st,step=.12):
    """지점들을 부드럽게 잇는다. st: (x,y,z,왼폭,오른폭)"""
    st=np.asarray(st,float);P=np.vstack([2*st[0]-st[1],st,2*st[-1]-st[-2]]);out=[];idx=[]
    for i in range(1,len(P)-2):
        n=max(2,int(np.hypot(*(P[i+1]-P[i])[:2])/step))
        for k in range(n):
            t=k/n;a,b,c,d=P[i-1:i+3]
            q=.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3)
            q[2:]=b[2:]*(1-t)+c[2:]*t
            out.append(q);idx.append(i-1+t)
    out.append(P[-2]);idx.append(len(st)-1)
    return np.array(out),np.array(idx)

class Strip:
    """폭과 경사가 바뀌며 이어지는 길 한 줄.

    경사 12% 밑은 비탈, 12~25%는 디딤이 긴 비탈 계단, 그 위는 계단(국토지리원 1m 땅과 실제 골목 122줄에서 본 나뉨).
    단의 자리는 고르게 나누지 않고 그 밑 땅(nat)이 높아지는 대로 놓는다. 그래서 디딤이 들쭉날쭉하다.
    """
    def __init__(s,name,st,nat=None,kind='step',steps='auto',rise=.165,ceil=None,channel=0,**k):
        s.name=name;s.kind=kind;s.ceil=ceil;s.channel=channel;s.__dict__.update(k)
        C,idx=curve(st);s.C=C;s.idx=idx
        d=np.gradient(C[:,:2],axis=0);d/=np.hypot(d[:,0],d[:,1])[:,None];nl=np.column_stack([-d[:,1],d[:,0]]);s.d=d
        s.L=C[:,:2]+nl*C[:,3:4];s.R=C[:,:2]-nl*C[:,4:5]
        s.t=np.concatenate([[0],np.cumsum(np.hypot(*np.diff(C[:,:2],axis=0).T))])
        s.poly=Polygon(np.vstack([s.L,s.R[::-1]])).buffer(0)
        if s.poly.geom_type!='Polygon': s.poly=max(s.poly.geoms,key=lambda g:g.area)
        # 단 자리
        s.edges=[];s.parts=[];S=np.asarray(st,float);z=S[:,2]
        for i in range(len(S)-1):
            t0,t1=np.interp([i,i+1],idx,s.t);dz=z[i+1]-z[i];g=abs(dz)/(t1-t0)
            mode='slope' if steps=='none' or (steps=='auto' and g<.12) else 'dan' if steps=='auto' and g<.25 else 'stair'
            if mode=='slope' or abs(dz)<.08: s.parts.append((t0,t1,z[i],z[i+1],None,0));continue
            n=max(1,int(round(abs(dz)/(rise if mode=='stair' else rise*.95/.6))))
            tt=np.linspace(t0,t1,60);lin=np.linspace(0,1,60);f=lin
            if nat is not None:
                q=np.array([nat(*[np.interp(v,s.t,C[:,j]) for j in (0,1)]) for v in tt]);q=np.maximum.accumulate(q*np.sign(dz))
                if q[-1]-q[0]>.3: f=.62*lin+.38*(q-q[0])/(q[-1]-q[0])
            e=np.interp((np.arange(n)+.02)/n,f,tt)
            s.edges+=list(e);s.parts.append((t0,t1,z[i],z[i+1],e,0. if mode=='stair' else .4))
        s.tab=np.linspace(0,s.t[-1],max(8,int(s.t[-1]/.03)));s.zt=s.height(s.tab)
        u=np.linspace(0,1,9);X=[];Z=[]
        for v in u:
            q=np.column_stack([np.interp(s.tab,s.t,s.L[:,j]*(1-v)+s.R[:,j]*v) for j in (0,1)]);X.append(q);Z.append(s.zt-s.dip(v,s.tab))
        s.UV=np.concatenate([np.full(len(s.tab),v) for v in u]);s.TT=np.tile(s.tab,len(u))
        s.tree=cKDTree(np.concatenate(X));s.Z=np.concatenate(Z)
    def dip(s,u,t):
        """물길이 있는 굴은 왼쪽(또는 오른쪽)이 낮다."""
        if not s.channel: return 0.
        w=np.interp(t,s.t,s.C[:,3]+s.C[:,4]);c=abs(s.channel)/w
        return np.where((u<c) if s.channel>0 else (u>1-c),.16,0.)
    def height(s,t):
        t=np.atleast_1d(np.asarray(t,float));z=np.empty(len(t))
        for t0,t1,a,b,e,k in s.parts:
            m=(t>=t0-1e-6)&(t<=t1+1e-6);q=t[m]
            if e is None: z[m]=a+(b-a)*np.clip((q-t0)/(t1-t0),0,1)
            else:
                n=len(e);r=(b-a)/n;i=np.searchsorted(e,q,side='right');lo=np.concatenate([[t0],e])[i];hi=np.concatenate([e,[t1]])[i]
                f=np.where(i>0,np.clip((q-lo)/(hi-lo+1e-9),0,1),0)
                z[m]=a+r*np.where(i>0,(i-1)+(1-k)+k*f,0)
        return z
    def z(s,x,y): return s.Z[s.tree.query(np.column_stack([np.ravel(x),np.ravel(y)]))[1]].reshape(np.shape(x))
    def at(s,x,y): i=s.tree.query(np.column_stack([np.ravel(x),np.ravel(y)]))[1];return s.TT[i],s.UV[i]
    def top(s,x,y):
        """굴 천장. ceil=(옆 높이, 가운데 더 높은 만큼)"""
        t,u=s.at(x,y);h=np.interp(t,s.t,np.interp(s.idx,range(len(s.ceil)),[c[0] for c in s.ceil])) if isinstance(s.ceil,list) else s.ceil[0]
        r=np.interp(t,s.t,np.interp(s.idx,range(len(s.ceil)),[c[1] for c in s.ceil])) if isinstance(s.ceil,list) else s.ceil[1]
        zz=np.interp(t,s.t,s.C[:,2]);return (zz+h+r*(1-(2*u-1)**2)).reshape(np.shape(x))
    def edge(s,side,t0,t1,off=0.,step=.5):
        t=np.linspace(t0,t1,max(2,int((t1-t0)/step)+1));E=s.L if side=='L' else s.R;g=1 if side=='L' else -1
        p=np.column_stack([np.interp(t,s.t,E[:,j]) for j in (0,1)]);d=np.column_stack([np.interp(t,s.t,s.d[:,j]) for j in (0,1)])
        return p+g*off*np.column_stack([-d[:,1],d[:,0]]),np.interp(t,s.t,s.C[:,2])
    def pt(s,t,u): return np.array([np.interp(t,s.t,s.L[:,j]*(1-u)+s.R[:,j]*u) for j in (0,1)])
    def mesh(s,G,mat='lane',smat='step'):
        T=s.t[-1];e=np.array(sorted(s.edges));reg=np.linspace(0,T,int(T/.34)+2)
        if len(e): reg=reg[np.min(np.abs(reg[:,None]-e[None]),1)>.09]
        cuts=np.unique(np.concatenate([[0,T],reg,e]))
        w=float(np.mean(s.C[:,3]+s.C[:,4]));c=abs(s.channel)/w if s.channel else 0
        us=np.linspace(0,1,max(3,int(w/.36)+1)) if not c else np.concatenate([np.linspace(0,c,2),np.linspace(c,1,4)])
        if s.channel<0: us=1-us[::-1]
        eps=1e-4
        for i in range(len(cuts)-1):
            a,b=cuts[i],cuts[i+1]
            if b-a<1e-3: continue
            za,zb=s.height([a+eps,b-eps]);isst=len(e)>0 and e[0]<=a+1e-3 and np.any((e<=a+1e-3)&(e>a-1.2))
            up=np.min(np.abs(e-a))<1e-3 if len(e) else False
            zl=s.height([a-eps])[0] if up else za
            for k in range(len(us)-1):
                u0,u1=us[k],us[k+1]
                if u1-u0<1e-6: continue
                um=(u0+u1)/2;dz=float(np.asarray(s.dip(um,a)))
                j=0 if not isst else (hsh(round(a,2),k,3)-.5)
                m=smat if isst else mat;tn=1+j*.12;o=j*.008
                f=min(.022,(b-a)/3) if up and za>zl+.03 else 0
                P=lambda t,u,z:(*s.pt(t,u),z)
                s_=G.quad
                s_(P(a+f,u0,za-dz+o),P(a+f,u1,za-dz+o),P(b,u1,zb-dz+o),P(b,u0,zb-dz+o),m,(0,0,1),.36,tn)
                if up and abs(za-zl)>.01:
                    dd=np.array([*(s.pt(min(a+.1,T),.5)-s.pt(max(a-.1,0),.5)),0]);tw=-dd if za>zl else dd
                    zq=zl-dz-(.02 if za>zl else -.006);s_(P(a,u0,zq),P(a,u1,zq),P(a,u1,za-dz+o-f),P(a,u0,za-dz+o-f),m,tw,.36,tn*.97)
                    if f: s_(P(a,u0,za-dz+o-f),P(a,u1,za-dz+o-f),P(a+f,u1,za-dz+o),P(a+f,u0,za-dz+o),m,tw+np.array([0,0,1]),.4,tn*1.05)
            if getattr(s,'skirt',False):      # 옆이 드러나는 단은 옆면도 막는다
                for v in (0,1):
                    n=(*(s.pt(a,v)-s.pt(a,.5)),0);G.quad((*s.pt(a,v),za-.5),(*s.pt(b,v),zb-.5),(*s.pt(b,v),zb),(*s.pt(a,v),za),smat if isst else mat,n,.8)
            if c:
                u=c if s.channel>0 else 1-c;n=np.array([*(s.pt(a,0)-s.pt(a,1)),0])*(1 if s.channel>0 else -1)
                G.quad((*s.pt(a,u),za-.17),(*s.pt(b,u),zb-.17),(*s.pt(b,u),zb),(*s.pt(a,u),za),'step',n,.4)
                u0,u1=(0,c) if s.channel>0 else (1-c,1)
                G.quad((*s.pt(a,u0),za-.09),(*s.pt(a,u1),za-.09),(*s.pt(b,u1),zb-.09),(*s.pt(b,u0),zb-.09),'water',(0,0,1),.4)
                if up: 
                    dd=np.array([*(s.pt(max(a-.1,0),.5)-s.pt(min(a+.1,T),.5)),0])*(1 if za>zl else -1)
                    G.quad((*s.pt(a,u0),zl-.1),(*s.pt(a,u1),zl-.1),(*s.pt(a,u1),za-.09),(*s.pt(a,u0),za-.09),'water',dd,.4)
    def roof(s,G,mat='stone'):
        """굴 천장: 가로로 걸친 돌을 이어 붙인 둥근 천장"""
        T=s.t[-1];n=max(2,int(T/.42));t=np.linspace(0,T,n+1);us=np.linspace(0,1,7)
        for i in range(n):      # 틈으로 바깥이 새지 않게 한 겹 더
            for k in range(6):
                q=[(t[i],us[k]),(t[i],us[k+1]),(t[i+1],us[k+1]),(t[i+1],us[k])];p=np.array([s.pt(*v) for v in q]);z=s.topt(np.array([v[0] for v in q]),np.array([v[1] for v in q]))+.05
                G.quad(*[(*p[m],z[m]) for m in range(4)],'joint',(0,0,-1),.24 if G.holes else .5)
        for i in range(n):
            j=hsh(round(t[i],2),s.C[0,0])
            for k in range(6):
                q=[(t[i],us[k]),(t[i],us[k+1]),(t[i+1],us[k+1]),(t[i+1],us[k])];p=np.array([s.pt(*v) for v in q])
                z=s.topt(np.array([v[0] for v in q]),np.array([v[1] for v in q]))-.03*j
                G.quad(*[(*p[m],z[m]) for m in range(4)],mat,(0,0,-1),.24 if G.holes else .4,.9+.2*j)
    def topt(s,t,u):
        lst=isinstance(s.ceil,list)
        h=np.interp(t,s.t,np.interp(s.idx,range(len(s.ceil)),[c[0] for c in s.ceil])) if lst else s.ceil[0]
        r=np.interp(t,s.t,np.interp(s.idx,range(len(s.ceil)),[c[1] for c in s.ceil])) if lst else s.ceil[1]
        return np.interp(t,s.t,s.C[:,2])+h+r*(1-(2*u-1)**2)

# ---------------------------------------------------------------- 돌담
def cells(style,L,H,seed):
    """펼친 담(가로 s, 높이 z)에 놓일 돌의 테두리. 원본에서 본 네 가지만 쓴다. 둥근 벌집 모양은 원본에 없어 쓰지 않는다."""
    out=[]
    if style=='course':      # 줄 맞춘 네모돌
        z=0;j=0
        while z<H+.5:
            h=.25+.17*hsh(seed,j);x=-hsh(seed,j,2)*.6;i=0
            while x<L+.4:
                w=.38+.5*hsh(seed,j,i,5);k=lambda n:(hsh(seed,i,j,n)-.5)*.035
                out.append(np.array([(x+k(1),z+k(2)),(x+w+k(3),z+k(4)),(x+w+k(5),z+h+k(6)),(x+k(7),z+h+k(8))]));x+=w;i+=1
            z+=h;j+=1
        return out
    # 나머지는 기울인 줄눈 위에 놓는다. 네 모서리 돌이 비스듬히 서로 기대고, 줄마다 엇갈린다.
    dia=style.startswith('diamond');th=np.radians(43+6*(hsh(seed)-.5) if dia else 14+16*hsh(seed)*(1 if hsh(seed,9)>.5 else -1))
    c,q=np.cos(th),np.sin(th);D=L+H+2;V0=-D if dia or True else 0
    line=lambda j,x:(hsh(seed,j,round(x*2.2))-.5)*(.05 if dia else .13)
    def yj(j,x):  # 휘는 가로 줄눈
        a=np.floor(x*2.2)/2.2;t=(x-a)*2.2;return line(j,a)*(1-t)+line(j,a+1/2.2)*t
    y=-D*.75;j=0
    while y<D:
        h=(.34+.08*hsh(seed,j,1)) if dia else .23+.27*hsh(seed,j,1)**1.3
        x=-D*.75-hsh(seed,j,2)*.5;i=0
        sl=(hsh(seed,j,4)-.5)*.1
        while x<D:
            w=(.36+.13*hsh(seed,j,i,5)) if dia else (.22+.50*hsh(seed,j,i,5)**1.4)*(1.25 if h>.38 else 1)
            s0=(hsh(seed,j,i,6)-.5)*(.05 if dia else .16);s1=(hsh(seed,j,i+1,6)-.5)*(.05 if dia else .16)
            m=x+w/2;P=[(x-s0,y+yj(j,x-s0)),(m,y+yj(j,m)),(x+w-s1,y+yj(j,x+w-s1)),(x+w+s1,y+h+yj(j+1,x+w+s1)),(m,y+h+yj(j+1,m)),(x+s0,y+h+yj(j+1,x+s0))]
            P=np.array(P);R_=np.column_stack([P[:,0]*c-P[:,1]*q,P[:,0]*q+P[:,1]*c])
            if R_[:,0].max()>-.1 and R_[:,0].min()<L+.1 and R_[:,1].max()>-.15 and R_[:,1].min()<H+.1: out.append(R_)
            x+=w;i+=1
        y+=h;j+=1
    return out

def wall(G,pts,zb,zt,nrm,style='rough',batter=.10,seed=1,tint=1.):
    """pts 를 따라 선 돌담. nrm 은 보이는 쪽. 돌은 하나씩 튀어나오고 틈은 뒤로 물러난다."""
    pts=np.asarray(pts,float);zb=np.asarray(zb,float);zt=np.maximum(np.asarray(zt,float),zb+.02);nrm=np.asarray(nrm,float)
    s=np.concatenate([[0],np.cumsum(np.hypot(*np.diff(pts,axis=0).T))]);L=s[-1]
    if L<.15: return
    base=zb.min()
    def spot(q,dep):
        q=np.atleast_2d(q);x=np.clip(q[:,0],0,L)
        p=np.column_stack([np.interp(x,s,pts[:,j]) for j in (0,1)]);n=np.column_stack([np.interp(x,s,nrm[:,j]) for j in (0,1)]);n/=np.hypot(n[:,0],n[:,1])[:,None]+1e-9
        b=np.interp(x,s,zb);h=q[:,1]+base;return np.column_stack([p+n*(np.reshape(dep,(-1,1))-batter*np.maximum(h-b,0)[:,None]),h]),n
    # 뒤판
    m=max(1,int(L/.5));ss=np.linspace(0,L,m+1)
    for i in range(m):
        q=[(ss[i],np.interp(ss[i],s,zb)-base-.1),(ss[i+1],np.interp(ss[i+1],s,zb)-base-.1),(ss[i+1],np.interp(ss[i+1],s,zt)-base),(ss[i],np.interp(ss[i],s,zt)-base)]
        v,n=spot(q,[-.035]*4);G.quad(*v,'joint',(*n[0],0),.55)
    if style=='concrete': 
        for i in range(m):
            q=[(ss[i],np.interp(ss[i],s,zb)-base-.1),(ss[i+1],np.interp(ss[i+1],s,zb)-base-.1),(ss[i+1],np.interp(ss[i+1],s,zt)-base),(ss[i],np.interp(ss[i],s,zt)-base)]
            v,n=spot(q,[.0]*4);G.quad(*v,'concrete',(*n[0],0),.5,.97+.06*hsh(seed,i))
        return
    band=Polygon(np.vstack([np.column_stack([s,zb-base-.12]),np.column_stack([s,zt-base])[::-1]])).buffer(0)
    shapely.prepare(band);H=(zt-base).max()
    V=[];N=[];T=[];C=[];n0=0
    for ci,c in enumerate(cells(style,L,H,seed)):
        p=Polygon(c)
        if not p.is_valid: p=p.buffer(0)
        if not band.intersects(p): continue
        if not band.contains(p): p=p.intersection(band)
        for g in (p.geoms if hasattr(p,'geoms') else [p]):
            if g.geom_type!='Polygon' or g.area<.006: continue
            r=np.array(g.exterior.coords)[:-1]
            if not g.exterior.is_ccw: r=r[::-1]
            cen=np.array(g.centroid.coords[0])
            d=np.linalg.norm(r-cen,axis=1);keep=np.linalg.norm(r-np.roll(r,1,0),axis=1)>.02;r=r[keep]
            if len(r)<3: continue
            d=np.linalg.norm(r-cen,axis=1)[:,None]+1e-6;gap=.014 if style!='diamond2' else .026
            o=r+(cen-r)*np.minimum(gap/d,.4);k=r+(cen-r)*np.minimum((gap+.05)/d,.6)
            q=hsh(seed,ci);big=min(1.,g.area/.12);pu=.012+.05*q*big
            jj=np.array([hsh(seed,ci,i,3) for i in range(len(r))])
            v,nn=spot(np.vstack([o,k,cen]),np.concatenate([np.full(len(r),-.035),pu+.018*(jj-.5),[pu+.016*big]]))
            m=len(r);t=[]
            for i in range(m):
                j=(i+1)%m;t+=[(i,j,m+j),(i,m+j,m+i),(m+i,m+j,2*m)]
            t=np.array(t);nz=np.zeros_like(v);cr=np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]])
            if (cr[2]@np.array([*nn[-1],0]))<0: t=t[:,::-1];cr=-cr
            for w in range(3): np.add.at(nz,t[:,w],cr)
            nz/=np.linalg.norm(nz,axis=1)[:,None]+1e-9
            V.append(v);N.append(nz);T.append(t+n0);C.append(np.full(len(v),(.80+.36*hsh(seed,ci,11))*tint));n0+=len(v)
    if V: G.add(np.concatenate(V),np.concatenate(N),np.concatenate(T),'stone',np.concatenate(C))

def ribbon(G,pts,z,w,h,mat,off=0.,nrm=None,sub=.6,tint=1.):
    """점들을 따라가는 네모 단면(갓돌·턱·난간대)"""
    pts=np.asarray(pts,float);z=np.broadcast_to(np.asarray(z,float),(len(pts),))
    if nrm is not None: pts=pts+np.asarray(nrm)*off
    for i in range(len(pts)-1): G.obox(pts[i],pts[i+1],w,(z[i],z[i+1]),(z[i]+h,z[i+1]+h),mat,sub,tint*(.96+.08*hsh(i,pts[i][0])))
