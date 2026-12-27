"""East end of the ferry apron: a shared turn beside the short pier."""
from field import section
from west_turn import set_rows
from east_switchback import relocate


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'osm_890077586.0:2' not in by:return
    quay=by['osm_389515938.0:0']
    bend,pier=[by[f'osm_890077586.0:{i}'] for i in (1,2)]
    walk=by['osm_890077581.0:0']
    a,b=pier['nodes']
    z=quay['paving'][0][2]
    nodes[a][2]=z
    g.nodes[tuple(nodes[a][:2])]=[a,z]
    relocate(g,nodes,b,[726.319,190.064,2.18])
    source='GSI 2201 ferry turn / DEM1 dry edge, pier heights estimated'

    # Match the curved corner and the two open edges of the quay.
    # Retain the existing three bridge hinges and the west landing.
    ring=quay['paving']
    def p(x,y):
        return [x,y,z]
    corner=[p(705.149,204.333),p(705.94,202.48),p(706.412,201.40),
            p(706.80,200.95),p(707.284,200.549),
            p(708.13,200.12),p(709.141,199.832),p(710.12,199.84),
            p(710.989,199.973),p(712.12,200.53),p(720.068,204.485),
            p(722.002,205.422),p(722.898,203.724),p(722.053,203.278),
            p(723.31,200.968),p(719.026,197.846),p(713.14,194.594),
            p(705.16,190.051)]
    ring[10:12]=[p(703.495,209.349),p(704.77,205.876)]
    quay['paving']=ring[:12]+corner+ring[17:]
    walkway=corner.index(p(722.002,205.422))
    jetty=corner.index(p(723.31,200.968))
    hinge=12+len(corner)
    quay['paving_sides']=[5,6,9,10,11]+[12+j for j in range(len(corner))
                                      if j not in (walkway,jetty)]+[hinge+3,hinge+4,hinge+5]
    quay['surface_source']+=' + '+source
    # These rows describe travel inside a single paved surface.
    rows=[bend['rows'][0],section([703.72,205.41],[701.81,204.53],z),
          section([705.34,201.52],[702.81,200.30],z),
          section([706.18,200.35],[703.94,198.30],z),
          section([707.28,199.41],[705.64,196.78],z),
          section([709.13,198.95],[708.86,195.83],z),
          section([711.01,199.14],[711.75,196.12],z),
          section([713.96,200.43],[715.25,197.88],z),
          section([717.92,202.44],[719.09,199.98],z),
          section([719.42,203.09],[720.40,201.25],z)]
    set_rows(bend,rows,source)
    bend.update(on_paving=quay['id'],keep_sections=True)
    bend.pop('shared_start',None)
    # The last dry DEM cells drop off into water. The cap is the
    # mapped 2201 transverse segment, not the OSM parking point.
    def cut(x,y,u,v,h):
        r=section([x,y],[u,v],h)
        r[8]=0
        return r
    set_rows(pier,[section([720.19,202.32],[719.63,202.02],z),
                   section(corner[jetty][:2],corner[jetty+1][:2],z),
                   cut(725.31,197.30,720.66,194.67,2.19),
                   cut(726.52,195.07,721.87,192.49,2.22),
                   cut(727.73,192.98,722.90,190.65,2.21),
                   cut(728.711,191.316,723.927,188.812,2.18)],source)
    pier.update(shared_start=True,flush_start=True,keep_sections=True)
    set_rows(walk,walk['rows'][:4]+[section(corner[walkway+1][:2],corner[walkway][:2],z),
             section([720.06,201.89],[719.76,202.45],z)],walk['source']+' + '+source)
    walk.update(shared_end=True,flush_end=True,keep_sections=True)
