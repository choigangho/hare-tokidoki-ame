"""가까운 창에 세울 방의 모형과 색 그림을 굽는다. 결과는 game/assets/rooms/pane_방이름.bin, pane_방이름_day.jpg, _lamp.jpg 다.

    python3 tools/windows/solid.py                          # 집의 방 열 가지, 20분쯤
    python3 tools/windows/solid.py --samples 16 --only tatami --out /tmp/solid

make.py 가 굽는 그림 다섯 장은 먼 창에 쓰고, 다가서면 world/PaneRooms.gd 가 이 모형으로 바꾼다. 모양은 둘 다 rooms.py 에 있다.
면마다 빛과 무늬를 함께 담으므로 게임에서는 그림 한 장만 읽는다.
"""
import argparse
import ctypes
import os
import struct
import sys
import time
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt

import make
import rooms
import kit

HOMES = 10
WIDTH = TALL = 1024          # 방마다 크기가 같아야 게임에서 겹 그림 한 장으로 묶인다
GAP = 3


class Front(kit.Room):
    """창에서 등을 돌린 면은 만들지 않는다."""
    def grid(s,mat,p,n,uv,tint,density=1.,**k):
        away = np.asarray(n,float)@s.spin.T
        got = super().grid(mat,p,n,uv,tint,density,**k)
        s.charts[-1]['hide'] = bool((away[...,2]<-.97).all()); return got


def settle(room):
    """칸을 줄 맞춰 놓고 칸마다 점의 자리와 방향을 잰다."""
    shown = [c for c in room.charts if not c['hide']]
    x = y = row = 0
    for c in sorted(shown,key=lambda c:(-c['h'],-c['w'])):
        if x+c['w']>WIDTH: x,y,row = 0,y+row+GAP,0
        c['x'],c['y'] = x,y; x += c['w']+GAP; row = max(row,c['h'])
    if y+row>TALL: raise ValueError(f'그림이 넘친다: {y+row}')
    tall = TALL
    where,at = [],[]
    for c in shown:
        t,s = np.mgrid[0:c['h'],0:c['w']]; s,t = .5+(s/(c['w']-1)-.5)*.985,.5+(t/(c['h']-1)-.5)*.985; rows,cols = c['p'].shape[:2]
        fi,fj = s*(cols-1),t*(rows-1); i,j = np.minimum(fi.astype(int),cols-2),np.minimum(fj.astype(int),rows-2); a,b = (fi-i)[...,None],(fj-j)[...,None]
        mix = lambda q: q[j,i]*(1-a)*(1-b)+q[j,i+1]*a*(1-b)+q[j+1,i]*(1-a)*b+q[j+1,i+1]*a*b
        # 곧은 조각으로 이은 둥근 면은 조각의 방향을 따라 재야 제 면에 닿는다.
        n = mix(np.broadcast_to(c['n'],c['p'].shape)); n = n/np.maximum(np.linalg.norm(n,axis=2,keepdims=True),1e-9)
        where.append(np.concatenate([mix(c['p']),n],-1).reshape(-1,6)); v,u = np.mgrid[c['y']:c['y']+c['h'],c['x']:c['x']+c['w']]; at.append(np.stack([v.ravel(),u.ravel()],1))
    return tall,np.concatenate(where),np.concatenate(at)


def shape(room,tall):
    """한 덩어리로 묶은 모형: 자리, 그림 자리, 삼각형"""
    pos,uv,tri,base = [],[],[],0
    for key,part in room.parts.items():
        p,t,m = (np.concatenate(part[k]) for k in ('p','t','m')); q = np.zeros((len(p),2))
        for c in room.charts:
            if c['key']==key and not c['hide']: q[c['base']:c['base']+len(c['st'])] = (np.array([c['x'],c['y']])+.5+c['st']*np.array([c['w']-1,c['h']-1]))/[WIDTH,tall]
        hide = np.array([c['hide'] for c in room.charts])[m]
        for pair in part.get('twin',[]): q[pair[:,0]] = q[pair[:,1]]; hide[pair[:,0]] = hide[pair[:,1]]
        t = t[~hide[t].any(1)]; use,back = np.unique(t,return_inverse=True)
        pos.append(p[use]); uv.append(q[use]); tri.append(back.reshape(-1,3)+base); base += len(use)
    return np.concatenate(pos).astype('<f4'),np.concatenate(uv).astype('<f4'),np.concatenate(tri).astype('<u4')


def main():
    ask = argparse.ArgumentParser(description=__doc__,formatter_class=argparse.RawDescriptionHelpFormatter)
    ask.add_argument('--samples',type=int,default=96); ask.add_argument('--only',default=''); ask.add_argument('--out',type=Path,default=make.OUT)
    opts = ask.parse_args(); opts.out.mkdir(parents=True,exist_ok=True)
    kit.Room = Front; code,Lamp = make.compiled(),make.lamp_type(); ptr = lambda a: a.ctypes.data_as(ctypes.c_void_p)
    for plan in rooms.ROOMS[:HOMES]:
        name = plan.__name__
        if opts.only and name not in opts.only.split(','): continue
        start = time.time()
        for kit.DENSITY in (88.,80.,72.,64.,56.):       # 물건이 많은 방은 조금 성기게 담는다
            room = Front(); size,lamps = plan(room)
            try: tall,where,at = settle(room); break
            except ValueError: pass
        # 먼 창의 그림과 밝기가 같아야 바뀌는 순간이 드러나지 않는다.
        _,((full,_),_) = make.draw(code,Lamp,plan,24)
        room_keep = [np.concatenate(a) for a in zip(*[[np.concatenate(part['p'])[t],np.concatenate(part['uv'])[t],np.concatenate(part['c'])[t[:,0],:3],np.full(len(t),make.KIND[key[1]])]
            for key,part in room.parts.items() for t in [np.concatenate(part['t'])]])]
        pos,uv,tint,kind = (np.ascontiguousarray(a,t) for a,t in zip(room_keep,('f4','f4','f4','u1')))
        a,b,c,e = room.hole; lights = [dict(o=(a,b,.02),u=(c-a,0,0),v=(0,e-b,0),n=(0,0,-1),kind=0,rgb=(1,1,1))]+lamps; array = (Lamp*len(lights))()
        for q,l in zip(array,lights):
            for k in 'ouvn': getattr(q,k)[:] = [float(v) for v in l[k]]
            q.area = float(np.linalg.norm(np.cross(l['u'],l['v']))); q.kind = l['kind']; q.rgb[:] = [float(v) for v in l['rgb']]
        where = np.ascontiguousarray(where,'f4'); got = np.zeros((len(where),6),'f4')
        code.dab(ptr(pos),ptr(uv),ptr(tint),ptr(kind),len(pos),array,len(lights),ptr(where),len(where),opts.samples,os.cpu_count(),ptr(got))
        sheet = np.zeros((tall,WIDTH,6),'f4'); sheet[at[:,0],at[:,1]] = got; full_at = np.zeros((tall,WIDTH),bool); full_at[at[:,0],at[:,1]] = True
        for c in room.charts:
            if not c['hide'] and min(c['w'],c['h'])>=6:
                cut = np.s_[c['y']:c['y']+c['h'],c['x']:c['x']+c['w']]; part = np.pad(sheet[cut],((2,2),(2,2),(0,0)),mode='reflect'); flat = np.zeros(part.shape[:2],'f4')
                sheet[cut] = np.concatenate([make.calm(part[...,:3],flat),make.calm(part[...,3:],flat)],-1)[2:-2,2:-2]
        near = distance_transform_edt(~full_at,return_distances=False,return_indices=True); sheet = sheet[near[0],near[1]]
        for part,rgb in (('day',slice(0,3)),('lamp',slice(3,6))):
            Image.fromarray(make.shown(sheet[...,rgb],make.level(full[...,rgb]))).save(opts.out/f'pane_{name}_{part}.jpg',quality=88,subsampling=0)
        p,q,t = shape(room,tall)
        (opts.out/f'pane_{name}.bin').write_bytes(b'PR01'+struct.pack('<II',len(p),t.size)+p.tobytes()+q.tobytes()+t.tobytes())
        print(f'[solid] {name} 점 {len(p)} 삼각형 {len(t)} · 1m 에 {kit.DENSITY:.0f}칸 · {time.time()-start:.0f}초 ·',[f.stat().st_size//1024 for f in sorted(opts.out.glob(f"pane_{name}[._]*"))],'KB',flush=True)


if __name__=='__main__':
    main()
