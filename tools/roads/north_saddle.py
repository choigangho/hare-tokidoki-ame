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
                 'N008 h180 h225 h270 / GSI 2221 / DEM1 and world_v11 / hidden fork estimated')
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
    # Compress the foot of the west stair up to the final full tread.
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
    # The 2221 boundary turns on the landing, not on a diagonal
    # riser. The lane profile shows one kick above it and then a
    # continuous incline to the closed end between B1975 and B1981.
    from east_switchback import relocate
    run.extend([
        s([208.466,269.082],[208.494,270.107],40.98,1),
        s([207.670,269.116],[208.030,270.102],40.98),
        s([207.310,269.548],[207.821,270.390],41.016),
        s([206.936,269.997],[207.637,270.642],41.16,1),
        s([206.487,270.536],[207.221,271.215],41.253),
        s([205.986,271.137],[206.759,271.850],41.34),
        s([205.419,271.818],[206.208,272.608],41.425),
        s([204.425,273.011],[205.904,273.026],41.48)])
    relocate(g,nodes,west['nodes'][1],run[-1][:3])
    join(west,0,run,west['nodes'][1])
    west['steps']=sum(r[7] for r in run)
    west['source']+=' / DEM1 upper incline and single kick estimated'
    for e in (ramp,link,west):
        for key in ('max_dem_delta','measured_sections','survey_sections','rounded_corners'):
            e.pop(key,None)


def crest(g,nodes):
    """Northern blind forks. The GSI island separates the two staircases."""
    from east_switchback import relocate
    from west_turn import set_rows
    from survey import net
    by={e['id']:e for e in g.edges}
    if 'LN091' not in by:return
    west,low,high=[by[k] for k in ('LN026','LN045','LN091')]
    j=west['nodes'][1]
    # The lane_net centrelines cut through the wedge between the two
    # GSI edges. Follow the point at 230.03,289.47 rather than this chord.
    relocate(g,nodes,j,[229.46,289.09,41.40])
    ring=[[229.76,290.15],[230.03,289.47],[230.68,288.84],
          [229.95,287.68],[228.78,288.02],[228.64,290.42],[229.28,289.96]]
    cap(nodes,west,ring,4,west['rows'][:39]+[
        s([226.98,289.88],[228.14,287.72],41.49,center=[227.65,288.46]),
        s([227.20,290.12],[228.27,287.82],41.47,center=[227.81,288.60]),
        s([227.44,290.33],[228.39,287.90],41.45,center=[227.99,288.76]),
        s([227.72,290.48],[228.50,287.95],41.43,center=[228.17,288.93]),
        s([228.00,290.55],[228.60,287.99],41.42,center=[228.35,289.07]),
        s([228.28,290.54],[228.69,288.01],41.41,center=[228.53,289.17])])
    # lane_net stops short of both mapped dead ends. Neither terminal
    # is shared. Continue on the local landing grade to the end caps.
    relocate(g,nodes,high['nodes'][0],[236.17,292.175,44.65])
    relocate(g,nodes,low['nodes'][0],[239.76,278.34,38.71])
    set_rows(west,west['rows'],'GSI 2221 + world_v11 LN026 / crest estimated')
    # The original 15 rises leave a discontinuity at the lower end.
    # Use ridge_forks.FLIGHT's corrected count, but distribute its lips
    # along both GSI sides using the relative lane_net run lengths.
    src='GSI 2221 + ridge_forks.FLIGHT count + lane_net LN091 / concealed, heights estimated'
    arms=junction(g,nodes[j],ring,src,[0,2,4])
    flight=next(l for l in net if l['id']=='LN091')['segs'][0]
    u=np.asarray(flight['edges_t'])[::-1]
    weight=np.interp(np.linspace(0,len(u)-2,17),np.arange(len(u)-1),-np.diff(u))
    t=np.cumsum(weight)/weight.sum()
    # Approach from the level fork. Ease out at the house end.
    rows=[s([230.04,290.26],[230.32,289.58],41.53)]
    for f,h in zip(t,np.linspace(41.70,44.42,17),strict=True):
        a=(1-f)*np.array([230.04,290.26])+f*np.array([234.78,292.11])
        b=(1-f)*np.array([230.32,289.58])+f*np.array([235.13,291.32])
        rows.append(s(a,b,h,1))
    rows.extend([s([235.06,292.22],[235.41,291.43],44.47),
                 s([235.48,292.38],[235.82,291.57],44.599),
                 s([236.04,292.60],[236.30,291.75],44.65)])
    arms(high,0,rows,high['nodes'][0])
    set_rows(high,high['rows'],src)
    # LN045: the survey begins nearly flat, then two low lips interrupt
    # the slope. Only the final section has eight consecutive stairs.
    # Spread the drop beyond the short inside bank without moving
    # either lip or the start of the eight-step flight.
    rows=[s([239.27,278.15],[240.25,278.53],38.71),
          s([238.98,278.90],[239.93,279.27],38.709),
          s([238.63,279.79],[239.51,280.25],38.68),
          s([238.30,280.64],[239.13,281.11],38.67),
          s([238.11,281.12],[238.93,281.58],38.69),
          s([237.85,281.78],[238.66,282.21],38.74),
          s([237.62,282.37],[238.37,282.88],38.89),
          s([237.50,282.68],[238.15,283.39],39.04,1),
          s([237.31,282.95],[237.98,283.79],39.13),
          s([237.10,283.25],[237.79,284.04],39.24),
          s([236.81,283.65],[237.55,284.35],39.39),
          s([236.53,284.05],[237.32,284.65],39.55,1),
          s([236.23,284.43],[237.23,284.71],39.586),
          s([236.06,284.64],[237.08,284.85],39.643),
          s([235.89,284.76],[236.85,284.99],39.698),
          s([235.65,284.87],[236.56,285.15],39.758),
          s([235.03,285.19],[235.75,285.63],39.91),
          s([234.40,285.52],[235.04,286.05],40.02)]
    flight=next(l for l in net if l['id']=='LN045')['segs'][-1]
    run=np.diff(flight['edges_t'])
    for f,h in zip(np.cumsum(run)/run.sum(),np.linspace(40.19,41.38,8),strict=True):
        a=(1-f)*np.array([234.40,285.52])+f*np.array([230.54,287.51])
        b=(1-f)*np.array([235.04,286.05])+f*np.array([231.28,288.26])
        rows.append(s(a,b,h,1))
    rows.append(s([230.24,287.60],[230.98,288.55],41.39))
    cap(nodes,low,ring,2,rows)
    set_rows(low,low['rows'],'GSI 2221 + lane_net LN045 + DEM1 / two lips and eight rises estimated')
