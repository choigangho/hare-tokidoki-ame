"""N098 in the corrected WestViews frame; see main's school_turn.py."""
import numpy as np
from arcade_end import junction, reverse
from field import section, replace


def connect(g):
    by={e['id']:e for e in g.edges}
    if 'road15:school' not in by:return
    road,lower,side,upper,door,west,south,tail=[by[k] for k in
        ('road15:school','LN114-lower','join18','LN114','LN042','LN053-outer','road40:1','road40:0')]
    g.edges.remove(by['road15:0'])
    g.omit.append(['road15:0','N098 양쪽 계단과 운동장 입구의 공통 포장으로 통합'])
    source='N098 h090/180/225/270, WestViews and school_turn / margins estimated'
    # The two mouths are separated by the retaining corner. H225:
    # the long flight enters at an angle to the field lane.
    foot=junction(g,[174.80,182.10,27.80],[
        [174.74,183.41],[176.71,183.38],[177.22,180.12],[174.28,179.48],
        [174.13,180.59],[173.41,181.50],[172.99,182.10],[174.31,182.82]],source)
    street=[section((174.64,184.27),(176.82,184.13),27.78),
            section((174.39,185.21),(176.97,185.10),27.76),
            section((174.25,186.32),(177.06,186.22),27.73),
            section((174.32,187.62),(177.29,187.55),27.69)]
    foot(road,0,street+[r for r in road['rows'] if r[1]>188.20],road['nodes'][1])
    seam=section((174.526,176.79),(178.11,177.44),27.28)
    tail['rows']=[r for r in tail['rows'] if r[1]<173.4]+[
        section((174.867,174.40),(178.37,174.68),27.22),
        section((174.575,175.64),(178.23,176.08),27.25),seam]
    tail['nodes'][1]=g.node(seam[:2],seam[2])[0]
    foot(south,2,[section((177.54,179.23),(174.52,178.69),27.60),
                  section((177.86,178.34),(174.50,177.77),27.42),
                  reverse(seam)],tail['nodes'][1])
    # N098 h090/135. The seam under the tin sheet continues past
    # the upper pair. The previous immediate S at x=169 was too early.
    outer=[r for r in west['rows'] if r[0]<160.85]
    for a,b,c,d,h in [(160.715,173.12,161.458,172.236,30.536),
                      (161.16,173.75,161.87,172.92,30.487),
                      (161.65,174.33,162.288,173.56,30.418),
                      (162.313,174.855,162.843,174.123,30.337),
                      (163.111,175.486,163.539,174.74,30.256),
                      (163.974,176.138,164.41,175.391,30.16),
                      (164.816,176.769,165.316,176.002,30.039),
                      (165.586,177.275,166.089,176.65,29.92),
                      (166.55,177.87,167.039,177.194,29.736),
                      (167.314,178.32,167.762,177.63,29.60),
                      (168.02,178.731,168.298,177.938,29.505),
                      (168.51,179.033,168.871,178.239,29.411),
                      (169.075,179.352,169.50,178.57,29.298),
                      (169.534,179.59,169.968,178.78,29.219),
                      (170.08,179.87,170.515,179.023,29.119)]:
        outer.append(section((a,b),(c,d),h))
    tip=section((170.540,179.997),(170.881,179.217),29.046)
    west['nodes'][1]=g.node(tip[:2],tip[2])[0]
    replace(west,outer+[tip],'N098 sheet and wall, west return after x=166 inferred')
    west['keep_sections']=True
    # Cross the grate to a shallow toe. The broad seventh tread not
    # only runs further but climbs another 6 cm before the next face.
    run=[section((a,b),(c,d),z,1) for a,b,c,d,z in [
        (173.909,180.467,173.380,181.299,27.892),
        (173.644,180.332,173.168,181.178,28.011),
        (173.403,180.273,172.936,181.092,28.119),
        (173.156,180.176,172.724,180.981,28.252),
        (172.896,180.131,172.478,180.848,28.371),
        (172.662,180.018,172.314,180.753,28.511),
        (172.415,179.918,172.095,180.639,28.612),
        (171.600,179.594,171.258,180.291,28.823),
        (171.244,179.432,170.858,180.098,28.979)]]
    foot(side,4,run+[reverse(tip)],west['nodes'][1])
    side.update(steps=len(run),source='field: N098 side stair, partial toes and scale estimated',
                riser_m=[0,0,.092,.112,.104,.127,.119,.132,.095,.150,.145,0])

    # Joint fit of the N098 and N067 views. Ascending order, with
    # the face height distinct from the change in ground elevation.
    fronts=[
        (172.997,182.379,174.458,183.091,27.922,.121),
        (172.887,182.648,174.563,183.482,28.073,.126),
        (172.737,182.905,174.468,183.753,28.204,.114),
        (172.532,183.162,174.385,183.966,28.348,.123),
        (172.433,183.457,174.287,184.247,28.505,.145),
        (171.604,184.961,173.642,185.740,29.024,.131),
        (171.484,185.315,173.548,186.008,29.188,.149),
        (171.283,185.678,173.313,186.382,29.372,.167),
        (170.506,187.214,172.485,187.996,29.867,.163),
        (170.438,187.417,172.370,188.255,30.026,.146),
        (170.321,187.652,172.233,188.538,30.200,.164),
        (169.738,189.019,171.648,189.922,30.677,.175),
        (169.585,189.308,171.511,190.224,30.862,.171),
        (169.484,189.592,171.418,190.488,31.064,.183),
        (169.335,189.862,171.277,190.748,31.265,.181),
        (169.242,190.157,171.095,190.980,31.469,.185)]
    run=[]
    faces=[0,0]
    for i,(x,y,u,v,h,f) in enumerate(fronts):
        if i in (5,8,11):
            # Follow the inclined deck up to the start of the next flight.
            q=.78
            cut=(1-q)*np.array(fronts[i-1][:4])+q*np.array([x,y,u,v])
            run.append(section(cut[:2],cut[2:],(1-q)*fronts[i-1][4]+q*(h-f)))
            faces.append(0)
        run.append(section((x,y),(u,v),h,1))
        faces.append(f)

    # The joints cut into the lower five stone fronts at different
    # positions. Sample on the top surface, not the ground plane.
    lower['nose_cuts']={
        '2':[[173.284,182.544],[173.58,182.673],[173.662,182.724],[173.897,182.84],[173.978,182.894],[174.078,182.906],[174.301,183.008]],
        '3':[[173.204,182.789],[173.549,182.969],[173.654,183.011],[173.722,183.037],[174.096,183.22],[174.309,183.327],[174.497,183.416]],
        '4':[[172.915,182.983],[173.244,183.169],[173.365,183.235],[173.622,183.342],[173.954,183.463],[174.261,183.614]],
        '5':[[172.809,183.326],[172.915,183.397],[173.384,183.534],[173.687,183.679],[174.103,183.816]],
        '6':[[172.913,183.7],[173.287,183.835],[173.458,183.87],[173.573,183.954],[174.013,184.112]],
    }

    # The square lamp locates the side door. It opens onto a short
    # level strip before the last sloping landing.
    lip=section((168.945,190.761),(170.813,191.514),31.469)
    at=g.node(lip[:2],lip[2])[0]
    foot(lower,6,run+[lip],at)
    lower.update(steps=16,riser_m=faces+[0],source='field: N098 / N067 joint fit, scale and tilted landings estimated')
    step=section(run[-1][3:5],lip[3:5],31.469)
    end=section((168.828,189.963),(168.544,190.58),31.469)
    door['nodes']=[at,g.node(end[:2],end[2])[0]]
    door.update(shared_start=True,keep_sections=True,rows=[
        section((170.04,190.841),(169.738,191.385),31.469,center=lip[:2]),step,end],
        estimated=True,source='field: N067 side door beyond lamp, depth estimated')

    # The descending six are the reverse view of noses 17 to 22.
    # A lower contrast band beyond the turn belongs to LN023.
    high=[section((169.609,193.625),(167.918,192.820),32.94)]
    faces=[0,0]
    for x,y,u,v,h,f in [
            (168.006,192.641,169.691,193.448,32.886,.147),
            (168.100,192.493,169.808,193.292,32.728,.157),
            (168.203,192.306,169.941,193.097,32.560,.160),
            (168.282,192.066,170.044,192.832,32.387,.177),
            (168.404,191.823,170.191,192.562,32.194,.179),
            (168.515,191.555,170.339,192.310,32.000,.209)]:
        high.append(section((u,v),(x,y),h-f,1))
        faces.append(f)
    upper['nodes'][1]=at
    replace(upper,high+[reverse(lip)],'N067 h045/090/135 and N098 uphill, six faces; scale estimated')
    upper['riser_m']=faces+[0]
