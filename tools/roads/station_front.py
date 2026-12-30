"""N365 / N369 / N370: station frontage and the return to the subway."""
from field import section


def fence(g):
    # OSM links to the indoor corridor through the present planter.
    # Remove the guessed doorstep and its automatic spurs as a unit.
    private={'side13:0','side13:1','w751921464-0'}
    pins={n for e in g.edges if e['id'] in private for n in e['nodes']}
    for e in g.edges.copy():
        if e['id'] in private or (e['source'].startswith('snap:') and pins.intersection(e['nodes'])):
            g.edges.remove(e)
    for k in ('side13','w751921464'):
        g.omit.append([k,'N369·370 화단과 울타리 연속. 역 내부 출입구 미확인으로 보류'])


def subway_turns(by):
    """Round the north return, preserving the shared top step."""
    import numpy as np

    def arc(edge,corner,end,radius,half,z0,z1):
        rows=edge['rows']
        origin=np.array(rows[0][:2])
        apex=np.array(corner)
        incoming=apex-origin
        outgoing=np.array(end)-apex
        incoming/=np.linalg.norm(incoming)
        outgoing/=np.linalg.norm(outgoing)
        sweep=np.arctan2(incoming[0]*outgoing[1]-incoming[1]*outgoing[0],incoming@outgoing)
        left=np.array([-incoming[1],incoming[0]])
        offset=radius*np.tan(abs(sweep)/2)
        center=apex-incoming*offset+left*np.sign(sweep)*radius
        cuts=[rows[0]]
        for t in np.linspace(0,1,11):
            normal=np.cos(t*sweep)*left-np.sin(t*sweep)*incoming
            p=center-np.sign(sweep)*radius*normal
            cuts.append(section(p+normal*half,p-normal*half,z0+t*(z1-z0)))
        # Return to the intact straight section beyond the last fitted cut.
        j=next(i for i,r in enumerate(rows) if i and (np.array(r[:2])-p)@outgoing>.32)
        edge['rows']=cuts+rows[j:]
        edge['source']+=' / exit curve estimated from OSM tangents'

    arc(by['station-n:0'],(46.15,4.38),(49.8,5.9),1.64,1.10,3.395,3.280)


def frontage(edges,nodes):
    by={e['id']:e for e in edges}
    if 'station-fork' not in by:return
    lane=by['LN010:0']
    turn=by['LN142']
    front=by['station-fork']
    subway=by['station-n:0']
    exit_path=by['station-n:1']
    west=by['road36']['rows']
    east=by['road37']['rows']
    for e in (lane,turn,front,subway,exit_path):
        e.update(source='field: N369/370/365 GSI 2221, parking edge and station return estimated',estimated=True)
        for key in ('rounded_corners','measured_sections','survey_sections'):e.pop(key,None)
    subway_turns(by)
    # GSI's southern edge turns north at x=37.6. The opposite edge
    # continues beyond it, alongside the car bays seen from N370.
    lane['rows']=[
        section((38.81,12.03),(38.49,14.81),2.877,center=(38.65,13.42)),
        section((38.13,11.81),(37.94,14.83),2.878),
        section((37.63,11.61),(37.54,14.85),2.878),
        section((37.28,11.56),(37.24,14.85),2.875)
    ]+[r for r in lane['rows'] if r[0]<37]
    lip=lane['rows'][0]
    turn['rows']=[
        section((41.02,14.04),(41.63,12.36),2.977),
        section((40.69,14.04),(41.17,12.18),2.961),
        section((40.31,14.12),(40.66,12.01),2.942),
        section((39.84,14.33),(40.22,11.91),2.924),
        section((39.31,14.60),(39.81,11.89),2.908),
        section((38.87,14.75),(39.32,11.94),2.889),
        section(lip[5:7],lip[3:5],lip[2],center=lip[:2])]
    for e in (lane,turn,front,by['LN010:1']):e['pedestrian_strip']=True
    # The east footpath ends on the sloping wall of B2306. Hold the
    # inside margin clear of that face up to the subway mouth.
    # The source node hugs the south wall. Put the guide on the
    # actual cut shared with the eastbound pavement.
    joint=turn['nodes'][0]
    assert front['nodes'][0]==joint
    nodes[joint]=turn['rows'][0][:3]
    front['rows']=[turn['rows'][0],
        section((41.44,14.11),(42.11,12.61),2.96),
        section((42.03,14.33),(42.75,12.93),2.938),
        section((43.4,15.03),(44.13,13.61),2.898),
        section((46.23,16.45),(46.97,15.0),2.837),
        section((48.38,17.56),(48.97,16.18),2.795),
        section((49.16,18.08),(49.84,16.72),2.773,center=(49.5,17.4))]
    # One paved area spans the parking bays, short turn and crossing.
    # Its west boundary is the surveyed return at N366. Its eastern
    # boundary abuts the final full section below the post box.
    i=next(i for i,r in enumerate(subway['rows']) if r[1]>16.45)
    cut=subway['rows'][i]
    subway['rows']=subway['rows'][:i+1]+[section((49.01,17.14),(49.99,17.66),2.773)]
    subway['shared_end']=True
    west[-1][5:7]=[44.82,16.96]
    east[-1][3:7]=west[-1][5:7]+west[-1][3:5]
    for r in west[2:-1]:
        if r[0]>39:r[5:7]=[r[0],16.96]
    # N365 h225/h270: the parking apron and carriageway share a
    # surface. Ease their internal seam around the path at (48.38,17.56).
    # The painted line is not a raised kerb.
    for r in east[:-1]:
        x=r[0]
        if x>=51.1:continue
        if x<48.6:
            t=(x-44.82)/(48.6-44.82)
            y=16.96+.95*t*t*(3-2*t)
        else:
            t=(x-48.6)/(51.841-48.6)
            y=17.91-.479*t*t*(3-2*t)
        r[3:5]=[x,round(y,3)]
    def rim(rows,k):
        return [r[k:k+2]+[r[2]] for r in rows]
    pavement=rim(by['LN010:1']['rows'][1:],3)+rim(lane['rows'][-2::-1],5)
    pavement+=rim(turn['rows'][-2::-1],3)+rim(front['rows'][1:-1],3)
    pavement+=rim([front['rows'][-2]],5)
    pavement+=rim([cut],3)+rim([cut],5)
    pavement+=rim([r for r in east[:-1] if r[0]<51.1],3)+rim(west[:0:-1],5)
    # The pavement above follows the north rim west to east. The
    # sections face east too, but the source trace ran west.
    turn['rows'].reverse()
    turn['nodes'].reverse()
    front['paving']=pavement
    front['shared_end']=True
    exit_path['on_paving']=front['id']
    rail_bend(by)
    flower_front(by['road37'])


def flower_front(road):
    """N359 to N344. Local s eastwards, t towards the storefronts."""
    import numpy as np
    from scipy.interpolate import PchipInterpolator
    from scipy.ndimage import gaussian_filter1d
    east=np.array([25.,7.])
    east/=np.linalg.norm(east)
    axes=np.array([east,[-east[1],east[0]]])
    origin=np.array([89.,26.1899])+np.array([-.38,1.04])@axes
    # The wheel line moves. Follow the asphalt below the weeds instead.
    # Behind the bicycle row west of the switch box the fence is a proxy.
    track=[
        (-14.4,-3.90),(-13.2,-4.11),(-12.05,-4.34),(-11.33,-4.27),
        (-10.93,-4.16),(-10.65,-3.81),(-10.32,-3.33),(-9.86,-2.97),
        (-9.47,-2.83),(-9.05,-2.72),(-8.88,-2.73),(-8.69,-2.95),
        (-8.43,-3.81),(-8.14,-4.18),(-7.71,-4.39),
        (-6.5,-4.53),(-3.1,-4.72),(.5,-4.76),(4.7,-4.91),
        (6.65,-5.01),(9.77,-4.94),(10.7,-4.85),(11.78,-4.93),
        (13.05,-4.85),(14.81,-4.72),(16.12,-4.65),(17.30,-4.73),
        (18.47,-4.78),(19.56,-5.02),(20.55,-4.97),(22.18,-4.8),
        (23.86,-4.89),(25.21,-4.79),(26.42,-4.61),(27.79,-4.38),
        (29.44,-4.23),(30.3,-4.08)]
    # Flush drain covers belong to the road. The paving continues
    # behind the pole to the shutter. The parking bay stops at the grate.
    shop=[
        (-11.45,3.74),(-10.53,3.68),(-9.36,3.73),(-8.18,3.57),
        (-7.50,3.33),(-6.25,3.47),(-5.16,3.53),(-4.10,3.39),
        (-3.17,3.30),(-1.88,3.21),(-.86,3.20),(.22,3.05),
        (1.03,3.07),(1.44,3.29),(2.27,3.38),(3.18,3.4),
        (5.16,3.54),(8.60,3.60),(10.78,3.57),(11.70,3.50),
        (12.64,3.52),(13.73,3.50),(15.62,3.55),(16.28,3.46),
        (16.83,3.39),(17.33,3.42),(17.57,3.53),(17.88,3.85),
        (18.30,3.97),(18.95,4.0),(20.6,4.04),(22.20,4.0),
        (23.26,3.55),(24.67,3.50),(26.48,3.60),(27.60,3.70),
        (29.54,3.88),(30.82,4.0)]
    # Add samples near the post, the parking grate and the bin recess.
    # Keep the GSI approach to the N338 bend and its joint untouched.
    rows=[]
    for prev,curr in zip(road['rows'],road['rows'][1:]):
        rows.append(prev)
        station=(np.array(prev[:2])-origin)@east
        if (-11.2<station<-7 or 15.6<station<24.4 or -.8<station<2.4):
            count=int(np.ceil(np.linalg.norm(np.subtract(curr[:2],prev[:2]))/.10))
            for j in range(1,count):
                p=np.array(prev[:7])+(j/count)*np.subtract(curr[:7],prev[:7])
                rows.append([*p.round(3).tolist(),0,1])
    rows.append(road['rows'][-1])
    road['rows']=rows
    for col,profile,start,stop in [(3,track,32.8,-19.0),(5,shop,32.7,-12.7)]:
        xy=np.array([r[col:col+2] for r in rows])
        s,prior=((xy-origin)@axes.T).T
        active=np.flatnonzero((s>stop)&(s<start))
        east_end,west_end=active[0]-1,active[-1]+1
        anchors=[(s[i],prior[i]) for i in [west_end+1,west_end]]
        anchors+=profile
        anchors.extend((s[i],prior[i]) for i in [east_end,east_end-1])
        xs,ys=np.array(anchors).T
        # Narrow return at N359. Blend the old verge into both ends.
        grid=np.arange(xs[0],xs[-1],.025)
        t=gaussian_filter1d(PchipInterpolator(xs,ys)(grid),.19/.025)
        for i in active:
            p=origin+np.array([s[i],np.interp(s[i],grid,t)])@axes
            rows[i][col:col+2]=np.round(p,3).tolist()
            rows[i][8]=1
    road.update(estimated=True,source='field: N359/357/350/347/344 asphalt, grate and curb / '
                'hidden railway side estimated / N338 GSI 2201 / DEM1 + junction profile')
    road['measured_sections']=min(road['survey_sections'],sum(not r[8] for r in rows))


def rail_bend(by):
    """N338: sweep through the road_cl split using each 2201 verge separately."""
    import numpy as np
    from scipy.interpolate import CubicHermiteSpline
    from scipy.special import ndtr
    west=by['road37']['rows']
    east=by['road49:1']['rows']
    # Work west to east. The old two normals at the cut were 5.5°
    # apart and put the shop-side lip almost on top of its neighbour.
    run=west[14:0:-1]+east[-1:-16:-1]
    s=np.arange(-14,15)
    a=np.array(run)
    for col in (0,3,5):
        c=a[:,col:col+2]
        start=c[1]-c[0]
        finish=c[-1]-c[-2]
        center=c[14] if not col else (west[0][col:col+2]+c[14])/2
        tangent=(c[-1]-c[0])/28
        xy=CubicHermiteSpline([-14,0,14],[c[0],center,c[-1]],[start,tangent,finish])(s)
        if col:
            # The rail side changes bearing 1.57m beyond the shop side.
            # Round each vertex over a short distance; retain the asymmetry
            # and the original cross sections outside this stretch.
            q=np.array([(106.91,27.26),(126.46,33.11),(135.55,36.51)] if col==3 else
                       [(110.02,36.87),(124.89,41.81),(151.30,52.26)])
            m=np.diff(q[:,1])/np.diff(q[:,0])
            d=xy[:,0]-q[1,0]
            radius=1.35
            positive=d*ndtr(d/radius)+radius*np.exp(-.5*(d/radius)**2)/np.sqrt(2*np.pi)
            xy[:,1]=q[1,1]+m[0]*d+(m[1]-m[0])*positive
        for row,p in zip(run[1:-1],xy[1:-1],strict=True):
            row[col:col+2]=np.round(p,3).tolist()
            row[8]=1
    west[0]=east[-1].copy()
    for key in ('road37','road49:1'):
        by[key]['source']+=' / N338 GSI 2201 two verge curves, rounding estimated'


def shop_row(g):
    """N311 and N318, including the west tail of OSM w958107797."""
    from arcade_end import junction,reverse
    import numpy as np
    from scipy.interpolate import CubicHermiteSpline
    by={e['id']:e for e in g.edges}
    if 'join61' not in by:return
    first,east,west,path=[by[k] for k in ('road56','road49:0','road49:1','w958107797-1')]
    g.edges.remove(by['join61'])
    g.omit.append(['join61','N318 가게 사이의 골목을 GSI 2201 포장 가장자리에 직접 접속'])
    # At N311 neither long GSI margin breaks at the artificial road56
    # seam. Rotate the cross-sections gradually, maintaining both lines.
    incoming=first['rows']
    outgoing=east['rows']
    run=incoming[-12:-1]+outgoing[:12]
    s=np.arange(-11,12)
    original=np.array(run)
    for col in (0,3,5):
        c=original[:,col:col+2]
        mid=c[11] if not col else .5*(c[11]+incoming[-1][col:col+2])
        fit=CubicHermiteSpline([-11,0,11],[c[0],mid,c[-1]],
                               [c[1]-c[0],(c[-1]-c[0])/22,c[-1]-c[-2]])
        for row,xy in zip(run[1:-1],fit(s)[1:-1],strict=True):
            row[col:col+2]=xy.round(3).tolist()
            row[8]=1
    incoming[-1]=outgoing[0].copy()
    first.update(keep_sections=True,estimated=True,source='field: N311 rail and shop margins GSI 2201 / turn estimated')

    # N318 h315. Keep the exposed gutter at the building line. The
    # junction has three exact mouths, no sliver laid over the road.
    arm=junction(g,outgoing[-1][:3],[
        [153.55,53.66],[157.13,46.67],[155.15,45.59],[153.47,44.67],
        [150.17,51.69],[151.30,52.26],[152.52,53.01]],
        'N318 GSI 2201 / main walk grid, junction elevation estimated',[0,3,5])
    arm(east,0,[reverse(r) for r in reversed(outgoing) if r[0]>155.50],east['nodes'][0])
    arm(west,3,[r for r in west['rows'] if r[0]<151.15],west['nodes'][1])
    west['source']+=' / N338 two verge curves'
    approach=[]
    for y,h in [(53.30,3.67),(54.2,3.67),(55.4,3.68),(56.70,3.69),
                (57.90,3.71),(58.65,3.73),(59.03,3.75)]:
        left=151.30-(y-52.26)*2.67/7.95
        right=152.52-(y-53.01)*2.79/7.71
        approach.append(section((left,y),(right,y),h))
    # The 100 m crop used to stop in front of B2409. Bend between
    # B2410's rear corner and the small block. No view behind the shop.
    for x,y,u,v,h in [
        (148.91,59.28,150.23,59.65,3.77),(148.76,59.48,149.96,60.14,3.81),
        (148.54,59.64,149.40,60.56,3.86),(148.25,59.65,148.74,60.75,3.92),
        (147.92,59.57,148.10,60.74,3.99),(147.43,59.41,147.53,60.58,4.06),
        (146.86,59.27,146.78,60.30,4.13),(146.22,59.25,146.07,60.28,4.20),
        (145.38,59.28,145.23,60.32,4.29),(144.59,59.30,144.46,60.36,4.38),
        (143.82,59.37,143.69,60.32,4.45),(143.18,59.42,143.10,60.28,4.50),
        (142.61,59.34,142.57,60.16,4.53)]:
        approach.append(section((x,y),(u,v),h))
    arm(path,5,approach,g.node(approach[-1][:2],approach[-1][2])[0])
    path.update(kind='골목',steps=0,source='field: N318 + GSI 2201 / w958107797 west turn and rise estimated from DEM1')

    # N311 h315. The OSM straight line crosses two houses. Enter from
    # the gutter and follow the gap behind the parking spaces instead.
    r=incoming
    z=r[15][2]
    r[14][2]=r[16][2]=z
    # The first gap spans the gutter to the fence footing. Keep the
    # opening collinear across both halves of the road and the alley.
    r[14][5:7]=[165.251,61.021]
    r[15][5:7]=[164.796,60.734]
    node=g.node(r[15][:2],z)[0]
    g.edges.append(dict(first,id='road56:rail',nodes=[first['nodes'][0],node],rows=r[:16]))
    first.update(nodes=[node,first['nodes'][1]],rows=r[15:])
    lane=[section((166.799,56.474),(167.347,56.826),z),
          section(r[16][5:7],r[14][5:7],z)]
    for y,left,right,h in [
        (61.38,164.10,165.18,3.68),(62.2,163.94,164.98,3.67),
        (63,163.71,164.69,3.68),(63.8,163.49,164.36,3.68),
        (64.6,163.33,164.02,3.70),(65.5,163.22,163.89,3.72),
        (66.4,163.12,163.78,3.67),(67.3,163.00,163.66,3.60),
        (68.2,162.86,163.56,3.60),(69.2,162.69,163.44,3.60),
        (70.3,162.50,163.29,3.60),(71.4,162.32,163.14,3.60),
        (72.5,162.14,163.06,3.60),(73.5,161.98,162.95,3.60),
        (74.4,161.84,162.84,3.60)]:
        lane.append(section((left,y),(right,y),h))
    end=g.node(lane[-1][:2],lane[-1][2])[0]
    g.edges.append(dict(id='w958107647',nodes=[node,end],rows=lane,kind='골목',steps=0,
                        layer=0,shared_start=True,keep_sections=True,estimated=True,
                        source='field: N311 parking gap / main walk grid; rear alignment estimated'))
    g.omit[:]=[item for item in g.omit if item[0]!='w958107647']


def concourse(hall):
    """N443. Cross sections run from the gate to the south doors."""
    import numpy as np
    origin=np.array([64.9495,-46.6806])
    axes=np.array([[.8878,.4602],[-.4602,.8878]])
    axes/=np.linalg.norm(axes[0])
    def xy(x,s):
        return origin+np.array([x,s])@axes
    # The hidden bend is estimated between the stair sill and gate.
    # Keep the two margins of the exit common with w751921465.
    tip=hall['rows'][0]
    rows=[tip]
    pos=(tip[:2]-origin)@axes.T
    tangent=np.subtract(tip[5:7],tip[3:5])@axes.T
    tangent=tangent[::-1]*[-1,1]/np.linalg.norm(tangent)
    normal=np.array([-tangent[1],tangent[0]])
    radius=1.39
    distance=(pos[0]+.55+(normal[0]-1)*radius)/(-tangent[0])
    center=pos+distance*tangent+radius*normal
    for t in np.linspace(0,1,14):
        angle=t*np.arctan2(-tangent[0],-tangent[1])
        direction=np.cos(angle)*normal-np.sin(angle)*tangent
        rows.append(section(xy(*(center-direction*(radius-1.2))),
                            xy(*(center-direction*(radius+1.2))),tip[2]))
    # Station, west and east offsets. The abrupt recess behind the kiosk
    # is a floor corner. The walking path continues down the central aisle.
    cuts=[
        (10.61,-1.81,0.745),(10.1,-1.9,0.81),(9.46,-1.96,0.84),
        (9.21,-2.2,1.11),(8.9,-3.07,1.44),(8.46,-3.92,1.55),
        (8.04,-4.24,1.615),(7.34,-4.33,1.65),(6.42,-4.42,1.671),
        (6.14,-4.39,1.702),(6.0,-4.35,1.75),(5.91,-4.33,1.81),
        (5.84,-4.31,1.9),(5.73,-4.28,3.87),(5.64,-4.24,5.76),
        (5.47,-4.22,5.89),(5.33,-4.21,5.91),(4.3,-4.19,5.91),
        (3.32,-4.25,5.8),(2.91,-4.27,5.56),(2.11,-4.32,5.5),
        (1.14,-4.24,5.46),(0.54,-4.14,5.53),(0.085,-4.08,5.55),
        (-0.37,-4.05,5.56),(-0.86,-4.09,5.64),(-0.95,-4.15,5.67),
        (-1.24,-4.64,5.82),(-1.82,-4.66,5.9),(-3.07,-4.72,5.94),
        (-4.69,-4.765,5.97),(-6.2,-4.71,5.97),(-6.51,-4.65,5.91),
        (-6.67,-4.32,5.53),(-6.89,-4.16,5.365),(-7.2,-4.16,5.33),
        # The bases of the two pillars extend beyond the nominal facade.
        # F417 looks at the same floor seam from the plaza.
        (-7.61,-4.15,5.34),(-7.97,-4.19,5.43)]
    # Keep the old N443 to F417 datum from the gate onward. Spread
    # the approach climb over the last 1.42 m instead of a 27% lip.
    datum=11.21796738
    for s,west,east in cuts:
        h=3.473+(datum-s)/(datum-cuts[-1][0])*(3.812-3.473)
        if s>9.46:
            h=tip[2]+(center[1]-s)/(center[1]-9.46)*(3.504-tip[2])
        t=np.clip((10.61-s)/(10.61-1.10),0,1)
        axis=-.55+1.135*t*t*(3-2*t)
        rows.append(section(xy(east,s),xy(west,s),h,center=xy(axis,s)))
    hall.update(rows=rows,source='field: N443 floor and gate, F417 sill / N456 pillars, hidden turn estimated')


def south_square(edges,nodes):
    """N456 and N459 are at grade. N442/446/452 look down from the terrace."""
    import numpy as np
    by={e['id']:e for e in edges}
    if 'park:exit' not in by:return
    from station_lane import north_shopfront
    north_shopfront(by)
    hall,walk=by['station-s'],by['park:exit']
    source='field: N443/456/459 station forecourt, GSI 2201 + DEM1, threshold and grades estimated'
    # Stop the interior floor at the facade, before the survey limit.
    import south432
    south432.register(by,nodes)
    concourse(hall)
    lip=hall['rows'][-1]
    nodes[hall['nodes'][1]]=lip[:3]
    gate=walk['rows'][0]
    # The old DEM hump is at the kerb, not a step across the plaza.
    walk.update(on_paving='station:plaza',source=source)
    ring=[lip[5:7]+[lip[2]],lip[3:5]+[lip[2]],
          [95.86,-38.77,3.25],[96.94,-45.137,gate[2]],
          gate[5:7]+[gate[2]],gate[3:5]+[gate[2]],
          [98.94,-47.16,2.92],[98.53,-52.28,3.0],
          [97.54,-56.09,3.05],[90,-56.09,3.35],[78,-56.09,3.71],
          [71.96,-56.09,3.89]]
    hub=[88,-50.49,3.43]
    def level(x,y):
        for a,b in zip(ring,ring[1:]+ring[:1]):
            t=np.array([hub,a,b])
            weights=np.linalg.solve(np.c_[t[:,:2],np.ones(3)].T,[x,y,1])
            if min(weights)>=-1e-6:return round(weights@t[:,2],3)
        raise ValueError((x,y))
    for r in walk['rows'][1:]:r[2]=level(*r[:2])
    nodes[walk['nodes'][1]]=walk['rows'][-1][:3]
    # Start normal to the south doors. Rotating the narrow guide right
    # at the opening folds its first quad back into the concourse.
    turns=[(69.46,-54.11),(69.98,-54.75),(70.68,-55.16),
           (71.48,-55.33),(72.32,-55.33),(73.5,-55.19),(75.37,-54.82),
           (77,-54.32),(81,-53.06),(88,-50.49),(94,-47.93)]
    route=np.array([lip[:3]]+[[x,y,level(x,y)] for x,y in turns]+[gate[:3]])
    v=np.gradient(route[:,:2],axis=0)
    n=v[:,::-1]*[-1,1]*.42/np.linalg.norm(v,axis=1)[:,None]
    normal=np.subtract(lip[3:5],lip[5:7])
    n[1]=normal*.42/np.linalg.norm(normal)
    rows=[section(p[:2]+a,p[:2]-a,p[2]) for p,a in zip(route,n)]
    rows[0]=lip
    rows[-1]=section(gate[5:7],gate[3:5],gate[2],center=gate[:2])
    edges.append(dict(id='station:plaza',kind='골목',layer=0,steps=0,estimated=True,
                      source=source,nodes=[hall['nodes'][1],walk['nodes'][0]],rows=rows,
                      on_paving='station:plaza',paving=ring,paving_center=hub,
                      paving_sides=[1,2,5,6,7,8,9,10,11]))


def bus_corner(edges):
    """N460/462. The road axis dips south of the clip but the shop
    sidewalk and the north end of the crossing remain inside it."""
    import numpy as np
    by={e['id']:e for e in edges}
    if 'w123167252-1' not in by:return
    west,east=by['w123167252-0'],by['w123167252-1']
    a,b=west['rows'][-1],east['rows'][-1]
    # Reuse every cut along road52's rounded kerb. The narrow corner
    # at B2414 is an estimate, not an extension through the storefront.
    lip=[r[3:5]+[r[2]] for r in by['road52:0']['rows'] if 125.7<r[3]<=126.38 and -56.38<=r[4]<=-54.55]
    assert len(lip)==4
    ring=lip[::-1]+[[126.61,-54.29,2.87],[127.47,-54.21,2.86],
                   [128.32,-54.30,2.85],[129.55,-54.52,2.83],
                   [130.53,-54.52,2.82],[131.4,-54.38,2.80],
                   [134.05,-53.65,2.76],b[5:7]+[b[2]],b[3:5]+[b[2]],
                   [138.02,-56.,2.73],[134.05,-56.,2.76],[130.53,-56.,2.82]]
    route=np.array([a[:3],[120.5,-55.80,2.875],[124.,-55.53,2.875],
                    [126.4,-55.25,2.874],[128.32,-55.20,2.85],
                    [130.53,-55.24,2.82],[132.,-55.18,2.795],
                    [134.05,-55.,2.76],[136.,-55.03,2.744],
                    [137.46,-55.36,2.73],b[:3]])
    v=np.gradient(route[:,:2],axis=0)
    n=v[:,::-1]*[-1,1]*.37/np.linalg.norm(v,axis=1)[:,None]
    rows=[section(p[:2]+q,p[:2]-q,p[2]) for p,q in zip(route,n)]
    east['flush_end']=True
    edges.append(dict(id='station:crosswalk',nodes=[west['nodes'][1],east['nodes'][1]],
                      kind='골목',layer=0,estimated=True,steps=0,rows=rows,
                      source='field: N460/462 and GSI 2201, sidewalk extent and slope estimated',
                      on_paving='station:crosswalk',paving=ring,paving_sides=[*range(3,11),12,13,14,15]))
