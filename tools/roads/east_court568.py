"""Stair and upper paths beside EPB_0210; keep the mapped roof intact."""
import numpy as np
from scipy.interpolate import PchipInterpolator
from east_fork572 import landing
from east_switchback import relocate
from field import section
from west_turn import set_rows


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'osm_403822730.0' not in by:return
    stair,first,second,upper=[by[f'osm_403817511.0:{i}'] for i in range(3,7)]
    east,west,ridge=[by[k] for k in ('osm_403822730.0','osm_403817512.0','osm_683812140.0:0')]
    foot,a=stair['nodes']
    b,c=second['nodes']
    # The OSM split at 570.63,300.80 is inside the building. The
    # imagery does not resolve a passage underneath it. Share the gap
    # west of the outline up to the first opening on the north side.
    relocate(g,nodes,a,[567.12,303.28,18.84])
    relocate(g,nodes,b,[566.49,305.24,18.85])
    relocate(g,nodes,c,[567.27,307.77,18.82])

    def cut(x,y,u,v,z):
        return section([x,y],[u,v],z)
    def put(e,rows,source):
        set_rows(e,rows,'court568 / '+source)
        e['keep_sections']=True
        e.pop('fan_adjusted',None)

    # Survey code 2221 closes at the northeast tip, not at the foot
    # of the rising path. DEM1 stays near 8 m along this short arm.
    end=[584.274,285.956,8.07]
    tip=g.node(end[:2],end[2])[0]
    assert tip==len(nodes)
    nodes.append(end)
    blind=dict(id='court568:blind',nodes=[foot,tip],kind='골목',layer=0)
    g.edges.append(blind)
    ring=stair['junction']
    ring[2:2]=[[579.48,281.03],[580.48,280.42],[579.471,279.278]]
    stair['open_sides']=[0,2,5,7]
    by['osm_403817511.0:2']['end_mouth']=5
    by['gsi_rdcl_79.0:3']['mouth']=7
    v=np.subtract(ring[2],ring[3])
    v=.32*v/np.linalg.norm(v)
    p=np.array(nodes[foot][:2])
    blind.update(mouth=2,shared_start=True)
    rows=[section(p+v,p-v,7.95),section(ring[2],ring[3],7.95),
          cut(580.63,283.15,582.03,282.09,8.14),
          cut(582.64,285.38,583.82,284.26,8.16),
          cut(583.713,286.564,584.835,285.347,8.07)]
    for r in rows[1:]:r[8]=0
    put(blind,rows,'GSI 2221 / DEM1 estimated dead end, access unknown')

    # DEM cells on the west side include the steep drop by EPB_0216.
    # Fit separate runs to the less abrupt east-side samples, reserving
    # a short tread at the shoulder, then easing into the level court.
    def run(cuts,counts):
        r=np.array(cuts)
        stations=np.arange(1,counts[-1]+1)
        banks=PchipInterpolator(counts,r[:,3:7])(stations-.5)
        height=PchipInterpolator(counts,r[:,2])(stations)
        return [section(p[:2],p[2:],z,1) for p,z in zip(banks,height)]+[cuts[-1]]
    start=cut(577.74,280.37,579.14,280.94,7.95)
    shoulder=cut(574.04,286.62,575.73,287.44,12.31)
    turn=cut(573.65,287.33,575.32,288.20,12.31)
    top=cut(567.09,298.14,568.96,298.93,18.84)
    put(stair,stair['rows'][:2]+[start]+run([start,
         cut(576.59,282.50,578.07,283.16,9.40),
         cut(575.32,284.54,576.92,285.31,10.91),shoulder],[0,9,18,27])+
         [turn]+run([turn,cut(572.15,290.13,573.72,290.99,13.94),
                     cut(570.55,292.88,571.88,293.58,15.80),
                     cut(568.58,295.61,570.01,296.25,17.49),top],[0,10,21,31,39])+
         [cut(566.61,299.43,568.52,300.31,18.87),
          cut(566.33,300.69,568.13,301.14,18.86)],
         'OSM 403817511 / DEM1 and building gap, both flights estimated')

    src='OSM / aerial and DEM1, court margins estimated'
    put(first,[cut(566.14,304.08,567.71,304.63,18.84)],src)
    put(second,[cut(565.94,306.60,567.60,306.15,18.84)],src)
    put(west,gate_bends(west['rows'][:-45])+[
        cut(550.82,303.37,550.63,301.10,19.08),
        cut(552.48,302.69,551.82,300.81,19.03),
        cut(554.12,301.94,553.49,300.21,18.98),
        cut(555.41,301.66,555.18,299.81,18.96),
        cut(556.87,301.95,557.44,300.29,18.94),
        cut(560.53,303.26,561.26,301.72,18.90),
        cut(563.54,304.63,564.19,302.87,18.87) ],
        'F067 western gate / OSM 403817512, eastern bend estimated')
    west.update(kind='계단',steps=4,estimated=True)
    west['source']+=' / GSI 2221 gate bends, four risers estimated from DEM1'
    put(east,[cut(569.55,304.80,570.08,303.36,18.78),
              cut(572.87,305.92,573.31,304.60,18.75),
              cut(576.06,306.93,576.52,305.64,18.77),
              cut(580.48,307.93,580.83,306.67,18.82)]+east['rows'][47:],
        'OSM 403822730 / GSI downstream; roof bypass and DEM1 steps estimated')
    put(upper,[cut(569.71,310.13,570.47,308.39,18.80),
               cut(572.46,311.43,573.36,309.70,18.82)]+upper['rows'][25:],src)
    put(ridge,[cut(564.00,308.72,564.86,310.01,18.80),
               cut(562.12,309.88,563.14,311.10,18.86),
               cut(560.92,310.84,562.10,311.77,18.99),
               cut(560.17,311.98,561.46,312.62,19.12),
               cut(559.64,313.08,561.12,313.34,19.26)]+ridge['rows'][30:],
        'OSM 683812140 / GSI 2221 resumes at 313; court end estimated')
    landing(nodes,a,[[566.39,303.59],[567.91,304.12],[568.63,304.45],
                     [569.14,303.00],[567.78,302.46],[568.00,301.89],[566.21,301.53]],
            [(first,0),(east,2),(stair,5)])
    landing(nodes,b,[[565.82,305.99],[567.40,305.68],[567.60,305.01],
                     [566.00,304.48],[565.27,303.81],[564.58,305.11]],
            [(second,0),(first,2),(west,4)])
    landing(nodes,c,[[568.20,309.33],[569.08,307.68],[567.89,307.10],
                     [567.76,306.73],[566.16,307.12],[565.30,307.89],
                     [566.11,309.25]],[(upper,0),(second,3),(ridge,5)])


def gate_bends(rows):
    # The GSI 2221 outlines turn at different stations. In particular
    # the blue roof side runs east to 516.894 before it turns downhill.
    # Pair those two traces across each bend, not normal to the OSM kink.
    def cut(x,y,u,v,height,step=0):
        return section((x,y),(u,v),height,step)
    return [r for r in rows if r[0]<510.1]+[
        cut(510.24,297.67,510.73,296.07,20.43),
        cut(512.17,298.17,512.66,296.58,20.62),
        cut(513.94,298.64,514.34,297.04,20.68),
        cut(514.74,298.85,514.798,297.155,20.68),
        cut(516.42,299.29,516.15,297.17,20.67),
        cut(517.66,299.62,516.68,297.17,20.67),
        cut(517.99,299.63,516.82,297.13,20.67),
        cut(518.25,299.44,516.94,297.04,20.67),
        # DEM1 falls from 20.69 to 19.95 within two metres.
        cut(518.52,299.12,517.04,296.90,20.51,1),
        cut(518.74,298.64,517.22,296.55,20.34,1),
        cut(518.95,298.18,517.42,296.17,20.18,1),
        cut(519.14,297.77,517.62,295.79,20.02,1),
        cut(519.41,297.18,517.95,295.16,19.95),
        cut(520.11,295.65,518.78,293.57,19.91),
        cut(520.86,294.02,519.53,292.14,19.85),
        cut(521.51,292.60,520.37,290.53,19.78),
        cut(521.71,292.24,520.91,289.63,19.73),
        cut(521.87,292.15,521.17,289.46,19.72),
        cut(522.12,292.23,521.57,289.47,19.72),
        cut(523.29,292.72,523.80,290.43,19.76),
        cut(524.70,293.32,525.49,291.15,19.78),
    ]+[r for r in rows if r[0]>525.25]
