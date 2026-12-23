"""보일러실에 붙는 글씨와 눈금판. 모두 지어낸 것이다."""
import numpy as np
from PIL import Image,ImageDraw
from science_art import SANS,MINCHO,THIN,font,center,sign,notice,calendar,sheet

RED = (176,44,38)


def gauge(unit,top,turn):
    n = 260; im = Image.new('RGB',(n,n),(236,232,216)); d = ImageDraw.Draw(im); c = n/2
    for k in range(31):
        a = np.radians(-135+k*9); r = 96 if k%5 else 84; d.line([(c+r*np.sin(a),c-r*np.cos(a)),(c+110*np.sin(a),c-110*np.cos(a))],fill=(40,42,44) if k<24 else RED,width=2 if k%5 else 5)
        if k%10==0: center(d,(c+62*np.sin(a)-24,c-62*np.cos(a)-16,c+62*np.sin(a)+24,c-62*np.cos(a)+16),str(top*k//30),font(26),(40,42,44))
    center(d,(0,176,n,214),unit,font(26),(40,42,44)); a = np.radians(turn); d.line([(c-22*np.sin(a),c+22*np.cos(a)),(c+88*np.sin(a),c-88*np.cos(a))],fill=(28,30,32),width=7); d.ellipse([c-11,c-11,c+11,c+11],fill=(28,30,32))
    return im


def radio():
    im = Image.new('RGB',(360,200),(138,63,53)); d = ImageDraw.Draw(im); d.rectangle([16,16,206,184],fill=(58,52,46))
    for i in range(12): d.line([(22,26+i*13),(200,26+i*13)],fill=(110,100,86),width=4)
    d.rectangle([222,22,344,92],fill=(226,214,176)); [d.line([(230+i*9,60),(230+i*9,78 if i%3 else 84)],fill=(60,54,46),width=2) for i in range(13)]; d.line([(276,28),(276,86)],fill=RED,width=3)
    for x in (252,314): d.ellipse([x-24,118,x+24,166],fill=(216,206,180)); d.line([(x,142),(x+12,124)],fill=(90,80,66),width=4)
    return im


def art():
    return dict(gauge0=gauge('kPa',300,38),gauge1=gauge('℃',120,62),radio=radio(),calendar=calendar(),
        plate=sign('二 号 釜',300,136,60,(58,60,58),(204,186,132)),fire=sign('消火器',200,64,40,RED,(244,240,230),SANS),fire2=sign('火気注意',300,114,60,(236,226,176),RED,SANS),
        rules=notice('釜場の心得',['一、火を入れる前に','　　水位を見ること','一、薪はよく乾いた','　　ものから','一、灰は冷ましてから','','　　　　朝霧湯'],tone=(232,222,196)))


def atlas():
    return sheet(art())


if __name__=='__main__':
    import sys
    atlas()[0].save(sys.argv[1],quality=92)
