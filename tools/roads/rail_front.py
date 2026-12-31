"""Railway avenue at the two surveys' boundary. Units in map metres."""
from arcade_end import junction,reverse
from field import section


def avenue(g):
    by={e['id']:e for e in g.edges}
    if 'osm_1033108545.0:11' not in by:
        return

    def node(row):
        return g.node(row[:2],row[2])[0]

    def extra(key,kind='찻길'):
        e=dict(id=key,kind=kind,steps=0,layer=0)
        g.edges.append(e)
        return e

    def cut(key,axis,limit):
        e=by[key]
        e['rows']=[r for r in e['rows'] if r[axis]<limit]
        end=e['rows'][-1]
        e['nodes'][1]=node(end)
        return reverse(end)

    # Separate measurements of the rail fence and the house line (GSI
    # 2201). The two arcade feeders have very different surveyed mouths.
    # Keep the complete N140 opening on one junction plane. Move the
    # internal split along both surveyed kerbs, not the avenue itself.
    first=junction(g,[361.83,145.48,4.678],
        [[359.76,136.62],[353.86,149.62],[365.81,155.16],[371.87,142.11],
         [365.60,139.20],[363.142,137.881]],
        'N166 / GSI 2201+2221 / kerb transition estimated')
    west=cut('road73',0,350)
    first(extra('road73:rail'),0,[section((355.78,134.72),(349.76,147.72),4.616),west],node(west))
    mid=section((366.76,155.595),(372.83,142.554),4.708)
    first(by['road88'],2,[mid],node(mid))
    alley=cut('road89:2',1,135.4)
    first(by['road89:0'],4,[section((366.25,137.31),(363.94,136.25),4.673),alley],node(alley))

    second=junction(g,[374.47,151.5,4.723],
        [[373.75,142.98],[367.68,156.02],[374.10,158.99],[380.177,145.875],
         [378.115,144.907],[377.377,144.654]],
        'N153 / GSI 2201+2221 / narrow access estimated')
    second(extra('road88:east'),0,[reverse(mid)],node(mid))
    border=section((377.,160.34),(383.05,147.224),4.731,center=(380.,154.034))
    second(by['road90'],2,[border],node(border))
    narrow=cut('road91:1',1,141.8)
    second(by['road91:2'],4,[narrow],node(narrow))

    third=junction(g,[399.91,163.35,4.817],
        [[399.15,154.78],[393.05,167.77],[400.62,171.27],[406.65,158.355],
         [403.72,156.99],[402.169,156.199]],
        'N146 / GSI 2201+2221 / height between crossings estimated')
    main=by['osm_1033108545.0:11']
    third(main,0,[reverse(border)],node(border))
    lane=by['osm_1463673881.0']
    third(lane,4,[section((404.02,155.90),(402.60,155.18),4.76)]+[r for r in lane['rows'] if r[1]<154.4],lane['nodes'][1])
    # F177: the steel ramp starts on the north footway. The OSM
    # endpoint was a dead end reachable only by crossing from the far side.
    joint=section((415.1,177.96),(421.14,165.05),4.95)
    third(extra('rail:front'),2,[section((407,174.21),(412.96,161.27),4.9),joint],node(joint))
    ramp=junction(g,[429.12,176.62,5.04],
        [[429.77,169.035],[423.733,181.95],[427.756,186.533],[428.762,184.579],
         [429.63,184.8],[435.57,172.01]],
        'F173,F177 / GSI 2201 / transition to bridge estimated')
    ramp(extra('rail:approach'),0,[reverse(joint)],node(joint))
    steel=by['osm_307662536.0']
    # Hold the ramp beside, not on top of, the north kerb. Rejoin
    # the surveyed deck at the upper landing without moving the stairs.
    ramp(steel,2,[section((437.02,190.70),(437.96,188.73),6.29),
                  section((450.21,196.74),(451.13,194.75),8.18),
                  section((462.34,202.31),(463.26,200.32),9.91),
                  steel['rows'][-1]],steel['nodes'][1])
    mid=section((447.21,192.74),(452.87,180.35),5.14)
    ramp(extra('rail:carriageway'),4,[section((439,189.04),(444.81,176.25),5.09),mid],node(mid))

    # F159: broad side street under the footbridge. The stair landing
    # on the east side still has a separate OSM pavement approach.
    side=junction(g,[471.95,197.94,5.239],
        [[471.75,188.42],[465.76,201.31],[476.60,206.16],[481.32,196.50],
         [482.0,195.27],[482.94,193.60],[479.25,191.475],[473.968,189.458]],
        'F158,F159 / GSI 2201 / east kerb and grade estimated')
    side(extra('rail:cross'),0,[section((463.92,185.28),(458.14,197.82),5.21),
                               reverse(mid)],node(mid))
    road=by['osm_1033108545.0:10']
    side(road,2,[reverse(r) for r in reversed(road['rows']) if r[0]>484],road['nodes'][0])
    walk=by['osm_1463673880.0:2']
    side(walk,4,[r for r in walk['rows'] if r[0]>485],walk['nodes'][1])
    feeder=by['osm_465927338.0:0']
    side(feeder,6,[section((480.61,188.72),(475.37,186.65),5.094),
                   section((482.01,185.9),(476.81,183.72),4.95)]+[
                   reverse(r) for r in reversed(feeder['rows']) if r[1]<181],feeder['nodes'][0])
    for key in ('road89:1','join62','w1463673880-0:0','w1463673880-0:1',
                'osm_1463673880.0:0','osm_1463673880.0:1','osm_465927338.0:1'):
        g.omit.append([key,'철길 큰길 공통 보행면에 통합'])
        g.edges.remove(by[key])

    # Keep the surveyed footway as a walking trace, not a second mesh.
    from survey import base
    path=next(p for p in base['paths'] if p['id']=='w1463673880')
    main['footway']=[[*point,z] for point,z in zip(path['pts'][:4],
                     (4.678,4.79,4.817,5.239),strict=True)]

    landing(g,by,extra,node)
    crossing(g,by,extra,node)


def landing(g,by,extra,node):
    """F145 / F156. The stairs leave a narrow through walk on the house side."""
    import numpy as np
    origin=np.array([498.60,204.63])
    t=origin-[487.38,198.02]
    t/=np.linalg.norm(t)
    n=np.array([-t[1],t[0]])

    def xy(s,d):
        return np.round(origin+t*s+n*d,3).tolist()

    def meet(key,row):
        e=by[key]
        e.update(rows=e['rows'][:2]+[row],nodes=[e['nodes'][0],node(row)])

    # The first three mouths look west along road, pavement and steps.
    # The fourth carries both level strips onward to the next crossing.
    foot=junction(g,xy(1.17,2.26)+[5.225],
        [xy(-.24,1.39),xy(-.24,12.07),xy(2.06,12.06),xy(2.06,-2.16),
         xy(-.24,-2.08),xy(-.24,-.49)],
        'F145,F156 / GSI 2201 + OSM 307662540 / landing height and stair count estimated',[0,2,4,5])
    mid=section(xy(-10,12.25),xy(-10,1.39),5.231)
    meet('osm_1033108545.0:10',mid)
    foot(extra('rail:deck'),0,[reverse(mid)],node(mid))
    walkway=section(xy(-10,-.49),xy(-10,-1.85),5.231)
    meet('osm_1463673880.0:2',walkway)
    # Turn at the landing rather than cutting across the rising steps.
    by['osm_1463673880.0:2']['rows'].insert(2,section(xy(-14.1,-.49),xy(-14.1,-1.66),5.235))
    foot(by['osm_1463673880.0:3'],4,[reverse(walkway)],node(walkway))
    east=section(xy(3.25,12.04),xy(3.25,-2.19),5.227)
    foot(by['osm_680062762.0'],2,[east],node(east))
    by['osm_680062762.0']['kind']='찻길'

    # A straight steel flight. F156 shows the turn *after* the final
    # riser. Mitre the two deck ends so the corner has a full walking floor.
    lift=by['osm_307662540.0']
    deck=by['osm_307662547.0']
    rows=[]
    for i in range(1,40):
        s=-.24-10.91*i/39
        rows.append(section(xy(s,-.49),xy(s,1.39),5.225+6.275*i/39,1))
    corner=section(xy(-14.02,-.49),xy(-12.02,1.39),11.5)
    stop=node(corner)
    foot(lift,5,rows+[corner],stop)
    deck['rows']=[r for r in deck['rows'] if r[1]>200.5]+[reverse(corner)]
    deck['nodes'][1]=stop
    deck['keep_sections']=True
    deck['source']='field: F156 / shared steel landing, estimated turn'

    # Street continues across the alley opposite the railway fence.
    fork=junction(g,[502.48,213.25,5.229],
        [xy(4.37,-2.20),xy(4.37,12.03),xy(11.45,11.98),xy(11.45,1.06),
         xy(11.45,.92),xy(11.45,-2.28),[506.962,206.855],[504.53,205.39]],
        'F145 / GSI 2201+2221 / estimated kerb and approach grade')
    fork(by['osm_123166858.0:1'],0,[reverse(east)],node(east))
    for i,key,x in [(2,'osm_1033108545.0:9',511),(4,'osm_1463673880.0:4',513),
                    (6,'osm_123166858.0:0',199)]:
        e=by[key]
        if i==4:
            tail=[r for r in e['rows'] if r[0]>x]
            end=e['nodes'][1]
        else:
            tail=[reverse(r) for r in reversed(e['rows']) if (r[0]>x if i==2 else r[1]<x)]
            end=e['nodes'][0]
        fork(e,i,tail,end)
    g.edges.remove(by['join87'])
    g.omit.append(['join87','F145 육교 계단과 보도의 공통 바닥에 포함'])


def crossing(g,by,extra,node):
    """F142/F135: level over the rails, split grade only on the north bank."""
    import numpy as np

    # West arm, north crossing, east arm. No retaining skirts under a deck.
    west=junction(g,[473.65,206.63,11.5],
        [[472.42,204.87],[471.47,206.83],[471.97,207.07],[474.63,208.18],
         [475.04,208.35],[475.82,206.50]],
        'F142,F135 / OSM overpass path / level deck height estimated')
    spur=section((476.20,208.84),(476.98,206.99),11.5)
    west(by['osm_307662531.0'],4,[spur],node(spur))
    ramp=by['osm_307662536.0']
    ramp['rows'].pop()
    r=ramp['rows'][-1]
    ramp['nodes'][1]=node(r)
    approach=extra('deck:ramp','비탈')
    approach['layer']=1
    west(approach,0,[reverse(r)],node(r))

    bridge=by['osm_680062757.0']
    end=section((469.67,212.98),(472.30,214.08),11.43)
    west(bridge,2,[section((470.98,209.64),(473.64,210.74),11.47),end],node(end))
    bridge.update(kind='육교',steps=0)

    east=junction(g,[478.67,208.76,11.5],
        [[477.51,207.22],[476.74,209.07],[479.33,210.44],[480.32,208.72],
         [480.11,208.45],[478.65,207.26]],
        'F142,F154 / steel bridge turn and stair landing estimated')
    link=extra('deck:turn','육교')
    link['layer']=1
    east(link,0,[reverse(spur)],node(spur))
    deck=by['osm_307662547.0']
    east(deck,4,[r for r in deck['rows'] if r[1]<206.90],deck['nodes'][1])
    steps=by['osm_307662549.0']
    base=reverse(steps['rows'][0])
    flight=[]
    # Climb from the railway crossing, leaving level pavement at the foot.
    for i in range(1,30):
        f=i/30
        a=np.array([479.33,210.44])*(1-f)+np.array(base[3:5])*f
        b=np.array([480.32,208.72])*(1-f)+np.array(base[5:7])*f
        flight.append(section(a,b,11.5-4.7*i/29,1))
    east(steps,2,flight+[base],node(base))

    # F135 shows a T above the railway, not a 3 cm link to a second node.
    gate=junction(g,[469.10,216.26,11.37],
        [[468.14,214.23],[466.97,216.46],[466.91,216.60],[470.51,218.19],
         [471.59,215.75],[469.00,214.56]],
        'F135,F132,F131 / GSI 2201+2221 / split ramp, count and heights estimated')
    lane=by['osm_307858878.0:1']
    lane['rows']=[r for r in lane['rows'] if r[0]<464.4]
    for row in lane['rows']:
        if row[0]>455:
            row[2]=round(float(np.interp(row[0],[455,458.54,461.2,463.4,467.55],
                                        [9.95,9.76,9.92,10.59,11.37])),3)
    row=lane['rows'][-1]
    lane['nodes'][1]=node(row)
    lane['source']='field: F135 / west drain low point DEM1, rising approach estimated'
    gate(by['osm_307858878.0:2'],0,[reverse(row)],node(row))
    gate(by['osm_307662527.0'],4,[reverse(end)],node(end))
    # F135 bright tread edges, x=217..245 in the 640px north view.
    # Approximate perspective correction from near/far pitch ratio.
    # These identify the runs, not absolute riser heights.
    climb=by['osm_307662542.0']
    north=[section((465.07,220.80),(468.64,222.29),11.44),
           section((464.69,221.68),(468.37,223.18),11.48)]
    noses=[403,394,386,378,371,364,358,351,346,341,335,331,326,322,317,313]
    # GSI 2221 west cuts. Ease across the wall recess at the shoulder
    # rather than reproducing the 49 cm transverse cap across a tread.
    west=[(464.439,222.128),(464.179,222.613),(463.933,223.072),(463.670,223.563),
          (463.425,224.020),(463.164,224.505),(462.929,224.945),(462.636,225.491),
          (462.415,225.904),(462.230,226.350),(462.085,226.958),(461.995,227.383),
          (461.85,227.93),(461.699,228.379),(461.393,228.930),(461.167,229.404)]
    # The lower east map edge passes the rail outside the steps in
    # F132 and F135. Use the wall line only above the change of bearing.
    east_wall=[(467.442,226.674),(467.236,227.236),(467.085,227.661),
               (466.927,228.108),(466.726,228.674),(466.585,229.071),
               (466.401,229.591),(466.247,230.027),(466.044,230.599),(465.873,231.080)]
    for i,(y,a) in enumerate(zip(noses,west,strict=True),1):
        fraction=(412-y)/(412-313)
        s=fraction/(1.56-.56*fraction)
        b=east_wall[i-7] if i>=7 else np.array([468.37,223.18])+s*np.array([-2.17,8.15])
        north.append(section(a,b,11.48+2.48*i/16,1))
    g.mark_paired_margins(north[2:])
    # Project the divider independently of the two banks. F132 north
    # (~140/480 px) and F135 (~150/480 px) both show a straight rail.
    ratios=[]
    for row in north[1:]:
        left,right=np.array(row[3:7]).reshape(2,2)
        normal=np.array([1.,.415])
        t=(469.23-normal@(left-[0.,217.82]))/(normal@(right-left))
        ratios.append(round(float(t),5))
    seam=section((461.32,230.13),(465.69,231.69),13.97)
    gate(climb,2,north+[seam],node(seam))
    climb.update(steps=16,paved_strip=dict(side='left',fractions=ratios,first=4,last=19))

    # F130 and F126: preserve a shared level area before the narrow gate.
    court=junction(g,[463.97,233.62,13.993],
        [[465.53,232.11],[461.15,230.56],[459.69,234.55],[465.06,236.51],
         [466.22,235.64],[466.98,233.98]],
        'F130,F126 / GSI 2201 / gate forecourt and side lane width estimated')
    court(extra('deck:court','골목'),0,[reverse(seam)],node(seam))
    entry=by['osm_679824251.0']
    beyond=by['osm_679824250.0']
    court(entry,2,[section((461.12,236.37),(463.95,237.41),14.16),
                   beyond['rows'][0]],entry['nodes'][1])
    branch=by['osm_308680085.0']
    court(branch,4,[r for r in branch['rows'] if r[0]>468],branch['nodes'][1])
    branch['source']+=' / farther grade from DEM1, unconfirmed'


def bus_stop(g):
    """N451. Both turn guides lie inside the paved bus intersection."""
    by={e['id']:e for e in g.edges}
    if 'w123167252-0' not in by:return
    main,exit_lane=by['road52:0'],by['road52:1']
    branch=by['w123167252-0']
    guide=next(e for e in g.edges if e['nodes']==[branch['nodes'][0],main['nodes'][1]])
    assert guide['source']=='snap:w123167252-0'
    g.edges.remove(guide)
    cut=main['rows'][-1]
    # Continue the surveyed curbs across the final 1.9 m instead of
    # reverting to the default width at an artificial sheet boundary.
    for r in exit_lane['rows']:
        r[3:7]=[round(cut[j]+r[(j-3)%2]-cut[(j-3)%2],3) for j in range(3,7)]
    src='field: N451/N460 road52 paved crossing / south extent estimated'
    exit_lane.update(source=src,keep_sections=True,estimated=True)
    goal=branch['rows'][-1]
    goal[2]=cut[2]
    g.nodes[tuple(goal[:2])]=[branch['nodes'][1],goal[2]]
    start=reverse(guide['rows'][-1])
    branch.update(source=src,kind='찻길',rows=[start,goal],shared_start=True,
                  nodes=[main['nodes'][1],branch['nodes'][1]],keep_sections=True,estimated=True)


def gate_walk(g,nodes):
    """F046/126. Keep one passage on the EPB_0862 axis up to the stair apron."""
    from east_switchback import relocate
    by={e['id']:e for e in g.edges}
    if 'osm_679824250.0' not in by:return
    entry,gate,flight=[by[k] for k in ('osm_679824251.0','osm_679824250.0','osm_307662526.0')]

    def cut(x,y,z,half_x,half_y):
        return section((x-half_x,y-half_y),(x+half_x,y+half_y),z)

    # The roof spans about 5 m. F046 looks back past the west jamb;
    # the opposite jamb is outside the frame. Allow for both door leaves.
    rows=[cut(462.05,236.90,14.24,1.72,.55),
          cut(461.62,238.22,14.31,1.71,.55),
          cut(461.14,239.72,14.32,1.73,.55),
          cut(460.94,240.35,14.32,1.85,.59),
          cut(460.74,240.96,14.323,2.14,.67),
          cut(460.51,241.69,14.326,2.342,.715)]
    for n,r in zip(gate['nodes'],(rows[0],rows[-1])):
        relocate(g,nodes,n,r[:3])
    entry['rows'][2:]=[cut(462.27,236.14,14.11,2.01,.69),rows[0]]
    gate.update(rows=rows,keep_sections=True,estimated=True,
                source='field: F046/126 + EPB_0862 axis / DEM1, opening estimated')
    # In F046 west, the open door and the raised planter enclose a
    # short recess. Its floor ends at the flower bed, not at the wall.
    gate['paving']=[rows[1][3:5]+[rows[1][2]],[458.53,238.56,14.32],
                    [457.68,240.30,14.34],[458.06,240.66,14.33]]+[
                    r[3:5]+[r[2]] for r in rows[5:1:-1]]
    gate['paving_sides']=[0,1,2,3]
    gate['source']+=' / F046 west door and planter, depth estimated'
    entry['source']+=' / F046 gate approach estimated'
    flight['rows'][:3]=[rows[-1],cut(460.06,242.94,14.37,2.75,.84),
                        cut(459.57,244.27,14.52,3.16,.965)]
    flight['source']+=' / F046 apron estimated'
