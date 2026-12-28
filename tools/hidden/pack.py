"""구운 빛을 붙여 웹 페이지가 읽을 묶음(lane.bin)으로 싼다.  python3 pack.py 광선수 나갈폴더"""
import sys,json,pickle,struct,subprocess,numpy as np,gzip,os
g,gates,lamps,W,SP,M,al=pickle.load(open('/tmp/w/scene.pkl','rb'));rays=int(sys.argv[1]);out=sys.argv[2]
V,N,T,mat,C=g;names=list(M);base=np.array([M[n] for n in names])
# 같은 자리, 같은 방향, 같은 재료인 점은 하나로 붙여 빛이 이어지게 한다
key=np.column_stack([np.round(V*500),np.round(N*12),mat,np.round(C*40)]).astype('i4');_,first,inv=np.unique(np.ascontiguousarray(key).view([('',key.dtype)]*key.shape[1]).ravel(),return_index=True,return_inverse=True)
V,N,mat,C=V[first],N[first],mat[first],C[first];T=inv.reshape(-1)[T];T=T[(T[:,0]!=T[:,1])&(T[:,1]!=T[:,2])&(T[:,0]!=T[:,2])]
nb=len(V)
# 문도 함께 굽는다
off=[]
for q in gates: a=q['geo'];off.append((len(V),len(a[0]),len(T),len(a[2])));T=np.vstack([T,a[2]+len(V)]);V=np.vstack([V,a[0]]);N=np.vstack([N,a[1]]);mat=np.concatenate([mat,a[3]]);C=np.concatenate([C,a[4]])
A=np.clip(base[mat]*C[:,None],0,.95);leaf=np.isin(mat,[names.index('leaf'),names.index('leaf2')])
with open('/tmp/w/in.bin','wb') as f:
    f.write(struct.pack('iii',len(V),len(T),len(lamps)))
    for a,t in ((V,'f4'),(N,'f4'),(A,'f4'),(leaf,'u1'),(T,'i4'),(np.array(lamps),'f4')): f.write(np.ascontiguousarray(a,t).tobytes())
subprocess.check_call(['/tmp/w/bake','/tmp/w/in.bin','/tmp/w/out.bin',str(rays)])
L=np.fromfile('/tmp/w/out.bin','f4').reshape(-1,3)
# 이웃 정점과 섞어 잡티를 줄인다
import scipy.sparse as sp
e=np.concatenate([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]);e=np.vstack([e,e[:,::-1]]);k=(N[e[:,0]]*N[e[:,1]]).sum(1)>.8;e=e[k];S=sp.csr_matrix((np.full(len(e),.5),(e[:,0],e[:,1])),(len(V),len(V)))+sp.eye(len(V))
d=np.asarray(S.sum(1)).ravel()
for _ in range(2): L=(S@L)/d[:,None]
lit=mat==names.index('lamp');L[lit]=2.6
q=np.clip(np.sqrt(np.clip(L,0,4)/4)*255,0,255).astype('u1')
# 정점 16바이트: 자리 6, 재료 1, 농담 1, 법선 3, 빛 3, 빈칸 2
far=np.abs(V).max(1)>119
lo=np.array([-20.,-24,-14]);hi=np.array([70.,78,40]);inb=np.all((V>=lo)&(V<=hi),1)
order=np.argsort(~inb[T].all(1),kind='stable');
def tris(T,a,b):  # 보는 거리로 나눠 그리려고 12m 칸으로 묶는다
    c=V[T].mean(1);key=np.floor((c[:,0]+400)/12)*1000+np.floor((c[:,1]+900)/12);return T[np.argsort(key,kind='stable')]
main=T[:off[0][2]];near=main[inb[main].all(1)];farT=main[~inb[main].all(1)]
def pack(tr,flt=False):
    c=V[tr].mean(1);kx=np.floor((c[:,0]+24)/13).astype(int);ky=np.floor((c[:,1]+30)/13).astype(int);key=kx*100+ky if not flt else kx*0
    out=[]
    for k in np.unique(key):
        t=tr[key==k];u,inv=np.unique(t,return_inverse=True);out.append((u,inv.reshape(-1,3)))
    return out
blob=[];chunks=[];pos=0
def put(a):
    global pos
    b=a.tobytes();b+=b'\0'*((-len(b))%4);blob.append(b);r=pos;pos+=len(b);return r
def write(u,t,flt=False):
    p=V[u]
    P=put(p.astype('<f4')) if flt else put(np.round((p-lo)/(hi-lo)*65535).astype('<u2'))
    n=put(np.round(np.clip(N[u],-1,1)*127).astype('i1'));m=put(mat[u].astype('u1'));c=put(np.clip(C[u]*128,0,255).astype('u1'));l=put(q[u]);i=put(t.astype('<u4') if len(u)>65535 else t.astype('<u2'))
    return dict(p=P,n=n,m=m,c=c,l=l,i=i,nv=len(u),nt=len(t),wide=bool(len(u)>65535),flt=flt,leaf=False)
for u,t in pack(near): chunks.append(write(u,t))
for u,t in pack(farT,True): chunks.append(write(u,t,True))
doors=[]
for gt,(v0,vn,t0,tn) in zip(gates,off): doors.append(dict(name=gt['name'],p=[float(x) for x in gt['p']],q=[float(x) for x in gt['q']],h=gt['h'],mesh=write(np.arange(v0,v0+vn),T[t0:t0+tn]-v0,True)))
# 걷는 바닥: 칸마다 층 수, 이어서 높이·천장(cm+200)·문
cnt=np.array([len(c) for c in W['cells']],'u1');fl=[x for c in W['cells'] for x in c];fz=np.array([round(x[0]*100)+200 for x in fl],'<u2');fc=np.array([min(6000,round(x[1]*100)+200) for x in fl],'<u2');fg=np.array([x[2] for x in fl],'u1')
# 어두운 자리에서 눈이 익는 정도: 둘레 1.6m 안 구운 빛의 가운데값으로 정한다
from scipy.spatial import cKDTree
nb_=np.where(inb&~lit)[0];vk=np.floor(V[nb_]/.35).astype(int);_,fi=np.unique(vk,axis=0,return_index=True);sv=nb_[fi];tr=cKDTree(V[sv]);lum=L[sv]@np.array([.3,.55,.15])
ci=np.repeat(np.arange(len(cnt)),cnt);px=np.column_stack([W['x0']+(ci%W['nx']+.5)*W['S'],W['y0']+(ci//W['nx']+.5)*W['S'],np.array([x[0] for x in fl])+1.1])
dd,ii=tr.query(px,k=48,distance_upper_bound=1.6,workers=-1);lv=np.where(np.isfinite(dd),np.append(lum,np.nan)[np.minimum(ii,len(lum))],np.nan);lm=np.nan_to_num(np.nanmedian(lv,1),nan=1.)
fe=np.clip(np.clip(.62*(.55/np.maximum(lm,1e-3))**.72,.62,5.)*20,0,255).astype('u1')
w=dict(x0=W['x0'],y0=W['y0'],S=W['S'],nx=W['nx'],ny=W['ny'],cnt=put(cnt),z=put(fz),c=put(fc),g=put(fg),e=put(fe),n=len(fl))
water=[]
h=json.dumps(dict(lo=lo.tolist(),hi=hi.tolist(),mats=[M[n] for n in names],names=names,chunks=chunks,doors=doors,walk=w,spots=[dict(name=n,p=p,d=d) for n,p,d in SP]),ensure_ascii=False).encode();h+=b' '*((-len(h))%4)
raw=struct.pack('<4sI',b'LANE',len(h))+h+b''.join(blob);os.makedirs(out,exist_ok=True)
open(out+'/lane.bin','wb').write(gzip.compress(raw,9));print('정점',len(V),'삼각형',len(T),'묶음',len(raw)//1024,'KB 압축',os.path.getsize(out+'/lane.bin')//1024,'KB')
