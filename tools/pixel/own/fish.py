"""미나모. 옆과 위에서 본 금붕어, 수초, 손글씨 가격표."""
from PIL import Image, ImageDraw, ImageFont
from random import Random
from brush import ART, FONTS, Canvas, HUSH
from parts import mortar
from ramen import plank

HUSH["min_front"] = (.38,.9,.75)

def facade():
    c=Canvas(176,224,"t2",871)
    mortar(c,0,0,176,125,"s",4)
    for x in (0,165):
        plank(c,x,0,11,224,"w",2,5)
    for x in (16,92):
        c.rect(x,36,68,58,"w1")
        for j in range(4):
            u=x+2+j*16.5
            c.rect(u,38,15,54,"b1")
            for y in range(40,92,3):
                c.rect(u,y,15,1,"t2" if j%2 else "b2")
            c.edge(u,38,15,54,"s3","k1",.45)
    plank(c,0,102,176,28,"w",2,6,False)
    c.rect(0,130,176,31,"t2")
    for x in range(0,176,5):
        c.line(x,130,x,224,"t1")
    for y in range(130,224,5): c.line(0,y,176,y,"t1")
    c.rect(11,132,154,26,"t1")
    c.edge(11,132,154,26,"t3","t0",.7)
    c.text("金魚",48,145,10,"s5",None,"min")
    c.text("みなも",103,145,16,"s6",None,"min",under="t0")
    c.drips(2,101,172,23,14)
    c.rect(10,160,156,64,None)
    c.save("min_front")


def draw():
    facade()
    rng = Random(73)
    def new(w,h):
        nonlocal im,d
        im = Image.new('RGBA',(w,h))
        d = ImageDraw.Draw(im)
    im=d=None
    def save(key):
        im.save(ART/('min_'+key+'.png'))
    for i,cols in enumerate([('ff5925','b12616','ffb242'),('fff1cc','db9769','ffffef'),('24223a','121624','57505a'),('ffb222','e35b12','ffef94')]):
        a,b,c=['#'+v for v in cols]
        new(48,28)
        d.polygon([(20,10),(26,2),(33,3),(36,11)],b)
        d.polygon([(21,11),(28,3),(32,4),(33,10)],a)
        d.polygon([(19,12),(11,6),(1,4),(7,10),(9,14),(4,24),(13,21),(20,16)],a)
        d.line([(2,4),(12,7),(18,12)],c)
        d.line([(6,22),(13,18),(16,15)],b)
        d.ellipse((16,7,44,22),b)
        d.ellipse((18,6,44,20),a)
        d.ellipse((25,16,41,20),c)
        if i==1:
            d.ellipse((32,6,42,12),'#ff4518')
            d.ellipse((20,10,26,16),'#ea3619')
        d.polygon([(28,14),(34,14),(24,24)],b)
        d.line([(22,9),(30,7),(34,8)],c)
        for x,y in [(24,12),(29,10),(31,12),(27,14)]:
            d.point((x,y),c)
        d.ellipse((36,10,41,15),c)
        d.ellipse((37,10,41,14),'#241522')
        d.point((39,11),'white')
        save('side'+str(i))
        new(48,28)
        d.polygon([(24,14),(4,1),(10,14),(3,26)],a)
        d.polygon([(23,14),(5,7),(11,14),(6,20)],b)
        d.polygon([(35,14),(24,2),(28,14),(24,25)],c)
        d.ellipse((14,9,44,19),b)
        d.ellipse((23,6,44,21),a)
        if i==1:
            d.ellipse((34,8,43,18),'#ff5317')
        d.line([(22,12),(32,10),(36,12)],c,2)
        for y in (7,18): d.ellipse((36,y,39,y+2),'#291c1c')
        save('top'+str(i))
    for k in range(3):
        new(72,90)
        for j in range(14):
            x=rng.randrange(15,56)
            for y in range(90,rng.randrange(0,65),-4):
                x+=rng.randrange(-3,4)
                sign=rng.choice([-1,1])
                d.line((x,90,x,y),'#18483d')
                d.polygon([(x,y+4),(x+sign*7,y),(x+sign*9,y-6),(x,y)],rng.choice(['#23654d','#123c39','#397b52','#649446','#588b67']))
        save('weed'+str(k))
    font=lambda n: ImageFont.truetype(str(FONTS/'ShipporiMincho-Regular-JIS.ttf'),n)
    for i,name in enumerate(['琉金','更紗','出目金','和金','丹頂','水草']):
        new(110,44)
        d.rectangle((0,0,109,43),'#e6d8b0')
        d.text((6,5),name,font=font(21),fill='#323537')
        d.text((68,20),str([600,800,500,300,900,250][i]),font=font(17),fill='#9f3922')
        d.line((5,34,61,34),'#ad5931')
        save('tag'+str(i))
    new(108,252)
    d.rectangle((0,0,107,251),'#153e4b')
    d.rectangle((4,4,103,247),outline='#94ada0')
    d.text((17,12),'金\n魚',font=font(70),fill='#f7e1bc')
    d.arc((20,197,89,227),0,355,fill='#87c1ba',width=2)
    d.ellipse((43,196,73,213),'#ee5b31')
    d.polygon([(49,204),(24,191),(25,215)],'#ee5b31')
    save('flag')

    new(54,124)
    d.rectangle((25,0,28,83),'#c59862')
    d.line((26,5,26,80),'#f5c683')
    for j in range(3,46,4):
        d.line((j,77,28+(j-25)//2,117),'#8ba898')
    for j in range(81,118,4): d.line((6,j,46,j),'#a1baac')
    d.ellipse((2,70,51,121),outline='#dbd1ab',width=3)
    save('net')
    for j,n in enumerate(['赤虫','浮上','金魚','水草']):
        new(32,32)
        d.rectangle((0,0,31,31),['#e6cf9f','#c5bdae','#ddcbae','#b3b59b'][j])
        d.line((0,4,32,4),'#7b3920',2)
        d.text((2,6),n,font=font(14),fill='#543b2e')
        d.line((0,26,32,26),'#937753',2)
        save('feed'+str(j))
