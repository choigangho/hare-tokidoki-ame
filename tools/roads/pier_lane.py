"""N237: stepped path between the stone abutments and the upper bend."""
import numpy as np
from scipy.interpolate import PchipInterpolator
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
               [30.19,99.31],[29.35,98.64],[29.08,98.72],[27.79,99.90]],[0,2,4,6])
    assign(west,low(west,0)+[r for r in west['rows'] if r[0]<28.13],
           '2201 west return')
    # H090 looks between the stone toe and the fence. Projected
    # pairs (x220..352 at y480, x240..322 at y395) turn southeast
    # first, then swing east to meet the long straight in GSI 2201.
    turn=low(east,4)
    for a,b,c,d,h in [(30.44,99.08,29.60,98.43,28.64),
                      (30.73,98.74,29.94,98.14,28.71),
                      (31.02,98.39,30.34,97.86,28.78),
                      (31.42,97.99,30.80,97.43,28.84),
                      (31.87,97.60,31.30,97.04,28.90),
                      (32.38,97.26,31.78,96.79,28.96),
                      (32.98,96.93,32.36,96.36,29.04),
                      (33.58,96.63,32.99,95.99,29.13),
                      (34.14,96.40,33.59,95.64,29.23),
                      (34.88,96.19,34.40,95.32,29.34),
                      (35.59,96.02,35.18,95.09,29.45)]:
        turn.append(section((a,b),(c,d),h))
    assign(east,turn+[reverse(r) for r in reversed(east['rows']) if r[0]>35.90],
           'h090 / 2201 east return')
    back=low(south,6)+[section((28.73,98.35),(27.40,99.40),28.20)]
    for r in reversed(south['rows']):
        if r[1]>=98.89:continue
        # H180 shows the narrow sloping path, not the full width
        # of the former apron carried down to its first few spans.
        d=np.subtract(r[5:7],r[3:5])
        h=d*min(.5,.82/np.linalg.norm(d))
        back.append(section(r[:2]+h,r[:2]-h,r[2]))
    last=by['shade-steps']['rows'][-1]
    back[-1]=last[:3]+last[5:7]+last[3:5]+[0,0]
    assign(south,back,'ShadeFork.high / 2201')
    # N237 h000 p-25: first lip near y=470, rail at x~300 and
    # opposite curb x~430. The near visible span is about 1.1m.
    # Use the upper_bend landing levels as controls where depth
    # cannot be recovered uniquely from the single oblique view.
    stair=low(north,2)
    controls=np.array([
        [1,29.97,101.32,30.71,100.49,28.71],
        [2,30.20,101.51,30.95,100.68,28.88],
        [3,30.43,101.66,31.17,100.86,29.04],
        [4,30.64,101.85,31.42,101.05,29.21],
        [6,31.04,102.22,31.94,101.43,29.55],
        [8,31.43,102.62,32.42,101.83,29.90],
        [10,31.78,103.07,32.86,102.25,30.24],
        [13,32.30,103.73,33.48,102.96,30.75],
        [16,32.73,104.51,34.04,103.86,31.25],
        [19,33.07,105.53,34.46,105.07,31.77],
        [22,33.34,106.70,34.75,106.44,32.29],
        [24,33.47,107.56,34.87,107.41,32.65],
        [26,33.54,108.55,34.94,108.46,33.]])
    curve=PchipInterpolator(controls[:,0],controls[:,1:])
    for a,b,c,d,h in curve(np.arange(1,27)):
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
        rows.append(section(r[5:7],r[3:5],h,center=r[:2]))
    for a,b,c,d,h in [(21.74,120.48,22.58,121.76,34.37),
                      (21.47,120.68,22.32,121.92,34.20),
                      (21.20,120.88,22.04,122.05,34.04),
                      (20.94,121.11,21.61,122.12,33.87)]:
        rows.append(section((a,b),(c,d),h,1))
    assign(w,rows+[section((20.40,121.42),(20.90,121.92),33.87)],'2221 / upper_bend west doorstep')
