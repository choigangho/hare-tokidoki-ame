"""뒷계단에 붙는 그림. 끝 벽의 이끼는 손바닥 모양으로 벗겨져 있다(c2_08)."""
from functools import lru_cache
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
from scipy.ndimage import zoom,gaussian_filter
from science_art import SANS,sign,sheet

BARE = (134,130,120)          # backstairs.py 의 CONC 와 같은 색
WIDE,TALL = 1.40,2.00         # 벽 한 판의 크기 m
DEEP,LEAF,TIP = np.array((47,51,31.)),np.array((92,99,56.)),np.array((143,149,94.))      # 신사 뒷길 숲의 이끼 색에서 시작해 이 벽의 빛에 맞춰 밝혔다
PER = 1000                    # 1m 의 화소 수


def cloud(rng,h,w,cell):
    a = rng.random((h//cell+3,w//cell+3)); return zoom(a,cell,order=3)[:h,:w].clip(0,1)


def palm(h,w,x,y,size):
    """왼손을 벽에 댄 모양. x,y 는 손바닥 가운데."""
    big = Image.new('L',(w,h),0); d = ImageDraw.Draw(big); s = size
    def finger(x0,y0,x1,y1,r):
        a,b = np.array([x+x0*s,y+y0*s]),np.array([x+x1*s,y+y1*s]); q = r*s
        d.line([tuple(a),tuple(b)],fill=255,width=int(q*2)); [d.ellipse([c[0]-q,c[1]-q,c[0]+q,c[1]+q],fill=255) for c in (a,b)]
    d.rounded_rectangle([x-.225*s,y-.21*s,x+.225*s,y+.27*s],radius=.15*s,fill=255)
    for f in ((-.165,-.16,-.225,-.50,.050),(-.055,-.20,-.075,-.62,.054),(.058,-.20,.075,-.585,.052),(.165,-.15,.215,-.44,.044),(-.17,.13,-.40,-.10,.058)): finger(*f)
    return np.asarray(big.filter(ImageFilter.GaussianBlur(2.2)),float)/255


def swell(rng,h,w,size):
    """격자가 드러나지 않는 매끈한 굴곡. 평균 0, 표준편차 1"""
    q = max(1,int(size/4)); a = gaussian_filter(rng.standard_normal((h//q+2,w//q+2)),size/q,mode='wrap'); a = zoom(a,q,order=1)[:h,:w] if q>1 else a[:h,:w]; return (a-a.mean())/a.std()


def fronds(rng,out,cover,rise):
    """잔잎을 어두운 것부터 겹쳐 심는다. 솟은 자리일수록 밝고 길며, 가장자리에서는 드문드문해진다."""
    h,w = cover.shape; im = Image.fromarray(out.clip(0,255).astype('u1')); mark = Image.new('L',(w,h),0); d,e = ImageDraw.Draw(im),ImageDraw.Draw(mark); lean = swell(rng,h,w,22)*1.3
    ys,xs = np.nonzero(cover>.02); share = len(ys)
    for level in range(4):
        pick = rng.integers(0,share,share//(9,12,16,26)[level]); y,x = ys[pick],xs[pick]; keep = (cover[y,x]>rng.uniform(.05,.75,len(pick)))&(rise[y,x]+rng.normal(0,.55,len(pick))>(-9,-.7,.0,.75)[level]); y,x = y[keep],x[keep]
        turn = lean[y,x]+rng.uniform(-1.25,1.25,len(y))-np.pi/2; size = rng.uniform(1.6,4.4,len(y))*PER/1000; tone = (.10,.30,.52,.76)[level]+rng.normal(0,.075,len(y))+.05*rise[y,x]
        for a,b,t,l,k in zip(x,y,turn,size,tone.clip(0,1)):
            c = tuple(int(v) for v in (DEEP+(LEAF-DEEP)*k*2 if k<.5 else LEAF+(TIP-LEAF)*(k*2-1))); u,v = np.cos(t)*l,np.sin(t)*l; d.line([(a,b),(a+u,b+v)],fill=c,width=2 if level<2 else 1); e.line([(a,b),(a+u,b+v)],fill=255,width=2)
            if level>1: d.line([(a+u*.5-v*.3,b+v*.5+u*.3),(a+u*.6,b+v*.6),(a+u*.5+v*.3,b+v*.5-u*.3)],fill=c,width=1)
    return np.asarray(im,float),np.asarray(mark,float)/255


@lru_cache(1)
def growth():
    """그림과 이끼의 높이(m). 높이는 backstairs.py 가 벽을 실제로 도톰하게 할 때 쓴다."""
    h,w = int(TALL*PER),int(WIDE*PER); rng = np.random.default_rng(608); yy,xx = np.mgrid[0:h,0:w]/PER; up = TALL-yy; k = PER/500
    base = np.ones((h,w,3))*BARE; grit = cloud(rng,h,w,int(90*k))*.45+cloud(rng,h,w,int(24*k))*.27+cloud(rng,h,w,int(5*k))*.16+cloud(rng,h,w,2)*.12
    base *= (.86+.28*grit)[...,None]
    # 물이 흘러내린 자국
    run = gaussian_filter(rng.random(w),9*k); run = (run-run.min())/(run.max()-run.min()); base *= (1-.22*(run[None]**3)*np.clip(1.2-up/2.4,0,1))[...,None]
    n = cloud(rng,h,w,int(120*k))*.42+cloud(rng,h,w,int(40*k))*.33+cloud(rng,h,w,int(12*k))*.25
    near = np.exp(-(((xx-.70)/.40)**2+((up-1.17)/.40)**2)**1.5)
    rim = np.minimum(np.minimum(xx,WIDE-xx),TALL-up)
    cover = np.clip((n+.55*near+.42*np.exp(-up/.38)-.60-.5*np.clip(1-rim/.12,0,1)*(up>.35))/.10,0,1)
    hand = palm(h,w,.70*PER,(TALL-1.17)*PER,.205*PER)
    cover *= 1-np.clip((hand*1.25-.14*cloud(rng,h,w,int(7*k))-.05)/.30,0,1)
    rise = swell(rng,h,w,26*k)*.42+swell(rng,h,w,10*k)*.52+swell(rng,h,w,4*k)*.34; body = gaussian_filter(cover,5*k); top = body*(.0095+.0034*rise).clip(.002,.022)*(1-hand)
    # 이끼 밑은 젖어 검고, 둘레에는 푸른 물이 뱄다
    stain = np.clip(gaussian_filter(cover,16*k)-cover*.4,0,1)*(1-cover); shade = np.clip(gaussian_filter(cover,4*k,)*1.25-cover*.6,0,1)
    base *= 1-.30*stain[...,None]*np.array([1.,.55,1.25]); base *= (1-.42*shade)[...,None]; base = base*(1-cover[...,None]*.85)+DEEP*.8*cover[...,None]*.85
    out,_ = fronds(rng,base,cover,rise); hue = swell(rng,h,w,60*k)[...,None]*cover[...,None]
    return Image.fromarray((out*(1+hue*np.array([.06,.03,.02]))).clip(0,255).astype('u1')),top


def moss():
    return growth()[0]


def art():
    return dict(moss=moss(),step=sign('足もと注意',300,92,48,(232,206,92),(44,42,38),SANS),way=sign('釜　場',280,92,50,(226,220,200),(66,74,80),SANS))


def atlas():
    return sheet(art())


if __name__=='__main__':
    import sys
    atlas()[0].save(sys.argv[1],quality=92)
