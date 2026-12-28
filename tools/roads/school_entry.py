"""N107–103 forecourt and the two distinct paths seen at N091."""
import numpy as np
from arcade_end import junction,reverse
from field import section
from locked import constants


def entry(g):
    by={e['id']:e for e in g.edges}
    stairs=by['school-stair']
    front=by['front']
    south=by['LN051']
    east=by['LN062']
    src='N103/107 school_front + N096/091 shrine_lane (estimated ties)'
    # The stair is stone across 4.80 m. Extend only the left margin for
    # the adjacent concrete plane. Do not move the measured stone nosings.
    school=constants('school_front',{'SIDE','UP','RUN','LEFT','SLOPE','RIGHT','COUNT'})
    width=school['LEFT']-school['SLOPE']
    for r in stairs['rows']:
        r[3:5]=(np.array(r[3:5])-width*np.array(school['SIDE'])).tolist()
    stairs['paved_strip']=dict(first=2,last=1+school['COUNT'],side='left',
                              fraction=width/(school['RIGHT']-school['SLOPE']))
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
    # The old 15cm guide in front of the first nose made the concrete
    # strip climb a full rise in less than half a tread. Start it one
    # pitch below that nose. Leave every stone and the upper court fixed.
    up=np.asarray(school['UP'])
    nose=stairs['rows'][1]
    lip=[np.round(nose[i:i+2]-school['RUN']*up,3).tolist() for i in (3,5)]
    mouth=lane(-1.45)
    lower=[r for r in south['rows'] if r[1]<179.42]
    foot=reverse(lower.pop())
    # N103 h270: paving extends around the post to the school fence.
    ring=[*lip,mouth[3:5],mouth[5:7],foot[3:5],foot[5:7],
          [278.37,180.35],[278.11,180.93],[277.91,181.13],
          [277.55,181.14],[276.39,180.78],[275.81,180.56]]
    arm=junction(g,(280.54,182.26,18.85),ring,src,[0,2,4])
    arm(stairs,0,stairs['rows'][1:],stairs['nodes'][1])
    # Aim at the stone steps, not the midpoint of stone + concrete.
    # Bisect the turn from the forecourt into the first two risers.
    stairs['rows'][1][:2]=np.round(nose[:2]-school['RUN']*up,3).tolist()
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
