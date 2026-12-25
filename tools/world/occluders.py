"""시야를 막는 큰 면만 모아 occluders.bin을 만든다. 엔진은 이 면 뒤에 완전히 숨은 물건을 그리지 않는다.

실제로 그리는 모양보다 결코 크지 않아야 한다. 집과 석축은 넓은 삼각형만 그대로 쓰고,
땅은 둘레에서 가장 낮은 높이를 이은 성긴 면으로 바꾼다.
"""
import json
from pathlib import Path
import struct
import zlib

import numpy as np

from occluder_key import PAIRS, marks

SOLID = {'Facade','Body','Roof','Wall','Blockwork','Masonry','School','Shrine'}
GROUND = {'Soil','Paving','Wall','Blockwork','Masonry','Drain','Ballast','Court','Stoop'}
# 이보다 작은 삼각형은 가리는 몫이 거의 없다(m²).
AREA = .5
STEP = 3.
SINK = .15
# 엔진이 노면을 내리는 구간(F6Section.gd). 굽은 자료와 화면이 다르므로 뺀다.
LOWERED = ((95.4,-78.),(108.,-68.))
# 역 지하도 양쪽 계단의 뚫린 자리(Underpass.gd). 땅으로 덮으면 계단에서 올려다볼 때 지상 물건이 사라진다.
PITS = (((87.5,-21.8),(94.8,-19.9)),((87.5,19.4),(96.,21.3)))


def meshes(path):
    raw = path.read_bytes()
    size = struct.unpack_from('<I',raw,12)[0]
    doc = json.loads(raw[20:20+size])
    start = 28+size
    def array(index,dtype,width):
        a = doc['accessors'][index]
        view = doc['bufferViews'][a['bufferView']]
        offset = start+view.get('byteOffset',0)+a.get('byteOffset',0)
        return np.frombuffer(raw,dtype,a['count']*width,offset).reshape(-1,width)
    for mesh in doc['meshes']:
        for part in mesh['primitives']:
            yield (mesh['name'].split('_')[0],array(part['attributes']['POSITION'],'<f4',3),
                   array(part['indices'],'<u4',1).reshape(-1,3))


def outside_lowered(points):
    (x0,z0),(x1,z1) = LOWERED
    x,z = points[...,0],points[...,2]
    return ~((x>x0-STEP)&(x<x1+STEP)&(z>z0-STEP)&(z<z1+STEP))


def ground(soil,floors):
    """칸마다 둘레의 가장 낮은 점을 이은 땅. 흙이 비어 있는 칸은 가리지 않는다."""
    low = soil[:,[0,2]].min(0)
    shape = np.ceil((soil[:,[0,2]].max(0)-low)/STEP).astype(int)+1
    def cells(points):
        at = np.floor((points[:,[0,2]]-low)/STEP).astype(int)
        ok = ((at>=0)&(at<shape)).all(1)
        return at[ok],points[ok,1]
    lowest = np.full(shape,np.inf)
    at,y = cells(floors)
    np.minimum.at(lowest,(at[:,0],at[:,1]),y)
    held = np.zeros(shape,bool)
    at,_ = cells(soil)
    held[at[:,0],at[:,1]] = True
    # 모서리 높이는 그 모서리가 닿는 모든 칸보다 한 칸 더 넓게 본다.
    pad = np.pad(lowest,2,constant_values=np.inf)
    corner = np.full(shape+1,np.inf)
    for i in range(4):
        for j in range(4):
            corner = np.minimum(corner,pad[i:i+shape[0]+1,j:j+shape[1]+1])
    i,j = np.nonzero(held)
    ids = np.arange(corner.size).reshape(corner.shape)
    a,b,c,d = ids[i,j],ids[i+1,j],ids[i+1,j+1],ids[i,j+1]
    gx,gz = np.meshgrid(np.arange(shape[0]+1),np.arange(shape[1]+1),indexing='ij')
    points = np.column_stack((low[0]+gx.ravel()*STEP,corner.ravel()-SINK,low[1]+gz.ravel()*STEP))
    faces = np.concatenate((np.column_stack((a,b,c)),np.column_stack((a,c,d))))
    faces = faces[np.isfinite(points[faces][:,:,1]).all(1)]
    return points,faces


def bake(folder,dest):
    walls,soil,floors = [],[],[]
    for name in PAIRS:
        for kind,points,faces in meshes(folder/f'{name}.glb'):
            if name!='Homes' and kind in GROUND:
                floors.append(points)
                if kind=='Soil':
                    soil.append(points)
            if kind in SOLID:
                tri = points[faces]
                area = np.linalg.norm(np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]),axis=1)*.5
                walls.append(tri[(area>AREA)&outside_lowered(tri).all(1)].reshape(-1,3))
    points,faces = ground(np.concatenate(soil),np.concatenate(floors))
    low,high = points[faces][:,:,[0,2]].min(1),points[faces][:,:,[0,2]].max(1)
    for start,end in PITS:
        keep = ~((high>start)&(low<end)).all(1)
        faces,low,high = faces[keep],low[keep],high[keep]
    sheet = points[faces.ravel()]
    every = np.concatenate([sheet,*walls]).astype('<f4')
    unique,index = np.unique(np.round(every,3),axis=0,return_inverse=True)
    index = index.reshape(-1,3).astype('<i4')
    index = index[(index[:,0]!=index[:,1])&(index[:,1]!=index[:,2])&(index[:,0]!=index[:,2])]
    unique = unique.astype('<f4')
    body = unique.tobytes()+index.tobytes()
    dest.write_bytes(b'OC13'+struct.pack('<II',len(unique),index.size)+marks(folder)+zlib.compress(body,9))
    print(f'[town12] 가림 면 {len(index):,} 삼각형(땅 {len(faces):,}), {dest.stat().st_size/1e6:.1f} MB')


if __name__=='__main__':
    # 이미 구운 마을에서 이 자료만 다시 만든다.
    made = Path(__file__).resolve().parents[2]/'game/generated'
    bake(made,made/'occluders.bin')
