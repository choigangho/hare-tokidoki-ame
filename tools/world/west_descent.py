"""LN040. 능선의 부채꼴 계단에서 서쪽 산길과 항구 굽이까지."""
import json
import numpy as np
from shapely import LineString, Polygon, contains_xy, union_all
import bay_stairs
import west_loop
import north_rest
import east_climb


def road(world):
    paths = {tuple(r['pts'][-1][:2]): r['pts'] for r in world['roads']}
    end = paths[36.15,220.24]
    start = paths[tuple(end[0][:2])]
    return np.array(start[start.index([20.84,193.11,67.76]):-1]+end[:-1])


def courses():
    # 기존 아랫단과 도로 끝 사이의 낙차를 포함한다. 위 16단의 첫 단면은 그대로 둔다.
    cuts = np.linspace([[35.14,219.24],[35.14,221.38]],[[40.412,219.271],[40.412,221.309]],17)
    levels = np.linspace(79.06,81.85333,17)
    return [(a,b,h,k,True) for a,b,h,k in zip(cuts,cuts[1:],levels,levels[1:])]


def zone(world):
    upper = next(l for l in world['lanes'] if l['id']=='LN040')
    return union_all([LineString(road(world)[:,:2]).buffer(1.32),
                      LineString(np.array(upper['pts'][5:])[:,:2]).buffer(1.16),
                      Polygon([*courses()[0][0],*courses()[-1][1][::-1]])])


def grade(name,v,tri):
    if name=='R_roji':
        # 아래 첫 단 옆에 남은 옛 삼각형 참과 능선 계단 아래의 급경사 접합부.
        x,h,z = v[tri].mean(1).T
        tri = tri[~((x>36)&(x<40)&(z<-218)&(z>-222))]
        x,h,z = v.T
        cap = (x>45)&(x<48)&(z<-222.3)&(z>-223.2)&(h>84.65)
        v = v.copy()
        v[cap,1] = 84.54
    if name=='R_conc_stair':
        x,h,z = v[tri].mean(1).T
        tri = tri[~((x>36)&(x<40.412)&(z<-218)&(z>-222)&(h<81.855))]
    if name in ('T_ground','W_ishizumi','W_kiso','W_kenchi','W_rc','T_terrace'):
        x,h,z = v.T
        near = (x>34.97)&(x<40.44)&(z<-219.12)&(z>-221.51)
        v = v.copy()
        v[near,1] = np.minimum(h[near],78.95+(x[near]-35.14)*.53)
    return v,tri


def pads():
    yield from east_climb.slabs(courses(),depth=4.5)


def info(world,lips,walk):
    # 맨 위의 부채꼴 단은 bamboo_turn.py의 새 갈림길이 대신한다.
    if len(lips)!=13:
        raise ValueError(('LN040 위쪽 단 이음',len(lips)))
    data = bay_stairs.markers(courses())
    # 위쪽은 계단이 갈림길 전체 너비까지 벌어진다. 양쪽 지주는 각 단 코에서 따로 잰다.
    seam = [40.412,219.371,82.0225,40.412,221.209,82.0225,1.,0.]
    data['lips'].extend([seam]+lips)
    for p in lips:
        a,b = np.reshape(p[:6],(2,3))
        gap = (b-a)*(.085/np.linalg.norm(b-a))
        data['rails'][0].append((a+gap).tolist())
        data['rails'][1].append((b-gap).tolist())
    lane = road(world)
    tangent = np.gradient(lane[:,:2],axis=0)
    normal = tangent[:,::-1]*[-1,1]
    normal /= np.linalg.norm(normal,axis=1)[:,None]
    rim = lane.copy()
    rim[:,:2] += normal*1.19
    data['rails'][1][:0] = rim[:-1].round(4).tolist()
    data['lane'] = 'LN040'
    data['descent'] = lane[:-1].tolist()+data.pop('walk')+[
        [*p,80.5+(i+9)*4.06/24] for i,p in enumerate(walk)]
    return data


def garden(path,source,world,scatter):
    p,t = next((v,t) for key,_,v,_,_,t in source if key=='T_ground')
    q = p[t]
    x,h,z = q.mean(1).T
    walk = zone(world).union(west_loop.zone(world))
    strip = walk.buffer(3.35).difference(walk.buffer(.28))
    plants = json.loads(path.read_text())
    scatter(q[contains_xy(strip,x,-z)],walk.buffer(.31),np.random.default_rng(40),plants,'항구 굽이 산길',.021)
    north_rest.verge(world,q,plants,scatter)
    west_loop.lower_garden(plants)
    path.write_text(json.dumps(plants,separators=(',',':')))
