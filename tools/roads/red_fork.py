"""N288. Shared foot of the garden flight and the red house steps."""
import numpy as np
from arcade_end import junction
from east_passage import cap
from east_switchback import relocate
from field import section as s
from west_turn import set_rows


# N288, N291 and N292. East/north at both ends, top and exposed
# toe. Profiled treads keep the slope between adjacent vertical faces.
GARDEN=[
    (92.352, 72.165, 92.518, 73.332, 29.740, 29.636),
    (92.163, 72.178, 92.310, 73.359, 29.874, 29.775),
    (91.958, 72.202, 92.115, 73.354, 30.002, 29.905),
    (91.758, 72.225, 91.895, 73.375, 30.119, 30.023),
    (91.540, 72.254, 91.685, 73.432, 30.237, 30.133),
    (91.320, 72.284, 91.464, 73.465, 30.360, 30.263),
    (91.094, 72.309, 91.255, 73.497, 30.477, 30.378),
    (90.862, 72.332, 91.029, 73.520, 30.594, 30.504),
    (90.605, 72.365, 90.793, 73.546, 30.714, 30.619),
    (90.368, 72.389, 90.518, 73.576, 30.832, 30.734),
    (90.089, 72.418, 90.281, 73.621, 30.952, 30.856),
    (89.881, 72.438, 90.060, 73.651, 31.085, 30.986),
    (89.641, 72.465, 89.822, 73.703, 31.225, 31.107),]
PORCH=[
    (93.932, 72.241, 94.875, 72.362, 29.678, 29.600),
    (93.915, 72.438, 94.892, 72.571, 29.792, 29.708),
    (93.915, 72.642, 94.893, 72.753, 29.906, 29.816),
    (93.892, 72.840, 94.872, 72.936, 30.027, 29.936),
    (93.863, 73.017, 94.822, 73.120, 30.149, 30.057),
    (93.858, 73.197, 94.829, 73.322, 30.262, 30.175),
    (93.829, 73.414, 94.789, 73.500, 30.371, 30.282),
    (93.803, 73.608, 94.771, 73.705, 30.481, 30.391),
    (93.783, 73.820, 94.754, 73.914, 30.594, 30.506),
    (93.513, 74.062, 94.725, 74.136, 30.696, 30.601),
    (93.494, 74.259, 94.692, 74.394, 30.823, 30.711),
    (93.486, 74.522, 94.623, 74.568, 30.960, 30.823),]
# Oblique and partly behind the inside wall. The fourth trace is
# only a candidate. Extents to the wall and riser heights are inferred.
TURN=[(.389,.693,31.354,31.237),(.597,.811,31.484,31.387),
      (.769,.938,31.612,31.522),(1.004,1.126,31.739,31.647)]


def _flight(table):
    return [s([x,y],[u,v],top,1) for x,y,u,v,top,_ in table]


def _faces(edge,door):
    rows=edge['rows']
    faces=[0.0]*len(rows)
    for i,(*_,top,toe) in enumerate(PORCH if door else GARDEN,2):
        faces[i]=round(top-toe,3)
    if not door:
        for i,(_,_,top,toe) in enumerate(TURN,17):
            faces[i]=round(top-toe,3)
        # No legible individual lips beyond the turn. Preserve
        # the count and upper landings as estimates, not observations.
        for i,row in enumerate(rows[21:],21):
            if row[7]:faces[i]=.165
    edge['riser_m']=faces


def garden():
    def point(u,v):
        return [92.626-.991445*u+.130526*v,72.718+.130526*u+.991445*v]
    rows=_flight(GARDEN)
    rows.extend([s(point(3.82,-.59),point(2.95,.627),31.225),
                 s(point(3.82,.264),point(2.981,.649),31.225)])
    for i,(a,b,top,_) in enumerate(TURN):
        rows.append(s(point(3.82,a),point(3.009+i*.01,b),top,1))
    # The top of the first run and the second landing are beyond the
    # photographs. Tie back to their surveyed positions without moving them.
    for i in range(1,11):
        t=i/10
        v=1.126+(4.71-1.126)*t
        rows.append(s(point(3.82,v-.122*(1-t)),point(3.04,v),
                      31.739+(33.815-31.739)*t,1))
    rows.append(s(point(3.82,5.63),point(3.04,5.63),33.815))
    for i in range(1,15):
        v=5.63+.29*i
        rows.append(s(point(3.82,v),point(3.04,v),33.815+(36.404-33.815)*i/14,1))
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
    rows=_flight(PORCH)
    # The wall bends toward the bicycle. The recessed door faces the
    # landing from its east side rather than straight down the steps.
    rows.extend([s([93.33,74.81],[94.79,74.79],30.96),
                 s([93.60,75.40],[95.24,75.02],30.96),
                 s([93.86,75.97],[94.93,75.81],30.96),
                 s([94.10,76.48],[94.69,76.36],30.96)])
    # The low wall ends abruptly. Smooth only the walking line through
    # that corner, leaving both surveyed banks and rises intact.
    from east_elbows import follow_bend
    follow_bend(rows[-6:])
    follow_bend(rows[2:13])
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


def _gate_bend(edge):
    """N300 to N288. Fit each boundary separately, then take normal sections."""
    from scipy.interpolate import PchipInterpolator
    # East station, north coordinates of stone foot, fence foot and
    # drain seam. The opposing cameras disagree near the dark gate.
    # Favor N300 nearby, N294 beyond it. Leave the through lane level
    # transversely where the light repair patch cuts into the asphalt.
    anchors=np.array([
        [72.625,73.287,72.431,72.716],
        [73.0,73.145,72.166,72.54],
        [73.36,73.00,71.989,72.41],
        [73.68,72.92,71.877,72.364],
        [74.09,72.806,71.82,72.282],
        [74.41,72.72,71.77,72.210],
        [74.94,72.62,71.63,72.108],
        [75.57,72.49,71.49,71.976],
        [76.25,72.39,71.27,71.81],
        [76.83,72.27,71.08,71.63],
        [77.21,72.17,70.94,71.44],
        [77.90,71.96,70.815,71.23],
        [78.6,71.755,70.677,71.059],
        [79.30,71.585,70.52,70.89],
        [80,71.41,70.375,70.751],
        [80.68,71.23,70.19,70.60],
        [81.42,71.12,70.00,70.423],
        [82.1,70.969,69.9,70.325],
        [82.8,70.88,69.811,70.247],
        [83.5,70.768,69.73,70.153],
        [84.2,70.683,69.694,70.085],
        [84.9,70.671,69.621,70.078],
        [85.62,70.697,69.530,70.024],
        [86.06,70.697,69.535,69.995],
        [86.33,70.702,69.595,69.985],
        [86.58,70.714,69.753,70.034],
        [87.02,70.758,69.864,70.138],
        [87.32,70.792,69.926,70.245],
        [87.73,70.859,69.972,70.320],
        [88.23,71.011,70.019,70.377],
        [88.55,71.101,70.063,70.417],
        [89.1,71.191,70.161,70.512],
        [89.77,71.39,70.288,70.674],
        [90.5,71.569,70.472,70.859],
        [91.2,71.706,70.568,71.016],
        [91.9,71.799,70.703,71.155],
        [92.515,71.89,70.77,71.206]])
    fit=PchipInterpolator(anchors[:,0],anchors[:,1:],axis=0)
    # The two unknown eye heights have 20 cm block course priors.
    # The 1 m terrain grid samples the top of the wall on this bend.
    height=PchipInterpolator([72.625,74,81.386,87.715,91.9,92.515],
                             [30.522,30.448,30.095,29.771,29.62,29.60])
    sections=edge['bank_cuts']
    rows=edge['rows'][:len(sections)]
    assert np.allclose(rows[-1][:2],[72.625,72.859],atol=.002)
    # A short inset in the pale strip seen from both N294 and N287.
    # Its length is supported by both views. Its station is uncertain.
    notch=[84.55,84.61,84.99,85.05]
    axis=sorted([x for x in np.arange(72.94,92.30,.313) if x<84.35 or x>85.25]+notch)
    for x in axis:
        stone,fence,seam=fit(x)
        y=(stone+fence)/2
        slope=fit.derivative()(x)[:2].mean()
        left=right=x
        for _ in range(6):
            left=x-(fit(left)[0]-y)*slope
            right=x-(fit(right)[1]-y)*slope
        rows.append(s([left,fit(left)[0]],[right,fit(right)[1]],height(x)))
        # An asphalt joint near the centre is not the stone-side drain.
        thin=np.interp(x,[72.625,73.21,74.16,75.52,76.45,77.53,78.05,78.64,79.12,80.33,82.7,91,92.515],
                        [.086,.154,.161,.08,.094,.164,.195,.18,.098,.052,.03,.034,.06])
        frac=(stone-seam)/(stone-fence)
        if notch[1]<=x<=notch[2]:
            frac+=.237
        sections.append([round(float(thin),4),round(float(frac),4)])
    sections.append([.062,.627])
    return rows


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
        set_rows(edge,edge['rows'],ref+' + N288 N291 N292 / scale, obscured ends and grade estimated')
        _faces(edge,name=='garden:door')
        g.edges.append(edge)
    approach=_gate_bend(west)
    west['nodes'][1]=joint
    cap(nodes,west,ring,7,approach)
    set_rows(west,west['rows'],west['source'].removeprefix('field: ')+' + N294/N287/N288 / block scale, gate and drain patch stations estimated')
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
