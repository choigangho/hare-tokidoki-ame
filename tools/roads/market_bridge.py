"""School footbridge, using the local frame of main's Bridge.gd."""
import numpy as np
from field import section
from survey import world


def connect(g):
    by={e['id']:e for e in g.edges}
    if 'bridge-s' not in by:return
    deck,stair,link=[by[k] for k in ('bridge','bridge-s','arcade-bridge')]
    start,_,end=np.array(next(b['pts'] for b in world['bridges'] if b['id']=='w466766613'))
    length=np.linalg.norm(end-start)
    u=(end-start)/length
    v=u[::-1]*[1,-1]
    def strip(d,left,right,h,step=0):
        p=end+u*d
        return section(p+v*left,p+v*right,h,step)
    def smooth(t):
        x=np.clip(t,0,1)
        return x*x*(3-2*x)
    top,low=9.58,3.36
    run=.2857
    lower=9.-28*run
    upper=lower-1.2-12*run
    rise=(top-low)/40
    # N239 shows both returns around the wider rail-side lookout.
    # Retain the surveyed approach at the school end.
    head=upper-.65
    road=deck['rows'][:6]
    for d in np.linspace(3.05-length,head,61):
        half=1.1+2.2*smooth((6-abs(length+d-14.45))/4.4)
        blend=smooth((d-upper+4.2)/3.7)
        road.append(strip(d,-half*(1-blend)-1.5*blend,half*(1-blend)+1.8*blend,top))
    flight=[road[-1]]
    for i in range(12):
        flight.append(strip(upper+i*run,-1.50,1.80,top-rise*(i+1),1))
    flight.append(strip(lower-1.20,-1.50,1.80,top-12*rise))
    flight.append(strip(lower-.30,-1.50,1.,top-12*rise))
    for i in range(28):
        flight.append(strip(lower+i*run,-1.50,1.,top-rise*(i+13),1))
    flight.append(strip(9.,-1.50,1.,low))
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
