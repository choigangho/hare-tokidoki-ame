"""집 단위로 칠과 창호를 맞춘다. 대지 경계에서 가장 가까운 집을 부품마다 찾는다."""
import json
from zlib import crc32

import numpy as np
from scipy.spatial import cKDTree

# 회벽·판재에 비치는 색, 목재, 창틀, 빗물받이, 덧문. 밝기는 원래 외장재도 반영한다.
SCHEMES = [
    ('ebe0c9','684732','57473a','67564b','81604a'),
    ('babeb2','514437','384343','535e59','78837e'),
    ('d6c2a6','754933','54372a','584033','634737'),
    ('c3cdd0','49403a','cbc7b8','908e82','91a19e'),
    ('efe8dc','604c41','545051','444849','716960'),
    ('c9c6ad','514139','77644f','635447','a1947c'),
    ('e3d2bc','614431','b4a791','8c8270','ae9b7e'),
    ('c6d1c5','50423a','475b5d','576663','586e6c'),
]
PAINT = np.array([[list(bytes.fromhex(s)) for s in row] for row in SCHEMES])/255
METAL = {'H_frame':2,'H_sash':2,'H_sill':2,'H_grille':2,'H_rail':2,'H_rail_bar':2,
         'H_gutter':3,'H_fascia':3,'H_trim':3,'H_canopy':3,'H_shutter':4}


class Finishes:
    def __init__(self,path):
        rows = json.loads((path.parent/'data/pads.json').read_text())['houses']
        samples, keys = [], []
        for item in rows:
            poly = np.asarray(item['poly'])
            for a,b in zip(poly,np.roll(poly,-1,axis=0)):
                count = int(np.ceil(np.linalg.norm(b-a)*5))
                if not count:
                    continue
                samples.append(np.linspace(a,b,count,endpoint=False))
                keys.extend([crc32(item['id'].encode())]*count)
        self.boundaries = cKDTree(np.vstack(samples))
        self.keys = np.array(keys)

    def paint(self,name,p,t,uv):
        wall = name.startswith('H_wall')
        if not wall and name not in METAL:
            return None
        # 벽·덧문은 사각형 단위로 판의 방향과 색을 통일한다.
        ids = t.reshape(-1,6) if wall or name=='H_shutter' else t
        centers = p[ids].mean(1)
        key = self.keys[self.boundaries.query(centers[:,::2]*[1,-1])[1]]
        scheme = key%len(PAINT)
        if wall:
            wood = name.startswith('H_wall_wood')
            colors = PAINT[scheme,int(wood)]
            colors = colors/(PAINT[:,int(wood)].mean())*(.34 if wood else .735)
            if wood:
                # 집마다 세로 널판과 가로 비늘판 중 하나를 쓴다.
                uv[ids[key%13<6],0] += 4
            mix = .62 if wood else .58
        else:
            colors = PAINT[scheme,METAL[name]]
            mix = .87
            if name=='H_shutter':
                # 덧문 수납함의 앞판만 실제 크기의 UV로 펼친다. 옆판과 레일은 단색이다.
                q = p[ids]
                widths = np.linalg.norm(q[:,1]-q[:,0],axis=1)
                heights = q[:,2,1]-q[:,0,1]
                selected = (widths>.89)&(widths<.92)&(heights>.46)
                sizes = np.column_stack([widths,heights])[selected]
                corners = np.array([[0,0],[1,0],[1,1],[0,0],[1,1],[0,1]])
                uv[ids[selected]] = [7,0]+corners*sizes[:,None,:]
        return ids,colors**2.2,mix
