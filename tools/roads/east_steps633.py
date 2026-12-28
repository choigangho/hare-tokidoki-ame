"""Two staggered alley landings beyond the railway underpass."""
import numpy as np
from east_fork572 import landing
from east_switchback import relocate
from field import section
from west_turn import set_rows


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'join95' not in by:return
    low,mid,high=[by[f'osm_123167254.0:{k}'] for k in range(3)]
    tube,west,east,link=[by[k] for k in ('osm_679798425.0','osm_403822730.0',
                                          'gsi_rdcl_73.0','join95')]
    a,b=mid['nodes']
    relocate(g,nodes,a,[634.21,337.70,10.55])
    relocate(g,nodes,b,[631.46,341.88,11.55])

    def put(e,rows):
        source='steps633 / GSI 2221 + 2711, DEM1 estimated heights and treads'
        if e in (tube,west,high):source+=' / '+e['source'].removeprefix('field: ')
        set_rows(e,rows,source)
        e['keep_sections']=True

    def cut(x,y,u,v,z,step=0):
        return section([x,y],[u,v],z,step)

    # Keep the lower flight clear of the crossing. Bend the level passage
    # towards the transverse line at the mapped north exit.
    top=cut(636.961,325.035,638.428,326.277,7.58)
    top[8]=0
    relocate(g,nodes,low['nodes'][0],top[:3])
    rows=tube['rows'][:17]+[
        cut(644.18,316.03,646.39,317.39,4.18),
        cut(643.41,316.81,645.52,318.46,4.18),
        cut(642.46,317.67,644.45,319.48,4.18),
        cut(641.22,318.99,643.21,320.80,4.18)]
    # Use the dry lip elevation (7.56 m DEM1), with a flat
    # run-out before the first exposed flight.
    for i in range(1,22):
        t=i/21
        rows.append(section((1-t)*np.array([641.22,318.99])+t*np.array([637.46,324.31]),
                            (1-t)*np.array([643.21,320.80])+t*np.array([639.03,325.54]),4.18+3.40*t,1))
    put(tube,rows+[top])
    # Two separate changes of heading. Steps stop short of both turns.
    put(low,[top,
        cut(636.53,325.68,638.01,326.91,7.58),
        cut(636.29,326.05,637.77,327.28,7.74,1),
        cut(636.07,326.38,637.55,327.61,7.90,1),
        cut(635.86,326.69,637.35,327.91,8.07,1),
        cut(635.67,326.98,637.16,328.20,8.24,1),
        cut(635.49,327.25,636.98,328.47,8.41,1),
        cut(635.31,327.52,636.80,328.74,8.58,1),
        cut(635.10,327.84,636.62,329.03,8.75,1),
        cut(634.81,328.27,636.48,329.27,8.92,1),
        cut(634.42,329.05,636.53,329.38,8.92),
        cut(634.52,329.72,636.75,329.90,8.92),
        cut(634.88,330.43,636.97,330.27,9.08,1),
        cut(635.26,331.14,637.23,330.73,9.24,1),
        cut(635.55,331.68,637.46,331.14,9.406,1),
        cut(635.81,332.16,637.70,331.56,9.574,1),
        cut(636.05,332.61,637.96,332.01,9.738,1),
        cut(636.17,333.02,638.23,332.62,9.89,1),
        cut(635.98,333.44,638.28,333.20,9.89),
        cut(635.69,333.88,637.90,333.94,10.05,1),
        cut(635.38,334.35,637.53,334.52,10.22,1),
        cut(635.02,334.90,637.15,335.11,10.39,1),
        cut(634.65,335.46,636.73,335.77,10.55,1),
        cut(634.21,336.13,636.24,336.54,10.55)])
    # Only the first and last tread of this short flight have spare run.
    put(mid,[cut(632.86,338.20,634.31,339.33,10.71,1),
             cut(632.62,338.56,634.08,339.68,10.875,1),
             cut(632.41,338.88,633.87,340.01,11.044,1),
             cut(632.22,339.17,633.66,340.33,11.214,1),
             cut(632.02,339.47,633.44,340.67,11.384,1),
             cut(631.77,339.85,633.19,341.05,11.55,1),
             cut(631.58,340.14,633.04,341.28,11.55)])
    put(high,[cut(629.63,342.75,631.22,343.95,11.704,1),
              cut(629.25,343.24,630.82,344.42,11.857,1),
              cut(628.84,343.77,630.39,344.92,12.008,1),
              cut(628.38,344.36,629.92,345.47,12.158,1),
              cut(627.89,345.00,629.41,346.07,12.309,1),
              cut(627.38,345.66,628.89,346.68,12.459,1),
              cut(626.87,346.32,628.38,347.28,12.609,1),
              cut(626.39,346.94,627.85,347.90,12.766,1),
              cut(625.87,347.75,627.33,348.66,12.925,1),
              *high['rows'][10:]])
    # Follow the western eaves. Finish the descent before turning NE.
    r=west['rows'][:-48]
    for i,t in enumerate([.15,.22,.28,.34,.405,.47,.54,.61,.68,.75,.82,.89,.96],1):
        r.append(section([626.81-1.61*t,328.167+8.50*t],
                         [628.86-2.02*t,328.12+7.86*t],round(14.729-2.059*i/13,3),1))
    put(west,r+[
        cut(625.02,337.20,626.84,336.38,12.67),
        cut(625.10,337.70,626.93,336.81,12.67),
        cut(625.49,338.20,627.35,337.21,12.67),
        cut(626.27,338.91,628.02,337.75,12.67),
        cut(627.06,339.62,628.68,338.28,12.52,1),
        cut(627.81,340.29,629.41,338.86,12.36,1),
        cut(628.29,340.72,629.88,339.24,12.20,1),
        cut(628.67,341.06,630.23,339.52,12.04,1),
        cut(629.01,341.37,630.54,339.77,11.88,1),
        cut(629.34,341.67,630.83,340.00,11.72,1),
        cut(629.67,341.97,631.11,340.23,11.55,1),
        cut(629.86,342.14,631.26,340.35,11.55)])
    # Move the redundant snap node up the lane so the link can share
    # both ends with its neighbours without folding back on itself.
    seam=cut(637.21,339.14,636.16,340.40,11.04)
    relocate(g,nodes,link['nodes'][0],seam[:3])
    put(east,east['rows'][:-13]+[
        cut(639.25,341.17,638.19,342.39,11.36),
        cut(638.61,340.53,637.56,341.77,11.36),
        cut(637.97,339.90,636.91,341.13,11.20,1),
        cut(637.44,339.37,636.38,340.62,11.04,1),seam])
    put(link,[seam,cut(636.76,338.69,635.72,339.97,10.87,1),
              cut(636.31,338.24,635.29,339.55,10.71,1),
              cut(635.92,337.86,634.91,339.18,10.55,1),
              cut(635.73,337.67,634.73,339.01,10.55)])
    east['kind']=link['kind']='계단'
    # Matched straight banks either side of the lower landing. Retain
    # separate stations: the treads cross the lane at a slight skew.
    for edge,span in ((low,low['rows'][-5:]),(mid,mid['rows'])):
        for r in span:
            r[3]=round(636.263-(r[4]-333.006)*4.885/7.438,3)
            r[5]=round(638.482-(r[6]-333.029)*2.882/4.512,3) if edge is low else round(634.6-(r[6]-338.881)*3.007/4.634,3)
            r[:2]=[round((r[k]+r[k+2])/2,3) for k in (3,4)]
            r[8]=0
    landing(nodes,a,[[633.10,337.82],[634.60,338.881],
                     [635.60,337.541],[633.84,336.70]],[(mid,0),(link,1),(low,2)])
    landing(nodes,b,[[630.003,342.271],[631.593,343.515],
                     [632.88,341.53],[631.378,340.444]],[(high,0),(mid,2),(west,3)])


def blind636(g,nodes):
    """Map the capped passage between EPB_0282 and EPB_0287."""
    from east_f012 import profile
    by={e['id']:e for e in g.edges}
    if 'gsi_rdcl_73.0' not in by:return
    east,west=by['gsi_rdcl_156.0'],by['gsi_rdcl_73.0']
    n=east['nodes'][1]
    assert n==west['nodes'][0]
    relocate(g,nodes,n,[645.10,348.08,11.51])
    ring=[[644.001,348.060],[645.100,349.176],[646.221,348.083],[645.068,346.958]]
    west['rows']=west['rows'][6:]
    east['rows'][-1][2]=11.54
    east['keep_sections']=True
    # Flat up to the end of the house, then a steep bank. DEM samples
    # across the lane agree on the rise but cannot resolve single steps.
    left=[ring[0],[640.510,351.830],[635.896,356.938]]
    right=[ring[1],[642.606,351.851],[636.749,357.929]]
    rows=profile(left,right,[(0,11.51,0),(2.4,11.56,0),(5.45,11.63,0),
        (7.25,12.27,4),(8.3,12.75,3),(9.54,13.56,5),
        (10.76,14.40,5),(11.95,15.23,5),(12.13,15.23,0)])
    end=rows[-1]
    j=g.node(end[:2],end[2])[0]
    assert j==len(nodes)
    nodes.append(end[:3])
    e=dict(id='steps633:yard',nodes=[n,j],kind='계단',layer=0,keep_sections=True)
    set_rows(e,rows,'GSI 2221 closed end (636,357), DEM1 / upper steps and access estimated')
    landing(nodes,n,ring,[(e,0),(east,1),(west,3)])
    g.edges.append(e)
