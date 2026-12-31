"""Grey non-walkable DEM context. Keep survey elevations independent of the cut."""
from survey import terrain,np

def relief(edges,area):
    x,y,u,v=map(int,area.bounds)
    xx,yy=np.meshgrid(np.arange(x,u+1,2),np.arange(y,v+1,2))
    z=terrain(xx.astype(float),yy.astype(float))
    z=np.where(np.isfinite(z),z,2.5)
    # Lower all four terrain corners under each swept road band. Bridges
    # keep their clearance. The lab leaves the tunnel in an open cut.
    for e in edges:
        if e['kind']=='육교':continue
        r=np.array(e['rows'])
        # A lane can own an adjoining plaza as well as a junction.
        # Keep the legacy joint cut for existing, locked approaches.
        for key in ('junction','paving','apron'):
            if key not in e:continue
            if key=='apron' and not e.get('cut_apron'):continue
            separate=e.get('separate_plaza_cut',False)
            if key=='paving' and 'junction' in e and not separate:continue
            ring=np.array(e[key])[:,:2]
            i,j=np.floor((ring.min(0)-[x+.04,y+.04])/2).astype(int)
            k,m=np.ceil((ring.max(0)-[x-.04,y-.04])/2).astype(int)
            sub=z[max(0,j):m+1,max(0,i):k+1]
            floor=r[0,2]
            if key=='apron':
                floor=min(t[2] for t in e[key])
            elif key=='paving' or ('paving' in e and not separate):
                floor=min(t[2] for t in e['paving'])
                if separate:floor=min(floor,e['paving_center'][2])
            np.minimum(sub,floor-.09,out=sub)
        a=np.stack([r[:-1,3:5],r[:-1,5:7],r[1:,3:5],r[1:,5:7]],1)
        lo=np.floor((a.min(1)-[x+.04,y+.04])/2).astype(int)
        hi=np.ceil((a.max(1)-[x-.04,y-.04])/2).astype(int)
        floor=r[:,2]
        if 'side_heights' in e:
            floor=np.minimum(floor,np.min(e['side_heights'],axis=1))
        for (i,j),(k,m),h in zip(lo,hi,np.minimum(floor[:-1],floor[1:])):
            sub=z[max(0,j):m+1,max(0,i):k+1]
            np.minimum(sub,h-.09,out=sub)
    return dict(origin=[x,y],spacing=2,cm=np.floor(z*100).astype(int).tolist())
