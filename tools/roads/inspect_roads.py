"""Draw plates locally; graphic containing GSI photography must stay private."""
import sys, collections
from survey import *
import shapely as sh
import networkx as nx
from PIL import ImageOps
palette={'계단':'#bc5224','비탈':'#8f65a9','찻길':'#20608d','골목':'#218f72','육교':'#a33956','지하도':'#353442'}
def lip_points(e,i):
    r=e['rows'][i]
    return [r[3:5],*e['nose_cuts'].get(str(i),[]),r[5:7]]

def bands(e):
    r=np.asarray(e['rows'])
    if 'nose_cuts' in e:
        contours=[lip_points(e,i) for i in range(len(r))]
        return np.array([sh.Polygon(a[::-1]+b) for a,b in zip(contours,contours[1:])])
    lines=[r[:,3:5],r[:,5:7]]
    if 'elbows' in e:lines.insert(1,np.asarray(e['elbows']))
    # A shared guide spans the full junction mouth. Keep one polygon
    # per guide so removing it does not leave half a strip on the slab.
    if 'elbows' in e and (e.get('shared_start') or e.get('shared_end')):
        lo=int(e.get('shared_start',False))
        hi=len(r)-int(e.get('shared_end',False))
        arms=dict(elbows=e['elbows'][lo:hi],rows=r[lo:hi])
        return np.concatenate([bands(dict(rows=r[:lo+1])),bands(arms),
                               bands(dict(rows=r[hi-1:]))])
    return np.concatenate([sh.polygons(np.stack((a[:-1],a[1:],b[1:],b[:-1]),axis=1))
                           for a,b in zip(lines,lines[1:])])
def audit(d):
    graph=nx.Graph()
    houses=[Polygon(p).buffer(0) for _,_,p,*_ in d['houses']]
    tree=sh.STRtree(houses)
    issues=[]
    for e in d['edges']:
        a,b=e['nodes']
        graph.add_edge(a,b)
        rows=e['rows']
        for i,k in [(a,0),(b,-1)]:
            assert np.max(np.abs(np.subtract(rows[k][:3],d['nodes'][i])))<.002,(e['id'],i)
        l=LineString([p[:2] for p in rows])
        # Unioning repaired strips can hide a margin crossing itself
        # several treads back. Check each raw line before any repair.
        assert l.is_simple,(e['id'],'guide crosses itself')
        for col in (3,5):
            margin=LineString([p[col:col+2] for p in rows])
            assert margin.is_simple,(e['id'],'margin crosses itself',col)
        surfaces=bands(e)
        if 'mouth' in e:surfaces=surfaces[1:]
        shape=sh.union_all(sh.make_valid(surfaces))
        if 'paving' in e:shape=shape.union(Polygon(np.array(e['paving'])[:,:2]))
        if 'junction' in e:shape=shape.union(Polygon(e['junction']))
        for i in tree.query(shape,predicate='intersects'):
            if len(d['houses'][i])>3 and d['houses'][i][3] is not None:
                if max(p[2] for p in rows)+1.75<d['houses'][i][3]:continue
            # F077 is a rooftop walk. Only clear a projection if the
            # entire deck lies above the actual top of the gray block.
            if e['id']=='F066:deck' and d['houses'][i][0]=='B1939':
                if e['layer']==1 and min(p[2] for p in rows)>d['houses'][i][1]+5:continue
            h=houses[i]
            if h.intersection(shape).area>1e-6:
                issues.append([e['id'],d['houses'][i][0],round(h.intersection(shape).area,2),round(l.intersection(h).length,2)])
    print('components',sorted(map(len,nx.connected_components(graph)),reverse=True))
    print('outline overlaps',len(issues),'center crossing',sum(v[-1]>0 for v in issues))
    return issues
def surface_bounds(e):
    # Even if a route stays in the next square, its outer curb or
    # junction can extend into this one. PIL clips to the actual tile.
    pts=np.asarray(e['rows'])[:,3:7].reshape(-1,2)
    for key in ('elbows','junction','paving'):
        if key in e:pts=np.vstack((pts,np.asarray(e[key])[:,:2]))
    return box(*pts.min(axis=0),*pts.max(axis=0))

def plate(cache,X,Y,d,S=720):
    a,h=photo(cache,X,Y,S)
    result=Image.new('RGB',(2*S,S))
    for side,im in enumerate([a.copy(),a.copy()]):
        canvas=ImageDraw.Draw(im,'RGBA')
        def tr(p):return ((p[0]-X)*S/100,(Y+100-p[1])*S/100)
        if side:
            for e in d['edges']:
                if not surface_bounds(e).intersects(box(X,Y,X+100,Y+100)):continue
                if 'junction' in e:canvas.polygon([tr(p) for p in e['junction']],palette['찻길']+'dd')
                if 'paving' in e:canvas.polygon([tr(p) for p in e['paving']],palette['찻길']+'dd')
                if 'on_paving' in e:continue
                rows=e['rows']
                for k,(u,v) in enumerate(zip(rows,rows[1:]),1):
                    if k==1 and e.get('shared_start'):continue
                    if k==len(rows)-1 and e.get('shared_end'):continue
                    if 'elbows' in e:
                        a,b=e['elbows'][k-1:k+1]
                        canvas.polygon(list(map(tr,[u[3:5],v[3:5],b,v[5:7],u[5:7],a])),palette[e['kind']]+'dd')
                        if v[7]:canvas.line(list(map(tr,[v[3:5],b,v[5:7]])),'#fff5be',1)
                        continue
                    canvas.polygon([tr(u[3:5]),tr(v[3:5]),tr(v[5:7]),tr(u[5:7])],palette[e['kind']]+'dd')
                    if not v[7]:continue
                    a,b=np.array(v[3:7],float).reshape(2,2)
                    strip=e.get('paved_strip')
                    if strip and strip['first']<=k<=strip['last']:
                        fraction=(strip['fractions'][k-strip['first']+1]
                                  if 'fractions' in strip else strip['fraction'])
                        inset=(b-a)*fraction
                        if strip['side']!='right':a+=inset
                        if strip['side']!='left':b-=inset
                        short=strip.get('short_right',{}).get(str(k),0)
                        if short:b-=short*(b-a)/np.linalg.norm(b-a)
                        turns=strip.get('nose_cuts',{}).get(str(k))
                        if turns:
                            canvas.line([tr(p) for p in [a,*turns,b]],'#fff5be',1)
                            continue
                    cuts=[a]
                    for start,end,t0,t1,width,*samples in e.get('tracks',[]):
                        if start<=k<=end:
                            t=t0+(t1-t0)*(k-start+1)/(end-start+1)
                            if samples:t,width=samples[0][k-start+1]
                            bends=e.get('nose_cuts',{}).get(str(k))
                            cuts.extend(bends or [a+(b-a)*(t+off) for off in (-width/2,width/2)])
                    cuts.append(b)
                    for l,h in zip(cuts[::2],cuts[1::2]):
                        canvas.line([tr(l),tr(h)],'#fff5be',1)
        else:
            for p in world['lanes']+world['roads']:
                canvas.line(list(map(tr,p['pts'])),'#df6427bd',round(p.get('w',p.get('w_med',1.5))*S/100),joint='curve')
        for k in ['2201','2221']:
            for l in gsi[k]:canvas.line(list(map(tr,l)),'#59ffff',1)
        result.paste(im,(side*S,0))
    result.save(cache/f'compare-{X}-{Y}.jpg',quality=95)
def profiles(cache,d):
    edges=d['edges']
    for start in range(0,len(edges),40):
        page=Image.new('RGB',(1280,((len(edges[start:start+40])+3)//4)*122),'#f7f5f1')
        draw=ImageDraw.Draw(page)
        for j,e in enumerate(edges[start:start+40]):
            x=j%4*320+10;y=j//4*122
            r=np.array(e['rows'])
            s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(r[:,:2],axis=0),axis=1))]
            z=terrain(*r[:,:2].T)
            lo,hi=np.nanmin([z,r[:,2]]),np.nanmax([z,r[:,2]])
            def pt(k,h):return (x+295*s[k]/s[-1],y+110-(h-lo)*82/max(1,hi-lo))
            draw.text((x,y+5),f"{e['id']}   {s[-1]:.1f} m    {lo:.1f} ... {hi:.1f} m",fill='#1b3446')
            for k in range(1,len(r)):
                if np.isfinite(z[k-1:k+1]).all():draw.line([pt(k-1,z[k-1]),pt(k,z[k])],'#b3a58a',3)
                line=[pt(k-1,r[k-1,2]),pt(k,r[k,2])]
                if r[k,7]:
                    base=r[k-1,2]
                    strip=e.get('paved_strip')
                    if 'riser_m' in e:
                        rise=e['riser_m'][k]
                        base=r[k,2]+np.clip(base-r[k,2],-rise,rise)
                    elif strip and 'riser' in strip and strip['first']<=k<=strip['last']:
                        # Follow the actual inclined tread, including descending runs.
                        base=r[k,2]+np.clip(base-r[k,2],-strip['riser'],strip['riser'])
                    line.insert(1,pt(k,base))
                draw.line(line,'#1c6591',2)
        page.save(cache/f'profile-{start}.png')
if __name__=='__main__':
    from tiles import more
    cache=private_dir(Path(sys.argv[1]))
    for key,lines in more(cache).items():gsi[key].extend(lines)
    load_south(cache)
    d=read(Path(__file__).with_name('roads.json'))
    issues=audit(d)
    (cache/'overlap.json').write_text(json.dumps(issues))
    plate(cache,100,60,d)
    profiles(cache,d)
