"""Unify the three GSI 2701 arms at the car park west of the market."""
from east_fork572 import landing
from east_switchback import relocate
from field import section
from west_turn import set_rows


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'join106' not in by:return
    east,west=[by[f'osm_123166752.0:{i}'] for i in (0,1)]
    approach=by['gsi_rdcl_211.0:1']
    neck=by['join106']
    n,a=neck['nodes']
    assert approach['nodes'][1]==n and west['nodes'][0]==a==east['nodes'][1]
    # The OSM and GSI nodes were both inside the same carriageway.
    # Move the split to the real setback near EPB_0450, not a second deck.
    relocate(g,nodes,a,[825.70,498.80,4.79])
    relocate(g,nodes,n,[829.855,510.57,4.83])

    def cut(x,y,u,v,z,measured=True):
        r=section([x,y],[u,v],z)
        r[8]=int(not measured)
        return r

    def put(e,rows):
        source='parking826 / GSI 2201 + 2701, DEM1 / corner and setback interpolation estimated'
        if e is not neck:source+=' / '+e['source']
        set_rows(e,rows,source)
        e['keep_sections']=True

    # Keep the east shop crossing and western stair court mouths unchanged.
    put(east,east['rows'][:-39]+[
        cut(836.75,493.32,837.74,495.79,4.35),
        cut(835.49,493.87,836.54,496.31,4.42),
        cut(832.54,494.91,833.72,497.52,4.56),
        cut(829.91,495.84,831.08,498.65,4.69)])
    put(west,[
        cut(820.75,498.12,821.63,501.39,4.91),
        cut(816.50,499.13,817.41,502.53,5.03),
        cut(813.43,499.86,814.43,503.33,5.12),
        cut(812.25,500.14,812.97,503.72,5.15),
        cut(811.25,500.49,811.86,503.89,5.17,False),
        cut(810.37,500.79,811.42,503.87,5.19),
        cut(809.17,501.21,810.18,504.28,5.20)]+west['rows'][62:])

    # The west bank steps inward ~0.6 m; only round the short transition.
    split=cut(831.38,510.52,828.33,510.62,4.83)
    put(approach,approach['rows'][:-60]+[
        cut(835.14,523.15,832.59,523.82,5.01,False),
        cut(834.61,521.38,832.08,522.18,4.98),
        cut(833.90,518.96,831.28,519.71,4.94),
        cut(833.07,516.18,830.37,516.91,4.90),
        cut(832.11,512.98,829.32,513.67,4.86),
        split])
    put(neck,[split,
              cut(831.25,510.19,828.15,510.27,4.827,False),
              cut(831.16,509.96,827.94,510.13,4.824,False),
              cut(831.04,509.66,827.63,510.00,4.82,False),
              cut(830.89,509.29,827.43,509.71,4.817,False),
              cut(830.71,508.83,827.28,509.37,4.814,False),
              cut(830.34,507.90,826.96,508.39,4.81),
              cut(829.52,505.82,826.33,506.44,4.78),
              cut(828.43,503.06,825.43,503.64,4.76),
              cut(827.89,501.70,824.96,502.21,4.77)])
    landing(nodes,a,[[823.24,497.53],[824.01,500.75],[824.27,500.71],[824.43,500.77],
                     [824.53,500.91],[824.64,501.22],[827.53,500.79],
                     [827.72,500.45],[828.31,499.88],[828.65,499.69],
                     [829.26,499.43],[828.31,496.32],[826.14,496.84]],
            [(west,0),(neck,5),(east,10)])
