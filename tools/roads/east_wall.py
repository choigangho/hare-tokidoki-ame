"""N093–N068. The 380 m sheet boundary falls in a single curving alley."""
import numpy as np
from scipy.interpolate import PchipInterpolator
from field import section
from arcade_end import junction, reverse


def continuous(g):
    by={e['id']:e for e in g.edges}
    if 'osm_307858878.0:0' not in by:return
    west=by['LN089']
    east=by['osm_307858878.0:0']
    rest=by['osm_307858878.0:1']
    link=next(e for e in g.edges if e['nodes']==[west['nodes'][1],east['nodes'][0]])
    assert link['source']=='snap:LN089'
    g.edges.remove(link)
    # 2221 north and south traces. The two southern tile geometries
    # diverge near the roof. Retain the inset inside both outlines.
    north=np.array([[366.84,186.40],[378.82,184.69],[383.13,185.59],
                    [386.94,186.98],[390.86,188.61],[395.89,191.36],
                    [416.97,203.98],[418.69,205.10],[425.47,204.92]])
    south=np.array([[360.05,187.81],[372.55,182.41],[377.98,182.47],
                    [382.04,183.24],[386.22,184.63],[390.40,186.03],
                    [399.22,191.40],[417.85,202.76],[419.57,203.39],[428.82,202.75]])
    # Measured west walking grid, then DEM1 sampled down the alley
    # instead of on the high wall. Preserve the shallow dip by N088.
    profile=np.array([[362.65,11.828],[366.1,11.43],[368.7,11.46],[372.1,12.03],
                      [374.2,12.15],[377.8,12.42],[380,12.41],[383.9,12.13],
                      [387.3,12.22],[390,12.24],[393,12.13],[396,12.03],
                      [400,11.71],[404,11.53],[408,11.82],[412,12.04],
                      [416,12.24],[418.41,12.51],[422,12.69],[426,12.58]])
    height=PchipInterpolator(*profile.T)
    def shoulder(x,edge):
        return np.interp(x,*edge.T)
    def center(x):
        return (shoulder(x,north)+shoulder(x,south))/2
    # Approximate clear pavement, not the full mapped right-of-way.
    # The corrugated fence and vegetation pinch the south side. N088
    # looks along it and N079 looks back towards the wider west approach.
    clear=PchipInterpolator([378,380.8,384.6,386.5,388.2,390.8,393.2,396,399],
                            [2.45,1.90,1.62,1.30,1.06,1.24,1.36,1.79,2.45])
    def cross(x):
        # Intersect a common normal with each side. Average the normal
        # over the width of a footstep to avoid a kink at a map vertex.
        y=center(x)
        slope=(center(x+.50)-center(x-.50))
        def point(edge):
            u=x
            for _ in range(12):
                u=x-slope*(shoulder(u,edge)-y)
            return (u,shoulder(u,edge))
        a,b=map(np.array,(point(north),point(south)))
        span=np.linalg.norm(b-a)
        if 378<x<399 and clear(x)<span:
            inset=(b-a)*(1-clear(x)/span)
            return section(a+.32*inset,b-.68*inset,height(x))
        row=section(a,b,height(x),center=(x,y))
        if not 378<x<399:row[8]=0
        return row
    def replace_pin(e,r):
        idx=g.nodes.pop(tuple(np.round(e['rows'][-1][:2],3)))[0]
        assert idx==e['nodes'][1]
        g.nodes[tuple(r[:2])]=[idx,r[2]]
    cut=cross(380.)
    turn=cross(418.41)
    replace_pin(west,cut)
    replace_pin(east,turn)
    east['nodes'][0]=west['nodes'][1]
    head=[r for r in west['rows'] if r[0]<367.65]
    for r in head[1:]:r[2]=round(float(height(r[0])),3)
    src='field: LN089 N093/092/088/079/075/068, GSI 2221, main walk grid + DEM1 wall correction estimated'
    west.update(rows=head+[cross(x) for x in np.linspace(368,380,31)],source=src,estimated=True)
    tail=[r for r in rest['rows'] if r[0]>422]
    for r in tail:
        x=r[0]
        if x>426:break
        u=(426-x)/4
        r[1]=round(float(r[1]+u*(center(x)-r[1])),3)
        r[2]=round(float(height(x)),3)
    # The wall turns north at the lane mouth, not at the OSM vertex.
    uphill=by['osm_680062782.0']
    arm=junction(g,turn[:3],[[417.16,204.46],[418.49,204.91],[419.57,205.08],
                            [419.57,203.39],[417.85,202.76],[416.97,203.98]],
                 'F151 / GSI 2221, wall-side grade estimated from DEM1')
    climb=[r for r in uphill['rows'] if r[1]>205.6]
    for r in climb:
        y=r[1]
        if y>211:break
        u=(y-205.17)/(211-205.17)
        r[2]=round(12.51+(r[2]-12.51)*u*(2-u),3)
        r[:2]=np.round(np.mean([r[3:5],r[5:7]],axis=0)*(1-u)+np.array(r[:2])*u,3).tolist()
    # F148 west: the near edge runs obliquely across the opening.
    # A low first lip under the sign precedes the higher stone faces.
    # The wall obscures the top, retain the survey there.
    foot=[section([x,y],[u,v],z,step) for x,y,u,v,z,step in [
        (417.09,204.71,418.36,205.08,12.608,1),
        (416.94,204.98,418.18,205.36,12.749,1),
        (416.79,205.24,418.02,205.64,12.903,1),
        (416.65,205.49,417.88,205.93,13.056,1),
        (416.52,205.75,417.75,206.22,13.218,1),
        (416.35,206.11,417.62,206.56,13.249,0),
        (416.11,206.49,417.50,206.94,13.321,0),
        (415.79,206.93,417.31,207.46,13.421,0),
        (415.45,207.32,417.10,208.01,13.544,0)]]
    arm(uphill,0,foot+[r for r in climb if r[1]>207.9],uphill['nodes'][1])
    uphill.update(kind='계단',steps=5)
    uphill['source']+=' / F148 west stone lips; heights and hidden return estimated'
    provenance=rest['source']
    arm(rest,2,[cross(x) for x in np.linspace(420,421.75,5)]+tail,rest['nodes'][1])
    rest['source']+=' / '+provenance
    rail_stair(g,rest)
    arm(east,4,[reverse(cross(x)) for x in np.linspace(416.84,380,94)],west['nodes'][1])
    east['source']+=' / '+src


def stair_forks(g,nodes):
    """Separate the N072 public climb from the turning stair at N085."""
    from east_passage import cap
    from east_switchback import relocate
    from west_turn import set_rows
    from locked import constants
    by={e['id']:e for e in g.edges}
    if 'LN089' not in by:return
    west,climb,lane=[by[k] for k in ('LN043','LN090','LN089')]
    def node(row):
        i=g.node(row[:2],row[2])[0]
        assert i==len(nodes)
        nodes.append(row[:3])
        return i
    def add(key,kind):
        e=dict(id=key,kind=kind,layer=0,steps=0)
        g.edges.append(e)
        return e
    s=section
    hub=lane['nodes'][0]
    relocate(g,nodes,hub,[362.94,188.68,12.238])
    ring=[[364.43,189.78],[363.48,186.89],[361.53,187.65],
          [361.51,190.55],[362.30,189.87],[364.26,190.31]]
    arm=junction(g,nodes[hub],ring,'N072 h000/090 / GSI 2221 / east_climb foot estimated')
    # N097 to N072. Separate the wall foot from the narrow concrete
    # curb and the bicycle cover. A is along the lane, B uphill.
    from gable_forks import corner
    approach=west['rows'][:2]
    for a,n,b,u,z in [
        (60.48,3.38,60.94,1.54,13.109),(60.8,3.57,61.26,1.635,13.065),
        (61.22,3.62,61.57,1.628,13.016),(61.65,3.81,61.89,1.64,12.963),
        (62,3.966,62.19,1.653,12.918),(62.4,3.995,62.54,1.673,12.867),
        (62.8,4.048,62.88,1.71,12.824),(63.25,4.107,63.25,1.742,12.797),
        (63.75,4.137,63.75,1.752,12.765),(64.2,4.156,64.2,1.766,12.737),
        (64.6,4.183,64.6,1.766,12.712),(65,4.24,65,1.78,12.686),
        (65.4,4.315,65.4,1.792,12.66),(65.9,4.361,65.9,1.829,12.627),
        (66.35,4.393,66.35,1.83,12.597),(66.8,4.452,66.8,1.841,12.567),
        (67.3,4.513,67.3,1.813,12.535),(67.8,4.553,67.79,1.858,12.511),
        (68.3,4.611,68.56,1.887,12.484),(68.8,4.648,68.84,1.632,12.463),
        (69.2,4.631,69.2,1.455,12.445),(69.7,4.534,69.7,1.41,12.423),
        (70.25,4.404,70.25,1.453,12.399),(70.7,4.307,70.7,1.442,12.38),
        (71.4,4.205,71.4,1.438,12.35),(71.95,4.1,71.95,1.548,12.326),
        (72.55,3.991,72.55,1.535,12.301),(73.15,3.915,73.15,1.48,12.275),
        (73.65,3.861,73.65,1.44,12.252),(74.2,3.772,74.2,1.302,12.225),
        (74.85,3.684,74.61,1.118,12.199),(75.54,3.578,75.01,.934,12.201)]:
        approach.append(s(corner(a,n),corner(b,u),z))
    cap(nodes,west,ring,2,approach)
    west['source']+=' / N097-N072 masonry and curb, bike occlusion and return estimated'

    # Main's walk test records 58 lips, not a flight spanning the entire hill.
    # Sample the existing two GSI margins independently at each landing.
    stops=constants('east_climb',['LANDINGS'])['LANDINGS']
    old=np.array(climb['rows'][1:][::-1])
    dist=np.r_[0,np.cumsum(np.linalg.norm(np.diff(old[:,:2],axis=0),axis=1))]
    def rise(t,z,step):
        d=(t-1.6)/(140.6-1.6)*(dist[-1]-.48)
        r=[np.interp(d,dist,v) for v in old[:,3:7].T]
        return s(r[:2],r[2:],round(z,3),step)
    # Nine separate faces below the flat turn. The camera looks UP the
    # stairs while this edge descends. Store each toe and its own height.
    toes=[
        (364.037,190.833,362.215,190.367,12.362,.154),
        (363.869,191.090,362.169,190.650,12.516,.154),
        (363.782,191.342,362.127,190.906,12.689,.168),
        (363.694,191.585,362.080,191.160,12.868,.162),
        (363.584,191.845,362.022,191.399,13.041,.180),
        (363.525,192.071,361.966,191.636,13.236,.171),
        (363.451,192.300,361.923,191.906,13.413,.177),
        (363.378,192.533,361.883,192.195,13.601,.161),
        (363.300,192.769,361.838,192.497,13.773,.181)]
    tail=[s([x,y],[u,v],z,1) for x,y,u,v,z,h in toes]
    tail.extend([s([363.22,193.11],[361.80,192.84],13.954),
                 s([363.21,193.53],[361.77,193.30],13.962),
                 s([363.31,194.05],[361.82,193.91],13.954),
                 s([363.59,194.54],[362.09,194.38],13.93)])
    for (a,z,_),(b,h,count) in zip(stops[3:-2],stops[4:-1]):
        n=count or int(np.ceil(b-a))
        for j in range(n):
            tail.append(rise(a+(b-a)*j/n,z+(h-z)*j/n,int(count>0)))
    tail.append(rise(stops[-2][0],stops[-2][1],0))
    # The next turn is hidden. Carry the measured landing into the
    # first of the mapped steps instead of a reverse drop at its toe.
    for r,z in zip(tail[13:18],[13.921,14.036,14.166,14.303,14.44]):
        r[2]=z
    cap(nodes,climb,ring,4,climb['rows'][:2]+tail[::-1])
    climb['source']+=' / N072 nine lips, east_climb and 2221 beyond landing estimated'

    # N072 to N085. The same fence feet are visible from both ends.
    # Camera elevations disagree by only 6 cm along this approach.
    link=add('N072-bend','비탈')
    mid=node([366.39,186.52,12.198])
    arm(link,0,[s([364.59,189.58],[363.87,186.72],12.229),
                s([364.92,189.23],[364.33,186.48],12.22),
                s([365.27,188.89],[364.77,186.255],12.209),
                s([365.55,188.59],[365.16,186.04],12.202)],mid)
    yard=[[367.46,186.47],[366.77,185.29],[365.42,185.95],
          [365.84,188.16],[367.69,187.955],[367.21,186.94]]
    arm=junction(g,nodes[mid],yard,'N085 wall and fence / mouth estimated')
    cap(nodes,link,yard,2,link['rows'])
    profile=lane['source']
    # N090 onward, taper behind the shadow into the next survey.
    lower=[s([x,y],[u,v],z) for x,y,u,v,z in [
        (367.82,186.25,367.19,185.09,12.19),
        (368.39,186.07,367.69,184.803,12.186),
        (368.91,185.893,368.23,184.499,12.191),
        (369.46,185.752,368.86,184.102,12.21),
        (369.99,185.48,369.49,183.74,12.244),
        (370.49,185.133,370.08,183.47,12.266),
        (371.04,184.937,370.73,183.38,12.278),
        (371.6,184.775,371.37,183.224,12.28),
        (372.29,184.625,372.05,183.026,12.268),
        (372.95,184.582,372.79,182.9,12.252),
        (373.61,184.558,373.5,182.79,12.229),
        (374.33,184.557,374.27,182.643,12.21),
        (375.03,184.54,375.008,182.493,12.221),
        (375.69,184.66,375.55,182.443,12.268),
        (376.3,184.84,376.12,182.459,12.339)]]
    arm(lane,0,lower+[r for r in lane['rows'][36:] if r[3]>376.55],lane['nodes'][1])
    lane['source']=profile+' / N085-N093 fence and wall, shadowed ends estimated'

    # No clear evidence for extra risers at the low seam, bright stripe
    # and threshold. G10-12 are partial lines turning in front of B2590.
    branch=add('N085-turn','계단')
    run=[s([367.92,187.901],[367.409,186.872],12.312)]
    for x,y,u,v,z in [
        (368.213,187.835,367.834,186.690,12.488),
        (368.527,187.764,368.216,186.535,12.657),
        (368.862,187.686,368.572,186.422,12.858),
        (369.221,187.605,368.845,186.273,13.01),
        (369.592,187.523,369.157,186.111,13.171),
        (369.959,187.442,369.454,185.996,13.342),
        (370.331,187.356,369.752,185.922,13.517),
        (370.691,187.276,370.096,185.834,13.68),
        (371.214,187.45,372.256,186.641,13.898),
        (371.28,187.568,372.35,187.08,14.052),
        (371.35,187.67,372.437,187.486,14.224)]:
        run.append(s([x,y],[u,v],z,1))
    run.append(s([371.443,187.757],[372.48,187.708],14.224))
    arm(branch,4,run,node(run[-1]))
    branch['source']='field: N072, N085 eight fronts and three gate fragments, top inferred'
    branch['riser_m']=[0,0,0,.17,.166,.197,.152,.158,.162,.165,.157,.137,.144,.148,0]
    for e in (west,link,lane,climb,branch):
        set_rows(e,e['rows'],e['source'].removeprefix('field: '))

    # The main bake explicitly includes needle_lane between B2121 and B2123.
    # Its opening is narrower than the nominal stair. Keep the actual house
    # corners, and join the second step above the N072 lower flights.
    back=by['LN078']
    middle=add('needle','계단')
    high=add('LN090-high','계단')
    src=climb['source']
    rows=climb['rows']
    j=next(i for i,r in enumerate(rows) if r[7] and r[2]==14.944)
    fork=node([360.59,207.81,14.944])
    rim=[[361.37,207.56],[360.06,207.07],[359.43,207.51],
         [359.29,208.29],[359.80,208.40],[361.04,208.72]]
    attach=junction(g,nodes[fork],rim,'LN090 / needle_lane landing estimated')
    high.update(nodes=[climb['nodes'][0],fork],mouth=climb.pop('mouth'),shared_start=True)
    cap(nodes,high,rim,4,rows[:j-2]+[
        s([360.82,209.56],[359.62,209.32],15.279,1),
        s([360.91,209.22],[359.72,208.93],15.111,1),
        s([361.00,208.91],[359.78,208.62],14.944,1),
        s([361.02,208.83],[359.79,208.52],14.944)])
    attach(climb,0,[s([361.50,207.37],[360.13,206.85],14.944),
                    s([361.60,207.19],[360.20,206.60],14.777,1)]+rows[j+2:],hub)
    # Existing three-sided junction at the bottom still uses this approach.
    climb['source']=src
    rows=climb['rows']
    faces=[round(abs(r[2]-prev[2]),3) if r[7] else 0 for prev,r in zip(rows,rows[1:])]
    climb['riser_m']=[0]+faces
    for i,(*_,height) in enumerate(toes):
        climb['riser_m'][-3-i]=height
    start=s([351.94,205.76],[352.0,206.99],17.295)
    relocate(g,nodes,back['nodes'][0],start[:3])
    # Use the two separate five-step runs in the recorded shortcut.
    cross=[start,s([351.81,205.78],[351.85,206.99],17.295)]
    for a,b,c,d,z in [(351.62,205.76,351.64,206.98,17.467),
                      (351.29,205.74,351.28,206.98,17.639),
                      (350.96,205.72,350.91,206.98,17.811),
                      (350.63,205.69,350.55,206.98,17.983),
                      (350.31,205.64,350.19,206.98,18.155),
                      (349.94,205.60,349.78,206.97,18.327),
                      (349.55,205.55,349.36,206.92,18.499),
                      (349.14,205.49,348.92,206.85,18.671),
                      (348.72,205.41,348.47,206.77,18.843),
                      (348.29,205.34,348.02,206.68,19.015)]:
        cross.append(s([a,b],[c,d],z,1))
    cross.extend([s([347.81,205.18],[347.45,206.43],19.04),
                  s([347.36,205.04],[346.91,206.21],19.058),
                  s([346.95,204.96],[346.54,206.04],19.037),
                  s([346.49,204.91],[346.13,205.87],18.996)])
    set_rows(back,cross+back['rows'][13:],'LN078 GSI + needle_lane west / margins estimated')
    back['kind']='계단'
    midrows=[reverse(start),s([352.66,206.85],[352.69,205.67],17.295),
             s([353.02,206.68],[353.20,205.60],17.295),
             s([353.52,206.67],[353.72,205.89],17.295)]
    for k in range(14):
        t=k/14
        midrows.append(s([353.95+4.53*t,206.83+1.26*t],
                         [354.22+4.51*t,206.04+1.25*t],
                         round(17.295+(14.944-17.295)*(k+1)/14,3),1))
    midrows.extend([s([358.48,208.09],[358.73,207.29],14.944),
                    s([359.02,208.22],[359.19,207.46],14.944)])
    middle['nodes']=[back['nodes'][0],fork]
    cap(nodes,middle,rim,2,midrows)
    set_rows(middle,middle['rows'],'needle_lane 14 steps / B2121 B2123 clearance estimated')
    for e in (high,climb):set_rows(e,e['rows'],src.removeprefix('field: '))


def uphill_elbow(g,nodes):
    """F151 north. The inner margin doubles back after the building trim."""
    from east_switchback import relocate
    road=next((e for e in g.edges if e['id']=='osm_680062782.0'),None)
    if not road:return
    rows=road['rows']
    i=next(i for i,r in enumerate(rows) if abs(r[0]-409.345)<.002 and abs(r[1]-224.01)<.002)
    run=rows[i-5:i+6]
    # Intersect the two straight approaches, then ease around their corner.
    # The wall hides this turn. Hold the two tangents and DEM heights.
    a,b=np.array(run[0][3:5]),np.array(run[-1][3:5])
    u,v=a-rows[i-6][3:5],b-rows[i+6][3:5]
    t,s=np.linalg.solve(np.column_stack((u,-v)),b-a)
    assert 0<t<2 and 0<s<2
    corner=a+t*u
    for r,f in zip(run[1:-1],np.linspace(.1,.9,9),strict=True):
        r[3:5]=np.round((1-f)**2*a+2*f*(1-f)*corner+f*f*b,3).tolist()
    # The aerial only resolves the approach axes. Ease the exposed
    # tip inside their envelope without moving the straight boundaries.
    for r,p in zip(run[3:8],[(409.85,223.40),(409.58,223.76),
                             (409.26,223.94),(408.93,223.95),
                             (408.51,223.87)],strict=True):
        r[5:7]=p
    # DEM1 rises before the elbow (15.43 at its entry, 15.60 at
    # its exit). The old profile put the rise on 10 cm inner panels.
    # Tie back into the unchanged wall grade on both approaches.
    profile=[14.998,15.055,15.122,15.193,15.266,15.334,
             15.360,15.384,15.406,15.427,15.447,15.467,
             15.485,15.502,15.518]
    for r,z in zip(rows[i-10:i+5],profile,strict=True):
        r[2]=z
    # The single 2221 trace wraps back on itself above F151. Pair
    # opposite intersections only below the oblique end of the survey.
    from shapely.geometry import LineString
    banks=[LineString([(416.974,203.976),(408.041,221.438)]),
           LineString([(418.689,205.098),(415.422,211.080),(411.886,219.268)])]
    for r in rows[13:i-14]:
        a,b=np.reshape(r[3:7],(2,2))
        cut=LineString([2*a-b,2*b-a])
        points=[cut.intersection(bank) for bank in banks]
        assert all(p.geom_type=='Point' and not p.is_empty for p in points)
        r[3:7]=np.round([v for p in points for v in p.coords[0]],3).tolist()
        r[8]=0
    # Ease the unmatched ends back to the stone mouth and the hidden
    # elbow. Do not count these interpolated cuts as measured.
    for lo,hi in [(7,13),(i-15,i-5)]:
        for col in (3,5):
            side=np.array([r[col:col+2] for r in rows])
            start,end=side[lo],side[hi]
            u=start-side[lo-1]
            v=side[hi+1]-end
            length=np.linalg.norm(end-start)/3
            a=start+u*length/np.linalg.norm(u)
            b=end-v*length/np.linalg.norm(v)
            for j in range(lo+1,hi):
                t=(j-lo)/(hi-lo)
                p=(1-t)**3*start+3*t*(1-t)**2*a+3*t*t*(1-t)*b+t**3*end
                rows[j][col:col+2]=p.round(3).tolist()
    # OSM ends 18 cm inside the outer edge, including the dead end.
    # Use the midpoints of the actual cuts through the turn instead.
    for r in rows[2:]:
        r[:2]=np.round(np.mean([r[3:5],r[5:7]],axis=0),3).tolist()
    relocate(g,nodes,road['nodes'][1],rows[-1][:3])
    road['source']+=' / paired 2221 banks above F151; north bend and dead end estimated from adjoining margins'


def rail_stair(g,west):
    """F137/138: stairs on the wall, not on the flat F141 path below."""
    rows=west['rows']
    a=next(i for i,r in enumerate(rows) if abs(r[0]-455.195)<.005)
    b=next(i for i,r in enumerate(rows) if abs(r[0]-458.068)<.005)
    z=9.84
    def xy(s,t):
        return np.round([455.65-.92*s-.392*t,213.10-.392*s+.92*t],3).tolist()
    ring=[xy(0,-.03),xy(0,1.77),[456.19,215.79],rows[b][3:5],rows[b][5:7],
          rows[a][5:7],rows[a][3:5]]
    arm=junction(g,[456.54,212.38,z],ring,
                 'F137 F138 F141 / GSI 2221 wall / scale, landing and upper stairs estimated',[0,3,5])
    def add(key,kind):
        e=dict(id=key,kind=kind,layer=0,steps=0)
        g.edges.append(e)
        return e
    # F138 west. The 16 visible nosings converge from the bottom of the
    # frame to just below the gate. Heights inferred at 32 cm depth.
    rise=[.142,.277,.426,.573,.727,.88,1.039,1.2,1.357,1.514,1.681,
          1.842,2.002,2.18,2.36,2.53]
    climb=[]
    for i,h in enumerate(rise):
        # The first lip is partly obscured. Keep the rail outside the
        # parallel lower lane and fit the exposed stone edge independently.
        s=.19 if i==0 else .16+.32*i
        left=np.interp(i,[0,4,15],[-.03,-.05,-.07])
        right=np.interp(i,[0,4,15],[1.77,1.87,2.03])
        climb.append(section(xy(s,left),xy(s,right),z+h,1))
    # F133 looks back down this return through the open gate. Use the
    # middle of its threshold, not a shortened flight against a solid wall.
    level=z+rise[-1]
    climb.extend([section(xy(5.25,-.07),xy(5.25,2.03),level),
                  section(xy(6.96,-.07),xy(5.37,2.10),level),
                  section(xy(6.96,2.24),xy(5.45,2.24),level)])
    for i in range(17):
        t=2.49+.255*i
        offset=.68*((i+1)/17)**2
        climb.append(section(xy(6.96-offset,t),xy(5.45-offset,t),level+(15.27-level)*(i+1)/17,1))
    climb.append(section(xy(6.16,6.99),xy(4.65,6.99),15.27))
    steps=add('rail:stone','계단')
    arm(steps,0,climb,g.node(climb[-1][:2],15.27)[0])
    steps['steps']=len(rise)+17
    alley=add('rail:alley','골목')
    arm(alley,3,rows[b+1:],west['nodes'][1])
    # F137 east and F136 west show one continuous ramp along the bikes.
    # The DEM samples the roof and the lower tracks at opposite edges.
    # Keep the low drain by the stairs and meet the upper ramp at
    # its actual pitch. Give the bicycle side room at the narrowest cut.
    from scipy.interpolate import CubicSpline, CubicHermiteSpline
    cuts=alley['rows']
    start,end=np.array(cuts[1][:3]),np.array(cuts[-1][:3])
    across=np.subtract(cuts[1][3:5],cuts[1][5:7])
    axis=np.array([across[1],-across[0]])/np.linalg.norm(across)
    def along(p):
        return float((p[:2]-start[:2])@axis)
    length=along(end)
    gate=next(e for e in g.edges if e['id']=='osm_307858878.0:2')
    approach=np.subtract(start,cuts[0][:3])
    exit_run=np.subtract(gate['rows'][1][:3],end)
    incoming,outgoing=[v/(v[:2]@axis) for v in (approach,exit_run)]
    narrow=cuts[9]
    mid=.65*np.array(narrow[3:5])+.35*np.array(narrow[5:7])
    route=CubicSpline([0,along(mid),length],[start[:2],mid,end[:2]],
                      bc_type=((1,incoming[:2]),(1,outgoing[:2])))
    profile=CubicHermiteSpline([0,along(cuts[3]),length],[z,9.78,end[2]],
                               [0,0,outgoing[2]])
    for cut in cuts[2:-1]:
        station=along(cut)
        cut[:3]=np.round([*route(station),float(profile(station))],4).tolist()
    alley['source']+=' / F137 east and F136 west bicycle ramp, grade estimated'
    stub={}
    arm(stub,5,[],west['nodes'][0])
    west.update(shared_end=True,end_mouth=5,nodes=[west['nodes'][0],stub['nodes'][0]],
                rows=rows[:a]+[reverse(r) for r in stub['rows'][::-1]])

    # F133 west shows the approach turning along the hall. Follow the
    # bare path visible in the orthophoto, leaving the graves south of it.
    # Opposite boundaries fan out independently beyond the lintel.
    path=[climb[-1]]
    for lx,ly,rx,ry,h in [
            (446.89,217.49,448.44,218.09,15.27),
            (446.37,218.71,447.97,219.33,15.25),
            (445.89,219.88,447.42,220.47,15.23),
            (445.67,220.05,447.10,221.10,15.23),
            (445.51,220.14,446.52,221.75,15.23),
            (445.30,220.18,445.60,222.22,15.23),
            (445.02,220.16,444.52,222.45,15.23),
            (444.50,219.95,443.24,222.30,15.22),
            (443.64,219.30,442.10,222.01,15.22),
            (442.78,218.59,440.64,221.65,15.22),
            (441.28,217.55,438.82,221.00,15.23),
            (439.32,216.59,436.45,220.08,15.24),
            (436.83,215.44,434.61,219.16,15.26),
            (434.63,214.40,432.60,218.07,15.28),
            (432.57,213.50,430.64,217.01,15.30),
            (430.74,212.92,429.05,215.96,15.32),
            (429.24,212.58,427.71,215.06,15.34),
            (428.25,212.39,427.05,214.35,15.35)]:
        path.append(section([lx,ly],[rx,ry],h))
    yard=add('rail:yard','골목')
    yard.update(rows=path,estimated=True,keep_sections=True,
                nodes=[steps['nodes'][1],g.node(path[-1][:2],path[-1][2])[0]],
                source='field: F133 F134 F139 F140 / GSI 3101 + aerial + DEM1 / opening and path margins estimated')


def open_gate(houses):
    # EPB_0010 is a roofed opening. Preserve its complete plan above
    # 17.55 m, with two solid wings framing the clear walk below.
    gate=next(h for h in houses if h[0]=='EPB_0010')
    gate[3]=17.55
    a,b,c,d=np.array(gate[2])
    for side,p,q,r,s in [('west',c,b,d,a),('east',b,c,a,d)]:
        wing=np.array([p,p+.24*(q-p),r+.24*(s-r),r])
        houses.append([gate[0]+':'+side,12.55,wing.round(3).tolist(),None])

    # GSI 3101, tile 57015/26089. The large merged roof also covers
    # unrelated structures. Keep the hall facing this walk only. Its
    # back edge is estimated. F140 west shows the small block at the end.
    houses.extend([
        ['F133-hall',15.23,[[445.849,226.242],[431.484,220.081],
         [428.586,226.189],[427.603,225.81],[426.469,228.254],
         [427.45,228.755],[441.85,235.05],[443.2,232.106]],None],
        ['F140-west',13.26,[[427.938,217.099],[428.445,215.754],
         [426.478,215.243],[425.972,216.465]],None]])
