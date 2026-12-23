"""실제 문틀과 보행면을 대조하고 평탄한 길가의 높은 문턱에만 디딤돌을 놓는다."""
from collections import Counter
import json
import numpy as np
from shapely import Polygon

from shop_steps import WIDE
from thresholds import axes, slab, UPPER


# 새 가게 앞면이 덮은 옛 문. 디딤돌을 놓지 않는다.
COVERED = [np.array((278.894,-82.156)),np.array((300.671,-91.201)),
           np.array((263.052,-66.620)),np.array((267.389,-63.405)),
           np.array((268.557,-44.081)),np.array((271.886,-45.546)),
           np.array((272.731,-41.381)),np.array((273.387,-38.961)),
           np.array((249.084,-259.466)),np.array((279.447,-276.508)),
           np.array((283.918,-264.574)),np.array((302.081,-281.867)),
           np.array((318.630,-100.366)),np.array((321.708,-100.635))]


def survey(read, tmp, height):
    from ground import X0,Y0,W,H,SCALE,VOID
    _,_,pos,normals,_,tris = next(part for part in read(tmp/'home/SM_Houses.glb') if part[0]=='H_door')
    _,_,base,n,_,faces = next(part for part in read(tmp/'home/SM_Houses.glb') if part[0]=='H_found')
    tops = base[faces[n[faces[:,0],1]>.9]]
    centers = tops.mean(1)
    rows=[]
    stairs=[]
    spots=[]
    for index,ids in enumerate(tris.reshape(-1,6)):
        q = pos[ids]
        width = round(float(np.linalg.norm(q[1]-q[0])),2)
        h = round(float(np.ptp(q[:,1])),2)
        if (width,h) not in ((1.5,1.95),(.9,2.),(.7,2.)):
            continue
        origin = q.mean(0)
        origin[1] = q[:,1].min()
        front = normals[ids[0]]
        frame = axes(front)
        def sample(x,d):
            dx,dist = np.meshgrid(x,d)
            pts = origin+dx[:,:,None]*frame[0]+dist[:,:,None]*front
            u,v = np.rint((pts[:,:,[0,2]]*[1,-1]-[X0,Y0])*SCALE).astype(int).transpose(2,0,1)
            level = height[v.clip(0,H-1),u.clip(0,W-1)]
            return np.where((u>=0)&(u<W)&(v>=0)&(v<H)&(level!=VOID),level/100.,np.nan)
        # 통행 가능한 가장 가까운 네 거리의 실제 높이를 사용한다. 아래층으로 열린 문은 따로 분류한다.
        half = width*.5+.08
        probe = sample([-.45*width,0,.45*width],[.36,.5,.66,.82])
        delta = origin[1]-probe[np.isfinite(probe)]
        row = dict(id=index,at=origin.astype(float).round(5).tolist(),width=width,front=front.tolist())
        rows.append(row)
        if any(np.linalg.norm(origin[[0,2]]-at)<.05 for at in COVERED):
            row['status']='덮인 문'
            continue
        upper = next((key for key,(at,*_) in UPPER.items() if np.linalg.norm(origin-at)<.025),None)
        if upper:
            row.update(status='위층 연결',lane=upper,drop=-.012)
            continue
        if not len(delta):
            row['status']='문 앞 표본 없음'
            continue
        drop = float(np.median(delta))
        row['drop']=round(drop,3)
        if np.linalg.norm(origin-WIDE)<.025 and abs(sample([0],[.43])[0,0]-origin[1]+.215)<.02:
            row['status']='기존 계단'
            continue
        shop = width==.7 and .55<=drop<=.96
        if shop:
            half = .55
        if delta.min()<=.25 or (delta.max()>=.55 and not shop) or np.ptp(delta)>=.10:
            row['status']='묻힘 후보' if drop<-.12 else ('고저차 별도 확인' if drop>.25 else '낮은 문턱')
            continue
        nearby = (tops[np.linalg.norm(centers-origin,axis=1)<2.5]-origin)@frame.T
        if len(nearby):
            m = nearby.mean(1)
            old = nearby[(abs(m[:,0])<half+.17)&(abs(m[:,1])<.1)&(abs(m[:,2])<.9)]
            if len(old) and old[:,:,2].max()>.14:
                row['status']='기존 발판'
                continue
        # 단당 최대 약 21 cm. 길이 끊기거나 기울기가 크게 달라지는 가장자리는 보류한다.
        count = (3 if drop<=.825 else 4) if shop else (1 if drop<=.425 else 2)
        # 옹벽이 있으면 걸을 수 있는 첫 지점까지 맨 윗단을 넓힌다.
        landing = .81 if shop and not np.isfinite(sample([0],[.47])[0,0]) else .61
        depth = landing+.32*(count-1)
        lane = sample(np.linspace(-half,half,5),np.arange(depth+.07,depth+1.18,.125))
        center = sample([0],np.arange(landing-.14,depth+.2,.0625))[:,0]
        if (not np.isfinite(lane).all() or np.ptp(lane)>.12 or
            not np.isfinite(center).all() or abs(lane[0,2]+drop-origin[1])>.08):
            row['status']='통행 폭·경사 확인'
            continue
        # 모퉁이를 끼고 서로 다른 쪽을 보는 두 문은 실제 단의 외곽끼리 비교한다.
        footprint = Polygon([(origin+frame[0]*x+front*d)[[0,2]]
                             for x,d in [(-half,-.024),(-half,depth),(half,depth),(half,-.024)]])
        if any(footprint.distance(other)<.06 for other in spots):
            row['status']='이웃 발판'
            continue
        spots.append(footprint)
        rise = drop/(count+1)
        for j in range(count):
            start = -.024 if j==0 else landing+(j-1)*.32-.028
            end = landing+j*.32
            _,_,v,normal,uv,tri = slab(origin,front,-half,half,start,end,-rise*(j+1),drop+.23)
            local = (v-origin)@frame.T
            # 가로는 문 중심, 세로는 단 앞에서 안쪽으로 잰 거리. 수직면은 단 윗면 아래 깊이.
            uv[:,0] = local[:,0]
            uv[:,1] = np.where(normal[:,1]>.9,end-local[:,2],local[:,1]+rise*(j+1))
            tone = [[.56,.54,.49],[.52,.51,.49],[.61,.59,.55]][int(origin[0]*19)%3]
            stairs.append(('Stoop',tone,v,normal,uv,tri))
        row.update(status='디딤돌',steps=count,depth=depth,landing=landing,half=half,rise=round(rise,4))
    print('[town12] 실측 문턱',len(rows),dict(Counter(r['status'] for r in rows)))
    (tmp/'stoops.json').write_text(json.dumps(rows,ensure_ascii=False,indent=1))
    return stairs,[r for r in rows if r['status']=='디딤돌']


def install(read,tmp,height,additions):
    from ground import draw, VOID, graph, connected_components
    stairs,records = survey(read,tmp,height)
    if not stairs:
        return records
    overlay = np.full(height.shape,VOID,'f')
    for _,_,p,_,_,tri in stairs:
        draw(overlay,p,tri)
    used = (overlay>VOID)&(height!=VOID)
    height[used] = np.maximum(height[used],np.rint(overlay[used]*100).astype('<i2'))
    # 새 발판 때문에 기존 보행면의 일부가 떨어져 나가지 않도록 검사한다.
    _,links = graph(np.where(height==VOID,VOID,height.astype('f')/100))
    if connected_components(links,directed=False,return_labels=False)!=1:
        raise ValueError('디딤돌 추가 뒤 보행면 연결 확인 필요')
    additions.extend(stairs)
    return records
