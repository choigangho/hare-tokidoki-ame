"""Station crossing. Keep the diagonal zebra outside the cropped through route."""
import numpy as np
import shapely as sh


def sheet(shade,ring):
    polygon=sh.Polygon(ring)
    assert polygon.is_valid
    for tri in sh.constrained_delaunay_triangles(polygon).geoms:
        yield [shade,[list(pt) for pt in list(tri.exterior.coords)[:3]]]


def corner(road):
    # The outer gutter hairpins inside the existing first strip. A single
    # transverse cut per row would fold back across itself here.
    lo,hi=107,137
    # Recess at the shop door. Extend each cut along its own axis,
    # leaving the three bus-side break lines exactly where they were.
    adjustments=[.045,.082,.196,.322,.493,.69,.894,1.024,.997,.881,.723,
                 .579,.478,.377,.29,.22,.173,.137,.103,.074,.037]
    for i,extra in enumerate(adjustments,108):
        row=road['rows'][i]
        start,end=np.array(row[3:7]).reshape(2,2)
        ratio=extra/np.linalg.norm(start-end)
        row[3:5]=(start+ratio*(start-end)).tolist()
        road['bank_cuts'][i]=[(t+ratio)/(1+ratio) for t in road['bank_cuts'][i]]
        road['side_heights'][i][0]=round(np.interp(i,[107,112,117,120,125,129],
                                                   [road['side_heights'][lo][0],3.026,3.058,2.995,2.918,2.875]),4)
    a,b={},{}
    for i in range(lo,hi+1):
        r=road['rows'][i]
        a[i]=r[3:5]+[road['side_heights'][i][0]]
        side=np.array(r[3:7]).reshape(2,2)
        p=side[0]+road['bank_cuts'][i][0]*(side[1]-side[0])
        b[i]=[*p.tolist(),road['bank_levels'][i][0]]
    patch=road['park_sections']
    cuts,levels=patch['rows'][lo-patch['start']]
    def end_cut(i):
        row=road['rows'][lo]
        u,v=np.asarray(row[3:7]).reshape(2,2)
        return [*(u+cuts[i]*(v-u)),levels[i]]
    p=end_cut(2)
    # Drain outside edge, vertical change to lip, horizontal setback.
    # The drop starts before the tactile paving and finishes at the turn.
    survey=[
        (121.03,-46.89,.163,.39),(119.84,-48.49,.193,.39),
        (118.55,-49.93,.209,.408),(117.90,-50.76,.207,.433),
        (117.58,-51.44,.209,.417),(117.375,-52.095,.203,.397),
        (117.33,-52.63,.174,.377),(117.422,-53.258,.132,.365),
        (117.648,-53.847,.108,.358),(117.937,-54.351,.077,.349),
        (118.332,-54.802,.062,.343),(118.846,-55.174,.048,.352),
        (119.388,-55.439,.042,.363),(120.062,-55.716,.024,.349),
        (121.197,-56.154,.02,.367),(122.151,-56.522,.026,.383),
        (123.47,-57.058,.024,.389),(124.39,-57.493,.034,.364)]
    gutter=[p]+[[x,y,round(2.874+(y+57)*.00072,5)] for x,y,_,_ in survey]+[a[132]]
    rim=[end_cut(1)]
    lip=[end_cut(0)]
    for i,(_,_,rise,offset) in enumerate(survey,1):
        d=np.subtract(gutter[i+1][:2],gutter[i-1][:2])
        xy=gutter[i][:2]+d[::-1]*[-1,1]*offset/np.linalg.norm(d)
        rim.append([*xy.round(7).tolist(),gutter[i][2]])
        lip.append([*rim[-1][:2],round(gutter[i][2]+rise,5)])
    rim.append(a[132])
    lip.append(a[132])
    panels=[]
    for shade,ring in ((.50,gutter+[a[i] for i in range(133,hi+1)]+list(b.values())[::-1]),
                       (.68,list(a.values())[:132-lo]+lip[::-1])):
        panels.extend(sheet(shade,ring))
    for i in range(1,len(lip)):
        panels.extend([[.42,[gutter[i-1],gutter[i],rim[i],rim[i-1]]],
                       [.35,[rim[i-1],rim[i],lip[i],lip[i-1]]]])
    road['first_bank']=dict(start=lo,end=hi,panels=panels,gutter=gutter,lip=lip)
    road['source']+=' / N460 N451 N462 inside gutter and rolled kerb, rise estimated'


def fit(edges,nodes,houses):
    by={e['id']:e for e in edges}
    if 'N458:front' not in by:
        return
    west=by['road52:0']
    import park433
    face=park433.fit(edges,nodes,houses)
    corner(west)
    link=by['station:crosswalk']
    rows=link['rows']
    old=link['paving']
    start,end=link['nodes']

    def node(row):
        nodes.append(row[:3])
        return len(nodes)-1

    def cross(left,right,z,step=0):
        return [*np.mean([left,right],axis=0).round(7).tolist(),z,*left,*right,step,1]

    def guide(x,y,z):
        return [x,y,z,x,round(y+.36,5),x,round(y-.36,5),0,1]

    # This is the east-west guide across shared pavement, not the paint.
    # Keep the trimmed southern skirt where the road passes both steps.
    source='field: N460 N462 N458 / through guide around doorsteps, crop and elevation estimated'
    route=[rows[0],guide(118.69,-56.18,2.874),guide(120.24,-56.49,2.875),
           guide(121.61,-56.91,2.875),guide(123.52,-57.51,2.874),
           guide(124.78,-57.65,2.874),guide(126.14,-57.58,2.863),
           guide(127.28,-57.32,2.856),guide(129.06,-56.905,2.85),
           guide(130.57,-56.434,2.83),guide(132.31,-55.87,2.82),
           guide(133.52,-55.434,2.781),guide(134.44,-55.223,2.76),*rows[-3:]]
    crossing=node(route[2])
    a=node(route[8])
    b=node(route[10])
    for k,u,v,lo,hi in (('station:crosswalk',start,crossing,0,2),('N460:through',crossing,a,2,8),('N462:plate',a,b,8,10),
                         ('N462:exit',b,end,10,len(route)-1)):
        e=link if lo==0 else dict(id=k,kind='골목',layer=0,steps=0)
        e.update(nodes=[u,v],keep_sections=True,estimated=True,source=source,
                 on_paving=link['id'],rows=route[lo:hi+1])
        if lo:
            edges.append(e)
    # The public path previously ended in the drain. Keep both sides
    # inside the raised walk, then turn down the lowered lip. Read the
    # path height from the design triangles, not the collision engine.
    def level(pt):
        for shade,pts in west['first_bank']['panels']:
            if len(pts)!=3:
                continue
            v,w,t=np.asarray(pts)
            basis=np.array([w-v,t-v])
            m,n=np.linalg.solve(basis[:,:2].T,pt-v[:2])
            if min(m,n,1-m-n)>=-1e-7:
                return round(float(v[2]+m*basis[0,2]+n*basis[1,2]),6)
        raise ValueError(pt)

    sidewalk=by['w533075207-0']
    arr=sidewalk['rows']
    for i,row in enumerate(arr[:24]):
        offset=1.36*(1-i/24)**1.28
        for col in (0,3,5):
            row[col]=round(row[col]+.72*offset,5)
            row[col+1]=round(row[col+1]-.693*offset,5)
        if i<7:
            row[2]=level(row[:2])
    corner_node=sidewalk['nodes'][0]
    nodes[corner_node]=arr[0][:3]
    sidewalk['source']+=' / N460 raised walk, transition estimated'
    turn=[arr[0][:3]+arr[0][5:7]+arr[0][3:5]+[0,1]]
    for x,y,u,v in [(121.04,-49.096,.423,-.262),(120.151,-50.56,.436,-.194),
                    (119.58,-52.064,.443,-.063),(119.529,-53.126,.445,.04),
                    (119.798,-54.19,.414,.113),(120.125,-55.138,.402,.071)]:
        turn.append(cross([x+u,y+v],[x-u,y-v],level([x,y])))
    turn.append(cross([120.64,-56.49],[119.84,-56.49],route[2][2]))
    edges.append(dict(id='N460:turn',kind='골목',layer=0,steps=0,estimated=True,
                      nodes=[corner_node,crossing],source=source,rows=turn,
                      keep_sections=True,on_paving=link['id']))

    # Leave the measured mouths open. Their end chords are also the
    # start of the physical side paths beyond the shared floor.
    ring=[r[3:5]+[r[2]] for r in west['rows'][134:128:-1]]
    ring.extend([[126.71,-56.626,2.868],[127.482,-56.593,2.85],[130.026,-55.601,2.85],
                 [130.408,-55.612,2.832],[130.974,-55.482,2.82],[133.247,-54.584,2.82],
                 [133.594,-54.246,2.784],*old[10:13],[138.024,-57.14,2.73],
                 [136.4,-56.35,2.744],[134.12,-56.35,2.76],[132.34,-56.89,2.82],
                 [130.65,-57.537,2.831],[127.821,-58.407,2.85],[126.43,-58.552,2.871],
                 [125.272,-58.469,2.873],[123.466,-58.391,2.873]])
    link['paving']=ring
    link['paving_sides']=[i for i in range(len(ring)) if i not in (0,1,2,3,4,7,10,14)]

    # Short return of the drain on the shop side. End at the grey
    # platform. The separate crossing paint is not a kerb.
    return_line=[ring[2],[125.241,-57.346,2.872],[125.729,-57.172,2.871],
                 [126.238,-56.948,2.87],[126.823,-56.743,2.863],ring[7]]
    link['return_line']=return_line
    panels=[]
    for shade,loop in ((.60,ring[2:8]+return_line[-2:0:-1]),
                       (.50,ring[:2]+return_line+ring[8:])):
        panels.extend(sheet(shade,loop))
    link['paving_panels']=panels

    def reach(idx,j):
        x,y,z=route[idx][:3]
        return [cross([x-.33,y],[x+.33,y],z),cross(ring[j][:2],ring[j+1][:2],ring[j][2])]

    sill=reach(8,7)
    sill.extend([cross([127.566,-56.456],[129.946,-55.535],3.147,1),
                 cross([127.39,-55.996],[129.742,-54.941],3.147)])
    wood=reach(10,10)
    wood.extend([cross([130.974,-55.369],[133.202,-54.486],2.932,1),
                 cross([130.824,-55.018],[133.109,-54.124],3.079,1),
                 cross([130.628,-54.466],[132.902,-53.662],3.079)])
    for k,j,branch in (('N462:sill',a,sill),('N462:wood',b,wood)):
        edges.append(dict(id=k,nodes=[j,node(branch[-1])],source=source,kind='계단',layer=0,
            shared_start=True,steps=len(branch)-3,estimated=True,keep_sections=True,rows=branch))

    # Masses stop short of both landings and of the B2414 return.
    outline=[[126.464,-56.28],[126.716,-56.518],[127.362,-56.503],[127.291,-55.895],
             [129.787,-54.864],[130.098,-55.5],[130.355,-55.497],[130.88,-55.416],
             [130.544,-54.419],[132.96,-53.549],[133.317,-54.379],[133.531,-54.159],
             [133.79,-53.132],[130.266,-43.858],*face,
             *[[round(r[3]+.085,6),r[4]] for r in west['rows'][109:129]]]
    houses.append(['N462-estimate',2.814,outline+[outline[0]],None])
