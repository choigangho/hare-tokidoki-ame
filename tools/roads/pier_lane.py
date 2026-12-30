"""N237: stepped path between the stone abutments and the upper bend."""
import numpy as np
from field import section, replace


def connect(g):
    by={e['id']:e for e in g.edges}
    if 'LN145' not in by:return
    north,west,east,south=[by[k] for k in ('LN145','road28','road29:0','shade-high')]
    short,stub=by['road29:1'],by['join30']
    bottom=west['nodes'][0]
    top=north['nodes'][1]
    assert short['nodes']==[east['nodes'][1],bottom]
    assert stub['nodes']==[north['nodes'][0],short['nodes'][0]]
    g.edges.remove(short)
    g.edges.remove(stub)
    g.omit.append(['road29:1','N237 네 갈래 공통 바닥으로 통합'])
    south['nodes'].reverse()
    east['nodes']=[bottom,east['nodes'][0]]
    def shift(node,xy,h):
        del g.nodes[next(p for p,v in g.nodes.items() if v[0]==node)]
        g.nodes[tuple(xy)]=[node,h]
    def patch(owner,node,xy,h,ring,mouths):
        shift(node,xy,h)
        owner.update(junction=ring,open_sides=mouths)
        def arm(e,i):
            assert e['nodes'][0]==node
            e.update(shared_start=True,mouth=i,keep_sections=True)
            a,b=ring[i],ring[(i+1)%len(ring)]
            v=np.subtract(a,b)*.25
            return [section(xy+v,xy-v,h),section(a,b,h)]
        return arm
    def assign(e,rows,source):
        replace(e,rows,'N237 / '+source+'; margins and steps estimated')
        if not e['steps'] and e['id'].startswith('road'):e['kind']='골목'
    def reverse(r):
        return section(r[5:7],r[3:5],r[2],center=r[:2])
    split=g.node((34.24,109.52),33.)[0]
    north['nodes']=[bottom,split]
    # Tie all four mouths to one position and heading. N218 sees
    # the same west wall and outer railing from the opposite end.
    low=patch(north,bottom,[28.666,99.665],28.55,
              [[27.769,100.274],[28.505,101.236],
               [29.040,100.785],[30.067,100.032],
               [29.587,99.243],[29.868,98.960],
               [29.139,98.170],[28.873,98.287],
               [28.677,98.418],[27.406,99.178]],[0,2,5,8])
    assign(west,low(west,0)+[r for r in west['rows'] if r[0]<28.13],
           '2201 west return')
    # The stone foot turns before the fence. Beyond the first
    # white panel, blend the two banks into the eastern turn.
    turn=low(east,5)
    for a,b,c,d,h in [
        (30.185,98.806,29.375,97.953,28.640),
        (30.531,98.526,29.773,97.731,28.710),
        (30.884,98.236,30.185,97.491,28.780),
        (31.346,97.902,30.730,97.170,28.840),
        (31.840,97.584,31.265,96.848,28.900),
        (32.354,97.268,31.742,96.577,28.960),
        (32.917,96.960,32.348,96.255,29.040),
        (33.521,96.719,33.008,95.973,29.130),
        (34.112,96.557,33.749,95.763,29.230),
        (34.813,96.473,34.637,95.646,29.340),
        (35.553,96.450,35.382,95.514,29.450),
        (36.165,96.376,35.977,95.388,29.548),
        (36.648,96.317,36.480,95.234,29.553),
        (37.057,96.254,36.922,95.064,29.555),
        (37.464,96.147,37.333,94.904,29.557),
        (37.917,95.968,37.736,94.773,29.563),
        (38.393,95.741,38.137,94.664,29.573),
        (38.852,95.507,38.533,94.565,29.588),
        (39.257,95.305,38.926,94.462,29.607),
        (39.587,95.168,39.313,94.348,29.628),
        (39.885,95.077,39.702,94.215,29.649),
        (40.206,95.000,40.101,94.064,29.670),
        (40.606,94.899,40.517,93.891,29.689),
        (41.083,94.762,40.971,93.729,29.708),
        (41.434,94.668,41.536,93.761,29.724)]:
        turn.append(section((a,b),(c,d),h))
    tail=[reverse(r) for r in reversed(east['rows']) if r[0]>35.90]
    assign(east,turn+tail[14:],'h090 / 2201 east return')
    # The downhill branch also shares this exact lip with shade_lane.
    back=low(south,8)+[
        section((28.005,98.457),(27.329,98.838),28.440),
        section((27.857,98.223),(27.198,98.595),28.340),
        section((27.509,97.765),(26.865,98.128),28.140),
        section((27.207,97.299),(26.555,97.666),27.950),
        section((26.929,96.881),(26.257,97.259),27.760),
        section((26.651,96.473),(25.959,96.864),27.580),
        section((26.370,96.096),(25.671,96.490),27.410),
        section((26.107,95.713),(25.406,96.108),27.218),
        section((25.884,95.313),(25.177,95.712),27.048)]
    last=by['shade-steps']['rows'][-1]
    back.append(last[:3]+last[5:7]+last[3:5]+[0,0])
    assign(south,back,'h180 drain / ShadeFork.high ends / profile estimated')
    # N237: traced lips 1..14 in h000/h045. Screen-space samples,
    # returns, occlusions and poses live in the survey CSVs.
    # The pipe obscures the left edge. Both the 14/15 turn and the
    # continuation behind it rely on the upper gate and a grade prior.
    stair=low(north,2)
    for a,b,c,d,h in [
        (29.403,100.819,30.223,100.206,28.739),
        (29.560,101.010,30.386,100.387,28.943),
        (29.756,101.251,30.618,100.612,29.114),
        (29.935,101.479,30.848,100.840,29.306),
        (30.106,101.709,31.041,101.055,29.498),
        (30.291,101.973,31.234,101.285,29.701),
        (30.476,102.238,31.429,101.490,29.892),
        (30.662,102.502,31.629,101.699,30.075),
        (30.840,102.751,31.853,101.901,30.260),
        (31.009,102.974,32.083,102.104,30.443),
        (31.167,103.183,32.294,102.336,30.615),
        (31.326,103.381,32.495,102.584,30.793),
        (31.477,103.570,32.686,102.831,30.948),
        (31.625,103.757,32.869,103.081,31.084),
        (31.877,104.427,33.126,103.769,31.240),
        (31.935,104.716,33.217,104.145,31.404),
        (32.031,105.015,33.339,104.516,31.576),
        (32.160,105.326,33.489,104.885,31.765),
        (32.319,105.652,33.663,105.257,31.961),
        (32.499,105.996,33.856,105.638,32.146),
        (32.693,106.357,34.059,106.038,32.313),
        (32.888,106.734,34.262,106.466,32.454),
        (33.076,107.123,34.458,106.905,32.591),
        (33.250,107.521,34.637,107.353,32.727),
        (33.396,107.922,34.789,107.803,32.864),
        (33.505,108.326,34.902,108.259,33.000)]:
        stair.append(section((a,b),(c,d),h,1))
    flat=section((33.54,109.52),(34.94,109.52),33.)
    assign(north,stair+[flat],'h000/h045 / upper_bend / DEM1')
    # End the lower flight at the level gate. Descend from the
    # upper landing to the very same transverse edge on the other arm.
    cap=dict(id='LN145:gate',nodes=[top,split],layer=0)
    g.edges.append(cap)
    w,e=by['LN079'],by['LN067']
    w['nodes'].reverse()
    high=patch(cap,top,[34.14,112.62],34.01,
               [[32.64,112.73],[33.40,114.04],[34.97,113.79],[35.02,112.35],
                [34.90,111.94],[33.42,111.73]],[0,2,4])
    rows=high(cap,4)
    for a,b,c,d,h in [(34.96,111.68,33.54,111.49,33.84),
                      (34.99,111.39,33.60,111.29,33.67),
                      (34.98,111.09,33.59,111.03,33.50),
                      (34.97,110.79,33.57,110.76,33.33),
                      (34.95,110.48,33.56,110.46,33.17),
                      (34.94,110.11,33.55,110.10,33.)]:
        rows.append(section((a,b),(c,d),h,1))
    assign(cap,rows+[reverse(flat)],'upper_bend gate')
    rows=high(e,2)
    shift(e['nodes'][1],[38.31,113.25],35.83)
    for i in range(1,12):
        f=i/11
        rows.append(section((34.97+2.99*f,113.79-.01*f),
                            (35.02+2.94*f,112.35+.37*f),34.01+1.82*f,1))
    assign(e,rows+[section((38.31,113.78),(38.31,112.72),35.83)],'upper_bend pads')
    rows=high(w,0)
    shift(w['nodes'][1],[20.65,121.67],33.87)
    for r in reversed(w['rows']):
        x,y=r[:2]
        if x>32.65 or x<22.40:continue
        h=np.interp(x,[22.40,25.3,28.1,31,32.65],[34.54,34.54,34.30,34.07,34.01])
        rows.append(section(r[5:7],r[3:5],h,center=r[:2] if x<24 else None))
    for a,b,c,d,h in [(21.74,120.48,22.58,121.76,34.37),
                      (21.47,120.68,22.32,121.92,34.20),
                      (21.20,120.88,22.04,122.05,34.04),
                      (20.94,121.11,21.61,122.12,33.87)]:
        rows.append(section((a,b),(c,d),h,1))
    assign(w,rows+[section((20.40,121.42),(20.90,121.92),33.87)],'2221 / upper_bend west doorstep')
    north_spur(g,w)


def north_spur(g,west):
    # OSM 600003126 ends north of the 2221 doorstep, not at that door.
    # Keep the old descent intact, with the junction on its level approach.
    rows=west['rows']
    a,hub,b=rows[-8:-5]
    assert a[2]==hub[2]==b[2]==34.54 and abs(hub[0]-23.039)<.01
    a[5:7],hub[5:7],b[5:7]=[23.831,121.01],[23.475,121.269],[23.119,121.528]
    n=g.node(hub[:2],hub[2])[0]
    door=dict(id='LN079:door',nodes=[n,west['nodes'][1]],layer=0,keep_sections=True)
    replace(door,rows[-7:],'2221 / upper_bend west doorstep, margins estimated')
    west['nodes'][1]=n
    replace(west,rows[:-6],'2221 / upper_bend approach to OSM 600003126, margins estimated')
    # The first DEM cells include the bank. Start at the existing landing,
    # reach 36.6 on the flatter strip at y=125, stop at the surveyed tip.
    cuts=[section((hub[0]-.23,hub[1]),(hub[0]+.23,hub[1]),hub[2]),
          section(b[5:7],a[5:7],hub[2]),
          section((23.09,121.84),(23.94,121.73),34.54)]
    for j,h in enumerate(np.linspace(34.54,36.62,14)[1:],1):
        t=j/13
        cuts.append(section((23.09+.02*t,121.84+3.24*t),
                            (23.94+.15*t,121.73+3.33*t),h,1))
    cuts.extend([section((23.12,125.53),(24.11,125.51),36.68),
                 section((23.14,125.84),(24.12,125.82),36.84,1),
                 section((23.17,126.66),(24.11,126.66),36.98)])
    spur=dict(id='w600003126:north',nodes=[n,g.node(cuts[-1][:2],36.98)[0]],
              layer=0,shared_start=True,keep_sections=True)
    replace(spur,cuts,'OSM 600003126 north tip / DEM1, width, access and risers estimated')
    g.edges.extend([door,spur])
