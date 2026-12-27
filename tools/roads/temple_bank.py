"""The upper path east of F130 is not the parallel F098 stairway."""
import numpy as np
from scipy.interpolate import CubicSpline, PchipInterpolator
from arcade_end import junction,reverse
from field import section


def hillside(g):
    by={e['id']:e for e in g.edges}
    if 'osm_308680085.0' not in by:
        return

    def node(row):
        return g.node(row[:2],row[2])[0]

    def extra(key,kind='골목'):
        e=dict(id=key,kind=kind,layer=0,steps=0)
        g.edges.append(e)
        return e

    # GSI has no paired edges on this path. Follow the terrace side
    # of the OSM turn. The DEM drops almost 5 m sideways across the
    # wall near y=247, then jumps up the other wall at y=273.
    # Each control stores centre xy, left/right half spans and elevation.
    control=np.array([
        [466.60,234.81,.913,.913,13.993],
        [470.50,236.67,.93,.95,14.14],
        [473.20,237.92,.96,.94,14.31],
        [475.75,238.98,.87,.88,14.38],
        [478.02,240.02,.86,.83,14.36],
        [480.39,241.44,.75,.81,14.28],
        [482.51,242.84,.68,.74,14.12],
        [484.23,244.03,.72,.78,13.96],
        [485.12,245.47,.70,.81,13.90],
        [485.31,247.91,.72,.74,13.99],
        [485.25,250.56,.61,.72,14.19],
        [484.72,253.19,.78,.81,14.39],
        [483.85,256.18,.82,.87,14.53],
        [482.95,258.86,.81,.82,14.69],
        [481.77,261.58,.73,.70,15.54],
        [480.92,264.11,.69,.65,16.57],
        [480.55,267.55,.68,.63,17.87],
        [480.35,269.95,.70,.63,18.54],
        [480.13,272.85,.69,.60,18.78],
        [479.76,275.42,.61,.75,18.90],
        [479.18,278.62,.58,.75,18.84],
        [478.89,280.51,.51,.70,18.62]])
    distance=np.r_[0,np.cumsum(np.linalg.norm(np.diff(control[:,:2],axis=0),axis=1))]
    curve=CubicSpline(distance,control[:,:2],bc_type='natural')
    spans=PchipInterpolator(distance,control[:,2:4])
    z=PchipInterpolator(distance,control[:,4])

    def station(s,h=None):
        c=curve(s)
        dx,dy=curve(s,1)
        normal=np.array([-dy,dx])/np.hypot(dx,dy)
        l,r=spans(s)
        return section(c+l*normal,c-r*normal,float(z(s)) if h is None else h,int(h is not None))

    # Estimate the uphill flight from the two shoulders. No direct
    # imagery in this slot. Keep the full bend clear at either end.
    lo,hi=distance[13],distance[17]
    rows=[station(s) for s in np.linspace(0,lo,74)[1:]]
    for h in np.linspace(z(lo),z(hi),25)[1:]:
        s=float(np.interp(h,control[13:18,4],distance[13:18]))
        rows.append(station(s,h))
    rows.extend(station(s) for s in np.linspace(hi,distance[-1],22)[1:])
    bank=by['osm_308680085.0']
    bank.update(rows=bank['rows'][:2]+rows,nodes=[bank['nodes'][0],node(rows[-1])],
                steps=24,source='field: F130 to F090 / OSM 308680085, DEM1 terrace shoulders / interior estimated')

    # The western approach retains the F103 side lip and the two
    # individual corner heights there. The descent begins after the turn.
    west=by['osm_403816087.0:0']
    west['rows']=[r for r in west['rows'] if r[0]<474.3]
    for r in west['rows'][2:]:
        if r[0]>457.1:
            r[2]=round(float(np.interp(r[0],[457.1,461,466,471,474.3],
                                      [19.74,19.16,19.04,18.77,18.56])),3)
    west['side_heights']=west['side_heights'][:2]+[[r[2]]*2 for r in west['rows'][2:]]
    tip=west['rows'][-1]
    west['nodes'][1]=node(tip)
    turn=junction(g,[477.88,283.09,18.47],
        [[476.17,280.95],[475.03,282.91],[477.08,284.95],[478.96,283.55],
         [479.23,282.02],[478.16,281.57]],
        'F090,F085 / GSI 2221 + DEM1 / landing and rise estimated')
    turn(extra('bank:west'),0,[reverse(tip)],node(tip))
    turn(extra('bank:south'),4,[reverse(rows[-1])],node(rows[-1]))
    # F074 shows the ramp strip beside the flight on the wall side.
    stair=by['osm_403816087.0:1']
    foot=stair['rows'][-1]
    top=np.array([[477.08,284.95],[478.96,283.55]])
    bottom=np.array([[479.58,288.60],[481.38,287.36]])
    flight=[]
    for i,t in enumerate([.065,.139,.211,.284,.355,.424,.496,.570,.642,.71,.783,.856,.929,1.],1):
        a,b=top*(1-t)+bottom*t
        flight.append(section(a,b,18.47-(18.47-foot[2])*i/14,1))
    turn(stair,2,flight+[foot],stair['nodes'][1])
    stair.update(steps=14,paved_strip=dict(side='left',fraction=.18,first=2,last=15))
