"""霧屋에 붙는 그림과 글씨. 상표와 제품 이름은 모두 지어낸 것이다."""
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
from science_art import MINCHO,SANS,THIN,calendar,center,clock,contact,font,paper,photo,sheet,sign

rng = np.random.default_rng(21)


def chalkboard():
    """커피 차림표. 값은 2026년의 싼 동네 가게만큼."""
    w,h = 900,300
    a = np.ones((h,w,3))*(44,46,42)+rng.normal(0,3,(h,w,1)); im = Image.fromarray(a.clip(0,255).astype('u1')); d = ImageDraw.Draw(im); ink = (232,226,206)
    d.text((36,22),'珈 琲',font=font(54,MINCHO),fill=ink); d.line([(36,92),(864,92)],fill=(170,164,146),width=2)
    for i,(t,p) in enumerate((('ブレンド','三五〇'),('深煎り','三八〇'),('アイス珈琲','四〇〇'),('ミルク','三〇〇'),('トースト','二五〇'),('おかわり','二〇〇'))):
        x,y = 40+(i//3)*430,108+(i%3)*60; d.text((x,y),t,font=font(36,MINCHO),fill=ink); d.text((x+260,y),p,font=font(34,MINCHO),fill=(224,190,120))
    d.text((520,34),'立ち飲み　豆の量り売り',font=font(28,MINCHO),fill=(200,196,178))
    return im.filter(ImageFilter.GaussianBlur(.6))


def ledger():
    """외상 장부. 맨 위 줄의 이름만 읽힌다. 날짜는 이야기의 7월까지. 8월 30일 줄은 5장에서 더한다."""
    w,h = 720,500
    im = paper(w,h,(232,224,200)); d = ImageDraw.Draw(im); pen = (58,62,84)
    d.line([(360,0),(360,h)],fill=(150,138,112),width=5)
    for s in (0,360):
        for i in range(13): d.line([(s+22,64+i*32),(s+338,64+i*32)],fill=(170,182,190),width=1)
        d.line([(s+110,40),(s+110,470)],fill=(206,140,130),width=1)
    d.text((26,18),'シオリ',font=font(34,MINCHO),fill=pen)
    for i,(a,b) in enumerate((('6/16','フィルム 1'),('6/28','珈琲'),('7/3','フィルム 1'),('7/14','フィルム 1'))):
        d.text((30,70+i*32),a,font=font(21,MINCHO),fill=pen); d.text((124,70+i*32),b,font=font(21,MINCHO),fill=pen)
    for i in range(9):      # 오른쪽 바닥은 다른 손님들의 갚은 줄
        y = 72+i*32; d.line([(392,y+13),(392+int(rng.uniform(40,64)),y+12)],fill=(112,112,120),width=3); d.line([(484,y+13),(484+int(rng.uniform(80,190)),y+14)],fill=(112,112,120),width=3); d.line([(388,y+14),(690,y+12)],fill=(170,80,72),width=2)
    return im


def advert(kind):
    """옛 필름 광고 종이"""
    w,h = 340,480
    if kind==0:
        y = np.linspace(0,1,h)[:,None,None]; a = (np.array([236,160,92])*(1-y)+np.array([70,110,140])*y)*np.ones((h,w,1)); im = Image.fromarray(a.astype('u1')); d = ImageDraw.Draw(im)
        d.ellipse([110,120,230,240],fill=(250,226,170)); d.polygon([(0,330),(90,280),(170,322),(250,270),(340,316),(340,480),(0,480)],fill=(44,72,92))
        center(d,(0,24,w,80),'雨の日も、写る。',font(33,MINCHO),(60,40,34)); center(d,(0,400,w,440),'カラーフィルム  400',font(26,SANS),(240,232,212)); center(d,(0,440,w,468),'ミナト写真工業',font(17,THIN),(220,220,210))
    else:
        im = paper(w,h,(226,214,184)); d = ImageDraw.Draw(im); d.rectangle([24,96,316,316],fill=(54,60,62)); d.ellipse([110,138,232,260],fill=(28,30,32),outline=(190,190,184),width=6); d.ellipse([146,174,196,224],fill=(66,84,104)); d.rectangle([60,112,122,134],fill=(190,190,184)); d.rectangle([236,112,288,130],fill=(190,190,184))
        center(d,(0,20,w,86),'一眼で、町を見る。',font(32,MINCHO),(60,46,38)); center(d,(0,336,w,380),'カガミ 35',font(38,MINCHO),(150,56,44)); center(d,(0,400,w,440),'修理・下取り 承ります',font(22,MINCHO),(70,58,48))
    return im


def price(name,yen):
    im = Image.new('RGB',(170,86),(242,236,216)); d = ImageDraw.Draw(im); center(d,(0,6,170,40),name,font(22,MINCHO),(60,52,46)); center(d,(0,40,170,82),yen,font(28,MINCHO),(170,52,44)); return im


def filmboxes():
    """필름 상자 한 줄"""
    w,h = 640,120
    im = Image.new('RGB',(w,h),(60,54,46)); d = ImageDraw.Draw(im)
    for i in range(10):
        c,t = [((226,178,62),(60,44,30)),((74,128,92),(240,238,222)),((206,84,62),(246,236,214)),((226,226,218),(50,60,84))][int(rng.integers(4))]; x = i*64
        d.rectangle([x+1,0,x+61,h],fill=c); d.rectangle([x+1,76,x+61,h],fill=tuple(int(v*.72) for v in c)); center(d,(x,8,x+62,44),['400','100','200','400'][i%4],font(24,SANS),t); center(d,(x,44,x+62,72),'36枚',font(17,THIN),t)
    return im


def crate(text):
    im = Image.new('RGB',(300,170),(206,186,150)); a = np.asarray(im)+rng.normal(0,4,(170,300,1)); im = Image.fromarray(a.clip(0,255).astype('u1')); d = ImageDraw.Draw(im); center(d,(0,20,300,150),text,font(44,MINCHO),(92,62,46)); return im


def atlas():
    return sheet(dict(menu=chalkboard(),ledger=ledger(),ad0=advert(0),ad1=advert(1),films=filmboxes(),calendar=calendar(),clock=clock(),contact=contact(),
        p0=price('中古一眼','一二、八〇〇'),p1=price('標準レンズ','六、五〇〇'),p2=price('二眼','二四、〇〇〇'),p3=price('要修理','応相談'),
        junk=sign('ジャンク\nどれでも 五百円',360,150,42,(236,214,120),(150,44,38),edge=(150,44,38)),
        cold=sign('冷蔵フィルム',320,70,38,(70,112,128),(240,240,230)),tab=sign('現像・焼増し 受付',420,80,38,(232,224,200),edge=(120,104,84)),
        door=sign('OPEN\n珈琲・中古カメラ',300,150,34,(232,222,196),(74,50,38),edge=(120,90,66)),noren=sign('霧　屋',460,190,96,(48,80,84),(232,224,204)),
        note=sign('木曜　豆 届く\n三十キロ',400,300,46,(236,226,190),(70,64,84)),fix=sign('修理の目安\n分解掃除　八千円\nモルト交換　三千円\n露出計　要相談',390,450,40,(232,222,196),(74,50,38),edge=(120,90,66)),
        umbrella=sign('傘は こちらへ',300,70,34,(236,230,212)),bean=crate('珈琲豆\n深煎り'),parts=crate('部品・ネジ'),lens=crate('レンズ'),
        photo0=photo('hillside',(.3,.1,.95,.95),True),photo1=photo('ferry',(.45,.3,.95,.75),True),photo2=photo('hillside',(0,.25,.5,.9),True,tone=.8),photo3=photo('ferry',(0,.1,.6,.6)),
        **{f'till{i}':sign(t,90,120,96,(230,223,202),(38,34,32)) for i,t in enumerate('￥450')},
        jar0=sign('深煎り',150,80,34,(226,212,178)),jar1=sign('中煎り',150,80,34,(226,212,178))))


if __name__=='__main__':
    import sys
    atlas()[0].save(sys.argv[1],quality=92)
