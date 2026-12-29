"""Two forks between N237 and N281, including the shaded dead end."""
import numpy as np
from shapely.geometry import LineString, Point
from arcade_end import junction
from east_passage import cap
from east_switchback import relocate
from field import section as s
from survey import gsi, terrain


def _drain_turn(rows):
    """N276: stone toe and sheet metal drain diverge at the stair foot."""
    from scipy.interpolate import CubicSpline, PchipInterpolator
    # Invert N276 270/-25 using the stair eye and the local crest
    # estimate. The projecting stone toe starts beside the pipe, while
    # the gutter runs almost north of it and turns behind the scooter.
    # Resume the mapped bend where the hedge masks the distant edges.
    controls=np.array([
        rows[1][3:7]+[rows[1][2]],
        [63.55,80.49,63.51,81.674,31.432],
        [63.48,80.63,63.37,81.646,31.44],
        [63.40,80.736,63.24,81.635,31.45],
        [63.19,80.80,63.02,81.627,31.479],
        [62.92,80.88,62.72,81.632,31.51],
        [62.47,80.99,62.55,81.66,31.524],
        [61.70,81.18,61.85,81.82,31.451],
        [61.14,81.32,61.38,81.97,31.38],
        [60.49,81.64,60.91,82.21,31.30],
        [59.81,82.21,60.41,82.89,31.235],
        rows[19][3:7]+[rows[19][2]],
        rows[20][3:7]+[rows[20][2]]])
    axis=(controls[:,:2]+controls[:,2:4])/2
    chain=np.r_[0,np.cumsum(np.linalg.norm(np.diff(axis,axis=0),axis=1))]
    banks=CubicSpline(chain,controls[:,:4])
    crest=PchipInterpolator(chain,controls[:,4])
    for lo,hi in zip(chain[:-2],chain[1:-1]):
        for t in np.linspace(lo,hi,max(3 if .2<lo<.6 else 2,int(np.ceil((hi-lo)/.22))),endpoint=False):
            a,b=banks(t).reshape(2,2)
            point=a+(.5-.075*max(0,1-t/.75)**2)*(b-a)
            yield s(a,b,crest(t),center=point)
    for row in rows[19:-2]:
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

    # Preserve the diagonal final tread. A short apron follows that
    # edge before it opens into the lane behind the sheet metal fence.
    # Keep the end of the splayed sill off the gutter. The bend
    # pass recentres end sections, so reattach its measured diagonal.
    foot=s([64.716,80.858],[63.640,81.772],31.422)
    stair['rows'][-1]=foot
    ring=[[63.67,80.34],[63.65,81.73],foot[5:7],foot[3:5],
          [64.99,81.085],[65.36,81.157],[66.12,80.96],[65.34,79.76],[65.02,79.79]]
    arm=junction(g,nodes[lane['nodes'][0]],ring,
                 'N276 N281 / GSI 2201 / lower sills / drain and levels estimated',[0,2,6])
    arm(lane,0,[s([63.18,80.26],[63.27,81.70],31.464),
                s([62.76,80.45],[62.94,81.79],31.505)]+lane['rows'][15:],lane['nodes'][1])
    lane['rows'][1:-2]=list(_drain_turn(lane['rows']))
    lane['source']+=" / N276 h270 projected stone toe and drain, crest estimated"
    cap(nodes,link,ring,2,[])
    # Spread the old 24.5 cm drop over the turn visible in N281.
    seam=toe['rows'][0]
    relocate(g,nodes,toe['nodes'][0],[65.98,80.13,31.335])
    seam[:3]=nodes[toe['nodes'][0]]
    lower['rows'][0][:3]=seam[:3]
    cap(nodes,toe,ring,6,[seam])
    for r in lower['rows'][1:9]:
        r[2]=round(r[2]+.158*max(0,(r[1]-78.52)/1.61),3)
    lower.update(keep_sections=True,source='field: N281 / GSI 2201 / slope estimated',estimated=True)
    for e in (lane,toe,lower):
        for k in ('measured_sections','survey_sections','rounded_corners','max_dem_delta'):
            e.pop(k,None)
