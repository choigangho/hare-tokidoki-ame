"""Forest return above LN029. Tree cover prevents an individual tread survey."""
import numpy as np
from field import section,replace
from survey import net


def connect(g):
    by={e['id']:e for e in g.edges}
    if 'join13' not in by:return
    lane,ridge,link=[by[k] for k in ('LN029','w683812577-0','join13')]
    # The old snapped level at 310.44 propagated uphill from the wrong
    # end of the join. Restore the three recorded flights and the incline.
    data=next(e for e in net if e['id']=='LN029')
    raw=np.array(lane['rows'])
    distances=np.r_[0,np.cumsum(np.linalg.norm(np.diff(raw[:,:2],axis=0),axis=1))]
    distances*=33.24/distances[-1]
    rows=[lane['rows'][0]]
    def at(s,z,step=0):
        r=[round(float(np.interp(s,distances,v)),3) for v in raw.T[:7]]
        r[2]=round(z,3)
        rows.append(r+[step,int(raw[np.argmin(abs(distances-s)),8])])
    for i,segment in enumerate(data['segs']):
        a,b=segment['t']
        lo,hi=segment['z']
        if i:at(a,lo)
        else:lo=rows[0][2]
        if 'edges_t' in segment:
            ticks=segment['edges_t'][1:]
        elif i==3:
            for t in np.linspace(a,b,7)[1:]:
                at(t,lo+(hi-lo)*(t-a)/(b-a))
            continue
        elif i==1:
            ticks=[6.86,7.80,8.84,9.81,10.44]
        else:
            ticks=[27.55,28.43,29.31,30.15,30.93,31.64,32.31,32.96]
        for j,t in enumerate(ticks,1):
            at(t,lo+(hi-lo)*j/len(ticks),1)
    at(33.24,45.15)
    g.nodes[tuple(rows[-1][:2])][1]=45.15
    replace(lane,rows,'LN029 lane_net segs/edges_t, GSI 2221 / long treads estimated')
    lane['keep_sections']=True
    # Two separate flat returns, offset inside margins. No riser across
    # either fan. Fit the west run to the DEM shoulder rather than the
    # chord between the two ends of the 90 m OSM way.
    west=[r for r in ridge['rows'] if r[0]<294]
    def cross(x,y,dx,dy,z,step=0):
        west.append(section((x+dx,y+dy),(x-dx,y-dy),z,step))
    # Follow the rise at the crest, the shelf around x302 and the
    # steeper last metres. Infer nose positions between DEM samples.
    for x,h in [(294.60,54.25),(295.24,54.34),(296.01,54.40),(296.74,54.40)]:
        cross(x,319.874+.493*(x-293.874),-.32,.65,h)
    # DEM1 at the head, middle and tail of the turn: 50.54, 50.19,
    # 49.77. Blend into the level turn along the final 1.6 m rather
    # than consuming the entire correction in the last raster cell.
    levels=[54.40,53.71,53.46,52.98,52.52,52.24,52.09,51.84,51.39,51.10,50.76,50.13]
    xs=[296.74,298,299,300,301,302,303,304,305,305.5,306,306.62]
    heights=np.linspace(54.40,50.13,26)
    for h in heights[1:]:
        x=np.interp(h,levels[::-1],xs[::-1])
        cross(x,319.874+.493*(x-293.874),-.32,.65,h,1)
    for row in [(306.96,326.28,-.21,.69),(307.24,326.31,.06,.72),
                (307.51,326.18,.42,.59),(307.70,325.93,.65,.30)]:
        cross(*row,50.13)
    # The steepest DEM interval is on leaving the upper return.
    # At y=324 the centre is 48.75 m. The grade eases before the
    # next level turn at 47.57 m, where the path heads east.
    for j,y in enumerate([325.68,325.46,325.27,325.08,324.87,324.65,324.41,324.16,
                          323.91,323.66,323.41,323.17,322.94,322.71,322.49,322.28],1):
        cross(307.70+.30*(325.93-y),y,.69,.207,50.13-j*2.52/16,1)
    for row in [(308.94,321.99,.59,.38),(309.18,321.78,.33,.62),
                (309.52,321.69,.08,.70)]:
        cross(*row,47.61)
    cross(309.68,321.68,.045,.71,47.45,1)
    cross(309.88,321.66,.055,.71,47.29,1)
    cross(310.08,321.64,.055,.71,47.14,1)
    seam=section((310.28,322.35),(310.17,320.92),47.14)
    ridge['nodes'][1]=g.node(seam[:2],seam[2])[0]
    replace(ridge,west+[seam],'OSM 683812577 + DEM1 / return margins and treads estimated')
    ridge['keep_sections']=True
    house_run(ridge)
    link['nodes'][1]=ridge['nodes'][1]
    # The west spring point is higher. Climb from the lane, retaining
    # an unobstructed flat tread at the turn.
    flight=[rows[-1]]
    for j,x in enumerate([312.87,312.61,312.35,312.09,311.85,311.62,
                          311.40,311.18,310.96,310.74,310.52,310.32],1):
        y=321.17+.465*(313.15-x)/2.925
        tilt=np.interp(x,[310.17,310.80,312.44,313.15],[.055,.11,.11,0])
        left=np.interp(x,[312.44,313.15],[.71,.778])
        right=np.interp(x,[312.44,313.15],[.71,.617])
        flight.append(section((x-tilt,y-left),(x+tilt,y+right),45.15+1.99*j/12,1))
    flight.append(seam[:3]+seam[5:7]+seam[3:5]+seam[7:])
    replace(link,flight,'LN029 west end to OSM 683812577 / DEM1 estimated under trees')
    link['keep_sections']=True

def house_run(ridge):
    # N001 sees grooved concrete continuing along the house. The OSM chord
    # used to drop to the lower terrace and climb back in thirteen steps.
    # Keep the distant forest flights, starting the return out of sight.
    from scipy.interpolate import CubicSpline
    rows=ridge['rows']
    resume=next(i for i,r in enumerate(rows) if r[0]>=268.45)
    assert sum(r[7] for r in rows[:resume])==13
    end=rows[resume]
    controls=[r[3:7]+[r[2]] for r in rows[7:10]]
    # The fence below the bamboo stays fairly straight. The opposite
    # bank bows out beside the grate, then turns at the rusty downpipe.
    controls.extend([
        [234.20,312.29,234.96,311.064,51.449],
        [235.09,313.14,235.96,311.93,51.689],
        [236.32,313.632,236.9,312.435,51.906],
        [237.71,313.736,237.92,312.647,52.006],
        [239.25,313.664,239.28,312.606,52.055],
        [241.02,313.653,241.11,312.651,52.105],
        [242.39,313.832,242.63,312.735,52.150],
        [243.22,314.192,243.61,312.976,52.176],
        [244.06,314.296,244.11,313.195,52.200],
        [244.97,314.30,244.84,313.295,52.251],
        [245.59,314.298,245.335,313.257,52.277],
        [246.24,314.305,245.927,313.18,52.296],
        [246.86,313.973,246.52,313.123,52.304]])
    # House axis. Offset towards the drop, with oblique stations around
    # the door. The drain at the foot of the corrugated wall is separate.
    frame=np.array([[.909,-.416],[-.416,-.909]])
    frame/=np.linalg.norm(frame[0])
    def at(a,b):
        return ([247.076,313.118]+np.array([a,b])@frame).tolist()
    for a,l,b,r,z in [
        (.14,-.778,.04,-.035,52.307),
        (.54,-.723,.48,-.068,52.326),
        (.92,-.682,.86,-.029,52.349),
        (1.42,-.671,1.36,.016,52.369),
        (2.14,-.656,2.12,.067,52.401),
        (3.17,-.571,3.21,.178,52.419),
        (3.78,-.54,3.82,.289,52.436),
        (4.61,-.627,4.678,.303,52.474),
        (5.41,-.803,5.48,.324,52.523),
        (6.10,-.85,6.09,.331,52.565),
        (7.25,-.897,7.30,.294,52.642),
        (8.46,-.97,8.51,.163,52.724),
        (9.92,-1.04,9.96,-.175,52.807),
        (11.72,-1.069,11.75,-.340,52.937),
        (13.43,-1.025,13.51,-.303,53.083),
        (14.93,-.976,14.91,-.207,53.21),
        (16.07,-.859,16.14,.054,53.349),
        (16.98,-.813,17.11,.217,53.455),
        (17.68,-.92,18.08,.136,53.556),
        (18.29,-1.154,18.98,-.27,53.628)]:
        controls.append(at(a,l)+at(b,r)+[z])
    controls.extend([[264.82,306.862,265.18,305.665,53.706],
                     [265.929,307.020,266.47,305.728,53.758],
                     end[3:7]+[end[2]]])
    data=np.array(controls)
    mid=(data[:,:2]+data[:,2:4])*.5
    arc=np.r_[0,np.cumsum(np.linalg.norm(np.diff(mid,axis=0),axis=1))]
    curve=CubicSpline(arc,data,bc_type='natural')
    trace=rows[:10]
    for lo,hi in zip(arc[2:-1],arc[3:]):
        n=int(np.ceil((hi-lo)/.4))
        for a,b,c,d,z in curve(np.linspace(lo,hi,n+1)[1:]):
            trace.append(section((a,b),(c,d),z))
    ridge['rows']=trace[:-1]+rows[resume:]
    ridge['steps']=sum(r[7] for r in ridge['rows'])
    ridge['source']+=' / N001 h045/090/225/270 + V08 grooved path; hidden return estimated'
