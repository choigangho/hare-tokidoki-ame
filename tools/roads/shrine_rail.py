"""Measured sightlines at the rail crossing and upper stair, in local metres."""
import numpy as np
from field import section


_ORIGIN=np.array([294.226,153.778])
_AXIS=np.array([[.898,.440],[-.440,.898]])


def local(pt):
    return _AXIS@(pt-_ORIGIN)


def cut(b,l,r,z,step=0,skew=0.):
    # b uphill, l and r across the path. Keep the oblique crossing seam.
    return section(_ORIGIN+[l,b-skew]@_AXIS,_ORIGIN+[r,b+skew]@_AXIS,z,step)


def crossing(rows,first):
    # The two white margins at N184 are inside the limits set by the
    # posts at N182 and N186. Use the latter to bound the paved shoulder.
    marks=[(-29.38,-1.29,1.40),(-28.38,-1.35,1.34),(-27.24,-1.36,1.30),
           (-25.58,-1.32,1.24),(-23.68,-1.28,1.25),(-21.55,-1.30,1.34),
           (-20.32,-1.34,1.43),(-19.07,-1.44,1.58),(-18.12,-1.62,1.84)]
    t,l,r=zip(*marks)
    for i in range(2,first):
        row=rows[i]
        b=local(row[:2])[1]
        rows[i]=cut(b,np.interp(b,t,l),np.interp(b,t,r),row[2],skew=.053)


def flights(by):
    """N182/184/186 from across the tracks, N137 from the top."""
    if 'LN073:0' not in by:return
    lower,upper=by['LN073:0'],by['LN073:1']
    a,h=lower['rows'],upper['rows']
    first=next(i for i,row in enumerate(a) if row[7])
    assert sum(row[7] for row in a)==22 and sum(row[7] for row in h)==29
    # Median of the independent projected bands, on the grade between
    # the lowest visible strip and the landing. The final eight positions
    # are unresolved. Return gradually to the map's landing station.
    cuts=[(-17.676,5.144),(-17.391,5.288),(-17.098,5.437),(-16.792,5.592),
          (-16.476,5.752),(-16.161,5.911),(-15.832,6.078),(-15.608,6.191),
          (-15.405,6.294),(-15.039,6.479),(-14.751,6.625),(-14.442,6.781),
          (-14.077,6.966),(-13.787,7.113),(-13.422,7.303),(-13.047,7.495),
          (-12.656,7.702),(-12.272,7.899),(-11.871,8.113),(-11.447,8.336),
          (-10.995,8.553),(-10.513,8.77)]
    # GSI follows the outer walls. N184 shows the gap on their inside.
    banks=[(-17.676,-1.735,1.915),(-17.098,-1.822,2.004),
           (-15.4,-1.916,2.077),(-13.7,-1.964,2.080),
           (-11.7,-1.98,2.028),(-10.513,-1.945,2.041)]
    t,l,r=zip(*banks)
    a[first:-2]=[cut(b,np.interp(b,t,l),np.interp(b,t,r),z,1,
                     np.interp(b,[-17.676,-15.608,-12.272,-10.513],[.066,.031,.009,0]))
                 for b,z in cuts]
    lower.update(source='field: N182/184/186 crossing + 14 partial bands, top eight and depths estimated',
                 keep_sections=True)
    # Keep the connection to side27 on the right, at the middle landing.
    for row,x in zip([a[-2],a[-1],h[0],h[1]],[-1.938,-1.930,-1.930,-1.922]):
        row[3:5]=cut(local(row[:2])[1],x,0,8.77)[3:5]
        row[8]=1
    # The pole hides the first edge counting down. Reverse-view fragments
    # constrain only the last part of the climb, not its absolute heights.
    # The eastern fragments continue beyond the apparent width at N184.
    # Keep enough of the map's flare to contain those seen from N137.
    high_b=[-2.976,-2.682,-2.432,-2.166,-1.896,-1.624,-1.358,-1.107,-.878]
    t,l,r=zip(*[(-9.15,-1.922,2.322),(-8.7,-1.915,2.178),
               (-8.04,-1.9,2.015),(-6.6,-1.883,1.953),
               (-4.55,-1.871,1.885),(-2.976,-1.842,1.862),
               (-2.150,-1.832,1.949),(-1.621,-1.84,2.105),
               (-1.35,-1.855,2.157),(-1.115,-1.867,2.128),(-.878,-1.93,2.092)])
    for i in range(2,31):
        row=h[i]
        if i>=22:b=high_b[i-22]
        else:
            old=local(row[:2])[1]
            b=old+np.interp(old,[-6.04,-4.74,-3.486],[0,.073,.219])
        h[i]=cut(b,np.interp(b,t,l),np.interp(b,t,r),row[2],1)
    upper.update(estimated=True,source='field: N137 descending fragments + N184 inside banks / DEM1 rises and obscured flight estimated',
                 keep_sections=True)
    upper.pop('max_dem_delta',None)
