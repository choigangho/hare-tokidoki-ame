"""N288. Shared foot of the garden flight and the red house steps."""
import numpy as np
from arcade_end import junction
from east_passage import cap
from east_switchback import relocate
from field import section as s
from west_turn import set_rows


# N288, N291 and N292. East/north at both ends, top and exposed
# toe. Profiled treads keep the slope between adjacent vertical faces.
GARDEN=[
    (92.352, 72.165, 92.518, 73.332, 29.740, 29.636),
    (92.163, 72.178, 92.310, 73.359, 29.874, 29.775),
    (91.958, 72.202, 92.115, 73.354, 30.002, 29.905),
    (91.758, 72.225, 91.895, 73.375, 30.119, 30.023),
    (91.540, 72.254, 91.685, 73.432, 30.237, 30.133),
    (91.320, 72.284, 91.464, 73.465, 30.360, 30.263),
    (91.094, 72.309, 91.255, 73.497, 30.477, 30.378),
    (90.862, 72.332, 91.029, 73.520, 30.594, 30.504),
    (90.605, 72.365, 90.793, 73.546, 30.714, 30.619),
    (90.368, 72.389, 90.518, 73.576, 30.832, 30.734),
    (90.089, 72.418, 90.281, 73.621, 30.952, 30.856),
    (89.881, 72.438, 90.060, 73.651, 31.085, 30.986),
    (89.641, 72.465, 89.822, 73.703, 31.225, 31.107),]
PORCH=[
    (93.932, 72.241, 94.875, 72.362, 29.678, 29.600),
    (93.915, 72.438, 94.892, 72.571, 29.792, 29.708),
    (93.915, 72.642, 94.893, 72.753, 29.906, 29.816),
    (93.892, 72.840, 94.872, 72.936, 30.027, 29.936),
    (93.863, 73.017, 94.822, 73.120, 30.149, 30.057),
    (93.858, 73.197, 94.829, 73.322, 30.262, 30.175),
    (93.829, 73.414, 94.789, 73.500, 30.371, 30.282),
    (93.803, 73.608, 94.771, 73.705, 30.481, 30.391),
    (93.783, 73.820, 94.754, 73.914, 30.594, 30.506),
    (93.513, 74.062, 94.725, 74.136, 30.696, 30.601),
    (93.494, 74.259, 94.692, 74.394, 30.823, 30.711),
    (93.486, 74.522, 94.623, 74.568, 30.960, 30.823),]
# Oblique and partly behind the inside wall. The fourth trace is
# only a candidate. Extents to the wall and riser heights are inferred.
TURN=[(.389,.693,31.354,31.237),(.597,.811,31.484,31.387),
      (.769,.938,31.612,31.522),(1.004,1.126,31.739,31.647)]


def _flight(table):
    return [s([x,y],[u,v],top,1) for x,y,u,v,top,_ in table]


def _faces(edge,door):
    rows=edge['rows']
    faces=[0.0]*len(rows)
    for i,(*_,top,toe) in enumerate(PORCH if door else GARDEN,2):
        faces[i]=round(top-toe,3)
    if not door:
        for i,(_,_,top,toe) in enumerate(TURN,17):
            faces[i]=round(top-toe,3)
        # No legible individual lips beyond the turn. Preserve
        # the count and upper landings as estimates, not observations.
        for i,row in enumerate(rows[21:],21):
            if row[7]:faces[i]=.165
    edge['riser_m']=faces


def garden():
    def point(u,v):
        return [92.626-.991445*u+.130526*v,72.718+.130526*u+.991445*v]
    rows=_flight(GARDEN)
    rows.extend([s(point(3.82,-.59),point(2.95,.627),31.225),
                 s(point(3.82,.264),point(2.981,.649),31.225)])
    for i,(a,b,top,_) in enumerate(TURN):
        rows.append(s(point(3.82,a),point(3.009+i*.01,b),top,1))
    # The top of the first run and the second landing are beyond the
    # photographs. Tie back to their surveyed positions without moving them.
    for i in range(1,11):
        t=i/10
        v=1.126+(4.71-1.126)*t
        rows.append(s(point(3.82,v-.122*(1-t)),point(3.04,v),
                      31.739+(33.815-31.739)*t,1))
    rows.append(s(point(3.82,5.63),point(3.04,5.63),33.815))
    for i in range(1,15):
        v=5.63+.29*i
        rows.append(s(point(3.82,v),point(3.04,v),33.815+(36.404-33.815)*i/14,1))
    rows.append(s(point(3.82,11.14),point(3.04,11.14),36.404))
    return rows


def red_outline(poly):
    # Main RedHome.front_frame / doorway, in east,north. Only replace
    # the two faces visible from N288. Keep the mapped rear of B2284.
    corner=np.array([95.65,72.90])
    along=np.array([-.391,.920])
    along/=np.linalg.norm(along)
    face=corner+1.96*along
    jamb=face+.55*np.array([along[1],-along[0]])
    # At h090 the corner projects just right of the frame centre.
    # Keep the doorway fixed and bring only the toe toward the lane.
    return [poly[0],[97.927,73.480],[95.65,72.62],face.round(3).tolist(),
            jamb.round(3).tolist(),(jamb+1.68*along).round(3).tolist(),*poly[2:]]


def doorstep():
    # N288 h090 down and h045: the low side wall stops below the last
    # few treads. Only the left bank fans out towards the bicycle.
    rows=_flight(PORCH)
    # The wall bends toward the bicycle. The recessed door faces the
    # landing from its east side rather than straight down the steps.
    rows.extend([s([93.33,74.81],[94.79,74.79],30.96),
                 s([93.60,75.40],[95.24,75.02],30.96),
                 s([93.86,75.97],[94.93,75.81],30.96),
                 s([94.10,76.48],[94.69,76.36],30.96)])
    # The low wall ends abruptly. Smooth only the walking line through
    # that corner, leaving both surveyed banks and rises intact.
    from east_elbows import follow_bend
    follow_bend(rows[-6:])
    follow_bend(rows[2:13])
    return rows


def _fence():
    # Six opposing N288/291/292 bearings and four overlapping views.
    # East, stone toe, asphalt joint, fence toe, interpolated road level.
    # The pale strip changes width abruptly where wood meets brick.
    poles=np.array([
        [95.30,72.169,71.767,71.314,29.534],
        [95.60,72.171,71.762,71.324,29.476],
        [96.00,72.192,71.694,71.345,29.398],
        [96.30,72.198,71.695,71.360,29.342],
        [96.60,72.221,71.705,71.375,29.277],
        [96.90,72.240,71.710,71.401,29.218],
        [97.20,72.255,71.720,71.406,29.163],
        [97.50,72.227,71.723,71.395,29.112],
        [97.80,72.235,71.719,71.404,29.068],
        [98.00,72.246,71.715,71.416,29.039],
        [98.30,72.259,71.713,71.428,28.996],
        [98.60,72.297,71.804,71.498,28.952],
        [98.90,72.306,71.791,71.484,28.909],
        [99.20,72.315,71.785,71.476,28.865],
        [99.46,72.337,71.788,71.465,28.829],
        [99.54,72.344,71.889,71.463,28.821],
        [99.80,72.371,71.900,71.454,28.815],
        [100.0,72.400,71.922,71.478,28.810],
        [100.3,72.433,71.952,71.541,28.802],
        [100.6,72.469,71.973,71.602,28.795],
        [100.9,72.516,72.003,71.668,28.787],
        [101.2,72.586,72.031,71.737,28.779]])
    rows=[s([x,a],[x,b],z) for x,a,_,b,z in poles]
    cuts=[[round(float((a-c)/(a-b)),4)] for x,a,c,b,z in poles]
    return rows,cuts


def _pole_return():
    """Measured width perpendicular to the return. Tie back to the GSI stair."""
    from scipy.interpolate import CubicSpline, PchipInterpolator
    # Keep the red brick corner on the right. The patch and the toe
    # of the pole are different landmarks on the inside of the bend.
    control=np.array([
        [101.2,72.586,101.20,71.737,28.779,.654],
        [101.51,72.662,101.61,71.804,28.769,.692],
        [101.84,72.715,102.01,71.855,28.761,.738],
        [102.15,72.751,102.35,71.892,28.752,.77],
        [102.47,72.761,102.81,71.927,28.729,.740],
        [102.79,72.806,103.20,72.047,28.695,.675],
        [103.06,72.891,103.57,72.171,28.652,.747],
        [103.36,73.124,103.92,72.40,28.615,.793],
        [103.67,73.348,104.31,72.64,28.584,.772],
        [104.83,74.14,105.44,73.31,28.51,.786],
        [105.82,74.73,106.46,74.02,28.46,.782],
        [106.94,75.49,107.49,74.62,28.413,.749],
        [108.01,76.09,108.53,75.22,28.38,.715],
        [109.45,76.89,109.98,76.06,28.345,.703],
        [110.76,77.74,111.32,76.94,28.307,.687],
        [111.73,78.39,112.27,77.65,28.283,.733],
        [112.38,78.89,112.98,78.14,28.255,.772],
        [113.28,79.76,113.963,78.92,28.21,.75],
        [114.09,81.14,115.13,79.98,28.17,.70]])
    mid=(control[:,:2]+control[:,2:4])/2
    station=np.r_[0,np.cumsum(np.linalg.norm(np.diff(mid,axis=0),axis=1))]
    interp=CubicSpline(station,control[:,:4],bc_type='natural')
    profile=PchipInterpolator(station,control[:,4:])
    rows=[];cuts=[]
    for a,b in zip(station,station[1:]):
        for t in np.linspace(a,b,int(np.ceil((b-a)/(.115 if 1.6<a<3.3 else .25)))+1)[1:]:
            v=interp(t)
            height,frac=profile(t)
            rows.append(s(v[:2],v[2:],height))
            cuts.append([round(float(frac),4)])
    return rows,cuts


def _levels(g,nodes,by):
    # Keep the GSI branch points. The camera sequence descends to
    # both flights, not up onto the top of the stone wall in the DEM.
    a,b=by['R33e']['nodes']
    for n,z in [(a,28.17),(b,27.97)]:
        x,y=nodes[n][:2]
        g.nodes[(x,y)][1]=nodes[n][2]=z
    for r,z in zip(by['R33e']['rows'],[28.17,28.17,28.098,28.034,27.97,27.97],strict=True):
        r[2]=z
    for key,first,last in [('LN127',39.95,28.17),('LN081',13.11,27.97),('R39',27.97,27.185)]:
        edge=by[key]
        # N243: preserve both surveyed sides of the far landing.
        # Its centre guide is lower than the road mouth.
        rows=edge['rows'][:-1] if key=='R39' else edge['rows']
        u,v=rows[0][2],rows[-1][2]
        for r in rows:
            r[2]=round(first+(last-first)*(r[2]-u)/(v-u),3)
        edge['source']+=' / N271,N267 join levels estimated from opposing views'
    by['R33e']['source']+=' / N271,N267 apron levels estimated'


# N271, climbing order. Both sides, upper and lower edge of each
# visible riser. Above the landing the line fragments constrain height
# better than depth. Keep the occluded wall outside B2353.
TILE_LOWER=[
    [114.548,81.498,115.792,82.662,28.335,28.170],
    [114.361,81.691,115.645,82.880,28.497,28.367],
    [114.172,81.885,115.470,83.066,28.652,28.530],
    [113.957,82.076,115.315,83.268,28.817,28.686],
    [113.780,82.266,115.124,83.471,28.983,28.851],
    [113.574,82.460,114.978,83.621,29.153,29.017],
    [113.396,82.642,114.809,83.777,29.325,29.186],
    [113.246,82.803,114.674,83.904,29.494,29.358],
    [113.119,82.940,114.504,84.084,29.652,29.509],
    [112.922,83.137,114.263,84.302,29.804,29.656],
    [112.772,83.295,114.080,84.488,29.958,29.821],
    [112.504,83.571,113.786,84.791,30.057,29.960],
    # Landing and white cheek. Ends hidden in the shadow.
    [111.558,84.911,112.548,85.903,30.228,30.110],
    [111.326,85.098,112.313,86.122,30.375,30.244],
    [111.102,85.302,112.078,86.341,30.521,30.393],
    [110.878,85.511,111.845,86.558,30.668,30.541],
    [110.657,85.734,111.619,86.772,30.807,30.689],
    [110.446,85.983,111.404,86.979,30.960,30.832],
    [110.250,86.260,111.195,87.182,31.122,30.990],
    [110.069,86.549,110.986,87.388,31.288,31.154],
    [109.910,86.847,110.769,87.609,31.435,31.314],
    [109.751,87.126,110.559,87.835,31.603,31.468],
    # Four distant lines. Exact correspondence uncertain.
    [109.598,87.378,110.350,88.065,31.783,31.643],
    [109.449,87.628,110.163,88.295,31.966,31.822],
    [109.294,87.871,110.046,88.554,32.189,32.020],
    [109.100,88.097,110.021,88.908,32.376,32.236],
]


def _tile_stair(edge):
    # Descending in the graph. Preserve the upper bend and distribute
    # the unknown height difference only above the visible noses.
    rows=edge['rows'][:58]
    # The wall clears the right edge over several treads above the
    # last legible nose, so return to the mapped width progressively.
    for i,corner in enumerate([(109.979,89.229),(109.869,89.501),(109.714,89.752)],1):
        r=rows[-i]
        rows[-i]=s(corner,r[5:7],r[2],1)
    high=rows[0][2]
    scale=(high-TILE_LOWER[-1][4])/(high-rows[-1][2])
    for r in rows:
        r[2]=round(high-scale*(high-r[2]),3)
    faces=[0]+[round(abs(r[2]-q[2]),3) if r[7] else 0 for q,r in zip(rows,rows[1:])]
    for i in reversed(range(len(TILE_LOWER))):
        a,b,c,d,top,bottom=TILE_LOWER[i]
        if i==11:
            rows.append(s([113.342,85.222],[112.106,84.039],top))
            faces.append(0)
        rows.append(s([c,d],[a,b],bottom,1))
        faces.append(round(top-bottom,3))
    for r in edge['rows'][-3:]:
        rows.append(r)
        faces.append(0)
    set_rows(edge,rows,'N271 h315 and h270 / GSI 2221, scale, obscured endpoints and upper correspondence estimated')
    edge['riser_m']=faces


def _gate_bend(edge):
    """N300 to N288. Fit each boundary separately, then take normal sections."""
    from scipy.interpolate import PchipInterpolator
    # East station, north coordinates of stone foot, fence foot and
    # drain seam. The opposing cameras disagree near the dark gate.
    # Favor N300 nearby, N294 beyond it. Leave the through lane level
    # transversely where the light repair patch cuts into the asphalt.
    anchors=np.array([
        [72.625,73.287,72.431,72.716],
        [73.0,73.145,72.166,72.54],
        [73.36,73.00,71.989,72.41],
        [73.68,72.92,71.877,72.364],
        [74.09,72.806,71.82,72.282],
        [74.41,72.72,71.77,72.210],
        [74.94,72.62,71.63,72.108],
        [75.57,72.49,71.49,71.976],
        [76.25,72.39,71.27,71.81],
        [76.83,72.27,71.08,71.63],
        [77.21,72.17,70.94,71.44],
        [77.90,71.96,70.815,71.23],
        [78.6,71.755,70.677,71.059],
        [79.30,71.585,70.52,70.89],
        [80,71.41,70.375,70.751],
        [80.68,71.23,70.19,70.60],
        [81.42,71.12,70.00,70.423],
        [82.1,70.969,69.9,70.325],
        [82.8,70.88,69.811,70.247],
        [83.5,70.768,69.73,70.153],
        [84.2,70.683,69.694,70.085],
        [84.9,70.671,69.621,70.078],
        [85.62,70.697,69.530,70.024],
        [86.06,70.697,69.535,69.995],
        [86.33,70.702,69.595,69.985],
        [86.58,70.714,69.753,70.034],
        [87.02,70.758,69.864,70.138],
        [87.32,70.792,69.926,70.245],
        [87.73,70.859,69.972,70.320],
        [88.23,71.011,70.019,70.377],
        [88.55,71.101,70.063,70.417],
        [89.1,71.191,70.161,70.512],
        [89.77,71.39,70.288,70.674],
        [90.5,71.569,70.472,70.859],
        [91.2,71.706,70.568,71.016],
        [91.9,71.799,70.703,71.155],
        [92.515,71.89,70.77,71.206]])
    fit=PchipInterpolator(anchors[:,0],anchors[:,1:],axis=0)
    # The two unknown eye heights have 20 cm block course priors.
    # The 1 m terrain grid samples the top of the wall on this bend.
    height=PchipInterpolator([72.625,74,81.386,87.715,91.9,92.515],
                             [30.522,30.448,30.095,29.771,29.62,29.60])
    sections=edge['bank_cuts']
    rows=edge['rows'][:len(sections)]
    assert np.allclose(rows[-1][:2],[72.625,72.859],atol=.002)
    # A short inset in the pale strip seen from both N294 and N287.
    # Its length is supported by both views. Its station is uncertain.
    notch=[84.55,84.61,84.99,85.05]
    axis=sorted([x for x in np.arange(72.94,92.30,.313) if x<84.35 or x>85.25]+notch)
    for x in axis:
        stone,fence,seam=fit(x)
        y=(stone+fence)/2
        slope=fit.derivative()(x)[:2].mean()
        left=right=x
        for _ in range(6):
            left=x-(fit(left)[0]-y)*slope
            right=x-(fit(right)[1]-y)*slope
        rows.append(s([left,fit(left)[0]],[right,fit(right)[1]],height(x)))
        # An asphalt joint near the centre is not the stone-side drain.
        thin=np.interp(x,[72.625,73.21,74.16,75.52,76.45,77.53,78.05,78.64,79.12,80.33,82.7,91,92.515],
                        [.086,.154,.161,.08,.094,.164,.195,.18,.098,.052,.03,.034,.06])
        frac=(stone-seam)/(stone-fence)
        if notch[1]<=x<=notch[2]:
            frac+=.237
        sections.append([round(float(thin),4),round(float(frac),4)])
    sections.append([.062,.627])
    return rows


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'road33' not in by or 'R33w' not in by:return
    west,east=by['road33'],by['R33w']
    def node(xyz):
        n=g.node(xyz[:2],xyz[2])[0]
        assert n==len(nodes)
        nodes.append(xyz)
        return n
    joint=node([93.67,71.55,29.60])
    seam=east['nodes'][0]
    relocate(g,nodes,seam,[100.00,71.939,28.81])
    ring=[[92.549,72.133],[92.703,73.303],[93.93,72.06],[94.82,72.16],
          [94.92,72.18],[94.97,71.268],[94.48,70.91],[92.60,70.77],[92.43,71.89]]
    src='N288 h315 p-25/p0, GardenSteps + GSI 2201 / upper stairs estimated'
    arms=junction(g,nodes[joint],ring,src,[0,2,4,7])
    for name,side,tail,ref in [('garden:hill',0,garden(),src),
                               ('garden:door',2,doorstep(),'N288 h090/h045 / RedHome doorway / estimated porch steps and landing')]:
        edge=dict(id=name,kind='계단',layer=0)
        arms(edge,side,tail,node(tail[-1][:3]))
        set_rows(edge,edge['rows'],ref+' + N288 N291 N292 / scale, obscured ends and grade estimated')
        _faces(edge,name=='garden:door')
        g.edges.append(edge)
    approach=_gate_bend(west)
    west['nodes'][1]=joint
    cap(nodes,west,ring,7,approach)
    set_rows(west,west['rows'],west['source'].removeprefix('field: ')+' + N294/N287/N288 / block scale, gate and drain patch stations estimated')
    run,cuts=_fence()
    lane=dict(id='garden:lane',kind='비탈',layer=0)
    arms(lane,4,run[:18],seam)
    src='N288/291/292 stone, joint and fence / occlusion, scale and grade estimated'
    set_rows(lane,lane['rows'],src)
    lane.update(bank_cuts=[[.52],[.52]]+cuts[:18],bank_shades=[.42,.64])
    g.edges.append(lane)
    tail,detail=_pole_return()
    guide=east['rows'][-1]
    guide[2]=tail[-1][2]
    src+=' / N289/284/271 pole, utility cover, steel stair to GSI 2221 / stationing estimated'
    set_rows(east,run[17:]+tail+[guide],src)
    east.update(bank_cuts=cuts[17:]+detail,bank_shades=[.42,.64])
    _levels(g,nodes,by)
    _tile_stair(by['LN127'])
    import tile_return
    tile_return.fit(g,nodes,by)
