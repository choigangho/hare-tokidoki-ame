"""LN127 붉은 기와 골목. 윗길 끝의 단차를 좁은 계단으로 넘어 능선길에 합류한다."""
from functools import lru_cache
import json
import numpy as np
from shapely import Polygon, union_all
import bay_stairs
import east_climb


@lru_cache(maxsize=2)
def courses(path):
    lane = next(l for l in json.loads(path.read_text())['lanes'] if l['id']=='LN127')
    p = np.array(lane['pts'])[::-1,:2]
    return bay_stairs.flights([
        # N271 사진에서 잰 아래 계단. 참 없이 열세 단을 곧게 오르고, 담과 담 사이를 꽉 채운다.
        (115.65,81.60,29.32,0,.97),(115.33,81.92,29.33,0,.97),
        (112.55,84.78,31.64,13,.92),(111.99,85.44,31.65,0,.90),
        (110.84,87.00,31.67,0,.84),(109.64,88.64,31.69,0,.82),(*p[23],33.76,12,.88),
        (*p[25],34.46,4,.89),(*p[28],35.48,6,.89),
        (*p[31],35.52,0,.85),(*p[38],37.93,14,.79),
        (*p[41],38.95,6,.75),(101.21,99.25,39.,0,.73),
        (99.84,100.23,39.95,6,.74),(98.73,100.87,39.95,0,.72)])


def area(path):
    return union_all([Polygon([*a,*b[::-1]]) for a,b,*_ in courses(path)])


def info(path):
    record = bay_stairs.markers(courses(path))
    record['lane'] = 'tile_pass'
    # B2353 문 중심은 지도 문패 위치에서 남쪽으로 1.3 m 옮겨져 있다.
    right,left = record['rails']
    at = min(range(len(left)),key=lambda j:np.linalg.norm(np.array(left[j][:2])-[109.87,86.38]))
    record['rails'] = [right[2:-3],left[2:at-2],left[at+3:-3]]
    return record


@lru_cache(maxsize=2)
def profile(path):
    return bay_stairs.sample(courses(path))


def grade(path,name,v,tri):
    old = name in ('R_roji','R_conc_stair','R_conc_plain','R_informal')
    if not old and name not in ('W_kiso','W_kenchi','W_ishizumi','W_rc','T_ground','T_terrace'):
        return v,tri
    tree,width,height = profile(path)
    x,_,z = (v[tri].mean(1) if old else v).T
    ids = np.flatnonzero((x>96)&(x<117)&(z<-81)&(z>-103))
    d,i = tree.query(np.c_[x[ids],-z[ids]])
    if old:
        keep = np.ones(len(tri),bool)
        keep[ids[(d<width[i]+.56)&(i>0)&(i<tree.n-1)]] = False
        return v,tri[keep]
    margin = .66 if name=='T_ground' else .28
    corner = (x[ids]>106.7)&(x[ids]<111.2)&(z[ids]<-88.32)&(z[ids]>-92.7)
    margin = np.where(corner,1.21,margin)
    hit = (d<width[i]+margin)&(i>0)&(i<tree.n-1)
    out = v.copy()
    out[ids[hit],1] = np.minimum(v[ids[hit],1],height[i[hit]]-.21)
    return out,tri


def pads(path):
    rows = courses(path)
    yield from east_climb.slabs(rows,depth=5.35)
    # 계단 양쪽은 집터까지 완만하게 기울인 돌담으로 받친다.
    from north_loop import stone_faces
    for side in (0,1):
        wall = []
        for a,b,h,k,step in rows[1:-1]:
            p = a[side]
            out = p-a[1-side]
            out /= np.linalg.norm(out)
            def point(d,level):
                x,y = p+out*d
                return [x,level,-y]
            high = h-.075 if not step else (h+k)*.5-.055
            width = min(1.28,.48+max(0.,39.88-h)*.75)
            wall.append([point(-.028,h-5.2),point(-.028,high),point(width,high),point(width,h-5.2)])
        yield from stone_faces(np.array(wall)[::1 if side==0 else -1])
