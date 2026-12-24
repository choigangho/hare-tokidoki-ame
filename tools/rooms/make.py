"""실내를 만들어 game/assets/rooms 에 담는다.

    python3 tools/rooms/make.py science            # 완성(광선 1024 개, 몇 분)
    python3 tools/rooms/make.py science --quick    # 배치만 볼 때
    python3 tools/rooms/make.py stairs --samples 400   # 큰 방은 조금 덜 재도 고르다
NumPy, SciPy, Pillow 와 C 컴파일러(cc)가 필요하다.
"""
import argparse
import ctypes
import importlib
import json
import os
import subprocess
import tempfile
import time
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import convolve1d,gaussian_filter
import kit

HERE = Path(__file__).resolve().parent
OUT = HERE.parents[1]/'game/assets/rooms'
# 되비치는 색을 셀 때 쓰는 재질별 배율. 그림과 결이 있는 재질은 평균 밝기로 어림한다.
SPAN = 9.                 # Room.gdshader 의 LOG_SPAN 과 같다
GAIN = dict(pic=.55,chalk=.10,plank=.80,wood=.80,seat=.80,worn=.85,board=.92,stone=.9)


class Lamp(ctypes.Structure):
    _fields_ = [('o',ctypes.c_float*3),('u',ctypes.c_float*3),('v',ctypes.c_float*3),('n',ctypes.c_float*3),('area',ctypes.c_float),('kind',ctypes.c_int),('rgb',ctypes.c_float*3)]


def calm(a,ok):
    """되비친 빛의 잡티를 고른다. 밝기가 크게 다른 이웃과 묻힌 칸(ok 가 거짓)은 섞지 않는다. 칸을 1·2·4 로 벌려 세 번 훑는다."""
    ok = ok[...,None].astype('f4')
    for part in (slice(0,3),slice(3,6),slice(9,10)):
        q = a[...,part]
        for step,keep in ((1,.12),(2,.08),(4,.05)):
            if min(q.shape[:2])<=4*step: break
            k = np.zeros(4*step+1); k[::step] = np.array([1,4,6,4,1])/16
            soft = lambda v: convolve1d(convolve1d(v,k,0,mode='constant'),k,1,mode='constant')
            near = soft(ok); m = soft(q*ok)/np.maximum(near,1e-4)
            d = abs(m-q).max(-1,keepdims=True)/(m.max(-1,keepdims=True)+1e-4); w = np.exp(-(d/keep)**2)*ok*(near>.05); q[:] = q*(1-w)+m*w


def packed(a,top):
    """로그로 담아 어두운 곳도 한 단계가 3%를 넘지 않게 한다. 셰이더의 unpack 이 되돌린다."""
    v = np.log2(1+np.clip(a/top,0,1)*(2**SPAN-1))/SPAN*255
    v += np.random.default_rng(3).uniform(-.3,.3,a.shape[:2]+(1,)*(a.ndim-2))*(v>.5)
    return v.round().clip(0,255).astype('u1')


def trace(room,lamps,sun,samples,passes,lift=1.):
    folder = Path(tempfile.mkdtemp()); lib = folder/'light.so'
    subprocess.run(['cc','-O3','-march=native','-ffast-math','-shared','-fPIC','-o',lib,HERE/'light.c','-lm','-lpthread'],check=True)
    code = ctypes.CDLL(str(lib))
    pos,uv,alb,thin = [],[],[],[]
    flat = np.array([c['thin'] for c in room.charts]); stuck = np.array([c['decal'] for c in room.charts])
    for (obj,mat),q in room.parts.items():
        if obj in ('panes','frost') or mat in ('glass','clear','halo','veil','tube0','tube1','tube2','safe'):
            continue
        t = q['t']; t = t[~stuck[q['m'][t[:,0]]]]; pos.append(q['p'][t]); uv.append(q['uv2'][t]); alb.append(q['c'][t[:,0],:3]*GAIN.get(mat,1.)); thin.append(flat[q['m'][t[:,0]]])
    pos,uv,alb,thin = [np.ascontiguousarray(np.concatenate(a),dtype=d) for a,d in ((pos,'f4'),(uv,'f4'),(alb,'f4'),(thin,'u1'))]
    skip = np.array([c['key'][0] in ('panes','frost') for c in room.charts]); lit = ~np.repeat(skip,[c['w']*c['h'] for c in room.charts])
    texels = np.ascontiguousarray(room.texels[lit],dtype='f4'); owner = np.full((room.height,room.width),-1,'i4')
    for i,c in enumerate(room.charts): owner[c['y']:c['y']+c['h'],c['x']:c['x']+c['w']] = i
    array = (Lamp*len(lamps))()
    for a,l in zip(array,lamps):
        for k in 'ouvn': getattr(a,k)[:] = [float(x) for x in l[k]]
        a.area = float(np.linalg.norm(np.cross(l['u'],l['v']))); a.kind = l['kind']; a.rgb[:] = [float(x) for x in l['rgb']]
    out = np.zeros((room.height,room.width,13),'f4'); base = np.zeros_like(out); sound = np.zeros(out.shape[:2],'u1'); ptr = lambda a: a.ctypes.data_as(ctypes.c_void_p); start = time.time()
    sun = np.asarray(sun,'f4')
    code.bake(ptr(pos),ptr(uv),ptr(alb),ptr(thin),len(pos),ptr(texels),len(texels),ptr(owner),room.width,room.height,array,len(lamps),ptr(sun),samples,passes,os.cpu_count(),ptr(out),ptr(base),ptr(sound))
    print(f'[rooms] 삼각형 {len(pos)} · 빛 그림 {room.width}x{room.height} · {time.time()-start:.0f}초')
    # 바로 온 빛은 그대로 두고 되비친 빛만 고른다. 함께 고르면 창살 그림자와 이끼의 굴곡까지 뭉개진다.
    bounce = out-base
    for c in room.charts:
        if min(c['w'],c['h'])>=5: at = np.s_[c['y']:c['y']+c['h'],c['x']:c['x']+c['w']]; calm(bounce[at],sound[at])
    # 어두운 방에 눈이 익은 만큼 볕 말고는 밝힌다. 바로 온 낮빛은 덜 밝혀 창가가 타지 않는다.
    base[...,:3] *= lift**.5
    return base+bounce*np.array([lift]*9+[1.]*4,'f4')


def main():
    cli = argparse.ArgumentParser(); cli.add_argument('name'); cli.add_argument('--quick',action='store_true'); cli.add_argument('--samples',type=int,default=1024); cli.add_argument('--out',type=Path,default=OUT); opts = cli.parse_args()
    plan = importlib.import_module(opts.name); art = importlib.import_module(opts.name+'_art')
    kit.DENSITY = getattr(plan,'DENSITY',kit.DENSITY)      # 작고 가까이서 보는 방은 그림자를 더 또렷하게 굽는다
    opts.out.mkdir(parents=True,exist_ok=True); path = lambda end: opts.out/(opts.name+end)
    pics,at = art.atlas(); pics.save(path('_art.jpg'),quality=90,subsampling=0)
    room = kit.Room(); lamps,facts = plan.build(room,at); room.pack()
    room.write(path('.glb'))
    out = trace(room,lamps,plan.SUN,64 if opts.quick else opts.samples,3 if opts.quick else 6,getattr(plan,'LIFT',1.))
    out[...,6:9] *= getattr(plan,'HAZE',1.)
    # 낮빛·등·안전등은 로그로, 해는 제곱근으로 담는다. range 는 그림마다 가장 밝은 값이다.
    tops = {}
    for name,part in (('day',slice(0,3)),('tube',slice(3,6)),('safe',9)):
        a = out[...,part]; tops[name] = float(np.clip(np.percentile(a[a>0],99.95) if (a>0).any() else 1.,.05,1.6))
        Image.fromarray(packed(a,tops[name])).save(path(f'_{name}.png'))
    Image.fromarray((np.sqrt(np.clip(out[...,6:9],0,1))*255).round().astype('u1')).save(path('_sun.png'))
    # 빛이 오는 쪽. 셰이더가 결의 기울기에 빛을 비춘다. 매끈하게 변하므로 칸 안에서 흐리고 6비트로 줄인다.
    way = out[...,10:13]; way /= np.maximum(np.linalg.norm(way,axis=-1,keepdims=True),1e-9)
    for c in room.charts:
        if min(c['w'],c['h'])>=5: q = way[c['y']:c['y']+c['h'],c['x']:c['x']+c['w']]; q[:] = gaussian_filter(q,(1.4,1.4,0),mode='nearest')
    way /= np.maximum(np.linalg.norm(way,axis=-1,keepdims=True),1e-9); Image.fromarray(((way*.5+.5)*63).round().clip(0,63).astype('u1')*4).save(path('_way.png'))
    facts['range'] = [round(tops[k],4) for k in ('day','tube','safe')]
    facts['solids'] = room.solids
    path('.json').write_text(json.dumps(facts,separators=(',',':')))
    print('[rooms]',{p.name:p.stat().st_size//1024 for p in sorted(opts.out.glob(opts.name+'*'))},'KB')


if __name__=='__main__':
    main()
