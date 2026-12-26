"""보행면 생성. 길과 야외 지면의 윗면을 12.5 cm 간격으로 찍고, 출발점에서 닿는 범위를 검사한다."""
from pathlib import Path
import json
import port_steps
import lane_shore
import port_road
import piano_lane
import bay_stairs
import tile_pass
import wall_steps
import ridge_link
import west_descent
import west_loop
import north_rest
import needle_lane
import upper_bend
import car_park
import plaza
import market_fork
import struct
import zlib
import quay
import rail_lane
import grove_steps
import east_steps
import east_climb
import east_spur
import east_ridge
import north_loop
import four_steps
import shrine_rise
import stationery
import east_doors
import citrus_lane
import camera_lane
import roof_lane
import lookout_bend
import ridge_forks
import north_ridge

import numpy as np
import rail_east
import rail_side
import sando
import school_front
import school_pass
import avenue_corner
import upper_lane
import gable_lane
import gym_lane
import shrine_yard
import shrine_lane
import tea_lane
import gate_lane
import hill_end
# [구역 E01]
# [구역 E02]
# [구역 E06] 자기 구역 줄 바로 아래에만 더한다(AGENTS.md 여러 구역 동시 작업)
import school_road
# [구역 E11]
import shrine_corner
import corner_east
import shrine_back
# [구역 E14]
import east_street
# [구역 E15]
# [구역 E25]
# [구역 E35]
import shrine_fork
import ridge_lane
import stone_ridge
import bamboo_turn
import vine_lane
import bank_fork
import hotel_yard
# 서부 W02 N218
import empty_house
import shade_fork
# [구역 E42]
# [구역 끝]
from shapely import contains_xy, prepare
from shapely.geometry import Polygon, LineString
from shapely.ops import unary_union
from scipy import ndimage as ndi
from scipy.sparse import csr_matrix
from scipy.sparse.csgraph import connected_components

SCALE = 8
# 서쪽 부두까지 남쪽으로만 늘린다. 북쪽 끝과 칸 간격은 그대로 둔다.
X0, Y0 = -26, -56
W, H = 440*SCALE, (327-Y0)*SCALE
MAX_RISE = 0.295
VOID = -32768


def draw(z, vertices, triangles, slope=1/0.75):
    # glTF 좌표를 지도의 동·북·높이로 변환하고 평면 무게중심 좌표로 보간한다.
    points = vertices[:,[0,2,1]].astype(float)
    points[:,:2] = (points[:,:2]*[1,-1]-[X0,Y0])*SCALE
    for first in range(0,len(triangles),4096):
        tri = points[triangles[first:first+4096]]
        a,b,c = tri.transpose(1,0,2)
        u = b-a
        v = c-a
        normal = np.cross(u,v)
        valid = normal[:,2] > np.hypot(normal[:,0],normal[:,1])*SCALE/slope
        lo = np.maximum(0,np.ceil(tri[:,:,:2].min(1)-1e-5).astype(int))
        hi = np.minimum([W-1,H-1],np.floor(tri[:,:,:2].max(1)+1e-5).astype(int))
        nx,ny = np.maximum(hi-lo+1,0).T
        counts = nx*ny*valid
        repeat = np.repeat(np.arange(len(a)),counts)
        if not len(repeat):
            continue
        offsets = np.arange(len(repeat))-(np.cumsum(counts)-counts)[repeat]
        x = lo[repeat,0]+offsets%nx[repeat]
        y = lo[repeat,1]+offsets//nx[repeat]
        dx,dy = x-a[repeat,0], y-a[repeat,1]
        s = (dx*v[repeat,1]-dy*v[repeat,0])/normal[repeat,2]
        t = (dy*u[repeat,0]-dx*u[repeat,1])/normal[repeat,2]
        ok = (s>=-1e-5)&(t>=-1e-5)&(s+t<=1.00001)
        heights = a[repeat,2]+s*u[repeat,2]+t*v[repeat,2]
        np.maximum.at(z,(y[ok],x[ok]),heights[ok])


def graph(z):
    cells = np.flatnonzero(z.ravel()>VOID)
    inv = np.full(z.size,-1,dtype=np.int32)
    inv[cells] = np.arange(len(cells))
    indices,targets = [],[]
    for step in (1,W):
        other = cells+step
        mask = (inv[other]>=0)&(np.abs(z.flat[cells]-z.flat[other])<=MAX_RISE)
        indices.append(inv[cells[mask]])
        targets.append(inv[other[mask]])
    i,j = np.concatenate(indices),np.concatenate(targets)
    return cells,csr_matrix((np.ones(len(i),np.uint8),(i,j)),shape=(len(cells),len(cells)))


def wall_mask(mask,z,triangles):
    # 수직면은 면적이 0이라 수직 광선에서 빠진다. 각 변을 반 칸 이하로 나눠 높이를 대조한다.
    for first in range(0,len(triangles),4096):
        tri = triangles[first:first+4096]
        low,high = tri[:,:,1].min(1),tri[:,:,1].max(1)
        for i in range(3):
            a = tri[:,i,:][:,[0,2]]
            d = tri[:,i-1,:][:,[0,2]]-a
            counts = np.ceil(np.linalg.norm(d,axis=1)*SCALE*2).astype(int)+1
            ids = np.repeat(np.arange(len(a)),counts)
            t = (np.arange(len(ids))-(np.cumsum(counts)-counts)[ids])/counts[ids]
            p = a[ids]+d[ids]*t[:,None]
            x,y = np.rint((p*[1,-1]-[X0,Y0])*SCALE).astype(int).T
            valid = (x>=0)&(x<W)&(y>=0)&(y<H)
            x,y,ids = x[valid],y[valid],ids[valid]
            base = z[y,x]
            solid = (high[ids]>base+.24)&(low[ids]<base+1.95)
            mask[y[solid],x[solid]] = True


def build_walk(read, tmp, plan, dest, additions):
    world = json.loads((tmp/'world_v11.json').read_text())
    bay_stairs.setback(world["houses"])
    network = json.loads((plan/'lanes_l2.json').read_text())
    z = np.full((H,W), VOID, np.float32)
    # 집터 외부의 땅과 실제 마당·현관 계단까지 담는다. 도로나 계단과 겹치는 곳은 길을 우선한다.
    for key,_,v,_,_,tri in read(tmp/'SM_Terrain.glb'):
        if key == 'T_ground':
            draw(z,stationery.seat(key,v),tri,slope=0.42)
    paths = np.full_like(z,VOID)
    crest = north_ridge.corridor(world).union(ridge_forks.corridor(world))
    for key,_,v,_,_,tri in read(tmp/'SM_Paths.glb'):
        if key == 'T_terrace':
            draw(z,stationery.seat(key,v),tri,slope=0.42)
        elif key in ('R_roji','R_asphalt','R_station_tile','R_conc_stair','R_informal','R_conc_plain'):
            draw(paths,v,tri)
            if key=='R_conc_stair':
                crest = crest.union(north_ridge.step_area(v,tri))
    from shop_steps import existing_steps
    existing_steps(paths,read,tmp,draw,additions)
    # 북서쪽 능선은 지도에 있는 공공 계단과 포장 구간만 연다. 비탈과 집터는 제외한다.
    east_climb.pave_rows(paths,X0,Y0,SCALE,shrine_rise.courses())
    east_climb.pave_rows(paths,X0,Y0,SCALE,four_steps.courses())
    east_climb.pave_rows(paths,X0,Y0,SCALE,north_loop.all_rows(tmp/"world_v11.json"))
    east_climb.pave_rows(paths,X0,Y0,SCALE,east_ridge.upper(tmp/"world_v11.json"))
    east_climb.pave_rows(paths,X0,Y0,SCALE,east_ridge.courses(tmp/"world_v11.json"))
    east_climb.pave_rows(paths,X0,Y0,SCALE,east_spur.approach(tmp/"world_v11.json"))
    east_climb.pave_rows(paths,X0,Y0,SCALE,east_spur.courses(tmp/"world_v11.json"))
    east_climb.paving(paths,X0,Y0,SCALE,tmp/"world_v11.json")
    east_climb.pave_rows(paths,X0,Y0,SCALE,piano_lane.courses(tmp/"world_v11.json"))
    east_climb.pave_rows(paths,X0,Y0,SCALE,upper_bend.courses(tmp/"world_v11.json"))
    east_climb.pave_rows(paths,X0,Y0,SCALE,port_steps.courses())
    east_climb.pave_rows(paths,X0,Y0,SCALE,port_road.courses())
    twin = north_loop.twin(tmp/"world_v11.json")
    east_climb.pave_rows(paths,X0,Y0,SCALE,twin)
    east_climb.pave_rows(paths,X0,Y0,SCALE,bay_stairs.courses(tmp/"world_v11.json"))
    east_climb.pave_rows(paths,X0,Y0,SCALE,tile_pass.courses(tmp/"world_v11.json"))
    east_climb.pave_rows(paths,X0,Y0,SCALE,wall_steps.courses())
    east_climb.pave_rows(paths,X0,Y0,SCALE,ridge_link.courses())
    east_climb.pave_rows(paths,X0,Y0,SCALE,lookout_bend.courses(tmp/'world_v11.json'))
    # 집터로 보행 범위를 넓히지 않고 기존 길에서 꺼진 부분만 메운다.
    for grid in (z,paths):
        east_climb.pave_rows(grid,X0,Y0,SCALE,ridge_link.corner(),raise_above=VOID)
    east_climb.pave_rows(paths,X0,Y0,SCALE,west_descent.courses())
    east_climb.pave_rows(paths,X0,Y0,SCALE,west_loop.courses())
    east_climb.pave_rows(paths,X0,Y0,SCALE,needle_lane.courses(tmp/"world_v11.json"))
    north_rest.pave(paths,X0,Y0,SCALE)
    extension = paths>VOID
    np.copyto(z,paths,where=paths>VOID)
    del paths
    # 건물 실내와 선로는 제외하고 건널목은 남긴다. 마당의 소유 구분은 쓰지 않는다.
    import shrine
    import school
    for key,_,v,_,_,tri in read(tmp/'SM_Story.glb'):
        if key == 'S_gravel':
            draw(z,v,tri)
    court = shrine.court()
    homes = unary_union([Polygon(a['poly']).buffer(.24).difference(court) if a['id']=='B2086'
                         else Polygon(a['poly']).buffer(.24) for a in world['houses'] if a['id'] not in ('B2490','B2396',*shade_fork.HOMES)])
    def polygons(key):
        return unary_union([Polygon(p['ext'],p.get('holes',[])).buffer(0) for p in network[key]])
    no_rail = polygons('rail').difference(polygons('crossings').buffer(.18))
    # 식당 뒤편에서 B2557과 B2561 사이를 지나 녹나무 그늘까지 이어지는 샛길.
    shade = Polygon([(236,37),(244,39),(257,40),(259,32),(258,26),(248,26),(244,30),(238,32)])
    allowed = Polygon(world['boundary']).union(shade).union(market_fork.BACK).union(market_fork.coast_loop(world)).union(quay.zone(world)).union(citrus_lane.zone(world)).union(rail_east.zone(world)).difference(homes).difference(no_rail)
    extra = crest.union(east_steps.zone()).union(east_climb.zone(world))
    extra = extra.union(east_spur.zone(tmp/"world_v11.json")).union(east_ridge.zone(tmp/"world_v11.json"))
    extra = extra.union(shrine_rise.zone()).union(four_steps.zone()).union(north_loop.zone(tmp/"world_v11.json")).difference(homes).difference(no_rail)
    extra = extra.union(unary_union([Polygon([*a,*b[::-1]]) for a,b,*_ in twin]).difference(homes))
    extra = extra.union(bay_stairs.area(tmp/"world_v11.json").difference(homes))
    extra = extra.union(tile_pass.area(tmp/"world_v11.json").difference(homes))
    extra = extra.union(wall_steps.area())
    extra = extra.union(ridge_link.area().difference(homes))
    extra = extra.union(lookout_bend.area(tmp/'world_v11.json').difference(homes))
    # 학교 뒤 윗집 LN135. 지도에 남은 계단과 B1972 문 앞 세 단의 참만 잇는다.
    school_end = next(l for l in world['lanes'] if l['id']=='LN135')
    spine = LineString(np.asarray(school_end['pts'])[:,:2])
    extra = extra.union(spine.buffer(.75).difference(homes))
    landing = Polygon([(180.49,261.54),(181.71,261.43),(184.28,263.46),
                       (183.54,264.57),(180.46,262.85)])
    allowed = allowed.union(landing.difference(homes))
    extra = extra.union(west_descent.zone(world).union(west_loop.zone(world)).difference(homes))
    extra = extra.union(north_rest.zone(world).difference(homes))
    extra = extra.union(needle_lane.zone(tmp/"world_v11.json").difference(homes))
    bay_walls = bay_stairs.upper_banks()
    allowed = allowed.difference(bay_walls)
    extra = extra.difference(bay_walls)
    prepare(allowed)
    prepare(extra)
    for row in range(0,H,160):
        y,x = np.nonzero(z[row:row+160]>VOID)
        y += row
        keep = contains_xy(allowed,X0+x/SCALE,Y0+y/SCALE)
        keep |= extension[y,x] & contains_xy(extra,X0+x/SCALE,Y0+y/SCALE)
        z[y[~keep],x[~keep]] = VOID
    # 실제 옹벽의 세로 면과 돌출된 건물 부품이 몸 높이에 걸치는 곳을 막는다.
    obstacles = np.zeros_like(z,dtype=bool)
    for path in [tmp/'SM_Walls.glb',tmp/'home/SM_Houses.glb',tmp/'SM_Story.glb']:
        parts = read(path)
        if path.name=='SM_Houses.glb':
            from utilities import clear_heaters
            parts = list(parts)
            clear_heaters(parts)
        for key,_,v,_,_,tri in parts:
            if key=='B_canopy' or not key.startswith(('W_', 'H_', 'B_','S_')):
                continue
            wall_mask(obstacles,z,v[tri])
    # 집 외벽과 옹벽은 한 칸 더 물린다. 골목 가구는 마지막 공통 여유만 적용한다.
    obstacles = ndi.binary_dilation(obstacles)
    street = Path(__file__).resolve().parents[2]/'game/assets/map/mesh/finish/SM_Finish_C1.glb'
    for key,_,v,_,_,tri in read(street,street=True):
        if key=='W_kiso~v':
            tri = tri[~bay_stairs.old_border(key,v[tri])]
        if key.startswith(('H_', 'W_', 'B_', 'X_steel', 'X_conc_pole', 'X_handrail')):
            wall_mask(obstacles,z,v[tri])
    trees = dest.with_name("trees.json")
    if trees.exists():
        for kind,x,_,nz,scale,_ in json.loads(trees.read_text()):
            if kind in ('shrub','bloom','sedge','ajisai'):
                continue
            ix,iy = round((x-X0)*SCALE),round((-nz-Y0)*SCALE)
            radius = max(1,round((.29 if kind=='kusu' else .14)*scale*SCALE))
            if radius<=ix<W-radius and radius<=iy<H-radius:
                obstacles[iy-radius:iy+radius+1,ix-radius:ix+radius+1] = True
    shrine.paving(z,obstacles,X0,Y0,SCALE,world)
    shrine.rear(z,obstacles,X0,Y0,SCALE)
    school.paving(z,obstacles,X0,Y0,SCALE)
    lane_shore.paving(z,obstacles,X0,Y0,SCALE)
    east_doors.paving(z,obstacles,X0,Y0,SCALE)
    east_steps.paving(z,obstacles,X0,Y0,SCALE)
    quay.paving(z,obstacles,X0,Y0,SCALE)
    rail_side.paving(z,obstacles,X0,Y0,SCALE)
    sando.paving(z,obstacles,X0,Y0,SCALE)
    school_front.paving(z,obstacles,X0,Y0,SCALE)
    school_pass.paving(z,obstacles,X0,Y0,SCALE)
    avenue_corner.paving(z,obstacles,X0,Y0,SCALE)
    upper_lane.paving(z,obstacles,X0,Y0,SCALE)
    gable_lane.paving(z,obstacles,X0,Y0,SCALE)
    gym_lane.paving(z,obstacles,X0,Y0,SCALE)
    gate_lane.paving(z,obstacles,X0,Y0,SCALE)
    hill_end.paving(z,obstacles,X0,Y0,SCALE)
    shrine_yard.paving(z,obstacles,X0,Y0,SCALE)
    shrine_lane.paving(z,obstacles,X0,Y0,SCALE)
    tea_lane.paving(z,obstacles,X0,Y0,SCALE)
    # [구역 E01]
    # [구역 E02]
    # [구역 E06] 자기 구역 줄 바로 아래에만 더한다(AGENTS.md 여러 구역 동시 작업)
    school_road.paving(z,obstacles,X0,Y0,SCALE)
    # [구역 E11]
    shrine_corner.paving(z,obstacles,X0,Y0,SCALE)
    corner_east.paving(z,obstacles,X0,Y0,SCALE)
    shrine_back.paving(z,obstacles,X0,Y0,SCALE)
    # [구역 E14]
    east_street.paving(z,obstacles,X0,Y0,SCALE)
    # [구역 E15]
    # [구역 E25]
    # [구역 E35]
    shrine_fork.paving(z,obstacles,X0,Y0,SCALE)
    ridge_lane.paving(z,obstacles,X0,Y0,SCALE)
    stone_ridge.paving(z,obstacles,X0,Y0,SCALE)
    bamboo_turn.paving(z,obstacles,X0,Y0,SCALE)
    vine_lane.paving(z,obstacles,X0,Y0,SCALE)
    bank_fork.paving(z,obstacles,X0,Y0,SCALE)
    hotel_yard.paving(z,obstacles,X0,Y0,SCALE)
    empty_house.paving(z,obstacles,X0,Y0,SCALE)
    shade_fork.paving(z,obstacles,X0,Y0,SCALE)
    # [구역 E42]
    # [구역 끝]
    rail_lane.paving(z,obstacles,X0,Y0,SCALE)
    grove_steps.paving(z,obstacles,X0,Y0,SCALE)
    car_park.block(obstacles,X0,Y0,SCALE)
    plaza.block(obstacles,z,X0,Y0,SCALE)
    camera_lane.paving(z,obstacles,X0,Y0,SCALE)
    wall_steps.clear(obstacles,X0,Y0,SCALE)
    z[obstacles] = VOID
    del obstacles
    # 굽은 계단과 측면 화단은 본편에서 확정한 좌표를 그대로 쓴다.
    z[round((74.15-Y0)*SCALE):round((85.4-Y0)*SCALE),round((178.85-X0)*SCALE):round((189-X0)*SCALE)] = VOID
    # 양옆으로 1칸을 물려 벽과 단차의 테두리에서 몸이 뜨는 일을 줄인다.
    z[~ndi.binary_erosion(z>VOID)] = VOID
    market_fork.passage(z,X0,Y0,SCALE,world)
    needle_lane.pave_core(z,X0,Y0,SCALE,tmp/"world_v11.json")
    # 서쪽 가게 뒤 첫 굽이. 벽 위의 처마와 아래쪽 옹벽은 보행자 높이 밖이다.
    east_climb.pave_inset(z,X0,Y0,SCALE,west_loop.courses()[:19],.32)
    cells, links = graph(z)
    _, label = connected_components(links,directed=False)
    px,py,_ = world['spawn']['at']
    origin = round((py-Y0)*SCALE)*W+round((px-X0)*SCALE)
    assert origin in cells
    active = label==label[np.searchsorted(cells,origin)]
    reached = cells[active]
    print('[town12] 야외 보행면 %.0f m², 출발점 연결 %.0f m²' % (len(cells)/SCALE**2,len(reached)/SCALE**2))
    z.flat[cells[~active]] = VOID
    out = np.full((H,W),VOID,'<i2')
    out.flat[reached] = np.rint(z.flat[reached]*100).astype('<i2')
    from stoops import install
    stoops = install(read,tmp,out,additions)
    dest.write_bytes(struct.pack('<4siiIII',b'HT12',X0,Y0,W,H,SCALE)+zlib.compress(out.tobytes(),3))
    routes(out,world,dest.with_name("routes.json"),stoops)
    return out


def exclude_rails(mask,rails,radius):
    for rail in rails:
        area = LineString(np.asarray(rail)[:,:2]).buffer(radius)
        x,y,r,b = area.bounds
        ii,jj = np.mgrid[int((y-Y0)*SCALE):int((b-Y0)*SCALE)+1,
                         int((x-X0)*SCALE):int((r-X0)*SCALE)+1]
        mask[ii,jj] &= ~contains_xy(area,X0+jj/SCALE,Y0+ii/SCALE)


def routes(height,world,dest,stoops,stair_rails=()):
    """길 가장자리보다 가운데를 선호하는 최단 경로를 찾아 실제 이동 검사에 쓴다."""
    from scipy.sparse.csgraph import dijkstra
    from skimage.measure import approximate_polygon
    from scipy.spatial import cKDTree
    # 기존 숲길 순회 검사는 샛길로 가로지르지 않는다. 실제 보행 지도는 그대로 두고
    # 목욕탕과 교정 사이는 별도의 양방향 검사로 연결한다.
    import bath_path
    height = height.copy()
    left,right,low,high = bath_path.CUT
    height[round((low-Y0)*SCALE):round((high-Y0)*SCALE),
           round((left-X0)*SCALE):round((right-X0)*SCALE)+1] = VOID
    # 어귀 기둥 둘레로는 길을 잡지 않는다.
    px,py = np.meshgrid(np.arange(W)/SCALE+X0,np.arange(height.shape[0])/SCALE+Y0)
    height[np.hypot(px-quay.MOUTH_POST[0],py-quay.MOUTH_POST[1])<.55] = VOID
    cells,links = graph(np.where(height==VOID,VOID,height.astype('f')/100))
    yy,xx = np.divmod(cells,W)
    tree = cKDTree(np.column_stack([xx/SCALE+X0,yy/SCALE+Y0]))
    origin = tree.query(world['spawn']['at'][:2])[1]
    # 능선 삼거리의 난간을 피해 층계참 안쪽에서 돌도록 통과 폭을 계산한다.
    clear = height!=VOID
    exclude_rails(clear,ridge_forks.details()['rails']+[ridge_forks.SEA_BEND,ridge_forks.BROW_RIM],.31)
    clearance = np.maximum(.1,ndi.distance_transform_edt(clear).ravel()[cells])
    links = links.astype('f')
    links.data[:] = 1.0+32/np.square(clearance[links.indices])
    distance,prev = dijkstra(links,directed=False,indices=origin,return_predecessors=True)
    import shop_steps
    result = {"stoops":stoops,"shop_steps":shop_steps.routes()}
    entries = [h for h in world['houses'] if h.get('door')]
    dist, idx = tree.query([h['door']['at'] for h in entries])
    dz = np.abs(height.ravel()[cells[idx]]/100-np.array([h["door"].get("z",h["z"]) for h in entries]))
    print('[town12] 현관 1.2 m 안, 높이차 35 cm 이내',int(((dist<1.2)&(dz<.35)).sum()),'/',len(entries))
    sites = [r for r in world['roles'] if r['id'] in ('GAKKO_ST','SHOTEN','RIKKYO','CHIKA')]
    sites.append(dict(id='HARBOR_VIEW',at=[94.0,174.875]))
    sites.append(dict(id='HARBOR_SHORT',at=[94.0,174.875]))
    sites.append(dict(id="JINJA",at=[288.84,225.66]))
    sites.append(dict(id="HALL",at=[262.32,214.96]))
    sites.append(dict(id="STORE",at=[281.24,211.65]))
    sites.append(dict(id="GAKKO_ENTRY",at=[230.38,217.47]))
    sites.extend(dict(id=h['id'],at=h['door']['at']) for h in entries if h['id'] in ('B2371','B2372'))
    sites.append(dict(id="BANK_ENTRY",at=[230.63,55.35]))
    sites.append(dict(id="QUAY",at=quay.TARGET))
    sites.append(dict(id="LN094",at=[205.39,105.1]))
    sites.append(dict(id="GYM",at=[245.14,170.84]))
    sites.append(dict(id="NORTH_RIDGE",at=[75.41,253.12]))
    safe_prev = None
    for place in sites:
        route_prev = prev
        via = front = None
        if place['id']=='QUAY':
            # 정류장 지름길이 열려도 기존 상점길 남쪽 삼거리부터 부두까지의 동선을 검사한다.
            via = tree.query([267.,58.5])[1]
            _,route_prev = dijkstra(links,directed=False,indices=via,return_predecessors=True)
        if place['id']=='HARBOR_VIEW':
            # 학교 뒷길이 열려도 차도로 되돌아가지 않도록 LN141과 LN135가 만나는 능선을 지난다.
            via = tree.query([193.,245.])[1]
            _,route_prev = dijkstra(links,directed=False,indices=via,return_predecessors=True)
            # 계단 손잡이로 길이 좁아져도 참배 돌계단과 학교 앞길을 지난다.
            front = tree.query([284.6,175.])[1]
            _,front_prev = dijkstra(links,directed=False,indices=front,return_predecessors=True)
        if place['id'] in ('GYM','HARBOR_SHORT','NORTH_RIDGE') and safe_prev is None:
            # 오르막 옆 평지와 40 cm 넘는 낙차가 있다. 사방으로 걸을 수 있는 칸을 기준으로 폭을 잰다.
            degree = np.diff(links.indptr)+np.bincount(links.indices,minlength=len(cells))
            safe = np.zeros_like(height,bool)
            safe.flat[cells] = degree==4
            # 차도에서 계단 옆 난간을 가로지르지 않도록 손잡이까지의 여유를 반영한다.
            exclude_rails(safe,roof_lane.exit_details()['rails'],.28)
            # 역 뒤 지름길이 열리면 LN136 옹벽 쪽 빈 땅도 최단 경로 후보가 된다.
            # 실제로 생성한 손잡이 옆 31 cm는 중심선이 넘어가지 않게 한다.
            open_cells = np.ones_like(safe)
            exclude_rails(open_cells,stair_rails,.31)
            safe &= open_cells
            room = 1+ndi.distance_transform_edt(safe).ravel()[cells]
            links.data[:] = 1.0+32/np.square(room[links.indices])
            allowed = open_cells.ravel()[cells]
            links.data[~allowed[links.indices] | ~np.repeat(allowed,np.diff(links.indptr))] = np.inf
            safe_dist,safe_prev = dijkstra(links,directed=False,indices=origin,return_predecessors=True)
        if place['id'] in ('GYM','HARBOR_SHORT','NORTH_RIDGE'):
            route_prev = safe_prev
        candidates = tree.query_ball_point(place['at'],1.0 if place['id'].startswith('B') else 3.0)
        if route_prev is safe_prev:
            candidates = [i for i in candidates if np.isfinite(safe_dist[i])]
        if not candidates:
            continue
        k = min(candidates,key=lambda i:np.hypot(xx[i]/SCALE+X0-place['at'][0],yy[i]/SCALE+Y0-place['at'][1])+3/clearance[i])
        assert np.isfinite(distance[k])
        steps = []
        while k!=origin:
            steps.append([xx[k]/SCALE+X0,yy[k]/SCALE+Y0])
            if k==via:
                route_prev = prev if front is None else front_prev
            if k==front:
                route_prev = prev
            k=route_prev[k]
        steps.append(world['spawn']['at'][:2])
        path = approximate_polygon(np.array(steps[::-1]),tolerance=.14)
        result[place['id']] = path.tolist()
        print('[town12]',place['id'],round(np.linalg.norm(np.diff(path,axis=0),axis=1).sum(),1),'m',len(path))
    result['HARBOR_LOOP'] = quay.harbor_loop(world).tolist()
    result['EAST_LANE'] = quay.east_lane(world)[:,:2].tolist()
    dest.write_text(json.dumps(result,separators=(',',':')))


if __name__=='__main__':
    from bake import read, PLAN, OUT, pack
    from tread import tread
    import sys
    tmp = Path(sys.argv[1])
    steps = []
    build_walk(read,tmp,PLAN/'data',OUT/'walk.bin',steps)
    tread(OUT/'walk.bin',OUT/'tread.bin')
    pack([tmp/'SM_Paths.glb'],OUT/'Roads.glb',steps)
