"""체육관에 붙는 그림과 글씨. 교가와 표어, 교표까지 모두 지어낸 것이다."""
import numpy as np
from PIL import Image,ImageDraw
from science_art import SANS,MINCHO,THIN,font,center,sign,notice,clock,sheet

INK,GREEN,RED = (44,48,54),(38,120,86),(176,44,38)


def crest():
    """둥근 바탕에 물결과 해"""
    n = 440; im = Image.new('RGB',(n,n),(226,216,188)); d = ImageDraw.Draw(im); blue,gold = (44,74,104),(196,156,72)
    d.ellipse([14,14,n-15,n-15],fill=blue); d.ellipse([30,30,n-31,n-31],outline=gold,width=6)
    d.pieslice([130,92,310,272],180,360,fill=gold)
    for k in range(7):
        a = np.pi*(k+.5)/7; d.line([(220+104*np.cos(a),182-104*np.sin(a)),(220+134*np.cos(a),182-134*np.sin(a))],fill=gold,width=8)
    for j in range(3):
        x = np.linspace(78+j*14,362-j*14,60); d.line([(q,204+j*24+8*np.sin(q*.075+j*1.4)) for q in x],fill=(226,232,230),width=9)
    center(d,(0,286,n,390),'朝霧',font(72,MINCHO),(238,232,214))
    return im


def song():
    """교가"""
    w,h = 1000,686; im = Image.new('RGB',(w,h),(232,224,202)); d = ImageDraw.Draw(im)
    f = font(46,MINCHO); x = w-86
    def column(text,x,y,face,step):
        for i,ch in enumerate(text): center(d,(x-30,y+i*step,x+30,y+i*step+step),ch,face,INK)
    column('朝霧高等学校校歌',x,46,font(52,MINCHO),70); x -= 116
    for k,verse in enumerate((('朝霧はるる 坂の上','ひかり寄せくる 瀬戸の波','学びの窓を 開くとき','あしたの風は 胸にあり'),('雨降る道も かさならべ','石の階 ともにゆく','遠き船路を 望みつつ','われらの声よ 海をこえ'))):
        column('一二'[k],x+38,46,font(30,MINCHO),40)
        for line in verse: column(line,x,70,font(38,MINCHO),47); x -= 88
        x -= 34
    d.rectangle([10,10,w-11,h-11],outline=(150,124,84),width=4)
    return im


def score():
    """꺼진 전광판"""
    im = Image.new('RGB',(560,273),(26,30,34)); d = ImageDraw.Draw(im); dim = (58,44,42)
    def seven(x,y,s):
        t = s*.16
        for a in ((x+t,y,x+s-t,y+t),(x+t,y+s*.92,x+s-t,y+s*.92+t),(x+t,y+s*1.84,x+s-t,y+s*1.84+t),(x,y+t,x+t,y+s*.92),(x+s-t,y+t,x+s,y+s*.92),(x,y+s*.92+t,x+t,y+s*1.84),(x+s-t,y+s*.92+t,x+s,y+s*1.84)): d.rectangle(a,fill=dim)
    for x in (34,104,398,468): seven(x,92,56)
    for x in (212,262,312): seven(x+4,120,34)
    for x,t in ((34,'ホーム'),(398,'ビジター')): center(d,(x-10,30,x+136,76),t,font(28,SANS),(210,212,204))
    center(d,(200,30,360,76),'得点',font(28,SANS),(210,212,204))
    return im


def flip():
    """넘기는 점수판"""
    im = Image.new('RGB',(504,300),(47,74,64)); d = ImageDraw.Draw(im)
    for x,t in ((26,'2'),(126,'1'),(278,'1'),(378,'8')):
        d.rectangle([x,64,x+96,270],fill=(238,234,222)); center(d,(x,64,x+96,262),t,font(170,SANS),(176,44,38) if x>200 else (40,60,96)); d.line([(x,166),(x+96,166)],fill=(190,186,174),width=2)
    for x,t in ((26,'紅'),(278,'白')): center(d,(x,8,x+196,58),t,font(38,MINCHO),(238,234,222))
    return im


def number(n):
    return sign('一二三四五六'[n-1],120,77,58,(196,156,98),(52,38,28))


def lost():
    """우산 통 위의 안내"""
    im = Image.new('RGB',(330,440),(240,234,214)); d = ImageDraw.Draw(im); d.rectangle([0,0,330,86],fill=(74,100,128)); center(d,(0,4,330,82),'忘れ物',font(52,MINCHO),(244,241,230))
    for i,t in enumerate(('持ち主の','わからない傘です','','ご自由に','お使いください')): center(d,(0,108+i*58,330,162+i*58),t,font(35,MINCHO),INK)
    d.rectangle([2,2,327,437],outline=(120,124,120),width=3)
    return im


def art():
    return dict(crest=crest(),song=song(),score=score(),flip=flip(),clock=clock(),lost=lost(),**{f'n{k}':number(k) for k in range(1,7)},
        motto=sign('一球一心    最後まで声を出そう',900,150,58,(238,232,214),(150,48,40)),
        exit=sign('非常口',300,110,60,GREEN,(240,244,238),SANS),fire=sign('消火器',200,64,40,RED,(244,240,230),SANS),
        gym=sign('体 育 館',420,84,54),store=sign('体 育 倉 庫',420,110,56),slipper=sign('来客用スリッパ',420,90,42,edge=(120,120,120)),
        hours=notice('体育館の使用について',['・上ばきにはきかえる','・最後の部は消灯と','　戸じまりの確認','・床で飲食しない','','　　　　体育科'],head=(74,112,104)),
        rules=notice('部活動 割当表',['月  バレー ／ 卓球','火  バスケット','水  バドミントン','木  バレー','金  バスケット ／ 卓球','土  申込み順'],head=(120,92,62)),
        clubs=notice('部員募集',['写真部  地学室へ','（雨の日がおすすめ）','','天文部  屋上にて','毎週木曜  晴れたら'],tone=(226,234,226)),
        health=notice('ほけんだより',['・水分をとりましょう','・朝ごはんを食べよう','・ねむれない日は','　保健室へどうぞ'],head=(150,94,104)))


def atlas():
    return sheet(art())


if __name__=='__main__':
    import sys
    atlas()[0].save(sys.argv[1],quality=92)
