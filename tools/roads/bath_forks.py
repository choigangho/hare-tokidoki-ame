"""Ridge above the railway. All coordinates are in the independent road lab."""
import numpy as np
from scipy.interpolate import PchipInterpolator
from arcade_end import junction
from east_passage import cap
from east_switchback import relocate
from field import section as s, replace
from west_turn import set_rows

# N216 rampart end, house end and top relative to the eye (east flight
# in reverse order). Partial-width traces, especially behind the gate.
# West 1..12 use the N214 baseline. The far ends and both upper landings
# are inferred. East uses the handrail grade, not a second depth reading.
WEST = [
    (0.764, 0.577, 0.707, 1.517, -1.732),
    (0.561, 0.602, 0.526, 1.532, -1.575),
    (0.371, 0.619, 0.339, 1.559, -1.436),
    (0.163, 0.636, 0.145, 1.576, -1.284),
    (-0.047, 0.65, -0.07, 1.6, -1.137),
    (-0.245, 0.673, -0.253, 1.629, -0.984),
    (-0.442, 0.691, -0.459, 1.651, -0.84),
    (-0.623, 0.696, -0.591, 1.666, -0.689),
    (-0.802, 0.724, -0.782, 1.704, -0.552),
    (-0.985, 0.727, -0.91, 1.727, -0.398),
    (-1.146, 0.74, -1.054, 1.74, -0.276),
    (-1.345, 0.754, -1.174, 1.764, -0.157),
    (-1.546, 0.771, -1.523, 1.761, -0.047),
    (-1.734, 0.785, -1.739, 1.775, 0.071),
    (-1.922, 0.791, -1.953, 1.781, 0.21),
    (-2.107, 0.806, -2.22, 1.796, 0.323),
    (-2.319, 0.823, -2.366, 1.813, 0.489),
]
EAST = [
    (1.601, 1.46, 1.676, 0.657, -1.546),
    (1.786, 1.509, 1.877, 0.715, -1.443),
    (1.98, 1.56, 2.111, 0.78, -1.326),
    (2.177, 1.66, 2.299, 0.85, -1.223),
    (2.373, 1.752, 2.495, 0.914, -1.118),
    (2.57, 1.835, 2.691, 0.991, -1.013),
    (2.712, 1.92, 2.9, 1.038, -0.916),
    (2.886, 1.931, 3.093, 1.082, -0.823),
    (3.07, 1.969, 3.265, 1.123, -0.731),
    (3.259, 2.014, 3.473, 1.169, -0.628),
    (3.46, 2.054, 3.675, 1.203, -0.526),
    (3.645, 2.098, 3.862, 1.254, -0.431),
    (3.811, 2.14, 4.021, 1.296, -0.343),
    (4.004, 2.183, 4.213, 1.347, -0.244),
    (4.226, 2.23, 4.432, 1.393, -0.132),
    (4.441, 2.27, 4.64, 1.447, -0.024),
    (4.694, 2.327, 4.892, 1.5, 0.106),
    (4.897, 2.377, 5.098, 1.536, 0.211),
]


def local(u,v):
    t=np.radians(66.5)
    return np.round([158.11+u*np.sin(t)-v*np.cos(t),
                     106.05+u*np.cos(t)+v*np.sin(t)],3).tolist()


def banks(controls):
    """Independent tangents through wall and gutter contacts."""
    c=np.array(controls)
    run=np.r_[0,np.cumsum(np.linalg.norm(np.diff(c[:,:2]+c[:,2:4],axis=0),axis=1)/2)]
    fit=PchipInterpolator(run,c)
    at=np.concatenate([np.linspace(a,b,int(np.ceil((b-a)/.37)),endpoint=False)
                       for a,b in zip(run,run[1:])]+[run[-1:]])
    return [s(r[:2],r[2:4],r[4]) for r in fit(at)]


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'road45:1' not in by:return
    def node(xyz):
        n,z=g.node(xyz[:2],xyz[2])
        assert n==len(nodes) and z==xyz[2]
        nodes.append(list(xyz))
        return n
    def edge(key,start,end,kind='비탈'):
        e=dict(id=key,nodes=[start,end],layer=0,kind=kind,steps=0)
        g.edges.append(e)
        return e

    west,east,spur=[by[k] for k in ('R44w','R44e','chimney-in')]
    hub=west['nodes'][1]
    entry=node(local(1.20,-.04)+[22.41])
    recess=node(local(1.18,.984)+[22.41])
    gate=node([186.38,117.98,19.05])
    red=node([191.7,118.7,18.57])
    lane=edge('BathLane',entry,hub)
    apron=edge('N216-apron',entry,recess,'골목')
    lower=edge('bath-lower',gate,red)
    out=edge('bath-exit',red,east['nodes'][1])
    west['nodes'][1]=entry
    east['nodes'][1]=gate
    g.omit.append(['chimney','N216~N202의 양방향 표식과 지붕 순서로 R44에 통합. 남쪽 GSI 막다른 길 유지'])
    src='N236/216/214 forward and reverse + GSI 2201 / DEM1, gutters and scale estimated'
    ring=[local(*p) for p in [(1.61,.281),(1.61,-.637),(.83,-.59),(.83,.368),(.88,.413),(1.52,.413)]]
    arm=junction(g,nodes[entry],ring,src,[0,2,4])
    arm(lane,0,banks([
        (159.756,106.967,160.116,106.224,22.375),
        (160.51,107.29,160.84,106.669,22.212),
        (161.62,107.911,162.0,107.171,22.06),
        (162.66,108.464,163.055,107.694,21.904),
        (163.369,108.859,163.85,108.091,21.814),
        (164.402,109.495,164.939,108.669,21.703),
        (165.54,110.134,166.096,109.238,21.545),
        (166.548,110.68,167.055,109.74,21.384),
        (167.905,111.35,168.364,110.496,21.153),
        (168.912,111.925,169.389,111.099,20.97),
        (169.512,112.331,169.97,111.436,20.852)]),hub)
    arm(apron,4,[],recess)
    # N236's pair of views separates the pale roof-side kerb from
    # both bands of dark asphalt. N216 sees the reverse bend.
    old=west['rows'][:2]
    approach=banks([
        (*old[-1][3:7],old[-1][2]),
        (148.904,102.348,148.831,100.916,23.599),
        (149.392,102.443,149.223,101.273,23.542),
        (149.884,102.559,149.779,101.522,23.501),
        (150.436,102.616,150.45,101.685,23.441),
        (151.159,102.842,151.213,101.94,23.347),
        (152.11,103.205,152.406,102.375,23.22),
        (153.18,103.642,153.529,102.818,23.064),
        (154.39,104.174,154.762,103.392,22.891),
        (155.309,104.713,155.675,103.882,22.776),
        (156.271,105.21,156.679,104.414,22.659),
        (157.234,105.834,157.75,104.982,22.544),
        (157.777,106.165,158.254,105.353,22.477),
        (158.198,106.402,158.627,105.543,22.439)])
    cap(nodes,west,ring,2,old+approach[1:])
    set_rows(west,west['rows'],src)
    # The landing is recessed behind the low parapet, offset from the lane.
    ring=[local(*p) for p in [(.858,.558),(.858,1.487),(1.493,1.435),
                               (1.55,.602),(1.52,.533),(.88,.533)]]
    arm=junction(g,nodes[recess],ring,'N216 + N214 / parapet, gate and rail, scale estimated',[0,2,4])
    for key,i,data,land in [('west',0,WEST,(-2.61,.854,-2.647,1.848)),
                             ('east',2,EAST,(5.193,2.45,5.363,1.62))]:
        flight=[s(local(a,b),local(c,d),24.19+z,1) for a,b,c,d,z in data]
        flight.append(s(local(*land[:2]),local(*land[2:]),flight[-1][2]))
        stop=node(flight[-1][:3])
        e=edge('N216-'+key,recess,stop,'계단')
        arm(e,i,flight,stop)
        e['steps']=len(data)
        if key=='west':
            # Measurable exposed faces are lower than the difference
            # between consecutive tops. Carry the rest on the tread.
            faces=np.diff(np.array(e['rows'])[:,2],prepend=22.41)
            faces[8:14]=[.134,.132,.111,.105,.108,.119]
            e['riser_m']=faces.round(3).tolist()
    cap(nodes,apron,ring,4,apron['rows'])

    # The worksite and descending branch precede the low blue roof in
    # the eastward view. The closed GSI end below it stays disconnected.
    ring=[[171.246,113.229],[171.664,112.579],[171.78,112.385],
          [171.79,112.17],[170.79,111.74],[170.60,111.67],
          [170.32,111.66],[169.852,112.607],[170.52,113.037]]
    src='N211/210/209/208 + N202 reverse / GSI 2201 / DEM1, rail side and grade estimated'
    arm=junction(g,nodes[hub],ring,src,[0,3,6])
    cap(nodes,lane,ring,6,lane['rows'])
    arm(east,0,banks([
        (171.689,113.459,172.081,112.783,20.69),
        (173.297,114.231,173.666,113.507,20.476),
        (174.837,115.004,175.192,114.163,20.265),
        (175.964,115.471,176.329,114.594,20.097),
        (177.123,115.883,177.44,114.938,19.90),
        (178.212,116.231,178.478,115.264,19.779),
        (179.74,116.606,180.053,115.714,19.63),
        (181.184,117.008,181.336,116.143,19.496),
        (182.085,117.284,182.256,116.474,19.38),
        (182.824,117.524,183.081,116.738,19.31),
        (183.806,117.937,184.125,117.039,19.226),
        (184.529,118.212,184.794,117.231,19.142),
        (185.168,118.396,185.32,117.377,19.069)]),gate)
    spur_source='GSI 2201 + DEM1 / N211 opening, steep lower profile and end estimated'
    arm(spur,3,banks([
        (171.998,111.712,170.994,111.276,20.53),
        (172.74,110.017,171.75,109.58,19.566),
        (173.788,107.623,172.799,107.187,18.195),
        (174.283,106.4,173.266,106.043,17.53),
        (174.581,105.431,173.536,105.143,17.11),
        (174.735,104.447,173.889,104.218,16.841),
        (174.87,103.489,174.15,103.301,16.66)]),spur['nodes'][1])
    replace(spur,spur['rows'],spur_source)
    blind=edge('chimney-stop',spur['nodes'][1],node([175.54,99.52,16.17]))
    replace(blind,banks([(174.87,103.489,174.15,103.301,16.66),
                         (175.11,102.38,174.46,102.21,16.602),
                         (175.406,101.335,174.768,101.115,16.439),
                         (175.709,100.186,175.083,99.939,16.228),
                         (175.85,99.65,175.23,99.39,16.17)]),spur_source)
    door=garden_door()
    flight=edge('N202-door',gate,node(door[-1][:3]),'계단')
    src='N202 h270/315 + N208 + N200/201 / gate clearance and rise estimated'
    ring=[[187.04,118.756],[187.147,117.862],[185.645,117.488],
          [185.443,118.477],[185.895,118.658],[186.602,118.953]]
    arm=junction(g,nodes[gate],ring,src,[0,2,4])
    cap(nodes,east,ring,2,east['rows'])
    set_rows(east,east['rows'],east['source'].removeprefix('field: '))
    arm(flight,4,door,flight['nodes'][1])
    flight['steps']=21
    arm(lower,0,banks([
        (187.474,118.757,187.591,117.882,18.993),
        (188.592,118.787,188.703,117.954,18.89),
        (189.918,118.906,190.023,118.068,18.757),
        (190.764,119.003,190.871,118.143,18.666),
        (191.64,119.12,191.76,118.28,18.57)]),red)
    cap(nodes,out,by['R44out']['junction'],3,banks([
        (191.64,119.12,191.76,118.28,18.57),
        (192.392,119.219,192.49,118.394,18.495),
        (193.29,119.338,193.40,118.482,18.414),
        (194.036,119.41,194.153,118.551,18.34),
        (194.552,119.465,194.704,118.602,18.286),
        (195.071,119.532,195.229,118.649,18.25)]))
    set_rows(out,out['rows'],src)
    pole_turn(g,nodes,by)


def garden_door():
    # Rail, wall, top relative to the centre of the N202 apron.
    # The first eight rows admit a plan fit. Farther up, the profile
    # is conditioned on the rail and wall, with the ends in shadow.
    cuts=[
        (-.602,.911,-.595,1.801,.119),
        (-.846,.931,-.833,1.801,.239),
        (-1.091,.951,-1.064,1.821,.351),
        (-1.345,.971,-1.322,1.811,.476),
        (-1.593,.991,-1.57,1.811,.596),
        (-1.841,1.001,-1.821,1.821,.710),
        (-2.077,1.011,-2.05,1.821,.831),
        (-2.326,1.021,-2.299,1.831,.952),
        (-2.55,1.011,-2.55,1.831,1.077),
        (-2.79,1.001,-2.79,1.841,1.180),
        (-3.04,.991,-3.04,1.851,1.282),
        (-3.29,.981,-3.29,1.851,1.404),
        (-3.53,.971,-3.53,1.841,1.533),
        (-3.78,.951,-3.78,1.831,1.649),
        (-4.02,.941,-4.02,1.801,1.766),
        (-4.27,.931,-4.27,1.781,1.874),
        (-4.51,.921,-4.51,1.781,1.981),
        (-4.76,.911,-4.76,1.781,2.104),
        (-5.00,.901,-5.00,1.791,2.214),
        (-5.25,.891,-5.25,1.831,2.346),
        (-5.49,.881,-5.49,1.851,2.469)]
    # Rotate the entire apron and flight together. Facing the lane in
    # both directions gives a different yaw from the old south passage.
    def xy(u,v):
        t=np.radians(11.5)
        return [186.38+u*np.cos(t)-v*np.sin(t),117.98+u*np.sin(t)+v*np.cos(t)]
    rows=[s(xy(-.55,.831),xy(.32,1.601),19.05)]
    for a,b,c,d,h in cuts:
        rows.append(s(xy(a,b),xy(c,d),19.05+h,1))
    return rows+[s(xy(-5.71,.871),xy(-5.78,1.851),rows[-1][2])]


def pole_turn(g,nodes,by):
    # N203/204 meet the road by the pole at the crest. There is no
    # second T-junction halfway down, above the black N225 pavement.
    north,south=by['road45:0'],by['road45:1']
    transition=[203.51,112.01,14.84]
    relocate(g,nodes,north['nodes'][1],transition)
    src='N203/204/206 and N225 + GSI 2201 / upper grade estimated'
    r=north['rows'][6]
    run=banks([(*r[3:7],r[2]),(202.407,116.223,201.324,115.758,16.201),
               (202.936,114.803,201.919,114.405,15.667),
               (203.565,113.199,202.561,112.82,15.176),
               (204.05,112.203,202.97,111.817,14.84)])
    set_rows(north,north['rows'][:6]+run,src)
    north['keep_sections']=True
    rows=south['rows']
    lo=next(i for i,r in enumerate(rows) if r[1]<110.56)
    marks=[s([204.135,111.897],[203.061,111.533],14.748),
           s([204.234,111.453],[203.152,111.133],14.61),
           s([204.32,110.74],[203.26,110.5],14.42)]
    for row,z in zip(rows[lo:lo+4],[14.328,14.175,14.155,13.995],strict=True):
        row[2]=z
    set_rows(south,[run[-1]]+marks+rows[lo:],src+' + N224 black repair')
    south['keep_sections']=True
