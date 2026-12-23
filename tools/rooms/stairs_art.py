"""학교 현관과 계단에 붙는 글씨. 모두 지어낸 것이다."""
from PIL import Image,ImageDraw
from science_art import SANS,MINCHO,THIN,font,center,sign,notice,clock,calendar,photo,sheet

BLUE,GREEN,RED = (58,92,128),(38,120,86),(176,44,38)


def storey(n):
    """계단 벽의 층 표시"""
    im = Image.new('RGB',(260,260),(236,232,218)); d = ImageDraw.Draw(im); d.ellipse([10,10,249,249],fill=(74,112,104))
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


def art():
    pics = {f'f{n}':storey(n) for n in (1,2,3,4)}
    pics.update(clock=clock(),calendar=calendar(),rota=rota(),
        guide=guide([('4','三年教室・地学室\n音楽室・美術室'),('3','二年教室・理科室\n化学室'),('2','一年教室・図書室\n会議室'),('1','職員室・保健室\n事務室')]),
        exit=sign('非常口',300,110,60,GREEN,(240,244,238),SANS),fire=sign('消火器',200,64,40,RED,(244,240,230),SANS),
        staff=sign('職 員 室',420,110,58),library=sign('図 書 室',420,110,58),physics=sign('理 科 室',420,110,58),lab=sign('地 学 室',420,110,58),
        slipper=sign('来客用スリッパ',420,90,42,edge=(120,120,120)),shoes=sign('ここで上ばきに\nはきかえましょう',420,150,42,(224,232,214),(52,84,66)),
        slow=sign('走らない',300,100,54,(236,226,176),(120,60,40)),water=sign('水を大切に',300,90,42,(214,228,236),(48,82,112)),shut=sign('開けたら閉める',300,80,34,edge=(120,120,120)),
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
