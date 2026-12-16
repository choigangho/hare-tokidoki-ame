"""창 중심에서 바깥쪽 180도를 훑어 방향별로 하늘이 열리는 각도를 기록한다."""
import struct
import zlib

import numpy as np
from ground import H, W, X0, Y0, SCALE, VOID, draw


def mark(p,n,t,uv,panes):
    # UV의 정수 칸은 반사 지도 행 번호, 칸 안쪽 0~1은 기존 커튼 좌표다.
    ids = t.reshape(-1,6)
    q = p[ids]
    keep = (q[:,2,1]-q[:,0,1]>.32)&(np.linalg.norm(q[:,1]-q[:,0],axis=1)>.42)
    keep &= abs(n[ids[:,0],1])<.01
    rows = np.arange(len(panes),len(panes)+keep.sum())
    if len(rows) and rows[-1]>=8192:
        raise ValueError('창 반사 지도 행 수 초과')
    uv[ids[keep]] += np.column_stack([8+2*(rows%64),2*(rows//64)])[:,None,:]
    panes.extend(np.column_stack([q[keep].mean(1),n[ids[keep,0]]]))


def bake(panes,read,tmp):
    height = np.full((H,W),VOID,dtype='f')
    for path in (tmp/'SM_Terrain.glb',tmp/'home/SM_Houses.glb',tmp/'SM_Buildings.glb',tmp/'SM_Story.glb'):
        for name,_,p,_,_,t in read(path):
            if name=='T_ground' or name.startswith(('H_roof','B_roof','S_kawara')):
                draw(height,p,t)
    # 처마 바로 아래는 건너뛰고 먼 지붕일수록 간격을 넓혀 표본을 얻는다.
    width = 128
    angle = ((np.arange(width,dtype='f')+.5)/width-.5)*np.pi
    distance = np.geomspace(.95,68,48,dtype='f')
    atlas = np.empty((len(panes),width),dtype='u1')
    for start in range(0,len(panes),64):
        group = np.asarray(panes[start:start+64],dtype='f')
        x,h,z,nx,_,nz = group.T[:,:,None,None]
        dx = nx*np.cos(angle)+nz*np.sin(angle)
        dz = nz*np.cos(angle)-nx*np.sin(angle)
        ix = np.rint((x-X0+dx*distance[:,None])*SCALE).astype(int)
        iy = np.rint((-z-Y0-dz*distance[:,None])*SCALE).astype(int)
        use = (ix>=0)&(ix<W)&(iy>=0)&(iy<H)&(distance[:,None]*np.cos(angle)>.78)
        top = np.where(use,height[iy.clip(0,H-1),ix.clip(0,W-1)],VOID)
        horizon = np.maximum(-.55,((top-h)/distance[:,None]).max(axis=1))
        atlas[start:start+len(group)] = np.rint((.5+np.arctan(horizon)/np.pi)*255)
    (tmp/'window_view.bin').write_bytes(struct.pack('<4sII',b'WV12',width,len(panes))+zlib.compress(atlas.tobytes()))
    print(f'[town12] 창 반사 {len(panes)}곳, 방향 {width}개')
