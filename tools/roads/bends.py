"""Round interior survey chords only. Keep nodes, crossings and stair noses."""
import numpy as np
import shapely as sh


def turn(v):
    a,b=v[:-1],v[1:]
    return np.degrees(np.arctan2(abs(a[:,0]*b[:,1]-a[:,1]*b[:,0]),(a*b).sum(axis=1)))


def rounded(edge,walls):
    raw=edge['rows']
    if (len(raw)<3 or edge['layer'] or edge.get('shared_start') or 'side_heights' in edge
            or edge.get('paved_strip') or edge['id'].startswith(('tile-','north-','gym','gate','school-','shade-'))):
        return
    rows=np.array(raw)
    diff=np.diff(rows[:,:7],axis=0)
    length=np.linalg.norm(diff[:,:2],axis=1)
    angles=turn(diff[:,:2])
    sides=np.maximum(turn(diff[:,3:5]),turn(diff[:,5:7]))
    # Short isolated saw teeth occur where a corner has different radii on
    # the two shoulders. Do not interpolate across a real right-angle turn.
    mask=((angles>7)|(sides>12)) & (angles<74) & (np.minimum(length[:-1],length[1:])>.23)
    mask &= ~(rows[:-2,7]+rows[1:-1,7]+rows[2:,7]).astype(bool)
    if not mask.any():return
    # Several adjacent 45 cm chords often describe a single continuous
    # sweep. Fair their plan coordinates over a short neighbourhood first.
    # Leave isolated survey points and vertical profiles untouched.
    if not edge['steps'] and not (angles>=65).any() and len(raw)>6:
        from scipy.ndimage import gaussian_filter1d
        close=np.r_[False,np.maximum(length[:-1],length[1:])<.52,False]
        selected=close & (np.convolve(np.r_[False,mask,False],np.ones(5),'same')>0)
        plan=rows[:,[0,1,3,4,5,6]]
        delta=gaussian_filter1d(plan,1.32,axis=0,mode='nearest')-plan
        delta[~selected]=0
        amount=np.linalg.norm(delta.reshape(len(raw),3,2),axis=2).max(axis=1)
        candidate=plan+delta*np.minimum(1.,.105/np.maximum(amount,.001))[:,None]
        candidate=candidate.round(3)
        left,right=candidate[:,2:4],candidate[:,4:6]
        strips=sh.polygons(np.stack([left[:-1],left[1:],right[1:],right[:-1]],1))
        w=np.linalg.norm(left-right,axis=1)
        original=np.linalg.norm(plan[:,2:4]-plan[:,4:6],axis=1)
        if (sh.is_valid(strips).all() and not walls.query(strips,predicate='intersects').size
                and w.min()>=original.min()-.01 and abs(w-original).max()<.105):
            rows[:,[0,1,3,4,5,6]]=candidate
            rows[selected,8]=1
            adjusted=[[*r[:7],int(r[7]),int(r[8])] for r in rows.tolist()]
            diff=np.diff(rows[:,:7],axis=0)
            length=np.linalg.norm(diff[:,:2],axis=1)
        else:
            adjusted=raw
    else:
        adjusted=raw
    result=[raw[0]]
    count=0
    for i,active in enumerate(mask,1):
        if not active:
            result.append(adjusted[i])
            continue
        # A quadratic arc with the same parameters on all three tracks
        # preserves cross sections. The two margins follow their own data.
        radius=min(.45*min(length[i-1:i+1]),1.18)
        a=diff[i-1]*radius/length[i-1]
        b=diff[i]*radius/length[i]
        mid=rows[i,:7]
        dev=np.linalg.norm((b-a)[[0,1,3,4,5,6]].reshape(3,2),axis=1)*.25
        scale=min(1.,.14/max(dev.max(),1e-6),.035/max(abs(b[2]-a[2])*.25,1e-6))
        if radius*scale<.095:
            result.append(adjusted[i])
            continue
        t=np.linspace(0,1,1+min(10,max(3,int(np.ceil(radius*scale*7)))))[:,None]
        arc=(mid+scale*(t*t*b-(1-t)**2*a)).round(3)
        limits=rows[i-1:i+2]
        widths=np.linalg.norm(limits[:,3:5]-limits[:,5:7],axis=1)
        if min(np.linalg.norm(arc[:,3:5]-arc[:,5:7],axis=1))<min(widths)-.025:
            result.append(adjusted[i])
            continue
        checks=np.vstack([result[-1][:7],arc,adjusted[i+1][:7]])
        l,r=checks[:,3:5],checks[:,5:7]
        polys=sh.polygons(np.stack([l[:-1],l[1:],r[1:],r[:-1]],1))
        if not sh.is_valid(polys).all() or walls.query(polys,predicate='intersects').size:
            result.append(adjusted[i])
            continue
        result.extend([*row,0,1] for row in arc.tolist())
        count+=1
    result.append(raw[-1])
    if count:
        assert result[0]==raw[0] and result[-1]==raw[-1]
        assert [r for r in result if r[7]]==[r for r in raw if r[7]]
        edge.update(rows=result,estimated=True,rounded_corners=count,
                    measured_sections=sum(not r[8] for r in raw),survey_sections=len(raw))


def apply(edges,houses):
    walls=sh.STRtree([sh.Polygon(p).buffer(0) for _,_,p,_ in houses])
    for edge in edges:
        rounded(edge,walls)
