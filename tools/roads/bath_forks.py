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
    arm(east,0,east['rows'][2:],east['nodes'][1])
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
    for e in (spur,blind):
        set_rows(e,e['rows'],src+' / relative DEM1 at closed end')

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
    set_rows(turn,turn['rows'],src+' + BathLane / DEM1')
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
