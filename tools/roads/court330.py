"""N330. A public through line crosses the open parking surface."""
import numpy as np

O=np.array([352.24,45.59])
A=np.array([27.76,11.847])
A/=np.linalg.norm(A)
T=np.array([A,[-A[1],A[0]]])


def local(x):
    return (np.asarray(x)[...,:2]-O)@T.T


def geo(x,y):
    return (np.array([x,y])@T+O).round(6).tolist()


# Distances along and inland from the coast road. Kerbs and inner
# blue-white stripes were followed separately in both directions.
SECTIONS=np.array([
    (-5.51,4.49241,2.74,-3.48,-4.921),(-4.53,4.191,2.703,-3.49,-4.949),
    (-3.36,4.087,2.617,-3.51,-4.973),(-2.26,4.02,2.578,-3.539,-5.139),
    (-1.68,4.01,2.546,-3.551,-5.172),(-1.05,3.991,2.523,-3.562,-4.97),
    (.25,3.946,2.486,-3.584,-4.964),(1.438,3.924,2.45,-3.602,-5.012),
    (2.812,3.902,2.432,-3.63,-5.101),(3.789,3.861,2.404,-3.641,-5.136),
    (4.612,3.824,2.392,-3.651,-5.187),(5.77,3.811,2.368,-3.68,-5.327),
    (6.52,3.776,2.351,-3.693,-5.222),(7.41,3.762,2.337,-3.7,-5.134),
    (8.71,3.778,2.306,-3.731,-5.119),(10.43,3.804,2.299,-3.749,-5.117),
    (12.42,3.789,2.27,-3.77,-5.059)])
SHADES=[.64,.491,.715,.416,.715,.491,.64]


def bands(u):
    n,a,b,s=[np.interp(u,SECTIONS[:,0],x) for x in SECTIONS.T[1:]]
    return np.array([n,a+.125,a,b,b-.122,s])


def western(road):
    # N343 westbound. End both lane stripes at the junction with the
    # older porch survey. Keep all four surveyed sidewalk contours.
    panels=[]
    for j,row in enumerate(road['rows'][1:],1):
        left,right=local(np.reshape(row[3:7],(2,2)))
        u=local(row)[0]
        guide=np.array([np.interp(u,[-20,-13.45,-8.8,-6.2,-5.5],levels) for levels in
                       [[-4.691,-4.74,-4.793,-4.921,-4.921],
                        [-3.614,-3.616,-3.559,-3.536,-3.48],
                        [2.948,2.852,2.783,2.754,2.74]]])
        south,b,a=guide
        inner=(np.array([south,b-.122,b,a,a+.125])-left[1])/(right[1]-left[1])
        panels.append([inner.round(8).tolist()+road['bank_cuts'][j],[row[2]]*9])
    road['park_sections']=dict(start=1,rows=panels,shades=SHADES[:6]+road['bank_shades'][1:])
    road['source']+=' / N330 + N343 approach to parking, far stripe ends estimated.'


def crossing(e,road):
    g=e['junction']
    sections=[[g[1],g[2],g[3],g[4]]]
    for j,r in enumerate(road['rows'][1:14],1):
        a,b=local(np.reshape(r[3:7],(2,2)))
        u=local(r)[0]
        parts=(bands(u)-a[1])/(b[1]-a[1])
        road['bank_cuts'][j]=parts.round(8).tolist()
    left,right=np.array(g[:2][::-1]),np.array(g[4:6])
    start=local(left)
    fs=(bands(-5.51)-start[0,1])/(start[1,1]-start[0,1])
    for k,(f,t) in enumerate(zip(fs,road['bank_cuts'][1])):
        sections.append([((1-f)*left[0]+f*left[1]).tolist()]+
                        [geo(u,bands(u)[k]) for u in SECTIONS[1:10,0]]+
                        [((1-t)*right[0]+t*right[1]).tolist()])
    sections.append([g[0],g[5]])
    parts=[a+b[::-1] for a,b in zip(sections,sections[1:])]
    e.update(junction_parts=parts,junction_grays=SHADES)


# The green bollard, black drain across the drive, striped stalls,
# and wall under the shutter do not coincide with the 2221 vectors.
# Retain the surveyed path inside the continuously walkable yard.
LEFT=[(7.196,-5.305),(8.4,-5.689),(11.37,-5.743),(14.3,-5.634),
      (17.26,-5.029),(19.94,-4.821),(23.1,-4.652),(25.93,-4.564)]
RIGHT=[(7.13,1.566),(7.613,1.723),(10.078,1.879),(12.805,2.036),
       (15.9,2.206),(17.94,2.322),(19.848,2.379),(21.16,2.426),
       (23.89,2.515),(25.93,2.558)]


def side(stations,v):
    return np.interp(v,*np.array(stations).T)



def porch(road,houses):
    # Three angles of the tiled threshold (N340, N322 and N316).
    # Keep both courses out of the through sidewalk. The second one
    # ends short of the column, leaving a wing on the lower tread.
    def at(u,v,z):
        return geo(u,v)+[z]
    fronts=[[at(9.545,-8.128,2.341),at(11.626,-8.095,2.341)],
            [at(9.556,-8.598,2.470),at(11.058,-8.468,2.470)],
            [at(9.594,-9.45,2.470),at(11.072,-9.361,2.470)]]
    edge=[r[5:7]+[r[2]] for r in road['rows'][2:13]]
    a,b=fronts[0]
    c,d=fronts[1]
    p,q=fronts[2]
    z=2.192
    low=a[:2]+[z]
    high=b[:2]+[z]
    wing=at(11.642,-8.419,a[2])
    cap=c[:2]+[a[2]]
    tip=d[:2]+[a[2]]
    # Split the fan at the actual road vertices so a changing road
    # grade cannot leave a tiny gap in the collision mesh.
    open_lip=at(6.59,-8.161,z)
    inner=at(6.612,-11.626,2.219)
    stop=at(9.594,-11.543,2.219)
    panels=[[.57,[edge[i],edge[i+1],low]] for i in range(len(edge)-1)]
    panels.append([.57,[edge[0],low,open_lip]])
    panels.append([.57,[low,edge[-1],high]])
    panels.extend([[.36,[low,high,b,a]],[.71,[a,b,wing,tip]],
                   [.71,[a,tip,cap]],[.365,[cap,tip,d,c]],[.66,[c,d,q,p]]])
    # The garage goes back beside both risers. End at the last
    # discernible change of paving, not a new route through the block.
    foot_c=c[:2]+[z]
    foot_p=p[:2]+[z]
    panels.extend([[.465,[open_lip,low,foot_c]],[.465,[open_lip,foot_c,foot_p]],
                   [.465,[open_lip,foot_p,stop,inner]],[.356,[low,a,cap,foot_c]],
                   [.356,[foot_c,c,p,foot_p]]])
    # Stop the entrance side faces at the heel of each riser.
    for left,right in ((open_lip,edge[0]),(edge[-1],high),(b,wing),(wing,tip),
                       (d,q),(q,p),(foot_p,stop),(stop,inner),(inner,open_lip)):
        panels.append([.38,[left,right,right[:2]+[1.81],left[:2]+[1.81]]])
    road.update(apron=edge+[high,wing,tip,q,foot_p,stop,inner,open_lip],
                apron_panels=panels,cut_apron=True,
                door_steps=dict(grade=z,fronts=fronts,observed=['partial','partial']))
    road['source']+=' / N340 N322 N316 tiled entrance, two lips, inferred inner floor.'
    for k,_,poly,_ in houses:
        if k=='B2662':
            poly[3:4]=[geo(6.435,-8.107),geo(6.458,-11.812),geo(9.709,-11.713),
                       geo(9.723,-9.576),geo(11.052,-9.62)]
        if k=='B2663':
            poly[2:3]=[geo(11.217,-9.56),geo(11.285,-8.544),
                       geo(11.863,-8.531),geo(11.935,-8.029)]


def fit(by,houses):
    if 'road81:coast' not in by:return
    e=by['road81:coast']
    g=e['junction']
    # The mapped right-of-way is not the full width of the parking
    # area. Keep the old narrow sections separately for comparison.
    r=e['rows']
    e['through_2221']=[a[3:7] for a in r[1:39]]
    for j in range(1,39):
        row=r[j]
        u,v=local(row)
        w,h=(7.196,7.13) if j==1 else (v,v)
        left=geo(side(LEFT,w),w)
        right=geo(side(RIGHT,h),h)
        row[3:7]=left+right
        row[:2]=geo(u,w+(h-w)*(u-side(LEFT,w))/(side(RIGHT,h)-side(LEFT,w)))
    # N330 h000 shows a transverse planter line and an opening to
    # its right. End the wide court before the corner of B2551.
    r.insert(39,geo(1.612,26.109)+[2.402]+geo(.814,26.109)+geo(2.413,26.109)+[0,1])
    for j,w,t in [(40,1.072,2.265),(41,1.117,2.22)]:
        u,v=local(r[j])
        r[j][3:7]=geo(w,v)+geo(t,v)
    g[2:4]=[r[1][3:5],r[1][5:7]]
    e.update(flush_end=True,source='field: N330 N322 N340 parking apron and kerbs, GSI 2221 through axis. Rear corners and grade estimated from DEM and wall.')
    coast=by['road93']
    coast.update(bank_cuts=[None]*len(coast['rows']),bank_shades=SHADES)
    coast['source']+=' / N330 N322 N340 inner stripes and kerbs at west end.'
    # Follow the south storefronts up to the garage, keeping the
    # contours of the N327 north pavement at their original positions.
    west=by['road87:1']
    for j,v in enumerate([-8.135,-8.174,-8.192,-8.211,-8.222,-8.236,-8.229,-8.203,-8.1,-7.833],1):
        row=west['rows'][j]
        a,b=local(np.reshape(row[3:7],(2,2)))
        scale=(b[1]-a[1])/(b[1]-v)
        row[3:5]=geo(b[0]+(a[0]-b[0])/scale,v)
        west['bank_cuts'][j]=(1.0-(1.0-np.array(west['bank_cuts'][j]))*scale).round(9).tolist()
    coast['rows'][1][5:7]=geo(4.676,-7.956)
    coast['rows'][2][5:7]=geo(6.786,-8.031)
    g[0]=west['rows'][1][3:5]
    g[5]=coast['rows'][1][5:7]
    crossing(e,coast)
    western(by['road87:1'])
    porch(coast,houses)
    # Distinguish the concrete verge along the shutter wall from the
    # darker paved stall floor. The drainage band stops at the recess.
    cuts=[None]
    for j,row in enumerate(r[1:],1):
        w=np.linalg.norm(np.subtract(row[3:5],row[5:7]))
        edge=np.interp(local(row)[1],[7.13,10.2,13.1,18.6,21.1,25.9],
                       [.815,.767,.68,.49,.275,.12])
        cuts.append([round(1-edge/w,8)] if j<=38 else None)
    e.update(bank_cuts=cuts,bank_shades=[.442,.556])
    for k,z,p,t in houses:
        if k=='B2584':
            p[0]=p[-1]=geo(-5.972,7.478)
            p[3:4]=[geo(-4.986,27.037),geo(-4.721,25.831),geo(-6.02,12.432)]
        if k=='B2586':
            p[2:5]=[geo(6.193,7.38),geo(1.906,7.542),geo(2.546,19.976)]
        if k=='B2556':
            p[1:3]=[geo(2.584,20.592),geo(2.962,30.429)]
