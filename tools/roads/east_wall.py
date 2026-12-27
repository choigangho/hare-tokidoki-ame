"""N093–N068. The 380 m sheet boundary falls in a single curving alley."""
import numpy as np
from scipy.interpolate import PchipInterpolator
from field import section
from arcade_end import junction, reverse


def continuous(g):
    by={e['id']:e for e in g.edges}
    if 'osm_307858878.0:0' not in by:return
    west=by['LN089']
    east=by['osm_307858878.0:0']
    rest=by['osm_307858878.0:1']
    link=next(e for e in g.edges if e['nodes']==[west['nodes'][1],east['nodes'][0]])
    assert link['source']=='snap:LN089'
    g.edges.remove(link)
    # 2221 north and south traces. The two southern tile geometries
    # diverge near the roof. Retain the inset inside both outlines.
    north=np.array([[366.84,186.40],[378.82,184.69],[383.13,185.59],
                    [386.94,186.98],[390.86,188.61],[395.89,191.36],
                    [416.97,203.98],[418.69,205.10],[425.47,204.92]])
    south=np.array([[360.05,187.81],[372.55,182.41],[377.98,182.47],
                    [382.04,183.24],[386.22,184.63],[390.40,186.03],
                    [399.22,191.40],[417.85,202.76],[419.57,203.39],[428.82,202.75]])
    # Measured west walking grid, then DEM1 sampled down the alley
    # instead of on the high wall. Preserve the shallow dip by N088.
    profile=np.array([[362.65,11.828],[366.1,11.43],[368.7,11.46],[372.1,12.03],
                      [374.2,12.15],[377.8,12.42],[380,12.41],[383.9,12.13],
                      [387.3,12.22],[390,12.24],[393,12.13],[396,12.03],
                      [400,11.71],[404,11.53],[408,11.82],[412,12.04],
                      [416,12.24],[418.41,12.51],[422,12.69],[426,12.58]])
    height=PchipInterpolator(*profile.T)
    def shoulder(x,edge):
        return np.interp(x,*edge.T)
    def center(x):
        return (shoulder(x,north)+shoulder(x,south))/2
    # Approximate clear pavement, not the full mapped right-of-way.
    # The corrugated fence and vegetation pinch the south side. N088
    # looks along it and N079 looks back towards the wider west approach.
    clear=PchipInterpolator([378,380.8,384.6,386.5,388.2,390.8,393.2,396,399],
                            [2.45,1.90,1.62,1.30,1.06,1.24,1.36,1.79,2.45])
    def cross(x):
        # Intersect a common normal with each side. Average the normal
        # over the width of a footstep to avoid a kink at a map vertex.
        y=center(x)
        slope=(center(x+.50)-center(x-.50))
        def point(edge):
            u=x
            for _ in range(12):
                u=x-slope*(shoulder(u,edge)-y)
            return (u,shoulder(u,edge))
        a,b=map(np.array,(point(north),point(south)))
        span=np.linalg.norm(b-a)
        if 378<x<399 and clear(x)<span:
            inset=(b-a)*(1-clear(x)/span)
            return section(a+.32*inset,b-.68*inset,height(x))
        row=section(a,b,height(x),center=(x,y))
        if not 378<x<399:row[8]=0
        return row
    def replace_pin(e,r):
        idx=g.nodes.pop(tuple(np.round(e['rows'][-1][:2],3)))[0]
        assert idx==e['nodes'][1]
        g.nodes[tuple(r[:2])]=[idx,r[2]]
    cut=cross(380.)
    turn=cross(418.41)
    replace_pin(west,cut)
    replace_pin(east,turn)
    east['nodes'][0]=west['nodes'][1]
    head=[r for r in west['rows'] if r[0]<367.65]
    for r in head[1:]:r[2]=round(float(height(r[0])),3)
    src='field: LN089 N093/092/088/079/075/068, GSI 2221, main walk grid + DEM1 wall correction estimated'
    west.update(rows=head+[cross(x) for x in np.linspace(368,380,31)],source=src,estimated=True)
    tail=[r for r in rest['rows'] if r[0]>422]
    for r in tail:
        x=r[0]
        if x>426:break
        u=(426-x)/4
        r[1]=round(float(r[1]+u*(center(x)-r[1])),3)
        r[2]=round(float(height(x)),3)
    # The wall turns north at the lane mouth, not at the OSM vertex.
    uphill=by['osm_680062782.0']
    arm=junction(g,turn[:3],[[416.65,204.61],[418.34,205.73],[419.57,205.08],
                            [419.57,203.39],[417.85,202.76],[416.97,203.98]],
                 'F151 / GSI 2221, wall-side grade estimated from DEM1')
    climb=[r for r in uphill['rows'] if r[1]>205.6]
    for r in climb:
        y=r[1]
        if y>211:break
        u=(y-205.17)/(211-205.17)
        r[2]=round(12.51+(r[2]-12.51)*u*(2-u),3)
        r[:2]=np.round(np.mean([r[3:5],r[5:7]],axis=0)*(1-u)+np.array(r[:2])*u,3).tolist()
    arm(uphill,0,climb,uphill['nodes'][1])
    provenance=rest['source']
    arm(rest,2,[cross(x) for x in np.linspace(420,421.75,5)]+tail,rest['nodes'][1])
    rest['source']+=' / '+provenance
    arm(east,4,[reverse(cross(x)) for x in np.linspace(416.84,380,94)],west['nodes'][1])
    east['source']+=' / '+src
