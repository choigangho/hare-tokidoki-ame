"""빈집에 남은 종이와 그림. 모두 지어낸 것이다."""
import numpy as np
from PIL import Image,ImageDraw
from science_art import SANS,THIN,MINCHO,font,center,sign,paper,sheet

rng = np.random.default_rng(31)


def aged(im,tone=(.93,.84,.66),stain=.35):
    """볕과 습기에 누렇게 뜬 종이"""
    a = np.asarray(im.convert('RGB'),float); h,w = a.shape[:2]; blot = np.zeros((h,w))
    for k in range(5):           # 큰 얼룩에 잔 굴곡을 겹쳐 물이 번진 가장자리처럼 만든다
        n = 2<<k; grid = Image.fromarray((rng.random((n+1,n+1))*255).astype('u1')); blot += np.asarray(grid.resize((w,h),Image.BICUBIC),float)/255*.5**k
    y,x = np.mgrid[0:h,0:w]; near = np.minimum(np.minimum(x,w-x)/w,np.minimum(y,h-y)/h); d = blot/1.94+.22*np.exp(-near/.07)-.66
    wet = 1/(1+np.exp(-d/.012)); ring = np.exp(-(d/.010)**2); dust = np.asarray(Image.fromarray((rng.random((h//3+1,w//3+1))*255).astype('u1')).resize((w,h),Image.BILINEAR),float)/255
    return Image.fromarray((a*tone*(1-stain*(.32*wet+.38*ring+.10*dust)[...,None]*[.35,.55,.85])).clip(0,255).astype('u1'))


def calendar():
    """열두 해 전 삼월에서 넘기지 않은 달력"""
    w,h = 300,420; im = paper(w,h,(238,234,222)); d = ImageDraw.Draw(im); d.text((24,34),'3月',font=font(56),fill=(56,54,56)); d.text((176,66),'弥生',font=font(30,MINCHO),fill=(110,100,92))
    for i,t in enumerate('日月火水木金土'): d.text((26+i*37,122),t,font=font(17),fill=(176,70,64) if i==0 else (80,82,88))
    for n in range(1,32):
        i = n+5; x,y = 26+(i%7)*37,154+(i//7)*42; d.text((x,y),str(n),font=font(19,THIN),fill=(176,70,64) if i%7==0 else (62,64,70))
        if n<=14: d.line([(x-3,y+22),(x+22,y+2)],fill=(70,80,120),width=2)
        if n==15: d.ellipse([x-7,y-5,x+28,y+28],outline=(196,84,76),width=2)
    return aged(im)


def news(seed):
    """이불장 바닥과 다다미 밑에 깔던 신문. 글자 모양만 흉내 내고 뜻은 없다."""
    q = np.random.default_rng(seed); w,h = 420,560; im = paper(w,h,(226,220,202)); d = ImageDraw.Draw(im); ink = (84,80,76)
    d.rectangle([w-62,16,w-18,190],outline=ink,width=2)
    for i,t in enumerate('朝霧日報'): d.text((w-56,22+i*40),t,font=font(32,MINCHO),fill=(50,48,46))
    head = ('長雨やむ','畑に朝顔','渡船の新時刻')[seed%3]
    for i,t in enumerate(head): d.text((w-104,20+i*31),t,font=font(27,MINCHO),fill=(48,46,44))
    kana = 'のにをはがとでもたしてるいあめそらまちさかみち雨坂町朝夕海山道家花'
    for row in range(5):
        y0 = 20+row*108; d.line([(16,y0-6),(w-112 if row<2 else w-18,y0-6)],fill=(150,144,132),width=1)
        for x in range(18,(w-124) if row<2 else w-24,13):
            if 250<y0<420 and 40<x<190: continue
            for y in range(y0,y0+int(q.integers(60,98)),10): d.text((x,y),kana[int(q.integers(len(kana)))],font=font(10,MINCHO),fill=ink)
    d.rectangle([40,240,196,440],fill=(150,146,136)); g = np.asarray(im).copy(); y,x = np.mgrid[0:200,0:156]; v = 168-70*(y>120+18*np.sin(x/23))-30*(y>160+9*np.sin(x/11)); g[240:440,40:196] = (v+q.normal(0,9,v.shape))[...,None]
    return aged(Image.fromarray(g.clip(0,255).astype('u1')),stain=.55)


def fusuma(seed):
    """먹빛 산과 물안개를 찍은 맹장지 종이. 아래쪽은 손때와 습기로 얼룩졌다."""
    q = np.random.default_rng(seed); w,h = 360,700; y,x = np.mgrid[0:h,0:w]; a = np.ones((h,w,3))*(214,204,178)
    for k,(base,amp,dark) in enumerate(((330,40,.10),(390,26,.14),(450,16,.10))):
        line = base+amp*np.sin(x/(70+18*k)+seed+k)+amp*.45*np.sin(x/(27+5*k)+k*2.1); a *= 1-(dark*np.exp(-((y-line).clip(0))/70)*(y>line))[...,None]*[1.,.9,.86]
    fiber = q.normal(0,1,(h,w)); a += 3*fiber[...,None]
    im = Image.fromarray(a.clip(0,255).astype('u1')); d = ImageDraw.Draw(im)
    for k in range(40): x0,y0 = q.integers(0,w),q.integers(0,h); d.line([(x0,y0),(x0+q.integers(-14,14),y0+q.integers(-9,9))],fill=(196,184,154))
    a = np.asarray(im,float)*(1-.28*np.exp(-(h-y)/60)[...,None]*[.5,.75,1.]); a *= 1-.16*np.exp(-np.hypot(x-(w-30 if seed%2 else 30),(y-370)*.6)/42)[...,None]*[.6,.8,1.]
    return aged(Image.fromarray(a.clip(0,255).astype('u1')),(.95,.90,.78),.30)


def heights():
    """기둥에 연필로 그은 키 재기 자국"""
    w,h = 84,760; a = np.ones((h,w,3))*(122,96,66)+rng.normal(0,5,(1,w,1))+rng.normal(0,2,(h,w,1)); im = Image.fromarray(a.clip(0,255).astype('u1')); d = ImageDraw.Draw(im)
    for y,t in ((724,'三才'),(640,'四才'),(566,'五才'),(486,'六才'),(414,'七才'),(330,'九才'),(250,'十才'),(96,'十二才')):
        d.line([(4,y),(46,y-2)],fill=(46,38,32),width=3); d.text((10,y-30),t,font=font(22,MINCHO),fill=(52,42,36))
    return im


def dial():
    im = Image.new('RGB',(160,360),(66,62,58)); d = ImageDraw.Draw(im)
    for cy,r in ((70,48),(180,42)):
        for k in range(12): a = k*np.pi/6; d.line([(80+(r+6)*np.sin(a),cy-(r+6)*np.cos(a)),(80+(r+14)*np.sin(a),cy-(r+14)*np.cos(a))],fill=(196,190,176),width=3)
        d.ellipse([80-r,cy-r,80+r,cy+r],fill=(150,144,132)); d.rectangle([76,cy-r,84,cy+r],fill=(110,104,94))
    for i in range(9): d.line([(24,256+i*10),(136,256+i*10)],fill=(34,32,30),width=5)
    return im


def seeds(name,tone,kind):
    w,h = 150,210; im = paper(w,h,(238,232,214)); d = ImageDraw.Draw(im); d.rectangle([0,0,w,46],fill=tone); center(d,(0,4,w,44),name,font(27,MINCHO),(248,244,232))
    for k in range(5):
        x,y = 34+(k%3)*40,86+(k//3)*52
        if kind: d.ellipse([x-13,y-9,x+13,y+40],fill=(196,64,48)); d.line([(x,y-10),(x+4,y-20)],fill=(70,110,56),width=5)
        else: d.ellipse([x-18,y-16,x+18,y+20],fill=(96,140,70)); d.arc([x-12,y-9,x+12,y+14],20,300,fill=(150,184,110),width=3)
    center(d,(0,182,w,208),'たね',font(18,MINCHO),(90,80,66)); return im


def carton(text):
    return aged(sign(text,300,150,44,(186,152,104),(70,54,40)),(.98,.95,.9),.3)


def art():
    out = dict(calendar=calendar(),heights=heights(),dial=dial(),seed0=seeds('とまと',(178,70,52),1),seed1=seeds('きゃべつ',(74,116,70),0),box0=carton('冬 物'),box1=carton('食 器'),box2=carton('アルバム'))
    for k in range(3): out[f'news{k}'] = news(k)
    for k in range(4): out[f'fusuma{k}'] = fusuma(k)
    return out


def atlas():
    return sheet(art())


if __name__=='__main__':
    import sys
    atlas()[0].save(sys.argv[1],quality=92)
