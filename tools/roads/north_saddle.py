"""N008 to N013: a short bench between two separate hillside forks."""
import numpy as np
from arcade_end import junction
from east_passage import cap
from field import section as s
from survey import world


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'LN021' not in by:return
    link,ramp,up,west,low=[by[k] for k in ('LN021','LN026','LN117','LN044','LN105')]
    # The old stair and ramp both extended over the wide mouth of
    # LN021. The two outside corners follow separate GSI 2221 turns.
    top=[[213.97,275.87],[215.73,277.30],[216.12,277.74],
         [218.12,275.27],[217.79,274.86],[214.03,275.77]]
    arm=junction(g,nodes[link['nodes'][0]],top,
                 'N008 h180 h225 / GSI 2221 / DEM1 and world_v11 / hidden fork estimated')
    # Keep the upper steps at the pole. Redistribute the first flight
    # between the new oblique lip and the old narrow end beside the roof.
    old=up['rows']
    def stations(a,j):
        q=np.array([row[j:j+2] for row in old[:11]])
        run=np.linalg.norm(np.diff(q,axis=0),axis=1)
        f=np.cumsum(run)/run.sum()
        return a+np.outer(f,q[-1]-a)
    steps=[s(l,r,row[2],1) for l,r,row in
           zip(stations(top[0],3),stations(top[1],5),old[1:11],strict=True)]
    arm(up,0,steps+old[11:],up['nodes'][1])
    arm(ramp,2,[s([216.58,278.26],[218.57,275.83],40.232),
                s([217.02,278.75],[219.01,276.38],40.337)]+ramp['rows'][12:],ramp['nodes'][1])

    # LN021: the DEM at the east wall is over 1 m below the opposite
    # side. Follow the longitudinal bench in world_v11 instead.
    lane=next(l for l in world['lanes'] if l['id']=='LN021')
    bench=lane['segs'][1]
    rows=[s([217.54,274.53],[214.08,275.48],39.951,1),
          s([217.30,274.15],[214.14,275.11],39.762,1),
          s([217.08,273.81],[214.21,274.73],bench['z'][0]),
          s([216.39,272.74],[214.47,273.34],bench['z'][1])]
    # Keep the lower return off the oblique spur to the west. The
    # modelled level at N013 is lower than the old source flight.
    for a,b,z in [
        ((216.18,272.42),(214.55,272.91),39.57),
        ((216.01,272.15),(214.63,272.48),39.41),
        ((215.85,271.90),(214.56,272.18),39.25),
        ((215.70,271.67),(214.37,272.03),39.09),
        ((215.56,271.45),(214.17,271.88),38.92),
        ((215.42,271.23),(213.96,271.73),38.75),
        ((215.29,271.03),(213.74,271.56),38.58),
        ((215.16,270.83),(213.52,271.40),38.414),
        ((215.03,270.63),(213.31,271.24),38.25),
        ((214.91,270.44),(213.10,271.08),38.091)]:
        rows.append(s(a,b,z,1))
    arm(link,4,rows,link['nodes'][1])
    link['steps']=sum(r[7] for r in rows)

    bottom=[[212.95,268.97],[212.77,270.83],[212.91,270.94],
            [214.81,270.29],[215.025,269.47],[213.04,269.08]]
    join=junction(g,nodes[west['nodes'][0]],bottom,
                  'GSI 2221 / world_v11 LN044 / foot and heights estimated')
    # Separate the final vertical faces from the landing seams.
    link['rows'].append(s([214.86,270.365],[213.005,271.01],38.091))
    cap(nodes,link,bottom,2,link['rows'])
    cap(nodes,low,bottom,4,low['rows'][:-1]+[s([213.06,268.995],[215.05,269.36],38.091)])
    # Compress only the foot of the west stair, leaving its diagonal
    # upper turn and house approach at their surveyed positions.
    flight=next(l for l in world['lanes'] if l['id']=='LN044')['segs'][0]
    # The lower level requires one more rise than the source. Preserve
    # its wider ends, reserving at least 21 cm on the tighter bank.
    edges=np.array(flight['edges_t'])
    weights=np.diff(np.interp(np.linspace(0,len(edges)-1,18),np.arange(len(edges)),edges))
    fraction=np.cumsum(weights)/weights.sum()
    run=[]
    for i,(r,t) in enumerate(zip(west['rows'][1:18],fraction,strict=True),1):
        x=212.95-.21*i-(4.075-.21*17)*t
        y=212.77-.21*i-(3.88-.21*17)*t
        run.append(s([x,268.92+max(0,212.36-x)*.043],
                     [y,270.14+max(0,y-211.85)*.75-max(0,211.85-y)*.0105],r[2],1))
    join(west,0,run+west['rows'][18:],west['nodes'][1])
    for e in (ramp,link,west):
        for key in ('max_dem_delta','measured_sections','survey_sections','rounded_corners'):
            e.pop(key,None)
