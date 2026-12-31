"""Temple yard. The centre slabs in F072/078/083 do not bound the path."""
from scipy.interpolate import PchipInterpolator
from field import section
from east_fork572 import landing
from east_switchback import relocate
from west_turn import set_rows


def fit(g,nodes,cache,houses):
    by={e['id']:e for e in g.edges}
    if 'osm_307662554.0' not in by:return
    court,north,west,flight=[by[k] for k in ('osm_307662554.0','osm_307662546.0',
                                             'osm_403822728.0:2','osm_307662550.0')]
    a,b=court['nodes']
    relocate(g,nodes,a,[445.53,290.84,22.89])
    relocate(g,nodes,b,[449.31,279.20,22.655])
    c=g.node([442.31,296.98],24.01)[0]
    assert c==len(nodes)
    nodes.append([442.31,296.98,24.01])
    hall=dict(id='F072:hall',kind='계단',layer=0,nodes=[a,c])
    g.edges.append(hall)

    def put(e,r):
        source='F072/078/083/086 yard, estimated from paving and GSI stair lip'
        if e in (north,west):source+=' / '+e['source'].removeprefix('field: ')
        e.pop('fan_adjusted',None)
        set_rows(e,r,source)
        e['keep_sections']=True

    def cut(x,y,u,v,z,step=0):
        return section([x,y],[u,v],z,step)

    # The west fence by the bell and the east hedge are not parallel.
    # Tie both corners to the full width of the existing flight.
    # Only the paired 2221 margins are measured. The risers remain estimates.
    g.mark_paired_margins(flight['rows'][2:-1])
    lip=flight['rows'][0]
    assert lip[:3]==nodes[b]
    put(court,[
        cut(450.21,289.63,443.20,286.88,22.86),
        cut(451.09,287.64,443.52,286.38,22.82),
        cut(452.24,284.88,444.24,284.81,22.77),
        cut(452.60,284.14,445.03,283.06,22.74),
        cut(452.75,283.60,445.43,282.00,22.72),
        cut(452.81,282.64,445.59,281.01,22.69),
        cut(452.69,281.56,445.79,279.73,22.67),
        lip])
    # F078 h000: the path by the hedge leaves the yard without a
    # step. DEM1 stays near 22.91 until y301 and rises around y304.
    approach=north['rows'][:-12]
    profile=PchipInterpolator([294.61,296.23,299.69,301.41,303.14,304.87,306.59,308.32,310.077],
                              [22.906,22.91,22.92,22.958,23.13,23.45,23.716,23.83,23.954])
    for row in approach:
        if 294.61<row[1]<310.077:
            row[2]=round(float(profile(row[1])),3)
    put(north,approach+[
        cut(448.02,294.61,446.25,295.13,22.907),
        cut(447.96,294.14,446.10,294.82,22.903),
        cut(447.98,293.72,445.93,294.47,22.897)])
    north['source']+=' / F078 north apron and DEM1 break of slope estimated'
    put(west,west['rows'][:75]+[
        cut(440.75,293.34,440.28,290.85,22.96),
        cut(441.28,293.30,440.69,290.51,22.93)])
    # F072: two approach risers, landing, then the recessed upper steps.
    put(hall,[
        cut(441.93,292.84,445.09,294.54,22.89),
        cut(441.84,293.16,445.04,294.86,23.04,1),
        cut(441.65,293.56,444.88,295.24,23.19,1),
        cut(441.45,294.19,444.54,295.77,23.19),
        cut(441.51,294.59,444.19,296.02,23.36,1),
        cut(441.40,294.90,444.03,296.33,23.52,1),
        cut(441.26,295.20,443.89,296.61,23.68,1),
        cut(441.11,295.49,443.74,296.90,23.85,1),
        cut(440.97,295.78,443.59,297.18,24.01,1),
        cut(440.99,296.28,443.63,297.68,24.01)])
    landing(nodes,a,[[449.86,290.48],[443.01,287.31],[442.22,288.79],
                     [441.06,290.34],[441.65,293.23],[441.96,292.70],
                     [445.19,294.41],[445.66,294.21],[448.06,293.53]],
            [(court,0),(west,3),(hall,5),(north,7)])

    # F055/056: the block wall and the house change direction at
    # different levels. Keep both 2221 corners, then the F058 opening.
    from shapely.geometry import LineString
    from east_elbows import follow_bend
    r=north['rows']
    assert r[7][3:5]==[458.67,322.83] and r[40][5:7]==[450.284,310.191]
    east=LineString([(458.434,322.481),(454.319,314.828),r[40][3:5]])
    wall=LineString([(457.313,323.574),(451.383,312.589),r[40][5:7]])
    for i in range(8,40):
        t=(i-8)/32
        l,h=[line.interpolate(t,normalized=True).coords[0] for line in (east,wall)]
        r[i]=cut(*l,*h,r[i][2])
        if i<34:  # both banks on 2221, before the open forecourt
            r[i][8]=0
    # The 2221 survey ends at a cap. F058 shows the paved path
    # continuing on past it, with no turn across the hedge.
    for i,(x,u) in enumerate([(452.33,450.14),(452.12,450.04),
                              (451.91,449.96),(451.74,449.88)],41):
        r[i]=cut(x,r[i][4],u,r[i][6],r[i][2])
    follow_bend(r[36:50])
    # Do not steer through the gate where the western edge recesses.
    follow_bend(r[62:78])
    follow_bend(west['rows'][68:78])
    north['source']+=' / F055-F058 GSI 2221 wall and house, apron estimated'

    # F058 north: the capped 2221 line misses the stairs on the left.
    # Keep the F072 end of the lane attached to its existing courtyard.
    def node(row):
        n=g.node(row[:2],row[2])[0]
        assert n==len(nodes)
        nodes.append(row[:3])
        return n

    # Both edges of the DEM agree on the upper shelf. F056 sees the
    # paved drop concentrated below the bend, not a stair. Ignore the
    # short bump at the wall and meet the lower apron horizontally.
    grade=PchipInterpolator([310.909,312.58,314.23,315.85,317.44,319.04,
                             320.63,323.43,326.79,329.85,331.79],
                            [23.998,24.0,24.064,24.34,24.79,25.171,
                             25.266,25.307,25.34,25.367,25.37])
    for row in r[2:34]:
        row[2]=round(float(grade(row[1])),3)
    # The slab foreground spans the fork.
    for row,z in zip(r[43:47],[23.947,23.895,23.840,23.789],strict=True):
        row[2]=z
    hub=node(r[38])
    lower=dict(id='F058:yard',nodes=[hub,north['nodes'][1]],kind=north['kind'],
               layer=0,shared_end=True,end_mouth=north['end_mouth'])
    north['nodes'][1]=hub
    north['rows']=r[:34]
    set_rows(lower,r[43:],north['source'].removeprefix('field: '))
    lower['keep_sections']=True

    # Fit the nine visible fronts between the stone posts. The uneven
    # edge contrast and camera height limit precision under the hedge.
    flight_rows=[
        cut(449.64,310.27,451.14,313.26,24.01),
        cut(448.94,311.38,450.68,313.55,24.019),
        cut(447.82,312.58,450.39,313.85,24.029),
        cut(447.351,313.147,450.242,314.158,24.181,1),
        cut(447.247,313.443,450.138,314.455,24.307,1),
        cut(447.143,313.739,450.034,314.751,24.440,1),
        cut(447.040,314.035,449.931,315.047,24.580,1),
        cut(446.936,314.332,449.827,315.343,24.740,1),
        cut(446.832,314.628,449.723,315.640,24.880,1),
        cut(446.729,314.924,449.620,315.936,25.034,1),
        cut(446.625,315.221,449.516,316.232,25.185,1),
        cut(446.521,315.517,449.412,316.529,25.325,1),
        cut(446.27,316.24,449.16,317.25,25.33)]
    spur=dict(id='F058:steps',nodes=[hub,node(flight_rows[-1])],kind='계단',layer=0)
    set_rows(spur,flight_rows,'F058 h000 / nine edges + DEM1, pose, heights and upper gate estimated')
    spur['keep_sections']=True
    g.edges.extend([lower,spur])
    landing(nodes,hub,[r[42][5:7],r[34][5:7],r[34][3:5],r[42][3:5]],
            [(spur,0),(lower,3),(north,1)])

    # Aerial roof and F078/083 west edge of the yard. Keep only a
    # footprint for the bell structure, excluding its projecting eaves.
    houses.append(['F078-bell-est',22.78,[[438.42,284.95],[442.58,286.78],
                                          [444.57,282.66],[440.34,280.80]],None])
    if cache is not None:
        from shapely.geometry import Point,Polygon
        from tiles import decode
        tile=cache/'experimental_bvmap_16_57015_26089.pbf'
        for _,p in decode(tile,57015,26089,b'building',('3101',)):
            if len(p)>2 and Polygon(p).contains(Point(438,303)):
                houses.append(['F072-GSI',24.01,p[:-1] if p[0]==p[-1] else p,None])
                break
