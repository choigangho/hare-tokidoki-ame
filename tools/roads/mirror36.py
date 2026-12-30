"""Photo cuts on the tiled alley and the lower stairs by the mirror."""
import numpy as np
from scipy.interpolate import PchipInterpolator
from field import section
from west_turn import set_rows


def fit(edges):
    by={e['id']:e for e in edges}
    if 'shrine-elbow' not in by:return
    stair=by['LN004']
    lane=by['LN055:1']

    # N036 and N037. Listed uphill, west lip to east lip. The pole
    # hides the east end. Only the visible portion constrains the width.
    # The vertical face excludes the small rise across the tread.
    lips=[
        (303.360,246.425,304.432,246.719,23.258,0.198),
        (303.320,246.749,304.371,247.042,23.483,0.200),
        (303.259,247.071,304.316,247.378,23.708,0.210),
        (303.182,247.402,304.246,247.727,23.926,0.218),
        (303.101,247.784,304.168,248.112,24.144,0.218),
        (302.970,248.164,304.053,248.498,24.370,0.213),
        (302.795,248.538,303.908,248.883,24.609,0.217),
    ]
    # Above the drain the bright bands are only candidates. Distinguish
    # the longer landing from the short treads and keep the GSI turn.
    upper=[
        (302.656,248.915,303.779,249.206,24.609),
        (302.535,249.102,303.681,249.441,24.694),
        (302.447,249.266,303.592,249.644,24.914),
        (302.342,249.461,303.500,249.873,24.928),
        (302.247,249.653,303.430,250.110,25.048),
        (302.141,249.872,303.360,250.313,25.084),
        (302.044,250.064,303.303,250.572,25.201),
        (301.941,250.265,303.235,250.821,25.306),
        (301.863,250.417,303.179,251.010,25.429),
        (301.704,250.739,303.059,251.401,25.652),
        (301.531,251.099,302.956,251.832,25.872),
    ]
    before=stair['rows']
    steps=[]
    for a,b,c,d,z,h in lips:
        steps.append(section([c,d],[a,b],round(z-h,3),1))
    for j,(a,b,c,d,z) in enumerate(upper):
        steps.append(section([c,d],[a,b],z,int(j in (1,3,5,8,9,10))))
    # For descent each row is at the foot of the vertical face.
    # At the last measured step the ramp starts on the landing.
    old=before[:25]
    corner=by['shrine-elbow']['junction']
    corner[6:10]=[[303.275,245.957],[303.354,246.101],
                  [303.389,246.218],[304.487,246.522]]
    before[-2]=section(corner[9],corner[8],23.06)
    rows=old+steps[::-1]+[section([304.455,246.610],[303.369,246.318],23.06)]+before[-2:]
    set_rows(stair,rows,'N022 upper ties / N036 N037 seven lips / upper flight and hidden side estimated')
    faces=[round(abs(r[2]-rows[i-1][2]),3) if r[7] else 0. for i,r in enumerate(rows)]
    for i,lip in enumerate(lips):
        assert abs(rows[42-i][2]+lip[5]-lip[4])<.001
        faces[42-i]=lip[5]
    stair['riser_m']=faces

    # N040 towards N037, then N036 looking back. Follow the line of
    # paving inside the drains, keeping the flare into the mirror corner.
    cuts=[
        (304.772,228.105,306.321,228.555,22.602),
        (304.611,229.618,305.908,229.982,22.624),
        (304.233,231.183,305.471,231.517,22.649),
        (303.833,232.876,304.941,233.164,22.685),
        (303.491,234.414,304.455,234.646,22.727),
        (303.049,235.839,304.007,236.041,22.785),
        (302.597,237.039,303.631,237.201,22.847),
        (302.392,237.994,303.574,238.086,22.889),
        (302.447,238.899,303.583,238.881,22.915),
        (302.531,239.769,303.626,239.651,22.933),
        (302.651,240.601,303.712,240.459,22.948),
        (302.816,241.524,303.886,241.356,22.966),
        (302.916,242.316,304.060,242.084,22.983),
        (302.993,243.185,304.314,242.895,23.003),
        (303.067,243.977,304.596,243.643,23.021),
        (303.139,244.698,304.932,244.422,23.038),
        (303.191,245.192,305.234,245.108,23.052),
    ]
    first,last=lane['rows'][0],lane['rows'][-2]
    def end(p):return [*p[3:7],p[2]]
    station=np.array([end(first),*cuts,end(last)])
    u=station[:,[1,3]].mean(axis=1)
    f=PchipInterpolator(u,station,axis=0)
    paving=[first]
    for a,b in zip(u,u[1:]):
        for t in np.linspace(a,b,int(np.ceil((b-a)/.36))+1)[1:]:
            x,y,r,s,h=f(t)
            p=section([x,y],[r,s],h)
            # Ease out the off-centre guide at the existing junction.
            p[0]=round(p[0]-.083*max(0,1-(t-u[0])/1.6)**2,3)
            paving.append(p)
    set_rows(lane,paving[:-1]+lane['rows'][-2:],
             'N036 N037 N040 tiles around stone drain and shed / gutters and heights estimated')
