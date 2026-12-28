"""School stair N057–062 and N067. No imagery needed to regenerate."""
import numpy as np
from scipy.interpolate import PchipInterpolator
from arcade_end import junction
from east_passage import cap
from east_switchback import relocate
from field import section as s
from locked import constants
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
    relocate(g,nodes,head,[160.40,205.58,41.032])
    # N060: bend around the lamp on the school side, straight drain
    # below the three western risers and a separate narrow rock stair.
    rim=[[161.99,205.60],[160.03,204.74],[159.67,204.14],
         [159.09,206.01],[158.38,206.73],[158.34,207.06],
         [159.55,207.39],[160.45,207.17],[160.95,206.92],
         [161.40,206.60],[161.76,206.20],[162.00,205.75]]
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
        west.append(s([x,y],[u,v],z,1))
    west.append(s([158.92,205.94],[159.51,204.08],41.032))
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
        north.append(s([x,y],[u,v],z,1))
    north.append(s([159.50,207.89],[158.31,207.61],41.032))
    cap(nodes,rock,rim,5,north)
    rock['source']+=' / N061 h090 rock face and SchoolLanding estimated'

    # Below the drain the west and east ends of the nosings swing
    # independently, then become parallel above the red roof.
    east=[[162.10,204.75],[162.65,203.60],[163.20,202.65],[163.85,201.85],
          [164.75,201.10],[165.55,200.08],[166.35,199.02],[167.259,198.365]]
    west_side=[[160.25,203.95],[160.95,202.75],[161.45,201.90],[162,201.10],
               [162.65,200.15],[163.43,199.08],[164.04,198.12],[164.541,197.095]]
    def curve(points):
        a=np.array(points)
        d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(a,axis=0),axis=1))]
        return PchipInterpolator(d/d[-1],a)
    left,right=curve(east),curve(west_side)
    rows=[s([162.02,205.43],[160.06,204.59],41.032),
          s([162.06,205.23],[160.12,204.40],40.874,1),
          s([162.10,204.96],[160.20,204.13],40.71,1)]
    stations=next(l for l in world['lanes'] if l['id']=='LN023')['segs'][0]['edges_t']
    for i,d in enumerate(stations[:30]):
        t=d/stations[30]
        rows.append(s(left(t),right(t),round(40.71-(i+1)*(40.71-35.5486)/30,3),1))
    # N067: keep the two distinct landings by the fence. The supplied
    # heights belong to the treads BEFORE each descending nosing.
    info=constants('lookout_fork',['SCHOOL','HEAD','SCHOOL_FLOOR'])
    course=info['SCHOOL']
    for (d,a,b,_),z in zip(course,[r[3] for r in course[1:]]+[info['SCHOOL_FLOOR']]):
        p=np.array(info['HEAD'])-d*np.array([-.423,.906])
        across=np.array([.906,.423])
        rows.append(s(p+b*across,p-a*across,z,1))
    # N067 h315: fit the two exposed flights inside the rail and
    # fence. Keep the lower landing level. The old extra cut
    # below the last rise doubled back at the corner in h270.
    for row,(rail,fence) in zip(rows[-10:],[
        ((165.31,196.27),(167.44,197.25)),
        ((165.49,195.99),(167.56,196.97)),
        ((165.66,195.74),(167.70,196.72)),
        ((165.82,195.47),(167.80,196.45)),
        ((165.95,195.21),(167.96,196.19)),
        ((166.78,193.77),(168.58,194.64)),
        ((166.88,193.59),(168.71,194.47)),
        ((166.98,193.40),(168.86,194.29)),
        ((167.09,193.20),(169.04,194.11)),
        ((167.21,192.96),(169.21,193.92))],strict=True):
        row[:]=s(fence,rail,row[2],1)
    # In both h315 pitches the next landing rises away from the eye.
    # Separate the pitched apron from the vertical lip below it. Recover
    # that height on the long flight without moving the school entrance.
    for i,row in enumerate(rows[3:-10],1):
        row[2]=round(row[2]+.125*min(i/30,1),3)
    hi,lo=np.array(rows[-11][:7]),np.array(rows[-10][:7])
    tip=.08*hi+.92*lo
    rows.insert(-10,s(tip[3:5],tip[5:7],35.215))
    arm(flight,0,rows,foot)
    flight['source']+=' / N067 lookout_fork.SCHOOL, upper station spacing estimated'
    court=[[169.36,191.55],[168.25,190.96],[167.48,191.46],
           [166.92,192.66],[166.96,192.68],[169.52,193.34]]
    # The lower lane and the side stair meet below the final riser.
    arm=junction(g,nodes[foot],court,'N067 / lookout_fork.SCHOOL_FOOT estimated')
    cap(nodes,flight,court,4,flight['rows'])
    cap(nodes,side,court,2,roof_profile(side['rows']))
    side['source']='field: roof_lane.RAIL, world_v11 LN074 / GSI 2221 / N067 h225 estimated'
    arm(lower,0,[s([169.43,191.42],[168.33,190.83],33.55)]+lower['rows'][1:],lower['nodes'][1])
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
    sample(38.32,35.80)
    sample(39.53,35.57)
    # h225, both pitches. The top paving begins above thirteen visible
    # lips. Grade the approach separately and keep the skew at the pipe.
    sample(40.16,35.45)
    for t,skew,h in [(40.49,0,35.30),(40.82,0,35.14),(41.10,0,35.00),
                     (41.38,0,34.85),(41.66,-.01,34.70),(41.92,-.02,34.56),
                     (42.17,-.03,34.41),(42.42,-.06,34.25),(42.64,-.04,34.10),
                     (42.84,-.07,33.96),(43.04,-.05,33.81),(43.22,-.03,33.66),
                     (43.425,.020,33.55)]:
        sample(t,h,1,skew)
    # The last nose opens directly onto the court, with the pipe end fixed.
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
