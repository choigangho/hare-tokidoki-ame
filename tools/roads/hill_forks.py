"""N114: the narrow southern ascent meets a through lane below the lamp."""
from east_switchback import relocate
from field import section as s
from arcade_end import junction
from east_passage import cap
from west_turn import set_rows


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if not all(k in by for k in ('LN047','LN087:0','LN138')):return
    stair,east,west=[by[k] for k in ('LN047','LN087:0','LN138')]
    center=nodes[stair['nodes'][1]]
    src='N114 h045/135/270 + N112 h180 + GSI 2221 / landing and rise estimated'
    ring=[[98.42,170.81],[99.32,169.15],[99.10,168.93],
          [99.00,168.64],[97.76,168.63],[97.26,168.77],
          [97.20,170.52],[97.76,170.59]]
    arm=junction(g,center,ring,src,[0,3,5])
    # Follow the tree side of the east descent before it straightens.
    tail=[s([98.79,171.05],[99.61,169.43],63.80),
          s([99.18,171.31],[99.94,169.69],63.66),
          s([99.64,171.56],[100.32,169.91],63.52),
          s([100.16,171.79],[100.73,170.08],63.39),
          s([100.65,171.99],[101.17,170.24],63.25)]
    arm(east,0,tail+east['rows'][9:],east['nodes'][1])
    for k in ('first','last'):east['paved_strip'][k]-=2
    arm(west,5,west['rows'][1:],west['nodes'][1])
    for k in ('first','last'):west['paved_strip'][k]+=1
    # Last two noses turn slightly away from the drop. Leave the
    # horizontal top tread clear of the east arm on its short side.
    rows=stair['rows'][:103]+[
        s([97.70,167.18],[99.01,167.23],63.595,1),
        s([97.72,167.69],[98.98,167.77],63.758,1),
        s([97.75,168.30],[98.97,168.30],63.918,1)]
    cap(nodes,stair,ring,3,rows)

    # N185: inset the last west riser before the pole so both the
    # level passage and the flared bottom of the stair have a landing.
    left,right=by['LN013'],by['LN092-outer']
    j=stair['nodes'][0]
    relocate(g,nodes,j,[83.88,125.98,47.211])
    base=[[83.13,126.56],[84.65,126.53],[84.84,126.46],
          [84.48,125.36],[84.05,125.20],[83.41,125.13],
          [83.22,125.13],[83.22,126.47]]
    arm=junction(g,nodes[j],base,'N185 h000/090/180 + DEM1 / pole apron estimated',[0,2,6])
    arm(stair,0,stair['rows'][1:],stair['nodes'][1])
    set_rows(stair,stair['rows'],'N185 h000/090/180 + world_v11 / DEM1 + '+src)
    cap(nodes,left,base,6,left['rows'][:-4]+[
        s([82.40,126.46],[82.48,125.09],46.91,1),
        s([82.73,126.47],[82.81,125.12],47.075,1),
        s([83.03,126.47],[83.06,125.13],47.211,1),
        s([83.13,126.47],[83.15,125.13],47.211)])
    cap(nodes,right,base,2,right['rows'][:-3])
    for e in (left,right):
        set_rows(e,e['rows'],e['source'].removeprefix('field: ')+' + N185 / apron estimated')
