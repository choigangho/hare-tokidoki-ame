"""N009: the row-house threshold, the lower house and the west fork."""
import numpy as np
from field import section,replace
from arcade_end import reverse,junction
from survey import world


def connect(g):
    by={e['id']:e for e in g.edges}
    if 'join73' not in by:return
    east,lane,down,hill,south=[by[k] for k in ('LN065:0','LN065:1','side5','LN139','LN106')]
    def node(r):
        return g.node(r[:2],r[2])[0]
    def extra(key):
        e=dict(id=key,kind='골목',layer=0,steps=0,keep_sections=True)
        g.edges.append(e)
        return e
    g.edges.remove(by['join73'])
    g.omit.append(['join73','N009 아래 집 계단을 LN065 포장 끝에서 시작'])
    # The two kicks in the lane survey are separated by sloping concrete.
    # The digitized GSI sides converge before the end of the row house.
    seam=east['rows'][-1]
    apron=section((316.24,282.37),(315.96,283.36),seam[2])
    run=[east['rows'][0]]
    for a,b,c,d,h,step in [
        (319.81,283.60,319.55,284.38,32.03,0),
        (319.39,283.38,319.14,284.27,31.94,0),
        (318.82,283.14,318.59,284.03,31.84,0),
        (318.51,283.00,318.27,283.91,31.68,1),
        (317.84,282.74,317.61,283.72,31.57,0),
        (317.17,282.55,316.92,283.57,31.41,1)]:
        run.append(section((a,b),(c,d),h,step))
    replace(east,run+[apron,seam],'LN065 lane_net kicks / GSI 2221 and N009 h180, end estimated')
    east['keep_sections']=True

    # No view through vegetation south of the path. Use the surveyed
    # door stair length and elevations, offset to clear the uncut block.
    stair=next(h for h in world['houses'] if h['id']=='B2098')['door']['stair']
    p=np.array(seam[:2])
    t=np.array([.31,.07])
    flight=[section(p+t,p-t,seam[2]),
            section(apron[3:5],seam[3:5],seam[2])]
    for i,(x,y,dx,dy) in enumerate([
        (315.731,282.086,.46,.10),(315.70,281.876,.46,.05),
        (315.69,281.654,.46,.01),(315.70,281.439,.45,.04),
        (315.73,281.22,.44,.11),(315.79,281.007,.42,.16),
        (315.88,280.803,.40,.21),(315.99,280.595,.38,.25),
        (316.13,280.395,.36,.28),(316.28,280.21,.34,.30),
        (316.43,280.04,.33,.31),(316.57,279.89,.33,.31),
        (316.72,279.73,.33,.31),(316.87,279.57,.32,.32),
        (317.02,279.41,.30,.34),(317.18,279.26,.27,.36),
        (317.36,279.13,.216,.395)],1):
        # DEM1 falls faster at the top. Keep the landing elevations,
        # absorbing only part of the residual near the building.
        h=np.interp(i,[0,5,10,14,17],[seam[2],30.33,29.45,28.78,stair['z0']])
        flight.append(section((x+dx,y+dy),(x-dx,y-dy),h,1))
    flight.extend([section((317.55,279.45),(317.30,278.57),28.27),
                   section((317.64,279.29),(317.72,278.38),28.27)])
    v=np.array(stair['side'])*.45
    for i in range(1,stair['nst']+1):
        c=np.array([317.68,278.835])+np.array(stair['up'])*stair['tread']*i
        h=stair['z0']+(stair['z1']-stair['z0'])*i/stair['nst']
        flight.append(section(c+v,c-v,h,1))
    c+=np.array(stair['up'])*.36
    # The main entry has a wall recess absent from the gray footprint.
    # Extend the bottom tread inward up to the exterior face only.
    flight[-1][5:7]=[320.18,278.63]
    flight.append(section(c+v,(320.54,278.73),h))
    down.update(nodes=[east['nodes'][1],node(flight[-1])],shared_start=True,keep_sections=True)
    replace(down,flight,'side_paths 5 + DEM1 estimated lip heights / world_v11 B2098 stair shifted outside footprint, estimated')

    # The three visible shallow steps break the long wall on the north.
    threshold=section((313.48,282.85),(313.73,281.75),31.31)
    split=node(threshold)
    lane.update(nodes=[east['nodes'][1],split],keep_sections=True)
    replace(lane,[seam]+[r for r in lane['rows'][1:] if r[0]>313.94]+[reverse(threshold)],
            'N009 h180 / GSI 2221')
    front=extra('LN065:front')
    start=section((312.42,282.63),(312.69,281.50),31.31)
    small=[section((313.29,282.38),(313.92,282.51),31.31,center=threshold[:2]),
           section(start[3:5],threshold[3:5],31.31),
           section((312.40,282.74),(313.45,282.95),31.48,1),
           section((312.36,282.97),(313.39,283.17),31.66,1),
           section((312.31,283.21),(313.34,283.41),31.83,1),
           section((312.22,283.60),(313.26,283.81),31.83)]
    front.update(nodes=[split,node(small[-1])],shared_start=True)
    replace(front,small,'N009 h135/180 three visible treads / position and heights estimated')

    # Replace the intersecting ends of three ribbons with one flat fork.
    fork=junction(g,[307.15,279.42,32.024],[
        [308.76,278.14],[305.20,278.93],[304.83,279.34],
        [306.02,280.70],[308.25,280.86],[309.14,279.45]],
        'LN106 / LN139 / LN065 GSI 2221, N009 h000 / corner estimated')
    fork(south,0,south['rows'][1:],south['nodes'][1])
    south['source']+=' / LN106 three lips from lane_net, positions estimated'
    steps=extra('LN139:toe')
    high=[r for r in hill['rows'] if r[1]>=281.01]
    hill['nodes'][1]=node(high[-1])
    replace(hill,high,'LN139 lane_net + GSI 2221')
    fork(steps,2,[section((304.67,279.46),(305.91,280.82),32.177,1),
                  section((304.48,279.56),(305.69,281.03),32.336,1),
                  section((304.27,279.70),(305.52,281.31),32.501,1),
                  reverse(high[-1])],hill['nodes'][1])
    steps.update(kind='계단',steps=3)
    approach=extra('LN065:west')
    fork(approach,4,[
        section((308.81,281.24),(309.62,279.97),31.83),
        section((309.28,281.55),(310.01,280.36),31.66),
        section((309.81,281.82),(310.48,280.69),31.49),
        section((310.34,282.05),(310.93,280.90),31.39),
        section((310.84,282.23),(311.27,281.14),31.35),
        section((311.31,282.36),(311.64,281.26),31.33),section((311.85,282.52),(312.16,281.39),31.32),start,threshold],split)
