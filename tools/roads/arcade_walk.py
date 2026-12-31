"""Station-side shops. Route the OSM sidewalk across the two GSI openings."""
import numpy as np
from arcade_end import junction,reverse
from field import section
from shapely import LineString,Point


def connect(g):
    by={e['id']:e for e in g.edges}
    if 'join38' not in by:return
    source='field: GSI 2201 + N384/389/402 side streets, kerb radii estimated'
    def set_rows(e,rows):
        for k in ('rounded_corners','survey_sections','measured_sections'):
            e.pop(k,None)
        e.update(rows=rows,keep_sections=True,source=source,estimated=True)
    def node(p):
        return g.node(p[:2],p[2])[0]
    def guide(e,points,half=.55):
        pts=np.array(points)
        tangent=np.gradient(pts[:,:2],axis=0)
        normals=tangent[:,::-1]*[-1,1]*half/np.linalg.norm(tangent,axis=1)[:,None]
        set_rows(e,[section(p[:2]+n,p[:2]-n,p[2]) for p,n in zip(pts,normals)])
        e.update(nodes=[node(points[0]),node(points[-1])],on_paving='road50')
    for k in ('join38','join40','join41','join42','road51:1','road53:1'):
        g.edges.remove(by[k])
        g.omit.append([k,'N384·402 보도 횡단 위치에서 접속, 꺾여 겹치던 연결선 통합'])

    # One near-level road surface. Cuts match both existing curbs, and
    # the two side streets fall away only after passing the sidewalk.
    z=2.93
    a=[157.26,-.95,z]
    b=[166.29,8.22,z]
    for p in (a,b):
        k=tuple(p[:2])
        g.nodes[k]=[g.nodes[k][0],z]
    west,east,slab=by['road52:0'],by['road58:2'],by['road50']
    w=[r for r in west['rows'] if r[0]<=151.90]
    t=[r for r in east['rows'] if r[0]>=168.99]
    w[0][2]=t[-1][2]=z
    def stub(p,lip):
        n=np.subtract(lip[3:5],lip[5:7])
        v=.33*n/np.linalg.norm(n)
        return section(p[:2]+v,p[:2]-v,p[2])
    set_rows(west,[stub(a,w[0])]+w)
    set_rows(east,t+[stub(b,t[-1])])
    west['shared_start']=east['shared_end']=True
    guide(slab,[b,a],2.8)
    # Follow the oblique mouths at the two openings. N402 shows
    # a broad radius, N384 a short return around the awning post.
    wide=section((163.13,-7.45),(158.48,-12.43),z)
    thin=section((170.43,.46),(169.04,-.96),z)
    ring=[w[0][5:7],t[-1][5:7],t[-1][3:5],[170.65,2.13],[170.37,1.75],
          [170.31,1.46],[170.36,1.10],thin[3:5],thin[5:7],[168.78,-.44],
          [168.64,-.33],[168.43,-.41],[162.99,-6.16],[162.85,-6.45],
          [162.91,-6.85],wide[3:5],wide[5:7],[158.23,-12.07],[158.05,-11.94],
          [157.84,-11.96],w[0][3:5]]
    slab.update(paving=[[*p,z] for p in ring],paving_sides=[i for i in range(len(ring)) if i not in (1,7,15,20)])
    p=[159.96,-6.83,z]
    q=[168.79,2.21,z]
    guide(by['road53:0'],[a,p],1.65)
    guide(by['road51:2'],[q,b],.86)
    lane=by['road53:2']
    tail=[r for r in lane['rows'] if r[1]<-12.40]
    set_rows(lane,[stub(p,wide),wide,section((163.77,-9.28),(158.64,-13.00),2.81)]+tail)
    lane.update(shared_start=True,nodes=[node(p),lane['nodes'][1]])

    # Small T behind the awning.
    turn,alley,back=by['road51:0'],by['road59'],by['road61']
    east_arm=[r for r in alley['rows'] if r[0]>=172.33]
    south=[reverse(r) for r in reversed(back['rows']) if r[1]<=-4.19]
    first,second=east_arm[0],south[0]
    arm=junction(g,[170.6,-2.54,2.666],
        [[169.57,-2.46],[171.10,-.97],first[3:5],[172.86,-2.31],[172.35,-2.66],second[3:5],second[5:7]],
        source[7:],[0,2,5])
    arm(turn,0,[reverse(thin),reverse(stub(q,thin))],node(q))
    turn['shared_end']=True
    arm(alley,2,east_arm[1:],alley['nodes'][1])
    arm(back,5,south[1:],back['nodes'][0])
    # Both GSI banks continue past B2423 and B2444 without a recess.
    # Blend the 19 cm facade clearance across each corner rather than
    # clipping a single section at the closest vertex.
    from crossings import sightline
    def taper(x,corner,span):
        return max(0.,1-((x-corner)/span)**2)**2
    for row in alley['rows'][10:25]:
        row[4]=round(-.93+(row[3]-171.20)*12.98/33.41-.10*taper(row[3],179.3,2.4),3)
        row[6]=round(-2.89+(row[5]-171.83)*13.10/33.41+.06*taper(row[5],180.2,1.8),3)
    for row in alley['rows'][2:6]:
        row[6]=round(row[6]+.176*max(0.,1-(row[5]-172.86)/2)**2,3)
    sightline(alley['rows'])
    # Retain the covered and open sidewalk as separate walkable routes.
    # Follow the longitudinal grade of the surface the player walks on.
    for key,road,start,end in [('w533075207-0',w,None,p),('w533075210-1:0',t,q,None)]:
        e=by[key]
        r=e['rows']
        rows=np.array(road)
        path=[]
        for x,y,*_ in r:
            i=np.argmin(np.linalg.norm(rows[:,:2]-[x,y],axis=1))
            path.append([x,y,rows[i,2]])
        if start:path.insert(0,start)
        if end:path.append(end)
        last=path[0] if end else path[-1]
        g.nodes[tuple(last[:2])]=[e['nodes'][0 if end else 1],last[2]]
        guide(e,path)
        if start:
            for k,j in (("w533075210-1:1",0),("w562149168-1",-1)):
                by[k]["rows"][j][2]=last[2]
    guide(by['w533075210-0'],[p,[160.57,-6.20,z],q])

    # The park walk in N382, N391 and N400 stays inside the GSI edge.
    # At the bus loop the OSM centre drifts up to 1.1 m across that edge.
    # Offset only the walk, blending the deviation out along the straight.
    park=by['w465893695-0:1']
    bus=by['w558519991-0']
    # Snap the bus apron cut by 7 mm to a vector divisible into 75
    # integer millimetre sections, so its short outlet shares an exact edge.
    by['road52:1']['rows'][-1][3:5]=[119.515,-61.562]
    # N427/435. The park fence stops at the bus shelter apron.
    # The GSI return runs backwards relative to a road-normal cut.
    # Fill the triangular recess independently instead of folding a quad.
    lip=min(range(len(w)),key=lambda i:abs(w[i][0]-125.406))
    a,b=w[lip:lip+2]
    assert abs(a[5]-117.389)<.03 and abs(b[5]-115.531)<.03
    a[5:7]=[117.06,-25.30]
    west.update(paving=[[*a[5:7],a[2]],[115.93,-23.47,a[2]],[*b[5:7],b[2]]],
                paving_sides=[0,1],source=west['source']+' / N427 N435 GSI 2201 bus apron')
    # N451: after the last normal hit the old fallback turned south-west
    # in the middle of the entrance. Follow 2201 to its actual southern
    # endpoint. Beyond the survey box blend back to the bus loop seam.
    corner=np.array([123.58,-48.31])
    south=np.array([126.38,-56.38])
    i=min(range(len(w)),key=lambda j:np.linalg.norm(w[j][3:5]-corner))
    assert abs(w[i][0]-117)<1
    # The rounded pavement nose is visible, its setback is estimated.
    first=np.array(w[i-3][3:5])
    last=corner+.17*(south-corner)
    for r,u in zip(w[i-2:i+4],np.linspace(0,1,7)[1:]):
        r[3:5]=np.round((1-u)**2*first+2*u*(1-u)*corner+u*u*last,3).tolist()
        r[8]=1
    # Allocate the remaining cross-sections by distance on each bank leg.
    reach=np.linalg.norm(south-last)
    tail_length=np.linalg.norm(south-w[-1][3:5])
    cut=i+3+round((len(w)-i-4)*reach/(reach+tail_length))
    for r,pt in zip(w[i+4:cut+1],np.linspace(last,south,cut-i-2)[1:]):
        r[3:5]=pt.round(3).tolist()
    for r,pt in zip(w[cut+1:-1],np.linspace(south,w[-1][3:5],len(w)-cut)[1:-1]):
        r[3:5]=pt.round(3).tolist()
        r[8]=1
    west['source']+=' / N451 GSI 2201, rounded nose and southern continuation estimated'
    kerb=np.array(t+w+by['road52:1']['rows'][1:])
    line=LineString(kerb[:,5:7])
    ref=LineString(kerb[:,:2])
    chain=np.r_[0,np.cumsum(np.linalg.norm(np.diff(kerb[:,:2],axis=0),axis=1))]
    def trace(e):
        pts=[]
        for x,y,*_ in e['rows']:
            p=Point(x,y)
            border=np.array(line.interpolate(line.project(p)).coords[0])
            s=ref.project(p)
            inward=np.array(ref.interpolate(s).coords[0])-border
            inward/=np.linalg.norm(inward)
            gap=np.dot([x,y]-border,inward)
            xy=np.array([x,y])+max(0,1.08-gap)*inward
            pts.append([*xy,np.interp(s,chain,kerb[:,2])])
        return pts

    run=trace(park)
    # N339: the park walk continues across the zebra line without a
    # sideways hook. Ease the offset in over the first four metres.
    first_y=run[0][1]
    for pt in run:
        if pt[1]<38.7:break
        mix=max(0,(pt[1]-38.7)/(first_y-38.7))
        pt[0]-=.405*mix
        pt[1]+=.305*mix
    # N423: keep the fence corner but follow a tangent through its
    # inside offset. Projecting each sample separately pinched the path.
    start=next(i for i,p in enumerate(run) if p[0]<128.5)
    end=next(i for i,p in enumerate(run) if p[0]<125.6)
    p,q=np.array(run[start]),np.array(run[end])
    u=p-np.array(run[start-1])
    v=np.array(run[end+1])-q
    for i in range(start+1,end):
        f=(i-start)/(end-start)
        run[i]=((1-f)**2*((1+2*f)*p+f*(end-start)*u)+
                f**2*((3-2*f)*q-(1-f)*(end-start)*v)).tolist()
    run[0]=[187.43,42.72,3.059]
    g.nodes[tuple(run[0][:2])]=[park['nodes'][0],run[0][2]]
    guide(park,run)
    for k in ('w562149168-0','w562149168-1','join43','join44','w465893695-0:0'):
        e=by[k]
        pts=[]
        for x,y,*_ in e['rows']:
            grade=min(3.122,3.055+max(0,(x-192.478)*.67+(y-37.243)*.74)*.006)
            pts.append([x,y,grade])
        for j in (0,-1):
            n=e['nodes'][j]
            if n==park['nodes'][0]:pts[j][2]=3.059
            elif n==by['w465893695-0:0']['nodes'][0]:
                pts[j][2]=3.122
                g.nodes[tuple(pts[j][:2])]=[n,3.122]
                by['join37']['rows'][0][2]=3.122
            else:pts[j][2]=e['rows'][j][2]
        guide(e,pts,.43)
    # Exit the pavement through its end cross-section. Keep the curved
    # extension south of the apron as an independent surface.
    end=kerb[-1]
    u=np.subtract(end[3:5],end[5:7])
    u=u/75
    threshold=section(end[5:7]+6*u,end[5:7]+u,end[2])
    tail=[r for r in bus['rows'] if r[1]<-49]
    approach=[p for p in trace(bus) if p[1]>-43.7]
    # At the bus bay, switch from the GSI margin back to the OSM walk
    # on a tangent instead of a sudden lateral displacement.
    approach=[p for p in approach if p[0]>118.2]+[
        [118.13,-25.92,2.892],[117.46,-26.22,2.89],[116.76,-26.49,2.89],
        [116.1,-26.68,2.89],[115.54,-26.88,2.89],[115.08,-27.11,2.89],
        [114.61,-27.38,2.89]]+[p for p in approach if 102.54<p[0]<114.4]
    approach.extend([[102.08,-42.94,2.875],[101.48,-43.50,2.876],
                     [100.72,-44.06,2.878],[99.63,-44.78,2.88]])
    guide(bus,approach+[threshold[:3]],.42)
    bus["rows"][-1]=threshold
    exit_path=dict(id='park:exit',kind='골목',layer=0,steps=0,
                   nodes=[node(threshold),node(tail[-1])])
    set_rows(exit_path,[threshold,section((98.89,-47.15),(97.41,-46.79),2.94)]+tail)
    g.edges.append(exit_path)

    # N319 and N331. The park sidewalk used to run 11 cm below
    # the crossing approach because road57 and road58 both filled it.
    crossing=by['road57:0']
    approach=by['road57:1']
    arterial=by['road58:0']
    out=by['road60']
    deck=3.122
    joint=crossing['rows'][0][:3]
    pivot=crossing['rows'][-1][:2]+[deck]
    g.nodes[tuple(pivot[:2])]=[crossing['nodes'][1],deck]
    guide(crossing,[joint,pivot],1.5)
    guide(by['join37'],[by['join37']['rows'][0][:3],pivot],.42)
    rail=[r for r in approach['rows'] if r[1]>=53.035]
    main=[r for r in arterial['rows'] if r[0]<=195.689]
    out_rows=[r for r in out['rows'] if r[0]>=206.815]
    for r in rail:
        r[2]=round(deck+(r[2]-deck)*min(1,(r[1]-rail[0][1])/3.56),3)
    main[0][2]=out_rows[-1][2]=deck
    set_rows(approach,[stub(pivot,rail[0])]+rail)
    set_rows(arterial,[stub(joint,main[0])]+main)
    set_rows(out,out_rows+[stub(joint,out_rows[-1])])
    approach['shared_start']=arterial['shared_start']=out['shared_end']=True
    ring=[main[0][5:7],[190.24,46.60],[190.44,46.98],[190.60,48.42],
          [190.66,49.71],rail[0][3:5],rail[0][5:7],[201.44,57.19],
          out_rows[-1][5:7],out_rows[-1][3:5],[207.12,39.52],main[0][3:5]]
    crossing.update(paving=[[*pt,deck] for pt in ring],
                    paving_sides=[0,1,2,3,4,6,7,9,10],on_paving='road57:0')
    # Keep the long shop walk over the crossing flush with the south
    # edge of the avenue rather than starting a new mesh at the signal.
    lane=by['w533075210-1:1']
    pts=[]
    for x,y,*_ in lane['rows']:
        nearest=min(main+out_rows,key=lambda r:np.hypot(r[0]-x,r[1]-y))
        pts.append([x,y,nearest[2]])
    pts[0][2]=3.055
    last=pts[-1]
    g.nodes[tuple(last[:2])]=[lane['nodes'][1],last[2]]
    by['w533075209-0']['rows'][0][2]=last[2]
    guide(lane,pts,.45)
    for edge in (crossing,approach,arterial,out,by['join37'],lane):
        edge['source']='field: N319/321/331, GSI 2201 and OSM footway / grade estimated'
    for edge in (bus,park,exit_path):
        edge['source']='field: N382/391/400/451, GSI 2201 and OSM park walk / offsets estimated'


def market(g):
    """N282 to N297. One graded floor below the five walking axes."""
    by={e['id']:e for e in g.edges}
    if 'join39' not in by:return
    owner=by['road69:2']
    origin=[242.28,79.08,3.358]
    # GSI 2201, with heights from DEM1 and the main walk grid. Keep
    # the changes of grade between the railway and the tiled entrance.
    ring=[[226.632,52.572,3.233],[233.3,55.38,3.095],[249.84,62.34,3.10],
          [259.291,65.905,3.109],[255.41,73.33,3.109],
          [253.51,77.73,3.215],[261.46,84.31,3.531],[262.774,85.25,3.577],
          [253.925,97.31,3.577],[252.58,96.37,3.57],[240.34,87.66,3.40],
          [225.41,76.34,3.28],[218.06,71.35,3.24],[214.378,68.213,3.233]]
    owner.update(paving=ring,paving_center=origin,
                 paving_sides=[i for i in range(len(ring)) if i not in (3,7,13)])
    planes=[]
    for i,p in enumerate(ring):
        q=ring[(i+1)%len(ring)]
        tri=np.array([origin,p,q])
        basis=np.c_[tri[:,:2],np.ones(3)]
        assert np.linalg.det(basis)>0
        planes.append((np.linalg.inv(basis),tri[:,2]))
    def floor(xy):
        for inv,z in planes:
            weights=np.r_[xy,1.]@inv
            if min(weights)>=-1e-6:return round(float(weights@z),3)
        return None
    def guide(e,points,half):
        tangent=np.gradient(np.array(points),axis=0)
        offsets=tangent[:,::-1]*[-1,1]*half/np.linalg.norm(tangent,axis=1)[:,None]
        rows=[]
        for p,v in zip(points,offsets,strict=True):
            h=floor(p)
            assert h is not None,(e['id'],p)
            rows.append(section(p+v,p-v,h))
        for i in (0,-1):
            g.nodes[tuple(rows[i][:2])][1]=rows[i][2]
        e.update(rows=rows,keep_sections=True,estimated=True,on_paving=owner['id'],
                 source='field: N282/295/297 GSI 2201 + OSM walk / DEM1 grade estimated')

    # Keep the original OSM routes across the apron. The short
    # perpendicular snaps had added a second collision mesh.
    west=by['w533075209-0']
    north=by['w1463673882-3']
    a,b=by['road69:1']['rows'][0][:2],owner['rows'][0][:2]
    for path,key in [(west,'join39'),(north,'join68')]:
        join=by[key]
        path['nodes'][1]=join['nodes'][1]
        g.edges.remove(join)
        g.omit.append([key,'N295 같은 포장 위 보행선에 통합'])
    guide(west,[r[:2] for r in west['rows'] if r[0]<249.6]+[[250.17,66.47],[250.99,67.12],b],.53)
    guide(north,[[260.376,85.804],[255.5,82.04],[253.08,80.18],[252.49,79.62],
                 [252.32,79.23],[252.35,78.82],[253.11,76.06],[254.22,72.03],a],.47)
    guide(by['road69:1'],[a,[254.18,68.73],[253.31,68.39],[252.53,68.17],b],1.25)
    guide(owner,[b,[250.76,69.12],[248.65,71.61],[245.66,75.14],origin[:2]],1.42)
    for r in by['w533075210-1:1']['rows']:
        h=floor(r[:2])
        if h is not None:r[2]=h
    shop=by['road69:0']
    shop['rows'][-1][2]=by['road69:1']['rows'][0][2]


def market_edges(edges):
    """Clip after bending to preserve the rest of the arterial."""
    by={e['id']:e for e in edges}
    if 'road69:2' not in by or 'paving_center' not in by['road69:2']:return
    ring=by['road69:2']['paving']
    for key,i,x in [('road60',0,219.715),('road71',8,258.545)]:
        e=by[key]
        rows=e['rows']
        j=min(range(len(rows)),key=lambda j:abs(rows[j][0]-x))
        assert rows[j][3:7]==ring[i][:2]+ring[i-1][:2]
        v=np.subtract(ring[i][:2],ring[i-1][:2])
        v=.65*v/np.linalg.norm(v)
        p=np.array(rows[0][:2])
        e.update(shared_start=True,rows=[section(p+v,p-v,rows[0][2])]+rows[j:],
                 source='field: N282 GSI 2201 graded market approach / DEM1 estimated')
        if e.get('rounded_corners'):
            e['survey_sections']=len(e['rows'])-1
            e['measured_sections']=sum(1-r[8] for r in e['rows'][1:])
    # Follow the facade rather than turning into each recess.
    e=by['road69:0']
    a=by['road70']['rows'][-1].copy()
    rows=[a]
    for left,right,z in [
        ((263.35,67.76),(260.77,75.87),3.205),
        ((262.49,67.36),(259.94,75.35),3.179),
        ((261.54,66.93),(259.12,74.99),3.155),
        ((260.46,66.43),(257.76,74.41),3.13),
        (ring[3][:2],ring[4][:2],3.109)]:
        rows.append(section(left,right,z))
    rows.append(e['rows'][-1])
    for k in ('rounded_corners','survey_sections','measured_sections'):e.pop(k,None)
    e.update(rows=rows,shared_end=True,estimated=True,
             source='field: N297 shop frontage + GSI 2201 / recess width estimated')
