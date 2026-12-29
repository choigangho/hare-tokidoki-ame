"""F048/F049 corner and the descent between the shed and the east fence."""
import numpy as np
from scipy.interpolate import PchipInterpolator
from east_fork572 import landing
from east_switchback import relocate
from field import section
from west_turn import set_rows


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'osm_123167464.0:2' not in by:return
    north,lane,slope=[by[f'osm_123167464.0:{i}'] for i in range(1,4)]
    west=by['osm_307662546.0']
    south=by['osm_403816087.0:2']
    high=by['osm_307663053.0:1']
    a,b=lane['nodes']
    relocate(g,nodes,a,[468.70,331.79,25.37])
    relocate(g,nodes,b,[481.39,332.90,24.59])
    lane['nodes']=[b,a]

    def put(e,rows):
        source='F048,F049 / GSI 2221 + 2711 / DEM1, fence return and treads estimated'
        if e.get('shared_start'):source+=' / '+e['source']
        set_rows(e,rows,source)
        e['keep_sections']=True

    def c(x,y,u,v,z,step=0):
        return section([x,y],[u,v],z,step)

    def measured(x,y,u,v,z):
        r=c(x,y,u,v,z)
        r[8]=0
        return r

    # Left-hand wall of F048, then narrow between the fence and the wall.
    put(north,north['rows'][:4]+[
        c(456.78,353.94,454.58,352.46,27.95),
        c(458.08,352.10,455.45,351.04,27.66),
        measured(459.63,349.99,457.19,348.45,27.33),
        measured(461.87,346.99,459.22,345.43,26.83),
        measured(463.63,344.63,460.94,342.88,26.30),
        c(464.46,342.88,461.83,341.64,26.08),
        c(465.43,340.84,462.91,339.49,25.86),
        c(466.56,338.45,464.28,337.09,25.72),
        c(467.77,335.91,465.61,334.78,25.57),
        c(468.72,333.91,466.60,332.85,25.48)])
    put(west,[
        c(464.41,328.80,465.34,330.89,25.26),
        c(463.32,328.05,463.60,329.76,25.19),
        c(462.33,327.19,462.07,328.78,25.12),
        measured(461.58,326.28,460.36,327.29,25.02),
        c(460.03,324.45,458.98,325.62,24.86),
        c(458.67,322.83,457.68,324.03,24.75)]+west['rows'][35:])
    put(lane,[
        c(478.46,332.08,478.23,334.16,24.78),
        c(477.46,331.98,477.34,334.08,24.94),
        c(476.44,332.19,476.27,334.02,25.10),
        measured(475.10,332.59,474.96,333.94,25.23),
        c(473.52,332.10,473.20,333.68,25.25),
        c(472.14,331.67,471.79,333.38,25.28)])
    # The original OSM trace hugs the house at y=316. Paired GSI
    # margins diverge again above y=319, before the fence turns.
    put(slope,[r for r in slope['rows'] if r[1]<300]+[
        c(495.025,301.372,496.52,301.91,20.95),
        c(493.52,305.65,494.977,306.159,21.16),
        c(492.20,309.42,493.61,309.93,21.28),
        c(491.17,312.35,492.55,312.85,21.43),
        c(490.63,313.91,491.99,314.40,21.55),
        c(490.23,315.05,491.58,315.54,21.73),
        c(489.83,316.18,491.17,316.67,21.93),
        c(489.32,317.63,490.65,318.11,22.20),
        c(488.803,319.107,490.12,319.58,22.38),
        c(487.76,321.65,489.18,322.16,22.55),
        c(487.09,323.30,488.58,323.84,22.82),
        c(486.77,324.07,488.44,324.24,23.01),
        c(486.40,324.98,487.90,325.32,23.17),
        c(485.67,325.99,487.26,326.55,23.44),
        c(484.90,327.05,486.60,327.75,23.75),
        c(483.68,328.33,485.60,329.14,24.01),
        c(482.54,329.52,484.67,330.35,24.30)])

    # The DEM trough drops rapidly in the first six metres. Do not
    # distribute this descent across the gentler walk below it.
    def flight(data,steps):
        values=np.array(data)
        t=np.arange(steps[-1])
        banks=PchipInterpolator(steps,values[:,:4])(t+.5)
        heights=PchipInterpolator(steps,values[:,4])(t+1)
        return [c(*p,z,1) for p,z in zip(banks,heights)]

    # Ease into the narrow gap before EPB_0002. The corner is
    # visible in the footprint, the approach under canopy is inferred.
    for row,x in zip(south['rows'][-27:-25],(472.54,472.535)):
        row[3]=x
    put(south,south['rows'][:-25]+[
        c(472.73,313.90,474.43,314.31,21.776,1),
        c(473.09,315.02,474.35,315.24,21.928,1),
        c(473.22,316.12,474.22,316.39,22.08,1),
        c(473.08,317.11,474.03,317.33,22.12),
        c(472.54,318.27,473.82,318.52,22.23),
        c(471.48,319.90,473.23,320.46,22.30)]+flight([
            [471.48,319.90,473.23,320.46,22.30],
            [470.44,323.11,472.36,323.69,22.61],
            [469.56,325.86,471.52,326.40,22.90]],[0,2,4])+[
        c(469.53,326.04,471.45,326.64,22.90)]+flight([
            [469.53,326.04,471.45,326.64,22.90],
            [468.89,327.82,470.83,328.37,23.83],
            [468.32,329.35,470.30,329.95,24.87],
            [468.04,330.21,470.04,330.79,25.37]],[0,6,12,15])+[c(467.99,330.29,469.99,330.87,25.37)])
    put(high,high['rows'][:-15]+flight([
        [490.46,345.42,488.92,346.38,27.014],
        [487.56,340.98,485.65,342.11,25.85],
        [484.80,336.62,482.94,337.24,25.07],
        [483.47,334.58,481.59,334.81,24.59]],[0,7,12,15])+[c(483.37,334.40,481.58,334.74,24.59)])

    # Six inherited OSM guide points cut across the west side of this
    # flight. The 2221 banks continue straight across both joins.
    for row in high['rows']:
        if 346.0 < row[1] < 350.0:
            row[:2]=[round((a+b)/2,3) for a,b in zip(row[3:5],row[5:7])]

    landing(nodes,a,[[466.50,329.93],[466.90,331.89],[467.09,332.02],[469.31,332.66],
                     [470.49,333.00],[470.91,331.29],[469.91,331.08],[467.91,330.50]],
            [(west,0),(north,2),(lane,4),(south,6)])
    landing(nodes,b,[[479.67,332.52],[479.49,334.25],[481.37,334.38],[483.10,333.90],
                     [482.99,333.04],[483.12,332.18],[483.79,331.38],[481.14,330.98]],
            [(lane,0),(high,2),(slope,6)])
