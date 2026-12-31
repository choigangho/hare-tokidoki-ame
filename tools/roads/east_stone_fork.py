"""Separate the bank stair from the road centre at OSM 403822729."""
import numpy as np
from scipy.interpolate import PchipInterpolator
from shapely.geometry import LineString
from arcade_end import junction
from field import section


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'osm_403822729.0:1' not in by:return
    stairs,apron=[by[f'osm_403822729.0:{i}'] for i in (0,1)]
    west,east=[by[f'osm_680062761.0:{i}'] for i in (2,3)]
    right,left=[by[f'osm_1033108545.0:{i}'] for i in (5,6)]
    landing,road=apron['nodes']
    source='GSI 2221 / OSM 403822729 / DEM1 estimated stone stair'
    # Roadside samples on both sides of the path are 6.7–7.1.
    # The previous centre lay on the retaining slope at 7.34.
    assert g.nodes.pop(tuple(nodes[landing][:2]))[0]==landing
    nodes[landing]=[702.44,379.43,6.84]
    g.nodes[tuple(nodes[landing][:2])]=[landing,6.84]

    def arrive(e,ring,i,tail):
        x,y,z=nodes[e['nodes'][1]]
        a,b=np.array(ring[i+1]),np.array(ring[i])
        t=.32*(b-a)/np.linalg.norm(b-a)
        e.update(rows=tail+[section(a,b,z),section([x,y]-t,[x,y]+t,z)],
                 shared_end=True,end_mouth=i,keep_sections=True)
        if 'mouth' not in e:
            e.update(estimated=True,source='field: '+source)

    # T-junction at the road and a separate four-way landing on the bank.
    street=[[703.30,376.92],[704.57,378.55],[704.94,380.21],[710.92,375.72],
            [708.15,372.18],[702.17,376.85]]
    apron['nodes'].reverse()
    junction(g,nodes[road],street,source)(apron,0,[],landing)
    apron.update(kind='골목',steps=0)
    arrive(right,street,2,right['rows'][:-7])
    arrive(left,street,4,left['rows'][:-7])
    fork=[[702.60,381.09],[704.03,379.98],[703.77,379.79],[702.33,378.09],
          [702.32,377.68],[700.87,379.03],[701.023,379.205],[702.485,380.939]]
    arrive(apron,fork,2,apron['rows'])
    # Join the local grades to the existing bank profiles beyond the
    # influence of the stair, avoiding a short artificial steep ramp.
    # Anchor the bank edge to the surveyed 2201 polyline. The OSM
    # centre wanders towards the bank immediately beyond the landing.
    def margin(start,finish,stations,width):
        d=np.subtract(finish,start)
        outward=np.array([d[1],-d[0]])/np.linalg.norm(d)
        for t in stations:
            point=start+t*d
            span=np.interp(point[1],[381,388,398.4,406,410.55,417.5],[1.80,1.63,1.33,1.44,1.30,1.48]) if width is None else width
            yield section(point,point+outward*span,0)
    old=east['rows']
    tail=list(margin([702.485,380.939],[716.241,398.386],np.linspace(.029,1,44),None))
    tail.extend(margin([716.241,398.386],[730.589,418.172],np.linspace(.02,.96,46),None))
    grade=PchipInterpolator([380.5,384,387,391,395,399,403,408,413,417.68],
                            [6.84,7.20,7.62,8.04,8.26,8.19,7.94,7.42,7.15,6.74])
    for r in tail:r[2]=round(float(grade(r[1])),3)
    tail.extend(old[-4:])
    junction(g,nodes[landing],fork,source)(east,0,tail,east['nodes'][1])
    approach=[r for r in west['rows'] if r[1]<363]
    approach.extend(margin([676.266,352.194],[701.023,379.205],np.linspace(.444,.971,42),1.95))
    grade=PchipInterpolator([363,368,372,376,379],[7.28,7.27,7.12,6.94,6.84])
    for r in approach:
        if r[1]>=363:r[2]=round(float(grade(r[1])),3)
    arrive(west,fork,4,approach)

    # GSI margins diverge and each turns at a different position. The
    # DEM plateau near (694,386) rules out extending the flight that far.
    a,b=np.array(fork[6:8])
    u=np.array([693.065,385.630])-a
    v=np.array([694.405,387.239])-b
    def cut(t,z,step=0):
        r=section(b+t*v,a+t*u,z,step)
        r[8]=0
        return r
    # The 30 m hillside is steep on both sides of a shallow shelf
    # near (685,394). The old last flight ended 3 m before the toe.
    start=next(i for i,r in enumerate(stairs['rows']) if r[:2]==[670.938,405.383])
    rows=stairs['rows'][:start+1]
    # The alley widens beyond the two house corners. Stay centred
    # as the right bank opens instead of following the far edge.
    for r in rows:
        if r[0]>662 and r[1]<413:
            r[:2]=np.round((np.array(r[3:5])+r[5:7])*.5,3).tolist()
    north_bank=LineString([rows[-1][3:5],[675.372,403.616],[694.405,387.239]])
    south_bank=LineString([rows[-1][5:7],[678.254,399.104],[686.097,391.819],[693.309,385.878]])
    # DEM1 chainage across the two banks. Use local drops to infer
    # flights, not a single rise or run across the entire staircase.
    pos,z=0,rows[-1][2]
    for end,h,count in [
            (1.15,22.61,0),(2.05,22.14,3),(4.10,20.70,9),
            (6.02,19.60,7),(8.12,18.66,6),(9.25,18.34,2),
            (12.04,16.90,9),(15.06,15.16,11),(16.92,14.38,5),
            (17.73,14.23,1),(19.16,14.16,0),(20.24,13.84,2),
            (22.12,12.88,6),(24.31,11.61,8),(26.25,10.34,8),
            (27.91,9.70,4),(29.07,9.38,2)]:
        n=count or 3
        for m in range(1,n+1):
            t=(pos+(end-pos)*m/n)/30
            p,q=[line.interpolate(t,normalized=True).coords[0] for line in (north_bank,south_bank)]
            row=section(p,q,z+(h-z)*m/n,int(count>0))
            row[8]=0
            rows.append(row)
        pos,z=end,h
    rows.extend([cut(1,9.34),cut(.84,9.37),cut(.69,9.40),cut(.49,9.40)])
    # DEM1 remains level past x697. Keep the final sixteen inferred
    # noses on the downhill side and leave the shared apron clear.
    for i,t in enumerate([.402,.372,.343,.315,.288,.262,.237,.212,
                          .188,.164,.141,.118,.095,.072,.049,.026],1):
        rows.append(cut(t,9.40-.15*min(i,8)-.17*max(0,i-8),1))
    rows.append(cut(.013,6.84))
    arrive(stairs,fork,6,rows)
    stairs['steps']=sum(r[7] for r in stairs['rows'])
    for e in (stairs,west):
        for k in ('rounded_corners','measured_sections','survey_sections','fan_adjusted'):
            e.pop(k,None)

    # The 85% walking line used to cut the EPB_0271 corner on the
    # descent. Ease the southern edge before the first drop.
    for i,p in enumerate([[642.86,420.03],[643.23,420.31],[643.77,420.60],
                          [644.25,420.58],[644.49,420.42]],178):
        r=stairs['rows'][i]
        stairs['rows'][i]=section(r[3:5],p,r[2],r[7])

    # At the other end of the same path RDCL 79 and the OSM footway
    # describe one fork. Keep the west turn and both side connections.
    def shift(n,p):
        assert g.nodes.pop(tuple(nodes[n][:2]))[0]==n
        nodes[n]=p
        g.nodes[tuple(p[:2])]=[n,p[2]]
    def chain(key,*indices):
        return [by[f'{key}.0:{i}'] for i in indices]
    for duplicate in chain('gsi_rdcl_79',0,1,2):
        g.edges.remove(duplicate)
        g.omit.append([duplicate['id'],'2221 양쪽 선 안의 같은 길을 OSM 403817511에 통합'])
    trunk,crossing,avenue=chain('osm_1033108545',7,8,9)
    near,far=chain('osm_1463673880',4,5)
    zebra,branch=chain('osm_308674457',0,1)
    incoming,short=chain('osm_680062761',0,1)
    flight,low,high,climb=chain('osm_403817511',0,1,2,3)
    turn=by['gsi_rdcl_79.0:3']
    centre,kerb=zebra['nodes']
    foot,upper=flight['nodes']
    tip,top=high['nodes']
    link=short['nodes'][0]
    source='GSI 2221 / RDCL 79 / OSM 403817511 / DEM1 estimated crossing'
    shift(foot,[585.57,264.88,4.94])
    shift(upper,[582.98,269.52,7.38])
    shift(link,[580.88,267.47,7.30])
    shift(top,[578.54,278.99,7.95])
    # One road deck from the side lane to the toe of the stairs.
    main=[[584.84,264.07],[586.54,264.98],[587.14,265.24],[591.06,259.90],
          [589.57,259.04],[586.68,257.53],[585.91,256.36],[581.80,263.06]]
    arm=junction(g,nodes[centre],main,source)
    arm(crossing,0,[section([584.70,264.40],[586.44,265.36],4.94)],foot)
    arm(zebra,4,[],kerb)
    trunk['nodes'][1]=centre
    arrive(trunk,main,2,trunk['rows'][:-6])
    # Use the north edge of the existing sidewalk as the limit of
    # the adjacent carriageway. Smooth its transition near both forks.
    kerb_line=LineString([r[3:5] for r in near['rows'][1:-8]])
    for r in avenue['rows'][2:-10]:
        l,h=np.array(r[3:5]),np.array(r[5:7])
        v=(h-l)/np.linalg.norm(h-l)
        hit=kerb_line.intersection(LineString([l,h+3*v]))
        if hit.geom_type=='Point' and not hit.is_empty:
            q=np.array(hit.coords[0])
            gap=np.linalg.norm(q-l)-np.linalg.norm(h-l)
            if gap<.65:
                r[5:7]=np.round(q-(.14+.51*max(0,gap/.65)**2)*v,3).tolist()
    arrive(avenue,main,6,avenue['rows'][:-10])
    edge=[[591.42,255.28],[588.06,254.0],[586.94,252.24],[585.48,255.30],
          [586.96,256.26],[590.08,257.86],[591.06,258.39],[592.5,255.96]]
    junction(g,nodes[kerb],edge,source)(branch,0,branch['rows'][8:],branch['nodes'][1])
    # GSI 2201 runs along the house fronts, not the OSM footway axis.
    # Share the actual carriageway vertices. Leave the two junction mouths
    # independent where the sidewalk drops to the lower crossing landing.
    boundary=LineString([(506.96,206.86),(580.65,248.36),(588.,252.85)])
    path=near['rows'][:2]
    for row in avenue['rows'][2:-2]:
        left=np.asarray(row[5:7])
        if left[0]>584.1:break
        ray=LineString([left,left+[3.,-5.3]])
        hit=boundary.intersection(ray)
        assert hit.geom_type=='Point' and not hit.is_empty
        path.append(section(left,hit.coords[0],row[2]))
    arrive(near,edge,2,path)
    near['source']+=' / GSI 2201 frontage, shared road level, ends estimated'
    arrive(zebra,edge,4,zebra['rows'])
    # The two junctions leave different openings for walk and carriageway.
    # Cap their intervening wedges using the exact incident vertices.
    near['paving']=[r[i:i+2]+[r[2]] for r,i in
                    [(avenue['rows'][1],5),(path[1],3),(path[2],3)]]
    zebra['paving']=([r[5:7]+[r[2]] for r in avenue['rows'][len(path)-1:-1]]+
                     [main[5]+[nodes[centre][2]],edge[4]+[nodes[kerb][2]],
                      edge[3]+[nodes[kerb][2]]])
    _tunnel_walk(trunk,far,by['osm_62102347.0:0'])
    arrive(far,edge,6,far['rows'])
    far['paving']=[trunk['rows'][-3][3:5]+[trunk['rows'][-3][2]],
                   main[3]+[nodes[centre][2]],main[4]+[nodes[centre][2]],
                   edge[5]+[nodes[kerb][2]],edge[6]+[nodes[kerb][2]]]
    # Ground samples stay near 4.9 across the road. Only the bank rises.
    fork=[[581.912,269.606],[583.503,270.85],[584.02,270.93],[584.629,269.265],
          [584.42,268.86],[582.85,267.92],[582.28,267.78],[581.12,269.03]]
    arm=junction(g,nodes[upper],fork,source)
    throat=[[577.90,280.05],[579.26,280.63],[579.477,278.665],[577.512,277.908],
            [576.84,277.48],[576.21,278.87]]
    # RDCL 79: the two 2221 margins are straight, but the two mouths
    # are skewed in different directions. Cut normal to the lane between
    # them. The original diagonal across the middle overstated its width.
    banks=np.array(fork[:2])
    runs=np.array(throat[3:1:-1])-banks
    forward=runs.mean(axis=0)
    forward/=np.linalg.norm(forward)
    origin=np.mean(banks+runs*.5,axis=0)
    def bank_cut(offset,z):
        t=((origin-banks)@forward+offset)/(runs@forward)
        assert np.all((0<t)&(t<1))
        left,right=banks+t[:,None]*runs
        cut=section(left,right,z)
        cut[8]=0
        return cut

    # DEM1 flattens above the first landing, then dips slightly
    # before meeting the next stair. Keep both common floor heights.
    mid=bank_cut(0,7.86)
    shift(tip,mid[:3])
    arm(low,0,[bank_cut(-3.0,7.68),bank_cut(-2,7.80),bank_cut(-1,7.83),mid],tip)
    high['rows']=[mid,bank_cut(1,7.85),bank_cut(2,7.81),bank_cut(3,7.84)]
    arrive(high,throat,2,high['rows'])
    join=junction(g,nodes[top],throat,source)
    join(climb,0,climb['rows'][1:],climb['nodes'][1])
    join(turn,4,turn['rows'][6:],turn['nodes'][1])
    # Short transverse stair, inferred from 2.4 m relief. Both mapping
    # sources may be offset, but neither indicates parallel staircases.
    lip=crossing['rows'][-1]
    flight['rows']=[lip]
    for i,t in enumerate([.05,.117,.18,.242,.302,.362,.421,.48,.54,.60,.662,.725,.79,.86,.935],1):
        a,b=np.array(lip[3:5]),np.array(lip[5:7])
        flight['rows'].append(section(a+t*(fork[5]-a),b+t*(fork[4]-b),
            4.94+.154*min(i,5)+.167*max(i-5,0),1))
    flight['rows'].append(section(a+.97*(fork[5]-a),b+.97*(fork[4]-b),7.38))
    arrive(flight,fork,4,flight['rows'])
    lip=section([580.28,268.34],[581.48,266.60],7.30)
    # The path rises from the low point beside the 2201 kink.
    # Keep the final step back from the fork and preserve a flat tread.
    run=incoming['rows'][:193]
    for i,k in enumerate((194,196,198,199,200,201,202,203),1):
        r=incoming['rows'][k]
        r[2]=round(6.002+.155*min(3,i)+.1666*max(0,i-3),3)
        r[7]=1
        run.append(r)
    incoming['rows']=run+[lip]
    short['rows']=[lip]
    arrive(short,fork,6,short['rows'])
    arm(west,2,west['rows'][8:],landing)
    # Between the two mapped 2221 edges, the old route skimmed the
    # lower edge of the flight. Cross the skew entrance on the way out.
    from crossings import sightline
    sightline(west['rows'][:34])
    for e in (climb,turn,high,flight,incoming,short,low,west,crossing):
        e.update(estimated=True,source='field: '+source,keep_sections=True,
                 steps=sum(r[7] for r in e['rows']))
        for k in ('rounded_corners','measured_sections','survey_sections'):e.pop(k,None)


def yard(g,nodes):
    """The closed 2221 return between EPB_0269 and EPB_0270 has no OSM way."""
    upper=next((e for e in g.edges if e['id']=='osm_403822729.0:0'),None)
    if upper is None:return
    rows=upper['rows']
    # The drain side of the landing cuts the GSI south edge where it
    # meets the stair. The far cap is oblique, not perpendicular.
    ring=[[646.335,433.638],[645.88,432.303],[644.10,432.87],[644.565,434.242]]
    center=[645.43,433.26,24.728]
    source='GSI 2221 closed return at (662,423) / DEM1, landing and access estimated'
    def add_node(xyz):
        n=g.node(xyz[:2],xyz[2])[0]
        assert n==len(nodes)
        nodes.append(list(xyz))
        return n
    joint=add_node(center)
    arm=junction(g,center,ring,source,[0,1,3])
    left=np.array([662.471,423.246])
    right=np.array([661.870,421.767])
    # Smooth the low dip in the last two DEM samples under the trees.
    grade=PchipInterpolator([0,.16,.39,.65,.84,1],[24.728,24.56,24.33,24.28,24.23,24.16])
    tail=[]
    for t in np.linspace(0,1,41)[1:]:
        tail.append(section((1-t)*np.array(ring[0])+t*left,
                            (1-t)*np.array(ring[1])+t*right,float(grade(t))))
    spur=dict(id='stone:yard',kind='골목',layer=0,steps=0)
    arm(spur,0,tail,add_node(tail[-1][:3]))
    lower=dict(id='osm_403822729.0:bank',kind='계단',layer=0,shared_end=True,
               end_mouth=upper['end_mouth'])
    # Keep the full width of the landing clear. Put the two drops
    # formerly inside the opening on opposite approaches instead.
    i=next(i for i,r in enumerate(rows) if r[:2]==[645.858,434.429])
    j=next(i for i,r in enumerate(rows) if r[:2]==[645.118,432.162])
    arm(lower,1,rows[j:],upper['nodes'][1])
    lower['rows'][2][7]=1
    lower['steps']=sum(r[7] for r in lower['rows'])
    upper['nodes'][1]=joint
    upper['end_mouth']=3
    upper['rows']=rows[:i+1]+[
        section([646.46,434.00],[644.77,434.51],center[2],1),
        section(ring[0],ring[3],center[2]),
        section([645.73,433.16],[645.13,433.36],center[2])]
    upper['steps']=sum(r[7] for r in upper['rows'])
    lower['source']=upper['source']+' / '+source
    g.edges.extend([spur,lower])


def _tunnel_walk(road,walk,crossing):
    # The house-side boundary follows GSI 2201. Pair its two bends with
    # the nearest kerb stations, keeping the portico and underpass mouths.
    from shapely.geometry import Point
    street=road['rows'][2:-2]
    kerb=np.array([r[3:5] for r in street])
    line=LineString(kerb)
    along=np.r_[0,np.cumsum(np.linalg.norm(np.diff(kerb,axis=0),axis=1))]
    outer=np.array([[646.726,298.498],[643.399,298.219],
                    [609.174,268.656],[591.432,255.096]])
    stations=[0.]
    for p in outer[1:3]:
        stations.append(along[np.argmin(abs(along-line.project(Point(p))))])
    axis=outer[-1]-outer[-2]
    stations.append(line.length+(outer[-1]-kerb[-1])@axis/np.linalg.norm(axis))
    face=np.column_stack([np.interp(along,stations,col) for col in outer.T])
    # The two corners of EPB_0311 sit on the survey line. Keep the
    # walking surface clear of that footprint, easing into the next block.
    face[:,1]+=np.interp(face[:,0],[633.,634.,639.5,641.],[0.,.16,.16,0.])
    walk['rows']=walk['rows'][:2]+[section(p,r[3:5],r[2]) for p,r in zip(face,street,strict=True)]
    walk['source']+=' / 2201 house fronts; EPB_0311 clearance and kerb grades estimated'
    # Preserve separate elevations of the crossing and the curb landing.
    road['paving']=[r[i:i+2]+[r[2]] for r,i in [
        (street[0],3),(road['rows'][1],3),(crossing['rows'][2],3),
        (crossing['rows'][1],3),(walk['rows'][1],5)]]
