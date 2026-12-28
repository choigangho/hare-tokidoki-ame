"""Two closed GSI 2221 lanes at the bend beyond the F012 white house."""
import numpy as np
from shapely.geometry import LineString
from east_fork572 import landing
from field import section
from east_switchback import relocate


def profile(left,right,marks):
    # Each end of a nose follows its own surveyed margin. No random
    # offsets. A zero count interpolates a slope or a level landing.
    a,b=LineString(left),LineString(right)
    span,z,_=marks[0]
    rows=[]
    for station,height,count in marks[1:]:
        n=count or max(1,int(np.ceil((station-span)/.46)))
        for i in range(1,n+1):
            t=(span+(station-span)*i/n)/marks[-1][0]
            p,q=[line.interpolate(t,normalized=True).coords[0] for line in (a,b)]
            rows.append(section(p,q,z+(height-z)*i/n,int(count>0)))
        span,z=station,height
    return rows


def fit(g,nodes):
    east=next((e for e in g.edges if e['id']=='osm_307858897.0'),None)
    if not east:return
    old=east['rows']
    def node(p):
        i=g.node(p[:2],p[2])[0]
        assert i==len(nodes)
        nodes.append(list(p[:3]))
        return i
    def edge(key,start,end,rows,source):
        steps=sum(r[7] for r in rows)
        e=dict(id='F012:'+key,kind='계단' if steps else '비탈',nodes=[start,end],
               steps=steps,estimated=True,keep_sections=True,layer=0,rows=rows,
               source='field: F012 / GSI 2221 / DEM1, '+source)
        g.edges.append(e)
        return e

    # The GSI returns are staggered by about 3 m along the through path.
    # Neither of the two side entrances should cross the other landing.
    lo=node([376.79,412.17,55.59])
    hi=node([380.13,413.98,55.34])
    near=[[375.73,412.91],[377.07,413.55],[377.617,412.245],[376.763,411.378]]
    far=[[378.942,415.328],[381.169,414.614],[381.181,413.386],[379.02,412.694]]
    # F014/F017/F018 h180: the repeated transverse lines are grooves
    # on a continuous slope. Only the west entrance has vertical lips.
    gate=node([372.16,400.09,56.83])
    porch=[[371.334,399.539],[371.2,400.642],[373.12,400.72],[373.24,399.51]]
    a,b=old[0][3:5],old[0][5:7]
    south=profile([a,[369.977,387.496],[372.032,391.567],[371.991,395.618],porch[0]],
                  [b,[371.103,385.912],[373.034,389.982],[373.717,395.635],porch[3]],
                  [(0,59.934,0),(2,59.75,0),(5.7,59.25,0),(7.7,58.86,0),
                   (10.3,58.21,0),(12.4,57.41,0),(14.45,56.83,0)])
    # The two 2221 margins cross the survey boundary at different
    # stations. Clip them separately and keep the guide on the approach.
    cap=[section([370,387.542],[370,384.836],59.854),
         section([370.025,387.591],[370.59,385.412],59.827,center=[370.3,386.482]),
         section([370.075,387.69],[371.103,385.912],59.797,center=[370.593,386.854])]
    relocate(g,nodes,east['nodes'][0],cap[0][:3])
    entry=edge('slope',east['nodes'][0],gate,cap+south[4:-1],
               'grooved paving F017 h180, x370 boundary DEM1')
    # Cut at x=370, not at the end of the stairs outside this survey.
    side=[section([371.01,399.536],[370.92,400.625],56.83),
          section([370.80,399.534],[370.71,400.613],56.98,1),
          section([370.53,399.531],[370.47,400.598],57.14,1),
          section([370.27,399.528],[370.24,400.584],57.30,1),
          section([370,399.525],[370,400.570],57.30)]
    stair=edge('gate',gate,node(side[-1]),side,'F014 h270 stair clipped at west limit')
    stair['paved_strip']=dict(side='left',fraction=.34,first=3,last=5)
    near[0]=[375.638,412.839]
    road=profile([porch[1],[371.273,405.553],[372.96,409.375],near[0]],
                 [porch[2],[372.893,403.851],[372.999,405.57],[374.08,408.404],
                  [375.418,410.259],near[3]],
                 [(0,56.83,0),(3.25,56.52,0),(5.3,56.29,0),
                  (8,55.98,0),(10,55.72,0),(12.3,55.59,0)])
    approach=edge('approach',gate,lo,road[:-1],'F012 h000 wall bend')
    landing(nodes,gate,porch,[(stair,0),(approach,1),(entry,3)])
    # The cut at x=370 is oblique to the lane. A level cut compressed
    # the fall into 2.5cm on the short bank. Continue the first full
    # section as one plane through the surveyed boundary midpoint.
    rows=entry['rows']
    start=np.array(rows[0][:2])
    section_xy=np.array(rows[3][3:7]).reshape(2,2)
    slope=np.linalg.solve(section_xy-start,np.full(2,rows[3][2]-rows[0][2]))
    entry['side_heights']=[[r[2],r[2]] for r in rows]
    for i,r in enumerate(rows[:3]):
        points=np.array(r[3:7]).reshape(2,2)
        entry['side_heights'][i]=np.round(rows[0][2]+(points-start)@slope,5).tolist()
        r[2]=round(float(rows[0][2]+(r[:2]-start)@slope),5)
    link=edge('link',lo,hi,[
        section([377.58,413.93],[377.96,412.355],55.54),
        section([378.10,414.30],[378.35,412.48],55.47),
        section([378.53,414.82],[378.68,412.59],55.40)],'house corner grade estimated')
    east['nodes'][0]=hi
    east['rows']=old[108:]
    east['steps']=sum(r[7] for r in east['rows'])

    bottom=profile([near[2],[383.479,405.677]],[near[3],[382.625,404.809]],
                   [(0,55.59,0),(.35,55.59,0),(2.43,54.46,7),(4.60,53.34,7),
                    (6.05,52.69,4),(8.31,51.39,8),(8.8,51.39,0)])
    down=edge('garden',lo,node(bottom[-1]),bottom,'garden descent and access estimated')
    landing(nodes,lo,near,[(down,2),(approach,3),(link,1)])

    # F012 h000 shows the foot of this stair. Above the house, only
    # the two mapped margins and the elevation grid are available.
    left=[far[0],[378.552,417.288],[381.606,420.142],[383.307,422.614],
          [385.347,428.158],[387.427,441.927],[388.398,455.561],[388.205,462.433],
          [387.941,464.149],[386.547,467.817],[381.008,478.93]]
    right=[far[1],[380.4,417.429],[383.086,420.157],[384.543,422.381],
           [386.584,427.803],[388.437,439.605],[389.617,456.924],
           [389.572,461.342],[388.917,465.141],[381.865,479.553]]
    climb=profile(left,right,[
        (0,55.34,0),(1.90,56.60,8),(3.56,56.60,0),
        (6.1,57.56,6),(8.6,58.36,5),(9.3,58.36,0),
        (12.8,60.12,11),(15.4,61.24,7),(19.9,63.00,11),
        (23.9,63.80,5),(27.4,64.28,3),(32,64.71,0),(40.1,65.08,0),
        (44.0,66.52,9),(47.9,69.08,16),(49.1,69.40,2),
        (53.35,72.28,18),(54.25,72.28,0),(58.1,73.40,7),
        (62.0,74.52,7),(67.42,76.64,13),(68.2,76.64,0)])
    north=edge('grove',hi,node(climb[-1]),climb,'north flight count and access estimated')
    landing(nodes,hi,far,[(north,0),(link,3),(east,1)])
