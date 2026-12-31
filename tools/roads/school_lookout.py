"""School stair N057–062 and N067. No imagery needed to regenerate."""
import numpy as np
from scipy.interpolate import PchipInterpolator
from arcade_end import junction
from east_passage import cap
from east_switchback import relocate
from field import section as s
from survey import world
from west_turn import set_rows


def farm_drain(farm,down):
    # The raised strip starts beside the penultimate stone. Keep the
    # walking floor continuous along its toe, with no overlapping faces.
    from bend460 import sheet
    lane=down['rows']
    wall=[
        (149.940,154.924,36.131),
        (150.053,154.991,36.060),
        (150.112,155.074,36.034),
        (150.198,155.186,36.002),
        (150.288,155.285,35.966),
        (150.363,155.365,35.912),
        (150.402,155.471,35.844),
        (150.425,155.624,35.768),
        (150.442,155.848,35.694),
        (150.447,156.022,35.615),
        (150.464,156.235,35.568),
        (150.479,156.439,35.511),
        (150.506,156.633,35.447),
        (150.550,156.850,35.385)]
    wall=[list(p) for p in wall]
    toe=[r[3:5]+[r[2]] for r in farm['rows'][10:-1]+lane[:14]]
    rise=[.074,.160,.150,.143,.127,.114,.099,.092,.082,.063,.052,.031,.018,.009]
    rim=[[*p[:2],round(p[2]+dz,3)] for p,dz in zip(toe,rise+[0]*5)]
    assert len(rim)==len(toe)
    panels=list(sheet(.553,rim+wall[::-1]))
    # Vertical side facing the last tread, then the lower turning space.
    panels.append([.386,[toe[0],rim[0],rim[1]]])
    for i in range(1,len(rise)):
        side=[toe[i],rim[i],rim[i+1]]
        if i+1<len(rise):side.append(toe[i+1])
        panels.append([.386,side])
    down.update(paving=rim+wall[::-1],paving_panels=panels,
                paving_sides=list(range(len(rim)-1,len(rim)+len(wall))))
    # The two dark repairs run through the slope. The light transverse
    # patch between them has no readable riser.
    down.update(bank_cuts=[None]*6+[
        [.084,.400],[.077,.444],[.086,.518],[.097,.655],
        [.135,.780],[.091,.720],[.133,.814],[.047,.751],
        [.045,.826],[.041,.795],[.053,.724],[.096,.748],
        [.107,.715],[.120,.705],[.134,.740]],
        bank_shades=[.62,.475,.621],cross_drains=[11,16],cross_shade=.640)


def farm_fork(g,nodes,by):
    # The white rail is beside the two broken lips above the metal lid.
    # The dark stair is well beyond the turn, not on the turning space.
    farm,ramp,approach,down=[by[k] for k in ('N142','LN074','LN143','LN053')]
    joint=farm['nodes'][0]
    relocate(g,nodes,joint,[147.267,154.268,37.626])
    apron=[[147.083,153.99],[147.065,154.93],[147.284,154.92],
           [147.508,153.921],[147.593,153.713],[146.97,153.797]]
    enter=junction(g,nodes[joint],apron,'N142 lid and split, upper return inferred',[0,2,4])
    # The three slight changes above the turn may be patches. Continue
    # around the north side instead of extending the way through the wall.
    returns=[
        s([146.979,154.00],[146.962,154.915],37.711,1),
        s([146.62,154.071],[146.827,154.91],37.806,1),
        s([146.067,154.19],[146.59,154.906],37.905,1),
        s([145.60,154.24],[146.21,154.965],37.91),
        s([144.94,154.27],[145.76,155.034],37.91),
        s([144.43,154.39],[145.393,155.155],37.886),
        s([144.084,154.69],[145.253,155.29],37.861),
        s([143.95,155.51],[145.22,155.51],37.826)]
    enter(ramp,0,returns+ramp['rows'][5:],ramp['nodes'][1])
    for r in ramp['rows'][10:]:
        if r[1]<157.84:
            r[2]=round(float(np.interp(r[1],[155.12,156.24,157.19,157.84],[37.91,37.67,37.36,37.13])),3)
        if 157.09<r[1]<159.65:
            r[3]=max(r[3],round(float(np.interp(r[1],[157.09,157.84,158.22,158.56,158.9,159.26],
                                                 [143.43,143.42,143.50,143.54,143.43,143.33])),3))
    ramp['riser_m']=[0,0,.040,.052,.035]+[
        round(abs(row[2]-ramp['rows'][i-1][2]),3) if row[7] else 0
        for i,row in enumerate(ramp['rows'][5:],5)]
    flight=[]
    faces=[0,0]
    contours={}
    # The low side faces the camera. Each tread slopes separately.
    def stone(a,b,c,d,z,rise,profile=()):
        i=len(faces)
        if profile:contours[str(i)]=profile
        faces.append(rise)
        flight.append(s([a,b],[c,d],round(z-rise,3),1))

    stone(147.468, 154.919, 147.701, 153.902, 37.598, 0.065, [
        [147.494, 154.649],[147.496, 154.577],[147.589, 154.373],
        [147.623, 154.305],[147.588, 154.235],[147.644, 154.148],
        [147.687, 154.033]])
    stone(147.939, 154.859, 147.883, 153.694, 37.494, 0.085, [
        [147.948, 154.733],[147.956, 154.559],[147.984, 154.394],
        [147.978, 154.293],[147.970, 154.175],[147.884, 153.958]])
    stone(148.511, 154.749, 148.395, 153.740, 37.261, 0.147, [
        [148.488, 154.481],[148.461, 154.205],[148.438, 153.933]])
    stone(148.699, 154.709, 148.765, 153.830, 37.025, 0.136, [
        [148.718, 154.582],[148.709, 154.441],[148.708, 154.259],
        [148.731, 154.176],[148.740, 153.981]])
    stone(148.978, 154.721, 149.116, 153.810, 36.866, 0.108, [
        [149.015, 154.539],[149.034, 154.346],[149.070, 154.223],
        [149.103, 154.121],[149.125, 153.985]])
    stone(149.209, 154.728, 149.367, 153.797, 36.731, 0.128, [
        [149.252, 154.571],[149.286, 154.342],[149.303, 154.225],
        [149.325, 154.116],[149.346, 153.955]])
    stone(149.403, 154.733, 149.599, 153.773, 36.579, 0.147, [
        [149.445, 154.571],[149.472, 154.434],[149.496, 154.297],
        [149.513, 154.197],[149.514, 154.093],[149.540, 153.919]])
    stone(149.604, 154.720, 149.893, 153.759, 36.416, 0.144, [
        [149.663, 154.537],[149.714, 154.399],[149.753, 154.266],
        [149.768, 154.174],[149.794, 154.061],[149.858, 153.875]])
    stone(149.874, 154.728, 150.215, 153.733, 36.256, 0.177, [
        [149.950, 154.522],[150.016, 154.311],[150.074, 154.142],
        [150.118, 154.015],[150.168, 153.839]])
    stone(150.180, 154.733, 150.599, 153.713, 36.061, 0.160)

    # The bottom of the last step continues into the toe of the curb.
    # Keep the rail and gutter on different arcs around the bend.
    flight.extend([s(a[:2],a[2:4],a[4]) for a in [
            (150.202,154.780,151.080,153.693,35.900),
            (150.233,154.831,151.439,153.728,35.900),
            (150.261,154.879,151.668,153.826,35.900),
            (150.304,154.935,151.800,154.000,35.900)]])
    flight[-1][:2]=down['rows'][0][:2]
    enter(farm,2,flight,farm['nodes'][1])
    farm.update(riser_m=faces+[0]*4,nose_cuts=contours,flush_end=True,
                source='N142 h000 h315 h045, lid and individual faces, lower left clipped')
    lane=[flight[-1].copy()]
    for a,b,c,d,h in [
            (150.357,155.004,151.809,154.234,35.900),
            (150.413,155.079,151.777,154.495,35.886),
            (150.480,155.176,151.724,154.742,35.848),
            (150.544,155.282,151.692,154.950,35.807),
            (150.610,155.398,151.691,155.172,35.773),
            (150.673,155.590,151.662,155.438,35.725),
            (150.713,155.828,151.601,155.675,35.662),
            (150.737,156.032,151.483,155.888,35.603),
            (150.748,156.247,151.365,156.120,35.559),
            (150.746,156.442,151.335,156.365,35.510),
            (150.756,156.639,151.345,156.611,35.447),
            (150.746,156.858,151.392,156.842,35.385),
            (150.688,157.081,151.423,157.041,35.313),
            (150.710,157.361,151.498,157.290,35.231),
            (150.783,157.709,151.599,157.605,35.108),
            (150.903,158.036,151.726,157.889,35.015),
            (151.045,158.361,151.860,158.184,34.936),
            (151.196,158.710,152.021,158.469,34.844),
            (151.349,159.058,152.188,158.808,34.741),
            (151.465,159.417,152.335,159.172,34.637),
            (151.545,159.778,152.457,159.542,34.536),
            (151.579,160.116,152.538,159.884,34.440)]:
        lane.append(s([a,b],[c,d],h))
    set_rows(down,lane,'N142 h045 h090 h135 drain toe and fence foot; eave occlusion and grade estimated')
    down.update(keep_sections=True,flush_start=True,flush_end=True)
    # The same downhill turn crosses the pilot cut. Return gradually to
    # the upper nose of the unseen flight, without changing its elevation.
    outer=by['LN053-outer']
    relocate(g,nodes,down['nodes'][1],lane[-1][:3])
    approach_rows=[s(a[:2],a[2:4],a[4]) for a in [
            (151.564,160.627,152.541,160.439,34.307),
            (151.509,161.098,152.508,160.941,34.193),
            (151.438,161.529,152.465,161.384,34.092),
            (151.371,161.957,152.429,161.807,34.012),
            (151.307,162.385,152.380,162.199,33.921),
            (151.265,162.798,152.353,162.558,33.846),
            (151.259,163.225,152.363,162.895,33.750),
            (151.317,163.588,152.452,163.185,33.662)]]
    outer['rows']=[lane[-1].copy(),*approach_rows,*outer['rows'][9:]]
    outer['source']+=' / N142 eave bend, return behind house estimated'
    outer.update(flush_start=True,keep_sections=True)
    farm_drain(farm,down)
    # LN143. N142 h315/h270: narrow portions of the upper edges beyond
    # the rail. Use the GSI corridor to supply scale, not the rail width.
    trail=[r for r in approach['rows'] if r[1]<146.32]
    for row in trail:
        if row[1]>143.3:
            row[2]=round(float(np.interp(row[1],[143.3,144.3,145.42,146.32],
                                                [39.406,39.432,39.52,39.6])),3)
    trail.append(s([141.687,146.726],[142.691,145.766],39.586))
    # The fifth nose from below is fully hidden behind the white rail.
    for a,b,c,d,z in [
            (142.177, 147.328, 143.231, 146.368, 39.441),
            (142.357, 147.569, 143.425, 146.597, 39.307),
            (142.597, 147.756, 143.678, 146.772, 39.155),
            (142.837, 147.944, 143.932, 146.947, 39.032),
            (142.998, 148.204, 144.106, 147.194, 38.905),
            (143.261, 148.388, 144.383, 147.366, 38.776),
            (143.467, 148.588, 144.603, 147.554, 38.668),
            (143.714, 148.769, 144.863, 147.723, 38.544),
            (143.959, 148.952, 145.122, 147.893, 38.426),
            (144.153, 149.181, 145.329, 148.110, 38.280)]:
        trail.append(s([a,b],[c,d],z,1))
    for a,b,c,d,h in [
            (144.287,149.492,145.556,148.421,38.169),
            (144.456,149.821,145.782,148.839,38.077),
            (144.608,150.247,146.03,149.428,37.961),
            (144.852,150.697,146.367,150.031,37.898),
            (145.09,151.168,146.712,150.62,37.824),
            (145.34,151.653,147.04,151.121,37.754),
            (145.597,152.102,147.383,151.682,37.68),
            (145.907,152.579,147.821,152.344,37.596),
            (146.222,153.048,148.113,152.948,37.543),
            (146.523,153.369,148.178,153.294,37.521),
            (146.741,153.569,147.977,153.508,37.548),
            (146.904,153.705,147.721,153.611,37.58)]:
        trail.append(s([a,b],[c,d],h))
    cap(nodes,approach,apron,4,trail)
    approach['kind']='계단'
    approach['source']+=' / N142 h315 h270 rail crossing, GSI range, hidden tread estimated'
    for e in (farm,ramp,approach):
        set_rows(e,e['rows'],e['source'].removeprefix('field: '))


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'LN074-outer' not in by:return
    view,rock,flight,side,lower=[by[k] for k in
        ('LN036','LN120','LN023','LN074-outer','LN114')]
    farm_fork(g,nodes,by)
    head,foot=flight['nodes']
    # Cross the grate north of the projecting corner before turning.
    relocate(g,nodes,head,[161.24,206.74,40.745])
    # Grate on the west, narrow path between boulders on the north.
    rim=[[163.232,206.07],[161.042,204.949],[160.207,207.044],
         [159.357,207.471],[160.741,207.812],[161.52,207.767],
         [162.19,207.58],[162.72,207.12],[163.08,206.55]]
    arm=junction(g,nodes[head],rim,'N060/061/062 grate, rim estimated',[0,1,3])
    west,exposed,contours=brow(view['rows'])
    faces=[0]+[round(abs(r[2]-west[i-1][2]),3) if r[7] else 0 for i,r in enumerate(west) if i]
    for i,h in exposed.items():faces[i]=h
    # N061 up the fence. Long inclined treads are split away from the
    # vertical faces. The right edge stops at the open drain.
    for n,(x,y,u,v,z,h) in enumerate([
            (149.618, 202.858, 149.210, 204.483, 45.980, 0.128),
            (149.835, 202.903, 149.435, 204.506, 45.812, 0.130),
            (150.048, 202.950, 149.661, 204.527, 45.634, 0.107),
            (150.308, 203.009, 149.936, 204.556, 45.513, 0.125),
            (150.517, 203.067, 150.164, 204.567, 45.338, 0.140),
            (150.725, 203.133, 150.396, 204.571, 45.154, 0.126),
            (150.930, 203.207, 150.638, 204.577, 44.984, 0.145),
            (151.133, 203.285, 150.875, 204.592, 44.799, 0.147),
            (151.453, 203.394, 151.226, 204.671, 44.567, 0.117),
            (151.783, 203.496, 151.567, 204.782, 44.366, 0.138),
            (152.653, 203.759, 152.436, 205.091, 44.017, 0.109),
            (152.881, 203.792, 152.648, 205.199, 43.861, 0.097),
            (153.199, 203.845, 152.935, 205.339, 43.700, 0.108),
            (153.766, 203.975, 153.470, 205.537, 43.456, 0.119),
            (154.330, 204.103, 154.011, 205.709, 43.212, 0.124),
            (154.954, 204.240, 154.632, 205.853, 42.937, 0.161),
            (156.077, 204.402, 155.729, 205.998, 42.508, 0.156),
            (156.397, 204.455, 156.022, 206.012, 42.302, 0.144),
            (156.823, 204.520, 156.472, 206.039, 42.139, 0.150),
            (157.282, 204.597, 156.943, 206.071, 41.940, 0.156),
            (160.302, 204.836, 159.485, 206.932, 41.257, 0.146),
            (160.680, 204.772, 159.755, 207.019, 41.111, 0.159),
            (160.941, 204.813, 160.064, 206.983, 40.923, 0.155)]):
        last=west[-1]
        for q in {13:[.58],8:[.55],7:[.58],3:[.24,.56,.84]}.get(23-n,[]):
            line=(1-q)*np.array(last[3:7])+q*np.array([u,v,x,y])
            west.append(s(line[:2],line[2:],(1-q)*last[2]+q*z))
            faces.append(0)
        west.append(s([u,v],[x,y],z-h,1))
        faces.append(h)
    cap(nodes,view,rim,1,west)
    view['riser_m']=faces+[0,0]
    # The sixth nose protrudes in both N057 and N061, even after
    # subtracting the endpoint bias of each camera separately.
    sixth=[i for i,r in enumerate(west) if r[7]][-6]
    view['nose_cuts']={**contours,str(sixth):[[156.114,205.721],[156.217,205.433],
                                  [156.31,205.142],[156.33,205.048],[156.358,204.775]]}
    view['source']+=' / N070 N080 grid wall steps, blind turn estimated / N057 V10 N060 N061 N062 lower 23 faces, local scale'
    north=rock['rows'][:86]
    for x,y,u,v,z in [
            (158.51,212.847,159.643,212.894,42.082),
            (158.56,212.363,159.638,212.405,42.145),
            (158.60,211.72,159.61,211.723,42.162),
            (158.63,211.20,159.559,211.121,42.101),
            (158.707,210.732,159.531,210.571,42.051)]:
        north.append(s([u,v],[x,y],z))
    faces=[0]+[round(abs(r[2]-north[i-1][2]),3) if r[7] else 0 for i,r in enumerate(north) if i]
    for x,y,u,v,z,h in [
            (158.821, 210.289, 159.614, 210.072, 42.012, 0.139),
            (159.011, 209.876, 159.871, 209.756, 41.830, 0.103),
            (159.084, 209.477, 160.022, 209.548, 41.692, 0.116),
            (159.208, 209.191, 160.223, 209.350, 41.538, 0.112),
            (159.289, 208.762, 160.368, 209.059, 41.378, 0.128),
            (159.294, 208.506, 160.489, 208.758, 41.222, 0.138),
            (159.265, 208.099, 160.531, 208.398, 41.048, 0.123)]:
        north.append(s([u,v],[x,y],z-h,1))
        faces.append(h)
    north.append(s([160.635,208.093],[159.319,207.785],40.841))
    cap(nodes,rock,rim,3,north)
    rock['riser_m']=faces+[0,0,0]
    rock['source']+=' / N061 N062 rock gap seven, white strip excluded, upper bank estimate'

    # From the rim to N067. The coordinates run in the uphill viewer's
    # left-to-right order. Each tuple gives both ends, top and exposed rise.
    # The upper count depends on separating overlapping edges around the rail.
    rows=[s([163.26,205.97],[161.057,204.885],40.677)]
    faces=[0,0,0]
    for x,y,u,v,h,f in [
            (161.080, 204.816, 163.298, 205.851, 40.617, 0.182),
            (161.188, 204.615, 163.408, 205.652, 40.422, 0.185),
            (161.333, 204.352, 163.547, 205.397, 40.224, 0.187),
            (161.475, 204.115, 163.688, 205.124, 40.023, 0.178),
            (161.603, 203.912, 163.799, 204.891, 39.832, 0.141),
            (161.746, 203.680, 163.932, 204.604, 39.678, 0.175),
            (161.892, 203.440, 164.061, 204.356, 39.490, 0.167),
            (162.029, 203.202, 164.198, 204.115, 39.311, 0.179),
            (162.185, 202.944, 164.365, 203.876, 39.119, 0.127),
            (162.305, 202.710, 164.503, 203.657, 38.959, 0.180),
            (162.438, 202.451, 164.644, 203.429, 38.741, 0.174),
            (162.556, 202.218, 164.770, 203.235, 38.527, 0.156),
            (162.709, 201.938, 164.912, 203.003, 38.328, 0.191),
            (162.854, 201.662, 165.057, 202.760, 38.099, 0.147),
            (162.969, 201.434, 165.182, 202.547, 37.899, 0.150),
            (163.105, 201.166, 165.329, 202.289, 37.683, 0.137),
            (163.225, 200.933, 165.456, 202.062, 37.488, 0.132),
            (163.355, 200.678, 165.595, 201.811, 37.302, 0.140),
            (163.469, 200.472, 165.709, 201.608, 37.115, 0.151),
            (163.614, 200.226, 165.828, 201.361, 36.912, 0.142),
            (163.770, 199.959, 165.965, 201.098, 36.715, 0.154),
            (163.924, 199.690, 166.125, 200.838, 36.509, 0.140),
            (164.065, 199.443, 166.276, 200.596, 36.328, 0.148),
            (164.182, 199.237, 166.393, 200.390, 36.146, 0.158),
            (164.284, 199.054, 166.509, 200.202, 35.959, 0.228),
            ]:
        rows.append(s([u,v],[x,y],h-f,1))
        faces.append(f)
    # The lower ten use a second camera solution. Keep its relative
    # elevations, using the common foot of the three paths as datum.
    for n,(x,y,u,v,h,f) in enumerate([
            (164.973,197.965,167.364,198.838,35.335,.164),
            (165.182,197.588,167.481,198.433,35.138,.176),
            (165.378,197.210,167.575,198.135,34.936,.204),
            (165.553,196.868,167.594,197.890,34.708,.206),
            (165.654,196.648,167.612,197.706,34.487,.153),
            (166.557,194.976,168.651,196.191,33.936,.162),
            (166.659,194.760,168.798,195.809,33.708,.140),
            (166.787,194.500,168.930,195.551,33.532,.160),
            (166.930,194.258,169.046,195.247,33.331,.179),
            (167.068,193.967,169.199,194.955,33.122,.175)]):
        if n in (0,5):
            q=.70
            lip=(1-q)*np.array(rows[-1][3:7])+q*np.array([u,v,x,y])
            rows.append(s(lip[:2],lip[2:],(1-q)*rows[-1][2]+q*h))
            faces.append(0)
        rows.append(s([u,v],[x,y],h-f,1))
        faces.append(f)
    arm(flight,0,rows,foot)
    flight.update(riser_m=faces+[0,0],source='field: N067 315/000 5+5 / N060 N062 N067 central rail, 25 incl. foreshortened, scale estimated')
    court=[[169.609,193.625],[167.918,192.820],[167.539,192.566],
           [167.053,193.712],[167.231,193.799],[169.239,194.740]]
    relocate(g,nodes,foot,[168.104,193.431,32.94])
    arm=junction(g,nodes[foot],court,'N067 school landing, side limits estimated')
    cap(nodes,flight,court,4,flight['rows'])
    # Between the wall and the lamp the stones have distinct joints.
    # Back-project only the visible portions, on each estimated top plane.
    feet=[i for i,r in enumerate(flight['rows']) if r[7]][::-1]
    flight['nose_cuts']={
        str(feet[0]):[[168.84,194.825],[168.439,194.628],[168.165,194.498],
                     [168.069,194.458],[167.414,194.134],[167.227,194.045]],
        str(feet[1]):[[168.81,195.116],[168.265,194.81],[168.208,194.798],
                     [167.834,194.636],[167.485,194.493],[167.415,194.492],[167.218,194.406]],
        str(feet[2]):[[168.683,195.424],[168.28,195.209],[168.221,195.181],
                     [167.825,194.981],[167.236,194.7],[167.155,194.673]],
        str(feet[3]):[[168.396,195.626],[168.168,195.518],[167.785,195.334],
                     [167.44,195.123],[167.354,195.113],[166.928,194.91]],
        str(feet[4]):[[168.433,196.144],[167.887,195.691],[167.546,195.462],
                     [167.489,195.414],[167.429,195.385],[167.226,195.267],[166.792,195.06]],
    }
    cap(nodes,side,court,2,roof_profile(side['rows']))
    side['source']='field: roof_lane.RAIL, world_v11 LN074 / N067 pipe-side treads, scale estimated'
    arm(lower,0,lower['rows'][1:],lower['nodes'][1])
    lower['source']='field: N067 h045/090/135 to N098, scale estimated'
    for e in (rock,view,flight,side,lower):
        set_rows(e,e['rows'],e['source'].removeprefix('field: '))


def roof_profile(rows):
    """Chainage on LN074, with the N142 apron and N067 court held fixed."""
    from shapely.geometry import LineString, Point
    lane=next(l for l in world['lanes'] if l['id']=='LN074')
    line=LineString(lane['pts'])
    top=next(i for i,r in enumerate(rows) if r[1]==163.59)
    out=rows[:top+1]
    original=np.asarray(rows[top:])
    d=np.array([line.project(Point(p[:2])) for p in original])
    assert np.all(np.diff(d)>0)
    def sample(t,h,step=0,skew=0):
        a,b=([np.interp(t+shift,d,original[:,j]) for j in cols]
             for shift,cols in ((skew,(3,4)),(-skew,(5,6))))
        out.append(s(a,b,h,step))

    # The spur had been graded between its distant endpoints, leaving a
    # 70 cm drop immediately beyond the uppermost tread. Follow the roof
    # lane rail and the point heights beyond it, not the adjacent roof.
    z=PchipInterpolator([d[0],6.04,7.05,8.55,11.1,13.6,16.1,18.13,18.64],
                        [39.09,39.15,39.32,39.47,39.27,39.27,39.31,39.17,39.10])
    for t in d[1:]:
        if t>=18.64:break
        sample(t,z(t))
    # Three shallow lips on the long grade. Their stations are estimates.
    for t,h,k in [(18.64,39.10,0),(19.63,39,0),(19.87,38.84,1),
                  (21.64,38.65,0),(21.98,38.49,1),(23.55,38.32,0),
                  (23.89,38.16,1),(24.68,38.05,0)]:
        sample(t,h,k)
    for t in d[(d>24.8)&(d<29)]:
        sample(t,np.interp(t,[24.68,27.37,29.06],[38.05,37.76,37.51]))
    # The five surveyed nosings sit between two inclines.
    flight=next(seg for seg in lane['segs'] if seg['t'][0]==29.22)
    sample(29.06,37.51)
    for t,h in zip(flight['edges_t'][:-1],[37.35,37.19,37.04,36.88,36.72],strict=True):
        sample(t,h,1)
    sample(31.23,36.72)
    for t in d[(d>31.4)&(d<36.3)]:
        sample(t,np.interp(t,[31.23,31.74,35.26,36.3],[36.72,36.65,36.41,36.28]))
    sample(36.56,36.13,1)
    sample(37.28,36.0)
    # Sight lines along the pipe (N067 h225 and h270). The tread
    # by the rail tapers to a short stone, the buried end is inferred.
    out.extend([s((162.069,189.309),(162.843,188.352),35.827),
                s((162.599,189.904),(163.478,188.917),35.62),
                s((163.038,190.449),(163.953,189.577),35.441),
                s((163.521,190.891),(164.445,190.227),35.262),
                s((163.731,191.101),(164.636,190.481),35.189)])
    for x,y,u,v,z in [
            (163.843,191.215,164.750,190.626,35.039),
            (164.116,191.419,165.004,190.782,34.851),
            (164.416,191.637,165.266,190.922,34.644),
            (164.746,191.885,165.531,191.072,34.482),
            (165.065,192.119,165.789,191.241,34.291),
            (165.363,192.323,166.028,191.394,34.148),
            (165.596,192.508,166.244,191.541,34.001),
            (165.812,192.717,166.497,191.689,33.852),
            (166.023,192.906,166.725,191.834,33.693),
            (166.284,193.015,166.912,192.013,33.501),
            (166.541,193.063,167.024,192.193,33.353),
            (166.727,193.149,167.168,192.337,33.133),
            (166.884,193.565,167.407,192.472,32.940)]:
        out.append(s((x,y),(u,v),z,1))
    return out


def brow(rows):
    """N080 tree to N070 lamp. Coordinates run downhill, toward N061."""
    out=rows[:3]
    for r in out[1:]:
        a,b=np.array(r[3:5]),np.array(r[5:7])
        r[:2]=np.round(a+np.interp(b[0],[122.78,124.5],[.855,.66])*(b-a),3).tolist()
    faces={}
    cuts={}
    def lip(lx,ly,rx,ry,z,h):
        faces[len(out)]=h
        out.append(s([lx,ly],[rx,ry],z-h,1))

    # The orchard entrance and the last foreshortened N080 span.
    # Avoid inventing a regular flight in the canopy gap.
    out.append(s([122.58,181.53],[124.50,178.64],55.227))
    out.append(s([123.26,182.06],[124.91,179.43],55.194))
    out.append(s([123.89,182.52],[125.20,180.11],55.171))
    # West (tree) flight, top elevation and vertical rise separately.
    for n,(a,b,c,d,z,h) in enumerate([
            (124.396, 182.852, 125.348, 180.530, 55.158, 0.144),
            (124.640, 183.154, 125.627, 180.854, 54.901, 0.136),
            (125.028, 183.449, 126.075, 181.194, 54.586, 0.114),
            (125.442, 183.819, 126.362, 181.553, 54.324, 0.130),
            (126.461, 184.377, 127.718, 182.044, 53.820, 0.116),
            (127.475, 184.726, 128.754, 182.384, 53.444, 0.117),
            (127.721, 184.786, 129.056, 182.364, 53.288, 0.130),
            (130.108, 186.481, 131.427, 184.012, 52.672, 0.176),
            (130.666, 186.888, 132.037, 184.495, 52.413, 0.074),
            (131.120, 187.246, 132.680, 185.027, 52.252, 0.161),
            (131.418, 187.462, 133.485, 185.755, 52.012, 0.137)]):
        # Long slope between the two small lips and the yellow patch.
        last=out[-1]
        for t in {9:[.5],7:[.48,.81],6:[.54],4:[.28,.53,.78],1:[.60]}.get(11-n,[]):
            xy=(1-t)*np.array(last[3:7])+t*np.array([a,b,c,d])
            out.append(s(xy[:2],xy[2:],(1-t)*last[2]+t*z))
        lip(a,b,c,d,z,h)
    cuts[str(len(out)-1)]=[
        [131.609, 187.345],[131.966, 187.053],[132.296, 186.783],
        [132.538, 186.595],[132.765, 186.484],[132.954, 186.293],
        [133.234, 186.018]]

    # The paved margin turns in around the planting pocket. Left follows
    # the grid-wall drain, right is the seam under the open fence.
    for a,b,c,d,z in [
            (132.217, 187.269, 133.768, 185.841, 51.812),
            (132.536, 187.581, 134.054, 186.155, 51.732),
            (132.293, 187.858, 134.287, 186.613, 51.690),
            (131.957, 188.117, 134.520, 186.931, 51.654),
            (132.115, 188.527, 134.645, 187.179, 51.594),
            (132.349, 188.924, 134.823, 187.479, 51.522),
            (132.707, 189.407, 135.034, 187.884, 51.451),
            (132.969, 189.788, 135.294, 188.511, 51.368),
            (133.144, 190.148, 135.539, 188.996, 51.302),
            (133.430, 190.683, 135.769, 189.507, 51.245),
            (133.720, 191.143, 135.997, 189.979, 51.187)]:
        out.append(s([a,b],[c,d],z))
    # N070: the three worn ends do not share a straight edge.
    lip(134.003, 191.526, 136.147, 190.354, 51.131, 0.123)
    cuts[str(len(out)-1)]=[
        [134.34, 191.304],[134.623, 191.163],[134.928, 191.011],
        [135.252, 190.825],[135.447, 190.721],[135.605, 190.622],
        [135.911, 190.484]]
    lip(134.299, 191.759, 136.295, 190.678, 50.998, 0.178)
    cuts[str(len(out)-1)]=[
        [134.741, 191.57],[135.012, 191.373],[135.288, 191.28],
        [135.511, 191.115],[135.568, 191.072],[135.79, 190.982],
        [136.038, 190.819]]
    lip(134.585, 192.004, 136.435, 190.997, 50.815, 0.203)
    cuts[str(len(out)-1)]=[
        [134.875, 191.827],[135.177, 191.686],[135.402, 191.583],
        [135.443, 191.546],[135.742, 191.382],[135.935, 191.281],
        [136.268, 191.079]]

    # Trace the lamp pad and the diagonal seam beyond it, from N070
    # and N080. Match at the pavement; the lamp foot is 40 cm higher.
    banks=np.array([
        (134.786, 192.513, 136.619, 191.437, 50.530),
        (135.282, 193.509, 137.083, 192.451, 50.340),
        (135.884, 194.480, 137.609, 193.697, 50.150),
        (136.292, 195.063, 137.880, 194.430, 50.038),
        (136.521, 195.454, 138.045, 194.828, 50.003),
        (136.517, 195.875, 138.219, 195.317, 49.958),
        (136.580, 196.643, 138.484, 196.078, 49.863),
        (136.712, 197.665, 138.789, 197.002, 49.742),
        (136.890, 198.559, 138.961, 197.747, 49.626),
        (137.453, 199.938, 139.197, 198.394, 49.501)])
    curve=PchipInterpolator(np.arange(len(banks)),banks)
    for a,b,c,d,z in curve(np.arange(0,len(banks)-.5,.5)):
        out.append(s([a,b],[c,d],z))

    # Fence feet can be seen across the bend, not the individual tops.
    # Transition to the highest resolved N057 edge. Keep this arc estimated.
    rail=np.array([[137.453,199.938,139.197,198.394],
        [138.36,200.84,140.02,199.32],[139.58,201.73,141.17,200.21],
        [141.25,202.45,142.50,201.00],[142.88,203.08,143.91,201.46],
        [144.47,203.57,145.39,201.82],[146.24,204.05,146.95,202.29],
        [147.71,204.29,148.26,202.64],[148.57,204.36,149.06,202.77]])
    distance=np.r_[0,np.linalg.norm(np.diff(rail[:,:2]+rail[:,2:],axis=0),axis=1).cumsum()]
    sides=PchipInterpolator(distance/distance[-1],rail,axis=0)
    lane=next(l for l in world['lanes'] if l['id']=='LN036')
    nosings=lane['segs'][-1]['edges_t']
    path=np.asarray(lane['pts'])
    d=np.r_[0,np.linalg.norm(np.diff(path[:,:2],axis=0),axis=1).cumsum()]
    t=np.asarray(nosings[:26])
    fraction=(t-t[0])/(t[-1]-t[0])
    # Use the smoothed station elevations to distribute the fall,
    # suppressing individual wall-height spikes in the DEM.
    fall=-np.diff(np.interp(t,d,path[:,2]))
    fall=np.clip(fall,.145,.19)
    heights=49.501-(49.501-46.132)*fall.cumsum()/fall.sum()
    for f,h in zip(fraction[1:],heights,strict=True):
        p=sides(f)
        out.append(s(p[:2],p[2:],h,1))
    return out,faces,cuts
