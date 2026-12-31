"""The two tapered stair mouths in the station lawn.

Only the lips are observed. The turf, the bottom at the grass and the
bench-side landing limits are inferred, not another paved street.
"""
import numpy as np
import shapely as sh
from park433 import xy


# Left, right and mean level of each independently paired top line.
EAST=[
    (146.888,4.357,149.608,6.420,3.229),
    (146.860,4.722,149.334,6.511,3.395),
    (146.828,5.049,149.058,6.605,3.538),
    (146.830,5.331,148.805,6.692,3.683),
    (146.770,5.662,148.576,6.768,3.836),
    (146.791,5.864,148.342,6.847,4.006)]
WEST=[
    (137.575,-2.060,140.184,-.167,3.243),
    (137.562,-1.774,139.887,-.018,3.405),
    (137.548,-1.482,139.632,.120,3.566),
    (137.573,-1.232,139.431,.233,3.711),
    (137.594,-.964,139.169,.366,3.875),
    (137.501,-.627,138.860,.492,4.030)]


def section(a,b,z,lip=0):
    center=(np.asarray(a)+b)*.5
    return [*center.tolist(),z,*a,*b,lip,1]


def fit(edges,nodes):
    by={e['id']:e for e in edges}
    if 'N458:front' not in by:return
    # One cut in the existing walking guide, no parallel footway.
    walk=by['w465893695-0:1']
    pivot=121
    rows=walk['rows']
    source='field: N391 + N382 east, N399 west / estimated turf, lowest rise and top landing'
    def node(r):
        nodes.append(r[:3])
        return len(nodes)-1

    joint=node(rows[pivot])
    first=dict(walk,id='w465893695-0:park',rows=rows[:pivot+1],nodes=[walk['nodes'][0],joint])
    edges.append(first)
    walk.update(nodes=[joint,walk['nodes'][1]],rows=rows[pivot:])
    # Only one approach through the lawn. The current west toe is
    # masked by a plinth. Stop there, approach from above instead.
    def stair(key,profile,foot,low,back,start=None):
        axis=np.array([-.569,.822])
        def shifted(r,d,z):
            a,b=np.asarray(r[:4]).reshape(2,2)+axis*d
            return section(a.round(6).tolist(),b.round(6).tolist(),z)
        body=[shifted(profile[0],-foot,low)]
        body.extend(section(row[:2],row[2:4],row[4],1) for row in profile)
        body.append(shifted(profile[-1],back,profile[-1][4]))
        if start is not None:
            x,y,z=nodes[start]
            body.insert(0,section([x-.33,y-.23],[x+.33,y+.23],z))
        else:
            start=node(body[0])
        edge=dict(id='N391:'+key,kind='계단',steps=6,layer=0,rows=body,source=source,
                  nodes=[start,node(body[-1])],estimated=True,keep_sections=True,
                  flush_end=True,flush_start=True,shared_start=key=='east')
        edges.append(edge)
        return edge
    east=stair('east',EAST,.58,3.108,1.03,joint)
    west=stair('west',WEST,.46,3.114,.98)
    lo=east['rows'][-1]
    hi=west['rows'][-1]
    def guide(pt):
        x,y,z=pt
        return section([x+.17,y-.35],[x-.17,y+.35],z)
    a,b=np.array([lo[:3],hi[:3]])
    trace=[guide(a)]
    for f,step in zip([.10,.23,.38,.52,.67,.81,.92],[.32,.43,.48,.44,.41,.35,.27]):
        trace.append(guide(a+(b-a)*f+np.array([-.56,.83,0])*step))
    trace.append(guide(b))
    crest=dict(id='N391:bank',nodes=[east['nodes'][1],west['nodes'][1]],
               kind='골목',steps=0,layer=0,rows=trace,source=source,
               on_paving='N391:bank',estimated=True,keep_sections=True)
    edges.append(crest)
    # Shape the common shoulder around the two flights. Shared sides
    # have the exact same break points as the steps and sidewalk.
    road=by['road52:0']
    join=by['road50']['paving'][:2]
    origin=np.array(join[0])
    start=(origin+.545*(np.asarray(join[1])-origin)).tolist()
    boundary=[start]+[r[5:7]+[z[1]] for r,z in
                       zip(road['rows'][1:26],road['side_heights'][1:26],strict=True)]
    for s,t,z in [(-2.85,10.65,3.15),(-3.82,13.4,3.43),(-4.49,16.05,4.03),
                  (-9.05,16.95,4.04),(-13.91,16.01,4.01),(-19.43,15.05,4.016),
                  (-23.78,14.35,4.012),(-25.81,12.92,3.884),(-26.37,10.02,3.069)]:
        boundary.append(xy(s,t)+[z])
    holes=[]
    for stairway in (east,west):
        body=stairway['rows'][int(stairway['shared_start']):]
        holes.append([r[3:5]+[r[2]] for r in body]+[r[5:7]+[r[2]] for r in body[::-1]])
    outline=sh.Polygon(boundary,holes)
    assert outline.is_valid
    # Constrain the bank break to the two upper lips. Otherwise the
    # triangulator pulls the lower slope across the walk between landings.
    top=boundary[28:33]
    face=boundary[:29]
    for hole in holes:
        top+=hole[9:5:-1]
    for hole in reversed(holes):
        face=face+hole[6::-1]+hole[:8:-1]
    face+=boundary[32:]
    surfaces=[sh.Polygon(path) for path in (top,face)]
    assert all(p.is_valid for p in surfaces) and outline.equals(sh.union_all(surfaces))
    panels=[]
    for surface in surfaces:
        for triangle in sh.constrained_delaunay_triangles(surface).geoms:
            panels.append([.53,[list(p) for p in list(triangle.exterior.coords)[:3]]])
    crest.update(paving=boundary,paving_sides=list(range(25,len(boundary))),paving_panels=panels)
