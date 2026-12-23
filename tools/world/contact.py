"""지표면용 접촉 음영. 집 윤곽과 식물 위치에서 거리를 구해 첫 채널에, 집터 경계는 둘째, 포장 가장자리와 단 아래 밝기는 셋째와 넷째 채널에 저장한다."""
import json
import struct
import zlib
import numpy as np
from skimage.draw import polygon
from scipy.ndimage import distance_transform_edt, maximum_filter, gaussian_filter, binary_closing
import camera_lane
from ground import X0,Y0,W,H,SCALE,VOID,draw


def paving_shade(source):
    # 보행 가능 범위로 잘라내기 전의 포장면. 난간이나 플레이 경계가 그림자로 찍히지 않는다.
    z = np.full((H,W),VOID,dtype='f')
    for kind,_,vertices,_,_,faces in source:
        if kind in ('R_roji','R_conc_stair','R_conc_plain','R_asphalt','R_station_tile'):
            draw(z,vertices,faces)
    camera_lane.paving(z,None,X0,Y0,SCALE)
    valid = z>VOID
    # 한 칸짜리 메시 틈은 메우고 12.5 cm 격자의 계단 모양을 부드럽게 한다.
    inside = binary_closing(valid)
    distance = distance_transform_edt(inside).astype('f')
    border = np.exp(-np.maximum(distance-.5,0)/(.21*SCALE))
    border[~inside] = .94*maximum_filter(inside,3)[~inside]
    border = gaussian_filter(border,.68)
    # 챌판 아래 낮은 쪽만 어둡게 한다. 경사로와 교량 아래층은 제외한다.
    rise = maximum_filter(z,footprint=np.array([[0,1,0],[1,1,1],[0,1,0]],bool))-z
    shadow = np.where(valid & (rise<.36),np.clip((rise-.07)/.09,0,1),0)
    # 기존 두 채널 지도의 기본 알파 1은 그림자가 없는 상태다.
    return border,1-gaussian_filter(shadow,.52)


def contact(world, trees, dest, steps, source):
    # 보행 지도와 같은 좌표계. 한 픽셀의 중심이 해당 지점이다.
    mask = np.zeros((H,W),bool)
    for h in world['houses']:
        x,y = ((np.asarray(h['poly'])-[X0,Y0])*SCALE).T
        mask[polygon(y,x,shape=mask.shape)] = True
    d = distance_transform_edt(~mask).astype('f')/SCALE
    strength = .49*np.exp(-d/.19)+.24*np.exp(-d/.93)
    del d, mask
    # 흙에 닿는 면적과 수관의 넓이를 나눠 부드러운 바깥 그늘을 더한다.
    sizes = {'ajisai':(.16,.38),'bloom':(.152,.37),'fern':(.11,.29),'sedge':(.078,.215),'meadow':(.078,.215),'foxtail':(.072,.19),'shrub':(.22,.53),
             'kusu':(.38,2.0),'kaki':(.23,1.1),'lemon':(.14,.78),'bamboo':(.30,1.1),'sakura':(.26,1.5)}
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
    # 디딤돌 둘레를 어둡게 하고 단 자체에는 전용 재질로 음영을 넣는다.
    for _,_,v,_,_,_ in steps:
        # 윗면 삼각형 두 장에서 모서리 네 곳을 순서대로 꺼낸다.
        p = v[[0,1,2,5]][:,[0,2]]
        center = p.mean(0)
        u,w = p[1]-p[0],p[3]-p[0]
        px,py = (center*[1,-1]-[X0,Y0])*SCALE
        x0,y0 = max(0,int(px)-13),max(0,int(py)-13)
        yy,xx = np.ogrid[y0:min(H,y0+27),x0:min(W,x0+27)]
        def outside(axis):
            length = np.linalg.norm(axis)
            proj = ((xx-px)*axis[0]-(yy-py)*axis[1])/(SCALE*length)
            return np.maximum(0,np.abs(proj)-length*.5)
        edge = np.hypot(outside(u),outside(w))
        area = strength[y0:y0+27,x0:x0+27]
        area += (1-area)*.74*np.exp(-edge/.083)
    # 단과 흙이 만나는 곳에서만 마른 흙을 보인다. 경계 양쪽 68 cm를 기록하고 두 표본의 중간을 경계로 잡는다.
    pads = np.zeros((H,W),bool)
    for h in world['houses']:
        if len(h.get('pad') or [])<3:
            continue
        x,y = ((np.asarray(h['pad'])-[X0,Y0])*SCALE).T
        pads[polygon(y,x,shape=pads.shape)] = True
    distance = distance_transform_edt(pads).astype('f')
    distance -= distance_transform_edt(~pads).astype('f')
    distance -= .5*np.sign(distance)
    margin = np.clip(.5+gaussian_filter(distance,.65)/(1.36*SCALE),0,1)
    raw = np.empty((H,W,4),dtype='u1')
    raw[:,:,0] = np.rint(strength*255)
    raw[:,:,1] = np.rint(margin*255)
    del strength,margin,pads
    for channel,field in enumerate(paving_shade(source),2):
        raw[:,:,channel] = np.rint(field*255)
    dest.write_bytes(struct.pack('<4siiIII',b'GY12',X0,Y0,W,H,SCALE)+zlib.compress(raw,6))
