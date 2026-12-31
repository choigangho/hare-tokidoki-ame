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
    # N290 front and N301 side. Distance from the lowest nose,
    # cumulative rise to its top and usable width, ascending. The
    # last nose and the upper twelve steps disappear in glare.
    profile=[
        (0.0000,0.1542,2.5032),
        (0.2743,0.3091,2.5076),
        (0.5414,0.4624,2.5119),
        (0.8036,0.6153,2.5173),
        (1.0648,0.7682,2.5220),
        (1.3291,0.9221,2.5250),
        (1.5955,1.0760,2.5262),
        (1.8700,1.2326,2.5207),
        (2.1470,1.3909,2.5142),
        (2.4221,1.5538,2.5092),
        (2.6989,1.7193,2.5035),
        (2.9772,1.8761,2.4986),
        (3.2570,2.0292,2.4957),
        (3.5396,2.1803,2.4968),  # short landing above 14
        (4.5416,2.3376,2.4973),
        (4.8266,2.4957,2.4957),
        (5.1098,2.6544,2.4957),
        (5.3914,2.8140,2.4951),
        (5.6720,2.9729,2.4951),
        (5.9523,3.1318,2.4948),
        (6.2327,3.2911,2.4933),
        (6.5125,3.4502,2.4928),
        (6.7932,3.6092,2.4901),
        (7.0748,3.7670,2.4878),
        (7.3569,3.9242,2.4858),
        (7.6404,4.0796,2.4868),
        (7.9241,4.2343,2.4891),
        (8.2098,4.3879,2.4902),
    ]
    upper=9.-40*run-1.2
    rest=low+profile[-1][1]
    rise=(top-rest)/12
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
    flight.append(strip(upper+12*run,-1.50,1.80,rest))
    flight.append(strip(9.-run-profile[-1][0]-.2,-1.50,1.,rest))
    for i in reversed(range(len(profile))):
        station,_,width=profile[i]
        # The descending strip stores the bottom of each vertical face.
        z=low+(profile[i-1][1] if i else 0.)
        flight.append(strip(9.-run-station,-.25-width/2,-.25+width/2,z,1))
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
    stair['source']+=' / N290 + N301 landing after 14, 15–27 single-view, 28–40 estimated'
    link['nodes'][0]=stair['nodes'][1]
    link.update(rows=[flight[-1].copy(),link['rows'][-1]],on_paving='road70',
                keep_sections=True,estimated=True,source='field: N290 foot / apron estimated')


def sea_lane(edge):
    """N301 to the sea. Keep the walkable aprons outside the two drains."""
    from scipy.interpolate import PchipInterpolator

    # Chainage from the road86 node, then west bank, two paving seams
    # and east bank in a single transverse frame. Do not follow N310's
    # panorama stitch or infer the kerb from the footprint of a shop.
    cuts=np.array([
        [ 8.0,-1.54,-1.09, .25, .74],
        [ 9.4,-1.56,-1.33, .11, .58],
        [11.3,-1.58,-1.43, .03, .41],
        [13.8,-1.60,-1.46,-.06, .27],
        [15.1,-1.61,-1.46,-.12, .16],
        [17.6,-1.53,-1.29,-.03, .22],
        [19.6,-1.42,-1.13, .04, .30],
        [21.3,-1.45,-1.13, .05, .31],
        [25.9,-1.46,-1.10, .03, .32],
        [28.9,-1.45,-1.12, .13, .39],
        [31.2,-1.39,-1.10, .16, .42],
        [34.5,-1.30,-1.01, .36, .59],
        [37.8,-1.40,-1.05, .41, .67],
        [40.7,-1.35,-1.00, .49, .79],
        [44.1,-1.22,-.92, .52, .85],
        [46.7,-1.23,-.94, .38, .63],
        [49.4,-1.25,-1.01, .27, .55],
        [52.5,-1.36,-1.15, .09, .36],
        [54.8,-1.47,-1.19, .01, .28],
        [56.6,-1.55,-1.20, .04, .38]])
    fit=PchipInterpolator(cuts[:,0],cuts[:,1:])
    rows=edge['rows']
    along=np.array([-.245,.97])
    along/=np.linalg.norm(along)
    cross=along[::-1]*[1,-1]
    strips=[None]
    for i,row in enumerate(rows[1:-1],1):
        a,b=np.asarray(row[3:7]).reshape(2,2)
        t=(np.array(row[:2])-rows[0][:2])@along
        m=fit(np.clip(t,cuts[0,0],cuts[-1,0]))
        frac=(m-(a-rows[0][:2])@cross)/((b-a)@cross)
        assert 0<min(frac) and max(frac)<1 and np.all(np.diff(frac)>.04)
        strips.append(np.round(frac,5).tolist())
        if 1<i<len(rows)-2:
            row[:2]=np.round(a+(b-a)*frac[1:3].mean(),3).tolist()
    edge['bank_cuts']=strips+[None]
    edge['source']+=' / N301–372 paving and gutter edges, grade and occlusions estimated'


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
    sea_lane(alley)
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
    crossing(by,g.edges[-1])


def crossing(by,lane):
    """Four views of the crossing and three more along the shop fronts."""
    from scipy.interpolate import PchipInterpolator
    from shapely.geometry import Polygon
    market,west,east=[by[k] for k in ('road70','road69:0','road72')]
    o=np.asarray(by['bridge-s']['rows'][-1][:2])
    axis=np.array([[1.,.4],[-.4,1.]])/np.hypot(1,.4)
    def local(xy):
        return (np.array(xy)-o)@axis.T
    def point(a,b,h):
        return [*np.round(o+np.array([a,b])@axis,4),h]
    def interpolate(samples):
        x,*y=np.array(samples).T
        return PchipInterpolator(x,np.array(y).T)
    # East from the stair foot. Columns are south front, north front,
    # then the two independent drainage lines. Masked intervals between
    # visible feet and clearance at B2501 are estimates.
    east_fit=interpolate([
        (3.38,-8.47,-1.68,-7.35,-2.665),(4.82,-8.52,-1.63,-7.39,-2.64),
        (6.12,-8.68,-1.49,-7.41,-2.53),(6.96,-8.82,-1.35,-7.44,-2.46),
        (7.42,-8.93,-.94,-7.47,-2.36),(8.41,-8.96,-.92,-7.49,-2.24),
        (9.46,-8.92,-.88,-7.48,-2.19),(10.67,-8.85,-.77,-7.43,-2.20),
        (11.84,-8.81,-.70,-7.43,-2.22),(13.65,-8.73,-.85,-7.49,-2.20),
        (16.37,-8.73,-.83,-7.79,-2.14),(17.76,-8.72,-.81,-7.86,-2.10),
        (19.32,-8.69,-.79,-7.92,-2.06),(21.32,-8.64,-.76,-7.83,-2.03),
        (22.72,-8.63,-.71,-7.86,-2.05),(24.59,-8.74,-.56,-7.90,-2.15)])
    # Correct for the trimming of the mouth and the opposite shared
    # intersection when the two stretches are joined.
    cuts=east['bank_cuts'][:len(east['rows'])]
    cuts[-1]=None
    for i,row in enumerate(east['rows'][1:-1],1):
        x=local(row[:2])[0]
        if x>24.61:continue
        s,n,w,h=east_fit(np.clip(x,3.38,24.59))
        if x>24.5:
            s,n=-8.74,-.60
        east['rows'][i]=section(point(x,s,0)[:2],point(x,n,0)[:2],row[2])
        cuts[i]=[round((v-s)/(n-s),6) for v in (w,h)]
    # N277 h000 and h315 show a narrow apron in front of the shutter.
    # Merge it into the bank outside the shop, without a second surface.
    apron=interpolate([(6.96,-1.46),(8.23,-1.36),(10.79,-1.34),(12.51,-1.17)])
    for row,f in zip(east['rows'],cuts):
        if f is None:continue
        (x,s),(_,n)=local(np.array(row[3:7]).reshape(2,2))
        f.append(round((apron(x).item()-s)/(n-s),6) if 6.95<x<12.53 else 1.)
        assert f[1]<f[2]<=1
    east.update(bank_cuts=cuts,bank_shades=[.54,.64,.54,.47])
    west['bank_cuts']=[None]*len(west['rows'])
    west['bank_shades']=[.54,.64,.54]
    for i,(n,h,s) in enumerate([(-1.64,-2.47,-7.27),(-1.55,-2.40,-7.31),
                               (-1.39,-2.50,-7.36),(-1.14,-2.57,-7.44)],1):
        row=west['rows'][i]
        x=local(row[5:7])[0]
        west['rows'][i]=section(row[3:5],point(x,n,0)[:2],row[2])
        a=local(row[3:5])[1]
        west['bank_cuts'][i]=[round((v-a)/(n-a),6) for v in (s,h)]
    def mouth(edge,i):
        r=edge['rows'][i]
        a,b=np.array(r[3:7]).reshape(2,2)
        return [[*(a+(b-a)*v),r[2]] for v in [0,*edge['bank_cuts'][i][:2],1]]
    sw,ws,wh,nw=mouth(west,1)
    se,es,eh,ne=mouth(east,-2)
    rim=market['paving']
    # Keep the two surveyed sea-lane jambs and the existing stair foot.
    # The walkway west of the steps comes out at an angle.
    a,b=rim[4:6]
    side=point(-3.56,-1.43,rim[6][2])
    lane['rows'][-2]=section(b[:2],side[:2],lane['rows'][-2][2])
    side[:2]=lane['rows'][-2][5:7]
    north=[ne,point(2.74,-1.70,3.332),point(1.88,-1.61,3.349),
           a,b,side,point(-5.15,-1.5,3.24),point(-6.46,-1.54,3.217),nw]
    south=[sw,rim[1],point(-3.77,-8.51,3.238),point(-1.74,-8.52,3.282),
           point(-1.4,-8.3,3.29),point(-.52,-8.35,3.295),
           point(.42,-8.46,3.302),point(1.6,-8.52,3.311),se]
    market.update(paving=south+north,paving_sides=[1,2,3,4,5,6,7,9,10,11,14,15,16])
    # West and east ends of each separate tiled band. The short bars
    # beside the steps are offset from those beside the shop doors.
    pairs=[(-1.35,-1.43,1.31,-1.45),(-1.38,-1.81,1.39,-1.84),
           (-1.39,-2.23,1.43,-2.24),(-1.38,-2.58,1.51,-2.62),
           (-1.72,-2.67,1.58,-2.68),(-1.75,-3.0,1.58,-2.93),
           (-1.61,-3.35,1.59,-3.30),(-1.55,-3.74,1.60,-3.71),
           (-1.55,-4.11,1.61,-4.10),(-1.57,-4.47,1.61,-4.49),
           (-1.58,-4.87,1.61,-4.89),(-1.63,-5.25,1.63,-5.28),
           (-1.64,-5.63,1.65,-5.67),(-1.80,-6.03,1.66,-6.06),
           (-1.79,-6.40,1.67,-6.45),(-1.56,-6.71,1.80,-6.77),
           (-1.57,-7.05,1.80,-7.19),(-1.6,-7.31,1.80,-7.32),
           (-1.58,-7.47,1.76,-7.48),(-1.61,-7.90,1.80,-7.95)]
    def floor(x,y):
        return point(x,y,round(3.315+.006*x+.009*(y+4.5),4))
    left=[floor(x,y) for x,y,_,_ in pairs]
    right=[floor(x,y) for _,_,x,y in pairs]
    panels=[]
    for i in range(len(pairs)-1):
        shade=.79 if i in (0,2,5,7,9,11,13,15,18) else (.64 if 4<=i<17 else .54)
        panels.append([shade,[left[i],right[i],right[i+1],left[i+1]]])
    def patch(gray,r):
        # A Delaunay diagonal can skip the shallow recess on the south
        # bank. Clip ears in boundary order, keeping each measured vertex.
        while len(r)>3:
            poly=Polygon([p[:2] for p in r])
            assert poly.is_valid
            ears=[]
            for i in range(len(r)):
                face=[r[i-1],r[i],r[(i+1)%len(r)]]
                tri=Polygon([p[:2] for p in face])
                if tri.area>1e-8 and poly.covers(tri):
                    ears.append((tri.area/tri.length**2,i,face))
            _,i,face=max(ears)
            panels.append([gray,face])
            del r[i]
        panels.append([gray,r])
    # Keep the two nearly collinear ends of the short tiles on
    # separate faces from the stair foot.
    panels.append([.54,[a,b,left[0],right[0]]])
    panels.append([.54,[b,side,left[0]]])
    patch(.54,[*north[5:],wh,*left[4::-1]])
    patch(.54,[*north[:4],*right[:5],eh])
    patch(.64,[wh,*left[4:18],ws])
    patch(.64,[eh,*right[4:18],es])
    patch(.54,[*south,es,*right[17:],*left[:16:-1],ws])
    market['paving_panels']=panels
    for edge in (market,east,west,lane):
        edge['source']+=' / N280 N290 N297 N301 N277 N269 crossing and drain tie to N265, grade and setbacks estimated'
