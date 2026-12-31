"""Behind N363. The two GSI 2221 traces turn back above a narrow 2201 alley."""
import numpy as np
from scipy.interpolate import PchipInterpolator
from field import section


def connect(g):
    by={e['id']:e for e in g.edges}
    if 'LN069' not in by:return
    lane,lower,upper,side=[by[k] for k in ('w600003126-0','LN069','LN130','side12')]
    node=lower['nodes'][0]
    assert by['join19']['nodes']==[lower['nodes'][1],lane['nodes'][1]]
    assert by['join76']['nodes']==[side['nodes'][0],node]
    for k in ('join19','join76'):g.edges.remove(by[k])
    lower['nodes'][1]=lane['nodes'][1]
    upper['nodes'].reverse()
    side['nodes'][0]=node
    xy=np.array([-3.18,41.49])
    del g.nodes[next(p for p,v in g.nodes.items() if v[0]==node)]
    z=4.274
    g.nodes[tuple(xy)]=[node,z]
    # The short east connection and the landing itself are inferred.
    ring=[[-4.10,40.93],[-4.37,42.08],[-4.78,43.59],[-2.99,42.60],
          [-2.42,41.84],[-2.36,40.76],[-3.45,39.88]]
    lower.update(junction=ring,open_sides=[1,4,6])
    def arm(e,i):
        a,b=ring[i],ring[(i+1)%len(ring)]
        h=np.subtract(a,b)*.23
        e.update(shared_start=True,mouth=i,estimated=True,keep_sections=True,
                 source='field: N363 / GSI 2221 / lane_net, landing and treads estimated')
        return [section(xy+h,xy-h,z),section(a,b,z)]
    # DEM1 falls immediately east of the landing, before the bend.
    # Let the final steps run out into the gentler lower court.
    approach=arm(side,4)
    for i,x in enumerate([-2.08,-1.79,-1.49,-1.18,-.86,-.52,-.15,.27],1):
        approach.append(section((x,41.70),(x,40.88),z-.168*i,1))
    side['rows']=approach+side['rows'][-4:]
    for row in side['rows'][-4:]:
        row[2],row[7]=2.93,0
    # Round through the short offset between 2201 and 2221. Match the
    # section of the approaching street exactly, including its off-centre axis.
    foot=lane['rows'][-1]
    rows=arm(lower,6)
    for i,(a,b,c,d) in enumerate([
        (-3.91,39.55,-4.48,40.69),(-4.37,39.22,-4.98,40.37),
        (-4.86,38.88,-5.50,40.04),(-5.36,38.52,-6.06,39.68),
        (-5.85,38.16,-6.56,39.14),(-6.24,37.86,-7.02,38.55),
        (-6.51,37.53,-7.46,38.01)],1):
        rows.append(section((a,b),(c,d),z+(foot[2]-z)*i/7,1))
    lower['rows']=rows+[section((-6.76,36.91),(-7.75,37.64),foot[2]),
                         section((-6.93,36.05),(-8.10,36.55),foot[2]),
                         section(foot[5:7],foot[3:5],foot[2],center=foot[:2])]
    # Keep the upper flight's measured profile beyond the switchback.
    tail=upper['rows']
    cut=next(i for i,r in enumerate(tail) if r[1]<46)
    top=tail[cut]
    rows=arm(upper,1)
    rails=np.array([[*ring[1],*ring[2]],[-5.45,41.71,-5.84,43.18],
                    [-7.05,41.82,-6.70,43.30],[-8.42,42.66,-7.45,43.90],
                    [-9.05,43.89,-7.58,44.30]])
    trace=PchipInterpolator([0,4,8,12,15],rails)
    for i in range(1,16):
        p=trace(i)
        rows.append(section(p[:2],p[2:],z+(top[2]-z)*min(i,14)/14,int(i<=14)))
    for j in range(cut,-1,-1):
        p=tail[j]
        # A nose belongs to a physical section, so reversing the walk
        # swaps the two heights there, not the section carrying the nose.
        h=tail[j-1][2] if p[7] else p[2]
        rows.append(section(p[5:7],p[3:5],h,p[7],center=p[:2]))
    upper.update(rows=rows,steps=sum(r[7] for r in rows))
