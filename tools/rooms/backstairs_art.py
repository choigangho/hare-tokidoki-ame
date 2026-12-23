"""뒷계단에 붙는 그림. 끝 벽의 이끼는 손바닥 모양으로 벗겨져 있다(c2_08)."""
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
from scipy.ndimage import zoom,gaussian_filter
from science_art import SANS,sign,sheet

BARE = (134,130,120)          # backstairs.py 의 CONC 와 같은 색
WIDE,TALL = 1.40,2.00         # 벽 한 판의 크기 m
PER = 500                     # 1m 의 화소 수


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


def moss():
    h,w = int(TALL*PER),int(WIDE*PER); rng = np.random.default_rng(608); yy,xx = np.mgrid[0:h,0:w]/PER; up = TALL-yy
    base = np.ones((h,w,3))*BARE; grit = cloud(rng,h,w,90)*.5+cloud(rng,h,w,24)*.3+cloud(rng,h,w,5)*.2
    base *= (.86+.28*grit)[...,None]
    # 물이 흘러내린 자국
    run = gaussian_filter(rng.random(w),9); run = (run-run.min())/(run.max()-run.min()); base *= (1-.22*(run[None]**3)*np.clip(1.2-up/2.4,0,1))[...,None]
    n = cloud(rng,h,w,120)*.42+cloud(rng,h,w,40)*.33+cloud(rng,h,w,12)*.25
    near = np.exp(-(((xx-.70)/.40)**2+((up-1.17)/.40)**2)**1.5)
    rim = np.minimum(np.minimum(xx,WIDE-xx),TALL-up)
    cover = n+.55*near+.42*np.exp(-up/.38)-.60-.5*np.clip(1-rim/.12,0,1)*(up>.35)
    m = np.clip(cover/.10,0,1)
    hand = palm(h,w,.70*PER,(TALL-1.17)*PER,.205*PER)
    fray = np.clip(hand*1.25-.30*cloud(rng,h,w,7),0,1); m = m*(1-.96*np.clip((fray-.12)/.45,0,1))
    fuzz = cloud(rng,h,w,4); deep = cloud(rng,h,w,30)
    green = np.stack([44+34*deep+24*fuzz,58+32*deep+24*fuzz,40+20*deep+16*fuzz],-1)
    # 도톰한 가장자리의 그늘
    edge = np.clip(gaussian_filter(m,3.5)-m,0,1); base *= (1-.55*edge)[...,None]
    out = base*(1-m[...,None])+green*m[...,None]*(.80+.35*np.clip(gaussian_filter(m,5),0,1))[...,None]
    return Image.fromarray(out.clip(0,255).astype('u1'))


def art():
    return dict(moss=moss(),step=sign('足もと注意',300,92,48,(232,206,92),(44,42,38),SANS),way=sign('釜　場',280,92,50,(226,220,200),(66,74,80),SANS))


def atlas():
    return sheet(art())


if __name__=='__main__':
    import sys
    atlas()[0].save(sys.argv[1],quality=92)
