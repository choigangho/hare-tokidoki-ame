"""게임 영상을 원본에 겹친다: python3 overlay.py look | 나올.mp4"""
import sys
from where import WORK,ROOT
from PIL import Image,ImageDraw,ImageFont
import numpy as np,glob,subprocess
from ann import uniq
fs=sorted(glob.glob(str(WORK/'game/*.png'))); a=[np.asarray(Image.open(f).resize((64,36)).convert('L')).astype(int) for f in fs[:32]]
d=[abs(a[i+1]-a[i]).mean() for i in range(len(a)-1)]; S=int(np.argmax([0]*6+d[6:]))+1; print('시작',S,len(fs))
U=[n for n in range(67,126) if n==67 or n%5!=1]
B=(80,94,284,236); P=(640,446)
FT=ImageFont.truetype(glob.glob(str(ROOT/'game/assets/fonts/**/*.[to]tf'),recursive=True)[0],26)
def pair(n):
    k=uniq(n); g=Image.open(fs[S-1+k] if k else fs[S]).convert('RGB'); s=g.width/498
    return Image.open(WORK/f'f/h030/{n:04d}.png').convert('RGB').crop(B).resize(P,3),g.crop([round(v*s) for v in B]).resize(P,1)
def page(n,say):
    o,g=pair(n); im=Image.new('RGB',(1920,500),(18,18,22)); dr=ImageDraw.Draw(im)
    for i,(m,t) in enumerate(((o,'원본'),(g,'나기'),(Image.blend(o,g,.5),'겹친 것'))): im.paste(m,(i*640,54)); dr.text((i*640+14,12),t,font=FT,fill=(240,240,240))
    dr.text((1900,12),say,font=FT,fill=(255,200,90),anchor='ra'); return im
if __name__=='__main__':
    if sys.argv[1]=='look':
        N=[69,74,79,82,83,84,85,87,89,92,94,97,99,102,104,107,112,117,122,124]
        s=Image.new('RGB',(4*480,5*335))
        for i,n in enumerate(N): o,g=pair(n); m=Image.blend(o,g,.5).resize((480,335)); ImageDraw.Draw(m).text((3,3),f'#{n}',fill=(255,0,0)); s.paste(m,(i%4*480,i//4*335))
        s.save(WORK/'overlay.png')
    else:
        p=subprocess.Popen(['ffmpeg','-loglevel','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s','1920x500','-r','24','-i','-','-c:v','libx264','-crf','17','-pix_fmt','yuv420p','-movflags','+faststart',sys.argv[1]],stdin=subprocess.PIPE)
        for rep,say in ((1,'제 속도'),(1,'제 속도'),(5,'5배 느리게')):
            for n in U:
                b=page(n,say).tobytes()
                for _ in range(rep): p.stdin.write(b)
            for _ in range(8): p.stdin.write(b)
        p.stdin.close(); p.wait()
