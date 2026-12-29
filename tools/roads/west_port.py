"""Two forks between N237 and N281, including the shaded dead end."""
import numpy as np
from shapely.geometry import LineString, Point
from arcade_end import junction
from east_passage import cap
from east_switchback import relocate
from field import section as s
from survey import gsi, terrain


def _turn_xy(p):
    # Align the return at N276 to the drain seen from N281.
    t=np.radians(4.94)
    rot=np.array([[np.cos(t),-np.sin(t)],[np.sin(t),np.cos(t)]])
    return (np.asarray(p)-[65.32047,81.15835])@rot+[65.14047,81.16135]


def _drain_turn(rows):
    """N276 h045 and h090 are the rusted gate, not h270's white fence."""
    from scipy.interpolate import CubicSpline, PchipInterpolator
    # The scooter hides the higher bank. Use the exposed stone toe,
    # orange cover and fence angle. Keep the mapped lane beyond the tree.
    controls=np.asarray([
        rows[1][3:7]+[rows[1][2]],
        [64.501,80.603,64.262,81.715,31.437],
        [64.102,80.716,63.903,81.833,31.457],
        [63.774,80.813,63.576,81.999,31.464],
        [63.432,80.946,63.302,82.181,31.469],
        [63.106,81.067,63.033,82.394,31.453],
        [62.744,81.285,62.709,82.689,31.426],
        [62.416,81.513,62.274,83.051,31.389],
        [62.025,81.777,61.832,83.393,31.346],
        [61.669,82.063,61.381,83.705,31.306],
        [61.177,82.458,60.856,84.078,31.271],
        [60.680,82.883,60.339,84.427,31.234],
        [60.130,83.311,59.823,84.731,31.201],
        [59.533,83.736,59.302,85.012,31.172],
        [58.917,84.141,58.832,85.314,31.144],
        [58.344,84.509,58.505,85.593,31.123],
        rows[26][3:7]+[rows[26][2]],rows[27][3:7]+[rows[27][2]]])
    # Behind the scooter ease the local solution back to the map.
    xy=controls[1:-2,:4].reshape(-1,2)
    blend=np.clip((xy[:,0]-58.1)/3,0,1)
    xy=xy+(_turn_xy(xy)-xy)*(blend*blend*(3-2*blend))[:,None]
    controls[1:-2,:4]=xy.reshape(-1,4)
    mid=(controls[:,:2]+controls[:,2:4])/2
    chain=np.r_[0,np.cumsum(np.linalg.norm(np.diff(mid,axis=0),axis=1))]
    banks=CubicSpline(chain,controls[:,:4])
    grade=PchipInterpolator(chain,controls[:,4])
    for lo,hi in zip(chain[:-2],chain[1:-1]):
        for t in np.linspace(lo,hi,max(2,int(np.ceil((hi-lo)/.24))),endpoint=False):
            a,b=banks(t).reshape(2,2)
            yield s(a,b,grade(t))
    for row in rows[26:-2]:
        a,b=np.array(row[3:5]),np.array(row[5:7])
        blend=np.clip((row[1]-85)/6,0,1)
        row[:2]=np.round((a+b)/2+blend*(row[:2]-(a+b)/2),4).tolist()
        yield row


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'road31' not in by:return
    # The pass above the stair adds sections. Bind cuts to their
    # physical rows after that pass, counting from the foot.
    stair=by['LN011:1']
    rows=stair['rows']
    faces=stair.pop('port_faces')
    first=len(rows)-len(faces)-1
    assert len(faces)==15 and all(r[7] for r in rows[first:-1])
    stair['riser_m']=[round(abs(r[2]-rows[i-1][2]),3) if r[7] else 0
                      for i,r in enumerate(rows[:first])]+[h for h,_ in faces]+[0]
    stair['nose_cuts']={str(i):pts for i,(_,pts) in enumerate(faces,first)}
    # The west end dies into the asphalt. These are heights BELOW
    # the last lip, which falls away to a more exposed eastern end.
    stair['side_heights']=[[r[2],r[2]] for r in rows]
    stair['side_heights'][-2]=[31.312,31.436]
    stair['flush_end']=True
    stair['source']+=' / N276 projected lip heights and west toe estimated'
    west,drop,lane,link,toe,lower=[by[k] for k in
        ('road29:0','road31','road32:1','join12','road32:0','road33')]
    # A single GSI polyline descends, turns across the closed end and
    # returns. Match stations along both sides, not a constant offset
    # from the old, off-centre walk line.
    a,b=[47.04,94.41],[46.18,94.4]
    trace=next(l for l in gsi['2201'] if a in l and b in l)
    boundary=trace[trace.index(a):trace.index(b)+1]
    end=boundary.index([12.90,56.14])
    left,right=LineString(boundary[:end+1]),LineString(boundary[end+1:][::-1])
    # Find the local normal at each tread. Matching equal fractions of
    # the two boundaries instead skews the noses at the unequal bends.
    path=LineString([np.mean([line.interpolate(t,normalized=True).coords[0]
                              for line in (left,right)],axis=0)
                     for t in np.linspace(0,1,161)])
    def xy(d):
        return np.array(path.interpolate(d).coords[0])
    def cuts(d):
        c=xy(d)
        dx,dy=xy(d+.45)-xy(d-.45)
        normal=np.array([-dy,dx])*2
        line=LineString([c-normal,c+normal])
        return [line.intersection(k).coords[0] for k in (left,right)]

    # The lower bank falls several metres in a single DEM cell.
    # Use heights across the actual strip, keeping the inferred rises
    # but shifting their stations to follow the measured hillside.
    chain=np.linspace(.65,path.length-.55,201)
    samples=np.array([cuts(d) for d in chain])
    heights=terrain(*samples.transpose(2,0,1)).mean(axis=1)
    heights=np.minimum.accumulate(heights)
    rows=[]
    rises=[r for r in drop['rows'] if r[7]]
    previous=drop['rows'][0][2]
    for i,r in enumerate(rises):
        d=np.interp(-(previous+r[2])/2,-heights,chain)
        # Reserve room for the last tread and a flat foot, even where
        # the terrain model rolls over a retaining edge near the house.
        d=max(d,chain[0] if not rows else last+.255)
        d=min(d,chain[-1]-(len(rises)-1-i)*.255)
        cut=s(*cuts(d),r[2],1)
        cut[8]=0
        rows.append(cut)
        last,previous=d,r[2]
    rows.append(s(boundary[end],boundary[end+1],previous))
    rows[-1][8]=0
    relocate(g,nodes,drop['nodes'][1],rows[-1][:3])
    ring=[a,b,[45.94,94.364],[45.78,95.20],[47.77,95.52],[47.50,94.281]]
    arm=junction(g,nodes[drop['nodes'][0]],ring,
                 'GSI 2201 closed spur / DEM1 / stair count and access unconfirmed')
    arm(drop,0,rows,drop['nodes'][1])
    drop.pop('max_dem_delta',None)
    # South drain follows the 40.88,93.61 to 46.18,94.40 line.
    tail=west['rows'][:25]
    for r in west['rows'][25:36]:
        x=r[5]
        tail.append(s(r[3:5],[x,93.61+(x-40.88)*.79/5.30],r[2]))
    cap(nodes,west,ring,2,tail)
    cap(nodes,lane,ring,4,lane['rows'][:80])
    lane['source']='field: GSI 2201 / N276 stair landing / turns estimated'


    # One frame for the stair, both views at N281 and the return
    # from N299. The local constant was the eye used when fitting the
    # stones. No scale change within the photographed stair.
    axis=np.radians(10.7442-4.94)
    rotation=np.array([[np.cos(axis),np.sin(axis)],[-np.sin(axis),np.cos(axis)]])
    def mapped(p):
        return (np.asarray(p)-[64.38,81.16])@rotation+[65.14047,81.16135]

    def anchor(rows,weight):
        for i,r in enumerate(rows):
            t=np.clip(weight(i),0,1)
            if not t:continue
            t=t*t*(3-2*t)
            for j in (0,3,5):
                xy=r[j:j+2]
                r[j:j+2]=np.round(xy+t*(mapped(xy)-xy),5).tolist()

    flight=stair['rows']
    flight[-1]=s([64.716,80.858],[63.640,81.772],31.422)
    anchor(flight,lambda i:(i-30)/15)
    for key,points in stair['nose_cuts'].items():
        stair['nose_cuts'][key]=np.round(mapped(points),5).tolist()
    # The far tips fall outside N276. The return at N281 exposes
    # three short corners bent back toward the wall (h180).
    for offset,tip in [(2,[65.603,81.210]),(3,[65.635,81.314]),(4,[65.807,81.833])]:
        row=flight[-offset]
        stair['nose_cuts'][str(len(flight)-offset)].insert(0,row[3:5])
        row[3:5]=tip
        # At the projecting corners keep the walking line on the
        # measured curve, entering across the lip instead of along it.
        curve=LineString([tip,*stair['nose_cuts'][str(len(flight)-offset)],row[5:7]])
        f={2:.465,3:.52,4:.5}[offset]
        row[:2]=np.round(curve.interpolate(f,normalized=True).coords[0],5).tolist()
    foot=flight[-1]
    foot[:2]=np.round(foot[:2],3).tolist()
    relocate(g,nodes,stair['nodes'][1],foot[:3])
    stair['source']+=' / N281-N300 common camera alignment'
    relocate(g,nodes,lane['nodes'][0],[65.540,80.567,31.422])
    # Blend the plate foot and the inner curb seen in opposite
    # views. N281 is partly hidden by ivy; h225 sees only the curb.
    ring=[np.round(_turn_xy([64.77579,80.535]),3).tolist(),
          np.round(mapped([63.65,81.73]),3).tolist(),
          foot[5:7],foot[3:5],[65.863,80.985],[66.046,80.908],
          [66.289,80.697],[65.932,79.962],[65.825,80.079],[65.708,80.152],
          [65.543,80.211],[65.317,80.290],[65.05,80.372]]
    ring[4:6]=np.round(_turn_xy(ring[4:6]),3).tolist()
    arm=junction(g,nodes[lane['nodes'][0]],ring,
                 'N276 N281 / GSI 2201 / lower sills and graded lane estimated',[0,2,6])
    arm(lane,0,[s([63.18,80.26],[63.27,81.70],31.464),
                s([62.76,80.45],[62.94,81.79],31.505)]+lane['rows'][15:],lane['nodes'][1])
    lane['rows'][1:-2]=list(_drain_turn(lane['rows']))
    lane['source']+=" / N276 h045 h090 and N281 h180 return, scooter and crest estimated"
    cap(nodes,link,ring,2,[])
    link['rows'][0]=foot
    _sheet_lane(g,nodes,ring,toe,lower)
    for e in (lane,toe,lower):
        for k in ('measured_sections','survey_sections','rounded_corners','max_dem_delta'):
            e.pop(k,None)


def _sheet_lane(g,nodes,ring,toe,lower):
    # N281, N299 and N300. Perpendicular cuts across both banks
    # include the narrow drainage strips. Horizontal distance along
    # the fitted axis, stone side, sheet fence side. No station in
    # the gap beneath N299. Do not carry the last width past N300.
    from scipy.interpolate import PchipInterpolator
    cuts=np.array([
        [0.15,66.436,80.566,65.939,79.778],
        [0.45,66.637,80.248,66.181,79.640],
        [0.75,66.852,79.984,66.352,79.420],
        [1.05,67.060,79.716,66.503,79.217],
        [1.35,67.243,79.445,66.664,79.001],
        [1.65,67.421,79.197,66.837,78.755],
        [1.95,67.628,78.991,67.027,78.502],
        [2.25,67.819,78.756,67.177,78.244],
        [2.55,68.003,78.520,67.313,77.964],
        [2.85,68.186,78.262,67.430,77.707],
        [3.15,68.366,77.979,67.535,77.505],
        [3.45,68.513,77.694,67.648,77.273],
        [3.75,68.645,77.406,67.773,77.029],
        [4.05,68.769,77.111,67.887,76.793],
        [4.35,68.900,76.827,68.006,76.531],
        [4.65,69.007,76.615,68.147,76.167],
        [4.95,69.140,76.410,68.340,75.835],
        [5.25,69.282,76.121,68.482,75.594],
        [6.15,69.781,75.295,68.858,74.891],
        [6.45,69.839,75.097,69.051,74.540],
        [6.75,69.999,74.901,69.306,74.277],
        [7.05,70.197,74.697,69.545,74.052],
        [7.35,70.413,74.508,69.768,73.832],
        [7.65,70.638,74.338,70.025,73.629],
        [7.95,70.859,74.179,70.304,73.445],
        [8.25,71.069,74.034,70.587,73.266],
        [8.55,71.312,73.902,70.877,73.136],
        [8.85,71.550,73.769,71.159,72.965],
        [9.15,71.781,73.654,71.466,72.813],
        [9.48,72.078,73.543,71.696,72.699],
        [9.87,72.479,73.424,72.104,72.570],
        [10.22,72.796,73.287,72.454,72.431]])
    # Sightlines to the drain gap, the concrete patch, and the end
    # of the sheet fence. Keep the grade shallow over the buried drain.
    grade=PchipInterpolator([.15,.75,1.32,2.07,3.29,4.31,5.49,6.7,8.01,9.35,10.22],
                            [31.403,31.282,31.177,31.103,30.961,30.917,30.842,30.768,30.685,30.564,30.522])
    sample=PchipInterpolator(cuts[:,0],cuts[:,1:],axis=0)
    rows=[]
    for t in sorted([*cuts[:,0],5.54,5.85]):
        a,b=sample(t).reshape(2,2)
        rows.append(s(a,b,grade(t)))
    relocate(g,nodes,toe['nodes'][0],rows[0][:3])
    cap(nodes,toe,ring,6,[s(rows[0][5:7],rows[0][3:5],rows[0][2])])
    toe['source']='field: N281 h180 stone return / junction grade estimated'
    # N300 looks down the lane. In the temporary eastern continuation
    # follow the grade towards the next surveyed fork, not the wall top.
    for r in lower['rows']:
        if r[0]<=73.02:continue
        if r[0]<84.5:r[2]=round(30.522-.024*(r[0]-72.625),3)
        rows.append(r)
    lower.update(rows=rows,keep_sections=True,estimated=True,
                 source='field: N281 N299 N300 / stone and metal banks, gap, slope and alignment estimated')
    _drain_banks(lower,len(cuts)+2)


def _drain_banks(edge,count):
    """Two finishes on the same walk plane. Keep the rectangular repair."""
    # Distance along road33 from the stone turn, fraction from stone to metal.
    # The abrupt changes at 7.1 and 7.6 are seen from N299 and N300.
    knots=np.array([
        [0,.062,.927],[.92,.069,.881],[1.54,.128,.737],[1.80,.150,.807],
        [2.16,.163,.851],[2.57,.119,.749],[2.96,.123,.715],
        [3.31,.140,.694],[3.81,.166,.656],[4.29,.197,.628],[4.7,.235,.614],
        [5.29,.142,.590],[5.88,.067,.576],[6.36,.042,.552],[6.98,.030,.538],
        [7.10,.029,.535],[7.16,.029,.726],[7.53,.030,.715],[7.59,.031,.521],
        [8.05,.035,.554],[8.8,.037,.609],[9.25,.041,.613],[9.45,.048,.774],
        [9.86,.066,.820],[10.1,.087,.656]])
    rows=edge['rows']
    panels=np.asarray(rows[:count])
    chain=np.r_[0,np.cumsum(np.linalg.norm(np.diff(panels[:,:2],axis=0),axis=1))]
    # Insert the repair corners in the road too, so the collider and both
    # bordering surfaces share every vertex. Do not extend past the view.
    axis=sorted([t for t in chain if not 7<t<7.8]+[7.10,7.16,7.53,7.59])
    profile=np.stack([np.interp(axis,chain,a) for a in panels[:,2:7].T],axis=1)
    edge['rows']=[s(r[1:3],r[3:5],r[0]) for r in profile]+rows[count:]
    edge['bank_cuts']=np.stack([np.interp(axis,knots[:,0],a)
                                for a in knots[:,1:].T],axis=1).round(4).tolist()
    edge['bank_shades']=[.565,.429,.647]
