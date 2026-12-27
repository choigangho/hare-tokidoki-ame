"""The short flight west of F062 is a branch, not a triangular shortcut."""
import numpy as np
from field import section
from survey import net


def connect(g):
    by={e['id']:e for e in g.edges}
    if 'osm_683812578.0' not in by:return
    east=by['LN107:0']
    stair=by['LN107:1']
    west=by['w683812578-1']
    shared=by['osm_683812578.0']
    def snap(node,other):
        return next(e for e in g.edges if e['source'].startswith('snap:') and set(e['nodes'])=={node,other})
    # The diagonal from the doorstep to the OSM line has no GSI edge.
    g.edges.remove(snap(stair['nodes'][1],west['nodes'][1]))
    link=snap(stair['nodes'][0],west['nodes'][1])
    previous=next(e for e in g.edges if e['source']=='snap:LN098' and west['nodes'][0] in e['nodes'])
    def move(n,xy,h):
        old=next(p for p,(index,z) in g.nodes.items() if index==n)
        del g.nodes[old]
        g.nodes[tuple(xy)]=[n,h]
    def fix(e,rows):
        steps=sum(r[7] for r in rows)
        e.update(rows=rows,kind='계단' if steps else '골목',steps=steps,keep_sections=True,
                 estimated=True,source='field: F062 west, GSI 2221 and lane_net LN107, spur estimated')
    h=39.92
    center=np.array([374.26,303.27])
    move(stair['nodes'][0],center,h)
    # North, east, west. The tiny returns are outside the three mouths.
    ring=[[373.69,303.91],[374.81,303.91],[374.85,303.76],[374.93,303.63],
          [375.05,303.54],[375.21,303.49],[375.3,302.61],[374.26,302.52],
          [373.95,302.53],[373.71,302.58],[373.49,302.65],[373.25,302.72],
          [373.42,303.87],[373.55,303.85],[373.63,303.86]]
    def arm(e,i):
        if e['nodes'][0]!=stair['nodes'][0]:e['nodes'].reverse()
        assert e['nodes'][0]==stair['nodes'][0]
        e.update(shared_start=True,mouth=i)
        a,b=ring[i:i+2]
        half=(np.array(a)-b)*.32
        return [section(center+half,center-half,h),section(a,b,h)]
    stair.update(junction=ring,open_sides=[0,5,11])
    # Follow the six irregular distances in LN107. Leave a short flat
    # doorstep, stopping before B2179. The turn itself is level.
    lane=next(e for e in net if e['id']=='LN107')
    t=lane['segs'][-1]['edges_t']
    run=arm(stair,0)
    for u in t[1:]:
        f=(u-t[0])/(t[-1]-t[0])
        z=np.interp(u,np.linspace(0,lane['len'],len(lane['pts'])),np.array(lane['pts'])[:,2])
        run.append(section((373.69-.23*f,303.91+1.77*f),(374.81-.28*f,303.91+1.91*f),z,1))
    run.append(section((373.42,306.13),(374.47,306.26),40.84))
    move(stair['nodes'][1],run[-1][:2],40.84)
    fix(stair,run)
    fix(east,arm(east,5)+[
        section((375.62,303.53),(375.71,302.65),39.78),
        section((376.23,303.61),(376.31,302.7),39.68),
        section((377.25,303.76),(377.34,302.80),39.66),
        section((378.62,303.9),(378.71,302.91),39.73),shared['rows'][0].copy()])
    # Follow the terrace under the house rather than its elevated roof edge.
    end=section((371.4,304.27),(371.22,303.06),40.09)
    move(west['nodes'][1],end[:2],end[2])
    fix(link,arm(link,11)+[
        section((372.87,302.84),(373.05,303.99),39.96),
        section((372.12,303.01),(372.31,304.13),40.02),
        section(end[5:7],end[3:5],end[2])])
    fix(west,[west['rows'][0],
        section((360.16,304.40),(360.18,302.98),40.54),
        section((363.38,304.45),(363.42,303.05),40.52),
        section((366.02,304.42),(366.09,303.11),40.43),
        section((368.21,304.49),(368.27,303.17),40.30),
        section((369.68,304.46),(369.61,303.14),40.18),
        section((370.49,304.40),(370.39,303.09),40.14),end])
    fix(previous,[by['LN098']['rows'][-1],section((356.03,304.04),(356.12,302.82),40.434),
                  section((356.90,304.28),(356.97,302.91),40.445),west['rows'][0]])
