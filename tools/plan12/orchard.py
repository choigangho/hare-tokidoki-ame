"""비탈의 등고선을 따라 낮은 돌단과 레몬나무를 배치한다."""
import json
import numpy as np
from scipy.ndimage import distance_transform_edt
from scipy.spatial import cKDTree
from shapely import LineString, Polygon, contains_xy, union_all
from skimage.measure import find_contours
from ground import SCALE, X0, Y0, VOID, draw


def orchard(terrain, world, walk, folder):
    crops = json.loads((folder/'trees.json').read_text())
    records = json.loads((folder/'hill.json').read_text())
    z = np.full(walk.shape,VOID,'f')
    p,t = next((p,t) for k,_,p,_,_,t in terrain if k=='T_ground')
    draw(z,p,t,1.35)
    # 땅이 가파른 곳에서도 돌 하나의 네 귀퉁이가 보행 구역을 침범하지 않게 한다.
    sl = np.s_[int((93-Y0)*SCALE):int((218-Y0)*SCALE),int((46-X0)*SCALE):int((178-X0)*SCALE)]
    z = z[sl]
    y,x = np.indices(z.shape)/SCALE
    x += 46
    y += 93
    paths = []
    plots = []
    for lane in world['lanes']:
        line = LineString(np.array(lane['pts'])[:,:2])
        paths.append(line.buffer(max(s['w'] for s in lane['segs'])/2+.27))
        if lane['id'] in ('LN064','LN036','LN023','LN119','LN011'):
            plots.append(line.buffer(8.9))
    for home in world['houses']:
        paths.append(Polygon(home['poly']).buffer(.57))
        stair = (home.get('door') or {}).get('stair')
        if stair and 'poly' in stair:
            paths.append(Polygon(stair['poly']).buffer(.35))
    usable = contains_xy(union_all(plots).difference(union_all(paths)),x,y)
    usable &= (walk[sl]==VOID)&(z>20)
    clearance = distance_transform_edt(usable)/SCALE
    old = cKDTree([(a,-b) for name,a,_,b,_,_ in crops if name in ('kusu','kaki','shrub','sakura')])
    grid = np.stack([x,y],axis=-1)
    near = np.zeros_like(z)
    near[usable] = old.query(grid[usable])[0]
    rows = []
    rng = np.random.default_rng(64119)
    roots = []
    # 돌단보다 약간 높은 쪽에 뿌리를 놓고, 인접한 단의 가지와 겹치지 않게 한다.
    for level in np.arange(23.35,68,1.72):
        band = (clearance>=.38)&(near>.52)&(abs(z-level)<.48)
        for line in find_contours(z,level,mask=band):
            curve = LineString(line[:,::-1]/SCALE+[46,93]).simplify(.055)
            if curve.length<2.45:
                continue
            points = np.array([curve.interpolate(d).coords[0] for d in np.linspace(0,curve.length,round(curve.length/.43)+1)])
            if np.linalg.norm(np.diff(points,axis=0),axis=1).min()<.23:
                continue
            rows.append(dict(z=round(level,3),edge=points.round(3).tolist()))
            for center in points[2:-1:6]:
                j,i = np.rint((center-[46,93])*SCALE).astype(int)
                window = np.s_[i-10:i+11,j-10:j+11]
                allowed = (clearance[window]>1.22)&(near[window]>1.72)
                candidates = grid[window][allowed]
                levels = z[window][allowed]
                if not len(levels):
                    continue
                dist = np.linalg.norm(candidates-center,axis=1)
                k = np.argmin(abs(dist-.94)+abs(levels-level-.48)*1.6)
                point = candidates[k]
                if not .65<dist[k]<1.31 or not .23<levels[k]-level<.88:
                    continue
                if any(np.linalg.norm(point-r)<2.35 for r in roots):
                    continue
                roots.append(point)
                crops.append(['lemon',point[0],round(float(levels[k]-.045),3),-point[1],
                              round(rng.uniform(.77,1.04),3),round(rng.uniform(-3,3),3)])
    # 가파른 흙면에는 나무 대신 작은 풀 무리. 다른 보행면과 겹친 곳은 비운다.
    steep = np.full(walk.shape,VOID,'f')
    draw(steep,p,t,4.2)
    steep = steep[sl]
    path_distance = distance_transform_edt(walk[sl]==VOID)/SCALE
    candidates = (steep>20)&(path_distance>.5)&(path_distance<3.9)
    candidates &= contains_xy(union_all(plots),x,y)
    # 돌담 위 급경사는 중심선의 최대 폭보다 실제 계단 폭이 좁다.
    # 사람보다 높은 흙면은 보행면까지의 거리로 거르고 집터는 계속 피한다.
    steep_face = (z==VOID)&(path_distance>.62)&(path_distance<2.1)
    homes = union_all(paths[len(world['lanes']):])
    candidates &= ~contains_xy(union_all(paths),x,y)|(steep_face&~contains_xy(homes,x,y))
    candidates &= (z==VOID)|(path_distance<2.85)
    places = grid[candidates]
    heights = steep[candidates]
    other = cKDTree([(a,-b) for _,a,_,b,_,_ in crops])
    space = other.query(places)[0]
    starts = rng.choice(len(places),len(places)//145,replace=False)
    if len(starts):
        distances,idx = cKDTree(places[starts]).query(places)
        radius = rng.uniform(.57,1.62,len(starts))
        weight = np.clip(1-distances/radius[idx],0,1)
        weight = np.maximum(weight,steep_face[candidates]*.54)
        chosen = np.flatnonzero((space>.34)&(rng.random(len(places))<weight*.27))
        used = set()
        for k in chosen:
            a,b = places[k]
            cell = (round(a*4),round(b*4))
            if cell in used:
                continue
            used.add(cell)
            name = 'ajisai' if rng.random()<.028 else 'sedge'
            crops.append([name,a,round(float(heights[k]-.038),3),-b,
                          round(rng.uniform(.78,1.48),3),round(rng.uniform(-3,3),3)])
        print('[town12] 과수원 아래 풀숲',len(used))
    records.append(dict(lane='orchard',lips=[],rails=[],orchard=rows))
    farm_path(crops,records,walk)
    # 고갯마루 동서 비탈. 기존 과수원과 독립된 난수로 돌담 아래에 풀을 모은다.
    shoulders = union_all([LineString(np.array(l['pts'])[:,:2]).buffer(4.2)
                           for l in world['lanes'] if l['id'] in ('LN071','LN134')])
    cover = (steep>38)&(path_distance>.56)&(path_distance<3.4)
    cover &= contains_xy(shoulders.difference(homes),x,y)
    sites = grid[cover]
    levels = steep[cover]
    rng = np.random.default_rng(13471)
    clear = cKDTree([(a,-b) for _,a,_,b,_,_ in crops]).query(sites)[0]>.41
    used = set()
    for center in rng.permutation(sites[clear])[::81]:
        for k in np.flatnonzero(clear & (np.linalg.norm(sites-center,axis=1)<rng.uniform(.46,1.15))):
            a,b = sites[k]
            cell = (round(a*3),round(b*3))
            if cell in used or rng.random()>.18:
                continue
            used.add(cell)
            kind = 'ajisai' if rng.random()<.048 else 'sedge'
            crops.append([kind,a,round(float(levels[k]-.06),3),-b,round(rng.uniform(.83,1.45),3),
                          round(rng.uniform(-3,3),3)])
    print('[town12] 고갯마루 풀숲',len(used))
    print('[town12] 레몬나무',sum(c[0]=='lemon' for c in crops),'그루, 등고선 돌단',len(rows),'줄')
    (folder/'hill.json').write_text(json.dumps(records,separators=(',',':')))
    (folder/'trees.json').write_text(json.dumps(crops,separators=(',',':')))


def farm_path(crops, records, walk):
    """LN119 층계참에서 B2359.1로 건너는 흙길. 골목과 현관 앞은 비운다."""
    rng = np.random.default_rng(2359)
    origin = np.array([142.65,112.63])
    axis = np.array([.731,.682])
    side = np.array([.682,-.731])

    def point(d, gap):
        x,y = origin+d*axis+gap*side
        i,j = np.rint(([x,y]-np.array([X0,Y0]))*SCALE).astype(int)
        z = walk[j,i]
        if z==VOID:
            return None
        return [round(x,3),round(y,3),round(float(z)/100,3)]

    fence = [point(d,g) for d,g in [(1.3,1.19),(2.6,1.41),(4.1,1.54),(5.55,1.56),
                                    (7.,1.45),(8.24,1.19),(8.93,.92)]]
    if None in fence:
        raise ValueError('레몬밭 아래 울타리 접지 확인 필요')
    trunks = []
    for d,g,scale in [(2.65,-1.86,1.07),(5.88,-2.24,.94),(7.5,2.1,.84)]:
        x,y,z = point(d,g)
        crops.append(['lemon',x,z-.055,-y,scale,round(rng.uniform(-3,3),3)])
        trunks.append([x,y])
    records.append(dict(lane='orchard_path',lips=[],rails=[fence],trunks=trunks))
    # 무더기마다 폭과 높이를 달리하고 시야가 열리는 작은 틈을 둔다.
    placed = []
    for d,g,count in [(1.6,-.93,17),(2.8,-1.8,25),(4.7,-1.12,12),(5.7,-2.2,25),
                      (7.6,-1.47,24),(8.5,-1.,12),(1.77,1.06,13),(3.8,1.48,21),
                      (5.5,1.31,12),(7.6,1.8,29),(8.67,1.,10)]:
        for _ in range(count):
            a,b = rng.normal([d,g],[.55,.39])
            if not 1.<a<9.04 or abs(b)<.62:
                continue
            p = point(a,b)
            if p is None or any(np.hypot(p[0]-x,p[1]-y)<.22 for x,y in placed+trunks):
                continue
            x,y,z = p
            placed.append([x,y])
            kind = 'ajisai' if abs(b)>1.1 and rng.random()<.12 else 'sedge'
            scale = min(abs(b)*1.16,rng.uniform(.78,1.56))
            crops.append([kind,x,z-.05,-y,round(scale,3),round(rng.uniform(-3,3),3)])

    # 밟히지 않는 양 가장자리에는 키가 낮은 풀을 끊어 심는다.
    for direction in (-1,1):
        for d in np.arange(.46,9.23,.145):
            if rng.random()<.31:
                continue
            p = point(d,direction*rng.uniform(.435,.655))
            if p is not None:
                x,y,z = p
                crops.append(['sedge',x,z-.036,-y,round(rng.uniform(.26,.68),3),round(rng.uniform(-3,3),3)])
    # 현관 왼쪽의 비탈은 보행 지도 밖이므로 흙면 높이를 사용한다.
    for x,y,z in [(147.75,121,28.73),(148,120,28.30),(148.07,120.75,28.54),
                  (148.57,121.45,28.60),(149,121,28.18)]:
        crops.append(['ajisai',x,z-.09,-y,1.42,round(rng.uniform(-3,3),3)])
