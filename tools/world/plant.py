"""v12 지면의 실제 삼각형 위에 수목을 심는다. 지형을 바꾸면 같은 씨앗으로 다시 계산."""
import json
from collections import Counter, defaultdict
import numpy as np
from shapely import contains_xy, prepare
from shapely.geometry import Polygon, box
from shapely.ops import unary_union


def plant(terrain, plan, dest):
    lanes = json.loads((plan/'lanes_l2.json').read_text())
    lots = json.loads((plan/'pads.json').read_text())
    no_tree = [box(178,70,190,86),box(147,37,200,60)]
    for kind in ('lane','road','rail','crossings'):
        for row in lanes[kind]:
            no_tree.append(Polygon(row['ext'],row.get('holes',[])).buffer(0))
    for house in lots['houses']:
        no_tree.append(Polygon(house['poly']).buffer(0))
        door = house.get('door') or {}
        if door.get('stair'):
            no_tree.append(Polygon(door['stair']['poly']).buffer(0))
    blocked = unary_union(no_tree)
    masks = [blocked.buffer(r,quad_segs=2) for r in (0.92,2.65,4.35)]
    for m in masks:
        prepare(m)
    rng = np.random.default_rng(1215)
    # 면적을 가중치로 쓰면 잘게 쪼갠 길가에 나무가 몰리지 않는다.
    pos, tri = next((verts, ids) for key,_,verts,_,_,ids in terrain if key=='T_ground')
    a,b,c = pos[tri].transpose(1,0,2)
    norm = np.cross(b-a,c-a)
    area = np.maximum(0,norm[:,1])
    area[(norm[:,1]<0.64*np.linalg.norm(norm,axis=1)) | (a[:,1]<2.0)] = 0
    pick = rng.choice(len(a),size=25000,p=area/area.sum())
    u,v = rng.random((2,len(pick),1))
    points = a[pick]*(1-np.sqrt(u)) + (b[pick]*v+c[pick]*(1-v))*np.sqrt(u)
    x,z,y = points.T
    points = points[(x>-28)&(x<365)&(-y>-18)&(-y<335)&(z>2)]
    x,z,y = points.T
    limits = [contains_xy(mask,x,-y) for mask in masks]
    cells = defaultdict(list)
    result = []
    for i,(x,z,y) in enumerate(points):
        if limits[0][i]:
            continue
        if not limits[2][i] and rng.random()<0.68:
            name, spacing = ('kusu' if rng.random()<0.69 else 'sakura'),4.75
        elif not limits[1][i] and rng.random()<0.52:
            name, spacing = 'kaki',2.6
        else:
            name, spacing = 'shrub',1.28
        if name=='shrub' and rng.random()>0.31:
            continue
        col,row = int(x//6),int(y//6)
        if any((x-px)**2+(y-py)**2 < (spacing+pr)**2
               for c0 in range(col-2,col+3) for r0 in range(row-2,row+3)
               for px,py,pr in cells.get((c0,r0),())):
            continue
        cells[col,row].append((x,y,spacing))
        result.append([name, round(float(x),3), round(float(z)-0.05,3), round(float(y),3),
                       round(float(rng.uniform(0.70,1.14)),3),round(float(rng.uniform(-3.14,3.14)),3)])
    # 선로 옆에 직접 놓은 녹나무도 렌더와 보행 판정에 같은 좌표를 쓴다.
    for x,z,y in [(174,2.85,-32),(163,2.85,-34)]:
        result.append(['kusu',x,z,y,round(.61+(x*.16)%.31,3),0])
    # 선로 옆 흰 차선에서 B2432 현관 옆 흙띠로 옮긴 녹나무.
    result.append(["kusu",201.362,2.86,-32.866,.69,1.32])
    # 그물길 건너 작은 공터. 그늘 사이로 건너편 조선소가 보이게 가운데를 비운다.
    result.extend([['kusu',191.02,2.606,22.26,.96,1.37],
                   ['kusu',198.27,2.692,20.48,1.05,-.65],
                   ['kaki',188.78,2.657,17.47,.81,.24],
                   ['kaki',202.74,2.694,18.42,.92,1.14],
                   ['sakura',205.94,2.698,12.86,.84,-1.62]])
    # 얼음 가게 앞과 아침 시장 사이 풀밭. 가운데로 등대와 수로가 보인다.
    result.extend([['kusu',213.62,2.59,11.83,.94,1.72],
                   ['kaki',215.43,2.68,18.54,.88,-.23],
                   ['sakura',225.89,2.38,15.51,.96,.48],
                   ['kaki',228.36,2.23,5.8,.78,-1.73],
                   ['kusu',235.67,2.20,13.76,1.07,-.84]])
    # 시장 북쪽 공터. 가운데 미끄럼틀과 양쪽 샛길에서 물러난 자리.
    result.extend([['sakura',227.21,2.72,-22.34,.84,-.51],
                   ['kaki',236.10,2.24,-6.28,.78,.96],
                   ['kaki',231.70,2.78,-26.94,.73,-.1],
                   ['kusu',237.18,2.55,-17.64,.87,1.04]])
    # 신사 갈림길의 나무는 석등과 지붕 앞을 비우고 양쪽에 둔다.
    result.extend([['kusu',298.19,25.36,-223.92,1.15,1.32],
                   ['sakura',277.25,25.77,-219.1,1.03,2.73]])
    # N149. 입구에서 교사까지 이어지는 운동장과 진입부는 비운다.
    # 다른 구역의 난수 순서를 유지하고 보행 지도에도 같은 빈터가 남도록 배치 후 거른다.
    result = [r for r in result if not (
        (183 < r[1] < 190 and -163 < r[3] < -157) or
        (192 < r[1] < 219 and -183 < r[3] < -162)
    )]
    # N098에서 보이는 운동장과 수돗가 사이. 관찰원 그늘은 남기고
    # 실제로 비어 있는 모래밭과 그 가장자리의 줄기만 보행 지도를 굽기 전에 뺀다.
    result = [r for r in result if not (
        r[0] in ('kaki','sakura') and 188 < r[1] < 220 and -198 < r[3] < -184
    )]
    # 학교에서 육교로 내려가는 굽이. 두 나무 사이로 선로와 바다가 보인다.
    # 물길 점검 계단과 문 앞을 가리지 않도록 감나무 두 그루를 비탈 안쪽으로 옮긴다.
    result = [row for row in result if not (row[0]=='kaki' and 251<row[1]<252 and -121<row[3]<-120)]
    result.extend([['kaki',252.85,9.82,-121.25,1.061,.601],
                   ['kusu',245.3,11.23,-133.5,.93,1.71],
                   ['kaki',252.4,9.90,-124.6,.91,2.18]])
    import quay
    for i,u in enumerate(quay.PLANTERS):
        x,y = quay.world_xy(u,9.35)
        result.append(['kusu' if i==0 else 'kaki',x,quay.LEVEL+.41,-y,.83,i*1.8])
        for j in range(12):
            a,b = quay.world_xy(u+.76*np.cos(j*np.pi/6),9.35+.76*np.sin(j*np.pi/6))
            result.append(['ajisai' if j%3==1 else 'sedge',a,quay.LEVEL+.44,-b,.87,j*.77])
    dest.write_text(json.dumps(result,separators=(',',':')))
    print('[town12] 수목',dict(Counter(r[0] for r in result)))


def banks(terrain, world, dest, ridge=False, north=False):
    """전망길 양옆의 비탈. 평면 투영 면적을 가중치로 삼아 돌담 수직면에는 심지 않는다."""
    from shapely import LineString
    from scipy.spatial import cKDTree
    names = ('LN036','LN023','LN064','LN119','LN136','LN011') if ridge else ('LN087','LN138','LN047')
    if north:
        names = ('LN095','LN058','LN003','LN006')
    lanes = [LineString(np.asarray(l['pts'])[:,:2]) for l in world['lanes'] if l['id'] in names]
    garden = unary_union(lanes).buffer(4 if ridge else 9)
    if ridge:
        # 좁은 계단의 실제 폭과 이웃 갈림길을 제외하고 비탈 쪽에만 심는다.
        clear = []
        for lane in world['lanes']:
            axis = LineString(np.asarray(lane['pts'])[:,:2])
            if axis.intersects(garden):
                clear.append(axis.buffer(max(s['w'] for s in lane['segs'])/2+.18))
        garden = garden.difference(unary_union(clear))
    prepare(garden)
    plants = json.loads(dest.read_text())
    existing = cKDTree([(x,nz) for _,x,_,nz,_,_ in plants])
    pos, tri = next((v,t) for key,_,v,_,_,t in terrain if key=='T_ground')
    a,b,c = pos[tri].transpose(1,0,2)
    n = np.cross(b-a,c-a)
    weight = n[:,1].astype(float)
    weight[(weight < .49*np.linalg.norm(n,axis=1)) | (weight<1e-6) |
           ~contains_xy(garden,a[:,0],-a[:,2])] = 0
    rng = np.random.default_rng(958 if north else (816 if ridge else 815))
    count = int(weight.sum()*(4 if ridge else 8))
    ids = rng.choice(len(a),size=count,p=weight/weight.sum())
    u,v = rng.random((2,count,1))
    candidates = a[ids]*(1-np.sqrt(u))+(b[ids]*v+c[ids]*(1-v))*np.sqrt(u)
    x,z,y = candidates.T
    # 샛길·현관 계단 모서리와 넓은 통행 폭을 남긴다.
    stairs = [Polygon(d['stair']['poly']) for h in world['houses']
              if (d:=h.get('door')) and d.get('stair') and 'poly' in d['stair']]
    forbidden = unary_union(stairs + [Polygon(h['poly']).buffer(0) for h in world['houses']
                                      if ridge or h['z']>34]).buffer(.32)
    prepare(forbidden)
    candidates = candidates[(existing.query(candidates[:,[0,2]])[0]>.45) &
                            ~contains_xy(forbidden,x,-y)]
    # 풀숲마다 크기와 밀도를 달리하고 사이사이 흙이 보이게 둔다.
    seeds = candidates[:max(1,len(candidates)//180)]
    radii = rng.uniform(.48,1.75,len(seeds))
    # 돌담 위의 좁은 띠와 현관 아래에 수국이 이어지는 자리. 가장 가까운 실측 지면에만 심는다.
    targets = [(107.4,-176.2),(106.9,-176.8),(108.7,-177.5),(109.2,-178.6),
               (107.7,-179.6),(109.6,-180.8),(110.5,-181.5),(111.1,-182.1),
               (110.4,-176.4),(111.9,-177.2),(113.9,-177.9),(116.3,-178.9),
               (105.3,-175.8),(104.9,-176.2),(103.4,-176.6),(102.2,-177.5)]
    if ridge:
        targets = np.empty((0,2))
        candidates = candidates[contains_xy(garden,candidates[:,0],-candidates[:,2])]
        seeds = candidates[:max(1,len(candidates)//(24 if north else 94))]
        radii = rng.uniform(.6,2.15,len(seeds))
    delta,idx = cKDTree(candidates[:,[0,2]]).query(targets)
    roots = np.unique(idx[delta<.44])
    seeds = np.vstack([seeds,candidates[roots]])
    radii = np.r_[radii,rng.uniform(.75,1.24,len(roots))]
    near_stairs = unary_union(stairs).buffer(1.4)
    prepare(near_stairs)
    dist,group = cKDTree(seeds).query(candidates)
    fullness = 1-dist/radii[group]
    cells = set()
    rows = []
    selected = np.flatnonzero(fullness>rng.random(len(dist))*.66)
    for i in np.r_[roots,selected]:
        x,z,nz = candidates[i]
        cell = (round(x*5),round(nz*5))
        if cell in cells:
            continue
        cells.add(cell)
        kind = 'sedge'
        scale = rng.uniform(.48,.96)+fullness[i]*.31
        if i in roots:
            kind = 'ajisai'
            scale = rng.uniform(1.12,1.56)
        elif i<len(seeds)-len(roots):
            kind = 'shrub' if rng.random()<.55 else 'ajisai'
            if contains_xy(near_stairs,x,-nz):
                kind = 'ajisai'
            scale = rng.uniform(.28,.48) if kind=='shrub' else rng.uniform(.82,1.49)
        rows.append([kind,round(x,3),round(z-.045,3),round(nz,3),
                     round(scale,3),round(rng.uniform(-3.14,3.14),3)])
    print('[town12] 전망길 비탈',dict(Counter(row[0] for row in rows)))
    dest.write_text(json.dumps(plants+rows,separators=(',',':')))


def rail_cut(terrain,world,dest):
    """육교 양쪽 절개지에 띄엄띄엄 풀숲을 잇는다. 철길 바닥과 윗길은 비운다."""
    from shapely import LineString
    line = next(r for r in world['rails'] if r['id']=='w679824249')
    track = LineString(np.asarray(line['pts'])[:,:2])
    strip = track.buffer(7.4).difference(track.buffer(2.67))
    p,t = next((p,t) for key,_,p,_,_,t in terrain if key=='T_ground')
    x,h,z = p[t].mean(1).T
    ids = t[(x>210)&(x<296)&(h>4.4)&(h<11.5)&(z<-74)&(z>-145)]
    a,b,c = p[ids].transpose(1,0,2)
    normal = np.cross(b-a,c-a)
    steep = normal[:,1]/np.maximum(.0001,np.linalg.norm(normal,axis=1))
    area = np.where((steep>.32)&(steep<.96),normal[:,1],0)
    if area.sum()<=0:
        return
    rng = np.random.default_rng(466766613)
    sel = rng.choice(len(a),int(area.sum()*12),p=area/area.sum())
    u,v = rng.random((2,len(sel),1))
    q = a[sel]*(1-np.sqrt(u))+(b[sel]*v+c[sel]*(1-v))*np.sqrt(u)
    x,h,z = q.T
    keep = contains_xy(strip,x,-z)
    # 북쪽 사면만 대상으로 한다. 침목과 전차선 기둥을 따라가는 평지는 제외한다.
    pts = np.array(line['pts'])
    pts = pts[pts[:,0].argsort()]
    keep &= (-z>np.interp(x,pts[:,0],pts[:,1])) & (h<np.interp(x,pts[:,0],pts[:,2])+4.8)
    roads = unary_union([LineString(np.array(r['pts'])[:,:2]).buffer(.5*r['w']+.5)
                         for r in world['roads'] if len(r['pts'])>1])
    keep &= ~contains_xy(roads,x,-z)
    rows = []
    cells = set()
    for x,h,z in q[keep]:
        patch = .52+.19*np.sin(x*1.42+z*.54)+.22*np.sin(.39*z-.84*x)
        if rng.random()>patch:
            continue
        shrub = patch>.62 and rng.random()<.039
        key = (shrub,round(x*(1 if shrub else 5)),round(z*(1 if shrub else 5)))
        if key in cells:
            continue
        cells.add(key)
        size = rng.uniform(.55,.94) if shrub else rng.uniform(.62,1.35)
        rows.append(['shrub' if shrub else 'sedge',*np.round([x,h-(.16 if shrub else .052),z,size,rng.uniform(-3.,3.)],3)])
    print('[town12] 육교 양쪽 풀숲',len(rows),'포기')
    dest.write_text(json.dumps(json.loads(dest.read_text())+rows,separators=(',',':')))
