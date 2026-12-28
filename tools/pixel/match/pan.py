"""배경이 옮겨 간 만큼을 잰다(카메라가 도는 샷): python3 pan.py h030 165-189"""
import sys,numpy as np
from where import WORK
from PIL import Image
def load(c,n): return np.asarray(Image.open(WORK/f'f/{c}/{n:04d}.png').convert('L')).astype(np.float32)[4:200]   # 자막 위만
def step(a,b,R=22,V=8):
    # 배경이 옮겨 간 만큼(가운데값 오차가 가장 작은 어긋남)
    best=(1e9,0,0); a2,b2=a[::2,::2],b[::2,::2]; H,W=a2.shape
    def err(p,q,dx,dy,R,V): h,w=p.shape; return np.percentile(np.abs(p[V:h-V,R:w-R]-q[V+dy:h-V+dy,R+dx:w-R+dx]),42)
    for dx in range(-R//2,R//2+1):
        for dy in range(-V//2,V//2+1):
            e=err(a2,b2,dx,dy,R//2,V//2)
            if e<best[0]: best=(e,dx,dy)
    x0,y0=best[1]*2,best[2]*2; best=(1e9,0,0)
    for dx in range(x0-2,x0+3):
        for dy in range(y0-2,y0+3):
            e=err(a,b,dx,dy,R+3,V+3)
            if e<best[0]: best=(e,dx,dy)
    return best
def pans(c,s,e):
    P={s:(0,0)}; a=load(c,s)
    for n in range(s+1,e+1): b=load(c,n); r=step(a,b); P[n]=(P[n-1][0]+r[1],P[n-1][1]+r[2]); a=b
    return P
if __name__=='__main__':
    for q in sys.argv[2:]:
        s,e=map(int,q.split('-')); P=pans(sys.argv[1],s,e); print(q,{k:v for k,v in P.items()})
