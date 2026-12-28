"""장면이 바뀌는 곳을 찾아 샷으로 나눈다: python3 shots.py h030"""
import subprocess,sys,numpy as np
from PIL import Image,ImageDraw
from pathlib import Path
from where import WORK
# 장면이 바뀌는 곳을 찾아 샷마다 첫·가운데·끝 그림을 모은다
for n in sys.argv[1:]:
    d=WORK/f'f/{n}'; d.mkdir(parents=True,exist_ok=True)
    if not any(d.iterdir()): subprocess.run(['ffmpeg','-loglevel','error','-i',str(WORK/f'c/{n}.mp4'),'-start_number','0',str(d/'%04d.png')])
    fs=sorted(d.glob('*.png')); a=[np.asarray(Image.open(f).convert('RGB').resize((32,18))).astype(float) for f in fs]
    h=[np.concatenate([np.histogram(x[...,c],12,(0,256))[0] for c in range(3)])/576 for x in a]
    q=[abs(a[i+1]-a[i]).mean()/40+abs(h[i+1]-h[i]).sum()/2 for i in range(len(a)-1)]
    cut=[0]+[i+1 for i in range(len(q)) if q[i]>1.15 and q[i]>=max(q[max(0,i-3):i+4])]+[len(a)]
    S=[(cut[i],cut[i+1]-1) for i in range(len(cut)-1)]; print(n,len(a),S)
    w,hh=240,int(240*Image.open(fs[0]).height/Image.open(fs[0]).width); im=Image.new('RGB',(w*8,(hh+2)*len(S)))
    for r,(s,e) in enumerate(S):
        for c in range(8):
            f=s+round((e-s)*c/7); m=Image.open(fs[f]).convert('RGB').resize((w,hh)); ImageDraw.Draw(m).text((2,2),str(f),fill=(255,0,0)); im.paste(m,(c*w,r*(hh+2)))
    im.save(WORK/f'sh_{n}.png')
