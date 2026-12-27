"""N223 ascent, N198 parking edge and north mouth of the footbridge."""
from arcade_end import junction
from east_passage import cap
from field import section as s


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
    deck['source']+=' / Bridge.gd + N239 N290'
    cap(nodes,lane,ring,4,lane['rows'][:89]+[
        s([243.41,109.98],[245.81,107.84],9.131),
        s([243.83,110.30],[246.73,108.55],9.283),
        s([244.10,110.50],[247.77,109.34],9.435)])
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
    for k in ('rounded_corners','measured_sections','survey_sections'):
        spur.pop(k,None)
    # Spread the lost run over the approach, not just its last two metres.
    rise=spur['rows'][:60]
    for r,z in zip(rise[50:],[14.601,14.508,14.404,14.288,14.16,
                              14.025,13.886,13.741,13.602,13.477]):
        r[2]=z
    cap(nodes,spur,ring,4,rise)
    spur['source']+=' / N180 branch pitch estimated'
