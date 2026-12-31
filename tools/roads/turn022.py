"""N022. Paving at the red cover, the two weathered lips and the rail bend."""
import numpy as np
from field import section

# Upper approach only. The lower mirror survey is independent.
DOWN=[
    (299.365,260.069,297.877,259.431,28.34),
    (299.294,259.813,298.166,259.217,28.258),
    (299.263,259.422,298.484,259.034,28.122),
    (299.385,259.062,298.672,258.699,28.003),
    (299.487,258.861,298.77,258.496,27.929),
    (299.637,258.633,298.875,258.245,27.83),
    (299.809,258.38,299.006,257.971,27.638),
    (299.996,258.091,299.131,257.651,27.436),
    (300.177,257.81,299.268,257.347,27.224),
    (300.382,257.508,299.419,257.018,27.019),
    (300.57,257.253,299.542,256.729,26.824),
    (300.777,256.977,299.693,256.424,26.626),
    (300.968,256.726,299.809,256.135,26.43),
    (301.116,256.353,299.963,255.765,26.43),
    (301.281,255.825,300.129,255.238,26.4),
    (301.525,255.331,300.296,254.748,26.364)]
RAIL=[
    (296.993,260.618,297.137,261.236,28.49),
    (296.36,260.477,296.323,261.186,28.49),
    (295.718,260.323,295.678,261.072,28.75),
    (295.075,260.165,295.036,260.914,28.99),
    (294.48,260.048,294.442,260.782,29.24),
    (293.881,260.012,293.843,260.741,29.45),
    (293.441,260.103,293.392,260.764,29.56),
    (292.88,260.191,292.951,260.85,29.71),
    (291.98,259.93,292.033,260.81,30.04)]
UP=[
    (297.31,261.448,298.438,260.788,28.49),
    (297.676,261.504,298.617,260.891,28.596),
    (298.004,261.768,298.922,261.243,28.707),
    (298.297,262.307,299.12,261.829,28.829),
    (298.483,262.865,299.363,262.271,28.95),
    (298.69,263.207,299.565,262.617,29.04),
    (299.103,263.677,299.875,263.156,29.19),
    (299.434,264.273,300.213,263.748,29.34),
    (299.763,264.896,300.569,264.352,29.51),
    (300.222,265.551,300.98,265.04,29.694),
    (300.698,266.256,301.419,265.769,29.868),
    (301.122,267.026,301.97,266.404,30.091)]


def fit(by,nodes):
    d,u,r=by['LN004'],by['LN106:rise'],by['N022:return']
    node=[297.64,260.9,28.49]
    nodes[d['nodes'][0]]=node
    for e,profile,label in ((u,UP,'wall and two damaged lips, hidden left ends'),
                            (d,DOWN,'pole and ditch, upper seven steps unconfirmed'),
                            (r,RAIL,'visible pavement excluding drain, blind return estimated')):
        for i,(x,y,a,b,z) in enumerate(profile,1):
            e['rows'][i]=section((x,y),(a,b),z,e['rows'][i][7])
        t=np.subtract(e['rows'][1][5:7],e['rows'][1][3:5])
        t*=.32/np.linalg.norm(t)
        e['rows'][0]=section(node[:2]-t,node[:2]+t,node[2])
        e['source']+=' / N022 '+label
    for i in range(7,14):
        d['riser_m'][i]=round(d['rows'][i-1][2]-d['rows'][i][2],3)
    d['paving_center']=node
    d['paving']=[[*e['rows'][1][j:j+2],e['rows'][1][2]] for e in (d,r,u) for j in (3,5)]
    d['paving'].extend([[298.927,260.54,28.452],[299.39,260.331,28.423]])
    d['paving_sides']=[1,3,5,6,7]
    # The rail veers right before disappearing behind the wall.
    # Subdivide only the visible entrance. The first hidden riser
    # and the surveyed switchback beyond it stay in place.
    from scipy.interpolate import PchipInterpolator
    rail=np.asarray(r['rows'][1:10])
    rail=np.insert(rail,8,section((292.564,260.269),(292.553,260.933),29.826),axis=0)
    t=np.r_[0.,np.cumsum(np.linalg.norm(np.diff(rail[:,:2],axis=0),axis=1))]
    curve=PchipInterpolator(t,rail)(np.sort(np.r_[t,(t[1:]+t[:-1])/2]))
    r['rows'][1:10]=[section(row[3:5],row[5:7],row[2]) for row in curve]
    u['nose_cuts']={'2':[[297.986,261.189],[298.19,261.067],[298.433,261.003],[298.516,260.93]],
                    '3':[[298.138,261.55],[298.232,261.445],[298.407,261.403],
                         [298.703,261.321],[298.851,261.286]]}
