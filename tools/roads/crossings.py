"""Level junctions traced along the four approach boundaries, in metres."""
import numpy as np
from field import section


def sightline(rows):
    """Guide between visible endpoints, retaining both mapped edges."""
    start=np.array(rows[0][:2])
    normal=(rows[-1][:2]-start)[::-1]*[1,-1]
    for row in rows[1:-1]:
        a=np.array(row[3:5])
        across=row[5:7]-a
        t=((start-a)@normal)/(across@normal)
        assert 0<t<1
        row[:2]=(a+t*across).round(4).tolist()


def crossings(g):
    by_id={e['id']:e for e in g.edges}

    def paved(name,center,ring,arms,internal):
        # All four approaches leave the same node. Their first sections
        # describe walk paths only; the common surface is triangulated once.
        x,y,z=center
        node=g.nodes[x,y][0]
        g.nodes[x,y]=[node,z]
        # Find snaps by their source so more survey lines may be added
        # without relying on the generated join numbers.
        sources={'snap:'+k.split(':')[0] for k,*_ in arms}
        for edge in g.edges:
            if edge['source'] in sources:
                if max(np.linalg.norm(np.array(row[:2])-center[:2]) for row in edge['rows'])<7:
                    internal.add(edge['id'])
        for i,(key,reverse,side,cut) in enumerate(arms):
            e=by_id[key]
            assert (not e['steps'] or key in ('LN144','LN073:0')) and not e['layer']
            if reverse:
                e['rows'].reverse()
                e['nodes'].reverse()
                for r in e['rows']:
                    r[3:7]=r[5:7]+r[3:5]
            a,b=np.array([ring[side],ring[(side+1)%len(ring)]])
            mid=(a+b)*.5
            axis=(b-a)/np.linalg.norm(b-a)
            proj=np.array([-axis[1],axis[0]])
            assert (mid-center[:2])@proj>0
            tail=next(j for j,r in enumerate(e['rows']) if (r[:2]-mid)@proj>cut)
            # Width inside the intersection is given by ring, not by the
            # two guide points used for routing to the shared center.
            rows=[section(center[:2]-axis*.25,center[:2]+axis*.25,z),
                  section(a,b,z)]
            rows.extend(e['rows'][tail:])
            if key=='w123167252-1':
                # Westbound F345 shows a continuous road. Use the northern
                # GSI line, and reflect across OSM where the south is absent.
                # Ease from the intersection width over the first 12 m.
                normal=np.array([-.34672,1.])
                normal/=np.linalg.norm(normal)
                for row in rows[2:]:
                    point=np.array(row[:2])
                    dy=15.41/43
                    half=(-40.97+dy*(point[0]-169.38)-point[1])/(normal[1]-dy*normal[0])
                    blend=max(0,1-np.linalg.norm(point-mid)/12)
                    left=point-normal*half
                    right=point+normal*half
                    left[1]+=blend*(-49.79+(left[0]-172.98)*.365-left[1])
                    row[3:7]=np.round([*left,*right],3).tolist()
                    row[8]=1
            if key=='road63:1':
                # The GSI edge grazes B2452. Ease away from that corner,
                # rather than pinching the entire entrance when trimming.
                for row in rows[2:]:
                    x0=row[3]
                    if x0>180:break
                    row[4]=round(-38.70+(x0-175.03)*.364-.32*max(0,1-abs(x0-176.51)/3.48),3)
                    row[8]=1
            e.update(nodes=[node,e['nodes'][1]],rows=rows,shared_start=True,
                     estimated=True,source='field: '+name+' / GSI 2201 / estimated tie-in',
                     mouth=side)
            if name=='F345/355':e['kind']='찻길'
            if i==0:
                e['junction']=ring
                e['open_sides']=[arm[2] for arm in arms]
        for key in sorted(internal):
            if key in ('w1463673882-0','w1463673882-1'):
                g.omit.append([key,key+' 남측 길을 road73·74 포장과 N186 교차로에 통합'])
            elif not key.startswith('join'):
                g.omit.append([key.split(':')[0],key+' 교차로 내부를 '+name+' 공통 바닥에 통합'])
        g.edges=[e for e in g.edges if e['id'] not in internal]

    # N186. The path parallel to the southern kerb is already inside
    # roads 73/74. Link the crossing directly across the avenue instead.
    inner={'road76:0','road76:1','w1463673882-0','w1463673882-1'}
    inner.update(k for k,e in by_id.items() if e['source'] in
                 ('snap:w1463673882-0','snap:w1463673882-1'))
    paved('N186',(310.77,121.76,4.214),
          [(310.725,113.672),(304.408,126.844),(305.995,126.838),(308.418,127.996),
           (310.581,129.592),(316.638,116.552),(314.85,115.52),(312.48,114.44)],
          [('road74',True,0,1.),('LN073:0',False,2,.6),
           ('road73',False,4,1.),('road76:2',False,6,1.)],inner)

    # F345/355: the SW corner has no matched GSI return. Continue the
    # southern edge from the east, estimating the width of the south street.
    paved('F345/355',(174.23,-44.48,2.622),
          [(169.38,-40.97),(175.03,-38.70),(178.21,-47.88),(172.98,-49.79)],
          [('road55:0',True,0,2.),('road63:1',False,1,2.),
           ('w123167304-0',False,2,1.5),('w123167252-1',True,3,4.)],
          {'road55:1','road63:0'})
    # N363: narrow northern passage, oblique shop entrance and a broad
    # bicycle-lot frontage. Keep the southern chamfer from the 2201 trace.
    paved('N363/375',(-10.92,21.4,2.771),
          [(-15.50,23.44),(-16.46,27.98),(-11.21,25.57),(-9.61,25.84),
           (-7.19,25.76),(-7.26,17.02),(-10.38,16.99),(-14.80,15.23),(-17.08,21.10)],
          [('road3:1',False,0,2.8),('w600003126-0',False,2,1.8),
           ('road35:0',True,4,1.),('road4',True,7,2.)],
          {'road3:0','road8','road35:1'})
    # Park row. Split the avenue between adjacent junctions so both
    # own a start section, with a common transverse seam between them.
    west=by_id['road35:0']
    split=min(range(len(west['rows'])),key=lambda i:abs(west['rows'][i][0]-1.5))
    at=west['rows'][split]
    node,_=g.node(at[:2],at[2])
    arm=dict(id='road35:park',kind=west['kind'],layer=0,source=west['source'],
             steps=0,nodes=[node,west['nodes'][1]],rows=[r[:] for r in west['rows'][split:]])
    g.edges.append(arm)
    by_id[arm['id']]=arm
    west['nodes'][1]=node
    west['rows']=west['rows'][:split+1]
    paved('N366/369',(9.18,21.24,2.717),
          [(6.32,17.051),(6.32,25.353),(13.7,25.127),(13.7,16.898),
           (11.32,16.96),(8.73,17.06)],
          [('road35:park',True,0,.8),('road36',True,2,.8),('LN010:1',True,4,.5)],set())
    # GSI 2221: the outer edge runs 6.37 m to its corner, while the
    # bicycle compound's inner return reaches the turn in only 3.83 m.
    lane=by_id['LN010:1']
    lane['source']='field: N366 h135 / N369 h225 / GSI 2221, estimated corner radii'
    tail=[r for r in lane['rows'][2:] if r[0]>15.4]
    lane['rows']=lane['rows'][:2]+[section(a,b,z) for a,b,z in [
        ((12.12,16.18),(9.28,15.54),2.742),
        ((13.35,14.98),(10.25,12.85),2.822),
        ((13.93,14.42),(10.72,11.54),2.867),
        ((14.02,14.35),(10.88,11.25),2.875),
        ((14.12,14.31),(11.08,11.12),2.879),
        ((14.28,14.30),(11.41,11.08),2.883),
        ((14.63,14.30),(12.61,11.10),2.886),
        ((15.10,14.32),(14.59,11.14),2.888)]]+tail
    lane['keep_sections']=True

    # N312: only the apron at the junction is level. The transverse
    # bands are visible before the turn, not along the westbound return.
    # Both headings share one optical centre. The 14 cuts are hypotheses.
    lane=by_id['LN144']
    lane['rows']=[
        section((184.01,73.27),(187.83,72.89),3.791),
        section((184.485,73.497),(187.74,73.18),3.851),
        section((184.896,73.746),(187.55,73.73),3.931),
        section((185.153,74.083),(187.289,74.32),4.04),
        section((185.207,74.482),(187.064,74.837),4.158),
        section((185.03,75.264),(186.699,75.712),4.339),
        section((184.789,76.269),(186.293,76.677),4.508),
        section((184.623,76.985),(186.009,77.402),4.606),
        section((184.463,77.638),(185.756,78.018),4.68),
        # N312 315/0: stripe rays + visible opening, constrained by GSI 2221.
        section((184.409,77.896),(185.613,78.282),4.845,1),
        section((184.331,78.221),(185.481,78.591),5.012,1),
        section((184.249,78.549),(185.351,78.904),5.18,1),
        section((184.162,78.879),(185.225,79.22),5.349,1),
        section((184.073,79.209),(185.103,79.54),5.52,1),
        section((183.973,79.573),(184.974,79.895),5.707,1),
        section((183.87,79.942),(184.849,80.256),5.897,1),
        section((183.772,80.286),(184.739,80.596),6.074,1),
        section((183.675,80.628),(184.634,80.936),6.25,1),
        section((183.573,80.982),(184.529,81.289),6.434,1),
        section((183.47,81.336),(184.427,81.643),6.617,1),
        section((183.363,81.704),(184.321,82.011),6.808,1),
        section((183.249,82.097),(184.206,82.404),7.014,1),
        section((183.14,82.465),(184.101,82.773),7.204,1),
        # The left turn is occluded. Keep the GSI pocket clear of B2386.
        section((183.08,82.61),(183.962,83.115),7.204),
        section((182.96,82.79),(183.8,83.49),7.204),
        section((182.8,82.938),(183.586,83.844),7.204),
        section((182.61,83.005),(183.258,84.14),7.204),
        section((182.3,82.99),(182.65,84.311),7.204),
        section((181.89,82.98),(181.964,84.343),7.204),
        section((181.3,82.95),(181.291,84.297),7.204),
        section((180.65,82.89),(180.65,83.95),7.204)]
    lip=lane['rows'][-1]
    g.nodes[tuple(lip[:2])]=[g.nodes.pop((179.8,83.61))[0],lip[2]]
    lane.update(steps=sum(r[7] for r in lane['rows']),keep_sections=True)
    paved('N312',(184.,67.2,3.791),
          [(180.92,61.28),(176.31,68.07),(184.01,73.27),(187.83,72.89),
           (188.91,73.72),(191.59,70.13),(190.46,69.35),(189.73,68.24),
           (189.27,65.29),(184.64,59.84)],
          [('R56',True,0,.8),('LN144',False,2,.2),('R47',False,4,1.),
           ('R57',False,8,1.)],{'R46'})
    lane['source']='field: N312 315/000 single panorama + GSI 2221 / DEM1; 14 candidate bands, margins, tread depths and heights estimated'

    # Ease the approaches into the shared plane instead of absorbing
    # the full level difference on the first narrow wedge.
    for key,reach in [('R47',5.),('R57',2.4)]:
        rows=by_id[key]['rows']
        lip=np.array(rows[1][:2])
        for r in rows[2:]:
            t=min(1,np.linalg.norm(np.array(r[:2])-lip)/reach)
            r[2]=round(3.791+(r[2]-3.791)*t,3)
    # Both sides have GSI observations but the sampling axes differ at
    # the pilot cuts. Fade the angular difference along each road edge.
    for num in ('47','56'):
        pair=(by_id['R'+num]['rows'][::-1],by_id['road'+num]['rows'])
        common=np.round(np.mean([r[0][3:7] for r in pair],axis=0),3)
        for rows in pair:
            base=np.array(rows[0][:2])
            change=common-rows[0][3:7]
            for r in rows:
                t=np.linalg.norm(np.array(r[:2])-base)/2.4
                if t>=1:break
                r[3:7]=np.round(r[3:7]+change*(1-t)**2,3).tolist()
                r[8]=1

    # N308 and N311: the rail frontage continues straight through
    # the junction. The midpoint of the flared mouth was off axis.
    sightline(by_id['R56']['rows'])


def shrine_decks(lane):
    # LN073 crosses two separate decks before the shrine stairs. Heights
    # are centre samples of the main walking grid (west/east offsets .65 m).
    rows=lane['rows']
    first=next(i for i,r in enumerate(rows) if r[7])
    assert 137.5<rows[first-1][1]<138 and lane['steps']==22
    from shrine_rail import crossing
    crossing(rows,first)
    # N186 and N182 look through the two barriers towards the foot
    # of the steps. The old OSM guide veered east at the first cut.
    # Intersect the sightline with each surveyed pair of banks. Keep
    # the deck levels on their original cuts, independent of the guide.
    deck=[(131.23,4.91),(133.54,4.91),(133.93,4.935),(134.31,4.995),
          (134.70,5.025),(137.45,5.025),(137.77,4.98)]
    low=next(i for i,r in enumerate(rows) if r[1]>=deck[0][0])
    for r in rows[low:first]:
        r[2]=round(float(np.interp(r[1],*zip(*deck))),3)
    sightline(rows[1:first])
    # Ease from the avenue centre towards the offset crossing. Slide
    # along the actual cross sections so both sides keep their grades.
    for r,d in zip(rows[2:6],[.048,.052,.039,.017]):
        tangent=np.subtract(r[5:7],r[3:5])
        r[:2]=np.round(r[:2]-d*tangent/np.linalg.norm(tangent),4).tolist()
    # The flared lip is oblique. Use the shorter of the perpendicular
    # runs of each pair of triangles so neither edge gets a steep wedge.
    cuts=np.asarray(rows[1:low+1])
    a,b=cuts[:-1,3:5],cuts[:-1,5:7]
    c,d=cuts[1:,5:7],cuts[1:,3:5]
    def distance(p,q,r):
        v=q-p
        normal=v[:,::-1]*[-1,1]/np.linalg.norm(v,axis=1)[:,None]
        return abs(((r-p)*normal).sum(axis=1))
    run=np.cumsum(np.minimum(distance(a,b,c),distance(c,d,a)))
    for r,t in zip(rows[2:low],run[:-1]/run[-1],strict=True):
        r[2]=round(float(rows[1][2]+t*(deck[0][1]-rows[1][2])),4)
    # shrine_rail.flights supplies absolute heights for the flight.
    assert .12<rows[first][2]-rows[first-1][2]<.18
    lane['estimated']=True
