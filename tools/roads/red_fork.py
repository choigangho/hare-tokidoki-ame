"""N288. Shared foot of the garden flight and the red house steps."""
import numpy as np
from arcade_end import junction
from east_passage import cap
from east_switchback import relocate
from field import section as s
from west_turn import set_rows


def garden():
    # GardenSteps.FOOT, UPHILL, RIGHT in east/north coordinates.
    def point(u,v):
        return [92.626-.991445*u+.130526*v,73.001+.130526*u+.991445*v]
    rows=[s(point(.222*i,-.49),point(.222*i,.49),29.6+.125*i,1)
          for i in range(1,14)]
    # Turn on the landing, with a common diagonal across the corner.
    rows.extend([s(point(3.92,-.49),point(3.04,.39),31.225),
                 s(point(3.82,.55),point(3.04,.55),31.225)])
    for j,start in enumerate([.55,5.63]):
        if j:
            rows.append(s(point(3.82,start),point(3.04,start),33.815))
        for i in range(1,15):
            v=start+.29*i
            rows.append(s(point(3.82,v),point(3.04,v),
                          31.225+(14*j+i)*5.179/28,1))
    rows.append(s(point(3.82,11.14),point(3.04,11.14),36.404))
    return rows


def doorstep():
    # N288 h090 down and h045: the low side wall stops below the last
    # few treads. Only the left bank fans out towards the bicycle.
    rows=[]
    for i,(x,y) in enumerate([(93.86,73.50),(93.78,73.76),(93.70,74.01),
                               (93.61,74.27),(93.52,74.53),(93.42,74.79),
                               (93.32,75.04),(93.21,75.30),(93.08,75.53),
                               (92.85,75.71),(92.65,75.93),(92.54,76.19)]):
        rows.append(s([x,y],[95.11-.10*i,73.84+.253*i],29.76+.16*i,1))
    rows.append(s([92.40,77.02],[93.74,77.41],31.52))
    return rows


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'road33' not in by or 'R33w' not in by:return
    west,east=by['road33'],by['R33w']
    def node(xyz):
        n=g.node(xyz[:2],xyz[2])[0]
        assert n==len(nodes)
        nodes.append(xyz)
        return n
    joint=node([93.67,72.08,29.60])
    seam=east['nodes'][0]
    relocate(g,nodes,seam,[100.00,72.595,29.34])
    ring=[[92.562,72.515],[92.69,73.487],[93.94,73.24],[95.21,73.59],
          [95.40,72.78],[95.65,71.64],[94.48,71.14],[92.60,70.45],[92.43,71.70]]
    src='N288 h315/h045, GardenSteps + GSI 2201 / upper stairs estimated'
    arms=junction(g,nodes[joint],ring,src,[0,2,4,7])
    for name,side,tail,ref in [('garden:hill',0,garden(),src),
                               ('garden:door',2,doorstep(),'N288 h090/h045 / estimated porch steps')]:
        edge=dict(id=name,kind='계단',layer=0)
        arms(edge,side,tail,node(tail[-1][:3]))
        set_rows(edge,edge['rows'],ref)
        g.edges.append(edge)
    # Filter the false DEM hollow beside the wall. Keep the fork level.
    approach=[r for r in west['rows'] if r[0]<92.0]
    for r in approach:
        if r[0]>84:
            r[2]=round(np.interp(r[0],[84,86,88,90,91.5,92.515],
                                  [31.39,31.16,30.78,30.19,29.75,29.60]),3)
    west['nodes'][1]=joint
    cap(nodes,west,ring,7,approach)
    set_rows(west,west['rows'],west['source'].removeprefix('field: ')+' + N294/N288')
    # The pole is downhill from the stair apron. F6Section.ROWS gives
    # the offsets between the retaining wall and fence, not road heights.
    run=[s([96.32,72.87],[96.48,71.82],29.56),
         s([97.35,72.96],[97.55,71.95],29.50),
         s([98.35,73.03],[98.57,71.99],29.44),
         s([99.29,73.12],[99.51,71.965],29.38),
         s([99.83,73.24],[100.17,71.95],29.34)]
    lane=dict(id='garden:lane',kind='비탈',layer=0)
    arms(lane,4,run,seam)
    src='N288 h090, N291/N292 + F6Section and GSI 2201 / pole and return grade estimated'
    set_rows(lane,lane['rows'],src)
    g.edges.append(lane)
    tail=east['rows']
    for r in tail[1:]:
        if r[0]>=110:break
        r[2]=round(np.interp(r[0],[100,101.5,102.6,104,107,109,110],
                             [29.34,29.29,29.30,29.43,29.87,30.06,30.05]),3)
        if r[0]<103.22:
            r[4]=round(r[4]-.35*(103.22-r[0])/3.22,3)
            r[6]=round(r[6]-.22*(103.22-r[0])/3.22,3)
            r[:2]=s(r[3:5],r[5:7],r[2])[:2]
    set_rows(east,[run[-1]]+tail[1:],east['source'].removeprefix('field: ')+' + '+src)
