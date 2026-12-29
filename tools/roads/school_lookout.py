"""School stair N057–062 and N067. No imagery needed to regenerate."""
import numpy as np
from scipy.interpolate import PchipInterpolator
from arcade_end import junction
from east_passage import cap
from east_switchback import relocate
from field import section as s
from survey import world
from west_turn import set_rows


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'LN074-outer' not in by:return
    view,rock,flight,side,lower=[by[k] for k in
        ('LN036','LN120','LN023','LN074-outer','LN114')]
    # Above N142 the farm stair, the north ramp and LN143 used to
    # overlap at three different heights. Trim to the apron perimeter.
    farm,ramp,approach=[by[k] for k in ('N142','LN074','LN143')]
    apron=[[143.98,155.12],[145.21,155.12],[145.84,155.01],
           [146.21,153.98],[146.16,153.91],[144.20,154.42],[144.12,154.42]]
    enter=junction(g,nodes[farm['nodes'][0]],apron,'N142 h000 / roof_lane.APRON estimated',[0,2,4])
    enter(ramp,0,[s([143.95,155.51],[145.22,155.51],37.82)]+ramp['rows'][5:],ramp['nodes'][1])
    # The house corner pinches just the inside of the first few treads.
    for r in ramp['rows'][2:]:
        if r[1]<157.84:
            r[2]=round(float(np.interp(r[1],[155.12,156.24,157.19,157.84],[37.91,37.67,37.36,37.13])),3)
        if 157.09<r[1]<159.65:
            r[3]=max(r[3],round(float(np.interp(r[1],[157.09,157.84,158.22,158.56,158.9,159.26],
                                                 [143.43,143.42,143.50,143.54,143.43,143.33])),3))
    enter(farm,2,farm['rows'][1:],farm['nodes'][1])
    farm['source']+=' / lookout_bend'
    # roof_lane steps overlap the switchback at the last two lips.
    # Stop on the 37.91 m apron shared with the east flight.
    trail=[r for r in approach['rows'] if r[1]<149.5]
    anchor=next(r for r in trail if r[1]>145)
    for r in trail[trail.index(anchor)+1:]:
        r[2]=round(float(np.interp(r[1],[anchor[1],151.3],[anchor[2],39.41])),3)
    for x,y,u,v,h in [
        (143.23,149.75,144.80,149.27,39.368),
        (143.40,150.17,145.05,149.66,39.379),
        (143.61,150.60,145.33,150.09,39.39),
        (143.84,151.03,145.60,150.58,39.401),
        (144.06,151.46,145.84,151.12,39.41)]:
        trail.append(s([x,y],[u,v],h))
    for x,y,u,v,h in [
        (144.246,151.841,146.003,151.578,39.242),
        (144.253,152.273,146.196,151.975,39.074),
        (144.256,152.607,146.354,152.303,38.905),
        (144.259,152.94,146.36,152.592,38.737),
        (144.221,153.24,146.36,152.84,38.569),
        (144.17,153.50,146.35,153.061,38.401),
        (144.14,153.745,146.32,153.28,38.233),
        (144.16,153.96,146.27,153.47,38.065),
        (144.19,154.16,146.21,153.68,37.91)]:
        trail.append(s([x,y],[u,v],h,1))
    # Ease the original offset guide line back to the tread centres.
    for row in trail:
        if 147.3<row[1]<149.5:
            f=(row[1]-147.3)/2.2
            for j in (0,1):
                row[j]=round((1-f)*row[j]+f*(row[j+3]+row[j+5])/2,3)
    trail.append(s([144.19,154.29],[146.18,153.80],37.91))
    cap(nodes,approach,apron,4,trail)
    approach['kind']='계단'
    approach['source']+=' / roof_lane southern stair estimated'
    for e in (farm,ramp,approach):
        set_rows(e,e['rows'],e['source'].removeprefix('field: '))
    head,foot=flight['nodes']
    relocate(g,nodes,head,[160.61,205.88,40.65])
    # N060: bend around the lamp on the school side, straight drain
    # below the three western risers and a separate narrow rock stair.
    rim=[[163.21,206.02],[160.99,204.99],[159.67,204.14],
         [159.09,206.01],[158.38,206.73],[158.34,207.06],
         [159.55,207.39],[160.56,207.65],[161.49,207.76],
         [162.19,207.58],[162.72,207.12],[163.08,206.55]]
    arm=junction(g,nodes[head],rim,'N060/061/062 / SchoolLanding curb and ridge_forks estimated',[0,2,5])
    # Keep the fence-side outline. The drain turns sooner than the fence.
    west=brow(view['rows'])
    for x,y,u,v,z in [
        (152.30,205.08,152.69,202.62,43.313),
        (152.72,204.99,153.07,202.68,43.152),
        (153.12,205.01,153.46,202.77,42.991),
        (153.53,205.05,153.87,202.86,42.83),
        (153.94,205.10,154.29,202.96,42.669),
        (154.35,205.15,154.70,203.06,42.508),
        (154.77,205.20,155.12,203.15,42.347),
        (155.19,205.25,155.54,203.24,42.187),
        (155.62,205.31,155.96,203.34,42.027),
        (156.07,205.36,156.42,203.42,41.866),
        (156.55,205.43,156.90,203.49,41.704),
        (158.10,205.68,158.59,203.81,41.48),
        (158.43,205.76,158.95,203.90,41.26),
        (158.75,205.87,159.32,204.01,41.032)]:
        # Distribute the datum correction above the grate while the
        # upper approach awaits its independent reverse-view solution.
        z-=.382*min(1,(x-152.00)/4.55)
        west.append(s([x,y],[u,v],z,1))
    west.append(s([158.92,205.94],[159.51,204.08],40.65))
    cap(nodes,view,rim,2,west)
    view['source']+=' / N070 N080 BrowLine / ridge_forks / world_v11 LN036 / N057 N061 lookout_fork and CheckRoute long landing'
    # N061 h090: bound the narrow flight by the two stone cheeks.
    north=rock['rows'][:86]
    north.append(s([159.64,212.91],[158.52,212.78],42.01))
    for x,y,u,v,z in [
        (159.57,212.22,158.46,212.10,41.85),
        (159.54,211.55,158.41,211.42,41.69),
        (159.54,210.88,158.38,210.74,41.53),
        (159.50,210.17,158.33,210.02,41.37),
        (159.48,209.46,158.29,209.29,41.20),
        (159.47,208.67,158.28,208.46,41.032)]:
        north.append(s([x,y],[u,v],z-.382*min(1,(212.91-y)/4.24),1))
    north.append(s([159.50,207.89],[158.31,207.61],40.65))
    cap(nodes,rock,rim,5,north)
    rock['source']+=' / N061 h090 rock face and SchoolLanding estimated'

    # From the rim to N067. The coordinates run in the uphill viewer's
    # left-to-right order. Each tuple gives both ends, top and exposed rise.
    # The upper count depends on separating overlapping edges around the rail.
    rows=[s([163.25,205.94],[161.03,204.91],40.636)]
    faces=[0,0,0]
    for x,y,u,v,h,f in [
            (161.080, 204.816, 163.298, 205.851, 40.617, 0.182),
            (161.188, 204.615, 163.408, 205.652, 40.422, 0.185),
            (161.333, 204.352, 163.547, 205.397, 40.224, 0.187),
            (161.475, 204.115, 163.688, 205.124, 40.023, 0.178),
            (161.603, 203.912, 163.799, 204.891, 39.832, 0.141),
            (161.746, 203.680, 163.932, 204.604, 39.678, 0.175),
            (161.892, 203.440, 164.061, 204.356, 39.490, 0.167),
            (162.029, 203.202, 164.198, 204.115, 39.311, 0.179),
            (162.185, 202.944, 164.365, 203.876, 39.119, 0.127),
            (162.305, 202.710, 164.503, 203.657, 38.959, 0.180),
            (162.438, 202.451, 164.644, 203.429, 38.741, 0.174),
            (162.556, 202.218, 164.770, 203.235, 38.527, 0.156),
            (162.709, 201.938, 164.912, 203.003, 38.328, 0.191),
            (162.854, 201.662, 165.057, 202.760, 38.099, 0.147),
            (162.969, 201.434, 165.182, 202.547, 37.899, 0.150),
            (163.105, 201.166, 165.329, 202.289, 37.683, 0.137),
            (163.225, 200.933, 165.456, 202.062, 37.488, 0.132),
            (163.355, 200.678, 165.595, 201.811, 37.302, 0.140),
            (163.469, 200.472, 165.709, 201.608, 37.115, 0.151),
            (163.614, 200.226, 165.828, 201.361, 36.912, 0.142),
            (163.770, 199.959, 165.965, 201.098, 36.715, 0.154),
            (163.924, 199.690, 166.125, 200.838, 36.509, 0.140),
            (164.065, 199.443, 166.276, 200.596, 36.328, 0.148),
            (164.182, 199.237, 166.393, 200.390, 36.146, 0.158),
            (164.284, 199.054, 166.509, 200.202, 35.959, 0.228),
            ]:
        rows.append(s([u,v],[x,y],h-f,1))
        faces.append(f)
    # The lower ten use a second camera solution. Keep its relative
    # elevations, using the common foot of the three paths as datum.
    for n,(x,y,u,v,h,f) in enumerate([
            (164.973,197.965,167.364,198.838,35.335,.164),
            (165.182,197.588,167.481,198.433,35.138,.176),
            (165.378,197.210,167.575,198.135,34.936,.204),
            (165.553,196.868,167.594,197.890,34.708,.206),
            (165.654,196.648,167.612,197.706,34.487,.153),
            (166.557,194.976,168.651,196.191,33.936,.162),
            (166.659,194.760,168.798,195.809,33.708,.140),
            (166.787,194.500,168.930,195.551,33.532,.160),
            (166.930,194.258,169.046,195.247,33.331,.179),
            (167.068,193.967,169.199,194.955,33.122,.175)]):
        if n in (0,5):
            q=.70
            lip=(1-q)*np.array(rows[-1][3:7])+q*np.array([u,v,x,y])
            rows.append(s(lip[:2],lip[2:],(1-q)*rows[-1][2]+q*h))
            faces.append(0)
        rows.append(s([u,v],[x,y],h-f,1))
        faces.append(f)
    arm(flight,0,rows,foot)
    flight.update(riser_m=faces+[0,0],source='field: N067 315/000 5+5 / N060 N062 N067 central rail, 25 incl. foreshortened, scale estimated')
    court=[[169.609,193.625],[167.918,192.820],[167.539,192.566],
           [167.053,193.712],[167.231,193.799],[169.239,194.740]]
    relocate(g,nodes,foot,[168.104,193.431,32.94])
    arm=junction(g,nodes[foot],court,'N067 school landing, side limits estimated')
    cap(nodes,flight,court,4,flight['rows'])
    # Between the wall and the lamp the stones have distinct joints.
    # Back-project only the visible portions, on each estimated top plane.
    feet=[i for i,r in enumerate(flight['rows']) if r[7]][::-1]
    flight['nose_cuts']={
        str(feet[0]):[[168.84,194.825],[168.439,194.628],[168.165,194.498],
                     [168.069,194.458],[167.414,194.134],[167.227,194.045]],
        str(feet[1]):[[168.81,195.116],[168.265,194.81],[168.208,194.798],
                     [167.834,194.636],[167.485,194.493],[167.415,194.492],[167.218,194.406]],
        str(feet[2]):[[168.683,195.424],[168.28,195.209],[168.221,195.181],
                     [167.825,194.981],[167.236,194.7],[167.155,194.673]],
        str(feet[3]):[[168.396,195.626],[168.168,195.518],[167.785,195.334],
                     [167.44,195.123],[167.354,195.113],[166.928,194.91]],
        str(feet[4]):[[168.433,196.144],[167.887,195.691],[167.546,195.462],
                     [167.489,195.414],[167.429,195.385],[167.226,195.267],[166.792,195.06]],
    }
    cap(nodes,side,court,2,roof_profile(side['rows']))
    side['source']='field: roof_lane.RAIL, world_v11 LN074 / N067 pipe-side treads, scale estimated'
    arm(lower,0,lower['rows'][1:],lower['nodes'][1])
    lower['source']='field: N067 h045/090/135 to N098, scale estimated'
    for e in (rock,view,flight,side,lower):
        set_rows(e,e['rows'],e['source'].removeprefix('field: '))


def roof_profile(rows):
    """Chainage on LN074, with the N142 apron and N067 court held fixed."""
    from shapely.geometry import LineString, Point
    lane=next(l for l in world['lanes'] if l['id']=='LN074')
    line=LineString(lane['pts'])
    top=next(i for i,r in enumerate(rows) if r[1]==163.59)
    out=rows[:top+1]
    original=np.asarray(rows[top:])
    d=np.array([line.project(Point(p[:2])) for p in original])
    assert np.all(np.diff(d)>0)
    def sample(t,h,step=0,skew=0):
        a,b=([np.interp(t+shift,d,original[:,j]) for j in cols]
             for shift,cols in ((skew,(3,4)),(-skew,(5,6))))
        out.append(s(a,b,h,step))

    # The spur had been graded between its distant endpoints, leaving a
    # 70 cm drop immediately beyond the uppermost tread. Follow the roof
    # lane rail and the point heights beyond it, not the adjacent roof.
    z=PchipInterpolator([d[0],6.04,7.05,8.55,11.1,13.6,16.1,18.13,18.64],
                        [39.09,39.15,39.32,39.47,39.27,39.27,39.31,39.17,39.10])
    for t in d[1:]:
        if t>=18.64:break
        sample(t,z(t))
    # Three shallow lips on the long grade. Their stations are estimates.
    for t,h,k in [(18.64,39.10,0),(19.63,39,0),(19.87,38.84,1),
                  (21.64,38.65,0),(21.98,38.49,1),(23.55,38.32,0),
                  (23.89,38.16,1),(24.68,38.05,0)]:
        sample(t,h,k)
    for t in d[(d>24.8)&(d<29)]:
        sample(t,np.interp(t,[24.68,27.37,29.06],[38.05,37.76,37.51]))
    # The five surveyed nosings sit between two inclines.
    flight=next(seg for seg in lane['segs'] if seg['t'][0]==29.22)
    sample(29.06,37.51)
    for t,h in zip(flight['edges_t'][:-1],[37.35,37.19,37.04,36.88,36.72],strict=True):
        sample(t,h,1)
    sample(31.23,36.72)
    for t in d[(d>31.4)&(d<36.3)]:
        sample(t,np.interp(t,[31.23,31.74,35.26,36.3],[36.72,36.65,36.41,36.28]))
    sample(36.56,36.13,1)
    sample(37.28,36.0)
    # Sight lines along the pipe (N067 h225 and h270). The tread
    # by the rail tapers to a short stone, the buried end is inferred.
    out.extend([s((162.069,189.309),(162.843,188.352),35.827),
                s((162.599,189.904),(163.478,188.917),35.62),
                s((163.038,190.449),(163.953,189.577),35.441),
                s((163.521,190.891),(164.445,190.227),35.262),
                s((163.731,191.101),(164.636,190.481),35.189)])
    for x,y,u,v,z in [
            (163.843,191.215,164.750,190.626,35.039),
            (164.116,191.419,165.004,190.782,34.851),
            (164.416,191.637,165.266,190.922,34.644),
            (164.746,191.885,165.531,191.072,34.482),
            (165.065,192.119,165.789,191.241,34.291),
            (165.363,192.323,166.028,191.394,34.148),
            (165.596,192.508,166.244,191.541,34.001),
            (165.812,192.717,166.497,191.689,33.852),
            (166.023,192.906,166.725,191.834,33.693),
            (166.284,193.015,166.912,192.013,33.501),
            (166.541,193.063,167.024,192.193,33.353),
            (166.727,193.149,167.168,192.337,33.133),
            (166.884,193.565,167.407,192.472,32.940)]:
        out.append(s((x,y),(u,v),z,1))
    return out


def brow(rows):
    """N080 tree to N070 lamp. Coordinates run downhill, toward N061."""
    # Retain the side entrance at the orchard. Follow BrowLine and the
    # surveyed BROW_RIM / SEA_BEND instead of the inland lane_net chord.
    out=rows[:11]
    # Ease the walking line off the side entrance toward mid-tread.
    for row in out[1:]:
        left,right=np.array(row[3:5]),np.array(row[5:7])
        weight=np.interp(right[0],[122.78,124.5,125.5,126.57],[.855,.66,.54,.5])
        row[:2]=np.round(left+weight*(right-left),3).tolist()
    for x,y,u,v,h in [
        (124.35,182.15,126.57,178.98,54.49),
        (124.90,182.19,127.13,179.21,54.32),
        (125.44,182.19,127.62,179.45,54.14),
        (126.04,182.19,128.11,179.69,53.96),
        (126.69,182.24,128.64,179.94,53.79),
        (127.38,182.37,129.14,180.18,53.61),
        (128.11,182.55,129.66,180.43,53.43),
        (128.88,182.80,130.25,180.72,53.25),
        (129.68,183.10,130.90,181.01,53.06),
        (130.33,183.43,131.55,181.31,52.88),
        # N080 h000: deep slab above the painted lip. The lowest
        # nosing turns around the tree instead of following the drain.
        (130.83,183.72,132.11,181.63,52.69),
        (131.63,184.27,132.97,182.38,52.53),
        (131.93,184.54,133.38,182.70,52.39),
        (132.17,184.76,133.79,182.99,52.24),
        (132.47,185.05,134.22,183.37,52.09)]:
        out.append(s([x,y],[u,v],h,1))

    # Grid wall. Its drain skirts the lamp footing while the edge
    # above the rock remains a continuous sweep down to the sea.
    stations=np.array([
        (14.5,132.47,185.05,134.22,183.37),
        (13.2,133.30,185.77,135.00,184.35),
        (12.2,133.85,186.41,135.56,185.37),
        (11.1,134.28,186.99,136.03,186.38),
        (10.1,134.64,187.84,136.42,187.40),
        (9.2,134.97,188.70,136.715,188.388),
        (8.3,135.37,189.79,136.994,189.415),
        (7.6,135.82,190.47,137.296,190.369),
        (7.1,135.92,190.97,137.46,190.80),
        (6.5,135.94,191.65,137.641,191.248),
        (5.5,136.28,192.56,138.023,192.033),
        (4.2,136.61,193.76,138.53,193.05),
        (3.4,136.78,194.61,138.96,194.22),
        (2.2,137.13,195.69,139.55,195.44),
        (1.2,137.61,196.83,139.97,196.06),
        (0,138.24,197.91,140.36,196.51)])[::-1]
    xy=PchipInterpolator(stations[:,0],stations[:,1:],axis=0)
    # N070 h270 resolves three separate short drops, not the single
    # threshold in BrowLine.LOW. Leave the lamp approach step-free.
    for t,h,k in [(13.8,51.97,0),(13.2,51.88,0),(12.6,51.79,0),
                  (12.0,51.72,0),(11.48,51.66,0),(11.18,51.52,1),
                  (10.84,51.38,1),(10.49,51.24,1),(10.1,51.16,0),
                  (9.6,51.05,0),(9.2,50.96,0),(8.7,50.85,0),
                  (8.3,50.76,0),(7.94,50.68,0),(7.6,50.61,0),
                  (7.35,50.56,0),(7.1,50.50,0),(6.8,50.44,0),
                  (6.5,50.38,0),(6.0,50.26,0),(5.5,50.14,0),
                  (4.9,50.02,0),(4.2,49.88,0),(3.8,49.79,0),
                  (3.4,49.69,0),(2.8,49.55,0),(2.2,49.41,0),
                  (1.7,49.31,0),(1.2,49.22,0),(.6,49.11,0),(0,49.01,0)]:
        p=xy(t)
        out.append(s(p[:2],p[2:],h,k))

    # Join the lower N057 steps at their original level. Distinct
    # inside and outside runs share the LN036 tread stations.
    rail=np.array([[138.24,197.91,140.36,196.51],
        [139.04,199.14,141.10,197.46],[140.27,200.54,141.97,198.47],
        [141.52,201.64,142.94,199.40],[142.95,202.51,144.05,200.18],
        [144.64,203.24,145.53,200.95],[146.52,203.96,147.28,201.54],
        [148.34,204.52,149.06,201.99],[150.14,204.89,150.90,202.33],
        [151.916,205.064,152.304,202.571]])
    distance=np.r_[0,np.linalg.norm(np.diff(rail[:,:2]+rail[:,2:],axis=0),axis=1).cumsum()]
    sides=PchipInterpolator(distance/distance[-1],rail,axis=0)
    lane=next(l for l in world['lanes'] if l['id']=='LN036')
    nosings=lane['segs'][-1]['edges_t']
    path=np.asarray(lane['pts'])
    d=np.r_[0,np.linalg.norm(np.diff(path[:,:2],axis=0),axis=1).cumsum()]
    t=np.asarray(nosings[:34])
    fraction=(t-t[0])/(t[-1]-t[0])
    # Use the smoothed station elevations to distribute the fall,
    # suppressing individual wall-height spikes in the DEM.
    fall=-np.diff(np.interp(t,d,path[:,2]))
    fall=np.clip(fall,.145,.19)
    heights=49.01-(49.01-43.475)*fall.cumsum()/fall.sum()
    for f,h in zip(fraction[1:],heights,strict=True):
        p=sides(f)
        out.append(s(p[:2],p[2:],h,1))
    return out
