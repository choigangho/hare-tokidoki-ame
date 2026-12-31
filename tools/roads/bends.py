"""Round interior survey chords only. Keep nodes, crossings and stair noses."""
import numpy as np
import shapely as sh


def turn(v):
    a,b=v[:-1],v[1:]
    return np.degrees(np.arctan2(abs(a[:,0]*b[:,1]-a[:,1]*b[:,0]),(a*b).sum(axis=1)))


def rounded(edge,walls):
    # Start the woodland spur at the tread boundary. Its guide lies on
    # the parent stair and must not affect the tangent of the first bend.
    skip=int(edge['id']=='side11' and edge.get('shared_start',False))
    raw=edge['rows'][skip:]
    if (len(raw)<3 or edge.get('keep_sections') or edge['layer'] or (edge.get('shared_start') and not skip) or 'side_heights' in edge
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
        if 'riser_m' in edge:
            # Only flat rows were split. Keep each exposed face attached
            # to its original stair even when a bend adds rows above it.
            faces=edge['riser_m']
            assert len(faces)==len(edge['rows'])
            lips=iter(h for h,r in zip(faces[skip:],raw) if r[7])
            edge['riser_m']=faces[:skip]+[next(lips) if r[7] else 0 for r in result]
        edge.update(rows=edge['rows'][:skip]+result,estimated=True,rounded_corners=count,
                    measured_sections=sum(not r[8] for r in raw),survey_sections=len(raw))


def apply(edges,houses):
    walls=sh.STRtree([sh.Polygon(p).buffer(0) for _,_,p,_ in houses])
    low=sh.STRtree([sh.Polygon(p).buffer(0) for _,_,p,h in houses if h is None])
    for edge in edges:
        # Bent stair noses have two panels and start at a triangular tip.
        # Their individual polygons are verified in audit.py.
        if "elbows" in edge:continue
        rounded(edge,walls)
        # Station exit runs below the elevated floor of B2326.
        obstacles=low if edge["id"]=="station-s" else walls
        fan(edge,obstacles)
        inside_corner(edge,obstacles)


def winding(left,right):
    # Each end of both margins must advance relative to BOTH sections.
    # A simple quadrilateral alone may still have an inverted triangle.
    across=right-left
    def cross(a,b):
        return a[:,0]*b[:,1]-a[:,1]*b[:,0]
    return np.column_stack([cross(w,np.diff(side,axis=0))
                            for w in (across[:-1],across[1:]) for side in (left,right)])


def fan(edge,walls):
    """Spread turns over nearby cross sections without moving foot positions."""
    from scipy.optimize import minimize
    raw=edge['rows']
    r=np.array(raw)
    sides=r[:,3:7].reshape(-1,2,2)
    area=winding(sides[:,0],sides[:,1])
    sign=np.sign(np.median(area))
    bad=np.flatnonzero((area*sign<=0).any(axis=1))
    if not len(bad):return
    assert edge['id'] not in ('tile-s','tile-n','school-pass')
    for group in np.split(bad,np.flatnonzero(np.diff(bad)>6)+1):
        i=max(0,group[0]-3)
        j=min(len(raw),group[-1]+5)
        original=sides[i:j].copy()
        center=r[i:j,None,:2]
        delta=original-center
        def shifted(x):
            theta=x[:,None]
            return center+np.cos(theta)[:,:,None]*delta+np.sin(theta)[:,:,None]*np.stack([-delta[:,:,1],delta[:,:,0]],2)
        def margin(x):
            q=shifted(x)
            return (sign*winding(q[:,0],q[:,1])-.006).ravel()
        bounds=[(-1.45,1.45)]*(j-i)
        if i:bounds[0]=(0.,0.)
        if j<len(raw):bounds[-1]=(0.,0.)
        cost=lambda x: x@x+.3*np.sum(np.diff(x)**2)
        sol=minimize(cost,np.zeros(j-i),method='SLSQP',bounds=bounds,
                     constraints={'type':'ineq','fun':margin},options={'maxiter':60})
        a=shifted(sol.x).round(3)
        l,b=a[:,0],a[:,1]
        polys=sh.polygons(np.stack([l[:-1],l[1:],b[1:],b[:-1]],1))
        if not sol.success or (sign*winding(l,b)<=0).any() or walls.query(polys,predicate='intersects').size:
            # If rotation alone fails, solve the inner edge separately.
            continue
        for k,pair in enumerate(a,i):
            if (sides[k]==pair).all():continue
            raw[k][3:7]=pair.ravel().tolist()
            raw[k][8]=1
            edge['estimated']=True
            edge['fan_adjusted']=True


def loops(rows):
    """Detect nonadjacent overlaps as well as reversed individual triangles."""
    a,b=rows[:,3:5],rows[:,5:7]
    poly=sh.polygons(np.stack([a[:-1],b[:-1],b[1:],a[1:]],1))
    i,j=sh.STRtree(poly).query(poly,predicate='intersects')
    keep=i+1<j
    i,j=i[keep],j[keep]
    k=sh.area(sh.intersection(poly[i],poly[j]))>1e-7
    return list(zip(i[k],j[k]))


def inside_corner(edge,walls):
    from scipy.optimize import minimize
    raw=edge['rows']
    rows=np.array(raw)
    for trial in range(10):
        a,b=rows[:,3:5],rows[:,5:7]
        area=winding(a,b)
        sign=np.sign(np.median(area))
        rev=np.flatnonzero((sign*area<=0).any(axis=1))
        pairs=loops(rows)
        if len(rev):pairs.append((rev[0],rev[0]+1))
        if not pairs:return
        assert edge['id'] not in ('tile-s','tile-n','school-pass')
        i,j=pairs[0]
        start=max(0,i-5)
        stop=min(j+7,len(raw))
        l=rows[start:stop,3:5].copy()
        r=rows[start:stop,5:7].copy()
        c=rows[start:stop,:2]
        target=[l,r]
        n=stop-start
        def cost(x):
            offsets=x.reshape(-1,2)
            return x@x+.2*np.sum(np.diff(offsets,axis=0)**2)
        for which in sorted([0,1],key=lambda k:np.linalg.norm(target[k][j-start]-target[k][i-start])):
            p=target[which]
            axis=c[-1]-c[0]
            axis/=max(.001,np.linalg.norm(axis))
            def positions(x):
                result=target.copy()
                result[which]=p+x.reshape(-1,2)
                return result
            def limits(x):
                q=positions(x)
                return np.r_[(sign*winding(*q)-.004).ravel(),
                             np.diff(q[which],axis=0)@axis-.0015,
                             np.linalg.norm(q[which]-c,axis=1)-.21]
            sol=minimize(cost,np.zeros(n*2),method='SLSQP',
                         bounds=[(0,0)]*2+[(-.45,.45)]*(2*n-4)+[(0,0)]*2,
                         constraints={'type':'ineq','fun':limits},options={'maxiter':70})
            if not sol.success:continue
            left,right=np.round(positions(sol.x),3)
            strips=sh.polygons(np.stack([left[:-1],left[1:],right[1:],right[:-1]],1))
            if walls.query(strips,predicate='intersects').size:continue
            for k,pair in enumerate(zip(left,right),start):
                if (rows[k,3:7]==np.r_[pair]).all():continue
                rows[k,3:7]=np.r_[pair]
                raw[k][3:7]=rows[k,3:7].tolist()
                raw[k][8]=1
                edge['estimated']=edge['fan_adjusted']=True
            break
        else:
            break
    raise ValueError((edge['id'], 'folded road margin',i,j))
