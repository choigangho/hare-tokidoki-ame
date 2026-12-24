"""tests/RoomProbe.gd 가 찍은 방의 여섯 면을 거칠기마다 흐려 game/assets/rooms/방_probe자리_빛.png 로 담는다.

    python3 tools/rooms/probe.py kiriya        # make.py 로 방을 구운 다음, 화면이나 xvfb-run 이 있는 곳에서

그림 한 장은 큐브맵 여섯 면을 옆으로, 128·64·…·4 화소 밉맵을 아래로 이어 붙인 것이다. 값은 (밝기/2)의 제곱근이다.
"""
import argparse
import json
import subprocess
import tempfile
from pathlib import Path
import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
GAME = HERE.parents[1]/'game'
OUT = GAME/'assets/rooms'
SHOT,SIZE,STEPS,GAIN,TOP = 256,128,6,3.,2.
VIEW = [((1,0,0),(0,1,0)),((-1,0,0),(0,1,0)),((0,1,0),(0,0,1)),((0,-1,0),(0,0,-1)),((0,0,1),(0,1,0)),((0,0,-1),(0,1,0))]   # RoomProbe.gd 의 TURN


def rays(n):
    """큐브맵 규약(+x -x +y -y +z -z)의 면마다 화소가 보는 쪽"""
    a = (np.arange(n)+.5)/n*2-1; s,t = np.meshgrid(a,a); o = np.ones_like(s)
    d = np.stack([np.stack(q,-1) for q in ((o,-t,-s),(-o,-t,s),(s,o,t),(s,-o,-t),(s,-t,o),(-s,-t,-o))]); return d/np.linalg.norm(d,axis=-1,keepdims=True)


def look(shots,d):
    """찍은 여섯 장에서 d 쪽의 밝기를 네 화소 섞어 읽는다"""
    out = np.zeros(d.shape); best = np.argmax(np.stack([d@np.array(f,float) for f,_ in VIEW],-1),-1)
    for k,(f,u) in enumerate(VIEW):
        f,u = np.array(f,float),np.array(u,float); m = best==k; q = d[m]; z = q@f; x = (q@np.cross(f,u)/z*.5+.5)*SHOT-.5; y = (.5-q@u/z*.5)*SHOT-.5
        x,y = x.clip(0,SHOT-1.001),y.clip(0,SHOT-1.001); i,j = x.astype(int),y.astype(int); a,b = (x-i)[:,None],(y-j)[:,None]; s = shots[k]
        out[m] = (s[j,i]*(1-a)+s[j,i+1]*a)*(1-b)+(s[j+1,i]*(1-a)+s[j+1,i+1]*a)*b
    return out


def soften(shots):
    fine = look(shots,rays(SIZE*2)); mips = [fine.reshape(6,SIZE,2,SIZE,2,3).mean((2,4))]
    for k in range(1,STEPS):
        n = SIZE>>k; g = min(64,n*2); src = rays(g); val = look(shots,rays(256)).reshape(6,g,256//g,g,256//g,3).mean((2,4)); a = np.arange(g)+.5; a = a/g*2-1; w = (1/(1+a[:,None]**2+a**2)**1.5)[None]*np.ones((6,1,1))
        width = 1.5708/n*1.1; S,Vv,w = src.reshape(-1,3),val.reshape(-1,3),w.reshape(-1); D = rays(n).reshape(-1,3); out = np.zeros_like(D)
        for i in range(0,len(D),512): q = np.exp((D[i:i+512]@S.T-1)/width**2)*w; out[i:i+512] = q@Vv/q.sum(1,keepdims=True)
        mips.append(out.reshape(6,n,n,3))
    return mips


def main():
    cli = argparse.ArgumentParser(); cli.add_argument('name'); cli.add_argument('--shots',type=Path); opts = cli.parse_args(); facts = json.loads((OUT/f'{opts.name}.json').read_text()); folder = opts.shots or Path(tempfile.mkdtemp())
    if not opts.shots: subprocess.run(['godot','--path',GAME,'--rendering-method','mobile','--audio-driver','Dummy','--script','res://tests/RoomProbe.gd','--','--room',opts.name,'--out',folder],stdout=subprocess.DEVNULL,timeout=170)
    for i in range(len(facts['probe'])):
        for layer in (('day','tube') if i==0 else ('safe',)):      # Room.gd echoes() 가 읽는 것만
            shots = [np.frombuffer((folder/f'{i}_{layer}_{k}.raw').read_bytes(),'f4').reshape(SHOT,SHOT,3)/GAIN for k in range(6)]; file = OUT/f'{opts.name}_probe{i}_{layer}.png'
            if max(s.max() for s in shots)<.004: file.unlink(missing_ok=True); continue
            sheet = np.zeros((SIZE*2,SIZE*6,3),'u1'); y = 0
            for m in soften(shots):
                n = m.shape[1]; v = (np.sqrt(m.clip(0,TOP)/TOP)*255).round().astype('u1'); sheet[y:y+n,:n*6] = np.concatenate(list(v),1); y += n
            Image.fromarray(sheet[:y]).save(file); print('[rooms]',file.name,file.stat().st_size//1024,'KB')


if __name__=='__main__':
    main()
