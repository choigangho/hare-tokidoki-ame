"""선로 위 숲길과 신사로 가는 갈림길. 보행면과 같은 지면에 밟힌 흙을 남기고 가장자리에 풀을 더한다."""
import json
import struct
import zlib

import numpy as np
import bath_path
import grove
import shrine_west
import shrine_yard
from scipy.ndimage import gaussian_filter1d
from scipy.spatial import cKDTree
from shapely import LineString, Point
from shapely.ops import substring
from ground import X0, Y0, SCALE, VOID, draw

# 선로 쪽 포장 끝~넓은 계단, 윗골목~산비탈 돌계단
ENDS = [
    ('HARBOR_VIEW',((245.9,115.),(294.75,149.75))),
    ('HARBOR_VIEW',((271.7,202.7),(219.25,234.5))),
    ('JINJA',((271.7,202.7),(290.375,222.0))),
]
ORIGIN = np.array([180.,100.])
WIDTH, HEIGHT = 1040,1120


def trails(routes, heights, trees, dest, paths):
    paths_by_id = json.loads(routes.read_text())
    rng = np.random.default_rng(1283)
    lines = []
    for route,ends in ENDS:
        # 단순화된 긴 직선 중간에 접속점이 있어도 실제 길까지의 거리를 잰다.
        path = LineString(paths_by_id[route])
        a,b = map(Point,ends)
        i,j = path.project(a),path.project(b)
        if max(path.distance(a),path.distance(b))>1 or j<=i:
            near = [np.round(p,1).tolist() for p in path.coords if min(a.distance(Point(p)),b.distance(Point(p)))<16]
            raise ValueError(f'{route} 숲길 연결 위치 확인 필요 {path.distance(a):.2f} {path.distance(b):.2f} m, 근처 {near}')
        way = np.asarray(substring(path,i,j).coords)
        distance = np.r_[0,np.linalg.norm(np.diff(way,axis=0),axis=1).cumsum()]
        marks = np.arange(0,distance[-1],.0625)
        sample = np.column_stack([np.interp(marks,distance,dim) for dim in way.T])
        # 격자 꺾임만 풀고 중심선이 원래 보행면을 벗어나지 않도록 한다.
        curve = gaussian_filter1d(sample,11.,axis=0,mode='nearest')
        x,y = np.rint((curve-[X0,Y0])*SCALE).astype(int).T
        off = heights[y,x]==VOID
        curve[off] = sample[off]
        lines.append(curve)
        print(f'[town12] 숲길 {distance[-1]:.1f} m, 굽이 보정 {off.sum()}개')
    points = np.vstack(lines)
    nearest = cKDTree(points)
    field = np.zeros((HEIGHT,WIDTH),'f')
    phase = np.arange(len(points))*.0625
    width = .73+.062*np.sin(phase*1.1)+.093*np.sin(phase*.37)
    for first in range(0,HEIGHT,64):
        rows = field[first:first+64]
        y,x = np.indices(rows.shape)
        xy = np.column_stack([x.ravel(),y.ravel()+first])/SCALE+ORIGIN
        d,idx = nearest.query(xy,distance_upper_bound=1.5)
        valid = np.isfinite(d)
        rows.ravel()[valid] = np.clip((width[idx[valid]]+.27-d[valid])/.68,0,1)
    # 레몬밭 길은 기존 숲길보다 좁게 내고, 교정 쪽의 포장과 돌계단 윗면에서 끝낸다.
    lane = LineString(bath_path.WAY)
    curve = np.array([lane.interpolate(d).coords[0] for d in np.arange(0,lane.length,.0625)])
    curve = gaussian_filter1d(curve,12.,axis=0,mode='nearest')
    patch = field[150:435,:170]
    y,x = np.indices(patch.shape)
    points = np.column_stack([x.ravel(),y.ravel()+150])/SCALE+ORIGIN
    d,idx = cKDTree(curve).query(points)
    patch[:] = np.clip((.815+.064*np.sin(idx*.12)-d)/.57,0,1).reshape(patch.shape)
    grove.wear(field,SCALE,ORIGIN)
    shrine_yard.wear(field,SCALE,ORIGIN)
    # [구역 E01]
    # [구역 E02]
    # [구역 E06] 자기 구역 줄 바로 아래에만 더한다(AGENTS.md 여러 구역 동시 작업)
    # [구역 E11]
    # [구역 E14]
    # [구역 E15]
    # [구역 E25]
    # [구역 E35]
    # [구역 E42]
    shrine_west.wear(field,SCALE,ORIGIN)
    # [구역 끝]
    raw = np.rint(field*255).astype('u1').tobytes()
    dest.write_bytes(struct.pack('<4sII',b'TR12',WIDTH,HEIGHT)+zlib.compress(raw))
    old = json.loads(trees.read_text())
    plants = [p for p in old if p[0]!='shrub' or nearest.query([p[1],-p[3]])[0]>1.65]
    count = len(plants)
    # 보행면에는 차도와 계단도 포함된다. 가장자리의 잎과 꽃은 흙 위에서만 자란다.
    from scipy.ndimage import maximum_filter
    paved = np.full(heights.shape,VOID,np.float32)
    for kind,_,v,_,_,t in paths:
        if kind.startswith("R_") or kind=="T_terrace":
            draw(paved,v,t)
    hard = maximum_filter(paved>VOID,size=7)
    for curve in lines:
        for k in range(40,len(curve)-40,4):
            if rng.random()<.46:
                continue
            axis = curve[k+2]-curve[k-2]
            side = np.array([-axis[1],axis[0]])/max(.001,np.linalg.norm(axis))
            center = curve[k]+side*rng.choice([-1.,1.])*rng.uniform(.79,1.58)
            for j in range(rng.integers(2,6)):
                p = center+rng.normal(0,.19,2)
                x,y = np.rint((p-[X0,Y0])*SCALE).astype(int)
                z = heights[y,x]
                if hard[y,x] or z==VOID or np.ptp(heights[y-1:y+2,x-1:x+2].astype(int))>13:
                    continue
                gap = nearest.query(p)[0]
                if gap<.74:
                    continue
                large = j==0 and gap>1.19 and rng.random()<.17
                kind = 'ajisai' if large else 'sedge'
                size = rng.uniform(.81,1.22) if large else rng.uniform(.39,.96)
                plants.append([kind,*np.round([p[0],z*.01-.029,-p[1],size,rng.uniform(-3.14,3.14)],3)])
    print('[town12] 숲길 가장자리',len(plants)-count,'포기, 통로 관목 제외',len(old)-count)
    trees.write_text(json.dumps(plants,separators=(',',':')))
