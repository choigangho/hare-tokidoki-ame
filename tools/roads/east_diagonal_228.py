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
    seam['paving']=[[*p,a] for p in [[874.25,366.47],[875.499,367.73],[876.122,367.122],
        [877.956,368.614],[880.817,366.188],[879.722,364.704],[878.32,363.25]]]
    rows(head,head['rows'][:3]+[
        s([848.14,337.82],[850.65,335.12],2.433),
        s([854.55,344.25],[857.3,341.59],2.47),
        s([857.62,347.63],[860.64,344.62],2.49),
        s([861.235,351.75],[864.36,348.72],2.509,center=[862.41,350.61]),
        s([860.64,352.68],[865.41,349.81],2.518,center=[863.09,351.21]),
        s([861.951,354.089],[869.595,354.167],2.535),
        s([868.07,360.26],[874.16,358.91],2.558),
        s([874.25,366.47],[878.32,363.25],a),guide(head,-1,[-.4,.4])])
    rows(cut,[guide(cut,0,[.31,.27]),s([880.817,366.188],[879.722,364.704],a),
        s([886.14,359.92],[884.38,359.5],2.62),
        s([889.325,355.047],[888.042,353.916],2.569,center=nodes[cut["nodes"][1]][:2])])
    cut['flush_end']=by['gsi_rdcl_141.0']['flush_start']=True
    rows(link,[guide(link,0,[-.36,.36]),s([877.956,368.614],[880.817,366.188],a),
        s([882.97,374.19],[887.407,372.884],2.555),
        s([886.45,377.9],[890.5,375.17],b),guide(link,-1,[-.4,.4])])

    shared(join,join,[.25,.2])
    join['paving']=[[*p,b] for p in [[886.45,377.9],[887.59,379.146],[887.716,378.902],
        [890.646,381.755],[891.622,382.747],[896.801,382.8],
        [897.425,382.07],[891.933,376.49],[890.5,375.17]]]
    rows(tail,[guide(tail,0,[-.35,.35]),s([891.622,382.747],[896.801,382.8],b),
        s([898.701,389.938],[901.328,386.283],2.527),
        s([902.978,393.665],[906.691,392.352],2.528),
        s([903.949,395.27],[907.36,392.71],2.529),
        s([911.875,403.943],[915.08,400.28],2.531),
        s([916.27,408.284],[919.68,404.65],2.533),
        s([922.612,415.1],[926.474,411.212],2.535),
        s([930,421.61],[930,414.149],2.536,center=nodes[tail['nodes'][1]][:2])])
    # The closed end is on the NE side of EPB_0638. No mapped kerbs
    # support the previous automatic U-turn behind the building.
    rows(lane,[guide(lane,0,[-.24,-.24]),s([890.646,381.755],[891.622,382.747],b),
        s([882.38,389.17],[883.163,390.025],2.77),
        s([881.31,389.45],[882.12,390.75],2.795),
        s([880.12,390.32],[881.059,390.74],2.811),
        s([872.19,397.21],[872.89,398.03],2.815),
        s([866.61,402.15],[867.38,403.12],3.173),
        s([859.61,408.36],[860.158,408.938],3.346),
        s([857.182,410.504],[857.42,411.365],3.418)])
