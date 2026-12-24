"""상점가 철판구이 가게(N277) 안에 붙는 차림표와 글씨. 상호와 값은 모두 지어낸 것이다."""
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
from science_art import SANS,MINCHO,THIN,font,center,paper,sign,sheet

INK = (34,30,28); RED = (170,42,34)


def strip(text,price,tone,ink=INK):
    """벽에 줄지어 붙인 세로 차림표 한 장."""
    im = paper(120,420,tone); d = ImageDraw.Draw(im); f = font(58,MINCHO); step = min(64,310/len(text))
    for i,ch in enumerate(text): center(d,(0,16+i*step,120,16+(i+1)*step),ch,font(int(step*.92),MINCHO) if step<60 else f,ink)
    d.line([(24,338),(96,338)],fill=ink,width=2); center(d,(0,344,120,410),price,font(40,MINCHO),RED)
    return im


def mural():
    """흰 벽에 붓으로 크게 쓴 이름. 획 끝을 거칠게 날린다."""
    w,h = 1500,560; ink = Image.new('L',(w,h)); f = font(400,MINCHO); x = 40
    for ch,dy,turn,size in (('と',70,-6,1.),('も',20,4,1.),('し',80,-3,1.05),('び',30,5,1.)):
        t = Image.new('L',(460,520)); center(ImageDraw.Draw(t),(0,0,460,480),ch,f,255)
        t = t.filter(ImageFilter.MaxFilter(17)).rotate(turn,Image.BICUBIC); ink.paste(255,(x,dy-40),t); x += 355
    rng = np.random.default_rng(5); a = np.asarray(ink,float)/255
    dry = np.asarray(Image.fromarray((rng.random((h//3,w//60))*255).astype('u1')).resize((w,h),Image.BICUBIC),float)/255
    a = np.clip(a*(1.25-.75*(dry>.72)*(rng.random((h,w))>.35)),0,1)
    base = np.asarray(paper(w,h,(232,229,220)),float)
    return Image.fromarray((base*(1-a[...,None])+np.array([30,28,27])*a[...,None]).astype('u1')).filter(ImageFilter.GaussianBlur(.8))


def noren():
    im = Image.new('RGB',(760,420),(38,52,84)); a = np.asarray(im,float)
    x = np.arange(760)[None,:,None]; a = a*(1+.10*np.sin(x/760*np.pi*22)+.05*np.sin(x/760*np.pi*61)); im = Image.fromarray(a.clip(0,255).astype('u1')); d = ImageDraw.Draw(im)
    for i,ch in enumerate('ともしび'): center(d,(i*190,90,i*190+190,330),ch,font(140,MINCHO),(222,216,200))
    for i in (1,2,3): d.line([(i*190,60),(i*190,420)],fill=(20,28,48),width=5)
    return im


def poster(head,body,tone,ink):
    im = paper(300,420,tone); d = ImageDraw.Draw(im); center(d,(0,20,300,110),head,font(54,MINCHO),ink)
    d.ellipse([50,130,250,330],fill=(92,54,30)); d.ellipse([64,142,236,316],fill=(168,102,44)); rng = np.random.default_rng(len(body))
    for i in range(9): y = 156+i*18; d.line([(80+abs(4-i)*8,y),(220-abs(4-i)*8,y+rng.integers(-5,6))],fill=(236,222,176) if i%2 else (70,34,22),width=6)
    center(d,(0,344,300,404),body,font(34),ink)
    return im


def calendar():
    im = paper(300,420,(236,233,224)); d = ImageDraw.Draw(im); d.rectangle([0,0,300,150],fill=(104,140,156)); d.polygon([(0,150),(90,70),(170,120),(240,60),(300,110),(300,150)],fill=(74,104,82)); center(d,(0,156,300,206),'四月',font(36,MINCHO),INK)
    for i in range(30): x,y = (i+3)%7,(i+3)//7; center(d,(14+x*39,212+y*39,53+x*39,250+y*39),str(i+1),font(22),RED if x==0 else INK)
    return im


def labels():
    im = Image.new('RGB',(512,96)); d = ImageDraw.Draw(im)
    for i,(c,t) in enumerate((((150,40,32),'ソース'),((222,204,150),'マヨ'),((48,84,54),'青のり'),((196,120,40),'だし'),((58,40,30),'しょうゆ'),((226,222,210),'しお'),((40,78,130),'ラムネ'),((206,160,44),'みかん'))):
        d.rectangle([i*64,0,i*64+63,95],fill=c); center(d,(i*64,20,i*64+63,76),t,font(17),(244,240,228) if sum(c)<420 else INK)
    return im


def lantern():
    im = Image.new('RGB',(1000,420),(190,36,26)); a = np.asarray(im,float); y = np.arange(420)[:,None,None]
    a = a*(1-.20*(np.abs((y%28)-14)>11)); im = Image.fromarray(a.clip(0,255).astype('u1')); d = ImageDraw.Draw(im)
    for x in (250,750): center(d,(x-160,60,x+160,350),'灯',font(250,MINCHO),(28,20,18))
    return im


def art():
    menu = [('お好み焼','650'),('牡蠣入り','980'),('ねぎ焼','700'),('焼きそば','680'),('海老玉','850'),('豚玉','720'),('いか玉','760'),('もち入り','780'),('冷やっこ','300'),('ラムネ','200')]
    out = {f'menu{i}':strip(t,p,(236,226,196) if i%3 else (232,196,96)) for i,(t,p) in enumerate(menu)}
    out |= dict(mural=mural(),noren=noren(),lantern=lantern(),calendar=calendar(),labels=labels(),poster0=poster('春の一枚','たけのこ玉',(226,208,150),RED),poster1=poster('ともしび焼','一日二十枚',(222,226,214),(40,66,88)),
        till=sign('お会計',240,90,46,(236,232,220),INK,SANS),water=sign('お水はご自由に',360,90,40,(210,226,232),(30,60,96),SANS),
        clock=clock(),card=strip('おしながき','',(120,44,34),(238,230,210)))
    return out


def clock():
    im = Image.new('RGB',(240,240),(238,236,228)); d = ImageDraw.Draw(im)
    for k in range(12): a = k*np.pi/6; d.line([(120+88*np.sin(a),120-88*np.cos(a)),(120+104*np.sin(a),120-104*np.cos(a))],fill=INK,width=8 if k%3==0 else 4)
    for a,l,w in ((np.radians(312),56,9),(np.radians(150),84,6)): d.line([(120,120),(120+l*np.sin(a),120-l*np.cos(a))],fill=INK,width=w)
    return im


def atlas():
    return sheet(art())
