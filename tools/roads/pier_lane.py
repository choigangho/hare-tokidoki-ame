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
    low=patch(north,bottom,[29.11,100.19],28.55,
              [[27.87,100.36],[28.72,101.35],[29.65,101.24],[30.55,100.34],
               # The boulder projects into the apron until the drain.
               [29.956,99.633],[30.19,99.31],[29.35,98.64],
               [29.105,98.796],[28.931,98.956],[27.79,99.90]],[0,2,5,8])
    assign(west,low(west,0)+[r for r in west['rows'] if r[0]<28.13],
           '2201 west return')
    # N237 h090 p-25. The stone toe turns before the corrugated
    # fence. Trace both visible feet at fixed depths, then blend into
    # the surveyed 2201 corners beyond the white panels.
    turn=low(east,5)
    for a,b,c,d,h in [(30.48,99.11,29.55,98.39,28.64),
                      (30.78,98.78,29.91,98.11,28.71),
                      (31.085,98.44,30.28,97.81,28.78),
                      (31.49,98.04,30.77,97.41,28.84),
                      (31.93,97.65,31.25,97.01,28.90),
                      (32.39,97.26,31.68,96.67,28.96),
                      (32.90,96.87,32.23,96.26,29.04),
                      (33.46,96.54,32.84,95.88,29.13),
                      (34.02,96.29,33.54,95.56,29.23),
                      (34.70,96.10,34.40,95.31,29.34),
                      (35.43,95.97,35.12,95.07,29.45)]:
        turn.append(section((a,b),(c,d),h))
    tail=[reverse(r) for r in reversed(east['rows']) if r[0]>35.90]
    from scipy.interpolate import CubicSpline
    banks=CubicSpline([0,1,2,5,9,13,14,15],[
        turn[-2][3:7],turn[-1][3:7],[36.03,95.82,35.70,94.87],
        [37.33,95.53,37.05,94.31],[39.14,94.82,38.75,94.00],
        [40.57,94.72,40.46,93.712],[41.062,94.65,40.937,93.618],
        [41.424,94.614,41.521,93.706]])
    for i,row in enumerate(tail[:13]):
        a,b=banks(i+2).reshape(2,2)
        turn.append(section(a,b,row[2]))
    assign(east,turn+tail[13:],'h090 / 2201 east return')
    # N237 h180 down: the drain and bank converge under the canopy.
    # Resolve the visible taper first, then turn back to the fixed sill
    # of shade-steps where the lower lane passes out of sight.
    back=low(south,8)+[
        section((28.423,98.568),(27.397,99.492),28.340),
        section((27.967,98.247),(26.973,99.053),28.140),
        section((27.628,97.864),(26.612,98.576),27.950),
        section((27.390,97.442),(26.350,98.118),27.760),
        section((27.206,97.005),(26.114,97.635),27.580),
        section((27.093,96.592),(25.887,97.128),27.410),
        section((26.989,96.128),(25.691,96.652),27.218),
        section((26.830,95.574),(25.510,96.306),27.048)]
    last=by['shade-steps']['rows'][-1]
    back.append(last[:3]+last[5:7]+last[3:5]+[0,0])
    assign(south,back,'h180 drain / ShadeFork.high ends / profile estimated')
    # N237: traced lips 1..14 in h000/h045. Screen-space samples,
    # returns, occlusions and poses live in the survey CSVs.
    # The pipe obscures the left edge. Both the 14/15 turn and the
    # continuation behind it rely on the upper gate and a grade prior.
    stair=low(north,2)
    for a,b,c,d,h in [
        (30.014,101.218,30.731,100.488,28.739),
        (30.198,101.383,30.919,100.642,28.943),
        (30.428,101.592,31.183,100.829,29.114),
        (30.640,101.790,31.445,101.019,29.306),
        (30.844,101.991,31.668,101.203,29.498),
        (31.067,102.224,31.894,101.400,29.701),
        (31.290,102.458,32.118,101.573,29.892),
        (31.514,102.690,32.348,101.750,30.075),
        (31.728,102.909,32.600,101.915,30.260),
        (31.929,103.104,32.858,102.081,30.443),
        (32.117,103.287,33.102,102.278,30.615),
        (32.304,103.458,33.338,102.493,30.793),
        (32.482,103.622,33.564,102.708,30.948),
        (32.656,103.784,33.783,102.927,31.084),
        (32.989,104.411,34.125,103.574,31.240),
        (33.035,104.698,34.223,103.949,31.404),
        (33.086,104.994,34.319,104.326,31.576),
        (33.142,105.304,34.412,104.708,31.765),
        (33.202,105.629,34.502,105.098,31.961),
        (33.264,105.974,34.589,105.501,32.146),
        (33.324,106.337,34.670,105.926,32.313),
        (33.378,106.718,34.741,106.380,32.454),
        (33.425,107.112,34.802,106.846,32.591),
        (33.467,107.514,34.853,107.317,32.727),
        (33.502,107.919,34.895,107.786,32.864),
        (33.534,108.325,34.931,108.255,33.000)]:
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
