"""째려보는 눈 텍스처: python3 glare_eye.py <원래 EyeIris.png> <원래 EyeWhite.png> <나갈 폴더>"""
import sys, numpy as np
from PIL import Image, ImageDraw
I,Wp,D=sys.argv[1:4]; D=D.rstrip('/')+'/'
a=np.array(Image.open(I).convert('RGBA')); rng=np.random.default_rng(3)
K=2; W,H=1024*K,512*K; Y,X=np.mgrid[0:H,0:W].astype(float); out=np.zeros((H,W,4))
for side in (0,512):
    x0,y0,x1,y1=Image.fromarray(a[:,side:side+512,3]).getbbox(); ox,oy=(x1-x0)/2*K,(y1-y0)/2*K; cx,cy=(side+(x0+x1)/2)*K,(y0+y1)/2*K+oy*.06; rx,ry=ox*.66,oy*.64
    dx,dy=(X-cx)/rx,(Y-cy)/ry; r=np.hypot(dx,dy); th=np.arctan2(dy,dx); ns=0
    for n in (60,130): q=rng.random(n); ns=ns+np.interp(th,np.linspace(-np.pi,np.pi,n+1),np.r_[q,q[:1]])/2
    v=.10+.16*ns*np.clip((r-.3)/.3,0,1); v*=1-.4*np.clip(-dy,0,1); v=np.where(r>.74,v*np.clip((1-r)/.26,0,1)**1.2+.01,v); v=np.where(r<.24,.006,v); al=np.clip((1-r)*min(rx,ry)/2,0,1)
    out[...,:3]=np.where((al>0)[...,None],v[...,None]*np.array([1,.93,.9]),out[...,:3]); out[...,3]=np.maximum(out[...,3],al)
Image.fromarray((np.clip(out,0,1)*255).astype('uint8')).resize((1024,512),Image.LANCZOS).save(D+'glare_iris.png')
w=Image.open(Wp).convert('RGBA').resize((2048,1024)); w0=w.split()[3]; g=np.array(w).astype(float); g[...,:3]*=np.array([.90,.885,.87])
w=Image.fromarray(g.astype('uint8')); d=ImageDraw.Draw(w,'RGBA')
for _ in range(90):
    x,y=rng.uniform(0,2048),rng.uniform(430,860); t=rng.choice([0,np.pi])+rng.normal(0,.4)
    for k in range(rng.integers(10,28)):
        nx,ny=x+9*np.cos(t),y+9*np.sin(t); t+=rng.normal(0,.28); d.line([x,y,nx,ny],fill=(165,60,55,int(95*(1-k/28))),width=3); x,y=nx,ny
w.putalpha(w0); w.resize((1024,512),Image.LANCZOS).save(D+'glare_white.png')
