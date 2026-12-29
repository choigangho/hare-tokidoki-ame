"""N288. Shared foot of the garden flight and the red house steps."""
import numpy as np
from arcade_end import junction
from east_passage import cap
from east_switchback import relocate
from field import section as s
from west_turn import set_rows


def garden():
    # GardenSteps.FOOT, UPHILL, RIGHT in east/north coordinates.
    def point(u,v):
        return [92.626-.991445*u+.130526*v,72.718+.130526*u+.991445*v]
    # N288 h315 p-25 and p0 agree on 13 near-regular treads. A
    # 1.60 m eye gives about 1.18 m clear width between the curbs.
    rows=[s(point(.222*i,-.59),point(.222*i,.59),29.6+.125*i,1)
          for i in range(1,14)]
    # The outside meets the end wall squarely. Keep the inside margin
    # moving past the rail foot rather than cutting back into the steps.
    rows.extend([s(point(3.82,-.59),point(3.01,.59),31.225),
                 s(point(3.82,.65),point(3.04,.65),31.225)])
    for j,start in enumerate([.65,5.63]):
        if j:
            rows.append(s(point(3.82,start),point(3.04,start),33.815))
        for i in range(1,15):
            v=start+.29*i
            rows.append(s(point(3.82,v),point(3.04,v),
                          31.225+(14*j+i)*5.179/28,1))
    rows.append(s(point(3.82,11.14),point(3.04,11.14),36.404))
    return rows


def red_outline(poly):
    # Main RedHome.front_frame / doorway, in east,north. Only replace
    # the two faces visible from N288. Keep the mapped rear of B2284.
    corner=np.array([95.65,72.90])
    along=np.array([-.391,.920])
    along/=np.linalg.norm(along)
    face=corner+1.96*along
    jamb=face+.55*np.array([along[1],-along[0]])
    # At h090 the corner projects just right of the frame centre.
    # Keep the doorway fixed and bring only the toe toward the lane.
    return [poly[0],[97.927,73.480],[95.65,72.62],face.round(3).tolist(),
            jamb.round(3).tolist(),(jamb+1.68*along).round(3).tolist(),*poly[2:]]


def doorstep():
    # N288 h090 down and h045: the low side wall stops below the last
    # few treads. Only the left bank fans out towards the bicycle.
    rows=[]
    # Fit both p-25 views at the same eye as the garden flight.
    # The last few exposed ends run to the wall by the bicycle.
    for i,(x,y,z) in enumerate([
        (93.91,72.19,29.71),(93.89,72.39,29.82),(93.87,72.58,29.94),
        (93.85,72.78,30.05),(93.83,72.98,30.16),(93.81,73.18,30.28),
        (93.79,73.37,30.39),(93.77,73.57,30.50),(93.75,73.77,30.62),
        (93.54,73.94,30.73),(93.48,74.14,30.84),(93.45,74.34,30.96)]):
        rows.append(s([x,y],[94.79-.022*i,72.30+.198*i],z,1))
    # The wall bends toward the bicycle. The recessed door faces the
    # landing from its east side rather than straight down the steps.
    rows.extend([s([93.33,74.81],[94.79,74.79],30.96),
                 s([93.60,75.40],[95.24,75.02],30.96),
                 s([93.86,75.97],[94.93,75.81],30.96),
                 s([94.10,76.48],[94.69,76.36],30.96)])
    # The bicycle recess widens the landing, not the path to the door.
    from east_elbows import follow_bend
    follow_bend(rows[-6:])
    follow_bend(rows[5:13])
    return rows


def pole_return(rows):
    """N289 pole to the N271 stair. Keep the two sides of the lane distinct."""
    from scipy.interpolate import CubicSpline, PchipInterpolator

    # The concrete toe cuts in on the wall side. The opposite strip
    # narrows past the steel stair and widens towards the flower bed.
    control=np.array([(17,0,0),(20,.13,.04),(23,.27,.02),(26,.27,.05),
                      (30,.25,.17),(34,.26,.26),(38,.27,.28),(41,.18,.23),(43,0,0)])
    idx=control[:,0].astype(int)
    cuts=np.asarray(rows)
    assert len(rows)==45 and np.allclose(cuts[43,3:5],[114.09,81.14])
    mid=(cuts[:,3:5]+cuts[:,5:7])/2
    dist=np.r_[0,np.cumsum(np.linalg.norm(np.diff(mid,axis=0),axis=1))]
    left,right=cuts[idx,3:5],cuts[idx,5:7]
    across=(right-left)/np.linalg.norm(right-left,axis=1)[:,None]
    tangent=(cuts[17,3:7]-cuts[16,3:7])/(dist[17]-dist[16])
    margins=np.c_[left+across*control[:,1:2],right-across*control[:,2:3]]
    banks=CubicSpline(dist[idx],margins,bc_type=((1,tangent),'natural'))
    # BayLane wall foot and both shared levels constrain the descent.
    # Space the drop by distance, including the closely sampled bend.
    grade=PchipInterpolator(dist[[17,23,29,37,43]],
                            [cuts[17,2],30.06,29.99,29.76,cuts[43,2]])
    for i in range(18,43):
        a,b=banks(dist[i]).reshape(2,2)
        rows[i]=s(a,b,grade(dist[i]))


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'road33' not in by or 'R33w' not in by:return
    west,east=by['road33'],by['R33w']
    def node(xyz):
        n=g.node(xyz[:2],xyz[2])[0]
        assert n==len(nodes)
        nodes.append(xyz)
        return n
    joint=node([93.67,71.55,29.60])
    seam=east['nodes'][0]
    relocate(g,nodes,seam,[100.00,72.595,29.34])
    ring=[[92.549,72.133],[92.703,73.303],[93.93,72.06],[94.82,72.16],
          [95.40,72.38],[95.65,71.22],[94.48,70.91],[92.60,70.77],[92.43,71.89]]
    src='N288 h315 p-25/p0, GardenSteps + GSI 2201 / upper stairs estimated'
    arms=junction(g,nodes[joint],ring,src,[0,2,4,7])
    for name,side,tail,ref in [('garden:hill',0,garden(),src),
                               ('garden:door',2,doorstep(),'N288 h090/h045 / RedHome doorway / estimated porch steps and landing')]:
        edge=dict(id=name,kind='계단',layer=0)
        arms(edge,side,tail,node(tail[-1][:3]))
        set_rows(edge,edge['rows'],ref)
        g.edges.append(edge)
    # Filter the false DEM hollow beside the wall. Keep the fork level.
    approach=[r for r in west['rows'] if r[0]<92.0]
    for r in approach:
        if r[0]>84:
            # The N300 to N294 return continues downhill. The old
            # wall profile gave N294 just 48 cm of eye clearance.
            r[2]=round(np.interp(r[0],[84,85.21,87.6,89.66,91.5,92.515],
                                  [30.249,30.21,30.05,29.85,29.69,29.60]),3)
    # The bed projects into the pavement before the turn. The fence
    # opposite it approaches the cone on N288 h270.
    for r in approach:
        if r[0]>88:
            t=np.interp(r[0],[88,90.5,91.74],[0,1,.86])
            r[4]=round(r[4]+.26*t,3)
            r[6]=round(r[6]+.58*t,3)
        # Continue between both wall lines before the turn, without
        # crossing the offset between the legacy guide and the new one.
        if r[0]>85:
            r[:2]=s(r[3:5],r[5:7],r[2])[:2]
            r[8]=1
    west['nodes'][1]=joint
    cap(nodes,west,ring,7,approach)
    set_rows(west,west['rows'],west['source'].removeprefix('field: ')+' + N294/N288')
    # The pole is downhill from the stair apron. F6Section.ROWS gives
    # the offsets between the retaining wall and fence, not road heights.
    run=[s([96.32,72.68],[96.48,71.57],29.56),
         s([97.35,72.96],[97.55,71.95],29.50),
         s([98.35,73.03],[98.57,71.99],29.44),
         s([99.29,73.12],[99.51,71.965],29.38),
         s([99.83,73.24],[100.17,71.95],29.34)]
    lane=dict(id='garden:lane',kind='비탈',layer=0)
    arms(lane,4,run,seam)
    src='N288 h090, N291/N292 + F6Section and GSI 2201 / pole and return grade estimated'
    set_rows(lane,lane['rows'],src)
    g.edges.append(lane)
    tail=east['rows']
    for r in tail[1:18]:
        r[2]=round(np.interp(r[0],[100,101.5,102.6,104,107,109,110],
                             [29.34,29.29,29.30,29.43,29.87,30.06,30.05]),3)
        if r[0]<103.22:
            r[4]=round(r[4]-.35*(103.22-r[0])/3.22,3)
            r[6]=round(r[6]-.22*(103.22-r[0])/3.22,3)
        # The earlier tile ends mid-run. Centre both sides of the seam.
        r[:2]=s(r[3:5],r[5:7],r[2])[:2]
    pole_return(tail)
    src+=' / N289,N284,N271 paved margins and BayLane wall foot'
    set_rows(east,[run[-1]]+tail[1:],east['source'].removeprefix('field: ')+' + '+src)
