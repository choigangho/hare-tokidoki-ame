"""Merge clipped source paths. Keep bridges and tunnels out of planar noding."""
from build import *
import locked,field
from shapely.ops import substring
from scipy.spatial import cKDTree
from shapely import Point
from tiles import more

west=box(-26,-56,380,340)
extension=box(370,100,930,640)-west

def fragments(line):
    for p in get_parts(line):
        if p.geom_type=='LineString' and p.length>.08:
            yield p

def graph_edges(graph):
    return [(e['id'],LineString([r[:2] for r in e['rows']])) for e in graph.edges]

def generate(cache,expand):
    load_south(cache)
    extra=more(cache) if expand else {}
    if expand and not (extra['2201'] and extra['2221']):
        raise FileNotFoundError('동쪽 도로 경계가 없습니다. tiles.py로 동쪽 자료를 먼저 준비하세요.')
    g=Graph(extra.get('2201',[])+extra.get('2221',[]))
    pilot(g.add)
    locked.fixed(g)
    area=west|extension if expand else west
    byid={e['id']:e for e in g.edges}
    def end(name,idx):return tuple(byid[name]['rows'][idx][:2])
    raw=[]
    def put(key,points,w,kind='',src='survey',level=0):
        line=LineString(np.array(points)[:,:2])
        if line.length>.08:raw.append([key,line,w,kind,src,level])
    def join(key,a,b,width=1.5,kind='골목'):
        put(key,[a,b],width,kind,'junction')
    join('south-tile',(239.78,130.25),end('tile-s',0),2.45)
    join('pass-apron',end('school-pass',-1),end('north-steps',0))
    pins[(243.4,152.67)]=14.61
    join('north-exit',end('north-landing',-1),(242.41,187.6),2.35)
    join('court',end('gym-steps',-1),end('gate',0),3.2)
    join('court-s',end('school-stair',-1),end('gate',0),3.4)
    join('front',end('school-stair',0),(282.15,180.67),2.4)
    join('entry',(241.665,153),(243.4,152.67),2.0)
    put('west-spur',[(-10.6,77.92),(-7.6,77.78),(6.27,70.555)],.93,'','GSI 2201 branch, 2.8 m gap estimated')
    for i,r in enumerate(l2['road_cl']):
        if i==91 and expand:continue
        if i in [24,25,34,65,66,91]:
            g.omit.append([f'road{i}','TilePath 고정' if i in [65,66] else '겹친 차도 및 기존 동쪽 합류부'])
            continue
        line=LineString(np.array(r['pts'])[:,:2])
        for part in fragments((line&west)-first):
            pts=list(part.simplify(.18).coords)
            if part.length<1:continue
            if i==45:pts[-1]=(205.49,104.1)
            put(f'road{i}',pts,r['w'],'찻길' if r['w']>4 else '', 'lanes_l2.road_cl')
    replaced={
        'LN005':'bridge 북단·철길로 내려가는 별도 통로 미확인',
        'LN015':'bridge 북단·선로 높이를 육교 보행면으로 쓰지 않음',
        'LN035':'road68 광장과 bridge 접속부·옹벽 바깥 하강 미확인',
        'LN049':'bridge 북단 진입부로 통합',
        'LN018':'R57과 road57:2 공통 포장',
        'LN137':'R56과 R57 및 road57:2 공통 포장',
        'LN099':'north-steps 및 north-landing에 통합',
        'LN101':'north-left 및 north-landing에 통합',
        'LN094':'rail_lane','LN100':'gym_lane'}
    for key in ('LN030','LN031','LN116'):
        replaced[key]='camera-lane 통합·계단 밑 낮은 부분은 서쪽 가게 앞 보행선으로 대체'
    for r in net:
        key=r['id']
        if key in replaced:
            g.omit.append([key,replaced[key]])
            continue
        for part in fragments((LineString(np.array(r['pts'])[:,:2])&west)-first):
            if part.length<1.2:continue
            pts=list(part.simplify(.24).coords)
            if key=='LN053':pts[0]=(151.11,160)
            if key=='LN074':pts[0]=(144.24,160)
            if key=='LN112':
                pts=[pts[0],(314,184.4),(315.6,180.7),(317.7,178.45),(319.6,172.5),pts[-1]]
                put(key,pts,1.55,'비탈','gable_lane.py')
                continue
            kind='계단' if sum((x['t'][1]-x['t'][0]) for x in r['segs'] if x['kind']=='계단')>part.length*.64 else ''
            put(key,pts,r['w_med'],kind,'lane_net')
    rows=field.rail_profile()
    g.edges.append(dict(id='LN094',nodes=[g.node(r[:2],r[2])[0] for r in (rows[0],rows[-1])],
                  kind='계단',layer=0,steps=sum(r[7] for r in rows),source='field: N244/245/246 + DEM1',estimated=True,rows=rows))
    join('rail-foot',(210.38,85.50),(211.4,83.68))
    # Meet the upper landing, avoiding the shortcut down the retaining wall.
    put('bath-exit',[(200,109.39),(200.43,109.65),(201.02,110.30),
                     (201.54,111.01),(202.21,111.87),(203.21,112.27)],1.12,'비탈','field: N200/201/203 + road45')
    put('bridge',[(249.33,112.91),(251.19,111.21),(263.01,86.79)],2.5,'육교','w466766613',1)
    put('bridge-s',[(263.01,86.79),(265.91,79.99)],2.7,'계단','w467743641',1)
    pins[(263.01,86.79)]=9.52
    join('arcade-bridge',(265.91,79.99),(267.73,74.43),2.6)
    pins[(265.91,79.99)]=3.35
    pins[(249.33,112.91)]=9.57
    pins[(205.49,104.1)]=11.95
    pins.update({(339.8,11.92):2.41,(81.65,197.67):74.8,
                 (83.65,196.92):74.8,(277.31,195.511):24.14})
    pins[(210.38,85.5)]=6.08
    for k in [(73.36,-26.51),(64.73,-10.43),(55.84,6.15)]:pins[k]=-.4
    put('subway-s',[(73.36,-26.51),(64.73,-10.43)],3,'지하도','w751921466',-1)
    put('subway-n',[(64.73,-10.43),(55.84,6.15)],3,'지하도','w751921466',-1)
    for r in base['paths']:
        if r['id'] in ['w751921465','w751921467','w751921469']:
            put(r['id'],r['pts'],2.2,'계단','base.paths',-1)
    put('station-n',[(46.28,1.29),(46.15,4.38),(49.8,5.9),(53.6,8.2),(49.5,17.4),(44.82,20.99)],2.2,'골목','역 지하도 북쪽 출구')
    put('station-s',[(62.75,-32.03),(60.58,-33.26),(73.29,-56)],2.4,'골목','w751921470 역 남쪽 출구 (상부 추정)',-1)
    join('station-fork',(41.4,12.67),(49.5,17.4),1.2)
    # The platform is reached through w751921469. A surface link
    # to the southern stair would cross two live tracks.

    # Compare against existing surfaces before adding missing OSM portions.
    core=graph_edges(g)+[(p[0],p[1]) for p in raw]
    cover=sh.union_all([l.buffer(2.8) for _,l in core])
    for r in base['paths']:
        key=r['id']
        if key=='w307858902':
            g.omit.append([key,'B2505를 가로지르는 직선 대신 upper_lane.py의 집 앞길'])
            continue
        if key in ('w466766613','w467743641'):
            g.omit.append([key,'N239·N290 육교 상판과 두 계단으로 대체·Bridge.gd 기준'])
            continue
        if key in ('w958107647','w958105876','w958107595','w600003124','w751921466','w680490593'):
            g.omit.append([key,'집 관통 또는 기존 수작업·입체 경로로 대체'])
            continue
        line=LineString(r['pts'])&west
        if line.is_empty:continue
        rest=line-cover-first
        if rest.length<4:
            g.omit.append([key,'기존 길에 대응 또는 4m 미만 단편'])
            continue
        for j,part in enumerate(fragments(rest)):
            if part.length<3:continue
            put(key+'-'+str(j),list(part.coords),r['w'] or (5 if r['kind']=='road' else 1.45),'계단' if r['kind']=='stair' else '', 'base.paths',int(bool(r['bridge'])))
    # Side paths are synthetic door approaches. Keep only the exterior portion.
    for i,p in enumerate(l2['side_paths']):
        for part in fragments((LineString(p['pts'])&west)-first):
            put('side'+str(i),list(part.coords),.9,'','lanes_l2.side_paths')
    if expand:
        # The west survey extends past the seam here. Both GSI sides
        # end in a cap south of the fork, so this is a cul-de-sac.
        put('LN066',[(413.05,275.79),(412.75,273.96),(414.253,265.384)],1.24,
            '','lane_net + GSI 2221')
        g.omit.append(['LN019','osm_307662526·550 서쪽 경사면에 통합·x380 밖 lane_net 높이 제외'])
        put('road91',[(386.25,120.93),(385,124.9),(380,139.6),(377.78,144.88),(374.47,151.5)],1.05,'골목','lanes_l2.road_cl + GSI 2201')
        pins.update({(473.65,206.63):11.5,(478.67,208.76):11.5,(487.38,198.02):11.5,
                     (470.55,214.58):8.706,(487.18,213.74):6.8,(720.13,165.85):1.26})
        for r in east['roads']:
            key=r['id']
            ll=LineString(r['pts'])
            if key=='osm_307662526':
                ll=LineString([*r['pts'][:-1],(454.48,264.59),(452.0,271.89)])
            if key in ('osm_307662550','osm_403816087'):
                ll=LineString([(452.0,271.89) if p==[453.18,271.89] else p for p in r['pts']])
            if key=='osm_234829113':
                # Two surveys of the same bend approaching the mountain fork.
                ll=LineString(r['pts'][:14]+[(487.16,616.04),(487.18,614.18),(488.56,612.92),(493.47,611.11)]+r['pts'][15:])
            if key=='gsi_rdcl_123':
                ll=LineString([r['pts'][0],(524.52,576.73),r['pts'][-1]])
            if key=='gsi_rdcl_124':
                ll=LineString(r['pts'][8:])
                g.omit.append([key+' first bend','osm_234829113과 같은 오르막을 한 번만 사용'])
            for j,l in enumerate(fragments(ll&extension)):
                kind={'road':'찻길','arcade':'골목','steps':'계단','underpass':'지하도','overpass':'육교'}.get(r['kind'],'')
                if r['osm_hw']=='steps' or r['gsi_stone_steps']:kind='계단'
                level=1 if r['overpass'] or r['bridge'] else -1 if r['underpass'] or r['tunnel'] else 0
                if key=='osm_680062757':kind='계단'
                if key=='osm_1306592138':kind='지하도'
                if key=='osm_307662536':kind='비탈'
                put(key+'.'+str(j),list(l.coords),r['width'],kind,'features:'+r['width_source'],level)
    buildings=sh.union_all([Polygon(b['poly']).buffer(0) for b in base['buildings']+east['buildings'] if b.get('ft',b.get('ft_code'))!=3111 and b['id'] not in ('B2000','B2087','B2326','B2327')])
    candidates=[]
    for key,l,w,k,src,level in raw:
        if src=='lanes_l2.side_paths':
            w=min(w,.96)
            if key in ("side32","side34","side35"):
                dy={"side32":-.57,"side34":-.58,"side35":.46}[key]
                l=LineString([(x,y+dy) for x,y in l.coords])
        if src=='lanes_l2.side_paths' and (l.intersection(buildings).length>.25 or not l.intersects(cover)):
            g.omit.append([key,'가상 현관길, 타 건물 통과 또는 접속 불명'])
            continue
        if src=='base.paths' and l.intersection(buildings).length>1:
            g.omit.append([key,'건물 내부 OSM 선. 외부 연결 별도 확인'])
            continue
        if key in ('w751921464-0','side6','w680493170-0'):
            l=max(fragments(l-buildings.buffer(.45)),key=lambda x:x.length)
        candidates.append([key,l,w,k,src,level])
    from clearance import Clearance
    pins[(176.491,179.311)]=27.28  # road_cl 18/40 common height at N098
    assemble(g,candidates,Clearance(buildings) if expand else None)
    seen=set()
    for e in g.edges:
        if e['id'] in seen:e['id']+='-outer'
        seen.add(e['id'])
    field.roof_turn(g)
    field.tin_lane(g)
    field.bath_gate(g)
    field.chimney(g)
    field.rail_descent(g)
    field.ridge(g)
    field.port(g)
    field.school_corner(g)
    field.grove(g)
    field.ridge_lane(g)
    if expand:field.temple(g)
    consolidate(g)
    field.bamboo(g)
    field.vine(g)
    field.annex(g)
    field.station(g)
    import tree_turn
    tree_turn.connect(g)
    import ferry
    ferry.connect(g)
    import station_front
    station_front.fence(g)
    import grove_landing
    grove_landing.connect(g)
    import wood_stairs
    wood_stairs.connect(g)
    import wood_spur
    wood_spur.connect(g)
    import forest_turns
    forest_turns.connect(g)
    forest_turns.west_fork(g)
    import station_return
    station_return.connect(g)
    import fern_lane
    fern_lane.connect(g)
    import pier_lane
    pier_lane.connect(g)
    field.school_field_bend(g)
    import school_fork
    school_fork.connect(g)
    import cedar_pass
    cedar_pass.connect(g)
    from ridge_yard import connect
    connect(g)
    field.railway_mouth(g)
    field.woodland_spur(g)
    import lookout_entry
    lookout_entry.connect(g)
    import row_lane
    row_lane.connect(g)
    import west_ridge
    west_ridge.connect(g)
    tree_turn.east_bank(g)
    import rail_pass
    rail_pass.connect(g)
    import arcade_walk
    arcade_walk.connect(g)
    arcade_walk.market(g)
    import market_bridge
    market_bridge.connect(g)
    station_front.shop_row(g)
    grove_landing.shrine_side(g)
    grove_landing.ridge_fork(g)
    grove_landing.hill_rest(g)
    import rail_walk
    rail_walk.connect(g)
    compact(g)
    from grove import lower_spur
    lower_spur(g)
    g.save(area,cache if expand else None)
    return g

def consolidate(g):
    """Two exported centerlines sometimes trace one physical road.

    Keep the version attached to the through route. Only discard a matching
    spur and its sub-25cm snap if no third route needs that endpoint.
    """
    by_id={e['id']:e for e in g.edges}
    removed=set()
    lines=dict(graph_edges(g))
    # N312. Four lane skeleton pieces trace the pavement inside the
    # same level crossing. Both gates and tracks remain on road 57.
    stubs={'LN008','LN063','LN122:0','LN122:1'}
    through={'road57:1','road57:2','R57'}
    orphan={n for k in stubs for n in by_id[k]['nodes']}-{n for k in through for n in by_id[k]['nodes']}
    assert all(e['id'] in stubs or not orphan.intersection(e['nodes']) for e in g.edges)
    removed.update(stubs)
    for key in ['LN008','LN063','LN122']:
        g.omit.append([key,'N312 건널목 포장 안에 있어 road57에 통합'])
    # Opposite ends meet across the pilot boundary at y=60.
    end=by_id['R57']['rows'][-1]
    arm=by_id['road57:2']
    arm['rows'][-1]=field.section(end[5:7],end[3:5],end[2],center=end[:2])
    arm['rows'][-1][8]=end[8]

    for duplicate,through in [('road0','road23:0'),('road17:0','road23:2'),
                              ('road9','road35:1'),('road22','road16:2'),
                              ('road18','road40:1'),('road20:0','road11:12'),
                              ('road7:0','road26:2'),('road20:3','road11:15'),
                              ('road21:2','road15:2')]:
        a,b=by_id[duplicate],by_id[through]
        assert a['layer']==b['layer']==0
        assert lines[duplicate].hausdorff_distance(lines[through])<.25
        orphan,=set(a['nodes'])-set(b['nodes'])
        for edge in g.edges:
            if orphan not in edge['nodes'] or edge is a:continue
            assert edge['id'].startswith('join') and lines[edge['id']].length<.25
            assert set(edge['nodes']) & set(b['nodes'])
            removed.add(edge['id'])
        removed.add(duplicate)
        g.omit.append([duplicate.split(':')[0],duplicate+' 중복 구간을 '+through+'에 통합'])
    # A perpendicular projection a few centimetres short of a junction
    # can generate a second snap alongside the existing approach. Only
    # discard it when both ends remain connected by that same triangle.
    import networkx as nx
    graph=nx.Graph()
    for e in g.edges:
        if e['id'] not in removed and not e['layer']:
            graph.add_edge(*e['nodes'],key=e['id'])
    for edge in g.edges:
        k=edge['id']
        if not k.startswith('join') or k in removed or lines[k].length<.25:continue
        a,b=edge['nodes']
        for c in list(nx.common_neighbors(graph,a,b)):
            sides=[graph[c][v]['key'] for v in (a,b)]
            short,long=sorted(sides,key=lambda key:lines[key].length)
            if lines[short].length>.25 or lines[k].hausdorff_distance(lines[long])>.25:continue
            if long.startswith('join') and k<long:continue
            removed.add(k)
            graph.remove_edge(a,b)
            break
    g.edges=[e for e in g.edges if e['id'] not in removed]
    from crossings import crossings
    crossings(g)
    from quay import waterfront
    waterfront(g)
    from school_entry import entry
    entry(g)
    from precinct import precinct
    precinct(g)
    from arcade_end import connect
    connect(g)
    from rail_front import avenue,bus_stop
    avenue(g)
    bus_stop(g)
    from temple_bank import hillside
    hillside(g)
    from grove import fork
    fork(g)
    from wall_lane import wall_lane
    wall_lane(g)
    locked.below_lookout(g)
    locked.north_through(g)
    from east_wall import continuous
    continuous(g)
    compact(g)

def compact(g):
    used=sorted({n for e in g.edges for n in e['nodes']})
    # Fill vacant slots from the tail to retain unrelated node IDs.
    remap={n:n for n in used}
    vacancies=sorted(set(range(len(used)))-set(used))
    remap.update(zip((i for i in reversed(used) if i>=len(used)),vacancies,strict=True))
    g.nodes={xy:[remap[i],z] for xy,(i,z) in g.nodes.items() if i in remap}
    for edge in g.edges:
        edge['nodes']=[remap[n] for n in edge['nodes']]

def assemble(g,raw,clearance):
    # Snap survey endpoints, keep the positions of accepted edges.
    fixed=[tuple(p) for p in g.nodes]
    points=fixed+[tuple(l.coords[k]) for _,l,*_ in raw for k in [0,-1]]
    tree=cKDTree(points)
    used={}
    for i,p in enumerate(points):
        if i<len(fixed):used[i]=p
        elif i not in used:
            near=[j for j in tree.query_ball_point(p,1.7) if j in used]
            used[i]=used[min(near)] if near else p
    for i,r in enumerate(raw):
        p=list(r[1].coords)
        p[0],p[-1]=used[len(fixed)+2*i],used[len(fixed)+2*i+1]
        r[1]=LineString(p)
    for key,line,_,kind,*_ in raw:
        if line.is_ring or line.length<=.2:
            reason='상가 외곽 폐곡선, 보행축 제외' if line.is_ring and kind=='골목' else '접속점에 통합'
            if key=='side6':
                reason='B2102 가상 현관길 끝이 B2103과 겹침, 양쪽 집 여유 제외 후 접속부만 남아 보류'
            if key=='osm_664567547.0':reason='광장 경계로 사용, 외곽선 중복 보행축 제외'
            g.omit.append([key,reason])
    raw=[r for r in raw if r[1].length>.2 and not r[1].is_ring]
    # Project after endpoint snapping so both routes share one landing.
    spine=next(line for key,line,*_ in raw if key=='road45')
    exit_arm=next(r for r in raw if r[0]=='bath-exit')
    mouth=spine.interpolate(spine.project(Point(exit_arm[1].coords[-1]))).coords[0]
    exit_arm[1]=LineString([*list(exit_arm[1].coords)[:-1],mouth])
    pins[tuple(np.round(mouth,3))]=14.73
    tree=sh.STRtree([r[1] for r in raw])
    split=[{0.,r[1].length} for r in raw]
    # This branch meets LN073 on the 13.47 m landing, not at an endpoint.
    idx=next(i for i,r in enumerate(raw) if r[0]=='LN073')
    approach=raw[idx][1]
    mark=approach.project(Point(294.23,153.78))
    foot=approach.interpolate(mark).coords[0]
    split[idx].add(mark)
    pins[tuple(np.round(foot,3))]=13.47
    joins=[]
    for i,(key,line,w,kind,src,level) in enumerate(raw):
        if not level:
            for j in tree.query(line,predicate='intersects'):
                if j<=i or raw[j][-1]:continue
                for pt in get_parts(line.intersection(raw[j][1])):
                    if pt.geom_type=='Point':
                        split[i].add(line.project(pt))
                        split[j].add(raw[j][1].project(pt))
        for k in [0,-1]:
            pt=Point(line.coords[k])
            if tuple(pt.coords[0]) in fixed or level:continue
            dist=5 if src=='base.paths' else 3.3
            near=[]
            for j in tree.query(pt,predicate='dwithin',distance=dist):
                if i==j or raw[j][-1]:continue
                other=raw[j][1]
                near.append((other.distance(pt),j))
            if not near:continue
            gap,j=min(near)
            other=raw[j][1]
            pos=other.project(pt)
            split[j].add(pos)
            if gap>.05:joins.append((pt.coords[0],other.interpolate(pos).coords[0],key))
    pins.update({(307.15,224.67):22.62,(305.652,227.104):22.58,
                 (304.4,246.67):23.06,(303.267,225.636):25.34,(302.45,219.):25.25})
    for a,b,key in joins:
        if np.linalg.norm(np.subtract(a,b))<3.3:
            z=terrain(*np.array(b).reshape(2,1))[0]
            if np.isfinite(z):pins.setdefault(tuple(np.round(a,3)),pins.get(tuple(np.round(b,3)),z))
    seen={}
    roomy=type(clearance)(clearance.buildings,.48) if clearance else None
    def add(name,p,w,kind,src,level):
        if clearance and max(x for x,y in p)>380 and (level==0 or name.startswith('osm_1306592138')):
            solver=roomy if name in ('osm_403822729.0:0','gsi_rdcl_228.0') else clearance
            if name=='gsi_rdcl_228.0':p=[p[0],p[-1]]
            try:p,changed=solver.route(p)
            except ValueError as failure:
                print('conflict',name,failure)
                changed=True
            if changed:src+='/footprint detour'
            if len(p)<2:
                g.omit.append([name,'건물 윤곽을 피해 끝점 통합'])
                return
        pair=tuple(sorted([tuple(np.round(p[n],3)) for n in [0,-1]]))
        shape=LineString(p)
        if (pair in seen and (src.startswith('snap:') or shape.hausdorff_distance(seen[pair])<.65)) or pair[0]==pair[1]:
            g.omit.append([name,'동일한 두 끝점'])
            return
        seen[pair]=shape
        g.add(name,p,w,kind,src,level)
    for i,(key,line,w,kind,src,level) in enumerate(raw):
        vals=sorted(split[i])
        for k,(a,b) in enumerate(zip(vals,vals[1:])):
            if b-a<.002:continue
            add(key+(':'+str(k) if len(vals)>2 else ''),list(substring(line,a,b).coords),w,kind,src,level)
    locked.upper_lane(g,foot)
    locked.shade_fork(g)
    locked.lookout(g)
    for k,(a,b,key) in enumerate(joins):
        add('join'+str(k),[a,b],1.35,'','snap:'+key,0)
    locked.shrine_routes(g)
    field.pass_fork(g)
    field.shrine_return(g)
    locked.summit_turn(g)

if __name__=='__main__':
    import sys
    generate(Path(sys.argv[1]),'east' in sys.argv)
