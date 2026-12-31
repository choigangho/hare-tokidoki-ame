"""N012/N010. Lower lips, inner stone flight and the path beside it."""
import numpy as np
from scipy.interpolate import PchipInterpolator

# Downhill order in the road, bottom-up here. Each cut ends at the
# foot of the face. Battered edges do not follow a common normal.
FOOT=[
    (284.4963,268.9304,283.8000,268.7000,36.39),
    (284.4178,269.1920,283.6158,268.9330,36.4969),
    (284.3310,269.4634,283.4898,269.2206,36.5770),
    (284.0253,270.1082,283.2688,269.6969,36.6662),
    (283.8626,270.7974,283.0747,270.3926,36.7442),
    (283.6479,271.5448,282.6309,271.1717,36.8135),
    (283.452,271.878,282.436,271.551,36.9068),
    (283.276,272.105,282.344,271.817,37.051),
    (283.011,272.555,282.226,272.274,37.148),
    (282.759,272.992,282.047,272.712,37.356),
    (282.621,273.236,281.916,272.956,37.608),
    (282.374,273.636,281.637,273.371,37.748),
    (282.206,273.878,281.449,273.604,37.981)]

# The far visible strip is only a portion of the broad GSI corridor.
# These are stations in the reconstruction, not counted photo steps.
# Retain the map tie at the blind upper end. Fade to the stones at
# the break in the hedge. Half spans differ at the two shoulders.
RIDGE=[
    (12,276.709,286.120,1.34,1.201,.445),
    (13,276.807,285.86,1.321,1.167,.446),
    (16,277.156,285.085,1.134,1.015,.447),
    (19,277.604,284.284,.944,.691,.445),
    (23,278.249,283.079,.766,.532,.434),
    (27,278.838,281.818,.606,.493,.418),
    (30,279.256,280.858,.529,.476,.395),
    (34,279.679,279.577,.49,.456,.362),
    (37,280.025,278.645,.506,.442,.379),
    (41,280.42,277.285,.483,.427,.401),
    (45,280.848,276.006,.438,.422,.4),
    (48,281.148,275.167,.417,.391,.385),
    (51,281.508,274.298,.402,.39,.37),
    (52,281.671,274.001,.401,.392,.36),
    (53,281.8275,273.741,.403,.402,.362)]

# Rail and block wall seen from both years. The wall hides the west
# return. Its tie to the visible portion is inferred from 2221.
BEND=[
    (42,277.253,267.578,280.084,265.823,36.834),
    (45,278.118,268.021,280.352,266.464,36.777),
    (47,279.016,268.515,280.562,267.16,36.691),
    (50,279.805,269.088,280.824,268.407,36.63),
    (52,280.634,270.024,281.18,269.265,36.58),
    (53,281.018,270.443,281.373,269.411,36.559),
    (54,281.434,270.663,281.641,269.337,36.535),
    (55,281.82,270.689,281.982,268.947,36.508),
    (56,282.163,270.632,282.313,268.51,36.484),
    (57,282.561,270.482,282.523,268.105,36.462),
    (58,283.0747,270.3926,282.638,267.72,36.45),
    (59,283.2688,269.6969,282.774,267.422,36.422),
    (60,283.4898,269.2206,283.022,267.222,36.41),
    (61,283.6158,268.933,283.422,267.077,36.39),
    (62,283.8,268.7,283.8,267.02,36.39)]


def sections(table):
    a=np.array(table)
    start,end=int(a[0,0]),int(a[-1,0])
    return enumerate(PchipInterpolator(a[:,0],a[:,1:])(np.arange(start,end+1)),start)


def cut(a,b,z,step=1,center=None):
    if center is None:center=np.mean([a,b],axis=0)
    return [*np.round([*center,z,*a,*b],4).tolist(),step,1]


def fit(by,houses):
    if 'LN041' not in by:return
    stair,lane,down=[by[k] for k in ('LN041','LN126','LN028')]
    r=stair['rows']
    stair['corridor_2221']=[[j,row[3:7]] for j,row in enumerate(r) if 12<=j<=52 and not row[8]]
    for i,(x,y,left,right,skew) in sections(RIDGE):
        if i in (12,53):continue
        t=np.asarray([1,skew])/np.hypot(1,skew)
        r[i]=cut([x,y]+left*t,[x,y]-right*t,r[i][2],center=[x,y])
    for j,(x,y,u,v,z) in enumerate(FOOT):
        r[65-j]=cut([x,y],[u,v],z)
    # The short double lines by the fence are ambiguous. Bound
    # the vertical part; keep the intervening grade on the tread.
    faces=np.abs(np.diff([a[2]for a in r],prepend=r[0][2]))
    faces[53:60]=[.096,.099,.134,.169,.14,.097,.124]
    stair['riser_m']=np.round(faces*np.array([a[7] for a in r]),5).tolist()
    # Offsets inside the two front corners of the lip are estimates
    # from the 2022 view. The older year differs at the worn patch.
    # Store them east to west like the two banks of this descent.
    # Keep the shared landing line (65) straight. Interior offsets
    # are <= 11 mm there and inconsistent across the two exposures.
    stair['nose_cuts']={}
    for i,breaks in {
            64:[(.44,.023),(.16,.002)],
            63:[(.499,-.007),(.223,-.017)],62:[(.52,-.011),(.233,.008)],
            61:[(.494,.035),(.242,.004)],60:[(.641,.035),(.295,.009)]}.items():
        a,b=np.array(r[i][5:7]),np.array(r[i][3:5])
        v=(b-a)/np.linalg.norm(b-a)
        w=np.array([-v[1],v[0]])
        stair['nose_cuts'][str(i)]=[np.round(a+d*v+e*w,5).tolist() for d,e in breaks]
    stair['source']+=' / N012 225 + N010 135 lower six. Higher counts, runs and concealed width estimated'
    for i,(x,y,u,v,z) in sections(BEND):
        lane['rows'][i]=cut([x,y],[u,v],z,0,center=lane['rows'][i][:2] if i==62 else None)
    # A single coarse corner in the blind approach cuts across the
    # rail. Carry both banks around it independently of the step fan.
    turn=np.array(lane['rows'][48:59])
    fine=PchipInterpolator(np.arange(len(turn)),turn)(np.arange(.25,len(turn)-1,.25))
    lane['rows'][49:58]=[cut(a[3:5],a[5:7],a[2],0)for a in fine]
    lane['source']+=' / N012 135 + N010 045 rail and wall. Hidden bend estimated'
    # Fine courses in the block wall and the railing's shadow are
    # not vertical faces. Keep the inferred count on the blind return.
    west=down['rows']
    for j,y in enumerate([267.44,267.774,268.03,268.236,268.345,268.341,
                          268.334,268.293,268.244,268.2,268.157,268.148,
                          268.169,268.249,268.373,268.595],18):
        b=west[j]
        b[6]=y
        if j>=22:b[4]=[267.07,267.29,267.392,267.422,267.452,267.434,267.402,267.369,
                       267.259,267.196,267.144,267.103][j-22]
        if j<=30:b[:2]=np.round(np.mean([b[3:5],b[5:7]],axis=0),4).tolist()
    west[-2][4]=267.066
    west[31][1],west[32][1]=267.735,267.73
    west[-2][5:7]=r[65][3:5]
    down['source']+=' / N012 315 + N010 225 shadowed rail, upper banks only'
    # B2080 projects over the narrow flight in both panoramas.
    # Set the single corner back, keeping the other OSM vertices.
    for k,h,p,_ in houses:
        if k=='B2080':p[1]=[281.418,272.45]
