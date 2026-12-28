"""Two closed GSI margins without corresponding OSM centre lines."""
import numpy as np
from east_f012 import profile
from field import section
from east_fork572 import landing
from west_turn import set_rows


def curve(points):
    # Retain the mouth and capped end. Trim at most 65 cm along each
    # tangent where the vector map reduces a bend to one vertex.
    out=[points[0]]
    p=np.asarray(points)
    for a,b,c in zip(p,p[1:],p[2:]):
        u,v=a-b,c-b
        u*=min(.35,.65/np.linalg.norm(u))
        v*=min(.35,.65/np.linalg.norm(v))
        out.extend(b+u*(1-t)**2+v*t*t for t in np.linspace(0,1,6))
    return out+[points[-1]]


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'grove418:east' not in by:return

    def node(p):
        n=g.node(p[:2],p[2])[0]
        assert n==len(nodes)
        nodes.append(p[:3])
        return n

    def tee(key,road,xyz,ring,before,after,side):
        n=node(xyz)
        spur=dict(id=key+':cap',kind='계단' if any(r[7] for r in side) else '골목',
                  layer=0,nodes=[n,node(side[-1])],keep_sections=True)
        set_rows(spur,side,'GSI 2221 '+key+' / DEM1, access and risers estimated')
        tail=dict(id=key+':out',kind=road['kind'],layer=0,nodes=[n,road['nodes'][1]],
                  keep_sections=True,shared_end=True,end_mouth=road['end_mouth'])
        set_rows(tail,after,road['source'].removeprefix('field: '))
        road.update(rows=before,steps=sum(r[7] for r in before))
        road['nodes'][1]=n
        landing(nodes,n,ring,[(spur,0),(road,3),(tail,1)])
        g.edges.extend([spur,tail])

    # Narrow passage beside EPB_0950. The surveyed south margin kinks
    # near the upper end, the north one runs straight to the cap.
    road=by['osm_123167178.0:5']
    r=road['rows']
    i=next(i for i,p in enumerate(r) if abs(p[1]-426.463)<.0011)
    ring=[r[i-1][3:5],r[i+1][3:5],r[i+1][5:7],r[i-1][5:7]]
    side=profile([ring[0],[806.566,428.399],[790.173,439.769],[785.077,443.768]],
                 [ring[1],[806.931,428.893],[785.563,444.509]],
                 [(0,3.912,0),(4,4.22,0),(14,4.34,0),(18,4.32,0),
                  (20,4.47,0),(22.23,4.97,3),(24.55,5.43,3),(27.84,5.64,0)])
    tee('slot796',road,r[i][:3],ring,r[:i-1],r[i+2:],side)

    # The spur turns north then back south. Keep the landing on the
    # upper terrace rather than sampling the adjacent retaining wall.
    road=by['grove418:east']
    r=road['rows']
    i=next(i for i,p in enumerate(r) if p[:2]==[428.777,420.111])
    j=next(i for i,p in enumerate(r) if p[:2]==[432.062,414.267])
    ring=[[430.183,420.758],[431.27,419.02],[429.68,418.91],r[i][5:7]]
    # Both margins run east, but the south one continues 2.37 m
    # beyond the north wall. The diagonal end belongs on the apron.
    # Pair stations at each change of direction/grade before dividing
    # a run into treads. Equal fractions of both *whole* walls would
    # move that diagonal back through the steepest part of the lane.
    left=curve([ring[0],[433.023,420.419],[436.581,422.174],[437.691,422.185],
                [441.662,419.648],[446.238,418.344],[455.973,418.934]])
    right=curve([ring[1],[433.05,417.719],[437.466,419.973],[440.693,417.919],
                 [443.169,416.963],[452.667,416.691],[458.346,416.012]])

    def station(points):
        x,y=np.asarray(points).T
        assert np.all(np.diff(x)>0)
        return lambda u:[u,np.interp(u,x,y)]

    north,south=station(left),station(right)
    side=[]
    # North and south eastings, height, number of intervals, risers.
    a,b,z=ring[0][0],ring[1][0],46.765
    for x_n,x_s,h,count,step in [
        (433.023,433.05,46.79,7,0),(436.58,436.62,46.91,9,0),
        (437.69,437.47,46.94,3,0),(439.73,438.55,47.00,5,0),
        (441.42,440.36,47.79,5,1),(443.28,442.75,49.08,8,1),
        (445.82,445.61,50.52,9,1),(446.44,446.36,50.63,2,0),
        (448.13,448.16,50.69,4,0),(450.32,450.36,50.52,5,0),
        (452.66,452.68,50.04,3,1),(453.95,453.75,49.88,1,1),
        (455.44,455.24,49.72,4,0),(455.973,458.346,49.68,1,0)]:
        for t in np.arange(1,count+1)/count:
            side.append(section(north(a+t*(x_n-a)),south(b+t*(x_s-b)),z+t*(h-z),step))
        a,b,z=x_n,x_s,h
    down=profile([ring[1],[432.056,417.81],r[j][3:5]],
                 [ring[2],[430.536,416.891],r[j][5:7]],
                 [(0,46.765,0),(1.96,45.48,8),(3.55,44.38,7),(5.21,43.27,7)])
    # Follow the narrowing below the last lip, between the two
    # mapped margins, until the guide rejoins the lower stair.
    for row in r[j+1:]:
        if row[1]<411.5:break
        row[:2]=np.round((np.array(row[3:5])+row[5:7])/2,3).tolist()
    tee('bend444',road,[429.94,419.84,46.765],ring,r[:i],down+r[j+1:],side)
