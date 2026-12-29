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
    # Correct the inherited centreline offset beyond the tile cut.
    # Keep the 2221 edges and the level shared mouth intact.
    for r in away[:23]:
        r[:2]=section(r[3:5],r[5:7],r[2])[:2]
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


def tiled_corner(g,nodes):
    """N027 / N013: drain by the white house, then the long tiled eave."""
    by={e['id']:e for e in g.edges}
    if 'LN075' not in by:return
    west,down,walk,east,rock=[by[k] for k in ('LN141','LN140','LN075','LN082','LN105')]
    n=walk['nodes'][0]
    # A single level apron. The short return by the drain and the turn
    # under the eave do not start at the same distance along the lane.
    pad=[[212.83,259.88],[213.52,257.10],[213.18,256.71],
         [212.96,256.45],[210.71,256.03],[210.56,255.97],
         [210.48,255.84],[210.43,255.62],
         [209.56,257.15],[210.18,257.60],[210.70,258.03],
         [211.22,258.50],[211.68,258.88],[212.24,259.34]]
    arm=junction(g,nodes[n],pad,'N027 h000 h090 h135 / ridge_lane.WAY estimated',[0,3,7])
    # N027 h135/180: continuous slope by the white house. The drain
    # bank shortens first. Ease out before the flat three-way landing.
    west['source']+=' / white house drain, inside grade estimated'
    rows=[r for r in west['rows'] if r[0]<202.7]
    for x,y,u,v,h in [
        (202.82,252.51,203.73,251.27,36.035),
        (203.34,252.91,204.23,251.61,35.95),
        (203.91,253.41,204.87,251.89,35.88),
        (204.55,254,205.65,252.22,35.82),
        (205.26,254.54,206.35,252.50,35.76),
        (206.60,255.40,207.70,253.1,35.62),
        (207.72,256.04,208.84,253.63,35.37),
        (208.56,256.51,209.62,254.01,35.14),
        (209.02,256.77,210.04,254.32,34.985),
        (209.29,256.96,210.22,254.72,34.88),
        (209.44,257.06,210.34,255.12,34.828)]:
        rows.append(section([x,y],[u,v],h))
    cap(nodes,west,pad,7,rows)
    # N027 h090. Looking downhill the grooved paving is on the left
    # and the short nosings follow the white house on the right.
    rows=down['rows'][:15]
    for i,(x,y) in enumerate([(211.87,250.45),(211.86,250.89),(211.87,251.33),
                              (211.85,251.78),(211.81,252.16)],15):
        r=down['rows'][i]
        rows.append(section([x,y],r[5:7],r[2],1))
    for r in rows[2:15]:
        r[:2]=np.round((np.array(r[3:5])+r[5:7])*.5,3).tolist()
    for i,(x,y,u,v) in enumerate([
        (211.74,252.55,213.39,253.17),(211.60,252.93,213.27,253.55),
        (211.44,253.31,213.15,253.94),(211.26,253.71,213.05,254.33),
        (211.06,254.12,212.98,254.72),(210.88,254.50,212.93,255.12),
        (210.78,254.93,212.91,255.51),(210.72,255.38,212.91,255.90),
        (210.70,255.81,212.94,256.24)],20):
        rows.append(section([x,y],[u,v],down['rows'][i][2],1))
    rows.append(section([210.70,255.92],[212.95,256.35],34.79))
    down['paved_strip']=dict(first=2,last=28,side='right',fraction=.64)
    cap(nodes,down,pad,3,rows)
    down['source']+=' / N027 h090 grooved grade extent estimated'
    # Hold the stone stair foot. Turn the southern edge earlier than
    # the wall, keeping the path clear of the B1987 roof footprint.
    arm(walk,0,[
        section([213.28,260.29],[213.92,257.50],34.765),
        section([213.91,260.80],[214.40,257.95],34.72),
        section([214.63,261.23],[214.96,258.52],34.67),
        section([215.37,261.60],[215.56,259.04],34.61),
        section([216.10,261.95],[216.10,259.50],34.55),
        walk['rows'][-1]],walk['nodes'][1])
    east['rows'][-3:-2]=[
        section([222.20,262.25],[221.4,264.45],34.45),
        section([220.98,261.81],[220.33,264.05],34.485),
        section([220.03,261.45],[219.46,263.77],34.52)]
    # N013 h180. The first visible treads at the exposed rock are
    # substantially deeper than at the handrail. Keep the drain paths
    # and the gate landing, easing the tight corner just past the gate.
    lips=rock['rows']
    # Rock-side contacts below the horizon are constrained by both
    # h180 views. Above them use the mapped turn, not extrapolated rays.
    for i,(a,b) in enumerate([
        ((216.04,262.18),(218.58,263.60)),
        ((216.01,262.53),(218.54,263.70)),
        ((215.96,262.91),(218.50,263.80)),
        ((215.91,263.265),(218.45,263.90)),
        ((215.79,263.535),(218.38,264.00)),
        ((215.71,263.804),(218.29,264.12)),
        ((215.60,264.085),(218.10,264.30)),
        ((215.31,264.49),(217.81,264.55)),
        ((215.22,264.70),(217.50,264.82)),
        ((215.11,264.94),(217.20,265.04)),
        ((215.00,265.17),(216.86,265.34)),
        ((214.87,265.44),(216.57,265.65)),
        ((214.69,265.73),(216.22,265.88)),
        ((214.50,266.06),(216.035,266.23)),
        ((214.31,266.41),(216.04,266.68))],2):
        lips[i]=section(a,b,lips[i][2],lips[i][7])

    # N013 h135/-25 shows the foot turning toward the drain cover.
    # Fit the lower strip at each nosing and keep the upper strip straight.
    rock['tracks']=[]
    for first,last,width in [(2,7,.32),(13,18,.25)]:
        cuts=np.array(lips[first-1:last+1])
        left=cuts[:,3:5]
        span=cuts[:,5:7]-left
        if first==2:
            x=np.array([216.40,216.56,216.71,216.74,216.71,216.68,216.65])
            u=(x-left[:,0])/span[:,0]
        else:
            foot=np.array([216.215,265.175])
            dx,dy=np.array([214.497,267.962])-foot
            normal=np.array([dy,-dx])
            u=((foot-left)@normal)/(span@normal)
        axis=left+u[:,None]*span
        normal=np.gradient(axis,axis=0)[:,::-1]*[1,-1]
        normal/=np.linalg.norm(normal,axis=1)[:,None]
        fractions=width/(span*normal).sum(axis=1)
        sections=np.round(np.column_stack((u,fractions)),5).tolist()
        rock['tracks'].append([first,last,sections[0][0],sections[-1][0],
                               sections[0][1],sections])
    for e in (west,down,walk,east,rock):
        set_rows(e,e['rows'],e['source'].removeprefix('field: '))
