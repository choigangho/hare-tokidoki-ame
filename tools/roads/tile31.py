"""N030–036. Opposing stair arms above the continuous tiled walk."""
import numpy as np
from scipy.interpolate import PchipInterpolator
from arcade_end import junction
from east_passage import cap
from field import section
from west_turn import set_rows


# Increasing station follows the GSI 2221 tangent east, with north offsets.
axis=np.array([[.963,.270],[-.270,.963]])
axis/=np.linalg.norm(axis[0])


def point(u,v):
    return np.round(np.array([329.84,253.54])+[u,v]@axis,3).tolist()


def row(a,b,c,d,z,step=0):
    return section(point(a,b),point(c,d),z,step)


def paving(cuts):
    # Interpolate the two margins independently. Retain each measured cut.
    stations=np.array(cuts)
    u=stations[:,0]
    path=PchipInterpolator(-u,stations[:,1:],axis=0)
    out=[]
    for a,b in zip(u,u[1:]):
        for x in np.linspace(a,b,int(np.ceil((a-b)/.36))+1)[1:-1]:
            l,r,z=path(-x)
            out.append(row(x,l,x,r,z))
        l,r,z=path(-b)
        out.append(row(b,l,b,r,z))
    return out


def fit(g,nodes):
    main=next((e for e in g.edges if e['id']=='LN025'),None)
    if not main or 'N028 tiles' not in main['source']:return

    def node(p):
        i=g.node(p[:2],p[2])[0]
        assert i==len(nodes)
        nodes.append(p[:3])
        return i

    def add(k,kind='계단'):
        e=dict(id='tile31:'+k,kind=kind,steps=0,layer=0)
        g.edges.append(e)
        return e

    def face(e,profile):
        heights=[0.]*len(e['rows'])
        for i,p in enumerate(profile,2):heights[i]=p[5]
        e['riser_m']=heights

    east,west,lane=add('east'),add('west'),add('walk','골목')
    entrance,gate=add('door'),add('end')
    # Each lip stores both ends, its upper elevation and the face alone.
    # The first thin line in each arm could be a paving joint.
    east_stones=[
        (1.366,1.377,1.372,0.694,23.213,0.033),
        (1.641,1.399,1.686,0.716,23.335,0.120),
        (1.908,1.421,1.966,0.730,23.446,0.108),
        (2.176,1.406,2.238,0.754,23.570,0.123),
        (2.472,1.399,2.539,0.743,23.684,0.112),
        (2.800,1.395,2.862,0.748,23.808,0.122),
        (3.127,1.405,3.180,0.744,23.937,0.127),
        (3.440,1.424,3.489,0.734,24.057,0.114),
        (3.730,1.423,3.778,0.731,24.176,0.118),
        (3.989,1.441,4.033,0.731,24.293,0.110),
        (4.216,1.450,4.257,0.706,24.391,0.093),
    ]
    west_stones=[
        (-0.242,0.615,-0.237,1.529,23.256,0.068),
        (-0.526,0.618,-0.498,1.529,23.385,0.126),
        (-0.761,0.628,-0.744,1.558,23.506,0.121),
        (-1.217,0.665,-1.301,1.640,23.643,0.137),
        (-1.514,0.675,-1.559,1.702,23.792,0.149),
        (-1.793,0.685,-1.813,1.723,23.947,0.145),
        (-1.994,0.661,-2.082,1.694,24.101,0.133),
        (-2.205,0.631,-2.248,1.679,24.251,0.130),
        (-2.428,0.621,-2.425,1.681,24.403,0.126),
        (-2.650,0.598,-2.630,1.687,24.558,0.146),
        (-2.806,0.561,-2.801,1.714,24.694,0.114),
        (-2.946,0.558,-2.941,1.799,24.830,0.116),
    ]
    threshold=[
        (5.601,1.534,6.555,1.545,24.574,0.114),
        (5.708,1.902,6.460,1.902,24.699,0.099),
        (5.720,2.223,6.530,2.229,24.839,0.083),
    ]
    terminal=[
        (14.074,0.941,14.076,0.110,24.440,0.131),
        (14.364,0.930,14.375,0.075,24.626,0.166),
        (14.620,1.031,14.611,0.166,24.775,0.134),
    ]
    east_walk=[
        (6.790,-0.737,0.650,23.176),
        (6.350,-0.701,0.622,23.186),
        (5.913,-0.684,0.593,23.196),
        (5.460,-0.705,0.567,23.207),
        (5.020,-0.772,0.551,23.220),
        (4.450,-0.881,0.540,23.236),
        (3.740,-0.852,0.550,23.242),
        (2.990,-0.743,0.602,23.234),
        (2.220,-0.642,0.642,23.214),
        (1.690,-0.550,0.619,23.194),
        (1.220,-0.478,0.594,23.180),
    ]
    west_walk=[
        (-0.064,-0.474,0.509,23.180),
        (-1.150,-0.405,0.534,23.210),
        (-2.420,-0.425,0.529,23.264),
        (-3.220,-0.462,0.473,23.289),
        (-4.260,-0.422,0.550,23.309),
        (-5.780,-0.420,0.770,23.334),
        (-7.690,-0.481,0.740,23.361),
        (-9.080,-0.476,0.636,23.369),
        (-10.580,-0.466,0.554,23.351),
        (-12.390,-0.543,0.559,23.312),
        (-13.890,-0.612,0.556,23.272),
        (-15.100,-0.661,0.550,23.242),
        (-16.000,-0.691,0.518,23.218),
        (-16.952,-0.669,0.478,23.194),
    ]

    west_turn=[
        (-16.952,-0.669,0.478,23.194),
        (-18.310,-0.733,0.467,23.192),
        (-19.640,-0.824,0.430,23.195),
        (-21.440,-0.910,0.405,23.192),
        (-22.770,-0.954,0.426,23.173),
        (-23.700,-0.943,0.443,23.136),
        (-24.580,-0.720,0.430,23.060),
    ]

    def flight(data):
        return [row(a,b,c,d,h,1) for a,b,c,d,h,_ in data]

    center=point(.596,.296)+[23.18]
    foot=node(center)
    stop=main['nodes'][1]
    end=main['rows'][-1]
    ring=[point(u,v) for u,v in [
        (1.22,1.798),(1.22,.684),(1.22,.594),(1.22,-.478),
        (-.064,-.475),(-.064,.508),(-.064,.62),(-.064,1.573)]]
    arm=junction(g,center,ring,'N030 N031 N032 split by stone wall / drain and hidden margins estimated')
    # Keep the tile fork, the shrine return and the original end node.
    main['nodes'][1]=foot
    cap(nodes,main,ring,2,main['rows'][:34]+paving(east_walk)[:-1])
    set_rows(main,main['rows'],'N023-026 N028 tiles / N030 N031 N032 wall and pole, slope estimated')
    arm(lane,4,paving(west_walk)[:-1]+[end],stop)

    # N035/036: allow the southern edge to flare in front of the
    # projecting window. Preserve the first paving cut at the mirror.
    turn=next(e for e in g.edges if e['id']=='shrine-elbow')
    mid=paving(west_turn)[:-1][::-1]
    old=turn['rows']
    set_rows(turn,old[:2]+[section(p[5:7],p[3:5],p[2]) for p in mid]+old[-1:],
             'N032-036 plot and corner window / blurred gutter and grade estimated')

    # The western flight has a long interval below the first rail post;
    # the uppermost three are short. Stop at the raised stone threshold.
    tail=flight(west_stones)+[
        row(-3.232,.55,-3.207,1.85,24.853),
        row(-3.491,.575,-3.465,1.916,24.878),
        row(-3.831,.606,-3.85,1.932,24.898)]
    arm(west,6,tail,node(tail[-1]))
    face(west,west_stones)

    # N030: a narrow ramp on the north side runs beside the treads.
    # Preserve the observed width of the nosings, rather than stretching
    # them across the full rise. The two end lips turn under the landing.
    margin=[1.78,1.806,1.816,1.843,1.856,1.869,1.884,1.897,1.90,1.883,1.881]
    span=[.355]
    tail=[]
    for (a,b,c,d,h,_),v in zip(east_stones,margin,strict=True):
        t=(v-b)/(b-d)
        tail.append(row(a+t*(a-c),v,c,d,h,1))
        span.append(round(t/(1+t),5))
    tail.extend([row(4.54,1.821,4.571,.762,24.418),
                 row(4.863,1.721,4.881,.795,24.432),
                 row(5.105,1.579,5.147,.836,24.444)])
    yard=point(6.076,1.145)+[24.46]
    hub=node(yard)
    edge=[point(u,v) for u,v in [
        (5.65,1.457),(6.583,1.457),(6.844,1.416),(6.844,.778),
        (5.351,.839),(5.351,1.509)]]
    top=junction(g,yard,edge,'N030 upper path, N028 end corner / heights and far width estimated')
    arm(east,0,tail,hub)
    cap(nodes,east,edge,4,east['rows'])
    face(east,east_stones)
    east['paved_strip']=dict(side='left',first=2,last=12,fractions=span)

    # Turn into the three inset stones. Continue separately to the
    # terminal stones seen end-on from N030 and side-on from N028.
    tail=flight(threshold)+[row(5.772,2.51,6.557,2.538,24.861)]
    top(entrance,0,tail,node(tail[-1]))
    face(entrance,threshold)
    join=[
        (7.22,1.384,.711,24.457),(7.76,1.327,.631,24.451),
        (8.42,1.226,.516,24.442),(9.03,1.126,.424,24.429),
        (9.83,1.013,.316,24.408),(10.49,.941,.221,24.385),
        (11.24,.888,.133,24.359),(12.13,.87,.078,24.342),
        (12.93,.89,.063,24.318),(13.715,.926,.086,24.309)]
    path=[row(a,b,a,c,z) for a,b,c,z in join]
    tail=path+flight(terminal)+[row(14.91,1.03,14.942,.197,24.784)]
    top(gate,2,tail,node(tail[-1]))
    gate['riser_m']=[0.]*(2+len(path))+[r[5] for r in terminal]+[0.]
    for e in (lane,east,west,entrance,gate):
        set_rows(e,e['rows'],e['source'].removeprefix('field: '))
