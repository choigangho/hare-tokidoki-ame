"""N223 ascent, N198 parking edge and north mouth of the footbridge."""
import numpy as np
from arcade_end import junction
from east_passage import cap
from field import section as s


def spread_rise(rows, start, stop, limit):
    """Hold both ends. Limit the rise by the run on each face of the bend."""
    part=rows[start:stop+1]
    cuts=np.asarray(part)
    a,b=cuts[:-1,3:5],cuts[:-1,5:7]
    c,d=cuts[1:,5:7],cuts[1:,3:5]
    # Same diagonal as roads.gd. Perpendicular distances, not lengths
    # along the banks: a diagonal bank can hide a near-vertical face.
    def altitude(edge,offset):
        area=edge[:,0]*offset[:,1]-edge[:,1]*offset[:,0]
        return area/np.linalg.norm(edge,axis=1)
    run=np.minimum(altitude(b-a,c-b),altitude(c-d,d-a))
    assert np.all(run>0)
    # Retain the original variation where possible. Share excess rise
    # with neighbouring panels in proportion to the available run.
    dz=np.diff(cuts[:,2])
    assert np.all(dz>0)
    # Use whole millimetres so rounding cannot create a steep short face.
    rise=round(1000*(cuts[-1,2]-cuts[0,2]))
    capacity=np.floor(1000*limit*run).astype(int)
    assert capacity.sum()>=rise
    kept=np.minimum(np.rint(1000*dz).astype(int),capacity)
    room=capacity-kept
    spare=rise-kept.sum()
    extra=np.rint(np.cumsum(room)*spare/max(1,room.sum()))
    z=cuts[0,2]+(np.cumsum(kept)+extra)/1000
    for r,h in zip(part[1:-1],z[:-1],strict=True):
        r[2]=round(float(h),3)


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'road68' not in by:return
    lane,hill,deck=[by[k] for k in ('road48','road68','bridge')]
    # GSI ends at the rail guard and parking fence. Infer only the
    # missing inside return from the downstream bridge cross section.
    ring=[[244.15,113.1],[250.16,115.99],[251.56,112.2],[249.60,110.73],
          [248.74,110.08],[244.30,110.65]]
    join=junction(g,nodes[hill['nodes'][0]],ring,'N198 N223 / GSI 2201 / bridge return estimated')
    for k in ('rounded_corners','measured_sections','survey_sections'):
        hill.pop(k,None)
    join(hill,0,[s([243.83,113.56],[249.65,116.68],9.646),
                 s([243.51,114.03],[249.12,117.39],9.733),
                 s([243.24,114.42],[248.62,118.07],9.829)]+hill['rows'][21:],hill['nodes'][1])
    join(deck,2,deck['rows'][6:],deck['nodes'][1])
    deck['source']+=' / GSI 2223+2713, N198 N232 N239 / rail inset estimated'
    cap(nodes,lane,ring,4,lane['rows'][:89]+[
        s([243.41,109.98],[245.81,107.84],9.131),
        s([243.83,110.30],[246.73,108.55],9.283),
        s([244.10,110.50],[247.77,109.34],9.435)])
    # N223: distribute the rise before the inside parking edge tapers.
    # DEM1 at the southwest lip is 9.38 m, rising to 9.61 by the
    # bridge. Keep the bridge level and let the parking turn climb.
    lane['rows'][-2][2]=9.38
    for r,z in zip(lane['rows'][89:92],[9.13,9.25,9.33],strict=True):
        r[2]=z
    hill.pop('junction')
    hill.update(paving=[[*pt,9.57 if i<4 else 9.38] for i,pt in enumerate(ring)],
                paving_center=nodes[hill['nodes'][0]],paving_sides=[1,3,5])
    hill['source']+=' / N223 parking lip DEM1, grade estimated'
    spread_rise(lane['rows'],86,92,.20)
    lane['source']+=' / N223 N198 parking turn'

    # N189: cut the west incline back to the corner of the garage.
    # The upper edge under the stair and the tile entrance stay put.
    west,plaza=by['road43'],by['road67']
    ring=[[235.4,124.23],[235.96,129.08],[236.10,129.48],[242.025,128.988],
          [242.828,126.273],[236.942,121.84]]
    join=junction(g,nodes[west['nodes'][0]],ring,'N189 garage / GSI 2201 / plaza levels estimated')
    for k in ('rounded_corners','measured_sections','survey_sections'):
        west.pop(k,None)
    join(west,0,[s([235.005,124.52],[235.48,129.14],11.01),
                 s([234.68,124.94],[235.04,129.19],11.097),
                 s([234.36,125.36],[234.65,129.23],11.184)]+west['rows'][17:],west['nodes'][1])
    join(plaza,2,[s([237.133,129.72],[242.18,129.31],11.028),
                  s([238.17,129.96],[242.45,129.57],11.131),
                  s([239.20,130.20],[242.58,129.84],11.221),
                  s([239.20,130.90],[242.56,130.52],11.26)]+plaza['rows'][-1:],plaza['nodes'][1])
    plaza['side_heights']=[[r[2],r[2]] for r in plaza['rows']]
    cap(nodes,hill,ring,4,hill['rows'][:32])
    hill['source']+=' / N189 plaza'

    # Beyond the garage the 1.07 m branch meets the slope obliquely.
    up,spur=by['road41'],by['road42']
    ring=[[220.02,133.905],[222.59,135.35],[223.168,134.82],[220.95,132.53],
          [220.77,132.75],[220.14,133.61]]
    join=junction(g,nodes[up['nodes'][0]],ring,'N180 stone wall / GSI 2201 / landing inferred')
    join(up,0,up['rows'][5:],up['nodes'][1])
    cap(nodes,west,ring,2,west['rows'][:54])
    # N189 garage, N180 stone wall and N143 inside corner. All three
    # are continuous inclines. Leave the shared level mouths unchanged.
    spread_rise(west['rows'],1,10,.30)
    spread_rise(up['rows'],1,9,.39)
    spread_rise(up['rows'],44,71,.32)
    west['source']+=' / N189 garage ramp grade estimated'
    up['source']+=' / N180 and N143 inside grades estimated'
    for k in ('rounded_corners','measured_sections','survey_sections'):
        spur.pop(k,None)
    # Spread the lost run over the approach, not just its last two metres.
    rise=spur['rows'][:60]
    for r,z in zip(rise[50:],[14.601,14.508,14.404,14.288,14.16,
                              14.025,13.886,13.741,13.602,13.477]):
        r[2]=z
    cap(nodes,spur,ring,4,rise)
    spur['source']+=' / N180 branch pitch estimated'

    if 'R44out' in by:
        bath_corner(g,nodes,by)


def bath_corner(g,nodes,by):
    from east_switchback import relocate
    from field import graded_return, replace
    west,steps,link,east,down=[by[k] for k in ('R44e','bath_steps','R44out','road42','road45:0')]
    # The six noses are on the garden side of the GSI road edge,
    # not across the through lane. Preserve bath_path.py FOOT/RUN/LEVELS.
    ring=[[197.65,120.45],[197.92,118.78],[197.62,118.74],
          [195.69,118.49],[195.53,120.10],[195.96,120.38],[197.64,120.53]]
    arm=junction(g,nodes[link['nodes'][0]],ring,'bath_path foot / GSI 2201 / apron estimated',[0,3,5])
    cap(nodes,west,ring,3,west['rows'][:69])
    west['source']='field: R44e / GSI 2201 / bath_path foot estimated'
    flight=[by['bath_path']['rows'][-1]]
    for y,z in [(122.56,19.125),(122.21,18.93),(121.86,18.75),
                (121.51,18.57),(121.16,18.39),(120.81,18.22)]:
        flight.append(s([197.64,y],[195.96,y],z,1))
    flight.append(s([197.64,120.67],[195.96,120.62],18.22))
    cap(nodes,steps,ring,5,flight)
    steps['source']='field: bath_path.py LEVELS / landing estimated'
    # The wall turns before the descending lane. Use a graded fan so
    # that the drop starts inside the bend without a second surface.
    hub=link['nodes'][1]
    relocate(g,nodes,hub,[200.30,120.05,17.90])
    arm(link,0,[s([198.10,120.52],[198.31,118.83],18.184),
                s([198.52,120.59],[198.71,118.88],18.132),
                s([198.96,120.66],[199.12,118.94],18.064),
                s([200.23,120.38],[200.37,119.72],17.90)],hub)
    link['shared_end']=True
    east['rows'][:6]=[s([200.14,120.33],[200.46,119.77],17.90),
                      s([201.14,121.38],[202.22,119.47],17.861),
                      s([201.53,121.61],[202.60,119.71],17.844)]
    for row,z in zip(east['rows'][3:5],[17.83,17.815]):
        row[2]=z
    east['shared_start']=True
    east['source']+=' / lanes_l2 road45 upper fork estimated'
    slope=[s([200.59,120.16],[200.01,119.94],17.90),
           s([201.54,119.10],[200.04,118.54],17.70),
           s([201.68,118.70],[200.21,118.11],17.51),
           s([201.82,118.23],[200.40,117.68],17.31),
           s([201.95,117.80],[200.59,117.26],17.11),
           s([202.09,117.38],[200.78,116.86],16.91),
           s([202.23,116.97],[200.96,116.45],16.71),
           s([202.37,116.57],[201.14,116.05],16.51)]
    for row,z in zip(down['rows'][10:17],[16.316,16.12,15.93,15.74,15.555,15.375,15.20]):
        row[2]=z
    for row,x in zip(down["rows"][10:15],[201.903,202.048,202.19,202.33,202.47]):
        row[0]=x
    replace(down,slope+down['rows'][10:],'N203/204 / GSI 2201 / upper grade estimated')
    down['shared_start']=True
    ring=[]
    for row,incoming in [(link['rows'][-2],True),(down['rows'][1],False),(east['rows'][1],False)]:
        a,b=row[3:5]+[row[2]],row[5:7]+[row[2]]
        ring.extend([a,b] if incoming else [b,a])
    # 2201 breaks at (199.82,119.04) and (200.30,120.88). Keep
    # the house corner at (201.55,119.06) sharp. Fit the two returns
    # independently within their sloped faces, without changing grade.
    def bend(i,control):
        return graded_return(ring,nodes[hub],i,control,(.22,.45,.68,.84))
    outline=ring[:2]+bend(1,(199.82,119.04))+ring[2:]+bend(5,(200.30,120.88))
    down.update(paving=outline,paving_center=nodes[hub],paving_sides=[1,2,3,4,5,7,9,10,11,12,13])
    for e in (west,link,down,steps):
        for k in ('rounded_corners','survey_sections','measured_sections'):
            e.pop(k,None)
