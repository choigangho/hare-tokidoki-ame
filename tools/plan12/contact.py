"""지표면용 접촉 음영. 집 윤곽과 식물 위치에서 거리를 구해 첫 채널에, 집터 경계는 둘째 채널에 저장한다."""
import json
import struct
import zlib
import numpy as np
from skimage.draw import polygon
from scipy.ndimage import distance_transform_edt
from ground import X0,Y0,W,H,SCALE


def contact(world, trees, dest):
    # 보행 지도와 같은 좌표계. 한 픽셀의 중심이 해당 지점이다.
    mask = np.zeros((H,W),bool)
    for h in world['houses']:
        x,y = ((np.asarray(h['poly'])-[X0,Y0])*SCALE).T
        mask[polygon(y,x,shape=mask.shape)] = True
    d = distance_transform_edt(~mask).astype('f')/SCALE
    strength = .49*np.exp(-d/.19)+.24*np.exp(-d/.93)
    del d, mask
    # 흙에 닿는 면적과 수관의 넓이를 나눠 부드러운 바깥 그늘을 더한다.
    sizes = {'ajisai':(.16,.38),'bloom':(.152,.37),'sedge':(.078,.215),'shrub':(.22,.53),
             'kusu':(.38,2.0),'kaki':(.23,1.1),'sakura':(.26,1.5)}
    for kind,x,_,nz,scale,_ in json.loads(trees.read_text()):
        inner,outer = np.array(sizes[kind])*scale*SCALE
        px,py = (x-X0)*SCALE,(-nz-Y0)*SCALE
        r = int(np.ceil(outer*2.5))
        x1,x2 = max(0,int(px)-r),min(W,int(px)+r+1)
        y1,y2 = max(0,int(py)-r),min(H,int(py)+r+1)
        if x1>=x2 or y1>=y2:
            continue
        yy,xx = np.ogrid[y1:y2,x1:x2]
        ds = (xx-px)**2+(yy-py)**2
        dark = .68*np.exp(-ds/inner**2)+.24*np.exp(-ds/outer**2)
        area = strength[y1:y2,x1:x2]
        area += (1-area)*dark
    # 단과 흙이 만나는 곳에서만 마른 흙을 보인다. 단 안쪽은 최댓값이다.
    pads = np.zeros((H,W),bool)
    for h in world['houses']:
        if len(h.get('pad') or [])<3:
            continue
        x,y = ((np.asarray(h['pad'])-[X0,Y0])*SCALE).T
        pads[polygon(y,x,shape=pads.shape)] = True
    margin = np.maximum(0,1-distance_transform_edt(~pads).astype('f')/(.68*SCALE))
    raw = np.rint(np.stack([strength,margin],axis=2)*255).astype('u1').tobytes()
    dest.write_bytes(struct.pack('<4siiIII',b'GR12',X0,Y0,W,H,SCALE)+zlib.compress(raw,6))
