"""지학실에 붙는 그림과 글씨. 모두 지어낸 것이다. 사진은 게임 안 마을을 찍은 game/prints 를 쓴다."""
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw,ImageFont,ImageFilter,ImageOps

ROOT = Path(__file__).resolve().parents[2]
SANS = ROOT/'game/assets/fonts/PretendardJP-Medium.otf'
THIN = ROOT/'game/assets/fonts/PretendardJP-Regular.otf'
MINCHO = ROOT/'game/assets/fonts/ShipporiMincho-Regular-JIS.ttf'
SIZE,TALL = 2048,2560
rng = np.random.default_rng(7)


def font(size,face=SANS):
    return ImageFont.truetype(str(face),size)


def paper(w,h,tone=(238,234,222)):
    a = np.ones((h,w,3))*tone+rng.normal(0,1.6,(h,w,1))
    y,x = np.mgrid[0:h,0:w]
    a -= 9*np.clip(1-np.minimum(np.minimum(x,w-x),np.minimum(y,h-y))/14,0,1)[...,None]
    return Image.fromarray(a.clip(0,255).astype('u1'))


def center(d,box,text,f,fill):
    x0,y0,x1,y1 = box
    a = d.textbbox((0,0),text,font=f)
    d.text(((x0+x1-a[2]-a[0])/2,(y0+y1-a[3]-a[1])/2),text,font=f,fill=fill)


def board():
    """지층 단원을 설명하고 덜 지운 칠판."""
    w,h = 1680,480
    y,x = np.mgrid[0:h,0:w]
    a = np.ones((h,w,3))*(43,74,61)
    # 지우개가 지나간 자국. 긴 가로 자국을 여러 겹 겹친다.
    smear = np.zeros((h,w))
    for _ in range(70):
        cx,cy,l,t = rng.uniform(0,w),rng.uniform(30,h-30),rng.uniform(160,520),rng.uniform(22,46)
        tilt = rng.uniform(-.12,.12)
        d = abs(y-cy-(x-cx)*tilt)/t
        smear += np.clip(1-d,0,1)**.5*np.clip(1-(abs(x-cx)/l)**4,0,1)*rng.uniform(.1,.5)
    noise = np.asarray(Image.fromarray((rng.random((h//3,w//24))*255).astype('u1')).resize((w,h),Image.BICUBIC))/255.
    a += (smear*(.55+.7*noise)*7)[...,None]*np.array([1.,1.02,.98])
    im = Image.fromarray(a.clip(0,255).astype('u1'))
    ink = Image.new('L',(w,h)); d = ImageDraw.Draw(ink)
    red = Image.new('L',(w,h)); r = ImageDraw.Draw(red)
    d.text((64,34),'地層のでき方',font=font(50,MINCHO),fill=235)
    d.line([(60,102),(392,106)],fill=190,width=4)
    # 강에서 바다로 쓸려 간 자갈, 모래, 진흙
    sea = [(520,130)]+[(520+i*9,130+int(110*(1-np.exp(-i/26.)))+int(3*np.sin(i))) for i in range(1,82)]
    d.line(sea,fill=225,width=5)
    d.line([(700,150),(1250,150)],fill=130,width=3)
    for i in range(4):
        q = [(700+j*9,250+i*42+int(6*np.sin(j/7.+i))) for j in range(62)]
        d.line(q,fill=205,width=4)
    for i,t in enumerate(['れき','砂','泥']):
        d.text((760+i*165,398),t,font=font(34,MINCHO),fill=230)
        if i<2:
            d.line([(836+i*165,420),(900+i*165,420)],fill=215,width=4); d.line([(886+i*165,410),(900+i*165,420),(886+i*165,430)],fill=215,width=4)
    for k in range(60):
        x0,y0 = rng.uniform(705,800),rng.uniform(262,288); d.ellipse([x0,y0,x0+7,y0+6],outline=190,width=2)
    d.text((70,140),'・粒の大きいものほど',font=font(31,MINCHO),fill=215); d.text((96,186),'岸の近くに積もる',font=font(31,MINCHO),fill=215)
    r.line([(94,226),(330,229)],fill=230,width=4)
    d.text((70,262),'・下の層ほど古い',font=font(31,MINCHO),fill=215)
    d.text((70,338),'宿題  P.84  図をノートに',font=font(29,MINCHO),fill=200)
    d.text((1540,300),'日直',font=font(28,MINCHO),fill=205); d.text((1552,346),'岡',font=font(28,MINCHO),fill=215); d.text((1552,388),'森',font=font(28,MINCHO),fill=215)
    d.text((1512,40),'七月三日',font=font(28,MINCHO),fill=215); d.text((1538,82),'金曜',font=font(28,MINCHO),fill=215)
    d.line([(1496,20),(1496,460)],fill=120,width=2)
    # 층마다 다른 분필 자국: 모래는 점, 진흙은 짧은 가로줄
    own = np.random.default_rng(31)
    for k in range(260):
        x0,y0 = own.uniform(708,1246),own.uniform(304,328); d.ellipse([x0,y0,x0+2.5,y0+2.5],fill=int(own.uniform(120,200)))
    for k in range(70):
        x0,y0 = own.uniform(706,1215),own.uniform(346,369); d.line([(x0,y0),(x0+own.uniform(12,30),y0+own.uniform(-1,1))],fill=int(own.uniform(110,180)),width=2)
    # 앞 시간 글씨가 덜 지워진 자리
    ghost = Image.new('L',(w,h)); g = ImageDraw.Draw(ghost)
    for t,at_ in (('気圧配置と前線',(760,60)),('低気圧',(1290,150)),('P.71 〜 73',(1270,240)),('観察 7/2',(420,390))): g.text(at_,t,font=font(38,MINCHO),fill=60)
    ghost = np.asarray(ghost.filter(ImageFilter.GaussianBlur(3.2)))/255.; base = np.asarray(im).astype(float)
    im = Image.fromarray((base*(1-ghost[...,None])+np.array((214,220,208))*ghost[...,None]).clip(0,255).astype('u1'))
    grain = np.clip(rng.normal(.8,.32,(h,w)),0.1,1)
    for layer,col in ((ink,(232,234,222)),(red,(226,150,140))):
        m = np.asarray(layer.filter(ImageFilter.GaussianBlur(.8)))/255.*grain
        base = np.asarray(im).astype(float)
        im = Image.fromarray((base*(1-m[...,None])+np.array(col)*m[...,None]).clip(0,255).astype('u1'))
    return im


def shade(c,k):
    return tuple(int(v*k) for v in c)


def strata():
    """지질 주상도"""
    w,h = 400,560
    im = paper(w,h); d = ImageDraw.Draw(im)
    center(d,(0,14,w,60),'朝霧海岸の地層',font(32,MINCHO),(40,44,52))
    layers = [('表土',36,(120,92,64)),('砂岩',88,(204,176,122)),('泥岩',60,(128,134,130)),('れき岩',82,(170,146,116)),('凝灰岩',44,(214,206,190)),('泥岩',70,(112,120,118)),('砂岩',62,(196,166,112))]
    y = 80
    for name,t,c in layers:
        top = [(60+i*8,y+3*np.sin(i/3.+y)) for i in range(24)]
        d.polygon(top+[(244,y+t),(60,y+t)],fill=c)
        if name=='砂岩':
            for _ in range(t*5): d.point((rng.uniform(62,242),rng.uniform(y+4,y+t)),fill=tuple(int(v*.72) for v in c))
        if name=='れき岩':
            for _ in range(46):
                a,b,s = rng.uniform(64,232),rng.uniform(y+6,y+t-12),rng.uniform(5,12); d.ellipse([a,b,a+s,b+s*.8],fill=shade(c,rng.uniform(.75,1.15)))
        if name=='泥岩':
            for q in range(int(y)+8,int(y+t),9): d.line([(62,q),(242,q+2)],fill=tuple(int(v*.88) for v in c))
        d.line([(250,y+t/2),(272,y+t/2)],fill=(60,60,66),width=1); d.text((280,y+t/2-12),name,font=font(20,THIN),fill=(48,50,58))
        y += t
    d.rectangle([60,80,244,y],outline=(60,56,52),width=2)
    for i in range(6): d.text((22,74+i*88),f'{i*5}m',font=font(15,THIN),fill=(90,90,96))
    return im


def coast():
    """해안 지형도. 실제 지도가 아니다."""
    w,h = 560,400
    y,x = np.mgrid[0:h,0:w]
    f = np.zeros((h,w))
    for k in range(9):
        a,b,s = rng.uniform(0,w),rng.uniform(-40,h*.62),rng.uniform(50,150); f += np.exp(-((x-a)**2+(y-b)**2)/(2*s*s))*rng.uniform(.4,1.)
    f = f-(y/h)*1.15+.12
    c = np.where((f>0)[...,None],np.array([222,226,196])-np.clip(f,0,1.6)[...,None]*np.array([36,60,86]),np.array([176,206,216])+np.clip(f,-.6,0)[...,None]*40)
    line = (abs((f*9)%1-.5)>.46)&(f>0)
    c[line] = c[line]*.76
    c[abs(f)<.008] = (70,90,104)
    im = paper(w,h); inner = Image.fromarray(c.clip(0,255).astype('u1')).crop((24,52,w-24,h-24)); im.paste(inner,(24,52))
    d = ImageDraw.Draw(im); d.rectangle([24,52,w-24,h-24],outline=(60,64,70),width=2)
    d.text((26,14),'朝霧町 地形図  1:10,000',font=font(24),fill=(44,48,56))
    return im


def rocks():
    w,h = 420,560
    im = paper(w,h,(232,232,224)); d = ImageDraw.Draw(im)
    d.rectangle([0,0,w,64],fill=(58,92,88)); center(d,(0,0,w,64),'岩石の分類',font(34),(240,240,232))
    names = [['花こう岩','はんれい岩'],['安山岩','玄武岩'],['砂岩','泥岩'],['石灰岩','チャート']]; tones = [[(196,182,174),(92,96,98)],[(142,140,136),(70,72,76)],[(196,170,124),(120,126,122)],[(214,212,204),(150,92,76)]]
    for r in range(4):
        for c in range(2):
            x,y = 26+c*190,84+r*116
            a = np.ones((74,176,3))*tones[r][c]+rng.normal(0,18,(74,176,1))*(1. if r<2 else .5)
            im.paste(Image.fromarray(a.clip(0,255).astype('u1')).filter(ImageFilter.GaussianBlur(.8)),(x,y)); d.text((x,y+78),names[r][c],font=font(20,THIN),fill=(44,46,50))
    return im


def fox_rain():
    """지학 프린트. TEXTS_v10 의 여우비 설명을 짧게 옮겼다."""
    w,h = 300,420
    im = paper(w,h,(236,235,230)); d = ImageDraw.Draw(im)
    d.text((22,20),'地学プリント No.12',font=font(15,THIN),fill=(70,72,78)); d.text((206,20),'担当 高野',font=font(14,THIN),fill=(70,72,78))
    center(d,(0,44,w,84),'天気雨（狐の嫁入り）',font(23,MINCHO),(40,42,50)); d.line([(22,90),(w-22,90)],fill=(90,92,98))
    for i,t in enumerate(['日が出ているのに降る雨。','雨つぶが落ちてくるまでに','雲が動いてしまうと起こる。','','長くは続かない。']):
        d.text((26,104+i*25),t,font=font(17,MINCHO),fill=(56,58,64))
    d.ellipse([40,262,92,314],outline=(80,82,88),width=2)
    for k in range(10):
        a = k*np.pi/5; d.line([(66+32*np.cos(a),288+32*np.sin(a)),(66+42*np.cos(a),288+42*np.sin(a))],fill=(80,82,88),width=2)
    for cx,cy,r in ((180,284,22),(206,274,28),(236,286,20)): d.ellipse([cx-r,cy-r,cx+r,cy+r],fill=(214,214,210),outline=(80,82,88),width=2)
    d.rectangle([176,284,240,300],fill=(214,214,210))
    for k in range(6): d.line([(168+k*14,318),(150+k*14,360)],fill=(96,110,130),width=2)
    d.line([(24,380),(w-24,380)],fill=(90,92,98)); d.text((26,386),'年  組  番  氏名',font=font(15,THIN),fill=(80,82,88))
    return im


def calendar():
    w,h = 300,420
    im = paper(w,h,(242,241,236)); d = ImageDraw.Draw(im)
    d.text((24,16),'2026',font=font(22,THIN),fill=(110,110,116)); d.text((24,40),'7月',font=font(54),fill=(48,52,60))
    for i,t in enumerate('日月火水木金土'):
        d.text((26+i*37,122),t,font=font(17),fill=(176,70,64) if i==0 else (70,96,140) if i==6 else (80,82,88))
    # 7월 1일은 수요일
    for n in range(1,32):
        i = n+2; x,y = 26+(i%7)*37,154+(i//7)*48
        d.text((x,y),str(n),font=font(19,THIN),fill=(176,70,64) if i%7==0 or n==20 else (70,96,140) if i%7==6 else (62,64,70))
        if n==27: d.ellipse([x-7,y-5,x+28,y+28],outline=(196,84,76),width=2)
    return im


def clock():
    n = 320; im = Image.new('RGB',(n,n),(240,238,230)); d = ImageDraw.Draw(im); c = n/2
    for k in range(60):
        a = np.radians(k*6); r = 128 if k%5 else 118; d.line([(c+r*np.sin(a),c-r*np.cos(a)),(c+137*np.sin(a),c-137*np.cos(a))],fill=(40,42,46),width=2 if k%5 else 5)
    for k in range(1,13):
        a = np.radians(k*30); center(d,(c+98*np.sin(a)-24,c-98*np.cos(a)-24,c+98*np.sin(a)+24,c-98*np.cos(a)+24),str(k),font(34),(36,38,42))
    # 4시 20분
    for ang,r,t in ((130,66,11),(120,104,7)):
        a = np.radians(ang); d.line([(c-16*np.sin(a),c+16*np.cos(a)),(c+r*np.sin(a),c-r*np.cos(a))],fill=(30,32,36),width=t)
    d.ellipse([c-9,c-9,c+9,c+9],fill=(30,32,36))
    return im


def sign(text,w,h,size,bg=(240,238,230),fg=(36,40,46),face=MINCHO,edge=None):
    im = Image.new('RGB',(w,h),bg); d = ImageDraw.Draw(im)
    lines = text.split('\n')
    for i,t in enumerate(lines): center(d,(0,h*i/len(lines),w,h*(i+1)/len(lines)),t,font(size,face),fg)
    if edge: d.rectangle([1,1,w-2,h-2],outline=edge,width=3)
    return im


def photo(name,box,gray=False,w=300,h=200,tone=1.):
    im = Image.open(ROOT/f'game/prints/{name}.jpg').convert('RGB'); a,b = im.size
    im = im.crop((int(box[0]*a),int(box[1]*b),int(box[2]*a),int(box[3]*b))).resize((w-20,h-20),Image.LANCZOS)
    if gray:
        k = ImageOps.autocontrast(ImageOps.grayscale(im),cutoff=1); a = np.asarray(k)*.86*tone+10+rng.normal(0,6,(h-20,w-20)); im = Image.fromarray(a.clip(0,255).astype('u1')).convert('RGB')
    out = Image.new('RGB',(w,h),(240,238,230)); out.paste(im,(10,10))
    return out


def contact():
    """밀착 인화 한 장. 36컷 가운데 빈 칸이 많다."""
    im = Image.new('RGB',(420,520),(22,22,24)); d = ImageDraw.Draw(im)
    for r in range(6):
        for c in range(6):
            x,y = 12+c*67,14+r*84
            if r*6+c<23:
                a,b = rng.uniform(0,.6),rng.uniform(.1,.5); k = photo(('hillside','ferry')[int(rng.integers(2))],(a,b,a+.38,b+.42),True,80,62,rng.uniform(.6,1.05)).crop((10,10,70,52)); im.paste(k,(x,y+12))
            else: d.rectangle([x,y+12,x+60,y+54],fill=(34,34,36))
            for q in range(8):
                for s in (4,60): d.rectangle([x+q*8,y+s,x+q*8+4,y+s+4],fill=(190,190,186))
    return im


SPINES = []      # 책마다 그림 속 왼쪽, 오른쪽, 위 자리와 색


def spines():
    """책등 한 줄"""
    w,h = 760,200
    im = Image.new('RGB',(w,h),(40,34,28)); d = ImageDraw.Draw(im); x = 0; SPINES.clear()
    names = ['地学 I','地学基礎','日本の岩石','星の観察','天気図の読み方','化石図鑑','海岸の地形','火山','鉱物と結晶','観測の記録','写真入門','気象','地層観察','天体写真','顕微鏡の使い方']
    k = 0
    while x<w-20:
        t = int(rng.integers(22,52)); top = int(rng.integers(0,34)); col = [(122,58,50),(60,84,104),(82,102,78),(196,178,132),(214,206,190),(72,66,82),(160,112,60),(104,116,120)][int(rng.integers(8))]
        d.rectangle([x,top,min(x+t-2,w),h],fill=col); d.line([(x,top),(x,h)],fill=tuple(int(c*.6) for c in col),width=2)
        ink = (40,38,36) if sum(col)>450 else (232,226,208); f = font(min(20,t-6),MINCHO)
        for i,ch in enumerate(names[k%len(names)][:8]): center(d,(x,top+14+i*19,x+t-2,top+33+i*19),ch,f,ink)
        if x+t<=w: SPINES.append((x,x+t-2,top,col))
        x += t; k += 1
    return im


def logbook():
    im = Image.new('RGB',(260,360),(66,84,96)); d = ImageDraw.Draw(im); d.rectangle([0,0,26,360],fill=(44,56,66)); d.rectangle([60,60,220,190],fill=(236,232,218))
    center(d,(60,66,220,120),'活動日誌',font(30,MINCHO),(44,46,52)); center(d,(60,124,220,178),'写真部',font(27,MINCHO),(44,46,52)); d.text((118,310),'2026',font=font(22,THIN),fill=(200,206,206))
    return im


def label(text,tone,w=150,h=110):
    im = Image.new('RGB',(w,h),tone); d = ImageDraw.Draw(im); center(d,(0,12,w,62),text,font(27,MINCHO),(52,46,40)); center(d,(0,64,w,100),'写真部',font(18,MINCHO),(90,80,70)); d.rectangle([3,3,w-4,h-4],outline=(120,104,88),width=2)
    return im


def notice(title,lines,w=300,h=400,tone=(238,236,226),head=None):
    im = paper(w,h,tone); d = ImageDraw.Draw(im)
    if head: d.rectangle([0,0,w,58],fill=head)
    center(d,(0,8,w,56),title,font(27),(244,242,234) if head else (44,46,54))
    for i,t in enumerate(lines): d.text((22,80+i*32),t,font=font(18,THIN),fill=(62,64,72))
    return im


def art():
    """그림 이름 → 그림. 묶어서 한 장에 넣고 자리를 돌려준다."""
    return dict(board=board(),strata=strata(),coast=coast(),rocks=rocks(),fox=fox_rain(),calendar=calendar(),clock=clock(),contact=contact(),spines=spines(),logbook=logbook(),
        photo0=photo('hillside',(.3,.1,.95,.95)),photo1=photo('hillside',(.35,.45,.8,1),True),photo2=photo('ferry',(.45,.3,.95,.75),True),photo3=photo('hillside',(0,.25,.5,.9),True,tone=.8),
        photo4=photo('ferry',(0,.1,.6,.6)),photo5=photo('hillside',(.62,.3,1,.8),True,200,300),photo6=photo('ferry',(.55,.5,1,1),True,tone=.9),
        lab=sign('地 学 室',420,110,58),prep=sign('地学準備室',420,110,52),dark=sign('暗  室\n使用中は開けないこと',330,190,31,edge=(150,60,54)),
        club=sign('写 真 部',300,90,46,(224,206,164)),exit=sign('非常口',300,110,60,(38,120,86),(240,244,238),SANS),fire=sign('消火器',200,64,40,(176,44,38),(244,240,230),SANS),
        keeper=sign('火元責任者  高野',300,70,28,edge=(120,120,120)),tag=sign('標本',150,70,30,(236,228,204)),
        dev=label('現像液',(236,230,212)),stop=label('停止液',(236,230,212)),fix=label('定着液',(222,204,160)),wash=label('水洗促進剤',(236,230,212)),paperbox=sign('印画紙\n8×10',240,180,38,(214,176,70),(60,40,30)),
        news=notice('進路だより 7月',['・夏期講習の申込みは','　七月十日まで','・三者面談の日程表は','　職員室前に掲示','・大学説明会  八月一日'],head=(74,100,128)),
        festa=notice('花火大会のお知らせ',['七月二十七日（月）','神社石段付近','雨天順延','','朝霧町内会'],tone=(240,226,190)),
        clubs=notice('部員募集',['写真部  地学室へ','（雨の日がおすすめ）','','天文部  屋上にて','毎週木曜  晴れたら'],tone=(226,234,226)))


def sheet(pics):
    """그림들을 한 장에 담고 이름마다 자리를 돌려준다."""
    im = Image.new('RGB',(SIZE,TALL),(200,198,190)); at = {}
    # 가장 낮은 자리부터 채운다.
    sky = np.zeros(SIZE//4,int)
    for name in sorted(pics,key=lambda n:(-pics[n].width,-pics[n].height)):
        p = pics[name]; w = -(-(p.width+8)//4)
        x = min(range(len(sky)-w+1),key=lambda i:sky[i:i+w].max()); y = int(sky[x:x+w].max())
        assert y+p.height<=TALL,name
        im.paste(p,(x*4,y)); sky[x:x+w] = y+p.height+8; at[name] = [(x*4+1)/SIZE,(y+1)/TALL,(x*4+p.width-1)/SIZE,(y+p.height-1)/TALL]
    return im,at


def atlas():
    return sheet(art())


if __name__=='__main__':
    import sys
    atlas()[0].save(sys.argv[1],quality=92)
