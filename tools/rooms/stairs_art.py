"""학교 현관과 계단에 붙는 글씨. 모두 지어낸 것이다."""
import numpy as np
from PIL import Image,ImageDraw
from science_art import SANS,MINCHO,THIN,font,center,sign,notice,clock,calendar,photo,sheet,spines,strata,rocks

BLUE,GREEN,RED = (58,92,128),(38,120,86),(176,44,38)
TONE = ((74,122,92),(176,128,50),(66,112,142),(158,84,66))   # stairs.py 의 층 색과 맞춘다


def storey(n):
    """계단 벽의 층 표시"""
    im = Image.new('RGB',(260,260),(236,232,218)); d = ImageDraw.Draw(im); d.ellipse([10,10,249,249],fill=TONE[n-1])
    center(d,(0,6,260,190),str(n),font(150,SANS),(244,241,230)); center(d,(0,176,260,232),'階',font(44,SANS),(244,241,230))
    return im


def guide(rows):
    """어느 층에 무엇이 있는지 적은 안내판"""
    im = Image.new('RGB',(520,560),(228,222,204)); d = ImageDraw.Draw(im); d.rectangle([0,0,520,70],fill=(74,112,104)); center(d,(0,4,520,68),'校 内 案 内',font(38,MINCHO),(244,241,230))
    for i,(n,t) in enumerate(rows):
        y = 92+i*114; d.rectangle([24,y,98,y+90],fill=(112,140,130)); center(d,(24,y,98,y+88),n,font(50,SANS),(244,241,230))
        for j,line in enumerate(t.split('\n')): d.text((122,y+6+j*40),line,font=font(29,THIN),fill=(52,56,60))
    return im


def rota():
    """청소 당번표"""
    im = Image.new('RGB',(420,300),(240,236,222)); d = ImageDraw.Draw(im); center(d,(0,6,420,54),'そうじ当番',font(32,MINCHO),(52,56,60))
    for i in range(6): d.line([(20,66+i*42),(400,66+i*42)],fill=(120,124,120),width=2)
    for x in (20,120,215,307,400): d.line([(x,66),(x,276)],fill=(120,124,120),width=2)
    for i,t in enumerate(('場所','月・火','水・木','金')): center(d,((20,120,215,307)[i],66,(120,215,307,400)[i],108),t,font(22,SANS),(52,56,60))
    for j,t in enumerate(('昇降口','階段','廊下','水飲場')):
        center(d,(20,108+j*42,120,150+j*42),t,font(21,THIN),(52,56,60))
        for i in range(3): center(d,((120,215,307)[i],108+j*42,(215,307,400)[i],150+j*42),f'{(j+i)%4+1}班',font(21,THIN),(96,84,72))
    return im


def gouache(kind,seed):
    """학생이 그린 수채화. 바탕 그림의 색을 붓 자국으로 다시 찍는다."""
    w,h = 420,315; g = np.random.default_rng(seed); im = Image.new('RGB',(w,h),(238,234,224)); d = ImageDraw.Draw(im)
    if kind=='sea':
        d.rectangle([0,0,w,150],fill=(168,200,214)); d.rectangle([0,150,w,235],fill=(70,120,146)); d.polygon([(0,150),(90,112),(190,150)],fill=(96,128,110)); d.polygon([(230,150),(330,122),(w,150)],fill=(120,146,128)); d.rectangle([0,235,w,h],fill=(176,158,120))
        d.polygon([(190,196),(290,196),(276,216),(204,216)],fill=(232,228,214)); d.rectangle([225,176,262,196],fill=(190,74,54)); d.ellipse([310,26,352,68],fill=(246,226,160))
    elif kind=='roofs':
        d.rectangle([0,0,w,110],fill=(196,210,208))
        for j in range(4):
            for i in range(6):
                x,y = i*86-30+j*24,92+j*54; c = [(96,104,112),(142,86,62),(112,120,122),(84,92,104)][int(g.integers(4))]; d.rectangle([x+8,y+18,x+76,y+60],fill=(222,208,180)); d.polygon([(x,y+22),(x+20,y-6),(x+66,y-6),(x+86,y+22)],fill=c); d.rectangle([x+30,y+30,x+48,y+46],fill=(84,96,104))
    elif kind=='fruit':
        d.rectangle([0,0,w,180],fill=(120,136,140)); d.rectangle([0,180,w,h],fill=(206,190,158)); d.ellipse([70,196,350,284],fill=(228,226,214))
        for x,y,c in ((120,150,(214,120,44)),(190,136,(222,132,48)),(254,156,(204,104,40))): d.ellipse([x,y,x+82,y+76],fill=c); d.polygon([(x+30,y+8),(x+52,y+8),(x+41,y-8)],fill=(84,104,58))
    elif kind=='rain':
        d.rectangle([0,0,w,h],fill=(142,158,168)); d.polygon([(0,h),(150,130),(270,130),(w,h)],fill=(116,124,130))
        for x,y,r,c in ((90,150,58,(190,62,54)),(230,110,40,(60,92,132)),(300,186,64,(214,182,74))): d.pieslice([x-r,y-r,x+r,y+r],180,360,fill=c); d.line([(x,y),(x,y+r)],fill=(60,56,52),width=5)
    elif kind=='cat':
        d.rectangle([0,0,w,h],fill=(206,196,166)); d.rectangle([0,220,w,h],fill=(150,142,128)); d.ellipse([130,130,300,262],fill=(212,146,78)); d.ellipse([110,84,200,168],fill=(212,146,78)); d.polygon([(118,104),(124,62),(150,90)],fill=(212,146,78)); d.polygon([(164,88),(188,62),(194,106)],fill=(212,146,78)); d.arc([240,150,370,250],270,90,fill=(196,128,64),width=20)
        for k in range(4): d.line([(190+k*24,136),(184+k*24,180)],fill=(168,100,48),width=8)
    else:
        d.rectangle([0,0,w,h],fill=(38,48,78)); d.polygon([(0,h),(0,230),(140,190),(300,236),(w,200),(w,h)],fill=(26,32,42))
        for x,y,c in ((130,90,(236,150,80)),(280,70,(220,96,110)),(220,140,(242,214,130))):
            for k in range(16): a = k*np.pi/8; d.line([(x+10*np.cos(a),y+10*np.sin(a)),(x+52*np.cos(a),y+52*np.sin(a))],fill=c,width=5)
    src = np.asarray(im).astype(int); out = im.copy(); d = ImageDraw.Draw(out)
    for _ in range(5200):
        x,y = int(g.integers(w)),int(g.integers(h)); c = src[y,x]+g.normal(0,9)+g.normal(0,5,3); l,a,t = g.uniform(5,15),g.normal(.25,.5),int(g.integers(3,8)); d.line([(x-l*np.cos(a),y-l*np.sin(a)),(x+l*np.cos(a),y+l*np.sin(a))],fill=tuple(int(v) for v in c.clip(0,255)),width=t)
    return out


def cover(tone,title):
    im = Image.new('RGB',(120,120),tone); d = ImageDraw.Draw(im); d.rectangle([8,8,111,111],outline=(232,224,200),width=2)
    for i,ch in enumerate(title): center(d,(40,16+i*30,80,46+i*30),ch,font(27,MINCHO),(238,232,214))
    return im


def art():
    pics = {f'f{n}':storey(n) for n in (1,2,3,4)}
    pics.update(clock=clock(),calendar=calendar(),rota=rota(),
        guide=guide([('4','三年教室・地学室\n音楽室・美術室'),('3','二年教室・理科室\n化学室'),('2','一年教室・図書室\n会議室'),('1','職員室・保健室\n事務室')]),
        exit=sign('非常口',300,110,60,GREEN,(240,244,238),SANS),fire=sign('消火器',200,64,40,RED,(244,240,230),SANS),
        staff=sign('職 員 室',420,110,58),library=sign('図 書 室',420,110,58),physics=sign('理 科 室',420,110,58),lab=sign('地 学 室',420,110,58),
        slipper=sign('来客用スリッパ',420,90,42,edge=(120,120,120)),shoes=sign('ここで上ばきに\nはきかえましょう',420,150,42,(224,232,214),(52,84,66)),
        slow=sign('走らない',300,100,54,(236,226,176),(120,60,40)),water=sign('水を大切に',300,90,42,(214,228,236),(48,82,112)),shut=sign('開けたら閉める',300,80,34,edge=(120,120,120)),
        spines=spines(),strata=strata(),rocks=rocks(),tag=sign('標本',150,70,30,(236,228,204)),show=sign('美術部  一学期作品展',760,104,54,(236,230,212)),
        cover0=cover((122,58,50),'雨の町'),cover1=cover((60,84,104),'船の本'),cover2=cover((82,102,78),'庭の草'),
        bookpost=notice('雨の日の本だな',['','・海べの町の物語','・雲の見分けかた','・はじめての写真','・坂道の散歩','','　図書委員が選びました'],tone=(222,230,224),head=(92,120,136)),week=notice('図書室の開く日',['月・水・金','　昼休みと放課後','火・木','　放課後だけ'],380,280,(240,232,206)),
        **{f'paint{k}':gouache(n,k+11) for k,n in enumerate(('sea','roofs','fruit','rain','cat','fire'))},
        news=notice('進路だより 7月',['・夏期講習の申込みは','　七月十日まで','・三者面談の日程表は','　職員室前に掲示'],head=(74,100,128)),
        festa=notice('花火大会のお知らせ',['七月二十七日（月）','神社石段付近','雨天順延','','朝霧町内会'],tone=(240,226,190)),
        clubs=notice('部員募集',['写真部  地学室へ','（雨の日がおすすめ）','','天文部  屋上にて','毎週木曜  晴れたら'],tone=(226,234,226)),
        lost=notice('落とし物',['・折りたたみ傘（紺）','・水筒','・左の上ばき','','　職員室で預かって','　います'],tone=(238,226,214)),
        books=notice('図書室から',['夏休みの貸出は','一人十冊まで','','返却は九月四日'],head=(120,92,62)),
        health=notice('ほけんだより',['・水分をとりましょう','・朝ごはんを食べよう','・ねむれない日は','　保健室へどうぞ'],head=(150,94,104)),
        photo0=photo('hillside',(.3,.1,.95,.95)),photo1=photo('ferry',(.45,.3,.95,.75)),photo2=photo('hillside',(0,.25,.5,.9)))
    return pics


def atlas():
    return sheet(art())


if __name__=='__main__':
    import sys
    atlas()[0].save(sys.argv[1],quality=92)
