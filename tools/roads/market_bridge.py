"""School footbridge, using the local frame of main's Bridge.gd."""
import numpy as np
from field import section
from survey import world


def connect(g):
    by={e['id']:e for e in g.edges}
    if 'bridge-s' not in by:return
    deck,stair,link=[by[k] for k in ('bridge','bridge-s','arcade-bridge')]
    start,_,end=np.array(next(b['pts'] for b in world['bridges'] if b['id']=='w466766613'))
    u=(end-start)/np.linalg.norm(end-start)
    v=u[::-1]*[1,-1]
    def strip(d,left,right,h,step=0):
        p=end+u*d
        return section(p+v*left,p+v*right,h,step)
    top,low=9.58,3.36
    run=.2857
    lower=9.-28*run
    upper=lower-1.2-12*run
    rise=(top-low)/40
    # Local metres along GSI 2713, signed offsets from the two 2223
    # outlines. N232/N239 show rounded, staggered returns. The free
    # margin inside the rails is estimated, not part of the stair width.
    from scipy.interpolate import CubicSpline
    origin=np.array([250.33,111.33])
    axis=np.array([15.88,-33.23])
    axis/=np.linalg.norm(axis)
    across=axis[::-1]*[-1,1]
    toe=strip(upper-.65,-1.50,1.80,top)
    stop=(toe[:2]-origin)@axis
    offsets=(np.array(toe[3:7]).reshape(2,2)-origin)@across
    east=[(.85,1.39),(3.1,1.32),(8.8,1.36),(9.54,1.49),
          (10.37,2.05),(11.62,2.97),(13.07,3.56),(14.24,3.71),
          (15.31,3.59),(16.11,3.36),(17.44,2.37),(18.96,1.55),
          (19.74,1.47),(21.38,1.94),(stop,offsets[0])]
    west=[(.85,-1.09),(2.72,-1.41),(8.85,-1.43),(9.65,-1.57),
          (11.0,-2.43),(13.1,-3.56),(14.74,-3.88),(15.96,-3.67),
          (16.81,-3.15),(18.35,-1.71),(19.16,-1.40),(20.08,-1.31),
          (stop,offsets[1])]
    left,right=[CubicSpline(*zip(*points),bc_type=("natural",(1,0.0))) for points in (east,west)]
    # The approach rows are replaced by the N198 plaza in rail_entry.
    road=deck['rows'][:6]
    for t in np.linspace(.85,stop,112)[:-1]:
        center=origin+axis*t
        road.append(section(center+across*left(t),center+across*right(t),top))
    road.append(toe)
    flight=[road[-1]]
    for i in range(12):
        flight.append(strip(upper+i*run,-1.50,1.80,top-rise*(i+1),1))
    flight.append(strip(lower-1.20,-1.50,1.80,top-12*rise))
    flight.append(strip(lower-.30,-1.50,1.,top-12*rise))
    for i in range(28):
        flight.append(strip(lower+i*run,-1.50,1.,top-rise*(i+13),1))
    flight.append(strip(9.,-1.50,1.,low))
    # The west rail steps in 80 cm at the landing. Approach along the
    # lower flight's axis before the lip rather than sidestepping on it.
    for row in flight[1:14]:
        t=min(1.,np.dot(np.subtract(row[:2],toe[:2]),u)/(12*run))
        row[:2]=np.round(row[:2]-v*.40*t*t*(3-2*t),3).tolist()
    for edge,rows in [(deck,road),(stair,flight)]:
        edge.update(rows=rows,estimated=True,keep_sections=True,
                    nodes=[g.node(r[:2],r[2])[0] for r in (rows[0],rows[-1])],
                    steps=sum(r[7] for r in rows),
                    source='field: Bridge.gd + N290 h000/h315 and N239 / upper flight estimated')
    link['nodes'][0]=stair['nodes'][1]
    link.update(rows=[flight[-1].copy(),link['rows'][-1]],on_paving='road70',
                keep_sections=True,estimated=True,source='field: N290 foot / apron estimated')


def apron(edges):
    """The cross street below the footbridge is a single graded floor."""
    by={e['id']:e for e in edges}
    if 'bridge-s' not in by:return
    main,west,east,alley=[by[k] for k in ('road70','road69:0','road72','road83')]
    def xyz(row,i):
        return row[i:i+2]+[row[2]]
    foot=by['bridge-s']['rows'][-1]
    end=next(i for i,r in enumerate(east['rows']) if r[:2]==[271.893,76.09])
    lip=east['rows'][end]
    outer=west['rows'][1]
    ring=[xyz(outer,3),[265.44,68.52,outer[2]],xyz(lip,3),xyz(lip,5),
          xyz(foot,3),xyz(foot,5),[262.83,76.60,3.24],xyz(outer,5)]
    # Only the route axis remains on the shared surface. Avoid the
    # former unmeasured projections into the opposite shopfront.
    for row in main['rows']:
        n=np.subtract(row[3:5],row[5:7])
        v=n*2.7/np.linalg.norm(n)
        row[3:7]=np.round(np.r_[row[:2]+v,row[:2]-v],3).tolist()
        row[8]=1
    main.update(paving=ring,paving_sides=[1,3,5,6],paving_center=main['rows'][0][:3],
                on_paving='road70',estimated=True,source='field: N290/301 + GSI 2201 / grade estimated')
    west['shared_start']=True
    east['rows'][end+1:]=[east['rows'][-1]]
    east['shared_end']=True
    approach=[r for r in alley['rows'] if r[1]<67.45]
    for r in approach:
        t=np.clip((r[1]-62.)/6.14,0,1)
        r[2]=round(r[2]+.165*t*t,3)
    approach.extend([section(ring[0][:2],ring[1][:2],outer[2]),alley['rows'][-1]])
    alley.update(rows=approach,shared_end=True)
    for edge in (east,alley):
        edge['source']+=' / N301 GSI 2201 market mouth estimated'


def camera_lane(g,nodes):
    """Ground passage west of the bridge, not the stair above it."""
    by={e['id']:e for e in g.edges}
    if 'bridge-s' not in by:return
    avenue,market=by['road69:2'],by['road70']
    start=by['w1463673882-2']['nodes'][1]
    end=market['nodes'][0]
    # camera_lane.BAYS: two drops by the avenue, then a shallow sill.
    o=np.array([261.22,83.70])
    u=np.array([2.51,-4.03])
    u/=np.linalg.norm(u)
    v=u[::-1]*[-1,1]
    def cut(x,l,r,h,lip=0):
        return section(o+x*u+l*v,o+x*u+r*v,h,lip)
    def guide(index):
        x,y,h=nodes[index]
        return section([x,y]+.40*v,[x,y]-.40*v,h)
    a,b=avenue['paving'][7],avenue['paving'][6]
    avenue['paving_sides'].remove(6)
    # Share the exact stair foot and split the plaza boundary at the shop.
    ring=market['paving']
    l=ring[5]
    r=np.round(np.array(l)*.26+np.array(ring[6])*.74,3).tolist()
    ring.insert(6,r)
    market['paving_sides']=[1,3,6,7]
    rows=[guide(start),section(a[:2],b[:2],(a[2]+b[2])/2),
          cut(-.04,1.98,.17,3.65),cut(.23,1.93,.09,3.51,1),
          cut(.61,1.88,.07,3.39,1),cut(1.58,1.78,.06,3.39),
          cut(2.68,1.65,.06,3.45,1),cut(3.80,1.54,.06,3.45),
          cut(4.72,1.43,.06,3.45),cut(4.94,1.41,-.08,3.45),
          cut(5.18,1.38,-.46,3.45),cut(5.54,1.34,-.99,3.45),
          cut(5.92,1.30,-1.24,3.45),cut(6.68,1.25,-1.42,3.36,1),
          section(l[:2],r[:2],(l[2]+r[2])/2),guide(end)]
    levels=[[q[2],q[2]] for q in rows]
    levels[1]=[a[2],b[2]]
    levels[-2]=[l[2],r[2]]
    g.edges.append(dict(id='camera-lane',nodes=[start,end],rows=rows,
                        side_heights=levels,layer=0,kind='계단',steps=4,
                        shared_start=True,shared_end=True,keep_sections=True,
                        estimated=True,source='field: camera_lane.BAYS + N290 / gap beside bridge estimated'))
