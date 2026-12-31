"""N009 pavement between the stone wall and the downhill panels."""
import numpy as np
from scipy.interpolate import PchipInterpolator
from field import section
from arcade_end import reverse


def profile(rows):
    return [section((x,y),(u,v),z,s) for x,y,u,v,z,s in rows]


def entrance(by,nodes):
    near,far,front=[by[k] for k in ('LN065:west','LN065:1','LN065:front')]
    # The lower tread projects in front of the stone base. The upper
    # left corners disappear behind it. Tie the sill to the two banks.
    left=section((312.316,282.600),(312.685,281.54),31.31)
    right=section((313.623,282.898),(313.73,281.75),31.31)
    nodes[front['nodes'][0]]=right[:3]
    face=profile([
        (312.316,282.600,313.623,282.898,31.310,0),
        (312.272,282.714,313.598,283.033,31.452,1),
        (312.254,282.966,313.482,283.246,31.607,1),
        (312.239,283.198,313.425,283.461,31.767,1),
        (312.17,283.57,313.29,283.84,31.767,0)])
    front['rows']=[section((313.36,282.248),(313.994,282.40),31.31,center=right[:2])]+face
    nodes[front['nodes'][-1]]=face[-1][:3]
    front['source']+=' / N009 four views, estimated left behind stone'
    near['rows'][-2:]=[left,right]
    far['rows'][1:]=[section((314.85,282.04),(314.59,283.238),31.264),
                      section((314.425,281.94),(314.121,283.144),31.275),reverse(right)]
    far['source']+=' / N009 180,225 north verge uncertain'
    # The distinct low face is beyond the private descent. Keep its
    # shared lip intact. No correspondence for the remote second band.
    lane=by['LN065:0']
    lane['rows'][1:7]=profile([
        (319.81,283.60,319.46,284.45,32.03,0),
        (319.39,283.246,319.019,284.38,31.94,0),
        (318.82,283.005,318.477,284.262,31.84,0),
        (318.51,282.922,318.121,284.187,31.68,1),
        (317.84,282.716,317.638,283.99,31.57,0),
        (317.032,282.507,316.99,283.762,31.462,1)])
    lane['source']+=' / N009 near lip and two banks, farther lip under foliage estimated'


# The 2711 line turns north near the slanted drainpipes. The opening
# is hidden from the camera. Keep a provisional link back to LN139
# rather than putting a wide stair across the continuous wall.
THROAT=[
    (307.233,276.988,306.166,277.118,31.692,0),
    (307.022,276.616,305.914,276.905,31.53,1),
    (306.812,276.238,305.633,276.649,31.468,0),
    (306.638,275.925,305.386,276.405,31.321,1),
    (306.431,275.55,305.16,276.04,31.283,0),
    (306.197,275.103,304.936,275.717,31.119,1),
    (305.942,274.635,304.736,275.247,31.035,0),
    (305.673,274.09,304.485,274.778,30.884,0),
    (305.354,273.47,304.22,274.18,30.766,0),
    (305.03,272.84,303.94,273.55,30.65,0),
    (304.69,272.17,303.68,272.86,30.59,0),
    (304.36,271.52,303.38,272.20,30.53,0),
    (304.03,270.89,303.06,271.56,30.47,0),
    (303.71,270.26,302.77,270.99,30.42,0),
    (303.36,269.58,302.41,270.36,30.37,0),
    (303.03,268.89,302.043,269.656,30.33,0),
    (302.468,268.054,301.693,268.73,30.32,0)]
NORTH=[
    (306.027,277.412,306.57,278.127,31.692,0),
    (305.814,277.814,306.493,278.40,31.78,0),
    (305.55,278.25,306.381,278.83,31.89,0),
    (305.244,278.754,306.239,279.44,32.011,0),
    (304.99,279.086,306.102,279.948,32.09,0),
    (304.746,279.353,305.937,280.362,32.219,1),
    (304.53,279.538,305.735,280.78,32.368,1),
    (304.27,279.7,305.52,281.31,32.501,1)]
WALL=[
    (306.752,278.475,307.826,278.296,31.692,0),
    (307.063,278.921,308.067,278.724,31.751,0),
    (307.321,279.242,308.327,279.182,31.788,0),
    (307.523,279.775,308.53,279.557,31.827,0),
    (307.826,280.296,308.762,279.979,31.846,0),
    (308.134,280.662,309.104,280.228,31.832,0),
    (308.56,281.184,309.465,280.593,31.766,0),
    (309.083,281.545,309.741,280.78,31.673,0),
    (309.666,281.694,310.265,280.897,31.516,0),
    (310.381,281.998,310.839,281.062,31.39,0),
    (310.87,282.14,311.25,281.17,31.35,0),
    (311.31,282.32,311.63,281.27,31.33,0),
    (311.84,282.525,312.15,281.41,31.32,0)]


def fit(by,nodes):
    south,north,east=[by[k]for k in ('LN106','LN139:toe','LN065:west')]
    hub=[306.944,277.79,31.692]
    nodes[south['nodes'][0]]=hub
    south['rows'][1:]=profile(THROAT)
    north['rows'][1:-1]=profile(NORTH)
    # Keep the two curvature histories independent through the bend.
    wall=np.array(profile(WALL))
    t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(wall[:,:2],axis=0),axis=1))]
    pts=PchipInterpolator(t,wall)(np.sort(np.r_[t,(t[1:]+t[:-1])/2]))
    east['rows'][1:-2]=[section(r[3:5],r[5:7],r[2]) for r in pts]
    south['junction']=[]
    for e,label in ((south,'downhill banks, three unseen lips'),
                    (north,'spur behind stone and drainpipes estimated'),
                    (east,'wall base and edge of pavement')):
        row=e['rows'][1]
        d=np.subtract(row[5:7],row[3:5])
        d*=.32/np.linalg.norm(d)
        e['rows'][0]=section(hub[:2]-d,hub[:2]+d,hub[2])
        south['junction'].extend([row[3:5],row[5:7]])
        e['source']+=' / N009 '+label
    # Reconcile the far grass edge with the N022 end of the wall.
    join=south['rows'][-1]
    nodes[south['nodes'][1]]=join[:3]
    up=by['LN106:rise']
    up['rows'][-1]=reverse(join)
    up['source']+=' / common seam with N009 estimated'
    entrance(by,nodes)
