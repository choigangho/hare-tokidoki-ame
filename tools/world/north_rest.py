"""서쪽 고개에서 북쪽 산길 끝까지. 옛 포장을 보존하고 마지막 굽이에 작은 정자를 둔다."""
import numpy as np
from shapely import LineString, box, contains_xy
import descent

LEVEL = 63.46
DECK = box(-14.76,286.48,-9.48,290.66)
ENTRY = box(-9.5,287.56,-8.41,289.58)


def road(world):
    roads = {tuple(r['pts'][-1][:2]):r['pts'] for r in world['roads']}
    return np.array(roads[-3.9,204.98][:-1]+roads[-7.34,289.65])


def zone(world):
    return LineString(road(world)[:,:2]).buffer(1.29).union(DECK).union(ENTRY)


def pave(paths,x0,y0,scale):
    y,x = np.mgrid[round((286-y0)*scale):round((291-y0)*scale),
                   round((-15-x0)*scale):round((-8-x0)*scale)]
    deck = contains_xy(DECK.union(ENTRY),x/scale+x0,y/scale+y0)
    paths[y[deck],x[deck]] = LEVEL


def info(world,source,junction):
    path = road(world)
    tangent = np.gradient(path[:,:2],axis=0)
    left = tangent[:,::-1]*[-1,1]/np.linalg.norm(tangent,axis=1,keepdims=True)
    # 첫 지주는 서쪽 산길의 마지막 지주와 공유한다. 정자 입구 두 미터는 비운다.
    rim = path[:,:2]+left*1.12
    rim[0] = junction[:2]
    rim[101] = [-9.12,287.47]
    # 마지막 측점에서 반걸음 뒤, 실제 아스팔트 끝에 돌아 나가는 난간을 붙인다.
    posts = np.vstack([rim[:102],[-8.41,290.25],[-7.28,290.33],[-6.18,290.06]])
    heights = descent.road_heights(source,posts,(-14,11,193,294))
    rail = [[x,y,h] for x,h,y in heights]
    rail[0] = junction
    return dict(lane='north_rest',lips=[],rails=[rail[:102],rail[102:]],trail=path.tolist(),
                patio=[*DECK.bounds,LEVEL,*ENTRY.bounds])


def verge(world,triangles,plants,scatter):
    q = triangles
    x,_,z = q.mean(1).T
    walk = zone(world)
    border = walk.buffer(3.8).difference(walk.buffer(.22))
    scatter(q[contains_xy(border,x,-z)],walk.buffer(.32),np.random.default_rng(198),
            plants,'북쪽 정자 산길',.034)
    # 지면에서 자라는 감나무는 마루와 지붕을 관통하지 않도록 정자 밖에만 남긴다.
    inside = walk.buffer(.24)
    plants[:] = [p for p in plants if not (-16<p[1]<-6 and -292<p[3]<-285 and
                 contains_xy(inside,p[1],-p[3]))]
