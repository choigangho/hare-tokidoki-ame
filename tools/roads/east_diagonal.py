"""Diagonal lane from the north bank across the shopping street."""
import numpy as np
from scipy.interpolate import PchipInterpolator
from arcade_end import junction
from field import section as s


def connect(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'osm_308674483.0:1' not in by:return
    bridge,lane,harbor=[by['osm_308674483.0:'+str(k)] for k in range(3)]
    up,down=[by['osm_1033108545.0:'+str(k)] for k in (4,5)]
    foot,path=[by['osm_1463673880.0:'+str(k)] for k in (7,8)]
    west,east=[by['osm_123167178.0:'+str(k)] for k in (3,4)]
    source='GSI 2201 / OSM 308674483 diagonal / DEM1'
    def cap(e,ring,i,tail):
        end=nodes[e['nodes'][1]]
        a,b=np.array(ring[i+1]),np.array(ring[i])
        t=.32*(b-a)/np.linalg.norm(b-a)
        e.update(shared_end=True,end_mouth=i,keep_sections=True,
                 rows=tail+[s(a,b,end[2]),s(end[:2]-t,end[:2]+t,end[2])])

    # The T junction at the bank and the sidewalk crossing are 7 m apart.
    bank=[[733.13,404.78],[731.60,403.23],[731.34,402.35],[724.78,407.27],
          [727.18,410.55],[733.84,405.75]]
    arm=junction(g,nodes[bridge['nodes'][0]],bank,source)
    arm(bridge,0,[],bridge['nodes'][1])
    arm(down,2,down['rows'][6:],down['nodes'][1])
    cap(up,bank,4,up['rows'][:-6])
    up['source']='field: '+source

    # Intersect the two east margin segments with normals to the west
    # margin. Insert the surveyed change of tangent itself, not a chord.
    a,b=np.array([734.488,398.572]),np.array([764.476,372.120])
    v=b-a
    def distance(p):return (p-a)@v/(v@v)
    edges=np.array([[735.46,400.055],[754.999,382.456],[765.572,373.481]])
    rows=[]
    for start,stop in zip(edges,edges[1:]):
        for p in np.linspace(start,stop,1+int(np.linalg.norm(stop-start)/.65))[:-1]:
            t=distance(p)
            if not .023<t<1:continue
            r=s(p,a+t*v,0)
            r[8]=0
            rows.append(r)
    rows.append(s(edges[-1],b,3.997))
    # At 7 m DEM1 ranges from 4.73 to 5.83 across this narrow lane.
    # Blend from bank level until the two sides agree again at ~20 m.
    xy=np.array([r[:2] for r in rows])
    dist=np.r_[0,np.cumsum(np.linalg.norm(np.diff(xy,axis=0),axis=1))]
    profile=PchipInterpolator([0,4,10,14,18,25.6,31.6,35.55,dist[-1]],
                              [6.347,5.92,5.29,4.96,4.75,4.55,4.37,4.15,3.997])
    for r,z in zip(rows,profile(dist)):r[2]=round(float(z),3)
    head=[[734.17,403.01],[735.76,402.01],rows[0][3:5],rows[0][5:7],
          [733.74,398.13],[732.27,399.35],[732.26,402.01],[733.69,403.45]]
    arm=junction(g,nodes[lane['nodes'][0]],head,source)
    arm(path,0,path['rows'][6:],path['nodes'][1])
    arm(lane,2,rows[1:-1],lane['nodes'][1])
    # Clear the bank curb as the sidewalk turns towards the next crossing.
    path["rows"][-1][3:5]=[743.54,419.10]
    cap(foot,head,4,foot['rows'][:-9])
    cap(bridge,head,6,bridge['rows'])
    # The arcade runs beneath a continuous roof. Its edges here are
    # inferred from the adjacent sections, not from the roof outline.
    cross=[[767.21,374.15],[771.17,370.47],[770.696,366.782],[768.99,364.801],
           [766.45,365.53],[762.59,369.30],rows[-1][5:7],rows[-1][3:5]]
    arm=junction(g,nodes[lane['nodes'][1]],cross,source)
    arm(east,0,east['rows'][8:],east['nodes'][1])
    arm(harbor,2,harbor['rows'][24:],harbor['nodes'][1])
    cap(west,cross,4,west['rows'][:-10])
    cap(lane,cross,6,lane['rows'])
    for tag in ('rounded_corners','measured_sections','survey_sections'):
        harbor.pop(tag,None)
