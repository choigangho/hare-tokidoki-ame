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
    west=view['rows'][:141]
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
    view['source']+=' / N057 N061 lookout_fork and CheckRoute long landing'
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
    rows.append(s([169.49,193.57],[166.85,192.75],33.55))
    arm(flight,0,rows,foot)
    flight['source']+=' / N067 lookout_fork.SCHOOL, upper station spacing estimated'
    court=[[169.36,191.55],[168.25,190.96],[167.48,191.46],
           [166.92,192.66],[166.96,192.68],[169.52,193.34]]
    # The lower lane and the side stair meet below the final riser.
    arm=junction(g,nodes[foot],court,'N067 / lookout_fork.SCHOOL_FOOT estimated')
    cap(nodes,flight,court,4,flight['rows'])
    cap(nodes,side,court,2,side['rows'][:-2])
    side['source']='field: LN074 outer / N067 fence return estimated'
    arm(lower,0,[s([169.43,191.42],[168.33,190.83],33.55)]+lower['rows'][1:],lower['nodes'][1])
    for e in (rock,view,flight,side,lower):
        set_rows(e,e['rows'],e['source'].removeprefix('field: '))
