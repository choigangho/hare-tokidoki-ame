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
from scipy.ndimage import uniform_filter
import kit

HERE = Path(__file__).resolve().parent
OUT = HERE.parents[1]/'game/assets/rooms'
# 되비치는 색을 셀 때 쓰는 재질별 배율. 그림과 결이 있는 재질은 평균 밝기로 어림한다.
GAIN = dict(pic=.55,chalk=.10,plank=.80,wood=.80,seat=.80,worn=.85,board=.92,stone=.9)


class Lamp(ctypes.Structure):
    _fields_ = [('o',ctypes.c_float*3),('u',ctypes.c_float*3),('v',ctypes.c_float*3),('n',ctypes.c_float*3),('area',ctypes.c_float),('kind',ctypes.c_int),('rgb',ctypes.c_float*3)]


def trace(room,lamps,sun,samples,passes):
    folder = Path(tempfile.mkdtemp()); lib = folder/'light.so'
    subprocess.run(['cc','-O3','-march=native','-ffast-math','-shared','-fPIC','-o',lib,HERE/'light.c','-lm','-lpthread'],check=True)
    code = ctypes.CDLL(str(lib))
    pos,uv,alb,thin = [],[],[],[]
    flat = np.array([c['thin'] for c in room.charts])
    for (obj,mat),q in room.parts.items():
        if obj in ('panes','frost') or mat in ('glass','clear','tube0','tube1','tube2','safe'):
            continue
        t = q['t']; pos.append(q['p'][t]); uv.append(q['uv2'][t]); alb.append(q['c'][t[:,0]]*GAIN.get(mat,1.)); thin.append(flat[q['m'][t[:,0]]])
    pos,uv,alb,thin = [np.ascontiguousarray(np.concatenate(a),dtype=d) for a,d in ((pos,'f4'),(uv,'f4'),(alb,'f4'),(thin,'u1'))]
    skip = np.array([c['key'][0] in ('panes','frost') for c in room.charts]); lit = ~np.repeat(skip,[c['w']*c['h'] for c in room.charts])
    texels = np.ascontiguousarray(room.texels[lit],dtype='f4'); owner = np.full((room.height,room.width),-1,'i4')
    for i,c in enumerate(room.charts): owner[c['y']:c['y']+c['h'],c['x']:c['x']+c['w']] = i
    array = (Lamp*len(lamps))()
    for a,l in zip(array,lamps):
        for k in 'ouvn': getattr(a,k)[:] = [float(x) for x in l[k]]
        a.area = float(np.linalg.norm(np.cross(l['u'],l['v']))); a.kind = l['kind']; a.rgb[:] = [float(x) for x in l['rgb']]
    out = np.zeros((room.height,room.width,10),'f4'); ptr = lambda a: a.ctypes.data_as(ctypes.c_void_p); start = time.time()
    sun = np.asarray(sun,'f4')
    code.bake(ptr(pos),ptr(uv),ptr(alb),ptr(thin),len(pos),ptr(texels),len(texels),ptr(owner),room.width,room.height,array,len(lamps),ptr(sun),samples,passes,os.cpu_count(),ptr(out))
    print(f'[rooms] 삼각형 {len(pos)} · 빛 그림 {room.width}x{room.height} · {time.time()-start:.0f}초')
    # 큰 면의 잡티만 고른다. 그림자 경계는 밝기 차이로 가려 남긴다.
    for c in room.charts:
        if min(c['w'],c['h'])<7: continue
        k = (slice(c['y'],c['y']+c['h']),slice(c['x'],c['x']+c['w'])); a = out[k]
        for part in (slice(0,3),slice(3,6),slice(9,10)):
            q = a[...,part]; m = uniform_filter(q,(3,3,0),mode='nearest'); d = abs(m-q).max(-1,keepdims=True)/(m.max(-1,keepdims=True)+1e-4); w = np.exp(-(d/.16)**2); q[:] = q*(1-w)+m*w
    return out


def main():
    cli = argparse.ArgumentParser(); cli.add_argument('name'); cli.add_argument('--quick',action='store_true'); cli.add_argument('--samples',type=int,default=1024); cli.add_argument('--out',type=Path,default=OUT); opts = cli.parse_args()
    plan = importlib.import_module(opts.name); art = importlib.import_module(opts.name+'_art')
    opts.out.mkdir(parents=True,exist_ok=True); path = lambda end: opts.out/(opts.name+end)
    pics,at = art.atlas(); pics.save(path('_art.jpg'),quality=90,subsampling=0)
    room = kit.Room(); lamps,facts = plan.build(room,at); room.pack()
    room.write(path('.glb'))
    out = trace(room,lamps,plan.SUN,64 if opts.quick else opts.samples,3 if opts.quick else 6)
    # 제곱근으로 담아 어두운 곳의 단계를 살린다. 셰이더가 RANGE 를 곱해 되돌린다.
    facts['range'] = [1.6,1.6,1.]
    for name,part,top in (('day',slice(0,3),1.6),('tube',slice(3,6),1.6),('sun',slice(6,9),1.)):
        a = np.sqrt(np.clip(out[...,part]/top,0,1))*255
        a += np.random.default_rng(3).uniform(-.5,.5,a.shape[:2])[...,None]
        Image.fromarray(a.round().clip(0,255).astype('u1')).save(path(f'_{name}.png'))
    a = np.sqrt(np.clip(out[...,9],0,1))*255; Image.fromarray(a.round().astype('u1')).save(path('_safe.png'))
    facts['solids'] = room.solids
    path('.json').write_text(json.dumps(facts,separators=(',',':')))
    print('[rooms]',{p.name:p.stat().st_size//1024 for p in sorted(opts.out.glob(opts.name+'*'))},'KB')


if __name__=='__main__':
    main()
