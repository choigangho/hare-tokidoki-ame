"""프레임에 눈금을 그려 모은다: python3 grid.py h030 141,143,145 나올이름"""
import sys
from where import WORK
from PIL import Image,ImageDraw
def sheet(c,ns,out,k=2,cols=2,box=None):
    ims=[]
    for n in ns:
        im=Image.open(WORK/f'f/{c}/{n:04d}.png').convert('RGB'); b=box or (0,0,*im.size); im=im.crop(b).resize(((b[2]-b[0])*k,(b[3]-b[1])*k),3); d=ImageDraw.Draw(im,'RGBA')
        for x in range(b[0]-b[0]%10+10,b[2],10): d.line([((x-b[0])*k,0),((x-b[0])*k,im.height)],fill=(255,0,255,120 if x%50==0 else 38)); (x%50==0) and d.text(((x-b[0])*k+2,0),str(x),fill=(255,0,0))
        for y in range(b[1]-b[1]%10+10,b[3],10): d.line([(0,(y-b[1])*k),(im.width,(y-b[1])*k)],fill=(255,0,255,120 if y%50==0 else 38)); (y%50==0) and d.text((2,(y-b[1])*k),str(y),fill=(255,0,0))
        d.text((im.width-50,3),f'#{n}',fill=(255,0,0)); ims.append(im)
    w,h=ims[0].size; s=Image.new('RGB',((w+3)*cols,(h+3)*((len(ims)+cols-1)//cols)))
    for i,m in enumerate(ims): s.paste(m,(i%cols*(w+3),i//cols*(h+3)))
    s.save(WORK/out)
if __name__=='__main__':
    c=sys.argv[1]; ns=[int(x) for x in sys.argv[2].split(',')]
    for i in range(0,len(ns),6): sheet(c,ns[i:i+6],f'{sys.argv[3]}{i//6}.png')
