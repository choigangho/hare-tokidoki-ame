"""OSM tunnel under EPB_1047 and the split above the railway."""
from shapely.geometry import LineString, Polygon
from arcade_end import junction
from east_hill_run import noses
from east_switchback import relocate
from field import section as s


def fit(g,nodes,houses):
    by={e['id']:e for e in g.edges}
    if 'osm_1306592138.0' not in by:return
    tunnel=by['osm_1306592138.0']
    approach=by['osm_403822731.0:0']
    lower,upper=[by[f'osm_1306592139.0:{i}'] for i in (0,1)]
    high=by['osm_308828080.0:3']
    low=by['osm_1463675535.0:0']
    east,west=tunnel['nodes']
    fork=upper['nodes'][0]
    relocate(g,nodes,west,[750.87,519.76,15.16])
    relocate(g,nodes,east,[756.51,518.20,14.18])
    # Preserve the footprint upstairs and split only the ground floor.
    house=next(h for h in houses if h[0]=='EPB_1047')
    house[3]=17.70
    opening=LineString([nodes[n][:2] for n in (west,east)]).buffer(1.09,cap_style='square')
    wings=Polygon(house[2]).difference(opening)
    for p in wings.geoms:
        side='north' if p.centroid.y>519 else 'south'
        houses.append([house[0]+':'+side,12.70,
                       [[round(x,3),round(y,3)] for x,y in list(p.exterior.coords)[:-1]],None])
    a=s([756.257,517.285],[756.763,519.115],14.18)
    b=s([750.617,518.845],[751.123,520.675],15.16)
    tunnel['rows']=[a]+noses([a[3:5],b[3:5]],[a[5:7],b[5:7]],14.18,15.16,
                             [(0,0),(1,.32),(3,.59),(5,.78),(6,.88)])+[b]
    approach['rows']=[b,s([749.35,518.70],[749.59,521.10],15.31)]+approach['rows'][9:]

    # Keep the high garden walk distinct from the low lane beside the tracks.
    ring=[[771.36,512.06],[771.42,515.30],[771.54,515.61],[772.60,517.27],
          [774.39,516.80],[775.64,516.39],[775.229,514.614],[774.019,512.392],[773.777,511.899]]
    z=nodes[fork][2]
    source='GSI 2201/2221 / OSM 1306592138 tunnel / DEM1 estimated flights and clearance'
    arm=junction(g,nodes[fork],ring,source,[0,2,4,6])
    arm(upper,0,noses([ring[0],[768.26,512.46],[765.45,513.00],[763.82,513.47]],
                      [ring[1],[769.03,516.53],[766.06,517.22],[763.97,517.55]],z,13.90,
                      [(0,0),(5,.195),(15,.536),(22,.771),(26,.949)])+[
        s([761.72,514.11],[762.33,518.08],13.97),
        s([759.45,515.39],[759.99,518.46],14.05),
        s([757.44,516.84],[757.99,518.98],14.14),a],east)
    arm(low,4,[s([774.65,517.30],[775.88,516.95],9.84),
               s([775.44,518.82],[776.17,518.797],9.97),
               s([776.46,520.76],[777.22,520.91],9.97)]+low['rows'][26:],low['nodes'][1])

    def incoming(edge,i,rows):
        l,r=ring[i+1],ring[i]
        x,y,_=nodes[fork]
        guide=s([x+.11*(l[0]-r[0]),y+.11*(l[1]-r[1])],
                [x-.11*(l[0]-r[0]),y-.11*(l[1]-r[1])],z)
        edge.update(rows=rows+[s(l,r,z),guide],shared_end=True,end_mouth=i)

    incoming(high,2,high['rows'][:81]+[
        s([767.00,523.35],[765.60,523.51],10.78),
        s([766.84,521.95],[765.42,521.62],10.80),
        s([766.85,521.45],[765.395,520.94],10.81),
        s([766.96,521.10],[765.48,520.55],10.81),
        s([767.07,520.92],[765.81,520.18],10.81),
        s([767.24,520.75],[766.94,519.59],10.81),
        s([768.94,519.66],[768.37,518.88],10.77),
        s([770.252,518.982],[769.147,518.48],10.72)]+noses(
            [[770.252,518.982],ring[3]],[[769.147,518.48],ring[2]],10.72,z,
            [(0,0),(1,.16),(4,.58),(7,.92)]))
    start=lower['rows'][0]
    incoming(lower,6,[start]+noses([start[3:5],[778.34,509.99]],
                                  [start[5:7],[779.16,511.82]],start[2],8.08,
                                  [(0,0),(2,.26),(6,.855)])+[
        s([776.70,510.89],[777.78,512.75],8.08)]+noses(
            [[776.70,510.89],ring[7]],[[777.78,512.75],ring[6]],8.08,z,
            [(0,0),(2,.25),(6,.61),(10,.942)]))
    high['kind']='계단'
    for e in (approach,tunnel,upper,lower,high,low):
        # A DEM-interpolated stair nose is not a measured pair of edges.
        for row in e['rows']:
            if row[7]:row[8]=1
        for k in ('rounded_corners','measured_sections','survey_sections','fan_adjusted'):
            e.pop(k,None)
        e.update(steps=sum(r[7] for r in e['rows']),estimated=True,keep_sections=True,
                 source='field: '+source)
