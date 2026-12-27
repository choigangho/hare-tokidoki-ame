"""Small fork at the uphill end of court568, below the gate593 steps."""
from east_fork572 import landing
from field import section
from west_turn import set_rows


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'osm_403817511.0:7' not in by:return
    west,blind=[by[f'osm_403817511.0:{i}'] for i in (6,7)]
    hill=by['osm_683812142.0']
    n=blind['nodes'][0]

    def cut(x,y,u,v,z):
        return section([x,y],[u,v],z)

    def put(e,rows):
        source='court589 / OSM, aerial and DEM1; fork margins estimated'
        if e is not blind:source+=' / '+e['source'].removeprefix('field: ')
        set_rows(e,rows,source)
        e['keep_sections']=True

    # Fade the court width towards the fork. Neither the abrupt pinch
    # west of the node nor the widening mid-spur has paired GSI lines.
    put(west,west['rows'][:-15]+[
        cut(585.24,317.63,586.03,315.97,18.943),
        cut(586.07,317.95,586.78,316.37,18.955),
        cut(586.75,318.22,587.43,316.76,18.966)])
    put(blind,[
        cut(587.23,319.94,588.56,320.52,18.985),
        cut(586.76,321.03,588.13,321.61,19.010),
        cut(586.22,322.28,587.64,322.85,19.091),
        cut(585.81,323.39,587.13,323.93,19.236),
        cut(585.48,324.46,586.62,324.94,19.384),
        *blind['rows'][-7:]])
    # The original inside bank doubled back at the first dogleg. Turn
    # the outer bank earlier, and let the inner one climb past the tree.
    put(hill,[
        cut(590.22,320.03,590.91,318.51,18.997),
        cut(591.67,320.70,592.39,319.07,19.025),
        cut(593.04,321.33,593.82,319.64,19.052),
        cut(593.86,321.76,594.81,320.09,19.071),
        cut(594.30,322.08,595.55,320.57,19.086),
        cut(594.56,322.42,596.08,321.08,19.098),
        cut(594.69,322.84,596.41,321.70,19.110),
        cut(594.72,323.25,596.55,322.38,19.125),
        cut(594.68,323.94,596.57,323.37,19.152),
        cut(594.55,325.47,596.43,325.38,19.214),
        cut(594.45,326.84,596.29,326.87,19.278),
        cut(594.43,327.83,596.24,327.97,19.336),
        cut(594.52,328.70,596.26,328.60,19.377),
        cut(594.74,329.42,596.39,329.04,19.401),
        cut(595.10,330.05,596.66,329.46,19.424),
        cut(595.63,330.76,597.03,329.89,19.453),
        *hill['rows'][55:]])
    landing(nodes,n,[[587.57,319.10],[588.91,319.70],[589.18,319.64],
                     [589.46,319.69],[590.10,318.19],[589.05,317.75],
                     [587.96,317.05],[587.26,318.45],[587.51,318.68]],
            [(blind,0),(hill,3),(west,6)])
