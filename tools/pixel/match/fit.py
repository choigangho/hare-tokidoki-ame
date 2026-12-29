"""ann.py 의 자리에 맞는 카메라와 자세를 풀어 plays/frozen.json 으로 낸다. 겹친 뼈대 그림은 작업 폴더에 남는다."""
import json,sys,os,numpy as np
from where import WORK,HERE,ROOT
from ann import N,F,uniq
R={k:np.array(v) for k,v in json.load(open(HERE/'rest.json')).items()}
S=67.;D=15.;FO=S*D;YH=147.;H=(231-YH)/S;CX=249.
def rx(a): c,s=np.cos(a),np.sin(a);o=np.zeros_like(a);i=o+1;return np.stack([np.stack([i,o,o],-1),np.stack([o,c,-s],-1),np.stack([o,s,c],-1)],-2)
def ry(a): c,s=np.cos(a),np.sin(a);o=np.zeros_like(a);i=o+1;return np.stack([np.stack([c,o,s],-1),np.stack([o,i,o],-1),np.stack([-s,o,c],-1)],-2)
def rz(a): c,s=np.cos(a),np.sin(a);o=np.zeros_like(a);i=o+1;return np.stack([np.stack([c,-s,o],-1),np.stack([s,c,o],-1),np.stack([o,o,i],-1)],-2)
def eu(v): return ry(v[...,1])@rx(v[...,0])@rz(v[...,2])          # Godot from_euler(YXZ)
def ap(M,v): return np.einsum('...ij,...j->...i',M,v)
# 변수 40개: 뿌리xz 방향 골반높이 rot.x rot.z spine3 head3 lh3 rh3 lf3 rf3(발은 세계 자리) le3 re3 lk3 rk3 lt2 rt2
IX=dict(X=0,Z=1,yaw=2,hy=3,rot=slice(4,6),sp=slice(6,9),hd=slice(9,12),lh=slice(12,15),rh=slice(15,18),lf=slice(18,21),rf=slice(21,24),le=slice(24,27),re=slice(27,30),lk=slice(30,33),rk=slice(33,36),lt=slice(36,38),rt=slice(38,40))
C=np.array([0,1.44,-.03])
def ln(v): return np.linalg.norm(v,axis=-1,keepdims=True)
def limb(a,b,c,fr,to,pole):
    one=np.linalg.norm(R[a]-R[b]);two=np.linalg.norm(R[b]-R[c]);w=to-fr;L=ln(w);far=np.clip(L,abs(one-two)+.02,one+two-.003);w=w/np.maximum(L,1e-6)
    s=pole-w*(pole*w).sum(-1,keepdims=True);s=s/np.maximum(ln(s),1e-4);c1=np.clip((one**2+far**2-two**2)/(2*one*far),-1,1)
    return fr+w*one*c1+s*one*np.sqrt(np.maximum(0,1-c1**2)),fr+w*far,np.maximum(0,L[...,0]-(one+two-.01))
def fk(p, *, foot_roll=None):
    g=lambda k:p[...,IX[k]]
    z=np.zeros_like(p[...,0]); W=ry(g('yaw')); rot=g('rot'); T=W@eu(np.stack([rot[...,0],z,rot[...,1]],-1))
    o={}; pos=np.stack([g('X'),g('hy'),g('Z')],-1); o['pel']=pos; last='pelvis'; sp=g('sp'); M=T
    for k,b in enumerate(['spine_01','spine_02','spine_03']):
        pos=pos+ap(M,R[b]-R[last]); M=T@eu(sp*(k+1)/3); last=b
    ch=M; s3=pos; heart=s3+ap(ch,C-R['spine_03'])
    nk=s3+ap(ch,R['neck_01']-R['spine_03']); f=eu(g('hd')); 
    hp=nk+ap(ch@eu(g('hd')*.45),R['Head']-R['neck_01']); o['nk']=nk; o['hd']=hp+ap(ch@f,np.array([0,.10,.02])); o['ch']=ch; o['T']=T
    o['pv']=pos*0+o['pel']+ap(T,np.array([0,.03,.03]))
    o['over']=[]
    for l,q in (('l',1.),('r',-1.)):
        U=l.upper(); h=g(l+'h'); lift=np.clip((h[...,1]+.05)*.5,-.12,.45); push=np.clip(h[...,2]*.45,-.25,.4)
        cl=s3+ap(ch,R['clavicle_'+l]-R['spine_03']); sh=cl+ap(ch@eu(np.stack([z,-push*q,lift*q],-1)),R['upperarm_'+l]-R['clavicle_'+l])
        e,w,ov=limb('upperarm_'+l,'lowerarm_'+l,'hand_'+l,sh,heart+ap(ch,h),ap(ch,g(l+'e'))); o['over'].append(ov)
        o['s'+U]=sh;o['e'+U]=e;o['h'+U]=w+.07*(w-e)/np.maximum(ln(w-e),1e-4)
        t=g(l+'t')
        # 기존 40개 변수로 풀 때는 발의 세 번째 축이 0이다. 재생본은 세 축을 모두 쓴다.
        roll = z if foot_roll is None else foot_roll[..., 0 if l == 'l' else 1]
        tw=W@eu(np.stack([t[...,0],t[...,1],roll],-1))
        an=R['foot_'+l]*np.array([0,1,1]); foot=g(l+'f')
        th=o['pel']+ap(T,R['thigh_'+l]-R['pelvis']); k,a,ov=limb('thigh_'+l,'calf_'+l,'foot_'+l,th,foot+ap(tw,an),ap(T,g(l+'k'))); o['over'].append(ov)
        o['k'+U]=k;o['a'+U]=a;o['t'+U]=a+ap(tw,R['ball_'+l]*np.array([0,1,1])-an+np.array([0,0,.05])); o['hip'+U]=th
    return o
def pj(v): d=D-v[...,2]; return np.stack([CX+FO*v[...,0]/d,YH-FO*(v[...,1]-H)/d],-1)
KP=['hd','nk','sL','eL','hL','sR','eR','hR','pv','kL','aL','kR','aR','tL','tR']
WT=dict(hd=1.2,nk=1.,sL=.8,sR=.8,pv=.8,eL=.9,eR=.9,hL=1.2,hR=1.2,kL=1,kR=1,aL=1.3,aR=1.3,tL=.5,tR=.5)
SIG=np.array([1,.5,1.2,.25,.3,.2,.4,.45,.25,.35,.5,.25,.3,.35,.3,.3,.35,.3,1,.25,.5,1,.25,.5,.5,.5,.5,.5,.5,.5,.25,.3,.3,.25,.3,.3,.45,.35,.45,.35])
def prior(n,yaw):
    m=np.zeros((n,40)); m[:,2]=yaw; m[:,3]=.86; m[:,12:15]=[.25,-.4,.15]; m[:,15:18]=[-.25,-.4,.15]; m[:,24:27]=[.5,-.4,-1]; m[:,27:30]=[-.5,-.4,-1]; m[:,30:33]=[.15,0,1]; m[:,33:36]=[-.15,0,1]; return m
def solve(A,air,flat=0.,it=60,extra=None,zs=.12,*,clock=None,project=pj,seed=None):
    fr=sorted(A); n=len(fr); t=np.array([uniq(f) for f in fr])/24. if clock is None else clock
    T=np.full((n,len(KP),2),np.nan)
    for i,f in enumerate(fr):
        for j,k in enumerate(KP):
            if k in A[f]: T[i,j]=A[f][k]
    WW=np.array([WT[k] for k in KP])[None,:,None]/1.3; ok=~np.isnan(T); T0=np.where(ok,T,0)
    cy=np.radians([A[f]['cy'] for f in fr]);py=np.radians([A[f]['py'] for f in fr])
    if clock is not None: py=np.unwrap(py)
    m=prior(n,py); x=m.copy()
    for i,f in enumerate(fr):
        if seed is not None:
            seed(i,A[f],x[i])
            continue
        a=A[f]; x[i,0]=(a['pv'][0]-CX)/S
        for k,s in (('aL',18),('aR',21)):
            x[i,s]=(a[k][0]-CX)/S
    if extra is not None: m,x=extra(fr,m,x)
    G=np.array([[0. if (f,s) in air else 1. for s in 'LR'] for f in fr])
    # 근접 샷에서 머리 중심 하나로 목의 회전, 손이 안 보일 때 어깨의
    # 회전까지 추론하면 관절이 뒤집힌다. 관측이 없는 자유도는 중립에 둔다.
    if clock is not None:
        weight=np.zeros((n,40))
        weight[:,4:9]=[4,9,4,5,8]
        weight[:,9:12]=[35,24,40]
        for i,f in enumerate(fr):
            for j,side in enumerate("LR"):
                if "h"+side not in A[f]:
                    weight[i,12+3*j:15+3*j]=10
    def res(x):              # (…,n,40) -> (…,n,k) 프레임 안에서만 정해지는 것
        o=fk(x); Q=np.stack([project(o[k]) for k in KP],-2); r=[((Q-T0)*ok*WW).reshape(*x.shape[:-1],-1)]
        c=o['ch'][...,:,2]; a=np.arctan2(c[...,0],c[...,2]) ; r.append((np.sin((a-cy)/2)*2/.2)[...,None]*np.clip(ln(c[...,[0,2]]),0,1)); r.append((np.sin((x[...,2]-py)/2)*2/.2)[...,None])
        d=(x-m)/SIG; d[...,[0,1,2,18,21]]*=.02; d[...,[20,23]]*=.5; d[...,[19,22]]*=.05; r.append(d*.55)
        for s,k in enumerate('LR'):
            fy=x[...,19+3*s]; r.append((fy*G[:,s]/.012)[...,None]); r.append((np.minimum(0,fy)/.01)[...,None]); r.append((np.minimum(0,o['t'+k][...,1]-.0)/.02)[...,None])
        for v in o['over']: r.append((v/.01)[...,None])
        for k in ('hL','hR','kL','kR','hd'): r.append((np.minimum(0,o[k][...,1]-.05)/.02)[...,None])
        r.append((np.minimum(0,o['pel'][...,1]-.12)/.02)[...,None])
        if clock is not None: r.append((x-m)*weight)
        return np.concatenate(r,-1)
    # 시간: 이차 차분 + 깊이 일차 차분
    K=[]; 
    acc=SIG*np.array([1]*40)*30.; acc[[0,1,18,20,21,23]]=22.; acc[[19,22]]=22.; acc[2]=60.
    for i in range(1,n-1):
        a,b=t[i]-t[i-1],t[i+1]-t[i]; w=np.zeros(n); w[i-1]=2/(a*(a+b));w[i]=-2/(a*b);w[i+1]=2/(b*(a+b)); K.append((w*np.sqrt((a+b)/2*12),acc))
    B1=np.zeros((n-1,n)); 
    for i in range(n-1): B1[i,i]=-1;B1[i,i+1]=1
    A2=np.array([k[0] for k in K]).reshape(-1,n)
    vs=np.full(40,np.inf); vs[[1]]=zs; vs[[20,23]]=zs; vs[:]=np.where(np.isinf(vs),SIG*1.2,vs); vs[[0,18,21]]=1.5; vs[2]=1.
    # 디딘 발은 미끄러지지 않게
    I=np.eye(n*40); 
    HS=np.zeros((n*40,n*40))
    for j in range(40):
        q=A2.T@A2/acc[j]**2+B1.T@B1/vs[j]**2; HS[j::40,j::40]+=q
    for s in range(2):
        for i in range(n-1):
            ankle='a'+'LR'[s]
            if ankle not in A[fr[i]] or ankle not in A[fr[i+1]]: continue
            if G[i,s] and G[i+1,s] and np.hypot(*(np.array(A[fr[i]]['a'+'LR'[s]])-A[fr[i+1]]['a'+'LR'[s]]))<4:
                for j in (18+3*s,20+3*s):
                    v=np.zeros(n*40);v[i*40+j]=-1;v[(i+1)*40+j]=1; a=np.flatnonzero(v); HS[np.ix_(a,a)]+=np.outer(v[a],v[a])/.02**2
    lam=1e-2; cost=lambda x:(res(x)**2).sum()+x.ravel()@HS@x.ravel(); c=cost(x)
    for k in range(it):
        r=res(x); h=1e-5; X=x[None]+h*np.eye(40)[:,None,:]; J=(res(X)-r)/h      # 40,n,k
        HH=HS.copy(); gg=HS@x.ravel()
        for i in range(n):
            Ji=J[:,i]; HH[i*40:i*40+40,i*40:i*40+40]+=Ji@Ji.T; gg[i*40:i*40+40]+=Ji@r[i]
        for _ in range(8):
            d=np.linalg.solve(HH+lam*np.diag(np.diag(HH)),-gg).reshape(n,40); c2=cost(x+d)
            if c2<c: x=x+d; dc=c-c2; c=c2; lam=max(lam/4,1e-7); break
            lam*=5
        else: break
        if dc<1e-3*c/100: break
    o=fk(x); Q=np.stack([project(o[k]) for k in KP],-2); e=np.linalg.norm(np.where(ok,Q-T0,np.nan),axis=-1)
    return fr,t,x,o,e
def report(name,fr,e):
    print(name,'평균 %.2f px (%.1f cm), 최대 %.1f'%(np.nanmean(e),np.nanmean(e)/S*100,np.nanmax(e)))
    print('  관절별',{k:round(float(np.nanmean(e[:,j])),1) for j,k in enumerate(KP) if not np.all(np.isnan(e[:,j]))})
    print('  프레임별',{f:round(float(np.nanmean(e[i])),1) for i,f in enumerate(fr)})
def pchip(t,y,u):
    h=np.diff(t)[:,None]; d=np.diff(y,axis=0)/h; m=np.zeros_like(y); m[0]=d[0];m[-1]=d[-1]
    w1=2*h[1:]+h[:-1];w2=h[1:]+2*h[:-1]; same=d[1:]*d[:-1]>0
    with np.errstate(all='ignore'): m[1:-1]=np.where(same,(w1+w2)/(w1/d[:-1]+w2/d[1:]),0)
    i=np.clip(np.searchsorted(t,u,'right')-1,0,len(t)-2); H1=h[i]; s=((u-t[i])[:,None])/H1
    return (2*s**3-3*s**2+1)*y[i]+(s**3-2*s**2+s)*H1*m[i]+(-2*s**3+3*s**2)*y[i+1]+(s**3-s**2)*H1*m[i+1]
def pose(x):
    X,Z,yaw=x[:,0],x[:,1],x[:,2]; r=[]
    for i in range(len(x)):
        q=x[i]; c,s=np.cos(-yaw[i]),np.sin(-yaw[i]); p=np.zeros(48)
        p[1]=q[3];p[3]=q[4];p[5]=q[5];p[6:9]=q[6:9];p[9:12]=q[9:12];p[12:18]=q[12:18];p[24:30]=q[24:30];p[30:36]=q[30:36]
        for a,b in ((18,18),(21,21)):
            dx,dz=q[a]-X[i],q[a+2]-Z[i]; p[b]=c*dx+s*dz;p[b+1]=q[a+1];p[b+2]=-s*dx+c*dz
        p[36:38]=q[36:38];p[39:41]=q[38:40];p[43]=1.
        r.append([round(float(v),4) for v in [X[i],Z[i],yaw[i],*p]])
    return r

if __name__=='__main__':
    an={(82,'L'),(83,'L'),(79,'L')}|{(f,'R') for f in (94,95,97,99,102)}|{(122,'R'),(124,'R')}
    af={(72,'L'),(74,'L')}|{(f,'L') for f in (87,88,89,112,114,117,119,122,124)}|{(f,'R') for f in (102,104,107,117,119,122,124)}
    def low(fr,m,x):
        for i,f in enumerate(fr):
            if f>=104:
                b={104:.6,107:1.,109:1.2,112:1.2,114:1.2,117:1.1,119:1.1,122:.2,124:.1}[f]
                m[i,4]=b*.55; m[i,6]=b*.5; m[i,3]={104:.72,107:.75,109:.75,112:.65,114:.6,117:.5,119:.42,122:.25,124:.22}[f]; x[i,3:7]=m[i,3:7]
                m[i,9]=-.4 if f<122 else 0.
        return m,x
    rn=solve(N,an); report('나기',rn[0],rn[4]); rf=solve(F,af,extra=low); report('상대',rf[0],rf[4])
    np.savez(WORK/'fit.npz',fr=rn[0],t=rn[1],n=rn[2],f=rf[2])
    from PIL import Image,ImageDraw
    def draw(d,o,i,col,x0,y0,k):
        q={a:(pj(o[a][i])-[x0,y0])*k for a in KP+['hipL','hipR','pel']}
        for a,b,c in [('hd','nk',2),('nk','sL',1),('nk','sR',0),('sL','eL',1),('eL','hL',1),('sR','eR',0),('eR','hR',0),('nk','pel',2),('hipL','kL',1),('kL','aL',1),('aL','tL',1),('hipR','kR',0),('kR','aR',0),('aR','tR',0),('hipL','hipR',2)]:
            d.line([tuple(q[a]),tuple(q[b])],fill=col[c],width=3)
        r=6.5*k;d.ellipse([q['hd'][0]-r,q['hd'][1]-r,q['hd'][0]+r,q['hd'][1]+r],outline=col[2],width=2)
    for pg in range(3):
        fs=rn[0][pg*10:pg*10+10]; k=4;box=(88,108,280,240);w,h=(box[2]-box[0])*k,(box[3]-box[1])*k;sh=Image.new('RGB',(w*3,h*4))
        for j,f in enumerate(fs):
            im=Image.open(WORK/f'f/h030/{f:04d}.png').convert('RGB').crop(box).resize((w,h),3);d=ImageDraw.Draw(im);i=pg*10+j
            draw(d,rn[3],i,[(255,60,60),(0,230,255),(255,255,0)],box[0],box[1],k); draw(d,rf[3],i,[(255,120,0),(60,255,60),(255,0,255)],box[0],box[1],k); d.text((4,4),f'#{f}',fill=(255,0,0)); sh.paste(im,((j%3)*w,(j//3)*h))
        sh.save(WORK/f'ov{pg}.png')
    # 24fps 로 펴서 내보낸다
    u=np.arange(0,uniq(124)+1)/24.; out={'fps':24,'eye':[0,round(H,4),D],'look':[0,round(H+(147-141)/FO*D,4),0],'fov':round(float(np.degrees(2*np.arctan(141/FO))),3)}
    out['n']=pose(pchip(rn[1],rn[2],u)); out['f']=pose(pchip(rf[1],rf[2],u))
    json.dump(out,open(ROOT/'game/pixel/move/plays/frozen.json','w'),separators=(',',':'))
