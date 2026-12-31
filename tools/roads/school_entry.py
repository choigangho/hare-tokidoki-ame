"""N107–103 forecourt and the two distinct paths seen at N091."""
import numpy as np
from arcade_end import junction,reverse
from field import section
from locked import constants


# Gate-local coordinates shared by the upper and lower landings.
# Stone left/right, their separate distances along the climb, and elevation.
# 1–10 have toes, 11–16 upper lines. N044 looks down across the
# upper stones. The 21st extends under the rail bend. Both ends of
# the 22nd are uncertain. The 30-rise count and scale remain estimates.
STONE=[
    (-1.999, 2.462, -14.905, -14.911, 19.000),
    (-1.964, 2.408, -14.576, -14.560, 19.154),
    (-1.945, 2.375, -14.251, -14.210, 19.313),
    (-1.943, 2.366, -13.876, -13.856, 19.470),
    (-1.951, 2.367, -13.523, -13.523, 19.626),
    (-1.962, 2.371, -13.146, -13.165, 19.800),
    (-1.972, 2.375, -12.773, -12.787, 19.973),
    (-1.976, 2.378, -12.395, -12.405, 20.145),
    (-1.973, 2.374, -12.021, -12.029, 20.305),
    (-1.967, 2.360, -11.656, -11.661, 20.470),
    (-1.960, 2.338, -11.295, -11.296, 20.646),
    (-1.951, 2.309, -10.938, -10.937, 20.826),
    (-1.941, 2.281, -10.586, -10.583, 21.009),
    (-1.929, 2.257, -10.238, -10.234, 21.197),
    (-1.913, 2.239, -9.893, -9.889, 21.387),
    (-1.894, 2.227, -9.551, -9.547, 21.581),
    (-1.873, 2.219, -9.220, -9.232, 21.779),
    (-1.851, 2.202, -8.891, -8.918, 21.980),
    (-1.842, 2.154, -8.569, -8.613, 22.182),
    (-1.854, 2.111, -8.247, -8.307, 22.385),
    (-1.879, 2.043, -7.920, -8.023, 22.553),
    (-1.860, 2.011, -7.290, -7.393, 22.781),
    (-1.839, 1.982, -7.008, -7.118, 22.966),
    (-1.807, 1.943, -6.688, -6.853, 23.145),
    (-1.783, 1.922, -6.380, -6.511, 23.320),
    (-1.748, 1.883, -6.084, -6.203, 23.494),
    (-1.709, 1.847, -5.814, -5.913, 23.668),
    (-1.672, 1.816, -5.514, -5.636, 23.842),
    (-1.634, 1.797, -5.224, -5.344, 24.015),
    (-1.621, 1.790, -4.951, -5.040, 24.190),
]


def school_xy(a,b):
    return np.round([274.202,195.8375]+np.array([a,b])@np.array(
                    [[.9375,.3481],[-.3481,.9375]]),3)


def school_profile():
    # The concrete slope pinches against the upper tree. Its outside
    # boundary is hidden near the post. Do not add this width to the steps.
    garden=[(-15.23,-3.25),(-14.91,-3.39),(-13.90,-3.87),(-12.77,-4.01),
            (-12.04,-4.07),(-11.20,-4.15),(-10.38,-3.99),(-9.49,-3.69),
            (-8.05,-3.10),(-7.16,-2.82),(-5.69,-2.67),(-4.67,-2.60)]
    rows=[]
    fractions=[]
    for l,r,u,v,z in [(-2.01,2.51,-15.23,-15.23,18.85),*STONE]:
        bank=np.interp(u,*zip(*garden))
        t=(l-bank)/(r-bank)
        start=school_xy(bank,u+(v-u)*(bank-l)/(r-l))
        end=school_xy(r,v)
        center=(school_xy(l,u)+end)/2
        rows.append(section(start,end,z,int(bool(rows)),center))
        fractions.append(round(t,6))
    rows.append(section(school_xy(-2.60,-4.79),school_xy(2.12,-4.79),
                        24.19,center=school_xy(.19,-4.79)))
    # The lower junction inserts a guide before the entrance section.
    return rows,dict(first=2,last=1+len(STONE),side='left',fractions=fractions)


def entry(g):
    by={e['id']:e for e in g.edges}
    stairs=by['school-stair']
    front=by['front']
    south=by['LN051']
    east=by['LN062']
    src='N103/107 steps, inclined apron and gate posts + N096/091 shrine_lane (estimated ties)'
    side=constants('shrine_lane',{'AT','U','N'})
    def xy(s,d):
        return np.round(side['AT']+s*np.array(side['U'])+d*np.array(side['N']),3).tolist()
    def lane(s,north,south,z):
        return section(xy(s,north),xy(s,south),z)
    rows,strip=school_profile()
    # Move the upper tie in place so unrelated branches retain node IDs.
    stop=stairs['nodes'][1]
    old=tuple(np.round(stairs['rows'][-1][:2],3))
    new=tuple(rows[-1][:2])
    assert g.nodes[old][0]==stop and new not in g.nodes
    del g.nodes[old]
    g.nodes[new]=[stop,rows[-1][2]]
    stairs.update(rows=rows,steps=len(STONE),paved_strip=strip)
    approach=stairs['rows'][0]
    lip=approach[3:5],approach[5:7]
    mouth=section([282.98,182.524],[283.577,181.213],18.85)
    lower=[r for r in south['rows'] if r[1]<179.42]
    foot=reverse(lower.pop())
    # N103 h270: paving extends around the post to the school fence.
    ring=[*lip,mouth[3:5],mouth[5:7],foot[3:5],foot[5:7],
          *[school_xy(a,b).tolist() for a,b in [
              (-2.46,-16.82),(-2.57,-16.24),(-2.48,-15.78),
              (-2.54,-15.53),(-2.91,-15.38),(-3.23,-15.36)]]]
    arm=junction(g,(*school_xy(1.04,-16.08),18.85),ring,src,[0,2,4])
    arm(stairs,0,rows[1:],stop)
    stairs['source']='field: N103/107/110 uphill + N044 down, 30 rises and blind ends estimated'
    stairs['rows'][1][:2]=approach[:2]
    arm(south,4,[reverse(r) for r in lower[::-1]],south['nodes'][0])
    # N103: the fence turns tightly inside a continuous downhill road.
    # Follow its shortened run, reserving the old level at both ends.
    rows=south['rows'][1:11]
    # N103 looks straight down the paved approach. The first sample
    # after the plaza was displaced 52 cm towards the fence.
    for row in rows[1:5]:
        row[:2]=np.round((np.array(row[3:5])+row[5:7])/2,3).tolist()
    left=np.array(rows)[:,3:5]
    run=np.cumsum(np.linalg.norm(np.diff(left,axis=0),axis=1))
    for row,d in zip(rows[1:-1],run[:-1],strict=True):
        row[2]=round(float(rows[0][2]+(rows[-1][2]-rows[0][2])*d/run[-1]),3)
    front.update(kind="비탈",steps=0)
    # Turn the former diagonal connector into the east mouth of the
    # plaza. Rejoin at a full cross section before the house entrance.
    mid=lane(5.40,1.848,.518,19.228)
    stop=g.node(mid[:2],mid[2])[0]
    # Separate the paved channel on the right from the house apron.
    # The left side at N096 is obscured by plants below the stone wall.
    reveal=[lane(*cut) for cut in [
        (-1.06,2.039,.780,18.889),(-.78,2.046,.898,18.917),
        (-.48,2.048,.960,18.945),(-.14,2.046,.98,18.978),
        (.45,2.025,.95,19.025),(1.08,2.009,.893,19.068),
        (1.81,1.984,.86,19.091),(2.24,1.965,.842,19.104),
        (2.67,1.951,.809,19.133),(2.93,1.940,.73,19.148),
        (3.23,1.925,.612,19.158),(3.60,1.916,.53,19.171),
        (4.10,1.906,.546,19.187),(4.63,1.885,.522,19.207)]]
    arm(front,2,reveal+[mid],stop)
    from east_elbows import follow_bend
    follow_bend(front['rows'][1:])

    # N091 faces the first flight. N086 sees a separate raised sill on
    # the far side of the short landing. N081 sees the lower flight in profile.
    west=lane(9.54,1.872,.378,19.426)
    ring=[xy(10.47,1.885),xy(10.47,1.071),xy(10.47,.978),xy(10.47,-.173),
          west[5:7],west[3:5]]
    fork=junction(g,(*xy(9.99,.902),19.426),ring,src)
    gate=dict(id='LN062:gate',kind='계단',steps=6,layer=0)
    back=dict(id='LN062:west',kind='비탈',steps=0,layer=0)
    g.edges.extend([gate,back])
    tail=[section(xy(a,b),xy(c,d),h,1) for a,b,c,d,h in [
        (10.670,1.865,10.712,1.080,19.607),
        (10.971,1.926,10.994,1.100,19.787),
        (11.292,1.935,11.312,1.119,19.965),
        (11.571,1.870,11.586,1.136,20.154),
        (11.810,1.789,11.825,1.141,20.357)]]
    tail.extend(lane(s,n,d,20.357) for s,n,d in [
        (11.97,1.873,1.162),(12.138,2.038,1.188),
        (12.264,2.178,1.241),(12.385,2.232,1.322)])
    tail.append(section(xy(12.508,2.236),xy(12.558,1.416),20.554,1))
    tail.append(lane(12.89,2.252,1.456,20.554))
    fork(gate,0,tail,g.node(tail[-1][:2],tail[-1][2])[0])
    gate['source']='field: N091/086/081 five noses + gate sill, local scale and tie estimated'
    approach=[lane(*cut) for cut in [
        (9.21,1.864,.433,19.404),(8.82,1.851,.492,19.368),
        (8.47,1.838,.535,19.348),(8.08,1.824,.554,19.327),
        (7.63,1.813,.561,19.311),(7.13,1.806,.548,19.284),
        (6.58,1.814,.527,19.26),(6.,1.825,.516,19.244)]]
    fork(back,4,[reverse(row) for row in approach+[mid]],stop)
    outer=[reverse(r) for r in reversed(east['rows']) if r[0]>300.2]
    tail=[lane(*cut) for cut in [
        (10.93,1.012,-.220,19.429),(11.80,1.073,-.248,19.439),
        (12.60,1.126,-.227,19.447),(13.45,1.182,-.183,19.466),
        (14.70,1.221,-.169,19.49)]]
    # N081 turns around a projecting stone foundation. Its back is
    # obscured. Blend back to the GSI turn before the N077 approach.
    for a,b,c,d,z in [
        (15.47,1.220,15.15,-.205,19.510),(16.08,1.159,15.765,-.369,19.52),
        (16.78,.933,16.55,-.721,19.47),(17.32,.626,16.98,-.976,19.43),
        (17.79,.295,17.438,-1.194,19.41),(18.27,-.01,17.876,-1.362,19.39)]:
        tail.append(section(xy(a,b),xy(c,d),z))
    east.update(steps=0,kind='비탈')
    fork(east,2,tail+outer[4:],east['nodes'][0])
