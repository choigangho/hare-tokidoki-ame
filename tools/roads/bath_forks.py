"""Bathhouse access from the ridge to the paired N216 steps."""
import numpy as np
from arcade_end import junction
from east_passage import cap
from field import bath_xy, section as s
from west_turn import set_rows


def local(points):
    return [np.round(bath_xy(u,v),3).tolist() for u,v in points]


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'N216-apron' not in by:return
    west,east,spur,turn,blind=[by[k] for k in
        ('R44w','R44e','chimney-in','chimney','chimney-stop')]
    src='GSI 2201 + BathLane.chimney_route / ridge mouth estimated'
    # The GSI through edges are nearly straight. Preserve their separate
    # tangents across the narrow downhill opening behind the houses.
    ring=[[171.36,113.74],[171.93,112.56],[171.88,112.41],
          [171.79,112.17],[170.79,111.74],[170.60,111.67],
          [170.45,111.61],[169.74,112.97],[170.51,113.35]]
    arm=junction(g,nodes[east['nodes'][0]],ring,src,[0,3,6])
    # The first old cut doubled back toward the new level mouth.
    arm(east,0,east['rows'][3:],east['nodes'][1])
    arm(spur,3,spur['rows'][3:],spur['nodes'][1])
    cap(nodes,west,ring,6,west['rows'][:-3])
    set_rows(west,west['rows'],west['source'].removeprefix('field: ')+' + '+src)
    # The continuation to y=99.52 narrows on the far side of the
    # turn. Do not let its first section intrude into the east passage.
    ring=[[175.27,103.47],[175.35,102.51],[175.23,102.43],
          [175.11,102.38],[174.46,102.21],[174.24,102.50],
          [174.06,102.96],[173.86,103.88],[174.95,104.15],[175.05,103.76]]
    arm=junction(g,nodes[turn['nodes'][0]],ring,src,[0,3,7])
    arm(turn,0,turn['rows'][5:],turn['nodes'][1])
    arm(blind,3,blind['rows'][2:],blind['nodes'][1])
    cap(nodes,spur,ring,7,spur['rows'][:-3]+[
        s([174.69,105.00],[173.65,104.73],19.94),
        s([174.80,104.58],[173.76,104.30],19.93)])
    set_rows(spur,spur['rows'],src)
    set_rows(blind,blind['rows'],src+' / DEM1 terrace trend continued below y=100, estimated')

    lane,link,left,right=[by[k] for k in
        ('BathLane','N216-apron','N216-west','N216-east')]
    src='N216 h045/315 + N214 h270 + BathSteps / throat and lips estimated'
    # Keep the slight lateral shift of the main lane below the west
    # stair wall. Only the central opening leads to the recessed foot.
    ring=local([(-2.94,-.41),(-2.94,.55),(-3.39,.60),(-3.91,.78),
                (-3.91,-.13),(-3.78,-.26),(-3.10,-.30)])
    arm=junction(g,nodes[lane['nodes'][0]],ring,src,[0,3,5])
    arm(lane,0,lane['rows'][3:],lane['nodes'][1])
    arm(link,5,[],link['nodes'][1])
    cap(nodes,turn,ring,3,turn['rows'][:-4])
    # The level junction has consumed part of the old descent. Follow
    # the shorter bank around the corner to avoid a lip on the inside.
    rows=turn['rows']
    end=next(i for i,r in enumerate(rows) if r[0]>=178.75)
    banks=np.array(rows[1:end+1])[:,3:7].reshape(-1,2,2)
    run=np.cumsum(np.linalg.norm(np.diff(banks,axis=0),axis=2).min(axis=1))
    for r,d in zip(rows[2:end],run[:-1],strict=True):
        r[2]=round(float(rows[1][2]+(rows[end][2]-rows[1][2])*d/run[-1]),3)
    set_rows(turn,rows,src+' + BathLane / shorter bank grade estimated')
    # The opposite flights are staggered. East turns behind a closed
    # white gate; west runs close to the low parapet on the lane.
    ring=local([(-3.79,-.34),(-3.89,-1.28),(-3.51,-1.34),
                (-3.17,-1.43),(-3.06,-.50),(-3.10,-.40),(-3.78,-.36)])
    arm=junction(g,nodes[left['nodes'][0]],ring,src,[0,3,5])
    arm(left,0,left['rows'][1:],left['nodes'][1])
    arm(right,3,right['rows'][1:],right['nodes'][1])
    cap(nodes,link,ring,5,link['rows'])
    # The initial footprint trim clipped the top step diagonally. In the
    # B2381 recess the wall is at u=.76; the landing ends at u=.65.
    for row,u,skew in zip(right['rows'][-2:],[.13,.65],[.04,0],strict=True):
        row[3:7]=[v for pt in local([(u-skew,-1.93),(u+skew,-.91)]) for v in pt]


def pole_turn(g,nodes,houses):
    """N204 looks along the stone side. N206 looks across the T."""
    from east_switchback import relocate
    by={e['id']:e for e in g.edges}
    if 'bath-exit' not in by:return
    north,south,out=[by[k] for k in ('road45:0','road45:1','bath-exit')]
    hub=[202.65,112.04,14.84]
    relocate(g,nodes,out['nodes'][1],hub)
    def guide(x,y):
        return s([hub[0]+x,hub[1]+y],[hub[0]-x,hub[1]-y],hub[2])
    # Above the pole the uphill return is occluded. Keep the upper GSI
    # approach and vary the radii independently inside the B2393 corner.
    stations=[
        (203.05,115.01,201.79,114.46,15.76),
        (203.39,114.77,202.05,114.17,15.61),
        (203.77,114.48,202.37,113.94,15.46),
        (204.13,114.12,202.72,113.72,15.32),
        (204.37,113.77,202.98,113.54,15.21),
        (204.49,113.44,203.12,113.38,15.14),
        (204.48,113.12,203.16,113.26,15.10),
        (204.37,112.83,203.14,113.15,15.06),
        (204.18,112.55,203.06,113.04,15.01),
        (203.93,112.31,202.89,112.95,14.96),
        (203.59,112.14,202.56,112.84,14.91)]
    rows=[s([x,y],[u,v],z) for x,y,u,v,z in stations]
    set_rows(north,north['rows'][:11]+rows+[guide(.24,-.20)],
             'N203/204/206 fork + GSI 2201 upper approach / hidden return estimated')
    north['keep_sections']=True
    # Red corner and grey facade turn separately. Keep the N225 repair
    # and its shallow seam further downhill.
    toe=s([203.69,111.61],[202.74,110.98],14.77)
    south['rows'][:5]=[guide(.26,.18),toe,
        s([203.86,111.43],[202.87,110.86],14.68),
        s([204.00,111.23],[203.00,110.75],14.595),
        s([204.17,111.00],[203.12,110.62],14.505)]
    # Distribute the remaining drop on the short inner edge, passing
    # continuously over the blue cover and the repaired concrete below.
    south['keep_sections']=True
    for r,h in zip(south["rows"][5:10],[14.42,14.328,14.175,14.155,13.995],strict=True):
        r[2]=h
    out['rows'][-1]=guide(-.20,.24)
    r=rows[-1]
    out['paving_center']=hub
    out['paving']=out['paving'][:2]+[
        [202.51,111.14,14.862],[202.61,111.07,14.82],
        toe[5:7]+[toe[2]],toe[3:5]+[toe[2]],
        [203.56,111.75,14.812],[203.50,111.85,14.844],
        [203.49,111.92,14.862],[203.52,112.01,14.884],
        r[3:5]+[r[2]],r[5:7]+[r[2]],
        [202.34,112.62,14.91],[202.02,112.26,14.90]]
    out['paving_sides']=[1,2,3,5,6,7,8,9,11,12,13]

    # N203/204: the two projecting house corners conceal the descent.
    # Keep the mapped buildings intact and flag the inferred limits.
    houses.extend([
        ['N204-grey-est',14.80,[[203.71,111.98],[204.38,110.90],
                                [204.92,109.14],[205.50,109.81],
                                [205.24,110.78],[205.42,111.56],[204.52,112.38]],None],
        ['N204-red-est',14.63,[[201.45,109.12],[202.94,109.40],
                               [202.70,110.87],[202.43,110.94],[201.56,109.94]],None]])
