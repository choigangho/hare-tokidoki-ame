"""F308–321: one paved waiting area, three runs on a single ferry ramp."""
import numpy as np
from field import section


def connect(g):
    by={e['id']:e for e in g.edges}
    if 'w887936475-0' not in by:return
    src='field: F308/311/314/317/321 OSM bridge and footways, GSI aerial, tide and widths estimated'
    def path(n,k=None):
        return by['w887936%d-0'%n+('' if k is None else ':'+str(k))]
    def fixed(e):
        e.update(source=src,keep_sections=True,estimated=True,steps=0)
    # Keep surveyed axes, move all their shared pins together.
    pins={i:[*xy,z] for xy,(i,z) in g.nodes.items()}
    def move(idx,pt):
        prev=pins[idx]
        del g.nodes[tuple(prev[:2])]
        assert tuple(pt[:2]) not in g.nodes
        g.nodes[tuple(pt[:2])]=[idx,pt[2]]
        pins[idx]=list(pt[:3])
    def level(e,h):
        for n in e['nodes']:move(n,pins[n][:2]+[h])

    # Tidal water has DEM=0. The hinge and the floating stage are both
    # above it. A vehicle crosses without a stair at either end.
    quay,stage=2.148,1.48
    a,b=np.array([342.68,11.41]),np.array([339.47,-7.46])
    normal=np.array([a[1]-b[1],b[0]-a[0]])/np.linalg.norm(b-a)
    def slice_at(xy,l,r,h):
        return section(xy+l*normal,xy+r*normal,h)
    # F317: the vehicle lane occupies slightly more than half of the
    # usable deck. Both footways share its pitch and transverse seams.
    runs=[]
    for number,l,r in [(477,3.84,2.09),(475,2.09,-2.09),(476,-2.09,-3.86)]:
        e=path(number)
        fixed(e)
        e.update(rows=[slice_at(a,l,r,quay),slice_at(b,l,r,stage)],
                 kind='찻길' if number==475 else '비탈')
        for idx,row in zip(e['nodes'],e['rows']):move(idx,row)
        if number!=475:e['pedestrian_strip']=True
        runs.append(e)
    outer,vehicle,inner=runs
    # A common landing replaces a triangle of independent narrow strips.
    end=np.array([338.06,-15.29])
    landing=path(479)
    fixed(landing)
    landing.update(kind='찻길',layer=1,rows=[slice_at(b,.8,-.8,stage),
                    slice_at(end,.8,-.8,stage)])
    move(landing['nodes'][1],landing['rows'][-1])
    # Carry all four hinge vertices into the stage (millimetre rounding
    # of collinear points otherwise leaves hairline gaps).
    far=slice_at(end-.45*normal[::-1]*[-1,1],3.84,-3.86,stage)
    landing.update(paving=[e['rows'][-1][3:5]+[stage] for e in runs]+[
        inner['rows'][-1][5:7]+[stage],far[5:7]+[stage],far[3:5]+[stage]],
        on_paving=landing['id'])
    # Eliminate tiny automatic links at the hinge and a diagonal snap
    # on the stage. Retain the transverse path at each end.
    def link(i,j):
        return next(e for e in g.edges if e['source'].startswith('snap:') and set(e['nodes'])=={i,j})
    hinge=vehicle['nodes'][1]
    for e in (link(hinge,path(480,0)['nodes'][1]),link(inner['nodes'][0],path(484,4)['nodes'][0])):
        g.edges.remove(e)
    def unite(first,rest):
        for e in rest:
            assert first['nodes'][1]==e['nodes'][0]
            first['nodes'][1]=e['nodes'][1]
            g.edges.remove(e)
    unite(path(484,0),[path(484,1),path(484,2)])
    unite(path(484,3),[path(484,4)])
    unite(path(480,0),[path(480,1)])

    def guide(e,owner,points=None,width=.66):
        fixed(e)
        rows=[pins[e['nodes'][0]],*(points or []),pins[e['nodes'][1]]]
        delta=np.gradient(np.array(rows)[:,:2],axis=0)
        sides=delta[:,::-1]*[-1,1]*width/2/np.linalg.norm(delta,axis=1)[:,None]
        e.update(kind='골목',on_paving=owner,rows=[
            section(p[:2]+n,p[:2]-n,p[2]) for p,n in zip(rows,sides)])
    for e in (path(480,0),path(481),link(outer['nodes'][1],hinge),link(inner['nodes'][1],hinge)):
        guide(e,landing['id'])
        e['layer']=1

    # Match the entire southern lip of road87, retaining its centimetre
    # elevation changes. The eastern sidewalk continues past the terminal.
    driveway=by['w389515937-0:1']
    coast=by['w307664399-0:0']
    fixed(coast)
    level_edges=[by['w706001190-0:0'],by['w706001190-0:1'],by['w389515937-0:0'],
                 driveway,by['w307664399-0:1'],path(482,0),path(483,1)]
    for e in level_edges:level(e,quay)
    # Keep the full walking strip on the inland side of the quay corner.
    move(path(483,1)['nodes'][1],[327.66,28.33,quay])
    for r in coast['rows'][-9:]:
        r[2]=round(quay+(r[2]-quay)*min(1.,(r[0]-349.46)/3.5),3)
    coast['rows'][-1][2]=quay
    # F311 / F306 / F303: keep the tiled run between the planting
    # strip and the sea wall. Neither edge is surveyed in the GSI lines.
    for r in coast['rows']:
        x=[349.46,353,360.3,368.1,380]
        sea=np.interp(r[0],x,[1.33,1.48,1.54,1.49,1.55])
        land=np.interp(r[0],x,[1.82,1.80,1.67,1.59,1.62])
        n=np.array(r[3:5])-r[5:7]
        n/=np.linalg.norm(n)
        r[3:7]=np.round(np.r_[r[:2]+sea*n,r[:2]-land*n],3).tolist()
    coast['source']='field: F311/306/303/301 tiled promenade, GSI aerial, both edges estimated'
    for e in [*level_edges,link(by['w389515937-0:0']['nodes'][0],by['road87:0']['nodes'][1]),by['w389515937-0:2'],path(482,1),
              path(483,0),path(484,0),path(484,3)]:
        guide(e,driveway['id'])
    guide(by['w307664399-0:1'],driveway['id'],[
        [347.97,15.26,quay],[346.88,19.56,quay],[344.62,26.8,quay]])
    guide(path(483,1),driveway['id'],[
        [337.96,16.78,quay],[332.39,19.54,quay],[330.83,20.82,quay],[328.35,26.96,quay]])
    guide(driveway,driveway['id'],[[342.70,17.25,quay],[343.19,14.95,quay]],3.45)
    walk=by['w465895939-0']
    guide(walk,'road93',[[355.34,40.14,2.126],[350.,37.81,2.126]])
    left=[r[5:7]+[r[2]] for r in by['road87:0']['rows'][1:]]
    right=[r[3:5]+[r[2]] for r in by['road87:1']['rows'][:0:-1] if r[3]<345.6]
    assert left[-1]==right[0]
    apron=left+right[1:]+[[346.08,33.89,quay],[352.20,20.29,quay],[351.43,18.88,quay],
                          [351.32,18.48,quay],[351.37,18.10,quay],[351.59,17.56,quay],
                          [351.56,17.38,quay],[351.40,17.22,quay]]
    apron.extend([coast['rows'][-1][5:7]+[quay],coast['rows'][-1][3:5]+[quay]])
    apron.extend([r['rows'][0][3:5]+[quay] for r in runs])
    apron.append(inner['rows'][0][5:7]+[quay])
    apron.extend([[338.32,14.52,quay],[337.30,16.01,quay],[332.12,18.89,quay],
                  [330.26,20.40,quay],[328.39,24.04,quay]])
    driveway['paving']=apron
