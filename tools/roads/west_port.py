"""Two forks between N237 and N281, including the shaded dead end."""
import numpy as np
from shapely.geometry import LineString, Point
from arcade_end import junction
from east_passage import cap
from east_switchback import relocate
from field import section as s
from survey import gsi, terrain


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'road31' not in by:return
    # Only the lower 13 lips were measured. The bend pass adds
    # sections to the upper ramp, so index faces after that pass.
    stair=by['LN011:1']
    rows=stair['rows']
    faces=stair.pop('port_faces')
    assert len(faces)==13 and all(r[7] for r in rows[-14:-1])
    stair['riser_m']=[round(abs(r[2]-rows[i-1][2]),3) if r[7] else 0
                      for i,r in enumerate(rows[:-14])]+faces+[0]
    stair['source']+=' / N276 projected lip heights estimated'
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
    foot=link['rows'][0]
    ring=[[63.67,80.34],[63.65,81.73],[63.83,82.00],[65.13,81.26],
          [66.12,80.96],[65.34,79.76],[65.02,79.79]]
    arm=junction(g,nodes[lane['nodes'][0]],ring,
                 'N276 N281 / GSI 2201 / port_steps / drain and levels estimated',[0,2,4])
    arm(lane,0,[s([63.18,80.26],[63.27,81.70],31.464),
                s([62.76,80.45],[62.94,81.79],31.505)]+lane['rows'][15:],lane['nodes'][1])
    cap(nodes,link,ring,2,[foot])
    # Spread the old 24.5 cm drop over the turn visible in N281.
    seam=toe['rows'][0]
    relocate(g,nodes,toe['nodes'][0],[65.98,80.13,31.335])
    seam[:3]=nodes[toe['nodes'][0]]
    lower['rows'][0][:3]=seam[:3]
    cap(nodes,toe,ring,4,[seam])
    for r in lower['rows'][1:9]:
        r[2]=round(r[2]+.158*max(0,(r[1]-78.52)/1.61),3)
    lower.update(keep_sections=True,source='field: N281 / GSI 2201 / slope estimated',estimated=True)
    for e in (lane,toe,lower):
        for k in ('measured_sections','survey_sections','rounded_corners','max_dem_delta'):
            e.pop(k,None)
