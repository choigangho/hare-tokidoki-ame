"""창과 차양이 하늘빛을 가리는 정도를 외벽마다 한 장의 회색 지도에 담는다."""
import struct
import zlib
import numpy as np
from scipy.spatial import cKDTree

WIDTH = 4096
SCALE = 10
# 가게의 전면 벽과 같은 재질을 쓰는 창살·기둥은 음영 지도에서 제외한다.
SHOP_STYLES = {'H_sf_mortar':0,'H_sf_wood':6,'H_sf_copper':8,'H_sf_tile':3}
# 외벽에서 앞면까지의 최대 깊이, 그림자 번짐과 강도
FITTINGS = {'H_glass':(.035,.14,.42), 'H_glass_frost':(.035,.14,.42),
            'H_canopy':(.95,.29,.52), 'H_shutter':(.19,.12,.36),
            'H_sill':(.16,.102,.43), 'H_meter':(.27,.115,.39),
            'H_ac':(.42,.19,.43), 'H_door':(.12,.12,.35)}


def bake_shade(parts, dest):
    pieces, walls, coords = [], [], {}
    for name,_,pos,n,_,t in parts:
        if name in FITTINGS:
            # 앞을 향한 수직 사각형만 남겨 같은 부품의 옆판은 중복으로 그리지 않는다.
            q = pos[t.reshape(-1,6)]
            keep = (q[:,2,1]-q[:,0,1]>.023)&(abs(q[:,1,1]-q[:,0,1])<.001)
            if name=='H_meter':
                # 창 앞에서 제거한 우편함이나 작은 화분의 그림자를 벽에 남기지 않는다.
                keep &= abs(q[:,2,1]-q[:,0,1]-.28)<.001
            for a,b,c in q[keep,:3]:
                pieces.append([*(a+c)*.5,*(b-a),c[1]-a[1],*FITTINGS[name],name in ('H_sill','H_canopy')])
        if not name.startswith('H_wall') and name not in SHOP_STYLES:
            continue
        coords[name] = np.zeros((len(pos),2),'f')
        for ids in t.reshape(-1,6):
            q = pos[ids]
            w = np.linalg.norm(q[1]-q[0])
            if name in SHOP_STYLES and (w<1.2 or q[2,1]-q[0,1]<2 or abs(q[1,1]-q[0,1])>.001):
                continue
            h = np.ptp(q[:,1])
            if w>.25 and h>2 and np.allclose(q[0],q[3]) and np.allclose(q[2],q[4]):
                walls.append((h,w,name,ids,q,n[ids[0]]))

    # 높은 벽부터 한 줄씩 채운다. 가장자리 두 픽셀은 이웃 벽과 섞이지 않게 비운다.
    layouts = []
    x = y = bottom = 0
    for h,w,name,ids,q,front in sorted(walls,key=lambda item:-item[0]):
        nx,ny = np.ceil(np.array([w,h])*SCALE).astype(int)+1
        if x+nx+4>WIDTH:
            x,y = 0,bottom
        layouts.append((x+2,y+2,nx,ny,w,h,q,front))
        coords[name][ids] = (q-q[0])@np.stack([(q[1]-q[0])/w,[0,1,0]]).T*SCALE+[x+2.5,y+2.5]
        x += nx+4
        bottom = max(bottom,y+ny+4)
    if not 0<bottom<=8192:
        raise ValueError('외벽 음영 크기 확인 필요')
    atlas = np.full((bottom,WIDTH),255,np.uint8)
    fittings = np.asarray(pieces)
    tree = cKDTree(fittings[:,:3])
    count = drains = 0
    # 같은 벽의 윗층과 아랫층이 닿는 곳에는 흙이 튄 자국을 만들지 않는다.
    tops = {tuple(np.round(q[2],2)) for _,_,_,_,_,_,q,_ in layouts}
    for x,y,nx,ny,w,h,q,front in layouts:
        right = (q[1]-q[0])/w
        nearby = tree.query_ball_point((q[0]+q[2])*.5,np.hypot(w,h)*.5+1)
        u,v = np.arange(nx)[None,:]/SCALE,np.arange(ny)[:,None]/SCALE
        upper = tuple(np.round(q[1],2)) in tops
        shade = .38*np.exp(-np.maximum(h-v,0)/.40)+(.115 if upper else .27)*np.exp(-v/.33)+u*0
        if not upper:
            phase = q[0]@[.33,.19,.73]
            wet = .18+.06*np.sin(phase+u*3.7)+.033*np.sin(u*12.1-phase)
            shade += .175*np.exp(-v/wet)
        runoff = np.zeros_like(shade)
        for i in nearby:
            item = fittings[i]
            delta,edge = item[:3]-q[0],item[3:6]
            height,limit,blur,strength,drip = item[6:]
            if not .001<delta@front<limit or abs(edge@front)>.015:
                continue
            cx,cy = delta@right,delta[1]
            if not 0<cx<w or not 0<cy<h:
                continue
            count += 1
            dx = np.maximum(abs(u-cx)-abs(edge@right)*.5-.04,0)
            dv = v-cy
            dy = np.maximum(abs(dv)-height*.5-.05,0)*np.where(dv<0,.68,1.6)
            shadow = strength*np.exp(-np.hypot(dx,dy)/blur)
            np.maximum(shade,shadow,out=shade)
            # 창턱 양끝과 차양 모서리의 좁은 물자국. 겹쳐도 한 번만 남긴다.
            if drip and abs(edge@right)>.42:
                drains += 1
                drop = np.maximum(-dv-height*.5,0)
                for sign in (-1,1):
                    side = cx+sign*(abs(edge@right)*.5-.016)
                    # 집이나 음영 지도의 정렬 순서가 바뀌어도 빗자국은 같은 자리에 남는다.
                    phase = (q[0]+side*right)@[3.31,7.19,5.73]+cy*6.13
                    length = .62+.34*np.sin(phase)
                    spread = .07+.036*np.minimum(drop,1)
                    d = u-side+.018*np.sin(phase+drop*8.7)
                    line = np.exp(-(d/spread)**2)+.43*np.exp(-(d/(spread*2.8))**2)
                    trail = (drop>0)*(.20+.079*np.cos(phase*1.7))*np.exp(-drop/length)
                    np.maximum(runoff,line*trail,out=runoff)
        atlas[y:y+ny,x:x+nx] = np.rint((1-shade)*(1-runoff)*255)
    for uv in coords.values():
        uv /= [WIDTH,bottom]
    dest.write_bytes(struct.pack('<4sII',b'WS12',WIDTH,bottom)+zlib.compress(atlas.tobytes()))
    print(f'[town12] 외벽 음영 {len(layouts)}면, 창·부품 {count}개, 창턱·차양 {drains}곳, {WIDTH}×{bottom}')
    return coords
