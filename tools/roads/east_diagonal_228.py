"""Narrow lane 228 and the two mouths on the diagonal east of the arcade."""
import numpy as np
from field import section as s
from east_switchback import relocate
from west_turn import set_rows


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'gsi_rdcl_228.0' not in by:return
    head,seam,link,tail=[by[f'osm_485587686.0:{i}'] for i in range(4)]
    stub,cut=[by[f'gsi_rdcl_241.0:{i}'] for i in (0,1)]
    lane,join=by['gsi_rdcl_228.0'],by['join108']
    # The old closest-point snap lay 5 m before the actual alley mouth.
    relocate(g,nodes,link['nodes'][1],[892.76,380.02,2.524])
    relocate(g,nodes,lane['nodes'][0],[891.82,381.51,2.524])
    relocate(g,nodes,lane['nodes'][1],[857.301,410.934,3.418])
    src='GSI 2201 and aerial / 228 kerbs with DEM1 profile estimated'
    def rows(e,parts):
        prefix=head['source'].removeprefix('field: ')+' + ' if e is head else ''
        set_rows(e,parts,prefix+src)
    def guide(e,i,v):
        p=nodes[e['nodes'][i]]
        if i==0:e['shared_start']=True
        else:e['shared_end']=True
        return s(np.add(p[:2],v),np.subtract(p[:2],v),p[2])
    def shared(e,owner,v):
        rows(e,[guide(e,0,v),guide(e,-1,v)])
        e['on_paving']=owner['id']
    a,b=2.584,2.524
    # The map stub and the short OSM split are paths within the same
    # pavement, not separate kerbs. Keep the mapped kink on the north.
    shared(seam,seam,[-.37,.37])
    shared(stub,seam,[.25,.22])
    seam['paving']=[[*p,a] for p in [[874.252,366.475],[875.499,367.73],[876.122,367.122],
        [877.956,368.614],[880.817,366.188],[879.722,364.704],[877.909,362.818]]]
    # The two property lines step northwest together near x=863.
    # Use opposite 2201 banks at each setback, not the two ends of
    # the tile seam. DEM1 has a shallow dip southwest of the turn.
    rows(head,head['rows'][:2]+[
        s([843.129,332.982],[845.774,330.338],2.392,center=[844.454,331.658]),
        s([845.297,335.185],[847.941,332.54],2.383,center=[846.61,333.871]),
        s([848.274,338.21],[850.919,335.565],2.36,center=[849.605,336.88]),
        s([850.909,340.886],[853.688,338.107],2.353,center=[852.288,339.507]),
        s([853.916,343.942],[856.849,341.009],2.402,center=[855.412,342.446]),
        s([854.286,343.946],[857.044,341.188],2.406,center=[855.606,342.626]),
        s([857.249,347.274],[860.324,344.199],2.43,center=[858.772,345.75]),
        s([859.248,349.518],[862.536,346.229],2.461,center=[860.816,347.95]),
        s([861.235,351.75],[864.846,348.35],2.49,center=[862.693,350.378]),
        s([860.486,352.601],[864.471,348.837],2.49,center=[862.757,350.456]),
        s([861.951,354.089],[865.81,350.23],2.495,center=[864.001,352.039]),
        s([865.799,357.963],[869.595,354.167],2.53,center=[867.699,356.063]),
        s([869.601,361.792],[873.335,358.058],2.571,center=[871.465,359.928]),
        s([874.252,366.475],[877.909,362.818],a),guide(head,-1,[-.4,.4])])
    g.mark_paired_margins(head['rows'][1:-1])
    rows(cut,[guide(cut,0,[.31,.27]),s([880.817,366.188],[879.722,364.704],a),
        s([886.14,359.92],[884.38,359.5],2.62),
        s([889.325,355.047],[888.042,353.916],2.569,center=nodes[cut["nodes"][1]][:2])])
    cut['flush_end']=by['gsi_rdcl_141.0']['flush_start']=True
    rows(link,[guide(link,0,[-.36,.36]),s([877.956,368.614],[880.817,366.188],a),
        s([884.511,375.78],[887.407,372.884],2.544,center=[886.032,374.259]),
        s([884.574,375.849],[887.78,372.642],2.544,center=[886.098,374.324]),
        s([886.776,378.256],[890.173,374.859],b),guide(link,-1,[-.4,.4])])

    shared(join,join,[.25,.2])
    join['paving']=[[*p,b] for p in [[886.776,378.256],[887.59,379.146],[887.716,378.902],
        [890.646,381.755],[891.622,382.747],[896.801,382.8],
        [897.425,382.07],[891.933,376.49],[890.173,374.859]]]
    rows(tail,[guide(tail,0,[-.35,.35]),s([891.622,382.747],[896.801,382.8],b),
        s([898.189,389.418],[901.328,386.283],2.53,center=[899.735,387.872]),
        s([898.701,389.938],[901.843,386.796],2.529,center=[900.254,388.385]),
        s([902.978,393.665],[905.857,390.787],2.508,center=[904.281,392.362]),
        s([903.794,395.013],[906.942,391.866],2.503,center=[905.328,393.48]),
        s([903.975,395.299],[906.807,392.467],2.503,center=[905.553,393.721]),
        s([907.683,399.355],[910.72,396.321],2.523,center=[909.309,397.729]),
        s([911.875,403.943],[915.233,400.587],2.531,center=[913.594,402.227]),
        s([916.159,408.175],[919.61,404.724],2.533,center=[917.914,406.42]),
        s([916.624,408.163],[919.843,404.944],2.533,center=[918.139,406.648]),
        s([922.612,415.1],[926.474,411.212],2.522,center=[924.54,413.158]),
        s([930,421.655],[930,414.149],2.536,center=[930,418.56])])
    # The survey clips the exit obliquely. Continue the approach
    # bearing to x=930 instead of using the former off-axis endpoint.
    relocate(g,nodes,tail['nodes'][1],tail['rows'][-1][:3])
    g.mark_paired_margins(link['rows'][1:-1])
    g.mark_paired_margins(tail['rows'][2:])
    # The closed end is on the NE side of EPB_0638. No mapped kerbs
    # support the previous automatic U-turn behind the building.
    rows(lane,[guide(lane,0,[-.24,-.24]),s([890.646,381.755],[891.622,382.747],b),
        # The two recesses at the doorway are staggered. Cut across
        # the 2201 banks normal to the long wall, keeping the walking
        # line inside the throat rather than chasing each recess.
        s([882.653,388.985],[883.397,389.824],2.763,center=[883.008,389.386]),
        s([882.326,389.28],[883.375,390.462],2.773,center=[882.636,389.63]),
        s([882.163,389.428],[883.162,390.553],2.778,center=[882.43,389.729]),
        s([881.29,389.153],[882.705,390.746],2.789,center=[881.971,389.92]),
        s([880.549,389.809],[881.743,391.153],2.805,center=[881.009,390.326]),
        s([880.243,390.081],[880.931,390.856],2.811,center=[880.642,390.53]),
        s([879.464,390.77],[880.16,391.553],2.812,center=[879.77,391.115]),
        s([872.182,397.22],[872.944,398.079],2.815),
        s([866.591,402.171],[867.404,403.088],3.173),
        s([859.802,408.184],[860.678,409.171],3.34,center=[860.171,408.599]),
        s([859.503,408.449],[860.034,409.048],3.35,center=[859.817,408.803]),
        s([857.182,410.504],[857.42,411.365],3.418)])
    g.mark_paired_margins(lane['rows'][1:])
