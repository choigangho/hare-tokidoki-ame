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
