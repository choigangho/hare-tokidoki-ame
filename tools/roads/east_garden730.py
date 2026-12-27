"""The two closed GSI ends below the garden and the adjacent OSM footway."""
from east_fork572 import landing
from east_switchback import relocate
from field import section
from west_turn import set_rows


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'osm_679798404.0' not in by:return
    west=by['osm_679798404.0']
    north,south=[by[f'osm_679798406.0:{i}'] for i in (1,2)]
    stair=by['osm_680495524.0']
    a,w=west['nodes']
    end=south['nodes'][1]
    relocate(g,nodes,a,[729.86,496.07,15.52])
    relocate(g,nodes,w,[716.565,499.593,15.66])
    relocate(g,nodes,end,[726.042,483.119,15.62])

    def cut(x,y,u,v,z):
        r=section([x,y],[u,v],z)
        r[8]=0
        return r

    def put(e,rows):
        set_rows(e,rows,'garden730 / GSI 2221 closed edges + DEM1, corner radii and access estimated')
        e['keep_sections']=True

    put(north,north['rows'][:2]+[
        cut(734.34,508.02,732.35,508.56,15.51),
        cut(733.18,503.99,731.17,504.54,15.51),
        cut(732.03,499.99,730.00,500.55,15.53)])
    put(west,[
        cut(725.50,495.891,726.13,498.418,15.54),
        cut(721.00,497.194,721.58,499.501,15.55),
        cut(717.40,498.237,717.88,500.382,15.57),
        cut(716.329,498.547,716.801,500.639,15.66)])
    put(south,[
        cut(729.61,491.57,727.38,492.12,15.55),
        cut(728.58,487.99,726.42,488.62,15.64),
        cut(727.72,485.00,725.59,485.60,15.64),
        cut(727.093,482.823,724.991,483.415,15.62)])
    landing(nodes,a,[[727.73,495.246],[728.41,497.875],[728.94,497.749],
                     [729.17,497.83],[729.33,498.27],[731.37,497.69],
                     [730.35,494.14],[728.05,494.55],[728.16,494.98],[728.04,495.155]],
            [(west,0),(north,4),(south,6)])

    # No paired margins here. On the estimated 1.9 m OSM strip, trace
    # the DEM1 contours halfway up each assumed rise (15.43..14.63 m)
    # separately on both sides. These are not surveyed stair noses.
    noses=[
        (744.258,511.331,743.803,509.488,15.35),
        (744.537,511.276,744.307,509.388,15.19),
        (744.815,511.221,744.691,509.312,15.03),
        (745.135,511.158,745.090,509.233,14.87),
        (745.533,511.079,745.503,509.152,14.71),
        (745.926,511.001,745.924,509.068,14.55)]
    rows=stair['rows'][:4]+[section((x,y),(u,v),z,1) for x,y,u,v,z in noses]+stair['rows'][-2:]
    set_rows(stair,rows,'garden730 / OSM 680495524 footway, DEM1 contours, steps and width estimated')
    stair['keep_sections']=True
