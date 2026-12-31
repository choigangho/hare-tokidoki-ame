"""North bank. Separate the street crossing from the actual hillside flight."""
import numpy as np
from crossings import sightline
from scipy.interpolate import PchipInterpolator
from field import section as s
from arcade_end import junction


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'join107' not in by:return
    def pair(n,i):
        return [by[f'osm_{n}.0:{k}'] for k in (i,i+1)]
    low,cross=pair(123166675,0)
    north,south=pair(1033108545,3)
    west,east=pair(680062761,3)
    apron,steps=pair(234829115,0)
    high=by['osm_234829115.0:2']
    path=by['osm_1463673880.0:8']
    walk=by['osm_1151227572.0:4']
    side,link=by['gsi_rdcl_227.0'],by['join107']
    source='GSI 2221 / OSM 234829115 bank / DEM1 estimated landing and treads'

    def place(n,p):
        assert g.nodes.pop(tuple(nodes[n][:2]))[0]==n
        nodes[n]=p
        g.nodes[tuple(p[:2])]=[n,p[2]]
    def end(e,ring,i,rows):
        x,y,z=nodes[e['nodes'][1]]
        a,b=np.array(ring[i+1]),np.array(ring[i])
        t=.32*(b-a)/np.linalg.norm(b-a)
        e.update(shared_end=True,end_mouth=i,keep_sections=True,
                 rows=rows+[s(a,b,z),s([x,y]-t,[x,y]+t,z)])
        if 'mouth' not in e:e['source']='field: '+source

    # The sidewalk has its own crossing, offset from the road centre.
    toe,road=cross['nodes']
    lower,upper=steps['nodes']
    place(lower,[734.96,426.18,6.55])
    place(link['nodes'][0],[724.43,431.32,10.0])
    curb=[[744.64,420.83],[746.17,419.89],[747.24,417.48],[745.30,414.15],
          [745.00,413.72],[742.08,416.50],[742.25,418.49],[744.15,420.66]]
    curb=curb[6:]+curb[:6]
    arm=junction(g,nodes[toe],curb,source)
    arm(cross,0,[],road)
    end(low,curb,4,low['rows'][:-12])
    end(path,curb,6,path['rows'][:-9])
    end(walk,curb,2,walk['rows'][:-7])
    # Put the flat crossing on a single deck. Keep both carriageways
    # clear of the risers that used to start at the road centre.
    street=[[739.03,426.96],[745.13,423.16],[744.17,421.47],[741.65,418.81],
            [741.08,417.85],[734.93,422.27],[736.54,424.16],[737.82,425.92]]
    street=street[4:]+street[:4]
    arm=junction(g,nodes[road],street,source)
    arm(south,0,south['rows'][9:],south['nodes'][1])
    # The side street flares into this mouth. Keep the shared kerb.
    sightline(south['rows'][:-1])
    # Both crossings flank the same short sidewalk. Follow the shared
    # kerb back uphill and sample the 2201 frontage at matching stations.
    opposite=by['osm_308674483.0:0']
    kerb=south['rows'][-2:1:-1]
    a,b=np.array([735.460,400.055]),np.array([745.304,414.149])
    t=np.array([(r[3:5]-a)@(b-a)/((b-a)@(b-a)) for r in kerb])
    t=np.interp(t,[t[0],t[-1]],[t[0],.93])
    path['rows']=path['rows'][:2]+[s(r[3:5],a+u*(b-a),r[2])
        for r,u in zip(kerb,t,strict=True)]+path['rows'][-2:]
    # Trace a continuous walk through the two fixed crossing nodes
    # and the middle of the frontage. Intersect the actual cuts so
    # the path remains on the sloping surface through both flares.
    from shapely.geometry import LineString
    rows=path['rows']
    anchors=np.array([rows[i][:2] for i in (0,len(rows)//2,-1)])
    guide=LineString(PchipInterpolator([0,.5,1],anchors)(np.linspace(0,1,101)))
    for r in rows[1:-1]:
        hit=guide.intersection(LineString([r[3:5],r[5:7]]))
        r[:2]=[round(hit.x,3),round(hit.y,3)]
    path['source']+=' / GSI 2201 frontage, shared kerb and end grades estimated'
    def tip(e,i,j):
        r=e['rows'][i]
        return r[j:j+2]+[r[2]]
    path['paving']=[tip(path,1,3),tip(path,2,3),tip(opposite,1,3),tip(opposite,2,3)]
    arm(apron,2,[],lower)
    end(cross,street,6,cross['rows'])
    south['paving']=[tip(south,2,3),tip(south,1,3),tip(cross,2,3),
                     tip(cross,1,3),tip(path,-2,3)]

    end(north,street,4,north['rows'][:-11])

    # DEM1 on the bank-facing edge picks up the embankment. The
    # street-side samples on either side are near 6.5 m, not 8.46.
    base=[[734.62,427.62],[735.95,426.73],[736.46,426.26],[735.32,424.66],
          [734.63,424.12],[732.94,425.03],[733.106,425.317],[734.441,427.417]]
    arm=junction(g,nodes[lower],base,source)
    tail=east['rows'][18:]
    # Center samples rise into the bank at (767,476). Use the DEM on
    # the street side where the cross-slope exceeds two metres.
    grade=PchipInterpolator([431.6,438,445,453,461,465,472.5,478,487,495.7,503.4,507.65],
                            [6.55,6.65,6.62,6.73,6.68,6.76,6.43,6.85,6.99,6.62,6.04,5.75])
    for r in tail:r[2]=round(float(grade(r[1])),3)
    arm(east,0,[s([736.146,429.521],[737.263,428.796],6.54),
                s([738.43,431.07],[739.16,429.76],6.52)]+tail,east['nodes'][1])
    end(apron,base,2,apron['rows'])
    approach=west['rows'][:106]
    for j,r in enumerate(approach[-9:]):r[2]=round(7.23-.045*j,3)
    end(west,base,4,approach+[s([730.589,418.172],[731.95,417.32],6.70),
                             s([731.41,422.354],[732.773,421.631],6.59)])

    # Use independent GSI margins up to the side alley. Retain the
    # landing and the original upper flight beyond the fork.
    top=[[727.101,433.725],[725.362,431.572],[725.21,431.69],[724.16,432.55],
         [724.67,433.74],[725.49,434.76]]
    top=top[4:]+top[:4]
    arm=junction(g,nodes[upper],top,source)
    arm(high,0,high['rows'][5:],high['nodes'][1])
    link['nodes'].reverse()
    lip=s([725.0,430.90],[723.86,431.74],10.)
    arm(link,4,[lip],link['nodes'][1])
    # 2221 continues past the RDCL endpoint. Preserve the shared
    # mouth, then trace both banks and the short return between houses.
    rows=bank_return(lip)
    place(side['nodes'][1],rows[-1][:3])
    side.update(keep_sections=True,rows=rows,steps=sum(r[7] for r in rows),
                kind='계단',source='field: GSI 2221 return between EPB_0296/0297 / DEM1, lips and access estimated')
    arm=junction(g,nodes[lower],base,source)
    left,right=np.array(base[6]),np.array(base[7])
    # Fit the quick rise at the toe, then lengthen the treads near
    # the gentler shoulder. Individual risers cannot be read from DEM1.
    rows=[]
    for i,t in enumerate([.032,.062,.092,.122,.152,.182,.212,.242,.272,.302,
                          .332,.362,.392,.422,.452,.506,.568,.64,.724,.82,.928],1):
        rise=.17*min(i,15)+.15*max(0,i-15)
        r=s(left+t*(top[3]-left),right+t*(top[2]-right),6.55+rise,1)
        r[8]=0
        rows.append(r)
    # A level sample between the last vertical face and the upper fork.
    rows.append(s(left+.97*(top[3]-left),right+.97*(top[2]-right),10.0))
    arm(steps,6,rows,upper)
    end(steps,top,2,steps['rows'])
    for e in (west,east,low,high,steps,apron):
        for tag in ('rounded_corners','measured_sections','survey_sections'):e.pop(tag,None)
        e['steps']=sum(r[7] for r in e['rows'])
        if not e['steps'] and e['kind']=='계단':e['kind']='골목'

    # The next zebra crossing links the very same three strips. The
    # old carriageway covered most of the south sidewalk for 96 m.
    lead=by['osm_1033108545.0:2']
    pavement=by['osm_1151227572.0:3']
    onward=by['osm_680062761.0:5']
    out=by['osm_1458383969.0']
    inside=by['osm_1458383970.0']
    flight=by['osm_1458383971.0']
    more=by['osm_1306592139.0:0']
    mid,outer=out['nodes']
    inner,rest=flight['nodes']
    def local(*coords):
        return [[round(790.7+.877*x+.48*y,3),round(505.17-.48*x+.877*y,3)] for x,y in coords]
    place(inner,[785.73,507.65,5.75])
    place(outer,[796.06,502.61,5.67])
    island=local((2.89,-1.75),(-3.53,-1.75),(-3.83,-1.01),(-3.83,.86),
                 (-3.55,1.57),(2.94,1.57),(3.04,.82),(3.04,-.92))
    southwalk=local((5.43,-1.57),(3.52,-1.57),(3.39,-.92),(3.39,.82),
                    (3.67,1.37),(5.54,1.37))
    # The outer frontage reaches the side street south of the crosswalk.
    southwalk[0]=[797.36,499.95]
    southwalk[5]=[798.86,502.73]
    # Share the exact curb along the straight run. The GSI outside edge
    # changes heading twice. Intersect the opposite edge at equal stations.
    outer_edge=np.array([[795.4,502.4],[789.093,485.174],[770.666,454.30],[747.243,417.483]])
    frontage=np.array([[799.871,504.432],*outer_edge[1:]])
    inner_edge=np.array([[784.303,507.465],[764.683,472.65],[739.085,431.515]])
    axis=np.array([-.51,-.86])
    def sta(p):return (p-[790.7,505.17])@axis
    def sample(points,t):
        return np.array([np.interp(t,[sta(p) for p in points],col) for col in points.T])
    # Use OSM to locate the lanes inside the full road reserve. Keep the
    # western footpath outside the carriageway along the retaining bank.
    lane=[]
    sidewalk=[]
    for t in sorted([*np.arange(4.,93.,.8),sta(inner_edge[1]),sta(outer_edge[1]),sta(outer_edge[2])]):
        a=sample(inner_edge,t)
        b=sample(outer_edge,t)
        across=(b-a)/np.linalg.norm(b-a)
        width=np.interp(t,[4,17,55,75,93],[2.15,3.44,3.40,2.90,2.15])
        kerb=b-across*width
        z=np.interp(t,[4,30,58,78,93],[5.68,5.76,6.02,6.23,6.37])
        lane.append(s(kerb,a+across*2.25,z))
        sidewalk.append(s(sample(frontage,t),kerb,z))
    arm=junction(g,nodes[mid],island,source)
    arm(north,0,lane+north['rows'][-2:],road)
    arm(inside,2,[],inner)
    arm(out,6,[],outer)

    arm=junction(g,nodes[outer],southwalk,source)
    arm(walk,0,sidewalk+walk['rows'][-2:],toe)
    walk["source"]+=" / GSI 2201 south frontage, kerb estimated"
    end(out,southwalk,2,out['rows'])

    # Landing opposite the stripe. The upper landing joins the
    # continuing stairs without taking the first tread into the crossing.
    refuge=local((-6.54,-1.1),(-6.54,.96),(-6.32,1.35),(-4.55,1.35),
                 (-4.27,.86),(-4.27,-1.01),(-4.56,-1.75),(-6.38,-1.75))
    arm=junction(g,nodes[inner],refuge,source)
    for i,r in enumerate(onward['rows'][6:22]):
        r[2]=round(5.75+(r[2]-5.75)*(i+2)/18,3)
    arm(onward,2,onward['rows'][6:],onward['nodes'][1])
    end(east,refuge,6,east['rows'][:-7])
    end(inside,refuge,4,inside['rows'])
    place(rest,[782.14,509.39,7.141])
    first=local((-6.54,-1.10),(-6.54,.96))
    last=[[781.74,508.54],[782.54,510.24]]
    treads=[]
    for i,f in enumerate([.095,.197,.296,.397,.50,.602,.703,.807,.91],1):
        p=np.array(first)+f*np.subtract(last,first)
        treads.append(s(*p,5.75+i*1.391/9,1))
    flight['steps']=9
    lip=s(*last,7.141)
    arm(flight,0,treads+[lip],rest)
    more['rows'][0]=lip
    more.update(keep_sections=True,source='field: '+source)

    # The side road joins just beyond the zebra crossing. Split the
    # short links between both crossings at their respective mouths.
    highway=by['osm_1033108545.0:1']
    forward=by['osm_1151227572.0:2']
    street_in,spur=pair(123166752,1)
    j,k=spur['nodes']
    place(j,[798.15,506.67,5.61])
    place(k,[792.39,508.63,5.675])
    main=local((2.92,2.30),(-3.62,2.30),(-4.15,6.18),(3.06,6.18),
               (3.13,5.90),(3.13,2.98))
    junction(g,nodes[k],main,source)(lead,0,[],mid)
    end(lead,island,4,lead['rows'])
    split=local((5.46,2.58),(3.97,2.58),(3.82,3.09),(3.82,6.01),
                (3.77,6.88),(5.59,6.88),(7.26,6.71),(7.86,3.65))
    split[0]=[799.28,504.47]
    split[5]=[800.66,507.84]
    arm=junction(g,nodes[j],split,source)
    arm(pavement,0,[],outer)
    end(pavement,southwalk,4,pavement['rows'])
    arm(spur,2,[],k)
    end(spur,main,4,spur['rows'])
    for i,r in enumerate(street_in['rows'][78:84]):r[2]=round(5.42+.028*i,3)
    end(street_in,split,6,street_in['rows'][:84])
    end(forward,split,4,forward['rows'][:250])
    for r in highway['rows'][:212]:
        delta=np.subtract(r[3:5],r[5:7])
        r[3:5]=np.round(r[3:5]-.78*delta/np.linalg.norm(delta),3).tolist()
    end(highway,main,2,highway['rows'][:212])
    for e in (street_in,forward):
        for tag in ('rounded_corners','measured_sections','survey_sections'):e.pop(tag,None)

    # Fill the triangular returns at the ends of the common curb, and
    # the pedestrian waiting area between the two adjacent crossings.
    def corners(poly,n,*indices):
        return [poly[i]+[nodes[n][2]] for i in indices]
    cross['paving']=[lane[-1][3:5]+[lane[-1][2]],*corners(street,road,5,6),*corners(curb,toe,1,2)]
    out['paving']=[*corners(southwalk,outer,2),*corners(island,mid,7,0),
                   lane[0][3:5]+[lane[0][2]],*corners(southwalk,outer,1)]
    spur['paving']=[*corners(southwalk,outer,4),*corners(split,j,1,2),*corners(main,k,5,0),
                    *corners(island,mid,5,6),*corners(southwalk,outer,3)]


def bank_return(lip):
    # At the entrance the channel between the two 2221 edges widens
    # slightly. Avoid carrying the displaced RDCL walking guide uphill.
    outer=np.array([[725.029,431.372],[708.612,408.865],[703.495,402.798]])
    inner=np.array([[723.181,431.230],[706.761,408.968],[701.519,403.023]])
    rows=[lip]
    for i,marks in enumerate([
        [(.028,10.07),(.054,10.13),(.11,10.22),(.18,10.32),(.27,10.30),
         (.39,10.25),(.50,10.16),(.63,10.07),(.76,10.02),(.89,9.96),(1.,10.05)],
        [(.15,10.15),(.32,10.28),(.53,10.43),(.73,10.54),(.86,10.60)]]):
        for t,h in marks:
            a,b=[p[i]+t*(p[i+1]-p[i]) for p in (outer,inner)]
            if i==0 and t<.055:
                # Short transition from the narrower bridge-side lip.
                a-=np.array([.12,.11])*(.055-t)/.027
                b+=np.array([.28,.18])*(.055-t)/.027
            row=s(a,b,h)
            if i or t>=.055:row[8]=0  # both margins on the mapped lines
            rows.append(row)
    # The last 2221 segment runs back towards the west. Keep the
    # change in direction on a landing, then rise to the closed end.
    rows.extend([s([703.495,402.798],[702.01,403.58],10.63),
                 s([702.56,401.974],[701.68,403.20],10.64),
                 s([701.90,401.393],[701.519,403.023],10.64),
                 s([701.68,401.29],[701.40,403.074],10.64),
                 s([701.45,401.292],[701.27,403.13],10.64),
                 s([701.03,401.508],[701.02,403.238],10.80,1),
                 s([700.19,401.94],[700.62,403.41],10.97,1),
                 s([699.554,402.267],[700.405,403.503],11.02)])
    rows[-1][8]=0
    return rows
