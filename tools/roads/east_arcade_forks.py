"""Two crossings on the roofed street and the open Y beyond it."""
import numpy as np
from field import section as s


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'osm_123166543.0' not in by:return
    west,bank,coast,branch,side,sea=[by['osm_123166'+key] for key in
        ('543.0','675.0:0','874.0','691.0','752.0:0','815.0')]
    low,mid,high=[by[f'osm_123167178.0:{i}'] for i in (4,5,6)]

    def cross(owner,ring,arms):
        n=owner['nodes'][0]
        x,y,z=nodes[n]
        owner.update(junction=ring,open_sides=[i for e,i,k,extra in arms])
        for e,i,k,extra in arms:
            start=e['nodes'][0]==n
            assert start or e['nodes'][1]==n
            a,b=np.array([ring[i],ring[(i+1)%len(ring)]])
            if not start:a,b=b,a
            t=(a-b)*.38/np.linalg.norm(a-b)
            guide=s([x,y]+t,[x,y]-t,z)
            lip=s(a,b,z)
            if start:
                e.update(shared_start=True,mouth=i,rows=[guide,lip]+extra+e['rows'][k:])
            else:
                e.update(shared_end=True,end_mouth=i,rows=e['rows'][:k]+extra+[lip,guide])
            e.update(keep_sections=True,estimated=True)
            if 'arcade fork' not in e['source']:
                e['source']='field: '+e['source'].removeprefix('field: ')+' + GSI 2201 / aerial arcade fork DEM1 estimated'

    # NW lip follows the two ends of the GSI lines. The covered street
    # bends just south of the white roof. Use the exposed building corners.
    cross(bank,[[775.922,386.352],[778.357,389.323],
                [779.11,389.92],[783.16,386.34],[784.51,384.4],
                [784.57,383.43],[781.63,380.06],[780.35,380.21],
                [776.34,383.85],[776.04,385.01]],[
        (bank,0,19,[s([774.58,387.57],[776.97,390.58],3.955)]),
        (mid,2,16,[s([780.97,391.1],[785.44,387.71],3.774)]),
        (coast,5,201,[s([782.98,378.78],[785.98,382.12],3.712)]),
        (low,7,27,[])])
    # The western lane reaches the covered axis north of the opposite lane.
    cross(high,[[846.32,494.18],[852.05,490.55],[852.556,489.136],
                [850.617,485.802],[849.87,485.57],[843.69,489.02],
                [843.79,490.274],[844.874,492.74],[845.242,492.989]],[
        (high,0,14,[s([847.82,495.18],[852.4,492.24],3.918)]),
        (west,2,168,[]),
        (mid,4,-14,[]),
        (side,6,20,[s([841.58,491.32],[842.66,493.68],4.12)])])
    # No roof on the Y. Keep the southern kerb continuous and the two
    # distinct north corners at the branch, including the clipped corner.
    cross(west,[[893.97,460.90],[895.082,466.495],[898.038,466.893],
                [901.662,462.143],[899.55,457.59],[898.869,457.941]],[
        (west,0,41,[s([891.68,462.35],[893.72,467.32],3.104),
                     s([889.57,463.82],[891.88,468.49],3.15)]),
        (branch,2,110,[s([904.66,466.73],[899.90,469.19],3.099)]),
        (sea,3,72,[])])

    # Keep the offset between the OSM route and the middle of the
    # traversable surface out of the walking path. The west kerb recedes
    # into the open lot after 809,357. No GSI pair under this stretch.
    coast['rows']=coast['rows'][:3]+[
        s([832.94,332.94],[836.05,336.08],2.515),
        s([828.55,337.56],[831.26,340.72],2.654),
        s([825.71,340.61],[828.27,343.61],2.738),
        s([820.54,346.04],[823.04,348.98],2.876),
        s([815.63,350.70],[818.10,353.55],2.986),
        s([809.26,356.83],[811.91,359.47],3.115),
        s([807.97,357.79],[810.21,360.98],3.158),
        s([804.43,360.09],[807.52,363.93],3.221),
        s([798.05,365.59],[800.95,369.48],3.352),
        s([788.38,373.98],[791.51,377.16],3.572),
        s([784.36,377.57],[787.49,380.84],3.658)]+coast['rows'][-3:]
    # Buildings sit closer than one of the GSI lines around x872.
    # Set the edge inside the facade instead of zigzagging per sample.
    west['rows']=west['rows'][:4]+[
        s([887.66,465.03],[890.366,469.515],3.194),
        s([883.484,467.235],[885.75,471.84],3.27),
        s([878.4,470.09],[880.02,474.63],3.371),
        s([876.21,471.53],[878.39,475.46],3.409),
        s([872.13,473.68],[874.36,477.55],3.484),
        s([862.08,479.19],[864.35,482.99],3.67),
        s([858.186,481.215],[860.495,484.553],3.761,center=[859.387,482.951]),
        s([857.76,481.48],[860.491,484.921],3.769,center=[859.071,483.132]),
        s([854.22,483.72],[856.88,486.84],3.843)]+west['rows'][-2:]
    for e in (coast,west,bank,branch,side,sea,low,mid,high):
        for key in ('rounded_corners','survey_sections','measured_sections','max_dem_delta'):
            e.pop(key,None)
