"""창문 속 방들을 한 장에 모아 굽는다. 결과는 game/assets/rooms/panes_*.png 와 panes.json 이다.

    python3 tools/windows/make.py                      # 완성
    python3 tools/windows/make.py --samples 24 --only florist,tatami --out /tmp/panes   # 몇 방만 빨리

방의 앞면을 꽉 채우도록 창밖 REACH m 에서 본 그림(day 낮빛, lamp 등)과 그 깊이(deep)를 담는다.
back 은 앞에 놓인 물건을 걷어 낸 벽과 바닥이다. 비스듬히 보아 물건 뒤가 드러날 때 쓴다.
셰이더(game/shaders/Interior.gdshaderinc)는 깊이를 따라가며 걸을 때 안쪽이 움직여 보이게 한다.
NumPy, Pillow, SciPy 와 C 컴파일러(cc)가 필요하다. 모양은 rooms.py 에 있다.
"""
import argparse
import ctypes
import importlib.util
import json
import os
import subprocess
import sys
import tempfile
import time
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

HERE = Path(__file__).resolve().parent
sys.path.insert(0,str(HERE.parent/'rooms'))
import kit
import rooms

OUT = HERE.parents[1]/'game/assets/rooms'
REACH = 3.
TILE = (512,320)
COLS = 4
# view.c 의 재질 차례
KIND = dict(paint=0,gloss=0,wood=1,tatami=2,tile=3,cloth=4,glow=5,leaf=6,plank=7,paper=8,print=9,floral=10,steel=11,iron=11)


def lamp_type():
    """등의 칸 짜임은 실내를 굽는 tools/rooms/make.py 의 것을 쓴다. 파일 이름이 같아 따로 읽는다."""
    spec = importlib.util.spec_from_file_location('room_make',HERE.parent/'rooms/make.py')
    code = importlib.util.module_from_spec(spec); spec.loader.exec_module(code)
    return code.Lamp


def compiled():
    lib = Path(tempfile.mkdtemp())/'view.so'
    subprocess.run(['cc','-O3','-march=native','-ffast-math','-shared','-fPIC','-o',lib,HERE/'view.c','-lm','-lpthread'],check=True)
    return ctypes.CDLL(str(lib))


def draw(code,Lamp,plan,samples):
    room = kit.Room(); size,lamps = plan(room); w,h,d = size
    pos,uv,tint,kind,stay = [],[],[],[],[]
    for (where,mat),part in room.parts.items():
        p,q,c,t = (np.concatenate(part[k]) for k in ('p','uv','c','t'))
        pos.append(p[t]); uv.append(q[t]); tint.append(c[t[:,0],:3]); kind.append(np.full(len(t),KIND[mat])); stay.append(np.full(len(t),where=='shell'))
    pos,uv,tint = (np.ascontiguousarray(np.concatenate(a),'f4') for a in (pos,uv,tint)); kind = np.ascontiguousarray(np.concatenate(kind),'u1'); stay = np.concatenate(stay)
    # 창 앞으로 튀어나온 것이 없어야 앞면에서 본 그림이 성하다.
    if pos[...,2].max()>.03: raise ValueError(f'{plan.__name__}: 창 밖으로 {pos[...,2].max():.2f} m 튀어나온 물건')
    a,b,c,e = room.hole       # 낮빛이 드는 창
    lamps = [dict(o=(a,b,.02),u=(c-a,0,0),v=(0,e-b,0),n=(0,0,-1),kind=0,rgb=(1,1,1))]+lamps
    array = (Lamp*len(lamps))()
    for a,l in zip(array,lamps):
        for k in 'ouvn': getattr(a,k)[:] = [float(x) for x in l[k]]
        a.area = float(np.linalg.norm(np.cross(l['u'],l['v']))); a.kind = l['kind']; a.rgb[:] = [float(x) for x in l['rgb']]
    ptr = lambda a: a.ctypes.data_as(ctypes.c_void_p); start = time.time(); views = []
    for bared,(tw,th) in ((0,TILE),(1,(TILE[0]//2,TILE[1]//2))):
        out = np.zeros((th,tw,6),'f4'); deep = np.zeros((th,tw),'f4')
        keep = [np.ascontiguousarray(a[stay]) if bared else a for a in (pos,uv,tint,kind)]
        code.view(*map(ptr,keep),len(keep[0]),array,len(lamps),ptr(np.array([w,h,d,REACH],'f4')),tw,th,samples,os.cpu_count(),ptr(out),ptr(deep))
        views.append((np.concatenate([calm(out[...,:3],deep),calm(out[...,3:],deep)],-1),deep))
    print(f'[panes] {plan.__name__} 삼각형 {len(pos)} · {time.time()-start:.0f}초',flush=True)
    return size,views


def calm(a,deep):
    """잡티를 고른다. 깊이나 밝기가 다른 이웃은 섞지 않는다."""
    total = a.copy(); share = np.ones(a.shape[:2]+(1,),'f4'); guide = np.log(gaussian_filter(a,(.7,.7,0))+.004)
    for y in range(-2,3):
        for x in range(-2,3):
            if not (x or y): continue
            near = np.roll(a,(y,x),(0,1)); w = np.exp(-(x*x+y*y)/4.-(abs(np.roll(guide,(y,x),(0,1))-guide).max(-1)/.22)**2-(abs(np.roll(deep,(y,x),(0,1))-deep)/.05)**2)[...,None]
            total += near*w; share += w
    return total/share


def level(a):
    """방의 밝은 쪽(위 2%)이 놓일 자리에 맞춘 배율"""
    return .8/max(np.percentile(a.max(-1),98),1e-4)


def shown(a,gain):
    """가장 밝은 곳을 부드럽게 눌러 sRGB 로 담는다."""
    v = a*gain; v = np.where(v<.6,v,.6+.4*(1-np.exp(-(v-.6)/.4)))
    return (np.where(v<.0031308,v*12.92,1.055*np.maximum(v,1e-9)**(1/2.4)-.055)*255).round().clip(0,255).astype('u1')


def main():
    ask = argparse.ArgumentParser(description=__doc__,formatter_class=argparse.RawDescriptionHelpFormatter)
    ask.add_argument('--samples',type=int,default=256); ask.add_argument('--only',default=''); ask.add_argument('--out',type=Path,default=OUT)
    opts = ask.parse_args(); only = opts.only.split(',') if opts.only else [p.__name__ for p in rooms.ROOMS]
    code,Lamp = compiled(),lamp_type(); rows = -(-len(rooms.ROOMS)//COLS); w,h = TILE
    sheets = {f'{part}{back}':np.zeros((rows*h//k,COLS*w//k,3),'u1') for part in ('day','lamp') for back,k in (('',1),('_back',2))}
    sheets['deep'] = np.full((rows*h,COLS*w),255,'u1'); sizes = []
    for i,plan in enumerate(rooms.ROOMS):
        if plan.__name__ not in only: sizes.append([3.6,2.4,3.4]); continue
        size,((full,z),(bare,_)) = draw(code,Lamp,plan,opts.samples); sizes.append([round(v,3) for v in size])
        at = lambda k: np.s_[i//COLS*h//k:(i//COLS+1)*h//k,i%COLS*w//k:(i%COLS+1)*w//k]
        for part,rgb in (('day',slice(0,3)),('lamp',slice(3,6))):
            gain = level(full[...,rgb]); sheets[part][at(1)] = shown(full[...,rgb],gain); sheets[part+'_back'][at(2)] = shown(bare[...,rgb],gain)
        # 눈길이 그림 위에서 곧게 가도록 깊이도 원근으로 누른 값을 담는다. 0 은 창, 255 는 안쪽 벽
        sheets['deep'][at(1)] = (z/(REACH+z)*(REACH+size[2])/size[2]*255).round().clip(0,255)
    opts.out.mkdir(parents=True,exist_ok=True)
    for name,a in sheets.items(): Image.fromarray(a).save(opts.out/f'panes_{name}.png')
    (opts.out/'panes.json').write_text(json.dumps(dict(reach=REACH,cols=COLS,rows=rows,names=[p.__name__ for p in rooms.ROOMS],sizes=sizes),separators=(',',':')))
    print('[panes]',{p.name:p.stat().st_size//1024 for p in sorted(opts.out.glob('panes*'))},'KB')


if __name__=='__main__':
    main()
