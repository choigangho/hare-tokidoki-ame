"""Railway avenue at the two surveys' boundary. Units in map metres."""
from arcade_end import junction,reverse
from field import section


def avenue(g):
    by={e['id']:e for e in g.edges}
    if 'osm_1033108545.0:11' not in by:
        return

    def node(row):
        return g.node(row[:2],row[2])[0]

    def extra(key):
        e=dict(id=key,kind='찻길',steps=0,layer=0)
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
    first=junction(g,[361.83,145.48,4.678],
        [[359.76,136.62],[353.86,149.62],[363.91,154.28],[369.98,141.23],
         [365.60,139.20],[363.142,137.881]],
        'N166 / GSI 2201+2221 / kerb transition estimated')
    west=cut('road73',0,350)
    first(extra('road73:rail'),0,[section((355.78,134.72),(349.76,147.72),4.616),west],node(west))
    mid=section((365.1,154.83),(371.16,141.78),4.697)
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
