"""N107–103 forecourt and the two distinct paths seen at N091."""
import numpy as np
from arcade_end import junction,reverse
from field import section
from locked import constants


# Gate-local coordinates shared by the upper and lower landings.
# Stone left/right, their separate distances along the climb, and elevation.
# 1–10 have toes, 11–16 upper lines, 21/23 fragments. The other upper
# sections are conditional on the courtyard level and 28-rise hypothesis.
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
    (-1.873, 2.219, -9.212, -9.210, 21.779),
    (-1.851, 2.213, -8.874, -8.873, 21.980),
    (-1.829, 2.208, -8.536, -8.536, 22.182),
    (-1.808, 2.201, -8.195, -8.196, 22.385),
    (-1.788, 2.194, -7.849, -7.851, 22.591),
    (-1.770, 2.186, -7.155, -7.157, 22.801),
    (-1.754, 2.177, -6.789, -6.792, 23.015),
    (-1.738, 2.166, -6.418, -6.421, 23.235),
    (-1.725, 2.155, -6.046, -6.049, 23.462),
    (-1.713, 2.143, -5.678, -5.680, 23.698),
    (-1.703, 2.131, -5.316, -5.317, 23.942),
    (-1.694, 2.120, -4.960, -4.960, 24.190),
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
    side=constants('shrine_lane',{'AT','U','N','RISE_S','RISE_Z','SIDE_S','SOUTH','NORTH',
                                  'FOOT','GATE','LANDING'})
    def xy(s,d):
        return np.round(side['AT']+s*np.array(side['U'])+d*np.array(side['N']),3).tolist()
    def level(s):
        return round(float(np.interp(s,side['RISE_S'],side['RISE_Z'])),3)
    def lane(s):
        # The survey runs into the original house polygon by a few
        # centimetres at the eaves. Keep a continuous clear margin there.
        lo=max(.22 if 0<s<10 else -.7,np.interp(s,side['SIDE_S'],side['SOUTH']))
        hi=np.interp(s,side['SIDE_S'],side['NORTH'])
        return section(xy(s,hi),xy(s,lo),level(s))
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
    mouth=lane(-1.45)
    lower=[r for r in south['rows'] if r[1]<179.42]
    foot=reverse(lower.pop())
    # N103 h270: paving extends around the post to the school fence.
    ring=[*lip,mouth[3:5],mouth[5:7],foot[3:5],foot[5:7],
          *[school_xy(a,b).tolist() for a,b in [
              (-2.46,-16.82),(-2.57,-16.24),(-2.48,-15.78),
              (-2.54,-15.53),(-2.91,-15.38),(-3.23,-15.36)]]]
    arm=junction(g,(*school_xy(1.04,-16.08),18.85),ring,src,[0,2,4])
    arm(stairs,0,rows[1:],stop)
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
    mid=lane(5.4)
    stop=g.node(mid[:2],mid[2])[0]
    # N096: the apron recedes on the house side only. Round the ends
    # of that opening without following its midpoint into the doorway.
    from east_elbows import follow_bend
    reveal=[lane(s) for s in [-.5,0,1.5,2.7]]
    for u in np.linspace(0,1,13):
        d=.63-.41*u*u*(3-2*u)
        r=lane(2.78+.54*u)
        r[5:7]=xy(2.78+.54*u,d)
        reveal.append(r)
    arm(front,2,reveal+[lane(4.2),mid],stop)
    follow_bend(front['rows'][1:])

    # Five steps hug the stone bank and end at a gate. The lower bypass
    # continues towards N086 at grade, separated by a 16 cm curb.
    start=side['FOOT']-.28
    z=level(start)
    west=lane(9.54)
    ring=[xy(start,2.03),xy(start,1.08),xy(start,.92),xy(start,-.06),
          west[5:7],west[3:5]]
    fork=junction(g,(*xy(9.99,1.07),z),ring,src)
    # N091 045 level and -25: five risers, then a flat apron before
    # the gate sill. Fit visible edges using the local shrine_lane axes.
    flight=[(10.699,1.987,1.078,19.593),
            (11.016,1.996,1.089,19.768),
            (11.344,1.997,1.102,19.948),
            (11.675,1.971,1.115,20.127),
            (11.995,1.940,1.126,side['LANDING'])]
    gate=dict(id='LN062:gate',kind='계단',steps=len(flight),layer=0)
    back=dict(id='LN062:west',kind='비탈',steps=0,layer=0)
    g.edges.extend([gate,back])
    tail=[section(xy(s,left),xy(s,right),h,1) for s,left,right,h in flight]
    for s,d in [(12.16,1.983),(12.32,2.06),(12.51,2.21),(12.67,2.34),
                (12.84,2.40),(side['GATE']-.06,2.41)]:
        tail.append(section(xy(s,d),xy(s,1.08),side['LANDING']))
    fork(gate,0,tail,g.node(tail[-1][:2],side['LANDING'])[0])
    gate['source']+=' / N091 045 five lips, pose and heights estimated'
    fork(back,4,[reverse(lane(s)) for s in [8.2,6.75,5.4]],stop)
    outer=[reverse(r) for r in reversed(east['rows']) if r[0]>300.2]
    tail=[lane(s) for s in [10.93,11.8,12.6,13.45,14.7]]
    tail.extend([section((298.75,188.47),(299.06,187.27),19.51),
                 section((299.49,188.54),(299.68,187.39),19.52)])
    east.update(steps=0,kind='비탈')
    fork(east,2,tail+outer,east['nodes'][0])
