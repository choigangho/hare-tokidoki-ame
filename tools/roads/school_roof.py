"""LN121/135/141: roof junction, upper house stair and its doorstep."""
import numpy as np
from shapely.geometry import LineString, Point
from arcade_end import junction
from east_passage import cap
from east_switchback import relocate
from field import section
from locked import constants
from survey import world
from west_turn import set_rows


def doorstep(g,nodes,edge):
    # HydrangeaHouse.BASE and local frame. Stop outside the entrance.
    outward=np.array([-.801,-.598])
    outward/=np.linalg.norm(outward)
    side=outward[::-1]*[-1,1]
    rows=[]
    for run,width,h,k in [(.65,.40,45.167,0),(1.44,.43,45.167,0),
                          (1.90,.48,45.167,0),(2.11,.46,45.167,0),
                          (2.38,.39,44.974,1),(2.65,.39,44.78,1),
                          (2.92,.39,44.587,1),(3.17,.39,44.587,0)]:
        p=[184.08,264.02]+run*outward
        # B1973 projects into the western edge of the top landing.
        inset=np.interp(run,[.65,1.44,1.90,2.11,2.38],[.37,.27,.20,.23,.38])
        rows.append(section(p+side*width,p-side*inset,h,k,center=p))
    relocate(g,nodes,edge['nodes'][0],rows[0][:3])
    rows.append(section([181.70,261.74],[181.01,262.25],44.587))
    rows.append(section([181.65,261.63],[180.77,261.94],44.587))
    rows.append(section([181.63,261.55],[180.66,261.73],44.58))
    rows.append(section([181.62,261.48],[180.65,261.46],44.57))

    # Recover the 39 original station intervals, including the two long
    # treads. Preserve the GSI margin on each side of the roof corner.
    lane=next(l for l in world['lanes'] if l['id']=='LN135')
    axis=LineString(lane['pts'])
    survey=np.array(edge['rows'])
    along=[axis.project(Point(p[:2])) for p in survey]
    assert min(np.diff(along))>0
    run=lane['segs'][0]
    for i,t in enumerate(run['edges_t'][1:],1):
        a,b=np.array([np.interp(t,along,survey[:,j]) for j in range(3,7)]).reshape(2,2)
        rows.append(section(a,b,44.57-i*6.54/39,1))
    return rows


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'LN135' not in by:return
    school,house,lower=[by[k] for k in ('LN121','LN135','LN141')]
    n=lower['nodes'][0]
    ref=constants('ridge_forks',['JUNCTION','DOWN','RIM','TREADS'])
    def xy(d,s):
        return np.round(ref['JUNCTION']+d*np.array(ref['DOWN'])+s*np.array(ref['RIM']),3).tolist()
    # Two perpendicular runs share the diagonal between the corners
    # of successive L-shaped treads. No duplicate surface at the seam.
    ring=[xy(1.96,-.21),xy(1.88,1.42),xy(.82,1.41),xy(.82,-.14),xy(1.57,-.14)]
    relocate(g,nodes,n,[*xy(1.28,.54),36.53])
    arm=junction(g,nodes[n],ring,'ridge_forks.TREADS / roof landing estimated',[0,2,3])
    away=lower['rows'][5:]
    for r in away:
        if r[0]<199.8:
            r[2]=round(float(np.interp(r[0],[194.4,195,196,197,198,199,199.8],
                                      [36.53,36.48,36.51,36.55,36.53,36.46,36.39])),3)
    arm(lower,0,away,lower['nodes'][1])
    lower['source']+=' / N027 ridge_lane.WAY'
    a=school['rows'][:8]
    a.extend([section(xy(-3.06,.30),xy(-2.80,1.74),37.14),
              section(xy(-2.28,.13),xy(-2.04,1.59),37.12),
              section(xy(-1.55,-.19),xy(-1.31,1.48),37.10),
              section(xy(-.82,-.72),xy(-.68,1.41),37.095),
              section(xy(-.37,-1.33),xy(-.37,1.41),37.095)])
    b=doorstep(g,nodes,house)
    b.extend([section([189.54,249.52],[188.99,249.06],37.99),
              section([189.94,249.02],[189.39,248.59],37.90),
              section([190.30,248.55],[189.75,248.14],37.74,1),
              section(xy(.77,-3.82),xy(.07,-3.82),37.63),
              section(xy(.82,-3.37),xy(.06,-3.37),37.46,1),
              section(xy(.92,-2.81),xy(.02,-2.81),37.37),
              section(xy(1.08,-2.36),xy(-.06,-2.36),37.21,1),
              section(xy(1.24,-1.96),xy(-.18,-1.96),37.15),
              section(xy(1.38,-1.33),xy(-.37,-1.33),37.095)])
    for (d,t,_),h,w in zip(ref['TREADS'],[36.905,36.715,36.53],[1.46,1.51,1.55],strict=True):
        a.append(section(xy(d,t),xy(d,1.41),h,1))
        b.append(section(xy(w,t),xy(d,t),h,1))
    a.append(section(xy(.73,-.23),xy(.73,1.41),36.53))
    b.append(section(xy(1.56,-.23),xy(.73,-.23),36.53))
    cap(nodes,school,ring,2,a)
    cap(nodes,house,ring,3,b)
    school['kind']='계단'
    school['source']+=' / ridge_forks.TREADS'
    house['source']='GSI 2221 / world_v11 LN135 / HydrangeaHouse / ridge_forks.TREADS estimated'
    house['step_source']='CheckRoute 39 + 3 entry / LN135 lower grade estimated / ridge_forks'
    for edge in (school,house,lower):
        set_rows(edge,edge['rows'],edge['source'].removeprefix('field: '))
