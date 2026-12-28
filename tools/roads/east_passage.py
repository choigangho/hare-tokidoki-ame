"""OSM tunnel under EPB_1047 and the split above the railway."""
import numpy as np
from shapely.geometry import LineString, Polygon
from arcade_end import junction
from east_hill_run import noses
from east_switchback import relocate
from field import section as s


def passage_banks(rows):
    """Follow both 2201 lines in the slot between EPB_0422 and EPB_0433."""
    from east_elbows import follow_bend
    assert np.allclose(rows[81][3:5],[767.,523.35])
    # Blend out of the rounded northern turn. The west wall changes
    # direction at y=527.162 while the opposite side stays straight.
    for i in range(29,83):
        r=rows[i]
        east,north,west,south=r[3:7]
        t=np.clip((545.55-north)/4.8,0,1)
        t=t*t*(3-2*t)
        a=np.interp(north,[520.908,547.223],[766.533,771.197])
        b=np.interp(south,[520.404,527.162,545.975],[765.305,765.976,769.237])
        east+=t*(a-east)
        west+=t*(b-west)
        if i==82:
            # Radius into the eastbound turn is not resolved in the tiles.
            east=(east+r[3])/2
        mid=np.array([(east+west)/2,(north+south)/2])
        rows[i]=s([east,north],[west,south],r[2],r[7],center=(1-t)*np.array(r[:2])+t*mid)
    follow_bend(rows[28:45])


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

    cap(nodes,high,ring,2,high['rows'][:81]+[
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
    passage_banks(high['rows'])
    start=lower['rows'][0]
    cap(nodes,lower,ring,6,[start]+noses([start[3:5],[778.34,509.99]],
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
    # Only the last stretch before the passage has two continuous
    # banks. East of the return at x765.584 the north line bounds a
    # different lane. West of the landing the house narrows the route.
    south=LineString([(770.076,512.106),(753.149,515.371)])
    north=LineString([(765.584,517.216),(750.385,520.375)])
    rows=upper['rows']
    for i in range(24,30):
        row=rows[i]
        left,right=np.asarray(row[3:7]).reshape(2,2)
        along=(right-left)*.10
        cut=LineString([left-along,right+along])
        rows[i]=s(cut.intersection(south).coords[0],cut.intersection(north).coords[0],
                  row[2],row[7])
    g.mark_paired_margins(rows[24:30])
    rail_yards(g,nodes,by)


def rail_yards(g,nodes,by):
    """Two offset cul-de-sacs and their outlet onto the hill road."""
    south,link,out=[by[f'osm_1463675535.0:{i}'] for i in range(3)]
    first,second=[by[f'osm_146367553{i}.0'] for i in (7,6)]
    east,west=[by[f'osm_599997417.0:{i}'] for i in range(2)]
    a,b=link['nodes']
    c=out['nodes'][1]
    source='GSI 2201/2221 rail yards / DEM1 estimated mouths'
    # At the first entrance the eastern edge steps back 1.60 m.
    one=[[788.44,561.657],[788.44,562.96],[788.11,564.20],[789.65,564.20],
         [789.78,564.104],[791.247,564.121],[791.273,561.42],[788.804,561.42]]
    two=[[788.30,573.46],[788.30,574.835],[788.957,575.11],[790.845,575.10],
         [790.421,572.93],[788.538,572.93]]
    three=[[789.34,581.58],[789.57,583.48],[792.94,583.10],[792.70,581.23],
           [792.03,581.17],[789.68,581.38]]

    cap(nodes,south,one,6,south['rows'][:115]+[s([788.797,560.60],[791.28,560.60],8.30)])
    j=junction(g,nodes[a],one,source,[0,2,6])
    # Both shoulders stay near 9.1 until the final three metres.
    tail=[r for r in first['rows'] if 765.3<r[0]<787.95]
    for row in tail:
        row[2]=round(float(np.interp(row[0],[765.3,768.9,772.5,776.05,781,785,788],
                                            [9.21,9.09,9.0,8.89,8.74,8.53,8.27])),3)
    toe=s([764.58,562.73],[764.65,564.39],9.33)
    stop=first['rows'][-1]
    flight=noses([toe[3:5],stop[3:5]],[toe[5:7],stop[5:7]],toe[2],stop[2],
                 [(0,0),(1,.19),(3,.545),(5,.84)])
    for row in flight:row[8]=1
    j(first,0,tail+[toe]+flight[:-1]+[stop],first['nodes'][1])
    first.update(kind='계단',steps=5)
    j(link,2,[s([788.23,566.61],[789.795,566.61],8.19),
              s([788.35,569.12],[789.946,569.12],8.08),
              s([788.45,571.10],[790.066,571.105],7.96)],b)
    cap(nodes,link,two,4,link['rows'])
    j=junction(g,nodes[b],two,source)
    j(second,0,second['rows'][4:],second['nodes'][1])
    j(out,2,[s([789.24,577.51],[791.29,577.24],7.62),
             s([789.54,580.10],[791.79,579.95],7.47)],c)
    cap(nodes,out,three,4,out['rows'])
    cap(nodes,east,three,2,east['rows'][:102])
    junction(g,nodes[c],three,source)(west,0,west['rows'][6:],west['nodes'][1])
    for edge in (east,link,out):
        edge['source']='field: '+source
    for key in ('rounded_corners','measured_sections','survey_sections','fan_adjusted'):
        east.pop(key,None)


def cap(nodes,edge,ring,i,rows):
    x,y,z=nodes[edge['nodes'][1]]
    l,r=ring[(i+1)%len(ring)],ring[i]
    guide=s([x+.11*(l[0]-r[0]),y+.11*(l[1]-r[1])],
            [x-.11*(l[0]-r[0]),y-.11*(l[1]-r[1])],z)
    edge.update(rows=rows+[s(l,r,z),guide],shared_end=True,end_mouth=i,
                estimated=True,keep_sections=True)
